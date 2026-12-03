# Contract: look, twin, governor and lit drawing (R03-G01-05)

## HarmonicHelixScene (pure; every public declaration has `///` documentation)

```swift
public enum HarmonicHelixLookError: Error, Sendable, Equatable {
    case nonFinite(String), range(field: String, value: Double), glowCap(Double), tier(Int)
    public var reasonCode: String { "r3-g01.look" }
}

public struct HelixGlow: Sendable, Equatable, Codable {
    public let threshold, knee, intensity: Double; public let radius: Int; public let quarter: Bool
    public init(threshold: Double, knee: Double, intensity: Double, radius: Int,
                quarter: Bool) throws(HarmonicHelixLookError)
}

public struct HelixLook: Sendable, Equatable, Codable {
    public static let glowCap = 1.5
    public static let partLuminanceCap = 0.25
    public let tier: Int
    public let keyLight: SIMD3<Double>; public let keyIntensity: Double
    public let ambientSky, ambientGround: SIMD3<Double>
    public let specularPower, specularIntensity, rimPower, rimIntensity, spiralCore: Double
    public let iridescence: Bool; public let filmThicknessNm, filmIndex: Double
    public let glow: HelixGlow?
    public init(...) throws(HarmonicHelixLookError)                 // validation per data-model.md
    /// The shared effect graph of this tier's glow: one `emissive` pass ("glow") from "scene"; with
    /// `reduceFlashing` the intensity is halved. Nil when `glow` is nil (the caller bypasses effects).
    public func glowGraph(reduceFlashing: Bool) -> EffectGraphDescription?
}

public struct HelixLookTable: Sendable, Equatable {
    public static let standard: HelixLookTable
    public let tiers: [HelixLook]                                    // exactly 4, tier i at index i
    public func look(tier: Int) throws(HarmonicHelixLookError) -> HelixLook
    public func encoded() -> Data
    public var digest: String { get }
}

public enum HelixPartClass: Int, Sendable { case spiral = 0, ring = 1, matte = 2 }

extension HelixColorRole {
    /// Linear RGB of the role (R03-G01-04 clarification 3); equal to `HarmonicHelixGeometryDrawing.color(_:)`.
    public var linear: SIMD3<Double> { get }
}

public enum HelixShading {
    /// sRGB-encoded colour 0…1 of a part class (see data-model.md); zero vectors give the guarded terms.
    public static func shade(_ partClass: HelixPartClass, role: SIMD3<Double>, normal: SIMD3<Double>,
                             toViewer: SIMD3<Double>, look: HelixLook) -> SIMD3<Double>
    public static func luminance(_ linear: SIMD3<Double>) -> Double      // Rec. 709
    public static func encode(_ linear: Double) -> Double                // exact piecewise sRGB
}

public struct HelixQualityGovernor: Sendable, Equatable {
    public static let downAfter = 30, upAfter = 120, cooldown = 30, fastFraction = 0.7
    public private(set) var tier: Int
    public let budget: Double
    public init(tier: Int, budget: Double = 1.0 / 60.0) throws(HarmonicHelixLookError)
    @discardableResult public mutating func step(delta: Double) -> Int  // returns the tier after the frame
}
```

`HelixPartKind` (R03-G01-04) maps to `HelixPartClass`: spiral → spiral, ring → ring, volume and marker → matte.

## HarmonicHelixExperience (iOS)

```swift
enum HarmonicHelixShaders {
    static let vertex: String                 // a_position, a_normal → v_normal, v_toViewer
    static let shadingFunction: String        // `vec3 hh_shade(int cls, vec3 role, vec3 n, vec3 v)` + look uniforms
    static func fragment(partClass: HelixPartClass) -> String   // #define HH_CLASS n, #include "vc/surface.glsl"
}

@MainActor public final class HarmonicHelixLitDrawing: RenderScene {
    public init(snapshot: HelixSceneSnapshot, look: HelixLook, camera: OrbitCamera)
    public func update(snapshot: HelixSceneSnapshot)       // replaces only renderers whose part mesh digest changed
    public func setLook(_ look: HelixLook)                  // uniforms only; no rebuild
    public private(set) var fallbackReason: String?         // set when a program fails; unlit drawing takes over
    public func releaseGPU()                                // memory warning, context loss
    // RenderScene: setup, resize, render, teardown
    var failProgramForTesting: Bool                         // test seam: forces the fallback
}

@MainActor public enum HarmonicHelixPresentation {
    /// The lit drawing wrapped in the shared `EffectScene` with `look.glowGraph(reduceFlashing:)`;
    /// `bypassEffects` when the look has no glow; `reduceFlashing` forwarded.
    public static func scene(snapshot: HelixSceneSnapshot, look: HelixLook, camera: OrbitCamera,
                             reduceFlashing: Bool) -> RenderScene
}
```

Rules:

- Clear colour black; opaque draw order: matte, spirals, then rings; depth test LESS on an owned depth target; colour
  blitted to the context framebuffer.
- Program build failure → `fallbackReason` set, `HarmonicHelixGeometryDrawing` draws; a failure there draws nothing
  but the clear colour.
- Drawing never mutates a Core value; the play fingerprint is unchanged.
