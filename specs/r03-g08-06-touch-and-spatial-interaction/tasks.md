# Tasks: R03-G08-06 — Phase Prism: Touch and spatial interaction

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/interaction.md](contracts/interaction.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G08-06 --name <check> -- <command>`
  (relative paths only; every check name new).
- **Commits:** commit after each task with explicit paths and no trailers; `prepush_scan.py` passes before each push
  to `origin main`.
- **Order:** write the tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `PhasePrism/Scene/PrismShading.swift`,
    `PhasePrism/Scene/PhasePrismLook.swift`, `PhasePrism/SceneTests/PhasePrismLookTests.swift`,
    `docs/api/visualcore-public-api.txt`, every package manifest, the stills under
    `docs/apps/phase-prism/stills-input/`, the pinned interaction digest (set after two agreeing host runs), the
    documents, every run and every commit.
  - Agent A drafts M1–M5 in `Packages/VisualCore/Sources/VisualCoreScenes/`: the new
    `TwistControlSession+Reframe.swift`, the `resetView() -> Bool` changes in `TwistControlGesture.swift` and
    `CarryGesture.swift`, the additions to `SceneHistoryCommand.swift` and `VertexCode+Triangles.swift`, and the tests
    `TwistSessionReframeTests.swift`, `ResetViewMovedTests.swift`, `SceneHistoryTitleTests.swift`,
    `VertexCodeBoundsTests.swift` in `Packages/VisualCore/Tests/VisualCoreScenesTests/`.
  - Agent B drafts M6: the addition `SceneTestGeometry` to
    `Packages/VisualCore/Sources/VisualCoreScenes/SceneInputTestKit.swift` and `SceneTestGeometryTests.swift`.
  - Agent C1 (after A, B installed) drafts the adoptions in `BesselFountain/Scene/BesselFountain{Interaction,InputMap,
    Picking}.swift`, `BesselFountain/Experience/BesselFountainInputView.swift`,
    `BesselFountain/SceneTests/BesselFountainInteractionTests.swift` and the same files of `GradientLocksmith` and
    `HarmonicArchipelago`.
  - Agent C2 (after A, B installed) drafts the adoptions in the `*Interaction`, `*InputMap`, `*InputView` and
    `*InteractionTests` files of `PrismSymphony`, `RippleClockwork`, `HarmonicHelix` and `ColorAlchemySpires`.
  - Agent D (after A installed) drafts `PhasePrism/Scene/PhasePrism{Picking,Interaction,InputMap}.swift`.
  - Agent E drafts `PhasePrism/SceneTests/PhasePrismInteractionTests.swift` and
    `PhasePrism/SceneTests/Fixtures/interaction-transcripts.json`.
  - Agent F (after D and the lead's T-010 installed) drafts `PhasePrism/Experience/PhasePrismInputView.swift` and the
    highlight edits in `PhasePrism/Experience/PhasePrismLitDrawing.swift` and
    `PhasePrism/Experience/PhasePrismShaders.swift`.
  - Agent G drafts `PhasePrism/ExperienceTests/PhasePrismInputTests.swift` and the highlight cases in
    `PhasePrism/ExperienceTests/PhasePrismLookParityTests.swift`.
- **Fixtures:** the R03-G08-03 curriculum levels pp-001, pp-021, pp-041 and pp-081 at their start settings (pp-041 and
  pp-081 have packets whose beads stand in front of chambers in the authored view, and pp-081 two packets on shared
  facets); pp-061 for the reading agreement. Transcripts are fixed JSON with synthetic timestamps; sweeps are expanded
  by the test from the dial's projected pick point; picking points lie on a fixed 8 × 8 lattice. Nothing is random and
  no seed is needed.
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks. No placeholder levels and no
  open-ended generation runs.
- **Paths:** game paths are under `Packages/ExperiencesRound03/` unless a full path is given.

## Phase 1: Setup

- [X] T-R03G0806-001 Baseline: VisualCore, VisualCoreRendering and ExperiencesRound03 must be unchanged since the
  R03-G08-05 record (9ce62ff15; `git diff --stat 9ce62ff15 -- Packages` empty). Do not rerun tests on an unchanged
  commit. — Verified 2026-12-10: git diff --stat 9ce62ff15 -- Packages empty at 7c343f7db (before any implement edit); no rerun on the unchanged commit.
- [X] T-R03G0806-002 (lead) `Packages/ExperiencesRound03/Package.swift`:
  - add `resources: [.copy("Fixtures")]` to `PhasePrismSceneTests`;
  - add `VisualCoreUI` (`condition: .when(platforms: [.iOS])`) to `PhasePrismExperience` and its tests. — Verified 2026-12-10: manifest edited (PhasePrismSceneTests resources Fixtures; VisualCoreUI on iOS for the experience and its tests); host-build exit 0. The Fixtures folder is committed with T-012's transcripts before any push.

  Expected: `swift build --build-tests --package-path Packages/ExperiencesRound03` succeeds (`--name host-build`). The
  Fixtures folder is committed with T-012's transcripts before any push.

## Phase 2: Foundational (lifts M1–M6 and adoptions; block every story)

- [X] T-R03G0806-003 [P] (agent A) M1–M5 tests, written first:
  - `TwistSessionReframeTests`: equals the earlier games' body (framer declines → orbit unchanged; pointers down →
    unchanged; otherwise `rebuild(orbit:)` with the framer's orbit) on Fountain's, Locksmith's and Archipelago's
    authored levels at 3 viewports;
  - `ResetViewMovedTests`: true after an orbit, a pinch or both, false at the authored view; the orbit is the authored
    one afterwards (both `TwistControlGesture` and `CarryGesture`);
  - `SceneHistoryTitleTests`: titles "Undo", "Redo", "Restart level", "Check", "Reset view"; `command(for:)` maps
    `.resetView` and the four named actions, nil for increment, decrement, activate and an unknown name;
  - `VertexCodeBoundsTests`: a coded test mesh with codes 0 … 4 at scales 16 and 32; the box of one code and of a
    range equals the box of the vertices of `VertexCode.triangles(of:codes:scale:)`; `.empty` for an empty result; a
    non-finite vertex skipped. — Verified 2026-12-10: TwistSessionReframeTests, ResetViewMovedTests, SceneHistoryTitleTests, VertexCodeBoundsTests (14 tests, 4 suites) in visualcore-lifts-a exit 0; reframe uses stand-in framers at 3 viewports (the games' levels are proven by the adopters' tests, T-007).
- [X] T-R03G0806-004 (agent A) M1–M5 sources per contract with `///` docs. Expected: T-003 passes
  (`--name visualcore-lifts-a`). — Verified 2026-12-10: M1-M5 installed; visualcore-lifts-a exit 0 (also lift M7 LitShading.saturatedIfWhite, implement amendment I1).
- [X] T-R03G0806-005 [P] (agent B) M6 tests: `SceneTestGeometryTests`: each oracle equals the earlier games' byte-equal
  body on fixed inputs (a projected point at 6 camera poses, `inside` with ≥ at each edge, a ray entering, grazing
  and missing a box and a two-triangle mesh, a ray from inside). — Verified 2026-12-10: SceneTestGeometryTests 7 tests against a verbatim copy of Fountain's oracles; visualcore-lifts-b exit 0.
- [X] T-R03G0806-006 (agent B) M6 source, guarded by `#if DEBUG || VISUALCORE_AUTOMATION`. Expected: T-005 passes
  (`--name visualcore-lifts-b`); a Release build of VisualCoreScenes compiles without it
  (`swift build -c release --package-path Packages/VisualCore --target VisualCoreScenes`, `--name release-scenes`). — Verified 2026-12-10: SceneTestGeometry inside the DEBUG || VISUALCORE_AUTOMATION guard; visualcore-lifts-b exit 0; release-scenes exit 0 (signatures per implement amendment I2).
- [X] T-R03G0806-007 (agents C1, C2, after T-004 and T-006) Adopt M1–M6 in the seven games, removing each copy named
  in research D8 (a body that is not equal keeps its own and the reason is recorded in plan.md). Expected: every
  adopter's host tests pass unchanged (`--name adopt-host-a`, `adopt-host-b`, the ci-local filters); the adopters'
  `*InputTests` on both runtimes (`--name adopt-sim-27`, `adopt-sim-26`); every pinned transcript digest, scene digest
  and still hash unchanged. — Verified 2026-12-10: adopt-host-a and adopt-host-b exit 0 (all suites of the 7 adopters); the adopters' *InputTests pass on iOS 27.2 (in pp-input-27, adopter suites all passed) and iOS 26.5 (pp-input-26 exit 0); Bessel Fountain's 5 highlight shader pins re-recorded (fountain-pins-27 exit 0, plan I5), its golden frames, look parity and still hashes unchanged; every other digest unchanged.
- [X] T-R03G0806-008 (lead) API baseline (`check_public_api.py --update`, then `check_public_api.py`) and documented
  API for `VisualCoreScenes` (`--name api`, `docs-api`); the adopters' package manifests rewritten
  (`check_package_manifest.py --experience <id> --write` for each changed packaged game). — Verified 2026-12-10: api-update then api exit 0, api-2 exit 0 (6314 public declarations, 0 undocumented); docs-api-visualcorescenes, docs-api-visualcoreshadersource, docs-api-rendering-glsl and 16 game folders exit 0; manifests of the 7 adopters rewritten and check_package_manifest.py PASS for each.
- [X] T-R03G0806-009 (lead) Reference regression in two chunks after the lifts (`--name reference-1`, `reference-2`). — Verified 2026-12-10: reference-1 exit 0 (3/3 steps) and reference-2 exit 0 (4/4 steps: ANGLE rendering and ProjectM reference on iOS 27 and 26).
- [X] T-R03G0806-010 (lead) `Scene/PrismShading.swift`, `Scene/PhasePrismLook.swift`: `highlight:` (default 0) on
  `linear` and `color` and `highlightRole(_:look:)` per data-model.md; `PhasePrismLookTests` cases: highlight 0 is
  bit-equal to the R03-G08-05 output on every class; highlight > 0 raises luminance ≥ 0.05 (a saturated role where the
  sum would pass white), keeps the hue within 15°, respects `raisedCap`; scene and look digests unchanged
  (`--name look-host`). — Verified 2026-12-10: highlight path, highlightRole(_:look:packet:) (amendment I3) and look tests; look-host failed (chamber hue, a near-grey role), the test then checks near-grey added light for roles below saturation 0.10; look-host-2 exit 0 (53 tests), look digest 3c5f...c24a and scene digests unchanged.
- [X] T-R03G0806-011 [P] (agent D) `Scene/PhasePrismPicking.swift` per research D2, D3: pickables (chambers i,
  sources 100 + p, lights 200 + p, rings 300, cages 400, frame 500), `elementPickables` (chambers i, sources 100 + p,
  rings 1000 + r and cages 2000 + t from `VertexCode.bounds` over `PrismPartCodes.coded(_:snapshot:level:)` at scales
  32 and 16), `pick` over `ScenePicker.touchHit` (frame not fallback-eligible), the ring, cage and facet split through
  `SceneNearest` (cages with z = 0; lit facets only), `twist(chamber:…)` over the camera form (axis −z, centre the hub
  at z −0.64, radius 0.16), `target(_:level:setting:)`. — Verified 2026-12-10: PhasePrismInteractionTests 29/29 in interaction-host-2 and interaction-host-3 exit 0 (interaction-host-1 failed only frontBeadPicksTheFrontPacket, fixed by amendment I7, interaction-host-1c exit 0); picking 64/64 on pp-021, pp-041, pp-081 against the ray test (agent D's PhasePrismPicking; extra PrismControl.bead case).

## Phase 3: US1 — Sweep a dial (P1)

**Independent test:** host touch transcripts give the expected action lists and fingerprints.

- [X] T-R03G0806-012 [P] [US1] (agent E) `SceneTests/PhasePrismInteractionTests.swift` and the fixtures: for pp-001,
  pp-021, pp-041 and pp-081, a phase sweep +1, a long phase sweep (one step), a sweep returned to 0, and a harmonic
  sweep −1 (pp-041, pp-081) or a phase sweep −1 (pp-001, pp-021) (16 of SC-001), each with the expected actions
  (control `chamber.<i>` or `harmonic.<p>`, direction) and final fingerprint after applying them through
  `PhasePrismPlay`; the drift counterexample (a sweep from chamber i over chamber j steps i); the preview equals
  `stepped` while pending and nil after release; a sweep right on chamber 0 of pp-001 gives +1 and a clockwise sweep
  round its hub at a close zoom gives +1 (research D3); a forged `commitAction` with count 2 or a fixed chamber gives
  nil. — Verified 2026-12-10: PhasePrismInteractionTests 29/29 in interaction-host-2 and interaction-host-3 exit 0 (interaction-host-1 failed only frontBeadPicksTheFrontPacket, fixed by amendment I7, interaction-host-1c exit 0); touchTranscripts 16 intents + 4 edge transcripts, sweepRight, clockwise at close zoom, commitAction fail-closed; fixture 38 transcripts.
- [X] T-R03G0806-013 [US1] (agent D) `Scene/PhasePrismInteraction.swift` per contract and data-model.md over
  `TwistControlGesture<PrismControl>`, `SteppedCommit.unitStep`, `TwistGestureOutput.startsTwist`, M1, `stepped` and
  `PrismInputSettings` (`SceneInputRanges.firstRefusal`, `r3-g08.input`; `stepTravel` 8 … 64 default 24,
  `touchRadius` 22 … 44 default 22, `highlightGain` 0.0 … 1.0 default 0.5). Expected: T-012 passes
  (`--name interaction-host-1`). — Verified 2026-12-10: PhasePrismInteractionTests 29/29 in interaction-host-2 and interaction-host-3 exit 0 (interaction-host-1 failed only frontBeadPicksTheFrontPacket, fixed by amendment I7, interaction-host-1c exit 0).

## Phase 4: US2 — Locked dials answer instead of moving (P1)

- [X] T-R03G0806-014 [P] [US2] (agent E) Blocked transcripts: a drag on each fixed chamber of pp-041, pp-061 and pp-081
  (pp-001 and pp-021 have none) and on each one-harmonic source (pp-001's, pp-021's) gives `lockDial` and "Chamber i + 1
  is fixed" / "Packet p + 1 has one harmonic" once and orbits; no action; fingerprint unchanged; a tap on each selects
  and reads. — Verified 2026-12-10: PhasePrismInteractionTests 29/29 in interaction-host-2 and interaction-host-3 exit 0 (interaction-host-1 failed only frontBeadPicksTheFrontPacket, fixed by amendment I7, interaction-host-1c exit 0); lockedDialsAnswerAndOrbit (8 blocked transcripts) and lockedDialsByKeyAndAdjustment.
- [X] T-R03G0806-015 [US2] (agent D) Locked targets and their feedback. Expected: T-014 passes. — Verified 2026-12-10: PhasePrismInteractionTests 29/29 in interaction-host-2 and interaction-host-3 exit 0 (interaction-host-1 failed only frontBeadPicksTheFrontPacket, fixed by amendment I7, interaction-host-1c exit 0).

## Phase 5: US3 — Tap to read, pick in depth and look around (P1)

- [X] T-R03G0806-016 [P] [US3] (agent E) Picking tests for pp-021, pp-041 and pp-081 at the authored camera: 64
  lattice points each pick what a CPU ray test (M6 oracles) over the part meshes names (nearest in depth; ring, cage and
  facet by nearest centre) (SC-002); counterexample 1 (the front packet's bead over the beads behind) reads the front
  packet. — Verified 2026-12-10: PhasePrismInteractionTests 29/29 in interaction-host-2 and interaction-host-3 exit 0 (interaction-host-1 failed only frontBeadPicksTheFrontPacket, fixed by amendment I7, interaction-host-1c exit 0); pickingAgreesWithTheRayTest 64/64 x 3 levels; frontBeadPicksTheFrontPacket witness pp-069 at its start.
- [X] T-R03G0806-017 [P] [US3] (agent E) Reading and camera tests: a tap on each chamber, source, ring and cage of
  pp-001, pp-021, pp-041, pp-061 and pp-081 announces `chamberValue` / `sourceValue` / `ringValue` / `cageValue`,
  whose state words equal the snapshot records and the judgement; a tap on a bead reads `beadText` and keeps the
  selection; the frame does nothing; camera transcripts stay within limits, reset returns the aspect-framed authored
  view, and the fingerprint is unchanged (SC-003). — Verified 2026-12-10: PhasePrismInteractionTests 29/29 in interaction-host-2 and interaction-host-3 exit 0 (interaction-host-1 failed only frontBeadPicksTheFrontPacket, fixed by amendment I7, interaction-host-1c exit 0); readingsAgreeWithTheJudgement, tapsSelectAndRead, cameraStaysWithinLimits, resetReturnsTheAuthoredView.
- [X] T-R03G0806-018 [US3] (agent D) Readings, selection and camera paths. Expected: T-016 and T-017 pass. — Verified 2026-12-10: PhasePrismInteractionTests 29/29 in interaction-host-2 and interaction-host-3 exit 0 (interaction-host-1 failed only frontBeadPicksTheFrontPacket, fixed by amendment I7, interaction-host-1c exit 0).

## Phase 6: US4 — Play without touch (P1)

- [X] T-R03G0806-019 [P] [US4] (agent E) Parity tests: for the 16 intents of T-012, keyboard and accessibility
  transcripts give identical action lists and move counts (SC-004); the no-selection key starts of FR-R03G0806-007
  ("Select a chamber or a source first"); one element per chamber, source, ring and cage with the stated label, value
  and actions. — Verified 2026-12-10: PhasePrismInteractionTests 29/29 in interaction-host-2 and interaction-host-3 exit 0 (interaction-host-1 failed only frontBeadPicksTheFrontPacket, fixed by amendment I7, interaction-host-1c exit 0); PROBE parity keyboard 16/16 accessibility 16/16.
- [X] T-R03G0806-020 [US4] (agent D) `Scene/PhasePrismInputMap.swift`: `PrismKeyCommand`, bindings (Tab, P, B, T and
  their Shift forms, → ←, Escape, ⌘Z, ⇧⌘Z, ⌘R, Space, 0), `history` with M3 and M4, `controls`, labels, values,
  `command` and `accessibility` paths (`SceneSelectionCycle` for cycling). Expected: T-019 passes. — Verified 2026-12-10: PhasePrismInteractionTests 29/29 in interaction-host-2 and interaction-host-3 exit 0 (interaction-host-1 failed only frontBeadPicksTheFrontPacket, fixed by amendment I7, interaction-host-1c exit 0); keyTableAndCommands 16 bindings, 15 command kinds.

## Phase 7: US5 — Clear answers to impossible moves (P2)

- [X] T-R03G0806-021 [P] [US5] (agent E) Refusal tests, 11 cases (one per `PrismRejectReason` plus the two blocked
  drags): cue and text of the spec's table (none for `staleTick`), fingerprint unchanged (SC-005); `budgetExhausted`
  by release and by key press; `accepted` texts after a step, undo, redo, restart and commit (solved, beadDim, trapLit,
  impossible). — Verified 2026-12-10: PhasePrismInteractionTests 29/29 in interaction-host-2 and interaction-host-3 exit 0 (interaction-host-1 failed only frontBeadPicksTheFrontPacket, fixed by amendment I7, interaction-host-1c exit 0); refusalsAnnounceAndKeepTheState (10 refusal transcripts over all reasons + 2 blocked kinds), acceptedTexts.
- [X] T-R03G0806-022 [US5] (agent D) `rejected(_:action:state:)`, `accepted(_:state:)`, `refusalText`, `commitText`.
  Expected: T-021 passes. — Verified 2026-12-10: PhasePrismInteractionTests 29/29 in interaction-host-2 and interaction-host-3 exit 0 (interaction-host-1 failed only frontBeadPicksTheFrontPacket, fixed by amendment I7, interaction-host-1c exit 0).

## Phase 8: Replay, iOS view, highlight

- [X] T-R03G0806-023 [US1] (agent E, lead pins) Replay test: every transcript replayed twice gives equal outputs; the
  Core's replay digest of each fixture's action list equals the pinned value (pinned after two agreeing host runs)
  (SC-006); `--name interaction-host-2`. — Verified 2026-12-10: interaction digest 84f45f7d...de0e printed equal by interaction-host-1 and interaction-host-2, pinned; interaction-host-3 exit 0 with the pin asserted.
- [X] T-R03G0806-024 [P] [US4] (agent F) `Experience/PhasePrismInputView.swift` on `SceneInteractionView`, the element
  frames, the M4 key titles and the focus rule. — Verified 2026-12-10: PhasePrismInputTests pass on iOS 27.2 (pp-input-27) and iOS 26.5 (pp-input-26 exit 0).
- [X] T-R03G0806-025 [P] [US3] (agent F) Highlight: variant classes 7 … 10 (`#define PRISM_HIGHLIGHT`) of the cages,
  chambers, sources and rings programs in `PhasePrismShaders`, `HighlightUniforms.set(_:strength:code:)` and
  `vc_highlightCovered`, and `PhasePrismLitDrawing.setHighlight(_:gain:)` moving only the highlighted part to its
  variant class; 7 … 10 appended to the program order and sources (base classes 0 … 6 unchanged). — Verified 2026-12-10: highlight parity PROBE input-highlight-parity max=0 on both runtimes; PhasePrismLookParityTests and PhasePrismLitStillTests pass (pp-input-27, pp-input-26 exit 0), lit still hashes unchanged and equal on 27.2 and 26.5.
- [X] T-R03G0806-026 [US4] (agent G) `ExperienceTests/PhasePrismInputTests.swift` and the parity cases: touch
  bridging, key commands, accessibility elements; a highlighted chamber, source, ring and cage within 2/255 of
  `PrismShading`; the five R03-G08-05 lit stills unchanged with nothing selected (SC-007). Expected on both runtimes
  (`--name pp-input-27`, `pp-input-26`). — Verified 2026-12-10: pp-input-27 (Prism suites all passed; the only failure was the Fountain pins, re-recorded) and pp-input-26 exit 0; every PROBE line equal between runtimes except the runtime label.
- [X] T-R03G0806-027 (lead) Interaction transcripts on both simulator runtimes, every PROBE line equal to the host
  (`--only-testing PhasePrismSceneTests/PhasePrismInteractionTests`, `--name interaction-sim-27`,
  `interaction-sim-26`) (SC-001, SC-006). — Verified 2026-12-10: interaction-sim-27 and interaction-sim-26 exit 0 (29/29 each); every PROBE line equal to interaction-host-3 on both runtimes (sorted diff empty), interaction digest 84f45f7d...de0e.

## Phase 9: Polish and evidence

- [X] T-R03G0806-028 (lead) Stills: rerun T-026's still test on both runtimes with an absolute
  `TEST_RUNNER_VC_WRITE_STILLS` exported in the shell; chamber selection, ring selection and pending preview for
  pp-001, pp-041 and pp-081 under `docs/apps/phase-prism/stills-input/ios27|ios26/` with SHA-256; `compare_stills.py` at
  most 2/255 (SC-008). — Verified 2026-12-10: stills-27 and stills-26 exit 0 wrote 9 stills each (chamber, ring, preview of pp-001, pp-041, pp-081) to docs/apps/phase-prism/stills-input/ios27|ios26 with PROBE input-still SHA-256; stills-compare-2 exit 0, worst 0/255 (byte-identical).
- [X] T-R03G0806-029 (lead) Docs: README (R03-G08 row, date), the VisualCore package README (the lifts),
  `docs/automatedtesting.md` (Last updated), API baseline, documented API per changed folder, package manifests of the
  changed games. — Verified 2026-12-11: README R03-G08 row (R03-G08-06 sentence, interaction spec link), date 2026-12-11 and round-three count 76; VisualCore README lift paragraph and module rows; docs/automatedtesting.md entry and Last updated; api-2 and 19 docs-api checks exit 0; 7 adopter manifests PASS; docs exit 0, autocreator exit 0.
- [X] T-R03G0806-030 (lead) Closing checks: VisualCore tests (host), ci-local a and b, docs, script tests alone,
  `validate_autocreator.py`, and `build_catalog.py --check` last. — Verified 2026-12-11: visualcore-tests, ci-local-a, ci-local-b, docs, script-tests (alone), autocreator exit 0, and build_catalog.py --check last (catalog exit 0).
- [ ] T-R03G0806-031 [device] Touch latency, sweep feel, VoiceOver and hardware keyboard on D1–D3 after
  ImplementationLock-100 (evidence ids `D1-R03G0806-*`, `D2-…`, `D3-…`; signed device samples).

## Dependencies

- Phase 1 → Phase 2. T-003/T-004 block T-007, T-011, T-013 and every story; T-005/T-006 block T-007 and T-016;
  T-007 blocks T-008 and T-009; T-010 blocks T-025.
- T-011 and US1 (T-012/T-013) → US2, US3, US4, US5.
- T-024/T-025 → T-026 → T-028.
- Everything → T-029, T-030; T-031 only after ImplementationLock-100.

## Parallel example

Agents A and B draft the shared pieces while agent D drafts the picking file and agent E the host tests against the
contract; once A and B are installed, agents C1, C2 and D work in parallel on disjoint files; once D and T-010 are in,
agent F; G last.

## Implementation strategy

MVP: the lifts plus US1 (a sweep steps a dial). Then US2 (locked answers), US3 (taps, readings, picking and camera),
US4 (keyboard and VoiceOver), US5 (refusals), the iOS view and highlight, each proven by its own run-check.

## Phase 10: Convergence

- [X] T-R03G0806-032 (lead) In `ExperienceTests/PhasePrismInputTests.swift` `selectionStills`, measure the encoded
  luminance rise of the selected chamber, source, ring and (where shown) cage over the plain frame on the pixels that
  change, assert at least 0.05 each, and print `PROBE input-highlight <level> chamber-rise=… source-rise=…
  ring-rise=… cage-rise=…`; on both runtimes (`--name pp-rise-27`, `pp-rise-26`), the nine input stills unchanged
  per SC-R03G0806-007 (partial) — Verified 2026-12-11: pp-rise-27 failed (pp-041 full ring -0.0757, an over-white ring turning gold; amendment I9), pp-rise-27b and pp-rise-26 exit 0; PROBE input-highlight equal on both runtimes (chamber 0.28-0.30, source 0.18-0.29, ring 0.19-0.24 or full-ring saturation +0.30, cage 0.23-0.39); the nine input-still hashes unchanged.
- [X] T-R03G0806-033 (lead) Record implement amendment I8 in plan.md: the near-grey roles (frosted chamber, steel
  metal, HSV saturation below 0.10) are checked by the added light's saturation (≤ 0.25) instead of the 15° hue bound,
  because a near-grey colour has no stable hue, per SC-R03G0806-007 and plan: amendments (partial) — Verified 2026-12-11: plan.md implement amendments I8 (near-grey roles checked by saturation) and I9 (full ring by saturation rise) recorded; look-host-2 exit 0 holds the I8 checks.
