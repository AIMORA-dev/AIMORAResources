module FaultLocationReference

using LinearAlgebra

export independent_two_terminal_fault_phasors,
       independent_distributed_line_fault_phasors,
       independent_heterogeneous_tw_arrivals

"""
    independent_two_terminal_fault_phasors(; e_s, e_r, z_s, z_r, z1_per_km, length_km, x_fault_km, r_fault_ohm)

Independent closed-form two-terminal positive-sequence fault circuit solver
returning exact `(v_s, i_s, v_r, i_r, i_pre, v_f, i_f, infeed_angle_rad)` for a
fault at exact distance `x_fault_km` from terminal S with resistance `r_fault_ohm`.
"""
function independent_two_terminal_fault_phasors(;
    e_s::ComplexF64,
    e_r::ComplexF64,
    z_s::ComplexF64,
    z_r::ComplexF64,
    z1_per_km::ComplexF64,
    length_km::Real,
    x_fault_km::Real,
    r_fault_ohm::Real,
)
    L = Float64(length_km); x = Float64(x_fault_km); rf = Float64(r_fault_ohm)
    zL = z1_per_km * L
    i_pre = (e_s - e_r) / (z_s + zL + z_r)

    z_left = z_s + z1_per_km * x
    z_right = z_r + z1_per_km * (L - x)
    # Nodal equation at fault point F: (v_f - e_s)/z_left + (v_f - e_r)/z_right + v_f/rf = 0
    if rf <= 1e-12
        v_f = 0.0 + 0.0im
        i_s = e_s / z_left
        i_r = e_r / z_right
    else
        y_tot = inv(z_left) + inv(z_right) + inv(ComplexF64(rf, 0.0))
        v_f = (e_s / z_left + e_r / z_right) / y_tot
        i_s = (e_s - v_f) / z_left
        i_r = (e_r - v_f) / z_right
    end
    v_s = e_s - z_s * i_s
    v_r = e_r - z_r * i_r
    i_f = i_s + i_r
    # Current distribution factor d_S = z_right / (z_left + z_right)
    infeed_angle_rad = angle(z_right / (z_left + z_right))
    return (
        v_s = v_s, i_s = i_s, v_r = v_r, i_r = i_r,
        i_pre = i_pre, v_f = v_f, i_f = i_f,
        infeed_angle_rad = infeed_angle_rad,
    )
end

"""
    independent_distributed_line_fault_phasors(; e_s, e_r, z_s, z_r, z1_per_km, y1_per_km, length_km, x_fault_km, r_fault_ohm)

Independent exact hyperbolic ABCD distributed-parameter transmission line fault
synthesizer returning `(v_s, i_s, v_r, i_r)` for a long EHV line (with shunt
charging capacitance) faulted at exact distance `x_fault_km`.
"""
function independent_distributed_line_fault_phasors(;
    e_s::ComplexF64,
    e_r::ComplexF64,
    z_s::ComplexF64,
    z_r::ComplexF64,
    z1_per_km::ComplexF64,
    y1_per_km::ComplexF64,
    length_km::Real,
    x_fault_km::Real,
    r_fault_ohm::Real,
)
    L = Float64(length_km); x = Float64(x_fault_km); rf = Float64(r_fault_ohm)
    γ = sqrt(z1_per_km * y1_per_km)
    Zc = sqrt(z1_per_km / y1_per_km)
    # Exact pi-equivalent admittance matrices for left segment (0..x) and right segment (x..L)
    function _pi_y(len::Float64)
        ys = inv(Zc * sinh(γ * len))
        ysh = (cosh(γ * len) - 1.0) / (Zc * sinh(γ * len))
        return (ys = ys, ysh = ysh)
    end
    pL = _pi_y(x); pR = _pi_y(L - x)
    # 3-node nodal solve: nodes 1=S, 2=F, 3=R
    Y = zeros(ComplexF64, 3, 3)
    I_rhs = zeros(ComplexF64, 3)
    Y[1, 1] += inv(z_s) + pL.ys + pL.ysh; I_rhs[1] += e_s / z_s
    Y[1, 2] -= pL.ys; Y[2, 1] -= pL.ys
    Y[2, 2] += pL.ys + pL.ysh + pR.ys + pR.ysh + (rf > 1e-12 ? inv(ComplexF64(rf, 0.0)) : 1e12)
    Y[2, 3] -= pR.ys; Y[3, 2] -= pR.ys
    Y[3, 3] += inv(z_r) + pR.ys + pR.ysh; I_rhs[3] += e_r / z_r
    V = Y \ I_rhs
    v_s, v_f, v_r = V[1], V[2], V[3]
    i_s = (e_s - v_s) / z_s
    i_r = (e_r - v_r) / z_r
    return (v_s = v_s, i_s = i_s, v_r = v_r, i_r = i_r, v_f = v_f)
end

"""
    independent_heterogeneous_tw_arrivals(lengths_km, velocities_km_s, x_fault_km; t0_s=0.0, bias_s=0.0)

Compute exact wave-front arrival times `(t_local_s, t_remote_s, t_reflection_s)`
for a multi-section heterogeneous overhead+cable line.
"""
function independent_heterogeneous_tw_arrivals(
    lengths_km::AbstractVector{<:Real},
    velocities_km_s::AbstractVector{<:Real},
    x_fault_km::Real;
    t0_s::Real = 0.0,
    bias_s::Real = 0.0,
)
    tau_s = 0.0
    rem = Float64(x_fault_km)
    T_tot = sum(Float64(l) / Float64(v) for (l, v) in zip(lengths_km, velocities_km_s))
    for (l, v) in zip(lengths_km, velocities_km_s)
        lf = Float64(l); vf = Float64(v)
        if rem <= lf
            tau_s += rem / vf
            break
        else
            tau_s += lf / vf
            rem -= lf
        end
    end
    tau_r = T_tot - tau_s
    t_s = Float64(t0_s) + tau_s + Float64(bias_s)
    t_r = Float64(t0_s) + tau_r
    t_ref = Float64(t0_s) + 3.0 * tau_s
    return (t_local_s = t_s, t_remote_s = t_r, t_reflection_s = t_ref, total_transit_s = T_tot)
end

end
