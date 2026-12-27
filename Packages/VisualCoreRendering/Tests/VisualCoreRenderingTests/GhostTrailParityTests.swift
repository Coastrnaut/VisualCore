// GhostTrailParityTests — R03-G20-05 lift T-R03G2005-006 (agent A) (clarify Q1; contracts/ghost-trail.md §Tests): the
// echo-stack weights of vc/ghosttrail.glsl equal the CPU twin GhostTrail (VisualCoreShaderSource) through the real
// OpenGL ES → ANGLE → Metal path. Two 64 × 64 grids, each cell's inputs a formula of its (x, y) shared by shader and
// twin, drawn by the shared `ParityRun` and read by the shared `ParityGrid`:
//   - weights: red the weight at age 10 · x/63, life 6 on even and 8 on odd rows, curve 1.5, floor 0.35 and opacity
//     (0.85, 1, 1.15)[y mod 3]; green the presence and blue the past weight of tick ⌊x ÷ 8⌋ at the present 8 · y/63.
//     Within 2/255 per channel; prints one `PROBE ghost-parity <worst>` line.
//   - ticks: cell k = 64 · y + x, reduced to m = k mod 726: tick m ÷ 6 of 121, a rising stack (origin 1.60, pitch
//     0.25, offset ±0.10) for even and a falling one (0.20, −0.5, ±0.12) for odd ⌊m ÷ 3⌋, offset −, 0 or + by m mod 3.
//     Every channel holds vc_ghostTick ÷ 128, byte-equal to the twin's tick.
// No GPU object is left after either draw. No clock, no random source.
#if os(iOS)
import VisualCoreShaderSource
import VisualCoreTestSupport
import XCTest
@testable import VisualCoreRendering

/// The GPU echo-stack weights against their CPU twin (see the file header).
@MainActor
final class GhostTrailParityTests: XCTestCase {
    /// Cells per side, 64.
    static let grid: Int = ParityGrid.side
    /// The largest allowed difference between a weight's byte and the rounded CPU value.
    static let toleranceBytes: Int = 2
    /// The ticks of the band grid and its cells before the pattern repeats: 121 ticks, two stacks, three offsets.
    static let ticks: Int = 121
    static let pattern: Int = 726

    /// The fragment of the weights grid.
    static let weights: String = """
        precision highp float;
        #include "vc/ghosttrail.glsl"
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            vec2 cell = floor(gl_FragCoord.xy * \(Double(grid)) / u_resolution);
            int row = int(cell.y + 0.5);
            float age = 10.0 * cell.x / 63.0;
            float life = row % 2 == 0 ? 6.0 : 8.0;
            float opacity = row % 3 == 0 ? 0.85 : (row % 3 == 1 ? 1.0 : 1.15);
            float tick = floor(cell.x / 8.0);
            float present = 8.0 * cell.y / 63.0;
            color = vec4(vc_ghostWeight(age, life, 1.5, 0.35, opacity), vc_ghostPresence(tick, present),
                         vc_ghostPast(tick, present), 1.0);
        }
        """

    /// The twin of cell (x, y) of the weights grid.
    static func weightsTwin(_ x: Int, _ y: Int) -> SIMD3<Double> {
        let opacities: [Double] = [0.85, 1, 1.15]
        let present: Double = 8 * Double(y) / 63
        let weight: Double = GhostTrail.weight(age: 10 * Double(x) / 63, life: y % 2 == 0 ? 6 : 8, curve: 1.5,
                                               ghostFloor: 0.35, opacity: opacities[y % 3])
        return SIMD3<Double>(weight, GhostTrail.presence(tick: x / 8, present: present),
                             GhostTrail.past(tick: x / 8, present: present))
    }

    /// The fragment of the ticks grid.
    static let bands: String = """
        precision highp float;
        precision highp int;
        #include "vc/ghosttrail.glsl"
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            ivec2 cell = ivec2(floor(gl_FragCoord.xy * \(Double(grid)) / u_resolution));
            int m = (cell.y * \(grid) + cell.x) % \(pattern);
            float tick = float(m / 6);
            float side = float(m % 3 - 1);
            float found = (m / 3) % 2 == 0
                ? vc_ghostTick(1.60 + 0.25 * tick + 0.10 * side, 1.60, 0.25)
                : vc_ghostTick(0.20 - 0.5 * tick + 0.12 * side, 0.20, -0.5);
            color = vec4(vec3(found / 128.0), 1.0);
        }
        """

    /// The twin's tick of cell (x, y) of the ticks grid.
    static func bandTwin(_ x: Int, _ y: Int) -> Int {
        let m: Int = (y * grid + x) % pattern
        let tick: Double = Double(m / 6)
        let side: Double = Double(m % 3 - 1)
        if (m / 3) % 2 == 0 {
            return GhostTrail.tick(at: 1.60 + 0.25 * tick + 0.10 * side, origin: 1.60, pitch: 0.25)
        }
        return GhostTrail.tick(at: 0.20 - 0.5 * tick + 0.12 * side, origin: 0.20, pitch: -0.5)
    }

    /// Draws `fragment` as one grid and returns its largest byte difference from `table`; a frame with an issue, a
    /// cell that was not compared or a leaked GPU object fails the test.
    static func worst(_ fragment: String, name: String, table: [SIMD3<Int>]) throws -> Int {
        var worst: Int = 255
        var frames: Int = 0
        let leaked: Int = try ParityRun.draw([0], side: grid, scene: { (_: Int) -> ParityScene in
            ParityScene(fragment: fragment, name: "\(name).frag", setUniforms: { (_: ShaderProgram) -> Void in })
        }, inspect: { (_: Int, frame: ParityFrame) -> Void in
            frames += 1
            XCTAssertTrue(frame.issues.isEmpty, "\(name): \(frame.issues)")
            guard ParityGrid.covers(pixels: frame.pixels, width: frame.width, height: frame.height, grid: grid) else {
                XCTFail("\(name): \(frame.width) × \(frame.height) pixels, \(frame.pixels.count) bytes")
                return
            }
            let result: (worst: Int, cells: Int) = ParityGrid.worstError(
                pixels: frame.pixels, width: frame.width, height: frame.height, grid: grid, expected: table)
            XCTAssertEqual(result.cells, grid * grid, "\(name): every cell is compared")
            worst = result.worst
        })
        XCTAssertEqual(frames, 1, name)
        XCTAssertEqual(leaked, 0, "\(name): leaked GPU objects")
        return worst
    }

    /// Weight, presence and past weight equal the twin within 2/255; prints `PROBE ghost-parity <worst>`.
    func testGhostWeightsMatchTheTwin() throws {
        XCTAssertTrue(ShaderBundle.visualCoreIncludes.contains("vc/ghosttrail.glsl"), "vc/ghosttrail.glsl is bundled")
        let table: [SIMD3<Int>] = ParityGrid.expectedTable(grid: Self.grid) { (cx: Int, cy: Int) -> SIMD3<Double> in
            Self.weightsTwin(cx, cy)
        }
        let worst: Int = try Self.worst(Self.weights, name: "ghost-weights", table: table)
        print("PROBE ghost-parity \(worst)")
        XCTAssertLessThanOrEqual(worst, Self.toleranceBytes)
    }

    /// The GPU band rule finds the twin's tick in every cell, byte for byte; every tick of both stacks is drawn.
    func testGhostTicksAreByteEqual() throws {
        var seen: Set<Int> = []
        for cell in 0..<Self.pattern {
            let tick: Int = Self.bandTwin(cell % Self.grid, cell / Self.grid)
            XCTAssertEqual(tick, cell / 6, "cell \(cell): the twin's tick")
            seen.insert(tick)
        }
        XCTAssertEqual(seen.count, Self.ticks, "every tick has a cell")
        let table: [SIMD3<Int>] = ParityGrid.expectedTable(grid: Self.grid) { (cx: Int, cy: Int) -> SIMD3<Double> in
            SIMD3<Double>(repeating: Double(Self.bandTwin(cx, cy)) / 128)
        }
        let worst: Int = try Self.worst(Self.bands, name: "ghost-ticks", table: table)
        XCTAssertEqual(worst, 0, "a tick differs from the twin")
    }
}
#endif
