module HarmonicReference

export independent_parallel_resonance_order,
       independent_distributed_line_quarter_wave,
       independent_single_tuned_filter_z,
       independent_ctype_filter_z,
       independent_ieee_c57_110_k_factor

"""
    independent_parallel_resonance_order(x_s_pu, q_cap_pu)

Closed-form lossless parallel resonance harmonic order `h_r = sqrt(1 / (X_s * Q_c))`
between inductive source reactance `X_s` and shunt capacitor `Q_c`.
"""
independent_parallel_resonance_order(x_s_pu::Real, q_cap_pu::Real) =
    sqrt(1.0 / (Float64(x_s_pu) * Float64(q_cap_pu)))

"""
    independent_distributed_line_quarter_wave(x1_pu, b1_pu)

Closed-form lossless open-ended distributed line first quarter-wave series
resonance order `h_qw = (pi / 2) / sqrt(X_1 * B_1)` where `cot(h * sqrt(X1*B1)) = 0`.
"""
independent_distributed_line_quarter_wave(x1_pu::Real, b1_pu::Real) =
    (0.5 * pi) / sqrt(Float64(x1_pu) * Float64(b1_pu))

"""
    independent_single_tuned_filter_z(x_c1, x_l, r, h; c_tol=0.0)

Independent closed-form single-tuned RLC filter impedance `R + j*(h*X_L - X_C/(h*(1+c_tol)))`.
"""
function independent_single_tuned_filter_z(x_c1::Real, x_l::Real, r::Real, h::Real; c_tol::Real = 0.0)
    xc_eff = Float64(x_c1) / (1.0 + Float64(c_tol))
    return ComplexF64(Float64(r), Float64(h) * Float64(x_l) - xc_eff / Float64(h))
end

"""
    independent_ctype_filter_z(x_c1, x_l, x_c2, r, h; c_tol=0.0)

Independent closed-form C-type damped filter impedance; at `h = 1` with
`x_c2 == x_l` and `c_tol == 0`, real part is identically zero (zero fundamental loss).
"""
function independent_ctype_filter_z(x_c1::Real, x_l::Real, x_c2::Real, r::Real, h::Real; c_tol::Real = 0.0)
    xc1 = Float64(x_c1) / (1.0 + Float64(c_tol))
    xc2 = Float64(x_c2) / (1.0 + Float64(c_tol))
    z_aux = ComplexF64(0.0, Float64(h) * Float64(x_l) - xc2 / Float64(h))
    z_par = (Float64(r) * z_aux) / (Float64(r) + z_aux)
    return ComplexF64(0.0, -xc1 / Float64(h)) + z_par
end

"""
    independent_ieee_c57_110_k_factor(harmonics_i_mag, pec_r_pu)

Independent IEEE C57.110-2018 harmonic loss factor `F_HL`, K-factor, and
per-unit current derating factor `sqrt((1 + P_EC_R) / (1 + F_HL * P_EC_R))`.
"""
function independent_ieee_c57_110_k_factor(harmonics_i_mag::Dict{<:Real, <:Real}, pec_r_pu::Real)
    num = 0.0
    den = 0.0
    for (h, imag_val) in harmonics_i_mag
        i2 = Float64(imag_val)^2
        num += i2 * Float64(h)^2
        den += i2
    end
    f_hl = num / den
    derate = sqrt((1.0 + Float64(pec_r_pu)) / (1.0 + f_hl * Float64(pec_r_pu)))
    return (k_factor = f_hl, f_hl = f_hl, derating_pu = derate)
end

end
