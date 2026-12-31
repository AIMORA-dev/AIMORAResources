# Battery frequency response

Follow the change in frequency and battery power after a disturbance. Mark when a control limit or energy constraint affects the response.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

AIMORA provides reduced dynamic-phasor Grid-Following (GFL) and Grid-Forming (GFM) inverter-based resource (IBR) models in `AIMORA.RMSDynamics` (`REQ-PHASOR-IBR-001`) and end-to-end frequency-response / battery fast frequency response (BESS FFR) workflows in `AIMORA.FrequencyResponseStudy` (`REQ-FREQUENCY-RESPONSE-001`).

## Grid-Following and Grid-Forming Phasor IBR Realizations

`RMSIBRSpec` integrates directly into the sparse rectangular network-coupled DAE model (`RMSNetworkDynamicModel`):

- **Grid-Following (`:gfl`):** Synchronous-reference-frame PLL (`kp_pll`, `ki_pll`), outer active/reactive/FFR power loops, inner current lag (`ti_s`), hard circular current saturation (`i_max_pu` with `:active` or `:reactive` priority), and low-voltage ride-through (`v_lvrt_pu`, `k_qv_lvrt`) reactive current support.
- **Grid-Forming (`:gfm`):** Virtual synchronous machine $P$-$\omega$ swing/droop (`h_vsm_s`, `d_vsm_pu`), $Q$-$V$ voltage loop (`tv_s`, `k_qv_droop`), virtual impedance $R_v + j X_v$, and circular current saturation (`i_max_pu`).
- **BESS FFR & Energy Accounting (`RMSFFRControlSpec`):** Supports `:none`, `:step`, `:droop`, `:derivative` (causal washout-filtered virtual inertia), and `:combined` modes; distinguishes `:shared_coi` (single fleet COI command) from `:local_pll` (distributed local sensing); enforces deadbands, ramp limits, charge/discharge MW limits, and continuous SoC energy tracking (`soc_min`..`soc_max`).

## Documented Open 60 Hz IEEE 39-Bus 7-Site 303 MW BESS Study

`ieee39_bess_303mw_sites()` defines seven explicit BESS sites across the 60 Hz IEEE 39-bus New England system totaling **303.0 MW / 606.0 MWh**:

| Site | Bus | Capacity (MW) | Energy Rating (MWh) | Initial SoC |
| --- | --- | ---: | ---: | ---: |
| `BESS_1` | `B4` | 52.0 | 104.0 | 0.50 |
| `BESS_2` | `B8` | 48.0 | 96.0 | 0.50 |
| `BESS_3` | `B15` | 38.0 | 76.0 | 0.50 |
| `BESS_4` | `B16` | 45.0 | 90.0 | 0.50 |
| `BESS_5` | `B20` | 50.0 | 100.0 | 0.50 |
| `BESS_6` | `B24` | 35.0 | 70.0 | 0.50 |
| `BESS_7` | `B27` | 35.0 | 70.0 | 0.50 |
| **Total** | **7 sites** | **303.0** | **606.0** | **0.50** |

`build_bess_ibr_specs` constructs matched-capacity comparisons across `:no_ffr`, `:aggregate_fleet`, and `:individual_sites` preserving identical total capacity, initial dispatch, headroom, and energy.

## 20 ms Simulated PMU Extraction, BESS Attribution, and Causal Prediction

- `extract_pmu_streams_20ms` resamples RMS trajectories onto a uniform 20 ms (50 Hz) reporting grid independently of adaptive DAE integration steps, with declared first-order reporting filter delay and provenance.
- `run_bess_attribution_on_pmu_record` evaluates `AIMORA.InertiaEstimationStudy` on the exact same fixed 20 ms PMU record with battery power `:measured`, `:reconstructed`, and `:omitted`, quantifying reconstruction error and keeping attribution omission strictly separate from a physical `:no_ffr` run.
- `fit_causal_frequency_predictor` and `predict_frequency_metrics` train strictly on historical disturbances (freezing all parameters before test evaluation) to forecast frequency nadir, zenith, timing, and signed windowed RoCoF on held-out disturbances.

## Known Boundaries and Limitations

- Reduced fundamental-frequency positive-sequence phasor IBR realizations do not model PWM switching harmonics, sub-cycle phase-domain converter faults, or unbalanced negative-sequence current control loops (which belong to detailed EMT studies).
- Matched EMT cross-fidelity comparison against detailed converter models remains bounded by each EMT model's admitted operating envelope.

## Example

See `AIMORACases/examples/phasor/frequency_response_39bus/run_example.jl` for an executable 60 Hz IEEE 39-bus 7-site 303 MW BESS FFR and 20 ms PMU inertia-attribution workflow.
