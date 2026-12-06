// BesselFountainCluesTests — feature R03-G07-07 T-R03G0707-014 and T-R03G0707-018 (agent D) (US4, US5; spec
// clarifications 1, 2, 5; research D4, D8; plan amendments 1 … 5; contracts/guide.md §BesselFountainScene). The
// colour-independent clues and the comfort mapping of Bessel Fountain:
// - the marks (T-014): circle solid, triangle stripes, square stripes, ring dots and plus crosshatch for the five
//   states, as `SurfaceClueMark`s named "<shape>, <pattern>", pairwise distinct; crown cell 0.10, slab cell 0.15,
//   antialias 0.08, darkening 0.45;
// - on bf-022, bf-042 and bf-081 at their start and target settings, two clued parts carry equal marks exactly when
//   they are the same kind in the same state; every crown state equals the Core's `FountainCrownSide` and the
//   judgement (reached when passed, below under `low`, above over `high`), and every slab state the R03-G07-05
//   `FountainStateUniforms.lids` flag (`PROBE bf-clue-states`);
// - `FountainClueUniforms(level:setting:)` has exactly 17 entries (0, 1, 2 by crown side; 0 beyond the crowns);
// - comfort (T-014, T-018): shakeSlot → shake, lockSlot → lock, flashPump → flashBudget on the pump readout,
//   flashBudget → flashBudget on the move counter, none → none; every shell choice × system flag gives shake / none,
//   wobble / none and pulse / outlinedCounter(1.0); the beat is 0 under Reduce Motion and Reduce Motion cuts the
//   camera; the fallback notice "Crown marks need the full renderer." shows only with clues on and the fallback
//   active; Reduce Flashing's glow (`GlowSetting.graph(reduceFlashing: true)` of each glowing tier) ends in the
//   flash-limit pass; the reduced celebration sampled at 60 Hz for 2 s through `FlashLimiterModel(limitPerSecond:
//   0.3)` is never clipped (≤ 1e-9, SC-006, `PROBE bf-flash-trace`), while the normal pulse is;
// - `settingsLeavePlayAndProgressUnchanged` (FR-011): on bf-001, bf-041 and bf-081 every guide setting under every
//   system flag and shell choice leaves the play fingerprint, move count, status and the progress bytes unchanged.
// Flash proxy: the brightest capped part's luminance under the celebration, `FountainLook.softStartAbove` (0.25, the
// highest non-emissive cap) × glow factor.
// Explicit types, plain loops; no clock, no random source, no time assertion.
import BesselFountainCore
import Foundation
import Testing
import VisualCoreEffectsGraph
import VisualCoreExperience
import VisualCoreParameters
import VisualCoreSimulation
@testable import BesselFountainScene

@Suite struct BesselFountainCluesTests {
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    enum TestError: Error, Sendable {
        case missing(String)
    }

    /// Every rule-kernel cue.
    static let ruleCues: [FountainCue] = [.shakeSlot, .lockSlot, .flashPump, .flashBudget, .none]
    /// The frame interval of the flash trace: 60 Hz.
    static let frame: Double = 1.0 / 60.0
    /// Beats that pass through unchanged without Reduce Motion.
    static let beats: [Int] = [0, 1, 59, 60, 239, 240, 479, 480, 1_000, -7]
    /// The clue levels (second, third and last band).
    static let clueLevels: [String] = ["bf-022", "bf-042", "bf-081"]
    /// The settings-sweep levels.
    static let sweepLevels: [String] = ["bf-001", "bf-041", "bf-081"]

    // MARK: Shared catalog

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<FountainCurriculum, FountainCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<FountainCurriculum, FountainCurriculumError> {
        do {
            return .success(try FountainCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> FountainCurriculumEntry {
        let curriculum: FountainCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw TestError.missing("level \(id)")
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
        FountainLook.softStartAbove * factor
    }

    /// The clue state the judgement alone gives crown `crown`: reached when passed, below under `low`, above over
    /// `high`; nil for a crown neither passed nor outside its window (never at a readable setting).
    static func judged(_ level: BesselFountainLevel, _ judgement: FountainJudgement, crown: Int) -> FountainClueState? {
        let state: FountainCrownState = judgement.crowns[crown]
        let window: FountainCrown = level.crowns[crown]
        if state.passed { return .crownReached }
        if state.height < window.low { return .crownBelow }
        if state.height > window.high { return .crownAbove }
        return nil
    }

    // MARK: Marks (T-R03G0707-014)

    @Test func marksAreTheFiveDistinctSharedMarks() {
        let states: [FountainClueState] = [.crownReached, .crownBelow, .crownAbove, .lidClear, .lidTouched]
        let shapes: [ClueShape] = [.circle, .triangle, .square, .ring, .plus]
        let patterns: [CluePattern] = [.solid, .stripes, .stripes, .dots, .crosshatch]
        let names: [String] = ["circle, solid", "triangle, stripes", "square, stripes", "ring, dots",
                               "plus, crosshatch"]
        #expect(FountainClueState.allCases.count == 5)
        for index in 0..<states.count {
            let mark: SurfaceClueMark = FountainClueSet.mark(states[index])
            let expected: SurfaceClueMark = SurfaceClueMark(shape: shapes[index], pattern: patterns[index],
                                                            name: names[index])
            #expect(mark == expected, "\(states[index])")
            #expect(mark.name == "\(names[index].split(separator: ",")[0]), \(mark.pattern.spokenName)")
        }
        var distinct: Int = 0
        for a in 0..<states.count {
            for b in 0..<states.count where a != b {
                let first: SurfaceClueMark = FountainClueSet.mark(states[a])
                let second: SurfaceClueMark = FountainClueSet.mark(states[b])
                #expect(first != second, "\(states[a]) and \(states[b])")
                #expect(first.shape != second.shape || first.pattern != second.pattern,
                        "\(states[a]) and \(states[b]) differ without colour")
                #expect(first.name != second.name)
                distinct += 1
            }
        }
        #expect(distinct == 20)
    }

    @Test func constantsHold() {
        #expect(FountainClueSet.crownCell == 0.10)
        #expect(FountainClueSet.slabCell == 0.15)
        #expect(FountainClueSet.antialias == 0.08)
        #expect(FountainClueSet.darkening == 0.45)
        #expect(FountainClueUniforms.crownSideUniform == "u_crownSide")
        #expect(FountainClueUniforms.crownCount == 17)
        #expect(FountainComfortMapping.fallbackNotice == "Crown marks need the full renderer.")
        #expect(FountainComfortMapping.fallbackNotice == GuideSentences.marksNeedRenderer("Crown"))
    }

    // MARK: States on real levels (T-R03G0707-014)

    @Test func equalMarksExactlyWhenSameKindAndStateOnRealLevels() throws {
        var levels: Int = 0
        var settings: Int = 0
        var crownsChecked: Int = 0
        var slabsChecked: Int = 0
        var touched: Int = 0
        var unmet: Int = 0
        var pairs: Int = 0
        var equalPairs: Int = 0
        var mismatches: Int = 0
        for id in Self.clueLevels {
            let entry: FountainCurriculumEntry = try Self.entry(id)
            let level: BesselFountainLevel = entry.level
            let names: [String] = ["start", "target"]
            let list: [FountainSetting] = [level.startSetting, entry.target]
            for index in 0..<names.count {
                let setting: FountainSetting = list[index]
                let label: String = "\(id) \(names[index])"
                let judgement: FountainJudgement = BesselFountainBasin.judge(level, setting: setting)
                let crowns: [FountainClueState] = FountainClueSet.crownStates(level: level, setting: setting)
                let sides: [FountainCrownSide] = FountainCrownSide.sides(level: level, setting: setting)
                #expect(crowns.count == level.crowns.count, "\(label): one state per crown")
                #expect(sides.count == level.crowns.count, "\(label): one side per crown")
                var flat: [(name: String, state: FountainClueState)] = []
                for crown in 0..<min(crowns.count, sides.count) {
                    #expect(crowns[crown] == FountainClueSet.state(sides[crown]), "\(label) crown \(crown): the side")
                    #expect(crowns[crown] == Self.judged(level, judgement, crown: crown),
                            "\(label) crown \(crown): the judgement")
                    if index == 1 { #expect(crowns[crown] == .crownReached, "\(label) crown \(crown) at target") }
                    if crowns[crown] != .crownReached { unmet += 1 }
                    flat.append((name: "crown \(crown)", state: crowns[crown]))
                    crownsChecked += 1
                }
                let slabCount: Int = BesselFountainSceneCompiler.lidSlabs(level.lids).count
                let flags: [Float] = FountainStateUniforms(level: level, setting: setting).lids
                let slabs: [FountainClueState] = FountainClueSet.slabStates(level: level, setting: setting)
                #expect(slabs.count == slabCount, "\(label): one state per drawn slab")
                for slab in 0..<min(slabs.count, slabCount) {
                    let flagged: Bool = flags[slab] == 1
                    #expect(slabs[slab] == (flagged ? .lidTouched : .lidClear), "\(label) slab \(slab): the flag")
                    if index == 1 { #expect(slabs[slab] == .lidClear, "\(label) slab \(slab) at target") }
                    if flagged { touched += 1 }
                    flat.append((name: "slab \(slab)", state: slabs[slab]))
                    slabsChecked += 1
                }
                for i in 0..<flat.count {
                    let first: SurfaceClueMark = FountainClueSet.mark(flat[i].state)
                    for j in 0..<flat.count where j != i {
                        let second: SurfaceClueMark = FountainClueSet.mark(flat[j].state)
                        let sameKind: Bool = flat[i].name.hasPrefix("crown") == flat[j].name.hasPrefix("crown")
                        let sameState: Bool = flat[i].state == flat[j].state
                        if (first == second) != (sameKind && sameState) {
                            Issue.record("\(label) \(flat[i].name) and \(flat[j].name)")
                            mismatches += 1
                        }
                        pairs += 1
                        if first == second { equalPairs += 1 }
                    }
                }
                settings += 1
            }
            levels += 1
        }
        #expect(levels == 3)
        #expect(settings == 6)
        #expect(mismatches == 0)
        #expect(equalPairs > 0, "reached crowns share a mark, so equality is exercised")
        #expect(equalPairs < pairs, "different states occur, so inequality is exercised")
        #expect(unmet > 0, "some start leaves a crown unreached")
        let counts: String = "crowns=\(crownsChecked) unmet=\(unmet) slabs=\(slabsChecked) touched=\(touched)"
        print("PROBE bf-clue-states levels=\(levels) settings=\(settings) \(counts) pairs=\(pairs) equal=\(equalPairs)")
    }

    @Test func crownSideUniformHasSeventeenEntriesBySide() throws {
        var checked: Int = 0
        for id in Self.clueLevels {
            let entry: FountainCurriculumEntry = try Self.entry(id)
            let level: BesselFountainLevel = entry.level
            let list: [FountainSetting] = [level.startSetting, entry.target]
            for setting in list {
                let uniforms: FountainClueUniforms = FountainClueUniforms(level: level, setting: setting)
                #expect(uniforms.crownSide.count == 17, "\(id): exactly 17 entries")
                let states: [FountainClueState] = FountainClueSet.crownStates(level: level, setting: setting)
                for crown in 0..<uniforms.crownSide.count {
                    var expected: Float = 0
                    if crown < states.count {
                        if states[crown] == .crownBelow { expected = 1 }
                        if states[crown] == .crownAbove { expected = 2 }
                    }
                    #expect(uniforms.crownSide[crown] == expected, "\(id) crown \(crown)")
                    checked += 1
                }
            }
        }
        #expect(checked == 3 * 2 * 17)
        // An unreadable setting (no slot) gives every crown the too-low side.
        let level: BesselFountainLevel = try Self.entry("bf-081").level
        let unreadable: FountainClueUniforms = FountainClueUniforms(level: level, setting: FountainSetting(slots: []))
        for crown in 0..<17 {
            #expect(unreadable.crownSide[crown] == (crown < level.crowns.count ? 1 : 0), "unreadable crown \(crown)")
        }
    }

    // MARK: Comfort mapping (T-R03G0707-014, T-R03G0707-018)

    @Test func refusalCueMapsEachRuleCueAndTarget() {
        #expect(FountainComfortMapping.refusalCue(.shakeSlot) == .shake)
        #expect(FountainComfortMapping.refusalCue(.lockSlot) == .lock)
        #expect(FountainComfortMapping.refusalCue(.flashPump) == .flashBudget)
        #expect(FountainComfortMapping.refusalCue(.flashBudget) == .flashBudget)
        #expect(FountainComfortMapping.refusalCue(FountainCue.none) == GuideRefusalCue.none)
        #expect(FountainComfortMapping.target(.flashPump) == .pumpReadout)
        #expect(FountainComfortMapping.target(.flashBudget) == .moveCounter)
        #expect(FountainComfortMapping.target(.shakeSlot) == nil)
        #expect(FountainComfortMapping.target(.lockSlot) == nil)
        #expect(FountainComfortMapping.target(FountainCue.none) == nil)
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
        #expect(FountainComfortMapping.cue(.shakeSlot, comfort: comfort) == shake, "shakeSlot \(label)")
        #expect(FountainComfortMapping.cue(.lockSlot, comfort: comfort) == wobble, "lockSlot \(label)")
        #expect(FountainComfortMapping.cue(.flashPump, comfort: comfort) == budget, "flashPump \(label)")
        #expect(FountainComfortMapping.cue(.flashBudget, comfort: comfort) == budget, "flashBudget \(label)")
        #expect(FountainComfortMapping.cue(FountainCue.none, comfort: comfort) == GuideCuePresentation.none,
                "none \(label)")
        let camera: GuideCameraTransition = reduceMotion ? .cut : .glide(0.35)
        #expect(comfort.cameraTransition == camera, "camera \(label)")
        for beat in beats {
            #expect(FountainComfortMapping.beat(beat, comfort: comfort) == (reduceMotion ? 0 : beat), "beat \(label)")
        }
        for cue in ruleCues {
            #expect(FountainComfortMapping.cue(cue, comfort: comfort)
                    == GuideCelebration.cue(FountainComfortMapping.refusalCue(cue), comfort: comfort),
                    "\(cue) \(label)")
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
                    let notice: String? = FountainComfortMapping.notice(comfort: comfort, fallbackActive: fallback)
                    let expected: String? = cluesOn && fallback ? "Crown marks need the full renderer." : nil
                    #expect(notice == expected, "clues \(clues) differentiate \(differentiate) fallback \(fallback)")
                    #expect(FountainComfortMapping.notice(cluesOn: cluesOn, fallbackActive: fallback) == expected,
                            "the flag form agrees: clues \(cluesOn) fallback \(fallback)")
                    if notice != nil { shown += 1 }
                    cases += 1
                }
            }
        }
        #expect(cases == 12)
        #expect(shown == 3, "on with either flag, and system with Differentiate Without Color")
    }

    // MARK: Calm visuals (T-R03G0707-018)

    @Test func reduceMotionDropsShakeAndLockCutsTheCameraAndHoldsTheBeat() {
        let calm: GuideComfort = Self.comfort(flashing: .off, motion: .on)
        #expect(calm.reduceMotion && !calm.reduceFlashing)
        #expect(FountainComfortMapping.cue(.shakeSlot, comfort: calm) == GuideCuePresentation.none)
        #expect(FountainComfortMapping.cue(.lockSlot, comfort: calm) == GuideCuePresentation.none)
        #expect(FountainComfortMapping.cue(.flashBudget, comfort: calm) == .pulse)
        #expect(FountainComfortMapping.cue(.flashPump, comfort: calm) == .pulse)
        #expect(calm.cameraTransition == .cut)
        for beat in Self.beats {
            #expect(FountainComfortMapping.beat(beat, comfort: calm) == 0, "beat \(beat) held at 0")
        }
        let lively: GuideComfort = Self.comfort(flashing: .off, motion: .off)
        #expect(FountainComfortMapping.cue(.shakeSlot, comfort: lively) == .shake(0.25))
        #expect(FountainComfortMapping.cue(.lockSlot, comfort: lively) == .wobble(0.25))
        #expect(lively.cameraTransition == .glide(0.35))
        for beat in Self.beats {
            #expect(FountainComfortMapping.beat(beat, comfort: lively) == beat, "beat \(beat) passes through")
        }
    }

    @Test func reduceFlashingOutlinesTheCountersAndLimitsTheGlow() throws {
        let calm: GuideComfort = Self.comfort(flashing: .on, motion: .off)
        #expect(calm.reduceFlashing && !calm.reduceMotion)
        #expect(FountainComfortMapping.cue(.flashBudget, comfort: calm) == .outlinedCounter(1.0))
        #expect(FountainComfortMapping.cue(.flashPump, comfort: calm) == .outlinedCounter(1.0))
        #expect(FountainComfortMapping.cue(.shakeSlot, comfort: calm) == .shake(0.25))
        for tier in 0...2 {
            let look: FountainLook = try FountainLookTable.standard.look(tier: tier)
            let glow: GlowSetting = try #require(look.glow, "tier \(tier) glows")
            let graph: EffectGraphDescription = glow.graph(reduceFlashing: calm.reduceFlashing)
            let last: EffectPassDescription = try #require(graph.passes.last)
            #expect(last.type == "flashLimit", "tier \(tier): Reduce Flashing ends the glow in the flash limit")
            #expect(last.id == GlowSetting.flashLimitPassID, "tier \(tier)")
            #expect(graph.output == last.output, "tier \(tier): the limited output is the graph's")
            #expect(graph.output == GlowSetting.flashLimitOutput, "tier \(tier)")
            #expect(look.glowGraph(reduceFlashing: true) == graph, "tier \(tier): the look's graph is the shared one")
            #expect(FountainLookTable.standard.glowGraph(tier: tier, reduceFlashing: true) == graph,
                    "tier \(tier): the table's graph is the shared one")
            let plain: EffectGraphDescription = glow.graph(reduceFlashing: false)
            var limits: Int = 0
            for pass in plain.passes where pass.type == "flashLimit" { limits += 1 }
            #expect(limits == 0, "tier \(tier): no flash limit without Reduce Flashing")
        }
        let bare: FountainLook = try FountainLookTable.standard.look(tier: 3)
        #expect(bare.glow == nil, "tier 3 has no glow")
    }

    @Test func reducedCelebrationIsNeverClippedByTheFlashLimiter() {
        #expect(FountainLook.softStartAbove == 0.25, "the proxy is the highest non-emissive cap")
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
        print("PROBE bf-flash-trace reduced frames=\(frames) maxDifference=\(maxDifference)")
        // The normal pulse rises faster than 0.3 per second, so the same limiter clips it: the check can fail.
        var normal: FlashLimiterModel = FlashLimiterModel(limitPerSecond: 0.3)
        var clipped: Double = 0
        for index in 0...120 {
            let t: Double = Double(index) * Self.frame
            let measured: Double = Self.measured(GuideCelebration.glowFactor(t: t, reduced: false))
            let step: (displayed: Double, gain: Double, bias: Double) = normal.step(measured: measured, dt: Self.frame)
            clipped = max(clipped, abs(step.displayed - measured))
        }
        print("PROBE bf-flash-trace normal frames=121 maxDifference=\(clipped)")
        #expect(clipped > 1e-3, "the normal pulse would be clipped")
    }

    // MARK: Settings sweep (T-R03G0707-014, FR-011)

    /// Every guide setting (tutorial on/off × clues on/off/system) under every system flag set and shell choice is
    /// read on bf-001, bf-041 and bf-081 at a played state (the catalog witness's first step applied): the clue states
    /// and uniforms, the comfort mapping, the notice and the idea card are built for each, and none of them changes
    /// the play state (fingerprint, move count, status) or the progress's canonical bytes.
    @Test func settingsLeavePlayAndProgressUnchanged() throws {
        let bools: [Bool] = [false, true]
        let choices: [Choice] = [.system, .on, .off]
        let curriculum: FountainCurriculum = try Self.loaded.get()
        var notes: [String: String] = [:]
        for entry in curriculum.entries {
            if let note = entry.note { notes[entry.level.id] = note }
        }
        var progress: FountainProgress = FountainProgress.fresh.recordSolve("bf-001", unaided: true)
        if let card = FountainLevelRules.cardIDs.first {
            progress = progress.markCardSeen(card)
        }
        let bytes: Data = progress.encoded()
        var reads: Int = 0
        for id in Self.sweepLevels {
            let entry: FountainCurriculumEntry = try Self.entry(id)
            let level: BesselFountainLevel = entry.level
            var play: BesselFountainPlay = BesselFountainPlay(level: level)
            let first: FountainMove = try #require(entry.steps.first, "\(id) has a witness step")
            let action: BesselFountainAction = .step(
                slot: first.slot, dial: first.dial, direction: first.direction,
                control: BesselFountainAction.controlID(slot: first.slot, dial: first.dial), tick: 1)
            if case .failure(let refusal) = play.apply(action) {
                Issue.record("\(id): the witness's first step was refused: \(refusal.reason)")
            }
            let before: BesselFountainState = play.state
            #expect(before.movesSpent == 1, "\(id) a played state")
            let setting: FountainSetting = before.setting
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
                                let crowns: [FountainClueState] = FountainClueSet.crownStates(level: level,
                                                                                              setting: setting)
                                let slabs: [FountainClueState] = FountainClueSet.slabStates(level: level,
                                                                                            setting: setting)
                                #expect(crowns.count == level.crowns.count, "\(id) every crown carries a clue")
                                #expect(slabs.count == BesselFountainSceneCompiler.lidSlabs(level.lids).count,
                                        "\(id) every slab carries a clue")
                                _ = FountainClueUniforms(level: level, setting: setting)
                                for cue in Self.ruleCues {
                                    _ = FountainComfortMapping.cue(cue, comfort: comfort)
                                }
                                _ = FountainComfortMapping.beat(419, comfort: comfort)
                                _ = FountainComfortMapping.notice(comfort: comfort, fallbackActive: differentiate)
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
        print("PROBE bf-settings-sweep reads=\(reads)")
    }
}
