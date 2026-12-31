module SmallSignalReference

using LinearAlgebra

export independent_smib_classical_modal_reference

"""
Independent closed-form analytical modal solution for a classical SMIB
electromechanical swing oscillator with an algebraic synchronizing constraint:
    d(delta)/dt = omega_s * (omega - 1)
    2*H * d(omega)/dt = -D * (omega - 1) - K_s * (delta - delta0) + u_pm
with exact analytical eigenvalues `lambda = sigma +/- j*omega_d`, damping ratio
`zeta`, frequency `f_hz`, exact participation factors `P_delta = P_omega = 0.5`,
exact `u_pm -> omega` transfer residue `R = (1/(4H)) * (1 + j*sigma/omega_d)`,
and exact analytical sensitivity `d(sigma)/dD = -1/(4H)`, `d(lambda)/dH`.
"""
function independent_smib_classical_modal_reference(;
    h_s::Real,
    d_pu::Real,
    k_s_pu::Real,
    frequency_hz::Real = 60.0,
)
    H = Float64(h_s)
    D = Float64(d_pu)
    Ks = Float64(k_s_pu)
    ws = 2.0 * pi * Float64(frequency_hz)

    # Characteristic polynomial: s^2 + (D/(2H))*s + (ws*Ks/(2H)) = 0
    sigma = -D / (4.0 * H)
    wn2 = (ws * Ks) / (2.0 * H)
    disc = wn2 - sigma * sigma
    disc > 0.0 || throw(ArgumentError("SMIB reference expects underdamped parameters"))
    wd = sqrt(disc)
    lam_pos = ComplexF64(sigma, wd)
    lam_neg = ComplexF64(sigma, -wd)
    wn = sqrt(wn2)
    zeta = -sigma / wn
    f_hz = wd / (2.0 * pi)

    # Exact residue of G(s) = Omega(s) / U_pm(s) = s / (2H * (s - lam_pos)*(s - lam_neg))
    # At s = lam_pos: R_pos = lam_pos / (2H * (2*j*wd)) = (1/(4H)) * (1 - j*sigma/wd)
    res_pos = lam_pos / (2.0 * H * (lam_pos - lam_neg))

    # Exact sensitivities wrt D and H:
    # wd = sqrt(wn2 - sigma^2) => d(wd)/dD = (-sigma / wd) * d(sigma)/dD = +sigma / (4H * wd) < 0
    dlam_dD = ComplexF64(-1.0 / (4.0 * H), sigma / (4.0 * H * wd))
    # d(sigma)/dH = +D / (4H^2) = -sigma/H
    # d(wn2)/dH = -wn2 / H => d(wd)/dH = (-wn2/H - 2*sigma*(-sigma/H)) / (2*wd) = -(wn2 - 2*sigma^2)/(2*H*wd)
    dlam_dH = ComplexF64(-sigma / H, -(wn2 - 2.0 * sigma * sigma) / (2.0 * H * wd))

    # Exact complex participation factors for A = [0 ws; -Ks/(2H) -D/(2H)] at lam_pos = sigma + j*wd:
    # P_delta = (lam_pos - a22)/(lam_pos - lam_neg) = (-sigma + j*wd)/(2*j*wd) = 0.5 + j*sigma/(2*wd)
    p_delta = ComplexF64(0.5,  sigma / (2.0 * wd))
    p_omega = ComplexF64(0.5, -sigma / (2.0 * wd))

    return (
        lambda_pos = lam_pos,
        lambda_neg = lam_neg,
        sigma_per_s = sigma,
        omega_d_rad_s = wd,
        frequency_hz = f_hz,
        damping_ratio = zeta,
        participation_delta = p_delta,
        participation_omega = p_omega,
        residue_pm_to_omega = res_pos,
        d_lambda_dD = dlam_dD,
        d_lambda_dH = dlam_dH,
    )
end

end
