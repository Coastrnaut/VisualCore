// PrismSymphonyPresenterTests — feature R03-G03-10 T-R03G0310-007 (agent G) (FR-R03G0310-002, 004;
// SC-R03G0310-003; US1; contracts/api.md; after RippleClockworkPresenterTests of R03-G02-10). The shell of the one app
// around `PrismSymphonyPresenter` (iOS simulator only), built by the tests' factory
// `PrismSymphonyExperience.make(id:reduceMotion:reduceFlashing:)`:
//   - openingDrawsTheFirstLevel: seed 0, activate, one live frame on a laid-out render host is non-blank; the core
//     is ps-001 and not solved; the presenter declares exactly the frame probes of `PrismSymphonyFrameProbes`
//     (backdrop-top-left and backdrop-bottom-left, both "dark"), each a `FrameColorClass` that the drawn frame shows
//     at its point (the runner's check); the probes hold once ps-001 is won by its certified witness.
//   - aPrismTurnAndAPrismSetChangeTheDigestAsTheBareCore: `prism.turn [p, 1]` through `handle(control:values:)` and
//     `prism.turn [p, −1]` through the port, then `prism.set [p, i]` through the port (p the first adjustable prism
//     of ps-001, i two places past its current index round its allowed list), each give the digest of the bare
//     engine (`ExperienceEngine<PrismSymphonyExperienceCore>`, seed 0) after the same actions; every accepted
//     action changes the digest and grows the port's revision by one.
//   - theSummaryNamesLevelOneTheVoicesAndTheirHues: the spoken summary names level 1, the voices and their hues
//     (the words "level 1", "voice" and "hue"); the port carries it.
//   - everyTierKeepsTheDigest: tiers 0 … 3 each draw a non-blank frame and keep the digest; tier 4 is refused with
//     `invalidTier(4, tiers: 4)`.
//   - deactivationLeavesNoLiveGLObject: begin, destroy the host, finish: inactive, the presenter torn down, zero live
//     and zero leaked GL objects in the registry and in the shell's diagnostics.
//   - aMemoryWarningThenCloseLeavesNoLiveGLObject: the system memory warning and `shedCaches()` grow no GL object,
//     the next frame is drawn, and the close leaves zero live and zero leaked GL objects.
//   - twelveOpenCloseCyclesStayWithinTwoMiB (SC-003, suite PrismSymphonyPresenterMemoryTests): 12 open-draw-close
//     cycles, each ending with zero live GL objects; the process footprint (`ProcessMemory.footprint()`) after each
//     cycle is printed as `PROBE presenter-memory cycle=<n> footprint=<bytes>`; the growth from cycle 1 to cycle 12
//     stays under 2 MiB only when `PRISM_SYMPHONY_MEMORY_ISOLATED` is "1" (the footprint is process-wide; the
//     regression command runs the memory suites alone with the switch).
// `PrismShellTest` holds the helpers shared with `PrismSymphonyFaultTests` (T-R03G0310-008). Seed 0 everywhere;
// frames are small (96 × 96 pixels off screen, 128 × 128 points live). No sleep, no clock, no wall-clock assertion.
// Explicit types, plain loops.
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
@testable import PrismSymphonyExperience

/// Helpers of the presenter and fault tests: shells, hosts, frames, digests and the certified witnesses (test only).
@MainActor enum PrismShellTest {
    typealias Shell = ExperienceShell<PrismSymphonyPresenter>
    typealias Bare = ExperienceEngine<PrismSymphonyExperienceCore>
    /// One control and its values.
    typealias Control = (control: String, values: [Double])

    /// The seed of every shell and engine.
    static let seed: UInt64 = 0
    /// The off-screen frame edge in pixels.
    static let edge: Int = 96
    /// The live host's edge in points.
    static let liveEdge: Double = 128
    /// The canvas size handed to `handlePointer`, points (the input tests' phone viewport).
    static let viewSize: Vec2 = PrismSymphonyInputTests.viewport
    /// The most live frames tried before a host counts as not drawing (the runner tries up to 120).
    static let frameAttempts: Int = 8
    /// The level every shell opens.
    static let openingID: String = "ps-001"
    /// The names of the two backdrop probes.
    static let probeNames: [String] = ["backdrop-top-left", "backdrop-bottom-left"]
    /// The colour class both probes declare.
    static let probeClass: String = FrameColorClass.dark.rawValue

    // MARK: Shells

    /// The catalog id, or a recorded issue.
    static func id() throws -> ExperienceID {
        try #require(PrismSymphonyExperience.id, "PrismSymphonyExperience.id is nil")
    }

    /// A shell in the state registered, from the tests' factory.
    static func make(reduceMotion: Bool = false, reduceFlashing: Bool = false) throws -> Shell {
        PrismSymphonyExperience.make(id: try id(), reduceMotion: reduceMotion, reduceFlashing: reduceFlashing)
    }

    /// A shell prepared with seed 0 and activated.
    static func open(reduceMotion: Bool = false) async throws -> Shell {
        let shell: Shell = try make(reduceMotion: reduceMotion)
        try await shell.prepare(seed: seed)
        try shell.activate()
        return shell
    }

    /// The shell's core, or a recorded issue.
    static func core(_ shell: Shell) throws -> PrismSymphonyExperienceCore {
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

    /// The first adjustable prism of the shell's open level, or a recorded issue.
    static func firstAdjustable(_ shell: Shell) throws -> Int {
        let level: PrismSymphonyLevel = try core(shell).play.level
        return try #require(level.adjustablePrisms.first, "\(level.id) has an adjustable prism")
    }

    /// The turn of prism `prism` by `by` places.
    static func turn(_ prism: Int, by: Int) -> Control {
        (control: "prism.turn", values: [Double(prism), Double(by)])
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
        send(shell, [(control: "level.open", values: [Double(number)])], label: label)
        send(shell, try witness(number), label: label)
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

@Suite(.serialized) @MainActor struct PrismSymphonyPresenterTests {
    /// The open-close cycles of SC-003.
    static let cycles: Int = 12
    /// The footprint growth bound of SC-003: 2 MiB.
    static let memoryBound: Int = 2 * 1_048_576
    /// Whether the footprint bound applies (the memory suites run alone).
    static var isolated: Bool { ProcessInfo.processInfo.environment["PRISM_SYMPHONY_MEMORY_ISOLATED"] == "1" }

    // MARK: - First frame and probes

    @Test func openingDrawsTheFirstLevel() async throws {
        let shell: PrismShellTest.Shell = try await PrismShellTest.open()
        let host: RenderHost = try PrismShellTest.laidOutHost(shell.scene)
        #expect(shell.isSetUp, "the presenter was set up by the host")
        #expect(PrismShellTest.drawLive(host), "a live frame was drawn")
        let live: (rgba: [UInt8], width: Int, height: Int) = PrismShellTest.livePixels(host)
        #expect(FrameChecks.isNonBlank(live.rgba, width: live.width, height: live.height), "the first frame is blank")
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")

        let core: PrismSymphonyExperienceCore = try PrismShellTest.core(shell)
        #expect(core.levelID == PrismShellTest.openingID, "opened \(core.levelID)")
        #expect(core.outcome == nil, "ps-001 is not solved at the opening")

        let probes: [FrameProbe] = shell.frameProbes
        var names: [String] = []
        for probe in probes {
            names.append(probe.name)
            #expect(FrameColorClass(rawValue: probe.expected) != nil, "\(probe.name): class \(probe.expected)")
            #expect(probe.expected == PrismShellTest.probeClass, "\(probe.name): declared \(probe.expected)")
        }
        #expect(names == PrismShellTest.probeNames, "probes \(names)")
        let declared: [String: String] = PrismShellTest.probeClasses(probes)
        #expect(declared == PrismSymphonyFrameProbes.probes, "probes \(declared) are the declared backdrop probes")
        let mismatches: [String] = PrismShellTest.probeMismatches(probes, rgba: live.rgba, width: live.width,
                                                                  height: live.height)
        #expect(mismatches.isEmpty, Comment(rawValue: "opening probes: " + mismatches.joined(separator: "; ")))

        try PrismShellTest.win(shell, 1)
        #expect(PrismShellTest.drawLive(host), "a frame after the win")
        let won: (rgba: [UInt8], width: Int, height: Int) = PrismShellTest.livePixels(host)
        let after: [FrameProbe] = shell.frameProbes
        #expect(after == probes, "the backdrop probes hold after the win")
        let solved: PrismSymphonyExperienceCore = try PrismShellTest.core(shell)
        #expect(solved.outcome?.code == PrismSymphonyExperienceCore.solvedCode, "ps-001 is solved")
        let wonMismatches: [String] = PrismShellTest.probeMismatches(after, rgba: won.rgba, width: won.width,
                                                                     height: won.height)
        #expect(wonMismatches.isEmpty, Comment(rawValue: "solved probes: " + wonMismatches.joined(separator: "; ")))
        print("PROBE presenter-first-frame level=\(core.levelID) probes=\(names.joined(separator: ","))")
        try PrismShellTest.close(shell, host, label: "first frame")
    }

    // MARK: - Controls

    @Test func aPrismTurnAndAPrismSetChangeTheDigestAsTheBareCore() async throws {
        let shell: PrismShellTest.Shell = try await PrismShellTest.open()
        let host: RenderHost = try PrismShellTest.offscreenHost(shell)
        _ = try PrismShellTest.still(host)
        let opening: String = try PrismShellTest.digest(shell)
        let bareOpening: String = try await PrismShellTest.bareDigest([])
        #expect(opening == bareOpening, "the opening equals the bare core's")

        // A prism turn on ps-001, through the shell and through the port.
        let prism: Int = try PrismShellTest.firstAdjustable(shell)
        let turn: PrismShellTest.Control = PrismShellTest.turn(prism, by: 1)
        let back: PrismShellTest.Control = PrismShellTest.turn(prism, by: -1)
        let revision: Int = shell.port.revision
        PrismShellTest.send(shell, [turn], label: "handle")
        let turned: String = try PrismShellTest.digest(shell)
        #expect(turned != opening, "an accepted turn changes the digest")
        let bareTurned: String = try await PrismShellTest.bareDigest([turn])
        #expect(turned == bareTurned, "the turn equals the bare core's")
        #expect(shell.port.revision == revision + 1, "one revision per accepted action")
        let viaPort: ActionResult = shell.port.send(back.control, back.values)
        #expect(viaPort == .accepted, "the port's turn: \(viaPort.code)")
        let returned: String = try PrismShellTest.digest(shell)
        #expect(returned != turned, "the turn back changes the digest (a move is spent)")
        let bareReturned: String = try await PrismShellTest.bareDigest([turn, back])
        #expect(returned == bareReturned, "the port's turn equals the bare core's")
        #expect(PrismShellTest.nonBlank(try PrismShellTest.still(host)), "the frame after the turns is blank")

        // A prism set two places round the allowed list, through the port.
        let core: PrismSymphonyExperienceCore = try PrismShellTest.core(shell)
        let allowed: Int = core.play.level.prisms[prism].allowed.count
        let current: Int = core.playState.settings.indices[prism]
        let target: Int = (current + min(2, allowed - 1)) % allowed
        #expect(target != current, "the set moves prism \(prism) from \(current)")
        let set: PrismShellTest.Control = (control: "prism.set", values: [Double(prism), Double(target)])
        let setRevision: Int = shell.port.revision
        let setResult: ActionResult = shell.port.send(set.control, set.values)
        #expect(setResult == .accepted, "the port's set: \(setResult.code)")
        #expect(shell.port.revision == setRevision + 1, "one revision for the set")
        let afterSet: String = try PrismShellTest.digest(shell)
        #expect(afterSet != returned, "an accepted set changes the digest")
        let bareSet: String = try await PrismShellTest.bareDigest([turn, back, set])
        #expect(afterSet == bareSet, "the set equals the bare core's")
        let setCore: PrismSymphonyExperienceCore = try PrismShellTest.core(shell)
        #expect(setCore.playState.settings.indices[prism] == target, "prism \(prism) is at index \(target)")
        #expect(PrismShellTest.nonBlank(try PrismShellTest.still(host)), "the frame after the set is blank")
        try PrismShellTest.close(shell, host, label: "turn and set")
    }

    @Test func theSummaryNamesLevelOneTheVoicesAndTheirHues() async throws {
        let shell: PrismShellTest.Shell = try await PrismShellTest.open()
        let summary: String = shell.accessibilitySummary
        let lower: String = summary.lowercased()
        #expect(lower.contains("level 1"), "summary: \(summary)")
        #expect(lower.contains("voice"), "summary: \(summary)")
        #expect(lower.contains("hue"), "summary: \(summary)")
        #expect(shell.port.summary == summary, "the port carries the summary")
        let host: RenderHost = try PrismShellTest.offscreenHost(shell)
        try PrismShellTest.close(shell, host, label: "summary")
    }

    // MARK: - Tiers

    @Test func everyTierKeepsTheDigest() async throws {
        let shell: PrismShellTest.Shell = try await PrismShellTest.open()
        let host: RenderHost = try PrismShellTest.offscreenHost(shell)
        let prism: Int = try PrismShellTest.firstAdjustable(shell)
        PrismShellTest.send(shell, [PrismShellTest.turn(prism, by: 1)], label: "tiers")
        let digest: String = try PrismShellTest.digest(shell)
        #expect(shell.qualityProfile.count == PrismSymphonyExperienceCore.qualityTiers, "four quality levels")
        for tier in 0..<PrismSymphonyExperienceCore.qualityTiers {
            try shell.setQualityTier(tier)
            #expect(shell.engine.qualityTier == tier, "tier \(tier) taken")
            #expect(try PrismShellTest.core(shell).qualityTier == tier, "the core's tier \(tier)")
            let image: StillImage = try PrismShellTest.still(host)
            #expect(PrismShellTest.nonBlank(image), "tier \(tier): blank frame")
            #expect(try PrismShellTest.digest(shell) == digest, "tier \(tier) changed the digest")
        }
        let refused: ExperienceError? = PrismShellTest.refusal { try shell.setQualityTier(4) }
        #expect(refused == .invalidTier(4, tiers: 4), "tier 4: \(String(describing: refused))")
        #expect(try PrismShellTest.digest(shell) == digest, "a refused tier keeps the digest")
        try PrismShellTest.close(shell, host, label: "tiers")
    }

    // MARK: - Teardown and memory (SC-003)

    @Test func deactivationLeavesNoLiveGLObject() async throws {
        let shell: PrismShellTest.Shell = try await PrismShellTest.open()
        let host: RenderHost = try PrismShellTest.laidOutHost(shell.scene)
        #expect(PrismShellTest.drawLive(host), "a live frame was drawn")
        #expect(host.resources.stats.liveTotal > 0, "the drawing holds GL objects while open")
        let open: GPUResourceCounts? = shell.diagnostics.gpu
        #expect((open?.objects ?? 0) > 0, "diagnostics while open: \(String(describing: open))")
        try PrismShellTest.close(shell, host, label: "deactivation")
        #expect(shell.engine.core == nil, "the state was dropped")
        #expect(shell.accessibilitySummary.isEmpty, "no summary without a state")
    }

    @Test func aMemoryWarningThenCloseLeavesNoLiveGLObject() async throws {
        let shell: PrismShellTest.Shell = try await PrismShellTest.open()
        let host: RenderHost = try PrismShellTest.offscreenHost(shell)
        let prism: Int = try PrismShellTest.firstAdjustable(shell)
        PrismShellTest.send(shell, [PrismShellTest.turn(prism, by: 1)], label: "warning")
        _ = try PrismShellTest.still(host)
        let digest: String = try PrismShellTest.digest(shell)
        let before: Int = host.resources.stats.liveTotal
        #expect(before > 0, "the drawing holds GL objects before the warning")
        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
        try shell.shedCaches()
        let shed: Int = host.resources.stats.liveTotal
        #expect(shed <= before, "the warning grew the GL objects: \(shed) after \(before)")
        #expect(PrismShellTest.nonBlank(try PrismShellTest.still(host)), "the frame after the warning is blank")
        #expect(try PrismShellTest.digest(shell) == digest, "the warning changed the digest")
        #expect(host.resources.stats.leaked == 0, "leaked GL objects after the warning")
        print("PROBE presenter-memory-warning live-before=\(before) live-after=\(shed)")
        try PrismShellTest.close(shell, host, label: "memory warning")
    }
}

/// SC-003 in a suite of its own, so the regression command can run it alone in the isolated memory process
/// (`PrismSymphonyExperienceTests/PrismSymphonyPresenterMemoryTests`; a test id finer than a class is refused).
@Suite(.serialized) @MainActor struct PrismSymphonyPresenterMemoryTests {
    /// The open-close cycles of SC-003.
    static let cycles: Int = PrismSymphonyPresenterTests.cycles
    /// The footprint growth bound of SC-003: 2 MiB.
    static let memoryBound: Int = PrismSymphonyPresenterTests.memoryBound
    /// Whether the footprint bound applies (the memory suites run alone).
    static var isolated: Bool { PrismSymphonyPresenterTests.isolated }

    @Test func twelveOpenCloseCyclesStayWithinTwoMiB() async throws {
        var readings: [Int] = []
        for cycle in 1...Self.cycles {
            let label: String = "cycle \(cycle)"
            let shell: PrismShellTest.Shell = try await PrismShellTest.open()
            let host: RenderHost = try PrismShellTest.offscreenHost(shell)
            let first: StillImage = try PrismShellTest.still(host)
            let prism: Int = try PrismShellTest.firstAdjustable(shell)
            PrismShellTest.send(shell, [PrismShellTest.turn(prism, by: 1)], label: label)
            let second: StillImage = try PrismShellTest.still(host)
            #expect(PrismShellTest.nonBlank(first) && PrismShellTest.nonBlank(second), "\(label): blank frame")
            try PrismShellTest.close(shell, host, label: label)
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
