------------------------------ MODULE Runner ------------------------------
EXTENDS Naturals

\* One reservation. Each initial state includes either an intact profile or
\* one missing prerequisite. Missing controls must prevent even a first start.
Required == {"source", "closure", "network", "cpu", "memory", "pids", "scratch"}
Output == {"regular", "missing", "extra", "link", "special", "oversize", "partial", "foreign"}
VARIABLES controls, phase, leader, child, sealed, failure, sample, outcome
processes == <<leader, child>>
report == <<sample, outcome>>
vars == <<controls, phase, processes, sealed, failure, report>>

Init == /\ controls \in {Required} \cup {Required \ {x} : x \in Required}
        /\ phase = "reserved" /\ leader = "absent" /\ child = FALSE
        /\ sealed = FALSE /\ failure = "none"
        /\ sample = "unread" /\ outcome = "pending"

Launch == /\ phase = "reserved" /\ Required \subseteq controls
          /\ phase' = "running" /\ leader' = "live"
          /\ UNCHANGED <<controls, child, sealed, failure, report>>

\* The leader can exit successfully while a detached descendant is writing.
Fork == /\ leader = "live" /\ child' = TRUE
        /\ UNCHANGED <<controls, phase, leader, sealed, failure, report>>
ChildExit == /\ child /\ child' = FALSE
             /\ UNCHANGED <<controls, phase, leader, sealed, failure, report>>
Exit(status) == /\ leader = "live" /\ leader' = status
                /\ UNCHANGED <<controls, phase, child, sealed, failure, report>>

\* Sealing prevents new launches, not forks inside the existing process tree.
Drain(reason) ==
    /\ phase \in {"reserved", "running"}
    /\ reason # "none" \/ leader \in {"ok", "error"}
    /\ sealed' = TRUE /\ phase' = "draining" /\ failure' = reason
    /\ UNCHANGED <<controls, processes, report>>

Reap == /\ phase = "draining"
        /\ leader' = IF leader = "live" THEN "killed" ELSE leader
        /\ child' = FALSE
        /\ failure' = IF child /\ failure = "none" THEN "forced" ELSE failure
        /\ UNCHANGED <<controls, phase, sealed, report>>

Freeze == /\ phase = "draining" /\ sealed
          /\ leader # "live" /\ ~child
          /\ phase' = "frozen"
          /\ UNCHANGED <<controls, processes, sealed, failure, report>>

Collect(kind) ==
    /\ phase = "frozen"
    /\ sample' = kind /\ phase' = "collected"
    /\ outcome' = IF leader = "ok" /\ failure = "none" /\ kind = "regular"
                     THEN "observation" ELSE "quarantine"
    /\ UNCHANGED <<controls, processes, sealed, failure>>

Retire == /\ phase = "collected" /\ phase' = "retired"
          /\ UNCHANGED <<controls, processes, sealed, failure, report>>
Next == \/ Launch \/ Fork \/ ChildExit \/ (\E s \in {"ok", "error"} : Exit(s))
        \/ (\E r \in {"none", "timeout", "oom", "revoked", "setup"} : Drain(r))
        \/ Reap \/ Freeze \/ (\E k \in Output : Collect(k)) \/ Retire
        \/ UNCHANGED vars
Spec == Init /\ [][Next]_vars

Isolated == leader # "absent" => controls = Required
Quiet == phase \in {"frozen", "collected", "retired"} =>
    /\ sealed /\ leader # "live" /\ ~child
Admissible == outcome = "observation" =>
    /\ sample = "regular" /\ leader = "ok" /\ failure = "none"
Accounted == phase = "retired" => outcome \in {"quarantine", "observation"}
=============================================================================
