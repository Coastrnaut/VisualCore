// PuzzleSaveLimitTests — feature R03-G07-08 T-R03G0708-003 (agent B) (FR-R03G0708-011, 012; research D1 L1, D8).
// The per-game save limit of the shared schema 2 save (`PuzzleGame.maxSaveBytes`, default 65,536; `PuzzleSave.maxBytes`
// returns it and checks it on the raw bytes before parsing), over two tiny test-only games declared here:
// `UndeclaredLimitGame` (code prefix "tt-lim-a") declares no limit, `DeclaredLimitGame` (code prefix "tt-lim-b")
// declares 131,072. Both share one level "lm-001" and a play object with a free text `note`, so a well-formed save can
// be padded legitimately to about 70,000 bytes (the test games' own play field; no other game's form is touched).
// - The undeclared game: maxBytes 65,536; 65,537 raw bytes (not JSON) are `tooLarge` ("tt-lim-a.save.tooLarge").
// - The declaring game: maxBytes 131,072; the padded save decodes (both modes); 131,073 raw bytes are `tooLarge`
//   ("tt-lim-b.save.tooLarge"), 131,072 raw bytes are not.
// - The same padded bytes under the undeclared game are `tooLarge` (the default is unchanged).
// Every refusal is checked with both `decode` and `decodeReconciling`. Explicit types, plain loops; no clock, no
// random source. The game types are private to this file.
import Foundation
import Testing
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

// MARK: - The test-only games

/// The prefix of the game that declares no limit.
private enum UndeclaredLimitCodes: PuzzleCodePrefix {
    static var codePrefix: String { "tt-lim-a" }
}

/// The prefix of the game that declares 131,072 bytes.
private enum DeclaredLimitCodes: PuzzleCodePrefix {
    static var codePrefix: String { "tt-lim-b" }
}

/// The rules of the limit test progression: "lm-001" and "lm-002", one band of 2.
private enum LimitRules: LevelProgressRules {
    static var idPrefix: String { "lm-" }
    static var levelCount: Int { 2 }
    static var perBand: Int { 2 }
    static var bandOpening: Int { 1 }
    static var finishedStep: Int { 2 }
    static var cardIDs: [String] { [] }
    static var reasonCode: String { "test.limit-progress" }
    static var completeHeader: String { "Every limit level done" }
}

/// A limit test action: only a commit (the test games keep no solutions).
private enum LimitAction: TraceableAction {
    case commit(tick: Int)

    var traceKind: TraceKind { .commit }

    func renumbered(tick: Int) -> LimitAction {
        .commit(tick: tick)
    }
}

/// One limit test level.
private struct LimitLevel: Sendable, Equatable {
    let id: String
}

/// The limit test catalog: "lm-001" and "lm-002".
private struct LimitCatalog: Sendable, Equatable {
    let levels: [LimitLevel]

    static let standard: LimitCatalog = LimitCatalog(levels: [LimitLevel(id: "lm-001"), LimitLevel(id: "lm-002")])
}

/// The saved part of a limit test play: a counter and a free text note (the padding field).
private struct LimitState: Sendable, Equatable {
    var level: String
    var value: Int
    var note: String
}

/// A limit test play.
private struct LimitPlay: Sendable, Equatable {
    let level: LimitLevel
    var state: LimitState
}

/// The members both limit test games share; each game names its own codes and its limit (or none).
private protocol LimitTestGame: PuzzleGame
where Rules == LimitRules, Action == LimitAction, Level == LimitLevel, Catalog == LimitCatalog,
      Play == LimitPlay, State == LimitState {}

extension LimitTestGame {
    static var playKeys: Set<String> { ["aided", "note", "value"] }

    static func loadCatalog() throws -> LimitCatalog {
        LimitCatalog.standard
    }

    static func level(_ id: String, in catalog: LimitCatalog) -> LimitLevel? {
        for level in catalog.levels where level.id == id {
            return level
        }
        return nil
    }

    static func playObject(_ state: LimitState, aided: Bool) -> [String: Any] {
        ["aided": aided, "note": state.note, "value": state.value]
    }

    static func state(from object: [String: Any], level: LimitLevel)
        throws(PuzzleSaveRefusal<Codes>) -> LimitState {
        guard let value = StrictJSON.integer(object["value"]), let note = object["note"] as? String else {
            throw .damaged
        }
        guard value >= 0, value <= 99 else { throw .invalidPlay }
        return LimitState(level: level.id, value: value, note: note)
    }

    static func freshPlay(_ level: LimitLevel) -> LimitPlay {
        LimitPlay(level: level, state: LimitState(level: level.id, value: 0, note: ""))
    }

    static func restoredPlay(_ level: LimitLevel, _ state: LimitState) -> LimitPlay? {
        guard state.level == level.id else { return nil }
        return LimitPlay(level: level, state: state)
    }

    static func state(of play: LimitPlay) -> LimitState {
        play.state
    }

    static func level(of play: LimitPlay) -> LimitLevel {
        play.level
    }

    static func verifies(_ solution: KeptSolution<LimitAction>, level: LimitLevel) -> Bool {
        false
    }

    static func reconcile(_ kept: [KeptSolution<LimitAction>], catalog: LimitCatalog)
        -> (kept: [KeptSolution<LimitAction>], dropped: Int) {
        (kept: [], dropped: kept.count)
    }
}

/// The limit test game that declares no limit (the protocol default applies).
private enum UndeclaredLimitGame: LimitTestGame {
    typealias Codes = UndeclaredLimitCodes
    typealias Rules = LimitRules
    typealias Action = LimitAction
    typealias Level = LimitLevel
    typealias Catalog = LimitCatalog
    typealias Play = LimitPlay
    typealias State = LimitState
}

/// The limit test game that declares 131,072 bytes.
private enum DeclaredLimitGame: LimitTestGame {
    typealias Codes = DeclaredLimitCodes
    typealias Rules = LimitRules
    typealias Action = LimitAction
    typealias Level = LimitLevel
    typealias Catalog = LimitCatalog
    typealias Play = LimitPlay
    typealias State = LimitState

    static var maxSaveBytes: Int { 131_072 }
}

// MARK: - Tests

@Suite struct PuzzleSaveLimitTests {
    fileprivate typealias UndeclaredSave = PuzzleSave<UndeclaredLimitGame>
    fileprivate typealias DeclaredSave = PuzzleSave<DeclaredLimitGame>
    fileprivate typealias UndeclaredResult = (strict: PuzzleSaveRefusal<UndeclaredLimitCodes>?,
                                              reconciling: PuzzleSaveRefusal<UndeclaredLimitCodes>?)
    fileprivate typealias DeclaredResult = (strict: PuzzleSaveRefusal<DeclaredLimitCodes>?,
                                            reconciling: PuzzleSaveRefusal<DeclaredLimitCodes>?)

    /// The length of the padded note: the encoded save is a little above 70,000 bytes.
    static let noteLength: Int = 70_000

    /// The refusals of a strict and a reconciling decode of `data` for `game`, nil where it decodes.
    fileprivate static func refusals<G: LimitTestGame>(_ data: Data, game: G.Type)
        -> (strict: PuzzleSaveRefusal<G.Codes>?, reconciling: PuzzleSaveRefusal<G.Codes>?) {
        var strict: PuzzleSaveRefusal<G.Codes>? = nil
        do throws(PuzzleSaveRefusal<G.Codes>) {
            _ = try PuzzleSave<G>.decode(data, catalog: LimitCatalog.standard)
        } catch {
            strict = error
        }
        var reconciling: PuzzleSaveRefusal<G.Codes>? = nil
        do throws(PuzzleSaveRefusal<G.Codes>) {
            _ = try PuzzleSave<G>.decodeReconciling(data, catalog: LimitCatalog.standard)
        } catch {
            reconciling = error
        }
        return (strict: strict, reconciling: reconciling)
    }

    /// A well-formed save of `game` on "lm-001" whose play note is `noteLength` letters, nothing kept.
    fileprivate static func padded<G: LimitTestGame>(_ game: G.Type) -> PuzzleSave<G> {
        let note: String = String(repeating: "n", count: noteLength)
        let state: LimitState = LimitState(level: "lm-001", value: 4, note: note)
        return PuzzleSave<G>(level: "lm-001", play: state, aided: false, progress: LevelProgress<LimitRules>.fresh,
                             kept: [], settings: GuideSettings.standard)
    }

    // MARK: The default limit

    @Test func anUndeclaredGameKeepsTheDefaultLimit() {
        #expect(UndeclaredLimitGame.maxSaveBytes == 65_536)
        #expect(UndeclaredSave.maxBytes == 65_536)
    }

    @Test func anUndeclaredGameRefusesOneByteOverTheDefault() {
        let over: Data = Data(repeating: 0x7A, count: 65_537)
        let refused: UndeclaredResult = Self.refusals(over, game: UndeclaredLimitGame.self)
        #expect(refused.strict == .tooLarge)
        #expect(refused.reconciling == .tooLarge)
        #expect(PuzzleSaveRefusal<UndeclaredLimitCodes>.tooLarge.code == "tt-lim-a.save.tooLarge")
        let atLimit: Data = Data(repeating: 0x7A, count: 65_536)
        let parsed: UndeclaredResult = Self.refusals(atLimit, game: UndeclaredLimitGame.self)
        #expect(parsed.strict == .damaged)
        #expect(parsed.reconciling == .damaged)
    }

    // MARK: A declared limit

    @Test func aDeclaringGameRaisesItsLimit() {
        #expect(DeclaredLimitGame.maxSaveBytes == 131_072)
        #expect(DeclaredSave.maxBytes == 131_072)
    }

    @Test func aDeclaringGameDecodesAPaddedSaveAboveTheDefault() throws {
        let save: DeclaredSave = Self.padded(DeclaredLimitGame.self)
        let data: Data = save.encoded()
        #expect(data.count > 65_536)
        #expect(data.count < 131_072)
        let decoded: DeclaredSave = try DeclaredSave.decode(data, catalog: LimitCatalog.standard)
        #expect(decoded == save)
        #expect(decoded.encoded() == data)
        let reconciled: (save: DeclaredSave, dropped: Int) = try DeclaredSave.decodeReconciling(
            data, catalog: LimitCatalog.standard)
        #expect(reconciled.save == save)
        #expect(reconciled.dropped == 0)
    }

    @Test func aDeclaringGameRefusesOneByteOverItsLimit() {
        let over: Data = Data(repeating: 0x7A, count: 131_073)
        let refused: DeclaredResult = Self.refusals(over, game: DeclaredLimitGame.self)
        #expect(refused.strict == .tooLarge)
        #expect(refused.reconciling == .tooLarge)
        #expect(PuzzleSaveRefusal<DeclaredLimitCodes>.tooLarge.code == "tt-lim-b.save.tooLarge")
        let atLimit: Data = Data(repeating: 0x7A, count: 131_072)
        let parsed: DeclaredResult = Self.refusals(atLimit, game: DeclaredLimitGame.self)
        #expect(parsed.strict == .damaged)
        #expect(parsed.reconciling == .damaged)
    }

    // MARK: The default is unchanged

    @Test func theSamePaddedSaveIsTooLargeForAnUndeclaredGame() {
        let data: Data = Self.padded(UndeclaredLimitGame.self).encoded()
        #expect(data.count > 65_536)
        #expect(data == Self.padded(DeclaredLimitGame.self).encoded())
        let refused: UndeclaredResult = Self.refusals(data, game: UndeclaredLimitGame.self)
        #expect(refused.strict == .tooLarge)
        #expect(refused.reconciling == .tooLarge)
    }
}
