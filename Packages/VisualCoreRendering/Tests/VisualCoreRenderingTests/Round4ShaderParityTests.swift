// Round4ShaderParityTests — feature R04-F05 T-R04F05-030 (agent D) (FR-R04F05-010; SC-R04F05-006; data-model
// specs/r04-f05-shader-variant-compilation-and-emis/data-model.md §Parity grids; research D4, D11, D12). The shader
// pieces of the feature on the GPU against their CPU twins: seven grids of 64 × 64 cells over `ParityScene`,
// `ParityRun` and `ParityGrid`, every byte within 2 of round(twin · 255).
//   - Cell (x, y) counts from the bottom left. Shader and twin compute the inputs from the same formula and the same
//     literals; the motions are bound as uniforms from the checked `Move` and `Twist` values, as a game binds them.
//   - The vertex functions are pure, so a fragment calls them; `Round4ShaderStillsTests` proves the vertex path.
//   - `cellsKeepTheirDistance` recomputes how far the cells stay from the two jumps, the critical angle of the
//     dispersion and the hard edges of the contour, so an edited grid cannot move a cell onto one.
//   - Each grid prints `PROBE round4-parity <grid> <worst>`; no GPU object leaks.
// Explicit types, plain loops, no clock, no random source.
#if os(iOS)
import Foundation
import Testing
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import VisualCoreRendering

/// The inputs of the grids, one function per input, with the GLSL of the same formula beside it.
private enum Round4Cells {
    /// Cells per side.
    static let side: Int = ParityGrid.side

    // MARK: Dispersion

    /// The facet's unit normal and the two unit tangents of its plane.
    static let normal: SIMD3<Double> = SIMD3<Double>(0.36, 0.48, 0.8)
    static let tangent: SIMD3<Double> = SIMD3<Double>(0.8, -0.6, 0)
    static let bitangent: SIMD3<Double> = SIMD3<Double>(0.48, 0.64, -0.6)
    /// The index ratios by ⌊y ÷ 3⌋ mod 4: from outside, from inside, far apart, equal.
    static let ratios: [SIMD3<Double>] = [
        SIMD3<Double>(1 / 1.50, 1 / 1.52, 1 / 1.54), SIMD3<Double>(1.50, 1.52, 1.54), SIMD3<Double>(0.5, 1, 2),
        SIMD3<Double>(1.1, 1.1, 1.1),
    ]

    /// The incident ray of cell (x, y), the angle to −normal growing with x and turning about it with y.
    static func incident(_ x: Int, _ y: Int) -> SIMD3<Double> {
        let theta: Double = (Double(x) + 0.5) * 1.55 / 64
        let phi: Double = 0.4 * Double(y)
        let around: SIMD3<Double> = tangent * cos(phi) + bitangent * sin(phi)
        return around * sin(theta) - normal * cos(theta)
    }

    /// The normal handed over: turned away from the ray in every second band of twelve rows.
    static func facet(_ y: Int) -> SIMD3<Double> { (y / 12) % 2 == 1 ? -normal : normal }

    /// The index ratios of row y.
    static func ratio(_ y: Int) -> SIMD3<Double> { ratios[(y / 3) % 4] }

    static let dispersion: String = """
        vec3 n = vec3(0.36, 0.48, 0.8);
        vec3 t = vec3(0.8, -0.6, 0.0);
        vec3 b = vec3(0.48, 0.64, -0.6);
        float theta = (float(x) + 0.5) * 1.55 / 64.0;
        float phi = 0.4 * float(y);
        vec3 i = (t * cos(phi) + b * sin(phi)) * sin(theta) - n * cos(theta);
        int band = (y / 3) % 4;
        vec3 ratios = vec3(1.1, 1.1, 1.1);
        if (band == 0) { ratios = vec3(1.0 / 1.50, 1.0 / 1.52, 1.0 / 1.54); }
        if (band == 1) { ratios = vec3(1.50, 1.52, 1.54); }
        if (band == 2) { ratios = vec3(0.5, 1.0, 2.0); }
        if ((y / 12) % 2 == 1) { n = -n; }
        vec3 red;
        vec3 green;
        vec3 blue;
        vc_dispersedRays(i, n, ratios, red, green, blue);
        vec3 ray = y % 3 == 0 ? red : (y % 3 == 1 ? green : blue);
        color = vec4(0.5 + 0.5 * ray, 1.0);
    """

    // MARK: Contour

    /// Footprint ÷ spacing by y mod 8.
    static let footprints: [Double] = [0, 0.02, 0.05, 0.2, 0.25, 0.375, 0.5, 2]
    /// Half width ÷ spacing by ⌊y ÷ 8⌋ mod 4.
    static let halfWidths: [Double] = [0, 0.05, 0.1, 0.25]

    /// The spacing of row y.
    static func spacing(_ y: Int) -> Double { y < 32 ? 1 : 0.25 }

    /// The contour's value in column x, in spacings.
    static func turns(_ x: Int) -> Double { 0.0625 * Double(x) - 1.98 }

    static let contour: String = """
        const float footprints[8] = float[8](0.0, 0.02, 0.05, 0.2, 0.25, 0.375, 0.5, 2.0);
        const float halfWidths[4] = float[4](0.0, 0.05, 0.1, 0.25);
        float s = y < 32 ? 1.0 : 0.25;
        float value = s * (0.0625 * float(x) - 1.98);
        float tone = vc_contour(value, s, s * halfWidths[(y / 8) % 4], s * footprints[y % 8]);
        color = vec4(vec3(tone), 1.0);
    """

    // MARK: Motion

    /// The point of cell (x, y), in the cube −½ … ½.
    static func point(_ x: Int, _ y: Int) -> SIMD3<Double> {
        let depth: Int = (7 * x + 3 * y) % 64
        return SIMD3<Double>(Double(x) / 63 - 0.5, Double(y) / 63 - 0.5, Double(depth) / 63 - 0.5)
    }

    /// The unit normal of cell (x, y): z by row, the angle about z by column.
    static func direction(_ x: Int, _ y: Int) -> SIMD3<Double> {
        let z: Double = (Double(y) + 0.5) / 32 - 1
        let r: Double = (1 - z * z).squareRoot()
        let a: Double = 2 * Double.pi * Double(x) / 64
        return SIMD3<Double>(r * cos(a), r * sin(a), z)
    }

    /// The four moves M0 … M3 of the data model.
    static func moves() throws -> [VertexMotion.Move] {
        [try VertexMotion.Move(),
         try VertexMotion.Move(centre: SIMD3<Double>(0.1, -0.2, 0.15), axis: SIMD3<Double>(0, 0, 1), angle: 0.9),
         try VertexMotion.Move(centre: SIMD3<Double>(0, 0.1, 0), axis: SIMD3<Double>(1, 2, 2) / 3, angle: -2.1,
                               growth: 0.6, shift: SIMD3<Double>(0.2, -0.1, 0.3)),
         try VertexMotion.Move(centre: SIMD3<Double>(-0.1, 0, 0.2), axis: SIMD3<Double>(2, -1, 2) / 3, angle: 3,
                               growth: 1.5, shift: SIMD3<Double>(-0.3, 0.2, 0))]
    }

    /// The four twists T0 … T3 of the data model.
    static func twists() throws -> [VertexMotion.Twist] {
        [try VertexMotion.Twist(centre: .zero, axis: SIMD3<Double>(0, 0, 1), rate: 0),
         try VertexMotion.Twist(centre: SIMD3<Double>(0.1, -0.2, 0.15), axis: SIMD3<Double>(0, 1, 0), rate: 1.5),
         try VertexMotion.Twist(centre: SIMD3<Double>(0, 0.1, 0), axis: SIMD3<Double>(1, 2, 2) / 3, rate: -3),
         try VertexMotion.Twist(centre: SIMD3<Double>(-0.1, 0, 0.2), axis: SIMD3<Double>(2, -1, 2) / 3, rate: 2.5)]
    }

    static let motionUniforms: String = """
    uniform vec3 u_centre[4];
    uniform vec3 u_axis[4];
    uniform vec2 u_turn[4];
    uniform float u_growth[4];
    uniform vec3 u_shift[4];
    uniform float u_rate[4];
    """
    static let pointText: String = """
        vec3 p = vec3(float(x) / 63.0 - 0.5, float(y) / 63.0 - 0.5, float((7 * x + 3 * y) % 64) / 63.0 - 0.5);
        int k = (x + y) % 4;
    """
    static let directionText: String = """
        float z = (float(y) + 0.5) / 32.0 - 1.0;
        float r = sqrt(1.0 - z * z);
        float a = 6.283185307179586 * float(x) / 64.0;
        vec3 n = vec3(r * cos(a), r * sin(a), z);
    """
    static let movePosition: String = pointText + "\n" + """
        vec3 moved = vc_motionMove(p, u_centre[k], u_axis[k], u_turn[k], u_growth[k], u_shift[k]);
        color = vec4(0.5 + 0.25 * moved, 1.0);
    """
    static let moveNormal: String = pointText + "\n" + directionText + "\n" + """
        color = vec4(0.5 + 0.5 * vc_motionMoveNormal(n, u_axis[k], u_turn[k]), 1.0);
    """
    static let twistPosition: String = pointText + "\n" + """
        color = vec4(0.5 + 0.5 * vc_motionTwist(p, u_centre[k], u_axis[k], u_rate[k]), 1.0);
    """
    static let twistNormal: String = pointText + "\n" + directionText + "\n" + """
        color = vec4(0.5 + 0.5 * vc_motionTwistNormal(n, p, u_centre[k], u_axis[k], u_rate[k]), 1.0);
    """

    // MARK: Peak cap

    /// The caps by y mod 4.
    static let caps: [Double] = [0, 0.25, 0.5, 1]

    /// The colour of cell (x, y), each channel 0 … 2.
    static func colour(_ x: Int, _ y: Int) -> SIMD3<Double> {
        SIMD3<Double>(2 * Double(x) / 63, 2 * Double(y) / 63, 2 * Double((x + y) % 64) / 63)
    }

    static let peakCap: String = """
        const float caps[4] = float[4](0.0, 0.25, 0.5, 1.0);
        vec3 c = vec3(2.0 * float(x) / 63.0, 2.0 * float(y) / 63.0, 2.0 * float((x + y) % 64) / 63.0);
        color = vec4(vc_capPeak(c, caps[y % 4]), 1.0);
    """

    // MARK: Texts and uniforms

    /// A whole fragment: `include`, the cell (x, y) from the bottom left, then `body`, which writes `color`.
    static func fragment(include: String, uniforms: String = "", body: String) -> String {
        """
        precision highp float;
        precision highp int;
        #include "\(include)"
        uniform vec2 u_resolution;
        \(uniforms)
        out vec4 color;
        void main() {
            ivec2 cell = ivec2(floor(gl_FragCoord.xy * 64.0 / u_resolution));
            int x = cell.x;
            int y = cell.y;
        \(body)
        }

        """
    }

    /// Writes a `vec3` array uniform when the program uses it.
    @MainActor static func bind(_ program: ShaderProgram, _ name: String, _ values: [SIMD3<Double>]) {
        guard program.uniforms[name] != nil else { return }
        var floats: [SIMD3<Float>] = []
        for value in values { floats.append(SIMD3<Float>(value)) }
        program.set(name, vec3Array: floats)
    }

    /// Writes the four moves.
    @MainActor static func bind(_ program: ShaderProgram, _ moves: [VertexMotion.Move]) {
        var turns: [Float] = []
        var growths: [Float] = []
        for move in moves {
            turns += [Float(move.turn.x), Float(move.turn.y)]
            growths.append(Float(move.growth))
        }
        bind(program, "u_centre", moves.map { $0.centre })
        bind(program, "u_axis", moves.map { $0.axis })
        bind(program, "u_shift", moves.map { $0.shift })
        program.setIfPresent("u_turn", vec2Floats: turns)
        program.setIfPresent("u_growth", floats: growths)
    }

    /// Writes the four twists.
    @MainActor static func bind(_ program: ShaderProgram, _ twists: [VertexMotion.Twist]) {
        bind(program, "u_centre", twists.map { $0.centre })
        bind(program, "u_axis", twists.map { $0.axis })
        program.setIfPresent("u_rate", floats: twists.map { Float($0.rate) })
    }
}

@Suite("Round4ShaderParityTests", .serialized) @MainActor
struct Round4ShaderParityTests {
    /// The largest allowed difference between a GPU byte and round(twin · 255).
    static let toleranceBytes: Int = 2

    /// Draws `fragment` once, compares every cell with `expected` (0 … 1, row 0 at the bottom) and prints the probe.
    private static func check(_ grid: String, _ fragment: String,
                              uniforms: @escaping @MainActor (ShaderProgram) -> Void = { _ in },
                              expected: (_ x: Int, _ y: Int) throws -> SIMD3<Double>) throws {
        let side: Int = Round4Cells.side
        let table: [SIMD3<Int>] = try ParityGrid.expectedTable(grid: side, expected)
        var distinct: Set<SIMD3<Int>> = []
        for bytes in table { distinct.insert(bytes) }
        #expect(distinct.count > 16, "\(grid): the expected picture is not flat (\(distinct.count) colours)")
        var worst: Int?
        var problems: [String] = []
        let leaked: Int = try ParityRun.draw([grid], side: side, scene: { (name: String) -> ParityScene in
            ParityScene(fragment: fragment, name: "round4-\(name).frag", setUniforms: uniforms)
        }, inspect: { (name: String, frame: ParityFrame) in
            let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
                pixels: frame.pixels, width: frame.width, height: frame.height, grid: side, expected: table,
                tolerance: toleranceBytes, name: name, probe: "round4-parity \(name)", issues: frame.issues)
            worst = result.worst
            problems = result.problems
        })
        #expect(worst != nil, "\(grid): the grid was compared")
        #expect(problems.isEmpty, "\(problems)")
        #expect(leaked == 0, "\(grid): \(leaked) leaked GPU objects")
    }

    @Test func dispersion() throws {
        let text: String = Round4Cells.fragment(include: "vc/disperse.glsl", body: Round4Cells.dispersion)
        try Self.check("dispersion", text) { (x: Int, y: Int) in
            let rays: DispersedRays = try DispersionShading.rays(
                incident: Round4Cells.incident(x, y), normal: Round4Cells.facet(y), ratios: Round4Cells.ratio(y))
            let ray: SIMD3<Double> = y % 3 == 0 ? rays.red : (y % 3 == 1 ? rays.green : rays.blue)
            return SIMD3<Double>(repeating: 0.5) + ray * 0.5
        }
    }

    @Test func contour() throws {
        let text: String = Round4Cells.fragment(include: "vc/contour.glsl", body: Round4Cells.contour)
        try Self.check("contour", text) { (x: Int, y: Int) in
            let s: Double = Round4Cells.spacing(y)
            let tone: Double = try ContourShading.value(
                s * Round4Cells.turns(x), spacing: s, halfWidth: s * Round4Cells.halfWidths[(y / 8) % 4],
                footprint: s * Round4Cells.footprints[y % 8])
            return SIMD3<Double>(repeating: tone)
        }
    }

    @Test func movePosition() throws {
        let moves: [VertexMotion.Move] = try Round4Cells.moves()
        let text: String = Round4Cells.fragment(include: "vc/motion.glsl", uniforms: Round4Cells.motionUniforms,
                                                body: Round4Cells.movePosition)
        try Self.check("move-position", text, uniforms: { Round4Cells.bind($0, moves) }) { (x: Int, y: Int) in
            let moved: SIMD3<Double> = moves[(x + y) % 4].position(Round4Cells.point(x, y))
            return SIMD3<Double>(repeating: 0.5) + moved * 0.25
        }
    }

    @Test func moveNormal() throws {
        let moves: [VertexMotion.Move] = try Round4Cells.moves()
        let text: String = Round4Cells.fragment(include: "vc/motion.glsl", uniforms: Round4Cells.motionUniforms,
                                                body: Round4Cells.moveNormal)
        try Self.check("move-normal", text, uniforms: { Round4Cells.bind($0, moves) }) { (x: Int, y: Int) in
            let turned: SIMD3<Double> = moves[(x + y) % 4].normal(Round4Cells.direction(x, y))
            return SIMD3<Double>(repeating: 0.5) + turned * 0.5
        }
    }

    @Test func twistPosition() throws {
        let twists: [VertexMotion.Twist] = try Round4Cells.twists()
        let text: String = Round4Cells.fragment(include: "vc/motion.glsl", uniforms: Round4Cells.motionUniforms,
                                                body: Round4Cells.twistPosition)
        try Self.check("twist-position", text, uniforms: { Round4Cells.bind($0, twists) }) { (x: Int, y: Int) in
            let moved: SIMD3<Double> = twists[(x + y) % 4].position(Round4Cells.point(x, y))
            return SIMD3<Double>(repeating: 0.5) + moved * 0.5
        }
    }

    @Test func twistNormal() throws {
        let twists: [VertexMotion.Twist] = try Round4Cells.twists()
        let text: String = Round4Cells.fragment(include: "vc/motion.glsl", uniforms: Round4Cells.motionUniforms,
                                                body: Round4Cells.twistNormal)
        try Self.check("twist-normal", text, uniforms: { Round4Cells.bind($0, twists) }) { (x: Int, y: Int) in
            let turned: SIMD3<Double> = twists[(x + y) % 4].normal(Round4Cells.direction(x, y),
                                                                  at: Round4Cells.point(x, y))
            return SIMD3<Double>(repeating: 0.5) + turned * 0.5
        }
    }

    @Test func peakCap() throws {
        let text: String = Round4Cells.fragment(include: "vc/peak.glsl", body: Round4Cells.peakCap)
        try Self.check("peak-cap", text) { (x: Int, y: Int) in
            LitShading.capPeak(Round4Cells.colour(x, y), cap: Round4Cells.caps[y % 4])
        }
    }

    @Test func cellsKeepTheirDistance() throws {
        // The dispersion jumps where k = 1 − η² · sin² is 0; there the shader and the twin may take other branches.
        var closest: Double = .infinity
        var beyond: [Int] = [0, 0, 0]
        var mirrored: [Int] = [0, 0, 0]
        for y in 0..<Round4Cells.side {
            for x in 0..<Round4Cells.side {
                let i: SIMD3<Double> = Round4Cells.incident(x, y)
                let n: SIMD3<Double> = Round4Cells.normal
                let c: Double = i.x * n.x + i.y * n.y + i.z * n.z
                let ratio: SIMD3<Double> = Round4Cells.ratio(y)
                let rays: DispersedRays = try DispersionShading.rays(incident: i, normal: Round4Cells.facet(y),
                                                                     ratios: ratio)
                let directions: [SIMD3<Double>] = [rays.red, rays.green, rays.blue]
                let mirror: SIMD3<Double> = i - n * (2 * c)
                for channel in 0..<3 {
                    let eta: Double = ratio[channel]
                    let k: Double = 1 - eta * eta * (1 - c * c)
                    closest = min(closest, abs(k))
                    if k < 0 { beyond[channel] += 1 }
                    let gap: SIMD3<Double> = directions[channel] - mirror
                    let largest: Double = max(abs(gap.x), max(abs(gap.y), abs(gap.z)))
                    if largest < 1e-9 { mirrored[channel] += 1 }
                }
            }
        }
        #expect(closest >= 0.00108, "the smallest |k| is \(closest)")
        #expect(beyond == [799, 799, 1_445], "totally reflected cells per channel: \(beyond)")
        #expect(mirrored == beyond, "the twin mirrors exactly those: \(mirrored)")

        // The contour's edge is hard at a footprint of 0: no cell within 0.005 spacings of a line's border.
        var nearest: Double = .infinity
        for x in 0..<Round4Cells.side {
            let t: Double = Round4Cells.turns(x) + 0.5
            let distance: Double = abs(t - t.rounded(.down) - 0.5)
            for halfWidth in Round4Cells.halfWidths { nearest = min(nearest, abs(distance - halfWidth)) }
        }
        #expect(nearest >= 0.005 - 1e-9, "the nearest hard edge is \(nearest) spacings away")
    }
}
#endif
