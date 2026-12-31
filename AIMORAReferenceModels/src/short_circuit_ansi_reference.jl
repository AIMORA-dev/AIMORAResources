module ANSIShortCircuitReference

using LinearAlgebra

export independent_ansi_parallel_xr_analytical,
       independent_ansi_dense_rx_solve,
       independent_ansi_breaker_duty

"""
    independent_ansi_parallel_xr_analytical(z_paths::AbstractVector{ComplexF64}, e_v_kv::Real, freq_hz::Real = 60.0)

Closed-form IEEE Std C37.010-2016 §5.3.1 analytical calculation for `N` parallel
impedance paths feeding a fault bus:
- Separate reactance network: `X_sep = 1 / sum(1 / imag(z))`
- Separate resistance network: `R_sep = 1 / sum(1 / real(z))`
- Complex network: `Z_eq = 1 / sum(1 / z)`
Proves analytically that `(X_sep / R_sep) >= imag(Z_eq) / real(Z_eq)` with strict
inequality whenever paths have unequal `X/R` ratios.
"""
function independent_ansi_parallel_xr_analytical(
    z_paths::AbstractVector{ComplexF64},
    u_ll_kv::Real,
    freq_hz::Real = 60.0;
    v_pu::Real = 1.0,
)
    x_sep = 1.0 / sum(z -> 1.0 / imag(z), z_paths)
    r_sep = 1.0 / sum(z -> 1.0 / real(z), z_paths)
    z_eq = 1.0 / sum(z -> 1.0 / z, z_paths)
    xr_ansi = x_sep / r_sep
    xr_complex = imag(z_eq) / real(z_eq)
    e_ln_kv = Float64(v_pu) * Float64(u_ll_kv) / sqrt(3.0)
    i_ex_ka = e_ln_kv / x_sep
    i_ez_ka = e_ln_kv / abs(z_eq)
    k_mom = sqrt(1.0 + 2.0 * exp(-2.0 * pi / xr_ansi))
    k_peak = sqrt(2.0) * (1.0 + exp(-pi / xr_ansi))
    return (
        x_sep_ohm = x_sep,
        r_sep_ohm = r_sep,
        z_eq_ohm = z_eq,
        xr_ansi = xr_ansi,
        xr_complex = xr_complex,
        i_ex_ka = i_ex_ka,
        i_ez_ka = i_ez_ka,
        i_mom_asym_rms_ex_ka = k_mom * i_ex_ka,
        i_peak_ex_ka = k_peak * i_ex_ka,
    )
end

"""
    independent_ansi_breaker_duty(i_int_sym_ka, xr_ansi, breaker_cycles, nacd; freq_hz=60.0, rating_basis=:c37_010_sym, lv_test_xr=6.6)

Independent analytical ANSI/IEEE C37.010 / C37.5 / C37.13 interrupting duty
calculation returning `t_cp`, `S`, `mf_remote`, `mf_local`, `mf_effective`,
and `i_int_adj_ka`.
"""
function independent_ansi_breaker_duty(
    i_int_sym_ka::Real,
    xr_ansi::Real,
    breaker_cycles::Integer,
    nacd::Real;
    freq_hz::Real = 60.0,
    rating_basis::Symbol = :c37_010_sym,
    lv_test_xr::Real = 6.6,
)
    cyc = breaker_cycles == 2 ? 1.5 : (breaker_cycles == 3 ? 2.0 : (breaker_cycles == 5 ? 3.0 : 4.0))
    tcp = cyc / Float64(freq_hz)
    xr = Float64(xr_ansi)
    if rating_basis == :c37_13_lv
        k_act = sqrt(1.0 + 2.0 * exp(-2.0 * pi / xr))
        k_ref = sqrt(1.0 + 2.0 * exp(-2.0 * pi / Float64(lv_test_xr)))
        mf = xr <= lv_test_xr ? 1.0 : max(1.0, k_act / k_ref)
        return (tcp = tcp, s_factor = k_ref, mf_remote = mf, mf_local = mf, mf_effective = mf, i_int_adj_ka = mf * Float64(i_int_sym_ka))
    end
    dc_sq = 2.0 * exp(-4.0 * pi * Float64(freq_hz) * tcp / xr)
    r_rem = sqrt(1.0 + dc_sq)
    f_ac = 0.72 + 0.28 * exp(-tcp / 0.035)
    r_loc = sqrt(f_ac^2 + dc_sq)
    s_fac = sqrt(1.0 + 2.0 * exp(-2.0 * tcp / 0.045))
    mf_rem = rating_basis == :c37_010_sym ? max(1.0, r_rem / s_fac) : max(1.0, r_rem)
    mf_loc = rating_basis == :c37_010_sym ? max(1.0, r_loc / s_fac) : max(1.0, r_loc)
    mf_eff = Float64(nacd) * mf_rem + (1.0 - Float64(nacd)) * mf_loc
    return (tcp = tcp, s_factor = s_fac, mf_remote = mf_rem, mf_local = mf_loc, mf_effective = mf_eff, i_int_adj_ka = mf_eff * Float64(i_int_sym_ka))
end

"""
    independent_ansi_dense_rx_solve(B_mat, G_mat, Y_mat, fault_idx, e_pu, i_base_k)

Independent dense matrix inversion (`inv(B)`, `inv(G)`, `inv(Y)`) for separate
ANSI X-only and R-only networks.
"""
function independent_ansi_dense_rx_solve(
    B_mat::AbstractMatrix{Float64},
    G_mat::AbstractMatrix{Float64},
    Y_mat::AbstractMatrix{ComplexF64},
    fault_idx::Int,
    e_pu::Float64,
    i_base_k::Float64,
)
    Xinv = inv(Matrix{Float64}(B_mat))
    Rinv = inv(Matrix{Float64}(G_mat))
    Zinv = inv(Matrix{ComplexF64}(Y_mat))
    x_kk = Xinv[fault_idx, fault_idx]
    r_kk = Rinv[fault_idx, fault_idx]
    z_kk = Zinv[fault_idx, fault_idx]
    return (
        x_kk = x_kk,
        r_kk = r_kk,
        z_kk = z_kk,
        xr_ansi = x_kk / r_kk,
        xr_complex = imag(z_kk) / real(z_kk),
        i_ex_ka = (e_pu / x_kk) * i_base_k,
        i_ez_ka = (e_pu / abs(z_kk)) * i_base_k,
    )
end

end
