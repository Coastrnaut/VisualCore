// HarmonicHelixPersistenceStillTests — feature R03-G01-08 T-R03G0108-017 (agent D) (SC-R03G0108-008; research D10;
// contracts/persistence.md). Real GL stills of saved, restored and watched states (iOS simulator only):
//   - restoredMidLevelEqualsTheSavedFrame: a fresh `HarmonicHelixExperienceCore` solves hh-001 … hh-060 with their
//     catalog witnesses (`level.open`, one `dial.turn` per witness move, `play.commit`), opens hh-061 and sets 2
//     dials (`dial.set`) without committing. The lit drawing (`HarmonicHelixLitDrawing`, tier 0, tick 0,
//     256 × 256 px) of the core's play is taken, the core is saved (`snapshotPayload`) and restored into a new core
//     (`restore(payload:seed:)`), and the lit drawing of the restored play is taken on a new host. The two stills
//     are equal byte for byte and the two saves are equal.
//   - watchingTheLastStepEqualsTheWitnessFrame: on the same kind of core, `watch.start [41]` and `watch.step` until
//     the watch position is (n, n); the lit drawing of the watched state equals byte for byte the lit drawing of
//     hh-041 compiled directly at its witness setting (`entry.target`).
// Each still prints `PROBE still <name> sha256=<hex>` of its PNG bytes and, when `VC_WRITE_STILLS` names a folder,
// is written there as persist-hh061-before.png, persist-hh061-after.png, persist-hh041-watch-last.png and
// persist-hh041-witness.png. Every host is destroyed with no leaked GPU object. No wall-clock assertion. Explicit
// types, plain loops.
// R03-G05-09 T-R03G0509-010 (agent M): the stills folder is the shared `RegressionFixtures.stillsFolder` (lift M8,
// VisualCoreTestSupport; an empty `VC_WRITE_STILLS` is no folder, as the publish guard already read it); every
// probe value and still hash is unchanged.
#if os(iOS)
import Foundation
import HarmonicHelixCore
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import HarmonicHelixExperience
@testable import HarmonicHelixScene

@Suite(.serialized) @MainActor struct HarmonicHelixPersistenceStillTests {
    /// The still edge in pixels.
    static let size: Int = 256
    /// The seed of every core (the game is seed-independent; the catalog is bundled).
    static let seed: UInt64 = 0
    /// The levels solved before the mid-level save: 1 … 60, so hh-061 (band 4) is open and hh-041 is kept.
    static let solvedBefore: Int = 60
    /// The mid-level level and the watched level.
    static let midLevelNumber: Int = 61
    static let watchedNumber: Int = 41
    /// The most `watch.step` actions tried (a kept solution holds at most 64 actions).
    static let maxWatchSteps: Int = 80

    /// A core and the next play tick to use.
    struct Driver {
        var core: HarmonicHelixExperienceCore
        var tick: Int = 1

        /// Applies `control` with `values` at the next tick and returns the result.
        mutating func act(_ control: String, _ values: [Double] = []) -> ActionResult {
            let result: ActionResult = core.apply(ExperienceAction(control: control, values: values, step: tick))
            tick += 1
            return result
        }
    }

    // MARK: - Helpers

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String, in curriculum: HelixCurriculum) throws -> HelixCurriculumEntry {
        for candidate in curriculum.entries where candidate.level.id == id {
            return candidate
        }
        Issue.record("no curriculum entry \(id)")
        throw HarmonicHelixSceneError.steps("missing level \(id)")
    }

    /// The catalog id of level `number` ("hh-001" … "hh-100").
    static func id(_ number: Int) -> String {
        let digits: String = String(number)
        return "hh-" + String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    /// A fresh core that solved levels 1 … `solvedBefore` with their witnesses (one turn per witness move).
    static func coreWithSolvedLevels(_ curriculum: HelixCurriculum) async throws -> Driver {
        let core: HarmonicHelixExperienceCore = try await HarmonicHelixExperienceCore.prepare(seed: seed)
        var driver: Driver = Driver(core: core)
        for number in 1...solvedBefore {
            let entry: HelixCurriculumEntry = try Self.entry(id(number), in: curriculum)
            let opened: ActionResult = driver.act("level.open", [Double(number)])
            #expect(opened.isAccepted, "open \(entry.level.id): \(opened.code)")
            for move in entry.turns {
                let turned: ActionResult = driver.act("dial.turn", [Double(move.dial), Double(move.delta)])
                #expect(turned.isAccepted, "\(entry.level.id) turn \(move.dial) \(move.delta): \(turned.code)")
            }
            let committed: ActionResult = driver.act("play.commit")
            #expect(committed.isAccepted, "commit \(entry.level.id): \(committed.code)")
            #expect(driver.core.save.play.status == .solved, "\(entry.level.id): \(driver.core.save.play.status)")
        }
        #expect(driver.core.save.progress.solved.count == solvedBefore)
        return driver
    }

    /// The lit drawing of `level` at `steps`, tick 0, tier 0, on a new host that is destroyed afterwards.
    static func litStill(_ level: HarmonicHelixLevel, steps: [Int], label: String) throws -> StillImage {
        let snapshot: HelixSceneSnapshot = try HarmonicHelixSceneCompiler.compile(level, steps: steps, spinTick: 0,
                                                                                tier: 0)
        let look: HelixLook = try HelixLookTable.standard.look(tier: 0)
        let camera: OrbitCamera = HelixSceneFraming.camera(snapshot)
        let drawing: HarmonicHelixLitDrawing = HarmonicHelixLitDrawing(snapshot: snapshot, look: look, camera: camera)
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(drawing.fallbackReason == nil, "\(label): \(drawing.fallbackReason ?? "")")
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

    // MARK: - T-R03G0108-017 (SC-008)

    @Test func restoredMidLevelEqualsTheSavedFrame() async throws {
        let curriculum: HelixCurriculum = try HelixCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let entry: HelixCurriculumEntry = try Self.entry(Self.id(Self.midLevelNumber), in: curriculum)
        var driver: Driver = try await Self.coreWithSolvedLevels(curriculum)

        let opened: ActionResult = driver.act("level.open", [Double(Self.midLevelNumber)])
        #expect(opened.isAccepted, "open \(entry.level.id): \(opened.code)")
        #expect(entry.level.dials.count >= 2, "\(entry.level.id) has fewer than 2 dials")
        for dial in 0..<min(2, entry.level.dials.count) {
            let step: Int = (entry.level.dials[dial].start + 1) % entry.level.dials[dial].steps
            let set: ActionResult = driver.act("dial.set", [Double(dial), Double(step)])
            #expect(set.isAccepted, "set \(dial) \(step): \(set.code)")
        }
        let before: HelixSave = driver.core.save
        #expect(before.level == entry.level.id)
        #expect(before.play.status == .playing)
        #expect(before.play.movesSpent == min(2, entry.level.dials.count))

        let beforeStill: StillImage = try Self.litStill(entry.level, steps: before.play.steps, label: "before")
        let payload: Data = try driver.core.snapshotPayload()
        let restored: HarmonicHelixExperienceCore = try HarmonicHelixExperienceCore.restore(payload: payload,
                                                                                            seed: Self.seed)
        let after: HelixSave = restored.save
        #expect(after == before, "the restored save differs")
        let afterStill: StillImage = try Self.litStill(entry.level, steps: after.play.steps, label: "after")

        let differing: Int = Self.differingBytes(beforeStill, afterStill)
        print("PROBE persist-still hh-061 differing=\(differing)")
        #expect(differing == 0, "hh-061: \(differing) bytes differ after restore")
        try Self.publish(beforeStill, name: "persist-hh061-before", folder: folder)
        try Self.publish(afterStill, name: "persist-hh061-after", folder: folder)
    }

    @Test func watchingTheLastStepEqualsTheWitnessFrame() async throws {
        let curriculum: HelixCurriculum = try HelixCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let entry: HelixCurriculumEntry = try Self.entry(Self.id(Self.watchedNumber), in: curriculum)
        var driver: Driver = try await Self.coreWithSolvedLevels(curriculum)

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
            #expect(stepped.code == "action.rule.r03-g01.watch-end", "watch.step after \(steps) steps: \(stepped.code)")
            ended = true
            break
        }
        #expect(ended, "watching did not end within \(Self.maxWatchSteps) steps")
        let last: (step: Int, count: Int)? = driver.core.watchPosition
        #expect(last != nil && last?.step == last?.count, "watching stopped at \(String(describing: last))")
        guard let watched = driver.core.watchState?.play.state else {
            Issue.record("no watched state")
            return
        }
        #expect(watched.status == .solved, "the watched last step is \(watched.status)")
        #expect(watched.steps == entry.target, "the watched steps \(watched.steps) are not \(entry.target)")
        print("PROBE persist-watch hh-041 steps=\(steps) count=\(first.count)")

        let watchStill: StillImage = try Self.litStill(entry.level, steps: watched.steps, label: "watch-last")
        let witnessStill: StillImage = try Self.litStill(entry.level, steps: entry.target, label: "witness")
        let differing: Int = Self.differingBytes(watchStill, witnessStill)
        print("PROBE persist-still hh-041 differing=\(differing)")
        #expect(differing == 0, "hh-041: \(differing) bytes differ between the watched and the witness frame")
        try Self.publish(watchStill, name: "persist-hh041-watch-last", folder: folder)
        try Self.publish(witnessStill, name: "persist-hh041-witness", folder: folder)

        let stopped: ActionResult = driver.act("watch.stop")
        #expect(stopped.isAccepted, "watch.stop: \(stopped.code)")
        #expect(driver.core.watchPosition == nil, "the watch position survived watch.stop")
    }
}
#endif
