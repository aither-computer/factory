module Scheduler {
  import Finite as F from "./Finite"
  // Lower packet numbers rank first. Packet 2 consumes 1; 1 and 3 share
  // a repository; 3 and 4 share an output across repository boundaries.
  pure val Packets = 1.to(4)
  pure val Workers = Set("east", "west")
  pure val Needs: int -> Set[int] = Map(1 -> Set(), 2 -> Set(1), 3 -> Set(), 4 -> Set())
  pure val Keys = Map(1 -> Set("A"), 2 -> Set("B"),
                      3 -> Set("A", "output"), 4 -> Set("C", "output"))
  pure val Units = Map(1 -> 1, 2 -> 2, 3 -> 2, 4 -> 1)
  pure val Capacity = 3
  pure val Budget = 7
  pure val Limit = 2

  type State = {
    mode: str, phase: int -> str, owner: int -> str, epoch: int -> int,
    expired: int -> int, accepted: int -> int, charged: int
  }

  pure val initial: Set[State] = Set("healthy", "lossy").map(mode => {
    mode: mode, phase: Packets.mapBy(_ => "waiting"), owner: Packets.mapBy(_ => "none"),
    epoch: Packets.mapBy(_ => 0), expired: Packets.mapBy(_ => 0),
    accepted: Packets.mapBy(_ => 0), charged: 0
  })

  pure def Complete(s: State): Set[int] = Packets.filter(p => s.phase.get(p) == "done")
  pure def Held(s: State): Set[int] =
    Packets.filter(p => Set("active", "draining").contains(s.phase.get(p)))
  pure def Available(s: State): Set[str] = Workers.exclude(Held(s).map(p => s.owner.get(p)))
  pure val Double = Packets.filter(p => Units.get(p) == 2)
  pure def Slots(ps: Set[int]): int = ps.size() + ps.intersect(Double).size()
  pure def Fits(s: State, p: int, held: Set[int], complete: Set[int]): bool = and {
    s.phase.get(p) == "waiting", s.epoch.get(p) < Limit,
    Needs.get(p).subseteq(complete),
    held.forall(q => Keys.get(p).intersect(Keys.get(q)) == Set()),
    Slots(held) + Units.get(p) <= Capacity,
    s.charged + Units.get(p) <= Budget,
  }
  pure def Ready(s: State): Set[int] = {
    val held = Held(s)
    val complete = Complete(s)
    Packets.filter(p => Fits(s, p, held, complete))
  }

  // Rank at reservation time. The charge is a non-refundable upper bound.
  pure def Claim(s: State, p: int, w: str): State = {
    ...s, phase: s.phase.set(p, "active"), owner: s.owner.set(p, w),
    epoch: s.epoch.set(p, s.epoch.get(p) + 1), charged: s.charged + Units.get(p)
  }

  // Expiry fences publication immediately but cannot attest process exit.
  pure def Expire(s: State, p: int): Set[State] =
    if (s.mode == "lossy" and s.phase.get(p) == "active")
      Set({ ...s, phase: s.phase.set(p, "draining"), expired: s.expired.set(p, s.epoch.get(p)) })
    else Set()

  pure def Stopped(s: State, p: int): Set[State] =
    if (s.phase.get(p) == "draining")
      Set({ ...s, phase: s.phase.set(p, "waiting"), owner: s.owner.set(p, "none") })
    else Set()

  // Any issued epoch may arrive late. Acceptance includes independent approval.
  pure def Accept(s: State, p: int, e: int): Set[State] =
    if (s.phase.get(p) == "active" and e == s.epoch.get(p))
      Set({ ...s, phase: s.phase.set(p, "done"), accepted: s.accepted.set(p, e) })
    else Set()

  pure def Quiescent(s: State): bool = Held(s) == Set() and Ready(s) == Set()
  pure def Step(s: State): Set[State] = {
    val ready = Ready(s)
    val claims = ready.filter(p => ready.forall(q => p <= q))
      .map(p => Available(s).map(w => Claim(s, p, w))).flatten()
    claims.union(Packets.map(p => Expire(s, p).union(Stopped(s, p))
      .union(1.to(s.epoch.get(p)).map(e => Accept(s, p, e)).flatten())).flatten())
  }
  pure def Next(s: State): Set[State] = Step(s).union(if (Quiescent(s)) Set(s) else Set())

  // Count physical occupants independently of the scheduler's Held filter.
  pure def Occupants(s: State): Set[int] =
    Packets.filter(p => s.owner.get(p) != "none" and s.phase.get(p) != "done")
  pure def Exclusive(s: State): bool = {
    val occupants = Occupants(s)
    occupants.forall(p => occupants.forall(q => p != q implies s.owner.get(p) != s.owner.get(q)))
  }
  pure def Disjoint(s: State): bool = {
    val occupants = Occupants(s)
    not(Set(1, 3).subseteq(occupants)) and not(Set(3, 4).subseteq(occupants))
  }
  pure def Precedence(s: State): bool = s.epoch.get(2) > 0 implies s.phase.get(1) == "done"
  pure def WithinCapacity(s: State): bool = Slots(Occupants(s)) <= Capacity
  pure def Conserved(s: State): bool = and {
    s.charged <= Budget,
    s.charged == s.epoch.get(1) + 2 * s.epoch.get(2) + 2 * s.epoch.get(3) + s.epoch.get(4),
  }
  pure def Fenced(s: State): bool = Packets.forall(p => and {
    s.epoch.get(p) <= Limit,
    s.phase.get(p) == "done" implies and {
      s.accepted.get(p) == s.epoch.get(p), s.accepted.get(p) > s.expired.get(p),
    },
  })
  pure def safe(s: State): bool = and {
    Exclusive(s), Disjoint(s), Precedence(s), WithinCapacity(s), Conserved(s), Fenced(s),
  }

  // Under weak fairness of Step, both eventual goals must hold at rest.
  // Mode is fixed and completed packets never return to waiting.
  pure def Settles(s: State): bool = Quiescent(s)
  pure def HealthyCompletes(s: State): bool = s.mode == "healthy" implies Complete(s) == Packets
  pure def done(s: State): bool = Settles(s) and HealthyCompletes(s)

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
    assert(seen.exists(s => Held(s) == Set(1, 4) and s.charged == 2)),
    assert(seen.exists(s => Held(s) == Set(2, 4) and Complete(s) == Set(1))),
    assert(seen.exists(s => s.phase.get(1) == "draining" and s.phase.get(4) == "active")),
    assert(seen.exists(s => Complete(s) == Packets and s.expired.get(1) == 1 and s.accepted.get(1) == 2 and
      s.charged == Budget)),
    assert(seen.exists(s => Quiescent(s) and s.epoch.get(1) == Limit and s.phase.get(1) == "waiting" and
      s.epoch.get(2) == 0)),
    assert(seen.exists(s => Quiescent(s) and Complete(s) == Set(1, 2, 4) and s.expired.get(2) == 1 and
      s.accepted.get(2) == 2 and s.charged == 6))
  }

  run exhaustiveTest = and {
    assert(F::check(initial, Next, safe, (s, t) => true, 1423, 16, witnesses)),
    assert(F::progress(initial, Next, done, 32))
  }
}
