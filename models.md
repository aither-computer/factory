# Check the delivery and evidence protocols

[Delivery](#bounds) exercises ownership, integration and release. [Evidence](#evidence-reconciliation) exercises the smaller decision inside a protected evaluation. [Integration](#integration) checks their handoff. [Recovery](#recovery) tests what happens when the same source identity comes back.

[Delivery.qnt](Delivery.qnt) · [historical run record](https://github.com/aither-computer/factory/issues/1)

The question is whether any allowed interleaving in this small model admits an invalid decision. In particular a worker can reconnect under its **own** identity after expiry. Checking only its name is not enough.

## Bounds

- One exclusive packet, two worker identities. Each may claim or evaluate. An expired ticket stays in the set of possible submissions. Two epochs allow one handoff or renewal with the same identity. Time is modeled by a single expiry action, not a clock.
- One accepted submission. `Current` represents its ticket and revision. At most one revision change: head, base, contract or grader. A change during evaluation leaves an old result in flight. It cannot finish against the new subject. Interrupting it permits a clean restart. A change after approval must erase that approval.
- One evaluation slot, with any number of interruptions. Three final outcomes abstract a complete pass, correct work with failed performance and incomplete evidence. The reviewer can approve correct work despite a cost failure; the integration gate must still refuse it. Incomplete work cannot obtain approval. A failed submission needs a separate decision outside this model.
- Independent roles are abstract guards. A review represents the required review bundle. Only `Authorize` models a distinct release decision. Actual identities, time, artifact formats, provider authenticity and protection settings are not modeled.

## Automated checks

[Verify Factory](.github/workflows/verify.yml) defines two read-only jobs for pull requests and pushes to `main`. Run the same checks from the checkout root on Linux x86-64 with Python 3.10+, GNU coreutils and the pinned tools:

```sh
nix shell github:NixOS/nixpkgs/c4761e97a7a1219b83355ea42658cecc5f6d9b40#quint --command python3 -B ci/quint.py
# Set LEAN to the verified 4.36.0 binary as described in Replay evaluation.
LEAN=/absolute/path/to/bin/lean python3 ci/lean.py
```

With Quint already on `PATH`, `python3 -B ci/quint.py Delivery Integration` selects just those models and the shared cycle test. The full run requires a [fault inventory](ci/faults.py) entry for every model. Each `exhaustiveTest` checks the witnesses below on the same reachable set as the baseline. Integration also rules out the stale merge. A timeout, missing test, stale mutation or unexpected diagnostic fails the job.

Each fault changes one decision in scratch. For a state or edge fault, the [runner](ci/quint.py) requires a counterexample rejected by **both** the aggregate check and the indicated detector on the same state or transition. It labels the corresponding assertion in the disposable test. The scheduler stutter control must instead fail the progress check after graph closure. A red test by itself is never evidence that the intended fault was detected.

The [Lean check](ci/lean.py) checks the types and axiom reports of all five named theorems. It also verifies that two deliberately broken definitions admit the wrong decisions and that the corresponding proofs fail. Review the definitions and the assumptions separately: these are regression checks in the proposed checkout, not an independent grader or authorization to merge.

## Replay

Use [Quint](https://quint-lang.org/) **0.35.0** with its **0.8.0 Rust evaluator** and GNU coreutils on Linux. With Nix, `nix shell github:NixOS/nixpkgs/c4761e97a7a1219b83355ea42658cecc5f6d9b40#quint` provides this pair. No external solver or consumer checkout is required. From the checkout root, define this shell function once. The first argument selects the model; optional filenames open **only the disposable copies** for editing before the test. Keep the module names and their relative imports intact.

```sh
quint --version
replay() (
  set -eu
  model=$1
  shift
  limit=60s
  if [ "$model" = Recovery ]; then limit=180s; fi
  work=$(mktemp -d)
  trap 'rm -rf -- "$work"' EXIT
  cp ./*.qnt "$work/"
  cd "$work"
  if [ "$#" -gt 0 ]; then "${EDITOR:-vi}" "$@"; fi
  timeout -k 1s "$limit" quint test "$model.qnt" --backend=rust --max-samples=1 --verbosity=3 --match='^exhaustiveTest$'
)
replay Delivery
```

Require a passing `exhaustiveTest`, not just a zero exit. Quint also runs imported tests with the same local name. For a composition probe inspect the unqualified result, not just a component such as `D::exhaustiveTest`. Run `quint test Finite.qnt --backend=rust --max-samples=1` separately to exercise the progress checker against a cycle and a stalled state. For comparison or rollback, use the entire [pre-Quint revision](https://github.com/aither-computer/factory/tree/1aaca3b2e3c233f5226aa719fbf68971cec26605) in a separate checkout with **its** procedures. Do not combine modules, configurations or receipts across revisions.

`exhaustiveTest` is one deterministic test, not one random execution. [Finite.qnt](Finite.qnt) starts with every member of `initial`, checks `safe(s)` and requires a nonempty `Next(s)` for every reachable state. Where defined, `edge(s, t)` must hold for **every** successor, even a previously visited one. Breadth-first search must reach a fixed point and match both totals below. Depth counts the initial layer as one. These are comparison baselines from the earlier TLC runs, not receipts for a new run.

| Replay | Distinct states | Depth |
| --- | ---: | ---: |
| `replay Delivery` | 357 | 14 |
| `replay Evidence` | 58 | 4 |
| `replay Integration` | 9,141 | 17 |
| `replay Recovery` | 145,537 | 30 |
| `replay GitHub` | 1,310 | 7 |
| `replay Ledger` | 321 | 11 |
| `replay Identity` | 132 | 16 |
| `replay Scheduler` | 1,423 | 16 |
| `replay Handoff` | 1,000 | 21 |
| `replay Runner` | 896 | 9 |
| `replay Evaluation` | 688 | 6 |
| `replay Orchestration` | 6,018 | 15 |
| `replay Rehearsal` | 262 | 34 |

For Evidence and Scheduler, a separate frontier tracks paths that have **not yet** reached `done(s)`. Under weak fairness of the whole next step, discard self-loops but keep revisits across rounds. Every unfinished state must have a non-stuttering move; a stuck state stays in the frontier. It must empty within the finite step allowance. This is not a fairness guarantee for individual actions or for an external service.

Require the unmodified test to pass first (all seven invariants for Delivery). Record the revision, model, tool versions, distinct states, depth and status. For an optional **sampled** trace, run `quint run Delivery.qnt --invariant=safety --backend=rust --max-samples=100 --max-steps=40` in a fresh copy of the modules. Substitute another model as needed. Simulation does not replace the graph, edge or progress checks.

**Faults.** Use a fresh copy per change, for example `replay Delivery Delivery.qnt`. Change only the indicated behavior, not the detector. For an unambiguous diagnosis, replace the body of `safe(s)` in the model under test with the named predicate alone, for example `pure def safe(s: State): bool = Fenced(s)`. For a transition detector isolate it in `edge(s, t)` instead. Check the diagnostic state or pair against the named violation. A parse or type error, timeout, unrelated violation, changed graph totals or arbitrary nonzero exit does **not** count.

**Reachability.** The automatic checks require witnesses directly. To inspect a particular state, use a fresh copy per witness, without a fault unless stated. Replace the body of `safe(s)` with `not(P)` for the listed condition `P`. For example, in `replay Delivery Delivery.qnt` use:

```quint
pure def safe(s: State): bool = not(s.phase == "reviewed" and s.perf == "fail")
```

Require an unsafe state satisfying `P`; a passing test means the witness was not reached. For a forbidden witness require the opposite. Keep the original edge and progress checks. Save the diagnostic before discarding the copy. To recover a full prefix from a reported state, retain each breadth-first frontier in a diagnostic copy of `Finite.check`. From the failing state choose a predecessor in the preceding frontier whose `Next` contains it, repeating back to `initial`. Reverse the sequence and append the target for an edge failure. Record the first divergent transition, not just the exit status.

## Faults

| Single change in the temporary model | Required counterexample |
| --- | --- |
| In `Claim`, remove the empty-live-set guard | `Exclusive`: a different worker claims the live packet |
| In `Submit`, remove the epoch comparison | `Fenced`: the same principal presents its old ticket after reacquiring |
| In `Start`, remove the author exclusion | `Independent`: author starts its own evaluation |
| In `Finish`, drop `s.job == Current(s)` | `Fresh`: an old job finishes after a change |
| In `Change`, preserve `approval` rather than clearing it | `Fresh`: an approval survives a revision change |
| In `Review`, drop `s.proof == Current(s)` | `Complete`: incomplete evidence receives approval |
| In `Merge`, remove the performance guard | `Qualified`: a slow candidate merges |
| In `Release`, remove the grant guard | `SeparateRelease`: a merge becomes a publication without a grant |

## Reachability and limits

Check that the guards have not made success impossible. Probe `s.phase == "released" and s.epoch == 2 and s.rev == "grader"` for a released **new** revision after transfer, evaluation, review, merge and authorization. Separately probe `s.phase == "reviewed" and s.perf == "fail"` as in [Replay](#replay); this is where the extra cost gate matters. These are intentional reachability probes, not requirements of the protocol.

Stuttering is allowed even when progress is possible. A service may remain unavailable forever. **This is a safety model, not a proof of liveness.** For a progress claim, assume finite changes, eventual availability, fair scheduling and bounded evaluation; account separately for an owner who never authorizes release. To generalize, prove epoch monotonicity and exclusive ownership for arbitrary workers and retries, simulate each durable operation, and model concurrent packets, ambiguous writes and recovery from persisted state. Then test the real access controls and classify residual trust before any automation.

## Evidence reconciliation

[Evidence.qnt](Evidence.qnt) · [historical run record](https://github.com/aither-computer/factory/issues/2)

Run `replay Evidence` using the [replay procedure](#replay), then `replay Evidence Evidence.qnt` per control. The [registry](registry.md) has already resolved one nonempty four-slot manifest. Input and issuer names stand for identities authenticated outside this model. It does not parse files, establish producer authenticity, check a mathematical claim or select an authorized revision.

The thirteen starting scenarios include a valid bundle in two orders, another project, stale input, wrong issuer, old attempt, omitted slot, extra duplicate, extra unknown ID, duplicate replacing a required ID, empty report, a scientific fault and a lost job. Independent reports may arrive in either of the two modeled orders. Only the two valid cases can proceed to a revision change. Each change tries the old bundle, an incomplete replacement and a newly evaluated bundle that retains only eligible inputs.

`FirstDecision` checks the comparison against a fixed case table. `NoOldPass` requires a pending verdict immediately after a change. `ExactReuse` compares two rounds of direct dependency propagation with the independently enumerated [reuse table](evidence.md#reuse-drill). Two rounds suffice **only** for this graph. `Regraded` rejects old or incomplete replacements and accepts the rebuilt bundle. `Returns` requires a terminal decision under weak fairness of the finite internal steps. It does not promise that a remote provider eventually returns.

| Fault in a fresh disposable copy | Expected detector |
| --- | --- |
| Remove the attempt check from `Grade` | `FirstDecision` on an earlier attempt |
| Remove the multiplicity check but keep set equality | `FirstDecision` on a complete set plus a duplicate |
| Remove set equality but keep multiplicity | `FirstDecision` on a missing, empty or unexpected set |
| Remove the project, issuer or input comparison from `Bound`, one at a time | `FirstDecision` for a foreign, untrusted or stale report |
| Treat an unavailable observation as a pass | `FirstDecision` on a lost job |
| Remove the non-pass outcome check | `FirstDecision` on a scientific fault |
| Retain the previous decision in `Reopen` | `NoOldPass` |
| Propagate `Dirty` just one hop | `ExactReuse` because the comparison is stale too |
| Trust unknown coverage as an unrelated input | `ExactReuse` because nothing may be retained |
| Use the original input expectations when regrading | `Regraded` on a replayed or rebuilt bundle |

Probe `s.phase == "finished" and s.change == "compiler" and s.decision == "pass" and s.kept == Set("law", "oracle")`. Expect a counterexample at the rebuilt decision. For the general case prove that invalidation computes the least dependency-closed set, all accepted slots are present exactly once and are current, and every finite local reconciliation terminates. Reuse and successful integration are separate judgments.

## Integration

[Integration.qnt](Integration.qnt) · [historical run record](https://github.com/aither-computer/factory/issues/3)

A passing report from Monday can arrive on Tuesday, just after a new evaluation starts. Clearing Monday’s approval is necessary but insufficient. If the consumer attaches an old success to whichever job is running, even a perfectly functioning grader and a delivery workflow with current-looking checks can disagree about what was approved.

```mermaid
sequenceDiagram
    participant E as Evaluator
    participant Q as Report store
    participant D as Integrator
    E->>Q: Pass for original subject
    Q->>D: Original report
    D->>D: Approve, then change base
    Note over D,E: Withdraw proof, cost, approval and decision together
    D->>E: Evaluate replacement
    Q-->>D: Late original pass
    D->>D: Reject wrong subject
    E->>Q: New decision with current input identities
    Q->>D: Replacement report
    D->>D: Require fresh proof, performance and review
```

**The handoff.** `Evaluate` uses Evidence’s `Check` or `Recheck`. It saves an immutable report with the submission ticket, integration revision, dependency change and verdict. `Receive` is a separate transition. It may consume only a report for that exact subject. A non-pass calls Delivery’s `Finish` with `"incomplete"` without discarding the original diagnostic. For a pass the performance outcome remains independent: `slow` can reach review but not merge.

`Invalidate` pairs Delivery’s `Change` with Evidence’s `Reopen` in one abstract step. It retains old reports in the store. A running obsolete job must be interrupted before replacement grading. No pruning, arrival-order guarantee or assumption that the old job stopped sending messages is needed. The atomic change is a requirement on a future implementation, **not** evidence that two GitHub writes are atomic.

**Scope.** One packet, at most one accepted initial evaluation and one invalidation, with the same two worker identities and lease bounds as Delivery. Cross each delivery change (head, base, contract, grader) with each evidence impact (compiler, fixture, contract, unknown). These axes are independent test labels, not a policy for inferring safe reuse. The exercise permits changes after a passing grade, including before its report is consumed, after consumption and after review. It excludes failed-attempt repairs, changes before the first verdict, multiple concurrent packets and reuse of a subject after rollback. Interruptions before a verdict produce no report. The subject tuple is unique here only because revisions never repeat; production still needs an authenticated attempt ID, full immutable subject and conditional writes.

**What is checked.** `DeliverySteps` and `EvidenceSteps` require each projection to follow its original next-state relation or stutter. The component safety invariants remain enabled. `CurrentReport` checks the actual consumed identity and agreement between the verdict and proof flag. `Withdrawn` requires all old authority to disappear on reopening. `Eligible` independently requires an originally admissible case and, after a change, a successful `recheck`, not an old or incomplete batch. This is one-way safety refinement under finite bounds. It does not establish fairness, general liveness, equivalence or that all independent component schedules are composable.

### Replay the handoff

Run `replay Integration` as in [Replay](#replay), then `replay Integration Integration.qnt` per probe. For the fault in the imported component use `replay Integration Delivery.qnt Integration.qnt`. The first divergent transition, not merely the process status, is the evidence.

| Fault | Expected detector |
| --- | --- |
| In `Receive`, replace `msg.subject == subject(s)` with `true` | `CurrentReport` when the prior report is consumed by the replacement run |
| Pass `cost` to `D::Finish` even for a non-pass in `Receive` | `CurrentReport` when a failed evaluation grants proof credit |
| In `Invalidate`, replace `D::Change(s.delivery, r)` with `Set(s.delivery)` but still reopen the evidence | `Withdrawn` or `CurrentReport` after a checked or reviewed subject changes |
| In the temporary `Delivery.qnt`, remove the performance guard in `Merge` | `D::Qualified(s.delivery)` when a slow result reaches integration |

A baseline that simply blocks every merge is not useful. Probe each condition separately, retaining the complete prefix.

- `s.delivery.phase == "released" and s.changedAt == "reviewed" and s.evidence.change == "compiler" and s.evidence.retry == "recheck"`: a fresh pass, cost, review and release grant can replace the withdrawn decision.
- `s.delivery.phase == "checked" and s.changedAt == "running" and s.evidence.retry == "old" and s.evidence.decision == "insufficient"`: an interrupted job can be replaced, but a stale bundle cannot supply proof.
- `s.delivery.phase == "reviewed" and s.changedAt == "checked" and s.delivery.perf == "fail"`: replacement review is possible despite a cost failure; the merge gate matters.

For a stronger diagnostic, isolate a **forbidden** witness: `s.delivery.phase == "merged" and s.changedAt == "reviewed" and s.evidence.retry == "old" and s.evidence.decision == "insufficient"`. Check its negation alone alongside the two projection properties, first unmodified and then in the copy missing the subject check. Only the faulty copy should reach this merge. The projection properties alone do not express cross-component agreement. Never replace the baseline test with this diagnostic.

## Recovery

[Recovery.qnt](Recovery.qnt) · [historical run record](https://github.com/aither-computer/factory/issues/4)

A second machine can see the same source, same account and even the same attempt number as the first. None tells it whether a queued result is still authorized. The full key here is `(submission, source, generation, attempt)`. A generation is an authority-issued version of the frozen inputs, not a hash of their contents. The [recovery table](protocol.md#assignment-and-recovery) describes what an operator may do.

```mermaid
sequenceDiagram
    participant A as Machine one
    participant D as Durable authority
    participant B as Machine two
    A->>D: Begin original, generation 1, attempt 1
    Note over A: Pass buffered, machine goes offline
    D->>B: Fence attempt 1 and authorize attempt 2
    A-->>D: Delayed pass from attempt 1
    D-->>A: Reject wrong attempt
    B->>D: Accept fresh result, review, queue merge
    Note over D: Update then roll back to original, generation 3
    B-->>D: Old queued merge for generation 1
    D-->>B: Reject wrong generation
    B->>D: Evaluate and review generation 3, commit once
    Note over B: Acknowledgement lost
    A->>D: Reconcile same operation and body
    D-->>A: Return durable outcome without another write
```

**Races.** `Produce` creates a delayed report, not a verdict. `Accept` and `Handoff` race at the authority. If handoff wins while running, `Interrupt` fences the interrupted attempt. If acceptance wins, the receiving machine inherits the decision, even if it failed. `Replace` represents an independently authorized input change during evaluation, after a result or after review. It clears authority but keeps old reports and queued requests available for delivery. `Apply` compares the queued identity at the effect, not just when queuing. A stale review cannot substitute for a new one.

**Bounds and assumptions.** Two hosts, one submission, fixed distinct author and evaluator, at most two started attempts per generation. An interrupted second attempt leaves a blocked candidate with no start budget. The source sequence is original → updated → original; rollback is a pre-merge input change, not reversal of a published artifact. One result per attempt abstracts the protected grader as pass, slow or incomplete. This drill reuses Delivery actions and safety checks; it does not project multiple changes onto Integration’s single-change specification. It assumes serialized durable transitions, trusted issuers, a non-rewinding generation counter and one operation ID whose body is the complete tag. `Apply` records the provider effect and outcome atomically; `Replay` can present the identical body, a different body or an earlier queued request under that ID. The model tests the required behavior, not whether a particular provider offers this primitive. It does not prove availability, storage durability, unbounded safety or live multi-host execution.

### Replay recovery

Run `replay Recovery` as in [Replay](#replay) with the longer 180-second limit. Use `replay Recovery Recovery.qnt` per control. Require the named violation, not just a nonzero exit.

| Single fault | Expected first detector |
| --- | --- |
| Remove only `m._1._3 == s.attempt` in `Accept` | `CurrentEvidence` on the second attempt at the same source |
| Remove only `m._1._2 == s.generation` in `Accept` | `CurrentEvidence` after returning to the original source |
| In `Apply`, replace `q == tag(s)` with `q._1 == D::Current(s.delivery)` | `CurrentWrite` on a queued pre-rollback request |
| In `Prepare`, remove the `s.attempt <= Limit` guard on `D::Start` | `WithinBudget` on the third start |
| Increment `effects` in `Replay` | `SingleEffect` on a duplicated write |
| Return `"applied"` for every `Replay` | `ReplayResult` on a conflicting body |

Probe each conjunction separately. In the last two, the current subject is the pair `(s.delivery.submitted, s.delivery.rev)`, **not** the full tag.

- `s.delivery.phase == "merged" and s.generation == 1 and s.attempt == 2 and s.machine == "two" and s.reports.size() == 2` — interrupted with a report buffered, then completed on identical source.
- `s.delivery.phase == "checked" and s.generation == 1 and s.attempt == 1 and s.machine == "two" and s.delivery.proof == D::none` — a durable non-pass survived transfer.
- `s.delivery.phase == "candidate" and s.attempt > Limit` — interruption exhausted the budget.
- `s.generation == 3 and s.reply == "applied" and s.machine != s.writer and s.requests.contains((D::Current(s.delivery), 1, 1))` — rollback, renewed approval and lost-response recovery on another machine.
- `s.generation == 3 and s.reply == "conflict" and s.requests.contains(s.replayBody) and s.replayBody._1 == D::Current(s.delivery)` — same source, different authorized operation body.

## GitHub boundary

[GitHub.qnt](GitHub.qnt) · [operator procedure](protocol.md#github-after-a-lost-response) · [historical run record](https://github.com/aither-computer/factory/issues/5)

Recovery’s atomic journal is a specification of the desired service, not an assumption we can make about GitHub. Start after a request has left the first machine. `Land`, `Record` and `Crash` are separate actions. Losing the first machine does not prevent an in-flight operation from completing.

```mermaid
sequenceDiagram
    participant A as First machine
    participant G as GitHub
    participant B as Fresh machine
    A->>G: Request integration for expected head
    alt Effect before crash
        G->>G: Merge PR
        Note over A: Crash before saving receipt
    else Effect after crash
        Note over A: Crash while pending
        B->>G: Read PR
        G-->>B: Not yet merged
        Note over B: Hold, never resend
        G->>G: Merge PR
    end
    B->>G: Read PR and immutable commit
    G-->>B: Merge facts
    Note over B: Compare with independently retained intent
```

**What the second machine knows.** `Read` captures an observation and `Decide` uses that snapshot, not hidden state. The provider may advance between them. `retained` means a trusted pre-dispatch intent survives elsewhere. `receipt` tracks the first machine’s record for diagnostics only. `actor` distinguishes our execution from an independent merge, including another request under the same account. `Classify` cannot access either. A matching effect must be reported the same way in both histories. The recovery operator has no write transition.

**What the checker knows.** `SoundMatch`, `NoFalseMismatch` and `NoGuess` compare verdicts against the underlying execution and the observation actually read. `HeadGuard` checks the expected head on our request. `ExactGuard` describes a stronger hypothetical adapter; it is not a GitHub capability claim. Reconciliation can detect a changed base after integration, not prevent the write. A policy-only change leaves the same Git evidence and is intentionally invisible to the reader.

**Bounds.** One PR, one sent request, at most one intervening change, one replacement reader and one terminal merge or closure. `queued` is abstract waiting, not a model of queue scheduling. The provider can also remain pending indefinitely. `original` represents matching Git facts; `head`, `base`, `target` and `tree` isolate individual mismatches; `method` denotes unsupported topology. Assume authenticated reads of the correct PR and immutable commit; unavailable or inconsistent reads are collapsed to no evidence. The model does not prove API consistency, durable storage, who caused an observed merge, future branch reachability, or progress. It is a separate boundary exercise, not a refinement proof of Recovery.

### Replay the boundary

Run `replay GitHub` as in [Replay](#replay), then `replay GitHub GitHub.qnt` per control. In `Classify`, remove the `not(view.merged)` branch (`NoGuess`), return `"retry"` for unavailable reads (`NoGuess`), or ignore `view.tree` or `retained` separately (`SoundMatch`). In `Land`, remove `s.inputs != "head"` (`HeadGuard`). Each must fail at its named detector. Probe these witnesses without changing the transitions:

| Predicate | What the trace demonstrates |
| --- | --- |
| `s.result == "matches" and s.receipt == "lost" and s.actor == "caller" and s.inputs == "original"` | Request succeeded before the crash, no receipt |
| `s.result == "matches" and s.receipt == "lost" and s.actor == "other" and s.inputs == "original"` | Same observable facts, different cause |
| `s.result == "inspect" and s.snapshot.available and s.remote == "merged" and not(s.snapshot.merged)` | A negative read went stale before the decision |
| `s.result == "different" and s.actor == "caller" and s.inputs == "base"` | Head-only guard allowed the wrong base |
| `s.result == "matches" and s.actor == "caller" and s.inputs == "policy"` | Git facts do not establish approval freshness |
| `s.result == "unverified" and not(s.retained) and s.inputs == "original"` | A missing checkpoint prevents comparison |
| `s.result == "hold" and s.remote == "queued" and s.snapshot.available` | Queue admission is not a merge |

## Ledger

[Ledger.qnt](Ledger.qnt) · [storage decision](ledger.md) · [historical run record](https://github.com/aither-computer/factory/issues/6)

Can two proposals based on the same prefix both win? `Prepare` records the observed position. `Commit` checks it at append, not at preparation. The immutable event is also its receipt. `Abort` discards only volatile state, never a committed record. Both old and new requests can arrive while a publisher advances `mirror` one event at a time. `Reconnect` discards both clients’ local state and freezes a read cut. `Inspect` compares the complete observed sequence against a separately trusted mirror. A known restore goes to quarantine even when all visible records agree. `Lookup` tests exact and conflicting receipt requests after alignment.

The model uses two operation IDs, one project and one incarnation. A worker may submit a proposal but only an issuer can append. Each successful ID can occupy one position. Exact sequence equality represents checking every record, not just counts. The authenticated primary can be unavailable for recovery purposes because of lag, a changed first record or truncation below the witnessed prefix. The exercise does not cover forged credentials, coordinated rewrites, an undetected rewind of only unwitnessed data, or lost provider writes. It assumes the single transaction that the storage rehearsal must substantiate. No eventual publication or progress guarantee follows.

### Replay the ledger

Run `replay Ledger` as in [Replay](#replay), then `replay Ledger Ledger.qnt` per control. Require the indicated violation.

| Fault | Detector |
| --- | --- |
| Remove the predecessor comparison in `Commit` | `Ordered` on competing proposals |
| Remove the ID check in `Commit` | `OnePerID` on a second append |
| Remove the issuer check in `Commit` | `Authorized` |
| In `Export`, append the first event every time | `Prefix` after two different events |
| Return a receipt for either body in `Lookup` | `ReceiptBound` |
| Compare only lengths in `Inspect` | `SafeView` on a substituted record |
| Skip the restore quarantine in `Inspect` | `SafeView` on a restored image |

Probe these conditions one at a time:

- `if (s.history.length() == 1) s.pending.get("B").role == "issuer" and s.pending.get("B").previous == 0 and s.history.nth(0).id == "A" else false` — one stale contender remains after a win.
- `s.recovery == "hold" and s.history.length() == 1 and s.mirror == Empty and s.copy == s.history` — committed but unpublished.
- `s.response == "receipt" and s.history.length() == 2 and s.query.previous == 0` — a new machine recovers the first receipt after another append.
- `s.response == "conflict"` — same ID, changed request.
- `s.recovery == "quarantine" and s.history.length() > s.mirror.length()` — a restored prefix cannot become the live writer.
- `s.recovery == "hold" and s.mirror.length() > s.copy.length()` — truncation below the last witness.

## Identity

[Identity.qnt](Identity.qnt) · [admission policy](identity.md) · [historical run record](https://github.com/aither-computer/factory/issues/7)

A worker can present a legitimate submission, request more privilege than it has, or try to appear independent through another login, job or app. `Candidates` lists nominal identities for each operation. `Bound` represents successful source checks; `Controls` maps aliases to the same decision owner. `Issue` excludes prior controllers. `Use` is the write under the project lock, not a check performed before waiting. A compromised worker can present its own grant or try to use another principal’s grant. The checker records facts at the instant of consumption so later revocation does not retroactively invalidate the historical trace.

One packet progresses through submission, grading, approval and recording intent. These decisions have four distinct controlling principals. There is one active grant slot; `Discard` retires it. A retired ID, another project and a different attempt are distinct invalid scope cases. Expiry is a transition rather than a clock. Revocation advances the trust version once and disables issuance; restoring eligibility does not restore an old grant. Changes to the control map require the same invalidation. Releasing an artifact is never an allowed operation here.

The model assumes correct identity verification, control mapping, grant-ID uniqueness and atomic grant consumption. It does not parse tokens, implement enrollment, attest hardware, model multiple simultaneous grants or prove a live service rejects compromised credentials. The four decisions stand for authorization only: grading quality, budget, review count, integration and release remain separate checks. Safety does not imply eventual progress.

### Replay identity

Run `replay Identity` as in [Replay](#replay), then `replay Identity Identity.qnt` per control. Require the named invariant violation and inspect the first unauthorized decision.

| Fault | Detector |
| --- | --- |
| In `Issue`, allow an exception to `Bound(login)` for `unknownDevice`, `prJob` or `foreignRepo` separately | `TrustedSource` at issue |
| In `Issue`, allow an exception to `Independent(s, login)` for `workerJob`, `secondLogin` or `workerApp` separately | `SeparateControllers` on grading, self-approval or recording intent |
| Omit `presenter == s.grant.login` | `BoundHolder` when the worker presents the grader’s grant |
| Omit `op == s.grant.operation` | `BoundWrite` on an elevated operation |
| Omit `scope == "bound"` | `BoundWrite` on a substituted target |
| Remove `s.grant.epoch == s.version` but retain `s.enabled` | `NoResurrection` after revoke and reinstate |
| Remove only the expiry check | `LiveAtUse` |
| Remove only the spent check | `SingleUse` |

Probe each condition in a separate copy:

- `s.log.length() == 4 and s.version == 1` — independent decisions reach intent with no revocation.
- `s.grant.login == "reviewer" and not(s.used) and not(s.enabled)` — revocation can win before a queued approval.
- `s.grant.login == "reviewer" and s.enabled and s.grant.epoch < s.version and not(s.used)` — the old grant can be presented after reinstatement.
- `s.log.length() == 4 and s.last.epoch == 2 and s.last.issued.epoch == 2` — a freshly authorized operation can still finish.
- `s.log.length() == 1 and not(s.enabled) and s.last.epoch == 1` — revocation after a committed submission preserves the original record.

## Scheduler

[Scheduler.qnt](Scheduler.qnt) · [dispatch decisions and worked example](scheduler.md)

This exercise checks a fixed, prevalidated batch. `Ready` filters by dependency, exclusivity, concurrent capacity and cumulative allowance. A free worker claims the lowest-ranked number still eligible. `Claim` represents one conditional reservation and successful start; two stale readers cannot both act on an earlier view. `Expire` invalidates a ticket, `Stopped` confirms termination and `Accept` represents termination plus the approved downstream prerequisite. Older epoch numbers remain possible inputs to `Accept`.

**Bounds.** Two interchangeable workers, four packets in three repositories, one shared output, one dependency, three slots, seven charge units and at most two attempts per packet. `Occupants` counts owners independently of the dispatcher's availability filter. `Conserved` reconstructs the debit from all issued epochs. The model does not establish correctness of a real lock, scheduler index, machine identity, changing graph, metering or supervisor. The separate [recovery](#recovery), [ledger](#ledger) and [identity](#identity) exercises cover other boundaries; this is not a composition proof.

**Progress.** The test checks deadlocks and uses `done(s)` to require both progress goals at rest. Under weak fairness of a non-stuttering scheduler step, `Settles` requires eventual quiescence, even when leases expire. `HealthyCompletes` requires every packet to finish in the no-loss case. A successful batch and a batch blocked on budget or attempts are different quiescent outcomes. The batch is finite and each retry consumes a bounded attempt. Fairness excludes waiting forever when a step remains possible, including an outstanding stop confirmation. A real unavailable supervisor can prevent progress indefinitely; the safe response is to keep the reservation.

### Replay scheduling

Run `replay Scheduler` as in [Replay](#replay), then `replay Scheduler Scheduler.qnt` per model change. Require the indicated counterexample, not merely a nonzero status.

| Fault | Detector |
| --- | --- |
| In `Step`, select the worker from `Workers` instead of `Available(s)` | `Exclusive` |
| Remove the prerequisite test from `Fits` | `Precedence` |
| Remove A from packet 3’s keys, or remove the output key from packet 4 separately | `Disjoint` |
| Count only active jobs in `Held` | `Exclusive` or `Disjoint` before stop confirmation |
| Drop the slot test or the remaining-budget test separately | `WithinCapacity` or `Conserved`, respectively |
| Omit the attempt limit in `Fits` or the epoch comparison in `Accept` separately | `Fenced` |
| With `replay Scheduler Finite.qnt`, change only the progress search: use `succ(s).union(Set(s))` instead of `succ(s).exclude(Set(s))` for `moves` | Graph totals still match but progress fails: the unfinished initial state can stutter indefinitely |

Probe each condition separately:

- `Held(s) == Set(1, 4) and s.charged == 2` — independent work passes two blocked higher ranks.
- `Held(s) == Set(2, 4) and Complete(s) == Set(1)` — an accepted prerequisite unblocks a consumer while another job runs.
- `s.phase.get(1) == "draining" and s.phase.get(4) == "active"` — a disconnected worker retains resources without freezing everything.
- `Complete(s) == Packets and s.expired.get(1) == 1 and s.accepted.get(1) == 2 and s.charged == Budget` — a replacement finishes within the allowance.
- `Quiescent(s) and s.epoch.get(1) == Limit and s.phase.get(1) == "waiting" and s.epoch.get(2) == 0` — an exhausted prerequisite blocks its dependent.
- `Quiescent(s) and Complete(s) == Set(1, 2, 4) and s.expired.get(2) == 1 and s.accepted.get(2) == 2 and s.charged == 6` — the higher-ranked retry succeeds, leaving one unit for a two-unit packet. Quiescence does not mean the batch succeeded.

### Interrupted handoff

[Handoff.qnt](Handoff.qnt) · [shutdown contract](scheduler.md#what-counts-as-stopped)

The scheduler collapses reservation and launch. This separate safety exercise splits them for one slot and two epochs. The first machine can disappear before ticket issuance, after ticket issuance, with an admitted order in flight or after the process starts. Its replacement has no local notices. The authority can fence while both clients are offline. Orders, old launch observations and stop confirmations remain available out of order. An admitted but undelivered order can start while draining, until the supervisor seals the epoch. A notice abstracts availability of the corresponding candidate for submission; it does not prove acceptance.

Run `replay Handoff` as in [Replay](#replay), then `replay Handoff Handoff.qnt` per control. Each single fault must violate the indicated invariant:

| Fault | Detector |
| --- | --- |
| Remove the ticket test in `Admit` | `Ticketed` |
| Remove the start counter guard in `Deliver` | `LaunchOnce` |
| Permit `Stop` before `Seal` | `StopIsFinal` |
| Ignore the seal in `Deliver` | `StopIsFinal` when a delayed order starts after its stop receipt |
| Remove epoch equality in `Release` | `NoEarlyReuse` on an earlier stop receipt |
| Remove epoch equality in `Submit` | `SubmittedCurrent` on a stale result |

Use separate negated reachability probes as above. Require a trace for `s.host == "second" and s.epoch == 2 and s.submitted == 2 and s.pool == "free" and s.lostAt == "reservation"`. Repeat with `"ticket"`, `"inFlight"` and `"started"` as the first-epoch loss point. Also check `s.lostAt == "started" and s.host == "second" and s.submitted == 1 and s.starts.get(1) == 1`: a lost reply can be reconciled without a replacement run. `s.late and s.host == "offline" and s.lostAt == "inFlight" and s.running.contains(s.epoch)` shows a process starting **after** fencing but before the seal.

No progress assumption forces the supervisor to answer. Supervisor state is durable and a stop attestation is trusted. The model does not implement the runner, prove physical termination or establish refinement of the scheduler.

## Runner

[Runner.qnt](Runner.qnt) · [execution contract](runner.md)

Model one reserved attempt, its leader and one independently living descendant. A missing source, closure, network boundary or resource control prevents `Launch`. `Drain` seals admission; a running process can still fork. `Reap` represents confirmed termination, not a successful kill request. `Freeze` requires a sealed launch path and an empty tree. `Collect` classifies an output set and `Retire` requires a recorded disposition. A valid observation is not a scientific pass.

The bounded state space varies one missing launch prerequisite, completion or interruption, child lifetime and eight output classes. The model assumes faithful host observations, durable sealing and immutable frozen bytes. It does not implement path resolution, prove actual isolation, measure elapsed time or guarantee eventual termination. Stuttering permits a permanently quarantined slot. The [handoff exercise](#interrupted-handoff) separately explores delayed launch orders.

### Replay the runner

Run `replay Runner` as in [Replay](#replay), then `replay Runner Runner.qnt` per control. Require the indicated invariant violation:

| Fault | Detector |
| --- | --- |
| Remove any one required control from the `Launch` comparison | `Isolated` |
| Allow `Freeze` after leader exit without testing the child | `Quiet` |
| Allow `Freeze` with a live leader but no child | `Quiet` |
| Accept an output kind other than `regular`, ignore the leader status or ignore the failure reason | `Admissible` |
| Allow `Retire` directly from `frozen` | `Accounted` |

Probe each condition separately:

- `s.phase == "draining" and s.leader == "ok" and s.child` — a zero exit need not mean the slot is empty.
- `s.phase == "retired" and s.outcome == "observation"` — the happy path reaches collection and teardown.
- `s.phase == "retired" and s.failure == "forced" and s.leader == "ok" and s.sample == "regular" and s.outcome == "quarantine"` — a valid-looking file cannot hide forced cleanup.
- `s.phase == "retired" and s.failure == "oom" and s.leader == "ok" and s.outcome == "quarantine"` — a resource failure overrides a successful exit.
- `s.phase == "retired" and s.leader == "absent" and s.controls != Required and s.outcome == "quarantine"` — missing controls can end safely without executing candidate bytes.

## Evaluation

[Decision procedure](evaluation.md) · [Evaluation.qnt](Evaluation.qnt) · [Cost.lean](Cost.lean) · [diagnostic schema](diagnostic.schema.json)

`Evaluation` extends [Evidence](#evidence-reconciliation) directly. It runs `Check` once, not `Reopen`. Cross the clean bundle with 15 protected observations and exercise each other bundle with clean additional observations. Four commission states distinguish permission, manual review, exhausted allowance and a repeated failure. One decision can be superseded before or after grading, offer or claim. Old findings stay visible; consuming them after replacement is forbidden. No fairness assumption forces evaluation or dispatch.

`ExactDiagnosis` checks a separately written result table. `SafeAcceptance` checks current eligibility. `Targeted` limits repair proposals to the implementation cases. `Authorized` checks commission and charge count; the action property `NoLateClaim` forbids a new debit after supersession without erasing legitimate historical debits. `FirstDecision` is inherited. The model abstracts the observation methods, issuance, storage and reproduction as trusted inputs and one atomic charge. It does not establish ledger atomicity, refinement of the scheduler, schema parsing, a real regression or repair convergence.

### Replay evaluation

Use [Replay](#replay) and Lean 4.36.0 (Linux x86-64 [archive](https://github.com/leanprover/lean4/releases/download/v4.36.0/lean-4.36.0-linux.tar.zst), SHA-256 `2b7ab1ed8b92d2e6abfaf41344823b510064dbc9c0260cac73eb496ab2dea6eb`). Set `LEAN` to the absolute path of the verified `bin/lean`. The separate `proof` function also serves [Orchestration](#replay-orchestration); pass `edit` as its second argument for a negative control.

```sh
proof() (
  set -eu
  work=$(mktemp -d)
  trap 'rm -rf -- "$work"' EXIT
  cp "$1" "$work/"
  cd "$work"
  if [ "${2:-}" = edit ]; then "${EDITOR:-vi}" "$1"; fi
  env -u LEAN_PATH -u LEAN_SRC_PATH "$LEAN" -DwarningAsError=true "$1"
)
replay Evidence && replay Evaluation && proof Cost.lean
```

Require completed searches and inspect the axiom reports for all three theorems. Permit only Lean's ordinary `propext`, `Quot.sound` and `Classical.choice` here; reject `sorryAx`, additional axioms and a changed statement. The proof covers natural-number bounds at all sizes, not extraction or machine arithmetic. Quint exercises only valid intervals with baseline 100 and allowance 5; the mapping between the two is reviewed, not proved.

Use `replay Evaluation Evaluation.qnt` per control. Require the named violation, not a syntax error or missing state.

| Change in `Evaluation.qnt` | Detector |
| --- | --- |
| Change `<=` to `<` in the upper bound test, or decide from the lower bound alone | `ExactDiagnosis` |
| Let `fasterWrong` reach `Cost`, or ignore `mixed` in the reference check | `ExactDiagnosis` |
| Drop the generation check in `Eligible` | `SafeAcceptance` |
| Include `uncertain` among repair offers | `Targeted` |
| Remove the commission check or the zero-claims check in `Claim` | `Authorized` |
| Remove only the generation check in `Claim` | `NoLateClaim` |

Probe each condition separately:

- `Eligible(s) and s.challenge == "boundary"`
- `s.code == "invalid_reference" and s.challenge == "mixed"`
- `s.code == "divergence" and s.challenge == "fasterWrong" and s.claims == 1`
- `s.code == "regression" and s.claims == 1 and s.generation == 2`
- `s.offered and s.generation == 2 and s.claims == 0`
- `s.policy == "exhausted" and s.offered and s.claims == 0`

### Independent cost and finding exercises

For a small differential test enumerate `b ∈ 0..5`, `a ∈ {0,5,50,100}`, `l,h ∈ 0..10` before generating larger cases. An independent integer oracle rejects invalid bounds and zero baselines, then computes `cap = b + floor(a × b / 100)` and checks each endpoint against `cap`. Compare its disposition to **Lean's** `classify`. Generate ties, one-unit misses, inverted bounds and intervals crossing the cap at large widths. Pin the generation stream and retain concrete failures. Change the Lean upper test to classify by the lower endpoint: `within_bound` must fail, and the differential checker must reject `(100,5,104,106)` as a false pass independently of the proof.

Validate the [example finding](evaluation.md#machine-readable-finding) against Draft 2020-12. Reject omitted keys, negative positions, oversized identifiers, unrecognized results, paths, executable instructions and a grant disguised as a finding. A stale but well-formed locator is a distinct control: the schema can accept it, the authoritative decision lookup must not.

## Orchestration

[Agent contract](orchestration.md) · [Orchestration.qnt](Orchestration.qnt) · [Policy.lean](Policy.lean)

One implementation precedes a verifier and a reviewer who can run concurrently. A worker alias must not judge its own candidate. One examiner qualifies for either judging role but not both on the same subject. Both a matching graph-backed input and direct pinned source are valid; an unresolved stale input is not. A protected owner may adopt one independently qualified addition when no role is running. All three roles must start afresh under the new generation, even when the old approval arrives late. Eligibility is not integration.

The exercise deliberately checks the last atomic debit even for plans too tight for normal preflight. One full round costs `(4,4,5)` in token, compute and money units. Three cases limit only one dimension to one less than that; the fourth allows two full rounds. `Balanced` independently recounts starts across both generations. It does not verify billing, price conversion, minimum mandatory reserves or provider enforcement. The [scheduler](#scheduler) separately exercises resource collisions, expiry and retries. No progress, identity verification, model competence or truth of a context label is inferred here.

`good` passes both checks. `hiddenFault` fails the incumbent but fools `overfit`, despite that proposal passing its finite controls. `newFault` passes the incumbent but is rejected by `tighter`. `failedControls` may not be adopted. These are synthetic predicates. `Policy.lean` separately proves that any finite list of additions preserves every incumbent requirement on the **same** subject, and characterizes acceptance in both directions. It assumes the incumbent, evidence and added predicates are fixed. No theorem identifies a deployed grader with those predicates.

### Replay orchestration

Use the [replay procedure](#replay) and [Lean binary and proof function](#replay-evaluation) from the checkout root.

```sh
replay Orchestration && proof Policy.lean
```

Require all six invariants and inspect both theorem statements and axiom reports. With `proof Policy.lean edit`, replace `accepts base rest x ∧ gate x` by `gate x` in the recursive definition; `preserves` must no longer check. Reject unrelated build failures. Use `replay Orchestration Orchestration.qnt` per model control.

| Single fault in the model | Expected violation |
| --- | --- |
| Compare raw actor names instead of controllers, or allow the same examiner twice | `Separated` |
| Drop the build prerequisite or admit stale context | `ReadyInputs` |
| Skip one resource dimension at admission, or reset the charge on adoption | `Balanced` |
| Permit the worker to adopt, or admit a proposal that failed controls | `Protected` |
| Retain eligibility across adoption, accept a stale generation, or decide before review | `Current` |
| Ignore the incumbent on adoption of `overfit`, or bypass the tighter check | `NoWeaker` |

Probe each condition separately:

- `Live(s) == Set("verify", "review") and s.source.get("verify") == "direct" and s.source.get("review") == "pinned"`
- `eligible(s) and s.selected.get("review") == "examiner" and s.selected.get("verify") == "alternate"`
- `s.generation == 2 and s.prior == Roles and eligible(s) and s.charged == Limit`
- `s.active == "overfit" and s.sample == "hiddenFault" and s.done == Roles and not(eligible(s))`
- `s.active == "tighter" and s.sample == "newFault" and s.done == Roles and not(eligible(s))`
- `s.generation == 2 and s.prior == Roles and s.done == Set() and not(eligible(s))`

## Repair rehearsal

[Readiness decision](readiness.md) · [Rehearsal.qnt](Rehearsal.qnt)

One root commission, one worker and a different evaluator, at most two submissions, one repair debit, two provider states and one possible base movement after review. `Commission` stands for an independent owner decision, not a GitHub label. `Sign` represents an independent review receipt. The scenario uses the existing synthetic cost intervals, a valid evidence bundle and a regular or partial runner output. The current submission may receive a code review despite a cost failure. `Merge` is an abstract conditional transition, not a GitHub API call.

`Components` checks every same-turn transition against the next-state relations of Delivery, Runner and Evaluation (including Evidence’s `Check`), allowing stutters. `Repair` alone creates fresh instances. The outer invariants check the charge, earlier failure, report and review binding, retirement and final decision. `DriftFence` also rules out a new debit or restart after a base change. Interruptions within an attempt are covered separately by [recovery](#recovery). No fairness requirement forces work to finish.

### Replay the repair

Run `replay Rehearsal` as in [Replay](#replay). Require a complete search. Use `replay Rehearsal Rehearsal.qnt` per control, retaining the component modules unchanged:

| Fault | Detector |
| --- | --- |
| Remove authorization from `Prepare` | `Commissioned` |
| In `Repair`, omit the `sealed: false` reset | `FreshStart` |
| In `Assess`, ignore the output disposition or allow grading in the `"collected"` phase | `Collected` |
| In `Repair`, omit the claims check or reset `debit` to zero | `Paid` |
| In `Receive`, compare only `m._1._2 == D::Current(s.delivery)`, or map a regression to a passing cost | `BoundReport` |
| In `Review`, compare only `t._2 == D::Current(s.delivery)` | `BoundReview` |
| In `Integrate`, ignore provider status or base movement | `Admitted` |
| In `Charge`, remove `not(s.baseMoved)` | `DriftFence` on the edge |

Probe each condition separately. Inspect the counterexample, not just the exit code.

- `s.delivery.phase == "merged" and s.reviews.size() == 2 and s.reports.size() == 2 and s.debit == 1` — slow submission reviewed, repaired at the inclusive bound, independently checked and reviewed again.
- `s.turn == 1 and s.evaluation.policy == "manual" and s.evaluation.offered and s.debit == 0` — an offer without authority.
- `s.turn == 2 and s.delivery.phase == "reviewed" and s.delivery.perf == "fail" and s.evaluation.offered` — regression persists; the root budget cannot reset.
- `s.turn == 2 and s.runner.phase == "retired" and s.runner.outcome == "quarantine" and s.evaluation.code == "pending"` — incomplete repair output.
- `s.turn == 2 and s.delivery.phase == "reviewed" and s.delivery.perf == "pass" and s.provider == "missing"` — a local pass is not a provider receipt.
- `s.turn == 2 and s.delivery.phase == "reviewed" and s.delivery.perf == "pass" and s.baseMoved` — reviewed repaired candidate, obsolete base.
