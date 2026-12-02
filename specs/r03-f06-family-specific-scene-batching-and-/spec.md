# Feature Specification: R03-F06 — Family-specific scene batching and object picking (Round 3)

**Feature Branch**: `r03-f06-family-specific-scene-batching-and-` (spec directory only; work stays on `main`)

**Created**: 2026-12-01

**Status**: Draft

**Ledger gate**: R03-F06 (migration ledger, shared round feature) · FR-R03F06-###, SC-R03F06-###, T-R03F06-###

**Input**: the archived R3-F06 `/speckit-specify` prompt (docs/archive/planning/rounds/round3.md:553) with the
canonical overrides of the invocation.

Canonical overrides:
- **Disposition (Auto-Creator.md section 13, row Rnn-F06): extend.** Family-specific batching and object picking build
  on R02-F09 (feature 209, instancing and point/beam renderer) and R02-F22 (feature 222, spatial controls and analytic
  picking). Nothing is replaced: the renderers, the ray primitives and the handle picker stay as they are.
- **Superseded source items:**
  - "no IAP": the one USD 1.99 non-consumable of UA-F08 is the only purchase.
  - The prerequisite of a completed earlier device campaign: devices are tested only after ImplementationLock-100.
  - One app target per game: there is one app (ADR-0009).
- **Device-only items:** frame time and draw cost of the family budgets on D1–D3 (device campaign). **Owner-only:**
  none.
- **Who the users are:**
  - The engineer writing the 25 Round 3 games. They need one tested way to pick the objects these games show
    (ribbons, tubes, translucent solids, faceted crystals, instanced lattices), and a stated budget per family for how
    many instances and draw calls a scene may use, instead of writing a private picker per game.
  - The player, who taps a thin ribbon or a crystal behind glass and gets the object they meant, the same way on every
    device and every run.
- **Consumers named by the source:** Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago and Color
  Alchemy Spires.
- **Coverage:** all 25 Round 3 games, in four families:

  | Family | Games |
  |---|---|
  | Wave mathematics | 12 |
  | Chromatic logic | 7 |
  | Temporal puzzles | 3 |
  | Crystal solids | 3 |

- **What exists today (read-only audit of 2026-12-01, signatures verified):**
  - **Instanced and batched drawing:**
    - `InstancedMeshRenderer` (one mesh per renderer; `maxInstances = 16_384`; an optional translucent back-to-front
      sort by translation).
    - `BeamRenderer` (`maxBeams = 65_536`; additive or premultiplied blending).
    - `ParticleRenderer` (2D only).
    - `InstancingError` (`tooMany`, `notFinite`, `badWidth`; thrown before any GL call).
    - `InstanceOrder.backToFront(depths:)`.
  - **Meshes and budgets:**
    - `Mesh.merged(_:budget:)` and `MeshBudget`.
    - `MeshBounds`, with `Mesh.bounds`.
    - `ParticleBudget`, the quality-tier share pattern: `[1, 0.6, 0.35, 0.2]`, minimum 100.
    - `ResourceBudget`, which counts GPU memory in bytes.
  - **Picking:**
    - `Ray3` with `intersect(boxMin:boxMax:)`, `intersect(sphereCenter:radius:)`, `intersect(triangle:_:_:)` and
      `nearest(_:)`.
    - `Plane3`.
    - `ScreenProjection.ray(through:viewport:inverseViewProjection:)` and `project(_:viewProjection:viewport:)`.
    - `HandlePicker.pick` (screen-space handles, depth-aware; `maxHandles = 1_024`; `minimumTouchRadius = 22.0`),
      with `HandleDrag`.
    - `SDFMarch`.
    - From R03-F03: `SegmentDistance` (point and segment distances with an error bound and an `uncertain` verdict) and
      `ExactPolytope`. From R03-F04: `PolytopeMeshes` and `HarmonicCurves`.
  - **Not present:**
    - A ray query against a capsule (segment with radius), a tube or ribbon, a convex polytope, a whole `Mesh`, or a
      list of instances.
    - A shared pick result type.
    - A per-family instance or draw-call budget.
    - Splitting a list larger than a renderer's cap.
    - A draw-call count.
  - **Duplication today:** about 20 Round 2 games each carry their own `*Picker` with hand-written ray tests; two of
    them duplicate `Plane3`.
- **Deferred from R03-F05:** the multiple-render-target emission path was deferred to this feature for review. This
  feature records the decision: it stays deferred, because no Round 3 family budget needs it (the glow layer already
  draws selective emission). It is re-examined only if the device campaign shows the glow layer's extra pass costs
  frames.

## Clarifications

### Session 2026-12-01

- Q: What are the per-family budgets, and how do they scale by quality tier? → A: Tier 0 values from each family's
  signature objects — Wave mathematics 4,096 instances / 48 draw calls / 262,144 vertices; Chromatic logic 2,048 / 64 /
  196,608; Temporal puzzles 4,096 / 48 / 196,608; Crystal solids 8,192 / 32 / 262,144. Instances and vertices of tiers
  1–3 are ⌊tier-0 × share⌋ with `ParticleBudget.standard`'s shares 1, 0.6, 0.35, 0.2; draw calls stay the same on every
  tier (a lower tier draws fewer instances, not fewer kinds of object). All 16 entries are written out in
  `docs/architecture/family-budgets-round3.json`, and a test checks the share rule. Rejected: one budget for all
  families (Crystal lattices need four times Chromatic's instances, Chromatic needs twice Crystal's draw calls for
  sorted glass); scaling draw calls (it would drop object kinds on low tiers).
- Q: How are tubes, ribbons and polytopes represented for picking, and what is the reference and tolerance? → A: A tube
  is the union of capsules over consecutive curve samples (exact for round joints); a ribbon is picked against the
  triangles of the existing `Mesh.ribbon` with the same width; a polytope uses its faces' planes converted exactly from
  `ExactPolytope`'s integer half-spaces and slab clipping in `Double`; a mesh is tested triangle by triangle after a
  bounds early-out. References: meshes, ribbons and polytopes against every triangle of the mesh via
  `Ray3.intersect(triangle:)` (for polytopes, the triangles of `PolytopeMeshes.mesh`); capsules against a march along
  the ray with `SegmentDistance` and bisection. Tolerance: the same id, and a distance within 1e-6 × max(1, distance).
  Rejected: a GPU id buffer (read-back, non-deterministic across runtimes); approximating tubes by boxes.
- Q: When does the screen-space fallback for thin objects apply? → A: Only when the ray hits nothing geometrically.
  Then every capsule, tube or ribbon whose projected centre line passes within the touch radius (≥ 22 points) of the
  touch is a candidate, and the nearest in screen distance wins (ties: lower id); the result's kind is
  `screenFallback`. Rejected: comparing a fallback's depth against a geometric hit (two different metrics; a thin
  object behind a solid must not steal the tap).
- Q: What are the query limits? → A: At most 4,096 pickables per query, where each instance of an instance list counts
  as one, and an instance list at most `InstancedMeshRenderer.maxInstances` (16,384); a mesh pickable at most 65,536
  triangles. No spatial index (BVH) at these sizes; the host time is measured and recorded, not asserted on CI.
  Rejected: a BVH (complexity without a measured need at 4,096).
- Q: What are the representative scenes and their frame checks? → A: One fixed scene per family, drawn through the
  existing `InstancedMeshRenderer` at 128 × 128: Wave mathematics — 4 harmonic tubes and 256 instanced marker spheres;
  Chromatic logic — 16 translucent cubes sorted far to near and 12 edge tubes; Temporal puzzles — one solid and 8
  translucent ghost copies; Crystal solids — a 64-instance lattice of a chamfered polytope mesh. Checks: at least 5% of
  pixels covered, and a fixed pixel where a near object overlaps a far one shows the near object's colour; each frame
  gives one `PROBE` line per runtime. Every scene plans within its family's tier-3 budget, so it passes on all four
  tiers. Pick state is never persisted (no snapshot field), so no schema changes.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A tap picks the object the player meant (Priority: P1)

A player taps a thin glowing ribbon (Wave mathematics), an edge tube or a translucent solid (Chromatic logic), a ghost
snapshot (Temporal puzzles), or a crystal facet (Crystal solids). The game receives the nearest object under the finger,
with a stable result when two objects are equally near. A thin object can be hit within the minimum touch target even
when the ray just misses its geometry.

**Independent Test**: a fixed scene of each kind is picked through fixed screen points. Each answer equals an
independent brute-force answer computed in the test (every triangle of the object's mesh, or dense point sampling),
for at least 64 points per family.

**Acceptance Scenarios**:
1. **Given** two objects on the same ray, **When** the player taps, **Then** the nearer one is picked.
2. **Given** two objects at equal distance, **Then** the one with the lower id is picked, on every run.
3. **Given** a ribbon or tube whose screen width is below the 22-point touch target and no geometric hit, **When** the
   tap lands within 22 points of its centre line, **Then** it is picked as a screen fallback.
4. **Given** a tap on empty space, **Then** the result is "nothing", never the nearest object anywhere in the scene.

### User Story 2 - One picker covers every Round 3 object shape (Priority: P1)

The engineer describes the scene's pickable objects once and asks one picker for the hit. The shapes are spheres,
boxes, capsules (a segment with a radius), tubes and ribbons built from sampled curves, convex polytopes, whole meshes,
and lists of mesh instances. The engineer does not write ray mathematics per game.

**Independent Test**: each shape kind has a picking test against a brute-force reference. A list of 64 instances
reports the instance index that was hit.

**Acceptance Scenarios**:
1. **Given** a convex polytope built from R03-F03's exact polytope, **When** a ray enters it, **Then** the entry point
   lies on a face plane within the stated tolerance, and the normal is that face's.
2. **Given** an instance list, **Then** the picked index and point equal those found by transforming the ray into each
   instance's space.

### User Story 3 - Each family has a stated draw budget that its scenes are checked against (Priority: P1)

The engineer looks up the family's budget: the number of instances, draw calls and vertices a scene may use, per
quality tier. A scene description that exceeds the budget is refused with the family, the quantity and both numbers,
before anything is drawn.

**Independent Test**: one representative scene per family (built from the family's signature objects) is planned
against its budget on every quality tier and passes. An enlarged scene is refused with the exceeded quantity.

**Acceptance Scenarios**:
1. **Given** a Chromatic logic scene within budget, **When** it is planned, **Then** the plan lists its draw calls and
   instance counts, and the counts are within the budget.
2. **Given** a scene over the budget on the lowest tier, **Then** it is refused, naming the tier and the quantity.

### User Story 4 - Large and translucent batches are drawn correctly (Priority: P2)

A batch larger than a renderer's cap is split into several draws without losing or repeating an instance. Translucent
instances are drawn far to near by the centre of their bounds, so glass and ghost layers blend in the right order.

**Independent Test**:
- A list of 16,384 × 2 + 5 instances is planned into 3 draws covering every instance exactly once.
- A translucent batch's order equals an independent sort by bounds-centre depth.
- Real GL frames of each family's representative scene are drawn on both simulator runtimes; their pixels show the
  expected coverage (non-blank, near over far), and their hashes are recorded.

### User Story 5 - The audit records reuse and the budgets (Priority: P2)

The engineer reads one audit that names, for each family, the reused renderers and primitives, the new picking shapes
and budget types, the budget numbers, and the MRT decision.

**Independent Test**: the audit names 4 of 4 families, every named file exists, and its budget numbers equal the
tracked budget table.

### Edge Cases

- **Degenerate rays:** a ray with a zero or non-finite direction cannot be built (the existing `Ray3` initialiser
  returns nil). A tap outside the viewport gives no ray and no pick.
- **Ray starting inside an object:** a ray starting inside a solid or capsule reports a hit at distance 0, with the
  ray's reversed direction as the normal. It never reports a negative distance.
- **Grazing hits:** a hit within the tolerance of a polytope's edge or vertex is reported once, at the nearer face.
- **Non-finite input:** a non-finite coordinate, radius or model matrix is refused with a typed error before any test.
  A radius ≤ 0 is refused.
- **Too many pickables:** more than the stated maximum of pickables in one query is refused, not truncated.
- **Empty inputs:** an empty scene picks nothing. An empty batch plans zero draws.
- **Accessibility:** picking does not replace the accessible alternatives of R02-F22 and R03-F08. Every pickable object
  stays reachable without precise touch.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03F06-001**: A shared picker MUST return, for a ray and a list of pickables, the nearest hit (id, distance,
  point, normal) or nothing. Ties in distance within the tolerance go to the lower id.
- **FR-R03F06-002**: Pickables MUST include sphere, box, capsule, tube and ribbon from sampled curves, convex polytope,
  triangle mesh (with a bounds early-out) and instance list (returning the instance index).
- **FR-R03F06-003**: When the ray hits nothing geometrically, a screen-space fallback MUST pick the thin pickable
  (capsule, tube or ribbon) whose projected centre line is nearest the touch within the touch radius (≥ 22 points);
  ties go to the lower id.
- **FR-R03F06-004**: Every picking result MUST equal an independent brute-force reference within the stated tolerance
  on the fixed test scenes.
- **FR-R03F06-005**: A budget table MUST state, for each of the four families and each of the four quality tiers, the
  maximum instances, draw calls and vertices per frame.
- **FR-R03F06-006**: A batch planner MUST turn a scene description into draws:
  - it splits lists larger than the renderer's cap;
  - it orders translucent instances far to near by bounds-centre depth (ties keep submission order);
  - it counts draw calls, instances and vertices;
  - it refuses a plan that exceeds the family budget for the tier.
- **FR-R03F06-007**: Every input MUST be validated before work starts. Invalid inputs are refused with a typed error
  and reason. Invalid means a non-finite value, a radius ≤ 0, an unknown family or tier, too many pickables, fewer than
  2 curve samples, or a polytope with no faces.
- **FR-R03F06-008**: Picking and planning MUST be deterministic and pure CPU code: the same inputs give the same
  outputs on host and simulators, and no GPU read-back is used for picking.
- **FR-R03F06-009**: Real GL frames of one representative scene per family MUST be drawn through the existing
  renderers on both simulator runtimes, attached to the test result, with their hashes printed as `PROBE` lines.
- **FR-R03F06-010**: The audit document MUST map the four families to the reused renderers and primitives and the new
  picking and budget pieces, and MUST record the budgets and the MRT decision.
- **FR-R03F06-011**: Nothing existing MAY be replaced or changed in behaviour. That covers `InstancedMeshRenderer`,
  `BeamRenderer`, `Ray3`, `HandlePicker` and `InstanceOrder`; new code builds on them.
- **FR-R03F06-012**:
  - Every new public declaration MUST be documented with range, tolerance and cost, and be in the API baseline.
  - The API check MUST show only added lines.
  - The reference regression MUST pass in two chunks.

### Input schema (proposals)

- **Pickable:** `id` (a whole number ≥ 0, unique in a query) and one shape:
  - `sphere(center, radius)`
  - `box(min, max)`
  - `capsule(a, b, radius)`
  - `tube(samples, radius)` and `ribbon(samples, width)`, where samples are R02-F08 or R03-F04 curve samples, at
    least 2
  - `polytope(ExactPolytope)` (R03-F03; the faces' integer half-spaces, in the coordinates of `PolytopeMeshes.mesh`)
  - `mesh(Mesh)`
  - `instances(Mesh, models)`
- **Pick query:** the ray, or the screen point, viewport and inverse view-projection; the pickables (at most the
  stated maximum); and the touch radius (at least 22 points).
- **Pick result:** `id`, optional `instance`, `distance` (≥ 0), `point`, `normal`, and `kind` (`geometric` or
  `screenFallback`).
- **Budget entry:** `family`, `tier` (0–3), `maxInstances`, `maxDrawCalls`, `maxVertices`, `reason`.
- **Scene description:** the family budget for one tier (`FamilyBudget`), the view, and draw items. Each draw item is
  a mesh, its instance model matrices and a translucent flag (translucent items blend premultiplied, as the existing
  renderer does).

Impossible states, each refused with a typed error:

- a duplicate id;
- a negative or non-finite distance;
- an instance index outside the list;
- a budget entry with a zero maximum;
- a scene whose family has no budget entry.

### Key Entities

- **Pickable**: id and shape.
- **Pick result**: id, optional instance, distance, point, normal, kind.
- **Family budget**: per family and tier, the maximum instances, draw calls and vertices.
- **Batch plan**: the ordered draws, each naming its draw item and instance indices, plus totals.

## Success Criteria *(mandatory)*

- **SC-R03F06-001**: On the fixed test scenes, 100% of at least 64 pick points per family equal the brute-force
  reference, as the same id and a distance within the stated tolerance.
- **SC-R03F06-002**: Each of the 8 pickable kinds passes its reference test. A 64-instance list returns the correct
  instance index for 100% of the test rays.
- **SC-R03F06-003**: Ties are resolved to the lower id in 100% of a fixed set of at least 8 equal-distance cases.
- **SC-R03F06-004**: Batch splitting:
  - a list of 32,773 instances plans into exactly 3 draws, covering each instance once;
  - translucent order equals the independent sort in 100% of the cases.
- **SC-R03F06-005**: Budgets:
  - the representative scene of each of the 4 families plans within budget on 4 of 4 tiers;
  - each of 4 enlarged scenes (one per family) is refused, naming the quantity.
- **SC-R03F06-006**: Refusals: at least 8 invalid-input cases each throw their typed error.
- **SC-R03F06-007**: 4 family frames per runtime (8 in all) are drawn on iOS 27.2 and 26.5, pass their pixel checks,
  and are recorded with hashes.
- **SC-R03F06-008**:
  - The API check shows only added lines and 0 undocumented declarations.
  - The reference regression passes 7 of 7.
  - The audit names 4 of 4 families, and its budgets equal the table.

## Replay, invalid actions, UI and limits

- **Replay strategy:** picking and planning are pure functions of their inputs, with no time, randomness or GPU state.
  A replayed tap on a replayed scene gives the same pick on every platform. Fixtures are fixed scenes; no random
  generation is used.
- **Invalid action:** an invalid query or scene is refused with a typed error before any work. The game keeps its
  previous selection, and no partial result is returned.
- **UI behaviour:** the feature adds no screen. Games show the picked object with their own highlight, and the
  accessible alternatives stay available.
- **Limits:**
  - at most 4,096 pickables per query (each instance counts as one; 16,384 per instance list; 65,536 triangles per
    mesh);
  - each pick under 1 ms for 256 pickables on the host, measured and not asserted on CI;
  - picking allocates no more than the input size;
  - the frames are at most 256 × 256 pixels.

## Counterexamples (real cases the feature must catch)

1. **Two ribbons crossing.** A tap lands near the crossing of two harmonic ribbons. A centre-distance picker picks the
   ribbon whose centre is nearer the finger, but the ray actually hits the front ribbon. The geometric pick and the
   brute-force reference agree on the front ribbon.
2. **Translucent solids sorted by centre.** Two translucent solids are sorted by translation: a long thin slab behind
   a small cube has the nearer translation and is drawn last, wrongly covering the cube. Sorting by bounds centre fixes
   the order on that fixture. The test shows the translation sort and the bounds sort disagree, and the plan uses the
   bounds sort.
3. **A lattice over the instance cap.** A lattice of 20,000 crystal instances exceeds `InstancedMeshRenderer`'s cap of
   16,384. A plan that does not split throws `tooMany` at draw time. The planner splits it into 2 draws, or refuses it
   at plan time if the tier budget is lower.

## Rejection as a duplicate

This feature is rejected as a duplicate if the audit shows an existing shared picker or budget planner that covers the
Round 3 shapes. Then only the audit and a reuse adapter are added. It never adds a second renderer, a second ray type,
or a GPU pick buffer.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests and the simulator package tests (both runtimes) pass with run-check evidence, and so do the family
  frames.
- The API check and the reference regression in two chunks pass.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreScenes/ScenePicker.swift`: the pickables, the shared picker and the result.
- `Packages/VisualCore/Sources/VisualCoreScenes/BatchPlanner.swift`: the family budgets and the batch planner.
- Tests in `Packages/VisualCore/Tests/VisualCoreScenesTests/ScenePickerTests.swift` and `BatchPlannerTests.swift`.
- `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/FamilyBatchFrameTests.swift`: the family frames.
- `docs/architecture/batching-picking-audit-round3.md` and the budget table
  `docs/architecture/family-budgets-round3.json`.

## Assumptions

- The four families and their games are the catalog's.
- Budget numbers are those of clarification 1, from the families' signature objects. Simulator frames are not
  device performance; device frame time is measured in the device campaign.
- Round 2 games keep their own pickers; migrating them is not in scope.
- Source provenance:
  - `docs/archive/planning/rounds/round3.md:553`: the specify prompt.
  - `docs/catalog/experience-catalog.json`: the families and design fields.
  - Auto-Creator.md section 13: the disposition.
  - Features 209 and 222: the two prior completions.
