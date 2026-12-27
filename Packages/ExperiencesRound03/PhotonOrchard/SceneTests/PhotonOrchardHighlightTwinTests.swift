// PhotonOrchardHighlightTwinTests — feature R03-G17-06 T-R03G1706-034 (agent E) (FR-R03G1706-006; SC-R03G1706-007,
// CPU part; research D5 with ruling O1; data-model.md §Highlight; contract
// specs/r03-g17-06-touch-and-spatial-interaction/contracts/interaction.md §Highlight twin). The highlight step
// `OrchardShading.highlighted` on the result of `OrchardShading.colour`, over every `OrchardPartClass`, the twelve hues
// and the fixed samples of the plan's model: 84 lattice normals seen from 12 views (the authored view and 11 orbit
// views), of which the 472 pairs with normal · view > 0.05 count. Checked:
// - a strength of 0, a negative and a non-finite strength return the plain colour bit for bit;
// - the role colour of every class;
// - at gain 0.5 the encoded luminance, averaged over the normals of one view and one hue, rises by at least 0.05 for
//   every highlighted class but the ripe crystal, which has its own test (a prism body counts at its drawn opacity,
//   over any fixed background);
// - the ripe crystal, sample by sample: the luminance rise, or the saturation rise where the white rule applied. The
//   number of samples below 0.05 is pinned per hue, gain and fruit glow; only hues 2 … 6 have any (ruling O1);
// - the badge above the crystal rises by at least 0.05 in every sample of those cases;
// - the added light keeps the role's hue within 15° at gain 0.5, and the light of a near-grey role stays near-grey;
// - a capped class stays at or below 0.40 and equals the rule written out here.
//
// The expected counts come from the plan's Python model, which shares no code with the Swift twin; no pair lies closer
// than 1e-3 to the visibility limit, no sum closer than 2e-5 to white and no rise closer than 4e-5 to 0.05, so
// rounding cannot move a sample. Luminance, saturation, hue and the capped rule are this file's own second method.
//
// Every least rise is printed as a `PROBE po-highlight …` line. Fixed values and plain loops; no clock, no random
// source, no rendering.
import Foundation
import PhotonOrchardCore
import Testing
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource
@testable import PhotonOrchardScene

/// The selection highlight of the CPU twin `OrchardShading` (R03-G17-06). Every member is deterministic.
@Suite("PhotonOrchardHighlightTwin") struct PhotonOrchardHighlightTwinTests {
    typealias PartClass = OrchardPartClass
    typealias RGB = SIMD3<Double>

    /// One visible pair of the sample lattice: a unit normal and the index of its view in ``views``.
    struct Sample {
        let normal: RGB
        let view: Int
    }

    /// The ripe crystal's misses at one gain and one fruit glow.
    struct RipeCase {
        let gain: Double
        let fruitGlow: Double
        /// The samples below 0.05 per hue 0 … 11, of 472 each.
        let misses: [Int]
    }

    // MARK: Constants (SC-R03G1706-007, research D5)

    /// The default gain and the gain with Increase Contrast.
    static let defaultGain: Double = 0.5
    static let fullGain: Double = 1.0
    /// The smallest rise that counts as visible.
    static let visibleRise: Double = 0.05
    /// Below this saturation a role is near-grey and has no stable hue; the most its added light may have.
    static let greyRoleSaturation: Double = 0.10
    static let greyAddedSaturation: Double = 0.25
    /// The largest hue distance from the role at the default gain, degrees.
    static let hueLimit: Double = 15
    /// The luminance cap of a highlighted capped class, and the rounding tolerance of comparisons.
    static let raisedCap: Double = 0.40
    static let tolerance: Double = 1e-12
    /// The strengths that highlight nothing.
    static let offStrengths: [Double] = [0, -0.0, -0.5, -1, Double.nan, Double.infinity, -Double.infinity]
    /// The role colours that are not a wheel hue: glass white, metal, and metal mixed 0.8 of the way to the red.
    static let frosted: RGB = RGB(0.90, 0.92, 0.95)
    static let steel: RGB = RGB(0.78, 0.80, 0.85)
    static let warn: RGB = RGB(0.956, 0.320, 0.290)
    /// The tiers with a film share of their own: 0.50 (tier 1 has the same), 0.35 and 0.
    static let filmTiers: [Int] = [0, 2, 3]
    /// The highlighted classes with a cap.
    static let cappedClasses: [PartClass] = [
        .prismLit, .prismDark, .pointerTurn, .pointerPinned, .lantern, .badge, .crystalDark, .warn,
    ]
    /// The hues of ruling O1.
    static let exceptionHues: ClosedRange<Int> = 2...6
    /// The pinned exceptions (research D5 table: 0, 65 and 303 samples at gain 0.5; 615, 1,208 and 303 at gain 1.0).
    static let ripeCases: [RipeCase] = [
        RipeCase(gain: 0.5, fruitGlow: 0.8, misses: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
        RipeCase(gain: 0.5, fruitGlow: 1.0, misses: [0, 0, 0, 50, 15, 0, 0, 0, 0, 0, 0, 0]),
        RipeCase(gain: 0.5, fruitGlow: 1.2, misses: [0, 0, 0, 303, 0, 0, 0, 0, 0, 0, 0, 0]),
        RipeCase(gain: 1.0, fruitGlow: 0.8, misses: [0, 0, 79, 150, 171, 156, 59, 0, 0, 0, 0, 0]),
        RipeCase(gain: 1.0, fruitGlow: 1.0, misses: [0, 0, 0, 454, 411, 343, 0, 0, 0, 0, 0, 0]),
        RipeCase(gain: 1.0, fruitGlow: 1.2, misses: [0, 0, 0, 303, 0, 0, 0, 0, 0, 0, 0, 0]),
    ]

    // MARK: Samples

    /// The authored view (yaw 0.6, pitch 0.35), then every seventh of the 72 orbit views (six pitches, twelve yaws).
    static let views: [RGB] = {
        var result: [RGB] = [direction(yaw: 0.6, pitch: 0.35)]
        let pitches: [Double] = [-1.2, -0.6, 0, 0.35, 0.8, 1.2]
        var index: Int = 0
        while index < 72 {
            result.append(direction(yaw: Double(index % 12) * Double.pi / 6, pitch: pitches[index / 12]))
            index += 7
        }
        return result
    }()

    /// The pairs of the 84 lattice normals and the 12 views with normal · view > 0.05.
    static let samples: [Sample] = {
        var result: [Sample] = []
        for view in views.indices {
            for i in 0..<12 {
                let a: Double = Double(i) * Double.pi / 6
                for j in -3...3 {
                    let b: Double = Double(j) * Double.pi / 6.5
                    let normal: RGB = RGB(cos(b) * cos(a), sin(b), cos(b) * sin(a))
                    let facing: Double = (normal * views[view]).sum()
                    if facing > 0.05 { result.append(Sample(normal: normal, view: view)) }
                }
            }
        }
        return result
    }()

    /// The unit direction at a yaw and a pitch, as the camera orbits.
    static func direction(yaw: Double, pitch: Double) -> RGB {
        RGB(cos(pitch) * sin(yaw), sin(pitch), cos(pitch) * cos(yaw))
    }

    // MARK: Colour measures (this file's own)

    /// Rec. 709 luminance of three channels, linear or encoded.
    static func luminance(_ c: RGB) -> Double {
        let red: Double = 0.2126 * c.x
        let green: Double = 0.7152 * c.y
        let blue: Double = 0.0722 * c.z
        return red + green + blue
    }

    /// The HSV saturation (max − min) ÷ max of the channels at or above 0; 0 for black.
    static func saturation(_ c: RGB) -> Double {
        let high: Double = max(c.x, c.y, c.z)
        guard high > 0 else { return 0 }
        let low: Double = max(min(c.x, c.y, c.z), 0)
        return (high - low) / high
    }

    /// The HSV hue in degrees, 0 ..< 360, with negative channels read as 0; nil for a grey or black colour.
    static func hueAngle(_ c: RGB) -> Double? {
        let r: Double = max(c.x, 0)
        let g: Double = max(c.y, 0)
        let b: Double = max(c.z, 0)
        let high: Double = max(r, g, b)
        let span: Double = high - min(r, g, b)
        guard span > 1e-9 else { return nil }
        var sector: Double
        if high == r {
            sector = (g - b) / span
            if sector < 0 { sector += 6 }
        } else if high == g {
            sector = (b - r) / span + 2
        } else {
            sector = (r - g) / span + 4
        }
        return sector * 60
    }

    /// The distance of two hue angles on the circle, 0 … 180 degrees.
    static func hueDistance(_ a: Double, _ b: Double) -> Double {
        let raw: Double = abs(a - b)
        return min(raw, 360 - raw)
    }

    /// The colour on screen: fitted, then encoded.
    static func shown(_ c: RGB) -> RGB { LitShading.encode(LitShading.fitted(c)) }

    /// Whether two colours have equal bits.
    static func sameBits(_ a: RGB, _ b: RGB) -> Bool {
        a.x.bitPattern == b.x.bitPattern && a.y.bitPattern == b.y.bitPattern && a.z.bitPattern == b.z.bitPattern
    }

    /// The largest channel difference of two colours.
    static func difference(_ a: RGB, _ b: RGB) -> Double {
        max(abs(a.x - b.x), abs(a.y - b.y), abs(a.z - b.z))
    }

    /// `value` with four decimals.
    static func format(_ value: Double) -> String { String(format: "%.4f", value) }

    // MARK: Twin calls and expected values

    /// The plain colour of a class at a sample; prism bodies at half height, beams at their end.
    static func plain(_ part: PartClass, _ sample: Sample, hue: Int, look: OrchardLook,
                      variety: OrchardVariety = .neutral) -> RGB {
        OrchardShading.colour(part, normal: sample.normal, toViewer: views[sample.view], look: look, variety: variety,
                              hue: hue, height: 0.5, beam: nil, s: 0, beat: 0)
    }

    /// The role colour of the contract, zero for a class without a highlight.
    static func expectedRole(_ part: PartClass, hue: Int) -> RGB {
        switch part {
        case .prismLit, .prismDark, .pointerTurn: return frosted
        case .pointerPinned: return steel
        case .lantern, .badge, .crystalRipe, .crystalDark: return HueWheel.z12.linear(step: Double(hue))
        case .warn: return warn
        case .ground, .foliage, .beam, .crownHeld, .crownBlaze, .backdrop: return .zero
        }
    }

    /// The hues a class is judged at: all twelve where the class reads the hue, else hue 0 only.
    static func hues(of part: PartClass) -> Range<Int> {
        switch part {
        case .lantern, .badge, .crystalRipe, .crystalDark: return 0..<12
        default: return 0..<1
        }
    }

    // MARK: Tests

    @Test func strengthZeroReturnsThePlainColour() throws {
        let look: OrchardLook = try OrchardLookTable.standard.look(tier: 0)
        var compared: Int = 0
        for part in PartClass.allCases {
            var mismatches: [String] = []
            for hue in 0..<12 {
                for sample in Self.samples where sample.view == 0 {
                    let plain: RGB = Self.plain(part, sample, hue: hue, look: look)
                    for strength in Self.offStrengths {
                        let lit: RGB = OrchardShading.highlighted(plain, part: part, hue: hue, look: look,
                                                                  strength: strength)
                        compared += 1
                        if !Self.sameBits(lit, plain) { mismatches.append("hue \(hue) strength \(strength)") }
                    }
                }
            }
            #expect(mismatches.isEmpty, "\(part): \(mismatches.prefix(3))")
        }
        #expect(compared == 15 * 12 * 41 * 7, "every class, hue, normal of the authored view and strength")
    }

    @Test func highlightRolesPerClass() throws {
        for tier in 0...3 {
            let look: OrchardLook = try OrchardLookTable.standard.look(tier: tier)
            for part in PartClass.allCases {
                for hue in 0..<12 {
                    let role: RGB = OrchardShading.highlightRole(part, hue: hue, look: look)
                    let expected: RGB = Self.expectedRole(part, hue: hue)
                    #expect(Self.difference(role, expected) <= Self.tolerance, "tier \(tier) \(part) hue \(hue)")
                }
            }
        }
    }

    @Test func riseAtDefaultGain() throws {
        #expect(Self.samples.count == 472, "the visible pairs of the plan's model")
        for tier in Self.filmTiers {
            let look: OrchardLook = try OrchardLookTable.standard.look(tier: tier)
            for part in Self.cappedClasses {
                // A body is blended over what is behind it, so its own rise counts at its opacity.
                let isBody: Bool = part == .prismLit || part == .prismDark
                let share: Double = isBody ? 0.5 : 1
                var leastMean: Double = Double.infinity
                var least: Double = Double.infinity
                var failures: [String] = []
                for hue in Self.hues(of: part) {
                    var sums: [Double] = [Double](repeating: 0, count: Self.views.count)
                    var counts: [Double] = [Double](repeating: 0, count: Self.views.count)
                    for sample in Self.samples {
                        let plain: RGB = Self.plain(part, sample, hue: hue, look: look)
                        let lit: RGB = OrchardShading.highlighted(plain, part: part, hue: hue, look: look,
                                                                  strength: Self.defaultGain)
                        let before: Double = Self.luminance(Self.shown(plain))
                        let after: Double = Self.luminance(Self.shown(lit))
                        let rise: Double = (after - before) * share
                        least = min(least, rise)
                        sums[sample.view] += rise
                        counts[sample.view] += 1
                    }
                    for view in Self.views.indices {
                        let mean: Double = sums[view] / counts[view]
                        leastMean = min(leastMean, mean)
                        if !(mean >= Self.visibleRise) { failures.append("hue \(hue) view \(view): \(mean)") }
                    }
                }
                #expect(failures.isEmpty, "tier \(tier) \(part): \(failures.prefix(4))")
                print("PROBE po-highlight rise tier \(tier) \(part) least-mean \(Self.format(leastMean)) "
                      + "least-sample \(Self.format(least))")
            }
        }
    }

    @Test func ripeCrystalExceptionsArePinned() throws {
        let look: OrchardLook = try OrchardLookTable.standard.look(tier: 0)
        for item in Self.ripeCases {
            let variety: OrchardVariety = try OrchardVariety(fruitGlow: item.fruitGlow, glassSheen: 1, beamPulse: 1)
            let label: String = "gain \(item.gain) fruit glow \(item.fruitGlow)"
            var misses: [Int] = [Int](repeating: 0, count: 12)
            var leasts: [String] = []
            for hue in 0..<12 {
                let role: RGB = Self.expectedRole(.crystalRipe, hue: hue)
                let pure: RGB = role / max(role.x, role.y, role.z)
                var least: Double = Double.infinity
                var farthest: Double = 0
                for sample in Self.samples {
                    let plain: RGB = Self.plain(.crystalRipe, sample, hue: hue, look: look, variety: variety)
                    let lit: RGB = OrchardShading.highlighted(plain, part: .crystalRipe, hue: hue, look: look,
                                                              strength: item.gain)
                    let sum: RGB = plain + role * item.gain
                    let isWhite: Bool = Self.luminance(sum) >= 1
                    farthest = max(farthest, Self.difference(lit, isWhite ? pure : sum))
                    let before: RGB = Self.shown(plain)
                    let after: RGB = Self.shown(lit)
                    let rise: Double = isWhite ? Self.saturation(after) - Self.saturation(before)
                        : Self.luminance(after) - Self.luminance(before)
                    least = min(least, rise)
                    if !(rise >= Self.visibleRise) { misses[hue] += 1 }
                }
                #expect(farthest <= Self.tolerance, "\(label) hue \(hue): the sum, or the pure role in place of white")
                if !Self.exceptionHues.contains(hue) {
                    #expect(misses[hue] == 0, "\(label) hue \(hue): \(misses[hue]) misses outside ruling O1")
                }
                leasts.append(Self.format(least))
            }
            #expect(misses == item.misses, "\(label): \(misses)")
            print("PROBE po-highlight ripe \(label) misses \(misses) least " + leasts.joined(separator: " "))
        }
    }

    @Test func badgeAlwaysRises() throws {
        let look: OrchardLook = try OrchardLookTable.standard.look(tier: 0)
        for item in Self.ripeCases {
            let variety: OrchardVariety = try OrchardVariety(fruitGlow: item.fruitGlow, glassSheen: 1, beamPulse: 1)
            let label: String = "gain \(item.gain) fruit glow \(item.fruitGlow)"
            var leasts: [String] = []
            for hue in 0..<12 {
                var least: Double = Double.infinity
                for sample in Self.samples {
                    let plain: RGB = Self.plain(.badge, sample, hue: hue, look: look, variety: variety)
                    let lit: RGB = OrchardShading.highlighted(plain, part: .badge, hue: hue, look: look,
                                                              strength: item.gain)
                    let rise: Double = Self.luminance(Self.shown(lit)) - Self.luminance(Self.shown(plain))
                    least = min(least, rise)
                }
                #expect(least >= Self.visibleRise, "\(label) hue \(hue): \(least)")
                leasts.append(Self.format(least))
            }
            print("PROBE po-highlight badge \(label) least " + leasts.joined(separator: " "))
        }
    }

    @Test func addedLightKeepsTheRoleHue() throws {
        let parts: [PartClass] = [.lantern, .badge, .crystalRipe, .crystalDark, .warn]
        for tier in Self.filmTiers {
            let look: OrchardLook = try OrchardLookTable.standard.look(tier: tier)
            for part in parts {
                for gain in [Self.defaultGain, Self.fullGain] {
                    var farthest: Double = 0
                    var worst: String = "-"
                    for hue in Self.hues(of: part) {
                        let role: RGB = Self.expectedRole(part, hue: hue)
                        try #require(Self.saturation(role) >= Self.greyRoleSaturation)
                        let roleHue: Double = try #require(Self.hueAngle(role))
                        for sample in Self.samples {
                            let plain: RGB = Self.plain(part, sample, hue: hue, look: look)
                            let lit: RGB = OrchardShading.highlighted(plain, part: part, hue: hue, look: look,
                                                                      strength: gain)
                            // Where the white rule applied the role replaces the colour, so that colour is judged.
                            let isWhite: Bool = part == .crystalRipe && Self.luminance(plain + role * gain) >= 1
                            let read: Double? = Self.hueAngle(isWhite ? lit : lit - plain)
                            var distance: Double = 180
                            if let read { distance = Self.hueDistance(read, roleHue) }
                            if distance > farthest {
                                farthest = distance
                                worst = "hue \(hue) view \(sample.view)"
                            }
                        }
                    }
                    if gain == Self.defaultGain {
                        #expect(farthest <= Self.hueLimit, "tier \(tier) \(part): \(farthest)° at \(worst)")
                    }
                    print("PROBE po-highlight hue tier \(tier) \(part) gain \(gain) farthest "
                          + "\(Self.format(farthest)) at \(worst)")
                }
            }
        }
    }

    /// The added light of a near-grey role is near grey. A prism body with a film is judged by its final colour: the cap
    /// scales the coloured film too, so the difference shows the film's complement and no tint (research D5, ruling of
    /// 2026-12-27). A sum's least ÷ greatest channel is never below the smaller ratio of its parts, and the cap scales
    /// all channels alike, so the final saturation is at most the larger of the plain colour's and the role's.
    @Test func greyRolesStayGrey() throws {
        let parts: [PartClass] = [.prismLit, .prismDark, .pointerTurn, .pointerPinned]
        for tier in Self.filmTiers {
            let look: OrchardLook = try OrchardLookTable.standard.look(tier: tier)
            for part in parts {
                let role: RGB = Self.expectedRole(part, hue: 0)
                #expect(Self.saturation(role) < Self.greyRoleSaturation, "\(part) has a near-grey role")
                let filmed: Bool = look.filmShare > 0 && (part == .prismLit || part == .prismDark)
                for gain in [Self.defaultGain, Self.fullGain] {
                    var greyest: Double = 0
                    var added: Double = Double.infinity
                    var excess: Double = -Double.infinity
                    for sample in Self.samples {
                        let plain: RGB = Self.plain(part, sample, hue: 0, look: look)
                        let lit: RGB = OrchardShading.highlighted(plain, part: part, hue: 0, look: look,
                                                                  strength: gain)
                        greyest = max(greyest, Self.saturation(lit - plain))
                        added = min(added, Self.luminance(lit - plain))
                        let most: Double = max(Self.saturation(plain), Self.saturation(role))
                        excess = max(excess, Self.saturation(lit) - most)
                    }
                    #expect(added > 0, "tier \(tier) \(part) gain \(gain) adds light")
                    #expect(excess <= Self.tolerance, "tier \(tier) \(part) gain \(gain): final colour \(excess)")
                    if !filmed {
                        #expect(greyest <= Self.greyAddedSaturation, "tier \(tier) \(part) gain \(gain): \(greyest)")
                    }
                    print("PROBE po-highlight grey tier \(tier) \(part) gain \(gain) saturation "
                          + Self.format(greyest))
                }
            }
        }
    }

    @Test func cappedClassesStayAtTheRaisedCap() throws {
        for tier in Self.filmTiers {
            let look: OrchardLook = try OrchardLookTable.standard.look(tier: tier)
            for part in Self.cappedClasses {
                var highest: Double = 0
                var farthest: Double = 0
                for hue in Self.hues(of: part) {
                    let role: RGB = Self.expectedRole(part, hue: hue)
                    // A strength above 1 counts as 1.
                    for (strength, gain) in [(0.5, 0.5), (1.0, 1.0), (3.0, 1.0)] {
                        for sample in Self.samples {
                            let plain: RGB = Self.plain(part, sample, hue: hue, look: look)
                            let lit: RGB = OrchardShading.highlighted(plain, part: part, hue: hue, look: look,
                                                                      strength: strength)
                            let sum: RGB = plain + role * gain
                            let level: Double = Self.luminance(sum)
                            let expected: RGB = level > Self.raisedCap ? sum * (Self.raisedCap / level) : sum
                            highest = max(highest, Self.luminance(lit))
                            farthest = max(farthest, Self.difference(lit, expected))
                        }
                    }
                }
                #expect(highest > 0 && highest <= Self.raisedCap + Self.tolerance, "tier \(tier) \(part): \(highest)")
                #expect(farthest <= Self.tolerance, "tier \(tier) \(part): \(farthest) from the rule")
            }
        }
    }
}
