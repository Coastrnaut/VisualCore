// GradientLocksmithPersistenceStillTests — feature R03-G06-08 T-R03G0608-022 (agent I) (SC-R03G0608-008; research
// D10; contracts/persistence.md). Real GL stills of saved, restored and watched states (iOS simulator only):
//   - restoredMidLevelEqualsTheSavedFrame: a fresh `GradientLocksmithExperienceCore` solves gl-001 … gl-080 with
//     their catalog witnesses (`level.open`, each witness turn sent as `lock.turn [wheel, direction]`, then
//     `play.commit`), opens gl-081 and sends its first three witness turns without committing. The lit drawing of the
//     play's offsets is taken; the save is encoded, decoded (`GradientLocksmithSave.decode`) and restored into a fresh
//     play (`GradientLocksmithPlay(level:restoring:)`) and into a fresh core (`restore(payload:seed:)`). The play
//     fingerprints and the saves are compared first (a moved or swapped offset shows here, not as a pixel
//     difference), then the lit drawing of the restored core's offsets is taken on a new host. The two stills are
//     equal byte for byte.
//   - watchingTheLastStepEqualsTheWitnessFrame: a fresh core solves gl-001 … gl-041 with their witnesses (the solving
//     commit of gl-041 keeps its solution, a `LockKeptSolution`). The witness frame is drawn directly: the witness is
//     played on a plain `GradientLocksmithPlay` of the level (no core), then committed; its solved offsets must equal
//     the core's solved offsets and the catalog target. Then `watch.start [41]` and `watch.step` until the core
//     refuses with the watch-end rule code; the lit drawing of the watched play's offsets (`LockWatching`) equals byte
//     for byte the witness frame.
// Every frame: `GradientLocksmithLitDrawing` alone (no glow graph), the highest tier (tier 0, the richest look), the
// authored first view of a 390 × 844 portrait view (`GradientLocksmithInteraction(level:snapshot:aspect:).camera` of
// the level's start snapshot, nothing selected or pending), beat 0, no selection or preview (`setHighlight(nil,
// gain: 0)`, the play's own offsets), celebration 0 (`GuideCelebration.glowFactor(t: 0, reduced: false)`, factor 1),
// clues off, 390 × 844 px, drawn from the play's offsets only. Each still prints `PROBE persist-still <name>
// sha256=<hex>` of its PNG bytes (`StillProbe.record`) and, when `VC_WRITE_STILLS` names a folder
// (`RegressionFixtures.stillsFolder`; the runner passes `TEST_RUNNER_VC_WRITE_STILLS`), is written there as
// persist-gl081-before.png, persist-gl081-after.png, persist-gl041-witness.png and persist-gl041-watch-last.png. Every
// host is destroyed with no leaked GPU object. No wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import Foundation
import GradientLocksmithCore
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreSimulation
import VisualCoreTestSupport
@testable import GradientLocksmithExperience
@testable import GradientLocksmithScene

@Suite(.serialized) @MainActor struct GradientLocksmithPersistenceStillTests {
    /// The still width in pixels (a 390 × 844 portrait view).
    static let width: Int = 390
    /// The still height in pixels.
    static let height: Int = 844
    /// The seed of every core (the game is seed-independent; the catalog is bundled).
    static let seed: UInt64 = 0
    /// The quality tier of every still (the highest: tier 0, the richest look).
    static let tier: Int = 0
    /// The mid-level level (band 5); levels 1 … 80 are solved before it.
    static let midLevelNumber: Int = 81
    /// The witness turns sent to the mid-level play before saving.
    static let midLevelTurns: Int = 3
    /// The watched level (its solution is kept by solving gl-001 … gl-041 in order).
    static let watchedNumber: Int = 41
    /// The most `watch.step` actions tried (a kept solution holds at most a level's budget of turns and a commit;
    /// the catalog's budgets are at most 14).
    static let maxWatchSteps: Int = 20
    /// The refusal code of `watch.step` past the end of the kept solution.
    static let watchEndCode: String = "action.rule." + PuzzleRuleCode<LockCodes>.watchEnd

    /// A core and the next play tick to use.
    struct Driver {
        var core: GradientLocksmithExperienceCore
        var tick: Int = 1

        /// Applies `control` with `values` at the next tick and returns the result.
        mutating func act(_ control: String, _ values: [Double] = []) -> ActionResult {
            let result: ActionResult = core.apply(ExperienceAction(control: control, values: values, step: tick))
            tick += 1
            return result
        }

        /// Sends witness turn `move` as `lock.turn [wheel, direction]`; the ticks are the driver's.
        mutating func send(_ move: LockMove) -> ActionResult {
            act("lock.turn", [Double(move.wheel), Double(move.direction)])
        }
    }

    // MARK: - Helpers

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String, in curriculum: LockCurriculum) throws -> LockCurriculumEntry {
        for candidate in curriculum.entries where candidate.level.id == id {
            return candidate
        }
        Issue.record("no curriculum entry \(id)")
        throw MissingLockLevel(id: id)
    }

    /// The catalog id of level `number` ("gl-001" … "gl-100").
    static func id(_ number: Int) -> String {
        let digits: String = String(number)
        return "gl-" + String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    /// A fresh core that solved levels 1 … `last` in order with their witnesses (turns, then commit).
    static func coreWithSolvedLevels(through last: Int, _ curriculum: LockCurriculum) async throws -> Driver {
        let core: GradientLocksmithExperienceCore = try await GradientLocksmithExperienceCore.prepare(seed: seed)
        var driver: Driver = Driver(core: core)
        for number in 1...last {
            let entry: LockCurriculumEntry = try Self.entry(id(number), in: curriculum)
            let opened: ActionResult = driver.act("level.open", [Double(number)])
            #expect(opened.isAccepted, "open \(entry.level.id): \(opened.code)")
            for move in entry.turns {
                let sent: ActionResult = driver.send(move)
                #expect(sent.isAccepted, "\(entry.level.id) \(move): \(sent.code)")
            }
            let committed: ActionResult = driver.act("play.commit")
            #expect(committed.isAccepted, "\(entry.level.id) commit: \(committed.code)")
            #expect(driver.core.save.play.status == .solved, "\(entry.level.id): \(driver.core.save.play.status)")
        }
        #expect(driver.core.save.progress.solved.count == last)
        return driver
    }

    /// The witness of `entry` played on a plain play of its level (no core): every turn, then commit, at ticks
    /// 1, 2, …. Every action must be accepted.
    static func witnessPlay(_ entry: LockCurriculumEntry) -> GradientLocksmithPlay {
        var play: GradientLocksmithPlay = GradientLocksmithPlay(level: entry.level)
        var tick: Int = 1
        for move in entry.turns {
            let action: GradientLocksmithAction = .turn(wheel: move.wheel, direction: move.direction,
                                                        control: GradientLocksmithAction.controlID(wheel: move.wheel),
                                                        tick: tick)
            if case .failure(let rejected) = play.apply(action) {
                Issue.record("\(entry.level.id) \(move): \(rejected.reason)")
            }
            tick += 1
        }
        if case .failure(let rejected) = play.apply(.commit(control: "commit", tick: tick)) {
            Issue.record("\(entry.level.id) commit: \(rejected.reason)")
        }
        return play
    }

    /// The state of the watched play, or nil in play mode. The one place this test reads the watching copy
    /// (contract `LockWatching` = `PuzzleWatching<GradientLocksmithAction, GradientLocksmithPlay>`).
    static func watchedState(_ core: GradientLocksmithExperienceCore) -> GradientLocksmithState? {
        let watching: LockWatching? = core.watchState
        return watching?.play.state
    }

    /// The authored first view of `level` in a `width` × `height` view: the camera of a fresh interaction (nothing
    /// selected or pending) built on the level's start snapshot at tier `tier` with the view's aspect.
    static func firstView(_ level: GradientLocksmithLevel) throws -> OrbitCamera {
        let snapshot: LockSceneSnapshot = try GradientLocksmithSceneCompiler.compile(level, offsets: level.startOffsets,
                                                                                    tier: tier)
        let aspect: Double = Double(width) / Double(height)
        let interaction: GradientLocksmithInteraction = GradientLocksmithInteraction(level: level, snapshot: snapshot,
                                                                                     settings: .standard,
                                                                                     aspect: aspect)
        return interaction.camera
    }

    /// The lit drawing of `level` at `offsets` (tier `tier`, the authored first view, beat 0, no selection or preview,
    /// celebration 0, clues off) on a new host that is destroyed afterwards.
    static func litStill(_ level: GradientLocksmithLevel, offsets: LockOffsets, label: String) throws -> StillImage {
        let look: LockLook = try LockLookTable.standard.look(tier: tier)
        let drawing: GradientLocksmithLitDrawing = GradientLocksmithLitDrawing(level: level, offsets: offsets,
                                                                               look: look, reduceFlashing: false)
        drawing.camera = try firstView(level)
        drawing.setBeat(0)
        drawing.setHighlight(nil, gain: 0)
        drawing.setCelebration(factor: GuideCelebration.glowFactor(t: 0, reduced: false))
        drawing.setClues(false)
        #expect(drawing.look.tier == tier, "\(label): tier \(drawing.look.tier)")
        #expect(drawing.offsets == offsets, "\(label): the drawn offsets are not the play's")
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try host.renderOffscreen(width: width, height: height, time: 0)
        #expect(drawing.sceneReason == nil, "\(label): \(drawing.sceneReason ?? "")")
        #expect(drawing.fallbackReason == nil, "\(label): \(drawing.fallbackReason ?? "")")
        #expect(drawing.codeReason == nil, "\(label): \(drawing.codeReason ?? "")")
        #expect(host.lastError == nil, "\(label): \(String(describing: host.lastError))")
        #expect(host.destroyCountingLeaks() == 0, "\(label): leaked GPU objects")
        #expect(image.width == width && image.height == height, "\(label)")
        #expect(StillProbe.litPixels(image) > 0, "\(label): the frame is black")
        return image
    }

    /// Records `image` (its PNG's SHA-256 and, when `folder` is set, the file <name>.png there), prints its probe
    /// line and returns the hex.
    @discardableResult
    static func publish(_ image: StillImage, name: String, folder: String?) throws -> String {
        let hex: String = try StillProbe.record(image, id: name, folder: folder)
        print("PROBE persist-still \(name) sha256=\(hex)")
        return hex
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

    // MARK: - T-R03G0608-022 (SC-008)

    @Test func restoredMidLevelEqualsTheSavedFrame() async throws {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let entry: LockCurriculumEntry = try Self.entry(Self.id(Self.midLevelNumber), in: curriculum)
        var driver: Driver = try await Self.coreWithSolvedLevels(through: Self.midLevelNumber - 1, curriculum)

        let opened: ActionResult = driver.act("level.open", [Double(Self.midLevelNumber)])
        #expect(opened.isAccepted, "open \(entry.level.id): \(opened.code)")
        let turns: [LockMove] = entry.turns
        #expect(turns.count > Self.midLevelTurns, "\(entry.level.id) has too few witness turns")
        for index in 0..<min(Self.midLevelTurns, turns.count) {
            let sent: ActionResult = driver.send(turns[index])
            #expect(sent.isAccepted, "\(entry.level.id) \(turns[index]): \(sent.code)")
        }
        let before: GradientLocksmithSave = driver.core.save
        #expect(before.level == entry.level.id)
        #expect(before.play.status == .playing, "\(entry.level.id): \(before.play.status)")
        #expect(before.play.movesSpent == Self.midLevelTurns, "\(entry.level.id): \(before.play.movesSpent) moves")
        #expect(before.play == driver.core.playState, "the save's play is not the core's play state")
        #expect(before.play.offsets != entry.level.startOffsets, "the first turns left the start offsets")
        let beforeStill: StillImage = try Self.litStill(entry.level, offsets: before.play.offsets, label: "before")

        let decoded: GradientLocksmithSave = try GradientLocksmithSave.decode(before.encoded(), catalog: curriculum)
        guard let play = GradientLocksmithPlay(level: entry.level, restoring: decoded.play) else {
            Issue.record("\(entry.level.id): the saved play does not restore")
            return
        }
        let payload: Data = try driver.core.snapshotPayload()
        let restored: GradientLocksmithExperienceCore = try GradientLocksmithExperienceCore.restore(
            payload: payload, seed: Self.seed)
        // The fingerprints first, so a pixel difference points at the renderer, not the save.
        #expect(play.state.fingerprint == before.play.fingerprint, "the restored play fingerprint differs")
        #expect(restored.save.play.fingerprint == before.play.fingerprint, "the restored core's play differs")
        #expect(restored.playState.fingerprint == before.play.fingerprint, "the restored core's play state differs")
        #expect(play.state.offsets == before.play.offsets, "the restored offsets differ (order or content)")
        #expect(play.state.movesSpent == before.play.movesSpent, "the restored moves spent differ")
        #expect(restored.levelID == entry.level.id, "the restored core opened \(restored.levelID)")
        #expect(decoded == before, "the decoded save differs")
        #expect(restored.save == before, "the restored core's save differs")
        let afterStill: StillImage = try Self.litStill(entry.level, offsets: restored.playState.offsets,
                                                       label: "after")

        let differing: Int = Self.differingBytes(beforeStill, afterStill)
        print("PROBE persist-still gl-081 differing=\(differing)")
        #expect(differing == 0, "gl-081: \(differing) bytes differ after restore")
        #expect(beforeStill == afterStill, "gl-081: the restored frame is not the saved frame")
        let beforeHex: String = try Self.publish(beforeStill, name: "persist-gl081-before", folder: folder)
        let afterHex: String = try Self.publish(afterStill, name: "persist-gl081-after", folder: folder)
        #expect(beforeHex == afterHex, "gl-081: the PNG digests differ")
    }

    @Test func watchingTheLastStepEqualsTheWitnessFrame() async throws {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let entry: LockCurriculumEntry = try Self.entry(Self.id(Self.watchedNumber), in: curriculum)
        var driver: Driver = try await Self.coreWithSolvedLevels(through: Self.watchedNumber, curriculum)

        let solved: GradientLocksmithSave = driver.core.save
        #expect(solved.level == entry.level.id)
        #expect(solved.play.status == .solved, "\(entry.level.id): \(solved.play.status)")
        #expect(solved.play.offsets == entry.target, "the solved offsets are not the witness target")
        let kept: LockKeptSolution? = driver.core.keptSolution(level: entry.level.id)
        #expect(kept != nil, "the solving commit kept no solution of \(entry.level.id)")
        #expect(kept?.actions.count == entry.turns.count + 1, "the kept solution is not the witness and its commit")

        // The witness frame drawn directly: the witness on a plain play, then commit, no core involved.
        let direct: GradientLocksmithPlay = Self.witnessPlay(entry)
        #expect(direct.state.status == .solved, "the direct witness play is \(direct.state.status)")
        #expect(direct.state.offsets == entry.target, "the direct witness offsets are not the target")
        #expect(direct.state.fingerprint == solved.play.fingerprint, "the core's solved play is not the witness's")
        let witnessStill: StillImage = try Self.litStill(entry.level, offsets: direct.state.offsets,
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
        #expect(watched.offsets == entry.target, "the watched offsets are not the target")
        #expect(watched.fingerprint == solved.play.fingerprint, "the watched fingerprint is not the solved one")
        print("PROBE persist-watch gl-041 steps=\(steps) count=\(first.count) text=\(driver.core.watchText ?? "")")

        let watchStill: StillImage = try Self.litStill(entry.level, offsets: watched.offsets, label: "watch-last")
        let differing: Int = Self.differingBytes(watchStill, witnessStill)
        print("PROBE persist-still gl-041 differing=\(differing)")
        #expect(differing == 0, "gl-041: \(differing) bytes differ between the watched and the witness frame")
        #expect(watchStill == witnessStill, "gl-041: the watched frame is not the witness frame")
        let witnessHex: String = try Self.publish(witnessStill, name: "persist-gl041-witness", folder: folder)
        let watchHex: String = try Self.publish(watchStill, name: "persist-gl041-watch-last", folder: folder)
        #expect(witnessHex == watchHex, "gl-041: the PNG digests differ")

        let stopped: ActionResult = driver.act("watch.stop")
        #expect(stopped.isAccepted, "watch.stop: \(stopped.code)")
        #expect(driver.core.watchPosition == nil, "the watch position survived watch.stop")
    }
}
#endif
