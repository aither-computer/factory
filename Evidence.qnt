module Evidence {
  import Finite as F from "./Finite"
  // One resolved manifest. Keep observations in a list: indexing them by ID
  // before validation could silently discard a duplicate.
  pure val Slots = Set("law", "oracle", "observed", "compare")
  pure val Changes = Set("compiler", "fixture", "contract", "unknown")
  pure val Cases = Set("good", "reverse", "foreign", "stale", "wrongIssuer", "wrongAttempt",
                       "missing", "duplicate", "extra", "substitute", "empty", "fault", "lost")
  pure val Modes = Set("old", "missingLast", "recheck")

  type State = {
    scenario: str, change: str, phase: str, decision: str, kept: Set[str], retry: str
  }
  type Observation = { id: str, project: str, issuer: str, input: str, outcome: str }

  // Only immediate dependencies are listed. Changes can flow two hops.
  pure def Parents(slot: str): Set[str] =
    if (slot == "observed") Set("compiler", "fixture")
    else if (slot == "oracle") Set("fixture")
    else if (slot == "compare") Set("oracle", "observed")
    else Set()

  pure def Step(ds: Set[str]): Set[str] =
    ds.union(Slots.filter(slot => Parents(slot).intersect(ds) != Set()))

  pure def Dirty(d: str): Set[str] =
    if (Set("contract", "unknown").contains(d)) Slots
    else Step(Step(Set(d))).intersect(Slots)

  // Expected input identities are independent of the propagation algorithm.
  pure def Affected(d: str): Set[str] =
    if (d == "compiler") Set("observed", "compare")
    else if (d == "fixture") Set("oracle", "observed", "compare")
    else if (d == "original") Set()
    else Slots

  pure def Stamp(d: str, slot: str): str =
    if (Affected(d).contains(slot)) d else "original"

  pure def Issuer(slot: str): str = if (slot == "observed") "observer" else "reviewer"

  pure def Receipt(d: str, slot: str): Observation = {
    id: slot, project: "here", issuer: Issuer(slot), input: Stamp(d, slot), outcome: "pass"
  }

  pure val Order = ["law", "oracle", "observed", "compare"]
  pure def Deck(d: str): List[Observation] =
    Order.foldl([], (batch, slot) => batch.append(Receipt(d, slot)))
  pure val Base = Deck("original")

  pure def InitialBatch(c: str): List[Observation] =
    if (c == "reverse") [Base[3], Base[2], Base[1], Base[0]]
    else if (c == "foreign") Base.replaceAt(3, Base[3].with("project", "other"))
    else if (c == "stale") Base.replaceAt(1, Base[1].with("input", "prior"))
    else if (c == "wrongIssuer") Base.replaceAt(2, Base[2].with("issuer", "candidate"))
    else if (c == "missing") Base.slice(0, 3)
    else if (c == "duplicate") Base.append(Base[0])
    else if (c == "extra") Base.append(Receipt("original", "other"))
    else if (c == "substitute") Base.replaceAt(1, Base[0])
    else if (c == "empty") []
    else if (c == "fault") Base.replaceAt(0, Base[0].with("outcome", "mismatch"))
    else if (c == "lost") Base.replaceAt(0, Base[0].with("outcome", "unavailable"))
    else Base

  pure def Bound(r: Observation, d: str): bool = and {
    r.project == "here",
    r.issuer == Issuer(r.id),
    r.input == Stamp(d, r.id)
  }

  pure def Grade(batch: List[Observation], d: str, attempt: str): str = {
    val positions = batch.indices()
    val ids = positions.map(i => batch[i].id)
    if (attempt != "current") "insufficient"
    else if (batch.length() != ids.size()) "insufficient"
    else if (ids != Slots) "insufficient"
    else if (positions.exists(i => not(Bound(batch[i], d)))) "insufficient"
    else if (positions.exists(i => batch[i].outcome == "unavailable")) "infrastructure"
    else if (positions.exists(i => batch[i].outcome != "pass")) "mismatch"
    else "pass"
  }

  pure val initial: Set[State] = Cases.map(c => {
    scenario: c, change: "original", phase: "received", decision: "pending", kept: Set(), retry: "none"
  })

  pure def Check(s: State): Set[State] =
    if (s.phase == "received") {
      val attempt = if (s.scenario == "wrongAttempt") "prior" else "current"
      Set({ ...s, phase: "graded", decision: Grade(InitialBatch(s.scenario), s.change, attempt) })
    } else Set()

  pure def Reopen(s: State, d: str): Set[State] =
    if (s.phase == "graded" and s.decision == "pass")
      Set({ ...s, phase: "reopened", change: d, kept: Slots.exclude(Dirty(d)), decision: "pending" })
    else Set()

  // Carry only reusable inputs; judge the entire replacement attempt anew.
  pure def Replacement(s: State, mode: str): List[Observation] =
    if (mode == "old") Base
    else if (mode == "missingLast") Deck(s.change).slice(0, 3)
    else Order.foldl([], (batch, slot) => batch.append(
      if (s.kept.contains(slot)) Base[batch.length()] else Receipt(s.change, slot)
    ))

  pure def Recheck(s: State, mode: str): Set[State] =
    if (s.phase == "reopened")
      Set({ ...s, phase: "finished", retry: mode, decision: Grade(Replacement(s, mode), s.change, "current") })
    else Set()

  pure def Next(s: State): Set[State] =
    Check(s)
      .union(Changes.map(d => Reopen(s, d)).flatten())
      .union(Modes.map(m => Recheck(s, m)).flatten())
      .union(if (s.phase == "graded" and s.decision != "pass") Set(s) else Set())
      .union(if (s.phase == "finished") Set(s) else Set())

  // Returns: under weak fairness of Next, a terminal decision is inevitable.
  pure def Returns(s: State): bool =
    s.phase == "finished" or (s.phase == "graded" and s.decision != "pass")
  pure def done(s: State): bool = Returns(s)

  // Independent verdict table, not another call to Grade.
  pure def FirstDecision(s: State): bool = (s.phase == "graded").implies(
    s.decision == (if (Set("good", "reverse").contains(s.scenario)) "pass"
                   else if (s.scenario == "fault") "mismatch"
                   else if (s.scenario == "lost") "infrastructure"
                   else "insufficient")
  )
  pure def NoOldPass(s: State): bool =
    (s.phase == "reopened").implies(s.decision == "pending")
  pure def ExactReuse(s: State): bool =
    Set("reopened", "finished").contains(s.phase).implies(s.kept == Slots.exclude(Affected(s.change)))
  pure def Regraded(s: State): bool =
    (s.phase == "finished").implies(s.decision == (if (s.retry == "recheck") "pass" else "insufficient"))

  pure def safe(s: State): bool = and {
    FirstDecision(s), NoOldPass(s), ExactReuse(s), Regraded(s)
  }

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
    assert(seen.exists(s => s.phase == "finished" and s.change == "compiler" and s.decision == "pass" and
      s.kept == Set("law", "oracle")))
  }

  run exhaustiveTest = and {
    assert(F::check(initial, Next, safe, (s, t) => true, 58, 4, witnesses)),
    assert(F::progress(initial, Next, done, 8))
  }
}
