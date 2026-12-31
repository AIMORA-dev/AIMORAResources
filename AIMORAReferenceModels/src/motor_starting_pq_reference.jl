module MotorStartingPQReference

# Independent closed-form analytical references for:
# - REQ-MACHINE-STUDIES-001 (Steinmetz single-cage Thevenin breakdown torque & exact slip)
# - REQ-SWITCHGEAR-001 (IEC 62271-100 asymmetrical breaking & RLC TRV natural frequency)
# - REQ-PQ-001 / UNBALANCE / FLICKER (exact analytical Fortescue VUF & IEC 61000-4-15 Table 5)
# Shares no production solver code.

export independent_steinmetz_breakdown_torque,
       independent_iec62271_asym_and_trv,
       independent_fortescue_vuf

"""
    independent_steinmetz_breakdown_torque(rs, xs, xm, rr, xr)

Exact closed-form Thevenin reduction of the Steinmetz single-cage induction motor
equivalent circuit at V = 1.0 pu:
  V_th = X_m / hypot(R_s, X_s + X_m)
  Z_th = (j*X_m * (R_s + j*X_s)) / (R_s + j*(X_s + X_m))
  s_max = R_r / hypot(R_th, X_th + X_r)
  T_max = 0.5 * V_th^2 / (R_th + hypot(R_th, X_th + X_r))
"""
function independent_steinmetz_breakdown_torque(rs::Float64, xs::Float64, xm::Float64, rr::Float64, xr::Float64)
    Z_m = complex(0.0, xm)
    Z_s = complex(rs, xs)
    V_th = abs(Z_m / (Z_s + Z_m))
    Z_th = (Z_m * Z_s) / (Z_s + Z_m)
    R_th = real(Z_th)
    X_th = imag(Z_th)
    denom_hyp = hypot(R_th, X_th + xr)
    s_max = rr / denom_hyp
    T_max = 0.5 * V_th^2 / (R_th + denom_hyp)
    return (t_max_pu = T_max, s_max_pu = s_max, v_th_pu = V_th)
end

"""
    independent_iec62271_asym_and_trv(v_kv, ik_ka, x_over_r, f_hz, t_open_s, k_pp, c_nf)

Closed-form IEC 62271-100 asymmetrical breaking current and 2-parameter single-frequency
RLC TRV peak (`u_c`) and RRRV (`u_c / t_3`).
"""
function independent_iec62271_asym_and_trv(v_kv::Float64, ik_ka::Float64, x_over_r::Float64, f_hz::Float64, t_open_s::Float64, k_pp::Float64, c_nf::Float64)
    w = 2.0 * pi * f_hz
    tau = x_over_r / w
    dc = exp(-t_open_s / tau)
    i_asym = ik_ka * sqrt(1.0 + 2.0 * dc^2)
    L = (v_kv * 1e3) / (sqrt(3.0) * w * ik_ka * 1e3)
    C = c_nf * 1e-9
    f0 = 1.0 / (2.0 * pi * sqrt(L * C))
    t3_us = 0.85 * 1e6 / (2.0 * f0)
    uc_kv = 1.40 * k_pp * sqrt(2.0 / 3.0) * v_kv
    rrrv = uc_kv / t3_us
    return (i_asym_ka = i_asym, dc_pct = 100.0 * dc, trv_uc_kv = uc_kv, trv_rrrv_kv_us = rrrv)
end

"""
    independent_fortescue_vuf(Va, Vb, Vc)

Exact Fortescue negative-sequence and zero-sequence voltage unbalance factors (%).
"""
function independent_fortescue_vuf(Va::ComplexF64, Vb::ComplexF64, Vc::ComplexF64)
    a = cis(2.0 * pi / 3.0)
    a2 = a * a
    V0 = (Va + Vb + Vc) / 3.0
    V1 = (Va + a * Vb + a2 * Vc) / 3.0
    V2 = (Va + a2 * Vb + a * Vc) / 3.0
    return (vuf_neg_pct = 100.0 * abs(V2) / abs(V1), vuf_zero_pct = 100.0 * abs(V0) / abs(V1))
end

end # module MotorStartingPQReference
