// ColorVaultsCluesTests — feature R03-G16-07 T-R03G1607-016, T-R03G1607-023 (agent D) (US4, US5; FR-R03G1607-008,
// FR-R03G1607-010, FR-R03G1607-011; SC-R03G1607-005, SC-R03G1607-006; contracts/scene.md; data-model.md). Host tests
// of the colour-independent marks, their CPU shading, the room hints of the accessibility controls and calm visuals.
//
// The tests are independent evidence, written from the contracts, the data model and the planning model:
//   - `Facts` recomputes hues, light and targets from the level's integers, so no mark is judged by the readout that
//     made it;
//   - the expected marks are written out again (shape h ÷ 3, marks h mod 3) and the expected room hints are the
//     sentences of the model;
//   - the earlier shading result is `VaultShading` without its new last argument, compared bit for bit;
//   - the flash limit is the shared `FlashLimiterModel`; its measured value is clamped to 0 … 1, so the celebration
//     factor scales a mean of 0.8 (1.25 · 0.8 = 1).
// Tests: marks 1 … 8 (T-016), comfort 9 … 12 (T-023). No clock, no random source, no wall-clock bound.
import ColorVaultsCore
import Testing
import VisualCoreEffectsGraph
import VisualCoreExperience
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreSimulation
@testable import ColorVaultsScene

@Suite("ColorVaultsClues")
struct ColorVaultsCluesTests {
    typealias Level = ColorVaultsLevel
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    /// The five fixture levels, one per band.
    static let fixtureLevels: [String] = ["cv-001", "cv-021", "cv-041", "cv-061", "cv-081"]
    /// The targets of the 100 levels at the start and at the answer (planning model).
    static let targetCount: Int = 576
    /// The frame interval of the flash traces: 60 Hz.
    static let frame: Double = 1.0 / 60
    /// The most a displayed mean may move per second.
    static let limit: Double = 0.3
    /// The mean luminance the celebration factor scales in the flash trace.
    static let mean: Double = 0.8

    /// A level id the bundled catalog lacks.
    struct MissingLevel: Error {
        let id: String
    }

    // MARK: Helpers

    static func entry(_ id: String, in entries: [VaultCurriculumEntry]) throws -> VaultCurriculumEntry {
        for entry in entries where entry.level.id == id { return entry }
        throw MissingLevel(id: id)
    }

    /// Hue and light of every room at `setting`, from the level's integers.
    struct Facts {
        var hues: [Int] = []
        var lit: [Bool] = []

        init(_ level: Level, _ setting: VaultSetting) {
            hues.append(level.source)
            lit.append(true)
            for k in 1..<level.parents.count {
                let parent: Int = level.parents[k]
                let hue: Int = (hues[parent] + setting.shifts[k]) % 12
                let absorbed: Bool = (hue - level.filterStarts[k] + 12) % 12 < level.filterWidths[k]
                hues.append(hue)
                lit.append(lit[parent] && !absorbed)
            }
        }
    }

    /// The hint of room `k` in the model's words; nil when nothing is wanted.
    static func expectedHint(_ level: Level, _ facts: Facts, _ k: Int) -> String? {
        let target: Int = level.targets[k]
        let hue: Int = facts.hues[k]
        let lit: Bool = facts.lit[k]
        if target < 0 { return nil }
        if target == 12 { return lit ? "Needs darkness." : nil }
        if hue == target { return lit ? nil : "Needs light." }
        let up: Int = (target - hue + 12) % 12
        return up <= 6 ? "Raise the hue by \(up)." : "Lower the hue by \(12 - up)."
    }

    /// The bit patterns of the three channels.
    static func bits(_ v: SIMD3<Double>) -> [UInt64] {
        [v.x.bitPattern, v.y.bitPattern, v.z.bitPattern]
    }

    /// Rec. 709 luminance of a linear colour.
    static func luminance(_ c: SIMD3<Double>) -> Double {
        0.2126 * c.x + 0.7152 * c.y + 0.0722 * c.z
    }

    static func normalised(_ v: SIMD3<Double>) -> SIMD3<Double> {
        v / (v * v).sum().squareRoot()
    }

    /// One shading case: the class with its wheel step, room distance, solved flag and highlight strength.
    struct Shade {
        let partClass: VaultPartClass
        let hue: Double
        let q: Double
        let solved: Bool
        let highlight: Double
        let normal: SIMD3<Double>
        let toViewer: SIMD3<Double>

        func linear(_ look: VaultLook) -> SIMD3<Double> {
            VaultShading.linear(class: partClass, normal: normal, toViewer: toViewer, look: look, hue: hue, q: q,
                                solved: solved, highlight: highlight)
        }

        func linear(_ look: VaultLook, coverage: Double) -> SIMD3<Double> {
            VaultShading.linear(class: partClass, normal: normal, toViewer: toViewer, look: look, hue: hue, q: q,
                                solved: solved, highlight: highlight, clueCoverage: coverage)
        }

        func color(_ look: VaultLook) -> SIMD3<Double> {
            VaultShading.color(class: partClass, normal: normal, toViewer: toViewer, look: look, hue: hue, q: q,
                               solved: solved, highlight: highlight)
        }

        func color(_ look: VaultLook, coverage: Double) -> SIMD3<Double> {
            VaultShading.color(class: partClass, normal: normal, toViewer: toViewer, look: look, hue: hue, q: q,
                               solved: solved, highlight: highlight, clueCoverage: coverage)
        }
    }

    /// Every class, unsolved and solved, plain and highlighted, in two directions and at three hues.
    static func shades() -> [Shade] {
        let normals: [SIMD3<Double>] = [SIMD3<Double>(0, 1, 0), normalised(SIMD3<Double>(0.4, 1, -0.3))]
        let viewer: SIMD3<Double> = normalised(SIMD3<Double>(0.5, 0.4, 0.8))
        var out: [Shade] = []
        for partClass in VaultPartClass.allCases {
            for normal in normals {
                for hue in [0.0, 5.0, 11.0] {
                    for solved in [false, true] {
                        for highlight in [0.0, 0.5] {
                            out.append(Shade(partClass: partClass, hue: hue, q: 0.4, solved: solved,
                                             highlight: highlight, normal: normal, toViewer: viewer))
                        }
                    }
                }
            }
        }
        return out
    }

    // MARK: T-R03G1607-016 — marks (US4)

    @Test func fourteenMarksAreDistinct() {
        let shapes: [ClueShape] = [.circle, .triangle, .square, .diamond]
        let patterns: [CluePattern] = [.solid, .stripes, .dots]
        var marks: [SurfaceClueMark] = []
        for step in HueStep.all {
            let mark: SurfaceClueMark = VaultClueSet.mark(.hue(step))
            #expect(mark.shape == shapes[step.rawValue / 3], "hue \(step.rawValue): shape")
            #expect(mark.pattern == patterns[step.rawValue % 3], "hue \(step.rawValue): pattern")
            marks.append(mark)
        }
        let dark: SurfaceClueMark = VaultClueSet.mark(.starDark)
        let leaks: SurfaceClueMark = VaultClueSet.mark(.starLeaks)
        #expect(dark.shape == .star && dark.pattern == .solid, "a dark room's star is solid")
        #expect(leaks.shape == .star && leaks.pattern == .crosshatch, "a leaking room's star is crosshatched")
        marks.append(dark)
        marks.append(leaks)
        #expect(marks.count == 14)
        for a in marks.indices {
            for b in marks.indices where b > a {
                let same: Bool = marks[a].shape == marks[b].shape && marks[a].pattern == marks[b].pattern
                #expect(!same, "marks \(a) and \(b) are drawn alike")
                #expect(marks[a] != marks[b], "marks \(a) and \(b) are equal")
            }
        }
    }

    @Test func constantsHold() {
        #expect(VaultClueSet.cellShare == 0.5)
        #expect(VaultClueSet.antialias == 0.08)
        #expect(VaultClueSet.darkening == 0.45)
    }

    @Test func equalMarksExactlyWhenTheTargetHolds() throws {
        let entries: [VaultCurriculumEntry] = try ColorVaultsCurriculum.load().entries
        #expect(entries.count == 100)
        var targets: Int = 0
        var held: Int = 0
        var wrong: [String] = []
        for entry in entries {
            let level: Level = entry.level
            for setting in [level.startSetting, entry.target] {
                let facts: Facts = Facts(level, setting)
                let readout: VaultReadout = ColorVaultsField.readout(level, setting)
                for k in 0..<level.chamberCount where level.targets[k] >= 0 {
                    targets += 1
                    let target: Int = level.targets[k]
                    let floor: VaultClueKind? = VaultClueSet.floorKind(readout.chambers[k])
                    let beacon: VaultClueKind? = VaultClueSet.beaconKind(readout.chambers[k])
                    var right: Bool
                    var holds: Bool
                    if target == 12 {
                        holds = !facts.lit[k]
                        right = beacon == (facts.lit[k] ? .starLeaks : .starDark)
                    } else {
                        holds = facts.lit[k] && facts.hues[k] == target
                        let floorMark: SurfaceClueMark? = floor.map(VaultClueSet.mark)
                        let beaconMark: SurfaceClueMark? = beacon.map(VaultClueSet.mark)
                        right = beacon == .hue(HueStep(wrapping: target))
                        right = right && (facts.lit[k] && floorMark == beaconMark) == holds
                    }
                    right = right && readout.chambers[k].targetHolds == holds
                    if holds { held += 1 }
                    if !right { wrong.append("\(level.id) \(setting.line) room \(k)") }
                }
            }
        }
        #expect(targets == Self.targetCount, "\(targets) targets")
        #expect(held > 288 && held < targets, "\(held) held: every answer, some starts, not all")
        #expect(wrong.isEmpty, "\(wrong.count) wrong: \(wrong.prefix(5))")
    }

    @Test func darkFloorsCarryNoMark() throws {
        var dark: Int = 0
        var untargeted: Int = 0
        var wrong: [String] = []
        for entry in try ColorVaultsCurriculum.load().entries {
            let level: Level = entry.level
            for setting in [level.startSetting, entry.target] {
                let facts: Facts = Facts(level, setting)
                let readout: VaultReadout = ColorVaultsField.readout(level, setting)
                for k in 0..<level.chamberCount {
                    let floor: VaultClueKind? = VaultClueSet.floorKind(readout.chambers[k])
                    let beacon: VaultClueKind? = VaultClueSet.beaconKind(readout.chambers[k])
                    let expected: VaultClueKind? = facts.lit[k] ? .hue(HueStep(wrapping: facts.hues[k])) : nil
                    if !facts.lit[k] { dark += 1 }
                    if level.targets[k] < 0 { untargeted += 1 }
                    if floor != expected { wrong.append("\(level.id) floor \(k)") }
                    if (beacon == nil) != (level.targets[k] < 0) { wrong.append("\(level.id) beacon \(k)") }
                }
            }
        }
        #expect(dark > 0 && untargeted > 0, "\(dark) dark rooms, \(untargeted) rooms without a target")
        #expect(wrong.isEmpty, "\(wrong.count) wrong: \(wrong.prefix(5))")
    }

    @Test func coverageZeroIsBitEqual() throws {
        let look: VaultLook = try VaultLookTable.standard.look(tier: 0)
        let none: [Double] = [0, -0.5, -Double.infinity, Double.infinity, Double.nan]
        for shade in Self.shades() {
            let name: String = "\(shade.partClass) hue \(shade.hue) solved \(shade.solved) \(shade.highlight)"
            let linear: [UInt64] = Self.bits(shade.linear(look))
            let color: [UInt64] = Self.bits(shade.color(look))
            for coverage in none {
                #expect(Self.bits(shade.linear(look, coverage: coverage)) == linear, "\(name): linear at \(coverage)")
                #expect(Self.bits(shade.color(look, coverage: coverage)) == color, "\(name): color at \(coverage)")
            }
            if shade.partClass == .backdrop {
                #expect(Self.bits(shade.linear(look, coverage: 1)) == linear, "the backdrop carries no mark")
                #expect(Self.bits(shade.color(look, coverage: 1)) == color, "the backdrop carries no mark")
            }
        }
    }

    @Test func coverageDarkensAfterTheCap() throws {
        let look: VaultLook = try VaultLookTable.standard.look(tier: 0)
        let cases: [(coverage: Double, factor: Double)] = [
            (coverage: 0.25, factor: 0.8875), (coverage: 0.5, factor: 0.775), (coverage: 1, factor: 0.55),
            (coverage: 3, factor: 0.55),
        ]
        for shade in Self.shades() where shade.partClass != .backdrop {
            let plain: SIMD3<Double> = shade.linear(look)
            let name: String = "\(shade.partClass) hue \(shade.hue) solved \(shade.solved) \(shade.highlight)"
            for item in cases {
                let marked: SIMD3<Double> = shade.linear(look, coverage: item.coverage)
                var error: Double = 0
                for c in 0..<3 { error = max(error, abs(marked[c] - plain[c] * item.factor)) }
                #expect(error <= 1e-12, "\(name): factor \(item.factor), error \(error)")
            }
        }
        let up: SIMD3<Double> = SIMD3<Double>(0, 1, 0)
        let centre: SIMD3<Double> = SIMD3<Double>(1, 0.2, -2)
        let kind: VaultClueKind = .hue(HueStep(wrapping: 0))
        #expect(VaultShading.clueCoverage(kind, position: centre, normal: up, centre: centre, radius: 1.5) == 1,
                "a solid circle covers its middle")
        #expect(VaultShading.clueCoverage(nil, position: centre, normal: up, centre: centre, radius: 1.5) == 0)
        for radius in [0, -1, Double.infinity, -Double.infinity, Double.nan] {
            #expect(VaultShading.clueCoverage(kind, position: centre, normal: up, centre: centre, radius: radius) == 0,
                    "radius \(radius)")
        }
    }

    /// The distinct corners (within 1e-9) of the flat beacon of target `slot`: the part's vertices of that code below
    /// the marks that stand on it.
    static func beaconCorners(_ mesh: Mesh, slot: Int, below: Double) -> [Vec3] {
        var out: [Vec3] = []
        for i in mesh.positions.indices {
            let p: Vec3 = mesh.positions[i]
            guard VertexCode.code(uvx: mesh.uvs[i].x, scale: VaultPartCodes.scale) == slot, p.y <= below else {
                continue
            }
            var known: Bool = false
            for q in out where (q - p).length < 1e-9 {
                known = true
                break
            }
            if !known { out.append(p) }
        }
        return out
    }

    @Test func centreOfARoomIsTheMiddleOfAMark() throws {
        let entries: [VaultCurriculumEntry] = try ColorVaultsCurriculum.load().entries
        let up: SIMD3<Double> = SIMD3<Double>(0, 1, 0)
        let triangle: VaultClueKind = .hue(HueStep(wrapping: 3))
        var beacons: Int = 0
        var triangles: Int = 0
        for id in Self.fixtureLevels {
            let level: Level = try Self.entry(id, in: entries).level
            let rooms: [VaultRoom] = ColorVaultsSceneCompiler.layout(level)
            for room in rooms {
                let r: Double = room.radius
                let centre: SIMD3<Double> = SIMD3<Double>(room.x, 0, room.z)
                let middle: SIMD3<Double> = VaultClueSet.cluePoint(centre, centre: centre, radius: r)
                let p: SIMD2<Double> = SurfaceClue.cell(position: middle, normal: up, cell: 0.5 * r)
                #expect(abs(p.x) < 1e-9 && abs(p.y) < 1e-9, "\(id) room \(room.chamber): cell point \(p)")
                // The triangle's tip lies at −z, its flat side at +z: 0.7 of the half cell inside, then outside.
                let step: SIMD3<Double> = SIMD3<Double>(0, 0, 0.7 * 0.25 * r)
                let north: Double = VaultShading.clueCoverage(triangle, position: centre - step, normal: up,
                                                              centre: centre, radius: r)
                let south: Double = VaultShading.clueCoverage(triangle, position: centre + step, normal: up,
                                                              centre: centre, radius: r)
                #expect(north == 1 && south == 0, "\(id) room \(room.chamber): tip \(north), base \(south)")
                let lifted: SIMD3<Double> = VaultClueSet.beaconCentre(room)
                #expect(lifted.x == room.x && lifted.z == room.z, "\(id) room \(room.chamber): beacon x and z")
                #expect(abs(lifted.y - (room.top + 0.40 * r)) < 1e-12, "\(id) room \(room.chamber): beacon height")
            }

            let snapshot: VaultSceneSnapshot = try ColorVaultsSceneCompiler.compile(level, setting: level.startSetting,
                                                                                    tier: 0)
            let coded: (parts: [VaultScenePart], reason: String?) = VaultPartCodes.codedParts(snapshot, level: level)
            #expect(coded.reason == nil, "\(id): \(coded.reason ?? "")")
            for part in coded.parts where part.kind == .targets {
                for (slot, record) in snapshot.targets.enumerated() {
                    let room: VaultRoom = rooms[record.chamber]
                    let r: Double = room.radius
                    let corners: [Vec3] = Self.beaconCorners(part.mesh, slot: slot, below: room.top + 0.425 * r + 1e-9)
                    try #require(corners.count >= 6, "\(id) beacon \(slot): \(corners.count) corners")
                    var sum: Vec3 = Vec3(0, 0, 0)
                    var low: Double = Double.infinity
                    var high: Double = -Double.infinity
                    for corner in corners {
                        sum = sum + corner
                        low = min(low, corner.z)
                        high = max(high, corner.z)
                    }
                    let mean: Vec3 = sum * (1 / Double(corners.count))
                    let expected: SIMD3<Double> = VaultClueSet.beaconCentre(room)
                    let error: Double = max(abs(mean.x - expected.x), max(abs(mean.y - expected.y),
                                                                         abs(mean.z - expected.z)))
                    #expect(error < 1e-6 * r, "\(id) beacon \(slot): centre \(mean), expected \(expected)")
                    beacons += 1
                    if (3...5).contains(record.target) {
                        triangles += 1
                        #expect(expected.z - low > 1.5 * (high - expected.z), "\(id) beacon \(slot) points to −z")
                    }
                }
            }
        }
        #expect(beacons > 0 && triangles > 0, "\(beacons) beacons, \(triangles) triangles compared")
    }

    @Test func controlsCarryRoomHints() throws {
        let entries: [VaultCurriculumEntry] = try ColorVaultsCurriculum.load().entries
        var hinted: Int = 0
        for id in Self.fixtureLevels {
            let level: Level = try Self.entry(id, in: entries).level
            let play: ColorVaultsPlay = ColorVaultsPlay(level: level)
            let facts: Facts = Facts(level, play.setting)
            let readout: VaultReadout = ColorVaultsField.readout(level, play.setting)
            let controls: [ObjectControl] = ColorVaultsInputMap.controls(level: level, play: play)
            let gates: Int = level.chamberCount - 1
            try #require(controls.count == 2 * gates + 1, "\(id): \(controls.count) controls")
            for (place, control) in controls.enumerated() {
                #expect(control.actions == ["Undo", "Redo", "Restart", "Check"], "\(id) \(place): actions")
                if place < gates {
                    let k: Int = place + 1
                    let value: String = ColorVaultsInputMap.gateValue(k, level: level, setting: play.setting)
                    #expect(control.id == 200 + k && control.kind == .adjustable, "\(id) gate \(k): id and kind")
                    #expect(control.label == "Gate \(k)" && control.value == value, "\(id) gate \(k): text")
                    #expect(control.hint == nil, "\(id) gate \(k): no hint")
                    continue
                }
                let c: Int = place - gates
                let label: String = c == 0 ? "Outer vault" : "Chamber \(c)"
                let value: String = ColorVaultsInputMap.roomValue(c, level: level, setting: play.setting)
                #expect(control.id == 100 + c && control.kind == .staticElement, "\(id) room \(c): id and kind")
                #expect(control.label == label && control.value == value, "\(id) room \(c): text")
                let expected: String? = Self.expectedHint(level, facts, c)
                #expect(control.hint == expected, "\(id) room \(c): hint \(control.hint ?? "nil")")
                #expect(control.hint == VaultGuideFeedback.roomHint(c, readout: readout), "\(id) room \(c): one source")
                if expected != nil { hinted += 1 }
            }
        }
        #expect(hinted > 0, "some room of the five starts wants something")
    }

    // MARK: T-R03G1607-023 — comfort (US5)

    static func comfort(settings: GuideSettings = .standard, flashing: Choice = .off,
                        motion: Choice = .off) -> GuideComfort {
        GuideComfort(settings: settings, shellReduceFlashing: flashing, shellReduceMotion: motion, system: .standard)
    }

    @Test func cuesMapAndFollowComfort() throws {
        #expect(VaultComfortMapping.refusalCue(.shakeGate) == .shake)
        #expect(VaultComfortMapping.refusalCue(.lockGate) == .lock)
        #expect(VaultComfortMapping.refusalCue(.flashBudget) == .flashBudget)
        #expect(VaultComfortMapping.refusalCue(.none) == .none)

        let lively: GuideComfort = Self.comfort()
        #expect(VaultComfortMapping.cue(.shakeGate, comfort: lively) == .shake(0.25))
        #expect(VaultComfortMapping.cue(.lockGate, comfort: lively) == .wobble(0.25), "a pinned gate wobbles")
        #expect(VaultComfortMapping.cue(.flashBudget, comfort: lively) == .pulse)
        #expect(VaultComfortMapping.cue(.none, comfort: lively) == .none)
        #expect(VaultComfortMapping.beat(30, comfort: lively) == 30)
        #expect(lively.cameraTransition == .glide(0.35))

        let still: GuideComfort = Self.comfort(motion: .on)
        for cue in [ActionRejected.Cue.shakeGate, ActionRejected.Cue.lockGate] {
            #expect(VaultComfortMapping.cue(cue, comfort: still) == .none, "\(cue) under Reduce Motion")
        }
        #expect(VaultComfortMapping.cue(.flashBudget, comfort: still) == .pulse)
        #expect(VaultComfortMapping.beat(30, comfort: still) == 0)
        #expect(still.cameraTransition == .cut)

        let calm: GuideComfort = Self.comfort(flashing: .on)
        #expect(VaultComfortMapping.cue(.flashBudget, comfort: calm) == .outlinedCounter(1.0))
        #expect(VaultComfortMapping.cue(.lockGate, comfort: calm) == .wobble(0.25))

        // P11: no setting and no system flag changes the play or the progress.
        let level: Level = try Self.entry("cv-001", in: try ColorVaultsCurriculum.load().entries).level
        let turn: ColorVaultsAction = .turn(gate: "g1", direction: 1, tick: 0)
        var reference: ColorVaultsPlay = ColorVaultsPlay(level: level)
        _ = reference.apply(turn)
        let fingerprint: String = reference.fingerprint
        #expect(fingerprint != ColorVaultsPlay(level: level).fingerprint, "the turn counts")
        let progress: VaultProgress = VaultProgress.fresh.recordSolve("cv-001", unaided: true)
        let bytes: [UInt8] = Array(progress.encoded())
        var combinations: Int = 0
        var changed: Int = 0
        for tutorial in [true, false] {
            for clues in Choice.allCases {
                for shell in Choice.allCases {
                    for mask in 0..<16 {
                        let settings: GuideSettings = GuideSettings(tutorial: tutorial, clues: clues)
                        let flags: GuideSystemFlags = GuideSystemFlags(
                            differentiateWithoutColor: mask & 1 != 0, reduceMotion: mask & 2 != 0,
                            reduceFlashing: mask & 4 != 0, colorVisionStandard: mask & 8 != 0)
                        let comfort: GuideComfort = GuideComfort(settings: settings, shellReduceFlashing: shell,
                                                                 shellReduceMotion: shell, system: flags)
                        var play: ColorVaultsPlay = ColorVaultsPlay(level: level)
                        _ = VaultComfortMapping.cue(.flashBudget, comfort: comfort)
                        _ = VaultComfortMapping.notice(comfort: comfort, fallbackActive: true)
                        _ = VaultTutorial.instruction(progress: VaultTutorial.restore(step: 0), levelID: level.id,
                                                      enabled: comfort.tutorial)
                        _ = VaultTutorial.ideaCard(levelID: "cv-021", progress: progress, enabled: comfort.tutorial)
                        _ = play.apply(turn)
                        combinations += 1
                        if play.fingerprint != fingerprint || Array(progress.encoded()) != bytes { changed += 1 }
                    }
                }
            }
        }
        #expect(combinations == 288 && changed == 0, "\(changed) of \(combinations) combinations changed something")
    }

    @Test func noticeOnlyUnderTheFallback() {
        let text: String = "Hue marks need the full renderer."
        #expect(VaultComfortMapping.fallbackNotice == text)
        for on in [false, true] {
            let settings: GuideSettings = GuideSettings(tutorial: true, clues: on ? .on : .off)
            let comfort: GuideComfort = Self.comfort(settings: settings)
            #expect(comfort.clues == on)
            for fallback in [false, true] {
                let expected: String? = on && fallback ? text : nil
                #expect(VaultComfortMapping.notice(cluesOn: on, fallbackActive: fallback) == expected,
                        "marks \(on), fallback \(fallback)")
                #expect(VaultComfortMapping.notice(comfort: comfort, fallbackActive: fallback) == expected,
                        "comfort: marks \(on), fallback \(fallback)")
            }
        }
    }

    /// The celebration at 60 Hz for 2 s through the flash limiter: the largest difference between measured and
    /// displayed mean, the largest factor step, the peak and the factor at the end.
    static func trace(reduced: Bool) -> (difference: Double, step: Double, peak: Double, end: Double) {
        var limiter: FlashLimiterModel = FlashLimiterModel(limitPerSecond: limit)
        var difference: Double = 0
        var step: Double = 0
        var peak: Double = 0
        var last: Double = GuideCelebration.glowFactor(t: 0, reduced: reduced)
        for i in 0...120 {
            let factor: Double = GuideCelebration.glowFactor(t: Double(i) * frame, reduced: reduced)
            let measured: Double = min(factor * mean, 1)
            let shown: Double = limiter.step(measured: measured, dt: frame).displayed
            difference = max(difference, abs(shown - measured))
            step = max(step, abs(factor - last))
            peak = max(peak, factor)
            last = factor
        }
        return (difference, step, peak, last)
    }

    @Test func reducedCelebrationIsNeverClipped() {
        let calm: (difference: Double, step: Double, peak: Double, end: Double) = Self.trace(reduced: true)
        #expect(GuideCelebration.glowFactor(t: 0, reduced: true) == 1)
        #expect(abs(GuideCelebration.glowFactor(t: 1, reduced: true) - 1.25) < 1e-12, "1.25 after one second")
        #expect(abs(calm.peak - 1.25) < 1e-12 && calm.difference <= 1e-9, "clipped by \(calm.difference)")
        #expect(calm.step <= 0.25 / 60 + 1e-12 && calm.step < Self.limit * Self.frame, "largest step \(calm.step)")

        let full: (difference: Double, step: Double, peak: Double, end: Double) = Self.trace(reduced: false)
        #expect(abs(GuideCelebration.glowFactor(t: 0.15, reduced: false) - 1.6) < 1e-12, "the pulse peaks at 1.6")
        #expect(abs(full.peak - 1.6) < 1e-9, "sampled peak \(full.peak)")
        #expect(abs(GuideCelebration.glowFactor(t: 0.6, reduced: false) - 1) < 1e-12 && full.end == 1)
        #expect(full.difference > 0.05, "the full pulse would be clipped: \(full.difference)")
        print("PROBE cv-flash-trace reduced=\(calm.difference) step=\(calm.step) full=\(full.difference)")
    }

    @Test func solvedPreviewIsLimited() throws {
        // The brightest floor at its middle, unsolved and solved: what a preview crossing the answer toggles.
        let look: VaultLook = try VaultLookTable.standard.look(tier: 0)
        let up: SIMD3<Double> = SIMD3<Double>(0, 1, 0)
        let viewer: SIMD3<Double> = Self.normalised(SIMD3<Double>(0.5, 0.4, 0.8))
        var means: [Double] = []
        for solved in [false, true] {
            let c: SIMD3<Double> = VaultShading.linear(class: .floorLit, normal: up, toViewer: viewer, look: look,
                                                       hue: 6, q: 0, solved: solved)
            means.append(min(Self.luminance(c), 1))
        }
        #expect(means[1] - means[0] > Self.limit * Self.frame, "the raw step breaks the limit: \(means)")
        var limiter: FlashLimiterModel = FlashLimiterModel(limitPerSecond: Self.limit)
        var last: Double = limiter.step(measured: means[0], dt: Self.frame).displayed
        var largest: Double = 0
        var window: [Double] = [last]
        for i in 1...120 {
            let shown: Double = limiter.step(measured: means[(i / 6) % 2], dt: Self.frame).displayed
            largest = max(largest, abs(shown - last))
            last = shown
            window.append(shown)
        }
        #expect(largest > 0 && largest <= Self.limit * Self.frame + 1e-12, "largest step \(largest)")
        var overSecond: Double = 0
        for i in 60..<window.count { overSecond = max(overSecond, abs(window[i] - window[i - 60])) }
        #expect(overSecond <= Self.limit + 1e-9, "moved \(overSecond) within a second")
    }
}
