module GroundingPlanningReference

# Independent closed-form analytical reference for IEEE Std 80-2013 Annex B
# substation grounding grid benchmark (70 m x 70 m, D = 7 m, h = 0.5 m, rho = 400 ohm*m,
# rho_s = 2500 ohm*m, hs = 0.102 m, tf = 0.5 s, 70 kg body weight).
# Shares no production solver code.

export independent_ieee80_annex_b_reference,
       independent_two_layer_stefanescu_rho

"""
    independent_ieee80_annex_b_reference(; lx, ly, d, h, area_mm2, n_rods, lr, rho, rho_s, hs, if_ka, sf, xr, f_hz, tf, weight_kg)

Independent direct evaluation of IEEE Std 80-2013 equations (Eq. 27, 29-33, 57, 79, 85, 92),
enforcing bare-soil invariance (`Cs = 1.0`, contact resistivity `rho`) whenever `hs <= 1e-9`.
"""
function independent_ieee80_annex_b_reference(;
    lx::Float64 = 70.0, ly::Float64 = 70.0, d::Float64 = 7.0, h::Float64 = 0.5,
    area_mm2::Float64 = 120.0, n_rods::Int = 0, lr::Float64 = 0.0,
    rho::Float64 = 400.0, rho_s::Float64 = 2500.0, hs::Float64 = 0.102,
    if_ka::Float64 = 3.18, sf::Float64 = 0.60, xr::Float64 = 15.0,
    f_hz::Float64 = 60.0, tf::Float64 = 0.50, weight_kg::Int = 70,
)
    bare = hs <= 1e-9
    rho_contact = bare ? rho : rho_s
    Cs = bare ? 1.0 : (1.0 - (0.09 * (1.0 - rho / rho_s)) / (2.0 * hs + 0.09))
    kb = weight_kg == 50 ? 0.116 : 0.157
    et_tol = (1000.0 + 1.5 * Cs * rho_contact) * kb / sqrt(tf)
    es_tol = (1000.0 + 6.0 * Cs * rho_contact) * kb / sqrt(tf)

    ta = xr / (2.0 * pi * f_hz)
    Df = sqrt(1.0 + (ta / tf) * (1.0 - exp(-2.0 * tf / ta)))
    ig_a = sf * Df * if_ka * 1000.0

    nx = round(Int, lx / d) + 1
    ny = round(Int, ly / d) + 1
    A = lx * ly
    Lc = nx * ly + ny * lx
    Lr = n_rods * lr
    Lt = Lc + Lr
    Lp = 2.0 * (lx + ly)
    dc = 2.0 * sqrt(area_mm2 / pi) * 1e-3

    Rg = rho * (1.0 / Lt + (1.0 / sqrt(20.0 * A)) * (1.0 + 1.0 / (1.0 + h * sqrt(20.0 / A))))
    GPR = ig_a * Rg

    na = 2.0 * Lc / Lp
    nb = sqrt(Lp / (4.0 * sqrt(A)))
    n = na * nb
    Ki = 0.644 + 0.148 * n
    Kh = sqrt(1.0 + h)
    Kii = n_rods > 0 ? 1.0 : (1.0 / ((2.0 * n)^(2.0 / n)))
    Km = (1.0 / (2.0 * pi)) * (log(d^2 / (16.0 * h * dc) + (d + 2.0 * h)^2 / (8.0 * d * dc) - h / (4.0 * dc)) + (Kii / Kh) * log(8.0 / (pi * (2.0 * n - 1.0))))
    Ks = (1.0 / pi) * (1.0 / (2.0 * h) + 1.0 / (d + h) + (1.0 / d) * (1.0 - 0.5^(n - 2.0)))
    Lm = n_rods > 0 ? (Lc + (1.55 + 1.22 * (lr / sqrt(lx^2 + ly^2))) * Lr) : (Lc + Lr)
    Ls = 0.75 * Lc + 0.85 * Lr
    Em = rho * Km * Ki * ig_a / Lm
    Es = rho * Ks * Ki * ig_a / Ls
    return (Cs = Cs, Df = Df, Rg = Rg, GPR = GPR, et_tol = et_tol, es_tol = es_tol, Em = Em, Es = Es)
end

# Independent Bessel J0(x) via power series (x <= 12) and Hankel asymptotic expansion (x > 12)
function _bessel_j0_independent(x::Float64)
    ax = abs(x)
    if ax <= 12.0
        term = 1.0
        acc = 1.0
        x2_4 = -0.25 * ax * ax
        for k in 1:40
            term *= x2_4 / (k * k)
            acc += term
            abs(term) <= 1e-16 * abs(acc) && break
        end
        return acc
    else
        # Abramowitz & Stegun 9.2.5 / 9.2.9 asymptotic expansion
        z = 8.0 / ax
        z2 = z * z
        p0 = 1.0 - 0.001098628627 * z2 + 0.00002734510407 * z2^2 - 0.000002073370639 * z2^3 + 0.0000002093887211 * z2^4
        q0 = -0.01562499995 * z + 0.0001430488765 * z * z2 - 0.000006911147651 * z * z2^2 + 0.0000007621095161 * z * z2^3 - 0.0000000934945152 * z * z2^4
        theta = ax - 0.25 * pi
        return sqrt(2.0 / (pi * ax)) * (p0 * cos(theta) - q0 * sin(theta))
    end
end

"""
    independent_two_layer_stefanescu_rho(rho1, rho2, h_top, r_eq)

Independent two-layer soil apparent resistivity via direct composite Simpson quadrature
of the Stefanescu / Weber-Lipschitz Hankel transform integral:

    rho_a = rho1 * [1 + 2 * r_eq * integral_0^inf (K * exp(-2*lam*H) / (1 - K * exp(-2*lam*H))) * J0(lam * r_eq) dlam]

Shares no image-series code with the production grounding kernel.
"""
function independent_two_layer_stefanescu_rho(rho1::Float64, rho2::Float64, h_top::Float64, r_eq::Float64)
    (!isfinite(h_top) || abs(rho2 - rho1) < 1e-12) && return rho1
    h_top <= 1e-9 && return rho2
    K = (rho2 - rho1) / (rho2 + rho1)
    # Truncate where exp(-2 * lam_max * h_top) < 1e-15
    lam_max = 18.0 / h_top
    n_osc = ceil(Int, (lam_max * r_eq) / (2.0 * pi))
    n_panels = max(2000, 40 * n_osc)
    isodd(n_panels) && (n_panels += 1)
    dlam = lam_max / n_panels

    f_eval(lam) = begin
        e = exp(-2.0 * lam * h_top)
        (K * e / (1.0 - K * e)) * _bessel_j0_independent(lam * r_eq)
    end

    acc = f_eval(0.0) + f_eval(lam_max)
    for k in 1:(n_panels - 1)
        w = isodd(k) ? 4.0 : 2.0
        acc += w * f_eval(k * dlam)
    end
    integral = acc * (dlam / 3.0)
    return rho1 * (1.0 + 2.0 * r_eq * integral)
end

end # module GroundingPlanningReference
