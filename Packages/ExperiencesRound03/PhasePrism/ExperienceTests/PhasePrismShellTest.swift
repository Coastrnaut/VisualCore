// PhasePrismShellTest — feature R03-G08-10 T-R03G0810-019 (agent H) (FR-R03G0810-002, 004, 005; after
// `FountainShellTest` of BesselFountainPresenterTests, R03-G07-10, on the shared `ExperienceShellKit` and its witness
// helper, lift S5). The game's part of the presenter and fault tests, kept in its own file so both suites
// (PhasePrismPresenterTests and PhasePrismFaultTests) share it:
//   - `kit`: the shell kit over the tests' factory `PhasePrismExperience.make(id:reduceMotion:reduceFlashing:)`
//     (internal, returns `ExperienceShell<PhasePrismPresenter>`), seed 0, issues recorded through Swift Testing;
//   - `firstMove(_:)`: f, the open level's first certified witness move (the scenarios' nudge rule: the curriculum
//     entry's `moves`), and `nudgeChamber(_:)` its chamber when f turns a chamber's phase dial; `nudge`: f as the
//     presenter's control (`prism.phase [c, direction]` for a chamber dial, `prism.harmonic [p, direction]` for a
//     packet's harmonic dial; on pp-001 `prism.phase [0, 1]`, which is the level's whole witness: the crystal is judged
//     only on `play.commit`, so the move alone leaves the level playing, and its inverse `prism.phase [0, -1]` is
//     legal within the budget 5);
//   - `back(_:)`: the inverse of a move control, the same dial and the opposite direction;
//   - `witness(_:)`: the certified witness of level n as controls, the actions of `PhasePrismReplay.actions(for:)` of
//     the entry's `moves` as the presenter's controls (`PhasePrismPresenter.control(for:)`: one move control per
//     move, then `play.commit`); `win(_:_:)`: the shared `ExperienceShellKit.win` with that witness and the solved
//     code.
// Read from the bundled curriculum and the shell, never written here. No sleep, no clock, no random source.
#if os(iOS)
import Foundation
import PhasePrismCore
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import PhasePrismExperience
@testable import PhasePrismScene

/// The game's part of the presenter and fault tests: the shell kit, the nudge and the certified witnesses (test
/// only).
@MainActor enum PrismShellTest {
    typealias Kit = ExperienceShellKit<PhasePrismPresenter>
    typealias Shell = Kit.Shell
    /// One control and its values.
    typealias Control = Kit.Control

    /// The shell kit: the tests' factory, seed 0, issues recorded through Swift Testing; one engine step before each
    /// action it sends (`actionGap` 1: the play takes one action per tick, a tick after its last, as the app's frames
    /// give it; R03-G08-10 lift C6).
    static let kit: Kit = Kit(id: PhasePrismExperience.id, name: "PhasePrismExperience", actionGap: 1,
                              levelID: { (core: PhasePrismExperienceCore) -> String in core.levelID },
                              record: { (text: String) in Issue.record(Comment(rawValue: text)) },
                              make: { (id: ExperienceID, reduceMotion: Bool, reduceFlashing: Bool) -> Shell in
                                  PhasePrismExperience.make(id: id, reduceMotion: reduceMotion,
                                                            reduceFlashing: reduceFlashing)
                              })
    /// The level every shell opens ("pp-001").
    static let openingID: String = PhasePrismExperienceCore.firstLevelID
    /// The view size of the pointer cases, points (the input tests' portrait viewport).
    static let viewSize: Vec2 = PhasePrismInputTests.viewport
    /// The names of the two backdrop probes.
    static let probeNames: [String] = [PhasePrismFrameProbes.topLeft, PhasePrismFrameProbes.bottomLeft]
    /// The colour class both probes declare ("dark").
    static let probeClass: String = FrameColorClass.dark.rawValue
    /// The probes the opening check expects.
    static let expectedProbes: PresenterChecks.ExpectedProbes =
        .named(probeNames, colorClass: probeClass, declared: PhasePrismFrameProbes.probes)
    /// The memory-isolation switch of the presenter memory suite: `PHASE_PRISM_MEMORY_ISOLATED`.
    static let isolatedKey: String = FootprintCycles.isolatedKey(game: "phase-prism")
    /// The nudge of the shared checks: f, the open level's first witness move, as `prism.phase [c, direction]` or
    /// `prism.harmonic [p, direction]`.
    static let nudge: Kit.Nudge = { (shell: Shell) throws -> Control in
        command(try firstMove(shell))
    }

    // MARK: Moves

    /// f: the first certified witness move of the shell's open level, or a thrown failure.
    static func firstMove(_ shell: Shell) throws -> PrismMove {
        let core: PhasePrismExperienceCore = try kit.core(shell)
        let id: String = core.levelID
        for entry in core.session.catalog.entries where entry.level.id == id {
            guard let first = entry.moves.first else {
                throw ExperienceShellKitFailure("\(id) has an empty witness")
            }
            return first
        }
        throw ExperienceShellKitFailure("\(id) is not in the catalog")
    }

    /// c: the chamber of f, the open level's first witness move, or a thrown failure when f turns a harmonic dial.
    static func nudgeChamber(_ shell: Shell) throws -> Int {
        switch try firstMove(shell).variable {
        case .chamber(let chamber):
            return chamber
        case .harmonic(let packet):
            throw ExperienceShellKitFailure("the first witness move turns packet \(packet)'s harmonic dial")
        }
    }

    /// `prism.phase [chamber, direction]`.
    static func phase(_ chamber: Int, _ direction: Int) -> Control {
        (control: "prism.phase", values: [Double(chamber), Double(direction)])
    }

    /// `prism.harmonic [packet, direction]`.
    static func harmonic(_ packet: Int, _ direction: Int) -> Control {
        (control: "prism.harmonic", values: [Double(packet), Double(direction)])
    }

    /// A move as the presenter's control: ``phase(_:_:)`` of a chamber dial, ``harmonic(_:_:)`` of a packet's dial.
    static func command(_ move: PrismMove) -> Control {
        switch move.variable {
        case .chamber(let chamber):
            return phase(chamber, move.direction)
        case .harmonic(let packet):
            return harmonic(packet, move.direction)
        }
    }

    /// The inverse of a move control (`prism.phase` or `prism.harmonic`): the same dial, the opposite direction.
    static func back(_ control: Control) throws -> Control {
        try #require(PhasePrismPresenter.moveControls.contains(control.control) && control.values.count == 2,
                     "not a move: \(control.control)")
        return (control: control.control, values: [control.values[0], -control.values[1]])
    }

    /// The setting (every chamber's phase and every packet's harmonic) of the shell's open play.
    static func setting(_ shell: Shell) throws -> PrismSetting {
        try kit.core(shell).playState.setting
    }

    // MARK: Witnesses

    /// The bundled curriculum's entry of level `number` (1 … 100).
    static func entry(_ number: Int) throws -> PrismCurriculumEntry {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        return try Kit.curriculumEntry(curriculum.entries, number)
    }

    /// The certified witness of level `number` as controls: `PhasePrismReplay.actions(for:)` of the entry's `moves`
    /// (every move, then the commit), each action as the presenter's control (`prism.phase [c, k]` or
    /// `prism.harmonic [p, k]`, then `play.commit`).
    static func witness(_ number: Int) throws -> [Control] {
        let entry: PrismCurriculumEntry = try entry(number)
        let certified: PrismWitness = PrismWitness(target: entry.target, moves: entry.moves,
                                                   changedVariables: entry.changedVariables,
                                                   solutionCount: entry.solutionCount, work: 1,
                                                   contrast: entry.contrast, certificate: nil,
                                                   contradictsFlag: false)
        var out: [Control] = []
        for action in PhasePrismReplay.actions(for: certified) {
            let control: (control: String, values: [Double]) = PhasePrismPresenter.control(for: action)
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
