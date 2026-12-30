module RMSDynamicsReference

using LinearAlgebra

export IndependentKronRMSResult,
       independent_kron_classical_rms_reference,
       ieee9_wscc_benchmark_data,
       kundur_two_area_benchmark_data,
       ieee39_new_england_benchmark_data

struct IndependentKronRMSResult
    time_s::Vector{Float64}
    delta_rad::Matrix{Float64}
    omega_pu::Matrix{Float64}
    pe_pu::Matrix{Float64}
    e_internal_pu::Vector{Float64}
    delta0_rad::Vector{Float64}
    pm0_pu::Vector{Float64}
end

"""
Completely independent Kron-reduced classical multi-machine RK4 reference solver.
Converts constant-impedance loads + shunt admittances into `Y_bus` (pre-fault,
faulted, post-fault), eliminates all network buses analytically via exact Schur
complement onto the `n_gen` internal machine EMF nodes behind `j*xdp_sys_pu`,
and integrates the reduced swing ODEs with fixed-step 4th-order Runge-Kutta.
"""
function independent_kron_classical_rms_reference(;
    ybus_pre::AbstractMatrix{ComplexF64},
    ybus_fault::AbstractMatrix{ComplexF64},
    ybus_post::AbstractMatrix{ComplexF64},
    gen_buses::AbstractVector{Int},
    v_bus_cplx::AbstractVector{ComplexF64},
    p_gen_sys_pu::AbstractVector{Float64},
    q_gen_sys_pu::AbstractVector{Float64},
    h_sys_s::AbstractVector{Float64},
    d_sys_pu::AbstractVector{Float64},
    xdp_sys_pu::AbstractVector{Float64},
    frequency_hz::Real = 60.0,
    t_fault_s::Real = 0.1,
    t_clear_s::Real = 0.2,
    t_stop_s::Real = 2.0,
    dt_s::Real = 5.0e-4,
)::IndependentKronRMSResult
    ng = length(gen_buses)
    nb = size(ybus_pre, 1)
    omega_s = 2.0 * pi * Float64(frequency_hz)

    # 1. Exact machine internal EMF & initial angle from operating point
    e_mag = zeros(Float64, ng)
    delta0 = zeros(Float64, ng)
    pm0 = zeros(Float64, ng)
    for i in 1:ng
        b = gen_buses[i]
        Vc = v_bus_cplx[b]
        Ic = conj(ComplexF64(p_gen_sys_pu[i], q_gen_sys_pu[i]) / Vc)
        Ep = Vc + im * xdp_sys_pu[i] * Ic
        e_mag[i] = abs(Ep)
        delta0[i] = angle(Ep)
        pm0[i] = p_gen_sys_pu[i] # lossless stator (Ra = 0)
    end

    # 2. Exact Kron reduction of augmented (nb + ng) x (nb + ng) admittance matrix
    function kron_reduce(Ynet::AbstractMatrix{ComplexF64})
        Y_bb = Matrix{ComplexF64}(Ynet)
        Y_gg = zeros(ComplexF64, ng, ng)
        Y_gb = zeros(ComplexF64, ng, nb)
        Y_bg = zeros(ComplexF64, nb, ng)
        for i in 1:ng
            b = gen_buses[i]
            yg = inv(ComplexF64(0.0, xdp_sys_pu[i]))
            Y_gg[i, i] = yg
            Y_gb[i, b] = -yg
            Y_bg[b, i] = -yg
            Y_bb[b, b] += yg
        end
        return Y_gg - Y_gb * (Y_bb \ Y_bg)
    end

    Yred_pre = kron_reduce(ybus_pre)
    Yred_flt = kron_reduce(ybus_fault)
    Yred_pst = kron_reduce(ybus_post)

    function eval_pe!(pe::Vector{Float64}, delta::Vector{Float64}, Yred::Matrix{ComplexF64})
        @inbounds for i in 1:ng
            s = 0.0
            ei = e_mag[i]
            di = delta[i]
            for j in 1:ng
                yij = Yred[i, j]
                dth = di - delta[j]
                s += ei * e_mag[j] * (real(yij) * cos(dth) + imag(yij) * sin(dth))
            end
            pe[i] = s
        end
        return pe
    end

    function rhs!(dd::Vector{Float64}, dw::Vector{Float64}, d::Vector{Float64}, w::Vector{Float64}, Yred::Matrix{ComplexF64}, pe_buf::Vector{Float64})
        eval_pe!(pe_buf, d, Yred)
        @inbounds for i in 1:ng
            dd[i] = omega_s * (w[i] - 1.0)
            dw[i] = (pm0[i] - pe_buf[i] - d_sys_pu[i] * (w[i] - 1.0)) / (2.0 * h_sys_s[i])
        end
        return nothing
    end

    t_f = Float64(t_fault_s)
    t_c = Float64(t_clear_s)
    t_end = Float64(t_stop_s)
    dt = Float64(dt_s)

    # Piecewise intervals split cleanly at t_fault and t_clear
    segments = [
        (0.0, t_f, Yred_pre),
        (t_f, t_c, Yred_flt),
        (t_c, t_end, Yred_pst),
    ]

    d = copy(delta0)
    w = ones(Float64, ng)
    pe = zeros(Float64, ng)
    eval_pe!(pe, d, Yred_pre)

    times = Float64[0.0]
    d_hist = [copy(d)]
    w_hist = [copy(w)]
    pe_hist = [copy(pe)]

    k1d = zeros(Float64, ng); k1w = zeros(Float64, ng)
    k2d = zeros(Float64, ng); k2w = zeros(Float64, ng)
    k3d = zeros(Float64, ng); k3w = zeros(Float64, ng)
    k4d = zeros(Float64, ng); k4w = zeros(Float64, ng)
    dtmp = zeros(Float64, ng); wtmp = zeros(Float64, ng)

    for (t0, t1, Yseg) in segments
        t1 <= t0 + 1.0e-12 && continue
        nsteps = max(1, ceil(Int, (t1 - t0) / dt))
        h = (t1 - t0) / nsteps
        for step in 1:nsteps
            rhs!(k1d, k1w, d, w, Yseg, pe)
            dtmp .= d .+ 0.5 .* h .* k1d; wtmp .= w .+ 0.5 .* h .* k1w
            rhs!(k2d, k2w, dtmp, wtmp, Yseg, pe)
            dtmp .= d .+ 0.5 .* h .* k2d; wtmp .= w .+ 0.5 .* h .* k2w
            rhs!(k3d, k3w, dtmp, wtmp, Yseg, pe)
            dtmp .= d .+ h .* k3d; wtmp .= w .+ h .* k3w
            rhs!(k4d, k4w, dtmp, wtmp, Yseg, pe)
            d .+= (h / 6.0) .* (k1d .+ 2.0 .* k2d .+ 2.0 .* k3d .+ k4d)
            w .+= (h / 6.0) .* (k1w .+ 2.0 .* k2w .+ 2.0 .* k3w .+ k4w)
            eval_pe!(pe, d, Yseg)
            push!(times, t0 + step * h)
            push!(d_hist, copy(d))
            push!(w_hist, copy(w))
            push!(pe_hist, copy(pe))
        end
    end

    return IndependentKronRMSResult(times, hcat(d_hist...), hcat(w_hist...), hcat(pe_hist...), e_mag, delta0, pm0)
end

"""
Canonical IEEE 9-bus / WSCC 3-machine 60 Hz benchmark data (Anderson & Fouad / Sauer & Pai).
"""
function ieee9_wscc_benchmark_data()
    return (
        base_mva = 100.0,
        frequency_hz = 60.0,
        buses = [
            (id = "B1", kv = 16.5,  type = :slack, v0 = 1.04),
            (id = "B2", kv = 18.0,  type = :pv,    v0 = 1.025),
            (id = "B3", kv = 13.8,  type = :pv,    v0 = 1.025),
            (id = "B4", kv = 230.0, type = :pq,    v0 = 1.0),
            (id = "B5", kv = 230.0, type = :pq,    v0 = 1.0),
            (id = "B6", kv = 230.0, type = :pq,    v0 = 1.0),
            (id = "B7", kv = 230.0, type = :pq,    v0 = 1.0),
            (id = "B8", kv = 230.0, type = :pq,    v0 = 1.0),
            (id = "B9", kv = 230.0, type = :pq,    v0 = 1.0),
        ],
        generators = [
            (id = "G1", bus = "B1", p_mw = 71.64,  v_sp = 1.04,  slack_w = 1.0, mva = 100.0, h_s = 23.64, d_pu = 2.0, xd = 0.1460, xdp = 0.0608, xq = 0.0969, xqp = 0.0969, td0p = 8.96, tq0p = 0.31),
            (id = "G2", bus = "B2", p_mw = 163.0,  v_sp = 1.025, slack_w = 0.0, mva = 100.0, h_s = 6.40,  d_pu = 2.0, xd = 0.8958, xdp = 0.1198, xq = 0.8645, xqp = 0.1969, td0p = 6.00, tq0p = 0.535),
            (id = "G3", bus = "B3", p_mw = 85.0,   v_sp = 1.025, slack_w = 0.0, mva = 100.0, h_s = 3.01,  d_pu = 2.0, xd = 1.3125, xdp = 0.1813, xq = 1.2578, xqp = 0.2500, td0p = 5.89, tq0p = 0.600),
        ],
        loads = [
            (id = "L5", bus = "B5", p_mw = 125.0, q_mvar = 50.0),
            (id = "L6", bus = "B6", p_mw = 90.0,  q_mvar = 30.0),
            (id = "L8", bus = "B8", p_mw = 100.0, q_mvar = 35.0),
        ],
        branches = [
            (id = "T14", from = "B1", to = "B4", r = 0.0,    x = 0.0576, b = 0.0,   kind = :transformer),
            (id = "T27", from = "B2", to = "B7", r = 0.0,    x = 0.0625, b = 0.0,   kind = :transformer),
            (id = "T39", from = "B3", to = "B9", r = 0.0,    x = 0.0586, b = 0.0,   kind = :transformer),
            (id = "L45", from = "B4", to = "B5", r = 0.0100, x = 0.0850, b = 0.176, kind = :line),
            (id = "L46", from = "B4", to = "B6", r = 0.0170, x = 0.0920, b = 0.158, kind = :line),
            (id = "L57", from = "B5", to = "B7", r = 0.0320, x = 0.1610, b = 0.306, kind = :line),
            (id = "L69", from = "B6", to = "B9", r = 0.0390, x = 0.1700, b = 0.358, kind = :line),
            (id = "L78", from = "B7", to = "B8", r = 0.0085, x = 0.0720, b = 0.149, kind = :line),
            (id = "L89", from = "B8", to = "B9", r = 0.0119, x = 0.1008, b = 0.209, kind = :line),
        ],
    )
end

"""
Canonical Kundur Two-Area 4-Machine 11-Bus inter-area oscillation benchmark
(Kundur 1994 Example 12.6, 100 MVA base, 60 Hz, 400 MW Area 1 -> Area 2 transfer).
"""
function kundur_two_area_benchmark_data()
    # 230 kV line parameters on 100 MVA base: r = 0.0001 pu/km, x = 0.001 pu/km, b = 0.00175 pu/km
    return (
        base_mva = 100.0,
        frequency_hz = 60.0,
        buses = [
            (id = "B1",  kv = 20.0,  type = :pv,    v0 = 1.03),
            (id = "B2",  kv = 20.0,  type = :pv,    v0 = 1.01),
            (id = "B3",  kv = 20.0,  type = :slack, v0 = 1.03),
            (id = "B4",  kv = 20.0,  type = :pv,    v0 = 1.01),
            (id = "B5",  kv = 230.0, type = :pq,    v0 = 1.00),
            (id = "B6",  kv = 230.0, type = :pq,    v0 = 1.00),
            (id = "B7",  kv = 230.0, type = :pq,    v0 = 0.98),
            (id = "B8",  kv = 230.0, type = :pq,    v0 = 0.96),
            (id = "B9",  kv = 230.0, type = :pq,    v0 = 0.98),
            (id = "B10", kv = 230.0, type = :pq,    v0 = 1.00),
            (id = "B11", kv = 230.0, type = :pq,    v0 = 1.00),
        ],
        generators = [
            (id = "G1", bus = "B1", p_mw = 700.0, v_sp = 1.03, slack_w = 0.0, mva = 900.0, h_s = 6.5,   d_pu = 0.0),
            (id = "G2", bus = "B2", p_mw = 700.0, v_sp = 1.01, slack_w = 0.0, mva = 900.0, h_s = 6.5,   d_pu = 0.0),
            (id = "G3", bus = "B3", p_mw = 719.0, v_sp = 1.03, slack_w = 1.0, mva = 900.0, h_s = 6.175, d_pu = 0.0),
            (id = "G4", bus = "B4", p_mw = 700.0, v_sp = 1.01, slack_w = 0.0, mva = 900.0, h_s = 6.175, d_pu = 0.0),
        ],
        loads = [
            (id = "L7", bus = "B7", p_mw = 967.0,  q_mvar = 100.0),
            (id = "L9", bus = "B9", p_mw = 1767.0, q_mvar = 100.0),
        ],
        shunts = [
            (id = "C7", bus = "B7", g_mw = 0.0, b_mvar = 200.0),
            (id = "C9", bus = "B9", g_mw = 0.0, b_mvar = 350.0),
        ],
        branches = [
            # Step-up transformers: x = 0.15 pu on 900 MVA = 0.01667 pu on 100 MVA
            (id = "T1",     from = "B1",  to = "B5",  r = 0.0,    x = 0.016667, b = 0.0,     kind = :transformer),
            (id = "T2",     from = "B2",  to = "B6",  r = 0.0,    x = 0.016667, b = 0.0,     kind = :transformer),
            (id = "T3",     from = "B3",  to = "B11", r = 0.0,    x = 0.016667, b = 0.0,     kind = :transformer),
            (id = "T4",     from = "B4",  to = "B10", r = 0.0,    x = 0.016667, b = 0.0,     kind = :transformer),
            # Area 1 lines
            (id = "L5_6",   from = "B5",  to = "B6",  r = 0.0025, x = 0.025,    b = 0.04375, kind = :line),
            (id = "L6_7",   from = "B6",  to = "B7",  r = 0.0010, x = 0.010,    b = 0.01750, kind = :line),
            # Double-circuit inter-area ties (2 x 110 km each half)
            (id = "TIE78a", from = "B7",  to = "B8",  r = 0.0110, x = 0.110,    b = 0.19250, kind = :line),
            (id = "TIE78b", from = "B7",  to = "B8",  r = 0.0110, x = 0.110,    b = 0.19250, kind = :line),
            (id = "TIE89a", from = "B8",  to = "B9",  r = 0.0110, x = 0.110,    b = 0.19250, kind = :line),
            (id = "TIE89b", from = "B8",  to = "B9",  r = 0.0110, x = 0.110,    b = 0.19250, kind = :line),
            # Area 2 lines
            (id = "L9_10",  from = "B9",  to = "B10", r = 0.0010, x = 0.010,    b = 0.01750, kind = :line),
            (id = "L10_11", from = "B10", to = "B11", r = 0.0025, x = 0.025,    b = 0.04375, kind = :line),
        ],
    )
end

"""
Canonical IEEE 39-bus 10-machine 60 Hz New England test system (Pai 1989 / Athay 1979,
100 MVA base, 60 Hz, 39 buses, 46 branches, 10 synchronous generators with published
inertia constants H_i on 100 MVA base; total system kinetic energy = 782.7 * 100 = 78,270 MW*s).
"""
function ieee39_new_england_benchmark_data()
    # Bus types: 31 is slack (G2), 30, 32..39 are PV generators; 1..29 PQ
    pv_set = Set([30, 32, 33, 34, 35, 36, 37, 38, 39])
    v_sp_map = Dict(
        30 => 1.0475, 31 => 0.9820, 32 => 0.9831, 33 => 0.9972, 34 => 1.0123,
        35 => 1.0493, 36 => 1.0635, 37 => 1.0278, 38 => 1.0265, 39 => 1.0300,
    )
    buses = [
        (
            id = "B$(i)",
            kv = (i >= 30 && i <= 38) ? 22.0 : 345.0,
            type = i == 31 ? :slack : (i in pv_set ? :pv : :pq),
            v0 = get(v_sp_map, i, 1.0),
        ) for i in 1:39
    ]

    # 10 synchronous generators (published 100 MVA base parameters; G10 at B39 = equivalent external grid)
    generators = [
        (id = "G1",  bus = "B30", p_mw = 250.0,  v_sp = 1.0475, slack_w = 0.0, mva = 100.0, h_s = 42.0,  xd = 0.1000, xdp = 0.0310, xq = 0.0690, xqp = 0.0080, td0p = 10.2, tq0p = 0.05),
        (id = "G2",  bus = "B31", p_mw = 520.8,  v_sp = 0.9820, slack_w = 1.0, mva = 100.0, h_s = 30.3,  xd = 0.2950, xdp = 0.0697, xq = 0.2820, xqp = 0.1700, td0p = 6.56, tq0p = 1.50),
        (id = "G3",  bus = "B32", p_mw = 650.0,  v_sp = 0.9831, slack_w = 0.0, mva = 100.0, h_s = 35.8,  xd = 0.2495, xdp = 0.0531, xq = 0.2370, xqp = 0.0876, td0p = 5.70, tq0p = 1.50),
        (id = "G4",  bus = "B33", p_mw = 632.0,  v_sp = 0.9972, slack_w = 0.0, mva = 100.0, h_s = 28.6,  xd = 0.2620, xdp = 0.0436, xq = 0.2580, xqp = 0.1660, td0p = 5.69, tq0p = 1.50),
        (id = "G5",  bus = "B34", p_mw = 508.0,  v_sp = 1.0123, slack_w = 0.0, mva = 100.0, h_s = 26.0,  xd = 0.6700, xdp = 0.1320, xq = 0.6200, xqp = 0.1660, td0p = 5.40, tq0p = 0.44),
        (id = "G6",  bus = "B35", p_mw = 650.0,  v_sp = 1.0493, slack_w = 0.0, mva = 100.0, h_s = 34.8,  xd = 0.2540, xdp = 0.0500, xq = 0.2410, xqp = 0.0814, td0p = 7.30, tq0p = 0.40),
        (id = "G7",  bus = "B36", p_mw = 560.0,  v_sp = 1.0635, slack_w = 0.0, mva = 100.0, h_s = 26.4,  xd = 0.2950, xdp = 0.0490, xq = 0.2920, xqp = 0.1860, td0p = 5.66, tq0p = 1.50),
        (id = "G8",  bus = "B37", p_mw = 540.0,  v_sp = 1.0278, slack_w = 0.0, mva = 100.0, h_s = 24.3,  xd = 0.2900, xdp = 0.0570, xq = 0.2800, xqp = 0.0911, td0p = 6.70, tq0p = 0.41),
        (id = "G9",  bus = "B38", p_mw = 830.0,  v_sp = 1.0265, slack_w = 0.0, mva = 100.0, h_s = 34.5,  xd = 0.2106, xdp = 0.0570, xq = 0.2050, xqp = 0.0587, td0p = 4.79, tq0p = 1.96),
        (id = "G10", bus = "B39", p_mw = 1000.0, v_sp = 1.0300, slack_w = 0.0, mva = 100.0, h_s = 500.0, xd = 0.0200, xdp = 0.0060, xq = 0.0190, xqp = 0.0080, td0p = 7.00, tq0p = 0.70),
    ]

    loads = [
        (id = "L3",  bus = "B3",  p_mw = 322.0,  q_mvar = 2.4),
        (id = "L4",  bus = "B4",  p_mw = 500.0,  q_mvar = 184.0),
        (id = "L7",  bus = "B7",  p_mw = 233.8,  q_mvar = 84.0),
        (id = "L8",  bus = "B8",  p_mw = 522.0,  q_mvar = 176.0),
        (id = "L12", bus = "B12", p_mw = 7.5,    q_mvar = 88.0),
        (id = "L15", bus = "B15", p_mw = 320.0,  q_mvar = 153.0),
        (id = "L16", bus = "B16", p_mw = 329.0,  q_mvar = 32.3),
        (id = "L18", bus = "B18", p_mw = 158.0,  q_mvar = 30.0),
        (id = "L20", bus = "B20", p_mw = 628.0,  q_mvar = 103.0),
        (id = "L21", bus = "B21", p_mw = 274.0,  q_mvar = 115.0),
        (id = "L23", bus = "B23", p_mw = 247.5,  q_mvar = 84.6),
        (id = "L24", bus = "B24", p_mw = 308.6,  q_mvar = -92.2),
        (id = "L25", bus = "B25", p_mw = 224.0,  q_mvar = 47.2),
        (id = "L26", bus = "B26", p_mw = 139.0,  q_mvar = 17.0),
        (id = "L27", bus = "B27", p_mw = 281.0,  q_mvar = 75.5),
        (id = "L28", bus = "B28", p_mw = 206.0,  q_mvar = 27.6),
        (id = "L29", bus = "B29", p_mw = 283.5,  q_mvar = 26.9),
        (id = "L31", bus = "B31", p_mw = 9.2,    q_mvar = 4.6),
        (id = "L39", bus = "B39", p_mw = 1104.0, q_mvar = 250.0),
    ]

    # Exact 46 branches of IEEE 39-bus New England (from, to, r, x, b_ch, tap)
    raw_branches = [
        (1, 2, 0.0035, 0.0411, 0.6987, 1.0),
        (1, 39, 0.0010, 0.0250, 0.7500, 1.0),
        (2, 3, 0.0013, 0.0151, 0.2572, 1.0),
        (2, 25, 0.0070, 0.0086, 0.1460, 1.0),
        (3, 4, 0.0013, 0.0213, 0.2214, 1.0),
        (3, 18, 0.0011, 0.0133, 0.2138, 1.0),
        (4, 5, 0.0008, 0.0128, 0.1342, 1.0),
        (4, 14, 0.0008, 0.0129, 0.1382, 1.0),
        (5, 6, 0.0002, 0.0026, 0.0434, 1.0),
        (5, 8, 0.0008, 0.0112, 0.1476, 1.0),
        (6, 7, 0.0006, 0.0092, 0.1130, 1.0),
        (6, 11, 0.0007, 0.0082, 0.1389, 1.0),
        (7, 8, 0.0004, 0.0046, 0.0780, 1.0),
        (8, 9, 0.0023, 0.0363, 0.3804, 1.0),
        (9, 39, 0.0010, 0.0250, 1.2000, 1.0),
        (10, 11, 0.0004, 0.0043, 0.0729, 1.0),
        (10, 13, 0.0004, 0.0043, 0.0729, 1.0),
        (13, 14, 0.0009, 0.0101, 0.1723, 1.0),
        (14, 15, 0.0018, 0.0217, 0.3660, 1.0),
        (15, 16, 0.0009, 0.0094, 0.1710, 1.0),
        (16, 17, 0.0007, 0.0089, 0.1342, 1.0),
        (16, 19, 0.0016, 0.0195, 0.3040, 1.0),
        (16, 21, 0.0008, 0.0135, 0.2548, 1.0),
        (16, 24, 0.0003, 0.0059, 0.0680, 1.0),
        (17, 18, 0.0007, 0.0082, 0.1319, 1.0),
        (17, 27, 0.0013, 0.0173, 0.3216, 1.0),
        (21, 22, 0.0008, 0.0140, 0.2565, 1.0),
        (22, 23, 0.0006, 0.0096, 0.1846, 1.0),
        (23, 24, 0.0022, 0.0350, 0.3610, 1.0),
        (25, 26, 0.0032, 0.0323, 0.5130, 1.0),
        (26, 27, 0.0014, 0.0147, 0.2396, 1.0),
        (26, 28, 0.0043, 0.0474, 0.7802, 1.0),
        (26, 29, 0.0057, 0.0625, 1.0290, 1.0),
        (28, 29, 0.0014, 0.0151, 0.2490, 1.0),
        # Transformers (12 units)
        (12, 11, 0.0016, 0.0435, 0.0, 1.006),
        (12, 13, 0.0016, 0.0435, 0.0, 1.006),
        (6, 31, 0.0, 0.0250, 0.0, 1.070),
        (10, 32, 0.0, 0.0200, 0.0, 1.070),
        (19, 33, 0.0007, 0.0142, 0.0, 1.070),
        (20, 34, 0.0009, 0.0180, 0.0, 1.009),
        (22, 35, 0.0, 0.0143, 0.0, 1.025),
        (23, 36, 0.0005, 0.0272, 0.0, 1.000),
        (25, 37, 0.0006, 0.0232, 0.0, 1.025),
        (2, 30, 0.0, 0.0181, 0.0, 1.025),
        (29, 38, 0.0008, 0.0156, 0.0, 1.025),
        (19, 20, 0.0007, 0.0138, 0.0, 1.060),
    ]
    branches = [
        (
            id = "BR_$(f)_$(t)",
            from = "B$(f)",
            to = "B$(t)",
            r = r,
            x = x,
            b = b,
            tap = tap,
            kind = b == 0.0 ? :transformer : :line,
        ) for (f, t, r, x, b, tap) in raw_branches
    ]
    return (
        base_mva = 100.0,
        frequency_hz = 60.0,
        buses = buses,
        generators = generators,
        loads = loads,
        branches = branches,
    )
end

end
