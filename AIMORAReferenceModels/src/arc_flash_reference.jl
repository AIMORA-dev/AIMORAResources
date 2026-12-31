module ArcFlashReference

export independent_lee_ac_arc_flash,
       independent_dc_max_power_arc_flash,
       independent_dc_stokes_oppenlander_bisect

const J_PER_CAL = 4.184

"""
    independent_lee_ac_arc_flash(v_kv, i_bf_ka, t_s, wd_mm; e_th_j_cm2=5.0)

Independent closed-form Ralph Lee (1982) open-air AC arc-flash incident energy
and arc-flash boundary (`E = 2.142e6 * V_kV * I_bf_kA * t / D_mm^2`).
"""
function independent_lee_ac_arc_flash(v_kv::Real, i_bf_ka::Real, t_s::Real, wd_mm::Real; e_th_j_cm2::Real = 5.0)
    e_j = 2.142e6 * Float64(v_kv) * Float64(i_bf_ka) * Float64(t_s) / (Float64(wd_mm)^2)
    afb_mm = sqrt(2.142e6 * Float64(v_kv) * Float64(i_bf_ka) * Float64(t_s) / Float64(e_th_j_cm2))
    return (e_j_cm2 = e_j, e_cal_cm2 = e_j / J_PER_CAL, afb_mm = afb_mm)
end

"""
    independent_dc_max_power_arc_flash(v_dc, i_bf_ka, t_s, wd_mm; k_enc=3.0, e_th_j_cm2=5.0)

Independent closed-form Ammerman/Doan maximum-power DC arc-flash calculation
(`P_arc = 0.25 * V_dc * I_bf`, spherical radiation flux `k_enc * P * t / (4*pi*D^2)`).
"""
function independent_dc_max_power_arc_flash(
    v_dc::Real, i_bf_ka::Real, t_s::Real, wd_mm::Real;
    k_enc::Real = 3.0, e_th_j_cm2::Real = 5.0,
)
    p_arc_w = 0.25 * Float64(v_dc) * (Float64(i_bf_ka) * 1000.0)
    d_cm = Float64(wd_mm) / 10.0
    e_j = (Float64(k_enc) * p_arc_w * Float64(t_s)) / (4.0 * pi * d_cm^2)
    afb_mm = 10.0 * sqrt((Float64(k_enc) * p_arc_w * Float64(t_s)) / (4.0 * pi * Float64(e_th_j_cm2)))
    return (i_arc_ka = 0.5 * Float64(i_bf_ka), v_arc_v = 0.5 * Float64(v_dc), p_arc_mw = p_arc_w / 1e6,
            e_j_cm2 = e_j, e_cal_cm2 = e_j / J_PER_CAL, afb_mm = afb_mm)
end

"""
    independent_dc_stokes_oppenlander_bisect(v_dc, i_bf_ka, gap_mm, t_s, wd_mm; k_enc=3.0, e_th_j_cm2=5.0)

Independent scalar bisection reference for the Stokes & Oppenlander (1991)
nonlinear DC series arc equation `V_dc - I*R_sys - (20 + 0.534*g)*I^0.12 = 0`.
"""
function independent_dc_stokes_oppenlander_bisect(
    v_dc::Real, i_bf_ka::Real, gap_mm::Real, t_s::Real, wd_mm::Real;
    k_enc::Real = 3.0, e_th_j_cm2::Real = 5.0,
)
    v = Float64(v_dc)
    i_bf_a = Float64(i_bf_ka) * 1000.0
    r_sys = v / i_bf_a
    k_g = 20.0 + 0.534 * Float64(gap_mm)
    f(i) = v - i * r_sys - k_g * (i^0.12)
    if f(10.0) <= 0.0
        return (sustained = false, i_arc_ka = 0.0, v_arc_v = 0.0, e_j_cm2 = 0.0, e_cal_cm2 = 0.0, afb_mm = 0.0)
    end
    lo, hi = 10.0, i_bf_a
    for _ in 1:100
        mid = 0.5 * (lo + hi)
        if f(mid) > 0.0
            lo = mid
        else
            hi = mid
        end
    end
    i_arc = 0.5 * (lo + hi)
    v_arc = k_g * (i_arc^0.12)
    p_arc_w = v_arc * i_arc
    d_cm = Float64(wd_mm) / 10.0
    e_j = (Float64(k_enc) * p_arc_w * Float64(t_s)) / (4.0 * pi * d_cm^2)
    afb_mm = 10.0 * sqrt((Float64(k_enc) * p_arc_w * Float64(t_s)) / (4.0 * pi * Float64(e_th_j_cm2)))
    return (sustained = true, i_arc_ka = i_arc / 1000.0, v_arc_v = v_arc, e_j_cm2 = e_j, e_cal_cm2 = e_j / J_PER_CAL, afb_mm = afb_mm)
end

end
