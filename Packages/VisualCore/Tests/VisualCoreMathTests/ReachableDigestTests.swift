// ReachableDigestTests — feature R03-G07-01 T-R03G0701-022: the shared bounded breadth-first digest walk against
// a literal copy of the loop the round-three kernels wrote by hand, its visiting order, the limit edge and a pin.

import Testing
@testable import VisualCoreMath

struct ReachableDigestTests {
    /// The hand-written loop of Gradient Locksmith and Color Alchemy Spires before the lift, copied literally.
    static func handWritten(start: Int, limit: Int, line: (Int) -> String, successors: (Int) -> [Int]) -> String? {
        var seen: Set<Int> = [start]
        var queue: [Int] = [start]
        var head: Int = 0
        var text: String = ""
        while head < queue.count {
            let board: Int = queue[head]
            head += 1
            text += line(board)
            for next in successors(board) {
                guard !seen.contains(next) else { continue }
                seen.insert(next)
                if seen.count > limit { return nil }
                queue.append(next)
            }
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// A ring of `count` boards with steps +1 and −1, and a step of +`jump`.
    static func ring(_ count: Int, jump: Int) -> (Int) -> [Int] {
        { board in [(board + 1) % count, (board + count - 1) % count, (board + jump) % count] }
    }

    @Test func equalsTheHandWrittenLoopOnRingsAndLimits() {
        let line: (Int) -> String = { "\($0)\n" }
        for count in 1...12 {
            for jump in 0...4 {
                for limit in 0...14 {
                    let next = Self.ring(count, jump: jump)
                    let shared: String? = ReachableDigest.sha256(from: 0, limit: limit, line: line, successors: next)
                    let copy: String? = limit >= 1
                        ? Self.handWritten(start: 0, limit: limit, line: line, successors: next) : nil
                    #expect(shared == copy, "ring \(count) jump \(jump) limit \(limit)")
                    #expect((shared == nil) == (limit < count), "ring \(count) limit \(limit)")
                }
            }
        }
    }

    @Test func visitsBreadthFirstInSuccessorOrderOnce() {
        var visited: [Int] = []
        let digest: String? = ReachableDigest.sha256(from: 0, limit: 10, line: { board in
            visited.append(board)
            return "\(board)\n"
        }, successors: { board in board < 3 ? [board * 2 + 1, board * 2 + 2, 0] : [] })
        #expect(visited == [0, 1, 2, 3, 4, 5, 6])
        #expect(digest == StableHash.sha256Hex(Array("0\n1\n2\n3\n4\n5\n6\n".utf8)))
    }

    @Test func limitCountsTheStartAndAnEmptyWalkHashesTheStartLine() {
        #expect(ReachableDigest.sha256(from: 7, limit: 1, line: { "\($0)\n" }, successors: { _ in [] })
            == StableHash.sha256Hex(Array("7\n".utf8)))
        #expect(ReachableDigest.sha256(from: 7, limit: 1, line: { "\($0)\n" }, successors: { _ in [8] }) == nil)
        #expect(ReachableDigest.sha256(from: 7, limit: 2, line: { "\($0)\n" }, successors: { _ in [8] }) != nil)
        #expect(ReachableDigest.sha256(from: 7, limit: 0, line: { "\($0)\n" }, successors: { _ in [] }) == nil)
    }

    @Test func pinnedValueOfASmallRing() {
        let digest: String? = ReachableDigest.sha256(from: 0, limit: 8, line: { "b\($0)\n" },
                                                     successors: Self.ring(5, jump: 2))
        // The boards in order 0, 1, 4, 2, 3.
        #expect(digest == StableHash.sha256Hex(Array("b0\nb1\nb4\nb2\nb3\n".utf8)))
    }
}
