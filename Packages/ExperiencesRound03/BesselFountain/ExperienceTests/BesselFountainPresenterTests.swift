// BesselFountainPresenterTests — feature R03-G07-10 T-R03G0710-008 (agent H) (FR-R03G0710-002, 004;
// SC-R03G0710-003; research R9; contracts/api.md; after GradientLocksmithPresenterTests of R03-G06-10 on the shared
// kits: `ExperienceShellKit` with its S5 witness helpers and `PresenterChecks` with its S6 forced lit fallback, all of
// VisualCoreExperienceHost). The shell of the one app around `BesselFountainPresenter` (iOS simulator only), built by
// the tests' factory `BesselFountainExperience.make(id:reduceMotion:reduceFlashing:)` through
// `FountainShellTest.kit`:
//   - openingDrawsTheFirstLevel (`PresenterChecks.opening`): seed 0, activate, one live frame on a laid-out render
//     host is non-blank; the core is bf-001 and not solved; the presenter declares exactly the frame probes of
//     `BesselFountainFrameProbes` (backdrop-top-left and backdrop-bottom-left, both "dark"), each a
//     `FrameColorClass` that the drawn frame shows at its point; the probes hold once bf-001 is won by its certified
//     witness (`FountainShellTest.win`, the shared `ExperienceShellKit.win` of S5).
//   - thePanelChoosesSlotOneAndStepsItsLevelAsTheBareCore: the panel's picker chooses slot s ("bf.choose.s", on
//     bf-001 slot 0, "Slot 1"), the step of f's dial in f's direction (on bf-001 Level up, "bf.level-up") sends
//     `fountain.step [s, 1, 1]` and the opposite step (Level down, "bf.level-down") `fountain.step [s, 1, -1]`; s and
//     f are the open level's first witness step (the scenarios' nudge rule, read from the curriculum, not written
//     here); a step without a choice sends nothing and says "Select a slot first"; each accepted step changes the
//     digest to the bare engine's (`ExperienceEngine<BesselFountainExperienceCore>`, seed 0) after the same actions
//     and grows the port's revision by one; the first step moves slot s off its start term, the opposite step brings
//     it back. Check ("bf.commit") is the shared scaffold's `play.commit`.
//   - theSummaryNamesLevelOneItsSlotsCrownsLidsAndPump: the spoken summary starts "Bessel Fountain." and names level
//     1, its slots, its crowns, its lids when it has any (bf-001 has none) and the pump (the words "level 1", "slot",
//     "crown", "lid" and "pump"); the port carries it.
//   - everyTierKeepsTheDigest (`PresenterChecks.tiers`): tiers 0 … 3 each draw a non-blank frame and keep the digest;
//     tier 4 is refused with `invalidTier(4, tiers: 4)`.
//   - aForcedLitFallbackKeepsTheDigestAndDeclaresNoProbe (`PresenterChecks.forcedLitFallback`, S6; research R9): the
//     lit drawing's build seam (`failAfterBuildsForTesting` at its `partBuilds`) and `shedCaches()` make the next
//     frame's rebuild fail: the drawing reports a `fallbackReason`, keeps no lit part, the unlit fallback
//     (`BesselFountainGeometryDrawing`) draws a non-blank frame, the digest is kept and the presenter declares no
//     frame probe; play under the fallback (the nudge's inverse step) equals the bare core; the close leaves zero
//     live GL objects.
//   - deactivationLeavesNoLiveGLObject (`PresenterChecks.deactivation`): begin, destroy the host, finish: inactive,
//     the presenter torn down, zero live and zero leaked GL objects.
//   - aMemoryWarningThenCloseLeavesNoLiveGLObject (`PresenterChecks.memoryWarning`): the memory warning and
//     `shedCaches()` grow no GL object, the next frame is drawn, the close leaves zero live and zero leaked GL objects.
//   - levelOneIsWonByItsCertifiedWitness (S5): `level.open [1]` and bf-001's certified witness (the curriculum
//     entry's `steps` through `BesselFountainReplay.actions(for:)`, each action as the presenter's control:
//     `fountain.step [0, 1, 1]`, then `play.commit`) end in `level-solved`; the presenter's probe values then read
//     level "bf-001", solved "true".
//   - twelveOpenCloseCyclesStayWithinTwoMiB (suite BesselFountainPresenterMemoryTests,
//     `PresenterChecks.memoryCycles`): 12 open-draw-close cycles, each ending with zero live GL objects; the footprint
//     after each cycle is printed as `PROBE presenter-memory cycle=<n> footprint=<bytes>`; the growth from cycle 1 to
//     cycle 12 stays under 2 MiB only when `BESSEL_FOUNTAIN_MEMORY_ISOLATED`
//     (`FootprintCycles.isolatedKey(game: "bessel-fountain")`) is "1" (the regression command runs the memory
//     suites alone with the switch).
// The nudge of the shared checks is f, `fountain.step [s, dial, direction]` of the open level's first witness step (on
// bf-001 `fountain.step [0, 1, 1]`). `FountainShellTest` (BesselFountainShellTest.swift) holds the kit and the game's
// helpers. Seed 0 everywhere; frames are small
// (96 × 96 pixels off screen, 128 × 128 points live). No sleep, no clock, no wall-clock assertion. Explicit types,
// plain loops.
#if os(iOS)
import BesselFountainCore
import BesselFountainScene
import Foundation
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import BesselFountainExperience

/// The presenter of Bessel Fountain inside the one app's shell: first frame and probes, the panel's slot choice and
/// steps against the bare core, the summary, the tiers, the forced lit fallback, teardown, the memory warning and the
/// win of bf-001.
@Suite(.serialized) @MainActor struct BesselFountainPresenterTests {
    /// The open-close cycles of the memory suite.
    static let cycles: Int = 12
    /// The footprint growth bound of the memory suite: 2 MiB.
    static let memoryBound: Int = 2 * 1_048_576

    /// The shell kit.
    let kit: FountainShellTest.Kit = FountainShellTest.kit

    // MARK: - First frame and probes

    @Test func openingDrawsTheFirstLevel() async throws {
        try await PresenterChecks.opening(kit, openingID: FountainShellTest.openingID,
                                          solvedCode: PuzzleCoreParts.solvedCode,
                                          probes: FountainShellTest.expectedProbes,
                                          win: FountainShellTest.win)
    }

    // MARK: - Panel

    @Test func thePanelChoosesSlotOneAndStepsItsLevelAsTheBareCore() async throws {
        let shell: FountainShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
        let presenter: BesselFountainPresenter = shell.presenter
        _ = shell.controls
        _ = shell.accessibilitySummary
        let opening: String = try kit.digest(shell)
        let bareOpening: String = try await kit.bareDigest([])
        #expect(opening == bareOpening, "the opening equals the bare core's")

        // The panel's identifiers of the slot and its dials.
        let first: FountainMove = try FountainShellTest.firstStep(shell)
        let slot: Int = first.slot
        #expect(slot == 0, "bf-001's first witness step is on slot 0: \(slot)")
        #expect(first.dial == .level && first.direction == 1,
                "bf-001's first witness step is Level up: \(first.dial.rawValue) \(first.direction)")
        #expect(BesselFountainPresenter.identifier("choose.\(slot)") == "bf.choose.\(slot)")
        #expect(BesselFountainPresenter.identifier("mode-down") == "bf.mode-down")
        #expect(BesselFountainPresenter.identifier("mode-up") == "bf.mode-up")
        #expect(BesselFountainPresenter.identifier("level-down") == "bf.level-down")
        #expect(BesselFountainPresenter.identifier("level-up") == "bf.level-up")
        #expect(BesselFountainPresenter.identifier("commit") == "bf.commit")

        // A step without a choice sends nothing.
        #expect(presenter.mirror.pickedSlot == nil, "nothing chosen at the opening")
        #expect(presenter.mirror.pickedText == BesselFountainPresenter.nothingChosenText)
        let quietRevision: Int = shell.port.revision
        presenter.stepPicked(dial: first.dial, direction: first.direction)
        #expect(shell.port.revision == quietRevision, "a step without a choice sends nothing")
        #expect(try kit.digest(shell) == opening, "a step without a choice keeps the digest")
        #expect(presenter.message == BesselFountainInputMap.selectSlotFirst,
                "message: \(presenter.message ?? "none")")

        // Choose slot s, then step f's dial in f's direction (Level up on bf-001).
        let start: FountainSetting = try FountainShellTest.setting(shell)
        try #require(slot < start.slots.count, "no term for slot \(slot)")
        presenter.pickSlot(slot)
        #expect(presenter.mirror.pickedSlot == slot, "slot \(slot) chosen")
        #expect(presenter.mirror.pickedText == BesselFountainInputMap.slotLabel(slot),
                "choice: \(presenter.mirror.pickedText)")
        let up: FountainShellTest.Control = FountainShellTest.command(first)
        let revision: Int = shell.port.revision
        presenter.stepPicked(dial: first.dial, direction: first.direction)
        #expect(shell.port.revision == revision + 1, "one revision for the first step")
        let stepped: String = try kit.digest(shell)
        #expect(stepped != opening, "an accepted step changes the digest")
        let bareStepped: String = try await kit.bareDigest([up])
        #expect(stepped == bareStepped, "the first step equals the bare core's \(up.control) \(up.values)")
        let afterUp: FountainSetting = try FountainShellTest.setting(shell)
        #expect(afterUp.slots[slot] != start.slots[slot],
                "slot \(slot): level \(start.slots[slot].level) → \(afterUp.slots[slot].level)")
        #expect(kit.nonBlank(try kit.still(host)), "the frame after the first step")

        // The opposite step brings the chosen slot back.
        let down: FountainShellTest.Control = try FountainShellTest.back(up)
        let downRevision: Int = shell.port.revision
        presenter.stepPicked(dial: first.dial, direction: -first.direction)
        #expect(shell.port.revision == downRevision + 1, "one revision for the opposite step")
        let back: String = try kit.digest(shell)
        #expect(back != stepped, "an accepted step changes the digest (a move is spent)")
        let bareBack: String = try await kit.bareDigest([up, down])
        #expect(back == bareBack, "the opposite step equals the bare core's")
        let afterDown: FountainSetting = try FountainShellTest.setting(shell)
        #expect(afterDown == start, "the slots back at their start terms")
        #expect(kit.nonBlank(try kit.still(host)), "the frame after the opposite step")
        try kit.close(shell, host, label: "panel")
    }

    // MARK: - Words

    @Test func theSummaryNamesLevelOneItsSlotsCrownsLidsAndPump() async throws {
        let shell: FountainShellTest.Shell = try await kit.open()
        let level: BesselFountainLevel = try kit.core(shell).play.level
        #expect(!level.slots.isEmpty, "\(level.id) has slots")
        #expect(!level.crowns.isEmpty, "\(level.id) has crowns")
        let summary: String = shell.accessibilitySummary
        let lower: String = summary.lowercased()
        #expect(summary.hasPrefix(BesselFountainPresenter.summaryPrefix), "summary: \(summary)")
        #expect(summary.hasPrefix("Bessel Fountain."), "summary: \(summary)")
        #expect(lower.contains("level 1"), "summary: \(summary)")
        #expect(lower.contains("slot"), "summary: \(summary)")
        #expect(lower.contains("crown"), "summary: \(summary)")
        #expect(lower.contains("pump"), "summary: \(summary)")
        if !level.lids.isEmpty {
            #expect(lower.contains("lid"), "summary: \(summary)")
        }
        #expect(summary.contains(BesselFountainInputMap.slotLabel(0)), "summary: \(summary)")
        #expect(summary.contains(BesselFountainInputMap.crownLabel(0, level: level)), "summary: \(summary)")
        #expect(summary.contains(BesselFountainInputMap.pumpLabel), "summary: \(summary)")
        #expect(shell.port.summary == summary, "the port carries the summary")
        let host: RenderHost = try kit.offscreenHost(shell)
        try kit.close(shell, host, label: "summary")
    }

    // MARK: - Tiers

    @Test func everyTierKeepsTheDigest() async throws {
        try await PresenterChecks.tiers(kit, nudge: FountainShellTest.nudge,
                                        coreTier: { (core: BesselFountainExperienceCore) -> Int in
                                            core.qualityTier
                                        })
    }

    // MARK: - Forced lit fallback

    @Test func aForcedLitFallbackKeepsTheDigestAndDeclaresNoProbe() async throws {
        try await PresenterChecks.forcedLitFallback(
            kit, nudge: FountainShellTest.nudge, probeCount: FountainShellTest.probeNames.count,
            drawing: { (presenter: BesselFountainPresenter) -> BesselFountainLitDrawing? in presenter.drawing },
            gpuParts: { (drawing: BesselFountainLitDrawing) -> Int in drawing.gpuParts },
            force: { (drawing: BesselFountainLitDrawing) in
                drawing.failAfterBuildsForTesting = drawing.partBuilds
            },
            play: { (_: FountainShellTest.Shell, nudged: FountainShellTest.Control) throws
                -> FountainShellTest.Control in
                try FountainShellTest.back(nudged)
            })
    }

    // MARK: - Teardown and memory

    @Test func deactivationLeavesNoLiveGLObject() async throws {
        try await PresenterChecks.deactivation(kit)
    }

    @Test func aMemoryWarningThenCloseLeavesNoLiveGLObject() async throws {
        try await PresenterChecks.memoryWarning(kit, nudge: FountainShellTest.nudge)
    }

    // MARK: - Win

    @Test func levelOneIsWonByItsCertifiedWitness() async throws {
        let shell: FountainShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        let controls: [FountainShellTest.Control] = try FountainShellTest.witness(1)
        #expect(controls.last?.control == "play.commit", "the witness ends with the commit")
        #expect(controls.count >= 2, "the witness steps at least one dial: \(controls.count)")
        #expect(controls.first?.control == "fountain.step" && controls.first?.values == [0, 1, 1],
                "bf-001's witness starts with fountain.step [0, 1, 1]: \(controls.first?.values ?? [])")
        try FountainShellTest.win(shell, 1)
        let core: BesselFountainExperienceCore = try kit.core(shell)
        let values: [String: String] = BesselFountainPresenter.probeValues(core)
        #expect(values["level"] == FountainShellTest.openingID, "level: \(values["level"] ?? "none")")
        #expect(values["solved"] == "true", "solved: \(values["solved"] ?? "none")")
        #expect(kit.nonBlank(try kit.still(host)), "the frame after the win")
        try kit.close(shell, host, label: "win")
    }
}

/// The 12 open-close cycles in a suite of their own, so the regression command can run it alone in the isolated
/// memory process (`BesselFountainExperienceTests/BesselFountainPresenterMemoryTests`; a test id finer than a class
/// is refused).
@Suite(.serialized) @MainActor struct BesselFountainPresenterMemoryTests {
    @Test func twelveOpenCloseCyclesStayWithinTwoMiB() async throws {
        try await PresenterChecks.memoryCycles(FountainShellTest.kit, nudge: FountainShellTest.nudge,
                                               cycles: BesselFountainPresenterTests.cycles,
                                               bound: BesselFountainPresenterTests.memoryBound,
                                               isolatedKey: FountainShellTest.isolatedKey)
    }
}
#endif
