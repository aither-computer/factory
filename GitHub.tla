----------------------------- MODULE GitHub -----------------------------
EXTENDS Naturals

\* One authorized intent for a single PR. Adapter is either a head check
\* alone or a hypothetical atomic guard on the complete execution subject.
VARIABLES adapter, retained, inputs, remote, actor, host, receipt, snapshot, result
provider == <<inputs, remote, actor>>
reader == <<snapshot, result>>
vars == <<adapter, retained, provider, host, receipt, reader>>

Init == /\ adapter \in {"headOnly", "exact"} /\ retained \in BOOLEAN
        /\ inputs = "original" /\ remote = "inFlight" /\ actor = "none"
        /\ host = "first" /\ receipt = "absent"
        /\ snapshot = "none" /\ result = "unread"

\* The request has left the caller. It may finish even after a crash.
Pending == remote \in {"inFlight", "queued"}
AdvanceTo(status) ==
    /\ Pending /\ remote' = status
    /\ UNCHANGED <<adapter, retained, inputs, actor, host, receipt, reader>>

Drift(d) ==
    /\ Pending /\ inputs = "original" /\ inputs' = d
    /\ UNCHANGED <<adapter, retained, remote, actor, host, receipt, reader>>

Land(who) ==
    /\ Pending
    /\ who = "other" \/ (inputs # "head" /\ (adapter = "headOnly" \/ inputs = "original"))
    /\ actor' = who /\ remote' = "merged"
    /\ UNCHANGED <<adapter, retained, inputs, host, receipt, reader>>

Record ==
    /\ host = "first" /\ remote = "merged" /\ actor = "caller"
    /\ receipt' = "saved"
    /\ UNCHANGED <<adapter, retained, provider, host, reader>>

Crash ==
    /\ host = "first" /\ host' = "second"
    \* Trace marker only; the new reader sees neither this nor the actor.
    /\ receipt' = IF receipt = "absent" /\ remote = "merged" THEN "lost" ELSE receipt
    /\ UNCHANGED <<adapter, retained, provider, reader>>

\* Public evidence cannot expose which caller won or a policy-only change.
\* Before merge, a test commit may even have the expected parents and tree.
Observation ==
    [available |-> TRUE, merged |-> remote = "merged",
     oid |-> IF remote = "merged" THEN "landed" ELSE "preview",
     base |-> inputs # "base", head |-> inputs # "head", tree |-> inputs # "tree",
     target |-> inputs # "target", ordinary |-> inputs # "method"]

Read ==
    /\ host = "second" /\ result \in {"unread", "hold"}
    /\ snapshot' \in {Observation, [available |-> FALSE]}
    /\ result' = "inspect"
    /\ UNCHANGED <<adapter, retained, provider, host, receipt>>

\* No privileged access to the provider's current state during classification.
Classify(s) ==
    IF ~s.available THEN "hold"
    ELSE IF ~s.merged THEN "hold"
    ELSE IF ~retained \/ ~s.ordinary THEN "unverified"
    ELSE IF s.base /\ s.head /\ s.tree /\ s.target THEN "matches" ELSE "different"

Decide ==
    /\ result = "inspect" /\ result' = Classify(snapshot)
    /\ UNCHANGED <<adapter, retained, provider, host, receipt, snapshot>>

Next == \/ (remote = "inFlight" /\ AdvanceTo("queued")) \/ AdvanceTo("closed")
        \/ (\E d \in {"head", "base", "tree", "target", "method", "policy"} : Drift(d))
        \/ (\E w \in {"caller", "other"} : Land(w))
        \/ Record \/ Crash \/ Read \/ Decide \/ UNCHANGED vars
Spec == Init /\ [][Next]_vars

\* Ground truth is available only to the checker. A match is a historical
\* effect, not proof of the requester, policy generation or current branch tip.
SoundMatch == result = "matches" =>
    /\ remote = "merged" /\ retained /\ inputs \in {"original", "policy"}
    /\ snapshot.oid = "landed"
NoFalseMismatch == result = "different" =>
    remote = "merged" /\ retained /\ inputs \in {"base", "head", "tree", "target"}
NoGuess == result \notin {"unread", "inspect", "hold"} =>
    /\ snapshot.available /\ snapshot.merged
    /\ result \in {"matches", "different", "unverified"}
HeadGuard == actor = "caller" => inputs # "head"
ExactGuard == adapter = "exact" /\ actor = "caller" => inputs = "original"
=============================================================================
