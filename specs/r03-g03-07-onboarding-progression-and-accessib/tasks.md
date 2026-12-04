# Tasks: R03-G03-07 — Prism Symphony: Onboarding, progression and accessibility

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/guide.md](contracts/guide.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G03-07 --name <check> -- <command>`, with
  relative paths only.
- **Commits:** commit after each task, with no trailers. Run `scripts/prepush_scan.py` on each commit. Pushes stay
  held while `docs/release/owner-push-blocked-2026-12-03.md` stands. The API baseline goes with the source that adds
  new public declarations.
- **Order:** write the tests before the code they prove. Agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns:
    - `Packages/VisualCore/Package.swift`, `Packages/ExperiencesRound03/Package.swift`,
      `Packages/VisualCoreRendering/Sources/VisualCoreUI/GuidePanelView.swift` and
      `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/ShaderBundleTests.swift`;
    - `Scene/PrismShading.swift`, `Scene/PrismSymphonyInputMap.swift`, and the value expectations in
      `SceneTests/PrismSymphonyInteractionTests.swift` and `ExperienceTests/PrismSymphonyInputTests.swift`;
    - the API baselines under `docs/api/`, the Prism package manifest, the stills under
      `docs/apps/prism-symphony/stills-guide/`, and the pinned digests (set after two agreeing host runs);
    - the documents, every run and every commit.
  - Agent A drafts `Packages/VisualCore/Sources/VisualCoreParameters/HueGlyphClue.swift`.
  - Agent B drafts `Packages/VisualCore/Tests/VisualCoreParametersTests/HueGlyphClueTests.swift` and
    `Packages/VisualCoreRendering/Tests/VisualCoreUITests/GuidePanelNoteTests.swift`.
  - Agent C drafts `Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/hueclue.glsl` and
    `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/HueClueParityTests.swift`.
  - Agent D drafts `Core/PrismSymphonyProgress.swift`, `Core/PrismSymphonyTutorial.swift` and
    `Core/PrismSymphonyFeedback.swift`.
  - Agent E drafts `CoreTests/PrismSymphonyProgressTests.swift`, `CoreTests/PrismSymphonyTutorialTests.swift`,
    `CoreTests/PrismSymphonyFeedbackTests.swift` and `CoreTests/Fixtures/progress-fixtures.json`.
  - Agent F drafts `Scene/PrismSymphonyClues.swift` and `SceneTests/PrismSymphonyCluesTests.swift`.
  - Agent G drafts `Experience/PrismSymphonyShaders.swift`, `Experience/PrismSymphonyLitDrawing.swift` and
    `Experience/PrismSymphonyGuideViews.swift`.
  - Agent H drafts `ExperienceTests/PrismSymphonyGuideTests.swift`.
  - Agents draft in `scratchpad/r03-g03-07/<letter>/`. They never build, run tests or commit.
- **Fixtures and seeds:** the R03-G03-03 curriculum (its manifest seed, unchanged) and fixed JSON fixtures. The models
  read no random source, so there is no other seed. The still levels are ps-022 (a shared prism), ps-041 (linked
  neighbours) and ps-061 (a fixed root).
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks. No placeholder levels and no
  open-ended generation runs.
- **Paths:** `Core`, `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/PrismSymphony/` unless a full path is given.

## Phase 1: Setup

- [X] T-R03G0307-001 Baseline: ExperiencesRound03, VisualCore and VisualCoreRendering are at R03-G03-06's record
  (7b9b2d7e3; interaction-27, interaction-26 and ci-local-2 exit 0). There is no rerun on an unchanged commit. Re-read
  the Ripple -07 lessons (implement amendment 1: the shared views; the per-part VoiceOver elements). Expected: `git
  diff 7b9b2d7e3..HEAD -- Packages` is empty. — Verified 2026-12-04: git diff 7b9b2d7e3..HEAD -- Packages empty (R03-G03-06 record 7b9b2d7e3; interaction-27, interaction-26, ci-local-2 exit 0); Ripple -07 lessons re-read
- [X] T-R03G0307-002 (lead) Package edits:
  - `Packages/VisualCore/Package.swift`: `VisualCoreParameters` gains `dependencies: ["VisualCoreMath"]`, and
    `VisualCoreParametersTests` gains `VisualCoreMath`.
  - `Packages/ExperiencesRound03/Package.swift`: `PrismSymphonyScene` and its tests gain
    `.product(name: "VisualCoreExperience", package: visualCore)` if they lack it, and `PrismSymphonyCoreTests` gains
    `resources: [.copy("Fixtures")]`.
  - Expected: `swift build --build-tests` for both packages on the host (`--name host-build`). — Verified 2026-12-04: checks/R03-G03-07.ci-local.json (exit 0): full ExperiencesRound03 host build and tests with the new dependencies and the CoreTests Fixtures resource; ios-build.json (exit 0)

## Phase 2: Foundational (shared VisualCore)

- [X] T-R03G0307-003 [P] (agent B) `HueGlyphClueTests.swift` (write first):
  - the mapping for all 12 steps: shape 0 … 3 → circle, triangle, square, diamond; marks 1 … 3 → solid, stripes,
    dots; the 12 pairs are distinct and none is crosshatch;
  - `root` keeps the shape and is crosshatch, and never equals a voice clue;
  - `step(wheelStep:)`: 3.49 → 3, 3.5 → 4, 11.6 → 0, −0.4 → 0, NaN and ±∞ → nil;
  - `coverage` equals `SurfaceClue.coverage` with the step's clue, and is 0 for a non-finite step. — Verified 2026-12-04: checks/R03-G03-07.shared-host.json (exit 0): 7 HueGlyphClueTests pass
- [X] T-R03G0307-004 [P] (agent A) `HueGlyphClue.swift` per contract §VisualCoreParameters and research D1, with
  `///` docs on every public declaration (range, cost, determinism). — Verified 2026-12-04: checks/R03-G03-07.shared-host.json, build-vc-a.json (exit 0)
- [X] T-R03G0307-005 [P] (agent C) `vc/hueclue.glsl` per contract §VisualCoreRendering (an include guard and
  `#include "vc/clue3d.glsl"`), and `HueClueParityTests.swift`. The parity test renders an offscreen quad sweeping
  wheel steps 0 … 12 on the three dominant axes and compares the result with `HueGlyphClue.coverage` within 2/255 (the
  shape of the existing `HueParityTests`). — Verified 2026-12-04: checks/R03-G03-07.shared-27.json, shared-26.json (exit 0): 3 HueClueParityTests, max error 0/255 on both runtimes
- [X] T-R03G0307-006 [P] (agent B) `GuidePanelNoteTests.swift`:
  - the note label exists with identifier "ps.guide.note" and is hidden while `note` is nil;
  - a non-nil note shows, wraps and is announced once; setting the same note again announces nothing;
  - `show(instruction:card:feedback:)` leaves the note in place;
  - with a nil note, the shown text and the announcements are unchanged. — Verified 2026-12-04: checks/R03-G03-07.shared-27.json, shared-26.json (exit 0): 5 GuidePanelNoteTests
- [X] T-R03G0307-007 (lead) Install A, B and C, add the `note` line to `GuidePanelView.swift` per contract
  §VisualCoreUI, and list `vc/hueclue.glsl` in `ShaderBundleTests.swift`. Then run:
  - `--name shared-host -- swift test --package-path Packages/VisualCore --filter HueGlyphClueTests`;
  - `--name shared-27` and `--name shared-26` with `scripts/xcodebuild_package.py --package
    Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2|sim-26.5 --action test
    --only-testing VisualCoreRenderingTests/HueClueParityTests VisualCoreRenderingTests/ShaderBundleTests
    VisualCoreUITests/GuidePanelNoteTests`;
  - update the API baselines with `scripts/check_public_api.py --update` and run `scripts/check_documented_api.py`
    (`--name api-baseline`). — Verified 2026-12-04: shared-host, shared-27, shared-26, api-baseline, api-documented (exit 0); baseline 4973 lines

## Phase 3: US1 — Learn by playing (P1)

**Goal**: the four-step tutorial and the idea cards. **Independent test**: a scripted action list for ps-001 and
ps-002 drives the instruction sequence.

- [X] T-R03G0307-008 [P] [US1] (agent E) `CoreTests/PrismSymphonyTutorialTests.swift` (write first):
  - the contract id is `prism-symphony-basics`, with steps `turn`, `check`, `back` and `free` and the US1 texts;
  - a transcript (accepted turn, refused turn on a fixed prism, undo, commit solving ps-001, a solve of ps-002,
    acknowledge) shows each instruction once and ends finished;
  - refusals, undo, redo, restart and commit advance nothing (SC-001);
  - `restore(step:)` works for 0 … 4;
  - instructions appear only on ps-001 and ps-002, and only when enabled;
  - the 8 card levels give their catalog note once, and the `oneChord` and `turnBack` levels have no card. — Verified 2026-12-04: checks/R03-G03-07.core-host.json (exit 0): PrismSymphonyTutorialTests, transcript on ps-001 and ps-002; checks/R03-G03-07.guide-27-r2.json, guide-26.json (exit 0)
- [X] T-R03G0307-009 [P] [US1] (agent D) `Core/PrismSymphonyTutorial.swift` per contract and research D8. — Verified 2026-12-04: checks/R03-G03-07.core-host.json (exit 0): PrismTutorial contract, event mapping and restore tests pass

## Phase 4: US2 — Choose a level (P1)

**Goal**: Prism's progress rules and list. **Independent test**: solve sequences against the rule.

- [X] T-R03G0307-010 [P] [US2] (agent E) `CoreTests/Fixtures/progress-fixtures.json` (schema 1):
  - 6 solve sequences with their expected open sets (fresh; chain 1 … 5; 10 of band 1 skipping ps-020; all 100; a
    band-4 skip; unaided marks);
  - 6 valid progresses with their digests, which the lead fills in after two agreeing host runs;
  - 5 malformed inputs: `schema(2)`, `unknownLevel("ps-101")`, `duplicate`, `unaidedNotSolved` and
    `tutorialStep(5)`. — Verified 2026-12-04: checks/R03-G03-07.core-host.json (exit 0): 6 progress digests pinned after two agreeing host runs; combined f62512a0… equals on sim-27.2 and sim-26.5 (guide-27-r2, guide-26)
- [X] T-R03G0307-011 [P] [US2] (agent E) `CoreTests/PrismSymphonyProgressTests.swift` (write first):
  - the rule over every prefix (SC-002);
  - the `PrismLevelRules` values ("ps-", 100, 20, 10, 4, the cards ps-021 ps-022 ps-041 ps-042 ps-061 ps-062 ps-081
    ps-082, "r3-g03.progress", "Every chord in tune"), with the cards checked against the catalog ideas;
  - `PROBE progress-digest <hex>`, the 6 digests and the 5 refusals (SC-007);
  - the list labels. — Verified 2026-12-04: checks/R03-G03-07.core-host.json (exit 0): PrismSymphonyProgressTests 10 tests; RippleClockworkProgressTests unchanged in the same run
- [X] T-R03G0307-012 [P] [US2] (agent D) `Core/PrismSymphonyProgress.swift`: `PrismLevelRules`, `PrismProgress` and
  `PrismLevelList`. — Verified 2026-12-04: checks/R03-G03-07.core-host.json (exit 0): PrismLevelRules, card ids and decode refusals

## Phase 5: US3 — Understand what happened (P1)

**Goal**: status sentences and hints. **Independent test**: one state per outcome, and hints on all 100 levels.

- [X] T-R03G0307-013 [P] [US3] (agent E) `CoreTests/PrismSymphonyFeedbackTests.swift` (write first):
  - 5 of 5 sentences from constructed states (SC-003), including the fixed-root form and the ps-041 conflict pair;
    `playing` gives nil;
  - hint levels 1 … 3 on ps-001, ps-041 and ps-081 name the witness's prism, direction and target (place counted from
    1, turns);
  - on all 100 levels from their start, applying the level-3 hint as one `set` and committing, repeatedly, solves the
    level within its budget (SC-004, `PROBE hint-solves 100/100`);
  - the ready, not-enough-moves, solved and failed sentences;
  - a hint never names a fixed prism and never changes the fingerprint or the move count. — Verified 2026-12-04: checks/R03-G03-07.core-host.json (exit 0): PrismSymphonyFeedbackTests, 5 of 5 outcomes; PROBE hint-solves 100/100
- [X] T-R03G0307-014 [P] [US3] (agent D) `Core/PrismSymphonyFeedback.swift` per contract and research D6, D7. — Verified 2026-12-04: checks/R03-G03-07.core-host.json (exit 0): PrismGuideFeedback sentences and the hint ladder (renamed from PrismFeedback, research Implement amendments)

## Phase 6: US4 — Play without colour (P1)

**Goal**: clues in the lit path, the fallback notice and the spoken hues. **Independent test**: the CPU twin and the
greyscale stills.

- [X] T-R03G0307-015 [P] [US4] (agent F) `SceneTests/PrismSymphonyCluesTests.swift` (write first) and
  `Scene/PrismSymphonyClues.swift` per contract §Scene and research D5, D9:
  - `voice(step:)` equals `HueGlyphClue(step:)`, and `ring(root:)` is crosshatch or nil;
  - `segments` of ps-022, ps-041 and ps-061 give each voice's carried steps from source to end, and two segments
    have equal clues exactly when their steps are equal;
  - the cell is 0.12, the darkening 0.45 and the antialias 0.08;
  - `PrismComfortMapping.cue` maps shakePrism → shake, lockPrism → lock, flashBudget → flashBudget and none → none;
  - `beat` is 0 under Reduce Motion and the identity otherwise;
  - `notice` is the fixed line only when clues are on and the fallback is active. — Verified 2026-12-04: checks/R03-G03-07.scene-host-2.json (exit 0): 12 PrismSymphonyCluesTests pass
- [X] T-R03G0307-016 (lead) `Scene/PrismShading.swift`: a clue overload darkening the linear colour by
  1 − 0.45 · `HueGlyphClue.coverage(…)` for voices, or by the root clue's `SurfaceClue.coverage` for rings, before the
  clamp and encode. Clues off equals the existing overload bit for bit, and the look digest is unchanged
  (`--name host-shading`, the Prism look tests). — Verified 2026-12-04: checks/R03-G03-07.scene-host-2.json (exit 0): look tests and pinned look digest unchanged; clue overload equals the plain one at coverage 0 by construction (factor exactly 1)
- [X] T-R03G0307-017 [US4] (lead) `Scene/PrismSymphonyInputMap.swift`, the values of clarification 4 for the current
  settings:
  - a ring adds ", hues 0 (circle, one mark), 4 (triangle, two marks), 7 (square, two marks)";
  - a prism adds ", voice A to hue 4 (triangle, two marks)" for each voice, in voice order.

  The hue clause goes after the current-state words ("sounding" or "silent"; "place i of n" or "transfer +δ")
  and before any pending clause (analyze A1). The labels, actions, pending clause and key table are unchanged. The
  lead also updates the value expectations in `SceneTests/PrismSymphonyInteractionTests.swift` and
  `ExperienceTests/PrismSymphonyInputTests.swift` (analyze A2). The pinned interaction digest covers fingerprints and
  replay digests only, so it stays 7c525741…. — Verified 2026-12-04: checks/R03-G03-07.scene-host-2.json (exit 0): accessibilityControls and ring-value transcripts with hue clauses; interaction digest 7c525741 unchanged
- [X] T-R03G0307-018 [P] [US4] (agent G) `Experience/PrismSymphonyShaders.swift` and
  `Experience/PrismSymphonyLitDrawing.swift`:
  - `#include "vc/hueclue.glsl"`, the uniforms `u_clues`, `u_clueCell`, `u_clueAA`, `u_clueDark`, `u_clueShape` and
    `u_cluePattern`;
  - voices derive the clue per fragment from `v_uv.x · 12`, and rings use their root uniforms (−1 for none);
  - the darkening goes before the clamp and encode;
  - `setClues(_:roots:)` writes the uniforms on every part draw;
  - the beat passes through `PrismComfortMapping.beat`;
  - `u_clues` = 0 gives frames bit-identical to R03-G03-05's. — Verified 2026-12-04: checks/R03-G03-07.ios-build.json, guide-27.json, guide-27-r2.json, guide-26.json (exit 0): parity max 1/255, clues off byte-identical, lit and input stills unchanged; setCelebration(factor:) added (research Implement amendments)

## Phase 7: US5 — Calm visuals (P2)

- [X] T-R03G0307-019 [US5] (agent F, in `SceneTests/PrismSymphonyCluesTests.swift`):
  - Reduce Motion: the shake and lock cues give `.none`, `cameraTransition` is `.cut` and the beat is held at 0;
  - Reduce Flashing: `flashBudget` gives `.outlinedCounter(1.0)`, and the look's `GlowSetting.graph(reduceFlashing:
    true)` holds the flash-limit pass (the iOS graph `PrismSymphonyLitDrawing.graph(look:reduceFlashing:)` is checked
    by agent H in T-021, analyze A3);
  - the reduced celebration at 60 Hz for 2 s through `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped
    (≤ 1e-9, SC-006). — Verified 2026-12-04: checks/R03-G03-07.scene-host-2.json (exit 0): Reduce Motion, Reduce Flashing and the unclipped reduced trace (121 frames, ≤ 1e-9)

## Phase 8: Views and simulator evidence

- [X] T-R03G0307-020 [P] (agent G) `Experience/PrismSymphonyGuideViews.swift`: `PrismSymphonyLevelListView` =
  `LevelListView<PrismLevelRules>`, and `PrismSymphonyGuideView` = `GuidePanelView` with an internal `init()` using
  the prefix "ps" (the Ripple file's shape). — Verified 2026-12-04: checks/R03-G03-07.ios-build.json, guide-27-r2.json, guide-26.json (exit 0): PROBE guide-view cells=100
- [X] T-R03G0307-021 (agent H) `ExperienceTests/PrismSymphonyGuideTests.swift`:
  - views: 100 cells with labels; a locked tap reports `locked(previous:)`; `PROBE guide-view`; announcements
    replace each other; the fallback note shows under the unlit fallback with clues on;
  - clues: lit clue parity against `PrismShading` within 2/255 on ps-061; clues off byte-identical; Reduce Motion
    frames 0.5 s apart identical (SC-006); `PrismSymphonyLitDrawing.graph(look:reduceFlashing: true)` equals the
    shared reduced graph (analyze A3);
  - stills (with `VC_WRITE_STILLS`): the clue frames of ps-022, ps-041 and ps-061, a close-up of one voice segment of
    ps-061 (at least a tenth of the lit tube darkened) and the reduced celebration end frame, with SHA-256 in the log. — Verified 2026-12-04: checks/R03-G03-07.guide-27-r2.json, guide-26.json (exit 0): PrismSymphonyGuideTests 9 tests on both runtimes
- [X] T-R03G0307-022 (lead) Simulator runs of the Prism host suites, `PrismSymphonyGuideTests`,
  `PrismSymphonyLookParityTests` and `PrismSymphonyLitStillTests` on sim-27.2 (`--name guide-27`) and sim-26.5
  (`--name guide-26`). The progress digest must equal the host's. — Verified 2026-12-04: checks/R03-G03-07.guide-27-r2.json, guide-26.json (exit 0): 78 tests on each runtime; progress digest f62512a0… equals the host's
- [X] T-R03G0307-023 (lead) Stills into `docs/apps/prism-symphony/stills-guide/<runtime>/` with a SHA256SUMS file.
  Compare them with `scripts/compare_stills.py --dir docs/apps/prism-symphony/stills-guide` (`--name
  stills-compare`, SC-005, SC-008). — Verified 2026-12-04: checks/R03-G03-07.stills-compare.json (exit 0): 5 stills, 0/255, SHA256SUMS ok on both runtimes
- [ ] T-R03G0307-024 [device] After ImplementationLock-100, on D1–D3, check Prism Symphony:
  - the tutorial with VoiceOver;
  - Dynamic Type at the largest size in the level list;
  - hue clues with Differentiate Without Color;
  - Reduce Flashing and Reduce Motion.

  Evidence ids follow the device campaign's manifest. Do not update D3 from iPadOS 26.5.

## Phase 9: Polish and evidence

- [X] T-R03G0307-025 Run `--name ci-local -- swift test --package-path Packages/ExperiencesRound03` and
  `--name vc-host -- swift test --package-path Packages/VisualCore`. The Helix and Ripple progress digests must be
  unchanged. — Verified 2026-12-04: checks/R03-G03-07.ci-local.json, vc-host.json (exit 0): HarmonicHelixProgressTests and RippleClockworkProgressTests pass with their pinned digests unchanged
- [X] T-R03G0307-026 Run the reference regression in two chunks (`--name reference-1`, `--name reference-2`), since
  VisualCore and VisualCoreRendering changed. — Verified 2026-12-04: checks/R03-G03-07.reference-1.json, reference-2.json (exit 0): seven reference steps in two chunks
- [X] T-R03G0307-027 Docs:
  - the README R03-G03 row;
  - `Packages/VisualCore/README.md` (HueGlyphClue) and `Packages/VisualCoreRendering/README.md` (`vc/hueclue.glsl`,
    the panel note);
  - `docs/automatedtesting.md`;
  - the Prism package manifest with `scripts/check_package_manifest.py --experience R03-G03 --write`;
  - then run `--name docs` (`validate_docs.py`, `validate_autocreator.py`). — Verified 2026-12-04: checks/R03-G03-07.docs.json, docs-steering.json (exit 0): README R03-G03 row, VisualCore and VisualCoreRendering READMEs, automatedtesting.md; no package manifest yet (check_package_manifest knows only the packaged Helix and Ripple; Prism is packaged at its X gate)
- [X] T-R03G0307-028 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-04: checks/R03-G03-07.script-tests.json (exit 0), run alone; ledger tree unchanged
- [X] T-R03G0307-029 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal, run
  `build_catalog.py --check` as the last step (`--name catalog`), and record. — Verified 2026-12-04: converge rounds 1 (1 task, T-030) and 2 (nothing appended); sealed; checks/R03-G03-07.catalog.json (exit 0) last before record

## Dependencies

- T-001 → T-002 → Phase 2.
  - Agents A (T-004), B (T-003, T-006) and C (T-005) work in parallel; C's parity test needs A's API from the contract
    only.
  - T-007 installs them.
- D, E and F (T-008 … T-015, T-019) need T-007. G (T-018, T-020) works in parallel with D … F. H (T-021) needs D, F, G
  and T-016.
- T-017 follows T-015. T-022 and T-023 follow T-021. Phase 9 comes last.

## Parallel example

- **Round 1:** agents A, B and C in one message.
- **Round 2,** after T-007: agents D, E, F and G in one message, then agent H once G's files are installed.

The lead installs, builds, runs, ticks and commits.

## Implementation strategy

1. The shared hue-glyph clue and its GPU twin come first; their parity is the first proof.
2. Then Prism US2 and US3 on the host.
3. Then US1.
4. Then the clues, the spoken hues and the comfort (US4, US5).
5. Finally, the views with the stills.

## Phase 10: Convergence

- [X] T-R03G0307-030 (lead) Add `settingsLeavePlayAndProgressUnchanged` to
  `SceneTests/PrismSymphonyCluesTests.swift`: on ps-001, ps-041 and ps-061 at a played state, resolve every
  `GuideSettings` (tutorial on/off × clues on/off/system) with every system flag, build the clue set, comfort and
  tutorial view for each, and check that the play fingerprint, move count, status and the progress's canonical bytes
  are unchanged; acceptance `--name scene-host-3 -- swift test --package-path Packages/ExperiencesRound03 --filter
  PrismSymphonyCluesTests` per FR-R03G0307-012 (partial) — Verified 2026-12-04: checks/R03-G03-07.scene-host-3.json (exit 0): settingsLeavePlayAndProgressUnchanged, 216 reads, play state and progress bytes unchanged
