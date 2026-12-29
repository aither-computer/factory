# Choosing verification evidence

**Choose the claim before the tool.** Require a formal obligation for every public capability, including the factory’s own control decisions. Record whether a result is unconditional within a formal model, conditional on named external behavior, bounded, empirical or missing. A capability cannot inherit stronger support than its dependencies justify. “The build passed” is not a theorem.

## Connect the models

```mermaid
flowchart TB
    Sources[Pinned observations and mathematics] --> Contract[Reviewed observable contract]
    Contract --> Q[Quint protocol and failure transitions]
    Contract --> Math[Mathematical specification]
    Contract --> Oracle[Independent concrete oracle]
    Q --> Explore[Exhaustive finite check]
    Q --> Relation[State and observation relation]
    Math --> Relation
    Rust[Actual Rust source and build inputs] --> Captured[MIR or extracted program]
    Captured --> Refinement[Machine-checked refinement]
    Relation --> Refinement
    Rust --> Observed[Protected observations]
    Oracle --> Compare[Conformance and cost]
    Observed --> Compare
    Explore --> Review[Independent review of composition]
    Refinement --> Review
    Compare --> Review
```

For each claim state the inputs, quantifiers, exclusions and equality notion. Exact discrete equality, bit equality, order of visible events, permitted trace inclusion, equality in law, bounded numerical deviation and calibrated statistical agreement are different promises. Give at least one reachable success, one rejection and one discriminating fault. A proof of an implication with impossible premises is not acceptance.

For an abstraction relation `R(concrete, abstract)` require:

1. **Initialization:** every supported concrete start relates to a permitted abstract start.
2. **Step:** each concrete operation preserves the relation through a permitted transition or a genuinely invisible step. Specify the linearization point for concurrent effects. Relate individual events, not only final return values.
3. **Observation:** returned data, identity, ordering, errors and permitted writes match. A rejected input cannot publish a partial result. Define which internal events need independent observation.
4. **Progress:** supply a decreasing measure or justified fairness and termination argument. Unbounded invisible steps cannot count as an implementation of a terminating call.
5. **Coverage:** one-way simulation permits fewer behaviors. If equivalence is promised, also establish the reverse direction under the same inputs and assumptions, or a separate completeness result. Check small aligned traces both ways to find transcription errors.

A manually transcribed Quint relation in Lean is a new artifact. Audit the mapping of each operation, constraint, invariant, failure and fairness condition. A proof about the copy is not automatically a proof about the original model. Bind the reviewed theorem *statement*, hypotheses, transitive axioms, extracted functions and toolchain to each receipt. Reject placeholders, missing functions, hidden trust exceptions, changed hypotheses or an unaccounted backend. A source-level proof does not include compilation to arbitrary hardware by default.

## Rust verification methods

Static source comparison, not results from running these tools. Links pin the reviewed versions. No compiler or dependency is selected for other repositories here.

| Method | Evidence it can provide | What must remain explicit |
| --- | --- | --- |
| [Anneal](https://github.com/google/anneal/blob/b48680f96e7e18eeb8599077df5e528f2752927a/README.md) | Lean verification against captured Rust MIR; candidate for small scalar operations and transition guards | Alpha, with a [defined trust boundary](https://github.com/google/anneal/blob/b48680f96e7e18eeb8599077df5e528f2752927a/THREAT_MODEL.md). Avoid extrapolating the pointer-free profile to arrays or treating experimental memory support as a general solution. |
| [Charon + Aeneas](https://github.com/AeneasVerif/aeneas/blob/6aaefc2be07fd1dc53a4074c383c29b33ff369fb/README.md) | Translate Rust through LLBC to functional definitions, then prove laws about extracted functions in Lean. First comparison for borrowed data and structural algorithms because Aither already uses it. | Pin extraction inputs and supported subset. Account for translation, missing bodies, modeled library operations and resources. Generated definitions alone prove nothing. |
| [Kani](https://github.com/model-checking/kani/blob/64ba3483a3c3383f5d6d1b2fc3360fc9b2799567/README.md) | Bit-precise Rust harnesses for overflow, panics, assertions and defined safety checks. Good companion to a mathematical proof. | Report constrained domains, loop unwinding, reachability, skipped functions and unsupported operations. A finite result for short inputs does not prove an unbounded algorithm. |
| [Verus](https://github.com/verus-lang/verus/blob/7ee8f9178e7a4163923c72a9478aa5876e48fb8c/README.md) | Solver-checked specifications and invariants in a supported Rust subset. Consider for stateful protocols needing unbounded inductive arguments. | Separate specification language, solver and trusted external code. Not a Lean proof. Require an explicit argument connecting its statements to the project contract. |
| [inlean](https://github.com/shergin/inlean/blob/16a5e39d6cfdd05638afd531de491fa21ee28eb6/README.md) | Write and check Lean definitions inside Rust and translate exported functions to Rust. A possible proof-first generation experiment. | Direction is Lean **to** Rust, not verification of arbitrary existing Rust. Assess translation and build dependency separately. Do not impose a Lean binary on ordinary consumers. |

## First comparison, when commissioned

Keep Lean as the mathematical target for the two initial profiles. Retain Priory’s planned Anneal path until a specific alternative earns adoption. Compare Aeneas on the same obligations rather than requiring both on every change. Use Kani for independent machine-width counterexamples where useful. Do not introduce all five toolchains or a generic adapter API.

| Task | Required evidence | Deliberate failure |
| --- | --- | --- |
| Checked counter merge | For any bounded nonnegative counts, accept exactly representable totals; preserve every prior observation on rejection | Add before checking the remaining capacity |
| Ordered borrowed gather | Every accepted output corresponds to its requested input position; reject a late invalid position before writing; prove loop progress | Swap two positions, then separately write before validation |
| Lease publication guard | For every epoch and principal, allow publication only against the live grant and authorized subject | Check identity without checking the epoch |

Use the same input semantics, compiler target, observables, trust budget and independent mutants. Record differences in supported Rust or required source rewrites. If toolchains force different compiler revisions, disclose the difference and do not call their artifacts identical. Require an independently replayable clean success and first relevant failure. Compare theorem coverage and assumptions **before** cold/warm time, peak memory, incremental invalidation, proof maintenance and any change to runtime cost. An unsupported case remains open. Switching methods requires a separately reviewed decision and reopened dependent receipts, not a fallback on failure.

## Numerical and stochastic claims

A real-valued theorem, a rounding bound and a hardware observation answer different questions. State precision, rounding, range, conditioning, exceptional values, accumulation order and permitted fused operations before choosing a tolerance. Bind performance to the same semantics. An external kernel theorem can be conditional on a documented kernel contract; it cannot establish that the kernel meets it.

For random programs distinguish deterministic replay on a fixed tape from equality of probability laws. Check dependence and joint behavior, not only marginals. Invariance of a target distribution is not convergence. Predeclare diagnostics, sample sizes, seed separation and false-alarm budgets. Calibration failures and inadequate effective samples are not passing results.
