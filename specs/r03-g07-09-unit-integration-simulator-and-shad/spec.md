# Feature Specification: R03-G07-09 — Bessel Fountain: Unit, integration, simulator and shader regression

**Feature Branch**: `r03-g07-09-unit-integration-simulator-and-shad` (spec directory only; work on `main`)

**Created**: 2026-12-06

**Status**: Draft

**Ledger gate**: R03-G07-09 (migration ledger, game feature of experience R03-G07) · FR-R03G0709-###,
SC-R03G0709-###, T-R03G0709-###

**Input**: the archived R03-G07-09 `/speckit-specify` prompt (round3.md line 8166) with the canonical overrides of the
invocation. Product intent: "Choose radial wave modes that raise a fountain into a target sculpture." Feature contract:
"Make native app compile on all supported simulators, test real game states, generate goldens and capture evidence."
Math basis: u(t) = Σ A_i sin(ω_i t + φ_i) with quantized ratios and phases, realised as the exact ring heights
Σ level · D_R(mode, k) of the shared drum-mode table; solver basis: bounded integer enumeration over the slots with the
basin's interval judgement.

Canonical overrides:

- **Packaging (ADR-0009).** Experience R03-G07 inside the single VisualCore app. "Native app compile" means the game's
  package targets build and test on every supported simulator runtime (iOS 27.2 and 26.5); there is no per-game app
  target, bundle identifier, scheme or store listing. The app links the experience and registers it in the catalog
  only at its integration gate X-R03-G07.
- **Money.** Premium experience, unlocked by the shared USD 1.99 non-consumable through the shared purchase controller
  (tier `premium`). The game never asks the store. No advertising, analytics identifiers, subscriptions, consumables
  or accounts, ever.
- **Shared pieces (owner ruling 2026-12-03, maximal reuse).** The regression pieces lifted at R03-G02-09 …
  R03-G06-10 are reused unchanged: the named regression failure, the catalog check with its witness replay and the
  golden frame set (VisualCoreExperience); the regression fixtures, expectations, curriculum and bands, the golden
  manifest checker and golden frame suite, the shader source pins, session transcript and checkpoint, the puzzle
  session script, tail and hosting, the parity grid and the footprint cycle loop with the shared memory frame
  (VisualCoreTestSupport); the golden frame renderer and shot (VisualCoreRendering) and the experience shell kit
  (VisualCoreExperienceHost); and the regression command runner (`scripts/experience_regression.py`). Any further
  piece that Bessel Fountain would otherwise copy from Gradient Locksmith's, Color Alchemy Spires', Harmonic
  Archipelago's, Prism Symphony's, Ripple Clockwork's or Harmonic Helix's regression is lifted into the shared packages,
  and the earlier games keep their pinned results byte for byte.
- **Device-only items:** frame time and memory per quality tier on D1–D3 after ImplementationLock-100. **Owner-only
  items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G07-07 (pass 2026-12-06): the four-step tutorial, eight idea cards, `FountainProgress`, the level list, status
    sentences, the three-level hint ladder over the solver witness (100 of 100 solved from the start), the crown and
    lid clues in four clue variants, crown directions in the VoiceOver value and the comfort mapping; the shared
    `SurfaceClueMark`.
  - R03-G07-08 (pass 2026-12-06): the schema 2 save (`r03-g07` codes, at most 131,072 bytes), checked restore through
    the closed-form setting check and the play's own commit verdict, kept solutions and watching, offline completion
    of all 100 levels and the privacy audit, on the shared `PuzzleExperienceCore` with 12 controls and four quality
    tiers; the shared per-game save limit `PuzzleGame.maxSaveBytes`.

## Clarifications

### Session 2026-12-06 (specify)

Facts read in the committed code (public APIs the regression stands on):
`BesselFountainSolver.solve(_:start:budget:)` with `defaultBudget` 2,000,000 and the results `solved`, `trivial`,
`unsolvable(work:certificate:)` and `undecided(work:)`; `FountainWitness` (target, steps, changedSlots,
raisingSettings with `isUnique` when it is 1, work, contrast, certificate) (Core); the curriculum's 100 entries (band,
changedSlots, contrast, idea, index, level with its step budget, note, palette, raisingSettings, steps, target,
variety) in five bands of 20 starting at bf-001, bf-021, bf-041, bf-061 and bf-081, and the hero bf-100 (Core);
`FountainLookTable.standard` with four tiers 0 … 3 and `FountainPartClass` (water 0, waterRising 1, metal 2,
crownPassed 3, crownDim 4, lidClear 5, lidTouched 6, modeBead 7, beadPositive 8, beadNegative 9, tileUsed 10,
tileUnused 11; the backdrop is shaded apart), `BesselFountainExperienceCore.qualityTiers` 4 and its 12 control ids
(Scene); `BesselFountainLitDrawing` (`setBeat`, `setLook`, `setHighlight`, `setClues`, `setCelebration`,
`setReduceMotion`, `setReduceFlashing`, `update(setting:)`, `gpuParts` through its lit lifecycle, `releaseGPU()`) and
`BesselFountainGeometryDrawing` (`gpuParts`, `releaseGPU()`), `BesselFountainShaders` (two vertex stages,
`bessel-fountain-lit.vert` and `bessel-fountain-backdrop.vert`, and fourteen fragment programs: rim, emitter, pump,
crowns, lids, sheet, backdrop, the emitter, crowns and lids highlight variants, the crowns and lids clue variants and
the crowns and lids highlight-clue variants) and `BesselFountainInputView` (drags around an emitter's mode dial or
along its level dial, an adjustable element per dial whose increment and decrement step it, an element per crown,
slab and the pump) (Experience). Curriculum facts for the counterexamples: bf-037 has step budget 8 and a certified
step count of 5; bf-100 has step budget 14 and 12 certified steps over three changed slots.

### Session 2026-12-06 (clarify)

Resolved autonomously (archived clarify prompt: deterministic behaviour, existing project patterns, recommended option
first). Curriculum facts read: bf-001 has step budget 5, one amplitude slot (mode 1, level 0, level limit 1, pump 1)
and one certified step (slot 0 level +1, one changed slot); bf-100 has step budget 14 and 12 certified steps over three
changed slots. The six earlier games' session tests are 516 … 622 lines each on the shared `PuzzleSessionScript`;
Gradient Locksmith's checker parts are witness, budget, fewest, moves, unique, target and digest.

- Q: Which frames form the golden set, at what size? → A: as in Gradient Locksmith: one level per band (bf-001,
  bf-021, bf-041, bf-061, bf-081) at their stored target settings, each at tiers 0 … 3, plus the hero frame bf-100 at
  its target, tier 0: 21 frames of the lit GL drawing without the glow pass at 256 × 256, beat 0, clues off, no
  highlight, no celebration, the R03-G07-05 framing; keys `<level>-t<tier>` and `hero`, in the shared manifest (schema
  1, SHA-256 of the RGBA bytes). Rejected: every level (2,100 frames, slow); frames with the shared glow graph (a
  shared post-process already pinned by its own tests); a later beat (the rising water is pinned by the parity grids).
  Impact: FR-004, 005, 006; SC-003.
- Q: How is an alteration detected and named without editing the shipped data? → A: a pure checker in Core,
  `FountainRegression.check(catalog:digest:)` on the shared `RegressionCheck`, returns the shared regression failures
  (`level <id> <part>`, parts witness, budget, fewest, moves, unique, target, digest; `moves` compares the solver's
  step list with the stored one, since the stored steps are what the replay plays; `fewest` compares the step count
  and the changed-slot count); the host test applies each catalog alteration kind to an in-memory copy and expects
  exactly the named failure; save byte and kept solution reuse the R03-G07-08 strict restore in a Scene host test.
  The 16 expanded shader sources (the two vertex stages and the fourteen fragment programs, with the shared includes
  expanded) are pinned by SHA-256 through the shared shader source pins. Rejected: mutating files on disk (unsafe in a
  shared tree); pinning unexpanded sources (a shared include edit would pass unnamed). Impact: FR-003; SC-002;
  counterexamples 1 and 2.
- Q: What does the integration session do? → A: Locksmith's 12 checkpoints in the Fountain's terms on one simulator
  host: fresh prepare (bf-001); tutorial step 1; a refused stale tick; a level step of slot 0 by −1 (against the
  solving direction) by a touch drag through the input view; a VoiceOver increment of its level dial's adjustable
  element back to level 0 (a further decrement would be refused by the level limit 1); a commit that does not raise
  the target (the status names the first failure); undo; restart, the solving +1 step and commit of bf-001; save;
  restore into a new core and view; watch start; watch to the end and stop. Each checkpoint records its name, the
  core digest, the SHA-256 of a 128 × 128 lit frame (beat 0) and the accessibility value of the status element in
  `session-transcript.json` (schema 1), written only with `VC_WRITE_GOLDENS=1`. Rejected: a UI test through the app
  (the app links the game only at X-R03-G07); random play (not reproducible). Impact: FR-007; SC-004.
- Q: Which pieces are shared, and is anything new lifted? → A: the shared pieces of R03-G02-09 … R03-G06-09 are used
  unchanged; Bessel Fountain adds only its own settings and fixtures. The plan compares the Fountain's regression
  files read-only with the six earlier games' (the round-three copy check over Regression, Golden, GoldenFrame,
  Session, Memory and LookParity files); any body a seventh game would copy is lifted into the shared packages with
  the six games' committed fixtures, pins and outputs unchanged byte for byte. Rejected: a copy in the Fountain (owner
  ruling 2026-12-03); regenerating the earlier games' fixtures. Impact: FR-012; SC-007; counterexample 3.
- Q: How are memory and GPU objects measured so the result is not noise? → A: as in Locksmith: 12 cycles of open
  (seed 0, bf-001), draw 3 frames at tier 0, a memory warning, draw 1 frame, close, through the shared
  `FootprintCycles` loop; the lit and geometry drawings' `gpuParts` are 0 after each warning and close; the footprint
  after each cycle stays within 16 MB of cycle 1 only when the suite runs in its own process
  (`TEST_RUNNER_BESSEL_FOUNTAIN_MEMORY_ISOLATED=1`, set by the regression command); the GPU object checks always
  apply. Rejected: a fixed absolute bound (simulator noise); long soak cycles (owner rule: short tests). Impact:
  FR-009; SC-005.

## Product meaning

A player who bought the premium unlock gets a Bessel Fountain that keeps working: every one of the 100 basins can be
raised within its step budget to exactly one raising setting of its emitters, the crowns glow gold where the crest
passes through them and stay dim where it does not, the lids stay clear until the fountain touches them, the picture
does not drift, the game opens, plays and closes repeatedly without growing, and every later change to the app is
checked against the same evidence before it ships. This feature adds no rule and no visual; it adds the regression
that guards them, written against the shared pieces.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every fountain stays raisable as certified (Priority: P1)

A player can trust that each of the 100 levels can be raised within its step budget, that it has exactly one raising
setting and that the stated fewest steps are true, after any change to the code.

**Why this priority**: an unraisable basin, a second raising setting or a wrong "fewest steps" is the worst failure a
puzzle can ship.

**Independent Test**: the regression replays each stored witness through the experience core and re-solves each
level; any difference from the certified record fails with the level id and the part that differs.

**Acceptance Scenarios**:

1. **Given** the 100 stored levels and witnesses, **When** the regression runs, **Then** each witness, played as the
   player would (open, the stored steps in order, commit), solves its level with exactly its recorded step count
   spent, and the solver finds exactly one raising setting equal to the stored target, the certified step list and the
   certified changed-slot count within its default work budget.
2. **Given** an altered level, witness, curriculum digest or save, **When** the regression runs, **Then** it fails and
   names the level and the altered part, and no other level fails.

### User Story 2 - The picture does not drift (Priority: P1)

The lit water sheet with its terraces and ripple, the silver rim and stands, the gold crowns that glow when passed
and stay dim otherwise, the frosted lids that turn amber when touched, the emitter beads (white mode beads, cyan and
magenta level beads) and the amber pump tiles stay where the rules put them, in the colours the look gives them, at
every quality tier, so a later shader or geometry change cannot silently move, recolour or relight them.

**Why this priority**: a crown drawn glowing while the crest misses it tells the player a level is solved when it is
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

A player opens the game, reads the tutorial, steps an emitter's level by touch and by VoiceOver, checks the fountain,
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
host part and fails on any failure; the six earlier round-three games' regressions pass unchanged.

**Acceptance Scenarios**:

1. **Given** a clean tree, **When** Bessel Fountain's local command runs, **Then** it reports host, iOS 27.2,
   iOS 26.5, memory and stills parts as passing and exits 0 (a package part joins at R03-G07-10 with the game's
   manifest).
2. **Given** one failing part or a runtime that is not installed, **When** the local command runs, **Then** it names
   the part and exits non-zero.
3. **Given** any piece lifted by this feature, **When** the six earlier games' host regressions run, **Then** their
   golden digests, session checkpoints, shader pins and catalog failures equal the committed ones.

### Edge Cases

- **A baseline that must change on purpose** (a deliberate visual change): regeneration is an explicit environment
  switch, never automatic, and the new digests are committed with the change.
- **A solver that exceeds its work budget:** the check fails with the level id (`undecided`) instead of hanging.
- **A second raising setting** after a change (a removed crown or a widened crown window): the re-solve fails naming
  the level and the `unique` part.
- **The pump:** a step that would raise Σ |level| above the pump is refused by the rules; the replay plays the stored
  steps in their pump-safe order, so a reordering that breaks the pump fails the replay by level.
- **A tier whose detail differs** (sheet rings, bead segments, ripple on tiers 0 … 2 and none on tier 3): each tier has
  its own golden frames and its own parity grids.
- **A running ripple or a rising blaze:** the replay and the frames use beat 0, so the motion is checked by the parity
  grids at fixed beats, not by a moving frame.
- **Memory noise:** the bound applies after a warm-up cycle and to growth relative to cycle 1, not to one sample.
- **A slower CI runner:** no wall-clock assertion runs on CI; bounds are counted in solver work, not seconds.
- **A missing, unreadable or incomplete golden manifest or transcript** (a frame without a digest, an unknown frame, a
  duplicate key, a schema other than 1): the regression fails naming the file and the frame.
- **A simulator runtime that is not installed:** the local command reports that part as not run (never as passed) and
  exits non-zero.
- **A crown drawn passed while the crest misses its window** after a change: the witness replay or the judgement fails
  naming the level, and the band or hero frame digest changes.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0709-001**: The regression MUST replay each of the 100 stored witnesses through the experience core (open,
  the stored steps at ticks 1, 2, 3, …, then a commit) to a solved fountain with exactly its recorded step count
  spent, within the level's step budget.
- **FR-R03G0709-002**: The regression MUST re-solve each of the 100 levels from its start and require exactly one
  raising setting equal to the stored target, a step list equal to the stored steps and the stored changed-slot count,
  within the solver's default work budget (2,000,000 units of work); an undecided result fails by level.
- **FR-R03G0709-003**: Each kind of alteration (level layout, budget, witness target, witness steps, curriculum digest,
  save byte, kept solution, golden frame, shader source) MUST make the regression fail and name the item and the part:
  the named failure is present and no other item fails. The five catalog kinds are checked on the host (Core), save
  byte and kept solution on the host (Scene), golden frame and shader source on the simulator (Experience).
- **FR-R03G0709-004**: A golden set of frames (one level per band × all four quality tiers, plus the hero frame) MUST
  be rendered by the real GL renderer (the lit drawing without the glow pass, 256 × 256, beat 0, at the stored target
  setting), with each frame's SHA-256 pinned in a manifest in the repository.
- **FR-R03G0709-005**: Golden frames rendered on iOS 27.2 and 26.5 MUST equal their pinned digests and differ by at
  most 2/255 per channel between runtimes. The GPU shading MUST agree with the CPU shading twin within 2/255 per 8-bit
  channel on the 64 × 64-cell parity grid of each part class (water, waterRising, metal, crownPassed, crownDim,
  lidClear, lidTouched, modeBead, beadPositive, beadNegative, tileUsed, tileUnused) at each of the 4 tiers (48 grids,
  every cell compared).
- **FR-R03G0709-006**: Regenerating a golden baseline or a session transcript MUST need an explicit environment
  switch; a run without it never writes a manifest or transcript.
- **FR-R03G0709-007**: A scripted session MUST drive input, core, drawing and save together through 12 checkpoints and
  compare each checkpoint's core digest, frame digest and accessibility value with a pinned transcript.
- **FR-R03G0709-008**: The experience core MUST declare four quality tiers (as many as the look table) and accept a
  tier change without changing its digest.
- **FR-R03G0709-009**: 12 open-draw-warn-close cycles MUST keep footprint growth within 16 MB of cycle 1 (checked when
  the suite runs in its own process) and leave no live GPU object of the game (the lit and geometry drawings' GPU
  part counts are 0) after each close and each memory warning.
- **FR-R03G0709-010**: Every game target and test target MUST build and its tests pass on iOS 27.2 and 26.5 and on the
  macOS host (host-testable targets).
- **FR-R03G0709-011**: One documented local command MUST run the host, both simulator, memory and stills parts with one
  summary, and CI MUST run the host part on every push.
- **FR-R03G0709-012**: The regression MUST use the shared regression pieces unchanged (additions only: no shared
  signature or output changes); any game-independent piece it needs that one of the six earlier round-three games
  holds as game code MUST be lifted into the shared packages or scripts with those games' pinned results unchanged.
  The regression MUST be deterministic (fixed seeds, no clock, no random source), short (each test under 10 seconds on
  the host) and MUST NOT change the game's rules, levels, saves or look.

### Input schema (proposal)

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `VC_WRITE_GOLDENS` | environment switch | unset | Regenerate the golden manifest and transcript (explicit). |
| `VC_WRITE_STILLS` | directory | unset | Write the golden and session stills as PNG files for comparison. |
| `--only` | part name | all | Run one part of the local command (host, sim27, sim26, memory, stills). |
| `BESSEL_FOUNTAIN_MEMORY_ISOLATED` | environment switch | unset | Apply the 16 MB bound (own process). |

On the simulator each switch is passed with the `TEST_RUNNER_` prefix.

### Key Entities

- **Solver fixture**: a catalog level, its witness target and steps, its certified step count and changed-slot count,
  its uniqueness (one raising setting) and its curriculum digest.
- **Regression failure** (shared): an item (a level id, `catalog`, a frame key or a shader name) and a part, ordered.
- **Golden frame** (shared): a key, a level, a quality tier, a beat and a size, with its pinned SHA-256.
- **Golden manifest** (shared): schema 1, the list of golden frames and digests, regenerated only on purpose.
- **Session transcript** (shared): 12 checkpoints, each with a name, a core digest, a frame digest and an
  accessibility value.
- **Memory cycle** (shared loop): one open, draw, warn and close with the footprint and live GPU object count after
  it.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0709-001**: 100 of 100 witnesses solve their levels with exactly their recorded step count through the
  experience core, and 100 of 100 levels re-solve to one raising setting, their stored steps and their stored
  changed-slot count within the work budget.
- **SC-R03G0709-002**: Each of at least 9 kinds of alteration is detected and named (one per kind of FR-003).
- **SC-R03G0709-003**: The golden set has 5 levels × 4 tiers plus the hero frame (21 frames); 21 of 21 equal their
  pinned digests on both runtimes; the runtimes differ by at most 2/255 per channel; 48 of 48 parity grids (12 part
  classes × 4 tiers) agree within 2/255.
- **SC-R03G0709-004**: The scripted session's 12 checkpoints equal the pinned transcript on iOS 27.2 and 26.5.
- **SC-R03G0709-005**: Over 12 cycles, every footprint reading of cycles 2 … 12 stays within 16 MB of cycle 1, and 0
  live GPU objects remain after each close and each warning.
- **SC-R03G0709-006**: Every Bessel Fountain test passes on the host, iOS 27.2 and iOS 26.5 (0 failures in each).
- **SC-R03G0709-007**: The local command runs all parts and exits 0 with one summary; CI's host part passes; the six
  earlier round-three games' host regressions pass with every pinned result unchanged.
- **SC-R03G0709-008** {device}: after ImplementationLock-100, frame time and memory at each tier are recorded on D1–D3.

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
- **Limits:** 100 levels; 21 golden frames; 48 parity grids; 16 shader pins (two vertex stages and fourteen fragment
  programs); 12 session checkpoints; 12 memory cycles.

## Counterexamples (real cases the feature must catch)

1. A shader edit that changes the passed crown's emissive core or a shared include it expands (`vc/fit.glsl`,
   `vc/radial.glsl`, `vc/glass.glsl`, `vc/surface.glsl`, `vc/wave.glsl`): the crowns program's shader pin fails by
   name and the hero frame's digest changes (`hero`, bf-100 drawn at its raising setting with its crowns passed).
2. A curriculum edit that lowers bf-037's step budget (8) below its step count (5): the witness replay fails naming
   bf-037 with the `budget` part.
3. A shared-piece change that alters Gradient Locksmith's, Color Alchemy Spires', Harmonic Archipelago's, Prism
   Symphony's, Ripple Clockwork's or Harmonic Helix's manifest reading: their golden test fails by frame key, so the
   regression of a seventh game cannot silently change the earlier ones.

## Impossible states

- A golden manifest or transcript written without the switch; a passing part that did not run; a session checkpoint
  compared against another runtime's transcript; a regression that edits a level, save or look; a second copy of a
  shared regression piece inside a game.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the solver, the curriculum compiler, the renderer, the
CPU shading twin or the stills comparison instead of calling them, if it copies an earlier game's regression pieces
into Bessel Fountain instead of sharing them, or if it repeats an existing test without adding a regression property
(alteration detection, golden pinning, integration, memory or the summary command).

## Exit gates

- Host tests (`swift test`) of any new shared piece and of the game, including witness replay, re-solve with
  uniqueness, alteration detection and the tier declaration; the six earlier games' host suites if a piece is lifted.
- Simulator tests on iOS 27.2 and 26.5 of every Bessel Fountain suite, the golden set, the session and the memory
  cycles; the golden stills compared across runtimes.
- The local regression command exits 0; script tests; API baseline and documented-API checks (if VisualCore changes);
  the reference regression in two chunks; docs.
- Device items (after ImplementationLock-100): frame time and memory per tier on D1–D3.
- Every exit gate is proven by a run-check attestation with exit 0 (never by a checkbox).

## Proposed files (not yet built)

- `BesselFountain/Core/BesselFountainRegression.swift`: the catalog checker settings on the shared `RegressionCheck`
  (`FountainRegression`).
- `BesselFountain/Scene/BesselFountainGolden.swift`: the golden set (levels, tiers, beat, size).
- `BesselFountain/ExperienceTests/Fixtures/golden-frames.json` and `session-transcript.json`.
- Tests: `CoreTests/BesselFountainRegressionTests.swift`, `SceneTests/BesselFountainGoldenTests.swift`,
  `ExperienceTests/BesselFountainGoldenFrameTests.swift`, `BesselFountainSessionTests.swift`,
  `BesselFountainMemoryTests.swift`; parity grids extended in `BesselFountainLookParityTests.swift`.
- `scripts/bessel_fountain_regression.py` (settings for the shared runner) and its script test.
- Shared (only if the plan's copy check finds a copy): a lifted piece in VisualCore or `scripts/`.

## Assumptions

- The curriculum, solver, renderer, CPU twin, input view, experience core and save of R03-G07-01 … 08 are the sources
  of truth; this feature adds checks, not rules.
- The 16 MB memory bound is a conservative simulator bound; device bounds come from the device campaign.
- GL output is byte-identical across the two simulator runtimes today (R03-G07-04 … 08 stills); the 2/255 limit
  allows a future runtime difference without hiding a real change.
- CI already runs the round-three host tests in its round-three host job; Bessel Fountain is in half a's filter.
