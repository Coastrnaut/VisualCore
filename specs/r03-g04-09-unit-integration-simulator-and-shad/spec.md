# Feature Specification: R03-G04-09 — Harmonic Archipelago: Unit, integration, simulator and shader regression

**Feature Branch**: `r03-g04-09-unit-integration-simulator-and-shad` (spec directory only; work on `main`)

**Created**: 2026-12-04

**Status**: Draft

**Ledger gate**: R03-G04-09 (migration ledger, game feature of experience R03-G04) · FR-R03G0409-###,
SC-R03G0409-###, T-R03G0409-###

**Input**: the archived R03-G04-09 `/speckit-specify` prompt (round3.md line 4971) with the canonical overrides of the
invocation. Product intent: "Tune waves across floating islands to build temporary bridges." Feature contract: "Make
native app compile on all supported simulators, test real game states, generate goldens and capture evidence." Math
basis: u(t) = Σ A_i sin(ω_i t + φ_i) with quantized frequency ratios and phases and 3D path sampling; solver basis:
bounded integer-frequency enumeration and adaptive swept-segment collision.

Canonical overrides:

- **Packaging (ADR-0009).** Experience R03-G04 inside the single VisualCore app. "Native app compile" means the game's
  package targets build and test on every supported simulator runtime (iOS 27.2 and 26.5); there is no per-game app
  target, bundle identifier, scheme or store listing. The app links the experience and registers it in the catalog
  only at its integration gate X-R03-G04.
- **Money.** Premium experience, unlocked by the shared USD 1.99 non-consumable through the shared purchase controller
  (tier `premium`). The game never asks the store. No advertising, analytics identifiers, subscriptions, consumables
  or accounts, ever.
- **Shared pieces (owner ruling 2026-12-03, maximal reuse).** The regression pieces lifted at R03-G02-09 and
  R03-G03-09 are reused unchanged: the named regression failure, the catalog check and the golden frame set
  (VisualCoreExperience); the regression fixtures, golden manifest checker, shader source pins, session transcript,
  parity grid and memory cycle loop (VisualCoreTestSupport); the golden frame renderer (VisualCoreRendering); and the
  regression command runner (`scripts/experience_regression.py`). Any further piece that Harmonic Archipelago would
  otherwise copy from Prism Symphony's, Ripple Clockwork's or Harmonic Helix's regression is lifted into the shared
  packages, and the earlier games keep their pinned results byte for byte.
- **Device-only items:** frame time and memory per quality tier on D1–D3 after ImplementationLock-100. **Owner-only
  items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G04-07 (pass 2026-12-04): the four-step tutorial, eight idea cards, the level list, one-sentence check
    feedback, the three-step hint ladder, colour-independent bridge clues, VoiceOver values, Reduce Motion and Reduce
    Flashing.
  - R03-G04-08 (pass 2026-12-04): the schema 2 save, checked restore, kept solutions and watching, offline completion
    of all 100 levels and the privacy audit, on the shared save and session.

## Clarifications

### Session 2026-12-04

Resolved autonomously (archived clarify prompt: deterministic behaviour, existing project patterns, recommended option
first). Public APIs read in code: `HarmonicArchipelagoSolver.solve(_:start:budget:)` with `defaultBudget` 1,000,000
and `ArchipelagoWitness` (target, tunes, fewestMoves, solvingSettings, work, contrast, certificate, `isUnique`),
`ArchipelagoCurriculum.load()` with 100 entries (band, fewestMoves, target, tuneCount, tunes, solvingSettings) (Core);
`ArchipelagoLookTable.standard` with four tiers 0 … 3, `ArchipelagoPartClass` (island 0, membrane 1, stone 2, storm 3),
`HarmonicArchipelagoExperienceCore.qualityTiers` 4 and its control ids `island.tuneMode`, `island.tunePhase`,
`island.setMode`, `island.setPhase`, `play.undo`, `play.redo`, `play.restart`, `play.commit`, `level.open`,
`hint.next`, `watch.start`, `watch.step`, `watch.stop`, `settings.tutorial`, `settings.clues` (Scene);
`HarmonicArchipelagoLitDrawing` (`setBeat`, `setReduceMotion`, `gpuParts`, `releaseGPU()`) and
`HarmonicArchipelagoGeometryDrawing` (`gpuParts`, `releaseGPU()`), and `HarmonicArchipelagoShaders` (one vertex stage
and one fragment program per part class, including `vc/lighting.glsl`, `vc/surface.glsl`, `vc/wave.glsl`,
`vc/fit.glsl` and `vc/color.glsl`) (Experience); Prism Symphony's `PrismRegression` on the shared `RegressionCheck`,
its golden, parity, session and memory tests on `RegressionFixtures`, `GoldenFrameSet`, `GoldenFrameRender`,
`ParityGrid` and `FootprintCycles`, and `scripts/prism_symphony_regression.py` on the shared runner.

- Q: Which frames form the golden set, at what size? → A: as in Prism Symphony: one level per band (ha-001, ha-021,
  ha-041, ha-061, ha-081) at their stored target settings, each at tiers 0 … 3, plus the hero frame ha-100 at its
  target, tier 0: 21 frames of the lit GL drawing without the glow pass at 256 × 256, beat 0 (membrane tick 0), the
  R03-G04-05 framing; keys `<level>-t<tier>` and `hero`, in the shared manifest (schema 1, SHA-256 of the RGBA
  bytes). Rejected: every level (2,100 frames, slow); frames with the shared glow graph (a shared post-process already
  pinned by its own tests, and a blur would hide a membrane's shading change); a later beat or drift tick (the
  shimmer and drift are pinned by the wave and judge tests). Impact: FR-004, 005, 006; SC-003.
- Q: How is an alteration detected and named without editing the shipped data? → A: a pure checker in Core,
  `ArchipelagoRegression.check(catalog:digest:)` on the shared `RegressionCheck`, returns the shared regression
  failures (`level <id> <part>`, parts witness, budget, fewest, tunes, unique, target, digest; `tunes` compares the
  solver's tune list with the stored one, since the stored ±1 tunes are what the replay plays); the host test applies
  each catalog alteration kind to an in-memory copy and expects exactly the named failure; save byte and kept solution
  reuse the R03-G04-08 strict restore in a Scene host test. The 5 expanded shader sources (the vertex stage and the four
  fragment programs, with the shared includes expanded) are pinned by SHA-256 through the shared shader source pins,
  so an edit of the game's shader or of a shared include is named before any frame is compared. Rejected: mutating
  files on disk (unsafe in a shared tree); pinning unexpanded sources (a shared include edit would pass unnamed).
  Impact: FR-003; SC-002; counterexamples 1 and 2.
- Q: What does the integration session do? → A: Prism's 12 checkpoints in Archipelago's terms on one simulator host:
  fresh prepare (ha-001); tutorial step 1; a refused stale tick; a phase tune by a touch twist through the input view;
  a mode tune by VoiceOver increment; a commit that does not solve (the status names the first failure); undo; the
  solving tunes and commit of ha-001; save; restore into a new core and view; watch start; watch to the end and stop.
  Each checkpoint records its name, the core digest, the SHA-256 of a 128 × 128 lit frame (beat 0) and the
  accessibility value of the status element in `session-transcript.json` (schema 1), written only with
  `VC_WRITE_GOLDENS=1`. Rejected: a UI test through the app (the app links the game only at X-R03-G04); random play
  (not reproducible). Impact: FR-007; SC-004.
- Q: Which pieces are shared, and is anything new lifted? → A: the shared pieces of R03-G02-09 and R03-G03-09 are used
  unchanged (`RegressionFailure`, `RegressionCheck`, `GoldenFrameSet`, `GoldenManifest`, `RegressionFixtures`,
  `ShaderSourcePins`, `SessionTranscript`, `ParityGrid`, `FootprintCycles`, `GoldenFrameRender`,
  `scripts/experience_regression.py`); Archipelago adds only its own settings and fixtures. The plan compares Prism's
  regression tests read-only with Ripple's and Helix's; any helper a fourth game would copy (for example the witness
  replay loop over the shared session, the transcript recorder or the alteration loop) is lifted into the shared
  packages with the three games' committed fixtures, pins and outputs unchanged byte for byte. Rejected: a copy in
  Archipelago (owner ruling 2026-12-03); regenerating the earlier games' fixtures. Impact: FR-012; SC-007;
  counterexample 3.
- Q: How are memory and GPU objects measured so the result is not noise? → A: as in Prism: 12 cycles of open (seed 0,
  ha-001), draw 3 frames at tier 0, a memory warning, draw 1 frame, close, through the shared `FootprintCycles` loop;
  the lit and geometry drawings' `gpuParts` are 0 after each warning and close; the footprint after each cycle stays
  within 16 MB of cycle 1 only when the suite runs in its own process
  (`TEST_RUNNER_HARMONIC_ARCHIPELAGO_MEMORY_ISOLATED=1`, set by the regression command); the GPU object checks always
  apply. Rejected: a fixed absolute bound (simulator noise). Impact: FR-009; SC-005.

## Product meaning

A player who bought the premium unlock gets a Harmonic Archipelago that keeps working: every one of the 100
archipelagos stays solvable within its tune allowance with exactly one solving setting, the membranes that hold glow
and the unsafe ones show as ghosts exactly where the rules say, the picture does not drift, the game opens, plays and
closes repeatedly without growing, and every later change to the app is checked against the same evidence before it
ships. This feature adds no rule and no visual; it adds the regression that guards them, written against the shared
pieces.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every archipelago stays solvable as certified (Priority: P1)

A player can trust that each of the 100 levels can be solved within its tune allowance, that it has exactly one
solving setting and that the stated fewest moves and fewest tunes are true, after any change to the code.

**Why this priority**: an unwinnable level, a second solution or a wrong "fewest tunes" is the worst failure a puzzle
can ship.

**Independent Test**: the regression replays each stored witness through the experience core and re-solves each level;
any difference from the certified record fails with the level id and the part that differs.

**Acceptance Scenarios**:

1. **Given** the 100 stored levels and witnesses, **When** the regression runs, **Then** each witness, played as the
   player would (open, the stored ±1 mode and phase tunes in order, commit), solves its level in exactly its recorded
   tune count, and the solver finds exactly one solving setting equal to the stored target, the certified fewest moves
   and the certified tunes within its default work budget.
2. **Given** an altered level, witness, curriculum digest or save, **When** the regression runs, **Then** it fails and
   names the level and the altered part, and no other level fails.

### User Story 2 - The picture does not drift (Priority: P1)

The rock islands with their gold oscillator crowns, the glowing or ghosted membranes, the stepping stones and the storm
volumes the player sees stay where the rules put them, in the colours the look gives them, at every quality tier, so a
later shader or geometry change cannot silently move, recolour or un-ghost them.

**Why this priority**: a membrane drawn glowing when its bridge does not hold tells the player a crossing is safe when
it is not.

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

A player opens the game, reads the tutorial, tunes an island by touch, checks a bridge, leaves, comes back and watches
the kept solution, and every layer (rules, scene, input, drawing, save) agrees at each step.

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
host part and fails on any failure; Prism Symphony's, Ripple Clockwork's and Harmonic Helix's regressions pass
unchanged.

**Acceptance Scenarios**:

1. **Given** a clean tree, **When** Harmonic Archipelago's local command runs, **Then** it reports host, iOS 27.2,
   iOS 26.5, memory and stills parts as passing and exits 0 (a package part joins at R03-G04-10 with the game's
   manifest).
2. **Given** one failing part or a runtime that is not installed, **When** the local command runs, **Then** it names
   the part and exits non-zero.
3. **Given** any piece lifted by this feature, **When** Prism Symphony's, Ripple Clockwork's and Harmonic Helix's host
   regressions run, **Then** their golden digests, session checkpoints, shader pins and catalog failures equal the
   committed ones.

### Edge Cases

- **A baseline that must change on purpose** (a deliberate visual change): regeneration is an explicit environment
  switch, never automatic, and the new digests are committed with the change.
- **A solver that exceeds its work budget:** the check fails with the level id (`undecided`) instead of hanging.
- **A second solving setting** after a change (a removed stepping stone or storm volume): the re-solve fails naming
  the level and the `unique` part.
- **A tier whose detail differs** (membrane segments, crown lobes): each tier has its own golden frames and its own
  parity grids.
- **A drifting level** (band 4 onwards): the replay and the frames use membrane tick 0 and beat 0, so drift is checked
  by the judge, not by a moving frame.
- **Memory noise:** the bound applies after a warm-up cycle and to growth relative to cycle 1, not to one sample.
- **A slower CI runner:** no wall-clock assertion runs on CI; bounds are counted in solver work, not seconds.
- **A missing, unreadable or incomplete golden manifest or transcript** (a frame without a digest, an unknown frame, a
  duplicate key, a schema other than 1): the regression fails naming the file and the frame.
- **A simulator runtime that is not installed:** the local command reports that part as not run (never as passed) and
  exits non-zero.
- **A membrane shown as holding while its bridge misses a stone** after a change: the witness replay or the judgement
  fails naming the level, and the band or hero frame digest changes.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0409-001**: The regression MUST replay each of the 100 stored witnesses through the experience core (open,
  the stored ±1 mode and phase tunes at ticks 0, 1, 2, …, then a commit) to a solve in exactly its recorded tune
  count, within the level's tune budget.
- **FR-R03G0409-002**: The regression MUST re-solve each of the 100 levels and require exactly one solving setting
  equal to the stored target, the certified fewest moves and a tune list equal to the stored tunes, within the
  solver's default work budget (1,000,000 visited search nodes); an undecided result fails by level.
- **FR-R03G0409-003**: Each kind of alteration (level geometry, budget, witness target, witness tunes, curriculum
  digest, save byte, kept solution, golden frame, shader source) MUST make the regression fail and name the item and
  the part: the named failure is present and no other item fails. The five catalog kinds are checked on the host
  (Core), save byte and kept solution on the host (Scene), golden frame and shader source on the simulator
  (Experience).
- **FR-R03G0409-004**: A golden set of frames (one level per band × all four quality tiers, plus the hero frame) MUST
  be rendered by the real GL renderer (the lit drawing without the glow pass, 256 × 256, beat 0, membrane tick 0, at
  the stored target setting), with each frame's SHA-256 pinned in a manifest in the repository.
- **FR-R03G0409-005**: Golden frames rendered on iOS 27.2 and 26.5 MUST equal their pinned digests and differ by at
  most 2/255 per channel between runtimes. The GPU shading MUST agree with the CPU shading twin within 2/255 per 8-bit
  channel on the 64 × 64-cell parity grid of each part class (island, membrane held, stone, storm) at each of the 4
  tiers (16 grids, every cell compared).
- **FR-R03G0409-006**: Regenerating a golden baseline or a session transcript MUST need an explicit environment
  switch; a run without it never writes a manifest or transcript.
- **FR-R03G0409-007**: A scripted session MUST drive input, core, drawing and save together through 12 checkpoints and
  compare each checkpoint's core digest, frame digest and accessibility value with a pinned transcript.
- **FR-R03G0409-008**: The experience core MUST declare four quality tiers (as many as the look table) and accept a
  tier change without changing its digest.
- **FR-R03G0409-009**: 12 open-draw-warn-close cycles MUST keep footprint growth within 16 MB of cycle 1 (checked when
  the suite runs in its own process) and leave no live GPU object of the game (the lit and geometry drawings' GPU
  part counts are 0) after each close and each memory warning.
- **FR-R03G0409-010**: Every game target and test target MUST build and its tests pass on iOS 27.2 and 26.5 and on the
  macOS host (host-testable targets).
- **FR-R03G0409-011**: One documented local command MUST run the host, both simulator, memory and stills parts with one
  summary, and CI MUST run the host part on every push.
- **FR-R03G0409-012**: The regression MUST use the shared regression pieces unchanged (additions only: no shared
  signature or output changes); any game-independent piece it needs that Prism Symphony, Ripple Clockwork or Harmonic
  Helix holds as game code MUST be lifted into the shared packages or scripts with those games' pinned results
  unchanged. The regression MUST be deterministic (fixed seeds, no clock, no random source), short (each test under
  10 seconds on the host) and MUST NOT change the game's rules, levels, saves or look.

### Input schema (proposal)

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `VC_WRITE_GOLDENS` | environment switch | unset | Regenerate the golden manifest and transcript (explicit). |
| `VC_WRITE_STILLS` | directory | unset | Write the golden and session stills as PNG files for comparison. |
| `--only` | part name | all | Run one part of the local command (host, sim27, sim26, memory, stills). |
| `HARMONIC_ARCHIPELAGO_MEMORY_ISOLATED` | environment switch | unset | Apply the 16 MB bound (own process). |

On the simulator each switch is passed with the `TEST_RUNNER_` prefix.

### Key Entities

- **Solver fixture**: a catalog level, its witness target and tunes, its certified fewest moves and tune count, its
  uniqueness and its curriculum digest.
- **Regression failure** (shared): an item (a level id, `catalog`, a frame key or a shader name) and a part, ordered.
- **Golden frame** (shared): a key, a level, a quality tier, a beat and a size, with its pinned SHA-256.
- **Golden manifest** (shared): schema 1, the list of golden frames and digests, regenerated only on purpose.
- **Session transcript** (shared): 12 checkpoints, each with a name, a core digest, a frame digest and an
  accessibility value.
- **Memory cycle** (shared loop): one open, draw, warn and close with the footprint and live GPU object count after
  it.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0409-001**: 100 of 100 witnesses solve in exactly their recorded tune count through the experience core,
  and 100 of 100 levels re-solve to one solving setting, their certified fewest moves and their stored tunes
  within the work budget.
- **SC-R03G0409-002**: Each of at least 9 kinds of alteration is detected and named (one per kind of FR-003).
- **SC-R03G0409-003**: The golden set has 5 levels × 4 tiers plus the hero frame (21 frames); 21 of 21 equal their
  pinned digests on both runtimes; the runtimes differ by at most 2/255 per channel; 16 of 16 parity grids (4 part
  classes × 4 tiers) agree within 2/255.
- **SC-R03G0409-004**: The scripted session's 12 checkpoints equal the pinned transcript on iOS 27.2 and 26.5.
- **SC-R03G0409-005**: Over 12 cycles, every footprint reading of cycles 2 … 12 stays within 16 MB of cycle 1, and 0
  live GPU objects remain after each close and each warning.
- **SC-R03G0409-006**: Every Harmonic Archipelago test passes on the host, iOS 27.2 and iOS 26.5 (0 failures in each).
- **SC-R03G0409-007**: The local command runs all parts and exits 0 with one summary; CI's host part passes; Prism
  Symphony's, Ripple Clockwork's and Harmonic Helix's host regressions pass with every pinned result unchanged.
- **SC-R03G0409-008** {device}: after ImplementationLock-100, frame time and memory at each tier are recorded on D1–D3.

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
- **Invalid action:** the session includes a refused action (a stale tick) and checks that the digest is unchanged
  and the refusal is announced.
- **UI:** this feature changes no interface; the session reads the existing tutorial, status and watching values.
- **Limits:** 100 levels; 21 golden frames; 16 parity grids; 5 shader pins; 12 session checkpoints; 12 memory cycles.

## Counterexamples (real cases the feature must catch)

1. A shader edit that changes the held membrane's emissive core or the shared `vc/wave.glsl` shimmer: the membrane
   shader pin fails by name and the hero frame's digest changes (`hero`).
2. A curriculum edit that lowers ha-037's budget (7) below its tune count (4): the witness replay fails naming ha-037
   with the `budget` part.
3. A shared-piece change that alters Prism Symphony's, Ripple Clockwork's or Harmonic Helix's manifest reading: their
   golden test fails by frame key, so the regression of a fourth game cannot silently change the earlier ones.

## Impossible states

- A golden manifest or transcript written without the switch; a passing part that did not run; a session checkpoint
  compared against another runtime's transcript; a regression that edits a level, save or look; a second copy of a
  shared regression piece inside a game.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the solver, the curriculum compiler, the renderer, the
CPU shading twin or the stills comparison instead of calling them, if it copies Prism Symphony's, Ripple Clockwork's
or Harmonic Helix's regression pieces into Harmonic Archipelago instead of sharing them, or if it repeats an existing
test without adding a regression property (alteration detection, golden pinning, integration, memory or the summary
command).

## Exit gates

- Host tests (`swift test`) of any new shared piece and of the game, including witness replay, re-solve with
  uniqueness, alteration detection and the tier declaration; Prism Symphony's, Ripple Clockwork's and Harmonic Helix's
  host suites if a piece is lifted.
- Simulator tests on iOS 27.2 and 26.5 of every Harmonic Archipelago suite, the golden set, the session and the
  memory cycles; the golden stills compared across runtimes.
- The local regression command exits 0; script tests; API baseline and documented-API checks (if VisualCore changes);
  the reference regression in two chunks; docs.
- Device items (after ImplementationLock-100): frame time and memory per tier on D1–D3.
- Every exit gate is proven by a run-check attestation with exit 0 (never by a checkbox).

## Proposed files (not yet built)

- `HarmonicArchipelago/Core/HarmonicArchipelagoRegression.swift`: the catalog checker (witness, budget, fewest,
  tunes, unique, target, digest).
- `HarmonicArchipelago/Scene/HarmonicArchipelagoGolden.swift`: the golden set (levels, tiers, beat, size).
- `HarmonicArchipelago/ExperienceTests/Fixtures/golden-frames.json` and `session-transcript.json`.
- Tests: `CoreTests/HarmonicArchipelagoRegressionTests.swift`, `SceneTests/HarmonicArchipelagoGoldenTests.swift`,
  `ExperienceTests/HarmonicArchipelagoGoldenFrameTests.swift`, `HarmonicArchipelagoSessionTests.swift`,
  `HarmonicArchipelagoMemoryTests.swift`; parity grids extended in `HarmonicArchipelagoLookParityTests.swift`.
- `scripts/harmonic_archipelago_regression.py` (settings for the shared runner) and its script test.
- Shared (only if the plan's comparison finds a copy): a lifted piece in VisualCore or `scripts/`.

## Assumptions

- The curriculum, solver, renderer, CPU twin, input view, experience core and save of R03-G04-01 … 08 are the sources
  of truth; this feature adds checks, not rules.
- The 16 MB memory bound is a conservative simulator bound; device bounds come from the device campaign.
- GL output is byte-identical across the two simulator runtimes today (R03-G04-04 … 08 stills); the 2/255 limit
  allows a future runtime difference without hiding a real change.
- CI already runs the round-three host tests in its round-three host job.
