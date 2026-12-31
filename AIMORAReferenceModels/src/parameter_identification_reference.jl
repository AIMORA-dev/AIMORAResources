module ParameterIdentificationReference

using LinearAlgebra

export exact_rl_step_waveform,
       exact_rl_fisher_crlb,
       exact_exponential_recovery_load,
       exact_tgov1_step_response,
       deterministic_gaussian_noise

"""
Exact closed-form analytical RL step current waveform `i(t)` for a step voltage
`v(t) = V_step` applied at `t >= t_onset` to a series R-L branch with zero initial current:
`i(t) = (V_step / R) * (1 - exp(-(R / L) * (t - t_onset)))` for `t >= t_onset`.
Also returns exact analytical sensitivities `di/dR` and `di/dL`.
"""
function exact_rl_step_waveform(
    time_s::AbstractVector{<:Real};
    R::Real,
    L::Real,
    v_step::Real = 1.0,
    t_onset::Real = 0.0,
)
    Rf = Float64(R); Lf = Float64(L); Vs = Float64(v_step); t0 = Float64(t_onset)
    nt = length(time_s)
    i_t = zeros(Float64, nt)
    di_dR = zeros(Float64, nt)
    di_dL = zeros(Float64, nt)
    for k in 1:nt
        tau = Float64(time_s[k]) - t0
        if tau > 0.0
            e = exp(-(Rf / Lf) * tau)
            i_t[k] = (Vs / Rf) * (1.0 - e)
            di_dR[k] = -(Vs / (Rf * Rf)) * (1.0 - e) + (Vs / Rf) * (tau / Lf) * e
            di_dL[k] = -(Vs / Rf) * (Rf * tau / (Lf * Lf)) * e
        end
    end
    return (i_t = i_t, di_dR = di_dR, di_dL = di_dL)
end

"""
Exact analytical Fisher Information Matrix `F = J' J / sigma^2` and Cramér-Rao
Lower Bound covariance `Sigma_CRLB = inv(F)` for `(R, L)` estimation from an RL step waveform.
"""
function exact_rl_fisher_crlb(
    time_s::AbstractVector{<:Real};
    R::Real,
    L::Real,
    v_step::Real = 1.0,
    t_onset::Real = 0.0,
    sigma::Real = 1.0e-3,
)
    ref = exact_rl_step_waveform(time_s; R = R, L = L, v_step = v_step, t_onset = t_onset)
    J = hcat(ref.di_dR, ref.di_dL) ./ Float64(sigma)
    F = J' * J
    cov = inv(F)
    return (fisher = F, crlb_cov = cov, crlb_se = sqrt.(diag(cov)))
end

"""
Exact closed-form Karlsson-Hill exponential-recovery active-power response to a
voltage step from `V0` to `V1` at `t = t_onset`.
"""
function exact_exponential_recovery_load(
    time_s::AbstractVector{<:Real};
    P0::Real = 1.0,
    z_p::Real = 0.4,
    p_p::Real = 0.6,
    T_p::Real = 0.5,
    alpha_t::Real = 2.0,
    V0::Real = 1.0,
    V1::Real = 0.85,
    t_onset::Real = 0.0,
)
    Ps(v) = Float64(P0) * (Float64(z_p) * v^2 + Float64(p_p))
    Pt(v) = Float64(P0) * (v^Float64(alpha_t))
    p_pre = Ps(Float64(V0))
    x0 = Ps(Float64(V0)) - Pt(Float64(V0))
    x_inf = Ps(Float64(V1)) - Pt(Float64(V1))
    nt = length(time_s)
    p_t = Vector{Float64}(undef, nt)
    for k in 1:nt
        tau = Float64(time_s[k]) - Float64(t_onset)
        if tau < 0.0
            p_t[k] = p_pre
        else
            xt = x_inf + (x0 - x_inf) * exp(-tau / Float64(T_p))
            p_t[k] = xt + Pt(Float64(V1))
        end
    end
    return p_t
end

"""
Exact closed-form TGOV1 mechanical power step response for a constant frequency
deviation `df_step_pu` applied at `t = t_onset` (with `T1 != T3`, `T2 = 0`).
"""
function exact_tgov1_step_response(
    time_s::AbstractVector{<:Real};
    p0_pu::Real = 0.8,
    droop_r::Real = 0.05,
    T1::Real = 0.20,
    T3::Real = 1.00,
    df_step_pu::Real = -0.005,
    t_onset::Real = 0.0,
)
    dp = -Float64(df_step_pu) / Float64(droop_r)
    t1 = Float64(T1); t3 = Float64(T3)
    nt = length(time_s)
    pm = Vector{Float64}(undef, nt)
    for k in 1:nt
        tau = Float64(time_s[k]) - Float64(t_onset)
        if tau <= 0.0
            pm[k] = Float64(p0_pu)
        else
            # Step response of 1 / ((1 + s*T1)*(1 + s*T3))
            h = 1.0 - (t1 * exp(-tau / t1) - t3 * exp(-tau / t3)) / (t1 - t3)
            pm[k] = Float64(p0_pu) + dp * h
        end
    end
    return pm
end

"""
Deterministic zero-mean pseudo-Gaussian noise matrix of shape `(n_ch, n_t)` using
a Weyl low-discrepancy Box-Muller sequence (reproducible across Julia versions).
"""
function deterministic_gaussian_noise(n_ch::Int, n_t::Int; sigma::Real = 1.0, seed::Int = 1)::Matrix{Float64}
    out = zeros(Float64, n_ch, n_t)
    s = Float64(sigma)
    for c in 1:n_ch, k in 1:n_t
        idx = (seed * 997 + c * 131 + k)
        u1 = clamp(mod(0.6180339887498949 * idx + 0.1731, 1.0), 1.0e-6, 1.0 - 1.0e-6)
        u2 = mod(0.7548776662466927 * idx + 0.4319, 1.0)
        out[c, k] = s * sqrt(-2.0 * log(u1)) * cos(2.0 * pi * u2)
    end
    return out
end

end
