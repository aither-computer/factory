# Contract registry

A registry answers **which promise, at which revision, judged by which rules?** The project owns the answer. Start with a reviewed index in the project’s repository, not a hosted service. The index lists requirements, never the latest score. [Evidence](evidence.md) is recorded separately so that a candidate cannot shrink the requirements by reporting fewer results.

## Resolve before evaluating

Use two identities. A stable **key** is `(repository, capability)`; an immutable **revision** adds the contract snapshot. For example, `aither-computer/priory` and `CL-PIPELINE-001` identify a promise, not the particular set of reports to grade. A case ID is local to a contract revision. `A` from the original deck and `A` from its addendum are different observations.

```mermaid
flowchart LR
    R[Protected project index] --> K[Exact project and capability]
    K --> V[Immutable revision]
    V --> D[Pinned dependency closure]
    V --> P[Approved policy and issuers]
    D --> M[Required case manifest]
    P --> M
    M --> J[Reconcile one attempt]
    E[Independent evidence] --> J
    J --> H[Decision history]
```

1. **Select a trusted root.** The assigning authority chooses an approved index revision outside candidate control. Resolve repository identity, object format, full commit ID, path and content digest. Distinguish a fork, a renamed repository and a different object type. Names and branch tips are discovery aids, not proof of identity. Reject ambiguous aliases, abbreviated IDs and an unapproved change in repository identity.
2. **Look up the exact tuple.** Require a single known entry and an explicitly supported configuration. A missing revision is not permission to choose `latest`. A draft can be rehearsed, never promoted by an evaluation result. A retired entry is available for historical replay only. Revocation blocks current use even if the bytes still match.
3. **Close dependencies.** Follow exact references, including external contracts, theorem statements and trust assumptions. A missing or inaccessible input blocks dependent claims. Resolve cycles only as an explicitly approved group whose members are checked together; a circle of claims cannot supply its own evidence. Grouping is not proof. Reject unresolved cycles.
4. **Freeze a nonempty manifest.** Expand obligations *before* accepting candidate data. Each required slot names a case, observation boundary, configuration, independent producer, form of evidence, comparator, resource limits and first diagnostic. Require success, rejection and a discriminating negative control where applicable. Distinguish an expected rejection from failure of the evaluation infrastructure. Conflicting slot definitions block resolution. Do not honor candidate-supplied skip lists.
5. **Bind the attempt.** Record the resolved closure, project policy and Factory revisions with the [subject](evidence.md#what-to-bind). On change, append a new decision; keep the original input, verdict and supersession reason. A contract revision, a new evaluation attempt and a release version advance independently.

## Minimum entry for review

| Project supplies | What a second reader must be able to recover |
| --- | --- |
| Identity and authority | Stable key, exact revision, status, predecessor and reason, owner, acceptance or revocation record, protected policy and Factory pin |
| Supported domain | Input and configuration boundaries, exclusions, public example, observable outcomes and failures, progress, comparison semantics, approved upstream differences |
| Obligations | Required slots, independent oracles and controls, formal statements, error budgets, performance baseline, ownership and issuer requirements |
| Dependencies | Direct inputs to each obligation, including tools and assumptions, immutable provenance, rights, public replay path and retained restricted references |
| Delivery limits | Assignment and repair budgets, isolation, mandatory reviews, integration and release owners, invalidation and rollback rules |

The index should link to an existing artifact rather than recopy its contents. Compute an entry’s identity from the frozen inputs, not from a record containing its own ID. Sign-off is a separate decision referencing those inputs. This is a logical review format, not a serialization or signing standard.

## Three example lookups

These are **unapproved exercises**, not entries in a global authority. The two proposed IDs below are local labels for discussion. See [profiles](profiles.md) for sources, scope and adoption issues.

| Key and frozen source | Required distinction | Reject this substitution |
| --- | --- | --- |
| `aither-computer/priory` · `CL-PIPELINE-001` · [original](https://github.com/aither-computer/priory/blob/614e193803f2d2f4a7345f0a649f2915ff3d675b1a573bf176563d0147815d44/specs/CL-PIPELINE-001/README.md) plus [addendum](https://github.com/aither-computer/priory/blob/614e193803f2d2f4a7345f0a649f2915ff3d675b1a573bf176563d0147815d44/specs/CL-PIPELINE-001/revision-2.md) | Two explicitly selected decks, 18 original and 5 additional report identities | Replacing the original reports with the newer five or using one verdict for both `A` cases |
| `aither-computer/aither` · proposed `wire/accepted-bytes` · [wire laws](https://github.com/aither-computer/aither/blob/57bac063de44aebd2ade56a98bc170c5950b7997/proofs/WireLaws.lean#L806-L807) | A claim about decoding a successful encoding is distinct from a promise to preserve historical bytes | Same theorem name with a new premise, or two mutually changed functions as the only compatibility oracle |
| `aither-computer/computers` · proposed `inventory/roles` · [inventory](https://github.com/aither-computer/computers/blob/7f063565f3c9bf25c8d4b7b38388ab17655137c2/lib/cluster.nix#L314-L333) | Distinguish inventory validation, normalized topology and successful configuration evaluation | Treating a type error as a specific role rejection, or evaluation as proof of deployment |

## Revision drill

A project adds a required malformed-input case without changing its executable. The old evaluation still describes the old contract. New resolution requires the additional slot and a new decision. Preserve a raw observation only when its own complete inputs and method still match and an independent reviewer accepts its relevance. Never import an earlier approval. If the new revision is withdrawn, explicitly reauthorize the previous policy and re-evaluate the current subject. Moving a pointer back does not revive a release grant.

A reviewer can exercise these rules with ordinary documents: try a missing revision, a key from another repository, a duplicate case, a hidden prerequisite, an unsupported target and a retired entry. Each must stop **before** considering a passing result. The [bounded evidence model](models.md#evidence-reconciliation) starts after selection; it is not an index parser or an authorization system.
