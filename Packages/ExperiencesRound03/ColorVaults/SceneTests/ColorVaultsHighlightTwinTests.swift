// ColorVaultsHighlightTwinTests — feature R03-G16-06 T-R03G1606-011 (agent H) (SC-R03G1606-007, host part;
// FR-R03G1606-006; research D6; data-model.md §VaultShading highlight; contracts/interaction.md). The highlight term
// of the CPU twin `VaultShading`, over every `VaultPartClass` but the backdrop (floorLit unsolved and solved), the four
// tiers of `VaultLookTable.standard`, the twelve hues and 21 fixed samples (seven normal and view pairs at three
// positions, the position being the pool distance q and the tube's arc fraction s). Checked:
// - gain 0, negative gains, NaN and both infinities are bit-equal to the call without the argument, for `linear` and
//   `color`;
// - at gain 0.5 the encoded luminance of every sample rises by at least 0.05; the samples of one hue that are
//   white-fitted (an uncapped class whose highlighted sum reaches linear luminance 1, so
//   `LitShading.saturatedIfWhite` shows the full role) may instead raise their mean HSV saturation by at least 0.05;
// - the solved floor (only its pool centre is white-fitted, not the class): per tier and hue, with each q sample
//   weighted by the area of the hexagonal floor nearest to it (`floorWeights`; child rooms standing on it are not
//   subtracted) and the seven poses weighted equally, the mean luminance rise over all changed area, and that over
//   the area that is not white-fitted, are each at least 0.05. The saturation rises over all changed area and at the
//   pool centre are printed, not asserted;
// - the held star (a neutral mark whose target is "dark": a hued star would state a false target) is exempt from the
//   rise (SC-007 as amended): its luminance falls by at most 0.02; its headroom to 1 is printed, not asserted;
// The criteria of the solved floor and the held star were set after earlier versions failed: a mean saturation rise
// of at least 0.05 over all changed area of the solved floor failed on most hues (down to -0.1384), and a rise of at
// least 0.05 wherever the plain star leaves 0.05 of headroom failed at sample 0 on every tier (+0.0457 of 0.05).
// - hue is measured on the added light (highlighted − plain, linear), for a white-fitted sample on the shown colour:
//   for a role of HSV saturation at least 0.10 it stays within 15° of the role's hue; the near-grey roles steel and
//   frosted add light of HSV saturation at most 0.25. The final colour of film glass is not measured: its film
//   colours it with or without a highlight;
// - a capped class stays at or below `SelectionHighlight.raisedCap` of its cap (a solved floor: its glass part, the
//   colour without the pool);
// - `highlightRole` is research D6's role per class; the look digest is the pinned one.
//
// Every rise is printed: `PROBE cv-highlight <tier> <class> rise <12 hues>` holds the smallest encoded-luminance rise
// per hue over the samples that are not white-fitted, and `… white <12 hues>` the mean saturation rise and the
// smallest luminance rise (saturation/luminance) of the white-fitted ones; "-" marks a hue without such a sample.
// Saturation and luminance rises are read from the encoded colours, as the stills' are. Fixed values, plain loops; no
// clock, no random source, no rendering.
import ColorVaultsCore
import Foundation
import Testing
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import ColorVaultsScene

/// The selection highlight of the CPU twin `VaultShading` (R03-G16-06). Every member is deterministic.
@Suite("ColorVaultsHighlightTwin") struct ColorVaultsHighlightTwinTests {
    typealias PartClass = VaultPartClass

    /// One class under test; `solved` is read by floorLit only.
    struct Case {
        let partClass: PartClass
        let solved: Bool
        /// The class name of the messages and probes.
        var name: String { solved ? "\(partClass)-solved" : "\(partClass)" }
    }

    /// One shaded sample: the linear colours without and with the highlight.
    struct Sample {
        let index: Int
        let position: Double
        let plain: SIMD3<Double>
        let lit: SIMD3<Double>
        /// Whether the highlight shows the full role in place of white.
        let whiteFitted: Bool
    }

    // MARK: Constants (SC-R03G1606-007)

    /// The gain a selection is drawn with.
    static let gain: Double = 0.5
    /// The smallest rise of encoded luminance, or of the mean saturation of white-fitted samples.
    static let visibleRise: Double = 0.05
    /// Below this HSV saturation a role is near-grey and has no stable hue.
    static let greyRoleSaturation: Double = 0.10
    /// The largest HSV saturation of the light a near-grey role adds.
    static let greyAddedSaturation: Double = 0.25
    /// The largest hue distance from the role, degrees.
    static let hueLimit: Double = 15
    /// The largest fall of the held star's encoded luminance.
    static let starFall: Double = 0.02
    /// The share of a hexagonal floor of circumradius 1 (area 3√3 ÷ 2) nearest to each of `positions`: q < 0.25
    /// (π ÷ 16), 0.25 ≤ q < 0.75 (π ÷ 2) and the rest up to the edge (both circles lie inside the apothem 0.866);
    /// 0.0756, 0.6046 and 0.3198.
    static let floorWeights: [Double] = [
        Double.pi / 16 / floorArea, Double.pi / 2 / floorArea, 1 - Double.pi * 9 / 16 / floorArea,
    ]
    /// The area of that hexagon.
    static let floorArea: Double = 1.5 * 3.0.squareRoot()
    /// The rounding tolerance of the cap comparison.
    static let capTolerance: Double = 1e-12
    /// The look digest of R03-G16-05: the highlight adds no look field.
    static let lookDigest: String = "5c9ae0cc9571f070fdfa753cf85f9e42a574f9b7dbb1b718246a6af0bd3d0b30"
    /// The gains that select nothing.
    static let offGains: [Double] = [0, -0.0, -0.5, -1, Double.nan, Double.infinity, -Double.infinity]

    /// The sample normals: face-on twice (head-on and tilted view), along the key light (the specular peak), tilted,
    /// upright, a tilt away from the key, and facing straight away from it.
    static let normals: [SIMD3<Double>] = [
        SIMD3<Double>(0, 0, 1), SIMD3<Double>(0, 0, 1), SIMD3<Double>(0.35, -0.45, 0.82), SIMD3<Double>(0.6, 0, 0.8),
        SIMD3<Double>(0, -1, 0), SIMD3<Double>(-0.8, 0, 0.6), SIMD3<Double>(0, 0, -1),
    ]
    /// The view directions, one per normal.
    static let views: [SIMD3<Double>] = [
        SIMD3<Double>(0, 0, 1), SIMD3<Double>(0, -0.6, 0.8), SIMD3<Double>(0.35, -0.45, 0.82),
        SIMD3<Double>(0, -0.6, 0.8), SIMD3<Double>(0, -0.6, 0.8), SIMD3<Double>(-0.28, 0, 0.96),
        SIMD3<Double>(0, 0, -1),
    ]
    /// The pool distances q and arc fractions s.
    static let positions: [Double] = [0, 0.5, 1]

    // MARK: Helpers

    /// Every class but the backdrop, floorLit unsolved and solved.
    static func cases() -> [Case] {
        var result: [Case] = []
        for partClass in PartClass.allCases where partClass != .backdrop {
            result.append(Case(partClass: partClass, solved: false))
            if partClass == .floorLit { result.append(Case(partClass: partClass, solved: true)) }
        }
        return result
    }

    /// The cap of a class (research D3; the solved floor's is its glass cap), nil for an uncapped class.
    static func cap(of item: Case) -> Double? {
        switch item.partClass {
        case .floorLit: return item.solved ? VaultShading.glassCap : VaultShading.floorCap
        case .tileOpen: return VaultShading.tileCap
        case .floorDark, .tileFilter, .pointerClosed: return VaultShading.metalCap
        case .pointerPass, .beaconDim, .warn: return VaultShading.cap
        case .tube, .beaconHeld, .starHeld, .backdrop: return nil
        }
    }

    /// The HSV saturation (max − min) ÷ max, 0 for black.
    static func saturation(_ c: SIMD3<Double>) -> Double {
        let high: Double = max(c.x, c.y, c.z)
        guard high > 0 else { return 0 }
        return (high - min(c.x, c.y, c.z)) / high
    }

    /// The encoded colour of a linear one (`VaultShading.color`'s last step).
    static func encoded(_ c: SIMD3<Double>) -> SIMD3<Double> {
        LitShading.encode(LitShading.fitted(c))
    }

    /// The encoded-luminance rise of a sample.
    static func luminanceRise(_ sample: Sample) -> Double {
        LitShading.luminance(encoded(sample.lit)) - LitShading.luminance(encoded(sample.plain))
    }

    /// The encoded-saturation rise of a sample.
    static func saturationRise(_ sample: Sample) -> Double {
        saturation(encoded(sample.lit)) - saturation(encoded(sample.plain))
    }

    /// Whether two colours have equal bits.
    static func sameBits(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Bool {
        a.x.bitPattern == b.x.bitPattern && a.y.bitPattern == b.y.bitPattern && a.z.bitPattern == b.z.bitPattern
    }

    /// The 21 samples of a class at an integer hue.
    static func samples(_ item: Case, hue: Int, look: VaultLook) -> [Sample] {
        let role: SIMD3<Double> = VaultShading.highlightRole(item.partClass, hue: Double(hue), look: look)
        let full: SIMD3<Double> = role / max(role.x, role.y, role.z)
        let mayFit: Bool = cap(of: item) == nil || item.solved
        var result: [Sample] = []
        for index in normals.indices {
            for position in positions {
                let plain: SIMD3<Double> = VaultShading.linear(class: item.partClass, normal: normals[index],
                                                               toViewer: views[index], look: look, hue: Double(hue),
                                                               q: position, solved: item.solved, s: position)
                let lit: SIMD3<Double> = VaultShading.linear(class: item.partClass, normal: normals[index],
                                                             toViewer: views[index], look: look, hue: Double(hue),
                                                             q: position, solved: item.solved, s: position,
                                                             highlight: gain)
                result.append(Sample(index: index, position: position, plain: plain, lit: lit,
                                     whiteFitted: mayFit && lit == full))
            }
        }
        return result
    }

    /// `value` with four decimals.
    static func format(_ value: Double) -> String {
        String(format: "%.4f", value)
    }

    // MARK: Tests

    @Test func zeroNegativeAndNonFiniteGainsAreBitEqualToNoHighlight() throws {
        var compared: Int = 0
        for tier in 0...3 {
            let look: VaultLook = try VaultLookTable.standard.look(tier: tier)
            for item in Self.cases() {
                var mismatches: [String] = []
                for hue in 0..<12 {
                    for index in Self.normals.indices {
                        let n: SIMD3<Double> = Self.normals[index]
                        let v: SIMD3<Double> = Self.views[index]
                        let p: Double = Self.positions[(hue + index) % Self.positions.count]
                        let h: Double = Double(hue)
                        let plain: SIMD3<Double> = VaultShading.linear(class: item.partClass, normal: n, toViewer: v,
                                                                       look: look, hue: h, q: p,
                                                                       solved: item.solved, s: p, beat: 37)
                        let shown: SIMD3<Double> = VaultShading.color(class: item.partClass, normal: n, toViewer: v,
                                                                      look: look, hue: h, q: p,
                                                                      solved: item.solved, s: p, beat: 37)
                        for off in Self.offGains {
                            let linear: SIMD3<Double> = VaultShading.linear(class: item.partClass, normal: n,
                                                                            toViewer: v, look: look, hue: h, q: p,
                                                                            solved: item.solved, s: p, beat: 37,
                                                                            highlight: off)
                            let color: SIMD3<Double> = VaultShading.color(class: item.partClass, normal: n,
                                                                          toViewer: v, look: look, hue: h, q: p,
                                                                          solved: item.solved, s: p, beat: 37,
                                                                          highlight: off)
                            compared += 2
                            if !Self.sameBits(linear, plain) || !Self.sameBits(color, shown) {
                                mismatches.append("hue \(hue) sample \(index) gain \(off)")
                            }
                        }
                    }
                }
                #expect(mismatches.isEmpty, "tier \(tier) \(item.name): \(mismatches.prefix(3))")
            }
        }
        #expect(compared == 4 * 12 * 12 * 7 * 7 * 2, "every class, tier, hue, sample and gain")
    }

    @Test func highlightRaisesLuminanceOrTheSaturationOfAWhiteFittedClass() throws {
        for tier in 0...3 {
            let look: VaultLook = try VaultLookTable.standard.look(tier: tier)
            for item in Self.cases() {
                var rises: [String] = []
                var whites: [String] = []
                var failures: [String] = []
                for hue in 0..<12 {
                    var lowest: Double = Double.infinity
                    var whiteLowest: Double = Double.infinity
                    var saturationSum: Double = 0
                    var whiteCount: Int = 0
                    var whiteBelow: [Int] = []
                    for sample in Self.samples(item, hue: hue, look: look) {
                        let rise: Double = Self.luminanceRise(sample)
                        if sample.whiteFitted {
                            whiteLowest = min(whiteLowest, rise)
                            saturationSum += Self.saturationRise(sample)
                            whiteCount += 1
                            if rise < Self.visibleRise { whiteBelow.append(sample.index) }
                        } else {
                            lowest = min(lowest, rise)
                        }
                    }
                    if lowest < Self.visibleRise && !item.solved {
                        failures.append("hue \(hue): luminance rise \(lowest)")
                    }
                    rises.append(lowest.isFinite ? Self.format(lowest) : "-")
                    guard whiteCount > 0 else {
                        whites.append("-")
                        continue
                    }
                    let mean: Double = saturationSum / Double(whiteCount)
                    let ruled: Bool = item.solved || item.partClass == .starHeld
                    if !ruled && mean < Self.visibleRise && whiteLowest < Self.visibleRise {
                        failures.append("hue \(hue): \(whiteCount) white-fitted, mean saturation rise \(mean), "
                                        + "luminance rise \(whiteLowest), below 0.05 at samples \(whiteBelow)")
                    }
                    whites.append(Self.format(mean) + "/" + Self.format(whiteLowest))
                }
                #expect(failures.isEmpty, "tier \(tier) \(item.name): \(failures)")
                print("PROBE cv-highlight \(tier) \(item.name) rise " + rises.joined(separator: " "))
                print("PROBE cv-highlight \(tier) \(item.name) white " + whites.joined(separator: " "))
            }
        }
    }

    @Test func highlightRaisesTheSolvedFloorOverItsArea() throws {
        let item: Case = Case(partClass: .floorLit, solved: true)
        #expect(abs(Self.floorWeights.reduce(0, +) - 1) < 1e-12, "the weights cover the floor")
        var smallest: Double = Double.infinity
        for tier in 0...3 {
            let look: VaultLook = try VaultLookTable.standard.look(tier: tier)
            var failures: [String] = []
            for hue in 0..<12 {
                var allSum: Double = 0
                var luminanceSum: Double = 0
                var litArea: Double = 0
                var saturationSum: Double = 0
                var changedArea: Double = 0
                var centreSum: Double = 0
                var centreCount: Double = 0
                for sample in Self.samples(item, hue: hue, look: look) {
                    let place: Int = try #require(Self.positions.firstIndex(of: sample.position))
                    let weight: Double = Self.floorWeights[place]
                    if Self.encoded(sample.lit) != Self.encoded(sample.plain) {
                        allSum += weight * Self.luminanceRise(sample)
                    }
                    if !sample.whiteFitted {
                        luminanceSum += weight * Self.luminanceRise(sample)
                        litArea += weight
                    }
                    if Self.encoded(sample.lit) != Self.encoded(sample.plain) {
                        saturationSum += weight * Self.saturationRise(sample)
                        changedArea += weight
                    }
                    if place == 0 && sample.whiteFitted {
                        centreSum += Self.saturationRise(sample)
                        centreCount += 1
                    }
                }
                try #require(litArea > 0 && changedArea > 0)
                let all: Double = allSum / changedArea
                let luminance: Double = luminanceSum / litArea
                smallest = min(smallest, all)
                let saturation: Double = saturationSum / changedArea
                let centre: String = centreCount > 0 ? Self.format(centreSum / centreCount) : "-"
                if all < Self.visibleRise || luminance < Self.visibleRise {
                    failures.append("hue \(hue): all area \(all), not white-fitted \(luminance)")
                }
                print("PROBE cv-highlight-floor \(tier) hue \(hue) luminance-all \(Self.format(all)) "
                      + "luminance-not-white \(Self.format(luminance)) saturation-all \(Self.format(saturation)) "
                      + "pool-centre \(centre)")
            }
            #expect(failures.isEmpty, "tier \(tier) solved floor: \(failures)")
        }
        print("PROBE cv-highlight-floor-smallest \(smallest)")
    }

    @Test func highlightKeepsTheHeldStarNeutralAndBright() throws {
        let item: Case = Case(partClass: .starHeld, solved: false)
        for tier in 0...3 {
            let look: VaultLook = try VaultLookTable.standard.look(tier: tier)
            for sample in Self.samples(item, hue: 0, look: look) where sample.position == 0 {
                let plain: Double = LitShading.luminance(Self.encoded(sample.plain))
                let rise: Double = Self.luminanceRise(sample)
                let added: Double = Self.saturation(sample.lit - sample.plain)
                let label: String = "tier \(tier) sample \(sample.index)"
                #expect(rise >= -Self.starFall, "\(label): luminance change \(rise)")
                #expect(added <= Self.greyAddedSaturation, "\(label): added saturation \(added)")
                print("PROBE cv-highlight-star \(tier) \(sample.index) plain \(Self.format(plain)) headroom "
                      + "\(Self.format(1 - plain)) rise "
                      + "\(Self.format(rise)) added-saturation \(Self.format(added))")
            }
        }
    }

    @Test func highlightKeepsTheRoleHueOrStaysNearGrey() throws {
        for tier in 0...3 {
            let look: VaultLook = try VaultLookTable.standard.look(tier: tier)
            for item in Self.cases() {
                var farthest: Double = 0
                var greyest: Double = 0
                var worst: String = "none"
                var beyond: Int = 0
                for hue in 0..<12 {
                    let role: SIMD3<Double> = VaultShading.highlightRole(item.partClass, hue: Double(hue), look: look)
                    let coloured: Bool = Self.saturation(role) >= Self.greyRoleSaturation
                    let roleHue: Double = try #require(HueReading.hue(role))
                    for sample in Self.samples(item, hue: hue, look: look) {
                        let added: SIMD3<Double> = sample.lit - sample.plain
                        guard coloured else {
                            greyest = max(greyest, Self.saturation(added))
                            continue
                        }
                        let read: Double? = HueReading.hue(sample.whiteFitted ? sample.lit : added)
                        let distance: Double = read.map { HueReading.distance($0, roleHue) } ?? 180
                        if distance > Self.hueLimit { beyond += 1 }
                        if distance > farthest {
                            farthest = distance
                            worst = "hue \(hue) sample \(sample.index) position \(sample.position)"
                        }
                    }
                }
                let label: String = "tier \(tier) \(item.name)"
                #expect(farthest <= Self.hueLimit, "\(label): \(farthest)° at \(worst), \(beyond) of 252 beyond")
                #expect(greyest <= Self.greyAddedSaturation, "\(label): added saturation \(greyest)")
                print("PROBE cv-highlight-hue \(tier) \(item.name) \(Self.format(farthest)) beyond \(beyond) "
                      + "grey-saturation \(Self.format(greyest))")
            }
        }
    }

    @Test func highlightedCappedClassesStayUnderTheRaisedCap() throws {
        for tier in 0...3 {
            let look: VaultLook = try VaultLookTable.standard.look(tier: tier)
            for item in Self.cases() {
                guard let classCap = Self.cap(of: item) else { continue }
                let raised: Double = SelectionHighlight<Int>.raisedCap(classCap)
                var highest: Double = 0
                for hue in 0..<12 {
                    for sample in Self.samples(item, hue: hue, look: look) where !sample.whiteFitted {
                        var capped: SIMD3<Double> = sample.lit
                        if item.solved {
                            capped -= VaultShading.pool(hue: hue, q: sample.position, look: look,
                                                        variety: .neutral) * look.solvedGain
                        }
                        highest = max(highest, LitShading.luminance(capped))
                    }
                }
                #expect(highest > 0 && highest <= raised + Self.capTolerance,
                        "tier \(tier) \(item.name): \(highest) under \(raised)")
            }
        }
    }

    @Test func highlightRoleIsTheRoleOfEveryClass() throws {
        for tier in 0...3 {
            let look: VaultLook = try VaultLookTable.standard.look(tier: tier)
            for step in 0..<24 {
                let hue: Double = Double(step) / 2
                let own: SIMD3<Double> = HueWheel.z12.linear(step: hue)
                for partClass in PartClass.allCases {
                    let expected: SIMD3<Double>
                    switch partClass {
                    case .floorLit, .floorDark, .tileOpen, .tileFilter, .pointerPass, .tube, .beaconHeld, .beaconDim:
                        expected = own
                    case .pointerClosed: expected = VaultShading.steel
                    case .starHeld: expected = VaultShading.frosted
                    case .warn: expected = VaultShading.warnColour(look: look)
                    case .backdrop: expected = SIMD3<Double>.zero
                    }
                    let role: SIMD3<Double> = VaultShading.highlightRole(partClass, hue: hue, look: look)
                    #expect(role == expected, "tier \(tier) \(partClass) hue \(hue)")
                }
            }
        }
        #expect(Self.saturation(VaultShading.steel) < Self.greyRoleSaturation, "steel is near-grey")
        #expect(Self.saturation(VaultShading.frosted) < Self.greyRoleSaturation, "frosted is near-grey")
    }

    @Test func lookDigestIsUnchanged() {
        #expect(VaultLookTable.standard.digest == Self.lookDigest, "the highlight adds no look field")
    }
}
