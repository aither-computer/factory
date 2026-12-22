------------------------------ MODULE Ledger ------------------------------
EXTENDS Naturals, Sequences, FiniteSets

\* One project. Each writer has a distinct stable operation ID. The trusted
\* principal and expected prefix are part of the immutable request body.
Writers == {"A", "B"}
Empty == <<>>
Vacant == [id |-> "none", previous |-> 0, role |-> "none"]
VARIABLES pending, history, mirror, session, response, query, copy, recovery
storage == <<history, mirror>>
reader == <<session, response, query, copy, recovery>>
vars == <<pending, storage, reader>>

Init == /\ pending = [w \in Writers |-> Vacant] /\ query = Vacant
        /\ history = Empty /\ mirror = Empty
        /\ session = "live" /\ response = "none" /\ copy = Empty /\ recovery = "idle"

IDs(log) == {log[i].id : i \in DOMAIN log}
Request(w, role) == [id |-> w, previous |-> Len(history), role |-> role]

\* Preparation has no durable effect. A disconnect before commit can drop
\* the request, or the transaction can still win and lose its reply.
Prepare(w, role) ==
    /\ session = "live" /\ pending[w] = Vacant
    /\ pending' = [pending EXCEPT ![w] = Request(w, role)]
    /\ UNCHANGED <<storage, reader>>

Abort(w) ==
    /\ session = "live" /\ pending[w] # Vacant
    /\ pending' = [pending EXCEPT ![w] = Vacant]
    /\ UNCHANGED <<storage, reader>>

\* Serialization point: ledger, deduplication key and outcome are one row.
Commit(w) ==
    /\ session = "live" /\ pending[w] # Vacant
    /\ pending[w].role = "issuer"
    /\ pending[w].previous = Len(history)
    /\ w \notin IDs(history)
    /\ history' = Append(history, pending[w])
    /\ UNCHANGED <<pending, mirror, reader>>

\* Query the durable result, even if the project has advanced. Reusing an
\* ID with another body must never return the earlier successful receipt.
Lookup(i, body) ==
    /\ recovery = "aligned" /\ response = "none"
    /\ response' = IF body = history[i] THEN "receipt" ELSE "conflict"
    /\ query' = body
    /\ UNCHANGED <<session, pending, storage, copy, recovery>>

Export ==
    /\ session = "live" /\ Len(mirror) < Len(history)
    /\ mirror' = Append(mirror, history[Len(mirror) + 1])
    /\ UNCHANGED <<pending, history, reader>>

\* Freeze one read cut for a replacement machine. 'restored' is a known
\* recovery endpoint, never a live authority, even when its prefix matches.
Reconnect(mode, image) ==
    /\ session = "live" /\ session' = mode /\ copy' = image
    /\ response' = "none" /\ recovery' = "inspect"
    /\ pending' = [w \in Writers |-> Vacant]
    /\ UNCHANGED <<storage, query>>

Inspect ==
    /\ recovery = "inspect"
    /\ recovery' = IF session = "restored" THEN "quarantine"
                   ELSE IF copy = mirror THEN "aligned" ELSE "hold"
    /\ UNCHANGED <<pending, storage, session, response, query, copy>>

Next == \/ (\E w \in Writers : Abort(w) \/ Commit(w) \/
              (\E role \in {"issuer", "worker"} : Prepare(w, role)))
        \/ (\E i \in DOMAIN history :
              Lookup(i, history[i]) \/ Lookup(i, [history[i] EXCEPT !.previous = 99]))
        \/ Export \/ Reconnect("primary", history) \/ Reconnect("restored", mirror)
        \/ (Len(history) > 0 /\ Reconnect("primary", [history EXCEPT ![1].role = "worker"]))
        \/ (Len(mirror) > 0 /\ Reconnect("primary", SubSeq(mirror, 1, Len(mirror) - 1)))
        \/ Inspect \/ UNCHANGED vars
Spec == Init /\ [][Next]_vars

OnePerID == Cardinality(IDs(history)) = Len(history)
Ordered == \A i \in DOMAIN history : history[i].previous = i - 1
Authorized == \A i \in DOMAIN history : history[i].role = "issuer"
Prefix == mirror = SubSeq(history, 1, Len(mirror)) /\ Len(mirror) <= Len(history)
ReceiptBound == response # "none" =>
    (response = "receipt") = (\E i \in DOMAIN history : history[i] = query)
SafeView == recovery = "aligned" => session = "primary" /\ copy = history /\ mirror = history
=============================================================================
