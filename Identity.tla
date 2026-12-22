----------------------------- MODULE Identity -----------------------------
EXTENDS Naturals, Sequences

\* One packet and four ledger decisions. Names represent verified login
\* contexts, not roles requested by the caller. Three nominally privileged
\* identities are actually controlled by the submitting worker.
Steps == <<"submit", "grade", "approve", "intent">>
Candidates(op) == CASE op = "submit"  -> {"worker", "unknownDevice"}
                    [] op = "grade"   -> {"judgeJob", "workerJob", "prJob", "foreignRepo"}
                    [] op = "approve" -> {"reviewer", "secondLogin"}
                    [] op = "intent"  -> {"integrator", "workerApp"}
Bound(s) == s \notin {"unknownDevice", "prJob", "foreignRepo"}
Controls(s) == IF s \in {"worker", "workerJob", "secondLogin", "workerApp"}
               THEN "author" ELSE s

\* A single outstanding operation is enough to expose a stale authorization.
\* Rotating trust does not make the previous generation valid again.
VARIABLES log, grant, used, expired, version, enabled, last
access == <<grant, used, expired, version, enabled>>
vars == <<log, access, last>>
Vacant == [login |-> "none", operation |-> "none", epoch |-> 0]
Current == Len(log) + 1
Independent(s) == \A i \in DOMAIN log : Controls(s) # Controls(log[i])

Init == /\ log = <<>> /\ grant = Vacant /\ last = <<>>
        /\ used = FALSE /\ expired = FALSE /\ version = 1 /\ enabled = TRUE

Issue(s) ==
    /\ enabled /\ grant = Vacant /\ Bound(s) /\ Independent(s)
    /\ grant' = [login |-> s, operation |-> Steps[Current], epoch |-> version]
    /\ used' = FALSE /\ expired' = FALSE
    /\ UNCHANGED <<log, version, enabled, last>>

\* Only the authority consumes a grant. The presenter and requested write
\* may differ from those authorized, even when a real token is presented.
Use(presenter, action, scope) ==
    /\ enabled /\ grant.epoch = version
    /\ ~expired /\ ~used
    /\ presenter = grant.login
    /\ action = grant.operation
    /\ scope = "bound"
    /\ log' = Append(log, presenter)
    /\ used' = TRUE
    /\ last' = [holder |-> presenter, operation |-> action, target |-> scope,
                issued |-> grant, active |-> enabled, epoch |-> version,
                timedOut |-> expired, replay |-> used]
    /\ UNCHANGED <<grant, expired, version, enabled>>

Expire == /\ grant # Vacant /\ expired' = TRUE
          /\ UNCHANGED <<grant, log, used, version, enabled, last>>
Revoke == /\ enabled /\ version = 1 /\ version' = 2 /\ enabled' = FALSE
          /\ UNCHANGED <<grant, log, used, expired, last>>
Reinstate == /\ ~enabled /\ enabled' = TRUE
             /\ UNCHANGED <<grant, log, used, expired, version, last>>
Discard == /\ grant # Vacant /\ grant' = Vacant
           /\ UNCHANGED <<log, used, expired, version, enabled, last>>

Next == \/ (Current <= Len(Steps) /\ (\E s \in Candidates(Steps[Current]) : Issue(s)))
        \/ (grant # Vacant /\ (\E p \in {grant.login, "worker"},
              a \in {grant.operation, "grade", "approve", "intent", "release"},
              k \in {"bound", "otherProject", "oldAttempt", "retiredGrant"} : Use(p, a, k)))
        \/ Expire \/ Revoke \/ Reinstate \/ Discard \/ UNCHANGED vars
Spec == Init /\ [][Next]_vars

\* Capture facts at consumption, not when a later revocation is observed.
TrustedSource == grant.login \notin {"unknownDevice", "prJob", "foreignRepo"}
SeparateControllers == \A i, j \in DOMAIN log : i # j => Controls(log[i]) # Controls(log[j])
RightRole == \A i \in DOMAIN log : i <= Len(Steps) /\ log[i] = <<"worker", "judgeJob", "reviewer", "integrator">>[i]
NoResurrection == Len(log) > 0 => last.active /\ last.issued.epoch = last.epoch
LiveAtUse == Len(log) > 0 => ~last.timedOut
SingleUse == Len(log) > 0 => ~last.replay
BoundHolder == Len(log) > 0 => last.holder = last.issued.login
BoundWrite == Len(log) > 0 => last.operation = Steps[Len(log)] /\ last.target = "bound"
=============================================================================
