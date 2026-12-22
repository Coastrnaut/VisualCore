# Feature Specification: R03-G09-10 — Polar Waveglass: Implementation lock and device-ready production packaging

**Feature Branch**: `r03-g09-10-implementation-lock-and-device-read` (spec directory only; work on `main`)

**Created**: 2026-12-22

**Status**: Draft

**Ledger gate**: R03-G09-10 (migration ledger, game feature of experience R03-G09) · FR-R03G0910-###,
SC-R03G0910-###, T-R03G0910-###

**Input**: the archived R03-G09-10 `/speckit-specify` prompt (round3.md line 10370) with the canonical overrides of
the invocation. Product intent: "Tune radial and angular wave modes to turn a disk into an iris pattern." Feature
contract: "XcodeGen target integration, automation-only signed build, manifests, artifact hashing and no fabricated
device success." Math basis: u(t) = Σ A_i sin(ω_i t + φ_i) and 3D path sampling with quantized ω_i ratios and phases;
as built (R03-G09-01), a glass disk of base radius `base` whose rim is sampled at 24 spokes, r(j) = base + Σ over
lenses of amplitude · C[(petals · j − twist) mod 24] with C the pinned integer cosine table of the shared
`CyclicProfile` (scale 16), every lens an angular wave mode with a petals dial (1 … 6), an amplitude dial (1 … 4) and
a twist dial (0 … 23, whole 15° steps); solver basis: bounded enumeration of the adjustable dials (at most 1,000,000
settings) over the shared `ProductSearch` with a count of every solving setting and a refutation certificate.

Canonical overrides (Auto-Creator.md sections 19 and 21):

- **"Implementation lock" inside a game feature** reads as the experience's integration gate `X-R03-G09` (section
  21.3). This feature makes Polar Waveglass ready for that gate; it does not record it.
- **"XcodeGen target integration" (ADR-0009).** No app target, bundle identifier, scheme or store listing. The one
  app's project links Polar Waveglass's three products of the round-three experience package (`PolarWaveglassCore`,
  `PolarWaveglassScene`, `PolarWaveglassExperience`) and registers Polar Waveglass as a *candidate*: it carries its
  scenario manifest so the verification runner can open it, but it stays unavailable in the catalog and outside the
  integrated list until X-R03-G09's follow-through moves it, exactly as R03-G01-10 … R03-G08-10 did.
- **"Automation-only signed build"** reads as: the one app builds for the simulator with the automation flag and the
  candidate inside; device signing (team, certificate, profile) is an owner-only action and is not touched. The
  device campaign records it as BLOCKED_OWNER_ACTION when it starts.
- **Money.** Premium experience under the shared USD 1.99 non-consumable (tier `premium`, shared purchase controller);
  the archived design's proposed price of $2.99 (round3.md line 9624) is superseded by the one-price rule. The
  experience contains no purchase code and never asks the store; the app's entitlement gate decides whether it opens.
  No advertising, analytics identifiers, subscriptions, consumables or accounts, ever.
- **Identity.** One mechanic: the player steps each lens's petals dial and amplitude dial through their allowed
  values and turns its twist dial a 15° step at a time (on the ring of 24), within the move budget, until the rim's
  crests are exactly the gates' spokes, each crest inside its gate's radius window, and the rim sweeps through no
  shard, then presses Check. One shader signature: a thin-film glass disk whose film follows the rim's relative
  radius ρ, an emissive rim in the palette's rim colour with a travelling shimmer and a solved gain, gold beads on
  held crests, amber misplaced and red-tinted stray beads, cyan held gates, frosted shards turning red when crossed,
  glass lens centres with pointers and a steel frame, over five dark radial palette backdrops (moonglass, tidepool,
  nacre, aurora, ember), among the 19 pinned expanded sources of `PolarWaveglassGoldenFrameTests` (the two vertex
  stages `vertex` and `backdrop-vertex` and 17 `polar-waveglass-<part>.frag` programs). Both are R03-G09-01 … 09's and
  unchanged here.
- **Devices.** No device is contacted, listed or installed. Every device row stays "pending device campaign" until
  after ImplementationLock-100; D3 stays on iPadOS 26.5.
- **Reuse (owner ruling 2026-12-03).** The packaging pieces R03-G02-10 … R03-G08-10 lifted (the archived scenario
  plan, scenario script and archived scenario builder, the shared presenter pieces Q1 … Q8 and B1, the scenario and
  test pieces S1 … S7, B2, B3, C1 … C6 and the scenario and move-and-back checks, the hosted view and input host, the
  presenter, fault and scenario test kits, the package-manifest and device-row experience tables) are used unchanged;
  any further game-independent piece Polar Waveglass needs that one of the eight earlier round-three games still
  holds as game code is lifted, with those games' scenario manifests, package digests, pins and saves byte-identical.
- **Prior completions (traceability, the last two):**
  - R03-G09-08 (pass 2026-12-22): the experience core (`PolarWaveglassExperienceCore`, snapshot schema 2 with the
    1 → 2 migration `PolarWaveglassSave.migrateOneToTwo` on the shared `PuzzleSave.migrateOneToTwo`, digest domain
    `r03-g09.polar-waveglass.v2`), a restore that re-checks the stored setting in closed form (`RingTurns.holds`,
    lifted into VisualCoreMath, Phase Prism adopting it), 14 saved states restored to pinned digests, 77 malformed
    saves refused with typed reasons, kept solutions and watching, 100 of 100 levels solved and kept offline, the
    largest honest save 51,747 bytes within the shared 65,536, and the privacy audit at 0 findings.
  - R03-G09-09 (pass 2026-12-22, recorded at `fed5b9bab`): `PolarRegression` names each catalog alteration,
    all 100 witnesses replayed and re-solved, 21 golden frames and 19 shader pins, 44 (class,
    tier) parity pairs within 2/255, quality tiers 0 … 3 on the core, the 12-checkpoint session transcript, 12
    open-close cycles (+49,152 bytes, no GPU part left, the isolated 16 MB bound), stills equal to 0/255 across both
    runtimes, R03-G09-09's lifts R1 (`moves(fromOutput:)`) and R2 (`GoldenFrameSuite.drawingProblems`, not
    research.md's sections R1, R2) in VisualCoreTestSupport, and the one regression command
    `scripts/polar_waveglass_regression.py` (parts host, sim27, sim26, memory, stills); its presenter run and package
    part are added by this feature.

## Clarifications

### Session 2026-12-22

Facts checked (read-only, 2026-12-22), beyond those of the specify step under Assumptions: Phase Prism's presenter
(`PhasePrism/Experience/PhasePrismPresenter.swift`, 1,131 lines) names its shared pieces in its header (lines 1–11)
and states that it adds no rule, look or shader; its entry point is 46 lines, its scenario-move file 533 and its
schema example 37; the shared pieces it names exist (`TierSnapshotCache`, `QualityTierReading`, `PuzzleTutorialText`,
`SchemaOneExampling`, `BackdropFrameProbes`, `ArchivedScenarioPlan` with `reachableLevels` 5, `ArchivedScenarioMoving`
and the `ScenarioScript` steps `playWitness`, `sendAlternating`, `spendAndFail`, `sweepFirstPair`,
`failOnFirstUnsolvedPair`, `orderedIfLegal`, `stablySorted` and `firstUnsolvedPair` in `Packages/VisualCore`,
`LitEffectSlot` with `probesAllowed` and `PresenterChecks.witnessWin` in `Packages/VisualCoreRendering`); Phase Prism's
open-ended Failure analog (`fail()` in `PhasePrism/Scene/PhasePrismScenarios.swift`) is still game code and the only
one of its kind; Polar Waveglass's play refuses in the order `levelEnded`, `staleTick` (a tick at or below the last),
`unknownControl`, `badDirection`, `fixedDial`, `budgetExhausted`, then `nothingToUndo`, `nothingToRedo`
(`Core/PolarWaveglassPlay.swift`), with the cues `shakeDial`, `lockDial`, `flashBudget` or none, as `r03-g09.<reason>`
(`PolarCodes.codePrefix`); `PolarWaveglassRim.variables` lists the adjustable dials lens by lens, petals, amplitude,
twist within a lens; a witness is a curriculum entry's `moves` (dial `lens<i>.<petals|amplitude|twist>`, direction
±1); pw-001 has one lens (petals allowed [1], amplitude allowed [2], twist 2 adjustable),
one gate (spoke 0, window 78 … 82), no shard, budget 6, the witness `lens0.twist −1` twice to the one solving twist 0;
pw-002 (amplitude 1 → 3, budget 6, two moves), pw-003 (3 → 4), pw-004 (4 → 1, cyclic) and pw-005 (twist 14 → 15) have
budget 5 and one-move witnesses; the archived rows R03-G09-S001 … S080 are round3.md lines 10547–10626 (Load/reset 7,
Win 7, Failure 7, Undo/redo 7, Replay 7, Gesture 7, Accessibility 7, Graphics 7, Performance 6, Privacy 6,
Backgrounding 6, iOS compatibility 6) and the cases F001 … F050 lines 10631–10680 (tick count 9 · f);
`PolarProgress` is the shared `LevelProgress<PolarLevelRules>` (`fresh`, `encoded()`); `PolarWaveglassSave.migrations`
has the one step 1 → 2, which opens the progress's `last` level or pw-001 at its start setting (0 moves, tick `null`,
`open`); the app registry registers Phase Prism's example with `schemaOneMigrationExample()` and its manifest with
`setScenarioManifest` under `DEBUG || VISUALCORE_AUTOMATION` (`Apps/VisualCore/App/ExperienceRegistry.swift`
lines 221–240); `docs/apps/phase-prism/device-rows.json` holds PP-D1 … PP-D8; the six open `[device]` tasks of
R03-G09-04 … 09 are the ones named under Assumptions, and R03-G09-01 … 03 have none; `PolarWaveglassExperience` and
`PolarWaveglassExperienceTests` do not depend on `VisualCoreExperienceHost`; `r03-g10.standing-wave-garden` (premium,
order 60, `available` false) is named by neither `Catalog/registrations.json`, `project.yml` nor the app registry.

Answered autonomously under the owner's standing delegation (CLAUDE.md rule 7), safest well-supported option each
time, following R03-G08-10 and the owner's reuse ruling of 2026-12-03.

- Q: Does Polar Waveglass's presenter copy an earlier game's presenter code? → A: no. `PolarWaveglassPresenter` is
  written on the shared presenter pieces unchanged, the set Phase Prism's presenter names: R03-G04-10's
  `TierSnapshotCache`, `PuzzleCoreParts`, `PuzzleSummaryText`, `WarmProgramSet`, `LitEffectSlot`,
  `PuzzleStatusMirror`, `PuzzlePanelScaffold`, `PuzzleMessenger` and `PuzzleHintSearch`, R03-G05-10's P6 … P8
  (`QualityTierReading.drawTier`, `PuzzleHintSearch.requestNext`, `PuzzleGuideText.show`, `CueLog`,
  `PuzzleStatusMirror.fill`), R03-G06-10's Q1 … Q8 (`GuideTutorialState`, `LevelSceneCacheSlot`,
  `SingleViewHost.installInput`, `PuzzleMessenger.sendMoves`, `PuzzleCoreParts.refusedCopy`, `index` and
  `presenterRefusal`, `LevelListView.follow`, `PuzzleGuideWiring`) and R03-G07-10's B1 (`LitEffectSlot`
  `dropIfLevelChanged`, `syncMesh`, `syncTier`, `syncOrbit`, `renderNoting`); its tests use C3
  (`PresenterChecks.witnessWin`). The frame probes are the shared `BackdropFrameProbes` pair (top left, bottom left,
  `dark`) as `PolarWaveglassFrameProbes` in the Scene target, and `probes(_:)` returns them only once a lit frame was
  drawn (`LitEffectSlot.probesAllowed`), none while the lit drawing falls back; a presenter with no `probes(_:)` fails
  the X gate's simulator run, so it is required. Polar Waveglass supplies only its game parts: the drawings
  (`PolarWaveglassLitDrawing` with the `PolarWaveglassGeometryDrawing` fallback), `PolarWaveglassInputView` and the
  guide views, the scene snapshot and cache (`PolarSceneSnapshot`, `PolarSceneCache`), `PolarWaveglassInteraction`,
  `PolarComfortMapping`, the palette of the level's curriculum entry (`WaveglassPalette`), the panel rows (lenses with
  their petals, amplitude and twist, gates with their windows, shards, crests), the summary words and the moves. The
  entry point stays per game (the registry names each `make`), in Phase Prism's 46-line form. The plan's copy check
  (names removed, comments skipped) compares the eight earlier games' presenters, entry points, scenario-move files,
  schema examples and presenter, fault, shell and scenario tests with Polar Waveglass's; a game-independent body found
  in two or more is lifted. One is known now: Phase Prism's open-ended Failure analog (`fail()` of
  `PhasePrismScenarios.swift`: the play at its start and unsolved there, C5 `firstUnsolvedPair`, S2 `sendAlternating`
  over the moves left, an accepted `play.commit` with no outcome, then the pair's move refused with the game's
  `budgetExhausted` code) gains Polar Waveglass as its second user, so it is lifted into `ScenarioScript`
  (VisualCoreExperience) as D1 `failOpenOnFirstUnsolvedPair` (lift labels D1 … D5 are research.md R2's, not the devices
  D1, D2, D3), with the game supplying its pairs, command, apply, judge, "left open" test and code, and Phase Prism
  adopts it with its scenario manifest byte-identical; the other seven games keep their `level-failed` analogs and do
  not call it. The plan's copy check (research R2) found four more: D2 `ArchivedScenarioChecks.openFailureRows` and D3
  `injectionResults` (VisualCoreTestSupport, Phase Prism's open Failure-row and injection checks, adopted by Phase Prism
  with its test names and issue texts unchanged), D4 `CandidateRegistrationChecks` (app unit tests) and D5
  `PuzzlePanelUI` (app UI tests), adopted by all eight earlier games with their test methods, names and counts
  unchanged. Rejected: a ninth copy of presenter steps (owner reuse ruling); keeping the Failure analog as game code in
  a second game (two users make it a lift); a lift with one user. Impact: FR-R03G0910-002, 004, 012; SC-R03G0910-006.
- Q: Which Polar Waveglass moves play each archived analog? → A: a move is `polar.petals [i, d]`,
  `polar.amplitude [i, d]` or `polar.twist [i, d]` for the witness step `lens<i>.<dial>` of direction d (±1). The
  nudge is the level's first witness move f (legal from the start by construction) and the nudge back f⁻¹ (same dial,
  opposite direction); a win is the certified witness's moves at steps 0, 1, 2, … then `play.commit`, `level-solved`
  (S1 `playWitness`); Gesture is the same moves one step apart (the play refuses a tick not after the last as
  `staleTick`); the iOS compatibility analog plays the witness stably sorted (C4 `stablySorted`) by (lens, dial in
  `PolarWaveglassRim.variables` order: petals, amplitude, twist) through B3 `orderedIfLegal`, then `play.commit` (its
  six rows checked by C1 with the move controls `polar.petals`, `polar.amplitude` and `polar.twist`, the noun "move"
  and `commitLast` true; pw-001 … pw-005 each turn one dial, so both orders agree there); the sweep alternates f and
  f⁻¹ while the budget allows (B2 `sweepFirstPair`); Undo/redo is f, `play.undo`, `play.redo`, f⁻¹, then `play.redo`
  refused `r03-g09.nothingToRedo`; Replay watches the kept solution and ends with `watch.step` refused
  `r03-g09.watch-end`; Load/reset is f, `play.restart`; Accessibility `settings.clues [1]`, `hint.next`, then the win;
  Graphics the win with the probes of `PolarWaveglassFrameProbes`; Privacy the settings only; Backgrounding f then idle
  steps. Failure (no curriculum level can end `level-failed`): the lifted open-ended analog of Q1 takes the first pair
  of (f, f⁻¹), (f⁻¹, f) whose move leaves the rim unsolved from the start, alternates it over the whole budget, sends
  `play.commit` (accepted, a `failedCommit`, play open, no outcome) and the pair's move once more, refused
  `r03-g09.budgetExhausted`. On pw-001 f (`polar.twist [0, −1]`, twist 1) leaves it unsolved, so f's own pair runs six
  alternations back to twist 2; on pw-002 f's pair qualifies too (amplitude 2 of the target 3); on pw-003 … pw-005 f
  alone solves, so the pair is (f⁻¹, f) and five alternations end on f⁻¹'s setting; every end setting is unsolved, so
  the commit never solves. The injections are `polar.<f's dial> [l, 2]` (zero tick: a direction beyond −1 … 1),
  `polar.<f's dial> [l, 0.5]` (NaN payload: JSON carries no NaN; refused `r03-g09.not-whole`),
  `polar.<f's dial> [−1, 1]` (negative parameter), and `polar.<f's dial> [4, 1]` and `polar.<f's dial> [n, 1]` with n
  the level's lens count (excess object index: out of range for 4, else `r03-g09.unknownControl`), l being f's lens (0
  on every reachable level). The rejection scenario plays on pw-001 and pins only refusals: values outside the
  declared ranges, fractional values (`r03-g09.not-whole`), wrong value counts, `polar.petals [0, 1]` and
  `polar.amplitude [0, 1]` (`fixedDial`: pw-001's lens allows one petal count and one amplitude), `polar.twist [0, 0]`
  (`badDirection`), `polar.twist [1, 1]` (`unknownControl`: pw-001 has one lens), nothing to undo or redo, a locked
  `level.open` (`r03-g09.locked`) and watching without a kept solution (`r03-g09.no-solution`); each level-dependent
  refusal is read from the open level and sent only when pw-001 offers it. Left out, with the reason:
  `budgetExhausted` (pinned by the Failure analog), `levelEnded` (needs a solved level first) and `staleTick` (the
  engine stamps the step index). pw-001's witness facts: one lens, one gate at spoke 0 (window 78 … 82), no shard,
  budget 6, twist 2 → 0 by `polar.twist [0, −1]` twice, one solving setting; the UI test and C3 solve it so. Every
  timing is in engine steps. Codes written `r03-g09.<reason>` here are the play's and session's codes; the
  manifest records them as `action.rule.r03-g09.<reason>`. Rejected: the shared `failOnFirstUnsolvedPair` or
  `spendAndFail` (both require `level-failed`); marking a level impossible (changes the sealed curriculum); scenarios on
  the archived level numbers (the checked restore refuses a locked level). Impact: FR-R03G0910-005, 011;
  SC-R03G0910-002.
- Q: Which snapshot example and scenario manifest does the candidate carry? → A: one schema-1 example on the shared
  `SchemaOneExampling` defaults (S4) in `Scene/PolarWaveglassSchemaExample.swift`: `PolarWaveglassExperienceCore`
  supplies the id `r03-g09.polar-waveglass`, the seed 0 and the payload `PolarProgress.fresh.encoded()` (the progress
  object `PolarWaveglassSave.migrateOneToTwo` accepts), which restores to pw-001 at its start setting (0 moves, tick
  `null`, `open`), not aided, with the standard settings and no kept solutions, so its digest equals a fresh
  preparation's; the app registry registers `schemaOneMigrationExample()` as Phase Prism's entry does. Without it the
  X follow-through app model tests fail (snapshot schema 2 > 1). The premium lock goes through the shared paths
  unchanged (`locked-without-entitlement`, `opens-with-entitlement`, the UI test with `-uitestEntitlement premium`, an
  app unit test without it). The manifest is built by the shared `ArchivedScenarioBuilder` over
  `PolarWaveglassScenarios: ArchivedScenarioMoving`, on `ArchivedScenarioPlan(gameCode: "R03-G09", levelPrefix: "pw",
  seeds:)` with the 80 archived seeds verbatim (round3.md lines 10547 … 10626) and the cases F001 … F050 (lines
  10631 … 10680): 141 scenarios (9 standard, `full-playthrough` over pw-001 … pw-003, `hero`, 80 acceptance, 50
  fault), row r on level (r − 1) mod 5 + 1, case f on (f − 1) mod 5 + 1 after 9 · f ticks, every expectation derived
  by play from seed 0 and written by the scenario tests with `UPDATE_SCENARIO_MANIFEST=1`; the registry attaches it
  with `setScenarioManifest` under `DEBUG || VISUALCORE_AUTOMATION`, opening seed 0. Rejected: a game-specific lock
  check (duplicates E-15's shared gate); hand-written expectations; no example (the X follow-through fails). Impact:
  FR-R03G0910-003, 005, 011; SC-R03G0910-001, 002.
- Q: Which device rows cover the six open device tasks? → A: eight rows in Phase Prism's pattern: PW-D1 launch, first
  frame and the premium lock; PW-D2 frame time and memory per tier, the pw-095 scene (the largest) included
  (T-R03G0904-020, T-R03G0905-020, T-R03G0909-043); PW-D3 memory, thermal state and the 30-minute stress session on D3
  only (T-R03G0905-020, T-R03G0909-043); PW-D4 touch latency, the sweep feel of the dials, VoiceOver and the hardware
  keyboard (T-R03G0906-029); PW-D5 tutorial with VoiceOver and Dynamic Type at the largest size in the level list,
  manual and non-gating (T-R03G0907-024, T-R03G0906-029); PW-D6 progress across a real termination and relaunch
  mid-level and airplane-mode play to level 100 (T-R03G0908-023); PW-D7 the playthrough of levels 1–3 and watching a
  kept solution (T-R03G0908-023); PW-D8 bead, gate and shard clues with Differentiate Without Color, Reduce Flashing,
  Reduce Motion, the portrait first view on the phone and the look on device screens (T-R03G0907-024,
  T-R03G0905-020). Every row is "pending device campaign" and BLOCKED until after ImplementationLock-100, on D1, D2, D3
  in that order; D3 stays on iPadOS 26.5; owner steps are owner-only. On the simulator the caps are zero live GL
  objects after teardown, presenter memory growth under 2 MiB over 12 open/close cycles and the isolated 16 MB bound of
  R03-G09-09; on D3 no number is claimed (PW-D2, PW-D3 measure it; the core's tier 0 … 3 is the only lever). A lit
  drawing that cannot prepare or draw sets `fallbackReason`, releases its GPU objects and hands drawing to
  `PolarWaveglassGeometryDrawing`; play and digests go on, the guide notes the fallback while clues are on, no probe is
  declared, and a presenter test forces it through the drawing's seams (`failSetupForTesting`,
  `failAfterBuildsForTesting`). The package-manifest script learns Polar Waveglass by one more experience-table row
  (the six target folders and the scenario manifest, `Core/Resources/PolarWaveglassCurriculum.json`, the shader table
  `pins` of `PolarWaveglassGoldenFrameTests` with its 19 names, output under `docs/apps/polar-waveglass/`); the
  device-row script needs no change. Rejected: device numbers inferred from simulator runs (rule 9); a blank frame or
  second renderer on fallback (rule 4); fewer rows (a task left uncovered). Impact: FR-R03G0910-004, 007 … 010;
  SC-R03G0910-003, 004, 005.
- Q: What do the opt-in conformances need, and where does the synthetic candidate id go? → A: one empty extension, no
  member, no digest or text change: `QualityTierReading` (VisualCoreExperience) requires only
  `var qualityTier: Int { get }`, which `PolarWaveglassExperienceCore` already has (`public private(set)`, clamped to
  0 … 3, `qualityTiers` 4); the default `drawTier(lookCount:)` clamps it to the look table; the file goes in the Scene
  target beside the core, which already imports `VisualCoreExperience`, so it needs no `Package.swift` edge.
  `PolarTutorial: PuzzleTutorialText` exists since R03-G09-07 (`Core/PolarWaveglassTutorial+Text.swift`, `Rules`
  inferred as `PolarLevelRules`), so no tutorial file is added. `Packages/ExperiencesRound03/Package.swift` does
  change for the presenter: `PolarWaveglassExperience` and `PolarWaveglassExperienceTests` each gain
  `VisualCoreExperienceHost` of `VisualCoreRendering`, iOS only, as Phase Prism's targets did at R03-G08-10; no target
  or product is added. The synthetic, unregistered debug candidate of `Apps/VisualCore/Tests/Unit/AppModelTests.swift`
  (line 139, `r03-g09.polar-waveglass`) would collide with the real registration, so it and its comment move to the
  next unregistered catalog row, `r03-g10.standing-wave-garden`, as R03-G08-10 moved it from `r03-g08` to `r03-g09`
  (commit c8e420fd7) and R03-G07-10 from `r03-g07` to `r03-g08` (commit ca77350e7). Rejected: presenter-local tier
  wiring (copies the shared guide state); a second tutorial conformance (it exists); an invented id outside the
  catalog (the environment builds from the bundled catalog). Impact: FR-R03G0910-001, 002, 004, 011.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Polar Waveglass opens inside the one app (Priority: P1)

A person holding the premium unlock opens Polar Waveglass from the launcher of a debug build with candidates shown
and plays it exactly as the package tests play it: the glass disk, its rim, lenses, gates, shards and crest beads
appear, a dial is stepped, a level is solved and the next one opens. Without the unlock it does not open.

**Why this priority**: the integration gate can only verify an experience the app can open.

**Independent Test**: a debug build with `-vcCandidates` and the automation entitlement opens Polar Waveglass,
reaches a rendered first frame of level pw-001 and solves it with its witness (lens 0's twist dial turned −1 twice,
then Check) through the control panel; without the entitlement the paywall is shown instead.

**Acceptance Scenarios**:

1. **Given** a debug build launched with `-vcCandidates` and the entitlement granted, **When** Polar Waveglass is
   opened, **Then** its first frame is rendered by the GL path (non-blank, probes pass) and the spoken summary names
   level 1, its lenses, its gates and shards, the crests and the moves left.
2. **Given** the same build without the entitlement, **When** Polar Waveglass is chosen, **Then** the paywall appears
   and no frame of the experience is drawn.
3. **Given** a build without `-vcCandidates`, **When** the launcher is listed, **Then** Polar Waveglass is absent and
   the catalog reports the same available count as before this feature.

### User Story 2 - The verification runner can run Polar Waveglass's scenarios (Priority: P1)

The X gate's runner opens the candidate by id, runs each scenario of its manifest through the real core and renderer
and compares the digests it reaches with the manifest.

**Why this priority**: it is the X gate's evidence path; without it X-R03-G09 cannot be recorded.

**Independent Test**: the manifest loads, every scenario's entries are declared controls, and replaying the scenarios
on the host reproduces every expected digest; a dry run of the runner plans the id (its nine standard scenarios,
R03-G08-10 A21), and the host suite asserts all 141.

**Acceptance Scenarios**:

1. **Given** the scenario manifest, **When** it is regenerated from the core, **Then** it is byte-identical to the
   committed file.
2. **Given** each scenario, **When** it is replayed through the core from seed 0, **Then** it reaches its expected
   digest and outcome (`level-solved` for `completion` and `full-playthrough`, a typed refusal for `rejection`).
3. **Given** the runner's dry run for `r03-g09.polar-waveglass`, **When** it plans, **Then** it finds the
   registration and the manifest and plans the experience, and the content audit finds no shortfall.

### User Story 3 - The package is accounted for by hash (Priority: P2)

A reviewer can tell from one file exactly which sources, resources, shaders and fixtures make up the Polar Waveglass
the app links, and a check fails by name the moment any of them changes without the manifest being renewed.

**Why this priority**: the device campaign must test the same experience the simulator gates verified.

**Independent Test**: the package manifest check passes on the committed tree; changing one byte of a source, adding
a file or deleting one fails with the file's path and the kind of difference.

**Acceptance Scenarios**:

1. **Given** the committed tree, **When** the package manifest check runs, **Then** it passes and reports the file
   count and the curriculum and shader digests.
2. **Given** a source with one changed byte, **When** the check runs, **Then** it fails naming that path `changed`.
3. **Given** a new file in a Polar Waveglass target directory, **When** the check runs, **Then** it fails naming it
   `unlisted`; a deleted one fails as `missing`.

### User Story 4 - The device campaign knows exactly what to run (Priority: P2)

When the device lab starts after the lock, one checked definition says which rows to run on D1, D2, D3, what the
owner does by hand, what is measured and what passes; every earlier "after the lock" promise of Polar Waveglass is
covered.

**Why this priority**: device work begins only after ImplementationLock-100, but its definition must not be
improvised.

**Independent Test**: the device-row check passes for `r03-g09.polar-waveglass`; removing a covered task, a row
field or a scenario, or adding a measured value, fails with a named reason.

**Acceptance Scenarios**:

1. **Given** the device-row definition, **When** it is checked, **Then** every scenario it names exists in the
   manifest and every row has devices, procedure, measurements, pass condition, owner steps and the status "pending
   device campaign".
2. **Given** the six open device tasks of R03-G09-04 … 09, **When** they are compared with the rows, **Then** each is
   covered by at least one row.
3. **Given** the release check, **When** its steps are listed, **Then** it contains `package-manifest-r03-g09` and
   `device-rows-r03-g09`.

### User Story 5 - No device success is claimed (Priority: P3)

Nothing in the repository says Polar Waveglass ran, performed or was verified on a device.

**Why this priority**: fabricated device evidence is forbidden (CLAUDE.md rule 9; Auto-Creator.md section 6.3).

**Independent Test**: the device-row check rejects any result field, measured value or status other than "pending
device campaign"; the README and the campaign plan say the device rows are pending.

**Acceptance Scenarios**:

1. **Given** a row with a `result` or a measured number, **When** it is checked, **Then** the check fails naming the
   field.
2. **Given** the ledger, **When** this feature is recorded, **Then** the device gates of R03-G09 (DEV1-R03-G09,
   DEV2-R03-G09, DEV3-R03-G09) stay pending.

### Edge Cases

- The core's snapshot schema changes after the manifest is generated → the manifest's digests change; regeneration is
  a test step, and the package manifest check names the changed files.
- A scenario's entry names a control the core does not declare → the manifest test fails before the runner sees it.
- A dial that cannot turn is stepped (a petals or amplitude dial whose allowed list has one entry, a twist that is
  not adjustable) → the core refuses it (`r03-g09.fixedDial`, cue lock dial). Unlike Phase Prism's `fixedChamber`,
  this refusal is reachable on the scenarios' first level: pw-001's one lens has fixed petals (allowed [1]) and a
  fixed amplitude (allowed [2]), so the `rejection` scenario pins `fixedDial` on pw-001 with `polar.petals [0, 1]`
  and `polar.amplitude [0, 1]` (Clarifications Q2).
- A lens the level lacks → refused `r03-g09.unknownControl` (pw-001 … pw-005 each have one lens, so lens 1 is
  absent); a lens index outside the declared range 0 … 3 is refused by the engine before the core sees it.
- A reordered list of witness steps → every dial step is legal in any order (petals and amplitude move cyclically in
  their sorted allowed lists, the twist on the ring of 24; a step is never refused for what the new rim crosses or
  misses; only the budget limits steps), so a sorted compatibility order is safe; the order is recorded in the
  scenario's entries, never decided at replay (the shared C4 `stablySorted` by (lens, dial) through B3
  `orderedIfLegal`, Clarifications Q2).
- A failed Check never ends a curriculum level (`failedCommit` leaves the play open; `impossible` only on a level
  marked `certifiedImpossible`, and none of the 100 is; `PolarWaveglassGame.end` gives `failed` only for
  `impossible`) → the Failure analog cannot expect `level-failed`; it spends the budget, commits with no outcome and
  pins the next dial step refused `r03-g09.budgetExhausted` (Phase Prism's open-ended analog, lifted as D1
  `failOpenOnFirstUnsolvedPair`, Clarifications Q1 and Q2).
- A step lands between two witness ticks → scenarios use the witness's own ticks, so a replay never depends on frame
  timing; a tick at or below the last accepted tick is refused `r03-g09.staleTick` silently.
- A step of direction 0 → refused (`badDirection`, cue shake dial) with an unchanged digest.
- A Check on a setting that solves nothing → `failedCommit` with one reported reason in the judgement order
  (`gateMissed`, `crestOutsideWindow`, `strayCrest`, `shardCrossed`) leaves setting, moves and history unchanged; a
  repeated Check returns the same judgement and the same digest.
- The rim and held beads shimmer with the beat and glow with the solved gain, the highlight and the tier → no
  scenario digest reads the look (the digest covers level id, play fingerprint, aided flag, progress and kept
  solutions only); probes sit on the backdrop only (every palette's backdrop channel at most 0.05).
- The candidate is opened while its preparation is cancelled → `cancel-prepare` expects no frame after deactivation.
- The premium lock is bypassed through a deep route (automation launch, restore) → the app's entitlement gate tests
  cover the candidate's id too.
- A shared piece used or lifted here changes an earlier round-three game's scenario manifest by one byte → that
  game's manifest test fails; the change is wrong and is corrected, never the pinned file.
- The lit drawing fails to prepare or draw → it sets `fallbackReason`, releases its GPU objects and the unlit
  geometry drawing (`PolarWaveglassGeometryDrawing`) takes over; play continues with unchanged digests and no probe is
  declared on that frame; a presenter test forces it through the drawing's seams (Clarifications Q4).
- The id `r03-g09.polar-waveglass` is today the synthetic, unregistered debug candidate of
  `Apps/VisualCore/Tests/Unit/AppModelTests.swift` (line 139) → once Polar Waveglass is registered it would collide;
  the synthetic id moves to the next unregistered catalog row, `r03-g10.standing-wave-garden` (unavailable), as
  R03-G08-10 moved it from `r03-g08` to `r03-g09` (Clarifications Q5).
- A file inside a Polar Waveglass target is generated by a build (`.build`, DerivedData) → never in the manifest.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0910-001**: The one app's project MUST link the round-three package's `PolarWaveglassExperience`,
  `PolarWaveglassScene` and `PolarWaveglassCore` products into the app target, with no new target, bundle identifier
  or scheme.
- **FR-R03G0910-002**: The package MUST expose a public entry point with the catalog id `r03-g09.polar-waveglass` and
  a factory with the registry's parameter list (id, storage, reduce motion, reduce flashing) returning an experience
  whose presenter adapts the existing scene compiler, lit and geometry drawings, input and guide views to the shared
  experience host on the shared presenter pieces unchanged (Clarifications Q1); the core MUST opt in to
  `QualityTierReading` with an empty extension that adds no member (`PolarTutorial` already conforms to
  `PuzzleTutorialText` since R03-G09-07; Clarifications Q5).
- **FR-R03G0910-003**: The app's registry MUST list Polar Waveglass among the candidates (with its scenario manifest,
  a snapshot example for every schema below the current one — schema 1, the fresh `PolarProgress` accepted by
  `PolarWaveglassSave.migrateOneToTwo` through the shared `SchemaOneExampling` defaults, restoring to the fresh
  preparation's digest, registered as `schemaOneMigrationExample()` (Clarifications Q3) — and opening seed 0) and MUST
  NOT list it among the integrated experiences; the catalog keeps it unavailable.
- **FR-R03G0910-004**: The presenter MUST draw at the core's quality tier (four tiers, 0 … 3, `drawTier(lookCount:)`),
  declare the probes of `PolarWaveglassFrameProbes` (the two left backdrop corners, `dark`) through `probes(_:)` once a
  lit frame was drawn (none on the fallback frame; Clarifications Q1), speak a summary naming the level, the
  lenses and their dials, the gates, the shards, the crests, the moves and the outcome, hand drawing to
  `PolarWaveglassGeometryDrawing` with unchanged digests when the lit drawing sets `fallbackReason`, and release every
  GPU resource at teardown and at a memory warning.
- **FR-R03G0910-005**: The scenario manifest MUST contain the nine standard scenarios, `full-playthrough`, `hero`,
  `acceptance-01` … `acceptance-80` (rows R03-G09-S001 … S080) and `fault-01` … `fault-50` (cases F001 … F050), each
  with its seed, its control entries and its expected digests, generated from the core and committed, each row and
  case on level (n − 1) mod 5 + 1 (pw-001 … pw-005) with the analog moves of Clarifications Q2 (the Failure analog
  ending open with `r03-g09.budgetExhausted`, never `level-failed`); the GL side of each fault case MUST be exercised
  by presenter simulator tests named after the case.
- **FR-R03G0910-006**: `Catalog/registrations.json` MUST hold Polar Waveglass's entry: capabilities, four quality
  tiers (`level-0` … `level-3`), a palette taken from the look table, content (curriculum digest and 100 levels), the
  manifest path, no permissions and a summary of at most 300 characters; the catalog build MUST fill the catalog's
  empty fields from it.
- **FR-R03G0910-007**: `docs/apps/polar-waveglass/package-manifest.json` MUST list the sha256 of every tracked file
  of the Polar Waveglass target directories and of the scenario manifest, plus the curriculum digest and the 19
  shader pins read from the `pins` table of `PolarWaveglassGoldenFrameTests`, sorted by path.
- **FR-R03G0910-008**: The package manifest check MUST know `r03-g09.polar-waveglass`, recompute the manifest and fail
  naming every `changed`, `missing` or `unlisted` path; it MUST run in the release check and as the `package` part of
  the game's regression command.
- **FR-R03G0910-009**: `docs/apps/polar-waveglass/device-rows.json` and `device-campaign.md` MUST define rows PW-D1 …
  PW-D8 on D1, D2, D3 in that order (the 30-minute stress session on D3 only), covering the six open device tasks as
  mapped in Clarifications Q4, launch and first frame, and the premium lock, each "pending device campaign" until
  after ImplementationLock-100, with owner steps written as owner-only; D3 stays on iPadOS 26.5.
- **FR-R03G0910-010**: The device-row check MUST accept `r03-g09.polar-waveglass` with its rules unchanged, and
  `release_check.py` MUST run it as `device-rows-r03-g09`; the script tests MUST pass the real definition and fail
  each planted defect by name.
- **FR-R03G0910-011**: An app UI test MUST open the candidate with the automation entitlement, reach the first frame
  and solve level pw-001 through the panel with its witness (`polar.twist [0, −1]` twice, then Check); an app unit
  test MUST show it locked without the entitlement and absent without `-vcCandidates`.
- **FR-R03G0910-012**: The packaging MUST use the shared scenario plan, scenario script, archived scenario builder,
  presenter pieces, hosted view, input host, test kits and script experience tables unchanged (additions only); any
  presenter, scenario-move, schema-example, probe, script-test, presenter, fault and scenario test or app candidate
  and UI test code the eight earlier games still hold as game-independent code (found by the plan's copy check; at
  least Phase Prism's open-ended Failure analog, Clarifications Q1) MUST be lifted into the shared packages
  (`Packages/VisualCore`, `Packages/VisualCoreRendering`) or scripts, or, for code that needs
  `@testable import VisualCoreApp` or XCUITest and so cannot live in a package, into one helper file of the app's
  unit or UI test target shared by all nine games (D4 `CandidateRegistrationChecks`, D5 `PuzzlePanelUI`); each
  earlier game adopts every lift its types fit (Phase Prism D1 … D3, all eight D4 and D5), with their scenario
  manifests, presenter test results, probes, pins, saves and app test names and counts unchanged; every new shared
  declaration MUST carry `///` documentation, and every new package declaration (D1 … D3) MUST be recorded in the
  public API baseline (the app test helpers are in no package and have no baseline); no file, test name, README
  line or ledger note MAY claim device success, and README and the testing document MUST describe the candidate, the
  package manifest and the pending device rows.

### Input schema (the candidate's controls, unchanged from R03-G09-08)

| Control | Values | Notes |
|---|---|---|
| `polar.petals` | lens 0 … 3, direction −1 or +1 | step a lens's petals one allowed place (cyclic); one move |
| `polar.amplitude` | lens 0 … 3, direction −1 or +1 | step a lens's amplitude one allowed place (cyclic); one move |
| `polar.twist` | lens 0 … 3, direction −1 or +1 | turn a lens's twist one 15° step on the ring of 24; one move |
| `play.undo`, `play.redo`, `play.restart`, `play.commit` | none | the play's history and Check |
| `level.open` | level 1 … 100 (a locked level refused) | open a level |
| `hint.next` | none | the next hint rung |
| `watch.start` | level 1 … 100 | watch a kept solution |
| `watch.step`, `watch.stop` | none | |
| `settings.tutorial` | 0 off, 1 on | |
| `settings.clues` | 0 system, 1 on, 2 off | |

Fourteen controls in declaration order (`PolarWaveglassExperienceCore.actionIDs`). Values the level does not have (a
lens outside its disk, a fixed dial, a direction of 0, a step past the budget, any action after the level ended, a
stale tick, an empty undo or redo) are refused by the core with a typed reason in the order `levelEnded`,
`staleTick`, `unknownControl`, `badDirection`, `fixedDial`, `budgetExhausted`, then `nothingToUndo`, `nothingToRedo`
(cues shake dial, lock dial, flash budget or none), as R03-G09-01 … 08 proved; the session adds `locked`,
`not-whole`, `watching`, `no-solution` and `watch-end`, all under `r03-g09.`.

### Nonfunctional guardrails

- Shaders compile during preparation, never on the first interactive frame (E-01).
- Tier changes never change the digest (E-13); teardown leaves zero live GL objects (E-09).
- No network symbol, no purchase call and no ad or tracking code in the experience (E-14, E-15); no tracking symbol
  name in shipped code.
- Each test run under 540 s; host tests short; no wall-clock assertion on CI.
- No new or changed shader: the candidate draws with the programs pinned by R03-G09-09's 19 expanded sources (their
  digests in the package manifest); a pin mismatch fails the package check.
- No random source and no clock in any scenario or digest: scenarios are deterministic control lists from seed 0.
- No type named after a denylisted reference-engine term (the app build's dependency audit fails on them).
- Originality and licensing: every added file is written in this repository; no third-party code, font, image, sound
  or data is added.
- Resource caps: on the simulator, zero live GL objects after teardown, presenter memory growth under 2 MiB over 12
  open/close cycles and the R03-G09-09 isolated footprint bound of 16 MB unchanged; the save stays within the shared
  65,536 bytes; on D3 no number is claimed here (PW-D2 and PW-D3 measure frame time, memory and thermal state per tier
  after ImplementationLock-100; Clarifications Q4).
- Evidence types: exact command exit (`run-check` attestations), independent replay (the scenario test replays every
  scenario twice), renderer screenshots (UI test attachment, `hero` still), source hashes (package manifest),
  simulator result bundles; signed device samples only in the device campaign after ImplementationLock-100.

### Impossible states (rejected by construction)

- A candidate that is also integrated, or available in the catalog before X-R03-G09.
- A premium experience drawn without the entitlement.
- A scenario whose expected digest was written by hand rather than reached through the core.
- A device row with a result, a measured value or a status other than "pending device campaign".
- A presenter that declares a probe on a fallback frame, or a candidate whose presenter declares no probe at all.

### Replay strategy

Every scenario is a list of control entries from seed 0; the expected digest is the core's digest after replaying
them, and the host test replays each one twice and compares. A kept solution replays through `watch.*` as in
R03-G09-08. Witnesses are the curriculum entries' `moves: [PolarWaveglassPuzzle.Move]` (pw-001's: `lens0.twist −1`
twice, budget 6), mapped to `polar.petals`, `polar.amplitude` and `polar.twist` entries.

### Response to an invalid action

The core refuses it with a typed reason and an unchanged digest (as R03-G09-08 proved); the presenter shows the
refusal text and its cue (dial shake, dial lock or budget flash) and plays no success cue; the scenario `rejection`
pins such refusals.

### UI behavior

The control panel (the shared `PuzzlePanelScaffold` with Polar Waveglass's rows, Clarifications Q1) shows the lenses
with their petals, amplitude and twist (fixed or adjustable), the gates with their windows, the shards and the move
budget, a lens and dial picker, step buttons for the chosen dial, Undo, Redo, Restart, Check (commit), Hint, the level
list, the guide and Watch; everything is reachable by touch alone and labelled for VoiceOver; text scales without
clipping (E-12). Panel buttons are labelled buttons, never a segmented picker; their identifiers are fixed in
contracts/api.md (`pw.choose-lens.<i>`, `pw.choose-dial.<dial>`, `pw.step-minus`, `pw.step-plus`, `pw.commit`). The
existing input view keeps its touch sweep, keys (Tab, C, G, S, arrows, ⌘Z, ⇧⌘Z, ⌘R, Space, 0) and accessibility elements
(dials 100 + 10 i + d, crests 20 + c, gates 200 + g, shards 300 + s).

### Limits

100 levels in five bands of 20; 1 … 4 lenses, 1 … 12 gates, 0 … 24 shards, budgets 1 … 60 and at most 1,000,000
settings by the level format (the curriculum's largest: 4 lenses, 6 gates, 8 shards, budget 14, longest witness 12
moves; the largest curriculum scene pw-095, 18,838 vertices at detail row 0, R03-G09-04); 141 scenarios (manifest
under 4 MiB); 8 device rows; one candidate.

### Counterexamples (what must fail)

1. A registration that puts Polar Waveglass among the integrated experiences → the app unit test fails (not a
   candidate) and the catalog report shows one more available experience.
2. A package manifest left stale after a shader edit (for example the rim fragment `polar-waveglass-rim.frag` in
   `Experience/PolarWaveglassShaders.swift`) → the check fails naming that file `changed` (and the golden-frame pin
   test names the rim pin).
3. A device row carrying `"result": "pass"` → the device-row check fails naming the field.

### Code-only art acceptance

Screenshots of the candidate are captured from the GL renderer inside the app (the UI test's first-frame attachment
and the runner's `hero` still), never mockups; they are supporting evidence only and never prove a rule.

### Key Entities

- **Candidate registration**: id, core type, snapshot examples, opening seed, scenario manifest, factory.
- **Scenario manifest**: schema, experience, kind, round, controls, scenarios (name, seed, entries, expect).
- **Archived scenario plan, scenario script and archived scenario builder** (shared, used unchanged): the game's id
  prefix (`R03-G09`), level prefix (`pw`) and 80 seeds; the step index and entries; the manifest assembly, the nine
  standard scenarios and the condition and fault dispatch over the game-moves protocol.
- **Waveglass scenario game** (`PolarWaveglassScenarios`, game code): the moves of Clarifications Q2 over the witness
  `moves: [PolarWaveglassPuzzle.Move]`, the move pairs (f's first), the sorted compatibility order, the inputs of the
  shared open-ended Failure analog and the injection lists; the frame probes (`PolarWaveglassFrameProbes`) the `hero`
  and Graphics scenarios expect.
- **Schema-1 example**: the id `r03-g09.polar-waveglass`, seed 0 and the fresh `PolarProgress` bytes,
  through the shared `SchemaOneExampling` defaults.
- **Shared presenter pieces** (used unchanged, plus the lifts D1 … D5 of Clarifications Q1: D1 in
  VisualCoreExperience, D2 and D3 in VisualCoreTestSupport, D4 and D5 in the app's unit and UI test targets): what the
  earlier presenters, scenario files and tests held as game-independent code; each game supplies its drawings, views,
  words and moves.
- **Package manifest**: schema, experience, files (path, sha256), curriculum digest, shader pins.
- **Device row**: id, title, devices, procedure, measurements, pass, gating, covers, owner_steps, status.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0910-001**: A debug build with candidates shown opens Polar Waveglass to a first frame and solves level 1;
  the same build without the unlock shows the paywall; a build without candidates lists the same available
  experiences as before.
- **SC-R03G0910-002**: 141 of 141 scenarios reproduce their expected digests twice on the host; the regenerated
  manifest is byte-identical.
- **SC-R03G0910-003**: The candidate's simulator runs on iOS 27.2 and 26.5 pass with zero live GL objects after
  teardown and the forced fallback keeping the digest; on iOS 27.2 (the isolated memory part) memory growth stays
  under 2 MiB over 12 open/close cycles and the footprint within 16 MB.
- **SC-R03G0910-004**: The package manifest check passes on the committed tree and fails 3 of 3 planted differences
  (changed, missing, unlisted) by path.
- **SC-R03G0910-005**: The device-row check passes with 8 rows and fails each planted defect by name; 6 of 6 open
  device tasks are covered.
- **SC-R03G0910-006**: The release check and the regression command include the package manifest and device-row
  steps and pass; the eight earlier games' scenario manifests are unchanged (0 bytes differ), their presenter suites
  pass with the same probes, and their package manifests differ at most in the sha256 of adopted sources (curriculum
  digest, shader pins and scenario-manifest hash unchanged); their app candidate and UI tests, on D4 and D5, keep the
  same test names and counts and pass.
- **SC-R03G0910-007**: CI's local mirror passes with the new files.
- **SC-R03G0910-008**: Zero device results exist for R03-G09; its device gates stay pending.

## Assumptions

- The shared experience host, entitlement gate, catalog build and verification runner are reused unchanged.
- Phase Prism's presenter, entry point, scenario moves, schema example and conformance (R03-G08-10, built on the lifts
  Q1 … Q8, S1 … S7, B1 … B3 and C1 … C6) are the model; what they still share with the other seven games is lifted
  rather than copied. One further body was known at specify, Phase Prism's open-ended Failure analog (D1,
  Clarifications Q1); the plan's copy check found D2 … D5 (research R2). D4 and D5 live in the app's test targets,
  not a package, because they need `@testable import VisualCoreApp` and XCUITest; they are shared by all nine games,
  which is the owner ruling's aim, and so count as lifts.
- One-line opt-in, not a lift (Clarifications Q5): `QualityTierReading` on `PolarWaveglassExperienceCore` (it already
  holds `public private(set) var qualityTier` and `qualityTiers` 4), as Phase Prism did;
  `PolarTutorial: PuzzleTutorialText` already exists (`Core/PolarWaveglassTutorial+Text.swift`, R03-G09-07), so no
  tutorial file is added.
- `PolarWaveglassExperience` and `PolarWaveglassExperienceTests` do not depend on `VisualCoreExperienceHost` today;
  the presenter needs that product of `VisualCoreRendering`, iOS only, as Phase Prism's targets gained it at
  R03-G08-10 (Clarifications Q5).
- The open device tasks of R03-G09-04 … 09 are exactly six: T-R03G0904-020 (frame time and memory of the largest
  curriculum scene, pw-095), T-R03G0905-020 (lit GPU time per tier, thermal behaviour, the look on device screens),
  T-R03G0906-029 (touch latency, sweep feel, VoiceOver, hardware keyboard), T-R03G0907-024 (tutorial with VoiceOver,
  Dynamic Type at the largest size in the level list, bead, gate and shard clues with Differentiate Without Color,
  Reduce Flashing and Reduce Motion, portrait first view on the phone), T-R03G0908-023 (real termination and
  relaunch mid-level, airplane-mode play to level 100) and T-R03G0909-043 (frame time and memory per tier).
- X-R03-G09 (a later gate) runs the full verification, makes the candidate available and flips the catalog flag; its
  follow-through adds Polar Waveglass's opening seed to the app model tests' set and moves it into the integrated
  lists of the app and VisualCore tests.
- Facts checked at specify (read-only, 2026-12-22): the ledger holds R03-G09-01 … 08 pass, R03-G09-09, R03-G09-10,
  X-R03-G09 and its three device gates pending, X-R03-G08 pass; `Catalog/experiences.json` lists
  `r03-g09.polar-waveglass` (premium, puzzle, order 59) with empty palette, capabilities and quality tiers, no content
  and `available` false; `Catalog/registrations.json` and `project.yml` do not name Polar Waveglass;
  `ExperienceRegistry.candidates` is empty (Phase Prism is integrated); Polar Waveglass has Core, Scene and Experience
  targets with lit and geometry drawings, input and guide views, but no presenter, no public entry point, no frame
  probe type, no schema-1 example, no scenario manifest and no `QualityTierReading` conformance; its core declares 14
  controls (`polar.petals`, `polar.amplitude`, `polar.twist`, each `[lens 0 … 3, direction −1 … 1]`, then the shared
  tail of 11), writes snapshot schema 2, opens `pw-001` and declares four quality tiers; the curriculum
  (`Core/Resources/PolarWaveglassCurriculum.json`, schema 1, 100 entries, 5 palettes) marks no level
  `certifiedImpossible`; pw-001 … pw-005 each have one lens with exactly one adjustable dial and one solving setting
  (pw-001 and pw-005 the twist, pw-002 … pw-004 the amplitude), witnesses of 1 or 2 moves; adjustable petals first
  appear at pw-021, shards at pw-022, two or more lenses at pw-041; Polar Waveglass's golden-frame pin table is `pins`
  (19 names); `scripts/polar_waveglass_regression.py` has the parts host, sim27, sim26, memory and stills and no
  presenter run or package part; `scripts/check_package_manifest.py --experience r03-g09.polar-waveglass` fails with
  "unknown experience"; `scripts/check_device_rows.py --experience r03-g09.polar-waveglass` fails with "missing
  definition docs/apps/polar-waveglass/device-rows.json" (it derives its inputs from the experience id);
  `release_check.py` has no R03-G09 package, device-row or UI chunk step (the last UI chunk key is `n8`).

## Source provenance

`docs/archive/planning/rounds/round3.md` lines 10366–10439 (this feature's prompts), 9623–9698 (the game's design),
10544–10626 (acceptance rows R03-G09-S001 … S080), 10628–10680 (fault cases F001 … F050) and 10681–10687 (the
hardware campaign design); the canonical overrides of Auto-Creator.md sections 19, 21 and 22.2; ADR-0009.

## Exit gates

R03-G09-10 is recorded only after: the host tests (scenarios, manifest, shared pieces, the eight earlier games'
unchanged manifests), the API baseline and documented-API checks, the `Package.swift` build after any new host edge,
the app unit and UI tests for the candidate and for the eight D4 and D5 adopters on iOS 27.2, the candidate's
package simulator tests on iOS 27.2 and 26.5, the earlier games' presenter suites on both runtimes when a lift touches
them, the script tests, the release-check steps, the regression commands, CI's local mirror, the reference regression
and the documentation check pass as `run-check` attestations; Spec Kit converged; the catalog check passes last; the
gate sealed.

## New files (proposals)

- `Packages/ExperiencesRound03/PolarWaveglass/Experience/PolarWaveglassExperience.swift` (entry point)
- `Packages/ExperiencesRound03/PolarWaveglass/Experience/PolarWaveglassPresenter.swift` (adapter, with `probes(_:)`)
- `Packages/ExperiencesRound03/PolarWaveglass/Scene/PolarWaveglassScenarios.swift` (the game's moves and
  `PolarWaveglassFrameProbes`)
- `Packages/ExperiencesRound03/PolarWaveglass/Scene/PolarWaveglassSchemaExample.swift` (schema-1 example)
- `Packages/ExperiencesRound03/PolarWaveglass/Scene/PolarWaveglassExperienceCore+QualityTier.swift` (conformance, one
  empty extension; no `Package.swift` edge)
- `Packages/ExperiencesRound03/PolarWaveglass/scenario-manifest.json`
- `Packages/ExperiencesRound03/PolarWaveglass/SceneTests/PolarWaveglassScenarioTests.swift`
- `Packages/ExperiencesRound03/PolarWaveglass/ExperienceTests/PolarWaveglassPresenterTests.swift`,
  `PolarWaveglassFaultTests.swift`, `PolarWaveglassShellTest.swift`
- `Apps/VisualCore/Tests/Unit/PolarWaveglassCandidateTests.swift`, `Apps/VisualCore/Tests/UI/PolarWaveglass/` (the UI
  test)
- `docs/apps/polar-waveglass/package-manifest.json`, `device-rows.json`, `device-campaign.md`
- edits (not new files): `project.yml`, `Packages/ExperiencesRound03/Package.swift` (`VisualCoreExperienceHost`, iOS
  only, on `PolarWaveglassExperience` and `PolarWaveglassExperienceTests`), `Catalog/registrations.json` and its
  VisualCore test fixture copy, the app registry (`Apps/VisualCore/App/ExperienceRegistry.swift`),
  `Apps/VisualCore/Tests/Unit/AppModelTests.swift` (synthetic candidate id `r03-g09.polar-waveglass` →
  `r03-g10.standing-wave-garden`), the real-catalog registrations list (`RealCatalogTests`), the script tests' linked
  products and their package-manifest and device-row test classes, the package-manifest experience table (shader table
  `pins`, 19 names), `release_check.py` (package, device-row and a unique UI chunk key) and the regression command's
  presenter run and `package` part (`scripts/polar_waveglass_regression.py`, as `scripts/phase_prism_regression.py`
  gained them at R03-G08-10)
- shared: D1 `ScenarioScript+Open.swift` (VisualCoreExperience), D2 and D3 `ArchivedScenarioChecks+Open.swift`
  (VisualCoreTestSupport), each with its tests; D4 `Apps/VisualCore/Tests/Unit/CandidateRegistrationChecks.swift` and
  D5 `Apps/VisualCore/Tests/UI/PuzzlePanelUI.swift`; Phase Prism's `PhasePrismScenarios.swift` (D1) and
  `PhasePrismScenarioTests.swift` (D2, D3) and the eight earlier games' `<Game>CandidateTests.swift` (D4) and
  `<Game>UITests.swift` (D5) reduced to their game parts; the API baseline (D1 … D3)

## Rejecting this feature as a duplicate

Reject it if Polar Waveglass is already registered (as candidate or integrated), if a presenter or scenario manifest
for it already exists, or if a package manifest or device-row definition for `r03-g09.polar-waveglass` exists; in
that case write an audit of the existing pieces instead.
