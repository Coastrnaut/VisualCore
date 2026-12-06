// HarmonicHelixPresenterTests — feature R03-G01-10 T-R03G0110-006 (agent D) (FR-R03G0110-002, 004; SC-R03G0110-003;
// US1; contracts/api.md). The shell of the one app around `HarmonicHelixPresenter` (iOS simulator only), built by the
// tests' factory `HarmonicHelixExperience.make(id:reduceMotion:reduceFlashing:)` through `HelixShellTest.kit`:
//   - openingDrawsTheFirstLevel (`PresenterChecks.opening`): seed 0, activate, one live frame on a laid-out render
//     host is non-blank; the core is hh-001 and not solved; the presenter declares exactly the backdrop probes of
//     `HarmonicHelixFrameProbes.probes`, each with a colour class (`FrameColorClass`) that the drawn frame shows at
//     its point (the runner's check), also after hh-001 is won.
//   - aDialTurnChangesTheDigestAsTheBareCore: `dial.turn [0, 1]` through `handle(control:values:)` and through the
//     port gives the digest of the bare engine (`ExperienceEngine<HarmonicHelixExperienceCore>`, seed 0) after the
//     same action; the port's revision grows by one per accepted action.
//   - theSummaryNamesLevelOneAndTheDials: the spoken summary names level 1 and the dials; the port carries it.
//   - everyTierKeepsTheDigest (`PresenterChecks.tiers`): tiers 0 … 3 each draw a non-blank frame and keep the
//     digest; tier 4 is refused with `invalidTier(4, tiers: 4)`.
//   - deactivationLeavesNoLiveGLObject (`PresenterChecks.deactivation`): begin, destroy the host, finish: inactive,
//     the presenter torn down, zero live and zero leaked GL objects in the registry and in the shell's diagnostics.
//   - twelveOpenCloseCyclesStayWithinTwoMiB (SC-003, `PresenterChecks.memoryCycles`): 12 open-draw-close cycles, each
//     ending with zero live GL objects; the process footprint (`ProcessMemory.footprint()`) after each cycle is
//     printed as `PROBE presenter-memory cycle=<n> footprint=<bytes>`; the growth from cycle 1 to cycle 12 stays
//     under 2 MiB when `HARMONIC_HELIX_MEMORY_ISOLATED` is "1" (the footprint is process-wide; the regression command
//     runs the memory suites alone with the switch).
// `HelixShellTest` holds the game's part shared with `HarmonicHelixFaultTests` (T-R03G0110-007): the shell kit, the
// nudge, the certified witnesses and the action-to-control mapping. Seed 0 everywhere; frames are small (96 × 96
// pixels off screen, 128 × 128 points live). No sleep, no clock, no wall-clock assertion. Explicit types, plain loops.
// R03-G05-09 T-R03G0509-010 (agent M): the isolated switch is spelled by the shared
// `FootprintCycles.isolatedKey(game: "harmonic-helix")` (lift M5, VisualCoreTestSupport), the same
// `HARMONIC_HELIX_MEMORY_ISOLATED`.
// R03-G05-10 T-R03G0510-007 (agent L): adopts the shared lifts P1 (`ExperienceShellKit`, the shell helpers that
// `HelixShellTest` wrote by hand) and P2 (`PresenterChecks`, the opening, tier, deactivation and memory-cycle bodies).
// Every test method name and every issue text and PROBE line is unchanged; the game-specific bodies (the dial turn
// against the bare core, the summary) stay here on the kit's helpers.
// R03-G06-10 T-R03G0610-007 (agent L): adopts the shared lift S5 (`ExperienceShellKit.curriculumEntry` in
// `HelixShellTest.entry`, `ExperienceShellKit.win` in `HelixShellTest.win`, with the same label, controls and
// "win n: outcome <code>" text); the witness stays Helix's own.
#if os(iOS)
import Foundation
import HarmonicHelixCore
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import HarmonicHelixExperience
@testable import HarmonicHelixScene

/// The game's part of the presenter and fault tests: the shell kit, the nudge, the certified witnesses and the
/// action-to-control mapping (test only).
@MainActor enum HelixShellTest {
    typealias Kit = ExperienceShellKit<HarmonicHelixPresenter>
    typealias Shell = Kit.Shell
    typealias Bare = Kit.Bare
    /// One control and its values.
    typealias Control = Kit.Control

    /// The shell kit: the tests' factory, seed 0, 96-pixel stills, a 128-point live host, 8 live frame attempts,
    /// issues recorded through Swift Testing.
    static let kit: Kit = Kit(id: HarmonicHelixExperience.id, name: "HarmonicHelixExperience",
                              levelID: { (core: HarmonicHelixExperienceCore) -> String in core.levelID },
                              record: { (text: String) in Issue.record(Comment(rawValue: text)) },
                              make: { (id: ExperienceID, reduceMotion: Bool, reduceFlashing: Bool) -> Shell in
                                  HarmonicHelixExperience.make(id: id, reduceMotion: reduceMotion,
                                                               reduceFlashing: reduceFlashing)
                              })
    /// The canvas size handed to `handlePointer`, points (the input tests' phone viewport).
    static let viewSize: Vec2 = Vec2(390, 844)
    /// The level every shell opens.
    static let openingID: String = "hh-001"
    /// The first turn of every shared check: `dial.turn [0, 1]`.
    static let turn: Control = (control: "dial.turn", values: [0, 1])
    /// The nudge of the shared checks: ``turn``.
    static let nudge: Kit.Nudge = { (_: Shell) -> Control in turn }
    /// The memory-isolation switch of the presenter memory suite: `HARMONIC_HELIX_MEMORY_ISOLATED`.
    static let isolatedKey: String = FootprintCycles.isolatedKey(game: "harmonic-helix")

    // MARK: Witnesses

    /// The bundled curriculum's entry of level `number` (1 … 100); throws "no curriculum entry n" outside (the shared
    /// `ExperienceShellKit.curriculumEntry`, R03-G06-10 S5).
    static func entry(_ number: Int) throws -> HelixCurriculumEntry {
        try Kit.curriculumEntry(try HelixCurriculum.load().entries, number)
    }

    /// The certified witness of level `number` as controls: `dial.set` of every dial off its start to its target,
    /// then `play.commit` (the witness form of the R03-G01-08 offline completion).
    static func witness(_ number: Int) throws -> [Control] {
        let entry: HelixCurriculumEntry = try entry(number)
        var out: [Control] = []
        for dial in 0..<entry.level.dials.count where entry.target[dial] != entry.level.dials[dial].start {
            out.append((control: "dial.set", values: [Double(dial), Double(entry.target[dial])]))
        }
        out.append((control: "play.commit", values: []))
        return out
    }

    /// Opens level `number` and plays its witness through the shell; the outcome is `level-solved` (the shared
    /// `ExperienceShellKit.win`, R03-G06-10 S5).
    static func win(_ shell: Shell, _ number: Int) throws {
        try kit.win(shell, number, solvedCode: HarmonicHelixExperienceCore.solvedCode,
                    witness: { (level: Int) -> [Control] in try Self.witness(level) })
    }

    /// The control of a play action of the input controller (the tick is the engine's, not the controller's).
    static func control(_ action: HarmonicHelixAction) -> Control {
        switch action {
        case .turn(let dial, let by, _): return (control: "dial.turn", values: [Double(dial), Double(by)])
        case .set(let dial, let step, _): return (control: "dial.set", values: [Double(dial), Double(step)])
        case .undo: return (control: "play.undo", values: [])
        case .redo: return (control: "play.redo", values: [])
        case .restart: return (control: "play.restart", values: [])
        case .commit: return (control: "play.commit", values: [])
        }
    }
}

/// The presenter of Harmonic Helix inside the one app's shell (SC-R03G0110-003): first frame and probes, controls
/// against the bare core, the summary, the tiers and teardown.
@Suite(.serialized) @MainActor struct HarmonicHelixPresenterTests {
    /// The open-close cycles of SC-003.
    static let cycles: Int = 12
    /// The footprint growth bound of SC-003: 2 MiB.
    static let memoryBound: Int = 2 * 1_048_576
    /// Whether the footprint bound applies (the memory suites run alone).
    static var isolated: Bool {
        ProcessInfo.processInfo.environment[HelixShellTest.isolatedKey] == "1"
    }

    /// The shell kit.
    let kit: HelixShellTest.Kit = HelixShellTest.kit

    // MARK: - First frame and probes

    @Test func openingDrawsTheFirstLevel() async throws {
        try await PresenterChecks.opening(kit, openingID: HelixShellTest.openingID,
                                          solvedCode: HarmonicHelixExperienceCore.solvedCode,
                                          probes: .exact(HarmonicHelixFrameProbes.probes),
                                          win: HelixShellTest.win)
    }

    // MARK: - Controls

    @Test func aDialTurnChangesTheDigestAsTheBareCore() async throws {
        let shell: HelixShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
        let opening: String = try kit.digest(shell)
        let bareOpening: String = try await kit.bareDigest([])
        #expect(opening == bareOpening, "the opening equals the bare core's")

        let turn: HelixShellTest.Control = HelixShellTest.turn
        let revision: Int = shell.port.revision
        kit.send(shell, [turn], label: "handle")
        let turned: String = try kit.digest(shell)
        let bareTurned: String = try await kit.bareDigest([turn])
        #expect(turned != opening, "an accepted turn changes the digest")
        #expect(turned == bareTurned, "the turn equals the bare core's")
        #expect(shell.port.revision == revision + 1, "one revision per accepted action")

        let viaPort: ActionResult = shell.port.send("dial.turn", [0, -1])
        #expect(viaPort == .accepted, "the port's turn: \(viaPort.code)")
        let back: String = try kit.digest(shell)
        let bareBack: String = try await kit.bareDigest([turn, (control: "dial.turn", values: [0, -1])])
        #expect(back == bareBack, "the port's turn equals the bare core's")
        #expect(kit.nonBlank(try kit.still(host)), "the frame after the turns is blank")
        try kit.close(shell, host, label: "dial turn")
    }

    @Test func theSummaryNamesLevelOneAndTheDials() async throws {
        let shell: HelixShellTest.Shell = try await kit.open()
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
        try await PresenterChecks.tiers(kit, nudge: HelixShellTest.nudge,
                                        coreTier: { (core: HarmonicHelixExperienceCore) -> Int in core.qualityTier })
    }

    // MARK: - Teardown and memory (SC-003)

    @Test func deactivationLeavesNoLiveGLObject() async throws {
        try await PresenterChecks.deactivation(kit)
    }
}

/// SC-003 in a suite of its own, so the regression command can run it alone in the isolated memory process
/// (`HarmonicHelixExperienceTests/HarmonicHelixPresenterMemoryTests`; a test id finer than a class is refused).
@Suite(.serialized) @MainActor struct HarmonicHelixPresenterMemoryTests {
    /// The open-close cycles of SC-003.
    static let cycles: Int = HarmonicHelixPresenterTests.cycles
    /// The footprint growth bound of SC-003: 2 MiB.
    static let memoryBound: Int = HarmonicHelixPresenterTests.memoryBound
    /// Whether the footprint bound applies (the memory suites run alone).
    static var isolated: Bool { HarmonicHelixPresenterTests.isolated }

    @Test func twelveOpenCloseCyclesStayWithinTwoMiB() async throws {
        try await PresenterChecks.memoryCycles(HelixShellTest.kit, nudge: HelixShellTest.nudge, cycles: Self.cycles,
                                               bound: Self.memoryBound, isolatedKey: HelixShellTest.isolatedKey)
    }
}
#endif
