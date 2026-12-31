#!/usr/bin/env julia
# Example: 4.16 kV 2.5 MVA Pump Motor Starting (DOL vs Soft Starter) & Power Quality Screening

using AIMORA
using AIMORA.MotorStartingPowerQualityStudy

motor = InductionMotorSpec("PUMP_M1"; rated_mva = 2.5, rated_kv = 4.16, r_s_pu = 0.015, x_s_pu = 0.085, x_m_pu = 3.4, r_r1_pu = 0.018, x_r1_pu = 0.085, h_inertia_s = 1.4, load_t0_pu = 0.10, load_t2_pu = 0.55, safe_stall_time_s = 15.0)
dol_case = MotorStartingCase(; name = "pump_dol", motor = motor, x_th_pu = 0.048, starter_method = :direct_online, v_bus_min_limit_pu = 0.80, t_end_s = 12.0)
ss_case  = MotorStartingCase(; name = "pump_soft", motor = motor, x_th_pu = 0.048, starter_method = :soft_starter, soft_starter_i_limit_pu = 3.8, v_bus_min_limit_pu = 0.80, t_end_s = 15.0)

r_dol = run_motor_starting(dol_case)
if r_dol isa AIMORA.SolverUnavailableResult
    println("Motor starting mode = ", r_dol.mode)
else
    r_ss = run_motor_starting(ss_case)
    println("DOL:  t_acc=", round(r_dol.acceleration_time_s; digits=2), " s, Vmin=", round(r_dol.min_bus_voltage_pu; digits=4), " pu, pass=", r_dol.voltage_dip_pass)
    println("Soft: t_acc=", round(r_ss.acceleration_time_s; digits=2), " s, Vmin=", round(r_ss.min_bus_voltage_pu; digits=4), " pu, pass=", r_ss.voltage_dip_pass)
end
