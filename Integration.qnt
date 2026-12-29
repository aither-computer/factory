module Integration {
  import Delivery as D from "./Delivery"
  import Evidence as E from "./Evidence"
  import Finite as F from "./Finite"

  type Subject = (D::Subject, str)
  type Report = { subject: Subject, verdict: str }
  type State = { delivery: D::State, evidence: E::State, reports: Set[Report],
                 consumed: Subject, changedAt: str }
  pure def subject(s: State): Subject = (D::Current(s.delivery), s.evidence.change)
  pure val initial: Set[State] = E::initial.map(e => {
    delivery: D::fresh, evidence: e, reports: Set(), consumed: (D::none, ""), changedAt: "never"
  })

  // No reroll after grading a current subject.
  pure def Operate(s: State): Set[State] = {
    val d = s.delivery
    D::Workers.map(w => D::Claim(d, w).union(D::Start(d, w))).flatten()
      .union(D::Expire(d)).union(d.tickets.map(t => D::Submit(d, t)).flatten())
      .union(if (s.evidence.phase.in(Set("received", "reopened"))) D::Interrupt(d) else Set())
      .union(D::Review(d)).union(D::Merge(d)).union(D::Authorize(d)).union(D::Release(d))
      .map(t => s.with("delivery", t))
  }

  // A late original report competes with its replacement. Consumption is
  // a separate transition; neither invalidation nor review removes mail.
  pure def Evaluate(s: State): Set[State] =
    if (s.delivery.phase == "running" and s.delivery.job == D::Current(s.delivery))
      E::Check(s.evidence).union(E::Modes.map(m => E::Recheck(s.evidence, m)).flatten())
        .map(e => { ...s, evidence: e,
          reports: s.reports.union(Set({ subject: subject(s), verdict: e.decision })) })
    else Set()

  pure def Invalidate(s: State, r: str, impact: str): Set[State] =
    D::Change(s.delivery, r).map(d => E::Reopen(s.evidence, impact).map(e =>
      { ...s, delivery: d, evidence: e, changedAt: s.delivery.phase })).flatten()

  pure def Receive(s: State, msg: Report, cost: str): Set[State] =
    if (msg.subject == subject(s))
      D::Finish(s.delivery, if (msg.verdict == "pass") cost else "incomplete")
        .map(d => { ...s, delivery: d, consumed: msg.subject })
    else Set()

  pure def Next(s: State): Set[State] = Set(s).union(Operate(s)).union(Evaluate(s))
    .union(D::Changes.map(r => E::Changes.map(i => Invalidate(s, r, i)).flatten()).flatten())
    .union(s.reports.map(m => Receive(s, m, "pass").union(Receive(s, m, "slow"))).flatten())

  // Check both projections independently, including edges to known states.
  pure def DeliverySteps(s: State, t: State): bool =
    s.delivery == t.delivery or t.delivery.in(D::Next(s.delivery))
  pure def EvidenceSteps(s: State, t: State): bool =
    s.evidence == t.evidence or t.evidence.in(E::Next(s.evidence))
  pure def edge(s: State, t: State): bool = DeliverySteps(s, t) and EvidenceSteps(s, t)
  pure def EvidenceChecks(s: State): bool = E::safe(s.evidence)
  pure def CurrentReport(s: State): bool =
    s.delivery.phase.in(Set("checked", "reviewed", "merged", "released")) implies and {
      s.consumed == subject(s), s.evidence.phase.in(Set("graded", "finished")),
      (s.delivery.proof != D::none) == (s.evidence.decision == "pass")
    }
  pure def Withdrawn(s: State): bool = s.evidence.phase == "reopened" implies and {
    s.delivery.phase.in(Set("candidate", "running")), s.delivery.proof == D::none,
    s.delivery.approval == D::none, s.delivery.perf == "absent"
  }
  pure def Eligible(s: State): bool = s.delivery.phase.in(Set("merged", "released")) implies and {
    s.evidence.scenario.in(Set("good", "reverse")),
    if (s.changedAt == "never") and {
      s.delivery.rev == "original", s.evidence.change == "original", s.evidence.phase == "graded"
    } else and {
      s.delivery.rev != "original", s.evidence.change != "original",
      s.evidence.phase == "finished", s.evidence.retry == "recheck"
    }
  }
  pure def safe(s: State): bool = and {
    CurrentReport(s), Withdrawn(s), Eligible(s), D::safe(s.delivery), EvidenceChecks(s)
  }
  var state: State
  action init = { nondet s = initial.oneOf(); state' = s }
  action step = { nondet t = Next(state).oneOf(); state' = t }
  val safety = safe(state)

  pure def NoStaleMerge(s: State): bool = not(s.delivery.phase == "merged" and s.changedAt == "reviewed" and
      s.evidence.retry == "old" and s.evidence.decision == "insufficient")

  pure def witnesses(seen: Set[State]): bool = and {
    assert(seen.exists(s => s.delivery.phase == "released" and s.changedAt == "reviewed" and
      s.evidence.change == "compiler" and s.evidence.retry == "recheck")),
    assert(seen.exists(s => s.delivery.phase == "checked" and s.changedAt == "running" and
      s.evidence.retry == "old" and s.evidence.decision == "insufficient")),
    assert(seen.exists(s => s.delivery.phase == "reviewed" and s.changedAt == "checked" and s.delivery.perf == "fail")),
    assert(seen.forall(NoStaleMerge))
  }

  run exhaustiveTest = assert(F::check(initial, Next, safe, edge, 9141, 17, witnesses))
}
