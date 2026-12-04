# Contract: Harmonic Archipelago look and the shared lifts (R03-G04-05)

## Shared VisualCore API (new public declarations)

```swift
// VisualCoreMath
public enum LookEncoding {
    public static func number(_ value: Double) -> String         // "%.17g", C locale; "nan", "inf", "-inf"
    public static func vector(_ value: SIMD3<Double>) -> String  // three numbers, one space apart
    public static func line(_ fields: [String]) -> String        // fields joined by one space, then LF
    public static func digest(_ lines: [String]) -> String       // StableHash.sha256Hex of the joined UTF-8
}
// VisualCoreParameters
public enum TravellingWave {
    public static func gain(core: Double, wave: Double, length: Double, rhythm: Double, position: Double,
                            beat: Int, period: Int) -> Double
    public static func maxStep(core: Double, wave: Double, length: Double, rhythm: Double, period: Int) -> Double
}
```

GLSL (`GLSL/vc/wave.glsl` in VisualCoreRendering, guard `VC_WAVE_GLSL`, no includes):
`highp float vc_travellingGain(highp float core, highp float wave, highp float len, highp float rhythm,
highp float x, highp float beat, highp float period)`. Parity: GPU equals `TravellingWave.gain` within 1e-4 relative
on a 64 × 64 grid of (x, beat) on both runtimes; `ShaderBundleTests` lists the file.

## Harmonic Archipelago (scene target)

- `ArchipelagoLookTable.standard`; `look(tier:) throws(ArchipelagoLookError) -> ArchipelagoLook`;
  `glowGraph(tier:reduceFlashing:) -> EffectGraphDescription?`; `governor(level:budget:) throws -> FrameTimeGovernor`;
  `encoded()`; `digest` pinned (host, iOS 27.2, iOS 26.5 equal).
- `ArchipelagoLook(tier:light:rimPower:rimIntensity:membraneCore:interference:stormRim:shimmerLength:
  shimmerAmplitude:rhythmAmplitude:beatPeriod:glow:) throws(ArchipelagoLookError)`; `tick(beat:) -> Int`.
- `ArchipelagoInterference.lifts`, `.scale`, `.values`, `.membrane`, `.island`, `.colored` (data-model).
- `ArchipelagoMembraneStates(level:settings:)` with `held`, `allHeld`.
- `ArchipelagoShading.color(...)` (sRGB 0 … 1) and `.linear(...)` for the four classes.
- Reason code of every refusal: `r3-g04.look`.

## Harmonic Archipelago (iOS)

- `HarmonicArchipelagoShaders`: `vertex`, `fragment(partClass:)`, names, uniform names, `setLookUniforms`.
- `HarmonicArchipelagoLitDrawing(level:settings:look:reduceFlashing:)`: a `RenderScene`; `update(settings:)`,
  `setLook(_:)`, `setBeat(_:)`, `setReduceMotion(_:)`, `fallbackReason`, `interferenceReason`, `gpuParts`,
  `releaseGPU()`; seams `failSetupForTesting`, `failAfterBuildsForTesting`; `effectScene(...)` wraps it in
  `EffectScene` with the tier's glow graph (`bypassEffects` when none).

## Guarantees

- Deterministic: no time, randomness or noise; the beat is the only animation input; Reduce Motion holds beat 0.
- Colours and states portray `HarmonicArchipelagoField` only; drawing never changes the play fingerprint.
- No GPU object survives `releaseGPU()`; a context loss rebuilds everything from CPU state.
