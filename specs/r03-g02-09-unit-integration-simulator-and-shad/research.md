# Research: R03-G02-09 — Ripple Clockwork: Unit, integration, simulator and shader regression

**Date**: 2026-12-03 · **Spec**: [spec.md](spec.md) · **Plan**: [plan.md](plan.md)

## §0 Public APIs checked in code (read-only, 2026-12-03)

- `RippleClockworkSolver.solve(_:start:budget:)`, `defaultBudget` 1,000,000 visited nodes, `maxBudget` 100,000,000;
  results solved, trivial, unsolvable, undecided. The curriculum: 100 entries in 5 bands of 20, each with its level,
  minimal witness moves, move count and digest.
- `RippleClockworkExperienceCore` (R03-G02-08): 14 controls, `qualityTiers` 4, `setQualityTier` clamps, save,
  `watchState`.
- `ClockLookTable.standard.tiers` (4); `ClockPartClass` path, particle, node, ring, matte, sheet;
  `RippleClockworkLitDrawing` (`gpuParts`, `releaseGPU()`, memory warnings) and `RippleClockworkGeometryDrawing`.
- `RippleClockworkShaders.vertex` and `expandedFragment(partClass:)` (six classes, class order matte, sheet, path,
  node, ring, particle).
- Helix R03-G01-09: `HelixRegression`, `HelixGolden`, `HarmonicHelixGoldenFrameTests` (manifest helpers),
  `HarmonicHelixSessionTests` (transcript types, compare, write), `HarmonicHelixMemoryTests` (cycle, describe, bound)
  and `scripts/harmonic_helix_regression.py` with its script tests in `scripts/test_scripts.py`.

## D1 Shared named failure

- **Decision:** `RegressionFailure(level:part:)` in VisualCoreExperience with `text` "level <level> <part>" and
  ordering by level then part; `HelixRegressionFailure` becomes a type alias, so Helix's results and tests stay.
- **Alternatives:** a copy per game (owner ruling); placing it in VisualCoreTestSupport (shipped Core returns it).

## D2 Alteration kinds and where each is caught

| Kind | Caught by |
|---|---|
| level geometry, budget, witness move, node target, curriculum digest | `RippleRegression.check` (host) |
| save byte, kept solution | R03-G02-08 strict decode (host), reused |
| golden frame | `GoldenManifest.mismatches` against the pinned manifest (simulator) |
| shader source | `ShaderSourcePins.mismatches` on the 7 expanded sources (simulator) |

## D3 Golden set

- **Decision:** `ClockGolden.frames = GoldenFrameSet.frames(levels: rc-001, rc-021, rc-041, rc-061, rc-081, tiers: 4,
  hero: rc-100, tick: 0, size: 256)`; 21 frames at witness settings with the ripple sheet and the R03-G02-05 framing.
  `HelixGolden.frames` is built by the same function and keeps its 21 keys and order.

## D4 Manifest and regeneration

- **Decision:** `{"frames": {key: sha256}, "schema": 1}` written by `GoldenManifest.text` (sorted keys, two-space
  indent, one LF: Helix's exact text); with `VC_WRITE_GOLDENS=1` the test writes it to the source fixture next to the
  test file and fails on purpose. Problems: `missing key <k>`, `extra key <k>`, `malformed key <k> (Optional(…))`; mismatches
  `<key> tier <t>: sha256 …, pinned …` (Helix's strings).

## D5 Session

- **Decision:** clarification 3's 12 checkpoints; the input view is driven through its internal handlers as in
  `RippleClockworkInputTests`; `SessionTranscript.encoded()` uses pretty, sorted keys, unescaped slashes and one LF
  (Helix's encoder); `differences` returns Helix's messages, recorded as issues by the caller.

## D6 Quality tiers

- **Decision:** already 4 since R03-G02-08; this feature adds the tier-independence test of the digest and the
  drawing's tier look.

## D7 Memory cycles

- **Decision:** `RenderMemoryCycle.run(scene:gpuParts:framesBeforeWarning:size:)` returns named problems (no GPU
  part after frames, parts after the warning, no rebuild, a host error, parts after close, leaked objects);
  `FootprintCycles.drifts(readings:bound:)` returns the drift messages; the bound applies only with
  `RIPPLE_CLOCKWORK_MEMORY_ISOLATED=1`.

## D8 Regression commands

- **Decision:** `scripts/experience_regression.py` holds `Settings` (name, package, host filter, runtimes, simulator
  runs per part, memory suites and variable, stills folder, optional package experience) and `main(settings, argv,
  root, run)`; Helix's script keeps its module docstring, constants and `main(argv, root, run)` signature and calls
  the shared main, so `scripts/test_scripts.py`'s Helix class passes unchanged. Ripple's parts: host, sim27, sim26,
  memory, stills.
