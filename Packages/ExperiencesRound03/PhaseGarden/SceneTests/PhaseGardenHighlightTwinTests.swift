// PhaseGardenHighlightTwinTests — feature R03-G21-06 T-R03G2106-017 (agent F) (US3; FR-R03G2106-008; SC-R03G2106-007,
// CPU part; research D5 … D7; contract specs/r03-g21-06-touch-and-spatial-interaction/contracts/interaction.md).
// The highlight term of the CPU twin `BloomShading`, before any picture is drawn. Checked:
// - petalRatiosHold: the phase of a flower stays readable. For every palette, flower, head size and number of raised
//   petals the mean of the raised petals is at least 1.5 times the mean of the low ones at both gains; one film at the
//   shares 0.55 and 0.30 keeps 0.55 : 0.30, and over two films no ratio falls below the smaller of its own value
//   without a highlight and that number;
// - zeroGainIsBitEqual: a gain of 0, a negative and a non-finite one give the colour of R03-G21-05, written out here
//   from `LitShading` and `GlassShading`, bit for bit;
// - badgeRatioHolds: badge over sector, in use at the crest of the wind;
// - everyPieceRises: every piece is brighter at 0.2, and brighter again at 0.8 unless it stands at the cap on every
//   normal at 0.2 (the frosted mark, and badge and tag of one flower), printed as
//   `PROBE pg-highlight <piece> 0=<y> 0.2=<y> 0.8=<y>` (mean encoded luminance over the normals that face a view);
// - highlightedLuminanceStaysUnderTheCaps: 0.26 for a sector, 0.40 for the rest, below the glow threshold 0.55;
// - rolePerClass: the added colour, and the whole rule of data-model.md §Highlight per class written out here;
// - litPartsGetNoMoreLight: a part at full bloom or present light gets nothing;
// - markSlotFollowsTheAngle: the slot of a mark from its place on the dial;
// - lookDigestIsUnchanged: the highlight changes no constant of the look.
//
// Occlusion and pixels are ignored here; the picture is judged on the simulator (`PhaseGardenHighlightParityTests`).
// The palettes, the sweep of normals and the luminance are those written out in `PhaseGardenLookTests`. No controller
// type, no clock, no random source, no rendering.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreShaderSource
@testable import PhaseGardenScene

/// The selection highlight of the CPU twin `BloomShading` (R03-G21-06). Every member is deterministic.
@Suite("PhaseGardenHighlightTwinTests") struct PhaseGardenHighlightTwinTests {
    typealias Base = PhaseGardenLookTests
    typealias Model = BloomLookModel
    typealias RGB = SIMD3<Double>
    typealias Sight = BloomLookModel.Sight
    typealias Inputs = BloomShadeInputs

    // MARK: Constants (FR-R03G2106-008)

    /// The gain of a selection and the one under Increase Contrast.
    static let gains: [Double] = [0.2, 0.8]
    /// The gains that highlight nothing.
    static let offGains: [Double] = [0, -0.0, -0.5, Double.nan, Double.infinity, -Double.infinity]
    /// The least ratio of raised to low petals and of badge to sector.
    static let leastRatio: Double = 1.5
    /// The shares of the oldest raised and of a low petal, and their ratio, the 1.83 of the spec.
    static let oldestShare: Double = 0.55
    static let lowShare: Double = 0.30
    static let filmRatio: Double = 0.55 / 0.30
    static let tolerance: Double = 1e-9
    /// The caps of a highlighted sector and of every other piece, the glow threshold and the start of its soft knee.
    static let sectorCap: Double = 0.26
    static let pieceCap: Double = 0.40
    static let glowThreshold: Double = 0.55
    static let kneeStart: Double = 0.275
    /// The gain of the slot in use and the crest of the wind.
    static let slotGain: Double = 1.6
    static let windCrest: Double = 1.2
    /// Classes a selection lights, and those it never does.
    static let litSurfaces: [BloomSurface] = [.gust, .calm, .glyph, .frosted, .steel, .stem, .corolla, .petal, .bead]
    static let darkSurfaces: [BloomSurface] = [.bed, .arc, .nudge, .pip, .sync, .hold, .contact]

    // MARK: Helpers

    /// Whether two colours have equal bits.
    static func sameBits(_ a: RGB, _ b: RGB) -> Bool {
        a.x.bitPattern == b.x.bitPattern && a.y.bitPattern == b.y.bitPattern && a.z.bitPattern == b.z.bitPattern
    }

    /// The twin's linear luminance.
    static func light(_ surface: BloomSurface, _ sight: Sight, _ look: BloomLook, _ inputs: Inputs,
                      _ gain: Double) -> Double {
        Model.luminance(BloomShading.linear(class: surface, normal: sight.normal, toViewer: sight.view, look: look,
                                            inputs: inputs, highlight: gain))
    }

    /// Flower `k` of palette `p` with every input off its neutral value: `step` 0 without emission, 1 half lit.
    static func rich(_ p: Int, _ k: Int, step: Int) -> Inputs {
        Base.inputs(p, k) { (given: inout Inputs) in
            given.line = 0.7
            given.use = 1.35
            given.wind = 0.9
            given.released = 0.4
            given.spent = 0.3
            given.weight = 0.8
            given.past = 0.25
            given.pulse = 1.1
            given.breath = 0.97
            given.share = 0.55
            given.thickness = 310
            given.grey = 0.35
            given.level = 0.7
            guard step > 0 else { return }
            given.presence = 0.5
            given.bloom = 0.5
            given.synced = 0.6
            given.held = 0.5
        }
    }

    /// The flower's colour greyed by A (spec §Surface classes, corolla and petal).
    static func hue(_ look: BloomLook, _ i: Inputs) -> RGB {
        GlassShading.tint(white: i.colour, colour: BloomShading.ash, share: look.ashShare * i.grey)
    }

    /// The colour each class adds, written out: its own; zero for a class that is never lit.
    static func role(_ surface: BloomSurface, _ look: BloomLook, _ i: Inputs) -> RGB {
        switch surface {
        case .gust, .glyph, .bead: return i.colour
        case .calm: return RGB(0.26, 0.27, 0.28)
        case .frosted: return RGB(0.90, 0.92, 0.95)
        case .steel: return RGB(0.78, 0.80, 0.85)
        case .stem: return RGB(0.34, 0.52, 0.26)
        case .corolla, .petal: return hue(look, i)
        case .bed, .arc, .nudge, .pip, .sync, .hold, .contact: return .zero
        }
    }

    /// The colour of R03-G21-05, and with a strength `s` above 0 the rule of this gate on top. The lines without `s`
    /// are the expression of the base, operation by operation, so equal bits mean an unchanged picture.
    static func expected(_ surface: BloomSurface, _ sight: Sight, _ look: BloomLook, _ i: Inputs, _ s: Double) -> RGB {
        let base: RGB = LitShading.base(normal: sight.normal, toViewer: sight.view, light: look.light)
        let shine: RGB = RGB(repeating: LitShading.specular(normal: sight.normal, toViewer: sight.view,
                                                           light: look.light))
        func lamp(_ colour: RGB, _ core: Double, albedo: Double = 0.30, cap: Double = 0.25) -> RGB {
            LitShading.capLuminance(LitShading.lamp(colour: colour, albedo: albedo, base: base, specular: shine,
                                                    core: core), cap: cap)
        }
        func raised(_ c: RGB, _ amount: Double, cap: Double) -> RGB {
            s > 0 ? LitShading.capLuminance(c + role(surface, look, i) * amount, cap: cap) : c
        }
        func tint(_ a: RGB, _ b: RGB, _ share: Double) -> RGB { GlassShading.tint(white: a, colour: b, share: share) }
        let c: RGB = i.colour
        switch surface {
        case .bed:
            return lamp(tint(BloomShading.slate, i.light, look.mandalaShare * i.line), look.bedCore,
                        albedo: look.bedAlbedo, cap: 0.07)
        case .gust: return raised(lamp(c, look.gustCore * i.use * i.wind), 0.5 * s, cap: sectorCap)
        case .calm: return raised(lamp(BloomShading.pebble, look.calmCore * i.use), 0.5 * s, cap: sectorCap)
        case .glyph: return raised(lamp(c, look.dimLevel), s, cap: pieceCap)
        case .frosted: return raised(lamp(BloomShading.frosted, look.dimLevel), s, cap: pieceCap)
        case .steel:
            return raised(lamp(BloomShading.steel, look.steelCore, albedo: look.steelAlbedo), s, cap: pieceCap)
        case .arc: return lamp(tint(BloomShading.slate, c, look.arcTint), look.arcCore)
        case .nudge: return lamp(i.light, look.nudgeCore * (1 + (look.releaseGain - 1) * i.released))
        case .stem: return raised(lamp(BloomShading.sap, look.stemCore), s, cap: pieceCap)
        case .pip:
            return lamp(tint(BloomShading.frosted, BloomShading.ash, i.spent),
                        look.dimLevel + (look.spentCore - look.dimLevel) * i.spent)
        case .corolla:
            return tint(raised(lamp(hue(look, i), look.corollaCore), s, cap: pieceCap),
                        LitShading.levelled(c, luminance: i.level), i.bloom)
        case .petal:
            let film: Double = look.filmShare * (1 - i.grey)
            let glass: RGB = GlassShading.colour(
                tint: tint(BloomShading.frosted, hue(look, i), look.petalTint), albedo: 0.30,
                lit: base + RGB(repeating: look.petalCore / 0.30), specular: shine, normal: sight.normal,
                toViewer: sight.view, rimPower: 2.5, rimIntensity: 0.35, thicknessNm: i.thickness,
                filmIndex: look.filmIndex, filmStrength: film, edgePower: 0)
            return tint(raised(LitShading.capLuminance(glass, cap: 0.25), s, cap: pieceCap) * i.share,
                        LitShading.levelled(c, luminance: i.level), i.bloom)
        case .bead:
            let ahead: RGB = tint(c, BloomShading.frosted, look.futureTint)
            let behind: RGB = tint(c, i.light, look.pastTint)
            let lit: RGB = LitShading.lamp(colour: tint(ahead, behind, i.past), albedo: 0.30, base: base,
                                           specular: shine, core: look.trailCore)
            let ghost: RGB = tint(i.night, lit, i.weight * look.trailShare * i.pulse)
            return raised(LitShading.capLuminance(ghost, cap: 0.25), s * (1 - i.presence), cap: pieceCap)
                + LitShading.levelled(c, luminance: look.presentLevel * i.presence * i.breath)
        case .sync: return lamp(i.light, look.syncCore * (1 + (look.syncGain - 1) * i.synced))
        case .hold:
            return lamp(i.light, look.syncCore) + LitShading.levelled(i.light, luminance: look.holdLevel * i.held)
        case .contact: return lamp(tint(BloomShading.steel, BloomShading.red, 0.8), look.dimLevel)
        }
    }

    // MARK: Petals

    /// The luminance of a petal of share 1 per petal of a head, over the mean of a set of normals.
    private static func glass(period: Int, inputs: Inputs, sights: [Sight], look: BloomLook,
                              gain: Double) -> [Double] {
        var out: [Double] = []
        for petal in 0..<period {
            var given: Inputs = inputs
            given.thickness = 240 + 240 * (Double(petal) + 0.5) / Double(period)
            var sum: Double = 0
            for sight in sights { sum += light(.petal, sight, look, given, gain) }
            out.append(sum / Double(sights.count))
        }
        return out
    }

    /// The share of a petal raised `age` ticks ago: 1 fading to 0.55.
    private static func raisedShare(age: Int) -> Double {
        Model.weight(age: Double(age), floor: oldestShare, opacity: 1)
    }

    /// Counterexample first (pre-mortem 1): light and cap after the share would bring raised and low petals together.
    @Test func petalRatiosHold() throws {
        let look: BloomLook = try Base.look(0)
        let facing: [Sight] = Model.sights(above: 0)
        try #require(facing.count == 515, "\(facing.count) facing normals")
        let views: [Sight] = Model.views.map { (view: RGB) -> Sight in Sight(normal: view, view: view) }
        var least: [Double] = [Double.infinity, Double.infinity, Double.infinity]
        var means: Int = 0
        for index in 0..<20 {
            let given: Inputs = Base.inputs(index / 4, index % 4)
            for (g, gain) in ([0] + Self.gains).enumerated() {
                for period in 2...12 {
                    let whole: [Double] = Self.glass(period: period, inputs: given, sights: views, look: look,
                                                     gain: gain)
                    for raised in 1..<period {
                        var up: Double = 0
                        for petal in 0..<raised { up += whole[petal] * Self.raisedShare(age: raised - 1 - petal) }
                        let down: Double = whole[raised...].reduce(0, +) * Self.lowShare
                        let ratio: Double = (up / Double(raised)) / (down / Double(period - raised))
                        least[g] = min(least[g], ratio)
                        means += 1
                    }
                }
            }
        }
        #expect(means == 20 * 3 * 66)
        #expect(least[1] >= Self.leastRatio && least[2] >= Self.leastRatio, "raised over low \(least)")
        print("PROBE pg-highlight-petals 0=\(least[0]) 0.2=\(least[1]) 0.8=\(least[2])")
        let films: [Double] = [250, 290, 330, 370, 410, 450, 470]
        let tally: BloomLookTally = Model.tally(20) { (index: Int, tally: inout BloomLookTally) in
            let given: Inputs = Base.inputs(index / 4, index % 4)
            for sight in facing {
                Self.checkFilms(films, given, sight, look, &tally)
            }
        }
        #expect(tally.wrong == 0, "\(tally.wrong) wrong: \(tally.problems)")
        #expect(tally["pairs"] == 20 * 515 * 2 * 49, "\(tally.counts)")
        #expect(tally["falls"] > 0, "no ratio falls, so the bound of two films was not reached")
    }

    /// Every pair of films at one normal: the oldest raised petal over a low one.
    private static func checkFilms(_ films: [Double], _ inputs: Inputs, _ sight: Sight, _ look: BloomLook,
                                   _ tally: inout BloomLookTally) {
        func row(_ share: Double, _ gain: Double) -> [Double] {
            var out: [Double] = []
            for film in films {
                var given: Inputs = inputs
                given.share = share
                given.thickness = film
                out.append(light(.petal, sight, look, given, gain))
            }
            return out
        }
        let before: (up: [Double], low: [Double]) = (row(oldestShare, 0), row(lowShare, 0))
        for gain in gains {
            let after: (up: [Double], low: [Double]) = (row(oldestShare, gain), row(lowShare, gain))
            for a in films.indices {
                for b in films.indices {
                    let was: Double = before.up[a] / before.low[b]
                    let ratio: Double = after.up[a] / after.low[b]
                    tally.add("pairs")
                    if ratio < was - tolerance { tally.add("falls") }
                    tally.need(ratio >= min(was, filmRatio) - tolerance, "films \(a) \(b): \(was) to \(ratio)")
                    if a == b { tally.need(abs(ratio - filmRatio) <= tolerance, "one film \(ratio)") }
                }
            }
        }
    }

    // MARK: The unselected picture

    @Test func zeroGainIsBitEqual() throws {
        let sights: [Sight] = Model.sights(above: -2)
        try #require(sights.count == 1024)
        for tier in 0...3 {
            let look: BloomLook = try Base.look(tier)
            let tally: BloomLookTally = Model.tally(20) { (index: Int, tally: inout BloomLookTally) in
                for step in 0...1 {
                    let given: Inputs = Self.rich(index / 4, index % 4, step: step)
                    for place in stride(from: index + step, to: sights.count, by: 17) {
                        let sight: Sight = sights[place]
                        for surface in BloomSurface.allCases {
                            let want: RGB = Self.expected(surface, sight, look, given, 0)
                            for gain in Self.offGains {
                                let found: RGB = BloomShading.linear(
                                    class: surface, normal: sight.normal, toViewer: sight.view, look: look,
                                    inputs: given, highlight: gain)
                                tally.add("points")
                                tally.need(Self.sameBits(found, want), "\(surface) at gain \(gain)")
                            }
                            let byte: RGB = BloomShading.color(class: surface, normal: sight.normal,
                                                               toViewer: sight.view, look: look, inputs: given)
                            tally.need(Self.sameBits(byte, LitShading.encode(LitShading.fitted(want))),
                                       "\(surface) encoded")
                        }
                    }
                }
            }
            #expect(tally.wrong == 0, "tier \(tier), \(tally.wrong) wrong: \(tally.problems)")
            #expect(tally["points"] > 200_000, "\(tally.counts)")
        }
    }

    // MARK: Badge and sector

    @Test func badgeRatioHolds() throws {
        let look: BloomLook = try Base.look(0)
        let top: Sight = Sight(normal: Model.up, view: Model.camera)
        let facing: [Sight] = Model.sights(above: 0)
        try #require(facing.count == 515)
        var least: [Double] = [Double.infinity, Double.infinity]
        var falls: Int = 0
        for index in 0..<20 {
            let given: Inputs = Base.inputs(index / 4, index % 4)
            var used: Inputs = given
            used.use = Self.slotGain
            used.wind = Self.windCrest
            for (g, gain) in Self.gains.enumerated() {
                least[g] = min(least[g], Self.light(.glyph, top, look, given, gain)
                    / Self.light(.gust, top, look, used, gain))
                for sight in facing {
                    let was: Double = Self.light(.glyph, sight, look, given, 0)
                        / Self.light(.gust, sight, look, used, 0)
                    let ratio: Double = Self.light(.glyph, sight, look, given, gain)
                        / Self.light(.gust, sight, look, used, gain)
                    if ratio < was - Self.tolerance { falls += 1 }
                    #expect(ratio >= min(was, Self.leastRatio) - Self.tolerance,
                            "\(index) at \(gain): \(was) to \(ratio)")
                }
            }
        }
        print("PROBE pg-highlight-badge 0.2=\(least[0]) 0.8=\(least[1]) falls=\(falls)")
        #expect(least[0] >= Self.leastRatio && least[1] >= Self.leastRatio, "badge over sector \(least)")
        #expect(falls > 0, "no ratio falls, so the bound of the side faces was not reached")
    }

    // MARK: Rise and caps

    /// The pieces of a selection: name, class and what differs from a neutral flower.
    static func pieces() -> [(name: String, surface: BloomSurface, share: Double)] {
        [("sector", .gust, 1), ("calm-sector", .calm, 1), ("badge", .glyph, 1), ("mark", .frosted, 1),
         ("lock", .steel, 1), ("stem", .stem, 1), ("tag", .glyph, 1), ("corolla", .corolla, 1),
         ("raised-petal", .petal, 1), ("low-petal", .petal, 0.30), ("bead", .bead, 1)]
    }

    @Test func everyPieceRises() throws {
        let look: BloomLook = try Base.look(0)
        let facing: [Sight] = Model.sights(above: 0)
        try #require(facing.count == 515)
        var atCap: [String: Int] = [:]
        for piece in Self.pieces() {
            var means: [Double] = [0, 0, 0]
            for index in 0..<20 {
                let given: Inputs = Base.inputs(index / 4, index % 4) { $0.share = piece.share }
                var here: [Double] = [0, 0, 0]
                var linear: [Double] = [0, 0, 0]
                for sight in facing {
                    for (g, gain) in ([0] + Self.gains).enumerated() {
                        let c: RGB = BloomShading.color(class: piece.surface, normal: sight.normal,
                                                        toViewer: sight.view, look: look, inputs: given,
                                                        highlight: gain)
                        here[g] += Model.luminance(c) / Double(facing.count)
                        linear[g] += Self.light(piece.surface, sight, look, given, gain) / Double(facing.count)
                    }
                }
                #expect(here[1] > here[0] + 0.02, "\(piece.name) \(index) at 0.2: \(here)")
                let full: Bool = linear[1] >= Self.pieceCap * piece.share - 1e-9
                if full { atCap[piece.name, default: 0] += 1 }
                #expect(full ? abs(linear[2] - linear[1]) <= 1e-9 : linear[2] > linear[1] + 1e-6,
                        "\(piece.name) \(index) at 0.8: \(linear)")
                for g in 0..<3 { means[g] += here[g] / 20 }
            }
            let text: [String] = means.map { (value: Double) -> String in String(format: "%.4f", value) }
            print("PROBE pg-highlight \(piece.name) 0=\(text[0]) 0.2=\(text[1]) 0.8=\(text[2])")
        }
        // Frosted glass stands at 0.40 on every normal at 0.2 already, and so do badge and tag of one bright flower:
        // Increase Contrast makes them no brighter.
        #expect(atCap == ["mark": 20, "badge": 1, "tag": 1], "pieces at their cap at 0.2: \(atCap)")
    }

    @Test func highlightedLuminanceStaysUnderTheCaps() throws {
        #expect(BloomShading.sectorHighlightCap == Self.sectorCap && BloomShading.sectorShare == 0.5)
        let sights: [Sight] = Model.sights(above: -2)
        try #require(sights.count == 1024)
        for tier in 0...3 {
            let look: BloomLook = try Base.look(tier)
            for surface in Self.litSurfaces {
                let cap: Double = surface == .gust || surface == .calm ? Self.sectorCap : Self.pieceCap
                let most: [Double] = Model.parallel(20) { (index: Int) -> Double in
                    let given: Inputs = Base.inputs(index / 4, index % 4) { (given: inout Inputs) in
                        given.use = Self.slotGain
                        given.wind = Self.windCrest
                    }
                    var most: Double = 0
                    for sight in sights {
                        for gain in [0.2, 0.8, 1, 7] { most = max(most, Self.light(surface, sight, look, given, gain)) }
                    }
                    return most
                }
                let highest: Double = try #require(most.max())
                #expect(highest <= cap + 1e-12 && highest < Self.glowThreshold, "\(surface): \(highest)")
                #expect(highest >= cap * 0.5, "\(surface) never comes near its cap: \(highest)")
                let knee: Double = max(0, highest - Self.kneeStart)
                #expect(knee * knee / (4 * Self.kneeStart) <= 0.01421, "\(surface) adds glow")
            }
        }
    }

    // MARK: Roles and emission

    @Test func rolePerClass() throws {
        #expect(Set(Self.litSurfaces).union(Self.darkSurfaces) == Set(BloomSurface.allCases))
        let look: BloomLook = try Base.look(0)
        for index in 0..<20 {
            let flower: Inputs = Self.rich(index / 4, index % 4, step: 0)
            for surface in BloomSurface.allCases {
                let found: RGB = BloomShading.highlightRole(surface, look: look, inputs: flower)
                #expect(Model.difference(found, Self.role(surface, look, flower)) <= 1e-12, "\(surface) \(found)")
                #expect((found == .zero) == Self.darkSurfaces.contains(surface), "\(surface)")
            }
        }
        let sights: [Sight] = Model.sights(above: -2)
        for tier in 0...3 {
            let own: BloomLook = try Base.look(tier)
            for index in 0..<40 {
                let given: Inputs = Self.rich(index / 8, index % 4, step: (index / 4) % 2)
                for place in stride(from: index, to: sights.count, by: 41) {
                    for surface in BloomSurface.allCases {
                        for gain in [0.2, 0.8, 1, 3] {
                            let sight: Sight = sights[place]
                            let found: RGB = BloomShading.linear(class: surface, normal: sight.normal,
                                                                 toViewer: sight.view, look: own, inputs: given,
                                                                 highlight: gain)
                            let want: RGB = Self.expected(surface, sight, own, given, min(gain, 1))
                            #expect(Model.difference(found, want) <= 1e-12, "\(surface) at \(gain)")
                        }
                    }
                }
            }
        }
    }

    @Test func litPartsGetNoMoreLight() throws {
        let look: BloomLook = try Base.look(0)
        let facing: [Sight] = Model.sights(above: 0)
        try #require(facing.count == 515)
        for index in 0..<20 {
            for surface in [BloomSurface.corolla, .petal, .bead] {
                /// What the highlight adds at `gain` with emission `lit`, over a few normals.
                func added(_ lit: Double, _ gain: Double) -> [Double] {
                    let given: Inputs = Base.inputs(index / 4, index % 4) { (given: inout Inputs) in
                        given.bloom = lit
                        given.presence = lit
                    }
                    return stride(from: index, to: facing.count, by: 37).map { (place: Int) -> Double in
                        Self.light(surface, facing[place], look, given, gain)
                            - Self.light(surface, facing[place], look, given, 0)
                    }
                }
                for gain in Self.gains {
                    let dark: [Double] = added(0, gain)
                    let half: [Double] = added(0.5, gain)
                    for (d, h) in zip(dark, half) {
                        #expect(d > 0, "\(surface) unlit rises")
                        if surface != .bead {
                            #expect(abs(h - 0.5 * d) <= 1e-12, "\(surface) half lit \(h) of \(d)")
                        } else {
                            #expect(h > 0 && h <= d + 1e-12, "half a present light \(h) of \(d)")
                        }
                    }
                    #expect(added(1, gain).allSatisfy { abs($0) <= 1e-12 }, "\(surface) at full light")
                }
            }
        }
    }

    // MARK: Marks and constants

    @Test func markSlotFollowsTheAngle() {
        var checked: Int = 0
        /// The slot found at `degrees` clockwise from twelve o'clock.
        func slot(_ degrees: Double, _ loop: Int) -> Int {
            checked += 1
            let a: Double = degrees * Double.pi / 180
            return BloomShading.markSlot(x: 1.7 * sin(a), z: -1.7 * cos(a), loop: loop)
        }
        for loop in 2...8 {
            let step: Double = 360 / Double(loop)
            for s in 0..<loop {
                let centre: Double = Double(s) * step
                for offset in [-4.1, 0, 4.1, 0.5 * step - 0.1, 0.1 - 0.5 * step] {
                    #expect(slot(centre + offset, loop) == s, "loop \(loop), slot \(s), \(offset) degrees")
                }
                #expect(slot(centre + 0.5 * step + 0.1, loop) == (s + 1) % loop, "loop \(loop), after slot \(s)")
            }
        }
        #expect(checked == 35 * 6)
        #expect(BloomShading.markSlot(x: 1, z: 1, loop: 0) == 0)
        #expect(BloomShading.markSlot(x: Double.nan, z: 1, loop: 5) == 0)
    }

    @Test func lookDigestIsUnchanged() {
        #expect(BloomShading.constants.count == 14, "\(BloomShading.constants.count) constants")
        #if DEBUG
        #expect(BloomLookTable.standard.digest == Base.pinnedLookDigest, "the pinned look digest")
        #endif
    }
}
