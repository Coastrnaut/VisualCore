// PuzzleSave.swift — the saved state of a round-three level puzzle, schema 2 (feature R03-G04-08,
// T-R03G0408-030, convergence; lifted from Prism Symphony's R03-G03-08 save, which Harmonic Archipelago would
// otherwise copy line for line).
//
// Form (one JSON object, sorted keys, no whitespace, at most `PuzzleGame.maxSaveBytes` bytes checked on the raw
// bytes; 65,536 unless the game declares more, feature R03-G07-08 T-R03G0708-004, research D1 L1):
//   {"kept":[…],"level":"<id>","play":{…},"progress":{…},"settings":{"clues":…,"tutorial":…}}
// `play` is the game's own object (`PuzzleGame.playKeys`, written by `playObject`, read by `state(from:level:)`);
// it always holds the boolean `aided`. `kept` is sorted by level id (`PuzzleSaveParts.keptList`). There is no
// clock, identifier, locale or device field.
//
// Strict decode order (research D4 of R03-G03-08 and R03-G04-08): size and object with exactly the five keys →
// `tooLarge` / `damaged`; `level` not a string → `damaged`, not in the catalog → `unknownLevel(id)`; the progress
// value (`PuzzleSaveParts.progressValue`) → `damaged`; the level not open under it → `lockedLevel(id)`; the play
// object with exactly the game's keys and a boolean `aided` → else `damaged`, then the game's reader (its own
// `damaged`, `invalidPlay` and `statusMismatch`); the kept entries → `damaged`; the settings → `damaged` or
// `badSettings`; the kept screening (`PuzzleSaveParts.screenKept`: order, validity, replay) → `badSolution(id)`.
// The reconciling decode drops and counts the kept solutions a strict decode would refuse with `badSolution`, then
// replays the survivors through the game's `reconcile`.
//
// Migration 1 → 2: a schema 1 payload is the game's progress value alone; it opens the progress's `last` level (or
// level 1) at its start, not aided, with the standard settings and no kept solutions.
import Foundation
import VisualCorePersistence
import VisualCoreSimulation

/// What a round-three level puzzle supplies so that ``PuzzleSave`` can write, read and migrate its saved state: its
/// codes, progress rules, actions, levels, catalog, play and play state, and how its play object is written and read.
///
/// Every member is pure and deterministic. Conforming types are caseless enums.
public protocol PuzzleGame: SendableMetatype {
    /// The code prefix of the game's refusals ("r03-g04" gives "r03-g04.save.damaged").
    associatedtype Codes: PuzzleCodePrefix
    /// The level progression rules of the game's progress value.
    associatedtype Rules: LevelProgressRules
    /// One normalized play action, as kept in a solution.
    associatedtype Action: TraceableAction
    /// One catalog level.
    associatedtype Level: Sendable
    /// The bundled catalog of levels.
    associatedtype Catalog: Sendable
    /// A play of one level (its rules, current state and history).
    associatedtype Play: Sendable
    /// The saved part of a play (settings, moves spent, last tick, status and the level fingerprint).
    associatedtype State: Sendable, Equatable

    /// The keys of the play object, exactly; they include "aided".
    static var playKeys: Set<String> { get }

    /// The largest accepted save payload in bytes, checked on the raw bytes before parsing. The default is 65,536; a
    /// game whose largest honest save is larger declares its own bound (Bessel Fountain: 131,072). Cost: O(1).
    static var maxSaveBytes: Int { get }

    /// The bundled catalog, loaded and checked once per process.
    /// - Throws: the catalog's own error when the bundle is damaged.
    static func loadCatalog() throws -> Catalog

    /// The level of `catalog` whose id is `id`, or nil. Cost: O(levels).
    static func level(_ id: String, in catalog: Catalog) -> Level?

    /// The play object of `state` with the aided flag (exactly ``playKeys``). Cost: O(state size).
    static func playObject(_ state: State, aided: Bool) -> [String: Any]

    /// The state stored in `object` (whose keys are exactly ``playKeys`` and whose "aided" is a boolean), rebuilt
    /// and checked against `level`.
    /// - Throws: `damaged` for a mistyped value, `invalidPlay` for a value out of range or an unknown status text,
    ///   `statusMismatch` for a status a commit at those values would not give.
    static func state(from object: [String: Any], level: Level) throws(PuzzleSaveRefusal<Codes>) -> State

    /// A fresh play of `level` at its start. Cost: O(level size).
    static func freshPlay(_ level: Level) -> Play

    /// A play of `level` continuing at `state` (no history), or nil when `state` is not a valid play of it.
    static func restoredPlay(_ level: Level, _ state: State) -> Play?

    /// The current state of `play`. Cost: O(1).
    static func state(of play: Play) -> State

    /// The level `play` plays. Cost: O(1).
    static func level(of play: Play) -> Level

    /// Whether `solution` replays on a fresh play of `level` to a solve with its stated moves.
    static func verifies(_ solution: KeptSolution<Action>, level: Level) -> Bool

    /// `kept` with every solution that does not verify against `catalog` removed, and the count removed.
    static func reconcile(_ kept: [KeptSolution<Action>], catalog: Catalog)
        -> (kept: [KeptSolution<Action>], dropped: Int)
}

extension PuzzleGame {
    /// The default save limit: 65,536 bytes, the limit of every game that declares none. Cost: O(1).
    public static var maxSaveBytes: Int { 65_536 }
}

/// The saved state of a round-three level puzzle, payload schema 2: the open level, its play with the aided flag,
/// the progress, the kept solutions and the guide settings (see the file header for the exact form and the order of
/// the checks).
///
/// Cost: O(save size) to encode or decode, plus one replay of at most 64 actions per kept solution when decoding.
/// Deterministic and identical on every platform.
public struct PuzzleSave<Game: PuzzleGame>: Sendable, Equatable {
    /// The payload schema: 2 (schema 1 is the game's progress value alone).
    public static var schema: Int { 2 }
    /// The largest accepted payload in bytes, checked on the raw bytes before parsing: the game's
    /// ``PuzzleGame/maxSaveBytes`` (65,536 unless the game declares more). Cost: O(1).
    public static var maxBytes: Int { Game.maxSaveBytes }
    /// The keys of the save object, exactly.
    public static var keys: Set<String> { ["kept", "level", "play", "progress", "settings"] }

    /// The open level id.
    public let level: String
    /// The current play of the open level.
    public let play: Game.State
    /// Whether the current play is aided (saved as `play.aided`).
    public let aided: Bool
    /// The progress value.
    public let progress: LevelProgress<Game.Rules>
    /// The kept solutions, sorted by level id.
    public let kept: [KeptSolution<Game.Action>]
    /// The tutorial and clue settings.
    public let settings: GuideSettings

    /// A save of the given values; `kept` is sorted by level id. Values are not checked here (``decode(_:catalog:)``
    /// checks a stored form). Cost: O(k log k) for k kept solutions.
    public init(level: String, play: Game.State, aided: Bool, progress: LevelProgress<Game.Rules>,
                kept: [KeptSolution<Game.Action>], settings: GuideSettings) {
        self.level = level
        self.play = play
        self.aided = aided
        self.progress = progress
        self.kept = kept.sorted { (lhs: KeptSolution<Game.Action>, rhs: KeptSolution<Game.Action>) -> Bool in
            lhs.level < rhs.level
        }
        self.settings = settings
    }

    // MARK: Encoding

    /// The canonical bytes: the save object serialised with sorted keys and no whitespace. Cost: O(save size).
    public func encoded() -> Data {
        StrictJSON.canonical(jsonObject())
    }

    /// The save as a JSON object of plain values (the shape ``encoded()`` serialises and a migration step returns).
    /// Cost: O(save size).
    public func jsonObject() -> [String: Any] {
        ["kept": PuzzleSaveParts.keptList(kept), "level": level, "play": Game.playObject(play, aided: aided),
         "progress": PuzzleSaveParts.progressObject(progress), "settings": settings.jsonObject]
    }

    // MARK: Decoding

    /// Decodes and checks a stored save strictly: a kept solution failing its checks refuses the whole save.
    ///
    /// Cost: O(save size) plus one catalog lookup per level id, one play check and one replay per kept solution.
    /// - Throws: `PuzzleSaveRefusal<Game.Codes>` in the order of the file header.
    public static func decode(_ data: Data, catalog: Game.Catalog)
        throws(PuzzleSaveRefusal<Game.Codes>) -> PuzzleSave<Game> {
        try parse(data, catalog: catalog, strict: true).save
    }

    /// Decodes and checks a stored save like ``decode(_:catalog:)``, except that kept solutions failing their checks
    /// are dropped and counted and the survivors are replayed through the game's `reconcile`.
    ///
    /// Cost: as ``decode(_:catalog:)``.
    /// - Returns: the save and the number of kept solutions dropped.
    /// - Throws: `PuzzleSaveRefusal<Game.Codes>` for every refusal but `badSolution`.
    public static func decodeReconciling(_ data: Data, catalog: Game.Catalog)
        throws(PuzzleSaveRefusal<Game.Codes>) -> (save: PuzzleSave<Game>, dropped: Int) {
        try parse(data, catalog: catalog, strict: false)
    }

    /// The shared decode of both modes. Cost: as ``decode(_:catalog:)``.
    static func parse(_ data: Data, catalog: Game.Catalog, strict: Bool)
        throws(PuzzleSaveRefusal<Game.Codes>) -> (save: PuzzleSave<Game>, dropped: Int) {
        let object: [String: Any] = try PuzzleSaveParts.object(data, maxBytes: maxBytes, keys: keys,
                                                               codes: Game.Codes.self)
        guard let id = object["level"] as? String else { throw .damaged }
        guard let level = Game.level(id, in: catalog) else { throw .unknownLevel(id) }
        let progress: LevelProgress<Game.Rules> = try PuzzleSaveParts.progressValue(object["progress"],
                                                                                    codes: Game.Codes.self)
        if case .failure = progress.open(id) { throw .lockedLevel(id) }
        guard let playObject = StrictJSON.object(object["play"], keys: Game.playKeys),
              let aided = StrictJSON.boolean(playObject["aided"]) else {
            throw .damaged
        }
        let state: Game.State = try Game.state(from: playObject, level: level)
        let entries: [KeptSolution<Game.Action>] = try PuzzleSaveParts.keptEntries(object["kept"],
                                                                                   codes: Game.Codes.self)
        let settings: GuideSettings = try PuzzleSaveParts.settings(object["settings"], codes: Game.Codes.self)
        let screened: (kept: [KeptSolution<Game.Action>], dropped: Int) = try PuzzleSaveParts.screenKept(
            entries, strict: strict, codes: Game.Codes.self,
            isValid: { (solution: KeptSolution<Game.Action>) -> Bool in
                PuzzleSaveParts.keptIsValid(solution, progress: progress, known: { (levelID: String) -> Bool in
                    Game.level(levelID, in: catalog) != nil
                })
            },
            verifies: { (solution: KeptSolution<Game.Action>) -> Bool in
                guard let level = Game.level(solution.level, in: catalog) else { return false }
                return Game.verifies(solution, level: level)
            },
            reconcile: { (list: [KeptSolution<Game.Action>]) -> (kept: [KeptSolution<Game.Action>], dropped: Int) in
                Game.reconcile(list, catalog: catalog)
            })
        let save: PuzzleSave<Game> = PuzzleSave<Game>(level: id, play: state, aided: aided, progress: progress,
                                                      kept: screened.kept, settings: settings)
        return (save: save, dropped: screened.dropped)
    }

    // MARK: Migration

    /// The migration chain of the save: current version ``schema`` (2) with the one step 1 → 2,
    /// ``migrateOneToTwo(_:)``; a newer schema is refused by the shared chain. Cost: O(1).
    public static var migrations: MigrationChain {
        MigrationChain(currentVersion: schema,
                       steps: [1: { (payload: [String: Any]) throws -> [String: Any] in
                                   try migrateOneToTwo(payload)
                               }])
    }

    /// Migration step 1 → 2: the schema 1 progress object becomes a schema 2 save with that progress unchanged, the
    /// level `last` (or level 1) at its start, not aided, the standard settings and no kept solutions.
    ///
    /// Cost: one progress decode and one catalog lookup. Deterministic.
    /// - Throws: `damaged` for an object that is not JSON, the progress's `LevelProgressError`, the catalog's own
    ///   error, or `unknownLevel` when the level is not in the catalog.
    public static func migrateOneToTwo(_ object: [String: Any]) throws -> [String: Any] {
        guard JSONSerialization.isValidJSONObject(object) else { throw PuzzleSaveRefusal<Game.Codes>.damaged }
        let progress: LevelProgress<Game.Rules> = try LevelProgress<Game.Rules>.decode(StrictJSON.canonical(object))
        let catalog: Game.Catalog = try Game.loadCatalog()
        let id: String = progress.last ?? LevelProgress<Game.Rules>.id(of: 1)
        guard let level = Game.level(id, in: catalog) else { throw PuzzleSaveRefusal<Game.Codes>.unknownLevel(id) }
        let save: PuzzleSave<Game> = PuzzleSave<Game>(level: id, play: Game.state(of: Game.freshPlay(level)),
                                                      aided: false, progress: progress, kept: [],
                                                      settings: GuideSettings.standard)
        return save.jsonObject()
    }
}
