# Contract: `ColorVaultsScene` additions (R03-G16-07)

Proposed. Pure and deterministic; no UIKit and no GL.

```swift
// ColorVaultsClues.swift
public enum VaultClueKind: Sendable, Equatable, Hashable {
    case hue(HueStep)
    case starDark
    case starLeaks
}
public enum VaultClueSet {
    public static let cellShare: Double      // 0.5 of the room's radius
    public static let antialias: Double      // 0.08
    public static let darkening: Double      // 0.45
    public static func mark(_ kind: VaultClueKind) -> SurfaceClueMark
    public static func floorKind(_ chamber: VaultChamberReadout) -> VaultClueKind?     // nil while dark
    public static func beaconKind(_ chamber: VaultChamberReadout) -> VaultClueKind?    // nil without a target
    public static func cluePoint(_ position: SIMD3<Double>, centre: SIMD3<Double>, radius: Double) -> SIMD3<Double>
    public static func beaconCentre(_ room: VaultRoom) -> SIMD3<Double>     // (x, top + 0.40 r, z)
}
public enum VaultComfortMapping {
    public static let fallbackNotice: String           // "Hue marks need the full renderer."
    public static func refusalCue(_ cue: ActionRejected.Cue) -> GuideRefusalCue
    public static func cue(_ cue: ActionRejected.Cue, comfort: GuideComfort) -> GuideCuePresentation
    public static func beat(_ beat: Int, comfort: GuideComfort) -> Int
    public static func notice(cluesOn: Bool, fallbackActive: Bool) -> String?
    public static func notice(comfort: GuideComfort, fallbackActive: Bool) -> String?
}
```

`cluePoint` = (p.x − c.x, p.y − c.y, c.z − p.z) + `cellShare` · radius ÷ 2 in each axis.

`beaconCentre` reads the compiler's `ColorVaultsSceneCompiler.glyphLift` (0.40), which is internal to this module, so
the Experience target takes the beacon's height from here and never writes 0.40 again.

```swift
// VaultShading.swift (edited: one new defaulted last argument on each function, one new function)
public static func linear(class partClass: VaultPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                          look: VaultLook, hue: Double = 0, q: Double = 0, solved: Bool = false,
                          s: Double = 0, variety: VaultVariety = .neutral, beat: Int = 0,
                          highlight: Double = 0, clueCoverage: Double = 0) -> SIMD3<Double>
public static func color(class partClass: VaultPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                         look: VaultLook, hue: Double = 0, q: Double = 0, solved: Bool = false,
                         s: Double = 0, variety: VaultVariety = .neutral, beat: Int = 0,
                         highlight: Double = 0, clueCoverage: Double = 0) -> SIMD3<Double>
public static func clueCoverage(_ kind: VaultClueKind?, position: SIMD3<Double>, normal: SIMD3<Double>,
                                centre: SIMD3<Double>, radius: Double) -> Double
```

- `linear` multiplies its result by 1 − 0.45 · c, c = `clueCoverage` clamped to 0 … 1 and 0 when not finite. c = 0
  returns the earlier result bit for bit. `color` fits and encodes afterwards. The backdrop ignores `clueCoverage`, as
  it ignores `highlight`.
- `clueCoverage(nil, …)` is 0, as is any radius that is not finite and positive.

```swift
// ColorVaultsInputMap.swift: `controls(level:play:)` keeps its signature
```

Room elements carry `VaultGuideFeedback.roomHint` as `ObjectControl.hint`. Ids, order, labels, values, actions and gate
elements do not change. The interaction digest and transcripts are expected to stay (row 13 asserts them, row 16 shows
that the pin text did not move).
