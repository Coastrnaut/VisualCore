# API contract: R02-G25-05

```swift
public struct StarlightSurveyorsHintPlan: Sendable, Equatable { public let moves: [StarlightSurveyorsMove]
    public init(moves: [StarlightSurveyorsMove]) }
public enum StarlightSurveyorsHintKind: String, Sendable, Codable { case turn, zoom, lock, commit, stuck, retry }
public struct StarlightSurveyorsHint: Sendable, Equatable { public let level: Int
    public let kind: StarlightSurveyorsHintKind; public let action: StarlightSurveyorsAction?; public var text: String
    public static let commitText: String; public static let failedText: String; public static let stuckText: String
    public static func kind(of action: StarlightSurveyorsAction) -> StarlightSurveyorsHintKind?   // unlock: nil
    public static func moveText(level: Int, move: StarlightSurveyorsMove,
                                position: StarlightSurveyorsPuzzle.Position,
                                on board: StarlightSurveyorsLevel) -> String? }                  // nil: refused move
public enum StarlightSurveyorsHints {
    public static let workBound: Int                                         // 15,000 states settled
    public static let maxActions: Int                                        // 8 turns and zooms
    public static func plan(_ play: StarlightSurveyorsPlay, certified: [StarlightSurveyorsMove]?,
                            workBound: Int = workBound) -> StarlightSurveyorsHintPlan?   // nil: none / stuck
    public static func hint(level: Int, play: StarlightSurveyorsPlay,
                            certified: [StarlightSurveyorsMove]?) -> StarlightSurveyorsHint? }  // won / idle: nil
    // internal: search(_:workBound:) -> (plan: StarlightSurveyorsHintPlan?, work: Int)  (tests, @testable)
public struct StarlightSurveyorsFailureExplanation: Sendable, Equatable {
    public let failure: StarlightSurveyorsFailure; public var text: String
    public static let advice: String               // "Undo the last action or retry the level."
    public init?(play: StarlightSurveyorsPlay)
    public static func sentence(_ failure: StarlightSurveyorsFailure, level: StarlightSurveyorsLevel) -> String }
public enum StarlightSurveyorsTutorialStep: String, Sendable, Equatable, Hashable, Codable, CaseIterable {
    case aim, lock, commit, done
    public static let tutorialLevels: ClosedRange<Int>                       // 1...3
    public static func initial(tutorial: Bool) -> Self; public static func initial(level: Int) -> Self
    public static func advances(_ action: StarlightSurveyorsAction) -> Bool  // turn, zoom, lock
    public static func locksThisOpening(_ play: StarlightSurveyorsPlay) -> Int  // lock records, undone included
    public var text: String
    public func advanced(afterAction: Bool, locksThisOpening: Int, ended: Bool) -> Self
    public func dismissed() -> Self }
public enum StarlightSurveyorsMode: Sendable, Equatable, Hashable, Codable { case campaign, practice, daily(level: Int)
    public static let practiceBudget: Int                                    // 24
    public func budget(base: Int) -> Int; public var awardsStars: Bool; public var opensLevels: Bool
    public var isValid: Bool }
public struct StarlightSurveyorsProgress: Sendable, Equatable, Hashable, Codable {
    public struct Result: Sendable, Equatable, Hashable, Codable { public let actionsSpent: Int; public let stars: Int }
    public static let levels: ClosedRange<Int>; levelsPerBand = 20; bands = 1...5; starRange = 1...3
    public static let dailyEpochYear = 2026; dailyMultiplier = 9; dailyYears = 1...9999
    public private(set) var solved: [Int: Result]; public private(set) var frontier: Int
    public init(); public func best(_ level: Int) -> Int?; public func stars(of level: Int) -> Int
    public static func band(of level: Int) -> Int; public mutating func open(through level: Int)
    public func isOpen(_ level: Int) -> Bool; public func nextOpen(after level: Int) -> Int?
    public static func stars(actionsSpent: Int, certified: Int) -> Int
    public static func actionsSpent(_ play: StarlightSurveyorsPlay) -> Int         // turn and zoom records
    public static func certifiedLength(_ moves: [StarlightSurveyorsMove]) -> Int   // turns and zooms, 3 … 7
    public mutating func record(level: Int, actionsSpent: Int, certified: Int, mode: StarlightSurveyorsMode) -> Bool
    public static func dailyLevel(year: Int, month: Int, day: Int) -> Int?        // × 9
    public static func daysFromEpoch(year: Int, month: Int, day: Int) -> Int?
    public func encoded() throws -> Data }
// StarlightSurveyorsExperienceCore: schemaVersion 1 → 2; digestDomain "r02-g25.starlight-surveyors.v2";
//   practiceBudget; progress, mode, tutorial (private(set)); certifiedMoves: [StarlightSurveyorsMove];
//   certifiedActionCount (turns and zooms); band; hint(level:) -> StarlightSurveyorsHint?;
//   failureExplanation: StarlightSurveyorsFailureExplanation?; practiceLevel(of:) throws(StarlightSurveyorsError);
//   migrations (1 → 2); migratedToSchemaTwo(_:) throws.
// StarlightSurveyorsExperienceRule: locked "r02-g25.locked", date "r02-g25.date".
// Adapter controls added: level.select [1…100], mode.daily [y, m, d], mode.practice, mode.campaign, tutorial.dismiss
//   (8 → 13); level.next stops wrapping. StarlightSurveyorsScenarios.nextLevel(after:) -> Int? (was Int);
//   moveOnEntries(_:) -> [ScenarioStep].
// `certified` is the certified plan's puzzle moves (`solution.moves`: turns, zooms and locks, no commit); its turns
// and zooms are the certified length (3, 4, 5, 6 or 7 by band).
```
