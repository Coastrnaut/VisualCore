// AuroraGeodeLookTests — feature R03-G23-05 T-R03G2305-004, 010 and 033 (agent A) (FR-R03G2305-001, 002, 007, 010, 011;
// SC-R03G2305-002, 007; spec US1-3, US5-1, US5-2, edge case "a level outside the curriculum", counterexample 3;
// contracts/look.md). The look table of Aurora Geode: palettes, backdrops, variety, step and beat lengths, the key
// light, tiers, canonical encoding, digest and refusals.
//
// Expected values are the literals of spec §Input schema and contracts/look.md or the figures of the g2305 model,
// written out here again and never taken from the Swift output. `encodingHasSixLines` builds the whole text from these
// literals, so a changed look value fails there with its line and field, before the digest does.
//
// Pin (tasks.md §RECORD rule): `pinnedLookDigest` is "RECORD" until two agreeing host runs have printed the digest;
// while it is, `AuroraGeodeLookPinTests` prints the digest and fails. `digestIsStable` prints it too and compares
// nothing with the pin or the model. Digests are compared in `#if DEBUG` only.
//
// Explicit types, plain loops, no random source, no clock, no rendering. The curriculum comes from
// `AuroraGeodeSceneFixtures.entries`, loaded once per process.
import AuroraGeodeCore
import Testing
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreShaderSource
@testable import AuroraGeodeScene

/// The fields of a look, changeable one by one; `refusal` tries to build it.
struct AuroraGeodeLookFields {
    var tier: Int
    var light: LitLight
    /// The 27 numbers from bedAlbedo to rhythm in encoding order.
    var numbers: [Double]
    var beatPeriod: Int
    var transitionFrames: Int
    var palettes: [Palette]
    var backdrops: [RadialGradient]
    var glow: GlowSetting?

    /// The fields of `look`.
    init(_ look: AuroraGeodeLook) {
        tier = look.tier
        light = look.light
        numbers = [look.bedAlbedo, look.bedCore, look.slabTint, look.traceCore, look.traceWidth, look.causticPitch]
        numbers += [look.causticSharp, look.causticShare, look.filmMin, look.filmMax, look.filmIndex, look.filmShare]
        numbers += [look.signLevel, look.rodLevel, look.strayLevel, look.badgeLevel, look.sourceLevel, look.beadLevel]
        numbers += [look.ringLevel, look.auroraLevel, look.alphaFoot, look.alphaTop, look.alphaPower, look.strayBars]
        numbers += [look.barShare, look.shimmer, look.rhythm]
        beatPeriod = look.beatPeriod
        transitionFrames = look.transitionFrames
        palettes = look.palettes
        backdrops = look.backdrops
        glow = look.glow
    }

    /// The look of the fields.
    func built() throws(AuroraGeodeLookError) -> AuroraGeodeLook {
        let n: [Double] = numbers
        return try AuroraGeodeLook(
            tier: tier, light: light, bedAlbedo: n[0], bedCore: n[1], slabTint: n[2], traceCore: n[3],
            traceWidth: n[4], causticPitch: n[5], causticSharp: n[6], causticShare: n[7], filmMin: n[8],
            filmMax: n[9], filmIndex: n[10], filmShare: n[11], signLevel: n[12], rodLevel: n[13], strayLevel: n[14],
            badgeLevel: n[15], sourceLevel: n[16], beadLevel: n[17], ringLevel: n[18], auroraLevel: n[19],
            alphaFoot: n[20], alphaTop: n[21], alphaPower: n[22], strayBars: n[23], barShare: n[24], shimmer: n[25],
            rhythm: n[26], beatPeriod: beatPeriod, transitionFrames: transitionFrames, palettes: palettes,
            backdrops: backdrops, glow: glow)
    }

    /// Why the fields are refused; nil for a valid look.
    var refusal: AuroraGeodeLookError? {
        do {
            _ = try built()
            return nil
        } catch {
            return error
        }
    }
}

/// The host and simulator tests of the look table (R03-G23-05).
@Suite struct AuroraGeodeLookTests {
    typealias RGB = SIMD3<Double>
    typealias Fields = AuroraGeodeLookFields
    typealias LookError = AuroraGeodeLookError

    /// The pinned digest of `AuroraGeodeLookTable.standard` (tasks.md §RECORD rule); read by the pin suite only.
    static let pinnedLookDigest: String = "605423a7b559ce004d94ce4b4e3f50dbd0d405cd861374d03517aa8e440ad07d"
    static let reasonCode: String = "r3-g23.look"

    // MARK: Literals of the spec

    static let paletteNames: [String] = ["amethyst", "citrine", "quartz", "tourmaline", "obsidian"]
    /// Five stops of three sRGB channels per palette: bands 0, 1 and 2, light, crystal.
    static let stops: [[Double]] = [
        [0.72, 0.56, 1.00, 1.00, 0.62, 0.86, 0.56, 0.80, 1.00, 1.00, 0.95, 0.88, 0.62, 0.48, 0.86],
        [1.00, 0.82, 0.36, 1.00, 0.60, 0.42, 0.78, 0.94, 0.52, 1.00, 0.97, 0.86, 0.90, 0.72, 0.36],
        [0.70, 0.88, 1.00, 1.00, 0.76, 0.80, 0.80, 1.00, 0.84, 1.00, 1.00, 0.96, 0.78, 0.82, 0.90],
        [0.42, 0.94, 0.70, 1.00, 0.56, 0.70, 0.98, 0.86, 0.48, 0.96, 1.00, 0.92, 0.36, 0.74, 0.60],
        [0.50, 0.70, 1.00, 0.46, 0.92, 0.86, 1.00, 0.70, 0.52, 0.92, 0.96, 1.00, 0.42, 0.46, 0.60],
    ]
    /// The linear luminances of the spec's palette table.
    static let luminances: [[Double]] = [
        [0.369, 0.509, 0.562, 0.903, 0.264],
        [0.677, 0.451, 0.760, 0.931, 0.516],
        [0.703, 0.641, 0.892, 0.994, 0.635],
        [0.685, 0.441, 0.725, 0.969, 0.408],
        [0.438, 0.681, 0.550, 0.900, 0.182],
    ]
    static let inners: [[Double]] = [
        [0.022, 0.012, 0.034], [0.034, 0.024, 0.008], [0.018, 0.022, 0.028], [0.006, 0.028, 0.018],
        [0.010, 0.012, 0.022],
    ]
    static let outer: [Double] = [0.002, 0.002, 0.004]
    /// The 24 encoded constants, the four colours as three numbers each.
    static let constants: [Double] = [
        0.90, 0.92, 0.95, 0.78, 0.80, 0.85, 0.10, 0.11, 0.13, 1.0, 0.20, 0.15,
        0.05, 0.04, 0.10, 0.15, 0.12, 0.04, 0.25, 0.30, 2.5, 0.35, 0, 0.55,
        0.40, 0.19, 1.6, 0.84, 0.09, 1.25, 0.45, 0.10,
    ]
    /// The names of the 29 numbers in encoding order.
    static let names: [String] = [
        "bedAlbedo", "bedCore", "slabTint", "traceCore", "traceWidth", "causticPitch", "causticSharp", "causticShare",
        "filmMin", "filmMax", "filmIndex", "filmShare", "signLevel", "rodLevel", "strayLevel", "badgeLevel",
        "sourceLevel", "beadLevel", "ringLevel", "auroraLevel", "alphaFoot", "alphaTop", "alphaPower", "strayBars",
        "barShare", "shimmer", "rhythm", "beatPeriod", "transitionFrames",
    ]
    /// The least allowed values of the first 27 numbers.
    static let lows: [Double] = [
        0, 0, 0, 0, 0.05, 0.05, 1, 0, 100, 100, 1.2, 0, 0.1, 0.1, 0.1, 0.55, 0.55, 0.55, 0.55, 0.55, 0.5, 0, 1, 3, 0.3,
        0, 0,
    ]
    /// The largest allowed values of the first 27 numbers.
    static let highs: [Double] = [
        1, 1, 1, 1, 0.5, 0.5, 16, 1, 1000, 1000, 2, 1, 0.25, 0.25, 0.25, 0.80, 0.80, 0.80, 0.80, 0.80, 1, 0.4, 4, 8,
        0.7, 0.15, 0.05,
    ]
    /// The four numbers that differ between tiers: causticShare, filmShare, shimmer (places 7, 11 and 25).
    static let causticShares: [Double] = [0.60, 0.60, 0.40, 0]
    static let filmShares: [Double] = [0.40, 0.40, 0.25, 0]
    static let shimmers: [Double] = [0.15, 0.15, 0.10, 0]

    /// The 29 numbers of `tier` as the contract's table gives them.
    static func numbers(tier: Int) -> [Double] {
        var numbers: [Double] = [0.25, 0.33, 0.5, 0.6, 0.18, 0.16, 4, causticShares[tier]]
        numbers += [240, 480, 1.45, filmShares[tier], 0.25, 0.25, 0.22]
        numbers += [0.70, 0.62, 0.62, 0.66, 0.74, 0.90, 0.06, 2.5, 5, 0.5, shimmers[tier], 0.05, 240, 24]
        return numbers
    }

    // MARK: Helpers

    static func look(_ tier: Int) throws -> AuroraGeodeLook {
        try AuroraGeodeLookTable.standard.look(tier: tier)
    }

    static func palette(_ name: String, _ values: [Double]) throws -> Palette {
        var stops: [RGB] = []
        for start in stride(from: 0, to: values.count, by: 3) {
            stops.append(RGB(values[start], values[start + 1], values[start + 2]))
        }
        return try Palette(id: name, name: name, stops: stops)
    }

    /// Expects `.range(field, value)` with the reason code; a NaN value equals a NaN.
    static func expectRefused(_ error: LookError?, _ field: String, _ value: Double, within tolerance: Double = 0,
                              _ count: inout Int) {
        guard case .range(let found, let number)? = error else {
            Issue.record("\(field) \(value): got \(String(describing: error))")
            return
        }
        let same: Bool = value.isNaN ? number.isNaN : (number == value || abs(number - value) <= tolerance)
        #expect(found == field && same, "expected \(field) \(value), got \(found) \(number)")
        #expect(error?.reasonCode == reasonCode)
        count += 1
    }

    // MARK: T-004, palettes, variety and lengths

    @Test func palettesMatchTheSpec() throws {
        #expect(AuroraGeodePalette.allCases.map(\.rawValue) == Self.paletteNames)
        for tier in 0...3 {
            let look: AuroraGeodeLook = try Self.look(tier)
            #expect(look.palettes.count == 5)
            for (p, name) in AuroraGeodePalette.allCases.enumerated() {
                #expect(name.index == p && look.palettes[p].id == Self.paletteNames[p])
                let expected: Palette = try Self.palette("expected", Self.stops[p])
                #expect(look.palettes[p].stops == expected.stops, "tier \(tier) \(name)")
                let colours: [RGB] = look.colours(name)
                #expect(colours.count == 5 && colours == expected.linearStops)
                for (s, colour) in colours.enumerated() {
                    let light: Double = LitShading.luminance(colour)
                    #expect(abs(light - Self.luminances[p][s]) <= 5e-4, "\(name) stop \(s): \(light)")
                }
            }
        }
        // The curriculum uses every palette: the model's counts in encoding order.
        var counts: [Int] = [0, 0, 0, 0, 0]
        for entry in AuroraGeodeSceneFixtures.entries {
            let palette: AuroraGeodePalette = AuroraGeodePalette(name: entry.palette)
            #expect(palette.rawValue == entry.palette, "\(entry.level.id) names a known palette")
            counts[palette.index] += 1
        }
        #expect(counts == [26, 19, 17, 20, 18])
        // The numbers of the class table that the digest does not hold.
        #expect(AuroraGeodeShading.lampAlbedo == 0.30)
        #expect(AuroraGeodeShading.pinCore == 0.10)
        #expect(AuroraGeodeShading.dotCore == 0)
        #expect(AuroraGeodeShading.auroraTint == 0.35)
        #expect(AuroraGeodeShading.beadTint == 0.5)
        #expect(AuroraGeodeShading.plateTint == 0.8)
    }

    @Test func backdropsStayDark() throws {
        for tier in 0...3 {
            let look: AuroraGeodeLook = try Self.look(tier)
            #expect(look.backdrops.count == 5)
            for (p, name) in AuroraGeodePalette.allCases.enumerated() {
                let backdrop: RadialGradient = look.backdrop(name)
                #expect(backdrop == look.backdrops[p])
                let inner: [Double] = Self.inners[p]
                #expect(backdrop.inner == RGB(inner[0], inner[1], inner[2]), "\(name)")
                #expect(backdrop.outer == RGB(Self.outer[0], Self.outer[1], Self.outer[2]))
                #expect(backdrop.radius == 1 && backdrop.falloff == 1.5)
                for channel in 0..<3 {
                    #expect(backdrop.inner[channel] <= 0.05 && backdrop.outer[channel] <= 0.05)
                }
            }
        }
    }

    @Test func stepAndBeatLengths() throws {
        let look: AuroraGeodeLook = try Self.look(0)
        var steps: [Int] = [0, 0, 0, 0, 0, 0]
        var shortest: Int = .max
        var longest: Int = 0
        for entry in AuroraGeodeSceneFixtures.entries {
            let variety: AuroraGeodeVariety = AuroraGeodeVariety(entry: entry)
            let length: Int = look.stepLength(variety: variety)
            let beat: Int = look.beatPeriod(variety: variety)
            for tier in 1...3 {
                let other: AuroraGeodeLook = try Self.look(tier)
                #expect(other.stepLength(variety: variety) == length && other.beatPeriod(variety: variety) == beat)
            }
            #expect(length >= 22 && length <= 27, "\(entry.level.id): \(length)")
            if length >= 22 && length <= 27 { steps[length - 22] += 1 }
            shortest = min(shortest, beat)
            longest = max(longest, beat)
        }
        #expect(steps == [12, 18, 24, 20, 24, 2])
        #expect(shortest == 218 && longest == 266, "stored beats \(shortest) … \(longest)")
        // The bounds of the pace.
        let fast: AuroraGeodeVariety = try AuroraGeodeVariety(causticGlow: 1, facetSheen: 1, shimmerPace: 1.1)
        let slow: AuroraGeodeVariety = try AuroraGeodeVariety(causticGlow: 1, facetSheen: 1, shimmerPace: 0.9)
        #expect(look.stepLength(variety: fast) == 22 && look.beatPeriod(variety: fast) == 218)
        #expect(look.stepLength(variety: slow) == 27 && look.beatPeriod(variety: slow) == 267)
        #expect(look.stepLength(variety: .neutral) == 24 && look.beatPeriod(variety: .neutral) == 240)
        // The shortest transition never falls below 20 frames; 0 cuts at every pace.
        var fields: Fields = Fields(look)
        fields.transitionFrames = 22
        let brief: AuroraGeodeLook = try fields.built()
        fields.transitionFrames = 0
        let cut: AuroraGeodeLook = try fields.built()
        for variety in [fast, .neutral, slow] {
            #expect(brief.stepLength(variety: variety) >= 20)
            #expect(cut.stepLength(variety: variety) == 0)
        }
        #expect(brief.stepLength(variety: fast) == 20)
    }

    @Test func varietyRefusedByName() throws {
        let names: [String] = ["variety.causticGlow", "variety.facetSheen", "variety.shimmerPace"]
        let lows: [Double] = [0.8, 0.85, 0.9]
        let highs: [Double] = [1.2, 1.15, 1.1]
        var count: Int = 0
        for place in 0..<3 {
            for value in [lows[place], highs[place]] {
                var values: [Double] = [1, 1, 1]
                values[place] = value
                #expect(Self.refusal(variety: values) == nil, "\(names[place]) \(value) is a bound")
            }
            for value in [lows[place].nextDown, highs[place].nextUp, .infinity, .nan] {
                var values: [Double] = [1, 1, 1]
                values[place] = value
                Self.expectRefused(Self.refusal(variety: values), names[place], value, &count)
            }
        }
        Self.expectRefused(Self.refusal(variety: [2, 2, 2]), names[0], 2, &count)
        Self.expectRefused(Self.refusal(variety: [2, 1, .nan]), names[2], .nan, &count)
        #expect(count == 14)
        // Stored entries are accepted as they are; the model's extremes.
        let entries: [AuroraGeodeCurriculumEntry] = AuroraGeodeSceneFixtures.entries
        #expect(entries.count == 100)
        var least: [Double] = [2, 2, 2]
        var most: [Double] = [0, 0, 0]
        for entry in entries {
            let variety: AuroraGeodeVariety = AuroraGeodeVariety(entry: entry)
            let values: [Double] = [variety.causticGlow, variety.facetSheen, variety.shimmerPace]
            #expect(Self.refusal(variety: values) == nil)
            #expect(entry.variety["causticGlow"] == values[0] && entry.variety["facetSheen"] == values[1]
                && entry.variety["shimmerPace"] == values[2], "\(entry.level.id)")
            for place in 0..<3 {
                least[place] = min(least[place], values[place])
                most[place] = max(most[place], values[place])
            }
        }
        let storedLeast: [Double] = [0.8003, 0.8520, 0.9019]
        let storedMost: [Double] = [1.1976, 1.1437, 1.0985]
        for place in 0..<3 {
            #expect(abs(least[place] - storedLeast[place]) <= 5.1e-5 && abs(most[place] - storedMost[place]) <= 5.1e-5)
        }
        // No entry, a missing value and a refused value give neutral values.
        let neutral: AuroraGeodeVariety = try AuroraGeodeVariety(causticGlow: 1, facetSheen: 1, shimmerPace: 1)
        #expect(AuroraGeodeVariety.neutral == neutral && AuroraGeodeVariety(entry: nil) == neutral)
        let first: AuroraGeodeCurriculumEntry = try #require(entries.first)
        for key in ["causticGlow", "facetSheen", "shimmerPace"] {
            var missing: [String: Double] = first.variety
            missing[key] = nil
            #expect(AuroraGeodeVariety(entry: Self.entry(first, variety: missing)) == neutral, "no \(key)")
            var refused: [String: Double] = first.variety
            refused[key] = 1.5
            #expect(AuroraGeodeVariety(entry: Self.entry(first, variety: refused)) == neutral, "\(key) 1.5")
        }
        // An unknown palette name is obsidian.
        for name in ["", "Amethyst", "ruby", "obsidian "] {
            #expect(AuroraGeodePalette(name: name) == .obsidian, "\(name)")
        }
    }

    /// Why three variety values are refused; nil when they are accepted.
    static func refusal(variety values: [Double]) -> LookError? {
        do {
            _ = try AuroraGeodeVariety(causticGlow: values[0], facetSheen: values[1], shimmerPace: values[2])
            return nil
        } catch {
            return error
        }
    }

    /// `entry` with other variety values.
    static func entry(_ entry: AuroraGeodeCurriculumEntry,
                      variety: [String: Double]) -> AuroraGeodeCurriculumEntry {
        AuroraGeodeCurriculumEntry(
            index: entry.index, band: entry.band, world: entry.world, tier: entry.tier, slot: entry.slot,
            attempt: entry.attempt, authored: entry.authored, level: entry.level, target: entry.target,
            moves: entry.moves, moveCount: entry.moveCount, solutionCount: entry.solutionCount, work: entry.work,
            repairs: entry.repairs, contrast: entry.contrast, idea: entry.idea, note: entry.note,
            palette: entry.palette, variety: variety)
    }

    // MARK: T-010, the key light (counterexample 3)

    @Test func keyLightsTheTopNotFromBelow() throws {
        let top: RGB = RGB(0, 1, 0)
        let viewer: RGB = RGB(0, 1, 1)
        // The key of the sibling looks, for worlds with z up; written one by one (tasks.md, row 19).
        var siblingKey: RGB = RGB.zero
        siblingKey.x = 0.35
        siblingKey.y = -0.45
        siblingKey.z = 0.82
        for tier in 0...3 {
            let light: LitLight = try Self.look(tier).light
            let lit: Double = LitShading.luminance(LitShading.base(normal: top, toViewer: viewer, light: light))
            #expect(abs(lit - 0.809) <= 0.001, "tier \(tier): \(lit)")
            #expect(light.keyLight.y > 0.8, "the key comes from above")
            let sibling: LitLight = try LitLight(
                keyLight: siblingKey, keyIntensity: light.keyIntensity, ambientSky: light.ambientSky,
                ambientGround: light.ambientGround, specularPower: light.specularPower,
                specularIntensity: light.specularIntensity)
            let dark: Double = LitShading.luminance(LitShading.base(normal: top, toViewer: viewer, light: sibling))
            #expect(abs(dark - 0.070) <= 0.001, "the sibling key: \(dark)")
        }
    }

    // MARK: T-033, table, encoding and digest

    @Test func tableHasFourTiers() throws {
        let table: AuroraGeodeLookTable = AuroraGeodeLookTable.standard
        #expect(table.looks.count == 4 && table.looks.count == AuroraGeodeSceneDetail.table.count)
        let intensities: [Double] = [1.0, 0.9, 0.8]
        let radii: [Int] = [8, 6, 4]
        let qualities: [Int] = [0, 0, 1]
        for tier in 0...3 {
            let look: AuroraGeodeLook = try table.look(tier: tier)
            #expect(look.tier == tier && look == table.looks[tier])
            let fields: Fields = Fields(look)
            #expect(fields.refusal == nil, "tier \(tier) is accepted")
            #expect(try fields.built() == look)
            let expected: [Double] = Self.numbers(tier: tier)
            var found: [Double] = fields.numbers
            found += [Double(look.beatPeriod), Double(look.transitionFrames)]
            #expect(found.count == 29)
            for (place, name) in Self.names.enumerated() {
                #expect(found[place] == expected[place], "tier \(tier) \(name): \(found[place])")
            }
            if tier < 3 {
                let glow: GlowSetting = try #require(look.glow)
                #expect(glow.threshold == 0.55 && glow.knee == 0.5 && glow.intensity == intensities[tier])
                #expect(glow.radius == radii[tier] && glow.quality == qualities[tier])
                let plain: EffectGraphDescription = try #require(look.glowGraph(reduceFlashing: false))
                #expect(plain == glow.graph(reduceFlashing: false) && plain.passes.count == 1)
                let reduced: EffectGraphDescription = try #require(look.glowGraph(reduceFlashing: true))
                #expect(reduced == glow.graph(reduceFlashing: true) && reduced.passes.count == 2)
                #expect(look.filmShare > 0 && look.causticShare > 0 && look.shimmer > 0)
            } else {
                // Tier 3 keeps every sign and drops film, caustic lines, shimmer and glow.
                #expect(look.glow == nil && look.glowGraph(reduceFlashing: false) == nil)
                #expect(look.glowGraph(reduceFlashing: true) == nil)
                #expect(look.filmShare == 0 && look.causticShare == 0 && look.shimmer == 0)
            }
            let governor: FrameTimeGovernor = try table.governor(level: tier)
            #expect(governor.level == tier && governor.levelCount == 4 && governor.budget == 1.0 / 60)
            #expect(try table.look(tier: governor.level) == look)
        }
        #expect(try table.governor(level: 1, budget: 1.0 / 30).budget == 1.0 / 30)
        for tier in [-1, 4] {
            #expect(throws: LookError.tier(tier)) { try table.look(tier: tier) }
            #expect(throws: FrameTimeGovernorError.self) { try table.governor(level: tier) }
        }
        #expect(LookError.tier(4).reasonCode == Self.reasonCode)
        #expect(LookError.codes(part: "source 1").reasonCode == Self.reasonCode)
    }

    /// The whole canonical text, from the literals of this file.
    static func expectedLines() -> [String] {
        let key: RGB = RGB(0.35, 0.82, 0.45)
        let length: Double = (key * key).sum().squareRoot()
        let light: [Double] = [
            key.x / length, key.y / length, key.z / length, 0.9, 0.10, 0.11, 0.14, 0.03, 0.03, 0.04, 48, 0.35,
        ]
        let glows: [[Double]] = [[0.55, 0.5, 1.0, 8, 0], [0.55, 0.5, 0.9, 6, 0], [0.55, 0.5, 0.8, 4, 1]]
        var lines: [String] = ["ag-look 1\n"]
        lines.append("constants " + text(constants) + "\n")
        for tier in 0...3 {
            var fields: [String] = [String(tier), text(light), text(numbers(tier: tier))]
            for palette in stops { fields.append(text(palette)) }
            for inner in inners { fields.append(text(inner + outer + [1, 1.5])) }
            fields.append(tier < glows.count ? text(glows[tier]) : "none")
            lines.append(fields.joined(separator: " ") + "\n")
        }
        return lines
    }

    /// Numbers one space apart; whole numbers have no point, like the integers of the encoding.
    static func text(_ values: [Double]) -> String {
        values.map(LookEncoding.number).joined(separator: " ")
    }

    @Test func encodingHasSixLines() {
        let lines: [String] = AuroraGeodeLookTable.standard.lines()
        // Fields as the contract counts them: every number between two spaces, a colour as three.
        let counts: [Int] = [2, 33, 162, 162, 162, 158]
        #expect(lines.count == 6)
        #expect(AuroraGeodeShading.constants.count == 24)
        let expected: [String] = Self.expectedLines()
        for (place, line) in lines.enumerated() where place < counts.count {
            #expect(line.hasSuffix("\n") && line.filter { $0 == "\n" }.count == 1, "line \(place) ends in one LF")
            #expect(line.utf8.allSatisfy { $0 < 128 })
            let found: [Substring] = line.dropLast().split(separator: " ", omittingEmptySubsequences: false)
            #expect(found.count == counts[place], "line \(place): \(found.count) fields")
            let wanted: [Substring] = expected[place].dropLast().split(separator: " ")
            #expect(found.count == wanted.count)
            for field in 0..<min(found.count, wanted.count) {
                #expect(found[field] == wanted[field], "line \(place) field \(field)")
            }
            #expect(line == expected[place], "line \(place)")
        }
        #expect(lines.last?.hasSuffix(" none\n") == true)
    }

    @Test func digestIsStable() {
        let table: AuroraGeodeLookTable = AuroraGeodeLookTable.standard
        let digest: String = table.digest
        print("PROBE ag-look-digest \(digest)")
        #expect(digest.count == 64 && digest.allSatisfy { "0123456789abcdef".contains($0) })
        #expect(digest == table.digest && digest == LookEncoding.digest(table.lines()))
        #expect(digest == LookEncoding.digest([table.lines().joined()]), "the text alone counts")
    }

    // MARK: T-033, refusals

    @Test func rangesRefuseInOrder() throws {
        let good: Fields = Fields(try Self.look(0))
        var count: Int = 0
        // Every number alone: both bounds are accepted, the next value outside and a non-finite value are refused.
        for place in 0..<27 {
            var fields: Fields = good
            for bound in [Self.lows[place], Self.highs[place]] {
                fields.numbers[place] = bound
                // filmMin at 1,000 and filmMax at 100 break the order of the two, not a range.
                if (place == 8 && bound == 1000) || (place == 9 && bound == 100) { continue }
                #expect(fields.refusal == nil, "\(Self.names[place]) \(bound) is a bound")
            }
            for value in [Self.lows[place].nextDown, Self.highs[place].nextUp, -.infinity, .nan] {
                fields.numbers[place] = value
                Self.expectRefused(fields.refusal, Self.names[place], value, &count)
            }
        }
        #expect(count == 108)
        for period in [59, 721] {
            var fields: Fields = good
            fields.beatPeriod = period
            Self.expectRefused(fields.refusal, "beatPeriod", Double(period), &count)
        }
        for frames in [-1, 1, 12, 21, 61] {
            var fields: Fields = good
            fields.transitionFrames = frames
            Self.expectRefused(fields.refusal, "transitionFrames", Double(frames), &count)
        }
        for (period, frames) in [(60, 0), (720, 22), (240, 60)] {
            var fields: Fields = good
            fields.beatPeriod = period
            fields.transitionFrames = frames
            #expect(fields.refusal == nil, "\(period) and \(frames) are allowed")
        }
        // Everything from field i on is out of range: field i is named. With a NaN at the end the NaN is named.
        for first in 0..<29 {
            var fields: Fields = good
            for place in 0..<27 where place >= first { fields.numbers[place] = Self.highs[place] + 1 }
            if first <= 27 { fields.beatPeriod = 40 }
            fields.transitionFrames = 12
            let values: [Double] = Self.highs.map { $0 + 1 } + [40, 12]
            Self.expectRefused(fields.refusal, Self.names[first], values[first], &count)
            if first < 26 {
                fields.numbers[26] = .nan
                Self.expectRefused(fields.refusal, "rhythm", .nan, &count)
            }
            fields.tier = 7
            #expect(fields.refusal == .tier(7), "the tier comes first")
        }
        for tier in [-1, 4] {
            var fields: Fields = good
            fields.tier = tier
            #expect(fields.refusal == .tier(tier) && fields.refusal?.reasonCode == Self.reasonCode)
        }
        #expect(count == 108 + 7 + 29 + 26)
    }

    @Test func jointRulesRefuse() throws {
        let good: Fields = Fields(try Self.look(0))
        var count: Int = 0
        for value in [480.0, 500] {
            var fields: Fields = good
            fields.numbers[8] = value
            Self.expectRefused(fields.refusal, "filmMin", value, &count)
        }
        // No value inside the ranges breaks the second rule (0.4 below 0.5), so its guard is asked directly.
        var closest: Fields = good
        closest.numbers[20] = 0.5
        closest.numbers[21] = 0.4
        #expect(closest.refusal == nil)
        let top: (field: String, value: Double)? = AuroraGeodeLook.jointRefusal(filmMin: 240, filmMax: 480,
                                                                                alphaFoot: 0.4, alphaTop: 0.4)
        #expect(top?.field == "alphaTop" && top?.value == 0.4)
        let both: (field: String, value: Double)? = AuroraGeodeLook.jointRefusal(filmMin: 480, filmMax: 240,
                                                                                 alphaFoot: 0.1, alphaTop: 0.4)
        #expect(both?.field == "filmMin" && both?.value == 480)

        // The three counts.
        var fields: Fields = good
        fields.palettes.removeLast()
        Self.expectRefused(fields.refusal, "palettes", 4, &count)
        fields.palettes = good.palettes + [good.palettes[0]]
        Self.expectRefused(fields.refusal, "palettes", 6, &count)
        fields = good
        fields.palettes[2] = try Self.palette("short", Array(Self.stops[2][0..<12]))
        Self.expectRefused(fields.refusal, "palette.quartz", 4, &count)
        fields = good
        fields.backdrops.removeAll()
        Self.expectRefused(fields.refusal, "backdrops", 0, &count)

        // Every backdrop and channel by name; 0.05 itself is allowed.
        let channels: [String] = ["inner.r", "inner.g", "inner.b", "outer.r", "outer.g", "outer.b"]
        for (p, name) in Self.paletteNames.enumerated() {
            for (place, channel) in channels.enumerated() {
                for value in [0.05, 0.06] {
                    var values: [Double] = [0, 0, 0, 0, 0, 0]
                    values[place] = value
                    fields = good
                    fields.backdrops[p] = try RadialGradient(
                        inner: RGB(values[0], values[1], values[2]), outer: RGB(values[3], values[4], values[5]),
                        radius: 1, falloff: 1.5)
                    if value == 0.05 {
                        #expect(fields.refusal == nil, "\(name) \(channel) at 0.05")
                    } else {
                        Self.expectRefused(fields.refusal, "backdrop.\(name).\(channel)", value, &count)
                    }
                }
            }
        }
        #expect(count == 6 + 30)
        try Self.expectStageOrder(good, &count)
    }

    /// Breaks one rule after the other from the last to the first: each time the newest, earliest one is named.
    static func expectStageOrder(_ good: Fields, _ count: inout Int) throws {
        let red: [Double] = [1, 0, 0]
        var fields: Fields = good
        fields.glow = try GlowSetting(threshold: 0.4, knee: 0.5, intensity: 1, radius: 8, quality: 0,
                                      softStartAbove: 0)
        expectRefused(fields.refusal, "glow.softStart", 0.2, &count)
        fields.backdrops[4] = try RadialGradient(inner: RGB(0, 0, 0.06), outer: RGB(0, 0, 0), radius: 1, falloff: 1)
        expectRefused(fields.refusal, "backdrop.obsidian.inner.b", 0.06, &count)
        fields.backdrops.append(good.backdrops[0])
        expectRefused(fields.refusal, "backdrops", 6, &count)
        fields.palettes[3] = try palette("short", Array(stops[3][0..<9]))
        expectRefused(fields.refusal, "palette.tourmaline", 3, &count)
        fields.palettes[1] = try palette("red", Array(stops[1][0..<12]) + red)
        expectRefused(fields.refusal, "palette.citrine.4", 1, &count)
        fields.palettes.append(good.palettes[0])
        expectRefused(fields.refusal, "palettes", 6, &count)
        fields.numbers[8] = 600
        expectRefused(fields.refusal, "filmMin", 600, &count)
        fields.transitionFrames = 21
        expectRefused(fields.refusal, "transitionFrames", 21, &count)
        fields.numbers[0] = 2
        expectRefused(fields.refusal, "bedAlbedo", 2, &count)
        fields.numbers[26] = .nan
        expectRefused(fields.refusal, "rhythm", .nan, &count)
        fields.tier = 4
        #expect(fields.refusal == .tier(4))
        #expect(count == 36 + 10)
    }

    @Test func paletteRedShareRefused() throws {
        let good: Fields = Fields(try Self.look(0))
        var count: Int = 0
        // The model's stop (1.0, 0.1, 0.1): linear green and blue are 0.0100228… each.
        let share: Double = 1 / (1 + 2 * 0.010022825574869039)
        for (p, name) in Self.paletteNames.enumerated() {
            for stop in 0..<5 {
                var values: [Double] = Self.stops[p]
                values[3 * stop] = 1
                values[3 * stop + 1] = 0.1
                values[3 * stop + 2] = 0.1
                // A later stop and a later palette are red too: the first one is named.
                if stop < 4 {
                    values[12] = 1
                    values[13] = 0
                    values[14] = 0
                }
                var fields: Fields = good
                fields.palettes[p] = try Self.palette("red", values)
                if p < 4 { fields.palettes[4] = try Self.palette("red", [1, 0, 0] + Array(Self.stops[4][3...])) }
                Self.expectRefused(fields.refusal, "palette.\(name).\(stop)", share, within: 1e-12, &count)
            }
        }
        #expect(count == 25)
        // The limit lies at a linear share of 0.80: grey parts of 0.125 each reach it, brighter ones do not.
        let edge: Double = Palette.sRGB(fromLinear: 0.125)
        for (grey, refused) in [(edge - 1e-6, true), (edge + 1e-6, false)] {
            var fields: Fields = good
            fields.palettes[2] = try Self.palette("edge", [1, grey, grey] + Array(Self.stops[2][3...]))
            if refused {
                Self.expectRefused(fields.refusal, "palette.quartz.0", 0.80, within: 1e-5, &count)
            } else {
                #expect(fields.refusal == nil, "a share just below 0.80")
            }
        }
        // A black stop has no red share.
        var black: Fields = good
        black.palettes[0] = try Self.palette("black", [0, 0, 0] + Array(Self.stops[0][3...]))
        #expect(black.refusal == nil)
        // The standard stops stay well below the limit.
        for name in AuroraGeodePalette.allCases {
            for colour in try Self.look(0).colours(name) { #expect(colour.x / colour.sum() < 0.70) }
        }
    }

    @Test func glowSoftStartRefused() throws {
        #expect(AuroraGeodeShading.signCap == 0.25 && AuroraGeodeShading.glowThreshold == 0.55)
        var count: Int = 0
        // Soft starts 0.25 (exactly the cap), 0.225 (the model's case) and 0.15; the shared type accepts them.
        let thresholds: [Double] = [0.5, 0.45, 0.3]
        let knees: [Double] = [0.5, 0.5, 0.5]
        let starts: [Double] = [0.25, 0.225, 0.15]
        for tier in 0...3 {
            let good: Fields = Fields(try Self.look(tier))
            for place in 0..<3 {
                var fields: Fields = good
                fields.glow = try GlowSetting(threshold: thresholds[place], knee: knees[place], intensity: 1,
                                              radius: 8, quality: 0, softStartAbove: 0)
                Self.expectRefused(fields.refusal, "glow.softStart", starts[place], within: 1e-15, &count)
            }
            var fields: Fields = good
            fields.glow = try GlowSetting(threshold: 0.52, knee: 0.5, intensity: 1, radius: 8, quality: 0,
                                          softStartAbove: 0)
            #expect(fields.refusal == nil, "0.26 lies above the cap")
            fields.glow = nil
            #expect(fields.refusal == nil, "no glow is a look")
        }
        #expect(count == 12)
        for tier in 0...2 {
            let glow: GlowSetting = try #require(try Self.look(tier).glow)
            #expect(abs(glow.softStart - 0.275) <= 1e-12)
        }
    }
}

/// The look-digest pin (tasks.md §RECORD rule). Compared in debug builds only.
@Suite struct AuroraGeodeLookPinTests {
    /// Prints `PROBE ag-look-digest <hex>` and compares it with the pin; fails while the pin is "RECORD".
    @Test func lookDigestIsPinned() {
        let digest: String = AuroraGeodeLookTable.standard.digest
        print("PROBE ag-look-digest \(digest)")
        #if DEBUG
        #expect(digest == AuroraGeodeLookTests.pinnedLookDigest, "the pinned look digest")
        #endif
    }
}
