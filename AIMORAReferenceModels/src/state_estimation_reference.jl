module StateEstimationReference

using LinearAlgebra

export independent_2bus_ac_measurements,
       independent_fd_gauss_newton_wls,
       independent_3ph_coupled_branch_flows

"""
Independent closed-form balanced 2-bus AC branch & bus measurement generator
for exact zero-noise AC state estimation parity tests.
"""
function independent_2bus_ac_measurements(;
    v1::Real = 1.02,
    theta1::Real = 0.0,
    v2::Real = 0.985,
    theta2::Real = -0.065,
    r_pu::Real = 0.015,
    x_pu::Real = 0.12,
    b_ch_pu::Real = 0.025,
    tap::Real = 1.0,
    base_mva::Real = 100.0,
)
    ys = inv(complex(Float64(r_pu), Float64(x_pu)))
    ysh = complex(0.0, 0.5 * Float64(b_ch_pu))
    a = Float64(tap)
    yff = (ys + ysh) / (a * a)
    yft = -ys / a
    ytf = -ys / a
    ytt = ys + ysh

    V1 = Float64(v1) * cis(Float64(theta1))
    V2 = Float64(v2) * cis(Float64(theta2))
    I12 = yff * V1 + yft * V2
    I21 = ytf * V1 + ytt * V2
    S12 = V1 * conj(I12) * Float64(base_mva)
    S21 = V2 * conj(I21) * Float64(base_mva)
    return (
        v1 = Float64(v1), v2 = Float64(v2),
        theta1 = Float64(theta1), theta2 = Float64(theta2),
        p12_mw = real(S12), q12_mvar = imag(S12),
        p21_mw = real(S21), q21_mvar = imag(S21),
        i12_mag_pu = abs(I12), i21_mag_pu = abs(I21),
        i12_re_pu = real(I12), i12_im_pu = imag(I12),
        i21_re_pu = real(I21), i21_im_pu = imag(I21),
    )
end

"""
Independent finite-difference dense Gauss-Newton WLS solver sharing no code with
production analytical Jacobian assembly; returns converged state, covariance,
Chi-square statistic, and Abur-Exposito normalized residuals.
"""
function independent_fd_gauss_newton_wls(
    h_fn,
    x0::AbstractVector{<:Real},
    z::AbstractVector{<:Real},
    sigma::AbstractVector{<:Real};
    max_iters::Int = 30,
    tol::Float64 = 1.0e-11,
)
    x = Float64.(x0)
    zv = Float64.(z)
    sv = Float64.(sigma)
    nx = length(x)
    m = length(zv)
    W = Diagonal(1.0 ./ (sv .^ 2))
    H = zeros(Float64, m, nx)
    eps_fd = 1.0e-7

    for _ in 1:max_iters
        hx = Float64.(h_fn(x))
        for j in 1:nx
            xp = copy(x); xp[j] += eps_fd
            xm = copy(x); xm[j] -= eps_fd
            H[:, j] = (Float64.(h_fn(xp)) .- Float64.(h_fn(xm))) ./ (2.0 * eps_fd)
        end
        G = transpose(H) * W * H
        dx = cholesky(Symmetric(G)) \ (transpose(H) * (W * (zv .- hx)))
        x .+= dx
        maximum(abs, dx) < tol && break
    end

    hx = Float64.(h_fn(x))
    for j in 1:nx
        xp = copy(x); xp[j] += eps_fd
        xm = copy(x); xm[j] -= eps_fd
        H[:, j] = (Float64.(h_fn(xp)) .- Float64.(h_fn(xm))) ./ (2.0 * eps_fd)
    end
    cov = inv(Symmetric(transpose(H) * W * H))
    r = zv .- hx
    omega = diag(Matrix(Diagonal(sv .^ 2)) - H * cov * transpose(H))
    lnr = [omega[i] > 1.0e-12 * sv[i]^2 ? abs(r[i]) / sqrt(omega[i]) : 0.0 for i in 1:m]
    chi2 = sum((r ./ sv) .^ 2)
    return (x = x, cov = cov, residual = r, lnr = lnr, chi2 = chi2)
end

"""
Independent exact 3-phase mutually coupled branch power & current evaluator for
unbalanced 3-phase state estimation validation.
"""
function independent_3ph_coupled_branch_flows(
    Vf::AbstractVector{ComplexF64},
    Vt::AbstractVector{ComplexF64},
    Z_abc::AbstractMatrix{ComplexF64},
    Y_sh_abc::AbstractMatrix{ComplexF64};
    base_mva_per_phase::Real = 10.0,
)
    Yser = inv(Matrix{ComplexF64}(Z_abc))
    Ysh2 = 0.5 .* Matrix{ComplexF64}(Y_sh_abc)
    If = (Yser + Ysh2) * Vf - Yser * Vt
    It = (Yser + Ysh2) * Vt - Yser * Vf
    Sf = (Vf .* conj.(If)) .* Float64(base_mva_per_phase)
    St = (Vt .* conj.(It)) .* Float64(base_mva_per_phase)
    return (If = If, It = It, Sf_mva = Sf, St_mva = St)
end

end
