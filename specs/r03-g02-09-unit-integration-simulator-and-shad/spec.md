# Feature Specification: R03-G02-09 — Ripple Clockwork: Unit, integration, simulator and shader regression

**Feature Branch**: `r03-g02-09-unit-integration-simulator-and-shad` (spec directory only; work on `main`)

**Created**: 2026-12-03

**Status**: Draft

**Ledger gate**: R03-G02-09 (migration ledger, game feature of experience R03-G02) · FR-R03G0209-###,
SC-R03G0209-###, T-R03G0209-###

**Input**: the archived R03-G02-09 `/speckit-specify` prompt (round3.md line 2841) with the canonical overrides of the
invocation. Product intent: "Synchronize circular waves so particles hit target nodes at exact times." Feature
contract: "Make native app compile on all supported simulators, test real game states, generate goldens and capture
evidence." Math basis: u(t) = Σ Aᵢ sin(ωᵢ t + φᵢ) and 3D path sampling with quantized ratios and phases; solver
basis: bounded integer-frequency enumeration and adaptive swept-segment collision.

Canonical overrides:

- **Packaging (ADR-0009).** Experience R03-G02 inside the single VisualCore app. "Native app compile" means the game's
  package targets build and test on every supported simulator runtime (iOS 27.2 and 26.5); there is no per-game app
  target, bundle identifier, scheme or store listing. The app links the experience and registers it in the catalog
  only at its integration gate X-R03-G02.
- **Money.** Premium experience, unlocked by the shared USD 1.99 non-consumable through the shared purchase controller
  (tier `premium`). The game never asks the store. No advertising, analytics identifiers, subscriptions, consumables
  or accounts, ever.
- **Shared pieces (owner ruling 2026-12-03, maximal reuse).** The game-independent regression pieces Harmonic Helix
  built at R03-G01-09 are lifted into the shared packages and the shared scripts so Ripple Clockwork and Harmonic
  Helix use one implementation: the named regression failure, the golden frame set and its manifest checker, the
  shader source pins, the session transcript and the memory cycle bound, and the regression command runner. Harmonic
  Helix adopts them with its golden digests, session transcript, shader pins, curriculum digest and script output
  unchanged. Everything else shared (experience core contract, GL host, still encoder, stills comparison) is reused
  unchanged.
- **Device-only items:** frame time and memory per quality tier on D1–D3 after ImplementationLock-100. **Owner-only
  items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G02-07 (pass 2026-12-03): the tutorial, the level list, three hint levels, colour-independent clues,
    VoiceOver elements and the calm cues.
  - R03-G02-08 (pass 2026-12-03): the schema 2 save, checked-state restore, kept solutions and watching, offline
    completion of all 100 levels and the privacy audit.

## Clarifications

### Session 2026-12-03

Resolved autonomously (archived clarify prompt: deterministic behaviour, existing project patterns, recommended option
first). Public APIs read in code: `RippleClockworkSolver.defaultBudget` (1,000,000 visited nodes) and the curriculum
(Core), `ClockLookTable.standard` with four tiers 0 … 3 and `ClockPartClass` (Scene), `RippleClockworkLitDrawing`
(`gpuParts`, `releaseGPU()`, `render`) and `RippleClockworkShaders` (one vertex source and six expanded fragment
sources, class order matte, sheet, path, node, ring, particle) (Experience); Helix's `HelixRegression`,
`HelixGolden`, `HarmonicHelixGoldenFrameTests`, `HarmonicHelixSessionTests`, `HarmonicHelixMemoryTests` and
`scripts/harmonic_helix_regression.py`.

- Q: Which frames form the golden set, at what size? → A: as in Helix: one level per band (rc-001, rc-021, rc-041,
  rc-061, rc-081) at their witness settings, each at tiers 0 … 3, plus the hero frame rc-100 at its witness, tier 0: 21
  frames of the lit GL drawing with the ripple sheet at 256 × 256, tick 0, the R03-G02-05 framing; keys
  `<level>-t<tier>` and `hero` (Helix's format). The manifest (schema 1) stores each key and the SHA-256 of its RGBA
  bytes. Rejected: every level (2,100 frames, slow); a later tick (the particle's place at tick 0 is already pinned by
  the scene digests); a smaller size (hides the ring film and the sheet). Impact: FR-004, 005, 006; SC-003.
- Q: How is an alteration detected and named without editing the shipped data? → A: a pure checker in Core,
  `RippleRegression.check(catalog:digest:)`, returns shared regression failures (`level <id> <part>`, parts witness,
  budget, fewest, target, digest); the host test applies each catalog alteration kind to an in-memory copy and
  expects exactly the named failure; save byte and kept solution reuse the R03-G02-08 strict decode in a Scene host
  test. The 7 expanded shader sources (vertex and the six fragments, with the shared lighting include expanded) are
  pinned by SHA-256, so an edit of the game's shader or of the shared include is named before any frame is
  compared. Rejected: mutating files on disk (unsafe in a shared tree); pinning unexpanded sources (a shared include
  edit would pass unnamed). Impact: FR-003; SC-002.
- Q: What does the integration session do? → A: Helix's 12 checkpoints in Ripple's terms on one simulator host:
  fresh prepare; tutorial step 1; a refused stale tick; a ring twist by touch through the input view; a set by
  VoiceOver increment; a commit (blocked); undo; the solving commit of rc-001; save; restore into a new core and view;
  watch start; watch to the end and stop. Each checkpoint records its name, the core digest, the SHA-256 of a
  128 × 128 lit frame and the accessibility value of the status element in `session-transcript.json` (schema 1),
  written only with `VC_WRITE_GOLDENS=1`. Rejected: a UI test through the app (the app links the game only at
  X-R03-G02); random play (not reproducible). Impact: FR-007; SC-004.
- Q: Where do the shared regression pieces live, and how does Helix keep its results? → A: the named failure and the
  golden frame set (key, level, tier, tick, size; band levels × tiers plus hero) in `VisualCoreExperience`, because
  the shipped Core and Scene modules return and declare them; the manifest checker (schema, missing, unknown,
  duplicate, digest mismatch by key), the shader source pins, the session transcript (decode, compare by checkpoint,
  write) and the memory cycle bound in `VisualCoreTestSupport`; the runner (parts, runtime check, tee, first failing
  test, one summary) in `scripts/experience_regression.py`. Helix keeps its public names as type aliases or thin
  wrappers, and its fixtures, pins and script output are not regenerated: its tests pass against the same committed
  bytes. Rejected: a copy per game (owner ruling 2026-12-03); moving the fixtures (Helix bytes unchanged). Impact:
  FR-012; SC-007; counterexample 3.
- Q: How are memory and GPU objects measured so the result is not noise? → A: as in Helix: 12 cycles of open (seed 0,
  rc-001), draw 3 frames at tier 0, a memory warning, draw 1 frame, close; the lit and geometry drawings' `gpuParts`
  are 0 after each warning and close; the footprint after each cycle stays within 16 MB of cycle 1 only when the
  suite runs in its own process (`TEST_RUNNER_RIPPLE_CLOCKWORK_MEMORY_ISOLATED=1`, set by the regression command);
  the GPU object checks always apply. Rejected: a fixed absolute bound (simulator noise). Impact: FR-009; SC-005.

## Product meaning

A player who bought the premium unlock gets a Ripple Clockwork that keeps working: every one of the 100 clockworks
stays solvable in its stated number of moves, the particle still meets each node at its tick, the picture does not
drift from what the rules say, the game opens, plays and closes repeatedly without growing, and every later change to
the app is checked against the same evidence before it ships. This feature adds no rule and no visual; it adds the
regression that guards them, built from pieces every later game reuses.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every clockwork stays solvable as certified (Priority: P1)

A player can trust that each of the 100 levels can be timed within its move allowance and that the stated fewest
moves is true, after any change to the code.

**Why this priority**: an unwinnable level or a wrong "fewest moves" is the worst failure a puzzle can ship.

**Independent Test**: the regression replays each stored witness through the experience core and re-solves each level;
any difference from the certified record fails with the level id and the part that differs.

**Acceptance Scenarios**:

1. **Given** the 100 stored levels and witnesses, **When** the regression runs, **Then** each witness, played as the
   player would (open, turns, sets and shifts, commit), solves its level in exactly its recorded moves, and the solver
   finds exactly the certified fewest moves within its default work budget.
2. **Given** an altered level, witness, curriculum digest or save, **When** the regression runs, **Then** it fails and
   names the level and the altered part, and no other level fails.

### User Story 2 - The picture does not drift (Priority: P1)

The path, gear rings, nodes, forbidden capsules, particle and ripple sheet the player sees stay where the rules put
them, in the right colours, at every quality tier, so a later shader or geometry change cannot silently move or
recolour them.

**Why this priority**: a node drawn off the path tells the player a timing is met when it is not.

**Independent Test**: a fixed golden set of frames (levels × tiers plus the hero frame) is rendered by the real GL
renderer on both simulator runtimes; each frame's SHA-256 equals its pinned value and the GPU shading agrees with the
CPU shading twin within the stated tolerance on every part class and tier.

**Acceptance Scenarios**:

1. **Given** the golden set, **When** the frames are rendered on iOS 27.2 and 26.5, **Then** each frame equals its
   pinned digest and the two runtimes differ by at most 2/255 per channel; the GPU shading agrees with its CPU twin
   within 2/255 (the R03-G02-05 bound) on the parity grid of every part class at every tier.
2. **Given** a change to a shader, the look table or the geometry, **When** the regression runs, **Then** a shader pin
   or a pinned frame digest no longer matches and the regression fails, naming the shader or the frame, until the
   baseline is regenerated on purpose with an explicit switch.

### User Story 3 - A real session works end to end (Priority: P1)

A player opens the game, reads the tutorial, twists a gear ring by touch, sees the solve, leaves, comes back and
watches the kept solution, and every layer (rules, scene, input, drawing, save) agrees at each step.

**Why this priority**: units that pass alone can still disagree when joined; the player only sees the joined game.

**Independent Test**: on the simulator, a scripted session drives the input view, the experience core and the
drawing together through 12 checkpoints; at each checkpoint the core digest, the drawn frame digest and the
accessibility value are recorded and must equal the pinned session transcript.

**Acceptance Scenarios**:

1. **Given** the scripted session, **When** it runs on iOS 27.2 and 26.5, **Then** all 12 checkpoints equal the
   pinned transcript on both runtimes.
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

### User Story 5 - The checks run on every change, for both games, from one implementation (Priority: P2)

The project's continuous integration runs the host part of the regression on every push, one documented local
command per game runs the host and simulator parts with one summary, and Harmonic Helix's regression runs through
the same shared pieces with unchanged results, so a regression is caught before any later gate is recorded and the
next game writes settings, not a new runner.

**Independent Test**: each game's local command runs every part and prints one summary line per part and a total; CI
runs the host part and fails on any failure; Helix's regression, script tests and pins pass unchanged after the lift.

**Acceptance Scenarios**:

1. **Given** a clean tree, **When** Ripple's local command runs, **Then** it reports host, iOS 27.2, iOS 26.5,
   memory and stills parts as passing and exits 0 (a package part joins at R03-G02-10 with Ripple's manifest).
2. **Given** one failing part or a runtime that is not installed, **When** the local command runs, **Then** it names
   the part and exits non-zero.
3. **Given** the shared pieces, **When** Helix's regression runs, **Then** its 21 golden digests, 12 session
   checkpoints, shader pins and summary format equal those recorded at R03-G01-09.

### Edge Cases

- **A baseline that must change on purpose** (a deliberate visual change): regeneration is an explicit environment
  switch, never automatic, and the new digests are committed with the change.
- **A solver that exceeds its work budget:** the check fails with the level id (`undecided`) instead of hanging.
- **A tier whose detail differs:** each tier has its own golden frames and its own parity grids.
- **Memory noise:** the bound applies after a warm-up cycle and to growth relative to cycle 1, not to one sample.
- **A slower CI runner:** no wall-clock assertion runs on CI; bounds are counted in solver work, not seconds.
- **A missing, unreadable or incomplete golden manifest or transcript** (a frame without a digest, an unknown frame, a
  duplicate key, a schema other than 1): the regression fails naming the file and the frame.
- **A simulator runtime that is not installed:** the local command reports that part as not run (never as passed) and
  exits non-zero.
- **A particle that meets a node at the wrong tick** after a change: the witness replay fails naming the level and
  the `witness` part, and the hero or band frame digest changes.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0209-001**: The regression MUST replay each of the 100 stored witnesses through the experience core (open,
  dial and selector moves at ticks 0, 1, 2, …, then a commit) to a solve in exactly its recorded moves.
- **FR-R03G0209-002**: The regression MUST re-solve each of the 100 levels and require exactly the certified fewest
  moves within the solver's default work budget (1,000,000 visited search nodes); an undecided result fails by level.
- **FR-R03G0209-003**: Each kind of alteration (level geometry, budget, witness move, node target, curriculum digest,
  save byte, kept solution, golden frame, shader source) MUST make the regression fail and name the item and the part:
  the named failure is present and no other item fails. The five catalog kinds are checked on the host (Core), save
  byte and kept solution on the host (Scene), golden frame and shader source on the simulator (Experience).
- **FR-R03G0209-004**: A golden set of frames (one level per band × all four quality tiers, plus the hero frame) MUST
  be rendered by the real GL renderer, with each frame's SHA-256 pinned in a manifest in the repository.
- **FR-R03G0209-005**: Golden frames rendered on iOS 27.2 and 26.5 MUST equal their pinned digests and differ by at
  most 2/255 per channel between runtimes. The GPU shading MUST agree with the CPU shading twin within 2/255 per 8-bit
  channel on the 64 × 64 parity grid of each part class (path, particle, node, ring, matte, sheet) at each of the 4
  tiers, the sheet at height s = 0 (24 grids; R03-G02-05 covered tier 0 and the ring at
  tier 3).
- **FR-R03G0209-006**: Regenerating a golden baseline or a session transcript MUST need an explicit environment
  switch; a run without it never writes a manifest or transcript.
- **FR-R03G0209-007**: A scripted session MUST drive input, core, drawing and save together through 12 checkpoints and
  compare each checkpoint's core digest, frame digest and accessibility value with a pinned transcript.
- **FR-R03G0209-008**: The experience core MUST declare four quality tiers (as many as the look table) and accept a
  tier change without changing its digest.
- **FR-R03G0209-009**: 12 open-draw-warn-close cycles MUST keep footprint growth within 16 MB of cycle 1 (checked when
  the suite runs in its own process) and leave no live GPU object of the game (the lit and geometry drawings'
  `gpuParts` are 0) after each close and each memory warning.
- **FR-R03G0209-010**: Every game target and test target MUST build and its tests pass on iOS 27.2 and 26.5 and on the
  macOS host (host-testable targets).
- **FR-R03G0209-011**: One documented local command MUST run the host, both simulator, memory and stills parts
  with one summary, and CI MUST run the host part on every push.
- **FR-R03G0209-012**: The game-independent regression pieces (named failure, golden frame set and manifest checker,
  shader source pins, session transcript, memory cycle bound, regression command runner) MUST live in the shared
  packages or shared scripts, used by both Ripple Clockwork and Harmonic Helix, with Helix's pinned results unchanged;
  the regression MUST be deterministic (fixed seeds, no clock, no random source), short (each test under 10 seconds on
  the host) and MUST NOT change either game's rules, levels, saves or look.

### Input schema (proposal)

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `VC_WRITE_GOLDENS` | environment switch | unset | Regenerate the golden manifest and transcript (explicit). |
| `VC_WRITE_STILLS` | directory | unset | Write the golden and session stills as PNG files for comparison. |
| `--only` | part name | all | Run one part of the local command (host, sim27, sim26, memory, stills). |
| `RIPPLE_CLOCKWORK_MEMORY_ISOLATED` | environment switch | unset | Apply the 16 MB bound (own process). |

On the simulator each switch is passed with the `TEST_RUNNER_` prefix.

### Key Entities

- **Solver fixture**: a catalog level, its witness, its certified fewest moves and its curriculum digest.
- **Regression failure** (shared): an item (a level id, `catalog`, a frame key or a shader name) and a part, ordered.
- **Golden frame** (shared): a key, a level, a quality tier, a tick and a size, with its pinned SHA-256.
- **Golden manifest** (shared): schema 1, the list of golden frames and digests, regenerated only on purpose.
- **Session transcript** (shared): 12 checkpoints, each with a name, a core digest, a frame digest and an
  accessibility value.
- **Memory cycle** (shared bound): one open, draw, warn and close with the footprint and live GPU object count after
  it.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0209-001**: 100 of 100 witnesses solve in exactly their recorded moves through the experience core, and
  100 of 100 levels re-solve to their certified fewest moves within the work budget.
- **SC-R03G0209-002**: Each of at least 9 kinds of alteration is detected and named (one per kind of FR-003).
- **SC-R03G0209-003**: The golden set has 5 levels × 4 tiers plus the hero frame (21 frames); 21 of 21 equal their
  pinned digests on both runtimes; the runtimes differ by at most 2/255 per channel; 24 of 24 parity grids (6 part
  classes × 4 tiers) agree within 2/255.
- **SC-R03G0209-004**: The scripted session's 12 checkpoints equal the pinned transcript on iOS 27.2 and 26.5.
- **SC-R03G0209-005**: Over 12 cycles, every footprint reading of cycles 2 … 12 stays within 16 MB of cycle 1, and 0
  live GPU objects remain after each close and each warning.
- **SC-R03G0209-006**: Every game test of both games passes on the host, iOS 27.2 and iOS 26.5 (0 failures in each).
- **SC-R03G0209-007**: Both games' local commands run all parts and exit 0 with one summary; Helix's 21 digests, 12
  checkpoints and shader pins are byte-identical to R03-G01-09 and its script tests pass unchanged; CI's host part
  passes.
- **SC-R03G0209-008** {device}: after ImplementationLock-100, frame time and memory at each tier are recorded on D1–D3.

## Non-functional guardrails

- Deterministic: fixed seeds; no clock, random source, network or device state in any check.
- Short: each host test under 10 seconds (measured locally, not asserted on CI); simulator parts under 540 s each.
- Code-only visuals: goldens are frames of the GL renderer and CPU descriptions, never mockups or stored art.
- Shared changes are additive: new public declarations with `///` docs, an API baseline update, tests and the
  seven-step ProjectM reference regression in two chunks.
- GLSL 3 portability: no shader changes; the shader sources are pinned so that any later edit is named.

## Replay, invalid actions, UI and limits

- **Replay strategy:** witnesses replay as player actions through the experience core; the session replays scripted
  input events through the input view; both compare against pinned digests.
- **Invalid action:** the session includes a refused action (a stale tick) and checks that the digest is unchanged
  and the refusal is announced.
- **UI:** this feature changes no interface; the session reads the existing tutorial, status and watching values.
- **Limits:** 100 levels; 21 golden frames; 24 parity grids; 12 session checkpoints; 12 memory cycles.

## Counterexamples (real cases the feature must catch)

1. A shader edit that changes the iridescent ring film: the ring shader pin fails by name and the hero frame's digest
   changes (`hero`).
2. A curriculum edit that lowers rc-037's budget below its fewest moves: the witness replay fails naming rc-037.
3. A shared-piece change that alters Helix's manifest reading: Helix's golden test fails by frame key, so the lift
   cannot silently change the earlier game.

## Impossible states

- A golden manifest or transcript written without the switch; a passing part that did not run; a session checkpoint
  compared against another runtime's transcript; a regression that edits a level, save or look; a second copy of a
  shared regression piece inside a game.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the solver, the curriculum compiler, the renderer, the
CPU shading twin or the stills comparison instead of calling them, if it copies Helix's regression pieces into
Ripple instead of sharing them, or if it repeats an existing test without adding a regression property (alteration
detection, golden pinning, integration, memory or the summary command).

## Exit gates

- Host tests (`swift test`) of the shared pieces and of both games, including witness replay, re-solve, alteration
  detection and the tier declaration.
- Simulator tests on iOS 27.2 and 26.5 of every Ripple suite, the golden set, the session and the memory cycles; the
  golden stills compared across runtimes; Helix's regression on both runtimes.
- Both local regression commands exit 0; script tests; API baseline and documented-API checks; the reference
  regression in two chunks; docs.
- Device items (after ImplementationLock-100): frame time and memory per tier on D1–D3.
- Every exit gate is proven by a run-check attestation with exit 0 (never by a checkbox).

## Proposed files (not yet built)

- Shared (proposal): `VisualCoreTestSupport` gains the regression failure, golden frame set and manifest checker,
  shader source pins, session transcript and memory cycle bound; `scripts/experience_regression.py` holds the runner.
- `RippleClockwork/Core/RippleClockworkRegression.swift`: the catalog checker.
- `RippleClockwork/Scene/RippleClockworkGolden.swift`: the golden set (levels, tiers, tick, size).
- `RippleClockwork/ExperienceTests/Fixtures/golden-frames.json` and `session-transcript.json`.
- Tests: `CoreTests/RippleClockworkRegressionTests.swift`, `SceneTests/RippleClockworkGoldenTests.swift`,
  `ExperienceTests/RippleClockworkGoldenFrameTests.swift`, `RippleClockworkSessionTests.swift`,
  `RippleClockworkMemoryTests.swift`; parity grids extended in `RippleClockworkLookParityTests.swift`.
- `scripts/ripple_clockwork_regression.py` (settings only) and its script test; Helix's script reduced to settings.

## Assumptions

- The curriculum, solver, renderer, CPU twin, input view and experience core of R03-G02-01 … 08 are the sources of
  truth; this feature adds checks, not rules.
- The 16 MB memory bound is a conservative simulator bound; device bounds come from the device campaign.
- GL output is byte-identical across the two simulator runtimes today (R03-G02-04 … 08 stills); the 2/255 limit
  allows a future runtime difference without hiding a real change.
- CI already runs the round-three host tests in its round-three host job.
