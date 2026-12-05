// PuzzleCoreParts+Presenter — R03-G04-10 (T-R03G0410-003, research R2 L4/L5/L6; tasks amendment A3). The pieces of a
// round-three puzzle presenter that Ripple Clockwork's and Prism Symphony's presenters held word for word, lifted
// with identical words and values (game types replaced by their shared parts):
//
//   outcome text    "level-solved" → "solved", "level-failed" → "failed", anything else → "not solved yet";
//   probe values    `level` → the open level id, `solved` → "true" or "false";
//   status text     "Solved. <sentence>" while solved, the sentence otherwise, "Solved" or "Playing" without one;
//   clues index     the panel's clue value: system 0, on 1, off 2;
//   refusal words   the non-play rule codes: locked (the progress' words, else "That level is locked."),
//                   no-solution, watch-end, watching, not-whole (the caller's "not possible" words);
//   input source    canvas or panel;
//   hint key        the play's fingerprint and the ladder level of a hint sentence;
//   comfort         `GuideComfort(settings:reduceMotion:reduceFlashing:system:)`, a forwarding convenience over the
//                   existing initializer with each Bool mapped to `.on`/`.off` (not a second resolution path).
//
// R03-G05-10 (T-R03G0510-004, research R2 P6, agent C) adds the presenter defaults on `PuzzleExperienceCore` that
// Ripple Clockwork's, Prism Symphony's and Harmonic Archipelago's presenters wrote as static forwarders over their
// own types, with identical results:
//   level number    `LevelProgress<Game.Rules>.number(of:)` of the open level id, 0 when it names no level
//                   (the presenters' `Self.levelNumber(core.levelID) ?? 0`); the static id ↔ number pair;
//   solved          `Game.end(of:)` is `.solved` (the presenters' `case .solved = status`, which `end(of:)` maps
//                   one to one in every game), of the play and of the shown state;
//   hint key        nil while watching or at ladder level 0, else the play's fingerprint and the ladder level (the
//                   presenters' `currentHintKey`);
//   draw tier       ``QualityTierReading``: the core's quality tier clamped to 0 … lookCount − 1 (the presenters'
//                   `drawTier`; Harmonic Helix's too). The quality tier is not a `PuzzleExperienceCore`
//                   requirement (analysis amendment A1 of R03-G05-08), so a core opts in with an empty conformance.
//
// Strings, integers and booleans only; no clock, no random source, no UIKit.
import VisualCoreSimulation

extension PuzzleCoreParts {
    /// The outcome in words: "solved" for ``solvedCode``, "failed" for ``failedCode``, "not solved yet" otherwise
    /// (nil included).
    ///
    /// Cost: O(code length). Deterministic.
    public static func outcomeText(_ outcome: ExperienceOutcome?) -> String {
        switch outcome?.code {
        case solvedCode?: "solved"
        case failedCode?: "failed"
        default: "not solved yet"
        }
    }

    /// The core's state for tests: `level` → `levelID`, `solved` → "true" when `solved`, else "false".
    ///
    /// Cost: O(1). Deterministic.
    public static func probeValues(levelID: String, solved: Bool) -> [String: String] {
        ["level": levelID, "solved": solved ? "true" : "false"]
    }

    /// The status line: "Solved. <sentence>" while solved, the sentence otherwise; "Solved" or "Playing" when the
    /// sentence is nil or empty.
    ///
    /// Cost: O(sentence length). Deterministic.
    public static func statusText(sentence: String?, solved: Bool) -> String {
        guard let sentence, !sentence.isEmpty else { return solved ? "Solved" : "Playing" }
        return solved ? "Solved. " + sentence : sentence
    }

    /// The panel's clue value of `choice`: 1 on, 2 off, 0 system (the values `settings.clues` takes).
    ///
    /// Cost: O(1). Deterministic.
    public static func cluesIndex(_ choice: AccessibilityChoice) -> Int {
        switch choice {
        case .on: 1
        case .off: 2
        default: 0
        }
    }

    /// The words of a non-play rule refusal `code` under `codes`' prefix: locked → `lockedText()` (asked only then)
    /// or "That level is locked."; no-solution → "There is no kept solution to watch."; watch-end → "The kept solution
    /// has no more steps."; watching → "Stop watching first."; not-whole → `notPossible`. Nil for any other code (a
    /// play rule's refusal, which the game words itself).
    ///
    /// Cost: O(code length). Deterministic.
    public static func refusalText<Codes: PuzzleCodePrefix>(code: String, codes: Codes.Type, notPossible: String,
                                                            lockedText: () -> String?) -> String? {
        typealias Rule = PuzzleRuleCode<Codes>
        switch code {
        case Rule.locked: return lockedText() ?? "That level is locked."
        case Rule.noSolution: return "There is no kept solution to watch."
        case Rule.watchEnd: return "The kept solution has no more steps."
        case Rule.watching: return "Stop watching first."
        case Rule.notWhole: return notPossible
        default: return nil
        }
    }
}

/// Where an interaction output of a puzzle presenter came from.
///
/// Cost: O(1). Deterministic.
public enum PuzzleInputSource: Sendable, Equatable {
    /// A canvas touch (the presenter's interaction).
    case canvas
    /// The panel's input view (keys, VoiceOver, Switch Control).
    case panel
}

/// The play and ladder level a hint sentence belongs to.
///
/// Cost: O(fingerprint length) per comparison. Deterministic.
public struct PuzzleHintKey: Sendable, Hashable {
    /// The fingerprint of the play.
    public let fingerprint: String
    /// The ladder level, 1 … 3.
    public let level: Int

    /// The key of the play with `fingerprint` at ladder level `level`.
    ///
    /// Cost: O(1). Deterministic.
    public init(fingerprint: String, level: Int) {
        self.fingerprint = fingerprint
        self.level = level
    }
}

extension GuideComfort {
    /// The comfort of `settings` under a presenter's Reduce Motion and Reduce Flashing switches and `system`: the
    /// existing ``init(settings:shellReduceFlashing:shellReduceMotion:system:)`` with each switch as `.on` or `.off`.
    ///
    /// Cost: O(1). Deterministic.
    public init(settings: GuideSettings, reduceMotion: Bool, reduceFlashing: Bool, system: GuideSystemFlags) {
        self.init(settings: settings, shellReduceFlashing: reduceFlashing ? .on : .off,
                  shellReduceMotion: reduceMotion ? .on : .off, system: system)
    }
}

// MARK: - Presenter defaults on a puzzle core (R03-G05-10, research R2 P6)

extension PuzzleExperienceCore {
    /// The level number of catalog id `id` (`LevelProgress<Game.Rules>.number(of:)`: the prefix and three digits
    /// naming a level 1 … `Game.Rules.levelCount`), or nil.
    ///
    /// Cost: O(id length). Deterministic.
    public static func levelNumber(of id: String) -> Int? {
        LevelProgress<Game.Rules>.number(of: id)
    }

    /// The catalog id of level `number` (`LevelProgress<Game.Rules>.id(of:)`: the prefix and three digits).
    ///
    /// Cost: O(1). Deterministic.
    public static func levelID(of number: Int) -> String {
        LevelProgress<Game.Rules>.id(of: number)
    }

    /// The number of the open level (``levelNumber(of:)`` of `levelID`), 0 when the id names no level.
    ///
    /// Cost: O(id length). Deterministic.
    public var levelNumber: Int {
        Self.levelNumber(of: levelID) ?? 0
    }

    /// Whether play state `state` is solved: `Game.end(of: state)` is `.solved` (the presenters' celebration reads a
    /// bare state).
    ///
    /// Cost: O(1). Deterministic.
    public static func isSolved(_ state: Game.State) -> Bool {
        Game.end(of: state) == .solved
    }

    /// Whether the open play is solved (``isSolved(_:)`` of `playState`).
    ///
    /// Cost: O(1). Deterministic.
    public var isSolved: Bool {
        Self.isSolved(playState)
    }

    /// Whether the shown state (the watched copy's while watching, else the play's) is solved.
    ///
    /// Cost: O(1). Deterministic.
    public var isShownSolved: Bool {
        Self.isSolved(shown.state)
    }

    /// The probe values of the core for tests: ``PuzzleCoreParts/probeValues(levelID:solved:)`` of the open level
    /// id and ``isSolved``.
    ///
    /// Cost: O(1). Deterministic.
    public var probeValues: [String: String] {
        PuzzleCoreParts.probeValues(levelID: levelID, solved: isSolved)
    }

    /// The key of the hint shown for this core: nil while watching or at ladder level 0, else the play's
    /// fingerprint (`Game.fingerprint(playState)`) and the ladder level.
    ///
    /// Cost: O(state size). Deterministic.
    public var hintKey: PuzzleHintKey? {
        guard watchState == nil, hintLevel > 0 else { return nil }
        return PuzzleHintKey(fingerprint: Game.fingerprint(playState), level: hintLevel)
    }
}

/// A core whose quality tier can be read (not set: the game's own setter keeps its clamp).
///
/// Cost: O(1). Deterministic.
public protocol QualityTierReading {
    /// The quality tier the core holds.
    var qualityTier: Int { get }
}

extension QualityTierReading {
    /// The tier drawn: ``qualityTier`` clamped to 0 … `lookCount` − 1 (0 when `lookCount` is below 1), as
    /// `min(max(qualityTier, 0), lookCount - 1)` for a positive look count.
    ///
    /// Cost: O(1). Deterministic.
    public func drawTier(lookCount: Int) -> Int {
        max(min(max(qualityTier, 0), lookCount - 1), 0)
    }
}
