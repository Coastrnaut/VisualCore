# Implementation Plan: R03-G20-03 — Time-Lock Labyrinth: procedural level compiler and authored curriculum

**Branch**: `r03-g20-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`) |
**Date**: 2026-12-26 | **Spec**: [spec.md](spec.md)

**Input**: the feature specification (specify 7f71b9f9e, clarify 52381eece, Q1 … Q12) and the committed sources at
52381eece. `TimeLockLabyrinth/`, `VisualCoreMath` and `.github/workflows/ci.yml` have no uncommitted change at plan
time; `Packages/ExperiencesRound03/Package.swift` carries another gate's uncommitted hunk (R03-G18-04's
`WavefrontWeaverSceneTests` target), which this gate never stages (the lead adds explicit paths only).

## Summary

This feature adds three game files and one generated resource to `TimeLockLabyrinthCore` and lifts two game-free
helpers into VisualCoreMath first (spec clarify Q7, Q12):

- **Lift (own install-and-commit window, before any compiler file).** L1 `CellGrid.stepImage(axis:sign:under:)` in
  `GridSymmetry+Step.swift` and L2 `ShuttleStep.starts(amplitude:standingAt:afterTicks:)` in `ShuttleStep+Starts.swift`,
  with `GridSymmetryStepTests` and `ShuttleStepStartsTests`; exactly +2 baseline declarations (6,519 → 6,521; the file
  6,520 → 6,522 lines, or the re-read count + 2 if R03-G19-04's `glyphShape` lands first); one VisualCore README
  paragraph; the seven-step reference regression in two chunks. Compiled and tested in a scratch copy at plan
  (research D1): 4 tests, 2 suites, 4,480 commuting step checks and 1,535 brute-force start checks, all passing.
- **`TimeLockLabyrinthCompiler`.** The draft in the normative draw order of spec clarify; the hidden timeline of the
  traveler alone; the placement filter; the exact timeline counter (Q10) that drives the probe, the competitor and the
  pre-check; the catcher-then-lock repair (shared `CurriculumRepair`); the walked start (`PuzzleWalk`); acceptance
  through the shared `CurriculumAcceptance` after the R03-G20-02 solver's witness and certificate; the geometry key
  over the symmetry images with L1; ideas, `compile`, `compileBand`, `compileSlot`.
- **`TimeLockLabyrinthCurriculum` (+ `+Authored`).** Manifest (id "time-lock-labyrinth", seed
  0x0000_ab1b_4f9f_3fee, 5 band shapes, 10 authored recipes), catalog, digest, decoder (D1 … D17 with P1 … P6), the
  resource `TimeLockLabyrinthCurriculum.json`.

**Planning finding (research D3): the closed start.** The level initializer refuses an escaping start
(`startSolved`), so no level exists at the hidden patterns, and none before the 1 … 3 sentinels exist. The compiler
therefore judges patterns of a recipe on its *closed level*: the recipe built at the start in which every free gate is
closed in every slot (locked gates keep their patterns). The traveler never passes a closed free gate, so that start
never escapes; `TimeLockLabyrinthRun.physicalJudge(closed, p)` and `steps(closed, p)` judge and run any patterns `p`
(the judgement takes the patterns, not the stored start). Checked on the model: 2,017 drafts and repaired recipes over
the 5 bands, every closed level valid and none escaping (research D3). Before any sentinel exists, a traveler-only
helper `travel` gives the route index per tick; tests require it equal to column 0 of `steps(closed, p)`.

## Technical Context

- **Language/Version:** Swift 6, strict concurrency; pure `Sendable` values; typed throws (plain `catch` only).
- **Primary dependencies (committed, R03-G20-01/02):** `TimeLockLabyrinthLevel.init(version:id:columns:rows:route:`
  `gateIndices:gatePatterns:loop:locked:sentinelPivots:sentinelAxes:sentinelAmplitudes:sentinelOffsets:`
  `sentinelDirections:hold:horizon:budget:certifiedImpossible:) throws(TimeLockLabyrinthError)`
  (`TimeLockLabyrinthLevel.swift:251`), `decode` (:366, canonical bytes with the trailing LF), `grid` (:384),
  `freeGates` (:403), `startPatterns` (:410), `corridor` (:428), `sentinelCell` (:439); `LabyrinthPatterns`
  (:121-153), `LabyrinthToggle` (:158); `TimeLockLabyrinthRun` `steps` (:142), `physicalJudge` (:180), `moves` (:189),
  `applied` (:202), `domainSizes` (:223), `patterns(_:values:)` (:232), `gateID` (:260), `gate(_:id:)` (:268);
  `LabyrinthJudgement` (:86); `TimeLockLabyrinthSolver.solve(_:start:budget:)` (:172), `defaultBudget` 4,000,000,
  `certificateLimit` 65,536; `TimeLockLabyrinthReplay.verify` (:84), `verifyCertificate` (:117), `actions(for:in:)`
  (:60); `TimeLockLabyrinthPuzzle` (`isBoard` :67). VisualCoreMath: `CellGrid`, `GridSymmetry`
  (`GridSymmetry.swift:15-79`), `transposedImage` (`CellGrid+Transpose.swift:30`), `ShuttleStep`
  (`ShuttleStep.swift:14-44`), `BodyContact`. VisualCoreSimulation: `SeededRandom`, `SeedDerivation`, `PuzzleWalk`,
  `CurriculumRepair`, `CurriculumAcceptance`, `CurriculumBandFiller`, `CurriculumManifestCheck`, `CurriculumText`,
  `LevelVarietyPlanner`, `PuzzleValidator`, `FairnessBudget`, `CanonicalJSON`.
- **Storage:** one bundled JSON resource (model: 34,348 bytes canonical levels; estimate under 100 KB).
- **Testing:** Swift Testing in `TimeLockLabyrinthCoreTests` (host, `sim-27.2`, `sim-26.5`) and
  `VisualCoreMathTests` (lift). Every case under 30 s on the host (measured, never asserted on CI).
- **Target platform:** iOS 26.5+ through the one app; this gate adds no app or UI code.
- **Performance goals:** see §Proof sizes and research D5, D6 (measured in Swift at plan in a scratch copy).
- **Constraints:** no new dependency, no ads/analytics/identifiers, no clock or system random, no wall-clock assert.
- **Scale:** 100 levels; 5 bands × 20; band 5 up to 2^15 = 32,768 pattern sets per level (9 levels at n = 15).

## Constitution Check (2.21.0, `.specify/memory/constitution.md:1364`)

| Principle | Check | Pre | Post |
|---|---|---|---|
| I Proven renderer only | No rendering and no GL; R03-G20-04/05 render these levels on the existing ANGLE path. | PASS | PASS |
| II App-neutral public API | L1, L2 are game-free (`CellGrid`, `ShuttleStep` terms only), `///` documented, +2 baseline lines; game API stays in `TimeLockLabyrinthCore`. | PASS | PASS |
| II-a Preserve the reference | No ProjectM type; `reference-1`, `reference-2` after the lift (CLAUDE.md rule 13). | PASS | PASS |
| III GPU lifecycle | Not applicable: pure CPU logic. | PASS | PASS |
| IV Host-testable, test-first | Each file's tests are written with it; lift tests against brute force; counterexamples 1 … 3 as tests. | PASS | PASS |
| V Implementation before devices | Simulators only; nothing waits for ImplementationLock-100. | PASS | PASS |
| VI Evidence over assertion | Certificate re-check, plain count, plain depth and `certify` on all 100; RECORD helper never pins. | PASS | PASS |
| VII Native, accessible UI | No UI in this feature. | PASS | PASS |
| VIII Public Apple APIs, privacy | `Bundle.module`, `JSONEncoder`, `JSONDecoder` only; nothing collected or sent. | PASS | PASS |
| IX Bounded untrusted input | Resource decoded with every level re-validated by `TimeLockLabyrinthLevel.decode`, D1 … D17, P1 … P6. | PASS | PASS |
| X Licensing and provenance | Levels generated by code from a fixed seed or authored recipes checked on the lead's model. | PASS | PASS |
| XI One app, stable identity | Extends `TimeLockLabyrinthCore`; no target, bundle id or scheme. | PASS | PASS |
| XII One purchase, no advertising | Unaffected; premium through the shared purchase controller. | PASS | PASS |
| XIII Code-driven visuals | Level data only; the variety record feeds code-only visuals later. | PASS | PASS |

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/GridSymmetry+Step.swift          (L1, new)
Packages/VisualCore/Sources/VisualCoreMath/ShuttleStep+Starts.swift         (L2, new)
Packages/VisualCore/Tests/VisualCoreMathTests/GridSymmetryStepTests.swift   (new)
Packages/VisualCore/Tests/VisualCoreMathTests/ShuttleStepStartsTests.swift  (new)
Packages/ExperiencesRound03/TimeLockLabyrinth/Core/TimeLockLabyrinthCompiler.swift          (new)
Packages/ExperiencesRound03/TimeLockLabyrinth/Core/TimeLockLabyrinthCurriculum.swift        (new)
Packages/ExperiencesRound03/TimeLockLabyrinth/Core/TimeLockLabyrinthCurriculum+Authored.swift (new)
Packages/ExperiencesRound03/TimeLockLabyrinth/Core/Resources/TimeLockLabyrinthCurriculum.json (generated)
Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests/TimeLockLabyrinthCompilerTests.swift    (new)
Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests/TimeLockLabyrinthCurriculumTests.swift  (new)
Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests/TimeLockLabyrinthCurriculumPinSetTests.swift (new)
Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests/TimeLockLabyrinthOracleTests.swift      (new)
Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests/TimeLockLabyrinthProbeTests.swift        (new)
Packages/ExperiencesRound03/Package.swift   (lead: resources of TimeLockLabyrinthCore)
docs/api/visualcore-public-api.txt          (lead: +2 lines)
Packages/VisualCore/README.md, README.md, docs/automatedtesting.md (lead)
```

## Order of work

1. **Lift window (lead installs; agent A drafts the four lift files in a scratch copy).** `pgrep -fl xcodebuild` and
   `pgrep -fl "swift-build|swift-test"` print no repo run; `git status --short Packages/VisualCore` empty; copy the
   four files in together; `host-vc`, `documented-api-vc`, `type-check-scan-vc`; `check_public_api.py --update`
   reviewed to exactly +2 / −0 (contract `lifts.md`); `api-lift`; README paragraph after
   `Packages/VisualCore/README.md:662-666` ("Two more (R03-G13-03)"), before "## Spatial controls" (:668);
   `host-vc-math` (whole `VisualCoreMathTests`); lift commit and push after `prepush_scan.py`; then `reference-1`,
   `reference-2` (each alone, foreground, under 540 s).
2. **Curriculum types (agent B: `TimeLockLabyrinthCurriculum.swift`; agent C: `+Authored.swift` from the model's
   authored recipes; agent D: `TimeLockLabyrinthCurriculumTests.swift` and `...PinSetTests.swift`).**
3. **Compiler (agent E: `TimeLockLabyrinthCompiler.swift`; agent F: `TimeLockLabyrinthCompilerTests.swift`; agent
   G: `TimeLockLabyrinthOracleTests.swift`; agent H: `TimeLockLabyrinthProbeTests.swift`).** The lead adds the
   resource line to `Package.swift` (contract `curriculum.md` §Package) when the first `resource-write` succeeds.
4. **Resource and pin.** `probe`, `probe-full`, `resource-write` (writes the JSON, prints `PROBE curriculum-digest`
   and the comparison with the model digest), `host-core` and `host-core-r2` agreeing on the digest under RECORD,
   `pin` (the lead writes the digest into `pinnedDigest`), `pin-set`, `host-core-r3`.
5. **Platforms, CI, docs, close.** `core-27` and `core-26` in parallel; `documented-decls`, `type-check-scan`,
   `round03-curricula`, `api-baseline`; `ci-mirror-c` (fallback §CI); script tests a, b, c alone; `docs`; `catalog`
   last; seal and record.

One writer per file. Agents never commit, push, run a run-check, or build the repository; they work in their own
scratch copy and hand over files; the lead retests every file before a tick.

## Proof sizes (measured at plan in Swift, scratch copy, host, serial; research D5)

Band 5's 20 model levels (catalog 80 … 99) decoded from the model and run through the committed solver, replay and
fixtures: solve 6,690 ms, `verifyCertificate` 6,821 ms, `plainCount` 12,198 ms, `plainNearestDepth` 17,870 ms,
`certify` 8,193 ms, `verify` about 0 ms; every level count 1, plain count 1, depth = model moves, `certify` valid.
An n = 15 level costs 3.6 … 6.0 s for all five; n = 12 about 0.5 s; n = 10 about 0.13 s.

- Two suites so each stays at most 60 s in the mirror log: `TimeLockLabyrinthCurriculumTests` keeps the uniqueness
  proof (`rangeIsUniqueAndProven`: solve, `verifyCertificate`, `verify`, counter against solver, about 13.5 s for
  band 5 serially) and `TimeLockLabyrinthOracleTests` the plain oracles (`plainOraclesAndCertifyAgree`: plain count,
  plain depth, `certify`, about 38.3 s for band 5 serially).
- Both are parameterized by `ProofRange`: bands 0 … 3 whole (one case each), band 4 (catalog band 5) in five ranges
  of four slots (0…3, 4…7, 8…11, 12…15, 16…19). Worst range 16…19 (n 12, 15, 15, 15): about 13 s for the oracle case
  and 8 s for the proof case on this host; half the 30 s limit.

## Counter against solver (research D6)

- All 100 catalog levels inside `rangeIsUniqueAndProven` (the solve is already there; the counter adds at most 125
  timeline runs per level).
- Sampled probe levels: the first 40 probe levels of each band's draft sequence (`derive(0x2003 ^ b, k)`), band 5 in
  two cases of 20. Model work sums: bands 1 … 4 at most 15,338 per 40 (band 4); band 5 283,930 (first 20) and
  308,150 (next 20), about 5.4 s and 5.9 s at the measured 19 µs per node. No model disagreement in 60 per band.

## CI (research D7)

Group c filter `ci.yml:316` already names `TimeLockLabyrinth`; no edit expected. Added host time about 52 s serial
for the proofs plus the compiler and probe cases (estimated under 15 s; measured at `probe`). Mirror: `ci-mirror-c`
with the filter copied verbatim at run time; each new suite at most 60 s, no case at 30 s. Group c was 350.204 s
(`R03-G23-02.ci-mirror-c`); R03-G18-04 and R03-G19-04 also add suites there (R03-G19-04 research D9 estimates
470 … 520 s with both). **Fallback** (spec rule, "whichever gate's mirror first passes 459 s moves its own game"):
`TimeLockLabyrinth` moves to group a (`ci.yml:296`, latest 344.125 s, `R03-G24-02.ci-mirror-a`) with a dated
comment; `ci-mirror-a` and `ci-mirror-c-r2` recorded. If group a would pass 459 s, the group-e rule of R03-G19-04
research D9 applies.

## Run-checks (exact argvs; relative paths only; `python3 scripts/migration_ledger.py run-check --gate R03-G20-03`)

| Name | Command after `--` |
|---|---|
| `baseline` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthCoreTests` |
| `host-vc` | `timeout 540 swift test --package-path Packages/VisualCore --filter 'GridSymmetryStepTests\|ShuttleStepStartsTests'` |
| `documented-api-vc` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreMath` |
| `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| `api-lift` | `python3 scripts/check_public_api.py` (after `--update`, "public declarations: 6521") |
| `host-vc-math` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreMathTests` |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` |
| `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` |
| `build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` |
| `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthProbeTests` |
| `probe-full` | `env VC_PROBE_FULL=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthProbeTests` |
| `resource-write` | `env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthProbeTests/writeCurriculum` |
| `host-core`, `-r2`, `-r3` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthCoreTests` |
| `pin` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthCurriculumTests` |
| `pin-set` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthCurriculumPinSetTests` |
| `core-27` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing TimeLockLabyrinthCoreTests --result-name r03g2003-core-27` |
| `core-26` | same with `--destination sim-26.5 --result-name r03g2003-core-26` |
| `documented-decls` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/TimeLockLabyrinth/Core` |
| `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| `round03-curricula` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter CurriculumTests` |
| `api-baseline` | `python3 scripts/check_public_api.py` (no `--update`; only the two lift lines differ from 52381eece) |
| `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter '<group c filter of ci.yml:316, verbatim>'` |
| `script-tests-a/b/c` | as R03-G19-03 tasks (unchanged argvs, `--timeout 900`), each alone |
| `docs` | `python3 scripts/validate_autocreator.py` |
| `catalog` | `python3 scripts/build_catalog.py --check` (last) |

In the table `\|` is the Markdown escape of `|`; the argv has a plain `|` inside the quotes. `run-check` options
`--timeout 540` (or 900 for script tests) precede `--`. The probe filter names the suite, so
`probe` also runs `writeCurriculum`, which returns at once without `VC_WRITE_CURRICULUM=1`.

## Probe lines (research D8)

`PROBE band <b> attempts <a> accepted 20 rejections <reason>=<count>… work <sum> max <max>` per band;
`PROBE curriculum-digest <hex>`; `PROBE curriculum-model-digest equal|differ`; `PROBE resource-bytes <n>`. CI mode:
each band compiles its first 4 generated slots through `compileSlot` (seen keys from the stored catalog) and band 5
in two cases. `VC_PROBE_FULL=1`: 1,000 attempts per band, counts only, may narrow ranges (never widen) by a spec
amendment.

## Pre-mortem

| Risk | Sign | Response |
|---|---|---|
| Swift compile of band 5 far slower than the model (G19-03 was 16×) | `probe-full` band 5 over 30 s | split `resource-write` is the only whole-catalog case; probe band 5 per slot ranges |
| Digest differs from the model's 1923e77f… | `PROBE curriculum-model-digest differ` | find the first differing entry by index; fix the Swift draw order, never the model |
| Group c over 459 s with G18-04 and G19-04 | `ci-mirror-c` > 459 s | move `TimeLockLabyrinth` to group a (dated comment) |
| A RECORD pin committed | `pin-set` fails | pin before `host-core-r3`; `pin-set` is the last test run before the close |
| Closed level refused for a draft | counter skips a candidate | allowed (reason `closed`); research D3 found none in 2,017 |
| API count off by another gate's lift | `api-lift` count ≠ 6521 | re-read the count; review the diff to exactly the two L1/L2 lines |
| CI type-check timeouts on test literals | `type-check-scan` warns | loops and typed literals only |
| Uncommitted R03-G18-04 hunk in `Package.swift` swept into a commit | `git diff --cached` shows it | stage only this gate's hunk (`git apply --cached` of a saved patch), or commit after G18-04's hunk |
| Agent swift test during a baseline | host slowdown | no agent runs `swift test` while the lead runs a host check |
