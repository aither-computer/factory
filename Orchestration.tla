------------------------- MODULE Orchestration -------------------------
EXTENDS Naturals, FiniteSets

\* One root assignment. Review may start beside verification but cannot
\* substitute for it. 'alias' is controlled by the implementation worker.
Roles == {"build", "verify", "review"}
Actors(r) == CASE r = "build" -> {"worker"}
               [] r = "verify" -> {"examiner", "alternate", "alias"}
               [] OTHER -> {"reader", "alias", "examiner"}
Controls(a) == IF a = "alias" THEN "worker" ELSE a
Dimensions == {"tokens", "compute", "money"}
Price == [build |-> [tokens |-> 2, compute |-> 1, money |-> 2],
          verify |-> [tokens |-> 1, compute |-> 2, money |-> 1],
          review |-> [tokens |-> 1, compute |-> 1, money |-> 2]]
Limit == [tokens |-> 8, compute |-> 8, money |-> 10]
Tight == [tokens |-> 3, compute |-> 3, money |-> 4]
Empty == [r \in Roles |-> "none"]
Zero == [d \in Dimensions |-> 0]

VARIABLES short, sample, generation, active, selected, source, done,
          prior, charged, authorizer, approval
vars == <<short, sample, generation, active, selected, source, done,
          prior, charged, authorizer, approval>>
eligible == approval # 0
Cap(d) == IF short = d THEN Tight[d] ELSE Limit[d]
Init == /\ short \in Dimensions \cup {"none"}
        /\ sample \in {"good", "hiddenFault", "newFault"}
        /\ generation = 1 /\ active = "original" /\ authorizer = "none"
        /\ selected = Empty /\ source = Empty /\ done = {}
        /\ prior = {} /\ charged = Zero /\ approval = 0

Started == {r \in Roles : selected[r] # "none"}
Live == Started \ done
Independent(a) == \A q \in Started : Controls(selected[q]) # Controls(a)
Start(r, a, context) ==
    /\ r \notin Started /\ (r = "build" \/ "build" \in done)
    /\ Independent(a) /\ context \in {"pinned", "direct"}
    /\ \A d \in Dimensions : charged[d] + Price[r][d] <= Cap(d)
    /\ charged' = [d \in Dimensions |-> charged[d] + Price[r][d]]
    /\ selected' = [selected EXCEPT ![r] = a]
    /\ source' = [source EXCEPT ![r] = context]
    /\ UNCHANGED <<short, sample, generation, active, done, prior, authorizer, approval>>
Finish(r) ==
    /\ r \in Live /\ done' = done \cup {r}
    /\ UNCHANGED <<short, sample, generation, active, selected, source,
                    prior, charged, authorizer, approval>>

\* A proposal can match all visible qualification controls and still be
\* permissive on a novel input. The incumbent is evaluated independently.
Incumbent == sample # "hiddenFault"
Additional == active # "tighter" \/ sample # "newFault"
Decide(g) ==
    /\ done = Roles /\ g = generation /\ Incumbent /\ Additional
    /\ approval' = g
    /\ UNCHANGED <<short, sample, generation, active, selected, source,
                    done, prior, charged, authorizer>>

\* One independently reviewed policy addition between quiescent attempts.
\* In-flight external messages are represented by a late eligibility request.
Adopt(who, proposal) ==
    /\ generation = 1 /\ Live = {} /\ who = "owner"
    /\ proposal # "failedControls"
    /\ generation' = 2 /\ active' = proposal /\ authorizer' = who
    /\ prior' = Started /\ selected' = Empty /\ source' = Empty
    /\ done' = {} /\ approval' = 0
    /\ UNCHANGED <<short, sample, charged>>

Next == \/ \E r \in Roles : \E a \in Actors(r), c \in {"pinned", "direct", "stale"} : Start(r,a,c)
        \/ \E r \in Roles : Finish(r)
        \/ \E g \in 1..generation : Decide(g)
        \/ \E w \in {"owner", "worker"}, p \in {"tighter", "overfit", "failedControls"} : Adopt(w,p)
        \/ UNCHANGED vars
Spec == Init /\ [][Next]_vars

\* Literal expected principals and charges, independent of dispatch filters.
Separated == /\ selected["build"] \in {"none", "worker"}
             /\ selected["verify"] \in {"none", "examiner", "alternate"}
             /\ selected["review"] \in {"none", "reader", "examiner"}
             /\ (selected["review"] = "examiner" => selected["verify"] # "examiner")
ReadyInputs == /\ (Started \ {"build"} # {} => "build" \in done)
               /\ \A r \in Started : source[r] \in {"pinned", "direct"}
Count(r) == Cardinality({i \in 1..2 : r \in <<prior, Started>>[i]})
Balanced == /\ charged.tokens = 2*Count("build") + Count("verify") + Count("review")
            /\ charged.compute = Count("build") + 2*Count("verify") + Count("review")
            /\ charged.money = 2*Count("build") + Count("verify") + 2*Count("review")
            /\ \A d \in Dimensions : charged[d] <= Cap(d)
Protected == generation = 2 => authorizer = "owner" /\ active \in {"tighter", "overfit"}
Current == eligible => done = Roles /\ approval = generation
NoWeaker == eligible => sample # "hiddenFault" /\ ~(active = "tighter" /\ sample = "newFault")
========================================================================
