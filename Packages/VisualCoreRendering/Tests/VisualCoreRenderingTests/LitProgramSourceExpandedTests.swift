// LitProgramSourceExpandedTests — feature R03-G06-05 T-R03G0605-048: `LitProgramSource.expanded` resolves the
// VisualCore includes of the fragment, keeps the unexpanded text when the expansion throws, and leaves the vertex
// stage and both names as given; `expandIncludes` is the same expansion as `ShaderBundle.visualCoreIncludes`.
import Testing
@testable import VisualCoreRendering

/// The shared program-source construction of the lit games.
@Suite struct LitProgramSourceExpandedTests {
    static let vertex: String = "precision highp float;\nvoid main() { gl_Position = vec4(0.0); }\n"

    @Test func includesAreExpanded() throws {
        let fragment: String = "precision highp float;\n#include \"vc/glass.glsl\"\nout vec4 color;\n"
            + "void main() { color = vec4(vc_glassTint(vec3(1.0), vec3(0.0), 0.5), 1.0); }\n"
        let source: LitProgramSource = LitProgramSource.expanded(vertex: Self.vertex, fragment: fragment,
                                                                 vertexName: "t.vert", fragmentName: "t.frag")
        #expect(!source.fragment.contains("#include"))
        #expect(source.fragment.contains("vc_glassColour"))
        #expect(source.fragment == (try LitProgramSource.expandIncludes(fragment, named: "t.frag")))
        #expect(source.fragment == (try ShaderBundle.visualCoreIncludes.expand(source: fragment, named: "t.frag").text))
        #expect(source.vertex == Self.vertex)
        #expect(source.vertexName == "t.vert")
        #expect(source.fragmentName == "t.frag")
    }

    @Test func anUnknownIncludeKeepsTheText() {
        let fragment: String = "precision highp float;\n#include \"vc/absent.glsl\"\nvoid main() {}\n"
        #expect(throws: (any Error).self) { try LitProgramSource.expandIncludes(fragment, named: "bad.frag") }
        let source: LitProgramSource = LitProgramSource.expanded(vertex: Self.vertex, fragment: fragment,
                                                                 vertexName: "v", fragmentName: "bad.frag")
        #expect(source.fragment == fragment)
    }

    @Test func noIncludesIsTheSameText() {
        let fragment: String = "precision highp float;\nout vec4 color;\nvoid main() { color = vec4(1.0); }\n"
        let source: LitProgramSource = LitProgramSource.expanded(vertex: Self.vertex, fragment: fragment,
                                                                 vertexName: "v", fragmentName: "f")
        #expect(source.fragment.contains("void main() { color = vec4(1.0); }"))
    }
}
