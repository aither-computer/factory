module Ledger {
  import Finite as F from "./Finite"
  // One project and two stable operation IDs. The trusted principal and
  // expected prefix are part of the immutable request body.
  type Entry = { id: str, previous: int, role: str }
  type State = {
    pending: str -> Entry, history: List[Entry], mirror: List[Entry],
    session: str, response: str, query: Entry, copy: List[Entry], recovery: str
  }
  pure val Writers = Set("A", "B")
  pure val Empty: List[Entry] = []
  pure val Vacant: Entry = { id: "none", previous: 0, role: "none" }
  pure val NoPending = Writers.mapBy(_ => Vacant)

  pure val initial: Set[State] = Set({
    pending: NoPending, history: Empty, mirror: Empty, session: "live",
    response: "none", query: Vacant, copy: Empty, recovery: "idle"
  })

  pure def IDs(log: List[Entry]): Set[str] = log.indices().map(i => log.nth(i).id)
  pure def Request(s: State, w: str, role: str): Entry =
    { id: w, previous: s.history.length(), role: role }

  // Preparation has no durable effect. Disconnecting may drop a request,
  // or the transaction may win and lose only its reply.
  pure def Prepare(s: State, w: str, role: str): Set[State] =
    if (s.session == "live" and s.pending.get(w) == Vacant)
      Set({ ...s, pending: s.pending.set(w, Request(s, w, role)) })
    else Set()

  pure def Abort(s: State, w: str): Set[State] =
    if (s.session == "live" and s.pending.get(w) != Vacant)
      Set({ ...s, pending: s.pending.set(w, Vacant) })
    else Set()

  // Serialization point: ledger event, deduplication key and outcome are
  // one row. The pending request survives even a successful commit.
  pure def Commit(s: State, w: str): Set[State] = {
    val proposal = s.pending.get(w)
    if (and {
      s.session == "live", proposal != Vacant,
      proposal.role == "issuer",
      proposal.previous == s.history.length(),
      not(IDs(s.history).contains(w))
    }) Set({ ...s, history: s.history.append(proposal) })
    else Set()
  }

  // The durable result survives later appends. The same ID with another
  // body must never yield the earlier successful receipt.
  pure def Lookup(s: State, i: int, body: Entry): Set[State] =
    if (s.recovery == "aligned" and s.response == "none") Set({ ...s,
      response: if (body == s.history.nth(i)) "receipt" else "conflict",
      query: body
    }) else Set()

  pure def Export(s: State): Set[State] =
    if (s.session == "live" and s.mirror.length() < s.history.length())
      Set({ ...s, mirror: s.mirror.append(s.history.nth(s.mirror.length())) })
    else Set()

  // Freeze one read cut on the replacement machine. A known restore is
  // never a live authority, even when its observed prefix matches.
  pure def Reconnect(s: State, mode: str, image: List[Entry]): Set[State] =
    if (s.session == "live") Set({ ...s,
      session: mode, copy: image, response: "none", recovery: "inspect", pending: NoPending
    }) else Set()

  pure def Inspect(s: State): Set[State] =
    if (s.recovery == "inspect") Set({ ...s,
      recovery: if (s.session == "restored") "quarantine"
        else if (s.copy == s.mirror) "aligned" else "hold"
    }) else Set()

  pure def Next(s: State): Set[State] = {
    val writes = Writers.map(w =>
      Abort(s, w).union(Commit(s, w))
        .union(Prepare(s, w, "issuer")).union(Prepare(s, w, "worker"))
    ).flatten()
    val lookups = s.history.indices().map(i => {
      val row = s.history.nth(i)
      Lookup(s, i, row).union(Lookup(s, i, { ...row, previous: 99 }))
    }).flatten()
    val substituted = if (s.history.length() > 0)
      Reconnect(s, "primary", s.history.replaceAt(0, { ...s.history.nth(0), role: "worker" }))
    else Set()
    val truncated = if (s.mirror.length() > 0)
      Reconnect(s, "primary", s.mirror.slice(0, s.mirror.length() - 1))
    else Set()
    Set(s).union(writes).union(lookups).union(Export(s))
      .union(Reconnect(s, "primary", s.history)).union(Reconnect(s, "restored", s.mirror))
      .union(substituted).union(truncated).union(Inspect(s))
  }

  pure def OnePerID(s: State): bool = IDs(s.history).size() == s.history.length()
  pure def Ordered(s: State): bool =
    s.history.indices().forall(i => s.history.nth(i).previous == i)
  pure def Authorized(s: State): bool =
    s.history.indices().forall(i => s.history.nth(i).role == "issuer")
  pure def Prefix(s: State): bool = and {
    s.mirror.length() <= s.history.length(),
    s.mirror == s.history.slice(0, s.mirror.length())
  }
  pure def ReceiptBound(s: State): bool =
    s.response == "none" or
      ((s.response == "receipt") == s.history.indices().exists(i => s.history.nth(i) == s.query))
  pure def SafeView(s: State): bool =
    s.recovery != "aligned" or and {
      s.session == "primary", s.copy == s.history, s.mirror == s.history
    }

  pure def safe(s: State): bool = and {
    OnePerID(s), Ordered(s), Authorized(s), Prefix(s), ReceiptBound(s), SafeView(s)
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
    assert(seen.exists(s => if (s.history.length() == 1) s.pending.get("B").role == "issuer" and
      s.pending.get("B").previous == 0 and s.history.nth(0).id == "A" else false)),
    assert(seen.exists(s => s.recovery == "hold" and s.history.length() == 1 and s.mirror == Empty and
      s.copy == s.history)),
    assert(seen.exists(s => s.response == "receipt" and s.history.length() == 2 and s.query.previous == 0)),
    assert(seen.exists(s => s.response == "conflict")),
    assert(seen.exists(s => s.recovery == "quarantine" and s.history.length() > s.mirror.length())),
    assert(seen.exists(s => s.recovery == "hold" and s.mirror.length() > s.copy.length()))
  }

  run exhaustiveTest = assert(F::check(initial, Next, safe, (s, t) => true, 321, 11, witnesses))
}
