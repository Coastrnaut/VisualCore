// BackdropFrameProbesTests — feature R03-G04-10 T-R03G0410-002 (agent A) (research R2 L3; contract
// specs/r03-g04-10-implementation-lock-and-device-read/contracts/api.md): the shared backdrop probe pair gives the
// names, positions, order and manifest expectations Harmonic Helix (top-left, bottom-right) and Ripple Clockwork and
// Prism Symphony (top-left, bottom-left) declared by hand, all `dark` by default.
import Foundation
import Testing
import VisualCoreExperience

@Suite struct BackdropFrameProbesTests {
    @Test func theHelixPairMatchesItsHandWrittenProbes() {
        let pair = BackdropFrameProbes(.topLeft, .bottomRight)
        #expect(pair.probes == ["backdrop-top-left": "dark", "backdrop-bottom-right": "dark"])
        let expected = [FrameProbe(name: "backdrop-top-left", x: 0.02, y: 0.02, expected: "dark"),
                        FrameProbe(name: "backdrop-bottom-right", x: 0.98, y: 0.98, expected: "dark")]
            .compactMap { $0 }
        #expect(expected.count == 2)
        #expect(pair.frameProbes == expected)
    }

    @Test func theRipplePrismPairMatchesItsHandWrittenProbes() {
        let pair = BackdropFrameProbes(.topLeft, .bottomLeft)
        #expect(pair.probes == ["backdrop-top-left": "dark", "backdrop-bottom-left": "dark"])
        let expected = [FrameProbe(name: "backdrop-top-left", x: 0.02, y: 0.02, expected: "dark"),
                        FrameProbe(name: "backdrop-bottom-left", x: 0.02, y: 0.98, expected: "dark")]
            .compactMap { $0 }
        #expect(pair.frameProbes == expected)
        #expect(pair.first.name == "backdrop-top-left")
        #expect(pair.second.name == "backdrop-bottom-left")
        #expect(pair.expected == FrameColorClass.dark.rawValue)
    }

    @Test func everyCornerHasItsNameAndPosition() {
        let corners = BackdropFrameProbes.Corner.allCases
        #expect(corners.map(\.name) == ["backdrop-top-left", "backdrop-top-right", "backdrop-bottom-left",
                                        "backdrop-bottom-right"])
        #expect(corners.map(\.x) == [0.02, 0.98, 0.02, 0.98])
        #expect(corners.map(\.y) == [0.02, 0.02, 0.98, 0.98])
    }

    @Test func anotherColourClassIsExpectedByBothProbes() {
        let pair = BackdropFrameProbes(.topRight, .bottomLeft, colorClass: .light)
        #expect(pair.probes == ["backdrop-top-right": "light", "backdrop-bottom-left": "light"])
        #expect(pair.frameProbes.map(\.expected) == ["light", "light"])
        #expect(pair.frameProbes.map(\.name) == ["backdrop-top-right", "backdrop-bottom-left"])
    }
}
