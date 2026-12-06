// SceneAnnouncementsNumbersTests — feature R03-G07-06 T-R03G0706-003 (agent A) (research D8, lifts L3 and L4;
// contract specs/r03-g07-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). `minusSign` is
// U+2212; `signed` for −3 … 3 ("+0") equals the Prism Symphony and Harmonic Archipelago body (copied below); `decimal`
// for 1.25, −0.5, −0, 1/3, 12.0 and a large value at places 0 … 3 (exact-binary rounding, ties to even, U+2212, no
// signed zero), the places clamp to 0 … 6, and "?" for NaN and ±∞. Fixed inputs only, explicit types.
import Testing
@testable import VisualCoreScenes

/// Prism Symphony's and Harmonic Archipelago's `signed(_:)` body, copied.
private func earlierSigned(_ steps: Int) -> String {
    steps >= 0 ? "+\(steps)" : "\u{2212}" + "\(-steps)"
}

/// The minus sign, short for the expectations below.
private let minus: String = "\u{2212}"

@Suite struct SceneAnnouncementsNumbersTests {
    @Test func minusSignIsU2212() {
        #expect(SceneAnnouncements.minusSign == "\u{2212}")
        #expect(Array(SceneAnnouncements.minusSign.unicodeScalars).map { $0.value } == [0x2212])
    }

    @Test func signedMatchesTheEarlierCopies() {
        let expected: [String] = [minus + "3", minus + "2", minus + "1", "+0", "+1", "+2", "+3"]
        for value in -3...3 {
            #expect(SceneAnnouncements.signed(value) == expected[value + 3])
            #expect(SceneAnnouncements.signed(value) == earlierSigned(value))
        }
        #expect(SceneAnnouncements.signed(-40) == earlierSigned(-40))
        #expect(SceneAnnouncements.signed(Int.max) == earlierSigned(Int.max))
    }

    @Test func decimalPlacesZeroToThree() {
        let cases: [(value: Double, texts: [String])] = [
            (1.25, ["1", "1.2", "1.25", "1.250"]),
            (-0.5, ["0", minus + "0.5", minus + "0.50", minus + "0.500"]),
            (-0.0, ["0", "0.0", "0.00", "0.000"]),
            (1.0 / 3.0, ["0", "0.3", "0.33", "0.333"]),
            (12.0, ["12", "12.0", "12.00", "12.000"]),
            (-2.5, [minus + "2", minus + "2.5", minus + "2.50", minus + "2.500"]),
            (1234.5, ["1234", "1234.5", "1234.50", "1234.500"]),
        ]
        for entry in cases {
            for places in 0...3 {
                #expect(SceneAnnouncements.decimal(entry.value, places: places) == entry.texts[places])
            }
        }
    }

    @Test func decimalRoundsTheExactBinaryValue() {
        // 0.15 is stored just below 0.15; 0.5 and 2.5 are exact ties and go to even.
        #expect(SceneAnnouncements.decimal(0.15, places: 1) == "0.1")
        #expect(SceneAnnouncements.decimal(0.5, places: 0) == "0")
        #expect(SceneAnnouncements.decimal(1.5, places: 0) == "2")
        #expect(SceneAnnouncements.decimal(0.125, places: 2) == "0.12")
        #expect(SceneAnnouncements.decimal(-0.001, places: 2) == "0.00")
        #expect(SceneAnnouncements.decimal(-0.006, places: 2) == minus + "0.01")
    }

    @Test func decimalClampsPlaces() {
        #expect(SceneAnnouncements.decimal(1.0 / 3.0, places: -2) == "0")
        #expect(SceneAnnouncements.decimal(1.0 / 3.0, places: 6) == "0.333333")
        #expect(SceneAnnouncements.decimal(1.0 / 3.0, places: 9) == "0.333333")
        #expect(SceneAnnouncements.decimal(-1.0 / 3.0, places: Int.max) == minus + "0.333333")
        #expect(SceneAnnouncements.decimal(2, places: Int.min) == "2")
    }

    @Test func decimalNonFiniteIsAQuestionMark() {
        #expect(SceneAnnouncements.decimal(.nan, places: 2) == "?")
        #expect(SceneAnnouncements.decimal(.infinity, places: 2) == "?")
        #expect(SceneAnnouncements.decimal(-.infinity, places: 0) == "?")
    }
}
