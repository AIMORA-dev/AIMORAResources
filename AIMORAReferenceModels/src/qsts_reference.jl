module QSTSReference

export independent_bess_soc_trajectory,
       independent_pv_ieee1547_output,
       independent_oltc_delay_trace,
       diurnal_qsts_profiles

"""
Independent closed-form / discrete recurrence reference for BESS state-of-charge
and exact round-trip energy conservation under power and SoC bounds.
`p_cmd_mw > 0` discharges to the grid; `p_cmd_mw < 0` charges from the grid.
"""
function independent_bess_soc_trajectory(
    p_cmd_mw::AbstractVector{<:Real},
    dt_h::AbstractVector{<:Real};
    p_max_mw::Real,
    e_max_mwh::Real,
    soc_init::Real = 0.5,
    soc_min::Real = 0.1,
    soc_max::Real = 0.9,
    eta_charge::Real = 0.95,
    eta_discharge::Real = 0.95,
)
    n = length(p_cmd_mw)
    length(dt_h) == n || throw(ArgumentError("p_cmd_mw and dt_h must match in length"))
    soc = Vector{Float64}(undef, n)
    p_act = Vector{Float64}(undef, n)
    e_chg = 0.0
    e_dis = 0.0
    e_loss = 0.0
    s = Float64(soc_init)
    emax = Float64(e_max_mwh)
    pmax = Float64(p_max_mw)
    smin = Float64(soc_min)
    smax = Float64(soc_max)
    ec = Float64(eta_charge)
    ed = Float64(eta_discharge)

    for k in 1:n
        dh = Float64(dt_h[k])
        pc = clamp(Float64(p_cmd_mw[k]), -pmax, pmax)
        if pc < 0.0
            max_p = max(0.0, (smax - s) * emax) / (ec * dh)
            pa = -min(-pc, max_p)
            din = (-pa) * dh
            dst = ec * din
            s = clamp(s + dst / emax, smin, smax)
            e_chg += din
            e_loss += din - dst
        elseif pc > 0.0
            max_p = max(0.0, (s - smin) * emax) * ed / dh
            pa = min(pc, max_p)
            dout = pa * dh
            dst = dout / ed
            s = clamp(s - dst / emax, smin, smax)
            e_dis += dout
            e_loss += dst - dout
        else
            pa = 0.0
        end
        p_act[k] = pa
        soc[k] = s
    end
    e_bal_err = (s - Float64(soc_init)) * emax - (e_chg - e_dis - e_loss)
    return (
        soc = soc,
        p_actual_mw = p_act,
        charged_mwh = e_chg,
        discharged_mwh = e_dis,
        loss_mwh = e_loss,
        energy_balance_error_mwh = e_bal_err,
    )
end

"""
Independent analytical reference for a weather-driven PV generator with
NOCT cell-temperature derating and IEEE 1547-2018 Volt-Watt / Volt-VAR curves.
"""
function independent_pv_ieee1547_output(;
    irradiance_w_m2::Real,
    ambient_temp_c::Real = 25.0,
    v_pu::Real = 1.0,
    p_rated_mw::Real = 10.0,
    s_rated_mva::Real = 11.0,
    noct_c::Real = 45.0,
    temp_coeff_per_c::Real = -0.004,
    volt_var::Bool = true,
    vv_v1::Real = 0.92,
    vv_v2::Real = 0.98,
    vv_v3::Real = 1.02,
    vv_v4::Real = 1.08,
    vv_q_max_pu::Real = 0.44,
    volt_watt::Bool = true,
    vw_v_start::Real = 1.06,
    vw_v_stop::Real = 1.10,
)
    g = max(0.0, Float64(irradiance_w_m2))
    t_cell = Float64(ambient_temp_c) + ((Float64(noct_c) - 20.0) / 800.0) * g
    p_avail = g <= 0.0 ? 0.0 : clamp(Float64(p_rated_mw) * (g / 1000.0) * max(0.0, 1.0 + Float64(temp_coeff_per_c) * (t_cell - 25.0)), 0.0, Float64(p_rated_mw))
    v = Float64(v_pu)
    p_out = p_avail
    if volt_watt && p_avail > 0.0
        frac = v <= vw_v_start ? 1.0 : (v >= vw_v_stop ? 0.0 : (vw_v_stop - v) / (vw_v_stop - vw_v_start))
        p_out = min(p_avail, Float64(p_rated_mw) * frac)
    end
    p_curt = max(0.0, p_avail - p_out)
    q_out = 0.0
    if volt_var
        qpu = if v <= vv_v1
            Float64(vv_q_max_pu)
        elseif v < vv_v2
            Float64(vv_q_max_pu) * (vv_v2 - v) / (vv_v2 - vv_v1)
        elseif v <= vv_v3
            0.0
        elseif v < vv_v4
            -Float64(vv_q_max_pu) * (v - vv_v3) / (vv_v4 - vv_v3)
        else
            -Float64(vv_q_max_pu)
        end
        q_cap = sqrt(max(0.0, Float64(s_rated_mva)^2 - p_out^2))
        q_out = clamp(Float64(s_rated_mva) * qpu, -q_cap, q_cap)
    end
    return (t_cell_c = t_cell, p_avail_mw = p_avail, p_mw = p_out, q_mvar = q_out, curtailed_mw = p_curt)
end

"""
Independent discrete-timer reference for an OLTC voltage regulator acting on
an external measured voltage trace `v_meas_pu` (secondary-side regulation:
low voltage lowers tap `a = N_p / N_s`).
"""
function independent_oltc_delay_trace(
    v_meas_pu::AbstractVector{<:Real},
    dt_s::AbstractVector{<:Real};
    v_target_pu::Real = 1.02,
    deadband_pu::Real = 0.015,
    tap_init::Real = 1.0,
    tap_min::Real = 0.90,
    tap_max::Real = 1.10,
    tap_step::Real = 0.00625,
    delay_s::Real = 30.0,
)
    n = length(v_meas_pu)
    taps = Vector{Float64}(undef, n)
    tap = Float64(tap_init)
    timer = 0.0
    ops = 0
    hdb = 0.5 * Float64(deadband_pu)
    for k in 1:n
        v = Float64(v_meas_pu[k])
        dir = v < v_target_pu - hdb ? -1 : (v > v_target_pu + hdb ? 1 : 0)
        if dir == 0
            timer = 0.0
        else
            if timer * dir < 0.0
                timer = 0.0
            end
            timer += dir * Float64(dt_s[k])
            if abs(timer) >= Float64(delay_s) - 1.0e-12
                ntap = clamp(tap + dir * Float64(tap_step), Float64(tap_min), Float64(tap_max))
                if abs(ntap - tap) > 1.0e-12
                    tap = ntap
                    ops += 1
                    timer = 0.0
                end
            end
        end
        taps[k] = tap
    end
    return (taps = taps, total_ops = ops)
end

"""
Generate smooth deterministic diurnal QSTS profiles (load multiplier, clear-sky
irradiance W/m^2, ambient temperature C, wind speed m/s, and time-of-use tariff
USD/MWh) over an arbitrary calendar `times_s`.
"""
function diurnal_qsts_profiles(times_s::AbstractVector{<:Real})
    n = length(times_s)
    load_p = Vector{Float64}(undef, n)
    load_q = Vector{Float64}(undef, n)
    irr = Vector{Float64}(undef, n)
    temp_c = Vector{Float64}(undef, n)
    wind = Vector{Float64}(undef, n)
    tariff = Vector{Float64}(undef, n)

    for (k, ts) in enumerate(times_s)
        hr = mod(Float64(ts) / 3600.0, 24.0)
        # Double-peaked residential/commercial diurnal load curve (0.62 overnight, 1.18 evening peak)
        load_p[k] = 0.82 - 0.18 * cos(2π * (hr - 4.0) / 24.0) + 0.18 * exp(-0.5 * ((hr - 18.5) / 2.6)^2)
        load_q[k] = 0.92 * load_p[k] + 0.05
        # Clear-sky solar bell curve 06:00 - 18:00 peaking at 950 W/m^2
        if 6.0 <= hr <= 18.0
            irr[k] = 950.0 * sin(π * (hr - 6.0) / 12.0)^1.25
        else
            irr[k] = 0.0
        end
        temp_c[k] = 22.0 + 9.0 * sin(π * (hr - 8.0) / 12.0)
        wind[k] = 7.5 + 3.0 * cos(2π * (hr - 2.0) / 24.0)
        # TOU tariff: cheap overnight ($35), shoulder ($65), evening peak ($130)
        tariff[k] = if hr < 6.0 || hr >= 22.0
            35.0
        elseif 16.0 <= hr < 21.0
            130.0
        else
            65.0
        end
    end
    return (
        load_p = load_p,
        load_q = load_q,
        irradiance_w_m2 = irr,
        temperature_c = temp_c,
        wind_m_s = wind,
        tariff_per_mwh = tariff,
    )
end

end
