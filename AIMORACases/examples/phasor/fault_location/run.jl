using Printf
using AIMORA

const FL = AIMORA.FaultLocationStudy

"""
Runnable multi-method fault location example (IEEE Std C37.114-2014).

Demonstrates:
  1. Single-ended Takagi vs Double-ended Synchronized PMU on a 120 km 230 kV line
  2. Double-ended Traveling-Wave localization on a hybrid 40 km overhead + 10 km cable line
  3. Multi-lateral 13.8 kV distribution feeder disambiguation using Fault-Passage Indicators
"""
function main()
    # 1. Hybrid overhead + cable traveling-wave localization (true fault at 44.0 km = 4 km into cable)
    oh = FL.LineSectionSpec("OH_40km"; length_km = 40.0, z1_ohm_per_km = 0.05 + 0.38im, velocity_km_per_s = 295_000.0, sigma_velocity_km_per_s = 1_000.0)
    cbl = FL.LineSectionSpec("CBL_10km"; length_km = 10.0, z1_ohm_per_km = 0.08 + 0.14im, velocity_km_per_s = 170_000.0, sigma_velocity_km_per_s = 1_500.0)
    t_s = 40.0 / 295_000.0 + 4.0 / 170_000.0
    t_r = 6.0 / 170_000.0
    tw_req = FL.TravelingWaveMeasurementSpec([oh, cbl]; mode = :double_ended, t_local_s = t_s, t_remote_s = t_r, sigma_t_local_s = 1e-6, sigma_t_remote_s = 1e-6)
    res_tw = FL.run_traveling_wave_fault_location(tw_req)
    if res_tw isa AIMORA.SolverUnavailableResult
        println("Open-core mode: $(res_tw.message)")
        return res_tw
    end
    @printf("Traveling-Wave (OH+Cable): d=%.3f +/- %.3f km (95%% CI [%.3f, %.3f] km) in section %s\n",
        res_tw.distance_km, res_tw.sigma_km, res_tw.ci95_low_km, res_tw.ci95_high_km, res_tw.best_candidate.section_id)

    # 2. Multi-lateral distribution feeder with FPI disambiguation
    z1 = 0.20 + 0.40im; z0 = 0.60 + 1.20im
    secs = [
        FL.FeederSectionSpec("TRUNK", "SUB", "J1"; length_km = 3.0, z1_ohm_per_km = z1, z0_ohm_per_km = z0),
        FL.FeederSectionSpec("LAT_NORTH", "J1", "N_END"; length_km = 4.0, z1_ohm_per_km = z1, z0_ohm_per_km = z0),
        FL.FeederSectionSpec("LAT_SOUTH", "J1", "S_END"; length_km = 4.0, z1_ohm_per_km = z1, z0_ohm_per_km = z0),
    ]
    # True 3-phase bolted fault 2.0 km into LAT_SOUTH (5.0 km from substation)
    i_sub = ComplexF64(7.967, 0.0) / (5.0 * z1 + 1.0)
    v_sub = i_sub * (5.0 * z1 + 1.0)
    case_fpi = FL.DistributionFeederFaultCase(
        substation_bus = "SUB", sections = secs, fault_type = :three_phase,
        v_sub_kv = v_sub, i_sub_ka = i_sub,
        sensors = [
            FL.FeederSensorSpec("FPI_N", :fpi, "LAT_NORTH"; fault_seen = false),
            FL.FeederSensorSpec("FPI_S", :fpi, "LAT_SOUTH"; fault_seen = true),
        ],
    )
    res_dist = FL.run_distribution_fault_location(case_fpi)
    @printf("Distribution Feeder (FPI): best=%s @ %.3f km from SUB (ambiguous=%s, candidates=%d)\n",
        res_dist.best_candidate.section_id, res_dist.distance_km, string(res_dist.ambiguous), length(res_dist.candidates))
    return (tw = res_tw, dist = res_dist)
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
