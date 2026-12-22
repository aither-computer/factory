# Durable Factory ledger

**Decision for a first hosted rehearsal:** use one Postgres primary on Neon to order decisions, and a separately protected GitHub ref to publish a replayable record. Postgres decides which request won. GitHub witnesses the published prefix; it is never a second writer or automatic failover. This is a design, not a provisioned database. Manual projects still need neither service to study the protocol.

## Why not just a branch?

| Requirement | Protected Git ref | Postgres on Neon |
| --- | --- | --- |
| Two machines act on the same old state | One direct child per append, conditional on the exact old OID. Reject the loser. Never auto-rebase a decision. | Lock the existing project row and compare the expected predecessor. Re-evaluate after waiting. |
| Who may approve what? | Ref permissions alone cannot distinguish an evidence report from a grant. A trusted committer must validate every transition and parent. | Separate principals, restricted entry points and constraints can enforce the transition under the same lock. |
| Resume a lost operation | Locate its immutable record in the accepted history, not a dangling commit. | Indexed lookup by project and operation ID, even after the head advances. |
| Operational cost | No new database, but a hot ref serializes pushes; recovery requires replay or a verified index. | Extra trust domain, connection management, restore drills and subscription cost. No permanent dispatcher required. |

Git alone is viable for a low-volume, single-integrator project. GitHub’s [createCommitOnBranch](https://docs.github.com/en/graphql/reference/mutations#createcommitonbranch) takes `expectedHeadOid`; a [fast-forward ref update](https://docs.github.com/en/rest/git/refs#update-a-reference) alone does not enforce a single valid event. For parallel work across projects, prefer explicit transactional checks over building a trusted Git writer plus a second query engine. **One sequencing row per project** initially, not per issue: overlapping write sets must compete. No cross-project transaction is assumed.

## What survives a machine

The bootstrap locator belongs in reviewed project configuration on GitHub: project and repository IDs, schema and policy revisions, authority identity and incarnation, recovery ref and trusted genesis, role owners and instructions for requesting access. Never store a database URI containing credentials, token, private input or arbitrary worker output there. The minimum replay record must be safe for its audience. Use a private recovery repository if the event metadata itself is restricted.

An accepted event binds the project and ledger incarnation, contiguous sequence, predecessor identity, schema version, packet and policy revisions, event kind, authenticated issuer, authority timestamp, stable operation ID, canonical request body and durable result. A client supplies the ID and expected predecessor; it does not choose its role, time or sequence. Compare the entire versioned request, including principal and expected predecessor, on replay. Keep [typed, full object identities](evidence.md#what-to-bind), not short SHAs. Store large evidence separately under retention controls; an inaccessible required artifact blocks reuse.

| Event family | Who decides | What replay must recover |
| --- | --- | --- |
| Assign, renew, revoke, expire, submit | Assignment authority | Exclusive scope, epoch, principal and session, base, lease deadline, immutable candidate and consumed budget |
| Start, interrupt, replace inputs | Authorized coordinator | Generation, attempt, subject, superseded decisions, remaining budget and blocker |
| Observe, grade, measure | Independent protected evaluator | Case IDs, artifact references, dispositions and performance against pinned limits, including failures |
| Approve, withdraw | Required reviewer for that decision | Exact subject and attempt, decision scope, expiry and reason |
| Record intent, reconcile | Integrator | Frozen [provider intent](protocol.md#github-after-a-lost-response), operation identity, observed result or unresolved status; never implied release authority |
| Grant release, observe publication | Separate release authority | Integrated revision, artifact, registry, version, grant and independently observed result |

Replay in sequence, not wall-clock or webhook order. Reject unknown versions, gaps, conflicting IDs, invalid issuers and illegal transitions. Corrections are new events, never edits. Derive the current owner, epoch, outstanding obligations, blocked reason and next permitted action. Recheck time-sensitive facts against the live authority. An old successful receipt is historical, not permission to repeat its effect.

## Append and acknowledge

1. [Authenticate and resolve the controlling principal](identity.md). In one short [Read Committed transaction](https://www.postgresql.org/docs/current/transaction-iso.html), lock the pre-created project row with `SELECT … FOR UPDATE`. Missing project, wrong incarnation or unavailable authority: stop. Serialize project grants, revocations and all mutations on this record. Recheck current read access before any receipt lookup.
2. **After the lock**, look up `(project, operation ID)` in a new statement. Identical request: return the original event and outcome without a new charge. Different body or issuer: reject. Do this before comparing the current tip. A lost acknowledgement can be retried by the same authorized principal on another machine.
3. For a new request, check expected incarnation, sequence **and** predecessor identity, current authorization, [lease and attempt rules](protocol.md#assignment-and-recovery), exact inputs, budget and allowed transition. Use authority time sampled after waiting. A stale proposal must be reconsidered, not silently rebased. A revised proposal has a new ID.
4. [Validate and consume the single-use grant](identity.md#one-grant-one-write), insert the event and its receipt, update the derived project state and advance the head in that transaction. Require unique `(project, operation ID)` and `(project, incarnation, sequence)`. Allocate the next position from the locked row, not a nontransactional sequence. Roll back all parts on error. Expose success only after commit. A disconnected caller cannot infer rollback; query by operation ID before any retry.
5. A separate publisher validates committed events and exports the next contiguous prefix by expected ref OID. On a lost push response, read the accepted tip and compare exact content before advancing. An interrupted export leaves backlog, not an alternate history. No GitHub or network calls under the database lock.

```mermaid
sequenceDiagram
    participant A as Machine A
    participant P as Postgres
    participant B as Machine B
    participant G as Protected GitHub ref
    A->>P: Append X after 8
    B->>P: Append Y after 8
    P->>P: Commit X at 9 with receipt
    Note over A: Disconnect before reply
    P-->>B: Stale predecessor, no Y
    B->>P: Recover X by ID and body
    P-->>B: Existing receipt 9
    Note over B,G: GitHub still at 8, hold external work
    P-->>G: Independent publisher exports 9
    B->>G: Check published history against live tip
```

Publishing is not one atomic transaction with Postgres. **Hold external actions until the exact intent is independently witnessed and still current.** Never turn a pending intent into an automatic resend. Even an aligned ledger cannot guarantee a GitHub merge used the right policy: follow the [provider boundary](protocol.md#github-after-a-lost-response). The ledger does not authorize unattended integration.

## Bring up a replacement machine

1. Start from the reviewed locator and pinned genesis. Independently obtain read-only access. Validate the recovery ref, single-parent history, authorized publisher, sequence, full predecessor links and event bodies. Rebuild the project from the published prefix. GitHub alone answers **last witnessed state**, not whether a later write exists.
2. Read a consistent cut of the live primary, including project head and relevant events. Verify the project, incarnation and protected endpoint identity. Check a trusted checkpoint plus its suffix, or replay from genesis. Compare the same positions, not just counts. Re-read changing tips before classifying divergence. A cached projection is disposable.
3. Equal verified histories permit read-side recovery. Look up ambiguous operations by ID and original body. Recheck ownership and all current preconditions inside the next transaction. If Postgres is ahead and the prefix is intact, independently validate and export the missing suffix before resuming external work. If GitHub is ahead, either side diverges, or either authority is unavailable, stop writes for recovery and involve the owners. No automatic repair from the shorter side.
4. Treat any restore, clone, endpoint swap or uncertain control-plane history as quarantine, even if the visible prefixes agree. Fence old writers and disable dispatch. Preserve both histories, investigate the unexported interval and reconcile outstanding effects against providers. Only the owners may designate the new primary under a **new incarnation**, with a witnessed recovery decision and fresh grants. Never reuse old tickets or reset spent budget based on a backup.

**Trust limit:** a privileged rewrite of an unwitnessed suffix can be indistinguishable from a write that never happened. A matching mirror does not solve this. The design assumes a trusted live primary, separate control of GitHub publication and recovery, and independent notice of restores. Simultaneous compromise of both authorities is out of scope. Do not claim immutable storage from append permissions alone.

## Neon rehearsal boundary

- Use a dedicated project, isolated non-production data and one named primary. [Protect the branch](https://neon.com/docs/guides/protected-branches) before durable use. Protected branches can still be restored; a hostname alone does not identify a history. Keep clones disconnected from all dispatch and publication credentials.
- Use narrowly granted [SQL-created roles](https://neon.com/docs/manage/roles), not default administrator roles. Separate offline ownership, authorized appenders, read-only recovery and the publisher. No table mutation, DDL, arbitrary grants or trusted credentials for candidate jobs. Scope access by project and event family. For a [privileged append function](https://www.postgresql.org/docs/current/sql-createfunction.html#SQL-CREATEFUNCTION-SECURITY), constrain its owner and search path, revoke public execution at creation and derive identity from the authenticated session, not request fields.
- Use [transaction pooling](https://neon.com/docs/connect/connection-pooling) for bounded appends, not session locks or session settings. Use a separate direct maintenance connection. Require verified TLS and inject secrets only into trusted contexts. A compute wake-up, timeout or dropped connection is not a verdict.
- Before cutover, measure lock wait and append latency under same-project contention versus independent projects, cold versus warm connection cost, replay time, exported bytes and maximum witness lag. Exercise two real roles, a disconnected commit, a delayed publisher and a restore with no production effects. No live deployment is implied by the [bounded checks](models.md#ledger).
