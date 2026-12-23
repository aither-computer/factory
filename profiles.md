# Three projects, one review process

A profile is the set of project decisions needed to use the [protocol](protocol.md). These are **worked design examples**, not policy changes in the projects. Each project reviews and pins its own Factory revision. Factory does not import their code or acquire write access. The [registry walkthrough](registry.md#three-example-lookups) shows how a decision is keyed.

## Priory · Cross-validation without training leakage

[Source packet](https://github.com/aither-computer/priory/blob/614e193803f2d2f4a7345f0a649f2915ff3d675b1a573bf176563d0147815d44/specs/CL-PIPELINE-001/README.md) · [split review](https://github.com/aither-computer/priory/blob/614e193803f2d2f4a7345f0a649f2915ff3d675b1a573bf176563d0147815d44/specs/ClassicalReview.md) · [bounded model](https://github.com/aither-computer/priory/blob/614e193803f2d2f4a7345f0a649f2915ff3d675b1a573bf176563d0147815d44/specs/FoldPlan.tla)

- **Promise:** for a complementary fold, only its ordered training projection contributes to a fit. Score by row identity. Reject invalid plans before dispatch. This does not cover bootstrap resampling.
- **Difference to review:** for five rows, test lists `[3,4]` and `[0,1,2]` cover every position. Training list `[0,1,1,2]` still repeats a row. Checking only test coverage or set complement misses the change in weight. The proposed stricter rule is a Priory decision, not a claim about every scikit-learn splitter.
- **Independent evidence:** observe the gather and fit boundaries, change only a held-out row and compare fitted statistics. Check requested batch and scattered output separately. A correct final score cannot certify isolation. A missing fit trace yields insufficient evidence unless a stronger accepted method covers the same claim.
- **Proof:** for arbitrary valid plans, show exact training multiplicity, held-out independence and preservation of ID order. Relate Rust indexing and pre-write errors to these laws. Numerical least-squares accuracy is a separate claim. Measure validation, gathering, fitting, scoring and scratch at the same precision and workload.
- **Authority:** Priory owns its scientific differences, mandatory Lean obligations, dependency review, target matrix, CodeRabbit approval, Graphify review, CodSpeed acceptance and release gate. A missing hosted analysis is not replaceable by a local timing. Manual reports are not product approval.

## Aither · Wire format round trip

[Onboarding review #703](https://github.com/aither-computer/aither/issues/703) · The pinned source reading below predates that request. Reconcile any intervening changes before accepting a profile.

[Existing wire laws](https://github.com/aither-computer/aither/blob/630a0697f6f1b6f1d33a1c749ab6ff3f3637ad04/proofs/WireLaws.lean) · [extraction and pins](https://github.com/aither-computer/aither/blob/630a0697f6f1b6f1d33a1c749ab6ff3f3637ad04/proofs/check) · [audit](https://github.com/aither-computer/aither/blob/630a0697f6f1b6f1d33a1c749ab6ff3f3637ad04/proofs/Audit.lean) · [Kani lane](https://github.com/aither-computer/aither/blob/630a0697f6f1b6f1d33a1c749ab6ff3f3637ad04/.github/workflows/kani.yml)

- **Promise to inventory:** use the actual statements and premises of `Wire.decode_encode` and `Wire.encode_decode` for accepted representations. Separate totality from successful decoding. Do not assume every byte string decodes.
- **Existing mechanisms:** Aither pins Charon, Aeneas, Lean, Mathlib and Rust together. It extracts the Rust crates and audits named theorems and their axioms. The audit explicitly warns that preserving a theorem name does not preserve its statement. A separate Kani job covers short inputs with explicit exclusions and reachability checks. Its automatic slice bound is 16 elements. That is not the domain of the Lean theorems.
- **Independent challenge to propose:** preserve accepted public bytes and decoded value as separate observations. Challenge a truncated record and an encoder/decoder pair changed in lockstep. An inverse pair can still speak the wrong wire format. Require an independent, versioned byte witness before claiming compatibility. Keep byte count and work fixed when comparing throughput and allocations.
- **Trust boundary:** the wire model excludes exhaustion of memory or stack, file behavior and elapsed time. Do not transfer the theorem to cache storage or unrelated crates. Bind acceptance to the statement and extraction closure, not the CI job name.
- **Authority:** Aither owns any integration, supported format versions, baseline and rollback. No change to its workflow is implied. This is a static reading, not an execution receipt.

## Computers · Cluster inventory without deployment

[Onboarding review #9](https://github.com/aither-computer/computers/issues/9) · [roles](https://github.com/aither-computer/computers/blob/7f063565f3c9bf25c8d4b7b38388ab17655137c2/README.md#roles) · [validation](https://github.com/aither-computer/computers/blob/7f063565f3c9bf25c8d4b7b38388ab17655137c2/lib/cluster.nix#L259-L268) · [normal form](https://github.com/aither-computer/computers/blob/7f063565f3c9bf25c8d4b7b38388ab17655137c2/lib/cluster.nix#L314-L333) · [existing checks](https://github.com/aither-computer/computers/blob/7f063565f3c9bf25c8d4b7b38388ab17655137c2/tests/default.nix#L28-L52)

- **Promise:** on otherwise valid synthetic inventory, exactly one main, at least one worker and at most one storage role are required. Count role membership, not distinct machines. If storage exists, select it as share host; otherwise select the main.
- **Independent challenge:** one node can be both main and worker. A three-node plan can have correct role counts but select the main instead of the storage host. A missing normalized host is insufficient evidence. An unrelated Nix evaluation error is not a successful rejection of two mains.
- **Proof boundary:** show that the role constraints imply exactly one selected share host and that it belongs to the inventory. Relate that statement to the actual Nix normalization separately. Existing evaluation checks do not demonstrate working mounts, successful deployment or safe disk changes.
- **Authority and cost:** Computers owns the flake lock, no-secrets rules, backend-specific checks and deployment approval. Compare evaluation cost on identical synthetic inputs and disclose cache state. Use no real cluster identifiers, network operations, machines or credentials. No live operations were performed for this profile.

## Adopt without a fork

For another project, answer these questions in its own repository. If a rule cannot be expressed without importing the existing projects’ terminology, change the shared design before extracting code.

1. Which immutable Factory revision is being considered? Which project and capability own the decision?
2. What observable promise and failures are in scope? Where is the independent reference? What deliberate differences were approved?
3. Which success, failure and incomplete observations distinguish the contract from a convincing wrong answer?
4. Which theorem, bounded check, measurement and review establish each required fact? What remains trusted?
5. What are the runtime, hardware, cost and quality limits? What evidence becomes stale if any input changes?
6. Who can assign, evaluate, integrate and publish? Which operation stops when an authority goes offline?
7. If [agents participate](orchestration.md), which routes may see each input, what are the cumulative spend limits and who independently qualifies a process change?
