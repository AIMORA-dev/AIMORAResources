using AIMORA
using AIMORAReferenceModels
using Printf

if !AIMORA.solver_available() && Base.find_package("AIMORASolvers") !== nothing
    @eval using AIMORASolvers
    @eval AIMORA.activate_solver!(AIMORASolvers.production_backend())
end

const IE = AIMORA.InertiaEstimationStudy

# Generate synthetic 20 ms PMU disturbance with synchronous inertia H_sync = 4.5 s
# and BESS virtual inertia K_d = 50 MW*s/Hz (equivalent H_vi = 1.5 s on 1000 MVA, 60 Hz).
truth = simulate_regional_frequency_truth(
    duration_s = 12.0,
    dt_s = 0.02,
    nominal_frequency_hz = 60.0,
    base_mva = 1000.0,
    h_sync_s = 4.5,
    damping_pu = 1.2,
    step_mw = -120.0,
    event_time_s = 2.0,
    bess_rated_mw = 200.0,
    bess_deadband_hz = 0.015,
    bess_droop_mw_per_hz = 100.0,
    bess_virtual_inertia_mws_per_hz = 50.0,
    bess_time_constant_s = 0.03,
    pmu_noise_std_hz = 0.0002,
    n_pmus = 3,
    seed = 20261230,
)

pmus = [
    IE.PMUStream(
        id = "PMU-$i",
        bus_id = "BUS-$i",
        weight = truth.pmu_weights[i],
        source_kind = :simulated_pmu,
        time_s = truth.time_s,
        frequency_hz = truth.pmu_frequencies_hz[i],
    ) for i in eachindex(truth.pmu_weights)
]
bess_model = IE.BESSAttributionModel(
    id = "BESS-AREA-1",
    rated_mw = 200.0,
    energy_mwh = 100.0,
    deadband_hz = 0.015,
    droop_mw_per_hz = 100.0,
    virtual_inertia_mws_per_hz = 50.0,
    time_constant_s = 0.03,
)
balance = IE.RegionalBalanceStreams(
    time_s = truth.time_s,
    p_disturbance_mw = truth.p_disturbance_mw,
    p_bess_measured_mw = truth.p_bess_mw,
)

for mode in (:measured, :reconstructed, :omitted)
    c = IE.InertiaEstimationCase(
        revision = "pilot-bess-$(mode)-v1",
        region_id = "pilot-60hz-area",
        nominal_frequency_hz = 60.0,
        base_mva = 1000.0,
        pmu_streams = pmus,
        balance = balance,
        bess_models = [bess_model],
        settings = IE.InertiaEstimationSettings(
            method = :disturbance_swing,
            regime = :disturbance,
            bess_attribution = mode,
            event_time_s = 2.0,
            estimation_window_s = 1.6,
        ),
    )
    @assert isempty(IE.validate_inertia_case(c))
    r = IE.run_inertia_estimation(c)
    if r isa AIMORA.SolverUnavailableResult
        println("BESS mode=$mode: open_core mode ($(r.message))")
    else
        @printf("BESS mode=%-13s kind=%-20s H=%.3f s (95%% CI [%.3f, %.3f]) E=%.0f MWs status=%s\n",
            mode, r.inertia_kind, r.h_est_s, r.ci95_low_s, r.ci95_high_s, r.kinetic_energy_mws, r.validity_status)
    end
end
