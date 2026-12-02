# Feature Specification: R03-F02 — GL ES / ANGLE compatibility and renderer API audit (Round 3)

**Feature Branch**: `r03-f02-gl-es-angle-compatibility-and-rende` (spec directory only; work stays on `main`)

**Created**: 2026-12-01

**Status**: Draft

**Ledger gate**: R03-F02 (migration ledger, shared round feature) · FR-R03F02-###, SC-R03F02-###, T-R03F02-###

**Input**: the archived R3-F02 `/speckit-specify` prompt (docs/archive/planning/rounds/round3.md:257) with the canonical
overrides of the invocation.

Canonical overrides:
- **Disposition (Auto-Creator.md section 13, row Rnn-F02):** reuse. The renderer's capability report
  (`RenderCapabilities`, `ShaderPrecision`, the OpenGL ES 3.0 floor check) and the public API check exist since R02-F02
  (feature 202). This feature re-audits them for the families of Round 3 and adds code only where the audit finds a
  gap; a gap is closed in the existing modules, never by a second renderer, a fork or a patch of ANGLE.
- **Superseded source items:** "no IAP" (the one USD 1.99 non-consumable of UA-F08 is the only purchase); the
  prerequisite of a completed earlier device campaign (devices only after ImplementationLock-100); one app target per
  game (one app, ADR-0009).
- **Who the users are:** the engineer who builds the 25 Round 3 games and needs to know, before writing a shader, that
  each GPU feature the game's family relies on is offered by the renderer on both simulator runtimes; the verification
  runner, which must record what the renderer offered; and the owner, who needs the pinned toolchain and the public
  framework to stay compatible for all 100 launch experiences.
- **Device-only items:** the capability values and the probe stills on D1, D2 and D3 are recorded in the device campaign
  after ImplementationLock-100. **Owner-only:** none.
- **Consumers named by the source:** Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago and Color
  Alchemy Spires; the audit covers all 25 Round 3 games, grouped by their four families (Wave mathematics 12, Chromatic
  logic 7, Temporal puzzles 3, Crystal solids 3; source: `docs/catalog/experience-catalog.json`, field `family`).
- **What exists today (read-only audit of 2026-12-01, names verified):**
  - `RenderCapabilities` (VisualCoreRendering) reports the GL, GLSL, renderer, vendor and EGL strings, extensions, the
    maximum texture, viewport and renderbuffer sizes, fragment high and medium float precision and, since R02-F02, the
    optional maximum samples, draw buffers, colour attachments, vertex attributes, vertex and fragment uniform vectors,
    texture image units, varying vectors, vertex float precision, fragment high integer precision, EGL version and
    extensions, missing entry points and the context generation. `floorFindings()` lists every value below its ES 3.0
    minimum.
  - Half-float colour targets are probed per context generation (`FloatRenderSupport`); offscreen targets can carry a
    24-bit depth renderbuffer (R02-F04).
  - The pins: `External/projectm-ios` at `d93edd1`; ANGLE at commit `29d1823` (built by
    `External/projectm-ios/Build/ANGLEFrameworks/ANGLE.json`, deployment target 26.0, Metal backend only); Xcode 27.2
    (27B52); simulator runtimes iOS 27.2 (24B8117) and iOS 26.5 (23F77).
  - The shader library (VisualCoreShaderSource) and its tests compile GLSL ES 3.00 sources on the simulators.

## Clarifications

### Session 2026-12-01

- Q: Does the requirement check become public framework API, or stay test code reading a tracked table? → A: Test code
  in `VisualCoreRenderingTests` that reads the tracked JSON table; no public API (reuse disposition, FR-R03F02-012
  expects no baseline change). Rejected: a public `RendererRequirementCheck` type, which no game needs at run time and
  which would duplicate `floorFindings()`.
- Q: Which existing API draws the probes? → A: `ResourceRegistry.makeRenderTarget(width:height:format:depth:label:)`
  with `TextureFormat.rgba8` or `.rgba16f` and `depth: true`, `RenderState` presets (`opaque3D`, `additive`) through
  `GLState.apply`, and a read-back of the target's pixels; the two-attachment probe uses GL calls through
  `CVisualCoreGL` inside the test, because the framework has no multiple-render-target API yet (the emissive pass is
  R03-F05's). Rejected: adding an MRT API here (out of the reuse scope).
- Q: Where do the probe frames go, given that a simulator test cannot write tracked files? → A: Each frame is attached
  to the test result (`XCTAttachment`, kept in the run's result bundle) and its SHA-256, size and runtime are printed as
  one `PROBE <family> <runtime> <width>x<height> sha256=<hex>` line in the run-check log; the audit document copies
  those lines. Rejected: writing PNG files into the repository from the simulator.
- Q: Where does the pin check run, given that Xcode and the simulator runtimes exist only on this Mac? → A: Locally, as
  gate evidence (`scripts/check_renderer_pins.py`, reading `docs/architecture/renderer-pins-round3.json`); its unit
  test uses fixture values, so CI checks the logic and not the machine. Rejected: a CI step, which would fail on a
  runner without the same Xcode.
- Q: Which families need several draw buffers? → A: The families whose catalog `design` text names emission, glow or
  bloom (decided per game from the catalog, recorded in the table's `games` field) need at least 2 draw buffers and a
  half-float target; every family needs a depth target, additive blending, fragment high precision with at least 23
  bits and a texture size of at least 2048. Rejected: requiring 4 draw buffers, which no Round 3 design names.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Each Round 3 family knows its GPU features are offered (Priority: P1)

An engineer starting a Round 3 game looks up the game's family in one requirement table and sees, for each GPU feature
the family relies on (for example depth-tested ribbons, half-float accumulation targets for interference fields,
additive blending for emission, several draw buffers for the emissive pass, high fragment precision for phase
arithmetic), the minimum it needs and the value both simulator runtimes reported.

**Independent Test**: on both simulator runtimes a test reads the report of a fresh render host and checks every entry
of the requirement table; a failing entry names the family, the feature, the minimum and the reported value.

**Acceptance Scenarios**:
1. **Given** a fresh render host on iOS 27.2 or 26.5, **When** the requirement check runs, **Then** every entry of the
   four families passes or is listed with its family, feature, minimum and reported value.
2. **Given** a requirement the report cannot answer (the value is absent), **Then** the check reports it as unanswered,
   never as passed.

### User Story 2 - The pinned toolchain is the one the audit verified (Priority: P1)

The owner wants proof that the ANGLE commit, the ProjectM reference commit, the Xcode version and the simulator runtimes
are the ones the round was verified with, so a silent change cannot invalidate Round 3.

**Independent Test**: one check compares the pins named in the audit document with the repository and the machine and
fails on any difference, naming the item.

**Acceptance Scenarios**:
1. **Given** the repository at the audit's commit, **When** the pin check runs, **Then** it passes.
2. **Given** a changed submodule commit or ANGLE build pin, **Then** it fails and names the changed item and both
   values.

### User Story 3 - Real GL frames prove the features draw, not only that they are reported (Priority: P1)

For each family, one probe frame is drawn by the real renderer with the features the family needs (depth, half-float
target, additive blending, several draw buffers where used) and saved as evidence, so a feature that is reported but
draws wrongly is caught.

**Independent Test**: on both runtimes the probe draws its frames offscreen and the test checks measurable properties
of the pixels (non-blank, the depth-tested near shape covers the far one, the additive overlap is brighter than either
alone, the half-float target keeps a value above 1.0); the frames are written as files whose hashes go into the
evidence.

**Acceptance Scenarios**:
1. **Given** a render host, **When** a probe runs, **Then** its frame passes each pixel property and is written to the
   evidence folder.
2. **Given** a probe whose feature is not offered (forced in a test), **Then** the probe reports the feature as
   unavailable and does not write a frame passed off as a result.

### User Story 4 - Every shader the round starts from compiles on both runtimes (Priority: P2)

The engineer can trust that every GLSL ES 3.00 source of the shader library, which the Round 3 games will reuse,
compiles and links on both runtimes before any game is written.

**Independent Test**: the shader library's existing compile tests pass on iOS 27.2 and 26.5; the audit lists their
count.

### User Story 5 - The public API stays compatible and the audit is the single record (Priority: P2)

Nothing public is removed or changed; the audit document is the one place that names the Round 3 requirements, the pins
and the evidence, and it states whether the audit found a gap.

**Independent Test**: the API check shows only added lines (or none); the audit document validates against the
repository (pins, counts, evidence files exist).

### Edge Cases

- A value is reported below a family's need but above the ES 3.0 minimum: it is a family finding, recorded and closed
  (a fallback path named in the table, or the requirement lowered with a reason), never silently ignored.
- The simulator offers a feature that a device may not (simulator values are not device values): the table marks each
  entry "simulator-verified" and the device campaign records device values.
- Context loss during a probe: the probe's frame is discarded and the probe runs again once on the next context
  generation; a second loss fails the probe with a message.
- An invalid requirement table (unknown family, unknown feature, negative minimum): the check refuses the table with a
  message before reading any report.
- Accessibility: no user interface is added (developer-facing audit); not applicable, stated.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03F02-001**: A requirement table MUST name, for each of the four Round 3 families, every GPU feature the family
  relies on with its minimum, drawn from the families' `design.geometry`, `design.hero_art` and `design.numeric_risks`
  fields in the catalog.
- **FR-R03F02-002**: A check MUST compare a capability report with the table and return, per entry, passed, failed (with
  minimum and reported value) or unanswered (value absent).
- **FR-R03F02-003**: The check MUST run against a fresh render host on the iOS 27.2 and iOS 26.5 simulators, and every
  entry MUST pass or be closed as in FR-R03F02-011.
- **FR-R03F02-004**: A pin check MUST compare the audit's ANGLE commit, ProjectM submodule commit, Xcode version and
  simulator runtimes with the repository and the machine and name every difference.
- **FR-R03F02-005**: One probe per family MUST draw with the real renderer the features of its table entries and check
  measurable pixel properties (non-blank, depth order, additive brightening, half-float value above 1.0, several draw
  buffers written where the family needs them).
- **FR-R03F02-006**: Each probe frame MUST be written as a file under the evidence folder and its SHA-256 recorded in
  the check's output; frames are code-drawn only (no image assets).
- **FR-R03F02-007**: A probe whose feature is unavailable MUST report it and write no frame.
- **FR-R03F02-008**: The shader library's compile tests MUST pass on both runtimes.
- **FR-R03F02-009**: An invalid requirement table MUST be refused before any report is read.
- **FR-R03F02-010**: The audit document MUST record the pins, the table, the per-runtime results, the probe frames'
  hashes and whether a gap was found, and reference R02-F02 as the prior completion it re-audits.
- **FR-R03F02-011**: A family finding MUST be closed by a named fallback path or a lowered requirement with a reason, in
  the table and the audit; a second renderer, an ANGLE fork or a patch is not an allowed closure.
- **FR-R03F02-012**: Every new public declaration MUST be documented and in the API baseline (none are expected); the
  API check MUST show no removed or changed line; the reference regression MUST pass in two chunks.

### Input schema (the requirement table)

Each entry: `family` (one of the four catalog family names), `feature` (a stable key such as `depthTarget`,
`halfFloatTarget`, `additiveBlend`, `drawBuffers`, `fragmentHighp`, `textureSize`, `samples`), `minimum` (a whole number
≥ 0, or 1 for a boolean feature), `games` (the catalog ids that need it), `fallback` (optional text) and `reason`
(text). Impossible states: an entry with an unknown family or feature, a negative minimum, a duplicate (family, feature)
pair, or a fallback on an entry that passes; each is refused (FR-R03F02-009).

### Key Entities

- **Requirement entry**: family, feature, minimum, games, optional fallback, reason.
- **Check result**: per entry and runtime: passed, failed (minimum, reported) or unanswered.
- **Probe frame**: family, runtime, width, height, pixel properties checked, file path and SHA-256.
- **Pin record**: ANGLE commit, ProjectM commit, Xcode version, runtime builds.

## Success Criteria *(mandatory)*

- **SC-R03F02-001**: On both runtimes, 100% of the requirement table's entries pass or are closed with a named fallback.
- **SC-R03F02-002**: The pin check passes at the audit's commit and fails in each of 4 altered cases (ANGLE commit,
  ProjectM commit, Xcode version, runtime), naming the item.
- **SC-R03F02-003**: every family's probe parts draw on each runtime and pass every pixel property: Wave mathematics,
  Chromatic logic and Temporal puzzles 4 parts each (depth, additive, half-float, two draw buffers), Crystal solids 2
  (depth, additive), so 14 frames per runtime and 28 in all are written with their hashes.
- **SC-R03F02-004**: A forced-unavailable feature gives 1 reported unavailability and 0 frames in its test.
- **SC-R03F02-005**: The shader library's compile tests pass on 2 of 2 runtimes.
- **SC-R03F02-006**: Each of 4 invalid-table cases is refused before a report is read.
- **SC-R03F02-007**: The API check shows 0 removed or changed lines and 0 undocumented declarations; the reference
  regression passes 7 of 7.
- **SC-R03F02-008**: The audit document validates: its pins equal the pin record and it holds exactly 28 `PROBE` lines
  (14 per runtime), checked by `check_renderer_pins.py --audit`.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the probes are deterministic (fixed geometry, fixed clear values, no time input); rerunning a
  probe on the same runtime gives the same pixel properties, and its frame hash is recorded per runtime, not compared
  across runtimes (GPU rasterisation may differ).
- **Invalid action:** a probe asked for an unknown family or a table entry it does not know returns a typed refusal; no
  frame is written.
- **UI behaviour:** none; the audit is developer-facing and changes nothing the player sees.
- **Limits:** probe frames are at most 256 × 256 pixels; the whole check runs in under 60 seconds per runtime; no probe
  allocates more than 16 MiB of GPU memory.

## Counterexamples (real cases the audit must catch)

1. A family needs a half-float accumulation target and the runtime reports `GL_EXT_color_buffer_half_float`, but a frame
   rendered into the target clamps to 1.0: the report alone passes; the probe's "value above 1.0" property fails.
2. The ANGLE build pin is changed while the submodule commit stays the same: the submodule check passes; the pin check
   of the ANGLE build record fails.
3. A family relies on four draw buffers, the report says 8, but a probe that writes two attachments leaves the second
   unwritten because of a missing `drawBuffers` call: the probe's "both attachments written" property fails.

## Rejection as a duplicate

This feature is rejected (closed as reuse without code) if the audit shows that every Round 3 requirement is already
proven by an existing test on both runtimes; then only the audit document, the requirement table and the pin check are
added. It never adds a second capability report, a second floor check or a renderer abstraction.

## Exit gates

Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills; the requirement check,
probes, pin check and shader compile tests pass on both runtimes with run-check evidence; the API check and the
reference regression in two chunks pass; the gate is sealed and recorded.

## Proposed files (not yet built)

- `docs/architecture/renderer-audit-round3.md` — the audit (pins, table, results, probe hashes, gap verdict).
- `docs/architecture/renderer-requirements-round3.json` — the requirement table.
- `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/Round3RendererAuditTests.swift` — the requirement
  check, the probes and the invalid-table cases.
- `scripts/check_renderer_pins.py` and `scripts/tests/test_check_renderer_pins.py` — the pin check and its altered
  cases.

## Assumptions

- The simulator's ANGLE values are not device values; device values come from the device campaign.
- The four families and their games are the catalog's; no family is added or renamed.
- If no gap is found, no public API changes (the API baseline stays the same).
- Source provenance: `docs/archive/planning/rounds/round3.md:257` (specify prompt),
  `docs/catalog/experience-catalog.json` (families, design fields), Auto-Creator.md section 13 (disposition), feature
  202 (R02-F02, the prior completion).
