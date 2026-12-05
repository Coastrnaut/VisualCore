# Tasks: R03-G05-07 — Color Alchemy Spires: Onboarding, progression and accessibility

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/guide.md](contracts/guide.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G05-07 --name <check> -- <command>`, with
  relative paths only and a new name for every run.
- **Commits:** commit after each task with explicit paths and no trailers; push to `origin main` after
  `scripts/prepush_scan.py` passes. The API baseline goes with the source that adds new public declarations.
- **Order:** write the tests before the code they prove. Agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns:
    - `Packages/ExperiencesRound03/Package.swift` and `PrismSymphony/Experience/PrismSymphonyShaders.swift`;
    - `Scene/SpireShading.swift`, `Scene/ColorAlchemySpiresInputMap.swift`, and the cell value reference in
      `SceneTests/ColorAlchemySpiresInteractionTests.swift`;
    - the API baselines under `docs/api/`, the Prism package manifest, the stills under
      `docs/apps/color-alchemy-spires/stills-guide/`, and the pinned digests (set after two agreeing host runs);
    - the documents, every run and every commit.
  - Agent A drafts `Packages/VisualCoreRendering/Sources/VisualCoreRendering/HueClueUniforms.swift` and
    `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/HueClueUniformsTests.swift`.
  - Agent B drafts `Core/ColorAlchemySpiresProgress.swift`, `Core/ColorAlchemySpiresTutorial.swift` and
    `Core/ColorAlchemySpiresFeedback.swift`.
  - Agent C drafts `CoreTests/ColorAlchemySpiresProgressTests.swift`, `CoreTests/ColorAlchemySpiresTutorialTests.swift`,
    `CoreTests/ColorAlchemySpiresFeedbackTests.swift` and `CoreTests/Fixtures/progress-fixtures.json`.
  - Agent D drafts `Scene/ColorAlchemySpiresClues.swift` and `SceneTests/ColorAlchemySpiresCluesTests.swift`.
  - Agent E drafts `SceneTests/ColorAlchemySpiresFirstViewTests.swift`.
  - Agent F drafts `Experience/ColorAlchemySpiresShaders.swift`, `Experience/ColorAlchemySpiresLitDrawing.swift` and
    `Experience/ColorAlchemySpiresGuideViews.swift`.
  - Agent G drafts `ExperienceTests/ColorAlchemySpiresGuideTests.swift`.
  - Agents draft in `scratchpad/g0507/<letter>/`. They never build, run tests or commit.
- **Fixtures and seeds:** the R03-G05-03 curriculum (its manifest seed, unchanged) and fixed JSON fixtures. The models
  read no random source, so there is no other seed. The still levels are cas-021 (crossing beams), cas-061 (two
  heights) and cas-081 (the wide board); the portrait still is cas-081 at 390 × 844; the celebration still cas-001.
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks. No placeholder levels and no
  open-ended generation runs.
- **Paths:** `Core`, `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/ColorAlchemySpires/` unless a full path is given.

## Phase 1: Setup

- [X] T-R03G0507-001 Baseline: ExperiencesRound03, VisualCore and VisualCoreRendering are at R03-G05-06's record
  (5f8a7132e; the packages last changed at d5bcfe12e, whose closing checks exit 0). There is no rerun on an unchanged
  commit. Re-read the R03-G05-06 lesson (code added to a shared program changed a still: variants) and the Prism and
  Archipelago -07 amendments. Expected: `git diff 5f8a7132e..HEAD -- Packages` is empty. — Verified 2026-12-05: git diff
  5f8a7132e..HEAD -- Packages is empty; no rerun on the unchanged commit.
- [X] T-R03G0507-002 (lead) `Packages/ExperiencesRound03/Package.swift`: ColorAlchemySpiresScene, its tests and the
  experience tests gain `.product(name: "VisualCoreExperience", package: visualCore)` (comfort, accessibility choice),
  the experience tests also `VisualCoreSimulation` (the progress digest); Scene already has VisualCoreParameters, Core
  VisualCoreSimulation and Experience VisualCoreUI (plan A2); ColorAlchemySpiresCoreTests gains `resources:
  [.copy("Fixtures")]`. Expected: `swift build --build-tests --package-path Packages/ExperiencesRound03` on the host
  (`--name host-build`). — Verified 2026-12-05: host-build exit 0
  (.autonomy/migration/checks/R03-G05-07.host-build.json).

## Phase 2: Foundational (shared VisualCore)

- [X] T-R03G0507-003 [P] (agent A) `HueClueUniforms.swift` per contract §VisualCoreRendering and research D2 (the
  body of `PrismSymphonyShaders.setClue`), with `///` docs (range, cost, determinism), and `HueClueUniformsTests.swift`:
  on an offscreen program declaring the six uniforms, `on` with cell 0.09, antialias 0.08, darkening 0.45 and no root
  writes 1, 0.09, 0.08, 0.45, −1, −1; a root writes its shape and pattern raw values; `on` false writes 0 and the
  values; a cell of 0, a negative and a NaN cell write the switch 0; a program without the uniforms is unaffected (no
  GL error). — Verified 2026-12-05: shared-27 and shared-26 exit 0, HueClueUniformsTests 4/4 on sim-27.2 and sim-26.5.
- [X] T-R03G0507-004 (lead) Install A; Prism's `setClue` delegates to `HueClueUniforms.write` with `PrismClueSet.cell`,
  `antialias` and `darkening`. Then run:
  - `--name shared-27` and `--name shared-26` with `scripts/xcodebuild_package.py --package
    Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2|sim-26.5 --action test
    --only-testing VisualCoreRenderingTests/HueClueUniformsTests`;
  - `--name adopter-27`: the Prism look parity, lit still and guide suites on sim-27.2, unchanged;
  - update the API baselines with `scripts/check_public_api.py --update` and run `scripts/check_documented_api.py`
    (`--name api-baseline`). — Verified 2026-12-05: Prism setClue delegates; adopter-27 (look parity, lit still, guide;
    25 tests) and adopter-golden-27 exit 0; api-baseline exit 0 (HueClueUniforms added); documented-API PASS.

## Phase 3: US1 — Learn by playing (P1)

**Goal**: the four-step tutorial and the idea cards. **Independent test**: a scripted action list for cas-001 and
cas-002 drives the instruction sequence.

- [X] T-R03G0507-005 [P] [US1] (agent C) `CoreTests/ColorAlchemySpiresTutorialTests.swift` (write first):
  - the contract id is `color-alchemy-spires-basics`, with steps `place`, `check`, `lift` and `free` and the US1
    texts;
  - a transcript (accepted place, refused place on a rock (`rock`), undo, commit solving cas-001, a solve of cas-002,
    acknowledge) shows each instruction once and ends finished;
  - refusals, undo, redo, restart and commit advance nothing (SC-001);
  - `restore(step:)` works for 0 … 4;
  - instructions appear only on cas-001 and cas-002, and only when enabled;
  - the 8 card levels give their catalog note once, and the `oneBeam` and `liftFirst` levels have no card. — Verified
    2026-12-05: core-host exit 0; tutorial suite passes.
- [X] T-R03G0507-006 [P] [US1] (agent B) `Core/ColorAlchemySpiresTutorial.swift` per contract and research D7. —
  Verified 2026-12-05: core-host exit 0.

## Phase 4: US2 — Choose a level (P1)

**Goal**: Spires' progress rules and list. **Independent test**: solve sequences against the rule.

- [X] T-R03G0507-007 [P] [US2] (agent C) `CoreTests/Fixtures/progress-fixtures.json` (schema 1, the Prism form):
  - 6 solve sequences with their expected open sets (fresh; chain 1 … 5; 10 of band 1 skipping cas-020; all 100; a
    band-4 skip; unaided marks);
  - 6 valid progresses with their digests, which the lead fills in after two agreeing host runs;
  - 5 malformed inputs: `schema(2)`, `unknownLevel("cas-101")`, `duplicate`, `unaidedNotSolved` and `tutorialStep(5)`. —
    Verified 2026-12-05: 6 digests pinned after two agreeing host runs; combined 3b20de62…; core-host exit 0.
- [X] T-R03G0507-008 [P] [US2] (agent C) `CoreTests/ColorAlchemySpiresProgressTests.swift` (write first):
  - the rule over every prefix (SC-002);
  - the `SpireLevelRules` values ("cas-", 100, 20, 10, 4, the cards cas-021 cas-022 cas-041 cas-042 cas-061 cas-062
    cas-081 cas-082, "r3-g05.progress", "Every beam arrives"), with the cards checked against the curriculum ideas;
  - `PROBE progress-digest <hex>`, the 6 digests and the 5 refusals (SC-007);
  - the list labels ("Level 23, band 2, solved, unaided"). — Verified 2026-12-05: core-host exit 0; PROBE
    progress-digest 3b20de62d11f8a3f….
- [X] T-R03G0507-009 [P] [US2] (agent B) `Core/ColorAlchemySpiresProgress.swift`: `SpireLevelRules`, `SpireProgress`
  and `SpireLevelList` per research D3. — Verified 2026-12-05: core-host exit 0.

## Phase 5: US3 — Understand what happened (P1)

**Goal**: status sentences and hints. **Independent test**: one state per outcome, and hints on all 100 levels.

- [X] T-R03G0507-010 [P] [US3] (agent C) `CoreTests/ColorAlchemySpiresFeedbackTests.swift` (write first):
  - 5 of 5 sentences from constructed states (SC-003) with the exact US3 texts (wrong hue with the judge's arrival and
    the target, numbered from 1; conflict with both cell labels, the kind and the level, numbered from 1; solved; the
    shared out-of-moves text; impossible); `playing` gives nil;
  - hint levels 1 … 3 on cas-001, cas-041 and cas-081 name the witness's first-move plinth, that move (place of kind
    k + 1, or lift), and that plinth's target stack bottom to top with its move count (clarification 3);
  - on all 100 levels from their start, making the level-2 hint's move and asking again, repeatedly, then checking,
    solves the level within its budget, and each level-3 hint equals the witness target of its plinth (SC-004, plan
    A4, `PROBE hint-solves 100/100`);
  - the ready, not-enough-moves, solved, failed and undecided sentences;
  - a hint never names a fixed spire or a rock and never changes the fingerprint or the move count. — Verified
    2026-12-05: core-host exit 0; PROBE hint-solves 100/100, hint-targets 100/100.
- [X] T-R03G0507-011 [P] [US3] (agent B) `Core/ColorAlchemySpiresFeedback.swift` per contract and research D5, D6. —
  Verified 2026-12-05: core-host exit 0; the cell wording has one owner (SpireGuideFeedback.cellName; Scene cellLabel
  delegates).

## Phase 6: US4 — Play without colour (P1)

**Goal**: hue clues in the lit path, the fallback notice and the spoken hues. **Independent test**: the CPU twin and
the greyscale stills.

- [X] T-R03G0507-012 [P] [US4] (agent D) `SceneTests/ColorAlchemySpiresCluesTests.swift` (write first) and
  `Scene/ColorAlchemySpiresClues.swift` per contract §Scene and research D4, D8:
  - `SpireClueSet.clue(hue:)` equals `HueGlyphClue(step:)` for 0 … 11 and is nil outside; the 12 clues are distinct
    and none is crosshatched; `cell` 0.09, `antialias` 0.08, `darkening` 0.45; `carriesClue` true only for beam,
    emitter and receiver;
  - on cas-021, cas-061 and cas-081 at their start and witness stacks, two beam segments, emitters or receivers carry
    equal clues exactly when they carry the same hue (`PROBE cas-clue-hues`);
  - `SpireComfortMapping.refusalCue`: shakeSpire → shake, lockSpire → lock, flashTray → flashBudget, flashBudget →
    flashBudget, none → none (clarification 2);
  - the fallback notice is "Hue marks need the full renderer." only with clues on and the fallback active;
  - `settingsLeavePlayAndProgressUnchanged`: on cas-001, cas-041 and cas-081 every `GuideSettings` resolution with every
    system flag leaves the play fingerprint, move count, status and progress bytes unchanged (FR-011). — Verified
    2026-12-05: scene-host exit 0 (87 tests); PROBE cas-clue-hues levels=3 states=6 pairs=4324.
- [X] T-R03G0507-013 (lead) `Scene/SpireShading.swift`: `clueCoverage(_:position:normal:hue:)` (0 for a class without
  a clue, `HueGlyphClue.coverage` with `SpireClueSet.cell` and `antialias` otherwise) and a `clueCoverage:` parameter
  of `linear` and `color` (default 0) darkening the linear colour by 1 − 0.45 · coverage before the fit and encode.
  Coverage 0 equals the existing result bit for bit, and the look digest is unchanged (`--name scene-host`, the Spires
  look and look probe tests). — Verified 2026-12-05: scene-host exit 0; look and look probe suites unchanged.
- [X] T-R03G0507-014 [US4] (lead) `Scene/ColorAlchemySpiresInputMap.swift`: `beamPassages(_:level:stacks:)` and the
  cell value's clause "; beams: b enters hue x, leaves hue y" for every beam whose line contains the cell, in beam
  order, from `ColorAlchemySpiresField.trace` (clarification 4, research D11); labels, actions, beam elements and key
  table unchanged. The lead adds the same clause, computed independently from the level's beams, to the cell value
  reference in `SceneTests/ColorAlchemySpiresInteractionTests.swift`; the pinned interaction digest 3fdf6019… stays
  (`--name scene-host`). — Verified 2026-12-05: scene-host exit 0; PROBE interaction-digest 3fdf6019… unchanged.
- [X] T-R03G0507-015 [P] [US4] (agent F) `Experience/ColorAlchemySpiresShaders.swift` and
  `Experience/ColorAlchemySpiresLitDrawing.swift` per research D9:
  - program classes `beamClueProgram` 7 (`#define CAS_CLUE`) and `beamHighlightClueProgram` 8 (both defines), added
    to `programOrder`; under `CAS_CLUE` only: `#include "vc/hueclue.glsl"`, the six `HueClueUniforms` uniforms and
    the darkening of the linear colour by 1 − u_clueDark · `vc_hueClueSurface(…, float(hue), u_clueAA)` before the fit
    and encode, the hue being the one the fragment already shades;
  - classes 0 … 6 unchanged after preprocessing (the R03-G05-05 and R03-G05-06 stills byte-identical);
  - `setClues(_ on:)` moves every beam part into class 7 (or 8 while highlighted) and writes `HueClueUniforms.write` on
    every clue draw; `setCelebration(factor:)` clamped to 1 … 2 (non-finite 1) rewrites `u_core` = `look.beamCore` ×
    factor on the beam programs 2, 6, 7 and 8 (plan A3); factor 1 writes the unchanged value. — Verified 2026-12-05:
    spires-unchanged-27 exit 0 (27 tests); in guide-27/26 the lit and input stills written again are byte-identical to
    stills-lit and stills-input; PROBE guide-clue-parity max=1 (tube, emitter, receiver).

## Phase 7: US5 — Calm visuals and a full first view (P2)

- [X] T-R03G0507-016 [US5] (agent D, in `SceneTests/ColorAlchemySpiresCluesTests.swift`):
  - Reduce Motion: the shake and lock cues give `.none`, `cameraTransition` is `.cut`, the beat is held at 0;
  - Reduce Flashing: `flashBudget` and `flashTray` give `.outlinedCounter(1.0)`, and
    `GlowSetting.graph(reduceFlashing: true)` holds the flash-limit pass;
  - the reduced celebration at 60 Hz for 2 s through `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped
    (≤ 1e-9, SC-006). — Verified 2026-12-05: scene-host exit 0; PROBE cas-flash-trace reduced maxDifference=0.0.
- [X] T-R03G0507-017 [P] [US5] (agent E) `SceneTests/ColorAlchemySpiresFirstViewTests.swift` (write first):
  - on all 100 levels at 390 × 844 and 844 × 390, the centre of every cell's base top and every tray pad projects at
    least 22 points inside every edge of the interaction's first view (`PROBE first-view 200/200`, SC-008,
    clarification 5);
  - at a square view the interaction's camera equals `SphereFraming.authoredCamera(centre:radius:)` bit for bit;
  - reset view returns to the first view;
  - the cell values of cas-021 and cas-061 carry the beam clause with the exact words of clarification 4. — Verified
    2026-12-05: scene-host exit 0; PROBE first-view 200/200.

## Phase 8: Views and simulator evidence

- [X] T-R03G0507-018 [P] (agent F) `Experience/ColorAlchemySpiresGuideViews.swift`: `ColorAlchemySpiresLevelListView` =
  `LevelListView<SpireLevelRules>`, and `ColorAlchemySpiresGuideView` = `GuidePanelView` with an internal `init()` using
  the prefix "cas" (the Archipelago file's shape). — Verified 2026-12-05: guide-27 exit 0; PROBE guide-view cells=100
  locked=99.
- [X] T-R03G0507-019 (agent G) `ExperienceTests/ColorAlchemySpiresGuideTests.swift`:
  - views: 100 cells with labels; a locked tap reports `locked(previous:)`; `PROBE guide-view`; announcements replace
    each other; the fallback note shows under the unlit fallback with clues on;
  - clues: lit clue parity against `SpireShading` within 2/255 on cas-021 (tube, emitter, receiver); clues off
    byte-identical; Reduce Motion frames 0.5 s apart identical (SC-006);
    `ColorAlchemySpiresLitDrawing.graph(look:reduceFlashing: true)` equals the shared reduced graph;
    `PROBE progress-digest` equals the host's;
  - stills (with `VC_WRITE_STILLS`): the clue frames of cas-021, cas-061 and cas-081, the reduced celebration end frame
    of cas-001 and the first view of cas-081 at 390 × 844, with SHA-256 in the log. — Verified 2026-12-05: guide-27 and
    guide-26 exit 0; clue parity max 1/255, clues off equal, motion held, reduced graph shared, PROBE progress-digest
    3b20de62… equal to the host.
- [X] T-R03G0507-020 (lead) Simulator runs of `ColorAlchemySpiresGuideTests`, `ColorAlchemySpiresLookParityTests`,
  `ColorAlchemySpiresLitStillTests` and `ColorAlchemySpiresInputTests` on sim-27.2 (`--name guide-27`) and sim-26.5
  (`--name guide-26`). The progress digest must equal the host's; the lit and input stills are unchanged. — Verified
  2026-12-05: guide-27 and guide-26 exit 0, 10 suites each; progress digest equal to the host; lit and input stills
  unchanged.
- [X] T-R03G0507-021 (lead) Stills into `docs/apps/color-alchemy-spires/stills-guide/<runtime>/` with a SHA256SUMS file.
  Compare them with `scripts/compare_stills.py --dir docs/apps/color-alchemy-spires/stills-guide` (`--name
  stills-compare`, SC-005, SC-008). — Verified 2026-12-05: stills-compare exit 0: 5 stills, worst 0/255, SHA256SUMS ok
  on both runtimes.
- [ ] T-R03G0507-022 [device] After ImplementationLock-100, on D1–D3, check Color Alchemy Spires:
  - the tutorial with VoiceOver;
  - Dynamic Type at the largest size in the level list;
  - hue clues with Differentiate Without Color;
  - Reduce Flashing and Reduce Motion;
  - the portrait first view on the phone.

  Evidence ids follow the device campaign's manifest. Do not update D3 from iPadOS 26.5.

## Phase 9: Polish and evidence

- [X] T-R03G0507-023 Run `--name ci-local-a -- swift test --package-path Packages/ExperiencesRound03 --filter
  ColorAlchemySpires` and `--name ci-local-b` with `--filter "HarmonicHelix|PrismSymphony|RippleClockwork|
  HarmonicArchipelago"`. Expected: the Helix, Ripple, Prism and Archipelago progress digests unchanged. — Verified
  2026-12-05: ci-local-a and ci-local-b exit 0; the Helix, Ripple, Prism and Archipelago progress digests unchanged
  (their pinned fixtures pass).
- [X] T-R03G0507-024 Run `scripts/check_public_api.py` (`--name api-check`) and `scripts/check_documented_api.py`
  with its `--sources` (`--name api-documented`). — Verified 2026-12-05: api-check and api-documented exit 0.
- [X] T-R03G0507-025 Run the reference regression in two chunks (`--name reference-1`, `--name reference-2`), since
  VisualCoreRendering changed. — Verified 2026-12-05: reference-1 and reference-2 exit 0 (7 steps).
- [X] T-R03G0507-026 Docs:
  - the README R03-G05 row;
  - `Packages/VisualCoreRendering/README.md` (`HueClueUniforms`);
  - `docs/automatedtesting.md`;
  - the Prism package manifest with `scripts/check_package_manifest.py --experience r03-g03.prism-symphony --write`
    (its shaders delegate);
  - `scripts/validate_docs.py` (`--name docs`). — Verified 2026-12-05: README row and VisualCoreRendering README
    (HueClueUniforms), docs/automatedtesting.md, Prism package manifest rewritten (75 files); docs exit 0.
- [X] T-R03G0507-027 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-05: script-tests exit
  0 (ledger tree unchanged).
- [X] T-R03G0507-028 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal, run
  `scripts/build_catalog.py --check` last (`--name catalog`), record, update the README row and push. — Verified
  2026-12-05: converge rounds 1–5 appended T-029…T-035, all implemented and verified; converge round 6 appended nothing;
  catalog-2 (build_catalog.py --check) exit 0 last; sealed and recorded pass.

## Dependencies

- T-001 → T-002 → Phase 2. Agent A (T-003) comes first; T-004 installs it.
- B, C, D and E (T-005 … T-012, T-016, T-017) need T-002 only. F (T-015, T-018) needs A's API from the contract and
  D's `SpireClueSet`. G (T-019) needs B, D, F and T-013.
- T-014 follows T-012. T-020 and T-021 follow T-019. Phase 9 comes last.

## Parallel example

- **Round 1:** agents A, B, C, D, E and F in one message (F against the contract), while the lead writes Package.swift,
  `SpireShading` and the input map clause.
- **Round 2,** after their installs: agent G.

The lead installs, builds, runs, ticks and commits.

## Implementation strategy

1. The shared hue clue writer comes first; Prism's unchanged frames are the first proof.
2. Then Spires US2 and US3 on the host.
3. Then US1.
4. Then the clues, the spoken hues, the comfort and the first view (US4, US5).
5. Finally, the views with the stills.

## Phase 10: Convergence

- [X] T-R03G0507-029 Lift the comfort beat hold and the clue fallback notice into `VisualCoreExperience`
  (`GuideComfort.heldBeat(_:)` for `Int` and `Double`, 0 under Reduce Motion and for a non-finite beat, and
  `GuideComfort.clueNotice(_:fallbackActive:)`, the text when clues resolve to on and the fallback is active, else nil)
  with `///` docs, host tests and the API baseline; Prism Symphony, Harmonic Archipelago and Color Alchemy Spires
  delegate their `beat` and `notice` bodies with every probe and pin unchanged (`--name lift-host`: the three games'
  Clues suites and the shared tests) per plan: rule 13 and the owner's 2026-12-03 reuse ruling (partial: three games
  repeat the same two bodies). — Verified 2026-12-05: lift-shared-host (GuideComfortTests 8/8) and lift-host (the three
  Clues suites, settings-sweep 216 and cas-flash-trace probes unchanged) exit 0; api-baseline-2, api-documented-2,
  reference-1b and reference-2b exit 0; Prism and Archipelago manifests rewritten.
- [X] T-R03G0507-030 Correct the `programBuilds` doc comment of `ColorAlchemySpiresLitDrawing.swift` to the nine program
  classes 0 … 8 and the backdrop per research D9 (partial: it still names the R03-G05-05 count). — Verified 2026-12-05:
  doc comment names classes 0 … 8 and the backdrop; lift-host build exit 0.

## Phase 11: Convergence

- [X] T-R03G0507-031 Lift the three tutorial bodies every round-three game repeats into `VisualCoreSimulation`: the
  replayed restore (`TutorialContractProgress.restored(contract:events:step:)`, the step clamped to 0 … the event
  count), the instruction (`TutorialContractProgress.instruction(in:levels:levelID:enabled:text:)`, only on a listed
  level when enabled, the current step's text) and the idea card (`LevelProgress.ideaCard(levelID:notes:enabled:)`, the
  note of a card level not yet seen), with `///` docs, host tests and the API baseline; Harmonic Helix, Ripple
  Clockwork, Prism Symphony, Harmonic Archipelago and Color Alchemy Spires delegate their `restore`, `instruction` and
  `ideaCard` with every tutorial suite and progress digest unchanged (`--name lift-tutorial-host`), and the five package
  manifests that cover them are rewritten per plan: rule 13 and the owner's 2026-12-03 reuse ruling (partial: five games
  repeat the same three bodies). — Verified 2026-12-05: lift-tutorial-shared (19 tests) and lift-tutorial-host (the five
  games' Tutorial and Progress suites; the five progress digests unchanged) exit 0; api-baseline-3, api-documented-3,
  reference-1c and reference-2c exit 0; four package manifests rewritten (Spires has none yet).

## Phase 12: Convergence

- [X] T-R03G0507-032 Give the two guide sentences one owner the Core targets can read: `GuideSentences.outOfMoves` ("Out
  of moves — undo or restart to keep playing") and `GuideSentences.nothingToAcknowledge` ("Nothing to acknowledge.") in
  `VisualCoreSimulation` with `///` docs, a host test and the API baseline; `SteppedControls`' `outOfMoves` in
  VisualCoreScenes and the `outOfMovesSentence` and `nothingToAcknowledge` of Ripple Clockwork, Prism Symphony, Harmonic
  Archipelago and Color Alchemy Spires delegate, with every feedback suite unchanged (`--name lift-sentences-host`) per
  plan: rule 13 (partial: four games and one shared module repeat the literals). — Verified 2026-12-05:
  lift-sentences-shared and lift-sentences-host (all five games' host suites, 0 failures) exit 0; api-baseline-4,
  api-documented-4, reference-1d and reference-2d exit 0; three package manifests rewritten.

## Phase 13: Convergence

- [X] T-R03G0507-033 Let Harmonic Helix read the two guide sentences from `GuideSentences`:
  `HarmonicHelixFeedback.noMovesSentence` and the presenter's level-ended and acknowledge texts delegate to
  `GuideSentences.outOfMoves` and `GuideSentences.nothingToAcknowledge`, with every Helix host suite unchanged (`--name
  lift-sentences-helix`) and its package manifest rewritten per plan: rule 13 / T-R03G0507-032 (partial: one game still
  repeats the literals). — Verified 2026-12-05: lift-notice-host-2 (Harmonic Helix and the four other games' host
  suites, 1,316 tests, 0 failures) and helix-presenter-27 (HarmonicHelixGuideTests and HarmonicHelixPresenterTests on
  sim-27.2, 12 tests) exit 0; the Helix package manifest rewritten.
- [X] T-R03G0507-034 Give the fallback marks notice one owner: `GuideSentences.marksNeedRenderer(_ subject: String)`
  ("<subject> marks need the full renderer.") in `VisualCoreSimulation` with `///` docs, a host test and the API
  baseline; the `fallbackNotice` of Prism Symphony and Color Alchemy Spires ("Hue") and Harmonic Archipelago ("Bridge")
  delegate, and the two `notice(cluesOn:fallbackActive:)` functions use one shared condition, with every clue suite
  unchanged (`--name lift-notice-host`) per plan: rule 13 (partial: three games repeat the notice). — Verified
  2026-12-05: lift-notice-shared-2 (GuideSentencesTests, GuideComfortTests, SteppedControls) and lift-notice-host-2 exit
  0; api-baseline-5, api-documented-5, reference-1e and reference-2e exit 0; three package manifests rewritten.

## Phase 14: Convergence

- [X] T-R03G0507-035 Give the two shared hint sentences one owner: `GuideSentences.notEnoughMoves` ("Not enough moves
  left to reach an answer: undo or restart.") and `GuideSentences.noAnswerInTime` ("No answer was found in time: try
  undo or restart.") in `VisualCoreSimulation` with `///` docs, a host test and the API baseline; the hint texts of
  Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago and Color Alchemy Spires delegate, with every
  feedback suite unchanged (`--name lift-hints-host`) per plan: rule 13 (partial: five games repeat the two hint
  sentences). — Verified 2026-12-05: lift-hints-shared (GuideSentencesTests, SteppedControls) and lift-hints-host (all
  five games' host suites, 0 failures) exit 0; api-baseline-6, api-documented-6, reference-1f and reference-2f exit 0;
  four package manifests rewritten.
