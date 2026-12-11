// PhasePrismLookParityTests — feature R03-G08-05 T-R03G0805-007 (agent D) (FR-R03G0805-001, 005, 007, 008;
// SC-R03G0805-001, SC-R03G0805-007; US1; research D3, D4, D5, D6; contracts/look.md). The GLSL shading of
// `PhasePrismShaders` equals its CPU twin `PrismShading` within 2/255 per channel:
//   - `pp_shade(cls, n, v, t, dial, layer)` equals `PrismShading.color(class:normal:toViewer:look:packet:intensity:
//     solved:dial:layer:layers:beat:)` on a 64 × 64 grid per case at the tier-0 look of `PrismLookTable.standard`:
//     beads of each packet at intensities t = 1/64, 1/4 and 1, each at beats 0 and 120; solved beads of each packet
//     (t = 1, beat 120); ringFull; ringDim; cageLit; metal (the class of the frame, arm marks, hub, lock, harmonic
//     marks, collar and dark cages); chamber at each of the four dials; pointer; source of each packet (beat 120).
//     Cell (x, y): the shared `ParityGrid.normal(x)` and `ParityGrid.toViewer(y)` (normal angle π/2 · x/63 about y,
//     view angle π/2 · y/63 about x). The class, intensity, dial and layer are literals of the call; the packet
//     colour, solved flag, grid layers and beat are written per grid by the shaders' own setters (`setLookUniforms`,
//     `setPacket`, `setSolved`, `setGrid`, `setBeat`), as the lit drawing writes them per draw. A bead's layer is
//     x + y of 126 layers (shimmer position 0 … 1, research D4), every other class uses layer 0 (the source's shimmer
//     is at position 0 on both sides), so the travelling wave is compared too (beat 120 is a quarter of the period
//     480).
//   - `pp_backdrop(q)` equals `PrismShading.backdrop(q:look:palette:)` (sRGB) for each of the five palettes on the
//     same grid with q = 1.5 · (x + y) ÷ 126 (0 … 1.5, past the gradient's radius 1, so its clamp is exercised); the
//     palette's inner colour is a look uniform (`setLookUniforms`).
//   - tierGridsMatchTheTwin: a full bead (packet 0, t = 1, beat 120) and the chamber at dial 1 at tiers 1 … 3 (tier 3
//     has no film and no shimmer), each bound to its own tier's look.
//   Every grid goes through the shared `ParityRun.draw` (one host, each `ParityScene` replacing the previous one) and
//   `ParityGrid.inspect`, which prints `PROBE look-parity <case> <maxError>`; the host is destroyed with 0 leaked GPU
//   objects. Every class of `PrismPartClass` (the backdrop included) has a grid.
//   - the look-table digest is 64 lowercase hex digits, stable across reads, printed as `PROBE look-digest <hex>` (the
//     lead pins it, T-R03G0805-018; look-27 and look-26 must print the same value).
// The parity fragment is `PhasePrismShaders.header`, `PhasePrismShaders.shadingFunction` and a `main` of the shared
// cell preamble, the case's call and the clamped colour. The six part programs and the backdrop fragment are checked to
// call those same functions, so the grids test what the drawing draws. Explicit types, plain loops.
// R03-G08-06 T-R03G0806-026 (agent G) (FR-R03G0806-006; SC-R03G0806-007; research D6, D8 lift M7; data-model.md
// §PrismShading highlight, §Highlight coverage (drawing); contracts/interaction.md §PhasePrismExperience (iOS)):
//   - highlightGridsMatchTheTwin adds ten grids at the same 64 × 64 cells and the tier-0 look, each at the strength
//     s = `SelectionHighlight<Int>.strength(0.5)` of the standard `PrismInputSettings.highlightGain`, through the gate
//     of the highlight variants (classes 7 cages, 8 chambers, 9 sources, 10 rings): code = vc_vertexCode(u, scale)
//     over the code grid u = ⌊x ÷ 8⌋ ÷ scale (codes 0 … 7, exact in float, so `VertexCode.code(uvx:scale:)` and the
//     GLSL decode agree), hs = vc_highlightCovered(s, want, code), the R03-G08-05 `pp_shade(…)` where hs is 0 and the
//     seven-argument `pp_shade(…, hs)` elsewhere; the twin is `PrismShading.color(…, highlight:)` with
//     `SelectionHighlight<Int>.covered(strength: s, want:, code:)`:
//       - a selected chamber (whole part, want −1): its glass at dial 1 `chamber-d1-hl`, its pointer `pointer-hl` and
//         its metal (arm marks, hub, lock) `chamber-metal-hl`;
//       - a selected source (whole part): the emitter of each packet `source-p<p>-hl` (beat 120);
//       - a selected ring (rings scale 32, want r + 1 = 4): `ringFull-hl`, `ringDim-hl`;
//       - a selected cage (cages scale 16, want t + 1 = 3): `cageLit-hl` and a dark cage `cage-metal-hl`.
//     Every code grid holds covered and uncovered cells (other rings and cages keep the R03-G08-05 shading); a
//     whole-part grid is covered everywhere. The overloads and the uniforms sit inside `#ifdef PRISM_HIGHLIGHT` in
//     `PhasePrismShaders.highlightFunction` (the six R03-G08-05 part programs keep their sources), so these grids'
//     fragments put `#define PRISM_HIGHLIGHT` before `shadingFunction` and the highlight function after it, as the
//     variant programs do; the R03-G08-05 grids' fragments are unchanged. The test also checks the variant sources:
//     classes 7, 8, 9 and 10 define `PRISM_HIGHLIGHT` over `PP_PROGRAM` 1, 2, 3 and 4, read `u_highlight` and
//     `u_highlightCode` through `vc_highlightCovered`, and join `programOrder` after the R03-G08-05 order; classes
//     0 … 5 define no highlight. Every grid prints `PROBE look-parity <case> <maxError>` and must be within 2/255.
//   - unselectedLitStillsAreUnchanged (SC-R03G0806-007): the five R03-G08-05 lit stills, drawn exactly as
//     `PhasePrismLitStillTests.measure` draws the stored stills (reused, not copied), keep the SHA-256 of the
//     committed PNGs of docs/apps/phase-prism/stills-lit (identical on iOS 27 and iOS 26; `pinnedLitStills`); and on
//     one glowing presentation a chamber, a source, a ring and (when the level has traps) a cage highlight set and
//     cleared (and a chamber at gain 0) draw the frame of a presentation that never had one, with every part back in
//     its base class. Prints `PROBE input-unselected <id> sha256=<hex> equal=<bool> cleared=<bool>`.
// R03-G08-09 T-R03G0809-021 (agent E) (FR-R03G0809-005; US2; research D11 lift Q1; analysis M2):
// classTierGridsMatchTheTwin completes the 32 (class, tier) grids, the 8 surface classes of `PrismPartClass` (metal,
// chamber, pointer, source, bead, ringFull, ringDim, cageLit) × tiers 0 … 3, at the same 64 × 64 cells, every cell
// within 2/255:
//   - 14 pairs are earlier grids and count as they are: every class at tier 0 (`cases`) and bead and chamber at
//     tiers 1 … 3 (`tierCases`); they are not drawn again;
//   - the 18 others are a new list `classTierCases` of cases `<class>-tier<t>` (class metal, pointer, source,
//     ringFull, ringDim or cageLit, t = 1 … 3), built by the shared `ParityGrid.tierCases` from each class's tier-0
//     case (source at packet 0 and beat 120, the others at beat 0), drawn as the earlier grids (`ParityScene` bound
//     with `setLookUniforms` to `PrismLookTable.standard`'s look of the case's own tier) against `PrismShading.color`
//     at that look, each through the shared `ParityGrid.inspect` (`PROBE look-parity <case> <maxError>`).
//   The test expects 18 grids compared with the 18 new pairs, every name of `cases`, `tierCases`, `highlightCases`
//   and `classTierCases` unique, and `ParityGrid.pairs` of `cases`, `tierCases` and the new cases (the backdrop
//   skipped by a nil slot) to equal `ParityGrid.everyPair` of the 8 slots × 4 tiers (32 pairs). `slot(_:)` and the
//   single-tier wanted sets use the shared `ParityGrid.pair`. Every earlier case keeps its name, tier, bound,
//   fragment and PROBE value.
#if os(iOS)
import Foundation
import PhasePrismCore
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import PhasePrismExperience
@testable import PhasePrismScene

@Suite(.serialized) @MainActor struct PhasePrismLookParityTests {
    /// Cells per side (the shared `ParityGrid.side`, 64).
    static let grid: Int = ParityGrid.side
    /// The largest allowed difference between a GPU byte and round(twin × 255).
    static let toleranceBytes: Int = 2
    /// The bead layers of the grid: a bead's layer is x + y of `gridLayers` (shimmer position 0 … 1).
    static let gridLayers: Int = 126
    /// The backdrop's q of cell (x, y) is `backdropReach` × (x + y) ÷ `gridLayers` (0 … 1.5).
    static let backdropReach: Double = 1.5
    /// The GLSL shading function of the programs (research D3; GLSL ES reserves the gl_ prefix, so `pp_`).
    static let shadeFunction: String = "pp_shade"
    /// The GLSL shimmer gain (`vc_travellingGain` at the look's wave, research D4).
    static let shimmerFunction: String = "pp_shimmer"
    /// The GLSL backdrop function of the backdrop fragment.
    static let backdropFunction: String = "pp_backdrop"
    /// The tier of the class grids.
    static let tier: Int = 0
    /// The look tiers, 0 … 3 (`PrismLookTable.standard.looks.count`).
    static let tierCount: Int = 4
    /// The bead intensities and beats of the bead grids (T-R03G0805-007).
    static let beadIntensities: [Double] = [1.0 / 64, 0.25, 1]
    static let beadBeats: [Int] = [0, 120]
    /// The beat of the solved-bead, source and tier grids (a quarter of the period, the wave's crest moves).
    static let movingBeat: Int = 120
    /// The six part programs of `PhasePrismShaders.fragment(program:)`: 0 frame, 1 cages, 2 chambers, 3 sources,
    /// 4 rings, 5 lights (contracts/look.md).
    static let partPrograms: ClosedRange<Int> = 0...5
    /// The packets of the look (three colours).
    static let packets: Int = 3
    /// The chamber dials 0 … 3 (one film thickness each).
    static let dials: Int = 4

    /// R03-G08-06: the highlight gain of the highlight grids, the standard `PrismInputSettings.highlightGain`.
    static let highlightGain: Double = 0.5
    /// R03-G08-06: the columns of one code band of a highlight grid (8 bands, codes 0 … 7).
    static let codeBand: Int = 8
    /// R03-G08-06: the ring and the trap whose codes the ring and cage grids highlight (codes r + 1 = 4, t + 1 = 3).
    static let highlightRing: Int = 3
    static let highlightTrap: Int = 2
    /// R03-G08-06: the GLSL library file of `vc_highlightCovered` (lift L8).
    static let highlightInclude: String = "vc/highlight.glsl"
    /// R03-G08-06: the GLSL library file of `vc_saturatedIfWhite` (lift M7).
    static let saturateInclude: String = "vc/saturate.glsl"
    /// R03-G08-06: the define of the highlight variant programs (contract §PhasePrismExperience (iOS)).
    static let highlightDefine: String = "#define PRISM_HIGHLIGHT"
    /// R03-G08-06: the GLSL gate of the variants (lift L8).
    static let coveredFunction: String = "vc_highlightCovered"
    /// R03-G08-06: the highlight variant classes (7 cages, 8 chambers, 9 sources, 10 rings) and the base class each
    /// shades as.
    static let variants: [(variant: Int, base: Int)] = [(7, 1), (8, 2), (9, 3), (10, 4)]
    /// R03-G08-05's draw order, which the variants follow (backdrop, then the six part programs).
    static let baseOrder: [Int] = [6, 0, 1, 2, 3, 4, 5]
    /// R03-G08-06: the R03-G08-05 lit stills' SHA-256: the committed PNGs of docs/apps/phase-prism/stills-lit/ios27
    /// and ios26 (byte-identical), as `StillProbe.record` hashes them.
    static let pinnedLitStills: [String: String] = [
        "pp-001": "c4c6f0baf56114cd473366a383e6ccd5887616b261c8dce8c2a11245804a845c",
        "pp-021": "eac0c0125143862fe47c47164e8066df0bfad8f74a919463ca488e0811878b3b",
        "pp-041": "4776c919ef74c81ebefb97d2525e01b27a9cda008b9b8393aae6fe2958bbf832",
        "pp-061": "834913cc1ee501eb41262aa590453d249903ae17ca42a1a37468273957f3e8da",
        "pp-081": "b1345b0df55b34bd1d3b330fd3491d1a0eebb37c458f63aac27c34b4426df0a7",
    ]

    /// One parity case: a printed name, the part class (nil for the backdrop), the packet, intensity, solved flag,
    /// dial, beat, palette and look tier; R03-G08-06: the highlight strength (0: the R03-G08-05 call and fragment),
    /// the wanted code (`HighlightUniforms.wholePart` −1: the whole part) and the code scale of the cells' code grid.
    struct ParityCase: Sendable {
        let name: String
        let partClass: PrismPartClass?
        var packet: Int = 0
        var intensity: Double = 0
        var solved: Bool = false
        var dial: Int = 0
        var beat: Int = 0
        var palette: PrismPalette = .quartz
        var tier: Int = 0
        var highlight: Double = 0
        var want: Int = HighlightUniforms.wholePart
        var codeScale: Int = PrismPartCodes.chamberScale
    }

    /// A short, stable text of an intensity for case names ("1/64", "1/4", "1").
    static func intensityName(_ t: Double) -> String {
        if t >= 1 { return "1" }
        return "1/\(Int((1 / t).rounded()))"
    }

    /// The class grids (see the file header).
    static let cases: [ParityCase] = {
        var out: [ParityCase] = []
        for packet in 0..<packets {
            for t in beadIntensities {
                for beat in beadBeats {
                    out.append(ParityCase(name: "bead-p\(packet)-t\(intensityName(t))-b\(beat)", partClass: .bead,
                                          packet: packet, intensity: t, beat: beat))
                }
            }
            out.append(ParityCase(name: "bead-solved-p\(packet)", partClass: .bead, packet: packet, intensity: 1,
                                  solved: true, beat: movingBeat))
        }
        out.append(ParityCase(name: "ringFull", partClass: .ringFull))
        out.append(ParityCase(name: "ringDim", partClass: .ringDim))
        out.append(ParityCase(name: "cageLit", partClass: .cageLit))
        out.append(ParityCase(name: "metal", partClass: .metal))
        for dial in 0..<dials {
            out.append(ParityCase(name: "chamber-d\(dial)", partClass: .chamber, dial: dial))
        }
        out.append(ParityCase(name: "pointer", partClass: .pointer))
        for packet in 0..<packets {
            out.append(ParityCase(name: "source-p\(packet)", partClass: .source, packet: packet, beat: movingBeat))
        }
        for palette in PrismPalette.allCases {
            out.append(ParityCase(name: "backdrop-\(palette.name)", partClass: nil, palette: palette))
        }
        return out
    }()

    /// The tier grids: a full bead (packet 0, beat 120) and the chamber at dial 1 at tiers 1 … 3.
    static let tierCases: [ParityCase] = {
        var out: [ParityCase] = []
        for tier in 1..<tierCount {
            out.append(ParityCase(name: "bead-p0-t1-b120-tier\(tier)", partClass: .bead, intensity: 1,
                                  beat: movingBeat, tier: tier))
            out.append(ParityCase(name: "chamber-d1-tier\(tier)", partClass: .chamber, dial: 1, tier: tier))
        }
        return out
    }()

    /// The ten highlight grids of R03-G08-06 T-R03G0806-026 (see the file header), at strength
    /// `SelectionHighlight<Int>.strength(highlightGain)`.
    static let highlightCases: [ParityCase] = {
        let s: Double = SelectionHighlight<Int>.strength(highlightGain)
        let whole: Int = HighlightUniforms.wholePart
        let ring: Int = highlightRing + 1
        let trap: Int = highlightTrap + 1
        let ringScale: Int = PrismPartCodes.ringScale
        let cageScale: Int = PrismPartCodes.cageScale
        var out: [ParityCase] = [
            ParityCase(name: "chamber-d1-hl", partClass: .chamber, dial: 1, highlight: s, want: whole),
            ParityCase(name: "pointer-hl", partClass: .pointer, highlight: s, want: whole),
            ParityCase(name: "chamber-metal-hl", partClass: .metal, highlight: s, want: whole),
        ]
        for packet in 0..<packets {
            out.append(ParityCase(name: "source-p\(packet)-hl", partClass: .source, packet: packet, beat: movingBeat,
                                  highlight: s, want: whole, codeScale: PrismPartCodes.sourceScale))
        }
        out.append(ParityCase(name: "ringFull-hl", partClass: .ringFull, highlight: s, want: ring,
                              codeScale: ringScale))
        out.append(ParityCase(name: "ringDim-hl", partClass: .ringDim, highlight: s, want: ring, codeScale: ringScale))
        out.append(ParityCase(name: "cageLit-hl", partClass: .cageLit, highlight: s, want: trap, codeScale: cageScale))
        out.append(ParityCase(name: "cage-metal-hl", partClass: .metal, highlight: s, want: trap,
                              codeScale: cageScale))
        return out
    }()

    /// R03-G08-09: the six classes whose tiers 1 … 3 had no grid (every surface class but bead and chamber), each
    /// with the name of its tier-0 case in `cases` (the class's name in the new case names).
    static let classTierNames: [(className: String, base: String)] = [
        (className: "metal", base: "metal"), (className: "pointer", base: "pointer"),
        (className: "source", base: "source-p0"), (className: "ringFull", base: "ringFull"),
        (className: "ringDim", base: "ringDim"), (className: "cageLit", base: "cageLit"),
    ]

    /// R03-G08-09 T-R03G0809-021: the 18 new class × tier grids "<class>-tier<t>" (t = 1 … 3), each a copy of the
    /// class's tier-0 case (source at packet 0 and beat 120, the others at beat 0) at its own tier, built by the
    /// shared `ParityGrid.tierCases` (never appended to `tierCases`).
    static let classTierCases: [ParityCase] = ParityGrid.tierCases(
        representatives: classTierNames, in: cases, tiers: 1..<tierCount,
        name: { (parityCase: ParityCase) -> String in parityCase.name },
        make: { (base: ParityCase, className: String, tier: Int) -> ParityCase in
            ParityCase(name: "\(className)-tier\(tier)", partClass: base.partClass, packet: base.packet,
                       intensity: base.intensity, solved: base.solved, dial: base.dial, beat: base.beat,
                       palette: base.palette, tier: tier)
        })

    /// R03-G08-09: the (class, tier) pairs of `list` through the shared `ParityGrid.pairs`, without drawing (part grids
    /// only: the backdrop has no part class here and is skipped).
    static func listedPairs(_ list: [ParityCase]) -> Set<Int> {
        ParityGrid.pairs(list, tierCount: tierCount, slot: { (parityCase: ParityCase) -> Int? in
            parityCase.partClass?.rawValue
        }, tier: { (parityCase: ParityCase) -> Int in parityCase.tier })
    }

    /// R03-G08-06: the code-grid uv.x of cell column `cx`: ⌊cx ÷ `codeBand`⌋ ÷ `scale` (exact in float).
    static func codeUV(_ cx: Int, scale: Int) -> Double {
        Double(cx / codeBand) / Double(scale)
    }

    /// R03-G08-06: the decoded code of cell column `cx` of `parityCase` (`VertexCode.code(uvx:scale:)`).
    static func cellCode(_ parityCase: ParityCase, cx: Int) -> Int {
        VertexCode.code(uvx: codeUV(cx, scale: parityCase.codeScale), scale: parityCase.codeScale)
    }

    /// The (class, tier) slot of a case: the class's raw value (the backdrop has its own class) × `tierCount` + tier.
    static func slot(_ parityCase: ParityCase) -> Int {
        ParityGrid.pair(slot: (parityCase.partClass ?? .backdrop).rawValue, tier: parityCase.tier, tierCount: tierCount)
    }

    /// Whether the case's class shimmers along the grid (a bead: its layer is x + y; every other class layer 0).
    static func movesAlongGrid(_ parityCase: ParityCase) -> Bool {
        parityCase.partClass == .bead
    }

    /// The statements of `parityCase`'s `main` after the shared cell preamble: `vec3 o`, the case's colour. The packet
    /// colour, solved flag, grid layers and beat are uniforms (`bind`); the class, intensity, dial and layer are
    /// literals of the call (a bead's layer is x + y, every other class layer 0).
    static func statements(_ parityCase: ParityCase) -> String {
        if parityCase.highlight > 0, let partClass = parityCase.partClass {
            return highlightStatements(parityCase, partClass: partClass)
        }
        let position: String = "(cell.x + cell.y)"
        guard let partClass = parityCase.partClass else {
            let layers: String = GLSLLiteral.float(Double(gridLayers))
            return """
                vec3 o = \(backdropFunction)(\(GLSLLiteral.float(backdropReach)) * \(position) / \(layers));

            """
        }
        let layer: String = movesAlongGrid(parityCase) ? position : "0.0"
        let call: String = "\(shadeFunction)(\(partClass.rawValue), n, v, "
            + "\(GLSLLiteral.float(parityCase.intensity)), \(parityCase.dial), \(layer))"
        return """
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
        return PhasePrismShaders.header + "\n" + highlightPrefix(parityCase) + PhasePrismShaders.shadingFunction
            + highlightSuffix(parityCase) + "\n" + main
    }

    /// R03-G08-06: the GLSL call of the highlighted shading (the variants' seven-argument `pp_shade` overload) with
    /// the six R03-G08-05 arguments `arguments` and the covered strength `strength` (the only place that names the
    /// overload).
    static func highlightCall(_ arguments: String, strength: String) -> String {
        "\(shadeFunction)(\(arguments), \(strength))"
    }

    /// R03-G08-06: the statements of a highlight grid's `main` after the shared cell preamble (the variants' gate, see
    /// the file header): the cell's code, the covered strength hs and `vec3 o`. A highlight grid's class shimmers at
    /// layer 0 (no bead grid is highlighted).
    static func highlightStatements(_ parityCase: ParityCase, partClass: PrismPartClass) -> String {
        let arguments: String = "\(partClass.rawValue), n, v, \(GLSLLiteral.float(parityCase.intensity)), "
            + "\(parityCase.dial), 0.0"
        let scale: Int = parityCase.codeScale
        let u: String = "floor(cell.x / \(GLSLLiteral.float(Double(codeBand)))) / \(GLSLLiteral.float(Double(scale)))"
        let gate: String = "\(GLSLLiteral.float(parityCase.highlight)), \(GLSLLiteral.float(Double(parityCase.want))), "
            + "code"
        return """
            int code = vc_vertexCode(\(u), \(scale));
            float hs = \(coveredFunction)(\(gate));
            vec3 o = \(shadeFunction)(\(arguments));
            if (hs > 0.0) {
                o = \(highlightCall(arguments, strength: "hs"));
            }

        """
    }

    /// R03-G08-06: the variants' highlight shading that follows `shadingFunction` (the seven-argument overloads and
    /// the includes, all inside `#ifdef PRISM_HIGHLIGHT`; the only place that names it).
    static var highlightShading: String {
        PhasePrismShaders.highlightFunction
    }

    /// R03-G08-06: what a highlight grid puts before `shadingFunction`: `highlightDefine` and, when the shaders' own
    /// header, shading function and highlight shading do not already include them, `#include "vc/highlight.glsl"` and
    /// `#include "vc/saturate.glsl"`; "" for every R03-G08-05 grid (their fragments are unchanged).
    static func highlightPrefix(_ parityCase: ParityCase) -> String {
        guard parityCase.highlight > 0 else { return "" }
        let shaders: String = PhasePrismShaders.header + PhasePrismShaders.shadingFunction + highlightShading
        var out: String = highlightDefine + "\n"
        for include in [highlightInclude, saturateInclude] where !shaders.contains(include) {
            out += "#include \"\(include)\"\n"
        }
        return out
    }

    /// R03-G08-06: what a highlight grid puts after `shadingFunction`: the variants' highlight shading; "" for every
    /// R03-G08-05 grid.
    static func highlightSuffix(_ parityCase: ParityCase) -> String {
        parityCase.highlight > 0 ? highlightShading : ""
    }

    /// The expected sRGB colour 0 … 1 of cell (`cx`, `cy`): the twin's shading, or the palette's backdrop.
    static func twin(_ parityCase: ParityCase, cx: Int, cy: Int, look: PrismLook) -> SIMD3<Double> {
        guard let partClass = parityCase.partClass else {
            let q: Double = backdropReach * Double(cx + cy) / Double(gridLayers)
            return PrismShading.backdrop(q: q, look: look, palette: parityCase.palette)
        }
        let layer: Int = movesAlongGrid(parityCase) ? cx + cy : 0
        guard parityCase.highlight > 0 else {
            return PrismShading.color(class: partClass, normal: ParityGrid.normal(cx),
                                      toViewer: ParityGrid.toViewer(cy), look: look, packet: parityCase.packet,
                                      intensity: parityCase.intensity, solved: parityCase.solved,
                                      dial: parityCase.dial, layer: layer, layers: gridLayers, beat: parityCase.beat)
        }
        // R03-G08-06: a highlight grid's twin at the covered strength of the cell's code (layer 0, as its GLSL call).
        let covered: Double = SelectionHighlight<Int>.covered(strength: parityCase.highlight,
                                                              want: Double(parityCase.want),
                                                              code: cellCode(parityCase, cx: cx))
        return PrismShading.color(class: partClass, normal: ParityGrid.normal(cx), toViewer: ParityGrid.toViewer(cy),
                                  look: look, packet: parityCase.packet, intensity: parityCase.intensity,
                                  solved: parityCase.solved, dial: parityCase.dial, layer: 0, layers: gridLayers,
                                  beat: parityCase.beat, highlight: covered)
    }

    /// The expected bytes of every cell, row-major from cell row 0 (the bottom row, as `gl_FragCoord`).
    static func expectedTable(_ parityCase: ParityCase, look: PrismLook) -> [SIMD3<Int>] {
        ParityGrid.expectedTable(grid: grid) { (cx: Int, cy: Int) -> SIMD3<Double> in
            twin(parityCase, cx: cx, cy: cy, look: look)
        }
    }

    /// Writes the uniforms of one grid the way the lit drawing writes them per draw: the look uniforms of `look`
    /// with `states` and the case's palette (`setLookUniforms`), then the case's packet colour, solved flag, the grid's
    /// layers (`gridLayers`, lanes 1) and the beat. The only place this test binds the shaders' uniforms.
    static func bind(_ program: ShaderProgram, parityCase: ParityCase, look: PrismLook, states: PrismStateUniforms) {
        PhasePrismShaders.setLookUniforms(program, look: look, states: states, palette: parityCase.palette)
        PhasePrismShaders.setPacket(program, look: look, packet: parityCase.packet)
        PhasePrismShaders.setSolved(program, solved: parityCase.solved)
        PhasePrismShaders.setGrid(program, layers: gridLayers, lanes: 1)
        PhasePrismShaders.setBeat(program, beat: parityCase.beat, look: look)
    }

    /// State uniforms for `setLookUniforms` (its solved flag is overwritten per case by `setSolved`): those of pp-001
    /// at its start setting.
    static func anyStates() throws -> PrismStateUniforms {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        guard let entry = curriculum.entries.first else {
            Issue.record("the curriculum has no entry")
            throw MissingPrismLevel(id: "pp-001")
        }
        let snapshot: PrismSceneSnapshot = try PhasePrismSceneCompiler.compile(entry.level,
                                                                               setting: entry.level.startSetting,
                                                                               tier: 0)
        return PrismStateUniforms(snapshot: snapshot, level: entry.level, palette: PrismPalette(name: entry.palette))
    }

    /// Draws every case of `list` on one host (the shared `ParityRun.draw` of `ParityScene`s, each bound to
    /// `PrismLookTable.standard`'s look of the case's own tier) and inspects each grid with the shared
    /// `ParityGrid.inspect` (probe "look-parity <case>", bound 2/255), recording each problem as an issue. Returns
    /// the grids compared and the (class, tier) slots seen. The host is destroyed with no leaked GPU object.
    static func compareGrids(_ list: [ParityCase], label: String) throws -> (grids: Int, slots: Set<Int>) {
        var items: [(parityCase: ParityCase, look: PrismLook)] = []
        for parityCase in list {
            let look: PrismLook = try PrismLookTable.standard.look(tier: parityCase.tier)
            items.append((parityCase, look))
        }
        let states: PrismStateUniforms = try anyStates()
        var grids: Int = 0
        var slots: Set<Int> = []
        let leaked: Int = try ParityRun.draw(items, side: grid, scene: {
            (item: (parityCase: ParityCase, look: PrismLook)) -> ParityScene in
            let look: PrismLook = item.look
            let parityCase: ParityCase = item.parityCase
            return ParityScene(fragment: fragment(parityCase), name: "pp-parity-\(parityCase.name).frag",
                               setUniforms: { (program: ShaderProgram) -> Void in
                                   bind(program, parityCase: parityCase, look: look, states: states)
                               })
        }, inspect: { (item: (parityCase: ParityCase, look: PrismLook), frame: ParityFrame) -> Void in
            let parityCase: ParityCase = item.parityCase
            let name: String = parityCase.name
            let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
                pixels: frame.pixels, width: frame.width, height: frame.height, grid: grid,
                expected: expectedTable(parityCase, look: item.look), tolerance: toleranceBytes, name: name,
                probe: "look-parity \(name)", issues: frame.issues)
            for problem in result.problems { Issue.record(Comment(rawValue: problem)) }
            guard result.worst != nil else { return }
            grids += 1
            slots.insert(slot(parityCase))
        })
        #expect(leaked == 0, "\(label): \(leaked) leaked GPU objects")
        return (grids, slots)
    }

    // MARK: - T-R03G0805-007

    @Test func programsCallTheComparedFunctions() {
        let shading: String = PhasePrismShaders.shadingFunction
        #expect(shading.contains("vec3 \(Self.shadeFunction)("), "the shading function defines \(Self.shadeFunction)")
        #expect(shading.contains("float \(Self.shimmerFunction)("),
                "the shading function defines \(Self.shimmerFunction)")
        #expect(shading.contains("vec3 \(Self.backdropFunction)("),
                "the shading function defines \(Self.backdropFunction)")
        for program in Self.partPrograms {
            let source: String = PhasePrismShaders.fragment(program: program)
            #expect(source.contains("\(Self.shadeFunction)("), "program \(program) shades with \(Self.shadeFunction)")
        }
        for program in 1...5 {
            #expect(PhasePrismShaders.fragment(program: program).contains("vc_vertexCode("),
                    "program \(program) decodes its part code with vc_vertexCode")
        }
        let lights: String = PhasePrismShaders.fragment(program: 5)
        #expect(lights.contains("\(Self.shimmerFunction)("), "the lights program shimmers with \(Self.shimmerFunction)")
        #expect(lights.contains("u_intensity"), "the lights read u_intensity")
        #expect(PhasePrismShaders.fragment(program: 4).contains("u_rings"), "the rings read u_rings")
        #expect(PhasePrismShaders.fragment(program: 1).contains("u_cages"), "the cages read u_cages")
        #expect(PhasePrismShaders.fragment(program: 2).contains("u_dial"), "the chambers read u_dial")
        #expect(PhasePrismShaders.backdropFragment.contains("\(Self.backdropFunction)("),
                "the backdrop fragment draws \(Self.backdropFunction)")
        var names: Set<String> = []
        for parityCase in Self.cases + Self.tierCases { names.insert(parityCase.name) }
        #expect(names.count == Self.cases.count + Self.tierCases.count, "every grid has its own name")
        #expect(Self.cases.count == 38, "\(Self.cases.count) parity cases, not 38")
    }

    @Test func shadingMatchesTheTwinOnEveryCell() throws {
        let result: (grids: Int, slots: Set<Int>) = try Self.compareGrids(Self.cases, label: "parity grids")
        #expect(result.grids == Self.cases.count, "\(result.grids) parity grids compared, not \(Self.cases.count)")
        var everyClass: Set<Int> = []
        for partClass in PrismPartClass.allCases {
            everyClass.insert(ParityGrid.pair(slot: partClass.rawValue, tier: Self.tier, tierCount: Self.tierCount))
        }
        #expect(result.slots == everyClass, "every class and the backdrop have a grid: \(result.slots.sorted())")
    }

    @Test func tierGridsMatchTheTwin() throws {
        #expect(PrismLookTable.standard.looks.count == Self.tierCount,
                "the standard table has \(Self.tierCount) tiers")
        let result: (grids: Int, slots: Set<Int>) = try Self.compareGrids(Self.tierCases, label: "tier grids")
        #expect(result.grids == Self.tierCases.count,
                "\(result.grids) tier grids compared, not \(Self.tierCases.count)")
        var wanted: Set<Int> = []
        for tier in 1..<Self.tierCount {
            wanted.insert(ParityGrid.pair(slot: PrismPartClass.bead.rawValue, tier: tier, tierCount: Self.tierCount))
            wanted.insert(ParityGrid.pair(slot: PrismPartClass.chamber.rawValue, tier: tier, tierCount: Self.tierCount))
        }
        #expect(result.slots == wanted, "bead and chamber have a grid at tiers 1 … 3: \(result.slots.sorted())")
    }

    // MARK: - R03-G08-09 T-R03G0809-021 the 32 class × tier grids (FR-R03G0809-005; US2; analysis M2)

    @Test func classTierGridsMatchTheTwin() throws {
        #expect(PrismLookTable.standard.looks.count == Self.tierCount,
                "the standard table has \(Self.tierCount) tiers")
        let surfaceSlots: [Int] = Array(0 ..< 8)
        var surface: [Int] = []
        for partClass in PrismPartClass.allCases where partClass != .backdrop { surface.append(partClass.rawValue) }
        #expect(surface == surfaceSlots, "the surface classes are slots 0 … 7: \(surface)")
        let wantedCount: Int = Self.classTierNames.count * (Self.tierCount - 1)
        #expect(Self.classTierNames.count == 6, "\(Self.classTierNames.count) classes without tier grids, not 6")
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
            for parityCase in Self.cases where parityCase.name == entry.base { base = parityCase }
            #expect(base != nil && base?.tier == Self.tier, "\(entry.base) is a tier-0 case of \(entry.className)")
            for tier in 1..<Self.tierCount {
                #expect(names.contains("\(entry.className)-tier\(tier)"), "\(entry.className) has tier \(tier)")
            }
        }
        for parityCase in Self.classTierCases {
            #expect(parityCase.highlight == 0 && parityCase.partClass != nil,
                    "\(parityCase.name): a class tier grid is an unhighlighted part grid")
            #expect(parityCase.tier >= 1 && parityCase.tier < Self.tierCount,
                    "\(parityCase.name): tier \(parityCase.tier) is one of 1 … 3")
            let wantedBeat: Int = parityCase.partClass == .source ? Self.movingBeat : 0
            #expect(parityCase.beat == wantedBeat && parityCase.packet == 0,
                    "\(parityCase.name): packet \(parityCase.packet) beat \(parityCase.beat), not 0 and \(wantedBeat)")
            #expect(!Self.fragment(parityCase).contains(Self.highlightDefine),
                    "\(parityCase.name): the class tier grids compile without the highlight define")
        }

        // The 32 pairs: the earlier class and tier grids count as they are; the 18 new ones complete them.
        let earlier: Set<Int> = Self.listedPairs(Self.cases + Self.tierCases)
        let added: Set<Int> = Self.listedPairs(Self.classTierCases)
        #expect(earlier.count == 14, "\(earlier.count) (class, tier) pairs in the earlier grids, not 14")
        #expect(added.count == wantedCount && earlier.isDisjoint(with: added),
                "the new grids add \(added.count) pairs none of which an earlier grid covers")
        let everyPair: Set<Int> = ParityGrid.everyPair(slots: surfaceSlots, tierCount: Self.tierCount)
        #expect(everyPair.count == surfaceSlots.count * Self.tierCount, "32 (class, tier) pairs: \(everyPair.count)")
        let listed: Set<Int> = Self.listedPairs(Self.cases + Self.tierCases + Self.classTierCases)
        #expect(listed == everyPair,
                "every class has a grid at every tier: missing \(everyPair.subtracting(listed).sorted())")

        let result: (grids: Int, slots: Set<Int>) = try Self.compareGrids(Self.classTierCases,
                                                                          label: "class tier grids")
        #expect(result.grids == Self.classTierCases.count,
                "\(result.grids) class tier grids compared, not \(Self.classTierCases.count)")
        #expect(result.slots == added, "the drawn grids cover the 18 new pairs: \(result.slots.sorted())")
    }

    @Test func lookDigestIsPrinted() {
        let digest: String = PrismLookTable.standard.digest
        print("PROBE look-digest \(digest)")
        let hex: Set<Character> = Set("0123456789abcdef")
        var allHex: Bool = true
        for character in digest where !hex.contains(character) { allHex = false }
        #expect(digest.count == 64 && allHex, "the digest is 64 lowercase hex digits: \(digest)")
        #expect(PrismLookTable.standard.digest == digest, "the digest is stable across reads")
    }

    // MARK: - R03-G08-06 T-R03G0806-026 the highlight grids (FR-R03G0806-006; SC-R03G0806-007; research D6)

    /// The lit drawing's highlight (contract: `PhasePrismLitDrawing.setHighlight(_:gain:)`; the only use of the API
    /// drafted in parallel in this file).
    static func highlight(_ drawing: PhasePrismLitDrawing, _ selection: PrismSelection?, gain: Double) {
        drawing.setHighlight(selection, gain: gain)
    }

    @Test func highlightGridsMatchTheTwin() throws {
        let strength: Double = SelectionHighlight<Int>.strength(Self.highlightGain)
        #expect(strength == 0.5, "the standard gain gives strength 0.5: \(strength)")
        #expect(PrismInputSettings.standard.highlightGain == Self.highlightGain, "the grids use the standard gain")
        #expect(HighlightUniforms.wholePart == -1, "a whole-part highlight wants code -1")
        for parityCase in Self.cases + Self.tierCases {
            #expect(parityCase.highlight == 0, "\(parityCase.name): the R03-G08-05 grids carry no highlight")
            #expect(!Self.fragment(parityCase).contains(Self.highlightDefine),
                    "\(parityCase.name): the R03-G08-05 grids compile without the highlight define")
        }

        // The variant sources: the six part programs define no highlight; 7 … 10 are their highlight variants.
        for base in Self.partPrograms {
            let source: String = PhasePrismShaders.fragment(program: base)
            #expect(!source.contains(Self.highlightDefine), "program \(base) defines no highlight")
        }
        for pair in Self.variants {
            let source: String = PhasePrismShaders.fragment(program: pair.variant)
            #expect(source.contains(Self.highlightDefine), "program \(pair.variant) defines PRISM_HIGHLIGHT")
            #expect(source.contains("#define PP_PROGRAM \(pair.base)\n"),
                    "program \(pair.variant) shades as program \(pair.base)")
            #expect(source.contains("\(Self.coveredFunction)("),
                    "program \(pair.variant) gates by \(Self.coveredFunction)")
            #expect(source.contains(HighlightUniforms.strength) && source.contains(HighlightUniforms.code),
                    "program \(pair.variant) reads \(HighlightUniforms.strength) and \(HighlightUniforms.code)")
            #expect(source.contains("\(Self.shadeFunction)("), "program \(pair.variant) shades with pp_shade")
            #expect(PhasePrismShaders.programOrder.contains(pair.variant),
                    "program \(pair.variant) is drawn (programOrder)")
        }
        let order: [Int] = PhasePrismShaders.programOrder
        // R03-G08-07 (implement amendment I1): the clue variants 11 … 17 are appended after the highlight variants.
        #expect(Set(order) == Set(0...17) && order.count == 18,
                "programOrder holds the base classes, the highlight and the clue variants once each: \(order)")
        #expect(Array(order.prefix(Self.baseOrder.count)) == Self.baseOrder,
                "the R03-G08-05 draw order is unchanged and the variants are appended: \(order)")

        // Every code grid has covered and uncovered cells, every whole-part grid only covered ones; every highlight
        // case has its own name.
        for parityCase in Self.highlightCases {
            var covered: Int = 0
            var plain: Int = 0
            var codes: Set<Int> = []
            for cx in 0..<Self.grid {
                let code: Int = Self.cellCode(parityCase, cx: cx)
                codes.insert(code)
                let hs: Double = SelectionHighlight<Int>.covered(strength: parityCase.highlight,
                                                                 want: Double(parityCase.want), code: code)
                if hs > 0 { covered += 1 } else { plain += 1 }
            }
            #expect(codes == Set(0..<(Self.grid / Self.codeBand)), "\(parityCase.name): codes \(codes.sorted())")
            #expect(covered > 0, "\(parityCase.name): the grid has highlighted cells")
            if parityCase.want >= 0 {
                #expect(plain > 0, "\(parityCase.name): the grid has cells of other rings or cages")
            } else {
                #expect(plain == 0, "\(parityCase.name): the whole part is highlighted")
            }
        }
        var names: Set<String> = []
        for parityCase in Self.cases + Self.tierCases + Self.highlightCases { names.insert(parityCase.name) }
        #expect(names.count == Self.cases.count + Self.tierCases.count + Self.highlightCases.count,
                "every grid has its own name")
        #expect(Self.highlightCases.count == 10, "\(Self.highlightCases.count) highlight grids, not 10")

        let result: (grids: Int, slots: Set<Int>) = try Self.compareGrids(Self.highlightCases,
                                                                          label: "highlight grids")
        #expect(result.grids == Self.highlightCases.count,
                "\(result.grids) highlight grids compared, not \(Self.highlightCases.count)")
        var wanted: Set<Int> = []
        let shown: [PrismPartClass] = [.chamber, .pointer, .metal, .source, .ringFull, .ringDim, .cageLit]
        for partClass in shown {
            wanted.insert(ParityGrid.pair(slot: partClass.rawValue, tier: Self.tier, tierCount: Self.tierCount))
        }
        #expect(result.slots == wanted,
                "chambers, sources, rings and cages have highlight grids: \(result.slots.sorted())")
    }

    // MARK: - R03-G08-06 the R03-G08-05 lit stills with nothing selected (SC-R03G0806-007)

    @Test func unselectedLitStillsAreUnchanged() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let gain: Double = Self.highlightGain
        let size: Int = PhasePrismLitStillTests.size
        #expect(Set(Self.pinnedLitStills.keys) == Set(PhasePrismLitStillTests.stillIDs),
                "a pinned digest per R03-G08-05 lit still")
        for id in PhasePrismLitStillTests.stillIDs {
            let entry: PrismCurriculumEntry = try PhasePrismLitStillTests.entry(id, in: curriculum)
            let level: PhasePrismLevel = entry.level
            // (1) The stored still, drawn as the R03-G08-05 test draws it (reused): the committed digest.
            let m: PhasePrismLitStillTests.LitMeasure = try PhasePrismLitStillTests.measure(entry, tier: 0)
            let hex: String = try StillProbe.record(m.withGlow, id: id, folder: nil)
            let pinned: String = Self.pinnedLitStills[id] ?? ""

            // (2) One glowing presentation: never highlighted, then a chamber, a source, a ring and a cage set and
            // cleared.
            let reference: PhasePrismLitDrawing = try PhasePrismLitStillTests.drawing(entry)
            reference.setBeat(0)
            let host: RenderHost = try RenderHost(scene: try PhasePrismLitStillTests.glowing(reference, tier: 0))
            let never: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            let shown: PhasePrismLitDrawing = try PhasePrismLitStillTests.drawing(entry)
            shown.setBeat(0)
            let scene: EffectScene = try PhasePrismLitStillTests.glowing(shown, tier: 0)
            host.replaceScene(scene)
            // Any element of a group counts: a ring or cage behind a chamber is covered from the still camera.
            var selections: [[PrismSelection]] = []
            var chambers: [PrismSelection] = []
            for chamber in level.chambers.indices { chambers.append(.dial(.chamber(chamber))) }
            selections.append(chambers)
            var sources: [PrismSelection] = []
            for packet in level.packets.indices { sources.append(.dial(.harmonic(packet: packet))) }
            selections.append(sources)
            var rings: [PrismSelection] = []
            for packet in level.packets {
                for _ in packet.beads { rings.append(.ring(rings.count)) }
            }
            if !rings.isEmpty { selections.append(rings) }
            var cages: [PrismSelection] = []
            for trap in level.traps.indices { cages.append(.cage(trap)) }
            if !cages.isEmpty { selections.append(cages) }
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
            for part in shown.snapshot.parts {
                let built: Int? = shown.programClass(part.kind, part.index)
                #expect(built == PhasePrismShaders.program(of: part.kind),
                        "\(id): \(part.kind) \(part.index) is in its base class after clearing")
            }
            Self.highlight(shown, .dial(.chamber(0)), gain: 0)
            let zeroGain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            #expect(shown.fallbackReason == nil, "\(id): \(shown.fallbackReason ?? "")")
            #expect(scene.lastError == nil && host.lastError == nil, "\(id): the host keeps presenting")
            PhasePrismLitStillTests.finish(host, "\(id) unselected")

            print("PROBE input-unselected \(id) sha256=\(hex) equal=\(hex == pinned) cleared=\(cleared == never)")
            #expect(hex == pinned, "\(id): the unselected still is the R03-G08-05 lit still")
            #expect(changed == selections.count, "\(id): \(changed) of \(selections.count) highlights show")
            #expect(cleared == never, "\(id): a cleared highlight draws the never-selected frame")
            #expect(zeroGain == never, "\(id): gain 0 highlights nothing")
        }
    }
}
#endif
