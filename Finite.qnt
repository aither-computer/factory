/// Finite, explicit successor relations. No sampling or external solver.
module Finite {
  pure def require(label: str, condition: bool, witness: a): bool =
    if (condition) true else assert(q::debug(label, (witness, condition))._2)

  // Check edges before discarding previously visited targets. The last round
  // must close the graph, not simply stop at a chosen trace length.
  pure def check(starts: Set[a], succ: (a) => Set[a], holds: (a) => bool,
                 edge: (a, a) => bool, count: int, depth: int,
                 witnesses: (Set[a]) => bool): bool = {
    val result = range(0, depth).foldl({ seen: Set(), todo: starts, depth: 0 }, (r, i) => {
      if (r.todo == Set()) r else {
        val seen = r.seen.union(r.todo)
        val targets = r.todo.map(s => {
          val ts = succ(s)
          val ok = and {
            require("unsafe state", holds(s), s),
            require("deadlock", ts != Set(), s),
            ts.forall(t => require("invalid edge", edge(s, t), (s, t)))
          }
          if (ok) ts else Set()
        }).flatten()
        { seen: seen, todo: targets.exclude(seen), depth: i + 1 }
      }
    })
    and {
      starts != Set(),
      q::debug("distinct states", result.seen.size()) == count,
      q::debug("depth", result.depth) == depth,
      result.todo == Set(),
      witnesses(result.seen)
    }
  }

  // Under weak fairness of the whole nonstuttering step, a path avoiding
  // the goal must be able to move. Keep revisits across rounds: a cycle
  // must never be mistaken for exhaustion of the search frontier.
  pure def progress(starts: Set[a], succ: (a) => Set[a], goal: (a) => bool, fuel: int): bool = {
    val left = range(0, fuel).foldl(starts.filter(s => not(goal(s))), (front, _) =>
      front.map(s => {
        val moves = succ(s).exclude(Set(s))
        if (moves == Set()) Set(s) else moves.filter(t => not(goal(t)))
      }).flatten())
    left == Set()
  }

  run cycleTest = and {
    assert(progress(Set(0), x => Set(1 - x), x => x == 1, 3)),
    assert(not(progress(Set(0), x => Set(1 - x), x => x == 2, 3))),
    assert(not(progress(Set(0), x => Set(x), x => x == 1, 3)))
  }
}
