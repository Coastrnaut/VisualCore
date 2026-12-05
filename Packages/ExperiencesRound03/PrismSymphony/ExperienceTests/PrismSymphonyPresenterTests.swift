// PrismSymphonyPresenterTests — feature R03-G03-10 T-R03G0310-007 (agent G) (FR-R03G0310-002, 004;
// SC-R03G0310-003; US1; contracts/api.md; after RippleClockworkPresenterTests of R03-G02-10); shared bodies since
// R03-G05-10 (T-R03G0510-007, research R2 P1/P2). The shell of the one app around `PrismSymphonyPresenter` (iOS
// simulator only), built by the tests' factory `PrismSymphonyExperience.make(id:reduceMotion:reduceFlashing:)`
// through `PrismShellTest.kit` (the shared `ExperienceShellKit`):
//   - openingDrawsTheFirstLevel (`PresenterChecks.opening`): seed 0, activate, one live frame on a laid-out render
//     host is non-blank; the core is ps-001 and not solved; the presenter declares exactly the frame probes of
//     `PrismSymphonyFrameProbes` (backdrop-top-left and backdrop-bottom-left, both "dark"), each a `FrameColorClass`
//     that the drawn frame shows at its point (the runner's check); the probes hold once ps-001 is won by its
//     certified witness.
//   - aPrismTurnAndAPrismSetChangeTheDigestAsTheBareCore: `prism.turn [p, 1]` through `handle(control:values:)` and
//     `prism.turn [p, −1]` through the port, then `prism.set [p, i]` through the port (p the first adjustable prism
//     of ps-001, i two places past its current index round its allowed list), each give the digest of the bare
//     engine (`ExperienceEngine<PrismSymphonyExperienceCore>`, seed 0) after the same actions; every accepted
//     action changes the digest and grows the port's revision by one.
//   - theSummaryNamesLevelOneTheVoicesAndTheirHues: the spoken summary names level 1, the voices and their hues
//     (the words "level 1", "voice" and "hue"); the port carries it.
//   - everyTierKeepsTheDigest (`PresenterChecks.tiers`): tiers 0 … 3 each draw a non-blank frame and keep the
//     digest; tier 4 is refused with `invalidTier(4, tiers: 4)`.
//   - deactivationLeavesNoLiveGLObject (`PresenterChecks.deactivation`): begin, destroy the host, finish: inactive,
//     the presenter torn down, zero live and zero leaked GL objects in the registry and in the shell's diagnostics.
//   - aMemoryWarningThenCloseLeavesNoLiveGLObject (`PresenterChecks.memoryWarning`): the system memory warning and
//     `shedCaches()` grow no GL object, the next frame is drawn, and the close leaves zero live and zero leaked GL
//     objects.
//   - twelveOpenCloseCyclesStayWithinTwoMiB (SC-003, `PresenterChecks.memoryCycles`, suite
//     PrismSymphonyPresenterMemoryTests): 12 open-draw-close cycles, each ending with zero live GL objects; the
//     process footprint (`ProcessMemory.footprint()`) after each cycle is printed as `PROBE presenter-memory
//     cycle=<n> footprint=<bytes>`; the growth from cycle 1 to cycle 12 stays under 2 MiB only when
//     `FootprintCycles.isolatedKey(game: "prism-symphony")` ("PRISM_SYMPHONY_MEMORY_ISOLATED") is "1" (the
//     footprint is process-wide; the regression command runs the memory suites alone with the switch).
// `PrismShellTest` holds the kit and the game's helpers shared with `PrismSymphonyFaultTests` (T-R03G0310-008). Seed
// 0 everywhere; frames are small (96 × 96 pixels off screen, 128 × 128 points live). No sleep, no clock, no
// wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import Foundation
import PrismSymphonyCore
import PrismSymphonyScene
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import PrismSymphonyExperience

/// The game's part of the presenter and fault tests: the shell kit, the prism helpers and the certified witnesses
/// (test only).
@MainActor enum PrismShellTest {
    typealias Kit = ExperienceShellKit<PrismSymphonyPresenter>
    typealias Shell = Kit.Shell
    /// One control and its values.
    typealias Control = Kit.Control

    /// The shell kit: the tests' factory, seed 0, issues recorded through Swift Testing.
    static let kit: Kit = Kit(id: PrismSymphonyExperience.id, name: "PrismSymphonyExperience",
                              levelID: { (core: PrismSymphonyExperienceCore) -> String in core.levelID },
                              record: { (text: String) in Issue.record(Comment(rawValue: text)) },
                              make: { (id: ExperienceID, reduceMotion: Bool, reduceFlashing: Bool) -> Shell in
                                  PrismSymphonyExperience.make(id: id, reduceMotion: reduceMotion,
                                                               reduceFlashing: reduceFlashing)
                              })
    /// The canvas size handed to `handlePointer`, points (the input tests' phone viewport).
    static let viewSize: Vec2 = PrismSymphonyInputTests.viewport
    /// The level every shell opens.
    static let openingID: String = "ps-001"
    /// The names of the two backdrop probes.
    static let probeNames: [String] = ["backdrop-top-left", "backdrop-bottom-left"]
    /// The colour class both probes declare.
    static let probeClass: String = FrameColorClass.dark.rawValue
    /// The probes the opening check expects.
    static let expectedProbes: PresenterChecks.ExpectedProbes =
        .named(probeNames, colorClass: probeClass, declared: PrismSymphonyFrameProbes.probes)
    /// The nudge of the shared checks: `prism.turn [p, 1]` on the shell's first adjustable prism p.
    static let nudge: Kit.Nudge = { (shell: Shell) throws -> Control in
        turn(try firstAdjustable(shell), by: 1)
    }
    /// The memory-isolation switch of the presenter memory suite: "PRISM_SYMPHONY_MEMORY_ISOLATED".
    static let isolatedKey: String = FootprintCycles.isolatedKey(game: "prism-symphony")

    // MARK: Prisms

    /// The first adjustable prism of the shell's open level, or a recorded issue.
    static func firstAdjustable(_ shell: Shell) throws -> Int {
        let level: PrismSymphonyLevel = try kit.core(shell).play.level
        return try #require(level.adjustablePrisms.first, "\(level.id) has an adjustable prism")
    }

    /// The turn of prism `prism` by `by` places.
    static func turn(_ prism: Int, by: Int) -> Control {
        (control: "prism.turn", values: [Double(prism), Double(by)])
    }

    // MARK: Witnesses

    /// The bundled curriculum's entry of level `number` (1 … 100).
    static func entry(_ number: Int) throws -> PrismCurriculumEntry {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let index: Int = number - 1
        try #require(index >= 0 && index < curriculum.entries.count, "no curriculum entry \(number)")
        return curriculum.entries[index]
    }

    /// The certified witness of level `number` as controls: each catalog turn as `prism.turn [prism, delta]`, then
    /// `play.commit` (the actions of `PrismSymphonyReplay.turnActions(for:)`, the tick the engine's).
    static func witness(_ number: Int) throws -> [Control] {
        let entry: PrismCurriculumEntry = try entry(number)
        var out: [Control] = []
        for move in entry.turns {
            out.append(turn(move.prism, by: move.delta))
        }
        out.append((control: "play.commit", values: []))
        return out
    }

    /// Opens level `number` and plays its witness through the shell; the outcome is `level-solved`.
    static func win(_ shell: Shell, _ number: Int) throws {
        let label: String = "win \(number)"
        kit.send(shell, [(control: "level.open", values: [Double(number)])], label: label)
        kit.send(shell, try witness(number), label: label)
        #expect(shell.engine.outcome?.code == PrismSymphonyExperienceCore.solvedCode,
                "\(label): outcome \(shell.engine.outcome?.code ?? "none")")
    }

    /// The control of a play action of the input controller (the tick is the engine's, not the controller's).
    static func control(_ action: PrismSymphonyAction) -> Control {
        switch action {
        case .turn(let prism, let by, _): return turn(prism, by: by)
        case .set(let prism, let index, _): return (control: "prism.set", values: [Double(prism), Double(index)])
        case .undo: return (control: "play.undo", values: [])
        case .redo: return (control: "play.redo", values: [])
        case .restart: return (control: "play.restart", values: [])
        case .commit: return (control: "play.commit", values: [])
        }
    }
}

/// The presenter of Prism Symphony inside the one app's shell (SC-R03G0310-003): first frame and probes, controls
/// against the bare core, the summary, the tiers, teardown and the memory warning.
@Suite(.serialized) @MainActor struct PrismSymphonyPresenterTests {
    /// The open-close cycles of SC-003.
    static let cycles: Int = 12
    /// The footprint growth bound of SC-003: 2 MiB.
    static let memoryBound: Int = 2 * 1_048_576

    /// The shell kit.
    let kit: PrismShellTest.Kit = PrismShellTest.kit

    // MARK: - First frame and probes

    @Test func openingDrawsTheFirstLevel() async throws {
        try await PresenterChecks.opening(kit, openingID: PrismShellTest.openingID,
                                          solvedCode: PrismSymphonyExperienceCore.solvedCode,
                                          probes: PrismShellTest.expectedProbes, win: PrismShellTest.win)
    }

    // MARK: - Controls

    @Test func aPrismTurnAndAPrismSetChangeTheDigestAsTheBareCore() async throws {
        let shell: PrismShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
        let opening: String = try kit.digest(shell)
        let bareOpening: String = try await kit.bareDigest([])
        #expect(opening == bareOpening, "the opening equals the bare core's")

        // A prism turn on ps-001, through the shell and through the port.
        let prism: Int = try PrismShellTest.firstAdjustable(shell)
        let turn: PrismShellTest.Control = PrismShellTest.turn(prism, by: 1)
        let back: PrismShellTest.Control = PrismShellTest.turn(prism, by: -1)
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
        #expect(returned != turned, "the turn back changes the digest (a move is spent)")
        let bareReturned: String = try await kit.bareDigest([turn, back])
        #expect(returned == bareReturned, "the port's turn equals the bare core's")
        #expect(kit.nonBlank(try kit.still(host)), "the frame after the turns is blank")

        // A prism set two places round the allowed list, through the port.
        let core: PrismSymphonyExperienceCore = try kit.core(shell)
        let allowed: Int = core.play.level.prisms[prism].allowed.count
        let current: Int = core.playState.settings.indices[prism]
        let target: Int = (current + min(2, allowed - 1)) % allowed
        #expect(target != current, "the set moves prism \(prism) from \(current)")
        let set: PrismShellTest.Control = (control: "prism.set", values: [Double(prism), Double(target)])
        let setRevision: Int = shell.port.revision
        let setResult: ActionResult = shell.port.send(set.control, set.values)
        #expect(setResult == .accepted, "the port's set: \(setResult.code)")
        #expect(shell.port.revision == setRevision + 1, "one revision for the set")
        let afterSet: String = try kit.digest(shell)
        #expect(afterSet != returned, "an accepted set changes the digest")
        let bareSet: String = try await kit.bareDigest([turn, back, set])
        #expect(afterSet == bareSet, "the set equals the bare core's")
        let setCore: PrismSymphonyExperienceCore = try kit.core(shell)
        #expect(setCore.playState.settings.indices[prism] == target, "prism \(prism) is at index \(target)")
        #expect(kit.nonBlank(try kit.still(host)), "the frame after the set is blank")
        try kit.close(shell, host, label: "turn and set")
    }

    @Test func theSummaryNamesLevelOneTheVoicesAndTheirHues() async throws {
        let shell: PrismShellTest.Shell = try await kit.open()
        let summary: String = shell.accessibilitySummary
        let lower: String = summary.lowercased()
        #expect(lower.contains("level 1"), "summary: \(summary)")
        #expect(lower.contains("voice"), "summary: \(summary)")
        #expect(lower.contains("hue"), "summary: \(summary)")
        #expect(shell.port.summary == summary, "the port carries the summary")
        let host: RenderHost = try kit.offscreenHost(shell)
        try kit.close(shell, host, label: "summary")
    }

    // MARK: - Tiers

    @Test func everyTierKeepsTheDigest() async throws {
        try await PresenterChecks.tiers(kit, nudge: PrismShellTest.nudge,
                                        coreTier: { (core: PrismSymphonyExperienceCore) -> Int in
                                            core.qualityTier
                                        })
    }

    // MARK: - Teardown and memory (SC-003)

    @Test func deactivationLeavesNoLiveGLObject() async throws {
        try await PresenterChecks.deactivation(kit)
    }

    @Test func aMemoryWarningThenCloseLeavesNoLiveGLObject() async throws {
        try await PresenterChecks.memoryWarning(kit, nudge: PrismShellTest.nudge)
    }
}

/// SC-003 in a suite of its own, so the regression command can run it alone in the isolated memory process
/// (`PrismSymphonyExperienceTests/PrismSymphonyPresenterMemoryTests`; a test id finer than a class is refused).
@Suite(.serialized) @MainActor struct PrismSymphonyPresenterMemoryTests {
    @Test func twelveOpenCloseCyclesStayWithinTwoMiB() async throws {
        try await PresenterChecks.memoryCycles(PrismShellTest.kit, nudge: PrismShellTest.nudge,
                                               cycles: PrismSymphonyPresenterTests.cycles,
                                               bound: PrismSymphonyPresenterTests.memoryBound,
                                               isolatedKey: PrismShellTest.isolatedKey)
    }
}
#endif
