"""Tests for scripts/renderer_requirements_round4.py (R04-F02 T-R04F02-002): table rules, clarified-list cross-check,
--write and --check, and the table the real catalog yields.

Fixture catalogs are synthetic and live in temporary folders; the clarified lists are patched for them. Only the last
class reads the repository's catalog, and it writes nothing.
"""
import contextlib
import importlib.util
import io
import json
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

REPO = Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location("renderer_requirements_round4",
                                              REPO / "scripts" / "renderer_requirements_round4.py")
# One module object for every test file and tool in the process (a second copy would defeat the other files' patches).
_loaded = sys.modules.get(SPEC.name)
if _loaded is not None and Path(getattr(_loaded, "__file__", "")).resolve() == Path(SPEC.origin).resolve():
    rr4 = _loaded
else:
    rr4 = importlib.util.module_from_spec(SPEC)
    sys.modules[SPEC.name] = rr4
    SPEC.loader.exec_module(rr4)


def game(gid: str, code: str, family: str, **design) -> dict:
    """One synthetic catalog experience."""
    return {"id": gid, "code": code, "family": family, "design": design}


# Five Round 4 games over four families, and one Round 3 game whose words must not count.
FIXTURE = [
    game("r04-g02.beta-facet", "R04-G02", "Crystal solids", hero_art="instanced plain facets"),
    game("r04-g01.alpha-facet", "R04-G01", "Crystal solids", hero_art="Glowing edges", notes=["INSTANCED cells"]),
    game("r04-g03.gamma-shade", "R04-G03", "Shadow construction", pitch="cast stencil shadows"),
    game("r04-g04.delta-time", "R04-G04", "Temporal puzzles", hero_art=["stone", {"light": "Shadow map and bloom"}]),
    game("r04-g05.epsilon-wave", "R04-G05", "Wave optics", pitch="plain refraction"),
    game("r03-g01.old-glow", "R03-G01", "Crystal solids", pitch="glow stencil instanced shadow map"),
]
FIXTURE_CLARIFIED = {
    "stencilBits": ("R04-G03",),
    "instancedDraw": ("R04-G01", "R04-G02"),
    "depthTexture": ("R04-G04",),
}
CRYSTAL = ["r04-g01.alpha-facet", "r04-g02.beta-facet"]
BASE = [("depthTarget", 1), ("additiveBlend", 1), ("fragmentHighp", 23), ("textureSize", 2048)]
EXPECTED = (
    [("Crystal solids", f, m, CRYSTAL) for f, m in BASE]
    + [("Crystal solids", "halfFloatTarget", 1, ["r04-g01.alpha-facet"]),
       ("Crystal solids", "drawBuffers", 2, ["r04-g01.alpha-facet"]),
       ("Crystal solids", "instancedDraw", 1, CRYSTAL)]
    + [("Shadow construction", f, m, ["r04-g03.gamma-shade"]) for f, m in BASE]
    + [("Shadow construction", "stencilBits", 8, ["r04-g03.gamma-shade"])]
    + [("Temporal puzzles", f, m, ["r04-g04.delta-time"]) for f, m in BASE]
    + [("Temporal puzzles", "halfFloatTarget", 1, ["r04-g04.delta-time"]),
       ("Temporal puzzles", "drawBuffers", 2, ["r04-g04.delta-time"]),
       ("Temporal puzzles", "depthTexture", 1, ["r04-g04.delta-time"])]
    + [("Wave optics", f, m, ["r04-g05.epsilon-wave"]) for f, m in BASE]
)


def make_root(base: str, experiences=None, raw: str | None = None) -> Path:
    """A temporary repository root holding a catalog of `experiences` (or the raw catalog text)."""
    root = Path(base)
    path = root / rr4.CATALOG
    path.parent.mkdir(parents=True)
    text = raw if raw is not None else json.dumps({"schema": 1, "experiences": FIXTURE if experiences is None
                                                   else experiences})
    path.write_text(text, encoding="utf-8")
    return root


def run(*argv: str) -> tuple[int, str, str]:
    """main(argv) with stdout and stderr captured."""
    out, err = io.StringIO(), io.StringIO()
    with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
        code = rr4.main(list(argv))
    return code, out.getvalue(), err.getvalue()


class RuleTests(unittest.TestCase):
    def test_fixture_entries_follow_the_rules(self):
        table = rr4.build(FIXTURE, FIXTURE_CLARIFIED)
        self.assertEqual(table["families"],
                         ["Crystal solids", "Shadow construction", "Temporal puzzles", "Wave optics"])
        got = [(e["family"], e["feature"], e["minimum"], e["games"]) for e in table["entries"]]
        self.assertEqual(got, EXPECTED)
        self.assertEqual(len(table["entries"]), 23)
        self.assertTrue(all(e["fallback"] is None and e["reason"] for e in table["entries"]))

    def test_top_level_shape_and_key_order(self):
        table = rr4.build(FIXTURE, FIXTURE_CLARIFIED)
        self.assertEqual(list(table), ["schema", "round", "source", "families", "entries"])
        self.assertEqual((table["schema"], table["round"]), (1, 4))
        self.assertEqual(table["source"], "docs/catalog/experience-catalog.json (family, design); feature R04-F02")
        self.assertEqual(list(table["entries"][0]), ["family", "feature", "minimum", "games", "reason", "fallback"])

    def test_round_three_games_are_ignored(self):
        table = rr4.build(FIXTURE, FIXTURE_CLARIFIED)
        ids = {gid for e in table["entries"] for gid in e["games"]}
        self.assertNotIn("r03-g01.old-glow", ids)

    def test_render_matches_round_three_format(self):
        text = rr4.render(rr4.build(FIXTURE, FIXTURE_CLARIFIED))
        self.assertTrue(text.endswith("}\n"))
        self.assertIn('\n  "entries": [\n    {\n      "family": "Crystal solids",\n', text)
        self.assertIn('      "fallback": null\n    }', text)


class CrossCheckTests(unittest.TestCase):
    def test_missing_clarified_id_exits_2(self):
        for code in ("R04-G09", "R03-G01"):
            with self.subTest(code=code), tempfile.TemporaryDirectory() as tmp:
                root = make_root(tmp)
                clarified = dict(FIXTURE_CLARIFIED, stencilBits=("R04-G03", code))
                with mock.patch.object(rr4, "CLARIFIED", clarified):
                    status, out, err = run("--check", "--root", str(root))
                self.assertEqual(status, 2)
                self.assertIn(f"{code} is not a Round 4 catalog game", err)
                self.assertEqual(out, "")

    def test_design_lacking_word_exits_2(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = make_root(tmp)
            clarified = dict(FIXTURE_CLARIFIED, depthTexture=("R04-G05",))
            with mock.patch.object(rr4, "CLARIFIED", clarified):
                status, _out, err = run("--write", "--root", str(root))
            self.assertEqual(status, 2)
            self.assertIn('R04-G05 has no "shadow map" in its design', err)
            self.assertFalse((root / rr4.TABLE).exists())

    def test_unreadable_catalog_exits_2(self):
        for raw in ("{not json", json.dumps({"experiences": {}}), json.dumps({"experiences": [{"id": 3}]})):
            with self.subTest(raw=raw), tempfile.TemporaryDirectory() as tmp:
                root = make_root(tmp, raw=raw)
                status, _out, err = run("--root", str(root))
                self.assertEqual(status, 2)
                self.assertTrue(err.startswith("ERROR "))

    def test_missing_catalog_exits_2(self):
        with tempfile.TemporaryDirectory() as tmp:
            status, _out, err = run("--check", "--root", tmp)
            self.assertEqual(status, 2)
            self.assertIn("unreadable catalog", err)


class WriteCheckTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = make_root(self.tmp.name)
        patcher = mock.patch.object(rr4, "CLARIFIED", FIXTURE_CLARIFIED)
        patcher.start()
        self.addCleanup(patcher.stop)
        self.addCleanup(self.tmp.cleanup)

    def test_write_then_check_passes(self):
        status, out, _err = run("--write", "--root", str(self.root))
        self.assertEqual(status, 0)
        self.assertEqual(out, "WROTE docs/architecture/renderer-requirements-round4.json: 23 entries\n")
        status, out, _err = run("--check", "--root", str(self.root))
        self.assertEqual((status, out), (0, "PASS: renderer requirements round 4, 23 entries\n"))
        status, out, _err = run("--root", str(self.root))
        self.assertEqual(status, 0)

    def test_check_without_file_fails(self):
        status, out, _err = run("--check", "--root", str(self.root))
        self.assertEqual(status, 1)
        self.assertEqual(out, "DIFF missing docs/architecture/renderer-requirements-round4.json\n")

    def test_altered_minimum_fails_with_diff(self):
        run("--write", "--root", str(self.root))
        path = self.root / rr4.TABLE
        table = json.loads(path.read_text(encoding="utf-8"))
        table["entries"][11]["minimum"] = 4
        path.write_text(rr4.render(table), encoding="utf-8")
        status, out, _err = run("--check", "--root", str(self.root))
        self.assertEqual(status, 1)
        self.assertEqual(out, "DIFF entry (Shadow construction, stencilBits) minimum: recorded 4, generated 8\n")

    def test_formatting_change_fails(self):
        run("--write", "--root", str(self.root))
        path = self.root / rr4.TABLE
        path.write_text(json.dumps(json.loads(path.read_text(encoding="utf-8"))), encoding="utf-8")
        status, out, _err = run("--check", "--root", str(self.root))
        self.assertEqual(status, 1)
        self.assertTrue(out.startswith("DIFF formatting"))


class RealCatalogTests(unittest.TestCase):
    GLOW = ["R04-G01", "R04-G04", "R04-G05", "R04-G06", "R04-G07", "R04-G09", "R04-G13", "R04-G16", "R04-G18",
            "R04-G19", "R04-G23"]

    @classmethod
    def setUpClass(cls):
        experiences = rr4.load_catalog(REPO / rr4.CATALOG)
        cls.code = {item["id"]: item["code"] for item in experiences}
        cls.table = rr4.build(experiences)

    def codes(self, feature: str) -> list[str]:
        return sorted(self.code[gid] for e in self.table["entries"] if e["feature"] == feature for gid in e["games"])

    def test_forty_eight_entries_in_eight_families(self):
        self.assertEqual(len(self.table["entries"]), 48)
        self.assertEqual(len(self.table["families"]), 8)
        self.assertEqual(self.table["families"][0], "Crystal solids")
        pairs = [(e["family"], e["feature"]) for e in self.table["entries"]]
        self.assertEqual(len(pairs), len(set(pairs)))

    def test_glow_games_equal_the_clarification(self):
        self.assertEqual(self.codes("halfFloatTarget"), self.GLOW)
        self.assertEqual(self.codes("drawBuffers"), self.GLOW)
        glow_families = {e["family"] for e in self.table["entries"] if e["feature"] == "halfFloatTarget"}
        self.assertEqual(len(glow_families), 6)
        self.assertFalse(glow_families & {"Shadow construction", "Wave optics"})

    def test_clarified_lists_equal_the_clarification(self):
        self.assertEqual(self.codes("stencilBits"), ["R04-G10", "R04-G11", "R04-G12", "R04-G14", "R04-G17"])
        self.assertEqual(self.codes("instancedDraw"), sorted(rr4.CLARIFIED["instancedDraw"]))
        self.assertEqual(self.codes("depthTexture"), ["R04-G07"])
        crystal = sorted(c for gid, c in self.code.items() if gid.startswith("r04-")
                         and gid in self.table["entries"][0]["games"])
        self.assertEqual(len(crystal), 7)
        self.assertEqual(sorted(set(self.codes("instancedDraw")) - set(crystal)), ["R04-G23"])

    def test_every_round_four_game_has_the_base_entries(self):
        r04 = sorted(gid for gid in self.code if gid.startswith("r04-"))
        for feature in ("depthTarget", "additiveBlend", "fragmentHighp", "textureSize"):
            with self.subTest(feature=feature):
                self.assertEqual(sorted(g for e in self.table["entries"] if e["feature"] == feature
                                        for g in e["games"]), r04)


if __name__ == "__main__":
    unittest.main()
