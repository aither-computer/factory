"""Run each finite baseline and its single-fault controls in disposable copies."""

from pathlib import Path
import re
import subprocess
import sys
import tempfile

from faults import FAULTS

ROOT = Path(__file__).resolve().parents[1]


def replace_once(text, old, new):
    if text.count(old) != 1 or old == new:
        raise ValueError(f"expected one unambiguous change: {old!r} -> {new!r}")
    return text.replace(old, new)


def mutate(sources, model, detector, old, new):
    target = {"D::Qualified": "Delivery", "progress": "Finite"}.get(detector, model)
    changed = replace_once(sources[target], old, new)
    test = changed if target == model else sources[model]

    # Keep the real aggregate gate. At its failures, distinguish the requested
    # predicate from other possible failures in this same mutant. Only that
    # predicate can emit the diagnostic immediately before F::require aborts.
    label = f"detected {detector}"
    if detector == "progress":
        before = "assert(F::progress(initial, Next, done, 32))"
        after = f'F::require("{label}", F::progress(initial, Next, done, 32), 32)'
    elif detector in ("NoLateClaim", "DriftFence"):
        before = "F::check(initial, Next, safe, edge,"
        after = ("F::check(initial, Next, safe, (s, t) => if (edge(s, t)) true "
                 f'else F::require("{label}", {detector}(s, t), (s, t)),')
    else:
        state = "s.delivery" if detector == "D::Qualified" else "s"
        before = "F::check(initial, Next, safe,"
        after = ("F::check(initial, Next, s => if (safe(s)) true "
                 f'else F::require("{label}", {detector}({state}), s),')
    return {target: changed, model: replace_once(test, before, after)}


def run(sources, model, detector=None):
    name = "cycleTest" if model == "Finite" else "exhaustiveTest"
    with tempfile.TemporaryDirectory() as directory:
        for module, text in sources.items():
            (Path(directory) / f"{module}.qnt").write_text(text)
        result = subprocess.run([
            "timeout", "-k", "1s", "180s" if model == "Recovery" else "60s",
            "quint", "test", f"{model}.qnt", "--backend=rust", "--max-samples=1",
            "--verbosity=3", f"--match=^{name}$",
        ], cwd=directory, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    log = result.stdout
    if detector is None:
        # A matching imported test or zero tests is not a baseline pass.
        passed = f"ok {name} passed 1 test(s)"
        if result.returncode == 0 and passed in log:
            if model == "Finite":
                print(f"{model}: {name} passed", flush=True)
                return
            graph = re.match(r"\s+\[DEBUG\] distinct states (\d+)\s+\[DEBUG\] depth (\d+)", log.split(passed)[1])
            if graph:
                print(f"{model}: {graph[1]} states, depth {graph[2]}", flush=True)
                return
    elif result.returncode == 1:
        # Quint also runs matching imported tests. Breaking the performance
        # guard in Delivery must fail both Delivery and its Integration caller.
        expected = {name: f"detected {detector}"}
        if detector == "D::Qualified":
            expected["D::exhaustiveTest"] = "unsafe state"
        failures = re.findall(r"(?m)^  \d+\) (\S+):\s+Error \[QNT508\]: Assertion failed", log)
        if (sorted(failures) == sorted(expected)
                and re.search(rf"(?m)^  {len(expected)} failed$", log)
                and all(f") {test} failed after 1 test(s)" in log
                        and re.search(rf"(?m)^\s+\[DEBUG\] {re.escape(label)}\s", log)
                        for test, label in expected.items())):
            return
    raise SystemExit(f"{model}: expected {detector or 'success'}, exit {result.returncode}\n{log}")


def main(models):
    sources = {file.stem: file.read_text() for file in ROOT.glob("*.qnt")}
    missing = set(sources) ^ (set(FAULTS) | {"Finite"})
    missing.update(model for model, cases in FAULTS.items() if not cases)
    if missing:
        raise SystemExit(f"Missing model or controls: {sorted(missing)}")
    if set(models) - FAULTS.keys():
        raise SystemExit(f"Unknown models: {set(models) - FAULTS.keys()}")
    version = subprocess.check_output(["quint", "--version"], text=True, timeout=10).strip()
    if version != "0.35.0":
        raise SystemExit(f"Expected Quint 0.35.0, got {version}")
    run(sources, "Finite")
    for model in models or FAULTS:
        run(sources, model)
        for detector, old, new in FAULTS[model]:
            print(f"  {detector}: {old!r} -> {new!r}", flush=True)
            changes = mutate(sources, model, detector, old, new)
            run(sources | changes, model, detector)
        print(f"{model}: {len(FAULTS[model])} controls passed", flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
