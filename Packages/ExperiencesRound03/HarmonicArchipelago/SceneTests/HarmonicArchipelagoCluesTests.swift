// HarmonicArchipelagoCluesTests — feature R03-G04-07 T-R03G0407-014 and T-R03G0407-018 (agent E) (FR-R03G0407-008,
// 010, 011; SC-R03G0407-005, 006; US4, US5; spec clarifications 1, 3; edge case "Clue on the unlit fallback";
// research D4, D8; plan A5; contracts/guide.md §HarmonicArchipelagoScene). The colour-independent clues and the
// comfort mapping of Harmonic Archipelago:
// - the clue table (T-R03G0407-014): bridge b → [circle, triangle, square, diamond, star][b], solid when it holds and
//   stripes when unsafe; stones the bridge's shape dotted; the storm part (index 0) plus crosshatched; islands, out of
//   range indices and a level without volumes give nil; names "<shape>, <pattern>";
// - the compiled scenes of ha-021, ha-041 and ha-081: every part's (kind, index) gives its clue (islands none), and
//   every curriculum bridge has a stone part, so a stone part's index is its bridge (plan A5);
// - on ha-021, ha-041 and ha-081 at the start and at the solver's witness target, two membranes carry equal clues
//   exactly when they are the same bridge in the same verdict; the verdict is the drawing's held or ghost state
//   (`ArchipelagoMembraneStates`) and an independent recomputation from the field; no membrane or stone is
//   crosshatched; cells 0.30, 0.5 × the smallest stone radius, 0.5 × the smallest capsule radius;
// - comfort (T-R03G0407-014, T-R03G0407-018): every shell choice × system flag maps shakeIsland → shake / none,
//   lockIsland → wobble / none, flashBudget → pulse / outlinedCounter(1.0), none → none; the beat and the membrane
//   tick are 0 under Reduce Motion; the fallback notice shows only with clues on and the fallback active; Reduce
//   Motion cuts the camera; Reduce Flashing's glow (`GlowSetting.graph(reduceFlashing: true)` of each glowing tier)
//   ends in the flash-limit pass; the reduced celebration sampled at 60 Hz for 2 s through
//   `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped (≤ 1e-9, SC-R03G0407-006), while the normal pulse is;
// - `settingsLeavePlayAndProgressUnchanged` (FR-R03G0407-011): every guide setting under every system flag leaves the
//   play and the progress bytes unchanged.
// Flash proxy: the brightest capped part's luminance under the celebration, `ArchipelagoShading.islandCap` (0.26) ×
// glow factor (0.26 … 0.325 reduced).
// Explicit types, plain loops; no clock, no random source, no time assertion.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreParameters
import VisualCoreEffectsGraph
import VisualCoreExperience
import HarmonicArchipelagoCore
@testable import HarmonicArchipelagoScene

@Suite struct HarmonicArchipelagoCluesTests {
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    enum TestError: Error, Sendable {
        case missing(String)
    }

    /// The reject cues of the rule kernel.
    static let rejectCues: [ArchipelagoCue] = [.shakeIsland, .lockIsland, .flashBudget, .none]
    /// The frame interval of the flash trace: 60 Hz.
    static let frame: Double = 1.0 / 60.0
    /// Beats that pass through unchanged without Reduce Motion.
    static let beats: [Int] = [0, 1, 59, 60, 419, 420, 1_000, -7]
    /// The still levels (a shared island, crossing bridges, drift).
    static let stillLevels: [String] = ["ha-021", "ha-041", "ha-081"]
    /// The expected shape names of bridges 0 … 4.
    static let shapeNames: [String] = ["circle", "triangle", "square", "diamond", "star"]

    // MARK: Shared catalog

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<ArchipelagoCurriculum, ArchipelagoCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<ArchipelagoCurriculum, ArchipelagoCurriculumError> {
        do {
            return .success(try ArchipelagoCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> ArchipelagoCurriculumEntry {
        let curriculum: ArchipelagoCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw TestError.missing("level \(id)")
    }

    /// The solver's witness target of `level` from its start.
    static func witnessTarget(_ level: HarmonicArchipelagoLevel) throws -> ArchipelagoSettings {
        let result: ArchipelagoSolverResult = try HarmonicArchipelagoSolver.solve(level)
        switch result {
        case .solved(let witness), .trivial(let witness):
            return witness.target
        case .unsolvable, .undecided:
            throw TestError.missing("witness of \(level.id)")
        }
    }

    /// The held verdicts recomputed here from the field: bridge b holds when its own constraint holds and every
    /// clearance pair containing b holds.
    static func heldTable(_ level: HarmonicArchipelagoLevel, _ settings: ArchipelagoSettings) -> [Bool] {
        let count: Int = level.bridges.count
        var held: [Bool] = []
        for bridge in 0..<count {
            var holds: Bool = HarmonicArchipelagoField.bridgeHolds(level, bridge: bridge, settings: settings)
            for other in 0..<count where other != bridge {
                let first: Int = min(bridge, other)
                let second: Int = max(bridge, other)
                if !HarmonicArchipelagoField.clearanceHolds(level, first: first, second: second, settings: settings) {
                    holds = false
                }
            }
            held.append(holds)
        }
        return held
    }

    /// A clue as one comparable key: shape × 16 + pattern.
    static func key(_ clue: ArchipelagoClue) -> Int {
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

    /// The flash-limiter proxy of a glow factor: the brightest capped part's luminance, 0.26 × factor.
    static func measured(_ factor: Double) -> Double {
        ArchipelagoShading.islandCap * factor
    }

    // MARK: Clue table (T-R03G0407-014, FR-R03G0407-008)

    @Test func clueTableNamesEachBridgeAndVerdict() throws {
        let expected: [ClueShape] = [.circle, .triangle, .square, .diamond, .star]
        #expect(ArchipelagoClueSet.bridgeShapes == expected)
        #expect(Set<ClueShape>(ArchipelagoClueSet.bridgeShapes).count == 5, "five distinct shapes")
        var keys: Set<Int> = []
        for bridge in 0..<5 {
            let shape: ClueShape = expected[bridge]
            let name: String = Self.shapeNames[bridge]
            let solid: ArchipelagoClue = try #require(ArchipelagoClueSet.membrane(bridge: bridge, holds: true))
            let stripes: ArchipelagoClue = try #require(ArchipelagoClueSet.membrane(bridge: bridge, holds: false))
            let dots: ArchipelagoClue = try #require(ArchipelagoClueSet.stones(bridge: bridge))
            #expect(solid == ArchipelagoClue(shape: shape, pattern: .solid, name: name + ", solid"), "bridge \(bridge)")
            #expect(stripes == ArchipelagoClue(shape: shape, pattern: .stripes, name: name + ", stripes"),
                    "bridge \(bridge)")
            #expect(dots == ArchipelagoClue(shape: shape, pattern: .dots, name: name + ", dots"), "bridge \(bridge)")
            keys.insert(Self.key(solid))
            keys.insert(Self.key(stripes))
            keys.insert(Self.key(dots))
        }
        let storm: ArchipelagoClue = ArchipelagoClueSet.storm
        #expect(storm == ArchipelagoClue(shape: .plus, pattern: .crosshatch, name: "plus, crosshatch"))
        keys.insert(Self.key(storm))
        #expect(keys.count == 16, "15 bridge clues and the storm clue are all distinct")
        for bridge in [-1, 5, 6, 100] {
            #expect(ArchipelagoClueSet.membrane(bridge: bridge, holds: true) == nil, "bridge \(bridge)")
            #expect(ArchipelagoClueSet.stones(bridge: bridge) == nil, "bridge \(bridge)")
        }
    }

    @Test func constantsHold() {
        #expect(ArchipelagoClueSet.darkening == 0.45)
        #expect(ArchipelagoClueSet.antialias == 0.08)
        #expect(ArchipelagoClueSet.membraneCell == 0.30)
        #expect(ArchipelagoClueSet.membraneCell == HarmonicArchipelagoSceneCompiler.stripWidth)
        #expect(ArchipelagoClueSet.stoneCellFraction == 0.5)
        #expect(ArchipelagoClueSet.stormCellFraction == 0.5)
        #expect(ArchipelagoComfortMapping.fallbackNotice == "Bridge marks need the full renderer.")
    }

    @Test func lookupFollowsKindIndexAndLevel() throws {
        let level: HarmonicArchipelagoLevel = try Self.entry("ha-081").level
        let start: ArchipelagoSettings = level.startSettings
        for island in 0..<level.islands.count {
            #expect(ArchipelagoClueSet.clue(kind: .island, index: island, level: level, settings: start) == nil,
                    "island \(island) carries no clue")
        }
        let bridges: Int = level.bridges.count
        let kinds: [ArchipelagoPartKind] = [.membrane, .stones]
        for kind in kinds {
            #expect(ArchipelagoClueSet.clue(kind: kind, index: -1, level: level, settings: start) == nil, "\(kind)")
            #expect(ArchipelagoClueSet.clue(kind: kind, index: bridges, level: level, settings: start) == nil,
                    "\(kind)")
        }
        #expect(ArchipelagoClueSet.clue(kind: .storm, index: 1, level: level, settings: start) == nil)
        #expect(ArchipelagoClueSet.clue(kind: .storm, index: -1, level: level, settings: start) == nil)
        let storm: (clue: ArchipelagoClue, cell: Double) =
            try #require(ArchipelagoClueSet.clue(kind: .storm, index: 0, level: level, settings: start))
        #expect(storm.clue == ArchipelagoClueSet.storm)
        // ha-021 has no storm volume, so no storm part and no storm clue.
        let calm: HarmonicArchipelagoLevel = try Self.entry("ha-021").level
        #expect(calm.volumes.isEmpty)
        #expect(ArchipelagoClueSet.clue(kind: .storm, index: 0, level: calm, settings: calm.startSettings) == nil)
    }

    @Test func compiledPartsCarryTheirClues() throws {
        for id in Self.stillLevels {
            let level: HarmonicArchipelagoLevel = try Self.entry(id).level
            let settings: ArchipelagoSettings = level.startSettings
            let snapshot: ArchipelagoSceneSnapshot = try HarmonicArchipelagoSceneCompiler.compile(
                level, settings: settings, tick: 0, tier: 0)
            let held: [Bool] = ArchipelagoMembraneStates(level: level, settings: settings).held
            var stoneParts: Int = 0
            var stormParts: Int = 0
            for part in snapshot.parts {
                let label: String = "\(id) \(part.kind.rawValue) \(part.index)"
                let found: (clue: ArchipelagoClue, cell: Double)? =
                    ArchipelagoClueSet.clue(kind: part.kind, index: part.index, level: level, settings: settings)
                switch part.kind {
                case .island:
                    #expect(found == nil, "\(label): islands carry none")
                case .membrane:
                    let clue: ArchipelagoClue = try #require(found?.clue, "\(label)")
                    #expect(clue.shape == ArchipelagoClueSet.bridgeShapes[part.index], "\(label)")
                    #expect(clue.pattern == (held[part.index] ? .solid : .stripes), "\(label)")
                case .stones:
                    let clue: ArchipelagoClue = try #require(found?.clue, "\(label)")
                    #expect(clue == ArchipelagoClueSet.stones(bridge: part.index), "\(label): its bridge, dotted")
                    stoneParts += 1
                case .storm:
                    #expect(part.index == 0, "\(label)")
                    #expect(found?.clue == ArchipelagoClueSet.storm, "\(label)")
                    stormParts += 1
                }
            }
            var bridgesWithStones: Set<Int> = []
            for stone in level.stones { bridgesWithStones.insert(stone.bridge) }
            #expect(stoneParts == bridgesWithStones.count, "\(id): one stone part per bridge with stones")
            #expect(stormParts == (level.volumes.isEmpty ? 0 : 1), "\(id): one storm part when there are volumes")
        }
    }

    /// Plan A5: a stone part exists only for a bridge with stones and carries the bridge as its index. Every bridge
    /// of the 100 levels has stones and there are at most 5 bridges, so every membrane and stone part has a clue and
    /// the stone part index equals its position in bridge order.
    @Test func everyCurriculumBridgeHasAMembraneAndStoneClue() throws {
        let curriculum: ArchipelagoCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        var bridges: Int = 0
        for entry in curriculum.entries {
            let level: HarmonicArchipelagoLevel = entry.level
            let settings: ArchipelagoSettings = level.startSettings
            #expect(level.bridges.count <= ArchipelagoClueSet.bridgeShapes.count, "\(level.id): at most 5 bridges")
            for bridge in 0..<level.bridges.count {
                var hasStones: Bool = false
                for stone in level.stones where stone.bridge == bridge { hasStones = true }
                #expect(hasStones, "\(level.id) bridge \(bridge) has stones")
                #expect(ArchipelagoClueSet.clue(kind: .membrane, index: bridge, level: level,
                                                settings: settings) != nil, "\(level.id) membrane \(bridge)")
                #expect(ArchipelagoClueSet.clue(kind: .stones, index: bridge, level: level,
                                                settings: settings) != nil, "\(level.id) stones \(bridge)")
                bridges += 1
            }
        }
        print("PROBE ha-clue-bridges levels=100 bridges=\(bridges)")
    }

    @Test func equalCluesExactlyWhenSameBridgeAndVerdict() throws {
        var unsafe: Int = 0
        for id in Self.stillLevels {
            let level: HarmonicArchipelagoLevel = try Self.entry(id).level
            let target: ArchipelagoSettings = try Self.witnessTarget(level)
            let settingsList: [ArchipelagoSettings] = [level.startSettings, target]
            var bridgeOf: [Int] = []
            var heldOf: [Bool] = []
            var clues: [ArchipelagoClue] = []
            for (which, settings) in settingsList.enumerated() {
                let held: [Bool] = ArchipelagoMembraneStates(level: level, settings: settings).held
                #expect(held == Self.heldTable(level, settings), "\(id) setting \(which): the field's verdicts")
                if which == 1 {
                    #expect(held.allSatisfy { (value: Bool) -> Bool in value }, "\(id): all hold at the target")
                }
                for bridge in 0..<level.bridges.count {
                    let label: String = "\(id) setting \(which) bridge \(bridge)"
                    let membrane: (clue: ArchipelagoClue, cell: Double) = try #require(
                        ArchipelagoClueSet.clue(kind: .membrane, index: bridge, level: level, settings: settings),
                        "\(label)")
                    let stones: (clue: ArchipelagoClue, cell: Double) = try #require(
                        ArchipelagoClueSet.clue(kind: .stones, index: bridge, level: level, settings: settings),
                        "\(label)")
                    #expect(membrane.clue.pattern == (held[bridge] ? .solid : .stripes), "\(label)")
                    #expect(membrane.clue.pattern != .crosshatch, "\(label): membranes are never crosshatched")
                    #expect(stones.clue.pattern != .crosshatch, "\(label): stones are never crosshatched")
                    #expect(stones.clue.pattern == .dots, "\(label)")
                    #expect(stones.clue.shape == membrane.clue.shape, "\(label): stones name their bridge")
                    if !held[bridge] { unsafe += 1 }
                    bridgeOf.append(bridge)
                    heldOf.append(held[bridge])
                    clues.append(membrane.clue)
                }
            }
            for i in 0..<clues.count {
                for j in 0..<clues.count where j != i {
                    let same: Bool = bridgeOf[i] == bridgeOf[j] && heldOf[i] == heldOf[j]
                    #expect((clues[i] == clues[j]) == same, "\(id) membranes \(i) and \(j)")
                }
            }
        }
        #expect(unsafe > 0, "some start membrane is unsafe, so the stripes verdict is exercised")
        print("PROBE ha-clue-injective levels=3 unsafe=\(unsafe)")
    }

    @Test func cellsComeFromSceneGeometry() throws {
        for id in Self.stillLevels {
            let level: HarmonicArchipelagoLevel = try Self.entry(id).level
            let settings: ArchipelagoSettings = level.startSettings
            for bridge in 0..<level.bridges.count {
                let membrane: (clue: ArchipelagoClue, cell: Double) = try #require(
                    ArchipelagoClueSet.clue(kind: .membrane, index: bridge, level: level, settings: settings))
                #expect(membrane.cell == 0.30, "\(id) membrane \(bridge)")
                var smallest: Int = Int.max
                for stone in level.stones where stone.bridge == bridge { smallest = min(smallest, stone.radius) }
                let stones: (clue: ArchipelagoClue, cell: Double) = try #require(
                    ArchipelagoClueSet.clue(kind: .stones, index: bridge, level: level, settings: settings))
                #expect(stones.cell == 0.5 * Double(smallest) / 16_384, "\(id) stones \(bridge)")
                #expect(stones.cell > 0, "\(id) stones \(bridge)")
            }
            if !level.volumes.isEmpty {
                var smallest: Int = Int.max
                for volume in level.volumes { smallest = min(smallest, volume.radius) }
                let storm: (clue: ArchipelagoClue, cell: Double) = try #require(
                    ArchipelagoClueSet.clue(kind: .storm, index: 0, level: level, settings: settings))
                #expect(storm.cell == 0.5 * Double(smallest) / 16_384, "\(id) storm")
            }
        }
        // ha-081 pinned (catalog radii): bridge 0's stones 2,131, the one volume 2,048.
        let drift: HarmonicArchipelagoLevel = try Self.entry("ha-081").level
        let first: (clue: ArchipelagoClue, cell: Double) = try #require(
            ArchipelagoClueSet.clue(kind: .stones, index: 0, level: drift, settings: drift.startSettings))
        #expect(first.cell == 0.5 * 2_131 / 16_384)
        let storm: (clue: ArchipelagoClue, cell: Double) = try #require(
            ArchipelagoClueSet.clue(kind: .storm, index: 0, level: drift, settings: drift.startSettings))
        #expect(storm.cell == 0.0625)
    }

    // MARK: Comfort mapping (T-R03G0407-014, T-R03G0407-018, FR-R03G0407-010)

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

    /// Checks the four cue presentations, the camera and the beat of one comfort.
    static func checkCues(_ comfort: GuideComfort, reduceFlashing: Bool, reduceMotion: Bool) {
        let label: String = "flashing \(reduceFlashing) motion \(reduceMotion)"
        let shake: GuideCuePresentation = reduceMotion ? GuideCuePresentation.none : .shake(0.25)
        let wobble: GuideCuePresentation = reduceMotion ? GuideCuePresentation.none : .wobble(0.25)
        let budget: GuideCuePresentation = reduceFlashing ? .outlinedCounter(1.0) : .pulse
        #expect(ArchipelagoComfortMapping.cue(.shakeIsland, comfort: comfort) == shake, "shakeIsland \(label)")
        #expect(ArchipelagoComfortMapping.cue(.lockIsland, comfort: comfort) == wobble, "lockIsland \(label)")
        #expect(ArchipelagoComfortMapping.cue(.flashBudget, comfort: comfort) == budget, "flashBudget \(label)")
        #expect(ArchipelagoComfortMapping.cue(ArchipelagoCue.none, comfort: comfort) == GuideCuePresentation.none,
                "\(label)")
        let camera: GuideCameraTransition = reduceMotion ? .cut : .glide(0.35)
        #expect(comfort.cameraTransition == camera, "camera \(label)")
        for beat in beats {
            #expect(ArchipelagoComfortMapping.beat(beat, comfort: comfort) == (reduceMotion ? 0 : beat),
                    "beat \(beat) \(label)")
        }
        for cue in rejectCues {
            #expect(ArchipelagoComfortMapping.cue(cue, comfort: comfort)
                    == GuideCelebration.cue(ArchipelagoComfortMapping.refusalCue(cue), comfort: comfort),
                    "\(cue) \(label)")
        }
    }

    @Test func refusalCueMapsEachRuleCue() {
        #expect(ArchipelagoComfortMapping.refusalCue(.shakeIsland) == .shake)
        #expect(ArchipelagoComfortMapping.refusalCue(.lockIsland) == .lock)
        #expect(ArchipelagoComfortMapping.refusalCue(.flashBudget) == .flashBudget)
        #expect(ArchipelagoComfortMapping.refusalCue(ArchipelagoCue.none) == GuideRefusalCue.none)
    }

    @Test func noticeShowsOnlyWithCluesOnUnderTheFallback() {
        let bools: [Bool] = [false, true]
        let choices: [Choice] = [.system, .on, .off]
        var shown: Int = 0
        var cases: Int = 0
        for clues in choices {
            for differentiate in bools {
                for fallback in bools {
                    let system: GuideSystemFlags = GuideSystemFlags(
                        differentiateWithoutColor: differentiate, reduceMotion: false, reduceFlashing: false,
                        colorVisionStandard: true)
                    let comfort: GuideComfort = GuideComfort(
                        settings: GuideSettings(tutorial: true, clues: clues), shellReduceFlashing: .off,
                        shellReduceMotion: .off, system: system)
                    let cluesOn: Bool = Self.resolve(clues, differentiate)
                    #expect(comfort.clues == cluesOn, "clues \(clues) differentiate \(differentiate)")
                    let expected: String? = cluesOn && fallback ? "Bridge marks need the full renderer." : nil
                    let notice: String? = ArchipelagoComfortMapping.notice(cluesOn: comfort.clues,
                                                                           fallbackActive: fallback)
                    #expect(notice == expected, "clues \(clues) differentiate \(differentiate) fallback \(fallback)")
                    #expect(ArchipelagoComfortMapping.notice(comfort: comfort, fallbackActive: fallback) == expected)
                    if notice != nil { shown += 1 }
                    cases += 1
                }
            }
        }
        #expect(cases == 12)
        #expect(shown == 3, "on with either flag, and system with Differentiate Without Color")
    }

    // MARK: Calm visuals (T-R03G0407-018, FR-R03G0407-010, SC-R03G0407-006)

    @Test func reduceMotionDropsShakeAndWobbleCutsTheCameraAndHoldsTheBeat() throws {
        let calm: GuideComfort = Self.comfort(flashing: .off, motion: .on)
        #expect(calm.reduceMotion && !calm.reduceFlashing)
        #expect(ArchipelagoComfortMapping.cue(.shakeIsland, comfort: calm) == GuideCuePresentation.none)
        #expect(ArchipelagoComfortMapping.cue(.lockIsland, comfort: calm) == GuideCuePresentation.none)
        #expect(ArchipelagoComfortMapping.cue(.flashBudget, comfort: calm) == .pulse)
        #expect(calm.cameraTransition == .cut)
        #expect(!calm.spinInterpolation)
        let look: ArchipelagoLook = try ArchipelagoLookTable.standard.look(tier: 0)
        for beat in Self.beats {
            let held: Int = ArchipelagoComfortMapping.beat(beat, comfort: calm)
            #expect(held == 0, "beat \(beat) held at 0")
            #expect(look.tick(beat: held) == 0, "beat \(beat): the membrane tick is held at 0")
        }
        let lively: GuideComfort = Self.comfort(flashing: .off, motion: .off)
        #expect(ArchipelagoComfortMapping.cue(.shakeIsland, comfort: lively) == .shake(0.25))
        #expect(ArchipelagoComfortMapping.cue(.lockIsland, comfort: lively) == .wobble(0.25))
        #expect(lively.cameraTransition == .glide(0.35))
        #expect(ArchipelagoComfortMapping.beat(419, comfort: lively) == 419)
        #expect(look.tick(beat: ArchipelagoComfortMapping.beat(419, comfort: lively)) == 6, "the tick moves")
    }

    @Test func reduceFlashingOutlinesTheCounterAndLimitsTheGlow() throws {
        let calm: GuideComfort = Self.comfort(flashing: .on, motion: .off)
        #expect(calm.reduceFlashing && !calm.reduceMotion)
        #expect(ArchipelagoComfortMapping.cue(.flashBudget, comfort: calm) == .outlinedCounter(1.0))
        #expect(ArchipelagoComfortMapping.cue(.shakeIsland, comfort: calm) == .shake(0.25))
        for tier in 0...2 {
            let look: ArchipelagoLook = try ArchipelagoLookTable.standard.look(tier: tier)
            let glow: GlowSetting = try #require(look.glow, "tier \(tier) glows")
            let graph: EffectGraphDescription = glow.graph(reduceFlashing: calm.reduceFlashing)
            let last: EffectPassDescription = try #require(graph.passes.last)
            #expect(last.type == "flashLimit", "tier \(tier): Reduce Flashing ends the glow in the flash limit")
            #expect(last.id == GlowSetting.flashLimitPassID, "tier \(tier)")
            #expect(graph.output == last.output, "tier \(tier): the limited output is the graph's")
            #expect(graph.output == GlowSetting.flashLimitOutput, "tier \(tier)")
            #expect(look.glowGraph(reduceFlashing: true) == graph, "tier \(tier): the look's graph is the shared one")
            #expect(ArchipelagoLookTable.standard.glowGraph(tier: tier, reduceFlashing: true) == graph,
                    "tier \(tier): the table's graph is the shared one")
            let plain: EffectGraphDescription = glow.graph(reduceFlashing: false)
            var limits: Int = 0
            for pass in plain.passes where pass.type == "flashLimit" { limits += 1 }
            #expect(limits == 0, "tier \(tier): no flash limit without Reduce Flashing")
        }
        let bare: ArchipelagoLook = try ArchipelagoLookTable.standard.look(tier: 3)
        #expect(bare.glow == nil, "tier 3 has no glow")
    }

    @Test func reducedCelebrationIsNeverClippedByTheFlashLimiter() {
        var limiter: FlashLimiterModel = FlashLimiterModel(limitPerSecond: 0.3)
        var maxDifference: Double = 0
        var frames: Int = 0
        for index in 0...120 {
            let t: Double = Double(index) * Self.frame
            let measured: Double = Self.measured(GuideCelebration.glowFactor(t: t, reduced: true))
            let step: (displayed: Double, gain: Double, bias: Double) = limiter.step(measured: measured,
                                                                                      dt: Self.frame)
            maxDifference = max(maxDifference, abs(step.displayed - measured))
            #expect(abs(step.displayed - measured) <= 1e-9, "frame \(index) clipped")
            frames += 1
        }
        #expect(frames == 121)
        print("PROBE ha-flash-trace reduced frames=\(frames) maxDifference=\(maxDifference)")
        // The normal pulse rises 0.26 × 0.6 in 0.15 s (about 1 per second), so the same limiter clips it: the check
        // can fail.
        var normal: FlashLimiterModel = FlashLimiterModel(limitPerSecond: 0.3)
        var clipped: Double = 0
        for index in 0...120 {
            let t: Double = Double(index) * Self.frame
            let measured: Double = Self.measured(GuideCelebration.glowFactor(t: t, reduced: false))
            let step: (displayed: Double, gain: Double, bias: Double) = normal.step(measured: measured, dt: Self.frame)
            clipped = max(clipped, abs(step.displayed - measured))
        }
        print("PROBE ha-flash-trace normal frames=121 maxDifference=\(clipped)")
        #expect(clipped > 1e-3, "the normal pulse would be clipped")
    }

    // MARK: Settings sweep (T-R03G0407-014, FR-R03G0407-011)

    /// Every guide setting (tutorial on/off × clues on/off/system) under every system flag set and shell choice is
    /// read on ha-001, ha-041 and ha-081 at a played state: the clues of every part, the comfort mapping, the notice
    /// and the tutorial texts are built for each, and none of them changes the play state (fingerprint, move count,
    /// status) or the progress's canonical bytes.
    @Test func settingsLeavePlayAndProgressUnchanged() throws {
        let bools: [Bool] = [false, true]
        let choices: [Choice] = [.system, .on, .off]
        let kinds: [ArchipelagoPartKind] = ArchipelagoPartKind.allCases
        var progress: ArchipelagoProgress = ArchipelagoProgress.fresh.recordSolve("ha-001", unaided: true)
        progress = progress.markCardSeen("ha-021")
        let bytes: Data = progress.encoded()
        var reads: Int = 0
        for id in ["ha-001", "ha-041", "ha-081"] {
            let level: HarmonicArchipelagoLevel = try Self.entry(id).level
            var play: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: level)
            let island: Int = level.adjustableIslands.first ?? 0
            let action: HarmonicArchipelagoAction = level.islands[island].hasPhaseControl
                ? .tunePhase(island: island, by: 1, tick: 1) : .tuneMode(island: island, by: 1, tick: 1)
            _ = play.apply(action)
            let before: HarmonicArchipelagoState = play.state
            for tutorial in bools {
                for clues in choices {
                    for differentiate in bools {
                        for systemMotion in bools {
                            for shell in choices {
                                let system: GuideSystemFlags = GuideSystemFlags(
                                    differentiateWithoutColor: differentiate, reduceMotion: systemMotion,
                                    reduceFlashing: systemMotion, colorVisionStandard: true)
                                let comfort: GuideComfort = GuideComfort(
                                    settings: GuideSettings(tutorial: tutorial, clues: clues),
                                    shellReduceFlashing: shell, shellReduceMotion: shell, system: system)
                                var clued: Int = 0
                                for kind in kinds {
                                    for index in 0..<max(play.level.bridges.count, play.level.islands.count) {
                                        if ArchipelagoClueSet.clue(kind: kind, index: index, level: play.level,
                                                                   settings: play.state.settings) != nil {
                                            clued += 1
                                        }
                                    }
                                }
                                #expect(clued >= 2 * play.level.bridges.count, "\(id) membrane and stone clues")
                                for cue in Self.rejectCues {
                                    _ = ArchipelagoComfortMapping.cue(cue, comfort: comfort)
                                }
                                _ = ArchipelagoComfortMapping.beat(419, comfort: comfort)
                                _ = ArchipelagoComfortMapping.notice(cluesOn: comfort.clues,
                                                                     fallbackActive: differentiate)
                                _ = ArchipelagoTutorial.instruction(progress: ArchipelagoTutorial.restore(step: 1),
                                                                    levelID: id, enabled: comfort.tutorial)
                                _ = ArchipelagoTutorial.ideaCard(levelID: id, progress: progress,
                                                                 enabled: comfort.tutorial)
                                #expect(play.state == before, "\(id) state unchanged")
                                reads += 1
                            }
                        }
                    }
                }
            }
            #expect(play.state.fingerprint == before.fingerprint, "\(id) fingerprint")
            #expect(play.state.movesSpent == before.movesSpent, "\(id) move count")
            #expect(play.state.status == before.status, "\(id) status")
        }
        #expect(progress.encoded() == bytes, "the progress bytes are unchanged")
        #expect(reads == 3 * 2 * 3 * 2 * 2 * 3)
        print("PROBE settings-sweep reads=\(reads)")
    }
}
