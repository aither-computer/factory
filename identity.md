# Who may write a Factory decision?

**Decision for rehearsal:** authenticate a person or workload, resolve who controls it, then authorize **one exact operation**. Do not give a developer machine, runner or agent a shared Postgres login. A trusted authorization boundary mediates the [ledger append](ledger.md#append-and-acknowledge). It may run on demand. Its policy, issuer configuration, grants and revocations must outlive the process. This is a proposed protocol, not an installed issuer or a grant of repository access.

## Separate the principals

A principal is not an account name. Record the stable issuer and subject IDs, the service or human owner, and who can change the decision logic, inputs, credentials or runner. The project owner approves this mapping outside the candidate. Different accounts, agents or apps under common decision control count as one principal. Unknown control relationships block privileged decisions. Shared infrastructure administrators are an explicit trust assumption, not independent judges.

| Principal | Only permitted contribution for this packet | Must not control |
| --- | --- | --- |
| Worker on an enrolled machine | Present an immutable candidate within an active assignment | Assignment, reference, grader, decision policy, review or integration |
| Protected evaluator job | Attest case results, failure and cost for one authorized attempt | Candidate changes, approvals, merge or publishing |
| Independent reviewer | Approve or withdraw for a named subject and decision scope | Grading its own work or enabling its own integration |
| Integrator | After all gates pass, record one frozen intent and reconcile the result | Scientific exceptions, writing reviews or release grants |

Use different controlling principals for these four decisions in the strict profile. If no independent reviewer exists, record the block. A bot comment, green check, second laptop or new session is not a substitute. Separate owners enroll machines, assign tickets and change trust policy. A release requires its own authority, registry and artifact binding. An integration intent is not a merge credential.

## Two ways to authenticate

```mermaid
flowchart LR
    J[Protected Actions job] -->|GitHub OIDC| A[Verify identity and control]
    M[Enrolled machine] -->|Device proof and operator login| A
    A -->|One scoped grant| L[Recheck under project lock]
    S[Current trust, ticket and policy] --> L
    L -->|Consume and append atomically| P[(Project ledger)]
    L -->|Stale, spent or revoked| B[Reject without effect]
    U[Candidate sandbox] -->|Untrusted observations only| J
```

### GitHub Actions

Start with one allowed job: a protected, manually dispatched evaluator on an approved control ref calling a pinned reusable workflow. Do not grant PR jobs, `pull_request_target`, fork runs, arbitrary reruns or candidate-controlled code access to this exchange. Keep the untrusted computation in a different disposable job without secrets, shared writable caches or a token request endpoint. The attestor must independently establish coverage and origin; do not execute a candidate artifact, trust a candidate verdict or check out a PR in the privileged job.

1. Set `id-token: write` only on the trusted job and grant no unused repository permissions. Every action in it is trusted code: pin dependencies to full reviewed revisions. No inherited secrets. GitHub’s [OIDC reference](https://docs.github.com/en/actions/reference/security/oidc) describes claim availability; a repository’s default token setting alone does not enforce this policy.
2. Use a maintained OIDC verifier with a fixed [GitHub issuer and discovery endpoint](https://token.actions.githubusercontent.com/.well-known/openid-configuration). Require a valid signature using the configured issuer keys and allowed algorithm, exact issuer `https://token.actions.githubusercontent.com`, the sole configured Factory audience for this environment, the enrolled subject template, valid `nbf`, `iat`, `exp`, and a fresh `(iss, jti)`. Fail closed on missing claims, invalid types, unverifiable keys or uncertain time. Never select a discovery URL from the incoming token. Consume exchange IDs atomically, retaining them through token expiry plus clock tolerance. A lost exchange response does not allow a second grant from the same assertion.
3. Match numeric `repository_owner_id` and `repository_id`, `event_name=workflow_dispatch`, the exact protected `ref`, `ref_protected`, approved environment identity, `runner_environment=github-hosted`, `workflow_ref` and `workflow_sha`. Require **both** the caller and [reusable workflow](https://docs.github.com/en/actions/how-tos/secure-your-work/security-harden-deployments/oidc-with-reusable-workflows): verify `job_workflow_ref` and `job_workflow_sha` against the approved immutable revision. A named environment in `sub` can hide the event context. Neither `sub` alone nor a trusted callee alone suffices.
4. Resolve the protected control revision, authorized initiating actor, `run_id`, `run_attempt` and expected job against the independent assignment. Pin the run attempt; require a new authorization for a rerun. Never take the target repository, subject, role or evidence requirements from dispatch inputs. The control workflow’s `sha` is **not** proof of the candidate tree. An OIDC assertion identifies a job, not correctness, human approval or absence of compromise.

### Enrolled machine

A trusted operator signs in using the project’s approved identity provider with MFA. An independent owner verifies the operator, device and permitted role before registering a device-held key and issuing a short-lived client certificate. Use a standard [mutual-TLS holder binding](https://www.rfc-editor.org/rfc/rfc8705.html), preferably with a non-exportable key. Verify the certificate chain, intended client use, possession, device enrollment, operator session and current project membership. A copied workspace, certificate without its key, Git email, hostname or `gh auth` session alone conveys no Factory authority.

A replacement machine enrolls separately and starts with [read-only recovery](ledger.md#bring-up-a-replacement-machine). Fence the old session before transferring a ticket. Reauthenticate and reassess the assignment instead of copying tokens or private keys. Loss of a device disables its enrollment and advances the trust epoch. A valid worker device is **not** a trusted CI runner. Never execute contributor code in the context holding the device session or a privileged agent socket.

## One grant, one write

- The authority derives roles from the current protected mapping. Bind a unique grant ID to issuer, effective principal, authenticated session or job, holder, project, ledger incarnation, policy and trust epochs, packet, assignment epoch, generation, attempt, exact subject, operation ID, canonical request and expected predecessor. An exchange may narrow that scope, never delegate or widen it. Keep Actions grants inside the trusted exchange and append path; do not issue a reusable bearer token to the runner.
- For rehearsal cap a grant at **five minutes** and the earliest expiry of its identity, enrollment, job authorization or ticket. No refresh by possession. Expiry is exclusive: `now >= deadline` denies. A new grant requires fresh authentication and a new ID. Store audit identifiers and decisions, not raw assertions, private keys, connection strings or reusable credentials.
- After acquiring the project lock, read current authorization and sample authority time. Check live enrollment, principal separation, holder, operation, scope, policy, epochs, deadline, unused ID and the [ledger preconditions](ledger.md#append-and-acknowledge). Serialize revocation on the same authority record. Consume the grant and append the result in the **same transaction**. Rollback consumes neither. Missing authority state or ambiguous authorization means no write. Do not cache a positive decision across the lock wait.
- A lost reply is a read. Authenticate again and check read access before returning the prior receipt for the same principal, operation ID and exact request. Never reapply it. A changed body is a conflict, not a retry. Revocation blocks further use even if the token has time remaining. Reinstating access must not reset the epoch. For compromise, quarantine affected evidence, append withdrawals, rotate affected credentials and re-evaluate before any further effect. Earlier commits remain audit history.
- Keep database authentication inside the isolated authority with separately restricted server privileges. The [Neon storage drill](https://github.com/aither-computer/factory/issues/6) did not prove identity federation. GitHub OIDC is not assumed to log directly into Postgres. For an independently authorized GitHub write use a separate, narrowly scoped [installation token](https://docs.github.com/en/apps/creating-github-apps/authenticating-with-a-github-app/generating-an-installation-access-token-for-a-github-app), restricted to the repository and required permissions. Its provider lifetime is independent of the Factory grant. A Factory revocation cannot recall an already dispatched request or revoke an external token by itself. [Reconcile uncertain effects](protocol.md#github-after-a-lost-response); never infer permission to retry.

## Compromise and qualification

Assume a compromised worker can use every legitimate worker permission, submit hostile inputs, copy public artifacts and request another action. It must not be able to alter trust policy, mint independent approval, enter the grader or obtain database or integration credentials. A compromised authorizer, an incorrectly mapped controller or a stolen live privileged session is outside this guarantee. Stop and investigate rather than trusting a new display name.

Before live use, independently replay the [bounded controls](models.md#identity), then test the actual verifier with wrong audience, missing claims, altered caller or callee, rerun and expired assertions. Demonstrate enrollment loss, a revoked request blocked behind a lock, a denied self-review under another account, and a successful independent path. Record authorization latency, lock wait, replay-cache size and revocation visibility. Do not grant access merely because the model passes.
