// FieldRangeCheckTests — feature R03-G04-05 T-R03G0405-038: order and both refusals of the shared field check.
import XCTest
@testable import VisualCoreMath

final class FieldRangeCheckTests: XCTestCase {
    func testNonFiniteComesBeforeAnEarlierOutOfRangeValue() throws {
        let fields: [(String, Double, ClosedRange<Double>)] = [("a", 5, 0...1), ("b", .nan, 0...1), ("c", 9, 0...1)]
        let refusal = try XCTUnwrap(FieldRangeCheck.firstRefusal(fields))
        XCTAssertEqual(refusal.field, "b")
        XCTAssertTrue(refusal.value.isNaN)
    }

    func testFirstOutOfRangeInListOrder() throws {
        let fields: [(String, Double, ClosedRange<Double>)] = [("a", 0.5, 0...1), ("b", -1, 0...1), ("c", 9, 0...1)]
        let refusal = try XCTUnwrap(FieldRangeCheck.firstRefusal(fields))
        XCTAssertEqual(refusal.field, "b")
        XCTAssertEqual(refusal.value, -1)
        XCTAssertEqual(FieldRangeCheck.firstOutOfRange(fields)?.field, "b")
    }

    func testAcceptedAndInfinite() {
        XCTAssertNil(FieldRangeCheck.firstRefusal([("a", 0, 0...1), ("b", 1, 0...1)]))
        XCTAssertNil(FieldRangeCheck.firstNonFinite([]))
        XCTAssertEqual(FieldRangeCheck.firstNonFinite([("x", 1), ("y", -.infinity)])?.field, "y")
        XCTAssertEqual(FieldRangeCheck.firstOutOfRange([("n", .nan, 0...1)])?.field, "n", "NaN is outside")
    }
}
