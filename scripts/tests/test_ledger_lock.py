"""The migration ledger records a lock gate only from a lock manifest that validates for it at the sealed revision, and
a later change of tracked source makes the lock stale until it is redone (feature UA-F12, T-U12-010 and T-U12-013;
SC-U12-006, SC-U12-007, FR-U12-012 to FR-U12-017). Every case runs on a small fixture repository and ledger; no
simulator or device is started."""

from __future__ import annotations

import contextlib
import hashlib
import io
import importlib.util
import json
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

SCRIPTS = Path(__file__).resolve().parents[1]
REPO = SCRIPTS.parent
COPIED = ("docs/catalog/experience-catalog.json", "docs/catalog/feature-index.json",
          "docs/catalog/unified-app-features.json")
LOCKS = ("LOCK-FREE-50", "LOCK-PREMIUM-50", "ImplementationLock-100")
RUNTIMES = [{"version": "27.2", "build": "fixture-27"}, {"version": "26.5", "build": "fixture-26"}]


def load(name: str):
    if name in sys.modules and getattr(sys.modules[name], "__file__", "") == str(SCRIPTS / f"{name}.py"):
        return sys.modules[name]
    spec = importlib.util.spec_from_file_location(name, SCRIPTS / f"{name}.py")
    mod = importlib.util.module_from_spec(spec)
    sys.modules[name] = mod
    spec.loader.exec_module(mod)
    return mod


lockmod = load("lock_manifest")
ledgertool = load("migration_ledger")


def sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


class LedgerLockTests(unittest.TestCase):
    """Fixture: a git repository with app and framework source, the real catalog and a freshly initialised ledger."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        for rel in COPIED:
            (self.root / rel).parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(REPO / rel, self.root / rel)
        self.write_legacy_state()
        files = {"Packages/VisualCore/Core.swift": "let core = 1\n", "Apps/VisualCore/App.swift": "let app = 1\n",
                 "Catalog/registrations.json": "{}\n", "Configs/Base.xcconfig": "A = 1\n", "project.yml": "name: X\n",
                 "docs/notes.md": "notes\n", "scripts/tool.py": "print(1)\n", "ok.py": "print('ok')\n",
                 ".gitignore": ".autonomy/\n"}
        for rel, text in files.items():
            (self.root / rel).parent.mkdir(parents=True, exist_ok=True)
            (self.root / rel).write_text(text)
        self.git("init", "-q")
        self.git("config", "user.email", "t@t")
        self.git("config", "user.name", "t")
        self.git("config", "commit.gpgsign", "false")
        self.commit("fixture")
        self.assertEqual(self.run_tool("init"), 0)

    def tearDown(self):
        self.tmp.cleanup()

    # ------------------------------------------------------------------ helpers

    def write_legacy_state(self):
        """A legacy ledger in which every legacy gate the catalog's original experiences require is pass, so the
        lock gates' legacy requirements are met without the real `.autonomy/state.json`."""
        catalog = json.loads((self.root / COPIED[0]).read_text())
        order = [p["gate"] for e in catalog["experiences"] if e["collection"] == "original"
                 for p in e["design"]["phases"]]
        state = {"order": order, "stages": {g: {"status": "pass"} for g in order}}
        (self.root / ".autonomy").mkdir(exist_ok=True)
        (self.root / ledgertool.LEGACY).write_text(json.dumps(state) + "\n")

    def git(self, *argv) -> str:
        return subprocess.run(["git", *argv], cwd=self.root, capture_output=True, text=True, check=True).stdout.strip()

    def commit(self, message, *paths):
        self.git("add", *(paths or ["-A"]))
        self.git("commit", "-q", "-m", message)
        return self.git("rev-parse", "HEAD")

    def change(self, rel, message="change"):
        path = self.root / rel
        path.write_text(path.read_text() + "// changed\n")
        return self.commit(message, rel)

    def run_tool(self, *argv):
        with contextlib.redirect_stdout(io.StringIO()):
            return ledgertool.main(list(argv), self.root)

    def refuses(self, text, *argv):
        with self.assertRaises(SystemExit) as raised:
            self.run_tool(*argv)
        self.assertIn(text, str(raised.exception))
        return str(raised.exception)

    def ledger(self):
        return json.loads((self.root / ledgertool.LEDGER).read_text())

    def gate(self, gid):
        return {g["id"]: g for g in self.ledger()["gates"]}[gid]

    def force(self, statuses):
        """Test helper only: write gate statuses directly, as no real tool may."""
        data = self.ledger()
        for g in data["gates"]:
            if g["id"] in statuses:
                g["status"] = statuses[g["id"]]
        (self.root / ledgertool.LEDGER).write_text(ledgertool.dump_ledger(data))

    def open_lock(self, gid):
        """Make the lock gate ready: its dependencies forced to pass and its legacy requirements already pass.
        The tool's own dependency and readiness checks stay in force."""
        self.force({d: "pass" for d in self.gate(gid)["depends"]})

    def seal(self, gid, name="lock", reverify=False):
        extra = ["--reverify"] if reverify else []
        argv = ["run-check", "--gate", gid, "--name", name, *extra, "--", sys.executable, "ok.py"]
        self.assertEqual(self.run_tool(*argv), 0)
        self.assertEqual(self.run_tool("seal", "--gate", gid, *extra), 0)

    def manifest(self, gid, **overrides) -> dict:
        """A manifest for the lock gate that validates on the fixture at HEAD (built per scripts/lock_manifest.py)."""
        set_name = lockmod.GATE_SETS[gid]
        catalog = self.root / "docs/catalog/experience-catalog.json"
        scope = lockmod.launch_scope(json.loads(catalog.read_text()))
        tiers = set(lockmod.SETS[set_name]["counts"])
        versions = [r["version"] for r in RUNTIMES]
        entries = []
        for eid in sorted(scope):
            info = scope[eid]
            if info["tier"] not in tiers:
                continue
            ev = self.root / ".autonomy/verify" / f"lock-{set_name}" / f"{info['code']}.log"
            ev.parent.mkdir(parents=True, exist_ok=True)
            ev.write_text(f"{eid} passed\n")
            entry = {"id": eid, "code": info["code"], "tier": info["tier"], "results": {v: "pass" for v in versions},
                     "evidence": [{"path": ev.relative_to(self.root).as_posix(), "sha256": sha(ev)}],
                     "pending_hardware": []}
            if info["tier"] == "premium":
                entry["purchase"] = {v: {s: "pass" for s in lockmod.PURCHASE_SCENARIOS} for v in versions}
            entries.append(entry)
        pieces = []
        names = ([p["name"] for p in lockmod.plan(set_name, scope, ["fixture"])] if hasattr(lockmod, "plan")
                 else ["prepare", "release"])
        for name in names:
            att = self.root / ".autonomy/verify" / f"lock-{set_name}" / "pieces" / f"{name.replace('/', '-')}.json"
            att.parent.mkdir(parents=True, exist_ok=True)
            att.write_text(json.dumps({"gate": gid, "name": name, "exit_code": 0}) + "\n")
            pieces.append({"name": name, "command": f"python3 scripts/verify_experiences.py --lock {set_name} "
                           f"--piece {name}", "exit_code": 0, "seconds": 1.0,
                           "attestation": att.relative_to(self.root).as_posix(), "attestation_sha256": sha(att)})
        state = lockmod.source_state(self.root)
        manifest = {"schema": lockmod.SCHEMA, "set": set_name, "gate": gid, "commit": state["commit"],
                    "tree": state["tree"], "source_trees": state["source_trees"], "submodules": state["submodules"],
                    "catalog_sha256": sha(catalog), "tools": {"python": "3", "xcode": "fixture"},
                    "runtimes": RUNTIMES, "pieces": pieces, "audits": "pass", "release": "pass",
                    "experiences": entries, "limits": []}
        manifest.update(overrides)
        return manifest

    def write(self, gid, manifest, path_of=None):
        path = self.root / lockmod.MANIFEST_PATHS[path_of or gid]
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps(manifest, indent=2, sort_keys=True) + "\n")
        return lockmod.MANIFEST_PATHS[path_of or gid]

    def lock(self, gid, name="lock", reverify=False):
        """A recorded lock: ready, a manifest at HEAD, a sealed check and `record`."""
        if not reverify:
            self.open_lock(gid)
        self.write(gid, self.manifest(gid))
        self.seal(gid, name, reverify)
        argv = ["record", "--gate", gid] + (["--reverify"] if reverify else [])
        self.assertEqual(self.run_tool(*argv), 0)
        self.assertEqual(self.gate(gid)["status"], "pass")

    def lock_problems(self, gid):
        return [p for p in ledgertool.validate(self.root) if p.startswith(gid + ": ")
                and ("lock manifest" in p or ": stale: " in p)]

    # ------------------------------------------------------------------ T-U12-010 (SC-U12-006)

    def test_fixture_manifest_validates(self):
        for gid in LOCKS:
            with self.subTest(gate=gid):
                self.assertEqual(lockmod.validate(self.manifest(gid), self.root, gid), [])

    def test_record_refused_without_a_manifest(self):
        for gid in LOCKS:
            with self.subTest(gate=gid):
                self.open_lock(gid)
                self.seal(gid)
                message = self.refuses(f"lock manifest {lockmod.MANIFEST_PATHS[gid]}: ", "record", "--gate", gid)
                self.assertIn("unreadable", message)
                self.assertEqual(self.gate(gid)["status"], "pending")

    def test_record_refused_for_an_invalid_manifest(self):
        for gid in LOCKS:
            with self.subTest(gate=gid):
                self.open_lock(gid)
                rel = self.write(gid, self.manifest(gid, audits="fail"))
                self.seal(gid)
                self.refuses(f"lock manifest {rel}: audits fail", "record", "--gate", gid)
                broken = self.manifest(gid)
                del broken["experiences"]
                self.write(gid, broken)
                self.refuses(f"lock manifest {rel}: manifest field experiences missing", "record", "--gate", gid)
                self.assertEqual(self.gate(gid)["status"], "pending")

    def test_record_refused_for_a_manifest_of_another_gate(self):
        for gid, other in zip(LOCKS, LOCKS[1:] + LOCKS[:1]):
            with self.subTest(gate=gid):
                self.open_lock(gid)
                rel = self.write(gid, self.manifest(other))
                self.seal(gid)
                self.refuses(f"lock manifest {rel}: manifest is for {other}", "record", "--gate", gid)
                _, problems = ledgertool.lock_problems(self.root, gid, self.git("rev-parse", "HEAD"))
                self.assertTrue(any(p.startswith(f"manifest is for {other}") for p in problems), problems)
                self.assertEqual(self.gate(gid)["status"], "pending")

    def test_a_docs_commit_after_the_manifest_keeps_the_lock_recordable(self):
        """LOCK-FREE-50 (2026-12-01): the lock covers its commit's app source, so a later commit that changes only
        documents keeps it; the manifest's commit is an ancestor of the sealed revision."""
        for gid in LOCKS:
            with self.subTest(gate=gid):
                self.open_lock(gid)
                self.write(gid, self.manifest(gid))
                self.change("docs/notes.md", f"docs after the manifest of {gid}")
                self.seal(gid)
                self.assertEqual(self.run_tool("record", "--gate", gid), 0)
                self.assertEqual(self.gate(gid)["status"], "pass")

    def test_record_refused_when_the_commit_is_not_an_ancestor_or_the_source_changed(self):
        for gid in LOCKS:
            with self.subTest(gate=gid):
                self.open_lock(gid)
                manifest = self.manifest(gid)
                manifest["commit"] = "0" * 40
                rel = self.write(gid, manifest)
                head = self.git("rev-parse", "HEAD")
                self.seal(gid)
                self.refuses(f"lock manifest {rel}: manifest commit {'0' * 40} is not the sealed revision {head} or "
                             "one of its ancestors", "record", "--gate", gid)
                self.assertEqual(self.gate(gid)["status"], "pending")
        gid = LOCKS[-1]   # still pending (opening a later lock forces the earlier ones to pass)
        rel = self.write(gid, self.manifest(gid))
        self.change("Packages/VisualCore/Core.swift", "a source change after the manifest")
        self.seal(gid, name="lock2")
        self.refuses(f"lock manifest {rel}: stale: Packages changed since the manifest's commit", "record", "--gate",
                     gid)

    def test_record_accepted_with_a_valid_manifest(self):
        for gid in LOCKS:
            with self.subTest(gate=gid):
                self.lock(gid)
                attempt = self.gate(gid)["attempts"][-1]
                self.assertEqual(attempt["revision"], self.git("rev-parse", "HEAD"))
                self.assertEqual(self.lock_problems(gid), [])

    def test_record_accepted_with_the_validator_isolated(self):
        """The ledger logic alone: the validator's verdict decides, the commit rule is the ledger's own."""
        gid = "LOCK-FREE-50"
        self.open_lock(gid)
        rel = self.write(gid, {"commit": self.git("rev-parse", "HEAD")})
        self.seal(gid)
        with mock.patch.object(lockmod, "validate", return_value=["release fail"]):
            self.refuses(f"lock manifest {rel}: release fail", "record", "--gate", gid)
        with mock.patch.object(lockmod, "validate", return_value=[]) as validate, \
                mock.patch.object(lockmod, "stale", return_value=None):
            self.assertEqual(self.run_tool("record", "--gate", gid), 0)
        self.assertEqual(validate.call_args.args[2], gid)

    def test_record_of_other_gates_is_unchanged(self):
        with mock.patch.object(lockmod, "validate", side_effect=AssertionError("validator called")), \
                mock.patch.object(lockmod, "read", side_effect=AssertionError("manifest read")):
            self.seal("M0-CONSOLIDATION")
            self.assertEqual(self.run_tool("record", "--gate", "M0-CONSOLIDATION"), 0)
        self.assertEqual(self.gate("M0-CONSOLIDATION")["status"], "pass")

    # ------------------------------------------------------------------ T-U12-011, T-U12-013, T-U12-014 (SC-U12-007)

    def test_validate_reports_a_manifest_that_no_longer_validates(self):
        gid = "LOCK-PREMIUM-50"
        self.lock(gid)
        manifest = json.loads((self.root / lockmod.MANIFEST_PATHS[gid]).read_text())
        evidence = manifest["experiences"][0]["evidence"][0]["path"]
        (self.root / evidence).write_text("edited\n")
        problems = self.lock_problems(gid)
        self.assertIn(f"{gid}: lock manifest no longer validates: {manifest['experiences'][0]['id']}: evidence "
                      f"{evidence} changed", problems)
        (self.root / lockmod.MANIFEST_PATHS[gid]).unlink()
        problems = self.lock_problems(gid)
        self.assertEqual(len(problems), 1)
        self.assertTrue(problems[0].startswith(f"{gid}: lock manifest no longer validates: unreadable"), problems)

    def test_validate_reports_a_stale_lock_only_for_tracked_source(self):
        gid = "LOCK-FREE-50"
        self.lock(gid)
        self.change("docs/notes.md")
        self.change("scripts/tool.py")
        self.assertEqual(self.lock_problems(gid), [])
        self.assertEqual(ledgertool.lock_notices(self.root), [])
        self.change("Packages/VisualCore/Core.swift")
        # A partial lock's staleness is a notice; only ImplementationLock-100's is a problem (UA-F08 note N2).
        self.assertEqual(self.lock_problems(gid), [])
        self.assertEqual(ledgertool.lock_notices(self.root),
                         [f"{gid}: stale: Packages changed (ImplementationLock-100 runs every experience again)"])

    def test_stale_lock_refuses_the_device_guard_until_the_relock(self):
        self.lock(ledgertool.LOCK)
        first = self.gate(ledgertool.LOCK)["attempts"][0]
        self.assertEqual(self.run_tool("guard-device"), 0)
        self.change("docs/notes.md")
        self.change("scripts/tool.py")
        self.assertEqual(self.run_tool("guard-device"), 0)
        self.change("Packages/VisualCore/Core.swift", "fix after the lock")
        self.refuses("ImplementationLock-100 is stale: Packages changed", "guard-device")
        self.force({"UA-F13": "pass"})
        self.refuses("ImplementationLock-100 is stale: Packages changed",
                     "run-check", "--gate", "DEV1-A01", "--name", "x", "--", sys.executable, "ok.py")
        self.assertIn(f"{ledgertool.LOCK}: stale: Packages changed", self.lock_problems(ledgertool.LOCK))
        self.lock(ledgertool.LOCK, name="relock", reverify=True)
        self.assertEqual(self.run_tool("guard-device"), 0)
        self.assertEqual(self.lock_problems(ledgertool.LOCK), [])
        attempts = self.gate(ledgertool.LOCK)["attempts"]
        self.assertEqual(attempts[0], first)
        self.assertNotEqual(attempts[-1]["revision"], first["revision"])
        base = ".autonomy/migration/evidence/ImplementationLock-100"
        self.assertEqual([a["evidence"] for a in attempts], [f"{base}.json", f"{base}.r2.json"])
        self.assertTrue(all((self.root / a["evidence"]).is_file() for a in attempts))

    def test_device_gates_are_refused_without_a_recorded_lock(self):
        self.refuses("before ImplementationLock-100 is pass", "guard-device")
        devices = [g for g in self.ledger()["gates"] if g["kind"] in ("device-row", "device-campaign")]
        self.assertEqual(len(devices), 303)
        self.force({"UA-F13": "pass"})
        for g in devices[:1] + [d for d in devices if d["kind"] == "device-campaign"][:1]:
            with self.subTest(gate=g["id"]):
                self.refuses("ImplementationLock-100", "run-check", "--gate", g["id"], "--name", "x", "--",
                             sys.executable, "ok.py")
        self.force({ledgertool.LOCK: "pass"})  # status alone, without a manifest, is not a lock
        self.refuses("ImplementationLock-100 cannot be checked: unreadable", "guard-device")
        self.refuses("ImplementationLock-100 cannot be checked", "run-check", "--gate", "DEV1-A01", "--name", "x", "--",
                     sys.executable, "ok.py")



class RealRepositoryDeviceGuardTests(unittest.TestCase):
    """UA-F12 T-U12-015 (FR-U12-016): on the real repository, read only, `guard-device` refuses (exit 1, the
    implementation-first policy) while `ImplementationLock-100` is not pass; once the lock is recorded the test
    asserts nothing more than that the guard ran."""

    def test_guard_device_refuses_until_the_lock(self):
        ledger = json.loads((REPO / ".autonomy" / "migration" / "ledger.json").read_text(encoding="utf-8"))
        status = {g["id"]: g["status"] for g in ledger["gates"]}["ImplementationLock-100"]
        done = subprocess.run([sys.executable, str(SCRIPTS / "migration_ledger.py"), "guard-device"], cwd=REPO,
                              capture_output=True, text=True, timeout=60)
        if status != "pass":
            self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
            self.assertIn("implementation-first policy", done.stdout + done.stderr)


if __name__ == "__main__":
    unittest.main()
