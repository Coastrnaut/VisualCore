# Feature Specification: R03-G08-09 — Phase Prism: Unit, integration, simulator and shader regression

**Feature Branch**: `r03-g08-09-unit-integration-simulator-and-shad` (spec directory only; work on `main`)

**Created**: 2026-12-11

**Status**: Draft

**Ledger gate**: R03-G08-09 (migration ledger, game feature of experience R03-G08) · FR-R03G0809-###,
SC-R03G0809-###, T-R03G0809-###

**Input**: the archived R03-G08-09 `/speckit-specify` prompt with the canonical overrides of the invocation. Product
intent: "Route coherent light packets through wave-splitting chambers." Feature contract: "Make native app compile on
all supported simulators, test real game states, generate goldens and capture evidence." Math basis:
u(t) = Σ A_i sin(ω_i t + φ_i) with quantized ratios and phases, realised as each chamber's quarter-turn phase dial
(a ring of 4) and each packet's harmonic from its allowed list, judged exactly in Gaussian integers at the beads, rings
and trap cages; solver basis: bounded integer enumeration of every setting with the exact bead and trap judgement.

Canonical overrides:

- **Packaging (ADR-0009).** Experience R03-G08 inside the single VisualCore app. "Native app compile" means the game's
  package targets build and test on every supported simulator runtime (iOS 27.2 and 26.5); there is no per-game app
  target, bundle identifier, scheme or store listing. The app links the experience and registers it in the catalog
  only at its integration gate X-R03-G08.
- **Money.** Premium experience, unlocked by the shared USD 1.99 non-consumable through the shared purchase controller
  (tier `premium`). The game never asks the store. No advertising, analytics identifiers, subscriptions, consumables
  or accounts, ever.
- **Shared pieces (owner ruling 2026-12-03, maximal reuse).** The regression pieces lifted at R03-G02-09 …
  R03-G06-10 and used unchanged by Bessel Fountain at R03-G07-09 are reused unchanged: the named regression failure,
  the catalog check with its witness replay and the golden frame set (VisualCoreExperience: `RegressionFailure`,
  `RegressionCheck`, `GoldenFrame`, `GoldenFrameSet`); the regression fixtures, the golden manifest, the golden frame
  suite, the shader source pins, the session transcript and checkpoint, the puzzle session script and hosting, the
  core driver and the footprint cycle frame (VisualCoreTestSupport: `RegressionFixtures`, `GoldenManifest`,
  `GoldenFrameSuite`, `ShaderSourcePins`, `SessionTranscript`, `SessionCheckpoint`, `PuzzleSessionScript`,
  `PuzzleSessionHosting`, `CoreDriver`, `FootprintCycles`); the golden frame render, the still probe, the parity run,
  the render memory cycle and the puzzle memory cycles (VisualCoreRendering); the experience shell kit
  (VisualCoreExperienceHost); and the regression command runner (`scripts/experience_regression.py`). The plan's
  round-three copy check (research D11) found two bodies Phase Prism would otherwise copy a fourth time; both are
  lifted into VisualCoreTestSupport (additive, test-only) and adopted by the three games that hold them, Color
  Alchemy Spires, Gradient Locksmith and Bessel Fountain: Q1, `extension ParityGrid` (`ParityTierPairs.swift`),
  the class × tier parity bookkeeping; Q2, `GoldenFrameSuite.shaderSources(vertices:fragments:expand:)` and
  `GoldenFrameSuite.programs(count:name:)`, the two-stage shader-source body. The adopters keep every test name,
  case name, `#expect` text, `PROBE` line, shader pin, fixture and still byte for byte; Harmonic Archipelago, Prism
  Symphony, Ripple Clockwork and Harmonic Helix keep their files unchanged (FR-R03G0809-012).
- **Device-only items:** frame time and memory per quality tier on D1–D3 after ImplementationLock-100. **Owner-only
  items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G08-07 (pass 2026-12-11): the four-step tutorial and eight idea cards, `PrismProgress` (ids pp-001 … pp-100,
    5 bands of 20, progress digests equal on three platforms), the level list, status sentences, the hint ladder over
    the solver witness, the colour-independent clue variants (the shared `SurfaceClueMark`) with sealed stills
    byte-equal across runtimes, the comfort mapping; the shared memory frame N1 adopted in two games.
  - R03-G08-08 (pass 2026-12-11): the schema 2 save (`r03-g08` codes, at most 65,536 bytes), checked restore through
    the closed-form restore check proved by enumeration, kept solutions and watching, offline completion of all 100
    levels and the privacy audit, on the shared `PuzzleExperienceCore` with 13 controls and four quality tiers;
    24 digests pinned; the lifts L1 (the shared `PuzzleMoveResult` initializer) and L2
    (`TraceableAction.commitEntersHistory`).

## Clarifications

### Session 2026-12-11 (specify)

Facts read in the committed code (public APIs the regression stands on):
`PhasePrismSolver.solve(_:start:budget:)` with `defaultBudget` 4,000,000 (`maxBudget` 100,000,000) and the results
`solved`, `trivial`, `unsolvable(work:certificate:)` and `undecided(work:)`; `PrismWitness` (target, moves,
changedVariables, solutionCount with `isUnique` when it is 1, work, contrast, certificate, contradictsFlag);
`PhasePrismReplay.actions(for:)` (move i on tick i + 1, then `commit(tick: n + 1)`) and `verify(_:witness:)`;
`PhasePrismPlay` with the actions `phase`, `harmonic`, `undo`, `redo`, `restart`, `commit` and the outcomes `open`,
`failedCommit`, `solved`, `impossible` (Core). The curriculum `PhasePrismCurriculum.json` (schema 1, id
`phase-prism`, digest `eff12637…6279`, pinned in `PhasePrismCurriculumTests`) holds 100 entries (band,
changedVariables, contrast, idea, index, level with its budget, moveCount, moves, note, palette, solutionCount, target,
variety) in five bands of 20 starting at pp-001, pp-021, pp-041, pp-061 and pp-081; every entry has solutionCount 1
and none is marked certifiedImpossible; the hero is pp-100 (Core). `PrismLookTable.standard` with four tiers 0 … 3
(film share, shimmer and rhythm amplitude fall with the tier; the glow is on at tiers 0 … 2 and off at tier 3) and
`PrismPartClass` (metal 0, chamber 1, pointer 2, source 3, bead 4, ringFull 5, ringDim 6, cageLit 7; the backdrop 8
is shaded apart by `PrismShading.backdrop`), the CPU twin `PrismShading`, `PhasePrismExperienceCore.qualityTiers` 4,
its digest domain `r03-g08.phase-prism.v2` and its 13 control ids (`prism.phase`, `prism.harmonic` and the shared
tail of eleven) (Scene); `PhasePrismLitDrawing` (`setBeat`, `setLook`, `setHighlight`, `setClues`,
`setCelebration`, `setReduceMotion`, `setReduceFlashing`, `update(setting:)`, `gpuParts` through its lit lifecycle,
`releaseGPU()`) and `PhasePrismGeometryDrawing` (`gpuParts`, `releaseGPU()`), `PhasePrismShaders` (two vertex
stages, `phase-prism-lit.vert` and `phase-prism-backdrop.vert`, and eighteen fragment programs: frame, cages,
chambers, sources, rings, lights, backdrop, four highlight variants (cages, chambers, sources, rings), four clue
variants (cages, sources, rings, lights) and three clue-highlight variants (cages, sources, rings)) and
`PhasePrismInputView` (touch sweeps of a chamber's or source's dial, an adjustable element per chamber i and per
source 100 + p, a static element per target ring 1000 + r and per trap cage 2000 + t) (Experience).

Existing evidence read: the lit, still, guide, input and persistence still suites and their stills under
`docs/apps/phase-prism/` (`stills`, `stills-lit` with pp-001, pp-021, pp-041, pp-061 and pp-081; `stills-input`,
`stills-guide`, `stills-persistence`, each for ios27 and ios26); the look parity suite compares every class at tier 0
and only the bead and the chamber at tiers 1 … 3; the look digest and the interaction digest are pinned. Phase Prism
has no regression, golden, golden-frame, session or memory file yet, no `ExperienceTests/Fixtures` folder, no
`docs/apps/phase-prism/stills-golden`, no package manifest and no `scripts/phase_prism_regression.py`;
`PhasePrismCore` does not depend on VisualCoreExperience. CI's round-three host job already runs `PhasePrism` in
half b's filter.

Curriculum facts for the counterexamples: pp-001 has budget 5, one adjustable chamber (phase 1), one packet with the
one allowed harmonic 1 and one certified move (`chamber.0` by +1); pp-037 has budget 7 and a certified move count of
4; pp-100 has budget 9 and 7 certified moves over 4 changed variables, with 3 packets, 6 chambers and 5 traps.

Autonomous decisions (recorded rationale; the clarify step may refine them):

- The golden set follows Bessel Fountain's: one level per band (pp-001, pp-021, pp-041, pp-061, pp-081) at their
  stored target settings, each at tiers 0 … 3, plus the hero frame pp-100 at its target, tier 0: 21 frames of the lit
  GL drawing without the glow pass at 256 × 256, beat 0, clues off, no highlight, no celebration, keys
  `<level>-t<tier>` and `hero`, in the shared manifest (schema 1, SHA-256 of the RGBA bytes). Rationale: the same
  levels as the existing lit stills, the existing shared set builder, short runs.
- Alteration detection is a pure checker in Core on the shared `RegressionCheck` (parts witness, budget, fewest,
  moves, unique, target, digest), applied by the host tests to in-memory copies; files on disk are never mutated.
- The integration session is the shared 12-checkpoint script in Phase Prism's terms on pp-001 (its checkpoints are
  fixed by the clarify session below).
- Memory: 12 cycles through the shared `PuzzleMemoryCycles` and `FootprintCycles` frame, as in the seven earlier
  games.
- Reuse: the plan runs the round-three copy check of Phase Prism's new regression files against the seven earlier
  games' (Regression, Golden, GoldenFrame, Session, Memory and LookParity files). A read-only comparison during
  specify found Bessel Fountain's and Gradient Locksmith's memory suites differing in about ten non-comment lines and
  Bessel Fountain's and Color Alchemy Spires' in about fifteen (type names and the setting field the drawings take),
  and their golden set declarations in four to six lines of data only; whether any of these is a body to lift is a
  plan decision (proposal).

### Session 2026-12-11 (clarify)

Resolved autonomously (archived clarify prompt: deterministic behaviour, existing project patterns, recommended option
first). Curriculum facts read: pp-001 has move budget 5, one adjustable chamber (lane 0, layer 1, phase 1), one packet
with the single allowed harmonic 1 and one bead, no traps, target phases [2] and one certified move (`chamber.0` by
+1, one changed variable). The refusal codes read in the committed sources and tests: the play's
`r03-g08.<PrismRejectReason>` (among them `r03-g08.staleTick`) and the session's `r03-g08.locked`; a refused action
changes nothing. Bessel Fountain's memory suite gates its footprint bound on `BESSEL_FOUNTAIN_MEMORY_ISOLATED`.

- Q: Which frames form the golden set, at what size? → A: as in Bessel Fountain: one level per band (pp-001, pp-021,
  pp-041, pp-061, pp-081) at their stored target settings, each at tiers 0 … 3, plus the hero frame pp-100 at its
  target, tier 0: 21 frames of the lit GL drawing without the glow pass at 256 × 256, beat 0, clues off, no
  highlight, no celebration, the R03-G08-05 framing; keys `<level>-t<tier>` and `hero`, in the shared manifest (schema
  1, SHA-256 of the RGBA bytes). Rejected: every level (2,100 frames, slow); frames with the shared glow graph (a
  shared post-process already pinned by its own tests); a later beat (the shimmer and the solved pulse are pinned by
  the parity grids at fixed beats). Impact: FR-004, 005, 006; SC-003.
- Q: How is an alteration detected and named without editing the shipped data? → A: a pure checker in Core on the
  shared `RegressionCheck` returns the shared regression failures (`level <id> <part>`, parts witness, budget, fewest,
  moves, unique, target, digest; `moves` compares the solver's move list with the stored one, since the stored moves
  are what the replay plays; `fewest` compares the move count and the changed-variable count); the host test applies
  each catalog alteration kind to an in-memory copy and expects exactly the named failure; save byte and kept solution
  reuse the R03-G08-08 checked restore in a Scene host test. The 20 expanded shader sources (the two vertex stages and
  the eighteen fragment programs, with the shared includes expanded) are pinned by SHA-256 through the shared shader
  source pins. Rejected: mutating files on disk (unsafe in a shared tree); pinning unexpanded sources (a shared include
  edit would pass unnamed). Impact: FR-003; SC-002; counterexamples 1 and 2.
- Q: What does the integration session do? → A: the shared 12-checkpoint script in Phase Prism's terms on one
  simulator host: (1) fresh prepare (pp-001); (2) tutorial step 1; (3) refusals: a stale tick (`r03-g08.staleTick`)
  and an open of a level the progress still locks (`r03-g08.locked`), the digest and the save unchanged both times,
  the stale tick refused silently and the locked refusal's text shown and announced; (4) a step of chamber 0 by −1
  (against the solving direction) by a touch sweep through the input view;
  (5) a VoiceOver increment of chamber 0's adjustable element back to phase 1 (the dial wraps on its ring of 4, so no
  limit refuses it); (6) a commit that does not light the bead (the status names the first failure); (7) undo;
  (8) restart, the solving +1 step and commit of pp-001; (9) save; (10) restore into a new core and view; (11) watch
  start; (12) watch to the end and stop. Each checkpoint records its name, the core digest, the SHA-256 of a
  128 × 128 lit frame (beat 0) and the accessibility value of the status element in `session-transcript.json`
  (schema 1), written only with `VC_WRITE_GOLDENS=1`. Rejected: a UI test through the app (the app links the game
  only at X-R03-G08); random play (not reproducible). Impact: FR-007; SC-004.
- Q: Which pieces are shared, and is anything new lifted? → A: the shared pieces of R03-G02-09 … R03-G07-09 are used
  unchanged; Phase Prism adds only its own settings and fixtures. The plan compares Phase Prism's planned regression
  files read-only with the seven earlier games' (the round-three copy check over Regression, Golden, GoldenFrame,
  Session, Memory and LookParity files); any body an eighth game would copy is lifted into the shared packages with
  the seven games' committed fixtures, pins and outputs unchanged byte for byte. Rejected: a copy in Phase Prism
  (owner ruling 2026-12-03); regenerating the earlier games' fixtures. Impact: FR-012; SC-007; counterexample 3.
- Q: How are memory and GPU objects measured so the result is not noise? → A: as in Bessel Fountain: 12 cycles of
  open (seed 0, pp-001), draw 3 frames at tier 0, a memory warning, draw 1 frame, close, through the shared
  `FootprintCycles` loop; the lit and geometry drawings' `gpuParts` are 0 after each warning and close; the footprint
  after each cycle stays within 16 MB of cycle 1 only when the suite runs in its own process
  (`TEST_RUNNER_PHASE_PRISM_MEMORY_ISOLATED=1`, set by the regression command); the GPU object checks always apply.
  Rejected: a fixed absolute bound (simulator noise); long soak cycles (owner rule: short tests). Impact: FR-009;
  SC-005.

## Product meaning

A player who bought the premium unlock gets a Phase Prism that keeps working: every one of the 100 crystals can be
lit within its move budget by exactly one setting of its chamber phases and packet harmonics, the beads glow where the
interfering light reaches them, the gold rings fill only when their beads are lit, the trap cages turn red only when
light reaches them, the picture does not drift, the game opens, plays and closes repeatedly without growing, and every
later change to the app is checked against the same evidence before it ships. This feature adds no rule and no
visual; it adds the regression that guards them, written against the shared pieces.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every crystal stays solvable as certified (Priority: P1)

A player can trust that each of the 100 levels can be solved within its move budget, that it has exactly one solving
setting and that the stated fewest moves are true, after any change to the code.

**Why this priority**: an unsolvable crystal, a second solution or a wrong "fewest moves" is the worst failure a
puzzle can ship.

**Independent Test**: the regression replays each stored witness through the experience core and re-solves each
level; any difference from the certified record fails with the level id and the part that differs.

**Acceptance Scenarios**:

1. **Given** the 100 stored levels and witnesses, **When** the regression runs, **Then** each witness, played as the
   player would (open, the stored moves in order, commit), solves its level with exactly its recorded move count
   spent, and the solver finds exactly one solving setting equal to the stored target, the certified move list and
   the certified changed-variable count within its default work budget.
2. **Given** an altered level, witness, curriculum digest or save, **When** the regression runs, **Then** it fails and
   names the level and the altered part, and no other level fails.

### User Story 2 - The picture does not drift (Priority: P1)

The steel frame, the frosted chambers with their thin-film dial colours and pointers, the coloured sources, the beads
that glow with the facet intensity, the gold rings that are full or dim, the trap cages that turn red when lit and the
radial backdrop stay where the rules put them, in the colours the look gives them, at every quality tier, so a later
shader or geometry change cannot silently move, recolour or relight them.

**Why this priority**: a ring drawn full while its beads are dark tells the player a crystal is solved when it is
not.

**Independent Test**: a fixed golden set of frames (levels × tiers plus the hero frame) is rendered by the real GL
renderer on both simulator runtimes; each frame's SHA-256 equals its pinned value and the GPU shading agrees with the
CPU shading twin within the stated tolerance on every part class and tier.

**Acceptance Scenarios**:

1. **Given** the golden set, **When** the frames are rendered on iOS 27.2 and 26.5, **Then** each frame equals its
   pinned digest and the two runtimes differ by at most 2/255 per channel; the GPU shading agrees with its CPU twin
   within 2/255 on the parity grid of every part class at every tier.
2. **Given** a change to a shader, a shared shader include, the look table or the geometry, **When** the regression
   runs, **Then** a shader pin or a pinned frame digest no longer matches and the regression fails, naming the shader
   or the frame, until the baseline is regenerated on purpose with an explicit switch.

### User Story 3 - A real session works end to end (Priority: P1)

A player opens the game, reads the tutorial, turns a chamber's dial by touch and by VoiceOver, checks the crystal,
leaves, comes back and watches the kept solution, and every layer (rules, scene, input, drawing, save) agrees at each
step.

**Why this priority**: units that pass alone can still disagree when joined; the player only sees the joined game.

**Independent Test**: on the simulator, a scripted session drives the input view, the experience core and the drawing
together through 12 checkpoints; at each checkpoint the core digest, the drawn frame digest and the accessibility
value are recorded and must equal the pinned session transcript.

**Acceptance Scenarios**:

1. **Given** the scripted session, **When** it runs on iOS 27.2 and 26.5, **Then** all 12 checkpoints equal the pinned
   transcript on both runtimes.
2. **Given** the experience core at each of its four quality tiers, **When** the tier changes, **Then** the core digest
   does not change and the drawing uses the matching look tier.

### User Story 4 - Opening and closing never grows the game (Priority: P2)

A player who opens and closes the game many times, or receives memory warnings, does not see the app grow until the
system ends it.

**Independent Test**: on the simulator, 12 open-draw-warn-close cycles keep the footprint growth within a stated
bound after warm-up and leave no live GPU object after each close and each warning.

**Acceptance Scenarios**:

1. **Given** 12 cycles, **When** the footprint is read after each, **Then** cycles 2 … 12 stay within 16 MB of
   cycle 1 and every cycle ends with zero live GPU objects of the game.

### User Story 5 - The checks run on every change, from one shared implementation (Priority: P2)

The project's continuous integration runs the host part of the regression on every push, one documented local
command runs the host and simulator parts with one summary, and the regression is written against the shared pieces,
so a regression is caught before any later gate is recorded and the earlier games' results do not move.

**Independent Test**: the local command runs every part and prints one summary line per part and a total; CI runs the
host part and fails on any failure; the seven earlier round-three games' regressions pass unchanged.

**Acceptance Scenarios**:

1. **Given** a clean tree, **When** Phase Prism's local command runs, **Then** it reports host, iOS 27.2, iOS 26.5,
   memory and stills parts as passing and exits 0 (a package part joins at R03-G08-10 with the game's manifest).
2. **Given** one failing part or a runtime that is not installed, **When** the local command runs, **Then** it names
   the part and exits non-zero.
3. **Given** the lifts Q1 and Q2, **When** the seven earlier games' host regressions run and the three adopters'
   LookParity and GoldenFrame suites run on iOS 27.2 and 26.5, **Then** their catalog failures, golden digests,
   shader pins and `PROBE` lines equal the committed ones.

### Edge Cases

- **A baseline that must change on purpose** (a deliberate visual change): regeneration is an explicit environment
  switch, never automatic, and the new digests are committed with the change.
- **A solver that exceeds its work budget:** the check fails with the level id (`undecided`) instead of hanging.
- **A second solution** after a change (a removed trap or a widened bead window): the re-solve fails naming the level
  and the `unique` part.
- **A wrapping phase dial:** a chamber's phase wraps on the ring of 4, so a move list that reaches the target the
  long way round differs from the certified one; the re-solve compares the move list, not only the target, and fails
  with `moves` or `fewest`.
- **A locked harmonic or a fixed chamber:** the play refuses a step on it; a stored move on such a dial fails the
  replay by level (`witness`).
- **A level marked certified impossible:** none of the 100 is; one that became so fails the re-solve by level.
- **A tier whose detail differs** (film share, shimmer and rhythm amplitude, and the scene's detail row): each tier has
  its own golden frames and its own parity grids.
- **A running shimmer or a solved bead pulse:** the replay and the frames use beat 0, so the motion is checked by the
  parity grids at fixed beats, not by a moving frame.
- **Memory noise:** the bound applies after a warm-up cycle and to growth relative to cycle 1, not to one sample.
- **A slower CI runner:** no wall-clock assertion runs on CI; bounds are counted in solver work, not seconds.
- **A missing, unreadable or incomplete golden manifest or transcript** (a frame without a digest, an unknown frame, a
  duplicate key, a schema other than 1): the regression fails naming the file and the frame.
- **A simulator runtime that is not installed:** the local command reports that part as not run (never as passed) and
  exits non-zero.
- **A ring drawn full while one of its beads is dark** after a change: the witness replay or the judgement fails
  naming the level, and the band or hero frame digest changes.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0809-001**: The regression MUST replay each of the 100 stored witnesses through the experience core (open,
  the stored moves at ticks 1, 2, 3, …, then a commit) to a solved crystal with exactly its recorded move count
  spent, within the level's move budget.
- **FR-R03G0809-002**: The regression MUST re-solve each of the 100 levels from its start and require exactly one
  solving setting equal to the stored target, a move list equal to the stored moves and the stored changed-variable
  count, within the solver's default work budget (4,000,000 units of work); an undecided result fails by level.
- **FR-R03G0809-003**: Each kind of alteration (level layout, budget, witness target, witness moves, curriculum digest,
  save byte, kept solution, golden frame, shader source) MUST make the regression fail and name the item and the part:
  the named failure is present and no other item fails. The five catalog kinds are checked on the host (Core), save
  byte and kept solution on the host (Scene), golden frame and shader source on the simulator (Experience).
- **FR-R03G0809-004**: A golden set of frames (one level per band × all four quality tiers, plus the hero frame) MUST
  be rendered by the real GL renderer (the lit drawing without the glow pass, 256 × 256, beat 0, at the stored target
  setting), with each frame's SHA-256 pinned in a manifest in the repository; the frames are real screenshots of the
  GL renderer, never mockups or stored art.
- **FR-R03G0809-005**: Golden frames rendered on iOS 27.2 and 26.5 MUST equal their pinned digests and differ by at
  most 2/255 per channel between runtimes. The GPU shading MUST agree with the CPU shading twin within 2/255 per 8-bit
  channel on the 64 × 64-cell parity grid of each surface part class (metal, chamber, pointer, source, bead, ringFull,
  ringDim, cageLit) at each of the 4 tiers (32 grids, every cell compared).
- **FR-R03G0809-006**: Regenerating a golden baseline or a session transcript MUST need an explicit environment
  switch; a run without it never writes a manifest or transcript.
- **FR-R03G0809-007**: A scripted session MUST drive input, core, drawing and save together through the 12 checkpoints
  of the clarify session, named in order `fresh`, `tutorial`, `stale`, `drag`, `voiceover`, `check`, `undo`, `solve`,
  `save`, `restore`, `watch-start`, `watch-end` (pp-001, both refusals in checkpoint 3 `stale`), and compare each
  checkpoint's name, core digest, frame digest (128 × 128, beat 0, tier 0) and accessibility value (the status text,
  then the input view's object element values for chamber 0, source 0 and ring 0) with one pinned transcript that
  both runtimes must equal.
- **FR-R03G0809-008**: The experience core MUST declare four quality tiers (as many as the look table) and accept a
  tier change without changing its digest.
- **FR-R03G0809-009**: 12 open-draw-warn-close cycles MUST keep footprint growth within 16 MB of cycle 1 (checked when
  the suite runs in its own process) and leave no live GPU object of the game (the lit and geometry drawings' GPU
  part counts are 0) after each close and each memory warning.
- **FR-R03G0809-010**: Every game target and test target MUST build and its tests pass on iOS 27.2 and 26.5 and on the
  macOS host (host-testable targets).
- **FR-R03G0809-011**: One documented local command MUST run the host, both simulator, memory and stills parts with one
  summary, and CI MUST run the host part on every push.
- **FR-R03G0809-012**: The regression MUST use the shared regression pieces unchanged (additions only: no shared
  signature or output changes) and MUST add exactly the two lifts of the copy check (research D11) to
  VisualCoreTestSupport, each with `///` docs, a host test in VisualCoreTestSupportTests, the API baseline and the
  documented-API check: Q1, `extension ParityGrid` in `ParityTierPairs.swift` (`pair(slot:tier:tierCount:)`,
  `everyPair(slots:tierCount:)`, `pairs(_:tierCount:slot:tier:)`, `tierCases(representatives:in:tiers:name:make:)`);
  Q2, `GoldenFrameSuite.shaderSources(vertices:fragments:expand:)` (the existing one-vertex form becomes a call of
  it) and `GoldenFrameSuite.programs(count:name:)`. Color Alchemy Spires, Gradient Locksmith and Bessel Fountain MUST
  adopt Q1 and Q2 in their LookParity and GoldenFrame suites with every test name, case name, `#expect` text,
  `PROBE` line, shader pin, fixture and still unchanged byte for byte, and their package manifests re-recorded for
  the two edited test files' hashes only (curriculum digest and shader pins unchanged); Harmonic Archipelago, Prism
  Symphony, Ripple Clockwork and Harmonic Helix do not adopt and keep their files. Phase Prism's 18 new class-tier
  grids and 20 shader pins MUST be written on Q1 and Q2. No other piece is lifted: the memory suite's per-drawing
  body was compared and rejected (game types and data only). The regression MUST be deterministic (fixed seeds, no
  clock, no random source), short (each test under 10 seconds on the host) and MUST NOT change the game's rules,
  levels, saves or look.

### Input schema (proposal)

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `VC_WRITE_GOLDENS` | environment switch | unset | Regenerate the golden manifest and transcript (explicit). |
| `VC_WRITE_STILLS` | directory | unset | Write the golden stills as PNG files (the session suite writes none). |
| `--only` | part name | all | Run one part of the local command (host, sim27, sim26, memory, stills). |
| `PHASE_PRISM_MEMORY_ISOLATED` | environment switch | unset | Apply the 16 MB bound (own process). |

On the simulator each switch is passed with the `TEST_RUNNER_` prefix.

### Key Entities

- **Solver fixture**: a catalog level, its witness target and moves, its certified move count and changed-variable
  count, its uniqueness (one solving setting) and its curriculum digest.
- **Regression failure** (shared): an item (a level id, `catalog`, a frame key or a shader name) and a part, ordered.
- **Golden frame** (shared): a key, a level, a quality tier, a beat and a size, with its pinned SHA-256.
- **Golden manifest** (shared): schema 1, the list of golden frames and digests, regenerated only on purpose.
- **Session transcript** (shared): 12 checkpoints, each with a name, a core digest, a frame digest and an
  accessibility value.
- **Memory cycle** (shared loop): one open, draw, warn and close with the footprint and live GPU object count after
  it.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0809-001**: 100 of 100 witnesses solve their levels with exactly their recorded move count through the
  experience core, and 100 of 100 levels re-solve to one solving setting, their stored moves and their stored
  changed-variable count within the work budget.
- **SC-R03G0809-002**: Each of at least 9 kinds of alteration is detected and named (one per kind of FR-003).
- **SC-R03G0809-003**: The golden set has 5 levels × 4 tiers plus the hero frame (21 frames); 21 of 21 equal their
  pinned digests on both runtimes; the runtimes differ by at most 2/255 per channel; 32 of 32 parity grids (8 surface
  part classes × 4 tiers) agree within 2/255.
- **SC-R03G0809-004**: The scripted session's 12 checkpoints equal the pinned transcript on iOS 27.2 and 26.5.
- **SC-R03G0809-005**: Over 12 cycles, every footprint reading of cycles 2 … 12 stays within 16 MB of cycle 1, and 0
  live GPU objects remain after each close and each warning.
- **SC-R03G0809-006**: Every Phase Prism test passes on the host, iOS 27.2 and iOS 26.5 (0 failures in each).
- **SC-R03G0809-007**: The local command runs all parts and exits 0 with one summary; CI's host part passes; the seven
  earlier round-three games' host regressions pass with every pinned result unchanged; the LookParity and
  GoldenFrame suites of the three adopters of Q1 and Q2 pass on iOS 27.2 and 26.5 with 0 failures and their shader
  pins, golden digests and `PROBE look-parity` lines unchanged; the seven earlier games' package manifest checks
  exit 0 (the three adopters' after re-recording only the two edited test files' hashes).
- **SC-R03G0809-008** {device}: after ImplementationLock-100, frame time and memory at each tier are recorded on D1–D3.

## Non-functional guardrails

- Deterministic: fixed seeds; no clock, random source, network or device state in any check.
- Short: each host test under 10 seconds (measured locally, not asserted on CI); simulator parts under 540 s each; no
  soak or endurance run.
- Code-only visuals: goldens are frames of the GL renderer and CPU descriptions, never mockups or stored art.
- Shared changes are additive: new public declarations with `///` docs, an API baseline update, tests and the
  seven-step ProjectM reference regression in two chunks.
- GLSL 3 portability: no shader changes; the shader sources are pinned with the shared includes expanded so that any
  later edit is named.
- Audits: the system accessibility audits wait for the device campaign (`VC_RUN_AUDITS=1` only there).

## Replay, invalid actions, UI and limits

- **Replay strategy:** witnesses replay as player actions through the experience core; the session replays scripted
  input events through the input view; both compare against pinned digests.
- **Invalid action:** checkpoint 3 of the session holds a refused action (a stale tick, `r03-g08.staleTick`, refused
  silently) and a refused open of a level the progress still locks (`r03-g08.locked`, its refusal text shown and
  announced); after each the digest and the save are unchanged, as the shared `PuzzleSessionScript.staleAndLocked`
  checks.
- **UI:** this feature changes no interface; the session reads the existing tutorial, status and watching values.
- **Limits:** 100 levels; 21 golden frames; 32 parity grids; 20 shader pins (two vertex stages and eighteen fragment
  programs); 12 session checkpoints; 12 memory cycles.

## Counterexamples (real cases the feature must catch)

1. A shader edit that changes the full ring's emissive core or a shared include it expands (`vc/lighting.glsl`,
   `vc/surface.glsl`, `vc/glass.glsl`, `vc/wave.glsl`, `vc/code.glsl`, `vc/radial.glsl`, `vc/fit.glsl`,
   `vc/color.glsl`): the rings program's shader pin fails by name and the hero frame's digest changes (`hero`, pp-100
   drawn at its solving setting with its rings full).
2. A curriculum edit that lowers pp-037's budget (7) below its move count (4): the witness replay fails naming pp-037
   with the `budget` part.
3. A shared-piece change that alters Bessel Fountain's, Gradient Locksmith's, Color Alchemy Spires', Harmonic
   Archipelago's, Prism Symphony's, Ripple Clockwork's or Harmonic Helix's manifest reading: their golden test fails
   by frame key, so the regression of an eighth game cannot silently change the earlier ones.

## Impossible states

- A golden manifest or transcript written without the switch; a passing part that did not run; a session checkpoint
  compared against another runtime's transcript; a regression that edits a level, save or look; a second copy of a
  shared regression piece inside a game.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the solver, the curriculum compiler, the renderer, the
CPU shading twin or the stills comparison instead of calling them, if it copies an earlier game's regression pieces
(Bessel Fountain's R03-G07-09 files included) into Phase Prism instead of sharing them, or if it repeats an existing
test (the lit, still, guide, input, persistence or look parity suites of R03-G08-04 … 08) without adding a
regression property (alteration detection, golden pinning, integration, memory or the summary command).

## Exit gates

- Host tests (`swift test`) of Q1 and Q2 (VisualCoreTestSupportTests) and of the game, including witness replay,
  re-solve with uniqueness, alteration detection and the tier declaration; the seven earlier games' host suites.
- Simulator tests on iOS 27.2 and 26.5 of the three adopters' LookParity and GoldenFrame suites (Q1, Q2) with every
  pin and probe line unchanged; the seven earlier games' package manifest checks (the three adopters re-recorded).
- Simulator tests on iOS 27.2 and 26.5 of every Phase Prism suite, the golden set, the session and the memory
  cycles; the golden stills compared across runtimes.
- The local regression command exits 0; script tests; API baseline and documented-API checks (VisualCoreTestSupport
  gains Q1 and Q2); the reference regression in two chunks; docs.
- Device items (after ImplementationLock-100): frame time and memory per tier on D1–D3.
- Every exit gate is proven by a run-check attestation with exit 0 (never by a checkbox).

## Proposed files (not yet built)

- `PhasePrism/Core/PhasePrismRegression.swift`: the catalog checker settings on the shared `RegressionCheck`
  (`PrismRegression`); `PhasePrismCore` gains the VisualCoreExperience dependency.
- `PhasePrism/Scene/PhasePrismGolden.swift`: the golden set (levels, tiers, beat, size) on the shared
  `GoldenFrameSet`.
- `PhasePrism/ExperienceTests/Fixtures/golden-frames.json` and `session-transcript.json` (a new resource folder of
  the test target).
- Tests: `CoreTests/PhasePrismRegressionTests.swift`, `SceneTests/PhasePrismGoldenTests.swift`,
  `ExperienceTests/PhasePrismGoldenFrameTests.swift`, `PhasePrismSessionTests.swift`, `PhasePrismMemoryTests.swift`;
  parity grids extended in `PhasePrismLookParityTests.swift` (every surface class at tiers 1 … 3).
- `docs/apps/phase-prism/stills-golden/ios27` and `ios26` (the 21 golden stills per runtime).
- `scripts/phase_prism_regression.py` (settings for the shared runner) and its script test in
  `scripts/test_scripts.py`.
- Shared (research D11): `Packages/VisualCore/Sources/VisualCoreTestSupport/ParityTierPairs.swift` (new, Q1),
  `GoldenFrameSuite.swift` (Q2 added), `Packages/VisualCore/Tests/VisualCoreTestSupportTests/ParityTierPairsTests.swift`
  (new) and Q2 cases in `GoldenFrameSuiteTests.swift`; the API baseline `docs/api/visualcore-public-api.txt`.
- Adopters: `<Game>LookParityTests.swift` and `<Game>GoldenFrameTests.swift` of Color Alchemy Spires, Gradient
  Locksmith and Bessel Fountain (Q1, Q2; every expectation text and pin unchanged) and their re-recorded
  `docs/apps/<game>/package-manifest.json` (the two edited files' hashes only).

## Assumptions

- The curriculum, solver, renderer, CPU twin, input view, experience core and save of R03-G08-01 … 08 are the sources
  of truth; this feature adds checks, not rules.
- The 16 MB memory bound is a conservative simulator bound; device bounds come from the device campaign.
- GL output is byte-identical across the two simulator runtimes today (the R03-G08-07 and 08 records: stills
  byte-equal); the 2/255 limit
  allows a future runtime difference without hiding a real change.
- CI already runs the round-three host tests in its round-three host job; Phase Prism is in half b's filter.
