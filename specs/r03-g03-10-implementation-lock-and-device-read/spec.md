# Feature Specification: R03-G03-10 — Prism Symphony: Implementation lock and device-ready production packaging

**Feature Branch**: `r03-g03-10-implementation-lock-and-device-read` (spec directory only; work on `main`)

**Created**: 2026-12-04

**Status**: Draft

**Ledger gate**: R03-G03-10 (migration ledger, game feature of experience R03-G03) · FR-R03G0310-###,
SC-R03G0310-###, T-R03G0310-###

**Input**: the archived R03-G03-10 `/speckit-specify` prompt (round3.md line 3980) with the canonical overrides of
the invocation. Product intent: "Combine three color waveforms into a target spatial chord." Feature contract:
"XcodeGen target integration, automation-only signed build, manifests, artifact hashing and no fabricated device
success." Math basis: discrete hue index h in Z_12, edge transfer h_next = (h + δ) mod 12, a secondary glyph code;
solver basis: constraint propagation and backtracking with a uniqueness proof.

Canonical overrides (Auto-Creator.md sections 19 and 21):

- **"Implementation lock" inside a game feature** reads as the experience's integration gate `X-R03-G03` (section
  21.3). This feature makes Prism Symphony ready for that gate; it does not record it.
- **"XcodeGen target integration" (ADR-0009).** No app target, bundle identifier, scheme or store listing. The one
  app's project links Prism Symphony's products of the round-three experience package (already linked for Harmonic
  Helix and Ripple Clockwork) and registers Prism Symphony as a *candidate*: it carries its scenario manifest so the
  verification runner can open it, but it stays unavailable in the catalog and outside the integrated list until
  X-R03-G03's follow-through moves it, exactly as R03-G01-10 and R03-G02-10 did.
- **"Automation-only signed build"** reads as: the one app builds for the simulator with the automation flag and the
  candidate inside; device signing (team, certificate, profile) is an owner-only action and is not touched. The
  device campaign records it as BLOCKED_OWNER_ACTION when it starts.
- **Money.** Premium experience under the shared USD 1.99 non-consumable (tier `premium`, shared purchase controller).
  The experience contains no purchase code and never asks the store; the app's entitlement gate decides whether it
  opens. No advertising, analytics identifiers, subscriptions, consumables or accounts, ever.
- **Identity.** One mechanic: three voices carry hues of Z_12 through glass prisms so every chord junction sounds its
  wanted chord, set by turning and setting prisms. One shader signature: the iridescent glass prism
  (`fragment-prism`) between emissive voice tubes and chord rings, among the five pinned programs. Both are
  R03-G03-01 … 09's and unchanged here.
- **Devices.** No device is contacted, listed or installed. Every device row stays "pending device campaign" until
  after ImplementationLock-100; D3 stays on iPadOS 26.5.
- **Reuse (owner ruling 2026-12-03).** The packaging pieces R03-G02-10 lifted (the archived scenario plan and the
  scenario script in VisualCoreExperience, the hosted view and input host in VisualCoreUI, the package-manifest and
  device-row experience tables) are used unchanged; any further game-independent piece Prism Symphony needs that
  Ripple Clockwork or Harmonic Helix holds as game code is lifted, with both games' scenario manifests, package
  digests, pins and saves byte-identical.
- **Prior completions (traceability, the last two):**
  - R03-G03-08 (pass 2026-12-04): the experience core (`PrismSymphonyExperienceCore`, digest domain
    `r03-g03.prism-symphony.v2`, snapshot schema 2 with a 1 → 2 migration), checked-state restore, kept solutions and
    watching, offline completion and the privacy audit.
  - R03-G03-09 (pass 2026-12-04): the re-solve regression, 21 golden frames and five shader pins, quality tiers
    0 … 3 on the core, the isolated memory run, the 12-checkpoint session transcript and the one regression command
    `scripts/prism_symphony_regression.py`; its package part is added by this feature.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Prism Symphony opens inside the one app (Priority: P1) 🎯

A person holding the premium unlock opens Prism Symphony from the launcher of a debug build with candidates shown and
plays it exactly as the package tests play it: the voice tubes, glass prisms and chord rings appear, a prism turns, a
level is solved and the next one opens. Without the unlock it does not open.

**Why this priority**: the integration gate can only verify an experience the app can open.

**Independent Test**: a debug build with `-vcCandidates` and the automation entitlement opens Prism Symphony,
reaches a rendered first frame of level ps-001 and solves it with its witness through the control panel; without the
entitlement the paywall is shown instead.

**Acceptance Scenarios**:

1. **Given** a debug build launched with `-vcCandidates` and the entitlement granted, **When** Prism Symphony is
   opened, **Then** its first frame is rendered by the GL path (non-blank, probes pass) and the spoken summary names
   level 1, its voices and their hues.
2. **Given** the same build without the entitlement, **When** Prism Symphony is chosen, **Then** the paywall appears
   and no frame of the experience is drawn.
3. **Given** a build without `-vcCandidates`, **When** the launcher is listed, **Then** Prism Symphony is absent and
   the catalog reports the same available count as before this feature.

### User Story 2 - The verification runner can run Prism Symphony's scenarios (Priority: P1)

The X gate's runner opens the candidate by id, runs each scenario of its manifest through the real core and renderer
and compares the digests it reaches with the manifest.

**Why this priority**: it is the X gate's evidence path; without it X-R03-G03 cannot be recorded.

**Independent Test**: the manifest loads, every scenario's entries are declared controls, and replaying the scenarios
on the host reproduces every expected digest; a dry run of the runner lists every scenario for the id.

**Acceptance Scenarios**:

1. **Given** the scenario manifest, **When** it is regenerated from the core, **Then** it is byte-identical to the
   committed file.
2. **Given** each scenario, **When** it is replayed through the core from seed 0, **Then** it reaches its expected
   digest and outcome (`level-solved` for `completion` and `full-playthrough`, a typed refusal for `rejection`).
3. **Given** the runner's dry run for `r03-g03.prism-symphony`, **When** it plans, **Then** it finds the
   registration, the manifest and every scenario, and the content audit finds no shortfall.

### User Story 3 - The package is accounted for by hash (Priority: P2)

A reviewer can tell from one file exactly which sources, resources, shaders and fixtures make up the Prism Symphony
the app links, and a check fails by name the moment any of them changes without the manifest being renewed.

**Why this priority**: the device campaign must test the same experience the simulator gates verified.

**Independent Test**: the package manifest check passes on the committed tree; changing one byte of a source, adding
a file or deleting one fails with the file's path and the kind of difference.

**Acceptance Scenarios**:

1. **Given** the committed tree, **When** the package manifest check runs, **Then** it passes and reports the file
   count and the curriculum and shader digests.
2. **Given** a source with one changed byte, **When** the check runs, **Then** it fails naming that path `changed`.
3. **Given** a new file in a Prism Symphony target directory, **When** the check runs, **Then** it fails naming it
   `unlisted`; a deleted one fails as `missing`.

### User Story 4 - The device campaign knows exactly what to run (Priority: P2)

When the device lab starts after the lock, one checked definition says which rows to run on D1, D2, D3, what the
owner does by hand, what is measured and what passes; every earlier "after the lock" promise of Prism Symphony is
covered.

**Why this priority**: device work begins only after ImplementationLock-100, but its definition must not be
improvised.

**Independent Test**: the device-row check passes for `r03-g03.prism-symphony`; removing a covered task, a row field
or a scenario, or adding a measured value, fails with a named reason.

**Acceptance Scenarios**:

1. **Given** the device-row definition, **When** it is checked, **Then** every scenario it names exists in the
   manifest and every row has devices, procedure, measurements, pass condition, owner steps and the status "pending
   device campaign".
2. **Given** the six open device tasks of R03-G03-04 … 09, **When** they are compared with the rows, **Then** each is
   covered by at least one row.
3. **Given** the release check, **When** its steps are listed, **Then** it contains `package-manifest-r03-g03` and
   `device-rows-r03-g03`.

### User Story 5 - No device success is claimed (Priority: P3)

Nothing in the repository says Prism Symphony ran, performed or was verified on a device.

**Why this priority**: fabricated device evidence is forbidden (CLAUDE.md rule 9; Auto-Creator.md section 6.3).

**Independent Test**: the device-row check rejects any result field, measured value or status other than "pending
device campaign"; the README and the campaign plan say the device rows are pending.

**Acceptance Scenarios**:

1. **Given** a row with a `result` or a measured number, **When** it is checked, **Then** the check fails naming the
   field.
2. **Given** the ledger, **When** this feature is recorded, **Then** DEV1/DEV2/DEV3-R03-G03 stay pending.

### Edge Cases

- The core's snapshot schema changes after the manifest is generated → the manifest's digests change; regeneration is
  a test step, and the package manifest check names the changed files.
- A scenario's entry names a control the core does not declare → the manifest test fails before the runner sees it.
- A prism turn lands between two witness ticks → scenarios use the witness's own ticks, so a replay never depends on
  frame timing.
- A fixed prism is turned → the core refuses it with the lock reason; the `rejection` scenario pins it.
- The candidate is opened while its preparation is cancelled → `cancel-prepare` expects no frame after deactivation.
- The premium lock is bypassed through a deep route (automation launch, restore) → the app's entitlement gate tests
  cover the candidate's id too.
- A shared piece used or lifted here changes Harmonic Helix's or Ripple Clockwork's manifest by one byte → that
  game's manifest test fails; the change is wrong and is corrected, never the pinned file.
- A file inside a Prism Symphony target is generated by a build (`.build`, DerivedData) → never in the manifest.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0310-001**: The one app's project MUST link the round-three package's Prism Symphony Experience, Scene and
  Core products into the app target, with no new target, bundle identifier or scheme.
- **FR-R03G0310-002**: The package MUST expose a public entry point with the catalog id `r03-g03.prism-symphony` and
  a factory with the registry's parameter list (id, storage, reduce motion, reduce flashing) returning an experience
  whose presenter adapts the existing scene compiler, lit and geometry drawings, input and guide views to the shared
  experience host.
- **FR-R03G0310-003**: The app's registry MUST list Prism Symphony among the candidates (with its scenario manifest,
  a snapshot example for every schema below the current one and opening seed 0) and MUST NOT list it among the
  integrated experiences; the catalog keeps it unavailable.
- **FR-R03G0310-004**: The presenter MUST draw at the core's quality tier, declare frame probes the drawn frame shows,
  speak a summary naming the level, the voices and their hues and the outcome, and release every GPU resource at
  teardown and at a memory warning.
- **FR-R03G0310-005**: The scenario manifest MUST contain the nine standard scenarios, `full-playthrough`, `hero`,
  `acceptance-01` … `acceptance-80` (rows R03-G03-S001 … S080) and `fault-01` … `fault-50` (cases F001 … F050),
  each with its seed, its control entries and its expected digests, generated from the core and committed; the GL
  side of each fault case MUST be exercised by presenter simulator tests named after the case.
- **FR-R03G0310-006**: `Catalog/registrations.json` MUST hold Prism Symphony's entry: capabilities, four quality
  tiers (`level-0` … `level-3`), a palette taken from the look table, content (curriculum digest and 100 levels), the
  manifest path, no permissions and a summary of at most 300 characters; the catalog build MUST fill the catalog's
  empty fields from it.
- **FR-R03G0310-007**: `docs/apps/prism-symphony/package-manifest.json` MUST list the sha256 of every tracked file of
  the Prism Symphony target directories and of the scenario manifest, plus the curriculum digest and the five shader
  pins, sorted by path.
- **FR-R03G0310-008**: The package manifest check MUST recompute the manifest and fail naming every `changed`,
  `missing` or `unlisted` path; it MUST run in the release check and as a part of the game's regression command.
- **FR-R03G0310-009**: `docs/apps/prism-symphony/device-rows.json` and `device-campaign.md` MUST define rows PS-D1 …
  PS-D8 on D1, D2, D3 in that order (the 30-minute stress session on D3 only), covering the six open device tasks,
  launch and first frame, and the premium lock, each "pending device campaign", with owner steps written as
  owner-only.
- **FR-R03G0310-010**: The device-row check MUST accept `r03-g03.prism-symphony` with its rules unchanged, and
  `release_check.py` MUST run it as `device-rows-r03-g03`; the script tests MUST pass the real definition and fail
  each planted defect by name.
- **FR-R03G0310-011**: An app UI test MUST open the candidate with the automation entitlement, reach the first frame
  and solve level ps-001 through the panel; an app unit test MUST show it locked without the entitlement and absent
  without `-vcCandidates`.
- **FR-R03G0310-012**: The packaging MUST use the shared scenario plan, scenario script, hosted view, input host and
  script experience tables unchanged (additions only); any game-independent piece it needs that a game still holds as
  game code MUST be lifted into the shared packages or scripts, with Harmonic Helix's and Ripple Clockwork's scenario
  manifests, package digests, pins and saves unchanged; no file, test name, README line or ledger note MAY claim
  device success, and README and the testing document MUST describe the candidate, the package manifest and the
  pending device rows.

### Input schema (the candidate's controls, unchanged from R03-G03-08)

| Control | Values | Notes |
|---|---|---|
| `prism.turn` | prism 0 … 23, by −1 … 1 | one wrapping turn of one adjustable prism |
| `prism.set` | prism 0 … 23, index 0 … 10 | a direct set of a prism's transfer |
| `play.undo`, `play.redo`, `play.restart`, `play.commit` | none | the play's history and commit |
| `level.open` | level 1 … 100 (a locked level refused) | open a level |
| `hint.next` | none | the next hint rung |
| `watch.start` | level 1 … 100 | watch a kept solution |
| `watch.step`, `watch.stop` | none | |
| `settings.tutorial` | 0 off, 1 on | |
| `settings.clues` | 0 system, 1 on, 2 off | |

Values the level does not have (a prism beyond its count, a turn of 0, a fixed prism, an index beyond the prism's
allowed transfers) are refused by the core with a typed reason, as R03-G03-01 … 08 proved.

### Nonfunctional guardrails

- Shaders compile during preparation, never on the first interactive frame (E-01).
- Tier changes never change the digest (E-13); teardown leaves zero live GL objects (E-09).
- No network symbol, no purchase call and no ad or tracking code in the experience (E-14, E-15).
- Each test run under 540 s; host tests short; no wall-clock assertion on CI.
- No new or changed shader: the candidate draws with the five pinned GLSL ES 3.00 programs of R03-G03-05/09 (their
  digests in the package manifest); a pin mismatch fails the package check.
- No random source and no clock in any scenario or digest: scenarios are deterministic control lists from seed 0.
- Originality and licensing: every added file is written in this repository; no third-party code, font, image, sound
  or data is added.
- Evidence types: exact command exit (`run-check` attestations), independent replay (the scenario test replays every
  scenario twice), renderer screenshots (UI test attachment, `hero` still), source hashes (package manifest),
  simulator result bundles; signed device samples only in the device campaign after ImplementationLock-100.

### Impossible states (rejected by construction)

- A candidate that is also integrated, or available in the catalog before X-R03-G03.
- A premium experience drawn without the entitlement.
- A scenario whose expected digest was written by hand rather than reached through the core.
- A device row with a result, a measured value or a status other than "pending device campaign".

### Replay strategy

Every scenario is a list of control entries from seed 0; the expected digest is the core's digest after replaying
them, and the host test replays each one twice and compares. A kept solution replays through `watch.*` as in
R03-G03-08.

### Response to an invalid action

The core refuses it with a typed reason and an unchanged digest (as R03-G03-08 proved); the presenter shows the
refusal text and plays no success cue; the scenario `rejection` pins such refusals.

### UI behavior

The control panel shows the adjustable prisms and their settings, Turn and Set, Undo, Redo, Restart, Commit, Hint,
the level list, the guide and Watch; everything is reachable by touch alone and labelled for VoiceOver; text scales
without clipping (E-12).

### Limits

100 levels; up to 24 adjustable prisms; 3 voices of 12 hues; 141 scenarios (manifest under 4 MiB); 8 device rows;
one candidate.

### Counterexamples (what must fail)

1. A registration that puts Prism Symphony among the integrated experiences → the app unit test fails (not a
   candidate) and the catalog report shows one more available experience.
2. A package manifest left stale after a shader edit → the check fails naming the shader file `changed`.
3. A device row carrying `"result": "pass"` → the device-row check fails naming the field.

### Code-only art acceptance

Screenshots of the candidate are captured from the GL renderer inside the app (the UI test's first-frame attachment
and the runner's `hero` still), never mockups; they are supporting evidence only and never prove a rule.

### Key Entities

- **Candidate registration**: id, core type, snapshot examples, opening seed, scenario manifest, factory.
- **Scenario manifest**: schema, experience, kind, round, controls, scenarios (name, seed, entries, expect).
- **Archived scenario plan** (shared, VisualCoreExperience, used unchanged): the game's id prefix, level prefix and
  80 seeds; the conditions, fault kinds, names, archived levels, ticks and titles derived from them.
- **Scenario script** (shared, VisualCoreExperience, used unchanged): a core, the step index, the entries with
  result codes and digests, and whether an expectation broke.
- **Package manifest**: schema, experience, files (path, sha256), curriculum digest, shader pins.
- **Device row**: id, title, devices, procedure, measurements, pass, gating, covers, owner_steps, status.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0310-001**: A debug build with candidates shown opens Prism Symphony to a first frame and solves level 1;
  the same build without the unlock shows the paywall; a build without candidates lists the same available
  experiences as before.
- **SC-R03G0310-002**: 141 of 141 scenarios reproduce their expected digests twice on the host; the regenerated
  manifest is byte-identical.
- **SC-R03G0310-003**: The candidate's simulator runs on iOS 27.2 and 26.5 pass with zero live GL objects after
  teardown and memory growth under 2 MiB over 12 open/close cycles.
- **SC-R03G0310-004**: The package manifest check passes on the committed tree and fails 3 of 3 planted differences
  (changed, missing, unlisted) by path.
- **SC-R03G0310-005**: The device-row check passes with 8 rows and fails each planted defect by name; 6 of 6 open
  device tasks are covered.
- **SC-R03G0310-006**: The release check and the regression command include the package manifest and device-row
  steps and pass; Harmonic Helix's and Ripple Clockwork's scenario and package manifests are unchanged (0 bytes
  differ).
- **SC-R03G0310-007**: CI's local mirror passes with the new files.
- **SC-R03G0310-008**: Zero device results exist for R03-G03; DEV1/DEV2/DEV3-R03-G03 stay pending.

## Assumptions

- The shared experience host, entitlement gate, catalog build and verification runner are reused unchanged.
- Ripple Clockwork's presenter, scenario builder and schema example (R03-G02-10) are the model.
- X-R03-G03 (a later gate) runs the full verification, makes the candidate available and flips the catalog flag.

## Source provenance

`docs/archive/planning/rounds/round3.md` lines 3975–4010 (this feature's prompts) and 4157–4290 (the game's
acceptance rows and fault cases); the canonical overrides of Auto-Creator.md sections 19, 21 and 22.2; ADR-0009.

## Exit gates

R03-G03-10 is recorded only after: the host tests (scenarios, manifest, shared pieces, Harmonic Helix's and Ripple
Clockwork's unchanged manifests), the app unit and UI tests for the candidate on iOS 27.2, the candidate's package
simulator tests on iOS 27.2 and 26.5, the script tests, the release-check steps, the regression commands, CI's local
mirror, the reference regression and the documentation check pass as `run-check` attestations; Spec Kit converged;
the gate sealed.

## New files (proposals)

- `Packages/ExperiencesRound03/PrismSymphony/Experience/PrismSymphonyExperience.swift` (entry point)
- `Packages/ExperiencesRound03/PrismSymphony/Experience/PrismSymphonyPresenter.swift` (adapter)
- `Packages/ExperiencesRound03/PrismSymphony/Scene/PrismSymphonyScenarios.swift` (manifest builder)
- `Packages/ExperiencesRound03/PrismSymphony/Scene/PrismSymphonySchemaExample.swift` (schema-1 example)
- `Packages/ExperiencesRound03/PrismSymphony/scenario-manifest.json`
- `Packages/ExperiencesRound03/PrismSymphony/SceneTests/PrismSymphonyScenarioTests.swift`
- `Packages/ExperiencesRound03/PrismSymphony/ExperienceTests/PrismSymphonyPresenterTests.swift`,
  `PrismSymphonyFaultTests.swift`
- `Apps/VisualCore/Tests/UI/PrismSymphony/` (the UI test)
- `docs/apps/prism-symphony/package-manifest.json`, `device-rows.json`, `device-campaign.md`

## Rejecting this feature as a duplicate

Reject it if Prism Symphony is already registered (as candidate or integrated), if a presenter or scenario manifest
for it already exists, or if a package manifest or device-row definition for `r03-g03.prism-symphony` exists; in that
case write an audit of the existing pieces instead.
