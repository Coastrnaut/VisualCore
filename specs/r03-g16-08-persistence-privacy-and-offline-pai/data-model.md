# Data model: R03-G16-08 — Color Vaults persistence

Figures marked M come from the planning model (`model/run_all.py`, `model/probe.txt`). They are predictions; the tests
measure them again.

## Saved state (`ColorVaultsSave`, payload schema 2)

| Field | Type | Rule |
|---|---|---|
| `level` | text | a catalog id, open under `progress` |
| `play.aided` | boolean | the third hint level was shown in this play |
| `play.lastTick` | integer or null | null only at 0 moves and `open`; else ≥ 0 and ≥ moves − 1 (open) or ≥ moves (judged) |
| `play.moves` | integer | 0 … budget; ≥ distance d; moves − d even |
| `play.outcome` | text | canonical; `open` or what a commit gives at `shifts` |
| `play.shifts` | integers | one per chamber, 0 … 11; chamber 0 is 0; pinned gates at their start |
| `progress` | object | the R03-G16-07 value: `cards`, `last`, `schema` 1, `solved`, `tutorialStep`, `unaided` |
| `kept` | list | `{actions, level, moves}`, strictly ascending by level, each level solved, 1 … 64 actions, replays |
| `settings` | object | `clues` system / on / off; `tutorial` boolean |

Not saved: undo and redo lists, trace, hint ladder level, watching, selection, pending turn, camera, beat, celebration,
quality tier. d is the sum over turnable gates of the shorter way round the ring of 12.

## Values and relations

- `VaultPlayState` ↔ `ColorVaultsPlay`: `state` drops the undo list; `init?(level:restoring:)` checks and starts an
  empty one. `play.state` of a restored play equals the state it was made from.
- `VaultKeptSolution`: at most one per level. A new one replaces the old only with fewer moves.
- `LevelProgress`: the solved and unaided sets, the seen cards and the tutorial step only grow.
- The digest covers, in order: domain, level id, play fingerprint, aided, progress digest, kept solutions. It leaves out
  the tick and the settings.

## State changes

| From | Event | To |
|---|---|---|
| open or failed check | turn, undo, redo, restart | open |
| open or failed check | commit | solved, or a failed check |
| solved | any play action | refused `levelEnded` |
| play | `watch.start` on a kept level | watching a copy; play, hint, guide and level-open requests refused |
| watching | `watch.start` on a kept level | watching a fresh copy of that level; the earlier watching ends |
| watching | `settings.tutorial`, `settings.clues` | accepted; the watching goes on |
| watching | `watch.stop` | the play that was left, unchanged |
| any | save, restore | same digest; undo list, trace, ladder and watching empty |
| schema 1 | migrate | schema 2: same progress, level `last` or cv-001 at its start, defaults, nothing kept |

## The 14 states (M)

"run n" plays the witnesses of levels 1 … n in order: `level.open` [i], the stored turns, `play.commit`. The tick rises
by one with every action, whether a play action or not, starting at 1. Then the listed actions follow.

| # | Name | Build | Shifts | Moves | Tick | Outcome | Bytes |
|---|---|---|---|---|---|---|---|
| 1 | fresh | none | cv-001: 0 0 | 0 | null | `open` | 244 |
| 2 | back-at-start | g1 +1; restart | cv-001: 0 0 | 0 | 2 | `open` | 241 |
| 3 | wrapped-shift | run 1; open 2; g1 +1 | cv-002: 0 0 | 1 | 7 | `open` | 461 |
| 4 | mid-cv-081 | run 80; open 81; first 3 witness turns | cv-081: 0 1 9 9 11 11 3 5 8 | 3 | 663 | `open` | 29,914 |
| 5 | largest-cv-096 | run 95; open 96; first 9 witness turns | cv-096: 0 10 6 9 7 2 6 6 3 4 10 11 | 9 | 876 | `open` | 39,430 |
| 6 | out-of-moves | g1 −1 ×7 | cv-001: 0 5 | 7 | 7 | `open` | 241 |
| 7 | failed-hue | witness 1; g1 +1; commit | cv-001: 0 4 | 4 | 5 | `failedCommit:unmatched:1::` | 263 |
| 8 | failed-leak | run 41; open 42; g1 +1 ×2; commit | cv-042: 0 4 8 1 | 2 | 246 | `failedCommit:unmatched::3:` | 11,034 |
| 9 | failed-hue-and-leak | run 61; open 62; witness; g1 +1; commit | cv-062: 0 6 1 6 11 10 | 9 | 448 | `failedCommit:unmatched:4:5:` | 19,844 |
| 10 | failed-hue-and-clash | run 60; open 61; witness; g1 +1; commit | cv-061: 0 11 11 9 3 | 12 | 438 | `failedCommit:unmatched:1,4::1-2` | 19,256 |
| 11 | solved | run 20; open 21; witness; commit | cv-021: 0 4 6 7 2 | 5 | 113 | `solved` | 5,259 |
| 12 | all-100 | run 100 | cv-100: 0 5 7 4 1 11 9 6 | 16 | 951 | `solved` | 43,331 |
| 13 | aided | `hint.next` ×3 | cv-001: 0 0 | 0 | null | `open` | 243 |
| 14 | guide-facts | run 20; open 21; `guide.card`; `guide.step` [3]; `settings.tutorial` [0]; `settings.clues` [1] | cv-021: 0 9 6 7 2 | 0 | null | `open` | 4,947 |

States 1 and 2 have the same digest: they differ only in the last tick, which the digest leaves out. So 14 states give
13 different state digests and 14 different saves. State 13 is aided. State 14 has the card cv-021 and tutorial step 3.

### Predicted digests (M)

The save column is the SHA-256 of the payload bytes. The state column is the digest of `CoreDriver.digest(domain:)`
with the outer domain `r03-g16.color-vaults`. The tests print both before a pin is written (research R8).

| Name | Save | State |
|---|---|---|
| fresh | `ac36ebaa6dbcb4357e51d3b5fab8ff916db225fd6d50607bf6c773a4b8fafd29` | `06f29747a1a66a105686d30c71fffdbf0acd39ce5d0a4db5f523154f0a335156` |
| back-at-start | `0b58abb517976971cab8142c95a97e5f31ef8e954ad31e92a808ab2593121fa1` | `06f29747a1a66a105686d30c71fffdbf0acd39ce5d0a4db5f523154f0a335156` |
| wrapped-shift | `a8e6ac038a7549a5bba3a16a15fe625edb36973bfa4a9008969756e0ea0274b5` | `0b2f32ad4fe7824eb2dbfce70753ac33ca215e1794160e0fd1c1926b9ca6e542` |
| mid-cv-081 | `8c37041394a9eaaa0a4e8fe5c52a40510e97dfeb26d10f027a58445ddaf81692` | `1b1685d6cfd2b156291c24a779abfd852f484fef745bc5696fb16c470bdcf734` |
| largest-cv-096 | `b199bc14bcf9b5d1f0ed311ee9d27e7f2452892037363f2fdf4f2871dde72ac1` | `b1aa354727c5f8f2f3990c73b84a3b940ca1e857c261e99fbf52432ea5e54a80` |
| out-of-moves | `fa4c4246cea13e8efd8e54ae91be1fe946a6de9acb0fa0e9c4f67cc05d7c6a3b` | `a7913cd63295439e54bb035eb8b1e382a5501cfdc77ecc1fb8a1cbeca98927c8` |
| failed-hue | `52bb15c4bedfab7a27831fd03a0a5e839178b16821adfa5e6b291cb65b75ae78` | `3214b73f7c406ff3cb0b03d357b34dbeb37d64a3faef159453f409eb2a3e7670` |
| failed-leak | `4790320192a79c1a3055b68832df3a61dc3f7087a09dcbaf94f99994219d4822` | `6bcf7dd1562480cfd11e08d26df2e51a29700b7a6303bfe6ba35c7ead5b46c04` |
| failed-hue-and-leak | `f4b5556825e07fbdffa0d3fc3b8576ffeb8c564bec0a79536e926d398cab0755` | `5be2fe700b4a303239b85ef7e36e74d0e4e9e4319f920f9a28826991b1031bfb` |
| failed-hue-and-clash | `0235dd6e453964bea42a56085c1bf170906535fe28396b1f4f9e72a1b0ce387a` | `ed549bf9de4c51cb9de9f3785076b192b0b47d93c926a187d5cc585f73b3b1db` |
| solved | `680b11df06d898c97889321f73aaaa384bc43aaa5d01ac9ee565785f1dbf4d35` | `48ac14faf62cfa514db78eeed7af18402a7eeeeac91f0c96fa9aacf916dd19d0` |
| all-100 | `bf0bbdc14b96aef4efc025c1c0e0ce50cd4a7037f4a85a12c35fdc7d0243d9a8` | `cfee8968f3d8e4be208848bc160da24bf37adafedb6375ed7880fdd461483a7d` |
| aided | `0e189ed23eccc870d3f323364b7d2337b1f4652ecf5864ac479ee95e454d7a2c` | `d96ca923dac4aa6f42624ff727c5e0ee5cf161b33a6f72c9b391c5fe310f0725` |
| guide-facts | `e06d0ea95b4d4dae89c9c84b497ef8be041afc4ec21771f8afba74d4ba681bdd` | `40a7ab2f661fa70c33b372ca07ab3c148e02f8e3557ce27228a8dc1b488e34f6` |

## Migrated progress fixtures (M)

The six fixtures of `ColorVaults/CoreTests/Fixtures/progress-fixtures.json` (R03-G16-07) become:

| Fixture | Level | Solved | Unaided | Cards | Step | SHA-256 of the schema 2 save |
|---|---|---|---|---|---|---|
| fresh | cv-001 | 0 | 0 | 0 | 0 | `ac36ebaa6dbcb4357e51d3b5fab8ff916db225fd6d50607bf6c773a4b8fafd29` |
| first-solve | cv-001 | 1 | 1 | 0 | 2 | `65ea2cc5af5d3c5e88edd04182c2126382b01e07e27a81bc739a04d52a4c84fb` |
| chain-1-5 | cv-006 | 5 | 2 | 0 | 4 | `7bfbe860e45bc7c93a2dfe66affbed9bd0ad79db0839ec230040d6a024e8fe21` |
| band1-skip-card | cv-021 | 11 | 1 | 1 | 4 | `614bf365e1f188ed459a9d26d0f7c4930277c0973879f02cde82ed1e7db227e9` |
| band4-skip | cv-081 | 40 | 0 | 4 | 4 | `dde369567c0f85304edb6b36e0d30bb3011b39f1cbb76937942a515d6694dd3b` |
| all-100 | cv-100 | 100 | 100 | 8 | 4 | `776934c6530445ad32d466a0635f3540818949131285488f6add83c35eadb4ba` |

## Malformed saves (M: 57 rows, all refused as expected)

`Fixtures/save-fixtures.json` uses Polar Waveglass's form (`schema`, `format`, `saves`, `migrations`,
`malformed`; a malformed entry has `base` with `edits` and perhaps `pad`, or `raw` bytes, and its `refusal`; `value`
is the level id that the refusal names).

| Refusal | Rows | Cases |
|---|---|---|
| `damaged` | 19 | not JSON; an array; empty object; extra or missing key at the top and in the play; `aided` 1; `shifts` 0, with 0.5, with true; `moves` a text; tick a text, a boolean, 0.5; outcome 5; progress a text; `kept` an object; an unknown action |
| `tooLarge` | 1 | 65,537 bytes (65,536 bytes of the fresh save padded with spaces are accepted) |
| `unknownLevel` | 2 | cv-101; pw-001 |
| `lockedLevel` | 1 | cv-003 in a fresh progress |
| `invalidPlay`, outcome text | 6 | `won`; `01`; `2-1`; `4,1`; a missing colon; three empty lists |
| `invalidPlay`, setting | 5 | a missing shift; 12; −1; outer vault at 1; cv-021 gate 2 at 7 |
| `invalidPlay`, moves | 6 | 8 of 7; −1; shift 3 with 2; shift 3 with 4 (parity); cv-081 at its goal with 10 and with 13 |
| `invalidPlay`, tick | 5 | null with 1 move; null after a failed check; −1; 5 for 7 open moves; 3 for a check after 4 moves |
| `statusMismatch` | 5 | cv-042 `solved` with a lit star; cv-002 `solved` at its start; `impossible`; the wrong room; a failed check at the answer |
| `badSolution` | 5 | cv-002's witness as cv-001; a kept unsolved level; wrong moves; no commit; a level twice |
| `badSettings` | 2 | clues `loud`; tutorial 1 |

Accepted neighbours: cv-081 at its goal with 12 and 14 moves; cv-002 solved with 8 moves; cv-001 at its start with 4
moves; first turn at tick 0.

## Sizes (M)

| Save | Bytes |
|---|---|
| fresh | 244 |
| all 100 witnesses | 43,331 |
| largest honest save | 57,042 (kept list 54,846, 1,031 turns, last tick `Int.max`) |
| the same with last tick 1,000,000 | 57,030 |
| the test's built save: witnesses preceded by −1, +1 pairs on the highest gate | 56,642 (kept list 54,446) |
| upper bound: every turn as long as the longest | 59,234 |
| limit | 65,536 |

"Largest honest" is exact for the kept list: for every level, every solving setting and every split of the budget into
turns up and down was searched for the longest JSON text (100 solving settings, one per level). The bound ignores that
the turns must solve. No timing is predicted.
