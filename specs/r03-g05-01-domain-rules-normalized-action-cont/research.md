# Research: R03-G05-01 — Color Alchemy Spires domain rules

No NEEDS CLARIFICATION remained after the clarification session of 2026-12-04. Each decision below was read against
committed code.

## D1 — The hue ring is reused as it is

- **Decision:** Every hue is a `HueStep`; a disc's turn is `HueStep(wrapping: δ)` and a beam's hue after a cell is
  `hue.adding(turn)`. Hues decode through `HueStep`'s plain-integer coding, which refuses values outside 0 … 11.
  Glyphs and names come from `HueStep.glyph` and `HueStep.name`.
- **Rationale:** The source's state model (h in Z_12, h_next = (h + δ) mod 12, a secondary glyph code) is exactly the
  ring Prism Symphony lifted into `VisualCoreMath/HueRing.swift`. Nothing in it is missing for this game.
- **Alternatives:** a game-local modulo helper (forbidden by FR-R03G0501-004).

## D2 — `CellGrid` in VisualCoreMath, adopted by Colorfall Canyons

- **Decision:** `public struct CellGrid: Sendable, Hashable` with `rows`, `columns` (each ≥ 1, product ≤ 2¹⁶) and
  the operations of the contract. `neighbours(of:)` returns the in-grid 4-neighbours in the order east, south, west,
  north, built exactly as Colorfall Canyons builds them. `pairs` lists, row-major, each cell with its east neighbour
  then its south neighbour.
- **Rationale:** `ColorfallCanyonsLevel.neighbours(of:)` and `ColorfallCanyonsGenerator.Draft.neighbours(of:)` are
  the same nine lines. With the shared type both become forwarders and the order is the same, so every flow, solver,
  generator, golden and regression pin stays equal. Other row-major code in the repository (Digital Zen Garden's
  height fields, Erosion Painter, Nocturne Garden, Crystal Quarry's scene geometry) indexes `Float` or mesh arrays
  without the 4-neighbour rule or uses other orders; it is not the same lines and is not adopted.
- **Alternatives:** a third copy in the game (rejected by the reuse ruling); a generic N-dimensional lattice (more
  than any caller needs).

## D3 — Orientation and order

- **Decision:** Row 0 is the north edge; row beams run west to east (`rowCells`), column beams north to south
  (`columnCells`); pairs are east before south (clarification 1).
- **Rationale:** It is Colorfall Canyons' order, so the shared type serves both games without a flag.

## D4 — Stacks as the puzzle state

- **Decision:** `SpireStacks` holds every cell's stack (rocks empty, fixed spires as stored). The tray left is the
  tray count minus the discs of that kind on plinths. Moves are, per plinth in row-major order, `place(kind)` for each
  kind in kind order, then `lift`.
- **Rationale:** The tray follows from the stacks, so equal boards are equal states; the move list is fixed and has no
  duplicates because transfers are distinct (clarification 2).

## D5 — Judgement digest and trace hash

- **Decision:** The trace hash is the SHA-256 of, for every beam in beam order, the hue index after every cell of its
  line, one byte each. The judgement digest walks every board reachable from the start by puzzle moves, breadth-first
  in move order, and hashes each board's canonical stacks and the canonical text of its judgement; it is nil above
  4,096 boards (clarification 5).
- **Rationale:** It proves the platforms agree with bounded work, in the format of Prism Symphony's and Harmonic
  Archipelago's digests.
