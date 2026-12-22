# Tasks: R03-G09-07 — Polar Waveglass: Onboarding, progression and accessibility

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/guide.md](contracts/guide.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G09-07 --name <check> -- <command>`, with
  relative paths only and a new name for every run.
- **Commits:** commit after each task with explicit paths and no trailers; push to `origin main` after
  `scripts/prepush_scan.py` passes. The API baseline goes with the source that adds new public declarations.
- **Order:** write the tests before the code they prove. Agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns:
    - `Packages/ExperiencesRound03/Package.swift`;
    - `Scene/WaveglassShading.swift` and `Scene/PolarWaveglassInputMap.swift`; the one `programOrder` assertion of
      `ExperienceTests/PolarWaveglassLookParityTests.swift` (0 … 10 becomes 0 … 16; research D9). The R03-G09-06
      `SceneTests/PolarWaveglassInteractionTests.swift` and `ExperienceTests/PolarWaveglassInputTests.swift` are not
      edited;
    - the API baseline under `docs/api/`, the seven adopters' package manifests, the stills under
      `docs/apps/polar-waveglass/stills-guide/`, and the pinned digests (set after two agreeing host runs);
    - the documents, every run and every commit.
  - Agent A drafts `Packages/VisualCore/Sources/VisualCoreSimulation/GuideSentences.swift` (the N1 addition only) and
    `Packages/VisualCore/Tests/VisualCoreSimulationTests/GuideSentencesTests.swift` (new cases appended).
  - Agent H drafts the seven adopters' `Core/<Game>Feedback.swift` files under `Packages/ExperiencesRound03/`
    (BesselFountain, GradientLocksmith, HarmonicArchipelago, ColorAlchemySpires, PhasePrism, RippleClockwork,
    PrismSymphony).
  - Agent B drafts `Core/PolarWaveglassProgress.swift`, `Core/PolarWaveglassTutorial.swift`,
    `Core/PolarWaveglassTutorial+Text.swift` and `Core/PolarWaveglassFeedback.swift`.
  - Agent C drafts `CoreTests/PolarWaveglassProgressTests.swift`, `CoreTests/PolarWaveglassTutorialTests.swift`,
    `CoreTests/PolarWaveglassFeedbackTests.swift` and `CoreTests/Fixtures/progress-fixtures.json`.
  - Agent D drafts `Scene/PolarWaveglassClues.swift` and `SceneTests/PolarWaveglassCluesTests.swift`.
  - Agent E drafts `SceneTests/PolarWaveglassFirstViewTests.swift`.
  - Agent F drafts `Experience/PolarWaveglassShaders.swift`, `Experience/PolarWaveglassLitDrawing.swift` and
    `Experience/PolarWaveglassGuideViews.swift`.
  - Agent G drafts `ExperienceTests/PolarWaveglassGuideTests.swift`.
  - Agents draft in `scratchpad/g0907/<letter>/`. They never build, run tests or commit.
- **Fixtures and seeds:** the R03-G09-03 curriculum (its manifest seed unchanged) and fixed JSON fixtures. The models
  read no random source, so there is no other seed. The still levels are pw-002 (at its catalog contrast setting, a
  misplaced crest), pw-022 (at its catalog contrast setting, a crossed shard) and pw-082 (four lenses, at its start);
  the portrait still is pw-082 at 390 × 844; the celebration still pw-001 at its target.
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks. No placeholder levels and no
  open-ended generation runs.
- **Paths:** `Core`, `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/PolarWaveglass/` unless a full path is given.

## Phase 1: Setup

- [X] T-R03G0907-001 Baseline: ExperiencesRound03, VisualCore and VisualCoreRendering are at R03-G09-06's last package
  commit (6aeccb6bb, whose closing checks exit 0). There is no rerun on an unchanged commit. Re-read the R03-G08-07
  lessons (variants keep base programs byte-identical; the darkening sits after the class cap; a lifted helper adopted
  at the call site keeps every sentence; the element value and tap reading stay, the new clause goes in the hint; the
  `programOrder` assertion is the lead's one edit; the fixture key is `progresses`). Expected: `git diff --quiet
  6aeccb6bb..HEAD -- Packages` exits 0 (`--name baseline`). — Verified 2026-12-22: run-check baseline exit 0 (git diff --quiet 6aeccb6bb..HEAD -- Packages)
- [X] T-R03G0907-002 (lead) `Packages/ExperiencesRound03/Package.swift`: PolarWaveglassCore gains
  `.product(name: "VisualCoreExperience", package: visualCore)` (`PuzzleTutorialText`); PolarWaveglassCoreTests gains
  `VisualCoreExperience`, `VisualCoreTestSupport` and `resources: [.copy("Fixtures")]`; PolarWaveglassScene and its
  tests gain `VisualCoreExperience`; PolarWaveglassExperience and its tests gain `VisualCoreExperience` and
  `VisualCoreSimulation` where missing. Expected: `swift build --build-tests --package-path Packages/ExperiencesRound03`
  on the host (`--name host-build`). — Verified 2026-12-22: run-check host-build exit 0 (Core gains VisualCoreExperience; CoreTests gains VisualCoreExperience, VisualCoreTestSupport and Fixtures; Scene, Experience and tests gain VisualCoreExperience, Experience VisualCoreSimulation)

## Phase 2: Foundational (shared VisualCore lift N1)

- [X] T-R03G0907-003 [P] (agent A) `GuideSentences.counted(_:_:plural:)` and its cases in `GuideSentencesTests.swift`
  per contract §N1 and research D2, with `///` docs (range, cost, determinism): `counted(1, "step")` = "1 step",
  `counted(3, "step")` = "3 steps", `counted(2, "child", plural: "children")` = "2 children", `counted(0, "turn")` =
  "0 turns", `counted(1, "turn", plural: "turnz")` = "1 turn"; the existing sentences and tests unchanged. — Verified 2026-12-22: agent A draft installed; retested in n1-host
- [X] T-R03G0907-004 (lead) Install A; run `--name n1-host` (`swift test --package-path Packages/VisualCore --filter
  GuideSentences`); update the API baseline (`scripts/check_public_api.py --update`) and run
  `scripts/check_documented_api.py` on the file (`--name api-baseline`). — Verified 2026-12-22: run-check n1-host exit 0 (3 tests); API baseline updated (+counted); api-baseline and api-documented-simulation exit 0
- [X] T-R03G0907-005 [P] (agent H) The seven adopters build the step count of their level-3 hint with
  `GuideSentences.counted` (Phase Prism's `stepCount(_:)` returns `"(" + GuideSentences.counted(steps, "step") + ")"`);
  no sentence text, case or pinned digest changes; no `== 1 ? "` count phrase is left in the seven files. — Verified 2026-12-22: agent H drafts installed (one line each, no count phrase left in the seven files); retested in adopters-core
- [X] T-R03G0907-006 (lead) Install H; run `--name adopters-host` (`swift test --package-path
  Packages/ExperiencesRound03 --filter "BesselFountain|GradientLocksmith|HarmonicArchipelago|ColorAlchemySpires|
  PhasePrism|RippleClockwork|PrismSymphony"`, chunked by bundle if it nears 540 s): every feedback, guide and PROBE
  line unchanged; rewrite the seven adopters' package manifests (`scripts/check_package_manifest.py --experience
  <id> --write` for r03-g02.ripple-clockwork, r03-g03.prism-symphony, r03-g04.harmonic-archipelago,
  r03-g05.color-alchemy-spires, r03-g06.gradient-locksmith, r03-g07.bessel-fountain and r03-g08.phase-prism; analyze
  A4) and check each (`--name manifest-<game>`). — Verified 2026-12-22: adopters-host timed out at 580 s (exit 124, every completed bundle green); chunked: run-check adopters-core exit 0 (7 Core bundles, 1,336 tests); seven manifests rewritten, manifest-<game> checks exit 0

## Phase 3: US1 — Learn by playing (P1)

**Goal**: the four-step tutorial and the idea cards. **Independent test**: a scripted action list for pw-001 and
pw-002 drives the instruction sequence.

- [X] T-R03G0907-007 [P] [US1] (agent C) `CoreTests/PolarWaveglassTutorialTests.swift` (write first):
  - the contract id is `polar-waveglass-basics`, with steps `turn`, `check`, `back` and `free`, the text keys
    `polar-waveglass.tutorial.<id>` and the US1 texts;
  - a transcript on pw-001 (an accepted dial step, a refused step (a stale tick), undo, the witness steps and a commit
    solving pw-001), then pw-002 (its solve) and acknowledge shows each instruction once and ends finished;
  - refusals, undo, redo, restart and commit advance nothing (SC-001); `event(for:)` maps `.step` to `.moved` and the
    other actions to nil;
  - `restore(step:)` works for 0 … 4, below 0 gives step 0 and above 4 finished;
  - instructions appear only on pw-001 and pw-002, and only when enabled;
  - the 8 card levels give their catalog note once, and the `twistDial` and `amplitudeDial` levels have no card. — Verified 2026-12-22: run-checks polar-host-1 (all Polar host suites pass but the 6 then unpinned digests) and polar-host-2 exit 0 (284 tests in 20 suites)
- [X] T-R03G0907-008 [P] [US1] (agent B) `Core/PolarWaveglassTutorial.swift` and
  `Core/PolarWaveglassTutorial+Text.swift` per contract and research D7 (card notes through
  `PolarProgress.cardNotes(catalogNotes:)` over `PolarCurriculum.load()`'s entries; an empty map if the load throws). — Verified 2026-12-22: run-checks polar-host-1 (all Polar host suites pass but the 6 then unpinned digests) and polar-host-2 exit 0 (284 tests in 20 suites)

## Phase 4: US2 — Choose a level (P1)

**Goal**: Polar's progress rules and list. **Independent test**: solve sequences against the rule.

- [X] T-R03G0907-009 [P] [US2] (agent C) `CoreTests/Fixtures/progress-fixtures.json` (schema 1, keys `schema`,
  `sequences`, `progresses`, `malformed`):
  - 6 solve sequences with their expected open sets (fresh; chain 1 … 5; 10 of band 1 skipping pw-020; all 100; a
    band-4 skip; unaided marks);
  - 6 valid progresses with their digests, which the lead fills in after two agreeing host runs;
  - 5 malformed inputs: `schema(2)`, `unknownLevel("pw-101")`, `duplicate`, `unaidedNotSolved` and `tutorialStep(5)`. — Verified 2026-12-22: run-checks polar-host-1 (all Polar host suites pass but the 6 then unpinned digests) and polar-host-2 exit 0 (284 tests in 20 suites)
- [X] T-R03G0907-010 [P] [US2] (agent C) `CoreTests/PolarWaveglassProgressTests.swift` (write first):
  - the rule over every prefix (SC-002);
  - the `PolarLevelRules` values ("pw-", 100, 20, 10, 4, the cards pw-021 pw-022 pw-041 pw-042 pw-061 pw-062 pw-081
    pw-082, "r3-g09.progress", "Every iris blooms"), with the cards checked against the curriculum ideas;
  - `PROBE progress-digest <hex>`, the 6 digests and the 5 refusals (SC-007);
  - the list labels ("Level 23, band 2, solved, unaided"). — Verified 2026-12-22: run-checks polar-host-1 (all Polar host suites pass but the 6 then unpinned digests) and polar-host-2 exit 0 (284 tests in 20 suites)
- [X] T-R03G0907-011 [P] [US2] (agent B) `Core/PolarWaveglassProgress.swift`: `PolarLevelRules`, `PolarProgress` and
  `PolarLevelList` per research D3. — Verified 2026-12-22: run-checks polar-host-1 (all Polar host suites pass but the 6 then unpinned digests) and polar-host-2 exit 0 (284 tests in 20 suites)

## Phase 5: US3 — Understand what happened (P1)

**Goal**: status sentences and hints. **Independent test**: one state per outcome, and hints on all 100 levels.

- [X] T-R03G0907-012 [P] [US3] (agent C) `CoreTests/PolarWaveglassFeedbackTests.swift` (write first):
  - one sentence per state (SC-003) with the exact texts of research D5: pw-001 at its catalog contrast
    (`gateMissed:0`), pw-002 at its contrast (`crestOutsideWindow:0,144`), pw-022 at its contrast
    (`shardCrossed:0,16,22`), a stray crest (the first `strayCrest` judgement found by scanning the levels in curriculum
    order and single steps from each target in control order; analyze A2), out of moves (the shared text, taking
    precedence), impossible (a level built with the public `PolarWaveglassLevel` initialisers whose gate windows no
    crest can meet, certified `.unsolvable` by the solver; analyze A3), solved; an open play with moves left gives nil;
  - hint levels 1 … 3 on pw-001, pw-041 and pw-081 name the witness's first-step variable, that step (forward or
    back), and that variable's target with its step count, in the exact words of clarification 3 (twist in degrees
    through `degrees(_:)`, "(1 step)" for one);
  - on all 100 levels from their start, making the level-2 hint's step and asking again, repeatedly, then checking,
    solves the level within its budget, and each level-3 hint equals the witness target of its variable (SC-004,
    `PROBE hint-solves 100/100`, `PROBE hint-targets 100/100`; the plan probe ran 565 solves in 2.2 s);
  - the ready, not-enough-moves, solved, impossible, undecided (a budget of 1) and unsolvable sentences;
  - a hint never names a fixed dial and never changes the fingerprint or the move count;
  - `degrees(0)` = "0°", `degrees(1)` = "15°", `degrees(23)` = "345°". — Verified 2026-12-22: run-checks polar-host-1 (all Polar host suites pass but the 6 then unpinned digests) and polar-host-2 exit 0 (284 tests in 20 suites); PROBE hint-solves 100/100, hint-targets 100/100
- [X] T-R03G0907-013 [P] [US3] (agent B) `Core/PolarWaveglassFeedback.swift` per contract and research D5, D6, D11:
  `PolarHint`, `PolarGuideFeedback` (the dispatch through `GuideHintRoute`, the step count through
  `GuideSentences.counted`, the degree words owned here). — Verified 2026-12-22: run-checks polar-host-1 (all Polar host suites pass but the 6 then unpinned digests) and polar-host-2 exit 0 (284 tests in 20 suites); degree words owned by PolarGuideFeedback.degrees

## Phase 6: US4 — Play without colour (P1)

**Goal**: bead, gate and shard clues in the lit path, the fallback notice and the spoken gate hints. **Independent
test**: the CPU twin and the greyscale stills.

- [X] T-R03G0907-014 [P] [US4] (agent D) `SceneTests/PolarWaveglassCluesTests.swift` (write first) and
  `Scene/PolarWaveglassClues.swift` per contract §Scene and research D4, D8:
  - `PolarClueSet.mark` gives circle solid, circle stripes and circle crosshatch for a held, misplaced and stray bead,
    diamond solid and diamond stripes for a holding and an open gate, hexagon dots and hexagon crosshatch for a clear
    and a crossed shard, as `SurfaceClueMark(shape:pattern:)`s; the seven are pairwise distinct; `beadCell` 0.16,
    `gateCell` 0.07, `shardCell` 0.06, `antialias` 0.08, `darkening` 0.45;
  - on pw-002, pw-022 and pw-082 at their start, contrast and target settings, two clued parts carry equal marks exactly
    when they are the same kind in the same state; every bead kind equals `WaveglassStateUniforms.beads`, every gate
    kind the record's `holds` and every shard kind its `crossed` (`PROBE pw-clue-states`);
  - `PolarComfortMapping.refusalCue`: shakeDial → shake, lockDial → lock, flashBudget → flashBudget, none → none;
  - the fallback notice is `GuideSentences.marksNeedRenderer("Iris")` ("Iris marks need the full renderer.") only with
    clues on and the fallback active;
  - `settingsLeavePlayAndProgressUnchanged`: on pw-001, pw-041 and pw-081 every `GuideSettings` resolution with every
    system flag leaves the play fingerprint, move count, status and progress bytes unchanged (FR-011). — Verified 2026-12-22: run-checks polar-host-1 (all Polar host suites pass but the 6 then unpinned digests) and polar-host-2 exit 0 (284 tests in 20 suites); PROBE pw-clue-states pairs=330, pw-settings-sweep reads=216
- [X] T-R03G0907-015 (lead) `Scene/WaveglassShading.swift`: `clueCoverage(kind:position:normal:)` (0 for a nil kind;
  `SurfaceClue.coverage` with the kind's mark, cell and `antialias` otherwise) and a `clueCoverage:` parameter of
  `linear` (default 0) darkening the linear colour by 1 − 0.45 · coverage after the class cap, before the fit and
  encode. Coverage 0 equals the existing result bit for bit, and the look digest is unchanged (`--name scene-host-1`,
  the Waveglass look and look probe tests). — Verified 2026-12-22: run-checks polar-host-1 (all Polar host suites pass but the 6 then unpinned digests) and polar-host-2 exit 0 (284 tests in 20 suites); Look and look probe suites pass, look digest 3a74d7d8… unchanged
- [X] T-R03G0907-016 [US4] (lead) `Scene/PolarWaveglassInputMap.swift`: `gateHint(_:snapshot:)` per research D11,
  passed as the gate elements' `hint:`; `degrees(_:)` forwards to `PolarGuideFeedback.degrees(_:)`; `gateValue`,
  `gateReading`, element values, labels, dial, crest and shard values, actions and key table unchanged. The R03-G09-06
  interaction suite runs unedited and its pinned interaction digest stays (`--name scene-host-2`). T-019 asserts the
  exact hints. — Verified 2026-12-22: run-checks polar-host-1 (all Polar host suites pass but the 6 then unpinned digests) and polar-host-2 exit 0 (284 tests in 20 suites); R03-G09-06 interaction suite unedited and green, interaction digest 7205d0a3…; gate hints asserted in PolarWaveglassFirstViewTests (pw-001 'Needs a crest on this spoke.', pw-002 'Lower the crest by 14.')
- [X] T-R03G0907-017 [P] [US4] (agent F) `Experience/PolarWaveglassShaders.swift` and
  `Experience/PolarWaveglassLitDrawing.swift` per research D9:
  - program classes `shardsClueProgram` 11, `gatesClueProgram` 12, `rimClueProgram` 13 (`#define PW_CLUE`),
    `shardsClueHighlightProgram` 14, `gatesClueHighlightProgram` 15 and `rimClueHighlightProgram` 16 (with
    `PW_HIGHLIGHT`), appended to `programOrder`; under `PW_CLUE` only: `#include "vc/clue3d.glsl"`, `u_clueOn`,
    `u_clueCell`, `u_clueShape`, `u_cluePattern`, the glyph from `u_beads`, `u_gates` or `u_shards` by the decoded code
    (code 0 coverage 0) and the darkening of the linear colour by 1 − 0.45 · `vc_clueSurface(…, 0.08)` after the class
    cap, before the fit and encode;
  - classes 0 … 10 unchanged after preprocessing (the R03-G09-05 and R03-G09-06 stills byte-identical);
  - `setClues(_ on:)` moves the shards, gates and rim parts into their clue class (or highlight clue class) and writes
    `SurfaceClueUniforms` per clued draw with the part's cell; `setCelebration(factor:)` clamped to 1 … 2 (non-finite
    1) scales the solved-glow uniforms; factor 1 writes the unchanged values. The lead records the exact uniforms as an
    implement amendment in plan.md. — Verified 2026-12-22: run-checks guide-27 and guide-26 exit 0 (33 tests in 4 suites each): clue parity max 1/255 over 13 grids, clue classes 11–16 drawn, clues off byte-equal, LookParity green with the one I2 edit; celebration uniforms recorded as I1

## Phase 7: US5 — Calm visuals and a full first view (P2)

- [X] T-R03G0907-018 [US5] (agent D, in `SceneTests/PolarWaveglassCluesTests.swift`):
  - Reduce Motion: the shake and lock cues give `.none`, `cameraTransition` is `.cut`, the beat is held at 0;
  - Reduce Flashing: `flashBudget` gives `.outlinedCounter(1.0)`, the lock cue keeps its 0.25 s wobble without a
    luminance change, and `GlowSetting.graph(reduceFlashing: true)` holds the flash-limit pass;
  - the reduced celebration at 60 Hz for 2 s through `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped
    (≤ 1e-9, SC-006, `PROBE pw-flash-trace`). — Verified 2026-12-22: run-checks polar-host-1 (all Polar host suites pass but the 6 then unpinned digests) and polar-host-2 exit 0 (284 tests in 20 suites); PROBE pw-flash-trace reduced maxDifference=0.0
- [X] T-R03G0907-019 [P] [US5] (agent E) `SceneTests/PolarWaveglassFirstViewTests.swift` (write first):
  - on all 100 levels at 390 × 844 and 844 × 390, every gate post, shard band and lens hub centre projects at least 22
    points inside every edge of the interaction's first view (`PROBE first-view 200/200`, SC-008, clarification 4; the
    plan probe's closest point was 52.4 points);
  - at a square view the interaction's camera equals `SphereFraming.authoredCamera(centre:radius:aspect:)` bit for bit;
  - reset view returns to the first view;
  - the gate element of pw-002 at its contrast setting has the hint "Lower the crest by d." with d = 144 − hi; pw-001
    at its contrast has the one sentence research D11 derives from its gate record (no crest, r < lo or r > hi), pinned
    after the first host run (analyze A1); a holding gate has none; the element value and `gateValue` equal the
    R03-G09-06 text. — Verified 2026-12-22: run-checks polar-host-1 (all Polar host suites pass but the 6 then unpinned digests) and polar-host-2 exit 0 (284 tests in 20 suites); PROBE first-view 200/200 (closest 52.4 pt); gate hints asserted

## Phase 8: Views and simulator evidence

- [X] T-R03G0907-020 [P] (agent F) `Experience/PolarWaveglassGuideViews.swift`: `PolarWaveglassLevelListView` =
  `LevelListView<PolarLevelRules>`, and `PolarWaveglassGuideView` = `GuidePanelView` with an internal `init()` using
  the prefix "pw" (the Prism file's shape). — Verified 2026-12-22: run-checks guide-27 and guide-26 exit 0 (33 tests in 4 suites each); PROBE guide-view cells=100 locked=99
- [X] T-R03G0907-021 (agent G) `ExperienceTests/PolarWaveglassGuideTests.swift`:
  - views: 100 cells with labels; a locked tap reports `locked(previous:)`; `PROBE guide-view`; announcements replace
    each other; the fallback note shows under the fallback with clues on;
  - clues: lit clue parity against `WaveglassShading` within 2/255 on pw-022 and pw-082 (shards, gates, rim); clues
    off byte-identical; Reduce Motion frames 0.5 s apart identical (SC-006); the reduced glow graph equals the shared
    one; `PROBE progress-digest` equals the host's;
  - stills (with `VC_WRITE_STILLS`): the clue frames of pw-002, pw-022 and pw-082, the reduced celebration end frame of
    pw-001 and the first view of pw-082 at 390 × 844, with SHA-256 in the log. — Verified 2026-12-22: run-checks guide-27 and guide-26 exit 0 (33 tests in 4 suites each); progress digests equal the host's; stills with SHA-256 in guide-26 and guide-27s
- [X] T-R03G0907-022 (lead) The `programOrder` assertion of `PolarWaveglassLookParityTests` becomes `Set(0...16)` and
  17 classes; then simulator runs of `PolarWaveglassGuideTests`, `PolarWaveglassLookParityTests`,
  `PolarWaveglassLitStillTests` and `PolarWaveglassInputTests` on sim-27.2 (`--name guide-27`) and sim-26.5 (`--name
  guide-26`). The progress digest must equal the host's; the lit and input stills are unchanged. — Verified 2026-12-22: run-checks guide-27 and guide-26 exit 0 (33 tests in 4 suites each); programOrder assertion widened (I2); 14 of 14 lit and input stills re-rendered byte-equal on both runtimes (guide-26, guide-27s)
- [X] T-R03G0907-023 (lead) Stills into `docs/apps/polar-waveglass/stills-guide/<runtime>/` with a SHA256SUMS file.
  Compare them with `scripts/compare_stills.py --dir docs/apps/polar-waveglass/stills-guide` (`--name
  stills-compare`, SC-005, SC-008). — Verified 2026-12-22: run-check stills-compare exit 0, worst 0/255 over 5 stills; SHA256SUMS ok on both runtimes
- [ ] T-R03G0907-024 [device] After ImplementationLock-100, on D1–D3, check Polar Waveglass:
  - the tutorial with VoiceOver;
  - Dynamic Type at the largest size in the level list;
  - bead, gate and shard clues with Differentiate Without Color;
  - Reduce Flashing and Reduce Motion;
  - the portrait first view on the phone.

  Evidence ids follow the device campaign's manifest. Do not update D3 from iPadOS 26.5.

## Phase 9: Polish and evidence

- [X] T-R03G0907-025 Run `--name ci-local-c` and `--name ci-local-d` (`swift test --package-path
  Packages/ExperiencesRound03` with the ci-local round-three filters a and b), the VisualCore host tests (`--name
  visualcore-tests`) and the adopter chunk again if any shared file changed since T-006. Expected: the Helix, Ripple,
  Prism Symphony, Archipelago, Spires, Locksmith, Fountain and Phase Prism digests unchanged. — Verified 2026-12-22: run-checks ci-local-a, ci-local-b, ci-local-c (CI's three round-three groups; 18 bundles, no failure) and visualcore-tests exit 0; every pinned digest suite green
- [X] T-R03G0907-026 Run `scripts/check_public_api.py` (`--name api-check`) and `scripts/check_documented_api.py` with
  its `--sources`, one folder per call (`--name api-documented-<folder>`): VisualCoreSimulation, Polar Core, Scene
  and Experience, and the seven adopters' Core folders. — Verified 2026-12-22: run-checks api-check and api-documented-{simulation,core,scene,experience} and the seven adopters' api-documented-<game>-core exit 0
- [X] T-R03G0907-027 Run the reference regression in two chunks (`--name reference-1`, `--name reference-2`), since
  VisualCore changed. — Verified 2026-12-22: run-checks reference-1 and reference-2 exit 0 (seven steps)
- [X] T-R03G0907-028 Docs:
  - `Packages/VisualCore/README.md` (`GuideSentences.counted`);
  - `docs/automatedtesting.md`;
  - `scripts/validate_docs.py` (`--name docs`). — Verified 2026-12-22: VisualCore README (GuideSentences.counted) and docs/automatedtesting.md updated; run-check docs exit 0
- [X] T-R03G0907-029 Run the script tests on their own (`--name script-tests`) and `scripts/validate_autocreator.py`
  (`--name autocreator`). — Verified 2026-12-22: run-checks script-tests (alone) and autocreator exit 0
- [ ] T-R03G0907-030 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then update the README
  R03-G09 row and totals, seal, run `scripts/build_catalog.py --check` last (`--name catalog`), record and push.

## Traceability

| Requirements | Tasks |
|---|---|
| FR-001, FR-002 (tutorial and cards) | T-007, T-008 |
| FR-003, FR-004 (opening rule, list) | T-009 … T-011, T-020 |
| FR-005 … FR-007 (sentences, hints, words) | T-012, T-013 |
| FR-008 (clues, clues off) | T-014, T-015, T-017, T-021 |
| FR-009 (gate hints) | T-016, T-019 |
| FR-010 (comfort) | T-014, T-018, T-021 |
| FR-011 (determinism, settings) | T-009, T-010, T-014 |
| FR-012 (first view, unchanged pins) | T-019, T-022, T-025 |
| Shared lift (plan N1) | T-003 … T-006, T-026 … T-028 |

Every SC-001 … SC-008 is named in the task that proves it. Coverage is 12 of 12 FRs and 8 of 8 SCs.

## Dependencies

- T-001 → T-002 → Phase 2. Agent A (T-003) comes first; T-004 installs it. H (T-005) and B's feedback (T-013) need
  A's API; T-006 installs H.
- B (T-008, T-011) and C (T-007, T-009, T-010, T-012) need T-002 only. D (T-014, T-018) needs T-002. E (T-019) needs
  T-016's names. F (T-017, T-020) needs D's `PolarClueSet`. G (T-021) needs B, D, F and T-015.
- T-016 needs T-013 (the degree words). T-022 and T-023 follow T-021. Phase 9 comes last.

## Parallel example

- **Round 1:** agents A, B, C, D and E in one message (B's feedback and E against the contract), while the lead writes
  Package.swift.
- **Round 2,** after T-004 and B's install: agents H and F (F against the contract).
- **Round 3,** after their installs: agent G; the lead writes `WaveglassShading` and the input map clause.

The lead installs, builds, runs, ticks and commits.

## Implementation strategy

1. The shared lift comes first; the seven adopters' unchanged suites are the first proof.
2. Then Polar US2 and US3 on the host.
3. Then US1.
4. Then the clues, the spoken gate hints, the comfort and the first view (US4, US5).
5. Finally, the views with the stills.

## Phase 10: Convergence

- [X] T-R03G0907-031 (lead) `ExperienceTests/PolarWaveglassGuideTests.swift`: add pw-002 at its catalog contrast
  setting (a misplaced crest) to `clueShadingMatchesTheTwin`, so the misplaced bead's clue is compared with its
  `WaveglassShading` twin within 2/255, and assert that the parity summary covers all 7 clue kinds (`kinds=7`); rerun
  the guide suite on sim-27.2 and sim-26.5 (`--name guide-27c`, `--name guide-26c`) per SC-005, FR-008 (partial) — Verified 2026-12-22: run-checks guide-27c and guide-26c exit 0; PROBE guide-clue-parity-summary grids=18 kinds=7 on both runtimes, beadMisplaced max 1/255
