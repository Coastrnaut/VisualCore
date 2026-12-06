# Tasks: R03-G06-06 — Gradient Locksmith: Touch and spatial interaction

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/interaction.md](contracts/interaction.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G06-06 --name <check> -- <command>`
  (relative paths only; every check name new).
- **Commits:** commit after each task with explicit paths and no trailers; `prepush_scan.py` passes before each push
  to `origin main`.
- **Order:** write the tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `GradientLocksmith/Scene/LockShading.swift`,
    `GradientLocksmith/Scene/GradientLocksmithLook.swift`,
    `GradientLocksmith/SceneTests/GradientLocksmithLookTests.swift`, `docs/api/visualcore-public-api.txt`, every
    package manifest, the stills under
    `docs/apps/gradient-locksmith/stills-input/`, the pinned interaction digest (set after two agreeing host runs), the
    documents, every run and every commit.
  - Agent A drafts L1–L3: `Packages/VisualCore/Sources/VisualCoreScenes/SteppedControls.swift` (additions only),
    `SteppedCommit.swift` (addition only), the new `SceneSelectionCycle.swift`, and the tests
    `RingTwistCameraTests.swift`, `SteppedCommitWrapTests.swift`, `SceneSelectionCycleTests.swift` in
    `Packages/VisualCore/Tests/VisualCoreScenesTests/`.
  - Agent B drafts L4–L8 (pure): the new `SceneAnnouncements+LevelEnded.swift`, additions to `SceneInputRanges.swift`,
    `SphereFraming.swift`, `SelectionHighlight.swift`, the new `ScenePicker+TouchPick.swift`, and the tests
    `SceneAnnouncementsLevelEndedTests.swift`, `SceneInputRangesRefusalTests.swift`, `ScenePickerTouchPickTests.swift`,
    `SphereFramingReframedTests.swift`, `SelectionHighlightCoverageTests.swift`.
  - Agent C drafts `Packages/VisualCoreRendering/Sources/VisualCoreRendering/HighlightUniforms.swift`,
    `…/VisualCoreRendering/GLSL/vc/highlight.glsl` and `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/
    HighlightUniformsTests.swift`.
  - Agent D drafts `Packages/VisualCoreRendering/Sources/VisualCoreUI/SceneInteractionView.swift` and
    `Packages/VisualCoreRendering/Tests/VisualCoreUITests/SceneInteractionViewTests.swift`.
  - Agent E (after A, B, C installed) drafts the adoptions in `PrismSymphony/Scene/PrismSymphony{Picking,Interaction,
    InputMap}.swift`, `PrismSymphony/Experience/PrismSymphonyShaders.swift`, `RippleClockwork/Scene/RippleClockwork{
    Picking,Interaction,InputMap}.swift` and `RippleClockwork/Experience/RippleClockworkShaders.swift`.
  - Agent F (after A, B installed) drafts the adoptions in `HarmonicArchipelago/Scene/HarmonicArchipelago{Picking,
    Interaction,InputMap}.swift` and `HarmonicHelix/Scene/HarmonicHelix{Picking,Interaction,InputMap}.swift`.
  - Agent G (after A, B, C installed) drafts the adoptions in `ColorAlchemySpires/Scene/ColorAlchemySpires{Picking,
    Interaction,InputMap}.swift`, `ColorAlchemySpires/Scene/SpireShading.swift` and
    `ColorAlchemySpires/Experience/ColorAlchemySpiresShaders.swift`.
  - Agent H (after D installed) drafts the adoptions in `PrismSymphony/Experience/PrismSymphonyInputView.swift`,
    `HarmonicArchipelago/Experience/HarmonicArchipelagoInputView.swift` and
    `ColorAlchemySpires/Experience/ColorAlchemySpiresInputView.swift`.
  - Agent I (after A, B installed) drafts
    `GradientLocksmith/Scene/GradientLocksmith{Picking,Interaction,InputMap}.swift`.
  - Agent J drafts `GradientLocksmith/SceneTests/GradientLocksmithInteractionTests.swift` and
    `GradientLocksmith/SceneTests/Fixtures/interaction-transcripts.json`.
  - Agent K (after C, D, I installed) drafts `GradientLocksmith/Experience/GradientLocksmithInputView.swift` and the
    highlight edits in `GradientLocksmith/Experience/GradientLocksmithLitDrawing.swift` and
    `GradientLocksmith/Experience/GradientLocksmithShaders.swift`.
  - Agent K2 drafts `GradientLocksmith/ExperienceTests/GradientLocksmithInputTests.swift` and the highlight cases in
    `GradientLocksmith/ExperienceTests/GradientLocksmithLookParityTests.swift`.
- **Fixtures:** the R03-G06-03 curriculum levels gl-001, gl-021, gl-041 and gl-081 at their start offsets (gl-041 and
  gl-081 have pegs in front of outer wheels in the authored view). Transcripts are fixed JSON with synthetic
  timestamps; sweeps are expanded by the test along the wheel's projected ring; picking points lie on a fixed 8 × 8
  lattice. Nothing is random and no seed is needed.
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks. No placeholder levels and no
  open-ended generation runs.
- **Paths:** game paths are under `Packages/ExperiencesRound03/` unless a full path is given.

## Phase 1: Setup

- [X] T-R03G0606-001 Baseline: VisualCore, VisualCoreRendering and ExperiencesRound03 must be unchanged since the
  R03-G06-05 record (7fe273e2a; `git diff --stat 7fe273e2a -- Packages` empty). Do not rerun tests on an unchanged
  commit. — Verified 2026-12-05: `git diff --stat 7fe273e2a -- Packages` empty at cb9d2858c (before any implement edit);
  no rerun on the unchanged commit.
- [X] T-R03G0606-002 (lead) `Packages/ExperiencesRound03/Package.swift`:
  - add `resources: [.copy("Fixtures")]` to `GradientLocksmithSceneTests`;
  - add `VisualCoreUI` (`condition: .when(platforms: [.iOS])`) to `GradientLocksmithExperience` and its tests.

  Expected: `swift build --build-tests --package-path Packages/ExperiencesRound03` succeeds (`--name host-build`). — Verified 2026-12-05: manifest edited (SceneTests resources Fixtures; VisualCoreUI on iOS for the experience and its tests); `host-build` exit 0. The Fixtures folder is committed with T-015's transcripts before any push.

## Phase 2: Foundational (lifts L1–L9 and adoptions; block every story)

- [X] T-R03G0606-003 [P] (agent A) L1–L3 tests, written first:
  - `RingTwistCameraTests`: the camera form equals the explicit initializer with `camera.viewProjection(aspect:)` and
    `camera.eye` for 3 cameras × 2 viewports; nil for a non-finite, zero or negative viewport; `usable(at:touchRadius:)`
    is nil within the touch radius of `centre` and self outside;
  - `SteppedCommitWrapTests`: `wrap(v, places: n)` for v −25 … 25, n 1 … 12 equals ((v mod n) + n) mod n; n < 1 gives 0;
  - `SceneSelectionCycleTests`: list and count forms, forward and back, wrapping, nil current (first or last), empty
    list nil, a current not in the list (first or last). — Verified 2026-12-05: the three suites drafted by agent A
    (swift-testing, as the folder), 18 tests in 3 suites pass in `visualcore-lifts-a`; the D3 sense case (axis −y,
    clockwise quarter sweep gives +travel) is in RingTwistCameraTests.
- [X] T-R03G0606-004 (agent A) L1–L3 sources per contract. Expected: T-003 passes (`--name visualcore-lifts-a`). —
  Verified 2026-12-05: L1–L3 installed (additions only to SteppedControls.swift and SteppedCommit.swift, new
  SceneSelectionCycle.swift); `visualcore-lifts-a` exit 0 (18 tests).
- [X] T-R03G0606-005 [P] (agent B) L4–L8 tests, written first:
  - `SceneAnnouncementsLevelEndedTests`: failed → `outOfMoves`, else `solved`;
  - `SceneInputRangesRefusalTests`: per-field order (finite and in range together), nil for valid fields;
  - `ScenePickerTouchPickTests`: the radius clamp, a throw as nil, the fallback only inside the viewport and only over
    eligible ids, nil fallback predicate means no fallback; equal to the Prism and Archipelago bodies on their fixtures;
  - `SphereFramingReframedTests`: authored orbit → authored limits for the new aspect; a moved orbit keeps its
    offsets and distance (clamped);
  - `SelectionHighlightCoverageTests`: `raisedCap` max(cap, 0.40) (NaN → 0.40); `covered` per data-model.md. — Verified
    2026-12-05: five suites drafted by agent B (swift-testing); `visualcore-lifts-b1` (20 tests) and, after the L5
    per-field revision (plan I1), `visualcore-lifts-b2` (43 tests in the 8 lift suites) exit 0.
- [X] T-R03G0606-006 (agent B) L4–L8 pure sources per contract. Expected: T-005 passes (`--name visualcore-lifts-b`). —
  Verified 2026-12-05: L4–L8 installed (new SceneAnnouncements+LevelEnded.swift and ScenePicker+TouchPick.swift with
  touchHit, plan I2; additions to SceneInputRanges, SphereFraming, SelectionHighlight; covered rounds the want, I3);
  `visualcore-lifts-b2` exit 0.
- [X] T-R03G0606-007 [P] (agent C) `HighlightUniformsTests` (iOS simulator): the names, `wholePart` −1, the written
  values for strengths −1, 0, 0.3, 1, 2 and NaN; GPU parity of `vc_highlightCovered` with `SelectionHighlight.covered`
  on a 4 × 4 grid of (strength, want, code) through the shared draw harness (exact); `vc/highlight.glsl` added to the
  include list of `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/ShaderBundleTests.swift`. — Verified
  2026-12-05: HighlightUniformsTests (5 tests, swift-testing; parity rows pin the rounded want, plan I3) and the
  ShaderBundleTests include entry pass on sim-27.2 and sim-26.5 (`vcr-lifts-27`, `vcr-lifts-26`; PROBE highlight-parity
  0).
- [X] T-R03G0606-008 (agent C) `HighlightUniforms.swift` and `vc/highlight.glsl`. Expected: T-007 passes on sim-27.2 and
  sim-26.5 (`--name highlight-27`, `highlight-26`). — Verified 2026-12-05: HighlightUniforms.swift and vc/highlight.glsl
  installed; `vcr-lifts-27` and `vcr-lifts-26` exit 0 (the planned names highlight-27/26 were run as one
  VisualCoreRendering chunk with the view tests).
- [X] T-R03G0606-009 [P] (agent D) `SceneInteractionViewTests` (iOS simulator) with a fake driver: `update` builds the
  driver; `send`, `perform`, `performAccessibility` (reset view on id −1), `time` (quiet outputs not delivered),
  `cancelGesture`, touch forwarding through `SceneInputHost`, key commands, element refresh on output. — Verified
  2026-12-05: SceneInteractionViewTests (13 tests, fake driver; a test property renamed off UIKit's `focused`) pass with
  SceneInputHostTests on sim-27.2 and sim-26.5 (`vcr-lifts-27`, `vcr-lifts-26`).
- [X] T-R03G0606-010 (agent D) `SceneInteractionView.swift` per contract. Expected: T-009 passes on both runtimes
  (`--name interaction-view-27`, `interaction-view-26`). — Verified 2026-12-05: SceneInteractionView.swift installed
  (plan I5); `vcr-lifts-27` and `vcr-lifts-26` exit 0; the first try `interaction-view-27` failed to compile on the
  test's `focused` override and is kept as a record.
- [X] T-R03G0606-011 (agents E, F, G, after T-004, T-006, T-008) Adopt L1–L8 in the five games, removing each copy named
  in research D8. Expected: every adopter's host tests pass unchanged (ci-local a and b, `--name adopt-host-a`,
  `adopt-host-b`); Prism, Ripple and Spires parity and lit still classes on both runtimes (`--name adopt-sim-27`,
  `adopt-sim-26`); every pinned transcript digest, scene digest and still hash unchanged. — Verified 2026-12-05: host
  adopt-host-f (520 tests) and adopt-host-egs (876 tests) exit 0 with every interaction digest unchanged; adopt-sim-27
  and adopt-sim-26 exit 0 (7 suites each: Prism, Ripple, Spires LookParity and LitStill, Spires GoldenFrame), all 271
  PROBE lines of each found verbatim in earlier logs
- [X] T-R03G0606-012 (agent H, after T-010) Adopt L9 in Prism, Archipelago and Spires input views. Expected: their
  `*InputTests` pass unchanged on both runtimes (`--name adopt-view-27`, `adopt-view-26`). — Verified 2026-12-05:
  adopt-view-27 and adopt-view-26 exit 0: Prism, Archipelago, Spires, Helix and Ripple InputTests (5 suites each), all
  89 PROBE lines of each found verbatim in earlier logs
- [X] T-R03G0606-013 (lead) `Scene/LockShading.swift`, `Scene/GradientLocksmithLook.swift`: `highlight:` (default 0) on
  `linear` and `color` per data-model.md; `GradientLocksmithLookTests` cases: highlight 0 is bit-equal to the R03-G06-05
  output on every class; highlight > 0 raises luminance ≥ 0.05, keeps the hue within 15°, respects `raisedCap`; scene
  and look digests unchanged (`--name look-host`). — Verified 2026-12-05: LockShading `highlight:` (roles per research
  D6, plan I4) and two GradientLocksmithLookTests cases; `look-host` 26 tests pass (look digest pin unchanged; PROBE
  highlight-min-added 0.15).
- [X] T-R03G0606-014 [P] (agent I) `Scene/GradientLocksmithPicking.swift` per research D2, D3: pickables (wheels w,
  belts 100 + w, pins 200, hub 300), `elementPickables` (pins 1000 + p), `pick` over `ScenePicker.touchPick`, the pin
  split, `twist(wheel:…)` over the L1 camera form (axis −y, centre (0, 0.18, 0), radius a_w + 0.25), `target(_:level:)`.
  — Verified 2026-12-05: host checks interaction-host-1 and interaction-host-2 (exit 0; 150 + 76 swift-testing tests in
  GradientLocksmithInteractionTests and GradientLocksmithLookTests, pinned interaction digest 2601989d…)

## Phase 3: US1 — Sweep a free wheel round the lock (P1)

**Independent test:** host touch transcripts give the expected action lists and fingerprints.

- [X] T-R03G0606-015 [P] [US1] (agent J) `SceneTests/GradientLocksmithInteractionTests.swift` and the fixtures: for
  gl-001, gl-021, gl-041 and gl-081, sweep +1, sweep −1, a long sweep (one turn) and a sweep returned to 0 (16 of
  SC-001), each with the expected actions (control `wheel.<w>`, direction) and final fingerprint after applying them
  through `GradientLocksmithPlay`; the drift counterexample (touch-down wheel turned); the preview equals `turned` while
  pending and nil after release; a quarter circle clockwise in the authored view gives +1 (research D3). — Verified
  2026-12-05: host checks interaction-host-1 and interaction-host-2 (exit 0; 150 + 76 swift-testing tests in
  GradientLocksmithInteractionTests and GradientLocksmithLookTests, pinned interaction digest 2601989d…)
- [X] T-R03G0606-016 [US1] (agent I) `Scene/GradientLocksmithInteraction.swift` per contract and data-model.md over
  `TwistControlGesture<LockControl>`, `SteppedCommit.resolve` and `LockInputSettings` (`SceneInputRanges.firstRefusal`,
  `r3-g06.input`). Expected: T-015 passes (`--name interaction-host-1`). — Verified 2026-12-05: host checks
  interaction-host-1 and interaction-host-2 (exit 0; 150 + 76 swift-testing tests in GradientLocksmithInteractionTests
  and GradientLocksmithLookTests, pinned interaction digest 2601989d…)

## Phase 4: US2 — Fixed and geared wheels answer instead of turning (P1)

- [X] T-R03G0606-017 [P] [US2] (agent J) Blocked transcripts: a drag on the core and on a fixed wheel gives `lockWheel`
  and "Wheel w + 1 is fixed" once and orbits; a drag on a geared wheel gives `showDriver(wheel: d)` and the driver text
  once; no action; fingerprint unchanged; a tap on each selects and reads. — Verified 2026-12-05: host checks
  interaction-host-1 and interaction-host-2 (exit 0; 150 + 76 swift-testing tests in GradientLocksmithInteractionTests
  and GradientLocksmithLookTests, pinned interaction digest 2601989d…)
- [X] T-R03G0606-018 [US2] (agent I) Blocked targets and their feedback. Expected: T-017 passes. — Verified 2026-12-05:
  host checks interaction-host-1 and interaction-host-2 (exit 0; 150 + 76 swift-testing tests in
  GradientLocksmithInteractionTests and GradientLocksmithLookTests, pinned interaction digest 2601989d…)

## Phase 5: US3 — Tap to read, pick in depth and look around (P1)

- [X] T-R03G0606-019 [P] [US3] (agent J) Picking tests for gl-021, gl-041 and gl-081 at the authored camera: 64 lattice
  points each pick what a CPU ray test over the part meshes names (nearest in depth; pins split by nearest peg)
  (SC-002); counterexample 1 (a peg in front of a wheel) picks the pin. — Verified 2026-12-05: host checks
  interaction-host-1 and interaction-host-2 (exit 0; 150 + 76 swift-testing tests in GradientLocksmithInteractionTests
  and GradientLocksmithLookTests, pinned interaction digest 2601989d…)
- [X] T-R03G0606-020 [P] [US3] (agent J) Reading and camera tests: a tap on each pin of gl-001, gl-021, gl-041, gl-061
  and gl-081 announces `pinValue`, whose held word equals `judge(...).pins[p].holds` and `LockPinUniforms.held[p]`; a
  tap on a belt selects its geared wheel; the hub does nothing; camera transcripts stay within limits, reset returns the
  aspect-framed authored view, and the fingerprint is unchanged (SC-003). — Verified 2026-12-05: host checks
  interaction-host-1 and interaction-host-2 (exit 0; 150 + 76 swift-testing tests in GradientLocksmithInteractionTests
  and GradientLocksmithLookTests, pinned interaction digest 2601989d…)
- [X] T-R03G0606-021 [US3] (agent I) Taps, readings (`GradientLocksmithInputMap.wheelValue`, `pinValue`), camera and
  reframe (`SphereFraming.reframed`). Expected: T-019 and T-020 pass. — Verified 2026-12-05: host checks
  interaction-host-1 and interaction-host-2 (exit 0; 150 + 76 swift-testing tests in GradientLocksmithInteractionTests
  and GradientLocksmithLookTests, pinned interaction digest 2601989d…)

## Phase 6: US4 — Play without touch (P1)

- [X] T-R03G0606-022 [P] [US4] (agent J) Parity tests: for the 16 intents of T-015, keyboard and accessibility
  transcripts give identical action lists and move counts (SC-004); the no-selection key starts of FR-R03G0606-007; one
  element per wheel and pin with the stated label, value and actions. — Verified 2026-12-05: host checks
  interaction-host-1 and interaction-host-2 (exit 0; 150 + 76 swift-testing tests in GradientLocksmithInteractionTests
  and GradientLocksmithLookTests, pinned interaction digest 2601989d…)
- [X] T-R03G0606-023 [US4] (agent I) `Scene/GradientLocksmithInputMap.swift`: `LockKeyCommand`, bindings, `controls`,
  labels, values, `command` and `accessibility` paths (`SceneSelectionCycle` for cycling). Expected: T-022 passes. —
  Verified 2026-12-05: host checks interaction-host-1 and interaction-host-2 (exit 0; 150 + 76 swift-testing tests in
  GradientLocksmithInteractionTests and GradientLocksmithLookTests, pinned interaction digest 2601989d…)

## Phase 7: US5 — Clear answers to impossible moves (P2)

- [X] T-R03G0606-024 [P] [US5] (agent J) Refusal tests, 11 cases (one per `LockRejectReason` plus the two blocked
  drags): cue and text of the spec's table (none for `staleTick`), fingerprint unchanged (SC-005); `accepted` texts
  after turn, undo, redo, restart and commit (solved, pinUnmet, conflict). — Verified 2026-12-05: host checks
  interaction-host-1 and interaction-host-2 (exit 0; 150 + 76 swift-testing tests in GradientLocksmithInteractionTests
  and GradientLocksmithLookTests, pinned interaction digest 2601989d…)
- [X] T-R03G0606-025 [US5] (agent I) `rejected(_:action:state:)`, `accepted(_:state:)`, `refusalText`, `commitText`.
  Expected: T-024 passes. — Verified 2026-12-05: host checks interaction-host-1 and interaction-host-2 (exit 0; 150 + 76
  swift-testing tests in GradientLocksmithInteractionTests and GradientLocksmithLookTests, pinned interaction digest
  2601989d…)

## Phase 8: Replay, iOS view, highlight

- [X] T-R03G0606-026 [US1] (agent J, lead pins) Replay test: every transcript replayed twice gives equal outputs; the
  Core's `GradientLocksmithReplay.digest(_:actions:)` of each fixture's action list equals the pinned value (pinned
  after two agreeing host runs) (SC-006). — Verified 2026-12-05: host checks interaction-host-1 and interaction-host-2
  (exit 0; 150 + 76 swift-testing tests in GradientLocksmithInteractionTests and GradientLocksmithLookTests, pinned
  interaction digest 2601989d…)
- [X] T-R03G0606-027 [P] [US4] (agent K) `Experience/GradientLocksmithInputView.swift` on `SceneInteractionView`, the
  pins' element frames and the focus rule. — Verified 2026-12-05: gl-input-27d (sim-27.2) and gl-input-26 (sim-26.5)
  exit 0: input view PROBE keys=14, twist turn1+1x1, reset; variant programs 2; highlight parity within 1/255
- [X] T-R03G0606-028 [P] [US3] (agent K) Highlight: variant classes 5, 6, 7 (`#define LOCK_HIGHLIGHT`) in
  `GradientLocksmithShaders`, `HighlightUniforms` and `vc_highlightCovered` for the pin code, and
  `GradientLocksmithLitDrawing.setHighlight(_:gain:)` moving only the highlighted parts to their variant class; 5, 6, 7
  appended to `programOrder` and `programSources` (base classes 0 … 4 unchanged; as Spires `publishParts()`). — Verified
  2026-12-05: gl-input-27d (sim-27.2) and gl-input-26 (sim-26.5) exit 0: input view PROBE keys=14, twist turn1+1x1,
  reset; variant programs 2; highlight parity within 1/255
- [X] T-R03G0606-029 [US4] (agent K2) `ExperienceTests/GradientLocksmithInputTests.swift` and the parity cases: touch
  bridging, key commands, accessibility elements; highlighted wheel, pin and belt within 2/255 of `LockShading`; the
  five R03-G06-05 lit stills unchanged with nothing selected (SC-007). Expected on both runtimes (`--name gl-input-27`,
  `gl-input-26`). — Verified 2026-12-05: gl-input-27d and gl-input-26 exit 0 (GradientLocksmithInputTests and
  GradientLocksmithLookParityTests); highlighted wheel, pin and belt parity within 1/255; five unselected lit stills
  equal to R03-G06-05 (equal=true); selection stills identical on both runtimes; pin mask counts glass under the pin
  (implement round 2)

## Phase 9: Polish and evidence

- [X] T-R03G0606-030 (lead) Stills: rerun T-029's still test on both runtimes with an absolute
  `TEST_RUNNER_VC_WRITE_STILLS` exported in the shell; wheel selection, pin selection and pending preview for gl-001,
  gl-041 and gl-081 under `docs/apps/gradient-locksmith/stills-input/ios27|ios26/` with SHA-256; `compare_stills.py` at
  most 2/255 (SC-008). — Verified 2026-12-05: gl-input-26 and gl-stills-27 with TEST_RUNNER_VC_WRITE_STILLS exported in
  the shell: 9 stills each in docs/apps/gradient-locksmith/stills-input/ios27 and ios26; stills-compare exit 0, worst
  0/255 (byte-identical)
- [X] T-R03G0606-031 (lead) Docs: README (R03-G06 row, date), both package READMEs (the lifts),
  `docs/automatedtesting.md` (Last updated), API baseline, documented API per changed folder, package manifests of the
  six games. — Verified 2026-12-05: README row drafted for the record; VisualCore and VisualCoreRendering READMEs (lifts
  L1-L9); docs/automatedtesting.md Last updated and an R03-G06-06 entry; public-api exit 0 (baseline matches, 0
  undocumented); documented-api for the Scene and Experience folders of six games exit 0; five package manifests
  rewritten and passing (Gradient Locksmith has none before R03-G06-10)
- [X] T-R03G0606-032 (lead) Closing checks: VisualCore tests (host), ci-local a and b, the reference regression in two
  chunks, docs, script tests alone, `validate_autocreator.py`, and `build_catalog.py --check` last. — Verified
  2026-12-05: visualcore-tests, ci-local-a, ci-local-b, reference-1, reference-2, script-tests (alone), autocreator and
  catalog (last) all exit 0
- [ ] T-R03G0606-033 [device] Touch latency, sweep feel, VoiceOver and hardware keyboard on D1–D3 after
  ImplementationLock-100 (evidence ids `D1-R03G0606-*`, `D2-…`, `D3-…`; signed device samples).

## Dependencies

- Phase 1 → Phase 2. T-003/T-004 and T-005/T-006 block T-011, T-014, T-016 and every story; T-007/T-008 block T-011
  and T-028; T-009/T-010 block T-012 and T-027; T-013 blocks T-028.
- T-014 and US1 (T-015/T-016) → US2, US3, US4, US5.
- T-027/T-028 → T-029 → T-030.
- Everything → T-031, T-032; T-033 only after ImplementationLock-100.

## Parallel example

Agents A, B, C and D draft the shared pieces while agent I drafts the picking file and agent J the host tests against
the contract; once A–C are installed, agents E, F, G and I work in parallel on disjoint files; once D is installed,
agents H and K; K2 last.

## Implementation strategy

MVP: the lifts plus US1 (a sweep turns a free wheel). Then US2 (fixed and geared answers), US3 (taps, readings,
picking and camera), US4 (keyboard and VoiceOver), US5 (refusals), the iOS view and highlight, each proven by its own
run-check.

## Phase 10: Convergence

Converge round 1 (2026-12-05). Found by assessing the code against the spec, plus the round-three copy check over the
twist-control consumers, Color Alchemy Spires and Gradient Locksmith (two read-only audits, spot-checked by the lead).
Ownership: one writer per file; the lifts go first, then the adopters; agents draft in scratchpad copies.

- [X] T-R03G0606-034 Replay the 39 interaction transcripts on both simulator runtimes and compare every PROBE line with
  the host (`--only-testing GradientLocksmithSceneTests/GradientLocksmithInteractionTests`, `--name interaction-sim-27`,
  `interaction-sim-26`) per SC-R03G0606-001, SC-R03G0606-006 (partial: host only so far). — Verified 2026-12-05:
  interaction-sim-27 and interaction-sim-26 exit 0 (GradientLocksmithInteractionTests, pinned interaction digest
  asserted); all 47 PROBE lines of each equal to interaction-host-2
- [X] T-R03G0606-035 Lift the twist-control session (the pointer set, `suppressed`, `twisting`, the pending turn and
  commit, `handle`, `time(now:)`, `cancel()`, `choose`) into VisualCoreScenes as `TwistControlSession<ID>` with host
  tests; Gradient Locksmith, Harmonic Archipelago and Prism Symphony delegate with every interaction digest unchanged
  per FR-R03G0606-012 (partial: three renamed copies remain). — Verified 2026-12-05: session-vc-3 (16 tests with
  SphereFramer) and session-host-a/b exit 0, digests unchanged; round2-host-a/b; round2-core-27/26, round2-still-27/26
  and round2-mem-27/26 exit 0 (the six games' ExperienceTests, with every one of 638 core and 60 still PROBE lines found
  verbatim in earlier logs)
- [X] T-R03G0606-036 Lift the sphere-framing state (initial orbit, `reframe(viewport:)` with its pointer guard) into
  VisualCoreScenes as `SphereFramer` with host tests; Gradient Locksmith, Harmonic Archipelago and Color Alchemy Spires
  delegate, which also gives Archipelago the `pointers.isEmpty` guard it lacks per FR-R03G0606-012, FR-R03G0606-005
  (contradicts: Archipelago rebuilds its gesture on a reframe during a touch). — Verified 2026-12-05: SphereFramerTests
  (in session-vc-3) include the pointer-down case; Archipelago delegates and gains the guard; round2-host-b;
  round2-core-27/26, round2-still-27/26 and round2-mem-27/26 exit 0 (the six games' ExperienceTests, with every one of
  638 core and 60 still PROBE lines found verbatim in earlier logs)
- [X] T-R03G0606-037 Lift the history commands (Undo, Redo, Restart, Check and Reset view: action names, `named(_:)`,
  their five key bindings and the command arms) into VisualCoreScenes as `SceneHistoryCommand`, plus
  `SteppedDrag.nudge(_:by:limit:)` and `SteppedDrag.place(digit:current:places:)`, with host tests; all six games
  delegate with keys, controls and digests unchanged per FR-R03G0606-012, FR-R03G0606-007 (partial: six copies). —
  Verified 2026-12-05: history-vc (16 tests) and history-host-a/b exit 0; six input maps delegate, keys and controls
  unchanged; round2-core-27/26, round2-still-27/26 and round2-mem-27/26 exit 0 (the six games' ExperienceTests, with
  every one of 638 core and 60 still PROBE lines found verbatim in earlier logs)
- [X] T-R03G0606-038 Give `SceneInteractionView` a `trailingElements()` hook and an optional selected-by-focus rule, and
  move Harmonic Helix's and Ripple Clockwork's input views onto it (their own key titles, dispatch and element models
  stay); their `*InputTests` unchanged on both runtimes per FR-R03G0606-012 (partial: two ~150-line copies of the view
  body). — Verified 2026-12-05: round2-vcr-27b and round2-vcr-26 exit 0 (SceneInteractionViewTests with the trailing and
  focus cases); Helix and Ripple input views on SceneInteractionView, their InputTests in round2-core-27/26,
  round2-still-27/26 and round2-mem-27/26 exit 0 (the six games' ExperienceTests, with every one of 638 core and 60
  still PROBE lines found verbatim in earlier logs)
- [X] T-R03G0606-039 Lift the input-test support the games repeat into a test kit (pointer drag and twist scripts,
  pickable sampling, the accessibility element probes, `encodedLuminance`, `linearMean`, `liftHueDistance`,
  `ProjectedCoverage.exclusive`, `isQuiet` timing, the output log) guarded `#if DEBUG || VISUALCORE_AUTOMATION`; the six
  `*InputTests` delegate, and Prism, Archipelago, Ripple and Helix use `StillProbe.record`, with every PROBE line
  unchanged per FR-R03G0606-012 (partial). — Verified 2026-12-05: kit-vc (SceneInputTestKitTests, PixelStatisticsTests),
  round2-vcr-27b/26 (VisualCoreUI kit, StillProbePublishTests) exit 0; six InputTests and the Fault and Session call
  sites delegate; round2-core-27/26, round2-still-27/26 and round2-mem-27/26 exit 0 (the six games' ExperienceTests,
  with every one of 638 core and 60 still PROBE lines found verbatim in earlier logs)
- [X] T-R03G0606-040 Adopt `LitDrawingLifecycle` and `LitPartDrawing` in Harmonic Helix and Ripple Clockwork, and lift
  the lit-drawing glue the four newer games repeat (test switches, build counters, setup, resize, render and teardown
  forwarding, `litDrawing(of:)`, `apply(_:reduceFlashing:to:)`) into VisualCoreRendering as `LitPartRenderScene`; all
  six games' lit stills, golden frames and parity probes byte-unchanged on both runtimes per FR-R03G0606-012 and the
  owner's reuse rule (partial). — Verified 2026-12-05: round2-vcr-27b/26 (LitPartRenderSceneTests, LitPartDrawingTests,
  LitDrawingLifecycleTests, GlowLitSceneTests) exit 0; five games adopt LitPartRenderScene and GlowLitScene, Ripple
  keeps its lifecycle (sheet failure stays lit); lit stills, golden frames and parity in round2-core-27/26,
  round2-still-27/26 and round2-mem-27/26 exit 0 (the six games' ExperienceTests, with every one of 638 core and 60
  still PROBE lines found verbatim in earlier logs)
- [X] T-R03G0606-041 Closing checks again after T-034 … T-040: API baseline, documented API, package manifests, docs,
  VisualCore tests, ci-local a and b, the reference regression in two chunks, script tests alone,
  `validate_autocreator.py` and `build_catalog.py --check` last per T-R03G0606-032 (partial: the convergence work
  reopens them). — Verified 2026-12-05: public-api-r2 (baseline 6058 declarations, 0 undocumented), documented-api-r2
  for twelve folders, round2-visualcore, round2-host-a/b, reference-1-r2, reference-2-r2, script-tests-r2 (alone),
  autocreator-r2 and catalog-r2 (last) all exit 0; five package manifests rewritten

## Phase 11: Convergence

Converge round 2 (2026-12-05), after implement round 2. Every FR and SC has passing evidence; the second round-three
copy check over the files the convergence touched (one read-only audit with a clone detector, the two largest claims
spot-checked by the lead) found five bodies two or more games still repeat. Not appended, with the reason: Harmonic
Helix's straight-drag gesture flow and Ripple Clockwork's unsuppressed twist arms are different mechanics, not copies
of `TwistControlSession` (moving them would change behaviour); bodies under eight lines stay.

- [X] T-R03G0606-042 Lift the coded-part cache of the lit drawings (`CodedPart`, the reuse loop, the codings counter,
  the "codes:" failure text, the backdrop append) into VisualCoreRendering as `CodedPartCache<Key>` with tests;
  Gradient Locksmith and Color Alchemy Spires delegate with every still, parity probe and coding count unchanged per
  FR-R03G0606-012 (partial: two ~30-line copies). — Verified 2026-12-05: 2026-12-05: r3-vcr-27, r3-vcr-26 (CodedPartCacheTests); r3-core-27b/r3-core-26 (592 probes each, equal to round 2), r3-still-27/26 (60 probes unchanged), r3-mem-27/26; manifests PASS
- [X] T-R03G0606-043 Lift the touch wrappers around `TwistControlSession` (`handle`, `time(now:)`, `cancel()`: finite
  guard, unusable clears the selection, session, apply, settle) into a VisualCoreScenes protocol with an extension
  and host tests; Gradient Locksmith, Harmonic Archipelago and Prism Symphony delegate with every interaction digest
  unchanged per FR-R03G0606-012 (partial: three ~25-line copies). — Verified 2026-12-05: 2026-12-05: r3-twist-host (TwistTouchHandlingTests), r3-host-a, r3-host-b (interaction digests unchanged); r3-core-27b/r3-core-26 (592 probes each, equal to round 2), r3-still-27/26 (60 probes unchanged), r3-mem-27/26
- [X] T-R03G0606-044 Lift the session-test host (`drain`, `apply(_ move:)`, `act`, `checkpoint`, `controlID`) into
  VisualCoreTestSupport defaults over `PuzzleSessionHosting`; the five SessionTests delegate with every checkpoint
  PROBE unchanged per FR-R03G0606-011 (partial: five ~30-line copies). — Verified 2026-12-05: 2026-12-05: r3-sessionhost-host (12 tests); r3-core-27b/r3-core-26 (592 probes each, equal to round 2), r3-still-27/26 (60 probes unchanged), r3-mem-27/26 (checkpoint probes unchanged)
- [X] T-R03G0606-045 Lift the tap-during-a-held-drag and double-tap fault body and the `inputView(for:)` and
  `pureActions` helpers into the shared fault checks next to `twoFingerRelease`; the five FaultTests delegate with
  every PROBE unchanged per FR-R03G0606-012 (partial: five ~25-line copies). — Verified 2026-12-05: 2026-12-05: r3-heldrag-27, r3-heldrag-26 (FaultChecksHeldDragTests); r3-core-27b/r3-core-26 (592 probes each, equal to round 2), r3-still-27/26 (60 probes unchanged), r3-mem-27/26
- [X] T-R03G0606-046 Lift the accessibility element checks (frame within the model frame and touch target, the
  element–entry–pure parity loop) into `SceneAccessibilityProbe`, and move Harmonic Helix's and Ripple Clockwork's
  `makeView` onto `mountForTesting`; the InputTests delegate with every PROBE unchanged per FR-R03G0606-008,
  FR-R03G0606-012 (partial: two ~30-line copies, two frame predicates, two view builders). — Verified 2026-12-05: 2026-12-05: r3-vcr-27, r3-vcr-26 (SceneInputTestKitTests); r3-core-27b/r3-core-26 (592 probes each, equal to round 2), r3-still-27/26 (60 probes unchanged), r3-mem-27/26
- [X] T-R03G0606-047 Closing checks again after T-042 … T-046 (API baseline, documented API, package manifests,
  docs, VisualCore tests, ci-local a and b, the three-run simulator pass of the six games on both runtimes, the
  reference regression in two chunks, script tests alone, `validate_autocreator.py`, `build_catalog.py --check`
  last) per T-R03G0606-041 (partial: reopened by the convergence work). — Verified 2026-12-05: 2026-12-05: public-api-r3 (6100 declarations), documented-api-r3-* (12 folders), manifest-r3-* (5), r3-visualcore, r3-host-a, r3-host-b, r3-core-27b/r3-core-26, r3-still-27/26, r3-mem-27/26, r3-reference-1, r3-reference-2, script-tests-r3 (alone), autocreator-r3, catalog-r3 (last); all exit 0

## Phase 12: Convergence

Converge round 3 (2026-12-05), after implement round 3. Every FR and SC has passing evidence; the third round-three
copy check over the files the round-3 convergence touched (clone detector at eight lines, every hit read by the lead)
found six bodies two or more games still repeat. Not appended, with the reason: the settings and output struct
declarations (public per-game types with the shared range checks already delegated), the import and type headers, the
one- to four-line `PuzzleSessionTestHosting` and `TwistTouchHandling` witnesses, the one-line `FaultChecks` delegations
and the lit drawings' one-line `RadialBackdropFrame` forwarders are shapes, not copied logic.

- [X] T-R03G0606-048 Lift the per-control element check of Gradient Locksmith's and Color Alchemy Spires' InputTests
  (label, value, traits, static text not a button, action names, frame holds the model frame and meets the touch
  target) into `SceneAccessibilityProbe` with tests; both games delegate with every expectation text unchanged per
  FR-R03G0606-008 (partial: two ~25-line copies). — Verified 2026-12-05: 2026-12-05: r4-kit-27, r4-kit-26 (SceneInputTestKitTests); r4-core-27/r4-core-26 (592 probes each, equal to round 3), r4-still-27/26 (60 unchanged), r4-mem-27/26, r4-host-a, r4-host-b
- [X] T-R03G0606-049 Lift the camera-drag and Reset-view check (drag over empty space gives no action and moves the
  camera, Reset view appears, the elements stay, the Reset view action restores the authored view and disappears)
  into the shared input-test kit with tests; Gradient Locksmith, Color Alchemy Spires and Harmonic Archipelago (and
  Ripple Clockwork's drag half) delegate per FR-R03G0606-004, FR-R03G0606-008 (partial: three ~25-line copies). — Verified 2026-12-05: 2026-12-05: r4-kit-27, r4-kit-26 (SceneInputTestKitTests: camera drag); Ripple keeps its short drag body (plan I17); r4-core-27/r4-core-26 (592 probes each, equal to round 3), r4-still-27/26 (60 unchanged), r4-mem-27/26, r4-host-a, r4-host-b
- [X] T-R03G0606-050 Move Harmonic Helix's and Ripple Clockwork's `accessibility(_ view:)` element and name collection
  onto `SceneAccessibilityProbe.elements(of:)` and `containerNames(of:)`, and lift their SessionTests'
  `accessibilityValue()` (status text plus every element's label and value) into the kit; every checkpoint PROBE
  unchanged per FR-R03G0606-008, FR-R03G0606-011 (partial: two ~15-line and two ~12-line copies). — Verified 2026-12-05: 2026-12-05: r4-summary-27, r4-summary-26 (SceneAccessibilitySummaryTests); checkpoint probes unchanged; r4-core-27/r4-core-26 (592 probes each, equal to round 3), r4-still-27/26 (60 unchanged), r4-mem-27/26, r4-host-a, r4-host-b
- [X] T-R03G0606-051 Lift the pick-point search of Gradient Locksmith's and Color Alchemy Spires' InputTests
  (`partPoint`: sampled points of a pickable, on screen, clear of a twist centre, picked as wanted) into
  `PickableSampling` with tests; both delegate with every pointer transcript unchanged per FR-R03G0606-003 (partial:
  two ~15-line copies). — Verified 2026-12-05: 2026-12-05: r4-kit-host (PickableSampling tests); r4-core-27/r4-core-26 (592 probes each, equal to round 3), r4-still-27/26 (60 unchanged), r4-mem-27/26, r4-host-a, r4-host-b
- [X] T-R03G0606-052 Lift the highlight-parity readback body of Harmonic Helix's and Ripple Clockwork's InputTests
  (leak check, `ParityGrid.covers`, expected table, raised count) into the shared parity kit with tests; both delegate
  with the `highlight-parity` PROBE unchanged per FR-R03G0606-006 (partial: two ~13-line copies). — Verified 2026-12-05: 2026-12-05: r4-parity-host (ParityHighlightTests); input-highlight-parity probes unchanged; r4-core-27/r4-core-26 (592 probes each, equal to round 3), r4-still-27/26 (60 unchanged), r4-mem-27/26, r4-host-a, r4-host-b
- [X] T-R03G0606-053 Lift the F011 accessibility-turn fault body of Harmonic Helix and Ripple Clockwork (increment and
  activate the element, the forwarded control and result, the bare digest, a non-blank frame, close) into
  `FaultChecks` with tests; both delegate per FR-R03G0606-008, FR-R03G0606-012 (partial: two ~13-line copies). — Verified 2026-12-05: 2026-12-05: r4-f011-27, r4-f011-26 (FaultChecksAccessibilityTurnTests); five games adopt (plan I18); r4-core-27/r4-core-26 (592 probes each, equal to round 3), r4-still-27/26 (60 unchanged), r4-mem-27/26, r4-host-a, r4-host-b
- [X] T-R03G0606-054 Closing checks again after T-048 … T-053 (API baseline, documented API, package manifests, docs,
  VisualCore tests, ci-local a and b, the three-run simulator pass of the six games on both runtimes, the reference
  regression in two chunks, script tests alone, `validate_autocreator.py`, `build_catalog.py --check` last) per
  T-R03G0606-047 (partial: reopened by the convergence work). — Verified 2026-12-06: 2026-12-05/06: public-api-r4 (6126 declarations), documented-api-r4-* (12), manifest-r4-* (5), r4-visualcore, r4-host-a, r4-host-b, r4-core-27/26, r4-still-27/26, r4-mem-27/26, r4-reference-1, r4-reference-2, script-tests-r4 (alone), autocreator-r4, catalog-r4 (last); all exit 0

## Phase 13: Convergence

Converge round 4 (2026-12-06), after implement round 4. Every FR and SC has passing evidence; the fourth round-three
copy check over the files the round-4 convergence touched (clone detector at eight lines, every hit read by the lead)
found two logic bodies two games still repeat. Not appended, with the reason: the closure arguments handed to the
shared session and regression kits, the host's stored-property declarations, the import headers and the one-line
`SceneAccessibilitySummary` and `FaultChecks` delegations are shapes, not copied logic.

- [X] T-R03G0606-055 Lift the empty-point grid search of Gradient Locksmith's and Color Alchemy Spires' InputTests
  (`emptyPoint`: a margin-inset 9 × 9 grid scanned row by row, the first point that picks nothing) into
  `PickableSampling` with tests; both delegate with every pointer transcript unchanged per FR-R03G0606-004 (partial:
  two ~11-line copies). — Verified 2026-12-06: 2026-12-06: r5-kit-host (gridPointScansRowByRow); r5-core-27/26 (592 probes each, equal to round 4), r5-still-27/26, r5-mem-27/26, r5-host-a, r5-host-b
- [X] T-R03G0606-056 Lift the orbit-only camera-drag check of Harmonic Helix's and Ripple Clockwork's InputTests (a
  drag over empty space moves the orbit, gives no action and matches the pure orbit) into the shared input-test kit
  (a `CameraDragStyle` option or a sibling of `checkCameraDrag`) with tests; both delegate with every expectation
  text unchanged per FR-R03G0606-004 (partial: two ~9-line copies; supersedes plan I17's per-game body). — Verified 2026-12-06: 2026-12-06: r5-kit-27, r5-kit-26 (orbit-drag tests); r5-core-27/26 (592 probes each, equal to round 4), r5-still-27/26, r5-mem-27/26, r5-host-a, r5-host-b
- [X] T-R03G0606-057 Closing checks again after T-055 and T-056 (API baseline, documented API, package manifests,
  docs, VisualCore tests, ci-local a and b, the three-run simulator pass of the six games on both runtimes, the
  reference regression in two chunks, script tests alone, `validate_autocreator.py`, `build_catalog.py --check` last)
  per T-R03G0606-054 (partial: reopened by the convergence work). — Verified 2026-12-06: 2026-12-06: public-api-r5 (6128 declarations), documented-api-r5-* (12), manifest-r5-* (5), r5-visualcore, r5-host-a, r5-host-b, r5-core-27/26, r5-still-27/26, r5-mem-27/26, r5-reference-1, r5-reference-2, script-tests-r5 (alone), autocreator-r5, catalog-r5 (last); all exit 0
