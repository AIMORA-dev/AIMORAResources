module UnbalancedFaultReference

using LinearAlgebra

export independent_open_conductor_sequence_analytical,
       independent_cross_country_dense_solve,
       independent_nonlinear_hif_thevenin_root

const _A = cis(2.0 * pi / 3.0)
const _A2 = cis(-2.0 * pi / 3.0)
const _FA = ComplexF64[1 1 1; 1 _A2 _A; 1 _A _A2]

"""
    independent_open_conductor_sequence_analytical(z1_tot, z2_tot, z0_tot, e_ln_kv, n_open)

Classical Anderson textbook sequence-network analytical solution for a radial
symmetric source + line + grounded load with total loop sequence impedances
`(z1_tot, z2_tot, z0_tot)` when `n_open = 1` (phase A open) or `n_open = 2`
(phases B and C open).
- 1-open (phase A): parallel connection of Z2 and Z0 in series with Z1 ->
  `I_a1 = E / (Z1 + (Z2*Z0)/(Z2+Z0))`, `V_break_a = 3 * I_a1 * (Z2*Z0)/(Z2+Z0)`.
- 2-open (phases B & C): series connection of Z1, Z2, Z0 ->
  `I_a1 = I_a2 = I_a0 = E / (Z1 + Z2 + Z0)`, `I_a = 3 * I_a1`, `I_b = I_c = 0`.
"""
function independent_open_conductor_sequence_analytical(
    z1_tot::ComplexF64,
    z2_tot::ComplexF64,
    z0_tot::ComplexF64,
    e_ln_kv::ComplexF64,
    n_open::Int,
)
    if n_open == 1
        zp = (z2_tot * z0_tot) / (z2_tot + z0_tot)
        i1 = e_ln_kv / (z1_tot + zp)
        i2 = -i1 * z0_tot / (z2_tot + z0_tot)
        i0 = -i1 * z2_tot / (z2_tot + z0_tot)
        dv_seq = ComplexF64[i0 * z0_tot, zp * i1, i2 * z2_tot]
        #Wait: across the open conductor on phase A: V_a_break = V_0 + V_1 + V_2 = 3 * V_1_break = 3 * zp * i1
        v_break_a = 3.0 * zp * i1
        i_abc = _FA * ComplexF64[i0, i1, i2]
        return (
            i_abc_ka = (i_abc[1], i_abc[2], i_abc[3]),
            v_break_abc_kv = (v_break_a, 0.0 + 0.0im, 0.0 + 0.0im),
        )
    elseif n_open == 2
        i1 = e_ln_kv / (z1_tot + z2_tot + z0_tot)
        i_abc = _FA * ComplexF64[i1, i1, i1]
        v_b_break = (_A2 - 1.0) * (e_ln_kv - z1_tot * i1) # placeholder; exact via sequence drop:
        # Across open phases B and C: V0_b = -z0*i1, V1_b = e - z1*i1, V2_b = -z2*i1 -> V_break = A * [V0, V1, V2]
        # Wait: V_from - V_to across break satisfies V_break_a = 0, and V_break_0 + V_break_1 + V_break_2 = 0
        # By KVL: V_break_1 = E - Z1*I1, V_break_2 = -Z2*I1, V_break_0 = -Z0*I1
        v_b_vec = _FA * ComplexF64[-z0_tot * i1, e_ln_kv - z1_tot * i1, -z2_tot * i1]
        return (
            i_abc_ka = (i_abc[1], i_abc[2], i_abc[3]),
            v_break_abc_kv = (v_b_vec[1], v_b_vec[2], v_b_vec[3]),
        )
    else
        throw(ArgumentError("n_open must be 1 or 2"))
    end
end

"""
    independent_cross_country_dense_solve(Y_full, I_src, pinned_nodes)

Independent dense nodal reduction for simultaneous bolted faults pinning an
arbitrary subset `pinned_nodes` to zero voltage (`V[pinned] = 0`), returning
exact nodal voltage vector `V` and injected fault currents `I_f = I_src - Y * V`.
"""
function independent_cross_country_dense_solve(
    Y_full::AbstractMatrix{ComplexF64},
    I_src::AbstractVector{ComplexF64},
    pinned_nodes::AbstractVector{Int},
)
    n = length(I_src)
    free = [i for i in 1:n if !(i in pinned_nodes)]
    V = zeros(ComplexF64, n)
    V[free] = Matrix{ComplexF64}(Y_full[free, free]) \ Vector{ComplexF64}(I_src[free])
    I_fault = Vector{ComplexF64}(I_src) - Matrix{ComplexF64}(Y_full) * V
    return (V = V, I_fault = I_fault)
end

"""
    independent_nonlinear_hif_thevenin_root(v_th_kv, z_th_ohm, r_base, r_arc, i_ref, exponent, v_arc_kv)

Independent scalar bisection solver for the exact nonlinear HIF equation:
`|I_ka| * |Z_th + R_f(|I_ka|)| - |V_th_kv| = 0`.
"""
function independent_nonlinear_hif_thevenin_root(
    v_th_kv::ComplexF64,
    z_th_ohm::ComplexF64,
    r_base::Float64,
    r_arc::Float64,
    i_ref::Float64,
    exponent::Float64,
    v_arc_kv::Float64,
)
    v_mag = abs(v_th_kv)
    rf(i_ka) = r_base + r_arc / ((i_ka + i_ref)^exponent) + (v_arc_kv > 0 ? v_arc_kv / max(i_ka, 1e-9) : 0.0)
    f(i_ka) = i_ka * abs(z_th_ohm + rf(i_ka)) - v_mag
    lo = 1e-8
    hi = max(1.0, v_mag / max(1e-3, abs(z_th_ohm) + r_base) * 2.0)
    while f(hi) < 0.0
        hi *= 2.0
    end
    for _ in 1:100
        mid = 0.5 * (lo + hi)
        if f(mid) < 0.0
            lo = mid
        else
            hi = mid
        end
    end
    i_star = 0.5 * (lo + hi)
    r_star = rf(i_star)
    return (i_ka = i_star, r_ohm = r_star)
end

end
