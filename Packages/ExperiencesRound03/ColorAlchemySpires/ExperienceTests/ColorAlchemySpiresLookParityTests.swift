// ColorAlchemySpiresLookParityTests — feature R03-G05-05 T-R03G0505-014 (agent F) (FR-R03G0505-001, 002, 003, 005,
// 006, 007; SC-R03G0505-001, SC-R03G0505-004, SC-R03G0505-007; US1; research D3; contracts/look.md). The GLSL
// shading functions of `ColorAlchemySpiresShaders.shadingFunction` equal their CPU twins within 2/255 per channel:
//   - `cas_shade` equals `SpireShading.color` on a 64 × 64 grid per case at the tier-0 look: the stone; the glass of
//     kinds with turns 1, 4, 7 and 11; the tip; the rock; the beam held and dim at hues 0, 3, 6 and 9 and beats 0 and
//     120; the emitter and the receiver, each held and dim. Cell (x, y): normal angle a = π/2 · x/63, view angle
//     b = π/2 · y/63, n = (sin a, 0, cos a), v = (0, sin b, cos b), arc fraction s = (x + y) ÷ 126 (0 … 1, so the
//     travelling pulse of a held beam passes four pulse lengths of 0.25); the shader derives the cell from
//     `gl_FragCoord` exactly like the CPU loop.
//   - `cas_backdrop` equals `SpireShading.backdropColor` on the same grid with q = 1.5 · s (0 … 1.5, past the
//     gradient's radius 1, so the clamp is exercised).
//   Every cell is compared; each grid prints `PROBE look-parity <case> <maxError>`. One host draws every grid (each
//   scene replaces the previous one) and is destroyed with 0 leaked GPU objects.
//   - the look-table digest is 64 lowercase hex digits, stable across reads, printed as `PROBE look-digest <hex>` (the
//     lead pins it, T-R03G0505-022; look-27 and look-26 must print the same value).
// `FullScreenShaderScene` binds only float `u_<name>` parameters, and the look uniforms are vec3, so the grid is drawn
// by a small full-screen scene of this file that compiles the same way (`FullScreenShaderScene.vertexSource`, the
// VisualCore include library) and binds the look with `ColorAlchemySpiresShaders.setLookUniforms` (the pattern of
// Harmonic Archipelago's parity test). The class, hue, beat and held flag are literals of the test fragment, so the
// per-draw uniforms of the lit drawing are not needed here. Explicit types, plain loops.
// R03-G05-05 T-R03G0505-035 (agent I) (CLAUDE.md rule 13): that scene is now the shared `ParityScene`
// (VisualCoreRendering) with `setLookUniforms` as its uniform closure, drawn by the shared `ParityRun.draw` (one host,
// replaceScene, renderOneFrame(present: false), readPixels, destroy, leak count); the cell angles are
// `ParityGrid.normal`/`toViewer`, the fragment's cell preamble is `ParityGrid.glslCellPreamble(grid:)`, the byte
// table is `ParityGrid.expectedTable(grid:_:)` and the comparison is `ParityGrid.covers`/`worstError`
// (VisualCoreTestSupport). Every fragment source, case name, bound and PROBE value is unchanged.
// R03-G05-05 T-R03G0505-042 (agent I) (FR-R03G0505-007; research D5): decodeGridsMatchTheTwinExactly adds three
// grids at the same 64 × 64 cells:
//   - `segment`: `cas_segment` of `ColorAlchemySpiresShaders.segmentFunction` against
//     `SpireBeamShading.segment(arc:cells:)` over cells n = 1 + ⌊y ÷ 8⌋ (1 … 8) and arc fraction
//     s = (x + 64 · (y mod 8)) ÷ 511 (512 samples per n, 0 … 1); 2 · m · (2n + 1) is even and 511 · (4j + 3) odd, so
//     no sample lies within 3.9e-4 cell spacings of a guarded boundary (float rounding is below 1e-6).
//   - `code`: the part programs' uv.x decode `clamp(int(u * 8.0 + 0.5), 0, 7)` against `SpireDiscCodes.code(uvx:)`
//     over u = 1.25 · (x + 64 · y) ÷ 4095 − 0.125 (−0.125 … 1.125, both clamps exercised); 20 · m is even and
//     4095 · (2k + 1) odd, so no sample lies within 1.2e-4 of a rounding boundary.
//   Both write the integer as a byte (k ÷ 255 in every channel) and must match exactly (0/255), printed as
//   `PROBE look-parity segment <maxError>` and `PROBE look-parity code <maxError>`.
//   - `glass-tier3`: `cas_shade` of glass (turn 4) at the tier-3 look (film strength 0, so the sheen term is off)
//     against `SpireShading.color` within 2/255, printed as `PROBE look-parity glass-tier3 <maxError>`.
// R03-G05-06 T-R03G0506-028 (agent K) (FR-R03G0506-006; SC-R03G0506-007; research D5; contracts/interaction.md
// §ColorAlchemySpiresExperience (iOS)): highlightGridsMatchTheTwin adds seven grids at the same 64 × 64 cells and the
// tier-0 look, each at the highlight strength `SelectionHighlight<Int>.strength(0.5)` (the standard
// `SpireInputSettings.highlightGain`):
//   - `stone-hl`, `glass-h4-hl`, `tip-hl`, `rock-hl`, `beam-held-h3-b120-hl` and `beam-dim-h6-b0-hl`: the
//     eight-argument `cas_shade(cls, n, v, hue, arc, beat, held, hl)` against `SpireShading.color(…, highlight:)`;
//   - `tray-k2-hl`: the tray's armed-slot gate of the spire program's `main` (want = int(floor(u_highlightCode +
//     0.5)), covered when want < 0 or want == code, code = clamp(int(u · 8 + 0.5), 0, 7)) with code 3 (kind 2 armed)
//     over glass of turn 4, u the code grid's uv.x: the cells whose code is 3 take the highlighted shading and every
//     other cell the R03-G05-05 one; the twin is `SpireShading.color(.glass, …, highlight:)` with the strength where
//     `SpireDiscCodes.code(uvx:)` is 3 and 0 elsewhere.
//   The overloads sit inside `#ifdef CAS_HIGHLIGHT` (the lead's change of 2026-12-05: the unhighlighted programs stay
//   byte-identical), so these grids' fragments put `#define CAS_HIGHLIGHT` before `shadingFunction`, as the variant
//   programs 4 … 6 (`fragment(program: 4)`) do; the earlier grids do not.
//   Every grid is within 2/255 and printed as `PROBE look-parity <case> <maxError>`. The 28 R03-G05-05 grids and the
//   three decode grids are unchanged (their cases carry highlight 0 and keep the seven-argument call).
// R03-G05-09 T-R03G0509-018 (agent D) (FR-R03G0509-005; SC-R03G0509-003; research D1, D7; analysis A2):
// tierGridsMatchTheTwin compares 28 tier grids, one representative case per part class at each of the four look
// tiers, at the same 64 × 64 cells, every cell within 2/255:
//   - the representatives are the R03-G05-05 cases `stone`, `glass-h4`, `tip`, `rock`, `beam-held-h3-b0`,
//     `emitter-held` and `receiver-held`; tier 0 of each class is that case itself (drawn again inside the new test,
//     so it prints its R03-G05-05 PROBE line once more with the same value) and tier 3 of glass is `glass-tier3`;
//   - the 20 others are new cases `<class>-tier<t>` (class stone, glass, tip, rock, beam, emitter or receiver,
//     t = 1 … 3) with the representative's hue, beat and held flag, drawn as the earlier grids (`ParityScene` bound
//     with `setLookUniforms` to `SpireLookTable.standard`'s look of the tier) against `SpireShading.color` at that
//     look.
//   Each grid goes through the shared `ParityGrid.inspect` (VisualCoreTestSupport, lift M2), which prints
//   `PROBE look-parity <case> <maxError>` and returns the problems, recorded as issues. Every tier-dependent field
//   the twin reads (film strength, pulse and rhythm amplitude, and the rest of the look) is a look uniform. The test
//   expects 28 grids compared and the seven classes × four tiers covered. The earlier cases, names, bound, fragments
//   and PROBE values are unchanged; the earlier tests keep their inline inspection.
// R03-G08-09 T-R03G0809-010 (agent I) (research D11, lift Q1): `tierCases`, the pair insert of `compareTierGrids` and
// the `everyPair` set are the shared `ParityGrid.tierCases`, `ParityGrid.pair` and `ParityGrid.everyPair`; every case,
// name, test, `#expect` text and PROBE line is unchanged.
#if os(iOS)
import ColorAlchemySpiresScene
import Foundation
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import ColorAlchemySpiresExperience

@Suite(.serialized) @MainActor struct ColorAlchemySpiresLookParityTests {
    /// Cells per side (the shared `ParityGrid.side`, 64).
    static let grid: Int = ParityGrid.side
    /// The largest allowed difference between a GPU byte and round(twin × 255).
    static let toleranceBytes: Int = 2
    /// The arc fraction of cell (x, y) is (x + y) ÷ `arcDivisor` (0 … 1).
    static let arcDivisor: Double = 126
    /// The backdrop's q of cell (x, y) is `backdropReach` × the arc fraction (0 … 1.5).
    static let backdropReach: Double = 1.5
    /// The raw value of the backdrop "class" in the seen-class set (one past the seven part classes).
    static let backdropSlot: Int = 7
    /// The segment grid's rows per cell count: n = 1 + ⌊y ÷ `segmentRows`⌋ (1 … 8).
    static let segmentRows: Int = 8
    /// The segment grid's arc fraction is m ÷ `segmentSpan` with m = x + 64 · (y mod `segmentRows`) (0 … 1).
    static let segmentSpan: Double = 511
    /// The code grid's uv.x is `codeReach` · (x + 64 · y) ÷ `codeSpan` + `codeStart` (−0.125 … 1.125).
    static let codeSpan: Double = 4095
    /// The width of the code grid's uv.x range.
    static let codeReach: Double = 1.25
    /// The code grid's first uv.x (below 0, so the low clamp is exercised).
    static let codeStart: Double = -0.125
    /// The uv.x decode of the part programs (`ColorAlchemySpiresShaders.fragment(program: 0)`), on the code grid's u.
    static let codeDecode: String = "clamp(int(u * 8.0 + 0.5), 0, 7)"
    /// The highlight gain of the R03-G05-06 grids: the standard `SpireInputSettings.highlightGain`, 0.5.
    static let highlightGain: Double = 0.5
    /// The armed tray kind of the tray grid: kind 2, so the highlighted cells carry code 3.
    static let armedKind: Int = 2
    /// The glass turn of the tray grid.
    static let trayTurn: Int = 4

    /// What a grid compares: the shading of a class (or the backdrop when the class is nil), the beam segment, or
    /// the disc-code decode.
    enum Probe: Sendable {
        case shade
        case segment
        case code
        /// The tray's armed-slot gate (R03-G05-06): glass over the code grid, highlighted where the code is the
        /// case's `code`.
        case tray
    }

    /// One parity case: a printed name, the part class (nil for the backdrop and the decode grids), the hue step (the
    /// glass kind's turn, the beam segment's, the emitter's source or the receiver's target), the beat, the held flag,
    /// what the grid compares and the look tier; R03-G05-06: the highlight strength (0: the seven-argument call) and,
    /// for the tray grid, the highlighted code k + 1.
    struct ParityCase: Sendable {
        let name: String
        let partClass: SpirePartClass?
        let hue: Int
        let beat: Int
        let held: Bool
        var probe: Probe = .shade
        var tier: Int = 0
        var highlight: Double = 0
        var code: Int = -1
    }

    /// The 28 grids (see the file header).
    static let cases: [ParityCase] = {
        var out: [ParityCase] = []
        out.append(ParityCase(name: "stone", partClass: .stone, hue: 0, beat: 0, held: true))
        for turn in [1, 4, 7, 11] {
            out.append(ParityCase(name: "glass-h\(turn)", partClass: .glass, hue: turn, beat: 0, held: true))
        }
        out.append(ParityCase(name: "tip", partClass: .tip, hue: 0, beat: 0, held: true))
        out.append(ParityCase(name: "rock", partClass: .rock, hue: 0, beat: 0, held: true))
        for held in [true, false] {
            for hue in [0, 3, 6, 9] {
                for beat in [0, 120] {
                    let state: String = held ? "held" : "dim"
                    out.append(ParityCase(name: "beam-\(state)-h\(hue)-b\(beat)", partClass: .beam, hue: hue,
                                          beat: beat, held: held))
                }
            }
        }
        out.append(ParityCase(name: "emitter-held", partClass: .emitter, hue: 2, beat: 0, held: true))
        out.append(ParityCase(name: "emitter-dim", partClass: .emitter, hue: 5, beat: 0, held: false))
        out.append(ParityCase(name: "receiver-held", partClass: .receiver, hue: 8, beat: 120, held: true))
        out.append(ParityCase(name: "receiver-dim", partClass: .receiver, hue: 11, beat: 0, held: false))
        out.append(ParityCase(name: "backdrop", partClass: nil, hue: 0, beat: 0, held: true))
        return out
    }()

    /// The three grids of T-R03G0505-042 (see the file header): the beam segment, the disc-code decode and tier-3
    /// glass.
    static let decodeCases: [ParityCase] = [
        ParityCase(name: "segment", partClass: nil, hue: 0, beat: 0, held: true, probe: .segment),
        ParityCase(name: "code", partClass: nil, hue: 0, beat: 0, held: true, probe: .code),
        ParityCase(name: "glass-tier3", partClass: .glass, hue: 4, beat: 0, held: true, tier: 3),
    ]

    /// The seven highlight grids of R03-G05-06 T-R03G0506-028 (see the file header), at strength
    /// `SelectionHighlight<Int>.strength(highlightGain)`.
    static let highlightCases: [ParityCase] = {
        let s: Double = SelectionHighlight<Int>.strength(highlightGain)
        return [
            ParityCase(name: "stone-hl", partClass: .stone, hue: 0, beat: 0, held: true, highlight: s),
            ParityCase(name: "glass-h4-hl", partClass: .glass, hue: 4, beat: 0, held: true, highlight: s),
            ParityCase(name: "tip-hl", partClass: .tip, hue: 0, beat: 0, held: true, highlight: s),
            ParityCase(name: "rock-hl", partClass: .rock, hue: 0, beat: 0, held: true, highlight: s),
            ParityCase(name: "beam-held-h3-b120-hl", partClass: .beam, hue: 3, beat: 120, held: true, highlight: s),
            ParityCase(name: "beam-dim-h6-b0-hl", partClass: .beam, hue: 6, beat: 0, held: false, highlight: s),
            ParityCase(name: "tray-k\(armedKind)-hl", partClass: .glass, hue: trayTurn, beat: 0, held: true,
                       probe: .tray, highlight: s, code: armedKind + 1),
        ]
    }()

    /// The look tiers of the R03-G05-09 tier grids, 0 … 3 (`SpireLookTable.standard.tiers.count`).
    static let tierCount: Int = 4

    /// The representative of each part class for the R03-G05-09 tier grids: the class's name in the new case names
    /// and the name of its R03-G05-05 case (glass turn 4, beam held at hue 3 and beat 0, emitter and receiver held).
    static let tierRepresentatives: [(className: String, base: String)] = [
        ("stone", "stone"), ("glass", "glass-h4"), ("tip", "tip"), ("rock", "rock"), ("beam", "beam-held-h3-b0"),
        ("emitter", "emitter-held"), ("receiver", "receiver-held"),
    ]

    /// The tier-3 glass case of T-R03G0505-042, reused as the glass grid at tier 3.
    static let glassTier3Name: String = "glass-tier3"

    /// The case of `className` at `tier` built on its R03-G05-05 representative `base`: `base` itself at tier 0, the
    /// existing `glass-tier3` for glass at tier 3, else a new case "<className>-tier<tier>" with `base`'s class, hue,
    /// beat and held flag at that look tier.
    static func tierCase(_ base: ParityCase, className: String, tier: Int) -> ParityCase {
        if tier == 0 { return base }
        if base.partClass == .glass && tier == 3,
           let existing = decodeCases.first(where: { (c: ParityCase) -> Bool in c.name == glassTier3Name }) {
            return existing
        }
        return ParityCase(name: "\(className)-tier\(tier)", partClass: base.partClass, hue: base.hue, beat: base.beat,
                          held: base.held, tier: tier)
    }

    /// The 28 tier grids of R03-G05-09 T-R03G0509-018 (see the file header): each representative × tiers 0 … 3.
    static let tierCases: [ParityCase] = ParityGrid.tierCases(
        representatives: tierRepresentatives, in: cases, tiers: 0..<tierCount,
        name: { (c: ParityCase) -> String in c.name },
        make: { (base: ParityCase, className: String, tier: Int) -> ParityCase in
            tierCase(base, className: className, tier: tier)
        })

    /// The largest allowed error of `parityCase`: 0 for the integer decode grids, else `toleranceBytes` (the shading
    /// grids and the tray gate grid).
    static func tolerance(_ parityCase: ParityCase) -> Int {
        parityCase.probe == .shade || parityCase.probe == .tray ? toleranceBytes : 0
    }

    /// The cell count n of segment-grid row `cy`: 1 + ⌊cy ÷ `segmentRows`⌋.
    static func segmentCells(_ cy: Int) -> Int {
        1 + cy / segmentRows
    }

    /// The arc fraction of segment-grid cell (`cx`, `cy`): (cx + 64 · (cy mod `segmentRows`)) ÷ `segmentSpan`.
    static func segmentArc(_ cx: Int, _ cy: Int) -> Double {
        Double(cx + grid * (cy % segmentRows)) / segmentSpan
    }

    /// The uv.x of code-grid cell (`cx`, `cy`): (cx + 64 · cy) ÷ `codeSpan` · `codeReach` + `codeStart`.
    static func codeUV(_ cx: Int, _ cy: Int) -> Double {
        Double(cx + grid * cy) / codeSpan * codeReach + codeStart
    }

    /// The statements of `parityCase`'s `main` after the shared cell preamble, each indented by four spaces: the
    /// cell's inputs and `vec3 o`.
    static func statements(_ parityCase: ParityCase) -> String {
        let g: String = GLSLLiteral.float(Double(grid))
        switch parityCase.probe {
        case .segment:
            let rows: String = GLSLLiteral.float(Double(segmentRows))
            return """
                float m = cell.x + \(g) * mod(cell.y, \(rows));
                float cells = 1.0 + floor(cell.y / \(rows));
                vec3 o = vec3(float(cas_segment(m / \(GLSLLiteral.float(segmentSpan)), cells)) / 255.0);

            """
        case .code:
            return """
                float u = (cell.x + \(g) * cell.y) / \(GLSLLiteral.float(codeSpan)) * \(GLSLLiteral.float(codeReach))
                    + \(GLSLLiteral.float(codeStart));
                vec3 o = vec3(float(\(codeDecode)) / 255.0);

            """
        case .tray:
            let arguments: String = "\(SpirePartClass.glass.rawValue), n, v, "
                + "\(GLSLLiteral.float(Double(parityCase.hue))), s, 0.0, 1.0"
            return """
                float s = (cell.x + cell.y) / \(GLSLLiteral.float(arcDivisor));
                float u = (cell.x + \(g) * cell.y) / \(GLSLLiteral.float(codeSpan)) * \(GLSLLiteral.float(codeReach))
                    + \(GLSLLiteral.float(codeStart));
                int code = \(codeDecode);
                float hl = \(GLSLLiteral.float(parityCase.highlight));
                int want = int(floor(\(GLSLLiteral.float(Double(parityCase.code))) + 0.5));
                vec3 o = cas_shade(\(arguments));
                if (hl > 0.0 && (want < 0 || want == code)) {
                    o = cas_shade(\(arguments), hl);
                }

            """
        case .shade:
            let call: String
            if let partClass = parityCase.partClass {
                let highlight: String = parityCase.highlight > 0 ? ", \(GLSLLiteral.float(parityCase.highlight))" : ""
                call = "cas_shade(\(partClass.rawValue), n, v, \(GLSLLiteral.float(Double(parityCase.hue))), s, "
                    + "\(GLSLLiteral.float(Double(parityCase.beat))), \(parityCase.held ? "1.0" : "0.0")\(highlight))"
            } else {
                call = "cas_backdrop(\(GLSLLiteral.float(backdropReach)) * s)"
            }
            return """
                float s = (cell.x + cell.y) / \(GLSLLiteral.float(arcDivisor));
                vec3 o = \(call);

            """
        }
    }

    /// The parity fragment of `parityCase`: the shared header and shading function (and `segmentFunction` for the
    /// segment grid), then a main of the shared cell preamble (the cell from `gl_FragCoord`, its normal n and view v),
    /// the case's statements and the clamped colour.
    static func fragment(_ parityCase: ParityCase) -> String {
        let main: String = ParityGrid.glslCellPreamble(grid: grid) + statements(parityCase) + """
            color = vec4(clamp(o, 0.0, 1.0), 1.0);
        }
        """
        let segment: String = parityCase.probe == .segment ? ColorAlchemySpiresShaders.segmentFunction : ""
        return ColorAlchemySpiresShaders.header + "\n" + highlightDefine(parityCase)
            + ColorAlchemySpiresShaders.shadingFunction + "\n" + segment + main
    }

    /// The define that compiles the eight-argument `cas_shade` overload (R03-G05-06: it sits inside
    /// `#ifdef CAS_HIGHLIGHT`, like the highlight variant programs 4 … 6): "#define CAS_HIGHLIGHT" plus a newline for a
    /// highlighted grid and the tray gate grid, "" for every earlier grid (their source is unchanged).
    static func highlightDefine(_ parityCase: ParityCase) -> String {
        parityCase.highlight > 0 || parityCase.probe == .tray ? "#define CAS_HIGHLIGHT\n" : ""
    }

    /// The expected colour of cell (`cx`, `cy`): the twin's shading or backdrop, or the decoded integer ÷ 255.
    static func twin(_ parityCase: ParityCase, cx: Int, cy: Int, look: SpireLook) -> SIMD3<Double> {
        switch parityCase.probe {
        case .segment:
            let segment: Int = SpireBeamShading.segment(arc: segmentArc(cx, cy), cells: segmentCells(cy))
            return SIMD3<Double>(repeating: Double(segment) / 255)
        case .code:
            return SIMD3<Double>(repeating: Double(SpireDiscCodes.code(uvx: codeUV(cx, cy))) / 255)
        case .tray:
            let s: Double = Double(cx + cy) / arcDivisor
            let covered: Bool = SpireDiscCodes.code(uvx: codeUV(cx, cy)) == parityCase.code
            return SpireShading.color(.glass, normal: ParityGrid.normal(cx), toViewer: ParityGrid.toViewer(cy),
                                      look: look, hue: parityCase.hue, arc: s, beat: 0, held: true,
                                      highlight: covered ? parityCase.highlight : 0)
        case .shade:
            let s: Double = Double(cx + cy) / arcDivisor
            guard let partClass = parityCase.partClass else {
                return SpireShading.backdropColor(q: backdropReach * s, look: look)
            }
            return SpireShading.color(partClass, normal: ParityGrid.normal(cx), toViewer: ParityGrid.toViewer(cy),
                                      look: look, hue: parityCase.hue, arc: s, beat: parityCase.beat,
                                      held: parityCase.held, highlight: parityCase.highlight)
        }
    }

    /// The expected bytes of every cell, row-major from cell row 0 (the bottom row, as `gl_FragCoord`).
    static func expectedTable(_ parityCase: ParityCase, look: SpireLook) -> [SIMD3<Int>] {
        ParityGrid.expectedTable(grid: grid) { (cx: Int, cy: Int) -> SIMD3<Double> in
            twin(parityCase, cx: cx, cy: cy, look: look)
        }
    }

    /// Draws every case of `list` on one host (the shared `ParityRun.draw` of `ParityScene`s bound to the case's look
    /// tier) and compares each grid with its twin table: prints `PROBE look-parity <case> <maxError>` and expects
    /// every cell compared within `tolerance(_:)`. Returns the grids compared and the classes seen (the backdrop as
    /// `backdropSlot`; the decode grids add none). The host is destroyed with no leaked GPU object.
    static func compareGrids(_ list: [ParityCase], label: String) throws -> (grids: Int, classes: Set<Int>) {
        var items: [(parityCase: ParityCase, look: SpireLook)] = []
        for parityCase in list {
            let look: SpireLook = try SpireLookTable.standard.look(tier: parityCase.tier)
            items.append((parityCase, look))
        }
        var grids: Int = 0
        var seenClasses: Set<Int> = []
        let leaked: Int = try ParityRun.draw(items, side: grid, scene: {
            (item: (parityCase: ParityCase, look: SpireLook)) -> ParityScene in
            let look: SpireLook = item.look
            return ParityScene(fragment: fragment(item.parityCase), name: "cas-parity-\(item.parityCase.name).frag",
                               setUniforms: { (program: ShaderProgram) -> Void in
                                   ColorAlchemySpiresShaders.setLookUniforms(program, look: look)
                               })
        }, inspect: { (item: (parityCase: ParityCase, look: SpireLook), frame: ParityFrame) -> Void in
            let parityCase: ParityCase = item.parityCase
            let name: String = parityCase.name
            #expect(frame.issues.isEmpty, "\(name): \(frame.issues)")
            let covered: Bool = ParityGrid.covers(pixels: frame.pixels, width: frame.width, height: frame.height,
                                                  grid: grid)
            #expect(covered, "\(name): \(frame.width) × \(frame.height) pixels, \(frame.pixels.count) bytes")
            guard covered else { return }
            let table: [SIMD3<Int>] = expectedTable(parityCase, look: item.look)
            let result: (worst: Int, cells: Int) = ParityGrid.worstError(
                pixels: frame.pixels, width: frame.width, height: frame.height, grid: grid, expected: table)
            grids += 1
            if parityCase.probe == .shade { seenClasses.insert(parityCase.partClass?.rawValue ?? backdropSlot) }
            print("PROBE look-parity \(name) \(result.worst)")
            #expect(result.cells == grid * grid, "\(name): every cell is compared")
            #expect(result.worst <= tolerance(parityCase), "\(name): max error \(result.worst)/255")
        })
        #expect(leaked == 0, "\(label): leaked GPU objects")
        return (grids, seenClasses)
    }

    /// Draws every case of `list` on one host as `compareGrids` does and inspects each grid with the shared
    /// `ParityGrid.inspect` (probe "look-parity <case>", bound `tolerance(_:)`), recording each problem as an issue.
    /// Returns the grids compared and the (class, tier) pairs seen as class raw value × `tierCount` + tier. The host
    /// is destroyed with no leaked GPU object.
    static func compareTierGrids(_ list: [ParityCase], label: String) throws -> (grids: Int, pairs: Set<Int>) {
        var items: [(parityCase: ParityCase, look: SpireLook)] = []
        for parityCase in list {
            let look: SpireLook = try SpireLookTable.standard.look(tier: parityCase.tier)
            items.append((parityCase, look))
        }
        var grids: Int = 0
        var pairs: Set<Int> = []
        let leaked: Int = try ParityRun.draw(items, side: grid, scene: {
            (item: (parityCase: ParityCase, look: SpireLook)) -> ParityScene in
            let look: SpireLook = item.look
            return ParityScene(fragment: fragment(item.parityCase), name: "cas-parity-\(item.parityCase.name).frag",
                               setUniforms: { (program: ShaderProgram) -> Void in
                                   ColorAlchemySpiresShaders.setLookUniforms(program, look: look)
                               })
        }, inspect: { (item: (parityCase: ParityCase, look: SpireLook), frame: ParityFrame) -> Void in
            let parityCase: ParityCase = item.parityCase
            let name: String = parityCase.name
            let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
                pixels: frame.pixels, width: frame.width, height: frame.height, grid: grid,
                expected: expectedTable(parityCase, look: item.look), tolerance: tolerance(parityCase), name: name,
                probe: "look-parity \(name)", issues: frame.issues)
            for problem in result.problems { Issue.record(Comment(rawValue: problem)) }
            guard result.worst != nil else { return }
            grids += 1
            if let partClass = parityCase.partClass {
                pairs.insert(ParityGrid.pair(slot: partClass.rawValue, tier: parityCase.tier, tierCount: tierCount))
            }
        })
        #expect(leaked == 0, "\(label): leaked GPU objects")
        return (grids, pairs)
    }

    // MARK: - T-R03G0505-014

    @Test func shadingMatchesTheTwinOnEveryCell() throws {
        let result: (grids: Int, classes: Set<Int>) = try Self.compareGrids(Self.cases, label: "parity grids")
        #expect(result.grids == Self.cases.count, "\(result.grids) parity grids compared, not \(Self.cases.count)")
        var everyClass: Set<Int> = [Self.backdropSlot]
        for partClass in SpirePartClass.allCases { everyClass.insert(partClass.rawValue) }
        #expect(result.classes == everyClass, "every class and the backdrop have a grid: \(result.classes.sorted())")
    }

    // MARK: - T-R03G0505-042 the segment, code and tier-3 glass grids (FR-R03G0505-007; research D5)

    @Test func decodeGridsMatchTheTwinExactly() throws {
        let program: String = ColorAlchemySpiresShaders.fragment(program: 0)
        // R03-G06-05 T-R03G0605-006: the decode is the shared vc_vertexCode of vc/code.glsl.
        #expect(program.contains("vc_vertexCode(v_uv.x, 8)") && program.contains("#include \"vc/code.glsl\""),
                "the spire program decodes uv.x with the shared vc_vertexCode, as the code grid does")
        let beam: String = ColorAlchemySpiresShaders.fragment(program: 2)
        #expect(beam.contains(ColorAlchemySpiresShaders.segmentFunction), "the beam program carries cas_segment")
        let tier3: SpireLook = try SpireLookTable.standard.look(tier: 3)
        #expect(tier3.filmStrength == 0, "the tier-3 look has the film off: \(tier3.filmStrength)")
        var segments: Set<Int> = []
        var codes: Set<Int> = []
        for cy in 0..<Self.grid {
            for cx in 0..<Self.grid {
                segments.insert(SpireBeamShading.segment(arc: Self.segmentArc(cx, cy), cells: Self.segmentCells(cy)))
                codes.insert(SpireDiscCodes.code(uvx: Self.codeUV(cx, cy)))
            }
        }
        #expect(segments == Set(0...8), "the segment grid reaches every segment 0 … 8: \(segments.sorted())")
        #expect(codes == Set(0...7), "the code grid reaches every code 0 … 7: \(codes.sorted())")
        let result: (grids: Int, classes: Set<Int>) = try Self.compareGrids(Self.decodeCases, label: "decode grids")
        #expect(result.grids == Self.decodeCases.count,
                "\(result.grids) decode grids compared, not \(Self.decodeCases.count)")
    }

    // MARK: - R03-G05-06 T-R03G0506-028 the highlight grids (FR-R03G0506-006; SC-R03G0506-007; research D5)

    @Test func highlightGridsMatchTheTwin() throws {
        for parityCase in Self.cases + Self.decodeCases {
            #expect(parityCase.highlight == 0, "\(parityCase.name): the earlier grids carry no highlight")
        }
        let strength: Double = SelectionHighlight<Int>.strength(Self.highlightGain)
        #expect(strength == 0.5, "the standard gain gives strength 0.5: \(strength)")
        #expect(SpireInputSettings.standard.highlightGain == Self.highlightGain, "the grids use the standard gain")
        let base: String = ColorAlchemySpiresShaders.fragment(program: ColorAlchemySpiresShaders.spireProgram)
        let variant: String = ColorAlchemySpiresShaders.fragment(
            program: ColorAlchemySpiresShaders.spireHighlightProgram)
        #expect(!base.contains("#define CAS_HIGHLIGHT"), "the R03-G05-05 spire program defines no highlight")
        #expect(variant.contains("#define CAS_HIGHLIGHT"), "the spire highlight variant defines CAS_HIGHLIGHT")
        #expect(variant.contains("int want = int(floor(u_highlightCode + 0.5));"), "the gate rounds the code uniform")
        #expect(variant.contains("covered = covered || want == code;"), "the spire variant gates the tray by code")
        for parityCase in Self.cases + Self.decodeCases {
            #expect(!Self.fragment(parityCase).contains("#define CAS_HIGHLIGHT"),
                    "\(parityCase.name): the earlier grids compile without the highlight define")
        }
        var codes: Set<Int> = []
        for cy in 0..<Self.grid {
            for cx in 0..<Self.grid { codes.insert(SpireDiscCodes.code(uvx: Self.codeUV(cx, cy))) }
        }
        #expect(codes.contains(Self.armedKind + 1) && codes.count > 1,
                "the tray grid has highlighted and plain cells: \(codes.sorted())")
        let result: (grids: Int, classes: Set<Int>) = try Self.compareGrids(Self.highlightCases,
                                                                            label: "highlight grids")
        #expect(result.grids == Self.highlightCases.count,
                "\(result.grids) highlight grids compared, not \(Self.highlightCases.count)")
        let wanted: Set<Int> = [SpirePartClass.stone.rawValue, SpirePartClass.glass.rawValue,
                                SpirePartClass.tip.rawValue, SpirePartClass.rock.rawValue,
                                SpirePartClass.beam.rawValue]
        #expect(result.classes == wanted,
                "stone, glass, tip, rock and beam have highlight grids: \(result.classes.sorted())")
    }

    // MARK: - R03-G05-09 T-R03G0509-018 the 28 tier grids (FR-R03G0509-005; SC-R03G0509-003; research D1, D7)

    @Test func tierGridsMatchTheTwin() throws {
        #expect(SpireLookTable.standard.tiers.count == Self.tierCount, "the standard table has \(Self.tierCount) tiers")
        #expect(Self.tierCases.count == SpirePartClass.allCases.count * Self.tierCount,
                "\(Self.tierCases.count) tier cases, not \(SpirePartClass.allCases.count * Self.tierCount)")
        var names: Set<String> = []
        var reused: Int = 0
        for parityCase in Self.tierCases {
            names.insert(parityCase.name)
            #expect(parityCase.probe == .shade && parityCase.highlight == 0,
                    "\(parityCase.name): a tier grid is an unhighlighted shading grid")
            #expect(!Self.fragment(parityCase).contains("#define CAS_HIGHLIGHT"),
                    "\(parityCase.name): the tier grids compile without the highlight define")
            let earlier: Bool = (Self.cases + Self.decodeCases).contains { (c: ParityCase) -> Bool in
                c.name == parityCase.name
            }
            if earlier { reused += 1 }
        }
        #expect(names.count == Self.tierCases.count, "every tier grid has its own name: \(names.sorted())")
        #expect(reused == SpirePartClass.allCases.count + 1,
                "the seven tier-0 cases and glass-tier3 are the earlier cases: \(reused)")
        #expect(names.contains(Self.glassTier3Name), "glass at tier 3 is the existing glass-tier3 case")
        for representative in Self.tierRepresentatives where representative.className != "glass" {
            #expect(names.contains("\(representative.className)-tier3"), "\(representative.className) has tier 3")
        }
        let result: (grids: Int, pairs: Set<Int>) = try Self.compareTierGrids(Self.tierCases, label: "tier grids")
        #expect(result.grids == Self.tierCases.count,
                "\(result.grids) tier grids compared, not \(Self.tierCases.count)")
        var slots: [Int] = []
        for partClass in SpirePartClass.allCases { slots.append(partClass.rawValue) }
        let everyPair: Set<Int> = ParityGrid.everyPair(slots: slots, tierCount: Self.tierCount)
        #expect(result.pairs == everyPair, "every class has a grid at every tier: \(result.pairs.sorted())")
    }

    @Test func lookDigestIsPrinted() {
        let digest: String = SpireLookTable.standard.digest
        print("PROBE look-digest \(digest)")
        let hex: Set<Character> = Set("0123456789abcdef")
        var allHex: Bool = true
        for character in digest where !hex.contains(character) { allHex = false }
        #expect(digest.count == 64 && allHex, "the digest is 64 lowercase hex digits: \(digest)")
        #expect(SpireLookTable.standard.digest == digest, "the digest is stable across reads")
        #expect(SpireLookTable.standard.tiers.count == 4, "the standard table has 4 tiers")
    }
}
#endif
