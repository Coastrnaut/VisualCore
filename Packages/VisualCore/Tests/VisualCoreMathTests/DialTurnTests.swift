// DialTurnTests — feature R03-G13-01 T-R03G1301-004 (contract
// specs/r03-g13-01-domain-rules-normalized-action-cont/contracts/spectrum-garden-core.md, section
// "VisualCoreMath.DialTurn"). The shared dial step: the initializer accepts exactly the directions +1 and −1 for any
// control; equal values are equal and hash equal; a JSON round trip keeps both fields; decoding a direction other than
// ±1 throws `DecodingError.dataCorrupted`. Short and fast.
import Foundation
import Testing
import VisualCoreMath

@Suite struct DialTurnTests {
    @Test func onlyPlusAndMinusOneAreDirections() {
        let controls: [Int] = [Int.min, -1, 0, 1, 7, Int.max]
        let refused: [Int] = [0, 2, -2, 12, -12, Int.min, Int.max]
        for control in controls {
            for direction in [1, -1] {
                let turn: DialTurn? = DialTurn(control: control, direction: direction)
                #expect(turn?.control == control, "control \(control) direction \(direction)")
                #expect(turn?.direction == direction, "control \(control) direction \(direction)")
            }
            for direction in refused {
                #expect(DialTurn(control: control, direction: direction) == nil, "control \(control) \(direction)")
            }
        }
    }

    @Test func equalValuesAreEqualAndHashEqual() throws {
        let first: DialTurn = try #require(DialTurn(control: 4, direction: -1))
        let second: DialTurn = try #require(DialTurn(control: 4, direction: -1))
        let otherDirection: DialTurn = try #require(DialTurn(control: 4, direction: 1))
        let otherControl: DialTurn = try #require(DialTurn(control: 5, direction: -1))
        #expect(first == second)
        #expect(first.hashValue == second.hashValue)
        #expect(first != otherDirection)
        #expect(first != otherControl)
        let set: Set<DialTurn> = [first, second, otherDirection, otherControl]
        #expect(set.count == 3)
    }

    @Test func jsonRoundTripKeepsBothFields() throws {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        for control in [0, 3, -9, Int.max] {
            for direction in [1, -1] {
                let turn: DialTurn = try #require(DialTurn(control: control, direction: direction))
                let data: Data = try encoder.encode(turn)
                let text: String = String(decoding: data, as: UTF8.self)
                #expect(text == "{\"control\":\(control),\"direction\":\(direction)}")
                let decoded: DialTurn = try JSONDecoder().decode(DialTurn.self, from: data)
                #expect(decoded == turn)
            }
        }
        let list: [DialTurn] = [try #require(DialTurn(control: 0, direction: 1)),
                                try #require(DialTurn(control: 2, direction: -1))]
        let listData: Data = try encoder.encode(list)
        #expect(try JSONDecoder().decode([DialTurn].self, from: listData) == list)
    }

    @Test func decodingABadDirectionThrowsDataCorrupted() {
        let bad: [String] = [
            "{\"control\":3,\"direction\":2}",
            "{\"control\":3,\"direction\":0}",
            "{\"control\":3,\"direction\":-2}",
        ]
        for text in bad {
            var corrupted: Bool = false
            do {
                _ = try JSONDecoder().decode(DialTurn.self, from: Data(text.utf8))
            } catch {
                if let decoding = error as? DecodingError, case .dataCorrupted = decoding { corrupted = true }
            }
            #expect(corrupted, "\(text) did not throw dataCorrupted")
        }
        // A missing key is the decoder's own error, not a turn.
        #expect(throws: DecodingError.self) {
            _ = try JSONDecoder().decode(DialTurn.self, from: Data("{\"control\":3}".utf8))
        }
    }
}
