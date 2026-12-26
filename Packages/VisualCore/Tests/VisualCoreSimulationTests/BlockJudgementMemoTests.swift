// BlockJudgementMemoTests — feature R03-G20-02 T-R03G2002-003 (agent A) (FR-R03G2002-013, SC-R03G2002-009; research
// S1; contract specs/r03-g20-02-deterministic-solver-proof-and-repl/contracts/solver.md §VisualCoreSimulation,
// §Behaviour, §Tests "memo alone"; model lift.py). The shared whole-block memo alone, against the synthetic judge of
// data-model.md (only whole blocks are judged: 0 when a decided block is all 0, else 1 when two neighbouring decided
// blocks are equal, else nil), each memo with its own judge closure that counts its calls. Written before the code
// it proves.
// - An equal kept key at a depth reuses the judgement (`runs` unchanged); a changed key judges the whole prefix and
//   replaces that depth; every prefix of length 0 … 9 over 3 blocks of 3, partial blocks included, gives the plain
//   judge's value.
// - A full vector (depth = blocks) is judged on every call and never kept.
// - `keptCount` is at most min(blocks, 64), and at most one judgement per depth, after every call.
// - `blocks` 0 judges every call; `blocks` −3 reads 0; `blockSize` 0 and −1 judge every call and keep nothing;
//   `blocks` 1,000 keeps at most 64 depths (degrade, never trap).
// - `init` gives `runs` 0 and `keptCount` 0; two memos fed the same history are `==` and differ after one more miss.
// Literal prefixes over 3 blocks of 3; plain loops; no seed, no clock.
import Testing
import VisualCoreSimulation

/// The synthetic judge of the tests: only the whole blocks of `prefix` (blocks of `blockSize` entries) are judged.
/// Returns 0 when a decided block is all 0, else 1 when two neighbouring decided blocks are equal, else nil.
/// `blockSize` ≥ 1. Cost O(prefix). Deterministic.
private func syntheticJudgement(_ prefix: [Int], blockSize: Int) -> Int? {
    let decided: Int = prefix.count / blockSize
    var blocks: [[Int]] = []
    for b in 0..<decided {
        blocks.append(Array(prefix[(b * blockSize)..<((b + 1) * blockSize)]))
    }
    for block in blocks {
        var sum: Int = 0
        for value in block { sum += value }
        if sum == 0 { return 0 }
    }
    if blocks.count >= 2 {
        for b in 0..<(blocks.count - 1) where blocks[b] == blocks[b + 1] { return 1 }
    }
    return nil
}

/// The literal full vectors of 3 blocks of 3 whose every prefix is fed to the memo.
private let fullVectors: [[Int]] = [
    [0, 0, 0, 1, 1, 1, 0, 1, 0],
    [1, 0, 0, 0, 1, 0, 0, 0, 1],
    [1, 1, 1, 1, 1, 1, 0, 0, 1],
    [0, 0, 1, 1, 1, 1, 0, 1, 0],
    [1, 0, 1, 0, 1, 1, 1, 0, 1],
    [0, 1, 0, 0, 1, 0, 0, 0, 0],
]

@Suite("BlockJudgementMemo")
struct BlockJudgementMemoTests {
    @Test("init keeps nothing and has no run; sizes are read back")
    func initialState() {
        let memo: BlockJudgementMemo = BlockJudgementMemo(blockSize: 3, blocks: 3)
        #expect(memo.runs == 0)
        #expect(memo.keptCount == 0)
        #expect(memo.blockSize == 3)
        #expect(memo.blocks == 3)
    }

    @Test("an equal kept key reuses the judgement; a changed key judges and replaces that depth")
    func reuseAndReplace() {
        var memo: BlockJudgementMemo = BlockJudgementMemo(blockSize: 3, blocks: 3)
        var calls: Int = 0
        let judge: (_ prefix: [Int]) -> Int? = { (prefix: [Int]) -> Int? in
            calls += 1
            return syntheticJudgement(prefix, blockSize: 3)
        }
        // Depth 0: the key is empty for lengths 0 … 2.
        #expect(memo.judge([], using: judge) == nil)
        #expect(memo.runs == 1 && calls == 1 && memo.keptCount == 1)
        #expect(memo.judge([1], using: judge) == nil)
        #expect(memo.judge([1, 0], using: judge) == nil)
        #expect(memo.runs == 1 && calls == 1)
        // Depth 1: key [1, 1, 1].
        #expect(memo.judge([1, 1, 1], using: judge) == nil)
        #expect(memo.runs == 2 && calls == 2 && memo.keptCount == 2)
        #expect(memo.judge([1, 1, 1, 0], using: judge) == nil)
        #expect(memo.judge([1, 1, 1, 0, 1], using: judge) == nil)
        #expect(memo.runs == 2 && calls == 2)
        // Depth 1, changed key [0, 0, 0]: judged (0) and replaced.
        #expect(memo.judge([0, 0, 0, 1], using: judge) == 0)
        #expect(memo.runs == 3 && calls == 3 && memo.keptCount == 2)
        #expect(memo.judge([0, 0, 0], using: judge) == 0)
        #expect(memo.runs == 3 && calls == 3)
        // The old key of depth 1 is gone: judged again.
        #expect(memo.judge([1, 1, 1, 1], using: judge) == nil)
        #expect(memo.runs == 4 && calls == 4)
        // Depth 2: key [1, 1, 1, 1, 1, 1] judges 1 (two equal neighbouring blocks); reused on a partial block.
        #expect(memo.judge([1, 1, 1, 1, 1, 1], using: judge) == 1)
        #expect(memo.judge([1, 1, 1, 1, 1, 1, 0, 1], using: judge) == 1)
        #expect(memo.runs == 5 && calls == 5 && memo.keptCount == 3)
    }

    @Test("every prefix of length 0 … 9, partial blocks included, gives the plain judge's value")
    func everyPrefixMatchesPlain() {
        var memo: BlockJudgementMemo = BlockJudgementMemo(blockSize: 3, blocks: 3)
        var calls: Int = 0
        let judge: (_ prefix: [Int]) -> Int? = { (prefix: [Int]) -> Int? in
            calls += 1
            return syntheticJudgement(prefix, blockSize: 3)
        }
        var fed: Int = 0
        for vector in fullVectors {
            for length in 0...vector.count {
                let prefix: [Int] = Array(vector.prefix(length))
                let before: Int = memo.runs
                let value: Int? = memo.judge(prefix, using: judge)
                fed += 1
                #expect(value == syntheticJudgement(prefix, blockSize: 3), "prefix \(prefix)")
                #expect(memo.runs == calls)
                #expect(memo.runs - before <= 1)
                #expect(memo.keptCount <= 3)
            }
        }
        // Fewer judge calls than prefixes fed: the partial blocks reuse their depth's judgement.
        #expect(memo.runs < fed)
    }

    @Test("a full vector is judged on every call and never kept")
    func fullVectorNeverKept() {
        var memo: BlockJudgementMemo = BlockJudgementMemo(blockSize: 3, blocks: 3)
        var calls: Int = 0
        let judge: (_ prefix: [Int]) -> Int? = { (prefix: [Int]) -> Int? in
            calls += 1
            return syntheticJudgement(prefix, blockSize: 3)
        }
        let full: [Int] = [1, 0, 0, 0, 1, 0, 0, 0, 1]
        for round in 1...3 {
            #expect(memo.judge(full, using: judge) == nil)
            #expect(memo.runs == round && calls == round)
            #expect(memo.keptCount == 0)
        }
        let longer: [Int] = full + [1, 1]
        #expect(memo.judge(longer, using: judge) == nil)
        #expect(memo.runs == 4 && memo.keptCount == 0)
    }

    @Test("keptCount stays at most min(blocks, 64) and one judgement per depth after every call")
    func keptCountBounded() {
        var memo: BlockJudgementMemo = BlockJudgementMemo(blockSize: 3, blocks: 3)
        var calls: Int = 0
        let judge: (_ prefix: [Int]) -> Int? = { (prefix: [Int]) -> Int? in
            calls += 1
            return syntheticJudgement(prefix, blockSize: 3)
        }
        var depthsSeen: Set<Int> = []
        for vector in fullVectors {
            for length in stride(from: vector.count, through: 0, by: -1) {
                let prefix: [Int] = Array(vector.prefix(length))
                _ = memo.judge(prefix, using: judge)
                if length / 3 < 3 { depthsSeen.insert(length / 3) }
                #expect(memo.keptCount <= min(memo.blocks, 64))
                #expect(memo.keptCount <= depthsSeen.count)
            }
        }
        #expect(memo.keptCount == 3)
        #expect(memo.runs == calls)
    }

    @Test("blocks 0 judges every call; blocks -3 reads 0 and judges every call")
    func noBlocks() {
        let givens: [Int] = [0, -3]
        for given in givens {
            var memo: BlockJudgementMemo = BlockJudgementMemo(blockSize: 3, blocks: given)
            var calls: Int = 0
            let judge: (_ prefix: [Int]) -> Int? = { (prefix: [Int]) -> Int? in
                calls += 1
                return syntheticJudgement(prefix, blockSize: 3)
            }
            #expect(memo.blocks == 0)
            let prefixes: [[Int]] = [[], [], [1], [1, 1, 1], [1, 1, 1]]
            var expectedRuns: Int = 0
            for prefix in prefixes {
                #expect(memo.judge(prefix, using: judge) == syntheticJudgement(prefix, blockSize: 3))
                expectedRuns += 1
                #expect(memo.runs == expectedRuns && calls == expectedRuns)
                #expect(memo.keptCount == 0)
            }
        }
    }

    @Test("blockSize 0 and -1 judge every call and keep nothing")
    func noBlockSize() {
        let sizes: [Int] = [0, -1]
        for size in sizes {
            var memo: BlockJudgementMemo = BlockJudgementMemo(blockSize: size, blocks: 3)
            var calls: Int = 0
            let judge: (_ prefix: [Int]) -> Int? = { (prefix: [Int]) -> Int? in
                calls += 1
                return prefix.count == 2 ? 7 : nil
            }
            #expect(memo.blockSize == size)
            #expect(memo.blocks == 3)
            let prefixes: [[Int]] = [[], [], [1, 0], [1, 0], [1, 0, 1]]
            var expectedRuns: Int = 0
            for prefix in prefixes {
                #expect(memo.judge(prefix, using: judge) == (prefix.count == 2 ? 7 : nil))
                expectedRuns += 1
                #expect(memo.runs == expectedRuns && calls == expectedRuns)
                #expect(memo.keptCount == 0)
            }
        }
    }

    @Test("blocks 1,000 keeps at most 64 depths and judges the deeper prefixes every call")
    func manyBlocksDegrade() {
        var memo: BlockJudgementMemo = BlockJudgementMemo(blockSize: 1, blocks: 1_000)
        var calls: Int = 0
        let judge: (_ prefix: [Int]) -> Int? = { (prefix: [Int]) -> Int? in
            calls += 1
            return syntheticJudgement(prefix, blockSize: 1)
        }
        #expect(memo.blocks == 1_000)
        var ones: [Int] = []
        for _ in 0..<100 { ones.append(1) }
        // First pass, lengths 0 … 100: every prefix is a miss; depths 0 … 63 are kept.
        for length in 0...100 {
            let prefix: [Int] = Array(ones.prefix(length))
            #expect(memo.judge(prefix, using: judge) == syntheticJudgement(prefix, blockSize: 1))
            #expect(memo.keptCount <= 64)
        }
        #expect(memo.runs == 101 && calls == 101)
        #expect(memo.keptCount == 64)
        // Second pass: lengths 0 … 63 reuse; lengths 64 … 100 (37 prefixes) are judged again.
        for length in 0...100 {
            let prefix: [Int] = Array(ones.prefix(length))
            #expect(memo.judge(prefix, using: judge) == syntheticJudgement(prefix, blockSize: 1))
        }
        #expect(memo.runs == 138 && calls == 138)
        #expect(memo.keptCount == 64)
    }

    @Test("two memos fed the same history are equal and differ after one more miss")
    func equality() {
        var first: BlockJudgementMemo = BlockJudgementMemo(blockSize: 3, blocks: 3)
        var second: BlockJudgementMemo = BlockJudgementMemo(blockSize: 3, blocks: 3)
        var firstCalls: Int = 0
        var secondCalls: Int = 0
        let firstJudge: (_ prefix: [Int]) -> Int? = { (prefix: [Int]) -> Int? in
            firstCalls += 1
            return syntheticJudgement(prefix, blockSize: 3)
        }
        let secondJudge: (_ prefix: [Int]) -> Int? = { (prefix: [Int]) -> Int? in
            secondCalls += 1
            return syntheticJudgement(prefix, blockSize: 3)
        }
        #expect(first == second)
        let history: [[Int]] = [[], [0, 1], [0, 1, 1], [0, 1, 1, 1, 1], [0, 1, 1, 1, 1, 0],
                                [0, 1, 1, 1, 1, 0, 0, 1, 0], [1, 0, 0]]
        for prefix in history {
            _ = first.judge(prefix, using: firstJudge)
            _ = second.judge(prefix, using: secondJudge)
            #expect(first == second)
        }
        #expect(firstCalls == secondCalls)
        #expect(first != BlockJudgementMemo(blockSize: 3, blocks: 3))
        // One more miss on the first memo only (a changed depth-1 key).
        _ = first.judge([1, 0, 0, 1, 1, 0], using: firstJudge)
        #expect(first.runs == second.runs + 1)
        #expect(first != second)
        // A hit on the second memo changes nothing.
        let before: BlockJudgementMemo = second
        _ = second.judge([1, 0, 0, 1], using: secondJudge)
        #expect(second == before)
    }
}
