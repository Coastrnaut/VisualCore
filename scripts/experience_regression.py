#!/usr/bin/env python3
"""Shared runner of the per-experience regression commands (feature R03-G02-09, task T-R03G0209-006): the parts, the
`--only`, `--skip-simulator` and `--dry-run` options, the simulator runtime check, the streamed child output, the
first-failing-test parser and the summary lines that `scripts/harmonic_helix_regression.py` had on its own. Each
experience script holds only a `Settings` and calls `main(settings, argv, root, run)`.

Parts, in the order `Settings.parts` names them (any subset of these):

- host: `swift test --package-path <package> --filter <host filter>`.
- one part per entry of `Settings.runtimes` (e.g. sim27 / sim26): `scripts/xcodebuild_package.py --action test` on
  that runtime's simulator, once per `SimulatorRun` in order; a run with `stills=True` gets
  `TEST_RUNNER_VC_WRITE_STILLS=<root>/<stills>/<runtime folder>` in front. The part passes only when every run passes.
- memory: the memory suites alone on `Settings.memory_destination` with `Settings.memory_env` in front.
- stills: `scripts/compare_stills.py --dir <stills>`; NOT RUN when a runtime folder is missing there.
- package: `scripts/check_package_manifest.py --experience <experience>` (only when `Settings.experience` is set).

Every simulator run (the runtime parts and memory) is stopped after `Settings.max_seconds` and reported as FAIL naming
the test it was on. A runtime that is not installed (`no available iPhone simulator for iOS <runtime>`) makes the part
NOT RUN, never PASS. Each part prints `<name>-regression <part>: PASS|FAIL (...)|NOT RUN (...)`, then
`<name>-regression: PASS|FAIL`; exit code 0 only when every selected part ran and passed. Deterministic (no clock other
than the child time limit, no random source, no network); standard library only.
"""
from __future__ import annotations

import argparse
import contextlib
import os
import re
import signal
import subprocess
import sys
import threading
from dataclasses import dataclass, field
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

MAX_SECONDS = 540
TIMED_OUT = 124
STILLS_VARIABLE = "TEST_RUNNER_VC_WRITE_STILLS"

SWIFT_TESTING_FAILURE = re.compile(r"✘ Test ([^\s(]+)\(")
XCTEST_FAILURE = re.compile(r"Test Case '-\[[^\]]*?(\w+)\]' failed")
SWIFT_TESTING_STARTED = re.compile(r"◇ Test ([^\s(]+)\(\) started")
XCTEST_STARTED = re.compile(r"Test Case '-\[[^\]]*?(\w+)\]' started")
MISSING_RUNTIME = re.compile(r"no available iPhone simulator for iOS (\S+)")

# The defaults every game regression shares (lift L10, feature R03-G04-09; `Settings.for_game`).
ROUND_THREE_PACKAGE = "Packages/ExperiencesRound03"
ROUND_THREE_SCHEME = "ExperiencesRound03-Package"
DEFAULT_RUNTIMES = {"sim27": ("sim-27.2", "ios27"), "sim26": ("sim-26.5", "ios26")}
DEFAULT_MEMORY_DESTINATION = "sim-27.2"
GAME_PARTS = ("host", "sim27", "sim26", "memory", "stills", "package")


@dataclass(frozen=True)
class SimulatorRun:
    """One `xcodebuild_package.py --action test` run of a runtime part: the `--only-testing` suites, and whether the
    run carries `TEST_RUNNER_VC_WRITE_STILLS` naming that runtime's stills folder."""
    tests: tuple[str, ...]
    stills: bool = False


@dataclass(frozen=True)
class Settings:
    """What one experience's regression command runs. `name` prefixes the summary lines (`<name>-regression`);
    `runtimes` maps a part name to (simulator destination, stills folder name), in run order; `parts` is the full
    run order and the `--only` choices; `description` is the `--help` text (the experience script's docstring)."""
    name: str
    package: str
    scheme: str
    host_filter: str
    runtimes: dict[str, tuple[str, str]]
    simulator_runs: tuple[SimulatorRun, ...]
    memory_tests: tuple[str, ...]
    memory_env: str
    stills: str
    parts: tuple[str, ...]
    memory_destination: str = "sim-27.2"
    experience: str | None = None
    max_seconds: int = MAX_SECONDS
    description: str = field(default="", compare=False)

    @property
    def simulator_parts(self) -> tuple[str, ...]:
        """The parts that need a simulator (every runtime part and memory), in `parts` order."""
        return tuple(p for p in self.parts if p in self.runtimes or p == "memory")

    @classmethod
    def for_game(cls, module: str, name: str, suites: tuple[str, ...], *,
                 extra_runs: tuple[tuple[str, ...], ...] = (), memory_suites: tuple[str, ...] = ("Memory",),
                 experience: str | None = None, parts: tuple[str, ...] = GAME_PARTS,
                 package: str = ROUND_THREE_PACKAGE, scheme: str = ROUND_THREE_SCHEME,
                 description: str = "") -> "Settings":
        """The settings of one game's regression from its module prefix (feature R03-G04-09, lift L10).

        `module` is the target prefix (e.g. "PrismSymphony"), `name` the summary and stills slug (e.g.
        "prism-symphony"). The runs, in order: `<module>ExperienceTests/<module>GoldenFrameTests` alone with stills;
        `<module>CoreTests`, `<module>SceneTests` and `<module>ExperienceTests/<module><suite>Tests` for each of
        `suites` in the given order; then each of `extra_runs` (suite names, same form) in a run of its own. Memory:
        `<module>ExperienceTests/<module><suite>Tests` for each of `memory_suites` with
        `TEST_RUNNER_<NAME>_MEMORY_ISOLATED=1` (NAME: `name` upper-cased, "-" → "_"). Stills:
        `docs/apps/<name>/stills-golden`. Runtimes, memory destination and time limit are the shared defaults.
        Deterministic; pure."""
        def suite(short: str) -> str:
            return f"{module}ExperienceTests/{module}{short}Tests"
        runs = [SimulatorRun((suite("GoldenFrame"),), stills=True),
                SimulatorRun((f"{module}CoreTests", f"{module}SceneTests") + tuple(suite(s) for s in suites))]
        runs.extend(SimulatorRun(tuple(suite(s) for s in run)) for run in extra_runs)
        return cls(
            name=name,
            package=package,
            scheme=scheme,
            host_filter=module,
            runtimes=dict(DEFAULT_RUNTIMES),
            simulator_runs=tuple(runs),
            memory_tests=tuple(suite(s) for s in memory_suites),
            memory_env=f"TEST_RUNNER_{name.upper().replace('-', '_')}_MEMORY_ISOLATED=1",
            memory_destination=DEFAULT_MEMORY_DESTINATION,
            stills=f"docs/apps/{name}/stills-golden",
            experience=experience,
            parts=parts,
            max_seconds=MAX_SECONDS,
            description=description,
        )


def package_test(settings: Settings, destination: str, tests: tuple[str, ...],
                 env: list[str] | None = None) -> list[str]:
    """One `xcodebuild_package.py --action test` run of `tests` on `destination`, with `env` assignments in front."""
    prefix = ["env", *env] if env else []
    return [*prefix, "python3", "scripts/xcodebuild_package.py", "--package", settings.package, "--scheme",
            settings.scheme, "--destination", destination, "--action", "test", "--only-testing", *tests]


def part_commands(settings: Settings, part: str, root: Path) -> list[list[str]]:
    """The commands of one part, in order; every argv runs from the repository root. The stills folder is passed as
    an absolute path built from `root`, because the test process does not run in the repository."""
    if part == "host":
        return [["swift", "test", "--package-path", settings.package, "--filter", settings.host_filter]]
    if part in settings.runtimes:
        destination, folder = settings.runtimes[part]
        stills = f"{STILLS_VARIABLE}={root / settings.stills / folder}"
        cmds: list[list[str]] = []
        for sim_run in settings.simulator_runs:
            cmds.append(package_test(settings, destination, sim_run.tests, [stills] if sim_run.stills else None))
        return cmds
    if part == "memory":
        return [package_test(settings, settings.memory_destination, settings.memory_tests, [settings.memory_env])]
    if part == "stills":
        return [["python3", "scripts/compare_stills.py", "--dir", settings.stills]]
    if part == "package":
        if not settings.experience:
            raise ValueError(f"{settings.name}: the package part needs Settings.experience")
        return [["python3", "scripts/check_package_manifest.py", "--experience", settings.experience]]
    raise ValueError(f"{settings.name}: unknown part {part}")


def commands(settings: Settings, root: Path = ROOT) -> list[tuple[str, list[list[str]]]]:
    """The parts in run order, each as (name, [argv, ...])."""
    return [(part, part_commands(settings, part, root)) for part in settings.parts]


def first_failing(output: str) -> str | None:
    """The name of the first failing test in the output: swift-testing `✘ Test name(` or XCTest
    `Test Case '-[Module.Class name]' failed`, whichever comes first; None when no line matches."""
    for line in output.splitlines():
        for pattern in (SWIFT_TESTING_FAILURE, XCTEST_FAILURE):
            match = pattern.search(line)
            if match:
                return match.group(1)
    return None


def last_started(output: str) -> str | None:
    """The name of the last test that started (swift-testing `◇ Test name() started` or XCTest
    `Test Case '-[Module.Class name]' started`); None when no line matches."""
    name = None
    for line in output.splitlines():
        for pattern in (SWIFT_TESTING_STARTED, XCTEST_STARTED):
            match = pattern.search(line)
            if match:
                name = match.group(1)
    return name


def missing_runtime(output: str) -> str | None:
    """The runtime the package runner found no simulator for, or None."""
    match = MISSING_RUNTIME.search(output)
    return match.group(1) if match else None


def tee_run(cmd: list[str], cwd: Path, max_seconds: int | None = None) -> tuple[int, str]:
    """Runs cmd in cwd, streaming its combined output to stdout while collecting it; returns (exit code, output).
    With `max_seconds`, the whole process group is stopped after that many seconds and the code is 124."""
    lines: list[str] = []
    with subprocess.Popen(cmd, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
                          encoding="utf-8", errors="replace", bufsize=1, start_new_session=True) as proc:
        assert proc.stdout is not None

        def pump() -> None:
            for line in proc.stdout:
                sys.stdout.write(line)
                sys.stdout.flush()
                lines.append(line)

        reader = threading.Thread(target=pump, daemon=True)
        reader.start()
        try:
            code = proc.wait(timeout=max_seconds)
        except subprocess.TimeoutExpired:
            with contextlib.suppress(ProcessLookupError):
                os.killpg(proc.pid, signal.SIGTERM)
            try:
                proc.wait(timeout=10)
            except subprocess.TimeoutExpired:
                with contextlib.suppress(ProcessLookupError):
                    os.killpg(proc.pid, signal.SIGKILL)
                proc.wait()
            code = TIMED_OUT
        reader.join(timeout=10)
    return code, "".join(lines)


def summary(settings: Settings, part: str, status: str) -> str:
    """One summary line for a part."""
    return f"{settings.name}-regression {part}: {status}"


def run_part(settings: Settings, part: str, cmds: list[list[str]], root: Path, run) -> str:
    """Runs the commands of one part in order, stopping at the first that does not pass; returns its status."""
    limit = settings.max_seconds if part in settings.simulator_parts else None
    for cmd in cmds:
        print("$ " + " ".join(cmd), flush=True)
        code, output = run(cmd, root, limit)
        if code == 0:
            continue
        runtime = missing_runtime(output)
        if runtime:
            return f"NOT RUN (no available iPhone simulator for iOS {runtime})"
        if code == TIMED_OUT and limit:
            return f"FAIL (stopped after {limit} s; running: {last_started(output) or 'unknown'})"
        return f"FAIL (exit {code}; first failing: {first_failing(output) or 'unknown'})"
    return "PASS"


def missing_stills(settings: Settings, root: Path) -> list[str]:
    """The runtime stills folders (`<stills>/<folder>`, in `runtimes` order) that are not directories under root."""
    missing: list[str] = []
    for _destination, folder in settings.runtimes.values():
        if not (root / settings.stills / folder).is_dir():
            missing.append(f"{settings.stills}/{folder}")
    return missing


def main(settings: Settings, argv: list[str] | None = None, root: Path = ROOT, run=tee_run) -> int:
    """Parses argv, runs (or with `--dry-run` prints) the selected parts and prints the summary; returns the exit
    code. `run(cmd, cwd, max_seconds)` returns (exit code, output) and is injected by the tests."""
    simulator = settings.simulator_parts
    ap = argparse.ArgumentParser(description=settings.description,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--dry-run", action="store_true", help="print the planned commands in order and run nothing")
    ap.add_argument("--skip-simulator", action="store_true",
                    help="skip the " + ", ".join(simulator[:-1]) + " and " + simulator[-1] + " parts"
                    if len(simulator) > 1 else "skip the simulator parts")
    ap.add_argument("--only", nargs="+", choices=settings.parts, metavar="PART",
                    help="run only these parts: " + ", ".join(settings.parts))
    a = ap.parse_args(argv)
    parts = [p for p in commands(settings, root)
             if (not a.only or p[0] in a.only) and not (a.skip_simulator and p[0] in simulator)]
    if not parts:
        ap.error("no part left to run")
    if a.dry_run:
        for part, cmds in parts:
            print(f"# {part}")
            for cmd in cmds:
                print("$ " + " ".join(cmd))
        return 0
    ok = True
    lines: list[str] = []
    for part, cmds in parts:
        missing = missing_stills(settings, root) if part == "stills" else []
        if missing:
            status = "NOT RUN (missing " + ", ".join(missing) + ")"
        else:
            status = run_part(settings, part, cmds, root, run)
        ok = ok and status == "PASS"
        lines.append(summary(settings, part, status))
    for line in lines:
        print(line)
    print(f"{settings.name}-regression: " + ("PASS" if ok else "FAIL"))
    return 0 if ok else 1
