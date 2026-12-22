----------------------------- MODULE Recovery -----------------------------
EXTENDS Delivery

\* One immutable submission. Its integration input can return to the same
\* source bytes. Host identity is not an authorization or an attempt ID.
Sources == <<"original", "updated", "original">>
Machines == {"one", "two"}
Limit == 2
VARIABLES generation, attempt, machine, reports, selected, requests,
          committed, writer, effects, reply, replayBody

cursor == <<generation, attempt, machine>>
history == <<reports, selected, requests>>
journal == <<committed, writer, effects, reply, replayBody>>
state == <<vars, cursor, history, journal>>
Tag == <<Current, generation, attempt>>

Begin ==
    /\ Init
    /\ generation = 1 /\ attempt = 1 /\ machine = "one"
    /\ reports = {} /\ selected = None /\ requests = {}
    /\ committed = None /\ writer = "absent" /\ effects = 0
    /\ reply = "idle" /\ replayBody = None

\* Fix the author and evaluator to different principals. Both machines can
\* resume the same authorized role. Delivery separately checks lease expiry.
Prepare ==
    /\ Claim("A") \/ (\E t \in tickets : Submit(t)) \/ (attempt <= Limit /\ Start("B"))
    /\ UNCHANGED <<cursor, history, journal>>

Produce(result) ==
    /\ phase = "running"
    /\ ~\E m \in reports : m[1] = Tag
    /\ reports' = reports \cup {<<Tag, result>>}
    /\ UNCHANGED <<vars, cursor, selected, requests, journal>>

Accept(m) ==
    /\ m[1][1] = Current
    /\ m[1][2] = generation
    /\ m[1][3] = attempt
    /\ Finish(m[2])
    /\ selected' = m[1]
    /\ UNCHANGED <<cursor, reports, requests, journal>>

\* Unaccepted reports remain deliverable. After durable acceptance, handoff
\* changes only the machine: it does not grant another evaluation attempt.
Handoff(other) ==
    /\ other # machine /\ machine' = other
    /\ phase \in {"running", "checked", "reviewed", "merged"}
    /\ IF phase = "running"
          THEN /\ Interrupt /\ attempt' = attempt + 1
          ELSE UNCHANGED <<vars, attempt>>
    /\ UNCHANGED <<generation, history, journal>>

\* A separate owner decision changes the input and withdraws all authority
\* atomically. Rollback advances the generation instead of rewinding it.
Replace ==
    /\ generation < 3 /\ phase \in {"running", "checked", "reviewed"}
    /\ generation' = generation + 1 /\ rev' = Sources[generation + 1]
    /\ attempt' = 1 /\ phase' = "candidate"
    /\ run' = None /\ judge' = "absent" /\ selected' = None
    /\ proof' = None /\ approval' = None /\ perf' = "absent"
    /\ UNCHANGED <<lease, author, submitted, machine, reports, requests, releaseGrant, journal>>

Queue ==
    /\ Review
    /\ requests' = requests \cup {Tag}
    /\ UNCHANGED <<cursor, reports, selected, journal>>

\* The provider's durable effect and operation record are one transition.
\* The caller deliberately has no acknowledgement yet.
Apply(q) ==
    /\ q = Tag
    /\ Merge
    /\ committed' = q /\ writer' = machine /\ effects' = effects + 1
    /\ reply' = "unknown"
    /\ UNCHANGED <<cursor, history, replayBody>>

\* Same operation ID, either identical or conflicting request body. Look up
\* the committed result, never issue the external write a second time.
Replay(body) ==
    /\ phase = "merged"
    /\ replayBody' = body
    /\ reply' = IF body = committed THEN "applied" ELSE "conflict"
    /\ effects' = effects
    /\ UNCHANGED <<vars, cursor, history, committed, writer>>

Advance == \/ Prepare
           \/ (\E result \in {"pass", "slow", "incomplete"} : Produce(result))
           \/ (\E m \in reports : Accept(m))
           \/ (\E other \in Machines : Handoff(other))
           \/ Replace \/ Queue
           \/ (\E q \in requests : Apply(q))
           \/ (\E body \in requests \cup {<<"different">>} : Replay(body))
           \/ UNCHANGED state
SpecRecovery == Begin /\ [][Advance]_state

CurrentEvidence == phase \in {"checked", "reviewed", "merged"} =>
    /\ selected = <<Current, generation, attempt>>
    /\ <<selected, IF proof = None THEN "incomplete"
                    ELSE IF perf = "pass" THEN "pass" ELSE "slow">> \in reports
NoResurrection == phase \in {"candidate", "running"} =>
    /\ selected = None /\ proof = None /\ approval = None /\ perf = "absent"
WithinBudget == attempt > Limit => phase = "candidate"
CurrentWrite == phase = "merged" =>
    /\ committed = <<Current, generation, attempt>>
    /\ committed \in requests /\ <<committed, "pass">> \in reports
SingleEffect == effects = IF phase = "merged" THEN 1 ELSE 0
ReplayResult == replayBody # None =>
    reply = IF replayBody = Tag THEN "applied" ELSE "conflict"
=============================================================================
