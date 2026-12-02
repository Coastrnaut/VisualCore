# Contract: R03-F03 public API (VisualCoreMath)

```swift
public struct Harmonic: Sendable, Equatable { public init(amplitude: Int32, frequency: Int32, phase: Int32) }
public enum HarmonicError: Error, Sendable, Equatable { case count(Int), amplitude(Int32), frequency(Int32), phase(Int32), tick(Int64) }
public enum HarmonicKernel {
    public static let phaseUnits: Int64 = 65_536
    public static let one: Int64 = 1 << 30                       // Q30 unit
    public static func sinCos(phase: Int64) -> (sin: Int64, cos: Int64)   // Q30, phase taken modulo phaseUnits
    public static func sum(_ harmonics: [Harmonic], tick: Int64) throws(HarmonicError) -> Int64
    public static func errorBound(_ harmonics: [Harmonic]) -> Int64        // in Q30 units
}
public struct HarmonicSample: Sendable, Equatable { public let tick: Int64, x: Int64, y: Int64, z: Int64 }
public struct HarmonicPath: Sendable, Equatable {
    public init(x: [Harmonic], y: [Harmonic], z: [Harmonic]) throws(HarmonicError)
    public func samples(ticks: Range<Int64>) throws(HarmonicError) -> [HarmonicSample]
    public func hash(ticks: Range<Int64>) throws(HarmonicError) -> String
}

public struct Segment3: Sendable, Equatable { public init(_ a: Vec3, _ b: Vec3) throws(SegmentError) }
public enum SegmentError: Error, Sendable, Equatable { case nonFinite, outOfRange, negativeRadius }
public enum ContactVerdict: Sendable, Equatable { case inside, outside, uncertain }
public enum SegmentDistance {
    public static func squared(point: Vec3, segment: Segment3) -> Double
    public static func squared(_ s: Segment3, _ t: Segment3) -> Double
    public static func bound(_ segments: Segment3...) -> Double
    public static func verdict(distanceSquared: Double, radius: Double, bound: Double) throws(SegmentError) -> ContactVerdict
}

public struct HalfSpace: Sendable, Equatable, Hashable { public init(a: Int32, b: Int32, c: Int32, d: Int64) throws(PolytopeError) }
public struct RationalPoint: Sendable, Equatable, Hashable { public let x: Int128, y: Int128, z: Int128, w: Int128 }
public enum PolytopeError: Error, Sendable, Equatable { case zeroNormal, coefficient, tooManyCuts, box, hashRange }
public struct ExactPolytope: Sendable, Equatable {
    public struct Face: Sendable, Equatable { public let plane: HalfSpace; public let vertices: [Int] }
    public init(boxMin: (Int32, Int32, Int32), boxMax: (Int32, Int32, Int32)) throws(PolytopeError)
    public func clipped(by h: HalfSpace) throws(PolytopeError) -> ExactPolytope
    public var isEmpty: Bool { get }
    public var vertices: [RationalPoint] { get }
    public var faces: [Face] { get }
    public func hash() throws(PolytopeError) -> String
}
```

Every symbol carries `///` naming its range, its bound or exactness and its cost.
