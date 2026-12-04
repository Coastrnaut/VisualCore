# Tasks: R03-G03-06 — Prism Symphony: Touch and spatial interaction

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/interaction.md](contracts/interaction.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G03-06 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers. Pushes stay held while the owner's push block of
  2026-12-03 stands; `prepush_scan.py --range` runs after every commit.
- **Order:** write the tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `PrismSymphony/Scene/PrismShading.swift`,
    `PrismSymphony/Scene/PrismSymphonyLook.swift`, `PrismSymphony/SceneTests/PrismSymphonyLookTests.swift`,
    `docs/api/visualcore-public-api.txt`, the stills under `docs/apps/prism-symphony/stills-input/`, the pinned
    interaction digest (set after two agreeing host runs), the documents, every run and every commit.
  - Agent A drafts `Packages/VisualCore/Sources/VisualCoreScenes/TwistControlGesture.swift` and
    `Packages/VisualCore/Tests/VisualCoreScenesTests/TwistControlGestureTests.swift`.
  - Agent B (after A is installed) drafts the adoption in
    `Packages/ExperiencesRound03/RippleClockwork/Scene/RippleClockworkInteraction.swift`.
  - Agent C drafts `Scene/PrismSymphonyPicking.swift`, `Scene/PrismSymphonyInteraction.swift` and
    `Scene/PrismSymphonyInputMap.swift`.
  - Agent D drafts `SceneTests/PrismSymphonyInteractionTests.swift` and
    `SceneTests/Fixtures/interaction-transcripts.json`.
  - Agent E drafts `Experience/PrismSymphonyInputView.swift` and the highlight edits in
    `Experience/PrismSymphonyLitDrawing.swift` and `Experience/PrismSymphonyShaders.swift`.
  - Agent F drafts `ExperienceTests/PrismSymphonyInputTests.swift` and the highlighted cases in
    `ExperienceTests/PrismSymphonyLookParityTests.swift`.
- **Fixtures:** the R03-G03-03 curriculum levels ps-001, ps-021, ps-041 and ps-081 at their start settings (ps-041
  and ps-081 hold shared prisms and rings in front of prisms). Transcripts are fixed JSON with synthetic timestamps.
  Pointer locations come from projected occurrence centres plus fixed offsets, and the picking points lie on a fixed
  8 × 8 lattice, so nothing is random and no seed is needed.
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks. No placeholder levels and no
  open-ended generation runs.
- **Paths:** `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/PrismSymphony/` unless a full path is given.

## Phase 1: Setup

- [X] T-R03G0306-001 Baseline: VisualCore, VisualCoreRendering and ExperiencesRound03 must be unchanged since the
  R03-G03-05 record (9f154bca0; `git diff --stat 9f154bca0 -- Packages` empty). Do not rerun tests on an unchanged
  commit. — Verified 2026-12-04: Packages diff against 9f154bca0 empty
- [X] T-R03G0306-002 (lead) `Packages/ExperiencesRound03/Package.swift`:
  - add `resources: [.copy("Fixtures")]` to `PrismSymphonySceneTests`;
  - add `VisualCoreUI` (`condition: .when(platforms: [.iOS])`) to `PrismSymphonyExperience` and its tests.

  Expected: `swift build --build-tests --package-path Packages/ExperiencesRound03` succeeds (`--name host-build`). — Verified 2026-12-04: PrismSymphonySceneTests Fixtures resource and iOS VisualCoreUI on PrismSymphonyExperience and its tests; host-build exit 0

## Phase 2: Foundational (shared flow, blocks every story)

- [X] T-R03G0306-003 [P] (agent A) `TwistControlGestureTests.swift`, written first, with `Int` controls and fixed
  synthetic `PointerEvent`s:
  - a tap on `.control(0, twist: nil, limit: 3)` gives `.select(0)` and no commit; on `.empty` gives
    `.clearSelection` and `.discardPending`; on `.blocker` gives nothing;
  - a screen-x drag of 48 pt at step travel 24 gives `.pending(0, 2)` then `.commit(0, 2)` on release, exactly one
    commit (60 pt rounds half away from zero to 3); 35.9 pt gives 1; −36 gives −2; 5,000 pt with limit 3 gives 3; a drag back to 0 gives no commit;
  - a `RingTwist` drag (anticlockwise quarter turn at radius 100 pt, sense +1) gives travel ≈ +157 (±0.5) → 7 at
    limit 10;
  - a second pointer during a twist gives `.discardPending`, the pinch changes the distance, nothing commits until
    every pointer lifts (inert);
  - `cancel()` and a cancelled phase discard without commit; a drag on `limit: 0` gives `.blocked(0)` once; a drag
    with `ended: true` gives `.explain` once per gesture;
  - drags from `.selectable`, `.blocker` and `.empty` orbit at π/600 rad per point within `BoundedOrbit` limits;
    a double tap on `.empty` resets; `cameraChanged` is true exactly when the orbit changed;
  - `target` is called once per touch (a counting closure). — Verified 2026-12-04: host-flow exit 0 (16 tests in TwistControlGestureTests; task text corrected: 48 pt gives 2, 60 pt rounds to 3)
- [X] T-R03G0306-004 (agent A) `TwistControlGesture.swift` per contract and data-model.md: phases lifted from
  `RippleClockworkInteraction` (research D1), `GestureDeclaration.sceneDefaults`, `CameraGestureMap.standard`,
  `SteppedDrag.steps(travel:stepTravel:limit:)`. Expected: T-003 passes (`--name host-flow`);
  `check_documented_api.py --sources Packages/VisualCore/Sources` passes; the lead updates the API baseline
  (`check_public_api.py --update`, then a clean check). — Verified 2026-12-04: host-flow exit 0; check_documented_api PASS; check_public_api PASS after --update (15 declarations added; makeInert added to the contract for Ripple's foreign-snapshot branch)
- [X] T-R03G0306-005 (agent B, after T-004) `RippleClockworkInteraction.swift` holds a `TwistControlGesture<Int>`
  (dial id) and maps `.commit(dial, k)` to `.turn(dial:by: k, tick:)`; a dial gear is `.control(dial, twist:, limit:
  steps − 1)`, a selector-only gear `.selectable`, nodes, volumes, path and particle `.blocker`; its public API is
  unchanged. Expected:
  `RippleClockworkInteractionTests` with `pinnedInteractionDigest` `354cec8a…b06b` and all 13 tests unchanged
  (`--name host-ripple`), and `RippleClockworkSceneTests/RippleClockworkInteractionTests` plus
  `RippleClockworkExperienceTests/RippleClockworkInputTests` on both runtimes (`--name ripple-27`, `--name ripple-26`). — Verified 2026-12-04: host-ripple-2 exit 0 (32 tests; PROBE interaction-digest 354cec8a… and look digest 9322dbc8… unchanged); ripple-27 and ripple-26 exit 0 (same digest, PROBE input-view unchanged); the flow now restates the pending count on every twisting outcome (host-flow-3 exit 0) so a command mid-twist is overwritten as before; Ripple's orbit is read-only through the flow and Reset view calls flow.resetView()
- [X] T-R03G0306-006 (lead) `Scene/PrismShading.swift`, `Scene/PrismSymphonyLook.swift`: `highlight:` (default 0,
  bit-equal output) adding highlight · role emission and the cap `PrismLook.highlightLuminanceCap` = 0.40 (research
  D5). `SceneTests/PrismSymphonyLookTests.swift`: the look digest `68acff7e…4da5` unchanged; a new test asserts the
  prism and ring classes at highlight 0.5 are brighter, hue within 15° of the role, luminance ≤ 0.40
  (`--name host-look`). — Verified 2026-12-04: host-look exit 0 (25 tests; PROBE look-digest 68acff7e… unchanged; highlight 0.5 lifts glass 0.30 and sounded ring 0.20 linear luminance, mean hue gap 6.9° and 0.5°, caps 0.40; voices and links untouched)
- [X] T-R03G0306-007 [P] (agent C) `Scene/PrismSymphonyPicking.swift` per research D2 and D3: pickables
  `.mesh(part.mesh)` with ids prism p → p, ring j → 100 + j, voice v → 200 + v, links → 300; `target(at:…)` through
  `ScenePicker.pick(touch:…)` with `touchRadius` ≥ 22; `twist(prism:near:…)` builds `RingTwist` about (1, 0, 0) at
  the nearest occurrence centre of `PrismSceneLayout.centres`, radius the prism's circumradius, `minimumExtent` the
  touch radius. — Verified 2026-12-04: host-interaction-pin exit 0 (PrismSymphonyInteractionTests 15 tests, PrismSymphonySceneTests, Ripple 156 tests); picking through ScenePicker and the shared nearestProjectedMesh fallback (PROBE picking-fallback ps-001 prism(0))

## Phase 3: US1 — Twist a prism to change its transfer (P1)

**Independent test:** host touch transcripts give the expected action lists and fingerprints.

- [X] T-R03G0306-008 [P] [US1] (agent D) `SceneTests/PrismSymphonyInteractionTests.swift` and the fixtures: for
  ps-001, ps-021, ps-041 and ps-081, twist forward one place, twist back two or more places and cancelled-twist
  transcripts (12). The harness applies each action to `PrismSymphonyPlay` and reports refusals back.
  - Assert: `.turn(prism:by: ±1)` for one place, `.set(prism:index: (i + k) mod n)` for more, one per gesture; no
    action before release; the final fingerprint and moves spent; a 0-place twist sends nothing.
  - Edge cases: a second finger cancels the twist and pinches; a system cancel ends the preview with no action; a
    5,000-pt twist clamps to ±(n − 1); an end-on occurrence uses screen +x; a prism seen from behind (yaw + π) turns
    with the finger; a shared prism twisted at its second occurrence twists the same prism; a viewport change
    mid-twist loses or doubles nothing; a snapshot of another level clears the selection and pending count;
    `previewSettings` gives the pending index for the touched prism only.
  - Print `PROBE interaction-transcript <name> <fingerprint>`. — Verified 2026-12-04: host-interaction-pin exit 0 (PrismSymphonyInteractionTests 15 tests, PrismSymphonySceneTests, Ripple 156 tests); touchTranscripts: 23 touch transcripts, fingerprints equal to the fixture
- [X] T-R03G0306-009 [US1] (agent C) `Scene/PrismSymphonyInteraction.swift` per contract and data-model.md over
  `TwistControlGesture<Int>`: one pick on the first `began`; commit mapping per clarification 1;
  `PrismSymphonyInputSettings` ranges stepTravel 8 … 64, touchRadius 22 … 44, highlightGain 0.0 … 1.0, else
  `.setting(name:value:)` with `r3-g03.input`; `previewSettings(_:)`. Expected: T-008 passes
  (`--name host-interaction`). — Verified 2026-12-04: host-interaction-pin exit 0 (PrismSymphonyInteractionTests 15 tests, PrismSymphonySceneTests, Ripple 156 tests); the controller over TwistControlGesture drives every transcript

## Phase 4: US2 — Read a chord ring (P1)

**Independent test:** ring taps give the fixed readings and send nothing.

- [X] T-R03G0306-010 [P] [US2] (agent D) Ring tests on ps-021 and ps-081: a tap on each ring selects it and
  announces "Ring j: wants <kind>[ on <HueStep.name>], sounding|silent" equal to `PrismSymphonyField.judge`; no
  action; fingerprint unchanged; a ring tap discards a pending count without a move; after an action that changes a
  ring's state, its accessibility value follows; a drag from a ring orbits. — Verified 2026-12-04: host-interaction-pin exit 0 (PrismSymphonyInteractionTests 15 tests, PrismSymphonySceneTests, Ripple 156 tests); ringTapsReadTheJudgement on ps-021 and ps-081 (ps-081 ring 3 after a pinch out)
- [X] T-R03G0306-011 [US2] (agent C) Ring selection and `PrismSymphonyInputMap.ringReading` per clarification 8.
  Expected: T-010 passes. — Verified 2026-12-04: host-interaction-pin exit 0 (PrismSymphonyInteractionTests 15 tests, PrismSymphonySceneTests, Ripple 156 tests); ringReading equals the spoken ring text (PROBE ring-reading, 7 rings)

## Phase 5: US3 — Pick in depth and look around (P1)

**Independent test:** picking fixtures name the part the CPU ray test names; camera transcripts stay in limits.

- [X] T-R03G0306-012 [P] [US3] (agent D) Picking tests for ps-021, ps-041 and ps-081 at the authored camera: 64 screen
  points each on a fixed 8 × 8 lattice over the projected bounds; expected target from an independent brute force
  (ray against every part's triangles, nearest in depth); assert 100 % agreement; a drag from a voice, the links, a
  fixed prism or empty space never gives an action; the ring-in-front-of-prism point of ps-041 picks the ring
  (counterexample 1); the 22-pt fallback selects a prism from 15 pt off its silhouette. Print
  `PROBE picking <level> <agree>/64`. — Verified 2026-12-04: host-interaction-pin exit 0 (PrismSymphonyInteractionTests 15 tests, PrismSymphonySceneTests, Ripple 156 tests); PROBE picking ps-021/041/081 64/64; ring in front of prism and 15-pt fallback found
- [X] T-R03G0306-013 [P] [US3] (agent D) Camera tests: ±2,000-pt drags and pinches of 0.2 and 5.0 stay within the
  orbit limits at every event; a double tap on empty space resets exactly to `PrismSymphonySceneCompiler.camera(_:)`;
  the fingerprint is unchanged. — Verified 2026-12-04: host-interaction-pin exit 0 (PrismSymphonyInteractionTests 15 tests, PrismSymphonySceneTests, Ripple 156 tests); cameraTranscripts: +-2000-pt drags and pinches 0.2/5.0 within limits, double tap resets to the authored camera
- [X] T-R03G0306-014 [US3] (agent C) Picking edge cases and camera paths; a throwing pick gives `.empty` and no
  action. Expected: T-012 and T-013 pass. — Verified 2026-12-04: host-interaction-pin exit 0 (PrismSymphonyInteractionTests 15 tests, PrismSymphonySceneTests, Ripple 156 tests); edge cases (behind, end-on, second finger, viewport change, other level) in touchTranscripts

## Phase 6: US4 — Play without touch (P1)

**Independent test:** keyboard and accessibility transcripts equal the touch transcripts in actions and moves.

- [X] T-R03G0306-015 [P] [US4] (agent D) Parity tests: for the 12 touch intents of T-008, keyboard transcripts (Tab to
  the prism, →/← k times or digit d, Return) and accessibility transcripts (`select(prism:)`, increment or decrement,
  activate) give identical action lists and move counts (12 of 12 each); R/⇧R cycle the rings; ⌘Z, ⇧⌘Z, ⌘R, Space
  and 0 send undo, redo, restart, commit and reset view; a digit d > n does nothing; `controls(…)` gives one
  adjustable element per adjustable prism ("Prism p", "transfer +δ, place i + 1 of n" plus ", pending ±k, transfer
  +δ′"), one static per fixed prism ("Prism p, fixed") and per ring, and the actions Undo, Redo, Restart, Check. — Verified 2026-12-04: host-interaction-pin exit 0 (PrismSymphonyInteractionTests 15 tests, PrismSymphonySceneTests, Ripple 156 tests); keyboardAndAccessibilityMatchTouch: the 12 intents by arrows, digits and accessibility
- [X] T-R03G0306-016 [US4] (agent C) `Scene/PrismSymphonyInputMap.swift`: `PrismKeyCommand` (14 kinds, 22 bindings) with its
  `SceneKeyBinding` table, `controls(level:state:pending:)`, command handling in the controller. Expected: T-015
  passes. — Verified 2026-12-04: host-interaction-pin exit 0 (PrismSymphonyInteractionTests 15 tests, PrismSymphonySceneTests, Ripple 156 tests); keyTableAndCommands: 22 bindings of 14 kinds; accessibilityControls

## Phase 7: US5 — Clear answers to impossible moves (P2)

**Independent test:** each refusal yields its cue and announcement and keeps the fingerprint.

- [X] T-R03G0306-017 [P] [US5] (agent D) Refusal tests, one per `RejectReason` (9): `unknownControl`,
  `indexOutOfRange` and `invalidAmount` from forged actions; `fixedPrism` (keyboard set on a fixed prism, cue
  `lockPrism`, "Prism p is fixed: transfer +δ"); `budgetExhausted` (`flashBudget`); `levelEnded` (a twist explains
  once, solved or failed text); `staleTick` (cue `none`, no text); `nothingToUndo`; `nothingToRedo`; each with its
  cue, its text from research D7, unchanged fingerprint and no retry. — Verified 2026-12-04: host-interaction-pin exit 0 (PrismSymphonyInteractionTests 15 tests, PrismSymphonySceneTests, Ripple 156 tests); refusalsAnnounceAndKeepTheState: 9 reasons, fingerprint unchanged
- [X] T-R03G0306-018 [US5] (agent C) `rejected(_:action:state:)` and `refusalText`. Expected: T-017 passes. — Verified 2026-12-04: host-interaction-pin exit 0 (PrismSymphonyInteractionTests 15 tests, PrismSymphonySceneTests, Ripple 156 tests); rejected and refusalText give the research D7 texts

## Phase 8: Replay, iOS view, highlight

- [X] T-R03G0306-019 [US1] (agent D, lead pins) Replay test: every transcript replayed twice gives equal outputs; the
  applied action lists feed the R03-G03-02 replay digest; the SHA-256 of all results (lines "<name> <fingerprint>
  <replay digest>") is pinned as `pinnedInteractionDigest` and printed `PROBE interaction-digest <hex>`; "RECORD"
  fails until the lead pins it after two agreeing host runs (`--name host-interaction-pin`). — Verified 2026-12-04: host-interaction-pin-a and -b agree on 7c52574152606742d43407dddfeeec35140de1860ed71b92c6bafae31eb1344d; pinned; host-interaction-pin exit 0
- [X] T-R03G0306-020 [P] [US4] (agent E) `Experience/PrismSymphonyInputView.swift` over the shared bridge:
  `ScenePointerIDs`, `SceneKeyCommands` from the `PrismKeyCommand` table, accessibility elements with
  `SceneElement.grown(minimum: 44, …)`, reset view while the orbit has moved; internal test entry points `send(_:)`,
  `perform(_:)`, `performAccessibility(id:action:)`. — Verified 2026-12-04: input-27b and input-26 exit 0 (PROBE input-view keys=22 elements=7 prisms=5 rings=2; parity through send/perform/performAccessibility)
- [X] T-R03G0306-021 [P] [US1] (agent E) Highlight: `uniform float u_highlight` in `PrismSymphonyShaders` (prism and
  ring classes add `u_highlight * role`, cap 0.40 when > 0; default 0.0) and
  `PrismSymphonyLitDrawing.setHighlight(_:gain:)`, uniform only, no rebuild; skipped in the unlit fallback. — Verified 2026-12-04: input-27b and input-26 exit 0 (four highlight parity cases within 2/255 of PrismShading; fallback unchanged)
- [X] T-R03G0306-022 [US4] (agent F) `ExperienceTests/PrismSymphonyInputTests.swift` and the parity cases:
  - input view: the key commands with the table's inputs and modifiers; one element per prism and ring plus reset
    view after a camera drag; synthetic pointer events and element activation give the pure controller's outputs;
    print `PROBE input-view`;
  - highlight parity (in `PrismSymphonyLookParityTests.swift`): highlighted prism and ring grids (gain 0.5) within
    2/255 of `PrismShading.shade(…highlight:)`; the existing cases unchanged;
  - stills (SC-007, SC-008) for ps-001, ps-041 and ps-081: a prism selection still (its mean encoded luminance
    exceeds the unhighlighted still by ≥ 0.05, hue within 15°), a ring selection still and a preview still (the
    first adjustable prism at pending +2), each printed `PROBE input-still <id>-<kind> sha256=<hex>`, written under
    `VC_WRITE_STILLS`.

  Expected: `--name interaction-27` and `--name interaction-26` exit 0. — Verified 2026-12-04: input-27b and input-26 exit 0 (stills ps-001/041/081: prism rise >= 0.05, lift hue 4.2-7.9 deg, ring hue 3-4 deg)

## Phase 9: Polish and evidence

- [X] T-R03G0306-023 (lead) Stills: rerun T-022's still test on both runtimes with `TEST_RUNNER_VC_WRITE_STILLS`
  exported to `docs/apps/prism-symphony/stills-input/<runtime>` (outside run-check); compare with
  `scripts/compare_stills.py` (2/255). — Verified 2026-12-04: stills-input/ios27 and ios26 written (9 each, PrismSymphonyInputTests exit 0 on both); stills-compare-2 exit 0, worst 0/255
- [X] T-R03G0306-024 (lead) Docs: README (R03-G03 row, date), `Packages/VisualCore/README.md` section for the twist
  flow, `docs/automatedtesting.md` entry and date. — Verified 2026-12-04: README R03-G03 row and date 2026-12-04; Packages/VisualCore/README.md twist flow and mesh fallback; docs/automatedtesting.md lesson and date; docs exit 0
- [X] T-R03G0306-025 (lead) Closing checks: ci-local on VisualCore (host) and ExperiencesRound03;
  `check_public_api.py`, `check_documented_api.py`; the Ripple and Helix package manifests (`--write` if a packaged
  file changed); the reference regression in two chunks; `validate_docs.py`; script tests (alone);
  `build_catalog.py --check` last before record. — Verified 2026-12-04: ci-local-vc-2 (2,230 tests) and ci-local-2 exit 0; api-baseline-2, documented-api-vc-2, documented-api-2, docs-2, manifest-ripple-2, manifest-helix-2 exit 0; reference-1b and reference-2b exit 0; script-tests-2 exit 0; catalog (build_catalog.py --check) exit 0 last
- [ ] T-R03G0306-026 [device] Touch latency, twist feel, VoiceOver and hardware keyboard on D1–D3 after
  ImplementationLock-100 (evidence ids D1-R03G0306-01 … D3-R03G0306-01). Not before the lock.

## Dependencies

- Phase 1 → Phase 2 (T-003/T-004 block every story and T-005; T-006 blocks the highlight).
- T-007 and US1 (T-008/T-009) → US2, US3, US4, US5 (the controller).
- T-020/T-021 → T-022 → T-023.
- T-005 after T-004; independent of the Prism stories.
- Everything → T-024, T-025; T-026 only after ImplementationLock-100.

## Parallel example

Agent A drafts the shared flow while agent C drafts the Prism picking file and agent D the host tests against the
contract; once the flow is installed, agents B, E and F work in parallel on disjoint files.

## Implementation strategy

MVP: the shared flow plus US1 (twist a prism). Then US2 (rings), US3 (picking and camera), US4 (keyboard and
VoiceOver), US5 (refusals), the iOS view and highlight, and Ripple's adoption, each proven by its own run-check.

## Phase 10: Convergence

- [X] T-R03G0306-027 Add a shared static accessibility kind (`ControlKind.staticElement`, trait `.staticText`, no
  activation or adjustment) to `Packages/VisualCore/Sources/VisualCoreScenes/SceneControls.swift` and its UIKit
  bridge, with `///` docs, tests and the API baseline; expose fixed prisms and chord rings in
  `PrismSymphonyInputMap` with it, so VoiceOver no longer calls them buttons; Prism input tests assert the kind per
  FR-R03G0306-008 (partial) — Verified 2026-12-04: host-static-kind exit 0 (58 tests, digest 7c525741 unchanged); ui-static-27 exit 0 (SceneAccessibilityTests 8); static-input-27 and static-input-26 exit 0 (fixed prisms and rings carry .staticText, not .button)
- [X] T-R03G0306-028 Store `SHA256SUMS` beside `docs/apps/prism-symphony/stills-input/ios27` and `ios26` (one line
  per PNG, checked against the files) per SC-R03G0306-008 (partial) — Verified 2026-12-04: SHA256SUMS in stills-input/ios27 and ios26 (9 lines each); compare_stills.py now checks them; stills-sums exit 0 (both ok, worst 0/255); a corrupted copy exits 1; script-tests-2 exit 0
