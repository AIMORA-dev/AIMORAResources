using LinearAlgebra
using AIMORA
using AIMORAReferenceModels

const DSE = AIMORA.DynamicStateEstimationStudy

function build_smib_dse_case()
    mdl = DSE.synchronous_machine_dse_model(H_s = 4.5, D_pu = 2.0, xd_pu = 1.8, xdp_pu = 0.30, xq_pu = 1.7, Td0p_s = 6.0)
    times = collect(0.0:0.02:3.0)
    nt = length(times)
    # Terminal bus voltage dip from t=0.40s to t=0.52s, then recovery
    inputs = zeros(Float64, 3, nt)
    for (k, t) in enumerate(times)
        vt = (0.40 <= t <= 0.52) ? 0.55 : 1.00
        tht = (0.40 <= t <= 0.52) ? -0.15 : 0.0
        inputs[:, k] .= (vt, tht, 1.95)
    end
    x_true0 = [0.62, 1.0, 1.08, 0.80]
    truth = independent_rk4_truth_trajectory(mdl.solve_algebraic, mdl.rhs_diff, mdl.measure, x_true0, times, inputs)

    # Multirate: 50 Hz PMU (channels 1,2,3: Pe, Qe, omega) + 2 Hz SCADA (channel 4: |I|), plus dropout & outlier
    nz = deterministic_gaussian_noise(4, nt; sigma = 1.0, seed = 101)
    samples = DSE.DSEMeasurementSample[]
    for (k, t) in enumerate(times)
        pe = truth.h_true[1, k] + 0.008 * nz[1, k]
        qe = truth.h_true[2, k] + 0.008 * nz[2, k]
        om = truth.h_true[3, k] + 0.0005 * nz[3, k]
        if k == 45
            pe = NaN  # packet dropout
        elseif k == 75
            pe += 2.5 # gross PMU outlier spike
        end
        push!(samples, DSE.DSEMeasurementSample(time_s = t, channel_indices = [1, 2, 3], values = [pe, qe, om], sigmas = [0.008, 0.008, 0.0005], stream_kind = :pmu))
        if mod(k - 1, 25) == 0
            im_v = truth.h_true[4, k] + 0.015 * nz[4, k]
            push!(samples, DSE.DSEMeasurementSample(time_s = t, channel_indices = [4], values = [im_v], sigmas = [0.015], stream_kind = :scada))
        end
    end

    x0_guess = [0.45, 1.002, 0.95, 0.65]
    P0 = Matrix(Diagonal([0.25^2, 0.01^2, 0.2^2, 0.25^2]))
    Qc = Matrix(Diagonal([1e-5, 1e-6, 1e-4, 2e-4]))
    dc = DSE.DSECase(
        revision = "smib-dse-example-v1", model = mdl, times_s = times, inputs = inputs,
        x0 = x0_guess, P0 = P0, Q_process = Qc, measurements = samples,
    )
    return dc, truth
end

function main()
    dc, truth = build_smib_dse_case()
    r_ukf = DSE.run_dynamic_state_estimation(dc; settings = DSE.DSESettings(method = :ukf, outlier_mode = :reject))
    if r_ukf isa AIMORA.SolverUnavailableResult
        println("Open-core mode verified: run_dynamic_state_estimation returned SolverUnavailableResult (required capability = :$(r_ukf.required_capability))")
        return 0
    end
    r_ekf = DSE.run_dynamic_state_estimation(dc; settings = DSE.DSESettings(method = :ekf, outlier_mode = :reject))
    tail = 60:size(truth.x_true, 2)
    rmse_d_ukf = sqrt(mean((r_ukf.x_est[1, tail] .- truth.x_true[1, tail]) .^ 2))
    rmse_d_ekf = sqrt(mean((r_ekf.x_est[1, tail] .- truth.x_true[1, tail]) .^ 2))
    println("SMIB 4th-Order Machine DSE (50Hz PMU + 2Hz SCADA, dropout + outlier):")
    println("  UKF: status=$(r_ukf.status), rotor delta RMSE=$(round(rmse_d_ukf; digits=5)) rad, rejected=$(r_ukf.rejected_outlier_count), missing=$(r_ukf.missing_channel_count)")
    println("  EKF: status=$(r_ekf.status), rotor delta RMSE=$(round(rmse_d_ekf; digits=5)) rad, rejected=$(r_ekf.rejected_outlier_count), missing=$(r_ekf.missing_channel_count)")
    return 0
end

using Statistics
if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
