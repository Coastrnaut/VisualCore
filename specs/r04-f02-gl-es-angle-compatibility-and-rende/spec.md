# Feature Specification: R04-F02 — GL ES / ANGLE compatibility and renderer API audit (Round 4)

**Feature Branch**: `r04-f02-gl-es-angle-compatibility-and-rende` (spec directory only; work stays on `main`)

**Created**: 2026-12-01

**Status**: Draft

**Ledger gate**: R04-F02 (migration ledger, shared round feature) · FR-R04F02-###, SC-R04F02-###, T-R04F02-###

**Input**: the archived R4-F02 `/speckit-specify` prompt (docs/archive/planning/rounds/round4.md:258) with the canonical
overrides of the invocation.

Canonical overrides:
- **Disposition (Auto-Creator.md section 13, row Rnn-F02):** reuse. R03-F02 built the audit's tools for Round 3: a
  requirement table (`docs/architecture/renderer-requirements-round3.json`), the test `Round3RendererAuditTests` (table
  check and GL probe frames per runtime) and the pin check `scripts/check_renderer_pins.py` with
  `docs/architecture/renderer-pins-round3.json`. Its verdict was no gap. This feature re-audits for the families of
  Round 4 with its own table. It reuses those tools and adds code only for a Round 4 GPU need they do not cover yet.
  A gap is closed in the existing modules, never by a second renderer, a fork or a patch of ANGLE.
- **Superseded source items:**
  - "no IAP": the one USD 1.99 non-consumable of UA-F08 is the only purchase.
  - The prerequisite of a completed earlier device campaign: devices are tested only after ImplementationLock-100.
  - One app target per game: there is one app (ADR-0009).
- **Who the users are:**
  - The engineer who builds the 25 Round 4 games. Before writing a shader, they need to know that every GPU feature the
    game's family relies on is offered and draws on both simulator runtimes.
  - The verification runner, which records what the renderer offered.
  - The owner, who needs the pinned toolchain and the public framework to stay compatible for all 100 launch
    experiences.
- **Device-only items:** the capability values and probe stills on D1, D2 and D3. They are recorded in the device
  campaign after ImplementationLock-100. **Owner-only:** none.
- **Consumers named by the source:** Icy Polyhedron, Crystal Phase Shift, Diamond Pulse, Octahedral Orchard and Echo
  Harmonics.
- **Coverage:** all 25 Round 4 games, grouped by their 8 families (source: `docs/catalog/experience-catalog.json`,
  field `family`):

  | Family | Games |
  |---|---|
  | Crystal solids | 7 |
  | Temporal puzzles | 5 |
  | Shadow construction | 5 |
  | Chromatic logic | 3 |
  | Wave optics | 2 |
  | Wave mathematics | 1 |
  | Spatial puzzles | 1 |
  | Acoustic geometry | 1 |

  Four families are new in Round 4: Shadow construction, Wave optics, Spatial puzzles and Acoustic geometry.
- **What exists today (read-only audit of 2026-12-01, names verified):**
  - `RenderCapabilities` and `floorFindings()`, as R03-F02 recorded them.
  - Half-float colour targets per context generation (`FloatRenderSupport`).
  - Offscreen targets with an optional 24-bit depth renderbuffer: `GPUObjects`,
    `ResourceRegistry.makeRenderTarget(width:height:format:depth:label:)`.
  - `InstancedMeshRenderer` (instanced drawing, R02).
  - `CVisualCoreGL`, which loads the stencil entry points (`glStencilFunc`, `glStencilOp`, `glStencilMask`,
    `glClearStencil`). No framework target carries a stencil buffer today, and no framework target is a depth texture.
  - The tools of R03-F02 named above.
  - The Round 3 pins: ANGLE `29d1823`, ProjectM `d93edd1`, Xcode 27.2 (27B52), simulator runtimes iOS 27.2
    (24B8117) and iOS 26.5 (23F77). Xcode is now 27.3 (27C47) on this Mac (2026-12-23).
- **Round 4 GPU needs not covered by R03-F02's table** (proposals, from the catalog `design` fields):
  - **Stencil:** Shadow construction names a "CPU-projected analytic soft shadow stencil".
  - **Instanced drawing:** Crystal solids name "instanced lattices"; Acoustic geometry names "instanced line meshes".
  - **Depth texture:** Echoes of Stone (R04-G07) names "temporal shadow maps", which would sample a depth texture.
  - **Transparency:** Crystal solids, Wave optics and Chromatic logic name translucent or transparent layers; this is
    the existing blending, without new GPU features.

## Clarifications

### Session 2026-12-23

- Q: Which Round 4 games need which GPU features beyond R03-F02's six keys? → A: Decided per game from the catalog
  `design` text (scan of 2026-12-23):
  - every family keeps `depthTarget` 1, `additiveBlend` 1, `fragmentHighp` 23 and `textureSize` 2048 for all its games;
  - `halfFloatTarget` 1 and `drawBuffers` 2 for the 11 games whose design names glow, emission or bloom: R04-G01,
    G04, G05, G06, G07, G09, G13, G16, G18, G19 and G23 (six families; not Shadow construction or Wave optics);
  - `stencilBits` 8 for the 5 Shadow construction games R04-G10, G11, G12, G14 and G17;
  - `instancedDraw` 1 for the 7 Crystal solids games and Soundglass Observatory R04-G23 (Acoustic geometry);
  - `depthTexture` 1 for Echoes of Stone R04-G07 alone (Temporal puzzles).

  The table thus holds 48 entries: 32 base entries, 12 glow entries, 1 stencil, 2 instancing and 1 depth-texture.
  Rejected: giving a family's need to all its games (it would demand stencil or two draw buffers from games whose
  design does not use them), and a depth texture for every shadow game (only R04-G07 names shadow maps; the Shadow
  construction games name a CPU-projected stencil).
- Q: Do the stencil, instancing and depth-texture probes use raw GL calls in the test, or a framework change? → A: Raw
  GL calls through `CVisualCoreGL` inside the test, as R03-F02 drew two draw buffers. The entry points are already
  loaded: `vcglRenderbufferStorage` with `GL_DEPTH24_STENCIL8`, `vcglFramebufferRenderbuffer` with
  `GL_DEPTH_STENCIL_ATTACHMENT`, `vcglGetFramebufferAttachmentParameteriv` with
  `GL_FRAMEBUFFER_ATTACHMENT_STENCIL_SIZE` (the reported stencil bits), the `vcglStencil*` calls,
  `vcglVertexAttribDivisor` with `vcglDrawArraysInstanced`, and `vcglTexImage2D` with `GL_DEPTH_COMPONENT24` plus
  `vcglFramebufferTexture2D`. That no framework target carries a stencil buffer or is a depth texture is recorded as a
  framework finding, closed by a named fallback for now: the game feature that first draws it (the Shadow construction
  renderer, R04-G07's renderer) adds the additive framework change with its own API baseline update. Rejected: a
  framework change here, which no Round 4 game has built against yet and which the reuse disposition does not allow
  without a failing test.
- Q: How many probe frames does each runtime produce (SC-R04F02-003)? → A: 32 per runtime, 64 `PROBE` lines in all:
  `depth` and `additive` for each of the 8 families (16); `halfFloat` and `twoDrawBuffers` for the 6 families with a
  glow game (12); `stencil` for Shadow construction (1); `instancing` for Crystal solids and Acoustic geometry (2);
  `depthTexture` for Temporal puzzles (1). Each new probe's pixel properties: stencil, the outside of the masked
  rectangle stays at the clear colour and the inside takes the draw colour; instancing, 4 instances land in 4 distinct
  quadrants; depth texture, a second pass sampling the depth texture reads the nearer of two drawn depths. Rejected:
  one probe set for the whole round (it would not show which family a frame proves).
- Q: Which toolchain does the Round 4 pin record name, given that Xcode changed after Round 3? → A: The installed one,
  read on 2026-12-23: Xcode 27.3 (27C47), runtimes iOS 27.2 (24B8117) and iOS 26.5 (23F77), ANGLE `29d1823` and
  ProjectM `d93edd1` unchanged. The Round 3 record and audit stay as they are (sealed evidence); its check now fails on
  the Xcode item against this machine, which is counterexample 3 observed for real and is recorded in the audit, not
  repaired. Rejected: editing the Round 3 record.
- Q: Is the Round 3 test generalised for Round 4, or does a Round 4 test reuse it? → A: A new
  `Round4RendererAuditTests` reuses the internal static helpers of `Round3RendererAuditTests` (same test target:
  `draw`, `begin`, `resetState`, `withRetry`, the depth, additive, half-float and two-draw-buffer probes, `sha256`,
  `frame`) and adds its own family list, table decoder (round prefix `r04-`, the three new feature keys) and the three
  new probes. Round 3's test file is not changed, so its run stays byte-for-byte the evidence it was. Rejected:
  parameterising the Round 3 test by round (it would change a sealed test). The simulator runs of this feature wait,
  like R03-G10-01 … R03-G25-01, on the owner's Developer Tools step.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Each Round 4 family knows its GPU features are offered (Priority: P1)

An engineer starting a Round 4 game looks up the game's family in one requirement table. For each GPU feature the
family relies on, the table shows the minimum the family needs and the value both simulator runtimes reported. Example
features:

- depth-tested bevelled solids;
- additive blending for glowing edges and caustics;
- half-float targets and several draw buffers for glow;
- a stencil buffer for shadow construction;
- instanced drawing for lattices and ring fields;
- high fragment precision.

**Independent Test**: on both simulator runtimes, a test reads the report of a fresh render host and checks every
entry of the Round 4 table. A failing entry names the family, the feature, the minimum and the reported value.

**Acceptance Scenarios**:
1. **Given** a fresh render host on iOS 27.2 or 26.5, **When** the requirement check runs, **Then** every entry of the
   eight families either passes or is listed with its family, feature, minimum and reported value.
2. **Given** a requirement the report cannot answer (the value is absent), **Then** the check reports it as
   unanswered, never as passed.

### User Story 2 - The pinned toolchain is still the one the audits verified (Priority: P1)

The owner wants proof that the ANGLE commit, the ProjectM commit, the Xcode version and the simulator runtimes are
still the ones Round 3 was verified with. A silent change between rounds must not go unnoticed.

**Independent Test**: the existing pin check runs against a Round 4 pin record and fails on any difference, naming the
item.

**Acceptance Scenarios**:
1. **Given** the repository at the audit's commit, **When** the pin check runs with the Round 4 record, **Then** it
   passes.
2. **Given** a changed pin, **Then** it fails and names the changed item and both values.

### User Story 3 - Real GL frames prove the Round 4 features draw (Priority: P1)

For each family, probe frames are drawn by the real renderer with the features the family needs, so a feature that is
reported but draws wrongly is caught. The new Round 4 parts are stencil, instancing and, if adopted, depth texture.

**Independent Test**: on both runtimes, the probes draw offscreen and the test checks measurable pixel properties:

- non-blank;
- depth order: the near shape covers the far one;
- additive brightening;
- a half-float value above 1.0;
- two attachments written;
- stencil: pixels outside the stencilled mask stay at the clear colour, and pixels inside it are drawn;
- instancing: N instances from one draw call cover N distinct cells.

Each frame's hash is recorded per runtime.

**Acceptance Scenarios**:
1. **Given** a render host, **When** a probe runs, **Then** its frame passes each pixel property and its hash is
   recorded.
2. **Given** a probe whose feature is not offered (forced in a test), **Then** the probe reports the feature as
   unavailable and records no frame as a result.

### User Story 4 - Every shader the round starts from compiles on both runtimes (Priority: P2)

The engineer can trust that every GLSL ES 3.00 source of the shader library compiles and links on both runtimes,
including the Round 3 additions (`vc/surface.glsl`).

**Independent Test**: the shader library's compile tests pass on iOS 27.2 and 26.5; the audit lists their count.

### User Story 5 - The public API stays compatible and the audit is the single record (Priority: P2)

Nothing public is removed or changed. The audit document is the one place that names the Round 4 requirements, the
pins and the evidence, and it states whether the audit found a gap and how each gap was closed.

**Independent Test**: the API check shows only added lines, or none. The audit document validates against the
repository: pins, probe line counts, and the existence of every named file.

### Edge Cases

- **Below the family's need:** a value can be below a family's need but above the ES 3.0 minimum. This is a family
  finding. It is recorded and closed, either by a fallback path named in the table or by lowering the requirement with a
  reason. It is never silently ignored.
- **Feature drawable only through raw GL calls:** a feature the runtime offers may be drawable only through raw GL calls
  in a test, because the framework has no target for it (for example a stencil buffer). This is a framework finding. It
  is closed either by an additive, documented change in the existing module, or by a fallback the games use instead,
  recorded in the table.
- **Simulator values are not device values:** each table entry is marked "simulator-verified"; device values come
  from the device campaign.
- **Context loss during a probe:** the probe's frame is discarded and the probe runs once more on the next context
  generation. A second loss fails the probe with a message.
- **Invalid requirement table:** the check refuses the table with a message before reading any report. Invalid means
  an unknown family, an unknown feature, a negative minimum, a duplicate pair, or a game outside Round 4.
- **Accessibility:** no user interface is added (developer-facing audit), so accessibility does not apply.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R04F02-001**: A Round 4 requirement table MUST name every GPU feature each of the eight families relies on,
  with its minimum. The entries are drawn from the families' `design.geometry`, `design.hero_art` and
  `design.numeric_risks` fields in the catalog, and decided per game.
- **FR-R04F02-002**: The requirement check of R03-F02 MUST accept the Round 4 table: its families, its games
  (`r04-` ids) and its new feature keys. The Round 3 table and test MUST keep passing unchanged.
- **FR-R04F02-003**: The check MUST run against a fresh render host on the iOS 27.2 and iOS 26.5 simulators. Every
  entry MUST pass or be closed as in FR-R04F02-011.
- **FR-R04F02-004**: The existing pin check MUST verify a Round 4 pin record and name every difference.
- **FR-R04F02-005**: Probes MUST draw, with the real renderer, the features of each family's entries and check
  measurable pixel properties, including the new Round 4 parts (stencil mask, instancing, and depth texture if a game
  keeps it).
- **FR-R04F02-006**: Each probe frame MUST be attached to the test result. Its SHA-256 MUST be printed as one `PROBE`
  line in the run log, in R03-F02's format. Frames are drawn by code only, with no image assets.
- **FR-R04F02-007**: A probe whose feature is unavailable MUST report it and record no frame.
- **FR-R04F02-008**: The shader library's compile tests MUST pass on both runtimes.
- **FR-R04F02-009**: An invalid Round 4 table MUST be refused before any report is read.
- **FR-R04F02-010**: The audit document MUST record:
  - the pins, the table, the per-runtime results and the probe hashes;
  - whether a gap was found and how each was closed;
  - R03-F02 and R02-F02 as the prior completions it re-audits.
- **FR-R04F02-011**: A family or framework finding MUST be closed in the table and the audit by one of:
  - a named fallback path;
  - a lowered requirement with a reason;
  - an additive, documented change in the existing module.

  A second renderer, an ANGLE fork or a patch is not an allowed closure.
- **FR-R04F02-012**:
  - Every new public declaration MUST be documented and in the API baseline.
  - The API check MUST show no removed or changed line.
  - The reference regression MUST pass in two chunks.

### Input schema (the Round 4 requirement table)

Same schema as R03-F02. Each entry has these fields:

- `family`: one of the eight Round 4 catalog family names.
- `feature`: a stable key. The R03-F02 keys are `depthTarget`, `additiveBlend`, `halfFloatTarget`, `drawBuffers`,
  `fragmentHighp` and `textureSize`. The proposed Round 4 keys are `stencilBits`, `instancedDraw` and
  `depthTexture`.
- `minimum`: a whole number ≥ 0, or 1 for a boolean feature.
- `games`: the catalog ids that need the feature, all `r04-`.
- `fallback`: optional text.
- `reason`: text.

Impossible states, each refused (FR-R04F02-009):

- an unknown family or feature;
- a negative minimum;
- a duplicate (family, feature) pair;
- a game that is not in Round 4 or not in the entry's family;
- a fallback on an entry that passes.

### Key Entities

- **Requirement entry**: family, feature, minimum, games, optional fallback, reason.
- **Check result**: per entry and runtime: passed, failed (with minimum and reported value) or unanswered.
- **Probe frame**: family, part, runtime, width, height, the pixel properties checked, and its SHA-256.
- **Pin record (Round 4)**: ANGLE commit, ProjectM commit, Xcode version, runtime builds.

## Success Criteria *(mandatory)*

- **SC-R04F02-001**: On both runtimes, 100% of the Round 4 table's 48 entries (8 families) pass or are closed with
  a named fallback.
- **SC-R04F02-002**: The pin check passes with the Round 4 record and fails in each of 4 altered cases (ANGLE commit,
  ProjectM commit, Xcode version, runtime), naming the item.
- **SC-R04F02-003**: Every probe part of every family draws on each runtime and passes its pixel properties: 32 parts
  per runtime (see Clarifications), each with one frame and one `PROBE` line per runtime, 64 lines in all.
- **SC-R04F02-004**: A forced-unavailable feature gives 1 reported unavailability and 0 frames in its test.
- **SC-R04F02-005**: The shader library's compile tests pass on 2 of 2 runtimes.
- **SC-R04F02-006**: Each of at least 5 invalid-table cases is refused before a report is read.
- **SC-R04F02-007**:
  - The API check shows 0 removed or changed lines and 0 undocumented declarations.
  - The reference regression passes 7 of 7.
  - The Round 3 audit test still passes unchanged.
- **SC-R04F02-008**: The audit document validates with `check_renderer_pins.py --audit`: its pins equal the pin record,
  and it holds exactly as many `PROBE` lines as SC-R04F02-003 fixes.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the probes are deterministic: fixed geometry, fixed clear values and no time input. Rerunning a
  probe on the same runtime gives the same pixel properties. A frame's hash is recorded per runtime and not compared
  across runtimes, because GPU rasterisation may differ.
- **Invalid action:** a probe asked for an unknown family or part returns a typed refusal, and no frame is recorded.
- **UI behaviour:** none. The audit is developer-facing and changes nothing the player sees.
- **Limits:**
  - Probe frames are at most 256 × 256 pixels.
  - The whole check runs in under 60 seconds per runtime.
  - No probe allocates more than 16 MiB of GPU memory.
  - The instancing probe draws at most 64 instances.

## Counterexamples (real cases the audit must catch)

1. **Stencil buffer not attached.** A Shadow construction game relies on a stencil mask, and the context reports 8
   stencil bits for the default framebuffer. The offscreen target, though, has no stencil attachment, so the stencil
   test passes everywhere. The report alone passes; the probe's "outside the mask stays at the clear colour" property
   fails.
2. **Divisor not set.** A Crystal solids lattice is drawn with `glDrawArraysInstanced`, but the per-instance offset
   attribute has no divisor set, so every instance lands on the same cell. The "N distinct cells" property fails.
3. **Toolchain change between rounds.** The Xcode or simulator runtime changes between Round 3 and Round 4 while the
   Round 3 pin record stays untouched. The Round 4 pin check against the machine fails and names the item.

## Rejection as a duplicate

This feature is closed as reuse without code if the audit shows that every Round 4 requirement is already proven by
an existing test on both runtimes. Then only the audit document, the Round 4 table, the Round 4 pin record and the
table's acceptance in the existing check are added. It never adds a second capability report, a second floor check, a
second audit test framework or a renderer abstraction.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The requirement check, the probes, the pin check and the shader compile tests pass on both runtimes with run-check
  evidence.
- The API check and the reference regression in two chunks pass.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `docs/architecture/renderer-audit-round4.md`: the audit (pins, table, results, probe hashes, gap verdict).
- `docs/architecture/renderer-requirements-round4.json`: the Round 4 requirement table.
- `docs/architecture/renderer-pins-round4.json`: the Round 4 pin record.
- `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/Round4RendererAuditTests.swift`: the Round 4 check,
  the new probes and the invalid-table cases, reusing R03-F02's helpers. Whether the helpers are shared or extended is
  decided at plan.
- `scripts/renderer_requirements_round4.py` and `scripts/tests/test_renderer_requirements_round4.py`: the table
  generator and its `--check` (plan D1).
- `scripts/check_renderer_pins.py` and its tests: it already takes a record path; it gains only the additive
  `--probes-per-runtime` option (default 14), because its audit check counts Round 3's 14 lines.

## Assumptions

- The simulator's ANGLE values are not device values; device values come from the device campaign.
- The eight families and their games are the catalog's; no family is added or renamed.
- If no gap is found, no public API changes.
- Source provenance:
  - `docs/archive/planning/rounds/round4.md:258`: the specify prompt.
  - `docs/catalog/experience-catalog.json`: the families and design fields.
  - Auto-Creator.md section 13: the disposition.
  - R03-F02 (`specs/r03-f02-gl-es-angle-compatibility-and-rende`) and R02-F02 (feature 202): the prior completions.
