module DCShortCircuitReference

export independent_dc_rl_step_exact,
       independent_dc_rlc_discharge_exact,
       independent_dc_breaker_clearing_exact

"""
    independent_dc_rl_step_exact(t, e_v, r_ohm, l_henry)

Exact analytical DC RL step response `i(t) = (E/R)*(1 - exp(-R*t/L))` (A).
"""
function independent_dc_rl_step_exact(t::Real, e_v::Real, r_ohm::Real, l_henry::Real)
    return (Float64(e_v) / Float64(r_ohm)) * (1.0 - exp(-Float64(r_ohm) * Float64(t) / Float64(l_henry)))
end

"""
    independent_dc_rlc_discharge_exact(t, v0, r, l, c)

Exact analytical series RLC capacitor discharge current `i(t)` (A) for
underdamped, critically damped, and overdamped regimes.
"""
function independent_dc_rlc_discharge_exact(t::Real, v0::Real, r::Real, l::Real, c::Real)
    tf = Float64(t); V = Float64(v0); R = Float64(r); L = Float64(l); C = Float64(c)
    tf <= 0.0 && return 0.0
    δ = R / (2.0 * L)
    ω0 = 1.0 / sqrt(L * C)
    if ω0 > δ * (1.0 + 1e-9)
        ωd = sqrt(ω0^2 - δ^2)
        return (V / (ωd * L)) * exp(-δ * tf) * sin(ωd * tf)
    elseif abs(ω0 - δ) <= 1e-9 * max(ω0, δ)
        return (V / L) * tf * exp(-δ * tf)
    else
        γ = sqrt(δ^2 - ω0^2)
        return (V / (2.0 * γ * L)) * (exp(-(δ - γ) * tf) - exp(-(δ + γ) * tf))
    end
end

"""
    independent_dc_breaker_clearing_exact(e_v, r_ohm, l_henry, t_trip_s, v_arc_v)

Exact closed-form analytical clearing time `t_clear_s` and absorbed arc energy
`arc_energy_kj` for a single RL battery branch interrupted at `t_trip_s` by a
constant DC breaker arc voltage `v_arc_v > e_v`.
"""
function independent_dc_breaker_clearing_exact(
    e_v::Real,
    r_ohm::Real,
    l_henry::Real,
    t_trip_s::Real,
    v_arc_v::Real,
)
    E = Float64(e_v); R = Float64(r_ohm); L = Float64(l_henry)
    tt = Float64(t_trip_s); Va = Float64(v_arc_v)
    Va > E || throw(ArgumentError("v_arc_v must exceed e_v for DC interruption"))
    τ = L / R
    i_trip = (E / R) * (1.0 - exp(-tt / τ))
    # For t >= t_trip: L di/dt + R i = E - Va < 0
    # i(t_trip + dt) = i_inf + (i_trip - i_inf) * exp(-dt / tau), i_inf = (E - Va)/R < 0
    i_inf = (E - Va) / R
    dt_arc = τ * log((i_trip - i_inf) / (-i_inf))
    t_clear = tt + dt_arc
    # Exact integral int_0^{dt_arc} i(s) ds = i_inf * dt_arc + tau * (i_trip - i_inf) * (1 - exp(-dt_arc / tau))
    # Note (i_trip - i_inf) * (1 - exp(-dt_arc/tau)) = i_trip!
    q_arc = i_inf * dt_arc + τ * i_trip
    arc_energy_kj = (Va * q_arc) / 1000.0
    return (i_trip_a = i_trip, t_clear_s = t_clear, arc_energy_kj = arc_energy_kj)
end

end
