module RenewableMicrogridReference

export independent_ideal_pv_voc,
       independent_bess_1rc_constant_current_step,
       independent_two_gfm_droop_sharing

"""
    independent_ideal_pv_voc(i_ph, i_0, a1)

Exact analytical open-circuit voltage of an ideal single-diode PV cell/module
(`R_s = 0, R_sh = Inf`): `V_oc = a1 * ln(i_ph / i_0 + 1)`.
Shares no production solver code.
"""
function independent_ideal_pv_voc(i_ph::Float64, i_0::Float64, a1::Float64)
    return a1 * log(i_ph / i_0 + 1.0)
end

"""
    independent_bess_1rc_constant_current_step(...)

Exact closed-form 1-RC Thevenin polarization voltage `V_rc(t)` and lumped pack
temperature rise under constant current `I` over duration `t_s`.
"""
function independent_bess_1rc_constant_current_step(;
    i_a::Float64,
    r0::Float64,
    r1::Float64,
    c1::Float64,
    t_s::Float64,
)
    tau_rc = r1 * c1
    v_rc_t = i_a * r1 * (1.0 - exp(-t_s / tau_rc))
    return (v_rc_v = v_rc_t, p_r0_w = i_a^2 * r0)
end

"""
    independent_two_gfm_droop_sharing(p_set1, p_set2, s1, s2, m1, m2, p_load, f0)

Exact steady-state island frequency deviation and active-power dispatch of two
parallel GFM inverters under proportional P-f droop (`P_k = P_set_k - (S_k/m_k)*df_pu`).
"""
function independent_two_gfm_droop_sharing(;
    p_set1::Float64,
    p_set2::Float64,
    s1::Float64,
    s2::Float64,
    m1::Float64,
    m2::Float64,
    p_load::Float64,
    f0::Float64 = 60.0,
)
    g1 = s1 / m1
    g2 = s2 / m2
    df_pu = (p_set1 + p_set2 - p_load) / (g1 + g2)
    p1 = p_set1 - g1 * df_pu
    p2 = p_set2 - g2 * df_pu
    return (f_ss_hz = f0 * (1.0 + df_pu), p1_mw = p1, p2_mw = p2)
end

end
