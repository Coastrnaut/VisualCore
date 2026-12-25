// StandingWaveGardenProgramSourceTests — feature R03-G10-05 T-R03G1005-028 … -030 (convergence round 1;
// FR-R03G1005-012). The seven expanded program sources of Standing Wave Garden (six part classes and the backdrop) are
// pinned by one SHA-256 over their vertex and fragment texts and stage names, in `programOrder`, so that adopting the
// shared program table and backdrop fragment proves the programs byte-equal (`PROBE program-sources <hex>`). The pin
// was recorded from the sources before the adoption; the film include (T-030) changes the membrane's text on purpose
// and re-pins it after parity and stills agree. An unknown class gets a `#error` fragment naming the game.
// Deterministic; no seed.
#if os(iOS)
import CryptoKit
import Foundation
@testable import StandingWaveGardenExperience
import Testing
import VisualCoreRendering

@Suite("StandingWaveGardenProgramSource")
struct StandingWaveGardenProgramSourceTests {
    /// The pinned digest of the seven sources ("RECORD" only prints it). Before the adoption it was 316ed83b…
    /// (run sources-before) and stayed so after the table and backdrop lifts (run sources-adopted); the film include
    /// changed the membrane's text to 915bac97…, with parity at 1/255 and the stills byte-equal (run film-stills-27).
    static let pinnedDigest: String =
        "915bac973384325d63b4392ef240b5566451bb7a91038fe2605d5be16a39cc09"

    /// The SHA-256 (hex) of every program source in `programOrder`, each stage text and name followed by a NUL.
    static func digest() -> String {
        var data: Data = Data()
        for program in StandingWaveGardenShaders.programOrder {
            let source: LitProgramSource = StandingWaveGardenShaders.programSource(classIndex: program)
            for text in [source.vertex, source.vertexName, source.fragment, source.fragmentName] {
                data.append(Data(text.utf8))
                data.append(0)
            }
        }
        return SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    @Test("the seven program sources equal the pinned digest")
    func programSourcesArePinned() {
        let value: String = Self.digest()
        print("PROBE program-sources \(value)")
        if Self.pinnedDigest != "RECORD" {
            #expect(value == Self.pinnedDigest)
        }
    }

    @Test("an unknown program class gets a #error fragment naming the game")
    func unknownClassIsAnError() {
        let source: LitProgramSource = StandingWaveGardenShaders.programSource(classIndex: 99)
        #expect(source.fragment == "#error unknown Standing Wave Garden program class 99\n")
        #expect(source.vertexName == StandingWaveGardenShaders.vertexName)
    }
}
#endif
