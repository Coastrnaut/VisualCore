// HarmonicArchipelagoPersistenceStillTests — feature R03-G04-08 T-R03G0408-022 (agent I) (SC-R03G0408-008; research
// D9; plan "Pre-mortem: Wave mathematics visual complexity"; contracts/persistence.md). Real GL stills of saved,
// restored and watched states (iOS simulator only):
//   - restoredMidLevelEqualsTheSavedFrame: a fresh `HarmonicArchipelagoExperienceCore` solves ha-001 … ha-080 with
//     their catalog witnesses (`level.open`, `HarmonicArchipelagoReplay.tuneActions` sent as `island.tuneMode` /
//     `island.tunePhase` and `play.commit`), opens ha-081 and sends its first two witness tunes without committing.
//     The lit drawing of the play's settings is taken; the save is encoded, decoded and restored into a fresh play
//     (`HarmonicArchipelagoPlay(level:restoring:)`) and into a fresh core (`restore(payload:seed:)`). The play
//     fingerprints and the saves are compared first (pre-mortem), then the lit drawing of the restored play's
//     settings is taken on a new host. The two stills are equal byte for byte.
//   - watchingTheLastStepEqualsTheWitnessFrame: a fresh core solves ha-001 … ha-041 with their witnesses (the solving
//     commit of ha-041 keeps its solution); the lit drawing of the solved play is taken; then `watch.start [41]` and
//     `watch.step` until the core refuses with the watch-end rule code; the lit drawing of the watched play's
//     settings equals byte for byte the solved witness frame.
// Every frame: `HarmonicArchipelagoLitDrawing`, tier 0, the framing camera (`HarmonicArchipelagoSceneCompiler.camera`
// of the tick-0 snapshot), membrane tick 0 (beat 0), no selection, clues off, 256 × 256 px, drawn from the play's
// settings only. Each still prints `PROBE still <name> sha256=<hex>` of its PNG bytes and, when `VC_WRITE_STILLS`
// names a folder (the runner passes `TEST_RUNNER_VC_WRITE_STILLS`), is written there as persist-ha081-before.png,
// persist-ha081-after.png, persist-ha041-witness.png and persist-ha041-watch-last.png. Every host is destroyed with
// no leaked GPU object. No wall-clock assertion. Explicit types, plain loops.
// R03-G05-09 T-R03G0509-007 (agent J): on the shared lift M8: the `VC_WRITE_STILLS` folder is read through
// `RegressionFixtures.stillsFolder` (VisualCoreTestSupport; unset or empty is none); the runner's
// `TEST_RUNNER_VC_WRITE_STILLS` fallback stays. Every probe line and still name is unchanged.
#if os(iOS)
import Foundation
import HarmonicArchipelagoCore
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import HarmonicArchipelagoExperience
@testable import HarmonicArchipelagoScene

@Suite(.serialized) @MainActor struct HarmonicArchipelagoPersistenceStillTests {
    /// The still edge in pixels.
    static let size: Int = 256
    /// The seed of every core (the game is seed-independent; the catalog is bundled).
    static let seed: UInt64 = 0
    /// The quality tier of every still (fixed; the richest look).
    static let tier: Int = 0
    /// The membrane tick of every still (beat 0 draws tick 0).
    static let tick: Int = 0
    /// The mid-level level (band 5); levels 1 … 80 are solved before it.
    static let midLevelNumber: Int = 81
    /// The witness tunes sent to the mid-level play before saving.
    static let midLevelTunes: Int = 2
    /// The watched level (its solution is kept by solving ha-001 … ha-041 in order).
    static let watchedNumber: Int = 41
    /// The most `watch.step` actions tried (a kept solution holds at most a level's budget of tunes and a commit).
    static let maxWatchSteps: Int = 80
    /// The refusal code of `watch.step` past the end of the kept solution.
    static let watchEndCode: String = "action.rule." + PuzzleRuleCode<ArchipelagoCodes>.watchEnd

    /// A core and the next play tick to use.
    struct Driver {
        var core: HarmonicArchipelagoExperienceCore
        var tick: Int = 1

        /// Applies `control` with `values` at the next tick and returns the result.
        mutating func act(_ control: String, _ values: [Double] = []) -> ActionResult {
            let result: ActionResult = core.apply(ExperienceAction(control: control, values: values, step: tick))
            tick += 1
            return result
        }

        /// Sends witness action `action` as its control (`island.tuneMode`, `island.tunePhase` or `play.commit`; the
        /// ticks are the driver's).
        mutating func send(_ action: HarmonicArchipelagoAction) -> ActionResult {
            switch action {
            case .tuneMode(let island, let by, _):
                return act("island.tuneMode", [Double(island), Double(by)])
            case .tunePhase(let island, let by, _):
                return act("island.tunePhase", [Double(island), Double(by)])
            case .commit:
                return act("play.commit")
            default:
                Issue.record("unexpected witness action \(action)")
                return act("play.commit")
            }
        }
    }

    // MARK: - Helpers

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String, in curriculum: ArchipelagoCurriculum) throws -> ArchipelagoCurriculumEntry {
        for candidate in curriculum.entries where candidate.level.id == id {
            return candidate
        }
        Issue.record("no curriculum entry \(id)")
        throw HarmonicArchipelagoSceneError.settings("missing level \(id)")
    }

    /// The catalog id of level `number` ("ha-001" … "ha-100").
    static func id(_ number: Int) -> String {
        let digits: String = String(number)
        return "ha-" + String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    /// The committed witness actions of `entry` (research D9): its catalog tunes, then commit.
    static func witnessActions(_ entry: ArchipelagoCurriculumEntry) -> [HarmonicArchipelagoAction] {
        let witness: ArchipelagoWitness = ArchipelagoWitness(target: entry.target, tunes: entry.tunes,
                                                             fewestMoves: entry.fewestMoves,
                                                             solvingSettings: entry.solvingSettings, work: 1,
                                                             contrast: entry.contrast, certificate: nil)
        return HarmonicArchipelagoReplay.tuneActions(for: witness)
    }

    /// A fresh core that solved levels 1 … `last` in order with their witnesses.
    static func coreWithSolvedLevels(through last: Int, _ curriculum: ArchipelagoCurriculum) async throws -> Driver {
        let core: HarmonicArchipelagoExperienceCore = try await HarmonicArchipelagoExperienceCore.prepare(seed: seed)
        var driver: Driver = Driver(core: core)
        for number in 1...last {
            let entry: ArchipelagoCurriculumEntry = try Self.entry(id(number), in: curriculum)
            let opened: ActionResult = driver.act("level.open", [Double(number)])
            #expect(opened.isAccepted, "open \(entry.level.id): \(opened.code)")
            for action in witnessActions(entry) {
                let sent: ActionResult = driver.send(action)
                #expect(sent.isAccepted, "\(entry.level.id) \(action): \(sent.code)")
            }
            #expect(driver.core.save.play.status == .solved, "\(entry.level.id): \(driver.core.save.play.status)")
        }
        #expect(driver.core.save.progress.solved.count == last)
        return driver
    }

    /// The state of the watched play, or nil in play mode. The one place this test reads the watching copy
    /// (contract `ArchipelagoWatching` = `PuzzleWatching<HarmonicArchipelagoAction, HarmonicArchipelagoPlay>`).
    static func watchedState(_ core: HarmonicArchipelagoExperienceCore) -> HarmonicArchipelagoState? {
        core.watchState?.play.state
    }

    /// The lit drawing of `level` at `settings` (tier `tier`, beat 0 so membrane tick 0, the framing camera of the
    /// tick-0 snapshot, no selection, clues off) on a new host that is destroyed afterwards.
    static func litStill(_ level: HarmonicArchipelagoLevel, settings: ArchipelagoSettings,
                         label: String) throws -> StillImage {
        let snapshot: ArchipelagoSceneSnapshot = try HarmonicArchipelagoSceneCompiler.compile(level,
                                                                                              settings: settings,
                                                                                              tick: tick, tier: tier)
        let look: ArchipelagoLook = try ArchipelagoLookTable.standard.look(tier: tier)
        let drawing: HarmonicArchipelagoLitDrawing = HarmonicArchipelagoLitDrawing(level: level, settings: settings,
                                                                                   look: look, reduceFlashing: false)
        drawing.camera = HarmonicArchipelagoSceneCompiler.camera(snapshot)
        drawing.setBeat(0)
        drawing.setSelection(nil, gain: 0)
        drawing.setClues(level: level, on: false)
        #expect(drawing.tick == tick, "\(label): membrane tick \(drawing.tick)")
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(drawing.sceneReason == nil, "\(label): \(drawing.sceneReason ?? "")")
        #expect(drawing.fallbackReason == nil, "\(label): \(drawing.fallbackReason ?? "")")
        #expect(drawing.interferenceReason == nil, "\(label): \(drawing.interferenceReason ?? "")")
        #expect(host.lastError == nil, "\(label): \(String(describing: host.lastError))")
        host.destroy()
        #expect(host.resources.stats.leaked == 0, "\(label): leaked GPU objects")
        #expect(image.width == size && image.height == size, "\(label)")
        return image
    }

    /// The folder stills are written to, nil when none is named.
    static var stillsFolder: String? {
        if let folder = RegressionFixtures.stillsFolder { return folder }
        let environment: [String: String] = ProcessInfo.processInfo.environment
        if let folder = environment["TEST_RUNNER_VC_WRITE_STILLS"], !folder.isEmpty { return folder }
        return nil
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

    // MARK: - T-R03G0408-022 (SC-008)

    @Test func restoredMidLevelEqualsTheSavedFrame() async throws {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let folder: String? = Self.stillsFolder
        let entry: ArchipelagoCurriculumEntry = try Self.entry(Self.id(Self.midLevelNumber), in: curriculum)
        var driver: Driver = try await Self.coreWithSolvedLevels(through: Self.midLevelNumber - 1, curriculum)

        let opened: ActionResult = driver.act("level.open", [Double(Self.midLevelNumber)])
        #expect(opened.isAccepted, "open \(entry.level.id): \(opened.code)")
        let actions: [HarmonicArchipelagoAction] = Self.witnessActions(entry)
        #expect(actions.count > Self.midLevelTunes + 1, "\(entry.level.id) has too few witness tunes")
        for index in 0..<min(Self.midLevelTunes, actions.count - 1) {
            let sent: ActionResult = driver.send(actions[index])
            #expect(sent.isAccepted, "\(entry.level.id) \(actions[index]): \(sent.code)")
        }
        let before: HarmonicArchipelagoSave = driver.core.save
        #expect(before.level == entry.level.id)
        #expect(before.play.status == .playing, "\(entry.level.id): \(before.play.status)")
        #expect(before.play.movesSpent == Self.midLevelTunes, "\(entry.level.id): \(before.play.movesSpent) moves")
        #expect(before.play == driver.core.playState, "the save's play is not the core's play state")
        let beforeStill: StillImage = try Self.litStill(entry.level, settings: before.play.settings, label: "before")

        let decoded: HarmonicArchipelagoSave = try HarmonicArchipelagoSave.decode(before.encoded(),
                                                                                  catalog: curriculum)
        guard let play = HarmonicArchipelagoPlay(level: entry.level, restoring: decoded.play) else {
            Issue.record("\(entry.level.id): the saved play does not restore")
            return
        }
        let payload: Data = try driver.core.snapshotPayload()
        let restored: HarmonicArchipelagoExperienceCore = try HarmonicArchipelagoExperienceCore.restore(
            payload: payload, seed: Self.seed)
        // Pre-mortem: the fingerprints first, so a pixel difference points at the renderer, not the save.
        #expect(play.state.fingerprint == before.play.fingerprint, "the restored play fingerprint differs")
        #expect(restored.save.play.fingerprint == before.play.fingerprint, "the restored core's play differs")
        #expect(restored.playState.fingerprint == before.play.fingerprint, "the restored core's play state differs")
        #expect(play.state.settings == before.play.settings, "the restored modes or steps differ")
        #expect(decoded == before, "the decoded save differs")
        #expect(restored.save == before, "the restored core's save differs")
        let afterStill: StillImage = try Self.litStill(entry.level, settings: play.state.settings, label: "after")

        let differing: Int = Self.differingBytes(beforeStill, afterStill)
        print("PROBE persist-still ha-081 differing=\(differing)")
        #expect(differing == 0, "ha-081: \(differing) bytes differ after restore")
        try Self.publish(beforeStill, name: "persist-ha081-before", folder: folder)
        try Self.publish(afterStill, name: "persist-ha081-after", folder: folder)
    }

    @Test func watchingTheLastStepEqualsTheWitnessFrame() async throws {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let folder: String? = Self.stillsFolder
        let entry: ArchipelagoCurriculumEntry = try Self.entry(Self.id(Self.watchedNumber), in: curriculum)
        var driver: Driver = try await Self.coreWithSolvedLevels(through: Self.watchedNumber, curriculum)

        let solved: HarmonicArchipelagoSave = driver.core.save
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
        print("PROBE persist-watch ha-041 steps=\(steps) count=\(first.count) text=\(driver.core.watchText ?? "")")

        let watchStill: StillImage = try Self.litStill(entry.level, settings: watched.settings, label: "watch-last")
        let differing: Int = Self.differingBytes(watchStill, witnessStill)
        print("PROBE persist-still ha-041 differing=\(differing)")
        #expect(differing == 0, "ha-041: \(differing) bytes differ between the watched and the witness frame")
        try Self.publish(witnessStill, name: "persist-ha041-witness", folder: folder)
        try Self.publish(watchStill, name: "persist-ha041-watch-last", folder: folder)

        let stopped: ActionResult = driver.act("watch.stop")
        #expect(stopped.isAccepted, "watch.stop: \(stopped.code)")
        #expect(driver.core.watchPosition == nil, "the watch position survived watch.stop")
    }
}
#endif
