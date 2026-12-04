# Tasks: R03-G04-07 — Harmonic Archipelago: Onboarding, progression and accessibility

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/guide.md](contracts/guide.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G04-07 --name <check> -- <command>`, with
  relative paths only and a new name for every run.
- **Commits:** commit after each task with explicit paths and no trailers; push to `origin main` after
  `scripts/prepush_scan.py` passes. The API baseline goes with the source that adds new public declarations.
- **Order:** write the tests before the code they prove. Agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns:
    - `Packages/VisualCore/Sources/VisualCoreScenes/SphereFraming.swift`,
      `Packages/ExperiencesRound03/Package.swift`, `HarmonicHelix/Experience/HarmonicHelixShaders.swift` and
      `RippleClockwork/Experience/RippleClockworkShaders.swift`;
    - `Scene/ArchipelagoShading.swift`, `Scene/HarmonicArchipelagoInputMap.swift`,
      `Scene/HarmonicArchipelagoInteraction.swift`, and the value expectations in
      `SceneTests/HarmonicArchipelagoInteractionTests.swift` and `ExperienceTests/HarmonicArchipelagoInputTests.swift`;
    - the API baselines under `docs/api/`, the Archipelago package manifest, the stills under
      `docs/apps/harmonic-archipelago/stills-guide/`, and the pinned digests (set after two agreeing host runs);
    - the documents, every run and every commit.
  - Agent A drafts `Packages/VisualCore/Tests/VisualCoreScenesTests/SphereFramingAspectTests.swift`.
  - Agent B drafts `Packages/VisualCoreRendering/Sources/VisualCoreRendering/SurfaceClueUniforms.swift` and
    `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/SurfaceClueUniformsTests.swift`.
  - Agent C drafts `Core/HarmonicArchipelagoProgress.swift`, `Core/HarmonicArchipelagoTutorial.swift` and
    `Core/HarmonicArchipelagoFeedback.swift`.
  - Agent D drafts `CoreTests/HarmonicArchipelagoProgressTests.swift`,
    `CoreTests/HarmonicArchipelagoTutorialTests.swift`, `CoreTests/HarmonicArchipelagoFeedbackTests.swift` and
    `CoreTests/Fixtures/progress-fixtures.json`.
  - Agent E drafts `Scene/HarmonicArchipelagoClues.swift` and `SceneTests/HarmonicArchipelagoCluesTests.swift`.
  - Agent F drafts `SceneTests/HarmonicArchipelagoFirstViewTests.swift`.
  - Agent G drafts `Experience/HarmonicArchipelagoShaders.swift`, `Experience/HarmonicArchipelagoLitDrawing.swift` and
    `Experience/HarmonicArchipelagoGuideViews.swift`.
  - Agent H drafts `ExperienceTests/HarmonicArchipelagoGuideTests.swift`.
  - Agents draft in `scratchpad/r03-g04-07/<letter>/`. They never build, run tests or commit.
- **Fixtures and seeds:** the R03-G04-03 curriculum (its manifest seed, unchanged) and fixed JSON fixtures. The models
  read no random source, so there is no other seed. The still levels are ha-021 (a shared island), ha-041 (crossing
  bridges) and ha-081 (drift); the portrait still is ha-041 at 390 × 844.
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks. No placeholder levels and no
  open-ended generation runs.
- **Paths:** `Core`, `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/HarmonicArchipelago/` unless a full path is given.

## Phase 1: Setup

- [X] T-R03G0407-001 Baseline: ExperiencesRound03, VisualCore and VisualCoreRendering are at R03-G04-06's record
  (c9a3800ba; interaction-27, interaction-26 and the closing checks exit 0). There is no rerun on an unchanged commit.
  Re-read the Prism -07 lessons (convergence T-030: settings leave play and progress unchanged). Expected: `git diff
  c9a3800ba..HEAD -- Packages` is empty. — Verified 2026-12-04: git diff c9a3800ba..HEAD -- Packages empty (R03-G04-06 record c9a3800ba; interaction-27, interaction-26 and closing checks exit 0); Prism -07 lessons I1-I5 and T-030 re-read
- [X] T-R03G0407-002 (lead) `Packages/ExperiencesRound03/Package.swift`: HarmonicArchipelagoScene and its tests gain
  `.product(name: "VisualCoreExperience", package: visualCore)` (comfort, accessibility choice); Core already has
  VisualCoreSimulation and Experience already has VisualCoreUI (plan A3); HarmonicArchipelagoCoreTests gains
  `resources: [.copy("Fixtures")]`. Expected: `swift build --build-tests --package-path
  Packages/ExperiencesRound03` on the host (`--name host-build`). — Verified 2026-12-04: host-build exit 0 (swift build
  --build-tests); the CoreTests Fixtures resource is found by core-host-2.

## Phase 2: Foundational (shared VisualCore)

- [X] T-R03G0407-003 [P] (agent A) `SphereFramingAspectTests.swift` (write first), per contract §VisualCoreScenes:
  - for aspects 1, 1.5, 2.164 (844 ÷ 390), ∞, NaN, 0 and −1, the three functions equal the two-argument functions
    bit for bit (camera fields and limits);
  - at 390 ÷ 844 the distance is 2.2 r · sin(π/6) ÷ sin(atan(tan(π/6) · a)) within 1e-12 (about 4.27 r), far is
    d + 1.8 r, and the limits hold distance 1.2 r … max(4 r, d · 4 ÷ 2.2) with authored distance d;
  - a = 0.1 gives the a = 0.25 result (clamp); the distance is non-increasing over a = 0.25 … 1 in steps of 0.05;
  - the camera lies inside its limits, and the sphere's projected horizontal half-angle at the first view is at most
    the vertical one at a = 1, for radii 0.01, 1 and 250,000. — Verified 2026-12-04: checks/R03-G04-07.shared-host.json (exit 0): SphereFramingAspectTests 7 tests (6 drafted plus the 550,000 cap for very large spheres, found by agent A)
- [X] T-R03G0407-004 (lead) `SphereFraming.swift`: `authoredDistance(radius:aspect:)`,
  `authoredCamera(centre:radius:aspect:)` and `orbitLimits(centre:radius:aspect:)` per research D1, with `///` docs
  (range, cost, determinism); the two-argument functions are unchanged. — Verified 2026-12-04: checks/R03-G04-07.shared-host.json (exit 0): authoredDistance, authoredCamera and orbitLimits with aspect, adaptedAspect, maximumAuthoredDistance 550,000; SphereFramingTests unchanged
- [X] T-R03G0407-005 [P] (agent B) `SurfaceClueUniforms.swift` per contract §VisualCoreRendering and research D2 (the
  body of Helix's `setClue`), and `SurfaceClueUniformsTests.swift`: on an offscreen program with the four uniforms, a
  clue with cell 0.3 writes on 1, shape, pattern and 0.3; a nil shape, cell 0, a negative and a NaN cell write 0, 0,
  0, 0; a program without the uniforms is unaffected (no GL error). — Verified 2026-12-04: checks/R03-G04-07.shared-27.json, shared-26.json (exit 0): SurfaceClueUniformsTests 4 tests on both runtimes
- [X] T-R03G0407-006 (lead) Install A and B; Helix's and Ripple's `setClue` delegate to `SurfaceClueUniforms.write`.
  Then run:
  - `--name shared-host -- swift test --package-path Packages/VisualCore --filter SphereFraming`;
  - `--name shared-27` and `--name shared-26` with `scripts/xcodebuild_package.py --package
    Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2|sim-26.5 --action test
    --only-testing VisualCoreRenderingTests/SurfaceClueUniformsTests`;
  - `--name adopters-27`: the Helix and Ripple look parity and lit still suites on sim-27.2, unchanged;
  - update the API baselines with `scripts/check_public_api.py --update` and run `scripts/check_documented_api.py`
    (`--name api-baseline`). — Verified 2026-12-04: shared-host, shared-27, shared-26, adopters-27 (Helix 18 and Ripple 20 look parity, lit still and guide tests unchanged), api-baseline (12 new lines); api-documented-scenes and api-documented-rendering (exit 0; the first try api-documented-shared exited 2 for a missing --sources argument and is not evidence)

## Phase 3: US1 — Learn by playing (P1)

**Goal**: the four-step tutorial and the idea cards. **Independent test**: a scripted action list for ha-001 and
ha-002 drives the instruction sequence.

- [X] T-R03G0407-007 [P] [US1] (agent D) `CoreTests/HarmonicArchipelagoTutorialTests.swift` (write first):
  - the contract id is `harmonic-archipelago-basics`, with steps `tune`, `check`, `back` and `free` and the US1 texts;
  - a transcript (accepted tune, refused tune on a fixed control (`fixedIsland`), undo, commit solving ha-001, a
    solve of ha-002, acknowledge) shows each instruction once and ends finished;
  - refusals, undo, redo, restart and commit advance nothing (SC-001);
  - `restore(step:)` works for 0 … 4;
  - instructions appear only on ha-001 and ha-002, and only when enabled;
  - the 8 card levels give their catalog note once, and the `oneBridge` and `tuneBack` levels have no card. — Verified
    2026-12-04: core-host-2 exit 0, HarmonicArchipelagoTutorialTests passed (25 tests in 3 suites).
- [X] T-R03G0407-008 [P] [US1] (agent C) `Core/HarmonicArchipelagoTutorial.swift` per contract and research D7. —
  Verified 2026-12-04: core-host-2 exit 0 (the Tutorial suite against this source).

## Phase 4: US2 — Choose a level (P1)

**Goal**: Archipelago's progress rules and list. **Independent test**: solve sequences against the rule.

- [X] T-R03G0407-009 [P] [US2] (agent D) `CoreTests/Fixtures/progress-fixtures.json` (schema 1):
  - 6 solve sequences with their expected open sets (fresh; chain 1 … 5; 10 of band 1 skipping ha-020; all 100; a
    band-4 skip; unaided marks);
  - 6 valid progresses with their digests, which the lead fills in after two agreeing host runs;
  - 5 malformed inputs: `schema(2)`, `unknownLevel("ha-101")`, `duplicate`, `unaidedNotSolved` and
    `tutorialStep(5)`. — Verified 2026-12-04: core-host-2 exit 0; 6 digests pinned (equal to an independent hashlib
    SHA-256), combined 63bcc057… in core-host and core-host-2.
- [X] T-R03G0407-010 [P] [US2] (agent D) `CoreTests/HarmonicArchipelagoProgressTests.swift` (write first):
  - the rule over every prefix (SC-002);
  - the `ArchipelagoLevelRules` values ("ha-", 100, 20, 10, 4, the cards ha-021 ha-022 ha-041 ha-042 ha-061 ha-062
    ha-081 ha-082, "r3-g04.progress", "Every bridge holds"), with the cards checked against the curriculum ideas;
  - `PROBE progress-digest <hex>`, the 6 digests and the 5 refusals (SC-007);
  - the list labels ("Level 23, band 2, solved, unaided"). — Verified 2026-12-04: core-host-2 exit 0,
    HarmonicArchipelagoProgressTests passed with the pinned digests.
- [X] T-R03G0407-011 [P] [US2] (agent C) `Core/HarmonicArchipelagoProgress.swift`: `ArchipelagoLevelRules`,
  `ArchipelagoProgress` and `ArchipelagoLevelList` per research D3. — Verified 2026-12-04: core-host-2 exit 0 (the
  Progress suite against this source).

## Phase 5: US3 — Understand what happened (P1)

**Goal**: status sentences and hints. **Independent test**: one state per outcome, and hints on all 100 levels.

- [X] T-R03G0407-012 [P] [US3] (agent D) `CoreTests/HarmonicArchipelagoFeedbackTests.swift` (write first):
  - 6 of 6 sentences from constructed states (SC-003) with the exact US3 texts, and the tick clause on ha-081 (drift)
    from `HarmonicArchipelagoField.judge(_:settings:).failingTick` (plan A2);
    `playing` gives nil;
  - hint levels 1 … 3 on ha-001, ha-041 and ha-081 name the witness's island, control, direction and target (place
    counted from 1, tunes the shorter way round);
  - on all 100 levels from their start, applying the level-3 hint as one set and checking, repeatedly, solves the
    level within its budget (SC-004, `PROBE hint-solves 100/100`);
  - the ready, not-enough-moves, solved, failed and undecided sentences;
  - a hint never names a fixed control and never changes the fingerprint or the move count. — Verified 2026-12-04:
    core-host-2 exit 0, HarmonicArchipelagoFeedbackTests passed; PROBE hint-solves 100/100.
- [X] T-R03G0407-013 [P] [US3] (agent C) `Core/HarmonicArchipelagoFeedback.swift` per contract and research D5, D6. —
  Verified 2026-12-04: core-host-2 exit 0 (the Feedback suite against this source); names per plan I3.

## Phase 6: US4 — Play without colour (P1)

**Goal**: clues in the lit path, the fallback notice and the spoken verdicts. **Independent test**: the CPU twin and
the greyscale stills.

- [X] T-R03G0407-014 [P] [US4] (agent E) `SceneTests/HarmonicArchipelagoCluesTests.swift` (write first) and
  `Scene/HarmonicArchipelagoClues.swift` per contract §Scene and research D4, D8:
  - membrane b has shape [circle, triangle, square, diamond, star][b], solid when held and stripes when unsafe in the
    given setting; stones dots, with the stone part index taken as its bridge (only bridges with stones have a
    stone part, plan A5, I1); the one storm part (index 0) plus crosshatched; islands nil;
  - on ha-021, ha-041 and ha-081, two membranes have equal clues exactly when they are the same bridge in the same
    verdict; no membrane or stone is crosshatched;
  - cells: membrane 0.30; stones 0.5 × the smallest stone radius of the bridge; storms 0.5 × the smallest capsule
    radius; darkening 0.45; antialias 0.08;
  - `ArchipelagoComfortMapping.cue`: shakeIsland → shake, lockIsland → lock, flashBudget → flashBudget, none → none;
  - the fallback notice is "Bridge marks need the full renderer." only with clues on and the fallback active;
  - `settingsLeavePlayAndProgressUnchanged`: on ha-001, ha-041 and ha-081 every `GuideSettings` resolution with every
    system flag leaves the play fingerprint, move count, status and progress bytes unchanged (FR-011). — Verified
    2026-12-04: scene-host-2 exit 0, HarmonicArchipelagoCluesTests passed; PROBE ha-clue-bridges levels=100 bridges=300.
- [X] T-R03G0407-015 (lead) `Scene/ArchipelagoShading.swift`: a clue overload darkening the linear colour by
  1 − 0.45 · `SurfaceClue.coverage(…)` before clamp and encode. No clue equals the existing overload bit for bit, and
  the look digest is unchanged (`--name host-shading`, the Archipelago look tests). — Verified 2026-12-04: scene-host-2
  exit 0 (the Archipelago look tests, run there instead of a separate host-shading run); plan I5.
- [X] T-R03G0407-016 [US4] (lead) `Scene/HarmonicArchipelagoInputMap.swift`: an island's value adds "; bridges: " and
  each touching bridge's number and `bridgeReading` state words in bridge order, joined by "; " (clarification 4),
  after the R03-G04-06 value and pending clause; labels, actions, bridge elements and key table unchanged. The lead
  updates the value expectations in `SceneTests/HarmonicArchipelagoInteractionTests.swift` and
  `ExperienceTests/HarmonicArchipelagoInputTests.swift`; the pinned interaction digest 6c8c95e1… stays. — Verified
  2026-12-04: scene-host-2 exit 0; interaction digest 6c8c95e1… unchanged; island clause at the bridge elements' setting
  (plan I2); the iOS input test compares against control.value and needed no edit.
- [X] T-R03G0407-017 [P] [US4] (agent G) `Experience/HarmonicArchipelagoShaders.swift` and
  `Experience/HarmonicArchipelagoLitDrawing.swift`:
  - `#include "vc/clue3d.glsl"` and the four `SurfaceClueUniforms` uniforms in the membrane, stone and storm classes;
  - the darkening behind `if (u_clueOn > 0.5)` before clamp and encode;
  - `setClues(level:on:)` with the drawn setting, written by `SurfaceClueUniforms.write` on every part draw (islands
    write off); `setCelebration(factor:)` clamped to 1 … 2;
  - clues off gives frames bit-identical to R03-G04-05's. — Verified 2026-12-04: guide-27-r2 and guide-26-r2 exit 0;
    PROBE guide-clue-parity max=1 on membrane-holds, membrane-unsafe and stone; PROBE guide-clues-off equal=true.

## Phase 7: US5 — Calm visuals and a full first view (P2)

- [X] T-R03G0407-018 [US5] (agent E, in `SceneTests/HarmonicArchipelagoCluesTests.swift`):
  - Reduce Motion: the shake and lock cues give `.none`, `cameraTransition` is `.cut`, the beat and membrane tick are
    held at 0;
  - Reduce Flashing: `flashBudget` gives `.outlinedCounter(1.0)`, and `GlowSetting.graph(reduceFlashing: true)` holds
    the flash-limit pass;
  - the reduced celebration at 60 Hz for 2 s through `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped
    (≤ 1e-9, SC-006). — Verified 2026-12-04: scene-host-2 exit 0 (the Clues suite); PROBE ha-flash-trace reduced
    maxDifference=0.0.
- [X] T-R03G0407-019 [US5] (lead) `Scene/HarmonicArchipelagoInteraction.swift`: `init(level:snapshot:settings:aspect:)`
  with `aspect` default 1 and the limits from `orbitLimits(centre:radius:aspect:)`; a viewport change with a new
  aspect re-frames only while the orbit is at its authored view (research D9). The R03-G04-06 transcripts and digest
  stay unchanged (`--name scene-host`). — Verified 2026-12-04: scene-host-2 exit 0; Interaction transcripts and digest
  6c8c95e1… unchanged.
- [X] T-R03G0407-020 [P] [US5] (agent F) `SceneTests/HarmonicArchipelagoFirstViewTests.swift` (write first):
  - on all 100 levels at 390 × 844 and 844 × 390, every island's crown centre projects at least 22 points inside
    every edge of the first view (`PROBE first-view 200/200`, SC-008);
  - at a square view the interaction's camera equals `SphereFraming.authoredCamera(centre:radius:)` bit for bit;
  - reset view returns to the first view; a moved camera is kept on a viewport change;
  - the island values of ha-041 carry the bridge clause with the exact words of clarification 4. — Verified 2026-12-04:
    scene-host-2 exit 0, HarmonicArchipelagoFirstViewTests passed; PROBE first-view 200/200.

## Phase 8: Views and simulator evidence

- [X] T-R03G0407-021 [P] (agent G) `Experience/HarmonicArchipelagoGuideViews.swift`:
  `HarmonicArchipelagoLevelListView` = `LevelListView<ArchipelagoLevelRules>`, and `HarmonicArchipelagoGuideView` =
  `GuidePanelView` with an internal `init()` using the prefix "ha" (the Prism file's shape). — Verified 2026-12-04:
  ios-build exit 0; guide-27-r2 and guide-26-r2 exit 0 (PROBE guide-view cells=100 locked=99).
- [X] T-R03G0407-022 (agent H) `ExperienceTests/HarmonicArchipelagoGuideTests.swift`:
  - views: 100 cells with labels; a locked tap reports `locked(previous:)`; `PROBE guide-view`; announcements replace
    each other; the fallback note shows under the unlit fallback with clues on;
  - clues: lit clue parity against `ArchipelagoShading` within 2/255 on ha-041; clues off byte-identical; Reduce Motion
    frames 0.5 s apart identical (SC-006); `HarmonicArchipelagoLitDrawing.graph(look:reduceFlashing: true)` equals the
    shared reduced graph; `PROBE progress-digest` equals the host's;
  - stills (with `VC_WRITE_STILLS`): the clue frames of ha-021, ha-041 and ha-081, the reduced celebration end frame
    of ha-001 and the first view of ha-041 at 390 × 844, with SHA-256 in the log. — Verified 2026-12-04: guide-27-r2 and
    guide-26-r2 exit 0 (90 tests each run); PROBE guide-motion equal=true; progress digest 63bcc057… equal to the host's
    on both runtimes; first run guide-27 exit 65 fixed by plan I7 (input-27 exit 0).
- [X] T-R03G0407-023 (lead) Simulator runs of `HarmonicArchipelagoGuideTests`, `HarmonicArchipelagoLookParityTests`,
  `HarmonicArchipelagoLitStillTests` and `HarmonicArchipelagoInputTests` on sim-27.2 (`--name guide-27`) and sim-26.5
  (`--name guide-26`). The progress digest must equal the host's; the lit and input stills are unchanged. — Verified
  2026-12-04: guide-27-r2 and guide-26-r2 exit 0 (Guide, Input, LookParity and LitStill suites with the Archipelago Core
  and Scene suites); the 17 lit and input still digests of guide-27-r2 equal the committed stills-lit and stills-input
  files.
- [X] T-R03G0407-024 (lead) Stills into `docs/apps/harmonic-archipelago/stills-guide/<runtime>/` with a SHA256SUMS
  file. Compare them with `scripts/compare_stills.py --dir docs/apps/harmonic-archipelago/stills-guide` (`--name
  stills-compare`, SC-005, SC-008). — Verified 2026-12-04: 5 stills per runtime with SHA256SUMS in
  docs/apps/harmonic-archipelago/stills-guide; stills-compare exit 0, worst 0/255.
- [ ] T-R03G0407-025 [device] After ImplementationLock-100, on D1–D3, check Harmonic Archipelago:
  - the tutorial with VoiceOver;
  - Dynamic Type at the largest size in the level list;
  - bridge clues with Differentiate Without Color;
  - Reduce Flashing and Reduce Motion;
  - the portrait first view on the phone.

  Evidence ids follow the device campaign's manifest. Do not update D3 from iPadOS 26.5.

## Phase 9: Polish and evidence

- [X] T-R03G0407-026 Run `--name ci-local-a -- swift test --package-path Packages/ExperiencesRound03 --filter
  HarmonicArchipelago`, `--name ci-local-b` with `--filter "HarmonicHelix|PrismSymphony|RippleClockwork"` and `--name
  vc-host -- swift test --package-path Packages/VisualCore`. The Helix, Ripple and Prism progress digests and framing
  pins must be unchanged. — Verified 2026-12-04: ci-local-a exit 0 (153 tests), ci-local-b exit 0 (122 tests, the Helix,
  Ripple and Prism pinned digests and framing tests unchanged), vc-host exit 0.
- [X] T-R03G0407-027 Run `scripts/check_public_api.py` (`--name api-check`) and `scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/HarmonicArchipelago` (`--name api-documented`). — Verified 2026-12-04: api-check
  exit 0; api-documented exit 0 (with --sources).
- [X] T-R03G0407-028 Run the reference regression in two chunks (`--name reference-1`, `--name reference-2`), since
  VisualCore and VisualCoreRendering changed. — Verified 2026-12-04: reference-1 exit 0, reference-2 exit 0.
- [X] T-R03G0407-029 Docs:
  - the README R03-G04 row;
  - `Packages/VisualCore/README.md` (the aspect-aware framing) and `Packages/VisualCoreRendering/README.md`
    (`SurfaceClueUniforms`);
  - `docs/automatedtesting.md`;
  - the package manifests with `scripts/check_package_manifest.py --experience r03-g04.harmonic-archipelago --write`
    (and r03-g01, r03-g02 for the delegating shaders);
  - then run `--name docs` (`validate_docs.py`, `validate_autocreator.py`). — Verified 2026-12-04: VisualCore and
    VisualCoreRendering READMEs and docs/automatedtesting.md updated; Helix and Ripple manifests rewritten (PASS, Prism
    PASS; g04 has no package manifest yet: the script knows only g01-g03); docs and docs-steering exit 0; the README
    R03-G04 row states the pass in the record commit, as at R03-G04-06.
- [X] T-R03G0407-030 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-04: script-tests exit 0, run alone (ledger tree unchanged).
- [X] T-R03G0407-031 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal, run
  `build_catalog.py --check` as the last step (`--name catalog`), and record. — Verified 2026-12-04: converge round 1 appended T-032 (implemented, docs-converge-2 exit 0); converge round 2 appended nothing; catalog exit 0 as the last check.

## Dependencies

- T-001 → T-002 → Phase 2.
  - Agent A (T-003) and agent B (T-005) work in parallel; the lead writes T-004 meanwhile.
  - T-006 installs them.
- C, D, E and F (T-007 … T-014, T-018, T-020) need T-002 only (F also T-004). G (T-017, T-021) needs B's API from the
  contract. H (T-022) needs C, E, G and T-015.
- T-016 follows T-014; T-019 follows T-004. T-023 and T-024 follow T-022. Phase 9 comes last.

## Parallel example

- **Round 1:** agents A and B in one message, while the lead writes `SphereFraming`.
- **Round 2,** after T-006: agents C, D, E, F and G in one message, then agent H once G's files are installed.

The lead installs, builds, runs, ticks and commits.

## Implementation strategy

1. The shared framing and clue uniform writer come first; their bit-equality is the first proof.
2. Then Archipelago US2 and US3 on the host.
3. Then US1.
4. Then the clues, the spoken verdicts, the comfort and the first view (US4, US5).
5. Finally, the views with the stills.

## Phase 10: Convergence

- [X] T-R03G0407-032 Bring `contracts/guide.md` and `data-model.md` up to the built API: `SphereFraming`
  `maximumAuthoredDistance` (550,000), `minimumAspect` (0.25) and `adaptedAspect(_:)`, and the public
  `HarmonicArchipelagoInteraction.reframe(viewport:)` with the input view's layout framing, per plan I7 and FR-012
  (partial). Expected: `--name docs-converge` (`validate_docs.py`) exit 0. — Verified 2026-12-04: contract and data model list maximumAuthoredDistance, minimumAspect, adaptedAspect(_:) and the public reframe(viewport:) with the layout framing; docs-converge-2 exit 0.
