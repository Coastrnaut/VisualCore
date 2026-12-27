// ColorVaultsPersistenceStillTests — feature R03-G16-08 T-R03G1608-019, T-R03G1608-028 (agent D) (US1, US3;
// FR-R03G1608-004, 007; SC-R03G1608-008; contracts/persistence.md §Printed lines). Real GL stills of saved, restored
// and watched states (iOS simulator only):
//   - restoredMidLevelEqualsTheSavedFrame: a `ColorVaultsExperienceCore` solves cv-001 … cv-080 with their witnesses,
//     opens cv-081 and plays its first 3 witness turns. The vault is drawn, the state goes through the save payload
//     into a new core, and the restored vault is drawn on a new host. The fingerprints and the saves are compared
//     before the pixels, so a pixel difference points at the drawing.
//   - watchingTheLastStepEqualsTheWitnessFrame: a core solves cv-001 … cv-041; the kept solution of cv-041 is watched
//     to its last step (10 of 10) and drawn, against the witness played on a plain play without a core.
// Every frame is `ColorVaultsLitDrawing` alone (no glow graph) with the entry's palette and variety: 390 × 844 pixels,
// the authored first view of that portrait, tier 0, beat 0, frame time 0, marks off, celebration factor 1, nothing
// selected, Reduce Motion and Reduce Flashing off. Both pairs must have 0 differing bytes. Each still prints `PROBE
// persist-still <name> sha256=<hex>` of its PNG bytes and, when `VC_WRITE_STILLS` names a folder
// (`RegressionFixtures.stillsFolder`; the runner passes `TEST_RUNNER_VC_WRITE_STILLS`), is written there as
// <name>.png. Every host is destroyed without a leaked GPU object. Explicit types, plain loops; no clock.
#if os(iOS)
import ColorVaultsCore
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreSimulation
import VisualCoreTestSupport
@testable import ColorVaultsExperience
@testable import ColorVaultsScene

@Suite(.serialized) @MainActor struct ColorVaultsPersistenceStillTests {
    typealias Lit = ColorVaultsLitStillTests

    /// The still in pixels: a 390 × 844 portrait view.
    static let width: Int = 390
    static let height: Int = 844
    /// The richest look.
    static let tier: Int = 0
    /// The seed of every core; the game does not use it.
    static let seed: UInt64 = 0
    /// The level saved half way, and the witness turns played before the save.
    static let midNumber: Int = 81
    static let midTurns: Int = 3
    /// The watched level, and the actions of its kept solution: 9 turns and the check.
    static let watchedNumber: Int = 41
    static let watchedCount: Int = 10

    /// A core and the last tick used.
    struct Driver {
        var core: ColorVaultsExperienceCore
        var tick: Int = 0

        /// Applies `control` with `values` at the next tick; a refusal fails the test.
        mutating func act(_ control: String, _ values: [Double] = []) {
            tick += 1
            let result: ActionResult = core.apply(ExperienceAction(control: control, values: values, step: tick))
            #expect(result.isAccepted, "\(control) \(values) at tick \(tick): \(result.code)")
        }

        /// Opens level `number` and plays the first `count` stored turns of `entry` (all when nil).
        mutating func play(_ number: Int, _ entry: VaultCurriculumEntry, _ count: Int? = nil) {
            act("level.open", [Double(number)])
            for turn in entry.turns.prefix(count ?? entry.turns.count) {
                act("vault.turn", [Double(turn.control), Double(turn.direction)])
            }
        }
    }

    // MARK: - Helpers

    static func entry(_ number: Int, in curriculum: ColorVaultsCurriculum) throws -> VaultCurriculumEntry {
        try Lit.entry(VaultProgress.id(of: number), in: curriculum)
    }

    /// A new core that solved levels 1 … `last` in order with their witnesses.
    static func solved(through last: Int, _ curriculum: ColorVaultsCurriculum) async throws -> Driver {
        var driver: Driver = Driver(core: try await ColorVaultsExperienceCore.prepare(seed: seed))
        for number in 1...last {
            driver.play(number, try entry(number, in: curriculum))
            driver.act("play.commit")
        }
        #expect(driver.core.save.progress.solved.count == last, "\(last) levels are solved")
        return driver
    }

    /// The lit vault of `entry` at `setting` as the first frame of its own host (settings in the file header).
    static func still(_ entry: VaultCurriculumEntry, setting: VaultSetting, label: String) throws -> StillImage {
        let level: ColorVaultsLevel = entry.level
        let start: VaultSceneSnapshot = try Lit.scene(entry, setting: level.startSetting, tier: tier)
        let drawing: ColorVaultsLitDrawing = try Lit.drawing(entry, setting: setting, look: try Lit.look(tier))
        drawing.camera = ColorVaultsInteraction(level: level, snapshot: start,
                                                aspect: Double(width) / Double(height)).camera
        drawing.setBeat(0)
        drawing.setReduceMotion(false)
        drawing.setHighlight(nil, gain: 0)
        drawing.setClues(false)
        drawing.setCelebration(factor: 1)
        #expect(drawing.setting == setting && drawing.look.tier == tier, "\(label): setting and tier")
        #expect(!drawing.cluesOn && drawing.highlighted == nil, "\(label): no marks, nothing selected")
        #expect(drawing.celebrationFactor == 1 && !drawing.reduceFlashing, "\(label): the resting light")
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try host.renderOffscreen(width: width, height: height, time: 0)
        #expect(drawing.sceneReason == nil, "\(label): \(drawing.sceneReason ?? "")")
        #expect(drawing.fallbackReason == nil, "\(label): \(drawing.fallbackReason ?? "")")
        #expect(drawing.codeReason == nil, "\(label): \(drawing.codeReason ?? "")")
        #expect(host.lastError == nil, "\(label): \(String(describing: host.lastError))")
        #expect(host.destroyCountingLeaks() == 0, "\(label): leaked GPU objects")
        #expect(image.width == width && image.height == height, "\(label): size")
        #expect(StillProbe.litPixels(image) > 0, "\(label): the frame is black")
        return image
    }

    /// Expects 0 differing bytes between two stills, then prints and records both under their names.
    static func expectEqual(_ first: StillImage, _ firstName: String, _ second: StillImage,
                            _ secondName: String) throws {
        #expect(first.rgba.count == second.rgba.count, "\(firstName), \(secondName): sizes")
        var differing: Int = 0
        for (a, b) in zip(first.rgba, second.rgba) where a != b { differing += 1 }
        #expect(differing == 0, "\(firstName), \(secondName): \(differing) bytes differ")
        let folder: String? = RegressionFixtures.stillsFolder
        let firstHex: String = try StillProbe.publish(first, probe: "persist-still", id: firstName, folder: folder)
        let secondHex: String = try StillProbe.publish(second, probe: "persist-still", id: secondName, folder: folder)
        #expect(firstHex == secondHex, "\(firstName), \(secondName): the PNG digests differ")
    }

    // MARK: - T-R03G1608-019

    @Test func restoredMidLevelEqualsTheSavedFrame() async throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let entry: VaultCurriculumEntry = try Self.entry(Self.midNumber, in: curriculum)
        var driver: Driver = try await Self.solved(through: Self.midNumber - 1, curriculum)
        driver.play(Self.midNumber, entry, Self.midTurns)
        let before: ColorVaultsSave = driver.core.save
        #expect(before.level == "cv-081" && before.play.outcome == .open && before.play.moves == Self.midTurns)
        #expect(before.play.setting.shifts == [0, 1, 9, 9, 11, 11, 3, 5, 8], "\(before.play.setting.shifts)")
        let saved: StillImage = try Self.still(entry, setting: before.play.setting, label: "before")

        let payload: Data = try driver.core.snapshotPayload()
        let restored: ColorVaultsExperienceCore = try ColorVaultsExperienceCore.restore(payload: payload,
                                                                                        seed: Self.seed)
        #expect(restored.levelID == "cv-081", "\(restored.levelID)")
        #expect(restored.playState.fingerprint == before.play.fingerprint, "the restored play's fingerprint differs")
        #expect(restored.playState == before.play, "the restored play differs")
        #expect(restored.save == before, "the restored save differs")
        let after: StillImage = try Self.still(entry, setting: restored.playState.setting, label: "after")
        try Self.expectEqual(saved, "persist-cv081-before", after, "persist-cv081-after")
    }

    // MARK: - T-R03G1608-028

    @Test func watchingTheLastStepEqualsTheWitnessFrame() async throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let entry: VaultCurriculumEntry = try Self.entry(Self.watchedNumber, in: curriculum)
        var driver: Driver = try await Self.solved(through: Self.watchedNumber, curriculum)
        #expect(driver.core.keptSolution(level: "cv-041")?.actions.count == Self.watchedCount)

        // The witness on a plain play: no core, no save.
        var plain: ColorVaultsPlay = ColorVaultsPlay(level: entry.level)
        var actions: [ColorVaultsAction] = []
        for turn in entry.turns {
            actions.append(.turn(gate: "g\(turn.control)", direction: turn.direction, tick: actions.count + 1))
        }
        actions.append(.commit(tick: actions.count + 1))
        for action in actions {
            if case .failure(let rejection) = plain.apply(action) { Issue.record("\(action): \(rejection.reason)") }
        }
        #expect(plain.outcome == .solved && plain.setting == entry.target, "\(plain.outcome.canonicalText)")

        driver.act("watch.start", [Double(Self.watchedNumber)])
        for _ in 0..<Self.watchedCount { driver.act("watch.step") }
        let position: (step: Int, count: Int) = try #require(driver.core.watchPosition)
        #expect(position.step == Self.watchedCount && position.count == Self.watchedCount, "\(position)")
        let watched: VaultPlayState = try #require(driver.core.watchState).play.state
        #expect(watched.outcome == .solved, "\(watched.outcome.canonicalText)")
        #expect(watched.fingerprint == plain.fingerprint, "the watched play is not the witness's")

        let last: StillImage = try Self.still(entry, setting: watched.setting, label: "watch-last")
        let witness: StillImage = try Self.still(entry, setting: plain.setting, label: "witness")
        try Self.expectEqual(last, "persist-cv041-watch-last", witness, "persist-cv041-witness")
    }
}
#endif
