---------------------------- MODULE Handoff ----------------------------
EXTENDS Naturals, FiniteSets

\* One shared slot, two successive epochs. An epoch identifies one immutable
\* reservation and launch request in this single-packet exercise.
Epochs == 1..2
VARIABLES epoch, pool, tickets, orders, starts, running, sealed, stops,
          notices, host, lostAt, submitted, late
remote == <<tickets, orders, starts, running, sealed, stops, late>>
client == <<notices, host, lostAt>>
vars == <<epoch, pool, remote, client, submitted>>

Init == /\ epoch = 0 /\ pool = "free" /\ tickets = {} /\ orders = {}
        /\ starts = [e \in Epochs |-> 0] /\ running = {} /\ sealed = {} /\ stops = {}
        /\ notices = {} /\ host = "first" /\ lostAt = "never" /\ submitted = 0
        /\ late = FALSE

Reserve ==
    /\ host # "offline" /\ pool = "free" /\ epoch < 2 /\ submitted = 0
    /\ epoch' = epoch + 1 /\ pool' = "held"
    /\ UNCHANGED <<remote, client, submitted>>

Grant ==
    /\ host # "offline" /\ pool = "held"
    /\ tickets' = tickets \cup {epoch}
    /\ UNCHANGED <<epoch, pool, orders, starts, running, sealed, stops, late, client, submitted>>

\* The last authorization check precedes admission. Already admitted orders
\* may still arrive at the runner during shutdown. They stay replayable.
Admit ==
    /\ host # "offline" /\ pool = "held" /\ epoch \in tickets
    /\ orders' = orders \cup {epoch}
    /\ UNCHANGED <<epoch, pool, tickets, starts, running, sealed, stops, late, client, submitted>>

Deliver(e) ==
    /\ e \notin sealed /\ starts[e] = 0
    /\ starts' = [starts EXCEPT ![e] = @ + 1] /\ running' = running \cup {e}
    /\ late' = (pool = "draining")
    /\ UNCHANGED <<epoch, pool, tickets, orders, sealed, stops, client, submitted>>

Observe(e) ==
    /\ host # "offline" /\ starts[e] > 0
    /\ notices' = notices \cup {e}
    /\ UNCHANGED <<epoch, pool, remote, host, lostAt, submitted>>

Submit(e) ==
    /\ host # "offline" /\ pool = "held" /\ e = epoch
    /\ submitted' = e /\ pool' = "draining"
    /\ UNCHANGED <<epoch, remote, client>>

Crash ==
    /\ host = "first" /\ pool = "held" /\ epoch = 1
    /\ host' = "offline" /\ notices' = {}
    /\ lostAt' = CASE epoch \notin tickets -> "reservation"
                     [] epoch \notin orders -> "ticket"
                     [] starts[epoch] = 0 -> "inFlight"
                     [] OTHER -> "started"
    /\ UNCHANGED <<epoch, pool, remote, submitted>>
Resume == /\ host = "offline" /\ host' = "second"
          /\ UNCHANGED <<epoch, pool, remote, notices, lostAt, submitted>>

Fence == /\ pool = "held" /\ pool' = "draining"
         /\ UNCHANGED <<epoch, remote, client, submitted>>
Seal == /\ pool = "draining" /\ sealed' = sealed \cup {epoch}
        /\ UNCHANGED <<epoch, pool, tickets, orders, starts, running, stops, late, client, submitted>>
Stop == /\ pool = "draining" /\ epoch \in sealed
        /\ running' = running \ {epoch} /\ stops' = stops \cup {epoch}
        /\ UNCHANGED <<epoch, pool, tickets, orders, starts, sealed, late, client, submitted>>
Release(e) ==
    /\ pool = "draining" /\ e = epoch
    /\ pool' = "free"
    /\ UNCHANGED <<epoch, remote, client, submitted>>

Next == \/ Reserve \/ Grant \/ Admit \/ Crash \/ Resume \/ Fence \/ Seal \/ Stop
        \/ (\E e \in orders : Deliver(e))
        \/ (\E e \in Epochs : Observe(e))
        \/ (\E e \in notices : Submit(e))
        \/ (\E e \in stops : Release(e))
        \/ UNCHANGED vars
Spec == Init /\ [][Next]_vars

Ticketed == orders \subseteq tickets
LaunchOnce == \A e \in Epochs : starts[e] <= 1
StopIsFinal == stops \subseteq sealed /\ stops \cap running = {}
NoEarlyReuse == /\ (pool = "free" => epoch = 0 \/ epoch \in stops)
                /\ (epoch = 2 => 1 \in stops)
                /\ \A e \in running : e = epoch /\ pool # "free"
SubmittedCurrent == submitted # 0 => submitted = epoch /\ submitted \in tickets
=============================================================================
