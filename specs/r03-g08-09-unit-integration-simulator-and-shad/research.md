# Research: R03-G08-09 — Phase Prism: Unit, integration, simulator and shader regression

**Date**: 2026-12-11 · **Spec**: [spec.md](spec.md) · **Plan**: [plan.md](plan.md)

## §0 Public APIs checked in code (read-only, 2026-12-11)

Paths without a prefix are under `Packages/ExperiencesRound03/PhasePrism/`.

- `PhasePrismSolver.solve(_:start:budget:)` (typed throws `PrismSolverError`) → `PrismSolverResult`
  `solved(PrismWitness)`, `trivial(PrismWitness)`, `unsolvable(work:certificate:)`, `undecided(work:)`;
  `defaultBudget` 4,000,000, `maxBudget` 100,000,000, `certificateLimit` 65,536. The solver does not read the
  level's move budget (only the work budget is range-checked). `PrismWitness` (target `PrismSetting`, moves
  `[PrismMove]`, changedVariables, solutionCount, work, contrast, certificate, contradictsFlag; `moveCount`,
  `isUnique` = solutionCount == 1) with a public memberwise initializer. `PrismMove` (variable `PrismVariable`
  `.chamber(i)` or `.harmonic(packet:)`, direction ±1). `PrismSetting` (phases, harmonics).
- `PrismCurriculum.load()` (typed throws `PrismCurriculumError`; 100 `PrismCurriculumEntry`: index, band, level,
  target, moves, moveCount, changedVariables, solutionCount, contrast, idea, note, palette, variety), `digest`,
  `init(id:seed:entries:rejections:)`; the R03-G08-03 pin
  `eff1263751797ad1d46ef0b802ba9da458e011befcf5c16555fbcd3b2b8d6279` (`PhasePrismCurriculumTests.pinnedDigest`).
  The level's `budget` (1 … 60) counts moves: pp-001 budget 5, 1 move; pp-037 budget 7, 4 moves; pp-100 budget 9,
  7 moves over 4 changed variables (3 packets, 6 chambers, 5 traps). Every entry has solutionCount 1. Palettes in
  use: amethyst, citrine, opal, quartz, sapphire.
- `PhasePrismReplay.actions(for:)` (move i as `.phase(chamber:direction:tick: i + 1)` or
  `.harmonic(packet:direction:tick: i + 1)`, then `.commit(tick: n + 1)`), `verify(_:witness:)`, `digest(_:actions:)`.
- `PhasePrismPlay(level:)` (`lastTick` 0), `apply(_:)` → `Result<PrismPlayState, PrismRejection>`; actions `phase`,
  `harmonic`, `undo`, `redo`, `restart`, `commit`; `PrismRejectReason` in validation order levelEnded, staleTick,
  unknownControl, badDirection, fixedChamber, harmonicLocked, budgetExhausted, nothingToUndo, nothingToRedo;
  `PrismOutcome` open, failedCommit(judgement), solved, impossible; `PrismPlayState` (setting, moves, lastTick,
  outcome). An undo restores the snapshot before the last accepted dial step, restart or redo (a commit is not
  undoable on its own).
- `PhasePrismExperienceCore` (Scene, on the shared `PuzzleExperienceCore`; `Game` = `PhasePrismGame`, a
  `PuzzleSessionGame`): 13 `actionIDs` (`prism.phase`, `prism.harmonic`, `play.undo|redo|restart|commit`,
  `level.open`, `hint.next`, `watch.start|step|stop`, `settings.tutorial|clues`), `qualityTiers` 4,
  `setQualityTier(_:)` (clamped, not digested), `digestDomain` `r03-g08.phase-prism.v2`, `firstLevelID` pp-001;
  `prepare(seed:)`, `play`, `playState`, `levelID` from the shared core. Codes prefix `r03-g08` (`PrismCodes`);
  `PhasePrismSave` = `PuzzleSave<PhasePrismGame>`; `PrismWatching`.
- `PrismLookTable.standard` (tiers 0 … 3), `PrismPartClass` metal 0, chamber 1, pointer 2, source 3, bead 4,
  ringFull 5, ringDim 6, cageLit 7, backdrop 8; the CPU twin `PrismShading` (`color(class:…)`, `linear`, `shimmer`,
  `backdrop`, `partClass(kind:code:states:)`); `PrismPalette` (five cases).
- `PhasePrismShaders` (internal; tests use `@testable import`): `vertex` / `vertexName` (`phase-prism-lit.vert`),
  `backdropVertex` / `backdropVertexName` (`phase-prism-backdrop.vert`), `fragment(program:)`, `backdropFragment`
  (`phase-prism-backdrop.frag`), `fragmentName(program:)` for programs 0 … 17 (0 frame, 1 cages, 2 chambers,
  3 sources, 4 rings, 5 lights, 6 backdrop, 7 … 10 highlight cages, chambers, sources, rings, 11 … 14 clue cages,
  sources, rings, lights, 15 … 17 clue-highlight cages, sources, rings), `programOrder` (18 classes),
  `expanded(_:named:)`, `programSource(classIndex:)`; the fragment header includes `vc/lighting.glsl`,
  `vc/surface.glsl`, `vc/glass.glsl`, `vc/wave.glsl`, `vc/code.glsl`, `vc/radial.glsl`, `vc/fit.glsl` and
  `vc/color.glsl`; highlight variants add `vc/highlight.glsl` and `vc/saturate.glsl`, clue variants `vc/clue3d.glsl`.
- `PhasePrismLitDrawing` (`init(level:setting:look:palette:reduceFlashing:) throws`, `update(setting:)`,
  `setLook`, `setBeat`, `setReduceMotion`, `setReduceFlashing`, `setHighlight(_:gain:)`, `setClues`,
  `setCelebration(factor:)`, `releaseGPU()`, `codeReason`, `sceneReason`, `camera`, `look`, `beat`; internal
  `cluesOn`, `celebrationFactor` (default 1), `highlighted`; `gpuParts` and `fallbackReason` through its lit lifecycle)
  and `PhasePrismGeometryDrawing` (`init(snapshot:)`, `gpuParts`, `failureReason`, `releaseGPU()`);
  `PhasePrismSceneCompiler.compile(_:setting:tier:)`.
- `PhasePrismInputView` (a `SceneInteractionView<PhasePrismInteraction>`; adjustable element per chamber i and per
  source 100 + p, static element per ring 1000 + r and per trap cage 2000 + t); `PhasePrismGuideView` =
  `GuidePanelView`; `PhasePrismInteraction.rejected(_:action:…)` (Scene/PhasePrismInputMap.swift);
  `PrismGuideFeedback.sentence(for:level:)`; `PrismTutorial.instruction(progress:levelID:enabled:)`.
- Test helpers already in the Experience test target: `PhasePrismLitStillTests` (`entry(_:in:)`, `palette(_:)`,
  `look(_:)`, `drawing(_:setting:tier:…)`, `stillIDs` pp-001 … pp-081), `PhasePrismInputTests` (`viewport`
  390 × 844, `PrismOutputLog` = `SceneOutputLog<PrismInteractionOutput>`, `makeView`), `PhasePrismGuideTests`
  (`PrismGuideLog`).
- Shared pieces (all found declared, 2026-12-11): VisualCoreExperience `RegressionFailure`, `RegressionCheck`
  (`catalogItem`, `digestPart`, `catalog`, `entry`, `replay<…, Rejection: Error>`), `GoldenFrame`, `GoldenFrameSet`;
  VisualCoreTestSupport `RegressionFixtures`, `GoldenManifest`, `GoldenFrameSuite`, `ShaderSourcePins`,
  `SessionTranscript`, `SessionCheckpoint`, `ParityGrid`, `FootprintCycles` (`isolatedKey(game:)`,
  `recordMessages`), `CoreDriver` (`witnessRun`), `RegressionExpect` (`band`, `digestAlterationProblems`),
  `TierChecks`, `RegressionCurriculum`, `PuzzleSaveAlteration`, `PuzzleSessionScript` (`staleAndLocked`,
  `saveRestoreWatch`), `PuzzleSessionHosting`, `PuzzleSessionTestHosting`; VisualCoreRendering `GoldenFrameRender`,
  `ParityScene`, `ParityRun`, `StillProbe`, `RenderMemoryCycle`, `PuzzleMemoryCycles`, `ProcessMemory`; scripts
  `Settings.for_game` (`scripts/experience_regression.py`) and `GameRegressionScriptCase` (`scripts/test_scripts.py`).
- Package graph today: `PhasePrismCore` → VisualCoreMath, VisualCoreSimulation only; the Core, Scene and Experience
  test targets already have VisualCoreTestSupport and VisualCoreExperience; only the Core and Scene test targets have
  a `Fixtures` resource folder.

## Decisions behind the five clarify answers

1. **Golden set** (D4): mirror Bessel Fountain's set on the five committed lit-still levels; 21 frames keep the
   simulator run short and cover every band and tier plus the hero.
2. **Alteration detection** (D2, D5): a pure checker on the shared `RegressionCheck` on in-memory copies, because
   mutating files in a shared tree is unsafe; expanded shader pins, because an unexpanded pin misses include edits.
3. **Integration session** (D6): the shared 12-checkpoint script on pp-001, the smallest level (one chamber, one
   move), so every checkpoint is one readable step and the transcript is stable.
4. **Shared pieces** (D11): reuse unchanged and lift only what an eighth game would copy (owner ruling
   2026-12-03); the decision waits on the read-only copy check.
5. **Memory** (D8): growth relative to cycle 1 in an isolated process, because the footprint is process-wide and
   simulator noise makes an absolute bound meaningless; GPU part counts are exact and always checked.

## D1 Parity bound

- **Decision:** 2/255 per 8-bit channel, the R03-G08-05 bound in code (`PhasePrismLookParityTests`).
- **Alternatives:** 0/255 (tighter than the accepted bound; would fail on a future runtime).

## D2 Alteration kinds and where each is caught

| Kind | Caught by | Named part |
|---|---|---|
| level layout (one trap removed: 2 solving settings; fallback in T-015) | `PrismRegression.check` (host) | `unique` |
| budget (pp-037 7 → 3, counterexample 2) | same | `budget`, `witness` |
| witness target (one chamber's phase changed) | same | `target`, `witness` |
| witness moves (one move's direction flipped) | same | `moves`, `witness` |
| curriculum digest | same, level `catalog` | `digest` |
| save byte, kept solution | R03-G08-08 checked restore (Scene host) via `PuzzleSaveAlteration` | the refusal |
| golden frame | `GoldenManifest.alterationProblems` (simulator) | frame key |
| shader source | `ShaderSourcePins.check` on 20 expanded sources (simulator) | shader name |

Each host alteration test expects the named failure present and no failure of any other level. The exact second part
of the layout kind (`fewest` may join `unique` when the second solution is nearer) is settled at implement from the
first run and recorded; the test asserts the parts the run names, never a superset chosen in advance.

- **Measured (implement, 2026-12-11):** the first run chose pp-021, the first entry in index order whose trap 0
  removal admits a second solving setting (no fallback needed), and named `fewest`, `moves`, `target` and `unique`;
  `PhasePrismRegressionTests.pinnedLayout` pins exactly these. A stored `moveCount` other than the move list's length
  (pp-001 1 → 2) names `fewest` and `witness`: the re-solve's fewest count 1 differs from the stored 2, as the
  data-model's `fewest` rule says.

## D3 Witness replay

- **Decision:** `RegressionCheck.replay` with Phase Prism's closures: a fresh `PhasePrismPlay(level:)`, the actions
  of `PhasePrismReplay.actions(for:)` built from a witness of the stored target and moves (`PrismWitness(target:
  moves: changedVariables: solutionCount: work: 0, contrast:, certificate: nil, contradictsFlag: false)`) passed as
  the moves with `action` returning each action unchanged and `commit` returning the witness's own commit (the play
  checks ticks only for monotonicity; a fresh play refuses tick 0). The outcome must be `solved`, `moves` must equal
  `moveCount` and the setting the stored target. A stored move count other than the move list's length is `witness`.
  A level marked `certifiedImpossible` (none of the 100) commits to `impossible`, so its replay fails `witness`.
  The experience-core replay (`prism.phase`, `prism.harmonic`, `play.commit`) runs in the Scene test through
  `CoreDriver.witnessRun`.
- **Alternatives:** setting the target directly (would leave the stored moves, which the hint ladder and watching
  use, unreplayed); the shared replay's ticks 0 … n (refused by the play as `staleTick`).

## D4 Golden set (clarification 1)

- **Decision:** `PrismGolden.frames = GoldenFrameSet.frames(levels: [pp-001, pp-021, pp-041, pp-061, pp-081],
  tiers: 4, heroLevel: pp-100, tick: 0, size: 256)`: 21 frames at the stored targets, the R03-G08-05 framing of
  `PhasePrismLitStillTests` (the same five levels as the committed `stills-lit`), beat 0, clues off, no highlight,
  no celebration call, no glow pass.
- **Why:** the same levels as the existing lit stills, the existing shared builder, short runs; pp-100 is the hero
  with every ring full at its target (counterexample 1).
- **Rejected:** every level (2,100 frames, slow); the glow graph (shared post-process pinned by its own tests); a
  later beat (shimmer and pulse are covered by the parity grids at fixed beats).

## D5 Manifest, the 20 shader pins and regeneration

- **Decision:** the shared `GoldenManifest.checkOrWrite`, written only with `VC_WRITE_GOLDENS=1` to the source
  fixture, then the test fails on purpose. The 20 pins: `vertex` (the part vertex stage), `backdrop-vertex`, then the
  18 fragment programs 0 … 17 by `fragmentName(program:)` (program 6 is `backdropFragment`, the others
  `fragment(program:)`), each expanded with `PhasePrismShaders.expanded(_:named:)` exactly as
  `programSource(classIndex:)` compiles it, through `GoldenFrameSuite.shaderSources` and `ShaderSourcePins.check`.
  Pins start as `RECORD` and are filled from the iOS 27.2 run's `PROBE shader-digest` lines.
- **Why (clarification 2):** an unexpanded pin would let a shared include edit pass unnamed; counterexample 1 (the
  rings program, `phase-prism-rings.frag`) is the alteration test's edited source.

## D6 Session (clarification 3)

- **Decision:** the shared `PuzzleSessionTestHosting` defaults and `PuzzleSessionScript` (`staleAndLocked`,
  `saveRestoreWatch`) on pp-001 (budget 5, chamber 0 adjustable at phase 1, target phase 2, one packet with the one
  allowed harmonic 1, no traps). Checkpoints: `fresh`; `tutorial`; `stale` (a stale tick refused
  `r03-g08.staleTick` silently, then a locked level refused `r03-g08.locked` with its text announced, digest
  unchanged); `drag` (a touch sweep of chamber 0's dial by −1 through the input view: phase 0); `voiceover`
  (`accessibilityIncrement()` of element 0 back to phase 1; the ring of 4 wraps, so no limit refuses it); `check`
  (commit at phase 1: the bead stays dark, `failedCommit`, the status names the first failure); `undo` (restores the
  snapshot before the VoiceOver step: phase 0, one move spent — to be confirmed by the first run, recorded in
  tasks); `solve` (restart, the solving +1 step, commit: solved and kept); `save`, `restore`, `watch-start`,
  `watch-end` through `saveRestoreWatch`. Each checkpoint: name, core digest, SHA-256 of a 128 × 128 lit frame at
  beat 0, the status accessibility value (plus the input view's element values, as at R03-G07-09).
- **Why:** the same twelve names and order as the seven earlier games; a session through the app is impossible before
  X-R03-G08; random play is not reproducible.

- **Measured (implement, 2026-12-11):** the first sim-27.2 run shows `undo` after the failed check at phase 0
  ("pointer up, 0 of 4") with one move spent and the play open: a commit records no history, so undo restores the
  setting before the VoiceOver turn. The transcript pins it.

## D7 Quality tiers

- **Decision:** `qualityTiers` is 4 in code; the shared `TierChecks.problems` proves a tier change leaves the digest
  and save bytes unchanged and reset keeps the tier; each tier has its own goldens and parity grids.

## D8 Memory (clarification 5)

- **Decision:** 12 cycles through `PuzzleMemoryCycles.run` in the `FootprintCycles.recordMessages` frame: prepare
  (seed 0, pp-001, tier 0), the lit drawing (palette of the level, beat 0, framing camera) and then the geometry
  drawing (`PhasePrismSceneCompiler.compile` at the core's tier), each 3 frames, a memory warning, 1 frame, close;
  `gpuParts` 0 after each warning and close; footprint within 16 MB of cycle 1 only when
  `FootprintCycles.isolatedKey(game: "phase-prism")` = `PHASE_PRISM_MEMORY_ISOLATED` is "1".
- **Rejected:** a fixed absolute bound (simulator noise); long soak cycles (owner rule: short tests).

## D9 Parity grid extension (32 grids)

- **Found:** `shadingMatchesTheTwinOnEveryCell` compares every one of the 8 surface classes (and the backdrop) at
  tier 0 (bead at three intensities, two beats and the solved pulse; ringFull; ringDim; cageLit; metal; chamber at
  dials 0 … 3; pointer; source per packet at beat 120); `tierGridsMatchTheTwin` compares the bead (`bead-p0-t1-b120-
  tier<t>`) and the chamber (`chamber-d1-tier<t>`) at tiers 1 … 3 (6 grids). So 8 + 6 = 14 of the 32 (class, tier)
  pairs are covered.
- **Decision:** 18 new grids `<class>-tier<t>` for metal, pointer, source, ringFull, ringDim and cageLit at tiers
  1 … 3 (source at packet 0 and beat 120, the others at beat 0), each bound to its own tier's look, in a new test
  (proposed `classTierGridsMatchTheTwin`) that asserts all 32 slots are covered by the union of the existing and new
  cases. Existing cases keep their names, tolerance and results.

## D10 The command, CI and script tests

- **Command:** `scripts/phase_prism_regression.py` holds settings only: `Settings.for_game("PhasePrism",
  "phase-prism", ("Guide", "Input", "LitStill", "LookParity", "PersistenceStill", "Still", "Session"),
  parts=("host", "sim27", "sim26", "memory", "stills"), description=__doc__)`. Runs: the golden-frame suite alone
  with stills into `docs/apps/phase-prism/stills-golden/ios27|ios26`, then Core, Scene and the seven listed
  Experience suites; memory alone on sim-27.2 with `TEST_RUNNER_PHASE_PRISM_MEMORY_ISOLATED=1`. No presenter run and
  no package part until R03-G08-10 (Bessel Fountain's R03-G07-09 settings had the same `parts`).
- **CI:** `.github/workflows/ci.yml` round-three host job, half b filter
  `'HarmonicHelix|PrismSymphony|RippleClockwork|PhasePrism'` already runs every Phase Prism host suite; no edit.
  (Its comment says "core only"; it is a comment, the filter matches every PhasePrism target.)
- **Runner:** `scripts/experience_regression.py` has no game list; no edit.
- **Script tests:** `scripts/test_scripts.py` gains `PhasePrismRegressionTests(GameRegressionScriptCase,
  unittest.TestCase)` with `TOOL` `phase_prism_regression`, `NAME` `phase-prism`, `MODULE` `PhasePrism`, `SUITES`
  (Core, Scene and the seven Experience suites), `HOST_FAILING` (a Phase Prism host test name), the seven
  `check_*` methods and a settings test asserting the five parts, two simulator runs and
  `TEST_RUNNER_PHASE_PRISM_MEMORY_ISOLATED=1` (as Bessel Fountain's class did at R03-G07-09). The earlier classes are
  unchanged.

## D11 Round-three copy check

Read-only check 2026-12-11. It covers the Regression (Core), RegressionTests, Golden (Scene), GoldenTests,
GoldenFrameTests, SessionTests, MemoryTests and LookParityTests files of the seven earlier games: Bessel Fountain (BF),
Gradient Locksmith (L), Color Alchemy Spires (S), Harmonic Archipelago (A), Prism Symphony (P), Ripple Clockwork (R)
and Harmonic Helix (H). It also covers their `scripts/<game>_regression.py` and the shared
`scripts/experience_regression.py`. Comments and blank lines are stripped. The game name in each spelling
(CamelCase, snake, UPPER_SNAKE, kebab) and the level prefix (`bf-`, `gl-`, `cas-` …) are replaced. The measure is the
lines left over by a sequence match, as "names kept / every game-declared type, string and number erased". A
second pass compared function bodies by name across the seven games after the full erase.

The pieces already shared and used are not lifted again. They are every piece of R03-G02-09 … R03-G06-09: D9 of
R03-G03-09 (`RegressionCheck`, `RegressionFixtures`, `ParityGrid.worstError`, `FootprintCycles.run`,
`GoldenFrameRender`), L1–L10 of R03-G04-09, M1–M8 of R03-G05-09 and N1 of R03-G06-09
(`FootprintCycles.recordMessages`). R03-G07-09 lifted nothing. Its check did not cover the LookParityTests files.

**Decision:** two lifts, both into VisualCoreTestSupport (pure, test-only under rule R5), each with `///` docs, a host
test in VisualCoreTestSupportTests, the API baseline and the documented-API check:

- **Q1 (class × tier parity bookkeeping).** Name: an `extension ParityGrid` in `ParityTierPairs.swift`.
  - `static func pair(slot: Int, tier: Int, tierCount: Int) -> Int`. This is `slot * tierCount + tier`.
  - `static func everyPair(slots: [Int], tierCount: Int) -> Set<Int>`.
  - `static func pairs<Case>(_ cases: [Case], tierCount: Int, slot: (Case) -> Int?, tier: (Case) -> Int)
    -> Set<Int>`. A nil slot is skipped.
  - `static func tierCases<Case>(representatives: [(className: String, base: String)], in cases: [Case],
    tiers: Range<Int>, name: (Case) -> String, make: (Case, String, Int) -> Case) -> [Case]`. For each
    representative it takes the first case named `base`, in list order (a missing base is skipped). Then it calls
    `make(base, className, tier)` for each tier in order.

  Adopted by S, L and BF:
  - S `tierCases` (217-229) and its `everyPair` loop (533-537), plus the pair insert in `compareTierGrids` (425).
  - L `tierCases` (192-203) and `everyPair` (495-499), plus the pair insert in `compareTierGrids` (362).
  - BF `classTierCases` (205-217), `listedPairs` (219-227) and the `everyPair` loop (510-516), plus the pair insert in
    `compareGrids` (~405) and the `wanted` sets (448, 460-461, 616).
  - Each game keeps its own representative table, its `tierCase` / `make` closure (the case fields differ) and every
    `#expect` text.

  Phase Prism builds its 18 new class-tier grids on it. The classes are metal, pointer, source, ringFull, ringDim and
  cageLit at tiers 1 … 3; bead and chamber already have tier grids. With them it gets the 32-pair coverage of
  FR-R03G0809-005. Its `slot(_:)` (236-238) and `wanted` sets (460, 472-473, 565) adopt `pair` / `everyPair`.
- **Q2 (two-stage lit shader sources).** Two new `GoldenFrameSuite` members:
  - `static func shaderSources<Part>(vertices: [(name: String, text: () throws -> String)],
    fragments: [(name: String, partClass: Part)], expand: (Part) throws -> String)
    -> (sources: [(name: String, text: String)], issues: [String])`. It handles each vertex stage in order, then
    each fragment, with the existing `vertexIssue` / `fragmentIssue` texts. The existing one-vertex form becomes a
    call of it.
  - `static func programs(count: Int, name: (Int) -> String) -> [(name: String, partClass: Int)]`.

  Adopted by S, L and BF. It replaces `shaderSources()`, which calls the shared function twice: first with an empty
  fragment list (`noFragments`), then for the backdrop stage (S 147-165, L 153-171, BF 160-178). It also replaces
  `fragmentPrograms()` (S 83-89, L 89-95, BF 96-102). `expandedFragment` stays per game because it names the game's
  shader enum. Phase Prism has the same two stages, `phase-prism-lit.vert` and `phase-prism-backdrop.vert`, and the
  same `expanded` / `fragmentName` / `backdropProgram` shape. Its 20 pins are written on Q2.

**How the pinned outputs stay byte-identical:**
- Q1 returns the same case arrays in the same order, because names are unique and checked by each suite. It also
  returns the same integer sets. The drawn grids, their order, the `PROBE look-parity <case> <worst>` lines and every
  `#expect` text are unchanged.
- Q2 returns the same `(name, text)` list in the same order: vertex, then backdrop-vertex, then fragments 0 ..< n.
  Its issue texts are the same and in the same order. `ShaderSourcePins.check` and the pinned digests are therefore
  unchanged.
- No fixture, manifest, transcript, still or script output changes. Proof: the three games' LookParity and
  GoldenFrame suites rerun on sim-27.2 and sim-26.5 and print the same probe lines; the host suites of
  VisualCoreTestSupport pass. A and P are not adopted for Q1. Their every-tier tests check a per-tier class set (A)
  or a grid count (P), so adopting would change their assertions. R and H have no tier grids. A, P, R and H keep
  their one-stage `shaderSources()` on the existing form.

**Measured:** first, raw lines / non-comment lines per game:

| File kind | BF | L | S | A | P | R | H |
|---|---|---|---|---|---|---|---|
| Regression | 139/69 | 134/69 | 134/71 | 131/71 | 130/68 | 118/63 | 127/63 |
| RegressionTests | 311/221 | 286/205 | 308/225 | 362/268 | 199/145 | 294/199 | 259/175 |
| Golden | 35/11 | 35/11 | 36/11 | 35/11 | 28/10 | 28/10 | 67/34 |
| GoldenTests | 199/141 | 192/137 | 194/138 | 180/124 | 235/161 | 221/157 | 239/177 |
| GoldenFrameTests | 287/206 | 276/194 | 270/191 | 229/152 | 214/141 | 241/164 | 242/155 |
| SessionTests | 632/432 | 622/428 | 612/428 | 597/414 | 581/409 | 540/378 | 516/361 |
| MemoryTests | 123/79 | 122/79 | 120/78 | 117/74 | 128/81 | 129/84 | 121/73 |
| LookParityTests | 681/493 | 512/363 | 551/383 | 371/267 | 325/237 | 164/110 | 138/87 |
| regression script | 69 | 70 | 70 | 71 | 78 | 78 | 79 |

Second, the differing non-comment lines between Bessel Fountain and each game, as names kept / every
game-declared name erased (the larger side), and the range over all 21 pairs (names kept). Script rows count
code lines after removing docstrings, names normalised:

| File kind | BF–L | BF–S | BF–A | BF–P | BF–R | BF–H | 21 pairs |
|---|---|---|---|---|---|---|---|
| Regression | 25/17 | 27/19 | 35/25 | 37/29 | 47/40 | 45/42 | 23–47 |
| RegressionTests | 77/53 | 88/63 | 172/145 | 190/178 | 166/141 | 169/142 | 77–235 |
| Golden | 1/0 | 1/0 | 1/0 | 5/4 | 6/5 | 27/26 | 1–29 |
| GoldenTests | 51/18 | 56/25 | 79/55 | 126/115 | 125/113 | 148/150 | 51–151 |
| GoldenFrameTests | 36/20 | 42/25 | 108/93 | 133/124 | 144/129 | 162/156 | 30–162 |
| SessionTests | 123/94 | 153/124 | 192/172 | 227/198 | 258/234 | 288/265 | 123–288 |
| MemoryTests | 5/3 | 5/3 | 24/25 | 41/42 | 38/40 | 30/30 | 5–41 |
| LookParityTests | 352/325 | 389/366 | 427/419 | 450/448 | 458/457 | 460/459 | 48–460 |
| regression script (code) | 1 | 1 | 1 | 2 | 2 | 3 | (BF pairs) 1–3 |

The closest pairs per kind are L–S and BF–L/S: these three were written on the shared kits. The LookParity spread is
the grid count: BF has 48 class-tier grids plus highlight grids, H has 4 grids.

What remains after normalisation, by kind:

- **Regression, Golden, regression script: data and settings only.** The leftovers are the pinned curriculum digest,
  witness field names (`stepCount`/`changedSlots` against `turnCount`/`changedWheels`), the replay action mapping and
  the solver call. `solved(_:)` was judged at R03-G06-09: the solver result types differ. The Golden files differ
  only in level ids and line wrapping. The scripts differ in the experience id and the suite lists. Kept.
- **RegressionTests, GoldenTests: calls of the shared pieces with game arguments.** By body, `loadCatalog`,
  `pinnedDigestAgreesWithCurriculumPinAndCatalog`, `shippedBandHasNoFailures`, `tiersArePresentationOnly` and
  `catalogIDs` are equal in four to six games after the erase. Each is a 4–12 line call of `RegressionExpect`,
  `TierChecks`, `RegressionCheck` or the game's catalog. The alteration recipes (`geometryAlterations`, the
  witness-target and budget alterations) and `reversedStep`/`reversedTurn` bind game geometry and actions. Kept, as
  at R03-G04-09 … R03-G06-09.
- **GoldenFrameTests: Q2 is lifted.** The rest is game: the drawing for a frame, the pin table, `editedProgram` and
  the probe text. `drawingProblems` (BF 141-155 = L 134-148; S and A variants) reads properties the games declare
  themselves (`sceneReason`, `codeReason`, `cluesOn`, `celebrationFactor`; A has `interferenceReason`) and that no
  shared protocol carries. Kept: see the alternatives.
- **SessionTests: the host shape.** The bodies equal in all seven games (`moves`, `showRefusal`) are one to two
  lines of protocol glue. `applyToCore`, `advanceTick`, `sendControl` and `coreDigest` exist in two forms (BF/S/L/A
  against H/P/R) and are one-line driver calls. `experienceAction`, `sync`, `showGuide`, `frameDigest`, `present`
  and `advanceTutorial` differ in all seven: they hold game types, input steps and refusal texts.
  `PuzzleSessionTestHosting`, `PuzzleSessionScript.staleAndLocked` / `saveRestoreWatch` and `CoreDriver` (M6, L9)
  already carry the shared part. Kept, as at R03-G05-09 … R03-G07-09.
- **MemoryTests: no lift.** BF, L and S differ in 3 lines once names are erased:
  - The look type (`FountainLook` / `LockLook` / `SpireLook`).
  - The drawing initializer's play field (`setting:` / `offsets:` / `stacks:`).
  - The compile call's field.

  A, P, R and H prepare a snapshot or sheet instead of a core (24–42 lines differ). The game-independent part is
  already shared: `PuzzleMemoryCycles.run`, the `frame` wrapper (N1, `FootprintCycles.recordMessages`) and
  `isolatedKey(game:)` (M5). What is left is the construction of two game drawings and three `#expect` checks of
  game-declared reason properties. Phase Prism writes `PhasePrismLitDrawing(level:setting:look:palette:...)`
  (another argument again) and `PhasePrismGeometryDrawing(snapshot:)` with its own types. That is data, not a copied
  body.
- **LookParityTests: Q1 is lifted.** S (R03-G05-09), L (R03-G06-09) and BF (R03-G07-09) each grew "every class at every
  tier" grids at their -09 gate. Each re-wrote the representative-to-tier-case builder, quoted here from S and L:

  ```swift
  for representative in tierRepresentatives { guard let base = cases.first(where: …) … }
  for tier in 0..<tierCount { out.append(tierCase(base, className: …, tier: tier)) }
  ```

  Each also re-wrote the `slot × tierCount + tier` encoding and the every-pair set, quoted here from S, L and BF:

  ```swift
  for partClass in Self.classes { for tier in 0..<Self.tierCount { everyPair.insert(…) } }
  ```

  Phase Prism's FR-R03G0809-005 extension (its existing `tierCases`, 188-197, covers only bead and chamber) would
  copy BF's `classTierCases` / `listedPairs` / every-pair block a fourth time. The `compareGrids` /
  `compareTierGrids` glue is repeated too (S 360 and 400, L 308 and 337, BF 378, PP 392, A 189): a per-tier look,
  `ParityRun.draw`, `ParityGrid.inspect`, the issue loop and the grid count. It joins `ParityRun` (VisualCoreRendering)
  and `ParityGrid.inspect` (VisualCoreTestSupport), which may not depend on each other (R5), and it records issues
  through Testing. Phase Prism already owns its `compareGrids` (392-420) and copies nothing new there. Only its pair
  insert adopts Q1.

What Phase Prism needs that the shared kits do not offer yet: nothing beyond Q1 and Q2.
- `RegressionCheck.catalog|entry|replay` fit `PhasePrismReplay.actions(for:)`, which is the same shape as BF. They
  also fit the move-budget, solved and moves-spent closures.
- `GoldenFrameSet.frames|problems` fit the 21-frame set, and `GoldenFrameRender.run` takes `PhasePrismLitDrawing`
  through closures.
- `GoldenManifest`, `GoldenFrameSuite` and `ShaderSourcePins` fit the 20 pins.
- `PuzzleSessionHosting` / `PuzzleSessionTestHosting` and the script fit `PhasePrismExperienceCore`, a
  `PuzzleExperienceCore`. The `r03-g08.staleTick` and `r03-g08.locked` codes go through
  `PuzzleSessionScript.ruleCode`.
- `CoreDriver` is already used, as `PrismCoreDriver` in SceneTests.
- `PuzzleMemoryCycles` / `FootprintCycles` take the two drawings, whose `gpuParts` come from `LitPartRenderScene`.
- `TierChecks` fits the clamped four tiers.
- `ParityRun`, `ParityScene` and `ParityGrid` fit the class grids, with Q1 for their bookkeeping.

Two needs fall outside the shared kits. `PhasePrismCore` gains the VisualCoreExperience dependency, which is a
manifest edit, not a lift. `PrismLookTable.standard.looks` is a game-named table field; the shared kits never read
it.

**Rationale:**
- Q1 and Q2 are the only game-independent bodies of 7 or more lines that three earlier games hold word for word
  (names aside) and that Phase Prism's planned files would copy a fourth time. The owner ruling of 2026-12-03 is
  that a helper a second game would copy is lifted.
- Both are pure and can be enumerated, so they live in VisualCoreTestSupport like `ParityGrid.expectedTable` and
  `GoldenFrameSuite.shaderSources`. The adopters keep their test names, case names, probe lines and messages, so the
  sealed evidence of R03-G05-09, R03-G06-09 and R03-G07-09 stays valid.
- Everything else that repeats is a call of an earlier lift with game arguments, game data or a body tied to
  game-declared types. Earlier checks judged these as shapes, and this check finds no new kind.

**Alternatives considered:**
- No lift. That would mean a fourth copy of the tier builder, the pair set and the two-stage source list, against the
  owner ruling of 2026-12-03.
- A shared `ParityRun.compare` that owns the per-tier look, the inspect call and the pair count. It would need
  VisualCoreRendering to call `ParityGrid.inspect` (rule R5 forbids it) or a closure that is the inspect call itself.
  It would save about 8 lines per game and change five games' test bodies. Rejected; only the pair insert adopts Q1.
- A shared memory drawing builder, or a `LitDrawingReasons` protocol (`sceneReason`, `codeReason`) for the memory
  check, `drawingProblems` and the session's frame checks. Only S, L, BF and Phase Prism declare `codeReason`, and A
  names its reason differently. It would add a protocol to five games' public drawing API to save two or three
  `#expect` lines per suite. Rejected, as was the solver protocol at R03-G06-09.
- A session-host base class or protocol defaults for `applyToCore` / `sendControl` / `advanceTick`. These are one-line
  driver calls in two forms. A default would hide each game's tick rule; it was rejected at R03-G05-09 and
  R03-G07-09.
- Adopting Q1 in A and P. Their every-tier tests assert a per-tier class set or a grid count, not pairs, so adoption
  would rewrite their assertions. Rejected; their output stays as sealed.
- A shared `expandedFragment`. It names the game's shader enum (`fragment(program:)`, `backdropFragment`), and no
  shared protocol exists for the eight shader enums. Kept per game.
