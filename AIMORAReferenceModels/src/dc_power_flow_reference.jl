# Independent reference formulations for REQ-PF-DC-001 (AC linearized & physical DC).
# Intentionally shares zero types, assembly, Jacobian formulas, or sparse solver code
# with AIMORA.jl or production solver code.

struct IndependentACLinearizedBranch
    from_idx::Int
    to_idx::Int
    x_pu::Float64
    tap_ratio::Float64
    phase_shift_rad::Float64
    closed::Bool
end

struct IndependentACLinearizedReference
    angle_rad::Vector{Float64}
    p_slack_adj_pu::Vector{Float64}
    p_net_pu::Vector{Float64}
    branch_p_from_pu::Vector{Float64}
    max_mismatch_pu::Float64
    ptdf::Matrix{Float64}
end

"""
    independent_ac_linearized_reference(is_slack, p_scheduled_net_pu, ref_angles_rad,
                                        slack_weights, branches)

Dense, direct-elimination independent reference for the AC linearized ("DC")
power-flow equations using explicit incidence matrix `A` (`B = A' * diag(b) * A`).
"""
function independent_ac_linearized_reference(
    is_slack::AbstractVector{Bool},
    p_scheduled_net_pu::AbstractVector{<:Real},
    ref_angles_rad::AbstractVector{<:Real},
    slack_weights::AbstractVector{<:Real},
    branches::AbstractVector{IndependentACLinearizedBranch},
)::IndependentACLinearizedReference
    n = length(is_slack)
    m = length(branches)
    p_sched = Float64.(p_scheduled_net_pu)
    refs = Float64.(ref_angles_rad)
    weights = Float64.(slack_weights)

    # Dense branch-bus incidence A (m x n) and susceptance vector b
    A = zeros(Float64, m, n)
    bvec = zeros(Float64, m)
    phivec = zeros(Float64, m)
    for (k, br) in enumerate(branches)
        br.closed || continue
        A[k, br.from_idx] = 1.0
        A[k, br.to_idx] = -1.0
        bvec[k] = 1.0 / (br.tap_ratio * br.x_pu)
        phivec[k] = br.phase_shift_rad
    end
    B = transpose(A) * (bvec .* A)
    p_shift = transpose(A) * (bvec .* phivec)

    # Identify connected components via reachability of dense adjacency
    visited = falses(n)
    angle_rad = zeros(Float64, n)
    p_slack_adj = zeros(Float64, n)
    p_net = copy(p_sched)
    ptdf = zeros(Float64, m, n)

    for s in 1:n
        visited[s] && continue
        comp = Int[]
        stack = Int[s]
        visited[s] = true
        while !isempty(stack)
            u = pop!(stack)
            push!(comp, u)
            for v in 1:n
                if !visited[v] && B[u, v] != 0.0
                    visited[v] = true
                    push!(stack, v)
                end
            end
        end
        sort!(comp)
        slacks = [i for i in comp if is_slack[i]]
        length(slacks) == 1 || throw(ArgumentError("Each island requires exactly one slack bus."))
        ref = slacks[1]
        free = [i for i in comp if i != ref]

        wsum = sum(weights[i] for i in comp)
        shares = Dict{Int,Float64}()
        if wsum > 0.0
            for i in comp
                shares[i] = weights[i] / wsum
            end
        else
            for i in comp
                shares[i] = (i == ref) ? 1.0 : 0.0
            end
        end

        deficit = -sum(p_sched[i] for i in comp)
        for i in comp
            p_slack_adj[i] = shares[i] * deficit
            p_net[i] = p_sched[i] + p_slack_adj[i]
        end

        angle_rad[ref] = refs[ref]
        if !isempty(free)
            B_ff = B[free, free]
            rhs = p_net[free] .+ p_shift[free] .- B[free, ref] .* refs[ref]
            sol = B_ff \ rhs
            for (idx, bus) in enumerate(free)
                angle_rad[bus] = sol[idx]
            end

            # Independent dense PTDF via B_ff inverse columns
            B_inv = inv(B_ff)
            for col_bus in comp
                dp_free = [(g == col_bus ? 1.0 : 0.0) - shares[g] for g in free]
                dth_free = B_inv * dp_free
                dth = zeros(Float64, n)
                for (idx, g) in enumerate(free)
                    dth[g] = dth_free[idx]
                end
                for k in 1:m
                    branches[k].closed || continue
                    if branches[k].from_idx in comp
                        ptdf[k, col_bus] = bvec[k] * (dth[branches[k].from_idx] - dth[branches[k].to_idx])
                    end
                end
            end
        end
    end

    branch_p = [br.closed ? bvec[k] * (angle_rad[br.from_idx] - angle_rad[br.to_idx] - phivec[k]) : 0.0 for (k, br) in enumerate(branches)]
    nodal_out = transpose(A) * branch_p
    max_mis = maximum(abs.(p_net .- nodal_out); init = 0.0)

    return IndependentACLinearizedReference(
        angle_rad,
        p_slack_adj,
        p_net,
        branch_p,
        max_mis,
        ptdf,
    )
end

"""
    independent_two_bus_dc_exact(v_source_v, r_ohm, p_load_w)

Exact closed-form analytical solution for a 2-bus physical DC feeder with a
fixed voltage source `v_source_v`, line resistance `r_ohm > 0`, and constant-power
load `p_load_w`:
    V_2^2 - V_1 * V_2 + R * P = 0  =>  V_2 = (V_1 + sqrt(V_1^2 - 4 R P)) / 2
Returns `(feasible, v_max_power_w, v_load_v, current_a, p_source_w, p_loss_w)`.
"""
function independent_two_bus_dc_exact(v_source_v::Real, r_ohm::Real, p_load_w::Real)
    v1 = Float64(v_source_v)
    r = Float64(r_ohm)
    p = Float64(p_load_w)
    (v1 > 0.0 && r > 0.0) || throw(ArgumentError("v_source_v and r_ohm must be positive."))
    p_max = v1 * v1 / (4.0 * r)
    disc = v1 * v1 - 4.0 * r * p
    if disc < 0.0
        return (
            feasible = false,
            p_max_w = p_max,
            v_load_v = NaN,
            current_a = NaN,
            p_source_w = NaN,
            p_loss_w = NaN,
        )
    end
    v2 = 0.5 * (v1 + sqrt(disc))
    i = (v1 - v2) / r
    p_loss = i * i * r
    p_src = v1 * i
    return (
        feasible = true,
        p_max_w = p_max,
        v_load_v = v2,
        current_a = i,
        p_source_w = p_src,
        p_loss_w = p_loss,
    )
end

struct IndependentPhysicalDCBus
    nominal_v::Float64
    bus_type::Symbol
    v_spec_v::Float64
    p_gen_w::Float64
    p_load_w::Float64
    zip_z::Float64
    zip_i::Float64
    zip_p::Float64
    g_shunt_s::Float64
    droop_v_per_w::Float64
    p_min_w::Float64
    p_max_w::Float64
end

struct IndependentPhysicalDCBranch
    from_idx::Int
    to_idx::Int
    r_ohm::Float64
    voltage_ratio::Float64
    closed::Bool
end

struct IndependentPhysicalDCReference
    converged::Bool
    voltage_v::Vector{Float64}
    p_gen_w::Vector{Float64}
    p_load_w::Vector{Float64}
    branch_p_loss_w::Vector{Float64}
    energy_balance_residual_w::Float64
    max_power_mismatch_w::Float64
end

"""
    independent_physical_dc_reference(buses, branches; tol_w=1e-10, max_iter=80)

Completely independent dense **power-balance** Newton-Raphson reference using
central finite-difference Jacobian and supernode contraction for zero-ohm closed
breakers (no shared current-form equations, analytical derivatives, or sparse MNA
code with production).
"""
function independent_physical_dc_reference(
    buses::AbstractVector{IndependentPhysicalDCBus},
    branches::AbstractVector{IndependentPhysicalDCBranch};
    tol_w::Float64 = 1.0e-10,
    max_iter::Int = 80,
    max_outer_iter::Int = 25,
)::IndependentPhysicalDCReference
    n = length(buses)
    # Contract closed zero-ohm breakers into supernodes
    parent = collect(1:n)
    find_r(x) = (while parent[x] != x; parent[x] = parent[parent[x]]; x = parent[x]; end; x)
    for br in branches
        if br.closed && br.r_ohm == 0.0
            ru, rv = find_r(br.from_idx), find_r(br.to_idx)
            if ru != rv
                parent[ru] = rv
            end
        end
    end
    roots = sort!(unique([find_r(i) for i in 1:n]))
    sn_of = [findfirst(==(find_r(i)), roots) for i in 1:n]
    ns = length(roots)
    members = [Int[] for _ in 1:ns]
    for i in 1:n
        push!(members[sn_of[i]], i)
    end

    # Assemble dense conductance matrix on supernodes
    G = zeros(Float64, ns, ns)
    for i in 1:n
        s = sn_of[i]
        G[s, s] += buses[i].g_shunt_s
    end
    for br in branches
        (br.closed && br.r_ohm > 0.0) || continue
        si, sj = sn_of[br.from_idx], sn_of[br.to_idx]
        g = 1.0 / br.r_ohm
        k = br.voltage_ratio
        G[si, si] += g * k * k
        G[sj, sj] += g
        G[si, sj] -= g * k
        G[sj, si] -= g * k
    end

    sn_is_slack = [any(i -> buses[i].bus_type === :slack, members[s]) for s in 1:ns]
    sn_v_slack = [
        let sl = [buses[i].v_spec_v for i in members[s] if buses[i].bus_type === :slack]
            isempty(sl) ? buses[members[s][1]].nominal_v : sl[1]
        end for s in 1:ns
    ]
    modes = [b.bus_type for b in buses]

    function bus_power_net(i::Int, v::Float64)
        b = buses[i]
        vr = v / b.nominal_v
        pl = b.p_load_w * (b.zip_z * vr * vr + b.zip_i * vr + b.zip_p)
        pg = if modes[i] === :droop
            b.p_gen_w + (b.v_spec_v - v) / b.droop_v_per_w
        elseif modes[i] === :droop_pmax
            b.p_max_w
        elseif modes[i] === :droop_pmin
            b.p_min_w
        else
            b.p_gen_w
        end
        return pg, pl
    end

    function supernode_outflow(vs::Vector{Float64})
        out = zeros(Float64, ns)
        for i in 1:n
            s = sn_of[i]
            out[s] += buses[i].g_shunt_s * vs[s]
        end
        for br in branches
            (br.closed && br.r_ohm > 0.0) || continue
            si, sj = sn_of[br.from_idx], sn_of[br.to_idx]
            i_sec = (br.voltage_ratio * vs[si] - vs[sj]) / br.r_ohm
            out[si] += br.voltage_ratio * i_sec
            out[sj] -= i_sec
        end
        return out
    end

    function power_residual(vs::Vector{Float64})
        gv = supernode_outflow(vs)
        R = zeros(Float64, ns)
        for s in 1:ns
            if sn_is_slack[s]
                R[s] = vs[s] - sn_v_slack[s]
            else
                p_inj = 0.0
                for i in members[s]
                    pg, pl = bus_power_net(i, vs[s])
                    p_inj += (pg - pl)
                end
                R[s] = vs[s] * gv[s] - p_inj
            end
        end
        return R
    end

    vs = copy(sn_v_slack)
    for s in 1:ns
        if !sn_is_slack[s]
            # Average nominal/v_spec
            vs[s] = buses[members[s][1]].bus_type === :droop ? buses[members[s][1]].v_spec_v : buses[members[s][1]].nominal_v
        end
    end

    converged = false
    modes_stable = false
    for _ in 1:max_outer_iter
        converged = false
        for _ in 1:max_iter
            R = power_residual(vs)
            if all(s -> abs(R[s]) <= max(tol_w, 32.0 * abs(vs[s]) * G[s, s] * eps(max(1.0, abs(vs[s])))), 1:ns)
                converged = true
                break
            end
            # Central finite-difference dense Jacobian
            J = zeros(Float64, ns, ns)
            for j in 1:ns
                h = max(1.0e-7, 1.0e-7 * abs(vs[j]))
                vp = copy(vs); vp[j] += h
                vm = copy(vs); vm[j] -= h
                J[:, j] = (power_residual(vp) .- power_residual(vm)) ./ (2.0 * h)
            end
            dv = try
                -(J \ R)
            catch
                return IndependentPhysicalDCReference(false, Float64[], Float64[], Float64[], Float64[], NaN, NaN)
            end
            alpha = 1.0
            r0 = norm(R)
            stepped = false
            for _ in 1:25
                vt = vs .+ alpha .* dv
                if all(>(0.0), vt) && norm(power_residual(vt)) < r0
                    vs = vt
                    stepped = true
                    break
                end
                alpha *= 0.5
            end
            stepped || break
        end
        converged || break

        changed = false
        for i in 1:n
            b = buses[i]
            b.bus_type === :droop || continue
            vi = vs[sn_of[i]]
            pu = b.p_gen_w + (b.v_spec_v - vi) / b.droop_v_per_w
            if modes[i] === :droop && pu > b.p_max_w + tol_w
                modes[i] = :droop_pmax; changed = true
            elseif modes[i] === :droop && pu < b.p_min_w - tol_w
                modes[i] = :droop_pmin; changed = true
            elseif modes[i] === :droop_pmax && pu < b.p_max_w - 10.0 * tol_w
                modes[i] = :droop; changed = true
            elseif modes[i] === :droop_pmin && pu > b.p_min_w + 10.0 * tol_w
                modes[i] = :droop; changed = true
            end
        end
        if !changed
            modes_stable = true
            break
        end
    end

    (converged && modes_stable) || return IndependentPhysicalDCReference(false, Float64[], Float64[], Float64[], Float64[], NaN, NaN)

    v_bus = [vs[sn_of[i]] for i in 1:n]
    p_loss = [
        (br.closed && br.r_ohm > 0.0) ? ((br.voltage_ratio * v_bus[br.from_idx] - v_bus[br.to_idx])^2 / br.r_ohm) : 0.0
        for br in branches
    ]
    p_gen = zeros(Float64, n)
    p_load = zeros(Float64, n)
    p_shunt = [buses[i].g_shunt_s * v_bus[i]^2 for i in 1:n]
    gv = supernode_outflow(vs)
    for s in 1:ns
        if sn_is_slack[s]
            # Total supernode outflow power = vs[s] * gv[s] (includes supernode shunts)
            sl_idx = first(i for i in members[s] if buses[i].bus_type === :slack)
            non_sl_net = 0.0
            for i in members[s]
                if i == sl_idx
                    _, pl = bus_power_net(i, v_bus[i])
                    p_load[i] = pl
                else
                    pg, pl = bus_power_net(i, v_bus[i])
                    p_gen[i] = pg
                    p_load[i] = pl
                    non_sl_net += (pg - pl)
                end
            end
            p_gen[sl_idx] = vs[s] * gv[s] + p_load[sl_idx] - non_sl_net
        else
            for i in members[s]
                pg, pl = bus_power_net(i, v_bus[i])
                p_gen[i] = pg
                p_load[i] = pl
            end
        end
    end

    ebal = sum(p_gen) - sum(p_load) - sum(p_shunt) - sum(p_loss)
    max_mis = maximum(abs, power_residual(vs); init = 0.0)
    return IndependentPhysicalDCReference(true, v_bus, p_gen, p_load, p_loss, ebal, max_mis)
end
