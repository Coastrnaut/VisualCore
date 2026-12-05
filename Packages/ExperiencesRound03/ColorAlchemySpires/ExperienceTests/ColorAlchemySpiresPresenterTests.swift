// ColorAlchemySpiresPresenterTests — feature R03-G05-10 T-R03G0510-010 (agent H) (FR-R03G0510-002, 004;
// contracts/api.md; after HarmonicArchipelagoPresenterTests of R03-G04-10 on the shared kits of R03-G05-10: lifts P1
// and P2, `ExperienceShellKit` and `PresenterChecks` of VisualCoreExperienceHost). The shell of the one app around
// `ColorAlchemySpiresPresenter` (iOS simulator only), built by the tests' factory
// `ColorAlchemySpiresExperience.make(id:reduceMotion:reduceFlashing:)` through `SpiresShellTest.kit`:
//   - openingDrawsTheFirstLevel (`PresenterChecks.opening`): seed 0, activate, one live frame on a laid-out render
//     host is non-blank; the core is cas-001 and not solved; the presenter declares exactly the frame probes of
//     `ColorAlchemySpiresFrameProbes` (backdrop-top-left and backdrop-bottom-left, both "dark"), each a
//     `FrameColorClass` that the drawn frame shows at its point; the probes hold once cas-001 is won by its certified
//     witness.
//   - thePanelPlacesAndLiftsADiscAsTheBareCore: the panel's picker chooses plinth c ("cas.plinth.c") and kind k
//     ("cas.kind.k"), Place ("cas.place") sends `spire.place [c, k]` and Lift ("cas.lift") `spire.lift [c]`; c is
//     cas-001's first open plinth and k the first kind its start tray holds (the scenarios' nudge rule,
//     `ColorAlchemySpiresScenarios.movePairs`); Place without a choice changes nothing; each accepted action changes
//     the digest to the bare engine's (`ExperienceEngine<ColorAlchemySpiresExperienceCore>`, seed 0) after the same
//     actions and grows the port's revision by one; the place puts kind k on top of c, the lift restores c's start
//     stack. Check ("cas.commit") is the shared scaffold's `play.commit`.
//   - theSummaryNamesLevelOneItsPlinthsAndBeams: the spoken summary starts "Color Alchemy Spires." and names level 1,
//     its plinths and beams (the words "level 1", "plinth" and "beam"); the port carries it.
//   - everyTierKeepsTheDigest (`PresenterChecks.tiers`): tiers 0 … 3 each draw a non-blank frame and keep the digest;
//     tier 4 is refused with `invalidTier(4, tiers: 4)`.
//   - aForcedLitFallbackKeepsTheDigestAndDeclaresNoProbe: the lit drawing's build seam (`failAfterBuildsForTesting`
//     at its current build count) and `shedCaches()` make the next frame's rebuild fail: the drawing reports a
//     `fallbackReason`, the unlit Lambert fallback draws a non-blank frame, the digest is kept and the presenter
//     declares no frame probe; play under the fallback equals the bare core; the close leaves zero live GL objects.
//   - deactivationLeavesNoLiveGLObject (`PresenterChecks.deactivation`): begin, destroy the host, finish: inactive,
//     the presenter torn down, zero live and zero leaked GL objects.
//   - aMemoryWarningThenCloseLeavesNoLiveGLObject (`PresenterChecks.memoryWarning`): the memory warning and
//     `shedCaches()` grow no GL object, the next frame is drawn, the close leaves zero live and zero leaked GL objects.
//   - twelveOpenCloseCyclesStayWithinTwoMiB (suite ColorAlchemySpiresPresenterMemoryTests,
//     `PresenterChecks.memoryCycles`): 12 open-draw-close cycles, each ending with zero live GL objects; the footprint
//     after each cycle is printed as `PROBE presenter-memory cycle=<n> footprint=<bytes>`; the growth from cycle 1 to
//     cycle 12 stays under 2 MiB only when `COLOR_ALCHEMY_SPIRES_MEMORY_ISOLATED`
//     (`FootprintCycles.isolatedKey(game: "color-alchemy-spires")`) is "1" (the regression command runs the memory
//     suites alone with the switch).
// The nudge of the shared checks is `spire.place [c, k]` (on cas-001 `spire.place [1, 0]`, read from the level, not
// written here). `SpiresShellTest` holds the kit and the game's helpers. Seed 0 everywhere; frames are small (96 × 96
// pixels off screen, 128 × 128 points live). No sleep, no clock, no wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import ColorAlchemySpiresCore
import ColorAlchemySpiresScene
import Foundation
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import ColorAlchemySpiresExperience

/// The game's part of the presenter tests: the shell kit, the nudge, the panel's pair and the certified witnesses
/// (test only).
@MainActor enum SpiresShellTest {
    typealias Kit = ExperienceShellKit<ColorAlchemySpiresPresenter>
    typealias Shell = Kit.Shell
    /// One control and its values.
    typealias Control = Kit.Control

    /// The shell kit: the tests' factory, seed 0, issues recorded through Swift Testing.
    static let kit: Kit = Kit(id: ColorAlchemySpiresExperience.id, name: "ColorAlchemySpiresExperience",
                              levelID: { (core: ColorAlchemySpiresExperienceCore) -> String in core.levelID },
                              record: { (text: String) in Issue.record(Comment(rawValue: text)) },
                              make: { (id: ExperienceID, reduceMotion: Bool, reduceFlashing: Bool) -> Shell in
                                  ColorAlchemySpiresExperience.make(id: id, reduceMotion: reduceMotion,
                                                                    reduceFlashing: reduceFlashing)
                              })
    /// The level every shell opens.
    static let openingID: String = ColorAlchemySpiresExperienceCore.firstLevelID
    /// The names of the two backdrop probes.
    static let probeNames: [String] = [ColorAlchemySpiresFrameProbes.topLeft, ColorAlchemySpiresFrameProbes.bottomLeft]
    /// The colour class both probes declare ("dark").
    static let probeClass: String = FrameColorClass.dark.rawValue
    /// The probes the opening check expects.
    static let expectedProbes: PresenterChecks.ExpectedProbes =
        .named(probeNames, colorClass: probeClass, declared: ColorAlchemySpiresFrameProbes.probes)
    /// The nudge of the shared checks: `spire.place [c, k]` of the open level's first open plinth and first kind.
    static let nudge: Kit.Nudge = { (shell: Shell) throws -> Control in
        let pair: (cell: Int, kind: Int) = try placePair(shell)
        return place(pair.cell, pair.kind)
    }
    /// The memory-isolation switch of the presenter memory suite.
    static let isolatedKey: String = FootprintCycles.isolatedKey(game: "color-alchemy-spires")

    // MARK: Plinths

    /// The nudge's plinth and kind of the shell's open level at its start stacks: c the first open plinth (a plinth,
    /// not a rock, not fixed, with room on its start stack) and k the first kind the start tray holds (the rule of
    /// `ColorAlchemySpiresScenarios.movePairs`), or a recorded issue.
    static func placePair(_ shell: Shell) throws -> (cell: Int, kind: Int) {
        let level: ColorAlchemySpiresLevel = try kit.core(shell).play.level
        let start: [[Int]] = level.startStacks.cells
        let left: [Int] = ColorAlchemySpiresField.trayLeft(level, stacks: level.startStacks)
        var cell: Int?
        for index in 0..<min(level.cells.count, start.count)
        where level.isBuildable(index) && start[index].count < level.heights {
            cell = index
            break
        }
        var kind: Int?
        for index in 0..<left.count where left[index] > 0 {
            kind = index
            break
        }
        let foundCell: Int = try #require(cell, "\(level.id) has an open plinth")
        let foundKind: Int = try #require(kind, "\(level.id) has a kind in its tray")
        return (cell: foundCell, kind: foundKind)
    }

    /// `spire.place [cell, kind]`.
    static func place(_ cell: Int, _ kind: Int) -> Control {
        (control: "spire.place", values: [Double(cell), Double(kind)])
    }

    /// `spire.lift [cell]`.
    static func lift(_ cell: Int) -> Control {
        (control: "spire.lift", values: [Double(cell)])
    }

    /// The stack of plinth `cell` in the shell's open play, bottom first.
    static func stack(_ shell: Shell, _ cell: Int) throws -> [Int] {
        let stacks: [[Int]] = try kit.core(shell).playState.stacks.cells
        try #require(cell >= 0 && cell < stacks.count, "no stack \(cell)")
        return stacks[cell]
    }

    // MARK: Witnesses

    /// The bundled curriculum's entry of level `number` (1 … 100).
    static func entry(_ number: Int) throws -> SpireCurriculumEntry {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        let index: Int = number - 1
        try #require(index >= 0 && index < curriculum.entries.count, "no curriculum entry \(number)")
        return curriculum.entries[index]
    }

    /// The certified witness of level `number` as controls: each move as `spire.place [cell, kind]` or
    /// `spire.lift [cell]`, then `play.commit`.
    static func witness(_ number: Int) throws -> [Control] {
        let entry: SpireCurriculumEntry = try entry(number)
        var out: [Control] = []
        for move in entry.moves {
            switch move {
            case .place(let cell, let kind): out.append(place(cell, kind))
            case .lift(let cell): out.append(lift(cell))
            }
        }
        out.append((control: "play.commit", values: []))
        return out
    }

    /// Opens level `number` and plays its witness through the shell; the outcome is `level-solved`.
    static func win(_ shell: Shell, _ number: Int) throws {
        let label: String = "win \(number)"
        kit.send(shell, [(control: "level.open", values: [Double(number)])], label: label)
        kit.send(shell, try witness(number), label: label)
        #expect(shell.engine.outcome?.code == PuzzleCoreParts.solvedCode,
                "\(label): outcome \(shell.engine.outcome?.code ?? "none")")
    }
}

/// The presenter of Color Alchemy Spires inside the one app's shell: first frame and probes, the panel's Place and
/// Lift against the bare core, the summary, the tiers, the forced lit fallback, teardown and the memory warning.
@Suite(.serialized) @MainActor struct ColorAlchemySpiresPresenterTests {
    /// The open-close cycles of the memory suite.
    static let cycles: Int = 12
    /// The footprint growth bound of the memory suite: 2 MiB.
    static let memoryBound: Int = 2 * 1_048_576

    /// The shell kit.
    let kit: SpiresShellTest.Kit = SpiresShellTest.kit

    // MARK: - First frame and probes

    @Test func openingDrawsTheFirstLevel() async throws {
        try await PresenterChecks.opening(kit, openingID: SpiresShellTest.openingID,
                                          solvedCode: PuzzleCoreParts.solvedCode,
                                          probes: SpiresShellTest.expectedProbes,
                                          win: SpiresShellTest.win)
    }

    // MARK: - Panel

    @Test func thePanelPlacesAndLiftsADiscAsTheBareCore() async throws {
        let shell: SpiresShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
        let presenter: ColorAlchemySpiresPresenter = shell.presenter
        _ = shell.controls
        _ = shell.accessibilitySummary
        let opening: String = try kit.digest(shell)
        let bareOpening: String = try await kit.bareDigest([])
        #expect(opening == bareOpening, "the opening equals the bare core's")

        // The panel's identifiers of the pair.
        let pair: (cell: Int, kind: Int) = try SpiresShellTest.placePair(shell)
        #expect(ColorAlchemySpiresPresenter.identifier("plinth.\(pair.cell)") == "cas.plinth.\(pair.cell)")
        #expect(ColorAlchemySpiresPresenter.identifier("kind.\(pair.kind)") == "cas.kind.\(pair.kind)")
        #expect(ColorAlchemySpiresPresenter.identifier("place") == "cas.place")
        #expect(ColorAlchemySpiresPresenter.identifier("lift") == "cas.lift")
        #expect(ColorAlchemySpiresPresenter.identifier("commit") == "cas.commit")

        // Place without a choice sends nothing.
        let quietRevision: Int = shell.port.revision
        presenter.placePicked()
        #expect(shell.port.revision == quietRevision, "Place without a choice sends nothing")
        #expect(try kit.digest(shell) == opening, "Place without a choice keeps the digest")

        // Choose plinth c and kind k, then Place.
        let start: [Int] = try SpiresShellTest.stack(shell, pair.cell)
        presenter.pickPlinth(pair.cell)
        presenter.pickKind(pair.kind)
        #expect(presenter.mirror.pickedPlinth == pair.cell, "plinth \(pair.cell) chosen")
        #expect(presenter.mirror.pickedKind == pair.kind, "kind \(pair.kind) chosen")
        let place: SpiresShellTest.Control = SpiresShellTest.place(pair.cell, pair.kind)
        let revision: Int = shell.port.revision
        presenter.placePicked()
        #expect(shell.port.revision == revision + 1, "one revision for Place")
        let placed: String = try kit.digest(shell)
        #expect(placed != opening, "an accepted place changes the digest")
        let barePlaced: String = try await kit.bareDigest([place])
        #expect(placed == barePlaced, "Place equals the bare core's \(place.control) \(place.values)")
        let afterPlace: [Int] = try SpiresShellTest.stack(shell, pair.cell)
        #expect(afterPlace == start + [pair.kind], "plinth \(pair.cell): \(start) → \(afterPlace)")
        #expect(kit.nonBlank(try kit.still(host)), "the frame after Place")

        // Lift the chosen plinth.
        let lift: SpiresShellTest.Control = SpiresShellTest.lift(pair.cell)
        let liftRevision: Int = shell.port.revision
        presenter.liftPicked()
        #expect(shell.port.revision == liftRevision + 1, "one revision for Lift")
        let lifted: String = try kit.digest(shell)
        #expect(lifted != placed, "an accepted lift changes the digest (a move is spent)")
        let bareLifted: String = try await kit.bareDigest([place, lift])
        #expect(lifted == bareLifted, "Lift equals the bare core's")
        let afterLift: [Int] = try SpiresShellTest.stack(shell, pair.cell)
        #expect(afterLift == start, "plinth \(pair.cell) back at its start stack: \(afterLift)")
        #expect(kit.nonBlank(try kit.still(host)), "the frame after Lift")
        try kit.close(shell, host, label: "panel")
    }

    // MARK: - Words

    @Test func theSummaryNamesLevelOneItsPlinthsAndBeams() async throws {
        let shell: SpiresShellTest.Shell = try await kit.open()
        let level: ColorAlchemySpiresLevel = try kit.core(shell).play.level
        #expect(!level.beams.isEmpty, "\(level.id) has beams")
        let summary: String = shell.accessibilitySummary
        let lower: String = summary.lowercased()
        #expect(summary.hasPrefix(ColorAlchemySpiresPresenter.summaryPrefix), "summary: \(summary)")
        #expect(summary.hasPrefix("Color Alchemy Spires."), "summary: \(summary)")
        #expect(lower.contains("level 1"), "summary: \(summary)")
        #expect(lower.contains("plinth"), "summary: \(summary)")
        #expect(lower.contains("beam"), "summary: \(summary)")
        #expect(shell.port.summary == summary, "the port carries the summary")
        let host: RenderHost = try kit.offscreenHost(shell)
        try kit.close(shell, host, label: "summary")
    }

    // MARK: - Tiers

    @Test func everyTierKeepsTheDigest() async throws {
        try await PresenterChecks.tiers(kit, nudge: SpiresShellTest.nudge,
                                        coreTier: { (core: ColorAlchemySpiresExperienceCore) -> Int in
                                            core.qualityTier
                                        })
    }

    // MARK: - Forced lit fallback

    @Test func aForcedLitFallbackKeepsTheDigestAndDeclaresNoProbe() async throws {
        let shell: SpiresShellTest.Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        let pair: (cell: Int, kind: Int) = try SpiresShellTest.placePair(shell)
        let place: SpiresShellTest.Control = SpiresShellTest.place(pair.cell, pair.kind)
        kit.send(shell, [place], label: "fallback")
        let lit: StillImage = try kit.still(host)
        #expect(kit.nonBlank(lit), "the lit frame is blank")
        #expect(shell.frameProbes.count == SpiresShellTest.probeNames.count, "the lit frame declares probes")
        let digest: String = try kit.digest(shell)

        // The next part build fails: the memory warning releases the parts, the next frame rebuilds them.
        let drawing: ColorAlchemySpiresLitDrawing = try #require(shell.presenter.drawing, "a lit drawing")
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
        let lift: SpiresShellTest.Control = SpiresShellTest.lift(pair.cell)
        kit.send(shell, [lift], label: "fallback play")
        #expect(kit.nonBlank(try kit.still(host)), "the fallback frame after play")
        #expect(shell.frameProbes.isEmpty, "still no probe under the fallback")
        let bare: String = try await kit.bareDigest([place, lift])
        #expect(try kit.digest(shell) == bare, "the fallback's play equals the bare core's")
        print("PROBE presenter-fallback reason=\(drawing.fallbackReason ?? "nil")")
        try kit.close(shell, host, label: "fallback")
    }

    // MARK: - Teardown and memory

    @Test func deactivationLeavesNoLiveGLObject() async throws {
        try await PresenterChecks.deactivation(kit)
    }

    @Test func aMemoryWarningThenCloseLeavesNoLiveGLObject() async throws {
        try await PresenterChecks.memoryWarning(kit, nudge: SpiresShellTest.nudge)
    }
}

/// The 12 open-close cycles in a suite of their own, so the regression command can run it alone in the isolated
/// memory process (`ColorAlchemySpiresExperienceTests/ColorAlchemySpiresPresenterMemoryTests`; a test id finer than a
/// class is refused).
@Suite(.serialized) @MainActor struct ColorAlchemySpiresPresenterMemoryTests {
    @Test func twelveOpenCloseCyclesStayWithinTwoMiB() async throws {
        try await PresenterChecks.memoryCycles(SpiresShellTest.kit, nudge: SpiresShellTest.nudge,
                                               cycles: ColorAlchemySpiresPresenterTests.cycles,
                                               bound: ColorAlchemySpiresPresenterTests.memoryBound,
                                               isolatedKey: SpiresShellTest.isolatedKey)
    }
}
#endif
