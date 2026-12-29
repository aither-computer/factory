module Delivery {
  import Finite as F from "./Finite"
  // The empty worker is outside Workers. A ticket can outlive its lease.
  type Ticket = (str, int)
  type Subject = (Ticket, str)
  type State = {
    live: Set[str], tickets: Set[Ticket], epoch: int, author: str, submitted: Ticket,
    rev: str, phase: str, job: Subject, judge: str, proof: Subject, perf: str,
    approval: Subject, releaseGrant: Subject
  }
  pure val Workers = Set("A", "B")
  pure val Changes = Set("head", "base", "contract", "grader")
  pure val absent: Ticket = ("", 0)
  pure val none: Subject = (absent, "")
  pure def Current(s: State): Subject = (s.submitted, s.rev)
  pure val fresh: State = {
    live: Set(), tickets: Set(), epoch: 1, author: "absent", submitted: absent,
    rev: "original", phase: "open", job: none, judge: "absent", proof: none,
    perf: "absent", approval: none, releaseGrant: none
  }
  pure val initial = Set(fresh)

  pure def Claim(s: State, w: str): Set[State] =
    if (s.phase == "open" and s.live == Set())
      Set({ ...s, live: s.live.union(Set(w)), tickets: s.tickets.union(Set((w, s.epoch))) })
    else Set()
  pure def Expire(s: State): Set[State] =
    if (s.phase == "open" and s.live != Set() and s.epoch == 1) Set({ ...s, epoch: 2, live: Set() })
    else Set()
  pure def Submit(s: State, t: Ticket): Set[State] =
    if (s.phase == "open" and t._1.in(s.live) and t._2 == s.epoch)
      Set({ ...s, author: t._1, submitted: t, live: Set(), phase: "candidate" })
    else Set()
  pure def Start(s: State, j: str): Set[State] =
    if (s.phase == "candidate" and j != s.author)
      Set({ ...s, job: Current(s), judge: j, phase: "running" })
    else Set()

  // Keep obsolete jobs in flight. They are not results for a new subject.
  pure def Change(s: State, r: str): Set[State] =
    if (s.phase.in(Set("running", "checked", "reviewed")) and s.rev == "original")
      Set({ ...s, rev: r, phase: if (s.phase == "running") "running" else "candidate",
        proof: none, perf: "absent", approval: none })
    else Set()
  pure def Finish(s: State, result: str): Set[State] =
    if (s.phase == "running" and s.job == Current(s))
      Set({ ...s, phase: "checked", proof: if (result.in(Set("pass", "slow"))) s.job else none,
        perf: if (result == "slow") "fail" else if (result == "pass") "pass" else "absent" })
    else Set()
  pure def Interrupt(s: State): Set[State] =
    if (s.phase == "running") Set({ ...s, phase: "candidate", job: none, judge: "absent" })
    else Set()
  pure def Review(s: State): Set[State] =
    if (s.phase == "checked" and s.proof == Current(s))
      Set({ ...s, phase: "reviewed", approval: Current(s) })
    else Set()
  pure def Merge(s: State): Set[State] =
    if (s.phase == "reviewed" and s.perf == "pass") Set({ ...s, phase: "merged" }) else Set()
  pure def Authorize(s: State): Set[State] =
    if (s.phase == "merged" and s.releaseGrant == none) Set({ ...s, releaseGrant: Current(s) }) else Set()
  pure def Release(s: State): Set[State] =
    if (s.phase == "merged" and s.releaseGrant == Current(s)) Set({ ...s, phase: "released" }) else Set()

  pure def Next(s: State): Set[State] = Set(s)
    .union(Workers.map(w => Claim(s, w).union(Start(s, w))).flatten())
    .union(Expire(s)).union(s.tickets.map(t => Submit(s, t)).flatten())
    .union(Changes.map(r => Change(s, r)).flatten())
    .union(Set("pass", "slow", "incomplete").map(r => Finish(s, r)).flatten())
    .union(Interrupt(s)).union(Review(s)).union(Merge(s)).union(Authorize(s)).union(Release(s))

  pure def Exclusive(s: State): bool = s.live.size() <= 1
  pure def Fenced(s: State): bool = s.phase != "open" implies
    (s.submitted == (s.author, s.epoch) and s.submitted.in(s.tickets))
  pure def Independent(s: State): bool = s.judge != "absent" implies s.judge != s.author
  pure def Fresh(s: State): bool = and {
    s.phase == "checked" implies s.job == Current(s),
    s.proof != none implies s.proof == Current(s),
    s.approval != none implies s.approval == Current(s),
    s.phase.in(Set("candidate", "running")) implies (s.proof == none and s.perf == "absent" and s.approval == none)
  }
  pure def Complete(s: State): bool = s.phase.in(Set("reviewed", "merged", "released")) implies
    (s.proof == Current(s) and s.approval == Current(s))
  pure def Qualified(s: State): bool = s.phase.in(Set("merged", "released")) implies s.perf == "pass"
  pure def SeparateRelease(s: State): bool = s.phase == "released" implies s.releaseGrant == Current(s)
  pure def safe(s: State): bool = and {
    Exclusive(s), Fenced(s), Independent(s), Fresh(s), Complete(s), Qualified(s), SeparateRelease(s)
  }

  var state: State
  action init = { nondet s = initial.oneOf(); state' = s }
  action step = { nondet t = Next(state).oneOf(); state' = t }
  val safety = safe(state)

  pure def witnesses(seen: Set[State]): bool = and {
    assert(seen.exists(s => s.phase == "released" and s.epoch == 2 and s.rev == "grader")),
    assert(seen.exists(s => s.phase == "reviewed" and s.perf == "fail"))
  }

  run exhaustiveTest = assert(F::check(initial, Next, safe, (s, t) => true, 357, 14, witnesses))
}
