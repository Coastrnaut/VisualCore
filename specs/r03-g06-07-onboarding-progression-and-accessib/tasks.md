# Tasks: R03-G06-07 — Gradient Locksmith: Onboarding, progression and accessibility

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/guide.md](contracts/guide.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G06-07 --name <check> -- <command>`, with
  relative paths only and a new name for every run.
- **Commits:** commit after each task with explicit paths and no trailers; push to `origin main` after
  `scripts/prepush_scan.py` passes. The API baseline goes with the source that adds new public declarations.
- **Order:** write the tests before the code they prove. Agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns:
    - `Packages/ExperiencesRound03/Package.swift`;
    - `Scene/LockShading.swift`, `Scene/GradientLocksmithInputMap.swift`, and the wheel value reference in
      `SceneTests/GradientLocksmithInteractionTests.swift`;
    - the API baselines under `docs/api/`, the five adopters' package manifests, the stills under
      `docs/apps/gradient-locksmith/stills-guide/`, and the pinned digests (set after two agreeing host runs);
    - the documents, every run and every commit.
  - Agent A drafts `Packages/VisualCore/Sources/VisualCoreSimulation/GuideHintRoute.swift`,
    `Packages/VisualCore/Sources/VisualCoreSimulation/LevelProgress+CardNotes.swift`,
    `Packages/VisualCore/Tests/VisualCoreSimulationTests/GuideHintRouteTests.swift` and
    `Packages/VisualCore/Tests/VisualCoreSimulationTests/LevelProgressCardNotesTests.swift`.
  - Agent H1 drafts the `Core/*Feedback.swift` and `Core/*Tutorial.swift` of Harmonic Helix, Ripple Clockwork and
    Prism Symphony; agent H2 those of Harmonic Archipelago and Color Alchemy Spires (both under
    `Packages/ExperiencesRound03/<Game>/Core/`).
  - Agent B drafts `Core/GradientLocksmithProgress.swift`, `Core/GradientLocksmithTutorial.swift` and
    `Core/GradientLocksmithFeedback.swift`.
  - Agent C drafts `CoreTests/GradientLocksmithProgressTests.swift`, `CoreTests/GradientLocksmithTutorialTests.swift`,
    `CoreTests/GradientLocksmithFeedbackTests.swift` and `CoreTests/Fixtures/progress-fixtures.json`.
  - Agent D drafts `Scene/GradientLocksmithClues.swift` and `SceneTests/GradientLocksmithCluesTests.swift`.
  - Agent E drafts `SceneTests/GradientLocksmithFirstViewTests.swift`.
  - Agent F drafts `Experience/GradientLocksmithShaders.swift`, `Experience/GradientLocksmithLitDrawing.swift` and
    `Experience/GradientLocksmithGuideViews.swift`.
  - Agent G drafts `ExperienceTests/GradientLocksmithGuideTests.swift`.
  - Agents draft in `scratchpad/g0607/<letter>/`. They never build, run tests or commit.
- **Fixtures and seeds:** the R03-G06-03 curriculum (its manifest seed, unchanged) and fixed JSON fixtures. The models
  read no random source, so there is no other seed. The still levels are gl-021 (two free wheels), gl-061 (a fixed
  ring and a geared wheel) and gl-081 (the big lock); the portrait still is gl-082 at 390 × 844; the celebration
  still gl-001.
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks. No placeholder levels and no
  open-ended generation runs.
- **Paths:** `Core`, `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/GradientLocksmith/` unless a full path is given.

## Phase 1: Setup

- [X] T-R03G0607-001 Baseline: ExperiencesRound03, VisualCore and VisualCoreRendering are at R03-G06-06's record
  (9c98c6ed7; the packages last changed at b06719bb7, whose closing checks exit 0). There is no rerun on an unchanged
  commit. Re-read the R03-G05-07 lessons (variants keep base programs byte-identical; converge lifted tutorial,
  sentence and notice bodies). Expected: `git diff 9c98c6ed7..HEAD -- Packages` is empty. — Verified 2026-12-06: git diff 9c98c6ed7..HEAD -- Packages is empty (no package change since R03-G06-06's record).
- [X] T-R03G0607-002 (lead) `Packages/ExperiencesRound03/Package.swift`: GradientLocksmithScene, its tests and the
  experience tests gain `.product(name: "VisualCoreExperience", package: visualCore)`; GradientLocksmithScene and
  the experience tests also `VisualCoreSimulation` (the clue notice's `GuideSentences`; the progress digest);
  GradientLocksmithCoreTests gains `resources: [.copy("Fixtures")]`.
  Expected: `swift build --build-tests --package-path Packages/ExperiencesRound03` on the host (`--name host-build`). — Verified 2026-12-06: Scene gains VisualCoreExperience and VisualCoreSimulation, Scene tests VisualCoreExperience, experience tests both, CoreTests Fixtures; host-build exit 0 (.autonomy/migration/checks/R03-G06-07.host-build.json).

## Phase 2: Foundational (shared VisualCore lifts)

- [X] T-R03G0607-003 [P] (agent A) `GuideHintRoute.swift` and `GuideHintRouteTests.swift` per contract §L1 and
  research D2, with `///` docs (range, cost, determinism). Tests: ladder level 0 and −1 give `.none` without calling
  `solve`; an ended play gives `.solvedAlready` or `.failed(f)` without calling `solve`; a throwing `solve` gives
  `.undecided`; `undecided`, `unsolvable` and `trivial` map to their routes; `solved(w)` gives `.notEnoughMoves` when
  `cost(w) > movesLeft` (and not when equal); the witness level is 1, 2, 3, 3 for ladder levels 1, 2, 3, 7; `solve` is
  called exactly once otherwise. — Verified 2026-12-06: agent A GuideHintRoute + 5 route tests installed; lifts-host exit 0 (9 tests in 2 suites).
- [X] T-R03G0607-004 [P] (agent A) `LevelProgress+CardNotes.swift` and `LevelProgressCardNotesTests.swift` per contract
  §L2, with a test rules type: keys are exactly the card ids whose index exists and whose note is not nil; a short
  catalog drops the cards past its end; an empty catalog gives `[:]`; values are the notes at `number(of:) − 1`. — Verified 2026-12-06: agent A LevelProgress.cardNotes + 4 tests installed; lifts-host exit 0.
- [X] T-R03G0607-005 (lead) Install A; run `--name lifts-host` (`swift test --package-path Packages/VisualCore
  --filter "GuideHintRoute|LevelProgressCardNotes"`); update the API baseline (`scripts/check_public_api.py --update`)
  and run `scripts/check_documented_api.py` on the two files (`--name api-baseline`). — Verified 2026-12-06: lifts-host exit 0; API baseline updated (6133 declarations, 0 undocumented); api-baseline exit 0; api-documented-lifts exit 0.
- [X] T-R03G0607-006 [P] (agent H1) Harmonic Helix, Ripple Clockwork and Prism Symphony: each `hint` function routes
  through `GuideHintRoute.route` (Helix with `max(level, 1)` and its change count as the cost; Ripple and Prism with
  their `answerCost`) and maps the route onto its own hint enum with the same cases as before; each `witnessHint`
  keeps its body after the cost check; each `cardNotes` is `<Game>Progress.cardNotes(catalogNotes:)` over its
  curriculum's notes. No public signature, case or sentence changes. — Verified 2026-12-06: agent H1: Helix, Ripple, Prism hint dispatch through GuideHintRoute, card notes through LevelProgress.cardNotes; adopters-a exit 0 (103+156, 117+171, 92+122 tests), no public change.
- [X] T-R03G0607-007 [P] (agent H2) Harmonic Archipelago and Color Alchemy Spires: the same delegation as T-006. — Verified 2026-12-06: agent H2: Archipelago and Spires through the same lifts; adopters-b exit 0 (120+186, 134+195 tests), no public change.
- [X] T-R03G0607-008 (lead) Install H1 and H2; run `--name adopters-a` (`--filter
  "HarmonicHelix|RippleClockwork|PrismSymphony"`) and `--name adopters-b` (`--filter
  "HarmonicArchipelago|ColorAlchemySpires"`): every feedback, tutorial and progress suite unchanged, every PROBE
  unchanged; rewrite the five package manifests (`scripts/check_package_manifest.py --experience <id> --write`) and
  run the copy detector over the five guide layers (no logic body of eight lines or more shared). — Verified 2026-12-06: adopters-a and adopters-b exit 0; five package manifests rewritten, manifest-<game> checks exit 0; copy detector: card-notes loaders and hint dispatch gone; what remains are one-line case-mapping tables (status to GuidePlayEnd, route to hint enum, hint to sentence), shapes per research D2.

## Phase 3: US1 — Learn by playing (P1)

**Goal**: the four-step tutorial and the idea cards. **Independent test**: a scripted action list for gl-001 and
gl-002 drives the instruction sequence.

- [X] T-R03G0607-009 [P] [US1] (agent C) `CoreTests/GradientLocksmithTutorialTests.swift` (write first):
  - the contract id is `gradient-locksmith-basics`, with steps `turn`, `check`, `back` and `free` and the US1 texts;
  - a transcript (accepted turn, refused turn of the fixed core (`fixedWheel`), undo, commit solving gl-001, a solve of
    gl-002, acknowledge) shows each instruction once and ends finished;
  - refusals, undo, redo, restart and commit advance nothing (SC-001);
  - `restore(step:)` works for 0 … 4;
  - instructions appear only on gl-001 and gl-002, and only when enabled;
  - the 8 card levels give their catalog note once, and the `onePin` and `turnBack` levels have no card. — Verified 2026-12-06: agent C; core-host-2 exit 0 (174 tests in 13 suites), GradientLocksmithTutorialTests pass.
- [X] T-R03G0607-010 [P] [US1] (agent B) `Core/GradientLocksmithTutorial.swift` per contract and research D7 (card
  notes through L2). — Verified 2026-12-06: agent B LockTutorial (card notes through L2); core-host-2 exit 0.

## Phase 4: US2 — Choose a level (P1)

**Goal**: Locksmith's progress rules and list. **Independent test**: solve sequences against the rule.

- [X] T-R03G0607-011 [P] [US2] (agent C) `CoreTests/Fixtures/progress-fixtures.json` (schema 1, the Spires form):
  - 6 solve sequences with their expected open sets (fresh; chain 1 … 5; 10 of band 1 skipping gl-020; all 100; a
    band-4 skip; unaided marks);
  - 6 valid progresses with their digests, which the lead fills in after two agreeing host runs;
  - 5 malformed inputs: `schema(2)`, `unknownLevel("gl-101")`, `duplicate`, `unaidedNotSolved` and `tutorialStep(5)`. — Verified 2026-12-06: agent C fixture; 6 digests pinned after the host run equalled an independent Python SHA-256 and a second host run (core-host-2) passed; combined PROBE progress-digest 475284a73728544662b50ff413fdee955c07613d1ba6768080313234b093e6e6.
- [X] T-R03G0607-012 [P] [US2] (agent C) `CoreTests/GradientLocksmithProgressTests.swift` (write first):
  - the rule over every prefix (SC-002);
  - the `LockLevelRules` values ("gl-", 100, 20, 10, 4, the cards gl-021 gl-022 gl-041 gl-042 gl-061 gl-062 gl-081
    gl-082, "r3-g06.progress", "Every lock is open"), with the cards checked against the curriculum ideas;
  - `PROBE progress-digest <hex>`, the 6 digests and the 5 refusals (SC-007);
  - the list labels ("Level 23, band 2, solved, unaided"). — Verified 2026-12-06: agent C; core-host-2 exit 0, GradientLocksmithProgressTests pass with pinned digests and 5 refusals.
- [X] T-R03G0607-013 [P] [US2] (agent B) `Core/GradientLocksmithProgress.swift`: `LockLevelRules`, `LockProgress` and
  `LockLevelList` per research D3. — Verified 2026-12-06: agent B LockLevelRules, LockProgress, LockLevelList; core-host-2 exit 0.

## Phase 5: US3 — Understand what happened (P1)

**Goal**: status sentences and hints. **Independent test**: one state per outcome, and hints on all 100 levels.

- [X] T-R03G0607-014 [P] [US3] (agent C) `CoreTests/GradientLocksmithFeedbackTests.swift` (write first):
  - 5 of 5 sentences from constructed states (SC-003) with the exact US3 texts (pin unmet with the pin, demanded hue,
    outer wheel, shown hue and spoke; conflict with both wheels, the hue and the spoke; solved; the shared out-of-moves
    text; impossible), hues by `HueStep.name`; `playing` gives nil;
  - hint levels 1 … 3 on gl-001, gl-041 and gl-081 name the witness's first-turn wheel, that turn ("forward" or
    "back"), and that wheel's target sector of S with its turn count (clarification 2);
  - on all 100 levels from their start, making the level-2 hint's turn and asking again, repeatedly, then checking,
    solves the level within its budget, and each level-3 hint equals the witness target of its wheel (SC-004, `PROBE
    hint-solves 100/100`, `PROBE hint-targets 100/100`);
  - the ready, not-enough-moves, solved, failed and undecided sentences;
  - a hint never names a fixed or geared wheel and never changes the fingerprint or the move count. — Verified 2026-12-06: agent C; core-host-2 exit 0, PROBE hint-solves 100/100, PROBE hint-targets 100/100.
- [X] T-R03G0607-015 [P] [US3] (agent B) `Core/GradientLocksmithFeedback.swift` per contract and research D5, D6 (the
  dispatch through L1). — Verified 2026-12-06: agent B LockGuideFeedback/LockHint via GuideHintRoute; core-host-2 exit 0.

## Phase 6: US4 — Play without colour (P1)

**Goal**: hue clues in the lit path, the fallback notice and the spoken clashes. **Independent test**: the CPU twin and
the greyscale stills.

- [X] T-R03G0607-016 [P] [US4] (agent D) `SceneTests/GradientLocksmithCluesTests.swift` (write first) and
  `Scene/GradientLocksmithClues.swift` per contract §Scene and research D4, D8:
  - `LockClueSet.clue(hue:)` equals `HueGlyphClue(step:)` for 0 … 11 and is nil outside; the 12 clues are distinct
    and none is crosshatched; `blockCell` 0.16, `pegCell` 0.14, `antialias` 0.08, `darkening` 0.45; `carriesClue`
    true only for glass, ring and dim; `cell(for:)` 0.16 for glass, 0.14 for ring and dim, else nil;
  - on gl-021, gl-061 and gl-081 at their start and target offsets, two clued parts (blocks by spoke hue, pegs by
    demanded hue) carry equal clues exactly when they carry the same hue, and each pin holds exactly when its peg's
    clue equals the outer block's clue at its spoke (`PROBE gl-clue-hues`);
  - `LockComfortMapping.refusalCue`: shakeWheel → shake, lockWheel → lock, showDriver → none, flashBudget →
    flashBudget, none → none;
  - the fallback notice is "Hue marks need the full renderer." only with clues on and the fallback active;
  - `settingsLeavePlayAndProgressUnchanged`: on gl-001, gl-041 and gl-081 every `GuideSettings` resolution with every
    system flag leaves the play fingerprint, move count, status and progress bytes unchanged (FR-011). — Verified 2026-12-06: agent D LockClueSet, LockComfortMapping and tests; scene-host exit 0 (91 tests in 7 suites), PROBE gl-clue-hues pairs=12092 equal=840 pins=22, PROBE gl-settings-sweep reads=216.
- [X] T-R03G0607-017 (lead) `Scene/LockShading.swift`: `clueCoverage(_:position:normal:hue:)` (0 for a class without a
  clue, `HueGlyphClue.coverage` with `LockClueSet.cell(for:)` and `antialias` otherwise) and a `clueCoverage:`
  parameter of `linear` and `color` (default 0) darkening the linear colour by 1 − 0.45 · coverage before the cap,
  fit and encode. Coverage 0 equals the existing result bit for bit, and the look digest is unchanged (`--name
  scene-host`, the Locksmith look and look probe tests). — Verified 2026-12-06: lead: clueCoverage and clueCoverage: overloads of linear/color (a separate overload as in Spires, so the plain path is untouched and coverage 0 is bit-equal; darkening after the class cap, before the fit, as the GPU); scene-host exit 0 with the look tests and look probe unchanged.
- [X] T-R03G0607-018 [US4] (lead) `Scene/GradientLocksmithInputMap.swift`: `clashes(_:level:offsets:)` and the wheel
  value's clause "same hue as wheel k at spoke q" / "at spokes q1, q2" per clashing neighbour in wheel order, from
  `GradientLocksmithLock.judge(...).conflicts` (clarification 5, research D11); labels, pin values, actions and key
  table unchanged. The lead adds the same clause, computed independently from `GradientLocksmithLock.shown`, to the
  wheel value reference in `SceneTests/GradientLocksmithInteractionTests.swift`; the pinned interaction digest stays
  (`--name scene-host`). — Verified 2026-12-06: lead: GradientLocksmithInputMap.clashes and the wheel value clause; independent reference added in GradientLocksmithInteractionTests; scene-host exit 0, interaction digest unchanged.
- [X] T-R03G0607-019 [P] [US4] (agent F) `Experience/GradientLocksmithShaders.swift` and
  `Experience/GradientLocksmithLitDrawing.swift` per research D9:
  - program classes `wheelClueProgram` 8, `pinsClueProgram` 9 (`#define LOCK_CLUE`), `wheelHighlightClueProgram` 10
    and `pinsHighlightClueProgram` 11 (with `LOCK_HIGHLIGHT`), added to `programOrder`; under `LOCK_CLUE` only:
    `#include "vc/hueclue.glsl"`, the six `HueClueUniforms` uniforms and the darkening of the linear colour by
    1 − u_clueDark · `vc_hueClueSurface(…, float(hue), u_clueAA)` before the cap, fit and encode, the hue being the
    block's spoke hue (codes 1 … 12; code 0 coverage 0) or the pin's demanded hue (|u_pins[p]| − 1);
  - classes 0 … 7 unchanged after preprocessing (the R03-G06-05 and R03-G06-06 stills byte-identical);
  - `setClues(_ on:)` moves every wheel and the pins part into its clue class (or highlight clue class) and writes
    `HueClueUniforms.write` on every clue draw (cell 0.16 wheels, 0.14 pins); `setCelebration(factor:)` clamped to
    1 … 2 (non-finite 1) writes `u_core` = (pegCore × factor, hubCore × factor, beltCore); factor 1 writes the
    unchanged value. — Verified 2026-12-06: agent F clue programs 8-11 and setClues/setCelebration; guide-27b and guide-26 exit 0: clue parity max 1/255 on blocks, rings and dim pegs (handle 0), clues off byte-identical, R03-G06-05 lit and R03-G06-06 input stills unchanged.

## Phase 7: US5 — Calm visuals and a full first view (P2)

- [X] T-R03G0607-020 [US5] (agent D, in `SceneTests/GradientLocksmithCluesTests.swift`):
  - Reduce Motion: the shake and lock cues give `.none`, `cameraTransition` is `.cut`, the beat is held at 0;
  - Reduce Flashing: `flashBudget` gives `.outlinedCounter(1.0)`, and `GlowSetting.graph(reduceFlashing: true)` holds
    the flash-limit pass;
  - the reduced celebration at 60 Hz for 2 s through `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped
    (≤ 1e-9, SC-006, `PROBE gl-flash-trace`). — Verified 2026-12-06: agent D; scene-host exit 0, PROBE gl-flash-trace reduced maxDifference=0.0 over 121 frames.
- [X] T-R03G0607-021 [P] [US5] (agent E) `SceneTests/GradientLocksmithFirstViewTests.swift` (write first):
  - on all 100 levels at 390 × 844 and 844 × 390, the top-face centre of every glass block and the top of every peg
    head projects at least 22 points inside every edge of the interaction's first view (`PROBE first-view 200/200`,
    SC-008, clarification 4);
  - at a square view the interaction's camera equals `SphereFraming.authoredCamera(centre:radius:)` bit for bit;
  - reset view returns to the first view;
  - the wheel values of a constructed clash on gl-021 carry the clause with the exact words of clarification 5, and a
    lock without clashes carries none. — Verified 2026-12-06: agent E; scene-host exit 0, PROBE first-view 200/200.

## Phase 8: Views and simulator evidence

- [X] T-R03G0607-022 [P] (agent F) `Experience/GradientLocksmithGuideViews.swift`: `GradientLocksmithLevelListView` =
  `LevelListView<LockLevelRules>`, and `GradientLocksmithGuideView` = `GuidePanelView` with an internal `init()` using
  the prefix "gl" (the Spires file's shape). — Verified 2026-12-06: agent F GradientLocksmithGuideViews; guide-27b and guide-26 exit 0, PROBE guide-view cells=100.
- [X] T-R03G0607-023 (agent G) `ExperienceTests/GradientLocksmithGuideTests.swift`:
  - views: 100 cells with labels; a locked tap reports `locked(previous:)`; `PROBE guide-view`; announcements replace
    each other; the fallback note shows under the Lambert fallback with clues on;
  - clues: lit clue parity against `LockShading` within 2/255 on gl-021 (blocks and pegs); clues off byte-identical;
    Reduce Motion frames 0.5 s apart identical (SC-006); the reduced glow graph equals the shared one; `PROBE
    progress-digest` equals the host's;
  - stills (with `VC_WRITE_STILLS`): the clue frames of gl-021, gl-061 and gl-081, the reduced celebration end frame of
    gl-001 and the first view of gl-082 at 390 × 844, with SHA-256 in the log. — Verified 2026-12-06: agent G; guide-27b and guide-26 exit 0 (30 tests in 4 suites), progress digest 475284a7… equal to the host; still SHA-256 identical on both runtimes.
- [X] T-R03G0607-024 (lead) Simulator runs of `GradientLocksmithGuideTests`, `GradientLocksmithLookParityTests`,
  `GradientLocksmithLitStillTests` and `GradientLocksmithInputTests` on sim-27.2 (`--name guide-27`) and sim-26.5
  (`--name guide-26`). The progress digest must equal the host's; the lit and input stills are unchanged. — Verified 2026-12-06: guide-27 failed only on the R03-G06-06 programOrder pin (8 classes), extended to the 4 clue variants; guide-27b exit 0 and guide-26 exit 0, progress digest equal to the host, lit and input stills unchanged.
- [X] T-R03G0607-025 (lead) Stills into `docs/apps/gradient-locksmith/stills-guide/<runtime>/` with a SHA256SUMS file.
  Compare them with `scripts/compare_stills.py --dir docs/apps/gradient-locksmith/stills-guide` (`--name
  stills-compare`, SC-005, SC-008). — Verified 2026-12-06: 5 stills per runtime written by GradientLocksmithGuideTests with TEST_RUNNER_VC_WRITE_STILLS into docs/apps/gradient-locksmith/stills-guide/ios27 and ios26 with SHA256SUMS; stills-compare exit 0: worst 0/255 over 5 stills, both SHA256SUMS ok.
- [ ] T-R03G0607-026 [device] After ImplementationLock-100, on D1–D3, check Gradient Locksmith:
  - the tutorial with VoiceOver;
  - Dynamic Type at the largest size in the level list;
  - hue clues with Differentiate Without Color;
  - Reduce Flashing and Reduce Motion;
  - the portrait first view on the phone.

  Evidence ids follow the device campaign's manifest. Do not update D3 from iPadOS 26.5.

## Phase 9: Polish and evidence

- [X] T-R03G0607-027 Run `--name ci-local-a -- swift test --package-path Packages/ExperiencesRound03 --filter
  GradientLocksmith` and the two adopter chunks again if any shared file changed since T-008 (`--name ci-local-b`,
  `--name ci-local-c`). Expected: the Helix, Ripple, Prism, Archipelago and Spires digests unchanged. — Verified 2026-12-06: ci-local-a exit 0 (91 scene + 174 core tests); no shared or adopter file changed since T-008, so ci-local-b/-c are not rerun (adopters-a/-b stand).
- [X] T-R03G0607-028 Run `scripts/check_public_api.py` (`--name api-check`) and `scripts/check_documented_api.py`
  with its `--sources`, one folder per call (`--name api-documented`). — Verified 2026-12-06: api-check exit 0 (6133 declarations, baseline matches); api-documented exit 0 for GradientLocksmith Core, Scene, Experience and the five adopters' Core folders.
- [X] T-R03G0607-029 Run the reference regression in two chunks (`--name reference-1`, `--name reference-2`), since
  VisualCore changed. — Verified 2026-12-06: reference-1 exit 0 and reference-2 exit 0 (engine xcframework, projectM iOS sim build and clean; ANGLE rendering and projectM reference on iOS 27 and 26).
- [X] T-R03G0607-030 Docs:
  - the README R03-G06 row and totals;
  - `Packages/VisualCore/README.md` (`GuideHintRoute`, `LevelProgress.cardNotes`);
  - `docs/automatedtesting.md`;
  - the Gradient Locksmith package manifest if one exists, else none;
  - `scripts/validate_docs.py` (`--name docs`). — Verified 2026-12-06: Verified 2026-12-06: README R03-G06 row (R03-G06-07 pass sentence, guide spec link) and totals (57 round-three game features); VisualCore README and testing doc updated at T-019..T-025; no Gradient Locksmith package manifest exists; validate_docs.py exit 0 (docs check).
- [X] T-R03G0607-031 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-06: script-tests exit 0 (359.6 s, run alone; ledger tree unchanged).
- [X] T-R03G0607-032 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal, run
  `scripts/build_catalog.py --check` last (`--name catalog`), record, update the README row and push. — Verified 2026-12-06: Verified 2026-12-06: converge round 1 appended nothing (copy check: shapes only); catalog check exit 0 (last); sealed 31 passing; recorded pass.

## Dependencies

- T-001 → T-002 → Phase 2. Agent A (T-003, T-004) comes first; T-005 installs it. H1 and H2 (T-006, T-007) need A's
  API; T-008 installs them.
- B (T-010, T-013, T-015) needs L1 and L2 (T-005). C, D and E (T-009, T-011, T-012, T-014, T-016, T-020, T-021) need
  T-002 only. F (T-019, T-022) needs D's `LockClueSet`. G (T-023) needs B, D, F and T-017.
- T-018 follows T-016. T-024 and T-025 follow T-023. Phase 9 comes last.

## Parallel example

- **Round 1:** agents A, C, D, E and F in one message (F against the contract), while the lead writes Package.swift,
  `LockShading` and the input map clause.
- **Round 2,** after T-005: agents H1, H2 and B.
- **Round 3,** after their installs: agent G.

The lead installs, builds, runs, ticks and commits.

## Implementation strategy

1. The shared lifts come first; the five adopters' unchanged suites are the first proof.
2. Then Locksmith US2 and US3 on the host.
3. Then US1.
4. Then the clues, the spoken clashes, the comfort and the first view (US4, US5).
5. Finally, the views with the stills.
