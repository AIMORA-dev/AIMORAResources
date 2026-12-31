module LoadAllocationReference

using LinearAlgebra

export independent_kalman_bayesian_allocation,
       independent_proportional_allocation

"""
Independent closed-form Kalman / Woodbury dual Bayesian load allocation reference:
    S = H Σ0 H' + R
    K = Σ0 H' S^(-1)
    x_post = x0 + K (z - H x0)
    Σ_post = (I - K H) Σ0
Mathematically dual to the information-form normal equations (Σ0^(-1) + H' R^(-1) H),
providing an independent algebraic check on both posterior mean and covariance.
"""
function independent_kalman_bayesian_allocation(
    x0::AbstractVector{<:Real},
    sigma0::AbstractVector{<:Real},
    H::AbstractMatrix{<:Real},
    z::AbstractVector{<:Real},
    sigma_z::AbstractVector{<:Real},
)
    xv0 = Float64.(x0)
    S0 = Diagonal(Float64.(sigma0) .^ 2)
    Hm = Matrix{Float64}(H)
    zv = Float64.(z)
    R  = Diagonal(Float64.(sigma_z) .^ 2)

    S_innov = Matrix(Hm * S0 * transpose(Hm)) + Matrix(R)
    K = Matrix(S0 * transpose(Hm)) / S_innov
    x_post = xv0 + K * (zv - Hm * xv0)
    cov_post = (I - K * Hm) * Matrix(S0)
    cov_post = 0.5 .* (cov_post .+ transpose(cov_post))
    sigma_post = sqrt.(max.(diag(cov_post), 0.0))
    return (x_post = x_post, cov_post = cov_post, sigma_post = sigma_post, kalman_gain = K)
end

"""
Independent single-meter proportional allocation reference with exact total conservation.
"""
function independent_proportional_allocation(
    weights::AbstractVector{<:Real},
    measured_total::Real,
    loss_total::Real = 0.0,
)
    w = Float64.(weights)
    s = sum(w)
    s > 0.0 || throw(ArgumentError("weights must sum to > 0"))
    net = Float64(measured_total) - Float64(loss_total)
    return net .* (w ./ s)
end

end
