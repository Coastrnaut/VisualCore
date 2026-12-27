// PuzzleCoreParts — feature R03-G04-08 T-R03G0408-004 (agent A) (research D1; contract
// specs/r03-g04-08-persistence-privacy-and-offline-pai/contracts/persistence.md). The game-independent parts of a
// round-three puzzle's experience core, lifted from Ripple Clockwork's and Prism Symphony's identical private copies
// (Harmonic Helix adopts the refusal, the outcome codes, the control tail without hints and the guide setting) with
// identical values, codes and control lists:
//
//   whole values    a finite whole number of magnitude at most 2³¹, else nil;
//   refusals        a rule refusal with the game's code;
//   outcome codes   "level-solved" and "level-failed";
//   control tail    play.undo, play.redo, play.restart, play.commit, level.open [levels], hint.next (when the game
//                   has hints), watch.start [levels], watch.step, watch.stop, settings.tutorial [0…1],
//                   settings.clues [0…2];
//   guide records   guide.card, guide.step [0…finished step], after the tail, only in a game that stores its guide
//                   facts (feature R03-G16-08 T-R03G1608-006, lift L2);
//   guide setting   settings.tutorial: 1 on, anything else off; settings.clues: 1 on, 2 off, anything else system.
//
// Integers, booleans and fixed strings only; no clock, no random source, no file.

/// The shared pieces of a puzzle's experience core (see the file header for each piece's rule).
///
/// Cost: as noted per member. Deterministic.
public enum PuzzleCoreParts {
    /// The largest magnitude of a whole action value: 2³¹.
    ///
    /// Cost: O(1). Deterministic.
    public static let wholeLimit: Double = 2_147_483_648

    /// The outcome code of a solved play.
    ///
    /// Cost: O(1). Deterministic.
    public static let solvedCode: String = "level-solved"

    /// The outcome code of a failed play.
    ///
    /// Cost: O(1). Deterministic.
    public static let failedCode: String = "level-failed"

    /// The values of `settings.tutorial`: 0 off, 1 on.
    private static let tutorialRange: ClosedRange<Int> = 0...1

    /// The values of `settings.clues`: 0 system, 1 on, 2 off.
    private static let cluesRange: ClosedRange<Int> = 0...2

    /// `value` as an integer when it is a whole finite number of magnitude at most ``wholeLimit``, else nil.
    ///
    /// Cost: O(1). Deterministic.
    public static func whole(_ value: Double) -> Int? {
        guard value.isFinite, abs(value) <= wholeLimit, value == value.rounded() else { return nil }
        return Int(value)
    }

    /// A rule refusal with `code` (`.rejected(.rule(code: code))`).
    ///
    /// Cost: O(1). Deterministic.
    public static func refuse(_ code: String) -> ActionResult {
        .rejected(.rule(code: code))
    }

    /// The shared tail of a puzzle's controls, in this order: `play.undo`, `play.redo`, `play.restart`,
    /// `play.commit`, `level.open` [`levelNumbers`], `hint.next` (only when `hints`), `watch.start`
    /// [`levelNumbers`], `watch.step`, `watch.stop`, `settings.tutorial` [0 … 1] and `settings.clues` [0 … 2]. Each
    /// range is the integer range as doubles.
    ///
    /// Cost: O(1) (at most ten controls). Deterministic.
    public static func tailControls(levelNumbers: ClosedRange<Int>, hints: Bool) -> [ExperienceControl] {
        var controls: [ExperienceControl] = [
            ExperienceControl(id: "play.undo"),
            ExperienceControl(id: "play.redo"),
            ExperienceControl(id: "play.restart"),
            ExperienceControl(id: "play.commit"),
            ExperienceControl(id: "level.open", wholeRanges: [levelNumbers]),
        ]
        if hints {
            controls.append(ExperienceControl(id: "hint.next"))
        }
        controls.append(ExperienceControl(id: "watch.start", wholeRanges: [levelNumbers]))
        controls.append(ExperienceControl(id: "watch.step"))
        controls.append(ExperienceControl(id: "watch.stop"))
        controls.append(ExperienceControl(id: "settings.tutorial", wholeRanges: [tutorialRange]))
        controls.append(ExperienceControl(id: "settings.clues", wholeRanges: [cluesRange]))
        return controls
    }

    /// The two guide-record controls of a puzzle that stores its guide facts, in this order: `guide.card` (no value)
    /// and `guide.step` [0 … `finishedStep`]. They stand after the shared tail.
    ///
    /// Range: `finishedStep` ≥ 0. Cost: O(1). Deterministic.
    public static func guideControls(finishedStep: Int) -> [ExperienceControl] {
        [ExperienceControl(id: "guide.card"), ExperienceControl(id: "guide.step", wholeRanges: [0...finishedStep])]
    }

    /// Applies a guide setting control: `settings.tutorial` sets the tutorial on for 1 and off otherwise;
    /// `settings.clues` sets clues on for 1, off for 2 and system otherwise. Any other control leaves `settings`
    /// untouched.
    ///
    /// Cost: O(1). Deterministic.
    /// - Returns: true when `control` was a guide setting control (and was applied), false otherwise.
    @discardableResult
    public static func applyGuideSetting(control: String, value: Int, to settings: inout GuideSettings) -> Bool {
        switch control {
        case "settings.tutorial":
            settings.tutorial = value == 1
            return true
        case "settings.clues":
            switch value {
            case 1: settings.clues = .on
            case 2: settings.clues = .off
            default: settings.clues = .system
            }
            return true
        default:
            return false
        }
    }
}
