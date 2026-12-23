# Data model: R03-G16-01 — Color Vaults

Chambers are indexed 0 … n − 1 (2 ≤ n ≤ 12); chamber 0 is the outer vault and every other chamber's parent is an
earlier chamber. Gate k is the gate into chamber k (1 ≤ k < n). Hues are `HueStep` values 0 … 11. All values are
integers or booleans.

## ColorVaultsLevel (schema 1, stored)

| Field | Rule (checked in this order; the code names the first failure) |
|---|---|
| `version` | 1 (`version`) |
| `id` | `CurriculumText.isSlug(id, maxLength: 32)` (`id`) |
| `parents`, `shifts`, `filterStarts`, `filterWidths`, `targets` | 2 … 12 entries each, all of one length (`chambers`) |
| `parents` | entry 0 is −1; entry k (k ≥ 1) is 0 … k − 1; depth at most 3; at most 3 children per chamber (`nesting`) |
| `source` | 0 … 11 (`source`) |
| `shifts` | each 0 … 11; entry 0 is 0 (`shift`) |
| `filterStarts`, `filterWidths` | starts 0 … 11, widths 0 … 6; both 0 for chamber 0 (`filter`) |
| `pinned` | sorted, distinct chambers 1 … n − 1; 1 … 4 gates not pinned (`pinned`) |
| `targets` | each −1 (none), 0 … 11 (hue) or 12 (dark); entry 0 is −1; at least one not −1 (`targets`) |
| `budget` | 1 … 60 (`budget`) |
| (derived) start | the start setting does not solve (`startSolved`) |
| `certifiedImpossible` | boolean; not checked at load (the solver proves it, R03-G16-02) |

Decoding refuses bytes that are not the canonical encoding of a valid level (`encoding`, decode-only; not one of the
eleven load codes of FR-R03G1601-003).

## VaultSetting

`shifts: [Int]`, one per chamber in stored order (entry 0 is 0; pinned gates keep the level's values). `line` is its
canonical text: the shifts of gates 1 … n − 1 joined by `,`.

## VaultReadout

- `chambers`: per chamber its parent (nil for chamber 0), depth, hue (`HueStep`), glyph (`HueGlyph`), lit flag, target
  (`VaultTarget`: none, hue or dark) and whether the target holds (nil when there is none).
- `gates`: per gate 1 … n − 1 its shift, filter start and width, and pinned flag.
- `clashes`: the clashing wall pairs (both lit, equal hue), lower–higher, sorted.

## VaultJudgement

`solved`, `unmatched(astray: [Int], leaks: [Int], clashes: [[Int]])` (chamber indices sorted; clash pairs as
`[lower, higher]`, sorted) or `impossible`.

## ColorVaultsPlay (not stored here)

The level, the setting, moves spent, outcome (`open`, `failedCommit`, `solved`, `impossible`), the last tick and a
`SnapshotHistory` of (setting, moves). Transitions: an accepted turn steps one gate and spends one move; restart
returns to the level's start with 0 moves; undo and redo move through the history; a commit judges (solved and
impossible end play, failedCommit leaves it open).

## Limits and memory

At most 12 chambers, depth 3, 3 children each, 4 turnable gates (20,736 settings) and 21 wall pairs (11
parent–child, at most 10 sibling: children split 3, 3, 3, 2); the digest visits at most 4,096 settings.
