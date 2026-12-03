// HarmonicHelixLookTests — feature R03-G01-05 T-R03G0105-004, 008, 011 and 014 (agent B) (FR-R03G0105-001, 002,
// 004 … 008, 011; SC-R03G0105-004, 005, 007; spec US1 … US4; data-model.md; contracts/look.md). Checked: the colour
// roles' linear values; the CPU shading twin over a 32 × 32 grid of normal and view angles in the key light's plane
// (finite, 0 … 1, ring and matte decoded luminance ≤ 0.25, each spiral role peaks at ≥ 0.7 on tier 0, a back-facing
// light keeps an ambient term > 0, zero vectors give no NaN); every glowing tier's emissive graph validates at
// 1,290 × 2,796 and 2,048 × 2,732 within the default quota, Reduce Flashing halves the intensity, tier 3 has no graph,
// and the knee cap rule refuses a soft start ≤ 0.25; the quality governor's six traces (slow, fast, recovery,
// alternating, spikes, bounds) and its refusals (`PROBE governor <trace> <changes>`); the look digest pinned
// (`PROBE look-digest <hex>`; fails while the constant is "RECORD"), `look(tier: 4)` and invalid settings refused
// with their exact errors and "r3-g01.look". Explicit types, plain loops, no randomness, no time assertion.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreEffectsGraph
import HarmonicHelixCore
@testable import HarmonicHelixScene

@Suite struct HarmonicHelixLookTests {
    typealias LookError = HarmonicHelixLookError
    typealias Governor = HelixQualityGovernor

    /// The look reason code of every refusal.
    static let reasonCode: String = "r3-g01.look"
    /// The pinned digest of `HelixLookTable.standard` (T-R03G0105-015 pins it after two agreeing host runs).
    static let pinnedLookDigest: String = "8cf1e420c9a662b595f26e6f5cff5dbf6125961be092d9ecb61757b1f79126f2"
    /// Grid cells per axis of the twin sweep.
    static let gridSize: Int = 32
    /// Every colour role of a scene.
    static let roles: [HelixColorRole] = [.spiral(0), .spiral(1), .spiral(2), .ring, .volume, .marker]
    /// Every part class.
    static let classes: [HelixPartClass] = [.spiral, .ring, .matte]
    /// The governor's frame budget.
    static let budget: Double = 1.0 / 60.0

    // MARK: Helpers

    /// The part class a role is drawn with: spirals → spiral, ring → ring, volume and marker → matte.
    static func partClass(of role: HelixColorRole) -> HelixPartClass {
        switch role {
        case .spiral: return .spiral
        case .ring: return .ring
        case .volume, .marker: return .matte
        }
    }

    /// The exact piecewise sRGB decode of one channel.
    static func decode(_ x: Double) -> Double {
        x <= 0.04045 ? x / 12.92 : pow((x + 0.055) / 1.055, 2.4)
    }

    /// Rec. 709 luminance of an sRGB-encoded colour, decoded first.
    static func decodedLuminance(_ encoded: SIMD3<Double>) -> Double {
        let r: Double = decode(encoded.x)
        let g: Double = decode(encoded.y)
        let b: Double = decode(encoded.z)
        return 0.2126 * r + 0.7152 * g + 0.0722 * b
    }

    /// True when every channel is finite and within 0 … 1.
    static func inUnitRange(_ c: SIMD3<Double>) -> Bool {
        c.x.isFinite && c.y.isFinite && c.z.isFinite && c.x >= 0 && c.x <= 1 && c.y >= 0 && c.y <= 1
            && c.z >= 0 && c.z <= 1
    }

    /// The unit vector of `v`.
    static func normalized(_ v: SIMD3<Double>) -> SIMD3<Double> {
        let length: Double = (v.x * v.x + v.y * v.y + v.z * v.z).squareRoot()
        return v / length
    }

    /// A unit vector perpendicular to `l`, so that `l` and it span the light's plane.
    static func perpendicular(to l: SIMD3<Double>) -> SIMD3<Double> {
        let up: SIMD3<Double> = SIMD3<Double>(0, 1, 0)
        let cross: SIMD3<Double> = SIMD3<Double>(l.y * up.z - l.z * up.y, l.z * up.x - l.x * up.z,
                                                 l.x * up.y - l.y * up.x)
        return normalized(cross)
    }

    /// The direction at angle `angle` from `l` towards `p`.
    static func inPlane(_ l: SIMD3<Double>, _ p: SIMD3<Double>, angle: Double) -> SIMD3<Double> {
        l * cos(angle) + p * sin(angle)
    }

    /// The angle of grid index `i`: π/2 · i / 31.
    static func gridAngle(_ i: Int) -> Double {
        Double.pi / 2 * Double(i) / Double(gridSize - 1)
    }

    /// The tier-0 glow of data-model.md with optional changes.
    static func makeGlow(threshold: Double = 0.55, knee: Double = 0.5, intensity: Double = 1.0, radius: Int = 8,
                         quarter: Bool = false) throws(LookError) -> HelixGlow {
        try HelixGlow(threshold: threshold, knee: knee, intensity: intensity, radius: radius, quarter: quarter)
    }

    /// The tier-0 look of data-model.md with one or more fields changed.
    static func makeLook(tier: Int = 0, keyIntensity: Double = 0.8, specularPower: Double = 48,
                         rimPower: Double = 2.5, filmThicknessNm: Double = 420,
                         glow: HelixGlow?) throws(LookError) -> HelixLook {
        try HelixLook(tier: tier, keyLight: normalized(SIMD3<Double>(0.4, -0.5, 0.77)), keyIntensity: keyIntensity,
                      ambientSky: SIMD3<Double>(0.20, 0.22, 0.30), ambientGround: SIMD3<Double>(0.06, 0.05, 0.08),
                      specularPower: specularPower, specularIntensity: 0.35, rimPower: rimPower, rimIntensity: 1.2,
                      spiralCore: 0.6, iridescence: true, filmThicknessNm: filmThicknessNm, filmIndex: 1.33,
                      glow: glow)
    }

    /// The refusal of `makeLook` with the given changes, or nil when it succeeds.
    static func lookRefusal(tier: Int = 0, keyIntensity: Double = 0.8, specularPower: Double = 48,
                            rimPower: Double = 2.5, filmThicknessNm: Double = 420) -> LookError? {
        do {
            let glow: HelixGlow = try makeGlow()
            _ = try makeLook(tier: tier, keyIntensity: keyIntensity, specularPower: specularPower,
                             rimPower: rimPower, filmThicknessNm: filmThicknessNm, glow: glow)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `makeGlow` with the given changes, or nil when it succeeds.
    static func glowRefusal(threshold: Double = 0.55, knee: Double = 0.5, intensity: Double = 1.0,
                            radius: Int = 8) -> LookError? {
        do {
            _ = try makeGlow(threshold: threshold, knee: knee, intensity: intensity, radius: radius)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `HelixLookTable.standard.look(tier:)`, or nil when it succeeds.
    static func tierRefusal(_ tier: Int) -> LookError? {
        do {
            _ = try HelixLookTable.standard.look(tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of the governor's initializer, or nil when it succeeds.
    static func governorRefusal(tier: Int, budget: Double) -> LookError? {
        do {
            _ = try Governor(tier: tier, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// Steps `governor` through `deltas` and returns the tier after every frame.
    static func run(_ governor: inout Governor, _ deltas: [Double]) -> [Int] {
        var tiers: [Int] = []
        tiers.reserveCapacity(deltas.count)
        for delta in deltas {
            let tier: Int = governor.step(delta: delta)
            tiers.append(tier)
        }
        return tiers
    }

    /// The tier changes of a trace as (1-based frame, new tier) pairs, starting from `start`.
    static func changes(_ tiers: [Int], from start: Int) -> [(frame: Int, tier: Int)] {
        var result: [(frame: Int, tier: Int)] = []
        var previous: Int = start
        for (index, tier) in tiers.enumerated() where tier != previous {
            result.append((frame: index + 1, tier: tier))
            previous = tier
        }
        return result
    }

    /// Runs a trace from `start`, prints its probe line and returns the tiers.
    static func trace(_ name: String, from start: Int, _ deltas: [Double]) throws -> [Int] {
        var governor: Governor = try Governor(tier: start, budget: budget)
        let tiers: [Int] = run(&governor, deltas)
        let list: [String] = changes(tiers, from: start).map { "\($0.frame):\($0.tier)" }
        print("PROBE governor \(name) \(tiers.last ?? start) [\(list.joined(separator: ","))]")
        #expect(governor.tier == (tiers.last ?? start), "\(name): the returned tier is the stored tier")
        return tiers
    }

    // MARK: Colour roles

    @Test func colorRolesHaveTheirLinearValues() {
        #expect(HelixColorRole.spiral(0).linear == SIMD3<Double>(0.20, 0.85, 1.00))
        #expect(HelixColorRole.spiral(1).linear == SIMD3<Double>(1.00, 0.30, 0.85))
        #expect(HelixColorRole.spiral(2).linear == SIMD3<Double>(1.00, 0.80, 0.25))
        #expect(HelixColorRole.ring.linear == SIMD3<Double>(0.95, 0.95, 0.95))
        #expect(HelixColorRole.marker.linear == SIMD3<Double>(0.95, 0.95, 0.95))
        #expect(HelixColorRole.volume.linear == SIMD3<Double>(0.60, 0.12, 0.12))
    }

    // MARK: T-R03G0105-004 — the shading twin

    @Test func zeroVectorsGiveFiniteOutput() throws {
        let look: HelixLook = try HelixLookTable.standard.look(tier: 0)
        let zero: SIMD3<Double> = SIMD3<Double>(0, 0, 0)
        let unit: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
        let pairs: [(SIMD3<Double>, SIMD3<Double>)] = [(zero, unit), (unit, zero), (zero, zero)]
        for role in Self.roles {
            for partClass in Self.classes {
                for (normal, viewer) in pairs {
                    let c: SIMD3<Double> = HelixShading.shade(partClass, role: role.linear, normal: normal,
                                                              toViewer: viewer, look: look)
                    #expect(Self.inUnitRange(c), "\(partClass) \(role) n=\(normal) v=\(viewer): \(c)")
                }
            }
        }
    }

    @Test func gridSweepHoldsTheLuminanceRules() throws {
        let n: Int = Self.gridSize
        for tier in 0...3 {
            let look: HelixLook = try HelixLookTable.standard.look(tier: tier)
            let l: SIMD3<Double> = Self.normalized(look.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            for role in Self.roles {
                var peak: Double = 0
                var outOfRange: Int = 0
                var maxCapped: Double = 0
                for x in 0..<n {
                    let normal: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(x))
                    for y in 0..<n {
                        let viewer: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(y))
                        for partClass in Self.classes {
                            let c: SIMD3<Double> = HelixShading.shade(partClass, role: role.linear, normal: normal,
                                                                      toViewer: viewer, look: look)
                            if !Self.inUnitRange(c) {
                                outOfRange += 1
                                continue
                            }
                            let luminance: Double = Self.decodedLuminance(c)
                            if partClass == .spiral {
                                peak = max(peak, luminance)
                            } else {
                                maxCapped = max(maxCapped, luminance)
                            }
                        }
                    }
                }
                #expect(outOfRange == 0, "tier \(tier) \(role): every output lies in 0 … 1")
                #expect(maxCapped <= HelixLook.partLuminanceCap + 1e-12,
                        "tier \(tier) \(role): ring and matte luminance \(maxCapped) ≤ 0.25")
                if tier == 0, Self.partClass(of: role) == .spiral {
                    print("PROBE look-peak \(role) \(peak)")
                    #expect(peak >= 0.7, "\(role): spiral peak luminance \(peak) ≥ 0.7 on tier 0")
                }
            }
        }
    }

    @Test func backFacingLightKeepsTheAmbientTerm() throws {
        for tier in 0...3 {
            let look: HelixLook = try HelixLookTable.standard.look(tier: tier)
            let l: SIMD3<Double> = Self.normalized(look.keyLight)
            let normal: SIMD3<Double> = -l
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            for role in Self.roles {
                let partClass: HelixPartClass = Self.partClass(of: role)
                let c: SIMD3<Double> = HelixShading.shade(partClass, role: role.linear, normal: normal,
                                                          toViewer: viewer, look: look)
                #expect(Self.inUnitRange(c), "tier \(tier) \(role): \(c)")
                #expect(Self.decodedLuminance(c) > 0, "tier \(tier) \(role): the ambient term remains")
            }
        }
    }

    @Test func luminanceAndEncodeFollowTheStandards() {
        #expect(HelixShading.luminance(SIMD3<Double>(1, 1, 1)) == 0.2126 + 0.7152 + 0.0722)
        #expect(HelixShading.luminance(SIMD3<Double>(0, 1, 0)) == 0.7152)
        #expect(HelixShading.encode(0) == 0)
        #expect(abs(HelixShading.encode(1) - 1) <= 1e-12)
        #expect(HelixShading.encode(0.003) == 0.003 * 12.92)
        let samples: [Double] = [0.001, 0.0031308, 0.01, 0.1, 0.25, 0.5, 0.9]
        for x in samples {
            let roundTrip: Double = Self.decode(HelixShading.encode(x))
            #expect(abs(roundTrip - x) <= 1e-12, "encode(\(x)) decodes back")
        }
    }

    // MARK: T-R03G0105-008 — glow

    @Test func glowGraphsValidateOnEveryGlowingTier() throws {
        let intensities: [Double] = [1.0, 0.9, 0.8]
        let radii: [Double] = [8, 6, 4]
        let qualities: [Double] = [0, 0, 1]
        for tier in 0...2 {
            let look: HelixLook = try HelixLookTable.standard.look(tier: tier)
            let graph: EffectGraphDescription = try #require(look.glowGraph(reduceFlashing: false))
            let reduced: EffectGraphDescription = try #require(look.glowGraph(reduceFlashing: true))
            _ = try EffectGraphValidator.validate(graph, width: 1_290, height: 2_796)
            _ = try EffectGraphValidator.validate(graph, width: 2_048, height: 2_732)
            _ = try EffectGraphValidator.validate(reduced, width: 1_290, height: 2_796)
            _ = try EffectGraphValidator.validate(reduced, width: 2_048, height: 2_732)
            #expect(graph.passes.count == 1, "tier \(tier): one pass")
            let pass: EffectPassDescription = try #require(graph.passes.first)
            #expect(pass.type == "emissive")
            #expect(pass.id == "glow")
            #expect(Array(pass.inputs.values) == ["scene"], "tier \(tier): the pass reads the scene")
            #expect(graph.output == pass.output)
            #expect(pass.params["threshold"] == [0.55])
            #expect(pass.params["knee"] == [0.5])
            #expect(pass.params["intensity"] == [intensities[tier]])
            #expect(pass.params["radius"] == [radii[tier]])
            #expect((pass.params["quality"] ?? [0]) == [qualities[tier]])
            #expect((pass.params["exposure"] ?? [0]) == [0], "tier \(tier): exposure 0")
            #expect((pass.params["tonemap"] ?? [0]) == [0], "tier \(tier): tone map 0")
            let full: Double = try #require(pass.params["intensity"]?.first)
            let half: Double = try #require(reduced.passes.first?.params["intensity"]?.first)
            #expect(half == full * 0.5, "tier \(tier): Reduce Flashing halves the intensity")
        }
    }

    @Test func tierThreeHasNoGlow() throws {
        let look: HelixLook = try HelixLookTable.standard.look(tier: 3)
        #expect(look.glow == nil)
        #expect(look.glowGraph(reduceFlashing: false) == nil)
        #expect(look.glowGraph(reduceFlashing: true) == nil)
        #expect(look.iridescence == false)
    }

    @Test func kneeCapRuleRefusesASoftStartAtTheCap() {
        let atCap: LookError? = Self.glowRefusal(threshold: 0.5, knee: 0.5)
        #expect(atCap != nil, "threshold · (1 − knee) = 0.25 is refused")
        #expect(atCap?.reasonCode == Self.reasonCode)
        let below: LookError? = Self.glowRefusal(threshold: 1.0, knee: 0.9)
        #expect(below != nil, "threshold · (1 − knee) = 0.1 is refused")
        #expect(below?.reasonCode == Self.reasonCode)
        #expect(Self.glowRefusal(threshold: 0.55, knee: 0.5) == nil, "the tier values pass (0.275 > 0.25)")
    }

    // MARK: T-R03G0105-011 — the quality governor

    @Test func slowTraceStepsDownOnceAtFrameThirty() throws {
        let deltas: [Double] = Array(repeating: 0.02, count: 35)
        let tiers: [Int] = try Self.trace("slow", from: 0, deltas)
        #expect(tiers[28] == 0, "still tier 0 after frame 29")
        #expect(tiers[29] == 1, "tier 1 after frame 30")
        let found: [(frame: Int, tier: Int)] = Self.changes(tiers, from: 0)
        #expect(found.count == 1)
        #expect(found.first?.frame == 30)
        #expect(tiers.last == 1)
    }

    @Test func fastTraceStepsUpOnceAtFrame120() throws {
        let deltas: [Double] = Array(repeating: 0.005, count: 150)
        let tiers: [Int] = try Self.trace("fast", from: 2, deltas)
        #expect(tiers[118] == 2, "still tier 2 after frame 119")
        #expect(tiers[119] == 1, "tier 1 after frame 120")
        let found: [(frame: Int, tier: Int)] = Self.changes(tiers, from: 2)
        #expect(found.count == 1)
        #expect(found.first?.frame == 120)
        #expect(tiers.last == 1)
    }

    @Test func recoveryTraceStepsDownThenUp() throws {
        var deltas: [Double] = Array(repeating: 0.02, count: 35)
        deltas.append(contentsOf: Array(repeating: 0.005, count: 150))
        let tiers: [Int] = try Self.trace("recovery", from: 0, deltas)
        let found: [(frame: Int, tier: Int)] = Self.changes(tiers, from: 0)
        #expect(found.count == 2)
        #expect(found.first?.frame == 30)
        #expect(found.first?.tier == 1)
        #expect(found.last?.frame == 155, "120 fast frames after the slow run ended")
        #expect(found.last?.tier == 0)
    }

    @Test func alternatingTraceCausesNoChange() throws {
        var deltas: [Double] = []
        for frame in 0..<300 {
            deltas.append(frame % 2 == 0 ? 0.02 : 0.005)
        }
        for start in [0, 1, 3] {
            let tiers: [Int] = try Self.trace("alternating-\(start)", from: start, deltas)
            #expect(Self.changes(tiers, from: start).isEmpty, "from tier \(start)")
        }
    }

    @Test func spikesCauseNoChange() throws {
        // 0.012 s lies between 0.7 · budget (≈ 0.01167 s) and the budget, so normal frames are neither slow nor
        // fast; NaN and −1 are ignored, and one 1 s frame is a run of one.
        var deltas: [Double] = Array(repeating: 0.012, count: 200)
        deltas[50] = .nan
        deltas[100] = -1
        deltas[150] = 1.0
        for start in [0, 1] {
            let tiers: [Int] = try Self.trace("spike-\(start)", from: start, deltas)
            #expect(Self.changes(tiers, from: start).isEmpty, "from tier \(start)")
        }
        var fastWithSpikes: [Double] = Array(repeating: 0.01, count: 100)
        fastWithSpikes[20] = .nan
        fastWithSpikes[40] = -1
        fastWithSpikes[60] = 1.0
        let tiers: [Int] = try Self.trace("spike-fast", from: 0, fastWithSpikes)
        #expect(Self.changes(tiers, from: 0).isEmpty, "tier 0 cannot step up")
    }

    @Test func tierStaysWithinBounds() throws {
        let slow: [Int] = try Self.trace("bounds-slow", from: 0, Array(repeating: 0.02, count: 1_000))
        #expect(slow.max() == 3)
        #expect(slow.last == 3)
        let slowChanges: [Int] = Self.changes(slow, from: 0).map { $0.frame }
        #expect(slowChanges == [30, 60, 90], "one step per 30-frame cooldown")
        let fast: [Int] = try Self.trace("bounds-fast", from: 3, Array(repeating: 0.005, count: 1_000))
        #expect(fast.min() == 0)
        #expect(fast.last == 0)
        let fastChanges: [Int] = Self.changes(fast, from: 3).map { $0.frame }
        #expect(fastChanges == [120, 240, 360])
    }

    @Test func governorRefusals() {
        let cases: [(label: String, tier: Int, budget: Double)] = [
            (label: "tier 4", tier: 4, budget: Self.budget),
            (label: "tier -1", tier: -1, budget: Self.budget),
            (label: "budget 0", tier: 0, budget: 0),
            (label: "budget -1", tier: 0, budget: -1),
        ]
        for check in cases {
            let refusal: LookError? = Self.governorRefusal(tier: check.tier, budget: check.budget)
            #expect(refusal != nil, "\(check.label): refused")
            #expect(refusal?.reasonCode == Self.reasonCode, "\(check.label): reason code")
        }
        #expect(Self.governorRefusal(tier: 3, budget: Self.budget) == nil)
        #expect(Governor.downAfter == 30)
        #expect(Governor.upAfter == 120)
        #expect(Governor.cooldown == 30)
        #expect(Governor.fastFraction == 0.7)
    }

    // MARK: T-R03G0105-014 — digest and refusals

    @Test func lookDigestIsPinned() {
        let digest: String = HelixLookTable.standard.digest
        print("PROBE look-digest \(digest)")
        #expect(digest == HelixLookTable.standard.digest, "two reads agree")
        #expect(digest.count == 64)
        let hex: Set<Character> = Set("0123456789abcdef")
        #expect(digest.allSatisfy { hex.contains($0) }, "lowercase hex")
        let encoded: Data = HelixLookTable.standard.encoded()
        #expect(encoded.last == 0x0A, "LF-terminated")
        #expect(encoded == HelixLookTable.standard.encoded())
        if Self.pinnedLookDigest == "RECORD" {
            Issue.record("look digest not pinned yet: \(digest)")
        } else {
            #expect(digest == Self.pinnedLookDigest)
        }
    }

    @Test func standardTableHoldsTheDataModelValues() throws {
        let table: HelixLookTable = HelixLookTable.standard
        #expect(table.tiers.count == 4)
        let key: SIMD3<Double> = Self.normalized(SIMD3<Double>(0.4, -0.5, 0.77))
        for tier in 0...3 {
            let look: HelixLook = try table.look(tier: tier)
            #expect(look == table.tiers[tier])
            #expect(look.tier == tier)
            let error: SIMD3<Double> = look.keyLight - key
            #expect(abs(error.x) + abs(error.y) + abs(error.z) <= 1e-12, "tier \(tier): key light")
            #expect(look.keyIntensity == 0.8)
            #expect(look.ambientSky == SIMD3<Double>(0.20, 0.22, 0.30))
            #expect(look.ambientGround == SIMD3<Double>(0.06, 0.05, 0.08))
            #expect(look.specularPower == 48)
            #expect(look.specularIntensity == 0.35)
            #expect(look.rimPower == 2.5)
            #expect(look.rimIntensity == 1.2)
            #expect(look.spiralCore == 0.6)
            #expect(look.iridescence == (tier < 3))
            #expect(look.filmThicknessNm == 420)
            #expect(look.filmIndex == 1.33)
            #expect((look.glow != nil) == (tier < 3))
        }
        #expect(Self.lookRefusal() == nil, "the helper's tier-0 values are valid")
    }

    @Test func invalidSettingsAreRefusedWithTheirExactErrors() {
        let tierFour: LookError? = Self.tierRefusal(4)
        #expect(tierFour?.reasonCode == Self.reasonCode, "look(tier: 4) is refused")
        var isTier: Bool = false
        if case .tier? = tierFour { isTier = true }
        #expect(isTier, "look(tier: 4): a tier refusal, got \(String(describing: tierFour))")
        #expect(Self.tierRefusal(-1)?.reasonCode == Self.reasonCode, "look(tier: -1) is refused")

        let nanKey: LookError? = Self.lookRefusal(keyIntensity: .nan)
        var isNonFinite: Bool = false
        if case .nonFinite? = nanKey { isNonFinite = true }
        #expect(isNonFinite, "NaN key intensity: got \(String(describing: nanKey))")
        #expect(nanKey?.reasonCode == Self.reasonCode)

        let rim: LookError? = Self.lookRefusal(rimPower: 17)
        #expect(rim == .range(field: "rimPower", value: 17))
        #expect(rim?.reasonCode == Self.reasonCode)

        let film: LookError? = Self.lookRefusal(filmThicknessNm: 99)
        #expect(film == .range(field: "filmThicknessNm", value: 99))
        #expect(film?.reasonCode == Self.reasonCode)

        let specular: LookError? = Self.lookRefusal(specularPower: 0)
        #expect(specular == .range(field: "specularPower", value: 0))

        let glowCap: LookError? = Self.glowRefusal(intensity: 1.6)
        #expect(glowCap == .glowCap(1.6))
        #expect(glowCap?.reasonCode == Self.reasonCode)

        let radius: LookError? = Self.glowRefusal(radius: 0)
        #expect(radius == .range(field: "glow.radius", value: 0))

        let knee: LookError? = Self.glowRefusal(threshold: 0.5, knee: 0.5)
        #expect(knee != nil, "knee cap breach")
        #expect(knee?.reasonCode == Self.reasonCode)

        let lookTier: LookError? = Self.lookRefusal(tier: 4)
        #expect(lookTier?.reasonCode == Self.reasonCode, "HelixLook tier 4 is refused")
    }
}
