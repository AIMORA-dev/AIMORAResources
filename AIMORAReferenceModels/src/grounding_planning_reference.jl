module GroundingPlanningReference

# Independent closed-form analytical reference for IEEE Std 80-2013 Annex B
# substation grounding grid benchmark (70 m x 70 m, D = 7 m, h = 0.5 m, rho = 400 ohm*m,
# rho_s = 2500 ohm*m, hs = 0.102 m, tf = 0.5 s, 70 kg body weight).
# Shares no production solver code.

export independent_ieee80_annex_b_reference

"""
    independent_ieee80_annex_b_reference(; lx, ly, d, h, area_mm2, n_rods, lr, rho, rho_s, hs, if_ka, sf, xr, f_hz, tf, weight_kg)

Independent direct evaluation of IEEE Std 80-2013 equations (Eq. 27, 29-33, 57, 79, 85, 92).
"""
function independent_ieee80_annex_b_reference(;
    lx::Float64 = 70.0, ly::Float64 = 70.0, d::Float64 = 7.0, h::Float64 = 0.5,
    area_mm2::Float64 = 120.0, n_rods::Int = 0, lr::Float64 = 0.0,
    rho::Float64 = 400.0, rho_s::Float64 = 2500.0, hs::Float64 = 0.102,
    if_ka::Float64 = 3.18, sf::Float64 = 0.60, xr::Float64 = 15.0,
    f_hz::Float64 = 60.0, tf::Float64 = 0.50, weight_kg::Int = 70,
)
    Cs = 1.0 - (0.09 * (1.0 - rho / rho_s)) / (2.0 * hs + 0.09)
    kb = weight_kg == 50 ? 0.116 : 0.157
    et_tol = (1000.0 + 1.5 * Cs * rho_s) * kb / sqrt(tf)
    es_tol = (1000.0 + 6.0 * Cs * rho_s) * kb / sqrt(tf)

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

end # module GroundingPlanningReference
