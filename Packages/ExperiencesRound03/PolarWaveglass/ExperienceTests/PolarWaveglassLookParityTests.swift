// PolarWaveglassLookParityTests — feature R03-G09-05 T-R03G0905-007 (agent D) (FR-R03G0905-001, 002, 006, 007, 008;
// SC-R03G0905-001; US1; research D3, D4, D5, D6; contracts/look.md). The GLSL shading of `PolarWaveglassShaders`
// equals its CPU twin `WaveglassShading` within 2/255 per channel, on a 64 × 64 grid per case through the shared
// `ParityRun.draw` (one host, each `ParityScene` replacing the previous one) and `ParityGrid.inspect`, which prints
// `PROBE look-parity <case> <maxError>`; the host is destroyed with 0 leaked GPU objects:
//   - `pw_shade(cls, n, v, rho, position)` equals `WaveglassShading.color(class:normal:toViewer:look:palette:variety:
//     rho:solved:position:beat:)` at the tier-0 look of `WaveglassLookTable.standard`: the open rim of each palette at
//     ρ = 0, 0.5 and 1, each at beats 0 and 120; the solved rim of each palette (ρ = 0.5, beat 120); held, misplaced
//     and stray beads (beat 120); holding gates and idle gates; crossed and uncrossed (frost) shards; the disk at
//     ρ = 0, 0.5 and 1; the lens centre; the lock; the pointer; the adjustable marks; the frame. Cell (x, y): the
//     shared `ParityGrid.normal(x)` and `ParityGrid.toViewer(y)`. The class, ρ and shimmer position are literals of
//     the call; the rim and beads move along the grid (position (x + y) ÷ 126, 0 … 1, research D5), every other class
//     takes position 0. The palette, the solved flag (through the state uniforms of pw-081 at its target setting,
//     solved, or at its start setting, open), the variety and the beat are written per grid by the shaders' own
//     setters (`setLookUniforms`, `setBeat`), as the lit drawing writes them per draw.
//   - `pw_backdrop(q)` equals `WaveglassShading.backdrop(q:look:palette:)` (sRGB) for each of the five palettes with
//     q = 1.5 · (x + y) ÷ 126 (0 … 1.5, past the gradient's radius 1, so its clamp is exercised).
//   - `pw_rho(world)` equals `WaveglassPartCodes.rho(x:y:radii:reach:)` (research D4) as a grey value 0 … 1 (no
//     encode) over 4,096 angles θ = 2π · (64 y + x) ÷ 4,096 of the unit circle, with the radii and the reach of pw-081
//     at its target setting in `u_radii` and `u_reach` (plan §Boundary APIs).
//   Every class of `WaveglassPartClass` (the backdrop included) has a grid; idle gates, the lock and the frame share
//   the metal class, the adjustable marks the lens glass.
//   - the look-table digest is 64 lowercase hex digits, stable across reads, printed as `PROBE look-digest <hex>` (the
//     lead pins it, T-R03G0905-018; sim-27 and sim-26 must print the same value).
// The parity fragment is `PolarWaveglassShaders.header`, `PolarWaveglassShaders.shadingFunction` and a `main` of the
// shared cell preamble, the case's call and the clamped colour. The six part programs and the backdrop fragment are
// checked to call those same functions, so the grids test what the drawing draws. `statements`, `twin` and `bind` are
// the only places that name the drafted shading API. Explicit types, plain loops.
// R03-G09-06 T-R03G0906-024 (agent G) (FR-R03G0906-006; SC-R03G0906-007; research D6; data-model.md
// §WaveglassShading highlight, §Highlight coverage (drawing); contracts/interaction.md
// §PolarWaveglassExperience (iOS)):
//   - highlightGridsMatchTheTwin adds 13 grids at the same 64 × 64 cells and the tier-0 look, each at the strength
//     s = `SelectionHighlight<Int>.strength(0.5)` of the standard `PolarInputSettings.highlightGain`, through the gate
//     of the highlight variants (classes 7 … 10, the shards, lenses, gates and rim programs under
//     `#define PW_HIGHLIGHT`): code = vc_vertexCode(u, scale) over the code grid u = ⌊x ÷ 8⌋ ÷ scale (codes 0 … 7,
//     exact in float, so `VertexCode.code(uvx:scale:)` and the GLSL decode agree), hs = vc_highlightCoveredRange(s,
//     low, high, code), the R03-G09-05 `pw_shade(…)` where hs is 0 and the six-argument `pw_shade(…, hs)` elsewhere;
//     the twin is `WaveglassShading.color(…, highlight:)` with `SelectionHighlight<Int>.covered(strength: s, low:,
//     high:, code:)`:
//       - a selected twist dial (lens scale 8, codes 0 … 1): its centre `twist-centre-hl`, pointer `twist-pointer-hl`
//         and the lock of a fixed twist `twist-lock-hl`;
//       - selected petals (code 2): `petals-hl` and fixed petal marks `petals-fixed-hl`;
//       - a selected amplitude (code 3): `amplitude-hl`;
//       - a selected crest (rim scale 16, crest 2, code 3): `crest-held-hl`, `crest-misplaced-hl`, `crest-stray-hl`
//         (beads move along the grid as in the R03-G09-05 bead grids);
//       - a selected gate (gate scale 16, gate 2, code 3): `gate-holds-hl`, `gate-idle-hl`;
//       - a selected shard (shard scale 32, shard 2, code 3): `shard-crossed-hl`, `shard-frost-hl`.
//     Every grid holds covered and uncovered cells (the other dials, crests, gates and shards keep the R03-G09-05
//     shading). The overload and the uniforms sit inside `#ifdef PW_HIGHLIGHT` in
//     `PolarWaveglassShaders.highlightFunction` (the six R03-G09-05 part programs keep their sources), so these grids'
//     fragments put `#define PW_HIGHLIGHT` before the shading and the highlight function after it, as the variant
//     programs do; the 56 R03-G09-05 grids' fragments are unchanged. The test also checks the variant sources: classes
//     7 … 10 define `PW_HIGHLIGHT` over `PW_PROGRAM` 1, 3, 4 and 5 (one each, in any order), read `u_highlight`,
//     `u_highlightCode` and `u_highlightCodeHigh` through `vc_highlightCoveredRange`, and join `programOrder` after
//     the R03-G09-05 order; classes 0 … 5 define no highlight. Every grid prints
//     `PROBE look-parity <case> <maxError>` and must be within 2/255. `highlightShading` and `highlightCall` are the
//     only places that name the drafted highlight API.
// R03-G09-09 T-R03G0909-024 (agent E) (research D1, D9; data-model.md §parity grids): classTierGridsMatchTheTwin
// completes the 44 (class, tier) grids, the 11 surface classes of `WaveglassPartClass` (metal … shardCrossed, the
// backdrop apart) × tiers 0 … 3, at the same 64 × 64 cells, every cell within 2/255:
//   - the 11 tier-0 pairs are the R03-G09-05 grids of `cases` and count as they are (not drawn again);
//   - the 33 others are a new list `classTierCases` of cases `<class>-tier<t>` (the `WaveglassPartClass` case name,
//     t = 1 … 3), built by the shared `ParityGrid.tierCases` from one tier-0 case per class (metal: `frame`; disk:
//     `disk-rho0.5`; lensGlass: `lens-centre`; `pointer`; rim: `rim-moonglass-rho0.5-b120`; `bead-held`,
//     `bead-misplaced`, `bead-stray` at beat 120; gateHeld: `gate-holds`; `shard-frost`; `shard-crossed`), each a copy
//     of its base at its own tier, drawn as the earlier grids (`ParityScene` bound with `setLookUniforms` and
//     `setBeat` to `WaveglassLookTable.standard`'s look of the case's own tier) against `WaveglassShading.color` at
//     that look, each through the shared `ParityGrid.inspect` (`PROBE look-parity <case> <maxError>`).
//   `ParityCase.tier` defaults to 0, so every earlier grid keeps its look, fragment, bound and PROBE value. The test
//   expects 33 grids compared, every name of `cases`, `highlightCases`, the clue grids of `PolarWaveglassGuideTests`
//   and `classTierCases` unique, and `ParityGrid.pairs` of `cases` and the new cases (the backdrop and ρ grids skipped
//   by a nil slot) to equal `ParityGrid.everyPair` of the 11 slots × 4 tiers (44 pairs), naming any missing pair.
#if os(iOS)
import Foundation
import PolarWaveglassCore
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import PolarWaveglassExperience
@testable import PolarWaveglassScene

@Suite(.serialized) @MainActor struct PolarWaveglassLookParityTests {
    /// Cells per side (the shared `ParityGrid.side`, 64).
    static let grid: Int = ParityGrid.side
    /// The largest allowed difference between a GPU byte and round(twin × 255).
    static let toleranceBytes: Int = 2
    /// The shimmer positions of the grid: a rim or bead cell's position is (x + y) ÷ `gridSteps` (0 … 1).
    static let gridSteps: Int = 126
    /// The backdrop's q of cell (x, y) is `backdropReach` × (x + y) ÷ `gridSteps` (0 … 1.5).
    static let backdropReach: Double = 1.5
    /// The GLSL shading function of the programs (research D3; GLSL ES reserves the gl_ prefix, so `pw_`).
    static let shadeFunction: String = "pw_shade"
    /// The GLSL polar radius rule (research D4).
    static let rhoFunction: String = "pw_rho"
    /// The GLSL backdrop function of the backdrop fragment.
    static let backdropFunction: String = "pw_backdrop"
    /// The radius uniforms of `pw_rho` (plan §Boundary APIs).
    static let radiiUniform: String = "u_radii"
    static let reachUniform: String = "u_reach"
    /// The tier of the class grids.
    static let tier: Int = 0
    /// The ρ values of the rim and disk grids.
    static let rhos: [Double] = [0, 0.5, 1]
    /// The beats of the open-rim grids.
    static let rimBeats: [Int] = [0, 120]
    /// The beat of the solved-rim and bead grids (a quarter of the period 480, the shimmer's crest moves).
    static let movingBeat: Int = 120
    /// The six part programs of `PolarWaveglassShaders.fragment(program:)`: 0 frame, 1 shards, 2 disk, 3 lenses,
    /// 4 gates, 5 rim (contracts/look.md).
    static let partPrograms: ClosedRange<Int> = 0...5
    /// The coded part programs (shards, lenses, gates, rim): they decode their part code with `vc_vertexCode`.
    static let codedPrograms: [Int] = [1, 3, 4, 5]
    /// The programs that read ρ of the world position (disk and rim).
    static let rhoPrograms: [Int] = [2, 5]
    /// The five palettes, palette order (research D6).
    static let palettes: [WaveglassPalette] = [.moonglass, .tidepool, .nacre, .aurora, .ember]
    /// The level whose states, radii and variety bind every grid (the largest still level).
    static let stateLevel: String = "pw-081"
    /// The angles of the ρ grid: 64 × 64 = 4,096 steps of the full turn.
    static let angleSteps: Int = 4_096

    /// What one grid draws: a part class through `pw_shade`, the palette's backdrop, or the polar radius rule.
    enum GridKind: Sendable {
        case shade(WaveglassPartClass)
        case backdrop
        case rho
    }

    /// One parity case: a printed name, what it draws, ρ, the solved flag, the beat and the palette.
    struct ParityCase: Sendable {
        let name: String
        let kind: GridKind
        var rho: Double = 0
        var solved: Bool = false
        var beat: Int = 0
        var palette: WaveglassPalette = .moonglass
        /// R03-G09-06: the highlight strength (0: the R03-G09-05 call and fragment), the covered code range
        /// (`HighlightUniforms.wholePart` −1: the whole part) and the code scale of the cells' code grid.
        var highlight: Double = 0
        var low: Int = HighlightUniforms.wholePart
        var high: Int = HighlightUniforms.wholePart
        var codeScale: Int = WaveglassPartCodes.lensScale
        /// R03-G09-09: the look tier of `WaveglassLookTable.standard` the grid is drawn and twinned at (0: every
        /// R03-G09-05 and R03-G09-06 grid).
        var tier: Int = 0

        /// R03-G09-09: the name of `parityCase` (the `name` reader of `ParityGrid.tierCases`).
        static func caseName(_ parityCase: ParityCase) -> String {
            parityCase.name
        }

        /// R03-G09-09: `base` at look tier `tier`, named "<className>-tier<tier>" (the builder of
        /// `ParityGrid.tierCases`): the same kind, ρ, solved flag, beat and palette, no highlight.
        static func atTier(_ base: ParityCase, className: String, tier: Int) -> ParityCase {
            ParityCase(name: "\(className)-tier\(tier)", kind: base.kind, rho: base.rho, solved: base.solved,
                       beat: base.beat, palette: base.palette, tier: tier)
        }

        /// R03-G09-09: the class slot of a (class, tier) pair: the part class's raw value; nil for the backdrop and
        /// ρ grids, which have no surface class (unlike `slot(_:)`, which gives the backdrop its own class).
        static func pairSlot(_ parityCase: ParityCase) -> Int? {
            switch parityCase.kind {
            case .shade(let partClass): return partClass.rawValue
            case .backdrop, .rho: return nil
            }
        }

        /// R03-G09-09: the look tier of `parityCase` (the `tier` reader of `ParityGrid.pairs`).
        static func lookTier(_ parityCase: ParityCase) -> Int {
            parityCase.tier
        }
    }

    /// R03-G09-06: the highlight gain of the highlight grids, the standard `PolarInputSettings.highlightGain`.
    static let highlightGain: Double = 0.5
    /// R03-G09-06: the columns of one code band of a highlight grid (8 bands, codes 0 … 7).
    static let codeBand: Int = 8
    /// R03-G09-06: the crest, gate and shard whose codes the crest, gate and shard grids highlight (codes 3).
    static let highlightElement: Int = 2
    /// R03-G09-06: the GLSL library files of `vc_highlightCoveredRange` and `vc_saturatedIfWhite`.
    static let highlightInclude: String = "vc/highlight.glsl"
    static let saturateInclude: String = "vc/saturate.glsl"
    /// R03-G09-06: the define of the highlight variant programs (contract §PolarWaveglassExperience (iOS)).
    static let highlightDefine: String = "#define PW_HIGHLIGHT"
    /// R03-G09-06: the GLSL gate of the variants (lift L8, code-range form).
    static let coveredRangeFunction: String = "vc_highlightCoveredRange"
    /// R03-G09-06: the highlight variant classes and the base programs they shade as (shards, lenses, gates, rim).
    static let variantClasses: ClosedRange<Int> = 7...10
    static let variantBases: Set<Int> = [1, 3, 4, 5]
    /// R03-G09-06: the R03-G09-05 draw order, which the variants follow (backdrop, then the six part programs).
    static let baseOrder: [Int] = [6, 0, 1, 2, 3, 4, 5]

    /// A stable text of ρ for case names ("0", "0.5", "1").
    static func rhoName(_ rho: Double) -> String {
        rho == rho.rounded() ? "\(Int(rho))" : "\(rho)"
    }

    /// The class grids, the backdrop grids and the ρ grid (see the file header): 56 cases.
    static let cases: [ParityCase] = {
        var out: [ParityCase] = []
        for palette in palettes {
            for rho in rhos {
                for beat in rimBeats {
                    out.append(ParityCase(name: "rim-\(palette)-rho\(rhoName(rho))-b\(beat)", kind: .shade(.rim),
                                          rho: rho, beat: beat, palette: palette))
                }
            }
        }
        for palette in palettes {
            out.append(ParityCase(name: "rim-solved-\(palette)", kind: .shade(.rim), rho: 0.5, solved: true,
                                  beat: movingBeat, palette: palette))
        }
        out.append(ParityCase(name: "bead-held", kind: .shade(.beadHeld), beat: movingBeat))
        out.append(ParityCase(name: "bead-misplaced", kind: .shade(.beadMisplaced), beat: movingBeat))
        out.append(ParityCase(name: "bead-stray", kind: .shade(.beadStray), beat: movingBeat))
        out.append(ParityCase(name: "gate-holds", kind: .shade(.gateHeld)))
        out.append(ParityCase(name: "gate-idle", kind: .shade(.metal)))
        out.append(ParityCase(name: "shard-crossed", kind: .shade(.shardCrossed)))
        out.append(ParityCase(name: "shard-frost", kind: .shade(.shardFrost)))
        for rho in rhos {
            out.append(ParityCase(name: "disk-rho\(rhoName(rho))", kind: .shade(.disk), rho: rho))
        }
        out.append(ParityCase(name: "lens-centre", kind: .shade(.lensGlass)))
        out.append(ParityCase(name: "lock", kind: .shade(.metal)))
        out.append(ParityCase(name: "pointer", kind: .shade(.pointer)))
        out.append(ParityCase(name: "marks", kind: .shade(.lensGlass)))
        out.append(ParityCase(name: "frame", kind: .shade(.metal)))
        for palette in palettes {
            out.append(ParityCase(name: "backdrop-\(palette)", kind: .backdrop, palette: palette))
        }
        out.append(ParityCase(name: "rho", kind: .rho))
        return out
    }()

    /// R03-G09-06: the 13 highlight grids (see the file header), at strength
    /// `SelectionHighlight<Int>.strength(highlightGain)`.
    static let highlightCases: [ParityCase] = {
        let s: Double = SelectionHighlight<Int>.strength(highlightGain)
        let lens: Int = WaveglassPartCodes.lensScale
        let rim: Int = WaveglassPartCodes.rimScale
        let gate: Int = WaveglassPartCodes.gateScale
        let shard: Int = WaveglassPartCodes.shardScale
        let element: Int = highlightElement + 1
        let rows: [(String, WaveglassPartClass, Int, Int, Int)] = [
            ("twist-centre-hl", .lensGlass, 0, 1, lens),
            ("twist-pointer-hl", .pointer, 0, 1, lens),
            ("twist-lock-hl", .metal, 0, 1, lens),
            ("petals-hl", .lensGlass, 2, 2, lens),
            ("petals-fixed-hl", .metal, 2, 2, lens),
            ("amplitude-hl", .lensGlass, 3, 3, lens),
            ("crest-held-hl", .beadHeld, element, element, rim),
            ("crest-misplaced-hl", .beadMisplaced, element, element, rim),
            ("crest-stray-hl", .beadStray, element, element, rim),
            ("gate-holds-hl", .gateHeld, element, element, gate),
            ("gate-idle-hl", .metal, element, element, gate),
            ("shard-crossed-hl", .shardCrossed, element, element, shard),
            ("shard-frost-hl", .shardFrost, element, element, shard),
        ]
        var out: [ParityCase] = []
        for (name, partClass, low, high, scale) in rows {
            let beat: Int = movesAlongGrid(partClass) ? movingBeat : 0
            out.append(ParityCase(name: name, kind: .shade(partClass), beat: beat, highlight: s, low: low,
                                  high: high, codeScale: scale))
        }
        return out
    }()

    /// R03-G09-09: the look tiers, 0 … 3 (`WaveglassLookTable.standard.looks.count`).
    static let tierCount: Int = 4

    /// R03-G09-09: the 11 surface classes, each with the name of its representative tier-0 case in `cases` (rhoName
    /// prints ρ 0.5 as "0.5").
    static let classTierRepresentatives: [(partClass: WaveglassPartClass, base: String)] = [
        (partClass: .metal, base: "frame"), (partClass: .disk, base: "disk-rho0.5"),
        (partClass: .lensGlass, base: "lens-centre"), (partClass: .pointer, base: "pointer"),
        (partClass: .rim, base: "rim-moonglass-rho0.5-b120"), (partClass: .beadHeld, base: "bead-held"),
        (partClass: .beadMisplaced, base: "bead-misplaced"), (partClass: .beadStray, base: "bead-stray"),
        (partClass: .gateHeld, base: "gate-holds"), (partClass: .shardFrost, base: "shard-frost"),
        (partClass: .shardCrossed, base: "shard-crossed"),
    ]

    /// R03-G09-09: the representatives as `ParityGrid.tierCases` takes them: the class's case name (e.g. "lensGlass")
    /// and its base case's name.
    static let classTierNames: [(className: String, base: String)] = {
        var out: [(className: String, base: String)] = []
        for representative in classTierRepresentatives {
            out.append((className: "\(representative.partClass)", base: representative.base))
        }
        return out
    }()

    /// R03-G09-09 T-R03G0909-024: the 33 class × tier grids "<class>-tier<t>" (t = 1 … 3), each a copy of the
    /// class's tier-0 case at its own tier, built by the shared `ParityGrid.tierCases`.
    static let classTierCases: [ParityCase] = ParityGrid.tierCases(
        representatives: classTierNames, in: cases, tiers: 1..<tierCount, name: ParityCase.caseName,
        make: ParityCase.atTier(_:className:tier:))

    /// R03-G09-09: the (class, tier) pairs of `list` through the shared `ParityGrid.pairs`, without drawing (the
    /// backdrop and ρ grids are skipped).
    static func listedPairs(_ list: [ParityCase]) -> Set<Int> {
        ParityGrid.pairs(list, tierCount: tierCount, slot: ParityCase.pairSlot, tier: ParityCase.lookTier)
    }

    /// R03-G09-09: the text of (class, tier) pair `pair`: "<class>-tier<t>" (the slot number when no class has it).
    static func pairName(_ pair: Int) -> String {
        let slotNumber: Int = pair / tierCount
        let tierNumber: Int = pair % tierCount
        guard let partClass = WaveglassPartClass(rawValue: slotNumber) else { return "\(slotNumber)-tier\(tierNumber)" }
        return "\(partClass)-tier\(tierNumber)"
    }

    /// R03-G09-09: the names of the clue parity grids of `PolarWaveglassGuideTests.clueShadingMatchesTheTwin` (its
    /// contrast levels at their contrast settings, then its start level at its start setting), without drawing.
    static func clueGridNames() throws -> [String] {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        var items: [(entry: PolarCurriculumEntry, setting: PolarSetting)] = []
        for id in PolarWaveglassGuideTests.contrastStillIDs {
            let contrast: (entry: PolarCurriculumEntry, setting: PolarSetting) =
                try PolarWaveglassGuideTests.contrastCase(id, in: curriculum)
            items.append((entry: contrast.entry, setting: contrast.setting))
        }
        let started: PolarCurriculumEntry = try PolarWaveglassLitStillTests.entry(PolarWaveglassGuideTests.startID,
                                                                                 in: curriculum)
        items.append((entry: started, setting: started.level.startSetting))
        var names: [String] = []
        for item in items {
            let level: PolarWaveglassLevel = item.entry.level
            let snapshot: PolarSceneSnapshot = try PolarWaveglassSceneCompiler.compile(level, setting: item.setting,
                                                                                      tier: 0)
            let states: WaveglassStateUniforms = WaveglassStateUniforms(
                snapshot: snapshot, level: level, palette: PolarWaveglassLitStillTests.palette(item.entry),
                variety: try PolarWaveglassLitStillTests.variety(item.entry))
            for grid in PolarWaveglassGuideTests.clueGrids(level: level, snapshot: snapshot, states: states) {
                names.append(grid.name)
            }
        }
        return names
    }

    /// R03-G09-06: the code-grid uv.x of cell column `cx`: ⌊cx ÷ `codeBand`⌋ ÷ `scale` (exact in float).
    static func codeUV(_ cx: Int, scale: Int) -> Double {
        Double(cx / codeBand) / Double(scale)
    }

    /// R03-G09-06: the decoded code of cell column `cx` of `parityCase` (`VertexCode.code(uvx:scale:)`).
    static func cellCode(_ parityCase: ParityCase, cx: Int) -> Int {
        VertexCode.code(uvx: codeUV(cx, scale: parityCase.codeScale), scale: parityCase.codeScale)
    }

    /// R03-G09-06: the covered strength of cell column `cx` of `parityCase` (the twin of the variants' gate).
    static func covered(_ parityCase: ParityCase, cx: Int) -> Double {
        SelectionHighlight<Int>.covered(strength: parityCase.highlight, low: Double(parityCase.low),
                                        high: Double(parityCase.high), code: cellCode(parityCase, cx: cx))
    }

    /// R03-G09-06: the GLSL call of the highlighted shading (the variants' six-argument `pw_shade` overload) with the
    /// five R03-G09-05 arguments `arguments` and the covered strength `strength` (the only place that names the
    /// overload).
    static func highlightCall(_ arguments: String, strength: String) -> String {
        "\(shadeFunction)(\(arguments), \(strength))"
    }

    /// R03-G09-06: the variants' highlight shading that follows the shading function (the overload, the uniforms and
    /// the includes, all inside `#ifdef PW_HIGHLIGHT`; the only place that names it).
    static var highlightShading: String {
        PolarWaveglassShaders.highlightFunction
    }

    /// R03-G09-06: what a highlight grid puts before the shading: `highlightDefine` and, when the shaders' own
    /// header, functions and highlight shading do not already include them, `#include "vc/highlight.glsl"` and
    /// `#include "vc/saturate.glsl"`; "" for every R03-G09-05 grid (their fragments are unchanged).
    static func highlightPrefix(_ parityCase: ParityCase) -> String {
        guard parityCase.highlight > 0 else { return "" }
        let shaders: String = PolarWaveglassShaders.header + PolarWaveglassShaders.rhoFunction
            + PolarWaveglassShaders.shadingFunction + highlightShading
        var out: String = highlightDefine + "\n"
        for include in [highlightInclude, saturateInclude] where !shaders.contains(include) {
            out += "#include \"\(include)\"\n"
        }
        return out
    }

    /// R03-G09-06: what a highlight grid puts after the shading function: the variants' highlight shading; "" for
    /// every R03-G09-05 grid.
    static func highlightSuffix(_ parityCase: ParityCase) -> String {
        parityCase.highlight > 0 ? highlightShading : ""
    }

    /// R03-G09-06: the statements of a highlight grid's `main` after the shared cell preamble (the variants' gate, see
    /// the file header): the cell's code, the covered strength hs and `vec3 o`.
    static func highlightStatements(_ parityCase: ParityCase, partClass: WaveglassPartClass) -> String {
        let position: String = "(cell.x + cell.y) / \(GLSLLiteral.float(Double(gridSteps)))"
        let place: String = movesAlongGrid(partClass) ? position : "0.0"
        let arguments: String = "\(partClass.rawValue), n, v, \(GLSLLiteral.float(parityCase.rho)), \(place)"
        let scale: Int = parityCase.codeScale
        let u: String = "floor(cell.x / \(GLSLLiteral.float(Double(codeBand)))) / \(GLSLLiteral.float(Double(scale)))"
        let gate: String = "\(GLSLLiteral.float(parityCase.highlight)), \(GLSLLiteral.float(Double(parityCase.low))), "
            + "\(GLSLLiteral.float(Double(parityCase.high))), code"
        return """
            int code = vc_vertexCode(\(u), \(scale));
            float hs = \(coveredRangeFunction)(\(gate));
            vec3 o = \(shadeFunction)(\(arguments));
            if (hs > 0.0) {
                o = \(highlightCall(arguments, strength: "hs"));
            }

        """
    }

    /// The source text of `program`'s `#define PW_PROGRAM <n>` value, nil when it has none (R03-G09-06: the base a
    /// variant shades as).
    static func definedProgram(_ source: String) -> Int? {
        let marker: String = "#define PW_PROGRAM "
        guard let range = source.range(of: marker) else { return nil }
        var digits: String = ""
        for character in source[range.upperBound...] {
            guard character.isNumber else { break }
            digits.append(character)
        }
        return Int(digits)
    }

    /// The class slot of a case (`WaveglassPartClass.rawValue`; the backdrop's own class), nil for the ρ grid.
    static func slot(_ parityCase: ParityCase) -> Int? {
        switch parityCase.kind {
        case .shade(let partClass): return partClass.rawValue
        case .backdrop: return WaveglassPartClass.backdrop.rawValue
        case .rho: return nil
        }
    }

    /// Whether the case's class shimmers along the grid (rim and beads: position (x + y) ÷ 126; others 0).
    static func movesAlongGrid(_ partClass: WaveglassPartClass) -> Bool {
        switch partClass {
        case .rim, .beadHeld, .beadMisplaced, .beadStray: return true
        default: return false
        }
    }

    /// The angle of cell (`cx`, `cy`) of the ρ grid: 2π · (64 cy + cx) ÷ 4,096.
    static func angle(cx: Int, cy: Int) -> Double {
        2 * Double.pi * Double(cy * grid + cx) / Double(angleSteps)
    }

    /// The statements of `parityCase`'s `main` after the shared cell preamble: `vec3 o`, the case's colour.
    static func statements(_ parityCase: ParityCase) -> String {
        let position: String = "(cell.x + cell.y) / \(GLSLLiteral.float(Double(gridSteps)))"
        switch parityCase.kind {
        case .backdrop:
            return """
                vec3 o = \(backdropFunction)(\(GLSLLiteral.float(backdropReach)) * \(position));

            """
        case .rho:
            let turn: String = GLSLLiteral.float(2 * Double.pi)
            let gridText: String = GLSLLiteral.float(Double(grid))
            return """
                float th = \(turn) * (cell.y * \(gridText) + cell.x) / \(GLSLLiteral.float(Double(angleSteps)));
                vec3 o = vec3(\(rhoFunction)(vec3(cos(th), sin(th), 0.05)));

            """
        case .shade(let partClass):
            if parityCase.highlight > 0 { return highlightStatements(parityCase, partClass: partClass) }
            let place: String = movesAlongGrid(partClass) ? position : "0.0"
            let call: String = "\(shadeFunction)(\(partClass.rawValue), n, v, \(GLSLLiteral.float(parityCase.rho)), "
                + "\(place))"
            return """
                vec3 o = \(call);

            """
        }
    }

    /// The parity fragment of `parityCase`: the shaders' header and shading function, then a main of the shared cell
    /// preamble (the cell from `gl_FragCoord`, its normal n and view v), the case's statements and the clamped colour.
    static func fragment(_ parityCase: ParityCase) -> String {
        let main: String = ParityGrid.glslCellPreamble(grid: grid) + statements(parityCase) + """
            color = vec4(clamp(o, 0.0, 1.0), 1.0);
        }
        """
        return PolarWaveglassShaders.header + "\n" + highlightPrefix(parityCase) + PolarWaveglassShaders.rhoFunction
            + PolarWaveglassShaders.shadingFunction + highlightSuffix(parityCase) + "\n" + main
    }

    /// The states the grids bind: pw-081 at its target setting (solved) and at its start setting (open), with its
    /// curriculum palette and variety; both share the level's variety.
    struct GridStates {
        let solved: WaveglassStateUniforms
        let open: WaveglassStateUniforms
    }

    /// The expected colour 0 … 1 of cell (`cx`, `cy`): the twin's shading, the palette's backdrop or ρ.
    static func twin(_ parityCase: ParityCase, cx: Int, cy: Int, look: WaveglassLook,
                     states: GridStates) -> SIMD3<Double> {
        let place: Double = Double(cx + cy) / Double(gridSteps)
        switch parityCase.kind {
        case .backdrop:
            return WaveglassShading.backdrop(q: backdropReach * place, look: look, palette: parityCase.palette)
        case .rho:
            let theta: Double = angle(cx: cx, cy: cy)
            let rho: Double = WaveglassPartCodes.rho(x: cos(theta), y: sin(theta), radii: states.solved.radii,
                                                     reach: states.solved.reach)
            return SIMD3<Double>(repeating: rho)
        case .shade(let partClass):
            let bound: WaveglassStateUniforms = parityCase.solved ? states.solved : states.open
            guard parityCase.highlight > 0 else {
                return WaveglassShading.color(class: partClass, normal: ParityGrid.normal(cx),
                                              toViewer: ParityGrid.toViewer(cy), look: look,
                                              palette: parityCase.palette, rho: parityCase.rho,
                                              solved: parityCase.solved,
                                              position: movesAlongGrid(partClass) ? place : 0,
                                              variety: bound.variety, beat: parityCase.beat)
            }
            // R03-G09-06: a highlight grid's twin at the covered strength of the cell's code.
            return WaveglassShading.color(class: partClass, normal: ParityGrid.normal(cx),
                                          toViewer: ParityGrid.toViewer(cy), look: look,
                                          palette: parityCase.palette, rho: parityCase.rho,
                                          solved: parityCase.solved,
                                          position: movesAlongGrid(partClass) ? place : 0, variety: bound.variety,
                                          beat: parityCase.beat, highlight: covered(parityCase, cx: cx))
        }
    }

    /// The expected bytes of every cell, row-major from cell row 0 (the bottom row, as `gl_FragCoord`).
    static func expectedTable(_ parityCase: ParityCase, look: WaveglassLook, states: GridStates) -> [SIMD3<Int>] {
        ParityGrid.expectedTable(grid: grid) { (cx: Int, cy: Int) -> SIMD3<Double> in
            twin(parityCase, cx: cx, cy: cy, look: look, states: states)
        }
    }

    /// Writes the uniforms of one grid the way the lit drawing writes them per draw: the look uniforms of `look` with
    /// the solved or open states and the case's palette (`setLookUniforms`), the radii and reach of the solved states
    /// (`u_radii`, `u_reach`) and the beat. The only place this test binds the shaders' uniforms.
    static func bind(_ program: ShaderProgram, parityCase: ParityCase, look: WaveglassLook, states: GridStates) {
        let bound: WaveglassStateUniforms = parityCase.solved ? states.solved : states.open
        PolarWaveglassShaders.setLookUniforms(program, look: look, states: bound)
        program.setIfPresent(PolarWaveglassShaders.rimColourUniform, look.rimColour(parityCase.palette))
        RadialBackdropFrame.setGradient(program, look.backdrop(parityCase.palette),
                                        inner: PolarWaveglassShaders.backdropInnerUniform,
                                        outer: PolarWaveglassShaders.backdropOuterUniform,
                                        shape: PolarWaveglassShaders.backdropShapeUniform)
        var radii: [Float] = []
        for radius in states.solved.radii { radii.append(Float(radius)) }
        program.setIfPresent(radiiUniform, floats: radii)
        program.setIfPresent(reachUniform, Double(states.solved.reach))
        PolarWaveglassShaders.setBeat(program, beat: parityCase.beat, look: look)
    }

    /// The grid states of `stateLevel` (see `GridStates`).
    static func gridStates() throws -> GridStates {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let entry: PolarCurriculumEntry = try PolarWaveglassStillTests.entry(stateLevel, in: curriculum)
        let palette: WaveglassPalette = WaveglassPalette(name: entry.palette)
        let variety: WaveglassVariety = try WaveglassVariety(entry: entry)
        let target: PolarSceneSnapshot = try PolarWaveglassSceneCompiler.compile(entry.level, setting: entry.target,
                                                                                tier: 0)
        let start: PolarSceneSnapshot = try PolarWaveglassSceneCompiler.compile(entry.level,
                                                                               setting: entry.level.startSetting,
                                                                               tier: 0)
        let solved: WaveglassStateUniforms = WaveglassStateUniforms(snapshot: target, level: entry.level,
                                                                    palette: palette, variety: variety)
        let open: WaveglassStateUniforms = WaveglassStateUniforms(snapshot: start, level: entry.level,
                                                                  palette: palette, variety: variety)
        #expect(solved.solved, "\(stateLevel) is solved at its target setting")
        #expect(!open.solved, "\(stateLevel) is open at its start setting")
        return GridStates(solved: solved, open: open)
    }

    /// Draws every case of `list` on one host (the shared `ParityRun.draw` of `ParityScene`s, each bound to
    /// `WaveglassLookTable.standard`'s look of the case's own tier, the tier-0 look for every R03-G09-05 and
    /// R03-G09-06 grid) and inspects each grid with the shared `ParityGrid.inspect` (probe "look-parity <case>", bound
    /// 2/255), recording each problem as an issue. Returns the grids compared and the class slots seen. The host is
    /// destroyed with no leaked GPU object.
    static func compareGrids(_ list: [ParityCase], label: String) throws -> (grids: Int, slots: Set<Int>) {
        let look: WaveglassLook = try WaveglassLookTable.standard.look(tier: tier)
        // R03-G09-09: the look of every tier in `list` (tier 0 is `look`), read before drawing.
        var looks: [Int: WaveglassLook] = [tier: look]
        for parityCase in list where looks[parityCase.tier] == nil {
            looks[parityCase.tier] = try WaveglassLookTable.standard.look(tier: parityCase.tier)
        }
        let tierLooks: [Int: WaveglassLook] = looks
        let states: GridStates = try gridStates()
        var grids: Int = 0
        var slots: Set<Int> = []
        let leaked: Int = try ParityRun.draw(list, side: grid, scene: { (parityCase: ParityCase) -> ParityScene in
            let caseLook: WaveglassLook = tierLooks[parityCase.tier] ?? look
            return ParityScene(fragment: fragment(parityCase), name: "pw-parity-\(parityCase.name).frag",
                               setUniforms: { (program: ShaderProgram) -> Void in
                                   bind(program, parityCase: parityCase, look: caseLook, states: states)
                               })
        }, inspect: { (parityCase: ParityCase, frame: ParityFrame) -> Void in
            let name: String = parityCase.name
            let caseLook: WaveglassLook = tierLooks[parityCase.tier] ?? look
            let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
                pixels: frame.pixels, width: frame.width, height: frame.height, grid: grid,
                expected: expectedTable(parityCase, look: caseLook, states: states), tolerance: toleranceBytes,
                name: name, probe: "look-parity \(name)", issues: frame.issues)
            for problem in result.problems { Issue.record(Comment(rawValue: problem)) }
            guard result.worst != nil else { return }
            grids += 1
            if let s = slot(parityCase) { slots.insert(s) }
        })
        #expect(leaked == 0, "\(label): \(leaked) leaked GPU objects")
        return (grids, slots)
    }

    // MARK: - T-R03G0905-007

    @Test func programsCallTheComparedFunctions() {
        let shading: String = PolarWaveglassShaders.rhoFunction + PolarWaveglassShaders.shadingFunction
        #expect(shading.contains("vec3 \(Self.shadeFunction)("), "the shading function defines \(Self.shadeFunction)")
        #expect(shading.contains("float \(Self.rhoFunction)("), "the shading function defines \(Self.rhoFunction)")
        #expect(shading.contains("vec3 \(Self.backdropFunction)("),
                "the shading function defines \(Self.backdropFunction)")
        #expect(shading.contains(Self.radiiUniform) && shading.contains(Self.reachUniform),
                "\(Self.rhoFunction) reads \(Self.radiiUniform) and \(Self.reachUniform)")
        for program in Self.partPrograms {
            let source: String = PolarWaveglassShaders.fragment(program: program)
            #expect(source.contains("\(Self.shadeFunction)("), "program \(program) shades with \(Self.shadeFunction)")
        }
        for program in Self.codedPrograms {
            #expect(PolarWaveglassShaders.fragment(program: program).contains("vc_vertexCode("),
                    "program \(program) decodes its part code with vc_vertexCode")
        }
        for program in Self.rhoPrograms {
            #expect(PolarWaveglassShaders.fragment(program: program).contains("\(Self.rhoFunction)("),
                    "program \(program) reads ρ with \(Self.rhoFunction)")
        }
        #expect(PolarWaveglassShaders.backdropFragment.contains("\(Self.backdropFunction)("),
                "the backdrop fragment draws \(Self.backdropFunction)")
        var names: Set<String> = []
        for parityCase in Self.cases { names.insert(parityCase.name) }
        #expect(names.count == Self.cases.count, "every grid has its own name")
        #expect(Self.cases.count == 56, "\(Self.cases.count) parity cases, not 56")
    }

    @Test func shadingMatchesTheTwinOnEveryCell() throws {
        let result: (grids: Int, slots: Set<Int>) = try Self.compareGrids(Self.cases, label: "parity grids")
        #expect(result.grids == Self.cases.count, "\(result.grids) parity grids compared, not \(Self.cases.count)")
        var everyClass: Set<Int> = []
        for partClass in WaveglassPartClass.allCases { everyClass.insert(partClass.rawValue) }
        #expect(result.slots == everyClass, "every class and the backdrop have a grid: \(result.slots.sorted())")
    }

    @Test func lookDigestIsPrinted() {
        let digest: String = WaveglassLookTable.standard.digest
        print("PROBE look-digest \(digest)")
        let hex: Set<Character> = Set("0123456789abcdef")
        var allHex: Bool = true
        for character in digest where !hex.contains(character) { allHex = false }
        #expect(digest.count == 64 && allHex, "the digest is 64 lowercase hex digits: \(digest)")
        #expect(WaveglassLookTable.standard.digest == digest, "the digest is stable across reads")
    }

    // MARK: - R03-G09-06 T-R03G0906-024 the highlight grids (FR-R03G0906-006; SC-R03G0906-007; research D6)

    @Test func highlightGridsMatchTheTwin() throws {
        let strength: Double = SelectionHighlight<Int>.strength(Self.highlightGain)
        #expect(strength == 0.5, "the standard gain gives strength 0.5: \(strength)")
        #expect(PolarInputSettings.standard.highlightGain == Self.highlightGain, "the grids use the standard gain")
        #expect(HighlightUniforms.wholePart == -1, "a whole-part highlight covers code -1")
        for parityCase in Self.cases {
            #expect(parityCase.highlight == 0, "\(parityCase.name): the R03-G09-05 grids carry no highlight")
            #expect(!Self.fragment(parityCase).contains(Self.highlightDefine),
                    "\(parityCase.name): the R03-G09-05 grids compile without the highlight define")
        }

        // The variant sources: the six part programs define no highlight; 7 … 10 are their highlight variants.
        for base in Self.partPrograms {
            let source: String = PolarWaveglassShaders.fragment(program: base)
            #expect(!source.contains(Self.highlightDefine), "program \(base) defines no highlight")
        }
        var bases: [Int] = []
        let uniforms: [String] = [HighlightUniforms.strength, HighlightUniforms.code, HighlightUniforms.codeHigh]
        for variant in Self.variantClasses {
            let source: String = PolarWaveglassShaders.fragment(program: variant)
            #expect(source.contains(Self.highlightDefine), "program \(variant) defines PW_HIGHLIGHT")
            if let base = Self.definedProgram(source) { bases.append(base) }
            #expect(source.contains("\(Self.coveredRangeFunction)("),
                    "program \(variant) gates by \(Self.coveredRangeFunction)")
            for uniform in uniforms {
                #expect(source.contains(uniform), "program \(variant) reads \(uniform)")
            }
            #expect(source.contains("\(Self.shadeFunction)("), "program \(variant) shades with \(Self.shadeFunction)")
            #expect(PolarWaveglassShaders.programOrder.contains(variant), "program \(variant) is drawn (programOrder)")
        }
        #expect(bases.count == Self.variantClasses.count && Set(bases) == Self.variantBases,
                "the variants shade as the shards, lenses, gates and rim programs once each: \(bases)")
        let order: [Int] = PolarWaveglassShaders.programOrder
        // R03-G09-07 (research D9): the six clue variants 11 … 16 are appended after the highlight variants.
        #expect(Set(order) == Set(0...16) && order.count == 17,
                "programOrder holds the base classes, the highlight and the clue variants once each: \(order)")
        #expect(Array(order.prefix(Self.baseOrder.count)) == Self.baseOrder,
                "the R03-G09-05 draw order is unchanged and the variants are appended: \(order)")

        // Every code grid has covered and uncovered cells; every highlight case has its own name.
        for parityCase in Self.highlightCases {
            var coveredCells: Int = 0
            var plain: Int = 0
            var codes: Set<Int> = []
            for cx in 0..<Self.grid {
                codes.insert(Self.cellCode(parityCase, cx: cx))
                if Self.covered(parityCase, cx: cx) > 0 { coveredCells += 1 } else { plain += 1 }
            }
            #expect(codes == Set(0..<(Self.grid / Self.codeBand)), "\(parityCase.name): codes \(codes.sorted())")
            #expect(coveredCells > 0, "\(parityCase.name): the grid has highlighted cells")
            #expect(plain > 0, "\(parityCase.name): the grid has cells of other elements")
        }
        var names: Set<String> = []
        for parityCase in Self.cases + Self.highlightCases { names.insert(parityCase.name) }
        #expect(names.count == Self.cases.count + Self.highlightCases.count, "every grid has its own name")
        #expect(Self.highlightCases.count == 13, "\(Self.highlightCases.count) highlight grids, not 13")

        let result: (grids: Int, slots: Set<Int>) = try Self.compareGrids(Self.highlightCases,
                                                                          label: "highlight grids")
        #expect(result.grids == Self.highlightCases.count,
                "\(result.grids) highlight grids compared, not \(Self.highlightCases.count)")
        var wanted: Set<Int> = []
        let shown: [WaveglassPartClass] = [
            .lensGlass, .pointer, .metal, .beadHeld, .beadMisplaced, .beadStray, .gateHeld, .shardCrossed, .shardFrost,
        ]
        for partClass in shown { wanted.insert(partClass.rawValue) }
        #expect(result.slots == wanted,
                "dials, crests, gates and shards have highlight grids: \(result.slots.sorted())")
    }

    // MARK: - R03-G09-09 T-R03G0909-024 the class × tier grids (research D1, D9)

    @Test func classTierGridsMatchTheTwin() throws {
        #expect(WaveglassLookTable.standard.looks.count == Self.tierCount,
                "the standard table has \(Self.tierCount) tiers")
        let surfaceSlots: [Int] = Array(0 ..< 11)
        var surface: [Int] = []
        for partClass in WaveglassPartClass.allCases where partClass != .backdrop { surface.append(partClass.rawValue) }
        #expect(surface == surfaceSlots, "the surface classes are slots 0 … 10: \(surface)")
        var represented: [Int] = []
        for representative in Self.classTierRepresentatives { represented.append(representative.partClass.rawValue) }
        #expect(represented == surfaceSlots, "one representative per surface class, slot order: \(represented)")
        let wantedCount: Int = Self.classTierRepresentatives.count * (Self.tierCount - 1)
        #expect(Self.classTierCases.count == wantedCount,
                "\(Self.classTierCases.count) class tier cases, not \(wantedCount)")
        for parityCase in Self.cases + Self.highlightCases {
            #expect(parityCase.tier == Self.tier, "\(parityCase.name): the earlier grids keep tier \(Self.tier)")
        }

        // Every name of the parity grids, the highlight grids, the clue grids and the class tier grids is unique.
        let clueNames: [String] = try Self.clueGridNames()
        #expect(!clueNames.isEmpty, "the clue levels give clue grids")
        var names: Set<String> = []
        for parityCase in Self.cases + Self.highlightCases + Self.classTierCases { names.insert(parityCase.name) }
        for name in clueNames { names.insert(name) }
        let total: Int = Self.cases.count + Self.highlightCases.count + clueNames.count + Self.classTierCases.count
        #expect(names.count == total, "every grid has its own name: \(names.count) of \(total)")

        // Each representative is a tier-0 case of its class; each class has its three new tiers.
        for representative in Self.classTierRepresentatives {
            var base: ParityCase?
            for parityCase in Self.cases where parityCase.name == representative.base { base = parityCase }
            var baseSlot: Int?
            if let found = base { baseSlot = ParityCase.pairSlot(found) }
            #expect(baseSlot == representative.partClass.rawValue && base?.tier == Self.tier,
                    "\(representative.base) is a tier-0 case of \(representative.partClass)")
            for tier in 1..<Self.tierCount {
                #expect(names.contains("\(representative.partClass)-tier\(tier)"),
                        "\(representative.partClass) has tier \(tier)")
            }
        }
        for parityCase in Self.classTierCases {
            #expect(parityCase.highlight == 0 && ParityCase.pairSlot(parityCase) != nil,
                    "\(parityCase.name): a class tier grid is an unhighlighted part grid")
            #expect(parityCase.tier >= 1 && parityCase.tier < Self.tierCount,
                    "\(parityCase.name): tier \(parityCase.tier) is one of 1 … 3")
            #expect(!Self.fragment(parityCase).contains(Self.highlightDefine),
                    "\(parityCase.name): the class tier grids compile without the highlight define")
        }

        // The 44 pairs: the 11 tier-0 grids of `cases` count as they are; the 33 new ones complete them.
        let earlier: Set<Int> = Self.listedPairs(Self.cases)
        let added: Set<Int> = Self.listedPairs(Self.classTierCases)
        #expect(earlier.count == surfaceSlots.count,
                "\(earlier.count) (class, tier) pairs in the earlier grids, not \(surfaceSlots.count)")
        #expect(added.count == wantedCount && earlier.isDisjoint(with: added),
                "the new grids add \(added.count) pairs none of which an earlier grid covers")
        let everyPair: Set<Int> = ParityGrid.everyPair(slots: surfaceSlots, tierCount: Self.tierCount)
        #expect(everyPair.count == surfaceSlots.count * Self.tierCount, "44 (class, tier) pairs: \(everyPair.count)")
        let listed: Set<Int> = Self.listedPairs(Self.cases + Self.classTierCases)
        var missing: [String] = []
        for pair in everyPair.subtracting(listed).sorted() { missing.append(Self.pairName(pair)) }
        #expect(listed == everyPair, "every class has a grid at every tier: missing \(missing)")

        let result: (grids: Int, slots: Set<Int>) = try Self.compareGrids(Self.classTierCases,
                                                                          label: "class tier grids")
        #expect(result.grids == Self.classTierCases.count,
                "\(result.grids) class tier grids compared, not \(Self.classTierCases.count)")
        #expect(result.slots == Set(surfaceSlots),
                "every surface class has class tier grids: \(result.slots.sorted())")
    }
}
#endif
