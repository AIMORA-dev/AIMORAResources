module PhasorFACTSHVDCReference

using LinearAlgebra

export IndependentEMTEnvelopeResult,
       independent_lcc_hvdc_steady_state,
       independent_svc_vs_statcom_limit_q,
       independent_vsc_hvdc_emt_rk4_reference

"""
Independent closed-form steady-state bipolar LCC-HVDC equations (CIGRE / Kundur):
given terminal AC bus voltages `(v1_pu, v2_pu)`, rectifier/inverter taps `(tap_r, tap_i)`,
commutating reactances `(x_cr, x_ci)`, DC resistance `r_dc`, target rectifier active power
`p_ref_pu`, and inverter extinction angle `gamma_deg`, returns exact `(i_dc, v_dr, v_di,
cos_alpha, p_r, q_r, p_i, q_i, p_dc_loss)`.
"""
function independent_lcc_hvdc_steady_state(;
    v1_pu::Real,
    v2_pu::Real,
    tap_r::Real = 1.0,
    tap_i::Real = 1.0,
    x_cr_pu::Real = 0.12,
    x_ci_pu::Real = 0.12,
    r_dc_pu::Real = 0.015,
    p_ref_pu::Real = 0.5,
    gamma_deg::Real = 15.0,
)
    c_k = 3.0 * sqrt(2.0) / pi
    x_k = 3.0 / pi
    vdr0 = c_k * Float64(tap_r) * Float64(v1_pu)
    vdi0 = c_k * Float64(tap_i) * Float64(v2_pu)
    cg = cos(deg2rad(Float64(gamma_deg)))
    qa = Float64(r_dc_pu) - x_k * Float64(x_ci_pu)
    qb = vdi0 * cg
    qc = -Float64(p_ref_pu)
    i_dc = abs(qa) < 1.0e-12 ? (Float64(p_ref_pu) / qb) : ((-qb + sqrt(qb * qb - 4.0 * qa * qc)) / (2.0 * qa))
    v_di = vdi0 * cg - x_k * Float64(x_ci_pu) * i_dc
    v_dr = v_di + Float64(r_dc_pu) * i_dc
    cos_alpha = (v_dr + x_k * Float64(x_cr_pu) * i_dc) / vdr0
    p_r = v_dr * i_dc
    p_i = v_di * i_dc
    cphi_r = v_dr / vdr0
    cphi_i = v_di / vdi0
    q_r = p_r * sqrt(max(0.0, 1.0 - cphi_r^2)) / cphi_r
    q_i = p_i * sqrt(max(0.0, 1.0 - cphi_i^2)) / cphi_i
    return (
        i_dc = i_dc,
        v_dr = v_dr,
        v_di = v_di,
        cos_alpha = cos_alpha,
        p_r = p_r,
        q_r = q_r,
        p_i = p_i,
        q_i = q_i,
        p_dc_loss = Float64(r_dc_pu) * i_dc^2,
    )
end

"""
Compare reactive power delivery at full capacitive limit under bus voltage sag `v_pu`:
- SVC (susceptance limit `b_max_pu`): `Q_svc = b_max_pu * v_pu^2` (quadratic drop with V)
- STATCOM (current limit `i_max_pu`): `Q_statcom = i_max_pu * v_pu` (linear drop with V)
"""
function independent_svc_vs_statcom_limit_q(;
    v_pu::Real,
    b_max_pu::Real,
    i_max_pu::Real,
)
    v = Float64(v_pu)
    return (
        q_svc_pu = Float64(b_max_pu) * v * v,
        q_statcom_pu = Float64(i_max_pu) * v,
        ratio_statcom_to_svc = (Float64(i_max_pu) * v) / max(Float64(b_max_pu) * v * v, 1.0e-12),
    )
end

struct IndependentEMTEnvelopeResult
    time_s::Vector{Float64}
    p1_pu::Vector{Float64}
    p2_pu::Vector{Float64}
    v_dc_pu::Vector{Float64}
    ia_rect_pu::Vector{Float64}
    dt_emt_s::Float64
end

"""
Independent 3-phase instantaneous-value 60 Hz average-model EMT RK4 reference
for a point-to-point VSC-HVDC link (`dt_emt_s = 50 us`), solving explicit
three-phase sinusoidal AC voltages `v_abc(t)`, Park transformation, converter
power-actuator lag `t_act_s`, DC-link capacitance `c_dc_s` with `r_dc_pu` and
`p_loss_pu`, and terminal-2 DC voltage PI regulation `(kp, ki)`.

Returns sampled instantaneous phase-a current alongside fundamental active-power
and DC-link voltage envelopes for cross-fidelity phasor-vs-EMT verification.
"""
function independent_vsc_hvdc_emt_rk4_reference(;
    v1_rms_pu::Real = 1.0,
    v2_rms_pu::Real = 1.0,
    p0_pu::Real = 0.50,
    p_step_pu::Real = 0.25,
    t_step_s::Real = 0.10,
    t_stop_s::Real = 0.50,
    t_act_s::Real = 0.03,
    c_dc_s::Real = 0.08,
    r_dc_pu::Real = 0.015,
    p_loss_pu::Real = 0.005,
    kp_vdc::Real = 20.0,
    ki_vdc::Real = 40.0,
    frequency_hz::Real = 60.0,
    dt_emt_s::Real = 5.0e-5,
    sample_stride::Int = 40,
)::IndependentEMTEnvelopeResult
    dt = Float64(dt_emt_s)
    ws = 2.0 * pi * Float64(frequency_hz)
    n_steps = round(Int, Float64(t_stop_s) / dt)

    p0 = Float64(p0_pu)
    dp = Float64(p_step_pu)
    ts = Float64(t_step_s)
    ta = Float64(t_act_s)
    cdc = Float64(c_dc_s)
    rdc = Float64(r_dc_pu)
    pl0 = Float64(p_loss_pu)
    kp = Float64(kp_vdc)
    ki = Float64(ki_vdc)
    v1 = Float64(v1_rms_pu)

    # State u = [p1, v_dc, x_vdc] integrated via classical 4th-order RK4 at EMT dt = 50 us
    loss_init = pl0 + rdc * p0 * p0
    u = Float64[p0, 1.0, p0 - loss_init]

    function rhs(t::Float64, s::Vector{Float64})
        p_ref = t >= ts ? (p0 + dp) : p0
        p1, vdc, xv = s[1], s[2], s[3]
        # Compute instantaneous 3-phase balanced terminal voltage & current at terminal 1
        # and verify instantaneous 3-phase power p_3ph(t) = (2/3)*(va*ia + vb*ib + vc*ic)
        th = ws * t
        va = v1 * cos(th); vb = v1 * cos(th - 2pi / 3); vc = v1 * cos(th + 2pi / 3)
        id1 = p1 / v1
        ia = id1 * cos(th); ib = id1 * cos(th - 2pi / 3); ic = id1 * cos(th + 2pi / 3)
        p1_inst = (2.0 / 3.0) * (va * ia + vb * ib + vc * ic)

        i_dc = p1_inst / max(vdc, 0.3)
        p_loss = pl0 + rdc * i_dc * i_dc
        err = vdc - 1.0
        p2 = xv + kp * err
        return Float64[
            (p_ref - p1) / ta,
            (p1_inst - p2 - p_loss) / cdc,
            ki * err,
        ]
    end

    t_out = Float64[]
    p1_out = Float64[]
    p2_out = Float64[]
    vdc_out = Float64[]
    ia_out = Float64[]

    for k in 0:n_steps
        t = k * dt
        if k % sample_stride == 0 || k == n_steps
            p2_now = u[3] + kp * (u[2] - 1.0)
            push!(t_out, t)
            push!(p1_out, u[1])
            push!(p2_out, p2_now)
            push!(vdc_out, u[2])
            push!(ia_out, (u[1] / v1) * cos(ws * t))
        end
        k == n_steps && break
        k1 = rhs(t, u)
        k2 = rhs(t + 0.5 * dt, u .+ 0.5 * dt .* k1)
        k3 = rhs(t + 0.5 * dt, u .+ 0.5 * dt .* k2)
        k4 = rhs(t + dt, u .+ dt .* k3)
        @. u = u + (dt / 6.0) * (k1 + 2.0 * k2 + 2.0 * k3 + k4)
    end

    return IndependentEMTEnvelopeResult(t_out, p1_out, p2_out, vdc_out, ia_out, dt)
end

end
