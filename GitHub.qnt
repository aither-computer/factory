module GitHub {
  import Finite as F from "./Finite"
  // One authorized intent for one PR. Compare a head-only check with a
  // hypothetical atomic guard over the entire execution subject.
  type Snapshot = {
    available: bool, merged: bool, oid: str, base: bool, head: bool,
    tree: bool, target: bool, ordinary: bool
  }
  type State = {
    adapter: str, retained: bool, inputs: str, remote: str, actor: str,
    host: str, receipt: str, snapshot: Snapshot, result: str
  }

  // Keep an unavailable read distinct from the initial absence of a read.
  // No Git facts are usable in either case.
  pure val Unavailable: Snapshot = {
    available: false, merged: false, oid: "unavailable", base: false,
    head: false, tree: false, target: false, ordinary: false
  }
  pure val initial: Set[State] =
    tuples(Set("headOnly", "exact"), Set(true, false)).map(((adapter, retained)) => {
      adapter: adapter, retained: retained, inputs: "original", remote: "inFlight",
      actor: "none", host: "first", receipt: "absent",
      snapshot: { ...Unavailable, oid: "none" }, result: "unread"
    })

  // Once the request leaves the caller, the provider can finish after a crash.
  pure def Pending(s: State): bool = Set("inFlight", "queued").contains(s.remote)

  pure def AdvanceTo(s: State, status: str): Set[State] =
    if (Pending(s)) Set({ ...s, remote: status }) else Set()

  pure def Drift(s: State): Set[State] =
    if (Pending(s) and s.inputs == "original")
      Set("head", "base", "tree", "target", "method", "policy").map(d => { ...s, inputs: d })
    else Set()

  pure def Land(s: State, who: str): Set[State] =
    if (and {
      Pending(s),
      who == "other" or (s.inputs != "head" and (s.adapter == "headOnly" or s.inputs == "original"))
    }) Set({ ...s, actor: who, remote: "merged" })
    else Set()

  pure def Record(s: State): Set[State] =
    if (and { s.host == "first", s.remote == "merged", s.actor == "caller" })
      Set({ ...s, receipt: "saved" })
    else Set()

  // The lost receipt and actual actor are trace markers, not reader inputs.
  pure def Crash(s: State): Set[State] =
    if (s.host == "first") Set({ ...s,
      host: "second",
      receipt: if (s.receipt == "absent" and s.remote == "merged") "lost" else s.receipt
    }) else Set()

  // Public evidence omits policy-only drift and the identity of the winner.
  // A preview may have the expected parents and tree even before a merge.
  pure def Observation(s: State): Snapshot = {
    available: true, merged: s.remote == "merged",
    oid: if (s.remote == "merged") "landed" else "preview",
    base: s.inputs != "base", head: s.inputs != "head", tree: s.inputs != "tree",
    target: s.inputs != "target", ordinary: s.inputs != "method"
  }

  pure def Read(s: State): Set[State] =
    if (s.host == "second" and Set("unread", "hold").contains(s.result))
      Set(Observation(s), Unavailable).map(view => { ...s, snapshot: view, result: "inspect" })
    else Set()

  // The provider can change between Read and Decide. Classify only the
  // captured evidence and whether the comparison checkpoint was retained.
  pure def Classify(view: Snapshot, retained: bool): str =
    if (not(view.available)) "hold"
    else if (not(view.merged)) "hold"
    else if (not(retained) or not(view.ordinary)) "unverified"
    else if (and { view.base, view.head, view.tree, view.target }) "matches"
    else "different"

  pure def Decide(s: State): Set[State] =
    if (s.result == "inspect") Set({ ...s, result: Classify(s.snapshot, s.retained) })
    else Set()

  pure def Next(s: State): Set[State] = {
    val queue = if (s.remote == "inFlight") AdvanceTo(s, "queued") else Set()
    Set(s).union(queue).union(AdvanceTo(s, "closed")).union(Drift(s))
      .union(Land(s, "caller")).union(Land(s, "other")).union(Record(s))
      .union(Crash(s)).union(Read(s)).union(Decide(s))
  }

  // Only the checker knows the ground truth. A match establishes a historical
  // effect, not the requester, policy generation, or current branch tip.
  pure def SoundMatch(s: State): bool =
    s.result != "matches" or and {
      s.remote == "merged", s.retained, Set("original", "policy").contains(s.inputs),
      s.snapshot.oid == "landed"
    }
  pure def NoFalseMismatch(s: State): bool =
    s.result != "different" or and {
      s.remote == "merged", s.retained, Set("base", "head", "tree", "target").contains(s.inputs)
    }
  pure def NoGuess(s: State): bool =
    Set("unread", "inspect", "hold").contains(s.result) or and {
      s.snapshot.available, s.snapshot.merged,
      Set("matches", "different", "unverified").contains(s.result)
    }
  pure def HeadGuard(s: State): bool = s.actor != "caller" or s.inputs != "head"
  pure def ExactGuard(s: State): bool =
    s.adapter != "exact" or s.actor != "caller" or s.inputs == "original"

  pure def safe(s: State): bool = and {
    NoGuess(s), SoundMatch(s), NoFalseMismatch(s), HeadGuard(s), ExactGuard(s)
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
    assert(seen.exists(s => s.result == "matches" and s.receipt == "lost" and s.actor == "caller" and
      s.inputs == "original")),
    assert(seen.exists(s => s.result == "matches" and s.receipt == "lost" and s.actor == "other" and
      s.inputs == "original")),
    assert(seen.exists(s => s.result == "inspect" and s.snapshot.available and s.remote == "merged" and
      not(s.snapshot.merged))),
    assert(seen.exists(s => s.result == "different" and s.actor == "caller" and s.inputs == "base")),
    assert(seen.exists(s => s.result == "matches" and s.actor == "caller" and s.inputs == "policy")),
    assert(seen.exists(s => s.result == "unverified" and not(s.retained) and s.inputs == "original")),
    assert(seen.exists(s => s.result == "hold" and s.remote == "queued" and s.snapshot.available))
  }

  run exhaustiveTest = assert(F::check(initial, Next, safe, (s, t) => true, 1310, 7, witnesses))
}
