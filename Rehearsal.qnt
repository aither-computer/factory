module Rehearsal {
  import Delivery as D from "./Delivery"
  import Runner as R from "./Runner"
  import Evaluation as E from "./Evaluation"
  import Finite as F from "./Finite"

  // The local ticket may repeat. Reports and signatures cross attempts only
  // under the full tag, and a repair never refunds the original debit.
  type Tag = (int, D::Subject)
  type Report = (Tag, str)
  type State = {
    delivery: D::State, runner: R::State, evaluation: E::State,
    authorized: bool, turn: int, debit: int, reports: Set[Report], received: Tag,
    reviews: Set[Tag], signed: Tag, baseMoved: bool, provider: str
  }
  pure val absent: Tag = (0, D::none)
  pure def tag(s: State): Tag = (s.turn, D::Current(s.delivery))
  pure val runners = R::initial.filter(r => r.controls == R::Required)
  pure val evaluations = E::initial.filter(e =>
    e.evidence.scenario == "good" and e.policy.in(Set("commissioned", "manual")))
  pure def FreshRun(s: State): bool = and {
    s.delivery.in(D::initial), s.runner.in(runners), s.evaluation.in(evaluations)
  }
  pure val initial: Set[State] = evaluations.filter(e => e.challenge == "slow").map(e =>
    Set("positive", "missing").map(p => {
      delivery: D::fresh, runner: runners.getOnlyElement(), evaluation: e,
      authorized: false, turn: 1, debit: 0, reports: Set(), received: absent,
      reviews: Set(), signed: absent, baseMoved: false, provider: p
    })).flatten()

  pure def Commission(s: State): Set[State] =
    if (not(s.authorized)) Set(s.with("authorized", true)) else Set()
  pure def Prepare(s: State): Set[State] = {
    val d = s.delivery
    if (s.authorized) D::Claim(d, "A").union(d.tickets.map(t => D::Submit(d, t)).flatten())
      .union(D::Start(d, "B")).map(t => s.with("delivery", t))
    else Set()
  }
  pure def Execute(s: State): Set[State] = {
    val r = s.runner
    if (s.delivery.phase == "running") R::Launch(r).union(R::Exit(r, "ok"))
      .union(R::Drain(r, "none")).union(R::Freeze(r)).union(R::Collect(r, "regular"))
      .union(R::Collect(r, "partial")).union(R::Retire(r)).map(t => s.with("runner", t))
    else Set()
  }
  pure def Assess(s: State): Set[State] =
    if (s.delivery.phase == "running" and s.runner.phase == "retired" and s.runner.outcome == "observation")
      E::CheckBundle(s.evaluation).union(E::Record(s.evaluation)).map(e => { ...s, evaluation: e,
        reports: if (e.code == "pending") s.reports else s.reports.union(Set((tag(s), e.code))) })
    else Set()

  // A slow submission can receive review, but may not integrate.
  pure def Receive(s: State, m: Report): Set[State] =
    if (m._1 == tag(s) and s.evaluation.code != "pending")
      D::Finish(s.delivery, if (m._2 == "ok") "pass" else if (m._2 == "regression") "slow" else "incomplete")
        .map(d => { ...s, delivery: d, received: m._1 })
    else Set()
  pure def Sign(s: State): Set[State] =
    if (s.delivery.phase == "checked") Set(s.with("reviews", s.reviews.union(Set(tag(s))))) else Set()
  pure def Review(s: State, t: Tag): Set[State] =
    if (t == tag(s)) D::Review(s.delivery).map(d => { ...s, delivery: d, signed: t }) else Set()
  pure def Propose(s: State): Set[State] =
    if (s.delivery.phase.in(Set("checked", "reviewed")))
      E::Offer(s.evaluation).map(e => s.with("evaluation", e))
    else Set()
  pure def Charge(s: State): Set[State] =
    if (s.turn == 1 and s.debit == 0 and not(s.baseMoved))
      E::Claim(s.evaluation).map(e => { ...s, evaluation: e, debit: s.debit + 1 })
    else Set()

  // Reset only the per-instance fields. Check the result separately against
  // the components' original initial conditions in FreshStart.
  pure def Repair(s: State): Set[State] =
    if (s.turn == 1 and s.evaluation.claims == 1 and not(s.baseMoved))
      Set("boundary", "slow").map(c => { ...s, turn: 2, received: absent, signed: absent,
        delivery: { ...s.delivery, tickets: Set(), author: "absent", submitted: D::absent, phase: "open",
          job: D::none, judge: "absent", proof: D::none, perf: "absent", approval: D::none },
        runner: { ...s.runner, phase: "reserved", leader: "absent", sealed: false,
          sample: "unread", outcome: "pending" },
        evaluation: { ...s.evaluation, code: "pending", offered: false, claims: 0, challenge: c,
          evidence: { ...s.evaluation.evidence, phase: "received", decision: "pending" } }
      })
    else Set()
  pure def Drift(s: State): Set[State] =
    if (s.delivery.phase == "reviewed") Set(s.with("baseMoved", true)) else Set()
  pure def Integrate(s: State): Set[State] =
    if (not(s.baseMoved) and s.provider == "positive") D::Merge(s.delivery).map(d => s.with("delivery", d))
    else Set()
  pure def Next(s: State): Set[State] = Set(s).union(Commission(s)).union(Prepare(s)).union(Execute(s))
    .union(Assess(s)).union(Propose(s)).union(Charge(s)).union(Repair(s))
    .union(s.reports.map(m => Receive(s, m)).flatten()).union(Sign(s))
    .union(s.reviews.map(t => Review(s, t)).flatten()).union(Drift(s)).union(Integrate(s))

  pure def Components(s: State, t: State): bool = t.turn == s.turn + 1 or and {
    t.delivery.in(D::Next(s.delivery)), t.runner.in(R::Next(s.runner)), t.evaluation.in(E::Next(s.evaluation))
  }
  pure def DriftFence(s: State, t: State): bool = s.baseMoved implies (s.turn == t.turn and s.debit == t.debit)
  pure def edge(s: State, t: State): bool = Components(s, t) and DriftFence(s, t)
  pure def Commissioned(s: State): bool = s.delivery.tickets != Set() implies s.authorized
  pure def FreshStart(s: State): bool = (s.delivery.phase == "open" and s.delivery.tickets == Set()) implies FreshRun(s)
  pure def Collected(s: State): bool = s.evaluation.evidence.phase == "graded" implies
    (s.runner.phase == "retired" and s.runner.outcome == "observation")
  pure def Paid(s: State): bool = and {
    s.debit <= 1, s.debit == 1 implies s.evaluation.policy == "commissioned",
    s.turn == 2 implies (s.debit == 1 and s.reports.exists(m => m._1._1 == 1 and m._2 == "regression"))
  }
  pure def BoundReport(s: State): bool = s.delivery.phase.in(Set("checked", "reviewed", "merged")) implies and {
    s.received == tag(s), (tag(s), s.evaluation.code).in(s.reports),
    s.delivery.perf == (if (s.evaluation.challenge == "boundary") "pass" else "fail")
  }
  pure def BoundReview(s: State): bool = s.delivery.phase.in(Set("reviewed", "merged")) implies
    (s.signed == tag(s) and tag(s).in(s.reviews))
  pure def Admitted(s: State): bool = s.delivery.phase == "merged" implies and {
    s.turn == 2, s.evaluation.challenge == "boundary", s.evaluation.code == "ok",
    not(s.baseMoved), s.provider == "positive", s.delivery.releaseGrant == D::none
  }
  pure def ComponentSafety(s: State): bool = and {
    D::Fenced(s.delivery), D::Independent(s.delivery), D::Fresh(s.delivery), D::Complete(s.delivery),
    D::Qualified(s.delivery), R::Quiet(s.runner), R::Admissible(s.runner), E::ExactDiagnosis(s.evaluation),
    E::Authorized(s.evaluation), E::Targeted(s.evaluation)
  }
  pure def safe(s: State): bool = and {
    Commissioned(s), FreshStart(s), Collected(s), Paid(s), BoundReport(s), BoundReview(s),
    Admitted(s), ComponentSafety(s)
  }
  var state: State
  action init = { nondet s = initial.oneOf(); state' = s }
  action step = { nondet t = Next(state).oneOf(); state' = t }
  val safety = safe(state)

  pure def witnesses(seen: Set[State]): bool = and {
    assert(seen.exists(s => s.delivery.phase == "merged" and s.reviews.size() == 2 and s.reports.size() == 2 and
      s.debit == 1)),
    assert(seen.exists(s => s.turn == 1 and s.evaluation.policy == "manual" and s.evaluation.offered and s.debit == 0)),
    assert(seen.exists(s => s.turn == 2 and s.delivery.phase == "reviewed" and s.delivery.perf == "fail" and
      s.evaluation.offered)),
    assert(seen.exists(s => s.turn == 2 and s.runner.phase == "retired" and s.runner.outcome == "quarantine" and
      s.evaluation.code == "pending")),
    assert(seen.exists(s => s.turn == 2 and s.delivery.phase == "reviewed" and s.delivery.perf == "pass" and
      s.provider == "missing")),
    assert(seen.exists(s => s.turn == 2 and s.delivery.phase == "reviewed" and s.delivery.perf == "pass" and
      s.baseMoved))
  }

  run exhaustiveTest = assert(F::check(initial, Next, safe, edge, 262, 34, witnesses))
}
