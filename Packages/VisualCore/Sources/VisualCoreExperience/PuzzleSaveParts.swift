// PuzzleSaveParts — feature R03-G03-08 T-R03G0308-004 (agent A) (research D1; contract
// specs/r03-g03-08-persistence-privacy-and-offline-pai/contracts/persistence.md). The game-independent parts of a
// round-three puzzle save, lifted from Ripple Clockwork's save and experience core (R03-G02-08) with identical bytes,
// digests and refusal codes, so that Ripple Clockwork, Harmonic Helix and Prism Symphony share one copy:
//
//   top object      more than `maxBytes` raw bytes → tooLarge (before any parsing); not a JSON object, or keys other
//                   than exactly the given set → damaged;
//   kept list       [{"actions":[…],"level":"…","moves":n},…]; each action is the JSON object its own `Codable` gives
//                   (sorted keys, unescaped slashes, parsed back); a list or entry of another shape, or actions that
//                   do not decode → damaged;
//   kept screening  strict: an entry out of order or repeated, failing the game's structural check or not replaying
//                   → badSolution(level), the first such entry in list order; reconciling: an entry failing the
//                   structural check or repeating an accepted level is dropped and counted, then the survivors go
//                   through the game's reconcile, whose drops are added;
//   integers        a JSON array of JSON integers (never a boolean or a fraction), else nil;
//   action text     an action's JSON with sorted keys and unescaped slashes, as the digest covers it;
//   settings        the shared guide settings form: a wrong shape → damaged, a wrong value → badSettings;
//   digest tail     the kept solutions' count, then per solution: level, moves, action count, each action's text.
//
// A refusal's game appears only in the thrown type, which Swift cannot infer from the caller's `throws` clause, so the
// throwing members take the game's code type as a `codes:` argument (for example `codes: ClockCodes.self`).
//
// Feature R03-G04-08 T-R03G0408-004 (agent A) (research D1; contract
// specs/r03-g04-08-persistence-privacy-and-offline-pai/contracts/persistence.md) adds the progress object, the progress
// value and the kept entry's structural check, lifted from Ripple Clockwork's and Prism Symphony's identical copies:
//
//   progress        the object parsed from the progress's canonical bytes; read back as an object through
//                   `StrictJSON.canonical` and `LevelProgress.decode`, damaged on any failure;
//   kept validity   the level solved in the progress and known to the game, 1 … `KeptSolutions.maxActions` actions,
//                   moves not negative.
//
// Feature R03-G16-08 T-R03G1608-005 (agent A) (lift L1; contract
// specs/r03-g16-08-persistence-privacy-and-offline-pai/contracts/lifts.md) adds the optional last tick, lifted from
// Polar Waveglass's save for Color Vaults:
//
//   last tick       `null` before the first accepted action, else a JSON integer; anything else, a missing key
//                   included → damaged.
//
// `[String: Any]` is not `Sendable`, so nothing here is stored: every member is a plain function. Integers, booleans
// and fixed strings only; no clock, no random source, no file.
import Foundation
import VisualCorePersistence
import VisualCoreSimulation

/// The shared readers and writers of a puzzle save's plain JSON parts (see the file header for each part's rule).
///
/// Cost: as noted per member. Deterministic.
public enum PuzzleSaveParts {
    /// The keys of a kept solution object, exactly: `actions`, `level` and `moves`.
    ///
    /// Cost: O(1). Deterministic.
    public static var keptKeys: Set<String> { ["actions", "level", "moves"] }

    /// The top-level save object of `data`, whose keys are exactly `keys`.
    ///
    /// More than `maxBytes` raw bytes is `tooLarge`, checked before any parsing; bytes that are not JSON, a top level
    /// that is not an object, or a key missing or extra is `damaged`.
    ///
    /// Cost: O(1) for a refused size, else O(data size). Deterministic.
    /// - Parameter codes: the game's code type, which names the refusal type.
    /// - Throws: `PuzzleSaveRefusal<G>.tooLarge` or `.damaged`.
    public static func object<G: PuzzleCodePrefix>(_ data: Data, maxBytes: Int, keys: Set<String>, codes: G.Type)
        throws(PuzzleSaveRefusal<G>) -> [String: Any] {
        let object: [String: Any]
        switch StrictJSON.parseObject(data, maxBytes: maxBytes) {
        case .success(let parsed): object = parsed
        case .failure(.tooLarge): throw .tooLarge
        case .failure(.notObject): throw .damaged
        }
        guard Set(object.keys) == keys else { throw .damaged }
        return object
    }

    /// The kept list as plain JSON: one object per solution, in the given order, with the keys `actions` (each action
    /// as the JSON object its own `Codable` gives), `level` and `moves`. An action that does not encode is left out
    /// (never the case for a synthesized `Codable`).
    ///
    /// Cost: O(total actions). Deterministic.
    public static func keptList<A: TraceableAction>(_ kept: [KeptSolution<A>]) -> [Any] {
        var list: [Any] = []
        for solution in kept {
            let entry: [String: Any] = ["actions": actionObjects(solution.actions), "level": solution.level,
                                        "moves": solution.moves]
            list.append(entry)
        }
        return list
    }

    /// The kept list's entries, shape-checked: an array whose every element is an object with exactly the keys
    /// `actions`, `level` and `moves`, a string level, an integer number of moves and actions that decode through the
    /// action's own `Codable`. Values are not checked here (``screenKept(_:strict:codes:isValid:verifies:reconcile:)``
    /// checks them).
    ///
    /// Cost: O(list size). Deterministic.
    /// - Parameter codes: the game's code type, which names the refusal type.
    /// - Throws: `PuzzleSaveRefusal<G>.damaged` for any other shape.
    public static func keptEntries<A: TraceableAction, G: PuzzleCodePrefix>(_ value: Any?, codes: G.Type)
        throws(PuzzleSaveRefusal<G>) -> [KeptSolution<A>] {
        guard let list = value as? [Any] else { throw .damaged }
        var entries: [KeptSolution<A>] = []
        for raw in list {
            guard let object = StrictJSON.object(raw, keys: keptKeys),
                  let level = object["level"] as? String, let moves = StrictJSON.integer(object["moves"]),
                  let rawActions = object["actions"] as? [Any] else {
                throw .damaged
            }
            let data: Data = StrictJSON.canonical(rawActions)
            guard !data.isEmpty, let actions = try? JSONDecoder().decode([A].self, from: data) else {
                throw .damaged
            }
            entries.append(KeptSolution<A>(level: level, actions: actions, moves: moves))
        }
        return entries
    }

    /// Screens shape-checked kept entries.
    ///
    /// Strict (`strict` true): every entry must sort after the one before it (so a repeated level fails too), pass
    /// `isValid` (the game's structural check, for example a solved catalog level with 1 … 64 actions and moves not
    /// negative) and pass `verifies` (the game's replay on a fresh play); the first entry that fails any of the three
    /// refuses the save with `badSolution(level)`. `reconcile` is not called and the count dropped is 0.
    ///
    /// Reconciling (`strict` false): an entry that fails `isValid`, or whose level an earlier accepted entry already
    /// has, is dropped and counted (order is not checked and `verifies` is not called here); the accepted entries then
    /// go through `reconcile` (the game's replaying reconcile), whose result is returned with its drops added.
    ///
    /// Cost: O(k²) for k entries plus Σ `isValid`, plus Σ `verifies` (strict) or one `reconcile` (reconciling).
    /// Deterministic when the closures are.
    /// - Parameter codes: the game's code type, which names the refusal type.
    /// - Returns: the accepted solutions in their stored order (strict) or as `reconcile` returns them, and the number
    ///   dropped.
    /// - Throws: `PuzzleSaveRefusal<G>.badSolution(level)` in strict mode only.
    public static func screenKept<A: TraceableAction, G: PuzzleCodePrefix>(
        _ entries: [KeptSolution<A>], strict: Bool, codes: G.Type, isValid: (KeptSolution<A>) -> Bool,
        verifies: (KeptSolution<A>) -> Bool,
        reconcile: ([KeptSolution<A>]) -> (kept: [KeptSolution<A>], dropped: Int))
        throws(PuzzleSaveRefusal<G>) -> (kept: [KeptSolution<A>], dropped: Int) {
        var dropped: Int = 0
        var accepted: [KeptSolution<A>] = []
        var previous: String? = nil
        for solution in entries {
            let ordered: Bool = previous.map { (last: String) -> Bool in last < solution.level } ?? true
            let valid: Bool = isValid(solution)
            if strict {
                let replays: Bool = verifies(solution)
                guard ordered, valid, replays else { throw .badSolution(solution.level) }
                accepted.append(solution)
                previous = solution.level
            } else if valid && !accepted.contains(where: { (other: KeptSolution<A>) -> Bool in
                other.level == solution.level
            }) {
                accepted.append(solution)
            } else {
                dropped += 1
            }
        }
        if !strict {
            let reconciled: (kept: [KeptSolution<A>], dropped: Int) = reconcile(accepted)
            accepted = reconciled.kept
            dropped += reconciled.dropped
        }
        return (kept: accepted, dropped: dropped)
    }

    /// A JSON array of integers, or nil when `value` is not an array or an element is not a JSON integer (a boolean,
    /// a fraction such as 1.5 or 1.0, and a string are not integers; ``StrictJSON/integer(_:)``).
    ///
    /// Cost: O(array size). Deterministic.
    public static func integers(_ value: Any?) -> [Int]? {
        guard let list = value as? [Any] else { return nil }
        var numbers: [Int] = []
        for raw in list {
            guard let number = StrictJSON.integer(raw) else { return nil }
            numbers.append(number)
        }
        return numbers
    }

    /// The JSON value of an optional last tick: the integer, or `null` for `nil`. Cost: O(1). Deterministic.
    public static func tickValue(_ lastTick: Int?) -> Any {
        guard let lastTick else { return NSNull() }
        return lastTick
    }

    /// The optional last tick of a stored play: `nil` for JSON `null`, the integer for a JSON integer.
    ///
    /// A missing key, a boolean, a string and a fraction (1.0 included) are refused. The range is not checked here
    /// (`PlayRestoreCheck.tickIsPossible(_:movesSpent:isOpen:)` checks it). Cost: O(1). Deterministic.
    /// - Parameter codes: the game's code type, which names the refusal type.
    /// - Throws: `PuzzleSaveRefusal<G>.damaged`.
    public static func tick<G: PuzzleCodePrefix>(_ value: Any?, codes: G.Type)
        throws(PuzzleSaveRefusal<G>) -> Int? {
        if value is NSNull { return nil }
        guard let tick = StrictJSON.integer(value) else { throw .damaged }
        return tick
    }

    /// One action's canonical JSON text: its own `Codable` with sorted keys and unescaped slashes, for example
    /// `{"commit":{"tick":5}}`; empty for an action that does not encode.
    ///
    /// Cost: O(action size). Deterministic and identical on every platform.
    public static func actionText<A: Encodable>(_ action: A) -> String {
        String(decoding: (try? encoder().encode(action)) ?? Data(), as: UTF8.self)
    }

    /// The settings object through the shared form (``GuideSettings/decode(jsonObject:)``): not an object, or keys
    /// other than exactly `clues` and `tutorial`, is `damaged`; a clue other than system, on or off, or a tutorial
    /// that is not a JSON boolean, is `badSettings`.
    ///
    /// Cost: O(1). Deterministic.
    /// - Parameter codes: the game's code type, which names the refusal type.
    /// - Throws: `PuzzleSaveRefusal<G>.damaged` or `.badSettings`.
    public static func settings<G: PuzzleCodePrefix>(_ value: Any?, codes: G.Type)
        throws(PuzzleSaveRefusal<G>) -> GuideSettings {
        switch GuideSettings.decode(jsonObject: value) {
        case .success(let settings): return settings
        case .failure(.shape): throw .damaged
        case .failure(.value): throw .badSettings
        }
    }

    /// The progress as a plain JSON object: the object parsed from `progress.encoded()` (its canonical bytes), or an
    /// empty object if that ever failed (never the case for an encoded progress).
    ///
    /// Lifted in feature R03-G04-08 (research D1) from Ripple Clockwork's, Harmonic Helix's and Prism Symphony's
    /// identical private copies.
    ///
    /// Cost: O(progress size). Deterministic.
    public static func progressObject<R: LevelProgressRules>(_ progress: LevelProgress<R>) -> [String: Any] {
        (try? JSONSerialization.jsonObject(with: progress.encoded(), options: [])) as? [String: Any] ?? [:]
    }

    /// The progress stored as an object: `value` must be a JSON object, which is written back as
    /// ``StrictJSON/canonical(_:)`` bytes and decoded through `LevelProgress<R>.decode`.
    ///
    /// Lifted in feature R03-G04-08 (research D1) from Ripple Clockwork's and Prism Symphony's identical private
    /// copies.
    ///
    /// Cost: O(progress size). Deterministic.
    /// - Parameter codes: the game's code type, which names the refusal type.
    /// - Throws: `PuzzleSaveRefusal<G>.damaged` when `value` is not an object, does not serialise, or does not decode.
    public static func progressValue<R: LevelProgressRules, G: PuzzleCodePrefix>(_ value: Any?, codes: G.Type)
        throws(PuzzleSaveRefusal<G>) -> LevelProgress<R> {
        guard let object = value as? [String: Any] else { throw .damaged }
        let data: Data = StrictJSON.canonical(object)
        guard !data.isEmpty, let progress = try? LevelProgress<R>.decode(data) else { throw .damaged }
        return progress
    }

    /// Whether a kept solution passes the structural checks: its level is solved in `progress` and `known` (for
    /// example a catalog level), it has 1 … ``KeptSolutions/maxActions`` actions and its moves are not negative.
    ///
    /// Lifted in feature R03-G04-08 (research D1) from Ripple Clockwork's and Prism Symphony's identical private
    /// copies.
    ///
    /// Cost: O(solved levels) plus one `known` call. Deterministic when `known` is.
    public static func keptIsValid<A: TraceableAction, R: LevelProgressRules>(
        _ solution: KeptSolution<A>, progress: LevelProgress<R>, known: (String) -> Bool) -> Bool {
        guard progress.solved.contains(solution.level), known(solution.level) else { return false }
        guard (1...KeptSolutions.maxActions).contains(solution.actions.count) else { return false }
        return solution.moves >= 0
    }

    /// The encoder of the JSON forms of actions: sorted keys, unescaped slashes.
    private static func encoder() -> JSONEncoder {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return encoder
    }

    /// The actions as the JSON objects their own `Codable` gives (each one's sorted-key JSON, parsed); an action that
    /// does not encode is left out.
    private static func actionObjects<A: Encodable>(_ actions: [A]) -> [Any] {
        var objects: [Any] = []
        for action in actions {
            guard let data = try? encoder().encode(action),
                  let object = try? JSONSerialization.jsonObject(with: data, options: []) else { continue }
            objects.append(object)
        }
        return objects
    }
}

extension DigestBuilder {
    /// Adds the kept solutions' digest tail: their count, then per solution its level, its moves, its action count
    /// and each action's ``PuzzleSaveParts/actionText(_:)``, in the given order.
    ///
    /// Cost: O(total actions). Deterministic.
    public mutating func addKept<A: TraceableAction>(_ kept: [KeptSolution<A>]) {
        add(count: kept.count)
        for solution in kept {
            add(solution.level)
            add(solution.moves)
            add(count: solution.actions.count)
            for action in solution.actions { add(PuzzleSaveParts.actionText(action)) }
        }
    }
}
