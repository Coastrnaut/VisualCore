// PresenterChecksFallbackTests — feature R03-G06-10 T-R03G0610-004 (agent C) (FR-R03G0610-012; research R2, lift S6).
// Proves `PresenterChecks.forcedLitFallback` on a test presenter over the sample core whose lit drawing builds one
// "lit part" on the first frame after a release and refuses the build past its seam (the games'
// `failAfterBuildsForTesting` at `partBuilds`): the passing path records nothing, prints its probe and closes the
// shell; a drawing that hides its reason is recorded with the games' texts; a presenter without a drawing throws "a
// lit drawing". The presenter clears to a dark backdrop with a light centre square either way (so every frame is
// non-blank) and declares the two backdrop probes only while lit. Seed 0; small off-screen frames (the sample core
// does not tick on them); no sleep, no clock.
import CVisualCoreGL
import SwiftUI
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreRendering
import VisualCoreTestSupport

/// A lit drawing stand-in: one lit part after a build, none after a release or a refused build (test only).
@MainActor
final class FallbackKitDrawing: LitFallbackReporting {
    /// The builds that succeeded so far.
    private(set) var partBuilds: Int = 0
    /// Refuse every build once `partBuilds` reaches this count (the games' seam); nil builds always.
    var failAfterBuildsForTesting: Int?
    /// Report no reason even when a build is refused (a broken drawing).
    var hidesReason: Bool = false
    /// The live lit parts.
    private(set) var gpuParts: Int = 0
    private(set) var fallbackReason: String?

    /// Builds the lit part when none is live, unless the seam refuses it.
    func build() {
        guard gpuParts == 0 else { return }
        if let limit = failAfterBuildsForTesting, partBuilds >= limit {
            fallbackReason = hidesReason ? nil : "part build refused"
            return
        }
        partBuilds += 1
        gpuParts = 1
        fallbackReason = nil
    }

    func releaseGPU() {
        gpuParts = 0
    }
}

/// A dark backdrop with a light centre square over the sample core, with a `FallbackKitDrawing` rebuilt on draw and
/// released by `shedCaches()`; one texture while set up; the backdrop probes only while lit (test only).
@MainActor
final class FallbackKitPresenter: ExperiencePresenter {
    typealias Core = SampleExperienceCore<NoFault>

    /// The lit drawing; nil when a test builds a presenter without one.
    let drawing: FallbackKitDrawing?
    private var texture: Texture?

    init(drawing: FallbackKitDrawing?) {
        self.drawing = drawing
    }

    func setup(_ context: RenderContext) throws {
        texture = try context.resources.makeTexture(width: 1, height: 1, label: "fallback-kit")
    }

    func draw(_ core: Core, tier: Int, context: RenderContext, frame: FrameInfo) throws {
        drawing?.build()
        vcglClearColor(0.04, 0.04, 0.06, 1)
        vcglClear(GLbitfield(GL_COLOR_BUFFER_BIT))
        let width: Int = context.pixelWidth, height: Int = context.pixelHeight
        guard width >= 4, height >= 4 else { return }
        vcglEnable(GLenum(GL_SCISSOR_TEST))
        vcglScissor(GLint(width / 4), GLint(height / 4), GLsizei(width / 2), GLsizei(height / 2))
        vcglClearColor(0.9, 0.9, 0.9, 1)
        vcglClear(GLbitfield(GL_COLOR_BUFFER_BIT))
        vcglDisable(GLenum(GL_SCISSOR_TEST))
    }

    func teardown(_ context: RenderContext) {
        drawing?.releaseGPU()
        guard let texture else { return }
        context.resources.release(texture)
        self.texture = nil
    }

    func shedCaches() {
        drawing?.releaseGPU()
    }

    func probes(_ core: Core) -> [FrameProbe] {
        guard drawing?.fallbackReason == nil else { return [] }
        return [FrameProbe(name: "backdrop-top-left", x: 0.02, y: 0.02, expected: "dark"),
                FrameProbe(name: "backdrop-bottom-left", x: 0.02, y: 0.98, expected: "dark")].compactMap { $0 }
    }

    func describe(_ core: Core) -> String {
        "marker at \(core.x), \(core.y)"
    }

    func makeControls(_ port: ExperienceActionPort) -> AnyView {
        AnyView(EmptyView())
    }
}

@Suite(.serialized) @MainActor struct PresenterChecksFallbackTests {
    typealias Kit = ExperienceShellKit<FallbackKitPresenter>
    typealias Shell = ExperienceShell<FallbackKitPresenter>

    /// The nudge: one cell left.
    static let nudge: Kit.Nudge = { _ in (control: "move", values: [-1, 0]) }

    /// A kit whose shells hold the drawing `made()` returns and whose issues go to `log`.
    func makeKit(_ log: KitIssueLog, drawing made: @escaping () -> FallbackKitDrawing?) -> Kit {
        Kit(id: SampleExperience.id, name: "SampleExperience", levelID: { _ in "sample-1" }, record: { log.add($0) },
            make: { (id: ExperienceID, _: Bool, _: Bool) -> Shell in
                ExperienceShell(id: id, presenter: FallbackKitPresenter(drawing: made()))
            })
    }

    /// The play under the fallback: the nudge undone (one cell right).
    static func back(_ shell: Shell, _ nudged: Kit.Control) -> Kit.Control {
        (control: "move", values: [-nudged.values[0], 0])
    }

    @Test func aForcedFallbackPassesOnADrawingThatFallsBack() async throws {
        let log: KitIssueLog = KitIssueLog()
        var drawings: [FallbackKitDrawing] = []
        let kit: Kit = makeKit(log, drawing: {
            let drawing: FallbackKitDrawing = FallbackKitDrawing()
            drawings.append(drawing)
            return drawing
        })
        var played: [Kit.Control] = []
        try await PresenterChecks.forcedLitFallback(kit, nudge: Self.nudge, probeCount: 2,
                                                    drawing: { $0.drawing }, gpuParts: { $0.gpuParts },
                                                    force: { $0.failAfterBuildsForTesting = $0.partBuilds },
                                                    play: { (shell: Shell, nudged: Kit.Control) -> Kit.Control in
                                                        let back: Kit.Control = Self.back(shell, nudged)
                                                        played.append(back)
                                                        return back
                                                    })
        #expect(log.texts == [])
        #expect(drawings.count == 1, "one shell")
        #expect(drawings.first?.partBuilds == 1, "one build before the seam")
        #expect(drawings.first?.fallbackReason == "part build refused")
        #expect(played.count == 1)
        #expect(played.first?.values == [1, 0], "the play is given the nudge")
    }

    @Test func aDrawingThatHidesItsReasonIsRecordedWithTheGamesTexts() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log, drawing: {
            let drawing: FallbackKitDrawing = FallbackKitDrawing()
            drawing.hidesReason = true
            return drawing
        })
        try await PresenterChecks.forcedLitFallback(kit, nudge: Self.nudge, probeCount: 2,
                                                    drawing: { $0.drawing }, gpuParts: { $0.gpuParts },
                                                    force: { $0.failAfterBuildsForTesting = $0.partBuilds },
                                                    play: { Self.back($0, $1) })
        #expect(log.texts == ["a refused build reports a typed reason", "the fallback declares no probe: 2",
                              "still no probe under the fallback"])
    }

    @Test func aWrongProbeCountAndAnUnforcedDrawingAreRecorded() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log, drawing: { FallbackKitDrawing() })
        try await PresenterChecks.forcedLitFallback(kit, nudge: Self.nudge, probeCount: 3,
                                                    drawing: { $0.drawing }, gpuParts: { $0.gpuParts },
                                                    force: { _ in }, play: { Self.back($0, $1) })
        #expect(log.texts == ["the lit frame declares probes", "a refused build reports a typed reason",
                              "no lit part survives the failure", "the fallback declares no probe: 2",
                              "still no probe under the fallback"])
    }

    @Test func aPresenterWithoutADrawingThrows() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log, drawing: { nil })
        await #expect(throws: ExperienceShellKitFailure("a lit drawing")) {
            try await PresenterChecks.forcedLitFallback(kit, nudge: Self.nudge, probeCount: 2,
                                                        drawing: { $0.drawing }, gpuParts: { $0.gpuParts },
                                                        force: { _ in }, play: { Self.back($0, $1) })
        }
        #expect(log.texts == [], "the lit frame passed before the drawing was required")
    }
}
