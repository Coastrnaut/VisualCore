# Tasks: R03-G07-06 — Bessel Fountain: Touch and spatial interaction

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/interaction.md](contracts/interaction.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G07-06 --name <check> -- <command>`
  (relative paths only; every check name new).
- **Commits:** commit after each task with explicit paths and no trailers; `prepush_scan.py` passes before each push
  to `origin main`.
- **Order:** write the tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `BesselFountain/Scene/FountainShading.swift`,
    `BesselFountain/Scene/BesselFountainLook.swift`, `BesselFountain/SceneTests/BesselFountainLookTests.swift`,
    `docs/api/visualcore-public-api.txt`, every package manifest, the stills under
    `docs/apps/bessel-fountain/stills-input/`, the pinned interaction digest (set after two agreeing host runs), the
    documents, every run and every commit.
  - Agent A drafts L1–L4, L6, L7, L9 in `Packages/VisualCore/Sources/VisualCoreScenes/`: the new `SceneHitSplit.swift`,
    `SceneNearest.swift`, `SceneAnnouncements+Numbers.swift`, `TwistGestureOutput+Start.swift`,
    `VertexCode+Triangles.swift`, the addition `unitStep` to `SteppedCommit.swift`, and the tests
    `SceneHitSplitTests.swift`, `SceneNearestTests.swift`, `SceneAnnouncementsNumbersTests.swift`,
    `TwistGestureStartTests.swift`, `SteppedCommitUnitStepTests.swift`, `VertexCodeTrianglesTests.swift` in
    `Packages/VisualCore/Tests/VisualCoreScenesTests/`.
  - Agent B drafts L8: the addition to `Packages/VisualCore/Sources/VisualCoreScenes/SelectionHighlight.swift`, the test
    `SelectionHighlightRangeTests.swift`, `Packages/VisualCoreRendering/Sources/VisualCoreRendering/
    HighlightUniforms.swift`, `…/GLSL/vc/highlight.glsl` and the range cases in
    `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/HighlightUniformsTests.swift`.
  - Agent B2 drafts L5: `Packages/VisualCoreRendering/Sources/VisualCoreUI/SceneInteractionView.swift` (additions:
    `TwistSelectionOutput`, the default `isQuiet`) and its cases in
    `Packages/VisualCoreRendering/Tests/VisualCoreUITests/SceneInteractionViewTests.swift`.
  - Agent C1 (after A, B2 installed) drafts the adoptions in `HarmonicArchipelago/Scene/HarmonicArchipelago{Picking,
    InputMap,Interaction}.swift`, `HarmonicArchipelago/Experience/HarmonicArchipelagoInputView.swift`,
    `PrismSymphony/Scene/PrismSymphony{Picking,InputMap,Interaction}.swift` and
    `PrismSymphony/Experience/PrismSymphonyInputView.swift`.
  - Agent C2 (after A, B2 installed) drafts the adoptions in `RippleClockwork/Scene/RippleClockwork{InputMap,
    Interaction}.swift`, `RippleClockwork/Experience/RippleClockworkInputView.swift`,
    `HarmonicHelix/Scene/HarmonicHelix{InputMap,Interaction}.swift`,
    `HarmonicHelix/Experience/HarmonicHelixInputView.swift` and
    `ColorAlchemySpires/Scene/ColorAlchemySpiresPicking.swift`.
  - Agent C3 (after A, B2 installed) drafts the adoptions in `GradientLocksmith/Scene/GradientLocksmith{Picking,
    Interaction}.swift` and `GradientLocksmith/Experience/GradientLocksmithInputView.swift`.
  - Agent D (after A installed) drafts `BesselFountain/Scene/BesselFountain{Picking,Interaction,InputMap}.swift`.
  - Agent E drafts `BesselFountain/SceneTests/BesselFountainInteractionTests.swift` and
    `BesselFountain/SceneTests/Fixtures/interaction-transcripts.json`.
  - Agent F (after B, B2, D installed) drafts `BesselFountain/Experience/BesselFountainInputView.swift` and the
    highlight edits in `BesselFountain/Experience/BesselFountainLitDrawing.swift` and
    `BesselFountain/Experience/BesselFountainShaders.swift`.
  - Agent G drafts `BesselFountain/ExperienceTests/BesselFountainInputTests.swift` and the highlight cases in
    `BesselFountain/ExperienceTests/BesselFountainLookParityTests.swift`.
- **Fixtures:** the R03-G07-03 curriculum levels bf-001, bf-021, bf-041 and bf-081 at their start settings (bf-041 and
  bf-081 have crowns and beads in front of the sheet in the authored view); bf-061 for the reading agreement.
  Transcripts are fixed JSON with synthetic timestamps; sweeps are expanded by the test from the dial's projected pick
  point; picking points lie on a fixed 8 × 8 lattice. Nothing is random and no seed is needed.
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks. No placeholder levels and no
  open-ended generation runs.
- **Paths:** game paths are under `Packages/ExperiencesRound03/` unless a full path is given.

## Phase 1: Setup

- [X] T-R03G0706-001 Baseline: VisualCore, VisualCoreRendering and ExperiencesRound03 must be unchanged since the
  R03-G07-05 record (c92a857d7; `git diff --stat c92a857d7 -- Packages` empty). Do not rerun tests on an unchanged
  commit. — Verified 2026-12-06: `git diff --stat c92a857d7 -- Packages` empty at 2b6283a9e (before any implement edit); no rerun on the unchanged commit.
- [X] T-R03G0706-002 (lead) `Packages/ExperiencesRound03/Package.swift`:
  - add `resources: [.copy("Fixtures")]` to `BesselFountainSceneTests`;
  - add `VisualCoreUI` (`condition: .when(platforms: [.iOS])`) to `BesselFountainExperience` and its tests.

  Expected: `swift build --build-tests --package-path Packages/ExperiencesRound03` succeeds (`--name host-build`). The
  Fixtures folder is committed with T-015's transcripts before any push. — Verified 2026-12-06: manifest edited (BesselFountainSceneTests resources Fixtures; VisualCoreUI on iOS for the experience and its tests); `host-build` exit 0. The Fixtures folder is committed with T-012's transcripts before any push.

## Phase 2: Foundational (lifts L1–L9 and adoptions; block every story)

- [X] T-R03G0706-003 [P] (agent A) L1–L4, L6, L7, L9 tests, written first:
  - `SceneHitSplitTests`: `isUpper` at, below and above the height (boundary upper), non-finite false; `upper` returns
    `fallbackUpper` for a fallback hit; equal to Archipelago's `isCrown` on its four fixture levels' lattice hits;
  - `SceneNearestTests`: Double and `Vec3` forms (ties lower, empty and non-finite nil, non-finite entries skipped),
    spans (inside 0, outside nearest end, ties lower), `radial`;
  - `SceneAnnouncementsNumbersTests`: `minusSign` U+2212; `signed` for −3 … 3 ("+0"); `decimal` for 1.25, −0.5, −0,
    1/3, 12.0, NaN, places 0 … 3;
  - `TwistGestureStartTests`: select followed by pending of the same control true; other controls, last index, out of
    range false;
  - `SteppedCommitUnitStepTests`: ±1 for counts ±1 over places 2 … 7 and every current; nil for 0, `.set` counts and
    invalid inputs;
  - `VertexCodeTrianglesTests`: a coded test mesh with codes 0 … 4 at scales 16 and 32; ranges of one and several
    codes; an empty range result. — Verified 2026-12-06: visualcore-lifts-a exit 0 (35 tests in 6 suites: SceneHitSplitTests, SceneNearestTests, SceneAnnouncementsNumbersTests, TwistGestureStartTests, SteppedCommitUnitStepTests, VertexCodeTrianglesTests; earlier games' bodies compared verbatim)
- [X] T-R03G0706-004 (agent A) L1–L4, L6, L7, L9 sources per contract with `///` docs. Expected: T-003 passes
  (`--name visualcore-lifts-a`). — Verified 2026-12-06: visualcore-lifts-a exit 0; sources SceneHitSplit, SceneNearest, SceneAnnouncements+Numbers, TwistGestureOutput+Start, VertexCode+Triangles, SteppedCommit.unitStep with /// docs; contract and plan implement amendments for L1 (y only), L2 (Prism keeps its body), L4 (ties to even), L7 (commit mapping only)
- [X] T-R03G0706-005 [P] (agent B) L8 tests: `SelectionHighlightRangeTests` (host): `covered(strength:low:high:code:)`
  equals `covered(strength:want:code:)` when low = high on a 6 × 6 × 6 grid, covers low … high inclusive after
  rounding, whole part for low < 0, 0 for a non-positive or NaN strength; `HighlightUniformsTests` (iOS simulator):
  `codeHigh` name, the written values of `set(_:strength:codes:)`, GPU parity of `vc_highlightCoveredRange` with the
  twin on a 4 × 4 × 4 grid (exact), and `vc_highlightCovered` parity unchanged. — Verified 2026-12-06: highlight-range-host exit 0 (18 tests in 3 suites: SelectionHighlightRangeTests incl. the 6×6×6 equality grid); vcr-27 and vcr-26 exit 0 (HighlightUniformsTests 9 tests incl. GPU parity of vc_highlightCoveredRange, PROBE highlight-range-parity 0, and the unchanged vc_highlightCovered parity)
- [X] T-R03G0706-006 (agent B) L8 sources. Expected: T-005 passes on the host (`--name highlight-range-host`) and on
  sim-27.2 and sim-26.5 (`--name vcr-27`, `vcr-26`, with `ShaderBundleTests`); Gradient Locksmith's
  `GradientLocksmithLookParityTests` and lit still classes, whose variants include `vc/highlight.glsl`, pass unchanged
  on both runtimes (`--name gl-include-27`, `gl-include-26`; analysis A4). — Verified 2026-12-06: highlight-range-host, vcr-27, vcr-26 exit 0 (ShaderBundleTests 2 tests incl. every include alone and together); gl-include-27 and gl-include-26 exit 0 (GradientLocksmithLookParityTests and GradientLocksmithLitStillTests, 18 tests each, unchanged)
- [X] T-R03G0706-007 [P] (agent B2) L5 tests in `SceneInteractionViewTests`: a fake driver whose output conforms to
  `TwistSelectionOutput` gets the default `isQuiet` (quiet only with no actions, no camera change, no feedback and
  unchanged selection and pending); a driver that declares its own `isQuiet` keeps it. — Verified 2026-12-06: quiet-27 and quiet-26 exit 0 (TwistSelectionQuietTests, 4 tests: nothing new is quiet, each of 7 field toggles not quiet, isEventless ignores selection and pending, a driver's own isQuiet kept)
- [X] T-R03G0706-008 (agent B2) L5 source. Expected: T-007 passes on both runtimes (in `vcr-27`, `vcr-26`). — Verified 2026-12-06: TwistSelectionOutput.swift (new file in VisualCoreUI; SceneInteractionView.swift unchanged); vcr-27, vcr-26 exit 0 (SceneInteractionViewTests 13 unchanged) and quiet-27, quiet-26 exit 0; contract amended to feedback: [Feedback]
- [X] T-R03G0706-009 (agents C1, C2, C3, after T-004 and T-008) Adopt L1–L3, L5–L7 in the six games, removing each
  copy named in research D8 (Prism's `occurrence` only if its pinned digests stay equal; else it keeps its body and the
  reason is recorded in plan.md). Expected: every adopter's host tests pass unchanged (`--name adopt-host-a`,
  `adopt-host-b`, the ci-local filters); the adopters' `*InputTests` and `*InteractionTests` on both runtimes
  (`--name adopt-sim-27`, `adopt-sim-26`); every pinned transcript digest, scene digest and still hash unchanged. — Verified 2026-12-06: adopt-host-a exit 0 (Archipelago, Locksmith, Spires: 537 tests unchanged, pinned digests included) and adopt-host-b exit 0 (Prism, Ripple, Helix: 385 tests); adopt-sim-27 and adopt-sim-26 exit 0 (the six *InputTests suites); L1 Archipelago, L2 Spires and Locksmith (Prism keeps occurrence, plan implement amendments), L3 four input maps (Ripple and Helix keep their pending-turn text, whose zero reads −0), L5 five input views, L6 and L7 Locksmith
- [X] T-R03G0706-010 (lead) `Scene/FountainShading.swift`, `Scene/BesselFountainLook.swift`: `highlight:` (default 0)
  on `linear` and `color` per data-model.md; `BesselFountainLookTests` cases: highlight 0 is bit-equal to the R03-G07-05
  output on every class; highlight > 0 raises luminance ≥ 0.05, keeps the hue within 15°, respects `raisedCap`; scene
  and look digests unchanged (`--name look-host`). — Verified 2026-12-06: look-host exit 0 (53 tests in 4 suites; highlight 0 bit-equal on every class, gain 0.5 adds ≥ 0.15 luminance within 15° of the role hue under raisedCap, PROBE fountain-highlight-min-added 0.15; scene and look digest pins unchanged); BesselFountainLook.swift needed no change (the role colours live in FountainShading.highlightRole) Amended 2026-12-06 after bf-input-27/27b (no passed-crown highlight visible: crownCore 1.4 fits a passed crown to white): FountainShading.saturatedIfWhite shows the role at full saturation for an over-white uncapped class; look-host-2 exit 0 (81 tests, PROBE saturated crownPassed on tiers 0 … 3)
- [X] T-R03G0706-011 [P] (agent D) `Scene/BesselFountainPicking.swift` per research D2, D3: pickables (emitters s,
  crowns 100, lids 200, water 300, pump 400, rim 500), `elementPickables` (dials 1000 + 2s and 1001 + 2s from the coded
  triangles of L9 split at b + 0.12, crowns 2000 + c, slabs 3000 + l; the snapshot's meshes are uncoded, so the codes
  come from `FountainPartCodes.coded(_:level:setting:)` at scale 32 for crowns and 16 otherwise — analysis A1),
  `pick` over `ScenePicker.touchHit`, the dial split through `SceneHitSplit` (fallback: mode), the crown, slab and ring
  split through `SceneNearest`, `twist(slot:…)` over the camera form (axis −y, centre the emitter axis at b + 0.06,
  radius 0.24), `target(_:level:)`. — Verified 2026-12-06: interaction-host-1 exit 1 (two test-side faults: the ring rule fed the nominal radius instead of the point's √(x²+z²) at half-pitch ties; a tap test required crowns 0 and 1 of bf-041, covered from the authored camera — fixed in the test, covered parts recorded by PROBE); interaction-host-2 and interaction-host-3 exit 0 (28 tests): pickablesCoverEveryPart, splitsFollowTheIndependentRules, targetsOfEveryPick, twistRingMatchesIndependentRing

## Phase 3: US1 — Sweep an emitter's dial (P1)

**Independent test:** host touch transcripts give the expected action lists and fingerprints.

- [X] T-R03G0706-012 [P] [US1] (agent E) `SceneTests/BesselFountainInteractionTests.swift` and the fixtures: for
  bf-001, bf-021, bf-041 and bf-081, a mode sweep +1, a level sweep −1, a long sweep (one step) and a sweep returned to
  0 (16 of SC-001), each with the expected actions (control `slot.<s>.<dial>`, direction) and final fingerprint after
  applying them through `BesselFountainPlay`; the drift counterexample (column to plinth steps the level); the preview
  equals `stepped` while pending and nil after release; a sweep to the right on each dial of bf-001 gives +1 (research
  D3). — Verified 2026-12-06: interaction-host-1 exit 1 (two test-side faults: the ring rule fed the nominal radius instead of the point's √(x²+z²) at half-pitch ties; a tap test required crowns 0 and 1 of bf-041, covered from the authored camera — fixed in the test, covered parts recorded by PROBE); interaction-host-2 and interaction-host-3 exit 0 (28 tests): touchTranscripts (16 intents), sweepRightIsPlusOneOnEveryDial, the drift transcript; fixture interaction-transcripts.json (36 transcripts)
- [X] T-R03G0706-013 [US1] (agent D) `Scene/BesselFountainInteraction.swift` per contract and data-model.md over
  `TwistControlGesture<FountainControl>`, `SteppedCommit.unitStep`, `TwistGestureOutput.startsTwist`, `stepped` and
  `FountainInputSettings` (`SceneInputRanges.firstRefusal`, `r3-g07.input`). Expected: T-012 passes
  (`--name interaction-host-1`). — Verified 2026-12-06: interaction-host-1 exit 1 (two test-side faults: the ring rule fed the nominal radius instead of the point's √(x²+z²) at half-pitch ties; a tap test required crowns 0 and 1 of bf-041, covered from the authored camera — fixed in the test, covered parts recorded by PROBE); interaction-host-2 and interaction-host-3 exit 0 (28 tests): steppedCommitNeverSets, forgedFlowEventsSendNothing, inputSettingsRefuseOutOfRange with the T-012 transcripts

## Phase 4: US2 — Locked dials and impossible steps answer instead of moving (P1)

- [X] T-R03G0706-014 [P] [US2] (agent E) Blocked and refused-pending transcripts: a drag on each dial of a fixed slot
  and on an amplitude slot's mode dial gives `lockSlot` and its text once and orbits; a level sweep past ±L gives
  `shakeSlot` once and the limit text on release; a level sweep past the pump gives `flashPump` once and the pump text;
  no action; fingerprint unchanged; a tap on each selects and reads. — Verified 2026-12-06: interaction-host-1 exit 1 (two test-side faults: the ring rule fed the nominal radius instead of the point's √(x²+z²) at half-pitch ties; a tap test required crowns 0 and 1 of bf-041, covered from the authored camera — fixed in the test, covered parts recorded by PROBE); interaction-host-2 and interaction-host-3 exit 0 (28 tests): blockedDragsAndRefusedStepsAnswer
- [X] T-R03G0706-015 [US2] (agent D) Locked targets, the pending refusal and their feedback. Expected: T-014 passes. — Verified 2026-12-06: interaction-host-1 exit 1 (two test-side faults: the ring rule fed the nominal radius instead of the point's √(x²+z²) at half-pitch ties; a tap test required crowns 0 and 1 of bf-041, covered from the authored camera — fixed in the test, covered parts recorded by PROBE); interaction-host-2 and interaction-host-3 exit 0 (28 tests): blockedDragsAndRefusedStepsAnswer, limitAndPumpByKeyPress

## Phase 5: US3 — Tap to read, pick in depth and look around (P1)

- [X] T-R03G0706-016 [P] [US3] (agent E) Picking tests for bf-021, bf-041 and bf-081 at the authored camera: 64
  lattice points each pick what a CPU ray test over the part meshes names (nearest in depth; dial by height, crown,
  slab and ring by radius) (SC-002); counterexample 1 (a crown in front of the water) picks the crown. — Verified 2026-12-06: interaction-host-1 exit 1 (two test-side faults: the ring rule fed the nominal radius instead of the point's √(x²+z²) at half-pitch ties; a tap test required crowns 0 and 1 of bf-041, covered from the authored camera — fixed in the test, covered parts recorded by PROBE); interaction-host-2 and interaction-host-3 exit 0 (28 tests): pickingAgreesWithTheRayTest (PROBE picking 64/64 on bf-021, bf-041, bf-081), crownInFrontOfWaterPicksTheCrown
- [X] T-R03G0706-017 [P] [US3] (agent E) Reading and camera tests: a tap on each crown and slab of bf-001, bf-021,
  bf-041, bf-061 and bf-081 announces `crownValue` / `slabValue`, whose state word equals the judgement and
  `FountainStateUniforms`; a tap on the water reads the nearest ring's height and keeps the selection; the pump reads n
  of P; the rim does nothing; camera transcripts stay within limits, reset returns the aspect-framed authored view, and
  the fingerprint is unchanged (SC-003). — Verified 2026-12-06: interaction-host-1 exit 1 (two test-side faults: the ring rule fed the nominal radius instead of the point's √(x²+z²) at half-pitch ties; a tap test required crowns 0 and 1 of bf-041, covered from the authored camera — fixed in the test, covered parts recorded by PROBE); interaction-host-2 and interaction-host-3 exit 0 (28 tests): crownAndSlabTapsRead (14 taps; bf-041 crowns 0 and 1 covered from the authored camera), readingsAgreeWithTheJudgement, waterPumpAndRimTaps, cameraStaysWithinLimits, resetReturnsTheAuthoredView, authoredOrbitCameraEqualsStillCamera
- [X] T-R03G0706-018 [US3] (agent D) Taps, readings (`BesselFountainInputMap` values with `SceneAnnouncements.decimal`
  and `signed`), camera and reframe. Expected: T-016 and T-017 pass. — Verified 2026-12-06: interaction-host-1 exit 1 (two test-side faults: the ring rule fed the nominal radius instead of the point's √(x²+z²) at half-pitch ties; a tap test required crowns 0 and 1 of bf-041, covered from the authored camera — fixed in the test, covered parts recorded by PROBE); interaction-host-2 and interaction-host-3 exit 0 (28 tests): the T-016 and T-017 tests

## Phase 6: US4 — Play without touch (P1)

- [X] T-R03G0706-019 [P] [US4] (agent E) Parity tests: for the 16 intents of T-012, keyboard and accessibility
  transcripts give identical action lists and move counts (SC-004); the no-selection key starts of FR-R03G0706-007
  ("Select a slot first"); one element per dial, crown, slab and the pump with the stated label, value and actions. — Verified 2026-12-06: interaction-host-1 exit 1 (two test-side faults: the ring rule fed the nominal radius instead of the point's √(x²+z²) at half-pitch ties; a tap test required crowns 0 and 1 of bf-041, covered from the authored camera — fixed in the test, covered parts recorded by PROBE); interaction-host-2 and interaction-host-3 exit 0 (28 tests): keyboardAndAccessibilityMatchTouch (PROBE parity keyboard 16/16 accessibility 16/16), noSelectionKeyStarts, accessibilityControls
- [X] T-R03G0706-020 [US4] (agent D) `Scene/BesselFountainInputMap.swift`: `FountainKeyCommand`, bindings, `controls`,
  labels, values, `command` and `accessibility` paths (`SceneSelectionCycle` for cycling). Expected: T-019 passes. — Verified 2026-12-06: interaction-host-1 exit 1 (two test-side faults: the ring rule fed the nominal radius instead of the point's √(x²+z²) at half-pitch ties; a tap test required crowns 0 and 1 of bf-041, covered from the authored camera — fixed in the test, covered parts recorded by PROBE); interaction-host-2 and interaction-host-3 exit 0 (28 tests): keyTableAndCommands with the T-019 tests

## Phase 7: US5 — Clear answers to impossible moves (P2)

- [X] T-R03G0706-021 [P] [US5] (agent E) Refusal tests, 13 cases (one per `FountainRejectReason` plus the two blocked
  drags): cue and text of the spec's table (none for `staleTick`), fingerprint unchanged (SC-005); `levelLimit` and
  `pumpOverrun` by release and by key press with no action; `accepted` texts after step, undo, redo, restart and commit
  (solved, crownUnmet, lidContact, noMovesLeft, impossible). — Verified 2026-12-06: interaction-host-1 exit 1 (two test-side faults: the ring rule fed the nominal radius instead of the point's √(x²+z²) at half-pitch ties; a tap test required crowns 0 and 1 of bf-041, covered from the authored camera — fixed in the test, covered parts recorded by PROBE); interaction-host-2 and interaction-host-3 exit 0 (28 tests): refusalsAnnounceAndKeepTheState, refusalAndCommitTexts, limitAndPumpByKeyPress, acceptedTexts (lidContact live on bf-022)
- [X] T-R03G0706-022 [US5] (agent D) `rejected(_:action:state:)`, `accepted(_:state:)`, `refusalText`, `commitText`.
  Expected: T-021 passes. — Verified 2026-12-06: interaction-host-1 exit 1 (two test-side faults: the ring rule fed the nominal radius instead of the point's √(x²+z²) at half-pitch ties; a tap test required crowns 0 and 1 of bf-041, covered from the authored camera — fixed in the test, covered parts recorded by PROBE); interaction-host-2 and interaction-host-3 exit 0 (28 tests): the T-021 tests

## Phase 8: Replay, iOS view, highlight

- [X] T-R03G0706-023 [US1] (agent E, lead pins) Replay test: every transcript replayed twice gives equal outputs; the
  Core's replay digest of each fixture's action list equals the pinned value (pinned after two agreeing host runs)
  (SC-006); `--name interaction-host-2`. — Verified 2026-12-06: interaction-host-1 and interaction-host-2 printed the same digest f7e94ab2…a468ce1; pinned; interaction-host-3 exit 0 asserting it (transcriptsReplayAndDigestIsPinned)
- [X] T-R03G0706-024 [P] [US4] (agent F) `Experience/BesselFountainInputView.swift` on `SceneInteractionView`, the
  element frames and the focus rule. — Verified 2026-12-06: bf-input-27d and bf-input-26 exit 0: BesselFountainInputTests.inputViewMatchesThePureController (16 keys, element ids 1000+2s, 1001+2s, 2000+c, 3000+l, 400 with labels, values, frames; taps, a sweep with its preview, reset view) and highlightOnTheFallbackChangesNothing
- [X] T-R03G0706-025 [P] [US3] (agent F) Highlight: variant classes 7, 8, 9 (`#define FOUNTAIN_HIGHLIGHT`) of the
  emitter, crowns and lids programs in `BesselFountainShaders`, `HighlightUniforms.set(_:strength:codes:)` and
  `vc_highlightCoveredRange`, and `BesselFountainLitDrawing.setHighlight(_:gain:)` moving only the highlighted part to
  its variant class; 7, 8, 9 appended to `programOrder` and `programSources` (base classes 0 … 6 unchanged). — Verified 2026-12-06: bf-input-27d and bf-input-26 exit 0: variant classes 7, 8, 9 (one program build per variant used, no mesh recoded; PROBE highlight-rebuild), highlightGridsMatchTheTwin within 2/255 incl. the code-range gate; base classes 0 … 6 byte-equal (unselected lit stills equal the R03-G07-05 PNG hashes); implement amendment: an over-white uncapped highlight shows its role saturated (bf_highlightSaturated)
- [X] T-R03G0706-026 [US4] (agent G) `ExperienceTests/BesselFountainInputTests.swift` and the parity cases: touch
  bridging, key commands, accessibility elements; highlighted mode beads, level beads, crown and slab within 2/255 of
  `FountainShading`; the five R03-G07-05 lit stills unchanged with nothing selected (SC-007). Expected on both runtimes
  (`--name bf-input-27`, `bf-input-26`). — Verified 2026-12-06: bf-input-27c failed (bf-041's crowns covered at its start setting; test now records covered levels, PROBE input-crowns-covered [bf-041]); bf-input-27d and bf-input-26 exit 0 (23 tests in 3 suites; SC-007 the five lit stills byte-identical with nothing selected, PROBE input-unselected equal=true)
- [X] T-R03G0706-027 (lead) Interaction transcripts on both simulator runtimes, every PROBE line equal to the host
  (`--only-testing BesselFountainSceneTests/BesselFountainInteractionTests`, `--name interaction-sim-27`,
  `interaction-sim-26`) (SC-001, SC-006). — Verified 2026-12-06: interaction-sim-27 and interaction-sim-26 exit 0 (28 tests each); every PROBE line equal to interaction-host-3 (sorted diff empty), digest f7e94ab2…a468ce1

## Phase 9: Polish and evidence

- [X] T-R03G0706-028 (lead) Stills: rerun T-026's still test on both runtimes with an absolute
  `TEST_RUNNER_VC_WRITE_STILLS` exported in the shell; dial selection, crown selection and pending preview for bf-001,
  bf-041 and bf-081 under `docs/apps/bessel-fountain/stills-input/ios27|ios26/` with SHA-256; `compare_stills.py` at
  most 2/255 (SC-008). — Verified 2026-12-06: stills-input-27c and stills-input-26b exit 0 (BesselFountainInputTests, 3 tests; stills-input-27 ran 0 tests and stills-input-27b was refused by the wrapper's id form — both recorded); nine stills (dial, crown, preview of bf-001, bf-041, bf-081) under docs/apps/bessel-fountain/stills-input/ios27|ios26; stills-input-compare exit 0, worst 0/255 over 9 stills, SHA-256 in its log (bf-041's crown still equals its plain frame: both crowns covered)
- [X] T-R03G0706-029 (lead) Docs: README (R03-G07 row, date), both package READMEs (the lifts),
  `docs/automatedtesting.md` (Last updated), API baseline, documented API per changed folder, package manifests of the
  changed games. — Verified 2026-12-06: 2026-12-06: root README R03-G07 row (R03-G07-06 pass, interaction spec link) and counts (66, R03-G07-06); package READMEs and docs/automatedtesting.md committed earlier (7cf6ebdd9, 6614c2688)
- [X] T-R03G0706-030 (lead) Closing checks: VisualCore tests (host), ci-local a and b, the reference regression in two
  chunks, docs, script tests alone, `validate_autocreator.py`, and `build_catalog.py --check` last. — Verified 2026-12-06: 2026-12-06: run-checks visualcore-tests, ci-local-a, ci-local-b, reference-1, reference-2, docs, docs-api, api, script-tests (alone), autocreator, catalog (last) all exit 0
- [ ] T-R03G0706-031 [device] Touch latency, sweep feel, VoiceOver and hardware keyboard on D1–D3 after
  ImplementationLock-100 (evidence ids `D1-R03G0706-*`, `D2-…`, `D3-…`; signed device samples).

## Dependencies

- Phase 1 → Phase 2. T-003/T-004 block T-009, T-011, T-013 and every story; T-005/T-006 block T-025; T-007/T-008 block
  T-009 and T-024; T-010 blocks T-025.
- T-011 and US1 (T-012/T-013) → US2, US3, US4, US5.
- T-024/T-025 → T-026 → T-028.
- Everything → T-029, T-030; T-031 only after ImplementationLock-100.

## Parallel example

Agents A, B and B2 draft the shared pieces while agent D drafts the picking file and agent E the host tests against
the contract; once A and B2 are installed, agents C1, C2, C3 and D work in parallel on disjoint files; once B and D are
installed, agent F; G last.

## Implementation strategy

MVP: the lifts plus US1 (a sweep steps a dial). Then US2 (locked and refused answers), US3 (taps, readings, picking and
camera), US4 (keyboard and VoiceOver), US5 (refusals), the iOS view and highlight, each proven by its own run-check.
