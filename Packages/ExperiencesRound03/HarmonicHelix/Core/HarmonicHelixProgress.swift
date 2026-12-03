// HarmonicHelixProgress — feature R03-G01-07 T-R03G0107-009 (agent A) (FR-R03G0107-002 … 004, 011, 012;
// SC-R03G0107-002, 007; clarification 5; research D5, D9; data-model.md §HelixProgress, §HelixLevelList; contract
// specs/r03-g01-07-onboarding-progression-and-accessib/contracts/guide.md). The player's progress through the 100
// catalog levels of Harmonic Helix, the rule that opens a level, the level list and the progress's canonical encoding.
//
// R03-G02-07 T-R03G0207-008 (agent I) (research D3; contract
// specs/r03-g02-07-onboarding-progression-and-accessib/contracts/guide.md §Harmonic Helix adoption): the code moved to
// VisualCore (`VisualCoreSimulation/LevelProgression.swift`, `LevelProgress`, `LevelList`). Helix keeps only its
// constants, ``HelixLevelRules``, and every former public name as a typealias of the shared type; the encoding, the
// opening rule, the refusal order and the sentences are unchanged byte for byte.
//
// Level ids are "hh-001" … "hh-100"; the level number n is the id's suffix and its band b = (n − 1) / 20 + 1.
// Opening rule (research D5): level n is open exactly when n = 1, or level n − 1 is solved, or n = 20b + 1 (b ≥ 1) and
// at least 10 levels of band b (20(b − 1) + 1 … 20b) are solved. Nothing is stored about openness: the rule is a pure
// function of the solved set, so it cannot drift. The solved and unaided sets only grow; unaided ⊆ solved; seen cards
// ⊆ the 8 idea-card levels; the tutorial step is 0 … 4 (4 = finished); the last opened level is a catalog id or nil.
//
// Canonical bytes (clarification 5), written by hand rather than by `JSONEncoder` (whose escaping is not a contract):
// {"cards":[…],"last":"hh-…"|null,"schema":1,"solved":[…],"tutorialStep":n,"unaided":[…]} — keys sorted, no spaces,
// id lists sorted and unique, ids plain ASCII. The digest is `StableHash.sha256Hex` of exactly those bytes.
// Decode order: more than 16,384 bytes → `tooLarge`; not a JSON object, or a schema that is missing or not an integer →
// `damaged`; schema other than 1 → `schema(n)`; a key missing, an extra key or a mistyped value → `damaged`; then
// solved (unknown id, duplicate), unaided (unknown id, duplicate, not solved), cards (not an idea-card level,
// duplicate), tutorial step (outside 0 … 4), last (unknown id). Id lists that are unique but not sorted are accepted
// and sorted, so the decoded value re-encodes canonically. Integers and fixed strings only; no clock, no random source.
import Foundation
import VisualCoreSimulation

/// The progression constants of Harmonic Helix: ids "hh-001" … "hh-100", 5 bands of 20, 10 solved levels of a band
/// open the next, tutorial steps 0 … 4, the 8 idea-card levels, reason code "r3-g01.progress" and the complete header
/// "Every braid threaded".
///
/// Cost: O(1) per read. Deterministic.
public enum HelixLevelRules: LevelProgressRules {
    /// The id prefix: "hh-".
    public static let idPrefix: String = "hh-"
    /// The catalog's level count: 100 (ids "hh-001" … "hh-100").
    public static let levelCount: Int = 100
    /// Levels per band: 20 (5 bands).
    public static let perBand: Int = 20
    /// Solved levels of band b that open band b + 1: 10.
    public static let bandOpening: Int = 10
    /// The last tutorial step: 4 (finished).
    public static let finishedStep: Int = 4
    /// The 8 idea-card levels (the authored levels whose idea is not `oneDial` or `ringOrder`), sorted.
    public static let cardIDs: [String] = ["hh-021", "hh-022", "hh-041", "hh-042", "hh-061", "hh-062", "hh-081",
                                           "hh-082"]
    /// The stable reason code of every progress error: "r3-g01.progress".
    public static let reasonCode: String = "r3-g01.progress"
    /// The header shown when every level is solved: "Every braid threaded".
    public static let completeHeader: String = "Every braid threaded"
}

/// The player's progress: solved and unaided levels, seen idea cards, the tutorial step and the last opened level
/// (the shared ``LevelProgress`` under ``HelixLevelRules``).
public typealias HelixProgress = LevelProgress<HelixLevelRules>

/// Why a locked or unknown level was not opened (the shared ``LevelOpenRefusal``; its `text` uses 10 levels).
public typealias HelixOpenRefusal = LevelOpenRefusal

/// Why stored progress bytes were refused (the shared ``LevelProgressError``); the reason code of every case is
/// ``HelixLevelRules/reasonCode``.
public typealias HelixProgressError = LevelProgressError

/// The state of one level in the level list (the shared ``LevelState``).
public typealias HelixLevelState = LevelState

/// One level of the level list (the shared ``LevelListEntry``).
public typealias HelixLevelEntry = LevelListEntry

/// The 100 levels in catalog order with their state (the shared ``LevelList`` under ``HelixLevelRules``).
public typealias HelixLevelList = LevelList<HelixLevelRules>

extension LevelProgress where Rules == HelixLevelRules {
    /// The 8 idea-card levels, sorted: ``HelixLevelRules/cardIDs`` (kept for `HelixTutorial.cardLevels`).
    /// Cost: O(1).
    static var cardIDs: [String] { HelixLevelRules.cardIDs }
}
