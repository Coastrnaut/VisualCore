# Tasks: R03-G05-06 — Color Alchemy Spires: Touch and spatial interaction

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/interaction.md](contracts/interaction.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G05-06 --name <check> -- <command>`
  (relative paths only; every check name new).
- **Commits:** commit after each task with explicit paths and no trailers; `prepush_scan.py` passes before each push
  to `origin main`.
- **Order:** write the tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `ColorAlchemySpires/Scene/SpireShading.swift`,
    `ColorAlchemySpires/Scene/ColorAlchemySpiresLook.swift`, `ColorAlchemySpires/SceneTests/
    ColorAlchemySpiresLookTests.swift`, `docs/api/visualcore-public-api.txt`, every package manifest, the stills under
    `docs/apps/color-alchemy-spires/stills-input/`, the pinned interaction digest (set after two agreeing host runs),
    the documents, every run and every commit.
  - Agent A drafts `Packages/VisualCore/Sources/VisualCoreScenes/CarryGesture.swift` and
    `Packages/VisualCore/Tests/VisualCoreScenesTests/CarryGestureTests.swift`.
  - Agent B drafts `Packages/VisualCore/Sources/VisualCoreScenes/SelectionHighlight.swift`,
    `Packages/VisualCore/Sources/VisualCoreScenes/SceneInputRanges.swift` and their tests
    `SelectionHighlightTests.swift`, `SceneInputRangesTests.swift` in
    `Packages/VisualCore/Tests/VisualCoreScenesTests/`.
  - Agent C drafts `Packages/VisualCoreRendering/Sources/VisualCoreUI/SceneInputHost.swift` and
    `Packages/VisualCoreRendering/Tests/VisualCoreUITests/SceneInputHostTests.swift`.
  - Agent D drafts `ColorAlchemySpires/Scene/ColorAlchemySpiresPicking.swift`,
    `ColorAlchemySpires/Scene/ColorAlchemySpiresInteraction.swift` and
    `ColorAlchemySpires/Scene/ColorAlchemySpiresInputMap.swift`.
  - Agent E drafts `ColorAlchemySpires/SceneTests/ColorAlchemySpiresInteractionTests.swift` and
    `ColorAlchemySpires/SceneTests/Fixtures/interaction-transcripts.json`.
  - Agent F drafts `ColorAlchemySpires/Experience/ColorAlchemySpiresInputView.swift` and the highlight edits in
    `ColorAlchemySpires/Experience/ColorAlchemySpiresLitDrawing.swift` and
    `ColorAlchemySpires/Experience/ColorAlchemySpiresShaders.swift`.
  - Agent G (after B is installed) drafts the adoptions in `PrismSymphony/Scene/PrismSymphonyInteraction.swift`,
    `PrismSymphony/Experience/PrismSymphonyLitDrawing.swift`, `RippleClockwork/Scene/RippleClockworkInteraction.swift`,
    `RippleClockwork/Experience/RippleClockworkLitDrawing.swift`,
    `HarmonicArchipelago/Scene/HarmonicArchipelagoInteraction.swift`,
    `HarmonicArchipelago/Experience/HarmonicArchipelagoLitDrawing.swift`,
    `HarmonicArchipelago/Scene/ArchipelagoShading.swift` and `HarmonicHelix/Scene/HarmonicHelixInteraction.swift`.
  - Agent H (after C is installed) drafts the adoptions in `PrismSymphony/Experience/PrismSymphonyInputView.swift` and
    `RippleClockwork/Experience/RippleClockworkInputView.swift`.
  - Agent I (after C is installed) drafts the adoptions in
    `HarmonicArchipelago/Experience/HarmonicArchipelagoInputView.swift` and
    `HarmonicHelix/Experience/HarmonicHelixInputView.swift`.
  - Agent K drafts `ColorAlchemySpires/ExperienceTests/ColorAlchemySpiresInputTests.swift` and the highlight cases in
    `ColorAlchemySpires/ExperienceTests/ColorAlchemySpiresLookParityTests.swift`.
- **Fixtures:** the R03-G05-03 curriculum levels cas-001, cas-021, cas-041 and cas-081 at their start stacks (cas-041
  and cas-081 have beams at levels 1 and 2 in front of plinths). Transcripts are fixed JSON with synthetic timestamps.
  Pointer locations come from projected part centres and tray slot centres plus fixed offsets, and the picking points
  lie on a fixed 8 × 8 lattice, so nothing is random and no seed is needed.
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks. No placeholder levels and no
  open-ended generation runs.
- **Paths:** game paths are under `Packages/ExperiencesRound03/` unless a full path is given.

## Phase 1: Setup

- [X] T-R03G0506-001 Baseline: VisualCore, VisualCoreRendering and ExperiencesRound03 must be unchanged since the
  R03-G05-05 record (2eda8b4b0; `git diff --stat 2eda8b4b0 -- Packages` empty). Do not rerun tests on an unchanged
  commit. — Verified 2026-12-05: Packages diff against 2eda8b4b0 empty before the first edit
- [X] T-R03G0506-002 (lead) `Packages/ExperiencesRound03/Package.swift`:
  - add `resources: [.copy("Fixtures")]` to `ColorAlchemySpiresSceneTests`;
  - add `VisualCoreUI` (`condition: .when(platforms: [.iOS])`) to `ColorAlchemySpiresExperience` and its tests.

  Expected: `swift build --build-tests --package-path Packages/ExperiencesRound03` succeeds (`--name host-build`). —
  Verified 2026-12-05: run-check host-build exit 0

## Phase 2: Foundational (shared lifts, blocks every story)

- [X] T-R03G0506-003 [P] (agent A) `CarryGestureTests.swift`, written first, with `Source = Int`, `Target = Int`:
  - a tap on `.source(s)`, `.blockedSource(s)` and `.selectable(s)` gives `[.select(s)]`; on `.blocker` nothing; on
    `.empty` `[.clearSelection]`; a double tap on `.empty` resets the orbit (`cameraChanged`);
  - a drag from `.source(s)` past 10 points gives `.select(s)`, then `.hover(t)` for its first target and on every
    change only; release with last hover t gives exactly one `.drop(s, t)`; release with last hover nil gives
    `.cancelCarry`; no camera change while carrying;
  - a second pointer during a carry gives `.cancelCarry` and the pinch changes the distance; `cancel()` and a
    cancelled pointer give `.cancelCarry`; the flow stays inert until every pointer lifts;
  - `.blockedSource(s)` drag gives `.blocked(s)` once and orbits; a drag from `.source` while `ended` gives `.explain`
    once and nothing carried; drags from `.selectable`, `.blocker` and `.empty` orbit at π/600 rad per point within the
    limits;
  - non-finite locations and timestamps are ignored; two runs of one transcript give equal outputs. — Verified
    2026-12-05: run-check host-carry exit 0 (16 tests)
- [X] T-R03G0506-004 (agent A) `CarryGesture.swift` per contract and research D1 (the arbiter over
  `GestureDeclaration.sceneDefaults`, `BoundedOrbit` with `CameraGestureMap.standard`, as `TwistControlGesture`).
  Expected: T-003 passes (`--name host-carry`); `check_documented_api.py --sources Packages/VisualCore/Sources` passes;
  the lead updates the API baseline. — Verified 2026-12-05: run-check host-carry exit 0; documented API passes; baseline
  updated
- [X] T-R03G0506-005 [P] (agent B) `SelectionHighlightTests.swift` and `SceneInputRangesTests.swift`, written first:
  `strength` 0 for NaN, ±∞, −0.1 and 0; 0.5 for 0.5; 1 for 3; `cap` 0.40; `set(key, gain:)` then `strength(for:)` gives
  the strength for the key and 0 for others; `set(nil, …)` and gain 0 clear both; ranges stepTravel 8 … 64, touchRadius
  22 … 44, highlightGain 0 … 1; `check` false for NaN and outside, true at both ends. — Verified 2026-12-05: run-check
  host-select-ranges exit 0
- [X] T-R03G0506-006 (agent B) `SelectionHighlight.swift` and `SceneInputRanges.swift` per contract and research D8.
  Expected: T-005 passes (`--name host-select-ranges`); documented API passes; baseline updated by the lead. — Verified
  2026-12-05: run-check host-select-ranges exit 0 (SelectionHighlight, SceneInputRanges)
- [X] T-R03G0506-007 [P] (agent C) `SceneInputHostTests.swift` (iOS simulator): pointer ids smallest free ≥ 1 and
  released on end; events in view points with the touch timestamps (synthetic touches through the internal test entry
  `events(locations:phase:timestamps:)`); `refresh` updates elements in place when ids, kinds and actions are unchanged
  (same objects) and rebuilds otherwise; `elementID(for:)` maps an element identity to its id and nil otherwise;
  `start`/`stop` add and remove both observers. — Verified 2026-12-05: run-check ui-host-27 exit 0 (13
  SceneInputHostTests, 12 SceneInputBridgeTests)
- [X] T-R03G0506-008 (agent C) `SceneInputHost.swift` per contract and research D9. Expected: T-007 passes on sim-27.2
  (`--name ui-host-27`) with `SceneInputBridgeTests`; documented API for `VisualCoreRendering/Sources`. — Verified
  2026-12-05: run-check ui-host-27 exit 0; documented API passes; contract updated for the test entry keys, trailing and
  staticTextElements
- [X] T-R03G0506-009 (agent G, after T-006) Adopt B: Prism, Ripple and Archipelago lit drawings keep their public
  `setHighlight`/`setSelection` and store a `SelectionHighlight`; their settings' range constants forward to
  `SceneInputRanges` and checks call `SceneInputRanges.check` in the same order with the same typed errors;
  `ArchipelagoShading.selectionCap` forwards to `SelectionHighlight.cap`; Helix forwards its step travel and touch
  radius ranges. Expected: ci-local-b host filter `HarmonicArchipelago|HarmonicHelix|PrismSymphony|RippleClockwork` exit
  0 with every pinned digest unchanged (`--name host-adopt-b`); the four games' `*LookParityTests` and `*InputTests` on
  sim-27.2 (`--name adopt-b-27`); the lead rewrites the four manifests. — Verified 2026-12-05: run-check host-adopt-b
  exit 0; adopt-bc-27 exit 0 (20 suites, 142 tests: LookParity, Input, Session, Guide, Fault of the four games; every
  PROBE line found in earlier logs); four manifests rewritten
- [X] T-R03G0506-010 (agents H and I, after T-008) Adopt C: the four input views use `SceneInputHost` for touch
  forwarding, observers and the accessibility refresh; dispatch, titles and element models stay in each view. Expected:
  the four `*ExperienceTests/*InputTests` classes on sim-27.2 (`--name adopt-c-27`) with their PROBE lines equal to the
  R03-G05-05-era logs; manifests rewritten. — Verified 2026-12-05: run-check adopt-bc-27 exit 0 (the four InputTests
  with Session, Guide, Fault; PROBE lines equal to earlier logs); manifests rewritten
- [X] T-R03G0506-011 (lead) `Scene/SpireShading.swift`, `Scene/ColorAlchemySpiresLook.swift`: `highlight:` (default 0,
  bit-equal output) adding strength · role to stone, glass, tip and rock and raising their caps to
  `SelectionHighlight.cap`; beams add strength · hue colour (held uncapped; unheld dim cap raised to 0.40) (research
  D5). `SceneTests/ColorAlchemySpiresLookTests.swift`: the look digest `6bb8f349…` unchanged; a new test asserts each
  class at highlight 0.5 is brighter, hue within 15° of its role, caps ≤ 0.40 (`--name host-look`). — Verified
  2026-12-05: run-check host-look exit 0 (digest 6bb8f349 unchanged; highlight 0 bit-equal; 0.5 brighter, hue within 15
  degrees, cap 0.40; ColorAlchemySpiresLook.swift needed no change)
- [X] T-R03G0506-012 [P] (agent D) `Scene/ColorAlchemySpiresPicking.swift` per research D2: pickables `.mesh(part.mesh)`
  with ids cell c → c, beam b → 100 + b, tray → 200; `pick(at:…)` through `ScenePicker` and the shared
  `nearestProjectedMesh` fallback over plinths, beams and the tray within `touchRadius` (≥ 22); `slot(atWorldX:kinds:)`
  argmin of |x − (k − (K − 1) ÷ 2) · 0.90|, ties to the lower k; `source(_:level:state:)` and `drop(_:from:)` exactly as
  research D2. — Verified 2026-12-05: run-check host-interaction exit 0 (ColorAlchemySpires host: 208 tests; PROBE
  picking 64/64 on cas-021, 041, 081; parity keyboard 16/16 accessibility 16/16)

## Phase 3: US1 — Carry a disc from the tray to a plinth (P1)

**Independent test:** host touch transcripts give the expected action lists and fingerprints.

- [X] T-R03G0506-013 [P] [US1] (agent E) `SceneTests/ColorAlchemySpiresInteractionTests.swift` and the fixtures: for
  cas-001, cas-021, cas-041 and cas-081, tray-to-plinth carry and cancelled carry transcripts (8 of the 16 of SC-001).
  The harness applies each action to `ColorAlchemySpiresPlay` and reports refusals back.
  - Assert: exactly one `.place(cell: c, kind: k)` on release over c; none before release; the final fingerprint and
    moves spent; `previewStacks` equals `ColorAlchemySpiresField.apply(.place(cell: c, kind: k), …)` while over c and
    nil over the tray, a beam or empty space; a carry passing over A and released over B places on B (counterexample
    2); release over empty space sends nothing.
  - Edge cases: a second finger cancels and pinches; a system cancel ends the preview with no action; a viewport change
    mid-carry loses or doubles nothing; a snapshot of another level clears selection, armed kind and carry; a hover
    over a full plinth, a rock or a fixed spire shows no preview and its release is refused by the rules with its cue.
  - Print `PROBE interaction-transcript <name> <fingerprint>`. — Verified 2026-12-05: run-check host-interaction exit 0
    (ColorAlchemySpires host: 208 tests; PROBE picking 64/64 on cas-021, 041, 081; parity keyboard 16/16 accessibility
    16/16)
- [X] T-R03G0506-014 [US1] (agent D) `Scene/ColorAlchemySpiresInteraction.swift` per contract and data-model.md over
  `CarryGesture<SpireSource, SpireDrop>`: one pick per touch-down and per carrying move; drop mapping (plan
  §Architecture); `SpireInputSettings` touchRadius 22 … 44 and highlightGain 0 … 1 through `SceneInputRanges`, else
  `.setting(name:value:)` with "r3-g05.input"; `previewStacks(_:)`. Expected: T-013 passes (`--name host-interaction`).
  — Verified 2026-12-05: run-check host-interaction exit 0 (ColorAlchemySpires host: 208 tests; PROBE picking 64/64 on
  cas-021, 041, 081; parity keyboard 16/16 accessibility 16/16)

## Phase 4: US2 — Lift a disc back into the tray (P1)

- [X] T-R03G0506-015 [P] [US2] (agent E) Lift transcripts (4 of SC-001): a carry from a plinth with discs released over
  the tray gives one `.lift(cell: c)`; released over its own plinth or anywhere else sends nothing (counterexample 3);
  the preview over the tray equals the lift's stacks; a drag from an empty plinth or a rock orbits; from a fixed spire
  gives `lockSpire` and its text once and orbits. — Verified 2026-12-05: run-check host-interaction exit 0
  (ColorAlchemySpires host: 208 tests; PROBE picking 64/64 on cas-021, 041, 081; parity keyboard 16/16 accessibility
  16/16)
- [X] T-R03G0506-016 [US2] (agent D) Plinth sources, the tray drop and the blocked paths. Expected: T-015 passes. —
  Verified 2026-12-05: run-check host-interaction exit 0 (ColorAlchemySpires host: 208 tests; PROBE picking 64/64 on
  cas-021, 041, 081; parity keyboard 16/16 accessibility 16/16)

## Phase 5: US3 — Tap to place, read a beam, pick in depth and look around (P1)

- [X] T-R03G0506-017 [P] [US3] (agent E) Tap transcripts (the remaining 4 of SC-001: tap-arm then tap-place on each
  level) and: the armed kind stays armed until its count reaches 0, a second tap on its slot disarms, Escape and empty
  space disarm; with plinth c selected, a tap on the slot of its top kind lifts, another slot arms. — Verified
  2026-12-05: run-check host-interaction exit 0 (ColorAlchemySpires host: 208 tests; PROBE picking 64/64 on cas-021,
  041, 081; parity keyboard 16/16 accessibility 16/16)
- [X] T-R03G0506-018 [P] [US3] (agent E) Picking tests for cas-021, cas-041 and cas-081 at the authored camera: 64
  screen points each on a fixed 8 × 8 lattice over the projected bounds; expected pick (part and tray slot) from an
  independent brute force (ray against every part's triangles, nearest in depth, slot by world x); assert 100 %
  agreement; a touch on a rock, a beam or empty space never gives an action; counterexample 1: a beam in front of a
  plinth picks the beam; the 22-pt fallback picks a plinth from 15 pt off its silhouette. Print `PROBE picking <level>
  <agree>/64`. — Verified 2026-12-05: run-check host-interaction exit 0 (ColorAlchemySpires host: 208 tests; PROBE
  picking 64/64 on cas-021, 041, 081; parity keyboard 16/16 accessibility 16/16)
- [X] T-R03G0506-019 [P] [US3] (agent E) Reading and camera tests: a tap on each beam of cas-021 and cas-081 selects it
  and announces "Beam b, … level h: arrives hue a, needs hue t, holds|differs" with the word equal to
  `ColorAlchemySpiresField.beamHolds` and to `judgement.matches[b]`; a tap on a plinth with nothing armed reads its
  stack, free slots and conflicts; no action; fingerprint unchanged; ±2,000-pt drags and pinches of 0.2 and 5.0 stay
  within the orbit limits at every event; a double tap on empty space resets exactly to
  `SphereFraming.authoredCamera(centre:radius:aspect:)` of the snapshot bounds at the viewport's aspect (analysis A1);
  the fingerprint is unchanged. — Verified 2026-12-05: run-check host-interaction exit 0 (ColorAlchemySpires host: 208
  tests; PROBE picking 64/64 on cas-021, 041, 081; parity keyboard 16/16 accessibility 16/16)
- [X] T-R03G0506-020 [US3] (agent D) Taps, arming, readings (`ColorAlchemySpiresInputMap.beamState`, `cellValue`),
  picking edge cases and camera paths; a throwing pick gives `.empty` and no action. Expected: T-017 … T-019 pass. —
  Verified 2026-12-05: run-check host-interaction exit 0 (ColorAlchemySpires host: 208 tests; PROBE picking 64/64 on
  cas-021, 041, 081; parity keyboard 16/16 accessibility 16/16)

## Phase 6: US4 — Play without touch (P1)

- [X] T-R03G0506-021 [P] [US4] (agent E) Parity tests: for the 16 touch intents of T-013, T-015 and T-017, keyboard
  transcripts (arrows or Tab to the cell, digit d and Return; Delete for a lift) and accessibility transcripts (element,
  increment or decrement to the kind, activate; "Lift top disc") give identical action lists and move counts (16 of 16
  each); B/⇧B cycle the beams; ⌘Z, ⇧⌘Z, ⌘R, Space and 0 send undo, redo, restart, commit and reset view; a digit above K
  does nothing; `controls(…)` gives one element per cell, tray kind and beam with the labels and values of research D11.
  — Verified 2026-12-05: run-check host-interaction exit 0 (ColorAlchemySpires host: 208 tests; PROBE picking 64/64 on
  cas-021, 041, 081; parity keyboard 16/16 accessibility 16/16)
- [X] T-R03G0506-022 [US4] (agent D) `Scene/ColorAlchemySpiresInputMap.swift`: `SpireKeyCommand` (14 kinds, 22 bindings)
  with its `SceneKeyBinding` table, `controls(level:state:armed:)`, texts, command and accessibility handling in the
  controller. Expected: T-021 passes. — Verified 2026-12-05: run-check host-interaction exit 0 (ColorAlchemySpires host:
  208 tests; PROBE picking 64/64 on cas-021, 041, 081; parity keyboard 16/16 accessibility 16/16)

## Phase 7: US5 — Clear answers to impossible moves (P2)

- [X] T-R03G0506-023 [P] [US5] (agent E) Refusal tests, one per `SpireRejectReason` (12): `unknownControl` and
  `unknownKind` from forged actions; `rock`, `fixedSpire` and `stackFull` from drops; `trayEmpty` from a keyboard place
  of an empty kind and the empty-slot drag (`flashTray`, "Kind k: none left", no carry); `stackEmpty` from a forged
  lift; `budgetExhausted` (`flashBudget`); `levelEnded` (a carry explains once, solved or failed text); `staleTick` (cue
  `none`, no text); `nothingToUndo`; `nothingToRedo`; each with its cue, its text from research D11, unchanged
  fingerprint and no retry. — Verified 2026-12-05: run-check host-interaction exit 0 (ColorAlchemySpires host: 208
  tests; PROBE picking 64/64 on cas-021, 041, 081; parity keyboard 16/16 accessibility 16/16)
- [X] T-R03G0506-024 [US5] (agent D) `rejected(_:action:state:)` and `refusalText`. Expected: T-023 passes. — Verified
  2026-12-05: run-check host-interaction exit 0 (ColorAlchemySpires host: 208 tests; PROBE picking 64/64 on cas-021,
  041, 081; parity keyboard 16/16 accessibility 16/16)

## Phase 8: Replay, iOS view, highlight

- [X] T-R03G0506-025 [US1] (agent E, lead pins) Replay test: every transcript replayed twice gives equal outputs; the
  applied action lists feed the R03-G05-02 replay digest (`ColorAlchemySpiresReplay.digest(_:actions:)`); the SHA-256 of
  all results (lines "<name> <fingerprint> <replay digest>") is pinned as `pinnedInteractionDigest` and printed `PROBE
  interaction-digest <hex>`; "RECORD" fails until the lead pins it after two agreeing host runs (`--name
  host-interaction-pin`). — Verified 2026-12-05: two agreeing host runs gave interaction digest 3fdf6019…ffc, pinned;
  run-check host-interaction exit 0
- [X] T-R03G0506-026 [P] [US4] (agent F) `Experience/ColorAlchemySpiresInputView.swift` over `SceneInputHost` and the
  shared bridge: `SceneKeyCommands` from the `SpireKeyCommand` table, accessibility elements grown to 44 points, reset
  view while the orbit has moved; internal test entry points `send(_:)`, `perform(_:)`,
  `performAccessibility(id:action:)`. — Verified 2026-12-05: run-checks interaction-27 and interaction-26 exit 0
  (ColorAlchemySpiresInputTests: 22 keys, elements, pointer and accessibility parity)
- [X] T-R03G0506-027 [P] [US3] (agent F) Highlight: `u_highlight` and `u_highlightCode` in `ColorAlchemySpiresShaders`
  (research D5; default 0 and −1) and `ColorAlchemySpiresLitDrawing.setHighlight(_:armed:gain:)` through
  `SelectionHighlight`, uniforms only, no rebuild; skipped in the unlit fallback; the five R03-G05-05 lit stills stay
  byte-identical with nothing highlighted (SC-007). — Verified 2026-12-05: interaction-27/26 exit 0: highlight parity
  worst 1/255 on 7 grids; the five R03-G05-05 lit stills byte-identical unhighlighted (CAS_HIGHLIGHT variant programs)
- [X] T-R03G0506-028 [US4] (agent K) `ExperienceTests/ColorAlchemySpiresInputTests.swift` and the parity cases:
  - input view: the key commands with the table's inputs and modifiers; one element per cell, tray kind and beam plus
    reset view after a camera drag; synthetic pointer events and element activation give the pure controller's
    outputs; print `PROBE input-view`;
  - highlight parity (in `ColorAlchemySpiresLookParityTests.swift`): highlighted stone, glass, tip, rock, held and
    unheld beam grids and a tray grid with code k + 1 (gain 0.5) within 2/255 of `SpireShading` with `highlight:`;
    the existing cases unchanged;
  - stills (SC-007, SC-008) for cas-001, cas-041 and cas-081: a cell selection still (mean encoded luminance over the
    cell ≥ 0.05 above the unselected still, hue within 15°), a beam selection still, an armed-slot still and a
    carry-preview still (the first plinth that takes kind 0), each printed `PROBE input-still <id>-<kind> sha256=<hex>`,
    written under `VC_WRITE_STILLS`.

  Expected: `--name interaction-27` and `--name interaction-26` exit 0. — Verified 2026-12-05: interaction-27 and
  interaction-26 exit 0 (InputTests, LookParityTests, LitStillTests: 23 tests; PROBE input-view, input-still,
  input-unhighlighted equal=true x5)

## Phase 9: Polish and evidence

- [X] T-R03G0506-029 (lead) Stills: rerun T-028's still test on both runtimes with `TEST_RUNNER_VC_WRITE_STILLS`
  exported to `docs/apps/color-alchemy-spires/stills-input/<runtime>` (outside run-check), with `SHA256SUMS` beside each
  set; compare with `scripts/compare_stills.py` (2/255). — Verified 2026-12-05: stills-input/ios27 and ios26 written (12
  each, SHA256SUMS ok); run-check stills-compare exit 0, worst 0/255
- [X] T-R03G0506-030 (lead) Docs: README (R03-G05 row, date), `Packages/VisualCore/README.md` sections for
  `CarryGesture`, `SelectionHighlight` and `SceneInputRanges`, `Packages/VisualCoreRendering/README.md` for
  `SceneInputHost`, `docs/automatedtesting.md` entry and date. — Verified 2026-12-05: README R03-G05 row and date;
  VisualCore and VisualCoreRendering README sections; docs/automatedtesting.md entry and date
- [X] T-R03G0506-031 (lead) Closing checks: VisualCore tests (host), ci-local-a (`ColorAlchemySpires`) and ci-local-b
  (the four adopters); `check_public_api.py`, `check_documented_api.py`; the five package manifests; the reference
  regression in two chunks; `validate_docs.py`; script tests (alone); `build_catalog.py --check` last before record. —
  Verified 2026-12-05: visualcore-tests, ci-local-a, ci-local-b, api, documented-api, docs and catalog run-checks exit
  0; converge round 2 appended nothing
- [ ] T-R03G0506-032 [device] Touch latency, carry feel, VoiceOver and hardware keyboard on D1–D3 after
  ImplementationLock-100 (evidence ids D1-R03G0506-01 … D3-R03G0506-01). Not before the lock.

## Dependencies

- Phase 1 → Phase 2. T-003/T-004 block T-014 and every carry path; T-005/T-006 block T-009, T-011, T-014 and T-027;
  T-007/T-008 block T-010 and T-026; T-011 blocks T-027/T-028's parity.
- T-012 and US1 (T-013/T-014) → US2, US3, US4, US5.
- T-026/T-027 → T-028 → T-029.
- Everything → T-030, T-031; T-032 only after ImplementationLock-100.

## Parallel example

Agents A, B and C draft the three shared pieces while agent D drafts the picking file and agent E the host tests
against the contract; once B and C are installed, agents G, H, I, F and K work in parallel on disjoint files.

## Implementation strategy

MVP: the shared carry flow plus US1 (carry to a plinth). Then US2 (lift), US3 (taps, readings, picking and camera),
US4 (keyboard and VoiceOver), US5 (refusals), the iOS view and highlight, and the four adoptions, each proven by its
own run-check.

## Phase 10: Convergence

Converge round 1 (2026-12-05): spec, plan, research, data model, contract and tasks against the source and the
run-check evidence.

- [X] T-R03G0506-033 Count picks: an internal pick counter in `ColorAlchemySpiresInteraction` and a host test that a
  touch-down picks once and every carrying move at most once (none while not carrying, none on a tap's end) over the
  cas-001 and cas-081 carry transcripts (`--name host-pick-cap`) per spec §Non-functional guardrails (Performance),
  clarification 5 (picking cap) (partial) — Verified 2026-12-05: run-check host-pick-cap exit 0 (PROBE pick-cap downs=36
  carrying-moves=142 carry-starts=21 picks=199 over 40 transcripts; digest unchanged)
- [X] T-R03G0506-034 Record the highlight implementation as plan amendment A6 (variant program classes 4 … 6 with
  `CAS_HIGHLIGHT`; a highlight change rebuilds only the highlighted parts' renderers, no mesh is recoded) and prove it:
  an iOS test that `setHighlight` changes leave the lit drawing's `codings` count unchanged and build at most the three
  variant programs (`--name highlight-rebuild-27`) per T-R03G0506-027 "uniforms only, no rebuild", FR-006 (contradicts)
  — Verified 2026-12-05: plan amendment A6; run-check highlight-rebuild-27 exit 0 (codings=0, 2 variant programs per
  level)
- [X] T-R03G0506-035 Align `data-model.md` with the source: `SpireCarry` instead of the tuple, the interaction's
  `aspect`, `SpireInteractionOutput.feedback` (`SpireFeedback`), `SpireKeyCommand.arm` taking the digit 1 … 6, and the
  armed-kind rule (a kind armed with none left stays armed) per plan: data model, contracts/interaction.md (partial) —
  Verified 2026-12-05: data-model.md: SpireCarry, framing aspect, arm digit and the armed-kind rule
- [X] T-R03G0506-036 Document the plinth value's "; to place: kind k" suffix (shown while a kind is armed, so
  VoiceOver hears the adjusted kind) in research D11 and the contract, or remove it; it is not in D11 per
  FR-R03G0506-008, research D11 (unrequested) — Verified 2026-12-05: documented in research D11 and the contract
