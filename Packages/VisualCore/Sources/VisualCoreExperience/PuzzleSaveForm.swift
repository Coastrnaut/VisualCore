// PuzzleSaveForm.swift — the game-independent parts of a puzzle save and its experience core's refusals (feature
// R03-G02-08; research D2, D5; clarifications 2 and 7; contract
// specs/r03-g02-08-persistence-privacy-and-offline-pai/contracts/persistence.md). Lifted from Harmonic Helix
// (R03-G01-08) so that Ripple Clockwork and Helix share them with every code string unchanged:
//
//   save refusals   "<prefix>.save.<case name>" (damaged, tooLarge, unknownLevel, lockedLevel, invalidPlay,
//                   statusMismatch, badSolution, badSettings);
//   rule refusals   "<prefix>.locked", ".no-solution", ".watch-end", ".watching", ".not-whole" and
//                   "<prefix>.<reason>" for a play's own refusal;
//   settings        {"clues":"system"|"on"|"off","tutorial":true|false}; not an object or keys other than exactly
//                   these two → shape (a save's `damaged`); a tutorial that is not a JSON boolean, a clue that is
//                   not a string or a clue string other than the three → value (a save's `badSettings`).
//
// Generic types cannot hold stored statics, so every constant is computed. Fixed strings only; deterministic.
import Foundation
import VisualCorePersistence
import VisualCoreSimulation

/// A game's code prefix, for example "r03-g02" for Ripple Clockwork or "r03-g01" for Harmonic Helix.
///
/// Cost: O(1). Deterministic.
public protocol PuzzleCodePrefix {
    /// The prefix of every save and rule code of the game, without a trailing dot.
    static var codePrefix: String { get }
}

/// Why a saved puzzle state was refused. Codes are `<prefix>.save.<case name>`, for example "r03-g02.save.tooLarge".
///
/// Cost: O(1). Deterministic.
public enum PuzzleSaveRefusal<Game: PuzzleCodePrefix>: Error, Sendable, Equatable {
    /// Not a JSON object, wrong or missing keys, mistyped values, a progress that does not decode.
    case damaged
    /// More than the save's maximum raw bytes (checked before parsing).
    case tooLarge
    /// The open level id is not a catalog level.
    case unknownLevel(String)
    /// The open level id is not open under the saved progress.
    case lockedLevel(String)
    /// The play is out of range for its level.
    case invalidPlay
    /// The play is valid except for its status, which a commit on that play does not give.
    case statusMismatch
    /// A kept solution is out of order, repeated, for an unsolved level, of a bad length or does not solve (strict
    /// decode only).
    case badSolution(String)
    /// A settings value is not one of its exact values.
    case badSettings

    /// The stable code: the game's prefix, ".save." and the case name, for example "r03-g02.save.badSolution".
    ///
    /// Cost: O(1). Deterministic.
    public var code: String {
        let name: String = switch self {
        case .damaged: "damaged"
        case .tooLarge: "tooLarge"
        case .unknownLevel: "unknownLevel"
        case .lockedLevel: "lockedLevel"
        case .invalidPlay: "invalidPlay"
        case .statusMismatch: "statusMismatch"
        case .badSolution: "badSolution"
        case .badSettings: "badSettings"
        }
        return Game.codePrefix + ".save." + name
    }
}

// Addition — feature R03-G05-08 T-R03G0508-005 (agent A) (research D1 L3): the three-way switch Prism Symphony,
// Ripple Clockwork and Harmonic Archipelago each ended `state(from:level:)` with, lifted.
extension PuzzleSaveRefusal {
    /// Turns a play's restore verdict into the save refusal: returns for ``PlayRestoreCheck/valid``, throws
    /// ``invalidPlay`` for ``PlayRestoreCheck/invalidPlay`` and ``statusMismatch`` for
    /// ``PlayRestoreCheck/statusMismatch``.
    ///
    /// - Throws: ``invalidPlay`` or ``statusMismatch``.
    /// Cost: O(1). Deterministic.
    public static func check(_ verdict: PlayRestoreCheck) throws(PuzzleSaveRefusal<Game>) {
        switch verdict {
        case .valid: return
        case .invalidPlay: throw .invalidPlay
        case .statusMismatch: throw .statusMismatch
        }
    }
}

/// The rule refusal codes of a puzzle's experience core, under the game's prefix.
///
/// Cost: O(1) per code. Deterministic.
public enum PuzzleRuleCode<Game: PuzzleCodePrefix> {
    /// Opening a level the progress does not open: "<prefix>.locked".
    public static var locked: String { Game.codePrefix + ".locked" }
    /// Watching a level without a kept solution, or stepping or stopping when not watching: "<prefix>.no-solution".
    public static var noSolution: String { Game.codePrefix + ".no-solution" }
    /// A watching step past the last action: "<prefix>.watch-end".
    public static var watchEnd: String { Game.codePrefix + ".watch-end" }
    /// A play action or a level opening while watching: "<prefix>.watching".
    public static var watching: String { Game.codePrefix + ".watching" }
    /// A value that is not a whole number: "<prefix>.not-whole".
    public static var notWhole: String { Game.codePrefix + ".not-whole" }

    /// The code of a play's own refusal: the prefix, a dot and `reason` (a reject reason's raw value), for example
    /// "r03-g01.staleTick".
    ///
    /// Cost: O(reason length). Deterministic.
    public static func play(_ reason: String) -> String {
        Game.codePrefix + "." + reason
    }
}

/// Why a settings object was refused by ``GuideSettings/decode(jsonObject:)``.
///
/// Cost: O(1). Deterministic.
public enum GuideSettingsFormError: Error, Sendable, Equatable {
    /// Not a JSON object, or keys other than exactly `clues` and `tutorial` (a save refuses it as damaged).
    case shape
    /// A tutorial that is not a JSON boolean, a clue that is not a string, or a clue other than system, on or off (a
    /// save refuses it as badSettings).
    case value
}

extension GuideSettings {
    /// The keys of the settings object, exactly.
    ///
    /// Cost: O(1). Deterministic.
    public static var jsonKeys: Set<String> { ["clues", "tutorial"] }

    /// The settings as a plain JSON object: {"clues": "system"|"on"|"off", "tutorial": Bool}.
    ///
    /// Cost: O(1). Deterministic.
    public var jsonObject: [String: Any] {
        ["clues": clues.rawValue, "tutorial": tutorial]
    }

    /// The settings of a stored settings object, checked strictly.
    ///
    /// Not an object, or keys other than exactly `clues` and `tutorial`, is ``GuideSettingsFormError/shape``; a
    /// tutorial that is not a JSON boolean (a number is not one), a clue that is not a string, or a clue other than
    /// "system", "on" or "off" is ``GuideSettingsFormError/value``.
    ///
    /// Cost: O(1). Deterministic.
    public static func decode(jsonObject: Any?) -> Result<GuideSettings, GuideSettingsFormError> {
        guard let object = StrictJSON.object(jsonObject, keys: jsonKeys) else { return .failure(.shape) }
        guard let tutorial = StrictJSON.boolean(object["tutorial"]), let clues = object["clues"] as? String else {
            return .failure(.value)
        }
        var settings: GuideSettings = GuideSettings.standard
        settings.tutorial = tutorial
        switch clues {
        case "system": settings.clues = .system
        case "on": settings.clues = .on
        case "off": settings.clues = .off
        default: return .failure(.value)
        }
        return .success(settings)
    }
}
