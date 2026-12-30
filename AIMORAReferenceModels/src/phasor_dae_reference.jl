module PhasorDAEReference

using LinearAlgebra

export IndependentDAETrajectory,
       independent_trbdf2_dae,
       independent_smib_trbdf2_reference,
       independent_manufactured_dae_exact

"""
Independent dense L-stable TR-BDF2 trajectory for semi-explicit index-1 DAEs
`M * dx/dt = f(x, y, t)`, `0 = g(x, y, t)`.
"""
struct IndependentDAETrajectory
    time_s::Vector{Float64}
    x::Matrix{Float64}
    y::Matrix{Float64}
    max_algebraic_residual::Float64
end

function _fd_jacobian(eval_fg, x::Vector{Float64}, y::Vector{Float64}, t::Float64, nx::Int, ny::Int)
    f0, g0 = eval_fg(x, y, t)
    Jfx = zeros(Float64, nx, nx)
    Jfy = zeros(Float64, nx, ny)
    Jgx = zeros(Float64, ny, nx)
    Jgy = zeros(Float64, ny, ny)
    xp = copy(x)
    yp = copy(y)
    for j in 1:nx
        eps_j = 1.0e-7 * max(1.0, abs(x[j]))
        xp[j] = x[j] + eps_j
        fp, gp = eval_fg(xp, y, t)
        xp[j] = x[j]
        for i in 1:nx
            Jfx[i, j] = (fp[i] - f0[i]) / eps_j
        end
        for i in 1:ny
            Jgx[i, j] = (gp[i] - g0[i]) / eps_j
        end
    end
    for j in 1:ny
        eps_j = 1.0e-7 * max(1.0, abs(y[j]))
        yp[j] = y[j] + eps_j
        fp, gp = eval_fg(x, yp, t)
        yp[j] = y[j]
        for i in 1:nx
            Jfy[i, j] = (fp[i] - f0[i]) / eps_j
        end
        for i in 1:ny
            Jgy[i, j] = (gp[i] - g0[i]) / eps_j
        end
    end
    return (Jfx, Jfy, Jgx, Jgy)
end

function _solve_dense_consistency!(eval_fg, x::Vector{Float64}, y::Vector{Float64}, t::Float64, nx::Int, ny::Int; tol::Float64 = 1.0e-12, max_iter::Int = 30)
    ny == 0 && return 0.0
    for _ in 1:max_iter
        _, g = eval_fg(x, y, t)
        nr = norm(g, Inf)
        nr <= tol && return nr
        _, _, _, Jgy = _fd_jacobian(eval_fg, x, y, t, nx, ny)
        dy = -(Jgy \ g)
        y .+= dy
    end
    _, g = eval_fg(x, y, t)
    return norm(g, Inf)
end

function _solve_stage!(
    M::Matrix{Float64},
    eval_fg,
    x_out::Vector{Float64},
    y_out::Vector{Float64},
    rhs_x::Vector{Float64},
    alpha_f::Float64,
    t_stage::Float64,
    nx::Int,
    ny::Int;
    tol::Float64 = 1.0e-12,
    max_iter::Int = 25,
)
    # Solve M * x_out - alpha_f * f(x_out, y_out, t_stage) - rhs_x = 0
    #       g(x_out, y_out, t_stage) = 0
    n = nx + ny
    R = zeros(Float64, n)
    J = zeros(Float64, n, n)
    for _ in 1:max_iter
        f, g = eval_fg(x_out, y_out, t_stage)
        rx = M * x_out - alpha_f * f - rhs_x
        R[1:nx] .= rx
        if ny > 0
            R[(nx + 1):n] .= g
        end
        if norm(R, Inf) <= tol
            return (f, g)
        end
        Jfx, Jfy, Jgx, Jgy = _fd_jacobian(eval_fg, x_out, y_out, t_stage, nx, ny)
        J[1:nx, 1:nx] .= M .- alpha_f .* Jfx
        if ny > 0
            J[1:nx, (nx + 1):n] .= -alpha_f .* Jfy
            J[(nx + 1):n, 1:nx] .= Jgx
            J[(nx + 1):n, (nx + 1):n] .= Jgy
        end
        delta = -(J \ R)
        x_out .+= delta[1:nx]
        if ny > 0
            y_out .+= delta[(nx + 1):n]
        end
    end
    return eval_fg(x_out, y_out, t_stage)
end

"""
Integrate semi-explicit index-1 DAE `M * dx/dt = f(x, y, t)`, `0 = g(x, y, t)`
using an independent fixed-step L-stable two-stage TR-BDF2 scheme
(`gamma = 2 - sqrt(2)`), splitting intervals cleanly at scheduled event times.
"""
function independent_trbdf2_dae(
    M_in::AbstractMatrix{<:Real},
    eval_fg::Function,
    x0_in::AbstractVector{<:Real},
    y0_in::AbstractVector{<:Real};
    t_start_s::Real = 0.0,
    t_stop_s::Real = 1.0,
    dt_s::Real = 1.0e-3,
    event_times_s::AbstractVector{<:Real} = Float64[],
    on_event!::Function = (x, y, t, idx) -> nothing,
    newton_tol::Real = 1.0e-12,
)::IndependentDAETrajectory
    M = Matrix{Float64}(M_in)
    x = Float64.(collect(x0_in))
    y = Float64.(collect(y0_in))
    nx = length(x)
    ny = length(y)
    t_start = Float64(t_start_s)
    t_stop = Float64(t_stop_s)
    dt = Float64(dt_s)
    dt > 0.0 || throw(ArgumentError("dt_s must be positive"))
    t_stop >= t_start || throw(ArgumentError("t_stop_s must be >= t_start_s"))

    gamma = 2.0 - sqrt(2.0)
    w_bdf = (1.0 - gamma) / (2.0 - gamma)
    c_xn = (1.0 - gamma)^2 / (gamma * (2.0 - gamma))
    c_xg = 1.0 / (gamma * (2.0 - gamma))

    ev_times = sort(Float64.(collect(event_times_s)))
    ev_idx = 1
    while ev_idx <= length(ev_times) && ev_times[ev_idx] < t_start - 1.0e-12
        ev_idx += 1
    end

    max_g_res = _solve_dense_consistency!(eval_fg, x, y, t_start, nx, ny; tol = Float64(newton_tol))

    times = Float64[t_start]
    x_hist = Vector{Vector{Float64}}([copy(x)])
    y_hist = Vector{Vector{Float64}}([copy(y)])

    t = t_start
    while ev_idx <= length(ev_times) && ev_times[ev_idx] <= t + 1.0e-12
        on_event!(x, y, t, ev_idx)
        max_g_res = max(max_g_res, _solve_dense_consistency!(eval_fg, x, y, t, nx, ny; tol = Float64(newton_tol)))
        push!(times, t); push!(x_hist, copy(x)); push!(y_hist, copy(y))
        ev_idx += 1
    end

    x_g = copy(x)
    y_g = copy(y)
    x_next = copy(x)
    y_next = copy(y)

    while t < t_stop - 1.0e-12
        t_target = t_stop
        hit_ev = false
        if ev_idx <= length(ev_times) && ev_times[ev_idx] < t_target - 1.0e-12
            t_target = ev_times[ev_idx]
            hit_ev = true
        end
        h = min(dt, t_target - t)
        if t + h >= t_target - 1.0e-12
            h = t_target - t
        end

        f_n, _ = eval_fg(x, y, t)
        # Stage 1: Trapezoidal on [t, t + gamma * h]
        t_g = t + gamma * h
        rhs_g = M * x + (0.5 * gamma * h) * f_n
        copyto!(x_g, x)
        copyto!(y_g, y)
        _, g_g = _solve_stage!(M, eval_fg, x_g, y_g, rhs_g, 0.5 * gamma * h, t_g, nx, ny; tol = Float64(newton_tol))
        ny > 0 && (max_g_res = max(max_g_res, norm(g_g, Inf)))

        # Stage 2: BDF2 on [t + gamma * h, t + h]
        t_next = t + h
        rhs_next = M * (c_xg * x_g - c_xn * x)
        copyto!(x_next, x_g)
        copyto!(y_next, y_g)
        _, g_next = _solve_stage!(M, eval_fg, x_next, y_next, rhs_next, w_bdf * h, t_next, nx, ny; tol = Float64(newton_tol))
        ny > 0 && (max_g_res = max(max_g_res, norm(g_next, Inf)))

        t = (abs(t_next - t_target) <= 1.0e-12) ? t_target : t_next
        copyto!(x, x_next)
        copyto!(y, y_next)
        push!(times, t); push!(x_hist, copy(x)); push!(y_hist, copy(y))

        if hit_ev && abs(t - t_target) <= 1.0e-12
            while ev_idx <= length(ev_times) && ev_times[ev_idx] <= t + 1.0e-12
                on_event!(x, y, t, ev_idx)
                max_g_res = max(max_g_res, _solve_dense_consistency!(eval_fg, x, y, t, nx, ny; tol = Float64(newton_tol)))
                push!(times, t); push!(x_hist, copy(x)); push!(y_hist, copy(y))
                ev_idx += 1
            end
        end
    end

    return IndependentDAETrajectory(times, hcat(x_hist...), hcat(y_hist...), max_g_res)
end

"""
Exact analytical solution of a coupled 2-differential / 1-algebraic nonlinear
index-1 DAE:
  dx1/dt = -alpha * x1 - omega * x2 + (y - x1 - c * x1^2 - d * x2)
  dx2/dt =  omega * x1 - alpha * x2
  0      =  y - x1 - c * x1^2 - d * x2
Exact solution from `(x1(0)=1, x2(0)=0)`:
  x1(t) = exp(-alpha*t) * cos(omega*t)
  x2(t) = exp(-alpha*t) * sin(omega*t)
  y(t)  = x1(t) + c * x1(t)^2 + d * x2(t)
"""
function independent_manufactured_dae_exact(
    t::Real;
    alpha::Real = 0.8,
    omega::Real = 3.0,
    c::Real = 0.35,
    d::Real = -0.25,
)
    tf = Float64(t)
    e = exp(-Float64(alpha) * tf)
    x1 = e * cos(Float64(omega) * tf)
    x2 = e * sin(Float64(omega) * tf)
    y1 = x1 + Float64(c) * x1^2 + Float64(d) * x2
    return (x = [x1, x2], y = [y1])
end

"""
Independent TR-BDF2 reference trajectory for a classical single-machine-infinite-bus
(SMIB) index-1 DAE with scheduled fault application and clearing reactance multipliers.
"""
function independent_smib_trbdf2_reference(;
    frequency_hz::Real = 60.0,
    h_s::Real = 3.5,
    damping_pu::Real = 2.0,
    p_mech_pu::Real = 0.8,
    e_internal_pu::Real = 1.05,
    v_inf_pu::Real = 1.0,
    x_eq_pu::Real = 0.4,
    t_fault_s::Real = 0.1,
    t_clear_s::Real = 0.2,
    fault_x_multiplier::Real = 5.0,
    post_fault_x_multiplier::Real = 1.25,
    t_stop_s::Real = 1.0,
    dt_s::Real = 5.0e-4,
)
    omega_s = 2.0 * pi * Float64(frequency_hz)
    H = Float64(h_s)
    D = Float64(damping_pu)
    Pm = Float64(p_mech_pu)
    Ep = Float64(e_internal_pu)
    Vinf = Float64(v_inf_pu)
    Xeq = Float64(x_eq_pu)

    delta0 = asin(Pm * Xeq / (Ep * Vinf))
    x_mult = Ref(1.0)
    M = [1.0 0.0; 0.0 2.0 * H]

    function eval_fg(x, y, _t)
        delta, omega = x[1], x[2]
        pe = y[1]
        pmax = (Ep * Vinf) / (Xeq * x_mult[])
        f = [omega_s * (omega - 1.0), Pm - pe - D * (omega - 1.0)]
        g = [pe - pmax * sin(delta)]
        return (f, g)
    end

    ev_times = Float64[Float64(t_fault_s), Float64(t_clear_s)]
    function on_ev!(_x, _y, _t, idx)
        if idx == 1
            x_mult[] = Float64(fault_x_multiplier)
        elseif idx == 2
            x_mult[] = Float64(post_fault_x_multiplier)
        end
        return nothing
    end

    traj = independent_trbdf2_dae(
        M,
        eval_fg,
        [delta0, 1.0],
        [Pm];
        t_start_s = 0.0,
        t_stop_s = Float64(t_stop_s),
        dt_s = Float64(dt_s),
        event_times_s = ev_times,
        on_event! = on_ev!,
    )
    k_sync = (Ep * Vinf / Xeq) * cos(delta0)
    A_pre = [0.0 omega_s; -k_sync / (2.0 * H) -D / (2.0 * H)]
    return (
        trajectory = traj,
        delta0_rad = delta0,
        A_pre_fault = A_pre,
        pre_fault_eigenvalues = eigvals(A_pre),
    )
end

end
