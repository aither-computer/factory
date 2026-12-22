----------------------------- MODULE Delivery -----------------------------
EXTENDS Naturals, FiniteSets

\* One exclusive packet. A submitted candidate outlives its writer's lease.
Workers == {"A", "B"}
Changes == {"head", "base", "contract", "grader"}
\* Absent subjects are tuples too. TLC compares only like-valued domains.
None == <<>>
VARIABLES live, tickets, epoch, author, submitted, rev, phase,
          run, judge, proof, perf, approval, releaseGrant
lease == <<live, tickets, epoch>>
packet == <<author, submitted, rev>>
evidence == <<run, judge, proof, perf, approval>>
vars == <<lease, packet, phase, evidence, releaseGrant>>
Current == <<submitted, rev>>

Init ==
    /\ live = {} /\ tickets = {} /\ epoch = 1
    /\ author = "absent" /\ submitted = None /\ rev = "original"
    /\ phase = "open" /\ releaseGrant = None
    /\ run = None /\ judge = "absent" /\ proof = None /\ perf = "absent" /\ approval = None

Claim(w) ==
    /\ phase = "open" /\ live = {}
    /\ live' = live \cup {w}
    /\ tickets' = tickets \cup {<<w, epoch>>}
    /\ UNCHANGED <<epoch, packet, phase, evidence, releaseGrant>>

Expire ==
    /\ phase = "open" /\ live # {} /\ epoch = 1
    /\ epoch' = 2 /\ live' = {}
    /\ UNCHANGED <<tickets, packet, phase, evidence, releaseGrant>>

Submit(t) ==
    /\ phase = "open" /\ t[1] \in live /\ t[2] = epoch
    /\ author' = t[1] /\ submitted' = t /\ live' = {}
    /\ phase' = "candidate"
    /\ UNCHANGED <<tickets, epoch, rev, evidence, releaseGrant>>

Start(j) ==
    /\ phase = "candidate" /\ j # author
    /\ run' = Current /\ judge' = j /\ phase' = "running"
    /\ UNCHANGED <<lease, packet, proof, perf, approval, releaseGrant>>

\* A change during evaluation leaves the old job in flight, not a fresh pass.
Change(r) ==
    /\ phase \in {"running", "checked", "reviewed"} /\ rev = "original"
    /\ rev' = r /\ phase' = IF phase = "running" THEN "running" ELSE "candidate"
    /\ proof' = None /\ perf' = "absent" /\ approval' = None
    /\ UNCHANGED <<lease, author, submitted, run, judge, releaseGrant>>

Finish(result) ==
    /\ phase = "running" /\ run = Current
    /\ phase' = "checked"
    /\ proof' = IF result \in {"pass", "slow"} THEN run ELSE None
    /\ perf' = IF result = "slow" THEN "fail" ELSE IF result = "pass" THEN "pass" ELSE "absent"
    /\ UNCHANGED <<lease, packet, run, judge, approval, releaseGrant>>

\* A lost or stale job cannot produce evidence. A new job can be started.
Interrupt ==
    /\ phase = "running" /\ phase' = "candidate"
    /\ run' = None /\ judge' = "absent"
    /\ UNCHANGED <<lease, packet, proof, perf, approval, releaseGrant>>

Review ==
    /\ phase = "checked" /\ proof = Current
    /\ phase' = "reviewed" /\ approval' = Current
    /\ UNCHANGED <<lease, packet, run, judge, proof, perf, releaseGrant>>

Merge ==
    /\ phase = "reviewed" /\ perf = "pass"
    /\ phase' = "merged"
    /\ UNCHANGED <<lease, packet, evidence, releaseGrant>>

Authorize ==
    /\ phase = "merged" /\ releaseGrant = None
    /\ releaseGrant' = Current
    /\ UNCHANGED <<lease, packet, phase, evidence>>

Release ==
    /\ phase = "merged" /\ releaseGrant = Current
    /\ phase' = "released"
    /\ UNCHANGED <<lease, packet, evidence, releaseGrant>>

Next == \/ \E w \in Workers : Claim(w) \/ Start(w)
        \/ Expire \/ (\E t \in tickets : Submit(t))
        \/ \E r \in Changes : Change(r)
        \/ \E result \in {"pass", "slow", "incomplete"} : Finish(result)
        \/ Interrupt \/ Review \/ Merge \/ Authorize \/ Release
        \/ UNCHANGED vars
Spec == Init /\ [][Next]_vars

Exclusive == Cardinality(live) <= 1
Fenced == phase # "open" => submitted = <<author, epoch>> /\ submitted \in tickets
Independent == judge # "absent" => judge # author
Fresh == /\ (phase = "checked" => run = Current)
         /\ (proof # None => proof = Current)
         /\ (approval # None => approval = Current)
         /\ (phase \in {"candidate", "running"} => proof = None /\ perf = "absent" /\ approval = None)
Complete == phase \in {"reviewed", "merged", "released"} => proof = Current /\ approval = Current
Qualified == phase \in {"merged", "released"} => perf = "pass"
SeparateRelease == phase = "released" => releaseGrant = Current
=============================================================================
