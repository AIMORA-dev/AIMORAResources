using Printf
using AIMORA

const FD = AIMORA.FaultDuty
const IEC = AIMORA.IECShortCircuitStudy

"""
Runnable IEC 60909-0:2016 industrial plant short-circuit study example.

Topology:
  110 kV Utility Grid -> 110/20 kV 40 MVA YNd Transformer -> 20 kV Main Bus
  20 kV Main Bus feeds:
    - 10 km 20 kV cable to 20 kV Plant Substation Bus (with 8 MVA PV/BESS converter IBR + 4 MW MV motor)
    - 20/0.4 kV 1.6 MVA Dyn11 Distribution Transformer -> 0.4 kV LV Switchboard

Demonstrates both maximum (`:max_fault`) and minimum (`:min_fault`) IEC 60909-0:2016
regimes across 3-phase, SLG, LL, and LLG faults, equipment duty rating checks,
and reusable `FaultDutyEnvelope` construction for downstream protection studies.
"""
function build_industrial_iec60909_case()
    return IEC.IECShortCircuitCase(
        name = "industrial_110_20_0p4kv_iec60909",
        frequency_hz = 50.0,
        base_mva = 100.0,
        buses = [
            IEC.IECBusSpec("HV_110kV", 110.0),
            IEC.IECBusSpec("MV_MAIN_20kV", 20.0),
            IEC.IECBusSpec("MV_PLANT_20kV", 20.0),
            IEC.IECBusSpec("LV_SWBD_0p4kV", 0.4; lv_tolerance = :lv_10pct),
        ],
        external_grids = [
            IEC.IECExternalGridSpec(
                "UTILITY_110kV", "HV_110kV";
                sk_max_mva = 2500.0, sk_min_mva = 1500.0,
                r_over_x = 0.1, x0_over_x1 = 1.2, r0_over_x1 = 0.12,
            ),
        ],
        transformers_2w = [
            IEC.IECTransformer2WSpec(
                "T_MAIN_40MVA", "HV_110kV", "MV_MAIN_20kV";
                sn_mva = 40.0, uhv_kv = 110.0, ulv_kv = 20.0,
                ukr_pct = 12.0, urr_pct = 0.45, vector_group = :YNyn,
                zn_lv_ohm = 5.0 + 0.0im,
            ),
            IEC.IECTransformer2WSpec(
                "T_LV_1p6MVA", "MV_PLANT_20kV", "LV_SWBD_0p4kV";
                sn_mva = 1.6, uhv_kv = 20.0, ulv_kv = 0.4,
                ukr_pct = 6.0, urr_pct = 1.1, vector_group = :Dyn,
            ),
        ],
        lines = [
            IEC.IECLineSpec(
                "CBL_20kV_10km", "MV_MAIN_20kV", "MV_PLANT_20kV";
                r1_ohm = 1.25, x1_ohm = 1.15, r0_ohm = 3.80, x0_ohm = 3.45,
                min_fault_temp_c = 80.0,
            ),
        ],
        motors = [
            IEC.IECMotorSpec(
                "M_COMP_4MW", "MV_PLANT_20kV";
                p_rated_mw = 4.0, un_kv = 20.0, ilr_over_ir = 6.0, pole_pairs = 2,
            ),
        ],
        converters = [
            IEC.IECConverterIBRSpec(
                "BESS_PV_8MVA", "MV_PLANT_20kV";
                sn_mva = 8.0, un_kv = 20.0, k_pf = 1.15,
            ),
        ],
        equipment_ratings = [
            IEC.IECEquipmentRatingSpec("CB_MV_MAIN", "MV_MAIN_20kV"; ik_double_prime_rated_ka = 16.0, ip_rated_ka = 40.0, ib_rated_ka = 16.0, ith_rated_ka = 16.0),
            IEC.IECEquipmentRatingSpec("CB_LV_SWBD", "LV_SWBD_0p4kV"; ik_double_prime_rated_ka = 50.0, ip_rated_ka = 105.0),
        ],
    )
end

function main()
    case = build_industrial_iec60909_case()
    settings_max = IEC.IECShortCircuitSettings(
        regime = :max_fault,
        fault_types = [:three_phase, :slg, :ll, :llg],
        kappa_method = :method_c,
        breaking_time_s = 0.08,
        fault_duration_s = 1.0,
    )
    res_max = IEC.run_iec_short_circuit(case, settings_max)
    if res_max isa AIMORA.SolverUnavailableResult
        println("Open-core mode: $(res_max.message)")
        return res_max
    end
    settings_min = IEC.IECShortCircuitSettings(
        regime = :min_fault,
        fault_types = [:three_phase, :slg],
        kappa_method = :method_c,
        breaking_time_s = 0.08,
        fault_duration_s = 1.0,
    )
    res_min = IEC.run_iec_short_circuit(case, settings_min)

    println("=== IEC 60909-0:2016 Short-Circuit Study ($(res_max.standard.standard_id)) ===")
    println("Status: $(res_max.status) | All ratings passed: $(res_max.all_ratings_passed) | Worst util: $(round(res_max.worst_utilization_pct; digits=1))%")
    for bus in case.buses
        env3 = FD.min_max_fault_envelope(res_max, res_min, bus.id; fault_type = :three_phase)
        d3 = FD.fault_duty_for_bus(res_max, bus.id; fault_type = :three_phase)
        d1 = FD.fault_duty_for_bus(res_max, bus.id; fault_type = :slg)
        @printf(
            "%-14s | 3ph Ik'' max=%.3f min=%.3f kA | ip=%.3f kA | Ib=%.3f kA | Ith=%.3f kA | SLG=%.3f kA\n",
            bus.id, env3.max_ik_double_prime_ka, env3.min_ik_double_prime_ka,
            d3.ip_ka, d3.ib_ka, d3.ith_ka, d1.ik_double_prime_ka,
        )
    end
    return res_max
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
