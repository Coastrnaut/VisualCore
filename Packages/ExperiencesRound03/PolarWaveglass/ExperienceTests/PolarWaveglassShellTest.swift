// PolarWaveglassShellTest — feature R03-G09-10 T-R03G0910-024 (agent E) (FR-R03G0910-002, 004; after
// `PrismShellTest` of PhasePrismShellTest, R03-G08-10, on the shared `ExperienceShellKit` and its witness helper,
// lift S5). The game's part of the presenter and fault tests, kept in its own file so both suites
// (PolarWaveglassPresenterTests and PolarWaveglassFaultTests) share it:
//   - `kit`: the shell kit over the tests' factory `PolarWaveglassExperience.make(id:reduceMotion:reduceFlashing:)`
//     (internal, returns `ExperienceShell<PolarWaveglassPresenter>`), seed 0, one engine step before each action
//     (`actionGap` 1, C6), issues recorded through Swift Testing;
//   - `firstMove(_:)`: f, the open level's first certified witness move (the scenarios' nudge rule: the curriculum
//     entry's `moves`); `nudge`: f as the presenter's control `polar.<dial> [lens, direction]` (on pw-001
//     `polar.twist [0, -1]`, twist 2 → 1: the rim is judged only on `play.commit`, so the move alone leaves the
//     level playing, and its inverse `polar.twist [0, 1]` is legal within the budget 6);
//   - `back(_:)`: the inverse of a dial control, the same lens and dial and the opposite direction;
//   - `witness(_:)`: the certified witness of level n as controls, the actions of
//     `PolarWaveglassReplay.actions(for:)` of the entry's `moves` as the presenter's controls
//     (`PolarWaveglassPresenter.control(for:)`: one dial control per move, then `play.commit`); `win(_:_:)`: the
//     shared `ExperienceShellKit.win` with that witness and the solved code.
// Read from the bundled curriculum and the shell, never written here. No sleep, no clock, no random source.
#if os(iOS)
import Foundation
import PolarWaveglassCore
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import PolarWaveglassExperience
@testable import PolarWaveglassScene

/// The game's part of the presenter and fault tests: the shell kit, the nudge and the certified witnesses (test
/// only).
@MainActor enum PolarShellTest {
    typealias Kit = ExperienceShellKit<PolarWaveglassPresenter>
    typealias Shell = Kit.Shell
    /// One control and its values.
    typealias Control = Kit.Control

    /// The shell kit: the tests' factory, seed 0, issues recorded through Swift Testing; one engine step before each
    /// action it sends (`actionGap` 1: the play takes one action per tick, a tick after its last, as the app's frames
    /// give it; R03-G08-10 lift C6).
    static let kit: Kit = Kit(id: PolarWaveglassExperience.id, name: "PolarWaveglassExperience", actionGap: 1,
                              levelID: { (core: PolarWaveglassExperienceCore) -> String in core.levelID },
                              record: { (text: String) in Issue.record(Comment(rawValue: text)) },
                              make: { (id: ExperienceID, reduceMotion: Bool, reduceFlashing: Bool) -> Shell in
                                  PolarWaveglassExperience.make(id: id, reduceMotion: reduceMotion,
                                                                reduceFlashing: reduceFlashing)
                              })
    /// The level every shell opens ("pw-001").
    static let openingID: String = PolarWaveglassExperienceCore.firstLevelID
    /// The view size of the pointer cases, points (the input tests' portrait viewport).
    static let viewSize: Vec2 = PolarWaveglassInputTests.viewport
    /// The names of the two backdrop probes.
    static let probeNames: [String] = [PolarWaveglassFrameProbes.topLeft, PolarWaveglassFrameProbes.bottomLeft]
    /// The colour class both probes declare ("dark").
    static let probeClass: String = FrameColorClass.dark.rawValue
    /// The probes the opening check expects.
    static let expectedProbes: PresenterChecks.ExpectedProbes =
        .named(probeNames, colorClass: probeClass, declared: PolarWaveglassFrameProbes.probes)
    /// The memory-isolation switch of the presenter memory suite: `POLAR_WAVEGLASS_MEMORY_ISOLATED`.
    static let isolatedKey: String = FootprintCycles.isolatedKey(game: "polar-waveglass")
    /// The nudge of the shared checks: f, the open level's first witness move, as `polar.<dial> [lens, direction]`.
    static let nudge: Kit.Nudge = { (shell: Shell) throws -> Control in
        command(try firstMove(shell))
    }

    // MARK: Moves

    /// f: the first certified witness move of the shell's open level, or a thrown failure.
    static func firstMove(_ shell: Shell) throws -> PolarWaveglassPuzzle.Move {
        let core: PolarWaveglassExperienceCore = try kit.core(shell)
        let id: String = core.levelID
        for entry in core.session.catalog.entries where entry.level.id == id {
            guard let first = entry.moves.first else {
                throw ExperienceShellKitFailure("\(id) has an empty witness")
            }
            return first
        }
        throw ExperienceShellKitFailure("\(id) is not in the catalog")
    }

    /// `polar.<dial> [lens, direction]`.
    static func dial(_ dial: PolarDial, lens: Int, direction: Int) -> Control {
        (control: "polar." + dial.rawValue, values: [Double(lens), Double(direction)])
    }

    /// A move as the presenter's control: ``dial(_:lens:direction:)`` of its lens, dial and direction.
    static func command(_ move: PolarWaveglassPuzzle.Move) -> Control {
        dial(move.variable.dial, lens: move.variable.lens, direction: move.direction)
    }

    /// The inverse of a dial control (`polar.petals`, `polar.amplitude` or `polar.twist`): the same lens and dial, the
    /// opposite direction.
    static func back(_ control: Control) throws -> Control {
        let message: String = "not a dial move: \(control.control) \(control.values)"
        try #require(PolarWaveglassPresenter.moveControls.contains(control.control) && control.values.count == 2,
                     Comment(rawValue: message))
        return (control: control.control, values: [control.values[0], -control.values[1]])
    }

    /// The setting (every lens's petals, amplitude and twist) of the shell's open play.
    static func setting(_ shell: Shell) throws -> PolarSetting {
        try kit.core(shell).playState.setting
    }

    // MARK: Witnesses

    /// The bundled curriculum's entry of level `number` (1 … 100), through the process's catalog cache.
    static func entry(_ number: Int) throws -> PolarCurriculumEntry {
        let curriculum: PolarCurriculum = try PolarWaveglassGame.loadCatalog()
        return try Kit.curriculumEntry(curriculum.entries, number)
    }

    /// The certified witness of level `number` as controls: `PolarWaveglassReplay.actions(for:)` of the entry's
    /// `moves` (every move, then the commit), each action as the presenter's control (`polar.<dial> [i, k]`, then
    /// `play.commit`).
    static func witness(_ number: Int) throws -> [Control] {
        let entry: PolarCurriculumEntry = try entry(number)
        let certified: PolarWitness = PolarWitness(target: entry.target, moves: entry.moves,
                                                   changedVariables: entry.changedVariables,
                                                   solutionCount: entry.solutionCount, work: 1,
                                                   contrast: entry.contrast, certificate: nil,
                                                   contradictsFlag: false)
        var out: [Control] = []
        for action in PolarWaveglassReplay.actions(for: certified) {
            let control: (control: String, values: [Double]) = PolarWaveglassPresenter.control(for: action)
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
