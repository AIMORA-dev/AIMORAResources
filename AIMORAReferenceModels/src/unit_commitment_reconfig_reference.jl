module UnitCommitmentReconfigReference

# Independent reference models and canonical distribution benchmark data for
# REQ-UC-MARKET-001 (Unit Commitment & Economic Dispatch) and
# REQ-FEEDER-RECONFIG-001 (Feeder Reconfiguration & Service Restoration).
# Shares no production solver code.

export baran_wu_33bus_feeder_data,
       independent_exact_3unit_4h_uc_enumeration,
       independent_exact_6bus_spanning_tree_reconfig

"""
    baran_wu_33bus_feeder_data()

Canonical Baran & Wu (1989) IEEE 33-bus radial distribution test system
(12.66 kV, 3,715 kW + j 2,300 kvar total load, 32 normally-closed sectionalizing
branches `s1..s32`, and 5 normally-open tie switches `s33..s37`).
Reference: M. E. Baran & F. F. Wu, "Network Reconfiguration in Distribution Systems
for Loss Reduction and Load Balancing," IEEE Trans. Power Delivery, vol. 4, no. 2,
pp. 1401-1407, Apr. 1989.
"""
function baran_wu_33bus_feeder_data()
    # (bus_num, p_kw, q_kvar)
    loads = [
        (1, 0.0, 0.0), (2, 100.0, 60.0), (3, 90.0, 40.0), (4, 120.0, 80.0),
        (5, 60.0, 30.0), (6, 60.0, 20.0), (7, 200.0, 100.0), (8, 200.0, 100.0),
        (9, 60.0, 20.0), (10, 60.0, 20.0), (11, 45.0, 30.0), (12, 60.0, 35.0),
        (13, 60.0, 35.0), (14, 120.0, 80.0), (15, 60.0, 10.0), (16, 60.0, 20.0),
        (17, 60.0, 20.0), (18, 90.0, 40.0), (19, 90.0, 40.0), (20, 90.0, 40.0),
        (21, 90.0, 40.0), (22, 90.0, 40.0), (23, 90.0, 50.0), (24, 420.0, 200.0),
        (25, 420.0, 200.0), (26, 60.0, 25.0), (27, 60.0, 25.0), (28, 60.0, 20.0),
        (29, 120.0, 70.0), (30, 200.0, 600.0), (31, 150.0, 70.0), (32, 210.0, 100.0),
        (33, 60.0, 40.0),
    ]
    # (id, from, to, r_ohm, x_ohm, initially_closed)
    branches = [
        ("s1",  1,  2, 0.0922, 0.0470, true),
        ("s2",  2,  3, 0.4930, 0.2511, true),
        ("s3",  3,  4, 0.3660, 0.1864, true),
        ("s4",  4,  5, 0.3811, 0.1941, true),
        ("s5",  5,  6, 0.8190, 0.7070, true),
        ("s6",  6,  7, 0.1872, 0.6188, true),
        ("s7",  7,  8, 0.7114, 0.2351, true),
        ("s8",  8,  9, 1.0300, 0.7400, true),
        ("s9",  9, 10, 1.0440, 0.7400, true),
        ("s10", 10, 11, 0.1966, 0.0650, true),
        ("s11", 11, 12, 0.3744, 0.1238, true),
        ("s12", 12, 13, 1.4680, 1.1550, true),
        ("s13", 13, 14, 0.5416, 0.7129, true),
        ("s14", 14, 15, 0.5910, 0.5260, true),
        ("s15", 15, 16, 0.7463, 0.5450, true),
        ("s16", 16, 17, 1.2890, 1.7210, true),
        ("s17", 17, 18, 0.7320, 0.5740, true),
        ("s18", 2, 19, 0.1640, 0.1565, true),
        ("s19", 19, 20, 1.5042, 1.3554, true),
        ("s20", 20, 21, 0.4095, 0.4784, true),
        ("s21", 21, 22, 0.7089, 0.9373, true),
        ("s22", 3, 23, 0.4512, 0.3083, true),
        ("s23", 23, 24, 0.8980, 0.7091, true),
        ("s24", 24, 25, 0.8960, 0.7011, true),
        ("s25", 6, 26, 0.2030, 0.1034, true),
        ("s26", 26, 27, 0.2842, 0.1447, true),
        ("s27", 27, 28, 1.0590, 0.9337, true),
        ("s28", 28, 29, 0.8042, 0.7006, true),
        ("s29", 29, 30, 0.5075, 0.2585, true),
        ("s30", 30, 31, 0.9744, 0.9630, true),
        ("s31", 31, 32, 0.3105, 0.3619, true),
        ("s32", 32, 33, 0.3410, 0.5302, true),
        # 5 normally-open tie switches
        ("s33", 8, 21, 2.0000, 2.0000, false),
        ("s34", 9, 15, 2.0000, 2.0000, false),
        ("s35", 12, 22, 2.0000, 2.0000, false),
        ("s36", 18, 33, 0.5000, 0.5000, false),
        ("s37", 25, 29, 0.5000, 0.5000, false),
    ]
    return (v_base_kv = 12.66, loads = loads, branches = branches)
end

"""
    independent_exact_3unit_4h_uc_enumeration(units, demand, reserve, carbon_price)

Exact brute-force enumeration over all `2^(3*4) = 4,096` binary schedules for a
3-unit, 4-hour unit commitment problem (with min-up/down times, startup/shutdown costs,
spinning reserve, quadratic costs, and emissions pricing, no inter-hour ramp binding).
Solves exact analytical KKT lambda-iteration economic dispatch at every valid hour.
"""
function independent_exact_3unit_4h_uc_enumeration(units, demand::Vector{Float64}, reserve::Vector{Float64}, carbon_price::Float64)
    ng = length(units)
    T = length(demand)
    @assert ng == 3 && T == 4

    function valid_unit_sched(u, bits::Vector{Bool})
        cur = u.initial_on
        streak = u.initial_hours_in_state
        for t in 1:T
            if bits[t] == cur
                streak += 1
            else
                if cur && streak < u.min_up_hours
                    return false
                elseif !cur && streak < u.min_down_hours
                    return false
                end
                cur = bits[t]; streak = 1
            end
        end
        return true
    end

    # Analytical lambda-iteration ED for single hour with strictly convex c2 > 0
    function exact_hour_ed(on_flags::Vector{Bool}, D::Float64)
        pmin_s = sum(on_flags[g] ? units[g].p_min_mw : 0.0 for g in 1:ng)
        pmax_s = sum(on_flags[g] ? units[g].p_max_mw : 0.0 for g in 1:ng)
        (D < pmin_s - 1e-9 || D > pmax_s + 1e-9) && return Inf
        lo = -1e4; hi = 1e4
        for _ in 1:80
            mid = 0.5 * (lo + hi)
            p_tot = 0.0
            for g in 1:ng
                on_flags[g] || continue
                c1e = units[g].c1_per_mw + units[g].emission_t_per_mwh * carbon_price
                p_tot += clamp((mid - c1e) / (2.0 * units[g].c2_per_mw2), units[g].p_min_mw, units[g].p_max_mw)
            end
            if p_tot < D
                lo = mid
            else
                hi = mid
            end
        end
        lam = 0.5 * (lo + hi)
        cost = 0.0
        for g in 1:ng
            on_flags[g] || continue
            c1e = units[g].c1_per_mw + units[g].emission_t_per_mwh * carbon_price
            p = clamp((lam - c1e) / (2.0 * units[g].c2_per_mw2), units[g].p_min_mw, units[g].p_max_mw)
            cost += units[g].c0_fixed + c1e * p + units[g].c2_per_mw2 * p^2
        end
        return cost
    end

    # Enumerate valid schedules per unit
    valid_per_unit = [Vector{Vector{Bool}}() for _ in 1:ng]
    for g in 1:ng
        for mask in 0:((1 << T) - 1)
            bits = Bool[((mask >> (t - 1)) & 1) == 1 for t in 1:T]
            valid_unit_sched(units[g], bits) && push!(valid_per_unit[g], bits)
        end
    end

    best_cost = Inf
    best_U = falses(ng, T)
    for s1 in valid_per_unit[1], s2 in valid_per_unit[2], s3 in valid_per_unit[3]
        U = vcat(permutedims(s1), permutedims(s2), permutedims(s3))
        ok = true
        tot = 0.0
        for t in 1:T
            cap = sum(U[g, t] ? units[g].p_max_mw : 0.0 for g in 1:ng)
            if cap + 1e-9 < demand[t] + reserve[t]
                ok = false; break
            end
            hc = exact_hour_ed(vec(U[:, t]), demand[t])
            if !isfinite(hc)
                ok = false; break
            end
            tot += hc
        end
        ok || continue
        for g in 1:ng
            prev = units[g].initial_on
            for t in 1:T
                cur = U[g, t]
                if !prev && cur
                    tot += units[g].startup_cost
                elseif prev && !cur
                    tot += units[g].shutdown_cost
                end
                prev = cur
            end
        end
        if tot < best_cost
            best_cost = tot
            best_U = copy(U)
        end
    end
    return (best_cost = best_cost, best_commitment = best_U)
end

"""
    independent_exact_6bus_spanning_tree_reconfig(v_base_kv, loads, branches)

Independent exact brute-force enumeration over ALL spanning trees of a small
6-bus distribution network (choosing 5 branches out of all edges), solving each
radial tree via direct complex nodal Gauss-Seidel / FBS power flow to certify
the exact global minimum AC loss and optimal open-switch set.
"""
function independent_exact_6bus_spanning_tree_reconfig(v_base_kv::Float64, loads, branches)
    nb = length(loads)
    nl = length(branches)
    z_base = v_base_kv^2
    s_base = 1000.0

    best_loss = Inf
    best_open = String[]

    # Enumerate all subsets of size (nb - 1)
    for mask in 0:((1 << nl) - 1)
        count_ones(mask) == nb - 1 || continue
        # Check tree connectivity via BFS from bus 1
        adj = [Tuple{Int, Int}[] for _ in 1:nb]
        for e in 1:nl
            ((mask >> (e - 1)) & 1) == 1 || continue
            _, u, v, _, _ = branches[e]
            push!(adj[u], (v, e)); push!(adj[v], (u, e))
        end
        vis = falses(nb); vis[1] = true
        pb = zeros(Int, nb); pe = zeros(Int, nb)
        q = [1]; hd = 1
        while hd <= length(q)
            u = q[hd]; hd += 1
            for (w, e) in adj[u]
                vis[w] && continue
                vis[w] = true; pb[w] = u; pe[w] = e; push!(q, w)
            end
        end
        all(vis) || continue

        # Direct AC sweep
        V = fill(complex(1.0, 0.0), nb)
        I_e = zeros(ComplexF64, nl)
        for _ in 1:80
            In = [i == 1 ? 0.0im : conj(complex(loads[i][2] / s_base, loads[i][3] / s_base) / V[i]) for i in 1:nb]
            fill!(I_e, 0.0im)
            for k in nb:-1:2
                u = q[k]; e = pe[u]
                I_e[e] = In[u]; In[pb[u]] += In[u]
            end
            for k in 2:nb
                u = q[k]; e = pe[u]
                _, _, _, r, x = branches[e]
                V[u] = V[pb[u]] - complex(r / z_base, x / z_base) * I_e[e]
            end
        end
        loss_kw = 0.0
        for e in 1:nl
            ((mask >> (e - 1)) & 1) == 1 || continue
            loss_kw += abs2(I_e[e]) * (branches[e][4] / z_base) * s_base
        end
        if loss_kw < best_loss
            best_loss = loss_kw
            best_open = [branches[e][1] for e in 1:nl if ((mask >> (e - 1)) & 1) == 0]
        end
    end
    return (best_loss_kw = best_loss, best_open_switches = sort!(best_open))
end

end # module UnitCommitmentReconfigReference
