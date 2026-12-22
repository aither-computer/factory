# Two projects, one review process

A profile is the set of project decisions needed to use the [protocol](protocol.md). These are **worked design examples**, not policy changes in either repository. Each project pins its own dependency on Factory. Factory does not import their code or acquire write access.

## Priory · Cross-validation without training leakage

[Source packet](https://github.com/aither-computer/priory/blob/614e193803f2d2f4a7345f0a649f2915ff3d675b1a573bf176563d0147815d44/specs/CL-PIPELINE-001/README.md) · [split review](https://github.com/aither-computer/priory/blob/614e193803f2d2f4a7345f0a649f2915ff3d675b1a573bf176563d0147815d44/specs/ClassicalReview.md) · [bounded model](https://github.com/aither-computer/priory/blob/614e193803f2d2f4a7345f0a649f2915ff3d675b1a573bf176563d0147815d44/specs/FoldPlan.tla)

- **Promise:** for a complementary fold, only its ordered training projection contributes to a fit. Score by row identity. Reject invalid plans before dispatch. This does not cover bootstrap resampling.
- **Difference to review:** for five rows, test lists `[3,4]` and `[0,1,2]` cover every position. Training list `[0,1,1,2]` still repeats a row. Checking only test coverage or set complement misses the change in weight. The proposed stricter rule is a Priory decision, not a claim about every scikit-learn splitter.
- **Independent evidence:** observe the gather and fit boundaries, change only a held-out row and compare fitted statistics. Check requested batch and scattered output separately. A correct final score cannot certify isolation. A missing fit trace yields insufficient evidence unless a stronger accepted method covers the same claim.
- **Proof:** for arbitrary valid plans, show exact training multiplicity, held-out independence and preservation of ID order. Relate Rust indexing and pre-write errors to these laws. Numerical least-squares accuracy is a separate claim. Measure validation, gathering, fitting, scoring and scratch at the same precision and workload.
- **Authority:** Priory owns its scientific differences, mandatory Lean obligations, dependency review, target matrix, CodeRabbit approval, Graphify review, CodSpeed acceptance and release gate. A missing hosted analysis is not replaceable by a local timing. Manual reports are not product approval.

## Aither · Wire format round trip

[Existing wire laws](https://github.com/aither-computer/aither/blob/630a0697f6f1b6f1d33a1c749ab6ff3f3637ad04/proofs/WireLaws.lean) · [extraction and pins](https://github.com/aither-computer/aither/blob/630a0697f6f1b6f1d33a1c749ab6ff3f3637ad04/proofs/check) · [audit](https://github.com/aither-computer/aither/blob/630a0697f6f1b6f1d33a1c749ab6ff3f3637ad04/proofs/Audit.lean) · [Kani lane](https://github.com/aither-computer/aither/blob/630a0697f6f1b6f1d33a1c749ab6ff3f3637ad04/.github/workflows/kani.yml)

- **Promise to inventory:** use the actual statements and premises of `Wire.decode_encode` and `Wire.encode_decode` for accepted representations. Separate totality from successful decoding. Do not assume every byte string decodes.
- **Existing mechanisms:** Aither pins Charon, Aeneas, Lean, Mathlib and Rust together. It extracts the Rust crates and audits named theorems and their axioms. The audit explicitly warns that preserving a theorem name does not preserve its statement. A separate Kani job covers short inputs with explicit exclusions and reachability checks. Its automatic slice bound is 16 elements. That is not the domain of the Lean theorems.
- **Independent challenge to propose:** preserve accepted public bytes and decoded value as separate observations. Challenge a truncated record and an encoder/decoder pair changed in lockstep. An inverse pair can still speak the wrong wire format. Require an independent, versioned byte witness before claiming compatibility. Keep byte count and work fixed when comparing throughput and allocations.
- **Trust boundary:** the wire model excludes exhaustion of memory or stack, file behavior and elapsed time. Do not transfer the theorem to cache storage or unrelated crates. Bind acceptance to the statement and extraction closure, not the CI job name.
- **Authority:** Aither owns any integration, supported format versions, baseline and rollback. No change to its workflow is implied. This is a static reading, not an execution receipt.

## Adopt without a fork

For a third project, answer these questions in its own repository. If a rule cannot be expressed without importing Priory’s ML concepts or Aither’s crate layout, change the shared design before extracting code.

1. Which immutable Factory revision is being considered? Which project and capability own the decision?
2. What observable promise and failures are in scope? Where is the independent reference? What deliberate differences were approved?
3. Which success, failure and incomplete observations distinguish the contract from a convincing wrong answer?
4. Which theorem, bounded check, measurement and review establish each required fact? What remains trusted?
5. What are the runtime, hardware, cost and quality limits? What evidence becomes stale if any input changes?
6. Who can assign, evaluate, integrate and publish? Which operation stops when an authority goes offline?
