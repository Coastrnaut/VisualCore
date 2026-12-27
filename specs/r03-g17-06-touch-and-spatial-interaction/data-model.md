# Data model: R03-G17-06 — Photon Orchard touch and spatial interaction

Plan of 2026-12-27; nothing here is built. Signatures are in [contracts/interaction.md](contracts/interaction.md) and
[contracts/shared.md](contracts/shared.md). P, F, E and L are the level's numbers of prisms, fruits, lanterns and
leaves (at most 8, 6, 4 and 16).

## Shared values

- **`Pickable.slices`** (L2): a pure function, no state.
- **`TwistInputSettings<Game>`** (L3): three finite numbers, `stepTravel` 8 … 64 (24), `touchRadius` 22 … 44 (22) and
  `highlightGain` 0 … 1 (0.5). It can only be made valid. `Game` is a tag and is not stored.
- **`Pickable.coded`, `Mesh.mergedOrFirst`** (L4): pure functions, no state.
- **`TwistControlSession.endForCommand()`** (L5): a method of the shared session, no new state. It discards the pending
  turn that a sweep owns and makes a sweep or a press on an object inert until the last finger lifts (corrected at
  analyze, 2026-12-27).
- **`DrawnStatePacer<OrchardDrawnState>`** (R03-G18-06, contract L1): `drawn`, `countedFrom`, `spacing` 10. The wanted
  state is an argument of every call. One pacer lives as long as the experience is shown; a level change keeps it.
- **`OrchardDrawnState`**: level fingerprint, setting, selection.

## Controls, picks and ids

| Object | Control | Id (pick and element) | Shape | Wins the 22-point reach | Selectable |
|---|---|---|---|---|---|
| prism k | `.prism(k)` | 100 + k | the whole part | yes | yes |
| fruit i | `.fruit(i)` | 200 + i | codes 2i … 2i + 1 of the fruits part | yes | yes |
| lantern e | `.lantern(e)` | 300 + e | codes 2e … 2e + 1 of the emitters part | yes | yes |
| leaf l | `.leaf(l)` | 400 + l | slice l of the foliage part (L2) | no | no, read only |
| uncut or uncoded merged parts | none | 900 | one merged mesh | no | no |
| ground, eye below y 0.10 | none | 901 | the ground part | no | no, acts as empty space |
| beams, crowns | none | none | not in the list | no | no |

- A prism turns when `level.pinned` does not hold k.
- A level without leaves has no foliage part, so no leaf ids.
- Leaf order is the order of `level.leafCells`, in which the compiler merges the tufts. The probe checks it by picking
  each leaf's cell centre.

## Interaction state (`PhotonOrchardInteraction`)

| Field | Meaning | Reset by |
|---|---|---|
| `level`, `settings` | fixed for the value's life | a new controller |
| `session` | arbiter, orbit, pointers, pending count | `cancel`, the end of a gesture |
| `touchSnapshot` | the snapshot drawn at the touch-down, for leaf readings | the next first touch |
| `selection` | prism, fruit, lantern or nil | tap on empty space, Escape, another level |
| `pending` | (prism, ±1) or nil; derived from the session | release, second finger, cancel, any command, another selection |
| `lastState`, `lastTick` | the caller's last play and tick | every call |
| `pickCache` | the list of the last snapshot, without the ground | another snapshot key |

Nothing is persisted.

## State transitions

```text
idle ── first began ──▶ press(target)
press(turnable prism) ── drag ≥ 10 pt ──▶ twisting: selection = prism, pending = steps(travel) in {−1, 0, +1}
press(pinned prism)   ── drag ──▶ lockPrism + text once, then orbiting
press(anything else)  ── drag ──▶ orbiting
press(prism, fruit, lantern) ── tap ──▶ selection = object, its reading
press(leaf)           ── tap ──▶ its reading; the selection stays
press(empty, ground)  ── tap ──▶ selection = nil;   double tap ──▶ authored view
twisting ── release, pending ≠ 0 ──▶ one .turn action, idle
twisting ── release, pending = 0 ──▶ idle
twisting ── second finger ──▶ pending = nil, pinching;   ── cancel ──▶ pending = nil, idle
twisting ── any command ──▶ pending = nil, inert until the finger lifts; then the command runs
press(object) ── any command ──▶ inert until the finger lifts; then the command runs
press(turnable prism), level ended ── drag ──▶ the level-ended text once, inert
press(pinned prism), level ended ── drag ──▶ as on an open level: lockPrism + text once, then orbiting
```

## Output

At most one action. `feedback` keeps its order: cue, then text. `drawnState(play)` is derived, not part of the output:
(the level's fingerprint, `previewSetting(play) ?? play.setting`, `selection`).

## Elements

| Order | Element | Kind | Value |
|---|---|---|---|
| 1 | "Prism k", k = 0 … P − 1 | adjustable | reading without the label |
| 2 | "Fruit i" | static | the same |
| 3 | "Lantern e" | static | the same |

The container, not an element, carries the shared action "Reset view" while the orbit is moved. An object outside the
view
has no element. Activate selects and reads.

Each of the first three carries Undo, Redo, Restart and Check. Frames come from the object's own vertices and grow to
44 × 44 points (`SceneElement.grown`). At most 18; the curriculum has at most 14 (model).

## Readings

The words of spec §Readings, built from one `PhotonOrchardField.readout`:

| Field | Source |
|---|---|
| position | the level's cell, "(x, y, z)" |
| direction | `LatticeAxis.name` |
| hue | `HueStep.name` (number, glyph and marks) |
| fruit state and arrivals | `FruitReadout.state`, `.arrivals`; several hues joined by " and " |
| beam end | `BeamReadout.end`, `.finalHue` |
| "light enters" | whether any `BeamReadout.path` holds the prism's cell |
| "turnable" or "pinned" | `level.pinned` |

## Highlight

| Selection | Class → variant | Codes written | Role colour |
|---|---|---|---|
| prism k | bodies 3 → 11 and pointers 8 → 13, index k | whole part | body and turning pointer: frosted; pinned pointer: steel |
| fruit i | fruits 4 → 12 | 2i … 2i + 1 | crystal and badge: the fruit's hue; bruised crystal: the warn colour |
| lantern e | emitters 2 → 10 | 2e … 2e + 1 | the lantern's hue |

- Capped class: min-cap of (plain + role · k) at 0.40. Ripe crystal: plain + role · k, or the pure role when that would
  be white. Then the shared fit and encoding.
- Every other object of a switched class is drawn by the variant with strength 0, which returns the plain colour.
- Uniform vectors, declared: base 20, 17, 22, 17 (recorded model counts) plus 3 = 23, 20, 25, 20; limit 32.

## Drawing state

| Field | Meaning |
|---|---|
| `camera` | nil or the controller's camera; the flat fallback gets the same one |
| `variantKinds` | kinds whose variant copies are in the handed list; grows with the first highlight, emptied by `releaseGPU()` |
| `bodyIndices` | the far-to-near order last handed over (recorded field) |
| highlight | the shared `SelectionHighlight<OrchardSelection>` |

## Fixture file

`PhotonOrchard/SceneTests/Fixtures/interaction-transcripts.json`, schema 1; see research D8.
