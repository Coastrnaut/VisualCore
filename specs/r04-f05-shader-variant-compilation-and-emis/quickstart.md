# Quickstart: R04-F05

No device is used. Every command runs through `python3 scripts/migration_ledger.py run-check --gate R04-F05 --name
<name> -- <command>`; the full list is [plan.md](plan.md) § Checks. `<export>` and `<clone>` are relative paths, see
§ Simulator route there.

## Model and audit (predictions, run 2026-12-27)

```bash
python3 -I -B .autonomy/private/lead-scripts/r04f05/r04f05_model.py
```

Expected in about one second: 26 lines `ok`, then

```text
twin digest d6627d0e4263027aefb35f83f486a5e15b4521193b184b7c109a2eb35b07982b over 264 values
fixture digest 228487274c8a28a18eb4a355fe0bda64744b3e1bdd5bf6dd0b7a25df28f91623 over 311 values
PASS 26 checks
```

```bash
python3 -I -B .autonomy/private/lead-scripts/r04f05/audit_round4_shading.py . --before-build
```

Expected before the build: 13 pending names and `PASS 37 needs, 37 declarations`. After the build, without
`--before-build` and with `--audit docs/architecture/shading-audit-round4.md`, nothing is pending. Until both commits
are committed that second form exits 1 by design; it is not run as a check before then.

## Host

```bash
timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreShaderSourceTests
```

```bash
timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreEffectsGraphTests
```

```bash
timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreParametersTests
```

Expected: 30, 6 and 3 new tests pass; `ShaderTwinDigestTests` finds the twin digest above.

```bash
timeout 540 swift test --package-path Packages/ExperiencesRound03 \
    --filter 'lookDigestIsPinned|pinnedLookDigest|lookDigestIsTheEncodingDigest'
```

Expected: 19 tests over 18 games; no stored look digest changed through the new schema parameter.

## Simulator (iOS 27.2, from the export; build once)

```bash
python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCoreRendering \
    --scheme VisualCoreRendering-Package --destination sim-27.2 --action build-for-testing
```

```bash
python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCoreRendering \
    --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --result-name r04f05-parity-27-x \
    --only-testing VisualCoreRenderingTests/Round4ShaderParityTests VisualCoreRenderingTests/LitProgramStageTests \
    VisualCoreRenderingTests/LitPieceSceneTests VisualCoreRenderingTests/ShaderBundleTests \
    VisualCoreRenderingTests/LitProgramTableTests VisualCoreRenderingTests/LitPartReuseTests \
    VisualCoreEffectsTests/EmissivePeakTests
```

Expected: eight grids within 2/255, each with a line `PROBE round4-parity <grid> <worst>`; 0 leaked GPU objects. The
same two calls with `--destination sim-26.5` (the second with `--result-name r04f05-parity-26-x`) are the one iOS 26.5
run; it has a build folder of its own.

```bash
python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCoreRendering \
    --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --result-name r04f05-stills-27-x \
    --only-testing VisualCoreRenderingTests/Round4ShaderStillsTests VisualCoreEffectsTests/Round4GlowStillsTests
```

Before it, delete `docs/architecture/shading-audit-round4/ios27` in the export and put its absolute path into
`TEST_RUNNER_VC_WRITE_STILLS` in the shell, never in the argv. Unset it again after this call: it is unset for every
other simulator call (K7). Expected: six PNGs and six lines
`PROBE round4-still <id> sha256=<hex>`. Copy them, write `SHA256SUMS`, then:

```bash
python3 scripts/compare_stills.py --a docs/architecture/shading-audit-round4/ios27 \
    --b <export>/docs/architecture/shading-audit-round4/ios27 --limit 0
```

Renderer reuse (ruling R-reuse): the older tests of the drawing, then the recorded games whose highlight changes a
class (rows 42 to 48 of the plan; the write switch is set for row 44 alone, on a folder of its own):

```bash
python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCoreRendering \
    --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --result-name r04f05-litpart-27-x \
    --only-testing VisualCoreRenderingTests/LitPartDrawingTests VisualCoreRenderingTests/LitPartTranslucentTests \
    VisualCoreRenderingTests/LitDrawingLifecycleTests VisualCoreRenderingTests/LitPartRenderSceneTests \
    VisualCoreRenderingTests/StillProbeTests
```

Expected: 36 tests, none edited; 49, 107, 56 and 47 tests of the games in rows 44, 45, 47 and 48; and nine highlight
pictures of Polar Waveglass equal to the stored ones.

## A first use (for a Round 4 game)

```swift
let stages: [LitProgramStage] = [
    LitProgramStage(program: 0, vertex: LitProgramUniforms.vertex, vertexName: "board.vert",
                    fragment: boardFragment, fragmentName: "board.frag"),
    LitProgramStage(program: 1, vertex: marbleVertex, vertexName: "marble.vert", fragment: marbleFragment,
                    fragmentName: "marble.frag", defines: combination.defines),
]
let table: [Int: LitProgramSource] = try LitProgramSource.table(stages: stages)
let step: VertexMotion.Move = try VertexMotion.Move(centre: pivot, axis: up, angle: full * blend.progress)
let touched: SIMD3<Double> = step.original(hit)
// `glow` was made with softStartAbove = the capPeak cap of the unlit parts.
let graph: EffectGraphDescription = glow.graph(reduceFlashing: reduce, key: .peak)
```

## API, documents, reference, close

```bash
python3 scripts/check_public_api.py --update
```

```bash
python3 scripts/check_public_api.py
```

Expected: N + 33 after the first commit and N + 44 after the second, with N read at the first
task, no line removed, 0 undocumented.

```bash
python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean
```

```bash
python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 \
    reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26
```

Then the documents, the script tests alone, and last:

```bash
python3 scripts/build_catalog.py --check
```
