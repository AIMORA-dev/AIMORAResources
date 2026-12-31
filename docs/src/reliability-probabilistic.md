# Reliability and uncertainty

Define outage events, restoration assumptions and the population of customers or equipment represented by each reported index.

> **Method reference** · Check the [study index](generated/study-catalog.md) for implementation status and the [solver guide](solver-reference.md) for execution requirements.

## Formulation and scope

`AIMORA.ReliabilityProbabilisticStudy` provides canonical distribution and generation-adequacy reliability assessment (`REQ-RELIABILITY-001`) alongside correlated probabilistic AC power flow and scenario reduction (`REQ-PROBABILISTIC-001`).

## Distribution Reliability and HL-I Adequacy

`run_reliability_analysis` produces `ReliabilityResult` reporting IEEE Std 1366-2022 system and load-point indices (`SAIFI`, `SAIDI`, `CAIDI`, `ASAI`, `ENS`, `AENS`) and Roy Billinton HL-I adequacy indices (`LOLP`, `LOLE`, `EENS`):

- **`:analytical_radial`:** Exact radial feeder enumeration accounting for upstream sectionalizing isolation switches and normally-open tie-switch backfeed transfer capacity limits.
- **`:analytical_cutset`:** Exact 1st-order and 2nd-order minimal cut-set enumeration for parallel and meshed supply paths using repairable overlapping outage rates $\lambda_{12} = \lambda_1 \lambda_2 (r_1 + r_2) / 8760$.
- **`:sequential_monte_carlo`:** Deterministic portable Xoshiro256++ chronological annual sampling with exponential time-to-failure and time-to-repair draws, 95% confidence intervals, coefficient of variation (`cov_saidi`), and SHA-256 stream digest.
- **`:copt_exact`:** Exact recursive discrete Capacity Outage Probability Table (COPT) convolution across generation units against constant or 8,760-hour chronological load profiles.

## Correlated Probabilistic Power Flow and Scenario Reduction

`run_probabilistic_power_flow` samples correlated uncertain bus loads and generation (`:normal`, `:lognormal`, `:uniform`, `:weibull`) via Gaussian-copula Cholesky correlation under `:monte_carlo`, stratified `:latin_hypercube`, or low-discrepancy `:sobol_qmc` sampling, solves full sparse AC Newton-Raphson power flow per sample, computes bus voltage / branch loading / system loss quantiles (`mean`, `std`, `p05`, `p50`, `p95`, violation probability), Spearman rank correlation sensitivities, and optional Kantorovich K-medoids scenario reduction with exact unit probability mass preservation.

## Scope and Limits

All probabilistic streams use portable deterministic seeding with SHA-256 verification digests. Independent scientific qualification is required before external regulatory or utility compliance claims.
