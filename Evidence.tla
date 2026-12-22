----------------------------- MODULE Evidence -----------------------------
EXTENDS Naturals, Sequences, FiniteSets

\* One resolved manifest. The evaluator receives a sequence, never a map:
\* a map could silently overwrite duplicate observations before validation.
Slots == {"law", "oracle", "observed", "compare"}
Changes == {"compiler", "fixture", "contract", "unknown"}
Cases == {"good", "reverse", "foreign", "stale", "wrongIssuer", "wrongAttempt",
          "missing", "duplicate", "extra", "substitute", "empty", "fault", "lost"}
VARIABLES scenario, change, phase, decision, kept, retry
vars == <<scenario, change, phase, decision, kept, retry>>

\* Only immediate dependencies are listed. A change can flow two hops.
Parents(s) == CASE s = "observed" -> {"compiler", "fixture"}
                [] s = "oracle" -> {"fixture"}
                [] s = "compare" -> {"oracle", "observed"}
                [] OTHER -> {}
Step(ds) == ds \cup {s \in Slots : Parents(s) \cap ds # {}}
Dirty(d) == IF d \in {"contract", "unknown"} THEN Slots
            ELSE Step(Step({d})) \cap Slots

\* Independent expected input identities, not derived from the dirty set.
Affected(d) == CASE d = "compiler" -> {"observed", "compare"}
                 [] d = "fixture" -> {"oracle", "observed", "compare"}
                 [] d = "original" -> {}
                 [] OTHER -> Slots
Stamp(d, s) == IF s \in Affected(d) THEN d ELSE "original"
Issuer(s) == IF s = "observed" THEN "observer" ELSE "reviewer"
Receipt(d, s) == [id |-> s, project |-> "here", issuer |-> Issuer(s),
                  input |-> Stamp(d, s), outcome |-> "pass"]
Order == <<"law", "oracle", "observed", "compare">>
Deck(d) == [i \in 1..4 |-> Receipt(d, Order[i])]
Base == Deck("original")

InitialBatch(c) ==
    CASE c = "reverse" -> [i \in 1..4 |-> Base[5-i]]
      [] c = "foreign" -> [Base EXCEPT ![4].project = "other"]
      [] c = "stale" -> [Base EXCEPT ![2].input = "prior"]
      [] c = "wrongIssuer" -> [Base EXCEPT ![3].issuer = "candidate"]
      [] c = "missing" -> SubSeq(Base, 1, 3)
      [] c = "duplicate" -> Append(Base, Base[1])
      [] c = "extra" -> Append(Base, Receipt("original", "other"))
      [] c = "substitute" -> [Base EXCEPT ![2] = Base[1]]
      [] c = "empty" -> <<>>
      [] c = "fault" -> [Base EXCEPT ![1].outcome = "mismatch"]
      [] c = "lost" -> [Base EXCEPT ![1].outcome = "unavailable"]
      [] OTHER -> Base

Bound(r, d) == /\ r.project = "here"
               /\ r.issuer = Issuer(r.id)
               /\ r.input = Stamp(d, r.id)
Grade(batch, d, attempt) ==
    LET ids == {batch[i].id : i \in DOMAIN batch}
    IN IF attempt # "current" THEN "insufficient"
       ELSE IF Len(batch) # Cardinality(ids) THEN "insufficient"
       ELSE IF ids # Slots THEN "insufficient"
       ELSE IF \E i \in DOMAIN batch : ~Bound(batch[i], d) THEN "insufficient"
       ELSE IF \E i \in DOMAIN batch : batch[i].outcome = "unavailable" THEN "infrastructure"
       ELSE IF \E i \in DOMAIN batch : batch[i].outcome # "pass" THEN "mismatch"
       ELSE "pass"

Init == /\ scenario \in Cases /\ change = "original" /\ phase = "received"
        /\ decision = "pending" /\ kept = {} /\ retry = "none"
Check ==
    /\ phase = "received"
    /\ decision' = Grade(InitialBatch(scenario), change,
                         IF scenario = "wrongAttempt" THEN "prior" ELSE "current")
    /\ phase' = "graded"
    /\ UNCHANGED <<scenario, change, kept, retry>>
Reopen(d) ==
    /\ phase = "graded" /\ decision = "pass"
    /\ phase' = "reopened" /\ change' = d
    /\ kept' = Slots \ Dirty(d) /\ decision' = "pending"
    /\ UNCHANGED <<scenario, retry>>

\* Only reusable inputs may be carried. The whole attempt is judged anew.
Replacement(mode) ==
    CASE mode = "old" -> Base
      [] mode = "missingLast" -> SubSeq(Deck(change), 1, 3)
      [] mode = "recheck" -> [i \in 1..4 |-> IF Order[i] \in kept THEN Base[i]
                                             ELSE Receipt(change, Order[i])]
Recheck(mode) ==
    /\ phase = "reopened" /\ phase' = "finished" /\ retry' = mode
    /\ decision' = Grade(Replacement(mode), change, "current")
    /\ UNCHANGED <<scenario, change, kept>>

Next == \/ Check
        \/ \E d \in Changes : Reopen(d)
        \/ \E m \in {"old", "missingLast", "recheck"} : Recheck(m)
        \/ (phase = "graded" /\ decision # "pass" /\ UNCHANGED vars)
        \/ (phase = "finished" /\ UNCHANGED vars)
Spec == Init /\ [][Next]_vars /\ WF_vars(Next)
Returns == <>(phase = "finished" \/ (phase = "graded" /\ decision # "pass"))

\* The oracle is a table of intended outcomes, not another call to Grade.
FirstDecision == phase = "graded" =>
    decision = CASE scenario \in {"good", "reverse"} -> "pass"
                 [] scenario = "fault" -> "mismatch"
                 [] scenario = "lost" -> "infrastructure"
                 [] OTHER -> "insufficient"
NoOldPass == phase = "reopened" => decision = "pending"
ExactReuse == phase \in {"reopened", "finished"} => kept = Slots \ Affected(change)
Regraded == phase = "finished" =>
    decision = IF retry = "recheck" THEN "pass" ELSE "insufficient"
===========================================================================
