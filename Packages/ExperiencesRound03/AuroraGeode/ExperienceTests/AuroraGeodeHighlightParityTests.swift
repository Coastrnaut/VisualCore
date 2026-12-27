// AuroraGeodeHighlightParityTests — feature R03-G23-06 T-R03G2306-005 (LOOK) (US3; FR-R03G2306-007; SC-R03G2306-007;
// contract specs/r03-g23-06-touch-and-spatial-interaction/contracts/interaction.md §AuroraGeodeExperience, Programs).
// The texts of the nine recorded programs by their digests, `PROBE shader-digest <program> <vertex> <fragment>`,
// printed before the shaders are edited. While `recordedDigests` is empty the test only prints. No clock, no random
// source, no GL call.
#if os(iOS)
import Testing
import VisualCoreRendering
import VisualCoreTestSupport
@testable import AuroraGeodeExperience

/// The recorded shader texts (see the file header).
///
/// Cost: 18 digests. Deterministic.
@Suite(.serialized) @MainActor struct AuroraGeodeHighlightParityTests {
    /// The digests of the nine recorded programs' expanded texts, printed at the base commit (T-R03G2306-006) before
    /// the shaders were edited; empty until then.
    static let recordedDigests: [(program: AuroraGeodeProgram, vertex: String, fragment: String)] = []

    /// The texts of the nine recorded programs hold no highlight and are, once recorded, the recorded ones.
    @Test func baseSourcesHoldNoHighlight() {
        let programs: [AuroraGeodeProgram] = AuroraGeodeProgram.allCases
        #expect(programs.map { $0.rawValue } == Array(0...8), "nine programs")
        var found: [AuroraGeodeProgram: (vertex: String, fragment: String)] = [:]
        for program in programs {
            let source: LitProgramSource = AuroraGeodeShaders.programSource(classIndex: program.rawValue)
            for text in [source.vertex, source.fragment] {
                #expect(text.contains("void main("), "\(program): a whole stage")
                #expect(!text.contains("#include"), "\(program): every include is resolved")
                #expect(!text.contains("u_ag_halo") && !text.contains("u_ag_raise"), "\(program) holds a highlight")
            }
            let vertex: String = ShaderSourcePins.digest(source.vertex)
            let fragment: String = ShaderSourcePins.digest(source.fragment)
            print("PROBE shader-digest \(program) \(vertex) \(fragment)")
            found[program] = (vertex, fragment)
        }
        guard !Self.recordedDigests.isEmpty else { return }
        #expect(Self.recordedDigests.map { $0.program.rawValue }.sorted() == Array(0...8), "nine recorded pairs")
        for row in Self.recordedDigests {
            #expect(found[row.program]?.vertex == row.vertex, "\(row.program): another vertex text")
            #expect(found[row.program]?.fragment == row.fragment, "\(row.program): another fragment text")
        }
    }
}
#endif
