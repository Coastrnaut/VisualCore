# Tasks: R03-G09-06 — Polar Waveglass: Touch and spatial interaction

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/interaction.md](contracts/interaction.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G09-06 --name <check> -- <command>`. Use
  relative paths only, and give every check a new name.
- **Commits:** commit after each task with explicit paths and no trailers. `prepush_scan.py` must pass before each
  push to `origin main`.
- **Order:** write the tests before the code they prove. Agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - **The lead** owns:
    - `Packages/ExperiencesRound03/Package.swift`;
    - `PhasePrism/Scene/PhasePrismPicking.swift` (the L1a adoption only);
    - `PolarWaveglass/Scene/WaveglassShading.swift` and `PolarWaveglass/SceneTests/PolarWaveglassLookTests.swift`;
    - `docs/api/visualcore-public-api.txt`, every package manifest, and the stills under
      `docs/apps/polar-waveglass/stills-input/`;
    - the pinned interaction digest, set after two agreeing host runs;
    - the documents, every run and every commit.
  - **Agent A** drafts lift L1: `Packages/VisualCore/Sources/VisualCoreScenes/PickShape+Codes.swift` and
    `Packages/VisualCore/Tests/VisualCoreScenesTests/PickShapeCodesTests.swift`.
  - **Agent B** (after A is installed) drafts `PolarWaveglass/Scene/PolarWaveglassPicking.swift` and
    `PolarWaveglass/Scene/PolarWaveglassInteraction.swift`.
  - **Agent C** drafts `PolarWaveglass/Scene/PolarWaveglassInputMap.swift`.
  - **Agent D** drafts `PolarWaveglass/SceneTests/PolarWaveglassInteractionTests.swift` and
    `PolarWaveglass/SceneTests/Fixtures/interaction-transcripts.json`.
  - **Agent E** (after B and C are installed) drafts `PolarWaveglass/Experience/PolarWaveglassInputView.swift`.
  - **Agent F** (after the lead's T-008 is installed) drafts the highlight edits in
    `PolarWaveglass/Experience/PolarWaveglassLitDrawing.swift` and
    `PolarWaveglass/Experience/PolarWaveglassShaders.swift`.
  - **Agent G** drafts `PolarWaveglass/ExperienceTests/PolarWaveglassInputTests.swift` and the highlight cases in
    `PolarWaveglass/ExperienceTests/PolarWaveglassLookParityTests.swift`.
- **Fixtures:**
  - The R03-G09-03 curriculum levels pw-001, pw-021, pw-041 and pw-081 at their start settings. pw-081 has four
    lenses with hub rings below the touch radius (research D0), and crest beads standing on gate posts.
  - pw-061 for the reading agreement.
  - Transcripts are fixed JSON with synthetic timestamps. The test expands each sweep from the dial's projected pick
    point. Picking points lie on a fixed 8 × 8 lattice over the scene's projected bounds.
  - Nothing is random, so no seed is needed.
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks, no placeholder levels and no
  open-ended generation runs.
- **Paths:** game paths are under `Packages/ExperiencesRound03/` unless a full path is given.
- **Lessons carried from R03-G08-06 (applied up front):**
  - contract and data model are updated to implemented names in the same commit as the code;
  - SC-007's near-grey roles (HSV saturation below 0.10) are bounded by the added light's saturation (≤ 0.25);
  - white-fitted classes (held beads, the solved rim) are bounded by a mean saturation rise ≥ 0.05 on their changed
    pixels, instead of the luminance rise;
  - the still test measures the rises itself and prints them;
  - the reference regression runs in two chunks when VisualCore changes.

## Phase 1: Setup

- [X] T-R03G0906-001 Baseline: VisualCore, VisualCoreRendering and ExperiencesRound03 are unchanged since the
  R03-G09-05 record (6c10538f5; `git diff --stat 6c10538f5 -- Packages` is empty). Do not rerun tests on an unchanged
  commit. — Verified 2026-12-11: git diff --stat 6c10538f5 -- Packages empty at 85508b8ec (before any implement edit); no rerun on the unchanged commit.
- [X] T-R03G0906-002 (lead) `Packages/ExperiencesRound03/Package.swift`:
  - add `resources: [.copy("Fixtures")]` to `PolarWaveglassSceneTests`;
  - add `VisualCoreUI` (`condition: .when(platforms: [.iOS])`) to `PolarWaveglassExperience` and its tests. — Verified 2026-12-11: manifest edited (PolarWaveglassSceneTests resources Fixtures; VisualCoreUI on iOS for the experience and its tests); host-build exit 0. The Fixtures folder is committed with T-010's transcripts before any push.

  Expected: `swift build --build-tests --package-path Packages/ExperiencesRound03` succeeds (`--name host-build`). The
  Fixtures folder is committed with T-010's transcripts before any push.

## Phase 2: Foundational (lift L1, adoption, highlight twin; block every story)

- [X] T-R03G0906-003 [P] (agent A) `PickShapeCodesTests`, written first. Use a coded test mesh (two boxes and a
  sphere, codes 0 … 4 at scales 8, 16 and 32) to show:
  - `codedBox` of one code and of a range equals the box of the vertices of
    `VertexCode.triangles(of:codes:scale:)`; it is nil when no triangle is coded; non-finite vertices are skipped (as
    `VertexCode.bounds`);
  - `codedMesh` keeps exactly those triangles with every vertex attribute unchanged, and is nil when none is coded;
  - a ray through the kept piece hits it, and a ray through a dropped piece misses (with `SceneTestGeometry`). — Verified 2026-12-11: PickShapeCodesTests (5 tests: codedBox single and range against a box oracle, nil cases, non-finite skip, codedMesh attributes, ray hit/miss with SceneTestGeometry and ScenePicker) in visualcore-lift exit 0.
- [X] T-R03G0906-004 (agent A) `PickShape+Codes.swift` per the contract, with `///` docs. Expected: T-003 passes
  (`--name visualcore-lift`). — Verified 2026-12-11: PickShape+Codes.swift (codedBox, codedMesh, /// docs) installed; visualcore-lift exit 0.
- [X] T-R03G0906-005 (lead, after T-004) Phase Prism adopts L1a. Its private `codedBox(_:code:scale:)` becomes
  `PickShape.codedBox(_:codes: code...code, scale:)`, and the private body is removed. Expected:
  - `PhasePrismInteractionTests` pass unchanged, with the pinned interaction digest unchanged (`--name adopt-host`);
  - `PhasePrismInputTests` pass on both runtimes, with the input still hashes unchanged (`--name adopt-sim-27`,
    `adopt-sim-26`). — Verified 2026-12-11: Phase Prism's private codedBox now calls PickShape.codedBox(_:codes: code...code, scale:); adopt-host exit 0 (PhasePrismInteractionTests 29/29, interaction digest 84f45f7d...de0e unchanged); adopt-sim-27b and adopt-sim-26 exit 0 (PhasePrismInputTests; adopt-sim-27 failed only on an unknown runner flag).
- [X] T-R03G0906-006 (lead) API baseline (`check_public_api.py --update`, then `check_public_api.py`) and documented
  API for `VisualCoreScenes` (`--name api`, `docs-api`). Rewrite Phase Prism's package manifest
  (`check_package_manifest.py --experience <id> --write`). — Verified 2026-12-11: api-update then api exit 0 (2 new VisualCoreScenes declarations); docs-api-visualcorescenes and docs-api-phaseprism-scene exit 0; r03-g08.phase-prism manifest rewritten, check PASS (83 files, 20 shader pins).
- [X] T-R03G0906-007 (lead) Reference regression in two chunks after the lift (`--name reference-1`, `reference-2`). — Verified 2026-12-11: reference-1 exit 0 (3/3 steps) and reference-2 exit 0 (4/4 steps: ANGLE rendering and ProjectM reference on iOS 27 and 26).
- [X] T-R03G0906-008 (lead) `Scene/WaveglassShading.swift`: add `highlight:` (default 0) to `linear` and `color`, and
  `highlightRole(_:look:)` per data-model.md. White-fitted classes go through `LitShading.saturatedIfWhite`.
  `PolarWaveglassLookTests` cases:
  - highlight 0 is bit-equal to the R03-G09-05 output on every class;
  - highlight > 0 raises luminance ≥ 0.05, or the saturation ≥ 0.05 for a white-fitted class;
  - it keeps the hue within 15° for roles at HSV saturation ≥ 0.10; near-grey roles keep their added light's
    saturation ≤ 0.25;
  - it respects `raisedCap`;
  - the look digest and the scene digests are unchanged. — Verified 2026-12-11: highlight path and highlightRole(_:look:palette:) (amendment I1); look-host failed (disk film under the raised cap, I1), look-host-2 exit 0 (29 tests): bit-equal at 0 for every class and tier, min added luminance 0.052, white-fitted saturation rise >= 0.084, look digest 3a74...0b1d unchanged.

  `--name look-host`.
- [X] T-R03G0906-009 [P] (agent B) `Scene/PolarWaveglassPicking.swift` per research D2 and D3:
  - `pickables` from `WaveglassPartCodes.codedParts` with `PickShape.codedMesh`: frame 0, disk 1, tube 10, crest
    20 + c, lens dials 100 + 10 i + d, gate 200 + g, shard 300 + s. The frame, disk and tube are not
    fallback-eligible;
  - the coded-failure fallback of research D2;
  - `elementPickables` with `PickShape.codedBox`;
  - `pick` over `ScenePicker.touchHit`;
  - `spoke(nearest:)` through `SceneNearest` (ties to the lower spoke);
  - `twist(lens:…)` over the camera form: axis +z, centre the hub, radius 0.28, minimumExtent the touch radius;
  - `target(_:level:setting:snapshot:)`. — Verified 2026-12-11: PolarWaveglassInteractionTests 30/30 in interaction-host-1, -2 and -3 exit 0 (agent D's suite, 43 transcripts); PROBE picking pw-001, pw-041, pw-081 64/64 against the ray test; PROBE spoke-split 1440 points; PROBE taps 54 covered [].

## Phase 3: US1 — Sweep a dial (P1)

**Independent test:** host touch transcripts give the expected action lists and fingerprints.

- [X] T-R03G0906-010 [P] [US1] (agent D) `SceneTests/PolarWaveglassInteractionTests.swift` and the fixtures. For
  pw-001, pw-021, pw-041 and pw-081, four gestures each (the 16 of SC-001), each with the expected actions (control
  `lens<i>.<dial>`, direction) and the final fingerprint after applying them through `PolarWaveglassPlay`:
  - a twist sweep +1;
  - a long twist sweep (one step);
  - a sweep returned to 0;
  - a petals or amplitude sweep −1 (pw-021: petals of lens 0; pw-041: petals or amplitude of lens 1; pw-081: amplitude
    of lens 1), or a twist sweep −1 on pw-001. — Verified 2026-12-11: PolarWaveglassInteractionTests 30/30 in interaction-host-1, -2 and -3 exit 0 (agent D's suite, 43 transcripts); 16 touch intents plus drift, cancel, second finger and ended sweep; the ring twist is unusable at the aspect-framed view (PROBE ring-authored pw-001 extent 18.3, implement amendment I2), so the counter-clockwise case spreads once first (extent 62.3, +1 and -1); forged commitAction nil.

  Also:
  - the drift counterexample: a sweep from lens i's petal marks over its pointer steps the petals;
  - the preview equals `stepped` while pending and is nil after release;
  - a counter-clockwise sweep round lens 0's hub on pw-001 at 390 × 844 gives +1, and a right sweep on pw-081's lens 0
    twist gives +1 (research D3);
  - a forged `commitAction` with count 2, or for a fixed dial, gives nil.
- [X] T-R03G0906-011 [US1] (agent B) `Scene/PolarWaveglassInteraction.swift` per the contract and data-model.md, over
  `TwistControlGesture<PolarControl>`, `SteppedCommit.unitStep`, `TwistGestureOutput.startsTwist`,
  `TwistControlSession.reframe`, `stepped` and `PolarInputSettings` (`SceneInputRanges.firstRefusal`, `r3-g09.input`;
  `stepTravel` 8 … 64 default 24, `touchRadius` 22 … 44 default 22, `highlightGain` 0.0 … 1.0 default 0.5). Expected:
  T-010 passes (`--name interaction-host-1`). — Verified 2026-12-11: PolarWaveglassInteractionTests 30/30 in interaction-host-1, -2 and -3 exit 0 (agent D's suite, 43 transcripts) (agent B's PolarWaveglassInteraction).

## Phase 4: US2 — Fixed dials answer instead of moving (P1)

- [X] T-R03G0906-012 [P] [US2] (agent D) Blocked transcripts on pw-001, pw-021, pw-041 and pw-081: a drag on each fixed
  dial. Each gives `lockDial` and "Lens i + 1's twist is fixed" / "… petals are fixed" / "… amplitude is fixed" once,
  then orbits. No action is sent and the fingerprint is unchanged. A tap on each fixed dial selects and reads it. — Verified 2026-12-11: PolarWaveglassInteractionTests 30/30 in interaction-host-1, -2 and -3 exit 0 (agent D's suite, 43 transcripts); 14 blocked transcripts on the fixed dials of pw-001 ... pw-081 answer lockDial and the blocked text once, then orbit; fingerprints unchanged.
- [X] T-R03G0906-013 [US2] (agent B) Fixed targets and their feedback. Expected: T-012 passes. — Verified 2026-12-11: PolarWaveglassInteractionTests 30/30 in interaction-host-1, -2 and -3 exit 0 (agent D's suite, 43 transcripts).

## Phase 5: US3 — Tap to read, pick in depth and look around (P1)

- [X] T-R03G0906-014 [P] [US3] (agent D) Picking tests for pw-001, pw-041 and pw-081 at the authored camera:
  - 64 lattice points each pick what a CPU ray test (`SceneTestGeometry.triangleEntry` over each piece's coded
    triangles) names, nearest in depth (SC-002);
  - counterexample 1: a touch on a held crest bead standing on its gate post reads the crest;
  - a tube hit reads the spoke nearest its angle. — Verified 2026-12-11: PolarWaveglassInteractionTests 30/30 in interaction-host-1, -2 and -3 exit 0 (agent D's suite, 43 transcripts); PROBE picking 64/64 on pw-001, pw-041, pw-081; PROBE crest-on-post pw-001 crest 0 gate 0 reads the crest; tube hits read the nearest spoke.
- [X] T-R03G0906-015 [P] [US3] (agent D) Reading and camera tests:
  - a tap on each dial, crest, gate and shard of pw-001, pw-021, pw-041, pw-061 and pw-081 announces `dialValue` /
    `crestValue` / `gateValue` / `shardValue`. Their state words equal the snapshot records, the
    `WaveglassStateUniforms` bead states and the judgement;
  - a tube tap reads `spokeText` and keeps the selection; the disk and frame do nothing;
  - camera transcripts stay within limits, reset returns the aspect-framed authored view, and the fingerprint is
    unchanged (SC-003). — Verified 2026-12-11: PolarWaveglassInteractionTests 30/30 in interaction-host-1, -2 and -3 exit 0 (agent D's suite, 43 transcripts); readings agree with the snapshot records, bead states and the judgement on pw-001, 021, 041, 061, 081 (PROBE level lines); camera limits and reset checked.
- [X] T-R03G0906-016 [US3] (agent B) Readings, selection and camera paths, including the selected-crest clearing of the
  Edge Cases. Expected: T-014 and T-015 pass. — Verified 2026-12-11: PolarWaveglassInteractionTests 30/30 in interaction-host-1, -2 and -3 exit 0 (agent D's suite, 43 transcripts).

## Phase 6: US4 — Play without touch (P1)

- [X] T-R03G0906-017 [P] [US4] (agent D) Parity tests:
  - for the 16 intents of T-010, keyboard and accessibility transcripts give identical action lists and move counts
    (SC-004);
  - the no-selection key starts of FR-R03G0906-007 ("Select a dial first");
  - one element per dial, crest, gate and shard, with the stated label, value and actions, on pw-001, pw-021, pw-041,
    pw-061 and pw-081. — Verified 2026-12-11: PolarWaveglassInteractionTests 30/30 in interaction-host-1, -2 and -3 exit 0 (agent D's suite, 43 transcripts); PROBE parity keyboard 16/16 accessibility 16/16; elements on the five fixture levels.
- [X] T-R03G0906-018 [US4] (agent C) `Scene/PolarWaveglassInputMap.swift`:
  - `PolarKeyCommand` and its bindings (Tab, C, G, S and their Shift forms, → ←, Escape, ⌘Z, ⇧⌘Z, ⌘R, Space, 0);
  - `history` with the shared titles;
  - `controls`, labels, values and every text of spec FR-004 and FR-009;
  - the `command` and `accessibility` paths, with `SceneSelectionCycle` for cycling. — Verified 2026-12-11: PolarWaveglassInteractionTests 30/30 in interaction-host-1, -2 and -3 exit 0 (agent D's suite, 43 transcripts) (agent C's PolarWaveglassInputMap, 16 bindings, 15 command kinds).

  Expected: T-017 passes.

## Phase 7: US5 — Clear answers to impossible moves (P2)

- [X] T-R03G0906-019 [P] [US5] (agent D) Refusal tests, 11 cases: one per `ActionRejected.Reason` plus the three
  blocked drags.
  - Each gives the cue and text of the spec's table (none for `staleTick`), with the fingerprint unchanged (SC-005).
  - `budgetExhausted` is reached both by release and by key press.
  - `accepted` texts after a step, undo, redo, restart, and a commit (solved, gateMissed, crestOutsideWindow,
    strayCrest, shardCrossed, impossible). — Verified 2026-12-11: PolarWaveglassInteractionTests 30/30 in interaction-host-1, -2 and -3 exit 0 (agent D's suite, 43 transcripts); 9 refusal transcripts over all 8 reasons plus the blocked kinds; accepted texts (PROBE accepted-texts gateMissed, crestOutsideWindow, strayCrest, shardCrossed); impossible on a certified-impossible copy of pw-001 (no curriculum level is certified impossible).
- [X] T-R03G0906-020 [US5] Agent B writes `rejected(_:action:play:)` and `accepted(_:play:snapshot:)` in
  `PolarWaveglassInteraction.swift`; agent C writes `refusalText`, `blockedText` and `commitText` in
  `PolarWaveglassInputMap.swift`. Expected: T-019 passes. — Verified 2026-12-11: PolarWaveglassInteractionTests 30/30 in interaction-host-1, -2 and -3 exit 0 (agent D's suite, 43 transcripts).

## Phase 8: Replay, iOS view, highlight

- [X] T-R03G0906-021 [US1] (agent D; the lead pins) Replay test:
  - every transcript replayed twice gives equal outputs;
  - `PolarWaveglassReplay.digest` of each fixture's action list equals the pinned value, pinned after two agreeing host
    runs (SC-006);
  - `--name interaction-host-2`. — Verified 2026-12-11: interaction digest 7205d0a3...ac53 printed equal by interaction-host-1 and interaction-host-2, pinned; interaction-host-3 exit 0 with the pin asserted.
- [X] T-R03G0906-022 [P] [US4] (agent E) `Experience/PolarWaveglassInputView.swift` on `SceneInteractionView`: element
  frames from the element pickables, the shared key titles and the focus rule. — Verified 2026-12-11: PolarWaveglassInputView (agent E; driver state PolarWaveglassViewState) compiles and PolarWaveglassInputTests pass on iOS 27.2 (pw-input-27b) and iOS 26.5 (pw-input-26 exit 0); PROBE input-view keys=16, pw-081 elements=19.
- [X] T-R03G0906-023 [P] [US3] (agent F) Highlight in `PolarWaveglassShaders` and `PolarWaveglassLitDrawing`:
  - variant classes 7 … 10 (`#define PW_HIGHLIGHT`) of the lens, gates, shards and rim programs, appended to the
    program order; base classes 0 … 6 are unchanged;
  - `HighlightUniforms.set(_:strength:codes:)` and `vc_highlightCoveredRange`;
  - `PolarWaveglassLitDrawing.setHighlight(_:gain:)`, moving only the highlighted part to its variant class with the
    codes of data-model.md. — Verified 2026-12-11: variant classes 7-10 (PW_HIGHLIGHT) and setHighlight(_:gain:) (agent F); highlight parity grids (13 cases) in PolarWaveglassLookParityTests pass on both runtimes; base sources byte-identical (the five lit-still hashes unchanged); PROBE highlight-rebuild codings=0.
- [X] T-R03G0906-024 [US4] (agent G) `ExperienceTests/PolarWaveglassInputTests.swift` and the parity cases:
  - touch bridging, key commands and accessibility elements;
  - a highlighted twist, petal and amplitude dial, crest, gate and shard within 2/255 of `WaveglassShading`;
  - the five R03-G09-05 lit stills unchanged with nothing selected, against their `SHA256SUMS` (SC-007);
  - in `selectionStills`, the rise of each selection over the plain frame on its changed pixels (luminance ≥ 0.05, or
    mean saturation ≥ 0.05 for a white-fitted class), printed as `PROBE input-highlight <level> …`. — Verified 2026-12-11: pw-input-27 failed to compile (switch without .spoke, crestValue level:), fixed; pw-input-27b and pw-input-26 exit 0 (22 tests, 3 suites); PROBE lines equal on both runtimes; rises: twist 0.34, petals 0.41-0.43, amplitude 0.41-0.43, crest 0.13-0.28, gate 0.40-0.41, shard 0.13-0.15; lit stills pw-001..081 unchanged.

  Expected on both runtimes (`--name pw-input-27`, `pw-input-26`).
- [X] T-R03G0906-025 (lead) Interaction transcripts on both simulator runtimes, with every PROBE line equal to the
  host's (`--only-testing PolarWaveglassSceneTests/PolarWaveglassInteractionTests`, `--name interaction-sim-27`,
  `interaction-sim-26`) (SC-001, SC-006). — Verified 2026-12-11: interaction-sim-27 and interaction-sim-26 exit 0 (30/30 each); all 50 PROBE lines equal to interaction-host-3 on both runtimes (sorted diff empty), digest 7205d0a3...ac53.

## Phase 9: Polish and evidence

- [X] T-R03G0906-026 (lead) Stills:
  1. Rerun T-024's still test on both runtimes with an absolute `TEST_RUNNER_VC_WRITE_STILLS` exported in the shell.
  2. It writes a dial selection, a crest selection and a pending preview for pw-001, pw-041 and pw-081 under
     `docs/apps/polar-waveglass/stills-input/ios27|ios26/`, with `SHA256SUMS`.
  3. `compare_stills.py` allows at most 2/255 (SC-008). — Verified 2026-12-11: stills-27 and stills-26 exit 0 wrote 9 stills each (dial, crest, preview of pw-001, pw-041, pw-081) to docs/apps/polar-waveglass/stills-input/ios27|ios26 with SHA256SUMS (identical on both runtimes); stills-compare exit 0, worst 0/255.
- [X] T-R03G0906-027 (lead) Docs:
  - README: the R03-G09 row and the date;
  - the VisualCore package README: the lift;
  - `docs/automatedtesting.md`: the entry and Last updated;
  - contract and data-model.md updated to the implemented names;
  - API baseline, documented API per changed folder, and package manifests of the changed games. — Verified 2026-12-11: README R03-G09 row (R03-G09-06 sentence, interaction spec link) and the round-three count 86; VisualCore README lift paragraph; docs/automatedtesting.md entry and Last updated; contract and data model at the implemented names; api exit 0; docs-api-visualcorescenes, docs-api-phaseprism-scene, docs-api-polarwaveglass-scene and -experience exit 0; Phase Prism manifest PASS (Polar Waveglass has no package manifest yet).
- [X] T-R03G0906-028 (lead) Closing checks: VisualCore tests (host), ci-local half b, docs, script tests alone,
  `validate_autocreator.py`, and `build_catalog.py --check` last. — Verified 2026-12-11: visualcore-tests, ci-local-c (round03 half b filter PhasePrism|PolarWaveglass, 159 + 155 + 210 tests), docs, script-tests (alone), autocreator exit 0, and build_catalog.py --check last (catalog exit 0).
- [ ] T-R03G0906-029 [device] Touch latency, sweep feel, VoiceOver and hardware keyboard on D1–D3 after
  ImplementationLock-100 (evidence ids `D1-R03G0906-*`, `D2-…`, `D3-…`; signed device samples).

## Dependencies

- Phase 1 comes before Phase 2.
- T-003 and T-004 block T-005, T-009 and every story. T-005 blocks T-006 and T-007. T-008 blocks T-023.
- T-009 and US1 (T-010, T-011) come before US2, US3, US4 and US5. T-018 (agent C) runs in parallel with T-011.
- T-022 and T-023 come before T-024, which comes before T-026.
- Everything comes before T-027 and T-028. T-029 runs only after ImplementationLock-100.

## Parallel example

1. Agent A drafts the lift while agent C drafts the input map, agent D the host tests and agent G the simulator tests,
   all against the contract.
2. Once A is installed, agent B drafts the picking file and the controller.
3. Once B and C are installed, agent E drafts the input view.
4. Once T-008 is in, agent F drafts the highlight.

## Implementation strategy

The MVP is the lift plus US1 (a sweep steps a dial). Then come US2 (fixed answers), US3 (taps, readings, picking and
camera), US4 (keyboard and VoiceOver), US5 (refusals), and the iOS view and highlight. Each is proven by its own
run-check.

## Phase 10: Convergence

- [X] T-R03G0906-030 (lead) In `Scene/PolarWaveglassInteraction.swift` `refresh(snapshot:play:)`, follow a selected
  crest by its spoke: when the accepted snapshot's rim still has a crest on the spoke the selection named in the
  previous accepted snapshot, re-index the selection to that crest, otherwise clear it; a preview snapshot (setting ≠
  the play's) never changes it. Add host tests to `SceneTests/PolarWaveglassInteractionTests.swift`: on a level and
  step where a crest vanishes, and one where an earlier crest vanishes so the selected crest's index shifts, the
  selection clears or follows the same spoke; the interaction digest is unchanged (`--name interaction-host-4`), per
  spec Edge Cases (a crest that vanishes) and data-model §PolarSelection (contradicts) — Verified 2026-12-11: refresh(snapshot:play:) re-indexes a selected crest to its spoke or clears it; selectedCrestFollowsItsSpoke over the witness steps of 18 levels (PROBE crest-follow kept 56, shifted 4, cleared 8; preview snapshots change nothing); interaction-host-4 exit 0, 31 tests, digest 7205d0a3...ac53 unchanged; contract and data model updated.
- [X] T-R03G0906-031 (lead) In `ExperienceTests/PolarWaveglassInputTests.swift`, assert that `setHighlight(.crest(k),
  gain:)` with k at or beyond the drawn rim's crest count draws no highlight (strength 0, every part in its base class,
  frame equal to the plain frame), on both runtimes (`--name pw-crest-27`, `pw-crest-26`), per spec Edge Cases (the
  preview highlight) and SC-R03G0906-007 (partial) — Verified 2026-12-11: outOfRangeCrestDrawsNoHighlight on pw-001 and pw-081 (4 out-of-range crest indices each): strength 0 and base class for every part, frame equal to the plain frame; pw-crest-27 and pw-crest-26 exit 0 (5 tests each), PROBE lines equal.

## Phase 11: Convergence

- [X] T-R03G0906-032 (lead) In `Experience/PolarWaveglassInputView.swift` `update(level:snapshot:play:tick:)`, after
  `setScene`, run the driver's `refresh(snapshot:play:)` through the base's `apply(_:)` and deliver an output carrying
  the new selection only when the selection changed (nothing otherwise), so the highlight follows a crest's spoke
  right after an accepted step and not only at the next input. Add a case to
  `ExperienceTests/PolarWaveglassInputTests.swift`: on a level and witness step where a selected crest shifts or
  vanishes, `update` with the stepped play leaves `interaction?.selection` re-indexed or nil and delivers exactly one
  output, and a second `update` with the same play delivers none (`--name pw-follow-27`, `pw-follow-26`), per spec
  Edge Cases (a crest that vanishes) and FR highlight (partial) — Verified 2026-12-11: PolarWaveglassInputView.update refreshes the driver through apply and delivers one selection output only on a change; updateMovesTheSelectedCrestToItsSpoke over 18 levels (PROBE crest-follow-view shifted 4, cleared 8; repeat update delivers none); pw-follow-27 and pw-follow-26 exit 0 (6 tests each, input stills unchanged); documented API PASS.
