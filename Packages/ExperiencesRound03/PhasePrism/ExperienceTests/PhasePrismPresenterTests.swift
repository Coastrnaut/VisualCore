// PhasePrismPresenterTests — feature R03-G08-10 T-R03G0810-019 (agent H) (FR-R03G0810-002, 004; SC-R03G0810-003;
// research R7, R9; contracts/api.md; after BesselFountainPresenterTests of R03-G07-10 on the shared kits:
// `ExperienceShellKit` with its S5 witness helpers, `PresenterChecks` with its S6 forced lit fallback, the R03-G07-10
// `moveAndBack` and this feature's C3 `witnessWin`, all of VisualCoreExperienceHost). The shell of the one app around
// `PhasePrismPresenter` (iOS simulator only), built by the tests' factory
// `PhasePrismExperience.make(id:reduceMotion:reduceFlashing:)` through `PrismShellTest.kit`:
//   - openingDrawsTheFirstLevel (`PresenterChecks.opening`): seed 0, activate, one live frame on a laid-out render
//     host is non-blank; the core is pp-001 and not solved; the presenter declares exactly the frame probes of
//     `PhasePrismFrameProbes` (backdrop-top-left and backdrop-bottom-left, both "dark"), each a `FrameColorClass`
//     that the drawn frame shows at its point; the probes hold once pp-001 is won by its certified witness
//     (`PrismShellTest.win`, the shared `ExperienceShellKit.win` of S5).
//   - thePanelChoosesChamberOneAndTurnsItsPhaseAsTheBareCore: the panel's picker buttons choose chamber c
//     ("pp.choose-chamber.c", on pp-001 chamber 0, "Choose Chamber 1"), Phase + ("pp.phase-plus") sends
//     `prism.phase [c, 1]` and Phase − ("pp.phase-minus") `prism.phase [c, -1]`; c and the direction are f, the open
//     level's first witness move (the scenarios' nudge rule, read from the curriculum, not written here); a step
//     without a choice sends nothing and says "Select a chamber or a source first"; each accepted step changes the
//     digest to the bare engine's (`ExperienceEngine<PhasePrismExperienceCore>`, seed 0) after the same actions and
//     grows the port's revision by one; the first step moves chamber c off its start phase, the opposite step brings
//     it back. Check ("pp.commit") is the shared scaffold's `play.commit`.
//   - aPhaseTurnAndItsInverseEqualTheBareCore (`PresenterChecks.moveAndBack`): f through the shell and its inverse
//     through the port each equal the bare core's, the inverse spends a move, the frame after both is non-blank.
//   - theSummaryNamesLevelOneItsChambersPacketsRingsTrapsAndMoves: the spoken summary starts "Phase Prism." and names
//     level 1, its chambers, its packets, its target rings (the beads), its traps when it has any (pp-001 has none)
//     and the moves of the budget (the words "level 1", "chamber", "packet", "bead", "trap" and "moves 0 of 5");
//     the port carries it.
//   - everyTierKeepsTheDigest (`PresenterChecks.tiers`): tiers 0 … 3 each draw a non-blank frame and keep the digest;
//     tier 4 is refused with `invalidTier(4, tiers: 4)`; the presenter's draw tier is the core's
//     (`PhasePrismPresenter.drawTier`, `drawTier(lookCount:)`).
//   - aForcedLitFallbackKeepsTheDigestAndDeclaresNoProbe (`PresenterChecks.forcedLitFallback`, S6; research R9): the
//     lit drawing's build seam (`failAfterBuildsForTesting` at its `partBuilds`) and `shedCaches()` make the next
//     frame's rebuild fail: the drawing reports a `fallbackReason`, keeps no lit part, the unlit fallback
//     (`PhasePrismGeometryDrawing`) draws a non-blank frame, the digest is kept and the presenter declares no frame
//     probe; play under the fallback (the nudge's inverse) equals the bare core; the close leaves zero live GL
//     objects.
//   - deactivationLeavesNoLiveGLObject (`PresenterChecks.deactivation`): begin, destroy the host, finish: inactive,
//     the presenter torn down, zero live and zero leaked GL objects.
//   - aMemoryWarningThenCloseLeavesNoLiveGLObject (`PresenterChecks.memoryWarning`): the memory warning and
//     `shedCaches()` grow no GL object, the next frame is drawn, the close leaves zero live and zero leaked GL objects.
//   - levelOneIsWonByItsCertifiedWitness (C3 `PresenterChecks.witnessWin`): `level.open [1]` and pp-001's certified
//     witness (the curriculum entry's `moves` through `PhasePrismReplay.actions(for:)`, each action as the
//     presenter's control: `prism.phase [0, 1]`, then `play.commit`) end in `level-solved`; the presenter's probe
//     values then read level "pp-001", solved "true"; the witness's first control is `prism.phase [0, 1]`.
//   - twelveOpenCloseCyclesStayWithinTwoMiB (suite PhasePrismPresenterMemoryTests, `PresenterChecks.memoryCycles`):
//     12 open-draw-close cycles, each ending with zero live GL objects; the footprint after each cycle is printed as
//     `PROBE presenter-memory cycle=<n> footprint=<bytes>`; the growth from cycle 1 to cycle 12 stays under 2 MiB only
//     when `PHASE_PRISM_MEMORY_ISOLATED` (`FootprintCycles.isolatedKey(game: "phase-prism")`) is "1" (the regression
//     command runs the memory suites alone with the switch).
// The nudge of the shared checks is f, `prism.phase [c, direction]` or `prism.harmonic [p, direction]` of the open
// level's first witness move (on pp-001 `prism.phase [0, 1]`). `PrismShellTest` (PhasePrismShellTest.swift) holds the
// kit and the game's helpers. Seed 0 everywhere; frames are small (96 × 96 pixels off screen, 128 × 128 points live).
// No sleep, no clock, no wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import Foundation
import PhasePrismCore
import PhasePrismScene
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import PhasePrismExperience

/// The presenter of Phase Prism inside the one app's shell: first frame and probes, the panel's chamber choice and
/// phase steps against the bare core, the move and its inverse, the summary, the tiers, the forced lit fallback,
/// teardown, the memory warning and the win of pp-001.
@Suite(.serialized) @MainActor struct PhasePrismPresenterTests {
    /// The open-close cycles of the memory suite.
    static let cycles: Int = 12
    /// The footprint growth bound of the memory suite: 2 MiB.
    static let memoryBound: Int = 2 * 1_048_576

    /// The shell kit.
    let kit: PrismShellTest.Kit = PrismShellTest.kit

    // MARK: - First frame and probes

    @Test func openingDrawsTheFirstLevel() async throws {
        try await PresenterChecks.opening(kit, openingID: PrismShellTest.openingID,
                                          solvedCode: PuzzleCoreParts.solvedCode,
                                          probes: PrismShellTest.expectedProbes,
                                          win: PrismShellTest.win)
    }

    // MARK: - Panel

    @Test func thePanelChoosesChamberOneAndTurnsItsPhaseAsTheBareCore() async throws {
        let shell: PrismShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
        let presenter: PhasePrismPresenter = shell.presenter
        _ = shell.controls
        _ = shell.accessibilitySummary
        let opening: String = try kit.digest(shell)
        let bareOpening: String = try await kit.bareDigest([])
        #expect(opening == bareOpening, "the opening equals the bare core's")

        // The panel's identifiers of the chamber and its steps.
        let first: PrismMove = try PrismShellTest.firstMove(shell)
        let chamber: Int = try PrismShellTest.nudgeChamber(shell)
        #expect(chamber == 0, "pp-001's first witness move is on chamber 0: \(chamber)")
        #expect(first.direction == 1, "pp-001's first witness move is Phase +: \(first.direction)")
        #expect(PhasePrismPresenter.identifier("choose-chamber.\(chamber)") == "pp.choose-chamber.\(chamber)")
        #expect(PhasePrismPresenter.identifier("choose-packet.0") == "pp.choose-packet.0")
        #expect(PhasePrismPresenter.identifier("phase-minus") == "pp.phase-minus")
        #expect(PhasePrismPresenter.identifier("phase-plus") == "pp.phase-plus")
        #expect(PhasePrismPresenter.identifier("harmonic-minus") == "pp.harmonic-minus")
        #expect(PhasePrismPresenter.identifier("harmonic-plus") == "pp.harmonic-plus")
        #expect(PhasePrismPresenter.identifier("commit") == "pp.commit")

        // A step without a choice sends nothing.
        #expect(presenter.mirror.pickedChamber == nil, "nothing chosen at the opening")
        #expect(presenter.mirror.pickedText == PhasePrismPresenter.nothingChosenText)
        let quietRevision: Int = shell.port.revision
        kit.step(shell)
        presenter.stepPicked(dial: .phase, direction: first.direction)
        #expect(shell.port.revision == quietRevision, "a step without a choice sends nothing")
        #expect(try kit.digest(shell) == opening, "a step without a choice keeps the digest")
        #expect(presenter.message == PhasePrismInputMap.selectDialFirst,
                "message: \(presenter.message ?? "none")")

        // Choose chamber c, then turn its phase in f's direction (Phase + on pp-001).
        let start: PrismSetting = try PrismShellTest.setting(shell)
        try #require(chamber < start.phases.count, "no phase for chamber \(chamber)")
        presenter.pickChamber(chamber)
        #expect(presenter.mirror.pickedChamber == chamber, "chamber \(chamber) chosen")
        #expect(presenter.mirror.pickedText == PhasePrismInputMap.chamberLabel(chamber),
                "choice: \(presenter.mirror.pickedText)")
        let up: PrismShellTest.Control = PrismShellTest.command(first)
        #expect(up.control == "prism.phase" && up.values == [Double(chamber), Double(first.direction)],
                "f as the panel's step: \(up.control) \(up.values)")
        let revision: Int = shell.port.revision
        kit.step(shell)
        presenter.stepPicked(dial: .phase, direction: first.direction)
        #expect(shell.port.revision == revision + 1, "one revision for the first step")
        let stepped: String = try kit.digest(shell)
        #expect(stepped != opening, "an accepted step changes the digest")
        let bareStepped: String = try await kit.bareDigest([up])
        #expect(stepped == bareStepped, "the first step equals the bare core's \(up.control) \(up.values)")
        let afterUp: PrismSetting = try PrismShellTest.setting(shell)
        #expect(afterUp.phases[chamber] != start.phases[chamber],
                "chamber \(chamber): phase \(start.phases[chamber]) → \(afterUp.phases[chamber])")
        #expect(kit.nonBlank(try kit.still(host)), "the frame after the first step")

        // The opposite step brings the chosen chamber back.
        let down: PrismShellTest.Control = try PrismShellTest.back(up)
        let downRevision: Int = shell.port.revision
        kit.step(shell)
        presenter.stepPicked(dial: .phase, direction: -first.direction)
        #expect(shell.port.revision == downRevision + 1, "one revision for the opposite step")
        let back: String = try kit.digest(shell)
        #expect(back != stepped, "an accepted step changes the digest (a move is spent)")
        let bareBack: String = try await kit.bareDigest([up, down])
        #expect(back == bareBack, "the opposite step equals the bare core's")
        let afterDown: PrismSetting = try PrismShellTest.setting(shell)
        #expect(afterDown == start, "the chambers back at their start phases")
        #expect(kit.nonBlank(try kit.still(host)), "the frame after the opposite step")
        try kit.close(shell, host, label: "panel")
    }

    // MARK: - Move and back

    @Test func aPhaseTurnAndItsInverseEqualTheBareCore() async throws {
        try await PresenterChecks.moveAndBack(
            kit, spent: true, noun: "turn", label: "turn",
            moves: { (shell: PrismShellTest.Shell) throws
                -> (move: PrismShellTest.Control, back: PrismShellTest.Control) in
                let move: PrismShellTest.Control = try PrismShellTest.nudge(shell)
                return (move: move, back: try PrismShellTest.back(move))
            })
    }

    // MARK: - Words

    @Test func theSummaryNamesLevelOneItsChambersPacketsRingsTrapsAndMoves() async throws {
        let shell: PrismShellTest.Shell = try await kit.open()
        let level: PhasePrismLevel = try kit.core(shell).play.level
        #expect(!level.chambers.isEmpty, "\(level.id) has chambers")
        #expect(!level.packets.isEmpty, "\(level.id) has packets")
        let summary: String = shell.accessibilitySummary
        let lower: String = summary.lowercased()
        #expect(summary.hasPrefix(PhasePrismPresenter.summaryPrefix), "summary: \(summary)")
        #expect(summary.hasPrefix("Phase Prism."), "summary: \(summary)")
        #expect(lower.contains("level 1"), "summary: \(summary)")
        #expect(lower.contains("chamber"), "summary: \(summary)")
        #expect(lower.contains("packet"), "summary: \(summary)")
        #expect(lower.contains("bead"), "summary: \(summary)")
        #expect(lower.contains("moves 0 of \(level.budget)"), "summary: \(summary)")
        if !level.traps.isEmpty {
            #expect(lower.contains("trap"), "summary: \(summary)")
            #expect(summary.contains(PhasePrismInputMap.cageLabel(0, level: level)), "summary: \(summary)")
        }
        #expect(summary.contains(PhasePrismInputMap.chamberLabel(0)), "summary: \(summary)")
        #expect(summary.contains(PhasePrismInputMap.sourceLabel(0)), "summary: \(summary)")
        #expect(summary.contains(PhasePrismInputMap.ringLabel(0, level: level)), "summary: \(summary)")
        #expect(shell.port.summary == summary, "the port carries the summary")
        let host: RenderHost = try kit.offscreenHost(shell)
        try kit.close(shell, host, label: "summary")
    }

    // MARK: - Tiers

    /// The core's tier as the shared check reads it, or −1 when the presenter would draw another tier (the four looks
    /// of `PrismLookTable.standard` cover tiers 0 … 3, so `drawTier(lookCount:)` is the core's tier itself); a −1
    /// fails the check's "the core's tier <n>".
    @Test func everyTierKeepsTheDigest() async throws {
        try await PresenterChecks.tiers(kit, nudge: PrismShellTest.nudge,
                                        coreTier: { (core: PhasePrismExperienceCore) -> Int in
                                            PhasePrismPresenter.drawTier(core) == core.qualityTier
                                                ? core.qualityTier : -1
                                        })
    }

    // MARK: - Forced lit fallback

    @Test func aForcedLitFallbackKeepsTheDigestAndDeclaresNoProbe() async throws {
        try await PresenterChecks.forcedLitFallback(
            kit, nudge: PrismShellTest.nudge, probeCount: PrismShellTest.probeNames.count,
            drawing: { (presenter: PhasePrismPresenter) -> PhasePrismLitDrawing? in presenter.drawing },
            gpuParts: { (drawing: PhasePrismLitDrawing) -> Int in drawing.gpuParts },
            force: { (drawing: PhasePrismLitDrawing) in
                drawing.failAfterBuildsForTesting = drawing.partBuilds
            },
            play: { (shell: PrismShellTest.Shell, nudged: PrismShellTest.Control) throws
                -> PrismShellTest.Control in
                let unlit: PhasePrismGeometryDrawing? = shell.presenter.drawing?.fallback
                #expect(unlit != nil, "the fallback is the flat PhasePrismGeometryDrawing")
                return try PrismShellTest.back(nudged)
            })
    }

    // MARK: - Teardown and memory

    @Test func deactivationLeavesNoLiveGLObject() async throws {
        try await PresenterChecks.deactivation(kit)
    }

    @Test func aMemoryWarningThenCloseLeavesNoLiveGLObject() async throws {
        try await PresenterChecks.memoryWarning(kit, nudge: PrismShellTest.nudge)
    }

    // MARK: - Win

    @Test func levelOneIsWonByItsCertifiedWitness() async throws {
        let controls: [PrismShellTest.Control] = try await PresenterChecks.witnessWin(
            kit, openingID: PrismShellTest.openingID, moves: "turns at least one dial",
            witness: PrismShellTest.witness, win: PrismShellTest.win,
            probeValues: PhasePrismPresenter.probeValues)
        #expect(controls.first?.control == "prism.phase" && controls.first?.values == [0, 1],
                "pp-001's witness starts with prism.phase [0, 1]: \(controls.first?.values ?? [])")
    }
}

/// The 12 open-close cycles in a suite of their own, so the regression command can run it alone in the isolated
/// memory process (`PhasePrismExperienceTests/PhasePrismPresenterMemoryTests`; a test id finer than a class is
/// refused).
@Suite(.serialized) @MainActor struct PhasePrismPresenterMemoryTests {
    @Test func twelveOpenCloseCyclesStayWithinTwoMiB() async throws {
        try await PresenterChecks.memoryCycles(PrismShellTest.kit, nudge: PrismShellTest.nudge,
                                               cycles: PhasePrismPresenterTests.cycles,
                                               bound: PhasePrismPresenterTests.memoryBound,
                                               isolatedKey: PrismShellTest.isolatedKey)
    }
}
#endif
