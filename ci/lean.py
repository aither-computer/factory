"""Check the reviewed Lean contracts, then break each decision in scratch."""

import json
import os
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
LEAN = os.environ.get("LEAN", "lean")
ALLOWED = {"propext", "Quot.sound", "Classical.choice"}

# Have Lean check the types, including the hypotheses, rather than accepting
# an axiom report for a different theorem that happens to have the same name.
COST = """
open Factory.Cost
example {b a l h x : Nat} : classify b a l h = .within → x ≤ h →
    100 * x ≤ (100 + a) * b := within_bound
example {b a l h x : Nat} : classify b a l h = .regression → l ≤ x →
    (100 + a) * b < 100 * x := regression_bound
example (b a l h : Nat) : classify b a l h = .uncertain ↔
    b ≠ 0 ∧ l ≤ h ∧ 100 * l ≤ (100 + a) * b ∧ (100 + a) * b < 100 * h :=
  uncertain_iff b a l h
"""
POLICY = """
open Factory.Policy
variable {S : Type} (base : S → Prop) (prior extra : List (S → Prop)) (x : S)
example : accepts base (extra ++ prior) x → accepts base prior x := preserves base prior extra x
example : accepts base prior x ↔ base x ∧ ∀ g ∈ prior, g x := exact_gates base prior x
"""


def compile_lean(path, source, *, reject=None):
    path.write_text(source)
    result = subprocess.run(
        [LEAN, "--json", "-DwarningAsError=true", path.name], cwd=path.parent,
        text=True, stdout=subprocess.PIPE, timeout=60,
    )
    messages = [json.loads(line) for line in result.stdout.splitlines()]
    errors = [m for m in messages if m["severity"] == "error"]
    if reject is not None:
        start, end = reject
        if result.returncode == 1 and any(start <= m["pos"]["line"] < end for m in errors):
            return
        raise SystemExit(f"{path.name}: expected a proof failure on lines {start}–{end-1}\n{result.stdout}")
    if result.returncode or errors:
        raise SystemExit(f"{path.name}: Lean failed ({result.returncode})\n{result.stdout}")
    return messages


def check(path, names, contracts, old, new, counterexample):
    source = (ROOT / path.name).read_text()
    messages = compile_lean(path, source + contracts)
    pending = {f"Factory.{path.stem}.{name}" for name in names}
    for message in messages:
        report = message["data"]
        match = re.fullmatch(r"'([^']+)' (?:does not depend on any axioms|depends on axioms: \[(.*?)\])", report.strip(), re.S)
        if not match:
            continue
        name, axioms = match.groups()
        if name not in pending or set(re.findall(r"[^,\s]+", axioms or "")) - ALLOWED:
            raise SystemExit(f"Unexpected axiom report: {report}")
        print(report)
        pending.remove(name)
    if pending:
        raise SystemExit(f"Missing axiom reports: {sorted(pending)}")

    # First require the changed definition to elaborate and exhibit the bug.
    # Then require an error in the affected proof, not just a later example.
    if source.count(old) != 1:
        raise SystemExit(f"{path.name}: expected exactly one {old!r}")
    mutant = source.replace(old, new)
    prefix, proof = mutant.split(f"theorem {names[0]} ", 1)
    definitions = prefix.rsplit("/--", 1)[0]
    compile_lean(path, definitions + counterexample + f"\nend Factory.{path.stem}\n")
    start = prefix.count("\n") + 1
    end = start + proof.split(f"theorem {names[1]} ", 1)[0].count("\n")
    compile_lean(path, mutant, reject=(start, end))
    print(f"{path.name}: counterexample confirmed, {names[0]} rejected the change")


def main():
    for key in ("LEAN_PATH", "LEAN_SRC_PATH"):
        os.environ.pop(key, None)
    version = subprocess.check_output([LEAN, "--version"], text=True, timeout=10)
    if not version.startswith("Lean (version 4.36.0,"):
        raise SystemExit(f"Expected Lean 4.36.0, got {version}")
    with tempfile.TemporaryDirectory() as directory:
        work = Path(directory)
        check(work / "Cost.lean", ("within_bound", "regression_bound", "uncertain_iff"), COST,
              "100 * hi ≤", "100 * lo ≤", "example : classify 100 5 104 106 = .within := by decide")
        check(work / "Policy.lean", ("preserves", "exact_gates"), POLICY,
              "gate :: rest, x => accepts base rest x ∧ gate x", "gate :: _, x => gate x",
              "example : accepts (fun _ : Nat => False) [fun _ => True] 0 := trivial")


if __name__ == "__main__":
    main()
