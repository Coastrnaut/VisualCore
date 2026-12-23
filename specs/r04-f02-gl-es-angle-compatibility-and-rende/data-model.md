# Data model: R04-F02

## Requirement table (`docs/architecture/renderer-requirements-round4.json`, schema 1)

Same schema as Round 3, with `"round": 4` and the eight Round 4 families in catalog order of first appearance:

```json
{ "schema": 1, "round": 4, "source": "...", "families": ["Crystal solids", "..."],
  "entries": [ { "family": "...", "feature": "stencilBits", "minimum": 8, "games": ["r04-g10.candle-geometry"],
                 "reason": "...", "fallback": null } ] }
```

- `feature` is one of the 9 keys: R03-F02's six (`depthTarget`, `additiveBlend`, `halfFloatTarget`, `drawBuffers`,
  `fragmentHighp`, `textureSize`) and three new ones (`stencilBits`, `instancedDraw`, `depthTexture`).
- The entries:
  - 8 families × 4 base entries;
  - `halfFloatTarget` and `drawBuffers` for 6 families;
  - `stencilBits` 8 for Shadow construction;
  - `instancedDraw` 1 for Crystal solids and Acoustic geometry;
  - `depthTexture` 1 for Temporal puzzles.

  That is 48 entries.
- The table is refused for any of these:
  - an unknown schema, family or feature;
  - a negative minimum;
  - a duplicate (family, feature) pair;
  - a game id that is not a Round 4 catalog id, or is listed under the wrong family;
  - a `fallback` on an entry that passes.

## Check result (per entry and runtime)

`passed` | `failed(minimum, reported)` | `unanswered`.

## Probe frame

family, runtime, 64 × 64, part (`depth`, `additive`, `halfFloat`, `twoDrawBuffers`, `stencil`, `instancing`,
`depthTexture`), properties checked, SHA-256 of the RGBA bytes.

## Pin record (`docs/architecture/renderer-pins-round4.json`, schema 1)

`angleCommit`, `angleBuildRecord`, `projectmCommit`, `xcode` {version 27.3, build 27C47}, `runtimes` {27.2: 24B8117,
26.5: 23F77}.
