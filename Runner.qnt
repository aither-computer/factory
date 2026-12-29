module Runner {
  import Finite as F from "./Finite"
  // One reservation with an intact profile or exactly one prerequisite
  // missing. Missing controls must prevent even a first start.
  pure val Required = Set("source", "closure", "network", "cpu", "memory", "pids", "scratch")
  pure val Output = Set("regular", "missing", "extra", "link", "special", "oversize", "partial", "foreign")
  pure val Statuses = Set("ok", "error")
  pure val Reasons = Set("none", "timeout", "oom", "revoked", "setup")

  type State = {
    controls: Set[str], phase: str, leader: str, child: bool, sealed: bool,
    failure: str, sample: str, outcome: str
  }

  pure val initial: Set[State] =
    Set(Required).union(Required.map(x => Required.exclude(Set(x)))).map(profile => {
      controls: profile, phase: "reserved", leader: "absent", child: false, sealed: false,
      failure: "none", sample: "unread", outcome: "pending"
    })

  pure def Launch(s: State): Set[State] =
    if (s.phase == "reserved" and Required.subseteq(s.controls))
      Set({ ...s, phase: "running", leader: "live" })
    else Set()

  // A leader can exit successfully while a detached child is writing.
  pure def Fork(s: State): Set[State] =
    if (s.leader == "live") Set(s.with("child", true)) else Set()

  pure def ChildExit(s: State): Set[State] =
    if (s.child) Set(s.with("child", false)) else Set()

  pure def Exit(s: State, status: str): Set[State] =
    if (s.leader == "live") Set(s.with("leader", status)) else Set()

  // Sealing prevents new launches, not forks inside the existing tree.
  pure def Drain(s: State, failure: str): Set[State] =
    if (Set("reserved", "running").contains(s.phase) and (failure != "none" or Statuses.contains(s.leader)))
      Set({ ...s, sealed: true, phase: "draining", failure: failure })
    else Set()

  pure def Reap(s: State): Set[State] =
    if (s.phase == "draining") Set({
      ...s,
      leader: if (s.leader == "live") "killed" else s.leader,
      child: false,
      failure: if (s.child and s.failure == "none") "forced" else s.failure
    }) else Set()

  pure def Freeze(s: State): Set[State] =
    if (s.phase == "draining" and s.sealed and s.leader != "live" and not(s.child))
      Set(s.with("phase", "frozen"))
    else Set()

  pure def Collect(s: State, sample: str): Set[State] =
    if (s.phase == "frozen") Set({
      ...s, sample: sample, phase: "collected",
      outcome: if (s.leader == "ok" and s.failure == "none" and sample == "regular")
                 "observation" else "quarantine"
    }) else Set()

  pure def Retire(s: State): Set[State] =
    if (s.phase == "collected") Set(s.with("phase", "retired")) else Set()

  pure def Next(s: State): Set[State] =
    Launch(s).union(Fork(s)).union(ChildExit(s))
      .union(Statuses.map(status => Exit(s, status)).flatten())
      .union(Reasons.map(reason => Drain(s, reason)).flatten())
      .union(Reap(s)).union(Freeze(s))
      .union(Output.map(kind => Collect(s, kind)).flatten())
      .union(Retire(s)).union(Set(s))

  pure def Isolated(s: State): bool =
    (s.leader != "absent").implies(s.controls == Required)
  pure def Quiet(s: State): bool =
    Set("frozen", "collected", "retired").contains(s.phase).implies(
      s.sealed and s.leader != "live" and not(s.child)
    )
  pure def Admissible(s: State): bool =
    (s.outcome == "observation").implies(s.sample == "regular" and s.leader == "ok" and s.failure == "none")
  pure def Accounted(s: State): bool =
    (s.phase == "retired").implies(Set("quarantine", "observation").contains(s.outcome))

  pure def safe(s: State): bool = and {
    Isolated(s), Quiet(s), Admissible(s), Accounted(s)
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
    assert(seen.exists(s => s.phase == "draining" and s.leader == "ok" and s.child)),
    assert(seen.exists(s => s.phase == "retired" and s.outcome == "observation")),
    assert(seen.exists(s => s.phase == "retired" and s.failure == "forced" and s.leader == "ok" and
      s.sample == "regular" and s.outcome == "quarantine")),
    assert(seen.exists(s => s.phase == "retired" and s.failure == "oom" and s.leader == "ok" and
      s.outcome == "quarantine")),
    assert(seen.exists(s => s.phase == "retired" and s.leader == "absent" and s.controls != Required and
      s.outcome == "quarantine"))
  }

  run exhaustiveTest = assert(F::check(initial, Next, safe, (s, t) => true, 896, 9, witnesses))
}
