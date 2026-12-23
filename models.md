# Check the delivery and evidence protocols

[Delivery](#bounds) exercises ownership, integration and release. [Evidence](#evidence-reconciliation) exercises the smaller decision inside a protected evaluation. [Integration](#integration) checks their handoff. [Recovery](#recovery) tests what happens when the same source identity comes back.

[Delivery.tla](Delivery.tla) · [Delivery.cfg](Delivery.cfg) · [run record](https://github.com/aither-computer/factory/issues/1)

The question is whether any allowed interleaving in this small model admits an invalid decision. In particular a worker can reconnect under its **own** identity after expiry. Checking only its name is not enough.

## Bounds

- One exclusive packet, two worker identities. Each may claim or evaluate. An expired ticket stays in the set of possible submissions. Two epochs allow one handoff or renewal with the same identity. Time is modeled by a single expiry action, not a clock.
- One accepted submission. `Current` represents its ticket and revision. At most one revision change: head, base, contract or grader. A change during evaluation leaves an old result in flight. It cannot finish against the new subject. Interrupting it permits a clean restart. A change after approval must erase that approval.
- One evaluation slot, with any number of interruptions. Three final outcomes abstract a complete pass, correct work with failed performance and incomplete evidence. The reviewer can approve correct work despite a cost failure; the integration gate must still refuse it. Incomplete work cannot obtain approval. A failed submission needs a separate decision outside this model.
- Independent roles are abstract guards. A review represents the required review bundle. Only `Authorize` models a distinct release decision. Actual identities, time, artifact formats, provider authenticity and protection settings are not modeled.

## Replay

Use JDK 21 and the [TLA+ tools 1.8.0 JAR](https://github.com/tlaplus/tlaplus/releases/download/v1.8.0/tla2tools.jar). Set `TLA_JAR` to its absolute path. Its SHA-256 in base64 is `ts08NZ1rn17or2aZ+44Oh2Bsu/9kSVT755/Y9LaNpvc=`. Run from this checkout on Linux with a disposable copy:

```sh
set -eu
test "$(openssl dgst -sha256 -binary "$TLA_JAR" | openssl base64 -A)" = 'ts08NZ1rn17or2aZ+44Oh2Bsu/9kSVT755/Y9LaNpvc='
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cp Delivery.tla Delivery.cfg "$work/"
cd "$work"
timeout 60s java -Xmx512m -cp "$TLA_JAR" tlc2.TLC -workers 1 -config Delivery.cfg Delivery.tla
```

All seven invariants must pass. Record the tool version, input revision, distinct states, depth and status. Repeat with one fault at a time in a fresh copy, using the same limits. A parse failure, unrelated invariant or timeout is not a detected fault. Preserve the first divergent transition, not just an exit code.

## Faults

| Single change in the temporary model | Required counterexample |
| --- | --- |
| In `Claim`, remove the empty-live-set guard | `Exclusive`: a different worker claims the live packet |
| In `Submit`, remove the epoch comparison | `Fenced`: the same principal presents its old ticket after reacquiring |
| In `Start`, remove the author exclusion | `Independent`: author starts its own evaluation |
| In `Finish`, drop `run = Current` | `Fresh`: an old job finishes after a change |
| In `Change`, preserve `approval` rather than clearing it | `Fresh`: an approval survives a revision change |
| In `Review`, drop `proof = Current` | `Complete`: incomplete evidence receives approval |
| In `Merge`, remove the performance guard | `Qualified`: a slow candidate merges |
| In `Release`, remove the grant guard | `SeparateRelease`: a merge becomes a publication without a grant |

## Reachability and limits

Check that the guards have not made success impossible. In a disposable copy insert `NoRecovery == ~(phase = "released" /\ epoch = 2 /\ rev = "grader")` before the final module separator and append `INVARIANT NoRecovery` to the configuration. Expect a counterexample showing a released **new** revision after transfer, evaluation, review, merge and authorization. Similarly, `NoFailure == ~(phase = "reviewed" /\ perf = "fail")` must have a witness; this is where the extra cost gate matters. These are intentional reachability probes, not requirements of the protocol.

Stuttering is allowed even when progress is possible. A service may remain unavailable forever. **This is a safety model, not a proof of liveness.** For a progress claim, assume finite changes, eventual availability, fair scheduling and bounded evaluation; account separately for an owner who never authorizes release. To generalize, prove epoch monotonicity and exclusive ownership for arbitrary workers and retries, simulate each durable operation, and model concurrent packets, ambiguous writes and recovery from persisted state. Then test the real access controls and classify residual trust before any automation.

## Evidence reconciliation

[Evidence.tla](Evidence.tla) · [Evidence.cfg](Evidence.cfg) · [run record](https://github.com/aither-computer/factory/issues/2)

Use the [replay procedure](#replay) with `Evidence.tla` and `Evidence.cfg` in place of `Delivery.tla` and `Delivery.cfg` in both commands. The [registry](registry.md) has already resolved one nonempty four-slot manifest. Input and issuer names stand for identities authenticated outside this model. It does not parse files, establish producer authenticity, check a mathematical claim or select an authorized revision.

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

To check successful recovery, insert `NoRebuild == ~(phase = "finished" /\ change = "compiler" /\ decision = "pass" /\ kept = {"law", "oracle"})` before the module separator and append `INVARIANT NoRebuild` to a disposable configuration. Expect a counterexample at the rebuilt decision. For the general case prove that invalidation computes the least dependency-closed set, all accepted slots are present exactly once and are current, and every finite local reconciliation terminates. Reuse and successful integration are separate judgments.

## Integration

[Integration.tla](Integration.tla) · [Integration.cfg](Integration.cfg) · [run record](https://github.com/aither-computer/factory/issues/3)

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

**The handoff.** `Evaluate` uses `Evidence.Check` or `Evidence.Recheck`. It saves an immutable report with the submission ticket, integration revision, dependency change and verdict. `Receive` is a separate transition. It may consume only a report for that exact subject. A non-pass maps to `Delivery.Finish("incomplete")` without discarding the original diagnostic. For a pass the performance outcome remains independent: `slow` can reach review but not merge.

`Invalidate` pairs `Delivery.Change` with `Evidence.Reopen` in one abstract step. It retains old reports in the store. A running obsolete job must be interrupted before replacement grading. No pruning, arrival-order guarantee or assumption that the old job stopped sending messages is needed. The atomic change is a requirement on a future implementation, **not** evidence that two GitHub writes are atomic.

**Scope.** One packet, at most one accepted initial evaluation and one invalidation, with the same two worker identities and lease bounds as Delivery. Cross each delivery change (head, base, contract, grader) with each evidence impact (compiler, fixture, contract, unknown). These axes are independent test labels, not a policy for inferring safe reuse. The exercise permits changes after a passing grade, including before its report is consumed, after consumption and after review. It excludes failed-attempt repairs, changes before the first verdict, multiple concurrent packets and reuse of a subject after rollback. Interruptions before a verdict produce no report. The subject tuple is unique here only because revisions never repeat; production still needs an authenticated attempt ID, full immutable subject and conditional writes.

**What is checked.** `DeliverySteps` and `EvidenceSteps` require each projection to follow its original next-state relation or stutter. The component safety invariants remain enabled. `CurrentReport` checks the actual consumed identity and agreement between the verdict and proof flag. `Withdrawn` requires all old authority to disappear on reopening. `Eligible` independently requires an originally admissible case and, after a change, a successful `recheck`, not an old or incomplete batch. This is one-way safety refinement under finite bounds. It does not establish fairness, general liveness, equivalence or that all independent component schedules are composable.

### Replay the handoff

Use the same checked JAR and limits as [the first replay](#replay). From the checkout, provide all three modules to TLC:

```sh
set -eu
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cp Delivery.tla Evidence.tla Integration.tla Integration.cfg "$work/"
cd "$work"
timeout 60s java -Xmx512m -cp "$TLA_JAR" tlc2.TLC -workers 1 -config Integration.cfg Integration.tla
```

Use fresh temporary copies for the following single changes. The first divergent transition, not merely the process status, is the evidence.

| Fault | Expected detector |
| --- | --- |
| Remove `msg.subject = Subject` in `Receive` | `CurrentReport` when the prior report is consumed by the replacement run |
| Replace the non-pass branch of `Finish` in `Receive` with `cost` | `CurrentReport` when a failed evaluation grants proof credit |
| In `Invalidate`, replace `Change(r)` with `UNCHANGED vars` but keep `E!Reopen(d)` | `Withdrawn` or `CurrentReport` after a checked or reviewed subject changes |
| In the temporary `Delivery.tla`, remove the performance guard in `Merge` | `Qualified` when a slow result reaches integration |

A baseline that simply blocks every merge is not useful. In a separate disposable copy add the negation of each witness below as an invariant, one at a time. Require a counterexample, retaining the complete prefix.

- `phase = "released" /\ changedAt = "reviewed" /\ change = "compiler" /\ retry = "recheck"`: a fresh pass, cost, review and release grant can replace the withdrawn decision.
- `phase = "checked" /\ changedAt = "running" /\ retry = "old" /\ decision = "insufficient"`: an interrupted job can be replaced, but a stale bundle cannot supply proof.
- `phase = "reviewed" /\ changedAt = "checked" /\ perf = "fail"`: replacement review is possible despite a cost failure; the merge gate matters.

For a stronger diagnostic, isolate a **forbidden** witness: `phase = "merged" /\ changedAt = "reviewed" /\ retry = "old" /\ decision = "insufficient"`. Check its negation alone alongside the two projection properties, first unmodified and then in the copy missing the subject check. Only the faulty copy should reach this merge. The projection properties alone do not express cross-component agreement. Never replace the baseline configuration with this diagnostic.

## Recovery

[Recovery.tla](Recovery.tla) · [Recovery.cfg](Recovery.cfg) · [run record](https://github.com/aither-computer/factory/issues/4)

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

Use the [checked TLC JAR](#replay) from the checkout root:

```sh
set -eu
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cp Delivery.tla Recovery.tla Recovery.cfg "$work/"
cd "$work"
timeout 60s java -Xmx512m -cp "$TLA_JAR" tlc2.TLC -workers 1 -config Recovery.cfg Recovery.tla
```

Use a fresh disposable copy per fault. Require a violation of the named invariant, not just a nonzero exit.

| Single fault | Expected first detector |
| --- | --- |
| Remove `m[1][3] = attempt` from `Accept` | `CurrentEvidence` on the second attempt at the same source |
| Remove `m[1][2] = generation` from `Accept` | `CurrentEvidence` after returning to the original source |
| Replace `q = Tag` in `Apply` with `q[1] = Current` | `CurrentWrite` on a queued pre-rollback request |
| Remove the `attempt <= Limit` guard on `Start` | `WithinBudget` on the third start |
| Increment `effects` in `Replay` | `SingleEffect` on a duplicated write |
| Return `"applied"` for every `Replay` | `ReplayResult` on a conflicting body |

To check that recovery is reachable, insert `NotReached == ~(predicate)` before the final separator, append `INVARIANT NotReached` to the configuration and require a counterexample for each predicate separately:

- `phase = "merged" /\ generation = 1 /\ attempt = 2 /\ machine = "two" /\ Cardinality(reports) = 2` — interrupted with a report buffered, then completed on identical source.
- `phase = "checked" /\ generation = 1 /\ attempt = 1 /\ machine = "two" /\ proof = None` — a durable non-pass survived transfer.
- `phase = "candidate" /\ attempt > Limit` — interruption exhausted the budget.
- `generation = 3 /\ reply = "applied" /\ machine # writer /\ <<Current, 1, 1>> \in requests` — rollback, renewed approval and lost-response recovery on another machine.
- `generation = 3 /\ reply = "conflict" /\ replayBody \in requests /\ replayBody[1] = Current` — same source, different authorized operation body.

## GitHub boundary

[GitHub.tla](GitHub.tla) · [GitHub.cfg](GitHub.cfg) · [operator procedure](protocol.md#github-after-a-lost-response) · [run record](https://github.com/aither-computer/factory/issues/5)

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

Use the [checked JAR](#replay) in a disposable directory:

```sh
set -eu
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cp GitHub.tla GitHub.cfg "$work/"
cd "$work"
timeout 60s java -Xmx512m -cp "$TLA_JAR" tlc2.TLC -workers 1 -config GitHub.cfg GitHub.tla
```

In separate temporary copies, remove the `~s.merged` branch (`NoGuess`), return `"retry"` for unavailable reads (`NoGuess`), ignore `s.tree` or `retained` (`SoundMatch`), or remove `inputs # "head"` in `Land` (`HeadGuard`). Each must fail at its named detector. To test a claim rather than change the model, add `NotReached == ~(predicate)` before the final separator and `INVARIANT NotReached` in the disposable configuration. Require a counterexample for each:

| Predicate | What the trace demonstrates |
| --- | --- |
| `result = "matches" /\ receipt = "lost" /\ actor = "caller" /\ inputs = "original"` | Request succeeded before the crash, no receipt |
| `result = "matches" /\ receipt = "lost" /\ actor = "other" /\ inputs = "original"` | Same observable facts, different cause |
| `result = "inspect" /\ snapshot.available /\ remote = "merged" /\ ~snapshot.merged` | A negative read went stale before the decision |
| `result = "different" /\ actor = "caller" /\ inputs = "base"` | Head-only guard allowed the wrong base |
| `result = "matches" /\ actor = "caller" /\ inputs = "policy"` | Git facts do not establish approval freshness |
| `result = "unverified" /\ ~retained /\ inputs = "original"` | A missing checkpoint prevents comparison |
| `result = "hold" /\ remote = "queued" /\ snapshot.available` | Queue admission is not a merge |

## Ledger

[Ledger.tla](Ledger.tla) · [Ledger.cfg](Ledger.cfg) · [storage decision](ledger.md) · [run record](https://github.com/aither-computer/factory/issues/6)

Can two proposals based on the same prefix both win? `Prepare` records the observed position. `Commit` checks it at append, not at preparation. The immutable event is also its receipt. `Abort` discards only volatile state, never a committed record. Both old and new requests can arrive while a publisher advances `mirror` one event at a time. `Reconnect` discards both clients’ local state and freezes a read cut. `Inspect` compares the complete observed sequence against a separately trusted mirror. A known restore goes to quarantine even when all visible records agree. `Lookup` tests exact and conflicting receipt requests after alignment.

The model uses two operation IDs, one project and one incarnation. A worker may submit a proposal but only an issuer can append. Each successful ID can occupy one position. Exact sequence equality represents checking every record, not just counts. The authenticated primary can be unavailable for recovery purposes because of lag, a changed first record or truncation below the witnessed prefix. The exercise does not cover forged credentials, coordinated rewrites, an undetected rewind of only unwitnessed data, or lost provider writes. It assumes the single transaction that the storage rehearsal must substantiate. No eventual publication or progress guarantee follows.

### Replay the ledger

Use the [checked JAR](#replay) from the checkout:

```sh
set -eu
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cp Ledger.tla Ledger.cfg "$work/"
cd "$work"
timeout 60s java -Xmx512m -cp "$TLA_JAR" tlc2.TLC -workers 1 -config Ledger.cfg Ledger.tla
```

Make one change per disposable copy. Require the indicated violation.

| Fault | Detector |
| --- | --- |
| Remove the predecessor comparison in `Commit` | `Ordered` on competing proposals |
| Remove the ID check in `Commit` | `OnePerID` on a second append |
| Remove the issuer check in `Commit` | `Authorized` |
| In `Export`, append the first event every time | `Prefix` after two different events |
| Return a receipt for either body in `Lookup` | `ReceiptBound` |
| Compare only lengths in `Inspect` | `SafeView` on a substituted record |
| Skip the restore quarantine in `Inspect` | `SafeView` on a restored image |

To check reachability, insert `NotReached == ~(predicate)` before the final separator and append `INVARIANT NotReached` to the temporary configuration. Require a counterexample per predicate.

- `Len(history) = 1 /\ pending["B"].role = "issuer" /\ pending["B"].previous = 0 /\ history[1].id = "A"` — one stale contender remains after a win.
- `recovery = "hold" /\ Len(history) = 1 /\ mirror = Empty /\ copy = history` — committed but unpublished.
- `response = "receipt" /\ Len(history) = 2 /\ query.previous = 0` — a new machine recovers the first receipt after another append.
- `response = "conflict"` — same ID, changed request.
- `recovery = "quarantine" /\ Len(history) > Len(mirror)` — a restored prefix cannot become the live writer.
- `recovery = "hold" /\ Len(mirror) > Len(copy)` — truncation below the last witness.

## Identity

[Identity.tla](Identity.tla) · [Identity.cfg](Identity.cfg) · [admission policy](identity.md) · [run record](https://github.com/aither-computer/factory/issues/7)

A worker can present a legitimate submission, request more privilege than it has, or try to appear independent through another login, job or app. `Candidates` lists nominal identities for each operation. `Bound` represents successful source checks; `Controls` maps aliases to the same decision owner. `Issue` excludes prior controllers. `Use` is the write under the project lock, not a check performed before waiting. A compromised worker can present its own grant or try to use another principal’s grant. The checker records facts at the instant of consumption so later revocation does not retroactively invalidate the historical trace.

One packet progresses through submission, grading, approval and recording intent. These decisions have four distinct controlling principals. There is one active grant slot; `Discard` retires it. A retired ID, another project and a different attempt are distinct invalid scope cases. Expiry is a transition rather than a clock. Revocation advances the trust version once and disables issuance; restoring eligibility does not restore an old grant. Changes to the control map require the same invalidation. Releasing an artifact is never an allowed operation here.

The model assumes correct identity verification, control mapping, grant-ID uniqueness and atomic grant consumption. It does not parse tokens, implement enrollment, attest hardware, model multiple simultaneous grants or prove a live service rejects compromised credentials. The four decisions stand for authorization only: grading quality, budget, review count, integration and release remain separate checks. Safety does not imply eventual progress.

### Replay identity

Use the [checked TLC JAR](#replay) from the checkout:

```sh
set -eu
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cp Identity.tla Identity.cfg "$work/"
cd "$work"
timeout 60s java -Xmx512m -cp "$TLA_JAR" tlc2.TLC -workers 1 -config Identity.cfg Identity.tla
```

Use a new disposable copy per fault. Require the named invariant violation and inspect the first unauthorized decision.

| Fault | Detector |
| --- | --- |
| In `Issue`, allow an exception to `Bound(s)` for one of `unknownDevice`, `prJob`, `foreignRepo` | `TrustedSource` at issue |
| In `Issue`, allow an exception to `Independent(s)` for `workerJob`, `secondLogin` or `workerApp` separately | `SeparateControllers` on grading, self-approval or recording intent |
| Omit `presenter = grant.login` | `BoundHolder` when the worker presents the grader’s grant |
| Omit `action = grant.operation` | `BoundWrite` on an elevated operation |
| Omit `scope = "bound"` | `BoundWrite` on a substituted target |
| Remove `grant.epoch = version` but retain `enabled` | `NoResurrection` after revoke and reinstate |
| Remove only the expiry check | `LiveAtUse` |
| Remove only the spent check | `SingleUse` |

In separate copies add `NotReached == ~(predicate)` before the final separator and `INVARIANT NotReached` to the configuration. Require a counterexample per predicate:

- `Len(log) = 4 /\ version = 1` — independent decisions reach intent with no revocation.
- `grant.login = "reviewer" /\ ~used /\ ~enabled` — revocation can win before a queued approval.
- `grant.login = "reviewer" /\ enabled /\ grant.epoch < version /\ ~used` — the old grant can be presented after reinstatement.
- `Len(log) = 4 /\ last.epoch = 2 /\ last.issued.epoch = 2` — a freshly authorized operation can still finish.
- `Len(log) = 1 /\ ~enabled /\ last.epoch = 1` — revocation after a committed submission preserves the original record.

## Scheduler

[Scheduler.tla](Scheduler.tla) · [Scheduler.cfg](Scheduler.cfg) · [dispatch decisions and worked example](scheduler.md)

This exercise checks a fixed, prevalidated batch. `Ready` filters by dependency, exclusivity, concurrent capacity and cumulative allowance. A free worker claims the lowest-ranked number still eligible. `Claim` represents one conditional reservation and successful start; two stale readers cannot both act on an earlier view. `Expire` invalidates a ticket, `Stopped` confirms termination and `Accept` represents termination plus the approved downstream prerequisite. Older epoch numbers remain possible inputs to `Accept`.

**Bounds.** Two interchangeable workers, four packets in three repositories, one shared output, one dependency, three slots, seven charge units and at most two attempts per packet. `Occupants` counts owners independently of the dispatcher's availability filter. `Conserved` reconstructs the debit from all issued epochs. The model does not establish correctness of a real lock, scheduler index, machine identity, changing graph, metering or supervisor. The separate [recovery](#recovery), [ledger](#ledger) and [identity](#identity) exercises cover other boundaries; this is not a composition proof.

**Progress.** The default configuration checks deadlocks and two temporal properties. Under weak fairness of a non-stuttering scheduler step, `Settles` requires eventual quiescence, even when leases expire. `HealthyCompletes` requires every packet to finish in the no-loss case. A successful batch and a batch blocked on budget or attempts are different quiescent outcomes. The batch is finite and each retry consumes a bounded attempt. Fairness excludes waiting forever when a step remains possible, including an outstanding stop confirmation. A real unavailable supervisor can prevent progress indefinitely; the safe response is to keep the reservation.

### Replay scheduling

Use the [checked JAR](#replay) from the checkout root:

```sh
set -eu
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cp Scheduler.tla Scheduler.cfg "$work/"
cd "$work"
timeout 60s java -Xmx512m -cp "$TLA_JAR" tlc2.TLC -workers 1 -config Scheduler.cfg Scheduler.tla
```

In disposable copies make one change at a time. Require the indicated counterexample, not merely a nonzero status.

| Fault | Detector |
| --- | --- |
| Select the worker from `Workers` instead of `Available` | `Exclusive` |
| Remove the prerequisite test from `Fits` | `Precedence` |
| Remove A from packet 3’s keys, or remove the output key from packet 4 separately | `Disjoint` |
| Count only active jobs in `Held` | `Exclusive` or `Disjoint` before stop confirmation |
| Drop the slot test or the remaining-budget test separately | `WithinCapacity` or `Conserved`, respectively |
| Omit the attempt limit or the epoch comparison in `Accept` separately | `Fenced` |
| Remove the fairness conjunct | Temporal counterexample: indefinite stuttering before completion |

For reachability, insert `NotReached == ~(predicate)` before the final separator and `INVARIANT NotReached` in a temporary configuration, one case per copy. Require traces reaching:

- `Held = {1,4} /\ charged = 2` — independent work passes two blocked higher ranks.
- `Held = {2,4} /\ Complete = {1}` — an accepted prerequisite unblocks a consumer while another job runs.
- `phase[1] = "draining" /\ phase[4] = "active"` — a disconnected worker retains resources without freezing everything.
- `Complete = Packets /\ expired[1] = 1 /\ accepted[1] = 2 /\ charged = Budget` — a replacement finishes within the allowance.
- `Quiescent /\ epoch[1] = Limit /\ phase[1] = "waiting" /\ epoch[2] = 0` — an exhausted prerequisite blocks its dependent.
- `Quiescent /\ Complete = {1,2,4} /\ expired[2] = 1 /\ accepted[2] = 2 /\ charged = 6` — the higher-ranked retry succeeds, leaving one unit for a two-unit packet. Quiescence does not mean the batch succeeded.

### Interrupted handoff

[Handoff.tla](Handoff.tla) · [Handoff.cfg](Handoff.cfg) · [shutdown contract](scheduler.md#what-counts-as-stopped)

The scheduler collapses reservation and launch. This separate safety exercise splits them for one slot and two epochs. The first machine can disappear before ticket issuance, after ticket issuance, with an admitted order in flight or after the process starts. Its replacement has no local notices. The authority can fence while both clients are offline. Orders, old launch observations and stop confirmations remain available out of order. An admitted but undelivered order can start while draining, until the supervisor seals the epoch. A notice abstracts availability of the corresponding candidate for submission; it does not prove acceptance.

Run the scheduling replay above with `Handoff` substituted for `Scheduler` in the filenames. Each single fault must violate the indicated invariant:

| Fault | Detector |
| --- | --- |
| Remove the ticket test in `Admit` | `Ticketed` |
| Remove the start counter guard in `Deliver` | `LaunchOnce` |
| Permit `Stop` before `Seal` | `StopIsFinal` |
| Ignore the seal in `Deliver` | `StopIsFinal` when a delayed order starts after its stop receipt |
| Remove epoch equality in `Release` | `NoEarlyReuse` on an earlier stop receipt |
| Remove epoch equality in `Submit` | `SubmittedCurrent` on a stale result |

Use separate negated reachability probes as above. Require a trace for `host = "second" /\ epoch = 2 /\ submitted = 2 /\ pool = "free"` with `lostAt` fixed in turn to `"reservation"`, `"ticket"`, `"inFlight"` and `"started"` in the first epoch. Also check `lostAt = "started" /\ host = "second" /\ submitted = 1 /\ starts[1] = 1`: a lost reply can be reconciled without a replacement run. `late /\ host = "offline" /\ lostAt = "inFlight" /\ epoch \in running` shows a process starting **after** fencing but before the seal.

No progress assumption forces the supervisor to answer. Supervisor state is durable and a stop attestation is trusted. The model does not implement the runner, prove physical termination or establish refinement of the scheduler.

## Runner

[Runner.tla](Runner.tla) · [Runner.cfg](Runner.cfg) · [execution contract](runner.md)

Model one reserved attempt, its leader and one independently living descendant. A missing source, closure, network boundary or resource control prevents `Launch`. `Drain` seals admission; a running process can still fork. `Reap` represents confirmed termination, not a successful kill request. `Freeze` requires a sealed launch path and an empty tree. `Collect` classifies an output set and `Retire` requires a recorded disposition. A valid observation is not a scientific pass.

The bounded state space varies one missing launch prerequisite, completion or interruption, child lifetime and eight output classes. The model assumes faithful host observations, durable sealing and immutable frozen bytes. It does not implement path resolution, prove actual isolation, measure elapsed time or guarantee eventual termination. Stuttering permits a permanently quarantined slot. The [handoff exercise](#interrupted-handoff) separately explores delayed launch orders.

### Replay the runner

Use the [checked JAR](#replay) from the checkout root:

```sh
set -eu
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cp Runner.tla Runner.cfg "$work/"
cd "$work"
timeout 60s java -Xmx512m -cp "$TLA_JAR" tlc2.TLC -workers 1 -config Runner.cfg Runner.tla
```

Use fresh disposable copies for individual faults. Require the indicated invariant violation:

| Fault | Detector |
| --- | --- |
| Remove any one required control from the `Launch` comparison | `Isolated` |
| Allow `Freeze` after leader exit without testing the child | `Quiet` |
| Allow `Freeze` with a live leader but no child | `Quiet` |
| Accept an output kind other than `regular`, ignore the leader status or ignore the failure reason | `Admissible` |
| Allow `Retire` directly from `frozen` | `Accounted` |

For each witness below add `NotReached == ~(predicate)` before the final separator and `INVARIANT NotReached` in a disposable configuration. Require a counterexample for each.

- `phase = "draining" /\ leader = "ok" /\ child` — a zero exit need not mean the slot is empty.
- `phase = "retired" /\ outcome = "observation"` — the happy path reaches collection and teardown.
- `phase = "retired" /\ failure = "forced" /\ leader = "ok" /\ sample = "regular" /\ outcome = "quarantine"` — a valid-looking file cannot hide forced cleanup.
- `phase = "retired" /\ failure = "oom" /\ leader = "ok" /\ outcome = "quarantine"` — a resource failure overrides a successful exit.
- `phase = "retired" /\ leader = "absent" /\ controls # Required /\ outcome = "quarantine"` — missing controls can end safely without executing candidate bytes.

## Evaluation

[Decision procedure](evaluation.md) · [Evaluation.tla](Evaluation.tla) · [Evaluation.cfg](Evaluation.cfg) · [Cost.lean](Cost.lean) · [diagnostic schema](diagnostic.schema.json)

`Evaluation` extends [Evidence](#evidence-reconciliation) directly. It runs `Check` once, not `Reopen`. Cross the clean bundle with 15 protected observations and exercise each other bundle with clean additional observations. Four commission states distinguish permission, manual review, exhausted allowance and a repeated failure. One decision can be superseded before or after grading, offer or claim. Old findings stay visible; consuming them after replacement is forbidden. No fairness assumption forces evaluation or dispatch.

`ExactDiagnosis` checks a separately written result table. `SafeAcceptance` checks current eligibility. `Targeted` limits repair proposals to the implementation cases. `Authorized` checks commission and charge count; the action property `NoLateClaim` forbids a new debit after supersession without erasing legitimate historical debits. `FirstDecision` is inherited. The model abstracts the observation methods, issuance, storage and reproduction as trusted inputs and one atomic charge. It does not establish ledger atomicity, refinement of the scheduler, schema parsing, a real regression or repair convergence.

### Replay evaluation

Use the [checked JAR](#replay), and Lean 4.36.0 (Linux x86-64 [archive](https://github.com/leanprover/lean4/releases/download/v4.36.0/lean-4.36.0-linux.tar.zst), SHA-256 `2b7ab1ed8b92d2e6abfaf41344823b510064dbc9c0260cac73eb496ab2dea6eb`). Set `LEAN` to the absolute path of the verified `bin/lean`.

```sh
set -eu
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cp Evidence.tla Evidence.cfg Evaluation.tla Evaluation.cfg Cost.lean "$work/"
cd "$work"
for model in Evidence Evaluation; do
  timeout 60s java -Xmx512m -cp "$TLA_JAR" tlc2.TLC -workers 1 -config "$model.cfg" "$model.tla"
done
env -u LEAN_PATH -u LEAN_SRC_PATH "$LEAN" -DwarningAsError=true Cost.lean
```

Require completed searches and inspect the axiom reports for all three theorems. Permit only Lean's ordinary `propext`, `Quot.sound` and `Classical.choice` here; reject `sorryAx`, additional axioms and a changed statement. The proof covers natural-number bounds at all sizes, not extraction or machine arithmetic. TLC exercises only valid intervals with baseline 100 and allowance 5; the mapping between the two is reviewed, not proved.

Run these faults individually in fresh copies. Require the named violation, not a syntax error or missing state.

| Change in `Evaluation.tla` | Detector |
| --- | --- |
| Change `<=` to `<` in the upper bound test, or decide from the lower bound alone | `ExactDiagnosis` |
| Let `fasterWrong` reach `Cost`, or ignore `mixed` in the reference check | `ExactDiagnosis` |
| Drop the generation check in `Eligible` | `SafeAcceptance` |
| Include `uncertain` among repair offers | `Targeted` |
| Remove the commission check or the zero-claims check in `Claim` | `Authorized` |
| Remove only the generation check in `Claim` | `NoLateClaim` |

Check reachability separately: append `NotReached == ~(predicate)` before the module separator and `INVARIANT NotReached` to the configuration. Require a counterexample for each predicate:

- `Eligible /\ challenge = "boundary"`
- `code = "invalid_reference" /\ challenge = "mixed"`
- `code = "divergence" /\ challenge = "fasterWrong" /\ claims = 1`
- `code = "regression" /\ claims = 1 /\ generation = 2`
- `offered /\ generation = 2 /\ claims = 0`
- `policy = "exhausted" /\ offered /\ claims = 0`

### Independent cost and finding exercises

For a small differential test enumerate `b ∈ 0..5`, `a ∈ {0,5,50,100}`, `l,h ∈ 0..10` before generating larger cases. An independent integer oracle rejects invalid bounds and zero baselines, then computes `cap = b + floor(a × b / 100)` and checks each endpoint against `cap`. Compare its disposition to **Lean's** `classify`. Generate ties, one-unit misses, inverted bounds and intervals crossing the cap at large widths. Pin the generation stream and retain concrete failures. Change the Lean upper test to classify by the lower endpoint: `within_bound` must fail, and the differential checker must reject `(100,5,104,106)` as a false pass independently of the proof.

Validate the [example finding](evaluation.md#machine-readable-finding) against Draft 2020-12. Reject omitted keys, negative positions, oversized identifiers, unrecognized results, paths, executable instructions and a grant disguised as a finding. A stale but well-formed locator is a distinct control: the schema can accept it, the authoritative decision lookup must not.

## Orchestration

[Agent contract](orchestration.md) · [Orchestration.tla](Orchestration.tla) · [configuration](Orchestration.cfg) · [Policy.lean](Policy.lean)

One implementation precedes a verifier and a reviewer who can run concurrently. A worker alias must not judge its own candidate. One examiner qualifies for either judging role but not both on the same subject. Both a matching graph-backed input and direct pinned source are valid; an unresolved stale input is not. A protected owner may adopt one independently qualified addition when no role is running. All three roles must start afresh under the new generation, even when the old approval arrives late. Eligibility is not integration.

The exercise deliberately checks the last atomic debit even for plans too tight for normal preflight. One full round costs `(4,4,5)` in token, compute and money units. Three cases limit only one dimension to one less than that; the fourth allows two full rounds. `Balanced` independently recounts starts across both generations. It does not verify billing, price conversion, minimum mandatory reserves or provider enforcement. The [scheduler](#scheduler) separately exercises resource collisions, expiry and retries. No progress, identity verification, model competence or truth of a context label is inferred here.

`good` passes both checks. `hiddenFault` fails the incumbent but fools `overfit`, despite that proposal passing its finite controls. `newFault` passes the incumbent but is rejected by `tighter`. `failedControls` may not be adopted. These are synthetic predicates. `Policy.lean` separately proves that any finite list of additions preserves every incumbent requirement on the **same** subject, and characterizes acceptance in both directions. It assumes the incumbent, evidence and added predicates are fixed. No theorem identifies a deployed grader with those predicates.

### Replay orchestration

Use the verified [TLC tools](#replay) and [Lean binary](#replay-evaluation) from the checkout root.

```sh
set -eu
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cp Orchestration.tla Orchestration.cfg Policy.lean "$work/"
cd "$work"
timeout 60s java -Xmx512m -cp "$TLA_JAR" tlc2.TLC -workers 1 -config Orchestration.cfg Orchestration.tla
env -u LEAN_PATH -u LEAN_SRC_PATH "$LEAN" -DwarningAsError=true Policy.lean
```

Require all six invariants and inspect both theorem statements and axiom reports. In a fresh copy replace `accepts base rest x ∧ gate x` by `gate x` in the recursive definition; `preserves` must no longer check. Reject unrelated build failures.

| Single fault in the model | Expected violation |
| --- | --- |
| Compare raw actor names instead of controllers, or allow the same examiner twice | `Separated` |
| Drop the build prerequisite or admit stale context | `ReadyInputs` |
| Skip one resource dimension at admission, or reset the charge on adoption | `Balanced` |
| Permit the worker to adopt, or admit a proposal that failed controls | `Protected` |
| Retain eligibility across adoption, accept a stale generation, or decide before review | `Current` |
| Ignore the incumbent on adoption of `overfit`, or bypass the tighter check | `NoWeaker` |

To test reachability add `NotReached == ~(predicate)` before the final separator and `INVARIANT NotReached` in a fresh configuration for each predicate. Require the indicated witness, not just a nonzero exit.

- `Live = {"verify","review"} /\ source["verify"] = "direct" /\ source["review"] = "pinned"`
- `eligible /\ selected["review"] = "examiner" /\ selected["verify"] = "alternate"`
- `generation = 2 /\ prior = Roles /\ eligible /\ charged = Limit`
- `active = "overfit" /\ sample = "hiddenFault" /\ done = Roles /\ ~eligible`
- `active = "tighter" /\ sample = "newFault" /\ done = Roles /\ ~eligible`
- `generation = 2 /\ prior = Roles /\ done = {} /\ ~eligible`

## Repair rehearsal

[Readiness decision](readiness.md) · [Rehearsal.tla](Rehearsal.tla) · [Rehearsal.cfg](Rehearsal.cfg)

One root commission, one worker and a different evaluator, at most two submissions, one repair debit, two provider states and one possible base movement after review. `Commission` stands for an independent owner decision, not a GitHub label. `Sign` represents an independent review receipt. The scenario uses the existing synthetic cost intervals, a valid evidence bundle and a regular or partial runner output. The current submission may receive a code review despite a cost failure. `Merge` is an abstract conditional transition, not a GitHub API call.

`Components` checks every same-turn transition against `Delivery.Next`, `Runner.Next` and `Evaluation.Advance` (which uses `Evidence.Check`), allowing stutters. `Repair` alone creates fresh instances. The outer invariants check the charge, earlier failure, report and review binding, retirement and final decision. `DriftFence` also rules out a new debit or restart after a base change. Interruptions within an attempt are covered separately by [recovery](#recovery). No fairness requirement forces work to finish.

### Replay the repair

Use the [checked JAR](#replay) and run from the checkout root:

```sh
set -eu
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cp Delivery.tla Evidence.tla Evaluation.tla Runner.tla Rehearsal.tla Rehearsal.cfg "$work/"
cd "$work"
timeout 60s java -Xmx512m -cp "$TLA_JAR" tlc2.TLC -workers 1 -config Rehearsal.cfg Rehearsal.tla
```

Require a complete search. Inject one fault in a disposable `Rehearsal.tla` at a time, retaining the component modules unchanged:

| Fault | Detector |
| --- | --- |
| Remove authorization from `Prepare` | `Commissioned` |
| Carry the old runner seal into the new instance | `FreshStart` |
| Ignore the output disposition or allow grading just before retirement | `Collected` |
| Restart before a paid claim or forget the debit at restart | `Paid` |
| Accept reports by local submission alone, or map a regression to a passing cost | `BoundReport` |
| Accept reviews by local submission alone | `BoundReview` |
| Ignore provider status or base movement at integration | `Admitted` |
| Charge after the base has moved | `DriftFence` |

For each witness add `NotReached == ~(predicate)` before the final module separator and `INVARIANT NotReached` to a fresh configuration. Inspect the counterexample, not just the exit code.

- `stage = "merged" /\ Cardinality(reviews) = 2 /\ Cardinality(reports) = 2 /\ debit = 1` — slow submission reviewed, repaired at the inclusive bound, independently checked and reviewed again.
- `turn = 1 /\ policy = "manual" /\ offered /\ debit = 0` — an offer without authority.
- `turn = 2 /\ stage = "reviewed" /\ perf = "fail" /\ offered` — regression persists; the root budget cannot reset.
- `turn = 2 /\ sandbox = "retired" /\ outcome = "quarantine" /\ code = "pending"` — incomplete repair output.
- `turn = 2 /\ stage = "reviewed" /\ perf = "pass" /\ provider = "missing"` — a local pass is not a provider receipt.
- `turn = 2 /\ stage = "reviewed" /\ perf = "pass" /\ baseMoved` — reviewed repaired candidate, obsolete base.
