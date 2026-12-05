// RippleClockworkPresenterTests — feature R03-G02-10 T-R03G0210-008 (agent H) (FR-R03G0210-002, 004;
// SC-R03G0210-003; US1; contracts/api.md; after HarmonicHelixPresenterTests of R03-G01-10); shared bodies since
// R03-G05-10 (T-R03G0510-007; research R2, lifts P1/P2: `ExperienceShellKit`, `PresenterChecks`). The shell of the
// one app around `RippleClockworkPresenter` (iOS simulator only), built by the tests' factory
// `RippleClockworkExperience.make(id:reduceMotion:reduceFlashing:)` through `RippleShellTest.kit`:
//   - openingDrawsTheFirstLevel (`PresenterChecks.opening`): seed 0, activate, one live frame on a laid-out render
//     host is non-blank; the core is rc-001 and not solved; the presenter declares exactly the frame probes of
//     `RippleClockworkFrameProbes` (backdrop-top-left and backdrop-bottom-left, both "dark"), each a
//     `FrameColorClass` that the drawn frame shows at its point (the runner's check); the probes hold once rc-001 is
//     won by its certified witness.
//   - aDialTurnAndASelectorShiftChangeTheDigestAsTheBareCore: `dial.turn [0, 1]` through `handle(control:values:)`
//     and `dial.turn [0, −1]` through the port give the digest of the bare engine
//     (`ExperienceEngine<RippleClockworkExperienceCore>`, seed 0) after the same actions; the port's revision grows
//     by one per accepted action. The first level with a ratio selector is rc-041, so rc-001 … rc-040 are won by
//     their certified witnesses (the opening rule opens level n + 1 once n is solved), rc-041 is opened and
//     `selector.shift [0, ±1]` changes the digest exactly as the bare core's.
//   - theSummaryNamesLevelOneAndTheDials: the spoken summary names level 1 and the dials; the port carries it.
//   - everyTierKeepsTheDigest (`PresenterChecks.tiers`): tiers 0 … 3 each draw a non-blank frame and keep the digest;
//     tier 4 is refused with `invalidTier(4, tiers: 4)`.
//   - deactivationLeavesNoLiveGLObject (`PresenterChecks.deactivation`): begin, destroy the host, finish: inactive,
//     the presenter torn down, zero live and zero leaked GL objects in the registry and in the shell's diagnostics.
//   - aMemoryWarningThenCloseLeavesNoLiveGLObject (`PresenterChecks.memoryWarning`): the system memory warning and
//     `shedCaches()` grow no GL object, the next frame is drawn, and the close leaves zero live and zero leaked GL
//     objects.
//   - twelveOpenCloseCyclesStayWithinTwoMiB (SC-003, suite RippleClockworkPresenterMemoryTests,
//     `PresenterChecks.memoryCycles`): 12 open-draw-close cycles, each ending with zero live GL objects; the process
//     footprint (`ProcessMemory.footprint()`) after each cycle is printed as `PROBE presenter-memory cycle=<n>
//     footprint=<bytes>`; the growth from cycle 1 to cycle 12 stays under 2 MiB only when
//     `FootprintCycles.isolatedKey(game: "ripple-clockwork")` (`RIPPLE_CLOCKWORK_MEMORY_ISOLATED`) is "1" (the
//     footprint is process-wide; the regression command runs the memory suites alone with the switch).
// `RippleShellTest` holds the game's part shared with `RippleClockworkFaultTests` (T-R03G0210-009): the kit, the
// nudge and the certified witnesses. Seed 0 everywhere; frames are small (96 × 96 pixels off screen, 128 × 128
// points live). No sleep, no clock, no wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import Foundation
import RippleClockworkCore
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import RippleClockworkExperience
@testable import RippleClockworkScene

/// The game's part of the presenter and fault tests: the shell kit, the nudge and the certified witnesses (test only).
@MainActor enum RippleShellTest {
    typealias Kit = ExperienceShellKit<RippleClockworkPresenter>
    typealias Shell = Kit.Shell
    typealias Bare = Kit.Bare
    /// One control and its values.
    typealias Control = Kit.Control

    /// The shell kit: the tests' factory, seed 0, issues recorded through Swift Testing.
    static let kit: Kit = Kit(id: RippleClockworkExperience.id, name: "RippleClockworkExperience",
                              levelID: { (core: RippleClockworkExperienceCore) -> String in core.levelID },
                              record: { (text: String) in Issue.record(Comment(rawValue: text)) },
                              make: { (id: ExperienceID, reduceMotion: Bool, reduceFlashing: Bool) -> Shell in
                                  RippleClockworkExperience.make(id: id, reduceMotion: reduceMotion,
                                                                 reduceFlashing: reduceFlashing)
                              })
    /// The canvas size handed to `handlePointer`, points (the input tests' phone viewport).
    static let viewSize: Vec2 = Vec2(390, 844)
    /// The first catalog level with a ratio selector (rc-041; rc-001 … rc-040 have none).
    static let selectorLevel: Int = 41
    /// The level every shell opens.
    static let openingID: String = "rc-001"
    /// The names of the two backdrop probes.
    static let probeNames: [String] = ["backdrop-top-left", "backdrop-bottom-left"]
    /// The colour class both probes declare.
    static let probeClass: String = FrameColorClass.dark.rawValue
    /// The probes the opening check expects.
    static let expectedProbes: PresenterChecks.ExpectedProbes =
        .named(probeNames, colorClass: probeClass, declared: RippleClockworkFrameProbes.probes)
    /// The first turn of the shared checks: `dial.turn [0, 1]` (dial 0 of rc-001, one step forward).
    static let turn: Control = (control: "dial.turn", values: [0, 1])
    /// The nudge of the shared checks: ``turn``.
    static let nudge: Kit.Nudge = { (_: Shell) throws -> Control in turn }
    /// The memory-isolation switch of the presenter memory suite: "RIPPLE_CLOCKWORK_MEMORY_ISOLATED".
    static let isolatedKey: String = FootprintCycles.isolatedKey(game: "ripple-clockwork")

    // MARK: Witnesses

    /// The bundled curriculum's entry of level `number` (1 … 100).
    static func entry(_ number: Int) throws -> ClockCurriculumEntry {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let index: Int = number - 1
        try #require(index >= 0 && index < curriculum.entries.count, "no curriculum entry \(number)")
        return curriculum.entries[index]
    }

    /// The certified witness of level `number` as controls: each catalog move as `dial.turn` (a control below the
    /// dial count) or `selector.shift` (the selectors after the dials), then `play.commit` (research R3a's w).
    static func witness(_ number: Int) throws -> [Control] {
        let entry: ClockCurriculumEntry = try entry(number)
        let dials: Int = entry.level.dials.count
        var out: [Control] = []
        for move in entry.moves {
            if move.control < dials {
                out.append((control: "dial.turn", values: [Double(move.control), Double(move.delta)]))
            } else {
                out.append((control: "selector.shift", values: [Double(move.control - dials), Double(move.delta)]))
            }
        }
        out.append((control: "play.commit", values: []))
        return out
    }

    /// `level.open [n]` and the witness of n for n = 1 … `last`, then `level.open [last + 1]` when it is a catalog
    /// level: the controls that reach level `last + 1` by the opening rule.
    static func winsThrough(_ last: Int) throws -> [Control] {
        var out: [Control] = []
        for number in 1...last {
            out.append((control: "level.open", values: [Double(number)]))
            out.append(contentsOf: try witness(number))
        }
        if last < 100 { out.append((control: "level.open", values: [Double(last + 1)])) }
        return out
    }

    /// Opens level `number` and plays its witness through the shell; the outcome is `level-solved`.
    static func win(_ shell: Shell, _ number: Int) throws {
        let label: String = "win \(number)"
        kit.send(shell, [(control: "level.open", values: [Double(number)])], label: label)
        kit.send(shell, try witness(number), label: label)
        #expect(shell.engine.outcome?.code == RippleClockworkExperienceCore.solvedCode,
                "\(label): outcome \(shell.engine.outcome?.code ?? "none")")
    }

    /// The control of a play action of the input controller (the tick is the engine's, not the controller's).
    static func control(_ action: RippleClockworkAction) -> Control {
        switch action {
        case .turn(let dial, let by, _): return (control: "dial.turn", values: [Double(dial), Double(by)])
        case .set(let dial, let step, _): return (control: "dial.set", values: [Double(dial), Double(step)])
        case .shift(let selector, let by, _):
            return (control: "selector.shift", values: [Double(selector), Double(by)])
        case .undo: return (control: "play.undo", values: [])
        case .redo: return (control: "play.redo", values: [])
        case .restart: return (control: "play.restart", values: [])
        case .commit: return (control: "play.commit", values: [])
        }
    }
}

/// The presenter of Ripple Clockwork inside the one app's shell (SC-R03G0210-003): first frame and probes, controls
/// against the bare core, the summary, the tiers, teardown and the memory warning.
@Suite(.serialized) @MainActor struct RippleClockworkPresenterTests {
    /// The open-close cycles of SC-003.
    static let cycles: Int = 12
    /// The footprint growth bound of SC-003: 2 MiB.
    static let memoryBound: Int = 2 * 1_048_576
    /// Whether the footprint bound applies (the memory suites run alone).
    static var isolated: Bool { ProcessInfo.processInfo.environment[RippleShellTest.isolatedKey] == "1" }

    /// The shell kit.
    let kit: RippleShellTest.Kit = RippleShellTest.kit

    // MARK: - First frame and probes

    @Test func openingDrawsTheFirstLevel() async throws {
        try await PresenterChecks.opening(kit, openingID: RippleShellTest.openingID,
                                          solvedCode: RippleClockworkExperienceCore.solvedCode,
                                          probes: RippleShellTest.expectedProbes, win: RippleShellTest.win)
    }

    // MARK: - Controls

    @Test func aDialTurnAndASelectorShiftChangeTheDigestAsTheBareCore() async throws {
        let shell: RippleShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
        let opening: String = try kit.digest(shell)
        let bareOpening: String = try await kit.bareDigest([])
        #expect(opening == bareOpening, "the opening equals the bare core's")

        // A dial turn on rc-001, through the shell and through the port.
        let turn: RippleShellTest.Control = RippleShellTest.turn
        let back: RippleShellTest.Control = (control: "dial.turn", values: [0, -1])
        let revision: Int = shell.port.revision
        kit.send(shell, [turn], label: "handle")
        let turned: String = try kit.digest(shell)
        #expect(turned != opening, "an accepted turn changes the digest")
        let bareTurned: String = try await kit.bareDigest([turn])
        #expect(turned == bareTurned, "the turn equals the bare core's")
        #expect(shell.port.revision == revision + 1, "one revision per accepted action")
        let viaPort: ActionResult = shell.port.send(back.control, back.values)
        #expect(viaPort == .accepted, "the port's turn: \(viaPort.code)")
        let returned: String = try kit.digest(shell)
        let bareReturned: String = try await kit.bareDigest([turn, back])
        #expect(returned == bareReturned, "the port's turn equals the bare core's")
        #expect(kit.nonBlank(try kit.still(host)), "the frame after the turns is blank")

        // A selector shift on rc-041, reached by the certified wins of rc-001 … rc-040.
        try shell.reset()
        let reach: [RippleShellTest.Control] = try RippleShellTest.winsThrough(RippleShellTest.selectorLevel - 1)
        kit.send(shell, reach, label: "reach rc-041")
        let level: RippleClockworkLevel = try kit.core(shell).play.level
        #expect(level.id == "rc-041", "opened \(level.id)")
        let selector: RatioSelector = try #require(level.ratios.first, "rc-041 has a ratio selector")
        let by: Double = selector.start > 0 ? -1 : 1
        let shift: RippleShellTest.Control = (control: "selector.shift", values: [0, by])
        let reached: String = try kit.digest(shell)
        let bareReached: String = try await kit.bareDigest(reach)
        #expect(reached == bareReached, "rc-041 equals the bare core's")
        let shiftRevision: Int = shell.port.revision
        let shifted: ActionResult = shell.port.send(shift.control, shift.values)
        #expect(shifted == .accepted, "the port's shift: \(shifted.code)")
        #expect(shell.port.revision == shiftRevision + 1, "one revision for the shift")
        let afterShift: String = try kit.digest(shell)
        #expect(afterShift != reached, "an accepted shift changes the digest")
        let bareShifted: String = try await kit.bareDigest(reach + [shift])
        #expect(afterShift == bareShifted, "the shift equals the bare core's")
        #expect(kit.nonBlank(try kit.still(host)), "the frame after the shift is blank")
        try kit.close(shell, host, label: "dial and selector")
    }

    @Test func theSummaryNamesLevelOneAndTheDials() async throws {
        let shell: RippleShellTest.Shell = try await kit.open()
        let summary: String = shell.accessibilitySummary
        let lower: String = summary.lowercased()
        #expect(lower.contains("level 1"), "summary: \(summary)")
        #expect(lower.contains("dial"), "summary: \(summary)")
        #expect(shell.port.summary == summary, "the port carries the summary")
        let host: RenderHost = try kit.offscreenHost(shell)
        try kit.close(shell, host, label: "summary")
    }

    // MARK: - Tiers

    @Test func everyTierKeepsTheDigest() async throws {
        try await PresenterChecks.tiers(kit, nudge: RippleShellTest.nudge,
                                        coreTier: { (core: RippleClockworkExperienceCore) -> Int in
                                            core.qualityTier
                                        })
    }

    // MARK: - Teardown and memory (SC-003)

    @Test func deactivationLeavesNoLiveGLObject() async throws {
        try await PresenterChecks.deactivation(kit)
    }

    @Test func aMemoryWarningThenCloseLeavesNoLiveGLObject() async throws {
        try await PresenterChecks.memoryWarning(kit, nudge: RippleShellTest.nudge)
    }
}

/// SC-003 in a suite of its own, so the regression command can run it alone in the isolated memory process
/// (`RippleClockworkExperienceTests/RippleClockworkPresenterMemoryTests`; a test id finer than a class is refused).
@Suite(.serialized) @MainActor struct RippleClockworkPresenterMemoryTests {
    /// The open-close cycles of SC-003.
    static let cycles: Int = RippleClockworkPresenterTests.cycles
    /// The footprint growth bound of SC-003: 2 MiB.
    static let memoryBound: Int = RippleClockworkPresenterTests.memoryBound
    /// Whether the footprint bound applies (the memory suites run alone).
    static var isolated: Bool { RippleClockworkPresenterTests.isolated }

    @Test func twelveOpenCloseCyclesStayWithinTwoMiB() async throws {
        try await PresenterChecks.memoryCycles(RippleShellTest.kit, nudge: RippleShellTest.nudge,
                                               cycles: Self.cycles, bound: Self.memoryBound,
                                               isolatedKey: RippleShellTest.isolatedKey)
    }
}
#endif
