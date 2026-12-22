// PolarWaveglassCluesTests — feature R03-G09-07 T-R03G0907-014 and T-R03G0907-018 (agent D) (US4, US5; spec
// clarifications 1 and 5; FR-008, FR-010, FR-011; research D4, D8; contracts/guide.md §PolarWaveglassScene). The
// colour-independent clues and the comfort mapping of Polar Waveglass:
// - the marks (T-014): circle solid, circle stripes and circle crosshatch for a held, misplaced and stray bead,
//   diamond solid and diamond stripes for a holding and an open gate, hexagon dots and hexagon crosshatch for a clear
//   and a crossed shard, as the shared `SurfaceClueMark(shape:pattern:)` named "<shape>, <pattern>", pairwise
//   distinct; bead cell 0.16, gate cell 0.07, shard cell 0.06, antialias 0.08, darkening 0.45;
// - on pw-002, pw-022 and pw-082 at their start, catalog contrast (the contrast move applied to the target) and target
//   settings (tier 0 snapshots), two clued parts carry equal marks exactly when they are the same kind in the same
//   state; every bead kind equals `WaveglassStateUniforms.beads` (and the gate record on its spoke), every gate kind
//   its record's `holds` and every shard kind its `crossed`; at the target every bead is held, every gate holds and
//   every shard is clear (`PROBE pw-clue-states`);
// - comfort (T-014, T-018): shakeDial → shake, lockDial → lock, flashBudget → flashBudget, none → none; every shell
//   choice × system flag gives shake / none, wobble / none and pulse / outlinedCounter(1.0); the beat is 0 under
//   Reduce Motion and Reduce Motion cuts the camera; the fallback notice "Iris marks need the full renderer." shows
//   only with clues on and the fallback active; Reduce Flashing keeps the lock's 0.25 s wobble (no luminance change)
//   and ends each glowing tier's glow (`GlowSetting.graph(reduceFlashing: true)`) in the flash-limit pass; the reduced
//   celebration sampled at 60 Hz for 2 s through `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped (≤ 1e-9,
//   SC-006, `PROBE pw-flash-trace`), while the normal pulse is;
// - `settingsLeavePlayAndProgressUnchanged` (FR-011): on pw-001, pw-041 and pw-081 every guide setting under every
//   system flag and shell choice leaves the play fingerprint, move count, status and the progress bytes unchanged.
// Flash proxy: the brightest capped part's luminance under the celebration, `WaveglassLook.softStartAbove` (0.25, the
// highest non-emissive cap) × glow factor.
// Explicit types, plain loops; no clock, no random source, no time assertion.
import Foundation
import PolarWaveglassCore
import Testing
import VisualCoreEffectsGraph
import VisualCoreExperience
import VisualCoreParameters
import VisualCoreSimulation
@testable import PolarWaveglassScene

@Suite struct PolarWaveglassCluesTests {
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    enum TestError: Error, Sendable {
        case missing(String)
    }

    /// Every rule-kernel cue.
    static let ruleCues: [ActionRejected.Cue] = [.shakeDial, .lockDial, .flashBudget, .none]
    /// The seven drawn kinds in the order of clarification 1.
    static let kinds: [PolarClueKind] = [.beadHeld, .beadMisplaced, .beadStray, .gateHolds, .gateOpen, .shardClear,
                                         .shardCrossed]
    /// The frame interval of the flash trace: 60 Hz.
    static let frame: Double = 1.0 / 60.0
    /// Beats that pass through unchanged without Reduce Motion.
    static let beats: [Int] = [0, 1, 59, 60, 239, 240, 479, 480, 1_000, -7]
    /// The clue levels (first, second and last band).
    static let clueLevels: [String] = ["pw-002", "pw-022", "pw-082"]
    /// The settings-sweep levels.
    static let sweepLevels: [String] = ["pw-001", "pw-041", "pw-081"]

    // MARK: Shared catalog

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PolarCurriculum, PolarCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<PolarCurriculum, PolarCurriculumError> {
        do {
            return .success(try PolarCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> PolarCurriculumEntry {
        let curriculum: PolarCurriculum = try loaded.get()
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
        WaveglassLook.softStartAbove * factor
    }

    /// The play action of witness move `move` at tick `tick`: a step of its dial in its direction.
    static func action(_ move: PolarWaveglassPuzzle.Move, tick: Int) -> PolarWaveglassAction {
        .step(control: move.variable.controlID, direction: move.direction, tick: tick)
    }

    /// The named settings of a clue level: start, the catalog contrast (when the entry has one) and target.
    static func settings(_ entry: PolarCurriculumEntry) -> [(name: String, setting: PolarSetting)] {
        var list: [(name: String, setting: PolarSetting)] = [(name: "start", setting: entry.level.startSetting)]
        if let contrast = entry.contrast {
            let puzzle: PolarWaveglassPuzzle = PolarWaveglassPuzzle(level: entry.level)
            if let moved = puzzle.apply(contrast.move, to: entry.target) {
                list.append((name: "contrast", setting: moved))
            }
        }
        list.append((name: "target", setting: entry.target))
        return list
    }

    // MARK: Marks (T-R03G0907-014)

    @Test func marksAreTheSevenDistinctSharedMarks() {
        let shapes: [ClueShape] = [.circle, .circle, .circle, .diamond, .diamond, .hexagon, .hexagon]
        let patterns: [CluePattern] = [.solid, .stripes, .crosshatch, .solid, .stripes, .dots, .crosshatch]
        let names: [String] = ["circle, solid", "circle, stripes", "circle, crosshatch", "diamond, solid",
                               "diamond, stripes", "hexagon, dots", "hexagon, crosshatch"]
        for index in 0..<Self.kinds.count {
            let mark: SurfaceClueMark = PolarClueSet.mark(Self.kinds[index])
            let expected: SurfaceClueMark = SurfaceClueMark(shape: shapes[index], pattern: patterns[index],
                                                            name: names[index])
            #expect(mark == expected, "\(Self.kinds[index])")
            #expect(mark == SurfaceClueMark(shape: shapes[index], pattern: patterns[index]), "\(Self.kinds[index])")
            #expect(mark.name == mark.shape.spokenName + ", " + mark.pattern.spokenName)
        }
        var distinct: Int = 0
        for a in 0..<Self.kinds.count {
            for b in 0..<Self.kinds.count where a != b {
                let first: SurfaceClueMark = PolarClueSet.mark(Self.kinds[a])
                let second: SurfaceClueMark = PolarClueSet.mark(Self.kinds[b])
                #expect(first != second, "\(Self.kinds[a]) and \(Self.kinds[b])")
                #expect(first.shape != second.shape || first.pattern != second.pattern,
                        "\(Self.kinds[a]) and \(Self.kinds[b]) differ without colour")
                #expect(first.name != second.name)
                distinct += 1
            }
        }
        #expect(distinct == 42)
        #expect(PolarClueSet.beadKind(state: WaveglassStateUniforms.held) == .beadHeld)
        #expect(PolarClueSet.beadKind(state: WaveglassStateUniforms.misplaced) == .beadMisplaced)
        #expect(PolarClueSet.beadKind(state: WaveglassStateUniforms.stray) == .beadStray)
    }

    @Test func constantsAndCellsHold() {
        #expect(PolarClueSet.beadCell == 0.16)
        #expect(PolarClueSet.gateCell == 0.07)
        #expect(PolarClueSet.shardCell == 0.06)
        #expect(PolarClueSet.antialias == 0.08)
        #expect(PolarClueSet.darkening == 0.45)
        let cells: [Double] = [0.16, 0.16, 0.16, 0.07, 0.07, 0.06, 0.06]
        for index in 0..<Self.kinds.count {
            #expect(PolarClueSet.cell(Self.kinds[index]) == cells[index], "\(Self.kinds[index])")
        }
        #expect(PolarComfortMapping.fallbackNotice == "Iris marks need the full renderer.")
        #expect(PolarComfortMapping.fallbackNotice == GuideSentences.marksNeedRenderer("Iris"))
    }

    // MARK: States on real levels (T-R03G0907-014)

    @Test func equalMarksExactlyWhenSameKindAndStateOnRealLevels() throws {
        var levels: Int = 0
        var settings: Int = 0
        var contrasts: Int = 0
        var beadsChecked: Int = 0
        var gatesChecked: Int = 0
        var shardsChecked: Int = 0
        var unsettled: Int = 0
        var pairs: Int = 0
        var equalPairs: Int = 0
        var mismatches: Int = 0
        for id in Self.clueLevels {
            let entry: PolarCurriculumEntry = try Self.entry(id)
            let level: PolarWaveglassLevel = entry.level
            let list: [(name: String, setting: PolarSetting)] = Self.settings(entry)
            #expect(entry.contrast != nil, "\(id) has a catalog contrast")
            for item in list {
                let label: String = "\(id) \(item.name)"
                let atTarget: Bool = item.name == "target"
                let snapshot: PolarSceneSnapshot = try PolarWaveglassSceneCompiler.compile(level, setting: item.setting,
                                                                                         tier: 0)
                let uniforms: WaveglassStateUniforms = WaveglassStateUniforms(snapshot: snapshot, level: level)
                let beads: [PolarClueKind] = PolarClueSet.beadKinds(snapshot: snapshot, level: level)
                let gates: [PolarClueKind] = PolarClueSet.gateKinds(snapshot: snapshot)
                let shards: [PolarClueKind] = PolarClueSet.shardKinds(snapshot: snapshot)
                let crests: Int = min(snapshot.rim.crests.count, WaveglassStateUniforms.maxBeads)
                #expect(beads.count == crests, "\(label): one kind per coded crest")
                #expect(gates.count == snapshot.gates.count, "\(label): one kind per gate record")
                #expect(gates.count == level.gates.count, "\(label): one gate record per gate")
                #expect(shards.count == snapshot.shards.count, "\(label): one kind per shard record")
                #expect(shards.count == level.shards.count, "\(label): one shard record per shard")
                var flat: [(name: String, kind: PolarClueKind)] = []
                var unsettledHere: Int = 0
                for bead in 0..<min(beads.count, crests) {
                    let state: Float = uniforms.beads[bead]
                    let fromUniform: PolarClueKind = state == WaveglassStateUniforms.held ? .beadHeld
                        : (state == WaveglassStateUniforms.misplaced ? .beadMisplaced : .beadStray)
                    #expect(beads[bead] == fromUniform, "\(label) bead \(bead): the uniform")
                    let spoke: Int = snapshot.rim.crests[bead]
                    var fromRecord: PolarClueKind = .beadStray
                    for record in snapshot.gates where record.spoke == spoke {
                        fromRecord = record.holds ? .beadHeld : .beadMisplaced
                        break
                    }
                    #expect(beads[bead] == fromRecord, "\(label) bead \(bead): the gate on spoke \(spoke)")
                    if atTarget { #expect(beads[bead] == .beadHeld, "\(label) bead \(bead) at target") }
                    if beads[bead] != .beadHeld { unsettledHere += 1 }
                    flat.append((name: "bead \(bead)", kind: beads[bead]))
                    beadsChecked += 1
                }
                for gate in 0..<min(gates.count, snapshot.gates.count) {
                    let record: PolarGateRecord = snapshot.gates[gate]
                    #expect(gates[gate] == (record.holds ? .gateHolds : .gateOpen), "\(label) gate \(gate): holds")
                    let holds: Bool = record.crest && record.lo <= record.radius && record.radius <= record.hi
                    #expect(record.holds == holds, "\(label) gate \(gate): holds iff a crest within lo … hi")
                    #expect((uniforms.gates[gate] == 1) == record.holds, "\(label) gate \(gate): the uniform")
                    if atTarget { #expect(gates[gate] == .gateHolds, "\(label) gate \(gate) at target") }
                    if gates[gate] == .gateOpen { unsettledHere += 1 }
                    flat.append((name: "gate \(gate)", kind: gates[gate]))
                    gatesChecked += 1
                }
                for shard in 0..<min(shards.count, snapshot.shards.count) {
                    let record: PolarShardRecord = snapshot.shards[shard]
                    #expect(shards[shard] == (record.crossed ? .shardCrossed : .shardClear),
                            "\(label) shard \(shard): crossed")
                    if shard < WaveglassStateUniforms.maxShards {
                        #expect((uniforms.shards[shard] == 1) == record.crossed, "\(label) shard \(shard): uniform")
                    }
                    if atTarget { #expect(shards[shard] == .shardClear, "\(label) shard \(shard) at target") }
                    if shards[shard] == .shardCrossed { unsettledHere += 1 }
                    flat.append((name: "shard \(shard)", kind: shards[shard]))
                    shardsChecked += 1
                }
                if snapshot.judgement != "solved" {
                    #expect(unsettledHere > 0, "\(label): an unsolved setting shows an unsettled clue")
                } else {
                    #expect(unsettledHere == 0, "\(label): a solved setting shows only settled clues")
                }
                if item.name == "contrast" { contrasts += 1 }
                unsettled += unsettledHere
                for i in 0..<flat.count {
                    let first: SurfaceClueMark = PolarClueSet.mark(flat[i].kind)
                    for j in 0..<flat.count where j != i {
                        let second: SurfaceClueMark = PolarClueSet.mark(flat[j].kind)
                        let same: Bool = flat[i].kind == flat[j].kind
                        if (first == second) != same {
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
        #expect(contrasts == 3, "every clue level's contrast is drawn")
        #expect(settings == 9)
        #expect(mismatches == 0)
        #expect(unsettled > 0, "unsettled states occur, so their marks are exercised")
        #expect(equalPairs > 0, "parts of the same kind and state share a mark, so equality is exercised")
        #expect(equalPairs < pairs, "different kinds occur, so inequality is exercised")
        let counts: String = "beads=\(beadsChecked) gates=\(gatesChecked) shards=\(shardsChecked) "
            + "unsettled=\(unsettled)"
        print("PROBE pw-clue-states levels=\(levels) settings=\(settings) \(counts) pairs=\(pairs) equal=\(equalPairs)")
    }

    // MARK: Comfort mapping (T-R03G0907-014, T-R03G0907-018)

    @Test func refusalCueMapsEachRuleCue() {
        #expect(PolarComfortMapping.refusalCue(.shakeDial) == .shake)
        #expect(PolarComfortMapping.refusalCue(.lockDial) == .lock)
        #expect(PolarComfortMapping.refusalCue(.flashBudget) == .flashBudget)
        #expect(PolarComfortMapping.refusalCue(ActionRejected.Cue.none) == GuideRefusalCue.none)
        for reason in ActionRejected.Reason.allCases {
            let cue: ActionRejected.Cue = ActionRejected.Cue(reason: reason)
            #expect(PolarComfortMapping.refusalCue(cue)
                    == PolarComfortMapping.refusalCue(ActionRejected(reason: reason).cue), "\(reason)")
        }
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
        #expect(PolarComfortMapping.cue(.shakeDial, comfort: comfort) == shake, "shakeDial \(label)")
        #expect(PolarComfortMapping.cue(.lockDial, comfort: comfort) == wobble, "lockDial \(label)")
        #expect(PolarComfortMapping.cue(.flashBudget, comfort: comfort) == budget, "flashBudget \(label)")
        #expect(PolarComfortMapping.cue(ActionRejected.Cue.none, comfort: comfort) == GuideCuePresentation.none,
                "none \(label)")
        let camera: GuideCameraTransition = reduceMotion ? .cut : .glide(0.35)
        #expect(comfort.cameraTransition == camera, "camera \(label)")
        for beat in beats {
            #expect(PolarComfortMapping.beat(beat, comfort: comfort) == (reduceMotion ? 0 : beat), "beat \(label)")
        }
        for cue in ruleCues {
            #expect(PolarComfortMapping.cue(cue, comfort: comfort)
                    == GuideCelebration.cue(PolarComfortMapping.refusalCue(cue), comfort: comfort),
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
                    let notice: String? = PolarComfortMapping.notice(comfort: comfort, fallbackActive: fallback)
                    let expected: String? = cluesOn && fallback ? "Iris marks need the full renderer." : nil
                    #expect(notice == expected, "clues \(clues) differentiate \(differentiate) fallback \(fallback)")
                    #expect(PolarComfortMapping.notice(cluesOn: cluesOn, fallbackActive: fallback) == expected,
                            "the flag form agrees: clues \(cluesOn) fallback \(fallback)")
                    if notice != nil { shown += 1 }
                    cases += 1
                }
            }
        }
        #expect(cases == 12)
        #expect(shown == 3, "on with either flag, and system with Differentiate Without Color")
    }

    // MARK: Calm visuals (T-R03G0907-018)

    @Test func reduceMotionDropsShakeAndLockCutsTheCameraAndHoldsTheBeat() {
        let calm: GuideComfort = Self.comfort(flashing: .off, motion: .on)
        #expect(calm.reduceMotion && !calm.reduceFlashing)
        #expect(PolarComfortMapping.cue(.shakeDial, comfort: calm) == GuideCuePresentation.none)
        #expect(PolarComfortMapping.cue(.lockDial, comfort: calm) == GuideCuePresentation.none)
        #expect(PolarComfortMapping.cue(.flashBudget, comfort: calm) == .pulse)
        #expect(calm.cameraTransition == .cut)
        for beat in Self.beats {
            #expect(PolarComfortMapping.beat(beat, comfort: calm) == 0, "beat \(beat) held at 0")
        }
        let lively: GuideComfort = Self.comfort(flashing: .off, motion: .off)
        #expect(PolarComfortMapping.cue(.shakeDial, comfort: lively) == .shake(0.25))
        #expect(PolarComfortMapping.cue(.lockDial, comfort: lively) == .wobble(0.25))
        #expect(lively.cameraTransition == .glide(0.35))
        for beat in Self.beats {
            #expect(PolarComfortMapping.beat(beat, comfort: lively) == beat, "beat \(beat) passes through")
        }
    }

    @Test func reduceFlashingOutlinesTheCounterKeepsTheWobbleAndLimitsTheGlow() throws {
        let calm: GuideComfort = Self.comfort(flashing: .on, motion: .off)
        #expect(calm.reduceFlashing && !calm.reduceMotion)
        #expect(PolarComfortMapping.cue(.flashBudget, comfort: calm) == .outlinedCounter(1.0))
        #expect(PolarComfortMapping.cue(.lockDial, comfort: calm) == .wobble(0.25),
                "the lock keeps its 0.25 s wobble, a motion cue without a luminance change")
        #expect(PolarComfortMapping.cue(.shakeDial, comfort: calm) == .shake(0.25))
        for tier in 0...2 {
            let look: WaveglassLook = try WaveglassLookTable.standard.look(tier: tier)
            let glow: GlowSetting = try #require(look.glow, "tier \(tier) glows")
            let graph: EffectGraphDescription = glow.graph(reduceFlashing: calm.reduceFlashing)
            let last: EffectPassDescription = try #require(graph.passes.last)
            #expect(last.type == "flashLimit", "tier \(tier): Reduce Flashing ends the glow in the flash limit")
            #expect(last.id == GlowSetting.flashLimitPassID, "tier \(tier)")
            #expect(graph.output == last.output, "tier \(tier): the limited output is the graph's")
            #expect(graph.output == GlowSetting.flashLimitOutput, "tier \(tier)")
            #expect(look.glowGraph(reduceFlashing: true) == graph, "tier \(tier): the look's graph is the shared one")
            #expect(WaveglassLookTable.standard.glowGraph(tier: tier, reduceFlashing: true) == graph,
                    "tier \(tier): the table's graph is the shared one")
            let plain: EffectGraphDescription = glow.graph(reduceFlashing: false)
            var limits: Int = 0
            for pass in plain.passes where pass.type == "flashLimit" { limits += 1 }
            #expect(limits == 0, "tier \(tier): no flash limit without Reduce Flashing")
        }
        let bare: WaveglassLook = try WaveglassLookTable.standard.look(tier: 3)
        #expect(bare.glow == nil, "tier 3 has no glow")
    }

    @Test func reducedCelebrationIsNeverClippedByTheFlashLimiter() {
        #expect(WaveglassLook.softStartAbove == 0.25, "the proxy is the highest non-emissive cap")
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
        print("PROBE pw-flash-trace reduced frames=\(frames) maxDifference=\(maxDifference)")
        // The normal pulse rises faster than 0.3 per second, so the same limiter clips it: the check can fail.
        var normal: FlashLimiterModel = FlashLimiterModel(limitPerSecond: 0.3)
        var clipped: Double = 0
        for index in 0...120 {
            let t: Double = Double(index) * Self.frame
            let measured: Double = Self.measured(GuideCelebration.glowFactor(t: t, reduced: false))
            let step: (displayed: Double, gain: Double, bias: Double) = normal.step(measured: measured, dt: Self.frame)
            clipped = max(clipped, abs(step.displayed - measured))
        }
        print("PROBE pw-flash-trace normal frames=121 maxDifference=\(clipped)")
        #expect(clipped > 1e-3, "the normal pulse would be clipped")
    }

    // MARK: Settings sweep (T-R03G0907-014, FR-011)

    /// Every guide setting (tutorial on/off × clues on/off/system) under every system flag set and shell choice is
    /// read on pw-001, pw-041 and pw-081 at a played state (the catalog witness's first step applied): the clue kinds
    /// of the played snapshot, the comfort mapping, the notice and the idea card are built for each, and none of them
    /// changes the play state (fingerprint, move count, outcome) or the progress's canonical bytes.
    @Test func settingsLeavePlayAndProgressUnchanged() throws {
        let bools: [Bool] = [false, true]
        let choices: [Choice] = [.system, .on, .off]
        let curriculum: PolarCurriculum = try Self.loaded.get()
        var notes: [String: String] = [:]
        for entry in curriculum.entries {
            if let note = entry.note { notes[entry.level.id] = note }
        }
        var progress: PolarProgress = PolarProgress.fresh.recordSolve("pw-001", unaided: true)
        if let card = PolarLevelRules.cardIDs.first {
            progress = progress.markCardSeen(card)
        }
        let bytes: Data = progress.encoded()
        var reads: Int = 0
        for id in Self.sweepLevels {
            let entry: PolarCurriculumEntry = try Self.entry(id)
            let level: PolarWaveglassLevel = entry.level
            var play: PolarWaveglassPlay = PolarWaveglassPlay(level: level)
            let first: PolarWaveglassPuzzle.Move = try #require(entry.moves.first, "\(id) has a witness move")
            if case .failure(let refusal) = play.apply(Self.action(first, tick: 1)) {
                Issue.record("\(id): the witness's first step was refused: \(refusal.reason)")
            }
            let before: PolarWaveglassPlay = play
            let fingerprint: String = play.fingerprint
            #expect(before.moves == 1, "\(id) a played state")
            let snapshot: PolarSceneSnapshot = try PolarWaveglassSceneCompiler.compile(level, setting: before.setting,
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
                                let beads: [PolarClueKind] = PolarClueSet.beadKinds(snapshot: snapshot, level: level)
                                let gates: [PolarClueKind] = PolarClueSet.gateKinds(snapshot: snapshot)
                                let shards: [PolarClueKind] = PolarClueSet.shardKinds(snapshot: snapshot)
                                #expect(gates.count == snapshot.gates.count, "\(id) every gate carries a clue")
                                #expect(shards.count == snapshot.shards.count, "\(id) every shard carries a clue")
                                for kind in beads + gates + shards {
                                    _ = PolarClueSet.mark(kind)
                                    _ = PolarClueSet.cell(kind)
                                }
                                for cue in Self.ruleCues {
                                    _ = PolarComfortMapping.cue(cue, comfort: comfort)
                                }
                                _ = PolarComfortMapping.beat(419, comfort: comfort)
                                _ = PolarComfortMapping.notice(comfort: comfort, fallbackActive: differentiate)
                                _ = progress.ideaCard(levelID: id, notes: notes, enabled: comfort.tutorial)
                                #expect(play == before, "\(id) state unchanged")
                                reads += 1
                            }
                        }
                    }
                }
            }
            #expect(play.fingerprint == fingerprint, "\(id) fingerprint")
            #expect(play.moves == before.moves, "\(id) move count")
            #expect(play.outcome == before.outcome, "\(id) status")
        }
        #expect(progress.encoded() == bytes, "the progress bytes are unchanged")
        #expect(reads == 3 * 2 * 3 * 2 * 2 * 3)
        print("PROBE pw-settings-sweep reads=\(reads)")
    }
}
