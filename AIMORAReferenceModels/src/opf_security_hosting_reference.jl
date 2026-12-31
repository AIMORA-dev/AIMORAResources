module OPFSecurityHostingReference

export independent_3bus_congested_dc_opf,
       independent_3bus_lodf_triangle,
       independent_2bus_radial_hosting_overvoltage

"""
    independent_3bus_congested_dc_opf(pd3, f13_max, c2_1, c1_1, c2_2, c1_2)

Closed-form analytical solution for a symmetric 3-bus equilateral triangle
(`x12 = x13 = x23`) with generators G1 at B1 and G2 at B2 serving load `pd3` at
B3 and thermal limit `f13_max` on line L13.
By symmetry of equal reactances, `f13 = (2*P1 + P2)/3 = (P1 + pd3)/3`!
"""
function independent_3bus_congested_dc_opf(
    pd3::Real, f13_max::Real, c2_1::Real, c1_1::Real, c2_2::Real, c1_2::Real,
)
    # Unconstrained economic dispatch: 2*c2_1*P1 + c1_1 = 2*c2_2*(pd3 - P1) + c1_2
    p1_unc = (2.0 * Float64(c2_2) * Float64(pd3) + Float64(c1_2) - Float64(c1_1)) / (2.0 * (Float64(c2_1) + Float64(c2_2)))
    p1_lim = 3.0 * Float64(f13_max) - Float64(pd3)
    if p1_unc <= p1_lim
        p1 = p1_unc
        p2 = Float64(pd3) - p1
        lmp = 2.0 * Float64(c2_1) * p1 + Float64(c1_1)
        return (p1 = p1, p2 = p2, lmp1 = lmp, lmp2 = lmp, lmp3 = lmp, mu13 = 0.0, congested = false)
    else
        # Binding f13 = (2*P1 + P2)/3 = (P1 + pd3)/3 = f13_max => P1 = 3*f13_max - pd3, P2 = 2*pd3 - 3*f13_max
        p1 = p1_lim
        p2 = Float64(pd3) - p1
        mc1 = 2.0 * Float64(c2_1) * p1 + Float64(c1_1)
        mc2 = 2.0 * Float64(c2_2) * p2 + Float64(c1_2)
        # From KKT: LMP1 = mc1, LMP2 = mc2; PTDF_{13, 1->3} = 2/3, PTDF_{13, 2->3} = 1/3
        # LMP1 = LMP3 - (2/3)*mu13, LMP2 = LMP3 - (1/3)*mu13 => (1/3)*mu13 = LMP2 - LMP1 => mu13 = 3*(mc2 - mc1)
        mu13 = 3.0 * (mc2 - mc1)
        lmp3 = mc2 + (1.0 / 3.0) * mu13
        return (p1 = p1, p2 = p2, lmp1 = mc1, lmp2 = mc2, lmp3 = lmp3, mu13 = mu13, congested = true)
    end
end

"""
    independent_3bus_lodf_triangle()

Exact analytical LODF for an equal-reactance 3-bus triangle: when any single
line opens, 100% of its pre-outage flow transfers onto the remaining 2-line path
(`|LODF| = 1.0`).
"""
independent_3bus_lodf_triangle() = 1.0

"""
    independent_2bus_radial_hosting_overvoltage(r_pu, x_pu, base_mva, v_slack, v_max)

Exact closed-form unity-power-factor active power injection `P_inj_mw` at the
receiving end of a radial lossless-shunt feeder (`r_pu + j*x_pu`) that raises
receiving-end voltage magnitude to exactly `v_max`:
From `V_s^2 = (V_r - P*r/V_r)^2 + (P*x/V_r)^2` (for unity PF, `Q=0`), solve
quadratic `(r^2 + x^2) P^2 - 2 r V_r^2 P + V_r^2 (V_r^2 - V_s^2) = 0`.
"""
function independent_2bus_radial_hosting_overvoltage(r_pu::Real, x_pu::Real, base_mva::Real, v_slack::Real, v_max::Real)
    r = Float64(r_pu); x = Float64(x_pu); vr = Float64(v_max); vs = Float64(v_slack)
    z2 = r^2 + x^2
    a = z2
    b = -2.0 * r * vr^2
    c = vr^2 * (vr^2 - vs^2)
    disc = b^2 - 4.0 * a * c
    disc < 0.0 && return 0.0
    # Take smaller positive root (high-voltage operating branch)
    p_pu = (-b - sqrt(disc)) / (2.0 * a)
    return p_pu * Float64(base_mva)
end

end
