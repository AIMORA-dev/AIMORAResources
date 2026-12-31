module EquipmentSizingThermalReference

export independent_iec60287_ampacity,
       independent_ieee_c57_91_step_response

"""
    independent_iec60287_ampacity(...)

Independent closed-form IEC 60287-1-1 §1.4.1.1 continuous ampacity calculation.
Shares no production solver code.
"""
function independent_iec60287_ampacity(;
    r_dc_20_ohm_per_km::Float64,
    alpha20::Float64 = 0.00393,
    theta_max_c::Float64 = 90.0,
    ambient_c::Float64 = 20.0,
    ys_yp::Float64 = 0.02,
    w_d::Float64 = 0.0,
    n_cond::Int = 3,
    t1::Float64 = 0.45,
    t2::Float64 = 0.08,
    t3::Float64 = 0.10,
    t4::Float64 = 1.20,
    lam1::Float64 = 0.05,
    lam2::Float64 = 0.0,
)
    r_ac = (r_dc_20_ohm_per_km * 1e-3) * (1.0 + alpha20 * (theta_max_c - 20.0)) * (1.0 + ys_yp)
    num = (theta_max_c - ambient_c) - w_d * (0.5 * t1 + n_cond * (t2 + t3 + t4))
    den = r_ac * (t1 + n_cond * (1.0 + lam1) * t2 + n_cond * (1.0 + lam1 + lam2) * (t3 + t4))
    return sqrt(num / den)
end

"""
    independent_ieee_c57_91_step_response(...)

Independent closed-form analytical solution of IEEE Std C57.91-2011 Clause 7
top-oil and winding hot-spot step response from initial steady state at load `k0`
to step load `k1` over duration `t_hr` at constant ambient `ambient_c`.
"""
function independent_ieee_c57_91_step_response(;
    k0::Float64 = 0.5,
    k1::Float64 = 1.25,
    t_hr::Float64 = 4.0,
    ambient_c::Float64 = 30.0,
    r_ratio::Float64 = 5.0,
    d_to_r::Float64 = 55.0,
    d_h_r::Float64 = 25.0,
    tau_to_hr::Float64 = 3.0,
    tau_w_hr::Float64 = 0.10,
    n_exp::Float64 = 0.8,
    m_exp::Float64 = 0.8,
    k_harm::Float64 = 1.0,
    p_ec_r::Float64 = 0.15,
    ref_c::Float64 = 110.0,
)
    hm = (1.0 + k_harm * p_ec_r) / (1.0 + p_ec_r)
    d_to0 = d_to_r * (((k0^2 * hm) * r_ratio + 1.0) / (r_ratio + 1.0))^n_exp
    d_to1 = d_to_r * (((k1^2 * hm) * r_ratio + 1.0) / (r_ratio + 1.0))^n_exp
    d_h0  = d_h_r * (k0^2 * hm)^m_exp
    d_h1  = d_h_r * (k1^2 * hm)^m_exp

    d_to_t = d_to1 + (d_to0 - d_to1) * exp(-t_hr / tau_to_hr)
    d_h_t  = d_h1  + (d_h0  - d_h1)  * exp(-t_hr / tau_w_hr)
    theta_to = ambient_c + d_to_t
    theta_h  = theta_to + d_h_t
    faa = exp(15000.0 / (ref_c + 273.0) - 15000.0 / (theta_h + 273.0))
    return (top_oil_c = theta_to, hot_spot_c = theta_h, faa = faa)
end

end
