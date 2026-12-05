// HarmonicArchipelagoPresenterTests — feature R03-G04-10 T-R03G0410-010 (agent K) (FR-R03G0410-002, 004;
// SC-R03G0410-003; US1; contracts/api.md; after PrismSymphonyPresenterTests of R03-G03-10). The shell of the one app
// around `HarmonicArchipelagoPresenter` (iOS simulator only), built by the tests' factory
// `HarmonicArchipelagoExperience.make(id:reduceMotion:reduceFlashing:)`:
//   - openingDrawsTheFirstLevel: seed 0, activate, one live frame on a laid-out render host is non-blank; the core
//     is ha-001 and not solved; the presenter declares exactly the frame probes of `HarmonicArchipelagoFrameProbes`
//     (backdrop-top-left and backdrop-bottom-left, both "dark"), each a `FrameColorClass` that the drawn frame shows
//     at its point (the runner's check); the probes hold once ha-001 is won by its certified witness.
//   - aTuneAndASetChangeTheDigestAsTheBareCore: a tune of island i by +1 through `handle(control:values:)` and by
//     −1 through the port (`island.tuneMode` when i has a mode list, else `island.tunePhase`), then a set through the
//     port (`island.setMode [i, m]` or `island.setPhase [i, s]`, two places past the current value round the list or
//     ring), i the first adjustable island of ha-001; each gives the digest of the bare engine
//     (`ExperienceEngine<HarmonicArchipelagoExperienceCore>`, seed 0) after the same actions; every accepted action
//     changes the digest and grows the port's revision by one.
//   - theSummaryNamesLevelOneItsIslandsAndBridges: the spoken summary names level 1, its islands and bridges (the
//     words "level 1", "island" and "bridge"); the port carries it.
//   - everyTierKeepsTheDigest: tiers 0 … 3 each draw a non-blank frame and keep the digest; tier 4 is refused with
//     `invalidTier(4, tiers: 4)`.
//   - aForcedLitFallbackKeepsTheDigestAndDeclaresNoProbe: the lit drawing's build seam (`failAfterBuildsForTesting`
//     at its current build count) and `shedCaches()` make the next frame's rebuild fail: the drawing reports a
//     `fallbackReason`, the unlit fallback draws a non-blank frame, the digest is kept and the presenter declares no
//     frame probe; the close leaves zero live GL objects.
//   - deactivationLeavesNoLiveGLObject: begin, destroy the host, finish: inactive, the presenter torn down, zero live
//     and zero leaked GL objects in the registry and in the shell's diagnostics.
//   - aMemoryWarningThenCloseLeavesNoLiveGLObject: the system memory warning and `shedCaches()` grow no GL object,
//     the next frame is drawn, and the close leaves zero live and zero leaked GL objects.
//   - twelveOpenCloseCyclesStayWithinTwoMiB (SC-003, suite HarmonicArchipelagoPresenterMemoryTests): 12 open-draw-close
//     cycles, each ending with zero live GL objects; the process footprint (`ProcessMemory.footprint()`) after each
//     cycle is printed as `PROBE presenter-memory cycle=<n> footprint=<bytes>`; the growth from cycle 1 to cycle 12
//     stays under 2 MiB only when `HARMONIC_ARCHIPELAGO_MEMORY_ISOLATED` is "1" (the footprint is process-wide; the
//     regression command runs the memory suites alone with the switch).
// `ArchipelagoShellTest` holds the helpers a fault suite can share. Seed 0 everywhere; frames are small (96 × 96
// pixels off screen, 128 × 128 points live). No sleep, no clock, no wall-clock assertion. Explicit types, plain loops.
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
@testable import HarmonicArchipelagoExperience

/// Helpers of the presenter tests: shells, hosts, frames, digests and the certified witnesses (test only).
@MainActor enum ArchipelagoShellTest {
    typealias Shell = ExperienceShell<HarmonicArchipelagoPresenter>
    typealias Bare = ExperienceEngine<HarmonicArchipelagoExperienceCore>
    /// One control and its values.
    typealias Control = (control: String, values: [Double])

    /// The seed of every shell and engine.
    static let seed: UInt64 = 0
    /// The off-screen frame edge in pixels.
    static let edge: Int = 96
    /// The live host's edge in points.
    static let liveEdge: Double = 128
    /// The pointer view size the fault tests send gestures in (the input tests' phone viewport).
    static let viewSize: Vec2 = HarmonicArchipelagoInputTests.viewport
    /// The most live frames tried before a host counts as not drawing (the runner tries up to 120).
    static let frameAttempts: Int = 8
    /// The level every shell opens.
    static let openingID: String = "ha-001"
    /// The names of the two backdrop probes.
    static let probeNames: [String] = [HarmonicArchipelagoFrameProbes.topLeft,
                                       HarmonicArchipelagoFrameProbes.bottomLeft]
    /// The colour class both probes declare.
    static let probeClass: String = FrameColorClass.dark.rawValue

    // MARK: Shells

    /// The catalog id, or a recorded issue.
    static func id() throws -> ExperienceID {
        try #require(HarmonicArchipelagoExperience.id, "HarmonicArchipelagoExperience.id is nil")
    }

    /// A shell in the state registered, from the tests' factory.
    static func make(reduceMotion: Bool = false, reduceFlashing: Bool = false) throws -> Shell {
        HarmonicArchipelagoExperience.make(id: try id(), reduceMotion: reduceMotion, reduceFlashing: reduceFlashing)
    }

    /// A shell prepared with seed 0 and activated.
    static func open(reduceMotion: Bool = false) async throws -> Shell {
        let shell: Shell = try make(reduceMotion: reduceMotion)
        try await shell.prepare(seed: seed)
        try shell.activate()
        return shell
    }

    /// The shell's core, or a recorded issue.
    static func core(_ shell: Shell) throws -> HarmonicArchipelagoExperienceCore {
        try #require(shell.engine.core, "the shell has no core")
    }

    /// The engine digest of `shell` (hex).
    static func digest(_ shell: Shell) throws -> String {
        try shell.engine.digest().hex
    }

    /// The digest of a bare engine (seed 0, active) after `controls`, each of which must be accepted.
    static func bareDigest(_ controls: [Control]) async throws -> String {
        var engine: Bare = Bare(id: try id())
        try await engine.prepare(seed: seed)
        try engine.activate()
        for item in controls {
            let result: ActionResult = engine.handle(control: item.control, values: item.values)
            #expect(result == .accepted, "bare \(item.control) \(item.values): \(result.code)")
        }
        return try engine.digest().hex
    }

    /// Sends `controls` through the shell; each must be accepted.
    static func send(_ shell: Shell, _ controls: [Control], label: String) {
        for item in controls {
            let result: ActionResult = shell.handle(control: item.control, values: item.values)
            #expect(result == .accepted, "\(label): \(item.control) \(item.values) gave \(result.code)")
        }
    }

    /// The `ExperienceError` that `body` throws; nil when it throws nothing or something else.
    static func refusal(_ body: () throws -> Void) -> ExperienceError? {
        do {
            try body()
            return nil
        } catch {
            return error as? ExperienceError
        }
    }

    /// The first adjustable island of the shell's open level, or a recorded issue.
    static func firstAdjustable(_ shell: Shell) throws -> Int {
        let level: HarmonicArchipelagoLevel = try core(shell).play.level
        return try #require(level.adjustableIslands.first, "\(level.id) has an adjustable island")
    }

    /// Whether island `island` of the shell's open level has a mode list (else only a phase ring).
    static func hasModes(_ shell: Shell, _ island: Int) throws -> Bool {
        try core(shell).play.level.islands[island].hasModeControl
    }

    /// The tune of island `island` by `by` places: its mode when `mode`, else its phase.
    static func tune(_ island: Int, by: Int, mode: Bool) -> Control {
        (control: mode ? "island.tuneMode" : "island.tunePhase", values: [Double(island), Double(by)])
    }

    /// A tune of island `island` of the shell's open level by `by`: its mode when it has a mode list, else its phase.
    static func tune(_ shell: Shell, _ island: Int, by: Int) throws -> Control {
        tune(island, by: by, mode: try hasModes(shell, island))
    }

    // MARK: Hosts and frames

    /// A render host of the shell's scene with no window surface: frames are drawn with `renderOffscreen`.
    static func offscreenHost(_ shell: Shell) throws -> RenderHost {
        try RenderHost(scene: shell.scene)
    }

    /// A render host of `scene` laid out off screen at `width` × `height` points (the pattern of RenderHostTests).
    static func laidOutHost(_ scene: any RenderScene, width: Double = liveEdge,
                            height: Double = liveEdge) throws -> RenderHost {
        let host: RenderHost = try RenderHost(scene: scene)
        host.view.frame = CGRect(x: 0, y: 0, width: width, height: height)
        host.view.layoutIfNeeded()
        return host
    }

    /// Draws one live frame (up to `frameAttempts` tries); whether a frame was drawn.
    static func drawLive(_ host: RenderHost) -> Bool {
        for _ in 0..<frameAttempts where host.renderOneFrame(present: false) { return true }
        return false
    }

    /// The live window surface, rows bottom-up, with its size.
    static func livePixels(_ host: RenderHost) -> (rgba: [UInt8], width: Int, height: Int) {
        (host.readPixels(), host.pixelSize.width, host.pixelSize.height)
    }

    /// An off-screen frame at `width` × `height` pixels, frame time 0.
    static func still(_ host: RenderHost, width: Int = edge, height: Int = edge) throws -> StillImage {
        try host.renderOffscreen(width: width, height: height, time: 0)
    }

    /// Whether `image` shows something (`FrameChecks.isNonBlank`; the row order does not matter).
    static func nonBlank(_ image: StillImage) -> Bool {
        FrameChecks.isNonBlank(image.rgba, width: image.width, height: image.height)
    }

    /// The probes whose drawn class differs from the declared one, as "name: declared X, drawn Y".
    static func probeMismatches(_ probes: [FrameProbe], rgba: [UInt8], width: Int, height: Int) -> [String] {
        var out: [String] = []
        for probe in probes {
            let found: String = FrameChecks.probe(probe, rgba: rgba, width: width, height: height)?.rawValue ?? "none"
            if found != probe.expected { out.append("\(probe.name): declared \(probe.expected), drawn \(found)") }
        }
        return out
    }

    /// The probes as name → declared class.
    static func probeClasses(_ probes: [FrameProbe]) -> [String: String] {
        var out: [String: String] = [:]
        for probe in probes { out[probe.name] = probe.expected }
        return out
    }

    /// Leaves the experience: begin, destroy the host, finish; then nothing is live or leaked.
    static func close(_ shell: Shell, _ host: RenderHost, label: String) throws {
        try shell.beginDeactivation()
        host.destroy()
        try shell.finishDeactivation()
        #expect(shell.state == .inactive, "\(label): state \(shell.state)")
        #expect(!shell.isSetUp, "\(label): the presenter is still set up")
        #expect(host.resources.stats.liveTotal == 0, "\(label): \(host.resources.stats.liveTotal) live GL objects")
        #expect(host.resources.stats.leaked == 0, "\(label): \(host.resources.stats.leaked) leaked GL objects")
        let zero: GPUResourceCounts = GPUResourceCounts(objects: 0, bytes: 0, leaked: 0)
        #expect(shell.diagnostics.gpu == zero, "\(label): diagnostics \(String(describing: shell.diagnostics.gpu))")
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
    /// a phase move or `island.tuneMode [island, by]` for a mode move, then `play.commit` (the actions of
    /// `HarmonicArchipelagoReplay.tuneActions(for:)`, the tick the engine's).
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
        send(shell, [(control: "level.open", values: [Double(number)])], label: label)
        send(shell, try witness(number), label: label)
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
    /// Whether the footprint bound applies (the memory suites run alone).
    static var isolated: Bool {
        ProcessInfo.processInfo.environment["HARMONIC_ARCHIPELAGO_MEMORY_ISOLATED"] == "1"
    }

    // MARK: - First frame and probes

    @Test func openingDrawsTheFirstLevel() async throws {
        let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let host: RenderHost = try ArchipelagoShellTest.laidOutHost(shell.scene)
        #expect(shell.isSetUp, "the presenter was set up by the host")
        #expect(ArchipelagoShellTest.drawLive(host), "a live frame was drawn")
        let live: (rgba: [UInt8], width: Int, height: Int) = ArchipelagoShellTest.livePixels(host)
        #expect(FrameChecks.isNonBlank(live.rgba, width: live.width, height: live.height), "the first frame is blank")
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")

        let core: HarmonicArchipelagoExperienceCore = try ArchipelagoShellTest.core(shell)
        #expect(core.levelID == ArchipelagoShellTest.openingID, "opened \(core.levelID)")
        #expect(core.outcome == nil, "ha-001 is not solved at the opening")

        let probes: [FrameProbe] = shell.frameProbes
        var names: [String] = []
        for probe in probes {
            names.append(probe.name)
            #expect(FrameColorClass(rawValue: probe.expected) != nil, "\(probe.name): class \(probe.expected)")
            #expect(probe.expected == ArchipelagoShellTest.probeClass, "\(probe.name): declared \(probe.expected)")
        }
        #expect(names == ArchipelagoShellTest.probeNames, "probes \(names)")
        let declared: [String: String] = ArchipelagoShellTest.probeClasses(probes)
        #expect(declared == HarmonicArchipelagoFrameProbes.probes, "probes \(declared) are the backdrop probes")
        let mismatches: [String] = ArchipelagoShellTest.probeMismatches(probes, rgba: live.rgba, width: live.width,
                                                                        height: live.height)
        #expect(mismatches.isEmpty, Comment(rawValue: "opening probes: " + mismatches.joined(separator: "; ")))

        try ArchipelagoShellTest.win(shell, 1)
        #expect(ArchipelagoShellTest.drawLive(host), "a frame after the win")
        let won: (rgba: [UInt8], width: Int, height: Int) = ArchipelagoShellTest.livePixels(host)
        let after: [FrameProbe] = shell.frameProbes
        #expect(after == probes, "the backdrop probes hold after the win")
        let solved: HarmonicArchipelagoExperienceCore = try ArchipelagoShellTest.core(shell)
        #expect(solved.outcome?.code == HarmonicArchipelagoExperienceCore.solvedCode, "ha-001 is solved")
        let wonMismatches: [String] = ArchipelagoShellTest.probeMismatches(after, rgba: won.rgba, width: won.width,
                                                                           height: won.height)
        #expect(wonMismatches.isEmpty, Comment(rawValue: "solved probes: " + wonMismatches.joined(separator: "; ")))
        print("PROBE presenter-first-frame level=\(core.levelID) probes=\(names.joined(separator: ","))")
        try ArchipelagoShellTest.close(shell, host, label: "first frame")
    }

    // MARK: - Controls

    @Test func aTuneAndASetChangeTheDigestAsTheBareCore() async throws {
        let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let host: RenderHost = try ArchipelagoShellTest.offscreenHost(shell)
        _ = try ArchipelagoShellTest.still(host)
        let opening: String = try ArchipelagoShellTest.digest(shell)
        let bareOpening: String = try await ArchipelagoShellTest.bareDigest([])
        #expect(opening == bareOpening, "the opening equals the bare core's")

        // A tune of ha-001's first adjustable island, through the shell and through the port.
        let island: Int = try ArchipelagoShellTest.firstAdjustable(shell)
        let modes: Bool = try ArchipelagoShellTest.hasModes(shell, island)
        let tune: ArchipelagoShellTest.Control = ArchipelagoShellTest.tune(island, by: 1, mode: modes)
        let back: ArchipelagoShellTest.Control = ArchipelagoShellTest.tune(island, by: -1, mode: modes)
        let revision: Int = shell.port.revision
        ArchipelagoShellTest.send(shell, [tune], label: "handle")
        let tuned: String = try ArchipelagoShellTest.digest(shell)
        #expect(tuned != opening, "an accepted tune changes the digest")
        let bareTuned: String = try await ArchipelagoShellTest.bareDigest([tune])
        #expect(tuned == bareTuned, "the tune equals the bare core's")
        #expect(shell.port.revision == revision + 1, "one revision per accepted action")
        let viaPort: ActionResult = shell.port.send(back.control, back.values)
        #expect(viaPort == .accepted, "the port's tune: \(viaPort.code)")
        let returned: String = try ArchipelagoShellTest.digest(shell)
        #expect(returned != tuned, "the tune back changes the digest (a move is spent)")
        let bareReturned: String = try await ArchipelagoShellTest.bareDigest([tune, back])
        #expect(returned == bareReturned, "the port's tune equals the bare core's")
        #expect(ArchipelagoShellTest.nonBlank(try ArchipelagoShellTest.still(host)), "the frame after the tunes")

        // A set two places round the island's mode list (or phase ring), through the port.
        let core: HarmonicArchipelagoExperienceCore = try ArchipelagoShellTest.core(shell)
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
        let afterSet: String = try ArchipelagoShellTest.digest(shell)
        #expect(afterSet != returned, "an accepted set changes the digest")
        let bareSet: String = try await ArchipelagoShellTest.bareDigest([tune, back, set])
        #expect(afterSet == bareSet, "the set equals the bare core's")
        let setCore: HarmonicArchipelagoExperienceCore = try ArchipelagoShellTest.core(shell)
        let shown: ArchipelagoSettings = setCore.playState.settings
        let value: Int = modes ? shown.modes[island] : shown.steps[island]
        #expect(value == target, "island \(island) is at \(target), found \(value)")
        #expect(ArchipelagoShellTest.nonBlank(try ArchipelagoShellTest.still(host)), "the frame after the set")
        try ArchipelagoShellTest.close(shell, host, label: "tune and set")
    }

    @Test func theSummaryNamesLevelOneItsIslandsAndBridges() async throws {
        let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let summary: String = shell.accessibilitySummary
        let lower: String = summary.lowercased()
        #expect(lower.contains("level 1"), "summary: \(summary)")
        #expect(lower.contains("island"), "summary: \(summary)")
        #expect(lower.contains("bridge"), "summary: \(summary)")
        #expect(shell.port.summary == summary, "the port carries the summary")
        let host: RenderHost = try ArchipelagoShellTest.offscreenHost(shell)
        try ArchipelagoShellTest.close(shell, host, label: "summary")
    }

    // MARK: - Tiers

    @Test func everyTierKeepsTheDigest() async throws {
        let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let host: RenderHost = try ArchipelagoShellTest.offscreenHost(shell)
        let island: Int = try ArchipelagoShellTest.firstAdjustable(shell)
        ArchipelagoShellTest.send(shell, [try ArchipelagoShellTest.tune(shell, island, by: 1)], label: "tiers")
        let digest: String = try ArchipelagoShellTest.digest(shell)
        let tiers: Int = HarmonicArchipelagoExperienceCore.qualityTiers
        #expect(shell.qualityProfile.count == tiers, "four quality levels")
        for tier in 0..<tiers {
            try shell.setQualityTier(tier)
            #expect(shell.engine.qualityTier == tier, "tier \(tier) taken")
            #expect(try ArchipelagoShellTest.core(shell).qualityTier == tier, "the core's tier \(tier)")
            let image: StillImage = try ArchipelagoShellTest.still(host)
            #expect(ArchipelagoShellTest.nonBlank(image), "tier \(tier): blank frame")
            #expect(try ArchipelagoShellTest.digest(shell) == digest, "tier \(tier) changed the digest")
        }
        let refused: ExperienceError? = ArchipelagoShellTest.refusal { try shell.setQualityTier(4) }
        #expect(refused == .invalidTier(4, tiers: 4), "tier 4: \(String(describing: refused))")
        #expect(try ArchipelagoShellTest.digest(shell) == digest, "a refused tier keeps the digest")
        try ArchipelagoShellTest.close(shell, host, label: "tiers")
    }

    // MARK: - Forced lit fallback

    @Test func aForcedLitFallbackKeepsTheDigestAndDeclaresNoProbe() async throws {
        let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let host: RenderHost = try ArchipelagoShellTest.offscreenHost(shell)
        let island: Int = try ArchipelagoShellTest.firstAdjustable(shell)
        ArchipelagoShellTest.send(shell, [try ArchipelagoShellTest.tune(shell, island, by: 1)], label: "fallback")
        let lit: StillImage = try ArchipelagoShellTest.still(host)
        #expect(ArchipelagoShellTest.nonBlank(lit), "the lit frame is blank")
        #expect(shell.frameProbes.count == ArchipelagoShellTest.probeNames.count, "the lit frame declares probes")
        let digest: String = try ArchipelagoShellTest.digest(shell)

        // The next part build fails: the memory warning releases the parts, the next frame rebuilds them.
        let drawing: HarmonicArchipelagoLitDrawing = try #require(shell.presenter.drawing, "a lit drawing")
        #expect(drawing.fallbackReason == nil, "lit before the seam: \(drawing.fallbackReason ?? "")")
        drawing.failAfterBuildsForTesting = drawing.partBuilds
        try shell.shedCaches()
        let fellBack: StillImage = try ArchipelagoShellTest.still(host)
        #expect(drawing.fallbackReason != nil, "a refused build reports a typed reason")
        #expect(drawing.gpuParts == 0, "no lit part survives the failure")
        #expect(ArchipelagoShellTest.nonBlank(fellBack), "the unlit fallback draws the scene")
        #expect(host.lastError == nil, "the host keeps drawing: \(String(describing: host.lastError))")
        #expect(shell.frameProbes.isEmpty, "the fallback declares no probe: \(shell.frameProbes.count)")
        #expect(try ArchipelagoShellTest.digest(shell) == digest, "the fallback changed the digest")

        // Play goes on under the fallback and still equals the bare core.
        let back: ArchipelagoShellTest.Control = try ArchipelagoShellTest.tune(shell, island, by: -1)
        ArchipelagoShellTest.send(shell, [back], label: "fallback play")
        #expect(ArchipelagoShellTest.nonBlank(try ArchipelagoShellTest.still(host)), "the fallback frame after play")
        #expect(shell.frameProbes.isEmpty, "still no probe under the fallback")
        let forward: ArchipelagoShellTest.Control = try ArchipelagoShellTest.tune(shell, island, by: 1)
        let bare: String = try await ArchipelagoShellTest.bareDigest([forward, back])
        #expect(try ArchipelagoShellTest.digest(shell) == bare, "the fallback's play equals the bare core's")
        print("PROBE presenter-fallback reason=\(drawing.fallbackReason ?? "nil")")
        try ArchipelagoShellTest.close(shell, host, label: "fallback")
    }

    // MARK: - Teardown and memory (SC-003)

    @Test func deactivationLeavesNoLiveGLObject() async throws {
        let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let host: RenderHost = try ArchipelagoShellTest.laidOutHost(shell.scene)
        #expect(ArchipelagoShellTest.drawLive(host), "a live frame was drawn")
        #expect(host.resources.stats.liveTotal > 0, "the drawing holds GL objects while open")
        let open: GPUResourceCounts? = shell.diagnostics.gpu
        #expect((open?.objects ?? 0) > 0, "diagnostics while open: \(String(describing: open))")
        try ArchipelagoShellTest.close(shell, host, label: "deactivation")
        #expect(shell.engine.core == nil, "the state was dropped")
        #expect(shell.accessibilitySummary.isEmpty, "no summary without a state")
    }

    @Test func aMemoryWarningThenCloseLeavesNoLiveGLObject() async throws {
        let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
        let host: RenderHost = try ArchipelagoShellTest.offscreenHost(shell)
        let island: Int = try ArchipelagoShellTest.firstAdjustable(shell)
        ArchipelagoShellTest.send(shell, [try ArchipelagoShellTest.tune(shell, island, by: 1)], label: "warning")
        _ = try ArchipelagoShellTest.still(host)
        let digest: String = try ArchipelagoShellTest.digest(shell)
        let before: Int = host.resources.stats.liveTotal
        #expect(before > 0, "the drawing holds GL objects before the warning")
        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
        try shell.shedCaches()
        let shed: Int = host.resources.stats.liveTotal
        #expect(shed <= before, "the warning grew the GL objects: \(shed) after \(before)")
        #expect(ArchipelagoShellTest.nonBlank(try ArchipelagoShellTest.still(host)), "the frame after the warning")
        #expect(try ArchipelagoShellTest.digest(shell) == digest, "the warning changed the digest")
        #expect(host.resources.stats.leaked == 0, "leaked GL objects after the warning")
        print("PROBE presenter-memory-warning live-before=\(before) live-after=\(shed)")
        try ArchipelagoShellTest.close(shell, host, label: "memory warning")
    }
}

/// SC-003 in a suite of its own, so the regression command can run it alone in the isolated memory process
/// (`HarmonicArchipelagoExperienceTests/HarmonicArchipelagoPresenterMemoryTests`; a test id finer than a class is
/// refused).
@Suite(.serialized) @MainActor struct HarmonicArchipelagoPresenterMemoryTests {
    /// The open-close cycles of SC-003.
    static let cycles: Int = HarmonicArchipelagoPresenterTests.cycles
    /// The footprint growth bound of SC-003: 2 MiB.
    static let memoryBound: Int = HarmonicArchipelagoPresenterTests.memoryBound
    /// Whether the footprint bound applies (the memory suites run alone).
    static var isolated: Bool { HarmonicArchipelagoPresenterTests.isolated }

    @Test func twelveOpenCloseCyclesStayWithinTwoMiB() async throws {
        var readings: [Int] = []
        for cycle in 1...Self.cycles {
            let label: String = "cycle \(cycle)"
            let shell: ArchipelagoShellTest.Shell = try await ArchipelagoShellTest.open()
            let host: RenderHost = try ArchipelagoShellTest.offscreenHost(shell)
            let first: StillImage = try ArchipelagoShellTest.still(host)
            let island: Int = try ArchipelagoShellTest.firstAdjustable(shell)
            ArchipelagoShellTest.send(shell, [try ArchipelagoShellTest.tune(shell, island, by: 1)], label: label)
            let second: StillImage = try ArchipelagoShellTest.still(host)
            #expect(ArchipelagoShellTest.nonBlank(first) && ArchipelagoShellTest.nonBlank(second),
                    "\(label): blank frame")
            try ArchipelagoShellTest.close(shell, host, label: label)
            guard let footprint: Int = ProcessMemory.footprint() else {
                Issue.record("\(label): ProcessMemory.footprint() gave no reading (task_info refused)")
                return
            }
            print("PROBE presenter-memory cycle=\(cycle) footprint=\(footprint)")
            readings.append(footprint)
        }
        #expect(readings.count == Self.cycles, "\(readings.count) readings")
        guard let first: Int = readings.first, let last: Int = readings.last else { return }
        let growth: Int = last - first
        print("PROBE presenter-memory growth=\(growth) bound=\(Self.memoryBound) isolated=\(Self.isolated)")
        guard Self.isolated else { return }
        let note: String = "growth \(growth) bytes from cycle 1 to cycle \(Self.cycles) (bound \(Self.memoryBound))"
        #expect(growth < Self.memoryBound, Comment(rawValue: note))
    }
}
#endif
