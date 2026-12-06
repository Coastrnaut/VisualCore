// BesselFountainPersistenceStillTests — feature R03-G07-08 T-R03G0708-020 (agent G) (SC-R03G0708-008; spec Session
// Q2; research D10; contracts/persistence.md). Real GL stills of saved, restored and watched states (iOS simulator
// only), modelled on Gradient Locksmith's R03-G06-08 persistence still tests:
//   - restoredMidLevelEqualsTheSavedFrame: a fresh `BesselFountainExperienceCore` solves bf-001 … bf-080 with their
//     catalog witnesses (`level.open`, each witness step sent as `fountain.step [slot, dial (0 mode, 1 level),
//     direction]`, then `play.commit`), opens bf-081 and sends its first three witness steps without committing. The
//     lit drawing of the play's setting is taken; the save is encoded, decoded (`BesselFountainSave.decode`) and
//     restored into a fresh play (`BesselFountainPlay(level:restoring:)`) and into a fresh core
//     (`restore(payload:seed:)`). The play fingerprints and the saves are compared first (a moved or swapped slot
//     term shows here, not as a pixel difference), then the lit drawing of the restored core's setting is taken on a
//     new host. The two stills are equal byte for byte.
//   - watchingTheLastStepEqualsTheWitnessFrame: a fresh core solves bf-001 … bf-041 with their witnesses (the solving
//     commit of bf-041 keeps its solution, a `FountainKeptSolution`). The witness frame is drawn directly: the
//     witness is played on a plain `BesselFountainPlay` of the level (no core), then committed; its solved setting
//     must equal the core's solved setting and the catalog target. Then `watch.start [41]` and `watch.step` until the
//     core refuses with the watch-end rule code; the lit drawing of the watched play's setting (`FountainWatching`)
//     equals byte for byte the witness frame.
// Every frame: `BesselFountainLitDrawing` alone (no glow graph), the highest tier (tier 0, the richest look), the
// authored first view of a 390 × 844 portrait view (`BesselFountainInteraction(level:snapshot:settings:aspect:)
// .camera` of the level's start snapshot, nothing selected or pending), beat 0, frame time 0, no selection or preview
// (`setHighlight(nil, gain: 0)`, the play's own setting), celebration factor 1 (`GuideCelebration.glowFactor(t: 0,
// reduced: false)`), clues off, Reduce Motion and Reduce Flashing off, 390 × 844 px, drawn from the play's setting
// only. Each still prints `PROBE persist-still <name> sha256=<hex>` of its PNG bytes (`StillProbe.record`) and, when
// `VC_WRITE_STILLS` names a folder (`RegressionFixtures.stillsFolder`; the runner passes
// `TEST_RUNNER_VC_WRITE_STILLS`), is written there as persist-bf081-before.png, persist-bf081-after.png,
// persist-bf041-witness.png and persist-bf041-watch-last.png. Every host is destroyed with no leaked GPU object. No
// wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import BesselFountainCore
import Foundation
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreSimulation
import VisualCoreTestSupport
@testable import BesselFountainExperience
@testable import BesselFountainScene

@Suite(.serialized) @MainActor struct BesselFountainPersistenceStillTests {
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
    /// The watched level (its solution is kept by solving bf-001 … bf-041 in order).
    static let watchedNumber: Int = 41
    /// The most `watch.step` actions tried (a kept solution holds at most a level's budget of steps and a commit;
    /// the catalog's budgets are at most 14).
    static let maxWatchSteps: Int = 20
    /// The refusal code of `watch.step` past the end of the kept solution.
    static let watchEndCode: String = "action.rule." + PuzzleRuleCode<FountainCodes>.watchEnd

    /// A core and the next play tick to use.
    struct Driver {
        var core: BesselFountainExperienceCore
        var tick: Int = 1

        /// Applies `control` with `values` at the next tick and returns the result.
        mutating func act(_ control: String, _ values: [Double] = []) -> ActionResult {
            let result: ActionResult = core.apply(ExperienceAction(control: control, values: values, step: tick))
            tick += 1
            return result
        }

        /// Sends witness step `move` as `fountain.step [slot, dial, direction]` (dial 0 mode, 1 level); the ticks
        /// are the driver's.
        mutating func send(_ move: FountainMove) -> ActionResult {
            act("fountain.step", [Double(move.slot), Double(BesselFountainPersistenceStillTests.dialValue(move.dial)),
                                  Double(move.direction)])
        }
    }

    // MARK: - Helpers

    /// The action value of `dial`: 0 for the mode dial, 1 for the level dial.
    nonisolated static func dialValue(_ dial: FountainDial) -> Int {
        switch dial {
        case .mode: 0
        case .level: 1
        }
    }

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String, in curriculum: FountainCurriculum) throws -> FountainCurriculumEntry {
        for candidate in curriculum.entries where candidate.level.id == id {
            return candidate
        }
        Issue.record("no curriculum entry \(id)")
        throw MissingFountainLevel(id: id)
    }

    /// The catalog id of level `number` ("bf-001" … "bf-100").
    static func id(_ number: Int) -> String {
        let digits: String = String(number)
        return "bf-" + String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    /// A fresh core that solved levels 1 … `last` in order with their witnesses (steps, then commit).
    static func coreWithSolvedLevels(through last: Int, _ curriculum: FountainCurriculum) async throws -> Driver {
        let core: BesselFountainExperienceCore = try await BesselFountainExperienceCore.prepare(seed: seed)
        var driver: Driver = Driver(core: core)
        for number in 1...last {
            let entry: FountainCurriculumEntry = try Self.entry(id(number), in: curriculum)
            let opened: ActionResult = driver.act("level.open", [Double(number)])
            #expect(opened.isAccepted, "open \(entry.level.id): \(opened.code)")
            for move in entry.steps {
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

    /// The witness of `entry` played on a plain play of its level (no core): every step, then commit, at ticks
    /// 1, 2, …. Every action must be accepted.
    static func witnessPlay(_ entry: FountainCurriculumEntry) -> BesselFountainPlay {
        var play: BesselFountainPlay = BesselFountainPlay(level: entry.level)
        var tick: Int = 1
        for move in entry.steps {
            let control: String = BesselFountainAction.controlID(slot: move.slot, dial: move.dial)
            let action: BesselFountainAction = .step(slot: move.slot, dial: move.dial, direction: move.direction,
                                                     control: control, tick: tick)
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
    /// (contract `FountainWatching` = `PuzzleWatching<BesselFountainAction, BesselFountainPlay>`).
    static func watchedState(_ core: BesselFountainExperienceCore) -> BesselFountainState? {
        let watching: FountainWatching? = core.watchState
        return watching?.play.state
    }

    /// The authored first view of `level` in a `width` × `height` view: the camera of a fresh interaction (nothing
    /// selected or pending) built on the level's start snapshot at tier `tier` with the view's aspect.
    static func firstView(_ level: BesselFountainLevel) throws -> OrbitCamera {
        let snapshot: FountainSceneSnapshot = try BesselFountainSceneCompiler.compile(level,
                                                                                      setting: level.startSetting,
                                                                                      tier: tier)
        let aspect: Double = Double(width) / Double(height)
        let interaction: BesselFountainInteraction = BesselFountainInteraction(level: level, snapshot: snapshot,
                                                                               settings: .standard, aspect: aspect)
        return interaction.camera
    }

    /// The lit drawing of `level` at `setting` (tier `tier`, the authored first view, beat 0, frame time 0, no
    /// selection or preview, celebration factor 1, clues off, Reduce Motion and Reduce Flashing off) on a new host
    /// that is destroyed afterwards.
    static func litStill(_ level: BesselFountainLevel, setting: FountainSetting, label: String) throws -> StillImage {
        let look: FountainLook = try FountainLookTable.standard.look(tier: tier)
        let drawing: BesselFountainLitDrawing = BesselFountainLitDrawing(level: level, setting: setting, look: look,
                                                                         reduceFlashing: false)
        drawing.camera = try firstView(level)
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

    // MARK: - T-R03G0708-020 (SC-008)

    @Test func restoredMidLevelEqualsTheSavedFrame() async throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let entry: FountainCurriculumEntry = try Self.entry(Self.id(Self.midLevelNumber), in: curriculum)
        var driver: Driver = try await Self.coreWithSolvedLevels(through: Self.midLevelNumber - 1, curriculum)

        let opened: ActionResult = driver.act("level.open", [Double(Self.midLevelNumber)])
        #expect(opened.isAccepted, "open \(entry.level.id): \(opened.code)")
        let steps: [FountainMove] = entry.steps
        #expect(steps.count > Self.midLevelSteps, "\(entry.level.id) has too few witness steps")
        for index in 0..<min(Self.midLevelSteps, steps.count) {
            let sent: ActionResult = driver.send(steps[index])
            #expect(sent.isAccepted, "\(entry.level.id) \(steps[index]): \(sent.code)")
        }
        let before: BesselFountainSave = driver.core.save
        #expect(before.level == entry.level.id)
        #expect(before.play.status == .playing, "\(entry.level.id): \(before.play.status)")
        #expect(before.play.movesSpent == Self.midLevelSteps, "\(entry.level.id): \(before.play.movesSpent) moves")
        #expect(before.play == driver.core.playState, "the save's play is not the core's play state")
        #expect(before.play.setting != entry.level.startSetting, "the first steps left the start setting")
        let beforeStill: StillImage = try Self.litStill(entry.level, setting: before.play.setting, label: "before")

        let decoded: BesselFountainSave = try BesselFountainSave.decode(before.encoded(), catalog: curriculum)
        guard let play = BesselFountainPlay(level: entry.level, restoring: decoded.play) else {
            Issue.record("\(entry.level.id): the saved play does not restore")
            return
        }
        let payload: Data = try driver.core.snapshotPayload()
        let restored: BesselFountainExperienceCore = try BesselFountainExperienceCore.restore(payload: payload,
                                                                                              seed: Self.seed)
        // The fingerprints first, so a pixel difference points at the renderer, not the save.
        #expect(play.state.fingerprint == before.play.fingerprint, "the restored play fingerprint differs")
        #expect(restored.save.play.fingerprint == before.play.fingerprint, "the restored core's play differs")
        #expect(restored.playState.fingerprint == before.play.fingerprint, "the restored core's play state differs")
        #expect(play.state.setting == before.play.setting, "the restored setting differs (slot order or terms)")
        #expect(play.state.movesSpent == before.play.movesSpent, "the restored moves spent differ")
        #expect(restored.levelID == entry.level.id, "the restored core opened \(restored.levelID)")
        #expect(decoded == before, "the decoded save differs")
        #expect(restored.save == before, "the restored core's save differs")
        let afterStill: StillImage = try Self.litStill(entry.level, setting: restored.playState.setting,
                                                       label: "after")

        let differing: Int = Self.differingBytes(beforeStill, afterStill)
        print("PROBE persist-still bf-081 differing=\(differing)")
        #expect(differing == 0, "bf-081: \(differing) bytes differ after restore")
        #expect(beforeStill == afterStill, "bf-081: the restored frame is not the saved frame")
        let beforeHex: String = try Self.publish(beforeStill, name: "persist-bf081-before", folder: folder)
        let afterHex: String = try Self.publish(afterStill, name: "persist-bf081-after", folder: folder)
        #expect(beforeHex == afterHex, "bf-081: the PNG digests differ")
    }

    @Test func watchingTheLastStepEqualsTheWitnessFrame() async throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let entry: FountainCurriculumEntry = try Self.entry(Self.id(Self.watchedNumber), in: curriculum)
        var driver: Driver = try await Self.coreWithSolvedLevels(through: Self.watchedNumber, curriculum)

        let solved: BesselFountainSave = driver.core.save
        #expect(solved.level == entry.level.id)
        #expect(solved.play.status == .solved, "\(entry.level.id): \(solved.play.status)")
        #expect(solved.play.setting == entry.target, "the solved setting is not the witness target")
        let kept: FountainKeptSolution? = driver.core.keptSolution(level: entry.level.id)
        #expect(kept != nil, "the solving commit kept no solution of \(entry.level.id)")
        #expect(kept?.actions.count == entry.steps.count + 1, "the kept solution is not the witness and its commit")

        // The witness frame drawn directly: the witness on a plain play, then commit, no core involved.
        let direct: BesselFountainPlay = Self.witnessPlay(entry)
        #expect(direct.state.status == .solved, "the direct witness play is \(direct.state.status)")
        #expect(direct.state.setting == entry.target, "the direct witness setting is not the target")
        #expect(direct.state.fingerprint == solved.play.fingerprint, "the core's solved play is not the witness's")
        let witnessStill: StillImage = try Self.litStill(entry.level, setting: direct.state.setting,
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
        #expect(watched.setting == entry.target, "the watched setting is not the target")
        #expect(watched.fingerprint == solved.play.fingerprint, "the watched fingerprint is not the solved one")
        print("PROBE persist-watch bf-041 steps=\(steps) count=\(first.count) text=\(driver.core.watchText ?? "")")

        let watchStill: StillImage = try Self.litStill(entry.level, setting: watched.setting, label: "watch-last")
        let differing: Int = Self.differingBytes(watchStill, witnessStill)
        print("PROBE persist-still bf-041 differing=\(differing)")
        #expect(differing == 0, "bf-041: \(differing) bytes differ between the watched and the witness frame")
        #expect(watchStill == witnessStill, "bf-041: the watched frame is not the witness frame")
        let witnessHex: String = try Self.publish(witnessStill, name: "persist-bf041-witness", folder: folder)
        let watchHex: String = try Self.publish(watchStill, name: "persist-bf041-watch-last", folder: folder)
        #expect(witnessHex == watchHex, "bf-041: the PNG digests differ")

        let stopped: ActionResult = driver.act("watch.stop")
        #expect(stopped.isAccepted, "watch.stop: \(stopped.code)")
        #expect(driver.core.watchPosition == nil, "the watch position survived watch.stop")
    }
}
#endif
