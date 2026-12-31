using Printf
using AIMORA

const FD = AIMORA.FaultDuty
const DC = AIMORA.DCShortCircuitStudy

"""
Runnable 750 V DC BESS / traction microgrid short-circuit example.

Compares IEC 61660-1:1997 standard approximation functions against exact coupled
time-domain RLC transient simulation with stationary battery, DC-link capacitor,
current-limited rectifier, DC motor, cable impedances, and DC breaker arc clearing.
"""
function build_dc_substation_case()
    return DC.DCShortCircuitCase(
        name = "dc_750v_bess_traction_substation",
        buses = [
            DC.DCBusSpec("DC_MAIN_750V", 750.0),
            DC.DCBusSpec("DC_FEEDER_750V", 750.0),
        ],
        cables = [
            DC.DCCableSpec("CBL_MAIN", "DC_MAIN_750V", "DC_FEEDER_750V"; r_ohm = 0.012, l_henry = 2.5e-5),
        ],
        batteries = [
            DC.DCBatterySpec("BESS_BANK", "DC_MAIN_750V"; e_nominal_v = 750.0, r_internal_ohm = 0.035, l_internal_henry = 3e-5),
        ],
        capacitors = [
            DC.DCCapacitorSpec("DCLINK_CAP", "DC_MAIN_750V"; c_farad = 0.015, v_initial_v = 750.0, r_esr_ohm = 0.012, l_esl_henry = 1.5e-5),
        ],
        rectifiers = [
            DC.DCRectifierSpec("RECT_3MW", "DC_MAIN_750V"; v_dc_v = 750.0, r_dc_ohm = 0.06, l_dc_henry = 8e-4, i_limit_a = 4500.0),
        ],
        motors = [
            DC.DCMotorSpec("DC_DRIVE", "DC_FEEDER_750V"; e_back_v = 720.0, r_armature_ohm = 0.10, l_armature_henry = 1.5e-3, tau_mec_s = 0.05),
        ],
        breakers = [
            DC.DCBreakerSpec("DCB_MAIN", "DC_MAIN_750V"; trip_time_s = 0.008, arc_voltage_v = 1350.0, peak_rated_ka = 60.0, i2t_rated_ka2s = 25.0),
        ],
    )
end

function main()
    case = build_dc_substation_case()
    res_iec = DC.run_dc_short_circuit(case, DC.DCShortCircuitSettings(formulation = :iec_61660_1997, fault_buses = ["DC_MAIN_750V"], apply_breaker_clearing = false))
    if res_iec isa AIMORA.SolverUnavailableResult
        println("Open-core mode: $(res_iec.message)")
        return res_iec
    end
    res_rlc = DC.run_dc_short_circuit(case, DC.DCShortCircuitSettings(formulation = :time_domain_rlc, fault_buses = ["DC_MAIN_750V"], apply_breaker_clearing = true, fault_duration_s = 0.05, time_step_s = 5e-5))
    w_iec = DC.dc_fault_waveform_detail(res_iec, "DC_MAIN_750V")
    w_rlc = DC.dc_fault_waveform_detail(res_rlc, "DC_MAIN_750V")
    println("=== DC Short-Circuit Study (750 V BESS/Traction Substation) ===")
    @printf("IEC 61660-1:1997 (unclamped): i_p=%.3f kA @ t_p=%.3f ms | I_k=%.3f kA | I^2*t=%.3f kA^2*s\n",
        w_iec.i_peak_ka, 1e3 * w_iec.t_peak_s, w_iec.i_quasi_steady_ka, w_iec.i2t_ka2s)
    @printf("Time-Domain RLC (DC breaker): i_p=%.3f kA @ t_p=%.3f ms | cleared=%s @ %.2f ms | E_arc=%.2f kJ | I^2*t=%.3f kA^2*s\n",
        w_rlc.i_peak_ka, 1e3 * w_rlc.t_peak_s, string(w_rlc.cleared), 1e3 * w_rlc.t_clear_s, w_rlc.arc_energy_kj, w_rlc.i2t_ka2s)
    return (iec = res_iec, rlc = res_rlc)
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
