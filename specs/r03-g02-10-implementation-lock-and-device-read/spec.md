# Feature Specification: R03-G02-10 — Ripple Clockwork: Implementation lock and device-ready production packaging

**Feature Branch**: `r03-g02-10-implementation-lock-and-device-read` (spec directory only; work on `main`)

**Created**: 2026-12-03

**Status**: Draft

**Ledger gate**: R03-G02-10 (migration ledger, game feature of experience R03-G02) · FR-R03G0210-###,
SC-R03G0210-###, T-R03G0210-###

**Input**: the archived R03-G02-10 `/speckit-specify` prompt (round3.md line 2915) with the canonical overrides of
the invocation. Product intent: "Synchronize circular waves so particles hit target nodes at exact times." Feature
contract: "XcodeGen target integration, automation-only signed build, manifests, artifact hashing and no fabricated
device success." Math basis: u(t) = Σ Aᵢ sin(ωᵢ t + φᵢ) and 3D path sampling with quantized ratios and phases;
solver basis: bounded integer-frequency enumeration and adaptive swept-segment collision.

Canonical overrides (Auto-Creator.md sections 19 and 21):

- **"Implementation lock" inside a game feature** reads as the experience's integration gate `X-R03-G02` (section
  21.3). This feature makes Ripple Clockwork ready for that gate; it does not record it.
- **"XcodeGen target integration" (ADR-0009).** No app target, bundle identifier, scheme or store listing. The one
  app's project links Ripple Clockwork's products of the round-three experience package (already linked for Harmonic
  Helix) and registers Ripple Clockwork as a *candidate*: it carries its scenario manifest so the verification runner
  can open it, but it stays unavailable in the catalog and outside the integrated list until X-R03-G02's
  follow-through moves it, exactly as R03-G01-10 did for Harmonic Helix.
- **"Automation-only signed build"** reads as: the one app builds for the simulator with the automation flag and the
  candidate inside; device signing (team, certificate, profile) is an owner-only action and is not touched. The
  device campaign records it as BLOCKED_OWNER_ACTION when it starts.
- **Money.** Premium experience under the shared USD 1.99 non-consumable (tier `premium`, shared purchase controller).
  The experience contains no purchase code and never asks the store; the app's entitlement gate decides whether it
  opens. No advertising, analytics identifiers, subscriptions, consumables or accounts, ever.
- **Identity.** One mechanic: circular waves timed so particles hit target nodes at exact ticks, set by dials and
  gear selectors. One shader signature: the ripple heightfield sheet (`fragment-sheet`) under emissive nodes and gear
  rings, among the seven pinned programs. Both are R03-G02-01 … 09's and unchanged here.
- **Devices.** No device is contacted, listed or installed. Every device row stays "pending device campaign" until
  after ImplementationLock-100; D3 stays on iPadOS 26.5.
- **Reuse (owner ruling 2026-12-03).** Whatever R03-G01-10 wrote for Harmonic Helix that is not about Harmonic Helix
  (the archived acceptance-row and fault-case plan, scenario naming and scripting, the presenter's host plumbing, the
  package manifest and device-row inputs) is lifted into the shared packages or shared scripts and used by both games;
  Harmonic Helix's scenario manifest, digests, pins and saves stay byte-identical.
- **Prior completions (traceability, the last two):**
  - R03-G02-08 (pass 2026-12-03): the experience core (`RippleClockworkExperienceCore`, digest domain
    `r03-g02.ripple-clockwork.v2`, snapshot schema 2), checked-state restore, kept solutions and watching, offline
    completion and the privacy audit.
  - R03-G02-09 (pass 2026-12-03): the re-solve regression, 21 golden frames and seven shader pins, quality tiers
    0 … 3 on the core, the isolated memory run, the 12-checkpoint session transcript and the one regression command
    `scripts/ripple_clockwork_regression.py`; the package-manifest part of that command was deferred to this feature.

## Clarifications

### Session 2026-12-03

Facts checked (read-only, 2026-12-03): the ledger holds X-R03-G02, DEV1-R03-G02 (D1), DEV2-R03-G02 (D2) and
DEV3-R03-G02 (D3, must stay on iPadOS 26.5), all pending; `Catalog/experiences.json` lists
`r03-g02.ripple-clockwork` (premium, puzzle, order 52) with empty palette and capabilities, no content and
`available` false; `Catalog/registrations.json` has no entry for it; `ExperienceRegistry.candidates` is empty (Harmonic
Helix is integrated); `project.yml` links `Packages/ExperiencesRound03` with the three Harmonic Helix products only;
Ripple Clockwork has a Core, a Scene and an iOS Experience target with lit and geometry drawings, input and guide
views, but no presenter, no public entry point and no scenario manifest; the open device tasks of R03-G02-01 … 09 are
exactly six (T-R03G0204-016, T-R03G0205-024, T-R03G0206-028, T-R03G0207-028, T-R03G0208-026, T-R03G0209-027);
`scripts/check_package_manifest.py` and `scripts/check_device_rows.py` know only `r03-g01.harmonic-helix`; the
archived acceptance rows R03-G02-S001 … S080 and fault cases F001 … F050 (round3.md §5.2.9, §5.2.10) follow the
same condition cycle, level formula and fault kinds as R03-G01's, with their own seeds and texts.

Answered autonomously under the owner's standing delegation (CLAUDE.md rule 7), safest well-supported option each
time, following R03-G01-10 and the owner's reuse ruling of 2026-12-03. Further facts checked: the twelve acceptance
conditions and the 25 fault kinds of R03-G02's archived tables equal R03-G01's word for word (80 rows, 50 cases);
only the seeds (80 per game) and the game's prefixes differ; `ScenarioManifest`, `ScenarioSpec` and `ScenarioStep`
live in VisualCoreExperience; Harmonic Helix's scenario script (`HarmonicHelixScript`) touches its core only through
the `ExperienceCore` protocol and `ExperienceInput.validate`; its `HarmonicHelixHostedView` and
`HarmonicHelixInputHost` are UIKit/SwiftUI glue with nothing of the game; Ripple Clockwork has a schema 1 → 2
migration (`RippleClockworkSave.migrateOneToTwo`) and no schema-1 example yet.

- Q: Where do the game-independent scenario pieces go? → A: into VisualCoreExperience: an archived scenario plan
  (the twelve conditions, the 25 fault kinds, the names `acceptance-NN` and `fault-NN`, the archived level formulas
  (13 · r) mod 100 + 1 and (17 · f) mod 100 + 1, config group r mod 8, ticks 9 · f, quality f mod 3, the analog level
  (n − 1) mod 5 + 1 and the titles, parameterised by the game's id prefix, level prefix and 80 seeds) and a scenario
  script generic over `ExperienceCore` (steps, entries with result codes and optional digests, accepted or refused
  expectations, idle and refused-injection entries, the final expectations). Harmonic Helix adopts both; its
  regenerated manifest must stay byte-identical. Rejected: copying Helix's code into Ripple (owner reuse ruling);
  VisualCoreTestSupport (the manifest is built by shipped Scene code, and rule R5 keeps test support out of the app).
  Impact: FR-R03G0210-005, 012; SC-R03G0210-002, 006.
- Q: What of the presenter is shared? → A: only the game-free UIKit glue: a SwiftUI host for a presenter-owned UIKit
  view and a container that shows one input view at a time, both in VisualCoreUI, adopted by Harmonic Helix. The
  presenter itself (drawing, description, controls, mirror, pointer routing) stays per game: its shape follows each
  game's look and controls, and a shared base class fitted to two games would bend the third. Impact:
  FR-R03G0210-002, 004, 012.
- Q: How are Ripple's scenarios scripted? → A: as Helix's, through the shared script from seed 0 (rc-001 fresh): a
  row or case on level L first wins rc-001 … rc-(L − 1) by their certified witnesses (dial and selector moves at
  steps 0, 1, 2, …, then `play.commit`) and opens L with `level.open`; the analog of each condition uses Ripple's
  controls (Undo/redo and Load/reset on dial 0; Gesture as the witness's moves 0 steps apart; iOS compatibility as
  `dial.set` of every dial to its target step and the witness's selector shifts; Accessibility adds `hint.next`
  after `settings.clues [1]`); the `rejection` scenario pins Ripple's typed refusals (a turn of 0, a shift of 0, an
  unknown dial or selector, a step out of range, nothing to undo or redo, a locked level, watching without a kept
  solution). Every timing is in engine steps, never wall-clock. Impact: FR-R03G0210-005; SC-R03G0210-002.
- Q: How do the package manifest and device-row scripts learn Ripple? → A: by one more row in each script's
  experience table: the six target folders of `Packages/ExperiencesRound03/RippleClockwork` and its scenario
  manifest, the curriculum digest of its bundled curriculum resource, the seven shader pins of
  `RippleClockworkGoldenFrameTests`, output under `docs/apps/ripple-clockwork/`; `release_check.py` gains
  `package-manifest-r03-g02` and `device-rows-r03-g02`; `scripts/ripple_clockwork_regression.py` gains the
  `package` part Helix's command has. Rows RC-D1 … RC-D8 cover T-R03G0204-016, T-R03G0205-024, T-R03G0206-028,
  T-R03G0207-028, T-R03G0208-026 and T-R03G0209-027, plus launch and the premium lock; the 30-minute stress session
  runs on D3 only, at the governor's tier, D3 never updated from iPadOS 26.5. Rejected: per-game copies of the
  scripts. Impact: FR-R03G0210-007 … 010; SC-R03G0210-004, 005.
- Q: Which snapshot example, probes and premium proof does the candidate carry? → A: one schema-1 example
  (`RippleClockworkExperienceCore.schemaOneMigrationExample()`, a schema-1 payload that restores through the
  migration chain to a valid core); frame probes as Helix's: two backdrop corners of the colour class the look
  table's backdrop has (decided at plan from the look table), none on the fallback drawing; the premium lock through
  the shared paths unchanged (`locked-without-entitlement`, `opens-with-entitlement`, the UI test with
  `-uitestEntitlement premium`, an app unit test without it). Rejected: a game-specific lock check (duplicates
  E-15's shared gate). Impact: FR-R03G0210-003, 004, 011; SC-R03G0210-001.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Ripple Clockwork opens inside the one app (Priority: P1) 🎯

A person holding the premium unlock opens Ripple Clockwork from the launcher of a debug build with candidates shown
and plays it exactly as the package tests play it: the ripples and gear rings appear, the dials turn, a level is
solved and the next one opens. Without the unlock it does not open.

**Why this priority**: the integration gate can only verify an experience the app can open.

**Independent Test**: a debug build with `-vcCandidates` and the automation entitlement opens Ripple Clockwork,
reaches a rendered first frame of level rc-001 and solves it with its witness through the control panel; without the
entitlement the paywall is shown instead.

**Acceptance Scenarios**:

1. **Given** a debug build launched with `-vcCandidates` and the entitlement granted, **When** Ripple Clockwork is
   opened, **Then** its first frame is rendered by the GL path (non-blank, probes pass) and the spoken summary names
   level 1 and its dials.
2. **Given** the same build without the entitlement, **When** Ripple Clockwork is chosen, **Then** the paywall
   appears and no frame of the experience is drawn.
3. **Given** a build without `-vcCandidates`, **When** the launcher is listed, **Then** Ripple Clockwork is absent and
   the catalog reports the same available count as before this feature.

### User Story 2 - The verification runner can run Ripple Clockwork's scenarios (Priority: P1)

The X gate's runner opens the candidate by id, runs each scenario of its manifest through the real core and renderer
and compares the digests it reaches with the manifest.

**Why this priority**: it is the X gate's evidence path; without it X-R03-G02 cannot be recorded.

**Independent Test**: the manifest loads, every scenario's entries are declared controls, and replaying the scenarios
on the host reproduces every expected digest; a dry run of the runner lists every scenario for the id.

**Acceptance Scenarios**:

1. **Given** the scenario manifest, **When** it is regenerated from the core, **Then** it is byte-identical to the
   committed file.
2. **Given** each scenario, **When** it is replayed through the core from seed 0, **Then** it reaches its expected
   digest and outcome (`level-solved` for `completion` and `full-playthrough`, a typed refusal for `rejection`).
3. **Given** the runner's dry run for `r03-g02.ripple-clockwork`, **When** it plans, **Then** it finds the
   registration, the manifest and every scenario, and the content audit finds no shortfall.

### User Story 3 - The package is accounted for by hash (Priority: P2)

A reviewer can tell from one file exactly which sources, resources, shaders and fixtures make up the Ripple Clockwork
the app links, and a check fails by name the moment any of them changes without the manifest being renewed.

**Why this priority**: the device campaign must test the same experience the simulator gates verified.

**Independent Test**: the package manifest check passes on the committed tree; changing one byte of a source, adding
a file or deleting one fails with the file's path and the kind of difference.

**Acceptance Scenarios**:

1. **Given** the committed tree, **When** the package manifest check runs, **Then** it passes and reports the file
   count and the curriculum and shader digests.
2. **Given** a source with one changed byte, **When** the check runs, **Then** it fails naming that path `changed`.
3. **Given** a new file in a Ripple Clockwork target directory, **When** the check runs, **Then** it fails naming it
   `unlisted`; a deleted one fails as `missing`.

### User Story 4 - The device campaign knows exactly what to run (Priority: P2)

When the device lab starts after the lock, one checked definition says which rows to run on D1, D2, D3, what the
owner does by hand, what is measured and what passes; every earlier "after the lock" promise of Ripple Clockwork is
covered.

**Why this priority**: device work begins only after ImplementationLock-100, but its definition must not be
improvised.

**Independent Test**: the device-row check passes for `r03-g02.ripple-clockwork`; removing a covered task, a row
field or a scenario, or adding a measured value, fails with a named reason.

**Acceptance Scenarios**:

1. **Given** the device-row definition, **When** it is checked, **Then** every scenario it names exists in the
   manifest and every row has devices, procedure, measurements, pass condition, owner steps and the status "pending
   device campaign".
2. **Given** the six open device tasks of R03-G02-04 … 09, **When** they are compared with the rows, **Then** each is
   covered by at least one row.
3. **Given** the release check, **When** its steps are listed, **Then** it contains `package-manifest-r03-g02` and
   `device-rows-r03-g02`.

### User Story 5 - No device success is claimed (Priority: P3)

Nothing in the repository says Ripple Clockwork ran, performed or was verified on a device.

**Why this priority**: fabricated device evidence is forbidden (CLAUDE.md rule 9; Auto-Creator.md section 6.3).

**Independent Test**: the device-row check rejects any result field, measured value or status other than "pending
device campaign"; the README and the campaign plan say the device rows are pending.

**Acceptance Scenarios**:

1. **Given** a row with a `result` or a measured number, **When** it is checked, **Then** the check fails naming the
   field.
2. **Given** the ledger, **When** this feature is recorded, **Then** DEV1/DEV2/DEV3-R03-G02 stay pending.

### Edge Cases

- The core's snapshot schema changes after the manifest is generated → the manifest's digests change; regeneration is
  a test step, and the package manifest check names the changed files.
- A scenario's entry names a control the core does not declare → the manifest test fails before the runner sees it.
- A selector shift or dial move lands between two witness ticks → scenarios use the witness's own ticks, so a replay
  never depends on frame timing.
- The candidate is opened while its preparation is cancelled → `cancel-prepare` expects no frame after deactivation.
- The premium lock is bypassed through a deep route (automation launch, restore) → the app's entitlement gate tests
  cover the candidate's id too.
- A lifted shared piece changes Harmonic Helix's manifest by one byte → Helix's manifest test fails; the lift is wrong
  and is corrected, never the pinned file.
- A file inside a Ripple Clockwork target is generated by a build (`.build`, DerivedData) → never in the manifest.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0210-001**: The one app's project MUST link the round-three package's Ripple Clockwork Experience, Scene
  and Core products into the app target, with no new target, bundle identifier or scheme.
- **FR-R03G0210-002**: The package MUST expose a public entry point with the catalog id `r03-g02.ripple-clockwork`
  and a factory with the registry's parameter list (id, storage, reduce motion, reduce flashing) returning an
  experience whose presenter adapts the existing scene compiler, lit and geometry drawings, input and guide views to
  the shared experience host.
- **FR-R03G0210-003**: The app's registry MUST list Ripple Clockwork among the candidates (with its scenario manifest,
  a snapshot example for every schema below the current one and opening seed 0) and MUST NOT list it among the
  integrated experiences; the catalog keeps it unavailable.
- **FR-R03G0210-004**: The presenter MUST draw at the core's quality tier, declare frame probes the drawn frame shows,
  speak a summary naming the level, the dials and the outcome, and release every GPU resource at teardown and at a
  memory warning.
- **FR-R03G0210-005**: The scenario manifest MUST contain the nine standard scenarios, `full-playthrough`, `hero`,
  `acceptance-01` … `acceptance-80` (rows R03-G02-S001 … S080) and `fault-01` … `fault-50` (cases F001 … F050),
  each with its seed, its control entries and its expected digests, generated from the core and committed; the GL
  side of each fault case MUST be exercised by presenter simulator tests named after the case.
- **FR-R03G0210-006**: `Catalog/registrations.json` MUST hold Ripple Clockwork's entry: capabilities, four quality
  tiers (`level-0` … `level-3`), a palette taken from the look table, content (curriculum digest and 100 levels), the
  manifest path, no permissions and a summary of at most 300 characters; the catalog build MUST fill the catalog's
  empty fields from it.
- **FR-R03G0210-007**: `docs/apps/ripple-clockwork/package-manifest.json` MUST list the sha256 of every tracked file
  of the Ripple Clockwork target directories and of the scenario manifest, plus the curriculum digest and the seven
  shader pins, sorted by path.
- **FR-R03G0210-008**: The package manifest check MUST recompute the manifest and fail naming every `changed`,
  `missing` or `unlisted` path; it MUST run in the release check and as a part of the game's regression command.
- **FR-R03G0210-009**: `docs/apps/ripple-clockwork/device-rows.json` and `device-campaign.md` MUST define rows RC-D1
  … RC-D8 on D1, D2, D3 in that order (the 30-minute stress session on D3 only), covering the six open device tasks,
  launch and first frame, and the premium lock, each "pending device campaign", with owner steps written as
  owner-only.
- **FR-R03G0210-010**: The device-row check MUST accept `r03-g02.ripple-clockwork` with its rules unchanged, and
  `release_check.py` MUST run it as `device-rows-r03-g02`; the script tests MUST pass the real definition and fail
  each planted defect by name.
- **FR-R03G0210-011**: An app UI test MUST open the candidate with the automation entitlement, reach the first frame
  and solve level rc-001 through the panel; an app unit test MUST show it locked without the entitlement and absent
  without `-vcCandidates`.
- **FR-R03G0210-012**: The game-independent parts of the packaging (the archived acceptance-row and fault-case plan,
  scenario naming and the scenario script's expectation recording, the presenter's host plumbing, the package
  manifest and device-row experience tables) MUST live in the shared packages or shared scripts and be used by both
  games, with Harmonic Helix's scenario manifest, package digests, pins and saves unchanged; no file, test name,
  README line or ledger note MAY claim device success, and README and the testing document MUST describe the
  candidate, the package manifest and the pending device rows.

### Input schema (the candidate's controls, unchanged from R03-G02-08)

| Control | Values | Notes |
|---|---|---|
| `dial.turn` | dial 0 … 2, amount −63 … 63 (0 refused) | one turn of one dial |
| `dial.set` | dial 0 … 2, step 0 … 63 (beyond the dial's own refused) | jump to a step |
| `selector.shift` | selector 0 … 1, by −1 … 1 (0 refused) | change a gear's selector |
| `play.undo`, `play.redo`, `play.restart`, `play.commit` | none | the play's history and commit |
| `level.open` | level 1 … 100 (a locked level refused) | open a level |
| `hint.next` | none | the next hint rung |
| `watch.start` | level 1 … 100 | watch a kept solution |
| `watch.step`, `watch.stop` | none | |
| `settings.tutorial` | 0 off, 1 on | |
| `settings.clues` | 0 system, 1 on, 2 off | |

### Nonfunctional guardrails

- Shaders compile during preparation, never on the first interactive frame (E-01).
- Tier changes never change the digest (E-13); teardown leaves zero live GL objects (E-09).
- No network symbol, no purchase call and no ad or tracking code in the experience (E-14, E-15).
- Each test run under 540 s; host tests short; no wall-clock assertion on CI.
- No new or changed shader: the candidate draws with the seven pinned GLSL ES 3.00 programs of R03-G02-05/09 (their
  digests in the package manifest); a pin mismatch fails the package check.
- No random source and no clock in any scenario or digest: scenarios are deterministic control lists from seed 0.
- Originality and licensing: every added file is written in this repository; no third-party code, font, image, sound
  or data is added.
- Evidence types: exact command exit (`run-check` attestations), independent replay (the scenario test replays every
  scenario twice), renderer screenshots (UI test attachment, `hero` still), source hashes (package manifest),
  simulator result bundles; signed device samples only in the device campaign after ImplementationLock-100.

### Impossible states (rejected by construction)

- A candidate that is also integrated, or available in the catalog before X-R03-G02.
- A premium experience drawn without the entitlement.
- A scenario whose expected digest was written by hand rather than reached through the core.
- A device row with a result, a measured value or a status other than "pending device campaign".

### Replay strategy

Every scenario is a list of control entries from seed 0; the expected digest is the core's digest after replaying
them, and the host test replays each one twice and compares. A kept solution replays through `watch.*` as in
R03-G02-08.

### Response to an invalid action

The core refuses it with a typed reason and an unchanged digest (as R03-G02-08 proved); the presenter shows the
refusal text and plays no success cue; the scenario `rejection` pins such refusals.

### UI behavior

The control panel shows the dials and their steps, the selectors, Undo, Redo, Restart, Commit, Hint, the level list,
the guide and Watch; everything is reachable by touch alone and labelled for VoiceOver; text scales without clipping
(E-12).

### Limits

100 levels; 3 dials of 64 steps; 2 selectors; 141 scenarios (manifest under 4 MiB); 8 device rows; one candidate.

### Counterexamples (what must fail)

1. A registration that puts Ripple Clockwork among the integrated experiences → the app unit test fails (not a
   candidate) and the catalog report shows one more available experience.
2. A package manifest left stale after a shader edit → the check fails naming the shader file `changed`.
3. A device row carrying `"result": "pass"` → the device-row check fails naming the field.

### Code-only art acceptance

Screenshots of the candidate are captured from the GL renderer inside the app (the UI test's first-frame attachment
and the runner's `hero` still), never mockups; they are supporting evidence only and never prove a rule.

### Key Entities

- **Candidate registration**: id, core type, snapshot examples, opening seed, scenario manifest, factory.
- **Scenario manifest**: schema, experience, kind, round, controls, scenarios (name, seed, entries, expect).
- **Archived scenario plan** (shared, VisualCoreExperience): the game's id prefix, level prefix and 80 seeds; the
  conditions, fault kinds, names, archived levels, ticks and titles derived from them.
- **Scenario script** (shared, VisualCoreExperience): a core, the step index, the entries with result codes and
  digests, and whether an expectation broke.
- **Package manifest**: schema, experience, files (path, sha256), curriculum digest, shader pins.
- **Device row**: id, title, devices, procedure, measurements, pass, gating, covers, owner_steps, status.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0210-001**: A debug build with candidates shown opens Ripple Clockwork to a first frame and solves level 1;
  the same build without the unlock shows the paywall; a build without candidates lists the same available
  experiences as before.
- **SC-R03G0210-002**: 141 of 141 scenarios reproduce their expected digests twice on the host; the regenerated
  manifest is byte-identical.
- **SC-R03G0210-003**: The candidate's simulator runs on iOS 27.2 and 26.5 pass with zero live GL objects after
  teardown and memory growth under 2 MiB over 12 open/close cycles.
- **SC-R03G0210-004**: The package manifest check passes on the committed tree and fails 3 of 3 planted differences
  (changed, missing, unlisted) by path.
- **SC-R03G0210-005**: The device-row check passes with 8 rows and 11 device scenarios and fails each planted defect
  by name; 6 of 6 open device tasks are covered.
- **SC-R03G0210-006**: The release check and the regression command include the package manifest and device-row
  steps and pass; Harmonic Helix's scenario manifest and package manifest are unchanged by the lift (0 bytes
  differ in the scenario manifest).
- **SC-R03G0210-007**: CI's local mirror passes with the new files.
- **SC-R03G0210-008**: Zero device results exist for R03-G02; DEV1/DEV2/DEV3-R03-G02 stay pending.

## Assumptions

- The shared experience host, entitlement gate, catalog build and verification runner are reused unchanged.
- Harmonic Helix's presenter and scenario builder (R03-G01-10) are the model; their game-independent parts are lifted.
- X-R03-G02 (a later gate) runs the full verification, makes the candidate available and flips the catalog flag.

## Source provenance

`docs/archive/planning/rounds/round3.md` lines 2915–2920 (this feature's prompts) and 2168–3232 (the game); the
canonical overrides of Auto-Creator.md sections 19, 21 and 22.2; ADR-0009.

## Exit gates

R03-G02-10 is recorded only after: the host tests (scenarios, manifest, shared pieces, Harmonic Helix's unchanged
manifest), the app unit and UI tests for the candidate on iOS 27.2, the candidate's package simulator tests on iOS
27.2 and 26.5, the script tests, the release-check steps, the two regression commands, CI's local mirror, the
reference regression and the documentation check pass as `run-check` attestations; Spec Kit converged; the gate
sealed.

## New files (proposals)

- `Packages/ExperiencesRound03/RippleClockwork/Experience/RippleClockworkExperience.swift` (entry point)
- `Packages/ExperiencesRound03/RippleClockwork/Experience/RippleClockworkPresenter.swift` (adapter)
- `Packages/ExperiencesRound03/RippleClockwork/Scene/RippleClockworkScenarios.swift` (manifest builder)
- `Packages/ExperiencesRound03/RippleClockwork/scenario-manifest.json`
- `Packages/ExperiencesRound03/RippleClockwork/SceneTests/RippleClockworkScenarioTests.swift`
- `Packages/ExperiencesRound03/RippleClockwork/ExperienceTests/RippleClockworkPresenterTests.swift`
- `Apps/VisualCore/Tests/UI/RippleClockworkUITests.swift`
- `docs/apps/ripple-clockwork/package-manifest.json`, `device-rows.json`, `device-campaign.md`
- shared: the archived scenario plan and the scenario script in `Packages/VisualCore/Sources/VisualCoreExperience`,
  the hosted view and input host in `Packages/VisualCoreRendering/Sources/VisualCoreUI`, and their tests

## Rejecting this feature as a duplicate

Reject it if Ripple Clockwork is already registered (as candidate or integrated), if a presenter or scenario manifest
for it already exists, or if a package manifest or device-row definition for `r03-g02.ripple-clockwork` exists; in
that case write an audit of the existing pieces instead.
