// WavefrontWeaverHighlightTwinTests — feature R03-G18-06 T-R03G1806-033 (agent H) (US3; FR-R03G1806-007;
// SC-R03G1806-007, host part; research D7; contract
// specs/r03-g18-06-touch-and-spatial-interaction/contracts/interaction.md §Highlight). The highlight term of the CPU
// twin `WeaveShading.colour(…, highlight:)` over every `WeavePartClass`, the four sources, the four looks of
// `WeaveLookTable.standard` and fixed directions: 240 normals of a golden-angle sphere seen from five views (the
// authored view and four orbit views), of which the pairs with normal · view > 0.05 count. An oscillator is judged at
// the least, the neutral and the greatest gain of its chase. Checked:
// - zeroGainIsBitEqual: a gain of 0, a negative and a non-finite gain return the colour without the argument;
// - rolePerClass: the role colour of every class, written out here, and which classes a gain changes at all;
// - meanRisesPerRole: the encoded luminance, averaged over the directions of one view, rises by at least 0.05 at gain
//   0.5, and the mean at gain 1.0 is not below it. The lit and the dark ring are the exception: both gains reach the
//   raised cap everywhere, so both colours have the same linear luminance and slightly different tints, and the encoded
//   mean falls by up to 5e-6, a thousandth of a byte step. They may fall by 1e-5, no other role by anything. Single
//   directions of a woven ring that is already near white may fall; the least one is printed;
// - hueStaysWithinFifteenDegrees: the hue of the lit colour, for every role with an encoded saturation of 0.10 or more;
// - greyRolesStayGrey: the encoded saturation of the lit colour, at most 0.10 for every other role;
// - cappedClassesStayUnderTheRaisedCap: at most 0.40 in linear luminance, and equal to the rule written out here; the
//   woven ring, which has no cap, equals its own rule;
// - lookDigestIsUnchanged: the highlight adds no constant.
//
// Hue and saturation are read from the final colour on screen, as the spec says, not from the added light: a cap that
// takes effect scales the plain colour too, so the difference of two capped colours is no measure of a tint. No class
// of this game has a thin film, so the final colour needs no exception (checked on the real table before this was
// written: hue at most 5.6°, grey saturation at most 0.090). Luminance, saturation, hue and both rules are this file's
// own second method.
//
// The least mean rise of every role is printed as `PROBE ww-highlight rise …`. Fixed values and plain loops; no clock,
// no random source, no rendering.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource
@testable import WavefrontWeaverScene

/// The selection highlight of the CPU twin `WeaveShading` (R03-G18-06). Every member is deterministic.
@Suite("WavefrontWeaverHighlightTwin") struct WavefrontWeaverHighlightTwinTests {
    typealias RGB = SIMD3<Double>

    /// One way a lit class is drawn: its class, its source and the gain of its own animation.
    struct LitCase {
        let part: WeavePartClass
        let source: Int
        let gain: Double
        /// "ringLit", or "oscillator 2 gain 0.70" for a class that reads its source.
        let label: String
    }

    /// One visible pair of the sample: a unit normal and the index of its view in ``views``.
    struct Sample {
        let normal: RGB
        let view: Int
    }

    // MARK: Constants (SC-R03G1806-007, research D7)

    /// The default gain and the gain with increased contrast.
    static let defaultGain: Double = 0.5
    static let fullGain: Double = 1.0
    /// The least mean rise of the encoded luminance.
    static let visibleRise: Double = 0.05
    /// The classes that both gains bring to the raised cap in every direction, and the most their mean may fall between
    /// the gains (file header).
    static let equalClasses: [WeavePartClass] = [.ringLit, .ringDark]
    static let equalFall: Double = 1e-5
    /// The encoded saturation from which a role has a hue; also the most a grey role may show.
    static let greySaturation: Double = 0.10
    /// The largest hue distance from the role, degrees.
    static let hueLimit: Double = 15
    /// The luminance cap of a lit capped class, and the rounding tolerance of comparisons.
    static let raisedCap: Double = 0.40
    static let tolerance: Double = 1e-12
    /// The gains that highlight nothing.
    static let offGains: [Double] = [0, -0.0, -0.5, -1, Double.nan, Double.infinity, -Double.infinity]
    /// The number of sources a level may have.
    static let sourceCount: Int = 4
    /// The role colours that are no hue: rings, quiet frames and locked hands, free hands.
    static let pearl: RGB = RGB(0.98, 0.94, 0.82)
    static let steel: RGB = RGB(0.78, 0.80, 0.85)
    static let frosted: RGB = RGB(0.90, 0.92, 0.95)
    /// The warning red, and the shares of the burning frame, the ball and the block towards their colour.
    static let red: RGB = RGB(1.0, 0.20, 0.15)
    static let warnShare: Double = 0.8
    static let ballShare: Double = 0.5
    static let blockShare: Double = 0.2
    /// The wheel steps of sources 0 … 3.
    static let hueSteps: [Int] = [6, 9, 3, 1]
    /// The classes with a role, in raw-value order; every other class is never lit.
    static let litClasses: [WeavePartClass] = [
        .ringLit, .ringBlaze, .ringDark, .frameQuiet, .frameBurning, .bodyBall, .bodyBlock, .oscillator, .handTurn,
        .handLocked,
    ]

    // MARK: Samples

    /// The authored view (yaw 0.6, pitch 0.35), then four orbit views at the pitch limits and between them.
    static let views: [RGB] = [
        direction(yaw: 0.6, pitch: 0.35), direction(yaw: 0, pitch: -1.2), direction(yaw: 2.2, pitch: 0),
        direction(yaw: -1.5, pitch: 0.8), direction(yaw: 3.6, pitch: 1.2),
    ]

    /// The visible pairs of 240 normals, spread evenly over the sphere by the golden angle, and the five views.
    static let samples: [Sample] = {
        let count: Int = 240
        let golden: Double = Double.pi * (3 - 5.0.squareRoot())
        var result: [Sample] = []
        for view in views.indices {
            for i in 0..<count {
                let y: Double = 1 - 2 * (Double(i) + 0.5) / Double(count)
                let ring: Double = (1 - y * y).squareRoot()
                let angle: Double = Double(i) * golden
                let normal: RGB = RGB(ring * cos(angle), y, ring * sin(angle))
                let facing: Double = (normal * views[view]).sum()
                if facing > 0.05 { result.append(Sample(normal: normal, view: view)) }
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

    /// The HSV saturation (max − min) ÷ max; 0 for black.
    static func saturation(_ c: RGB) -> Double {
        let high: Double = max(c.x, c.y, c.z)
        guard high > 0 else { return 0 }
        return (high - min(c.x, c.y, c.z)) / high
    }

    /// The HSV hue in degrees, 0 ..< 360; nil for a grey or black colour.
    static func hueAngle(_ c: RGB) -> Double? {
        let high: Double = max(c.x, c.y, c.z)
        let span: Double = high - min(c.x, c.y, c.z)
        guard span > 1e-9 else { return nil }
        var sector: Double
        if high == c.x {
            sector = (c.y - c.z) / span
            if sector < 0 { sector += 6 }
        } else if high == c.y {
            sector = (c.z - c.x) / span + 2
        } else {
            sector = (c.x - c.y) / span + 4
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

    /// The four looks of the standard table, tier 0 first.
    static func looks() throws -> [WeaveLook] {
        var result: [WeaveLook] = []
        for tier in 0...3 { result.append(try WeaveLookTable.standard.look(tier: tier)) }
        return result
    }

    /// Whether the role of a class depends on the source.
    static func readsSource(_ part: WeavePartClass) -> Bool {
        part == .bodyBall || part == .bodyBlock || part == .oscillator
    }

    /// Every way the lit classes are drawn with `look`.
    static func litCases(_ look: WeaveLook) -> [LitCase] {
        var result: [LitCase] = []
        for part in litClasses {
            let sources: Range<Int> = readsSource(part) ? 0..<sourceCount : 0..<1
            var gains: [Double] = [1]
            if part == .oscillator { gains = [1 - look.chaseAmplitude, 1, 1 + look.chaseAmplitude] }
            for source in sources {
                for gain in gains {
                    var label: String = "\(part)"
                    if readsSource(part) { label += " \(source)" }
                    if part == .oscillator { label += " gain " + String(format: "%.2f", gain) }
                    result.append(LitCase(part: part, source: source, gain: gain, label: label))
                }
            }
        }
        return result
    }

    /// The twin's colour of `item` at `sample`, lit with the gain `highlight`.
    static func lit(_ item: LitCase, _ sample: Sample, look: WeaveLook, highlight: Double) -> RGB {
        WeaveShading.colour(item.part, normal: sample.normal, toViewer: views[sample.view], look: look,
                            variety: .neutral, source: item.source, v: 0, gain: item.gain, highlight: highlight)
    }

    /// The twin's colour of `item` at `sample` without the argument: the R03-G18-05 call.
    static func plain(_ item: LitCase, _ sample: Sample, look: WeaveLook) -> RGB {
        WeaveShading.colour(item.part, normal: sample.normal, toViewer: views[sample.view], look: look,
                            variety: .neutral, source: item.source, v: 0, gain: item.gain)
    }

    /// `white` moved by `share` towards `colour`.
    static func mixed(_ white: RGB, _ colour: RGB, share: Double) -> RGB {
        white * (1 - share) + colour * share
    }

    /// The role colour of research D7; zero for a class that is never lit.
    static func expectedRole(_ part: WeavePartClass, source: Int) -> RGB {
        let hue: RGB = HueWheel.z12.linear(step: Double(hueSteps[source]))
        switch part {
        case .ringLit, .ringBlaze, .ringDark: return pearl
        case .frameQuiet, .handLocked: return steel
        case .frameBurning: return mixed(steel, red, share: warnShare)
        case .handTurn: return frosted
        case .oscillator: return hue
        case .bodyBall: return mixed(frosted, hue, share: ballShare)
        case .bodyBlock: return mixed(steel, hue, share: blockShare)
        case .bed, .rock, .shell, .nodeBead, .nodeFault, .backdrop: return .zero
        }
    }

    /// Whether the role of `item` has a hue to compare: an encoded saturation of at least 0.10.
    static func hasHue(_ item: LitCase) -> Bool {
        saturation(LitShading.encode(expectedRole(item.part, source: item.source))) >= greySaturation
    }

    /// The mean rise of the encoded luminance per view, and the least rise of a single direction.
    static func rises(_ item: LitCase, look: WeaveLook, gain: Double) -> (means: [Double], least: Double) {
        var sums: [Double] = [Double](repeating: 0, count: views.count)
        var counts: [Double] = [Double](repeating: 0, count: views.count)
        var least: Double = Double.infinity
        for sample in samples {
            let before: Double = luminance(shown(plain(item, sample, look: look)))
            let after: Double = luminance(shown(lit(item, sample, look: look, highlight: gain)))
            least = min(least, after - before)
            sums[sample.view] += after - before
            counts[sample.view] += 1
        }
        var means: [Double] = []
        for view in views.indices { means.append(sums[view] / counts[view]) }
        return (means, least)
    }

    /// Fails the test when the fixed directions are not the ones the file header names.
    static func requireSamples() throws {
        var counts: [Int] = [Int](repeating: 0, count: views.count)
        for sample in samples { counts[sample.view] += 1 }
        for view in views.indices {
            try #require(counts[view] > 100 && counts[view] < 120, "view \(view) sees \(counts[view]) normals")
        }
    }

    // MARK: Tests

    @Test func zeroGainIsBitEqual() throws {
        try Self.requireSamples()
        var compared: Int = 0
        for look in try Self.looks() {
            for part in WeavePartClass.allCases {
                var mismatches: [String] = []
                for source in 0..<Self.sourceCount {
                    // The shell reads v and three classes read the gain, so both are off their neutral value.
                    for sample in Self.samples where sample.view == 0 {
                        let toViewer: RGB = Self.views[sample.view]
                        let plain: RGB = WeaveShading.colour(part, normal: sample.normal, toViewer: toViewer,
                                                             look: look, variety: .neutral, source: source, v: 0.4,
                                                             gain: 1.1)
                        for gain in Self.offGains {
                            let lit: RGB = WeaveShading.colour(part, normal: sample.normal, toViewer: toViewer,
                                                               look: look, variety: .neutral, source: source, v: 0.4,
                                                               gain: 1.1, highlight: gain)
                            compared += 1
                            if !Self.sameBits(lit, plain) { mismatches.append("source \(source) gain \(gain)") }
                        }
                    }
                }
                #expect(mismatches.isEmpty, "tier \(look.tier) \(part): \(mismatches.prefix(3))")
            }
        }
        var seen: Int = 0
        for sample in Self.samples where sample.view == 0 { seen += 1 }
        #expect(compared == 4 * 16 * 4 * 7 * seen, "every look, class, source and gain")
    }

    @Test func meanRisesPerRole() throws {
        try Self.requireSamples()
        for look in try Self.looks() {
            for item in Self.litCases(look) {
                let label: String = "tier \(look.tier) \(item.label)"
                let half: (means: [Double], least: Double) = Self.rises(item, look: look, gain: Self.defaultGain)
                let full: (means: [Double], least: Double) = Self.rises(item, look: look, gain: Self.fullGain)
                let fall: Double = Self.equalClasses.contains(item.part) ? Self.equalFall : 0
                for view in Self.views.indices {
                    #expect(half.means[view] >= Self.visibleRise, "\(label) view \(view): \(half.means[view])")
                    #expect(full.means[view] >= half.means[view] - fall,
                            "\(label) view \(view): \(full.means[view]) at 1.0, \(half.means[view]) at 0.5")
                }
                let leastHalf: Double = half.means.min() ?? -1
                let leastFull: Double = full.means.min() ?? -1
                print("PROBE ww-highlight rise \(label) mean \(Self.format(leastHalf)) full "
                      + "\(Self.format(leastFull)) least-direction \(Self.format(half.least))")
            }
        }
    }

    @Test func hueStaysWithinFifteenDegrees() throws {
        try Self.requireSamples()
        for look in try Self.looks() {
            var judged: Set<String> = []
            for item in Self.litCases(look) where Self.hasHue(item) {
                judged.insert("\(item.part) \(item.source)")
                let role: RGB = LitShading.encode(Self.expectedRole(item.part, source: item.source))
                let roleHue: Double = try #require(Self.hueAngle(role))
                for gain in [Self.defaultGain, Self.fullGain] {
                    var farthest: Double = 0
                    for sample in Self.samples {
                        let colour: RGB = Self.shown(Self.lit(item, sample, look: look, highlight: gain))
                        // A colour without a hue has lost the role's.
                        var distance: Double = 180
                        if let read = Self.hueAngle(colour) { distance = Self.hueDistance(read, roleHue) }
                        farthest = max(farthest, distance)
                    }
                    let label: String = "tier \(look.tier) \(item.label) highlight \(gain)"
                    #expect(farthest <= Self.hueLimit, "\(label): \(farthest)° from the role")
                    print("PROBE ww-highlight hue \(label) farthest \(Self.format(farthest))")
                }
            }
            // The burning frame, the four oscillators, the four balls and the block of source 0.
            let wanted: Set<String> = [
                "frameBurning 0", "oscillator 0", "oscillator 1", "oscillator 2", "oscillator 3", "bodyBall 0",
                "bodyBall 1", "bodyBall 2", "bodyBall 3", "bodyBlock 0",
            ]
            #expect(judged == wanted, "tier \(look.tier): the roles with a hue are \(judged.sorted())")
        }
    }

    @Test func greyRolesStayGrey() throws {
        try Self.requireSamples()
        for look in try Self.looks() {
            var judged: Set<String> = []
            for item in Self.litCases(look) where !Self.hasHue(item) {
                judged.insert("\(item.part) \(item.source)")
                for gain in [Self.defaultGain, Self.fullGain] {
                    var greatest: Double = 0
                    for sample in Self.samples {
                        let colour: RGB = Self.shown(Self.lit(item, sample, look: look, highlight: gain))
                        greatest = max(greatest, Self.saturation(colour))
                    }
                    let label: String = "tier \(look.tier) \(item.label) highlight \(gain)"
                    #expect(greatest <= Self.greySaturation, "\(label): saturation \(greatest)")
                    print("PROBE ww-highlight grey \(label) saturation \(Self.format(greatest))")
                }
            }
            // Both hands, the quiet frame, the rings and the blocks of sources 1 … 3 (SC-007).
            let wanted: Set<String> = [
                "ringLit 0", "ringBlaze 0", "ringDark 0", "frameQuiet 0", "handTurn 0", "handLocked 0", "bodyBlock 1",
                "bodyBlock 2", "bodyBlock 3",
            ]
            #expect(judged == wanted, "tier \(look.tier): the grey roles are \(judged.sorted())")
        }
    }

    @Test func cappedClassesStayUnderTheRaisedCap() throws {
        try Self.requireSamples()
        // A gain above 1 counts as 1.
        let gains: [(given: Double, counted: Double)] = [(0.5, 0.5), (1.0, 1.0), (3.0, 1.0)]
        for look in try Self.looks() {
            for item in Self.litCases(look) {
                let role: RGB = Self.expectedRole(item.part, source: item.source)
                let label: String = "tier \(look.tier) \(item.label)"
                var highest: Double = 0
                var farthest: Double = 0
                var limited: Int = 0
                for gain in gains {
                    for sample in Self.samples {
                        let sum: RGB = Self.plain(item, sample, look: look) + role * gain.counted
                        let level: Double = Self.luminance(sum)
                        var expected: RGB = sum
                        if item.part == .ringBlaze {
                            // No cap: a colour the fit would draw white becomes the role at full strength.
                            if level >= 1 {
                                expected = role / max(role.x, role.y, role.z)
                                limited += 1
                            }
                        } else if level > Self.raisedCap {
                            expected = sum * (Self.raisedCap / level)
                            limited += 1
                        }
                        let colour: RGB = Self.lit(item, sample, look: look, highlight: gain.given)
                        highest = max(highest, Self.luminance(colour))
                        farthest = max(farthest, Self.difference(colour, expected))
                    }
                }
                #expect(farthest <= Self.tolerance, "\(label): \(farthest) from the rule")
                #expect(limited > 0, "\(label): the limit takes effect somewhere")
                if item.part != .ringBlaze {
                    #expect(highest <= Self.raisedCap + Self.tolerance, "\(label): luminance \(highest)")
                }
            }
        }
    }

    @Test func rolePerClass() throws {
        try Self.requireSamples()
        for look in try Self.looks() {
            for part in WeavePartClass.allCases {
                let isLit: Bool = Self.litClasses.contains(part)
                for source in 0..<Self.sourceCount {
                    let label: String = "tier \(look.tier) \(part) source \(source)"
                    let role: RGB = WeaveShading.highlightRole(part, look: look, source: source)
                    let expected: RGB = Self.expectedRole(part, source: source)
                    #expect(Self.difference(role, expected) <= Self.tolerance, "\(label): \(role), not \(expected)")
                    #expect((role != .zero) == isLit, "\(label): a role exactly for a lit class")
                    // A full gain changes every direction of a lit class and none of another one.
                    let item: LitCase = LitCase(part: part, source: source, gain: 1, label: label)
                    var changed: Int = 0
                    var seen: Int = 0
                    for sample in Self.samples where sample.view == 0 {
                        let plain: RGB = Self.plain(item, sample, look: look)
                        let lit: RGB = Self.lit(item, sample, look: look, highlight: Self.fullGain)
                        seen += 1
                        if !Self.sameBits(lit, plain) { changed += 1 }
                    }
                    #expect(changed == (isLit ? seen : 0), "\(label): \(changed) of \(seen) directions change")
                }
            }
        }
    }

    @Test func lookDigestIsUnchanged() {
        let digest: String = WeaveLookTable.standard.digest
        print("PROBE ww-highlight look-digest \(digest)")
        #expect(digest == WavefrontWeaverLookTests.pinnedLookDigest, "the look digest of R03-G18-05")
        #expect(WeaveShading.constants.count == 21, "the highlight adds no constant to the encoding")
    }
}
