// RippleClockworkPersistenceStillTests — feature R03-G02-08 T-R03G0208-024 (agent J) (SC-R03G0208-008; research D10;
// plan "Pre-mortem" and "Context lifecycle"; contracts/persistence.md). Real GL stills of saved, restored and watched
// states (iOS simulator only):
//   - restoredMidLevelEqualsTheSavedFrame: a fresh `RippleClockworkExperienceCore` solves rc-001 … rc-080 with their
//     catalog witnesses (`level.open`, one `dial.turn` or `selector.shift` per witness move, `play.commit`), opens
//     rc-081 and applies the first two moves of its witness without committing. The lit drawing
//     (`RippleClockworkLitDrawing` with its ripple sheet, tier 0, tick 0, the authored framing camera, no highlight,
//     256 × 256 px) of the play's settings is taken, the core is saved (`snapshotPayload`) and restored into a new
//     core (`restore(payload:seed:)`); the play fingerprints and the saves are equal first, then the lit drawing of
//     the restored play's settings is taken on a new host. The two stills are equal byte for byte.
//   - watchingTheLastStepEqualsTheWitnessFrame: a fresh core solves rc-001 … rc-041 with their witnesses (the
//     solving commit of rc-041 keeps its solution); the lit drawing of the solved play is taken; then
//     `watch.start [41]` and `watch.step` until the core refuses with the watch-end rule code; the lit drawing of the
//     watched play's state equals byte for byte the solved witness frame.
// Both frames of a pair are drawn from the play's settings only (pre-mortem: no presentation state). Each still
// prints `PROBE still <name> sha256=<hex>` of its PNG bytes and, when `VC_WRITE_STILLS` names a folder, is written
// there as persistence-rc081-before.png, persistence-rc081-after.png, persistence-rc041-witness.png and
// persistence-rc041-watch-last.png. Every host is destroyed with no leaked GPU object. No wall-clock assertion.
// Explicit types, plain loops.
// R03-G05-09 T-R03G0509-009 (agent L): the stills folder is the shared `RegressionFixtures.stillsFolder`
// (VisualCoreTestSupport, lift M8) in place of a hand read of `VC_WRITE_STILLS`; an empty value still writes nothing.
#if os(iOS)
import Foundation
import RippleClockworkCore
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import RippleClockworkExperience
@testable import RippleClockworkScene

@Suite(.serialized) @MainActor struct RippleClockworkPersistenceStillTests {
    /// The still edge in pixels.
    static let size: Int = 256
    /// The seed of every core (the game is seed-independent; the catalog is bundled).
    static let seed: UInt64 = 0
    /// The quality tier of every still (fixed; the richest look).
    static let tier: Int = 0
    /// The mid-level level (band 5) and the levels solved before it (1 … 80, so rc-081 is open).
    static let midLevelNumber: Int = 81
    /// The witness moves applied to the mid-level play before saving.
    static let midLevelMoves: Int = 2
    /// The watched level (its solution is kept by solving rc-001 … rc-041 in order).
    static let watchedNumber: Int = 41
    /// The most `watch.step` actions tried (a kept solution holds at most 64 actions).
    static let maxWatchSteps: Int = 80
    /// The refusal code of `watch.step` past the end of the kept solution.
    static let watchEndCode: String = "action.rule." + PuzzleRuleCode<ClockCodes>.watchEnd

    /// A core and the next play tick to use.
    struct Driver {
        var core: RippleClockworkExperienceCore
        var tick: Int = 1

        /// Applies `control` with `values` at the next tick and returns the result.
        mutating func act(_ control: String, _ values: [Double] = []) -> ActionResult {
            let result: ActionResult = core.apply(ExperienceAction(control: control, values: values, step: tick))
            tick += 1
            return result
        }

        /// Applies witness move `move` of `level`: a dial turn for a control below the dial count, else a selector
        /// shift (the curriculum's control order, `RippleClockworkReplay`).
        mutating func move(_ move: ClockMove, in level: RippleClockworkLevel) -> ActionResult {
            let dials: Int = level.dials.count
            if move.control < dials {
                return act("dial.turn", [Double(move.control), Double(move.delta)])
            }
            return act("selector.shift", [Double(move.control - dials), Double(move.delta)])
        }
    }

    // MARK: - Helpers

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String, in curriculum: ClockCurriculum) throws -> ClockCurriculumEntry {
        for candidate in curriculum.entries where candidate.level.id == id {
            return candidate
        }
        Issue.record("no curriculum entry \(id)")
        throw RippleClockworkSceneError.settings("missing level \(id)")
    }

    /// The catalog id of level `number` ("rc-001" … "rc-100").
    static func id(_ number: Int) -> String {
        let digits: String = String(number)
        return "rc-" + String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    /// A fresh core that solved levels 1 … `last` in order with their witnesses (one action per witness move).
    static func coreWithSolvedLevels(through last: Int, _ curriculum: ClockCurriculum) async throws -> Driver {
        let core: RippleClockworkExperienceCore = try await RippleClockworkExperienceCore.prepare(seed: seed)
        var driver: Driver = Driver(core: core)
        for number in 1...last {
            let entry: ClockCurriculumEntry = try Self.entry(id(number), in: curriculum)
            let opened: ActionResult = driver.act("level.open", [Double(number)])
            #expect(opened.isAccepted, "open \(entry.level.id): \(opened.code)")
            for move in entry.moves {
                let moved: ActionResult = driver.move(move, in: entry.level)
                #expect(moved.isAccepted, "\(entry.level.id) move \(move.control) \(move.delta): \(moved.code)")
            }
            let committed: ActionResult = driver.act("play.commit")
            #expect(committed.isAccepted, "commit \(entry.level.id): \(committed.code)")
            #expect(driver.core.save.play.status == .solved, "\(entry.level.id): \(driver.core.save.play.status)")
        }
        #expect(driver.core.save.progress.solved.count == last)
        return driver
    }

    /// The state of the watched play, or nil in play mode. The one place this test reads the watching copy
    /// (data model: `watching: (SolutionWatch, play)?`).
    static func watchedState(_ core: RippleClockworkExperienceCore) -> RippleClockworkState? {
        core.watchState?.play.state
    }

    /// The lit drawing of `level` at `settings` (tier `tier`, tick 0, the framing camera, no highlight, no clue, no
    /// celebration) on a new host that is destroyed afterwards.
    static func litStill(_ level: RippleClockworkLevel, settings: ClockSettings, label: String) throws -> StillImage {
        let snapshot: ClockSceneSnapshot = try RippleClockworkSceneCompiler.compile(level, settings: settings, tick: 0,
                                                                                  tier: tier)
        let look: ClockLook = try ClockLookTable.standard.tier(tier)
        let sheet: ClockRippleSheet = try ClockRippleSheet.build(level: level, settings: settings, tick: snapshot.tick,
                                                                 look: look, snapshot: snapshot)
        let drawing: RippleClockworkLitDrawing = RippleClockworkLitDrawing(snapshot: snapshot, sheet: sheet,
                                                                           look: look, reduceFlashing: false)
        drawing.camera = ClockSceneFraming.camera(snapshot)
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(drawing.fallbackReason == nil, "\(label): \(drawing.fallbackReason ?? "")")
        #expect(drawing.sheetReason == nil, "\(label): \(drawing.sheetReason ?? "")")
        #expect(host.lastError == nil, "\(label): \(String(describing: host.lastError))")
        host.destroy()
        #expect(host.resources.stats.leaked == 0, "\(label): leaked GPU objects")
        #expect(image.width == size && image.height == size, "\(label)")
        return image
    }

    /// The PNG of `image`, its probe line and, when `folder` is set, the file <name>.png there.
    static func publish(_ image: StillImage, name: String, folder: String?) throws {
        let png: Data = try StillImageEncoder.pngData(image)
        print("PROBE still \(name) sha256=\(StableHash.sha256Hex([UInt8](png)))")
        guard let folder, !folder.isEmpty else { return }
        let directory: URL = URL(fileURLWithPath: folder, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try png.write(to: directory.appendingPathComponent("\(name).png"))
    }

    /// The number of bytes in which `a` and `b` differ (all bytes when the sizes differ).
    static func differingBytes(_ a: StillImage, _ b: StillImage) -> Int {
        guard a.width == b.width, a.height == b.height, a.rgba.count == b.rgba.count else {
            return max(a.rgba.count, b.rgba.count)
        }
        var count: Int = 0
        for i in 0..<a.rgba.count where a.rgba[i] != b.rgba[i] { count += 1 }
        return count
    }

    // MARK: - T-R03G0208-024 (SC-008)

    @Test func restoredMidLevelEqualsTheSavedFrame() async throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let entry: ClockCurriculumEntry = try Self.entry(Self.id(Self.midLevelNumber), in: curriculum)
        var driver: Driver = try await Self.coreWithSolvedLevels(through: Self.midLevelNumber - 1, curriculum)

        let opened: ActionResult = driver.act("level.open", [Double(Self.midLevelNumber)])
        #expect(opened.isAccepted, "open \(entry.level.id): \(opened.code)")
        #expect(entry.moves.count > Self.midLevelMoves, "\(entry.level.id) has too few witness moves")
        for index in 0..<min(Self.midLevelMoves, entry.moves.count) {
            let move: ClockMove = entry.moves[index]
            let moved: ActionResult = driver.move(move, in: entry.level)
            #expect(moved.isAccepted, "\(entry.level.id) move \(move.control) \(move.delta): \(moved.code)")
        }
        let before: RippleClockworkSave = driver.core.save
        #expect(before.level == entry.level.id)
        #expect(before.play.status == .playing)
        #expect(before.play.movesSpent == min(Self.midLevelMoves, entry.moves.count))

        let beforeStill: StillImage = try Self.litStill(entry.level, settings: before.play.settings, label: "before")
        let payload: Data = try driver.core.snapshotPayload()
        let restored: RippleClockworkExperienceCore = try RippleClockworkExperienceCore.restore(payload: payload,
                                                                                                seed: Self.seed)
        let after: RippleClockworkSave = restored.save
        // Pre-mortem: the fingerprints first, so a pixel difference points at the renderer, not the save.
        #expect(after.play.fingerprint == before.play.fingerprint, "the restored play fingerprint differs")
        #expect(after.play.settings == before.play.settings, "the restored settings differ")
        #expect(after == before, "the restored save differs")
        let afterStill: StillImage = try Self.litStill(entry.level, settings: after.play.settings, label: "after")

        let differing: Int = Self.differingBytes(beforeStill, afterStill)
        print("PROBE persist-still rc-081 differing=\(differing)")
        #expect(differing == 0, "rc-081: \(differing) bytes differ after restore")
        try Self.publish(beforeStill, name: "persistence-rc081-before", folder: folder)
        try Self.publish(afterStill, name: "persistence-rc081-after", folder: folder)
    }

    @Test func watchingTheLastStepEqualsTheWitnessFrame() async throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let entry: ClockCurriculumEntry = try Self.entry(Self.id(Self.watchedNumber), in: curriculum)
        var driver: Driver = try await Self.coreWithSolvedLevels(through: Self.watchedNumber, curriculum)

        let solved: RippleClockworkSave = driver.core.save
        #expect(solved.level == entry.level.id)
        #expect(solved.play.status == .solved, "\(entry.level.id): \(solved.play.status)")
        #expect(solved.play.settings == entry.target, "the solved settings are not the witness target")
        var keptHere: Bool = false
        for kept in solved.kept where kept.level == entry.level.id { keptHere = true }
        #expect(keptHere, "the solving commit kept no solution of \(entry.level.id)")
        let witnessStill: StillImage = try Self.litStill(entry.level, settings: solved.play.settings,
                                                          label: "witness")

        let started: ActionResult = driver.act("watch.start", [Double(Self.watchedNumber)])
        #expect(started.isAccepted, "watch.start \(entry.level.id): \(started.code)")
        guard let first = driver.core.watchPosition else {
            Issue.record("no watch position after watch.start")
            return
        }
        #expect(first.count > 0, "the kept solution of \(entry.level.id) is empty")
        // Step until the core refuses with the watch-end code; every earlier step must be accepted.
        var steps: Int = 0
        var ended: Bool = false
        while steps < Self.maxWatchSteps {
            let stepped: ActionResult = driver.act("watch.step")
            if stepped.isAccepted {
                steps += 1
                continue
            }
            #expect(stepped.code == Self.watchEndCode, "watch.step after \(steps) steps: \(stepped.code)")
            ended = true
            break
        }
        #expect(ended, "watching did not end within \(Self.maxWatchSteps) steps")
        let last: (step: Int, count: Int)? = driver.core.watchPosition
        #expect(last != nil && last?.step == last?.count, "watching stopped at \(String(describing: last))")
        guard let watched = Self.watchedState(driver.core) else {
            Issue.record("no watched state")
            return
        }
        #expect(watched.status == .solved, "the watched last step is \(watched.status)")
        #expect(watched.settings == entry.target, "the watched settings \(watched.settings) are not the target")
        #expect(watched.fingerprint == solved.play.fingerprint, "the watched fingerprint is not the solved one")
        print("PROBE persist-watch rc-041 steps=\(steps) count=\(first.count) text=\(driver.core.watchText ?? "")")

        let watchStill: StillImage = try Self.litStill(entry.level, settings: watched.settings, label: "watch-last")
        let differing: Int = Self.differingBytes(watchStill, witnessStill)
        print("PROBE persist-still rc-041 differing=\(differing)")
        #expect(differing == 0, "rc-041: \(differing) bytes differ between the watched and the witness frame")
        try Self.publish(witnessStill, name: "persistence-rc041-witness", folder: folder)
        try Self.publish(watchStill, name: "persistence-rc041-watch-last", folder: folder)

        let stopped: ActionResult = driver.act("watch.stop")
        #expect(stopped.isAccepted, "watch.stop: \(stopped.code)")
        #expect(driver.core.watchPosition == nil, "the watch position survived watch.stop")
    }
}
#endif
