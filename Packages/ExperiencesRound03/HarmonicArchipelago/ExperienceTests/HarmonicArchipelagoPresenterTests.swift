// HarmonicArchipelagoPresenterTests — feature R03-G04-10 T-R03G0410-010 (agent K) (FR-R03G0410-002, 004;
// SC-R03G0410-003; US1; contracts/api.md; after PrismSymphonyPresenterTests of R03-G03-10); the shared bodies since
// R03-G05-10 (T-R03G0510-007; research R2, lifts P1 and P2: `ExperienceShellKit` and `PresenterChecks` of
// VisualCoreExperienceHost). The shell of the one app around `HarmonicArchipelagoPresenter` (iOS simulator only),
// built by the tests' factory `HarmonicArchipelagoExperience.make(id:reduceMotion:reduceFlashing:)` through
// `ArchipelagoShellTest.kit`:
//   - openingDrawsTheFirstLevel (`PresenterChecks.opening`): seed 0, activate, one live frame on a laid-out render
//     host is non-blank; the core is ha-001 and not solved; the presenter declares exactly the frame probes of
//     `HarmonicArchipelagoFrameProbes` (backdrop-top-left and backdrop-bottom-left, both "dark"), each a
//     `FrameColorClass` that the drawn frame shows at its point (the runner's check); the probes hold once ha-001 is
//     won by its certified witness.
//   - aTuneAndASetChangeTheDigestAsTheBareCore: a tune of island i by +1 through `handle(control:values:)` and by
//     −1 through the port (`island.tuneMode` when i has a mode list, else `island.tunePhase`), then a set through the
//     port (`island.setMode [i, m]` or `island.setPhase [i, s]`, two places past the current value round the list or
//     ring), i the first adjustable island of ha-001; each gives the digest of the bare engine
//     (`ExperienceEngine<HarmonicArchipelagoExperienceCore>`, seed 0) after the same actions; every accepted action
//     changes the digest and grows the port's revision by one.
//   - theSummaryNamesLevelOneItsIslandsAndBridges: the spoken summary names level 1, its islands and bridges (the
//     words "level 1", "island" and "bridge"); the port carries it.
//   - everyTierKeepsTheDigest (`PresenterChecks.tiers`): tiers 0 … 3 each draw a non-blank frame and keep the digest;
//     tier 4 is refused with `invalidTier(4, tiers: 4)`.
//   - aForcedLitFallbackKeepsTheDigestAndDeclaresNoProbe: the lit drawing's build seam (`failAfterBuildsForTesting`
//     at its current build count) and `shedCaches()` make the next frame's rebuild fail: the drawing reports a
//     `fallbackReason`, the unlit fallback draws a non-blank frame, the digest is kept and the presenter declares no
//     frame probe; the close leaves zero live GL objects.
//   - deactivationLeavesNoLiveGLObject (`PresenterChecks.deactivation`): begin, destroy the host, finish: inactive,
//     the presenter torn down, zero live and zero leaked GL objects in the registry and in the shell's diagnostics.
//   - aMemoryWarningThenCloseLeavesNoLiveGLObject (`PresenterChecks.memoryWarning`): the system memory warning and
//     `shedCaches()` grow no GL object, the next frame is drawn, and the close leaves zero live and zero leaked GL
//     objects.
//   - twelveOpenCloseCyclesStayWithinTwoMiB (SC-003, suite HarmonicArchipelagoPresenterMemoryTests,
//     `PresenterChecks.memoryCycles`): 12 open-draw-close cycles, each ending with zero live GL objects; the process
//     footprint (`ProcessMemory.footprint()`) after each cycle is printed as `PROBE presenter-memory cycle=<n>
//     footprint=<bytes>`; the growth from cycle 1 to cycle 12 stays under 2 MiB only when
//     `HARMONIC_ARCHIPELAGO_MEMORY_ISOLATED` (`FootprintCycles.isolatedKey(game: "harmonic-archipelago")`) is "1"
//     (the footprint is process-wide; the regression command runs the memory suites alone with the switch).
// The nudge of the shared checks is the tune of ha-001's first adjustable island by +1. Two failure-only texts are
// the shared ones since R03-G05-10: "probes … are the declared backdrop probes" and "the frame after the warning is
// blank". `ArchipelagoShellTest` holds the kit and the game's helpers the fault suite shares. Seed 0 everywhere;
// frames are small (96 × 96 pixels off screen, 128 × 128 points live). No sleep, no clock, no wall-clock assertion.
// Explicit types, plain loops.
#if os(iOS)
import Foundation
import HarmonicArchipelagoCore
import HarmonicArchipelagoScene
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import HarmonicArchipelagoExperience

/// The game's part of the presenter and fault tests: the shell kit, the tune helpers and the certified witnesses
/// (test only).
@MainActor enum ArchipelagoShellTest {
    typealias Kit = ExperienceShellKit<HarmonicArchipelagoPresenter>
    typealias Shell = Kit.Shell
    /// One control and its values.
    typealias Control = Kit.Control

    /// The shell kit: the tests' factory, seed 0, issues recorded through Swift Testing.
    static let kit: Kit = Kit(id: HarmonicArchipelagoExperience.id, name: "HarmonicArchipelagoExperience",
                              levelID: { (core: HarmonicArchipelagoExperienceCore) -> String in core.levelID },
                              record: { (text: String) in Issue.record(Comment(rawValue: text)) },
                              make: { (id: ExperienceID, reduceMotion: Bool, reduceFlashing: Bool) -> Shell in
                                  HarmonicArchipelagoExperience.make(id: id, reduceMotion: reduceMotion,
                                                                     reduceFlashing: reduceFlashing)
                              })
    /// The pointer view size the fault tests send gestures in (the input tests' phone viewport).
    static let viewSize: Vec2 = HarmonicArchipelagoInputTests.viewport
    /// The level every shell opens.
    static let openingID: String = "ha-001"
    /// The names of the two backdrop probes.
    static let probeNames: [String] = [HarmonicArchipelagoFrameProbes.topLeft,
                                       HarmonicArchipelagoFrameProbes.bottomLeft]
    /// The colour class both probes declare.
    static let probeClass: String = FrameColorClass.dark.rawValue
    /// The probes the opening check expects.
    static let expectedProbes: PresenterChecks.ExpectedProbes =
        .named(probeNames, colorClass: probeClass, declared: HarmonicArchipelagoFrameProbes.probes)
    /// The nudge of the shared checks: a tune of the first adjustable island by +1.
    static let nudge: Kit.Nudge = { (shell: Shell) throws -> Control in
        try tune(shell, try firstAdjustable(shell), by: 1)
    }
    /// The memory-isolation switch of the presenter memory suite.
    static let isolatedKey: String = FootprintCycles.isolatedKey(game: "harmonic-archipelago")

    // MARK: Islands

    /// The first adjustable island of the shell's open level, or a recorded issue.
    static func firstAdjustable(_ shell: Shell) throws -> Int {
        let level: HarmonicArchipelagoLevel = try kit.core(shell).play.level
        return try #require(level.adjustableIslands.first, "\(level.id) has an adjustable island")
    }

    /// Whether island `island` of the shell's open level has a mode list (else only a phase ring).
    static func hasModes(_ shell: Shell, _ island: Int) throws -> Bool {
        try kit.core(shell).play.level.islands[island].hasModeControl
    }

    /// The tune of island `island` by `by` places: its mode when `mode`, else its phase.
    static func tune(_ island: Int, by: Int, mode: Bool) -> Control {
        (control: mode ? "island.tuneMode" : "island.tunePhase", values: [Double(island), Double(by)])
    }

    /// A tune of island `island` of the shell's open level by `by`: its mode when it has a mode list, else its phase.
    static func tune(_ shell: Shell, _ island: Int, by: Int) throws -> Control {
        tune(island, by: by, mode: try hasModes(shell, island))
    }

    // MARK: Witnesses

    /// The bundled curriculum's entry of level `number` (1 … 100).
    static func entry(_ number: Int) throws -> ArchipelagoCurriculumEntry {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let index: Int = number - 1
        try #require(index >= 0 && index < curriculum.entries.count, "no curriculum entry \(number)")
        return curriculum.entries[index]
    }

    /// The certified witness of level `number` as controls: each catalog tune as `island.tunePhase [island, by]` for
    /// a phase move or `island.tuneMode [island, by]` for a mode move, then `play.commit`.
    static func witness(_ number: Int) throws -> [Control] {
        let entry: ArchipelagoCurriculumEntry = try entry(number)
        var out: [Control] = []
        for move in entry.tunes {
            out.append(tune(move.island, by: move.by, mode: !move.phase))
        }
        out.append((control: "play.commit", values: []))
        return out
    }

    /// Opens level `number` and plays its witness through the shell; the outcome is `level-solved`.
    static func win(_ shell: Shell, _ number: Int) throws {
        let label: String = "win \(number)"
        kit.send(shell, [(control: "level.open", values: [Double(number)])], label: label)
        kit.send(shell, try witness(number), label: label)
        #expect(shell.engine.outcome?.code == HarmonicArchipelagoExperienceCore.solvedCode,
                "\(label): outcome \(shell.engine.outcome?.code ?? "none")")
    }

    /// The control of a play action of the input controller (the tick is the engine's, not the controller's).
    static func control(_ action: HarmonicArchipelagoAction) -> Control {
        switch action {
        case .tuneMode(let island, let by, _): return tune(island, by: by, mode: true)
        case .tunePhase(let island, let by, _): return tune(island, by: by, mode: false)
        case .setMode(let island, let index, _):
            return (control: "island.setMode", values: [Double(island), Double(index)])
        case .setPhase(let island, let step, _):
            return (control: "island.setPhase", values: [Double(island), Double(step)])
        case .undo: return (control: "play.undo", values: [])
        case .redo: return (control: "play.redo", values: [])
        case .restart: return (control: "play.restart", values: [])
        case .commit: return (control: "play.commit", values: [])
        }
    }
}

/// The presenter of Harmonic Archipelago inside the one app's shell (SC-R03G0410-003): first frame and probes,
/// controls against the bare core, the summary, the tiers, the forced lit fallback, teardown and the memory warning.
@Suite(.serialized) @MainActor struct HarmonicArchipelagoPresenterTests {
    /// The open-close cycles of SC-003.
    static let cycles: Int = 12
    /// The footprint growth bound of SC-003: 2 MiB.
    static let memoryBound: Int = 2 * 1_048_576

    /// The shell kit.
    let kit: ArchipelagoShellTest.Kit = ArchipelagoShellTest.kit

    // MARK: - First frame and probes

    @Test func openingDrawsTheFirstLevel() async throws {
        try await PresenterChecks.opening(kit, openingID: ArchipelagoShellTest.openingID,
                                          solvedCode: HarmonicArchipelagoExperienceCore.solvedCode,
                                          probes: ArchipelagoShellTest.expectedProbes,
                                          win: ArchipelagoShellTest.win)
    }

    // MARK: - Controls

    @Test func aTuneAndASetChangeTheDigestAsTheBareCore() async throws {
        let shell: ArchipelagoShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
        let opening: String = try kit.digest(shell)
        let bareOpening: String = try await kit.bareDigest([])
        #expect(opening == bareOpening, "the opening equals the bare core's")

        // A tune of ha-001's first adjustable island, through the shell and through the port.
        let island: Int = try ArchipelagoShellTest.firstAdjustable(shell)
        let modes: Bool = try ArchipelagoShellTest.hasModes(shell, island)
        let tune: ArchipelagoShellTest.Control = ArchipelagoShellTest.tune(island, by: 1, mode: modes)
        let back: ArchipelagoShellTest.Control = ArchipelagoShellTest.tune(island, by: -1, mode: modes)
        let revision: Int = shell.port.revision
        kit.send(shell, [tune], label: "handle")
        let tuned: String = try kit.digest(shell)
        #expect(tuned != opening, "an accepted tune changes the digest")
        let bareTuned: String = try await kit.bareDigest([tune])
        #expect(tuned == bareTuned, "the tune equals the bare core's")
        #expect(shell.port.revision == revision + 1, "one revision per accepted action")
        let viaPort: ActionResult = shell.port.send(back.control, back.values)
        #expect(viaPort == .accepted, "the port's tune: \(viaPort.code)")
        let returned: String = try kit.digest(shell)
        #expect(returned != tuned, "the tune back changes the digest (a move is spent)")
        let bareReturned: String = try await kit.bareDigest([tune, back])
        #expect(returned == bareReturned, "the port's tune equals the bare core's")
        #expect(kit.nonBlank(try kit.still(host)), "the frame after the tunes")

        // A set two places round the island's mode list (or phase ring), through the port.
        let core: HarmonicArchipelagoExperienceCore = try kit.core(shell)
        let shape: ArchipelagoIsland = core.play.level.islands[island]
        let count: Int = modes ? shape.modes.count : shape.steps
        let settings: ArchipelagoSettings = core.playState.settings
        let current: Int = modes ? settings.modes[island] : settings.steps[island]
        let target: Int = (current + min(2, count - 1)) % count
        #expect(target != current, "the set moves island \(island) from \(current)")
        let name: String = modes ? "island.setMode" : "island.setPhase"
        let set: ArchipelagoShellTest.Control = (control: name, values: [Double(island), Double(target)])
        let setRevision: Int = shell.port.revision
        let setResult: ActionResult = shell.port.send(set.control, set.values)
        #expect(setResult == .accepted, "the port's set: \(setResult.code)")
        #expect(shell.port.revision == setRevision + 1, "one revision for the set")
        let afterSet: String = try kit.digest(shell)
        #expect(afterSet != returned, "an accepted set changes the digest")
        let bareSet: String = try await kit.bareDigest([tune, back, set])
        #expect(afterSet == bareSet, "the set equals the bare core's")
        let setCore: HarmonicArchipelagoExperienceCore = try kit.core(shell)
        let shown: ArchipelagoSettings = setCore.playState.settings
        let value: Int = modes ? shown.modes[island] : shown.steps[island]
        #expect(value == target, "island \(island) is at \(target), found \(value)")
        #expect(kit.nonBlank(try kit.still(host)), "the frame after the set")
        try kit.close(shell, host, label: "tune and set")
    }

    @Test func theSummaryNamesLevelOneItsIslandsAndBridges() async throws {
        let shell: ArchipelagoShellTest.Shell = try await kit.open()
        let summary: String = shell.accessibilitySummary
        let lower: String = summary.lowercased()
        #expect(lower.contains("level 1"), "summary: \(summary)")
        #expect(lower.contains("island"), "summary: \(summary)")
        #expect(lower.contains("bridge"), "summary: \(summary)")
        #expect(shell.port.summary == summary, "the port carries the summary")
        let host: RenderHost = try kit.offscreenHost(shell)
        try kit.close(shell, host, label: "summary")
    }

    // MARK: - Tiers

    @Test func everyTierKeepsTheDigest() async throws {
        try await PresenterChecks.tiers(kit, nudge: ArchipelagoShellTest.nudge,
                                        coreTier: { (core: HarmonicArchipelagoExperienceCore) -> Int in
                                            core.qualityTier
                                        })
    }

    // MARK: - Forced lit fallback

    @Test func aForcedLitFallbackKeepsTheDigestAndDeclaresNoProbe() async throws {
        let shell: ArchipelagoShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        let island: Int = try ArchipelagoShellTest.firstAdjustable(shell)
        kit.send(shell, [try ArchipelagoShellTest.tune(shell, island, by: 1)], label: "fallback")
        let lit: StillImage = try kit.still(host)
        #expect(kit.nonBlank(lit), "the lit frame is blank")
        #expect(shell.frameProbes.count == ArchipelagoShellTest.probeNames.count, "the lit frame declares probes")
        let digest: String = try kit.digest(shell)

        // The next part build fails: the memory warning releases the parts, the next frame rebuilds them.
        let drawing: HarmonicArchipelagoLitDrawing = try #require(shell.presenter.drawing, "a lit drawing")
        #expect(drawing.fallbackReason == nil, "lit before the seam: \(drawing.fallbackReason ?? "")")
        drawing.failAfterBuildsForTesting = drawing.partBuilds
        try shell.shedCaches()
        let fellBack: StillImage = try kit.still(host)
        #expect(drawing.fallbackReason != nil, "a refused build reports a typed reason")
        #expect(drawing.gpuParts == 0, "no lit part survives the failure")
        #expect(kit.nonBlank(fellBack), "the unlit fallback draws the scene")
        #expect(host.lastError == nil, "the host keeps drawing: \(String(describing: host.lastError))")
        #expect(shell.frameProbes.isEmpty, "the fallback declares no probe: \(shell.frameProbes.count)")
        #expect(try kit.digest(shell) == digest, "the fallback changed the digest")

        // Play goes on under the fallback and still equals the bare core.
        let back: ArchipelagoShellTest.Control = try ArchipelagoShellTest.tune(shell, island, by: -1)
        kit.send(shell, [back], label: "fallback play")
        #expect(kit.nonBlank(try kit.still(host)), "the fallback frame after play")
        #expect(shell.frameProbes.isEmpty, "still no probe under the fallback")
        let forward: ArchipelagoShellTest.Control = try ArchipelagoShellTest.tune(shell, island, by: 1)
        let bare: String = try await kit.bareDigest([forward, back])
        #expect(try kit.digest(shell) == bare, "the fallback's play equals the bare core's")
        print("PROBE presenter-fallback reason=\(drawing.fallbackReason ?? "nil")")
        try kit.close(shell, host, label: "fallback")
    }

    // MARK: - Teardown and memory (SC-003)

    @Test func deactivationLeavesNoLiveGLObject() async throws {
        try await PresenterChecks.deactivation(kit)
    }

    @Test func aMemoryWarningThenCloseLeavesNoLiveGLObject() async throws {
        try await PresenterChecks.memoryWarning(kit, nudge: ArchipelagoShellTest.nudge)
    }
}

/// SC-003 in a suite of its own, so the regression command can run it alone in the isolated memory process
/// (`HarmonicArchipelagoExperienceTests/HarmonicArchipelagoPresenterMemoryTests`; a test id finer than a class is
/// refused).
@Suite(.serialized) @MainActor struct HarmonicArchipelagoPresenterMemoryTests {
    @Test func twelveOpenCloseCyclesStayWithinTwoMiB() async throws {
        try await PresenterChecks.memoryCycles(ArchipelagoShellTest.kit, nudge: ArchipelagoShellTest.nudge,
                                               cycles: HarmonicArchipelagoPresenterTests.cycles,
                                               bound: HarmonicArchipelagoPresenterTests.memoryBound,
                                               isolatedKey: ArchipelagoShellTest.isolatedKey)
    }
}
#endif
