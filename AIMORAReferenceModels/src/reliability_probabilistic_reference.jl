module ReliabilityProbabilisticReference

export independent_radial_2section_reliability,
       independent_parallel_2branch_cutset,
       independent_3unit_copt_exact,
       independent_2bus_gaussian_voltage_linear_approx

"""
    independent_radial_2section_reliability(...)

Exact closed-form IEEE 1366 / Billinton reliability equations for a 2-section
radial feeder (`SUB --S1--> LP1 --S2--> LP2`) with optional isolating switches
and optional normally-open tie switch backfeeding `LP2` (within transfer limit).
Shares no production solver code.
"""
function independent_radial_2section_reliability(;
    n1::Int = 100,
    l1_kw::Float64 = 200.0,
    n2::Int = 200,
    l2_kw::Float64 = 400.0,
    lam1::Float64 = 0.2,
    r1::Float64 = 4.0,
    s1::Float64 = 0.5,
    lam2::Float64 = 0.3,
    r2::Float64 = 5.0,
    s2::Float64 = 0.5,
    switching_enabled::Bool = true,
    has_tie_at_lp2::Bool = false,
    tie_sw_hr::Float64 = 0.5,
)
    # Fault on S1:
    #   LP1 is downstream of S1: if tie backfeeds both LP1+LP2 -> max(s1, tie_sw_hr), else r1
    #   LP2 is downstream of S1: if tie backfeeds both LP1+LP2 -> max(s1, tie_sw_hr), else r1
    t1_s1 = (switching_enabled && has_tie_at_lp2) ? max(s1, tie_sw_hr) : r1
    t2_s1 = (switching_enabled && has_tie_at_lp2) ? max(s1, tie_sw_hr) : r1

    # Fault on S2:
    #   LP1 is upstream of S2: isolated in s2 if switching_enabled, else r2
    #   LP2 is downstream of S2: restored via tie in max(s2, tie_sw_hr) if tie available, else r2
    t1_s2 = switching_enabled ? s2 : r2
    t2_s2 = (switching_enabled && has_tie_at_lp2) ? max(s2, tie_sw_hr) : r2

    lam_lp1 = lam1 + lam2
    lam_lp2 = lam1 + lam2
    u_lp1 = lam1 * t1_s1 + lam2 * t1_s2
    u_lp2 = lam1 * t2_s1 + lam2 * t2_s2

    ntot = n1 + n2
    saifi = (lam_lp1 * n1 + lam_lp2 * n2) / ntot
    saidi = (u_lp1 * n1 + u_lp2 * n2) / ntot
    caidi = saidi / saifi
    asai = 1.0 - saidi / 8760.0
    ens = l1_kw * u_lp1 + l2_kw * u_lp2
    return (saifi = saifi, saidi_hr = saidi, caidi_hr = caidi, asai = asai, ens_kwh_per_yr = ens)
end

"""
    independent_parallel_2branch_cutset(lam1, r1, lam2, r2)

Exact Billinton 2nd-order minimal cut-set reliability for two parallel
repairable feeders supplying one load point.
"""
function independent_parallel_2branch_cutset(lam1::Float64, r1::Float64, lam2::Float64, r2::Float64)
    lam12 = (lam1 * lam2 * (r1 + r2)) / 8760.0
    r12 = (r1 * r2) / (r1 + r2)
    u12 = lam12 * r12
    return (lambda_per_yr = lam12, r_hr = r12, u_hr_per_yr = u12)
end

"""
    independent_3unit_copt_exact(caps_mw, fors, load_mw)

Direct brute-force 2^3 = 8-state enumeration of HL-I LOLP, LOLE (hr/yr),
and EENS (MWh/yr) for a 3-generator system serving constant load `load_mw`.
"""
function independent_3unit_copt_exact(
    caps_mw::NTuple{3, Float64},
    fors::NTuple{3, Float64},
    load_mw::Float64,
)
    lolp = 0.0
    eens_hr = 0.0
    for b1 in 0:1, b2 in 0:1, b3 in 0:1
        p = (b1 == 1 ? 1.0 - fors[1] : fors[1]) *
            (b2 == 1 ? 1.0 - fors[2] : fors[2]) *
            (b3 == 1 ? 1.0 - fors[3] : fors[3])
        c = b1 * caps_mw[1] + b2 * caps_mw[2] + b3 * caps_mw[3]
        if c < load_mw - 1e-12
            lolp += p
            eens_hr += p * (load_mw - c)
        end
    end
    return (lolp = lolp, lole_hr_per_yr = 8760.0 * lolp, eens_mwh_per_yr = 8760.0 * eens_hr)
end

"""
    independent_2bus_gaussian_voltage_linear_approx(...)

First-order analytical mean and standard deviation of receiving-end bus voltage
on a 2-bus radial link with correlated Gaussian active/reactive loads (P, Q).
"""
function independent_2bus_gaussian_voltage_linear_approx(;
    v_slack::Float64 = 1.0,
    r_pu::Float64 = 0.02,
    x_pu::Float64 = 0.06,
    base_mva::Float64 = 100.0,
    mu_p_mw::Float64 = 40.0,
    sd_p_mw::Float64 = 8.0,
    mu_q_mvar::Float64 = 15.0,
    sd_q_mvar::Float64 = 3.0,
    rho_pq::Float64 = 0.8,
)
    # Exact 2-bus receiving voltage at mean (P, Q) via quadratic in V^2
    function exact_v2(p_mw::Float64, q_mvar::Float64)
        p = p_mw / base_mva
        q = q_mvar / base_mva
        z2 = r_pu^2 + x_pu^2
        # V^4 + (2*(r*P + x*Q) - Vs^2)*V^2 + z2*(P^2 + Q^2) = 0
        b = 2.0 * (r_pu * p + x_pu * q) - v_slack^2
        c = z2 * (p^2 + q^2)
        disc = max(0.0, b^2 - 4.0 * c)
        return sqrt(0.5 * (-b + sqrt(disc)))
    end
    v_mean = exact_v2(mu_p_mw, mu_q_mvar)
    eps_p = 1e-4; eps_q = 1e-4
    dv_dp = (exact_v2(mu_p_mw + eps_p, mu_q_mvar) - exact_v2(mu_p_mw - eps_p, mu_q_mvar)) / (2.0 * eps_p)
    dv_dq = (exact_v2(mu_p_mw, mu_q_mvar + eps_q) - exact_v2(mu_p_mw, mu_q_mvar - eps_q)) / (2.0 * eps_q)
    var_v = (dv_dp * sd_p_mw)^2 + (dv_dq * sd_q_mvar)^2 + 2.0 * rho_pq * dv_dp * dv_dq * sd_p_mw * sd_q_mvar
    return (v_mean = v_mean, v_std = sqrt(max(0.0, var_v)))
end

end
