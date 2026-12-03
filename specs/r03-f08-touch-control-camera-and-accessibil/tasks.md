# Tasks: R03-F08 — Touch control, camera and accessibility adapter (Round 3)

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/controls-api.md](contracts/controls-api.md), [quickstart.md](quickstart.md)

Evidence: `python3 scripts/migration_ledger.py run-check --gate R03-F08 --name <check> -- <command>`. Commit after each
task, with no trailers. Push every gate or every 30 minutes. Write the tests before the code they prove.

Ownership: each file has one owner.

| Owner | Files |
|---|---|
| Agent A | `BoundedOrbit.swift`, `SceneControls.swift` and their tests |
| Agent B | `SceneAccessibility.swift` and its tests |
| Agent C | `clue3d.glsl`, `SurfaceClue.swift`, `SurfaceClueTests.swift`, `SurfaceClueParityTests.swift` |
| Agent D | `HUDScale.swift` and its tests |
| Lead | `Package.swift` files, `ShaderBundleTests.swift`, the audit, the documents, every run and every commit |

Fixtures are fixed scenes and gesture sequences written in code. There is no randomness.

## Phase 1: Setup

- [X] T-R03F08-001 Run the baselines: `--name baseline-host -- swift test --package-path Packages/VisualCore` and — Verified 2026-12-02: R03-F08.baseline-host and baseline-rendering-27 exit=0; research §0 re-read
  `--name baseline-rendering-27` (the full VisualCoreRendering package on sim-27.2). Re-verify research.md §0.
- [X] T-R03F08-002 (lead) In `Packages/VisualCoreRendering/Package.swift`, add — Verified 2026-12-02: VisualCoreUI and VisualCoreUITests gain VisualCoreScenes (tests also VisualCoreMath); clue3d.glsl in the includes list; R03-F08.ui-27 and ui-26 exit=0
  `.product(name: "VisualCoreScenes", package: "VisualCore")` to the `VisualCoreUI` and `VisualCoreUITests`
  dependencies. In `ShaderBundleTests.swift`, add `"vc/clue3d.glsl"` to the includes list once agent C's file is
  installed. Proven by `ui-27`.

## Phase 2: User Story 1 — one bounded camera (P1) 🎯

- [X] T-R03F08-003 [P] [US1] Write tests first in — Verified 2026-12-02: BoundedOrbitTests 11 tests (1,000 outcomes inside limits, clamping, reset, Reduce Motion, cumulative drag, pinch, ignored input, rays, refusals; research N1, N2); R03-F08.host-controls-r2 exit=0
  `Packages/VisualCore/Tests/VisualCoreScenesTests/BoundedOrbitTests.swift` (agent A, Swift Testing):
  - **Limits:** 1,000 fixed gesture outcomes, cycling through drag, pinch and double tap with large values, keep yaw,
    pitch and distance inside their limits.
  - **Clamping:** with yaw limits −60°…60°, a long right drag stops at 60°.
  - **Reset:** a double tap restores the authored view exactly. `isMoved` is false after reset and true after a move.
  - **Reduce Motion:** `resetDuration` returns 0 with `reduceMotion: true` and the declared duration otherwise.
  - **Cumulative drag:** two outcomes `[x, y, 10, 0]` then `[x, y, 30, 0]` turn by 30 · k, not 40 · k.
  - **Pinch:** scale 2 halves the distance from the start, clamped.
  - **Ignored input:** non-finite values, a pinch scale of 0 or below, and rotate without opt-in are ignored.
  - **Rays:** `camera` equals the `OrbitCamera` built by hand, including `ray(ndc:aspect:)`.
  - **Refusals:** min > max, a non-finite bound, pitch outside ±89°, an authored view outside its ranges, and a
    sensitivity ≤ 0. Each must throw its `r3-f08.*` code.
- [X] T-R03F08-004 [US1] Write `Packages/VisualCore/Sources/VisualCoreScenes/BoundedOrbit.swift` (agent A) to match — Verified 2026-12-02: BoundedOrbit.swift; R03-F08.host-controls-r2 exit=0 (470 scenes tests)
  the contract and clarification 1. Evidence: `--name host-controls -- swift test --package-path Packages/VisualCore
  --filter "VisualCoreScenesTests|VisualCoreParametersTests|VisualCoreExperienceTests"`.

## Phase 3: User Stories 2, 3 and 4 — object controls, element model and dials (P1, P1, P2)

- [X] T-R03F08-005 [P] [US2] [US3] [US4] Write tests first in — Verified 2026-12-02: SceneControlsTests 10 tests (actions, coverage, 6 elements with frames against an independent projection, hidden objects, 12-step dial with undo and redo, refusals); host-controls exit=1 (mutating calls inside #expect), host-controls-r2 exit=0
  `Packages/VisualCore/Tests/VisualCoreScenesTests/SceneControlsTests.swift` (agent A). Fixture: a scene of 6
  pickables (sphere, box, capsule, polytope, mesh, and an instance list), each with a description.
  - **Actions:** each pick yields its action (`activate` for button and toggle). An empty pick yields `nil`.
  - **Coverage:** a scene with one extra pickable and one orphan description reports `undescribed` and `orphans`.
  - **Elements:**
    - 6 elements come back in declared order, each with its label, value, kind and actions.
    - Each frame matches the screen rectangle of the 8 projected box corners within 0.5 pt, against an independent
      computation in the test.
    - An object moved behind the camera is hidden.
    - An object entirely off screen is hidden.
  - **Dial:**
    - A 12-step dial (`AssistiveStep(name: "phase", start: 0, step: 1, range: 0...11)`) reaches 12 values by
      increments, and `increment()` is false at the end.
    - Every change can be undone and redone.
    - `set(index: 11)` lands exactly. `set(index: 12)` throws `.dial`.
  - **Refusals:** a duplicate id, an empty label, more than 1,024 controls, and a negative id.
- [X] T-R03F08-006 [US2] [US3] [US4] Write `Packages/VisualCore/Sources/VisualCoreScenes/SceneControls.swift` — Verified 2026-12-02: SceneControls.swift (research N3–N5); R03-F08.host-controls-r2 exit=0
  (agent A) to match the contract and clarifications 2 and 5. Evidence: `--name host-controls-r2`.
- [X] T-R03F08-007 [US3] Write `Packages/VisualCoreRendering/Sources/VisualCoreUI/SceneAccessibility.swift` and — Verified 2026-12-02: SceneAccessibility and 7 tests (5 of 6 elements, labels, traits, actions recorded, frames, Reset view); R03-F08.ui-27 and ui-26 exit=0
  `Packages/VisualCoreRendering/Tests/VisualCoreUITests/SceneAccessibilityTests.swift` (agent B, after A's contract
  types).
  - From a fixed model of 6 elements, 1 of them hidden, the adapter returns 5 elements.
  - Labels, values and hints read back equal to the model.
  - Traits: button gets `.button`; adjustable gets `.adjustable`; toggle that is on gets `.button` and `.selected`.
  - `accessibilityIncrement()` and `accessibilityDecrement()`, and the custom actions, call the handler with
    `(id, action)`. Record the calls in the test.
  - `accessibilityFrameInContainerSpace` equals the element's frame.
  - The container offers "Reset view" only when `showsResetView` is true.

## Phase 4: User Story 5 — surface clues and HUD scale (P2)

- [X] T-R03F08-008 [P] [US5] Write `Packages/VisualCore/Sources/VisualCoreParameters/SurfaceClue.swift` and — Verified 2026-12-02: SurfaceClue and SurfaceClueTests (tie order, 4 axis cases, cell range, equality with ClueReference, invalid cells); R03-F08.host-clue exit=0
  `Packages/VisualCore/Tests/VisualCoreParametersTests/SurfaceClueTests.swift` (agent C):
  - The dominant-axis tie order is x, then y, then z.
  - The cell formula p = 2 · fract(q / cell) − 1 holds, and p stays within −1…1.
  - Coverage equals `ClueReference.coverage` at the computed cell for a grid of points.
  - Each of the 4 axis cases is covered.
- [X] T-R03F08-009 [US5] Write `Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/clue3d.glsl` and — Verified 2026-12-02: vc/clue3d.glsl and SurfaceClueParityTests (4 parity frames within 2/255, 4 faces differing pairwise ≥ 10%, 5 PROBE lines, equal hashes on both runtimes); R03-F08.clue-27-r2 and clue-26 exit=0 (clue-27 selected only ShaderBundleTests: a repeated --only-testing keeps the last)
  `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/SurfaceClueParityTests.swift` (agent C, following
  `SurfaceShaderParityTests`):
  - **Parity:** a full-screen fragment evaluates `vc_clueSurface` over a grid of at least 64 sample points (position
    and normal derived from the cell) for 4 (shape, pattern) pairs. The GPU result equals the CPU twin within 2/255.
  - **Difference:** a 4-face frame, with one face per clue, has every pair of faces differing in at least 10% of
    pixels.
  - **PROBE:** one line per frame.
  - **No leaks:** 0 leaked GPU objects.
- [X] T-R03F08-010 [P] [US5] Write `Packages/VisualCore/Sources/VisualCoreExperience/HUDScale.swift` and — Verified 2026-12-02: HUDScale and 9 tests; R03-F08.host-hud exit=0
  `Packages/VisualCore/Tests/VisualCoreExperienceTests/HUDScaleTests.swift` (agent D):
  - The factor is 1.0 for steps −3…0.
  - It never decreases from −3 to 8.
  - With the default maximum of 1.8, step 8 gives 1.8.
  - With maximum 2.0, step 8 gives 1.8.
  - With maximum 1.2, step 5 gives 1.2.
  - The touch target is at least 44 pt for every step.
  - Refusals: maximum 0.9, maximum 2.1, maximum NaN, step 9, and step −4.
- [X] T-R03F08-011 Integration acceptance: run `--name ui-27` and `--name ui-26` with `scripts/xcodebuild_package.py — Verified 2026-12-02: R03-F08.ui-27 and ui-26 exit=0: SceneAccessibilityTests 7 and SurfaceClueParityTests 2 on each runtime
  --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2|sim-26.5 --action
  test --only-testing VisualCoreUITests/SceneAccessibilityTests
  VisualCoreRenderingTests/SurfaceClueParityTests` (one flag, several ids: the script takes `nargs="+"`; a repeated flag
  keeps only the last) (SC-R03F08-004, 006).

## Phase 5: Audit, regression, documentation and close

- [X] T-R03F08-012 (lead) Write `docs/architecture/controls-audit-round3.md`. It covers: — Verified 2026-12-02: docs/architecture/controls-audit-round3.md (4 control kinds, reused and new pieces, evidence per suite, 10 PROBE lines, refusals, package lines, device items)
  - the 4 control kinds, and the reused and new pieces;
  - the camera limits;
  - the element model;
  - the clue results and the PROBE lines;
  - the HUD curve;
  - the refusals;
  - the dependency lines.
- [X] T-R03F08-013 Run `--name public-api` (after `check_public_api.py --update`) and `--name documented-api`. — Verified 2026-12-02: baseline +82 declarations, 0 removed, 0 undocumented; R03-F08.public-api and documented-api exit=0
- [X] T-R03F08-014 Run `--name rendering-27` and `--name rendering-26`: the full VisualCoreRendering package tests. — Verified 2026-12-02: R03-F08.rendering-27 and rendering-26 exit=0 (full VisualCoreRendering package, both runtimes)
- [X] T-R03F08-015 Run `--name host-full -- swift test --package-path Packages/VisualCore`. — Verified 2026-12-02: R03-F08.host-full exit=0
- [X] T-R03F08-016 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-02: R03-F08.reference-1 and reference-2 exit=0
- [X] T-R03F08-017 Render first, then run the script tests on their own: `render_autocreator.py`, then `--name — Verified 2026-12-02: rendered first; R03-F08.script-tests exit=0 (run alone)
  script-tests`.
- [X] T-R03F08-018 Docs: write the `docs/catalog/shared-feature-map.json` F08 note, then render it. Update — Verified 2026-12-02: shared-feature-map F08 note rendered into Auto-Creator.md 13.5, docs/automatedtesting.md, README; R03-F08.docs exit=0
  `docs/automatedtesting.md` and the README. Evidence: `--name docs -- python3 scripts/validate_autocreator.py`.
- [ ] T-R03F08-019 {device} After ImplementationLock-100: check the gesture feel of the bounded camera on D1–D3, and
  VoiceOver speech and navigation of a Round 3 scene. Run the system accessibility audits (`VC_RUN_AUDITS=1`) in the
  device campaign.
- [X] T-R03F08-020 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal and record. — Verified 2026-12-02: /speckit-converge clean (0 findings, nothing appended); sealed and recorded

## Dependencies and parallel work

001 → 002 → {003 → 004 → 005 → 006 (A) → 007 (B); 008 → 009 (C); 010 (D)} → 011 → 012 … 018, 020. Task 019 stays open.
The MVP is User Stories 1 and 2.

Coverage:

| Requirement | Tasks |
|---|---|
| FR-R03F08-001 … 003 | 003, 004 |
| FR-R03F08-004, 005, 006, 008 | 005, 006 |
| FR-R03F08-007 | 007, 011 |
| FR-R03F08-009 | 008, 009, 011 |
| FR-R03F08-010 | 010 |
| FR-R03F08-011 | 003, 005, 010 |
| FR-R03F08-012 | 012 … 016 |
