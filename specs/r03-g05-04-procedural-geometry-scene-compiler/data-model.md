# Data model: R03-G05-04 — Color Alchemy Spires scene

All values are pure Swift values (`Sendable`, `Equatable`); nothing is stored.

| Entity | Fields | Rules |
|---|---|---|
| `SpirePartKind` | `plinth`, `rock`, `fixed`, `beam`, `tray` | raw names used in the digest |
| `SpireColorRole` | `plinth`, `rock`, `fixed`, `beam`, `tray` | linear RGBA of spec clarification 5 (drawing only) |
| `SpireScenePart` | `kind`, `index`, `role`, `mesh`, `hues` | index: cell (row-major), beam (level order) or 0 (tray); `hues` empty except for beams, where it has line length + 1 entries 0 … 11 (research D3) |
| `SpireSceneDetail` | `tier`, `tubeSides`, `revolutionSegments`, `sphereSegments` | the 4 rows of research D5; glyph outlines are not in the table (never reduced) |
| `SpireSceneSnapshot` | `levelFingerprint`, `stacks`, `tier`, `detailTier`, `parts`, `vertexCount`, `drawCalls`, `boundsCentre`, `boundsRadius`, `digest` | parts: R · C cells, then B beams, then 1 tray; `detailTier` ≥ `tier`; digest of research D6 |
| `ColorAlchemySpiresSceneError` | `.tier(Int)`, `.stacks(cell: Int, reason: String)`, `.budget(tier: Int, vertices: Int)`, `.mesh(part: String, reason: String)` | reason code `r3-g05.scene`; validation order of research D7 |
| `SpireSceneCache` | the level, per detail row its level parts (rocks, fixed spires, beams, bases), plinth parts per (row, cell, stack), tray parts per (row, trayLeft) | a snapshot equals `compile` for the same inputs; build counters for tests |

State transitions: none. A snapshot is a pure value of (level, stacks, tier); a new stacks value yields a new snapshot.
