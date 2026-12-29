# Independent evaluation and repair

A runner can attest that bytes survived collection. It cannot attest that the bytes describe correct work. This is the proposed decision procedure between [collection](runner.md#artifact-contract) and [integration](protocol.md#evaluation-and-integration), not a deployed grader. The [bounded exercise and cost proof](models.md#evaluation) illustrate different parts of it.

```mermaid
flowchart TD
    P[Protected contract and manifest] --> O[Validate references and controls]
    R[Frozen observation set] --> E[Reconcile against manifest]
    O --> E
    E --> Q{Complete and trustworthy?}
    Q -->|No| H[Hold for responsible owner]
    Q -->|Yes| C{All correctness obligations met?}
    C -->|No| D[Record first divergence]
    C -->|Yes| M{Matched performance evidence?}
    M -->|Missing or uncertain| H
    M -->|Regression| D
    M -->|Within every limit| I[Submit evidence for independent review]
    D --> G{Reproducible and commissioned?}
    G -->|No| H
    G -->|Yes| A[Request fresh bounded assignment]
```

## Independent inputs

The project owner freezes the [requirements](registry.md#resolve-before-evaluating) before seeing candidate results. A separate evaluator resolves them again, reads the frozen observations without running supplied commands, and obtains reference observations in a separate clean environment. Neither the proposer nor the worker selects the grader revision, private tests, trusted identities, policy, baseline or winning run. Proposals to change any of them need a different reviewed assignment. Keep protected artifacts out of candidate mounts, shared writable caches and repair messages. A hidden input presented to arbitrary candidate code cannot be assumed secret; restrict egress and disclosures, retire exposed cases and reserve independent holdouts.

Choose a reference **per observable**, not per language. Record lineage through algorithms, datasets, generated code, libraries and clocks. Two wrappers around the same failing backend are one source of evidence. Cross-check pinned upstream behavior against a separate derivation, historical fixture or independently implemented small-domain oracle. Inspect counterexamples where they disagree, including whether an approved departure from upstream behavior applies. Without an adjudicated answer, block the affected claim and its dependents; neither a majority vote nor matching the candidate settles it.

Before scoring, show a reachable success, a specified rejection and a fault that fails at the intended boundary. Exercise the checker too: drop one event, make the reference omit a row, weaken a theorem, remove a generator class and skip timed work. A failed control suspends that checker’s scope, including affected earlier passes. An independently trusted observer must see the state, return value, effects or cost being claimed; logs alone are leads.

## What must be checked

| Obligation | Protected replay and first useful failure |
| --- | --- |
| Lean | Reconstruct the expected declaration type and premises from protected inputs. Recheck imports and proof terms with the pinned kernel, compare types, audit transitive axioms against the allowlist and bind any extraction to the exact program. Reject placeholder proofs, changed statements and missing functions. A proof of a different proposition is `proof_unbound`, not a defect in the candidate. |
| Quint | Resolve the complete module graph (including the finite explorer), evaluator version, constants, bounds, assumptions, constraints, symmetry, deadlock and fairness settings. Require the named invariants and temporal properties, closure of the reachable graph rather than sampled traces, independent reachability witnesses and the expected counterexample for each deliberate fault. Retain tool identity, search settings, state counts, completion and first divergent transition. Missing coverage is `model_unchecked`; a genuine invariant violation is `law_mismatch`. A killed checker proves neither. |
| Properties | Generate valid inputs by construction and specified invalid inputs separately. Freeze generator version, seed stream, per-class minima, discard, shrink and time limits. Replay saved witnesses first. Count accepted cases by class, not draws. A missing class or excessive discards is `coverage_gap`. Preserve the original failure and shrink only within its preconditions and same failure signature. Save concrete inputs, order, tape and minimal observed divergence independent of the generator. No seed rerolls. |
| Differential | Feed identical canonical inputs through independently checked adapters; compare errors, ordering, state changes and side effects before aggregate scores. Compare exact fields exactly. Predeclare numerical range, rounding, exceptional values and local error bounds. Separate generator randomness from the model tape. For laws, freeze joint diagnostics, sample sizes, precision, power and error allocation; insufficient effective samples cannot pass. Replay both sides separately before attributing `divergence`. |

Keep each result at its [actual strength](verification.md). A bounded exploration does not prove unbounded Rust behavior. A theorem over a transcription requires a separately reviewed relation to its source. A test cannot fill a missing proof slot. A method without coverage is `unsupported`; an unavailable tool is `infrastructure`. Neither justifies changing the claim.

### Two contrasting exercises

- **Priory:** For the [pipeline decks](registry.md#three-example-lookups), compute the training-only scaler state independently. Alter only a held-out value. Check fitted state before score: a zero-loss fit can still have read held-out rows. A larger batch of low-loss examples cannot compensate for that failure. Keep the two decks distinct.
- **Aither:** For the [wire exercise](registry.md#three-example-lookups), fix historical bytes outside both current codec implementations. Check acceptance and decoded meaning as well as the theorem about encoding and decoding. Mutually changed encoder and decoder can round-trip while breaking old data. Do not infer a historical compatibility requirement from the theorem alone.

## Cost after correctness

Freeze each workload, representative and boundary sizes, baseline identity, unit, direction, tolerance, repetition and stopping rules. Include raw samples and environment identity: compiler, flags, hardware class, backend, precision, total work, thread count, synchronization, cold or warm setup and quality target. Match algorithmic work where promised and independently count completed operations. Validate outputs outside timing. Compare lower-is-better costs in integer units per fixed workload, separating simulated CPU work from native latency, peak memory, allocations, transfers and artifact size. Higher-is-better metrics need their own reviewed rule. Require every applicable budget independently; no weighted average.

For one positive fixed baseline `b`, allowed percentage `a ≥ 0`, and a nonnegative candidate interval `[l,h]`, set `limit = (100 + a) × b`. Use exact arithmetic, or reject overflow before computing:

| Predicate in order | Decision |
| --- | --- |
| Missing, incompatible or untrusted comparison; `b = 0` or `h < l` | `unmatched_cost` — establish a reviewed baseline or an explicit absolute cap for zero |
| `100 × h ≤ limit` | Within budget, including equality |
| `100 × l > limit` | `regression` |
| Otherwise | `uncertain` — no pass and no automatic repair |

A deterministic count uses `l = h`. For noisy timings, alternate paired runs, retain all samples and use a predeclared interval for the **paired cost ratio** that includes baseline uncertainty, rounded outward and compared to a fixed scale (for example `b = 10,000`). Do not treat a noisy baseline estimate as exact. Predeclare family-wide error control, minimum precision and a finite sampling plan. Do not keep measuring until green. The [Lean result](Cost.lean) concerns classification given bounds, not sample representativeness, measured quality or statistical coverage. The 5% exercise is not a project default.

Project-owned checks still apply: Priory requires the actual authorized CodSpeed comparison and any required native checks, not a substitute local timing. A correct but slower fix stays open for investigation; a new budget requires a separate decision and reevaluation, never a retroactive pass. Publish only approved, reproducible and appropriately scoped results.

## Decision record and invalidation

Use the [ledger event](ledger.md) and [existing evidence identities](evidence.md#what-to-bind), not a second source of truth. Bind a generation to the full integrated subject, policy and resolved manifest, including checker, observation, reference, tool, environment and cost identities. A generation is a monotonically allocated revision inside the project incarnation, not a branch name or Git hash. The attempt identifies one evaluation of it. Record ordered inputs and direct derivation edges, outcomes for each slot, blocked downstream slots, first divergence, measured evaluation cost and protected witness references. Preserve raw observations separately from interpretations.

Reconcile the exact sequence of required slots before scoring. Follow the [failure order](evidence.md#reconcile-a-closed-set); record concurrent findings separately. A known unavailable job requires an authenticated disposition, not a silently missing slot. Do not manufacture a missing performance finding when correctness prevented measurement. A blocked downstream slot cannot satisfy a later evaluation. For equal-stage findings use manifest order then event position, never response order. Grade `ok` only with a current complete pass at every gate; this is not review, merge or release authority.

On change, suspend the decision and outstanding repair offers before traversing [invalidation edges](evidence.md#invalidation-is-part-of-correctness). For example, replacing the shrinker reopens minimization and any conclusions that depended on it, not an independently saved raw failure. A disputed reference reopens fixture derivations and conformance, and any cost verdict conditional on them. If dependencies are unknown, invalidate the entire affected scope. Reuse requires fresh attestation in a new attempt, not splicing. Resolve duplicate messages against the original operation body, recheck at consumption and preserve superseded events for replay.

## Machine-readable finding

The [closed JSON Schema](diagnostic.schema.json) describes a **restricted locator**, not a worker payload. Example synthetic decision:

```json
{"version":1,"project":"exercise","incarnation":"lab-1","decision":48,"generation":3,"attempt":2,"code":"divergence","slot":"gather.order","position":1,"witness":"case-17"}
```

Accept at most 4 KiB of UTF-8 per finding. Reject duplicate keys before object construction, nested values, noncanonical integer tokens and unknown fields or versions. `decision` is the ledger event sequence within `(project, incarnation)`. Resolve `slot` in that decision’s manifest; reserve `bundle` for structural failures without a slot. `position` is the zero-based divergent event or unexpected received record, or null when inapplicable. `witness` is an opaque protected lookup key, not a URL, file path or bearer capability. Resolve and compare every field against the authenticated record under access control. A valid shape alone authorizes nothing.

| Code | Next owner or action |
| --- | --- |
| `incomplete`, `coverage_gap` | Evidence owner reconciles receipts or restores the missing classes. |
| `infrastructure` | Operator reconciles lost execution; retry only under the existing limits. |
| `invalid_reference`, `invalid_grader` | Independent reviewer suspends affected results and requalifies the source or checker. |
| `unsupported`, `proof_unbound`, `model_unchecked`, `law_mismatch` | Contract or verification owner resolves coverage, correspondence or the counterexample before assigning blame. |
| `unmatched_cost`, `uncertain` | Measurement owner restores comparability or applies the remaining sampling plan. |
| `property_failure`, `divergence`, `regression` | Consider a scoped repair only after independent reproduction and attribution. |

## Automatic repair without self-approval

A defect in the process belongs in a [separate improvement experiment](orchestration.md#improve-the-process-without-grading-itself), not a candidate repair. Keep the original finding and acceptance criteria intact.

1. **Propose.** From the authoritative primary decision only, confirm an implementation-local failure with a trustworthy reproducer. For cost, reproduce under the frozen comparison plan. If evidence conflicts, a root cause is unknown or the remedy needs policy changes, return to the owner. A proposal is not a ticket.
2. **Bound.** The original commission must permit repair for this class, allowed paths, target configuration and deadline. Bind the root assignment, exact input revision, diagnostic, required regression case, unchanged obligations, cumulative attempts and remaining compute. Detect repeated failure signatures over the lineage using slot, failure class and normalized divergence, not the changing head or attempt. Escalate repeated failures, no progress or exhausted limits. Reject any mutation to protected tests, dependencies outside scope, proof obligations, budget or baseline.
3. **Claim once.** In the [scheduler](scheduler.md) admission transaction recheck current incarnation, generation, attempt, primary decision, lineage, reservations, prior shutdown and authority. Uniquely bind a single repair to that decision; consume allowance and issue a new epoch together. On ambiguous completion look up the same operation, never allocate a new attempt to discover the outcome. Fencing and cross-ledger reservations still apply.
4. **Disclose minimally.** Hand the worker a reviewed public reproducer or a safe witness abstraction, expected observable, first divergence, allowed edits and replay obligations. No secret keys, hidden inputs, arbitrary log text or evaluator-selected commands. If safe disclosure is impossible, route to a trusted owner. Rate-limit feedback across attempts to avoid exposing the protected deck.
5. **Re-evaluate.** A repair produces a new subject, never a patched receipt. Replay the original failure and independent regression cases before new cases; reconcile the entire new manifest, including performance and required external checks. The worker cannot approve the fix. Record durable changes to expected behavior in the owning project’s reviewed specification.
