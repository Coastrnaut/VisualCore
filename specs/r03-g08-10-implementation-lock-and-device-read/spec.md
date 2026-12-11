# Feature Specification: R03-G08-10 — Phase Prism: Implementation lock and device-ready production packaging

**Feature Branch**: `r03-g08-10-implementation-lock-and-device-read` (spec directory only; work on `main`)

**Created**: 2026-12-11

**Status**: Draft

**Ledger gate**: R03-G08-10 (migration ledger, game feature of experience R03-G08) · FR-R03G0810-###,
SC-R03G0810-###, T-R03G0810-###

**Input**: the archived R03-G08-10 `/speckit-specify` prompt (round3.md line 9305) with the canonical overrides of
the invocation. Product intent: "Route coherent light packets through wave-splitting chambers." Feature contract:
"XcodeGen target integration, automation-only signed build, manifests, artifact hashing and no fabricated device
success." Math basis: u(t) = Σ A_i sin(ω_i t + φ_i) and 3D path sampling with quantized ω_i ratios and phases; as
built (R03-G08-01), each chamber's quarter-turn phase dial and each packet's harmonic over doubled quarter-turn
couplers, every facet intensity an exact numerator over 4^layer from the shared `QuarterTurnOptics` (Gaussian
integers); solver basis: bounded enumeration of the adjustable dials (at most 1,000,000 settings) with a count of
every solving setting and a refutation certificate.

Canonical overrides (Auto-Creator.md sections 19 and 21):

- **"Implementation lock" inside a game feature** reads as the experience's integration gate `X-R03-G08` (section
  21.3). This feature makes Phase Prism ready for that gate; it does not record it.
- **"XcodeGen target integration" (ADR-0009).** No app target, bundle identifier, scheme or store listing. The one
  app's project links Phase Prism's three products of the round-three experience package (`PhasePrismCore`,
  `PhasePrismScene`, `PhasePrismExperience`) and registers Phase Prism as a *candidate*: it carries its scenario
  manifest so the verification runner can open it, but it stays unavailable in the catalog and outside the integrated
  list until X-R03-G08's follow-through moves it, exactly as R03-G01-10 … R03-G07-10 did.
- **"Automation-only signed build"** reads as: the one app builds for the simulator with the automation flag and the
  candidate inside; device signing (team, certificate, profile) is an owner-only action and is not touched. The
  device campaign records it as BLOCKED_OWNER_ACTION when it starts.
- **Money.** Premium experience under the shared USD 1.99 non-consumable (tier `premium`, shared purchase controller).
  The experience contains no purchase code and never asks the store; the app's entitlement gate decides whether it
  opens. No advertising, analytics identifiers, subscriptions, consumables or accounts, ever.
- **Identity.** One mechanic: the player turns the phase dial of the crystal's adjustable chambers a quarter turn at a
  time and steps the harmonic dial of packets with more than one allowed harmonic, within the move budget, until
  every target ring's lane meets its exact intensity and no trap facet is lit, then presses Check. One shader
  signature: light beads that emit their packet's colour with brightness from the exact facet intensity n ÷ 4^k and a
  travelling shimmer, gold full target rings, red lit trap cages and thin-film glass chambers tinted by their dial
  over five dark palette backdrops, among the 20 pinned expanded sources of `PhasePrismGoldenFrameTests` (two vertex
  stages and the 18 fragment program classes). Both are R03-G08-01 … 09's and unchanged here.
- **Devices.** No device is contacted, listed or installed. Every device row stays "pending device campaign" until
  after ImplementationLock-100; D3 stays on iPadOS 26.5.
- **Reuse (owner ruling 2026-12-03).** The packaging pieces R03-G02-10 … R03-G07-10 lifted (the archived scenario
  plan, scenario script and archived scenario builder, the shared presenter pieces Q1 … Q8 and B1, the scenario and
  test pieces S1 … S7, B2, B3 and the scenario and move-and-back checks, the hosted view and input host, the
  presenter, fault and scenario test kits, the package-manifest and device-row experience tables) are used unchanged;
  any further game-independent piece Phase Prism needs that one of the seven earlier round-three games still holds
  as game code is lifted, with those games' scenario manifests, package digests, pins and saves byte-identical.
- **Prior completions (traceability, the last two):**
  - R03-G08-08 (pass 2026-12-11): the experience core (`PhasePrismExperienceCore`, snapshot schema 2 with the 1 → 2
    migration `PhasePrismSave.migrateOneToTwo`, digest domain `r03-g08.phase-prism.v2`), a restore that re-checks
    the stored setting in closed form, 12 saved states restored to pinned digests, 59 malformed saves refused, kept
    solutions and watching, 100 of 100 witnesses completed offline, the largest honest save 38,835 bytes within the
    shared 65,536, and the privacy audit at 0.
  - R03-G08-09 (closing 2026-12-11, recorded before this feature is implemented): all 100 witnesses replayed and
    re-solved, 21 golden frames and 20 shader pins, 32
    (class, tier) parity pairs within 2/255, quality tiers 0 … 3 on the core, the 12-checkpoint session transcript,
    12 open-close cycles (+131,072 bytes, no GPU part left, the isolated 16 MB bound), the lifts Q1 (`ParityGrid`)
    and Q2 (`GoldenFrameSuite` shader sources and programs), R03-G08-09's own labels, not R03-G06-10's presenter
    pieces Q1 … Q8, and the one regression command `scripts/phase_prism_regression.py`; its package part is added
    by this feature.

## Clarifications

### Session 2026-12-11

Facts checked (read-only, 2026-12-11): the ledger holds R03-G08-01 … 08 pass, R03-G08-09 pending (closing),
R03-G08-10, X-R03-G08 and its three device gates pending, X-R03-G07 pass; `Catalog/experiences.json` lists
`r03-g08.phase-prism` (premium, puzzle, order 58) with empty palette, capabilities and quality tiers, no content and
`available` false; `Catalog/registrations.json` and `project.yml` do not name Phase Prism; Phase Prism has Core, Scene
and Experience targets with lit and geometry drawings, input and guide views, but no presenter, no public entry point,
no frame probe type, no schema-1 example, no scenario manifest and neither opt-in conformance; its core declares 13
controls (`prism.phase [chamber 0 … 23, direction −1 … 1]`, `prism.harmonic [packet 0 … 2, direction −1 … 1]`, both
whole ranges, then the shared tail of 11), writes snapshot schema 2 and declares four quality tiers; the play refuses
in the order `levelEnded`, `staleTick`, `unknownControl`, `badDirection`, `fixedChamber` or `harmonicLocked`,
`budgetExhausted`, and `nothingToUndo`, `nothingToRedo`, with the cues `shakeDial`, `lockDial`, `flashBudget` or none,
as `r03-g08.<reason>` (`PrismCodes.codePrefix`); the shared session adds `locked`, `not-whole`, `watching`,
`no-solution` and `watch-end`; a commit that solves ends the play, `impossible` ends it only on a level marked
`certifiedImpossible` (none of the 100), and every other judgement is `failedCommit` (bead dim or trap lit), which
leaves the play open, so `PhasePrismGame.end` never gives `level-failed` on a curriculum level; a save of schema 1
restores through `PhasePrismSave.migrateOneToTwo` (the shared `PuzzleSave.migrateOneToTwo`); a witness is a curriculum
entry's `moves: [PrismMove]` (variable `.chamber(i)` or `.harmonic(packet: p)`, direction ±1), and pp-001's is the
one move `chamber.0 +1` (budget 5); pp-001 … pp-005, the levels the shared `ArchivedScenarioPlan` reaches
(`reachableLevels` 5), each have one or two adjustable chambers, no fixed chamber, one packet with one allowed
harmonic and one solving setting, and every witness move there is a phase turn; fixed chambers first appear at
pp-022 and an adjustable harmonic at pp-041; `PhasePrismCrystal.variables` lists the adjustable packets first, then
the adjustable chambers by (layer, lane); the curriculum's largest level has 9 chambers, 3 packets and 6 traps, its
longest witness 10 moves, its largest budget 12; the largest curriculum scene is pp-093 (R03-G08-04 probe); the seven
earlier round-three presenters are 776 … 1,085 lines, their entry points 38 … 46, their scenario-move files
400 … 607 and their schema examples 35 … 39; Phase Prism's golden-frame pin table is `pins` (20 names: `vertex`,
`backdrop-vertex` and 18 `phase-prism-<part>.frag`), where the seven earlier tables are `pinnedShaderDigests`;
`scripts/phase_prism_regression.py` has no package part yet; the package-manifest experience table and the release
check have no Phase Prism row, and the device-row script finds every input from the experience id.

Answered autonomously under the owner's standing delegation (CLAUDE.md rule 7), safest well-supported option each
time, following R03-G07-10 and the owner's reuse ruling of 2026-12-03.

- Q: Should Phase Prism's presenter copy an earlier game's presenter code? → A: no. It is built on the shared presenter
  pieces unchanged (Q1 … Q8 and S1 … S7 of R03-G06-10, B1 … B3 of R03-G07-10), and a read-only comparison of the seven
  earlier presenters, entry points, scenario-move files, schema examples and presenter, fault and scenario tests (at
  plan; names removed, comments skipped) finds what they still each hold as game-independent code; anything found in two
  or more is lifted into the shared packages and the earlier games adopt it with their scenario manifests, presenter
  tests, probes, pins and saves byte-identical. The comparison (plan research R2) lifts C1
  (`ArchivedScenarioChecks.compatibilityRows`, VisualCoreTestSupport; adopters Gradient Locksmith, Bessel Fountain,
  Phase Prism), C2 (`ArchivedScenarioChecks.rejectionCarries`, VisualCoreTestSupport; Bessel Fountain, Phase Prism), C3
  (`PresenterChecks.witnessWin`, VisualCoreExperienceHost; Gradient Locksmith, Bessel Fountain, Phase Prism), C4
  (`ScenarioScript.stablySorted(_:by:)`, VisualCoreExperience; Gradient Locksmith, Bessel Fountain, Phase Prism) and C5
  (`ScenarioScript.firstUnsolvedPair`, VisualCoreExperience; B2's `failOnFirstUnsolvedPair`, so Gradient Locksmith,
  Color Alchemy Spires and Bessel Fountain unchanged in text, and Phase Prism), and leaves the rest per game with
  reasons (research R2 "Not lifted"). Phase Prism supplies only its drawings (`PhasePrismLitDrawing` with the
  `PhasePrismGeometryDrawing` fallback), views, summary words and moves; the entry point stays per game, since the
  registry names each `make`. A piece only Phase Prism needs (the open-ended Failure analog of Clarifications Q2) stays
  game code. Rejected: an eighth copy (owner reuse ruling); a lift with one user (no second game would adopt it).
  Impact: FR-R03G0810-002, 012; SC-R03G0810-006.
- Q: Which Phase Prism moves play each archived analog? → A: a move is `prism.phase [c, d]` for `.chamber(c)` and
  `prism.harmonic [p, d]` for `.harmonic(packet: p)`. The nudge is the level's first witness move f (legal from the
  start by construction) and the nudge back its inverse (same dial, opposite direction); a win is the certified
  witness's moves at steps 0, 1, 2, … then `play.commit`, `level-solved` (S1 `playWitness`); Gesture is the same moves 0
  steps apart; the iOS compatibility analog plays the witness's moves stably sorted (C4 `stablySorted`) by (dial kind in
  the puzzle's order, harmonic before phase, then index) through B3 `orderedIfLegal`, then `play.commit` (its six
  rows checked by C1 with the move controls `prism.phase` and `prism.harmonic`, the noun "move" and `commitLast`
  true); the sweep
  alternates f and its inverse while the budget allows (B2 `sweepFirstPair`); Undo/redo ends with `play.redo` refused
  `r03-g08.nothingToRedo`; Replay watches the kept solution and ends with `watch.step` refused `r03-g08.watch-end`.
  Failure: no curriculum level can end `level-failed`, so the analog takes the first pair whose move leaves the crystal
  unsolved from the start (C5 `firstUnsolvedPair` over the pairs (f, f⁻¹), (f⁻¹, f); f's pair first; one always exists
  on pp-001 … pp-005, where the start is unsolved and one setting solves), alternates it over the whole remaining budget
  (S2 `sendAlternating`), sends `play.commit` (accepted, a `failedCommit`, the play open, no outcome) and then the
  pair's move once more, refused `r03-g08.budgetExhausted`. The injections are `prism.phase [c, 2]` (zero tick: a
  direction beyond −1 … 1), `prism.phase [c, 0.5]` (NaN payload: JSON carries no NaN; refused `r03-g08.not-whole`),
  `prism.phase [−1, 1]` (negative parameter), and `prism.phase [24, 1]`, `prism.phase [n, 1]` and
  `prism.harmonic [m, 1]` (excess object index; n the level's chamber count, at most 9, and m its packet count, refused
  `r03-g08.unknownControl`, or out of range when m = 3), with c the nudge's chamber. The rejection scenario plays on
  pp-001 and pins only refusals: values outside the declared ranges, fractional values (`r03-g08.not-whole`), wrong
  value counts, `prism.harmonic [0, 1]` (`harmonicLocked`: pp-001's packet has one allowed harmonic), direction 0
  (`badDirection`), `prism.phase [1, 1]` and `prism.harmonic [1, 1]` (`unknownControl`), nothing to undo or redo, a
  locked `level.open` and watching without a kept solution (`no-solution`). Left out, with the reason: `fixedChamber`
  (no fixed chamber on pp-001 … pp-005; the core tests of R03-G08-01 and 08 prove it), `budgetExhausted` (pinned by the
  Failure analog), `levelEnded` (needs a solved level first) and `staleTick` (the engine stamps the step index). Every
  timing is in engine steps. Rejected: the shared `failOnFirstUnsolvedPair` or `spendAndFail` (both require
  `level-failed` and would break the build); marking a level impossible (changes the sealed curriculum). Impact:
  FR-R03G0810-005; SC-R03G0810-002.
- Q: Which snapshot example and scenario manifest does the candidate carry? → A: one schema-1 example on the shared
  `SchemaOneExampling` defaults (S4): `PhasePrismExperienceCore` supplies the id `r03-g08.phase-prism`, the seed 0 and
  the payload `PrismProgress.fresh.encoded()` (the R03-G08-07 progress object `migrateOneToTwo` accepts), which
  restores to pp-001 at its start setting (0 moves, tick 0, `open`), not aided, with the standard settings and no kept
  solutions, so its digest equals a fresh preparation's; without it the X follow-through app model tests fail
  (schema 2 > 1). The premium lock goes through the shared paths unchanged (`locked-without-entitlement`,
  `opens-with-entitlement`, the UI test with `-uitestEntitlement premium`, an app unit test without it). The manifest
  is built by the shared `ArchivedScenarioBuilder` over `PhasePrismScenarios: ArchivedScenarioMoving`, on
  `ArchivedScenarioPlan(gameCode: "R03-G08", levelPrefix: "pp", seeds:)` with the 80 archived seeds verbatim (round3.md
  lines 9482 … 9561) and the cases F001 … F050 (lines 9566 … 9615): 141 scenarios (9 standard, `full-playthrough` over
  pp-001 … pp-003, `hero`, 80 acceptance, 50 fault), row r on level (r − 1) mod 5 + 1, case f on (f − 1) mod 5 + 1
  after 9 · f ticks, every expectation derived by play from seed 0 and written by the scenario tests with
  `UPDATE_SCENARIO_MANIFEST=1`. Rejected: a game-specific lock check (duplicates E-15's shared gate); scenarios on the
  archived level numbers (the checked restore refuses a locked level); hand-written expectations. Impact:
  FR-R03G0810-003, 005, 011; SC-R03G0810-001, 002.
- Q: Which device rows cover the six open device tasks? → A: eight rows in Bessel Fountain's pattern: PP-D1 launch,
  first frame and the premium lock; PP-D2 frame time and memory per tier, the pp-093 scene (the largest) included
  (T-R03G0804-016, T-R03G0805-020, T-R03G0809-040); PP-D3 memory, thermal state and the 30-minute stress session on D3
  only (T-R03G0805-020, T-R03G0809-040); PP-D4 touch latency, the sweep feel of the dials, VoiceOver and the hardware
  keyboard (T-R03G0806-031); PP-D5 tutorial with VoiceOver and Dynamic Type at the largest size in the level list,
  manual and non-gating (T-R03G0807-024, T-R03G0806-031); PP-D6 progress across a real termination and relaunch
  mid-level and airplane-mode play to level 100 (T-R03G0808-023); PP-D7 the playthrough of levels 1–3 and watching a
  kept solution (T-R03G0808-023); PP-D8 packet, ring and cage clues with Differentiate Without Color, Reduce Flashing,
  Reduce Motion, the portrait first view on the phone and the look on device screens (T-R03G0807-024,
  T-R03G0805-020). Every row is "pending device campaign" until after ImplementationLock-100, on D1, D2, D3 in that
  order; D3 stays on iPadOS 26.5. On the simulator the caps are zero live GL objects after teardown, presenter memory
  growth under 2 MiB over 12 open/close cycles and the isolated 16 MB bound of R03-G08-09; on D3 no number is claimed
  (PP-D2, PP-D3 measure it; the core's tier 0 … 3 is the only lever). A lit drawing that cannot prepare or draw sets
  `fallbackReason`, releases its GPU objects and hands drawing to `PhasePrismGeometryDrawing`; play and digests go on,
  the guide notes the fallback while clues are on, no probe is declared, and a presenter test forces it through the
  setup seam. The package-manifest script learns Phase Prism by one more experience-table row (the six target
  folders and the scenario manifest, `Core/Resources/PhasePrismCurriculum.json`, the shader table `pins` of
  `PhasePrismGoldenFrameTests` with its 20 names, output under `docs/apps/phase-prism/`); the device-row script needs
  no change. Rejected: device numbers inferred from simulator runs (rule 9); a blank frame or second renderer on
  fallback (rule 4). Impact: FR-R03G0810-004, 007 … 010; SC-R03G0810-003, 004, 005.
- Q: What do the two opt-in conformances need? → A: one empty extension each, no member, no digest or text change.
  `QualityTierReading` (VisualCoreExperience) requires only `var qualityTier: Int { get }`, which
  `PhasePrismExperienceCore` already has (`public private(set)`, 0 … 3, `qualityTiers` 4); the default
  `drawTier(lookCount:)` then clamps it to the look table; the file goes in the Scene target, beside the core.
  `PuzzleTutorialText` requires `associatedtype Rules: LevelProgressRules`, `static func restore(step: Int) ->
  TutorialContractProgress`, `static func instruction(progress:levelID:enabled:) -> String?` and `static func
  ideaCard(levelID:progress: LevelProgress<Rules>, enabled:) -> String?`; `PrismTutorial` (public enum, Core target)
  declares all three with those signatures, and `Rules` is inferred as `PrismLevelRules` from `ideaCard`'s
  `PrismProgress` (`LevelProgress<PrismLevelRules>`). `PhasePrismCore` already depends on `VisualCoreExperience`
  (R03-G08-09), so the two conformances need no `Package.swift` edge. `Packages/ExperiencesRound03/Package.swift`
  does change for the presenter (plan research R7): `PhasePrismExperience` and `PhasePrismExperienceTests` do not
  depend on `VisualCoreExperienceHost` today and each gains that product of `VisualCoreRendering`, iOS only, as
  Bessel Fountain's targets did at R03-G07-10; no target or product is added. Rejected: presenter-local tier and
  tutorial wiring (copies the shared guide state). Impact: FR-R03G0810-001, 002, 004.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Phase Prism opens inside the one app (Priority: P1) 🎯

A person holding the premium unlock opens Phase Prism from the launcher of a debug build with candidates shown and
plays it exactly as the package tests play it: the crystal, its lanes, chambers, packets, beads, target rings and
trap cages appear, a dial is turned, a level is solved and the next one opens. Without the unlock it does not open.

**Why this priority**: the integration gate can only verify an experience the app can open.

**Independent Test**: a debug build with `-vcCandidates` and the automation entitlement opens Phase Prism, reaches a
rendered first frame of level pp-001 and solves it with its witness (one quarter turn of chamber 0, then Check)
through the control panel; without the entitlement the paywall is shown instead.

**Acceptance Scenarios**:

1. **Given** a debug build launched with `-vcCandidates` and the entitlement granted, **When** Phase Prism is
   opened, **Then** its first frame is rendered by the GL path (non-blank, probes pass) and the spoken summary names
   level 1, its chambers, its packets, its target rings and traps and the moves left.
2. **Given** the same build without the entitlement, **When** Phase Prism is chosen, **Then** the paywall appears
   and no frame of the experience is drawn.
3. **Given** a build without `-vcCandidates`, **When** the launcher is listed, **Then** Phase Prism is absent and the
   catalog reports the same available count as before this feature.

### User Story 2 - The verification runner can run Phase Prism's scenarios (Priority: P1)

The X gate's runner opens the candidate by id, runs each scenario of its manifest through the real core and renderer
and compares the digests it reaches with the manifest.

**Why this priority**: it is the X gate's evidence path; without it X-R03-G08 cannot be recorded.

**Independent Test**: the manifest loads, every scenario's entries are declared controls, and replaying the scenarios
on the host reproduces every expected digest; a dry run of the runner lists every scenario for the id.

**Acceptance Scenarios**:

1. **Given** the scenario manifest, **When** it is regenerated from the core, **Then** it is byte-identical to the
   committed file.
2. **Given** each scenario, **When** it is replayed through the core from seed 0, **Then** it reaches its expected
   digest and outcome (`level-solved` for `completion` and `full-playthrough`, a typed refusal for `rejection`).
3. **Given** the runner's dry run for `r03-g08.phase-prism`, **When** it plans, **Then** it finds the registration,
   the manifest and every scenario, and the content audit finds no shortfall.

### User Story 3 - The package is accounted for by hash (Priority: P2)

A reviewer can tell from one file exactly which sources, resources, shaders and fixtures make up the Phase Prism the
app links, and a check fails by name the moment any of them changes without the manifest being renewed.

**Why this priority**: the device campaign must test the same experience the simulator gates verified.

**Independent Test**: the package manifest check passes on the committed tree; changing one byte of a source, adding
a file or deleting one fails with the file's path and the kind of difference.

**Acceptance Scenarios**:

1. **Given** the committed tree, **When** the package manifest check runs, **Then** it passes and reports the file
   count and the curriculum and shader digests.
2. **Given** a source with one changed byte, **When** the check runs, **Then** it fails naming that path `changed`.
3. **Given** a new file in a Phase Prism target directory, **When** the check runs, **Then** it fails naming it
   `unlisted`; a deleted one fails as `missing`.

### User Story 4 - The device campaign knows exactly what to run (Priority: P2)

When the device lab starts after the lock, one checked definition says which rows to run on D1, D2, D3, what the
owner does by hand, what is measured and what passes; every earlier "after the lock" promise of Phase Prism is
covered.

**Why this priority**: device work begins only after ImplementationLock-100, but its definition must not be
improvised.

**Independent Test**: the device-row check passes for `r03-g08.phase-prism`; removing a covered task, a row field or
a scenario, or adding a measured value, fails with a named reason.

**Acceptance Scenarios**:

1. **Given** the device-row definition, **When** it is checked, **Then** every scenario it names exists in the
   manifest and every row has devices, procedure, measurements, pass condition, owner steps and the status "pending
   device campaign".
2. **Given** the six open device tasks of R03-G08-04 … 09, **When** they are compared with the rows, **Then** each is
   covered by at least one row.
3. **Given** the release check, **When** its steps are listed, **Then** it contains `package-manifest-r03-g08` and
   `device-rows-r03-g08`.

### User Story 5 - No device success is claimed (Priority: P3)

Nothing in the repository says Phase Prism ran, performed or was verified on a device.

**Why this priority**: fabricated device evidence is forbidden (CLAUDE.md rule 9; Auto-Creator.md section 6.3).

**Independent Test**: the device-row check rejects any result field, measured value or status other than "pending
device campaign"; the README and the campaign plan say the device rows are pending.

**Acceptance Scenarios**:

1. **Given** a row with a `result` or a measured number, **When** it is checked, **Then** the check fails naming the
   field.
2. **Given** the ledger, **When** this feature is recorded, **Then** the device gates of R03-G08 stay pending.

### Edge Cases

- The core's snapshot schema changes after the manifest is generated → the manifest's digests change; regeneration is
  a test step, and the package manifest check names the changed files.
- A scenario's entry names a control the core does not declare → the manifest test fails before the runner sees it.
- The phase dial of a fixed chamber, or the harmonic dial of a packet with one allowed harmonic, is stepped → the core
  refuses it (`fixedChamber`, `harmonicLocked`); the `rejection` scenario pins `harmonicLocked` on pp-001 (its one
  packet has one allowed harmonic); `fixedChamber` is left out of the manifest, since no level the scenarios reach
  (pp-001 … pp-005) has a fixed chamber (the first is pp-022), and stays proved by the core tests.
- A reordered list of witness turns → every turn is legal in any order (phases wrap on the ring of 4, harmonics cycle
  in the sorted allowed list; only the budget limits steps), so the iOS compatibility analog plays the witness sorted
  by (dial kind, index) with the shared `stablySorted` (C4) through the shared `orderedIfLegal` (B3), which still
  checks every step and falls back to the witness's own order; the order is recorded in the scenario's entries,
  never decided at replay.
- A failed Check never ends a curriculum level (`failedCommit` leaves the play open; `impossible` only on a level
  marked `certifiedImpossible`, and none is) → the Failure analog spends the budget, commits with no outcome and pins
  the next dial step refused `r03-g08.budgetExhausted`; it never expects `level-failed`.
- A step lands between two witness ticks → scenarios use the witness's own ticks, so a replay never depends on frame
  timing.
- A step of direction 0 → refused (`badDirection`) with an unchanged digest; a chamber or packet the level lacks →
  refused (`unknownControl`).
- A Check on a setting that solves nothing → `failedCommit` (bead dim or trap lit) leaves setting, moves and history
  unchanged; a repeated Check returns the same judgement and the same digest.
- The beads shimmer with the beat and glow with the highlight and the tier → no scenario digest reads the look;
  probes sit on the backdrop only (every palette's backdrop channel at most 0.05).
- The candidate is opened while its preparation is cancelled → `cancel-prepare` expects no frame after deactivation.
- The premium lock is bypassed through a deep route (automation launch, restore) → the app's entitlement gate tests
  cover the candidate's id too.
- A shared piece used or lifted here changes an earlier round-three game's scenario manifest by one byte → that game's
  manifest test fails; the change is wrong and is corrected, never the pinned file.
- The lit drawing fails to prepare or draw → the unlit geometry drawing (`PhasePrismGeometryDrawing`) takes over,
  play continues with unchanged digests and no probe is declared on that frame.
- A file inside a Phase Prism target is generated by a build (`.build`, DerivedData) → never in the manifest.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0810-001**: The one app's project MUST link the round-three package's `PhasePrismExperience`,
  `PhasePrismScene` and `PhasePrismCore` products into the app target, with no new target, bundle identifier or
  scheme.
- **FR-R03G0810-002**: The package MUST expose a public entry point with the catalog id `r03-g08.phase-prism` and a
  factory with the registry's parameter list (id, storage, reduce motion, reduce flashing) returning an experience
  whose presenter adapts the existing scene compiler, lit and geometry drawings, input and guide views to the shared
  experience host on the shared presenter pieces unchanged; the core MUST opt in to `QualityTierReading` and
  `PrismTutorial` to `PuzzleTutorialText`, each an empty extension that adds no member.
- **FR-R03G0810-003**: The app's registry MUST list Phase Prism among the candidates (with its scenario manifest, a
  snapshot example for every schema below the current one — schema 1, the fresh `PrismProgress` through the shared
  `SchemaOneExampling` defaults, restoring to the fresh preparation's digest — and opening seed 0) and MUST NOT list
  it among the integrated experiences; the catalog keeps it unavailable.
- **FR-R03G0810-004**: The presenter MUST draw at the core's quality tier (`drawTier(lookCount:)`), declare frame
  probes the drawn frame shows (none on the fallback frame), speak a summary naming the level, the chambers, the
  packets, the target rings and traps, the moves and the outcome, hand drawing to `PhasePrismGeometryDrawing` with
  unchanged digests when the lit drawing sets `fallbackReason`, and release every GPU resource at teardown and at a
  memory warning.
- **FR-R03G0810-005**: The scenario manifest MUST contain the nine standard scenarios, `full-playthrough`, `hero`,
  `acceptance-01` … `acceptance-80` (rows R03-G08-S001 … S080) and `fault-01` … `fault-50` (cases F001 … F050), each
  with its seed, its control entries and its expected digests, generated from the core and committed, each row and
  case on level (n − 1) mod 5 + 1 with the analog moves of Clarifications Q2 (the Failure analog ending open with
  `r03-g08.budgetExhausted`, never `level-failed`); the GL side of each fault case MUST be exercised by presenter
  simulator tests named after the case.
- **FR-R03G0810-006**: `Catalog/registrations.json` MUST hold Phase Prism's entry: capabilities, four quality tiers
  (`level-0` … `level-3`), a palette taken from the look table, content (curriculum digest and 100 levels), the
  manifest path, no permissions and a summary of at most 300 characters; the catalog build MUST fill the catalog's
  empty fields from it.
- **FR-R03G0810-007**: `docs/apps/phase-prism/package-manifest.json` MUST list the sha256 of every tracked file of
  the Phase Prism target directories and of the scenario manifest, plus the curriculum digest and the 20 shader pins
  read from the `pins` table of `PhasePrismGoldenFrameTests`, sorted by path.
- **FR-R03G0810-008**: The package manifest check MUST recompute the manifest and fail naming every `changed`,
  `missing` or `unlisted` path; it MUST run in the release check and as the `package` part of the game's regression
  command.
- **FR-R03G0810-009**: `docs/apps/phase-prism/device-rows.json` and `device-campaign.md` MUST define rows PP-D1 …
  PP-D8 on D1, D2, D3 in that order (the 30-minute stress session on D3 only), covering the six open device tasks as
  mapped in Clarifications Q4, launch and first frame, and the premium lock, each "pending device campaign", with
  owner steps written as owner-only; D3 stays on iPadOS 26.5.
- **FR-R03G0810-010**: The device-row check MUST accept `r03-g08.phase-prism` with its rules unchanged, and
  `release_check.py` MUST run it as `device-rows-r03-g08`; the script tests MUST pass the real definition and fail
  each planted defect by name.
- **FR-R03G0810-011**: An app UI test MUST open the candidate with the automation entitlement, reach the first frame
  and solve level pp-001 through the panel; an app unit test MUST show it locked without the entitlement and absent
  without `-vcCandidates`.
- **FR-R03G0810-012**: The packaging MUST use the shared scenario plan, scenario script, archived scenario builder,
  presenter pieces, hosted view, input host, test kits and script experience tables unchanged (additions only); any
  presenter, scenario-move, schema-example, probe, script-test or presenter, fault and scenario test code the seven
  earlier games still hold as game-independent code (found by the plan's copy check) MUST be lifted into the shared
  packages or scripts, each earlier game adopting every lift its types fit, with their scenario manifests, presenter
  test results, probes, pins and saves unchanged (the plan's check lifts C1 … C5, Clarifications Q1); every new
  shared declaration MUST carry `///` documentation and be recorded in the public API baseline; no file, test name,
  README line or ledger note MAY claim device success, and README and the testing document MUST describe the
  candidate, the package manifest and the pending device rows.

### Input schema (the candidate's controls, unchanged from R03-G08-08)

| Control | Values | Notes |
|---|---|---|
| `prism.phase` | chamber 0 … 23, direction −1 or +1 | turn a chamber's phase dial a quarter; one move |
| `prism.harmonic` | packet 0 … 2, direction −1 or +1 | step a packet's harmonic one place; one move |
| `play.undo`, `play.redo`, `play.restart`, `play.commit` | none | the play's history and Check |
| `level.open` | level 1 … 100 (a locked level refused) | open a level |
| `hint.next` | none | the next hint rung |
| `watch.start` | level 1 … 100 | watch a kept solution |
| `watch.step`, `watch.stop` | none | |
| `settings.tutorial` | 0 off, 1 on | |
| `settings.clues` | 0 system, 1 on, 2 off | |

Values the level does not have (a chamber or packet outside its crystal, a fixed chamber, the harmonic dial of a
one-harmonic packet, a direction of 0, a step past the budget, any action after the level ended, a stale tick, an
empty undo or redo) are refused by the core with a typed reason (`unknownControl`, `fixedChamber`, `harmonicLocked`,
`badDirection`, `budgetExhausted`, `levelEnded`, `staleTick`, `nothingToUndo`, `nothingToRedo`), as R03-G08-01 … 08
proved; the session adds `locked`, `not-whole`, `watching`, `no-solution` and `watch-end` under `r03-g08.`.

### Nonfunctional guardrails

- Shaders compile during preparation, never on the first interactive frame (E-01).
- Tier changes never change the digest (E-13); teardown leaves zero live GL objects (E-09).
- No network symbol, no purchase call and no ad or tracking code in the experience (E-14, E-15).
- Each test run under 540 s; host tests short; no wall-clock assertion on CI.
- No new or changed shader: the candidate draws with the 18 program classes pinned by R03-G08-09's 20 expanded
  sources (their digests in the package manifest); a pin mismatch fails the package check.
- No random source and no clock in any scenario or digest: scenarios are deterministic control lists from seed 0.
- Originality and licensing: every added file is written in this repository; no third-party code, font, image, sound
  or data is added.
- Resource caps: on the simulator, zero live GL objects after teardown, presenter memory growth under 2 MiB over 12
  open/close cycles and the R03-G08-09 isolated footprint bound of 16 MB unchanged; the save stays within the shared
  65,536 bytes; on D3 no number is claimed here (PP-D2 and PP-D3 measure frame time, memory and thermal state per tier
  after ImplementationLock-100).
- Evidence types: exact command exit (`run-check` attestations), independent replay (the scenario test replays every
  scenario twice), renderer screenshots (UI test attachment, `hero` still), source hashes (package manifest),
  simulator result bundles; signed device samples only in the device campaign after ImplementationLock-100.

### Impossible states (rejected by construction)

- A candidate that is also integrated, or available in the catalog before X-R03-G08.
- A premium experience drawn without the entitlement.
- A scenario whose expected digest was written by hand rather than reached through the core.
- A device row with a result, a measured value or a status other than "pending device campaign".

### Replay strategy

Every scenario is a list of control entries from seed 0; the expected digest is the core's digest after replaying
them, and the host test replays each one twice and compares. A kept solution replays through `watch.*` as in
R03-G08-08.

### Response to an invalid action

The core refuses it with a typed reason and an unchanged digest (as R03-G08-08 proved); the presenter shows the
refusal text and its cue (dial shake, dial lock or budget flash) and plays no success cue; the scenario `rejection`
pins such refusals.

### UI behavior

The control panel shows the chambers with their phases (fixed or adjustable), the packets with their harmonics, the
target rings with their readings and the move budget, a chamber and packet picker, turn buttons for the chosen
chamber's phase dial and the chosen packet's harmonic dial, Undo, Redo, Restart, Check (commit), Hint, the level
list, the guide and Watch; everything is reachable by touch alone and labelled for VoiceOver; text scales without
clipping (E-12). Panel buttons are labelled buttons, never a segmented picker.

### Limits

100 levels in five bands of 20; crystals of 2 … 6 lanes and 1 … 8 layers; at most 24 chambers (at most 8
adjustable), 3 packets and 12 traps by the level format (the curriculum's largest: 9 chambers, 3 packets, 6 traps);
141 scenarios (manifest under 4 MiB); 8 device rows; one candidate.

### Counterexamples (what must fail)

1. A registration that puts Phase Prism among the integrated experiences → the app unit test fails (not a candidate)
   and the catalog report shows one more available experience.
2. A package manifest left stale after a shader edit (for example the rings fragment) → the check fails naming the
   shader file `changed`.
3. A device row carrying `"result": "pass"` → the device-row check fails naming the field.

### Code-only art acceptance

Screenshots of the candidate are captured from the GL renderer inside the app (the UI test's first-frame attachment
and the runner's `hero` still), never mockups; they are supporting evidence only and never prove a rule.

### Key Entities

- **Candidate registration**: id, core type, snapshot examples, opening seed, scenario manifest, factory.
- **Scenario manifest**: schema, experience, kind, round, controls, scenarios (name, seed, entries, expect).
- **Archived scenario plan, scenario script and archived scenario builder** (shared, used unchanged): the game's id
  prefix, level prefix and 80 seeds; the step index and entries; the manifest assembly, the nine standard scenarios
  and the condition and fault dispatch over the game-moves protocol.
- **Prism scenario game** (`PhasePrismScenarios`, game code): the moves of Clarifications Q2 over the witness
  `moves: [PrismMove]`, the move pairs (f's first), the sorted compatibility order, the open-ended Failure analog and
  the injection lists; the frame probes the `hero` and Graphics scenarios expect.
- **Schema-1 example**: the id `r03-g08.phase-prism`, seed 0 and the fresh `PrismProgress` bytes, through the shared
  `SchemaOneExampling` defaults.
- **Shared presenter pieces** (used unchanged, plus the lifts C1 … C5 of Clarifications Q1): what the earlier
  presenters, scenario files and tests held as game-independent code; each game supplies its drawings, views, words
  and moves.
- **Package manifest**: schema, experience, files (path, sha256), curriculum digest, shader pins.
- **Device row**: id, title, devices, procedure, measurements, pass, gating, covers, owner_steps, status.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0810-001**: A debug build with candidates shown opens Phase Prism to a first frame and solves level 1;
  the same build without the unlock shows the paywall; a build without candidates lists the same available
  experiences as before.
- **SC-R03G0810-002**: 141 of 141 scenarios reproduce their expected digests twice on the host; the regenerated
  manifest is byte-identical.
- **SC-R03G0810-003**: The candidate's simulator runs on iOS 27.2 and 26.5 pass with zero live GL objects after
  teardown, memory growth under 2 MiB over 12 open/close cycles, the isolated footprint within 16 MB, and the forced
  fallback keeping the digest.
- **SC-R03G0810-004**: The package manifest check passes on the committed tree and fails 3 of 3 planted differences
  (changed, missing, unlisted) by path.
- **SC-R03G0810-005**: The device-row check passes with 8 rows and fails each planted defect by name; 6 of 6 open
  device tasks are covered.
- **SC-R03G0810-006**: The release check and the regression command include the package manifest and device-row
  steps and pass; the seven earlier games' scenario manifests are unchanged (0 bytes differ), their presenter suites
  pass with the same probes, and their package manifests differ only in the sha256 of adopted sources (curriculum
  digest, shader pins and scenario-manifest hash unchanged).
- **SC-R03G0810-007**: CI's local mirror passes with the new files.
- **SC-R03G0810-008**: Zero device results exist for R03-G08; its device gates stay pending.

## Assumptions

- The shared experience host, entitlement gate, catalog build and verification runner are reused unchanged.
- Bessel Fountain's presenter, entry point, scenario moves, schema example and conformances (R03-G07-10, built on the
  lifts Q1 … Q8, S1 … S7 and B1 … B3) are the model; what they still share with the other six games is lifted rather
  than copied. A read-only comparison at specify (names removed, comments skipped) found Bessel Fountain's entry
  point (20 lines, 12 differing from Gradient Locksmith's), shell test and fault tests (197 lines, 180 differing) to
  be game code; the presenter's game-independent steps are already shared. The plan's copy check (research R2)
  refined the shell test: 39 of Bessel Fountain's 83 normalized shell-test lines match Gradient Locksmith's after
  renaming, all of them declarations of game-typed constants and the witness struct's initialiser, so no lift
  follows; it lifted C1 … C5 (Clarifications Q1) from the scenario tests, presenter tests and scenario files.
- One-line opt-ins, not lifts (Clarifications Q5): `QualityTierReading` on `PhasePrismExperienceCore` (it already
  holds `qualityTier` and `qualityTiers` 4) and `PuzzleTutorialText` on `PrismTutorial` (it already declares
  `restore(step:)`, `instruction(progress:levelID:enabled:)` and `ideaCard(levelID:progress:enabled:)` with the
  protocol's signatures, `Rules` inferred as `PrismLevelRules`), as Bessel Fountain did; the conformances need no
  `Package.swift` edge (the presenter's `VisualCoreExperienceHost` edge is separate, Clarifications Q5).
- The open device tasks of R03-G08-01 … 09 are exactly six: T-R03G0804-016 (frame time and memory of the largest
  curriculum scene, pp-093), T-R03G0805-020 (lit GPU time per tier, thermal behaviour, the look), T-R03G0806-031
  (touch latency, sweep feel, VoiceOver, hardware keyboard), T-R03G0807-024 (tutorial with VoiceOver, Dynamic Type,
  clues with Differentiate Without Color, Reduce Flashing and Reduce Motion, portrait first view), T-R03G0808-023
  (real termination and relaunch, airplane-mode play to level 100) and T-R03G0809-040 (frame time and memory per
  tier).
- X-R03-G08 (a later gate) runs the full verification, makes the candidate available and flips the catalog flag; its
  follow-through adds Phase Prism's opening seed to the app model tests' set.
- `ExperienceRegistry.candidates` is empty (Bessel Fountain is integrated, X-R03-G07 pass); the other facts checked
  are listed under Clarifications, session 2026-12-11.
- `Apps/VisualCore/Tests/Unit/AppModelTests.swift:138` uses `r03-g08.phase-prism` as its synthetic, unregistered
  debug candidate; once Phase Prism is registered that id would collide with the real registration, so the
  synthetic id (and its comment) moves to the next unregistered catalog row, `r03-g09.polar-waveglass`, as
  R03-G07-10 moved it from `r03-g07` to `r03-g08` (plan research R1).

## Source provenance

`docs/archive/planning/rounds/round3.md` lines 9301–9374 (this feature's prompts) and 9479–9615 (the game's
acceptance rows and fault cases); the canonical overrides of Auto-Creator.md sections 19, 21 and 22.2; ADR-0009.

## Exit gates

R03-G08-10 is recorded only after: the host tests (scenarios, manifest, shared pieces, the seven earlier games'
unchanged manifests), the shared presenter check C3 on iOS 27.2, the API baseline and documented-API checks, the
`Package.swift` build after the two host edges, the app unit and UI tests for the candidate on iOS 27.2, the
candidate's package simulator
tests on iOS 27.2 and 26.5, the earlier games' presenter suites on both runtimes when a lift touches them, the script
tests, the release-check steps, the regression commands, CI's local mirror, the reference regression and the
documentation check pass as `run-check` attestations; Spec Kit converged; the gate sealed.

## New files (proposals)

- `Packages/ExperiencesRound03/PhasePrism/Experience/PhasePrismExperience.swift` (entry point)
- `Packages/ExperiencesRound03/PhasePrism/Experience/PhasePrismPresenter.swift` (adapter)
- `Packages/ExperiencesRound03/PhasePrism/Scene/PhasePrismScenarios.swift` (the game's moves and frame probes)
- `Packages/ExperiencesRound03/PhasePrism/Scene/PhasePrismSchemaExample.swift` (schema-1 example)
- `Packages/ExperiencesRound03/PhasePrism/Scene/PhasePrismExperienceCore+QualityTier.swift`,
  `Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismTutorial+Text.swift` (conformances, one empty extension
  each; they need no `Package.swift` edge)
- `Packages/ExperiencesRound03/PhasePrism/scenario-manifest.json`
- `Packages/ExperiencesRound03/PhasePrism/SceneTests/PhasePrismScenarioTests.swift`
- `Packages/ExperiencesRound03/PhasePrism/ExperienceTests/PhasePrismPresenterTests.swift`,
  `PhasePrismFaultTests.swift`, `PhasePrismShellTest.swift`
- `Apps/VisualCore/Tests/Unit/PhasePrismCandidateTests.swift`, `Apps/VisualCore/Tests/UI/PhasePrism/` (the UI test)
- `docs/apps/phase-prism/package-manifest.json`, `device-rows.json`, `device-campaign.md`
- edits (not new files): `project.yml`, `Packages/ExperiencesRound03/Package.swift` (`VisualCoreExperienceHost`,
  iOS only, on `PhasePrismExperience` and `PhasePrismExperienceTests`), `Catalog/registrations.json`, the app
  registry, `Apps/VisualCore/Tests/Unit/AppModelTests.swift` (synthetic candidate id `r03-g08.phase-prism` →
  `r03-g09.polar-waveglass`), the real-catalog registrations list, the script tests' linked products, the
  package-manifest experience table (shader table `pins`), `release_check.py` (package, device-row and UI chunk
  steps) and the regression command's presenter run and `package` part
- shared: `Packages/VisualCore/Sources/VisualCoreTestSupport/ArchivedScenarioChecks+Rows.swift` (C1, C2),
  `Packages/VisualCoreRendering/Sources/VisualCoreExperienceHost/PresenterChecks+Win.swift` (C3) and
  `Packages/VisualCore/Sources/VisualCoreExperience/ScenarioScript+Order.swift` (C4, C5), each with its tests;
  `ScenarioScript+Pairs.swift` (B2 calls C5); Gradient Locksmith's (C1, C3, C4) and Bessel Fountain's (C1 … C4)
  scenario files, scenario tests and presenter tests reduced to their game parts; the API baseline

## Rejecting this feature as a duplicate

Reject it if Phase Prism is already registered (as candidate or integrated), if a presenter or scenario manifest for
it already exists, or if a package manifest or device-row definition for `r03-g08.phase-prism` exists; in that case
write an audit of the existing pieces instead.
