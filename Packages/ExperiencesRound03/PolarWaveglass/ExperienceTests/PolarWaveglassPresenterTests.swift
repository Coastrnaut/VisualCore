// PolarWaveglassPresenterTests — feature R03-G09-10 T-R03G0910-024 (agent E) (FR-R03G0910-002, 004; SC-R03G0910-003;
// research R7; contracts/api.md; after PhasePrismPresenterTests of R03-G08-10 on the shared kits:
// `ExperienceShellKit` with its S5 witness helpers, `PresenterChecks` with its S6 forced lit fallback, the R03-G07-10
// `moveAndBack` and the R03-G08-10 C3 `witnessWin`, all of VisualCoreExperienceHost). The shell of the one app around
// `PolarWaveglassPresenter` (iOS simulator only), built by the tests' factory
// `PolarWaveglassExperience.make(id:reduceMotion:reduceFlashing:)` through `PolarShellTest.kit`:
//   - openingDrawsTheFirstLevel (`PresenterChecks.opening`): seed 0, activate, one live frame on a laid-out render
//     host is non-blank; the core is pw-001 and not solved; the presenter declares exactly the frame probes of
//     `PolarWaveglassFrameProbes` (backdrop-top-left and backdrop-bottom-left, both "dark"), each a `FrameColorClass`
//     that the drawn frame shows at its point; the probes hold once pw-001 is won by its certified witness
//     (`PolarShellTest.win`, the shared `ExperienceShellKit.win` of S5).
//   - thePanelIdentifiersAndLabelsArePolarWaveglasss: the identifiers "pw.choose-lens.0",
//     "pw.choose-dial.<petals|amplitude|twist>", "pw.step-minus", "pw.step-plus", "pw.picked", "pw.lens.0" and
//     "pw.commit"; lens 0's picker label "Choose Lens 1"; the choice line's words.
//   - thePanelChoosesLensOneAndItsTwistAndStepsAsTheBareCore: the panel's lens picker ("pw.choose-lens.0", label
//     "Choose Lens 1") and dial picker ("pw.choose-dial.twist") choose lens 0's twist, Step − ("pw.step-minus") sends
//     `polar.twist [0, -1]` and Step + ("pw.step-plus") `polar.twist [0, 1]`; the lens, the dial and the direction are
//     f, the open level's first witness move (the scenarios' nudge rule, read from the curriculum, not written here);
//     a step without a lens and a dial chosen sends nothing and says "Select a dial first"; each accepted step changes
//     the digest to the bare engine's (`ExperienceEngine<PolarWaveglassExperienceCore>`, seed 0) after the same
//     actions and grows the port's revision by one; Step − moves lens 0's twist off its start, Step + brings it back.
//     Check ("pw.commit") is the shared scaffold's `play.commit`.
//   - aDialStepAndItsInverseEqualTheBareCore (`PresenterChecks.moveAndBack`): f through the shell and its inverse
//     through the port each equal the bare core's, the inverse spends a move, the frame after both is non-blank.
//   - theSummaryNamesLevelOneItsLensDialsGatesShardsCrestsAndMoves: the spoken summary starts "Polar Waveglass." and
//     names level 1, lens 1 and its three dials ("Lens 1 petals", "Lens 1 amplitude", "Lens 1 twist"), its gates
//     ("Gate 1"), its shards when it has any, the rim's crests when the shown snapshot has any ("Crest at spoke …")
//     and the moves of the budget ("Moves 0 of 6"); the port carries it.
//   - everyTierKeepsTheDigest (`PresenterChecks.tiers`): tiers 0 … 3 each draw a non-blank frame and keep the digest;
//     tier 4 is refused with `invalidTier(4, tiers: 4)`; the presenter's draw tier is the core's
//     (`PolarWaveglassPresenter.drawTier`, `drawTier(lookCount:)` over the four looks of `WaveglassLookTable`).
//   - aForcedLitFallbackKeepsTheDigestAndDeclaresNoProbe (`PresenterChecks.forcedLitFallback`, S6): the lit drawing's
//     build seam (`failAfterBuildsForTesting` at its `partBuilds`) and `shedCaches()` make the next frame's rebuild
//     fail: the drawing reports a `fallbackReason`, keeps no lit part, the unlit fallback
//     (`PolarWaveglassGeometryDrawing`) draws a non-blank frame, the digest is kept and the presenter declares no
//     frame probe; play under the fallback (the nudge's inverse) equals the bare core; the close leaves zero live GL
//     objects.
//   - deactivationLeavesNoLiveGLObject (`PresenterChecks.deactivation`): begin, destroy the host, finish: inactive,
//     the presenter torn down, zero live and zero leaked GL objects.
//   - aMemoryWarningThenCloseLeavesNoLiveGLObject (`PresenterChecks.memoryWarning`): the memory warning and
//     `shedCaches()` grow no GL object, the next frame is drawn, the close leaves zero live and zero leaked GL objects.
//   - levelOneIsWonByItsCertifiedWitness (C3 `PresenterChecks.witnessWin`): `level.open [1]` and pw-001's certified
//     witness (the curriculum entry's `moves` through `PolarWaveglassReplay.actions(for:)`, each action as the
//     presenter's control: `polar.twist [0, -1]` twice, then `play.commit`) end in `level-solved`; the presenter's
//     probe values then read level "pw-001", solved "true".
//   - twelveOpenCloseCyclesStayWithinTwoMiB (suite PolarWaveglassPresenterMemoryTests, `PresenterChecks.memoryCycles`):
//     12 open-draw-close cycles, each ending with zero live GL objects; the footprint after each cycle is printed as
//     `PROBE presenter-memory cycle=<n> footprint=<bytes>`; the growth from cycle 1 to cycle 12 stays under 2 MiB only
//     when `POLAR_WAVEGLASS_MEMORY_ISOLATED` (`FootprintCycles.isolatedKey(game: "polar-waveglass")`) is "1" (the
//     regression command runs the memory suites alone with the switch).
// The nudge of the shared checks is f, `polar.<dial> [lens, direction]` of the open level's first witness move (on
// pw-001 `polar.twist [0, -1]`). `PolarShellTest` (PolarWaveglassShellTest.swift) holds the kit and the game's
// helpers. Seed 0 everywhere; frames are small (96 × 96 pixels off screen, 128 × 128 points live). No sleep, no clock,
// no wall-clock assertion. Explicit types, plain loops; every expectation's message is built as a String first.
#if os(iOS)
import Foundation
import PolarWaveglassCore
import PolarWaveglassScene
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import PolarWaveglassExperience

/// The presenter of Polar Waveglass inside the one app's shell: first frame and probes, the panel's lens and dial
/// choice and steps against the bare core, the move and its inverse, the summary, the tiers, the forced lit fallback,
/// teardown, the memory warning and the win of pw-001.
@Suite(.serialized) @MainActor struct PolarWaveglassPresenterTests {
    /// The open-close cycles of the memory suite.
    static let cycles: Int = 12
    /// The footprint growth bound of the memory suite: 2 MiB.
    static let memoryBound: Int = 2 * 1_048_576

    /// The shell kit.
    let kit: PolarShellTest.Kit = PolarShellTest.kit

    /// Records `message` unless `condition` holds.
    private static func check(_ condition: Bool, _ message: String,
                              sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(condition, Comment(rawValue: message), sourceLocation: sourceLocation)
    }

    // MARK: - First frame and probes

    @Test func openingDrawsTheFirstLevel() async throws {
        try await PresenterChecks.opening(kit, openingID: PolarShellTest.openingID,
                                          solvedCode: PuzzleCoreParts.solvedCode,
                                          probes: PolarShellTest.expectedProbes,
                                          win: PolarShellTest.win)
    }

    // MARK: - Panel

    @Test func thePanelIdentifiersAndLabelsArePolarWaveglasss() throws {
        Self.check(PolarWaveglassPresenter.identifier("choose-lens.0") == "pw.choose-lens.0", "lens picker id")
        Self.check(PolarWaveglassPresenter.identifier("choose-dial.petals") == "pw.choose-dial.petals",
                   "petals picker id")
        Self.check(PolarWaveglassPresenter.identifier("choose-dial.amplitude") == "pw.choose-dial.amplitude",
                   "amplitude picker id")
        Self.check(PolarWaveglassPresenter.identifier("choose-dial.twist") == "pw.choose-dial.twist",
                   "twist picker id")
        Self.check(PolarWaveglassPresenter.identifier("step-minus") == "pw.step-minus", "Step − id")
        Self.check(PolarWaveglassPresenter.identifier("step-plus") == "pw.step-plus", "Step + id")
        Self.check(PolarWaveglassPresenter.identifier("picked") == "pw.picked", "choice line id")
        Self.check(PolarWaveglassPresenter.identifier("lens.0") == "pw.lens.0", "lens reading id")
        Self.check(PolarWaveglassPresenter.identifier("commit") == "pw.commit", "Check id")
        // The lens picker's accessibility label is "Choose " and the lens row's label: "Choose Lens 1" for lens 0.
        let catalog: PolarCurriculum = try PolarWaveglassGame.loadCatalog()
        let entry: PolarCurriculumEntry = try PolarShellTest.Kit.curriculumEntry(catalog.entries, 1)
        let level: PolarWaveglassLevel = entry.level
        let rows: PolarWaveglassRows = PolarWaveglassPresenter.rows(
            level: level, play: PolarWaveglassPlay(level: level), setting: level.startSetting, snapshot: nil)
        let label: String = "Choose " + (rows.lenses.first?.label ?? "none")
        Self.check(label == "Choose Lens 1", "lens 0's picker label: \(label)")
        let dialLabel: String = PolarWaveglassPresenter.pickedText(lens: nil, dial: .twist)
        Self.check(dialLabel == "Twist", "the twist picker's label: \(dialLabel)")
        let picked: String = PolarWaveglassPresenter.pickedText(lens: 0, dial: .twist)
        Self.check(picked == "Lens 1 twist", "the choice line: \(picked)")
        let nothing: String = PolarWaveglassPresenter.pickedText(lens: nil, dial: nil)
        Self.check(nothing == PolarWaveglassPresenter.nothingChosenText, "the empty choice line: \(nothing)")
    }

    @Test func thePanelChoosesLensOneAndItsTwistAndStepsAsTheBareCore() async throws {
        let shell: PolarShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
        let presenter: PolarWaveglassPresenter = shell.presenter
        _ = shell.controls
        _ = shell.accessibilitySummary
        let opening: String = try kit.digest(shell)
        let bareOpening: String = try await kit.bareDigest([])
        Self.check(opening == bareOpening, "the opening equals the bare core's")

        // f on pw-001: lens 0's twist, Step −.
        let first: PolarWaveglassPuzzle.Move = try PolarShellTest.firstMove(shell)
        let lens: Int = first.variable.lens
        let dial: PolarDial = first.variable.dial
        Self.check(lens == 0, "pw-001's first witness move is on lens 0: \(lens)")
        Self.check(dial == .twist, "pw-001's first witness move turns the twist: \(dial.rawValue)")
        Self.check(first.direction == -1, "pw-001's first witness move is Step −: \(first.direction)")

        // A step without a lens and a dial chosen sends nothing.
        Self.check(presenter.mirror.pickedLens == nil && presenter.mirror.pickedKind == nil, "nothing chosen")
        Self.check(presenter.mirror.pickedText == PolarWaveglassPresenter.nothingChosenText,
                   "choice: \(presenter.mirror.pickedText)")
        let quietRevision: Int = shell.port.revision
        kit.step(shell)
        presenter.stepPicked(direction: first.direction)
        Self.check(shell.port.revision == quietRevision, "a step without a choice sends nothing")
        Self.check(try kit.digest(shell) == opening, "a step without a choice keeps the digest")
        let quietMessage: String = presenter.message ?? "none"
        Self.check(quietMessage == PolarWaveglassInputMap.selectDialFirst, "message: \(quietMessage)")

        // Choose lens 0 ("pw.choose-lens.0"): a lens alone still sends nothing.
        presenter.pickLens(lens)
        Self.check(presenter.mirror.pickedLens == lens, "lens \(lens) chosen")
        Self.check(presenter.mirror.pickedText == "Lens \(lens + 1)", "choice: \(presenter.mirror.pickedText)")
        let lensRevision: Int = shell.port.revision
        kit.step(shell)
        presenter.stepPicked(direction: first.direction)
        Self.check(shell.port.revision == lensRevision, "a lens without a dial sends nothing")

        // Choose the twist ("pw.choose-dial.twist"), then Step − ("pw.step-minus").
        let start: PolarSetting = try PolarShellTest.setting(shell)
        let noTwist: String = "no twist for lens \(lens)"
        try #require(lens < start.twists.count, Comment(rawValue: noTwist))
        presenter.pickDial(dial)
        Self.check(presenter.mirror.pickedKind == dial, "\(dial.rawValue) chosen")
        let chosenText: String = PolarWaveglassInputMap.dialLabel(PolarVariable(lens: lens, dial: dial))
        Self.check(presenter.mirror.pickedText == chosenText, "choice: \(presenter.mirror.pickedText)")
        let down: PolarShellTest.Control = PolarShellTest.command(first)
        Self.check(down.control == "polar.twist" && down.values == [0, -1],
                   "f as the panel's step: \(down.control) \(down.values)")
        let revision: Int = shell.port.revision
        kit.step(shell)
        presenter.stepPicked(direction: first.direction)
        Self.check(shell.port.revision == revision + 1, "one revision for Step −")
        let stepped: String = try kit.digest(shell)
        Self.check(stepped != opening, "an accepted step changes the digest")
        let bareStepped: String = try await kit.bareDigest([down])
        Self.check(stepped == bareStepped, "Step − equals the bare core's \(down.control) \(down.values)")
        let afterDown: PolarSetting = try PolarShellTest.setting(shell)
        Self.check(afterDown.twists[lens] != start.twists[lens],
                   "lens \(lens): twist \(start.twists[lens]) → \(afterDown.twists[lens])")
        Self.check(kit.nonBlank(try kit.still(host)), "the frame after Step −")

        // Step + ("pw.step-plus") brings the twist back.
        let up: PolarShellTest.Control = try PolarShellTest.back(down)
        let upRevision: Int = shell.port.revision
        kit.step(shell)
        presenter.stepPicked(direction: -first.direction)
        Self.check(shell.port.revision == upRevision + 1, "one revision for Step +")
        let back: String = try kit.digest(shell)
        Self.check(back != stepped, "an accepted step changes the digest (a move is spent)")
        let bareBack: String = try await kit.bareDigest([down, up])
        Self.check(back == bareBack, "Step + equals the bare core's \(up.control) \(up.values)")
        let afterUp: PolarSetting = try PolarShellTest.setting(shell)
        Self.check(afterUp == start, "lens \(lens)'s twist back at its start")
        Self.check(kit.nonBlank(try kit.still(host)), "the frame after Step +")
        try kit.close(shell, host, label: "panel")
    }

    // MARK: - Move and back

    @Test func aDialStepAndItsInverseEqualTheBareCore() async throws {
        try await PresenterChecks.moveAndBack(
            kit, spent: true, noun: "step", label: "step",
            moves: { (shell: PolarShellTest.Shell) throws
                -> (move: PolarShellTest.Control, back: PolarShellTest.Control) in
                let move: PolarShellTest.Control = try PolarShellTest.nudge(shell)
                return (move: move, back: try PolarShellTest.back(move))
            })
    }

    // MARK: - Words

    @Test func theSummaryNamesLevelOneItsLensDialsGatesShardsCrestsAndMoves() async throws {
        let shell: PolarShellTest.Shell = try await kit.open()
        let level: PolarWaveglassLevel = try kit.core(shell).play.level
        Self.check(!level.lenses.isEmpty, "\(level.id) has lenses")
        Self.check(!level.gates.isEmpty, "\(level.id) has gates")
        let summary: String = shell.accessibilitySummary
        let shown: String = "summary: \(summary)"
        Self.check(summary.hasPrefix(PolarWaveglassPresenter.summaryPrefix), shown)
        Self.check(summary.hasPrefix("Polar Waveglass."), shown)
        Self.check(summary.contains("Level 1 of 100, pw-001."), shown)
        let dials: [PolarDial] = [.petals, .amplitude, .twist]
        for dial in dials {
            Self.check(summary.contains(PolarWaveglassInputMap.dialLabel(PolarVariable(lens: 0, dial: dial))), shown)
        }
        Self.check(summary.contains(PolarWaveglassInputMap.gateLabel(0)), shown)
        if !level.shards.isEmpty {
            Self.check(summary.contains(PolarWaveglassInputMap.shardLabel(0)), shown)
        }
        if let snapshot = shell.presenter.currentSnapshot, !snapshot.rim.crests.isEmpty {
            Self.check(summary.contains(PolarWaveglassInputMap.crestLabel(0, snapshot: snapshot)), shown)
        }
        Self.check(summary.contains("Moves 0 of \(level.budget)."), shown)
        Self.check(shell.port.summary == summary, "the port carries the summary")
        let host: RenderHost = try kit.offscreenHost(shell)
        try kit.close(shell, host, label: "summary")
    }

    // MARK: - Tiers

    /// The core's tier as the shared check reads it, or −1 when the presenter would draw another tier (the four looks
    /// of `WaveglassLookTable.standard` cover tiers 0 … 3, so `drawTier(lookCount:)` is the core's tier itself); a −1
    /// fails the check's "the core's tier <n>".
    @Test func everyTierKeepsTheDigest() async throws {
        try await PresenterChecks.tiers(kit, nudge: PolarShellTest.nudge,
                                        coreTier: { (core: PolarWaveglassExperienceCore) -> Int in
                                            PolarWaveglassPresenter.drawTier(core) == core.qualityTier
                                                ? core.qualityTier : -1
                                        })
    }

    // MARK: - Forced lit fallback

    @Test func aForcedLitFallbackKeepsTheDigestAndDeclaresNoProbe() async throws {
        try await PresenterChecks.forcedLitFallback(
            kit, nudge: PolarShellTest.nudge, probeCount: PolarShellTest.probeNames.count,
            drawing: { (presenter: PolarWaveglassPresenter) -> PolarWaveglassLitDrawing? in presenter.drawing },
            gpuParts: { (drawing: PolarWaveglassLitDrawing) -> Int in drawing.gpuParts },
            force: { (drawing: PolarWaveglassLitDrawing) in
                drawing.failAfterBuildsForTesting = drawing.partBuilds
            },
            play: { (shell: PolarShellTest.Shell, nudged: PolarShellTest.Control) throws
                -> PolarShellTest.Control in
                let unlit: PolarWaveglassGeometryDrawing? = shell.presenter.drawing?.fallback
                let message: String = "the fallback is the flat PolarWaveglassGeometryDrawing"
                #expect(unlit != nil, Comment(rawValue: message))
                return try PolarShellTest.back(nudged)
            })
    }

    // MARK: - Teardown and memory

    @Test func deactivationLeavesNoLiveGLObject() async throws {
        try await PresenterChecks.deactivation(kit)
    }

    @Test func aMemoryWarningThenCloseLeavesNoLiveGLObject() async throws {
        try await PresenterChecks.memoryWarning(kit, nudge: PolarShellTest.nudge)
    }

    // MARK: - Win

    @Test func levelOneIsWonByItsCertifiedWitness() async throws {
        let controls: [PolarShellTest.Control] = try await PresenterChecks.witnessWin(
            kit, openingID: PolarShellTest.openingID, moves: "steps at least one dial",
            witness: PolarShellTest.witness, win: PolarShellTest.win,
            probeValues: PolarWaveglassPresenter.probeValues)
        let firstValues: [Double] = controls.first?.values ?? []
        Self.check(controls.first?.control == "polar.twist" && firstValues == [0, -1],
                   "pw-001's witness starts with polar.twist [0, -1]: \(firstValues)")
    }
}

/// The 12 open-close cycles in a suite of their own, so the regression command can run it alone in the isolated
/// memory process (`PolarWaveglassExperienceTests/PolarWaveglassPresenterMemoryTests`; a test id finer than a class
/// is refused).
@Suite(.serialized) @MainActor struct PolarWaveglassPresenterMemoryTests {
    @Test func twelveOpenCloseCyclesStayWithinTwoMiB() async throws {
        try await PresenterChecks.memoryCycles(PolarShellTest.kit, nudge: PolarShellTest.nudge,
                                               cycles: PolarWaveglassPresenterTests.cycles,
                                               bound: PolarWaveglassPresenterTests.memoryBound,
                                               isolatedKey: PolarShellTest.isolatedKey)
    }
}
#endif
