---------------------------- MODULE Scheduler ----------------------------
EXTENDS Naturals, FiniteSets

\* Lower packet numbers rank first. Packet 2 consumes 1; 1 and 3 share
\* a repository; 3 and 4 share an output across repository boundaries.
Packets == 1..4
Workers == {"east", "west"}
Needs == <<{}, {1}, {}, {}>>
Keys == <<{"A"}, {"B"}, {"A", "output"}, {"C", "output"}>>
Units == <<1, 2, 2, 1>>
Capacity == 3
Budget == 7
Limit == 2

VARIABLES mode, phase, owner, epoch, expired, accepted, charged
vars == <<mode, phase, owner, epoch, expired, accepted, charged>>
Init == /\ mode \in {"healthy", "lossy"}
        /\ phase = [p \in Packets |-> "waiting"]
        /\ owner = [p \in Packets |-> "none"]
        /\ epoch = [p \in Packets |-> 0]
        /\ expired = [p \in Packets |-> 0]
        /\ accepted = [p \in Packets |-> 0]
        /\ charged = 0

Complete == {p \in Packets : phase[p] = "done"}
Held == {p \in Packets : phase[p] \in {"active", "draining"}}
Available == Workers \ {owner[p] : p \in Held}
Double == {p \in Packets : Units[p] = 2}
Slots(S) == Cardinality(S) + Cardinality(S \cap Double)
Fits(p) == /\ phase[p] = "waiting" /\ epoch[p] < Limit
           /\ Needs[p] \subseteq Complete
           /\ \A q \in Held : Keys[p] \cap Keys[q] = {}
           /\ Slots(Held) + Units[p] <= Capacity
           /\ charged + Units[p] <= Budget
Ready == {p \in Packets : Fits(p)}

\* Ranking is advisory until the conditional reservation. The charge is a
\* non-refundable upper bound, not a worker's estimate of actual usage.
Claim(p, w) ==
    /\ \A q \in Ready : p <= q
    /\ phase' = [phase EXCEPT ![p] = "active"]
    /\ owner' = [owner EXCEPT ![p] = w]
    /\ epoch' = [epoch EXCEPT ![p] = @ + 1]
    /\ charged' = charged + Units[p]
    /\ UNCHANGED <<mode, expired, accepted>>

\* Expiry fences publication immediately but cannot attest process exit.
Expire(p) ==
    /\ mode = "lossy" /\ phase[p] = "active"
    /\ phase' = [phase EXCEPT ![p] = "draining"]
    /\ expired' = [expired EXCEPT ![p] = epoch[p]]
    /\ UNCHANGED <<mode, owner, epoch, accepted, charged>>

Stopped(p) ==
    /\ phase[p] = "draining"
    /\ phase' = [phase EXCEPT ![p] = "waiting"]
    /\ owner' = [owner EXCEPT ![p] = "none"]
    /\ UNCHANGED <<mode, epoch, expired, accepted, charged>>

\* Any issued epoch can arrive late. Accept abstracts independent completion
\* of the required decision, not a worker declaring its own result correct.
Accept(p, e) ==
    /\ phase[p] = "active" /\ e = epoch[p]
    /\ phase' = [phase EXCEPT ![p] = "done"]
    /\ accepted' = [accepted EXCEPT ![p] = e]
    /\ UNCHANGED <<mode, owner, epoch, expired, charged>>

Quiescent == Held = {} /\ Ready = {}
Step == \/ (\E p \in Ready, w \in Available : Claim(p, w))
        \/ (\E p \in Packets : Expire(p) \/ Stopped(p) \/
                (\E e \in 1..epoch[p] : Accept(p, e)))
Next == Step \/ (Quiescent /\ UNCHANGED vars)
Spec == Init /\ [][Next]_vars /\ WF_vars(Step)

\* Count physical occupants independently of the scheduler's Held filter.
Occupants == {p \in Packets : owner[p] # "none" /\ phase[p] # "done"}
Exclusive == \A p,q \in Occupants : p # q => owner[p] # owner[q]
Disjoint == /\ ~({1,3} \subseteq Occupants) /\ ~({3,4} \subseteq Occupants)
Precedence == epoch[2] > 0 => phase[1] = "done"
WithinCapacity == Slots(Occupants) <= Capacity
Conserved == /\ charged <= Budget
             /\ charged = epoch[1] + 2 * epoch[2] + 2 * epoch[3] + epoch[4]
Fenced == \A p \in Packets :
    /\ epoch[p] <= Limit
    /\ (phase[p] = "done" => accepted[p] = epoch[p] /\ accepted[p] > expired[p])

Settles == <>Quiescent
HealthyCompletes == (mode = "healthy") => <>(Complete = Packets)
=============================================================================
