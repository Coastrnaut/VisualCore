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
// R03-G06-06 T-R03G0606-029 (agent K2) (FR-R03G0606-006; SC-R03G0606-007; research D6, D8 lift L8;
// contracts/interaction.md §GradientLocksmithExperience): highlightGridsMatchTheTwin adds nine grids at the same
// 64 × 64 cells and the tier-0 look, each at the strength s = `SelectionHighlight<Int>.strength(0.5)` of the standard
// `LockInputSettings.highlightGain`, through the gate of the highlight variants (classes 5 wheel, 6 pins, 7 belt):
// code = vc_vertexCode(u, 64), hs = vc_highlightCovered(s, want, code), the R03-G06-05 `lock_shade(…)` where hs is 0
// and the seven-argument `lock_shade(…, hs)` elsewhere; the twin is `LockShading.color(…, highlight:)` with
// `SelectionHighlight<Int>.covered(strength: s, want:, code:)`:
//   - the wheel (whole part, want `HighlightUniforms.wholePart` −1, u 0): `wheel-glass-h0-hl`, `wheel-glass-h7-hl`,
//     `wheel-silver-hl` and `wheel-gold-hl`;
//   - one pin (want p + 1 = 4 for pin 3) over the pin code grid u = (1 + ⌊x ÷ 8⌋) ÷ 64 (codes 1 … 8, exact in float,
//     so `VertexCode.code(uvx:scale: 64)` and the GLSL decode agree): `pin-ring-h8-hl`, `pin-stem-hl` and
//     `pin-dim-h5-hl` — the cells of code 4 take the highlighted shading and every other pin's cells the R03-G06-05
//     one (other pins unchanged);
//   - the belt (whole part): `belt-b0-hl` and `belt-b120-hl`.
//   The overload and the uniforms sit inside `#ifdef LOCK_HIGHLIGHT` (research D6: the five R03-G06-05 programs keep
//   their sources), so these grids' fragments put `#define LOCK_HIGHLIGHT` (and `#include "vc/highlight.glsl"` when the
//   shaders' own text does not already include it) before `shadingFunction`, as the variant programs do; the 18
//   R03-G06-05 grids' fragments are unchanged. The test also checks the variant sources: classes 5, 6 and 7 define
//   `LOCK_HIGHLIGHT` over `LOCK_PROGRAM` 0, 1 and 2, read `u_highlight` and `u_highlightCode` through
//   `vc_highlightCovered`, and join `programOrder`; classes 0 … 3 define no highlight. Every grid prints
//   `PROBE look-parity <case> <maxError>` and must be within 2/255.
// R03-G06-09 T-R03G0609-013 (agent D) (FR-R03G0609-005; US2; analysis A1): tierGridsMatchTheTwin compares 36 tier
// grids, one representative case per part class at each of the four look tiers, at the same 64 × 64 cells, every cell
// within 2/255:
//   - the representatives are the R03-G06-05 cases `glass-h0`, `silver`, `gold`, `stem`, `ring-h0`, `dim-h0`,
//     `belt-b0`, `hubOpen` and `hubClosed`; tier 0 of each class is that case itself (drawn again inside the new
//     test, so it prints its R03-G06-05 PROBE line once more with the same value);
//   - the 27 others are new cases `<class>-tier<t>` (class glass, silver, gold, stem, ring, dim, belt, hubOpen or
//     hubClosed, t = 1 … 3) with the representative's hue 0 and beat 0, drawn as the earlier grids (`ParityScene`
//     bound with `setLookUniforms` to `LockLookTable.standard`'s look of the case's own tier) against
//     `LockShading.color` at that look.
//   `ParityCase` gains a tier (default 0), so every earlier case keeps tier 0, its name, bound, fragment and PROBE
//   value; the earlier tests still read the tier-0 look through `tier`. Every tier-dependent field the twin reads
//   (film strength, pulse and rhythm amplitude, and the rest of the look) is a look uniform of `setLookUniforms`; the
//   glow is a post pass outside `lock_shade` and the grids are full-screen fragments, so no per-tier geometry enters.
//   Each grid goes through the shared `ParityGrid.inspect`. The test expects 36 grids compared and the nine classes ×
//   four tiers covered.
// R03-G08-09 T-R03G0809-011 (agent I) (research D11, lift Q1): `tierCases`, the pair insert of `compareTierGrids` and
// the `everyPair` set are the shared `ParityGrid.tierCases`, `ParityGrid.pair` and `ParityGrid.everyPair`; every case,
// name, test, `#expect` text and PROBE line is unchanged.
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
    /// The tier of every R03-G06-05 and R03-G06-06 grid (R03-G06-09: the tier grids carry their own `ParityCase.tier`).
    static let tier: Int = 0

    /// The nine part classes of `LockPartClass` (raw values 0 … 8), each of which needs a grid.
    static let classes: [LockPartClass] = [.glass, .silver, .gold, .stem, .ring, .dim, .belt, .hubOpen, .hubClosed]

    /// The highlight gain of the R03-G06-06 grids: the standard `LockInputSettings.highlightGain`, 0.5.
    static let highlightGain: Double = 0.5
    /// The pin whose code the pin grids highlight (code p + 1 = 4).
    static let highlightPin: Int = 3
    /// The pin grid's columns per pin code: code = 1 + ⌊x ÷ `pinBand`⌋ (1 … 8).
    static let pinBand: Int = 8
    /// The GLSL library file of `vc_highlightCovered` (lift L8).
    static let highlightInclude: String = "vc/highlight.glsl"
    /// The define of the highlight variant programs (research D6).
    static let highlightDefine: String = "#define LOCK_HIGHLIGHT"
    /// The highlight variant classes (contract: 5 wheel, 6 pins, 7 belt) and the base class each shades as.
    static let variants: [(variant: Int, base: Int)] = [(5, 0), (6, 1), (7, 2)]

    /// One parity case: a printed name, the part class (nil for the backdrop), the hue step and the beat;
    /// R03-G06-06: the highlight strength (0: the R03-G06-05 call and fragment), the wanted code
    /// (`HighlightUniforms.wholePart` −1 or a pin code p + 1) and whether the cells carry the pin code grid;
    /// R03-G06-09: the look tier (default 0, the tier of every earlier case).
    struct ParityCase: Sendable {
        let name: String
        let partClass: LockPartClass?
        let hue: Int
        let beat: Int
        var highlight: Double = 0
        var want: Int = HighlightUniforms.wholePart
        var pinGrid: Bool = false
        var tier: Int = 0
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

    /// The nine highlight grids of R03-G06-06 T-R03G0606-029 (see the file header), at strength
    /// `SelectionHighlight<Int>.strength(highlightGain)`.
    static let highlightCases: [ParityCase] = {
        let s: Double = SelectionHighlight<Int>.strength(highlightGain)
        let whole: Int = HighlightUniforms.wholePart
        let pin: Int = highlightPin + 1
        var out: [ParityCase] = []
        for hue in [0, 7] {
            out.append(ParityCase(name: "wheel-glass-h\(hue)-hl", partClass: .glass, hue: hue, beat: 0, highlight: s,
                                  want: whole))
        }
        out.append(ParityCase(name: "wheel-silver-hl", partClass: .silver, hue: 0, beat: 0, highlight: s, want: whole))
        out.append(ParityCase(name: "wheel-gold-hl", partClass: .gold, hue: 0, beat: 0, highlight: s, want: whole))
        out.append(ParityCase(name: "pin-ring-h8-hl", partClass: .ring, hue: 8, beat: 0, highlight: s, want: pin,
                              pinGrid: true))
        out.append(ParityCase(name: "pin-stem-hl", partClass: .stem, hue: 0, beat: 0, highlight: s, want: pin,
                              pinGrid: true))
        out.append(ParityCase(name: "pin-dim-h5-hl", partClass: .dim, hue: 5, beat: 0, highlight: s, want: pin,
                              pinGrid: true))
        for beat in [0, 120] {
            out.append(ParityCase(name: "belt-b\(beat)-hl", partClass: .belt, hue: 0, beat: beat, highlight: s,
                                  want: whole))
        }
        return out
    }()

    /// The look tiers of the R03-G06-09 tier grids, 0 … 3 (`LockLookTable.standard.tiers.count`).
    static let tierCount: Int = 4

    /// The representative of each part class for the R03-G06-09 tier grids: the class's name in the new case names
    /// and the name of its R03-G06-05 case (hue 0, beat 0).
    static let tierRepresentatives: [(className: String, base: String)] = [
        ("glass", "glass-h0"), ("silver", "silver"), ("gold", "gold"), ("stem", "stem"), ("ring", "ring-h0"),
        ("dim", "dim-h0"), ("belt", "belt-b0"), ("hubOpen", "hubOpen"), ("hubClosed", "hubClosed"),
    ]

    /// The case of `className` at `tier` built on its R03-G06-05 representative `base`: `base` itself at tier 0, else
    /// a new case "<className>-tier<tier>" with `base`'s class, hue and beat at that look tier.
    static func tierCase(_ base: ParityCase, className: String, tier: Int) -> ParityCase {
        if tier == 0 { return base }
        return ParityCase(name: "\(className)-tier\(tier)", partClass: base.partClass, hue: base.hue, beat: base.beat,
                          tier: tier)
    }

    /// The 36 tier grids of R03-G06-09 T-R03G0609-013 (see the file header): each representative × tiers 0 … 3.
    static let tierCases: [ParityCase] = ParityGrid.tierCases(
        representatives: tierRepresentatives, in: cases, tiers: 0..<tierCount,
        name: { (c: ParityCase) -> String in c.name },
        make: { (base: ParityCase, className: String, tier: Int) -> ParityCase in
            tierCase(base, className: className, tier: tier)
        })

    /// The pin grid's uv.x of cell column `cx`: (1 + ⌊cx ÷ `pinBand`⌋) ÷ `LockPartCodes.pinScale` (exact in float).
    static func pinUV(_ cx: Int) -> Double {
        Double(1 + cx / pinBand) / Double(LockPartCodes.pinScale)
    }

    /// The code of cell column `cx` of `parityCase`: the pin grid's decoded pin code, else 0 (a whole-part grid).
    static func cellCode(_ parityCase: ParityCase, cx: Int) -> Int {
        parityCase.pinGrid ? VertexCode.code(uvx: pinUV(cx), scale: LockPartCodes.pinScale) : 0
    }

    /// The statements of a highlight grid's `main` after the shared cell preamble (the variants' gate, see the file
    /// header): the arc fraction s, the cell's code, the covered strength hs and `vec3 o`.
    static func highlightStatements(_ parityCase: ParityCase, partClass: LockPartClass) -> String {
        let arguments: String = "\(partClass.rawValue), n, v, \(GLSLLiteral.float(Double(parityCase.hue))), s, "
            + "\(GLSLLiteral.float(Double(parityCase.beat)))"
        let scale: String = GLSLLiteral.float(Double(LockPartCodes.pinScale))
        let u: String = parityCase.pinGrid
            ? "(1.0 + floor(cell.x / \(GLSLLiteral.float(Double(pinBand))))) / \(scale)"
            : "0.0"
        let strength: String = GLSLLiteral.float(parityCase.highlight)
        let want: String = GLSLLiteral.float(Double(parityCase.want))
        return """
            float s = (cell.x + cell.y) / \(GLSLLiteral.float(arcDivisor));
            int code = vc_vertexCode(\(u), \(LockPartCodes.pinScale));
            float hs = vc_highlightCovered(\(strength), \(want), code);
            vec3 o = \(shadeFunction)(\(arguments));
            if (hs > 0.0) {
                o = \(shadeFunction)(\(arguments), hs);
            }

        """
    }

    /// The statements of `parityCase`'s `main` after the shared cell preamble: the arc fraction s and `vec3 o`.
    static func statements(_ parityCase: ParityCase) -> String {
        if parityCase.highlight > 0, let partClass = parityCase.partClass {
            return highlightStatements(parityCase, partClass: partClass)
        }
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
        return GradientLocksmithShaders.header + "\n" + highlightPrefix(parityCase)
            + GradientLocksmithShaders.shadingFunction + "\n" + main
    }

    /// What a highlight grid puts before `shadingFunction` (R03-G06-06): `highlightDefine` and, when the shaders' own
    /// header and shading function do not already include it, `#include "vc/highlight.glsl"`; "" for every
    /// R03-G06-05 grid (their fragments are unchanged).
    static func highlightPrefix(_ parityCase: ParityCase) -> String {
        guard parityCase.highlight > 0 else { return "" }
        let shaders: String = GradientLocksmithShaders.header + GradientLocksmithShaders.shadingFunction
        let include: String = shaders.contains(highlightInclude) ? "" : "#include \"\(highlightInclude)\"\n"
        return highlightDefine + "\n" + include
    }

    /// The expected sRGB colour 0 … 1 of cell (`cx`, `cy`): the twin's shading, or the encoded linear backdrop;
    /// R03-G06-06: a highlight grid's twin at the covered strength of the cell's code.
    static func twin(_ parityCase: ParityCase, cx: Int, cy: Int, look: LockLook) -> SIMD3<Double> {
        let s: Double = Double(cx + cy) / arcDivisor
        guard let partClass = parityCase.partClass else {
            return LitShading.encode(LockShading.backdrop(q: backdropReach * s, look: look))
        }
        guard parityCase.highlight > 0 else {
            return LockShading.color(class: partClass, normal: ParityGrid.normal(cx),
                                     toViewer: ParityGrid.toViewer(cy), look: look, hue: parityCase.hue, arc: s,
                                     beat: parityCase.beat)
        }
        let covered: Double = SelectionHighlight<Int>.covered(strength: parityCase.highlight,
                                                              want: Double(parityCase.want),
                                                              code: cellCode(parityCase, cx: cx))
        return LockShading.color(class: partClass, normal: ParityGrid.normal(cx), toViewer: ParityGrid.toViewer(cy),
                                 look: look, hue: parityCase.hue, arc: s, beat: parityCase.beat, highlight: covered)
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

    /// Draws every case of `list` on one host as `compareGrids` does, but each `ParityScene` bound to
    /// `LockLookTable.standard`'s look of the case's own tier, and inspects each grid with the shared
    /// `ParityGrid.inspect` (probe "look-parity <case>", bound 2/255) against the twin at that look, recording each
    /// problem as an issue. Returns the grids compared and the (class, tier) pairs seen as class raw value ×
    /// `tierCount` + tier. The host is destroyed with no leaked GPU object.
    static func compareTierGrids(_ list: [ParityCase], label: String) throws -> (grids: Int, pairs: Set<Int>) {
        var items: [(parityCase: ParityCase, look: LockLook)] = []
        for parityCase in list {
            let look: LockLook = try LockLookTable.standard.look(tier: parityCase.tier)
            items.append((parityCase, look))
        }
        var grids: Int = 0
        var pairs: Set<Int> = []
        let leaked: Int = try ParityRun.draw(items, side: grid, scene: {
            (item: (parityCase: ParityCase, look: LockLook)) -> ParityScene in
            let look: LockLook = item.look
            return ParityScene(fragment: fragment(item.parityCase), name: "gl-parity-\(item.parityCase.name).frag",
                               setUniforms: { (program: ShaderProgram) -> Void in
                                   GradientLocksmithShaders.setLookUniforms(program, look: look)
                               })
        }, inspect: { (item: (parityCase: ParityCase, look: LockLook), frame: ParityFrame) -> Void in
            let parityCase: ParityCase = item.parityCase
            let name: String = parityCase.name
            let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
                pixels: frame.pixels, width: frame.width, height: frame.height, grid: grid,
                expected: expectedTable(parityCase, look: item.look), tolerance: toleranceBytes, name: name,
                probe: "look-parity \(name)", issues: frame.issues)
            for problem in result.problems { Issue.record(Comment(rawValue: problem)) }
            guard result.worst != nil else { return }
            grids += 1
            if let partClass = parityCase.partClass {
                pairs.insert(ParityGrid.pair(slot: partClass.rawValue, tier: parityCase.tier, tierCount: tierCount))
            }
        })
        #expect(leaked == 0, "\(label): \(leaked) leaked GPU objects")
        return (grids, pairs)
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

    // MARK: - R03-G06-06 T-R03G0606-029 the highlight grids (FR-R03G0606-006; SC-R03G0606-007; research D6)

    @Test func highlightGridsMatchTheTwin() throws {
        let strength: Double = SelectionHighlight<Int>.strength(Self.highlightGain)
        #expect(strength == 0.5, "the standard gain gives strength 0.5: \(strength)")
        #expect(LockInputSettings.standard.highlightGain == Self.highlightGain, "the grids use the standard gain")
        #expect(HighlightUniforms.wholePart == -1, "a whole-part highlight wants code -1")
        for parityCase in Self.cases {
            #expect(parityCase.highlight == 0, "\(parityCase.name): the R03-G06-05 grids carry no highlight")
            #expect(!Self.fragment(parityCase).contains(Self.highlightDefine),
                    "\(parityCase.name): the R03-G06-05 grids compile without the highlight define")
        }

        // The variant sources: the base programs define no highlight; 5, 6 and 7 are their highlight variants.
        for base in 0...3 {
            let source: String = GradientLocksmithShaders.fragment(program: base)
            #expect(!source.contains(Self.highlightDefine), "program \(base) defines no highlight")
        }
        for pair in Self.variants {
            let source: String = GradientLocksmithShaders.fragment(program: pair.variant)
            #expect(source.contains(Self.highlightDefine), "program \(pair.variant) defines LOCK_HIGHLIGHT")
            #expect(source.contains("#define LOCK_PROGRAM \(pair.base)"),
                    "program \(pair.variant) shades as program \(pair.base)")
            #expect(source.contains("vc_highlightCovered("), "program \(pair.variant) gates by vc_highlightCovered")
            #expect(source.contains(HighlightUniforms.strength) && source.contains(HighlightUniforms.code),
                    "program \(pair.variant) reads \(HighlightUniforms.strength) and \(HighlightUniforms.code)")
            #expect(source.contains("\(Self.shadeFunction)("), "program \(pair.variant) shades with lock_shade")
            #expect(GradientLocksmithShaders.programOrder.contains(pair.variant),
                    "program \(pair.variant) is drawn (programOrder)")
        }
        var ordered: Set<Int> = []
        for program in GradientLocksmithShaders.programOrder { ordered.insert(program) }
        let order: [Int] = GradientLocksmithShaders.programOrder
        // R03-G06-07 appends the four clue variants (8 … 11) after the highlight variants.
        #expect(ordered == Set(0...11) && order.count == 12,
                "programOrder holds the R03-G06-05 classes and the 3 highlight and 4 clue variants once each: \(order)")

        // The pin grid has highlighted and plain cells; every highlight case has its own name.
        var codes: Set<Int> = []
        for cx in 0..<Self.grid {
            codes.insert(Self.cellCode(ParityCase(name: "", partClass: .dim, hue: 0, beat: 0, pinGrid: true), cx: cx))
        }
        #expect(codes == Set(1...(Self.grid / Self.pinBand)), "the pin grid's codes: \(codes.sorted())")
        #expect(codes.contains(Self.highlightPin + 1) && codes.count > 1,
                "the pin grid has the highlighted pin and other pins: \(codes.sorted())")
        var names: Set<String> = []
        for parityCase in Self.cases + Self.highlightCases { names.insert(parityCase.name) }
        #expect(names.count == Self.cases.count + Self.highlightCases.count, "every grid has its own name")
        #expect(Self.highlightCases.count == 9, "\(Self.highlightCases.count) highlight grids, not 9")

        let look: LockLook = try LockLookTable.standard.look(tier: Self.tier)
        let result: (grids: Int, classes: Set<Int>) = try Self.compareGrids(Self.highlightCases, look: look,
                                                                            label: "highlight grids")
        #expect(result.grids == Self.highlightCases.count,
                "\(result.grids) highlight grids compared, not \(Self.highlightCases.count)")
        var wanted: Set<Int> = []
        for partClass in [LockPartClass.glass, .silver, .gold, .ring, .stem, .dim, .belt] {
            wanted.insert(partClass.rawValue)
        }
        #expect(result.classes == wanted,
                "glass, silver, gold, ring, stem, dim and belt have highlight grids: \(result.classes.sorted())")
    }

    // MARK: - R03-G06-09 T-R03G0609-013 the 36 tier grids (FR-R03G0609-005; US2; analysis A1)

    @Test func tierGridsMatchTheTwin() throws {
        #expect(LockLookTable.standard.tiers.count == Self.tierCount, "the standard table has \(Self.tierCount) tiers")
        #expect(Self.tierCases.count == Self.classes.count * Self.tierCount,
                "\(Self.tierCases.count) tier cases, not \(Self.classes.count * Self.tierCount)")
        for parityCase in Self.cases + Self.highlightCases {
            #expect(parityCase.tier == Self.tier, "\(parityCase.name): the earlier grids keep tier \(Self.tier)")
        }
        var names: Set<String> = []
        var reused: Int = 0
        for parityCase in Self.tierCases {
            names.insert(parityCase.name)
            #expect(parityCase.highlight == 0 && !parityCase.pinGrid && parityCase.partClass != nil,
                    "\(parityCase.name): a tier grid is an unhighlighted part shading grid")
            #expect(parityCase.hue == 0 && parityCase.beat == 0, "\(parityCase.name): a tier grid is at hue 0, beat 0")
            #expect(!Self.fragment(parityCase).contains(Self.highlightDefine),
                    "\(parityCase.name): the tier grids compile without the highlight define")
            let earlier: Bool = Self.cases.contains { (c: ParityCase) -> Bool in c.name == parityCase.name }
            if earlier {
                reused += 1
                #expect(parityCase.tier == 0, "\(parityCase.name): only the tier-0 grids are earlier cases")
            }
        }
        #expect(names.count == Self.tierCases.count, "every tier grid has its own name: \(names.sorted())")
        #expect(reused == Self.classes.count, "the nine tier-0 grids are the earlier cases: \(reused)")
        for representative in Self.tierRepresentatives {
            for tier in 1..<Self.tierCount {
                #expect(names.contains("\(representative.className)-tier\(tier)"),
                        "\(representative.className) has tier \(tier)")
            }
        }
        let result: (grids: Int, pairs: Set<Int>) = try Self.compareTierGrids(Self.tierCases, label: "tier grids")
        #expect(result.grids == Self.tierCases.count,
                "\(result.grids) tier grids compared, not \(Self.tierCases.count)")
        var slots: [Int] = []
        for partClass in Self.classes { slots.append(partClass.rawValue) }
        let everyPair: Set<Int> = ParityGrid.everyPair(slots: slots, tierCount: Self.tierCount)
        #expect(result.pairs == everyPair, "every class has a grid at every tier: \(result.pairs.sorted())")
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
