// RippleClockworkCluesTests — feature R03-G02-07 T-R03G0207-018 and T-R03G0207-023 (agent F) (FR-R03G0207-008,
// 010; SC-R03G0207-005; US4, US5; spec clarifications 1, 4, 8; research D5, D9; contracts/guide.md §Ripple
// Clockwork). The colour-independent clues and the comfort mapping of Ripple Clockwork:
// - the clue set: node order 0 … 3 circle, triangle, square, hexagon (solid), nil for 4; capsules plus crosshatch;
//   the gear of dial 0 … 2 diamond, star, ring (stripes), nil for 3; no node uses crosshatch; the eight clues' coverage
//   maps differ in greyscale; darkening 0.45, antialias 0.08; fallback luminance node 0.55, gear 0.30, volume 0.12;
// - over all 100 catalog levels: every node, capsule and dial-driven gear has a clue from the one lookup
//   `ClockClueSet.clue(kind:index:level:)`, the clue pairs of a level differ (capsules share one), gears without a
//   dial, the path and the particle have none; cells are positive and exactly 0.5 × node radius, 0.5 × capsule
//   radius (grid ÷ 1,024) and 2 × `ringTubeRadius`, so a node or capsule spans ≥ 2 cells across its radius and a
//   ring ≥ 2 cells around its orbit; the world radii equal the compiled meshes' (rc-002, rc-022, rc-081);
// - the CPU twin (T-R03G0207-017, the lead's `ClockShading.shade(…clue:position:cell:)`): `clue: nil` and coverage 0
//   equal the plain shading bit for bit, a clue gives encode(clamp(c · (1 − 0.45 · coverage)));
// - comfort (T-R03G0207-023): every shell choice × system flag maps shakeDial → shake / none, lockGear → wobble /
//   none, flashBudget → pulse / outlinedCounter(1.0), none → none; Reduce Motion cuts the camera and steps the
//   preview 16 ticks (else 1); Reduce Flashing's glow graph ends in the flash-limit pass.
// Explicit types, plain loops; no clock, no random source, no time assertion.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreParameters
import VisualCoreShaderSource
import VisualCoreEffectsGraph
import VisualCoreExperience
import RippleClockworkCore
@testable import RippleClockworkScene

@Suite struct RippleClockworkCluesTests {
    typealias Choice = VisualCoreExperience.AccessibilityChoice
    typealias Compiler = RippleClockworkSceneCompiler

    enum TestError: Error, Sendable {
        case missing(String)
    }

    /// The expected node clues by order (research D5).
    static let expectedNodes: [(ClueShape, CluePattern, String)] = [
        (.circle, .solid, "circle"), (.triangle, .solid, "triangle"), (.square, .solid, "square"),
        (.hexagon, .solid, "hexagon"),
    ]
    /// The expected dial-gear clues by dial index (research D5).
    static let expectedGears: [(ClueShape, CluePattern, String)] = [
        (.diamond, .stripes, "diamonds"), (.star, .stripes, "stars"), (.ring, .stripes, "rings"),
    ]
    /// Surface normals of the twin sweep: each axis dominant, both signs.
    static let normals: [SIMD3<Double>] = [
        SIMD3<Double>(1, 0.2, 0.1), SIMD3<Double>(0.1, 1, 0.3), SIMD3<Double>(0.2, 0.1, 1),
        SIMD3<Double>(-1, 0.3, 0.2), SIMD3<Double>(0.3, -1, 0.1), SIMD3<Double>(0.1, 0.2, -1),
    ]
    /// The view direction of the twin sweep.
    static let toViewer: SIMD3<Double> = SIMD3<Double>(0.3, -0.4, 0.87)
    /// Lattice points per axis across one clue cell.
    static let lattice: Int = 8
    /// The reject cues of the rule kernel.
    static let rejectCues: [RejectCue] = [.shakeDial, .lockGear, .flashBudget, .none]

    // MARK: Shared catalog

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<ClockCurriculum, ClockCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<ClockCurriculum, ClockCurriculumError> {
        do {
            return .success(try ClockCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The level `id` of the catalog.
    static func level(_ id: String) throws -> RippleClockworkLevel {
        let curriculum: ClockCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry.level }
        throw TestError.missing("level \(id)")
    }

    /// A clue as one comparable key: shape × 16 + pattern.
    static func key(_ clue: ClockClue) -> Int {
        clue.shape.rawValue * 16 + clue.pattern.rawValue
    }

    /// The resolution of a choice against a system flag: on → true, off → false, system → the flag.
    static func resolve(_ choice: Choice, _ flag: Bool) -> Bool {
        switch choice {
        case .on: return true
        case .off: return false
        case .system: return flag
        }
    }

    /// A comfort of the standard guide settings with the given shell choices and no system flag set.
    static func comfort(flashing: Choice, motion: Choice) -> GuideComfort {
        GuideComfort(settings: GuideSettings.standard, shellReduceFlashing: flashing, shellReduceMotion: motion,
                     system: GuideSystemFlags.standard)
    }

    /// Whether part `kind` number `index` of `level` has a clue (the lookup's result is a tuple, not Equatable).
    static func hasClue(_ kind: ClockPartKind, _ index: Int, _ level: RippleClockworkLevel) -> Bool {
        ClockClueSet.clue(kind: kind, index: index, level: level) != nil
    }

    /// The world radius of a grid radius: r ÷ 1,024, as the scene compiler builds the meshes.
    static func world(_ radius: Int) -> Double {
        Double(radius) / 1_024
    }

    // MARK: Clue set (T-R03G0207-018, FR-R03G0207-008)

    @Test func nodeCluesGainCornersWithOrder() throws {
        for order in 0..<4 {
            let clue: ClockClue = try #require(ClockClueSet.node(order: order))
            let expected: (ClueShape, CluePattern, String) = Self.expectedNodes[order]
            #expect(clue.shape == expected.0, "node \(order) shape")
            #expect(clue.pattern == expected.1, "node \(order) pattern")
            #expect(clue.name == expected.2, "node \(order) name")
            #expect(clue.pattern != .crosshatch, "node \(order) never uses the capsule pattern")
        }
        #expect(ClockClueSet.node(order: 4) == nil)
        #expect(ClockClueSet.node(order: -1) == nil)
        #expect(ClockClueSet.node(order: 12) == nil)
    }

    @Test func capsuleAndGearClues() throws {
        #expect(ClockClueSet.capsule == ClockClue(shape: .plus, pattern: .crosshatch, name: "crosses"))
        for dial in 0..<3 {
            let clue: ClockClue = try #require(ClockClueSet.gear(dial: dial))
            let expected: (ClueShape, CluePattern, String) = Self.expectedGears[dial]
            #expect(clue.shape == expected.0, "dial \(dial) shape")
            #expect(clue.pattern == expected.1, "dial \(dial) pattern")
            #expect(clue.name == expected.2, "dial \(dial) name")
        }
        #expect(ClockClueSet.gear(dial: 3) == nil)
        #expect(ClockClueSet.gear(dial: -1) == nil)
    }

    @Test func allEightCluesDifferAndConstantsHold() throws {
        var clues: [ClockClue] = []
        for order in 0..<4 { clues.append(try #require(ClockClueSet.node(order: order))) }
        clues.append(ClockClueSet.capsule)
        for dial in 0..<3 { clues.append(try #require(ClockClueSet.gear(dial: dial))) }
        var keys: Set<Int> = []
        var names: Set<String> = []
        for clue in clues {
            keys.insert(Self.key(clue))
            names.insert(clue.name)
        }
        #expect(keys.count == 8, "the eight (shape, pattern) pairs differ")
        #expect(names.count == 8, "the eight spoken names differ")
        #expect(ClockClueSet.darkening == 0.45)
        #expect(ClockClueSet.antialias == 0.08)
        #expect(ClockClueSet.fallbackLuminance(.node) == 0.55)
        #expect(ClockClueSet.fallbackLuminance(.gear) == 0.30)
        #expect(ClockClueSet.fallbackLuminance(.volume) == 0.12)
        #expect(ClockClueSet.fallbackLuminance(.path) == nil)
        #expect(ClockClueSet.fallbackLuminance(.particle) == nil)
        #expect(ClockClueSet.cell(nodeRadius: 2) == 1)
        #expect(ClockClueSet.cell(capsuleRadius: 3) == 1.5)
        #expect(ClockClueSet.cell(ringTubeRadius: 0.05) == 0.1)
    }

    @Test func clueCoverageMapsDifferInGreyscale() throws {
        var clues: [ClockClue] = []
        for order in 0..<4 { clues.append(try #require(ClockClueSet.node(order: order))) }
        clues.append(ClockClueSet.capsule)
        for dial in 0..<3 { clues.append(try #require(ClockClueSet.gear(dial: dial))) }
        let size: Int = 32
        var maps: [[Double]] = []
        for clue in clues {
            var map: [Double] = []
            for j in 0..<size {
                for i in 0..<size {
                    let position: SIMD3<Double> = SIMD3<Double>((Double(i) + 0.5) / Double(size),
                                                                (Double(j) + 0.5) / Double(size), 0)
                    map.append(SurfaceClue.coverage(position: position, normal: SIMD3<Double>(0, 0, 1), cell: 1,
                                                    shape: clue.shape, pattern: clue.pattern,
                                                    antialias: ClockClueSet.antialias))
                }
            }
            maps.append(map)
        }
        var smallest: Double = .infinity
        for a in 0..<maps.count {
            for b in (a + 1)..<maps.count {
                var difference: Double = 0
                for index in 0..<maps[a].count { difference += abs(maps[a][index] - maps[b][index]) }
                smallest = min(smallest, difference)
                #expect(difference > 20, "\(clues[a].name) and \(clues[b].name) differ in greyscale (\(difference))")
            }
        }
        print("PROBE clue-maps pairs=28 smallestDifference=\(smallest)")
    }

    // MARK: The one lookup over the catalog (T-R03G0207-018, SC-R03G0207-005)

    @Test func everyCatalogLevelHasDistinctCluesAndValidCells() throws {
        let curriculum: ClockCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        var clued: Int = 0
        for entry in curriculum.entries {
            let level: RippleClockworkLevel = entry.level
            let id: String = level.id
            var keys: Set<Int> = []
            var distinct: Int = 0
            for index in 0..<level.nodes.count {
                let found: (clue: ClockClue, cell: Double) = try #require(
                    ClockClueSet.clue(kind: .node, index: index, level: level), "\(id) node \(index)")
                let radius: Double = Self.world(level.nodes[index].radius)
                #expect(found.clue == ClockClueSet.node(order: level.nodes[index].order), "\(id) node \(index)")
                #expect(found.clue.pattern != .crosshatch, "\(id) node \(index) pattern")
                #expect(found.cell > 0 && found.cell.isFinite, "\(id) node \(index) cell")
                #expect(found.cell == 0.5 * radius, "\(id) node \(index) cell = 0.5 × radius")
                #expect(radius / found.cell >= 2, "\(id) node \(index): ≥ 2 cells across the radius")
                keys.insert(Self.key(found.clue))
                distinct += 1
                clued += 1
            }
            for index in 0..<level.volumes.count {
                let found: (clue: ClockClue, cell: Double) = try #require(
                    ClockClueSet.clue(kind: .volume, index: index, level: level), "\(id) volume \(index)")
                let radius: Double = Self.world(level.volumes[index].radius)
                #expect(found.clue == ClockClueSet.capsule, "\(id) volume \(index)")
                #expect(found.cell > 0 && found.cell.isFinite, "\(id) volume \(index) cell")
                #expect(found.cell == 0.5 * radius, "\(id) volume \(index) cell = 0.5 × radius")
                #expect(radius / found.cell >= 2, "\(id) volume \(index): ≥ 2 cells across the radius")
                keys.insert(Self.key(found.clue))
                clued += 1
            }
            if !level.volumes.isEmpty { distinct += 1 }
            let reach: Double = Compiler.reach(level)
            for index in 0..<level.gears.count {
                var dial: Int? = nil
                for (d, phase) in level.dials.enumerated() where phase.gear == index && dial == nil { dial = d }
                let found: (clue: ClockClue, cell: Double)? = ClockClueSet.clue(kind: .gear, index: index,
                                                                                 level: level)
                guard let dial else {
                    #expect(!Self.hasClue(.gear, index, level), "\(id) gear \(index) has no dial, so no clue")
                    #expect(ClockClueSet.fallbackLuminance(kind: .gear, index: index, level: level) == nil)
                    continue
                }
                let clue: (clue: ClockClue, cell: Double) = try #require(found, "\(id) gear \(index)")
                let gear: ClockGear = level.gears[index]
                let tube: Double = Compiler.ringTubeRadius(gear, reach: reach)
                #expect(clue.clue == ClockClueSet.gear(dial: dial), "\(id) gear \(index) dial \(dial)")
                #expect(clue.cell > 0 && clue.cell.isFinite, "\(id) gear \(index) cell")
                #expect(clue.cell == 2 * tube, "\(id) gear \(index) cell = 2 × tube radius")
                let orbit: Double = 2 * Double.pi * Self.world(gear.radius)
                #expect(orbit / clue.cell >= 2, "\(id) gear \(index): ≥ 2 cells around the ring")
                #expect(ClockClueSet.fallbackLuminance(kind: .gear, index: index, level: level) == 0.30)
                keys.insert(Self.key(clue.clue))
                distinct += 1
                clued += 1
            }
            #expect(keys.count == distinct, "\(id): the clue pairs differ (\(keys.count) of \(distinct))")
            #expect(!Self.hasClue(.path, 0, level), "\(id) path")
            #expect(!Self.hasClue(.particle, 0, level), "\(id) particle")
        }
        print("PROBE clue-catalog levels=100 cluedParts=\(clued)")
    }

    @Test func rc081CarriesEveryClueClassAndLookupRefusesOutsideItsKinds() throws {
        let level: RippleClockworkLevel = try Self.level("rc-081")
        #expect(level.dials.count == 3 && level.nodes.count == 3 && level.volumes.count == 2)
        var keys: Set<Int> = []
        for index in 0..<level.nodes.count {
            let found: (clue: ClockClue, cell: Double) = try #require(
                ClockClueSet.clue(kind: .node, index: index, level: level))
            #expect(found.clue.name == Self.expectedNodes[index].2, "rc-081 node \(index)")
            keys.insert(Self.key(found.clue))
        }
        for (d, dial) in level.dials.enumerated() {
            let found: (clue: ClockClue, cell: Double) = try #require(
                ClockClueSet.clue(kind: .gear, index: dial.gear, level: level))
            #expect(found.clue.name == Self.expectedGears[d].2, "rc-081 dial \(d)")
            #expect(ClockClueSet.dialIndex(gear: dial.gear, level: level) == d)
            keys.insert(Self.key(found.clue))
        }
        keys.insert(Self.key(ClockClueSet.capsule))
        #expect(keys.count == 7, "rc-081: 3 node, 3 gear and 1 capsule pair, all different")
        let kinds: [ClockPartKind] = [.node, .volume, .gear]
        for kind in kinds {
            #expect(!Self.hasClue(kind, -1, level), "\(kind) −1")
            #expect(!Self.hasClue(kind, 99, level), "\(kind) 99")
            #expect(ClockClueSet.fallbackLuminance(kind: kind, index: 99, level: level) == nil, "\(kind) 99")
        }
        #expect(ClockClueSet.fallbackLuminance(kind: .node, index: 0, level: level) == 0.55)
        #expect(ClockClueSet.fallbackLuminance(kind: .volume, index: 0, level: level) == 0.12)
        #expect(ClockClueSet.fallbackLuminance(kind: .path, index: 0, level: level) == nil)
    }

    @Test func cellRadiiEqualTheCompiledMeshes() throws {
        for id in ["rc-002", "rc-022", "rc-081"] {
            let level: RippleClockworkLevel = try Self.level(id)
            let snapshot: ClockSceneSnapshot = try Compiler.compile(level, settings: level.startSettings, tick: 0,
                                                                    tier: 0)
            var checked: Int = 0
            for part in snapshot.parts where part.kind == .node || part.kind == .volume {
                let found: (clue: ClockClue, cell: Double) = try #require(
                    ClockClueSet.clue(kind: part.kind, index: part.index, level: level), "\(id) \(part.kind)")
                let a: Vec3
                let b: Vec3
                if part.kind == .node {
                    a = Compiler.world(level.nodes[part.index].centre)
                    b = a
                } else {
                    a = Compiler.world(level.volumes[part.index].a)
                    b = Compiler.world(level.volumes[part.index].b)
                }
                var largest: Double = 0
                for point in part.mesh.positions {
                    largest = max(largest, Self.segmentDistance(point, a, b))
                }
                let extent: Double = max(abs(a.x), abs(a.y), abs(a.z), abs(b.x), abs(b.y), abs(b.z))
                let radius: Double = 2 * found.cell
                #expect(abs(largest - radius) <= 1e-6 * (1 + extent),
                        "\(id) \(part.kind) \(part.index): mesh radius \(largest) = 2 × cell \(radius)")
                checked += 1
            }
            #expect(checked == level.nodes.count + level.volumes.count, "\(id): every node and capsule checked")
        }
    }

    /// The distance from `p` to the segment `a` … `b` (a point when a = b).
    static func segmentDistance(_ p: Vec3, _ a: Vec3, _ b: Vec3) -> Double {
        let ab: SIMD3<Double> = SIMD3<Double>(b.x - a.x, b.y - a.y, b.z - a.z)
        let ap: SIMD3<Double> = SIMD3<Double>(p.x - a.x, p.y - a.y, p.z - a.z)
        let lengthSquared: Double = (ab * ab).sum()
        let t: Double = lengthSquared > 0 ? min(max((ap * ab).sum() / lengthSquared, 0), 1) : 0
        let d: SIMD3<Double> = ap - ab * t
        return (d * d).sum().squareRoot()
    }

    // MARK: CPU twin (T-R03G0207-017, lead's ClockShading overload; research D5)

    @Test func twinDarkensByCoverageAndEqualsThePlainShadingWhereUncovered() throws {
        let level: RippleClockworkLevel = try Self.level("rc-081")
        let look: ClockLook = try ClockLookTable.standard.tier(0)
        let firstDialGear: Int = level.dials[0].gear
        let parts: [(ClockPartKind, Int, ClockPartClass, SIMD3<Double>, Double)] = [
            (.node, 0, .node, ClockColorRole.node.linear, 0),
            (.volume, 0, .matte, ClockColorRole.volume.linear, 0),
            (.gear, firstDialGear, .ring, ClockColorRole.gear.linear, 0),
            (.gear, firstDialGear, .ring, ClockColorRole.gear.linear, 1),
        ]
        var compared: Int = 0
        var uncovered: Int = 0
        var fullyCovered: Int = 0
        var maxError: Double = 0
        var nilMismatches: Int = 0
        var uncoveredMismatches: Int = 0
        for (kind, index, partClass, role, highlight) in parts {
            let found: (clue: ClockClue, cell: Double) = try #require(
                ClockClueSet.clue(kind: kind, index: index, level: level), "\(kind) \(index)")
            let cell: Double = found.cell
            let offset: SIMD3<Double> = SIMD3<Double>(0.013, 0.007, 0.011) * cell
            for normal in Self.normals {
                let plain: SIMD3<Double> = ClockShading.shade(partClass, role: role, normal: normal,
                                                              toViewer: Self.toViewer, look: look, sheet: 0,
                                                              highlight: highlight)
                let linear: SIMD3<Double> = ClockShading.linearColor(partClass, role: role, normal: normal,
                                                                     toViewer: Self.toViewer, look: look, sheet: 0,
                                                                     highlight: highlight)
                for k in 0..<Self.lattice {
                    for j in 0..<Self.lattice {
                        for i in 0..<Self.lattice {
                            let unit: SIMD3<Double> = SIMD3<Double>(Double(i), Double(j), Double(k))
                            let position: SIMD3<Double> = unit * (cell / Double(Self.lattice)) + offset
                            let none: SIMD3<Double> = ClockShading.shade(
                                partClass, role: role, normal: normal, toViewer: Self.toViewer, look: look,
                                sheet: 0, highlight: highlight, clue: nil, position: position, cell: cell)
                            if none != plain { nilMismatches += 1 }
                            let clued: SIMD3<Double> = ClockShading.shade(
                                partClass, role: role, normal: normal, toViewer: Self.toViewer, look: look,
                                sheet: 0, highlight: highlight, clue: found.clue, position: position, cell: cell)
                            let coverage: Double = SurfaceClue.coverage(
                                position: position, normal: normal, cell: cell, shape: found.clue.shape,
                                pattern: found.clue.pattern, antialias: ClockClueSet.antialias)
                            if coverage == 0 {
                                uncovered += 1
                                if clued != plain { uncoveredMismatches += 1 }
                                continue
                            }
                            if coverage > 0.999 { fullyCovered += 1 }
                            let factor: Double = 1 - ClockClueSet.darkening * coverage
                            let darker: SIMD3<Double> = linear * factor
                            let clamped: SIMD3<Double> = SIMD3<Double>(min(max(darker.x, 0), 1),
                                                                       min(max(darker.y, 0), 1),
                                                                       min(max(darker.z, 0), 1))
                            let expected: SIMD3<Double> = LitShading.encode(clamped)
                            for channel in 0..<3 {
                                maxError = max(maxError, abs(clued[channel] - expected[channel]))
                            }
                            compared += 1
                        }
                    }
                }
            }
        }
        print("PROBE clue-twin compared=\(compared) uncovered=\(uncovered) covered=\(fullyCovered) max=\(maxError)")
        #expect(nilMismatches == 0, "clue nil equals the plain shading bit for bit")
        #expect(uncoveredMismatches == 0, "coverage 0 equals the plain shading bit for bit")
        #expect(compared > 100, "enough covered samples")
        #expect(uncovered > 100, "enough uncovered samples")
        #expect(fullyCovered > 0, "some samples fully covered")
        #expect(maxError <= 1e-12, "darkening is 0.45 × coverage on the linear colour before clamp and encode")
    }

    // MARK: Comfort mapping (T-R03G0207-018, T-R03G0207-023, FR-R03G0207-010)

    @Test func cueMappingFollowsEveryShellChoiceAndSystemFlag() {
        let choices: [Choice] = [.system, .on, .off]
        let bools: [Bool] = [false, true]
        var cases: Int = 0
        for flashing in choices {
            for motion in choices {
                for systemFlashing in bools {
                    for systemMotion in bools {
                        let system: GuideSystemFlags = GuideSystemFlags(
                            differentiateWithoutColor: false, reduceMotion: systemMotion,
                            reduceFlashing: systemFlashing, colorVisionStandard: true)
                        let comfort: GuideComfort = GuideComfort(
                            settings: GuideSettings.standard, shellReduceFlashing: flashing,
                            shellReduceMotion: motion, system: system)
                        let reduceFlashing: Bool = Self.resolve(flashing, systemFlashing)
                        let reduceMotion: Bool = Self.resolve(motion, systemMotion)
                        Self.checkCues(comfort, reduceFlashing: reduceFlashing, reduceMotion: reduceMotion)
                        cases += 1
                    }
                }
            }
        }
        #expect(cases == 36)
    }

    /// Checks the four cue presentations and the preview step of one comfort.
    static func checkCues(_ comfort: GuideComfort, reduceFlashing: Bool, reduceMotion: Bool) {
        let label: String = "flashing \(reduceFlashing) motion \(reduceMotion)"
        let shake: GuideCuePresentation = reduceMotion ? GuideCuePresentation.none : .shake(0.25)
        let wobble: GuideCuePresentation = reduceMotion ? GuideCuePresentation.none : .wobble(0.25)
        let budget: GuideCuePresentation = reduceFlashing ? .outlinedCounter(1.0) : .pulse
        #expect(ClockComfortMapping.cue(.shakeDial, comfort: comfort) == shake, "shakeDial \(label)")
        #expect(ClockComfortMapping.cue(.lockGear, comfort: comfort) == wobble, "lockGear \(label)")
        #expect(ClockComfortMapping.cue(.flashBudget, comfort: comfort) == budget, "flashBudget \(label)")
        #expect(ClockComfortMapping.cue(RejectCue.none, comfort: comfort) == GuideCuePresentation.none, "\(label)")
        #expect(ClockComfortMapping.previewStepTicks(comfort: comfort) == (reduceMotion ? 16 : 1), "\(label)")
        for cue in rejectCues {
            #expect(ClockComfortMapping.cue(cue, comfort: comfort)
                    == GuideCelebration.cue(ClockComfortMapping.refusalCue(cue), comfort: comfort), "\(cue) \(label)")
        }
    }

    @Test func refusalCueMapsEachRuleCue() {
        #expect(ClockComfortMapping.refusalCue(.shakeDial) == .shake)
        #expect(ClockComfortMapping.refusalCue(.lockGear) == .lock)
        #expect(ClockComfortMapping.refusalCue(.flashBudget) == .flashBudget)
        #expect(ClockComfortMapping.refusalCue(RejectCue.none) == GuideRefusalCue.none)
    }

    @Test func reduceMotionDropsShakeAndWobbleCutsTheCameraAndStepsThePreview() {
        let calm: GuideComfort = Self.comfort(flashing: .off, motion: .on)
        #expect(calm.reduceMotion && !calm.reduceFlashing)
        #expect(ClockComfortMapping.cue(.shakeDial, comfort: calm) == GuideCuePresentation.none)
        #expect(ClockComfortMapping.cue(.lockGear, comfort: calm) == GuideCuePresentation.none)
        #expect(ClockComfortMapping.cue(.flashBudget, comfort: calm) == .pulse)
        #expect(calm.cameraTransition == .cut)
        #expect(!calm.spinInterpolation)
        #expect(ClockComfortMapping.previewStepTicks(comfort: calm) == 16)
        let lively: GuideComfort = Self.comfort(flashing: .off, motion: .off)
        #expect(ClockComfortMapping.cue(.shakeDial, comfort: lively) == .shake(0.25))
        #expect(ClockComfortMapping.cue(.lockGear, comfort: lively) == .wobble(0.25))
        #expect(lively.cameraTransition == .glide(0.35))
        #expect(ClockComfortMapping.previewStepTicks(comfort: lively) == 1)
    }

    @Test func reduceFlashingOutlinesTheCounterAndLimitsTheGlow() throws {
        let calm: GuideComfort = Self.comfort(flashing: .on, motion: .off)
        #expect(calm.reduceFlashing && !calm.reduceMotion)
        #expect(ClockComfortMapping.cue(.flashBudget, comfort: calm) == .outlinedCounter(1.0))
        #expect(ClockComfortMapping.cue(.shakeDial, comfort: calm) == .shake(0.25))
        #expect(ClockComfortMapping.previewStepTicks(comfort: calm) == 1)
        for tier in 0...2 {
            let graph: EffectGraphDescription = try #require(
                ClockLookTable.standard.glowGraph(tier: tier, reduceFlashing: calm.reduceFlashing))
            let last: EffectPassDescription = try #require(graph.passes.last)
            #expect(last.type == "flashLimit", "tier \(tier): Reduce Flashing ends the glow in the flash limit")
            #expect(graph.output == last.output, "tier \(tier): the limited output is the graph's")
            let plain: EffectGraphDescription = try #require(
                ClockLookTable.standard.glowGraph(tier: tier, reduceFlashing: false))
            #expect(plain.passes.count == 1, "tier \(tier): no flash limit without Reduce Flashing")
        }
        #expect(ClockLookTable.standard.glowGraph(tier: 3, reduceFlashing: true) == nil)
    }
}
