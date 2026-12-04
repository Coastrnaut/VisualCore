# Feature Specification: R03-G04-10 — Harmonic Archipelago: Implementation lock and device-ready production packaging

**Feature Branch**: `r03-g04-10-implementation-lock-and-device-read` (spec directory only; work on `main`)

**Created**: 2026-12-04

**Status**: Draft

**Ledger gate**: R03-G04-10 (migration ledger, game feature of experience R03-G04) · FR-R03G0410-###,
SC-R03G0410-###, T-R03G0410-###

**Input**: the archived R03-G04-10 `/speckit-specify` prompt (round3.md line 5045) with the canonical overrides of
the invocation. Product intent: "Tune waves across floating islands to build temporary bridges." Feature contract:
"XcodeGen target integration, automation-only signed build, manifests, artifact hashing and no fabricated device
success." Math basis: u(t) = Σ A_i sin(ω_i t + φ_i) with quantized frequency ratios and phases; solver basis: bounded
integer-frequency enumeration with adaptive swept-segment collision.

Canonical overrides (Auto-Creator.md sections 19 and 21):

- **"Implementation lock" inside a game feature** reads as the experience's integration gate `X-R03-G04` (section
  21.3). This feature makes Harmonic Archipelago ready for that gate; it does not record it.
- **"XcodeGen target integration" (ADR-0009).** No app target, bundle identifier, scheme or store listing. The one
  app's project links Harmonic Archipelago's products of the round-three experience package (already linked for
  Harmonic Helix, Ripple Clockwork and Prism Symphony) and registers Harmonic Archipelago as a *candidate*: it carries
  its scenario manifest so the verification runner can open it, but it stays unavailable in the catalog and outside
  the integrated list until X-R03-G04's follow-through moves it, exactly as R03-G01-10, R03-G02-10 and R03-G03-10 did.
- **"Automation-only signed build"** reads as: the one app builds for the simulator with the automation flag and the
  candidate inside; device signing (team, certificate, profile) is an owner-only action and is not touched. The
  device campaign records it as BLOCKED_OWNER_ACTION when it starts.
- **Money.** Premium experience under the shared USD 1.99 non-consumable (tier `premium`, shared purchase controller).
  The experience contains no purchase code and never asks the store; the app's entitlement gate decides whether it
  opens. No advertising, analytics identifiers, subscriptions, consumables or accounts, ever.
- **Identity.** One mechanic: islands hold oscillators whose mode and phase the player tunes in whole steps so that
  every bridge's interference membrane holds and passes its stepping stones in order while avoiding storm volumes.
  One shader signature: the glowing wave membrane (`fragment-membrane`) between rock-and-crown islands, stepping stones
  and storm volumes, among the five pinned programs. Both are R03-G04-01 … 09's and unchanged here.
- **Devices.** No device is contacted, listed or installed. Every device row stays "pending device campaign" until
  after ImplementationLock-100; D3 stays on iPadOS 26.5.
- **Reuse (owner ruling 2026-12-03).** The packaging pieces R03-G02-10 and R03-G03-10 lifted (the archived scenario
  plan, the scenario script and the archived scenario builder in VisualCoreExperience, the hosted view and input host
  in VisualCoreUI, the package-manifest and device-row experience tables) are used unchanged; any further
  game-independent piece Harmonic Archipelago needs that Prism Symphony, Ripple Clockwork or Harmonic Helix holds as
  game code is lifted, with the three games' scenario manifests, package digests, pins and saves byte-identical.
- **Prior completions (traceability, the last two):**
  - R03-G04-08 (pass 2026-12-04): the experience core (`HarmonicArchipelagoExperienceCore`, digest domain
    `r03-g04.harmonic-archipelago.v2`, snapshot schema 2 with a 1 → 2 migration), checked-state restore, kept
    solutions and watching, offline completion and the privacy audit.
  - R03-G04-09 (pass 2026-12-04): the re-solve regression, 21 golden frames and five shader pins, quality tiers
    0 … 3 on the core, the isolated memory run, the 12-checkpoint session transcript and the one regression command
    `scripts/harmonic_archipelago_regression.py`; its package part is added by this feature.

## Clarifications

### Session 2026-12-04

Facts checked (read-only, 2026-12-04): the ledger holds X-R03-G04, DEV1-R03-G04 (D1), DEV2-R03-G04 (D2) and
DEV3-R03-G04 (D3, must stay on iPadOS 26.5), all pending; `Catalog/experiences.json` lists
`r03-g04.harmonic-archipelago` (premium, puzzle, order 54) with empty palette and capabilities, no content and
`available` false; `Catalog/registrations.json` has no entry for it (the three earlier round-three games have one);
`ExperienceRegistry.candidates` is empty (Prism Symphony is integrated); `project.yml` links the Harmonic Helix,
Ripple Clockwork and Prism Symphony products of `Packages/ExperiencesRound03` only; Harmonic Archipelago has Core,
Scene and Experience targets with lit and geometry drawings, input and guide views, but no presenter, no public entry
point, no schema-1 example and no scenario manifest; its core declares 15 controls (`island.tuneMode` and
`island.tunePhase` island 0 … 7 by −1 … 1, `island.setMode` island 0 … 7 mode index 0 … 5, `island.setPhase` island
0 … 7 step 0 … 15, then the shared tail of play, level, hint, watch and settings controls), refuses with
`r03-g04.<reason>` (`unknownControl`, `fixedIsland`, `amount`, `indexOutOfRange`, `stepOutOfRange`, `levelEnded`,
`staleTick`, `budgetExhausted`, `nothingToUndo`, `nothingToRedo`, `locked`, `watching`, `not-whole`, …), restores
schema 1 through `HarmonicArchipelagoSave.migrateOneToTwo`, and both drawings clear to black (`clearColor` (0, 0, 0,
1)); a witness is a list of ±1 mode and phase tunes (`HarmonicArchipelagoReplay.tuneActions(for:)`) and the target
a list of direct mode and phase settings; the open device tasks of R03-G04-01 … 09 are exactly six (T-R03G0404-017,
T-R03G0405-025, T-R03G0406-026, T-R03G0407-025, T-R03G0408-024, T-R03G0409-031); the three earlier games' presenters
(887, 1,054 and 1,049 lines) and entry points (38 lines each) are game code that a fourth copy would repeat.

Answered autonomously under the owner's standing delegation (CLAUDE.md rule 7), safest well-supported option each
time, following R03-G03-10 and the owner's reuse ruling of 2026-12-03.

- Q: Should Harmonic Archipelago's presenter and entry point copy the three earlier games' code? → A: no. A read-only
  comparison of the three presenters and entry points (at plan) finds what all three hold as game-independent code
  (the host adaptation, preparation and teardown order, quality-tier drawing, probe declaration, memory-warning
  release, summary speech scaffolding, panel scaffolding, schema-1 example, scenario defaults and backdrop probes;
  the 38-line entry points stay per game, since the registry names each `make`); that is lifted into the shared packages and
  the three games adopt it with their scenario manifests, presenter tests, probes, pins and saves byte-identical;
  Harmonic Archipelago supplies only its drawings, views, summary words and moves. Rejected: a fourth copy (owner
  reuse ruling). Impact: FR-R03G0410-002, 012; SC-R03G0410-006.
- Q: Which Harmonic Archipelago moves play each archived analog? → A: the nudge is `island.tunePhase [a, 1]` and its
  inverse `island.tunePhase [a, −1]` on the level's first adjustable island a; a win is the certified witness's tunes
  at steps 0, 1, 2, … then `play.commit`; Gesture is the same tunes 0 steps apart; the iOS compatibility analog is
  `island.setMode` and `island.setPhase` of every adjustable island whose target differs from its start, then
  `play.commit`; the sweep tunes a's phase forward while the budget allows; the injections are
  `island.tunePhase [a, 0]` (invalid zero amount), `island.tunePhase [a, 0.5]` (not-whole payload,
  `r03-g04.not-whole`), `island.setPhase [a, −1]` (negative parameter), `island.setMode [8, 0]` and
  `island.tunePhase [n, 1]` with n the level's island count (excess object count); the rejection scenario adds a tune
  of a fixed island (`fixedIsland`), a step beyond the island's ring (`stepOutOfRange`), nothing to undo or redo, a
  locked `level.open` and watching without a kept solution. Every timing is in engine steps. Impact:
  FR-R03G0410-005; SC-R03G0410-002.
- Q: Which frame probes does the candidate declare? → A: two backdrop points (`backdrop-top-left`,
  `backdrop-bottom-left`) of class `dark`, because the lit drawing clears to black; none on the fallback drawing, as
  in the three earlier games. Rejected: probes on a membrane or island (their colour depends on the tier, the beat and
  the drift tick). Impact: FR-R03G0410-004; SC-R03G0410-001.
- Q: Which snapshot example and premium proof does the candidate carry? → A: one schema-1 example
  (`HarmonicArchipelagoExperienceCore.schemaOneMigrationExample()`, a schema-1 payload of the R03-G04-07 progress
  that restores through `migrateOneToTwo` to a valid core); the premium lock through the shared paths unchanged
  (`locked-without-entitlement`, `opens-with-entitlement`, the UI test with `-uitestEntitlement premium`, an app unit
  test without it). Rejected: a game-specific lock check (duplicates E-15's shared gate). Impact: FR-R03G0410-003,
  011; SC-R03G0410-001.
- Q: Which device rows cover the six open device tasks? → A: eight rows in Prism Symphony's pattern: HA-D1 launch,
  first frame and the premium lock; HA-D2 frame time and memory per tier (T-R03G0404-017, T-R03G0405-025,
  T-R03G0409-031); HA-D3 memory, thermal state and the 30-minute stress session on D3 only (T-R03G0405-025,
  T-R03G0409-031); HA-D4 touch, twist and drag feel, VoiceOver and the hardware keyboard (T-R03G0406-026); HA-D5
  tutorial, VoiceOver and Dynamic Type, manual and non-gating (T-R03G0407-025, T-R03G0406-026); HA-D6 progress across
  a real termination and offline play (T-R03G0408-024); HA-D7 the playthrough of levels 1–3 and watching a kept
  solution (T-R03G0408-024); HA-D8 Reduce Motion, Reduce Flashing and Differentiate Without Color (T-R03G0407-025).
  The package-manifest script learns Harmonic Archipelago by one more row in its experience table (the six target
  folders and the scenario manifest, the bundled curriculum digest, the five shader pins of
  `HarmonicArchipelagoGoldenFrameTests`, output under `docs/apps/harmonic-archipelago/`); the device-row script finds
  every input from the experience id and needs no change. Impact: FR-R03G0410-007 … 010; SC-R03G0410-004, 005.
- Q (clarify): Does packaging change the input model, camera and gesture timing, geometry, normals, shading,
  versioned persistence or the level catalog? → A: no; all stay as R03-G04-01 … 09 built and proved them (the 15
  controls, the camera and gesture timing in engine steps, the procedural island, membrane, stone and storm meshes
  with their analytic normals, the five pinned programs, schema 2 with its 1 → 2 migration, the 100-level bundled
  curriculum); this feature pins them by sha256 in the package manifest and adds no control, shader, schema or level.
  Rejected: re-deciding any of them here (would undo completed, sealed gates; CLAUDE.md rule 10). Impact:
  FR-R03G0410-007, 012; SC-R03G0410-004.
- Q (clarify): What does the candidate show when the lit drawing cannot prepare or draw? → A: the existing fail-closed
  path: the lit drawing sets `fallbackReason`, releases its GPU objects and hands drawing to the unlit geometry
  drawing; the presenter keeps playing the same core (digests unchanged), the guide notes the fallback while clues
  are on, and no probe is declared on the fallback frame. A presenter simulator test forces the fallback through the
  setup seam. Rejected: a blank frame or an error screen (loses play), a second renderer (rule 4). Impact:
  FR-R03G0410-004; SC-R03G0410-003.
- Q (clarify): Which resource caps apply, D3 included? → A: on the simulator, zero live GL objects after teardown,
  presenter memory growth under 2 MiB over 12 open/close cycles (as R03-G03-10) and the R03-G04-09 isolated footprint
  bound of 16 MB unchanged; on D3 no number is claimed here: HA-D2 and HA-D3 measure frame time, memory and thermal
  state per tier after ImplementationLock-100, and the core's tier 0 … 3 choice is the only lever. Rejected: device
  numbers inferred from simulator runs (rule 9). Impact: SC-R03G0410-003; FR-R03G0410-009.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Harmonic Archipelago opens inside the one app (Priority: P1) 🎯

A person holding the premium unlock opens Harmonic Archipelago from the launcher of a debug build with candidates
shown and plays it exactly as the package tests play it: the islands, glowing membranes, stepping stones and storms
appear, an island is tuned, a level is solved and the next one opens. Without the unlock it does not open.

**Why this priority**: the integration gate can only verify an experience the app can open.

**Independent Test**: a debug build with `-vcCandidates` and the automation entitlement opens Harmonic Archipelago,
reaches a rendered first frame of level ha-001 and solves it with its witness through the control panel; without the
entitlement the paywall is shown instead.

**Acceptance Scenarios**:

1. **Given** a debug build launched with `-vcCandidates` and the entitlement granted, **When** Harmonic Archipelago is
   opened, **Then** its first frame is rendered by the GL path (non-blank, probes pass) and the spoken summary names
   level 1, its islands and its bridges.
2. **Given** the same build without the entitlement, **When** Harmonic Archipelago is chosen, **Then** the paywall
   appears and no frame of the experience is drawn.
3. **Given** a build without `-vcCandidates`, **When** the launcher is listed, **Then** Harmonic Archipelago is absent
   and the catalog reports the same available count as before this feature.

### User Story 2 - The verification runner can run Harmonic Archipelago's scenarios (Priority: P1)

The X gate's runner opens the candidate by id, runs each scenario of its manifest through the real core and renderer
and compares the digests it reaches with the manifest.

**Why this priority**: it is the X gate's evidence path; without it X-R03-G04 cannot be recorded.

**Independent Test**: the manifest loads, every scenario's entries are declared controls, and replaying the scenarios
on the host reproduces every expected digest; a dry run of the runner lists every scenario for the id.

**Acceptance Scenarios**:

1. **Given** the scenario manifest, **When** it is regenerated from the core, **Then** it is byte-identical to the
   committed file.
2. **Given** each scenario, **When** it is replayed through the core from seed 0, **Then** it reaches its expected
   digest and outcome (`level-solved` for `completion` and `full-playthrough`, a typed refusal for `rejection`).
3. **Given** the runner's dry run for `r03-g04.harmonic-archipelago`, **When** it plans, **Then** it finds the
   registration, the manifest and every scenario, and the content audit finds no shortfall.

### User Story 3 - The package is accounted for by hash (Priority: P2)

A reviewer can tell from one file exactly which sources, resources, shaders and fixtures make up the Harmonic
Archipelago the app links, and a check fails by name the moment any of them changes without the manifest being
renewed.

**Why this priority**: the device campaign must test the same experience the simulator gates verified.

**Independent Test**: the package manifest check passes on the committed tree; changing one byte of a source, adding
a file or deleting one fails with the file's path and the kind of difference.

**Acceptance Scenarios**:

1. **Given** the committed tree, **When** the package manifest check runs, **Then** it passes and reports the file
   count and the curriculum and shader digests.
2. **Given** a source with one changed byte, **When** the check runs, **Then** it fails naming that path `changed`.
3. **Given** a new file in a Harmonic Archipelago target directory, **When** the check runs, **Then** it fails naming
   it `unlisted`; a deleted one fails as `missing`.

### User Story 4 - The device campaign knows exactly what to run (Priority: P2)

When the device lab starts after the lock, one checked definition says which rows to run on D1, D2, D3, what the
owner does by hand, what is measured and what passes; every earlier "after the lock" promise of Harmonic Archipelago
is covered.

**Why this priority**: device work begins only after ImplementationLock-100, but its definition must not be
improvised.

**Independent Test**: the device-row check passes for `r03-g04.harmonic-archipelago`; removing a covered task, a row
field or a scenario, or adding a measured value, fails with a named reason.

**Acceptance Scenarios**:

1. **Given** the device-row definition, **When** it is checked, **Then** every scenario it names exists in the
   manifest and every row has devices, procedure, measurements, pass condition, owner steps and the status "pending
   device campaign".
2. **Given** the six open device tasks of R03-G04-04 … 09, **When** they are compared with the rows, **Then** each is
   covered by at least one row.
3. **Given** the release check, **When** its steps are listed, **Then** it contains `package-manifest-r03-g04` and
   `device-rows-r03-g04`.

### User Story 5 - No device success is claimed (Priority: P3)

Nothing in the repository says Harmonic Archipelago ran, performed or was verified on a device.

**Why this priority**: fabricated device evidence is forbidden (CLAUDE.md rule 9; Auto-Creator.md section 6.3).

**Independent Test**: the device-row check rejects any result field, measured value or status other than "pending
device campaign"; the README and the campaign plan say the device rows are pending.

**Acceptance Scenarios**:

1. **Given** a row with a `result` or a measured number, **When** it is checked, **Then** the check fails naming the
   field.
2. **Given** the ledger, **When** this feature is recorded, **Then** DEV1/DEV2/DEV3-R03-G04 stay pending.

### Edge Cases

- The core's snapshot schema changes after the manifest is generated → the manifest's digests change; regeneration is
  a test step, and the package manifest check names the changed files.
- A scenario's entry names a control the core does not declare → the manifest test fails before the runner sees it.
- A tune lands between two witness ticks → scenarios use the witness's own ticks, so a replay never depends on frame
  timing.
- A fixed island is tuned → the core refuses it with the lock reason; the `rejection` scenario pins it.
- The membranes drift and shimmer with time → no scenario digest reads the drift tick or the beat; probes sit on the
  black backdrop only.
- The candidate is opened while its preparation is cancelled → `cancel-prepare` expects no frame after deactivation.
- The premium lock is bypassed through a deep route (automation launch, restore) → the app's entitlement gate tests
  cover the candidate's id too.
- A shared piece used or lifted here changes Harmonic Helix's, Ripple Clockwork's or Prism Symphony's manifest by one
  byte → that game's manifest test fails; the change is wrong and is corrected, never the pinned file.
- The lit drawing fails to prepare or draw → the unlit geometry drawing takes over, play continues with unchanged
  digests and no probe is declared on that frame.
- A file inside a Harmonic Archipelago target is generated by a build (`.build`, DerivedData) → never in the manifest.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0410-001**: The one app's project MUST link the round-three package's Harmonic Archipelago Experience,
  Scene and Core products into the app target, with no new target, bundle identifier or scheme.
- **FR-R03G0410-002**: The package MUST expose a public entry point with the catalog id
  `r03-g04.harmonic-archipelago` and a factory with the registry's parameter list (id, storage, reduce motion, reduce
  flashing) returning an experience whose presenter adapts the existing scene compiler, lit and geometry drawings,
  input and guide views to the shared experience host.
- **FR-R03G0410-003**: The app's registry MUST list Harmonic Archipelago among the candidates (with its scenario
  manifest, a snapshot example for every schema below the current one and opening seed 0) and MUST NOT list it among
  the integrated experiences; the catalog keeps it unavailable.
- **FR-R03G0410-004**: The presenter MUST draw at the core's quality tier, declare frame probes the drawn frame shows,
  speak a summary naming the level, the islands and their bridges and the outcome, and release every GPU resource at
  teardown and at a memory warning.
- **FR-R03G0410-005**: The scenario manifest MUST contain the nine standard scenarios, `full-playthrough`, `hero`,
  `acceptance-01` … `acceptance-80` (rows R03-G04-S001 … S080) and `fault-01` … `fault-50` (cases F001 … F050),
  each with its seed, its control entries and its expected digests, generated from the core and committed; the GL
  side of each fault case MUST be exercised by presenter simulator tests named after the case.
- **FR-R03G0410-006**: `Catalog/registrations.json` MUST hold Harmonic Archipelago's entry: capabilities, four quality
  tiers (`level-0` … `level-3`), a palette taken from the look table, content (curriculum digest and 100 levels), the
  manifest path, no permissions and a summary of at most 300 characters; the catalog build MUST fill the catalog's
  empty fields from it.
- **FR-R03G0410-007**: `docs/apps/harmonic-archipelago/package-manifest.json` MUST list the sha256 of every tracked
  file of the Harmonic Archipelago target directories and of the scenario manifest, plus the curriculum digest and the
  five shader pins, sorted by path.
- **FR-R03G0410-008**: The package manifest check MUST recompute the manifest and fail naming every `changed`,
  `missing` or `unlisted` path; it MUST run in the release check and as a part of the game's regression command.
- **FR-R03G0410-009**: `docs/apps/harmonic-archipelago/device-rows.json` and `device-campaign.md` MUST define rows
  HA-D1 … HA-D8 on D1, D2, D3 in that order (the 30-minute stress session on D3 only), covering the six open device
  tasks, launch and first frame, and the premium lock, each "pending device campaign", with owner steps written as
  owner-only.
- **FR-R03G0410-010**: The device-row check MUST accept `r03-g04.harmonic-archipelago` with its rules unchanged, and
  `release_check.py` MUST run it as `device-rows-r03-g04`; the script tests MUST pass the real definition and fail
  each planted defect by name.
- **FR-R03G0410-011**: An app UI test MUST open the candidate with the automation entitlement, reach the first frame
  and solve level ha-001 through the panel; an app unit test MUST show it locked without the entitlement and absent
  without `-vcCandidates`.
- **FR-R03G0410-012**: The packaging MUST use the shared scenario plan, scenario script, archived scenario builder,
  hosted view, input host and script experience tables unchanged (additions only); the presenter, scenario-move,
  schema-example, probe and script-test code the three earlier games hold as game-independent code (the
  Clarifications; plan lifts L1 … L11) MUST be lifted into the shared packages or scripts, each earlier game adopting
  every lift its types fit (Harmonic Helix predates the shared puzzle session and adopts only those), with Harmonic Helix's, Ripple Clockwork's and Prism Symphony's scenario
  manifests, presenter test results, probes, pins and saves unchanged; no file, test name, README line or ledger note
  MAY claim device success, and README and the testing document MUST describe the candidate, the package manifest and
  the pending device rows.

### Input schema (the candidate's controls, unchanged from R03-G04-08)

| Control | Values | Notes |
|---|---|---|
| `island.tuneMode` | island 0 … 7, by −1 … 1 | one wrapping step of an adjustable island's mode |
| `island.tunePhase` | island 0 … 7, by −1 … 1 | one wrapping step of an adjustable island's phase |
| `island.setMode` | island 0 … 7, mode index 0 … 5 | a direct set of an island's mode |
| `island.setPhase` | island 0 … 7, step 0 … 15 | a direct set of an island's phase step |
| `play.undo`, `play.redo`, `play.restart`, `play.commit` | none | the play's history and commit |
| `level.open` | level 1 … 100 (a locked level refused) | open a level |
| `hint.next` | none | the next hint rung |
| `watch.start` | level 1 … 100 | watch a kept solution |
| `watch.step`, `watch.stop` | none | |
| `settings.tutorial` | 0 off, 1 on | |
| `settings.clues` | 0 system, 1 on, 2 off | |

Values the level does not have (an island beyond its count, a tune of 0, a fixed island, a mode index beyond the
island's allowed modes, a step beyond its ring) are refused by the core with a typed reason, as R03-G04-01 … 08
proved.

### Nonfunctional guardrails

- Shaders compile during preparation, never on the first interactive frame (E-01).
- Tier changes never change the digest (E-13); teardown leaves zero live GL objects (E-09).
- No network symbol, no purchase call and no ad or tracking code in the experience (E-14, E-15).
- Each test run under 540 s; host tests short; no wall-clock assertion on CI.
- No new or changed shader: the candidate draws with the five pinned GLSL ES 3.00 programs of R03-G04-05/09 (their
  digests in the package manifest); a pin mismatch fails the package check.
- No random source and no clock in any scenario or digest: scenarios are deterministic control lists from seed 0.
- Originality and licensing: every added file is written in this repository; no third-party code, font, image, sound
  or data is added.
- Evidence types: exact command exit (`run-check` attestations), independent replay (the scenario test replays every
  scenario twice), renderer screenshots (UI test attachment, `hero` still), source hashes (package manifest),
  simulator result bundles; signed device samples only in the device campaign after ImplementationLock-100.

### Impossible states (rejected by construction)

- A candidate that is also integrated, or available in the catalog before X-R03-G04.
- A premium experience drawn without the entitlement.
- A scenario whose expected digest was written by hand rather than reached through the core.
- A device row with a result, a measured value or a status other than "pending device campaign".

### Replay strategy

Every scenario is a list of control entries from seed 0; the expected digest is the core's digest after replaying
them, and the host test replays each one twice and compares. A kept solution replays through `watch.*` as in
R03-G04-08.

### Response to an invalid action

The core refuses it with a typed reason and an unchanged digest (as R03-G04-08 proved); the presenter shows the
refusal text and plays no success cue; the scenario `rejection` pins such refusals.

### UI behavior

The control panel shows the adjustable islands with their mode and phase, Tune and Set, Undo, Redo, Restart, Check
(commit), Hint, the level list, the guide and Watch; everything is reachable by touch alone and labelled for
VoiceOver; text scales without clipping (E-12).

### Limits

100 levels; up to 8 islands; modes 1 … 8 (at most 6 allowed per island); phase rings of at most 16 steps; 141
scenarios (manifest under 4 MiB); 8 device rows; one candidate.

### Counterexamples (what must fail)

1. A registration that puts Harmonic Archipelago among the integrated experiences → the app unit test fails (not a
   candidate) and the catalog report shows one more available experience.
2. A package manifest left stale after a shader edit → the check fails naming the shader file `changed`.
3. A device row carrying `"result": "pass"` → the device-row check fails naming the field.

### Code-only art acceptance

Screenshots of the candidate are captured from the GL renderer inside the app (the UI test's first-frame attachment
and the runner's `hero` still), never mockups; they are supporting evidence only and never prove a rule.

### Key Entities

- **Candidate registration**: id, core type, snapshot examples, opening seed, scenario manifest, factory.
- **Scenario manifest**: schema, experience, kind, round, controls, scenarios (name, seed, entries, expect).
- **Archived scenario plan, scenario script and archived scenario builder** (shared, VisualCoreExperience, used
  unchanged): the game's id prefix, level prefix and 80 seeds; the step index and entries; the manifest assembly, the
  nine standard scenarios and the condition and fault dispatch over the game-moves protocol.
- **Shared presenter pieces** (new, lifted at plan): what the three earlier presenters and entry points hold as
  game-independent code; each game supplies its drawings, views, words and moves.
- **Package manifest**: schema, experience, files (path, sha256), curriculum digest, shader pins.
- **Device row**: id, title, devices, procedure, measurements, pass, gating, covers, owner_steps, status.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0410-001**: A debug build with candidates shown opens Harmonic Archipelago to a first frame and solves
  level 1; the same build without the unlock shows the paywall; a build without candidates lists the same available
  experiences as before.
- **SC-R03G0410-002**: 141 of 141 scenarios reproduce their expected digests twice on the host; the regenerated
  manifest is byte-identical.
- **SC-R03G0410-003**: The candidate's simulator runs on iOS 27.2 and 26.5 pass with zero live GL objects after
  teardown, memory growth under 2 MiB over 12 open/close cycles, the isolated footprint within 16 MB, and the forced
  fallback keeping the digest.
- **SC-R03G0410-004**: The package manifest check passes on the committed tree and fails 3 of 3 planted differences
  (changed, missing, unlisted) by path.
- **SC-R03G0410-005**: The device-row check passes with 8 rows and fails each planted defect by name; 6 of 6 open
  device tasks are covered.
- **SC-R03G0410-006**: The release check and the regression command include the package manifest and device-row
  steps and pass; Harmonic Helix's, Ripple Clockwork's and Prism Symphony's scenario manifests are unchanged (0 bytes
  differ), their presenter suites pass with the same probes, and their package manifests differ only in the sha256
  of adopted sources (curriculum digest, shader pins and scenario-manifest hash unchanged).
- **SC-R03G0410-007**: CI's local mirror passes with the new files.
- **SC-R03G0410-008**: Zero device results exist for R03-G04; DEV1/DEV2/DEV3-R03-G04 stay pending.

## Assumptions

- The shared experience host, entitlement gate, catalog build and verification runner are reused unchanged.
- Prism Symphony's presenter, scenario moves and schema example (R03-G03-10) are the model; what they share with the
  other two games is lifted rather than copied.
- X-R03-G04 (a later gate) runs the full verification, makes the candidate available and flips the catalog flag.

## Source provenance

`docs/archive/planning/rounds/round3.md` lines 5041–5114 (this feature's prompts) and 5222–5360 (the game's
acceptance rows and fault cases); the canonical overrides of Auto-Creator.md sections 19, 21 and 22.2; ADR-0009.

## Exit gates

R03-G04-10 is recorded only after: the host tests (scenarios, manifest, shared pieces, the three earlier games'
unchanged manifests), the app unit and UI tests for the candidate on iOS 27.2, the candidate's package simulator
tests on iOS 27.2 and 26.5, the three earlier games' presenter suites on both runtimes, the script tests, the
release-check steps, the regression commands, CI's local mirror, the reference regression and the documentation check
pass as `run-check` attestations; Spec Kit converged; the gate sealed.

## New files (proposals)

- `Packages/ExperiencesRound03/HarmonicArchipelago/Experience/HarmonicArchipelagoExperience.swift` (entry point)
- `Packages/ExperiencesRound03/HarmonicArchipelago/Experience/HarmonicArchipelagoPresenter.swift` (adapter)
- `Packages/ExperiencesRound03/HarmonicArchipelago/Scene/HarmonicArchipelagoScenarios.swift` (the game's moves)
- `Packages/ExperiencesRound03/HarmonicArchipelago/Scene/HarmonicArchipelagoSchemaExample.swift` (schema-1 example)
- `Packages/ExperiencesRound03/HarmonicArchipelago/scenario-manifest.json`
- `Packages/ExperiencesRound03/HarmonicArchipelago/SceneTests/HarmonicArchipelagoScenarioTests.swift`
- `Packages/ExperiencesRound03/HarmonicArchipelago/ExperienceTests/HarmonicArchipelagoPresenterTests.swift`,
  `HarmonicArchipelagoFaultTests.swift`
- `Apps/VisualCore/Tests/UI/HarmonicArchipelago/` (the UI test)
- `docs/apps/harmonic-archipelago/package-manifest.json`, `device-rows.json`, `device-campaign.md`
- shared: the presenter pieces lifted at plan in `Packages/VisualCore` or `Packages/VisualCoreRendering` (or
  VisualCoreUI) with their tests; the three earlier presenters reduced to their game parts

## Rejecting this feature as a duplicate

Reject it if Harmonic Archipelago is already registered (as candidate or integrated), if a presenter or scenario
manifest for it already exists, or if a package manifest or device-row definition for `r03-g04.harmonic-archipelago`
exists; in that case write an audit of the existing pieces instead.
