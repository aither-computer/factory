# Can the factory run a real assignment?

**Decision: no unattended controller.** Continue manual qualification. The next decision for Priory is whether to accept or return its four F1 paper packets. It is not whether to grant a bot permission to merge. The [rehearsal](models.md#repair-rehearsal) tests a design, not a real assignment, independent human approval or an F5 admission.

## What an operator can reproduce

Audit snapshot: 2026-12-22. The starting local Factory revision was `90ac21dccf77419148fb7c625740a469f40dc64e`. At inspection, GitHub [Factory main](https://github.com/aither-computer/factory/tree/ff550df11f2363f7d87bd6451c66d690abf3c6d9) was five commits behind that baseline. A fresh machine using that remote alone will lack the scheduler, handoff, runner, evaluation and orchestration additions. This audit also needs its own reviewed immutable pin. Publish through the authorized design path, then verify a fresh checkout before depending on those files. Publication is not consumer adoption.

[Factory #1](https://github.com/aither-computer/factory/issues/1) asks for a design that distinguishes independent evaluation, performance, review and release. Use that question, not its issue state, as the starting point. A discovered issue grants nothing. The following is a **synthetic commission** with a deliberately failing first submission. No issue was claimed, PR opened, approval supplied or merge sent.

| Handoff | Evidence to inspect | Decision in the exercise |
| --- | --- | --- |
| Commission → worker | Protected owner approves one packet, one implementation, at most one paid repair. Separate manual-only variant. | Only then may `A` claim and submit an immutable candidate. |
| Candidate → runner | `B`, not `A`, starts the evaluation. Launch, successful exit, seal, empty tree, freeze, classify and retire. | Partial output is quarantined. It never enters grading and cannot trigger a repair. |
| Runner → evaluator | Reconcile law, oracle, observation and comparison receipts. Additional checks use a positive baseline of 100 units, maximum 5% increase and fixed equal work and quality. | The independent integer cutoff is `100 + floor(100 × 5 / 100) = 105`. The first case costs 106. Correctness passes; performance fails. A code review cannot override it. |
| Finding → repair | A reproduced `regression` may yield an offer. The authority checks policy, prior retirement, current base and remaining allowance before charging. | Manual-only policy stops at the offer. The commissioned path charges once, preserves the first report and starts a new submission. No refunded budget. |
| Repair → independent recheck | Keep policy, baseline and required evidence fixed. Replay using fresh runner, grader and delivery state. The old report and review remain deliverable. | At 105 the inclusive bound passes. A second 106 stays blocked with no third turn. A report or signature from turn one cannot count for turn two. |
| Review → integration | Require the current review, current positive provider evidence and unchanged base at the same decision. | The model can integrate the repaired candidate. Missing analysis or base movement blocks that transition. No release action exists here. |

These are cost **fixtures**, not timings, CodSpeed receipts or a performance claim. The reviewer and provider stand for independent trusted inputs. Verifying who produced them remains a deployment obligation.

## Where the models meet and where they stop

The gap exposed by the audit is the lifetime of the repair. [Evaluation](Evaluation.tla) ends at a charged claim. [Delivery](Delivery.tla) accepts one immutable submission. [Integration](Integration.tla) can reopen a passed evaluation after a dependency change; it cannot replace a rejected submission. Restarting those models from scratch would recreate the same local ticket, discard spend and make the old review ambiguous.

[Rehearsal.tla](Rehearsal.tla) uses their actual component actions, including [Runner](Runner.tla) and [Evidence](Evidence.tla). It keeps an outer turn, a non-resetting debit and both message histories. The worker and local ticket deliberately repeat. The exercise checks step correspondence **within** each instance and separate invariants across the restart. In production a turn is not a sufficient identity: bind project, ledger incarnation, root commission, monotone epoch, immutable integrated subject, generation, evaluation attempt, policy and producer. Never reset an authoritative epoch to one.

| Boundary | What the design checks | What remains trusted or missing before automation |
| --- | --- | --- |
| [Registry](registry.md) → [identity](identity.md) → [ledger](ledger.md) | Exact input selection rules; separate models for controller aliases, revocation, conflicting writes and recovery. | No authenticated binding from an issue to one authorized append has been demonstrated. Exercise actual distinct principals, expiry and revocation at commit; test lost acknowledgements, mirror lag and restoration without stale writes. |
| [Orchestration](orchestration.md) → [scheduler](scheduler.md) → [handoff](models.md#interrupted-handoff) | Role separation, cumulative charges, resource exclusion and delayed launches have individual checks. | A scheduling reservation, project ticket and runner admission are not one transaction. Demonstrate crash recovery between them and after charging but before starting a repair. Enforce provider spend and isolation outside the model. |
| [Supervisor](runner.md) → [evaluation](evaluation.md) | The drill rejects non-observations and requires retirement before consuming evidence. | The drill assumes truthful containment, immutable bytes and independent comparison. A same-host synthetic cgroup exercise does not qualify a hostile runner. Demonstrate external isolation, stopped descendants, constrained collection and a protected grader on real fixtures. |
| Evaluation → [repair](evaluation.md#automatic-repair-without-self-approval) | The drill distinguishes an offer from a paid claim and retains failure history under a fresh submission. | A trusted party still has to reproduce the defect, establish attribution, limit disclosures and reconcile the debit on a second machine. A passing diagnostic schema cannot do that. |
| [Review](protocol.md#evaluation-and-integration) → [GitHub](protocol.md#github-after-a-lost-response) | Stale decisions, cost failure, missing analysis and a moving base can be distinguished. | Require exact issuer and subject, resolved threads, conditional integration and a witnessed intent. A head-only check cannot freeze the base, policy and tree. Reconcile a lost response read-only; never infer authority to resend or publish. |

A concrete transaction must preserve **all** relevant conditions together. Separate model results cannot establish that. In particular, the drill does not compose the ledger, real identities, scheduler, provider or isolation mechanisms into one verified implementation. It also makes no claim of eventual progress.

## Reality check against GitHub

The read-only [Priory PR #1](https://github.com/aither-computer/priory/pull/1) observation at head `d10ab17e06cb7f40df6f5db4d3d5e38af509ac63bbfb79d9851a208983f22450` was **blocked** with changes requested. Graphify reported success; CodeRabbit was neutral, not an approval. CodSpeed CPU simulation and the [Priory CI gate](https://github.com/aither-computer/priory/actions/runs/51157768639/job/157998192929) failed. [CodSpeed confirmed work on SHA-256 repository support](https://github.com/aither-computer/priory/issues/15#issuecomment-7967418914) without a date. This is not a measured slowdown. Do not assign a candidate performance repair, accept a local timing in place of hosted analysis or bypass review. Recheck the exact current revision before any action.

The separate [historical GitHub exercise](https://github.com/aither-computer/factory/issues/5) illustrates the other side of the boundary: a closed PR can have a preview commit, and a merged PR can lack a protected Factory intent. Neither observation is a release grant. The [Aither](https://github.com/aither-computer/aither/issues/703) and [Computers](https://github.com/aither-computer/computers/issues/9) onboarding issues are not evidence that either consumer has adopted this process.

## Decision to revisit

| Gate | Evidence and owner decision still needed |
| --- | --- |
| F0–F1 · manual | Priory’s [charter and manual record](https://github.com/aither-computer/priory/blob/d10ab17e06cb7f40df6f5db4d3d5e38af509ac63bbfb79d9851a208983f22450/specs/README.md#manual-qualification) exist. The [last qualification decision](https://github.com/aither-computer/priory/issues/14#issuecomment-7965141834) leaves F1 pending. The maintainer should accept or return each packet, retaining the Q1 and Q4 addenda and any unresolved differences. |
| F2 and F3 · internal tools | Only **after accepted F1**, independently commission [FAC-05](https://github.com/aither-computer/priory/issues/7) for offline evidence replay and [FAC-06](https://github.com/aither-computer/priory/issues/8) for reference regeneration. Each needs named inputs, paths, dependency permissions, budget, isolation, reviewer and stop rule. Neither requires completed product S0. |
| F4 · protected delivery | After both, commission the smallest controlled delivery rehearsal. Require a real independent issuer, failed review and repair, second-machine recovery, immutable inputs and observed provider enforcement. Use a disposable target, no production privileges. A design replay cannot discharge these checks. |
| F5 · admission | Run the blind challenge, account for false accepts, rejects, omissions and costs, and obtain an explicit owner decision. Before authorizing unattended control, resolve each remaining trust boundary above for that deployment and commission that authority explicitly. Priory product work separately needs S0, F5 and a named assignment. |

**Next bounded decision:** review [Priory #14](https://github.com/aither-computer/priory/issues/14). If accepted, start with the offline evaluator, not a service with write credentials. Do not confuse the outstanding PR integration checks with the independent F1 decision.
