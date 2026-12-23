--------------------------- MODULE Evaluation ---------------------------
EXTENDS Evidence

\* Evidence.Check reconciles the four-slot bundle. These additional inputs
\* are protected observations, never candidate-selected requirements.
Challenges == {"clean", "dispute", "weaker", "unchecked", "unsupported", "gap",
               "counterexample", "divergence", "fasterWrong", "unmatched",
               "boundary", "slow", "noisy", "missedControl", "mixed"}
Policies == {"commissioned", "manual", "exhausted", "repeated"}
VARIABLES challenge, policy, generation, code, offered, claims
allVars == <<vars, challenge, policy, generation, code, offered, claims>>
Begin == /\ Init /\ challenge \in Challenges /\ policy \in Policies
         /\ scenario = "good" \/ challenge = "clean"
         /\ generation = 1 /\ code = "pending" /\ offered = FALSE /\ claims = 0

\* Matched lower-is-better metric, positive baseline 100, allowance 5%.
\* Deterministic measurements have equal lower and upper bounds.
Cost(lo, hi) == IF 100 * hi <= 105 * 100 THEN "ok"
                ELSE IF 100 * lo > 105 * 100 THEN "regression"
                ELSE "uncertain"
Interval(c) == CASE c \in {"slow", "mixed"} -> <<106,106>>
                 [] c = "boundary" -> <<105,105>>
                 [] c = "noisy" -> <<104,106>>
                 [] c = "fasterWrong" -> <<80,80>>
                 [] OTHER -> <<100,100>>

Diagnose ==
    LET bounds == Interval(challenge)
    IN CASE decision = "insufficient" -> "incomplete"
         [] decision = "infrastructure" -> "infrastructure"
         [] decision = "mismatch" -> "law_mismatch"
         [] OTHER ->
            IF challenge \in {"dispute", "mixed"} THEN "invalid_reference"
            ELSE IF challenge = "missedControl" THEN "invalid_grader"
            ELSE IF challenge = "unsupported" THEN "unsupported"
            ELSE IF challenge = "weaker" THEN "proof_unbound"
            ELSE IF challenge = "unchecked" THEN "model_unchecked"
            ELSE IF challenge = "gap" THEN "coverage_gap"
            ELSE IF challenge = "counterexample" THEN "property_failure"
            ELSE IF challenge \in {"divergence", "fasterWrong"} THEN "divergence"
            ELSE IF challenge = "unmatched" THEN "unmatched_cost"
            ELSE Cost(bounds[1], bounds[2])

CheckBundle == /\ Check
               /\ UNCHANGED <<challenge, policy, generation, code, offered, claims>>
Record == /\ phase = "graded" /\ code = "pending" /\ generation = 1
          /\ code' = Diagnose
          /\ UNCHANGED <<vars, challenge, policy, generation, offered, claims>>

\* Proposals have no authority. The scheduler rechecks the original subject
\* when claiming a repair and records at most one debit for this diagnostic.
Offer == /\ generation = 1 /\ code \in {"property_failure", "divergence", "regression"}
         /\ offered' = TRUE
         /\ UNCHANGED <<vars, challenge, policy, generation, code, claims>>
Claim == /\ offered /\ generation = 1 /\ policy = "commissioned" /\ claims = 0
         /\ claims' = claims + 1
         /\ UNCHANGED <<vars, challenge, policy, generation, code, offered>>

\* Keep the old decision and queued message visible for late replay.
Replace == /\ generation = 1 /\ generation' = 2
           /\ UNCHANGED <<vars, challenge, policy, code, offered, claims>>
Advance == CheckBundle \/ Record \/ Offer \/ Claim \/ Replace \/ UNCHANGED allVars
SpecEvaluation == Begin /\ [][Advance]_allVars
Eligible == code = "ok" /\ generation = 1

\* Independent expected decisions for the exercise, not calls to Diagnose.
Expected == CASE scenario = "lost" -> "infrastructure"
              [] scenario = "fault" -> "law_mismatch"
              [] scenario \notin {"good", "reverse"} -> "incomplete"
              [] OTHER -> [clean |-> "ok", boundary |-> "ok", slow |-> "regression",
                    noisy |-> "uncertain", unmatched |-> "unmatched_cost",
                    dispute |-> "invalid_reference", mixed |-> "invalid_reference",
                    weaker |-> "proof_unbound", unchecked |-> "model_unchecked",
                    unsupported |-> "unsupported", gap |-> "coverage_gap",
                    counterexample |-> "property_failure", divergence |-> "divergence",
                    fasterWrong |-> "divergence", missedControl |-> "invalid_grader"][challenge]
ExactDiagnosis == code # "pending" => code = Expected
SafeAcceptance == Eligible => generation = 1 /\ Expected = "ok"
Targeted == offered => scenario = "good" /\ challenge \in {"counterexample", "divergence", "fasterWrong", "slow"}
Authorized == claims > 0 => offered /\ policy = "commissioned" /\ claims = 1
NoLateClaim == [][generation = 2 => UNCHANGED claims]_allVars
=============================================================================
