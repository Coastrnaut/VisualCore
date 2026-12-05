// GradientLocksmithLookParityTests — feature R03-G06-05 T-R03G0605-012 (agent F) (FR-R03G0605-001, 002, 005, 006,
// 007; SC-R03G0605-001, SC-R03G0605-007; US1; research D2; contracts/look.md). The GLSL shading of
// `GradientLocksmithShaders` equals its CPU twin `LockShading` within 2/255 per channel:
//   - `lock_shade(cls, n, v, hue, arc, beat)` equals `LockShading.color(class:normal:toViewer:look:hue:arc:beat:)` on a
//     64 × 64 grid per case at the tier-0 look of `LockLookTable.standard`: glass at hues 0, 3, 7 and 11; silver;
//     gold; stem; ring and dim at hues 0, 4 and 8; belt at beats 0 and 120; hubOpen; hubClosed. Cell (x, y): the
//     shared `ParityGrid.normal(x)` and `ParityGrid.toViewer(y)` (normal angle π/2 · x/63 about y, view angle
//     π/2 · y/63 about x), arc fraction s = (x + y) ÷ 126 (0 … 1, so the belt's travelling pulse of length 0.25
//     crosses the grid four times); the shader derives the cell from `gl_FragCoord` by the shared
//     `ParityGrid.glslCellPreamble(grid:)`.
//   - `lock_backdrop(q)` equals the sRGB encoding of `LockShading.backdrop(q:look:)` (the linear
//     `RadialGradient.color(at:)` of the look's backdrop) on the same grid with q = 1.5 · s (0 … 1.5, past the
//     gradient's radius 1, so its clamp is exercised).
//   Every grid goes through the shared `ParityRun.draw` (one host, each `ParityScene` replacing the previous one,
//   bound with `GradientLocksmithShaders.setLookUniforms`) and `ParityGrid.inspect`, which prints
//   `PROBE look-parity <case> <maxError>`; the host is destroyed with 0 leaked GPU objects. Every class of
//   `LockPartClass` and the backdrop have a grid.
//   - the look-table digest is 64 lowercase hex digits, stable across reads, printed as `PROBE look-digest <hex>` (the
//     lead pins it, T-R03G0605-020; look-27 and look-26 must print the same value).
// The parity fragment is `GradientLocksmithShaders.header`, `GradientLocksmithShaders.shadingFunction` and a `main` of
// the shared cell preamble, the case's call and the clamped colour; the class, hue and beat are literals of the test
// fragment, so the per-draw uniforms of the lit drawing are not needed. The four programs and the backdrop fragment
// are checked to call those same functions, so the grids test what the drawing draws. Explicit types, plain loops.
#if os(iOS)
import Foundation
import GradientLocksmithCore
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import GradientLocksmithExperience
@testable import GradientLocksmithScene

@Suite(.serialized) @MainActor struct GradientLocksmithLookParityTests {
    /// Cells per side (the shared `ParityGrid.side`, 64).
    static let grid: Int = ParityGrid.side
    /// The largest allowed difference between a GPU byte and round(twin × 255).
    static let toleranceBytes: Int = 2
    /// The arc fraction of cell (x, y) is (x + y) ÷ `arcDivisor` (0 … 1).
    static let arcDivisor: Double = 126
    /// The backdrop's q of cell (x, y) is `backdropReach` × the arc fraction (0 … 1.5).
    static let backdropReach: Double = 1.5
    /// The raw value of the backdrop in the seen-class set (one past the nine part classes).
    static let backdropSlot: Int = 9
    /// The GLSL shading function of the programs (research D2; GLSL ES reserves the gl_ prefix, so `lock_`).
    static let shadeFunction: String = "lock_shade"
    /// The GLSL backdrop function of the backdrop fragment.
    static let backdropFunction: String = "lock_backdrop"
    /// The tier of every grid.
    static let tier: Int = 0

    /// The nine part classes of `LockPartClass` (raw values 0 … 8), each of which needs a grid.
    static let classes: [LockPartClass] = [.glass, .silver, .gold, .stem, .ring, .dim, .belt, .hubOpen, .hubClosed]

    /// One parity case: a printed name, the part class (nil for the backdrop), the hue step and the beat.
    struct ParityCase: Sendable {
        let name: String
        let partClass: LockPartClass?
        let hue: Int
        let beat: Int
    }

    /// The 18 grids (see the file header).
    static let cases: [ParityCase] = {
        var out: [ParityCase] = []
        for hue in [0, 3, 7, 11] {
            out.append(ParityCase(name: "glass-h\(hue)", partClass: .glass, hue: hue, beat: 0))
        }
        out.append(ParityCase(name: "silver", partClass: .silver, hue: 0, beat: 0))
        out.append(ParityCase(name: "gold", partClass: .gold, hue: 0, beat: 0))
        out.append(ParityCase(name: "stem", partClass: .stem, hue: 0, beat: 0))
        for hue in [0, 4, 8] {
            out.append(ParityCase(name: "ring-h\(hue)", partClass: .ring, hue: hue, beat: 0))
        }
        for hue in [0, 4, 8] {
            out.append(ParityCase(name: "dim-h\(hue)", partClass: .dim, hue: hue, beat: 0))
        }
        for beat in [0, 120] {
            out.append(ParityCase(name: "belt-b\(beat)", partClass: .belt, hue: 0, beat: beat))
        }
        out.append(ParityCase(name: "hubOpen", partClass: .hubOpen, hue: 0, beat: 0))
        out.append(ParityCase(name: "hubClosed", partClass: .hubClosed, hue: 0, beat: 0))
        out.append(ParityCase(name: "backdrop", partClass: nil, hue: 0, beat: 0))
        return out
    }()

    /// The statements of `parityCase`'s `main` after the shared cell preamble: the arc fraction s and `vec3 o`.
    static func statements(_ parityCase: ParityCase) -> String {
        let call: String
        if let partClass = parityCase.partClass {
            call = "\(shadeFunction)(\(partClass.rawValue), n, v, \(GLSLLiteral.float(Double(parityCase.hue))), s, "
                + "\(GLSLLiteral.float(Double(parityCase.beat))))"
        } else {
            call = "\(backdropFunction)(\(GLSLLiteral.float(backdropReach)) * s)"
        }
        return """
            float s = (cell.x + cell.y) / \(GLSLLiteral.float(arcDivisor));
            vec3 o = \(call);

        """
    }

    /// The parity fragment of `parityCase`: the shaders' header and shading function, then a main of the shared cell
    /// preamble (the cell from `gl_FragCoord`, its normal n and view v), the case's statements and the clamped colour.
    static func fragment(_ parityCase: ParityCase) -> String {
        let main: String = ParityGrid.glslCellPreamble(grid: grid) + statements(parityCase) + """
            color = vec4(clamp(o, 0.0, 1.0), 1.0);
        }
        """
        return GradientLocksmithShaders.header + "\n" + GradientLocksmithShaders.shadingFunction + "\n" + main
    }

    /// The expected sRGB colour 0 … 1 of cell (`cx`, `cy`): the twin's shading, or the encoded linear backdrop.
    static func twin(_ parityCase: ParityCase, cx: Int, cy: Int, look: LockLook) -> SIMD3<Double> {
        let s: Double = Double(cx + cy) / arcDivisor
        guard let partClass = parityCase.partClass else {
            return LitShading.encode(LockShading.backdrop(q: backdropReach * s, look: look))
        }
        return LockShading.color(class: partClass, normal: ParityGrid.normal(cx), toViewer: ParityGrid.toViewer(cy),
                                 look: look, hue: parityCase.hue, arc: s, beat: parityCase.beat)
    }

    /// The expected bytes of every cell, row-major from cell row 0 (the bottom row, as `gl_FragCoord`).
    static func expectedTable(_ parityCase: ParityCase, look: LockLook) -> [SIMD3<Int>] {
        ParityGrid.expectedTable(grid: grid) { (cx: Int, cy: Int) -> SIMD3<Double> in
            twin(parityCase, cx: cx, cy: cy, look: look)
        }
    }

    /// Draws every case of `list` on one host (the shared `ParityRun.draw` of `ParityScene`s bound to `look`) and
    /// inspects each grid with the shared `ParityGrid.inspect` (probe "look-parity <case>", bound 2/255), recording
    /// each problem as an issue. Returns the grids compared and the classes seen (the backdrop as `backdropSlot`).
    /// The host is destroyed with no leaked GPU object.
    static func compareGrids(_ list: [ParityCase], look: LockLook,
                             label: String) throws -> (grids: Int, classes: Set<Int>) {
        var grids: Int = 0
        var seen: Set<Int> = []
        let leaked: Int = try ParityRun.draw(list, side: grid, scene: { (parityCase: ParityCase) -> ParityScene in
            ParityScene(fragment: fragment(parityCase), name: "gl-parity-\(parityCase.name).frag",
                        setUniforms: { (program: ShaderProgram) -> Void in
                            GradientLocksmithShaders.setLookUniforms(program, look: look)
                        })
        }, inspect: { (parityCase: ParityCase, frame: ParityFrame) -> Void in
            let name: String = parityCase.name
            let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
                pixels: frame.pixels, width: frame.width, height: frame.height, grid: grid,
                expected: expectedTable(parityCase, look: look), tolerance: toleranceBytes, name: name,
                probe: "look-parity \(name)", issues: frame.issues)
            for problem in result.problems { Issue.record(Comment(rawValue: problem)) }
            guard result.worst != nil else { return }
            grids += 1
            seen.insert(parityCase.partClass?.rawValue ?? backdropSlot)
        })
        #expect(leaked == 0, "\(label): \(leaked) leaked GPU objects")
        return (grids, seen)
    }

    // MARK: - T-R03G0605-012

    @Test func programsCallTheComparedFunctions() {
        let shading: String = GradientLocksmithShaders.shadingFunction
        #expect(shading.contains("vec3 \(Self.shadeFunction)("), "the shading function defines \(Self.shadeFunction)")
        #expect(shading.contains("vec3 \(Self.backdropFunction)("),
                "the shading function defines \(Self.backdropFunction)")
        for program in 0...3 {
            let source: String = GradientLocksmithShaders.fragment(program: program)
            #expect(source.contains("\(Self.shadeFunction)("), "program \(program) shades with \(Self.shadeFunction)")
        }
        #expect(GradientLocksmithShaders.backdropFragment.contains("\(Self.backdropFunction)("),
                "the backdrop fragment draws \(Self.backdropFunction)")
        var names: Set<String> = []
        for parityCase in Self.cases { names.insert(parityCase.name) }
        #expect(names.count == Self.cases.count, "every grid has its own name")
        #expect(Self.cases.count == 18, "\(Self.cases.count) parity cases, not 18")
    }

    @Test func shadingMatchesTheTwinOnEveryCell() throws {
        let look: LockLook = try LockLookTable.standard.look(tier: Self.tier)
        let result: (grids: Int, classes: Set<Int>) = try Self.compareGrids(Self.cases, look: look,
                                                                            label: "parity grids")
        #expect(result.grids == Self.cases.count, "\(result.grids) parity grids compared, not \(Self.cases.count)")
        var everyClass: Set<Int> = [Self.backdropSlot]
        for partClass in Self.classes { everyClass.insert(partClass.rawValue) }
        #expect(result.classes == everyClass, "every class and the backdrop have a grid: \(result.classes.sorted())")
    }

    @Test func lookDigestIsPrinted() {
        let digest: String = LockLookTable.standard.digest
        print("PROBE look-digest \(digest)")
        let hex: Set<Character> = Set("0123456789abcdef")
        var allHex: Bool = true
        for character in digest where !hex.contains(character) { allHex = false }
        #expect(digest.count == 64 && allHex, "the digest is 64 lowercase hex digits: \(digest)")
        #expect(LockLookTable.standard.digest == digest, "the digest is stable across reads")
    }
}
#endif
