// BesselFountainLookParityTests — feature R03-G07-05 T-R03G0705-011 (agent F) (FR-R03G0705-001, 002, 005, 006, 007,
// 008; SC-R03G0705-001, SC-R03G0705-007; US1; research D2, D6; contracts/look.md). The GLSL shading of
// `BesselFountainShaders` equals its CPU twin `FountainShading` within 2/255 per channel:
//   - `bf_shade(cls, n, v, t, g)` equals `FountainShading.color(class:normal:toViewer:ramp:ripple:look:)` on a
//     64 × 64 grid per case at the tier-0 look of `FountainLookTable.standard`: water at ramps t = 0, 0.5 and 1, each
//     at beats 0 and 120; waterRising (t = 1); metal; crownPassed; crownDim; lidClear; lidTouched; modeBead;
//     beadPositive; beadNegative; tileUsed; tileUnused (t = 0.5, beat 0). Cell (x, y): the shared
//     `ParityGrid.normal(x)` and `ParityGrid.toViewer(y)` (normal angle π/2 · x/63 about y, view angle π/2 · y/63
//     about x) and the ripple position s = (x + y) ÷ 126 (0 … 1, the vertex radius over the basin's reach,
//     research D6); the ripple gain g is `bf_ripple(s, beat)` on the GPU and `FountainShading.ripple(radius: s,
//     look:, beat:)` in the twin, so the travelling wave is compared too (beat 120 is a quarter of the period 480).
//     The shader derives the cell from `gl_FragCoord` by the shared `ParityGrid.glslCellPreamble(grid:)`.
//   - `bf_backdrop(q)` equals the sRGB encoding of `FountainShading.backdrop(q:look:)` (the linear
//     `RadialGradient.color(at:)` of the look's backdrop) on the same grid with q = 1.5 · s (0 … 1.5, past the
//     gradient's radius 1, so its clamp is exercised).
//   - tierGridsMatchTheTwin: water at t = 1, beat 120 and lidClear at tiers 1 … 3 (tier 3 has no ripple and no lid
//     sheen), each bound to its own tier's look.
//   Every grid goes through the shared `ParityRun.draw` (one host, each `ParityScene` replacing the previous one,
//   bound with `BesselFountainShaders.setLookUniforms`) and `ParityGrid.inspect`, which prints
//   `PROBE look-parity <case> <maxError>`; the host is destroyed with 0 leaked GPU objects. Every class of
//   `FountainPartClass` and the backdrop have a grid.
//   - the look-table digest is 64 lowercase hex digits, stable across reads, printed as `PROBE look-digest <hex>` (the
//     lead pins it, T-R03G0705-020; look-27 and look-26 must print the same value).
// The parity fragment is `BesselFountainShaders.header`, `BesselFountainShaders.shadingFunction` and a `main` of the
// shared cell preamble, the case's call and the clamped colour; the class, ramp and beat are literals of the test
// fragment, so the per-draw state uniforms of the lit drawing are not needed. The six part programs and the backdrop
// fragment are checked to call those same functions, so the grids test what the drawing draws. Explicit types,
// plain loops.
#if os(iOS)
import BesselFountainCore
import Foundation
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import BesselFountainExperience
@testable import BesselFountainScene

@Suite(.serialized) @MainActor struct BesselFountainLookParityTests {
    /// Cells per side (the shared `ParityGrid.side`, 64).
    static let grid: Int = ParityGrid.side
    /// The largest allowed difference between a GPU byte and round(twin × 255).
    static let toleranceBytes: Int = 2
    /// The ripple position of cell (x, y) is (x + y) ÷ `positionDivisor` (0 … 1).
    static let positionDivisor: Double = 126
    /// The backdrop's q of cell (x, y) is `backdropReach` × the ripple position (0 … 1.5).
    static let backdropReach: Double = 1.5
    /// The raw value of the backdrop in the seen-class set (one past the twelve part classes).
    static let backdropSlot: Int = 12
    /// The GLSL shading function of the programs (research D2; GLSL ES reserves the gl_ prefix, so `bf_`).
    static let shadeFunction: String = "bf_shade"
    /// The GLSL ripple gain of the sheet (`vc_travellingGain` at the look's wave, research D6).
    static let rippleFunction: String = "bf_ripple"
    /// The GLSL backdrop function of the backdrop fragment.
    static let backdropFunction: String = "bf_backdrop"
    /// The tier of the class grids.
    static let tier: Int = 0
    /// The look tiers, 0 … 3 (`FountainLookTable.standard.tiers.count`).
    static let tierCount: Int = 4
    /// The ramp of every non-water grid (the twin ignores it outside the water classes).
    static let neutralRamp: Double = 0.5
    /// The ramps and beats of the water grids (T-R03G0705-011).
    static let waterRamps: [Double] = [0, 0.5, 1]
    static let waterBeats: [Int] = [0, 120]
    /// The six part programs of `BesselFountainShaders.fragment(program:)`: 0 rim, 1 emitter, 2 pump, 3 crowns,
    /// 4 lids, 5 sheet (contracts/look.md).
    static let partPrograms: ClosedRange<Int> = 0...5

    /// The twelve part classes of `FountainPartClass` (research D2), each of which needs a grid.
    static let classes: [FountainPartClass] = [
        .water, .waterRising, .metal, .crownPassed, .crownDim, .lidClear, .lidTouched, .modeBead, .beadPositive,
        .beadNegative, .tileUsed, .tileUnused,
    ]

    /// One parity case: a printed name, the part class (nil for the backdrop), the sheet's ramp t, the beat and the
    /// look tier.
    struct ParityCase: Sendable {
        let name: String
        let partClass: FountainPartClass?
        let ramp: Double
        let beat: Int
        var tier: Int = 0
    }

    /// A short, stable text of a ramp for case names ("0", "0.5", "1").
    static func rampName(_ ramp: Double) -> String {
        ramp == ramp.rounded() ? String(Int(ramp)) : String(ramp)
    }

    /// The 18 class grids (see the file header).
    static let cases: [ParityCase] = {
        var out: [ParityCase] = []
        for ramp in waterRamps {
            for beat in waterBeats {
                out.append(ParityCase(name: "water-t\(rampName(ramp))-b\(beat)", partClass: .water, ramp: ramp,
                                      beat: beat))
            }
        }
        out.append(ParityCase(name: "waterRising", partClass: .waterRising, ramp: 1, beat: 0))
        let others: [(String, FountainPartClass)] = [
            ("metal", .metal), ("crownPassed", .crownPassed), ("crownDim", .crownDim), ("lidClear", .lidClear),
            ("lidTouched", .lidTouched), ("modeBead", .modeBead), ("beadPositive", .beadPositive),
            ("beadNegative", .beadNegative), ("tileUsed", .tileUsed), ("tileUnused", .tileUnused),
        ]
        for (name, partClass) in others {
            out.append(ParityCase(name: name, partClass: partClass, ramp: neutralRamp, beat: 0))
        }
        out.append(ParityCase(name: "backdrop", partClass: nil, ramp: 0, beat: 0))
        return out
    }()

    /// The 6 tier grids: water at t = 1, beat 120 and lidClear at tiers 1 … 3.
    static let tierCases: [ParityCase] = {
        var out: [ParityCase] = []
        for tier in 1..<tierCount {
            out.append(ParityCase(name: "water-t1-b120-tier\(tier)", partClass: .water, ramp: 1, beat: 120,
                                  tier: tier))
            out.append(ParityCase(name: "lidClear-tier\(tier)", partClass: .lidClear, ramp: neutralRamp, beat: 0,
                                  tier: tier))
        }
        return out
    }()

    /// The statements of `parityCase`'s `main` after the shared cell preamble: the ripple position s, the ripple
    /// gain g and `vec3 o`.
    static func statements(_ parityCase: ParityCase) -> String {
        let call: String
        if let partClass = parityCase.partClass {
            call = "\(shadeFunction)(\(partClass.rawValue), n, v, \(GLSLLiteral.float(parityCase.ramp)), g)"
        } else {
            call = "\(backdropFunction)(\(GLSLLiteral.float(backdropReach)) * s)"
        }
        return """
            float s = (cell.x + cell.y) / \(GLSLLiteral.float(positionDivisor));
            float g = \(rippleFunction)(s, \(GLSLLiteral.float(Double(parityCase.beat))));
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
        return BesselFountainShaders.header + "\n" + BesselFountainShaders.shadingFunction + "\n" + main
    }

    /// The expected sRGB colour 0 … 1 of cell (`cx`, `cy`): the twin's shading, or the encoded linear backdrop.
    static func twin(_ parityCase: ParityCase, cx: Int, cy: Int, look: FountainLook) -> SIMD3<Double> {
        let s: Double = Double(cx + cy) / positionDivisor
        guard let partClass = parityCase.partClass else {
            return LitShading.encode(FountainShading.backdrop(q: backdropReach * s, look: look))
        }
        let g: Double = FountainShading.ripple(radius: s, look: look, beat: parityCase.beat)
        return FountainShading.color(class: partClass, normal: ParityGrid.normal(cx),
                                     toViewer: ParityGrid.toViewer(cy), ramp: parityCase.ramp, ripple: g, look: look)
    }

    /// The expected bytes of every cell, row-major from cell row 0 (the bottom row, as `gl_FragCoord`).
    static func expectedTable(_ parityCase: ParityCase, look: FountainLook) -> [SIMD3<Int>] {
        ParityGrid.expectedTable(grid: grid) { (cx: Int, cy: Int) -> SIMD3<Double> in
            twin(parityCase, cx: cx, cy: cy, look: look)
        }
    }

    /// Draws every case of `list` on one host (the shared `ParityRun.draw` of `ParityScene`s, each bound to
    /// `FountainLookTable.standard`'s look of the case's own tier) and inspects each grid with the shared
    /// `ParityGrid.inspect` (probe "look-parity <case>", bound 2/255), recording each problem as an issue. Returns
    /// the grids compared and the (class, tier) pairs seen as slot × `tierCount` + tier (the backdrop's slot is
    /// `backdropSlot`). The host is destroyed with no leaked GPU object.
    static func compareGrids(_ list: [ParityCase], label: String) throws -> (grids: Int, pairs: Set<Int>) {
        var items: [(parityCase: ParityCase, look: FountainLook)] = []
        for parityCase in list {
            let look: FountainLook = try FountainLookTable.standard.look(tier: parityCase.tier)
            items.append((parityCase, look))
        }
        var grids: Int = 0
        var pairs: Set<Int> = []
        let leaked: Int = try ParityRun.draw(items, side: grid, scene: {
            (item: (parityCase: ParityCase, look: FountainLook)) -> ParityScene in
            let look: FountainLook = item.look
            return ParityScene(fragment: fragment(item.parityCase), name: "bf-parity-\(item.parityCase.name).frag",
                               setUniforms: { (program: ShaderProgram) -> Void in
                                   BesselFountainShaders.setLookUniforms(program, look: look)
                               })
        }, inspect: { (item: (parityCase: ParityCase, look: FountainLook), frame: ParityFrame) -> Void in
            let parityCase: ParityCase = item.parityCase
            let name: String = parityCase.name
            let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
                pixels: frame.pixels, width: frame.width, height: frame.height, grid: grid,
                expected: expectedTable(parityCase, look: item.look), tolerance: toleranceBytes, name: name,
                probe: "look-parity \(name)", issues: frame.issues)
            for problem in result.problems { Issue.record(Comment(rawValue: problem)) }
            guard result.worst != nil else { return }
            grids += 1
            let slot: Int = parityCase.partClass?.rawValue ?? backdropSlot
            pairs.insert(slot * tierCount + parityCase.tier)
        })
        #expect(leaked == 0, "\(label): \(leaked) leaked GPU objects")
        return (grids, pairs)
    }

    // MARK: - T-R03G0705-011

    @Test func programsCallTheComparedFunctions() {
        let shading: String = BesselFountainShaders.shadingFunction
        #expect(shading.contains("vec3 \(Self.shadeFunction)("), "the shading function defines \(Self.shadeFunction)")
        #expect(shading.contains("float \(Self.rippleFunction)("),
                "the shading function defines \(Self.rippleFunction)")
        #expect(shading.contains("vec3 \(Self.backdropFunction)("),
                "the shading function defines \(Self.backdropFunction)")
        for program in Self.partPrograms {
            let source: String = BesselFountainShaders.fragment(program: program)
            #expect(source.contains("\(Self.shadeFunction)("), "program \(program) shades with \(Self.shadeFunction)")
        }
        #expect(BesselFountainShaders.fragment(program: 5).contains("\(Self.rippleFunction)("),
                "the sheet program ripples with \(Self.rippleFunction)")
        #expect(BesselFountainShaders.fragment(program: 3).contains("u_crowns"), "the crowns read u_crowns")
        #expect(BesselFountainShaders.fragment(program: 4).contains("u_lids"), "the lids read u_lids")
        for program in 1...4 {
            #expect(BesselFountainShaders.fragment(program: program).contains("vc_vertexCode("),
                    "program \(program) decodes its part code with vc_vertexCode")
        }
        #expect(BesselFountainShaders.backdropFragment.contains("\(Self.backdropFunction)("),
                "the backdrop fragment draws \(Self.backdropFunction)")
        var names: Set<String> = []
        for parityCase in Self.cases + Self.tierCases { names.insert(parityCase.name) }
        #expect(names.count == Self.cases.count + Self.tierCases.count, "every grid has its own name")
        #expect(Self.cases.count == 18, "\(Self.cases.count) parity cases, not 18")
        #expect(Self.classes.count == FountainPartClass.allCases.count, "every twin class is listed")
        for partClass in Self.classes {
            #expect(partClass.rawValue >= 0 && partClass.rawValue < Self.backdropSlot,
                    "\(partClass): raw value \(partClass.rawValue) below the backdrop slot")
        }
    }

    @Test func shadingMatchesTheTwinOnEveryCell() throws {
        let result: (grids: Int, pairs: Set<Int>) = try Self.compareGrids(Self.cases, label: "parity grids")
        #expect(result.grids == Self.cases.count, "\(result.grids) parity grids compared, not \(Self.cases.count)")
        var everyClass: Set<Int> = [Self.backdropSlot * Self.tierCount + Self.tier]
        for partClass in Self.classes { everyClass.insert(partClass.rawValue * Self.tierCount + Self.tier) }
        #expect(result.pairs == everyClass, "every class and the backdrop have a grid: \(result.pairs.sorted())")
    }

    @Test func tierGridsMatchTheTwin() throws {
        #expect(FountainLookTable.standard.tiers.count == Self.tierCount,
                "the standard table has \(Self.tierCount) tiers")
        let result: (grids: Int, pairs: Set<Int>) = try Self.compareGrids(Self.tierCases, label: "tier grids")
        #expect(result.grids == Self.tierCases.count,
                "\(result.grids) tier grids compared, not \(Self.tierCases.count)")
        var wanted: Set<Int> = []
        for tier in 1..<Self.tierCount {
            wanted.insert(FountainPartClass.water.rawValue * Self.tierCount + tier)
            wanted.insert(FountainPartClass.lidClear.rawValue * Self.tierCount + tier)
        }
        #expect(result.pairs == wanted, "water and lidClear have a grid at tiers 1 … 3: \(result.pairs.sorted())")
    }

    @Test func lookDigestIsPrinted() {
        let digest: String = FountainLookTable.standard.digest
        print("PROBE look-digest \(digest)")
        let hex: Set<Character> = Set("0123456789abcdef")
        var allHex: Bool = true
        for character in digest where !hex.contains(character) { allHex = false }
        #expect(digest.count == 64 && allHex, "the digest is 64 lowercase hex digits: \(digest)")
        #expect(FountainLookTable.standard.digest == digest, "the digest is stable across reads")
    }
}
#endif
