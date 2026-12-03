# Tasks: R03-G02-07 — Ripple Clockwork: Onboarding, progression and accessibility

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/guide.md](contracts/guide.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G02-07 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers. Push once per gate or every 30 minutes, whichever comes
  first; the API baseline goes with the first push of new public declarations.
- **Order:** write the tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns:
    - `Packages/ExperiencesRound03/Package.swift`, `Scene/ClockShading.swift` and
      `Scene/RippleClockworkInputMap.swift`;
    - the API baselines under `docs/api/`, the Helix package manifest, the stills under
      `docs/apps/ripple-clockwork/stills-guide/`, the pinned digests (set after two agreeing host runs);
    - the documents, every run and every commit.
  - Agent A drafts `Packages/VisualCore/Sources/VisualCoreSimulation/LevelProgression.swift`.
  - Agent B drafts `Packages/VisualCore/Tests/VisualCoreSimulationTests/LevelProgressionTests.swift` and
    `Packages/VisualCore/Tests/VisualCoreExperienceTests/GuideComfortTests.swift`.
  - Agent C drafts `Packages/VisualCore/Sources/VisualCoreExperience/GuideComfort.swift`.
  - Agent D drafts `Core/RippleClockworkProgress.swift`, `Core/RippleClockworkTutorial.swift` and
    `Core/RippleClockworkFeedback.swift`.
  - Agent E drafts `CoreTests/RippleClockworkProgressTests.swift`, `CoreTests/RippleClockworkTutorialTests.swift`,
    `CoreTests/RippleClockworkFeedbackTests.swift` and `CoreTests/Fixtures/progress-fixtures.json`.
  - Agent F drafts `Scene/RippleClockworkClues.swift` and `SceneTests/RippleClockworkCluesTests.swift`.
  - Agent G drafts `Experience/RippleClockworkShaders.swift`, `Experience/RippleClockworkLitDrawing.swift`,
    `Experience/RippleClockworkGeometryDrawing.swift` and the node and capsule elements in
    `Experience/RippleClockworkInputView.swift`.
  - Agent H drafts `ExperienceTests/RippleClockworkGuideTests.swift`.
  - Agent J (added at implement) drafts `Packages/VisualCoreRendering/Sources/VisualCoreUI/LevelListView.swift`,
    `GuidePanelView.swift` and `Experience/RippleClockworkGuideViews.swift` (T-024).
  - Agent I drafts the Helix adoption in `Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixProgress.swift`
    and `Packages/ExperiencesRound03/HarmonicHelix/Scene/HarmonicHelixClues.swift` (after A and C).
- **Fixtures and seeds:** the R03-G02-03 curriculum (its manifest seed, unchanged) and fixed JSON fixtures; the
  models read no random source, so there is no other seed. Still levels: rc-002 (2 nodes), rc-022 (a capsule),
  rc-081 (3 dials, 3 nodes, 2 capsules).
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks. No placeholder levels and no
  open-ended generation runs.
- **Paths:** `Core`, `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/RippleClockwork/` unless a full path is given.

## Phase 1: Setup

- [X] T-R03G0207-001 Baseline: ExperiencesRound03, VisualCore and VisualCoreRendering at R03-G02-06's record
  (efbdacf5b; converge-27, converge-26, script-tests-2 exit 0); no rerun on an unchanged commit. Re-read the Helix
  -07 lessons (tasks T-R03G0107-027, -028: per-part VoiceOver elements and close-up stills were needed). — Verified 2026-12-03: git diff efbdacf5b..HEAD -- Packages empty (R03-G02-06 record efbdacf5b; converge-27, converge-26, script-tests-2 exit 0); Helix -07 lessons re-read
- [X] T-R03G0207-002 (lead) `Packages/ExperiencesRound03/Package.swift`: add
  `.product(name: "VisualCoreExperience", package: visualCore)` to `RippleClockworkScene`, its test target and
  `RippleClockworkCoreTests` if the tests need it; add `resources: [.copy("Fixtures")]` to `RippleClockworkCoreTests`.
  Expected: `swift build --build-tests` on the host (`--name host-build`). — Verified 2026-12-03: run-check host-build exit=0 (Scene, SceneTests, Experience, ExperienceTests + VisualCoreExperience; CoreTests Fixtures resource)

## Phase 2: Foundational (shared VisualCore)

- [X] T-R03G0207-003 [P] (agent B) `LevelProgressionTests.swift` (write first), with a test rules type of prefix
  "tt-", 40 levels, bands of 10, opening 5, 3 tutorial steps, 2 cards:
  - opening rule over solve prefixes; refusal order and texts ("Locked: solve level k first.", "Locked: solve level k
    or 5 levels of band b.", "No such level.");
  - canonical bytes (sorted keys, no spaces, sorted lists, `null` last); decode refusals in the order of data-model
    (`tooLarge` over `maxBytes` = 16,384, `damaged`, `schema(2)`, `unknownLevel`, `duplicate`, `unaidedNotSolved`,
    `cardNotAuthored`, `tutorialStep`); "`unaided` ⊆ `solved`; only grows";
  - `LevelList` entries, bands, labels ("Level 23, band 3, solved, unaided"), `allSolved`;
  - `HintLadder`: 0 → 1 → 2 → 3 (stays 3), `aided` set at 3, `reset()` → level 0 with `aided` kept. — Verified 2026-12-03: checks/R03-G02-07.shared-host.json (exit 0): 10 LevelProgressionTests pass
- [X] T-R03G0207-004 [P] (agent A) `LevelProgression.swift` per contract §VisualCoreSimulation and research D1, D4: a
  move of the Helix code with its constants turned into `LevelProgressRules` requirements; `///` docs on every
  public declaration (range, cost, determinism). — Verified 2026-12-03: checks/R03-G02-07.shared-host.json (exit 0)
- [X] T-R03G0207-005 [P] (agent B) `GuideComfortTests.swift` (write first): resolution for every choice × flag;
  `cameraTransition`, `spinInterpolation`; the curves of research D8 of R03-G01-07 (1.6 peak at 0.15 s, 1 at 0.6 s;
  reduced 1.25 at 1 s, held; non-finite or negative t → 1); cues (`shake` → `.shake(0.25)` or none, `lock` →
  `.wobble(0.25)` or none under Reduce Motion, `flashBudget` → `.pulse` or `.outlinedCounter(1.0)`); the reduced
  curve at 60 Hz for 2 s through `FlashLimiterModel(limitPerSecond: 0.3)` never clipped (≤ 1e-9). — Verified 2026-12-03: checks/R03-G02-07.shared-host.json (exit 0): 7 GuideComfortTests pass, flash trace reduced 0.0
- [X] T-R03G0207-006 [P] (agent C) `GuideComfort.swift` per contract §VisualCoreExperience and research D2. — Verified 2026-12-03: checks/R03-G02-07.shared-host.json (exit 0)
- [X] T-R03G0207-007 (lead) Install A, B, C; run `--name shared-host -- swift test --package-path Packages/VisualCore
  --filter "LevelProgressionTests|GuideComfortTests"`; update `docs/api/visualcore-public-api.txt` with
  `scripts/check_public_api.py` and run `scripts/check_documented_api.py` (`--name api-baseline`). — Verified 2026-12-03: shared-host, api-baseline, api-documented-2 (exit 0)
- [X] T-R03G0207-008 (agent I) Helix adoption per research D3 and contract §Harmonic Helix adoption:
  `HelixLevelRules` and typealiases in `HarmonicHelixProgress.swift`; comfort typealiases and the forwarding
  `HelixCelebration` in `HarmonicHelixClues.swift`; nothing else in Helix changes (no Helix `switch` over the cue
  presentation exists, so the new `wobble` case needs no Helix edit; checked at analyze). — Verified 2026-12-03: checks/R03-G02-07.ripple-helix-host.json (exit 0, 122 swift-testing tests); ios-build exit 0
- [X] T-R03G0207-009 (lead) Install I; run `--name helix-host -- swift test --package-path
  Packages/ExperiencesRound03 --filter HarmonicHelix` (the pinned progress digests and every Helix test unchanged);
  refresh `docs/apps/harmonic-helix/package-manifest.json` with `check_package_manifest.py --write`; then
  `harmonic_helix_regression.py --only sim27` (`--name helix-27`) and `--only sim26` (`--name helix-26`). — Verified 2026-12-03: checks/R03-G02-07.ripple-helix-host.json, helix-27.json, helix-26.json (exit 0); package manifest rewritten

## Phase 3: US1 — Learn by playing (P1)

**Goal**: the four-step tutorial and the idea cards. **Independent test**: a scripted action list for rc-001 and
rc-002 drives the instruction sequence.

- [X] T-R03G0207-010 [P] [US1] (agent E) `CoreTests/RippleClockworkTutorialTests.swift` (write first): contract id
  `ripple-clockwork-basics`, steps `turn`, `check`, `order`, `free` with the US1 texts; a transcript (accepted turn,
  refused turn, undo, commit solving rc-001, solve of rc-002, acknowledge) shows each instruction once and ends
  finished; refusals, undo, redo, restart and commit advance nothing (SC-001); `restore(step:)` for 0 … 4; only
  rc-001 and rc-002, only when enabled; the 8 card levels give their catalog note once; `oneDial` and `nodeOrder`
  levels have no card. — Verified 2026-12-03: checks/R03-G02-07.core-host.json (exit 0, 22 tests, digests pinned after two agreeing runs)
- [X] T-R03G0207-011 [P] [US1] (agent D) `Core/RippleClockworkTutorial.swift` per contract and research D8. — Verified 2026-12-03: checks/R03-G02-07.core-host.json (exit 0, 22 tests, digests pinned after two agreeing runs)

## Phase 4: US2 — Choose a level (P1)

**Goal**: Ripple's progress rules and list. **Independent test**: solve sequences against the rule.

- [X] T-R03G0207-012 [P] [US2] (agent E) `CoreTests/Fixtures/progress-fixtures.json` (schema 1): 6 solve sequences
  with expected open sets (fresh; chain 1 … 5; 10 of band 1 skipping rc-020; all 100; a band-4 skip; unaided marks),
  6 valid progresses with digests (filled by the lead after two agreeing host runs), 5 malformed inputs
  (`schema(2)`, `unknownLevel("rc-101")`, `duplicate`, `unaidedNotSolved`, `tutorialStep(5)`). — Verified 2026-12-03: checks/R03-G02-07.core-host.json (exit 0, 22 tests, digests pinned after two agreeing runs)
- [X] T-R03G0207-013 [P] [US2] (agent E) `CoreTests/RippleClockworkProgressTests.swift` (write first): the rule over
  every prefix (SC-002); `ClockLevelRules` values ("rc-", 100, 20, 10, 4, cards rc-021 … rc-082, "r3-g02.progress",
  "Every clockwork in time"); `PROBE progress-digest <hex>`; 6 digests; 5 refusals (SC-007); the list labels. — Verified 2026-12-03: checks/R03-G02-07.core-host.json (exit 0, 22 tests, digests pinned after two agreeing runs)
- [X] T-R03G0207-014 [P] [US2] (agent D) `Core/RippleClockworkProgress.swift`: `ClockLevelRules`, `ClockProgress`,
  `ClockLevelList`. — Verified 2026-12-03: checks/R03-G02-07.core-host.json (exit 0, 22 tests, digests pinned after two agreeing runs)

## Phase 5: US3 — Understand what happened (P1)

**Goal**: status sentences and hints. **Independent test**: states per outcome; hints on all 100 levels.

- [X] T-R03G0207-015 [P] [US3] (agent E) `CoreTests/RippleClockworkFeedbackTests.swift` (write first): 5 of 5
  sentences from constructed states (SC-003) and nil for `playing`; hint levels 1 … 3 on rc-001, rc-041, rc-081 name
  the witness's control, direction and target; on all 100 levels from their start, applying the level-3 hint (`set`
  or n `shift`s) and committing repeatedly solves within budget (SC-004, `PROBE hint-solves 100/100`); ready,
  not-enough-moves, solved and failed sentences; the hint never changes the fingerprint or the move count. — Verified 2026-12-03: checks/R03-G02-07.core-host.json (exit 0, 22 tests, digests pinned after two agreeing runs)
- [X] T-R03G0207-016 [P] [US3] (agent D) `Core/RippleClockworkFeedback.swift` per contract and research D6, D7. — Verified 2026-12-03: checks/R03-G02-07.core-host.json (exit 0, 22 tests, digests pinned after two agreeing runs)

## Phase 6: US4 — Play without colour (P1)

**Goal**: clues in the lit and fallback paths and labels. **Independent test**: CPU twin and greyscale stills.

- [X] T-R03G0207-017 (lead) `Scene/ClockShading.swift`: a `clue:position:cell:` overload darkening the linear colour
  by 1 − 0.45 · `SurfaceClue.coverage(…, antialias: 0.08)` before the clamp and encode; `clue: nil` equals the
  highlight overload bit for bit; the look digest unchanged (`--name host-shading`). — Verified 2026-12-03: checks/R03-G02-07.ripple-helix-host.json (exit 0, 122 swift-testing tests): CPU twin in RippleClockworkCluesTests, look tests unchanged
- [X] T-R03G0207-018 [P] [US4] (agent F) `SceneTests/RippleClockworkCluesTests.swift` (write first) and
  `Scene/RippleClockworkClues.swift` per research D5, D9: node order 0 … 3 → circle, triangle, square, hexagon
  (solid), nil for 4; capsule plus crosshatch; gear dial 0 … 2 → diamond, star, ring (stripes), nil for 3; all pairs
  of rc-081 differ; cells (0.5 × node radius, 0.5 × capsule radius, 2 × ring tube radius); fallback luminance;
  `ClockComfortMapping.cue` (shakeDial → shake, lockGear → lock, flashBudget → flashBudget, none → none) and
  `previewStepTicks` 16 | 1; the twin darkens by 0.45 × coverage and equals the plain shading at coverage 0. — Verified 2026-12-03: checks/R03-G02-07.ripple-helix-host.json (exit 0, 122 swift-testing tests): RippleClockworkCluesTests
- [X] T-R03G0207-019 [P] [US4] (agent G) `Experience/RippleClockworkShaders.swift` and
  `Experience/RippleClockworkLitDrawing.swift`: `v_world`, `#include "vc/clue3d.glsl"`, four uniforms, the darkening
  term; `setClues(level:on:)` writes them on every part draw (nodes, capsules, dial gears; others `u_clueOn = 0`);
  `setCelebration(factor:)` on the node parts. — Verified 2026-12-03: checks/R03-G02-07.guide-27-r2.json, guide-26.json (exit 0): clue parity max 1/255 on 8 parts, clues-off frames equal
- [X] T-R03G0207-020 [P] [US4] (agent G) `Experience/RippleClockworkGeometryDrawing.swift`: `setClueLightness(_:)`
  per class; off gives the R03-G02-04 colours exactly. — Verified 2026-12-03: checks/R03-G02-07.guide-27-r2.json, guide-26.json (exit 0); ios-build exit 0
- [X] T-R03G0207-021 [US4] (lead) `Scene/RippleClockworkInputMap.swift`: gear labels "Gear 2, phase dial 1,
  diamonds" (a gear with both controls: "Gear 3, phase dial 2 and ratio selector 1, stars"; values unchanged); node
  label "Node 2 of 3, triangle, tick 288"; capsule label "Capsule 1, crosses"; R03-G02-06 transcripts keep their
  action lists and digest 354cec8a…. — Verified 2026-12-03: checks/R03-G02-07.ripple-helix-host.json (exit 0, 122 swift-testing tests): RippleClockworkInteractionTests transcripts unchanged
- [X] T-R03G0207-022 [US4] (agent G) `Experience/RippleClockworkInputView.swift`: one VoiceOver element per visible
  node and capsule (static text, after the gear elements, framed at the projected bounds grown to the minimum
  target), labelled by T-021's labels. — Verified 2026-12-03: checks/R03-G02-07.guide-27-r2.json, guide-26.json (exit 0): 4 visible rc-081 part elements after the gears

## Phase 7: US5 — Calm visuals (P2)

- [X] T-R03G0207-023 [US5] (agent F, in `SceneTests/RippleClockworkCluesTests.swift`) under Reduce Motion: shake and
  lock cues give `.none`, `cameraTransition` `.cut`, `previewStepTicks` 16; under Reduce Flashing `flashBudget` →
  `.outlinedCounter(1.0)` and the glow graph is `glowGraph(tier:reduceFlashing: true)` with the flash-limit pass. — Verified 2026-12-03: checks/R03-G02-07.ripple-helix-host.json (exit 0, 122 swift-testing tests): RippleClockworkCluesTests comfort cases

## Phase 8: Views and simulator evidence

- [X] T-R03G0207-024 [P] (agent J, amended at implement: research implement amendment 1) the shared
  `Packages/VisualCoreRendering/Sources/VisualCoreUI/LevelListView.swift` (`LevelListView<Rules>`) and
  `GuidePanelView.swift`, moved from the Helix views, plus `Experience/RippleClockworkGuideViews.swift` with the two
  Ripple typealiases; per contract §iOS: 5 band sections of 44-point cells scaled with
  `HUDScale`, scrolled to the last opened level; locked cells report the refusal; instruction, card or feedback, an
  acknowledge button and a "Hint" button whose value is the ladder level; each new sentence is announced. — Verified 2026-12-03: checks/R03-G02-07.guide-27-r2.json, guide-26.json (exit 0): RippleClockworkGuideTests; Helix guide tests in helix-27/26 unchanged
- [X] T-R03G0207-025 (agent H) `ExperienceTests/RippleClockworkGuideTests.swift`: 100 cells with labels, a locked
  tap reports `locked(previous:)`, `PROBE guide-view`; announcements replace each other; node and capsule elements
  read with order and shape; lit clue parity vs `ClockShading` within 2/255 on rc-081; clues off byte-identical;
  stills (with `VC_WRITE_STILLS`): rc-002, rc-022, rc-081 clue frames, close-ups of one node and one capsule of
  rc-081 (at least a tenth of the lit part darkened), and the reduced celebration end frame, SHA-256 in the log. — Verified 2026-12-03: checks/R03-G02-07.guide-27-r2.json, guide-26.json (exit 0)
- [X] T-R03G0207-026 (lead) Simulator runs of the Ripple host suites, `RippleClockworkGuideTests` and
  `RippleClockworkLookParityTests` on sim-27.2 (`--name guide-27`) and sim-26.5 (`--name guide-26`); the progress
  digest equals the host's. — Verified 2026-12-03: checks/R03-G02-07.guide-27-r2.json, guide-26.json (exit 0); progress digest 7a462db7… equals the host's
- [X] T-R03G0207-027 (lead) Stills into `docs/apps/ripple-clockwork/stills-guide/<runtime>/`; compare with
  `scripts/compare_stills.py --dir docs/apps/ripple-clockwork/stills-guide` (`--name stills-compare`, SC-005,
  SC-008). — Verified 2026-12-03: checks/R03-G02-07.stills-compare-r2.json (exit 0, 6 stills, 0/255); lit and input stills byte-identical with clues off
- [ ] T-R03G0207-028 [device] After ImplementationLock-100, on D1–D3: the tutorial with VoiceOver, Dynamic Type at
  the largest size in the level list, clues with Differentiate Without Color, Reduce Flashing and Reduce Motion, for
  Ripple Clockwork and (unchanged) Harmonic Helix. Evidence ids follow the device campaign's manifest. Do not update
  D3 from iPadOS 26.5.

## Phase 9: Polish and evidence

- [X] T-R03G0207-029 Run `--name ci-local -- swift test --package-path Packages/ExperiencesRound03` and
  `--name vc-host -- swift test --package-path Packages/VisualCore`. — Verified 2026-12-03: checks/R03-G02-07.ci-local.json, vc-host.json (exit 0)
- [X] T-R03G0207-030 The reference regression in two chunks (`--name reference-1`, `--name reference-2`): VisualCore
  changed. — Verified 2026-12-03: checks/R03-G02-07.reference-1.json, reference-2.json (exit 0, 7/7 steps)
- [X] T-R03G0207-031 Docs: the README R03-G02 row, `Packages/VisualCore/README.md` (LevelProgression, GuideComfort),
  `docs/automatedtesting.md` (shared progression tests, Helix byte-stability proof); then `--name docs`. — Verified 2026-12-03: checks/R03-G02-07.docs.json (exit 0); README row at record
- [X] T-R03G0207-032 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-03: checks/R03-G02-07.script-tests.json (exit 0)
- [X] T-R03G0207-033 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal, run
  `build_catalog.py --check`, record and push. — Verified 2026-12-03: converge round 1 appended nothing; sealed evidence/R03-G02-07.json (19 passing), build_catalog --check PASS, recorded pass

## Dependencies

- T-001 → T-002 → Phase 2. A (T-004) and C (T-006) first, with B (T-003, T-005) in parallel; T-007 installs them.
- I (T-008) needs T-007; T-009 follows. D, E, F (T-010 … T-018, T-023) need T-007; G (T-019, T-020, T-022, T-024)
  in parallel with D … F; H (T-025) needs D, F, G and T-017.
- T-021 follows T-018. T-026, T-027 follow T-025. Phase 9 last.

## Parallel example

Round 1: agents A, B and C in one message. Round 2 (after T-007): agents D, E, F, G and I in one message; agent H
when G's files are installed. The lead installs, builds, runs, ticks and commits.

## Implementation strategy

Shared progression and comfort first (Helix byte-stability is the first proof), then Ripple US2 and US3 on the host,
then US1, then clues and comfort (US4, US5), then the views with stills.
