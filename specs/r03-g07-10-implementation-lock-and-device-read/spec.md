# Feature Specification: R03-G07-10 — Bessel Fountain: Implementation lock and device-ready production packaging

**Feature Branch**: `r03-g07-10-implementation-lock-and-device-read` (spec directory only; work on `main`)

**Created**: 2026-12-06

**Status**: Draft

**Ledger gate**: R03-G07-10 (migration ledger, game feature of experience R03-G07) · FR-R03G0710-###,
SC-R03G0710-###, T-R03G0710-###

**Input**: the archived R03-G07-10 `/speckit-specify` prompt (round3.md line 8240) with the canonical overrides of
the invocation. Product intent: "Choose radial wave modes that raise a fountain into a target sculpture." Feature
contract: "XcodeGen target integration, automation-only signed build, manifests, artifact hashing and no fabricated
device success." Math basis: u(t) = Σ A_i sin(ω_i t + φ_i) and 3D path sampling with quantized ratios and phases; as
built (R03-G07-01), integer heights of a pinned table of radial mode shapes summed slot by slot; solver basis: bounded
enumeration of the slots' settings with a uniqueness proof.

Canonical overrides (Auto-Creator.md sections 19 and 21):

- **"Implementation lock" inside a game feature** reads as the experience's integration gate `X-R03-G07` (section
  21.3). This feature makes Bessel Fountain ready for that gate; it does not record it.
- **"XcodeGen target integration" (ADR-0009).** No app target, bundle identifier, scheme or store listing. The one
  app's project links Bessel Fountain's products of the round-three experience package (already linked for the six
  earlier round-three games) and registers Bessel Fountain as a *candidate*: it carries its scenario manifest so the
  verification runner can open it, but it stays unavailable in the catalog and outside the integrated list until
  X-R03-G07's follow-through moves it, exactly as R03-G01-10 … R03-G06-10 did.
- **"Automation-only signed build"** reads as: the one app builds for the simulator with the automation flag and the
  candidate inside; device signing (team, certificate, profile) is an owner-only action and is not touched. The
  device campaign records it as BLOCKED_OWNER_ACTION when it starts.
- **Money.** Premium experience under the shared USD 1.99 non-consumable (tier `premium`, shared purchase controller).
  The experience contains no purchase code and never asks the store; the app's entitlement gate decides whether it
  opens. No advertising, analytics identifiers, subscriptions, consumables or accounts, ever.
- **Identity.** One mechanic: the player steps the mode dial and the level dial of the basin's free emitter slots,
  one step at a time within the move budget, each level within −L … L and the sum of |level| within the pump, until
  the summed radial profile passes every crown and touches no lid, then presses Check to raise the fountain. One
  shader signature: the revolved liquid sheet with emissive crown hoops and dark lids over a dark backdrop, among the
  16 pinned expanded sources of `BesselFountainGoldenFrameTests`. Both are R03-G07-01 … 09's and unchanged here.
- **Devices.** No device is contacted, listed or installed. Every device row stays "pending device campaign" until
  after ImplementationLock-100; D3 stays on iPadOS 26.5.
- **Reuse (owner ruling 2026-12-03).** The packaging pieces R03-G02-10 … R03-G06-10 lifted (the archived scenario
  plan, scenario script and archived scenario builder, the shared presenter pieces Q1 … Q8, the scenario and test
  pieces S1 … S7, the hosted view and input host, the presenter, fault and scenario test kits, the package-manifest
  and device-row experience tables) are used unchanged; any further game-independent piece Bessel Fountain needs that
  one of the six earlier round-three games still holds as game code is lifted, with those games' scenario manifests,
  package digests, pins and saves byte-identical.
- **Prior completions (traceability, the last two):**
  - R03-G07-08 (pass 2026-12-06): the experience core (`BesselFountainExperienceCore`, snapshot schema 2 with the
    1 → 2 migration `BesselFountainSave.migrateOneToTwo`), checked-state restore, kept solutions and watching,
    offline completion and the privacy audit.
  - R03-G07-09 (pass 2026-12-06): the witness and re-solve regression, 21 golden frames and 16 shader pins, 48
    (class, tier) parity pairs, quality tiers 0 … 3 on the core, the isolated memory run, the 12-checkpoint session
    transcript and the one regression command `scripts/bessel_fountain_regression.py`; its package part is added by
    this feature.

## Clarifications

### Session 2026-12-06

Facts checked (read-only, 2026-12-06): the ledger holds X-R03-G07 and its device gates, all pending (X-R03-G06 pass);
`Catalog/experiences.json` lists `r03-g07.bessel-fountain` (premium, puzzle, order 57) with empty palette,
capabilities and quality tiers, no content and `available` false; `Catalog/registrations.json` has no entry for it;
`ExperienceRegistry.candidates` is empty; `project.yml` does not link Bessel Fountain; Bessel Fountain has Core, Scene
and Experience targets with lit and geometry drawings, input and guide views, but no presenter, no public entry point,
no schema-1 example and no scenario manifest; its core declares 12 controls (`fountain.step [slot 0 … 3, dial 0 … 1,
direction −1 … 1]`, then the shared tail of play, level, hint, watch and settings controls); the play refuses with
typed reasons (`levelEnded`, `staleTick`, `unknownControl`, `fixedSlot`, `modeLocked`, `badDirection`,
`budgetExhausted`, `levelLimit`, `pumpOverrun`, `nothingToUndo`, `nothingToRedo`) with cues (`shakeSlot`, `lockSlot`,
`flashPump`, `flashBudget`, none) and the session adds `locked`, `not-whole`, `watching`, `no-solution` and
`watch-end` under `r03-g07.`; a save of schema 1 restores through `BesselFountainSave.migrateOneToTwo`; both drawings
clear to black and the lit drawing also draws a full-screen backdrop quad; a witness is a list of steps `[slot, dial,
direction]` (direction ±1) and the target a mode and level per slot; the six earlier presenters (776 … 1,090 lines)
are built on the lifts Q1 … Q8 and S1 … S7 of R03-G06-10, and their entry points are 38 or 44 lines.

Answered autonomously under the owner's standing delegation (CLAUDE.md rule 7), safest well-supported option each
time, following R03-G06-10 and the owner's reuse ruling of 2026-12-03.

- Q: Should Bessel Fountain's presenter copy an earlier game's presenter code? → A: no. It is built on the shared
  presenter pieces unchanged, and a read-only comparison of the six presenters, entry points, scenario-move files,
  schema examples and presenter, fault and scenario tests (at plan) finds what they still each hold as
  game-independent code; anything found in two or more is lifted into the shared packages and the earlier games adopt
  it with their scenario manifests, presenter tests, probes, pins and saves byte-identical. The comparison (plan
  research R2) lifts B1 (the five lit-frame steps of `draw` on `LitEffectSlot`; adopters Gradient Locksmith, Color
  Alchemy Spires, Harmonic Archipelago, Prism Symphony), B2 (the pair fail and sweep moves) and B3 (the ordered list
  kept only if legal; both adopted by Gradient Locksmith and Color Alchemy Spires), and leaves the rest per game with
  reasons. Bessel Fountain supplies only its drawings, views, summary words and moves; the entry point stays per
  game, since the registry names each `make`. Rejected: a seventh copy (owner reuse ruling). Impact:
  FR-R03G0710-002, 012; SC-R03G0710-006.
- Q: Which Bessel Fountain moves play each archived analog? → A: the nudge is the level's first witness step
  `fountain.step [s, d, k]` (legal from the start by construction) and its inverse `[s, d, −k]`; a win is the
  certified witness's steps at steps 0, 1, 2, … then `play.commit`; Gesture is the same steps 0 steps apart; the iOS
  compatibility analog plays the witness's steps sorted by (slot, dial), stable within a dial, then `play.commit`;
  the sweep steps the nudge forward and back while the budget allows; the injections are `fountain.step [4, 1, 1]`
  (a slot beyond the range), `[s, 1, 0.5]` (not-whole payload, `r03-g07.not-whole`), `[−1, 1, 1]` (negative
  parameter), `[s, 1, 2]` (a direction beyond the range) and `[n, 1, 1]` with n the level's slot count (excess object
  count; refused `unknownControl` when n < 4, out of range when n = 4); the rejection scenario adds a step of a fixed
  slot (`fixedSlot`), the mode dial of an amplitude slot (`modeLocked`), a direction 0 (`badDirection`), a level step
  beyond L (`levelLimit`), a step over the pump (`pumpOverrun`), nothing to undo or redo, a locked `level.open` and
  watching without a kept solution (`no-solution`), each on a level that has the case (chosen at plan from the
  curriculum). Every timing is in engine steps. Impact: FR-R03G0710-005; SC-R03G0710-002.
- Q: Which frame probes does the candidate declare? → A: backdrop points of class `dark` that the drawn first frame of
  bf-001 shows at every tier (chosen from a drawn frame at plan, as R02-G10-10 taught; R03-G07-05 keeps the backdrop
  below 0.05 luminance); none on the fallback drawing, as in the six earlier games. Rejected: probes on the sheet, a
  crown or a lid (their colour depends on the tier, the highlight and the profile). Impact: FR-R03G0710-004;
  SC-R03G0710-001.
- Q: Which snapshot example and premium proof does the candidate carry? → A: one schema-1 example (a schema-1 payload
  of the R03-G07-07 progress that restores through `migrateOneToTwo` to a valid core), on the shared
  `SchemaOneExampling` defaults; the premium lock through the shared paths unchanged (`locked-without-entitlement`,
  `opens-with-entitlement`, the UI test with `-uitestEntitlement premium`, an app unit test without it). Rejected: a
  game-specific lock check (duplicates E-15's shared gate). Impact: FR-R03G0710-003, 011; SC-R03G0710-001.
- Q: Which device rows cover the six open device tasks? → A: eight rows in Gradient Locksmith's pattern: BF-D1
  launch, first frame and the premium lock; BF-D2 frame time and memory per tier, the bf-081 scene (16 rings, the
  largest) included (T-R03G0704-017, T-R03G0705-023, T-R03G0709-023); BF-D3 memory, thermal state and the 30-minute
  stress session on D3 only (T-R03G0705-023, T-R03G0709-023); BF-D4 touch latency, sweep feel, VoiceOver and the
  hardware keyboard (T-R03G0706-031); BF-D5 tutorial with VoiceOver and Dynamic Type at the largest size, manual and
  non-gating (T-R03G0707-024, T-R03G0706-031); BF-D6 progress across a real termination and airplane-mode play to
  level 100 (T-R03G0708-022); BF-D7 the playthrough of levels 1–3 and watching a kept solution (T-R03G0708-022);
  BF-D8 crown and lid clues with Differentiate Without Color, Reduce Flashing, Reduce Motion and the portrait first
  view on the phone (T-R03G0707-024). The package-manifest script learns Bessel Fountain by one more row in its
  experience table (the six target folders and the scenario manifest, the bundled curriculum digest, the 16 shader
  pins of `BesselFountainGoldenFrameTests`, output under `docs/apps/bessel-fountain/`); the device-row script finds
  every input from the experience id and needs no change. Impact: FR-R03G0710-007 … 010; SC-R03G0710-004, 005.
- Q (clarify): Does packaging change the input model, camera and gesture timing, geometry, normals, shading,
  versioned persistence or the level catalog? → A: no; all stay as R03-G07-01 … 09 built and proved them (the 12
  controls; the shared twist-control gesture with the bounded orbit at π/600 rad per point and timing in engine
  steps; the procedural revolved sheet, rim, emitters, pump, crown and lid meshes with their analytic normals; the
  programs pinned by the 16 expanded sources; schema 2 with its 1 → 2 migration; the 100-level bundled curriculum
  pinned by its digest); this feature pins them by sha256 in the package manifest and adds no control, shader, schema
  or level. Rejected: re-deciding any of them here (would undo completed, sealed gates; CLAUDE.md rule 10). Impact:
  FR-R03G0710-007, 012; SC-R03G0710-004.
- Q (clarify): What does the candidate show when the lit drawing cannot prepare or draw? → A: the existing fail-closed
  path: the lit drawing sets `fallbackReason`, releases its GPU objects and hands drawing to the unlit geometry
  drawing; the presenter keeps playing the same core (digests unchanged), the guide notes the fallback while clues are
  on, and no probe is declared on the fallback frame. A presenter simulator test forces the fallback through the
  setup seam (`PresenterChecks.forcedLitFallback`). Rejected: a blank frame or an error screen (loses play), a second
  renderer (rule 4). Impact: FR-R03G0710-004; SC-R03G0710-003.
- Q (clarify): Which resource caps apply, D3 included? → A: on the simulator, zero live GL objects after teardown,
  presenter memory growth under 2 MiB over 12 open/close cycles (as R03-G06-10) and the R03-G07-09 isolated footprint
  bound of 16 MB unchanged; on D3 no number is claimed here: BF-D2 and BF-D3 measure frame time, memory and thermal
  state per tier after ImplementationLock-100, and the core's tier 0 … 3 choice is the only lever. Rejected: device
  numbers inferred from simulator runs (rule 9). Impact: SC-R03G0710-003; FR-R03G0710-009.
- Q (clarify): Must the iOS compatibility analog (the witness's steps sorted by slot and dial) stay legal, within
  each level's budget, and end solved? → A: yes, checked rather than assumed: each dial's net change is the same in
  any order (a mode dial wraps in its slot's list, a level dial adds ±1), so the sorted list reaches the stored target
  with the witness's own step count; but an intermediate state may break −L … L or the pump (`levelLimit`,
  `pumpOverrun`), unlike Gradient Locksmith's freely commuting turns. The builder replays the sorted list on every
  level it uses and, where any step is refused, keeps the witness's own order there, recorded in the scenario's
  entries, never decided at replay; the scenario test requires `level-solved`. Rejected: a scenario that may end on a
  refusal (would make `ios-compatibility` a rejection). Impact: FR-R03G0710-005; SC-R03G0710-002.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Bessel Fountain opens inside the one app (Priority: P1) 🎯

A person holding the premium unlock opens Bessel Fountain from the launcher of a debug build with candidates shown
and plays it exactly as the package tests play it: the basin, its emitter slots, crowns, lids and pump appear, a dial
is stepped, a level is solved and the next one opens. Without the unlock it does not open.

**Why this priority**: the integration gate can only verify an experience the app can open.

**Independent Test**: a debug build with `-vcCandidates` and the automation entitlement opens Bessel Fountain,
reaches a rendered first frame of level bf-001 and solves it with its witness through the control panel; without the
entitlement the paywall is shown instead.

**Acceptance Scenarios**:

1. **Given** a debug build launched with `-vcCandidates` and the entitlement granted, **When** Bessel Fountain is
   opened, **Then** its first frame is rendered by the GL path (non-blank, probes pass) and the spoken summary names
   level 1, its slots, its crowns and lids and the pump.
2. **Given** the same build without the entitlement, **When** Bessel Fountain is chosen, **Then** the paywall appears
   and no frame of the experience is drawn.
3. **Given** a build without `-vcCandidates`, **When** the launcher is listed, **Then** Bessel Fountain is absent and
   the catalog reports the same available count as before this feature.

### User Story 2 - The verification runner can run Bessel Fountain's scenarios (Priority: P1)

The X gate's runner opens the candidate by id, runs each scenario of its manifest through the real core and renderer
and compares the digests it reaches with the manifest.

**Why this priority**: it is the X gate's evidence path; without it X-R03-G07 cannot be recorded.

**Independent Test**: the manifest loads, every scenario's entries are declared controls, and replaying the scenarios
on the host reproduces every expected digest; a dry run of the runner lists every scenario for the id.

**Acceptance Scenarios**:

1. **Given** the scenario manifest, **When** it is regenerated from the core, **Then** it is byte-identical to the
   committed file.
2. **Given** each scenario, **When** it is replayed through the core from seed 0, **Then** it reaches its expected
   digest and outcome (`level-solved` for `completion` and `full-playthrough`, a typed refusal for `rejection`).
3. **Given** the runner's dry run for `r03-g07.bessel-fountain`, **When** it plans, **Then** it finds the
   registration, the manifest and every scenario, and the content audit finds no shortfall.

### User Story 3 - The package is accounted for by hash (Priority: P2)

A reviewer can tell from one file exactly which sources, resources, shaders and fixtures make up the Bessel Fountain
the app links, and a check fails by name the moment any of them changes without the manifest being renewed.

**Why this priority**: the device campaign must test the same experience the simulator gates verified.

**Independent Test**: the package manifest check passes on the committed tree; changing one byte of a source, adding
a file or deleting one fails with the file's path and the kind of difference.

**Acceptance Scenarios**:

1. **Given** the committed tree, **When** the package manifest check runs, **Then** it passes and reports the file
   count and the curriculum and shader digests.
2. **Given** a source with one changed byte, **When** the check runs, **Then** it fails naming that path `changed`.
3. **Given** a new file in a Bessel Fountain target directory, **When** the check runs, **Then** it fails naming it
   `unlisted`; a deleted one fails as `missing`.

### User Story 4 - The device campaign knows exactly what to run (Priority: P2)

When the device lab starts after the lock, one checked definition says which rows to run on D1, D2, D3, what the
owner does by hand, what is measured and what passes; every earlier "after the lock" promise of Bessel Fountain is
covered.

**Why this priority**: device work begins only after ImplementationLock-100, but its definition must not be
improvised.

**Independent Test**: the device-row check passes for `r03-g07.bessel-fountain`; removing a covered task, a row field
or a scenario, or adding a measured value, fails with a named reason.

**Acceptance Scenarios**:

1. **Given** the device-row definition, **When** it is checked, **Then** every scenario it names exists in the
   manifest and every row has devices, procedure, measurements, pass condition, owner steps and the status "pending
   device campaign".
2. **Given** the six open device tasks of R03-G07-04 … 09, **When** they are compared with the rows, **Then** each is
   covered by at least one row.
3. **Given** the release check, **When** its steps are listed, **Then** it contains `package-manifest-r03-g07` and
   `device-rows-r03-g07`.

### User Story 5 - No device success is claimed (Priority: P3)

Nothing in the repository says Bessel Fountain ran, performed or was verified on a device.

**Why this priority**: fabricated device evidence is forbidden (CLAUDE.md rule 9; Auto-Creator.md section 6.3).

**Independent Test**: the device-row check rejects any result field, measured value or status other than "pending
device campaign"; the README and the campaign plan say the device rows are pending.

**Acceptance Scenarios**:

1. **Given** a row with a `result` or a measured number, **When** it is checked, **Then** the check fails naming the
   field.
2. **Given** the ledger, **When** this feature is recorded, **Then** the device gates of R03-G07 stay pending.

### Edge Cases

- The core's snapshot schema changes after the manifest is generated → the manifest's digests change; regeneration is
  a test step, and the package manifest check names the changed files.
- A scenario's entry names a control the core does not declare → the manifest test fails before the runner sees it.
- A dial of a fixed slot, or the mode dial of an amplitude slot, is stepped → the core refuses it (`fixedSlot`,
  `modeLocked`); the `rejection` scenario pins both.
- A reordered list of witness steps passes through a state the pump or the level limit forbids (steps of different
  slots do not always commute in legality, though they reach the same setting) → the scenario builder checks each
  level it uses and keeps the witness's own order there, recorded in the scenario's entries, never decided at replay.
- A step lands between two witness ticks → scenarios use the witness's own ticks, so a replay never depends on frame
  timing.
- A step of direction 0 → refused (`badDirection`) with an unchanged digest.
- The crowns glow with the highlight and the tier → no scenario digest reads the look; probes sit on the backdrop
  only.
- The candidate is opened while its preparation is cancelled → `cancel-prepare` expects no frame after deactivation.
- The premium lock is bypassed through a deep route (automation launch, restore) → the app's entitlement gate tests
  cover the candidate's id too.
- A shared piece used or lifted here changes an earlier round-three game's scenario manifest by one byte → that game's
  manifest test fails; the change is wrong and is corrected, never the pinned file.
- The lit drawing fails to prepare or draw → the unlit geometry drawing takes over, play continues with unchanged
  digests and no probe is declared on that frame.
- A file inside a Bessel Fountain target is generated by a build (`.build`, DerivedData) → never in the manifest.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0710-001**: The one app's project MUST link the round-three package's Bessel Fountain Experience, Scene
  and Core products into the app target, with no new target, bundle identifier or scheme.
- **FR-R03G0710-002**: The package MUST expose a public entry point with the catalog id `r03-g07.bessel-fountain` and
  a factory with the registry's parameter list (id, storage, reduce motion, reduce flashing) returning an experience
  whose presenter adapts the existing scene compiler, lit and geometry drawings, input and guide views to the shared
  experience host.
- **FR-R03G0710-003**: The app's registry MUST list Bessel Fountain among the candidates (with its scenario manifest,
  a snapshot example for every schema below the current one and opening seed 0) and MUST NOT list it among the
  integrated experiences; the catalog keeps it unavailable.
- **FR-R03G0710-004**: The presenter MUST draw at the core's quality tier, declare frame probes the drawn frame shows,
  speak a summary naming the level, the slots, the crowns and lids, the pump and the outcome, and release every GPU
  resource at teardown and at a memory warning.
- **FR-R03G0710-005**: The scenario manifest MUST contain the nine standard scenarios, `full-playthrough`, `hero`,
  `acceptance-01` … `acceptance-80` (rows R03-G07-S001 … S080) and `fault-01` … `fault-50` (cases F001 … F050), each
  with its seed, its control entries and its expected digests, generated from the core and committed; the GL side of
  each fault case MUST be exercised by presenter simulator tests named after the case.
- **FR-R03G0710-006**: `Catalog/registrations.json` MUST hold Bessel Fountain's entry: capabilities, four quality
  tiers (`level-0` … `level-3`), a palette taken from the look table, content (curriculum digest and 100 levels), the
  manifest path, no permissions and a summary of at most 300 characters; the catalog build MUST fill the catalog's
  empty fields from it.
- **FR-R03G0710-007**: `docs/apps/bessel-fountain/package-manifest.json` MUST list the sha256 of every tracked file of
  the Bessel Fountain target directories and of the scenario manifest, plus the curriculum digest and the 16 shader
  pins, sorted by path.
- **FR-R03G0710-008**: The package manifest check MUST recompute the manifest and fail naming every `changed`,
  `missing` or `unlisted` path; it MUST run in the release check and as the `package` part of the game's regression
  command.
- **FR-R03G0710-009**: `docs/apps/bessel-fountain/device-rows.json` and `device-campaign.md` MUST define rows BF-D1 …
  BF-D8 on D1, D2, D3 in that order (the 30-minute stress session on D3 only), covering the six open device tasks,
  launch and first frame, and the premium lock, each "pending device campaign", with owner steps written as
  owner-only.
- **FR-R03G0710-010**: The device-row check MUST accept `r03-g07.bessel-fountain` with its rules unchanged, and
  `release_check.py` MUST run it as `device-rows-r03-g07`; the script tests MUST pass the real definition and fail
  each planted defect by name.
- **FR-R03G0710-011**: An app UI test MUST open the candidate with the automation entitlement, reach the first frame
  and solve level bf-001 through the panel; an app unit test MUST show it locked without the entitlement and absent
  without `-vcCandidates`.
- **FR-R03G0710-012**: The packaging MUST use the shared scenario plan, scenario script, archived scenario builder,
  presenter pieces, hosted view, input host, test kits and script experience tables unchanged (additions only); any
  presenter, scenario-move, schema-example, probe, script-test or presenter, fault and scenario test code the six
  earlier games still hold as game-independent code (found by the plan's copy check) MUST be lifted into the shared
  packages or scripts, each earlier game adopting every lift its types fit, with their scenario manifests, presenter
  test results, probes, pins and saves unchanged; no file, test name, README line or ledger note MAY claim device
  success, and README and the testing document MUST describe the candidate, the package manifest and the pending
  device rows.

### Input schema (the candidate's controls, unchanged from R03-G07-08)

| Control | Values | Notes |
|---|---|---|
| `fountain.step` | slot 0 … 3, dial 0 (mode) or 1 (level), direction −1 or +1 | step a free slot's dial; one move |
| `play.undo`, `play.redo`, `play.restart`, `play.commit` | none | the play's history and Check |
| `level.open` | level 1 … 100 (a locked level refused) | open a level |
| `hint.next` | none | the next hint rung |
| `watch.start` | level 1 … 100 | watch a kept solution |
| `watch.step`, `watch.stop` | none | |
| `settings.tutorial` | 0 off, 1 on | |
| `settings.clues` | 0 system, 1 on, 2 off | |

Values the level does not have (a slot outside its basin, a fixed slot, the mode dial of an amplitude slot, a
direction of 0, a level beyond −L … L, a sum of levels over the pump, a step past the budget) are refused by the core
with a typed reason (`unknownControl`, `fixedSlot`, `modeLocked`, `badDirection`, `levelLimit`, `pumpOverrun`,
`budgetExhausted`), as R03-G07-01 … 08 proved; the session adds `locked`, `not-whole`, `watching`, `no-solution` and
`watch-end` under `r03-g07.`.

### Nonfunctional guardrails

- Shaders compile during preparation, never on the first interactive frame (E-01).
- Tier changes never change the digest (E-13); teardown leaves zero live GL objects (E-09).
- No network symbol, no purchase call and no ad or tracking code in the experience (E-14, E-15).
- Each test run under 540 s; host tests short; no wall-clock assertion on CI.
- No new or changed shader: the candidate draws with the programs pinned by R03-G07-09's 16 expanded sources (their
  digests in the package manifest); a pin mismatch fails the package check.
- No random source and no clock in any scenario or digest: scenarios are deterministic control lists from seed 0.
- Originality and licensing: every added file is written in this repository; no third-party code, font, image, sound
  or data is added.
- Resource caps: on the simulator, zero live GL objects after teardown, presenter memory growth under 2 MiB over 12
  open/close cycles and the R03-G07-09 isolated footprint bound of 16 MB unchanged; on D3 no number is claimed here
  (BF-D2 and BF-D3 measure frame time, memory and thermal state per tier after ImplementationLock-100).
- Evidence types: exact command exit (`run-check` attestations), independent replay (the scenario test replays every
  scenario twice), renderer screenshots (UI test attachment, `hero` still), source hashes (package manifest),
  simulator result bundles; signed device samples only in the device campaign after ImplementationLock-100.

### Impossible states (rejected by construction)

- A candidate that is also integrated, or available in the catalog before X-R03-G07.
- A premium experience drawn without the entitlement.
- A scenario whose expected digest was written by hand rather than reached through the core.
- A device row with a result, a measured value or a status other than "pending device campaign".

### Replay strategy

Every scenario is a list of control entries from seed 0; the expected digest is the core's digest after replaying
them, and the host test replays each one twice and compares. A kept solution replays through `watch.*` as in
R03-G07-08.

### Response to an invalid action

The core refuses it with a typed reason and an unchanged digest (as R03-G07-08 proved); the presenter shows the
refusal text and its cue (slot shake, slot lock, pump flash or budget flash) and plays no success cue; the scenario
`rejection` pins such refusals.

### UI behavior

The control panel shows the slots with their modes and levels, the pump gauge and the move budget, step buttons for
the selected slot's mode and level dials, Undo, Redo, Restart, Check (commit), Hint, the level list, the guide and
Watch; everything is reachable by touch alone and labelled for VoiceOver; text scales without clipping (E-12).

### Limits

100 levels; basins of 8, 12 or 16 rings; at most 4 emitter slots, modes 1 … 5; 141 scenarios (manifest under 4 MiB);
8 device rows; one candidate.

### Counterexamples (what must fail)

1. A registration that puts Bessel Fountain among the integrated experiences → the app unit test fails (not a
   candidate) and the catalog report shows one more available experience.
2. A package manifest left stale after a shader edit → the check fails naming the shader file `changed`.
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
- **Shared presenter pieces** (used unchanged, plus any lifted at plan): what the earlier presenters hold as
  game-independent code; each game supplies its drawings, views, words and moves.
- **Package manifest**: schema, experience, files (path, sha256), curriculum digest, shader pins.
- **Device row**: id, title, devices, procedure, measurements, pass, gating, covers, owner_steps, status.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0710-001**: A debug build with candidates shown opens Bessel Fountain to a first frame and solves level 1;
  the same build without the unlock shows the paywall; a build without candidates lists the same available
  experiences as before.
- **SC-R03G0710-002**: 141 of 141 scenarios reproduce their expected digests twice on the host; the regenerated
  manifest is byte-identical.
- **SC-R03G0710-003**: The candidate's simulator runs on iOS 27.2 and 26.5 pass with zero live GL objects after
  teardown, memory growth under 2 MiB over 12 open/close cycles, the isolated footprint within 16 MB, and the forced
  fallback keeping the digest.
- **SC-R03G0710-004**: The package manifest check passes on the committed tree and fails 3 of 3 planted differences
  (changed, missing, unlisted) by path.
- **SC-R03G0710-005**: The device-row check passes with 8 rows and fails each planted defect by name; 6 of 6 open
  device tasks are covered.
- **SC-R03G0710-006**: The release check and the regression command include the package manifest and device-row
  steps and pass; the six earlier games' scenario manifests are unchanged (0 bytes differ), their presenter suites
  pass with the same probes, and their package manifests differ only in the sha256 of adopted sources (curriculum
  digest, shader pins and scenario-manifest hash unchanged).
- **SC-R03G0710-007**: CI's local mirror passes with the new files.
- **SC-R03G0710-008**: Zero device results exist for R03-G07; its device gates stay pending.

## Assumptions

- The shared experience host, entitlement gate, catalog build and verification runner are reused unchanged.
- Gradient Locksmith's presenter, scenario moves and schema example (R03-G06-10, built on the lifts Q1 … Q8 and
  S1 … S7) are the model; what they still share with the other five games is lifted rather than copied.
- The open device tasks of R03-G07-01 … 09 are exactly six: T-R03G0704-017 (frame time and memory of the largest
  scene, bf-081), T-R03G0705-023 (lit GPU time per tier, thermal behaviour, the look), T-R03G0706-031 (touch latency,
  sweep feel, VoiceOver, hardware keyboard), T-R03G0707-024 (tutorial with VoiceOver, Dynamic Type, clues with
  Differentiate Without Color, Reduce Flashing and Reduce Motion, portrait first view), T-R03G0708-022 (real
  termination and relaunch, airplane-mode play to level 100) and T-R03G0709-023 (frame time and memory per tier).
- X-R03-G07 (a later gate) runs the full verification, makes the candidate available and flips the catalog flag.

## Source provenance

`docs/archive/planning/rounds/round3.md` lines 8236–8309 (this feature's prompts) and 8414–8550 (the game's
acceptance rows and fault cases); the canonical overrides of Auto-Creator.md sections 19, 21 and 22.2; ADR-0009.

## Exit gates

R03-G07-10 is recorded only after: the host tests (scenarios, manifest, shared pieces, the six earlier games'
unchanged manifests), the app unit and UI tests for the candidate on iOS 27.2, the candidate's package simulator
tests on iOS 27.2 and 26.5, the earlier games' presenter suites on both runtimes when a lift touches them, the script
tests, the release-check steps, the regression commands, CI's local mirror, the reference regression and the
documentation check pass as `run-check` attestations; Spec Kit converged; the gate sealed.

## New files (proposals)

- `Packages/ExperiencesRound03/BesselFountain/Experience/BesselFountainExperience.swift` (entry point)
- `Packages/ExperiencesRound03/BesselFountain/Experience/BesselFountainPresenter.swift` (adapter)
- `Packages/ExperiencesRound03/BesselFountain/Scene/BesselFountainScenarios.swift` (the game's moves)
- `Packages/ExperiencesRound03/BesselFountain/Scene/BesselFountainSchemaExample.swift` (schema-1 example)
- `Packages/ExperiencesRound03/BesselFountain/scenario-manifest.json`
- `Packages/ExperiencesRound03/BesselFountain/SceneTests/BesselFountainScenarioTests.swift`
- `Packages/ExperiencesRound03/BesselFountain/ExperienceTests/BesselFountainPresenterTests.swift`,
  `BesselFountainFaultTests.swift`
- `Apps/VisualCore/Tests/UI/BesselFountain/` (the UI test)
- `docs/apps/bessel-fountain/package-manifest.json`, `device-rows.json`, `device-campaign.md`
- shared: `Packages/VisualCoreRendering/Sources/VisualCoreRendering/LitEffectSlot+Frame.swift` (B1) and
  `Packages/VisualCore/Sources/VisualCoreExperience/ScenarioScript+Pairs.swift` (B2, B3) with their tests; the four
  adopting games' presenters and scenario files reduced to their game parts

## Rejecting this feature as a duplicate

Reject it if Bessel Fountain is already registered (as candidate or integrated), if a presenter or scenario manifest
for it already exists, or if a package manifest or device-row definition for `r03-g07.bessel-fountain` exists; in
that case write an audit of the existing pieces instead.
