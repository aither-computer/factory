module Evaluation {
  import Finite as F from "./Finite"
  import Evidence as E from "./Evidence"

  // Evidence.Check reconciles the bundle. These additional inputs are
  // protected observations, never requirements selected by the candidate.
  pure val Challenges = Set("clean", "dispute", "weaker", "unchecked", "unsupported", "gap",
                            "counterexample", "divergence", "fasterWrong", "unmatched",
                            "boundary", "slow", "noisy", "missedControl", "mixed")
  pure val Policies = Set("commissioned", "manual", "exhausted", "repeated")

  type State = {
    evidence: E::State, challenge: str, policy: str, generation: int, code: str, offered: bool, claims: int
  }

  pure val initial: Set[State] = E::initial.map(e =>
    Challenges.filter(c => e.scenario == "good" or c == "clean").map(c =>
      Policies.map(p => {
        evidence: e, challenge: c, policy: p, generation: 1, code: "pending", offered: false, claims: 0
      })
    ).flatten()
  ).flatten()

  // Matched lower-is-better metric, positive baseline 100, allowance 5%.
  // Deterministic measurements have equal lower and upper bounds.
  pure def Cost(lo: int, hi: int): str =
    if (100 * hi <= 105 * 100) "ok"
    else if (100 * lo > 105 * 100) "regression"
    else "uncertain"

  pure def Interval(c: str): (int, int) =
    if (Set("slow", "mixed").contains(c)) (106, 106)
    else if (c == "boundary") (105, 105)
    else if (c == "noisy") (104, 106)
    else if (c == "fasterWrong") (80, 80)
    else (100, 100)

  pure def Diagnose(s: State): str = {
    val c = s.challenge
    if (s.evidence.decision == "insufficient") "incomplete"
    else if (s.evidence.decision == "infrastructure") "infrastructure"
    else if (s.evidence.decision == "mismatch") "law_mismatch"
    else if (Set("dispute", "mixed").contains(c)) "invalid_reference"
    else if (c == "missedControl") "invalid_grader"
    else if (c == "unsupported") "unsupported"
    else if (c == "weaker") "proof_unbound"
    else if (c == "unchecked") "model_unchecked"
    else if (c == "gap") "coverage_gap"
    else if (c == "counterexample") "property_failure"
    else if (Set("divergence", "fasterWrong").contains(c)) "divergence"
    else if (c == "unmatched") "unmatched_cost"
    else {
      val bounds = Interval(c)
      Cost(bounds._1, bounds._2)
    }
  }

  pure def CheckBundle(s: State): Set[State] =
    E::Check(s.evidence).map(e => s.with("evidence", e))

  pure def Record(s: State): Set[State] =
    if (s.evidence.phase == "graded" and s.code == "pending" and s.generation == 1)
      Set(s.with("code", Diagnose(s)))
    else Set()

  // Proposals have no authority. Claim rechecks the original subject and
  // records at most one debit for this diagnostic.
  pure def Offer(s: State): Set[State] =
    if (s.generation == 1 and Set("property_failure", "divergence", "regression").contains(s.code))
      Set(s.with("offered", true))
    else Set()

  pure def Claim(s: State): Set[State] =
    if (s.offered and s.generation == 1 and s.policy == "commissioned" and s.claims == 0)
      Set(s.with("claims", s.claims + 1))
    else Set()

  // Keep the old decision and queued message visible for late replay.
  pure def Replace(s: State): Set[State] =
    if (s.generation == 1) Set(s.with("generation", 2)) else Set()

  pure def Next(s: State): Set[State] =
    CheckBundle(s).union(Record(s)).union(Offer(s)).union(Claim(s)).union(Replace(s)).union(Set(s))

  pure def Eligible(s: State): bool = s.code == "ok" and s.generation == 1

  // Expected decisions are independent of Diagnose and the interval tests.
  pure val Verdicts = Map(
    "clean" -> "ok", "boundary" -> "ok", "slow" -> "regression",
    "noisy" -> "uncertain", "unmatched" -> "unmatched_cost",
    "dispute" -> "invalid_reference", "mixed" -> "invalid_reference",
    "weaker" -> "proof_unbound", "unchecked" -> "model_unchecked",
    "unsupported" -> "unsupported", "gap" -> "coverage_gap",
    "counterexample" -> "property_failure", "divergence" -> "divergence",
    "fasterWrong" -> "divergence", "missedControl" -> "invalid_grader"
  )

  pure def Expected(s: State): str =
    if (s.evidence.scenario == "lost") "infrastructure"
    else if (s.evidence.scenario == "fault") "law_mismatch"
    else if (not(Set("good", "reverse").contains(s.evidence.scenario))) "incomplete"
    else Verdicts.get(s.challenge)

  pure def FirstDecision(s: State): bool = E::FirstDecision(s.evidence)
  pure def ExactDiagnosis(s: State): bool =
    (s.code != "pending").implies(s.code == Expected(s))
  pure def SafeAcceptance(s: State): bool =
    Eligible(s).implies(s.generation == 1 and Expected(s) == "ok")
  pure def Targeted(s: State): bool = s.offered.implies(and {
    s.evidence.scenario == "good",
    Set("counterexample", "divergence", "fasterWrong", "slow").contains(s.challenge)
  })
  pure def Authorized(s: State): bool =
    (s.claims > 0).implies(s.offered and s.policy == "commissioned" and s.claims == 1)

  pure def safe(s: State): bool = and {
    FirstDecision(s), ExactDiagnosis(s), SafeAcceptance(s), Targeted(s), Authorized(s)
  }

  // Supersession preserves historical debits but forbids a new charge.
  pure def NoLateClaim(s: State, t: State): bool =
    (s.generation == 2).implies(t.claims == s.claims)
  pure def edge(s: State, t: State): bool = NoLateClaim(s, t)

  var state: State
  action init = {
    nondet s = initial.oneOf()
    state' = s
  }
  action step = {
    nondet t = Next(state).oneOf()
    state' = t
  }
  val safety = safe(state)

  pure def witnesses(seen: Set[State]): bool = and {
    assert(seen.exists(s => Eligible(s) and s.challenge == "boundary")),
    assert(seen.exists(s => s.code == "invalid_reference" and s.challenge == "mixed")),
    assert(seen.exists(s => s.code == "divergence" and s.challenge == "fasterWrong" and s.claims == 1)),
    assert(seen.exists(s => s.code == "regression" and s.claims == 1 and s.generation == 2)),
    assert(seen.exists(s => s.offered and s.generation == 2 and s.claims == 0)),
    assert(seen.exists(s => s.policy == "exhausted" and s.offered and s.claims == 0))
  }

  run exhaustiveTest = assert(F::check(initial, Next, safe, edge, 688, 6, witnesses))
}
