"""Tests for scripts/compare_line_range.py (R03-G20-02 T-R03G2002-018): a temporary git repository."""
import contextlib
import importlib.util
import io
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location("compare_line_range", REPO / "scripts" / "compare_line_range.py")
clr = importlib.util.module_from_spec(SPEC)
sys.modules[SPEC.name] = clr
SPEC.loader.exec_module(clr)


class CompareLineRangeTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.old_cwd = os.getcwd()
        os.chdir(self.root)
        env = {"GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t", "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t"}
        self.env = {**os.environ, **env}
        subprocess.run(["git", "init", "-q"], check=True)
        Path("f.txt").write_text("a\nb\nc\nd\n", encoding="utf-8")
        subprocess.run(["git", "add", "f.txt"], check=True)
        subprocess.run(["git", "commit", "-q", "-m", "base"], check=True, env=self.env)

    def tearDown(self):
        os.chdir(self.old_cwd)
        self.tmp.cleanup()

    def run_main(self, *args):
        out = io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(io.StringIO()):
            code = clr.main(list(args))
        return code, out.getvalue()

    def test_equal_range_passes_when_other_lines_change(self):
        Path("f.txt").write_text("A\nb\nc\nD\nE\n", encoding="utf-8")
        code, out = self.run_main("HEAD", "f.txt", "2", "3")
        self.assertEqual(code, 0)
        self.assertIn("lines 2...3 of f.txt equal HEAD", out)

    def test_changed_range_fails(self):
        Path("f.txt").write_text("a\nB\nc\nd\n", encoding="utf-8")
        code, out = self.run_main("HEAD", "f.txt", "2", "3")
        self.assertEqual(code, 1)
        self.assertIn("differ", out)

    def test_bad_inputs_exit_two(self):
        cases = [("HEAD", "f.txt", "0", "1"), ("HEAD", "f.txt", "3", "2"), ("HEAD", "f.txt", "x", "2"),
                 ("HEAD", "missing.txt", "1", "2"), ("nope", "f.txt", "1", "2"), ("HEAD", "f.txt", "4", "9")]
        for case in cases:
            with self.subTest(case=case):
                self.assertEqual(self.run_main(*case)[0], 2)

    def test_wrong_argument_count_exits_two(self):
        self.assertEqual(self.run_main("HEAD", "f.txt")[0], 2)


if __name__ == "__main__":
    unittest.main()
