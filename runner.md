# Execution sandbox and runner supervisor

**Decision:** the supervisor owns the reservation, execution boundary and evidence channel. Candidate code owns only a disposable working directory. Exiting successfully is not proof that the job stopped, its output is safe or the change is correct. The first rehearsal targets Linux CPU jobs. This contract is not an installed runner.

```mermaid
flowchart LR
    P[Reviewed inputs] --> B[Trusted environment builder]
    B -->|Read-only closure| R[Disposable job]
    S[Supervisor] -->|Bounded launch| R
    R -->|Untrusted files| O[Private output volume]
    S -->|Seal and confirm empty| F[Read-only snapshot]
    O --> F
    F --> C[Bounded collector]
    C -->|Observations only| E[Independent evaluator]
```

## Before executing candidate bytes

1. Resolve the [reservation and project ticket](scheduler.md), live grant, full repository and object identities, integration tree, policy revision, runner class, attempt and allowed command. Bind the supervisor record to that exact launch ID. Record the expected output manifest **before** launch. Reconcile an existing launch ID instead of creating a second job.
2. Prepare source in a trusted, isolated fetch stage. Use the pinned tree, not a moving branch. Do not execute checkout filters, hooks or unapproved submodules. Resolve approved LFS and submodule inputs by immutable identity or stop. Reject escaping paths, special files and ambiguous names. Do not expose a linked worktree’s shared `.git`, sibling worktrees, credentials, remote configuration or the developer checkout. Mount a verified snapshot read-only and give each attempt its own writable copy or copy-on-write overlay. A worker proposing changes returns a bounded patch for independent application to the pinned base; it never pushes from this sandbox.
3. **Prepare devenv outside the job.** Use only the reviewed `devenv.nix`, `devenv.yaml`, `devenv.lock`, their imported inputs, approved profile, platform, Nix and devenv versions and approved substituters. Pin the build recipe separately from the proposed tree. Changes to environment code require a new trusted review. Reject lock updates, unpinned downloads, mutable shell hooks and undeclared local overrides. Pre-realize dependencies without granting the builder merge or publication access. Record the closure paths and content identities, command, tool versions, environment allowlist and fixture digests.
4. Re-enter the approved profile with `devenv --offline --profile <profile> shell -- <trusted-preflight>` using the prepared store. A missing input is infrastructure failure, not permission to fetch. Export only the exact runtime closure and explicit variables to the job. Do not activate candidate shell hooks, mount the Nix daemon socket or expose the full store. `--offline` controls tool resolution, **not** arbitrary subprocess network access. Pin locale, clock policy, seeds and thread count; record hardware separately. Repeating a fixture checks that fixture, not general bit reproducibility.

## Launch boundary

For untrusted PRs require a fresh isolated VM or an equivalently qualified disposable host. Namespaces and cgroups inside that boundary are defense in depth, not a claim that an ordinary developer kernel safely contains hostile code. A host-only drill uses benign fixtures. The supervisor and collector run outside the job under different authority. No runner may decide to weaken the profile because a control is unavailable.

| Resource | Enforcement and evidence |
| --- | --- |
| Files and identity | Fresh UID and mount/PID/IPC namespaces, no ambient capabilities, no new privileges, reviewed syscall policy, minimal devices and private process view. Read-only input and tool mounts, private scratch, empty home, no shared writable caches, host mounts, agent sockets or inherited descriptors beyond bounded I/O. |
| Network | No external interface or route, host resolver, host IPC, metadata endpoint or network-capable inherited socket. Deny by default at the outer boundary as well. Network integration tests need a different reviewed profile with synthetic services and explicit destinations. Never grant the offline profile internet access on retry. |
| CPU and time | Enroll the first process in the job’s non-delegated [cgroup v2](https://docs.kernel.org/admin-guide/cgroup-v2.html) before candidate execution. Set `cpu.max` quota and period, verify effective ancestor limits, track `cpu.stat` and enforce a separate monotonic wall deadline outside the job. A CPU rate is not a total CPU budget. |
| Memory and processes | Require `memory.max`, explicit `memory.swap.max`, group OOM handling and `pids.max`. Record peak memory, OOM kills, process-limit events and throttling deltas for this attempt. A killed child cannot be hidden by a zero leader exit. |
| Storage and output | Bound scratch and output separately by bytes and inode count. Bound open files, individual files, log bytes, collector time and aggregate output. Stop on exhaustion. Keep the supervisor, its audit storage and kill path outside these limits. |

Read back the controls before admitting the workload. Derive limits from the reservation, not candidate arguments. An unenforceable dimension, time source failure, missing counter or unexpected writable mount blocks the run. Treat GUI, GPU, remote-executor and device workloads as unsupported until they have their own isolation and reclamation evidence.

## Shutdown and reuse

Keep a durable supervisor record for the [handoff epoch](scheduler.md#what-counts-as-stopped). On exit, timeout, revocation, exhausted resources or a lost client:

1. Fence new effects at the authority and seal delivery of outstanding launch requests for this epoch. Wait for confirmed closure of every launch path. A previously admitted launch may arrive during shutdown. A missing client heartbeat is not a stop receipt.
2. Reconcile the **entire** job subtree. Permit a bounded graceful shutdown, then kill the group, not just the leader or a process group. A detached child can have its own session. Use `cgroup.kill` or an equivalent supervisor operation, then require recursive `cgroup.events: populated 0` or independently confirmed destruction of the isolated host. Never infer emptiness from a PID, a signal return value or a vanished control path alone. A process still awaiting kernel I/O keeps the slot quarantined.
3. Record the leader result, termination reason, forced cleanup, limits and final counters. Timeout, revocation, resource breach or forced descendant cleanup makes the run ineligible as successful evidence. Freeze output read-only after all writers are gone. On uncertain shutdown or a supervisor restart, reconcile durable state; an unknown writer prevents collection and reuse.
4. Have the independent collector commit a bounded observation or a quarantine disposition. Destroy writable layers and mounts, verify no resources remain attached, then report the exact stop and cleanup identities. The scheduler alone returns the slot. Never release on a stale stop receipt or a failed teardown.

## Artifact contract

The protected manifest names allowed relative paths, required entries, expected media and schema versions, maximum file count, per-file and aggregate logical bytes and a time limit. Bound traversal itself. Reject undeclared, missing, duplicate and partial entries; reject absolute paths, `..`, symlinks, hard links, special files and mount crossings. Do not unpack archives or execute reports. For Linux, anchor traversal to a trusted directory descriptor and use [openat2](https://man7.org/linux/man-pages/man2/openat2.2.html) with `RESOLVE_BENEATH`, `RESOLVE_NO_SYMLINKS` and `RESOLVE_NO_XDEV`. Validate an opened descriptor, not a pathname that will be reopened later. Reject nonregular files before reading, cap bytes during streaming and publish only a complete validated set.

Keep all output untrusted. Record the exact attempt, launch, subject, tool closure and trusted resource observations outside the candidate’s file contents. Bind each accepted file to its digest and size. Encode logs as bounded data, never workflow commands. Quarantine malformed or sensitive output privately and retain the first failure within policy. The collector can establish provenance and shape; only the [evaluator](evidence.md#what-to-bind) can issue a verdict. No output confers credentials, workflow privileges or a release grant.

Hand frozen observations to the [independent evaluator](evaluation.md). A valid artifact is not a valid answer. A quarantine or lost runner must not create a candidate repair assignment.

## Rehearsal and performance

Replay the [runner model](models.md#runner) and then exercise the host with synthetic inputs only. Check a read-only source and independent writable copies, offline runtime with no external route, effective controller values and a detached descendant after leader exit. Challenge collection with a missing entry, unexpected file, link, FIFO, oversized and incomplete report. Preserve separate receipts for the model and host: a passing model cannot certify a kernel configuration.

Measure cold preparation separately from warm launch, payload time, peak resources, shutdown latency and collection throughput. Reuse only independently verified immutable closures. Compare candidate and baseline on the same runner class and limits. Do not report a throttled, disconnected or truncated run as a performance improvement.
