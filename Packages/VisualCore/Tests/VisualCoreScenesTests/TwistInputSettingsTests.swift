// TwistInputSettingsTests — feature R03-G17-06 T-R03G1706-006 (contract
// specs/r03-g17-06-touch-and-spatial-interaction/contracts/shared.md §L3). The standard values, both ends of each
// range, every refusal with the field's name and value, the order of two refusals, and the reason codes of two tags.
// Fixed inputs only, plain loops and explicit types (CI type-check rule).
import Testing
@testable import VisualCoreScenes

private enum FirstGame: TwistInputGame {
    static var inputReasonCode: String { "test-first.input" }
}

private enum SecondGame: TwistInputGame {
    static var inputReasonCode: String { "test-second.input" }
}

@Suite struct TwistInputSettingsTests {
    private typealias Settings = TwistInputSettings<FirstGame>

    private static let names: [String] = ["stepTravel", "touchRadius", "highlightGain"]
    private static let standard: [Double] = [24, 22, 0.5]
    private static let low: [Double] = [8, 22, 0]
    private static let high: [Double] = [64, 44, 1]

    /// The refusal of three values in field order, or nil when they are accepted.
    private func refusal(_ values: [Double]) -> TwistInputError<FirstGame>? {
        do {
            _ = try Settings(stepTravel: values[0], touchRadius: values[1], highlightGain: values[2])
            return nil
        } catch {
            return error
        }
    }

    /// The field name and the value's bit pattern of a refusal (NaN is not equal to itself).
    private func parts(_ error: TwistInputError<FirstGame>?) -> (name: String, bits: UInt64)? {
        guard case .setting(let name, let value)? = error else { return nil }
        return (name: name, bits: value.bitPattern)
    }

    @Test func standardAndRangeEnds() throws {
        let standard: Settings = Settings.standard
        #expect(standard.stepTravel == 24 && standard.touchRadius == 22 && standard.highlightGain == 0.5)
        #expect(standard == (try Settings(stepTravel: 24, touchRadius: 22, highlightGain: 0.5)))
        #expect(refusal(Self.low) == nil, "the low ends")
        #expect(refusal(Self.high) == nil, "the high ends")
        let ends: Settings = try Settings(stepTravel: 64, touchRadius: 44, highlightGain: 1)
        #expect(ends.stepTravel == 64 && ends.touchRadius == 44 && ends.highlightGain == 1)
    }

    @Test func refusalsNameTheFirstBadField() {
        for field in 0..<3 {
            let bad: [Double] = [Self.low[field].nextDown, Self.high[field].nextUp, Double.nan, Double.infinity,
                                 -Double.infinity]
            for value in bad {
                var values: [Double] = Self.standard
                values[field] = value
                let found: (name: String, bits: UInt64)? = parts(refusal(values))
                #expect(found?.name == Self.names[field], "field \(field), value \(value)")
                #expect(found?.bits == value.bitPattern, "field \(field), value \(value)")
            }
        }
        let twoBad: [[Double]] = [[7, 99, 0.5], [24, 99, Double.nan], [7, 22, 2]]
        let firstName: [String] = ["stepTravel", "touchRadius", "stepTravel"]
        for (index, values) in twoBad.enumerated() {
            #expect(parts(refusal(values))?.name == firstName[index], "pair \(index)")
        }
    }

    @Test func twoTagsGiveTheirOwnReasonCodes() {
        let first: TwistInputError<FirstGame> = .setting(name: "touchRadius", value: 1)
        let second: TwistInputError<SecondGame> = .setting(name: "touchRadius", value: 1)
        #expect(first.reasonCode == "test-first.input")
        #expect(second.reasonCode == "test-second.input")
        #expect(refusal([24, 1, 0.5]) == first)
    }
}
