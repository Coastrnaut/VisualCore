// ColorAlchemySpiresCluesTests — feature R03-G05-07 T-R03G0507-012 and T-R03G0507-016 (agent D) (FR-R03G0507-008,
// 010, 011; SC-R03G0507-006; US4, US5; spec clarifications 1, 2; research D4, D8; plan A5; contracts/guide.md
// §ColorAlchemySpiresScene). The colour-independent clues and the comfort mapping of Color Alchemy Spires:
// - the clue map (T-R03G0507-012): `clue(hue:)` equals `HueGlyphClue(step:)` for 0 … 11 and is nil outside; the 12
//   clues are distinct and none is crosshatched; the cell is 0.09 (2 × the beam tube radius), the antialias 0.08 and
//   the darkening 0.45; `carriesClue` is true only for beam, emitter and receiver;
// - on cas-021, cas-061 and cas-081 at the start and at the catalog witness stacks, every beam part of the compiled
//   scene carries [source] + the field's trace, and two beam segments, emitters or receivers carry equal clues
//   exactly when they carry the same hue (`PROBE cas-clue-hues`); a beam arrives exactly when its last segment and its
//   receiver carry the same clue;
// - comfort (T-R03G0507-012, T-R03G0507-016): shakeSpire → shake, lockSpire → lock, flashTray and flashBudget →
//   flashBudget, none → none; every shell choice × system flag gives shake / none, wobble / none and pulse /
//   outlinedCounter(1.0); the beat is 0 under Reduce Motion; the fallback notice shows only with clues on and the
//   fallback active; Reduce Motion cuts the camera; Reduce Flashing's glow (`GlowSetting.graph(reduceFlashing:
//   true)` of each glowing tier) ends in the flash-limit pass; the reduced celebration sampled at 60 Hz for 2 s
//   through `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped (≤ 1e-9, SC-R03G0507-006), while the normal
//   pulse is;
// - `settingsLeavePlayAndProgressUnchanged` (FR-R03G0507-011): on cas-001, cas-041 and cas-081 every guide setting
//   under every system flag and shell choice leaves the play fingerprint, move count, status and the progress bytes
//   unchanged.
// Flash proxy: the brightest capped part's luminance under the celebration, `SpireLook.softStartAbove` (0.25, the
// highest non-emissive cap) × glow factor (0.25 … 0.3125 reduced).
// Explicit types, plain loops; no clock, no random source, no time assertion.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreParameters
import VisualCoreEffectsGraph
import VisualCoreExperience
import VisualCoreSimulation
import ColorAlchemySpiresCore
@testable import ColorAlchemySpiresScene

@Suite struct ColorAlchemySpiresCluesTests {
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    enum TestError: Error, Sendable {
        case missing(String)
    }

    /// The reject cues of the rule kernel.
    static let rejectCues: [SpireCue] = [.shakeSpire, .lockSpire, .flashTray, .flashBudget, .none]
    /// The frame interval of the flash trace: 60 Hz.
    static let frame: Double = 1.0 / 60.0
    /// Beats that pass through unchanged without Reduce Motion.
    static let beats: [Int] = [0, 1, 59, 60, 239, 240, 479, 480, 1_000, -7]
    /// The clue levels (first beams through a disc, stacking, the widest board).
    static let clueLevels: [String] = ["cas-021", "cas-061", "cas-081"]
    /// The settings-sweep levels.
    static let sweepLevels: [String] = ["cas-001", "cas-041", "cas-081"]
    /// Hues outside 0 … 11.
    static let invalidHues: [Int] = [-13, -12, -1, 12, 13, 24, Int.max, Int.min]

    // MARK: Shared catalog

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<SpireCurriculum, SpireCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<SpireCurriculum, SpireCurriculumError> {
        do {
            return .success(try SpireCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> SpireCurriculumEntry {
        let curriculum: SpireCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw TestError.missing("level \(id)")
    }

    /// A clue as one comparable key: shape × 16 + pattern.
    static func key(_ clue: HueGlyphClue) -> Int {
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

    /// The flash-limiter proxy of a glow factor: the brightest capped part's luminance, 0.25 × factor.
    static func measured(_ factor: Double) -> Double {
        SpireLook.softStartAbove * factor
    }

    /// The hue-carrying items of one beam part, each with its hue: the tube segments in travel order (the part's
    /// hues), the emitter (the source hue) and the receiver (the target hue).
    static func items(part: SpireScenePart, beam: SpireBeam) -> [(name: String, hue: Int)] {
        var result: [(name: String, hue: Int)] = []
        for index in 0..<part.hues.count {
            result.append((name: "beam \(part.index) segment \(index)", hue: part.hues[index]))
        }
        result.append((name: "beam \(part.index) emitter", hue: beam.source.rawValue))
        result.append((name: "beam \(part.index) receiver", hue: beam.target.rawValue))
        return result
    }

    // MARK: Clue map (T-R03G0507-012, FR-R03G0507-008)

    @Test func hueCluesAreTheSharedGlyphCluesAndDistinct() throws {
        var keys: Set<Int> = []
        for hue in 0..<12 {
            let clue: HueGlyphClue = try #require(SpireClueSet.clue(hue: hue), "hue \(hue)")
            let step: HueStep = try #require(HueStep(hue))
            #expect(clue == HueGlyphClue(step: step), "hue \(hue)")
            #expect(clue.pattern != .crosshatch, "hue \(hue): never crosshatched")
            keys.insert(Self.key(clue))
        }
        #expect(keys.count == 12, "the 12 hues give 12 distinct clues")
        for hue in Self.invalidHues {
            #expect(SpireClueSet.clue(hue: hue) == nil, "hue \(hue) is outside 0 … 11")
        }
        for a in 0..<12 {
            for b in 0..<12 {
                let same: Bool = SpireClueSet.clue(hue: a) == SpireClueSet.clue(hue: b)
                #expect(same == (a == b), "hues \(a) and \(b)")
            }
        }
    }

    @Test func constantsHold() {
        #expect(SpireClueSet.cell == 0.09)
        #expect(SpireClueSet.cell == 2 * ColorAlchemySpiresSceneCompiler.beamRadius)
        #expect(SpireClueSet.antialias == 0.08)
        #expect(SpireClueSet.darkening == 0.45)
        #expect(SpireComfortMapping.fallbackNotice == "Hue marks need the full renderer.")
    }

    @Test func onlyBeamsEmittersAndReceiversCarryClues() {
        let carriers: Set<Int> = [SpirePartClass.beam.rawValue, SpirePartClass.emitter.rawValue,
                                  SpirePartClass.receiver.rawValue]
        var count: Int = 0
        for partClass in SpirePartClass.allCases {
            let expected: Bool = carriers.contains(partClass.rawValue)
            #expect(SpireClueSet.carriesClue(partClass) == expected, "class \(partClass)")
            if SpireClueSet.carriesClue(partClass) { count += 1 }
        }
        #expect(count == 3)
        #expect(!SpireClueSet.carriesClue(.stone))
        #expect(!SpireClueSet.carriesClue(.glass))
        #expect(!SpireClueSet.carriesClue(.tip))
        #expect(!SpireClueSet.carriesClue(.rock))
    }

    @Test func equalCluesExactlyWhenEqualHues() throws {
        var levels: Int = 0
        var states: Int = 0
        var itemCount: Int = 0
        var pairs: Int = 0
        var equalPairs: Int = 0
        for id in Self.clueLevels {
            let entry: SpireCurriculumEntry = try Self.entry(id)
            let level: ColorAlchemySpiresLevel = entry.level
            let names: [String] = ["start", "witness"]
            let stackList: [SpireStacks] = [level.startStacks, entry.target]
            for index in 0..<names.count {
                let stacks: SpireStacks = stackList[index]
                let label: String = "\(id) \(names[index])"
                let snapshot: SpireSceneSnapshot = try ColorAlchemySpiresSceneCompiler.compile(level, stacks: stacks,
                                                                                               tier: 0)
                var flat: [(name: String, hue: Int)] = []
                var beamParts: Int = 0
                for part in snapshot.parts where part.kind == .beam {
                    guard part.index >= 0, part.index < level.beams.count else {
                        Issue.record("\(label): beam part \(part.index) outside the level")
                        continue
                    }
                    let beam: SpireBeam = level.beams[part.index]
                    var expected: [Int] = [beam.source.rawValue]
                    let trace: [HueStep] = ColorAlchemySpiresField.trace(level, stacks: stacks, beam: part.index)
                    for hue in trace { expected.append(hue.rawValue) }
                    #expect(part.hues == expected, "\(label) beam \(part.index): the source, then the field's trace")
                    let last: Int = part.hues.last ?? beam.source.rawValue
                    let lastClue: HueGlyphClue? = SpireClueSet.clue(hue: last)
                    let arrives: Bool = last == beam.target.rawValue
                    #expect((lastClue == SpireClueSet.clue(hue: beam.target.rawValue)) == arrives,
                            "\(label) beam \(part.index): arrival exactly when the receiver's clue matches")
                    if index == 1 {
                        #expect(arrives, "\(label) beam \(part.index): every beam arrives at the witness")
                    }
                    for item in Self.items(part: part, beam: beam) { flat.append(item) }
                    beamParts += 1
                }
                #expect(beamParts == level.beams.count, "\(label): one beam part per beam")
                for i in 0..<flat.count {
                    let first: HueGlyphClue? = SpireClueSet.clue(hue: flat[i].hue)
                    #expect(first != nil, "\(label) \(flat[i].name): a hue 0 … 11")
                    for j in 0..<flat.count where j != i {
                        let second: HueGlyphClue? = SpireClueSet.clue(hue: flat[j].hue)
                        let sameClue: Bool = first == second
                        let sameHue: Bool = flat[i].hue == flat[j].hue
                        #expect(sameClue == sameHue, "\(label) \(flat[i].name) and \(flat[j].name)")
                        pairs += 1
                        if sameHue { equalPairs += 1 }
                    }
                }
                itemCount += flat.count
                states += 1
            }
            levels += 1
        }
        #expect(levels == 3)
        #expect(states == 6)
        #expect(pairs > 0)
        #expect(equalPairs > 0, "an emitter shares its first segment's hue, so equality is exercised")
        #expect(equalPairs < pairs, "different hues occur, so inequality is exercised")
        let counts: String = "items=\(itemCount) pairs=\(pairs) equal=\(equalPairs)"
        print("PROBE cas-clue-hues levels=\(levels) states=\(states) \(counts)")
    }

    // MARK: Comfort mapping (T-R03G0507-012, T-R03G0507-016, FR-R03G0507-010)

    @Test func refusalCueMapsEachRuleCue() {
        #expect(SpireComfortMapping.refusalCue(.shakeSpire) == .shake)
        #expect(SpireComfortMapping.refusalCue(.lockSpire) == .lock)
        #expect(SpireComfortMapping.refusalCue(.flashTray) == .flashBudget)
        #expect(SpireComfortMapping.refusalCue(.flashBudget) == .flashBudget)
        #expect(SpireComfortMapping.refusalCue(SpireCue.none) == GuideRefusalCue.none)
    }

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

    /// Checks the five cue presentations, the camera and the beat of one comfort.
    static func checkCues(_ comfort: GuideComfort, reduceFlashing: Bool, reduceMotion: Bool) {
        let label: String = "flashing \(reduceFlashing) motion \(reduceMotion)"
        let shake: GuideCuePresentation = reduceMotion ? GuideCuePresentation.none : .shake(0.25)
        let wobble: GuideCuePresentation = reduceMotion ? GuideCuePresentation.none : .wobble(0.25)
        let budget: GuideCuePresentation = reduceFlashing ? .outlinedCounter(1.0) : .pulse
        #expect(SpireComfortMapping.cue(.shakeSpire, comfort: comfort) == shake, "shakeSpire \(label)")
        #expect(SpireComfortMapping.cue(.lockSpire, comfort: comfort) == wobble, "lockSpire \(label)")
        #expect(SpireComfortMapping.cue(.flashTray, comfort: comfort) == budget, "flashTray \(label)")
        #expect(SpireComfortMapping.cue(.flashBudget, comfort: comfort) == budget, "flashBudget \(label)")
        #expect(SpireComfortMapping.cue(SpireCue.none, comfort: comfort) == GuideCuePresentation.none, "\(label)")
        let camera: GuideCameraTransition = reduceMotion ? .cut : .glide(0.35)
        #expect(comfort.cameraTransition == camera, "camera \(label)")
        for beat in beats {
            #expect(SpireComfortMapping.beat(beat, comfort: comfort) == (reduceMotion ? 0 : beat), "beat \(label)")
        }
        for cue in rejectCues {
            #expect(SpireComfortMapping.cue(cue, comfort: comfort)
                    == GuideCelebration.cue(SpireComfortMapping.refusalCue(cue), comfort: comfort), "\(cue) \(label)")
        }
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
                    let notice: String? = SpireComfortMapping.notice(comfort: comfort, fallbackActive: fallback)
                    let expected: String? = cluesOn && fallback ? "Hue marks need the full renderer." : nil
                    #expect(notice == expected, "clues \(clues) differentiate \(differentiate) fallback \(fallback)")
                    #expect(SpireComfortMapping.notice(cluesOn: cluesOn, fallbackActive: fallback) == expected,
                            "the flag form agrees: clues \(cluesOn) fallback \(fallback)")
                    if notice != nil { shown += 1 }
                    cases += 1
                }
            }
        }
        #expect(cases == 12)
        #expect(shown == 3, "on with either flag, and system with Differentiate Without Color")
    }

    // MARK: Calm visuals (T-R03G0507-016, FR-R03G0507-010, SC-R03G0507-006)

    @Test func reduceMotionDropsShakeAndLockCutsTheCameraAndHoldsTheBeat() throws {
        let calm: GuideComfort = Self.comfort(flashing: .off, motion: .on)
        #expect(calm.reduceMotion && !calm.reduceFlashing)
        #expect(SpireComfortMapping.cue(.shakeSpire, comfort: calm) == GuideCuePresentation.none)
        #expect(SpireComfortMapping.cue(.lockSpire, comfort: calm) == GuideCuePresentation.none)
        #expect(SpireComfortMapping.cue(.flashBudget, comfort: calm) == .pulse)
        #expect(SpireComfortMapping.cue(.flashTray, comfort: calm) == .pulse)
        #expect(calm.cameraTransition == .cut)
        #expect(!calm.spinInterpolation)
        let look: SpireLook = try SpireLookTable.standard.look(tier: 0)
        let arcs: [Double] = [0, 0.25, 0.5, 0.75, 1]
        for beat in Self.beats {
            let held: Int = SpireComfortMapping.beat(beat, comfort: calm)
            #expect(held == 0, "beat \(beat) held at 0")
            for arc in arcs {
                #expect(SpireShading.beamGain(look: look, arc: arc, beat: held)
                        == SpireShading.beamGain(look: look, arc: arc, beat: 0), "beat \(beat) arc \(arc): still")
            }
        }
        let lively: GuideComfort = Self.comfort(flashing: .off, motion: .off)
        #expect(SpireComfortMapping.cue(.shakeSpire, comfort: lively) == .shake(0.25))
        #expect(SpireComfortMapping.cue(.lockSpire, comfort: lively) == .wobble(0.25))
        #expect(lively.cameraTransition == .glide(0.35))
        var moves: Bool = false
        for beat in Self.beats {
            let drawn: Int = SpireComfortMapping.beat(beat, comfort: lively)
            #expect(drawn == beat, "beat \(beat) passes through")
            for arc in arcs where SpireShading.beamGain(look: look, arc: arc, beat: drawn)
                != SpireShading.beamGain(look: look, arc: arc, beat: 0) {
                moves = true
            }
        }
        #expect(moves, "without Reduce Motion the pulse moves with the beat")
    }

    @Test func reduceFlashingOutlinesTheCounterAndLimitsTheGlow() throws {
        let calm: GuideComfort = Self.comfort(flashing: .on, motion: .off)
        #expect(calm.reduceFlashing && !calm.reduceMotion)
        #expect(SpireComfortMapping.cue(.flashBudget, comfort: calm) == .outlinedCounter(1.0))
        #expect(SpireComfortMapping.cue(.flashTray, comfort: calm) == .outlinedCounter(1.0))
        #expect(SpireComfortMapping.cue(.shakeSpire, comfort: calm) == .shake(0.25))
        for tier in 0...2 {
            let look: SpireLook = try SpireLookTable.standard.look(tier: tier)
            let glow: GlowSetting = try #require(look.glow, "tier \(tier) glows")
            let graph: EffectGraphDescription = glow.graph(reduceFlashing: calm.reduceFlashing)
            let last: EffectPassDescription = try #require(graph.passes.last)
            #expect(last.type == "flashLimit", "tier \(tier): Reduce Flashing ends the glow in the flash limit")
            #expect(last.id == GlowSetting.flashLimitPassID, "tier \(tier)")
            #expect(graph.output == last.output, "tier \(tier): the limited output is the graph's")
            #expect(graph.output == GlowSetting.flashLimitOutput, "tier \(tier)")
            #expect(look.glowGraph(reduceFlashing: true) == graph, "tier \(tier): the look's graph is the shared one")
            #expect(SpireLookTable.standard.glowGraph(tier: tier, reduceFlashing: true) == graph,
                    "tier \(tier): the table's graph is the shared one")
            let plain: EffectGraphDescription = glow.graph(reduceFlashing: false)
            var limits: Int = 0
            for pass in plain.passes where pass.type == "flashLimit" { limits += 1 }
            #expect(limits == 0, "tier \(tier): no flash limit without Reduce Flashing")
        }
        let bare: SpireLook = try SpireLookTable.standard.look(tier: 3)
        #expect(bare.glow == nil, "tier 3 has no glow")
    }

    @Test func reducedCelebrationIsNeverClippedByTheFlashLimiter() {
        #expect(SpireLook.softStartAbove == 0.25, "the proxy is the highest non-emissive cap")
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
        print("PROBE cas-flash-trace reduced frames=\(frames) maxDifference=\(maxDifference)")
        // The normal pulse rises 0.25 × 0.6 in 0.15 s (1 per second), so the same limiter clips it: the check can
        // fail.
        var normal: FlashLimiterModel = FlashLimiterModel(limitPerSecond: 0.3)
        var clipped: Double = 0
        for index in 0...120 {
            let t: Double = Double(index) * Self.frame
            let measured: Double = Self.measured(GuideCelebration.glowFactor(t: t, reduced: false))
            let step: (displayed: Double, gain: Double, bias: Double) = normal.step(measured: measured, dt: Self.frame)
            clipped = max(clipped, abs(step.displayed - measured))
        }
        print("PROBE cas-flash-trace normal frames=121 maxDifference=\(clipped)")
        #expect(clipped > 1e-3, "the normal pulse would be clipped")
    }

    // MARK: Settings sweep (T-R03G0507-012, FR-R03G0507-011)

    /// Every guide setting (tutorial on/off × clues on/off/system) under every system flag set and shell choice is
    /// read on cas-001, cas-041 and cas-081 at a played state (the catalog witness's first move applied): the clues of
    /// every beam part, the comfort mapping, the notice and the tutorial texts are built for each, and none of them
    /// changes the play state (fingerprint, move count, status) or the progress's canonical bytes.
    @Test func settingsLeavePlayAndProgressUnchanged() throws {
        let bools: [Bool] = [false, true]
        let choices: [Choice] = [.system, .on, .off]
        var progress: SpireProgress = SpireProgress.fresh.recordSolve("cas-001", unaided: true)
        progress = progress.markCardSeen("cas-021")
        let bytes: Data = progress.encoded()
        var reads: Int = 0
        for id in Self.sweepLevels {
            let entry: SpireCurriculumEntry = try Self.entry(id)
            let level: ColorAlchemySpiresLevel = entry.level
            var play: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: level)
            let first: SpireMove = try #require(entry.moves.first, "\(id) has a witness move")
            let action: ColorAlchemySpiresAction
            switch first {
            case .place(let cell, let kind): action = .place(cell: cell, kind: kind, tick: 1)
            case .lift(let cell): action = .lift(cell: cell, tick: 1)
            }
            if case .failure(let refusal) = play.apply(action) {
                Issue.record("\(id): the witness's first move was refused: \(refusal.reason)")
            }
            let before: ColorAlchemySpiresState = play.state
            #expect(before.movesSpent == 1, "\(id) a played state")
            let snapshot: SpireSceneSnapshot = try ColorAlchemySpiresSceneCompiler.compile(level,
                                                                                           stacks: before.stacks,
                                                                                           tier: 0)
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
                                for part in snapshot.parts where part.kind == .beam {
                                    for hue in part.hues where SpireClueSet.clue(hue: hue) != nil { clued += 1 }
                                }
                                #expect(clued >= 2 * level.beams.count, "\(id) every beam segment carries a clue")
                                for cue in Self.rejectCues {
                                    _ = SpireComfortMapping.cue(cue, comfort: comfort)
                                }
                                _ = SpireComfortMapping.beat(419, comfort: comfort)
                                _ = SpireComfortMapping.notice(comfort: comfort, fallbackActive: differentiate)
                                _ = SpireTutorial.instruction(progress: SpireTutorial.restore(step: 1), levelID: id,
                                                              enabled: comfort.tutorial)
                                _ = SpireTutorial.ideaCard(levelID: id, progress: progress, enabled: comfort.tutorial)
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
        print("PROBE cas-settings-sweep reads=\(reads)")
    }
}
