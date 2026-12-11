# Tasks: R03-G08-07 — Phase Prism: Onboarding, progression and accessibility

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/guide.md](contracts/guide.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G08-07 --name <check> -- <command>`, with
  relative paths only and a new name for every run.
- **Commits:** commit after each task with explicit paths and no trailers; push to `origin main` after
  `scripts/prepush_scan.py` passes. The API baseline goes with the source that adds new public declarations.
- **Order:** write the tests before the code they prove. Agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns:
    - `Packages/ExperiencesRound03/Package.swift`;
    - `Scene/PrismShading.swift` and `Scene/PhasePrismInputMap.swift`; the ring value reference of
      `ExperienceTests/PhasePrismInputTests.swift` and the program count of
      `ExperienceTests/PhasePrismLookParityTests.swift` if they assert them.
      `SceneTests/PhasePrismInteractionTests.swift` is not edited;
    - the API baseline under `docs/api/`, the adopters' and Phase Prism's package manifests, the stills under
      `docs/apps/phase-prism/stills-guide/`, and the pinned digests (set after two agreeing host runs);
    - the documents, every run and every commit.
  - Agent A drafts `Packages/VisualCore/Sources/VisualCoreParameters/ClueShapeWords.swift` and
    `Packages/VisualCore/Tests/VisualCoreParametersTests/ClueShapeWordsTests.swift`.
  - Agent H drafts `Packages/ExperiencesRound03/BesselFountain/Scene/BesselFountainClues.swift` and the Harmonic
    Archipelago clue file under `Packages/ExperiencesRound03/HarmonicArchipelago/Scene/`.
  - Agent B drafts `Core/PhasePrismProgress.swift`, `Core/PhasePrismTutorial.swift` and `Core/PhasePrismFeedback.swift`.
  - Agent C drafts `CoreTests/PhasePrismProgressTests.swift`, `CoreTests/PhasePrismTutorialTests.swift`,
    `CoreTests/PhasePrismFeedbackTests.swift` and `CoreTests/Fixtures/progress-fixtures.json`.
  - Agent D drafts `Scene/PhasePrismClues.swift` and `SceneTests/PhasePrismCluesTests.swift`.
  - Agent E drafts `SceneTests/PhasePrismFirstViewTests.swift`.
  - Agent F drafts `Experience/PhasePrismShaders.swift`, `Experience/PhasePrismLitDrawing.swift` and
    `Experience/PhasePrismGuideViews.swift`.
  - Agent G drafts `ExperienceTests/PhasePrismGuideTests.swift`.
  - Agents draft in `scratchpad/g0807/<letter>/`. They never build, run tests or commit.
- **Fixtures and seeds:** the R03-G08-03 curriculum (its manifest seed `5048505249534d31`, unchanged) and fixed JSON
  fixtures. The models read no random source, so there is no other seed. The still levels are pp-021 (at a setting
  that lights its trap), pp-061 (two packets, at its start) and pp-082 (three packets, dim rings, at its start); the
  portrait still is pp-082 at 390 × 844; the celebration still pp-001 at its target.
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks. No placeholder levels and no
  open-ended generation runs.
- **Paths:** `Core`, `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/PhasePrism/` unless a full path is given.

## Phase 1: Setup

- [X] T-R03G0807-001 Baseline: ExperiencesRound03, VisualCore and VisualCoreRendering are at R03-G08-06's last package
  commit (75214de73, whose closing checks exit 0). There is no rerun on an unchanged commit. Re-read the R03-G07-07
  lessons (variants keep base programs byte-identical; the darkening sits after the class cap; a lifted helper adopted
  at the call site keeps names unchanged; the tap reading and element value stay, the new clause goes where no sealed
  test reads it). Expected: `git diff --quiet 75214de73..HEAD -- Packages` exits 0 (`--name baseline`). — Verified 2026-12-11: run-check baseline exit 0 (git diff --quiet 75214de73..HEAD -- Packages)
- [X] T-R03G0807-002 (lead) `Packages/ExperiencesRound03/Package.swift`: PhasePrismCore gains
  `.product(name: "VisualCoreScenes", package: visualCore)` if the tutorial event type needs it (as BesselFountainCore
  did); PhasePrismScene and its tests gain `VisualCoreExperience` and `VisualCoreSimulation` where missing;
  PhasePrismExperience and its tests the same; PhasePrismCoreTests gains `resources: [.copy("Fixtures")]`. Expected:
  `swift build --build-tests --package-path Packages/ExperiencesRound03` on the host (`--name host-build`). — Verified 2026-12-11: run-check host-build exit 0 (Scene, Experience and tests gain VisualCoreExperience and VisualCoreSimulation; CoreTests gains Fixtures; Core needs no new product, amendment A4)

## Phase 2: Foundational (shared VisualCore lift N1)

- [X] T-R03G0807-003 [P] (agent A) `ClueShapeWords.swift` and `ClueShapeWordsTests.swift` per contract §N1 and
  research D2, with `///` docs (range, cost, determinism): `ClueShape.spokenName` is "circle", "square", "triangle",
  "diamond", "hexagon", "plus", "ring", "star" for raw values 0 … 7, eight distinct non-empty words;
  `SurfaceClueMark(shape:pattern:)` has name `shape.spokenName + ", " + pattern.spokenName` and equals
  `SurfaceClueMark(shape:pattern:name:)` with that name, for all 32 pairs. — Verified 2026-12-11: agent A draft installed; lead retested in lift-host
- [X] T-R03G0807-004 (lead) Install A; run `--name lift-host` (`swift test --package-path Packages/VisualCore
  --filter "SurfaceClueMark|ClueShapeWords"`); update the API baseline (`scripts/check_public_api.py --update`) and run
  `scripts/check_documented_api.py` on the file (`--name api-baseline`). — Verified 2026-12-11: run-check lift-host exit 0 (6 tests); api-baseline exit 0 after --update; api-documented-lift exit 0
- [X] T-R03G0807-005 [P] (agent H) Bessel Fountain: `FountainClueSet.mark(_:)` returns
  `SurfaceClueMark(shape:pattern:)` (its switch over shape words removed); Harmonic Archipelago: its bridge marks use
  `SurfaceClueMark(shape:pattern:)` and `bridgeShapeNames` is removed or derived from `spokenName`. No name text, case,
  sentence or pinned digest changes. — Verified 2026-12-11: agent H drafts installed (Fountain mark, Archipelago bridge and storm marks through SurfaceClueMark(shape:pattern:)); retested in adopters
- [X] T-R03G0807-006 (lead) Install H; run `--name adopters` (`swift test --package-path Packages/ExperiencesRound03
  --filter "BesselFountain|HarmonicArchipelago"`): every clue, look and guide suite unchanged, every PROBE unchanged;
  rewrite the two adopters' package manifests (`scripts/check_package_manifest.py --experience
  r03-g04.harmonic-archipelago --write` and `r03-g07.bessel-fountain`; analyze amendment A2) and run the copy detector
  over the clue files (no shape-word table left in a game module). — Verified 2026-12-11: run-check adopters exit 0 (665 tests in 4 bundles, no failure); r03-g04 and r03-g07 package manifests rewritten; no shape-word table left in the two clue files

## Phase 3: US1 — Learn by playing (P1)

**Goal**: the four-step tutorial and the idea cards. **Independent test**: a scripted action list for pp-001 and
pp-002 drives the instruction sequence.

- [X] T-R03G0807-007 [P] [US1] (agent C) `CoreTests/PhasePrismTutorialTests.swift` (write first):
  - the contract id is `phase-prism-basics`, with steps `turn`, `check`, `back` and `free` and the US1 texts;
  - a transcript on pp-001 (an accepted chamber turn, a refused harmonic turn (`harmonicLocked`: its packet allows one
    harmonic; pp-001 has no fixed chamber), undo, a commit solving pp-001), then pp-002 (its solve) and acknowledge
    shows each instruction once and ends finished;
  - refusals, undo, redo, restart and commit advance nothing (SC-001);
  - `restore(step:)` works for 0 … 4, below 0 gives step 0 and above 4 finished;
  - instructions appear only on pp-001 and pp-002, and only when enabled;
  - the 8 card levels give their catalog note once, and the `beads` and `turnBack` levels have no card. — Verified 2026-12-11: run-check prism-host-1 (all Prism host suites pass but the 6 then unpinned digests) and core-host-pinned exit 0 (25 tests)
- [X] T-R03G0807-008 [P] [US1] (agent B) `Core/PhasePrismTutorial.swift` per contract and research D7 (card notes
  through `PrismProgress.cardNotes(catalogNotes:)` over the curriculum). — Verified 2026-12-11: run-check prism-host-1 (all Prism host suites pass but the 6 then unpinned digests) and core-host-pinned exit 0 (25 tests)

## Phase 4: US2 — Choose a level (P1)

**Goal**: Prism's progress rules and list. **Independent test**: solve sequences against the rule.

- [X] T-R03G0807-009 [P] [US2] (agent C) `CoreTests/Fixtures/progress-fixtures.json` (schema 1, the Fountain form):
  - 6 solve sequences with their expected open sets (fresh; chain 1 … 5; 10 of band 1 skipping pp-020; all 100; a
    band-4 skip; unaided marks);
  - 6 valid progresses with their digests, which the lead fills in after two agreeing host runs;
  - 5 malformed inputs: `schema(2)`, `unknownLevel("pp-101")`, `duplicate`, `unaidedNotSolved` and `tutorialStep(5)`. — Verified 2026-12-11: run-check prism-host-1 (all Prism host suites pass but the 6 then unpinned digests) and core-host-pinned exit 0 (25 tests)
- [X] T-R03G0807-010 [P] [US2] (agent C) `CoreTests/PhasePrismProgressTests.swift` (write first):
  - the rule over every prefix (SC-002);
  - the `PrismLevelRules` values ("pp-", 100, 20, 10, 4, the cards pp-021 pp-022 pp-041 pp-042 pp-061 pp-062 pp-081
    pp-082, "r3-g08.progress", "Every crystal shines"), with the cards checked against the curriculum ideas;
  - `PROBE progress-digest <hex>`, the 6 digests and the 5 refusals (SC-007);
  - the list labels ("Level 23, band 2, solved, unaided"). — Verified 2026-12-11: run-check prism-host-1 (all Prism host suites pass but the 6 then unpinned digests) and core-host-pinned exit 0 (25 tests)
- [X] T-R03G0807-011 [P] [US2] (agent B) `Core/PhasePrismProgress.swift`: `PrismLevelRules`, `PrismProgress` and
  `PrismLevelList` per research D3. — Verified 2026-12-11: run-check prism-host-1 (all Prism host suites pass but the 6 then unpinned digests) and core-host-pinned exit 0 (25 tests)

## Phase 5: US3 — Understand what happened (P1)

**Goal**: ring shortfalls, status sentences and hints. **Independent test**: one state per outcome, and hints on all
100 levels.

- [X] T-R03G0807-012 [P] [US3] (agent C) `CoreTests/PhasePrismFeedbackTests.swift` (write first):
  - `PrismRingShortfall`: on every curriculum level at its start and target, 0 exactly when the judgement passes the
    ring, else 4^k − n > 0; nil for a ring index outside the level;
  - one sentence per state from constructed states (SC-003) with the exact US3 texts: pp-001 at its catalog contrast
    (`beadDim:0,2,0,8/16`, one turn past the target) gives the dim-bead sentence with 8 of 16; the lit-trap sentence;
    out of moves (the shared text, taking precedence); impossible; solved; an open play gives nil;
  - hint levels 1 … 3 on pp-001, pp-041 and pp-081 name the witness's first-move variable, that move (forward or
    back), and that variable's target with its step count, in the exact words of clarification 3;
  - on all 100 levels from their start, making the level-2 hint's turn and asking again, repeatedly, then checking,
    solves the level within its budget, and each level-3 hint equals the witness target of its variable (SC-004,
    `PROBE hint-solves 100/100`, `PROBE hint-targets 100/100`);
  - the ready, not-enough-moves, solved, impossible, undecided and unsolvable sentences;
  - a hint never names a fixed chamber or a one-harmonic packet and never changes the fingerprint or the move count. — Verified 2026-12-11: run-check prism-host-1 (all Prism host suites pass but the 6 then unpinned digests) and core-host-pinned exit 0 (25 tests)
- [X] T-R03G0807-013 [P] [US3] (agent B) `Core/PhasePrismFeedback.swift` per contract and research D5, D6:
  `PrismRingShortfall`, `PrismHint`, `PrismGuideFeedback` (the dispatch through `GuideHintRoute`). — Verified 2026-12-11: run-check prism-host-1 (all Prism host suites pass but the 6 then unpinned digests) and core-host-pinned exit 0 (25 tests)

## Phase 6: US4 — Play without colour (P1)

**Goal**: packet and state clues in the lit path, the fallback notice and the spoken ring shortfalls. **Independent
test**: the CPU twin and the greyscale stills.

- [X] T-R03G0807-014 [P] [US4] (agent D) `SceneTests/PhasePrismCluesTests.swift` (write first) and
  `Scene/PhasePrismClues.swift` per contract §Scene and research D4, D8:
  - `PrismClueSet.mark` gives circle solid, triangle stripes and square dots for packets 1 … 3, diamond solid and
    diamond stripes for a full and a dim ring, plus dots and plus crosshatch for a dark and a lit cage, as
    `SurfaceClueMark(shape:pattern:)`s; the seven are pairwise distinct; `packetCell` 0.10, `ringCell` 0.06,
    `cageCell` 0.05, `antialias` 0.08, `darkening` 0.45;
  - on pp-021, pp-061 and pp-082 at their start and target settings, two clued parts carry equal marks exactly when they
    are the same kind in the same state; every ring kind equals the record's `full` flag and every cage kind its `lit`
    flag (`PROBE pp-clue-states`);
  - `PrismComfortMapping.refusalCue`: shakeDial → shake, lockDial → lock, flashBudget → flashBudget, none → none;
  - the fallback notice is `GuideSentences.marksNeedRenderer("Crystal")` ("Crystal marks need the full renderer.")
    only with clues on and the fallback active;
  - `settingsLeavePlayAndProgressUnchanged`: on pp-001, pp-041 and pp-081 every `GuideSettings` resolution with every
    system flag leaves the play fingerprint, move count, status and progress bytes unchanged (FR-011). — Verified 2026-12-11: run-check prism-host-1, PhasePrismCluesTests pass; PROBE pp-clue-states pairs=900, pp-settings-sweep reads=216
- [X] T-R03G0807-015 (lead) `Scene/PrismShading.swift`: `clueCoverage(kind:position:normal:)` (0 for a nil kind;
  `SurfaceClue.coverage` with the kind's mark, cell and `antialias` otherwise) and a `clueCoverage:` parameter of
  `linear` and `color` (default 0) darkening the linear colour by 1 − 0.45 · coverage after the class cap, before the
  fit and encode. Coverage 0 equals the existing result bit for bit, and the look digest is unchanged (`--name
  scene-host`, the Prism look and look probe tests). — Verified 2026-12-11: run-check prism-host-1, Look and LookProbe suites pass, look digest 3c5f3918… unchanged
- [X] T-R03G0807-016 [US4] (lead) `Scene/PhasePrismInputMap.swift`: `ringShortfall(_:level:setting:)` ("short by m of
  4^k" / "") and `ringHint(_:level:setting:)` ("Short by m of 4^k." / nil), with an internal readouts overload, passed
  as the ring elements' `hint:`; `ringValue`, `ringReading`, element values, labels, dial values, cage readings,
  actions and key table unchanged (the R03-G08-06 interaction suite requires each element value to be contained in
  `ringValue`; analyze amendment A1). The R03-G08-06 interaction suite runs unedited and its pinned interaction digest
  stays (`--name scene-host`). T-019 asserts the exact hints. — Verified 2026-12-11: run-check prism-host-1, R03-G08-06 interaction suite unedited and green, PROBE interaction-digest 84f45f7d…; hints asserted in PhasePrismFirstViewTests
- [X] T-R03G0807-017 [P] [US4] (agent F) `Experience/PhasePrismShaders.swift` and
  `Experience/PhasePrismLitDrawing.swift` per research D9:
  - program classes `cagesClueProgram` 11, `sourcesClueProgram` 12, `ringsClueProgram` 13, `lightsClueProgram` 14
    (`#define PRISM_CLUE`), `cagesClueHighlightProgram` 15, `sourcesClueHighlightProgram` 16 and
    `ringsClueHighlightProgram` 17 (with `PRISM_HIGHLIGHT`), added to the program order; under `PRISM_CLUE` only:
    `#include "vc/clue3d.glsl"`, `u_clueOn`, `u_clueCell`, `u_clueShape`, `u_cluePattern` and the darkening of the
    linear colour by 1 − 0.45 · `vc_clueSurface(…, 0.08)` after the class cap, before the fit and encode;
  - classes 0 … 10 unchanged after preprocessing (the R03-G08-05 and R03-G08-06 stills byte-identical);
  - `setClues(_ on:)` moves the clued parts into their clue class (or highlight clue class) and writes
    `SurfaceClueUniforms` per clued draw with the part's mark and cell; `setCelebration(factor:)` clamped to 1 … 2
    (non-finite 1) scales the light glow; factor 1 writes the unchanged value. — Verified 2026-12-11: guide-27 (comment build error) failed; fixed; guide-27c and guide-26 exit 0: clue parity within 2/255, clue classes 11–17 drawn, LookParity green with the one I1 edit

## Phase 7: US5 — Calm visuals and a full first view (P2)

- [X] T-R03G0807-018 [US5] (agent D, in `SceneTests/PhasePrismCluesTests.swift`):
  - Reduce Motion: the shake and lock cues give `.none`, `cameraTransition` is `.cut`, the beat is held at 0;
  - Reduce Flashing: `flashBudget` gives `.outlinedCounter(1.0)`, the lock cue keeps its 0.25 s wobble without a
    luminance change, and `GlowSetting.graph(reduceFlashing: true)` holds the flash-limit pass;
  - the reduced celebration at 60 Hz for 2 s through `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped
    (≤ 1e-9, SC-006, `PROBE pp-flash-trace`). — Verified 2026-12-11: run-check prism-host-1; PROBE pp-flash-trace reduced maxDifference=0.0
- [X] T-R03G0807-019 [P] [US5] (agent E) `SceneTests/PhasePrismFirstViewTests.swift` (write first):
  - on all 100 levels at 390 × 844 and 844 × 390, every chamber, source, ring and cage centre projects at least 22
    points inside every edge of the interaction's first view (`PROBE first-view 200/200`, SC-008, clarification 4);
  - at a square view the interaction's camera equals `SphereFraming.authoredCamera(centre:radius:aspect:)` bit for bit;
  - reset view returns to the first view;
  - the ring element of pp-001 at its catalog contrast setting has the hint "Short by 8 of 16.", a full ring has none,
    and the element value and `ringValue` (the tap reading) equal the R03-G08-06 text. — Verified 2026-12-11: run-check prism-host-1; PROBE first-view 200/200; ring hints asserted

## Phase 8: Views and simulator evidence

- [X] T-R03G0807-020 [P] (agent F) `Experience/PhasePrismGuideViews.swift`: `PhasePrismLevelListView` =
  `LevelListView<PrismLevelRules>`, and `PhasePrismGuideView` = `GuidePanelView` with an internal `init()` using the
  prefix "pp" (the Fountain file's shape). — Verified 2026-12-11: guide-27c and guide-26 exit 0, PROBE guide-view cells=100 locked=99
- [X] T-R03G0807-021 (agent G) `ExperienceTests/PhasePrismGuideTests.swift`:
  - views: 100 cells with labels; a locked tap reports `locked(previous:)`; `PROBE guide-view`; announcements replace
    each other; the fallback note shows under the fallback with clues on;
  - clues: lit clue parity against `PrismShading` within 2/255 on pp-021 (cages, sources, rings, lights); clues off
    byte-identical; Reduce Motion frames 0.5 s apart identical (SC-006); the reduced glow graph equals the shared one;
    `PROBE progress-digest` equals the host's;
  - stills (with `VC_WRITE_STILLS`): the clue frames of pp-021, pp-061 and pp-082, the reduced celebration end frame of
    pp-001 and the first view of pp-082 at 390 × 844, with SHA-256 in the log. — Verified 2026-12-11: guide-27c and guide-26 exit 0 (32 tests in 4 suites each); progress digest 2ba4d16f… equals the host's
- [X] T-R03G0807-022 (lead) Simulator runs of `PhasePrismGuideTests`, `PhasePrismLookParityTests`,
  `PhasePrismLitStillTests` and `PhasePrismInputTests` on sim-27.2 (`--name guide-27`) and sim-26.5 (`--name
  guide-26`). The progress digest must equal the host's; the lit and input stills are unchanged. — Verified 2026-12-11: guide-27 failed (string concatenation in a test comment); guide-27c and guide-26 exit 0; 14 of 14 lit and input stills re-rendered byte-equal on both runtimes
- [X] T-R03G0807-023 (lead) Stills into `docs/apps/phase-prism/stills-guide/<runtime>/` with a SHA256SUMS file. Compare
  them with `scripts/compare_stills.py --dir docs/apps/phase-prism/stills-guide` (`--name stills-compare`, SC-005,
  SC-008). — Verified 2026-12-11: run-check stills-compare exit 0, worst 0/255 over 5 stills; SHA256SUMS ok on both runtimes
- [ ] T-R03G0807-024 [device] After ImplementationLock-100, on D1–D3, check Phase Prism:
  - the tutorial with VoiceOver;
  - Dynamic Type at the largest size in the level list;
  - packet, ring and cage clues with Differentiate Without Color;
  - Reduce Flashing and Reduce Motion;
  - the portrait first view on the phone.

  Evidence ids follow the device campaign's manifest. Do not update D3 from iPadOS 26.5.

## Phase 9: Polish and evidence

- [X] T-R03G0807-025 Run `--name ci-local-a` and `--name ci-local-b` (`swift test --package-path
  Packages/ExperiencesRound03` with the ci-local round-three filters a and b), the VisualCore host tests (`--name
  visualcore-tests`) and the adopter chunk again if any shared file changed since T-006. Expected: the Helix, Ripple,
  Prism Symphony, Archipelago, Spires, Locksmith and Fountain digests unchanged. — Verified 2026-12-11: run-checks ci-local-a, ci-local-b (16 bundles, no failure) and visualcore-tests exit 0; no shared file changed since adopters; every pinned digest suite green
- [X] T-R03G0807-026 Run `scripts/check_public_api.py` (`--name api-check`) and `scripts/check_documented_api.py` with
  its `--sources`, one folder per call (`--name api-documented-<folder>`). — Verified 2026-12-11: run-checks api-check and api-documented-{visualcoreparameters,core,scene,experience-2,besselfountain-scene,harmonicarchipelago-scene} exit 0
- [X] T-R03G0807-027 Run the reference regression in two chunks (`--name reference-1`, `--name reference-2`), since
  VisualCore changed. — Verified 2026-12-11: run-checks reference-1 and reference-2 exit 0 (seven steps)
- [X] T-R03G0807-028 Docs:
  - `Packages/VisualCore/README.md` (`ClueShape.spokenName`, `SurfaceClueMark(shape:pattern:)`);
  - `docs/automatedtesting.md`;
  - no Phase Prism package manifest: r03-g08 is not yet a packaged experience (it joins at R03-G08-10; amendment A2);
  - `scripts/validate_docs.py` (`--name docs`). — Verified 2026-12-11: VisualCore README and docs/automatedtesting.md updated; no Phase Prism manifest (A2); run-check docs exit 0
- [X] T-R03G0807-029 Run the script tests on their own (`--name script-tests`) and `scripts/validate_autocreator.py`
  (`--name autocreator`). — Verified 2026-12-11: run-checks script-tests (alone) and autocreator exit 0
- [X] T-R03G0807-030 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then update the README
  R03-G08 row and totals, seal, run `scripts/build_catalog.py --check` last (`--name catalog`), record and push. — Verified 2026-12-11: converge round 1 appended nothing; README row and totals updated; run-check catalog exit 0 last; sealed (27 passing, 2 failed attempts kept)

## Traceability

| Requirements | Tasks |
|---|---|
| FR-001, FR-002 (tutorial and cards) | T-007, T-008 |
| FR-003, FR-004 (opening rule, list) | T-009 … T-011, T-020 |
| FR-005 … FR-007 (sentences, hints, words) | T-012, T-013 |
| FR-008 (clues) | T-014, T-015, T-017, T-021 |
| FR-009 (ring shortfalls) | T-016, T-019 |
| FR-010 (comfort) | T-014, T-018, T-021 |
| FR-011 (determinism, settings) | T-009, T-010, T-014 |
| FR-012 (first view, unchanged pins) | T-019, T-022, T-025 |
| Shared lift (plan N1) | T-003 … T-006, T-026 … T-028 |

Every SC-001 … SC-008 is named in the task that proves it. Coverage is 12 of 12 FRs and 8 of 8 SCs.

## Dependencies

- T-001 → T-002 → Phase 2. Agent A (T-003) comes first; T-004 installs it. H (T-005) needs A's API; T-006 installs it.
- B (T-008, T-011, T-013) and C (T-007, T-009, T-010, T-012) need T-002 only. D (T-014, T-018) needs N1 (T-004) and
  B's `PrismRingShortfall`. E (T-019) needs T-016's names. F (T-017, T-020) needs D's `PrismClueSet`. G (T-021) needs
  B, D, F and T-015.
- T-016 needs T-013. T-022 and T-023 follow T-021. Phase 9 comes last.

## Parallel example

- **Round 1:** agents A, B, C and E in one message (E against the contract), while the lead writes Package.swift.
- **Round 2,** after T-004 and B's install: agents H, D and F (F against the contract).
- **Round 3,** after their installs: agent G; the lead writes `PrismShading` and the input map clause.

The lead installs, builds, runs, ticks and commits.

## Implementation strategy

1. The shared lift comes first; the two adopters' unchanged suites are the first proof.
2. Then Prism US2 and US3 on the host.
3. Then US1.
4. Then the clues, the spoken ring shortfalls, the comfort and the first view (US4, US5).
5. Finally, the views with the stills.
