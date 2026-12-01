# Data model: R03-F02

## Requirement table (`docs/architecture/renderer-requirements-round3.json`, schema 1)

```json
{ "schema": 1, "round": 3, "families": ["Wave mathematics", "Chromatic logic", "Temporal puzzles", "Crystal solids"],
  "entries": [ { "family": "...", "feature": "depthTarget", "minimum": 1, "games": ["r03-g01.harmonic-helix"],
                 "reason": "...", "fallback": null } ] }
```

- `feature` ∈ {`depthTarget`, `additiveBlend`, `halfFloatTarget`, `drawBuffers`, `fragmentHighp`, `textureSize`};
  `minimum` whole ≥ 0 (1 for a boolean feature; precision bits for `fragmentHighp`; pixels for `textureSize`).
- Refused: an unknown schema, family or feature; a negative minimum; a duplicate (family, feature); a game id that is
  not a Round 3 catalog id or is listed under a family other than its catalog family; a `fallback` on an entry that
  passes.

## Check result (per entry and runtime)

`passed` | `failed(minimum, reported)` | `unanswered` (the report has no value).

## Probe frame

family, runtime, width × height (64 × 64), properties checked, SHA-256 of the RGBA bytes (attachment + log line).

## Pin record (`docs/architecture/renderer-pins-round3.json`, schema 1)

`angleCommit`, `projectmCommit`, `xcode` (version and build), `runtimes` (`27.2`: build, `26.5`: build).
