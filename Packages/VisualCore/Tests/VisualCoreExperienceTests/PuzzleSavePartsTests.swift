// PuzzleSavePartsTests — feature R03-G03-08 T-R03G0308-003 (agent C) (research D1; contract
// specs/r03-g03-08-persistence-privacy-and-offline-pai/contracts/persistence.md §VisualCoreExperience). The shared
// save parts of VisualCoreExperience, lifted from Ripple Clockwork's save (R03-G02-08) with its behaviour unchanged,
// over a private action type (`PartAction`) and a private code prefix (`PartCodes`, "tt-g00") so nothing here is
// Ripple's, Helix's or Prism's. Written before the code.
// - `object(_:maxBytes:keys:)`: 65,537 raw bytes are `tooLarge` before parsing (even bytes that are not JSON); 65,536
//   bytes are accepted; a non-object, an extra key and a missing key are `damaged`.
// - `keptList` / `keptEntries`: each entry is {"actions":[…],"level":…,"moves":n} with each action the object its own
//   `Codable` gives; they round-trip, also through canonical bytes; a wrong shape is `damaged`.
// - `screenKept`: strict refuses an unsorted list, a duplicate level, an entry over 64 actions and an entry that does
//   not replay with `badSolution(level)` of the first failing entry, and never calls `reconcile`; the reconciling form
//   drops and counts invalid entries and later duplicates, then adds the drops of `reconcile`.
// - `integers`: JSON integers only (1.5, true and "1" refused).
// - `actionText`: sorted-key JSON with unescaped slashes ({"commit":{"tick":5}}).
// - `settings`: `"clues": "maybe"` is `badSettings`, a wrong shape `damaged`.
// - `DigestBuilder.addKept`: count, then per solution level, moves, action count and each action text; checked
//   against a second builder written field by field (printed as `PROBE puzzle-save-parts-kept <hex>`).
// Every call of `PuzzleSaveParts` goes through the private `Parts` helpers, which pass the prefix as `codes:`.
// - R03-G16-08 T-R03G1608-003: `tickValue` / `tick`: nil is JSON null, an integer itself, both ways; a missing value,
//   a boolean, a string and a fraction (1.0 too) are `damaged`.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

/// The test prefix, declared here.
private enum PartCodes: PuzzleCodePrefix {
    static var codePrefix: String { "tt-g00" }
}

/// A test-only action: a move on a cell, a labelled move (its text may hold a slash), undo, redo, restart and commit.
private enum PartAction: TraceableAction {
    case move(cell: Int, tick: Int)
    case label(path: String, tick: Int)
    case undo(tick: Int)
    case redo(tick: Int)
    case restart(tick: Int)
    case commit(tick: Int)

    var traceKind: TraceKind {
        switch self {
        case .move, .label: .move
        case .undo: .undo
        case .redo: .redo
        case .restart: .restart
        case .commit: .commit
        }
    }

    func renumbered(tick: Int) -> PartAction {
        switch self {
        case .move(let cell, _): .move(cell: cell, tick: tick)
        case .label(let path, _): .label(path: path, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }
}

/// The only callers of `PuzzleSaveParts` in this file.
private enum Parts {
    typealias Refusal = PuzzleSaveRefusal<PartCodes>
    typealias Solution = KeptSolution<PartAction>
    typealias Screened = (kept: [Solution], dropped: Int)

    static func object(_ data: Data, maxBytes: Int, keys: Set<String>) throws(Refusal) -> [String: Any] {
        try PuzzleSaveParts.object(data, maxBytes: maxBytes, keys: keys, codes: PartCodes.self)
    }

    static func keptList(_ kept: [Solution]) -> [Any] {
        PuzzleSaveParts.keptList(kept)
    }

    static func keptEntries(_ value: Any?) throws(Refusal) -> [Solution] {
        try PuzzleSaveParts.keptEntries(value, codes: PartCodes.self)
    }

    static func screenKept(_ entries: [Solution], strict: Bool, isValid: (Solution) -> Bool,
                           verifies: (Solution) -> Bool, reconcile: ([Solution]) -> Screened)
        throws(Refusal) -> Screened {
        try PuzzleSaveParts.screenKept(entries, strict: strict, codes: PartCodes.self, isValid: isValid,
                                       verifies: verifies, reconcile: reconcile)
    }

    static func integers(_ value: Any?) -> [Int]? {
        PuzzleSaveParts.integers(value)
    }

    static func actionText(_ action: PartAction) -> String {
        PuzzleSaveParts.actionText(action)
    }

    static func tickValue(_ lastTick: Int?) -> Any {
        PuzzleSaveParts.tickValue(lastTick)
    }

    static func tick(_ value: Any?) throws(Refusal) -> Int? {
        try PuzzleSaveParts.tick(value, codes: PartCodes.self)
    }

    static func settings(_ value: Any?) throws(Refusal) -> GuideSettings {
        try PuzzleSaveParts.settings(value, codes: PartCodes.self)
    }
}

@Suite struct PuzzleSavePartsTests {
    fileprivate typealias Refusal = Parts.Refusal
    fileprivate typealias Solution = Parts.Solution
    fileprivate typealias Screened = Parts.Screened
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    // MARK: Helpers

    /// The refusal `body` throws, or nil when it returns.
    fileprivate static func refusal(_ body: () throws(Refusal) -> Void) -> Refusal? {
        do {
            try body()
            return nil
        } catch {
            return error
        }
    }

    /// The bytes of `text`.
    static func bytes(_ text: String) -> Data {
        Data(text.utf8)
    }

    /// The value `JSONSerialization` parses from `text` (fragments allowed), or nil.
    static func parsed(_ text: String) -> Any? {
        try? JSONSerialization.jsonObject(with: bytes(text), options: [.fragmentsAllowed])
    }

    /// The UTF-8 text of `data`.
    static func text(_ data: Data) -> String {
        String(decoding: data, as: UTF8.self)
    }

    /// A solution of `level` moving on `cells` (ticks 1 … n), then one commit, spending `cells.count` moves.
    fileprivate static func solution(_ level: String, cells: [Int]) -> Solution {
        var actions: [PartAction] = []
        for cell in cells {
            actions.append(.move(cell: cell, tick: actions.count + 1))
        }
        actions.append(.commit(tick: actions.count + 1))
        return Solution(level: level, actions: actions, moves: cells.count)
    }

    /// A solution of `level` with `moveCount` moves (moveCount + 1 actions).
    fileprivate static func solution(_ level: String, moves moveCount: Int) -> Solution {
        var cells: [Int] = []
        for cell in 0..<moveCount {
            cells.append(cell)
        }
        return solution(level, cells: cells)
    }

    /// The levels of `kept`, in order.
    fileprivate static func levels(_ kept: [Solution]) -> [String] {
        var ids: [String] = []
        for solution in kept {
            ids.append(solution.level)
        }
        return ids
    }

    /// The levels the screening tests treat as solved.
    static let solved: Set<String> = ["tt-001", "tt-002", "tt-003", "tt-004", "tt-005", "tt-006"]

    /// Ripple's structural check: a solved level, 1 … 64 actions, moves not negative.
    fileprivate static func isValid(_ solution: Solution) -> Bool {
        guard solved.contains(solution.level) else { return false }
        guard (1...KeptSolutions.maxActions).contains(solution.actions.count) else { return false }
        return solution.moves >= 0
    }

    /// The test replay: every solution replays except one of a level in `failing`.
    fileprivate static func verifier(failing: Set<String>) -> (Solution) -> Bool {
        { (solution: Solution) -> Bool in !failing.contains(solution.level) }
    }

    /// The strict screening of `entries` with nothing failing replay but `failing`.
    fileprivate static func strict(_ entries: [Solution], failing: Set<String> = []) -> Result<Screened, Refusal> {
        let verifies: (Solution) -> Bool = verifier(failing: failing)
        do {
            let screened: Screened = try Parts.screenKept(
                entries, strict: true, isValid: isValid, verifies: verifies,
                reconcile: { (list: [Solution]) -> Screened in KeptSolutions.reconcile(list, verifies: verifies) })
            return .success(screened)
        } catch {
            return .failure(error)
        }
    }

    /// The refusal of the strict screening of `entries`, or nil when it passes.
    fileprivate static func strictRefusal(_ entries: [Solution], failing: Set<String> = []) -> Refusal? {
        switch strict(entries, failing: failing) {
        case .success: return nil
        case .failure(let refusal): return refusal
        }
    }

    // MARK: object

    @Test func objectRefusesOneByteTooManyBeforeParsing() {
        // Not JSON at all: only a size check before parsing can call it tooLarge.
        let garbage: Data = Data(repeating: 0xFF, count: 65_537)
        #expect(Self.refusal { () throws(Refusal) -> Void in
            _ = try Parts.object(garbage, maxBytes: 65_536, keys: ["a"])
        } == .tooLarge)
        let short: Data = Data(repeating: 0xFF, count: 65_536)
        #expect(Self.refusal { () throws(Refusal) -> Void in
            _ = try Parts.object(short, maxBytes: 65_536, keys: ["a"])
        } == .damaged)
    }

    @Test func objectAcceptsTheLimitAndRefusesOneMore() throws {
        // {"pad":"x…x","z":1}: 8 + n + 8 bytes.
        let padding: Int = 65_536 - 16
        let atLimit: Data = Self.bytes("{\"pad\":\"" + String(repeating: "x", count: padding) + "\",\"z\":1}")
        #expect(atLimit.count == 65_536)
        let object: [String: Any] = try Parts.object(atLimit, maxBytes: 65_536, keys: ["pad", "z"])
        #expect(Set(object.keys) == ["pad", "z"])
        #expect((object["pad"] as? String)?.count == padding)
        #expect(StrictJSON.integer(object["z"]) == 1)
        let over: Data = Self.bytes("{\"pad\":\"" + String(repeating: "x", count: padding + 1) + "\",\"z\":1}")
        #expect(over.count == 65_537)
        #expect(Self.refusal { () throws(Refusal) -> Void in
            _ = try Parts.object(over, maxBytes: 65_536, keys: ["pad", "z"])
        } == .tooLarge)
    }

    @Test func objectRefusesShapesAsDamaged() {
        let keys: Set<String> = ["a", "b"]
        let texts: [String] = ["[1,2]", "\"a\"", "7", "{\"a\":1}", "{\"a\":1,\"b\":2,\"c\":3}", "{\"a\":1,\"c\":2}",
                               "", "{\"a\":1,"]
        for text in texts {
            let data: Data = Self.bytes(text)
            let refused: Refusal? = Self.refusal { () throws(Refusal) -> Void in
                _ = try Parts.object(data, maxBytes: 65_536, keys: keys)
            }
            #expect(refused == .damaged, "\(text)")
        }
    }

    @Test func objectGivesTheExactKeys() throws {
        let object: [String: Any] = try Parts.object(Self.bytes("{\"b\":true,\"a\":\"x/y\"}"), maxBytes: 100,
                                                     keys: ["a", "b"])
        #expect(object["a"] as? String == "x/y")
        #expect(StrictJSON.boolean(object["b"]) == true)
    }

    // MARK: kept list and entries

    @Test func keptKeysAreExact() {
        #expect(PuzzleSaveParts.keptKeys == ["actions", "level", "moves"])
    }

    @Test func keptListIsTheCanonicalForm() {
        let first: Solution = Self.solution("tt-001", cells: [2])
        let second: Solution = Solution(level: "tt-004",
                                        actions: [.label(path: "a/b", tick: 1), .commit(tick: 2)], moves: 1)
        let list: [Any] = Parts.keptList([first, second])
        #expect(list.count == 2)
        let expected: String = "[{\"actions\":[{\"move\":{\"cell\":2,\"tick\":1}},{\"commit\":{\"tick\":2}}],"
            + "\"level\":\"tt-001\",\"moves\":1},"
            + "{\"actions\":[{\"label\":{\"path\":\"a/b\",\"tick\":1}},{\"commit\":{\"tick\":2}}],"
            + "\"level\":\"tt-004\",\"moves\":1}]"
        #expect(Self.text(StrictJSON.canonical(list)) == expected)
        for entry in list {
            let object: [String: Any]? = entry as? [String: Any]
            #expect(object.map { (value: [String: Any]) -> Set<String> in Set(value.keys) } == ["actions", "level",
                                                                                              "moves"])
        }
        #expect(Parts.keptList([]).isEmpty)
    }

    @Test func keptEntriesRoundTrip() throws {
        var kept: [Solution] = []
        kept.append(Self.solution("tt-001", cells: [3, 1, 4]))
        kept.append(Solution(level: "tt-002", actions: [.label(path: "x/y", tick: 1), .move(cell: 0, tick: 2),
                                                        .commit(tick: 3)], moves: 2))
        kept.append(Self.solution("tt-003", moves: 63))
        let list: [Any] = Parts.keptList(kept)
        // Directly from the plain values.
        #expect(try Parts.keptEntries(list) == kept)
        // Through the canonical bytes, as a stored save gives them.
        let reparsed: Any? = Self.parsed(Self.text(StrictJSON.canonical(list)))
        #expect(try Parts.keptEntries(reparsed) == kept)
        #expect(try Parts.keptEntries(Self.parsed("[]")) == [])
    }

    @Test func keptEntriesRefuseShapesAsDamaged() {
        let texts: [String] = [
            "{\"a\":1}",
            "7",
            "[7]",
            "[{\"actions\":[],\"level\":\"tt-001\"}]",
            "[{\"actions\":[],\"level\":\"tt-001\",\"moves\":1,\"x\":0}]",
            "[{\"actions\":[],\"level\":1,\"moves\":1}]",
            "[{\"actions\":[],\"level\":\"tt-001\",\"moves\":1.5}]",
            "[{\"actions\":[],\"level\":\"tt-001\",\"moves\":true}]",
            "[{\"actions\":{},\"level\":\"tt-001\",\"moves\":1}]",
            "[{\"actions\":[{\"jump\":{\"tick\":1}}],\"level\":\"tt-001\",\"moves\":1}]",
            "[{\"actions\":[{\"commit\":{\"tick\":\"1\"}}],\"level\":\"tt-001\",\"moves\":0}]",
        ]
        for text in texts {
            let value: Any? = Self.parsed(text)
            let refused: Refusal? = Self.refusal { () throws(Refusal) -> Void in
                _ = try Parts.keptEntries(value)
            }
            #expect(refused == .damaged, "\(text)")
        }
        #expect(Self.refusal { () throws(Refusal) -> Void in _ = try Parts.keptEntries(nil) } == .damaged)
    }

    // MARK: screenKept

    @Test func strictPassesASortedValidList() {
        let kept: [Solution] = [Self.solution("tt-001", moves: 2), Self.solution("tt-002", moves: 63),
                                Self.solution("tt-005", moves: 0)]
        switch Self.strict(kept) {
        case .success(let screened):
            #expect(screened.kept == kept)
            #expect(screened.dropped == 0)
        case .failure(let refusal):
            Issue.record("refused: \(refusal.code)")
        }
        switch Self.strict([]) {
        case .success(let screened):
            #expect(screened.kept.isEmpty)
            #expect(screened.dropped == 0)
        case .failure(let refusal):
            Issue.record("refused: \(refusal.code)")
        }
    }

    @Test func strictRefusesUnsorted() {
        let entries: [Solution] = [Self.solution("tt-002", moves: 1), Self.solution("tt-001", moves: 1)]
        #expect(Self.strictRefusal(entries) == .badSolution("tt-001"))
    }

    @Test func strictRefusesADuplicateLevel() {
        let entries: [Solution] = [Self.solution("tt-001", moves: 1), Self.solution("tt-002", moves: 1),
                                   Self.solution("tt-002", moves: 3)]
        #expect(Self.strictRefusal(entries) == .badSolution("tt-002"))
    }

    @Test func strictRefusesOverSixtyFourActions() {
        let long: Solution = Self.solution("tt-003", moves: 64)
        #expect(long.actions.count == 65)
        #expect(Self.strictRefusal([Self.solution("tt-001", moves: 1), long]) == .badSolution("tt-003"))
        let exact: Solution = Self.solution("tt-003", moves: 63)
        #expect(exact.actions.count == 64)
        #expect(Self.strictRefusal([Self.solution("tt-001", moves: 1), exact]) == nil)
    }

    @Test func strictRefusesANonReplayingEntry() {
        let entries: [Solution] = [Self.solution("tt-001", moves: 1), Self.solution("tt-004", moves: 2)]
        #expect(Self.strictRefusal(entries, failing: ["tt-004"]) == .badSolution("tt-004"))
    }

    @Test func strictRefusesOtherInvalidEntries() {
        // An unsolved level, no action at all and negative moves fail the caller's validity check.
        let unsolved: Solution = Self.solution("tt-009", moves: 1)
        let empty: Solution = Solution(level: "tt-002", actions: [], moves: 0)
        let negative: Solution = Solution(level: "tt-003", actions: [.commit(tick: 1)], moves: -1)
        #expect(Self.strictRefusal([unsolved]) == .badSolution("tt-009"))
        #expect(Self.strictRefusal([empty]) == .badSolution("tt-002"))
        #expect(Self.strictRefusal([negative]) == .badSolution("tt-003"))
    }

    @Test func strictReportsTheFirstFailingEntry() {
        // A non-replaying entry before an unsorted one: the earlier entry is named.
        let first: [Solution] = [Self.solution("tt-001", moves: 1), Self.solution("tt-004", moves: 1),
                                 Self.solution("tt-002", moves: 1)]
        #expect(Self.strictRefusal(first, failing: ["tt-004"]) == .badSolution("tt-004"))
        // An unsorted entry before an over-long one.
        let second: [Solution] = [Self.solution("tt-002", moves: 1), Self.solution("tt-001", moves: 1),
                                  Self.solution("tt-003", moves: 64)]
        #expect(Self.strictRefusal(second) == .badSolution("tt-001"))
        // An entry that is unsorted, over-long and not replaying is named once, by its own level.
        let third: [Solution] = [Self.solution("tt-005", moves: 1), Self.solution("tt-003", moves: 64)]
        #expect(Self.strictRefusal(third, failing: ["tt-003"]) == .badSolution("tt-003"))
    }

    @Test func strictNeverReconciles() {
        var calls: Int = 0
        let entries: [Solution] = [Self.solution("tt-001", moves: 1)]
        do {
            let screened: Screened = try Parts.screenKept(
                entries, strict: true, isValid: Self.isValid,
                verifies: { (_: Solution) -> Bool in true },
                reconcile: { (list: [Solution]) -> Screened in
                    calls += 1
                    return (kept: list, dropped: 0)
                })
            #expect(screened.kept == entries)
            #expect(screened.dropped == 0)
        } catch {
            Issue.record("refused: \(error.code)")
        }
        #expect(calls == 0)
    }

    @Test func reconcilingDropsAndCounts() {
        let firstA: Solution = Self.solution("tt-001", moves: 3)
        let laterA: Solution = Self.solution("tt-001", moves: 1)
        let b: Solution = Self.solution("tt-002", moves: 2)
        let long: Solution = Self.solution("tt-003", moves: 64)
        let failing: Solution = Self.solution("tt-004", moves: 1)
        let unsolved: Solution = Self.solution("tt-009", moves: 1)
        let negative: Solution = Solution(level: "tt-005", actions: [.commit(tick: 1)], moves: -1)
        // Unsorted, a later duplicate, an over-long entry, a non-replaying entry, an unsolved level, negative moves.
        let entries: [Solution] = [b, firstA, laterA, long, failing, unsolved, negative]
        let verifies: (Solution) -> Bool = Self.verifier(failing: ["tt-004"])
        var reconcileInput: [String] = []
        do {
            let screened: Screened = try Parts.screenKept(
                entries, strict: false, isValid: Self.isValid, verifies: verifies,
                reconcile: { (list: [Solution]) -> Screened in
                    reconcileInput = Self.levels(list)
                    return KeptSolutions.reconcile(list, verifies: verifies)
                })
            // The screening keeps the valid, first-of-level entries in their order; reconcile replays and sorts.
            #expect(reconcileInput == ["tt-002", "tt-001", "tt-004"])
            #expect(screened.kept == [firstA, b])
            // long, unsolved and negative (invalid), laterA (duplicate), then failing (dropped by reconcile).
            #expect(screened.dropped == 5)
        } catch {
            Issue.record("the reconciling screening refused: \(error.code)")
        }
    }

    @Test func reconcilingKeepsACleanList() {
        let kept: [Solution] = [Self.solution("tt-001", moves: 1), Self.solution("tt-006", moves: 2)]
        let verifies: (Solution) -> Bool = Self.verifier(failing: [])
        do {
            let screened: Screened = try Parts.screenKept(
                kept, strict: false, isValid: Self.isValid, verifies: verifies,
                reconcile: { (list: [Solution]) -> Screened in KeptSolutions.reconcile(list, verifies: verifies) })
            #expect(screened.kept == kept)
            #expect(screened.dropped == 0)
        } catch {
            Issue.record("refused: \(error.code)")
        }
    }

    // MARK: integers

    @Test func integersReadJSONIntegersOnly() {
        #expect(Parts.integers(Self.parsed("[1,2,3]")) == [1, 2, 3])
        #expect(Parts.integers(Self.parsed("[-4,0,2147483647]")) == [-4, 0, 2_147_483_647])
        #expect(Parts.integers(Self.parsed("[]")) == [])
        let refused: [String] = ["[1.5]", "[true]", "[1,false]", "[\"1\"]", "[null]", "[[1]]", "{}", "1", "\"1\""]
        for text in refused {
            #expect(Parts.integers(Self.parsed(text)) == nil, "\(text)")
        }
        #expect(Parts.integers(nil) == nil)
    }

    // MARK: actionText

    @Test func actionTextIsSortedKeyJSON() {
        #expect(Parts.actionText(.commit(tick: 5)) == "{\"commit\":{\"tick\":5}}")
        #expect(Parts.actionText(.move(cell: 2, tick: 1)) == "{\"move\":{\"cell\":2,\"tick\":1}}")
        #expect(Parts.actionText(.label(path: "a/b", tick: 3)) == "{\"label\":{\"path\":\"a/b\",\"tick\":3}}")
        #expect(Parts.actionText(.undo(tick: 12)) == "{\"undo\":{\"tick\":12}}")
    }

    // MARK: settings

    @Test func settingsReadEveryValue() throws {
        let choices: [(text: String, choice: Choice)] = [(text: "system", choice: .system), (text: "on", choice: .on),
                                                         (text: "off", choice: .off)]
        for entry in choices {
            for tutorial in [false, true] {
                let text: String = "{\"clues\":\"\(entry.text)\",\"tutorial\":\(tutorial)}"
                let settings: GuideSettings = try Parts.settings(Self.parsed(text))
                #expect(settings == GuideSettings(tutorial: tutorial, clues: entry.choice), "\(text)")
            }
        }
    }

    @Test func settingsRefusals() {
        let values: [String] = ["{\"clues\":\"maybe\",\"tutorial\":true}", "{\"clues\":1,\"tutorial\":true}",
                                "{\"clues\":\"on\",\"tutorial\":1}"]
        for text in values {
            let value: Any? = Self.parsed(text)
            #expect(Self.refusal { () throws(Refusal) -> Void in _ = try Parts.settings(value) } == .badSettings,
                    "\(text)")
        }
        let shapes: [String] = ["{\"clues\":\"on\"}", "{\"clues\":\"on\",\"tutorial\":true,\"x\":1}", "[]", "7"]
        for text in shapes {
            let value: Any? = Self.parsed(text)
            #expect(Self.refusal { () throws(Refusal) -> Void in _ = try Parts.settings(value) } == .damaged,
                    "\(text)")
        }
        #expect(Self.refusal { () throws(Refusal) -> Void in _ = try Parts.settings(nil) } == .damaged)
        #expect(Refusal.badSettings.code == "tt-g00.save.badSettings")
    }

    // MARK: DigestBuilder.addKept

    @Test func addKeptWritesTheDocumentedFields() {
        let first: Solution = Self.solution("tt-001", cells: [2])
        let second: Solution = Solution(level: "tt-004", actions: [.label(path: "a/b", tick: 1),
                                                                   .move(cell: 7, tick: 2), .commit(tick: 3)],
                                        moves: 2)
        var builder: DigestBuilder = DigestBuilder(domain: "tt.kept-tail")
        builder.addKept([first, second])
        // The same fields written one by one: count, then per solution level, moves, action count, action texts.
        var expected: DigestBuilder = DigestBuilder(domain: "tt.kept-tail")
        expected.add(count: 2)
        expected.add("tt-001")
        expected.add(1)
        expected.add(count: 2)
        expected.add("{\"move\":{\"cell\":2,\"tick\":1}}")
        expected.add("{\"commit\":{\"tick\":2}}")
        expected.add("tt-004")
        expected.add(2)
        expected.add(count: 3)
        expected.add("{\"label\":{\"path\":\"a/b\",\"tick\":1}}")
        expected.add("{\"move\":{\"cell\":7,\"tick\":2}}")
        expected.add("{\"commit\":{\"tick\":3}}")
        let hex: String = builder.finish().hex
        print("PROBE puzzle-save-parts-kept \(hex)")
        #expect(hex == expected.finish().hex)
        #expect(builder.fieldCount == expected.fieldCount)
        #expect(hex.count == 64)
    }

    @Test func addKeptOfNothingIsACountOfZero() {
        var builder: DigestBuilder = DigestBuilder(domain: "tt.kept-tail")
        builder.addKept([Solution]())
        var expected: DigestBuilder = DigestBuilder(domain: "tt.kept-tail")
        expected.add(count: 0)
        #expect(builder.finish() == expected.finish())
        let bare: DigestBuilder = DigestBuilder(domain: "tt.kept-tail")
        #expect(builder.finish() != bare.finish())
    }

    @Test func addKeptUsesActionText() {
        // The tail Ripple writes by hand, with the shared action text.
        let kept: [Solution] = [Self.solution("tt-002", cells: [5, 6]), Self.solution("tt-003", moves: 0)]
        var builder: DigestBuilder = DigestBuilder(domain: "tt.kept-tail")
        builder.addKept(kept)
        var expected: DigestBuilder = DigestBuilder(domain: "tt.kept-tail")
        expected.add(count: kept.count)
        for solution in kept {
            expected.add(solution.level)
            expected.add(solution.moves)
            expected.add(count: solution.actions.count)
            for action in solution.actions {
                expected.add(Parts.actionText(action))
            }
        }
        #expect(builder.finish() == expected.finish())
    }

    // MARK: The optional last tick (T-R03G1608-003)

    @Test func anOptionalTickRoundTripsThroughJSON() throws {
        let ticks: [Int?] = [nil, 0, 7, Int.max]
        let texts: [String] = ["null", "0", "7", "9223372036854775807"]
        for index in 0..<ticks.count {
            let object: [String: Any] = ["lastTick": Parts.tickValue(ticks[index])]
            let data: Data = StrictJSON.canonical(object)
            #expect(Self.text(data) == "{\"lastTick\":" + texts[index] + "}")
            let stored: [String: Any] = try Parts.object(data, maxBytes: 100, keys: ["lastTick"])
            #expect(try Parts.tick(stored["lastTick"]) == ticks[index], "\(texts[index])")
            #expect(try Parts.tick(object["lastTick"]) == ticks[index], "\(texts[index]) without a file")
        }
        #expect(Parts.tickValue(nil) is NSNull)
    }

    @Test func everyOtherTickValueIsDamaged() {
        #expect(Self.refusal { () throws(Refusal) -> Void in _ = try Parts.tick(nil) } == .damaged, "a missing key")
        for text in ["true", "false", "\"0\"", "0.5", "1.0", "[0]", "{}"] {
            let value: Any? = Self.parsed(text)
            #expect(value != nil, "\(text) parses")
            #expect(Self.refusal { () throws(Refusal) -> Void in _ = try Parts.tick(value) } == .damaged, "\(text)")
        }
    }
}
