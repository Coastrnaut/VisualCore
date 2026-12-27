# Contract: Round 4 shader pieces (R04-F05, P1 to P6)

**Date**: 2026-12-27. Everything here was new to this gate unless a line says "existing". The code was written against
the sources of commit `37037af35`. At checklist the Swift of the shared helper, P1 to P4 and `capPeak` was compiled in a
scratch folder (Swift 6; P1 type-checked against stubs). The twins gave the digest below with and without the optimiser,
and the four GLSL blocks compiled as vertex and fragment stages in WebKit's WebGL 2. P5, P6 and the test scene were only
read then. As built: commits `064e5ae8a` and `59564e164`, on iOS 27.2 and 26.5 (plan.md §Measured). The Swift bodies are
given where the order of operations is part of the contract. Agents keep that order; an equal formula in another order
is a defect.

## Common rules

- **Order.** Products and sums run left to right as written. A dot product is x, then y, then z. No `pow`, no fused
  multiply-add, no `SIMD.sum()`. The GLSL uses its built-in `dot`, `cross` and `smoothstep`; that is why the GPU is
  compared within 2/255 and never by bits.
- **Refusal.** The twin throws and returns nothing. GLSL cannot throw; it clamps or falls back as stated per function.
- **Text rules.** Every public declaration has `///` with range, cost and determinism. File headers name the feature
  and the task. Files under `vc` have a guard, `highp` on every declaration, no uniform, texture, loop or include.
- **Catch.** Sources and tests use a plain `catch` on typed throws (ruled); `catch let e as T` has crashed the compiler
  of CI. In `text(of:_:)` the plain `catch` infers `ShaderSourceError`, as ResourceRegistry.swift:245 already relies on.
- **Digest.** `twin digest` `d6627d0e4263027aefb35f83f486a5e15b4521193b184b7c109a2eb35b07982b` over 264 values is a
  prediction of `r04f05_model.py`. Layout and fixtures: [data-model.md](../data-model.md).

## 0. Shared vector helper (internal, VisualCoreShaderSource/ShadingVector.swift)

```swift
/// The vector steps shared by the twins of P2 and P4, each in one fixed order.
enum ShadingVector {
    /// a.x · b.x + a.y · b.y + a.z · b.z, left to right.
    static func dot(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double {
        let xy: Double = a.x * b.x + a.y * b.y
        return xy + a.z * b.z
    }

    /// The cross product a × b.
    static func cross(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> SIMD3<Double> {
        let x: Double = a.y * b.z - a.z * b.y
        let y: Double = a.z * b.x - a.x * b.z
        let z: Double = a.x * b.y - a.y * b.x
        return SIMD3<Double>(x, y, z)
    }

    /// `v` divided by its length, or nil when the squared length is not finite or below 1e-20.
    static func unit(_ v: SIMD3<Double>) -> SIMD3<Double>? {
        let lengthSquared: Double = dot(v, v)
        guard lengthSquared.isFinite, lengthSquared >= LitShading.zeroLengthSquared else { return nil }
        return v / lengthSquared.squareRoot()
    }

    /// `v` turned about the unit `axis`: v · cos + (axis × v) · sin + axis · ((axis · v) · (1 − cos)).
    static func turned(_ v: SIMD3<Double>, axis: SIMD3<Double>, cosine: Double, sine: Double) -> SIMD3<Double> {
        let along: Double = dot(axis, v) * (1 - cosine)
        return v * cosine + cross(axis, v) * sine + axis * along
    }
}
```

## P1. Stage table (VisualCoreRendering/LitProgramTable+Stages.swift)

```swift
/// Why a stage table was refused.
public enum LitProgramTableError: Error, Sendable, Equatable {
    /// More than 64 program classes, the backdrop included; the count given.
    case tooManyClasses(Int)
    /// Two stages, or a stage and the backdrop, have this program class.
    case duplicateClass(Int)
    /// A stage did not expand: its program class, the stage and the expander's error (which names file and line).
    case expansion(programClass: Int, stage: ShaderStageKind, error: ShaderSourceError)
}

/// One program class of a lit game: its own two stages and switches. Cost: holds two texts. Deterministic.
public struct LitProgramStage: Sendable, Equatable {
    /// The program class, unique in a table.
    public let program: Int
    /// The vertex stage (unexpanded; `#include` allowed).
    public let vertex: String
    /// The vertex stage's name in error messages.
    public let vertexName: String
    /// The fragment stage (unexpanded; `#include` allowed).
    public let fragment: String
    /// The fragment stage's name in error messages.
    public let fragmentName: String
    /// The switches of both stages, for example `VariantCombination.defines`.
    public let defines: DefineSet

    /// A stage pair of class `program`; no switches by default. Nothing is checked here. Cost: O(1).
    public init(program: Int, vertex: String, vertexName: String, fragment: String, fragmentName: String,
                defines: DefineSet = .empty) {
        self.program = program
        self.vertex = vertex
        self.vertexName = vertexName
        self.fragment = fragment
        self.fragmentName = fragmentName
        self.defines = defines
    }
}

extension LitProgramSource {
    /// The most program classes of one table, 64: what the program cache holds (`ResourceRegistry.maxCachedPrograms`).
    public static let classLimit: Int = 64

    /// The sources of `stages` and `backdrop` by class, both stages expanded with the shared includes and defines.
    ///
    /// Range: 0 … 64 classes, each class once. Order of checks: the count, the first repeated class (stages in
    /// order, then the backdrop), then the expansion in the same order, vertex before fragment. Cost: two include
    /// expansions per class. Deterministic.
    public static func table(stages: [LitProgramStage], backdrop: LitBackdropProgram? = nil)
        throws(LitProgramTableError) -> [Int: LitProgramSource] {
        var all: [LitProgramStage] = stages
        if let backdrop {
            all.append(LitProgramStage(program: backdrop.program, vertex: backdrop.vertex,
                                       vertexName: backdrop.vertexName, fragment: backdrop.fragment,
                                       fragmentName: backdrop.fragmentName))
        }
        guard all.count <= classLimit else { throw .tooManyClasses(all.count) }
        var seen: Set<Int> = []
        for stage in all {
            guard seen.insert(stage.program).inserted else { throw .duplicateClass(stage.program) }
        }
        var table: [Int: LitProgramSource] = [:]
        table.reserveCapacity(all.count)
        for stage in all {
            let vertex: String = try text(of: stage, .vertex)
            let fragment: String = try text(of: stage, .fragment)
            table[stage.program] = LitProgramSource(vertex: vertex, fragment: fragment, vertexName: stage.vertexName,
                                                    fragmentName: stage.fragmentName)
        }
        return table
    }

    /// One expanded stage text, or the table error that names it.
    private static func text(of stage: LitProgramStage, _ kind: ShaderStageKind)
        throws(LitProgramTableError) -> String {
        let source: String = kind == .vertex ? stage.vertex : stage.fragment
        let name: String = kind == .vertex ? stage.vertexName : stage.fragmentName
        do {
            return try ShaderBundle.visualCoreIncludes.expand(source: source, named: name, defines: stage.defines,
                                                              precision: nil, stage: kind).text
        } catch {
            throw .expansion(programClass: stage.program, stage: kind, error: error)
        }
    }
}
```

- **Existing pieces used:** `LitProgramSource`, `LitBackdropProgram`, `lookup` and its `#error` program,
  `ShaderBundle.visualCoreIncludes`, `ShaderLibrary.expand(source:named:defines:precision:stage:)`, `DefineSet`.
  `table(programs:…)` and `lookup` keep their text.
- **Byte equality.** With `DefineSet.empty` and no precision policy, `expand` with a `DefineSet` and `expand` with a
  dictionary call the same private function with the same arguments (ShaderLibrary.swift:91–107), so each text equals
  `LitProgramSource.expandIncludes(_:named:)`, which today's merge loop uses. See research D2 for the still stages.
- **Where a compile error points:** the stage names are kept; the line is the line of the expanded text, as today.

## P2. Dispersion (VisualCoreShaderSource/DispersionShading.swift, vc/disperse.glsl)

```swift
/// Why dispersed rays were refused.
public enum DispersionError: Error, Sendable, Equatable {
    /// The incident ray is not finite, shorter than 1e-10 or longer than about 1e154.
    case incident
    /// The normal is not finite, shorter than 1e-10 or longer than about 1e154.
    case normal
    /// The ratio of this channel (0 red, 1 green, 2 blue) is outside 0.5 … 2.
    case ratio(channel: Int, value: Double)
}

/// The directions of red, green and blue light behind one facet. Unit length within 1e-12.
public struct DispersedRays: Sendable, Equatable {
    /// The direction of the red channel.
    public let red: SIMD3<Double>
    /// The direction of the green channel.
    public let green: SIMD3<Double>
    /// The direction of the blue channel.
    public let blue: SIMD3<Double>
}

/// The CPU twin of `vc/disperse.glsl`: one refraction per colour channel. It imitates how glass looks; a rule of play
/// takes its refraction from `LatticeRefraction` only.
public enum DispersionShading {
    /// The three rays of `incident` at a surface with `normal` for the index ratios outside ÷ inside per channel.
    ///
    /// Range: vector lengths 1e-10 … 1e150 (they are normalised; the normal is turned against the ray); ratios
    /// 0.5 … 2. A channel above its critical angle gives the mirror direction. Order of checks: incident, normal,
    /// ratios red to blue. Cost: O(1), at most five square roots. Deterministic. The result jumps at a
    /// critical angle.
    public static func rays(incident: SIMD3<Double>, normal: SIMD3<Double>,
                            ratios: SIMD3<Double>) throws(DispersionError) -> DispersedRays {
        guard let i: SIMD3<Double> = ShadingVector.unit(incident) else { throw .incident }
        guard var n: SIMD3<Double> = ShadingVector.unit(normal) else { throw .normal }
        for channel in 0..<3 {
            let ratio: Double = ratios[channel]
            guard ratio >= 0.5, ratio <= 2 else { throw .ratio(channel: channel, value: ratio) }
        }
        let facing: Double = ShadingVector.dot(n, i)
        if facing > 0 { n = -n }
        let c: Double = abs(facing)
        let sin2: Double = max(1 - c * c, 0)
        return DispersedRays(red: ray(i, n, c, sin2, ratios.x), green: ray(i, n, c, sin2, ratios.y),
                             blue: ray(i, n, c, sin2, ratios.z))
    }

    /// One channel: k = 1 − η · η · sin²; k ≥ 0 gives i · η + n · (η · c − √k), else i + n · (2 · c).
    private static func ray(_ i: SIMD3<Double>, _ n: SIMD3<Double>, _ c: Double, _ sin2: Double,
                            _ eta: Double) -> SIMD3<Double> {
        let k: Double = 1 - eta * eta * sin2
        guard k >= 0 else { return i + n * (2 * c) }
        let along: Double = eta * c - k.squareRoot()
        return i * eta + n * along
    }
}
```

```glsl
#ifndef VC_DISPERSE_GLSL
#define VC_DISPERSE_GLSL
// One channel; i and n are unit vectors, n against i, c = -n.i, sin2 = 1 - c*c.
highp vec3 vc_dispersedRay(highp vec3 i, highp vec3 n, highp float c, highp float sin2, highp float ratio) {
    highp float eta = clamp(ratio, 0.5, 2.0);
    highp float k = 1.0 - eta * eta * sin2;
    if (k < 0.0) { return i + n * (2.0 * c); }
    return i * eta + n * (eta * c - sqrt(k));
}
// Zero input: a zero normal passes the ray on; a zero ray leaves along the normal; both zero give (0, 0, 1).
// Vector lengths up to 1e18; beyond that the squared length overflows.
void vc_dispersedRays(highp vec3 incident, highp vec3 normal, highp vec3 ratios,
                      out highp vec3 red, out highp vec3 green, out highp vec3 blue) {
    highp float ii = dot(incident, incident);
    highp float nn = dot(normal, normal);
    if (ii < 1e-20 || nn < 1e-20) {
        highp vec3 plain = vec3(0.0, 0.0, 1.0);
        if (ii >= 1e-20) { plain = incident / sqrt(ii); } else if (nn >= 1e-20) { plain = normal / sqrt(nn); }
        red = plain;
        green = plain;
        blue = plain;
        return;
    }
    highp vec3 i = incident / sqrt(ii);
    highp vec3 n = normal / sqrt(nn);
    highp float facing = dot(n, i);
    if (facing > 0.0) { n = -n; }
    highp float c = abs(facing);
    highp float sin2 = max(1.0 - c * c, 0.0);
    red = vc_dispersedRay(i, n, c, sin2, ratios.x);
    green = vc_dispersedRay(i, n, c, sin2, ratios.y);
    blue = vc_dispersedRay(i, n, c, sin2, ratios.z);
}
#endif
```

`incident` points **into** the surface. A caller with the usual `v_toViewer` passes its negative. "Ratio" is
n(outside) ÷ n(inside): 1 / 1.52 entering glass, 1.52 leaving it. On the GPU a vector longer than 1.8e19 has an infinite
squared length and would normalise to zero, so the range ends at 1e18 there; no caller comes near it.

At exact grazing (n · i = 0) the normal cannot be turned against the ray, and it is used as given. For a ratio below 1
the normals n and −n then give different rays, in the twin and in the shader alike. A caller passes the outer normal.

## P3. Contour (VisualCoreShaderSource/ContourShading.swift, vc/contour.glsl)

```swift
/// Why a contour was refused; the associated value is the input given.
public enum ContourError: Error, Sendable, Equatable {
    /// The value is not finite or beyond ±1e12.
    case value(Double)
    /// The spacing is outside 1e-6 … 1e6.
    case spacing(Double)
    /// The half width is outside 0 … spacing ÷ 4.
    case halfWidth(Double)
    /// The footprint is negative or not finite.
    case footprint(Double)
}

/// The CPU twin of `vc/contour.glsl`: an even line at every multiple of a spacing that fades to one tone.
public enum ContourShading {
    /// The brightness 0 … 1 of the repeated line at `value`; 1 on a multiple of `spacing`.
    ///
    /// Range: see `ContourError`; all lengths in value units. The caller gives the footprint of one pixel in value
    /// units. Up to a quarter spacing the line is drawn, from half a spacing on every point has the one tone
    /// 2 · halfWidth ÷ spacing + ½. Order of checks: value, spacing, half width, footprint. Cost: O(1), no power, no
    /// square root. Deterministic. A footprint below 1e-4 spacings counts as that. On the GPU keep |value| within 512
    /// spacings and the footprint at 0.02 spacings or more; outside, the 2/255 is not promised.
    public static func value(_ value: Double, spacing: Double, halfWidth: Double,
                             footprint: Double) throws(ContourError) -> Double {
        guard value.isFinite, abs(value) <= 1e12 else { throw .value(value) }
        guard spacing >= 1e-6, spacing <= 1e6 else { throw .spacing(spacing) }
        guard halfWidth >= 0, halfWidth <= spacing * 0.25 else { throw .halfWidth(halfWidth) }
        guard footprint.isFinite, footprint >= 0 else { throw .footprint(footprint) }
        let t: Double = value / spacing + 0.5
        let distance: Double = abs(t - t.rounded(.down) - 0.5) * spacing
        let edge: Double = min(max(footprint, spacing * 1e-4), spacing * 0.5)
        let line: Double = 1 - smoothstep(halfWidth, halfWidth + edge, distance)
        let mean: Double = min((2 * halfWidth + edge) / spacing, 1)
        let flat: Double = smoothstep(0.25, 0.5, footprint / spacing)
        return line * (1 - flat) + mean * flat
    }

    /// GLSL's smoothstep: t = clamp((x − low) ÷ (high − low), 0, 1); t · t · (3 − 2 · t).
    private static func smoothstep(_ low: Double, _ high: Double, _ x: Double) -> Double {
        let t: Double = min(max((x - low) / (high - low), 0), 1)
        return t * t * (3 - 2 * t)
    }
}
```

```glsl
#ifndef VC_CONTOUR_GLSL
#define VC_CONTOUR_GLSL
highp float vc_contour(highp float value, highp float spacing, highp float halfWidth, highp float footprint) {
    highp float s = clamp(spacing, 1e-6, 1e6);
    highp float h = clamp(halfWidth, 0.0, s * 0.25);
    highp float p = max(footprint, 0.0);
    highp float d = abs(fract(value / s + 0.5) - 0.5) * s;
    highp float f = clamp(p, s * 1e-4, s * 0.5);
    highp float line = 1.0 - smoothstep(h, h + f, d);
    highp float mean = min((2.0 * h + f) / s, 1.0);
    return mix(line, mean, smoothstep(0.25, 0.5, p / s));
}
#endif
```

The upper bound `s * 0.5` of the edge is **amendment A1** of the specification: without it the tone rises to 1 for large
footprints. All figures of the specification stay (research D5).

## P4. Vertex motion (VisualCoreShaderSource/VertexMotion.swift, vc/motion.glsl)

```swift
/// Why a vertex motion was refused.
public enum VertexMotionError: Error, Sendable, Equatable {
    /// A coordinate of the centre is not finite or beyond ±1e6.
    case centre
    /// The axis is not finite or its length differs from 1 by more than 1e-9.
    case axis
    /// The angle is not finite or beyond ±1e6.
    case angle(Double)
    /// The growth is outside 1e-3 … 1e3.
    case growth(Double)
    /// A coordinate of the shift is not finite or beyond ±1e6.
    case shift
    /// The rate is not finite or beyond ±1e3.
    case rate(Double)
}

/// The CPU twins of `vc/motion.glsl`: two motions of a vertex stage, each with an exact inverse for picking.
public enum VertexMotion {
    /// A turn about an axis, a uniform growth and a shift: p′ = c + R(p − c) · g + t.
    public struct Move: Sendable, Equatable {
        /// The fixed point of the turn and the growth.
        public let centre: SIMD3<Double>
        /// The unit axis of the turn (stored normalised).
        public let axis: SIMD3<Double>
        /// The cosine and sine of the angle, computed here once; the shader's `turn`.
        public let turn: SIMD2<Double>
        /// The uniform growth, 1e-3 … 1e3.
        public let growth: Double
        /// The shift added last.
        public let shift: SIMD3<Double>

        /// A checked move; every default is rest.
        ///
        /// Range: see `VertexMotionError`; checked in the order centre, axis, angle, growth, shift. `angle` in radians,
        /// right-handed about `axis`. Cost: O(1), one sine and one cosine. Deterministic on one platform.
        public init(centre: SIMD3<Double> = .zero, axis: SIMD3<Double> = SIMD3<Double>(0, 0, 1), angle: Double = 0,
                    growth: Double = 1, shift: SIMD3<Double> = .zero) throws(VertexMotionError) {
            guard VertexMotion.isBounded(centre) else { throw .centre }
            guard let unit: SIMD3<Double> = VertexMotion.checkedAxis(axis) else { throw .axis }
            guard abs(angle) <= 1e6 else { throw .angle(angle) }
            guard growth >= 1e-3, growth <= 1e3 else { throw .growth(growth) }
            guard VertexMotion.isBounded(shift) else { throw .shift }
            self.centre = centre
            self.axis = unit
            self.turn = SIMD2<Double>(cos(angle), sin(angle))
            self.growth = growth
            self.shift = shift
        }

        /// Whether the move leaves every point bit for bit: cosine 1, sine 0, growth 1 and no shift. Cost: O(1).
        public var isRest: Bool { turn.x == 1 && turn.y == 0 && growth == 1 && shift == .zero }

        /// The moved `point`; the input itself at rest. Cost: O(1). Deterministic.
        public func position(_ point: SIMD3<Double>) -> SIMD3<Double> {
            guard !isRest else { return point }
            let v: SIMD3<Double> = ShadingVector.turned(point - centre, axis: axis, cosine: turn.x, sine: turn.y)
            return centre + v * growth + shift
        }

        /// The turned unit `normal`; the input itself without a turn (cosine 1, sine 0), as in the shader, which gets
        /// neither growth nor shift here. Cost: O(1). Deterministic.
        public func normal(_ normal: SIMD3<Double>) -> SIMD3<Double> {
            guard turn.x != 1 || turn.y != 0 else { return normal }
            return ShadingVector.turned(normal, axis: axis, cosine: turn.x, sine: turn.y)
        }

        /// The point that `position` moved to `moved`. Exact in form; the rounding grows with (|centre| + |shift|) ÷
        /// growth: within 1e-12 for lengths near 1, 9e-11 for growth 1e-3 and shift 1e3. Cost: O(1). Deterministic.
        public func original(_ moved: SIMD3<Double>) -> SIMD3<Double> {
            guard !isRest else { return moved }
            let v: SIMD3<Double> = (moved - centre - shift) / growth
            return centre + ShadingVector.turned(v, axis: axis, cosine: turn.x, sine: -turn.y)
        }
    }

    /// A twist: each point turns about an axis by rate · its height along the axis. Heights do not change.
    public struct Twist: Sendable, Equatable {
        /// A point of the axis with height 0.
        public let centre: SIMD3<Double>
        /// The unit axis (stored normalised).
        public let axis: SIMD3<Double>
        /// Radians per unit of height.
        public let rate: Double

        /// A checked twist; checked in the order centre, axis, rate. Cost: O(1). Deterministic.
        public init(centre: SIMD3<Double>, axis: SIMD3<Double>, rate: Double) throws(VertexMotionError) {
            guard VertexMotion.isBounded(centre) else { throw .centre }
            guard let unit: SIMD3<Double> = VertexMotion.checkedAxis(axis) else { throw .axis }
            guard abs(rate) <= 1e3 else { throw .rate(rate) }
            self.centre = centre
            self.axis = unit
            self.rate = rate
        }

        /// Whether the twist leaves every point bit for bit: rate 0. Cost: O(1).
        public var isRest: Bool { rate == 0 }

        /// The twisted `point`; the input itself at rest. Cost: O(1), one sine, one cosine. Deterministic on one
        /// platform.
        public func position(_ point: SIMD3<Double>) -> SIMD3<Double> {
            isRest ? point : spun(point, rate: rate)
        }

        /// The point that `position` moved to `moved`: the same twist with the negative rate. Cost: as `position`.
        public func original(_ moved: SIMD3<Double>) -> SIMD3<Double> {
            isRest ? moved : spun(moved, rate: -rate)
        }

        /// The unit normal at the twisted place of `point` for the unit `normal` there; the input itself at rest.
        /// Cost: O(1), one sine, one cosine, one square root. Deterministic on one platform.
        public func normal(_ normal: SIMD3<Double>, at point: SIMD3<Double>) -> SIMD3<Double> {
            guard !isRest else { return normal }
            let q: SIMD3<Double> = point - centre
            let angle: Double = rate * ShadingVector.dot(axis, q)
            let u: SIMD3<Double> = ShadingVector.cross(axis, q) * rate
            let m: SIMD3<Double> = normal - axis * ShadingVector.dot(u, normal)
            let turned: SIMD3<Double> = ShadingVector.turned(m, axis: axis, cosine: cos(angle), sine: sin(angle))
            return ShadingVector.unit(turned) ?? normal
        }

        /// `point` turned by `rate` · its height.
        private func spun(_ point: SIMD3<Double>, rate: Double) -> SIMD3<Double> {
            let q: SIMD3<Double> = point - centre
            let angle: Double = rate * ShadingVector.dot(axis, q)
            return centre + ShadingVector.turned(q, axis: axis, cosine: cos(angle), sine: sin(angle))
        }
    }

    /// Whether every coordinate lies within ±1e6 (false for NaN).
    static func isBounded(_ v: SIMD3<Double>) -> Bool { abs(v.x) <= 1e6 && abs(v.y) <= 1e6 && abs(v.z) <= 1e6 }

    /// `axis` normalised, or nil when its length is not 1 within 1e-9.
    static func checkedAxis(_ axis: SIMD3<Double>) -> SIMD3<Double>? {
        let length: Double = ShadingVector.dot(axis, axis).squareRoot()
        guard abs(length - 1) <= 1e-9 else { return nil }
        return axis / length
    }
}
```

The axis is stored normalised because an axis 1e-9 too long would spoil the return bound of 1e-12. `VertexMotion.swift`
imports Foundation for `sin` and `cos`.

```glsl
#ifndef VC_MOTION_GLSL
#define VC_MOTION_GLSL
// v turned about the unit axis; turn = (cosine, sine).
highp vec3 vc_motionTurned(highp vec3 v, highp vec3 axis, highp vec2 turn) {
    return v * turn.x + cross(axis, v) * turn.y + axis * (dot(axis, v) * (1.0 - turn.x));
}
highp vec3 vc_motionMove(highp vec3 p, highp vec3 centre, highp vec3 axis, highp vec2 turn, highp float growth,
                         highp vec3 shift) {
    if (turn == vec2(1.0, 0.0) && growth == 1.0 && shift == vec3(0.0)) { return p; }
    return centre + vc_motionTurned(p - centre, axis, turn) * growth + shift;
}
highp vec3 vc_motionMoveNormal(highp vec3 n, highp vec3 axis, highp vec2 turn) {
    if (turn == vec2(1.0, 0.0)) { return n; }
    return vc_motionTurned(n, axis, turn);
}
highp vec3 vc_motionTwist(highp vec3 p, highp vec3 centre, highp vec3 axis, highp float rate) {
    if (rate == 0.0) { return p; }
    highp vec3 q = p - centre;
    highp float angle = rate * dot(axis, q);
    return centre + vc_motionTurned(q, axis, vec2(cos(angle), sin(angle)));
}
highp vec3 vc_motionTwistNormal(highp vec3 n, highp vec3 p, highp vec3 centre, highp vec3 axis, highp float rate) {
    if (rate == 0.0) { return n; }
    highp vec3 q = p - centre;
    highp float angle = rate * dot(axis, q);
    highp vec3 u = cross(axis, q) * rate;
    highp vec3 m = n - axis * dot(u, n);
    return normalize(vc_motionTurned(m, axis, vec2(cos(angle), sin(angle))));
}
#endif
```

The shader gets checked uniforms (unit axis, all values in range) from the `Move` or `Twist` value. `p` is the unmoved
position in `vc_motionTwistNormal`. Normals going in are unit vectors: for a zero normal the twin of the twist returns
it, while `normalize` in the shader is undefined. Keep |rate · height| below 100 on the GPU (estimated), where the
platform's sine is still good for 2/255. A game that both moves and twists applies the twist first and
the move second; the inverse is the move's `original`, then the twist's.

## P5. Glow key and peak cap

`GlowSetting+Key.swift`, `EmissiveReference+Peak.swift` (VisualCoreEffectsGraph):

```swift
/// What the glow's threshold measures; the raw value is the `key` parameter of the `emissive` pass.
public enum GlowKey: Int, Sendable, Equatable, CaseIterable {
    /// Rec. 709 luminance, the default: saturated red, blue and magenta seldom glow.
    case luminance = 0
    /// The largest channel: every hue glows alike.
    case peak = 1
}

extension GlowSetting {
    /// The graph of ``graph(reduceFlashing:)`` with the threshold measured by `key`.
    ///
    /// Range: `.luminance` returns the existing graph unchanged, without a `key` parameter; `.peak` adds `key` 1 to the
    /// `emissive` pass and changes nothing else. With `.peak` the caller's part cap must be a peak cap
    /// (`LitShading.capPeak`) below the soft start, and the setting must have been made with that cap as
    /// `softStartAbove`: a check against a luminance cap says nothing about the peak. `encodingFields` does not hold
    /// the key; a look that uses `.peak` adds the raw value to its own encoding. Cost: O(1). Deterministic.
    public func graph(reduceFlashing: Bool, key: GlowKey) -> EffectGraphDescription
}

extension EmissiveReference {
    /// The largest channel of `rgb`. Cost: O(1). Deterministic.
    public static func peak(_ rgb: SIMD3<Double>) -> Double

    /// ``prefilter(_:threshold:knee:)`` with its level L measured by `key`; `.luminance` calls it.
    ///
    /// Range: linear light, channels ≥ 0; threshold 0 … 16; knee 0 … 1. Cost: O(1). Deterministic.
    public static func prefilter(_ rgb: SIMD3<Double>, threshold: Double, knee: Double,
                                 key: GlowKey) -> SIMD3<Double>
}
```

- **Peak branch, order:** k = knee · threshold; L = max(r, max(g, b)); soft = min(max(L − threshold + k, 0), 2 · k);
  soft = soft · soft ÷ (4 · k + 1e-5); result rgb · (max(soft, L − threshold) ÷ max(L, 1e-5)).
- **Schema:** `PassSchemas` "emissive" gains `"key": ParameterSpec([0], 0...1)`. A raw graph with a value between is
  rounded like `quality` and `tonemap` (0.5 and more is peak); outside 0 … 1 it is refused. A stored graph without the
  parameter is read as 0. Before this gate a `key` in a graph was an unknown parameter, ignored with a warning.
- **Pass:** `EffectShaders.emissivePrefilterPeak` (internal, `EffectShaders+EmissivePeak.swift`) is the existing text
  with its one level line replaced:
  `float l = dot(s, vec3(0.2126, 0.7152, 0.0722));` → `float l = max(s.r, max(s.g, s.b));`. It is built by
  replacement, so the texts cannot drift, and it is in none of the shader lists that existing tests count.
- **`EmissivePass.run`:** `(io.params["key"]?.first ?? 0).rounded() >= 1` selects the peak program, which is built on
  its first use, **before** a target is acquired, and then kept in a private optional. A build failure throws, and
  `EffectRenderer` passes the input through as for any failed pass, until it is invalidated. `init` still builds three
  programs.
- **Test switch:** `EffectRenderer.emissivePeakFragment: String?` (internal, nil by default) is handed to the
  `EmissivePass` it makes, exactly as `forceStandardPrecision` is; the pass compiles that text instead of
  `emissivePrefilterPeak`. The existing `injectedFailures` acts before the pass exists and cannot reach a program
  that is built on first use. No public line.

`LitShading+Peak.swift` (VisualCoreShaderSource) and `vc/peak.glsl`:

```swift
extension LitShading {
    /// `c · min(1, cap ÷ max(peak(c), 1e-5))`, peak the largest channel: keeps the hue.
    ///
    /// Range: finite linear RGB ≥ 0; cap 0 … 1e6. A cap that is negative or not finite counts as 0 (black). Cost: O(1).
    /// Deterministic. GPU twin `vc_capPeak` within 2/255.
    public static func capPeak(_ c: SIMD3<Double>, cap: Double) -> SIMD3<Double> {
        let limit: Double = cap.isFinite && cap > 0 ? cap : 0
        let peak: Double = max(c.x, max(c.y, c.z))
        return c * min(1, limit / max(peak, 1e-5))
    }
}
```

```glsl
#ifndef VC_PEAK_GLSL
#define VC_PEAK_GLSL
highp vec3 vc_capPeak(highp vec3 c, highp float cap) {
    highp float limit = cap > 0.0 && cap < 3.4e38 ? cap : 0.0;
    return c * min(1.0, limit / max(max(c.r, max(c.g, c.b)), 1e-5));
}
#endif
```

## P6. Breath (VisualCoreParameters/TravellingWave+Breath.swift)

```swift
extension TravellingWave {
    /// The breathing gain of an emitter, 1 + rhythm · sin(2π · beat ÷ period): `gain` with core 1, wave 0, length 1
    /// and position 0, bit for bit.
    ///
    /// Range: 1 ± |rhythm|; 1 for a period below 1 or a rhythm that is not finite. Cost: as `gain`. Deterministic.
    public static func breath(rhythm: Double, beat: Int, period: Int) -> Double {
        gain(core: 1, wave: 0, length: 1, rhythm: rhythm, position: 0, beat: beat, period: period)
    }
}
```

## Lift for the tests (guarded): one scene for lit pieces (VisualCoreRendering/LitPieceScene.swift)

```swift
#if DEBUG || VISUALCORE_AUTOMATION
/// Test support. A render scene that draws keyed lit pieces through one camera: the shared scene of vertex-stage and
/// still tests.
///
/// Lifecycle: `setup` marks the pieces for a build, `render` syncs and draws, `teardown` releases. A failed build or
/// draw releases everything and is thrown on. Cost: as `LitPartDrawing.draw`. Deterministic for deterministic closures.
@MainActor
public final class LitPieceScene: RenderScene {
    /// A fragment stage that writes opaque white, for tests that measure only where a vertex stage draws.
    public static let whiteFragment: String

    /// The camera of the next frame.
    public var camera: OrbitCamera

    /// A scene labelled `label` that draws the classes of `order` in turn on black; `programs` gives the source of a
    /// class, `uniforms(key, class, program)` binds a piece after `u_mvp` and `u_eye`. Makes no GL call. Cost: O(1).
    public init(label: String, camera: OrbitCamera, order: [Int],
                programs: @escaping (Int) -> LitProgramSource,
                uniforms: @escaping @MainActor (Int, Int, ShaderProgram) -> Void)

    /// Replaces the pieces; built on the next frame. Makes no GL call. Cost: O(1).
    public func show(_ pieces: [LitPart<Int>])

    /// The part renderers now built (0 after `teardown`). Cost: O(1).
    public var gpuParts: Int { get }

    /// Marks the pieces for a build on the new context. Throws nothing.
    public func setup(_ context: RenderContext) throws
    /// Does nothing: every frame reads the size of its context.
    public func resize(_ context: RenderContext)
    /// Binds the camera and the caller's uniforms and draws the pieces; throws what `LitPartDrawing.draw` throws.
    public func render(_ context: RenderContext, frame: FrameInfo) throws
    /// Releases every GPU object.
    public func teardown(_ context: RenderContext)
}
#endif
```

It is the common body of `AuroraGeodeMotionScene`, `LabyrinthMotionScene`, `TimeglassDeformScene` and their two
siblings (research D9). Those five keep their copies (clarification O2). The guard keeps the class
out of Release builds: only tests draw through it.

## Renderer reuse (VisualCoreRendering/LitPartDrawing.swift, edited; ruling R-reuse, FR-R04F05-013)

No public line changes. New private state, beside `renderers`:

```swift
    /// Renderers kept for the way back: per key the renderers of its other classes, all with the mesh of the key's
    /// current renderer and never of its current class. Bounded by one per class and key.
    private var spares: [Key: [Int: ShaderMeshRenderer]] = [:]
```

The loop of `sync` becomes:

```swift
        for part in parts {
            present.insert(part.key)
            let built: (renderer: ShaderMeshRenderer, programClass: Int)? = renderers[part.key]
            let sameMesh: Bool = built.map { $0.renderer.mesh == part.mesh } ?? false
            if let built, sameMesh {
                if built.programClass == part.programClass { continue }
                if let spare: ShaderMeshRenderer = spares[part.key]?.removeValue(forKey: part.programClass) {
                    spares[part.key, default: [:]][built.programClass] = built.renderer
                    renderers[part.key] = (renderer: spare, programClass: part.programClass)
                    continue
                }
            }
            // The two failure seams, `makeRenderer` and `partBuilds += 1` as today, in today's order.
            if let built {
                if sameMesh {
                    spares[part.key, default: [:]][built.programClass] = built.renderer
                } else {
                    retired.append(built.renderer)
                    retireSpares(of: part.key)
                }
            }
            renderers[part.key] = (renderer: made, programClass: part.programClass)
        }
```

- **`retireSpares(of:)`** (private) moves the spares of a key to `retired`. The loop over vanished keys calls it too.
- **`release()`** releases the spares with the renderers and retired ones, under the same generation check;
  **`forget()`** drops them without a GL call. Both are needed: a spare holds three buffers and the shared program of
  its class.
- **Never one alone.** `ShaderMeshRenderer.release()` deletes the program for every holder, so a spare is retired or
  released with all others, never released by itself.
- **Invariants.** (1) A key's current class has no spare. (2) All spares of a key have the mesh of its current renderer.
  (3) A key without a current renderer has no spare. A throw changes none of them, because the state is written after
  `makeRenderer` has returned.
- **Counts.** A swap changes neither `partBuilds` nor `programBuilds`. `gpuParts` and `retiredCount` do not count
  spares; their `///` texts say so. When a mesh changes or a key vanishes, the replaced renderer and its spares join
  `retiredCount`. One sync can therefore add more than one renderer per part: the bound in the `///` text becomes
  "0 … `retiredLimit` + the parts of one sync and their spares". The next sync past 16 still releases everything.
  `expectedBuilds(…)` holds for drawings without spares, as its callers are.
- **Seams.** `refuseBuildsForTesting` and `failAfterBuildsForTesting` refuse builds. A swap is none and passes.
- **Program cache.** A program evicted from the cache stays alive until its holder releases it
  (ResourceRegistry.swift:358), so eviction never harms a spare. **A program that another holder releases does:**
  `ShaderMeshRenderer.draw` rebuilds for a missing program or another generation, not for a released program, and
  `ShaderProgram.use()` then binds nothing. The renderer that is drawn has this limit today; a spare has it too. The
  rule stays that of the presenters: a drawing is released before any other holder of its programs (`slot.teardown`,
  then `warm.release`). The class text states it.
- **Bound.** One renderer per class that a key had with its present mesh. A highlight gives two classes. Six games also
  have a variant for the marks, so a key there can hold up to four (plain, highlight, marks, both), and switching the
  marks on gives every marked part a spare at once. `release()` (a memory warning) frees them.
- **Repeated key.** With one mesh and two classes in one list, each occurrence after the first build is a swap, not a
  build. As today, only the class of the last occurrence is drawn. The text of `update` ("built and drawn once per
  occurrence") is corrected.
- **Texts to correct:** the file header, the class text ("superseded renderers are retired"), `gpuParts`,
  `retiredCount`, `update`, `sync` and `release()`.

## Compatibility

- Added public lines only; no existing declaration, `vc` file, effect text or stored field changes. Renderer reuse
  changes when a renderer is built, never what is drawn.
- A graph without `key` encodes, compares and validates as before; only `ValidatedGraph.parameters` shows the new
  default, and nothing stores that value.
