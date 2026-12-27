// MoireObservatoryHighlightParityTests — feature R03-G22-06 T-R03G2206-006 (agent I) (US3; FR-R03G2206-007;
// SC-R03G2206-007; contract specs/r03-g22-06-touch-and-spatial-interaction/contracts/interaction.md §Shader surface).
// The texts of the ten recorded programs by their digests, `PROBE shader-digest <class> <vertex> <fragment>`, printed
// before the shaders are edited. While `recordedDigests` is empty the test only prints. No clock, no random source, no
// GL call.
#if os(iOS)
import Testing
import VisualCoreRendering
import VisualCoreTestSupport
@testable import MoireObservatoryExperience

/// The recorded shader texts (see the file header).
///
/// Cost: ten digests. Deterministic.
@Suite(.serialized) @MainActor struct MoireObservatoryHighlightParityTests {
    /// The digests of the ten recorded programs' expanded texts, printed at the base commit (T-R03G2206-007) before the
    /// shaders were edited; empty until then.
    static let recordedDigests: [(classIndex: Int, vertex: String, fragment: String)] = []

    /// The texts of the ten recorded programs hold no highlight and are, once recorded, the recorded ones.
    @Test func baseSourcesHoldNoHighlight() {
        let order: [Int] = MoireObservatoryShaders.programOrder
        #expect(order.sorted() == Array(0...9), "\(order)")
        var found: [Int: (vertex: String, fragment: String)] = [:]
        for index in order {
            let source: LitProgramSource = MoireObservatoryShaders.programSource(classIndex: index)
            #expect(source.vertex.contains("void main(") && source.fragment.contains("void main("), "class \(index)")
            #expect(!source.vertex.contains("u_highlight") && !source.fragment.contains("u_highlight"),
                    "class \(index) holds a highlight")
            let vertex: String = ShaderSourcePins.digest(source.vertex)
            let fragment: String = ShaderSourcePins.digest(source.fragment)
            print("PROBE shader-digest \(index) \(vertex) \(fragment)")
            found[index] = (vertex, fragment)
        }
        guard !Self.recordedDigests.isEmpty else { return }
        #expect(Self.recordedDigests.map { $0.classIndex }.sorted() == Array(0...9), "ten recorded pairs")
        for row in Self.recordedDigests {
            #expect(found[row.classIndex]?.vertex == row.vertex, "class \(row.classIndex): another vertex text")
            #expect(found[row.classIndex]?.fragment == row.fragment, "class \(row.classIndex): another fragment text")
        }
    }
}
#endif
