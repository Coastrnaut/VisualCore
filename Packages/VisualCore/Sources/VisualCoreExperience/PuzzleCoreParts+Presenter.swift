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
// Strings, integers and booleans only; no clock, no random source, no UIKit.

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
