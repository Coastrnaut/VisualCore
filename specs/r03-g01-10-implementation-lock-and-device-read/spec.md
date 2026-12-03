# Feature Specification: R03-G01-10 — Harmonic Helix: Implementation lock and device-ready production packaging

**Feature Branch**: `r03-g01-10-implementation-lock-and-device-read` (spec directory only; work on `main`)

**Created**: 2026-12-03

**Status**: Draft

**Ledger gate**: R03-G01-10 (migration ledger, game feature of experience R03-G01) · FR-R03G0110-###,
SC-R03G0110-###, T-R03G0110-###

**Input**: the archived R03-G01-10 `/speckit-specify` prompt (round3.md line 1850) with the canonical overrides of
the invocation. Product intent: "Adjust phase offsets so three spirals touch fixed target rings." Feature contract:
"XcodeGen target integration, automation-only signed build, manifests, artifact hashing and no fabricated device
success." Math basis: u(t) = Σ Aᵢ sin(ωᵢ t + φᵢ) and 3D path sampling with quantized ratios and phases; solver basis:
bounded integer-frequency enumeration and swept-segment collision.

Canonical overrides (Auto-Creator.md sections 19 and 21):

- **"Implementation lock" inside a game feature** reads as the experience's integration gate `X-R03-G01` (section
  21.3). This feature makes Harmonic Helix ready for that gate; it does not record it.
- **"XcodeGen target integration" (ADR-0009).** No app target, bundle identifier, scheme or store listing. The one
  app's project links the round-three experience package and registers Harmonic Helix as a *candidate*: it carries
  its scenario manifest so the verification runner can open it, but it stays unavailable in the catalog and outside
  the integrated list until X-R03-G01's follow-through moves it (the step every round-two game took at its feature 3).
  The earlier specs' sentence "the app links the experience and registers it in the catalog only at its integration
  gate" is read as "makes it available"; this feature records the reading (Clarifications).
- **"Automation-only signed build"** reads as: the one app builds for the simulator with the automation flag and the
  candidate inside; device signing (team, certificate, profile) is an owner-only action and is not touched. The
  device campaign records it as BLOCKED_OWNER_ACTION when it starts.
- **Money.** Premium experience under the shared USD 1.99 non-consumable (tier `premium`, shared purchase controller).
  The experience contains no purchase code and never asks the store; the app's entitlement gate decides whether it
  opens. No advertising, analytics identifiers, subscriptions, consumables or accounts, ever.
- **Devices.** No device is contacted, listed or installed. Every device row stays "pending device campaign" until
  after ImplementationLock-100; D3 stays on iPadOS 26.5.
- **Prior completions (traceability, the last two):**
  - R03-G01-08 (pass 2026-12-03): the experience core (`HarmonicHelixExperienceCore`, digest domain
    `r03-g01.harmonic-helix.v2`, snapshot schema 2), checked-state restore, kept solutions and watching, offline
    completion and the privacy audit.
  - R03-G01-09 (pass 2026-12-03): the five-band re-solve regression, 21 golden frames and four shader pins, quality
    tiers 0 … 3 on the core, the isolated memory run, the session transcript and the one regression command
    `scripts/harmonic_helix_regression.py`.

## Clarifications

### Session 2026-12-03

Answered autonomously under the owner's standing delegation (CLAUDE.md rule 7), safest well-supported option each
time, following the round-two adoption (feature 543, R02-G25-03) and device-row features (310 … 550). Facts checked
(read-only, 2026-12-03): the ledger holds X-R03-G01, DEV1-R03-G01 (D1 iPhone 15), DEV2-R03-G01 (D2 iPad Pro 13-inch
(M5)) and DEV3-R03-G01 (D3 iPad (A16), must stay on iPadOS 26.5), all pending; `Catalog/experiences.json` lists
`r03-g01.harmonic-helix` (premium, puzzle, order 51) with empty palette, capabilities and quality tiers, no content
and `available` false; `Catalog/registrations.json` has no entry for it; the app's `ExperienceRegistry.candidates` is
empty; `project.yml` does not link `Packages/ExperiencesRound03`; the package has a Core, a Scene and an iOS
Experience target with drawing, input, guide and level-list views but no presenter and no public entry point; the
open device tasks of R03-G01-01 … 09 are exactly six (T-R03G0104-016, T-R03G0105-018, T-R03G0106-021,
T-R03G0107-021, T-R03G0108-019, T-R03G0109-021); `scripts/check_device_rows.py` finds covered tasks only under
round-two spec numbering.

- Q: Does this feature link the app, or does X-R03-G01? → A: this feature links the package and registers Harmonic
  Helix as a candidate (unavailable, outside `ExperienceRegistry.all`, shown only by debug builds with
  `-vcCandidates`); the X gate's verification runner needs exactly that, and X-R03-G01's follow-through makes it
  available. Impact: FR-R03G0110-001, 002, 003; SC-R03G0110-001.
- Q: What is the presenter? → A: one main-actor presenter that adapts the existing pieces (the scene compiler and
  lit drawing of R03-G01-04/05, the input view of R03-G01-06, the guide and level-list views of R03-G01-07) to the
  shared experience host: setup, draw at the core's tier, teardown, a spoken state summary, the control panel, the
  pointer path and frame probes. No new rule, look or shader. Impact: FR-R03G0110-002, 004.
- Q: What are the scenarios? → A: the nine standard scenarios (`launch-first-frame`, `input-response`, `completion`,
  `rejection`, `save-restore`, `reset`, `suspend-resume`, `teardown-reentry`, `cancel-prepare`) plus
  `full-playthrough` and `hero` (11), each driven through the core's real controls from seed 0 (level hh-001), with
  the digests it must reach written in the manifest `Packages/ExperiencesRound03/HarmonicHelix/scenario-manifest.json`.
  Amended at plan (2026-12-03, research R3): the X gate's content audit (`scripts/verify_experiences.py`
  `audit_content`) requires at least the planning catalog's 80 `acceptance-*` and 50 `fault-*` scenarios in the
  manifest, so the manifest also carries `acceptance-01` … `acceptance-80` (rows R03-G01-S001 … S080) and `fault-01`
  … `fault-50` (cases F001 … F050): 141 scenarios. Impact: FR-R03G0110-003, 005; SC-R03G0110-002.
- Q: What is hashed? → A: the inputs that make the experience: every source, resource and fixture file of the four
  Harmonic Helix targets, the scenario manifest, the curriculum digest, the four shader pins, the golden-frame set
  and the registration entry, in `docs/apps/harmonic-helix/package-manifest.json` (sha256 per file, sorted). A built
  binary is never hashed (it changes with the toolchain); a check recomputes the manifest and names every file that
  differs, is missing or is new. It complements, and does not duplicate, the whole-app lock manifest of UA-F12
  (`scripts/lock_manifest.py`, source trees at HEAD for ImplementationLock-100); whether it reuses that module's
  hashing is a plan decision. Impact: FR-R03G0110-007, 008; SC-R03G0110-004.
- Q: What do the device rows cover? → A: `docs/apps/harmonic-helix/device-rows.json` (schema 1 of feature 310) and
  `docs/apps/harmonic-helix/device-campaign.md` with rows HH-D1 … HH-D8 covering the six open device tasks plus launch
  and the premium lock; `scripts/check_device_rows.py` learns the round-three spec directories without changing its
  rules; `release_check.py` gains `device-rows-r03-g01`. Impact: FR-R03G0110-009, 010; SC-R03G0110-005.

- Q: How is the premium lock proven? → A: through the shared paths, unchanged: the verification runner's purchase
  scenarios `locked-without-entitlement` (the session refuses with `notEntitled` and builds nothing) and
  `opens-with-entitlement` (it runs), which `ScenarioLaunch` applies to every premium experience, plus the app UI test
  launched with `-uitestEntitlement premium` and an app unit test without it. Rejected: a game-specific lock check
  (would duplicate E-15's shared gate). Impact: FR-R03G0110-011; SC-R03G0110-001.
- Q: Which snapshot examples does the registration carry? → A: one schema-1 example built from the R03-G01-08
  migration chain (`HarmonicHelixExperienceCore.schemaOneExample()`, a new static that encodes a schema-1 payload and
  must restore through the chain to a valid core); the live schema is 2. Rejected: no example (the app's X
  follow-through test requires an example for every schema below the current one). Impact: FR-R03G0110-003.
- Q: How are camera, spin and gesture timing fixed for scenarios and stills? → A: by ticks, never wall-clock: every
  scenario frame and the `hero` still use the spin tick and size of R03-G01-09's golden `hero` key; pointer gestures
  in the UI test are taps on labelled panel buttons (the segmented-picker lesson), not drags with timing. Rejected:
  timed drags (flaky on CI). Impact: FR-R03G0110-005, 011.
- Q: What does D3 get that D1 and D2 do not? → A: the 30-minute stress session of a round-three game runs on D3 only
  (OD-08), at the tier the quality governor chooses, with memory flat and the tier stepping down under serious
  thermal state as the pass condition; D3 is never updated from iPadOS 26.5. Rows HH-D1 … HH-D8 otherwise run on D1,
  D2, D3 in order. Impact: FR-R03G0110-009.
- Q: How is the package manifest hashed? → A: a standard-library script hashes the bytes of the files `git ls-files`
  lists under the four Harmonic Helix target directories plus the scenario manifest (LF text as committed), sorted by
  path, schema 1; it reads the curriculum digest and shader pins from the sources instead of recomputing them.
  Rejected: reusing `scripts/lock_manifest.py` (it records whole source trees at HEAD for the app lock, not per-file
  differences) and hashing built binaries (toolchain-dependent). Impact: FR-R03G0110-007, 008.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Harmonic Helix opens inside the one app (Priority: P1) 🎯

A person holding the premium unlock opens Harmonic Helix from the launcher of a debug build with candidates shown and
plays it exactly as the package tests play it: the braid appears, the dials turn, a level is solved and the next one
opens. Without the unlock it does not open.

**Why this priority**: the integration gate can only verify an experience the app can open.

**Independent Test**: a debug build with `-vcCandidates` and the automation entitlement opens Harmonic Helix, reaches
a rendered first frame of level hh-001, and solves it with its witness through the control panel; without the
entitlement the paywall is shown instead.

**Acceptance Scenarios**:

1. **Given** a debug build launched with `-vcCandidates` and the entitlement granted, **When** Harmonic Helix is
   opened, **Then** its first frame is rendered by the GL path (non-blank, probes pass) and the spoken summary names
   level 1 and its dials.
2. **Given** the same build without the entitlement, **When** Harmonic Helix is chosen, **Then** the paywall appears
   and no frame of the experience is drawn.
3. **Given** a release-style build without `-vcCandidates`, **When** the launcher is listed, **Then** Harmonic Helix
   is absent and the catalog still reports 50 available experiences.

### User Story 2 - The verification runner can run Harmonic Helix's scenarios (Priority: P1)

The X gate's runner opens the candidate by id, runs each scenario of its manifest through the real core and renderer,
and compares the digests it reaches with the manifest.

**Why this priority**: it is the X gate's evidence path; without it X-R03-G01 cannot be recorded.

**Independent Test**: the manifest loads, every scenario's entries are accepted controls, and running the scenarios
on the host reproduces every expected digest; a dry run of the runner lists the 141 scenarios for the id.

**Acceptance Scenarios**:

1. **Given** the scenario manifest, **When** it is regenerated from the core, **Then** it is byte-identical to the
   committed file.
2. **Given** each scenario, **When** it is replayed through the core from seed 0, **Then** it reaches its expected
   digest and outcome (`level-solved` for `completion` and `full-playthrough`, a typed rejection for `rejection`).
3. **Given** the runner's dry run for `r03-g01.harmonic-helix`, **When** it plans, **Then** it finds the registration,
   the manifest and 141 scenarios, and the content audit finds no shortfall.

### User Story 3 - The package is accounted for by hash (Priority: P2)

A reviewer can tell from one file exactly which sources, resources, shaders and fixtures make up the Harmonic Helix
the app links, and a check fails by name the moment any of them changes without the manifest being renewed.

**Why this priority**: the device campaign must test the same experience the simulator gates verified.

**Independent Test**: the package manifest check passes on the committed tree; changing one byte of a source, adding a
file or deleting one fails with the file's path and the kind of difference.

**Acceptance Scenarios**:

1. **Given** the committed tree, **When** the package manifest check runs, **Then** it passes and reports the file
   count and the curriculum and shader digests.
2. **Given** a source with one changed byte, **When** the check runs, **Then** it fails naming that path as
   `changed`.
3. **Given** a new file in a Harmonic Helix target directory, **When** the check runs, **Then** it fails naming it as
   `unlisted`; a deleted one fails as `missing`.

### User Story 4 - The device campaign knows exactly what to run (Priority: P2)

When the device lab starts after the lock, a single checked definition says which rows to run on D1, D2, D3, what the
owner does by hand, what is measured and what passes; every earlier "after the lock" promise of Harmonic Helix is
covered.

**Why this priority**: device work begins only after ImplementationLock-100, but its definition must not be improvised.

**Independent Test**: the device-row check passes for `r03-g01.harmonic-helix`; removing a covered task, a row field
or a scenario, or adding a measured value, fails with a named reason.

**Acceptance Scenarios**:

1. **Given** the device-row definition, **When** it is checked, **Then** every scenario it names exists in the
   manifest and every row has devices, procedure, measurements, pass condition, owner steps and the status "pending
   device campaign".
2. **Given** the six open device tasks of R03-G01-04 … 09, **When** they are compared with the rows, **Then** each is
   covered by at least one row.
3. **Given** the release check, **When** its steps are listed, **Then** it contains `device-rows-r03-g01`.

### User Story 5 - No device success is claimed (Priority: P3)

Nothing in the repository says Harmonic Helix ran, performed or was verified on a device.

**Why this priority**: fabricated device evidence is forbidden (CLAUDE.md rule 9; Auto-Creator.md section 6.3).

**Independent Test**: the device-row check rejects any result field, measured value or status other than "pending
device campaign"; the README and the campaign plan say the device rows are pending.

**Acceptance Scenarios**:

1. **Given** a row with a `result` or a measured number, **When** it is checked, **Then** the check fails naming the
   field.
2. **Given** the ledger, **When** this feature is recorded, **Then** DEV1/DEV2/DEV3-R03-G01 stay pending.

### Edge Cases

- The core's snapshot schema changes after the manifest is generated → the manifest's digests change; regeneration is
  a test step, and the package manifest check names the changed files.
- A scenario's entry names a control the core does not declare → the manifest test fails before the runner sees it.
- The candidate is opened while its preparation is cancelled → `cancel-prepare` expects no frame after deactivation.
- The premium lock is bypassed through a deep route (automation launch, restore) → the app's entitlement gate tests
  cover the candidate's id too.
- A file inside a Harmonic Helix target is generated by a build (`.build`, DerivedData) → never in the manifest; only
  tracked files under the four target directories and the manifest's named extras are hashed.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0110-001**: The one app's project MUST link the round-three experience package's Harmonic Helix
  Experience, Scene and Core products into the app target, with no new target, bundle identifier or scheme.
- **FR-R03G0110-002**: The package MUST expose a public entry point with the catalog id `r03-g01.harmonic-helix` and a
  factory with the registry's parameter list (id, storage, reduce motion, reduce flashing) returning an experience
  whose presenter adapts the existing scene compiler, lit drawing, input, guide and level-list views to the shared
  experience host.
- **FR-R03G0110-003**: The app's registry MUST list Harmonic Helix among the candidates (with its scenario manifest,
  its schema-1 snapshot example and opening seed 0) and MUST NOT list it in the integrated experiences; the catalog
  keeps it unavailable.
- **FR-R03G0110-004**: The presenter MUST draw at the core's quality tier, declare colour-class frame probes the
  drawn frame shows (the backdrop corners; none on the fallback drawing; corrected at converge, T-025: a probe is a
  `FrameColorClass` read at a pixel, so the open level and the solved state are proven by the scenario outcome and
  digests instead), speak a summary naming the level, the dials and the outcome, and release every GPU resource at
  teardown.
- **FR-R03G0110-005**: The scenario manifest MUST contain the nine standard scenarios, `full-playthrough`, `hero`,
  `acceptance-01` … `acceptance-80` (the archived rows' conditions) and `fault-01` … `fault-50` (the archived fault
  cases' logic invariants), each with its seed, its control entries and its expected digests, generated from the
  core and committed; the GL side of each fault case (context loss, surface loss, shader failure, memory warning,
  tier switch, rotation) MUST be exercised by presenter simulator tests named after the case.
- **FR-R03G0110-006**: `Catalog/registrations.json` MUST hold Harmonic Helix's entry: capabilities, four quality tiers
  (`level-0` … `level-3`), a palette taken from the look table, content (curriculum digest and 100 levels), the
  manifest path, no permissions and a summary of at most 300 characters; the catalog build MUST fill the catalog's
  empty fields from it.
- **FR-R03G0110-007**: `docs/apps/harmonic-helix/package-manifest.json` MUST list the sha256 of every tracked file of
  the four Harmonic Helix target directories and of the scenario manifest, plus the curriculum digest and the four
  shader pins, sorted by path.
- **FR-R03G0110-008**: A check MUST recompute the package manifest and fail naming every `changed`, `missing` or
  `unlisted` path; it MUST run in the release check and in the game's regression command.
- **FR-R03G0110-009**: `docs/apps/harmonic-helix/device-rows.json` and `device-campaign.md` MUST define rows HH-D1 …
  HH-D8 on D1, D2, D3 in that order (the 30-minute stress session on D3 only), covering the six open device tasks,
  launch and first frame, and the premium lock, each "pending device campaign", with owner steps written as
  owner-only.
- **FR-R03G0110-010**: `scripts/check_device_rows.py` MUST find covered tasks in round-three spec directories
  (`specs/r03-gNN-0[1-9]-*`) with its rules unchanged, and `release_check.py` MUST run it as `device-rows-r03-g01`;
  the script tests MUST pass the real definition and fail each planted defect by name.
- **FR-R03G0110-011**: An app UI test MUST open the candidate with the automation entitlement, reach the first frame
  and solve level hh-001 through the panel; an app unit test MUST show it locked without the entitlement and absent
  without `-vcCandidates`.
- **FR-R03G0110-012**: No file, test name, README line or ledger note MAY claim device success; README and the testing
  document MUST describe the candidate, the package manifest and the pending device rows.

### Input schema (the candidate's controls, unchanged from R03-G01-08)

| Control | Values | Notes |
|---|---|---|
| `dial.turn` | dial 0 … 5, amount −32 … 32 (0 refused) | one turn of one dial |
| `dial.set` | dial 0 … 5, step 0 … 63 (beyond the dial's own refused) | jump to a step |
| `play.undo`, `play.redo`, `play.restart`, `play.commit` | none | the play's history and commit |
| `level.open` | level 1 … 100 (a locked level refused) | open a level |
| `watch.start`, `watch.step`, `watch.stop` | none | watch a kept solution |
| `settings.tutorial` | 0 off, 1 on | |
| `settings.clues` | 0 system, 1 on, 2 off | |

### Nonfunctional guardrails

- Shaders compile during preparation, never on the first interactive frame (E-01).
- Tier changes never change the digest (E-13); teardown leaves zero live GL objects (E-09).
- No network symbol, no purchase call and no ad or tracking code in the experience (E-14, E-15).
- Each test run under 540 s; host tests short; no wall-clock assertion on CI.
- No new or changed shader: the candidate draws with the four pinned GLSL ES 3.00 programs of R03-G01-05/09 (their
  digests in the package manifest); a pin mismatch fails the package check (checklist CHK010).
- No random source and no clock in any scenario or digest: scenarios are deterministic control lists from seed 0
  (CHK011).
- Originality and licensing: every added file is written in this repository; no third-party code, font, image,
  sound or data is added (CHK018).
- Evidence types: exact command exit (`run-check` attestations), independent replay (the scenario test replays every
  scenario twice), renderer screenshots (UI test attachment, `hero` still), source hashes (package manifest),
  simulator result bundles; signed device samples only in the device campaign after ImplementationLock-100 (CHK026).

### Impossible states (rejected by construction)

- A candidate that is also integrated (in `candidates` and in `all`), or available in the catalog before X-R03-G01.
- A premium experience drawn without the entitlement.
- A scenario whose expected digest was written by hand rather than reached through the core.
- A device row with a result, a measured value or a status other than "pending device campaign".

### Replay strategy

Every scenario is a list of control entries from seed 0; the expected digest is the core's digest after replaying
them, and the host test replays each one twice and compares. A kept solution replays through `watch.*` as in
R03-G01-08.

### Response to an invalid action

The core refuses it with a typed reason and an unchanged digest (as R03-G01-08 proved); the presenter shows the
refusal text and plays no success cue; the scenario `rejection` pins one such refusal (a turn of 0).

### UI behavior

The control panel shows the dials and their steps, Undo, Redo, Restart, Commit, the level list, the guide and Watch;
everything is reachable by touch alone and labelled for VoiceOver; text scales without clipping (E-12).

### Limits

100 levels; 6 dials; 64 steps per dial; 141 scenarios (manifest under 4 MiB); 8 device rows; one candidate.

### Counterexamples (what must fail)

1. A registration that puts Harmonic Helix in `ExperienceRegistry.all` → the app unit test fails (not a candidate),
   and the catalog report shows 51 available.
2. A package manifest left stale after a shader edit → the check fails naming the shader file as `changed`.
3. A device row carrying `"result": "pass"` → the device-row check fails naming the field.

### Code-only art acceptance

Screenshots of the candidate are captured from the GL renderer inside the app (the UI test's first-frame attachment
and the runner's `hero` still), never mockups; they are supporting evidence only and never prove a rule.

### Key Entities

- **Candidate registration**: id, core type, snapshot examples, opening seed, scenario manifest, factory.
- **Scenario manifest**: schema, experience, kind, round, controls, scenarios (name, seed, entries, expect).
- **Package manifest**: schema, experience, files (path, sha256), curriculum digest, shader pins.
- **Device row**: id, title, devices, procedure, measurements, pass, gating, covers, owner_steps, status.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0110-001**: A debug build with candidates shown opens Harmonic Helix to a first frame and solves level 1;
  the same build without the unlock shows the paywall; a build without candidates lists 50 available experiences.
- **SC-R03G0110-002**: 141 of 141 scenarios reproduce their expected digests twice on the host; the regenerated
  manifest is byte-identical.
- **SC-R03G0110-003**: The candidate's simulator runs on iOS 27.2 and 26.5 pass with zero live GL objects after
  teardown and memory growth under 2 MiB over 12 open/close cycles.
- **SC-R03G0110-004**: The package manifest check passes on the committed tree and fails 3 of 3 planted differences
  (changed, missing, unlisted) by path.
- **SC-R03G0110-005**: The device-row check passes with 8 rows and 11 device scenarios (the nine standard ones,
  `full-playthrough` and `hero`) and fails each planted defect by name; 6 of 6 open device tasks are covered.
- **SC-R03G0110-006**: The release check and the regression command include the package manifest and device-row
  steps and pass.
- **SC-R03G0110-007**: CI's local mirror passes with the new files.
- **SC-R03G0110-008**: Zero device results exist for R03-G01; DEV1/DEV2/DEV3-R03-G01 stay pending.

## Assumptions

- The shared experience host, entitlement gate, catalog build and verification runner are reused unchanged.
- The round-two presenter pattern (Starlight Surveyors) is the model for the adapter.
- X-R03-G01 (a later gate) runs the full verification, makes the candidate available and flips the catalog flag.

## Source provenance

`docs/archive/planning/rounds/round3.md` lines 1850–1855 (this feature's prompts) and 1103–2167 (the game); the
canonical overrides of Auto-Creator.md sections 19, 21 and 22.2; ADR-0009.

## Exit gates

R03-G01-10 is recorded only after: the host tests (scenarios, manifest, package manifest), the app unit and UI tests
for the candidate on iOS 27.2, the candidate's package simulator tests on iOS 27.2 and 26.5, the script tests, the
release-check steps, CI's local mirror and the documentation check pass as `run-check` attestations; Spec Kit
converged; the gate sealed.

## New files (proposals)

- `Packages/ExperiencesRound03/HarmonicHelix/Experience/HarmonicHelixExperience.swift` (entry point)
- `Packages/ExperiencesRound03/HarmonicHelix/Experience/HarmonicHelixPresenter.swift` (adapter)
- `Packages/ExperiencesRound03/HarmonicHelix/Scene/HarmonicHelixScenarios.swift` (manifest builder)
- `Packages/ExperiencesRound03/HarmonicHelix/scenario-manifest.json`
- `Packages/ExperiencesRound03/HarmonicHelix/SceneTests/HarmonicHelixScenarioTests.swift`
- `Packages/ExperiencesRound03/HarmonicHelix/ExperienceTests/HarmonicHelixPresenterTests.swift`
- `Apps/VisualCore/Tests/UI/HarmonicHelixUITests.swift`
- `docs/apps/harmonic-helix/package-manifest.json`, `scripts/check_package_manifest.py`
- `docs/apps/harmonic-helix/device-rows.json`, `docs/apps/harmonic-helix/device-campaign.md`

## Rejecting this feature as a duplicate

Reject it if Harmonic Helix is already registered (in `candidates` or `all`), if a presenter or scenario manifest for
it already exists, or if a package manifest or device-row definition for `r03-g01.harmonic-helix` exists; in that case
write an audit of the existing pieces instead.
