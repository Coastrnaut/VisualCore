# Tasks: R03-G01-07 — Harmonic Helix: Onboarding, progression and accessibility

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/guide.md](contracts/guide.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G01-07 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers. Push once per gate or every 30 minutes, whichever comes
  first.
- **Order:** write the tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns:
    - `Package.swift`, `Scene/HelixShading.swift` and `Scene/HarmonicHelixInputMap.swift`;
    - the stills under `docs/apps/harmonic-helix/stills-guide/` and the pinned progress digest (set after two
      agreeing host runs);
    - the documents, every run and every commit.
  - Agent A drafts `Core/HarmonicHelixProgress.swift`, `Core/HarmonicHelixTutorial.swift`,
    `Core/HarmonicHelixFeedback.swift` and `Scene/HarmonicHelixClues.swift`.
  - Agent B drafts `CoreTests/HarmonicHelixProgressTests.swift`, `CoreTests/HarmonicHelixTutorialTests.swift`,
    `CoreTests/HarmonicHelixFeedbackTests.swift`, `CoreTests/Fixtures/progress-fixtures.json` and
    `SceneTests/HarmonicHelixCluesTests.swift`.
  - Agent C drafts `Experience/HarmonicHelixShaders.swift`, `Experience/HarmonicHelixLitDrawing.swift`,
    `Experience/HarmonicHelixGeometryDrawing.swift`, `Experience/HarmonicHelixLevelListView.swift` and
    `Experience/HarmonicHelixGuideView.swift`.
  - Agent D drafts `ExperienceTests/HarmonicHelixGuideTests.swift`.
- **Fixtures and seeds:** the R03-G01-03 curriculum (seed of its manifest, unchanged) and fixed JSON fixtures; the
  models read no random source, so there is no other seed. Still levels: hh-001 (1 spiral), hh-041 (2), hh-061 (3).
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks. No placeholder levels and no
  open-ended generation runs.
- **Paths:** `Core`, `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/HarmonicHelix/`.

## Phase 1: Setup

- [X] T-R03G0107-001 Baseline:
  - VisualCore and VisualCoreRendering must be unchanged since the R03-G01-06 record (git diff empty).
  - ExperiencesRound03 must be at R03-G01-06's recorded tests (converge-27-r2, converge-26-r2, ci-local exit 0).
  - Do not rerun on an unchanged commit. Re-read research §0. — Verified 2026-12-03: R03-G01-06 record dfba1469f; VisualCore, VisualCoreRendering, ExperiencesRound03 diff empty; converge-27-r2, converge-26-r2, ci-local exit 0
- [X] T-R03G0107-002 (lead) `Packages/ExperiencesRound03/Package.swift`:
  - add `.product(name: "VisualCoreParameters", package: visualCore)` and
    `.product(name: "VisualCoreExperience", package: visualCore)` to `HarmonicHelixScene` and its test target;
  - add `resources: [.copy("Fixtures")]` to `HarmonicHelixCoreTests`.

  Expected: `swift build --build-tests` succeeds on the host (`--name host-build`). — Verified 2026-12-03: host-build exit 0 (Scene + VisualCoreParameters, VisualCoreExperience; CoreTests Fixtures resource)

## Phase 2: Foundational

- [X] T-R03G0107-003 (lead) `Scene/HelixShading.swift`: add the `clue:position:cell:` overload per research D2: after
  the class colour c (before clamp and encode), `c *= 1 − 0.45 · SurfaceClue.coverage(position:, normal:, cell:,
  shape:, pattern:, antialias: 0.08)` when `clue` is non-nil. `clue: nil` equals the highlight overload bit for bit.
  Expected: HarmonicHelixLookTests pass with the same look digest (`--name host-shading`). — Verified 2026-12-03: run-check host-shading exit=0 (29 tests, Look and Interaction suites; look digest unchanged)
- [X] T-R03G0107-004 [P] (agent A) `Scene/HarmonicHelixClues.swift` per contract and data-model:
  - `HelixClue`, `HelixClueSet` (spiral 0 circle solid "circles", 1 triangle stripes "triangles", 2 diamond dots
    "diamonds"; `darkening` 0.45; `antialias` 0.08; `cell(for:)` = 2 × the level's tube radius;
    `fallbackLuminance` 0.12, 0.30, 0.55; `clue(spiral:)` nil for index ≥ 3);
  - `HelixGuideSettings` (`tutorial` true, `clues` `.system`), `HelixSystemFlags` and `HelixComfort` (resolution of
    data-model §HelixComfort);
  - `HelixCelebration.glowFactor(t:reduced:)` and `cue(_:comfort:)` per research D8 (non-finite or negative t → 1);
  - `HelixComfort.cameraTransition` (`.cut` under Reduce Motion, else `.glide(0.35)`) and `spinInterpolation`
    (false under Reduce Motion), research D8. — Verified 2026-12-03: run-check host-guide exit=0 (27 tests; clue pairs, cell 0.24)

## Phase 3: US1 — Learn by playing (P1)

**Goal**: the four-step tutorial and the idea cards. **Independent test**: a scripted action list for hh-001 and
hh-002 drives the instruction sequence.

- [X] T-R03G0107-005 [P] [US1] (agent B) `CoreTests/HarmonicHelixTutorialTests.swift` (write first):
  - the contract has id `harmonic-helix-basics` and steps `turn`, `check`, `order`, `free` with the US1 texts;
  - a transcript (accepted turn, refused turn, undo, commit solving hh-001, solve of hh-002, acknowledge) shows each
    instruction once in order and ends finished; refusals, undo, redo and restart advance nothing (SC-001);
  - `restore(step: n)` for n = 0 … 4 lands on step n; instructions appear only on hh-001 and hh-002 and only when
    enabled;
  - the 8 card levels give their catalog note once; a seen card gives nil; `oneDial` and `ringOrder` levels have no
    card. — Verified 2026-12-03: run-check host-guide exit=0 (27 tests; tutorial transcript and restore)
- [X] T-R03G0107-006 [P] [US1] (agent A) `Core/HarmonicHelixTutorial.swift` per contract and research D4. — Verified 2026-12-03: run-check host-guide exit=0 (27 tests; tutorial)

## Phase 4: US2 — Choose a level (P1)

**Goal**: the opening rule, level list and progress encoding. **Independent test**: solve sequences against the
rule.

- [X] T-R03G0107-007 [P] [US2] (agent B) `CoreTests/Fixtures/progress-fixtures.json` (schema 1): 6 solve sequences
  with expected open sets (fresh; chain 1 … 5; 10 of band 1 skipping hh-020; all 100; a band-4 skip; unaided marks),
  6 valid progresses with expected digests (filled by the lead after two agreeing host runs), and 5 malformed inputs
  with expected errors (`schema(2)`, `unknownLevel("hh-101")`, `duplicate`, `unaidedNotSolved`, `tutorialStep(5)`). — Verified 2026-12-03: run-check host-guide exit=0 (27 tests; 6 sequences, 6 progresses with pinned digests, 5 malformed)
- [X] T-R03G0107-008 [P] [US2] (agent B) `CoreTests/HarmonicHelixProgressTests.swift` (write first):
  - the rule over every prefix of the 6 sequences (SC-002); refusal texts of US2 scenario 4;
  - "`unaided` ⊆ `solved`; only grows", "0 … 4 (4 = finished)", "⊆ the 8 card ids" enforced by decode;
  - canonical bytes exactly as clarification 5; `PROBE progress-digest <hex>`; 6 digests; 5 refusals (SC-007);
  - input over 16 KiB → `tooLarge`; the list's labels ("Level 23, band 2, solved, unaided") and `allSolved`. — Verified 2026-12-03: run-check host-guide exit=0 (27 tests; opening rule, canonical bytes, combined digest 03b80215…)
- [X] T-R03G0107-009 [P] [US2] (agent A) `Core/HarmonicHelixProgress.swift` per contract, data-model and research
  D5, D9. — Verified 2026-12-03: run-check host-guide exit=0 (27 tests; progress)

## Phase 5: US3 — Understand what happened (P1)

**Goal**: status sentences and hints. **Independent test**: states per status kind; hints on all 100 levels.

- [X] T-R03G0107-010 [P] [US3] (agent B) `CoreTests/HarmonicHelixFeedbackTests.swift` (write first):
  - 7 of 7 status sentences from constructed states (SC-003), including solved and `failed(impossible)`;
  - hint levels 1 … 3 on hh-001, hh-041, hh-061 from fixed steps name the witness's spiral, direction and target;
  - on all 100 levels from their start, applying `set` to the level-3 hint repeatedly solves within budget (SC-004);
  - `trivial` → "The braid is ready: press Check."; too few moves → "Not enough moves left …"; solved → refusal
    sentence; the hint never changes the fingerprint or the move count;
  - a level-3 hint has `clearsUnaided` true, levels 1 and 2 false (FR-004). — Verified 2026-12-03: run-check host-guide exit=0 (27 tests; hint-solves 100/100)
- [X] T-R03G0107-011 [P] [US3] (agent A) `Core/HarmonicHelixFeedback.swift` per contract and research D6, D7. — Verified 2026-12-03: run-check host-guide exit=0 (27 tests; feedback)

## Phase 6: US4 — Play without colour (P1)

**Goal**: clues in the lit and fallback paths and labels. **Independent test**: CPU twin and greyscale stills.

- [X] T-R03G0107-012 [P] [US4] (agent B) `SceneTests/HarmonicHelixCluesTests.swift` (write first): the three clue
  pairs differ; `clue(spiral: 3)` is nil; the CPU twin with clue darkens covered points by 0.45 × coverage and equals
  the R03-G01-06 shading at coverage 0; comfort resolution for every choice × flag; celebration curves of D8. — Verified 2026-12-03: run-check host-guide exit=0 (27 tests; clue twin max 2.2e-16, 864 comfort cases)
- [X] T-R03G0107-013 [P] [US4] (agent C) `Experience/HarmonicHelixShaders.swift` and
  `Experience/HarmonicHelixLitDrawing.swift`: `v_world`, `#include "vc/clue3d.glsl"`, the four uniforms and the
  darkening term (research D2); `setClues(level:on:)` writes them on every part draw (spiral s and its rings get
  clue s; volumes and markers `u_clueOn = 0`); `setCelebration(factor:)` writes `u_highlight = factor` on every
  spiral part (research D8, amended at analyze). — Verified 2026-12-03: run-check guide-view-2 exit=0 on sim-27.2 (clue parity max 1/255 on hh-061; clues off byte-identical)
- [X] T-R03G0107-014 [P] [US4] (agent C) `Experience/HarmonicHelixGeometryDrawing.swift`: `setClueLightness(_:)`
  scales spiral s and its rings to `fallbackLuminance(s)`; off gives the R03-G01-04 colours exactly. — Verified 2026-12-03: run-check guide-view-2 exit=0 (fallbackLightnessSeparatesSpirals: targets 0.12, 0.30, 0.55 within 1e-9; off restores R03-G01-04 colours)
- [X] T-R03G0107-015 [US4] (lead) `Scene/HarmonicHelixInputMap.swift`: labels gain the shape name ("spiral 2,
  triangles, dial 1 step 5 of 16"; "ring 1 of spiral 2, triangles"); R03-G01-06 transcripts keep their action lists
  and digest. — Verified 2026-12-03: run-check host-shading exit=0 (R03-G01-06 transcripts keep actions and digest; ringLabel and dial label add the shape)

## Phase 7: US5 — Calm visuals (P2)

**Goal**: Reduce Flashing and Reduce Motion substitutions. **Independent test**: the limiter trace.

- [X] T-R03G0107-016 [US5] (agent B, in `SceneTests/HarmonicHelixCluesTests.swift`) the reduced celebration sampled
  at 60 Hz for 2 s through `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped (|displayed − measured| ≤ 1e-9,
  SC-006); `flashBudget` → `outlinedCounter(1.0)`, `shakeDial` → none, `cameraTransition` `.cut` and
  `spinInterpolation` false under Reduce Motion. — Verified 2026-12-03: run-check host-guide exit=0 (27 tests; flash-trace reduced maxDifference 0.0 over 121 frames, normal 0.205)

## Phase 8: Views and simulator evidence

- [X] T-R03G0107-017 [P] (agent C) `Experience/HarmonicHelixLevelListView.swift` and
  `Experience/HarmonicHelixGuideView.swift` per contract and research D10: 5 band sections of 44-point cells scaled
  with `HUDScale`, scrolled to the last opened level; locked cells report the refusal; the guide view shows
  instruction, card or feedback, an acknowledge button and a "Hint" button, and announces each new sentence. — Verified 2026-12-03: run-check guide-view-2 exit=0 (100 cells, locked refusal text, announcements)
- [X] T-R03G0107-018 (agent D) `ExperienceTests/HarmonicHelixGuideTests.swift`:
  - level list: 100 cells with labels, a locked tap reports `locked(previous:)`, `PROBE guide-view`;
  - guide view: a new feedback sentence is posted as an announcement (captured through the view's announcement
    hook) and replaces the previous one;
  - lit clue parity: GL pixels vs `HelixShading` with clue within 2/255 on a 3-spiral level;
  - clues off: the lit frame equals the frame without `setClues` byte for byte;
  - stills (written when `VC_WRITE_STILLS` is set): clue frames of hh-001, hh-041, hh-061 and the reduced
    celebration end frame of hh-001 (`setCelebration(factor: 1.25)`, reduced flashing), with SHA-256 in the log. — Verified 2026-12-03: run-check guide-view-2 exit=0 (6 tests; four stills with SHA-256 in the log)
- [X] T-R03G0107-019 (lead) Simulator runs: the four host suites, `HarmonicHelixGuideTests` and
  `HarmonicHelixLookParityTests` on sim-27.2 (`--name guide-27`) and sim-26.5 (`--name guide-26`); the progress
  digest equals the host's. — Verified 2026-12-03: run-checks guide-27 and guide-26 exit=0 (35 tests each; progress digest 03b80215… equals the host's; hint-solves 100/100)
- [X] T-R03G0107-020 (lead) Stills into `docs/apps/harmonic-helix/stills-guide/<runtime>/`; compare with
  `scripts/compare_stills.py --dir docs/apps/harmonic-helix/stills-guide` (`--name stills-compare`, SC-005, SC-008). — Verified 2026-12-03: run-check stills-compare exit=0 (4 stills, worst 0/255 between iOS 27.2 and 26.5)
- [ ] T-R03G0107-021 [device] After ImplementationLock-100, on D1–D3: the tutorial with VoiceOver, Dynamic Type at
  the largest size in the level list, clues with Differentiate Without Color, Reduce Flashing and Reduce Motion.
  Evidence ids follow the device campaign's manifest. Do not update D3 from iPadOS 26.5.

## Phase 9: Polish and evidence

- [X] T-R03G0107-022 Run `--name ci-local -- swift test --package-path Packages/ExperiencesRound03`. — Verified 2026-12-03: run-check ci-local exit=0 (swift test, whole ExperiencesRound03 package)
- [X] T-R03G0107-023 VisualCore is unchanged; the reference regression is run in two chunks only if a VisualCore
  change was needed (`--name reference-1`, `--name reference-2`), else record "not required" with the empty diff. — Verified 2026-12-03: not required: git diff 9a6b2b827..HEAD -- Packages/VisualCore Packages/VisualCoreRendering is empty
- [X] T-R03G0107-024 Docs: update the README R03-G01 row and `docs/automatedtesting.md` (hint correctness against the
  solver on all levels, canonical progress digests, flash-limiter traces); render, then `--name docs`. — Verified 2026-12-03: README R03-G01 row and docs/automatedtesting.md updated; run-check docs exit=0
- [X] T-R03G0107-025 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-03: run-check script-tests exit=0 (run alone)
- [X] T-R03G0107-026 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal, run
  `build_catalog.py --check`, record and push. — Verified 2026-12-03: converge round 1 appended T-027, T-028 (implemented, rings-27, guide-27-r2, guide-26-r2, stills-compare-r2 exit=0); round 2 appended nothing; ci-local-r2 exit=0; sealed, catalog checked and recorded

## Dependencies

- T-001 → T-002 → T-003 (lead) and T-004 (agent A) → the US phases.
- **Agent B in parallel with A:** T-005, T-007, T-008, T-010, T-012 and T-016 are drafted against the contract in
  parallel with A's T-004, T-006, T-009 and T-011.
- **Agents C and D:** C's T-013, T-014 and T-017 run in parallel with A and B. D's T-018 needs A, C and the lead's
  T-003. T-015 follows T-004.
- T-019 and T-020 follow T-018. Phase 9 comes last.

## Parallel example

One message spawns agents A, B, C and D, each in an isolated copy with its own files only. The lead installs,
builds, runs host-guide, guide-27 and guide-26, ticks and commits.

## Implementation strategy

MVP: US2 and US3 on the host (progress and feedback), then US1, then the clues and comfort (US4, US5), then the
views with stills.

## Phase 10: Convergence

- [X] T-R03G0107-027 Expose one VoiceOver element per ring in `Experience/HarmonicHelixInputView.swift`, labelled with
  `HarmonicHelixInteraction.ringLabel(level:ring:)` ("ring 1 of spiral 2, triangles") and framed at the ring's
  projected bounds, after the dial elements; prove it in a simulator test (`--name rings-27`) per FR-R03G0107-009,
  US4/AC3 (partial) — Verified 2026-12-03: run-check rings-27 exit=0 (ringsAreReadWithOrderAndShape: 9 visible rings on hh-001, hh-041, hh-061 read as ring k of spiral n, shape; static text, frames at least the minimum target; off-screen rings have no element)
- [X] T-R03G0107-028 Add close-up clue stills of each spiral of hh-061 (camera at the middle of the spiral's tube, 1.2
  world units away) that show each clue legibly (at least a tenth of the lit tube darkened, only darkening, three
  distinct frames), store them under `docs/apps/harmonic-helix/stills-guide/<runtime>/`, and rerun `guide-27`,
  `guide-26` and `stills-compare` per SC-R03G0107-005, SC-R03G0107-008 (partial) — Verified 2026-12-03: run-checks guide-27-r2 and guide-26-r2 exit=0 (closeUpCluesShowEachShape: 57, 30 and 35 % of the lit tube darkened, none brighter, three distinct frames); stills-compare-r2 exit=0 (7 stills, worst 0/255)
