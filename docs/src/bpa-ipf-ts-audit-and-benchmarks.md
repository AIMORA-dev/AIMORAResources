# Historical BPA IPF/TS Audit Boundary and Multi-Scale Transmission Benchmarks

## Historical BPA Interactive Power Flow (IPF) and Transient Stability (TS) Audit Boundary

Per AIMORA's Phasor governance contract, any historical Bonneville Power Administration (BPA) Interactive Power Flow (IPF) or Transient Stability (TS) reference intake must remain strictly isolated as a separate historical profile and never override modern scientific equations, tolerances, or production Julia architecture.

### Current Archive Intake Status

- The pinned reference manifest (`references/packages.toml`) currently records official BPA archives for EMTP, Corona and Field Effects, ATADS, and Anypole, alongside modern open-source reference repositories.
- Official BPA IPF and BPA Transient Stability FOIA archives are **not yet pinned or cached** in `references/packages.toml`.
- Accordingly, AIMORA claims **zero** compiled BPA IPF or BPA Transient Stability legacy regression parity at this revision. Historical profile comparison remains explicitly pending archive intake, provenance/licence review, and isolated comparison runs.

## Multi-Scale Transmission Benchmark Suite

Modern scientific verification of AIMORA's sparse phasor solvers uses independently constructed reference equations and multi-scale public transmission test cases across seven bus-count tiers:

- **Canonical published topologies:** IEEE 9-bus (WSCC), IEEE 14-bus, and IEEE 39-bus (New England) benchmark parameters verified against independent rectangular AC Newton-Raphson and analytical KCL/loss balances.
- **Scalable synthetic meshed transmission grids (`30`, `57`, `118`, and `300` buses):** Deterministic meshed transmission topologies with multiple PV generators, transformers, shunts, and ring/chordal tie lines matching the bus/branch scale of standard IEEE transmission systems for P2/P3 sparse AC Newton-Raphson, Fast-Decoupled XB, sparse DC-OPF, and N-1 LODF contingency scaling benchmarks. These synthetic scale benchmarks are explicitly distinguished from official IEEE Common Data Format (CDF) datasets.

## Qualification Scope

All author-run benchmark timings, convergence residuals, and determinism checks are merged with independent Core qualification and Studio availability pending.
