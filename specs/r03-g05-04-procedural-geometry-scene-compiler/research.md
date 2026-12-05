# Research: R03-G05-04 — Color Alchemy Spires: procedural geometry scene compiler

## §0 — What exists and is reused

| Need | Shared piece (never copied) |
|---|---|
| Faceted solids, flat prisms | `Mesh.revolution(profile:segments:)`, `Mesh.extrusion(outline:depth:caps:)` |
| Light tubes, emitters | `Mesh.tube(path:radius:sides:caps:closed:)`, `Mesh.sphere(centre:radius:segments:)` |
| One part from several shapes | `Mesh.merged`, `Mesh.translated` / axis maps of `MeshPlacement` |
| Closure and digest | `Mesh.validate(requireClosed:)`, `Mesh.digest` |
| Budgets and draw plans | `FamilyBudget.round3(.chromaticLogic, tier:)`, `BatchPlanner.plan` |
| Camera | `SphereFraming.authoredCamera(centre:radius:)` |
| GPU drawing | `PartMeshDrawing` (VisualCoreRendering), `MeshRenderer`, `DepthMeshPass` |
| Stills | `RenderHost.renderOffscreen`, `StillImage`, `StillImageEncoder`, `ProjectedCoverage` |
| Truth | `ColorAlchemySpiresField.trace`, `ColorAlchemySpiresField.trayLeft`, `SpireCurriculum.load()` |

Lifted by this feature (D8): `MeshError.summary`, `BatchPlanError.summary`, `MeshReport.firstLine`,
`MeshBounds.sphere(enclosing:)` and `Mesh.laidFlat()`.

## D1 — World mapping and slots

- **Decision:** spec clarification 1. Cell (r, c) at x = c − (C − 1) ÷ 2, z = r − (R − 1) ÷ 2; plinth top y = 0.10;
  disc slot i spans 0.12 + 0.20 i … 0.28 + 0.20 i; beams of height i at y = 0.20 + 0.20 i.
- **Rationale:** one fixed scale for every level; slots separated by 0.04 so the weld rule (plan) holds and each disc
  reads on its own; beams through the slot centre show which discs they meet.
- **Alternatives:** a scale per board (rejected, clarification 1); beams above the discs (would hide which height a
  beam reads).

## D2 — Cell meshes

- **Polygon:** `polygon(n, r)` = n points (r cos θ_j, r sin θ_j) with θ_j = π/2 + 2π j ÷ n, counter-clockwise. After
  the flat map (a, b, c) → (a, c, −b) (determinant +1), vertex 0 points to world −z (north).
- **Disc** (kind k, slot i): `extrusion(polygon(k + 3, 0.34 − 0.04 i), depth: 0.16, caps: true)`, flat-mapped, then
  translated to (x, 0.20 + 0.20 i, z) (its centre).
- **Base:** the 8-point cut square (±0.42 with corners cut 0.08: (0.34, 0.42), (−0.34, 0.42), (−0.42, 0.34),
  (−0.42, −0.34), (−0.34, −0.42), (0.34, −0.42), (0.42, −0.34), (0.42, 0.34)), extruded 0.10, flat-mapped,
  centred at y = 0.05.
- **Plinth part:** base, then the discs bottom first, merged. **Rock part:** `revolution` of (0, 0) → (0.40, 0) →
  (0.42, 0.10) → (0.30, 0.26) → (0, 0.34) at the cell. **Fixed part:** base, discs, and the tip `revolution` of
  (0, 0) → (0.18, 0) → (0, 0.30) whose base stands 0.02 above the top of its top disc (the weld rule).
- **Rationale:** the side count k + 3 is the glyph (counterexample 2); the taper keeps lower discs visible from above.
- **Alternatives:** `bevelledBox` base (closed only after welding, clarification 2); one prism per stack
  (counterexample 3).

## D3 — Beams and hues

- **Decision:** clarification 3. Path: P_0 = first centre − 0.75 · d, the n cell centres, P_{n+1} = last centre +
  0.75 · d, with d = +x for rows and +z for columns, all at y = 0.20 + 0.20 h. Part: `tube(path, radius: 0.045,
  sides: row.tubeSides, caps: true, closed: false)` merged with `sphere(P_0, 0.10)` and `sphere(P_{n+1}, 0.10)`.
  Hues: `[source] + trace(level, stacks:, beam:)` as raw values 0 … 11, n + 1 entries.
- **Rationale:** a disc turns the light at its centre, so segment j between centres j − 1 and j carries the hue after
  cell j − 1; the last segment reaches the receiver with the arrival.
- **Alternatives:** per-edge segments (the turn would appear before the disc); a spline (counterexample 1).

## D4 — Tray

- **Decision:** clarification 4. Slot k at (x_k, ·, z_t) with x_k = (k − (K − 1) ÷ 2) · 0.90 and
  z_t = (R − 1) ÷ 2 + 1.10. Pad: `polygon(k + 3, 0.36)` extruded 0.04, spanning y 0 … 0.04. Disc j (0 … left − 1):
  `polygon(k + 3, 0.28)` extruded 0.05, spanning y 0.06 + 0.07 j … 0.11 + 0.07 j. All merged into one part.
- **Rationale:** the pad keeps an empty kind visible; gaps of 0.02 keep the weld rule.

## D5 — Detail rows and vertex estimate

- **Decision:** (tube sides, revolution segments, sphere segments): tier 0: 12, 12, 6; tier 1: 10, 10, 5; tier 2:
  8, 8, 4; tier 3: 6, 6, 3.
- **Estimate (largest shape, tier 0):** a disc of n sides has 6n vertices (4n walls + 2n caps): a 3-disc plinth with
  8-sided discs about 3 · 48 + 48 (base) = 192; 36 plinths ≈ 6,900; 12 beams of 6 cells (8 path points) ≈ 12 ·
  (8 · 13 + caps + 2 spheres) ≈ 3,500; tray 6 pads + 54 discs ≈ 2,300; total about 12,700, below tier 3's 39,321.
- **Probe (T-R03G0504-002):** before the rows are fixed, a test builds the largest shape with the shared shapes at
  each row and prints `PROBE scene-vertices <row> <count>`; the rows stand if tier 0 is below 39,321 and the counts
  fall strictly from row 0 to row 3. If not, only the tube and sphere columns are lowered, never the glyphs.

## D6 — Digest

- **Decision:** SHA-256 (`StableHash.sha256Hex`) of the UTF-8 text `cas-scene 1\n<tier> <detailTier>\n` followed by one
  line per part: `<kind> <index> <mesh digest>`, and for a beam ` hues <h0>,<h1>,…` before the newline.
- **Rationale:** the same shape as the earlier games plus the hues, which are truth the picture shows.

## D7 — Validation order and errors

- **Decision:** tier (0 … 3) → `.tier(t)`; then stacks: cell count equal to R · C → else `.stacks(cell: -1, reason:
  "count")`; then per cell in order: a rock with a disc → "rock"; a fixed spire whose stack differs from the level's
  → "fixed"; more discs than heights → "height"; a kind outside the tray → "kind"; finally a tray kind the plinths
  draw below zero → `.stacks(cell: -1, reason: "tray")` (implement-log I2). Reason code `r3-g05.scene`.

## D8 — Lifted helpers

- `MeshError.summary`: `.budget(v, i, _)` → "mesh budget exceeded: v vertices, i indices"; `.invalidInput(t)` → t.
- `BatchPlanError.summary`: the five texts of the copies ("invalid budget: …", "no budget for <family> tier <t>",
  "draw item <i>: <reason>", "renderer cap <c>", "tier <t> <quantity> <value> above <limit>").
- `MeshReport.firstLine`: the first line of `description`, or "invalid mesh" when it has none.
- `MeshBounds.sphere(enclosing meshes: [Mesh]) -> (centre: Vec3, radius: Double)`: the midpoint of the joint
  axis-aligned box and the largest distance of any position from it; the origin and 0 when there is no position.
- `Mesh.laidFlat() -> Mesh`: a copy whose positions and normals are mapped (x, y, z) → (x, z, −y) (determinant +1, so
  winding and outward normals are kept); every other field unchanged. Exactly Harmonic Archipelago's crown loop.
- **Adoption:** each copy becomes a one-line forward (`static func describe(_ e: MeshError) -> String { e.summary }`,
  `bounds(parts)` → `MeshBounds.sphere(enclosing: parts.map(\.mesh))`, the crown loop →
  `mesh.laidFlat()`). The adopters' pinned scene digests and refusal tests prove the result unchanged.

## D9 — Test time

- **Decision:** the 800-scene sweep (100 levels × start and target × 4 tiers) builds each level's cache once and
  reuses it; validation and the batch plan run per scene. Estimate at most 800 × ~2 ms ≈ 2 s on the host. Each test
  class must stay under 30 s (measured); a class that does not is split by band.

## D10 — Stills

- **Decision:** cas-001, cas-021, cas-041, cas-061, cas-081 at their target stacks, tier 0, 256 × 256 off screen with
  `SphereFraming.authoredCamera` of the snapshot's bounds; colour roles of clarification 5; coverage with
  `ProjectedCoverage` (≥ 95 % within 1 px, ≤ 2 % stray). PNGs only under `VC_WRITE_STILLS`.

## Implementation log (2026-12-05)

- **I1** (`Mesh.laidFlat()`): positions and normals are mapped in two loops, so a mesh whose counts differ never traps;
  for Harmonic Archipelago's crown (equal counts) the result is the old loop's exactly (host-adopt).
- **I2** (D7): after the per-cell checks the compiler also refuses stacks that draw a tray kind below zero as
  `.stacks(cell: -1, reason: "tray")`; play never yields such stacks, and without the check the tray would have a
  negative disc count. The refusal tests cover it.
- **I3** (cache, data model): plinth and tray parts are keyed by detail row as the data model says, so a fallback to
  another row rebuilds them; their meshes are equal on every row.
- **I4** (edge cases, the probe): the stock rule (tray counts 1 … 9 cover the starting plinth discs) bounds plinth
  discs at 54, so the largest real 6 × 6 board fills 18 plinths and 18 fixed spires 3 high; the probe's 36 full
  plinths over-count and stay a safe upper bound. The spec's edge case was corrected.
