# Tasks: R03-G02-06 — Ripple Clockwork: Touch and spatial interaction

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/interaction.md](contracts/interaction.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G02-06 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers. Push once per gate or every 30 minutes, whichever comes
  first.
- **Order:** write the tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `Scene/ClockSceneFraming.swift`,
    `Scene/ClockShading.swift`, `Scene/RippleClockworkLook.swift`, `docs/api/visualcore-public-api.txt`, the stills
    under `docs/apps/ripple-clockwork/stills-input/`, the pinned interaction digest (set after two agreeing host
    runs), the documents, every run and every commit.
  - Agent A drafts `Packages/VisualCore/Sources/VisualCoreScenes/SteppedControls.swift`,
    `Packages/VisualCore/Sources/VisualCoreScenes/SphereFraming.swift` and their tests
    `Packages/VisualCore/Tests/VisualCoreScenesTests/{SteppedControlsTests,SphereFramingTests}.swift`.
  - Agent B drafts `Packages/VisualCoreRendering/Sources/VisualCoreUI/SceneInputBridge.swift` and
    `Packages/VisualCoreRendering/Tests/VisualCoreUITests/SceneInputBridgeTests.swift`.
  - Agent C drafts `Scene/RippleClockworkPicking.swift`, `Scene/RippleClockworkInteraction.swift` and
    `Scene/RippleClockworkInputMap.swift`.
  - Agent D drafts `SceneTests/RippleClockworkInteractionTests.swift` and
    `SceneTests/Fixtures/interaction-transcripts.json`.
  - Agent E drafts `Experience/RippleClockworkInputView.swift` and the highlight edits in
    `Experience/RippleClockworkLitDrawing.swift` and `Experience/RippleClockworkShaders.swift`.
  - Agent F drafts `ExperienceTests/RippleClockworkInputTests.swift`.
  - Agent G (after A and B are installed) drafts the Harmonic Helix adoption in
    `HarmonicHelix/Scene/{HarmonicHelixInteraction,HarmonicHelixInputMap,HarmonicHelixPicking,HelixSceneFraming}.swift`
    and `HarmonicHelix/Experience/HarmonicHelixInputView.swift`.
- **Fixtures:** the R03-G02-03 curriculum levels rc-001, rc-021, rc-042 and rc-081 at their start settings (rc-042 and
  rc-081 hold selectors and overlapping rings). Transcripts are fixed JSON with synthetic timestamps. Pointer
  locations come from projected ring samples, so nothing is random and no seed is needed (a fixed lattice for
  picking).
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks. No placeholder levels and no
  open-ended generation runs.
- **Paths:** `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/RippleClockwork/` unless a full path is given.

## Phase 1: Setup

- [X] T-R03G0206-001 Baseline: VisualCore, VisualCoreRendering and ExperiencesRound03 must be unchanged since the
  R03-G02-05 record (a882ccde6; `git diff --stat a882ccde6 -- Packages` empty). Re-read research §0. Do not rerun
  tests on an unchanged commit. — Verified 2026-12-03: Packages diff against a882ccde6 empty; research §0 re-read
- [X] T-R03G0206-002 (lead) `Packages/ExperiencesRound03/Package.swift`:
  - add `resources: [.copy("Fixtures")]` to `RippleClockworkSceneTests`;
  - add `VisualCoreUI` (`condition: .when(platforms: [.iOS])`) to `RippleClockworkExperience` and its tests.

  Expected: `swift build --build-tests --package-path Packages/ExperiencesRound03` succeeds. — Verified 2026-12-03: Fixtures resource and iOS VisualCoreUI added; host build in host-framing-r2 exit 0

## Phase 2: Foundational (shared kit, blocks every story)

- [X] T-R03G0206-003 [P] (agent A) `SteppedControlsTests.swift` and `SphereFramingTests.swift`, written first:
  - `SteppedDrag.steps`: 35.9/24 → 1, 36/24 → 2, −36/24 → −2, 5,000/24 with limit 15 → 15, NaN → 0, limit 0 → 0;
  - `ScreenAxis.direction`: +z of a standing axis is (0, −1)-ish; foreshortened below 0.25 → (1, 0); a point
    behind the camera → (1, 0); bit-equal to Helix's `dragDirection` on 16 fixed points of hh-021;
  - `RingTwist`: a ring facing the camera has sense +1, the same ring orbited by π has sense −1; an anticlockwise
    quarter turn at radius 100 pt gives travel ≈ +157 (±0.5); edge-on extent < 22 → nil; finger within 22 pt of c
    → travel 0;
  - `SceneKeyBinding.command(in:input:modifiers:)` exact match; `SceneKeyModifiers` bits shift 1, command 2;
  - `SphereFraming`: `authoredCamera` equals `ClockSceneFraming.camera(_:)` and `HelixSceneFraming.camera(_:)`
    for the same sphere; `orbitLimits` ranges yaw 0.6 ± π, pitch −1.2 … 1.2, distance 1.2 r … 4 r. — Verified 2026-12-03: host-kit exit 0, 25 tests in SteppedControlsTests and SphereFramingTests (R03-G02-06.host-kit)
- [X] T-R03G0206-004 (agent A) `SteppedControls.swift` and `SphereFraming.swift` per contract and data-model.md.
  Expected: T-003 passes (`--name host-kit`), `check_documented_api.py --sources Packages/VisualCore/Sources` passes,
  and the API baseline is updated by the lead (`check_public_api.py --update`, then a clean check). — Verified 2026-12-03: host-kit exit 0; check_public_api PASS (4527 declarations, baseline updated); check_documented_api PASS
- [X] T-R03G0206-005 [P] (agent B) `SceneInputBridgeTests.swift` (iOS) then `SceneInputBridge.swift`:
  - `ScenePointerIDs`: ids 1, 2 for two touches; ending 1 then a new touch gets 1; stable for a touch's life;
  - `SceneKeyCommands.make`: one `UIKeyCommand` per row with the row's input and `UIKeyModifierFlags`, and
    `index(of:)` returns the row; arrows not mirrored (`wantsPriorityOverSystemBehavior` and
    `allowsAutomaticMirroring = false`);
  - `SceneAccessibility.grownFrame`: a 10 × 10 frame grows to 44 × 44 about its centre; a larger frame is unchanged.

  Expected: `--name bridge-27` and `--name bridge-26` (VisualCoreRendering, `VisualCoreUITests/SceneInputBridgeTests`)
  exit 0. — Verified 2026-12-03: bridge-27c and bridge-26 exit 0 (13 XCTest cases each: SceneInputBridgeTests + SceneTextSizeTests); bridge-27b exit 65 on two wrong test expectations (centre 205 − 22 = 183), fixed; API baseline 4549 lines
- [X] T-R03G0206-006 (lead) `Scene/ClockSceneFraming.swift`: `orbitLimits(_:)` and `camera(_:orbit:)` forwarding to
  `SphereFraming` with the bounds sphere; `camera(_:)` stays byte-equal. Expected: RippleClockworkSceneTests and the
  R03-G02-05 look digest `9322dbc8…c65e` unchanged (`--name host-framing`). — Verified 2026-12-03: host-framing-r3 exit 0 (37 tests; PROBE look-digest 9322dbc8… unchanged; authored camera forwarded to SphereFraming)
- [X] T-R03G0206-007 (lead) `Scene/ClockShading.swift` and `Scene/RippleClockworkLook.swift`: `highlight:` (default 0)
  per research D7 and `ClockLook.highlightLuminanceCap` = 0.40. Expected: RippleClockworkLookTests unchanged with the
  same digest; a new test asserts the ring class at highlight 0.5 is brighter, hue within 15°, luminance ≤ 0.40. — Verified 2026-12-03: host-framing-r2 exit 0 (19 tests; look digest unchanged; ring highlight rise 0.131, mean hue 5.6° from the role, peak 0.40)
- [X] T-R03G0206-008 [P] (agent C) `Scene/RippleClockworkPicking.swift` per research D4: ring tubes (ids 0 …),
  node spheres (100 + i), volume capsules (200 + i), path tube (300), particle sphere (400); no sheet; `target(at:…)`
  through `ScenePicker.pick(touch:…)` with `touchRadius` ≥ 22; `twist(gear:…)` builds `RingTwist` with axis
  normalize(0, −V, A), radius A ÷ 1,024 and centre `RippleClockworkField.position(effective gears 0 … g − 1, tick)`
  ÷ 1,024 (research D3). — Verified 2026-12-03: host-interaction-pin exit 0 (13 tests, 39 transcripts; PROBE interaction-digest 354cec8a… equal to host-interaction-4; first runs failed only on an off-screen rc-042 volume, retargeted to rc-081); PROBE picking 64/64 on rc-021, rc-042, rc-081 against the brute force

## Phase 3: US1 — Twist a gear to turn its phase dial (P1)

**Independent test:** host touch transcripts give the expected action lists and fingerprints.

- [X] T-R03G0206-009 [P] [US1] (agent D) `SceneTests/RippleClockworkInteractionTests.swift` and the fixtures: for
  rc-001, rc-021, rc-042 and rc-081, twist forward (+2), twist back (−1) and cancelled-twist transcripts (12). The
  harness applies each action to `RippleClockworkPlay` and reports refusals back.
  - Assert: the expected actions, one per gesture; no action before release; the final fingerprint and moves spent;
    a 0-step twist sends nothing.
  - Edge cases: a second finger cancels the twist and pinches; a system cancel ends the preview with no action; a
    5,000-pt twist clamps to ±(steps − 1); an edge-on ring uses screen +x; a ring seen from behind (yaw + π) turns
    with the finger (same sign of steps as the forward transcript for the same visual motion); a viewport change
    mid-twist loses or doubles nothing; a snapshot of another level clears the selection and pending turn.
  - Print `PROBE interaction-transcript <name> <fingerprint>`. — Verified 2026-12-03: host-interaction-pin exit 0 (13 tests, 39 transcripts; PROBE interaction-digest 354cec8a… equal to host-interaction-4; first runs failed only on an off-screen rc-042 volume, retargeted to rc-081): 22 touch transcripts incl. edge cases
- [X] T-R03G0206-010 [US1] (agent C) `Scene/RippleClockworkInteraction.swift`: the controller per contract and
  data-model.md: arbiter declarations pinch 4/2, double 3/1, tap 2/1, drag 1/1; one pick on the first `began`;
  twist travel through `RingTwist` and `SteppedDrag`; release sends one `.turn`; `RippleClockworkInputSettings`
  ranges stepTravel 8 … 64, touchRadius 22 … 44, highlightGain 0.0 … 1.0, else `.setting(name:value:)` with
  `r3-g02.input`; `previewSettings(_:)`. Expected: T-009 passes (`--name host-interaction`). — Verified 2026-12-03: host-interaction-pin exit 0 (13 tests, 39 transcripts; PROBE interaction-digest 354cec8a… equal to host-interaction-4; first runs failed only on an off-screen rc-042 volume, retargeted to rc-081)

## Phase 4: US2 — Shift a gear's ratio (P1)

**Independent test:** Faster and Slower give the expected shifts and refusals.

- [X] T-R03G0206-011 [P] [US2] (agent D) Shift tests on rc-042 and rc-081: select the selector gear, Faster then
  Slower (keyboard ↑/↓ and accessibility custom actions) give `.shift(selector:by: +1)` and `.shift(…, −1)`, one move
  each; at the last allowed ratio Faster is refused with `ratioOutOfRange`, cue `lockGear`, text "No faster ratio",
  fingerprint unchanged; a dial-only gear offers no Faster/Slower and ↑/↓ do nothing. — Verified 2026-12-03: host-interaction-pin exit 0 (13 tests, 39 transcripts; PROBE interaction-digest 354cec8a… equal to host-interaction-4; first runs failed only on an off-screen rc-042 volume, retargeted to rc-081): shiftTranscripts (4 shifts, two refusals with lockGear)
- [X] T-R03G0206-012 [US2] (agent C) Shift paths in the controller and input map. Expected: T-011 passes. — Verified 2026-12-03: host-interaction-pin exit 0 (13 tests, 39 transcripts; PROBE interaction-digest 354cec8a… equal to host-interaction-4; first runs failed only on an off-screen rc-042 volume, retargeted to rc-081)

## Phase 5: US3 — Pick in depth and look around (P1)

**Independent test:** picking fixtures name the part the CPU ray test names; camera transcripts stay in limits.

- [X] T-R03G0206-013 [P] [US3] (agent D) Picking tests for rc-021, rc-042 and rc-081 at the authored camera: 64
  screen points each on a fixed 8 × 8 lattice over the projected bounds; expected target from an independent brute
  force (ring and path tube segments as capsules, spheres, capsules), nearest in depth; assert 100 % agreement; a
  drag from a node, volume, path, particle or empty point never gives a turn or a shift; the 22-pt fallback selects
  a ring from 15 pt off its centre line. Print `PROBE picking <level> <agree>/64`. — Verified 2026-12-03: host-interaction-pin exit 0 (13 tests, 39 transcripts; PROBE interaction-digest 354cec8a… equal to host-interaction-4; first runs failed only on an off-screen rc-042 volume, retargeted to rc-081): pickingAgreesWithBruteForce 64/64 ×3, surface drags send nothing, 15-pt fallback
- [X] T-R03G0206-014 [P] [US3] (agent D) Camera tests: ±2,000-pt drags and pinches of 0.2 and 5.0 stay within
  `orbitLimits` at every event; a double tap resets exactly; the fingerprint is unchanged; `camera(_:orbit:)` at the
  authored orbit equals `camera(_:)` in target, yaw, pitch and distance. — Verified 2026-12-03: host-interaction-pin exit 0 (13 tests, 39 transcripts; PROBE interaction-digest 354cec8a… equal to host-interaction-4; first runs failed only on an off-screen rc-042 volume, retargeted to rc-081): 7 camera transcripts stay within limits and reset exactly
- [X] T-R03G0206-015 [US3] (agent C) Picking edge cases and camera paths (`CameraGestureMap` π/600, distance clamp,
  double-tap reset, `cameraChanged`); a throwing pick gives `.empty` and no action. Expected: T-013 and T-014 pass. — Verified 2026-12-03: host-interaction-pin exit 0 (13 tests, 39 transcripts; PROBE interaction-digest 354cec8a… equal to host-interaction-4; first runs failed only on an off-screen rc-042 volume, retargeted to rc-081)

## Phase 6: US4 — Play without touch (P1)

**Independent test:** keyboard and accessibility transcripts equal the touch transcripts in actions and moves.

- [X] T-R03G0206-016 [P] [US4] (agent D) Parity tests: for the 12 touch intents of T-009 and the 4 shift intents of
  T-011, keyboard transcripts (Tab to the gear, →/← k times, Return; ↑/↓) and accessibility transcripts
  (`select(gear:)`, increment or decrement, activate; custom actions) give identical action lists and move counts (16 of
  16); ⌘Z, ⇧⌘Z, ⌘R, Space and 0 send undo, redo, restart, commit and reset view; `controls(state:)` gives one adjustable
  control per controllable gear with label "Gear n, phase dial" (or "ratio selector", or both), value "phase step s of
  N" / "ratio q" (plus "pending ±k"), and the actions Faster, Slower (selector gears), Undo, Redo, Restart, Check. — Verified 2026-12-03: host-interaction-pin exit 0 (13 tests, 39 transcripts; PROBE interaction-digest 354cec8a… equal to host-interaction-4; first runs failed only on an off-screen rc-042 volume, retargeted to rc-081): keyboardAndAccessibilityMatchTouch 16/16 intents
- [X] T-R03G0206-017 [US4] (agent C) `Scene/RippleClockworkInputMap.swift`: `ClockKeyCommand` (13) with its
  `SceneKeyBinding` table, `controls(state:)`, command handling. Expected: T-016 passes. — Verified 2026-12-03: host-interaction-pin exit 0 (13 tests, 39 transcripts; PROBE interaction-digest 354cec8a… equal to host-interaction-4; first runs failed only on an off-screen rc-042 volume, retargeted to rc-081): commandsAndControls (13 commands, labels, values, actions)

## Phase 7: US5 — Clear answers to impossible moves (P2)

**Independent test:** each refusal yields its cue and announcement and keeps the fingerprint.

- [X] T-R03G0206-018 [P] [US5] (agent D) Refusal tests, one per `RejectReason` (9): `unknownControl` and
  `stepOutOfRange` and `invalidAmount` from forged actions, `ratioOutOfRange`, `budgetExhausted`, `levelEnded`
  (a twist explains once, solved or failed text), `staleTick` (cue `none`, no text), `nothingToUndo`,
  `nothingToRedo`; each with its cue, its text from research D9 (shared `SceneAnnouncements`), unchanged fingerprint
  and no retry. — Verified 2026-12-03: host-interaction-pin exit 0 (13 tests, 39 transcripts; PROBE interaction-digest 354cec8a… equal to host-interaction-4; first runs failed only on an off-screen rc-042 volume, retargeted to rc-081): refusalsAnnounceAndKeepTheState (9 reasons)
- [X] T-R03G0206-019 [US5] (agent C) `rejected(_:action:state:)` and the text table. Expected: T-018 passes. — Verified 2026-12-03: host-interaction-pin exit 0 (13 tests, 39 transcripts; PROBE interaction-digest 354cec8a… equal to host-interaction-4; first runs failed only on an off-screen rc-042 volume, retargeted to rc-081)

## Phase 8: Replay, iOS bridge, highlight

- [X] T-R03G0206-020 [US1] (agent D, lead pins) Replay test: every transcript replayed twice gives equal outputs; the
  applied action lists feed the R03-G02-02 replay digest; the SHA-256 of all results (lines "<name> <fingerprint>
  <replay digest>") is pinned as `pinnedInteractionDigest` and printed `PROBE interaction-digest <hex>`; "RECORD"
  fails until the lead pins it after two agreeing host runs (`--name host-interaction-pin`). — Verified 2026-12-03: host-interaction-pin exit 0 (13 tests, 39 transcripts; PROBE interaction-digest 354cec8a… equal to host-interaction-4; first runs failed only on an off-screen rc-042 volume, retargeted to rc-081): every transcript replayed twice; digest pinned
- [X] T-R03G0206-021 [P] [US4] (agent E) `Experience/RippleClockworkInputView.swift` over the shared bridge:
  `ScenePointerIDs` for touches, `SceneKeyCommands` from the `ClockKeyCommand` table, accessibility elements from
  `SceneAccessibility.elements(for:in:showsResetView:handler:)` with `grownFrame` to the HUD target, reset view while
  `orbit.isMoved`; internal test entry points `send(_:)`, `perform(_:)`, `performAccessibility(id:action:)`. — Verified 2026-12-03: interaction-27c and interaction-26 exit 0 (PROBE input-view keys=13 elements=3 hidden=3 twist=54.0 turned=2 reset=true); text size and frame growth from SceneTextSize and SceneElement.grown; key titles nonisolated
- [X] T-R03G0206-022 [P] [US1] (agent E) Highlight: `u_highlight` in `RippleClockworkShaders` (ring class adds
  `u_highlight * role`, cap 0.40 when > 0; default 0.0) and `RippleClockworkLitDrawing.setHighlight(gear:gain:)`,
  uniform only, no rebuild; skipped in the unlit fallback. — Verified 2026-12-03: interaction-27c/26 exit 0: PROBE input-highlight-parity max=0 over 64×64, fallback equal=true; experience-27 exit 0 (21 tests, R03-G02-05 lit and still tests unchanged)
- [X] T-R03G0206-023 [US4] (agent F) `ExperienceTests/RippleClockworkInputTests.swift`:
  - input view: 13 key commands with the table's inputs and modifiers; one element per controllable gear plus reset
    view after a camera drag; frames from the shared projection; synthetic pointer events and element activation
    give the pure controller's outputs; print `PROBE input-view`;
  - highlight parity: a 64 × 64 highlighted-ring grid (gain 0.5) within 2/255 of `ClockShading.shade(…highlight:)`;
  - stills (SC-007, SC-008) for rc-001, rc-042 and rc-081: a selection still (gear 0 highlighted; its mean encoded
    luminance exceeds the unhighlighted still by ≥ 0.05, hue within 15°) and a preview still (gear 0's dial at
    pending +2), each printed `PROBE input-still <id>-<kind> sha256=<hex>`, written under `VC_WRITE_STILLS`.

  Expected: `--name interaction-27` and `--name interaction-26` exit 0. — Verified 2026-12-03: interaction-27c and interaction-26 exit 0 (4 tests each; still hashes equal on both runtimes); interaction-27 failed to compile (title actor), 27b failed the hue-shift reading, amended to SC-007 per research implement amendment 3

## Phase 9: Harmonic Helix adopts the kit

- [X] T-R03G0206-024 (agent G, after T-004 and T-005) Helix adoption per research D1: `HelixKeyModifiers` becomes a
  typealias of `SceneKeyModifiers`; the key table uses `SceneKeyInput`; `pendingTurn` uses `SteppedDrag`;
  `dragDirection` forwards to `ScreenAxis.direction`; the announcement texts come from `SceneAnnouncements`;
  `HelixSceneFraming.camera(_:)`, `orbitLimits(_:)`, `camera(_:orbit:)` forward to `SphereFraming`; the input view uses
  `ScenePointerIDs`, `SceneKeyCommands` and `grownFrame`. Expected: HarmonicHelixInteractionTests with the pinned
  digest `8e33f2c0…7ead` and HarmonicHelixLookTests unchanged (`--name host-helix`); HarmonicHelixExperienceTests on
  both runtimes with `PROBE input-still` hashes equal to the committed `docs/apps/harmonic-helix/stills-input` PNGs
  (`--name helix-27`, `--name helix-26`). — Verified 2026-12-03: host-helix exit 0 (92 tests; PROBE interaction-digest 8e33f2c0…7ead and look digest unchanged); helix-27-regression and helix-26-regression exit 0 (harmonic_helix_regression.py sim27/sim26: golden, 122-test suites, presenter/fault parts; golden stills byte-unchanged); input-still hashes equal the committed PNGs; whole-target helix-27/26 fail .readback before and after the change (helix-27-before)

## Phase 10: Polish and evidence

- [X] T-R03G0206-025 (lead) Stills: rerun T-023's still test on both runtimes with `TEST_RUNNER_VC_WRITE_STILLS`
  exported to `docs/apps/ripple-clockwork/stills-input/<runtime>`; compare with `scripts/compare_stills.py` (2/255). — Verified 2026-12-03: stills-27c and stills-26c exit 0 with TEST_RUNNER_VC_WRITE_STILLS; 6 PNGs per runtime in docs/apps/ripple-clockwork/stills-input, byte-identical across iOS 27.2 and 26.5 and equal to the PROBE input-still hashes (stills-27/26 ran 0 tests, 27b/26b refused a method id)
- [X] T-R03G0206-026 (lead) Docs: README (R03-G02 row and VisualCore kit), `Packages/VisualCore/README.md` and
  `Packages/VisualCoreRendering/README.md` sections for the kit, `docs/automatedtesting.md` lesson and date. — Verified 2026-12-03: README R03-G02 row and date, VisualCore and VisualCoreRendering README kit sections, docs/automatedtesting.md lesson and date; validate_docs PASS (496 dossiers)
- [X] T-R03G0206-027 (lead) Closing checks: ci-local on VisualCore, VisualCoreRendering (host) and ExperiencesRound03;
  `check_public_api.py`, `check_documented_api.py`; the reference regression in two chunks; `validate_docs.py`;
  script tests (alone); `build_catalog.py --check` last before record. — Verified 2026-12-03: visualcore-host exit 0; ci-local exit 0 (ExperiencesRound03, 122 tests in 14 suites); VisualCoreRendering has no macOS host build (iOS-only ANGLE xcframeworks, rendering-host exit 1 at link) so its tests ran on the simulators (bridge-27d, bridge-26b exit 0); check_public_api and check_documented_api PASS; reference-1 and reference-2 exit 0; script-tests-2 exit 0 (1,028 tests, after replacing NSSelectorFromString in the bridge tests and rewriting the Helix package manifest); build_catalog --check PASS
- [ ] T-R03G0206-028 [device] Touch latency, twist feel, VoiceOver and hardware keyboard on D1–D3 after
  ImplementationLock-100 (evidence ids D1-R03G0206-01 … D3-R03G0206-01). Not before the lock.

## Dependencies

- Phase 1 → Phase 2 (T-003/T-004 and T-005 block every story; T-006/T-007 block US3 and the highlight).
- US1 (T-009/T-010) → US2, US3, US4, US5 (the controller).
- T-021/T-022 → T-023 → T-025.
- T-024 after T-004 and T-005; independent of the Ripple stories.
- Everything → T-026, T-027; T-028 only after ImplementationLock-100.

## Parallel example

Agents A and B draft the shared kit while agent C drafts the picking file and agent D the host tests against the
contract; once the kit is installed, agents E, F and G work in parallel on disjoint files.

## Implementation strategy

MVP: the shared kit plus US1 (twist a gear). Then US2 (shift), US3 (picking and camera), US4 (keyboard and
VoiceOver), US5 (refusals), the iOS bridge and highlight, and the Helix adoption, each proven by its own run-check.

## Phase 11: Convergence

- [X] T-R03G0206-029 Run `RippleClockworkSceneTests` (the 39 interaction transcripts with the pinned digest) on
  sim-27.2 and sim-26.5 (`--name converge-27`, `--name converge-26`) and confirm `PROBE interaction-digest 354cec8a…`
  and every transcript's action list, fingerprint and replay digest on both runtimes per SC-R03G0206-001 and
  SC-R03G0206-006 (partial) — Verified 2026-12-03: converge-27 and converge-26 exit 0 (RippleClockworkSceneTests, 50 tests in 3 suites each; PROBE interaction-digest 354cec8a… and look digest 9322dbc8… on both; every PROBE interaction-transcript line equal across iOS 27.2, iOS 26.5 and the host run host-interaction-pin)
