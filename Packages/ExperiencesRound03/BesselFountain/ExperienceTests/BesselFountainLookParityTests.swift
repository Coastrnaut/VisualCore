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
// R03-G07-06 T-R03G0706-026 (agent G) (FR-R03G0706-006; SC-R03G0706-007; research D6, D8 lift L8;
// data-model.md §Highlight coverage (drawing); contracts/interaction.md §BesselFountainExperience):
//   - highlightGridsMatchTheTwin adds eight grids at the same 64 × 64 cells and the tier-0 look, each at the strength
//     s = `SelectionHighlight<Int>.strength(0.5)` of the standard `FountainInputSettings.highlightGain`, through the
//     gate of the highlight variants (classes 7 emitter, 8 crowns, 9 lids): code = vc_vertexCode(u, scale) over the
//     code grid u = ⌊x ÷ 8⌋ ÷ scale (codes 0 … 7, exact in float, so `VertexCode.code(uvx:scale:)` and the GLSL decode
//     agree), hs = vc_highlightCoveredRange(s, low, high, code), the R03-G07-05 `bf_shade(…)` where hs is 0 and the
//     six-argument `bf_shade(…, hs)` elsewhere; the twin is `FountainShading.color(…, highlight:)` with
//     `SelectionHighlight<Int>.covered(strength: s, low:, high:, code:)`:
//       - the mode beads of a three-mode slot (emitter scale 16, codes 1 … 3): `mode-beads-hl`;
//       - the level beads of that slot at level +2 and −1 (codes 4 … 5 and 4 … 4): `level-beads-positive-hl`,
//         `level-beads-negative-hl`; at level 0 the whole emitter (low −1): `level-zero-whole-hl` (the stand's metal);
//       - crown 3 (crown scale 32, code 4): `crown-passed-hl`, `crown-dim-hl`;
//       - slab 2 (scale 16, code 3): `slab-clear-hl`, `slab-touched-hl`.
//     Every code grid holds covered and uncovered cells (other beads, crowns and slabs keep the R03-G07-05 shading).
//     The overload and the uniforms sit inside `#ifdef FOUNTAIN_HIGHLIGHT` in `BesselFountainShaders.highlightFunction`
//     (the six R03-G07-05 part programs keep their sources), so these grids' fragments put `#define FOUNTAIN_HIGHLIGHT`
//     before `shadingFunction` and the highlight function after it, as the variant programs do; the 18 R03-G07-05
//     grids' fragments are unchanged. The test also checks the variant sources: classes 7, 8 and 9
//     define `FOUNTAIN_HIGHLIGHT` over `BF_PROGRAM` 1, 3 and 4, read `u_highlight`, `u_highlightCode` and
//     `u_highlightCodeHigh` through `vc_highlightCoveredRange`, and join `programOrder`; classes 0 … 5 define no
//     highlight. Every grid prints `PROBE look-parity <case> <maxError>` and must be within 2/255.
//   - unselectedLitStillsAreUnchanged (SC-R03G0706-007): the five R03-G07-05 lit stills, drawn exactly as
//     `BesselFountainLitStillTests.measure` draws the stored stills (reused, not copied), keep the SHA-256 of the
//     committed PNGs of docs/apps/bessel-fountain/stills-lit (identical on iOS 27 and iOS 26; `pinnedLitStills`);
//     and on one glowing presentation a dial, a crown and a slab highlight set and cleared (and a dial at gain 0) draw
//     the frame of a presentation that never had one, with every part back in its base class. Prints
//     `PROBE input-unselected <id> sha256=<hex> equal=<bool> cleared=<bool>`.
// R03-G07-09 T-R03G0709-010 (agent D) (FR-R03G0709-005; US2; analysis A1): classTierGridsMatchTheTwin completes the
// 48 (class, tier) grids, the 12 `FountainPartClass` classes × tiers 0 … 3, at the same 64 × 64 cells, every cell
// within 2/255:
//   - 18 pairs are earlier grids and count as they are: every class at tier 0 (`cases`: the water grids, waterRising
//     and the ten neutral-ramp classes) and water and lidClear at tiers 1 … 3 (`tierCases`); they are not drawn again;
//   - the 30 others are new cases `<class>-tier<t>` (class waterRising, metal, crownPassed, crownDim, lidTouched,
//     modeBead, beadPositive, beadNegative, tileUsed or tileUnused, t = 1 … 3) with the ramp of the class's tier-0
//     case (waterRising t = 1, the others the neutral 0.5) and beat 0, drawn as the earlier grids (`ParityScene`
//     bound with `setLookUniforms` to `FountainLookTable.standard`'s look of the case's own tier) against
//     `FountainShading.color` at that look, each through the shared `ParityGrid.inspect` (one compile per grid).
//   The test expects 30 grids compared with the 30 new pairs, and the pairs of `cases`, `tierCases` and the new cases
//   together to be all 48 pairs (12 × 4). Every earlier case keeps its name, tier, bound, fragment and PROBE value.
// R03-G08-09 T-R03G0809-012 (agent I) (research D11, lift Q1): `classTierCases`, `listedPairs`, the pair insert of
// `compareGrids`, the `wanted` sets and the `everyPair` set are the shared `ParityGrid.tierCases`, `ParityGrid.pairs`,
// `ParityGrid.pair` and `ParityGrid.everyPair`; the 30 class × tier cases (each class's tier-0 case of the same name as
// base, so its class and ramp), the 48 pairs, every name, test, `#expect` text and PROBE line are unchanged.
#if os(iOS)
import BesselFountainCore
import Foundation
import Testing
import UIKit
import VisualCoreEffects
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

    /// R03-G07-06: the highlight gain of the highlight grids, the standard `FountainInputSettings.highlightGain`.
    static let highlightGain: Double = 0.5
    /// R03-G07-06: the columns of one code band of a highlight grid (8 bands, codes 0 … 7).
    static let codeBand: Int = 8
    /// R03-G07-06: the GLSL library file of `vc_highlightCoveredRange` (lift L8).
    static let highlightInclude: String = "vc/highlight.glsl"
    /// R03-G07-06: the define of the highlight variant programs (contract §BesselFountainExperience).
    static let highlightDefine: String = "#define FOUNTAIN_HIGHLIGHT"
    /// R03-G07-06: the GLSL range gate of the variants (lift L8).
    static let coveredRangeFunction: String = "vc_highlightCoveredRange"
    /// R03-G07-06: the highlight variant classes (7 emitter, 8 crowns, 9 lids) and the base class each shades as.
    static let variants: [(variant: Int, base: Int)] = [(7, 1), (8, 3), (9, 4)]
    /// R03-G07-06: the R03-G07-05 lit stills' SHA-256: the committed PNGs of docs/apps/bessel-fountain/stills-lit/ios27
    /// and ios26 (byte-identical), as `StillProbe.record` hashes them.
    static let pinnedLitStills: [String: String] = [
        "bf-001": "7550f97ea614fa9cdd31e48ddc9ce5f0268dc88f597515e3094d9d42625cf7a4",
        "bf-021": "c65710283a6c73579c648f00c27b13de0d41be3e14ac44ce307d02cdd1fab7da",
        "bf-041": "59e6ec28864c8ac1ba723f82a292cf65eb29a23bbd7d68764f8bcc51d06594c5",
        "bf-061": "4d2e7e1fd629a75d5f37c9bba8dfcba45d46f4dc96cf24af3ccf9bce303c09d8",
        "bf-081": "12b31c915fa90bba42f706df56a10e83be47b30b49773c921c9428781a11d84d",
    ]

    /// The twelve part classes of `FountainPartClass` (research D2), each of which needs a grid.
    static let classes: [FountainPartClass] = [
        .water, .waterRising, .metal, .crownPassed, .crownDim, .lidClear, .lidTouched, .modeBead, .beadPositive,
        .beadNegative, .tileUsed, .tileUnused,
    ]

    /// One parity case: a printed name, the part class (nil for the backdrop), the sheet's ramp t, the beat and the
    /// look tier; R03-G07-06: the highlight strength (0: the R03-G07-05 call and fragment), the covered code range
    /// `low` … `high` (low −1: the whole part) and the code scale of the cells' code grid.
    struct ParityCase: Sendable {
        let name: String
        let partClass: FountainPartClass?
        let ramp: Double
        let beat: Int
        var tier: Int = 0
        var highlight: Double = 0
        var low: Int = HighlightUniforms.wholePart
        var high: Int = HighlightUniforms.wholePart
        var codeScale: Int = FountainPartCodes.pieceScale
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

    /// R03-G07-09: the ten classes whose tiers 1 … 3 had no grid (every class but water and lidClear), each with the
    /// name of its tier-0 case in `cases` (the class's name in the new case names).
    static let classTierNames: [(className: String, partClass: FountainPartClass)] = [
        ("waterRising", .waterRising), ("metal", .metal), ("crownPassed", .crownPassed), ("crownDim", .crownDim),
        ("lidTouched", .lidTouched), ("modeBead", .modeBead), ("beadPositive", .beadPositive),
        ("beadNegative", .beadNegative), ("tileUsed", .tileUsed), ("tileUnused", .tileUnused),
    ]

    /// R03-G07-09 T-R03G0709-010: the 30 new class × tier grids "<class>-tier<t>" (t = 1 … 3), each with the ramp of
    /// the class's tier-0 case (waterRising 1, the others `neutralRamp`) and beat 0.
    static let classTierCases: [ParityCase] = {
        var representatives: [(className: String, base: String)] = []
        for entry in classTierNames { representatives.append((className: entry.className, base: entry.className)) }
        return ParityGrid.tierCases(
            representatives: representatives, in: cases, tiers: 1..<tierCount,
            name: { (c: ParityCase) -> String in c.name },
            make: { (base: ParityCase, className: String, tier: Int) -> ParityCase in
                ParityCase(name: "\(className)-tier\(tier)", partClass: base.partClass, ramp: base.ramp, beat: 0,
                           tier: tier)
            })
    }()

    /// R03-G07-09: the (class, tier) pairs of `list` as slot × `tierCount` + tier, without drawing (part grids only).
    static func listedPairs(_ list: [ParityCase]) -> Set<Int> {
        ParityGrid.pairs(list, tierCount: tierCount, slot: { (c: ParityCase) -> Int? in c.partClass?.rawValue },
                         tier: { (c: ParityCase) -> Int in c.tier })
    }

    /// The eight highlight grids of R03-G07-06 T-R03G0706-026 (see the file header), at strength
    /// `SelectionHighlight<Int>.strength(highlightGain)`.
    static let highlightCases: [ParityCase] = {
        let s: Double = SelectionHighlight<Int>.strength(highlightGain)
        let whole: Int = HighlightUniforms.wholePart
        let piece: Int = FountainPartCodes.pieceScale
        let crown: Int = FountainPartCodes.crownScale
        let rows: [(String, FountainPartClass, Int, Int, Int)] = [
            ("mode-beads-hl", .modeBead, 1, 3, piece),
            ("level-beads-positive-hl", .beadPositive, 4, 5, piece),
            ("level-beads-negative-hl", .beadNegative, 4, 4, piece),
            ("level-zero-whole-hl", .metal, whole, whole, piece),
            ("crown-passed-hl", .crownPassed, 4, 4, crown),
            ("crown-dim-hl", .crownDim, 4, 4, crown),
            ("slab-clear-hl", .lidClear, 3, 3, piece),
            ("slab-touched-hl", .lidTouched, 3, 3, piece),
        ]
        var out: [ParityCase] = []
        for (name, partClass, low, high, scale) in rows {
            out.append(ParityCase(name: name, partClass: partClass, ramp: neutralRamp, beat: 0, highlight: s, low: low,
                                  high: high, codeScale: scale))
        }
        return out
    }()

    /// R03-G07-06: the code-grid uv.x of cell column `cx`: ⌊cx ÷ `codeBand`⌋ ÷ `scale` (exact in float).
    static func codeUV(_ cx: Int, scale: Int) -> Double {
        Double(cx / codeBand) / Double(scale)
    }

    /// R03-G07-06: the decoded code of cell column `cx` of `parityCase` (`VertexCode.code(uvx:scale:)`).
    static func cellCode(_ parityCase: ParityCase, cx: Int) -> Int {
        VertexCode.code(uvx: codeUV(cx, scale: parityCase.codeScale), scale: parityCase.codeScale)
    }

    /// R03-G07-06: the GLSL call of the highlighted shading (the variants' six-argument `bf_shade` overload) with the
    /// five R03-G07-05 arguments `arguments` and the covered strength `strength` (the only place that names the
    /// overload).
    static func highlightCall(_ arguments: String, strength: String) -> String {
        "\(shadeFunction)(\(arguments), \(strength))"
    }

    /// R03-G07-06: the statements of a highlight grid's `main` after the shared cell preamble (the variants' gate, see
    /// the file header): s, g, the cell's code, the covered strength hs and `vec3 o`.
    static func highlightStatements(_ parityCase: ParityCase, partClass: FountainPartClass) -> String {
        let arguments: String = "\(partClass.rawValue), n, v, \(GLSLLiteral.float(parityCase.ramp)), g"
        let scale: Int = parityCase.codeScale
        let u: String = "floor(cell.x / \(GLSLLiteral.float(Double(codeBand)))) / \(GLSLLiteral.float(Double(scale)))"
        let gate: String = "\(GLSLLiteral.float(parityCase.highlight)), \(GLSLLiteral.float(Double(parityCase.low))), "
            + "\(GLSLLiteral.float(Double(parityCase.high))), code"
        return """
            float s = (cell.x + cell.y) / \(GLSLLiteral.float(positionDivisor));
            float g = \(rippleFunction)(s, \(GLSLLiteral.float(Double(parityCase.beat))));
            int code = vc_vertexCode(\(u), \(scale));
            float hs = \(coveredRangeFunction)(\(gate));
            vec3 o = \(shadeFunction)(\(arguments));
            if (hs > 0.0) {
                o = \(highlightCall(arguments, strength: "hs"));
            }

        """
    }

    /// R03-G07-06: the variants' highlight shading that follows `shadingFunction` (the six-argument overloads and
    /// the `vc/highlight.glsl` include, all inside `#ifdef FOUNTAIN_HIGHLIGHT`; the only place that names it).
    static var highlightShading: String {
        BesselFountainShaders.highlightFunction
    }

    /// R03-G07-06: what a highlight grid puts before `shadingFunction`: `highlightDefine` and, when the shaders' own
    /// header, shading function and highlight shading do not already include it, `#include "vc/highlight.glsl"`; ""
    /// for every R03-G07-05 grid (their fragments are unchanged).
    static func highlightPrefix(_ parityCase: ParityCase) -> String {
        guard parityCase.highlight > 0 else { return "" }
        let shaders: String = BesselFountainShaders.header + BesselFountainShaders.shadingFunction + highlightShading
        let include: String = shaders.contains(highlightInclude) ? "" : "#include \"\(highlightInclude)\"\n"
        return highlightDefine + "\n" + include
    }

    /// R03-G07-06: what a highlight grid puts after `shadingFunction`: the variants' highlight shading; "" for every
    /// R03-G07-05 grid.
    static func highlightSuffix(_ parityCase: ParityCase) -> String {
        parityCase.highlight > 0 ? highlightShading : ""
    }

    /// The statements of `parityCase`'s `main` after the shared cell preamble: the ripple position s, the ripple
    /// gain g and `vec3 o`; R03-G07-06: a highlight grid's gated statements.
    static func statements(_ parityCase: ParityCase) -> String {
        if parityCase.highlight > 0, let partClass = parityCase.partClass {
            return highlightStatements(parityCase, partClass: partClass)
        }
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

    /// The parity fragment of `parityCase`: the shaders' header and shading function (R03-G07-06: a highlight grid with
    /// `highlightPrefix` before and the variants' highlight shading after it), then a main of the shared cell
    /// preamble (the cell from `gl_FragCoord`, its normal n and view v), the case's statements and the clamped colour.
    static func fragment(_ parityCase: ParityCase) -> String {
        let main: String = ParityGrid.glslCellPreamble(grid: grid) + statements(parityCase) + """
            color = vec4(clamp(o, 0.0, 1.0), 1.0);
        }
        """
        return BesselFountainShaders.header + "\n" + highlightPrefix(parityCase)
            + BesselFountainShaders.shadingFunction + highlightSuffix(parityCase) + "\n" + main
    }

    /// The expected sRGB colour 0 … 1 of cell (`cx`, `cy`): the twin's shading, or the encoded linear backdrop;
    /// R03-G07-06: a highlight grid's twin at the covered strength of the cell's code.
    static func twin(_ parityCase: ParityCase, cx: Int, cy: Int, look: FountainLook) -> SIMD3<Double> {
        let s: Double = Double(cx + cy) / positionDivisor
        guard let partClass = parityCase.partClass else {
            return LitShading.encode(FountainShading.backdrop(q: backdropReach * s, look: look))
        }
        let g: Double = FountainShading.ripple(radius: s, look: look, beat: parityCase.beat)
        guard parityCase.highlight > 0 else {
            return FountainShading.color(class: partClass, normal: ParityGrid.normal(cx),
                                         toViewer: ParityGrid.toViewer(cy), ramp: parityCase.ramp, ripple: g,
                                         look: look)
        }
        let covered: Double = SelectionHighlight<Int>.covered(strength: parityCase.highlight,
                                                              low: Double(parityCase.low),
                                                              high: Double(parityCase.high),
                                                              code: cellCode(parityCase, cx: cx))
        return FountainShading.color(class: partClass, normal: ParityGrid.normal(cx), toViewer: ParityGrid.toViewer(cy),
                                     ramp: parityCase.ramp, ripple: g, look: look, highlight: covered)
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
            pairs.insert(ParityGrid.pair(slot: slot, tier: parityCase.tier, tierCount: tierCount))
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
        var everyClass: Set<Int> = [
            ParityGrid.pair(slot: Self.backdropSlot, tier: Self.tier, tierCount: Self.tierCount),
        ]
        for partClass in Self.classes {
            everyClass.insert(ParityGrid.pair(slot: partClass.rawValue, tier: Self.tier, tierCount: Self.tierCount))
        }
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
            wanted.insert(ParityGrid.pair(slot: FountainPartClass.water.rawValue, tier: tier,
                                          tierCount: Self.tierCount))
            wanted.insert(ParityGrid.pair(slot: FountainPartClass.lidClear.rawValue, tier: tier,
                                          tierCount: Self.tierCount))
        }
        #expect(result.pairs == wanted, "water and lidClear have a grid at tiers 1 … 3: \(result.pairs.sorted())")
    }

    // MARK: - R03-G07-09 T-R03G0709-010 the 48 class × tier grids (FR-R03G0709-005; US2; analysis A1)

    @Test func classTierGridsMatchTheTwin() throws {
        #expect(FountainLookTable.standard.tiers.count == Self.tierCount,
                "the standard table has \(Self.tierCount) tiers")
        let wantedCount: Int = Self.classTierNames.count * (Self.tierCount - 1)
        #expect(Self.classTierNames.count == 10, "\(Self.classTierNames.count) classes without tier grids, not 10")
        #expect(Self.classTierCases.count == wantedCount,
                "\(Self.classTierCases.count) class tier cases, not \(wantedCount)")
        for parityCase in Self.cases + Self.highlightCases {
            #expect(parityCase.tier == Self.tier, "\(parityCase.name): the earlier grids keep tier \(Self.tier)")
        }
        var names: Set<String> = []
        for parityCase in Self.cases + Self.tierCases + Self.highlightCases + Self.classTierCases {
            names.insert(parityCase.name)
        }
        let total: Int = Self.cases.count + Self.tierCases.count + Self.highlightCases.count
            + Self.classTierCases.count
        #expect(names.count == total, "every grid has its own name: \(names.count) of \(total)")
        for entry in Self.classTierNames {
            var base: ParityCase?
            for parityCase in Self.cases where parityCase.name == entry.className { base = parityCase }
            #expect(base?.partClass == entry.partClass, "\(entry.className) is a tier-0 case of its class")
            for tier in 1..<Self.tierCount {
                #expect(names.contains("\(entry.className)-tier\(tier)"), "\(entry.className) has tier \(tier)")
            }
        }
        for parityCase in Self.classTierCases {
            #expect(parityCase.highlight == 0 && parityCase.partClass != nil && parityCase.beat == 0,
                    "\(parityCase.name): a class tier grid is an unhighlighted part grid at beat 0")
            #expect(parityCase.tier >= 1 && parityCase.tier < Self.tierCount,
                    "\(parityCase.name): tier \(parityCase.tier) is one of 1 … 3")
            let wantedRamp: Double = parityCase.partClass == .waterRising ? 1 : Self.neutralRamp
            #expect(parityCase.ramp == wantedRamp, "\(parityCase.name): ramp \(parityCase.ramp), not \(wantedRamp)")
            #expect(!Self.fragment(parityCase).contains(Self.highlightDefine),
                    "\(parityCase.name): the class tier grids compile without the highlight define")
        }

        // The 48 pairs: the earlier class and tier grids count as they are; the 30 new ones complete them.
        let earlier: Set<Int> = Self.listedPairs(Self.cases).union(Self.listedPairs(Self.tierCases))
        let added: Set<Int> = Self.listedPairs(Self.classTierCases)
        #expect(earlier.count == 18, "\(earlier.count) (class, tier) pairs in the earlier grids, not 18")
        #expect(added.count == wantedCount && earlier.isDisjoint(with: added),
                "the new grids add \(added.count) pairs none of which an earlier grid covers")
        var slots: [Int] = []
        for partClass in Self.classes { slots.append(partClass.rawValue) }
        let everyPair: Set<Int> = ParityGrid.everyPair(slots: slots, tierCount: Self.tierCount)
        #expect(everyPair.count == Self.classes.count * Self.tierCount, "48 (class, tier) pairs: \(everyPair.count)")
        #expect(earlier.union(added) == everyPair,
                "every class has a grid at every tier: missing \(everyPair.subtracting(earlier.union(added)).sorted())")

        let result: (grids: Int, pairs: Set<Int>) = try Self.compareGrids(Self.classTierCases,
                                                                          label: "class tier grids")
        #expect(result.grids == Self.classTierCases.count,
                "\(result.grids) class tier grids compared, not \(Self.classTierCases.count)")
        #expect(result.pairs == added, "the drawn grids cover the 30 new pairs: \(result.pairs.sorted())")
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

    // MARK: - R03-G07-06 T-R03G0706-026 the highlight grids (FR-R03G0706-006; SC-R03G0706-007; research D6)

    /// The lit drawing's highlight (contract: `BesselFountainLitDrawing.setHighlight(_:gain:)`; the only use of the
    /// API drafted in parallel in this file).
    static func highlight(_ drawing: BesselFountainLitDrawing, _ selection: FountainSelection?, gain: Double) {
        drawing.setHighlight(selection, gain: gain)
    }

    @Test func highlightGridsMatchTheTwin() throws {
        let strength: Double = SelectionHighlight<Int>.strength(Self.highlightGain)
        #expect(strength == 0.5, "the standard gain gives strength 0.5: \(strength)")
        #expect(FountainInputSettings.standard.highlightGain == Self.highlightGain, "the grids use the standard gain")
        #expect(HighlightUniforms.wholePart == -1, "a whole-part highlight covers code -1")
        for parityCase in Self.cases + Self.tierCases {
            #expect(parityCase.highlight == 0, "\(parityCase.name): the R03-G07-05 grids carry no highlight")
            #expect(!Self.fragment(parityCase).contains(Self.highlightDefine),
                    "\(parityCase.name): the R03-G07-05 grids compile without the highlight define")
        }

        // The variant sources: the six part programs define no highlight; 7, 8 and 9 are their highlight variants.
        for base in Self.partPrograms {
            let source: String = BesselFountainShaders.fragment(program: base)
            #expect(!source.contains(Self.highlightDefine), "program \(base) defines no highlight")
        }
        for pair in Self.variants {
            let source: String = BesselFountainShaders.fragment(program: pair.variant)
            #expect(source.contains(Self.highlightDefine), "program \(pair.variant) defines FOUNTAIN_HIGHLIGHT")
            #expect(source.contains("#define BF_PROGRAM \(pair.base)"),
                    "program \(pair.variant) shades as program \(pair.base)")
            #expect(source.contains("\(Self.coveredRangeFunction)("),
                    "program \(pair.variant) gates by \(Self.coveredRangeFunction)")
            let uniforms: String = [HighlightUniforms.strength, HighlightUniforms.code, HighlightUniforms.codeHigh]
                .joined(separator: ", ")
            #expect(source.contains(HighlightUniforms.strength) && source.contains(HighlightUniforms.code)
                    && source.contains(HighlightUniforms.codeHigh), "program \(pair.variant) reads \(uniforms)")
            #expect(source.contains("\(Self.shadeFunction)("), "program \(pair.variant) shades with bf_shade")
            #expect(BesselFountainShaders.programOrder.contains(pair.variant),
                    "program \(pair.variant) is drawn (programOrder)")
        }
        let order: [Int] = BesselFountainShaders.programOrder
        // R03-G07-07 appends the clue variants 10 … 13 (research D9).
        #expect(Set(order) == Set(0...13) && order.count == 14,
                "programOrder holds the classes 0 … 6, highlight variants 7 … 9, clue variants 10 … 13: \(order)")
        #expect(Array(order.prefix(7)) == [6, 0, 1, 2, 3, 4, 5],
                "the R03-G07-05 draw order is unchanged and the variants are appended: \(order)")

        // Every code grid has covered and uncovered cells; every highlight case has its own name.
        for parityCase in Self.highlightCases {
            var covered: Int = 0
            var plain: Int = 0
            var codes: Set<Int> = []
            for cx in 0..<Self.grid {
                let code: Int = Self.cellCode(parityCase, cx: cx)
                codes.insert(code)
                let hs: Double = SelectionHighlight<Int>.covered(strength: parityCase.highlight,
                                                                 low: Double(parityCase.low),
                                                                 high: Double(parityCase.high), code: code)
                if hs > 0 { covered += 1 } else { plain += 1 }
            }
            #expect(codes == Set(0..<(Self.grid / Self.codeBand)), "\(parityCase.name): codes \(codes.sorted())")
            #expect(covered > 0, "\(parityCase.name): the grid has highlighted cells")
            if parityCase.low >= 0 {
                #expect(plain > 0, "\(parityCase.name): the grid has cells of other elements")
            } else {
                #expect(plain == 0, "\(parityCase.name): the whole part is highlighted")
            }
        }
        var names: Set<String> = []
        for parityCase in Self.cases + Self.tierCases + Self.highlightCases { names.insert(parityCase.name) }
        #expect(names.count == Self.cases.count + Self.tierCases.count + Self.highlightCases.count,
                "every grid has its own name")
        #expect(Self.highlightCases.count == 8, "\(Self.highlightCases.count) highlight grids, not 8")

        let result: (grids: Int, pairs: Set<Int>) = try Self.compareGrids(Self.highlightCases,
                                                                          label: "highlight grids")
        #expect(result.grids == Self.highlightCases.count,
                "\(result.grids) highlight grids compared, not \(Self.highlightCases.count)")
        var wanted: Set<Int> = []
        let shown: [FountainPartClass] = [
            .modeBead, .beadPositive, .beadNegative, .metal, .crownPassed, .crownDim, .lidClear, .lidTouched,
        ]
        for partClass in shown {
            wanted.insert(ParityGrid.pair(slot: partClass.rawValue, tier: Self.tier, tierCount: Self.tierCount))
        }
        #expect(result.pairs == wanted, "beads, stand, crowns and slabs have highlight grids: \(result.pairs.sorted())")
    }

    // MARK: - R03-G07-06 the R03-G07-05 lit stills with nothing selected (SC-R03G0706-007)

    @Test func unselectedLitStillsAreUnchanged() throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        let gain: Double = Self.highlightGain
        let size: Int = BesselFountainLitStillTests.size
        #expect(Set(Self.pinnedLitStills.keys) == Set(BesselFountainLitStillTests.stillIDs),
                "a pinned digest per R03-G07-05 lit still")
        for id in BesselFountainLitStillTests.stillIDs {
            let entry: FountainCurriculumEntry = try BesselFountainLitStillTests.entry(id, in: curriculum)
            let level: BesselFountainLevel = entry.level
            // (1) The stored still, drawn as the R03-G07-05 test draws it (reused): the committed digest.
            let m: BesselFountainLitStillTests.LitMeasure = try BesselFountainLitStillTests.measure(entry, tier: 0)
            let hex: String = try StillProbe.record(m.withGlow, id: id, folder: nil)
            let pinned: String = Self.pinnedLitStills[id] ?? ""

            // (2) One glowing presentation: never highlighted, then a dial, a crown and a slab set and cleared.
            let reference: BesselFountainLitDrawing = try BesselFountainLitStillTests.drawing(entry)
            reference.setBeat(0)
            let host: RenderHost = try RenderHost(scene: try BesselFountainLitStillTests.glowing(reference, tier: 0))
            let never: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            let shown: BesselFountainLitDrawing = try BesselFountainLitStillTests.drawing(entry)
            shown.setBeat(0)
            let scene: EffectScene = try BesselFountainLitStillTests.glowing(shown, tier: 0)
            host.replaceScene(scene)
            var selections: [[FountainSelection]] = [[.dial(slot: 0, dial: .mode)]]
            // Any crown counts: a crown inside the water column is covered from the still camera.
            if !level.crowns.isEmpty { selections.append(level.crowns.indices.map { FountainSelection.crown($0) }) }
            if !BesselFountainSceneCompiler.lidSlabs(level.lids).isEmpty { selections.append([.slab(0)]) }
            var changed: Int = 0
            for group in selections {
                for selection in group {
                    Self.highlight(shown, selection, gain: gain)
                    let lit: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
                    if lit != never {
                        changed += 1
                        break
                    }
                }
            }
            Self.highlight(shown, nil, gain: gain)
            let cleared: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            for part in shown.snapshot?.parts ?? [] {
                let built: Int? = shown.programClass(part.kind, part.index)
                #expect(built == BesselFountainShaders.program(of: part.kind),
                        "\(id): \(part.kind) \(part.index) is in its base class after clearing")
            }
            Self.highlight(shown, .dial(slot: 0, dial: .mode), gain: 0)
            let zeroGain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            #expect(shown.fallbackReason == nil, "\(id): \(shown.fallbackReason ?? "")")
            #expect(scene.lastError == nil && host.lastError == nil, "\(id): the host keeps presenting")
            BesselFountainLitStillTests.finish(host, "\(id) unselected")

            print("PROBE input-unselected \(id) sha256=\(hex) equal=\(hex == pinned) cleared=\(cleared == never)")
            #expect(hex == pinned, "\(id): the unselected still is the R03-G07-05 lit still")
            #expect(changed == selections.count, "\(id): \(changed) of \(selections.count) highlights show")
            #expect(cleared == never, "\(id): a cleared highlight draws the never-selected frame")
            #expect(zeroGain == never, "\(id): gain 0 highlights nothing")
        }
    }
}
#endif
