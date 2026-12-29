# Factory

A way to decide whether a software change deserves to ship. Designed for [Priory](https://github.com/aither-computer/priory) and other [Aither](https://github.com/aither-computer) projects.

**New machine?** [Copy the setup prompt](new-machine.md). It discovers the organization’s repositories, checks the right revisions and walks through safe smoke checks for Factory, Aither, Priory and Computers. Setup does not claim work.

**Design and bounded models, not an installed service.** No dispatcher, production grader, GitHub App or publishing authority lives here. You can run [the delivery and evidence models](models.md) separately or [check their handoff](models.md#integration). Their results do not establish that a live repository enforces the same rules.

**Before commissioning automation:** read the [readiness decision](readiness.md) and [replay a failure through repair and integration](models.md#repair-rehearsal). A model witness is not permission to dispatch.

## Verify a change

[Run the PR checks locally](models.md#automated-checks): `python3 -B ci/quint.py` checks the finite graphs and fault controls; `python3 ci/lean.py` checks the cost and policy proofs. These checks exercise the design, not a deployed controller.

## Try to break it

A worker loses its assignment while offline. A second machine takes over. The first worker reconnects with an excellent result. Should we use it?

Keep the artifact for diagnosis. Reject the publication. A valid result for an expired assignment is not evidence for the current assignment, even if both machines use the same GitHub account. [Run the finite Quint check](models.md#replay), then [remove one guard](models.md#faults) to see a state where a stale writer succeeds.

```mermaid
sequenceDiagram
    participant A as First session
    participant L as Assignment authority
    participant B as New session
    participant E as Protected evaluator
    A->>L: Claim packet, epoch 1
    L-->>A: Exclusive ticket 1
    Note over L: Expire 1 and advance epoch atomically
    B->>L: Claim packet, epoch 2
    L-->>B: Exclusive ticket 2
    A->>L: Publish with ticket 1
    L-->>A: Reject stale writer
    B->>L: Publish with ticket 2
    L->>E: Freeze exact subject and evaluation policy
    Note over E: No merge or release credentials
    E-->>L: Independent evidence for this subject only
```

## Read by question

| Question | Starting point |
| --- | --- |
| What can be shared without sharing a product, a CI provider or credentials? | [Contract and authority](protocol.md) |
| Can another account, workflow or device approve its own work? | [Identity and temporary grants](identity.md) · [model and controls](models.md#identity) · [Quint](Identity.qnt) |
| Which exact promise is the evaluator judging? | [Contract registry and revision drill](registry.md) |
| Which reports count, and what goes stale after an input changes? | [Evidence and invalidation](evidence.md) · [reconciliation model](models.md#evidence-reconciliation) |
| Can an obsolete passing result still authorize a merge? | [Integration model and counterexamples](models.md#integration) · [Quint](Integration.qnt) |
| Can another machine resume safely, even after rollback to the same revision? | [Recovery and replay](models.md#recovery) · [Quint](Recovery.qnt) |
| What if GitHub merged before the client crashed? | [Read-only reconciliation](protocol.md#github-after-a-lost-response) · [boundary checks](models.md#github-boundary) · [Quint](GitHub.qnt) |
| Which machine won a write, and what can a new one trust? | [Ledger decision and recovery](ledger.md) · [model and faults](models.md#ledger) · [Quint](Ledger.qnt) |
| How do agents find work without colliding or overspending? | [Dispatcher and scheduler](scheduler.md) · [bounded checks](models.md#scheduler) · [Quint](Scheduler.qnt) |
| How can agents work together and improve the process without weakening the rules? | [Orchestration and improvement](orchestration.md) · [bounded checks](models.md#orchestration) · [Lean proof](Policy.lean) |
| When can an execution slot be reused and its output inspected? | [Runner isolation and shutdown](runner.md) · [bounded checks](models.md#runner) · [Quint](Runner.qnt) |
| Is it a defect, unreliable evidence or a performance regression? Who can assign a repair? | [Independent evaluation](evaluation.md) · [finding schema](diagnostic.schema.json) · [model and cost proof](models.md#evaluation) |
| Can a Rust proof, a finite check and a statistical test stand in for one another? | [Verification strategy and tool comparison](verification.md) |
| What does a project actually have to supply? | [Priory, Aither and Computers profiles](profiles.md) |
| What should we build first, if anything? | [Qualification plan](qualification.md) |

## What to reuse

```mermaid
flowchart TB
    subgraph Project[Owned by each project]
        C[User promise and accepted differences]
        S[Specifications and independent examples]
        P[Required gates and release owners]
    end
    subgraph Factory[Shared protocol]
        A[Bound assignment]
        X[Candidate identity]
        E[Evidence and invalidation]
        D[Decision and handoff]
        A --> X --> E --> D
    end
    subgraph Providers[Replaceable evidence producers]
        T[Model checkers and proof tools]
        R[Independent reference and tests]
        B[Benchmarks and review services]
    end
    C --> A
    S --> E
    P --> D
    T --> E
    R --> E
    B --> E
    D -->|Explain first failure| A
```

A repository can adopt the protocol with ordinary documents. Pin the exact Factory revision, name one capability and the person accountable for its semantics, and fill in one [profile](profiles.md). Keep scientific claims and product-specific rules with the product. A Factory change does not silently change another project's policy.

## Decisions

1. **Require formal obligations for every public capability.** State what is proved, conditional, merely tested and still unknown. Block unsupported claims.
2. **Prefer the reviewed contract over copying a defect.** Preserve the upstream observation and a minimal distinguishing case. Never change the oracle to make a candidate pass.
3. **Apply verification to the factory.** Check the protocol, then the actual mechanisms that implement it. A diagram or passing finite model is not an access-control mechanism.
4. **Share the process before sharing code.** Prove the design useful on two different workflows before extracting an executable framework. No mandatory ML stack, Rust runtime, hosted account or shared database.

[Design mandate](https://github.com/aither-computer/priory/issues/16) · [Delivery record](https://github.com/aither-computer/factory/issues/1) · [Evidence record](https://github.com/aither-computer/factory/issues/2). Direct publication of design material here is explicitly authorized. It is not a vote of acceptance for any model, implementation or downstream release.
