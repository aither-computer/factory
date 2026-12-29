module Recovery {
  import Delivery as D from "./Delivery"
  import Finite as F from "./Finite"

  // Returning to the original source must not resurrect a report or intent.
  pure val Sources = ["original", "updated", "original"]
  pure val Machines = Set("one", "two")
  pure val Limit = 2
  type Tag = (D::Subject, int, int)
  type Report = (Tag, str)
  pure val absent: Tag = (D::none, 0, 0)
  pure val different: Tag = (D::none, -1, -1)
  type State = {
    delivery: D::State, generation: int, attempt: int, machine: str,
    reports: Set[Report], selected: Tag, requests: Set[Tag],
    committed: Tag, writer: str, effects: int, reply: str, replayBody: Tag
  }
  pure def tag(s: State): Tag = (D::Current(s.delivery), s.generation, s.attempt)
  pure val initial: Set[State] = Set({
    delivery: D::fresh, generation: 1, attempt: 1, machine: "one",
    reports: Set(), selected: absent, requests: Set(), committed: absent,
    writer: "absent", effects: 0, reply: "idle", replayBody: absent
  })

  pure def Prepare(s: State): Set[State] = {
    val d = s.delivery
    D::Claim(d, "A").union(d.tickets.map(t => D::Submit(d, t)).flatten())
      .union(if (s.attempt <= Limit) D::Start(d, "B") else Set()).map(t => s.with("delivery", t))
  }
  pure def Produce(s: State, result: str): Set[State] =
    if (s.delivery.phase == "running" and not(s.reports.exists(m => m._1 == tag(s))))
      Set(s.with("reports", s.reports.union(Set((tag(s), result)))))
    else Set()
  pure def Accept(s: State, m: Report): Set[State] =
    if (m._1._1 == D::Current(s.delivery) and m._1._2 == s.generation and m._1._3 == s.attempt)
      D::Finish(s.delivery, m._2).map(d => { ...s, delivery: d, selected: m._1 })
    else Set()

  // A handoff after durable acceptance cannot buy another evaluation.
  pure def Handoff(s: State, other: str): Set[State] =
    if (other == s.machine) Set()
    else if (s.delivery.phase == "running") D::Interrupt(s.delivery).map(d =>
      { ...s, delivery: d, machine: other, attempt: s.attempt + 1 })
    else if (s.delivery.phase.in(Set("checked", "reviewed", "merged"))) Set(s.with("machine", other))
    else Set()
  pure def Replace(s: State): Set[State] =
    if (s.generation < 3 and s.delivery.phase.in(Set("running", "checked", "reviewed")))
      Set({ ...s, generation: s.generation + 1, attempt: 1, selected: absent,
        delivery: { ...s.delivery, rev: Sources[s.generation], phase: "candidate", job: D::none,
          judge: "absent", proof: D::none, approval: D::none, perf: "absent" } })
    else Set()
  pure def Queue(s: State): Set[State] = D::Review(s.delivery).map(d =>
    { ...s, delivery: d, requests: s.requests.union(Set(tag(s))) })

  // The provider commits the effect and journal atomically, not the reply.
  pure def Apply(s: State, q: Tag): Set[State] =
    if (q == tag(s)) D::Merge(s.delivery).map(d => { ...s, delivery: d, committed: q,
      writer: s.machine, effects: s.effects + 1, reply: "unknown" })
    else Set()
  pure def Replay(s: State, body: Tag): Set[State] =
    if (s.delivery.phase == "merged") Set({ ...s, replayBody: body,
      reply: if (body == s.committed) "applied" else "conflict" })
    else Set()
  pure def Next(s: State): Set[State] = Set(s).union(Prepare(s))
    .union(Set("pass", "slow", "incomplete").map(r => Produce(s, r)).flatten())
    .union(s.reports.map(m => Accept(s, m)).flatten())
    .union(Machines.map(h => Handoff(s, h)).flatten()).union(Replace(s)).union(Queue(s))
    .union(s.requests.map(q => Apply(s, q)).flatten())
    .union(s.requests.union(Set(different)).map(body => Replay(s, body)).flatten())

  pure def CurrentEvidence(s: State): bool = s.delivery.phase.in(Set("checked", "reviewed", "merged")) implies and {
    s.selected == tag(s),
    (s.selected, if (s.delivery.proof == D::none) "incomplete"
      else if (s.delivery.perf == "pass") "pass" else "slow").in(s.reports)
  }
  pure def NoResurrection(s: State): bool = s.delivery.phase.in(Set("candidate", "running")) implies and {
    s.selected == absent, s.delivery.proof == D::none, s.delivery.approval == D::none, s.delivery.perf == "absent"
  }
  pure def WithinBudget(s: State): bool = s.attempt > Limit implies s.delivery.phase == "candidate"
  pure def CurrentWrite(s: State): bool = s.delivery.phase == "merged" implies and {
    s.committed == tag(s), s.committed.in(s.requests), (s.committed, "pass").in(s.reports)
  }
  pure def SingleEffect(s: State): bool = s.effects == (if (s.delivery.phase == "merged") 1 else 0)
  pure def ReplayResult(s: State): bool = s.replayBody != absent implies
    s.reply == (if (s.replayBody == tag(s)) "applied" else "conflict")
  pure def safe(s: State): bool = and {
    CurrentEvidence(s), NoResurrection(s), WithinBudget(s), CurrentWrite(s), SingleEffect(s), ReplayResult(s),
    D::Exclusive(s.delivery), D::Fenced(s.delivery), D::Independent(s.delivery), D::Fresh(s.delivery),
    D::Complete(s.delivery), D::Qualified(s.delivery)
  }
  var state: State
  action init = { nondet s = initial.oneOf(); state' = s }
  action step = { nondet t = Next(state).oneOf(); state' = t }
  val safety = safe(state)

  pure def witnesses(seen: Set[State]): bool = and {
    assert(seen.exists(s => s.delivery.phase == "merged" and s.generation == 1 and s.attempt == 2 and
      s.machine == "two" and s.reports.size() == 2)),
    assert(seen.exists(s => s.delivery.phase == "checked" and s.generation == 1 and s.attempt == 1 and
      s.machine == "two" and s.delivery.proof == D::none)),
    assert(seen.exists(s => s.delivery.phase == "candidate" and s.attempt > Limit)),
    assert(seen.exists(s => s.generation == 3 and s.reply == "applied" and s.machine != s.writer and
      s.requests.contains((D::Current(s.delivery), 1, 1)))),
    assert(seen.exists(s => s.generation == 3 and s.reply == "conflict" and s.requests.contains(s.replayBody) and
      s.replayBody._1 == D::Current(s.delivery)))
  }

  run exhaustiveTest = assert(F::check(initial, Next, safe, (s, t) => true, 145537, 30, witnesses))
}
