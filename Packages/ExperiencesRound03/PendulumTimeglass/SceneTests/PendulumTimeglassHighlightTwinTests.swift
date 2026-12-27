// PendulumTimeglassHighlightTwinTests — feature R03-G19-06 T-R03G1906-025 (agent F) (US3; FR-R03G1906-008;
// SC-R03G1906-007, CPU part; research D11; contract
// specs/r03-g19-06-touch-and-spatial-interaction/contracts/interaction.md §PendulumTimeglassScene, §Shader surface).
// The highlight term of the CPU twin `TimeglassShading`: a class of the selected dial or pendulum gets its role colour
// times the strength after its class cap, and the sum is capped at 0.40 in linear luminance. Checked:
// - zeroGainIsBitEqual: a gain of 0, a negative and a non-finite gain return the colour without the argument, for all
//   16 classes and the four looks;
// - everyPartRisesAtBothGains: pendulum 0 of pt-001, pt-041 and pt-081 at the start schedule and its focus tick, seen
//   from the authored camera: every slot once as the chosen one and once as another one, the badge, the rod, the bob
//   and the tag. The value of a part is the encoded luminance of its triangles that face the camera, each at its
//   centroid with the mean of its corner normals, weighted with the area. At 0.2 every part gains at least 0.05, at 0.8
//   it is brighter than at 0.2. Asserted for the four looks; the lines of look 0 are printed as
//   `PROBE pt-highlight <level> <part> triangles=<n> 0=<y> 0.2=<y> 0.5=<y> 0.8=<y>`, and the least gain of each look;
// - dialShareAndChosenSlot: the full gain on the chosen slot, half of it on the rest of the dial and the badge;
// - highlightedLuminanceStaysUnderTheCap: the colour equals the rule written out here and stays at or below 0.40
//   linear, so below the glow threshold 0.55. The encoded value of 0.40 is 0.67, so no encoded value is compared;
// - rolePerClass: the role colours, written out here; a class that no highlighted program draws never changes;
// - lookDigestIsUnchanged: the highlight adds no encoded constant.
//
// Occlusion is ignored: a part hidden behind another one counts with all its facing triangles. The picture itself is
// judged on the simulator (`testEverySelectedPartRises`). Only vertices that a triangle uses are read.
//
// The expected side is this suite's own arithmetic: luminance, encoding and cap are those written out in
// `PendulumTimeglassLookTests`, not the shared ones. No controller type, no clock, no random source, no rendering.
import Foundation
import PendulumTimeglassCore
import Testing
import VisualCoreMath
import VisualCoreScenes
@testable import PendulumTimeglassScene

/// The selection highlight of the CPU twin `TimeglassShading` (R03-G19-06). Every member is deterministic.
@Suite("PendulumTimeglassHighlightTwin") struct PendulumTimeglassHighlightTwinTests {
    typealias Base = PendulumTimeglassLookTests
    typealias RGB = SIMD3<Double>
    typealias PartClass = TimeglassPartClass
    typealias Inputs = TimeglassShadeInputs

    // MARK: Constants (SC-R03G1906-007, research D11)

    /// The gain of a selection, the gain first planned and the gain under Increase Contrast.
    static let gain: Double = 0.2
    static let middleGain: Double = 0.5
    static let contrastGain: Double = 0.8
    /// The least rise of the mean encoded luminance at `gain`.
    static let visibleRise: Double = 0.05
    /// The share of the gain on the dial outside the chosen slot.
    static let share: Double = 0.5
    /// The luminance cap of a highlighted class, linear, and the glow threshold it stays under.
    static let raisedCap: Double = 0.40
    static let glowThreshold: Double = 0.55
    static let tolerance: Double = 1e-12
    /// The gains that highlight nothing.
    static let offGains: [Double] = [0, -0.0, -0.5, Double.nan, Double.infinity, -Double.infinity]
    /// The still levels of this gate.
    static let levels: [String] = ["pt-001", "pt-041", "pt-081"]
    /// The classes the dial and the pendulum program light.
    static let litClasses: [PartClass] = [.sectorHeld, .sectorFree, .brass, .steel, .bob, .glyph]
    /// The recorded digest of the look table (R03-G19-05).
    static let recordedDigest: String = "79133aacc352d2eff4b1fcb7652b48272b0e4e6ab7c09d7fa02e6c39059c756d"

    // MARK: Helpers — points and the expected rule

    /// Whether two colours have equal bits.
    static func sameBits(_ a: RGB, _ b: RGB) -> Bool {
        a.x.bitPattern == b.x.bitPattern && a.y.bitPattern == b.y.bitPattern && a.z.bitPattern == b.z.bitPattern
    }

    /// The inputs of a point: `colour` and every other input off its neutral value.
    static func inputs(_ colour: RGB) -> Inputs {
        Inputs(colour: colour, night: Base.inners[1], weight: 0.7, sand: 0.4, presence: 0.6, onMark: 0.8, slotUse: 1,
               pulse: 1.1, breath: 0.97, ghostGlow: 1.1, filmThickness: 410)
    }

    /// The role colour of a class; zero for a class that is never lit.
    static func expectedRole(_ part: PartClass, colour: RGB) -> RGB {
        switch part {
        case .sectorHeld: return Base.sand
        case .sectorFree, .brass: return Base.brass
        case .steel: return Base.steel
        case .bob, .glyph: return colour
        default: return .zero
        }
    }

    /// The linear colour of a class at a gain, by the twin.
    static func lit(_ part: PartClass, _ pair: (normal: RGB, view: RGB), look: TimeglassLook, inputs: Inputs,
                    gain: Double) -> RGB {
        TimeglassShading.linear(class: part, normal: pair.normal, toViewer: pair.view, look: look, inputs: inputs,
                                highlight: gain)
    }

    /// The linear colour of a class by the call of R03-G19-05.
    static func plain(_ part: PartClass, _ pair: (normal: RGB, view: RGB), look: TimeglassLook,
                      inputs: Inputs) -> RGB {
        TimeglassShading.linear(class: part, normal: pair.normal, toViewer: pair.view, look: look, inputs: inputs)
    }

    /// The gain of a dial's fragment of `code` while `chosen` is the chosen slot: the larger of the covered strength
    /// and the dial's share (contract §Shader surface).
    static func dialGain(code: Int, chosen: Int, gain: Double) -> Double {
        let covered: Double = SelectionHighlight<Int>.covered(strength: gain, low: Double(chosen),
                                                              high: Double(chosen), code: code)
        return max(covered, TimeglassShading.dialShare * min(gain, 1))
    }

    // MARK: Helpers — the parts of a level

    /// One triangle that faces the camera: its area, its shading class and inputs, its normal and its view direction.
    struct Facet {
        let area: Double
        let part: PartClass
        let inputs: Inputs
        let normal: RGB
        let toViewer: RGB
    }

    /// The facing triangles of pendulum 0 by code, of its dial (0 … L − 1 the slots, L the badge) and of its pendulum
    /// part (1 the rod, 2 the bob, 3 the tag).
    struct Facets {
        let loop: Int
        var dial: [Int: [Facet]] = [:]
        var pendulum: [Int: [Facet]] = [:]
    }

    /// The code of every vertex of `part`, from its runs.
    static func codes(_ part: TimeglassScenePart, _ snapshot: TimeglassSceneSnapshot,
                      _ level: PendulumTimeglassLevel) throws -> [Int] {
        let runs: [VertexCodeRun] = try #require(try TimeglassPartCodes.runs(part, snapshot: snapshot, level: level),
                                                 "\(part.kind) \(part.index) is coded")
        var out: [Int] = []
        for run in runs { out += [Int](repeating: run.code, count: run.count) }
        try #require(out.count == part.mesh.positions.count, "a code for every vertex")
        return out
    }

    /// The facing triangles of the dial and the pendulum part of pendulum 0 of level `id` under `look`.
    static func facets(_ id: String, look: TimeglassLook) throws -> Facets {
        let entry: TimeglassCurriculumEntry = try Base.entry(id)
        let level: PendulumTimeglassLevel = entry.level
        let schedule: TimeglassSchedule = level.startSchedule
        let tick: Int = PendulumTimeglassSceneCompiler.focusTick(level, schedule)
        let snapshot: TimeglassSceneSnapshot = try TimeglassSceneCache(level: level)
            .snapshot(schedule: schedule, tick: tick, tier: look.tier)
        let states: TimeglassStateUniforms = TimeglassStateUniforms(snapshot: snapshot, level: level,
                                                                    present: TimeglassPresent(tick: tick))
        let eye: RGB = Base.simd(PendulumTimeglassSceneCompiler.camera(snapshot).eye)
        let colour: RGB = look.colours(TimeglassPalette(name: entry.palette))[0]
        var out: Facets = Facets(loop: level.loop)
        var parts: Int = 0
        for part in snapshot.parts where part.index == 0 && (part.kind == .dial || part.kind == .pendulum) {
            parts += 1
            let codes: [Int] = try Self.codes(part, snapshot, level)
            let mesh: Mesh = part.mesh
            var first: Int = 0
            while first + 2 < mesh.indices.count {
                let a: Int = Int(mesh.indices[first])
                let b: Int = Int(mesh.indices[first + 1])
                let c: Int = Int(mesh.indices[first + 2])
                first += 3
                let pa: RGB = Base.simd(mesh.positions[a])
                let pb: RGB = Base.simd(mesh.positions[b])
                let pc: RGB = Base.simd(mesh.positions[c])
                let across: RGB = Base.cross(pb - pa, pc - pa)
                let centre: RGB = (pa + pb + pc) / 3
                let area: Double = Base.length(across) / 2
                guard area > 0, Base.dot(across, eye - centre) > 0 else { continue }
                let code: Int = codes[a]
                try #require(codes[b] == code && codes[c] == code, "\(id) \(part.kind): one code per triangle")
                let sum: RGB = Base.simd(mesh.normals[a]) + Base.simd(mesh.normals[b]) + Base.simd(mesh.normals[c])
                let shaded: PartClass = TimeglassShading.partClass(kind: part.kind, index: 0, code: code, z: centre.z,
                                                                   states: states)
                let inUse: Bool = part.kind == .dial && code == states.slots.x
                let film: Double = TimeglassShading.filmThickness(y: centre.y, look: look)
                let inputs: Inputs = Inputs(colour: colour, slotUse: inUse ? 1 : 0, filmThickness: film)
                let facet: Facet = Facet(area: area, part: shaded, inputs: inputs, normal: sum, toViewer: eye - centre)
                if part.kind == .dial {
                    out.dial[code, default: []].append(facet)
                } else {
                    out.pendulum[code, default: []].append(facet)
                }
            }
        }
        try #require(parts == 2, "\(id) has the dial and the pendulum part of pendulum 0")
        return out
    }

    /// The area-weighted mean encoded luminance of `facets` at a gain.
    static func mean(_ facets: [Facet], look: TimeglassLook, gain: Double) -> Double {
        var sum: Double = 0
        var area: Double = 0
        for facet in facets {
            let shown: RGB = TimeglassShading.color(class: facet.part, normal: facet.normal, toViewer: facet.toViewer,
                                                    look: look, inputs: facet.inputs, highlight: gain)
            sum += facet.area * Base.luminance(shown)
            area += facet.area
        }
        return sum / area
    }

    /// One judged part: its name, its triangles and the share of the gain it is lit with.
    struct Judged {
        let name: String
        let facets: [Facet]
        let share: Double
    }

    /// The parts of a selected pendulum 0: every slot as the chosen one and as another one, badge, rod, bob and tag.
    static func judged(_ facets: Facets) throws -> [Judged] {
        var out: [Judged] = []
        for slot in 0..<facets.loop {
            let own: [Facet] = try #require(facets.dial[slot], "slot \(slot) faces the camera")
            let state: String = own[0].part == .sectorHeld ? "held" : "free"
            out.append(Judged(name: "slot-\(slot)-\(state)-chosen", facets: own, share: 1))
            out.append(Judged(name: "slot-\(slot)-\(state)-other", facets: own, share: Self.share))
        }
        let badge: [Facet] = try #require(facets.dial[facets.loop], "the badge faces the camera")
        let rod: [Facet] = try #require(facets.pendulum[1], "the rod faces the camera")
        let bob: [Facet] = try #require(facets.pendulum[2], "the bob faces the camera")
        let tag: [Facet] = try #require(facets.pendulum[3], "the tag faces the camera")
        try #require(rod[0].part == .brass, "the rod's class")
        try #require(badge[0].part == .glyph && bob[0].part == .bob && tag[0].part == .glyph, "the parts' classes")
        out.append(Judged(name: "badge", facets: badge, share: Self.share))
        out.append(Judged(name: "rod", facets: rod, share: 1))
        out.append(Judged(name: "bob", facets: bob, share: 1))
        out.append(Judged(name: "tag", facets: tag, share: 1))
        return out
    }

    /// `value` with four decimals.
    static func format(_ value: Double) -> String { String(format: "%.4f", value) }

    // MARK: Tests

    @Test func zeroGainIsBitEqual() throws {
        let pairs: [(normal: RGB, view: RGB)] = Base.pairs(step: 8)
        try #require(pairs.count == 8 * 33, "32 normals and the view itself, eight views")
        let point: Inputs = Self.inputs(Base.colours(1)[2])
        var compared: Int = 0
        var changed: Set<PartClass> = []
        for tier in 0...3 {
            let look: TimeglassLook = try Base.look(tier)
            for part in PartClass.allCases {
                var problems: Base.Problems = Base.Problems()
                for pair in pairs {
                    let linear: RGB = Self.plain(part, pair, look: look, inputs: point)
                    let shown: RGB = TimeglassShading.color(class: part, normal: pair.normal, toViewer: pair.view,
                                                            look: look, inputs: point)
                    for gain in Self.offGains {
                        let dark: RGB = Self.lit(part, pair, look: look, inputs: point, gain: gain)
                        let picture: RGB = TimeglassShading.color(class: part, normal: pair.normal,
                                                                  toViewer: pair.view, look: look, inputs: point,
                                                                  highlight: gain)
                        compared += 1
                        if !Self.sameBits(dark, linear) || !Self.sameBits(picture, shown) {
                            problems.add("gain \(gain) at \(pair.normal)")
                        }
                    }
                    let bright: RGB = Self.lit(part, pair, look: look, inputs: point, gain: Self.gain)
                    if !Self.sameBits(bright, linear) { changed.insert(part) }
                }
                #expect(problems.count == 0, "tier \(tier) \(part): \(problems.first)")
            }
        }
        #expect(compared == 4 * 16 * pairs.count * Self.offGains.count, "every look, class, point and gain")
        #expect(changed == Set(Self.litClasses), "a gain above 0 changes the lit classes: \(changed)")
    }

    @Test func everyPartRisesAtBothGains() throws {
        for tier in 0...3 {
            let look: TimeglassLook = try Base.look(tier)
            var leastRise: Double = .infinity
            var leastExtra: Double = .infinity
            for id in Self.levels {
                let facets: Facets = try Self.facets(id, look: look)
                for part in try Self.judged(facets) {
                    let label: String = "tier \(tier) \(id) \(part.name)"
                    let dark: Double = Self.mean(part.facets, look: look, gain: 0)
                    let low: Double = Self.mean(part.facets, look: look, gain: Self.gain * part.share)
                    let middle: Double = Self.mean(part.facets, look: look, gain: Self.middleGain * part.share)
                    let high: Double = Self.mean(part.facets, look: look, gain: Self.contrastGain * part.share)
                    #expect(low - dark >= Self.visibleRise, "\(label): \(dark) to \(low) at 0.2")
                    #expect(high > low, "\(label): \(low) at 0.2, \(high) at 0.8")
                    leastRise = min(leastRise, low - dark)
                    leastExtra = min(leastExtra, high - low)
                    if tier == 0 {
                        print("PROBE pt-highlight \(id) \(part.name) triangles=\(part.facets.count) "
                              + "0=\(Self.format(dark)) 0.2=\(Self.format(low)) 0.5=\(Self.format(middle)) "
                              + "0.8=\(Self.format(high))")
                    }
                }
            }
            print("PROBE pt-highlight-least tier=\(tier) rise-at-0.2=\(Self.format(leastRise)) "
                  + "more-at-0.8=\(Self.format(leastExtra))")
        }
    }

    @Test func dialShareAndChosenSlot() throws {
        #expect(TimeglassShading.dialShare == Self.share)
        let look: TimeglassLook = try Base.look(0)
        for id in Self.levels {
            let facets: Facets = try Self.facets(id, look: look)
            for gain in [Self.gain, Self.contrastGain] {
                for chosen in 0..<facets.loop {
                    for code in 0...facets.loop {
                        let label: String = "\(id) gain \(gain) chosen \(chosen) code \(code)"
                        let own: [Facet] = try #require(facets.dial[code], "\(label) faces the camera")
                        let applied: Double = Self.dialGain(code: code, chosen: chosen, gain: gain)
                        #expect(applied == (code == chosen ? gain : Self.share * gain), "\(label): \(applied)")
                        var worst: Double = 0
                        for facet in own {
                            let pair: (normal: RGB, view: RGB) = (normal: facet.normal, view: facet.toViewer)
                            let before: RGB = Self.plain(facet.part, pair, look: look, inputs: facet.inputs)
                            let role: RGB = Self.expectedRole(facet.part, colour: facet.inputs.colour)
                            let strength: Double = code == chosen ? gain : gain / 2
                            let expected: RGB = Base.capped(before + role * strength, Self.raisedCap)
                            let colour: RGB = Self.lit(facet.part, pair, look: look, inputs: facet.inputs,
                                                       gain: applied)
                            worst = max(worst, Base.difference(colour, expected))
                        }
                        #expect(worst <= Self.tolerance, "\(label): \(worst) from the rule")
                    }
                    // The same slot is brighter as the chosen one than as another one.
                    let own: [Facet] = try #require(facets.dial[chosen])
                    let full: Double = Self.mean(own, look: look, gain: gain)
                    let half: Double = Self.mean(own, look: look, gain: gain * Self.share)
                    #expect(full > half, "\(id) gain \(gain) slot \(chosen): \(full) chosen, \(half) not")
                }
            }
        }
        // An uncoded dial is lit whole: the range −1 … −1 covers every code with the full gain.
        #expect(Self.dialGain(code: 0, chosen: -1, gain: Self.gain) == Self.gain)
    }

    @Test func highlightedLuminanceStaysUnderTheCap() throws {
        // A gain above 1 counts as 1.
        let gains: [(given: Double, counted: Double)] = [(0.1, 0.1), (0.2, 0.2), (0.4, 0.4), (0.8, 0.8), (1, 1), (3, 1)]
        let pairs: [(normal: RGB, view: RGB)] = Base.pairs(step: 8)
        try #require(pairs.count == 8 * 33, "32 normals and the view itself, eight views")
        for tier in 0...3 {
            let look: TimeglassLook = try Base.look(tier)
            for part in Self.litClasses {
                var highest: Double = 0
                var worst: Double = 0
                var limited: Int = 0
                for palette in 0..<Base.stops.count {
                    for colour in Base.colours(palette) {
                        let point: Inputs = Self.inputs(colour)
                        let role: RGB = Self.expectedRole(part, colour: colour)
                        for pair in pairs {
                            let before: RGB = Self.plain(part, pair, look: look, inputs: point)
                            for gain in gains {
                                let sum: RGB = before + role * gain.counted
                                if Base.luminance(sum) > Self.raisedCap { limited += 1 }
                                let expected: RGB = Base.capped(sum, Self.raisedCap)
                                let after: RGB = Self.lit(part, pair, look: look, inputs: point, gain: gain.given)
                                highest = max(highest, Base.luminance(after))
                                worst = max(worst, Base.difference(after, expected))
                            }
                        }
                    }
                }
                let label: String = "tier \(tier) \(part)"
                #expect(worst <= Self.tolerance, "\(label): \(worst) from the rule")
                #expect(limited > 0, "\(label): the cap takes effect somewhere")
                #expect(highest <= Self.raisedCap + Self.tolerance, "\(label): \(highest)")
                #expect(highest < Self.glowThreshold, "\(label): \(highest)")
            }
        }
    }

    @Test func rolePerClass() throws {
        let look: TimeglassLook = try Base.look(0)
        let pair: (normal: RGB, view: RGB) = (normal: Base.unit(RGB(0, 0.6, 0.8)), view: Base.authoredView)
        for palette in 0..<Base.stops.count {
            for colour in Base.colours(palette) {
                for part in PartClass.allCases {
                    let role: RGB = TimeglassShading.highlightRole(part, colour: colour)
                    let expected: RGB = Self.expectedRole(part, colour: colour)
                    #expect(role == expected, "palette \(palette) \(part): \(role)")
                    #expect((role != .zero) == Self.litClasses.contains(part), "palette \(palette) \(part)")
                    guard role == .zero else { continue }
                    let point: Inputs = Self.inputs(colour)
                    let before: RGB = Self.plain(part, pair, look: look, inputs: point)
                    let after: RGB = Self.lit(part, pair, look: look, inputs: point, gain: 1)
                    #expect(Self.sameBits(before, after), "palette \(palette) \(part) has no highlight")
                }
            }
        }
    }

    @Test func lookDigestIsUnchanged() {
        #expect(TimeglassLookTable.standard.digest == Self.recordedDigest)
        #expect(TimeglassShading.constants.count == 18, "the highlight adds no encoded constant")
    }
}
