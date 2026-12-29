module Handoff {
  import Finite as F from "./Finite"
  // One slot and one packet. Each epoch identifies an immutable reservation
  // and launch request; a replacement client cannot erase the runner's state.
  pure val Epochs = 1.to(2)
  type State = {
    epoch: int, pool: str, tickets: Set[int], orders: Set[int], starts: int -> int,
    running: Set[int], sealed: Set[int], stops: Set[int], notices: Set[int],
    host: str, lostAt: str, submitted: int, late: bool
  }

  pure val initial: Set[State] = Set({
    epoch: 0, pool: "free", tickets: Set(), orders: Set(), starts: Epochs.mapBy(_ => 0),
    running: Set(), sealed: Set(), stops: Set(), notices: Set(),
    host: "first", lostAt: "never", submitted: 0, late: false
  })

  pure def Reserve(s: State): Set[State] =
    if (s.host != "offline" and s.pool == "free" and s.epoch < 2 and s.submitted == 0)
      Set({ ...s, epoch: s.epoch + 1, pool: "held" })
    else Set()

  pure def Grant(s: State): Set[State] =
    if (s.host != "offline" and s.pool == "held")
      Set({ ...s, tickets: s.tickets.union(Set(s.epoch)) })
    else Set()

  // Authorization ends at admission. Orders remain replayable and may
  // arrive during shutdown, even while the client is offline.
  pure def Admit(s: State): Set[State] =
    if (s.host != "offline" and s.pool == "held" and s.tickets.contains(s.epoch))
      Set({ ...s, orders: s.orders.union(Set(s.epoch)) })
    else Set()

  pure def Deliver(s: State, e: int): Set[State] =
    if (not(s.sealed.contains(e)) and s.starts.get(e) == 0)
      Set({ ...s, starts: s.starts.set(e, s.starts.get(e) + 1),
            running: s.running.union(Set(e)), late: s.pool == "draining" })
    else Set()

  pure def Observe(s: State, e: int): Set[State] =
    if (s.host != "offline" and s.starts.get(e) > 0)
      Set({ ...s, notices: s.notices.union(Set(e)) })
    else Set()

  pure def Submit(s: State, e: int): Set[State] =
    if (s.host != "offline" and s.pool == "held" and e == s.epoch)
      Set({ ...s, submitted: e, pool: "draining" })
    else Set()

  pure def Crash(s: State): Set[State] =
    if (s.host == "first" and s.pool == "held" and s.epoch == 1) {
      val loss =
        if (not(s.tickets.contains(s.epoch))) "reservation"
        else if (not(s.orders.contains(s.epoch))) "ticket"
        else if (s.starts.get(s.epoch) == 0) "inFlight"
        else "started"
      Set({ ...s, host: "offline", notices: Set(), lostAt: loss })
    } else Set()

  pure def Resume(s: State): Set[State] =
    if (s.host == "offline") Set({ ...s, host: "second" }) else Set()

  pure def Fence(s: State): Set[State] =
    if (s.pool == "held") Set({ ...s, pool: "draining" }) else Set()

  pure def Seal(s: State): Set[State] =
    if (s.pool == "draining") Set({ ...s, sealed: s.sealed.union(Set(s.epoch)) }) else Set()

  pure def Stop(s: State): Set[State] =
    if (s.pool == "draining" and s.sealed.contains(s.epoch))
      Set({ ...s, running: s.running.exclude(Set(s.epoch)), stops: s.stops.union(Set(s.epoch)) })
    else Set()

  pure def Release(s: State, e: int): Set[State] =
    if (s.pool == "draining" and e == s.epoch) Set({ ...s, pool: "free" }) else Set()

  // Old orders, observations and stop receipts can all arrive out of order.
  pure def Next(s: State): Set[State] = Set(s)
    .union(Reserve(s)).union(Grant(s)).union(Admit(s)).union(Crash(s)).union(Resume(s))
    .union(Fence(s)).union(Seal(s)).union(Stop(s))
    .union(s.orders.map(e => Deliver(s, e)).flatten())
    .union(Epochs.map(e => Observe(s, e)).flatten())
    .union(s.notices.map(e => Submit(s, e)).flatten())
    .union(s.stops.map(e => Release(s, e)).flatten())

  pure def Ticketed(s: State): bool = s.orders.subseteq(s.tickets)
  pure def LaunchOnce(s: State): bool = Epochs.forall(e => s.starts.get(e) <= 1)
  pure def StopIsFinal(s: State): bool =
    s.stops.subseteq(s.sealed) and s.stops.intersect(s.running) == Set()
  pure def NoEarlyReuse(s: State): bool = and {
    s.pool == "free" implies (s.epoch == 0 or s.stops.contains(s.epoch)),
    s.epoch == 2 implies s.stops.contains(1),
    s.running.forall(e => e == s.epoch and s.pool != "free"),
  }
  pure def SubmittedCurrent(s: State): bool =
    s.submitted != 0 implies (s.submitted == s.epoch and s.tickets.contains(s.submitted))
  pure def safe(s: State): bool = and {
    Ticketed(s), LaunchOnce(s), StopIsFinal(s), NoEarlyReuse(s), SubmittedCurrent(s),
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
    assert(Set("reservation", "ticket", "inFlight", "started").forall(loss =>
      seen.exists(s => s.host == "second" and s.epoch == 2 and s.submitted == 2 and
        s.pool == "free" and s.lostAt == loss))),
    assert(seen.exists(s => s.lostAt == "started" and s.host == "second" and s.submitted == 1 and s.starts.get(1) == 1)),
    assert(seen.exists(s => s.late and s.host == "offline" and s.lostAt == "inFlight" and s.running.contains(s.epoch)))
  }

  run exhaustiveTest = assert(F::check(initial, Next, safe, (s, t) => true, 1000, 21, witnesses))
}
