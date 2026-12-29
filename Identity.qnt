module Identity {
  import Finite as F from "./Finite"
  // Four decisions on one packet. Login names are verified contexts, not
  // caller-selected roles. Three privileged-looking aliases belong to the author.
  pure val Steps = ["submit", "grade", "approve", "intent"]
  pure def Candidates(op: str): Set[str] =
    if (op == "submit") Set("worker", "unknownDevice")
    else if (op == "grade") Set("judgeJob", "workerJob", "prJob", "foreignRepo")
    else if (op == "approve") Set("reviewer", "secondLogin")
    else Set("integrator", "workerApp")

  pure def Bound(login: str): bool =
    not(Set("unknownDevice", "prJob", "foreignRepo").contains(login))

  pure def Controls(login: str): str =
    if (Set("worker", "workerJob", "secondLogin", "workerApp").contains(login))
      "author"
    else login

  type Grant = { login: str, operation: str, epoch: int }
  type Consumption = {
    holder: str, operation: str, target: str, issued: Grant,
    active: bool, epoch: int, timedOut: bool, replay: bool
  }
  type State = {
    log: List[str], grant: Grant, used: bool, expired: bool,
    version: int, enabled: bool, last: Consumption
  }

  // One outstanding grant suffices to expose stale authorization. The last
  // consumption is meaningful only for a nonempty log.
  pure val Vacant: Grant = { login: "none", operation: "none", epoch: 0 }
  pure val initial: Set[State] = Set({
    log: [], grant: Vacant, used: false, expired: false, version: 1, enabled: true,
    last: {
      holder: "none", operation: "none", target: "none", issued: Vacant,
      active: false, epoch: 0, timedOut: false, replay: false
    }
  })

  // The length is the zero-based index of the next operation.
  pure def Current(s: State): int = s.log.length()
  pure def Independent(s: State, login: str): bool =
    s.log.indices().forall(i => Controls(login) != Controls(s.log.nth(i)))

  pure def Issue(s: State, login: str): Set[State] =
    if (and { s.enabled, s.grant == Vacant, Bound(login), Independent(s, login) })
      Set({ ...s,
        grant: { login: login, operation: Steps.nth(Current(s)), epoch: s.version },
        used: false, expired: false
      })
    else Set()

  // A real token can be presented by the wrong principal, for a different
  // write, or against a stale or unrelated target. Check all three at use.
  pure def Use(s: State): Set[State] =
    if (and { s.enabled, s.grant.epoch == s.version, not(s.expired), not(s.used) })
      tuples(
        Set(s.grant.login, "worker"),
        Set(s.grant.operation, "grade", "approve", "intent", "release"),
        Set("bound", "otherProject", "oldAttempt", "retiredGrant")
      ).filter(((presenter, op, scope)) => and {
        presenter == s.grant.login,
        op == s.grant.operation,
        scope == "bound"
      }).map(((presenter, op, scope)) => {
        ...s, log: s.log.append(presenter), used: true,
        last: {
          holder: presenter, operation: op, target: scope, issued: s.grant,
          active: s.enabled, epoch: s.version, timedOut: s.expired, replay: s.used
        }
      })
    else Set()

  pure def Expire(s: State): Set[State] =
    if (s.grant != Vacant) Set({ ...s, expired: true }) else Set()

  pure def Revoke(s: State): Set[State] =
    if (s.enabled and s.version == 1) Set({ ...s, version: 2, enabled: false }) else Set()

  // Reinstatement does not restore the previous trust generation.
  pure def Reinstate(s: State): Set[State] =
    if (not(s.enabled)) Set({ ...s, enabled: true }) else Set()

  pure def Discard(s: State): Set[State] =
    if (s.grant != Vacant) Set({ ...s, grant: Vacant }) else Set()

  pure def Next(s: State): Set[State] = {
    val issues = if (Current(s) < Steps.length())
      Candidates(Steps.nth(Current(s))).map(login => Issue(s, login)).flatten()
    else Set()
    val uses = if (s.grant != Vacant) Use(s) else Set()
    Set(s).union(issues).union(uses).union(Expire(s)).union(Revoke(s))
      .union(Reinstate(s)).union(Discard(s))
  }

  // Check the facts at consumption, not the trust state after a revocation.
  pure def TrustedSource(s: State): bool =
    not(Set("unknownDevice", "prJob", "foreignRepo").contains(s.grant.login))

  pure def SeparateControllers(s: State): bool =
    s.log.indices().forall(i => s.log.indices().forall(j =>
      i == j or Controls(s.log.nth(i)) != Controls(s.log.nth(j))))

  pure def RightRole(s: State): bool = {
    val roles = ["worker", "judgeJob", "reviewer", "integrator"]
    s.log.indices().forall(i => i < Steps.length() and s.log.nth(i) == roles.nth(i))
  }

  pure def NoResurrection(s: State): bool =
    s.log.length() == 0 or (s.last.active and s.last.issued.epoch == s.last.epoch)
  pure def LiveAtUse(s: State): bool = s.log.length() == 0 or not(s.last.timedOut)
  pure def SingleUse(s: State): bool = s.log.length() == 0 or not(s.last.replay)
  pure def BoundHolder(s: State): bool =
    s.log.length() == 0 or s.last.holder == s.last.issued.login
  pure def BoundWrite(s: State): bool =
    s.log.length() == 0 or and {
      s.log.length() <= Steps.length(),
      s.last.operation == Steps.nth(s.log.length() - 1),
      s.last.target == "bound"
    }

  pure def safe(s: State): bool = and {
    TrustedSource(s), NoResurrection(s), LiveAtUse(s), SingleUse(s),
    BoundHolder(s), BoundWrite(s), SeparateControllers(s), RightRole(s)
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
    assert(seen.exists(s => s.log.length() == 4 and s.version == 1)),
    assert(seen.exists(s => s.grant.login == "reviewer" and not(s.used) and not(s.enabled))),
    assert(seen.exists(s => s.grant.login == "reviewer" and s.enabled and s.grant.epoch < s.version and not(s.used))),
    assert(seen.exists(s => s.log.length() == 4 and s.last.epoch == 2 and s.last.issued.epoch == 2)),
    assert(seen.exists(s => s.log.length() == 1 and not(s.enabled) and s.last.epoch == 1))
  }

  run exhaustiveTest = assert(F::check(initial, Next, safe, (s, t) => true, 132, 16, witnesses))
}
