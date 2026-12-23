# Evidence, not a green badge

A verdict answers one claim about one immutable subject under a stated policy. A project may collect this in Markdown today. These are logical fields, not a wire format or a mandate to introduce a database.

## What to bind

| Record | Minimum facts |
| --- | --- |
| Subject | Repository identity, capability and revision, assignment epoch, full base, head and tested integration tree, features, target, runtime and artifact digest if applicable |
| Policy | Approved Factory and project revisions, exact claim and exclusions, required cases and issuers, independent grader identity, comparison and performance budgets, owners |
| Inputs | Source closure, references and rights, environment locks, proof assumptions, fixtures, seeds, tools, configuration and transformation steps |
| Observation | Case and attempt ID, producer and invocation, subject, input digests, raw ordered results or retrievable public digest, failure location, time and allocation costs, first discrepancy |
| Decision | Case-level disposition and reason, dependent claims, reviewer, outstanding risks, expiry or invalidation reason, next permissible action |

Keep repository, object type, hash algorithm and **entire** object ID together. Git objects and digests of raw files are different identities. Reject shortened IDs, missing algorithms and cross-repository substitutions. Priory uses 64-hex Git IDs; Aither and this repo use 40-hex Git IDs. Never convert an ID to accommodate an external provider. An unsupported provider is a blocked gate.

## A decision procedure a human can replay

1. Freeze the required case set and accepted observation method before exposing the candidate. Reject unknown revisions, empty required sets, malformed observations, duplicate IDs, missing cases, untrusted producers and stale or mismatched subjects. Preserve explicit failure diagnoses; do not manufacture missing values.
2. Check the independent oracle and its known-good and known-bad controls. A disagreement among reference, mathematics and specification is an **invalid reference** pending independent adjudication, not a majority vote against the candidate. Record a deliberate difference with one witness and the approving owner.
3. Compare each complete observation under its declared semantics. Check ordered events, ownership and failure boundaries before aggregate results. A correct rejection can be a pass. An omitted suffix is **insufficient evidence**; an observed extra update is a **behavior mismatch**. A lost runner is an **infrastructure failure**. A property outside the method's coverage is **unsupported**. Only **pass** satisfies a required check.
4. Evaluate cost at matched work, quality, precision, configuration and environment. Include memory traffic, scratch and allocations, not just wall time. Missing baselines cannot establish an improvement. Require a separately reviewed initial baseline before judging regressions. If a required comparison is unavailable, do not silently waive it.
5. Retain every failed attempt, its first failing observation and the minimized reproducer. A new run cannot erase history. Only the policy-approved current complete attempt can support integration. Record each required review independently. Revalidate the subject at the integration boundary.

## Reconcile a closed set

Start with a [resolved manifest](registry.md#resolve-before-evaluating), not a list inferred from the received data. The evaluator owns the expected slot set. Every slot has a unique identity within the resolved contract and configuration. Each record must belong to the current attempt or be explicitly re-attested for it. Never concatenate fragments from two attempts to complete a result.

```mermaid
flowchart TD
    S[Freeze manifest and subject] --> B{Current attempt and trusted origin?}
    B -->|No| I[Insufficient evidence]
    B -->|Yes| U{Exactly one per required slot and no extras?}
    U -->|No| I
    U -->|Yes| C{Inputs and oracle valid?}
    C -->|Stale| I
    C -->|Disputed oracle| R[Invalid reference]
    C -->|Yes| A{All observations available?}
    A -->|Job lost| F[Infrastructure failure]
    A -->|Method lacks coverage| N[Unsupported]
    A -->|Yes| D{Meets every obligation?}
    D -->|No| M[Behavior mismatch]
    D -->|Yes| P[Pass for this subject only]
```

Preserve the incoming sequence until duplicate detection is complete. With a fixed index of required IDs, a visited bit per slot suffices to detect repeats and omissions in linear work in the number of records plus required slots, assuming constant-time indexed lookup. Bound bytes and count before parsing. Order of independent records is immaterial; order *inside* an observed event trace is not. Never sort a trace or discard a repeated event to make it fit.

For multiple failures, record the first failing stage above, then the first affected slot in manifest order, then the earliest divergent event. Keep additional findings and evidence of unexpected IDs separately. An unexpected ID has no manifest position; report its first received position. An unavailable observation is not evidence of a wrong implementation. A pass here is an input to [protected integration](protocol.md#evaluation-and-integration), not a merge grant.

### Reuse drill

Take four obligations: `law` (an independent mathematical result), `oracle` (reference value for an input), `observed` (execution for the same input), and `compare` (their comparison). In this example only `observed` depends directly on the compiler. Both `oracle` and `observed` depend on the fixture. `compare` depends on those two outputs. These independence assumptions must be checked per project.

| Change after a pass | Raw inputs potentially reusable | Must be regenerated |
| --- | --- | --- |
| Compiler | `law`, `oracle` | `observed`, `compare` |
| Fixture | `law` | `oracle`, `observed`, `compare` |
| Contract or unknown dependency coverage | None | All four |

Immediately suspend the old decision. Invalidate the transitive dependents, not just the directly changed nodes. A review of unchanged inputs can keep the original artifact identity, never its old approval. Re-evaluate all four slots in a new attempt. A previous complete bundle is stale even if the result values have not changed. In a larger graph, walk reverse edges from each changed input, visiting each affected vertex and edge once. Measure closure size, retained bytes, recomputation cost and peak scratch separately from scientific evaluation.

[Evidence.tla](Evidence.tla) models this drill and an independent verdict table. Its `pass` corresponds to the non-performance evidence portion of `Delivery.tla`, not the cost gate, reviewer decision or release grant. The [integration model](models.md#integration) tests this handoff with delayed results. A real grader and delivery mechanism must still demonstrate that they implement these decisions.

For a worked decision after reconciliation, see [independent evaluation](evaluation.md). Its additional controls test scientific coverage, matched cost and the difference between diagnosing a defect and authorizing a new assignment.

## Who observed what?

A worker’s log is a lead. A protected observer measuring state or a returned value establishes a concrete observation. A checked theorem about the modeled program can establish a general property under its premises. None implies the others. For example, if two optimizer updates produce one emitted event, a correct event log parser will not expose the extra update. Require independent state boundaries or a proved correspondence between each applied update and one observed event. If not observable, narrow the claim.

## Invalidation is part of correctness

```mermaid
flowchart LR
    Spec[Contract and comparison] --> Expected[Expected observations]
    Spec --> Theorem[Theorem statements]
    Ref[Reference and fixtures] --> Expected
    Tool[Compiler, target and extractor] --> IR[Captured program]
    Source[Source closure] --> IR
    IR --> Proof[Refinement evidence]
    Theorem --> Proof
    IR --> Run[Candidate observations]
    Run --> Verdict[Conformance]
    Expected --> Verdict
    Policy[Protected policy and grader] --> Verdict
    Run --> Cost[Matched cost]
    Proof --> Accept[Integration decision]
    Verdict --> Accept
    Cost --> Accept
    Review[Review for exact subject] --> Accept
```

Edges mean “changing this input may invalidate the result.” Record each node’s direct inputs and derivation. Mark the changed nodes and all reachable dependents stale before evaluating a new subject. Unknown dependency coverage invalidates the entire affected scope. Group cycles and re-establish them together. Graph discovery can suggest edges, never prove absence. A cached theorem about unchanged inputs may be reused only after rechecking its complete dependencies, trust policy and semantics. Attach a new review of relevance to the current subject, not an old PR approval.

| Change | Reopen | Potentially retain after identity check |
| --- | --- | --- |
| Reference dataset | Oracle outputs, comparisons and matched benchmark cases | Pure theorem independent of data |
| Lean theorem statement or axiom policy | Proof audit and every claim relying on it | Unrelated raw benchmark observations |
| Compiler or feature flag | Extraction, refinement, builds and affected runtime observations | Hand-derived inputs independent of target |
| Threshold changed by a reviewer | Independent policy review, controls and affected verdicts | Immutable raw results if the measurement protocol is unchanged |
| Head or base moved | Integration identity, review and affected evidence closure | Historical artifacts, never the old merge permission |

Keep a sealed reference to protected material, not its contents, in public evidence. Retain reproducible public inputs and decisions for the support lifetime. A lost dependency with no replay path makes the relevant verdict unavailable.
