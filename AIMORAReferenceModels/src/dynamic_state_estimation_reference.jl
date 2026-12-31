module DynamicStateEstimationReference

using LinearAlgebra

export independent_linear_kalman_filter,
       independent_rk4_truth_trajectory

"""
Independent closed-form discrete-time linear Kalman filter reference for exact
algebraic parity checking of EKF and UKF on linear continuous-time systems
dx/dt = A x + B u, z = C x + v.
"""
function independent_linear_kalman_filter(
    A::AbstractMatrix{<:Real},
    C::AbstractMatrix{<:Real},
    x0::AbstractVector{<:Real},
    P0::AbstractMatrix{<:Real},
    Q_c::AbstractMatrix{<:Real},
    R::AbstractMatrix{<:Real},
    times_s::AbstractVector{<:Real},
    Z::AbstractMatrix{<:Real},   # (m, nt)
)
    nx = length(x0)
    nt = length(times_s)
    Am = Matrix{Float64}(A)
    Cm = Matrix{Float64}(C)
    Qc = Matrix{Float64}(Q_c)
    Rm = Matrix{Float64}(R)
    x = Float64.(x0)
    P = Matrix{Float64}(P0)
    X_out = Matrix{Float64}(undef, nx, nt)
    P_out = Vector{Matrix{Float64}}(undef, nt)

    for k in 1:nt
        if k > 1
            dt = Float64(times_s[k] - times_s[k - 1])
            Phi = exp(Am * dt)
            x = Phi * x
            P = Phi * P * transpose(Phi) + Qc * dt
        end
        z_k = Float64.(Z[:, k])
        if all(isfinite, z_k)
            S = Cm * P * transpose(Cm) + Rm
            K = (P * transpose(Cm)) / S
            x = x + K * (z_k - Cm * x)
            P = (I - K * Cm) * P * transpose(I - K * Cm) + K * Rm * transpose(K)
            P = 0.5 .* (P .+ transpose(P))
        end
        X_out[:, k] .= x
        P_out[k] = copy(P)
    end
    return (x_est = X_out, P_hist = P_out)
end

"""
Independent high-resolution RK4 truth trajectory generator for nonlinear DAE models
(independent of the filter's propagator, using 20 substeps per interval).
"""
function independent_rk4_truth_trajectory(
    solve_alg,
    rhs_diff,
    measure,
    x0::AbstractVector{<:Real},
    times_s::AbstractVector{<:Real},
    inputs::AbstractMatrix{<:Real};
    event_fn = (t -> (:normal, 0.0)),
    substeps::Int = 20,
)
    nt = length(times_s)
    nx = length(x0)
    nu = size(inputs, 1)
    x = Float64.(x0)
    u0 = nu > 0 ? Float64.(inputs[:, 1]) : Float64[]
    em0, ep0 = event_fn(Float64(times_s[1]))
    y0 = Float64.(solve_alg(x, u0, Float64(times_s[1]), em0, ep0))
    h0 = Float64.(measure(x, y0, u0, Float64(times_s[1]), em0, ep0))
    ny = length(y0); nm = length(h0)

    X = Matrix{Float64}(undef, nx, nt)
    Y = Matrix{Float64}(undef, ny, nt)
    H = Matrix{Float64}(undef, nm, nt)
    X[:, 1] .= x; Y[:, 1] .= y0; H[:, 1] .= h0

    for k in 2:nt
        t0 = Float64(times_s[k - 1]); t1 = Float64(times_s[k])
        dt = (t1 - t0) / substeps
        up = nu > 0 ? Float64.(inputs[:, k - 1]) : Float64[]
        uc = nu > 0 ? Float64.(inputs[:, k]) : Float64[]
        for s in 1:substeps
            ts = t0 + (s - 1) * dt
            em, ep = event_fn(ts + 0.5 * dt)
            f0 = (s - 1) / substeps; fm = (s - 0.5) / substeps; f1 = s / substeps
            us = nu > 0 ? ((1.0 - f0) .* up .+ f0 .* uc) : Float64[]
            um = nu > 0 ? ((1.0 - fm) .* up .+ fm .* uc) : Float64[]
            ue = nu > 0 ? ((1.0 - f1) .* up .+ f1 .* uc) : Float64[]
            k1 = rhs_diff(x, solve_alg(x, us, ts, em, ep), us, ts, em, ep)
            k2 = rhs_diff(x .+ 0.5dt .* k1, solve_alg(x .+ 0.5dt .* k1, um, ts + 0.5dt, em, ep), um, ts + 0.5dt, em, ep)
            k3 = rhs_diff(x .+ 0.5dt .* k2, solve_alg(x .+ 0.5dt .* k2, um, ts + 0.5dt, em, ep), um, ts + 0.5dt, em, ep)
            k4 = rhs_diff(x .+ dt .* k3, solve_alg(x .+ dt .* k3, ue, ts + dt, em, ep), ue, ts + dt, em, ep)
            x = x .+ (dt / 6.0) .* (k1 .+ 2.0 .* k2 .+ 2.0 .* k3 .+ k4)
        end
        emk, epk = event_fn(t1)
        yk = Float64.(solve_alg(x, uc, t1, emk, epk))
        hk = Float64.(measure(x, yk, uc, t1, emk, epk))
        X[:, k] .= x; Y[:, k] .= yk; H[:, k] .= hk
    end
    return (x_true = X, y_true = Y, h_true = H)
end

end
