# Implementation Plan: R03-G16-07 — Color Vaults: Onboarding, progression and accessibility

**Branch**: `r03-g16-07-onboarding-progression-and-accessib` (spec directory only; work on `main`) | **Date**:
2026-12-26 | **Spec**: [spec.md](spec.md)

Nothing in this plan is built. Numbers marked "model" come from the planning model g1607, a stand-alone
Python script kept in `.autonomy/private/lead-scripts/g1607`, and are predictions. Numbers marked "measured" come from
recorded run-checks of earlier gates.

## Summary

Color Vaults gets its tutorial, level progress, check sentences, hints, colour-independent marks and comfort layer.
The shared guide layer of R03-G02-07 … R03-G09-07 is used unchanged: `LevelProgress`, `LevelList`, `HintLadder`,
`GuideHintRoute`, `TutorialContract`, `PuzzleTutorialText`, `GuideSentences`, `GuideSettings`, `GuideComfort`,
`GuideCelebration`, `HueGlyphClue` with `vc/hueclue.glsl`, `SurfaceClueMark` with `vc/clue3d.glsl`, `LevelListView`,
`GuidePanelView` and `SphereFramer`. No file of VisualCore or VisualCoreRendering changes.

- **Core (pure):** `VaultLevelRules` with the typealiases `VaultProgress` and `VaultLevelList`; `VaultTutorial`;
  `VaultHint` and `VaultGuideFeedback` (check sentences, three hint levels, room hints).
- **Scene (pure):** `VaultClueSet` (marks, cell, darkening), `VaultComfortMapping`, a defaulted `clueCoverage:`
  argument on `VaultShading.linear` and `color`, and the room hints on the existing `ObjectControl`s.
- **Experience (iOS):** four clue programs (classes 9 … 12), `setClues(_:)` and `setCelebration(factor:)` on
  `ColorVaultsLitDrawing`, and the shared list and panel under this game's names (prefix "cv").

The first view already keeps every point inside: the smallest margin over 100 levels is 43.8 points at 390 × 844 and
110.9 points at 844 × 390 (model; the limit is 22). The feature adds the test and changes no framing.

**Start.** Agents draft at once; nothing is installed before R03-G16-06 is recorded (tasks P1). The levelled floor pool
of R03-G17-05 (`cv_pool`, `VaultShading.pool`, no new uniform) is already committed below that point (`ed4933388`).

## Technical Context

- **Language/version:** Swift 6 with strict concurrency; GLSL ES 3.00 through the existing shared shader library.
- **Dependencies** (all edges exist elsewhere in the package; no new edge inside VisualCore):

  | Target | Gains |
  |---|---|
  | `ColorVaultsCore` | `VisualCoreExperience` |
  | `ColorVaultsCoreTests` | `VisualCoreExperience`, `VisualCoreTestSupport`, `resources: [.copy("Fixtures")]` |
  | `ColorVaultsScene` | `VisualCoreExperience`, `VisualCoreSimulation` |
  | `ColorVaultsSceneTests` | `VisualCoreExperience` |
  | `ColorVaultsExperience` | `VisualCoreExperience`, `VisualCoreSimulation` |
  | `ColorVaultsExperienceTests` | `VisualCoreExperience`, `VisualCoreSimulation` |

- **Storage:** none. R03-G16-08 stores the progress.
- **Testing:** SwiftPM on the host; `scripts/xcodebuild_package.py` on iOS 27.2. iOS 26.5 is carried to X-R03-G16.
- **Performance:** a hint is one solve within the default budget of 4,000,000 nodes (largest stored search 37). The
  mark costs one shared glyph evaluation per marked fragment. No device timing before ImplementationLock-100.
- **Memory:** progress at most 1,950 bytes encoded (model, all levels solved; cap 16,384); 44 more uniform floats in
  the two targets clue programs; four more programs, compiled on first use. No mesh, texture or framebuffer.
- **XcodeGen:** unchanged. The app links this experience only at X-R03-G16.
- **Device automation:** prepared as rows of the later device campaign and disabled. VoiceOver, the largest Dynamic
  Type size, tutorial feel and every system accessibility audit wait for device testing.

## Constitution Check

| Principle | Result |
|---|---|
| I Proven renderer only | pass: variants of existing programs through the shared part drawing |
| II, II-a App-neutral API, reference | pass: no shared source changes (row 20), so the reference is untouched |
| III GPU lifecycle and threads | pass: shared part drawing owns every GL object; main actor only |
| IV Host-testable logic, test-first | pass: rules, texts, marks, cues and first views are pure and host-tested |
| V Implementation before devices | pass: host and simulator only |
| VI Evidence over assertion | pass: every claim has a run-check; model numbers are labelled predictions |
| VII Native, accessible UI | pass: marks, spoken hints, 44-point elements, Reduce Motion and Reduce Flashing |
| VIII Public Apple APIs, privacy | pass: UIKit through shared views; nothing recorded or sent |
| IX Bounded untrusted input | pass: progress decode is capped and typed; factors and coverage are clamped |
| X Licensing and provenance | pass: own text and shader code; no asset |
| XI–XII One app, one purchase, no advertising | pass: no target, listing, purchase or tracking code |
| XIII Code-driven visuals (and reuse, project rule 13) | pass: shared progression, hints, marks, views, framing |

Re-check after design: unchanged. Complexity Tracking: none.

## Project Structure (one writer per file)

`CV/` stands for `Packages/ExperiencesRound03/ColorVaults/`.

| File | New / edited | Owner | Work |
|---|---|---|---|
| `Packages/ExperiencesRound03/Package.swift` | edited | lead | the dependency table above |
| `CV/Core/ColorVaultsProgress.swift` | new | A | rules and typealiases |
| `CV/Core/ColorVaultsTutorial.swift` | new | A | contract, texts, cards, restore |
| `CV/Core/ColorVaultsTutorial+Text.swift` | new | A | `PuzzleTutorialText` conformance |
| `CV/Core/ColorVaultsFeedback.swift` | new | A | sentences, hints, room hints |
| `CV/CoreTests/ColorVaultsProgressTests.swift` | new | B | rule, fixtures, refusals |
| `CV/CoreTests/Fixtures/progress-fixtures.json` | new | B, digests lead | schema 1 fixtures |
| `CV/CoreTests/ColorVaultsTutorialTests.swift` | new | B | transcripts, cards, 10 lessons |
| `CV/CoreTests/ColorVaultsFeedbackTests.swift` | new | B | 7 sentences, hints of 100 levels, room hints |
| `CV/Scene/ColorVaultsClues.swift` | new | A | clue set, comfort mapping |
| `CV/Scene/VaultShading.swift` | edited | lead | `clueCoverage:` and the coverage twin |
| `CV/Scene/ColorVaultsInputMap.swift` | edited | lead | room `hint:` |
| `CV/SceneTests/ColorVaultsCluesTests.swift` | new | D | marks, twin, cues, notice, celebration |
| `CV/SceneTests/ColorVaultsFirstViewTests.swift` | new | D | 200 views, reset, elements |
| `CV/Experience/ColorVaultsShaders.swift` | edited | C | classes 9 … 12, `CV_CLUE`, celebration uniforms |
| `CV/Experience/ColorVaultsLitDrawing.swift` | edited | C | `setClues`, `setCelebration`, class choice |
| `CV/Experience/ColorVaultsGuideViews.swift` | new | C | list and panel names |
| `CV/ExperienceTests/ColorVaultsGuideTests.swift` | new | D | views, parity, counts, stills |
| `docs/apps/color-vaults/stills-guide/ios27/*.png`, `SHA256SUMS` | new | lead | evidence |
| `README.md`, `docs/automatedtesting.md`, spec directory | edited | lead | status, tests, ticks |

No sealed test needs an edit. The existing uniform-count and highlight tests iterate `VaultProgram.allCases` and the
fixed list 6 … 8, and `VaultProgram` keeps its six cases; no test asserts `programOrder` (searched on 2026-12-26).
`ColorVaultsGuideTests` therefore owns the counts of classes 9 … 12.

## Architecture and data flow

```text
 ColorVaultsCurriculum ─ notes ─▶ VaultTutorial ─ instruction / idea card ──────────────┐
 ColorVaultsPlay ─┬─▶ VaultGuideFeedback.sentence(for:) ────────────────────────────────┤
                  ├─▶ VaultGuideFeedback.hint(…) ◀─ GuideHintRoute ◀─ ColorVaultsSolver ─┼─▶ ColorVaultsGuideView
                  ├─▶ VaultGuideFeedback.roomHint ─▶ ColorVaultsInputMap.controls        │     (GuidePanelView "cv")
                  └─▶ solved ─▶ VaultProgress.recordSolve ─▶ VaultLevelList ─▶ ColorVaultsLevelListView
 GuideSettings + GuideSystemFlags + shell ─▶ GuideComfort ─┬─▶ VaultComfortMapping (cue, beat, notice) ┘
                                                           ├─▶ drawing.setClues(comfort.clues)
                                                           └─▶ GuideCelebration ─▶ drawing.setCelebration(factor:)
 shown setting ─▶ VaultStateUniforms (u_rooms, u_roomLit, u_targets) ─▶ clue programs 9 … 12
                                       layout(level) ─▶ u_targetRooms ─▶ classes 10 and 12 only
 VaultClueSet + HueGlyphClue / SurfaceClue (CPU) ◀═ twin, 2/255 ═▶ vc/hueclue.glsl, vc/clue3d.glsl
```

**Package graph.** `VisualCoreExperience` ◀ Core ◀ Scene ◀ Experience ▶ `VisualCoreRendering`, `VisualCoreUI` (iOS).

**Call order on a check** (the caller; the presenter from R03-G16-10):

1. `play.apply(.commit(tick:))`
2. `VaultGuideFeedback.sentence(for: play)` into the panel and the announcement
3. on a solve: `progress = progress.recordSolve(id, unaided: !ladder.aided)` and
   `tutorial.apply(.solved(id), in: VaultTutorial.contract)`
4. `GuideCelebration.glowFactor(t:reduced:)` into `setCelebration(factor:)` per frame
5. list refresh

An accepted turn sends `.moved` to the tutorial. An accepted turn, undo, redo or restart resets the hint ladder.

**Hint route.** The cost is `witness.moveCount`, the moves left `level.budget − play.moves`. `.solved`, `.trivial`,
`.unsolvable` and `.undecided` map one to one to `GuideSolveOutcome`; a thrown `VaultSolverError` is the shared
"no answer in time" route. A turn's gate number comes from `ColorVaultsField.control(_:id:)`.

## The marks: Swift and GLSL boundary

| Class | Define | Draws | Uniform vectors (without `u_mvp`; limit 44) |
|---|---|---|---|
| 0 / 6 (existing) | — / `CV_HIGHLIGHT` | vault, vault selected | 41 / 44 measured |
| 3 / 8 (existing) | — / `CV_HIGHLIGHT` | targets, targets selected | 28 / 31 measured |
| 9 | `CV_CLUE` | vault with marks | 41 (model) |
| 10 | `CV_CLUE` | targets with marks | 28 + 11 = 39 (model) |
| 11 | `CV_CLUE`, `CV_HIGHLIGHT` | selected vault with marks | 44 (model; no room left) |
| 12 | `CV_CLUE`, `CV_HIGHLIGHT` | selected targets with marks | 31 + 11 = 42 (model) |

- "Marks on" is the choice of class. Cell share 0.5, antialias 0.08 and darkening 0.45 are source constants written
  from `VaultClueSet`, so the vault programs gain no uniform.
- A beacon's program learns its room from `uniform vec4 u_targetRooms[11]` = (x, beacon centre y, z, radius), written
  once per draw from `ColorVaultsSceneCompiler.layout(level)` and `VaultClueSet.beaconCentre(_:)` (the compiler's
  `glyphLift` is internal to the Scene module). It is declared only under `CV_CLUE`.
- For a floor or beacon at centre c with radius r, the cell is s = 0.5 r and the sampled point is
  (w.x − c.x, w.y − c.y, c.z − w.z) + s ÷ 2 in each axis (R2, R3). A floor has no stored height, so c.y = 0 there.
- A lit floor uses `vc_hueClueSurface` with the hue in `u_rooms[c].w`; a hue beacon with `u_targets[t].x`; a star
  beacon uses `vc_clueSurface` with star solid while its room is dark and star crosshatch while it leaks (R5).
- The linear colour, after the class cap and the highlight, is multiplied by 1 − 0.45 · coverage, then fitted and
  encoded. A code at or past its count, a dark floor and an uncoded part keep coverage 0.
- The preprocessed text of classes 0 … 8 does not change, so frames with marks off stay byte-identical.
- `programOrder` becomes 5, 0, 9, 1, 2, 3, 10, 4, 6, 11, 7, 8, 12. A clue class holds the place of its base class.

**Celebration.** `setCelebration(factor:)` clamps to 1 … 2 (1 when not finite). Every part draw then writes `u_pool.w`
= solvedGain · f, `u_core.y` = beaconCore · f and `u_core.z` = starCore · f; all other components are the look's.
Factor 1 writes the look's bits. No uniform is added.

## Mark size and contrast (model; ruling R1)

One cell at the first view, longest × shortest screen axis, smallest over all 100 levels, in device pixels:

| View | Depth 1 floor | Depth 2 floor | Depth 3 floor | Depth 1 / 2 / 3 beacon |
|---|---|---|---|---|
| phone 390 × 844 @3 | 88.5 × 28.9 | 32.7 × 10.1 | 12.3 × 3.7 | 26.5 / 9.8 / 3.6 short axis |
| phone 844 × 390 @3 | 73.6 × 23.0 | 26.7 × 7.6 | 10.0 × 2.7 | 19.4 / 7.1 / 2.6 |
| tablet 820 × 1180 @2 | 114.9 × 36.8 | 42.1 × 12.5 | 15.8 × 4.5 | 32.4 / 11.9 / 4.4 |
| tablet 1024 × 1366 @2 | 140.8 × 44.9 | 51.5 × 15.1 | 19.3 × 5.4 | 39.2 / 14.4 / 5.3 |
| phone 390 × 844, closest, from above | 289.8 × 240.7 | 108.8 × 85.6 | 41.7 × 32.0 | 260.0 / 87.8 / 32.3 |
| phone 844 × 390, closest, from above | 133.9 × 111.2 | 50.3 × 39.6 | 19.3 × 14.8 | 120.1 / 40.6 / 14.9 |

A pattern repeats six times per cell, so telling patterns apart needs about 12 pixels on the short axis. Depth 1 reads
at the first view on every size. Depth 2 is just below on phones. Depth 3 (46 levels, 38 with a target there) reads
only after zooming in and orbiting upward. "Closest from above" is distance 1.2 r and pitch 1.2, both inside the
R03-G16-06 orbit limits. The five square stills are therefore 1,024 × 1,024 px and the portrait is 390 × 844 px (tasks
P8): at 256 px a depth-1 mark would have about 5 pixels on its short axis.

A covered pixel differs from an uncovered one by a luminance ratio of at least 1.54 : 1 in every steady state, 1.51 : 1
at the reduced celebration's end and 1.23 : 1 at the peak of the full pulse (model, before the glow pass).

## Context lifecycle and isolation

Core and Scene hold no GPU object. A clue program is built by the shared part drawing when a part first uses it, and is
dropped with the others at `releaseGPU()`, on a context loss and at teardown. `setClues` changes only the program class
of the vault and targets parts; no mesh is coded again. The views own no GL object. Truth (play, solver, progress,
hints) lives in Core and never reads the renderer; a GL failure falls back to the flat picture and changes no truth.

## Numeric stability

- Hues, turns, budgets and progress are integers; `HueStep.difference(to:)` decides raise or lower, raise on a tie.
- Codes keep the scale-16 decoding; the array index is clamped; room radii are at least 0.219, so cells are at least
  0.109 world units. A cell that is not finite and positive gives coverage 0 in the shared code.
- Room-relative coordinates are at most 4 units, so the wrap `fract(q / cell)` works on values of at most 16.
- Darkening scales by 0.55 … 1 after the cap, so it never breaks a cap.
- GPU and twin agree within 2/255. Cells within that distance of a glyph edge are covered by the antialias band.
- Reduce Motion holds the beat at 0, so two frames are identical.

## Fail-closed paths

| Failure | Result |
|---|---|
| Progress refused at decode | typed `LevelProgressError`; the caller uses `VaultProgress.fresh` |
| Locked or unknown level opened | typed `LevelOpenRefusal` with its sentence; nothing changes |
| Solver throws or runs out of budget | "No answer was found in time: try undo or restart."; play unchanged |
| Answer needs more turns than are left | the shared not-enough-moves sentence |
| Curriculum does not load | no idea cards; the tutorial still runs |
| Judgement names a chamber the readout lacks | `sentence(for:)` returns nil; the R03-G16-06 announcement stands |
| Level with a test-only clash or impossible state | its fixed sentence |
| Clue program fails to build | the drawing's flat fallback; with marks on, "Hue marks need the full renderer." |
| A part's coding failed | count 0, so no mark on that part; the other part keeps its marks |
| Celebration factor not finite | 1 |
| A first view misses 22 points | the test fails; an amendment decides, no pin is moved silently |
| A clue class exceeds 44 vectors | the count test fails; an amendment decides (a `vec3` array costs as many vectors; marks on floors only would break Q2) |

## Tests by name

| Suite | Tests | Covers |
|---|---|---|
| `ColorVaultsProgressTests` | `rulesCarryVaultValues`, `cardIDsAreTheIdeaLevels`, `openingRuleHoldsOverEveryPrefix`, `canonicalBytesAndDigests`, `malformedFixturesAreRefused`, `listShowsBandsStatesAndLastLevel`, `lockedLevelsGiveTheirReason` | SC-002, SC-007 |
| `ColorVaultsTutorialTests` | `contractHasFourStepsAndTexts`, `transcriptShowsEachInstructionOnce`, `refusalsAndControlsCompleteNothing`, `restoreLandsOnEveryStep`, `instructionsOnlyOnLevelsOneAndTwo`, `cardsShowTheCatalogNoteOnce`, `tenLessonsSolveOnlyAtTheirLastTurn` | SC-001 |
| `ColorVaultsFeedbackTests` | `sevenKindsHaveTheirSentence`, `clashClauseFollowsAnotherKind`, `outerVaultIsNamed`, `outOfMovesComesFirst`, `hintLevelsNameTheWitness`, `levelTwoHintsSolveEveryLevel`, `levelThreeNamesTheFinalHue`, `specialHints`, `hintsChangeNothing`, `roomHintsOfEveryCase` | SC-003, SC-004 |
| `ColorVaultsCluesTests` | `fourteenMarksAreDistinct`, `constantsHold`, `equalMarksExactlyWhenTheTargetHolds`, `darkFloorsCarryNoMark`, `coverageZeroIsBitEqual`, `coverageDarkensAfterTheCap`, `centreOfARoomIsTheMiddleOfAMark`, `cuesMapAndFollowComfort` (also that no setting changes the play or the progress, FR-R03G1607-011), `noticeOnlyUnderTheFallback`, `reducedCelebrationIsNeverClipped`, `solvedPreviewIsLimited`, `controlsCarryRoomHints` | SC-005, SC-006 |
| `ColorVaultsFirstViewTests` | `twoHundredFirstViewsKeepTheMargin`, `squareViewIsTheAuthoredCamera`, `resetViewReturns`, `fixtureElementsAreLargeAndOrdered` (frames through the shared `SceneElement.grown(minimum: 44, viewport:)`, as the input view grows them) | SC-008 |
| `ColorVaultsGuideTests` | `testLevelListAndPanel`, `testLargestTextWraps`, `testMarksMatchTheTwin` (12 lit floors, dark floor, 12 dim and 12 held beacons, both stars, solved floor, uncoded part; marks and colours of one previewed setting in one frame, US4 AC3), `testMarksWithHighlightMatchTheTwin`, `testCluesOffFramesAreUnchanged`, `testCluesReturnAfterRelease` (`releaseGPU()` and a new context), `testClueUniformCounts`, `testReduceMotionFramesAreEqual`, `testCelebrationFactorOneIsUnchanged` (also the clamp, a factor that is not finite, and that 1.25 brightens only the pools, held beacons and held stars in the lit picture before the glow pass), `testFallbackShowsTheNotice`, `testGuideStills` (also prints and asserts the mark contrast of SC-005) | SC-005 … SC-008 |

`equalMarksExactlyWhenTheTargetHolds` covers 576 targets (model). No test asserts a wall-clock time. Test literals use
loops, not nested closures, so CI type-checks them quickly. Test support in library targets needs
`#if DEBUG || VISUALCORE_AUTOMATION`; none is planned.

## Run-checks

Each row runs as `python3 scripts/migration_ledger.py run-check --gate R03-G16-07 --name <name> -- <argv>`, alone, from
the repository root. `<base>` is the commit that records R03-G16-06; `<export>`
is the relative path of a `git archive HEAD` export outside the documents folder (simulator test runs stall when their
bundle lies inside it), with the ANGLE frameworks cloned into it. A retry gets a new suffix. Times are predictions.

| # | Name | argv | Expected | s |
|---|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/ColorVaults Packages/VisualCore/Sources Packages/VisualCoreRendering/Sources docs/apps/color-vaults` | exit 0 | 1 |
| 2 | `api-before` | `python3 scripts/check_public_api.py` | 0 undocumented; count recorded | 1 |
| 3 | `cv-api-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/ColorVaults --baseline .build/r03g1607-cv-api-before.txt --update` | count recorded | 1 |
| 4 | `host-build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | exit 0 | 30–200 |
| 5 | `progress-host-1` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsProgressTests` | digests printed | 15–60 |
| 6 | `progress-host-2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsProgressTests` | equal digests; the lead pins them | 15–60 |
| 7 | `progress-host-3` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsProgressTests` | passes with the pins | 15–60 |
| 8 | `tutorial-host` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsTutorialTests` | exit 0 | 15–60 |
| 9 | `feedback-host` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsFeedbackTests` | exit 0 | 15–90 |
| 10 | `clues-host` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsCluesTests` | exit 0 | 15–60 |
| 11 | `firstview-host` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsFirstViewTests` | `PROBE first-view 200/200` | 15–90 |
| 12 | `earlier-progress` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter "(PrismSymphony\|ColorAlchemySpires\|BesselFountain\|HarmonicArchipelago\|PhasePrism\|PolarWaveglass\|HarmonicHelix\|RippleClockwork\|GradientLocksmith)ProgressTests"` | nine suites, digests unchanged | 15–90 |
| 13 | `host-scene-all` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsSceneTests` | 124 tests in 10 suites: the earlier scene, look and interaction suites pass | 90–420 |
| 14 | `cv-look-pin-line` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsLookTests.swift 82 82` | look pin unchanged | 1 |
| 15 | `cv-scene-pins` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsSceneTests.swift 202 206` | scene pins unchanged | 1 |
| 16 | `cv-interaction-pin` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsInteractionTests.swift 48 48` | interaction pin unchanged | 1 |
| 17 | `cv-no-vc-copy` | `git grep --no-index -L -E -e "(vec3\|float\|vec2\|vec4\|int) vc_[A-Za-z]+\(" -- Packages/ExperiencesRound03/ColorVaults/Experience/ColorVaultsShaders.swift` | file listed | 1 |
| 18 | `cv-api` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/ColorVaults --baseline .build/r03g1607-cv-api.txt --update` | row 3 plus the contracts | 1 |
| 19 | `api` | `python3 scripts/check_public_api.py` | row 2's count: delta 0 | 1 |
| 20 | `shared-unchanged` | `git diff --exit-code --stat <base> -- Packages/VisualCore Packages/VisualCoreRendering docs/api` | exit 0 (else see §Reference regression) | 1 |
| 21 | `documented-core` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/ColorVaults/Core` | 0 undocumented | 1 |
| 22 | `documented-scene` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/ColorVaults/Scene` | 0 undocumented | 1 |
| 23 | `documented-experience` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/ColorVaults/Experience` | 0 undocumented | 1 |
| 24 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression in new files | 30–300 |
| 25 | `sim-build-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` | exit 0 | 150–540 |
| 26 | `guide-sim-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing ColorVaultsExperienceTests/ColorVaultsGuideTests ColorVaultsCoreTests/ColorVaultsProgressTests --result-name r03g1607-guide-27` | marks within 2/255; counts ≤ 44; digests equal the host's; stills written | 60–300 |
| 27 | `earlier-sim-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing ColorVaultsExperienceTests/ColorVaultsLookParityTests ColorVaultsExperienceTests/ColorVaultsHighlightParityTests ColorVaultsExperienceTests/ColorVaultsInputTests ColorVaultsExperienceTests/ColorVaultsLitStillTests --result-name r03g1607-earlier-27` | earlier parity, input and lit stills unchanged (write switch off) | 60–400 |
| 28 | `stills-copy-equal` | `python3 scripts/compare_stills.py --a docs/apps/color-vaults/stills-guide/ios27 --b <export>/docs/apps/color-vaults/stills-guide/ios27 --ids cv-001-past-clues cv-042-leak-clues cv-081-start-clues cv-001-celebration-reduced cv-081-portrait cv-081-close-clues --limit 0` | 6 stills, difference 0, the line `SHA256SUMS: ok` | 20–60 |
| 29 | `earlier-stills` | `git diff --exit-code --stat <base> -- docs/apps/color-vaults/stills docs/apps/color-vaults/stills-lit docs/apps/color-vaults/stills-input` | exit 0 | 1 |
| 30 | `ci-mirror-f` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaults` | at most 459 s | 110–180 |
| 31 | `docs` | `python3 scripts/validate_docs.py` | exit 0 | 2 |
| 32 | `script-tests-a` | `python3 scripts/test_scripts.py -k __main__.[A-L]*` | OK (`--timeout 900`) | 45–70 |
| 33 | `script-tests-b` | `python3 scripts/test_scripts.py -k __main__.[M-Z]*` | OK (`--timeout 900`) | 20–40 |
| 34 | `script-tests-c` | `python3 scripts/test_scripts.py -k tool_tests_*` | OK (`--timeout 900`) | 320–380 |
| 35 | `autocreator` | `python3 scripts/validate_autocreator.py` | exit 0 | 2 |
| 36 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | green, or the read is deferred and stated | 5 |
| 37 | `catalog` | `python3 scripts/build_catalog.py --check` | exit 0, last | 2 |

**What an exit code does not prove.**

- A test filter that matches nothing exits 0. Rows 5 to 13, 26, 27 and 30 count only when the log names the suites and
  the numbers of tests: progress 7, tutorial 7, feedback 10, clues 12, first view 4, guide 11; row 12 names nine suites.
  Row 13: 125 tests in 10 suites (109 before). Row 27: 35 tests (look parity 6, highlight parity 5, input 11, lit
  stills 13). Row 30: 185 core tests in 13 suites and 125 scene tests in 10 (161 and 109 before). These figures hold
  the three tests that the converge round of R03-G16-06 added (one scene, two input).
- Row 13 took 298 s for the 108 earlier tests in its last recorded run. If it nears 540 s it is split by suite into new
  names; no test is shortened.
- In row 12 the table writes `\|` for a plain `|`. The argv carries `|`, or the filter matches nothing.
- Row 7 proves the pins only when no expected digest is still a placeholder; its commit is later than rows 5 and 6.
- Rows 21 to 23 check that the VisualCore names the sources use are documented. That the game's own declarations have
  `///` docs is shown by "0 undocumented" of row 18.
- Rows 3 and 18 write a baseline and exit 0 whatever was added. The lead compares the two files with the contracts.
- Row 24 exits 0 with warnings; its log must hold no slow-expression warning for a new file. It
  builds for macOS, where the iOS-only files (shaders, lit drawing, guide views, guide tests) compile empty, so for them
  only row 25 and CI say anything. Row 36 only lists runs.
- The patterns of rows 32 to 34 are quoted in the shell, which otherwise expands them.
- Rows 1, 19 and 20 assume that no other gate changes shared files after `<base>`. If one does, its commits are named in
  the evidence, `git log --stat` shows that no commit of this gate touches a shared file, and row 20 gets a later base.

Row 26 alone gets the still-writing switch, set in the shell only and never in the recorded argv. No other command runs
while rows 32 to 34 do, since their guard fails when the migration folder changes.

**Reference regression.** Not planned: no shared source changes, and row 20 proves it. If converge moves a piece into
VisualCore, the API baseline and the seven-step regression in two chunks are added.

**Package manifest.** Color Vaults has none yet (it arrives at R03-G16-10), and no packaged game is edited.

## CI effect

Color Vaults is alone in group f: `ci-mirror-f` took 94 s today (measured). The new host suites add an estimated 15 to
85 s. The warning line is 432 s and the move line 459 s, so `ci.yml` does not change.

## Public API delta

| Surface | Delta |
|---|---|
| VisualCore, VisualCoreRendering | 0 |
| `ColorVaultsCore` | [contracts/core.md](contracts/core.md) |
| `ColorVaultsScene` | [contracts/scene.md](contracts/scene.md); two functions gain one defaulted argument |
| `ColorVaultsExperience` | [contracts/experience.md](contracts/experience.md) |

## Implementation split and order

1. Lead: confirm `<base>`, run rows 1 to 3, edit `Package.swift`, commit (row 4).
2. Four agents draft in parallel along their chains (tasks §Ownership): A the Core sources and the clue set, B the Core
   tests and the fixture, C the three Experience files, D the Scene and Experience tests. No agent writes both a source
   file and its test.
3. The lead drafts `VaultShading` once A's clue set exists, and `ColorVaultsInputMap` once A's room hint exists.
4. Lead: install Core, then Scene, then Experience, each with its commit; run rows 5 to 24, pin digests after two equal
   runs, commit.
5. Lead: export, rows 25 to 29, look at the six stills in greyscale, commit.
6. Lead: rows 30 to 37, converge, documents, record.

Agents draft in isolated copies. They do not build, commit or touch another owner's file.

## Pre-mortem: Chromatic logic visual complexity

Six months on, a player who cannot tell hues apart gives up on cv-081. Nine rooms are nested three deep. The room she
must match is a few points across, its mark is a grey smear, its beacon hangs in front of the next floor, and a glowing
tube ends in the middle of the glyph.

- **Why it could happen:** the cell shrinks with the room, by 0.38 per level of nesting, and the first view is flat
  (pitch 0.35), which squeezes every mark to about a third of its width.
- **What limits it:** the mark lies in the middle of the room and of the beacon (R2), upright with its beacon (R3); the
  floor repeats it about ten times, so a child room or tube hides only some; the player can zoom and look from above,
  where the smallest mark has 32 pixels on an upright phone; the element's value, its hint and the check sentence say
  the same thing in words.
- **Early warning:** the greyscale of `cv-081-start-clues` and `cv-081-close-clues`. If the close still cannot be read,
  the gate does not close; R1's alternative is then taken.
- **Second failure:** the solved glow washes the marks out. The model leaves 1.23 : 1 at the pulse's peak for a
  fraction of a second; bloom is not modelled. The reduced celebration still is the check.

## Carry-forwards

- To R03-G16-08: storing the progress. To R03-G16-10: page, reading order, announcements, package manifest.
- To R03-G16-10 also (CHK014, FR-R03G1607-009): the panel shows the selected part's label and value as text, for a
  sighted player who cannot pinch or orbit; and a legend for the fills (solid one, stripes two, dots three).
- To R03-G16-10 also: the hint ladder's reset (FR-006), and the panel after a check. The R03-G16-06 commit text is an
  announcement; `PuzzleGuideText.feedback` puts a message before the status, so as a message it would hide the check
  sentence and its clash clause. The panel shows the check sentence, and a check is not spoken twice.
- To X-R03-G16: iOS 26.5 pass, its stills (at most 2/255 apart), registration.
- To device testing: VoiceOver, Switch Control, largest Dynamic Type, legibility at arm's length, system audits.

## Rulings of the lead (2026-12-26: R1 … R8 accepted as recommended)

- **R1 — Depth-3 marks cannot be read at the first view** (Clarifications Q3 asked the plan to probe this). The short
  axis is 3.7 pixels on an upright phone and needs about 12. *Recommended:* keep the half-radius cell, accept zoom plus
  words for deep rooms, and add a sixth still, `cv-081-close-clues` (closest, from above); SC-008 then says six stills.
  *Alternative:* a floor cell of 1.0 r for rooms of radius below 1 (a source constant). It doubles depth 2 to 20 pixels
  and depth 3 only to 7, hides more of a mark behind child rooms, and cannot help the beacon, which is 0.6 r wide.
- **R2 — A cell measured from the room's centre puts a corner there**, so a beacon would show four quarter marks.
  *Recommended:* shift by half a cell. Q3's wording gets this one-line note.
- **R3 — The floor's triangle would point the other way from the triangle beacon** (the shared glyph's "up" is +z, the
  beacon outline's is −z), and a reversed triangle is clipped by the beacon's edges. *Recommended:* sample −z.
- **R4 — "Chambers 0 and 1 also clash." on the very first level.** A check of cv-001 at its start gives it, since the
  room shows the outer vault's hue 3. The first clashing wall touches chamber 0 at the start of 8 levels and one turn
  past the answer on 13. Every element calls chamber 0 "Outer vault". *Recommended:* in the two new sentences,
  "The outer vault and chamber 1 also clash." and "The outer vault and chamber 2 are both lit <hue name>: neighbours
  may not match."; the R03-G16-06 readings stay as they are.
- **R5 — The two star marks are not named in the spec.** *Recommended:* star solid while dark, star crosshatch while
  leaking. Both differ from all 12 hue marks.
- **R6 — A beacon part includes its small marker balls, and floors have thin sides.** *Recommended:* let both take
  coverage like the rest; no code tells them apart, and their area is small.
- **R7 — "Never clipped" and the solved preview.** SC-006 holds for the celebration ramp (largest step 0.00417 against
  0.005 allowed per frame). A preview that crosses the answer changes the pools in one frame, and the limiter then does
  clip, which is its purpose. *Recommended:* SC-006 stays for the celebration; `solvedPreviewIsLimited` asserts that
  the displayed mean moves at most 0.3 per second.
- **R8 — The beacon program's room data costs 11 vectors.** *Recommended:* accept `u_targetRooms[11]`, 39 and 42 of 44.
