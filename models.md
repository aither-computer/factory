# Check the delivery and evidence protocols

[Delivery](#bounds) exercises ownership, integration and release. [Evidence](#evidence-reconciliation) exercises the smaller decision inside a protected evaluation. Run them separately; neither model invokes the other.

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
