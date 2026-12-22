// PolarWaveglassPersistenceStillTests — feature R03-G09-08 T-R03G0908-021 (agent G) (spec Session 2026-12-22 Q2;
// research D10; contracts/persistence.md). Real GL stills of saved, restored and watched states (iOS simulator only),
// modelled on Phase Prism's R03-G08-08 persistence still tests:
//   - restoredMidLevelEqualsTheSavedFrame: a fresh `PolarWaveglassExperienceCore` solves pw-001 … pw-080 with their
//     catalog witnesses (`level.open`, each witness move "lens<i>.<dial>" ±1 sent as `polar.<dial> [lens,
//     direction]`, then `play.commit`), opens pw-081 and sends its first three witness steps (lens 0 twist +1 three
//     times) without committing. The lit drawing of the play's setting is taken; the save is encoded, decoded
//     (`PolarWaveglassSave.decode`) and restored into a fresh play (`PolarWaveglassPlay(level:restoring:)`) and into
//     a fresh core (`restore(payload:seed:)`). The play fingerprints and the saves are compared first (a moved petal
//     count, amplitude or twist shows here, not as a pixel difference), then the lit drawing of the restored core's
//     setting is taken on a new host. The two stills are equal byte for byte and their PNG digests are equal.
//   - watchingTheLastStepEqualsTheWitnessFrame: a fresh core solves pw-001 … pw-041 with their witnesses (the solving
//     commit of pw-041 keeps its solution, a `PolarKeptSolution`). The witness frame is drawn directly: the witness
//     is played on a plain `PolarWaveglassPlay` of the level (no core), then committed; its solved setting must equal
//     the core's solved setting and the catalog target. Then `watch.start [41]` and `watch.step` until the core
//     refuses with the watch-end rule code; the lit drawing of the watched play's setting (`PolarWatching`) equals
//     byte for byte the witness frame.
// Every frame: `PolarWaveglassLitDrawing` alone (the R03-G09-05 lit drawing, no glow graph) with the entry's palette
// and variety, the highest tier (tier 0, the richest look), the authored first view of a 390 × 844 portrait view
// (`PolarWaveglassInteraction(level:snapshot:settings:aspect:).camera` of the level's start snapshot, nothing
// selected or pending; R03-G09-07), beat 0, frame time 0, no selection or preview (`setHighlight(nil, gain: 0)`,
// the play's own setting), celebration factor 1 (`GuideCelebration.glowFactor(t: 0, reduced: false)`, no
// celebration), clues off (R03-G09-07 `setClues(false)`), Reduce Motion and Reduce Flashing off, 390 × 844 px, drawn
// from the play's setting only. Each still prints `PROBE persist-still <name> sha256=<hex>` of its PNG bytes
// (`StillProbe.record`) and, when `VC_WRITE_STILLS` names a folder (`RegressionFixtures.stillsFolder`; the runner
// passes `TEST_RUNNER_VC_WRITE_STILLS`), is written there as persist-pw081-before.png, persist-pw081-after.png,
// persist-pw041-witness.png and persist-pw041-watch-last.png. Every host is destroyed with no leaked GPU object. No
// wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import Foundation
import PolarWaveglassCore
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreSimulation
import VisualCoreTestSupport
@testable import PolarWaveglassExperience
@testable import PolarWaveglassScene

@Suite(.serialized) @MainActor struct PolarWaveglassPersistenceStillTests {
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
    /// The witness steps sent to the mid-level play before saving.
    static let midLevelSteps: Int = 3
    /// The watched level (its solution is kept by solving pw-001 … pw-041 in order).
    static let watchedNumber: Int = 41
    /// The most `watch.step` actions tried (a kept solution holds at most a level's budget of steps and a commit; the
    /// curriculum's witnesses are far shorter).
    static let maxWatchSteps: Int = 40
    /// The refusal code of `watch.step` past the end of the kept solution.
    static let watchEndCode: String = "action.rule." + PuzzleRuleCode<PolarCodes>.watchEnd

    /// A core and the next play tick to use.
    struct Driver {
        var core: PolarWaveglassExperienceCore
        var tick: Int = 1

        /// Applies `control` with `values` at the next tick and returns the result.
        mutating func act(_ control: String, _ values: [Double] = []) -> ActionResult {
            let result: ActionResult = core.apply(ExperienceAction(control: control, values: values, step: tick))
            tick += 1
            return result
        }

        /// Sends witness move `move` ("lens<i>.<dial>" ±1) as `polar.<dial> [lens, direction]`; the ticks are the
        /// driver's.
        mutating func send(_ move: PolarWaveglassPuzzle.Move) -> ActionResult {
            act("polar." + move.variable.dial.rawValue, [Double(move.variable.lens), Double(move.direction)])
        }
    }

    // MARK: - Helpers

    /// The catalog id of level `number` ("pw-001" … "pw-100").
    static func id(_ number: Int) -> String {
        PolarProgress.id(of: number)
    }

    /// A fresh core that solved levels 1 … `last` in order with their witnesses (steps, then commit).
    static func coreWithSolvedLevels(through last: Int, _ curriculum: PolarCurriculum) async throws -> Driver {
        let core: PolarWaveglassExperienceCore = try await PolarWaveglassExperienceCore.prepare(seed: seed)
        var driver: Driver = Driver(core: core)
        for number in 1...last {
            let entry: PolarCurriculumEntry = try PolarWaveglassLitStillTests.entry(id(number), in: curriculum)
            let opened: ActionResult = driver.act("level.open", [Double(number)])
            #expect(opened.isAccepted, "open \(entry.level.id): \(opened.code)")
            for move in entry.moves {
                let sent: ActionResult = driver.send(move)
                #expect(sent.isAccepted, "\(entry.level.id) \(move): \(sent.code)")
            }
            let committed: ActionResult = driver.act("play.commit")
            #expect(committed.isAccepted, "\(entry.level.id) commit: \(committed.code)")
            #expect(driver.core.save.play.outcome == .solved,
                    "\(entry.level.id): \(driver.core.save.play.outcome.canonicalText)")
        }
        #expect(driver.core.save.progress.solved.count == last)
        return driver
    }

    /// The play action of witness move `move` at `tick` (`step(control: "lens<i>.<dial>", …)`).
    nonisolated static func action(_ move: PolarWaveglassPuzzle.Move, tick: Int) -> PolarWaveglassAction {
        .step(control: move.variable.controlID, direction: move.direction, tick: tick)
    }

    /// The witness of `entry` played on a plain play of its level (no core): every step, then commit, at ticks
    /// 1, 2, …. Every action must be accepted.
    static func witnessPlay(_ entry: PolarCurriculumEntry) -> PolarWaveglassPlay {
        var play: PolarWaveglassPlay = PolarWaveglassPlay(level: entry.level)
        var tick: Int = 1
        for move in entry.moves {
            if case .failure(let rejected) = play.apply(Self.action(move, tick: tick)) {
                Issue.record("\(entry.level.id) \(move): \(rejected.reason)")
            }
            tick += 1
        }
        if case .failure(let rejected) = play.apply(.commit(tick: tick)) {
            Issue.record("\(entry.level.id) commit: \(rejected.reason)")
        }
        return play
    }

    /// The state of the watched play, or nil in play mode. The one place this test reads the watching copy
    /// (contract `PolarWatching` = `PuzzleWatching<PolarWaveglassAction, PolarWaveglassPlay>`).
    static func watchedState(_ core: PolarWaveglassExperienceCore) -> PolarPlayState? {
        let watching: PolarWatching? = core.watchState
        return watching?.play.state
    }

    /// The authored first view of `level` in a `width` × `height` view: the camera of a fresh interaction (nothing
    /// selected or pending) built on the level's start snapshot at tier `tier` with the view's aspect.
    static func firstView(_ level: PolarWaveglassLevel) throws -> OrbitCamera {
        let snapshot: PolarSceneSnapshot = try PolarWaveglassSceneCompiler.compile(level, setting: level.startSetting,
                                                                                  tier: tier)
        let aspect: Double = Double(width) / Double(height)
        let interaction: PolarWaveglassInteraction = PolarWaveglassInteraction(level: level, snapshot: snapshot,
                                                                               settings: .standard, aspect: aspect)
        return interaction.camera
    }

    /// The lit drawing of `entry`'s level at `setting` (tier `tier`, the entry's palette and variety, the authored
    /// first view, beat 0, frame time 0, no selection or preview, celebration factor 1, clues off, Reduce Motion and
    /// Reduce Flashing off) on a new host that is destroyed afterwards.
    static func litStill(_ entry: PolarCurriculumEntry, setting: PolarSetting, label: String) throws -> StillImage {
        let drawing: PolarWaveglassLitDrawing = try PolarWaveglassLitStillTests.drawing(entry, setting: setting,
                                                                                        tier: tier,
                                                                                        reduceFlashing: false)
        drawing.camera = try firstView(entry.level)
        drawing.setReduceMotion(false)
        drawing.setBeat(0)
        drawing.setHighlight(nil, gain: 0)
        let factor: Double = GuideCelebration.glowFactor(t: 0, reduced: false)
        #expect(factor == 1, "\(label): the resting celebration factor is \(factor)")
        drawing.setCelebration(factor: factor)
        drawing.setClues(false)
        #expect(drawing.look.tier == tier, "\(label): tier \(drawing.look.tier)")
        #expect(drawing.setting == setting, "\(label): the drawn setting is not the play's")
        #expect(!drawing.reduceMotion && !drawing.reduceFlashing, "\(label): a comfort flag is on")
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try host.renderOffscreen(width: width, height: height, time: 0)
        #expect(drawing.sceneReason == nil, "\(label): \(drawing.sceneReason ?? "")")
        #expect(drawing.fallbackReason == nil, "\(label): \(drawing.fallbackReason ?? "")")
        #expect(drawing.codeReason == nil, "\(label): \(drawing.codeReason ?? "")")
        #expect(host.lastError == nil, "\(label): \(String(describing: host.lastError))")
        PolarWaveglassLitStillTests.finish(host, label)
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

    // MARK: - T-R03G0908-021 (research D10)

    @Test func restoredMidLevelEqualsTheSavedFrame() async throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let entry: PolarCurriculumEntry = try PolarWaveglassLitStillTests.entry(Self.id(Self.midLevelNumber),
                                                                                in: curriculum)
        var driver: Driver = try await Self.coreWithSolvedLevels(through: Self.midLevelNumber - 1, curriculum)

        let opened: ActionResult = driver.act("level.open", [Double(Self.midLevelNumber)])
        #expect(opened.isAccepted, "open \(entry.level.id): \(opened.code)")
        let moves: [PolarWaveglassPuzzle.Move] = entry.moves
        #expect(moves.count > Self.midLevelSteps, "\(entry.level.id) has too few witness steps")
        for index in 0..<min(Self.midLevelSteps, moves.count) {
            let sent: ActionResult = driver.send(moves[index])
            #expect(sent.isAccepted, "\(entry.level.id) \(moves[index]): \(sent.code)")
            print("PROBE persist-step \(entry.level.id) \(moves[index].variable.controlID) \(moves[index].direction)")
        }
        let before: PolarWaveglassSave = driver.core.save
        #expect(before.level == entry.level.id)
        #expect(before.play.outcome == .open, "\(entry.level.id): \(before.play.outcome.canonicalText)")
        #expect(before.play.moves == Self.midLevelSteps, "\(entry.level.id): \(before.play.moves) moves")
        #expect(before.play == driver.core.playState, "the save's play is not the core's play state")
        #expect(before.play.setting != entry.level.startSetting, "the first steps left the start setting")
        let beforeStill: StillImage = try Self.litStill(entry, setting: before.play.setting, label: "before")

        let decoded: PolarWaveglassSave = try PolarWaveglassSave.decode(before.encoded(), catalog: curriculum)
        guard let play = PolarWaveglassPlay(level: entry.level, restoring: decoded.play) else {
            Issue.record("\(entry.level.id): the saved play does not restore")
            return
        }
        let payload: Data = try driver.core.snapshotPayload()
        let restored: PolarWaveglassExperienceCore = try PolarWaveglassExperienceCore.restore(payload: payload,
                                                                                              seed: Self.seed)
        // The fingerprints first, so a pixel difference points at the renderer, not the save.
        #expect(play.state.fingerprint == before.play.fingerprint, "the restored play fingerprint differs")
        #expect(restored.save.play.fingerprint == before.play.fingerprint, "the restored core's play differs")
        #expect(restored.playState.fingerprint == before.play.fingerprint, "the restored core's play state differs")
        #expect(play.state.setting == before.play.setting, "the restored setting differs (petals, amplitudes, twists)")
        #expect(play.state.moves == before.play.moves, "the restored moves spent differ")
        #expect(restored.levelID == entry.level.id, "the restored core opened \(restored.levelID)")
        #expect(decoded == before, "the decoded save differs")
        #expect(restored.save == before, "the restored core's save differs")
        let afterStill: StillImage = try Self.litStill(entry, setting: restored.playState.setting, label: "after")

        let differing: Int = Self.differingBytes(beforeStill, afterStill)
        print("PROBE persist-still pw-081 differing=\(differing)")
        #expect(differing == 0, "pw-081: \(differing) bytes differ after restore")
        #expect(beforeStill == afterStill, "pw-081: the restored frame is not the saved frame")
        let beforeHex: String = try Self.publish(beforeStill, name: "persist-pw081-before", folder: folder)
        let afterHex: String = try Self.publish(afterStill, name: "persist-pw081-after", folder: folder)
        #expect(beforeHex == afterHex, "pw-081: the PNG digests differ")
    }

    @Test func watchingTheLastStepEqualsTheWitnessFrame() async throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let entry: PolarCurriculumEntry = try PolarWaveglassLitStillTests.entry(Self.id(Self.watchedNumber),
                                                                                in: curriculum)
        var driver: Driver = try await Self.coreWithSolvedLevels(through: Self.watchedNumber, curriculum)

        let solved: PolarWaveglassSave = driver.core.save
        #expect(solved.level == entry.level.id)
        #expect(solved.play.outcome == .solved, "\(entry.level.id): \(solved.play.outcome.canonicalText)")
        #expect(solved.play.setting == entry.target, "the solved setting is not the witness target")
        let kept: PolarKeptSolution? = driver.core.keptSolution(level: entry.level.id)
        #expect(kept != nil, "the solving commit kept no solution of \(entry.level.id)")
        #expect(kept?.actions.count == entry.moves.count + 1, "the kept solution is not the witness and its commit")

        // The witness frame drawn directly: the witness on a plain play, then commit, no core involved.
        let direct: PolarWaveglassPlay = Self.witnessPlay(entry)
        #expect(direct.state.outcome == .solved, "the direct witness play is \(direct.state.outcome.canonicalText)")
        #expect(direct.state.setting == entry.target, "the direct witness setting is not the target")
        #expect(direct.state.fingerprint == solved.play.fingerprint, "the core's solved play is not the witness's")
        let witnessStill: StillImage = try Self.litStill(entry, setting: direct.state.setting, label: "witness")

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
        #expect(watched.outcome == .solved, "the watched last step is \(watched.outcome.canonicalText)")
        #expect(watched.setting == entry.target, "the watched setting is not the target")
        #expect(watched.fingerprint == solved.play.fingerprint, "the watched fingerprint is not the solved one")
        print("PROBE persist-watch pw-041 steps=\(steps) count=\(first.count) text=\(driver.core.watchText ?? "")")

        let watchStill: StillImage = try Self.litStill(entry, setting: watched.setting, label: "watch-last")
        let differing: Int = Self.differingBytes(watchStill, witnessStill)
        print("PROBE persist-still pw-041 differing=\(differing)")
        #expect(differing == 0, "pw-041: \(differing) bytes differ between the watched and the witness frame")
        #expect(watchStill == witnessStill, "pw-041: the watched frame is not the witness frame")
        let witnessHex: String = try Self.publish(witnessStill, name: "persist-pw041-witness", folder: folder)
        let watchHex: String = try Self.publish(watchStill, name: "persist-pw041-watch-last", folder: folder)
        #expect(witnessHex == watchHex, "pw-041: the PNG digests differ")

        let stopped: ActionResult = driver.act("watch.stop")
        #expect(stopped.isAccepted, "watch.stop: \(stopped.code)")
        #expect(driver.core.watchPosition == nil, "the watch position survived watch.stop")
    }
}
#endif
