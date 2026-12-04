// WarmProgramSetTests — feature R03-G04-10 (T-R03G0410-004, research R2 L7/L8; contracts/api.md
// §VisualCoreRendering). iOS simulator tests of the shared program warming on a real `RenderHost` registry: a host
// starts on an empty `ProbeScene` (the baseline of live objects), then a `WarmScene` warms its named sources in setup
// and releases them in teardown (`replaceScene` runs both with the context current). Good sources are compiled and
// held in order, a compile error and a throwing source closure are skipped, the first failure is kept as
// "<name>: <error>"; a second warm releases the first one's programs; release is safe twice and after a program was
// already released by someone else (a drawing sharing the cached program); teardown brings the registry's live
// programs back to the baseline. Explicit types, plain loops, no wall-clock asserts.
#if os(iOS)
import Testing
import VisualCoreDiagnostics
@testable import VisualCoreRendering

/// The error of a source closure that throws before any compile.
struct InjectedSourceFailure: Error, CustomStringConvertible {
    /// The fixed text of the failure.
    var description: String { "injected source failure" }
}

/// Shared GLSL of the warming tests: a full-screen triangle and solid-colour fragments.
enum WarmTestSources {
    static let vertex: String = """
    out vec2 uv;
    void main() {
        vec2 p = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2));
        uv = p;
        gl_Position = vec4(p * 2.0 - 1.0, 0.0, 1.0);
    }
    """

    /// A solid fragment of colour (`r`, `g`, `b`); distinct colours give distinct cached programs.
    static func solid(_ r: Double, _ g: Double, _ b: Double) -> String {
        "precision mediump float;\nout vec4 c;\nvoid main() { c = vec4(\(r), \(g), \(b), 1.0); }"
    }

    /// A fragment that does not compile.
    static let broken: String = "precision mediump float;\nout vec4 c;\nvoid main() { c = vec4(1.0, 0.0; }"

    /// A good named source of colour (`r`, `g`, `b`).
    static func good(_ name: String, _ r: Double, _ g: Double, _ b: Double)
        -> (name: String, source: () throws -> LitProgramSource) {
        let fragment: String = solid(r, g, b)
        return (name: name, source: {
            LitProgramSource(vertex: vertex, fragment: fragment, vertexName: "warm-test-vertex",
                             fragmentName: "warm-test-\(name)")
        })
    }

    /// A named source that fails to compile.
    static func broken(_ name: String) -> (name: String, source: () throws -> LitProgramSource) {
        (name: name, source: {
            LitProgramSource(vertex: vertex, fragment: broken, vertexName: "warm-test-vertex",
                             fragmentName: "warm-test-\(name)")
        })
    }

    /// A named source whose closure throws `InjectedSourceFailure`.
    static func thrown(_ name: String) -> (name: String, source: () throws -> LitProgramSource) {
        (name: name, source: { throw InjectedSourceFailure() })
    }
}

/// A scene that warms `sources` in setup (`warmsInSetup` times) and releases them in teardown; `beforeRelease` runs
/// first in teardown, with the context current.
@MainActor
final class WarmScene: RenderScene {
    var set: WarmProgramSet = WarmProgramSet()
    let sources: [(name: String, source: () throws -> LitProgramSource)]
    var warmsInSetup: Int = 1
    var releasesInTeardown: Int = 1
    var beforeRelease: (RenderContext, WarmProgramSet) -> Void = { _, _ in }
    /// The value `warm` returned the last time.
    var returned: String?
    /// The live programs right after each warm of setup.
    var liveAfterWarm: [Int] = []

    init(_ sources: [(name: String, source: () throws -> LitProgramSource)]) {
        self.sources = sources
    }

    func setup(_ context: RenderContext) throws {
        for _ in 0..<warmsInSetup {
            returned = set.warm(sources, registry: context.resources)
            liveAfterWarm.append(context.resources.stats.liveCount[.program] ?? 0)
        }
    }

    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {}

    func teardown(_ context: RenderContext) {
        beforeRelease(context, set)
        for _ in 0..<releasesInTeardown { set.release(context.resources) }
    }
}

@Suite(.serialized) @MainActor struct WarmProgramSetTests {
    static func livePrograms(_ host: RenderHost) -> Int {
        host.resources.stats.liveCount[.program] ?? 0
    }

    @Test func emptySetHoldsNothing() {
        let set: WarmProgramSet = WarmProgramSet()
        #expect(set.count == 0)
        #expect(set.programs.isEmpty)
        #expect(set.failure == nil)
    }

    @Test func goodSourcesAreHeldAndTheFirstFailureIsNamed() throws {
        let host: RenderHost = try RenderHost(scene: ProbeScene())
        let baseline: Int = Self.livePrograms(host)
        let scene: WarmScene = WarmScene([
            WarmTestSources.good("matte", 1, 0, 0),
            WarmTestSources.broken("spiral"),
            WarmTestSources.thrown("ring"),
            WarmTestSources.good("link", 0, 1, 0)
        ])
        host.replaceScene(scene)
        #expect(scene.set.count == 2, "the two good sources are held")
        #expect(Self.livePrograms(host) == baseline + 2)
        let failure: String = scene.set.failure ?? ""
        #expect(failure.hasPrefix("spiral: "), "the first failure by name: \(failure)")
        #expect(scene.returned == scene.set.failure, "warm returns the recorded failure")
        let held: [ShaderProgram] = scene.set.programs
        #expect(held.count == 2 && held[0] !== held[1], "distinct programs in source order")
        host.replaceScene(ProbeScene())
        #expect(scene.set.count == 0, "teardown released the set")
        #expect(Self.livePrograms(host) == baseline, "no warmed program stays live")
        for program in held { #expect(program.released) }
        #expect(scene.set.failure == failure, "release keeps the failure")
        host.destroy()
    }

    @Test func aThrowingSourceIsNamedWithItsError() throws {
        let host: RenderHost = try RenderHost(scene: ProbeScene())
        let scene: WarmScene = WarmScene([
            WarmTestSources.thrown("voice"),
            WarmTestSources.broken("prism"),
            WarmTestSources.good("ring", 0, 0, 1)
        ])
        host.replaceScene(scene)
        #expect(scene.set.failure == "voice: injected source failure")
        #expect(scene.set.count == 1)
        host.destroy()
    }

    @Test func everySourceCompilingLeavesNoFailure() throws {
        let host: RenderHost = try RenderHost(scene: ProbeScene())
        let scene: WarmScene = WarmScene([WarmTestSources.good("a", 1, 1, 0), WarmTestSources.good("b", 0, 1, 1)])
        host.replaceScene(scene)
        #expect(scene.set.failure == nil)
        #expect(scene.returned == nil)
        #expect(scene.set.count == 2)
        host.destroy()
    }

    @Test func aSecondWarmReleasesTheFirst() throws {
        let host: RenderHost = try RenderHost(scene: ProbeScene())
        let baseline: Int = Self.livePrograms(host)
        let scene: WarmScene = WarmScene([WarmTestSources.good("a", 1, 0, 1), WarmTestSources.thrown("b")])
        scene.warmsInSetup = 2
        host.replaceScene(scene)
        #expect(scene.liveAfterWarm == [baseline + 1, baseline + 1], "the first warm's program was released")
        #expect(scene.set.count == 1)
        #expect(scene.set.failure == "b: injected source failure", "the second warm records its own failure")
        host.replaceScene(ProbeScene())
        #expect(Self.livePrograms(host) == baseline)
        host.destroy()
    }

    @Test func releaseIsSafeTwiceAndAfterAnOutsideRelease() throws {
        let host: RenderHost = try RenderHost(scene: ProbeScene())
        let baseline: Int = Self.livePrograms(host)
        let staleBefore: Int = host.resources.stats.staleRejected
        let scene: WarmScene = WarmScene([WarmTestSources.good("a", 0.5, 0, 0), WarmTestSources.good("b", 0, 0.5, 0)])
        scene.releasesInTeardown = 2
        // A drawing that shares the cached program releases it first (as `ShaderMeshRenderer.release()` does).
        scene.beforeRelease = { (context: RenderContext, set: WarmProgramSet) in
            if let first = set.programs.first { context.resources.release(first) }
        }
        host.replaceScene(scene)
        #expect(Self.livePrograms(host) == baseline + 2)
        host.replaceScene(ProbeScene())
        #expect(scene.set.count == 0)
        #expect(Self.livePrograms(host) == baseline, "each program was deleted exactly once")
        #expect(host.resources.stats.staleRejected == staleBefore, "no stale release")
        host.destroy()
        #expect(host.resources.stats.leaked == 0, "leaked GPU objects")
    }
}
#endif
