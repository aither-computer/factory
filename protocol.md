# A portable decision protocol

The unit of work is one observable promise, called a **capability**. “Implement a scheduler” is not one. “Every accepted finite acyclic plan finishes with the same answer as a sequential interpretation, assuming each step terminates” can be. Specify failure and progress as carefully as success.

## Two different kinds of progress

A factory can become good at judging work while the product is still being specified. Keep qualification of the judge separate from admission of a product. Use [the staged criteria](qualification.md) and pin the project’s own stricter admission conditions.

```mermaid
flowchart LR
    A[Manual qualification] --> B[Commission one internal tool]
    B --> C[Independent negative controls]
    C --> D[Protected delivery rehearsal]
    D --> E[Factory accepted]
    S[Product scope and references] --> T[Contract and proof obligations accepted]
    E --> J{Both accepted?}
    T --> J
    J -->|Yes| H[Request specific product assignment]
    H -->|Owner authorizes| W[Begin that packet only]
```

## Authority, not agent names

| Decision | Accountable authority | Must not control |
| --- | --- | --- |
| Scope and differences | Maintainer and domain reviewer | Candidate results presented as independent facts |
| Assignment epoch and write set | Integrator | Scientific verdict by fiat |
| Implementation | Named worker within its ticket | Inputs, expected answers, grader, approval rules or credentials |
| Observations and verification | Protected harness and independent evaluator | Candidate edits, merge or publication |
| Integration | Authorized integrator after revalidation | Scientific waivers and release grants |
| Publication | Independently authorized release owner | Retroactive alteration of evaluation records |

A different chat is not a security boundary. Compare effective principals, permissions and controlled inputs. An evaluator whose binary, reference values or thresholds the worker can change is not independent. A grader change is a separate packet: review the old and new decisions on frozen positive and negative controls; never let it pass itself. If no independent authority is available, record the block.

## Lifecycle

```mermaid
stateDiagram-v2
    [*] --> Proposed
    Proposed --> Specified: owner accepts behavior
    Specified --> Evaluable: independent oracle and controls
    Evaluable --> Ready: dependencies and limits fixed
    Ready --> Claimed: issue exclusive ticket
    Claimed --> Ready: expire and fence writer
    Claimed --> Candidate: accept immutable submission
    Candidate --> Evaluating: protected checkout
    Evaluating --> Candidate: interrupted or stale job
    Evaluating --> Blocked: failed or insufficient evidence
    Evaluating --> Verified: all required obligations pass
    Verified --> Reviewed: required decisions recorded
    Reviewed --> Candidate: head or policy change
    Reviewed --> Merged: final conditional update
    Blocked --> Ready: owner approves a new attempt
    Merged --> Released: separate grant and artifact check
    Released --> [*]
```

This is a design, not a claim about GitHub. Reviews may arrive before all checks finish. `Reviewed` here means *eligible*; the [smaller model](models.md) also explores an approval arriving despite a performance failure. Earlier comments are retained even when they are not current approvals.

### Assignment and recovery

- Reserve `(project, write set)` exclusively, including overlapping paths, generated outputs and shared policy. Initially serialize by project. Grant a monotonically increasing epoch, session, base, time limit, permitted operations and attempts. Use the authority’s time, never the laptop clock. A label is a notification, not a lock.
- Renew, expire, revoke, transfer and accept a submission using a single authoritative conditional transition against the current record. Check issuer, session, epoch, expiry, write set and expected base in the same operation. Never reuse an epoch, even for the same principal. If that cannot be enforced, keep a single human integrator and disallow automatic dispatch.
- A published candidate is immutable. A lost response may be retried with the same operation ID and identical payload; return the original outcome, never charge twice. Conflicting payloads using that ID are errors. A submitted candidate no longer depends on the worker staying online.
- Keep a durable checkpoint: project and issue, assignment and stop time, full base/head and branch, packet revision, consumed budget, observed results or digests, blocker, next action and owner. A new machine checks the remote revisions and ownership before writing. A local stash, graph index or prompt is not a checkpoint. Never include credentials or restricted inputs.
- After an outage recover from the last durable transition. Quarantine incomplete work. Reconcile the effective merge or registry outcome before retrying an ambiguous write. Stale results may help diagnose a failure but cannot authorize a new operation.

A checkpoint needs **both** the generation of the frozen inputs and the evaluation attempt within that generation. Advance the generation even when reverting to a previously seen tree. For an interrupted, unaccepted evaluation, fence the old attempt before allocating the next, charge it to the same budget and stop on exhaustion. A disconnected laptop does not itself establish an interruption; the authority decides which transition won. Never restart a completed evaluation just to obtain a better verdict.

For a [cross-machine recovery](models.md#recovery), distinguish three cases:

| Durable observation | Next machine |
| --- | --- |
| Attempt fenced before a verdict was accepted | Restart only under the next permitted attempt. Do not relabel buffered results. |
| Verdict accepted, acknowledgement missing | Resume from that exact recorded verdict, including a failure. Preserve the review and cost bindings. |
| Integration sent, outcome unknown | Look up the operation ID and compare the full request. Return the recorded outcome on an exact match, reject a conflicting body. If the effect cannot be established, stop for reconciliation. |

The operation ID must survive the move. A provider without a way to establish the outcome cannot be made safe by writing a local receipt after the call.

### Evaluation and integration

Freeze the [subject and requirements](evidence.md) before executing anything. Fetch policy and grader from independently protected revisions. Run the candidate with bounded CPU, memory, time, output and disk on disposable infrastructure. No secrets, privileged checkouts, write tokens or shared writable caches. Treat outputs as hostile data. A trusted reader validates schema, size, origin, case coverage and subject identity before constructing a verdict. Do not execute a submitted report or restore its cache into a privileged job.

The integrator rechecks the exact head, base, proposed merge tree, required non-skipped statuses and their issuers, unresolved discussions, current approvals and evidence. Recompute on relevant changes. Use provider-side conditional integration against that subject; checking and then writing blindly is not equivalent. A head-only precondition cannot fence a moving base. Require an up-to-date protected base and merge queue or another demonstrated atomic equivalent. If unavailable, block unattended integration. Never give the evaluator authority to fix its own failing result.

A release grant is independent, single-purpose and bound to the actual integrated revision, reviewed artifact digest, registry, version and approver. Verify identity after publication. A new artifact or target requires a new decision. A merge alone can never transfer publishing authority.

### System boundary

The current collaboration system is GitHub issues and human integration. The protocol does **not** assume transactional issue comments, reliable delivery, continuous connectivity, honest candidate logs or an unbounded compute budget. A future implementation must identify the durable authority that actually enforces each transition and demonstrate fail-closed behavior when that authority is unavailable.
