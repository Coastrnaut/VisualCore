# Data model: R03-G17-01 — Photon Orchard

The lattice has sides (x, y, z), each 1 … 5, and 2 … 64 cells; a cell is a `GridPoint` with 0 ≤ coordinate < side.
Emitters, prisms, fruits and leaves are indexed in stored order. Directions are `LatticeAxis` raw values 0 … 5
(+x, +y, +z, −x, −y, −z); hues are `HueStep` values 0 … 11. All values are integers or booleans.

## PhotonOrchardLevel (schema 1, stored)

| Field | Rule (checked in this order; the code names the first failure) |
|---|---|
| `version` | 1 (`version`) |
| `id` | `CurriculumText.isSlug(id, maxLength: 32)` (`id`) |
| `size` | 3 entries, each 1 … 5, product 2 … 64 (`size`) |
| `emitterCells`, `emitterDirections`, `emitterHues` | 1 … 4 each, one length; directions 0 … 5, hues 0 … 11 (`emitters`) |
| `prismCells`, `prismShifts`, `prismDirections` | 1 … 8 each, one length; shifts 0 … 11, directions 0 … 5 (`prisms`) |
| `pinned` | sorted, distinct prism indices; 1 … 4 prisms not pinned (`pinned`) |
| `fruitCells`, `fruitHues` | 1 … 6 entries each, one length; hues 0 … 11 (`fruits`) |
| `leafCells` | 0 … 16 entries (`leaves`) |
| every cell | 3 entries, inside the lattice; no two objects in one cell (`cells`) |
| `budget` | 1 … 60 (`budget`) |
| (derived) start | the start setting does not solve (`startSolved`) |
| `certifiedImpossible` | boolean; not checked at load (the solver proves it, R03-G17-02) |

The eleven codes are those of FR-R03G1701-003; this table fixes their order (`cells` is checked after every list's
length is known). Decoding refuses bytes that are not the canonical encoding of a valid level (`encoding`,
decode-only; not one of the eleven load codes).

## OrchardSetting

`directions: [Int]`, one raw direction per prism in stored order (pinned prisms keep the level's values). `line` is
its canonical text: the directions joined by `,`.

## OrchardReadout

- `beams`: per emitter its path (the cells entered, in order, ending with the cell where it ends; empty when it leaves
  the lattice at once), its hues (the hue after each prism entered, in order), its final hue and its end
  (`BeamEnd`: `fruit(index)`, `out`, `leaf`, `emitter`, `loop`).
- `fruits`: per fruit its target hue, the arriving hues (in emitter order) and its state (`FruitState`: ripe, dark,
  bruised).
- `prisms`: per prism its direction (`LatticeAxis`), shift and pinned flag.

## OrchardJudgement

`solved`, `unripe(dark: [Int], bruised: [Int], lost: [Int])` (fruit and emitter indices, ascending) or `impossible`.

## PhotonOrchardPlay (not stored here)

The level, the setting, moves spent, outcome (`open`, `failedCommit`, `solved`, `impossible`), the last tick and a
`SnapshotHistory` of (setting, moves). Transitions: an accepted turn steps one prism's direction and spends one move;
restart returns to the level's start with 0 moves; undo and redo move through the history; a commit judges (solved and
impossible end play, failedCommit leaves it open).

## Limits and memory

At most 64 cells, 4 emitters, 8 prisms (4 turnable: 1,296 settings), 6 fruits, 16 leaves and budget 60. One trace
enters at most 576 prisms and walks at most 2,885 cells; a readout holds at most 4 paths of 2,885 cells. The digest
visits at most 1,296 settings.
