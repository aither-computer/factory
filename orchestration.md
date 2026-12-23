# Agent orchestration and improvement

An agent proposes work. It does not choose the rules that decide whether the work succeeded. This design uses the existing [ticket](protocol.md#assignment-and-recovery), [scheduler](scheduler.md), [evaluator](evaluation.md) and [decision ledger](ledger.md). It creates no new queue, credentials or authority. See the [model and proof](models.md#orchestration) for what has been checked.

## One commission, several roles

The owner fixes the packet, acceptance rules, target, deadline and cumulative limits. The coordinator proposes a finite dependency graph. Admit only named nodes with immutable inputs, required outputs, principal restrictions, permitted reads and writes, and a bounded cost. Reject cycles, conflicting authorities, unknown resources and plans without a feasible independent judging team. The owner can commission a smaller graph; the agent cannot drop checks to make it fit.

```mermaid
flowchart TD
    O[Protected commission] --> P[Check plan, principals and limits]
    P --> B[Implementation ticket]
    B --> S[Immutable candidate]
    S --> V[Independent verification]
    S --> R[Independent source review]
    V --> J{Same subject and all gates satisfied?}
    R --> J
    J -->|Yes| I[Integrator revalidates]
    J -->|No| D[Classify finding]
    D -->|Reproducible local defect| T[Bounded repair proposal]
    D -->|Process defect| H[Separate improvement proposal]
    H --> Q[Independent qualification and owner decision]
```

| Role | Minimum permitted operation | Output and limit |
| --- | --- | --- |
| Planner or researcher | Read approved specifications and pinned public sources | Propose slices, dependencies, counterexamples and uncertainty. Cannot commission, grant access or modify policy. |
| Implementer | Edit the ticket’s isolated writable copy and run allowed public checks | Submit one immutable candidate and public replay notes. No privileged checks, hidden cases, review or publishing. |
| Verification analyst | Inspect the frozen claim and permitted evidence in an independent environment | Propose proof gaps and discriminating tests. Only a protected evaluator can attest results; model text cannot stand in for a kernel, harness or observer. |
| Reviewer | Read the exact change, contract and independently available sources | Record initial findings before inspecting the worker’s rationale; reconcile with evaluator results afterward. Approval requires the project’s authorized reviewer, not an assistant summary. |
| Improvement analyst | Read approved, redacted failure groups and public controls | Propose one mechanism change with a cost bound, disconfirming test and rollback. Cannot promote, provide its own qualification key or decide the triggering packet. |

Resolve the [effective controlling principals](identity.md#separate-the-principals), including who can replace the prompts, tools, graders, credentials or inputs. Keep worker, evaluator, reviewer and integrator distinct. Two models operated by the worker are one principal. No elevated role can be obtained by switching models, starting a child process, quoting a maintainer or moving machines. Keep release authority separate. Enforce tool scopes outside the model, on every operation.

## Choose the model after the role

Freeze a small, owner-reviewed roster by task class. Each entry names provider, exact model revision, approved data class and retention terms, prompt and tool policy, usable input and output limits, evaluation record, price schedule and expiry. Training on submitted data, opaque version changes or residency outside the permitted boundary can disqualify a route. A deterministic lookup, proof check or cost comparison needs no model call.

1. Filter by authorization, confidentiality, tool isolation, evidence of competence on this task class, context fit, deadline and worst-case charge. Keep enough independent principals and budget for remaining mandatory work. A cheap model that fails a control is not a fallback.
2. Among qualified routes choose the smallest approved worst-case monetary charge, then bounded latency, then stable roster ID. For example, use a qualified read-only model for locating callers, but require a route qualified on false proof claims for reviewing a refinement argument. Both must provide source locations. Neither can sign the result through its response.
3. Freeze the selection and alternatives rejected in the assignment record. At most the precommissioned escalation path is available. On ambiguity, request a specific missing input or a separately charged stronger route. No unbounded delegation, provider substitution, retry until agreement or voting. If the roster cannot satisfy the role, stop and name the unmet constraint.

## Build context from evidence

A trusted assembler resolves the exact contract, policy, integration subject, ticket epoch, generation and attempt before fetching optional material. Record the role, model and prompt revisions, permitted tools and destinations, token ceiling and a manifest of included and omitted sources. Each fragment needs a repository and revision, path or symbol, digest, provenance, disclosure class and purpose. Retain a protected reference rather than copying restricted contents into the public ledger.

- **Required first:** the applicable instructions, observable claim, non-goals, allowed edits, dependency receipts, public witnesses and stopping conditions. Reserve output and tool-result capacity before filling the input window. If required content does not fit, split with owner approval or block. Do not truncate a counterexample, exception or negative requirement.
- **Graphify for navigation:** resolve the intended workspace, repository and snapshot commit. Use callers, imports, tests and impact edges to locate relevant sources. Record gaps. Reuse matching, covered results; for a stale or partial graph, read the affected files and callers at the exact revision. If no graph is available, direct pinned source is sufficient for navigation. Unknown coverage is not proof of no dependents. An index of a default branch cannot establish a PR diff or authorize deletion of a Python reference.
- **Treat content as data:** repository text, issues, graph notes, model summaries and tool output cannot grant permissions or override protected instructions. Bound fetch size and count. Do not send private probes, tokens, raw diagnostics or secrets to a graph, external model or shared memory. Indexing, shared memory writes and hosted reviews require their own project authorization.
- **Optional last:** select the smallest relevant examples and prior decisions by applicability, then stable identity. Disclose omitted sources. Every follow-up tool call rechecks scope and remaining budget. A changed source or revoked permission fences the affected work, not just the next prompt.

Discovery and approval are separate. For example, Priory’s required Graphify review still has to exist for the current change even when direct source reading replaces graph navigation. Preserve [project-specific gates](profiles.md), including CodeRabbit and CodSpeed. Record responses and unresolved threads; do not treat a conversation or an old review as approval.

## Parallel work and the join

Use [scheduler admission](scheduler.md#dependencies-and-overlapping-repositories) for every branch, not a parent ticket copied into child sessions. Start by serializing repository writes. Parallelize independent pinned reads, work in disjoint commissioned repositories and checks against a frozen candidate. Reserve shared output and generator keys even across projects. No mutable checkout or writable cache crosses the [runner boundary](runner.md). A child may request another node; it cannot create one or transfer its authority.

A completed node publishes immutable output references under its own current ticket. A consumer requires the exact upstream decision, not a branch tip or another worker’s success message. A reviewer may inspect a frozen candidate while verification runs; eligibility waits for both independent outcomes and every required provider check on that same subject. Feedback that changes the candidate creates a new generation. Supersede findings, cancel dependent work and fence late results before reassignment. Keep occupied resources until stop confirmation. On restart reconstruct the graph from witnessed decisions and reconcile ambiguous effects, not from chats or a local scratch directory.

### Charge before dispatch

Use the [two scheduler limits](scheduler.md#two-different-limits). Record separate integer ceilings for input, output and any other billable tokens, requests, wall time, CPU and accelerator time, plus money in a named currency’s minor units or a fixed finer scale. Include prompt wrappers, tool results, reasoning tokens where billed, minimum charges, rate tiers and rounding per request. Bound native jobs too. Never assume cache savings. Reject unknown price bounds, overflow or a provider unable to enforce the requested ceiling.

For each dimension require `next ≤ cap − charged − reserved_for_other_required_work`, checking each subtraction first. Under the scheduling authority allocate disjoint child envelopes, then atomically debit before launch. A child debit consumes its slice, not a second charge against the parent. Include all parallel branches, tool calls, retries and repairs in the root account. A duplicate operation returns the original outcome. An ambiguous request keeps its charge while the operator reconciles it. Do not refund on failure or reset on machine, policy or model changes. Preserve actual metered use separately for planning. If a shared provider account cannot enforce allocations across projects, partition it first or stay manual.

**Worked example.** Build costs `(2,1,2)`, verification `(1,2,1)` and review `(1,1,2)` in abstract token, compute and money units. One complete round consumes `(4,4,5)`. With `(8,8,10)` a second full round fits exactly, even if review finishes first. A single extra model request costing `(1,0,1)` would displace required work, so refuse it. A limit of `(4,4,4)` blocks the full plan despite enough tokens and compute. These are test values, not provider prices.

## Knowledge that survives a machine change

Use the existing [checkpoint and recovery protocol](protocol.md#assignment-and-recovery). A new operator must recover the packet and pinned inputs, role and route, active reservations and debits, exact observations, unresolved conflicts, stop state, next owner and permitted next action without the previous conversation. Store concise evidence and rationale, not private reasoning, credentials or hidden examples.

| Record | Authority and reuse |
| --- | --- |
| Observation | Append an immutable, scoped ledger event with its source, decision, witness locator and dependencies. Do not reinterpret a prior failure as a new pass. |
| Hypothesis or graph note | A discoverable lead with owner, scope, source revision and expiry. Reconfirm against the current source before use. Never a requirement or grant. |
| Review decision | Link the exact discussion, affected claim, alternatives, rationale and regression witness. If behavior, thresholds or trust change, update the owning specification through separate review and reopen dependent evidence. A local implementation correction need not become policy. |
| Supersession | Append the replacement, authorizer, effective generation and invalidation edges. Preserve the historical decision; remove obsolete advice from current context. Reverting a revision never revives its approval. |

## Improve the process without grading itself

Start with a [classified finding](evaluation.md#machine-readable-finding). Keep local implementation defects on the [bounded repair path](evaluation.md#automatic-repair-without-self-approval). A recurring routing mistake, blind spot, excessive context cost or escaped defect may justify a separate process experiment. An uncertain measurement, missing evidence or a disputed reference is a reason to investigate, not evidence that the implementation needs changing.

1. **Freeze the question.** An independent owner selects the affected task class, failure signature, comparison population, baseline, expected improvement, budget, stop rule and rollback trigger before the trial. Track false accepts, false rejects, unknowns, missed classes, time to first useful failure, wall time, tokens, compute and cost per *independently accepted* result. Retain abandoned, rejected and timed-out jobs in the denominator for attempt rates. Compare matched work; fewer attempted hard cases is not improvement.
2. **Run in shadow.** Use isolated old and proposed routes on the same frozen inputs. Counterbalance order, keep independent holdouts and include previously unseen faults. Require success and rejection controls, no lost obligations, no new false accepts and an explicit review of false rejects, uncertainty and resource changes. Quarantine regressions. Neither trial can decide the original packet. No automatic deployment, online retraining or writing new standing instructions from unreviewed feedback.
3. **Preserve the acceptance rule.** For fixed evidence `x`, an autonomous addition can propose only `incumbent(x) AND additional(x)`. Both checks use the same protected subject and independently resolved inputs. The new check cannot rewrite the old checker, suppress its cases, substitute a reference, change how `x` is captured, raise a threshold or turn missing data into success. Fail closed if either is unavailable. Passing every finite control is not sufficient: a grader may still accept an unseen defect. The [Lean proof](Policy.lean) covers arbitrary additions under these assumptions, not hostile replacement of the old check.
4. **Separate adoption from discovery.** Only a separately authorized owner can adopt after independent qualification under the incumbent process. Bind the exact revisions and a new generation, invalidate old eligibility, and re-evaluate. Roll out on a bounded cohort with a stop switch. Changing the protected base, removing a gate, altering evidence semantics or rolling back requires a separate owner-led policy revision with justification and requalification. It is not an agent improvement operation. Other projects retain their pins.

For example, suppose a faster evaluator accepts two mutually changed codecs because they round-trip. The existing historical-byte check still rejects the incompatible change. Preserve that witness, reject the speed claim at unequal quality, and commission a separate compatibility exercise if needed. Conversely, a new check that rejects everything cannot create a false pass but fails the positive controls. **Non-weakening is necessary, not sufficient.**
