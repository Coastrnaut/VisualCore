// TimeLockLabyrinthHighlightTwinTests — feature R03-G20-06 T-R03G2006-017 (US3; FR-R03G2006-008; SC-R03G2006-007, CPU
// part; research D5; contract specs/r03-g20-06-touch-and-spatial-interaction/contracts/interaction.md
// §TimeLockLabyrinthScene, §Shader surface). The highlight term of the CPU twin `LabyrinthShading`: with a strength s
// above 0 a part of the selected gate gets its role colour times s after its class cap, and the sum is capped at 0.40
// in linear luminance. The floor tile takes twice the gain, at most 1; the chosen slot the gain; the other slots and
// the hub 0.6 of it. Checked:
// - zeroGainIsBitEqual: a gain of 0, a negative and a non-finite one give the expression of R03-G20-05, written out
//   here from the shared terms (`recorded`), bit for bit: 23 classes, four looks, five palettes, 60 normals;
// - ringAndOtherTilesStay: tl-001's target at tick 6, escaped with the traveler on the exit: the lit ring, which lies
//   above the raised cap, and every tile but the gate's own;
// - lintelLightStays: an open lintel keeps its light; only its metal is lit;
// - everyPartRises, strongGainRisesFurtherOnTopFaces: the encoded luminance at 0.16, and what 0.8 adds on top faces;
//   `PROBE tl-highlight-rise <part> <least>`, `PROBE tl-highlight-room <part> <least>`;
// - highlightedLuminanceStaysUnderTheCap, chosenSlotOutshinesItsDial, tileShareIsCappedAtOne, rolePerClass;
// - lookDigestIsUnchanged: the highlight adds no encoded constant.
//
// The expected side is this suite's own arithmetic on the shared terms of `LitShading` and `GlassShading` and on the
// constants written out in `TimeLockLabyrinthLookTests`. All values are taken without a glow. A walked tile that faces
// the lamp stands at the cap at both gains, so "more at 0.8" is asked on top faces only. No controller type, no clock,
// no random source, no rendering. "Not darker at 0.8" of the chosen slot is a claim about the linear luminance, the
// quantity the cap limits: at the cap its encoded luminance is up to 0.0054 lower than that of its neighbours
// (`PROBE tl-highlight-chosen-encoded`). Explicit types, plain loops.
import Foundation
import Testing
import TimeLockLabyrinthCore
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource
@testable import TimeLockLabyrinthScene

/// The selection highlight of the CPU twin `LabyrinthShading` (R03-G20-06). Every member is deterministic.
@Suite("TimeLockLabyrinthHighlightTwinTests") struct TimeLockLabyrinthHighlightTwinTests {
    typealias Base = TimeLockLabyrinthLookTests
    typealias RGB = SIMD3<Double>
    typealias PartClass = LabyrinthPartClass
    typealias Inputs = LabyrinthShadeInputs
    typealias Sight = (normal: RGB, view: RGB)

    // MARK: Constants (contract §Shader surface, research D5)

    /// The gain of a selection and the gain under Increase Contrast.
    static let gain: Double = 0.16
    static let contrastGain: Double = 0.8
    /// The share of the gain on the dial outside the chosen slot, and on the gate's floor tile.
    static let dialShare: Double = 0.6
    static let tileShare: Double = 2
    /// The linear luminance cap of a lit part and the glow threshold it stays under.
    static let raisedCap: Double = 0.40
    static let glowThreshold: Double = 0.55
    /// The gains that light nothing.
    static let offGains: [Double] = [0, -0.0, -0.5, Double.nan, Double.infinity, -Double.infinity]
    /// The least rise of the encoded luminance at `gain`, and the least further rise of the walked tile on top faces,
    /// both predicted by the plan's model.
    static let leastRise: Double = 0.031
    static let walkedRoom: Double = 0.028
    /// The most the chosen slot may stand below the other slots in encoded luminance at `contrastGain`: two 8-bit
    /// steps. Both stand at the cap there, and of two colours of equal linear luminance the more coloured one has the
    /// smaller weighted sum of encoded channels.
    static let hueStep: Double = 2.0 / 255
    /// The recorded digest of the look table (R03-G20-05).
    static let recordedDigest: String = "87c5d40e197e101cc9fe39ba0d701ec245331fc945cb8ef8af324ed1d5936e64"

    // MARK: Helpers — normals and views

    /// Whether two colours have equal bits.
    static func sameBits(_ a: RGB, _ b: RGB) -> Bool {
        a.x.bitPattern == b.x.bitPattern && a.y.bitPattern == b.y.bitPattern && a.z.bitPattern == b.z.bitPattern
    }

    /// `count` Fibonacci normals.
    static func normals(_ count: Int) -> [RGB] {
        let golden: Double = Double.pi * (3 - 5.0.squareRoot())
        var out: [RGB] = []
        for i in 0..<count {
            let y: Double = 1 - 2 * (Double(i) + 0.5) / Double(count)
            let r: Double = max(0, 1 - y * y).squareRoot()
            let a: Double = golden * Double(i)
            out.append(RGB(r * cos(a), y, r * sin(a)))
        }
        return out
    }

    /// The four views of the look tests and the authored one from the other side of the board.
    static func views() -> [RGB] {
        let authored: RGB = Base.authoredView
        return Base.views() + [RGB(-authored.x, authored.y, -authored.z)]
    }

    /// 400 normals and five views: the pairs whose face is turned to the view.
    static func facing() -> [Sight] {
        var out: [Sight] = []
        for view in views() {
            for normal in normals(400) where Base.dot(normal, view) > 0 { out.append((normal: normal, view: view)) }
        }
        return out
    }

    // MARK: Helpers — the recorded expression and the rule

    /// The linear colour of a class as R03-G20-05 computes it, from the shared terms in its order of operations.
    static func recorded(_ part: PartClass, _ sight: Sight, _ look: LabyrinthLook, _ i: Inputs) -> RGB {
        let base: RGB = LitShading.base(normal: sight.normal, toViewer: sight.view, light: look.light)
        let shine: Double = LitShading.specular(normal: sight.normal, toViewer: sight.view, light: look.light)
        let spec: RGB = RGB(repeating: shine)
        func capped(_ colour: RGB, _ cap: Double) -> RGB { LitShading.capLuminance(colour, cap: cap) }
        func lamp(_ colour: RGB, _ albedo: Double, _ core: Double) -> RGB {
            LitShading.lamp(colour: colour, albedo: albedo, base: base, specular: spec, core: core)
        }
        func tint(_ a: RGB, _ b: RGB, _ share: Double) -> RGB { GlassShading.tint(white: a, colour: b, share: share) }
        func level(_ colour: RGB, _ luminance: Double) -> RGB { LitShading.levelled(colour, luminance: luminance) }
        let dull: RGB = LitShading.lamp(colour: Base.brass, albedo: look.brassAlbedo, base: base, specular: .zero,
                                        core: look.brassCore)
        let metal: RGB = dull + Base.brass * shine
        let use: Double = 1 + (look.slotGain - 1) * i.slotUse
        func echo(_ colour: RGB, _ share: Double) -> RGB {
            capped(tint(i.night, lamp(colour, Base.lampAlbedo, look.echoCore), share), Base.cap)
        }
        switch part {
        case .bed: return capped(lamp(Base.slate, look.bedAlbedo, look.bedCore), Base.bedCap)
        case .tile, .tileWalked:
            let walked: Double = part == .tileWalked ? i.walked : 0
            let core: Double = look.tileCore * (1 + (look.walkedGain - 1) * walked)
            return capped(lamp(tint(Base.stone, i.light, look.walkedTint * walked), look.stoneAlbedo, core), Base.cap)
        case .goalDim: return capped(lamp(i.light, Base.lampAlbedo, look.goalCore), Base.cap)
        case .goalLit:
            let dim: RGB = capped(lamp(i.light, Base.lampAlbedo, look.goalCore), Base.cap)
            return dim + level(i.light, look.goalLevel * i.goal)
        case .rail:
            return capped(lamp(tint(Base.slate, i.stop, look.railTint), Base.lampAlbedo, look.railCore), Base.cap)
        case .glyph: return capped(lamp(i.stop, Base.lampAlbedo, look.dimLevel), Base.cap)
        case .brass: return capped(metal, Base.cap)
        case .lintelOpen:
            let light: RGB = level(i.door, look.openLevel * i.doorGlow * i.breath)
            return tint(capped(metal, Base.cap), light, i.openness)
        case .pane:
            let glass: RGB = GlassShading.colour(
                tint: tint(Base.frosted, i.door, look.panelTint), albedo: Base.lampAlbedo, lit: base, specular: spec,
                normal: sight.normal, toViewer: sight.view, rimPower: 2.5, rimIntensity: 0.35,
                thicknessNm: i.filmThickness, filmIndex: look.filmIndex, filmStrength: look.filmShare, edgePower: 0)
            return capped(glass, Base.paneCap) * (i.bright ? 1 : look.slatDark)
        case .sectorOpen:
            return capped(lamp(i.door, Base.lampAlbedo, look.openCore * use * i.pulse), Base.cap)
        case .sectorClosed: return capped(metal * (look.closedShade * use), Base.cap * look.closedShade)
        case .hubFree: return capped(lamp(Base.frosted, Base.lampAlbedo, look.dimLevel), Base.cap)
        case .hubLocked: return capped(lamp(Base.steel, look.steelAlbedo, look.steelCore), Base.cap)
        case .echoPast, .echoPresent, .echoFuture:
            let ahead: RGB = tint(i.light, Base.frosted, look.futureTint)
            let behind: RGB = tint(i.light, i.door, look.pastTint)
            let ghost: RGB = echo(tint(ahead, behind, i.past), i.weight * look.pathShare * i.pulse)
            return ghost + level(i.light, look.presentLevel * i.presence * i.breath)
        case .sweep: return echo(i.stop, i.weight * look.sweepShare)
        case .traveler:
            return capped(lamp(i.light, Base.lampAlbedo, look.travelerCore), Base.cap)
                + level(i.light, look.travelerLevel * i.breath)
        case .body:
            return capped(lamp(tint(Base.steel, i.stop, look.bodyTint), look.steelAlbedo, look.bodyCore), Base.cap)
        case .ring: return capped(lamp(i.light, Base.lampAlbedo, 0), Base.cap) + level(i.light, look.ringLevel)
        case .contact:
            return capped(lamp(tint(Base.steel, Base.red, 0.8), Base.lampAlbedo, look.dimLevel), Base.cap)
        case .backdrop: return i.night
        }
    }

    /// The role colour of a class, written out; nil for a class that is never lit.
    static func expectedRole(_ part: PartClass, door: RGB) -> RGB? {
        switch part {
        case .tile, .tileWalked, .brass, .lintelOpen, .sectorClosed: return Base.brass
        case .sectorOpen: return door
        case .hubFree: return Base.frosted
        case .hubLocked: return Base.steel
        default: return nil
        }
    }

    /// The linear colour of the twin at a strength.
    static func lit(_ part: PartClass, _ sight: Sight, _ look: LabyrinthLook, _ inputs: Inputs,
                    _ strength: Double) -> RGB {
        LabyrinthShading.linear(class: part, normal: sight.normal, toViewer: sight.view, look: look, inputs: inputs,
                                highlight: strength)
    }

    /// The encoded luminance of the twin at a strength.
    static func shown(_ part: LitPiece, _ sight: Sight, _ look: LabyrinthLook, gain: Double) -> Double {
        Base.luminance(LabyrinthShading.color(class: part.partClass, normal: sight.normal, toViewer: sight.view,
                                              look: look, inputs: part.inputs, highlight: part.share * gain))
    }

    /// One part of a selected gate: its name, class, inputs and share of the gain.
    struct LitPiece {
        let name: String
        let partClass: PartClass
        let inputs: Inputs
        let share: Double
    }

    /// Every part of a selected gate in `palette`: the frame, the tile walked 0, 0.5 and 1, both slots, in use or not,
    /// each once chosen and once not, and both hubs.
    static func pieces(_ look: LabyrinthLook, _ palette: LabyrinthPalette) -> [LitPiece] {
        let rest: Inputs = Base.point(look, palette)
        var out: [LitPiece] = [LitPiece(name: "frame", partClass: .brass, inputs: rest, share: 1)]
        for walked in [0.0, 0.5, 1.0] {
            var inputs: Inputs = rest
            inputs.walked = walked
            out.append(LitPiece(name: "tile-\(walked)", partClass: walked > 0 ? .tileWalked : .tile, inputs: inputs,
                                share: tileShare))
        }
        for partClass in [PartClass.sectorOpen, .sectorClosed] {
            for use in [0.0, 1.0] {
                var inputs: Inputs = rest
                inputs.slotUse = use
                out.append(LitPiece(name: "\(partClass)-\(use)-chosen", partClass: partClass, inputs: inputs, share: 1))
                out.append(LitPiece(name: "\(partClass)-\(use)-other", partClass: partClass, inputs: inputs,
                                    share: dialShare))
            }
        }
        out.append(LitPiece(name: "hub-free", partClass: .hubFree, inputs: rest, share: dialShare))
        out.append(LitPiece(name: "hub-locked", partClass: .hubLocked, inputs: rest, share: dialShare))
        return out
    }

    /// `value` with four decimals.
    static func format(_ value: Double) -> String { String(format: "%.4f", value) }

    // MARK: Tests

    @Test func zeroGainIsBitEqual() throws {
        let normals: [RGB] = Self.normals(60)
        let views: [RGB] = Self.views()
        var compared: Int = 0
        var changed: Set<PartClass> = []
        for tier in 0...3 {
            let look: LabyrinthLook = try Base.look(tier)
            for palette in LabyrinthPalette.allCases {
                // Every input off its neutral value.
                var inputs: Inputs = Base.point(look, palette, stop: 3)
                inputs.walked = 0.7
                inputs.goal = 0.6
                inputs.openness = 0.3
                inputs.slotUse = 0.4
                inputs.presence = 0.8
                inputs.weight = 0.9
                inputs.past = 0.35
                inputs.pulse = 1.1
                inputs.breath = 0.97
                inputs.doorGlow = 1.15
                inputs.filmThickness = 410
                for part in PartClass.allCases {
                    var problems: Base.Problems = Base.Problems()
                    for (number, normal) in normals.enumerated() {
                        let sight: Sight = (normal: normal, view: views[number % views.count])
                        let wanted: RGB = Self.recorded(part, sight, look, inputs)
                        let encoded: RGB = LitShading.encode(LitShading.fitted(wanted))
                        for gain in Self.offGains {
                            let linear: RGB = Self.lit(part, sight, look, inputs, gain)
                            let shown: RGB = LabyrinthShading.color(
                                class: part, normal: sight.normal, toViewer: sight.view, look: look, inputs: inputs,
                                highlight: gain)
                            compared += 1
                            if !Self.sameBits(linear, wanted) || !Self.sameBits(shown, encoded) {
                                problems.add("gain \(gain) at \(normal): \(linear), not \(wanted)")
                            }
                        }
                        if !Self.sameBits(Self.lit(part, sight, look, inputs, Self.gain), wanted) {
                            changed.insert(part)
                        }
                    }
                    #expect(problems.count == 0, "tier \(tier) \(palette) \(part): \(problems.first)")
                }
            }
        }
        #expect(compared == 4 * 5 * 23 * 60 * Self.offGains.count, "every look, palette, class, normal and gain")
        let litClasses: Set<PartClass> = [.tile, .tileWalked, .brass, .lintelOpen, .sectorOpen, .sectorClosed,
                                          .hubFree, .hubLocked]
        #expect(changed == litClasses, "a gain above 0 changes the parts of a gate only: \(changed)")
    }

    @Test func ringAndOtherTilesStay() throws {
        let look: LabyrinthLook = try Base.look(0)
        let entry: LabyrinthCurriculumEntry = try #require(
            TimeLockLabyrinthSceneTests.entries.first { $0.level.id == "tl-001" })
        let level: TimeLockLabyrinthLevel = entry.level
        let tick: Int = 6
        let snapshot: LabyrinthSceneSnapshot = try TimeLockLabyrinthSceneCompiler.compile(
            level, patterns: entry.target, tick: tick, tier: 0)
        let states: LabyrinthStateUniforms = Base.rest(snapshot, level, look)
        try #require(states.goal == 1, "the level is escaped and the traveler stands on the exit")
        let own: Int = level.gateIndices[0]
        let up: Sight = (normal: RGB(0, 1, 0), view: Base.authoredView)
        var sights: [Sight] = [up]
        for normal in Self.normals(60) { sights.append((normal: normal, view: Base.authoredView)) }
        var kept: Int = 0
        var raised: Int = 0
        for gain in [Self.gain, Self.contrastGain] {
            for code in 0...states.tileCount {
                let part: PartClass = LabyrinthShading.partClass(kind: .route, index: 0, code: code, y: 0,
                                                                 states: states)
                var inputs: Inputs = Base.point(look, LabyrinthPalette(name: entry.palette))
                inputs.walked = 1
                inputs.goal = states.goal
                // The rule of the route program: the gate's own tile alone, at twice the gain and at most 1.
                let covered: Double = SelectionHighlight<Int>.covered(strength: gain, low: Double(own),
                                                                      high: Double(own), code: code)
                let strength: Double = min(LabyrinthShading.tileShare * covered, 1)
                var same: Bool = true
                for sight in sights {
                    let before: RGB = Self.recorded(part, sight, look, inputs)
                    if !Self.sameBits(Self.lit(part, sight, look, inputs, strength), before) { same = false }
                    guard code == states.tileCount else { continue }
                    #expect(part == .goalLit)
                    // Even a strength that reached the ring would leave it: it has no role colour and no raised cap.
                    if !Self.sameBits(Self.lit(part, sight, look, inputs, gain), before) { same = false }
                    #expect(Base.luminance(before) > Self.raisedCap, "the ring lies above the raised cap")
                }
                if code == own {
                    #expect(!same, "tile \(code) at \(gain) is lit")
                    raised += 1
                } else {
                    #expect(same, "code \(code) (\(part)) at \(gain) stays")
                    kept += 1
                }
            }
        }
        #expect(raised == 2 && kept == 2 * states.tileCount, "one tile lit, the ring and the other tiles kept")
    }

    @Test func lintelLightStays() throws {
        let sights: [Sight] = Self.facing()
        var moved: Double = 0
        for tier in 0...3 {
            let look: LabyrinthLook = try Base.look(tier)
            for palette in LabyrinthPalette.allCases {
                for (glow, breath) in [(0.8, 0.95), (1.0, 1.0), (1.2, 1.05)] {
                    var inputs: Inputs = Base.point(look, palette)
                    inputs.doorGlow = glow
                    inputs.breath = breath
                    let light: RGB = LitShading.levelled(inputs.door, luminance: look.openLevel * glow * breath)
                    #expect(Base.luminance(light) > Self.raisedCap, "the light lies above the raised cap")
                    var worst: Double = 0
                    for sight in sights {
                        for gain in [0, Self.gain, Self.contrastGain] {
                            inputs.openness = 1
                            let open: RGB = Self.lit(.lintelOpen, sight, look, inputs, gain)
                            worst = max(worst, Base.difference(open, light))
                            inputs.openness = 0.5
                            let half: RGB = Self.lit(.lintelOpen, sight, look, inputs, gain)
                            var metal: RGB = Self.recorded(.brass, sight, look, inputs)
                            let plain: RGB = metal
                            if gain > 0 {
                                metal = LitShading.capLuminance(metal + Base.brass * gain, cap: Self.raisedCap)
                                moved = max(moved, Base.luminance(metal) - Base.luminance(plain))
                                #expect(Base.luminance(metal) > Base.luminance(plain), "the metal rises at \(gain)")
                            }
                            worst = max(worst, Base.difference(half - metal * 0.5, light * 0.5))
                        }
                    }
                    #expect(worst <= 1e-12, "tier \(tier) \(palette) glow \(glow): \(worst)")
                }
            }
        }
        #expect(moved > 0.05, "the metal's half is lit: \(moved)")
    }

    @Test func everyPartRises() throws {
        let sights: [Sight] = Self.facing()
        try #require(sights.count > 900, "about half of 400 normals for each of five views, not \(sights.count)")
        var least: [String: Double] = [:]
        for tier in 0...3 {
            let look: LabyrinthLook = try Base.look(tier)
            for palette in LabyrinthPalette.allCases {
                for piece in Self.pieces(look, palette) {
                    var worst: Double = .infinity
                    for sight in sights {
                        let dark: Double = Self.shown(piece, sight, look, gain: 0)
                        worst = min(worst, Self.shown(piece, sight, look, gain: Self.gain) - dark)
                    }
                    #expect(worst >= Self.leastRise, "tier \(tier) \(palette) \(piece.name): \(worst)")
                    least[piece.name] = min(least[piece.name] ?? .infinity, worst)
                }
            }
        }
        #expect(least.count == 14, "every part once: \(least.keys.sorted())")
        for name in least.keys.sorted() {
            print("PROBE tl-highlight-rise \(name) \(Self.format(least[name] ?? 0))")
        }
    }

    @Test func strongGainRisesFurtherOnTopFaces() throws {
        let up: RGB = RGB(0, 1, 0)
        var least: [String: Double] = [:]
        for tier in 0...3 {
            let look: LabyrinthLook = try Base.look(tier)
            for palette in LabyrinthPalette.allCases {
                for piece in Self.pieces(look, palette) {
                    for view in Self.views() where Base.dot(up, view) > 0 {
                        let sight: Sight = (normal: up, view: view)
                        let low: Double = Self.shown(piece, sight, look, gain: Self.gain)
                        let more: Double = Self.shown(piece, sight, look, gain: Self.contrastGain) - low
                        #expect(more > 0, "tier \(tier) \(palette) \(piece.name) from \(view): \(more)")
                        least[piece.name] = min(least[piece.name] ?? .infinity, more)
                    }
                }
            }
        }
        #expect(least.count == 14, "every part once: \(least.keys.sorted())")
        for name in least.keys.sorted() {
            print("PROBE tl-highlight-room \(name) \(Self.format(least[name] ?? 0))")
        }
        let walked: Double = try #require(least["tile-1.0"])
        #expect(walked >= Self.walkedRoom, "the walked tile gains \(walked) more")
    }

    @Test func highlightedLuminanceStaysUnderTheCap() throws {
        let sights: [Sight] = Self.facing()
        // A strength above 1 counts as 1.
        let gains: [Double] = [Self.gain, 0.5, Self.contrastGain, 1, 3]
        for tier in 0...3 {
            let look: LabyrinthLook = try Base.look(tier)
            for palette in LabyrinthPalette.allCases {
                for piece in Self.pieces(look, palette) {
                    let role: RGB = try #require(Self.expectedRole(piece.partClass, door: piece.inputs.door))
                    var highest: Double = 0
                    var worst: Double = 0
                    var limited: Int = 0
                    for sight in sights {
                        let before: RGB = Self.recorded(piece.partClass, sight, look, piece.inputs)
                        for gain in gains {
                            let sum: RGB = before + role * min(piece.share * gain, 1)
                            if Base.luminance(sum) > Self.raisedCap { limited += 1 }
                            let wanted: RGB = LitShading.capLuminance(sum, cap: Self.raisedCap)
                            let after: RGB = Self.lit(piece.partClass, sight, look, piece.inputs, piece.share * gain)
                            highest = max(highest, Base.luminance(after))
                            worst = max(worst, Base.difference(after, wanted))
                        }
                    }
                    let label: String = "tier \(tier) \(palette) \(piece.name)"
                    #expect(worst <= 1e-12, "\(label): \(worst) from the rule")
                    #expect(limited > 0, "\(label): the cap takes effect somewhere")
                    #expect(highest <= Self.raisedCap + 1e-9, "\(label): \(highest)")
                    #expect(highest < Self.glowThreshold, "\(label): \(highest)")
                }
            }
        }
    }

    @Test func chosenSlotOutshinesItsDial() throws {
        #expect(LabyrinthShading.dialShare == Self.dialShare)
        var lowest: Double = .infinity
        let sights: [Sight] = Self.facing()
        for tier in 0...3 {
            let look: LabyrinthLook = try Base.look(tier)
            for palette in LabyrinthPalette.allCases {
                for partClass in [PartClass.sectorOpen, .sectorClosed] {
                    for use in [0.0, 1.0] {
                        var inputs: Inputs = Base.point(look, palette)
                        inputs.slotUse = use
                        let chosen: LitPiece = LitPiece(name: "chosen", partClass: partClass, inputs: inputs, share: 1)
                        let other: LitPiece = LitPiece(name: "other", partClass: partClass, inputs: inputs,
                                                       share: LabyrinthShading.dialShare)
                        var least: Double = .infinity
                        var strong: Double = .infinity
                        var encoded: Double = .infinity
                        for sight in sights where sight.normal.y > 0 {
                            let up: Double = Self.shown(chosen, sight, look, gain: Self.gain)
                            least = min(least, up - Self.shown(other, sight, look, gain: Self.gain))
                            let bright: Double = Self.shown(chosen, sight, look, gain: Self.contrastGain)
                            encoded = min(encoded, bright - Self.shown(other, sight, look, gain: Self.contrastGain))
                            let full: RGB = Self.lit(partClass, sight, look, inputs, Self.contrastGain)
                            let part: RGB = Self.lit(partClass, sight, look, inputs,
                                                     LabyrinthShading.dialShare * Self.contrastGain)
                            strong = min(strong, Base.luminance(full) - Base.luminance(part))
                        }
                        let label: String = "tier \(tier) \(palette) \(partClass) use \(use)"
                        #expect(least > 0, "\(label): \(least) at \(Self.gain)")
                        #expect(strong >= -1e-12, "\(label): \(strong) at \(Self.contrastGain)")
                        #expect(encoded >= -Self.hueStep, "\(label): encoded \(encoded) at \(Self.contrastGain)")
                        lowest = min(lowest, encoded)
                    }
                }
            }
        }
        print("PROBE tl-highlight-chosen-encoded " + Self.format(lowest))
    }

    @Test func tileShareIsCappedAtOne() throws {
        #expect(LabyrinthShading.tileShare == Self.tileShare)
        let look: LabyrinthLook = try Base.look(0)
        let sights: [Sight] = Self.facing()
        for walked in [0.0, 1.0] {
            var inputs: Inputs = Base.point(look, .verdigris)
            inputs.walked = walked
            let part: PartClass = walked > 0 ? .tileWalked : .tile
            var worst: Double = 0
            var differs: Bool = false
            for sight in sights {
                let before: RGB = Self.recorded(part, sight, look, inputs)
                let full: RGB = Self.lit(part, sight, look, inputs, 1)
                for gain in [0.05, Self.gain, 0.3, 0.5, Self.contrastGain, 1] {
                    let after: RGB = Self.lit(part, sight, look, inputs, LabyrinthShading.tileShare * gain)
                    let strength: Double = min(2 * gain, 1)
                    let wanted: RGB = LitShading.capLuminance(before + Base.brass * strength, cap: Self.raisedCap)
                    worst = max(worst, Base.difference(after, wanted))
                    if gain >= 0.5 {
                        #expect(Self.sameBits(after, full), "walked \(walked) at \(gain): the strength is 1")
                    } else if !Self.sameBits(after, full) {
                        differs = true
                    }
                }
            }
            #expect(worst <= 1e-12, "walked \(walked): \(worst) from min(2 · gain, 1)")
            #expect(differs, "walked \(walked): a smaller gain has a smaller strength")
        }
    }

    @Test func rolePerClass() throws {
        for tier in 0...3 {
            let look: LabyrinthLook = try Base.look(tier)
            for (p, palette) in LabyrinthPalette.allCases.enumerated() {
                let door: RGB = Base.linear(Base.stops[p][1])
                for part in PartClass.allCases {
                    let role: RGB = LabyrinthShading.highlightRole(part, palette: palette, look: look)
                    let label: String = "tier \(tier) \(palette) \(part)"
                    guard let wanted = Self.expectedRole(part, door: door) else {
                        #expect(role == .zero, "\(label): \(role)")
                        continue
                    }
                    #expect(Base.difference(role, wanted) <= 1e-12, "\(label): \(role), not \(wanted)")
                    if part != .sectorOpen { #expect(role == wanted, "\(label): the constant itself") }
                }
            }
        }
    }

    @Test func lookDigestIsUnchanged() {
        #expect(LabyrinthShading.constants.count == 14, "the highlight adds no encoded constant")
        #if DEBUG
        #expect(LabyrinthLookTable.standard.digest == Self.recordedDigest)
        #endif
    }
}
