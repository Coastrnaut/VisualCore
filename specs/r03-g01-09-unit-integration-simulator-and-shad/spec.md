# Feature Specification: R03-G01-09 — Harmonic Helix: Unit, integration, simulator and shader regression

**Feature Branch**: `r03-g01-09-unit-integration-simulator-and-shad` (spec directory only; work on `main`)

**Created**: 2026-12-03

**Status**: Draft

**Ledger gate**: R03-G01-09 (migration ledger, game feature of experience R03-G01) · FR-R03G0109-###,
SC-R03G0109-###, T-R03G0109-###

**Input**: the archived R03-G01-09 `/speckit-specify` prompt (round3.md line 1776) with the canonical overrides of the
invocation. Product intent: "Adjust phase offsets so three spirals touch fixed target rings." Feature contract:
"Make native app compile on all supported simulators, test real game states, generate goldens and capture
evidence." Math basis: u(t) = Σ Aᵢ sin(ωᵢ t + φᵢ) and 3D path sampling with quantized ratios and phases; solver
basis: bounded integer-frequency enumeration and swept-segment collision.

Canonical overrides:

- **Packaging (ADR-0009).** Experience R03-G01 inside the single VisualCore app. "Native app compile" means the game's
  package targets build and test on every supported simulator runtime (iOS 27.2 and 26.5); there is no per-game app
  target, bundle identifier, scheme or store listing. The app links the experience and registers it in the catalog
  only at its integration gate X-R03-G01.
- **Money.** Premium experience, unlocked by the shared USD 1.99 non-consumable through the shared purchase controller
  (tier `premium`). The game never asks the store. No advertising, analytics identifiers, subscriptions, consumables
  or accounts, ever.
- **Shared pieces, reused unchanged** (a shared piece changes only after a failing test and an ADR): the experience
  core contract and its conformance checks, the shared GL host and still encoder, the shared stills comparison tool
  and the round-two regression script pattern (`scripts/<game>_regression.py`).
- **Device-only items:** frame time and memory per quality tier on D1–D3 after ImplementationLock-100. **Owner-only
  items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G01-07 (pass 2026-12-03): the tutorial, the progress value, the level list, hints, clues and calm visuals,
    and seven guide stills.
  - R03-G01-08 (pass 2026-12-03): the experience core, the schema 2 save, checked-state restore, kept solutions and
    watching, offline completion and the privacy audit.

## Clarifications

### Session 2026-12-03

Resolved autonomously (archived clarify prompt: deterministic behaviour, existing project patterns, recommended option
first). Public APIs read in code: `HarmonicHelixSolver` and `HelixCurriculum.load()` (Core), `HelixLookTable.standard`
with four tiers 0 … 3 and `HelixShading` (Scene), `HarmonicHelixLitDrawing` and `StillImageEncoder` (Experience),
`ProcessMemory.footprint()` (VisualCoreRendering), the round-two pattern `AuroraLoomRegression*Tests` and
`scripts/aurora_loom_regression.py`.

- Q: Which frames form the golden set, at what size? → A: one level per band (hh-001, hh-021, hh-041, hh-061, hh-081)
  at their witness targets, each at tiers 0 … 3, plus the hero frame hh-100 at its target, tier 0: 21 frames of the
  lit GL drawing at 256 × 256, spin tick 0, the R03-G01-05 camera. The manifest (schema 1) stores each frame's key and
  the SHA-256 of its RGBA bytes. Rejected: CPU-only descriptions (the shader itself is what regresses); every level
  (2,100 frames, slow); a smaller size (hides rim and thin-film detail). Impact: FR-004, 005, 006; SC-003.
- Q: How is an alteration detected and named without editing the shipped data? → A: a pure checker in Core,
  `HelixRegression.check(catalog:)`, returns named failures (`level <id> <part>`); the host test applies each of the 9
  catalog alteration kinds (geometry, budget, witness turn, target, curriculum digest) to an in-memory copy and expects
  the named failure; save bytes and kept solutions reuse the R03-G01-08 strict decode in a Scene host test. Shader
  sources are pinned by the SHA-256 of each GLSL string in an Experience test (the shaders build only for iOS), so a
  shader edit fails by name before any frame is compared, and an altered manifest entry fails by frame key.
  Rejected: mutating files on disk (unsafe in a shared tree); golden digests alone (only simulator runs would catch a
  shader edit). Impact: FR-003; SC-002.
- Q: What does the integration session do and how is it pinned? → A: 12 checkpoints on one simulator host: fresh
  prepare; tutorial step 1; a refused stale tick; a turn by touch through the input view; a set by VoiceOver
  increment; a commit (blocked); undo; the solving commit of hh-001; save; restore into a new core and view; watch
  start; watch to the end and stop. Each checkpoint records the core digest, the SHA-256 of a 128 × 128 lit frame and
  the accessibility value of the status element, in `session-transcript.json` (schema 1), written only with
  `VC_WRITE_GOLDENS=1`. Rejected: a UI test through the app (the app links the game only at X-R03-G01); free-form
  random play (not reproducible). Impact: FR-007; SC-004.
- Q: How many quality tiers does the experience core declare and what changes with a tier? → A: four (the look
  table's tiers 0 … 3, best first); `setQualityTier` clamps to 0 … 3 and changes no digest; the drawing reads the tier
  for its look. Rejected: one tier (the X follow-through fails when the presenter's levels differ, as in round two).
  Impact: FR-008; counterexample 3.
- Q: How are memory and GPU objects measured so the result is not noise? → A: as in AuroraLoomRegressionMemoryTests:
  12 cycles of open (seed 0, hh-001), draw 3 frames at tier 0, a memory warning, draw 1 frame, close; the game's live
  GPU object count is 0 after each warning and close; `ProcessMemory.footprint()` after each cycle stays within 16 MB
  of cycle 1 only when the suite runs in its own process (`TEST_RUNNER_HARMONIC_HELIX_MEMORY_ISOLATED=1`, set by the
  regression command); the GPU object checks always apply. Rejected: a fixed absolute bound (simulator noise);
  checking only GPU objects (misses CPU caches). Impact: FR-009; SC-005.

## Product meaning

A player who bought the premium unlock gets a Harmonic Helix that keeps working: every one of the 100 braids stays
solvable in its stated number of moves, the picture does not drift from what the rules say, the game opens, plays
and closes repeatedly without growing, and every later change to the app is checked against the same evidence
before it ships. This feature adds no rule and no visual; it adds the regression that guards them.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every braid stays solvable as certified (Priority: P1)

A player can trust that each of the 100 levels can be threaded within its move allowance and that the stated
fewest moves is true, after any change to the code.

**Why this priority**: an unwinnable level or a wrong "fewest moves" is the worst failure a puzzle can ship.

**Independent Test**: the regression replays each stored witness through the experience core and re-solves each level;
any difference from the certified record fails with the level id and the part that differs.

**Acceptance Scenarios**:

1. **Given** the 100 stored levels and witnesses, **When** the regression runs, **Then** each witness, played as the
   player would (open, turns, commit), solves its level in exactly its recorded moves, and the solver finds exactly
   the certified fewest moves within its work bound.
2. **Given** an altered level, witness, curriculum digest or save, **When** the regression runs, **Then** it fails and
   names the level and the altered part.

### User Story 2 - The picture does not drift (Priority: P1)

The spirals, rings and forbidden volumes the player sees stay where the rules put them, in the right colours, at
every quality tier, so a later shader or geometry change cannot silently move or recolour them.

**Why this priority**: a ring drawn in the wrong place tells the player a braid is threaded when it is not.

**Independent Test**: a fixed golden set of frames (levels × tiers plus the hero frame) is rendered by the real GL
renderer on both simulator runtimes; each frame's SHA-256 equals its pinned value and its pixels agree with the CPU
shading twin within the stated tolerance.

**Acceptance Scenarios**:

1. **Given** the golden set, **When** the frames are rendered on iOS 27.2 and 26.5, **Then** each frame equals its
   pinned digest and the two runtimes differ by at most 2/255 per channel; the GPU shading agrees with its CPU twin
   on the parity grid of every part class at every tier.
2. **Given** a change to a shader, the look table or the geometry, **When** the regression runs, **Then** a pinned
   digest no longer matches and the regression fails, naming the frame, until the baseline is regenerated on purpose
   with an explicit switch.

### User Story 3 - A real session works end to end (Priority: P1)

A player opens the game, reads the tutorial, threads a braid by touch, sees the solve, leaves, comes back and
watches the kept solution, and every layer (rules, scene, input, drawing, save) agrees at each step.

**Why this priority**: units that pass alone can still disagree when joined; the player only sees the joined game.

**Independent Test**: on the simulator, a scripted session drives the input view, the experience core and the
drawing together through 12 checkpoints; at each checkpoint the core digest, the drawn frame digest and the
accessibility values are recorded and must equal the pinned session transcript.

**Acceptance Scenarios**:

1. **Given** the scripted session, **When** it runs on iOS 27.2 and 26.5, **Then** all 12 checkpoints equal the
   pinned transcript on both runtimes.
2. **Given** the experience core at each of its quality tiers, **When** the tier changes, **Then** the core digest
   does not change and the drawing uses the matching look tier.

### User Story 4 - Opening and closing never grows the game (Priority: P2)

A player who opens and closes the game many times, or receives memory warnings, does not see the app grow until the
system ends it.

**Independent Test**: on the simulator, 12 open-draw-warn-close cycles keep the footprint growth within a stated
bound after warm-up and leave no live GPU object after each close and each warning.

**Acceptance Scenarios**:

1. **Given** 12 cycles, **When** the footprint is read after each, **Then** cycles 2 … 12 stay within 16 MB of
   cycle 1 and every cycle ends with zero live GPU objects of the game.

### User Story 5 - The checks run on every change (Priority: P2)

The project's continuous integration runs the host part of the regression on every push, and one documented local
command runs the host and simulator parts with one summary, so a regression is caught before any later gate is
recorded.

**Independent Test**: the local command runs every part and prints one summary line per part and a total; CI runs the
host part and fails on any failure.

**Acceptance Scenarios**:

1. **Given** a clean tree, **When** the local command runs, **Then** it reports host, iOS 27.2, iOS 26.5 and stills
   parts (and the memory part) as passing and exits 0.
2. **Given** one failing part, **When** the local command runs, **Then** it names the part and exits non-zero.

### Edge Cases

- **A baseline that must change on purpose** (a deliberate visual change): regeneration is an explicit environment
  switch, never automatic, and the new digests are committed with the change.
- **A solver that exceeds its work bound:** the check fails with the level id instead of hanging.
- **A tier whose detail differs:** each tier has its own golden frames, and each tier's shading is checked against
  the CPU twin on its own parity grids.
- **Memory noise:** the bound applies after a warm-up cycle and to growth relative to cycle 1, not to one sample.
- **A slower CI runner:** no wall-clock assertion runs on CI; bounds are counted in solver work, not seconds.
- **A missing, unreadable or incomplete golden manifest** (a frame without a digest, an unknown frame, a schema other
  than 1): the regression fails naming the file and the frame.
- **A simulator runtime that is not installed:** the local command reports that part as not run (never as passed) and
  exits non-zero.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0109-001**: The regression MUST replay each of the 100 stored witnesses through the experience core (open,
  turns, commit) to a solve in exactly its recorded moves.
- **FR-R03G0109-002**: The regression MUST re-solve each of the 100 levels and require exactly the certified fewest
  moves within the solver's default work budget (1,000,000 judged spiral settings); an undecided result fails by level.
- **FR-R03G0109-003**: Each kind of alteration (level geometry, budget, witness turn, target, curriculum digest, save
  byte, kept solution, golden frame, shader source) MUST make the regression fail and name the item and the part: the
  named failure is present and no other item fails. The five catalog kinds are checked on the host (Core), save byte
  and kept solution on the host (Scene), golden frame and shader source on the simulator (Experience).
- **FR-R03G0109-004**: A golden set of frames (levels × all quality tiers, plus the hero frame) MUST be rendered by the
  real GL renderer, with each frame's SHA-256 pinned in a manifest in the repository.
- **FR-R03G0109-005**: Golden frames rendered on iOS 27.2 and 26.5 MUST equal their pinned digests and differ by at
  most 2/255 per channel between runtimes. The GPU shading MUST agree with the CPU shading twin within 2/255 per
  8-bit channel (the R03-G01-05 tolerance) on the 64 × 64 parity grid of each part class (spiral, ring, matte) at
  each of the 4 tiers (12 grids; R03-G01-05 covered tier 0 and the ring at tier 3).
- **FR-R03G0109-006**: Regenerating a golden baseline MUST need an explicit environment switch; a run without it never
  writes a manifest.
- **FR-R03G0109-007**: A scripted session MUST drive input, core, drawing and save together through 12 checkpoints and
  compare each checkpoint's core digest, frame digest and accessibility values with a pinned transcript.
- **FR-R03G0109-008**: The experience core MUST declare the game's quality tiers (as many as the look table) and
  accept a tier change without changing its digest.
- **FR-R03G0109-009**: 12 open-draw-warn-close cycles MUST keep footprint growth within 16 MB of cycle 1 (checked when
  the suite runs in its own process, clarification 5) and leave no live GPU object of the game (the lit and geometry
  drawings' `gpuParts` are 0) after each close and each memory warning.
- **FR-R03G0109-010**: Every game target and test target MUST build and its tests pass on iOS 27.2 and 26.5 and on the
  macOS host (host-testable targets).
- **FR-R03G0109-011**: One documented local command MUST run the host, both simulator and stills parts with one
  summary, and CI MUST run the host part on every push.
- **FR-R03G0109-012**: The regression MUST be deterministic (fixed seeds, no clock, no random source), short (each test
  under 10 seconds on the host), and MUST NOT change the game's rules, levels, saves or look.

### Input schema (proposal)

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `VC_WRITE_GOLDENS` | environment switch | unset | Regenerate the golden manifest (explicit, never automatic). |
| `VC_WRITE_STILLS` | directory | unset | Write the golden and session stills as PNG files for comparison. |
| `--only` | part name | all | Run one part of the local command (host, sim27, sim26, memory, stills). |
| `HARMONIC_HELIX_MEMORY_ISOLATED` | environment switch | unset | Apply the 16 MB footprint bound (own process only). |

On the simulator each switch is passed with the `TEST_RUNNER_` prefix.

### Key Entities

- **Solver fixture**: a catalog level, its witness, its certified fewest moves and its curriculum digest.
- **Golden frame**: a level, a quality tier, a spin tick and a size, with its pinned SHA-256.
- **Golden manifest**: schema 1, the list of golden frames and digests, regenerated only on purpose.
- **Session transcript**: 12 checkpoints, each with a core digest, a frame digest and accessibility values.
- **Memory cycle**: one open, draw, warn and close with the footprint and live GPU object count after it.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0109-001**: 100 of 100 witnesses solve in exactly their recorded moves through the experience core, and
  100 of 100 levels re-solve to their certified fewest moves within the work bound.
- **SC-R03G0109-002**: Each of at least 9 kinds of alteration is detected and named (one per kind of FR-003).
- **SC-R03G0109-003**: The golden set has at least 5 levels × 4 tiers plus the hero frame (21 frames); 21 of 21 equal
  their pinned digests on both runtimes; the runtimes differ by at most 2/255 per channel.
- **SC-R03G0109-004**: The scripted session's 12 checkpoints equal the pinned transcript on iOS 27.2 and 26.5.
- **SC-R03G0109-005**: Over 12 cycles, every footprint reading of cycles 2 … 12 stays within 16 MB of cycle 1, and 0
  live GPU objects remain after each close and each warning.
- **SC-R03G0109-006**: Every game test passes on the host, iOS 27.2 and iOS 26.5 (0 failures in each).
- **SC-R03G0109-007**: The local command runs all parts and exits 0 with one summary; CI's host part passes.
- **SC-R03G0109-008** {device}: after ImplementationLock-100, frame time and memory at each tier are recorded on D1–D3.

## Non-functional guardrails

- Deterministic: fixed seeds; no clock, random source, network or device state in any check.
- Short: each host test under 10 seconds (measured locally, not asserted on CI); simulator parts under 540 s each.
- Code-only visuals: goldens are frames of the GL renderer and CPU descriptions, never mockups or stored art.
- No change to VisualCore or VisualCoreRendering is planned; one would need a failing test and an ADR.
- GLSL 3 portability: no shader changes; the shader sources are pinned so that any later edit is named.

## Replay, invalid actions, UI and limits

- **Replay strategy:** witnesses replay as player actions through the experience core; the session replays scripted
  input events through the input view; both compare against pinned digests.
- **Invalid action:** the session includes refused actions (a stale tick, a locked level) and checks that the
  digest is unchanged and the refusal is announced.
- **UI:** this feature changes no interface; the session reads the existing tutorial, status, watching and clue
  values.
- **Limits:** 100 levels; 21 golden frames; 12 session checkpoints; 12 memory cycles.

## Counterexamples (real cases the feature must catch)

1. A shader edit that shifts the rim light: the hero frame's digest changes and the run names `hero tier 0`.
2. A curriculum edit that lowers hh-037's budget below its fewest moves: the witness replay fails naming hh-037.
3. An experience core that forgets to declare its four tiers: the tier check fails (the X gate would otherwise fail
   at integration, as in an earlier round).

## Impossible states

- A golden manifest written without the switch; a passing part that did not run; a session checkpoint compared
  against another runtime's transcript; a regression that edits a level, save or look.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the solver, the curriculum compiler, the renderer, the
CPU shading twin or the stills comparison instead of calling them, or if it repeats an existing test without adding a
regression property (alteration detection, golden pinning, integration, memory or the summary command).

## Exit gates

- Host tests (`swift test`) including witness replay, re-solve, alteration detection and the tier declaration.
- Simulator tests on iOS 27.2 and 26.5 of every game suite, the golden set, the session and the memory cycles; the
  golden stills compared across runtimes.
- The local regression command exits 0; ci-local, script tests, docs; VisualCore unchanged (reference regression not
  required unless it changes).
- Device items (after ImplementationLock-100): frame time and memory per tier on D1–D3.
- Every exit gate is proven by a run-check attestation with exit 0 (never by a checkbox).

## Proposed files (not yet built)

- `HarmonicHelix/Scene/HarmonicHelixExperienceCore.swift` (edit): the quality tiers.
- `HarmonicHelix/Scene/HarmonicHelixGolden.swift`: the golden set (levels, tiers, spin, size).
- `HarmonicHelix/ExperienceTests/Fixtures/golden-frames.json` and `session-transcript.json`: the pinned fixtures
  (the Experience test target gains `resources: [.copy("Fixtures")]` in `Package.swift`).
- Tests: `CoreTests/HarmonicHelixRegressionTests.swift` (witness replay, re-solve, alterations),
  `SceneTests/HarmonicHelixGoldenTests.swift`, `ExperienceTests/HarmonicHelixGoldenFrameTests.swift`,
  `ExperienceTests/HarmonicHelixSessionTests.swift`, `ExperienceTests/HarmonicHelixMemoryTests.swift`.
- `scripts/harmonic_helix_regression.py` and its script test.

## Assumptions

- The curriculum, solver, renderer, CPU twin, input view and experience core of R03-G01-01 … 08 are the sources of
  truth; this feature adds checks, not rules.
- The 16 MB memory bound is a conservative simulator bound; device bounds come from the device campaign.
- GL output is byte-identical across the two simulator runtimes today (R03-G01-04 … 08 stills); the 2/255 limit
  allows a future runtime difference without hiding a real change.
- CI already runs `swift test --package-path Packages/ExperiencesRound03` in its round-three host job.
