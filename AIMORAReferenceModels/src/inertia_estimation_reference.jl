module InertiaEstimationReference

mutable struct _SplitMix64
    state::UInt64
end

function _next_u64!(rng::_SplitMix64)
    rng.state += 0x9e3779b97f4a7c15
    z = rng.state
    z = (z ⊻ (z >> 30)) * 0xbf58476d1ce4e5b9
    z = (z ⊻ (z >> 27)) * 0x94d049bb133111eb
    return z ⊻ (z >> 31)
end

_rand_u01!(rng::_SplitMix64) = (Float64(_next_u64!(rng) >> 11) + 0.5) * 0x1.0p-53

function _randn!(rng::_SplitMix64)
    u1 = max(_rand_u01!(rng), 1.0e-15)
    u2 = _rand_u01!(rng)
    return sqrt(-2.0 * log(u1)) * cos(2.0 * pi * u2)
end

export RegionalSwingTruthResult,
       analytical_step_swing_response,
       simulate_regional_frequency_truth

struct RegionalSwingTruthResult
    time_s::Vector{Float64}
    f_coi_true_hz::Vector{Float64}
    pmu_frequencies_hz::Vector{Vector{Float64}}
    pmu_weights::Vector{Float64}
    p_disturbance_mw::Vector{Float64}
    p_bess_mw::Vector{Float64}
    p_gov_mw::Vector{Float64}
    p_probe_mw::Vector{Float64}
    nominal_frequency_hz::Float64
    base_mva::Float64
    h_sync_true_s::Float64
    kinetic_energy_sync_mws::Float64
    h_vi_equiv_s::Float64
    h_apparent_true_s::Float64
    damping_true_pu::Float64
    exact_initial_rocof_hz_s::Float64
end

"""
Exact closed-form analytical solution for a step active-power imbalance
`delta_p_mw` applied at `t_event_s` to a linear single-area swing equation
`2 H df_pu/dt + D df_pu = delta_p_pu`.
"""
function analytical_step_swing_response(
    time_s::AbstractVector{<:Real};
    nominal_frequency_hz::Real = 60.0,
    base_mva::Real = 1000.0,
    h_s::Real = 5.0,
    damping_pu::Real = 1.0,
    delta_p_mw::Real = -100.0,
    t_event_s::Real = 2.0,
)
    f0 = Float64(nominal_frequency_hz)
    sbase = Float64(base_mva)
    h = Float64(h_s)
    d = Float64(damping_pu)
    dp_pu = Float64(delta_p_mw) / sbase
    t0 = Float64(t_event_s)

    f = Vector{Float64}(undef, length(time_s))
    for (k, tk_raw) in enumerate(time_s)
        tk = Float64(tk_raw)
        if tk <= t0
            f[k] = f0
        else
            tau = tk - t0
            df_pu = if abs(d) < 1.0e-12
                (dp_pu / (2.0 * h)) * tau
            else
                (dp_pu / d) * (1.0 - exp(-(d / (2.0 * h)) * tau))
            end
            f[k] = f0 * (1.0 + df_pu)
        end
    end
    init_rocof = (dp_pu * f0) / (2.0 * h)
    return (frequency_hz = f, exact_initial_rocof_hz_s = init_rocof)
end

"""
Independent continuous-time RK4 synthetic regional frequency truth generator
producing deterministic PMU-rate measurements (default 20 ms) with known
physical synchronous inertia, turbine-governor dynamics, optional BESS FFR
(step, deadband droop, and derivative virtual inertia), ambient colored load
excitation, and multisine active probing.
"""
function simulate_regional_frequency_truth(;
    duration_s::Real = 20.0,
    dt_s::Real = 0.02,
    substeps::Int = 10,
    nominal_frequency_hz::Real = 60.0,
    base_mva::Real = 1000.0,
    h_sync_s::Real = 5.0,
    damping_pu::Real = 1.0,
    governor_r_pu::Real = 0.0,
    governor_t_s::Real = 2.0,
    step_mw::Real = 0.0,
    event_time_s::Real = 2.0,
    bess_rated_mw::Real = 0.0,
    bess_deadband_hz::Real = 0.015,
    bess_step_mw::Real = 0.0,
    bess_step_trigger_hz::Real = 0.05,
    bess_droop_mw_per_hz::Real = 0.0,
    bess_virtual_inertia_mws_per_hz::Real = 0.0,
    bess_time_constant_s::Real = 0.04,
    ambient_std_mw::Real = 0.0,
    ambient_ar_phi::Real = 0.92,
    probe_freqs_hz::AbstractVector{<:Real} = Float64[],
    probe_amp_mw::Real = 0.0,
    pmu_noise_std_hz::Real = 0.0,
    n_pmus::Int = 3,
    seed::Int = 20261230,
)
    rng = _SplitMix64(UInt64(abs(seed)) + 0x123456789abcdef0)
    f0 = Float64(nominal_frequency_hz)
    sbase = Float64(base_mva)
    h_sync = Float64(h_sync_s)
    d_sync = Float64(damping_pu)
    dt = Float64(dt_s)
    n = round(Int, Float64(duration_s) / dt) + 1
    time_s = [(k - 1) * dt for k in 1:n]

    # Ambient AR(1) load excitation (piecewise-constant per PMU interval for clean ZOH truth)
    p_amb = zeros(Float64, n)
    if ambient_std_mw > 0.0
        innov_std = Float64(ambient_std_mw) * sqrt(max(1.0 - Float64(ambient_ar_phi)^2, 1.0e-6))
        for k in 2:n
            p_amb[k] = Float64(ambient_ar_phi) * p_amb[k - 1] + innov_std * _randn!(rng)
        end
    end

    # Multisine probing signal (deterministic random phases)
    probe_phases = [2.0 * pi * _rand_u01!(rng) for _ in probe_freqs_hz]
    function eval_probe_mw(t::Float64)
        isempty(probe_freqs_hz) && return 0.0
        acc = 0.0
        for (i, fp) in enumerate(probe_freqs_hz)
            acc += Float64(probe_amp_mw) * sin(2.0 * pi * Float64(fp) * t + probe_phases[i])
        end
        return acc
    end

    has_gov = Float64(governor_r_pu) > 0.0
    inv_r = has_gov ? 1.0 / Float64(governor_r_pu) : 0.0
    tg = max(Float64(governor_t_s), 1.0e-3)

    has_bess = Float64(bess_rated_mw) > 0.0
    pmax = Float64(bess_rated_mw)
    db = Float64(bess_deadband_hz)
    kd = Float64(bess_virtual_inertia_mws_per_hz)
    kdroop = Float64(bess_droop_mw_per_hz)
    tbess = Float64(bess_time_constant_s)
    bstep = Float64(bess_step_mw)
    btrig = Float64(bess_step_trigger_hz)

    h_vi_equiv = has_bess ? (kd * f0) / (2.0 * sbase) : 0.0
    h_app_true = h_sync + h_vi_equiv

    f_coi = Vector{Float64}(undef, n)
    p_dist_out = Vector{Float64}(undef, n)
    p_bess_out = Vector{Float64}(undef, n)
    p_gov_out = Vector{Float64}(undef, n)
    p_probe_out = Vector{Float64}(undef, n)

    # State: y = [df_pu, p_gov_pu, p_bess_mw]
    df_pu = 0.0
    p_gov_pu = 0.0
    p_bess_mw = 0.0
    bess_step_latched = 0.0
    h_sub = dt / substeps

    function rhs(t::Float64, st_df::Float64, st_pgov::Float64, st_pbess::Float64, p_amb_k::Float64, step_latched::Float64, step_active::Bool)
        p_step = step_active ? Float64(step_mw) : 0.0
        p_prb = eval_probe_mw(t)
        p_ext_pu = (p_step + p_amb_k + p_prb) / sbase

        # Instantaneous BESS case (tbess == 0): solve algebraic derivative coupling directly
        if has_bess && tbess <= 0.0
            df_hz = st_df * f0
            abs_df = abs(df_hz)
            p_droop = abs_df > db ? (-kdroop * sign(df_hz) * (abs_df - db)) : 0.0
            p_nonvi = p_droop + step_latched
            # 2 * (H_sync + H_vi) * d(df_pu)/dt = p_ext_pu + p_gov_pu + p_nonvi/sbase - d_sync * st_df
            denom_2h = 2.0 * (h_sync + h_vi_equiv)
            ddf_pu = (p_ext_pu + st_pgov + p_nonvi / sbase - d_sync * st_df) / denom_2h
            pbess_inst = clamp(p_nonvi - kd * (ddf_pu * f0), -pmax, pmax)
            # Re-evaluate ddf_pu with clamped pbess_inst (handles saturation cleanly)
            ddf_pu = (p_ext_pu + st_pgov + pbess_inst / sbase - d_sync * st_df) / (2.0 * h_sync)
            dpgov = has_gov ? ((-inv_r * st_df - st_pgov) / tg) : 0.0
            return (ddf_pu, dpgov, 0.0, pbess_inst)
        else
            ddf_pu = (p_ext_pu + st_pgov + (has_bess ? st_pbess / sbase : 0.0) - d_sync * st_df) / (2.0 * h_sync)
            dpgov = has_gov ? ((-inv_r * st_df - st_pgov) / tg) : 0.0
            dpbess = if has_bess
                df_hz = st_df * f0
                abs_df = abs(df_hz)
                p_droop = abs_df > db ? (-kdroop * sign(df_hz) * (abs_df - db)) : 0.0
                p_vi = -kd * (ddf_pu * f0)
                p_cmd = clamp(p_droop + step_latched + p_vi, -pmax, pmax)
                (p_cmd - st_pbess) / tbess
            else
                0.0
            end
            return (ddf_pu, dpgov, dpbess, st_pbess)
        end
    end

    for k in 1:n
        tk = time_s[k]
        step_at_k = tk >= Float64(event_time_s) - 1.0e-12
        p_step_k = step_at_k ? Float64(step_mw) : 0.0
        p_prb_k = eval_probe_mw(tk)
        f_coi[k] = f0 * (1.0 + df_pu)
        p_dist_out[k] = p_step_k + p_amb[k]
        p_probe_out[k] = p_prb_k
        p_gov_out[k] = p_gov_pu * sbase
        if has_bess && tbess <= 0.0
            _, _, _, pb_now = rhs(tk, df_pu, p_gov_pu, p_bess_mw, p_amb[k], bess_step_latched, step_at_k)
            p_bess_out[k] = pb_now
        else
            p_bess_out[k] = p_bess_mw
        end

        k == n && break

        # Advance across [t_k, t_{k+1}] with RK4 substeps
        p_amb_hold = p_amb[k]
        for s in 1:substeps
            ts = tk + (s - 1) * h_sub
            step_sub = (ts + 0.5 * h_sub) >= Float64(event_time_s)
            if has_bess && bstep != 0.0 && bess_step_latched == 0.0 && abs(df_pu * f0) >= btrig
                bess_step_latched = -sign(df_pu) * bstep
            end
            k1_df, k1_pg, k1_pb, _ = rhs(ts, df_pu, p_gov_pu, p_bess_mw, p_amb_hold, bess_step_latched, step_sub)
            k2_df, k2_pg, k2_pb, _ = rhs(ts + 0.5 * h_sub, df_pu + 0.5 * h_sub * k1_df, p_gov_pu + 0.5 * h_sub * k1_pg, p_bess_mw + 0.5 * h_sub * k1_pb, p_amb_hold, bess_step_latched, step_sub)
            k3_df, k3_pg, k3_pb, _ = rhs(ts + 0.5 * h_sub, df_pu + 0.5 * h_sub * k2_df, p_gov_pu + 0.5 * h_sub * k2_pg, p_bess_mw + 0.5 * h_sub * k2_pb, p_amb_hold, bess_step_latched, step_sub)
            k4_df, k4_pg, k4_pb, _ = rhs(ts + h_sub, df_pu + h_sub * k3_df, p_gov_pu + h_sub * k3_pg, p_bess_mw + h_sub * k3_pb, p_amb_hold, bess_step_latched, step_sub)

            df_pu += (h_sub / 6.0) * (k1_df + 2.0 * k2_df + 2.0 * k3_df + k4_df)
            p_gov_pu += (h_sub / 6.0) * (k1_pg + 2.0 * k2_pg + 2.0 * k3_pg + k4_pg)
            if has_bess && tbess > 0.0
                p_bess_mw = clamp(p_bess_mw + (h_sub / 6.0) * (k1_pb + 2.0 * k2_pb + 2.0 * k3_pb + k4_pb), -pmax, pmax)
            end
        end
    end

    # Generate weighted multi-PMU streams with zero-mean local electromechanical oscillation + noise
    weights = [1.0 + 0.5 * (i - 1) for i in 1:max(1, n_pmus)]
    w_sum = sum(weights)
    pmu_freqs = [copy(f_coi) for _ in 1:length(weights)]
    if length(weights) >= 2 && Float64(step_mw) != 0.0
        # Zero-sum inter-area oscillation modes across PMUs so exact weighted COI is preserved
        osc_amps = [0.008 * cos(2.0 * pi * (i - 1) / length(weights)) for i in 1:length(weights)]
        mean_w_amp = sum(weights[i] * osc_amps[i] for i in eachindex(weights)) / w_sum
        osc_amps .-= mean_w_amp
        for i in eachindex(weights)
            for k in 1:n
                if time_s[k] >= Float64(event_time_s)
                    tau = time_s[k] - Float64(event_time_s)
                    pmu_freqs[i][k] += osc_amps[i] * exp(-0.6 * tau) * sin(2.0 * pi * 0.85 * tau)
                end
            end
        end
    end
    if pmu_noise_std_hz > 0.0
        for i in eachindex(weights)
            for k in 1:n
                pmu_freqs[i][k] += Float64(pmu_noise_std_hz) * _randn!(rng)
            end
        end
    end

    exact_init_rocof = if Float64(step_mw) != 0.0
        denom_h = (has_bess && tbess <= 0.0) ? h_app_true : h_sync
        ((Float64(step_mw) / sbase) * f0) / (2.0 * denom_h)
    else
        0.0
    end

    return RegionalSwingTruthResult(
        time_s,
        f_coi,
        pmu_freqs,
        weights,
        p_dist_out,
        p_bess_out,
        p_gov_out,
        p_probe_out,
        f0,
        sbase,
        h_sync,
        h_sync * sbase,
        h_vi_equiv,
        h_app_true,
        d_sync,
        exact_init_rocof,
    )
end

end
