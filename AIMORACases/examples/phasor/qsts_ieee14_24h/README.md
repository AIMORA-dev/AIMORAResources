# IEEE 14-Bus 24-Hour QSTS Study with PV, Smart Inverters, BESS Arbitrage, OLTC, and Capacitors

[Study guide](../../../../docs/src/study-reference.md) · [Solver requirements](../../../../docs/src/solver-reference.md) · [Independent references](../../../../AIMORAReferenceModels/)

This example runs a 96-step (15-minute resolution) 24-hour quasi-static time-series study on the IEEE 14-bus network with:

- Diurnal residential/commercial load profiles and clear-sky PV weather profiles from `AIMORAReferenceModels`.
- A 25 MW PV plant with IEEE 1547-2018 Volt-VAR and Volt-Watt control at Bus 14.
- A 15 MW / 45 MWh battery energy storage system performing time-of-use tariff arbitrage at Bus 9.
- An OLTC voltage regulator on Transformer `T4_9` and a switched capacitor bank at Bus 14.
- Mid-day checkpoint/cold-restart verification and a 3-scenario load/DER uncertainty envelope.

## Usage

```bash
julia --project=AIMORA.jl AIMORAResources/AIMORACases/examples/phasor/qsts_ieee14_24h/run_example.jl
```

In open-core mode (no numerical solver activated), the script verifies the structured `SolverUnavailableResult` refusal contract. When an AIMORA solver backend is activated, it runs the full 24-hour QSTS study, checkpoint restart, and uncertainty envelope.
