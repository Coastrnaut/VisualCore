# Data model: R03-G14-01 — Surface Sonata

Samples are ring positions 0 … 23. All values are integers or booleans.

## SurfaceSonataLevel (schema 1, stored)

| Field | Rule (checked in this order; the code names the first failure) |
|---|---|
| `version` | 1 (`version`) |
| `id` | `CurriculumText.isSlug(id, maxLength: 32)` (`id`) |
| `amplitudes`, `frequencies`, `phases` | 1 … 4 patches; the three lists of equal length (`patches`) |
| `amplitudes` | each 1 … 4 (`amplitude`) |
| `frequencies` | each 1 … 4 (`frequency`) |
| `phases` | each 0 … 11 (`phase`) |
| `pinned` | sorted, distinct patch indices; 1 … 3 patches not pinned (`pinned`) |
| `beads` | 1 … 4, distinct, each 0 … 23, in any order (stored order is bead order) (`beads`) |
| `cradleStarts`, `cradleLengths` | one each per bead; start 0 … 23, length 1 … 6 (`cradle`) |
| `budget` | 1 … 60 (`budget`) |
| (derived) start | the start setting does not solve (`startSolved`) |
| `certifiedImpossible` | boolean; not checked at load (the solver proves it, R03-G14-02) |

Decoding refuses bytes that are not the canonical encoding of a valid level (`encoding`, decode-only). Cradle b covers
the samples cradleStarts[b] + i (wrapped) for i in 0 ..< cradleLengths[b]; it may wrap past 23.

## SonataSetting

`frequencies: [Int]` and `phases: [Int]`, one each per patch in stored order (pinned patches keep the level's values).
`line` is its canonical text: `f<k>=<f>,p<k>=<φ>` pairs joined by `;` in patch order.

## SonataReadout

`heights` (24 integers); `patches` (amplitude, frequency, phase, pinned); `beads` (start, path, rest, cradle start and
length, teeters, inCradle, colliding).

## SonataJudgement

`solved`, `unsettled(teetering: [Int], outside: [Int], colliding: [Int])` (bead indices, each sorted) or `impossible`.

## SurfaceSonataPlay (not stored here)

The level, the setting, moves spent, outcome (`open`, `failedCommit`, `solved`, `impossible`), the last tick and a
`SnapshotHistory` of (setting, moves). Transitions: an accepted turn changes one dial and spends one move; restart
returns to the level's start with 0 moves; undo and redo move through the history; a commit judges (solved and
impossible end play, failedCommit leaves it open).

## Limits and memory

At most 4 patches, 4 beads, 24 samples; a path has at most 24 entries; the digest visits at most 4,096 settings.
