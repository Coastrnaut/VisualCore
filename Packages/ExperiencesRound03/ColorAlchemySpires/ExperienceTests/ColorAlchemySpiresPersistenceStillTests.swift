// ColorAlchemySpiresPersistenceStillTests — feature R03-G05-08 T-R03G0508-023 (agent I) (SC-R03G0508-008; research
// D9; plan "Pre-mortem: Chromatic logic visual complexity"; contracts/persistence.md). Real GL stills of saved,
// restored and watched states (iOS simulator only):
//   - restoredMidLevelEqualsTheSavedFrame: a fresh `ColorAlchemySpiresExperienceCore` solves cas-001 … cas-080 with
//     their catalog witnesses (`level.open`, each witness move sent as `spire.place [cell, kind]` or, for a lift,
//     `spire.lift [cell]`, then `play.commit`), opens cas-081 and sends its first three witness moves without
//     committing. The lit drawing of the play's stacks is taken; the save is encoded, decoded and restored into a
//     fresh play (`ColorAlchemySpiresPlay(level:restoring:)`) and into a fresh core (`restore(payload:seed:)`). The
//     play fingerprints and the saves are compared first (pre-mortem: a swapped or sorted stack shows here, not as a
//     pixel difference), then the lit drawing of the restored core's stacks is taken on a new host. The two stills
//     are equal byte for byte.
//   - watchingTheLastStepEqualsTheWitnessFrame: a fresh core solves cas-001 … cas-041 with their witnesses (the
//     solving commit of cas-041 keeps its solution). The witness frame is drawn directly: the witness is played on a
//     plain `ColorAlchemySpiresPlay` of the level (no core), whose solved stacks must equal the core's solved stacks
//     and the catalog target. Then `watch.start [41]` and `watch.step` until the core refuses with the watch-end rule
//     code; the lit drawing of the watched play's stacks equals byte for byte the witness frame.
// Every frame: `ColorAlchemySpiresLitDrawing` alone (no glow graph), tier 0, the framing camera (`camera` nil, so
// `ColorAlchemySpiresSceneCompiler.camera` of the drawn snapshot), beat 0, no selection, no armed or carried kind
// (`setHighlight(nil, armed: nil, gain: 0)`), clues off, 256 × 256 px, drawn from the play's stacks only. Each still
// prints `PROBE persist-still <name> sha256=<hex>` of its PNG bytes (`StillProbe.record`) and, when `VC_WRITE_STILLS`
// names a folder (`RegressionFixtures.stillsFolder`; the runner passes `TEST_RUNNER_VC_WRITE_STILLS`), is written
// there as persist-cas081-before.png, persist-cas081-after.png, persist-cas041-witness.png and
// persist-cas041-watch-last.png. Every host is destroyed with no leaked GPU object. No wall-clock assertion.
// Explicit types, plain loops.
#if os(iOS)
import ColorAlchemySpiresCore
import Foundation
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreSimulation
import VisualCoreTestSupport
@testable import ColorAlchemySpiresExperience
@testable import ColorAlchemySpiresScene

@Suite(.serialized) @MainActor struct ColorAlchemySpiresPersistenceStillTests {
    /// The still edge in pixels.
    static let size: Int = 256
    /// The seed of every core (the game is seed-independent; the catalog is bundled).
    static let seed: UInt64 = 0
    /// The quality tier of every still (fixed; the richest look).
    static let tier: Int = 0
    /// The mid-level level (band 5); levels 1 … 80 are solved before it.
    static let midLevelNumber: Int = 81
    /// The witness moves sent to the mid-level play before saving.
    static let midLevelMoves: Int = 3
    /// The watched level (its solution is kept by solving cas-001 … cas-041 in order).
    static let watchedNumber: Int = 41
    /// The most `watch.step` actions tried (a kept solution holds at most a level's budget of moves and a commit).
    static let maxWatchSteps: Int = 80
    /// The refusal code of `watch.step` past the end of the kept solution.
    static let watchEndCode: String = "action.rule." + PuzzleRuleCode<SpireCodes>.watchEnd

    /// A core and the next play tick to use.
    struct Driver {
        var core: ColorAlchemySpiresExperienceCore
        var tick: Int = 1

        /// Applies `control` with `values` at the next tick and returns the result.
        mutating func act(_ control: String, _ values: [Double] = []) -> ActionResult {
            let result: ActionResult = core.apply(ExperienceAction(control: control, values: values, step: tick))
            tick += 1
            return result
        }

        /// Sends witness move `move` as its control: `spire.place [cell, kind]` or `spire.lift [cell]` (the catalog's
        /// kind −1); the ticks are the driver's.
        mutating func send(_ move: SpireMove) -> ActionResult {
            switch move {
            case .place(let cell, let kind):
                return act("spire.place", [Double(cell), Double(kind)])
            case .lift(let cell):
                return act("spire.lift", [Double(cell)])
            }
        }
    }

    // MARK: - Helpers

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String, in curriculum: SpireCurriculum) throws -> SpireCurriculumEntry {
        for candidate in curriculum.entries where candidate.level.id == id {
            return candidate
        }
        Issue.record("no curriculum entry \(id)")
        throw MissingLevel(id: id)
    }

    /// The error of a level id the catalog does not hold.
    struct MissingLevel: Error {
        let id: String
    }

    /// The catalog id of level `number` ("cas-001" … "cas-100").
    static func id(_ number: Int) -> String {
        let digits: String = String(number)
        return "cas-" + String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    /// A fresh core that solved levels 1 … `last` in order with their witnesses (moves, then commit).
    static func coreWithSolvedLevels(through last: Int, _ curriculum: SpireCurriculum) async throws -> Driver {
        let core: ColorAlchemySpiresExperienceCore = try await ColorAlchemySpiresExperienceCore.prepare(seed: seed)
        var driver: Driver = Driver(core: core)
        for number in 1...last {
            let entry: SpireCurriculumEntry = try Self.entry(id(number), in: curriculum)
            let opened: ActionResult = driver.act("level.open", [Double(number)])
            #expect(opened.isAccepted, "open \(entry.level.id): \(opened.code)")
            for move in entry.moves {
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

    /// The witness of `entry` played on a plain play of its level (no core): every move, then commit, at ticks
    /// 1, 2, …. Every action must be accepted.
    static func witnessPlay(_ entry: SpireCurriculumEntry) -> ColorAlchemySpiresPlay {
        var play: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: entry.level)
        var tick: Int = 1
        for move in entry.moves {
            let action: ColorAlchemySpiresAction
            switch move {
            case .place(let cell, let kind):
                action = .place(cell: cell, kind: kind, tick: tick)
            case .lift(let cell):
                action = .lift(cell: cell, tick: tick)
            }
            if case .failure(let rejected) = play.apply(action) {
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
    /// (contract `SpireWatching` = `PuzzleWatching<ColorAlchemySpiresAction, ColorAlchemySpiresPlay>`).
    static func watchedState(_ core: ColorAlchemySpiresExperienceCore) -> ColorAlchemySpiresState? {
        core.watchState?.play.state
    }

    /// The lit drawing of `level` at `stacks` (tier `tier`, beat 0, the framing camera of the drawn snapshot, no
    /// selection, no armed or carried kind, clues off) on a new host that is destroyed afterwards.
    static func litStill(_ level: ColorAlchemySpiresLevel, stacks: SpireStacks, label: String) throws -> StillImage {
        let look: SpireLook = try SpireLookTable.standard.look(tier: tier)
        let drawing: ColorAlchemySpiresLitDrawing = ColorAlchemySpiresLitDrawing(level: level, stacks: stacks,
                                                                                 look: look, reduceFlashing: false)
        drawing.camera = nil
        drawing.setBeat(0)
        drawing.setHighlight(nil, armed: nil, gain: 0)
        drawing.setClues(false)
        #expect(drawing.look.tier == tier, "\(label): tier \(drawing.look.tier)")
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(drawing.sceneReason == nil, "\(label): \(drawing.sceneReason ?? "")")
        #expect(drawing.fallbackReason == nil, "\(label): \(drawing.fallbackReason ?? "")")
        #expect(drawing.codeReason == nil, "\(label): \(drawing.codeReason ?? "")")
        #expect(host.lastError == nil, "\(label): \(String(describing: host.lastError))")
        #expect(host.destroyCountingLeaks() == 0, "\(label): leaked GPU objects")
        #expect(image.width == size && image.height == size, "\(label)")
        return image
    }

    /// The PNG of `image`, its probe line and, when `folder` is set, the file <name>.png there.
    static func publish(_ image: StillImage, name: String, folder: String?) throws {
        let hex: String = try StillProbe.record(image, id: name, folder: folder)
        print("PROBE persist-still \(name) sha256=\(hex)")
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

    // MARK: - T-R03G0508-023 (SC-008)

    @Test func restoredMidLevelEqualsTheSavedFrame() async throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let entry: SpireCurriculumEntry = try Self.entry(Self.id(Self.midLevelNumber), in: curriculum)
        var driver: Driver = try await Self.coreWithSolvedLevels(through: Self.midLevelNumber - 1, curriculum)

        let opened: ActionResult = driver.act("level.open", [Double(Self.midLevelNumber)])
        #expect(opened.isAccepted, "open \(entry.level.id): \(opened.code)")
        let moves: [SpireMove] = entry.moves
        #expect(moves.count > Self.midLevelMoves, "\(entry.level.id) has too few witness moves")
        for index in 0..<min(Self.midLevelMoves, moves.count) {
            let sent: ActionResult = driver.send(moves[index])
            #expect(sent.isAccepted, "\(entry.level.id) \(moves[index]): \(sent.code)")
        }
        let before: ColorAlchemySpiresSave = driver.core.save
        #expect(before.level == entry.level.id)
        #expect(before.play.status == .playing, "\(entry.level.id): \(before.play.status)")
        #expect(before.play.movesSpent == Self.midLevelMoves, "\(entry.level.id): \(before.play.movesSpent) moves")
        #expect(before.play == driver.core.playState, "the save's play is not the core's play state")
        #expect(before.play.stacks != entry.level.startStacks, "the first moves left the start stacks")
        let beforeStill: StillImage = try Self.litStill(entry.level, stacks: before.play.stacks, label: "before")

        let decoded: ColorAlchemySpiresSave = try ColorAlchemySpiresSave.decode(before.encoded(), catalog: curriculum)
        guard let play = ColorAlchemySpiresPlay(level: entry.level, restoring: decoded.play) else {
            Issue.record("\(entry.level.id): the saved play does not restore")
            return
        }
        let payload: Data = try driver.core.snapshotPayload()
        let restored: ColorAlchemySpiresExperienceCore = try ColorAlchemySpiresExperienceCore.restore(
            payload: payload, seed: Self.seed)
        // Pre-mortem: the fingerprints first, so a pixel difference points at the renderer, not the save.
        #expect(play.state.fingerprint == before.play.fingerprint, "the restored play fingerprint differs")
        #expect(restored.save.play.fingerprint == before.play.fingerprint, "the restored core's play differs")
        #expect(restored.playState.fingerprint == before.play.fingerprint, "the restored core's play state differs")
        #expect(play.state.stacks == before.play.stacks, "the restored stacks differ (order or content)")
        #expect(play.state.trayLeft == before.play.trayLeft, "the restored tray differs")
        #expect(restored.levelID == entry.level.id, "the restored core opened \(restored.levelID)")
        #expect(decoded == before, "the decoded save differs")
        #expect(restored.save == before, "the restored core's save differs")
        let afterStill: StillImage = try Self.litStill(entry.level, stacks: restored.playState.stacks,
                                                       label: "after")

        let differing: Int = Self.differingBytes(beforeStill, afterStill)
        print("PROBE persist-still cas-081 differing=\(differing)")
        #expect(differing == 0, "cas-081: \(differing) bytes differ after restore")
        try Self.publish(beforeStill, name: "persist-cas081-before", folder: folder)
        try Self.publish(afterStill, name: "persist-cas081-after", folder: folder)
    }

    @Test func watchingTheLastStepEqualsTheWitnessFrame() async throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let entry: SpireCurriculumEntry = try Self.entry(Self.id(Self.watchedNumber), in: curriculum)
        var driver: Driver = try await Self.coreWithSolvedLevels(through: Self.watchedNumber, curriculum)

        let solved: ColorAlchemySpiresSave = driver.core.save
        #expect(solved.level == entry.level.id)
        #expect(solved.play.status == .solved, "\(entry.level.id): \(solved.play.status)")
        #expect(solved.play.stacks == entry.target, "the solved stacks are not the witness target")
        var keptHere: Bool = false
        for kept in solved.kept where kept.level == entry.level.id { keptHere = true }
        #expect(keptHere, "the solving commit kept no solution of \(entry.level.id)")

        // The witness frame drawn directly: the witness on a plain play, no core involved.
        let direct: ColorAlchemySpiresPlay = Self.witnessPlay(entry)
        #expect(direct.state.status == .solved, "the direct witness play is \(direct.state.status)")
        #expect(direct.state.stacks == entry.target, "the direct witness stacks are not the target")
        #expect(direct.state.fingerprint == solved.play.fingerprint, "the core's solved play is not the witness's")
        let witnessStill: StillImage = try Self.litStill(entry.level, stacks: direct.state.stacks, label: "witness")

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
        #expect(watched.stacks == entry.target, "the watched stacks are not the target")
        #expect(watched.fingerprint == solved.play.fingerprint, "the watched fingerprint is not the solved one")
        print("PROBE persist-watch cas-041 steps=\(steps) count=\(first.count) text=\(driver.core.watchText ?? "")")

        let watchStill: StillImage = try Self.litStill(entry.level, stacks: watched.stacks, label: "watch-last")
        let differing: Int = Self.differingBytes(watchStill, witnessStill)
        print("PROBE persist-still cas-041 differing=\(differing)")
        #expect(differing == 0, "cas-041: \(differing) bytes differ between the watched and the witness frame")
        try Self.publish(witnessStill, name: "persist-cas041-witness", folder: folder)
        try Self.publish(watchStill, name: "persist-cas041-watch-last", folder: folder)

        let stopped: ActionResult = driver.act("watch.stop")
        #expect(stopped.isAccepted, "watch.stop: \(stopped.code)")
        #expect(driver.core.watchPosition == nil, "the watch position survived watch.stop")
    }
}
#endif
