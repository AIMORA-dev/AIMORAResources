module HybridEMTPhasorReference

using LinearAlgebra

export independent_monolithic_phasor_rk4_reference,
       independent_monolithic_emt_3ph_reference

"""
    independent_monolithic_phasor_rk4_reference(...)

Independent pure-phasor RK4 reference for a radial 3-bus system:
  Machine E' ∠ delta behind (r_a, x_dp) at Bus 1
  -> Branch 12 (r12, x12) to Bus 2
  -> Branch 23 (r23, x23) to Bus 3
  -> Shunt load r_load at Bus 3 + optional 3-phase fault r_fault during [t_fault, t_clear).
Shares no production solver code.
"""
function independent_monolithic_phasor_rk4_reference(;
    frequency_hz::Float64 = 60.0,
    h_s::Float64 = 4.0,
    d_pu::Float64 = 2.0,
    r_a::Float64 = 0.01,
    x_dp::Float64 = 0.20,
    e_prime::Float64 = 1.05,
    delta0::Float64 = 0.0,
    omega0::Float64 = 1.0,
    p_mech::Float64 = 0.50,
    r12::Float64 = 0.02,
    x12::Float64 = 0.12,
    r23::Float64 = 0.02,
    x23::Float64 = 0.10,
    r_load::Float64 = 2.0,
    t_fault::Float64 = Inf,
    t_clear::Float64 = Inf,
    r_fault::Float64 = 0.05,
    t_end::Float64 = 0.20,
    dt::Float64 = 0.001,
)
    w0 = 2.0 * pi * frequency_hz
    z_tot = complex(r_a + r12 + r23, x_dp + x12 + x23)

    function eval_pe(t::Float64, delta::Float64)
        g_bus3 = 1.0 / r_load + ((t >= t_fault && t < t_clear) ? 1.0 / r_fault : 0.0)
        z_load = inv(complex(g_bus3, 0.0))
        e_vec = e_prime * exp(im * delta)
        i_m = e_vec / (z_tot + z_load)
        return real(e_vec * conj(i_m)), i_m
    end

    n_steps = round(Int, t_end / dt)
    times = Float64[i * dt for i in 0:n_steps]
    deltas = Vector{Float64}(undef, n_steps + 1)
    omegas = Vector{Float64}(undef, n_steps + 1)
    pes = Vector{Float64}(undef, n_steps + 1)

    d = delta0
    w = omega0
    pe0, _ = eval_pe(0.0, d)
    deltas[1] = d; omegas[1] = w; pes[1] = pe0

    for i in 1:n_steps
        t = (i - 1) * dt
        function rhs(ts, ds, ws)
            pe, _ = eval_pe(ts, ds)
            dd = w0 * (ws - 1.0)
            dw = (p_mech - pe - d_pu * (ws - 1.0)) / (2.0 * h_s)
            return dd, dw
        end
        k1d, k1w = rhs(t, d, w)
        k2d, k2w = rhs(t + 0.5 * dt, d + 0.5 * dt * k1d, w + 0.5 * dt * k1w)
        k3d, k3w = rhs(t + 0.5 * dt, d + 0.5 * dt * k2d, w + 0.5 * dt * k2w)
        k4d, k4w = rhs(t + dt, d + dt * k3d, w + dt * k3w)
        d += (dt / 6.0) * (k1d + 2.0 * k2d + 2.0 * k3d + k4d)
        w += (dt / 6.0) * (k1w + 2.0 * k2w + 2.0 * k3w + k4w)
        pe_next, _ = eval_pe(t + dt, d)
        deltas[i + 1] = d
        omegas[i + 1] = w
        pes[i + 1] = pe_next
    end

    return (times = times, delta_rad = deltas, omega_pu = omegas, p_elec_pu = pes)
end

"""
    independent_monolithic_emt_3ph_reference(...)

Unpartitioned monolithic 3-phase instantaneous ODE reference (classical RK4)
for the exact radial 3-bus machine + RL line + resistive load + timed 3-phase
or phase-A SLG fault system.
State vector per phase: i_p(t) (total series current through R_tot, L_tot),
coupled directly to electromechanical swing (delta, omega) via exact
instantaneous 3-phase air-gap power p_e(t) = (1/3) * sum_p e_p(t) * i_p(t).
"""
function independent_monolithic_emt_3ph_reference(;
    frequency_hz::Float64 = 60.0,
    h_s::Float64 = 4.0,
    d_pu::Float64 = 2.0,
    r_a::Float64 = 0.01,
    x_dp::Float64 = 0.20,
    e_prime::Float64 = 1.05,
    delta0::Float64 = 0.0,
    omega0::Float64 = 1.0,
    p_mech::Float64 = 0.50,
    r12::Float64 = 0.02,
    x12::Float64 = 0.12,
    r23::Float64 = 0.02,
    x23::Float64 = 0.10,
    r_load::Float64 = 2.0,
    fault_kind::Symbol = :three_phase,
    t_fault::Float64 = Inf,
    t_clear::Float64 = Inf,
    r_fault::Float64 = 0.05,
    t_end::Float64 = 0.20,
    dt::Float64 = 5e-5,
)
    w0 = 2.0 * pi * frequency_hz
    r_tot = r_a + r12 + r23
    x_tot = x_dp + x12 + x23
    l_tot = x_tot / w0
    phases = (0.0, -2.0 * pi / 3.0, 2.0 * pi / 3.0)
    s2 = sqrt(2.0)

    # Exact sinusoidal steady-state initial current at t = 0
    z_full = complex(r_tot + r_load, x_tot)
    i_ph0 = (e_prime * exp(im * delta0)) / z_full
    i_abc = Float64[s2 * abs(i_ph0) * cos(angle(i_ph0) + ph) for ph in phases]
    d = delta0
    w = omega0

    function r_bus3(t::Float64, p::Int)
        g = 1.0 / r_load
        if t >= t_fault && t < t_clear
            if fault_kind == :three_phase || (fault_kind == :slg && p == 1)
                g += 1.0 / r_fault
            end
        end
        return 1.0 / g
    end

    function rhs(t::Float64, ia::Float64, ib::Float64, ic::Float64, ds::Float64, ws::Float64)
        ea = s2 * e_prime * cos(w0 * t + ds + phases[1])
        eb = s2 * e_prime * cos(w0 * t + ds + phases[2])
        ec = s2 * e_prime * cos(w0 * t + ds + phases[3])
        dia = (ea - (r_tot + r_bus3(t, 1)) * ia) / l_tot
        dib = (eb - (r_tot + r_bus3(t, 2)) * ib) / l_tot
        dic = (ec - (r_tot + r_bus3(t, 3)) * ic) / l_tot
        # Instantaneous 3-phase power in pu (1/3 of sum e_p * i_p since e_p = sqrt(2)*E_rms*cos)
        pe = (ea * ia + eb * ib + ec * ic) / 3.0
        dd = w0 * (ws - 1.0)
        dw = (p_mech - pe - d_pu * (ws - 1.0)) / (2.0 * h_s)
        return dia, dib, dic, dd, dw
    end

    n_steps = round(Int, t_end / dt)
    times = Vector{Float64}(undef, n_steps + 1)
    deltas = Vector{Float64}(undef, n_steps + 1)
    omegas = Vector{Float64}(undef, n_steps + 1)
    i_mat = Matrix{Float64}(undef, n_steps + 1, 3)

    ia, ib, ic = i_abc[1], i_abc[2], i_abc[3]
    times[1] = 0.0; deltas[1] = d; omegas[1] = w
    i_mat[1, 1] = ia; i_mat[1, 2] = ib; i_mat[1, 3] = ic

    for step in 1:n_steps
        t = (step - 1) * dt
        k1 = rhs(t, ia, ib, ic, d, w)
        k2 = rhs(t + 0.5 * dt, ia + 0.5 * dt * k1[1], ib + 0.5 * dt * k1[2], ic + 0.5 * dt * k1[3], d + 0.5 * dt * k1[4], w + 0.5 * dt * k1[5])
        k3 = rhs(t + 0.5 * dt, ia + 0.5 * dt * k2[1], ib + 0.5 * dt * k2[2], ic + 0.5 * dt * k2[3], d + 0.5 * dt * k2[4], w + 0.5 * dt * k2[5])
        k4 = rhs(t + dt, ia + dt * k3[1], ib + dt * k3[2], ic + dt * k3[3], d + dt * k3[4], w + dt * k3[5])
        ia += (dt / 6.0) * (k1[1] + 2.0 * k2[1] + 2.0 * k3[1] + k4[1])
        ib += (dt / 6.0) * (k1[2] + 2.0 * k2[2] + 2.0 * k3[2] + k4[2])
        ic += (dt / 6.0) * (k1[3] + 2.0 * k2[3] + 2.0 * k3[3] + k4[3])
        d += (dt / 6.0) * (k1[4] + 2.0 * k2[4] + 2.0 * k3[4] + k4[4])
        w += (dt / 6.0) * (k1[5] + 2.0 * k2[5] + 2.0 * k3[5] + k4[5])

        times[step + 1] = step * dt
        deltas[step + 1] = d
        omegas[step + 1] = w
        i_mat[step + 1, 1] = ia; i_mat[step + 1, 2] = ib; i_mat[step + 1, 3] = ic
    end

    return (times = times, delta_rad = deltas, omega_pu = omegas, i_abc = i_mat)
end

end
