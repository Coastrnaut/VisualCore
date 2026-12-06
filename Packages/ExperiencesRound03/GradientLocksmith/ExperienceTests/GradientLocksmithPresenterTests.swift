// GradientLocksmithPresenterTests — feature R03-G06-10 T-R03G0610-010 (agent H) (FR-R03G0610-002, 004;
// SC-R03G0610-003; research R9; contracts/api.md; after ColorAlchemySpiresPresenterTests of R03-G05-10 on the shared
// kits: `ExperienceShellKit` with its S5 witness helpers and `PresenterChecks` with its S6 forced lit fallback, all of
// VisualCoreExperienceHost). The shell of the one app around `GradientLocksmithPresenter` (iOS simulator only), built
// by the tests' factory `GradientLocksmithExperience.make(id:reduceMotion:reduceFlashing:)` through
// `LocksmithShellTest.kit`:
//   - openingDrawsTheFirstLevel (`PresenterChecks.opening`): seed 0, activate, one live frame on a laid-out render
//     host is non-blank; the core is gl-001 and not solved; the presenter declares exactly the frame probes of
//     `GradientLocksmithFrameProbes` (backdrop-top-left and backdrop-bottom-left, both "dark"), each a
//     `FrameColorClass` that the drawn frame shows at its point; the probes hold once gl-001 is won by its certified
//     witness (`LocksmithShellTest.win`, the shared `ExperienceShellKit.win` of S5).
//   - thePanelChoosesWheelOneAndTurnsItAsTheBareCore: the panel's picker chooses wheel w ("gl.choose.w", on gl-001
//     wheel 1, "Wheel 2"), Turn right ("gl.turn-right") sends `lock.turn [w, 1]` and Turn left ("gl.turn-left")
//     `lock.turn [w, -1]`; w is the open level's first free wheel (the scenarios' nudge rule, read from the level, not
//     written here); a turn without a choice sends nothing and says "Select a wheel first"; each accepted turn changes
//     the digest to the bare engine's (`ExperienceEngine<GradientLocksmithExperienceCore>`, seed 0) after the same
//     actions and grows the port's revision by one; the right turn moves wheel w off its start offset, the left turn
//     brings it back. Check ("gl.commit") is the shared scaffold's `play.commit`.
//   - theSummaryNamesLevelOneItsWheelsAndPins: the spoken summary starts "Gradient Locksmith." and names level 1, its
//     wheels and its pins (the words "level 1", "wheel" and "pin"); the port carries it.
//   - everyTierKeepsTheDigest (`PresenterChecks.tiers`): tiers 0 … 3 each draw a non-blank frame and keep the digest;
//     tier 4 is refused with `invalidTier(4, tiers: 4)`.
//   - aForcedLitFallbackKeepsTheDigestAndDeclaresNoProbe (`PresenterChecks.forcedLitFallback`, S6): the lit drawing's
//     build seam (`failAfterBuildsForTesting` at its `partBuilds`) and `shedCaches()` make the next frame's rebuild
//     fail: the drawing reports a `fallbackReason`, keeps no lit part, the unlit fallback draws a non-blank frame, the
//     digest is kept and the presenter declares no frame probe; play under the fallback (the nudge's inverse turn)
//     equals the bare core; the close leaves zero live GL objects.
//   - deactivationLeavesNoLiveGLObject (`PresenterChecks.deactivation`): begin, destroy the host, finish: inactive,
//     the presenter torn down, zero live and zero leaked GL objects.
//   - aMemoryWarningThenCloseLeavesNoLiveGLObject (`PresenterChecks.memoryWarning`): the memory warning and
//     `shedCaches()` grow no GL object, the next frame is drawn, the close leaves zero live and zero leaked GL objects.
//   - levelOneIsWonByItsCertifiedWitness (S5): `level.open [1]` and gl-001's certified witness
//     (`GradientLocksmithReplay.actions(for:)` of its curriculum entry, each action as the presenter's control) end
//     in `level-solved`; the presenter's probe values then read level "gl-001", solved "true".
//   - twelveOpenCloseCyclesStayWithinTwoMiB (suite GradientLocksmithPresenterMemoryTests,
//     `PresenterChecks.memoryCycles`): 12 open-draw-close cycles, each ending with zero live GL objects; the footprint
//     after each cycle is printed as `PROBE presenter-memory cycle=<n> footprint=<bytes>`; the growth from cycle 1 to
//     cycle 12 stays under 2 MiB only when `GRADIENT_LOCKSMITH_MEMORY_ISOLATED`
//     (`FootprintCycles.isolatedKey(game: "gradient-locksmith")`) is "1" (the regression command runs the memory
//     suites alone with the switch).
// The nudge of the shared checks is `lock.turn [w, 1]` of the open level's first free wheel (on gl-001
// `lock.turn [1, 1]`). `LocksmithShellTest` (GradientLocksmithShellTest.swift) holds the kit and the game's helpers.
// Seed 0 everywhere; frames are small
// (96 × 96 pixels off screen, 128 × 128 points live). No sleep, no clock, no wall-clock assertion. Explicit types,
// plain loops.
#if os(iOS)
import Foundation
import GradientLocksmithCore
import GradientLocksmithScene
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import GradientLocksmithExperience

/// The presenter of Gradient Locksmith inside the one app's shell: first frame and probes, the panel's wheel choice
/// and turns against the bare core, the summary, the tiers, the forced lit fallback, teardown, the memory warning and
/// the win of gl-001.
@Suite(.serialized) @MainActor struct GradientLocksmithPresenterTests {
    /// The open-close cycles of the memory suite.
    static let cycles: Int = 12
    /// The footprint growth bound of the memory suite: 2 MiB.
    static let memoryBound: Int = 2 * 1_048_576

    /// The shell kit.
    let kit: LocksmithShellTest.Kit = LocksmithShellTest.kit

    // MARK: - First frame and probes

    @Test func openingDrawsTheFirstLevel() async throws {
        try await PresenterChecks.opening(kit, openingID: LocksmithShellTest.openingID,
                                          solvedCode: PuzzleCoreParts.solvedCode,
                                          probes: LocksmithShellTest.expectedProbes,
                                          win: LocksmithShellTest.win)
    }

    // MARK: - Panel

    @Test func thePanelChoosesWheelOneAndTurnsItAsTheBareCore() async throws {
        let shell: LocksmithShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
        let presenter: GradientLocksmithPresenter = shell.presenter
        _ = shell.controls
        _ = shell.accessibilitySummary
        let opening: String = try kit.digest(shell)
        let bareOpening: String = try await kit.bareDigest([])
        #expect(opening == bareOpening, "the opening equals the bare core's")

        // The panel's identifiers of the wheel.
        let wheel: Int = try LocksmithShellTest.firstFree(shell)
        #expect(wheel == 1, "gl-001's first free wheel is wheel 1: \(wheel)")
        #expect(GradientLocksmithPresenter.identifier("choose.\(wheel)") == "gl.choose.\(wheel)")
        #expect(GradientLocksmithPresenter.identifier("turn-left") == "gl.turn-left")
        #expect(GradientLocksmithPresenter.identifier("turn-right") == "gl.turn-right")
        #expect(GradientLocksmithPresenter.identifier("commit") == "gl.commit")

        // A turn without a choice sends nothing.
        #expect(presenter.mirror.pickedWheel == nil, "nothing chosen at the opening")
        #expect(presenter.mirror.pickedText == GradientLocksmithPresenter.nothingChosenText)
        let quietRevision: Int = shell.port.revision
        presenter.turnPicked(1)
        #expect(shell.port.revision == quietRevision, "a turn without a choice sends nothing")
        #expect(try kit.digest(shell) == opening, "a turn without a choice keeps the digest")
        #expect(presenter.message == GradientLocksmithInputMap.selectWheelFirst,
                "message: \(presenter.message ?? "none")")

        // Choose wheel w, then Turn right.
        let start: [Int] = try LocksmithShellTest.offsets(shell)
        try #require(wheel < start.count, "no offset for wheel \(wheel)")
        presenter.pickWheel(wheel)
        #expect(presenter.mirror.pickedWheel == wheel, "wheel \(wheel) chosen")
        #expect(presenter.mirror.pickedText == GradientLocksmithInputMap.wheelLabel(wheel),
                "choice: \(presenter.mirror.pickedText)")
        let right: LocksmithShellTest.Control = LocksmithShellTest.turn(wheel, 1)
        let revision: Int = shell.port.revision
        presenter.turnPicked(1)
        #expect(shell.port.revision == revision + 1, "one revision for Turn right")
        let turned: String = try kit.digest(shell)
        #expect(turned != opening, "an accepted turn changes the digest")
        let bareTurned: String = try await kit.bareDigest([right])
        #expect(turned == bareTurned, "Turn right equals the bare core's \(right.control) \(right.values)")
        let afterRight: [Int] = try LocksmithShellTest.offsets(shell)
        #expect(afterRight[wheel] != start[wheel], "wheel \(wheel): \(start[wheel]) → \(afterRight[wheel])")
        #expect(kit.nonBlank(try kit.still(host)), "the frame after Turn right")

        // Turn left brings the chosen wheel back.
        let left: LocksmithShellTest.Control = LocksmithShellTest.turn(wheel, -1)
        let leftRevision: Int = shell.port.revision
        presenter.turnPicked(-1)
        #expect(shell.port.revision == leftRevision + 1, "one revision for Turn left")
        let back: String = try kit.digest(shell)
        #expect(back != turned, "an accepted turn changes the digest (a move is spent)")
        let bareBack: String = try await kit.bareDigest([right, left])
        #expect(back == bareBack, "Turn left equals the bare core's")
        let afterLeft: [Int] = try LocksmithShellTest.offsets(shell)
        #expect(afterLeft == start, "the wheels back at their start offsets: \(afterLeft)")
        #expect(kit.nonBlank(try kit.still(host)), "the frame after Turn left")
        try kit.close(shell, host, label: "panel")
    }

    // MARK: - Words

    @Test func theSummaryNamesLevelOneItsWheelsAndPins() async throws {
        let shell: LocksmithShellTest.Shell = try await kit.open()
        let level: GradientLocksmithLevel = try kit.core(shell).play.level
        #expect(level.wheels.count >= 2, "\(level.id) has wheels")
        #expect(!level.pins.isEmpty, "\(level.id) has pins")
        let summary: String = shell.accessibilitySummary
        let lower: String = summary.lowercased()
        #expect(summary.hasPrefix(GradientLocksmithPresenter.summaryPrefix), "summary: \(summary)")
        #expect(summary.hasPrefix("Gradient Locksmith."), "summary: \(summary)")
        #expect(lower.contains("level 1"), "summary: \(summary)")
        #expect(lower.contains("wheel"), "summary: \(summary)")
        #expect(lower.contains("pin"), "summary: \(summary)")
        #expect(summary.contains(GradientLocksmithInputMap.wheelLabel(0)), "summary: \(summary)")
        #expect(summary.contains(GradientLocksmithInputMap.pinLabel(0)), "summary: \(summary)")
        #expect(shell.port.summary == summary, "the port carries the summary")
        let host: RenderHost = try kit.offscreenHost(shell)
        try kit.close(shell, host, label: "summary")
    }

    // MARK: - Tiers

    @Test func everyTierKeepsTheDigest() async throws {
        try await PresenterChecks.tiers(kit, nudge: LocksmithShellTest.nudge,
                                        coreTier: { (core: GradientLocksmithExperienceCore) -> Int in
                                            core.qualityTier
                                        })
    }

    // MARK: - Forced lit fallback

    @Test func aForcedLitFallbackKeepsTheDigestAndDeclaresNoProbe() async throws {
        try await PresenterChecks.forcedLitFallback(
            kit, nudge: LocksmithShellTest.nudge, probeCount: LocksmithShellTest.probeNames.count,
            drawing: { (presenter: GradientLocksmithPresenter) -> GradientLocksmithLitDrawing? in presenter.drawing },
            gpuParts: { (drawing: GradientLocksmithLitDrawing) -> Int in drawing.gpuParts },
            force: { (drawing: GradientLocksmithLitDrawing) in
                drawing.failAfterBuildsForTesting = drawing.partBuilds
            },
            play: { (_: LocksmithShellTest.Shell, nudged: LocksmithShellTest.Control) throws
                -> LocksmithShellTest.Control in
                try LocksmithShellTest.back(nudged)
            })
    }

    // MARK: - Teardown and memory

    @Test func deactivationLeavesNoLiveGLObject() async throws {
        try await PresenterChecks.deactivation(kit)
    }

    @Test func aMemoryWarningThenCloseLeavesNoLiveGLObject() async throws {
        try await PresenterChecks.memoryWarning(kit, nudge: LocksmithShellTest.nudge)
    }

    // MARK: - Win

    @Test func levelOneIsWonByItsCertifiedWitness() async throws {
        let shell: LocksmithShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        let controls: [LocksmithShellTest.Control] = try LocksmithShellTest.witness(1)
        #expect(controls.last?.control == "play.commit", "the witness ends with the commit")
        #expect(controls.count >= 2, "the witness turns at least one wheel: \(controls.count)")
        try LocksmithShellTest.win(shell, 1)
        let core: GradientLocksmithExperienceCore = try kit.core(shell)
        let values: [String: String] = GradientLocksmithPresenter.probeValues(core)
        #expect(values["level"] == LocksmithShellTest.openingID, "level: \(values["level"] ?? "none")")
        #expect(values["solved"] == "true", "solved: \(values["solved"] ?? "none")")
        #expect(kit.nonBlank(try kit.still(host)), "the frame after the win")
        try kit.close(shell, host, label: "win")
    }
}

/// The 12 open-close cycles in a suite of their own, so the regression command can run it alone in the isolated
/// memory process (`GradientLocksmithExperienceTests/GradientLocksmithPresenterMemoryTests`; a test id finer than a
/// class is refused).
@Suite(.serialized) @MainActor struct GradientLocksmithPresenterMemoryTests {
    @Test func twelveOpenCloseCyclesStayWithinTwoMiB() async throws {
        try await PresenterChecks.memoryCycles(LocksmithShellTest.kit, nudge: LocksmithShellTest.nudge,
                                               cycles: GradientLocksmithPresenterTests.cycles,
                                               bound: GradientLocksmithPresenterTests.memoryBound,
                                               isolatedKey: LocksmithShellTest.isolatedKey)
    }
}
#endif
