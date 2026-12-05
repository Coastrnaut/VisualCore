// RippleClockworkLookParityTests — feature R03-G02-05 T-R03G0205-013 (agent E) (FR-R03G0205-001, FR-R03G0205-004;
// SC-R03G0205-001; US1 AC2; research D2, D6; contracts/look.md). The GLSL shading function `rc_shade` of
// `RippleClockworkShaders.shadingFunction` equals its CPU twin `ClockShading.shade` within 2/255 per channel:
//   - a 64 × 64 grid per part class at the tier-0 look: path (role path, cyan), particle (white), node (green),
//     ring (gear gold), matte (volume red) and the ripple sheet at normalised heights s = −1, 0 and 1; plus the ring at
//     the tier-3 look (iridescence off). Cell (x, y): normal angle a = π/2 · x/63, view angle b = π/2 · y/63,
//     n = (sin a, 0, cos a), v = (0, sin b, cos b); the shader derives the cell from `gl_FragCoord` exactly like the
//     CPU loop. Every cell is compared; each grid prints `PROBE look-parity <class> <maxError>` and leaves 0 leaked GPU
//     objects after destroy.
//   - `ClockColorRole.linear` equals `RippleClockworkGeometryDrawing.color(_:)` for every role (within 1e-12).
// `FullScreenShaderScene` binds only float `u_<name>` parameters, and the look uniforms are vec2/vec3, so the grid is
// drawn by a small full-screen scene of this file that compiles the same way (FullScreenShaderScene.vertexSource,
// the VisualCore include library) and binds the look with `RippleClockworkShaders.setLookUniforms` (the pattern of
// Harmonic Helix's parity test, R03-G01-05).
// R03-G04-09 T-R03G0409-009 (agent F): that scene is the shared `ParityScene` (VisualCoreRendering) with
// `setLookUniforms` as its uniform closure; the cell angles are `ParityGrid.normal`/`toViewer` and the per-pixel
// comparison is `ParityGrid.covers`/`worstError` (VisualCoreTestSupport). Cases, PROBE lines and bounds unchanged.
// R03-G05-05 T-R03G0505-035 (agent I) (CLAUDE.md rule 13): the fragment's cell preamble is the shared
// `ParityGrid.glslCellPreamble(grid:)`, the byte table the shared `ParityGrid.expectedTable(grid:_:)` and the draw the
// shared `ParityRun.draw` (one host per grid, as before); fragment sources, cases, bounds and PROBE values unchanged.
#if os(iOS)
import CVisualCoreGL
import Foundation
import RippleClockworkScene
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import RippleClockworkExperience

@Suite(.serialized) @MainActor struct RippleClockworkLookParityTests {
    /// Cells per side (`ParityGrid.side`).
    static let grid: Int = ParityGrid.side

    /// The surface normal of grid column `x` (`ParityGrid.normal`; the input tests read it here).
    static func normal(_ x: Int) -> SIMD3<Double> {
        ParityGrid.normal(x)
    }

    /// The direction to the viewer of grid row `y` (`ParityGrid.toViewer`; the input tests read it here).
    static func toViewer(_ y: Int) -> SIMD3<Double> {
        ParityGrid.toViewer(y)
    }
    /// The largest allowed difference between a GPU byte and round(twin × 255).
    static let toleranceBytes: Int = 2

    /// One parity case: a printed name, the part class, its role colour (linear RGB), the sheet height s and the
    /// look tier.
    struct ParityCase: Sendable {
        let name: String
        let partClass: ClockPartClass
        let role: SIMD3<Double>
        let sheet: Double
        let tier: Int
    }

    /// The nine grids: each class at tier 0 (the sheet at s = −1, 0, 1), and the ring at tier 3 (iridescence off).
    /// The sheet's role is replaced by the spectrum colour in both shaders; the gear role is passed to prove it.
    static let cases: [ParityCase] = [
        ParityCase(name: "path", partClass: .path, role: ClockColorRole.path.linear, sheet: 0, tier: 0),
        ParityCase(name: "particle", partClass: .particle, role: ClockColorRole.particle.linear, sheet: 0, tier: 0),
        ParityCase(name: "node", partClass: .node, role: ClockColorRole.node.linear, sheet: 0, tier: 0),
        ParityCase(name: "ring", partClass: .ring, role: ClockColorRole.gear.linear, sheet: 0, tier: 0),
        ParityCase(name: "matte", partClass: .matte, role: ClockColorRole.volume.linear, sheet: 0, tier: 0),
        ParityCase(name: "sheet-m1", partClass: .sheet, role: ClockColorRole.gear.linear, sheet: -1, tier: 0),
        ParityCase(name: "sheet-0", partClass: .sheet, role: ClockColorRole.gear.linear, sheet: 0, tier: 0),
        ParityCase(name: "sheet-p1", partClass: .sheet, role: ClockColorRole.gear.linear, sheet: 1, tier: 0),
        ParityCase(name: "ring-tier3", partClass: .ring, role: ClockColorRole.gear.linear, sheet: 0, tier: 3),
    ]

    /// The `RC_CLASS` code of `partClass` (research D2): 0 path, 1 particle, 2 node, 3 ring, 4 matte, 5 sheet.
    static func classCode(_ partClass: ClockPartClass) -> Int {
        switch partClass {
        case .path: return 0
        case .particle: return 1
        case .node: return 2
        case .ring: return 3
        case .matte: return 4
        case .sheet: return 5
        }
    }

    /// The parity scene drawing `fragment` (named `name`) with `look` bound for `partClass` (the shared
    /// `ParityScene` with `RippleClockworkShaders.setLookUniforms`).
    static func scene(fragment: String, name: String, look: ClockLook, partClass: ClockPartClass) -> ParityScene {
        ParityScene(fragment: fragment, name: name, setUniforms: { (program: ShaderProgram) -> Void in
            RippleClockworkShaders.setLookUniforms(program, look: look, partClass: partClass)
        })
    }

    /// The parity fragment of `parityCase`: the shared header and shading function, then a main that derives the
    /// cell from `gl_FragCoord` and writes `rc_shade` of the class, role, the cell's normal and view, and s.
    static func fragment(_ parityCase: ParityCase) -> String {
        let role: SIMD3<Double> = parityCase.role
        let roleLiteral: String = GLSLLiteral.vec3(role)
        let code: Int = classCode(parityCase.partClass)
        let sheet: String = GLSLLiteral.float(parityCase.sheet)
        let main: String = ParityGrid.glslCellPreamble(grid: grid) + """
            vec3 o = rc_shade(\(code), \(roleLiteral), n, v, \(sheet));
            color = vec4(clamp(o, 0.0, 1.0), 1.0);
        }
        """
        return RippleClockworkShaders.header + "\n" + RippleClockworkShaders.shadingFunction + "\n" + main
    }

    /// Draws `scene` into a 64 × 64 point view on its own host (the shared `ParityRun.draw` of one scene); returns the
    /// RGBA8 pixels (bottom row first) and the pixel size, after checking for a drawn frame, no scene or host error
    /// and no leaked GPU object.
    static func render(_ scene: ParityScene,
                       name: String) throws -> (pixels: [UInt8], width: Int, height: Int) {
        var drawn: (pixels: [UInt8], width: Int, height: Int) = ([], 0, 0)
        let leaked: Int = try ParityRun.draw([scene], side: grid, scene: { (one: ParityScene) -> ParityScene in
            one
        }, inspect: { (_: ParityScene, frame: ParityFrame) -> Void in
            #expect(frame.issues.isEmpty, "\(name): \(frame.issues)")
            drawn = (frame.pixels, frame.width, frame.height)
        })
        #expect(leaked == 0, "\(name): leaked GPU objects")
        return drawn
    }

    /// The expected bytes of every cell, row-major from cell row 0 (the bottom row, as `gl_FragCoord`).
    static func expectedTable(_ parityCase: ParityCase, look: ClockLook) -> [SIMD3<Int>] {
        ParityGrid.expectedTable(grid: grid) { (cx: Int, cy: Int) -> SIMD3<Double> in
            ClockShading.shade(parityCase.partClass, role: parityCase.role, normal: ParityGrid.normal(cx),
                               toViewer: ParityGrid.toViewer(cy), look: look, sheet: parityCase.sheet)
        }
    }

    // MARK: - T-R03G0205-013

    @Test func shadingMatchesTheTwinOnEveryCell() throws {
        for parityCase in Self.cases {
            let look: ClockLook = try ClockLookTable.standard.tier(parityCase.tier)
            let scene: ParityScene = Self.scene(fragment: Self.fragment(parityCase),
                                                name: "rc-parity-\(parityCase.name).frag", look: look,
                                                partClass: parityCase.partClass)
            let (pixels, w, h) = try Self.render(scene, name: parityCase.name)
            let covered: Bool = ParityGrid.covers(pixels: pixels, width: w, height: h, grid: Self.grid)
            #expect(covered, "\(parityCase.name): \(w) × \(h) pixels, \(pixels.count) bytes")
            guard covered else { continue }
            let table: [SIMD3<Int>] = Self.expectedTable(parityCase, look: look)
            let compared: (worst: Int, cells: Int) = ParityGrid.worstError(pixels: pixels, width: w, height: h,
                                                                           grid: Self.grid, expected: table)
            let worst: Int = compared.worst
            print("PROBE look-parity \(parityCase.name) \(worst)")
            #expect(compared.cells == Self.grid * Self.grid, "\(parityCase.name): every cell is compared")
            #expect(worst <= Self.toleranceBytes, "\(parityCase.name): max error \(worst)/255")
        }
    }

    @Test func colourRolesEqualTheUnlitDrawing() {
        let roles: [ClockColorRole] = [.path, .gear, .node, .volume, .particle]
        for role in roles {
            let linear: SIMD3<Double> = role.linear
            let drawn: Vec4 = RippleClockworkGeometryDrawing.color(role)
            let delta: Double = max(abs(linear.x - drawn.x), max(abs(linear.y - drawn.y), abs(linear.z - drawn.z)))
            #expect(delta <= 1e-12, "\(role): linear \(linear) vs drawing (\(drawn.x), \(drawn.y), \(drawn.z))")
        }
    }
}
#endif
