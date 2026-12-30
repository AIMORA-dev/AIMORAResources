# Completely independent reference formulations for REQ-PF-BALANCED-001.
# Uses rectangular coordinates V = e + j*f with central finite-difference dense
# Jacobian and closed-form analytical 2-bus equations — zero shared polar formulas,
# analytical derivatives, or sparse solver code with production solver implementations.

"""
    independent_two_bus_ac_lossless_exact(v1_pu, v2_pu, x_pu, p_load_pu)

Exact analytical 2-bus lossless AC transmission solution (slack at bus 1 with
angle 0, PV bus at bus 2 with magnitude `v2_pu` and load `p_load_pu`):
    P_12 = (V1 * V2 / X) * sin(theta1 - theta2) = p_load_pu
    => theta2 = -asin(p_load_pu * X / (V1 * V2))
    Q_1 = (V1^2 - V1 * V2 * cos(theta2)) / X
    Q_2_inj = (V2^2 - V1 * V2 * cos(theta2)) / X
"""
function independent_two_bus_ac_lossless_exact(v1_pu::Real, v2_pu::Real, x_pu::Real, p_load_pu::Real)
    v1, v2, x, p = Float64.((v1_pu, v2_pu, x_pu, p_load_pu))
    p_max = v1 * v2 / x
    ratio = p / p_max
    if abs(ratio) > 1.0
        return (feasible = false, p_max_pu = p_max, angle2_rad = NaN, q1_pu = NaN, q2_gen_pu = NaN)
    end
    th2 = -asin(ratio)
    c = cos(th2)
    q1 = (v1 * v1 - v1 * v2 * c) / x
    q2 = (v2 * v2 - v1 * v2 * c) / x
    return (feasible = true, p_max_pu = p_max, angle2_rad = th2, q1_pu = q1, q2_gen_pu = q2)
end

struct IndependentBalancedBus
    bus_type::Symbol # :slack, :pv, :pq
    v_set_pu::Float64
    angle_rad::Float64
    p_gen_pu::Float64
    q_gen_pu::Float64
    q_min_pu::Float64
    q_max_pu::Float64
    p_load_pu::Float64
    q_load_pu::Float64
    zip_z_p::Float64
    zip_i_p::Float64
    zip_p_p::Float64
    zip_z_q::Float64
    zip_i_q::Float64
    zip_p_q::Float64
    g_shunt_pu::Float64
    b_shunt_pu::Float64
end

struct IndependentBalancedBranch
    from_idx::Int
    to_idx::Int
    r_pu::Float64
    x_pu::Float64
    b_ch_pu::Float64
    tap_ratio::Float64
    shift_rad::Float64
    closed::Bool
end

struct IndependentBalancedReference
    converged::Bool
    voltage_pu::Vector{Float64}
    angle_rad::Vector{Float64}
    p_gen_pu::Vector{Float64}
    q_gen_pu::Vector{Float64}
    total_p_loss_pu::Float64
    total_q_loss_pu::Float64
    max_mismatch_pu::Float64
end

"""
    independent_balanced_ac_rectangular_reference(buses, branches; tol=1e-10, max_iter=50, enforce_q_limits=true)

Independent dense **rectangular-coordinate** (`V_i = e_i + j f_i`) Newton-Raphson
power-flow reference using central finite-difference Jacobian. Handles slack, PV,
PQ, off-nominal taps, phase shifters, ZIP loads, shunts, and Q-limits.
"""
function independent_balanced_ac_rectangular_reference(
    buses::AbstractVector{IndependentBalancedBus},
    branches::AbstractVector{IndependentBalancedBranch};
    tol::Float64 = 1.0e-10,
    max_iter::Int = 50,
    enforce_q_limits::Bool = true,
)::IndependentBalancedReference
    n = length(buses)
    # Assemble dense complex Y_bus directly
    Y = zeros(ComplexF64, n, n)
    for i in 1:n
        Y[i, i] += complex(buses[i].g_shunt_pu, buses[i].b_shunt_pu)
    end
    for br in branches
        br.closed || continue
        i, j = br.from_idx, br.to_idx
        ys = inv(complex(br.r_pu, br.x_pu))
        ysh = complex(0.0, 0.5 * br.b_ch_pu)
        a = br.tap_ratio * cis(br.shift_rad)
        Y[i, i] += (ys + ysh) / (br.tap_ratio^2)
        Y[i, j] -= ys / conj(a)
        Y[j, i] -= ys / a
        Y[j, j] += ys + ysh
    end

    eff_type = [b.bus_type for b in buses]
    q_spec = [b.q_gen_pu for b in buses]

    # Initial rectangular state e, f
    e = [b.v_set_pu * cos(b.angle_rad) for b in buses]
    f = [b.v_set_pu * sin(b.angle_rad) for b in buses]

    function eval_load(b::IndependentBalancedBus, v::Float64)
        pl = b.p_load_pu * (b.zip_z_p * v * v + b.zip_i_p * v + b.zip_p_p)
        ql = b.q_load_pu * (b.zip_z_q * v * v + b.zip_i_q * v + b.zip_p_q)
        return pl, ql
    end

    converged = false
    for _ in 1:20
        non_slack = [i for i in 1:n if eff_type[i] !== :slack]
        m = length(non_slack)
        x = zeros(Float64, 2 * m)
        for (k, i) in enumerate(non_slack)
            x[k] = e[i]
            x[m + k] = f[i]
        end

        function residual(xv::Vector{Float64})
            ec = copy(e); fc = copy(f)
            for (k, i) in enumerate(non_slack)
                ec[i] = xv[k]
                fc[i] = xv[m + k]
            end
            Vc = ComplexF64.(ec, fc)
            Sc = Vc .* conj.(Y * Vc)
            R = zeros(Float64, 2 * m)
            for (k, i) in enumerate(non_slack)
                vi = abs(Vc[i])
                pl, ql = eval_load(buses[i], vi)
                R[k] = real(Sc[i]) - (buses[i].p_gen_pu - pl)
                if eff_type[i] === :pv
                    R[m + k] = ec[i]^2 + fc[i]^2 - buses[i].v_set_pu^2
                else
                    R[m + k] = imag(Sc[i]) - (q_spec[i] - ql)
                end
            end
            return R
        end

        converged = false
        for _ in 1:max_iter
            R = residual(x)
            if maximum(abs, R; init = 0.0) <= tol
                converged = true
                break
            end
            # Central finite-difference dense Jacobian
            J = zeros(Float64, 2 * m, 2 * m)
            for col in 1:(2 * m)
                h = 1.0e-7
                xp = copy(x); xp[col] += h
                xm = copy(x); xm[col] -= h
                J[:, col] = (residual(xp) .- residual(xm)) ./ (2.0 * h)
            end
            dx = try
                -(J \ R)
            catch
                return IndependentBalancedReference(false, Float64[], Float64[], Float64[], Float64[], NaN, NaN, NaN)
            end
            r0 = norm(R)
            alpha = 1.0
            stepped = false
            for _ in 1:20
                xt = x .+ alpha .* dx
                if norm(residual(xt)) < r0 || maximum(abs, residual(xt); init = 0.0) <= tol
                    x = xt
                    stepped = true
                    break
                end
                alpha *= 0.5
            end
            stepped || break
        end
        converged || break

        for (k, i) in enumerate(non_slack)
            e[i] = x[k]
            f[i] = x[m + k]
        end

        enforce_q_limits || break
        Vc = ComplexF64.(e, f)
        Sc = Vc .* conj.(Y * Vc)
        changed = false
        for i in 1:n
            buses[i].bus_type === :pv || continue
            vi = abs(Vc[i])
            _, ql = eval_load(buses[i], vi)
            q_req = imag(Sc[i]) + ql
            if eff_type[i] === :pv
                if q_req > buses[i].q_max_pu + 1.0e-8
                    eff_type[i] = :pq
                    q_spec[i] = buses[i].q_max_pu
                    changed = true
                elseif q_req < buses[i].q_min_pu - 1.0e-8
                    eff_type[i] = :pq
                    q_spec[i] = buses[i].q_min_pu
                    changed = true
                end
            end
        end
        changed || break
    end

    converged || return IndependentBalancedReference(false, Float64[], Float64[], Float64[], Float64[], NaN, NaN, NaN)

    Vc = ComplexF64.(e, f)
    Sc = Vc .* conj.(Y * Vc)
    vm = abs.(Vc)
    ang = angle.(Vc)
    pg = zeros(Float64, n)
    qg = zeros(Float64, n)
    max_mis = 0.0
    for i in 1:n
        pl, ql = eval_load(buses[i], vm[i])
        if eff_type[i] === :slack
            pg[i] = real(Sc[i]) + pl
            qg[i] = imag(Sc[i]) + ql
        elseif eff_type[i] === :pv
            pg[i] = buses[i].p_gen_pu
            qg[i] = imag(Sc[i]) + ql
            max_mis = max(max_mis, abs(real(Sc[i]) - (pg[i] - pl)))
        else
            pg[i] = buses[i].p_gen_pu
            qg[i] = q_spec[i]
            max_mis = max(max_mis, abs(real(Sc[i]) - (pg[i] - pl)), abs(imag(Sc[i]) - (qg[i] - ql)))
        end
    end
    tot_sloss = zero(ComplexF64)
    for br in branches
        br.closed || continue
        i, j = br.from_idx, br.to_idx
        ys = inv(complex(br.r_pu, br.x_pu))
        ysh = complex(0.0, 0.5 * br.b_ch_pu)
        a = br.tap_ratio * cis(br.shift_rad)
        ifrom = ((ys + ysh) / br.tap_ratio^2) * Vc[i] - (ys / conj(a)) * Vc[j]
        ito = -(ys / a) * Vc[i] + (ys + ysh) * Vc[j]
        tot_sloss += Vc[i] * conj(ifrom) + Vc[j] * conj(ito)
    end
    return IndependentBalancedReference(true, vm, ang, pg, qg, real(tot_sloss), imag(tot_sloss), max_mis)
end
