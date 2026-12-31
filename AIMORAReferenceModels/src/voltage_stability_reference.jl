module VoltageStabilityReference

export two_bus_radial_pv_nose,
       two_bus_radial_voltages,
       two_bus_radial_qv_point,
       two_bus_reduced_vq_eigenvalue,
       ieee14_voltage_stability_benchmark_data

"""
Exact closed-form Saddle-Node Bifurcation (SNB) nose point `(p_max_pu, q_max_pu, v_nose_pu)`
for a 2-bus radial link with sending-end voltage `E` pu, series impedance `R + jX` pu,
and constant power-factor receiving load `Q = P * tan_phi`.
"""
function two_bus_radial_pv_nose(; E::Real = 1.0, R::Real = 0.0, X::Real = 0.25, tan_phi::Real = 0.0)
    Ef = Float64(E); Rf = Float64(R); Xf = Float64(X); tf = Float64(tan_phi)
    Z = hypot(Rf, Xf)
    sec_phi = hypot(1.0, tf)
    denom = 2.0 * (Rf + Xf * tf + Z * sec_phi)
    p_max = (Ef * Ef) / denom
    q_max = p_max * tf
    v_nose = sqrt(p_max * Z * sec_phi)
    return (p_max_pu = p_max, q_max_pu = q_max, v_nose_pu = v_nose)
end

"""
Exact closed-form upper (`v_upper_pu`) and lower (`v_lower_pu`) receiving-end
voltage branches for a 2-bus radial link `(E, R, X)` delivering `(P, Q)` pu.
Returns `feasible = false` when beyond the saddle-node bifurcation boundary.
"""
function two_bus_radial_voltages(; E::Real = 1.0, R::Real = 0.0, X::Real = 0.25, P::Real, Q::Real)
    Ef = Float64(E); Rf = Float64(R); Xf = Float64(X); Pf = Float64(P); Qf = Float64(Q)
    Z2 = Rf * Rf + Xf * Xf
    b = Ef * Ef - 2.0 * (Pf * Rf + Qf * Xf)
    disc = b * b - 4.0 * Z2 * (Pf * Pf + Qf * Qf)
    if disc < -1.0e-12 || b < 0.0
        return (feasible = false, v_upper_pu = NaN, v_lower_pu = NaN)
    end
    sd = sqrt(max(0.0, disc))
    u_hi = 0.5 * (b + sd)
    u_lo = 0.5 * (b - sd)
    return (feasible = true, v_upper_pu = sqrt(max(0.0, u_hi)), v_lower_pu = sqrt(max(0.0, u_lo)))
end

"""
Exact closed-form Q-V curve point `q_fict_pu(V)` (reactive injection required from
a fictitious synchronous condenser to hold receiving bus voltage `V` pu while serving
active load `P` and reactive load `Q_load` across impedance `R + jX` from voltage `E`).
Also computes analytical minimum `q_min_pu`, `v_crit_pu`, and reactive margin `-q_min_pu`.
"""
function two_bus_radial_qv_point(; E::Real = 1.0, R::Real = 0.0, X::Real = 0.25, P::Real, Q_load::Real, V::Real)
    Ef = Float64(E); Rf = Float64(R); Xf = Float64(X); Pf = Float64(P); Ql = Float64(Q_load); Vf = Float64(V)
    Z2 = Rf * Rf + Xf * Xf
    rad = Ef * Ef * Z2 * Vf * Vf - (Rf * Vf * Vf + Z2 * Pf)^2
    rad < 0.0 && return (feasible = false, q_fict_pu = NaN, q_net_pu = NaN)
    q_net = (-Xf * Vf * Vf + sqrt(rad)) / Z2
    return (feasible = true, q_fict_pu = Ql - q_net, q_net_pu = q_net)
end

"""
Exact analytical scalar reduced V-Q Jacobian eigenvalue `mu = dQ/dV - (dQ/dth)(dP/dth)^-1(dP/dV)`
at the upper-branch operating point of a 2-bus radial link `(E, R, X, P, Q_load)`.
"""
function two_bus_reduced_vq_eigenvalue(; E::Real = 1.0, R::Real = 0.0, X::Real = 0.25, P::Real, Q_load::Real)
    sol = two_bus_radial_voltages(E = E, R = R, X = X, P = P, Q = Q_load)
    sol.feasible || return (feasible = false, v_pu = NaN, delta_rad = NaN, mu_vq = NaN)
    V = sol.v_upper_pu
    Ef = Float64(E); Rf = Float64(R); Xf = Float64(X); Pf = Float64(P); Qf = Float64(Q_load)
    Z2 = Rf * Rf + Xf * Xf
    G = Rf / Z2
    B = -Xf / Z2
    # Recover exact angle delta from (P + jQ)(R - jX) + V^2 = E*V*exp(j*delta)
    rhs = ComplexF64(Pf, Qf) * ComplexF64(Rf, -Xf) + V * V
    delta = angle(rhs) # receiving bus angle relative to sending bus 0 (note: rhs = E*V*exp(-j*th2) so th2 = -angle(rhs))
    th2 = -delta
    # Bus 2 injected power into network: P_calc = -P, Q_calc = -Q
    # Y_22 = G + jB, Y_21 = -(G + jB)
    # Exact polar Jacobian at bus 2:
    P2 = -Pf
    Q2 = -Qf
    j_pth = -Q2 - B * V * V
    j_pv  = P2 / V + G * V
    j_qth = P2 - G * V * V
    j_qv  = Q2 / V - B * V
    mu = j_qv - (j_qth / j_pth) * j_pv
    return (feasible = true, v_pu = V, delta_rad = th2, mu_vq = mu)
end

"""
Canonical open IEEE 14-bus transmission benchmark dataset (base 100 MVA, 60 Hz)
with explicit generator reactive limits, switched shunt at B9, and transformer taps.
"""
function ieee14_voltage_stability_benchmark_data()
    buses = [
        (id = "B1",  kv = 138.0, type = :slack, v0 = 1.060),
        (id = "B2",  kv = 138.0, type = :pv,    v0 = 1.045),
        (id = "B3",  kv = 138.0, type = :pv,    v0 = 1.010),
        (id = "B4",  kv = 138.0, type = :pq,    v0 = 1.000),
        (id = "B5",  kv = 138.0, type = :pq,    v0 = 1.000),
        (id = "B6",  kv = 13.8,  type = :pv,    v0 = 1.070),
        (id = "B7",  kv = 13.8,  type = :pq,    v0 = 1.000),
        (id = "B8",  kv = 18.0,  type = :pv,    v0 = 1.090),
        (id = "B9",  kv = 13.8,  type = :pq,    v0 = 1.000),
        (id = "B10", kv = 13.8,  type = :pq,    v0 = 1.000),
        (id = "B11", kv = 13.8,  type = :pq,    v0 = 1.000),
        (id = "B12", kv = 13.8,  type = :pq,    v0 = 1.000),
        (id = "B13", kv = 13.8,  type = :pq,    v0 = 1.000),
        (id = "B14", kv = 13.8,  type = :pq,    v0 = 1.000),
    ]
    generators = [
        (id = "G1", bus = "B1", p_mw = 232.4, v_sp = 1.060, q_min = -40.0, q_max = 100.0, slack_w = 1.0),
        (id = "G2", bus = "B2", p_mw =  40.0, v_sp = 1.045, q_min = -40.0, q_max =  50.0, slack_w = 0.0),
        (id = "G3", bus = "B3", p_mw =   0.0, v_sp = 1.010, q_min =   0.0, q_max =  40.0, slack_w = 0.0),
        (id = "G6", bus = "B6", p_mw =   0.0, v_sp = 1.070, q_min =  -6.0, q_max =  24.0, slack_w = 0.0),
        (id = "G8", bus = "B8", p_mw =   0.0, v_sp = 1.090, q_min =  -6.0, q_max =  24.0, slack_w = 0.0),
    ]
    loads = [
        (id = "L2",  bus = "B2",  p_mw = 21.7, q_mvar = 12.7),
        (id = "L3",  bus = "B3",  p_mw = 94.2, q_mvar = 19.0),
        (id = "L4",  bus = "B4",  p_mw = 47.8, q_mvar = -3.9),
        (id = "L5",  bus = "B5",  p_mw =  7.6, q_mvar =  1.6),
        (id = "L6",  bus = "B6",  p_mw = 11.2, q_mvar =  7.5),
        (id = "L9",  bus = "B9",  p_mw = 29.5, q_mvar = 16.6),
        (id = "L10", bus = "B10", p_mw =  9.0, q_mvar =  5.8),
        (id = "L11", bus = "B11", p_mw =  3.5, q_mvar =  1.8),
        (id = "L12", bus = "B12", p_mw =  6.1, q_mvar =  1.6),
        (id = "L13", bus = "B13", p_mw = 13.5, q_mvar =  5.8),
        (id = "L14", bus = "B14", p_mw = 14.9, q_mvar =  5.0),
    ]
    shunts = [
        (id = "SH9", bus = "B9", g_mw = 0.0, b_mvar = 19.0),
    ]
    branches = [
        (id = "L1_2",   from = "B1",  to = "B2",  r = 0.01938, x = 0.05917, b = 0.0528, tap = 1.000),
        (id = "L1_5",   from = "B1",  to = "B5",  r = 0.05403, x = 0.22304, b = 0.0492, tap = 1.000),
        (id = "L2_3",   from = "B2",  to = "B3",  r = 0.04699, x = 0.19797, b = 0.0438, tap = 1.000),
        (id = "L2_4",   from = "B2",  to = "B4",  r = 0.05811, x = 0.17632, b = 0.0340, tap = 1.000),
        (id = "L2_5",   from = "B2",  to = "B5",  r = 0.05695, x = 0.17388, b = 0.0346, tap = 1.000),
        (id = "L3_4",   from = "B3",  to = "B4",  r = 0.06701, x = 0.17103, b = 0.0128, tap = 1.000),
        (id = "L4_5",   from = "B4",  to = "B5",  r = 0.01335, x = 0.04211, b = 0.0000, tap = 1.000),
        (id = "T4_7",   from = "B4",  to = "B7",  r = 0.00000, x = 0.20912, b = 0.0000, tap = 0.978),
        (id = "T4_9",   from = "B4",  to = "B9",  r = 0.00000, x = 0.55618, b = 0.0000, tap = 0.969),
        (id = "T5_6",   from = "B5",  to = "B6",  r = 0.00000, x = 0.25202, b = 0.0000, tap = 0.932),
        (id = "L6_11",  from = "B6",  to = "B11", r = 0.09498, x = 0.19890, b = 0.0000, tap = 1.000),
        (id = "L6_12",  from = "B6",  to = "B12", r = 0.12291, x = 0.25581, b = 0.0000, tap = 1.000),
        (id = "L6_13",  from = "B6",  to = "B13", r = 0.06615, x = 0.13027, b = 0.0000, tap = 1.000),
        (id = "L7_8",   from = "B7",  to = "B8",  r = 0.00000, x = 0.17615, b = 0.0000, tap = 1.000),
        (id = "L7_9",   from = "B7",  to = "B9",  r = 0.00000, x = 0.11001, b = 0.0000, tap = 1.000),
        (id = "L9_10",  from = "B9",  to = "B10", r = 0.03181, x = 0.08450, b = 0.0000, tap = 1.000),
        (id = "L9_14",  from = "B9",  to = "B14", r = 0.12711, x = 0.27038, b = 0.0000, tap = 1.000),
        (id = "L10_11", from = "B10", to = "B11", r = 0.08205, x = 0.19207, b = 0.0000, tap = 1.000),
        (id = "L12_13", from = "B12", to = "B13", r = 0.22092, x = 0.19988, b = 0.0000, tap = 1.000),
        (id = "L13_14", from = "B13", to = "B14", r = 0.17093, x = 0.34802, b = 0.0000, tap = 1.000),
    ]
    return (base_mva = 100.0, frequency_hz = 60.0, buses = buses, generators = generators, loads = loads, shunts = shunts, branches = branches)
end

end
