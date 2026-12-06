# Feature Specification: R03-G06-09 — Gradient Locksmith: Unit, integration, simulator and shader regression

**Feature Branch**: `r03-g06-09-unit-integration-simulator-and-shad` (spec directory only; work on `main`)

**Created**: 2026-12-06

**Status**: Draft

**Ledger gate**: R03-G06-09 (migration ledger, game feature of experience R03-G06) · FR-R03G0609-###,
SC-R03G0609-###, T-R03G0609-###

**Input**: the archived R03-G06-09 `/speckit-specify` prompt (round3.md line 7101) with the canonical overrides of the
invocation. Product intent: "Rotate color wheels around a 3D lock until matching hues align." Feature contract: "Make
native app compile on all supported simulators, test real game states, generate goldens and capture evidence." Math
basis: a discrete hue index h in Z_12 with the edge transfer h_next = (h + δ) mod 12 and a secondary glyph code; solver
basis: constraint propagation and backtracking with a uniqueness proof.

Canonical overrides:

- **Packaging (ADR-0009).** Experience R03-G06 inside the single VisualCore app. "Native app compile" means the game's
  package targets build and test on every supported simulator runtime (iOS 27.2 and 26.5); there is no per-game app
  target, bundle identifier, scheme or store listing. The app links the experience and registers it in the catalog
  only at its integration gate X-R03-G06.
- **Money.** Premium experience, unlocked by the shared USD 1.99 non-consumable through the shared purchase controller
  (tier `premium`). The game never asks the store. No advertising, analytics identifiers, subscriptions, consumables
  or accounts, ever.
- **Shared pieces (owner ruling 2026-12-03, maximal reuse).** The regression pieces lifted at R03-G02-09 …
  R03-G05-09 are reused unchanged: the named regression failure, the catalog check with its witness replay and the
  golden frame set (VisualCoreExperience); the regression fixtures, expectations, curriculum and bands, the golden
  manifest checker and golden frame suite, the shader source pins, session transcript and checkpoint, the puzzle
  session script, tail and hosting, the parity grid and the footprint cycle loop (VisualCoreTestSupport); the golden
  frame renderer and shot (VisualCoreRendering) and the experience shell kit (VisualCoreExperienceHost); and the
  regression command runner (`scripts/experience_regression.py`). Any further piece that Gradient Locksmith would
  otherwise copy from Color Alchemy Spires', Harmonic Archipelago's, Prism Symphony's, Ripple Clockwork's or Harmonic
  Helix's regression is lifted into the shared packages, and the earlier games keep their pinned results byte for byte.
- **Device-only items:** frame time and memory per quality tier on D1–D3 after ImplementationLock-100. **Owner-only
  items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G06-07 (pass 2026-12-06): the four-step tutorial, eight idea cards, `LockProgress`, the level list, status
    sentences, the three-level hint ladder over the solver witness, the colour-independent clues, the wheel clash clause
    and the comfort mapping.
  - R03-G06-08 (pass 2026-12-06): the schema 2 save (`r03-g06` codes), checked restore through the drive-tree closed
    form, kept solutions and watching, offline completion of all 100 levels and the privacy audit, on the shared
    `PuzzleExperienceCore` with 12 controls and four quality tiers; the shared `BundledCatalogCache` and the
    `PlayRestoreCheck` counter and status verdicts.

## Clarifications

### Session 2026-12-06 (specify)

Facts read in the committed code (public APIs the regression stands on):
`GradientLocksmithSolver.solve(_:start:budget:)`
with `defaultBudget` 1,000,000 and `LockWitness` (target, turns, changedWheels, openingSettings, work, contrast,
certificate); the curriculum's 100 entries (index, band, level with its turn budget, target, turns, turnCount,
changedWheels, openingSettings, contrast, idea, note, palette, variety), bands starting at gl-001, gl-021, gl-041,
gl-061 and gl-081 and the hero gl-100 (Core); `LockLookTable` with four tiers 0 … 3 and `LockPartClass` (glass 0,
silver 1, gold 2, stem 3, ring 4, dim 5, belt 6, hubOpen 7, hubClosed 8; the backdrop is shaded apart),
`GradientLocksmithExperienceCore.qualityTiers` 4 and its 12 control ids (Scene); `GradientLocksmithLitDrawing`
(`setBeat`, `setLook`, `setHighlight`, `setClues`, `setCelebration`, `update(offsets:)`, `gpuParts`, `releaseGPU()`)
and `GradientLocksmithGeometryDrawing` (`gpuParts`, `releaseGPU()`), `GradientLocksmithShaders` (two vertex stages,
`gradient-locksmith-lit.vert` and `gradient-locksmith-backdrop.vert`, and twelve fragment programs: wheel, pins, belt,
hub, backdrop, the wheel, pins and belt highlight variants, the wheel and pins clue variants and the wheel and pins
highlight-clue variants) and `GradientLocksmithInputView` (touch drags of a free wheel, an adjustable element per wheel
whose increment and decrement turn it, a static element per pin) (Experience). Curriculum fact for a counterexample:
gl-037 has turn budget 8 and a certified turn count of 5.

### Session 2026-12-06 (clarify)

Resolved autonomously (archived clarify prompt: deterministic behaviour, existing project patterns, recommended option
first). Curriculum facts read: gl-001 has turn budget 5 and one certified turn (wheel 1 by +1, one changed wheel);
gl-100 has turn budget 14 and 12 certified turns over three changed wheels. The five earlier games' session tests are
516 … 612 lines each on the shared `PuzzleSessionScript`, `PuzzleSessionTail` and `PuzzleSessionHosting`.

- Q: Which frames form the golden set, at what size? → A: as in Color Alchemy Spires: one level per band (gl-001,
  gl-021, gl-041, gl-061, gl-081) at their stored target settings, each at tiers 0 … 3, plus the hero frame gl-100 at
  its target, tier 0: 21 frames of the lit GL drawing without the glow pass at 256 × 256, beat 0, clues off, no
  highlight, no celebration, the R03-G06-05 framing; keys `<level>-t<tier>` and `hero`, in the shared manifest (schema
  1, SHA-256 of the RGBA bytes). Rejected: every level (2,100 frames, slow); frames with the shared glow graph (a
  shared post-process already pinned by its own tests); a later beat (belt travel and ring pulse are pinned by the
  parity grids at beats 0 and 120). Impact: FR-004, 005, 006; SC-003.
- Q: How is an alteration detected and named without editing the shipped data? → A: a pure checker in Core,
  `LockRegression.check(catalog:digest:)` on the shared `RegressionCheck`, returns the shared regression failures
  (`level <id> <part>`, parts witness, budget, fewest, moves, unique, target, digest; `moves` compares the solver's
  turn list with the stored one, since the stored turns are what the replay plays; `fewest` compares the turn count
  and the changed-wheel count); the host test applies each catalog alteration kind to an in-memory copy and expects
  exactly the named failure; save byte and kept solution reuse the R03-G06-08 strict restore in a Scene host test.
  The 14 expanded shader sources (the two vertex stages and the twelve fragment programs, with the shared includes
  expanded) are pinned by SHA-256 through the shared shader source pins. Rejected: mutating files on disk (unsafe in a
  shared tree); pinning unexpanded sources (a shared include edit would pass unnamed). Impact: FR-003; SC-002;
  counterexamples 1 and 2.
- Q: What does the integration session do? → A: Spires' 12 checkpoints in Locksmith's terms on one simulator host:
  fresh prepare (gl-001); tutorial step 1; a refused stale tick; a turn of wheel 1 by one sector against the solving
  direction by a touch drag through the input view; a further turn of wheel 1 by the VoiceOver decrement of its
  adjustable element; a commit that does not open (the status names the first failure); undo; restart, the solving
  turn and commit of gl-001; save; restore into a new core and view; watch start; watch to the end and stop. Each
  checkpoint records its name, the core digest, the SHA-256 of a 128 × 128 lit frame (beat 0) and the accessibility
  value of the status element in `session-transcript.json` (schema 1), written only with `VC_WRITE_GOLDENS=1`.
  Rejected: a UI test through the app (the app links the game only at X-R03-G06); random play (not reproducible).
  Impact: FR-007; SC-004.
- Q: Which pieces are shared, and is anything new lifted? → A: the shared pieces of R03-G02-09 … R03-G05-09 are used
  unchanged; Gradient Locksmith adds only its own settings and fixtures. The plan compares Spires' regression files
  read-only with the four earlier games' (the round-three copy check over Regression, Golden, GoldenFrame, Session,
  Memory and LookParity files); any body a sixth game would copy is lifted into the shared packages with the five
  games' committed fixtures, pins and outputs unchanged byte for byte. Rejected: a copy in Locksmith (owner ruling
  2026-12-03); regenerating the earlier games' fixtures. Impact: FR-012; SC-007; counterexample 3.
- Q: How are memory and GPU objects measured so the result is not noise? → A: as in Spires: 12 cycles of open (seed
  0, gl-001), draw 3 frames at tier 0, a memory warning, draw 1 frame, close, through the shared `FootprintCycles`
  loop; the lit and geometry drawings' `gpuParts` are 0 after each warning and close; the footprint after each cycle
  stays within 16 MB of cycle 1 only when the suite runs in its own process
  (`TEST_RUNNER_GRADIENT_LOCKSMITH_MEMORY_ISOLATED=1`, set by the regression command); the GPU object checks always
  apply. Rejected: a fixed absolute bound (simulator noise). Impact: FR-009; SC-005.

## Product meaning

A player who bought the premium unlock gets a Gradient Locksmith that keeps working: every one of the 100 locks stays
openable within its turn budget with exactly one opening setting of its wheels, the pin rings glow in the hues the
rules give them and stay dim where the hues do not align, the picture does not drift, the game opens, plays and closes
repeatedly without growing, and every later change to the app is checked against the same evidence before it ships.
This feature adds no rule and no visual; it adds the regression that guards them, written against the shared pieces.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every lock stays openable as certified (Priority: P1)

A player can trust that each of the 100 levels can be opened within its turn budget, that it has exactly one opening
setting and that the stated fewest turns are true, after any change to the code.

**Why this priority**: an unopenable lock, a second opening setting or a wrong "fewest turns" is the worst failure a
puzzle can ship.

**Independent Test**: the regression replays each stored witness through the experience core and re-solves each
level; any difference from the certified record fails with the level id and the part that differs.

**Acceptance Scenarios**:

1. **Given** the 100 stored levels and witnesses, **When** the regression runs, **Then** each witness, played as the
   player would (open, the stored turns in order, commit), opens its lock with exactly its recorded turn count spent,
   and the solver finds exactly one opening setting equal to the stored target, the certified turn list and the
   certified changed-wheel count within its default work budget.
2. **Given** an altered level, witness, curriculum digest or save, **When** the regression runs, **Then** it fails and
   names the level and the altered part, and no other level fails.

### User Story 2 - The picture does not drift (Priority: P1)

The tinted glass blocks of the wheels with their thin-film sheen, the silver handles and gold teeth, the pin stems,
the glowing held rings and the dim unheld pegs, the amber belts and the hub that glows only when the lock is open stay
where the rules put them, in the colours the look gives them, at every quality tier, so a later shader or geometry
change cannot silently move, recolour or relight them.

**Why this priority**: a pin ring drawn glowing while its hues do not align tells the player a lock is open when it is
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

A player opens the game, reads the tutorial, turns a wheel by touch and by VoiceOver, checks the lock, leaves, comes
back and watches the kept solution, and every layer (rules, scene, input, drawing, save) agrees at each step.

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
host part and fails on any failure; the five earlier round-three games' regressions pass unchanged.

**Acceptance Scenarios**:

1. **Given** a clean tree, **When** Gradient Locksmith's local command runs, **Then** it reports host, iOS 27.2,
   iOS 26.5, memory and stills parts as passing and exits 0 (a package part joins at R03-G06-10 with the game's
   manifest).
2. **Given** one failing part or a runtime that is not installed, **When** the local command runs, **Then** it names
   the part and exits non-zero.
3. **Given** any piece lifted by this feature, **When** the five earlier games' host regressions run, **Then** their
   golden digests, session checkpoints, shader pins and catalog failures equal the committed ones.

### Edge Cases

- **A baseline that must change on purpose** (a deliberate visual change): regeneration is an explicit environment
  switch, never automatic, and the new digests are committed with the change.
- **A solver that exceeds its work budget:** the check fails with the level id (`undecided`) instead of hanging.
- **A second opening setting** after a change (a removed pin or a changed gear ratio): the re-solve fails naming the
  level and the `unique` part.
- **A geared turn:** one turn moves every follower of the drive tree; the replay plays the stored turns, so the
  followers' offsets come from the rules, never from the witness.
- **A tier whose detail differs** (arc steps, tooth count, sphere segments): each tier has its own golden frames and
  its own parity grids.
- **A travelling belt or a pulsing ring:** the replay and the frames use beat 0, so the motion is checked by the parity
  grids at fixed beats, not by a moving frame.
- **Memory noise:** the bound applies after a warm-up cycle and to growth relative to cycle 1, not to one sample.
- **A slower CI runner:** no wall-clock assertion runs on CI; bounds are counted in solver work, not seconds.
- **A missing, unreadable or incomplete golden manifest or transcript** (a frame without a digest, an unknown frame, a
  duplicate key, a schema other than 1): the regression fails naming the file and the frame.
- **A simulator runtime that is not installed:** the local command reports that part as not run (never as passed) and
  exits non-zero.
- **A hub drawn open while a pin's hues differ** after a change: the witness replay or the judgement fails naming the
  level, and the band or hero frame digest changes.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0609-001**: The regression MUST replay each of the 100 stored witnesses through the experience core (open,
  the stored turns at ticks 0, 1, 2, …, then a commit) to an open lock with exactly its recorded turn count spent,
  within the level's turn budget.
- **FR-R03G0609-002**: The regression MUST re-solve each of the 100 levels from its start and require exactly one
  opening setting equal to the stored target, a turn list equal to the stored turns and the stored changed-wheel
  count, within the solver's default work budget (1,000,000 visited search nodes); an undecided result fails by level.
- **FR-R03G0609-003**: Each kind of alteration (level layout, budget, witness target, witness turns, curriculum digest,
  save byte, kept solution, golden frame, shader source) MUST make the regression fail and name the item and the part:
  the named failure is present and no other item fails. The five catalog kinds are checked on the host (Core), save
  byte and kept solution on the host (Scene), golden frame and shader source on the simulator (Experience).
- **FR-R03G0609-004**: A golden set of frames (one level per band × all four quality tiers, plus the hero frame) MUST
  be rendered by the real GL renderer (the lit drawing without the glow pass, 256 × 256, beat 0, at the stored target
  setting), with each frame's SHA-256 pinned in a manifest in the repository.
- **FR-R03G0609-005**: Golden frames rendered on iOS 27.2 and 26.5 MUST equal their pinned digests and differ by at
  most 2/255 per channel between runtimes. The GPU shading MUST agree with the CPU shading twin within 2/255 per 8-bit
  channel on the 64 × 64-cell parity grid of each part class (glass, silver, gold, stem, ring, dim, belt, hub open,
  hub closed) at each of the 4 tiers (36 grids, every cell compared).
- **FR-R03G0609-006**: Regenerating a golden baseline or a session transcript MUST need an explicit environment
  switch; a run without it never writes a manifest or transcript.
- **FR-R03G0609-007**: A scripted session MUST drive input, core, drawing and save together through 12 checkpoints and
  compare each checkpoint's core digest, frame digest and accessibility value with a pinned transcript.
- **FR-R03G0609-008**: The experience core MUST declare four quality tiers (as many as the look table) and accept a
  tier change without changing its digest.
- **FR-R03G0609-009**: 12 open-draw-warn-close cycles MUST keep footprint growth within 16 MB of cycle 1 (checked when
  the suite runs in its own process) and leave no live GPU object of the game (the lit and geometry drawings' GPU
  part counts are 0) after each close and each memory warning.
- **FR-R03G0609-010**: Every game target and test target MUST build and its tests pass on iOS 27.2 and 26.5 and on the
  macOS host (host-testable targets).
- **FR-R03G0609-011**: One documented local command MUST run the host, both simulator, memory and stills parts with one
  summary, and CI MUST run the host part on every push.
- **FR-R03G0609-012**: The regression MUST use the shared regression pieces unchanged (additions only: no shared
  signature or output changes); any game-independent piece it needs that one of the five earlier round-three games
  holds as game code MUST be lifted into the shared packages or scripts with those games' pinned results unchanged.
  The regression MUST be deterministic (fixed seeds, no clock, no random source), short (each test under 10 seconds on
  the host) and MUST NOT change the game's rules, levels, saves or look.

### Input schema (proposal)

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `VC_WRITE_GOLDENS` | environment switch | unset | Regenerate the golden manifest and transcript (explicit). |
| `VC_WRITE_STILLS` | directory | unset | Write the golden and session stills as PNG files for comparison. |
| `--only` | part name | all | Run one part of the local command (host, sim27, sim26, memory, stills). |
| `GRADIENT_LOCKSMITH_MEMORY_ISOLATED` | environment switch | unset | Apply the 16 MB bound (own process). |

On the simulator each switch is passed with the `TEST_RUNNER_` prefix.

### Key Entities

- **Solver fixture**: a catalog level, its witness target and turns, its certified turn count and changed-wheel
  count, its uniqueness and its curriculum digest.
- **Regression failure** (shared): an item (a level id, `catalog`, a frame key or a shader name) and a part, ordered.
- **Golden frame** (shared): a key, a level, a quality tier, a beat and a size, with its pinned SHA-256.
- **Golden manifest** (shared): schema 1, the list of golden frames and digests, regenerated only on purpose.
- **Session transcript** (shared): 12 checkpoints, each with a name, a core digest, a frame digest and an
  accessibility value.
- **Memory cycle** (shared loop): one open, draw, warn and close with the footprint and live GPU object count after
  it.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0609-001**: 100 of 100 witnesses open their locks with exactly their recorded turn count through the
  experience core, and 100 of 100 levels re-solve to one opening setting, their stored turns and their stored
  changed-wheel count within the work budget.
- **SC-R03G0609-002**: Each of at least 9 kinds of alteration is detected and named (one per kind of FR-003).
- **SC-R03G0609-003**: The golden set has 5 levels × 4 tiers plus the hero frame (21 frames); 21 of 21 equal their
  pinned digests on both runtimes; the runtimes differ by at most 2/255 per channel; 36 of 36 parity grids (9 part
  classes × 4 tiers) agree within 2/255.
- **SC-R03G0609-004**: The scripted session's 12 checkpoints equal the pinned transcript on iOS 27.2 and 26.5.
- **SC-R03G0609-005**: Over 12 cycles, every footprint reading of cycles 2 … 12 stays within 16 MB of cycle 1, and 0
  live GPU objects remain after each close and each warning.
- **SC-R03G0609-006**: Every Gradient Locksmith test passes on the host, iOS 27.2 and iOS 26.5 (0 failures in each).
- **SC-R03G0609-007**: The local command runs all parts and exits 0 with one summary; CI's host part passes; the five
  earlier round-three games' host regressions pass with every pinned result unchanged.
- **SC-R03G0609-008** {device}: after ImplementationLock-100, frame time and memory at each tier are recorded on D1–D3.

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
- **Limits:** 100 levels; 21 golden frames; 36 parity grids; 14 shader pins (two vertex stages and twelve fragment
  programs); 12 session checkpoints; 12 memory cycles.

## Counterexamples (real cases the feature must catch)

1. A shader edit that changes the held pin ring's emissive core or a shared include it expands (`vc/fit.glsl`,
   `vc/radial.glsl`, `vc/hueclue.glsl`): the pins program's shader pin fails by name and the hero frame's digest
   changes (`hero`, gl-100 drawn open with its rings glowing).
2. A curriculum edit that lowers gl-037's turn budget (8) below its turn count (5): the witness replay fails naming
   gl-037 with the `budget` part.
3. A shared-piece change that alters Color Alchemy Spires', Harmonic Archipelago's, Prism Symphony's, Ripple
   Clockwork's or Harmonic Helix's manifest reading: their golden test fails by frame key, so the regression of a sixth
   game cannot silently change the earlier ones.

## Impossible states

- A golden manifest or transcript written without the switch; a passing part that did not run; a session checkpoint
  compared against another runtime's transcript; a regression that edits a level, save or look; a second copy of a
  shared regression piece inside a game.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the solver, the curriculum compiler, the renderer, the
CPU shading twin or the stills comparison instead of calling them, if it copies an earlier game's regression pieces
into Gradient Locksmith instead of sharing them, or if it repeats an existing test without adding a regression
property (alteration detection, golden pinning, integration, memory or the summary command).

## Exit gates

- Host tests (`swift test`) of any new shared piece and of the game, including witness replay, re-solve with
  uniqueness, alteration detection and the tier declaration; the five earlier games' host suites if a piece is lifted.
- Simulator tests on iOS 27.2 and 26.5 of every Gradient Locksmith suite, the golden set, the session and the memory
  cycles; the golden stills compared across runtimes.
- The local regression command exits 0; script tests; API baseline and documented-API checks (if VisualCore changes);
  the reference regression in two chunks; docs.
- Device items (after ImplementationLock-100): frame time and memory per tier on D1–D3.
- Every exit gate is proven by a run-check attestation with exit 0 (never by a checkbox).

## Proposed files (not yet built)

- `GradientLocksmith/Core/GradientLocksmithRegression.swift`: the catalog checker settings on the shared
  `RegressionCheck` (`LockRegression`).
- `GradientLocksmith/Scene/GradientLocksmithGolden.swift`: the golden set (levels, tiers, beat, size).
- `GradientLocksmith/ExperienceTests/Fixtures/golden-frames.json` and `session-transcript.json`.
- Tests: `CoreTests/GradientLocksmithRegressionTests.swift`, `SceneTests/GradientLocksmithGoldenTests.swift`,
  `ExperienceTests/GradientLocksmithGoldenFrameTests.swift`, `GradientLocksmithSessionTests.swift`,
  `GradientLocksmithMemoryTests.swift`; parity grids extended in `GradientLocksmithLookParityTests.swift`.
- `scripts/gradient_locksmith_regression.py` (settings for the shared runner) and its script test.
- Shared (only if the plan's copy check finds a copy): a lifted piece in VisualCore or `scripts/`.

## Assumptions

- The curriculum, solver, renderer, CPU twin, input view, experience core and save of R03-G06-01 … 08 are the sources
  of truth; this feature adds checks, not rules.
- The 16 MB memory bound is a conservative simulator bound; device bounds come from the device campaign.
- GL output is byte-identical across the two simulator runtimes today (R03-G06-04 … 08 stills); the 2/255 limit
  allows a future runtime difference without hiding a real change.
- CI already runs the round-three host tests in its round-three host job; a new game joins half b's filter.
