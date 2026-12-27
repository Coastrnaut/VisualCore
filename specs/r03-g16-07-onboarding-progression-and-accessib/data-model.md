# Data model: R03-G16-07 — Color Vaults onboarding, progression and accessibility

Exact declarations are in [contracts/](contracts/). Proposed; nothing is built.

## Core values

- **`VaultLevelRules`**: prefix `cv-`, 100 levels, 20 per band, band opening 10, finished step 4, reason code
  `r3-g16.progress`, header "Every vault is open", cards cv-021, cv-022, cv-041, cv-042, cv-061, cv-062, cv-081, cv-082.
- **`VaultProgress`**, **`VaultLevelList`**: the shared types with these rules.
- **`VaultTutorial`**: id `color-vaults-basics`.

  | Step | Completes on | Text |
  |---|---|---|
  | `turn` | an accepted turn | Sweep round a gate to turn it one hue, or select it and use the arrows. |
  | `check` | cv-001 solved | When the chamber shows the hue marked above it, press Check. |
  | `ring` | cv-002 solved | A gate turns both ways and never stops: take the shorter way round. |
  | `free` | acknowledge | Undo, Redo and Restart are free; only turns use moves. |

- **`VaultHint`**:

  | Case | Sentence |
  |---|---|
  | `gate(k)` | Work on gate k. |
  | `turn(k, +1)` / `turn(k, −1)` | Turn gate k up one hue (clockwise). / Turn gate k down one hue (counter-clockwise). |
  | `target(k, hue, n)` | Turn gate k until chamber k shows hue …: n turns. ("1 turn") |
  | `ready` | The vault would open: press Check. |
  | `solved` | The vault is open. |
  | `impossible`, `unsolvable` | No setting lights this vault. |
  | `notEnoughMoves`, `undecided` | the shared `GuideSentences` |
  | `none` | empty |

- **Check sentence**, first match wins:

  | Order | State | Sentence |
  |---|---|---|
  | 1 | play not ended (open or failed check), budget spent | the shared out-of-moves sentence |
  | 2 | solved | Every marked chamber is right: the vault opens. |
  | 3 | impossible | No setting lights this vault. |
  | 4 | astray, lit | Chamber k shows <hue name>, wants <hue name>. |
  | 5 | astray, dark | Chamber k is dark, wants <hue name>. |
  | 6 | leak | Chamber k is lit, wants dark. |
  | 7 | clash only | Chambers a and b are both lit <hue name>: neighbours may not match. |
  | — | clash after 4, 5 or 6 | adds " Chambers a and b also clash." |

  With ruling R4, a = 0 reads "The outer vault and chamber b …". A play whose outcome is `open` has no sentence while
  moves are left.

- **Room hint** from one chamber record: nil without a target or when it holds; "Needs darkness." for a leaking star;
  "Needs light." for the right hue in the dark; otherwise "Raise the hue by d." or "Lower the hue by d.", d in 1 … 6.
  A dark room with a wrong hue gets the raise or lower hint, since the hue must change too.

## Scene values

- **`VaultClueKind`**: `hue(HueStep)`, `starDark`, `starLeaks`.
- **`VaultClueSet`**: cell share 0.5, antialias 0.08, darkening 0.45; `mark(_:)`; the kind of every floor and beacon;
  the clue point and the centre of a room's beacon.

  | Part | State | Mark |
  |---|---|---|
  | floor | lit | shape and pattern of the hue it shows |
  | floor | dark | none |
  | beacon | hue target, held or not | shape and pattern of the hue it wants |
  | beacon | star, room dark | star, solid |
  | beacon | star, room lit | star, crosshatch |
  | gate, tube, clash bar, backdrop | any | none |

- **`VaultComfortMapping`**: `shakeGate` → `shake`, `lockGate` → `lock`, `flashBudget` → `flashBudget`, `none` →
  `none`; held beat; notice "Hue marks need the full renderer."

## Uniform data

| Name | Type | Classes | Value |
|---|---|---|---|
| `u_targetRooms` | `vec4[11]` | 10, 12 | x, top + 0.40 r, z, r of each target's room, target order; unused slots 0 |

The centre comes from `VaultClueSet.beaconCentre(_:)`. A radius of 0 gives cell 0 and so coverage 0.

## Progress fixture (schema 1)

```json
{
  "schema": 1,
  "format": "how to read the lists",
  "sequences": [{"name": "…", "solves": ["cv-001"], "checks": [{"after": 0, "open": [1]}],
                 "solved": ["cv-001"], "unaidedSet": []}],
  "progresses": [{"name": "…", "canonical": "{…}", "sha256": "<64 hex digits>"}],
  "malformed": [{"input": "{…}", "error": "schema", "value": "2"}]
}
```

- Sequences: `fresh`, `chain-1-5`, `band1-ten-skipping-020`, `all-100`, `band4-skip`, `unaided-marks`.
- Progresses: the six of research D3.
- Malformed: `schema` 2; `unknownLevel` cv-101; `duplicate` cv-001; `unaidedNotSolved` cv-002; `cardNotAuthored`
  cv-001; `tutorialStep` 5.

## Test levels outside the campaign

| Name | Data | Gives |
|---|---|---|
| clash only, outer vault | parents −1, 0, 0; source 3; shifts 0, 1, 0; clear filters; target hue 4 on room 1 | rooms 0 and 2 both hue 3 |
| clash only, two rooms | the same with shifts 0, 1, 1 | rooms 1 and 2 both hue 4 |
| impossible | the existing `r03-g16-cx-clash` fixture | the impossible outcome |

## State transitions

- Tutorial: `turn` → `check` → `ring` → `free` → finished, only by the events above.
- Hint ladder: 0 → 1 → 2 → 3; back to 0 on an accepted turn, undo, redo or restart. The aided flag stays for the play.
- Level: locked → open → solved, never back.
- Marks: off ↔ on by `setClues`. Celebration factor: 1 → pulse or ramp → 1 when the caller resets it.
