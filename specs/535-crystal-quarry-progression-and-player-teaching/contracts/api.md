# API contract: R02-G24-05

```swift
public struct CrystalQuarryHintPlan: Sendable, Equatable { public let moves: [CrystalQuarryMove] }
public enum CrystalQuarryHintKind: String, Sendable, Codable {
    case select, split, lift, commit, stuck, retry }
public struct CrystalQuarryHint: Sendable, Equatable { public let level: Int
    public let kind: CrystalQuarryHintKind; public let action: CrystalQuarryAction?; public var text: String }
public enum CrystalQuarryHints {
    public static let workBound: Int                                                       // 2,000 plans judged
    public static func plan(_ play: CrystalQuarryPlay, certified: [CrystalQuarryMove]?,
                            workBound: Int = workBound) -> CrystalQuarryHintPlan?       // nil: none in the actions left
    public static func hint(level: Int, play: CrystalQuarryPlay,
                            certified: [CrystalQuarryMove]?) -> CrystalQuarryHint? }    // won / not playing: nil
public struct CrystalQuarryFailureExplanation: Sendable, Equatable {
    public let failure: CrystalQuarryFailure; public var text: String
    public init?(play: CrystalQuarryPlay) }
public enum CrystalQuarryTutorialStep: String, Sendable, Equatable, Codable { case cleave, lift, recover, done
    public var text: String
    public func advanced(afterAction: Bool, actionsThisOpening: Int, ended: Bool) -> CrystalQuarryTutorialStep }
public struct CrystalQuarryProgress: Sendable, Equatable, Codable { /* best planning actions spent and stars per level,
    frontier; record(level:actionsSpent:certified:opens:) */
    public static func stars(actionsSpent: Int, certified: Int) -> Int
    public static func actionsSpent(_ play: CrystalQuarryPlay) -> Int                    // split and lift records
    public static func dailyLevel(year: Int, month: Int, day: Int) -> Int? }               // × 3
public enum CrystalQuarryMode: Sendable, Equatable, Codable { case campaign, practice, daily(level: Int) }
// `certified` is the certified plan's puzzle moves (`solution.moves`: splits with their planes and lifts, no select,
// no commit); its count is the certified length (2, 2, 3, 3 or 4 by band).
// Adapter controls added: level.select [1…100], mode.daily [y, m, d], mode.practice, mode.campaign, tutorial.dismiss
// (10 → 15); level.next stops wrapping; codes r02-g24.locked, r02-g24.date; digest domain "r02-g24.crystal-quarry.v2";
// snapshot schema 2 with migration from 1.
```
