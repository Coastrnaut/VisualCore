// PhasePrismCluesTests — feature R03-G08-07 T-R03G0807-014 and T-R03G0807-018 (agent D) (US4, US5; spec
// clarifications 1 and 5; FR-008, FR-010, FR-011; research D4, D8; plan amendments A1 … A6; contracts/guide.md
// §PhasePrismScene). The colour-independent clues and the comfort mapping of Phase Prism:
// - the marks (T-014): circle solid, triangle stripes and square dots for packets 1 … 3, diamond solid and diamond
//   stripes for a full and a dim ring, plus dots and plus crosshatch for a dark and a lit cage, as the shared
//   `SurfaceClueMark(shape:pattern:)` named "<shape>, <pattern>", pairwise distinct; packet cell 0.10, ring cell
//   0.06, cage cell 0.05, antialias 0.08, darkening 0.45;
// - on pp-021, pp-061 and pp-082 at their start and target settings (tier 0 snapshots), two clued parts carry equal
//   marks exactly when they are the same kind in the same state; every ring kind equals its record's `full` flag (and
//   numerator = 4^layer), every cage kind its record's `lit` flag (and some packet's numerator on the trap's facet
//   above 0); at the target every ring is full and every cage dark (`PROBE pp-clue-states`);
// - comfort (T-014, T-018): shakeDial → shake, lockDial → lock, flashBudget → flashBudget, none → none; every shell
//   choice × system flag gives shake / none, wobble / none and pulse / outlinedCounter(1.0); the beat is 0 under
//   Reduce Motion and Reduce Motion cuts the camera; the fallback notice "Crystal marks need the full renderer." shows
//   only with clues on and the fallback active; Reduce Flashing keeps the lock's 0.25 s wobble (no luminance change)
//   and ends each glowing tier's glow (`GlowSetting.graph(reduceFlashing: true)`) in the flash-limit pass; the reduced
//   celebration sampled at 60 Hz for 2 s through `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped (≤ 1e-9,
//   SC-006, `PROBE pp-flash-trace`), while the normal pulse is;
// - `settingsLeavePlayAndProgressUnchanged` (FR-011): on pp-001, pp-041 and pp-081 every guide setting under every
//   system flag and shell choice leaves the play fingerprint, move count, status and the progress bytes unchanged.
// Flash proxy: the brightest capped part's luminance under the celebration, `PrismLook.softStartAbove` (0.25, the
// highest non-emissive cap) × glow factor.
// Explicit types, plain loops; no clock, no random source, no time assertion.
import Foundation
import PhasePrismCore
import Testing
import VisualCoreEffectsGraph
import VisualCoreExperience
import VisualCoreParameters
import VisualCoreSimulation
@testable import PhasePrismScene

@Suite struct PhasePrismCluesTests {
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    enum TestError: Error, Sendable {
        case missing(String)
    }

    /// Every rule-kernel cue.
    static let ruleCues: [PrismCue] = [.shakeDial, .lockDial, .flashBudget, .none]
    /// The seven drawn kinds in the order of clarification 1.
    static let kinds: [PrismClueKind] = [.packet(0), .packet(1), .packet(2), .ringFull, .ringDim, .cageDark, .cageLit]
    /// The frame interval of the flash trace: 60 Hz.
    static let frame: Double = 1.0 / 60.0
    /// Beats that pass through unchanged without Reduce Motion.
    static let beats: [Int] = [0, 1, 59, 60, 239, 240, 479, 480, 1_000, -7]
    /// The clue levels (second, fourth and last band).
    static let clueLevels: [String] = ["pp-021", "pp-061", "pp-082"]
    /// The settings-sweep levels.
    static let sweepLevels: [String] = ["pp-001", "pp-041", "pp-081"]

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
        PrismLook.softStartAbove * factor
    }

    /// 4^layer, the denominator of a facet in layer `layer`.
    static func denominator(_ layer: Int) -> Int {
        var value: Int = 1
        for _ in 0..<max(layer, 0) { value *= 4 }
        return value
    }

    /// The numerator of light record `light` on the facet (`layer`, `lane`) of a crystal with `lanes` lanes; 0 when
    /// the facet lies outside the record.
    static func numerator(_ light: PrismLightRecord, layer: Int, lane: Int, lanes: Int) -> Int {
        let index: Int = (layer - 1) * lanes + lane
        guard index >= 0, index < light.numerators.count else { return 0 }
        return light.numerators[index]
    }

    // MARK: Marks (T-R03G0807-014)

    @Test func marksAreTheSevenDistinctSharedMarks() {
        let shapes: [ClueShape] = [.circle, .triangle, .square, .diamond, .diamond, .plus, .plus]
        let patterns: [CluePattern] = [.solid, .stripes, .dots, .solid, .stripes, .dots, .crosshatch]
        let names: [String] = ["circle, solid", "triangle, stripes", "square, dots", "diamond, solid",
                               "diamond, stripes", "plus, dots", "plus, crosshatch"]
        for index in 0..<Self.kinds.count {
            let mark: SurfaceClueMark = PrismClueSet.mark(Self.kinds[index])
            let expected: SurfaceClueMark = SurfaceClueMark(shape: shapes[index], pattern: patterns[index],
                                                            name: names[index])
            #expect(mark == expected, "\(Self.kinds[index])")
            #expect(mark == SurfaceClueMark(shape: shapes[index], pattern: patterns[index]), "\(Self.kinds[index])")
            #expect(mark.name == mark.shape.spokenName + ", " + mark.pattern.spokenName)
        }
        var distinct: Int = 0
        for a in 0..<Self.kinds.count {
            for b in 0..<Self.kinds.count where a != b {
                let first: SurfaceClueMark = PrismClueSet.mark(Self.kinds[a])
                let second: SurfaceClueMark = PrismClueSet.mark(Self.kinds[b])
                #expect(first != second, "\(Self.kinds[a]) and \(Self.kinds[b])")
                #expect(first.shape != second.shape || first.pattern != second.pattern,
                        "\(Self.kinds[a]) and \(Self.kinds[b]) differ without colour")
                #expect(first.name != second.name)
                distinct += 1
            }
        }
        #expect(distinct == 42)
        for packet in 0...2 {
            #expect(PrismClueSet.packetMark(packet) == PrismClueSet.mark(.packet(packet)), "packet \(packet)")
        }
        #expect(PrismClueSet.packetMark(-1) == PrismClueSet.packetMark(0), "clamped below")
        #expect(PrismClueSet.packetMark(5) == PrismClueSet.packetMark(2), "clamped above")
    }

    @Test func constantsAndCellsHold() {
        #expect(PrismClueSet.packetCell == 0.10)
        #expect(PrismClueSet.ringCell == 0.06)
        #expect(PrismClueSet.cageCell == 0.05)
        #expect(PrismClueSet.antialias == 0.08)
        #expect(PrismClueSet.darkening == 0.45)
        let cells: [Double] = [0.10, 0.10, 0.10, 0.06, 0.06, 0.05, 0.05]
        for index in 0..<Self.kinds.count {
            #expect(PrismClueSet.cell(Self.kinds[index]) == cells[index], "\(Self.kinds[index])")
        }
        #expect(PrismComfortMapping.fallbackNotice == "Crystal marks need the full renderer.")
        #expect(PrismComfortMapping.fallbackNotice == GuideSentences.marksNeedRenderer("Crystal"))
    }

    // MARK: States on real levels (T-R03G0807-014)

    @Test func equalMarksExactlyWhenSameKindAndStateOnRealLevels() throws {
        var levels: Int = 0
        var settings: Int = 0
        var ringsChecked: Int = 0
        var cagesChecked: Int = 0
        var dim: Int = 0
        var lit: Int = 0
        var pairs: Int = 0
        var equalPairs: Int = 0
        var mismatches: Int = 0
        for id in Self.clueLevels {
            let entry: PrismCurriculumEntry = try Self.entry(id)
            let level: PhasePrismLevel = entry.level
            let names: [String] = ["start", "target"]
            let list: [PrismSetting] = [level.startSetting, entry.target]
            var beads: Int = 0
            for packet in level.packets { beads += packet.beads.count }
            for index in 0..<names.count {
                let label: String = "\(id) \(names[index])"
                let snapshot: PrismSceneSnapshot = try PhasePrismSceneCompiler.compile(level, setting: list[index],
                                                                                       tier: 0)
                let rings: [PrismClueKind] = PrismClueSet.ringKinds(snapshot: snapshot)
                let cages: [PrismClueKind] = PrismClueSet.cageKinds(snapshot: snapshot)
                #expect(rings.count == snapshot.rings.count, "\(label): one kind per ring record")
                #expect(rings.count == beads, "\(label): one ring per target bead")
                #expect(cages.count == snapshot.cages.count, "\(label): one kind per cage record")
                #expect(cages.count == level.traps.count, "\(label): one cage per trap")
                var flat: [(name: String, kind: PrismClueKind)] = []
                for light in snapshot.lights {
                    flat.append((name: "light \(light.packet)", kind: .packet(light.packet)))
                    flat.append((name: "source \(light.packet)", kind: .packet(light.packet)))
                }
                var dimHere: Int = 0
                var litHere: Int = 0
                for ring in 0..<min(rings.count, snapshot.rings.count) {
                    let record: PrismRingRecord = snapshot.rings[ring]
                    #expect(rings[ring] == (record.full ? .ringFull : .ringDim), "\(label) ring \(ring): the flag")
                    let full: Bool = record.numerator == Self.denominator(record.layer)
                    #expect(record.full == full, "\(label) ring \(ring): full iff numerator = 4^layer")
                    if index == 1 { #expect(rings[ring] == .ringFull, "\(label) ring \(ring) at target") }
                    if rings[ring] == .ringDim { dimHere += 1 }
                    flat.append((name: "ring \(ring)", kind: rings[ring]))
                    ringsChecked += 1
                }
                for cage in 0..<min(cages.count, snapshot.cages.count) {
                    let record: PrismCageRecord = snapshot.cages[cage]
                    #expect(cages[cage] == (record.lit ? .cageLit : .cageDark), "\(label) cage \(cage): the flag")
                    var lighted: Bool = false
                    for light in snapshot.lights
                    where Self.numerator(light, layer: record.layer, lane: record.lane, lanes: level.lanes) > 0 {
                        lighted = true
                    }
                    #expect(record.lit == lighted, "\(label) cage \(cage): lit iff some packet lights the facet")
                    if index == 1 { #expect(cages[cage] == .cageDark, "\(label) cage \(cage) at target") }
                    if cages[cage] == .cageLit { litHere += 1 }
                    flat.append((name: "cage \(cage)", kind: cages[cage]))
                    cagesChecked += 1
                }
                if index == 0 {
                    #expect(dimHere + litHere > 0, "\(label): an unsolved start shows a dim ring or a lit cage")
                }
                dim += dimHere
                lit += litHere
                for i in 0..<flat.count {
                    let first: SurfaceClueMark = PrismClueSet.mark(flat[i].kind)
                    for j in 0..<flat.count where j != i {
                        let second: SurfaceClueMark = PrismClueSet.mark(flat[j].kind)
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
        #expect(settings == 6)
        #expect(mismatches == 0)
        #expect(equalPairs > 0, "a packet's light and source share a mark, so equality is exercised")
        #expect(equalPairs < pairs, "different kinds occur, so inequality is exercised")
        let counts: String = "rings=\(ringsChecked) dim=\(dim) cages=\(cagesChecked) lit=\(lit)"
        print("PROBE pp-clue-states levels=\(levels) settings=\(settings) \(counts) pairs=\(pairs) equal=\(equalPairs)")
    }

    // MARK: Comfort mapping (T-R03G0807-014, T-R03G0807-018)

    @Test func refusalCueMapsEachRuleCue() {
        #expect(PrismComfortMapping.refusalCue(.shakeDial) == .shake)
        #expect(PrismComfortMapping.refusalCue(.lockDial) == .lock)
        #expect(PrismComfortMapping.refusalCue(.flashBudget) == .flashBudget)
        #expect(PrismComfortMapping.refusalCue(PrismCue.none) == GuideRefusalCue.none)
        for reason in PrismRejectReason.allCases {
            let cue: PrismCue = PrismCue(reason: reason)
            #expect(PrismComfortMapping.refusalCue(cue) == PrismComfortMapping.refusalCue(PrismRejection(
                reason: reason).cue), "\(reason)")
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
        #expect(PrismComfortMapping.cue(.shakeDial, comfort: comfort) == shake, "shakeDial \(label)")
        #expect(PrismComfortMapping.cue(.lockDial, comfort: comfort) == wobble, "lockDial \(label)")
        #expect(PrismComfortMapping.cue(.flashBudget, comfort: comfort) == budget, "flashBudget \(label)")
        #expect(PrismComfortMapping.cue(PrismCue.none, comfort: comfort) == GuideCuePresentation.none,
                "none \(label)")
        let camera: GuideCameraTransition = reduceMotion ? .cut : .glide(0.35)
        #expect(comfort.cameraTransition == camera, "camera \(label)")
        for beat in beats {
            #expect(PrismComfortMapping.beat(beat, comfort: comfort) == (reduceMotion ? 0 : beat), "beat \(label)")
        }
        for cue in ruleCues {
            #expect(PrismComfortMapping.cue(cue, comfort: comfort)
                    == GuideCelebration.cue(PrismComfortMapping.refusalCue(cue), comfort: comfort),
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
                    let notice: String? = PrismComfortMapping.notice(comfort: comfort, fallbackActive: fallback)
                    let expected: String? = cluesOn && fallback ? "Crystal marks need the full renderer." : nil
                    #expect(notice == expected, "clues \(clues) differentiate \(differentiate) fallback \(fallback)")
                    #expect(PrismComfortMapping.notice(cluesOn: cluesOn, fallbackActive: fallback) == expected,
                            "the flag form agrees: clues \(cluesOn) fallback \(fallback)")
                    if notice != nil { shown += 1 }
                    cases += 1
                }
            }
        }
        #expect(cases == 12)
        #expect(shown == 3, "on with either flag, and system with Differentiate Without Color")
    }

    // MARK: Calm visuals (T-R03G0807-018)

    @Test func reduceMotionDropsShakeAndLockCutsTheCameraAndHoldsTheBeat() {
        let calm: GuideComfort = Self.comfort(flashing: .off, motion: .on)
        #expect(calm.reduceMotion && !calm.reduceFlashing)
        #expect(PrismComfortMapping.cue(.shakeDial, comfort: calm) == GuideCuePresentation.none)
        #expect(PrismComfortMapping.cue(.lockDial, comfort: calm) == GuideCuePresentation.none)
        #expect(PrismComfortMapping.cue(.flashBudget, comfort: calm) == .pulse)
        #expect(calm.cameraTransition == .cut)
        for beat in Self.beats {
            #expect(PrismComfortMapping.beat(beat, comfort: calm) == 0, "beat \(beat) held at 0")
        }
        let lively: GuideComfort = Self.comfort(flashing: .off, motion: .off)
        #expect(PrismComfortMapping.cue(.shakeDial, comfort: lively) == .shake(0.25))
        #expect(PrismComfortMapping.cue(.lockDial, comfort: lively) == .wobble(0.25))
        #expect(lively.cameraTransition == .glide(0.35))
        for beat in Self.beats {
            #expect(PrismComfortMapping.beat(beat, comfort: lively) == beat, "beat \(beat) passes through")
        }
    }

    @Test func reduceFlashingOutlinesTheCounterKeepsTheWobbleAndLimitsTheGlow() throws {
        let calm: GuideComfort = Self.comfort(flashing: .on, motion: .off)
        #expect(calm.reduceFlashing && !calm.reduceMotion)
        #expect(PrismComfortMapping.cue(.flashBudget, comfort: calm) == .outlinedCounter(1.0))
        #expect(PrismComfortMapping.cue(.lockDial, comfort: calm) == .wobble(0.25),
                "the lock keeps its 0.25 s wobble, a motion cue without a luminance change")
        #expect(PrismComfortMapping.cue(.shakeDial, comfort: calm) == .shake(0.25))
        for tier in 0...2 {
            let look: PrismLook = try PrismLookTable.standard.look(tier: tier)
            let glow: GlowSetting = try #require(look.glow, "tier \(tier) glows")
            let graph: EffectGraphDescription = glow.graph(reduceFlashing: calm.reduceFlashing)
            let last: EffectPassDescription = try #require(graph.passes.last)
            #expect(last.type == "flashLimit", "tier \(tier): Reduce Flashing ends the glow in the flash limit")
            #expect(last.id == GlowSetting.flashLimitPassID, "tier \(tier)")
            #expect(graph.output == last.output, "tier \(tier): the limited output is the graph's")
            #expect(graph.output == GlowSetting.flashLimitOutput, "tier \(tier)")
            #expect(look.glowGraph(reduceFlashing: true) == graph, "tier \(tier): the look's graph is the shared one")
            #expect(PrismLookTable.standard.glowGraph(tier: tier, reduceFlashing: true) == graph,
                    "tier \(tier): the table's graph is the shared one")
            let plain: EffectGraphDescription = glow.graph(reduceFlashing: false)
            var limits: Int = 0
            for pass in plain.passes where pass.type == "flashLimit" { limits += 1 }
            #expect(limits == 0, "tier \(tier): no flash limit without Reduce Flashing")
        }
        let bare: PrismLook = try PrismLookTable.standard.look(tier: 3)
        #expect(bare.glow == nil, "tier 3 has no glow")
    }

    @Test func reducedCelebrationIsNeverClippedByTheFlashLimiter() {
        #expect(PrismLook.softStartAbove == 0.25, "the proxy is the highest non-emissive cap")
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
        print("PROBE pp-flash-trace reduced frames=\(frames) maxDifference=\(maxDifference)")
        // The normal pulse rises faster than 0.3 per second, so the same limiter clips it: the check can fail.
        var normal: FlashLimiterModel = FlashLimiterModel(limitPerSecond: 0.3)
        var clipped: Double = 0
        for index in 0...120 {
            let t: Double = Double(index) * Self.frame
            let measured: Double = Self.measured(GuideCelebration.glowFactor(t: t, reduced: false))
            let step: (displayed: Double, gain: Double, bias: Double) = normal.step(measured: measured, dt: Self.frame)
            clipped = max(clipped, abs(step.displayed - measured))
        }
        print("PROBE pp-flash-trace normal frames=121 maxDifference=\(clipped)")
        #expect(clipped > 1e-3, "the normal pulse would be clipped")
    }

    // MARK: Settings sweep (T-R03G0807-014, FR-011)

    /// The play action of witness move `move` at tick `tick`: a phase turn of its chamber or a harmonic turn of its
    /// packet in its direction.
    static func action(_ move: PrismMove, tick: Int) -> PhasePrismAction {
        switch move.variable {
        case .chamber(let chamber): return .phase(chamber: chamber, direction: move.direction, tick: tick)
        case .harmonic(let packet): return .harmonic(packet: packet, direction: move.direction, tick: tick)
        }
    }

    /// Every guide setting (tutorial on/off × clues on/off/system) under every system flag set and shell choice is
    /// read on pp-001, pp-041 and pp-081 at a played state (the catalog witness's first turn applied): the clue kinds
    /// of the played snapshot, the comfort mapping, the notice and the idea card are built for each, and none of them
    /// changes the play state (fingerprint, move count, outcome) or the progress's canonical bytes.
    @Test func settingsLeavePlayAndProgressUnchanged() throws {
        let bools: [Bool] = [false, true]
        let choices: [Choice] = [.system, .on, .off]
        let curriculum: PrismCurriculum = try Self.loaded.get()
        var notes: [String: String] = [:]
        for entry in curriculum.entries {
            if let note = entry.note { notes[entry.level.id] = note }
        }
        var progress: PrismProgress = PrismProgress.fresh.recordSolve("pp-001", unaided: true)
        if let card = PrismLevelRules.cardIDs.first {
            progress = progress.markCardSeen(card)
        }
        let bytes: Data = progress.encoded()
        var reads: Int = 0
        for id in Self.sweepLevels {
            let entry: PrismCurriculumEntry = try Self.entry(id)
            let level: PhasePrismLevel = entry.level
            var play: PhasePrismPlay = PhasePrismPlay(level: level)
            let first: PrismMove = try #require(entry.moves.first, "\(id) has a witness move")
            if case .failure(let refusal) = play.apply(Self.action(first, tick: 1)) {
                Issue.record("\(id): the witness's first turn was refused: \(refusal.reason)")
            }
            let before: PrismPlayState = play.state
            #expect(before.moves == 1, "\(id) a played state")
            let snapshot: PrismSceneSnapshot = try PhasePrismSceneCompiler.compile(level, setting: before.setting,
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
                                let rings: [PrismClueKind] = PrismClueSet.ringKinds(snapshot: snapshot)
                                let cages: [PrismClueKind] = PrismClueSet.cageKinds(snapshot: snapshot)
                                #expect(rings.count == snapshot.rings.count, "\(id) every ring carries a clue")
                                #expect(cages.count == snapshot.cages.count, "\(id) every cage carries a clue")
                                for kind in rings + cages {
                                    _ = PrismClueSet.mark(kind)
                                    _ = PrismClueSet.cell(kind)
                                }
                                for cue in Self.ruleCues {
                                    _ = PrismComfortMapping.cue(cue, comfort: comfort)
                                }
                                _ = PrismComfortMapping.beat(419, comfort: comfort)
                                _ = PrismComfortMapping.notice(comfort: comfort, fallbackActive: differentiate)
                                _ = progress.ideaCard(levelID: id, notes: notes, enabled: comfort.tutorial)
                                #expect(play.state == before, "\(id) state unchanged")
                                reads += 1
                            }
                        }
                    }
                }
            }
            #expect(play.state.fingerprint == before.fingerprint, "\(id) fingerprint")
            #expect(play.state.moves == before.moves, "\(id) move count")
            #expect(play.state.outcome == before.outcome, "\(id) status")
        }
        #expect(progress.encoded() == bytes, "the progress bytes are unchanged")
        #expect(reads == 3 * 2 * 3 * 2 * 2 * 3)
        print("PROBE pp-settings-sweep reads=\(reads)")
    }
}
