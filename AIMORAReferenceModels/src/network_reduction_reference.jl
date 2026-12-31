module NetworkReductionReference

using LinearAlgebra

export star_delta_kron_reference,
       two_machine_zhukov_reference,
       rlc_two_port_exact_admittance,
       synthetic_norton_snapshots

"""
Closed-form analytical Star-Delta (`Y -> Delta`) Kron elimination of central node 0
connected to terminal buses 1, 2, 3 via impedances `z1`, `z2`, `z3`, central shunt
admittance `y0_shunt`, and central current injection `i0_inj`.
"""
function star_delta_kron_reference(;
    z1::ComplexF64,
    z2::ComplexF64,
    z3::ComplexF64,
    y0_shunt::ComplexF64 = 0.0 + 0.0im,
    i0_inj::ComplexF64 = 0.0 + 0.0im,
)
    y1 = inv(z1)
    y2 = inv(z2)
    y3 = inv(z3)
    y_sum = y1 + y2 + y3 + y0_shunt
    abs(y_sum) > 1.0e-14 || throw(ArgumentError("degenerate zero star sum admittance"))

    # Exact Kron-eliminated 3x3 admittance matrix: Y_eq[i,j] = (i==j ? yi : 0) - yi*yj / y_sum
    ys = ComplexF64[y1, y2, y3]
    Y_eq = zeros(ComplexF64, 3, 3)
    for i in 1:3, j in 1:3
        Y_eq[i, j] = (i == j ? ys[i] : 0.0 + 0.0im) - (ys[i] * ys[j]) / y_sum
    end
    # Exact equivalent current distribution from central bus 0: I_eq[i] = (yi / y_sum) * i0_inj
    I_eq = ComplexF64[(ys[i] / y_sum) * i0_inj for i in 1:3]
    return (
        Y_eq = Y_eq,
        y12_eq = -Y_eq[1, 2],
        y13_eq = -Y_eq[1, 3],
        y23_eq = -Y_eq[2, 3],
        i_eq = I_eq,
    )
end

"""
Exact closed-form Zhukov / Germond-Podmore aggregation of two coherent synchronous machines.
"""
function two_machine_zhukov_reference(;
    s1_mva::Real,
    h1_s::Real,
    xdp1_pu::Real,
    s2_mva::Real,
    h2_s::Real,
    xdp2_pu::Real,
)
    s1 = Float64(s1_mva); s2 = Float64(s2_mva)
    h1 = Float64(h1_s);   h2 = Float64(h2_s)
    x1 = Float64(xdp1_pu); x2 = Float64(xdp2_pu)
    s_eq = s1 + s2
    ke_eq = h1 * s1 + h2 * s2
    h_eq = ke_eq / s_eq
    xdp_eq = 1.0 / ((s1 / s_eq) / x1 + (s2 / s_eq) / x2)
    return (
        s_eq_mva = s_eq,
        h_eq_s = h_eq,
        ke_eq_mws = ke_eq,
        xdp_eq_pu = xdp_eq,
    )
end

"""
Exact closed-form 2-port passive resonant RLC ladder admittance matrix `Y(j*2*pi*f)`
with known strictly passive floor (`Re(Y(jw)) >= g_shunt`) and LHP resonant poles.
Port 1 connects to internal node 3 via (R13, L13); Port 2 connects to internal node 3
via (R23, L23); internal node 3 has shunt (G3, C3) to ground; Port 1 and Port 2 have
direct series link (R12, L12) and port shunts (G1, C1), (G2, C2).
"""
function rlc_two_port_exact_admittance(
    freq_hz::Real;
    f0_hz::Real = 60.0,
    r12::Real = 0.04, x12::Real = 0.25,
    r13::Real = 0.02, x13::Real = 0.14,
    r23::Real = 0.03, x23::Real = 0.18,
    g3::Real = 0.05, b3_cap::Real = 0.22,
    g1::Real = 0.01, b1_cap::Real = 0.04,
    g2::Real = 0.01, b2_cap::Real = 0.04,
)::Matrix{ComplexF64}
    rf = Float64(freq_hz) / Float64(f0_hz)
    y12 = inv(complex(Float64(r12), Float64(x12) * rf))
    y13 = inv(complex(Float64(r13), Float64(x13) * rf))
    y23 = inv(complex(Float64(r23), Float64(x23) * rf))
    y30 = complex(Float64(g3), Float64(b3_cap) * rf)
    y10 = complex(Float64(g1), Float64(b1_cap) * rf)
    y20 = complex(Float64(g2), Float64(b2_cap) * rf)

    y33 = y13 + y23 + y30
    Y11 = y10 + y12 + y13 - (y13 * y13) / y33
    Y22 = y20 + y12 + y23 - (y23 * y23) / y33
    Y12 = -y12 - (y13 * y23) / y33
    return ComplexF64[Y11 Y12; Y12 Y22]
end

"""
Deterministic synthetic multi-port phasor voltage/current snapshot generator for
independent verification of measurement-fitted Norton/Thevenin equivalents.
"""
function synthetic_norton_snapshots(
    Y_norton::AbstractMatrix{ComplexF64},
    I_norton::AbstractVector{ComplexF64};
    n_samples::Int = 30,
    noise_std::Float64 = 0.0,
)
    np = length(I_norton)
    size(Y_norton) == (np, np) || throw(ArgumentError("Y_norton size mismatch"))
    V = zeros(ComplexF64, np, n_samples)
    I = zeros(ComplexF64, np, n_samples)
    # Deterministic well-conditioned multi-port excitation using irrational-ratio phase/amplitude sweep
    for k in 1:n_samples
        for p in 1:np
            mag = 0.94 + 0.12 * (0.5 + 0.5 * sin(0.73 * k + 1.91 * p))
            ang = -0.18 + 0.36 * (0.5 + 0.5 * cos(0.51 * k + 2.37 * p))
            V[p, k] = mag * cis(ang)
        end
        Ik = I_norton .- Y_norton * @view(V[:, k])
        if noise_std > 0.0
            for p in 1:np
                # Deterministic zero-mean pseudo-Gaussian perturbation via Box-Muller on Weyl sequence
                u1 = mod(0.61803398875 * (k * np + p) + 0.137, 1.0)
                u2 = mod(0.75487766625 * (k * np + p) + 0.419, 1.0)
                u1 = clamp(u1, 1.0e-6, 1.0 - 1.0e-6)
                r = sqrt(-2.0 * log(u1)) * noise_std
                Ik[p] += complex(r * cos(2.0 * pi * u2), r * sin(2.0 * pi * u2))
            end
        end
        I[:, k] .= Ik
    end
    return (V = V, I = I)
end

end
