// GradientLocksmithShellTest — feature R03-G06-10 T-R03G0610-010, 011 (FR-R03G0610-002, 005; research R3a;
// after `SpiresShellTest` of ColorAlchemySpiresPresenterTests, R03-G05-10, on the shared `ExperienceShellKit` and its
// witness helper, lift S5). The game's part of the presenter and fault tests, kept in its own file so both suites
// (GradientLocksmithPresenterTests and GradientLocksmithFaultTests) share it:
//   - `kit`: the shell kit over the tests' factory `GradientLocksmithExperience.make(id:reduceMotion:reduceFlashing:)`
//     (internal, returns `ExperienceShell<GradientLocksmithPresenter>`), seed 0, issues recorded through Swift
//     Testing;
//   - `firstFree(_:)`: w0, the open level's first free wheel (not fixed, not geared); `nudge`: `lock.turn [w0, 1]`
//     (research R3a; on gl-001 `lock.turn [1, 1]`, which is the level's whole witness: the lock opens only on
//     `play.commit`, so the turn alone leaves the level playing, and a second +1 turn is legal within the budget 5);
//   - `witness(_:)`: the certified witness of level n as controls, the turns of `GradientLocksmithReplay.actions(for:)`
//     as the presenter's controls (`lock.turn [wheel, direction]`,
//     then `play.commit`); `win(_:_:)`: the shared `ExperienceShellKit.win` with that witness and the solved code.
// Read from the bundled curriculum and the shell, never written here. No sleep, no clock, no random source.
#if os(iOS)
import Foundation
import GradientLocksmithCore
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import GradientLocksmithExperience
@testable import GradientLocksmithScene

/// The game's part of the presenter and fault tests: the shell kit, the nudge and the certified witnesses (test
/// only).
@MainActor enum LocksmithShellTest {
    typealias Kit = ExperienceShellKit<GradientLocksmithPresenter>
    typealias Shell = Kit.Shell
    /// One control and its values.
    typealias Control = Kit.Control

    /// The shell kit: the tests' factory, seed 0, issues recorded through Swift Testing.
    static let kit: Kit = Kit(id: GradientLocksmithExperience.id, name: "GradientLocksmithExperience",
                              levelID: { (core: GradientLocksmithExperienceCore) -> String in core.levelID },
                              record: { (text: String) in Issue.record(Comment(rawValue: text)) },
                              make: { (id: ExperienceID, reduceMotion: Bool, reduceFlashing: Bool) -> Shell in
                                  GradientLocksmithExperience.make(id: id, reduceMotion: reduceMotion,
                                                                   reduceFlashing: reduceFlashing)
                              })
    /// The level every shell opens ("gl-001").
    static let openingID: String = GradientLocksmithExperienceCore.firstLevelID
    /// The view size of the pointer cases, points (the input tests' portrait viewport).
    static let viewSize: Vec2 = GradientLocksmithInputTests.viewport
    /// The names of the two backdrop probes.
    static let probeNames: [String] = [GradientLocksmithFrameProbes.topLeft, GradientLocksmithFrameProbes.bottomLeft]
    /// The colour class both probes declare ("dark").
    static let probeClass: String = FrameColorClass.dark.rawValue
    /// The probes the opening check expects.
    static let expectedProbes: PresenterChecks.ExpectedProbes =
        .named(probeNames, colorClass: probeClass, declared: GradientLocksmithFrameProbes.probes)
    /// The memory-isolation switch of the presenter memory suite: `GRADIENT_LOCKSMITH_MEMORY_ISOLATED`.
    static let isolatedKey: String = FootprintCycles.isolatedKey(game: "gradient-locksmith")
    /// The nudge of the shared checks: `lock.turn [w0, 1]` on the open level's first free wheel w0.
    static let nudge: Kit.Nudge = { (shell: Shell) throws -> Control in
        turn(try firstFree(shell), 1)
    }

    // MARK: Wheels

    /// w0: the first free wheel of the shell's open level (research R3a), or a thrown failure.
    static func firstFree(_ shell: Shell) throws -> Int {
        let level: GradientLocksmithLevel = try kit.core(shell).play.level
        guard let wheel = level.freeWheels.first else {
            throw ExperienceShellKitFailure("\(level.id) has no free wheel")
        }
        return wheel
    }

    /// `lock.turn [wheel, direction]`.
    static func turn(_ wheel: Int, _ direction: Int) -> Control {
        (control: "lock.turn", values: [Double(wheel), Double(direction)])
    }

    /// The inverse of a `lock.turn` control: the same wheel, the opposite direction.
    static func back(_ control: Control) throws -> Control {
        try #require(control.control == "lock.turn" && control.values.count == 2, "not a turn: \(control.control)")
        return (control: "lock.turn", values: [control.values[0], -control.values[1]])
    }

    /// The offsets of every wheel in the shell's open play.
    static func offsets(_ shell: Shell) throws -> [Int] {
        try kit.core(shell).playState.offsets.wheels
    }

    // MARK: Witnesses

    /// The bundled curriculum's entry of level `number` (1 … 100).
    static func entry(_ number: Int) throws -> LockCurriculumEntry {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        return try Kit.curriculumEntry(curriculum.entries, number)
    }

    /// The certified witness of level `number` as controls: `GradientLocksmithReplay.actions(for:)` of the entry's
    /// witness (every turn, then the commit), each action as the presenter's control (`lock.turn [w, d]`, then
    /// `play.commit`).
    static func witness(_ number: Int) throws -> [Control] {
        let entry: LockCurriculumEntry = try entry(number)
        let certified: LockWitness = LockWitness(target: entry.target, turns: entry.turns,
                                                 changedWheels: entry.changedWheels,
                                                 openingSettings: entry.openingSettings, work: 1,
                                                 contrast: entry.contrast, certificate: nil)
        var out: [Control] = []
        for action in GradientLocksmithReplay.actions(for: certified) {
            let control: (control: String, values: [Double]) = GradientLocksmithPresenter.control(for: action)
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
