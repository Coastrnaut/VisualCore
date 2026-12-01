"""Tests for scripts/lock_manifest.py (UA-F12 T-U12-002): lock plan, manifest validation, staleness, atomic writes.

Fixtures live in temporary folders: a catalog with 50 free, 50 premium and a few premium-backlog experiences,
evidence files, and a small git repository for source_state and stale. Nothing starts a simulator or a device.
"""
import contextlib
import copy
import hashlib
import importlib.util
import io
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

REPO = Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location("lock_manifest", REPO / "scripts" / "lock_manifest.py")
# One module object for every test file and tool in the process (a second copy would defeat the other files' patches).
_loaded = sys.modules.get(SPEC.name)
if _loaded is not None and Path(getattr(_loaded, "__file__", "")).resolve() == Path(SPEC.origin).resolve():
    lm = _loaded
else:
    lm = importlib.util.module_from_spec(SPEC)
    sys.modules[SPEC.name] = lm
    SPEC.loader.exec_module(lm)

RUNTIMES = [{"version": "27.2", "build": "25A100"}, {"version": "26.5", "build": "24F100"}]
SYNTHETIC_UUID = "00000000-0000-4000-8000-000000000001"


def fixture_catalog() -> dict:
    """50 free, 50 premium and 3 premium-backlog experiences, shaped like docs/catalog/experience-catalog.json."""
    experiences = []
    for n in range(1, 51):
        experiences.append({"id": f"f{n:02d}.free-{n}", "code": f"F{n:02d}", "tier": "free"})
        experiences.append({"id": f"p{n:02d}.premium-{n}", "code": f"P{n:02d}", "tier": "premium"})
    for n in range(1, 4):
        experiences.append({"id": f"b{n:02d}.backlog-{n}", "code": f"B{n:02d}", "tier": "premium-backlog"})
    return {"schema": 1, "experiences": experiences}


def make_root(tmp: str) -> Path:
    """A repository-shaped folder with the fixture catalog."""
    root = Path(tmp)
    catalog = root / "docs" / "catalog" / "experience-catalog.json"
    catalog.parent.mkdir(parents=True)
    catalog.write_text(json.dumps(fixture_catalog()), encoding="utf-8")
    return root


def make_entry(root: Path, ident: str, code: str, tier: str) -> dict:
    """A passing experience entry whose evidence file exists under root."""
    rel = f"evidence/{code}.json"
    path = root / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    data = f'{{"experience": "{ident}"}}\n'.encode()
    path.write_bytes(data)
    entry = {"id": ident, "code": code, "tier": tier,
             "results": {r["version"]: "pass" for r in RUNTIMES},
             "evidence": [{"path": rel, "sha256": hashlib.sha256(data).hexdigest()}],
             "pending_hardware": []}
    if tier == "premium":
        entry["purchase"] = {r["version"]: {s: "pass" for s in lm.PURCHASE_SCENARIOS} for r in RUNTIMES}
    return entry


def make_manifest(root: Path, set_name: str, scope: dict | None = None) -> dict:
    """A valid manifest of set_name built with lock_manifest.build over the fixture (or a given) scope."""
    scope = scope if scope is not None else lm.launch_scope(fixture_catalog())
    tiers = {"free": {"free"}, "premium": {"premium"}, "all": {"free", "premium"}}[set_name]
    entries = [make_entry(root, i, v["code"], v["tier"]) for i, v in sorted(scope.items()) if v["tier"] in tiers]
    pieces = [{"name": p["name"], "command": f"python3 scripts/verify_experiences.py --lock {set_name} --piece "
               f"{p['name']}", "exit_code": 0, "seconds": 1.5, "attestation": f".autonomy/verify/{p['name']}.json",
               "attestation_sha256": "0" * 64} for p in lm.plan(set_name, scope, ["one"])]
    state = {"commit": "a" * 40, "tree": "b" * 40, "source_trees": {p: "c" * 40 for p in lm.SOURCE_PATHS},
             "submodules": {p: "d" * 40 for p in lm.SUBMODULES}}
    tools = {"xcode": "27.2 (27C100)", "swift": "6.3", "sdk": "iphonesimulator27.2", "host_os": "macOS 27.2"}
    return lm.build(set_name, state, scope, entries, pieces, tools, copy.deepcopy(RUNTIMES), "e" * 64,
                    "pass", "pass", ["haptics cannot be observed on a simulator"])


def git(root: Path, *args: str) -> str:
    out = subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, check=True)
    return out.stdout.strip()


class PlanTests(unittest.TestCase):
    SCOPE = {"x02.two": {"code": "X02", "tier": "free"}, "x01.one": {"code": "X01", "tier": "free"},
             "y01.three": {"code": "Y01", "tier": "premium"}}

    def test_free_plan_order(self):
        names = [p["name"] for p in lm.plan("free", self.SCOPE, ["chunk-b", "chunk-a"])]
        per = ["host", "package-27", "package-26", "scenarios-27a", "scenarios-27b", "scenarios-26a", "scenarios-26b"]
        expected = (["prepare", "host-visualcore", "rendering-27", "rendering-26", "app-build"]
                    + [f"x01.one/{s}" for s in per] + [f"x02.two/{s}" for s in per]
                    + ["app-unit", "ui-chunk-b", "ui-chunk-a", "audits", "release"])
        self.assertEqual(names, expected)

    def test_piece_fields(self):
        pieces = {p["name"]: p for p in lm.plan("free", self.SCOPE, ["c"])}
        self.assertEqual(pieces["prepare"], {"name": "prepare", "kind": "prepare", "experience": None, "runtime": None})
        self.assertEqual(pieces["rendering-26"]["kind"], "rendering")
        self.assertEqual(pieces["rendering-26"]["runtime"], "26")
        self.assertEqual(pieces["host-visualcore"]["kind"], "host")
        self.assertEqual(pieces["x01.one/host"], {"name": "x01.one/host", "kind": "host", "experience": "x01.one",
                                                  "runtime": None})
        self.assertEqual(pieces["x01.one/package-27"]["kind"], "package")
        self.assertEqual(pieces["x01.one/package-27"]["runtime"], "27")
        self.assertEqual(pieces["x01.one/scenarios-26b"]["kind"], "scenarios")
        self.assertEqual(pieces["x01.one/scenarios-26b"]["runtime"], "26")
        self.assertEqual(pieces["ui-c"]["kind"], "ui")
        for name in ["app-build", "app-unit", "audits", "release"]:
            self.assertEqual(pieces[name]["kind"], name)

    def test_set_filtering(self):
        def experiences(set_name):
            return sorted({p["experience"] for p in lm.plan(set_name, self.SCOPE, []) if p["experience"]})
        self.assertEqual(experiences("free"), ["x01.one", "x02.two"])
        self.assertEqual(experiences("premium"), ["y01.three"])
        self.assertEqual(experiences("all"), ["x01.one", "x02.two", "y01.three"])

    def test_unknown_set(self):
        with self.assertRaises(ValueError):
            lm.plan("backlog", self.SCOPE, [])

    def test_launch_scope_excludes_backlog(self):
        scope = lm.launch_scope(fixture_catalog())
        self.assertEqual(len(scope), 100)
        self.assertEqual(scope["f01.free-1"], {"code": "F01", "tier": "free"})
        self.assertNotIn("b01.backlog-1", scope)

    def test_sets_and_paths(self):
        self.assertEqual(lm.SETS["all"]["counts"], {"free": 50, "premium": 50})
        self.assertEqual(lm.GATE_SETS["LOCK-PREMIUM-50"], "premium")
        self.assertEqual(lm.MANIFEST_PATHS["ImplementationLock-100"], "docs/verification/implementation-lock-100.json")


class ValidateTests(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.root = make_root(self._tmp.name)

    def tearDown(self):
        self._tmp.cleanup()

    def problems(self, manifest, gate=None):
        return lm.validate(manifest, self.root, gate)

    def assertProblem(self, problems, prefix):
        self.assertTrue(any(p.startswith(prefix) for p in problems), f"no problem starting {prefix!r} in {problems}")

    def test_valid_manifests(self):
        for set_name, n in [("free", 50), ("premium", 50), ("all", 100)]:
            with self.subTest(set=set_name):
                manifest = make_manifest(self.root, set_name)
                self.assertEqual(manifest["gate"], lm.SETS[set_name]["gate"])
                self.assertEqual(len(manifest["experiences"]), n)
                self.assertEqual(self.problems(manifest), [])
                self.assertEqual(self.problems(manifest, lm.SETS[set_name]["gate"]), [])

    def test_build_sorts_experiences(self):
        ids = [e["id"] for e in make_manifest(self.root, "all")["experiences"]]
        self.assertEqual(ids, sorted(ids))

    def test_schema_not_supported(self):
        manifest = make_manifest(self.root, "free")
        manifest["schema"] = 2
        self.assertEqual(self.problems(manifest), ["schema 2 is not supported"])

    def test_wrong_count(self):
        manifest = make_manifest(self.root, "free")
        manifest["experiences"].pop()
        self.assertProblem(self.problems(manifest), "expected 50 experiences, found 49")

    def test_wrong_tier_mix_in_free_set(self):
        manifest = make_manifest(self.root, "free")
        manifest["experiences"][-1] = make_entry(self.root, "p01.premium-1", "P01", "premium")
        self.assertProblem(self.problems(manifest), "expected 0 experiences, found 1")

    def test_duplicate(self):
        manifest = make_manifest(self.root, "free")
        manifest["experiences"][1] = copy.deepcopy(manifest["experiences"][0])
        self.assertProblem(self.problems(manifest), "duplicate experience f01.free-1")

    def test_not_in_launch_scope(self):
        manifest = make_manifest(self.root, "free")
        manifest["experiences"][0]["id"] = "b01.backlog-1"
        self.assertProblem(self.problems(manifest), "b01.backlog-1 is not in the launch scope")

    def test_wrong_tier(self):
        manifest = make_manifest(self.root, "free")
        manifest["experiences"][0]["tier"] = "premium"
        self.assertProblem(self.problems(manifest), "f01.free-1: tier premium, expected free")

    def test_runtime_fail(self):
        manifest = make_manifest(self.root, "free")
        manifest["experiences"][0]["results"]["26.5"] = "fail"
        self.assertProblem(self.problems(manifest), "f01.free-1: 26.5 fail")

    def test_runtime_missing(self):
        manifest = make_manifest(self.root, "free")
        del manifest["experiences"][0]["results"]["27.2"]
        self.assertProblem(self.problems(manifest), "f01.free-1: 27.2 missing")

    def test_evidence_missing(self):
        manifest = make_manifest(self.root, "free")
        (self.root / "evidence" / "F01.json").unlink()
        self.assertProblem(self.problems(manifest), "f01.free-1: evidence evidence/F01.json missing")

    def test_absent_local_evidence_is_skipped_only_on_a_recheck(self):
        # The raw runs under .autonomy/verify are gitignored: a checkout without them (CI) skips what is absent, but
        # `record` (the default) and any evidence that exists are still checked (UA-F08, 2026-12-01).
        manifest = make_manifest(self.root, "free")
        local = self.root / ".autonomy" / "verify" / "run" / "F01.record.json"
        local.parent.mkdir(parents=True, exist_ok=True)
        local.write_text("record\n", encoding="utf-8")
        entry = manifest["experiences"][0]
        entry["evidence"].append({"path": ".autonomy/verify/run/F01.record.json",
                                  "sha256": hashlib.sha256(b"record\n").hexdigest()})
        self.assertEqual(lm.validate(manifest, self.root, local_may_be_absent=True), [])
        local.write_text("edited\n", encoding="utf-8")
        self.assertProblem(lm.validate(manifest, self.root, local_may_be_absent=True),
                           "f01.free-1: evidence .autonomy/verify/run/F01.record.json changed")
        local.unlink()
        self.assertEqual(lm.validate(manifest, self.root, local_may_be_absent=True), [])
        self.assertProblem(self.problems(manifest), "f01.free-1: evidence .autonomy/verify/run/F01.record.json missing")
        (self.root / "evidence" / "F01.json").unlink()
        self.assertProblem(lm.validate(manifest, self.root, local_may_be_absent=True),
                           "f01.free-1: evidence evidence/F01.json missing")

    def test_evidence_changed(self):
        manifest = make_manifest(self.root, "free")
        (self.root / "evidence" / "F02.json").write_text("edited\n", encoding="utf-8")
        self.assertProblem(self.problems(manifest), "f02.free-2: evidence evidence/F02.json changed")

    def test_audits_and_release_fail(self):
        manifest = make_manifest(self.root, "free")
        manifest["audits"] = "fail"
        manifest["release"] = "fail"
        problems = self.problems(manifest)
        self.assertProblem(problems, "audits fail")
        self.assertProblem(problems, "release fail")

    def test_premium_purchase_missing(self):
        manifest = make_manifest(self.root, "premium")
        del manifest["experiences"][0]["purchase"]
        self.assertProblem(self.problems(manifest), "p01.premium-1: purchase scenarios missing")
        manifest = make_manifest(self.root, "all")
        entry = next(e for e in manifest["experiences"] if e["id"] == "p02.premium-2")
        del entry["purchase"]["26.5"]["opens-with-entitlement"]
        self.assertProblem(self.problems(manifest), "p02.premium-2: purchase scenarios missing")

    def test_premium_purchase_fail(self):
        manifest = make_manifest(self.root, "premium")
        manifest["experiences"][0]["purchase"]["27.2"]["locked-without-entitlement"] = "fail"
        self.assertProblem(self.problems(manifest), "p01.premium-1: purchase")

    def test_hardware_capability_not_allowed(self):
        manifest = make_manifest(self.root, "free")
        manifest["experiences"][0]["pending_hardware"] = [{"capability": "core-gameplay", "device_task": "D1-F01"}]
        self.assertProblem(self.problems(manifest), "f01.free-1: pending hardware core-gameplay is not allowed")

    def test_hardware_without_device_task(self):
        manifest = make_manifest(self.root, "free")
        manifest["experiences"][0]["pending_hardware"] = [{"capability": "haptics", "device_task": ""}]
        self.assertProblem(self.problems(manifest), "f01.free-1: pending hardware haptics has no device task")
        manifest["experiences"][0]["pending_hardware"] = [{"capability": "haptics"}]
        self.assertProblem(self.problems(manifest), "f01.free-1: pending hardware haptics has no device task")

    def test_allowed_hardware_with_task_passes(self):
        manifest = make_manifest(self.root, "free")
        manifest["experiences"][0]["pending_hardware"] = [
            {"capability": c, "device_task": "D1-F01"} for c in sorted(lm.HARDWARE_CAPABILITIES)]
        self.assertEqual(self.problems(manifest), [])

    def test_manifest_for_another_gate(self):
        manifest = make_manifest(self.root, "free")
        self.assertProblem(self.problems(manifest, "LOCK-PREMIUM-50"), "manifest is for LOCK-FREE-50")

    def test_missing_field(self):
        manifest = make_manifest(self.root, "free")
        del manifest["catalog_sha256"]
        self.assertEqual(self.problems(manifest), ["manifest field catalog_sha256 missing"])
        self.assertIn("manifest field schema missing", self.problems([]))

    def test_missing_entry_field(self):
        manifest = make_manifest(self.root, "free")
        del manifest["experiences"][0]["evidence"]
        self.assertProblem(self.problems(manifest), "manifest field experiences[0].evidence missing")

    def test_identifier_and_absolute_path(self):
        prefix = "manifest contains a device identifier or absolute path: "
        for field, value in [("host_os", f"simulator {SYNTHETIC_UUID}"), ("host_os", SYNTHETIC_UUID.upper()),
                             ("xcode", "/Users/Shared/Applications/Xcode.app"), ("sdk", "/home/runner/sdk"),
                             ("swift", "/private/var/folders/x")]:
            with self.subTest(value=value):
                manifest = make_manifest(self.root, "free")
                manifest["tools"][field] = value
                self.assertIn(prefix + value, self.problems(manifest))

    def test_scope_parameter_overrides_catalog(self):
        scope = {"x01.one": {"code": "X01", "tier": "free"}}
        manifest = make_manifest(self.root, "free", scope)
        problems = lm.validate(manifest, self.root, None, scope)
        self.assertEqual(problems, ["expected 50 experiences, found 1"])


class StaleTests(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        git(self.root, "init", "-q")
        git(self.root, "config", "user.name", "Fixture")
        git(self.root, "config", "user.email", "t@t")
        git(self.root, "config", "commit.gpgsign", "false")
        for rel in ["Apps/A/main.swift", "Packages/P/p.swift", "Catalog/experiences.json", "Configs/Base.xcconfig",
                    "project.yml", "docs/readme.md", "scripts/tool.py"]:
            (self.root / rel).parent.mkdir(parents=True, exist_ok=True)
            (self.root / rel).write_text(f"{rel}\n", encoding="utf-8")
        self.commit("fixture")

    def tearDown(self):
        self._tmp.cleanup()

    def commit(self, message):
        git(self.root, "add", "-A")
        git(self.root, "commit", "-q", "--no-verify", "-m", message)

    def test_source_state(self):
        state = lm.source_state(self.root)
        self.assertEqual(state["commit"], git(self.root, "rev-parse", "HEAD"))
        self.assertEqual(state["tree"], git(self.root, "rev-parse", "HEAD^{tree}"))
        self.assertEqual(sorted(state["source_trees"]), sorted(lm.SOURCE_PATHS))
        self.assertEqual(state["source_trees"]["project.yml"], git(self.root, "rev-parse", "HEAD:project.yml"))
        self.assertEqual(state["submodules"], {})

    def test_source_state_skips_absent_path(self):
        git(self.root, "rm", "-q", "-r", "Configs")
        self.commit("drop configs")
        self.assertNotIn("Configs", lm.source_state(self.root)["source_trees"])

    def test_no_change_is_not_stale(self):
        manifest = lm.source_state(self.root)
        self.assertIsNone(lm.stale(manifest, self.root))

    def test_docs_and_scripts_changes_are_not_stale(self):
        manifest = lm.source_state(self.root)
        (self.root / "docs/readme.md").write_text("changed\n", encoding="utf-8")
        (self.root / "scripts/tool.py").write_text("changed\n", encoding="utf-8")
        self.commit("docs and scripts")
        self.assertIsNone(lm.stale(manifest, self.root))

    def test_package_change_is_stale(self):
        manifest = lm.source_state(self.root)
        (self.root / "Packages/P/p.swift").write_text("changed\n", encoding="utf-8")
        self.commit("package")
        self.assertEqual(lm.stale(manifest, self.root), "Packages")

    def test_first_changed_path_in_order(self):
        manifest = lm.source_state(self.root)
        (self.root / "project.yml").write_text("changed\n", encoding="utf-8")
        (self.root / "Apps/A/main.swift").write_text("changed\n", encoding="utf-8")
        self.commit("two")
        self.assertEqual(lm.stale(manifest, self.root), "Apps")

    def test_submodule_change_is_stale(self):
        manifest = lm.source_state(self.root)
        manifest["submodules"] = {"Vendor/angle": "1" * 40}
        self.assertEqual(lm.stale(manifest, self.root), "Vendor/angle")

    def test_injected_git_reads_submodule_status(self):
        real = lm.source_state(self.root)

        def fake(root, *args):
            if args[:2] == ("submodule", "status"):
                return f"+{'2' * 40} External/projectm-ios (v1)\n-{'3' * 40} Vendor/angle"
            return git(root, *args)
        state = lm.source_state(self.root, git=fake)
        self.assertEqual(state["submodules"], {"External/projectm-ios": "2" * 40, "Vendor/angle": "3" * 40})
        self.assertEqual(state["source_trees"], real["source_trees"])


class WriteReadTests(unittest.TestCase):
    def test_write_then_read(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "docs" / "verification" / "lock-free-50.json"
            lm.write({"b": 1, "a": "é"}, path)
            text = path.read_text(encoding="utf-8")
            self.assertEqual(text, '{\n  "a": "é",\n  "b": 1\n}\n')
            self.assertNotIn("\r", text)
            self.assertEqual(lm.read(path), {"a": "é", "b": 1})

    def test_interrupted_write_leaves_no_file(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "lock-free-50.json"
            with mock.patch.object(lm.os, "replace", side_effect=OSError("interrupted")):
                with self.assertRaises(OSError):
                    lm.write({"a": 1}, path)
            self.assertEqual(list(Path(tmp).iterdir()), [])

    def test_read_refuses_invalid_and_missing(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "bad.json"
            path.write_text("{not json", encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "unreadable lock manifest"):
                lm.read(path)
            with self.assertRaisesRegex(ValueError, "unreadable lock manifest"):
                lm.read(Path(tmp) / "absent.json")


class MainTests(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.root = make_root(self._tmp.name)

    def tearDown(self):
        self._tmp.cleanup()

    def run_main(self, *argv):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            code = lm.main(list(argv))
        return code, out.getvalue().splitlines()

    def test_validate_pass(self):
        path = self.root / "docs/verification/lock-free-50.json"
        lm.write(make_manifest(self.root, "free"), path)
        code, lines = self.run_main("--validate", str(path), "--root", str(self.root))
        self.assertEqual((code, lines), (0, ["PASS: lock manifest LOCK-FREE-50: 50 experiences"]))
        code, lines = self.run_main("--validate", str(path), "--gate", "LOCK-FREE-50", "--root", str(self.root))
        self.assertEqual(code, 0)

    def test_validate_fail(self):
        manifest = make_manifest(self.root, "all")
        manifest["audits"] = "fail"
        path = self.root / "docs/verification/implementation-lock-100.json"
        lm.write(manifest, path)
        code, lines = self.run_main("--validate", str(path), "--gate", "LOCK-FREE-50", "--root", str(self.root))
        self.assertEqual(code, 1)
        self.assertIn("FAIL: audits fail", lines)
        self.assertTrue(any(line.startswith("FAIL: manifest is for ImplementationLock-100") for line in lines))
        self.assertTrue(all(line.startswith("FAIL: ") for line in lines))

    def test_validate_unreadable(self):
        path = self.root / "broken.json"
        path.write_text("[", encoding="utf-8")
        code, lines = self.run_main("--validate", str(path), "--root", str(self.root))
        self.assertEqual(code, 1)
        self.assertEqual(len(lines), 1)
        self.assertTrue(lines[0].startswith("FAIL: unreadable lock manifest"))


if __name__ == "__main__":
    unittest.main()
