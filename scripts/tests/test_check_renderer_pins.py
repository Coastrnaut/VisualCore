"""Tests for scripts/check_renderer_pins.py (R03-F02 T-R03F02-006): pin comparison, malformed records, audit document;
R04-F02 T-R04F02-007 and analyze amendment A4: --probes-per-runtime and --expect-diff.

Every reader is injected, so nothing here calls git, xcodebuild or simctl; records and documents live in temporary
folders.
"""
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
SPEC = importlib.util.spec_from_file_location("check_renderer_pins", REPO / "scripts" / "check_renderer_pins.py")
# One module object for every test file and tool in the process (a second copy would defeat the other files' patches).
_loaded = sys.modules.get(SPEC.name)
if _loaded is not None and Path(getattr(_loaded, "__file__", "")).resolve() == Path(SPEC.origin).resolve():
    crp = _loaded
else:
    crp = importlib.util.module_from_spec(SPEC)
    sys.modules[SPEC.name] = crp
    SPEC.loader.exec_module(crp)

ANGLE = "29d18232e8031430f1257b7509ceca20d195114d"
PROJECTM = "d93edd178525444f86ed8b9f1e70aee7412871b2"
OTHER = "0123456789abcdef0123456789abcdef01234567"
RECORD = {
    "schema": 1,
    "angleCommit": ANGLE,
    "angleBuildRecord": "External/projectm-ios/Build/ANGLEFrameworks/ANGLE.json",
    "projectmCommit": PROJECTM,
    "xcode": {"version": "27.2", "build": "27B52"},
    "runtimes": {"27.2": "24B8117", "26.5": "23F77"},
}
FAMILIES = ["wave-mathematics", "chromatic-logic", "temporal-puzzles", "crystal-solids"]


def readers(angle=ANGLE, projectm=PROJECTM, xcode=None, runtimes=None) -> dict:
    """Readers that report the given toolchain (the recorded one by default)."""
    xcode = xcode or {"version": "27.2", "build": "27B52"}
    runtimes = runtimes or {"27.2": "24B8117", "26.5": "23F77"}
    return {"angle": lambda root, record: angle, "projectm": lambda root: projectm,
            "xcode": lambda root: dict(xcode), "runtimes": lambda root: dict(runtimes)}


def probe_lines(runtime: str, count: int = 14) -> list[str]:
    """`count` synthetic PROBE lines for one runtime with fake 64-hex hashes."""
    parts = ["depth", "additive", "halfFloat", "twoDrawBuffers"]
    lines = []
    for n in range(count):
        family = FAMILIES[n % len(FAMILIES)]
        lines.append(f"PROBE {family} {runtime} 64x64 {parts[n % len(parts)]} sha256={'ab' * 32}")
    return lines


def audit_text(angle=ANGLE, per_runtime=None) -> str:
    """A synthetic audit document naming the pins and holding the PROBE lines."""
    per_runtime = per_runtime or {"27.2": 14, "26.5": 14}
    lines = ["# Renderer audit (Round 3)", "", "## Pins", "",
             f"- ANGLE `{angle[:7]}`", f"- ProjectM `{PROJECTM}`", "- Xcode 27.2 (27B52)",
             "- iOS 27.2 (24B8117), iOS 26.5 (23F77)", "", "## Probes", "", "```"]
    for runtime, count in per_runtime.items():
        lines += probe_lines(runtime, count)
    lines += ["```", ""]
    return "\n".join(lines)


class PinCheckTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.dir = Path(self.tmp.name)
        self.pins = self.dir / "pins.json"
        self.pins.write_text(json.dumps(RECORD), encoding="utf-8")
        # Guard: a test that reaches a real reader would start a process; fail loudly instead.
        patcher = mock.patch.object(subprocess, "run", side_effect=AssertionError("no process in tests"))
        patcher.start()
        self.addCleanup(patcher.stop)

    def tearDown(self):
        self.tmp.cleanup()

    def run_check(self, pins=None, audit=None, options=None, **reader_args):
        out = io.StringIO()
        code = crp.check(pins or self.pins, audit, self.dir, readers(**reader_args), out=out, **(options or {}))
        return code, out.getvalue().splitlines()

    def write_audit(self, **audit_args) -> Path:
        audit = self.dir / "audit.md"
        audit.write_text(audit_text(**audit_args), encoding="utf-8")
        return audit

    def test_recorded_pins_pass(self):
        code, lines = self.run_check()
        self.assertEqual((code, lines), (0, ["PASS: renderer pins, 0 differences"]))

    def test_shipped_record_passes_with_recorded_readers(self):
        code, lines = self.run_check(pins=REPO / "docs" / "architecture" / "renderer-pins-round3.json")
        self.assertEqual((code, lines), (0, ["PASS: renderer pins, 0 differences"]))

    def test_patched_module_readers_are_used(self):
        fake = readers(projectm=OTHER)
        with mock.patch.object(crp, "read_angle_commit", fake["angle"]), \
                mock.patch.object(crp, "read_projectm_commit", fake["projectm"]), \
                mock.patch.object(crp, "read_xcode", fake["xcode"]), \
                mock.patch.object(crp, "read_runtimes", fake["runtimes"]):
            out = io.StringIO()
            code = crp.check(self.pins, None, self.dir, out=out)
        self.assertEqual(code, 1)
        self.assertEqual(out.getvalue().splitlines(),
                         [f"DIFF projectmCommit: recorded {PROJECTM}, found {OTHER}"])

    def test_altered_angle_commit(self):
        code, lines = self.run_check(angle=OTHER)
        self.assertEqual((code, lines), (1, [f"DIFF angleCommit: recorded {ANGLE}, found {OTHER}"]))

    def test_altered_projectm_commit(self):
        code, lines = self.run_check(projectm=OTHER)
        self.assertEqual((code, lines), (1, [f"DIFF projectmCommit: recorded {PROJECTM}, found {OTHER}"]))

    def test_altered_xcode_version(self):
        code, lines = self.run_check(xcode={"version": "27.3", "build": "27B52"})
        self.assertEqual((code, lines), (1, ["DIFF xcode.version: recorded 27.2, found 27.3"]))

    def test_altered_runtime_build(self):
        code, lines = self.run_check(runtimes={"27.2": "24B9000", "26.5": "23F77"})
        self.assertEqual((code, lines), (1, ["DIFF runtime 27.2: recorded 24B8117, found 24B9000"]))

    def test_missing_runtime_reported_as_missing(self):
        code, lines = self.run_check(runtimes={"27.2": "24B8117"})
        self.assertEqual((code, lines), (1, ["DIFF runtime 26.5: recorded 23F77, found missing"]))

    def assert_malformed(self, content: str, needle: str):
        self.pins.write_text(content, encoding="utf-8")
        code, lines = self.run_check()
        self.assertEqual(code, 2)
        self.assertEqual(len(lines), 1)
        self.assertIn(needle, lines[0])

    def test_bad_json_exits_2(self):
        self.assert_malformed("{not json", "not JSON")

    def test_missing_field_exits_2(self):
        record = dict(RECORD)
        del record["projectmCommit"]
        self.assert_malformed(json.dumps(record), "missing field projectmCommit")

    def test_schema_2_exits_2(self):
        self.assert_malformed(json.dumps({**RECORD, "schema": 2}), "schema 2")

    def test_absent_record_exits_2(self):
        code, lines = self.run_check(pins=self.dir / "absent.json")
        self.assertEqual(code, 2)
        self.assertIn("unreadable", lines[0])

    def test_audit_matching_document_passes(self):
        audit = self.dir / "audit.md"
        audit.write_text(audit_text(), encoding="utf-8")
        code, lines = self.run_check(audit=audit)
        self.assertEqual((code, lines), (0, ["PASS: renderer pins, 0 differences"]))

    def test_audit_wrong_pin_fails(self):
        audit = self.dir / "audit.md"
        audit.write_text(audit_text(angle=OTHER), encoding="utf-8")
        code, lines = self.run_check(audit=audit)
        self.assertEqual((code, lines), (1, [f"DIFF audit: angleCommit {ANGLE} not named"]))

    def test_audit_missing_probe_line_fails(self):
        audit = self.dir / "audit.md"
        audit.write_text(audit_text(per_runtime={"27.2": 14, "26.5": 13}), encoding="utf-8")
        code, lines = self.run_check(audit=audit)
        self.assertEqual((code, lines), (1, ["DIFF audit: runtime 26.5 has 13 PROBE lines, expected 14"]))

    def test_cli_main_reports_malformed_record(self):
        self.pins.write_text(json.dumps({**RECORD, "schema": 2}), encoding="utf-8")
        out = io.StringIO()
        with mock.patch.object(sys, "stdout", out):
            code = crp.main(["--pins", str(self.pins), "--root", str(self.dir)])
        self.assertEqual(code, 2)
        self.assertIn("schema 2", out.getvalue())


class PinCheckOptionTests(unittest.TestCase):
    """R04-F02: --probes-per-runtime N and --expect-diff ITEM; without them nothing changes."""

    # The fixture and helpers of PinCheckTests, shared without running its tests twice.
    setUp = PinCheckTests.setUp
    tearDown = PinCheckTests.tearDown
    run_check = PinCheckTests.run_check
    write_audit = PinCheckTests.write_audit
    NEW_XCODE = {"version": "27.3", "build": "27C40"}

    def test_default_count_14_still_passes(self):
        code, lines = self.run_check(audit=self.write_audit())
        self.assertEqual((code, lines), (0, ["PASS: renderer pins, 0 differences"]))

    def test_32_per_runtime_passes(self):
        audit = self.write_audit(per_runtime={"27.2": 32, "26.5": 32})
        code, lines = self.run_check(audit=audit, options={"probes_per_runtime": 32})
        self.assertEqual((code, lines), (0, ["PASS: renderer pins, 0 differences"]))

    def test_32_per_runtime_fails_for_31(self):
        audit = self.write_audit(per_runtime={"27.2": 31, "26.5": 32})
        code, lines = self.run_check(audit=audit, options={"probes_per_runtime": 32})
        self.assertEqual((code, lines), (1, ["DIFF audit: runtime 27.2 has 31 PROBE lines, expected 32"]))

    def test_default_count_fails_for_32(self):
        code, lines = self.run_check(audit=self.write_audit(per_runtime={"27.2": 32, "26.5": 32}))
        self.assertEqual((code, lines), (1, ["DIFF audit: runtime 27.2 has 32 PROBE lines, expected 14"]))

    def test_probes_per_runtime_0_exits_2(self):
        code, lines = self.run_check(audit=self.write_audit(), options={"probes_per_runtime": 0})
        self.assertEqual((code, lines), (2, ["ERROR: --probes-per-runtime must be at least 1, got 0"]))

    def test_cli_probes_per_runtime(self):
        audit = self.write_audit(per_runtime={"27.2": 32, "26.5": 32})
        fake = readers()
        for value, expected in (("32", 0), ("31", 1), ("0", 2)):
            out = io.StringIO()
            with mock.patch.object(crp, "default_readers", lambda: fake), mock.patch.object(sys, "stdout", out):
                code = crp.main(["--pins", str(self.pins), "--root", str(self.dir), "--audit", str(audit),
                                 "--probes-per-runtime", value])
            self.assertEqual(code, expected, f"N={value}: {out.getvalue()}")

    def test_expected_xcode_differences_pass(self):
        code, lines = self.run_check(options={"expect_diff": ["xcode.version", "xcode.build"]}, xcode=self.NEW_XCODE)
        self.assertEqual((code, lines), (0, ["DIFF xcode.version: recorded 27.2, found 27.3",
                                             "DIFF xcode.build: recorded 27B52, found 27C40",
                                             "PASS: renderer pins, expected differences xcode.version, xcode.build"]))

    def test_one_fewer_expected_item_fails(self):
        code, lines = self.run_check(options={"expect_diff": ["xcode.version"]}, xcode=self.NEW_XCODE)
        self.assertEqual(code, 1)
        self.assertEqual(lines[-1], "FAIL: renderer pins, unexpected differences xcode.build")

    def test_one_more_expected_item_fails(self):
        code, lines = self.run_check(options={"expect_diff": ["xcode.version", "xcode.build", "runtime 26.5"]},
                                     xcode=self.NEW_XCODE)
        self.assertEqual(code, 1)
        self.assertEqual(lines[-1], "FAIL: renderer pins, expected differences not found runtime 26.5")

    def test_audit_difference_is_not_expectable(self):
        audit = self.write_audit(per_runtime={"27.2": 14, "26.5": 13})
        code, lines = self.run_check(audit=audit, options={"expect_diff": ["angleCommit"]}, angle=OTHER)
        self.assertEqual(code, 1)
        self.assertIn("DIFF audit: runtime 26.5 has 13 PROBE lines, expected 14", lines)
        self.assertEqual(lines[-1], "FAIL: renderer pins, an audit difference is never expected")

    def test_cli_expect_diff(self):
        fake = readers(xcode=self.NEW_XCODE)
        for items, expected in ((["xcode.version", "xcode.build"], 0), (["xcode.build"], 1),
                                (["xcode.version", "xcode.build", "projectmCommit"], 1)):
            argv = ["--pins", str(self.pins), "--root", str(self.dir)]
            for item in items:
                argv += ["--expect-diff", item]
            out = io.StringIO()
            with mock.patch.object(crp, "default_readers", lambda: fake), mock.patch.object(sys, "stdout", out):
                code = crp.main(argv)
            self.assertEqual(code, expected, f"{items}: {out.getvalue()}")


if __name__ == "__main__":
    unittest.main()
