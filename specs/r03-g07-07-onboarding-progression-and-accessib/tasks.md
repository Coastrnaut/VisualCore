# Tasks: R03-G07-07 — Bessel Fountain: Onboarding, progression and accessibility

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/guide.md](contracts/guide.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G07-07 --name <check> -- <command>`, with
  relative paths only and a new name for every run.
- **Commits:** commit after each task with explicit paths and no trailers; push to `origin main` after
  `scripts/prepush_scan.py` passes. The API baseline goes with the source that adds new public declarations.
- **Order:** write the tests before the code they prove. Agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns:
    - `Packages/ExperiencesRound03/Package.swift`;
    - `Scene/FountainShading.swift` and `Scene/BesselFountainInputMap.swift`. `BesselFountainInteractionTests.swift`
      is not edited; the crown value reference of `ExperienceTests/BesselFountainInputTests.swift` and the program
      count of `ExperienceTests/BesselFountainLookParityTests.swift` are (plan amendment 2);
    - the API baseline under `docs/api/`, the adopters' and Bessel Fountain's package manifests, the stills under
      `docs/apps/bessel-fountain/stills-guide/`, and the pinned digests (set after two agreeing host runs);
    - the documents, every run and every commit.
  - Agent A drafts `Packages/VisualCore/Sources/VisualCoreParameters/SurfaceClueMark.swift` and
    `Packages/VisualCore/Tests/VisualCoreParametersTests/SurfaceClueMarkTests.swift`.
  - Agent H drafts the `Scene/*Clues.swift` of Harmonic Helix, Ripple Clockwork and Harmonic Archipelago (under
    `Packages/ExperiencesRound03/<Game>/Scene/`).
  - Agent B drafts `Core/BesselFountainProgress.swift`, `Core/BesselFountainTutorial.swift` and
    `Core/BesselFountainFeedback.swift`.
  - Agent C drafts `CoreTests/BesselFountainProgressTests.swift`, `CoreTests/BesselFountainTutorialTests.swift`,
    `CoreTests/BesselFountainFeedbackTests.swift` and `CoreTests/Fixtures/progress-fixtures.json`.
  - Agent D drafts `Scene/BesselFountainClues.swift` and `SceneTests/BesselFountainCluesTests.swift`.
  - Agent E drafts `SceneTests/BesselFountainFirstViewTests.swift`.
  - Agent F drafts `Experience/BesselFountainShaders.swift`, `Experience/BesselFountainLitDrawing.swift` and
    `Experience/BesselFountainGuideViews.swift`.
  - Agent G drafts `ExperienceTests/BesselFountainGuideTests.swift`.
  - Agents draft in `scratchpad/g0707/<letter>/`. They never build, run tests or commit.
- **Fixtures and seeds:** the R03-G07-03 curriculum (its manifest seed 0x4245_5353_454C_464E, unchanged) and fixed
  JSON fixtures. The models read no random source, so there is no other seed. The still levels are bf-022 (every
  crown reached, a lid touched), bf-042 (crowns below and above beside a fixed emitter) and bf-081 (the wide basin
  with two lids), each at its start; the portrait still is bf-082 at 390 × 844; the celebration still bf-001 at its
  target.
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks. No placeholder levels and no
  open-ended generation runs.
- **Paths:** `Core`, `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/BesselFountain/` unless a full path is given.

## Phase 1: Setup

- [X] T-R03G0707-001 Baseline: ExperiencesRound03, VisualCore and VisualCoreRendering are at R03-G07-06's record
  (da967d0d2; the packages last changed at 3bdbe6dc6, whose closing checks exit 0 at 3fa034e8e). There is no rerun
  on an unchanged commit. Re-read the R03-G06-07 lessons (variants keep base programs byte-identical; the darkening
  sits after the class cap; a lifted type adopted by typealias keeps call sites unchanged). Expected: `git diff
  da967d0d2..HEAD -- Packages` is empty. — Verified 2026-12-06: 2026-12-06 run-check baseline exit 0 (git diff --quiet da967d0d2..HEAD -- Packages)
- [X] T-R03G0707-002 (lead) `Packages/ExperiencesRound03/Package.swift`: BesselFountainScene and its tests gain
  `.product(name: "VisualCoreExperience", package: visualCore)` and `.product(name: "VisualCoreSimulation", package:
  visualCore)`; BesselFountainExperience and its tests gain the same two; BesselFountainCoreTests gains `resources:
  [.copy("Fixtures")]`. Expected: `swift build --build-tests --package-path Packages/ExperiencesRound03` on the host
  (`--name host-build`). — Verified 2026-12-06: 2026-12-06 run-check host-build exit 0; Core also links VisualCoreScenes (plan amendment 5), rebuilt in fountain-host-1 exit 0

## Phase 2: Foundational (shared VisualCore lift)

- [X] T-R03G0707-003 [P] (agent A) `SurfaceClueMark.swift` and `SurfaceClueMarkTests.swift` per contract §L1 and
  research D2, with `///` docs (range, cost, determinism): `SurfaceClueMark(shape:pattern:name:)` stores its three
  fields unchanged; equality is field equality (a different name alone makes two marks unequal);
  `CluePattern.spokenName` is "solid", "stripes", "dots", "crosshatch" for the four raw values 0 … 3. — Verified 2026-12-06: 2026-12-06 agent A draft installed; lead retested in lift-host
- [X] T-R03G0707-004 (lead) Install A; run `--name lift-host` (`swift test --package-path Packages/VisualCore
  --filter "SurfaceClueMark"`); update the API baseline (`scripts/check_public_api.py --update`) and run
  `scripts/check_documented_api.py` on the file (`--name api-baseline`). — Verified 2026-12-06: 2026-12-06 run-check lift-host exit 0 (3 tests); api-baseline exit 0 after --update (3 added); VisualCore README row
- [X] T-R03G0707-005 [P] (agent H) Harmonic Helix, Ripple Clockwork and Harmonic Archipelago: replace each
  `public struct HelixClue` / `ClockClue` / `ArchipelagoClue` declaration with `public typealias … = SurfaceClueMark`
  (keeping its `///` docs on the alias, naming the lift), and Archipelago's internal
  `ArchipelagoClueSet.patternName` returns `pattern.spokenName`. No call site, name text, case or sentence changes. — Verified 2026-12-06: 2026-12-06 agent H drafts installed; lead retested in adopters
- [X] T-R03G0707-006 (lead) Install H; run `--name adopters` (`swift test --package-path Packages/ExperiencesRound03
  --filter "HarmonicHelix|RippleClockwork|HarmonicArchipelago"`): every clue, look and guide suite unchanged, every
  PROBE unchanged; rewrite the three package manifests (`scripts/check_package_manifest.py --experience <id>
  --write`) and run the copy detector over the clue files (no clue value type left in a game module). — Verified 2026-12-06: 2026-12-06 run-check adopters exit 0 (779 tests in 6 bundles, no failure); three package manifests rewritten (only the Clues file hash changed)

## Phase 3: US1 — Learn by playing (P1)

**Goal**: the four-step tutorial and the idea cards. **Independent test**: a scripted action list for bf-001 and
bf-002 drives the instruction sequence.

- [X] T-R03G0707-007 [P] [US1] (agent C) `CoreTests/BesselFountainTutorialTests.swift` (write first):
  - the contract id is `bessel-fountain-basics`, with steps `step`, `check`, `lower` and `free` and the US1 texts;
  - a transcript on bf-001 (an accepted level step, a refused mode step of the amplitude slot (`modeLocked`), undo, a
    commit solving bf-001), then bf-002 (its solve) and acknowledge shows each instruction once and ends finished;
  - refusals, undo, redo, restart and commit advance nothing (SC-001);
  - `restore(step:)` works for 0 … 4, below 0 gives step 0 and above 4 finished;
  - instructions appear only on bf-001 and bf-002, and only when enabled;
  - the 8 card levels give their catalog note once (bf-021's is "Two emitters add their waves: set both so the crest
    meets each crown at once."), and the `oneCrown` and `lower` levels have no card. — Verified 2026-12-06: 2026-12-06 run-check fountain-host-1 exit 0 (100 tests); core-host-pinned exit 0 (26 tests)
- [X] T-R03G0707-008 [P] [US1] (agent B) `Core/BesselFountainTutorial.swift` per contract and research D7 (card notes
  through `FountainProgress.cardNotes(catalogNotes:)` over `FountainCurriculum.load()`). — Verified 2026-12-06: 2026-12-06 run-check fountain-host-1 exit 0 (100 tests); core-host-pinned exit 0 (26 tests)

## Phase 4: US2 — Choose a level (P1)

**Goal**: Fountain's progress rules and list. **Independent test**: solve sequences against the rule.

- [X] T-R03G0707-009 [P] [US2] (agent C) `CoreTests/Fixtures/progress-fixtures.json` (schema 1, the Locksmith form):
  - 6 solve sequences with their expected open sets (fresh; chain 1 … 5; 10 of band 1 skipping bf-020; all 100; a
    band-4 skip; unaided marks);
  - 6 valid progresses with their digests, which the lead fills in after two agreeing host runs;
  - 5 malformed inputs: `schema(2)`, `unknownLevel("bf-101")`, `duplicate`, `unaidedNotSolved` and `tutorialStep(5)`. — Verified 2026-12-06: 2026-12-06 run-check fountain-host-1 exit 0 (100 tests); 6 digests pinned after two agreeing runs; core-host-pinned exit 0
- [X] T-R03G0707-010 [P] [US2] (agent C) `CoreTests/BesselFountainProgressTests.swift` (write first):
  - the rule over every prefix (SC-002);
  - the `FountainLevelRules` values ("bf-", 100, 20, 10, 4, the cards bf-021 bf-022 bf-041 bf-042 bf-061 bf-062
    bf-081 bf-082, "r3-g07.progress", "Every fountain rises"), with the cards checked against the curriculum ideas;
  - `PROBE progress-digest <hex>`, the 6 digests and the 5 refusals (SC-007);
  - the list labels ("Level 23, band 2, solved, unaided"). — Verified 2026-12-06: core-host-pinned exit 0; PROBE progress-digest e5878a73…
- [X] T-R03G0707-011 [P] [US2] (agent B) `Core/BesselFountainProgress.swift`: `FountainLevelRules`,
  `FountainProgress` and `FountainLevelList` per research D3. — Verified 2026-12-06: core-host-pinned exit 0

## Phase 5: US3 — Understand what happened (P1)

**Goal**: crown sides, status sentences and hints. **Independent test**: one state per outcome, and hints on all 100
levels.

- [X] T-R03G0707-012 [P] [US3] (agent C) `CoreTests/BesselFountainFeedbackTests.swift` (write first):
  - `FountainCrownSide`: on every curriculum level at its start and target, `reached` exactly when the judgement
    passes the crown, `below(by: low − h)` when h < low and `above(by: h − high)` when h > high, every distance > 0;
  - 6 of 6 sentences from constructed states (SC-003) with the exact US3 texts: bf-001 at its start gives "The crown at
    ring 3 needs 0.56 to 1.06 but the water stands at 0.00: raise it."; a crown above its window ends ": lower it.";
    the lid sentence with its span, ring, height and ceiling; solved; the shared out-of-moves text; impossible;
    `playing` gives nil; heights are checked against an independent `units ÷ 1,024` two-decimal formatter;
  - hint levels 1 … 3 on bf-001, bf-041 and bf-081 name the witness's first-step slot, that step (the four step
    words), and that slot's target mode and signed level with its step count (clarification 3);
  - on all 100 levels from their start, making the level-2 hint's step and asking again, repeatedly, then checking,
    solves the level within its budget, and each level-3 hint equals the witness target of its slot (SC-004, `PROBE
    hint-solves 100/100`, `PROBE hint-targets 100/100`);
  - the ready, not-enough-moves, solved, failed and undecided sentences;
  - a hint never names a fixed slot or the mode dial of an amplitude slot and never changes the fingerprint or the
    move count. — Verified 2026-12-06: 2026-12-06 run-check fountain-host-1 exit 0 (100 tests); PROBE hint-solves 100/100, hint-targets 100/100
- [X] T-R03G0707-013 [P] [US3] (agent B) `Core/BesselFountainFeedback.swift` per contract and research D5, D6:
  `FountainCrownSide`, `FountainHint`, `FountainGuideFeedback` (the dispatch through `GuideHintRoute`). — Verified 2026-12-06: 2026-12-06 run-check fountain-host-1 exit 0 (100 tests); core-host-pinned exit 0

## Phase 6: US4 — Play without colour (P1)

**Goal**: state clues in the lit path, the fallback notice and the spoken crown directions. **Independent test**: the
CPU twin and the greyscale stills.

- [X] T-R03G0707-014 [P] [US4] (agent D) `SceneTests/BesselFountainCluesTests.swift` (write first) and
  `Scene/BesselFountainClues.swift` per contract §Scene and research D4, D8:
  - `FountainClueSet.mark` gives circle solid, triangle stripes, square stripes, ring dots and plus crosshatch for the
    five states, as `SurfaceClueMark`s named "<shape>, <pattern>"; the five are pairwise distinct; `crownCell` 0.10,
    `slabCell` 0.15, `antialias` 0.08, `darkening` 0.45;
  - on bf-022, bf-042 and bf-081 at their start and target settings, two clued parts carry equal marks exactly when
    they are the same kind in the same state; every crown state equals `FountainCrownSide` and every slab state the
    R03-G07-05 `FountainStateUniforms.lids` flag (`PROBE bf-clue-states`);
  - `FountainClueUniforms(level:setting:)` has exactly 17 entries (0, 1, 2 by crown side; 0 beyond the crowns);
  - `FountainComfortMapping.refusalCue`: shakeSlot → shake, lockSlot → lock, flashPump → flashBudget with
    `target(.flashPump) == .pumpReadout`, flashBudget → flashBudget with target `.moveCounter`, none → none;
  - the fallback notice is `GuideSentences.marksNeedRenderer("Crown")` ("Crown marks need the full renderer.") only
    with clues on and the fallback active;
  - `settingsLeavePlayAndProgressUnchanged`: on bf-001, bf-041 and bf-081 every `GuideSettings` resolution with
    every system flag leaves the play fingerprint, move count, status and progress bytes unchanged (FR-011). — Verified 2026-12-06: 2026-12-06 run-check fountain-host-1 exit 0 (100 tests); PROBE bf-clue-states, bf-settings-sweep reads=216
- [X] T-R03G0707-015 (lead) `Scene/FountainShading.swift`: `clueCoverage(_:position:normal:state:)` (0 for a role
  without a clue or a nil state; `SurfaceClue.coverage` with the state's mark, `FountainClueSet`'s cell for the role
  and `antialias` otherwise) and a `clueCoverage:` parameter of `linear` and `color` (default 0) darkening the linear
  colour by 1 − 0.45 · coverage after the class cap, before the fit and encode. Coverage 0 equals the existing result
  bit for bit, and the look digest is unchanged (`--name scene-host`, the Fountain look and look probe tests). — Verified 2026-12-06: 2026-12-06 run-check fountain-host-1 exit 0 (100 tests); Look and LookProbe suites pass, look digest 8c14a2ef… unchanged
- [X] T-R03G0707-016 [US4] (lead) `Scene/BesselFountainInputMap.swift`: `crownDirection(_:level:setting:)` ("raise
  by d" / "lower by d" / "") and `crownAccessibilityValue(_:level:setting:)` (the R03-G07-06 `crownValue`, then ", "
  and the direction when not empty) used for the crown elements' values; `crownValue`, labels, dial values, lid and
  pump readings, actions and key table unchanged. The R03-G07-06 interaction suite runs unedited: its
  control check needs the element value to contain `crownValue`, and the pinned interaction digest `f7e94ab2…` stays
  (`--name scene-host`). T-019 asserts the exact element values. — Verified 2026-12-06: 2026-12-06 run-check fountain-host-1 exit 0 (100 tests); R03-G07-06 interaction suite unedited, PROBE interaction-digest f7e94ab2…
- [X] T-R03G0707-017 [P] [US4] (agent F) `Experience/BesselFountainShaders.swift` and
  `Experience/BesselFountainLitDrawing.swift` per research D9:
  - program classes `crownsClueProgram` 10, `lidsClueProgram` 11 (`#define FOUNTAIN_CLUE`),
    `crownsClueHighlightProgram` 12 and `lidsClueHighlightProgram` 13 (with `FOUNTAIN_HIGHLIGHT`), added to
    `programOrder`; under `FOUNTAIN_CLUE` only: `#include "vc/clue3d.glsl"`, `u_clueOn`, `u_clueCell`,
    `u_crownSide[17]` (crowns) and the darkening of the linear colour by 1 − 0.45 · `vc_clueSurface(…, shape,
    pattern, 0.08)` after the class cap, before the fit and encode, the shape and pattern from the crown side
    (code c + 1 → `u_crownSide[c]`; code 0 coverage 0) or the slab flag (`u_lids[s]`);
  - classes 0 … 9 unchanged after preprocessing (the R03-G07-05 and R03-G07-06 stills byte-identical);
  - `setClues(_ on:)` moves the crowns and lids parts into their clue class (or highlight clue class), writes
    `SurfaceClueUniforms.write(program, shape: .circle, pattern: .solid, cell:)` on every clue draw (0.10 crowns,
    0.15 lids) and `u_crownSide` from `FountainClueUniforms` with every setting update; `setCelebration(factor:)`
    clamped to 1 … 2 (non-finite 1) scales the crown and blaze cores of `u_core`; factor 1 writes the unchanged value. — Verified 2026-12-06: 2026-12-06 run-checks guide-27c and guide-26 exit 0 (32 tests each); clues-off lit and input stills byte-identical (14/14 cmp on both runtimes)

## Phase 7: US5 — Calm visuals and a full first view (P2)

- [X] T-R03G0707-018 [US5] (agent D, in `SceneTests/BesselFountainCluesTests.swift`):
  - Reduce Motion: the shake and lock cues give `.none`, `cameraTransition` is `.cut`, the beat is held at 0;
  - Reduce Flashing: `flashBudget` and `flashPump` give `.outlinedCounter(1.0)`, and
    `GlowSetting.graph(reduceFlashing: true)` holds the flash-limit pass;
  - the reduced celebration at 60 Hz for 2 s through `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped
    (≤ 1e-9, SC-006, `PROBE bf-flash-trace`). — Verified 2026-12-06: 2026-12-06 run-check fountain-host-1 exit 0 (100 tests); PROBE bf-flash-trace reduced maxDifference=0.0
- [X] T-R03G0707-019 [P] [US5] (agent E) `SceneTests/BesselFountainFirstViewTests.swift` (write first):
  - on all 100 levels at 390 × 844 and 844 × 390, every crown's four mid-height points (the axis point on ring 0), the
    top centre of every emitter's plinth and the top centre of every pump tile project at least 22 points inside every
    edge of the interaction's first view (`PROBE first-view 200/200`, SC-008, clarification 4);
  - at a square view the interaction's camera equals `SphereFraming.authoredCamera(centre:radius:)` bit for bit;
  - reset view returns to the first view;
  - the crown element values of bf-002 at its start carry ", raise by …" with the exact words of clarification 2, a
    reached crown carries none, and `crownValue` (the tap reading) equals the R03-G07-06 text. — Verified 2026-12-06: 2026-12-06 run-check fountain-host-1 exit 0 (100 tests); PROBE first-view 200/200

## Phase 8: Views and simulator evidence

- [X] T-R03G0707-020 [P] (agent F) `Experience/BesselFountainGuideViews.swift`: `BesselFountainLevelListView` =
  `LevelListView<FountainLevelRules>`, and `BesselFountainGuideView` = `GuidePanelView` with an internal `init()`
  using the prefix "bf" (the Locksmith file's shape). — Verified 2026-12-06: 2026-12-06 guide-27c, guide-26 exit 0; PROBE guide-view cells=100 locked=99
- [X] T-R03G0707-021 (agent G) `ExperienceTests/BesselFountainGuideTests.swift`:
  - views: 100 cells with labels; a locked tap reports `locked(previous:)`; `PROBE guide-view`; announcements replace
    each other; the fallback note shows under the Lambert fallback with clues on;
  - clues: lit clue parity against `FountainShading` within 2/255 on bf-022 (crowns and slabs); clues off
    byte-identical; Reduce Motion frames 0.5 s apart identical (SC-006); the reduced glow graph equals the shared one;
    `PROBE progress-digest` equals the host's;
  - stills (with `VC_WRITE_STILLS`): the clue frames of bf-022, bf-042 and bf-081, the reduced celebration end frame
    of bf-001 and the first view of bf-082 at 390 × 844, with SHA-256 in the log. — Verified 2026-12-06: 2026-12-06 guide-27c, guide-26 exit 0; progress digest e5878a73… equals the host's; 5 guide stills
- [X] T-R03G0707-022 (lead) Simulator runs of `BesselFountainGuideTests`, `BesselFountainLookParityTests`,
  `BesselFountainLitStillTests` and `BesselFountainInputTests` on sim-27.2 (`--name guide-27`) and sim-26.5 (`--name
  guide-26`). The progress digest must equal the host's; the lit and input stills are unchanged. — Verified 2026-12-06: 2026-12-06 guide-27 (build error in a comment) and guide-27b (5 crown value mismatches, plan amendment 2) failed; fixed; guide-27c and guide-26 exit 0
- [X] T-R03G0707-023 (lead) Stills into `docs/apps/bessel-fountain/stills-guide/<runtime>/` with a SHA256SUMS file.
  Compare them with `scripts/compare_stills.py --dir docs/apps/bessel-fountain/stills-guide` (`--name
  stills-compare`, SC-005, SC-008). — Verified 2026-12-06: 2026-12-06 run-check stills-compare exit 0, worst 0/255 over 5 stills; SHA256SUMS ok on both runtimes
- [ ] T-R03G0707-024 [device] After ImplementationLock-100, on D1–D3, check Bessel Fountain:
  - the tutorial with VoiceOver;
  - Dynamic Type at the largest size in the level list;
  - crown and lid clues with Differentiate Without Color;
  - Reduce Flashing and Reduce Motion;
  - the portrait first view on the phone.

  Evidence ids follow the device campaign's manifest. Do not update D3 from iPadOS 26.5.

## Phase 9: Polish and evidence

- [X] T-R03G0707-025 Run `--name ci-local-a` and `--name ci-local-b` (`swift test --package-path
  Packages/ExperiencesRound03` with the ci-local round-three filters a and b), the VisualCore host tests (`--name
  visualcore-tests`) and the adopter chunk again if any shared file changed since T-006. Expected: the Helix, Ripple,
  Prism, Archipelago, Spires and Locksmith digests unchanged. — Verified 2026-12-06: 2026-12-06 run-checks ci-local-a (BesselFountain) and ci-local-b (Prism, Locksmith, Spires) exit 0, adopters exit 0 earlier; visualcore-tests exit 0 (87 tests); earlier games' pinned digests unchanged
- [X] T-R03G0707-026 Run `scripts/check_public_api.py` (`--name api-check`) and `scripts/check_documented_api.py`
  with its `--sources`, one folder per call (`--name api-documented`). — Verified 2026-12-06: 2026-12-06 run-checks api-check and api-documented-core/scene/experience/lift exit 0
- [X] T-R03G0707-027 Run the reference regression in two chunks (`--name reference-1`, `--name reference-2`), since
  VisualCore changed. — Verified 2026-12-06: 2026-12-06 run-checks reference-1 and reference-2 exit 0
- [X] T-R03G0707-028 Docs:
  - `Packages/VisualCore/README.md` (`SurfaceClueMark`, `CluePattern.spokenName`);
  - `docs/automatedtesting.md`;
  - the Bessel Fountain package manifest (`--write`);
  - `scripts/validate_docs.py` (`--name docs`). — Verified 2026-12-06: 2026-12-06 VisualCore README (lift row), docs/automatedtesting.md (R03-G07-07 lessons), adopters' manifests rewritten; Bessel Fountain is not yet a packaged experience (check_package_manifest knows r03-g01 … r03-g06), so it has no manifest; run-check docs exit 0
- [X] T-R03G0707-029 Run the script tests on their own (`--name script-tests`) and `scripts/validate_autocreator.py`
  (`--name autocreator`). — Verified 2026-12-06: 2026-12-06 run-checks script-tests (alone) and autocreator exit 0
- [X] T-R03G0707-030 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then update the
  README R03-G07 row and totals, seal, run `scripts/build_catalog.py --check` last (`--name catalog`), record and
  push. — Verified 2026-12-06: 2026-12-06 converge round 1 appended T-031 (done), round 2 appended nothing (copy check: case-mapping shapes only); README row and totals updated; run-check catalog exit 0 (last)

## Traceability

| Requirements | Tasks |
|---|---|
| FR-001, FR-002 (tutorial and cards) | T-007, T-008 |
| FR-003, FR-004 (opening rule, list) | T-009 … T-011, T-020 |
| FR-005 … FR-007 (sentences, hints, words) | T-012, T-013 |
| FR-008 (clues) | T-014, T-015, T-017, T-021 |
| FR-009 (crown directions) | T-016, T-019 |
| FR-010 (comfort) | T-014, T-018, T-021 |
| FR-011 (determinism, settings) | T-009, T-010, T-014 |
| FR-012 (first view, unchanged pins) | T-019, T-022, T-025 |
| Shared lift (plan L1) | T-003 … T-006, T-026 … T-028 |

Every SC-001 … SC-008 is named in the task that proves it. Coverage is 12 of 12 FRs and 8 of 8 SCs.

## Dependencies

- T-001 → T-002 → Phase 2. Agent A (T-003) comes first; T-004 installs it. H (T-005) needs A's API; T-006 installs
  it.
- B (T-008, T-011, T-013) and C (T-007, T-009, T-010, T-012) need T-002 only. D (T-014, T-018) needs A's
  `SurfaceClueMark` (T-004) and B's `FountainCrownSide`. E (T-019) needs T-016's names. F (T-017, T-020) needs D's
  `FountainClueSet` and `FountainClueUniforms`. G (T-021) needs B, D, F and T-015.
- T-016 needs T-013. T-022 and T-023 follow T-021. Phase 9 comes last.

## Parallel example

- **Round 1:** agents A, B, C and E in one message (E against the contract), while the lead writes Package.swift.
- **Round 2,** after T-004 and B's install: agents H, D and F (F against the contract).
- **Round 3,** after their installs: agent G; the lead writes `FountainShading` and the input map clause.

The lead installs, builds, runs, ticks and commits.

## Implementation strategy

1. The shared lift comes first; the three adopters' unchanged suites are the first proof.
2. Then Fountain US2 and US3 on the host.
3. Then US1.
4. Then the clues, the spoken crown directions, the comfort and the first view (US4, US5).
5. Finally, the views with the stills.

## Phase 10: Convergence

- [X] T-R03G0707-031 Record in plan.md's amendments that the solve celebration scales the crown core of `u_core` and
  the rising sheet's blaze gain `u_glow.z` (`BesselFountainShaders.setGlow(_:look:rises:celebration:)`), because
  `u_core` holds no blaze term; the code is unchanged. Per T-R03G0707-017 and plan §Celebration (partial: task text
  against source). — Verified 2026-12-06: 2026-12-06 plan amendment 7; source checked (BesselFountainShaders.setGlow line 884); clues-off lit stills byte-identical in guide-27c and guide-26
