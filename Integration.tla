--------------------------- MODULE Integration ---------------------------
EXTENDS Delivery

\* Delivery's phase belongs to the integrator, grading to the evaluator.
VARIABLES scenario, change, grading, decision, kept, retry,
          reports, consumed, changedAt
E == INSTANCE Evidence WITH phase <- grading
bridge == <<reports, consumed, changedAt>>
\* Bind the local variables directly for TLC's UNCHANGED and stutter checks.
evaluation == <<scenario, change, grading, decision, kept, retry>>
allVars == <<vars, evaluation, bridge>>
Subject == <<Current, change>>

Begin == /\ Init /\ E!Init
         /\ reports = {} /\ consumed = None /\ changedAt = "never"

\* Interrupt only before a verdict or to discard an obsolete job. A completed
\* evaluation of an unchanged subject cannot be rerolled in this exercise.
Operate ==
    /\ \/ (\E w \in Workers : Claim(w) \/ Start(w))
       \/ Expire \/ (\E t \in tickets : Submit(t))
       \/ (grading \in {"received", "reopened"} /\ Interrupt)
       \/ Review \/ Merge \/ Authorize \/ Release
    /\ UNCHANGED <<evaluation, bridge>>

\* Grading and consuming a result are separate. Retain every earlier report
\* so that a late delivery competes with the replacement, even after review.
Evaluate ==
    /\ phase = "running" /\ run = Current
    /\ E!Check \/ (\E m \in {"old", "missingLast", "recheck"} : E!Recheck(m))
    /\ reports' = reports \cup {[subject |-> Subject, verdict |-> decision']}
    /\ UNCHANGED <<vars, consumed, changedAt>>

\* A change has two independent coordinates: the integration revision and
\* the kind of dependency impact. Never infer the latter from a branch name.
Invalidate(r, d) ==
    /\ Change(r) /\ E!Reopen(d)
    /\ changedAt' = phase
    /\ UNCHANGED <<reports, consumed>>

Receive(msg, cost) ==
    /\ msg.subject = Subject
    /\ Finish(IF msg.verdict = "pass" THEN cost ELSE "incomplete")
    /\ consumed' = msg.subject
    /\ UNCHANGED <<evaluation, reports, changedAt>>

Advance == \/ Operate \/ Evaluate
           \/ (\E r \in Changes, d \in E!Changes : Invalidate(r, d))
           \/ (\E msg \in reports, cost \in {"pass", "slow"} : Receive(msg, cost))
           \/ UNCHANGED allVars
SpecIntegration == Begin /\ [][Advance]_allVars

\* Every projected step must be a permitted component step or a stutter.
DeliverySteps == [][Next]_vars
EvidenceSteps == [][E!Next]_evaluation
EvidenceChecks == E!FirstDecision /\ E!NoOldPass /\ E!ExactReuse /\ E!Regraded

\* Check the handoff independently of the delivery model's own proof flag.
CurrentReport == phase \in {"checked", "reviewed", "merged", "released"} =>
    /\ consumed = Subject
    /\ grading \in {"graded", "finished"}
    /\ (proof # None) = (decision = "pass")

Withdrawn == grading = "reopened" =>
    /\ phase \in {"candidate", "running"}
    /\ proof = None /\ approval = None /\ perf = "absent"

Eligible == phase \in {"merged", "released"} =>
    /\ scenario \in {"good", "reverse"}
    /\ IF changedAt = "never"
          THEN rev = "original" /\ change = "original" /\ grading = "graded"
          ELSE rev # "original" /\ change # "original" /\ grading = "finished" /\ retry = "recheck"
===========================================================================
