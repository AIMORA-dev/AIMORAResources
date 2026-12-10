#!/usr/bin/env julia
include(joinpath(@__DIR__, "..", "..", "load_aimora.jl"))
using AIMORA
using AIMORASolvers
include(joinpath(@__DIR__, "..", "..", "support", "ExampleSupport.jl"))
using .ExampleSupport: write_waveform_svg

AIMORA.solver_available() || AIMORA.activate_solver!(AIMORASolvers.production_backend())
const EMT = AIMORA.EMTStudy

function main(output_dir, step_s)
    study = EMT.configure_battery_transient(; step_s)
    try
        EMT.run_battery_transient!(study)
    catch
        @error "Battery transient stopped" last_accepted_tick=study.inverter.accepted_step_index step_s
        rethrow()
    end
    trace = EMT.battery_transient_trace(study)
    mkpath(output_dir)
    pre = trace.precharge
    open(joinpath(output_dir, "precharge.csv"), "w") do io
        println(io, "time_s,dc_link_voltage_v,pack_current_a,main_contactor_closed")
        for i in eachindex(pre.time_s)
            println(io, join((pre.time_s[i], pre.dc_link_voltage_v[i],
                pre.pack_current_a[i], i == lastindex(pre.time_s)), ','))
        end
    end
    ac = trace.inverter
    open(joinpath(output_dir, "grid_connected.csv"), "w") do io
        println(io, "time_after_close_s,dc_link_voltage_v,pack_current_a,pack_terminal_power_w,soc,stored_energy_j,pack_loss_j,ac_active_power_w,converter_a_a,converter_b_a,converter_c_a,operating_mode")
        for i in eachindex(ac.time_s)
            println(io, join((ac.time_s[i], ac.dc_link_voltage_v[i],
                trace.pack_current_a[i], trace.pack_terminal_power_w[i],
                trace.state_of_charge[i], trace.stored_energy_j[i], trace.ohmic_loss_j[i],
                ac.active_power_w[i], ac.converter_current_a[:, i]..., ac.operating_mode[i]), ','))
        end
    end
    write_waveform_svg(
        joinpath(output_dir, "pack_current.svg"),
        ac.time_s,
        ["Pack" => trace.pack_current_a];
        title = "Battery pack current after contactor close",
        x_label = "time after close (s)",
        y_label = "pack current (A)",
    )
    println("Main contactor closed at ", pre.contactor_close_time_s, " s")
    println("Pack current extrema (A): ", extrema(trace.pack_current_a))
    println("Peak converter current (A): ", maximum(abs, ac.converter_current_a))
    println("Maximum nonlinear KCL residual (A): ", ac.metrics.maximum_nonlinear_kcl_residual_a)
    println("Initial and final SOC: ", first(trace.state_of_charge), ", ", last(trace.state_of_charge))
end

length(ARGS) <= 2 || error("usage: run.jl [output_directory] [step_seconds]")
output_dir = isempty(ARGS) ? joinpath(@__DIR__, "outputs") : ARGS[1]
step_s = length(ARGS) == 2 ? parse(Float64, ARGS[2]) : 2e-6
Base.invokelatest(main, output_dir, step_s)
