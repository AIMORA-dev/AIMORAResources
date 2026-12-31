#!/usr/bin/env julia
# Example: IEEE Std 80-2013 Substation Grounding Grid Design & Multi-Year Expansion Planning

using AIMORA
using AIMORA.GroundingPlanningStudy

g_case = GroundingGridCase(;
    name = "annex_b_70x70", lx_m = 70.0, ly_m = 70.0, spacing_d_m = 7.0, burial_depth_h_m = 0.5,
    conductor_area_mm2 = 120.0, n_ground_rods = 20, rod_length_m = 7.5,
    rho_soil_ohm_m = 400.0, rho_surface_ohm_m = 2500.0, surface_thickness_m = 0.102,
    fault_current_ka = 3.18, split_factor = 0.60, x_over_r = 15.0, fault_duration_s = 0.50,
    body_weight_kg = 70,
)
res = run_substation_grounding(g_case)
if res isa AIMORA.SolverUnavailableResult
    println("Grounding mode = ", res.mode)
else
    println("IEEE 80 status=", res.status, " Rg=", round(res.grid_resistance_ohm; digits=3), " ohm",
            " Em=", round(res.e_mesh_v; digits=1), "/", round(res.e_touch_tolerable_v; digits=1), " V",
            " Es=", round(res.e_step_v; digits=1), "/", round(res.e_step_tolerable_v; digits=1), " V")
end
