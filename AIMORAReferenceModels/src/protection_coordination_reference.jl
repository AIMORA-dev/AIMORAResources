module ProtectionCoordinationReference

export independent_inverse_relay_time,
       independent_loglog_fuse_time,
       independent_ct_knee_ratio,
       independent_iec_60949_cable_withstand,
       independent_ieee_c57_109_xfmr_withstand

"""
    independent_inverse_relay_time(family, I_ka, I_pickup_ka, tms)

Independent closed-form IEC 60255-151:2009 / IEEE C37.112-2018 inverse-time
overcurrent relay operating time in seconds.
"""
function independent_inverse_relay_time(family::Symbol, i_ka::Real, i_pickup_ka::Real, tms::Real)
    M = Float64(i_ka) / Float64(i_pickup_ka)
    M <= 1.0 && return Inf
    if family == :iec_standard_inverse
        return Float64(tms) * (0.14 / (M^0.02 - 1.0))
    elseif family == :iec_very_inverse
        return Float64(tms) * (13.5 / (M - 1.0))
    elseif family == :iec_extremely_inverse
        return Float64(tms) * (80.0 / (M^2 - 1.0))
    elseif family == :iec_long_time_inverse
        return Float64(tms) * (120.0 / (M - 1.0))
    elseif family == :ieee_moderately_inverse
        return Float64(tms) * (0.0515 / (M^0.02 - 1.0) + 0.114)
    elseif family == :ieee_very_inverse
        return Float64(tms) * (19.61 / (M^2 - 1.0) + 0.491)
    elseif family == :ieee_extremely_inverse
        return Float64(tms) * (28.2 / (M^2 - 1.0) + 0.1217)
    else
        error("unsupported curve family: $family")
    end
end

"""
    independent_loglog_fuse_time(currents_ka, times_s, i_ka)

Independent power-law log-log interpolation `t = t1 * (I/I1)^k` on tabulated
fuse MMT or TCT data.
"""
function independent_loglog_fuse_time(currents_ka::AbstractVector{<:Real}, times_s::AbstractVector{<:Real}, i_ka::Real)
    x = Float64(i_ka)
    x < currents_ka[1] && return Inf
    x >= currents_ka[end] && return Float64(times_s[end])
    for j in 1:(length(currents_ka) - 1)
        x1, x2 = Float64(currents_ka[j]), Float64(currents_ka[j + 1])
        if x1 <= x <= x2
            t1, t2 = Float64(times_s[j]), Float64(times_s[j + 1])
            slope = log(t2 / t1) / log(x2 / x1)
            return t1 * (x / x1)^slope
        end
    end
    return Float64(times_s[end])
end

"""
    independent_ct_knee_ratio(i_ka, ct_ratio, r_ct_ohm, z_burden_ohm, x_over_r, v_knee_v)

Independent IEEE C37.110 CT knee-point saturation voltage ratio
`V_req / V_knee = (I_prim / N) * (R_ct + Z_b) * (1 + X/R) / V_knee`.
"""
function independent_ct_knee_ratio(
    i_ka::Real, ct_ratio::Real, r_ct_ohm::Real, z_burden_ohm::Real, x_over_r::Real, v_knee_v::Real,
)
    i_sec = (Float64(i_ka) * 1000.0) / Float64(ct_ratio)
    v_req = i_sec * (Float64(r_ct_ohm) + Float64(z_burden_ohm)) * (1.0 + max(0.0, Float64(x_over_r)))
    return v_req / Float64(v_knee_v)
end

"""
    independent_iec_60949_cable_withstand(area_mm2, i_ka; conductor=:copper, theta_i=90.0, theta_f=250.0)

Independent IEC 60949:1988 adiabatic cable thermal withstand `(k_factor, i2t_ka2s, t_max_s)`.
"""
function independent_iec_60949_cable_withstand(
    area_mm2::Real, i_ka::Real;
    conductor::Symbol = :copper, theta_i::Real = 90.0, theta_f::Real = 250.0,
)
    sigma_c, beta, rho20 = conductor == :copper ?
        (3.45e6, 234.5, 1.7241e-8) :
        (2.5e6, 228.0, 2.8264e-8)
    K = sqrt((sigma_c * (beta + 20.0) / (rho20 * 1e12)) * log((Float64(theta_f) + beta) / (Float64(theta_i) + beta)))
    i2t_limit = (K * Float64(area_mm2) / 1000.0)^2
    return (k_factor = K, i2t_ka2s = i2t_limit, t_withstand_s = i2t_limit / Float64(i_ka)^2)
end

"""
    independent_ieee_c57_109_xfmr_withstand(rated_mva, rated_kv_ll, z_pu, i_ka; category=2, frequent_faults=true, delta_wye_slg_factor=1.0)

Independent IEEE C57.109-1993 liquid-immersed transformer through-fault
withstand time and `I^2*t` limit.
"""
function independent_ieee_c57_109_xfmr_withstand(
    rated_mva::Real, rated_kv_ll::Real, z_pu::Real, i_ka::Real;
    category::Integer = 2, frequent_faults::Bool = true, delta_wye_slg_factor::Real = 1.0,
)
    i_base = (Float64(rated_mva) / (sqrt(3.0) * Float64(rated_kv_ll))) * Float64(delta_wye_slg_factor)
    i_max = i_base / Float64(z_pu)
    k_therm = 1250.0 * i_base^2
    k_mech = 2.0 * i_max^2
    knee = category == 2 ? 0.7 : 0.5
    i2t_limit = (category > 1 && frequent_faults && Float64(i_ka) >= knee * i_max) ? min(k_mech, k_therm) : k_therm
    return (i_base_ka = i_base, i_max_ka = i_max, i2t_ka2s = i2t_limit, t_withstand_s = i2t_limit / Float64(i_ka)^2)
end

end
