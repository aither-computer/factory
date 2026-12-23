-------------------------- MODULE Rehearsal --------------------------
EXTENDS Evaluation

\* Each turn is a separate single-candidate Delivery, Runner and Evaluation
\* instance. Local ticket numbers can collide: only the full tag is portable.
VARIABLES live, tickets, epoch, author, submitted, rev, stage,
          run, judge, proof, perf, approval, releaseGrant
D == INSTANCE Delivery WITH phase <- stage
VARIABLES controls, sandbox, leader, child, sealed, failure, sample, outcome
R == INSTANCE Runner WITH phase <- sandbox
VARIABLES authorized, turn, debit, reports, received, reviews, signed,
          baseMoved, provider
root == <<authorized, turn, debit, reports, received, reviews, signed, baseMoved, provider>>
\* Bind local variables directly for TLC's UNCHANGED and stutter checks.
delivery == <<live, tickets, epoch, author, submitted, rev, stage,
              run, judge, proof, perf, approval, releaseGrant>>
runner == <<controls, sandbox, leader, child, sealed, failure, sample, outcome>>
state == <<root, delivery, runner, allVars>>
Tag == <<turn, D!Current>>

\* Factory issue 1 supplies the design question, not an executable ticket.
\* Other evidence passes; performance is the discriminating observation.
FreshRun == /\ D!Init /\ R!Init /\ Begin
            /\ controls = R!Required /\ scenario = "good"
            /\ policy \in {"commissioned", "manual"}
InitDrill == /\ FreshRun /\ challenge = "slow" /\ authorized = FALSE
             /\ turn = 1 /\ debit = 0 /\ reports = {} /\ received = D!None
             /\ reviews = {} /\ signed = D!None /\ baseMoved = FALSE
             /\ provider \in {"positive", "missing"}
Commission == /\ ~authorized /\ authorized' = TRUE
              /\ UNCHANGED <<turn, debit, reports, received, reviews, signed,
                              baseMoved, provider, delivery, runner, allVars>>
Prepare == /\ authorized
           /\ D!Claim("A") \/ (\E t \in tickets : D!Submit(t)) \/ D!Start("B")
           /\ UNCHANGED <<root, runner, allVars>>
Execute == /\ stage = "running"
           /\ R!Launch \/ R!Exit("ok") \/ R!Drain("none") \/ R!Freeze
              \/ R!Collect("regular") \/ R!Collect("partial") \/ R!Retire
           /\ UNCHANGED <<root, delivery, allVars>>
Assess == /\ stage = "running" /\ sandbox = "retired" /\ outcome = "observation"
          /\ CheckBundle \/ Record
          /\ reports' = IF code' = "pending" THEN reports ELSE reports \cup {<<Tag, code'>>}
          /\ UNCHANGED <<authorized, turn, debit, received, reviews, signed,
                          baseMoved, provider, delivery, runner>>

\* A correct but slow report can receive a code review, never a merge.
Receive(m) == /\ m[1] = Tag /\ code # "pending"
              /\ D!Finish(IF m[2] = "ok" THEN "pass"
                          ELSE IF m[2] = "regression" THEN "slow" ELSE "incomplete")
              /\ received' = m[1]
              /\ UNCHANGED <<authorized, turn, debit, reports, reviews, signed,
                              baseMoved, provider, runner, allVars>>
Sign == /\ stage = "checked" /\ reviews' = reviews \cup {Tag}
        /\ UNCHANGED <<authorized, turn, debit, reports, received, signed,
                        baseMoved, provider, delivery, runner, allVars>>
Review(t) == /\ t = Tag /\ D!Review /\ signed' = t
             /\ UNCHANGED <<authorized, turn, debit, reports, received, reviews,
                             baseMoved, provider, runner, allVars>>

\* Keep charges and stale mail across the boundary, not role-local state.
Propose == /\ stage \in {"checked", "reviewed"} /\ Offer
           /\ UNCHANGED <<root, delivery, runner>>
Charge == /\ turn = 1 /\ debit = 0 /\ ~baseMoved /\ Claim /\ debit' = debit + 1
          /\ UNCHANGED <<authorized, turn, reports, received, reviews, signed,
                          baseMoved, provider, delivery, runner>>
Repair == /\ turn = 1 /\ claims = 1 /\ ~baseMoved
          \* Bind the fresh local variables directly; FreshStart checks them
          \* against the original component initial predicates on entry.
          /\ tickets' = {} /\ author' = "absent" /\ submitted' = D!None /\ stage' = "open"
          /\ run' = D!None /\ judge' = "absent" /\ proof' = D!None
          /\ perf' = "absent" /\ approval' = D!None
          /\ sandbox' = "reserved" /\ leader' = "absent" /\ sealed' = FALSE
          /\ sample' = "unread" /\ outcome' = "pending"
          /\ phase' = "received" /\ decision' = "pending" /\ code' = "pending"
          /\ offered' = FALSE /\ claims' = 0 /\ challenge' \in {"boundary", "slow"}
          /\ UNCHANGED <<live, epoch, rev, releaseGrant, controls, child, failure,
                          scenario, change, kept, retry, generation, policy>>
          /\ turn' = 2 /\ received' = D!None /\ signed' = D!None
          /\ UNCHANGED <<authorized, debit, reports, reviews, baseMoved, provider>>
Drift == /\ stage = "reviewed" /\ baseMoved' = TRUE
         /\ UNCHANGED <<authorized, turn, debit, reports, received, reviews, signed,
                         provider, delivery, runner, allVars>>
Integrate == /\ ~baseMoved /\ provider = "positive" /\ D!Merge
             /\ UNCHANGED <<root, runner, allVars>>
DrillStep == \/ Commission \/ Prepare \/ Execute \/ Assess \/ Propose \/ Charge \/ Repair
             \/ (\E m \in reports : Receive(m)) \/ Sign \/ (\E t \in reviews : Review(t))
             \/ Drift \/ Integrate \/ UNCHANGED state
SpecDrill == InitDrill /\ [][DrillStep]_state

\* Only the creation of a new instance can reset a component.
Components == [][turn' = turn + 1 \/ (D!Next /\ R!Next /\ Advance)]_state
DriftFence == [][baseMoved => UNCHANGED <<turn, debit>>]_state
Commissioned == tickets # {} => authorized
FreshStart == stage = "open" /\ tickets = {} => FreshRun
Collected == phase = "graded" => sandbox = "retired" /\ outcome = "observation"
Paid == /\ debit <= 1 /\ (debit = 1 => policy = "commissioned")
        /\ (turn = 2 => debit = 1 /\ \E m \in reports : m[1][1] = 1 /\ m[2] = "regression")
BoundReport == stage \in {"checked", "reviewed", "merged"} =>
    /\ received = Tag /\ <<Tag,code>> \in reports
    /\ perf = IF challenge = "boundary" THEN "pass" ELSE "fail"
BoundReview == stage \in {"reviewed", "merged"} => signed = Tag /\ Tag \in reviews
Admitted == stage = "merged" =>
    /\ turn = 2 /\ challenge = "boundary" /\ code = "ok"
    /\ ~baseMoved /\ provider = "positive" /\ releaseGrant = D!None
ComponentSafety == /\ D!Fenced /\ D!Independent /\ D!Fresh /\ D!Complete /\ D!Qualified
                   /\ R!Quiet /\ R!Admissible /\ ExactDiagnosis /\ Authorized /\ Targeted
=======================================================================
