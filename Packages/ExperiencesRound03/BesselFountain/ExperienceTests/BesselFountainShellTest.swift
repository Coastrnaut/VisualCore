// BesselFountainShellTest — feature R03-G07-10 T-R03G0710-008 (agent H) (FR-R03G0710-002, 004, 005; research R3a;
// analysis A4, A5; after `LocksmithShellTest` of GradientLocksmithPresenterTests, R03-G06-10, on the shared
// `ExperienceShellKit` and its witness helper, lift S5). The game's part of the presenter and fault tests, kept in its
// own file so both suites (BesselFountainPresenterTests and BesselFountainFaultTests) share it:
//   - `kit`: the shell kit over the tests' factory `BesselFountainExperience.make(id:reduceMotion:reduceFlashing:)`
//     (internal, returns `ExperienceShell<BesselFountainPresenter>`), seed 0, issues recorded through Swift Testing;
//   - `firstStep(_:)`: f, the open level's first certified witness step (the scenarios' nudge rule, research R3a:
//     the curriculum entry's `steps`, analysis A5), and `nudgeSlot(_:)` its slot s; `nudge`: f as the presenter's
//     control `fountain.step [s, dial, direction]` (dial 0 the mode dial, 1 the level dial; on bf-001
//     `fountain.step [0, 1, 1]`, which is the level's whole witness: the fountain is judged only on `play.commit`, so
//     the step alone leaves the level playing, and its inverse is legal within the budget 5);
//   - `witness(_:)`: the certified witness of level n as controls, the actions of `BesselFountainReplay.actions(for:)`
//     of the entry's `steps` as the presenter's controls (`fountain.step [slot, dial, direction]` per step, then
//     `play.commit`); `win(_:_:)`: the shared `ExperienceShellKit.win` with that witness and the solved code.
// Read from the bundled curriculum and the shell, never written here. No sleep, no clock, no random source.
#if os(iOS)
import BesselFountainCore
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import BesselFountainExperience
@testable import BesselFountainScene

/// The game's part of the presenter and fault tests: the shell kit, the nudge and the certified witnesses (test
/// only).
@MainActor enum FountainShellTest {
    typealias Kit = ExperienceShellKit<BesselFountainPresenter>
    typealias Shell = Kit.Shell
    /// One control and its values.
    typealias Control = Kit.Control

    /// The shell kit: the tests' factory, seed 0, issues recorded through Swift Testing.
    static let kit: Kit = Kit(id: BesselFountainExperience.id, name: "BesselFountainExperience",
                              levelID: { (core: BesselFountainExperienceCore) -> String in core.levelID },
                              record: { (text: String) in Issue.record(Comment(rawValue: text)) },
                              make: { (id: ExperienceID, reduceMotion: Bool, reduceFlashing: Bool) -> Shell in
                                  BesselFountainExperience.make(id: id, reduceMotion: reduceMotion,
                                                                reduceFlashing: reduceFlashing)
                              })
    /// The level every shell opens ("bf-001").
    static let openingID: String = BesselFountainExperienceCore.firstLevelID
    /// The view size of the pointer cases, points (the input tests' portrait viewport).
    static let viewSize: Vec2 = BesselFountainInputTests.viewport
    /// The names of the two backdrop probes.
    static let probeNames: [String] = [BesselFountainFrameProbes.topLeft, BesselFountainFrameProbes.bottomLeft]
    /// The colour class both probes declare ("dark").
    static let probeClass: String = FrameColorClass.dark.rawValue
    /// The probes the opening check expects.
    static let expectedProbes: PresenterChecks.ExpectedProbes =
        .named(probeNames, colorClass: probeClass, declared: BesselFountainFrameProbes.probes)
    /// The memory-isolation switch of the presenter memory suite: `BESSEL_FOUNTAIN_MEMORY_ISOLATED`.
    static let isolatedKey: String = FootprintCycles.isolatedKey(game: "bessel-fountain")
    /// The nudge of the shared checks: f, the open level's first witness step, as `fountain.step [s, dial, direction]`.
    static let nudge: Kit.Nudge = { (shell: Shell) throws -> Control in
        command(try firstStep(shell))
    }

    // MARK: Steps

    /// f: the first certified witness step of the shell's open level (research R3a), or a thrown failure.
    static func firstStep(_ shell: Shell) throws -> FountainMove {
        let core: BesselFountainExperienceCore = try kit.core(shell)
        let id: String = core.levelID
        for entry in core.session.catalog.entries where entry.level.id == id {
            guard let first = entry.steps.first else {
                throw ExperienceShellKitFailure("\(id) has an empty witness")
            }
            return first
        }
        throw ExperienceShellKitFailure("\(id) is not in the catalog")
    }

    /// s: the slot of f, the open level's first witness step.
    static func nudgeSlot(_ shell: Shell) throws -> Int {
        try firstStep(shell).slot
    }

    /// `fountain.step [slot, 0 (mode) or 1 (level), direction]`.
    static func step(_ slot: Int, _ dial: FountainDial, _ direction: Int) -> Control {
        (control: "fountain.step", values: [Double(slot), dial == .mode ? 0 : 1, Double(direction)])
    }

    /// A move as the presenter's control: ``step(_:_:_:)`` of its slot, dial and direction.
    static func command(_ move: FountainMove) -> Control {
        step(move.slot, move.dial, move.direction)
    }

    /// The inverse of a `fountain.step` control: the same slot and dial, the opposite direction.
    static func back(_ control: Control) throws -> Control {
        try #require(control.control == "fountain.step" && control.values.count == 3,
                     "not a step: \(control.control)")
        return (control: "fountain.step", values: [control.values[0], control.values[1], -control.values[2]])
    }

    /// The setting (every slot's mode and level) of the shell's open play.
    static func setting(_ shell: Shell) throws -> FountainSetting {
        try kit.core(shell).playState.setting
    }

    // MARK: Witnesses

    /// The bundled curriculum's entry of level `number` (1 … 100).
    static func entry(_ number: Int) throws -> FountainCurriculumEntry {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        return try Kit.curriculumEntry(curriculum.entries, number)
    }

    /// The certified witness of level `number` as controls: `BesselFountainReplay.actions(for:)` of the entry's
    /// `steps` (every step, then the commit), each action as the presenter's control (`fountain.step [s, d, k]`,
    /// then `play.commit`).
    static func witness(_ number: Int) throws -> [Control] {
        let entry: FountainCurriculumEntry = try entry(number)
        let certified: FountainWitness = FountainWitness(target: entry.target, steps: entry.steps,
                                                         changedSlots: entry.changedSlots,
                                                         raisingSettings: entry.raisingSettings, work: 1,
                                                         contrast: entry.contrast, certificate: nil)
        var out: [Control] = []
        for action in BesselFountainReplay.actions(for: certified) {
            let control: (control: String, values: [Double]) = BesselFountainPresenter.control(for: action)
            out.append((control: control.control, values: control.values))
        }
        return out
    }

    /// Opens level `number` and plays its witness through the shell; the outcome is `level-solved`.
    static func win(_ shell: Shell, _ number: Int) throws {
        try kit.win(shell, number, solvedCode: PuzzleCoreParts.solvedCode, witness: witness)
    }
}
#endif
