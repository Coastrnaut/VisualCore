# Tasks: R03-G04-06 — Harmonic Archipelago: Touch and spatial interaction

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/interaction.md](contracts/interaction.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G04-06 --name <check> -- <command>`
  (relative paths only; every check name new).
- **Commits:** commit after each task, with no trailers; `prepush_scan.py` passes before each push to `origin main`.
- **Order:** write the tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `HarmonicArchipelago/Scene/ArchipelagoShading.swift`,
    `HarmonicArchipelago/Scene/HarmonicArchipelagoLook.swift`, `HarmonicArchipelago/SceneTests/
    HarmonicArchipelagoLookTests.swift`, `docs/api/visualcore-public-api.txt`, Prism Symphony's package manifest,
    the stills under `docs/apps/harmonic-archipelago/stills-input/`, the pinned interaction digest (set after two
    agreeing host runs), the documents, every run and every commit.
  - Agent A drafts `Packages/VisualCore/Sources/VisualCoreScenes/SteppedCommit.swift` and
    `Packages/VisualCore/Tests/VisualCoreScenesTests/SteppedCommitTests.swift`.
  - Agent B (after A is installed) drafts the adoption in
    `Packages/ExperiencesRound03/PrismSymphony/Scene/PrismSymphonyInteraction.swift`.
  - Agent C drafts `Scene/HarmonicArchipelagoPicking.swift`, `Scene/HarmonicArchipelagoInteraction.swift` and
    `Scene/HarmonicArchipelagoInputMap.swift`.
  - Agent D drafts `SceneTests/HarmonicArchipelagoInteractionTests.swift` and
    `SceneTests/Fixtures/interaction-transcripts.json`.
  - Agent E drafts `Experience/HarmonicArchipelagoInputView.swift` and the selection edits in
    `Experience/HarmonicArchipelagoLitDrawing.swift` and `Experience/HarmonicArchipelagoShaders.swift`.
  - Agent F drafts `ExperienceTests/HarmonicArchipelagoInputTests.swift` and the selected cases in
    `ExperienceTests/HarmonicArchipelagoLookParityTests.swift`.
- **Fixtures:** the R03-G04-03 curriculum levels ha-001, ha-021, ha-041 and ha-081 at their start settings (ha-041
  and ha-081 hold stones in front of crowns and crossing membranes). Transcripts are fixed JSON with synthetic
  timestamps. Pointer locations come from projected crown centres, rock centres and membrane midpoints plus fixed
  offsets, and the picking points lie on a fixed 8 × 8 lattice, so nothing is random and no seed is needed.
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks. No placeholder levels and no
  open-ended generation runs.
- **Paths:** `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/HarmonicArchipelago/` unless a full path is given.

## Phase 1: Setup

- [X] T-R03G0406-001 Baseline: VisualCore, VisualCoreRendering and ExperiencesRound03 must be unchanged since the
  R03-G04-05 record (1a3ec6201; `git diff --stat 1a3ec6201 -- Packages` empty). Do not rerun tests on an unchanged
  commit. — Verified 2026-12-04: Packages diff against 1a3ec6201 empty before the first edit
- [X] T-R03G0406-002 (lead) `Packages/ExperiencesRound03/Package.swift`:
  - add `resources: [.copy("Fixtures")]` to `HarmonicArchipelagoSceneTests`;
  - add `VisualCoreUI` (`condition: .when(platforms: [.iOS])`) to `HarmonicArchipelagoExperience` and its tests.

  Expected: `swift build --build-tests --package-path Packages/ExperiencesRound03` succeeds (`--name host-build`). — Verified 2026-12-04: Package.swift: VisualCoreUI links and Fixtures resource; host and iOS builds clean; run-check host-interaction-pin-b exit 0 (17 host tests, 40 transcripts, digest 6c8c95e1… equal in pin-a and pin-b)

## Phase 2: Foundational (shared mapping and selection terms, blocks every story)

- [X] T-R03G0406-003 [P] (agent A) `SteppedCommitTests.swift`, written first:
  - `resolve(current: 2, count: 1, places: 5)` = `.step(1)`; count −1 = `.step(-1)`;
  - count 2 from 4 of 5 = `.set(index: 1)`; count −3 from 1 of 5 = `.set(index: 3)`; count 9 of 5 clamps to 4 →
    `.set(index: (current + 4) mod 5)`; count −9 clamps to −4;
  - nil for count 0, places 1 or 0, current −1 or current = places;
  - places 2: count ±1 = `.step(±1)`, ±5 clamps to ±1;
  - every `.set` index lies in 0 ..< places over current 0 … 15, count −20 … 20, places 2 … 16. — Verified 2026-12-04: host-commit exit 0 (SteppedCommitTests 5 tests)
- [X] T-R03G0406-004 (agent A) `SteppedCommit.swift` per contract and research D1. Expected: T-003 passes
  (`--name host-commit`); `check_documented_api.py --sources Packages/VisualCore/Sources` passes; the lead updates the
  API baseline (`check_public_api.py --update`, then a clean check). — Verified 2026-12-04: host-commit exit 0; check_documented_api PASS; check_public_api PASS after --update (5,140 declarations); written by the lead (small, single file)
- [X] T-R03G0406-005 (agent B, after T-004) `PrismSymphonyInteraction.swift`: `commitAction` calls
  `SteppedCommit.resolve(current:count:places:)` and maps `.step(k)` to `.turn(prism:by: k, tick:)`, `.set(index: j)`
  to `.set(prism:index: j, tick:)`; `shifted` is removed if unused; the public API is unchanged. Expected:
  `PrismSymphonyInteractionTests` with `pinnedInteractionDigest` `7c525741…1344d` unchanged (`--name host-prism`);
  `PrismSymphonySceneTests/PrismSymphonyInteractionTests` and `PrismSymphonyExperienceTests/PrismSymphonyInputTests`
  on sim-27.2 (`--name prism-27`); the lead rewrites Prism's manifest (`check_package_manifest.py --experience
  r03-g03.prism-symphony --write`). — Verified 2026-12-04: host-look-prism exit 0 (PrismSymphonyInteractionTests 15 tests, PROBE interaction-digest 7c525741… unchanged); prism-27 exit 0 (15 + 3 tests, same digest); Prism manifest rewritten; done by the lead (one function)
- [X] T-R03G0406-006 (lead) `Scene/ArchipelagoShading.swift`, `Scene/HarmonicArchipelagoLook.swift`: `select:`
  (default 0, bit-equal output) adding select · role to the island, membrane (held and ghost) and stone classes and
  raising their caps to `ArchipelagoShading.selectionCap` = 0.40 (research D5); storms unchanged.
  `SceneTests/HarmonicArchipelagoLookTests.swift`: the look digest unchanged; a new test asserts the island, held
  membrane, ghost membrane and stone at select 0.5 are brighter, hue within 15° of the role, capped classes ≤ 0.40
  (`--name host-look`). — Verified 2026-12-04: host-look-prism exit 0 (HarmonicArchipelagoLookTests 25 tests; PROBE look-digest 59fa8eed… unchanged; selection rise 0.09-0.38, lift hue <= 2.7 deg, caps 0.40; storms untouched; HarmonicArchipelagoLook.swift needed no change)
- [X] T-R03G0406-007 [P] (agent C) `Scene/HarmonicArchipelagoPicking.swift` per research D2 and D3: pickables
  `.mesh(part.mesh)` with ids island i → i, membrane b → 100 + b, stone part b → 200 + b, storm → 300; `target(at:…)`
  through `ScenePicker` with the crown split at world(anchor).y + `crownSplit` (0.04) on the hit point, and the
  shared `nearestProjectedMesh` fallback over island and membrane ids with `touchRadius` ≥ 22; `twist(island:…)`
  builds `RingTwist(centre: world(anchor) + (0, 0.08, 0), axis: (0, 1, 0), radius: 0.42, …, minimumExtent:
  touchRadius)`. — Verified 2026-12-04: run-check host-interaction-pin-b exit 0 (17 host tests, 40 transcripts, digest 6c8c95e1… equal in pin-a and pin-b)

## Phase 3: US1 — Twist a crown to change an island's phase (P1)

**Independent test:** host touch transcripts give the expected action lists and fingerprints.

- [X] T-R03G0406-008 [P] [US1] (agent D) `SceneTests/HarmonicArchipelagoInteractionTests.swift` and the fixtures: for
  ha-001, ha-021, ha-041 and ha-081, crown twist one place, crown twist two or more places and cancelled-gesture
  transcripts (12 of the 16 of SC-001). The harness applies each action to `HarmonicArchipelagoPlay` and reports
  refusals back.
  - Assert: `.tunePhase(island:by: ±1)` for one place, `.setPhase(island:step: (s + k) mod S)` for more, one per
    gesture; no action before release; the final fingerprint and moves spent; a 0-place twist sends nothing.
  - Edge cases: a second finger discards and pinches; a system cancel ends the preview with no action; a 5,000-pt
    twist clamps to ±(S − 1); a crown seen edge-on uses screen +x; from below (pitch < 0) the crown still turns with
    the finger (counter-clockwise screen twist from above gives k > 0); a viewport change mid-twist loses or doubles
    nothing; a snapshot of another level clears selection and pending; `previewSettings` changes only the touched
    island's step.
  - Print `PROBE interaction-transcript <name> <fingerprint>`. — Verified 2026-12-04: run-check host-interaction-pin-b exit 0 (17 host tests, 40 transcripts, digest 6c8c95e1… equal in pin-a and pin-b)
- [X] T-R03G0406-009 [US1] (agent C) `Scene/HarmonicArchipelagoInteraction.swift` per contract and data-model.md over
  `TwistControlGesture<ArchipelagoControl>`: one pick on the first `began`; commit through `SteppedCommit` (research
  D4); `ArchipelagoInputSettings` ranges stepTravel 8 … 64, touchRadius 22 … 44, highlightGain 0.0 … 1.0, else
  `.setting(name:value:)` with `r3-g04.input`; `previewSettings(_:)`. Expected: T-008 passes
  (`--name host-interaction`). — Verified 2026-12-04: run-check host-interaction-pin-b exit 0 (17 host tests, 40 transcripts, digest 6c8c95e1… equal in pin-a and pin-b)

## Phase 4: US2 — Drag a rock to change an island's mode (P1)

**Independent test:** rock drags give one mode action per gesture.

- [X] T-R03G0406-010 [P] [US2] (agent D) Mode transcripts (the remaining 4 of SC-001): a rock drag of +24 pt gives
  `.tuneMode(island:by: 1)`, of −48 pt `.setMode(island:index: (a − 2) mod n)`; a level without a multi-mode island
  uses a second phase twist; a hit on the rock of an island whose mode is fixed gives `.blocked` (cue `lockIsland`)
  and no pending count; an island with one adjustable control takes it from crown or rock; a mode count pending and
  a phase input discards the mode count without a move; counterexample 3: with the camera at pitch 1.2 a touch on
  the rock's upper half below anchor.y + 0.04 picks the rock. — Verified 2026-12-04: run-check host-interaction-pin-b exit 0 (17 host tests, 40 transcripts, digest 6c8c95e1… equal in pin-a and pin-b)
- [X] T-R03G0406-011 [US2] (agent C) Rock targets (`twist: nil`), the fixed-control path and the other-control
  discard. Expected: T-010 passes. — Verified 2026-12-04: run-check host-interaction-pin-b exit 0 (17 host tests, 40 transcripts, digest 6c8c95e1… equal in pin-a and pin-b)

## Phase 5: US3 — Read a bridge, pick in depth and look around (P1)

**Independent test:** picking fixtures name the part the CPU ray test names; bridge taps read; camera stays in limits.

- [X] T-R03G0406-012 [P] [US3] (agent D) Picking tests for ha-021, ha-041 and ha-081 at the authored camera: 64
  screen points each on a fixed 8 × 8 lattice over the projected bounds; expected target (part, and crown or rock)
  from an independent brute force (ray against every part's triangles, nearest in depth, world-height split); assert
  100 % agreement; a touch on a stone, the storm or empty space never gives an action; counterexample 1: a membrane
  in front of a crown picks the membrane; the 22-pt fallback selects an island from 15 pt off its silhouette. Print
  `PROBE picking <level> <agree>/64`. — Verified 2026-12-04: run-check host-interaction-pin-b exit 0 (17 host tests, 40 transcripts, digest 6c8c95e1… equal in pin-a and pin-b); PROBE picking ha-021/ha-041/ha-081 64/64 at 844 × 390
- [X] T-R03G0406-013 [P] [US3] (agent D) Bridge and camera tests: a tap on each membrane of ha-021 and ha-081
  selects the bridge and announces "Bridge b, island x to island y: holds|unsafe[, misses stone s|touches storm
  v|crosses bridge c]" with the state word equal to `ArchipelagoMembraneStates.held[b]` and the detail equal to the
  judgement's reason when it names b; no action; fingerprint unchanged; a bridge tap discards a pending count;
  ±2,000-pt drags and pinches of 0.2 and 5.0 stay within the orbit limits at every event; a double tap on empty space
  resets exactly to `HarmonicArchipelagoSceneCompiler.camera(_:)`; the fingerprint is unchanged. — Verified 2026-12-04: run-check host-interaction-pin-b exit 0 (17 host tests, 40 transcripts, digest 6c8c95e1… equal in pin-a and pin-b)
- [X] T-R03G0406-014 [US3] (agent C) `HarmonicArchipelagoInputMap.bridgeReading`, bridge selection, picking edge
  cases and camera paths; a throwing pick gives `.empty` and no action. Expected: T-012 and T-013 pass. — Verified 2026-12-04: run-check host-interaction-pin-b exit 0 (17 host tests, 40 transcripts, digest 6c8c95e1… equal in pin-a and pin-b)

## Phase 6: US4 — Play without touch (P1)

**Independent test:** keyboard and accessibility transcripts equal the touch transcripts in actions and moves.

- [X] T-R03G0406-015 [P] [US4] (agent D) Parity tests: for the 16 touch intents of T-008 and T-010, keyboard
  transcripts (Tab to the island, →/← or ↑/↓ k times or digit d, Return) and accessibility transcripts (element,
  increment or decrement, activate) give identical action lists and move counts (16 of 16 each); B/⇧B cycle the
  bridges; ⌘Z, ⇧⌘Z, ⌘R, Space and 0 send undo, redo, restart, commit and reset view; a digit d > n does nothing;
  `controls(…)` gives one adjustable element per adjustable mode and phase ("Island i mode", "mode m, place a + 1 of
  n" plus ", pending ±k, mode m′"; "Island i phase", "step s + 1 of S" plus ", pending ±k, step s′ + 1"), one static
  element per island fixed in both ("Island i, fixed") and per bridge, and the actions Undo, Redo, Restart, Check. — Verified 2026-12-04: run-check host-interaction-pin-b exit 0 (17 host tests, 40 transcripts, digest 6c8c95e1… equal in pin-a and pin-b)
- [X] T-R03G0406-016 [US4] (agent C) `Scene/HarmonicArchipelagoInputMap.swift`: `ArchipelagoKeyCommand` (16 kinds,
  23 bindings) with its `SceneKeyBinding` table, `controls(level:state:pending:)` with `ControlKind.staticElement`
  for fixed islands and bridges, command handling in the controller. Expected: T-015 passes. — Verified 2026-12-04: run-check host-interaction-pin-b exit 0 (17 host tests, 40 transcripts, digest 6c8c95e1… equal in pin-a and pin-b)

## Phase 7: US5 — Clear answers to impossible moves (P2)

**Independent test:** each refusal yields its cue and announcement and keeps the fingerprint.

- [X] T-R03G0406-017 [P] [US5] (agent D) Refusal tests, one per `ArchipelagoRejection` (10): `unknownControl`,
  `amount`, `indexOutOfRange` and `stepOutOfRange` from forged actions; `fixedIsland` (keyboard on a fixed control,
  cue `lockIsland`, "Island i is fixed: mode m, step s + 1"); `budgetExhausted` (`flashBudget`); `levelEnded` (a
  twist explains once, solved or failed text); `staleTick` (cue `none`, no text); `nothingToUndo`; `nothingToRedo`;
  each with its cue, its text from research D7, unchanged fingerprint and no retry. — Verified 2026-12-04: run-check host-interaction-pin-b exit 0 (17 host tests, 40 transcripts, digest 6c8c95e1… equal in pin-a and pin-b)
- [X] T-R03G0406-018 [US5] (agent C) `rejected(_:action:state:)` and `refusalText`. Expected: T-017 passes. — Verified 2026-12-04: run-check host-interaction-pin-b exit 0 (17 host tests, 40 transcripts, digest 6c8c95e1… equal in pin-a and pin-b)

## Phase 8: Replay, iOS view, selection

- [X] T-R03G0406-019 [US1] (agent D, lead pins) Replay test: every transcript replayed twice gives equal outputs; the
  applied action lists feed the R03-G04-02 replay digest; the SHA-256 of all results (lines "<name> <fingerprint>
  <replay digest>") is pinned as `pinnedInteractionDigest` and printed `PROBE interaction-digest <hex>`; "RECORD"
  fails until the lead pins it after two agreeing host runs (`--name host-interaction-pin`). — Verified 2026-12-04: transcripts replayed twice equal; PROBE interaction-digest 6c8c95e145d77199… pinned after agreeing runs pin-a (RECORD) and pin-b (exit 0)
- [X] T-R03G0406-020 [P] [US4] (agent E) `Experience/HarmonicArchipelagoInputView.swift` over the shared bridge:
  `ScenePointerIDs`, `SceneKeyCommands` from the `ArchipelagoKeyCommand` table, accessibility elements with
  `SceneElement.grown(minimum: 44, …)`, reset view while the orbit has moved; internal test entry points `send(_:)`,
  `perform(_:)`, `performAccessibility(id:action:)`. — Verified 2026-12-04: run-checks input-27b and input-26 exit 0 (sim-27.2, sim-26.5): view vs pure controller parity for keys, pointer taps, twist and rock drags, elements; PROBE input-view ha-001 keys=23 elements=4, ha-041 elements=9
- [X] T-R03G0406-021 [P] [US1] (agent E) Selection: `uniform float u_select` in `HarmonicArchipelagoShaders` (island,
  membrane and stone classes add `u_select * role`, cap 0.40 when > 0; default 0.0; storm unchanged) and
  `HarmonicArchipelagoLitDrawing.setSelection(_:gain:)`, uniform only, no rebuild; skipped in the unlit fallback; the
  five R03-G04-05 lit stills (`docs/apps/harmonic-archipelago/stills-lit/`) stay byte-identical at select 0 (SC-007). — Verified 2026-12-04: input-27b/input-26: select-0 stills equal the R03-G04-05 lit stills (f42ffef4…, b75dfdd4…, faafb31f…); fallback selection equal=true; lit run of a41cdaf06 byte-identical
- [X] T-R03G0406-022 [US4] (agent F) `ExperienceTests/HarmonicArchipelagoInputTests.swift` and the parity cases:
  - input view: the key commands with the table's inputs and modifiers; one element per adjustable control, fixed
    island and bridge plus reset view after a camera drag; synthetic pointer events and element activation give the
    pure controller's outputs; print `PROBE input-view`;
  - selection parity (in `HarmonicArchipelagoLookParityTests.swift`): selected island, held membrane, ghost membrane
    and stone grids (gain 0.5) within 2/255 of `ArchipelagoShading` with `select:`; the existing cases unchanged;
  - stills (SC-007, SC-008) for ha-001, ha-041 and ha-081: an island selection still (its mean encoded luminance
    exceeds the unselected still by ≥ 0.05, hue within 15°), a bridge selection still and a pending-phase preview
    still (the first island with S > 1 at pending +2), each printed `PROBE input-still <id>-<kind> sha256=<hex>`,
    written under `VC_WRITE_STILLS`.

  Expected: `--name interaction-27` and `--name interaction-26` exit 0. — Verified 2026-12-04: input-27b and input-26 exit 0 (named input-* for interaction-27/-26); 6 selected parity grids 0/255; 12 input stills identical across runtimes; island rise 0.167–0.19, hue ≤ 0.73°

## Phase 9: Polish and evidence

- [X] T-R03G0406-023 (lead) Stills: rerun T-022's still test on both runtimes with `TEST_RUNNER_VC_WRITE_STILLS`
  exported to `docs/apps/harmonic-archipelago/stills-input/<runtime>` (outside run-check), with `SHA256SUMS` beside
  each set; compare with `scripts/compare_stills.py` (2/255). — Verified 2026-12-04: 12 stills per runtime written to docs/apps/harmonic-archipelago/stills-input/ios27 and ios26 with SHA256SUMS, byte-identical; compare_stills.py worst 0/255 over 12
- [X] T-R03G0406-024 (lead) Docs: README (R03-G04 row, date), `Packages/VisualCore/README.md` section for
  `SteppedCommit`, `docs/automatedtesting.md` entry and date. — Verified 2026-12-04: README R03-G04 row (R03-G04-06 entry), Packages/VisualCore/README.md 'Applied count' section, docs/automatedtesting.md entry and date; validate_docs.py pass
- [X] T-R03G0406-025 (lead) Closing checks: ci-local on VisualCore (host) and ExperiencesRound03;
  `check_public_api.py`, `check_documented_api.py`; the Prism, Ripple and Helix package manifests (`--write` if a
  packaged file changed); the reference regression in two chunks; `validate_docs.py`; script tests (alone);
  `build_catalog.py --check` last before record. — Verified 2026-12-04: run-checks visualcore-tests, ci-local-a, ci-local-b, public-api, documented-api, manifest-r03-g01/02/03, reference-1, reference-2, docs, script-tests exit 0; build_catalog.py --check PASS
- [ ] T-R03G0406-026 [device] Touch latency, twist feel, VoiceOver and hardware keyboard on D1–D3 after
  ImplementationLock-100 (evidence ids D1-R03G0406-01 … D3-R03G0406-01). Not before the lock.

## Dependencies

- Phase 1 → Phase 2 (T-003/T-004 block T-005 and every commit path; T-006 blocks the selection shader and parity).
- T-007 and US1 (T-008/T-009) → US2, US3, US4, US5 (the controller).
- T-020/T-021 → T-022 → T-023.
- T-005 after T-004; independent of the Archipelago stories.
- Everything → T-024, T-025; T-026 only after ImplementationLock-100.

## Parallel example

Agent A drafts the shared mapping while agent C drafts the Archipelago picking file and agent D the host tests
against the contract; once the mapping is installed, agents B, E and F work in parallel on disjoint files.

## Implementation strategy

MVP: the shared mapping plus US1 (twist a crown). Then US2 (rock), US3 (bridges, picking and camera), US4 (keyboard
and VoiceOver), US5 (refusals), the iOS view and selection, and Prism's adoption, each proven by its own run-check.

## Phase 10: Convergence

- [X] T-R03G0406-027 Run `HarmonicArchipelagoSceneTests/HarmonicArchipelagoInteractionTests`,
  `PrismSymphonySceneTests/PrismSymphonyInteractionTests` and `PrismSymphonyExperienceTests/PrismSymphonyInputTests`
  on sim-27.2 and sim-26.5 (quickstart step 3); `PROBE interaction-digest` equal to the host's pinned `6c8c95e1…`
  and Prism's `7c525741…` on both runtimes per SC-R03G0406-006 (partial) — Verified 2026-12-04: run-checks interaction-27 and interaction-26 exit 0; PROBE interaction-digest 6c8c95e1… and Prism 7c525741… equal to the host on both runtimes; picking 64/64
