// GradientLocksmithCluesTests — feature R03-G06-07 T-R03G0607-016 and T-R03G0607-020 (agent D) (FR-R03G0607-008,
// 010, 011; SC-R03G0607-006; US4, US5; spec clarifications 1, 3; research D4, D8; contracts/guide.md
// §GradientLocksmithScene). The colour-independent clues and the comfort mapping of Gradient Locksmith:
// - the clue map (T-R03G0607-016): `clue(hue:)` equals `HueGlyphClue(step:)` for 0 … 11 and is nil outside; the 12
//   clues are distinct and none is crosshatched; the block cell is 0.16, the peg cell 0.14, the antialias 0.08 and
//   the darkening 0.45; `carriesClue` is true only for glass, ring and dim, and `cell(for:)` follows it;
// - on gl-021, gl-061 and gl-081 at the start and at the catalog target offsets, the blocks (each wheel part's hue at
//   each spoke, equal to `GradientLocksmithLock.shown` and `LockPinUniforms.wheelHues`) and the pegs (the demanded
//   hue |p| − 1 of the packed pin value, equal to the Core judgement's `demand(inner:)`) carry equal clues exactly
//   when they carry the same hue, and each pin holds exactly when its peg's clue equals the outer block's clue at its
//   spoke (`PROBE gl-clue-hues`);
// - comfort (T-R03G0607-016, T-R03G0607-020): shakeWheel → shake, lockWheel → lock, showDriver → none, flashBudget →
//   flashBudget, none → none; every shell choice × system flag gives shake / none, wobble / none and pulse /
//   outlinedCounter(1.0); the beat is 0 under Reduce Motion; the fallback notice shows only with clues on and the
//   fallback active; Reduce Motion cuts the camera; Reduce Flashing's glow (`GlowSetting.graph(reduceFlashing:
//   true)` of each glowing tier) ends in the flash-limit pass; the reduced celebration sampled at 60 Hz for 2 s
//   through `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped (≤ 1e-9, SC-R03G0607-006), while the normal
//   pulse is;
// - `settingsLeavePlayAndProgressUnchanged` (FR-R03G0607-011): on gl-001, gl-041 and gl-081 every guide setting under
//   every system flag and shell choice leaves the play fingerprint, move count, status and the progress bytes
//   unchanged.
// Flash proxy: the brightest capped part's luminance under the celebration, `LockLook.softStartAbove` (0.25, the
// highest non-emissive cap) × glow factor (0.25 … 0.3125 reduced).
// Explicit types, plain loops; no clock, no random source, no time assertion.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreParameters
import VisualCoreEffectsGraph
import VisualCoreExperience
import VisualCoreSimulation
import GradientLocksmithCore
@testable import GradientLocksmithScene

@Suite struct GradientLocksmithCluesTests {
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    enum TestError: Error, Sendable {
        case missing(String)
    }

    /// The reject cues of the rule kernel (`showDriver` with wheel 0 and wheel 2; the wheel does not matter).
    static let rejectCues: [LockCue] = [.shakeWheel, .lockWheel, .showDriver(wheel: 0), .showDriver(wheel: 2),
                                        .flashBudget, .none]
    /// The frame interval of the flash trace: 60 Hz.
    static let frame: Double = 1.0 / 60.0
    /// Beats that pass through unchanged without Reduce Motion.
    static let beats: [Int] = [0, 1, 59, 60, 239, 240, 479, 480, 1_000, -7]
    /// The clue levels (second band, fourth band, the last band's first level).
    static let clueLevels: [String] = ["gl-021", "gl-061", "gl-081"]
    /// The settings-sweep levels.
    static let sweepLevels: [String] = ["gl-001", "gl-041", "gl-081"]
    /// Hues outside 0 … 11.
    static let invalidHues: [Int] = [-13, -12, -1, 12, 13, 24, Int.max, Int.min]

    // MARK: Shared catalog

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<LockCurriculum, LockCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<LockCurriculum, LockCurriculumError> {
        do {
            return .success(try LockCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> LockCurriculumEntry {
        let curriculum: LockCurriculum = try loaded.get()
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
        LockLook.softStartAbove * factor
    }

    /// The demanded hue a packed pin value carries: |p| − 1 (held → shown + 1, unheld → −(demand + 1)); nil for 0.
    static func demanded(_ packed: Float) -> Int? {
        let value: Int = Int(packed)
        guard value != 0 else { return nil }
        return abs(value) - 1
    }

    // MARK: Clue map (T-R03G0607-016, FR-R03G0607-008)

    @Test func hueCluesAreTheSharedGlyphCluesAndDistinct() throws {
        var keys: Set<Int> = []
        for hue in 0..<12 {
            let clue: HueGlyphClue = try #require(LockClueSet.clue(hue: hue), "hue \(hue)")
            let step: HueStep = try #require(HueStep(hue))
            #expect(clue == HueGlyphClue(step: step), "hue \(hue)")
            #expect(clue.pattern != .crosshatch, "hue \(hue): never crosshatched")
            keys.insert(Self.key(clue))
        }
        #expect(keys.count == 12, "the 12 hues give 12 distinct clues")
        for hue in Self.invalidHues {
            #expect(LockClueSet.clue(hue: hue) == nil, "hue \(hue) is outside 0 … 11")
        }
        for a in 0..<12 {
            for b in 0..<12 {
                let same: Bool = LockClueSet.clue(hue: a) == LockClueSet.clue(hue: b)
                #expect(same == (a == b), "hues \(a) and \(b)")
            }
        }
    }

    @Test func constantsHold() {
        #expect(LockClueSet.blockCell == 0.16)
        #expect(LockClueSet.pegCell == 0.14)
        #expect(LockClueSet.antialias == 0.08)
        #expect(LockClueSet.darkening == 0.45)
        #expect(LockComfortMapping.fallbackNotice == "Hue marks need the full renderer.")
    }

    @Test func onlyGlassRingsAndDimPegsCarryClues() {
        let carriers: Set<Int> = [LockPartClass.glass.rawValue, LockPartClass.ring.rawValue,
                                  LockPartClass.dim.rawValue]
        var count: Int = 0
        for partClass in LockPartClass.allCases {
            let expected: Bool = carriers.contains(partClass.rawValue)
            #expect(LockClueSet.carriesClue(partClass) == expected, "class \(partClass)")
            #expect((LockClueSet.cell(for: partClass) != nil) == expected, "class \(partClass): a cell exactly then")
            if LockClueSet.carriesClue(partClass) { count += 1 }
        }
        #expect(count == 3)
        #expect(LockClueSet.cell(for: .glass) == 0.16)
        #expect(LockClueSet.cell(for: .ring) == 0.14)
        #expect(LockClueSet.cell(for: .dim) == 0.14)
        #expect(!LockClueSet.carriesClue(.stem))
        #expect(!LockClueSet.carriesClue(.belt))
        #expect(!LockClueSet.carriesClue(.hubOpen))
        #expect(LockClueSet.cell(for: .silver) == nil)
        #expect(LockClueSet.cell(for: .hubClosed) == nil)
    }

    @Test func equalCluesExactlyWhenEqualHuesAndPinsHoldOnMatchingClues() throws {
        var levels: Int = 0
        var states: Int = 0
        var itemCount: Int = 0
        var pairs: Int = 0
        var equalPairs: Int = 0
        var mismatches: Int = 0
        var pinsChecked: Int = 0
        var pinsHeld: Int = 0
        for id in Self.clueLevels {
            let entry: LockCurriculumEntry = try Self.entry(id)
            let level: GradientLocksmithLevel = entry.level
            let names: [String] = ["start", "target"]
            let offsetList: [LockOffsets] = [level.startOffsets, entry.target]
            for index in 0..<names.count {
                let offsets: LockOffsets = offsetList[index]
                let label: String = "\(id) \(names[index])"
                let snapshot: LockSceneSnapshot = try GradientLocksmithSceneCompiler.compile(level, offsets: offsets,
                                                                                            tier: 0)
                let uniforms: LockPinUniforms = LockPinUniforms(level: level, offsets: offsets)
                let judgement: LockJudgement = GradientLocksmithLock.judge(level, offsets: offsets)
                // Blocks: the wheel part's hue at each spoke (the clue of the glass block there).
                var blockHues: [[Int]] = Array(repeating: [], count: level.wheels.count)
                var flat: [(name: String, hue: Int)] = []
                for part in snapshot.parts where part.kind == .wheel {
                    guard part.index >= 0, part.index < level.wheels.count else {
                        Issue.record("\(label): wheel part \(part.index) outside the level")
                        continue
                    }
                    #expect(part.hues.count == level.sectors, "\(label) wheel \(part.index): one hue per spoke")
                    for spoke in 0..<part.hues.count {
                        let shown: HueStep = GradientLocksmithLock.shown(level, offsets: offsets, wheel: part.index,
                                                                         spoke: spoke)
                        #expect(part.hues[spoke] == shown.rawValue, "\(label) wheel \(part.index) spoke \(spoke)")
                        #expect(uniforms.wheelHues[part.index][spoke] == shown.rawValue,
                                "\(label) wheel \(part.index) spoke \(spoke): the drawn hue")
                        flat.append((name: "block \(part.index).\(spoke)", hue: part.hues[spoke]))
                    }
                    blockHues[part.index] = part.hues
                }
                // Pegs: the demanded hue the packed pin carries, equal to the Core judgement's demand.
                #expect(judgement.pins.count == level.pins.count, "\(label): one judged state per pin")
                for (pin, state) in judgement.pins.enumerated() {
                    let packed: Float = uniforms.packed[pin]
                    let demand: Int = level.pins[pin].demand(inner: state.inner).rawValue
                    let peg: Int = try #require(Self.demanded(packed), "\(label) pin \(pin): a packed value")
                    #expect(peg == demand, "\(label) pin \(pin): |p| − 1 is the demanded hue")
                    #expect((packed > 0) == state.holds, "\(label) pin \(pin): the sign is the hold")
                    flat.append((name: "peg \(pin)", hue: peg))
                    let outerWheel: Int = level.pins[pin].seam + 1
                    let spoke: Int = level.pins[pin].spoke
                    let row: [Int] = blockHues[outerWheel]
                    guard spoke >= 0, spoke < row.count else {
                        Issue.record("\(label) pin \(pin): no outer block at spoke \(spoke)")
                        continue
                    }
                    let pegClue: HueGlyphClue? = LockClueSet.clue(hue: peg)
                    let blockClue: HueGlyphClue? = LockClueSet.clue(hue: row[spoke])
                    #expect((pegClue == blockClue) == state.holds,
                            "\(label) pin \(pin): holds exactly when its peg's clue equals the outer block's")
                    if index == 1 {
                        #expect(state.holds, "\(label) pin \(pin): every pin holds at the target")
                    }
                    pinsChecked += 1
                    if state.holds { pinsHeld += 1 }
                }
                for i in 0..<flat.count {
                    let first: HueGlyphClue? = LockClueSet.clue(hue: flat[i].hue)
                    if first == nil { Issue.record("\(label) \(flat[i].name): a hue outside 0 … 11") }
                    for j in 0..<flat.count where j != i {
                        let second: HueGlyphClue? = LockClueSet.clue(hue: flat[j].hue)
                        let sameClue: Bool = first == second
                        let sameHue: Bool = flat[i].hue == flat[j].hue
                        if sameClue != sameHue {
                            Issue.record("\(label) \(flat[i].name) and \(flat[j].name)")
                            mismatches += 1
                        }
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
        #expect(mismatches == 0)
        #expect(pairs > 0)
        #expect(equalPairs > 0, "a held peg shares its outer block's hue, so equality is exercised")
        #expect(equalPairs < pairs, "different hues occur, so inequality is exercised")
        #expect(pinsHeld > 0)
        let counts: String = "items=\(itemCount) pairs=\(pairs) equal=\(equalPairs)"
        print("PROBE gl-clue-hues levels=\(levels) states=\(states) \(counts) pins=\(pinsChecked) held=\(pinsHeld)")
    }

    // MARK: Comfort mapping (T-R03G0607-016, T-R03G0607-020, FR-R03G0607-010)

    @Test func refusalCueMapsEachRuleCue() {
        #expect(LockComfortMapping.refusalCue(.shakeWheel) == .shake)
        #expect(LockComfortMapping.refusalCue(.lockWheel) == .lock)
        #expect(LockComfortMapping.refusalCue(.showDriver(wheel: 0)) == GuideRefusalCue.none)
        #expect(LockComfortMapping.refusalCue(.showDriver(wheel: 3)) == GuideRefusalCue.none)
        #expect(LockComfortMapping.refusalCue(.flashBudget) == .flashBudget)
        #expect(LockComfortMapping.refusalCue(LockCue.none) == GuideRefusalCue.none)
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

    /// Checks the cue presentations, the camera and the beat of one comfort.
    static func checkCues(_ comfort: GuideComfort, reduceFlashing: Bool, reduceMotion: Bool) {
        let label: String = "flashing \(reduceFlashing) motion \(reduceMotion)"
        let shake: GuideCuePresentation = reduceMotion ? GuideCuePresentation.none : .shake(0.25)
        let wobble: GuideCuePresentation = reduceMotion ? GuideCuePresentation.none : .wobble(0.25)
        let budget: GuideCuePresentation = reduceFlashing ? .outlinedCounter(1.0) : .pulse
        #expect(LockComfortMapping.cue(.shakeWheel, comfort: comfort) == shake, "shakeWheel \(label)")
        #expect(LockComfortMapping.cue(.lockWheel, comfort: comfort) == wobble, "lockWheel \(label)")
        #expect(LockComfortMapping.cue(.showDriver(wheel: 1), comfort: comfort) == GuideCuePresentation.none,
                "showDriver \(label)")
        #expect(LockComfortMapping.cue(.flashBudget, comfort: comfort) == budget, "flashBudget \(label)")
        #expect(LockComfortMapping.cue(LockCue.none, comfort: comfort) == GuideCuePresentation.none, "\(label)")
        let camera: GuideCameraTransition = reduceMotion ? .cut : .glide(0.35)
        #expect(comfort.cameraTransition == camera, "camera \(label)")
        for beat in beats {
            #expect(LockComfortMapping.beat(beat, comfort: comfort) == (reduceMotion ? 0 : beat), "beat \(label)")
        }
        for cue in rejectCues {
            #expect(LockComfortMapping.cue(cue, comfort: comfort)
                    == GuideCelebration.cue(LockComfortMapping.refusalCue(cue), comfort: comfort), "\(cue) \(label)")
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
                    let notice: String? = LockComfortMapping.notice(comfort: comfort, fallbackActive: fallback)
                    let expected: String? = cluesOn && fallback ? "Hue marks need the full renderer." : nil
                    #expect(notice == expected, "clues \(clues) differentiate \(differentiate) fallback \(fallback)")
                    #expect(LockComfortMapping.notice(cluesOn: cluesOn, fallbackActive: fallback) == expected,
                            "the flag form agrees: clues \(cluesOn) fallback \(fallback)")
                    if notice != nil { shown += 1 }
                    cases += 1
                }
            }
        }
        #expect(cases == 12)
        #expect(shown == 3, "on with either flag, and system with Differentiate Without Color")
    }

    // MARK: Calm visuals (T-R03G0607-020, FR-R03G0607-010, SC-R03G0607-006)

    @Test func reduceMotionDropsShakeAndLockCutsTheCameraAndHoldsTheBeat() throws {
        let calm: GuideComfort = Self.comfort(flashing: .off, motion: .on)
        #expect(calm.reduceMotion && !calm.reduceFlashing)
        #expect(LockComfortMapping.cue(.shakeWheel, comfort: calm) == GuideCuePresentation.none)
        #expect(LockComfortMapping.cue(.lockWheel, comfort: calm) == GuideCuePresentation.none)
        #expect(LockComfortMapping.cue(.flashBudget, comfort: calm) == .pulse)
        #expect(calm.cameraTransition == .cut)
        let look: LockLook = try LockLookTable.standard.look(tier: 0)
        let arcs: [Double] = [0, 0.25, 0.5, 0.75, 1]
        for beat in Self.beats {
            let held: Int = LockComfortMapping.beat(beat, comfort: calm)
            #expect(held == 0, "beat \(beat) held at 0")
            for arc in arcs {
                #expect(LockShading.beltGain(look: look, arc: arc, beat: held)
                        == LockShading.beltGain(look: look, arc: arc, beat: 0), "beat \(beat) arc \(arc): still")
            }
        }
        let lively: GuideComfort = Self.comfort(flashing: .off, motion: .off)
        #expect(LockComfortMapping.cue(.shakeWheel, comfort: lively) == .shake(0.25))
        #expect(LockComfortMapping.cue(.lockWheel, comfort: lively) == .wobble(0.25))
        #expect(lively.cameraTransition == .glide(0.35))
        var moves: Bool = false
        for beat in Self.beats {
            let drawn: Int = LockComfortMapping.beat(beat, comfort: lively)
            #expect(drawn == beat, "beat \(beat) passes through")
            for arc in arcs where LockShading.beltGain(look: look, arc: arc, beat: drawn)
                != LockShading.beltGain(look: look, arc: arc, beat: 0) {
                moves = true
            }
        }
        #expect(moves, "without Reduce Motion the belt pulse moves with the beat")
    }

    @Test func reduceFlashingOutlinesTheCounterAndLimitsTheGlow() throws {
        let calm: GuideComfort = Self.comfort(flashing: .on, motion: .off)
        #expect(calm.reduceFlashing && !calm.reduceMotion)
        #expect(LockComfortMapping.cue(.flashBudget, comfort: calm) == .outlinedCounter(1.0))
        #expect(LockComfortMapping.cue(.shakeWheel, comfort: calm) == .shake(0.25))
        for tier in 0...2 {
            let look: LockLook = try LockLookTable.standard.look(tier: tier)
            let glow: GlowSetting = try #require(look.glow, "tier \(tier) glows")
            let graph: EffectGraphDescription = glow.graph(reduceFlashing: calm.reduceFlashing)
            let last: EffectPassDescription = try #require(graph.passes.last)
            #expect(last.type == "flashLimit", "tier \(tier): Reduce Flashing ends the glow in the flash limit")
            #expect(last.id == GlowSetting.flashLimitPassID, "tier \(tier)")
            #expect(graph.output == last.output, "tier \(tier): the limited output is the graph's")
            #expect(graph.output == GlowSetting.flashLimitOutput, "tier \(tier)")
            #expect(look.glowGraph(reduceFlashing: true) == graph, "tier \(tier): the look's graph is the shared one")
            #expect(LockLookTable.standard.glowGraph(tier: tier, reduceFlashing: true) == graph,
                    "tier \(tier): the table's graph is the shared one")
            let plain: EffectGraphDescription = glow.graph(reduceFlashing: false)
            var limits: Int = 0
            for pass in plain.passes where pass.type == "flashLimit" { limits += 1 }
            #expect(limits == 0, "tier \(tier): no flash limit without Reduce Flashing")
        }
        let bare: LockLook = try LockLookTable.standard.look(tier: 3)
        #expect(bare.glow == nil, "tier 3 has no glow")
    }

    @Test func reducedCelebrationIsNeverClippedByTheFlashLimiter() {
        #expect(LockLook.softStartAbove == 0.25, "the proxy is the highest non-emissive cap")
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
        print("PROBE gl-flash-trace reduced frames=\(frames) maxDifference=\(maxDifference)")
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
        print("PROBE gl-flash-trace normal frames=121 maxDifference=\(clipped)")
        #expect(clipped > 1e-3, "the normal pulse would be clipped")
    }

    // MARK: Settings sweep (T-R03G0607-016, FR-R03G0607-011)

    /// Every guide setting (tutorial on/off × clues on/off/system) under every system flag set and shell choice is
    /// read on gl-001, gl-041 and gl-081 at a played state (the catalog witness's first turn applied): the clues of
    /// every block and peg, the comfort mapping, the notice and the idea card are built for each, and none of them
    /// changes the play state (fingerprint, move count, status) or the progress's canonical bytes.
    @Test func settingsLeavePlayAndProgressUnchanged() throws {
        let bools: [Bool] = [false, true]
        let choices: [Choice] = [.system, .on, .off]
        let curriculum: LockCurriculum = try Self.loaded.get()
        var notes: [String: String] = [:]
        for entry in curriculum.entries {
            if let note = entry.note { notes[entry.level.id] = note }
        }
        var progress: LockProgress = LockProgress.fresh.recordSolve("gl-001", unaided: true)
        if let card = LockLevelRules.cardIDs.first {
            progress = progress.markCardSeen(card)
        }
        let bytes: Data = progress.encoded()
        var reads: Int = 0
        for id in Self.sweepLevels {
            let entry: LockCurriculumEntry = try Self.entry(id)
            let level: GradientLocksmithLevel = entry.level
            var play: GradientLocksmithPlay = GradientLocksmithPlay(level: level)
            let first: LockMove = try #require(entry.turns.first, "\(id) has a witness turn")
            let action: GradientLocksmithAction = .turn(
                wheel: first.wheel, direction: first.direction,
                control: GradientLocksmithAction.controlID(wheel: first.wheel), tick: 1)
            if case .failure(let refusal) = play.apply(action) {
                Issue.record("\(id): the witness's first turn was refused: \(refusal.reason)")
            }
            let before: GradientLocksmithState = play.state
            #expect(before.movesSpent == 1, "\(id) a played state")
            let snapshot: LockSceneSnapshot = try GradientLocksmithSceneCompiler.compile(level, offsets: before.offsets,
                                                                                        tier: 0)
            let uniforms: LockPinUniforms = LockPinUniforms(level: level, offsets: before.offsets)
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
                                for part in snapshot.parts where part.kind == .wheel {
                                    for hue in part.hues where LockClueSet.clue(hue: hue) != nil { clued += 1 }
                                }
                                for pin in 0..<level.pins.count {
                                    if let hue = Self.demanded(uniforms.packed[pin]),
                                       LockClueSet.clue(hue: hue) != nil {
                                        clued += 1
                                    }
                                }
                                #expect(clued == level.wheels.count * level.sectors + level.pins.count,
                                        "\(id) every block and peg carries a clue")
                                for cue in Self.rejectCues {
                                    _ = LockComfortMapping.cue(cue, comfort: comfort)
                                }
                                _ = LockComfortMapping.beat(419, comfort: comfort)
                                _ = LockComfortMapping.notice(comfort: comfort, fallbackActive: differentiate)
                                _ = progress.ideaCard(levelID: id, notes: notes, enabled: comfort.tutorial)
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
        print("PROBE gl-settings-sweep reads=\(reads)")
    }
}
