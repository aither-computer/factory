module Orchestration {
  import Finite as F from "./Finite"
  // Review and verification may overlap but neither substitutes for the other.
  pure val Roles = Set("build", "verify", "review")
  pure def Actors(r: str): Set[str] =
    if (r == "build") Set("worker")
    else if (r == "verify") Set("examiner", "alternate", "alias")
    else Set("reader", "alias", "examiner")
  pure def Controls(a: str): str = if (a == "alias") "worker" else a
  pure val Dimensions = Set("tokens", "compute", "money")
  pure val Price = Map(
    "build" -> Map("tokens" -> 2, "compute" -> 1, "money" -> 2),
    "verify" -> Map("tokens" -> 1, "compute" -> 2, "money" -> 1),
    "review" -> Map("tokens" -> 1, "compute" -> 1, "money" -> 2)
  )
  pure val Limit = Map("tokens" -> 8, "compute" -> 8, "money" -> 10)
  pure val Tight = Map("tokens" -> 3, "compute" -> 3, "money" -> 4)
  pure val Empty = Roles.mapBy(_ => "none")
  pure val Zero = Dimensions.mapBy(_ => 0)

  type State = {
    short: str, sample: str, generation: int, active: str, selected: str -> str,
    source: str -> str, done: Set[str], prior: Set[str], charged: str -> int,
    authorizer: str, approval: int
  }
  pure def eligible(s: State): bool = s.approval != 0
  pure def Cap(s: State, d: str): int = if (s.short == d) Tight.get(d) else Limit.get(d)
  pure val initial: Set[State] = Dimensions.union(Set("none")).map(short =>
    Set("good", "hiddenFault", "newFault").map(sample => {
      short: short, sample: sample, generation: 1, active: "original", authorizer: "none",
      selected: Empty, source: Empty, done: Set(), prior: Set(), charged: Zero, approval: 0
    })).flatten()

  pure def Started(s: State): Set[str] = Roles.filter(r => s.selected.get(r) != "none")
  pure def Live(s: State): Set[str] = Started(s).exclude(s.done)
  pure def Independent(s: State, a: str): bool =
    Started(s).forall(q => Controls(s.selected.get(q)) != Controls(a))

  // Check the whole debit before selecting an actor and a source for this role.
  pure def Start(s: State, r: str): Set[State] =
    if (and {
      not(Started(s).contains(r)), r == "build" or s.done.contains("build"),
      Dimensions.forall(d => s.charged.get(d) + Price.get(r).get(d) <= Cap(s, d)),
    }) {
      val debit = Dimensions.mapBy(d => s.charged.get(d) + Price.get(r).get(d))
      val contexts = Set("pinned", "direct", "stale").filter(c => Set("pinned", "direct").contains(c))
      Actors(r).filter(a => Independent(s, a)).map(a => contexts.map(c => {
        ...s, charged: debit, selected: s.selected.set(r, a), source: s.source.set(r, c)
      })).flatten()
    } else Set()

  pure def Finish(s: State, r: str): State = { ...s, done: s.done.union(Set(r)) }

  // A proposal can pass visible controls and still be permissive on novel
  // inputs. Evaluate the incumbent independently, even after adoption.
  pure def Incumbent(s: State): bool = s.sample != "hiddenFault"
  pure def Additional(s: State): bool = s.active != "tighter" or s.sample != "newFault"
  pure def Decide(s: State, g: int): Set[State] =
    if (s.done == Roles and g == s.generation and Incumbent(s) and Additional(s))
      Set({ ...s, approval: g })
    else Set()

  // Only the owner may adopt a qualified addition between quiescent attempts.
  // The debit survives adoption; the old roles and approval do not.
  pure def Adopt(s: State): Set[State] =
    if (s.generation == 1 and Live(s) == Set()) {
      val authors = Set("owner", "worker").filter(who => who == "owner")
      val proposals = Set("tighter", "overfit", "failedControls").filter(p => p != "failedControls")
      authors.map(who => proposals.map(proposal => {
        ...s, generation: 2, active: proposal, authorizer: who, prior: Started(s),
        selected: Empty, source: Empty, done: Set(), approval: 0
      })).flatten()
    } else Set()

  // Late eligibility requests remain possible for every previous generation.
  pure def Next(s: State): Set[State] = Set(s)
    .union(Roles.map(r => Start(s, r)).flatten())
    .union(Live(s).map(r => Finish(s, r)))
    .union(1.to(s.generation).map(g => Decide(s, g)).flatten())
    .union(Adopt(s))

  // Literal expected principals and charges, independent of dispatch filters.
  pure def Separated(s: State): bool = and {
    Set("none", "worker").contains(s.selected.get("build")),
    Set("none", "examiner", "alternate").contains(s.selected.get("verify")),
    Set("none", "reader", "examiner").contains(s.selected.get("review")),
    s.selected.get("review") == "examiner" implies s.selected.get("verify") != "examiner",
  }
  pure def ReadyInputs(s: State): bool = and {
    Started(s).exclude(Set("build")) != Set() implies s.done.contains("build"),
    Started(s).forall(r => Set("pinned", "direct").contains(s.source.get(r))),
  }
  pure def Count(s: State, r: str): int =
    (if (s.prior.contains(r)) 1 else 0) + (if (Started(s).contains(r)) 1 else 0)
  pure def Balanced(s: State): bool = {
    val build = Count(s, "build")
    val verify = Count(s, "verify")
    val review = Count(s, "review")
    and {
      s.charged.get("tokens") == 2 * build + verify + review,
      s.charged.get("compute") == build + 2 * verify + review,
      s.charged.get("money") == 2 * build + verify + 2 * review,
      Dimensions.forall(d => s.charged.get(d) <= Cap(s, d)),
    }
  }
  pure def Protected(s: State): bool = s.generation == 2 implies
    (s.authorizer == "owner" and Set("tighter", "overfit").contains(s.active))
  pure def Current(s: State): bool = eligible(s) implies (s.done == Roles and s.approval == s.generation)
  pure def NoWeaker(s: State): bool = eligible(s) implies
    (s.sample != "hiddenFault" and not(s.active == "tighter" and s.sample == "newFault"))
  pure def safe(s: State): bool = and {
    Separated(s), ReadyInputs(s), Balanced(s), Protected(s), Current(s), NoWeaker(s),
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
    assert(seen.exists(s => Live(s) == Set("verify", "review") and s.source.get("verify") == "direct" and
      s.source.get("review") == "pinned")),
    assert(seen.exists(s => eligible(s) and s.selected.get("review") == "examiner" and
      s.selected.get("verify") == "alternate")),
    assert(seen.exists(s => s.generation == 2 and s.prior == Roles and eligible(s) and s.charged == Limit)),
    assert(seen.exists(s => s.active == "overfit" and s.sample == "hiddenFault" and s.done == Roles and
      not(eligible(s)))),
    assert(seen.exists(s => s.active == "tighter" and s.sample == "newFault" and s.done == Roles and not(eligible(s)))),
    assert(seen.exists(s => s.generation == 2 and s.prior == Roles and s.done == Set() and not(eligible(s))))
  }

  run exhaustiveTest = assert(F::check(initial, Next, safe, (s, t) => true, 6018, 15, witnesses))
}
