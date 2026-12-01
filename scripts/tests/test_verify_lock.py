"""The lock mode of the verification driver (feature UA-F12, T-U12-004 and T-U12-008; FR-U12-001 to FR-U12-008,
FR-U12-020; specs/198-ua-f12-implementation-lock/contracts/lock-cli.md).

Every external command goes through an injected runner: git runs for real in a temporary repository, everything
else (swift, xcodebuild wrappers, xcresulttool, simctl) is answered by the stand-in, so no simulator or build is
touched."""

from __future__ import annotations

import datetime
import hashlib
import importlib.util
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

REPO = Path(__file__).resolve().parents[2]
SCRIPTS = REPO / "scripts"
if str(SCRIPTS) not in sys.path:
    sys.path.insert(0, str(SCRIPTS))


def _load(name: str, alias: str):
    spec = importlib.util.spec_from_file_location(alias, SCRIPTS / f"{name}.py")
    module = importlib.util.module_from_spec(spec)
    sys.modules[alias] = module
    spec.loader.exec_module(module)
    return module


verify = _load("verify_experiences", "verify_experiences_for_lock_tests")
import lock_manifest  # noqa: E402  (the driver loads the same module from scripts/)
import release_check  # noqa: E402

DERIVED = "Build/DerivedData/lock-free"
IDS = [f"f{i:02d}.exp-{i:02d}" for i in range(1, 51)]
RUNTIMES = {"runtimes": [
    {"identifier": "com.apple.CoreSimulator.SimRuntime.iOS-27-2", "version": "27.2", "buildversion": "24B8117",
     "isAvailable": True, "platform": "iOS"},
    {"identifier": "com.apple.CoreSimulator.SimRuntime.iOS-26-5", "version": "26.5", "buildversion": "23F77",
     "isAvailable": True, "platform": "iOS"}]}
SWIFT_PASS = "Test Suite 'All tests' passed.\n\t Executed 4 tests, with 0 failures (0 unexpected) in 0.1 seconds\n"


class Runner:
    """The injected runner: real git in the fixture root, canned answers for everything else."""

    def __init__(self, root: Path):
        self.root = root
        self.calls: list[tuple[list[str], dict]] = []
        self.runtimes = RUNTIMES
        self.submodules = None            # None: real `git submodule status`
        self.swift_out = SWIFT_PASS
        self.summary = {"result": "Passed", "totalTestCount": 3, "passedTests": 3, "failedTests": 0,
                        "skippedTests": 0}
        self.skipped: list[tuple[str, str]] = []
        self.make_bundle = True

    def __call__(self, argv, timeout, cwd=None, env=None, **kw):
        argv = [str(a) for a in argv]
        self.calls.append((argv, env))
        if argv[0] == "git":
            if argv[1:3] == ["submodule", "status"] and self.submodules is not None:
                return 0, self.submodules, ""
            r = subprocess.run(argv, cwd=cwd or self.root, capture_output=True, text=True)
            return r.returncode, r.stdout, r.stderr
        if argv[:5] == ["xcrun", "simctl", "list", "-j", "runtimes"]:
            return 0, json.dumps(self.runtimes), ""
        if argv[:2] == ["swift", "test"]:
            return 0, self.swift_out, ""
        if len(argv) > 1 and argv[1] == "scripts/xcodebuild_package.py":
            if self.make_bundle:
                name = argv[argv.index("--result-name") + 1]
                (self.root / ".autonomy" / "xcresults" / f"{name}.xcresult").mkdir(parents=True, exist_ok=True)
            return 0, "** TEST SUCCEEDED **\n", ""
        if argv[:5] == ["xcrun", "xcresulttool", "get", "test-results", "summary"]:
            return 0, json.dumps(self.summary), ""
        if argv[:5] == ["xcrun", "xcresulttool", "get", "test-results", "tests"]:
            cases = [{"nodeType": "Test Suite", "name": cls, "children": [
                {"nodeType": "Test Case", "name": name, "result": "Skipped"}]} for cls, name in self.skipped]
            return 0, json.dumps({"testNodes": [{"nodeType": "Test Plan", "name": "P", "children": cases}]}), ""
        if len(argv) > 1 and (argv[1] == "scripts/release_check.py" or argv[1].startswith("scripts/check_")):
            return 0, "PASS\n", ""
        if argv[:2] == ["xcodebuild", "build"]:
            return 0, "** BUILD SUCCEEDED **\n", ""
        canned = {("xcodebuild", "-version"): "Xcode 27.2\nBuild version 27C100\n",
                  ("swift", "--version"): "Apple Swift version 6.3\n",
                  ("xcrun", "--sdk", "iphonesimulator", "--show-sdk-build-version"): "24C5057\n",
                  ("sw_vers", "-productVersion"): "27.2.1\n"}
        if tuple(argv) in canned:
            return 0, canned[tuple(argv)], ""
        raise AssertionError(f"unexpected command: {argv}")

    def non_git(self) -> list[tuple[list[str], dict]]:
        return [(a, e) for a, e in self.calls if a[0] != "git"]

    def builds(self) -> list[list[str]]:
        tools = (["scripts/xcodebuild_package.py"], ["scripts/release_check.py"])
        return [a for a, _ in self.calls if a[0] in ("swift", "xcodebuild") or a[1:2] in tools]


class LockTestCase(unittest.TestCase):
    NOW = datetime.datetime(2026, 11, 30, 9, 0, 0)

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name).resolve()
        experiences = [{"id": i, "code": i.split(".")[0].upper(), "tier": "free"} for i in IDS]
        experiences += [{"id": "r05-g01.backlog", "code": "R05-G01", "tier": "premium-backlog"}]
        self.write("docs/catalog/experience-catalog.json", json.dumps({"schema": 1, "experiences": experiences}))
        regs = {i: {"manifest": f"Packages/Fixture/Exp{i[1:3]}/scenario-manifest.json"} for i in IDS}
        self.write("Catalog/registrations.json", json.dumps({"schema": 1, "registrations": regs}))
        self.write("Catalog/experiences.json", '{"schema": 1}\n')
        self.write("Apps/VisualCore/README", "app\n")
        self.write(".gitignore", "Build/\n")
        for args in (["init", "-q"], ["config", "user.email", "t@t"], ["config", "user.name", "t"],
                     ["add", "-A"], ["commit", "-q", "-m", "fixture"]):
            subprocess.run(["git", *args], cwd=self.root, check=True, capture_output=True)
        self.runner = Runner(self.root)
        self.lines: list[str] = []

    def tearDown(self):
        self.tmp.cleanup()

    def write(self, rel: str, text: str) -> Path:
        path = self.root / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)
        return path

    def main(self, *argv, alive=lambda pid: False):
        self.lines = []
        return verify.main(list(argv), root=self.root, run=self.runner, clock=lambda: 0.0, sleep=lambda s: None,
                           now=lambda: self.NOW, out=self.lines.append, pid_alive=alive, pid=4000)

    def text(self) -> str:
        return "\n".join(self.lines)

    def pieces(self) -> list[dict]:
        return lock_manifest.plan("free", {i: {"code": i[:3].upper(), "tier": "free"} for i in IDS},
                                  list(release_check.UI_CHUNKS))

    def state_path(self) -> Path:
        return self.root / ".autonomy" / "verify" / "lock-free" / "state.json"

    def state(self) -> dict:
        return json.loads(self.state_path().read_text())

    def prepare(self):
        self.assertEqual(self.main("--lock", "free", "--piece", "prepare"), 0, self.text())
        self.runner.calls.clear()

    def head(self) -> tuple[str, str]:
        def git(*a):
            return subprocess.run(["git", *a], cwd=self.root, capture_output=True, text=True).stdout.strip()
        return git("rev-parse", "HEAD"), git("rev-parse", "HEAD^{tree}")


class PlanTests(LockTestCase):
    def test_plan_prints_every_piece_in_order_and_runs_nothing(self):
        self.assertEqual(self.main("--lock", "free", "--plan"), 0)
        expected = self.pieces()
        self.assertEqual(len(self.lines), 5 + 7 * 50 + 1 + len(release_check.UI_CHUNKS) + 2)
        self.assertEqual([line.split(" ")[1] for line in self.lines], [p["name"] for p in expected])
        self.assertEqual([line.split(" ")[0] for line in self.lines], [str(n) for n in range(1, len(expected) + 1)])
        package = next(line for line in self.lines if " f01.exp-01/package-27 " in line)
        self.assertIn(f"env VISUALCORE_DERIVED_ROOT={DERIVED} python3 scripts/xcodebuild_package.py --package "
                      "Packages/Fixture --scheme Fixture-Package --destination sim-27.x --action test", package)
        self.assertIn("--only-testing Exp01CoreTests Exp01ExperienceTests", package)
        self.assertIn("--fresh", next(line for line in self.lines if " f50.exp-50/scenarios-26b " in line))
        self.assertIn("app-ui-ios27-a", next(line for line in self.lines if " ui-a " in line))
        self.assertNotIn("r05-g01", self.text())
        self.assertEqual(self.runner.calls, [])

    def test_scenario_halves_split_the_set_without_endurance(self):
        """Each runtime's scenarios run in two halves (a: the first ceil(n/2) in manifest order, b: the rest), disjoint
        and together the whole set without endurance; the app is built once by the `app-build` piece."""
        self.assertEqual(self.main("--lock", "free", "--plan"), 0)

        def listed(name):
            line = next(line for line in self.lines if f" {name} " in line)
            return line.split("--scenario ", 1)[1].split(" (state ")[0].split()
        for rt in ("27", "26"):
            a, b = listed(f"f01.exp-01/scenarios-{rt}a"), listed(f"f01.exp-01/scenarios-{rt}b")
            self.assertTrue(a and b)
            self.assertFalse(set(a) & set(b))
            self.assertNotIn("endurance", a + b)
            self.assertEqual(len(a), (len(a) + len(b) + 1) // 2)
        self.assertIn("-derivedDataPath " + DERIVED + "/verify", next(line for line in self.lines if " app-build " in line))

    def test_dry_run_states_reads_and_writes_and_runs_nothing(self):
        self.assertEqual(self.main("--lock", "free", "--dry-run"), 0)
        self.assertIn("dry run, nothing is executed", self.lines[0])
        self.assertIn("reads:", self.text())
        self.assertIn("docs/verification/lock-free-50.json", self.lines[-1])
        self.assertEqual(self.runner.calls, [])
        self.assertFalse((self.root / ".autonomy").exists())

    def test_lock_needs_exactly_one_mode_and_modes_need_lock(self):
        self.assertEqual(self.main("--lock", "free"), 2)
        self.assertEqual(self.main("--lock", "free", "--plan", "--next"), 2)
        self.assertEqual(self.main("--plan"), 2)
        self.assertEqual(self.main("--lock", "free", "--piece", "nope/host"), 2)
        self.assertIn("FAIL: lock: unknown piece nope/host", self.text())


class PrepareTests(LockTestCase):
    def setUp(self):
        super().setUp()
        self.marker = self.write(f"{DERIVED}/old/marker", "old build\n")
        self.old_state = self.write(".autonomy/verify/lock-free/old.json", "{}\n")

    def assert_refused(self, reason: str):
        self.assertEqual(self.main("--lock", "free", "--piece", "prepare"), 2, self.text())
        self.assertTrue(any(line.startswith("FAIL: lock: ") and reason in line for line in self.lines), self.text())
        self.assertEqual(self.runner.builds(), [])
        self.assertTrue(self.marker.is_file())
        self.assertTrue(self.old_state.is_file())
        self.assertFalse(self.state_path().exists())

    def test_a_dirty_tree_is_refused_naming_the_files(self):
        self.write("Apps/VisualCore/New.swift", "let x = 1\n")
        self.write("Catalog/experiences.json", '{"schema": 2}\n')
        self.assert_refused("the working tree is not clean")
        self.assertIn("Apps/VisualCore/New.swift", self.text())
        self.assertIn("Catalog/experiences.json", self.text())

    def test_a_submodule_off_its_pin_is_refused(self):
        self.runner.submodules = "+" + "c" * 40 + " External/projectm-ios (heads/main)\n"
        self.assert_refused("submodule External/projectm-ios is off its pin")

    def test_a_missing_runtime_is_refused(self):
        self.runner.runtimes = {"runtimes": RUNTIMES["runtimes"][:1]}
        self.assert_refused("no installed iOS simulator runtime for 26")

    def test_prepare_deletes_lock_products_and_state_and_records_commit_and_tree(self):
        self.write(".autonomy/migration/checks/LOCK-FREE-50.lock-x.json", "{}\n")   # ledger output is not source
        self.write(".autonomy/xcresults/lock-free-f01-exp-01-package-27.xcresult/Info.plist", "x")
        self.write(".autonomy/xcresults/verify-other.xcresult/Info.plist", "x")
        self.assertEqual(self.main("--lock", "free", "--piece", "prepare"), 0, self.text())
        self.assertFalse((self.root / ".autonomy/xcresults/lock-free-f01-exp-01-package-27.xcresult").exists())
        self.assertTrue((self.root / ".autonomy/xcresults/verify-other.xcresult").exists(), "other bundles stay")
        self.assertFalse((self.root / DERIVED).exists())
        self.assertFalse(self.old_state.exists())
        state = self.state()
        self.assertEqual((state["commit"], state["tree"]), self.head())
        self.assertEqual(state["set"], "free")
        self.assertEqual(state["runtimes"], [{"version": "27.2", "build": "24B8117"},
                                             {"version": "26.5", "build": "23F77"}])
        self.assertEqual(state["pieces"]["prepare"]["result"], "pass")
        self.assertEqual(self.runner.builds(), [])
        self.assertTrue(self.text().startswith("PASS: lock free: prepared at"))


class PieceTests(LockTestCase):
    def test_a_piece_before_prepare_is_refused(self):
        self.assertEqual(self.main("--lock", "free", "--piece", "f01.exp-01/host"), 2)
        self.assertEqual(self.lines, ["FAIL: lock: run prepare first"])
        self.assertEqual(self.runner.builds(), [])

    def test_a_piece_after_the_commit_changed_is_refused(self):
        self.prepare()
        old = self.head()
        self.write("Apps/VisualCore/README", "changed\n")
        subprocess.run(["git", "commit", "-qam", "change"], cwd=self.root, check=True, capture_output=True)
        new = self.head()
        self.assertEqual(self.main("--lock", "free", "--piece", "f01.exp-01/host"), 2)
        self.assertEqual(self.lines, ["FAIL: lock: app source changed since prepare (Apps); run prepare again"])
        self.assertEqual(self.runner.builds(), [])
        self.assertNotEqual(old, new)

    def test_a_commit_of_documents_only_keeps_the_run(self):
        """LOCK-FREE-50 (2026-12-01): only app source invalidates a run; documents, ledgers and evidence may be
        committed while it runs."""
        self.prepare()
        self.write("docs/notes.md", "a note\n")
        subprocess.run(["git", "add", "-A"], cwd=self.root, check=True, capture_output=True)
        subprocess.run(["git", "commit", "-qm", "docs"], cwd=self.root, check=True, capture_output=True)
        self.assertEqual(self.main("--lock", "free", "--piece", "f01.exp-01/host"), 0, self.text())

    def test_host_piece_runs_the_experience_tests_and_records_the_result(self):
        self.prepare()
        self.assertEqual(self.main("--lock", "free", "--piece", "f01.exp-01/host"), 0, self.text())
        self.assertEqual(self.runner.builds(), [["swift", "test", "--package-path", "Packages/Fixture", "--filter",
                                                 "^(Exp01CoreTests|Exp01ExperienceTests)\\."]])
        entry = self.state()["pieces"]["f01.exp-01/host"]
        self.assertEqual((entry["result"], entry["exit_code"]), ("pass", 0))
        self.assertIn("seconds", entry)
        self.assertTrue((self.root / ".autonomy/logs/lock-free/f01.exp-01--host.log").is_file())

    def test_host_piece_of_an_ios_only_package_runs_nothing_and_states_the_limit(self):
        """An iOS-only package (no macOS platform) cannot build on the Mac: its Core and Experience tests run in the
        package pieces on both simulators, so the host piece passes with a stated limit and runs no command."""
        self.write("Packages/Fixture/Package.swift", 'let package = Package(name: "Fixture", platforms: [.iOS("26.0")])\n')
        subprocess.run(["git", "add", "-A"], cwd=self.root, check=True, capture_output=True)
        subprocess.run(["git", "commit", "-qm", "ios only"], cwd=self.root, check=True, capture_output=True)
        self.prepare()
        self.assertEqual(self.main("--lock", "free", "--piece", "f01.exp-01/host"), 0, self.text())
        self.assertEqual(self.runner.builds(), [])
        entry = self.state()["pieces"]["f01.exp-01/host"]
        self.assertEqual((entry["result"], entry["exit_code"]), ("pass", 0))
        self.assertIn("iOS only", entry["limits"][0])

    def test_zero_tests_or_a_skipped_mandatory_test_fails_a_host_piece(self):
        self.prepare()
        self.runner.swift_out = "Executed 0 tests, with 0 failures (0 unexpected)\n"
        self.assertEqual(self.main("--lock", "free", "--piece", "f01.exp-01/host"), 1)
        self.assertIn("zero tests executed", self.text())
        self.runner.swift_out = SWIFT_PASS + "Test Case '-[Exp01CoreTests.RulesTests testRule]' skipped (0.0 s).\n"
        self.assertEqual(self.main("--lock", "free", "--piece", "f01.exp-01/host"), 1)
        self.assertIn("skipped mandatory tests: RulesTests/testRule", self.text())
        self.assertEqual(self.state()["pieces"]["f01.exp-01/host"]["result"], "fail")

    def test_package_piece_checks_its_bundle(self):
        self.prepare()
        self.assertEqual(self.main("--lock", "free", "--piece", "f02.exp-02/package-26"), 0, self.text())
        argv = self.runner.builds()[0]
        self.assertEqual(argv[argv.index("--destination") + 1], "sim-26.5")
        self.assertEqual(argv[argv.index("--only-testing") + 1:], ["Exp02CoreTests", "Exp02ExperienceTests"])
        self.runner.summary = dict(self.runner.summary, skippedTests=1)
        self.runner.skipped = [("Exp02ExperienceTests", "testSave()")]
        self.assertEqual(self.main("--lock", "free", "--piece", "f02.exp-02/package-26"), 1)
        self.assertIn("skipped mandatory tests: Exp02ExperienceTests/testSave()", self.text())
        self.runner.summary = {"result": "Passed", "totalTestCount": 0, "failedTests": 0, "skippedTests": 0}
        self.runner.skipped = []
        self.assertEqual(self.main("--lock", "free", "--piece", "f02.exp-02/package-26"), 1)
        self.assertIn("zero tests executed", self.text())

    def test_a_platform_skip_is_a_stated_limit_not_a_failure(self):
        self.prepare()
        self.runner.summary = dict(self.runner.summary, skippedTests=1)
        self.runner.skipped = [("GPUFrameTimerTests", "testTimer()")]
        self.assertEqual(self.main("--lock", "free", "--piece", "rendering-27"), 0, self.text())
        limits = self.state()["pieces"]["rendering-27"]["limits"]
        self.assertEqual(len(limits), 1)
        self.assertIn("GPUFrameTimerTests/testTimer(): skipped on the iOS 27.2 simulator", limits[0])

    def test_every_piece_command_carries_the_lock_derived_root(self):
        self.prepare()
        for piece in ("host-visualcore", "rendering-26", "f03.exp-03/host", "f03.exp-03/package-27", "app-unit",
                      "ui-a", "release", "audits"):
            self.main("--lock", "free", "--piece", piece)
        commands = self.runner.non_git()
        self.assertGreater(len(commands), 8)
        for argv, env in commands:
            self.assertEqual((env or {}).get("VISUALCORE_DERIVED_ROOT"), DERIVED, argv)
        release = [a for a, _ in commands if a[:2] == ["xcodebuild", "build"]][0]
        self.assertEqual(release[release.index("-derivedDataPath") + 1], f"{DERIVED}/release-VisualCore-Release-sim")
        symbols = [a for a, _ in commands if a[1:2] == ["scripts/check_release_symbols.py"]][0]
        self.assertTrue(symbols[symbols.index("--app") + 1].startswith(f"{DERIVED}/release-VisualCore-Release-sim/"))
        self.assertIn(["scripts/release_check.py", "--only", "app-build-for-testing-ios27", "app-ui-ios27-a"],
                      [a[1:] for a, _ in commands])
        self.assertIn(["scripts/check_app_isolation.py", "--app", "Apps/VisualCore", "--require-sources"],
                      [a[1:] for a, _ in commands])

    def test_driver_commands_and_app_path_follow_the_lock_root(self):
        driver = verify.Driver(root=self.root, run=self.runner, derived=DERIVED)
        driver.cmd(["xcodebuild", "-version"])
        self.assertEqual(self.runner.calls[-1][1]["VISUALCORE_DERIVED_ROOT"], DERIVED)
        self.assertEqual(driver.app_derived, f"{DERIVED}/verify")
        self.assertTrue(driver.app_path.startswith(f"{DERIVED}/verify/Build/Products/"))
        plain = verify.Driver(root=self.root, run=self.runner)
        self.assertEqual(plain.state_file, self.root / ".autonomy" / "verify" / "state.json")
        with mock.patch.dict(os.environ, {"VISUALCORE_DERIVED_ROOT": "Build/DerivedData/lock-premium"}):
            self.assertEqual(verify.derived_root(), "Build/DerivedData/lock-premium")
        self.assertEqual(verify.derived_root({}), "Build/DerivedData")

    def test_scenario_piece_is_fresh_and_never_touches_the_x_gate_state(self):
        self.prepare()
        x_state = self.write(".autonomy/verify/state.json", json.dumps({"runs": {
            "f04.exp-04|reset|27.2": {"result": "pass", "commit": self.head()[0], "binary_sha256": "a" * 64}}}))
        before = x_state.read_bytes()
        seen = {}

        def fake_verify(driver, items, runtimes):
            seen.update(fresh=driver.fresh, state=driver.state_file, derived=driver.derived, runtimes=runtimes,
                        ids=[i["id"] for i in items], scenarios=items[0]["scenarios"])
            state = driver.load_state()
            seen["loaded"] = state
            path = driver.root / "docs" / "verification" / "f04.exp-04" / "summary-27.2.json"
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text('{"schema": 1}\n')
            driver.summaries.append(path)
            return 0

        with mock.patch.object(verify.Driver, "verify_locked", fake_verify):
            self.assertEqual(self.main("--lock", "free", "--piece", "f04.exp-04/scenarios-27a"), 0, self.text())
        self.assertTrue(seen["fresh"])
        self.assertEqual(seen["state"], self.root / ".autonomy/verify/lock-free/scenario-state.json")
        self.assertEqual(seen["loaded"], {"runs": {}})
        self.assertEqual((seen["derived"], seen["runtimes"], seen["ids"]), (DERIVED, ["27.2"], ["f04.exp-04"]))
        self.assertNotIn("endurance", seen["scenarios"])
        self.assertEqual(x_state.read_bytes(), before)
        entry = self.state()["pieces"]["f04.exp-04/scenarios-27a"]
        self.assertEqual(entry["evidence"], [{"path": "docs/verification/f04.exp-04/summary-27.2.json",
                                              "sha256": hashlib.sha256(b'{"schema": 1}\n').hexdigest()}])

    def test_a_held_run_lock_refuses_a_second_run(self):
        self.prepare()
        self.write(".autonomy/verify/lock", "999\n")
        self.assertEqual(self.main("--lock", "free", "--piece", "host-visualcore", alive=lambda pid: pid == 999), 1)
        self.assertIn("pid 999", self.text())
        self.assertEqual(self.runner.builds(), [])
        self.assertNotIn("host-visualcore", self.state()["pieces"])


class NextAndManifestTests(LockTestCase):
    def passed_state(self, skip: str | None = None, fail: str | None = None) -> dict:
        commit, tree = self.head()
        pieces = {}
        for piece in self.pieces():
            if piece["name"] == skip:
                continue
            evidence = []
            if piece["kind"] == "scenarios":
                version = "27.2" if piece["runtime"] == "27" else "26.5"
                rel = f"docs/verification/{piece['experience']}/summary-{version}.json"
                path = self.write(rel, json.dumps({"experience": piece["experience"], "runtime": version}))
                evidence = [{"path": rel, "sha256": hashlib.sha256(path.read_bytes()).hexdigest()}]
            failed = piece["name"] == fail
            pieces[piece["name"]] = {"result": "fail" if failed else "pass", "at": "2026-11-30T09:00:00",
                                     "command": "python3 scripts/verify_experiences.py --lock free --piece "
                                                + piece["name"],
                                     "exit_code": 1 if piece["name"] == fail else 0, "seconds": 1.5,
                                     "evidence": evidence, "limits": []}
        source = lock_manifest.source_state(self.root)
        state = {"commit": commit, "tree": tree, "set": "free", "started": "2026-11-30T09:00:00",
                 "source_trees": source["source_trees"], "submodules": source["submodules"],
                 "runtimes": [{"version": "27.2", "build": "24B8117"}, {"version": "26.5", "build": "23F77"}],
                 "pieces": pieces}
        self.write(".autonomy/verify/lock-free/state.json", json.dumps(state))
        return state

    def test_next_runs_the_first_piece_not_passed_then_reports_all_passed(self):
        self.passed_state(skip="f07.exp-07/host")
        self.assertEqual(self.main("--lock", "free", "--next"), 0, self.text())
        self.assertEqual(self.lines[0], "lock free: next piece f07.exp-07/host")
        self.assertEqual(self.runner.builds()[0][3], "Packages/Fixture")
        self.assertEqual(self.main("--lock", "free", "--next"), 0)
        self.assertEqual(self.lines, [f"lock free: all {len(self.pieces())} pieces passed"])

    def test_next_without_a_run_starts_with_prepare(self):
        self.assertEqual(self.main("--lock", "free", "--next"), 0, self.text())
        self.assertEqual(self.lines[0], "lock free: next piece prepare")
        self.assertTrue(self.state_path().is_file())

    def test_manifest_is_written_when_every_piece_passed_and_it_validates(self):
        self.passed_state()
        self.write(".autonomy/migration/checks/LOCK-FREE-50.lock-audits.json", json.dumps({
            "argv": ["python3", "scripts/verify_experiences.py", "--lock", "free", "--piece", "audits"],
            "exit_code": 0, "finished": "2026-11-30T09:10:00"}))
        self.assertEqual(self.main("--lock", "free", "--manifest"), 0, self.text())
        path = self.root / "docs/verification/lock-free-50.json"
        manifest = lock_manifest.read(path)
        self.assertEqual(lock_manifest.validate(manifest, self.root, gate="LOCK-FREE-50"), [])
        self.assertEqual(len(manifest["experiences"]), 50)
        self.assertEqual(manifest["experiences"][0]["results"], {"27.2": "pass", "26.5": "pass"})
        self.assertEqual(manifest["tools"]["xcode"], "27.2 (27C100)")
        audits = next(p for p in manifest["pieces"] if p["name"] == "audits")
        self.assertEqual(audits["attestation"], ".autonomy/migration/checks/LOCK-FREE-50.lock-audits.json")
        self.assertEqual(len(audits["attestation_sha256"]), 64)
        report = (self.root / ".autonomy/logs/lock-free-report.md").read_text()
        self.assertIn("| 1 | prepare | `python3 scripts/verify_experiences.py --lock free --piece prepare` | 0 | 1.5 "
                      "| pass |", report)
        self.assertIn(f"- Commit: {self.head()[0]}", report)
        self.assertIn("- xcode: 27.2 (27C100)", report)

    def test_a_failed_or_missing_piece_writes_no_manifest_and_names_it(self):
        for kwargs, problem in (({"fail": "ui-a"}, "FAIL: lock: piece ui-a fail"),
                                ({"skip": "f09.exp-09/scenarios-26b"},
                                 "FAIL: lock: piece f09.exp-09/scenarios-26b missing")):
            self.passed_state(**kwargs)
            self.assertEqual(self.main("--lock", "free", "--manifest"), 1)
            self.assertIn(problem, self.lines)
            self.assertFalse((self.root / "docs/verification/lock-free-50.json").exists())
            report = (self.root / ".autonomy/logs/lock-free-report.md").read_text()
            self.assertIn(problem[len("FAIL: lock: "):], report)

    def test_the_last_hash_of_a_rewritten_summary_wins(self):
        """Half b of a runtime's scenarios rewrites the summary half a wrote: the manifest keeps the final hash of
        each evidence path, so a run whose half a recorded an earlier hash still writes a manifest that validates; a
        document commit after the run keeps it too (the app source is unchanged)."""
        state = self.passed_state()
        entry = state["pieces"]["f01.exp-01/scenarios-27a"]
        entry["evidence"] = [dict(entry["evidence"][0], sha256="0" * 64)]
        self.write(".autonomy/verify/lock-free/state.json", json.dumps(state))
        self.write("docs/notes.md", "after the run\n")
        subprocess.run(["git", "add", "docs/notes.md"], cwd=self.root, check=True, capture_output=True)
        subprocess.run(["git", "commit", "-qm", "docs"], cwd=self.root, check=True, capture_output=True)
        self.assertEqual(self.main("--lock", "free", "--manifest"), 0, self.text())
        manifest = lock_manifest.read(self.root / "docs/verification/lock-free-50.json")
        self.assertEqual(lock_manifest.validate(manifest, self.root, gate="LOCK-FREE-50"), [])
        paths = [x["path"] for x in manifest["experiences"][0]["evidence"]]
        self.assertEqual(len(paths), len(set(paths)), "one entry per path")

    def test_manifest_without_prepare_is_refused(self):
        self.assertEqual(self.main("--lock", "free", "--manifest"), 1)
        self.assertIn("FAIL: lock: run prepare first", self.lines)


class ParsingAndRunnerRootTests(unittest.TestCase):
    def test_test_logs_and_bundles_are_parsed(self):
        total, skipped = verify.parse_test_log(SWIFT_PASS + "Executed 2 tests, with 0 failures\n"
                                               "Test Case '-[A.B testC]' skipped (0.001 seconds).\n")
        self.assertEqual((total, skipped), (4, [("B", "testC")]))
        self.assertEqual(verify.parse_test_log("no counts here"), (None, []))
        self.assertEqual(verify.parse_test_log("✔ Test run with 7 tests in 2 suites passed")[0], 7)
        text = json.dumps({"testNodes": [{"nodeType": "Test Suite", "name": "S", "children": [
            {"nodeType": "Test Case", "name": "t1()", "result": "Skipped"},
            {"nodeType": "Test Case", "name": "t2()", "result": "Passed"}]}]})
        self.assertEqual(verify.parse_test_cases(text, "Skipped"), [("S", "t1()")])

    def test_package_and_app_runners_take_the_derived_root_from_the_environment(self):
        package = _load("xcodebuild_package", "xcodebuild_package_for_lock_tests")
        app = _load("xcodebuild_app", "xcodebuild_app_for_lock_tests")
        self.assertEqual(package.derived_data("P-sim-27.2", {}), package.ROOT / "Build/DerivedData/P-sim-27.2")
        self.assertEqual(package.derived_data("P-sim-27.2", {"VISUALCORE_DERIVED_ROOT": DERIVED}),
                         package.ROOT / DERIVED / "P-sim-27.2")
        self.assertEqual(app.default_derived("VisualCore-27.2-phone", {}),
                         "Build/DerivedData/app-VisualCore-27.2-phone")
        self.assertEqual(app.default_derived("VisualCore-27.2-phone", {"VISUALCORE_DERIVED_ROOT": DERIVED}),
                         f"{DERIVED}/app-VisualCore-27.2-phone")


if __name__ == "__main__":
    unittest.main()
