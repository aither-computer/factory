# Dispatcher and scheduler

**Decision for rehearsal:** let an authenticated agent ask for work. The scheduler ranks eligible packets. The dispatcher conditionally reserves one, and the owning project decides whether to issue a ticket. An issue, notification or queue position never authorizes a write. This is a design, not a running service or permission to begin product work.

## From discovery to a ticket

1. **Commission.** An owner admits a finite set of versioned packets under the project’s [qualification gates](qualification.md). Record the issue, immutable project and capability IDs, dependencies and required outcomes, approved input closure, eligible role and runner class, write keys, cost ceilings, priority, deadline and retry limit. Reject unknown references, duplicate IDs, cycles and individually impossible resource requests before admitting the batch. A jointly verified group is one explicitly reviewed packet, not a cycle to dispatch.
2. **Discover.** GitHub provides the reviewed locator, issues and [witnessed history](ledger.md#bring-up-a-replacement-machine). An enrolled agent presents its live identity, capabilities and last observed ledger position. Return only visible packets, their blockers, next authorized action and observation position. A cursor accelerates discovery; it is never a freshness guarantee. On a gap, rebuild from a verified checkpoint. No valid authority means read-only recovery.
3. **Select.** Exclude packets without current prerequisites, independent principals, compatible compute, unencumbered write keys or enough remaining budget. Order the rest by owner-set priority, then admission sequence, then full packet ID. Pick the first that fits this agent; do not stall a smaller independent job behind an unusable one. Preserve admission order across retries. Do not promise starvation freedom under continuous arrivals.
4. **Reserve.** Under the scheduling authority’s [conditional append](ledger.md#append-and-acknowledge), recompute eligibility and rank against current state. Atomically reserve the worker slot, all keys and capacity, debit the attempt ceiling and record the operation ID, predecessor, epoch and deadline. No partial acquisition. A stale loser must rediscover. A lost reply is a receipt lookup, not a second charge.
5. **Authorize and run.** Require the project’s [independent authorization](identity.md) for the exact reservation, subject and session before starting. Confirm the reservation is still active. Launch at most once per reservation on an isolated, metered runner. On an ambiguous launch, reconcile the runner operation ID rather than starting again. The worker may submit an immutable candidate, never approve its own dependency or mark itself complete.

```mermaid
stateDiagram-v2
    [*] --> Waiting: admitted
    Waiting --> Reserved: conditional claim and debit
    Reserved --> Active: project ticket and confirmed launch
    Reserved --> Draining: denied, expired or uncertain launch
    Active --> Draining: expiry, revocation or cancellation
    Active --> Submitted: fenced submission and confirmed stop
    Submitted --> Accepted: required independent decision
    Submitted --> Blocked: failed or invalidated
    Draining --> Waiting: stop confirmed and retry allowed
    Draining --> Blocked: stop confirmed but no retry
    Accepted --> [*]
```

## Dependencies and overlapping repositories

A dependency names an immutable upstream outcome, not the current contents of a branch. The downstream owner specifies which fact is required: for example, an independently accepted contract revision or an integrated artifact with a known digest. `Submitted`, a closed issue and a green job on a different revision do not count. Recheck on reservation, start, submission and integration. A withdrawal or input change blocks the transitive dependents, fences active attempts and invokes [evidence invalidation](evidence.md#reuse-drill). Preserve history. Never silently substitute a newer prerequisite.

Reserve the whole repository for candidate writes initially. Include shared mutable outputs, generators, policy and deployment targets under canonical resource IDs, even when the source repositories differ. Independent reads of pinned immutable inputs need no exclusive reservation. Unknown aliases or hidden writers block scheduling. Split multi-repository edits into project-owned packets joined by explicit dependencies; a scheduler cannot promise an atomic cross-repository merge.

**One authority per shared pool.** A single project can use its own ledger row. If projects share a worker pool, quota or output, reserve all contested keys under one designated scheduling ledger, with its own project identity and sequencing row. Do not perform independent check-then-write calls in each consumer. The reservation is necessary but cannot grant the consumer’s ticket. Do not hold one project’s database lock while asking another project for authorization. If either side becomes unavailable between those steps, keep the reservation charged and occupied until reconciliation. An old project ticket cannot launch or publish after the reservation is fenced. A consumer unable to enforce both checks must stay manual. Disjoint authorities may run in parallel only with disjoint resources and preallocated budgets.

## Two different limits

| Limit | At claim | At completion or loss |
| --- | --- | --- |
| Concurrent capacity | Reserve the full vector of worker slots, CPU, memory, GPU class and scratch space. | Free only on trusted proof of termination or non-launch. |
| Cumulative allowance | Debit worst-case compute, elapsed time, cost and attempt count against the approved envelope. | No automatic refund for expiry, failure or a lost response. Record measured use separately. |

Use integer units and enforce every dimension independently. Reject an unbounded job; cap runtime and egress at the runner, not by trusting a worker’s report. Partition project allowances before sharing a pool. Do not create extra budget by restarting, moving hosts, renewing a lease or retrying an operation ID. A retry needs both a fresh epoch and remaining budget. Budget changes require a separately recorded owner decision.

**A lease is not a process monitor.** On missed renewal, the authority fences the old epoch immediately. Keep its worker, keys and capacity in `Draining` until the trusted supervisor confirms the old process cannot write or consume more resources. If that cannot be established, quarantine the affected resources and escalate; other disjoint work can proceed. A successor starts from the last durable checkpoint, never a local stash. Late reports may be retained for diagnosis only. Reconcile submitted candidates and pending provider effects instead of rerunning completed work.

### What counts as stopped?

An empty process list is not enough. The launch may have been admitted just before expiry and still be in transit. Distinguish **admission** (authorize an exact operation once) from **delivery** (a runner receives the previously admitted order). Expiry prevents new admissions and submissions. A prior admission may still consume its reserved resources during shutdown, never acquire new authority.

1. The supervisor first seals the reservation ID and epoch against all future deliveries. The seal must survive a restart and outlive possible message replay. A new supervisor unable to verify that record must refuse the old order.
2. Stop and account for all executions, including descendants. Only after the seal and confirmed termination may the supervisor attest a stop, including the case where no process ever started.
3. Release only against a trusted confirmation naming that pool, reservation, epoch and runner. A stop for another epoch cannot return this slot. A missing launch reply calls for read-only reconciliation, not a new launch ID.

The [handoff drill](models.md#interrupted-handoff) splits these steps. Runners without durable admission deduplication and a way to stop delayed deliveries cannot support automatic reuse.

The [runner contract](runner.md) defines the execution boundary behind the supervisor’s stop receipt. Closing a launch, observing an empty process tree, freezing outputs and returning a clean slot are separate decisions.

A [repair proposal](evaluation.md#automatic-repair-without-self-approval) is not a new commission. Check the originating decision and the root assignment’s cumulative allowance before issuing a ticket. A superseded diagnosis, duplicate request or change of machine cannot grant another repair.

## Worked dispatch

The [model](models.md#scheduler) uses four synthetic packets, two workers, three concurrent slots and seven cumulative units. The numbers are the priority order. One attempt costs as many units as it reserves in slots for this exercise only.

| Rank | Repository | Needs | Additional write key | Units |
| --- | --- | --- | --- | ---: |
| 1 | A | — | — | 1 |
| 2 | B | Accepted 1 | — | 2 |
| 3 | A | — | shared output | 2 |
| 4 | C | — | shared output | 1 |

After 1 starts, 2 lacks its prerequisite and 3 overlaps A. The second worker can take 4. If 1 finishes first, 2 can run beside 4. Even with A free, 3 must wait for 4’s output lock. All four cost six units without loss. If 2 loses its first attempt, its retry still outranks 3. After 1, both attempts at 2 and one run of 4, only one unit remains. Packet 3 needs two. Report the budget block to its owner, not a successful batch. If completing the entire batch is mandatory, require a separate retry allowance before admission.

Start with a deterministic scan over ready packets and indexed dependency counts and resource owners. Compare it with a full replay before introducing a distributed queue. Measure discovery-to-start latency, contested claim rate, blocked time by reason, reservation waste, drain duration and useful completions per charged unit. Before unattended use, demonstrate a real fenced runner shutdown, out-of-order event delivery and loss between reservation and project ticket issuance. The bounded model assumes these provider boundaries; it does not implement them.
