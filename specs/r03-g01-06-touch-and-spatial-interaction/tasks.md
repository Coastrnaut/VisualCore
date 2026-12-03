# Tasks: R03-G01-06 — Harmonic Helix: Touch and spatial interaction

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/interaction.md](contracts/interaction.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G01-06 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers. Push once per gate or every 30 minutes, whichever comes
  first.
- **Order:** write the tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns:
    - `Package.swift`, `Scene/HelixSceneFraming.swift`, `Scene/HelixShading.swift` and `scripts/compare_stills.py`;
    - the stills under `docs/apps/harmonic-helix/stills-input/` and the pinned interaction digest (set after two
      agreeing host runs);
    - the documents, every run and every commit.
  - Agent A drafts `Scene/HarmonicHelixPicking.swift`, `Scene/HarmonicHelixInteraction.swift` and
    `Scene/HarmonicHelixInputMap.swift`.
  - Agent B drafts `SceneTests/HarmonicHelixInteractionTests.swift` and
    `SceneTests/Fixtures/interaction-transcripts.json`.
  - Agent C drafts `Experience/HarmonicHelixInputView.swift` and the highlight edits in
    `Experience/HarmonicHelixLitDrawing.swift` and `Experience/HarmonicHelixShaders.swift`.
  - Agent D drafts `ExperienceTests/HarmonicHelixInputTests.swift`.
- **Fixtures:** the R03-G01-03 curriculum levels hh-001, hh-021, hh-061 and hh-081 at their witness settings
  (hh-061 and hh-081 hold the crossings). Transcripts are fixed JSON with synthetic timestamps. Pointer locations
  come from projected spiral samples, so nothing is random and there is no seed.
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks. No placeholder levels and no
  open-ended generation runs.
- **Paths:** `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/HarmonicHelix/`.

## Phase 1: Setup

- [X] T-R03G0106-001 Baseline:
  - VisualCore and VisualCoreRendering must be unchanged since the R03-G01-05 record (git diff empty).
  - ExperiencesRound03 must be at R03-G01-05's recorded tests (look-27-r6, look-26-r2, ci-local exit 0).
  - Do not rerun on an unchanged commit. Re-read research §0. — Verified 2026-12-03: R03-G01-05 record 4155dd2af; VisualCore, VisualCoreRendering, ExperiencesRound03 diff empty; look-27-r6, look-26-r2, ci-local exit 0
- [X] T-R03G0106-002 (lead) `Packages/ExperiencesRound03/Package.swift`:
  - add `resources: [.copy("Fixtures")]` to `HarmonicHelixSceneTests`;
  - add VisualCoreUI (iOS only, `condition: .when(platforms: [.iOS])`) to `HarmonicHelixExperience` if it is
    missing.

  Expected: `swift build --build-tests` succeeds on the host. — Verified 2026-12-03: Fixtures resource and iOS VisualCoreUI added; host build in host-framing exit 0

## Phase 2: Foundational

- [X] T-R03G0106-003 (lead) `Scene/HelixSceneFraming.swift`: add `orbitLimits(_:)` and `camera(_:orbit:)` per
  research D6:
  - yaw 0.6 ± π, pitch −1.2 … 1.2, distance 1.2 r … 4 r;
  - near 0.25 r, far distance + 2 r.

  `camera(_:)` stays byte-equal. Expected: the R03-G01-04 scene tests and the look digest are unchanged (host run
  `--name host-framing`). — Verified 2026-12-03: host-framing exit 0 (35 tests, R03-G01-04 scene tests unchanged)
- [X] T-R03G0106-004 (lead) `Scene/HelixShading.swift`: add the `highlight:` overload (multiplies the spiral rim term
  only). The existing overload calls it with 1. Expected: HarmonicHelixLookTests pass unchanged, with the same
  digest. — Verified 2026-12-03: host-framing exit 0 (HarmonicHelixLookTests, pinned look digest unchanged)
- [X] T-R03G0106-005 [P] (agent A) `Scene/HarmonicHelixPicking.swift` per contract and research D4:
  - spiral tubes from `HarmonicHelixSceneCompiler.worldSamples` with radius 0.12 (ids 0…; a degenerate spiral gives a
    sphere);
  - ring meshes (100…) and volume meshes (200…); markers are excluded;
  - `target(at:…)` through `ScenePicker.pick(touch:…)` with `touchRadius` ≥ 22;
  - `dragDirection` per D3: foreshortening threshold 0.25; (1, 0) behind the camera. — Verified 2026-12-03: host-interaction and host-interaction-pin exit 0 (29 tests; picking 64/64 on hh-021, hh-061, hh-081)

## Phase 3: US1 — Turn a spiral by dragging it (P1)

**Independent test:** host touch transcripts give the expected action lists and fingerprints.

- [X] T-R03G0106-006 [P] [US1] (agent B) `SceneTests/HarmonicHelixInteractionTests.swift` and the fixtures. For hh-001,
  hh-021, hh-061 and hh-081, write turn forward (+2), turn back (−1) and cancelled-drag transcripts (12 in all). The
  harness applies each action to `HarmonicHelixPlay` and reports refusals back.
  - Assert: exactly the expected actions, one per gesture.
  - Assert: the final fingerprint, the moves spent, and no action before release.
  - Assert: a 0-step drag sends nothing.
  - Edge cases (spec §Edge Cases): a second finger during a dial drag cancels it and pinches; a system cancel ends
    the preview with no action; a 5,000-pt drag clamps to ±(steps − 1); a viewport change mid-drag loses or doubles
    no action; a snapshot of another level clears the selection and the pending turn.
  - Print `PROBE interaction-transcript <name> <fingerprint>`. — Verified 2026-12-03: host-interaction and host-interaction-pin exit 0 (29 tests; 22 touch transcripts incl. edge cases)
- [X] T-R03G0106-007 [US1] (agent A) `Scene/HarmonicHelixInteraction.swift`: the controller per the contract and
  data-model.md.
  - The `GestureArbiter` declarations are pinch 4/2, double 3/1, tap 2/1 and drag 1/1.
  - The pick is made on the first `began` with the touch-down snapshot.
  - `spiralPress` → `dialDrag` gives a pending turn of round(travel · u / `stepTravel`), clamped to ±(steps − 1).
  - Release sends one `.turn`; cancel or a second pointer clears it.
  - `HelixInputSettings` ranges: stepTravel 8 … 64, touchRadius 22 … 44, highlightRim 1.0 … 1.5, else
    `.setting(name:value:)` with `r3-g01.input`.

  Expected: T-006 passes (`--name host-interaction`). — Verified 2026-12-03: host-interaction and host-interaction-pin exit 0 (29 tests; controller with the ADR-0012 arbiter fix, arbiter-red exit 1 then visualcore-host exit 0)

## Phase 4: US2 — Pick the right spiral in depth (P1)

**Independent test:** picking fixtures name the part the CPU ray test names.

- [X] T-R03G0106-008 [P] [US2] (agent B) Picking tests for hh-021, hh-061 and hh-081 at the authored camera: 64
  screen points each, on a fixed 8 × 8 lattice over the scene bounds' projection.
  - Expected target: an independent brute-force ray test over the tube segments (capsules) and the ring and volume
    triangles, nearest in depth.
  - Assert 100 % agreement.
  - Assert that a touch on a ring, a volume or empty space never gives a turn (drag transcripts from those points).
  - Assert the 22-pt fallback: a point 15 pt off a tube's centre line selects it.
  - Print `PROBE picking <level> <agree>/64`. — Verified 2026-12-03: host-interaction and host-interaction-pin exit 0 (29 tests; brute-force agreement 64/64 ×3, 15-pt fallback selects the tube)
- [X] T-R03G0106-009 [US2] (agent A) Complete the picking edge cases: a degenerate spiral as a sphere; a pick that
  throws gives `.empty` and no action. Expected: T-008 passes. — Verified 2026-12-03: host-interaction and host-interaction-pin exit 0 (29 tests; degenerate spiral as sphere, throwing pick gives .empty)

## Phase 5: US3 — Look around the braid (P1)

**Independent test:** camera transcripts stay within limits; a reset returns the authored view.

- [X] T-R03G0106-010 [P] [US3] (agent B) Camera tests:
  - drags on empty space of ±2,000 pt in x and y, and pinches of 0.2 and 5.0, keep yaw, pitch and distance within
    `orbitLimits` at every event;
  - a double tap resets to the authored values exactly;
  - the play fingerprint is unchanged after every camera transcript;
  - `camera(_:orbit:)` at the authored orbit equals `camera(_:)` in target, yaw, pitch and distance. — Verified 2026-12-03: host-interaction and host-interaction-pin exit 0 (29 tests; 7 camera transcripts within orbitLimits, exact reset)
- [X] T-R03G0106-011 [US3] (agent A) The camera paths in the controller: `CameraGestureMap` at π/600 per point,
  distance clamping, and double-tap reset. `cameraChanged` is set. Expected: T-010 passes. — Verified 2026-12-03: host-interaction and host-interaction-pin exit 0 (29 tests; camera map π/600, distance clamp, double-tap reset)

## Phase 6: US4 — Play without touch (P1)

**Independent test:** keyboard and accessibility transcripts equal the touch transcripts in actions and moves.

- [X] T-R03G0106-012 [P] [US4] (agent B) Parity tests:
  - for each of the 12 touch intents of T-006, a keyboard transcript (Tab to the dial, →/← k times, Return) and an
    accessibility transcript (`select(dial:)`, increment or decrement k times, apply) give identical action lists and
    move counts (a cancelled drag corresponds to Escape, or to moving focus away, with no action);
  - ⌘Z, ⇧⌘Z, ⌘R, Space and 0 send undo, redo, restart, commit and reset view;
  - `controls(state:)` gives one adjustable control per dial with label "<colour> spiral <n>", value
    "step s of n" (plus "pending ±k" while pending) and the actions Undo, Redo, Restart, Check. — Verified 2026-12-03: host-interaction and host-interaction-pin exit 0 (29 tests; keyboard and accessibility parity on 12 intents)
- [X] T-R03G0106-013 [US4] (agent A) `Scene/HarmonicHelixInputMap.swift`:
  - `HelixKeyCommand` and its key table (data-model.md);
  - `controls(state:)`;
  - the command handling in the controller, with pending clearing per research D5.

  Expected: T-012 passes. — Verified 2026-12-03: host-interaction and host-interaction-pin exit 0 (29 tests; key table, controls(state:), pending clearing)

## Phase 7: US5 — Clear answers to impossible moves (P2)

**Independent test:** each refusal yields its cue and announcement and keeps the fingerprint.

- [X] T-R03G0106-014 [P] [US5] (agent B) Refusal tests, 8 cases:
  - budget exhausted;
  - level ended (drag explains once);
  - nothing to undo;
  - nothing to redo;
  - stale tick;
  - a step-out-of-range set from a forged action;
  - an invalid amount;
  - an unknown dial.

  Each must give its cue and its announcement text from the data-model.md table (`staleTick`: cue `none`, no
  announcement; `levelEnded` solved or failed text), the unchanged fingerprint, and no retry. — Verified 2026-12-03: host-interaction and host-interaction-pin exit 0 (29 tests; 8 refusal cases incl. solved and failed texts)
- [X] T-R03G0106-015 [US5] (agent A) `rejected(_:action:)` and the announcement table. Expected: T-014 passes. — Verified 2026-12-03: host-interaction and host-interaction-pin exit 0 (29 tests; rejected(_:action:state:) and the announcement table)

## Phase 8: Replay and iOS bridge

- [X] T-R03G0106-016 [US1] (agent B, lead pins) Replay test:
  - every transcript is replayed twice and gives equal outputs;
  - the applied action lists feed the R03-G01-02 replay digest;
  - the SHA-256 of all transcript results (canonical lines "<name> <fingerprint> <replay digest>") is pinned as
    `pinnedInteractionDigest` and printed `PROBE interaction-digest <hex>`.

  While it is "RECORD", the test fails. The lead pins it after two agreeing host runs (`--name host-interaction-pin`). — Verified 2026-12-03: host-interaction-pin exit 0; digest 8e33f2c0…7ead pinned after two agreeing runs
- [X] T-R03G0106-017 [P] [US4] (agent C) `Experience/HarmonicHelixInputView.swift` per the contract:
  - touches become `PointerEvent`s (points, `UITouch.timestamp`, ids per touch);
  - `keyCommands` come from the table;
  - accessibility elements come from `SceneAccessibility.elements(for:in:showsResetView:handler:)`, with the reset
    view shown when `orbit.isMoved`;
  - `handler` receives each output. — Verified 2026-12-03: interaction-27 and interaction-26 exit 0 (PROBE input-view keys=11, element per dial, reset view after a camera drag; pointer, key and accessibility parity with the pure controller)
- [X] T-R03G0106-018 [P] [US1] (agent C) Highlight:
  - `u_highlight` in `HarmonicHelixShaders` (it multiplies the spiral emission, research D7 amendment 1; the default
    uniform is 1.0);
  - `HarmonicHelixLitDrawing.setHighlight(spiral:factor:)`, uniform only, with no rebuild. — Verified 2026-12-03: interaction-27 and interaction-26 exit 0 (highlight parity 0/255 at 1.3, emission factor per research D7 amendment 1; R03-G01-05 lit tests unchanged)
- [X] T-R03G0106-019 [US4] (agent D) `ExperienceTests/HarmonicHelixInputTests.swift`:
  - **Input view:** create it with a fixture level and assert:
    - 11 key commands with the table's inputs and modifiers;
    - one accessibility element per dial, plus reset view after a camera drag; frames from the shared projection of
      the spiral bounds, and a spiral outside the view gives a hidden element;
    - activating an element and synthetic pointer events (through the view's pointer entry point) give the same
      outputs as the pure controller.
    Print `PROBE input-view`.
  - **Highlight parity:** a 64 × 64 highlighted-spiral grid (factor 1.3) within 2/255 of
    `HelixShading.shade(…highlight: 1.3)`.
  - **Highlight and preview stills (SC-007, SC-008):** for hh-001, hh-061 and hh-081:
    - a selection still (spiral 0 highlighted) whose spiral-0 mean luminance exceeds the unhighlighted still by
      ≥ 0.05, with hue within 15°;
    - a preview still (spiral 0 at pending +2);
    - each printed `PROBE input-still <id>-<kind> sha256=<hex>`.
    The PNGs are written under `VC_WRITE_STILLS`.

  Run as `--name interaction-27` and `--name interaction-26`. — Verified 2026-12-03: interaction-27 and interaction-26 exit 0 (18 experience tests; luminance rise 0.108 … 0.121, hue within 3.7° of the role; 6 input stills with SHA-256 PROBEs)
- [X] T-R03G0106-020 [US1] (lead) Write the stills to `docs/apps/harmonic-helix/stills-input/ios27/` and `.../ios26/`
  and generalize `scripts/compare_stills.py` to take two folders (default: the lit stills). Then compare (≤ 2/255) as
  `--name stills-compare`. — Verified 2026-12-03: stills-compare exit 0: 6 input stills, ios27 and ios26 byte-identical (0/255); compare_stills.py --dir
- [ ] T-R03G0106-021 [device] After ImplementationLock-100, on D1–D3:
  - touch latency;
  - drag feel at 24 pt per step;
  - VoiceOver and a hardware keyboard.
  Do not update D3 from iPadOS 26.5.

## Phase 9: Polish and evidence

- [X] T-R03G0106-022 Run `--name ci-local -- swift test --package-path Packages/ExperiencesRound03`. — Verified 2026-12-03: ci-local exit 0 (ExperiencesRound03 host suite: 77 tests in 8 suites plus 46 in 3, all pass)
- [X] T-R03G0106-023 VisualCore changed only by the ADR-0012 arbiter fix. Run the reference regression in two
  chunks: `--name reference-1` and
  `--name reference-2`. — Verified 2026-12-03: reference-1 exit 0 and reference-2 exit 0 (4/4 steps) after the ADR-0012 arbiter fix
- [X] T-R03G0106-024 Docs:
  - update the README R03-G01 row and `docs/automatedtesting.md` (pointer transcripts as fixtures, depth-pick
    fixtures against a brute force, input parity across touch, keyboard and VoiceOver);
  - render the docs, then run `--name docs`. — Verified 2026-12-03: docs exit 0 (README R03-G01 row, automatedtesting pointer-transcript, depth-pick and input-parity lessons, render then validate: 16 checks, 0 problems)
- [X] T-R03G0106-025 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-03: script-tests exit 0 (run alone; ledger tree unchanged)
- [X] T-R03G0106-026 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal, run
  `build_catalog.py --check`, record and push. — Verified 2026-12-03: converge round 2 appended nothing; sealed (16 passing), build_catalog --check PASS, recorded pass

## Dependencies

- T-001 → T-002 → T-003 and T-004 (lead) → T-005 (agent A) → the US phases.
- **Agent B in parallel with A:** T-006, T-008, T-010, T-012, T-014 and T-016 are drafted against the contract in
  parallel with A's T-005, T-007, T-009, T-011, T-013 and T-015.
- **Agents C and D:** C's T-017 and T-018 run in parallel with A and B. D's T-019 needs A, C and the lead's T-004.
- T-020 follows T-019. Phase 9 comes last.

## Parallel example

One message spawns agents A, B, C and D, each in an isolated copy with its own files only. The lead installs,
builds, runs host-interaction, interaction-27 and interaction-26, ticks and commits.

## Implementation strategy

MVP: US1 and US2 on the host (touch transcripts and depth picking). Then US3 and US4 parity, US5 refusals, the
replay digest, and the iOS bridge with stills.

## Phase 10: Convergence

- [X] T-R03G0106-027 Make `HarmonicHelixInputView.time(now:)` and `cancelGesture()` public with `///` docs, so the
  integration presenter can expire the double-tap window each frame and cancel on teardown. Add a simulator check
  to `ExperienceTests/HarmonicHelixInputTests.swift`: a tap on spiral 0 selects dial 0, the selection holds through
  `time(now:)`, a tap on empty space clears it, and `cancelGesture()` ends a dial drag with no action. (Corrected at
  implement: the first run showed a tap resolving at release, not after the window.) Per FR-005, FR-011 and US3/AC2
  (partial). — Verified 2026-12-03: converge-27-r2 and converge-26-r2 exit 0 (PROBE input-tap-timing: selected at release, window expired through time(now:), cleared on empty, cancelGesture sends nothing); first runs converge-27/26 exit 65 corrected the task's premise
- [X] T-R03G0106-028 Record the dial-of-a-spiral mapping in data-model.md and research.md (amendment 3):
  - a drag turns the selected dial when it lies on the touched spiral, else that spiral's lowest dial;
  - a repeated tap cycles through the spiral's dials;
  - a spiral with no dial acts as empty space;
  - accessibility labels add ", dial k" when a spiral has several dials;
  - element frames use `HarmonicHelixPicking.dialPickables`.
  Per US1/AC1 d(s) and FR-007 (partial). — Verified 2026-12-03: docs-converge exit 0 (data-model §Dial of a spiral, research amendment 3; matches dialFor and tapDial)
- [X] T-R03G0106-029 Add a fallback check to `ExperienceTests/HarmonicHelixInputTests.swift`: on a lit drawing that
  fell back to unlit, `setHighlight(spiral: 0, factor: 1.3)` draws without error and the frame equals the
  unhighlighted fallback frame. Per the spec edge case "lit drawing fell back" and plan fail-closed (partial). — Verified 2026-12-03: converge-27-r2 and converge-26-r2 exit 0 (PROBE input-fallback-highlight equal=true)
