// PrismSymphonyCluesTests — feature R03-G03-07 T-R03G0307-015 and T-R03G0307-019 (agent F) (FR-R03G0307-008, 010;
// SC-R03G0307-005, 006; US4, US5; spec clarifications 1, 2, 5; research D5, D9; contracts/guide.md §Prism Symphony
// Scene). The colour-independent clues and the comfort mapping of Prism Symphony:
// - the clue set (T-R03G0307-015): `voice(step:)` equals `HueGlyphClue(step:)` for all 12 steps and is never
//   crosshatched; `ring(root:)` is the root glyph's shape crosshatched, never a voice clue, and nil without a root;
//   the cell is 0.12 (2 × the voice tube radius), the darkening 0.45 and the antialias 0.08;
// - the segments of ps-022, ps-041 and ps-061 at the start and at the witness target are each voice's carried steps
//   from source to end (pinned rows, the field's rows and an independent recomputation agree), and two segments
//   carry equal clues exactly when they carry equal steps (over all 12 × 12 step pairs and over every segment pair);
// - comfort (T-R03G0307-015, T-R03G0307-019): every shell choice × system flag maps shakePrism → shake / none,
//   lockPrism → wobble / none, flashBudget → pulse / outlinedCounter(1.0), none → none; the beat is 0 under Reduce
//   Motion, the identity otherwise and 0 when not finite; the fallback notice shows only when clues are on and the
//   fallback is active; Reduce Motion cuts the camera; Reduce Flashing's glow (`GlowSetting.graph(reduceFlashing:
//   true)` of each glowing tier's look) ends in the flash-limit pass; the reduced celebration sampled at 60 Hz for
//   2 s through `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped (≤ 1e-9, SC-R03G0307-006), while the
//   normal pulse is (the check can fail).
// Flash proxy: the brightest part's luminance under the celebration, `PrismLook.partLuminanceCap` × glow factor
// (0.25 … 0.3125 reduced).
// Explicit types, plain loops; no clock, no random source, no time assertion.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreParameters
import VisualCoreEffectsGraph
import VisualCoreExperience
import PrismSymphonyCore
@testable import PrismSymphonyScene

@Suite struct PrismSymphonyCluesTests {
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    enum TestError: Error, Sendable {
        case missing(String)
    }

    /// The reject cues of the rule kernel.
    static let rejectCues: [RejectCue] = [.shakePrism, .lockPrism, .flashBudget, .none]
    /// The frame interval of the flash trace: 60 Hz.
    static let frame: Double = 1.0 / 60.0
    /// Finite beats that pass through unchanged without Reduce Motion.
    static let beats: [Double] = [0, 0.25, 1, 1.5, 37.75, -2.5, 600]
    /// Beats that are not finite.
    static let invalidBeats: [Double] = [.nan, .infinity, -.infinity]

    /// The pinned segment rows (catalog values, raw steps) per level id: at the start, then at the witness target.
    static let pinned: [(id: String, start: [[Int]], target: [[Int]])] = [
        (id: "ps-022", start: [[4, 8, 4], [7, 10, 6], [2, 5, 9]], target: [[4, 11, 1], [7, 2, 4], [2, 5, 9]]),
        (id: "ps-041", start: [[3, 0, 11], [11, 5, 7], [1, 6, 5]], target: [[3, 1, 2], [11, 8, 10], [1, 4, 5]]),
        (id: "ps-061", start: [[5, 10, 2, 9], [4, 7, 10], [0, 7, 10]],
         target: [[5, 11, 10, 5], [4, 7, 3], [0, 2, 10]]),
    ]

    // MARK: Shared catalog

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PrismCurriculum, PrismCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<PrismCurriculum, PrismCurriculumError> {
        do {
            return .success(try PrismCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> PrismCurriculumEntry {
        let curriculum: PrismCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw TestError.missing("level \(id)")
    }

    /// The hue rows of `settings`, recomputed here: per voice, h(v, 0) = source and h(v, k) = h(v, k − 1) + δ of the
    /// k-th prism of the path (mod 12), δ_p = allowed[index mod n] (the start for a missing index).
    static func hueTable(_ level: PrismSymphonyLevel, _ settings: PrismSettings) -> [[Int]] {
        var transfers: [Int] = []
        for prism in 0..<level.prisms.count {
            let allowed: [Int] = level.prisms[prism].allowed
            let raw: Int = prism < settings.indices.count ? settings.indices[prism] : level.prisms[prism].start
            let n: Int = allowed.count
            transfers.append(allowed[((raw % n) + n) % n])
        }
        var rows: [[Int]] = []
        for voice in level.voices {
            var hue: Int = ((voice.source % 12) + 12) % 12
            var row: [Int] = [hue]
            for prism in voice.path {
                hue = (hue + transfers[prism]) % 12
                row.append(hue)
            }
            rows.append(row)
        }
        return rows
    }

    /// The raw values of segment rows.
    static func raw(_ rows: [[HueStep]]) -> [[Int]] {
        var result: [[Int]] = []
        for row in rows {
            var values: [Int] = []
            for step in row { values.append(step.rawValue) }
            result.append(values)
        }
        return result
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

    /// The flash-limiter proxy of a glow factor: the brightest part's luminance, 0.25 × factor.
    static func measured(_ factor: Double) -> Double {
        PrismLook.partLuminanceCap * factor
    }

    // MARK: Clue set (T-R03G0307-015, FR-R03G0307-008)

    @Test func voiceCluesAreTheSharedGlyphCluesAndDistinct() {
        var keys: Set<Int> = []
        for step in HueStep.all {
            let clue: HueGlyphClue = PrismClueSet.voice(step: step)
            #expect(clue == HueGlyphClue(step: step), "step \(step.rawValue)")
            #expect(clue.pattern != .crosshatch, "step \(step.rawValue): voices are never crosshatched")
            keys.insert(Self.key(clue))
        }
        #expect(keys.count == 12, "the 12 steps give 12 distinct clues")
    }

    @Test func ringCluesAreCrosshatchedRootShapesOrNil() throws {
        var voiceKeys: Set<Int> = []
        for step in HueStep.all { voiceKeys.insert(Self.key(PrismClueSet.voice(step: step))) }
        for step in HueStep.all {
            let ring: HueGlyphClue = try #require(PrismClueSet.ring(root: step))
            #expect(ring == HueGlyphClue.root(step.glyph), "root \(step.rawValue)")
            #expect(ring.shape == HueGlyphClue(step: step).shape, "root \(step.rawValue): the glyph's shape")
            #expect(ring.pattern == .crosshatch, "root \(step.rawValue): crosshatched")
            #expect(!voiceKeys.contains(Self.key(ring)), "root \(step.rawValue): never a voice clue")
        }
        #expect(PrismClueSet.ring(root: nil) == nil)
        // ps-061's first junction has the fixed root 7; its others have none.
        let level: PrismSymphonyLevel = try Self.entry("ps-061").level
        let seven: HueStep = try #require(HueStep(7))
        #expect(PrismClueSet.ring(junction: 0, level: level) == PrismClueSet.ring(root: seven))
        for junction in 1..<level.junctions.count {
            #expect(PrismClueSet.ring(junction: junction, level: level) == nil, "junction \(junction)")
        }
        #expect(PrismClueSet.ring(junction: -1, level: level) == nil)
        #expect(PrismClueSet.ring(junction: level.junctions.count, level: level) == nil)
    }

    @Test func constantsHold() {
        #expect(PrismClueSet.cell == 0.12)
        #expect(PrismClueSet.cell == 2 * PrismSymphonySceneCompiler.voiceRadius)
        #expect(PrismClueSet.darkening == 0.45)
        #expect(PrismClueSet.antialias == 0.08)
        #expect(PrismComfortMapping.fallbackNotice == "Hue marks need the full renderer.")
    }

    @Test func segmentsCarryEachVoicesStepsFromSourceToEnd() throws {
        for item in Self.pinned {
            let id: String = item.id
            let entry: PrismCurriculumEntry = try Self.entry(id)
            let level: PrismSymphonyLevel = entry.level
            let names: [String] = ["start", "target"]
            let settingsList: [PrismSettings] = [level.startSettings, entry.target]
            let expectedList: [[[Int]]] = [item.start, item.target]
            for index in 0..<names.count {
                let name: String = names[index]
                let setting: PrismSettings = settingsList[index]
                let expected: [[Int]] = expectedList[index]
                let segments: [[HueStep]] = PrismClueSet.segments(level: level, settings: setting)
                let label: String = "\(id) \(name)"
                #expect(segments.count == level.voices.count, "\(label): one row per voice")
                for voice in 0..<min(segments.count, level.voices.count) {
                    let path: [Int] = level.voices[voice].path
                    #expect(segments[voice].count == path.count + 1, "\(label) voice \(voice): source, then each prism")
                    let source: Int = ((level.voices[voice].source % 12) + 12) % 12
                    #expect(segments[voice].first?.rawValue == source, "\(label) voice \(voice): starts at source")
                }
                #expect(Self.raw(segments) == expected, "\(label): the pinned rows")
                #expect(Self.raw(segments) == Self.hueTable(level, setting), "\(label): the recomputed rows")
                #expect(segments == PrismSymphonyField.hues(level, setting), "\(label): the field's rows")
            }
        }
    }

    @Test func equalCluesExactlyWhenEqualSteps() throws {
        for a in HueStep.all {
            for b in HueStep.all {
                let same: Bool = PrismClueSet.voice(step: a) == PrismClueSet.voice(step: b)
                #expect(same == (a == b), "steps \(a.rawValue) and \(b.rawValue)")
            }
        }
        var pairs: Int = 0
        var equalPairs: Int = 0
        for item in Self.pinned {
            let id: String = item.id
            let entry: PrismCurriculumEntry = try Self.entry(id)
            let settings: [PrismSettings] = [entry.level.startSettings, entry.target]
            for setting in settings {
                var flat: [HueStep] = []
                for row in PrismClueSet.segments(level: entry.level, settings: setting) {
                    for step in row { flat.append(step) }
                }
                for i in 0..<flat.count {
                    for j in 0..<flat.count where j != i {
                        let sameClue: Bool = PrismClueSet.voice(step: flat[i]) == PrismClueSet.voice(step: flat[j])
                        #expect(sameClue == (flat[i] == flat[j]), "\(id) segments \(i) and \(j)")
                        pairs += 1
                        if flat[i] == flat[j] { equalPairs += 1 }
                    }
                }
            }
        }
        #expect(pairs > 0)
        #expect(equalPairs > 0, "some segments share a hue (ps-022 voice A returns to 4), so equality is exercised")
    }

    // MARK: Comfort mapping (T-R03G0307-015, T-R03G0307-019, FR-R03G0307-010)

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
        #expect(PrismComfortMapping.cue(.shakePrism, comfort: comfort) == shake, "shakePrism \(label)")
        #expect(PrismComfortMapping.cue(.lockPrism, comfort: comfort) == wobble, "lockPrism \(label)")
        #expect(PrismComfortMapping.cue(.flashBudget, comfort: comfort) == budget, "flashBudget \(label)")
        #expect(PrismComfortMapping.cue(RejectCue.none, comfort: comfort) == GuideCuePresentation.none, "\(label)")
        let camera: GuideCameraTransition = reduceMotion ? .cut : .glide(0.35)
        #expect(comfort.cameraTransition == camera, "camera \(label)")
        for beat in beats {
            #expect(PrismComfortMapping.beat(beat, comfort: comfort) == (reduceMotion ? 0 : beat), "beat \(label)")
        }
        for cue in rejectCues {
            #expect(PrismComfortMapping.cue(cue, comfort: comfort)
                    == GuideCelebration.cue(PrismComfortMapping.refusalCue(cue), comfort: comfort), "\(cue) \(label)")
        }
    }

    @Test func refusalCueMapsEachRuleCue() {
        #expect(PrismComfortMapping.refusalCue(.shakePrism) == .shake)
        #expect(PrismComfortMapping.refusalCue(.lockPrism) == .lock)
        #expect(PrismComfortMapping.refusalCue(.flashBudget) == .flashBudget)
        #expect(PrismComfortMapping.refusalCue(RejectCue.none) == GuideRefusalCue.none)
    }

    @Test func beatIsTheIdentityHeldAtZeroUnderReduceMotion() {
        let lively: GuideComfort = Self.comfort(flashing: .off, motion: .off)
        let calm: GuideComfort = Self.comfort(flashing: .off, motion: .on)
        for beat in Self.beats {
            #expect(PrismComfortMapping.beat(beat, comfort: lively) == beat, "beat \(beat)")
            #expect(PrismComfortMapping.beat(beat, comfort: calm) == 0, "beat \(beat) under Reduce Motion")
        }
        for beat in Self.invalidBeats {
            #expect(PrismComfortMapping.beat(beat, comfort: lively) == 0, "beat \(beat)")
            #expect(PrismComfortMapping.beat(beat, comfort: calm) == 0, "beat \(beat) under Reduce Motion")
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
                    let notice: String? = PrismComfortMapping.notice(comfort: comfort, fallbackActive: fallback)
                    let expected: String? = cluesOn && fallback ? "Hue marks need the full renderer." : nil
                    #expect(notice == expected, "clues \(clues) differentiate \(differentiate) fallback \(fallback)")
                    if notice != nil { shown += 1 }
                    cases += 1
                }
            }
        }
        #expect(cases == 12)
        #expect(shown == 3, "on with either flag, and system with Differentiate Without Color")
    }

    // MARK: Calm visuals (T-R03G0307-019, FR-R03G0307-010, SC-R03G0307-006)

    @Test func reduceMotionDropsShakeAndWobbleCutsTheCameraAndHoldsTheBeat() {
        let calm: GuideComfort = Self.comfort(flashing: .off, motion: .on)
        #expect(calm.reduceMotion && !calm.reduceFlashing)
        #expect(PrismComfortMapping.cue(.shakePrism, comfort: calm) == GuideCuePresentation.none)
        #expect(PrismComfortMapping.cue(.lockPrism, comfort: calm) == GuideCuePresentation.none)
        #expect(PrismComfortMapping.cue(.flashBudget, comfort: calm) == .pulse)
        #expect(calm.cameraTransition == .cut)
        #expect(!calm.spinInterpolation)
        for beat in Self.beats {
            #expect(PrismComfortMapping.beat(beat, comfort: calm) == 0, "beat \(beat) held at 0")
        }
        let lively: GuideComfort = Self.comfort(flashing: .off, motion: .off)
        #expect(PrismComfortMapping.cue(.shakePrism, comfort: lively) == .shake(0.25))
        #expect(PrismComfortMapping.cue(.lockPrism, comfort: lively) == .wobble(0.25))
        #expect(lively.cameraTransition == .glide(0.35))
    }

    @Test func reduceFlashingOutlinesTheCounterAndLimitsTheGlow() throws {
        let calm: GuideComfort = Self.comfort(flashing: .on, motion: .off)
        #expect(calm.reduceFlashing && !calm.reduceMotion)
        #expect(PrismComfortMapping.cue(.flashBudget, comfort: calm) == .outlinedCounter(1.0))
        #expect(PrismComfortMapping.cue(.shakePrism, comfort: calm) == .shake(0.25))
        for tier in 0...2 {
            let look: PrismLook = try PrismLookTable.standard.tier(tier)
            let glow: GlowSetting = try #require(look.glow, "tier \(tier) glows")
            let graph: EffectGraphDescription = glow.graph(reduceFlashing: calm.reduceFlashing)
            let last: EffectPassDescription = try #require(graph.passes.last)
            #expect(last.type == "flashLimit", "tier \(tier): Reduce Flashing ends the glow in the flash limit")
            #expect(last.id == GlowSetting.flashLimitPassID, "tier \(tier)")
            #expect(graph.output == last.output, "tier \(tier): the limited output is the graph's")
            #expect(graph.output == GlowSetting.flashLimitOutput, "tier \(tier)")
            #expect(look.glowGraph(reduceFlashing: true) == graph, "tier \(tier): the look's graph is the shared one")
            let plain: EffectGraphDescription = glow.graph(reduceFlashing: false)
            var limits: Int = 0
            for pass in plain.passes where pass.type == "flashLimit" { limits += 1 }
            #expect(limits == 0, "tier \(tier): no flash limit without Reduce Flashing")
        }
        let bare: PrismLook = try PrismLookTable.standard.tier(3)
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
        print("PROBE ps-flash-trace reduced frames=\(frames) maxDifference=\(maxDifference)")
        // The normal pulse rises 0.25 × 0.6 in 0.15 s (1 per second), so the same limiter clips it: the check can fail.
        var normal: FlashLimiterModel = FlashLimiterModel(limitPerSecond: 0.3)
        var clipped: Double = 0
        for index in 0...120 {
            let t: Double = Double(index) * Self.frame
            let measured: Double = Self.measured(GuideCelebration.glowFactor(t: t, reduced: false))
            let step: (displayed: Double, gain: Double, bias: Double) = normal.step(measured: measured, dt: Self.frame)
            clipped = max(clipped, abs(step.displayed - measured))
        }
        print("PROBE ps-flash-trace normal frames=121 maxDifference=\(clipped)")
        #expect(clipped > 1e-3, "the normal pulse would be clipped")
    }

    // MARK: Settings sweep (T-R03G0307-030, FR-R03G0307-012)

    /// Every guide setting (tutorial on/off × clues on/off/system) under every system flag set and shell choice is
    /// read on ps-001, ps-041 and ps-061 at a played state: the clue rows, the comfort mapping, the notice and the
    /// tutorial texts are built for each, and none of them changes the play state (fingerprint, move count, status)
    /// or the progress's canonical bytes (FR-R03G0307-012).
    @Test func settingsLeavePlayAndProgressUnchanged() throws {
        let bools: [Bool] = [false, true]
        let choices: [Choice] = [.system, .on, .off]
        var progress: PrismProgress = PrismProgress.fresh.recordSolve("ps-001", unaided: true)
        progress = progress.markCardSeen("ps-021")
        let bytes: Data = progress.encoded()
        var reads: Int = 0
        for id in ["ps-001", "ps-041", "ps-061"] {
            let level: PrismSymphonyLevel = try Self.entry(id).level
            var play: PrismSymphonyPlay = PrismSymphonyPlay(level: level)
            let prism: Int = level.adjustablePrisms.first ?? 0
            let count: Int = level.prisms[prism].allowed.count
            let next: Int = (play.state.settings.indices[prism] + 1) % max(count, 1)
            _ = play.apply(.set(prism: prism, index: next, tick: 1))
            let before: PrismSymphonyState = play.state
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
                                let rows: [[HueStep]] = PrismClueSet.segments(level: play.level,
                                                                              settings: play.state.settings)
                                #expect(rows.count == play.level.voices.count, "\(id) clue rows")
                                for cue in Self.rejectCues {
                                    _ = PrismComfortMapping.cue(cue, comfort: comfort)
                                }
                                _ = PrismComfortMapping.beat(1.5, comfort: comfort)
                                _ = PrismComfortMapping.notice(comfort: comfort, fallbackActive: differentiate)
                                _ = PrismTutorial.instruction(progress: PrismTutorial.restore(step: 1), levelID: id,
                                                              enabled: comfort.tutorial)
                                _ = PrismTutorial.ideaCard(levelID: id, progress: progress, enabled: comfort.tutorial)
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
