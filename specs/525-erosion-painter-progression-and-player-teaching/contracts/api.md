# API contract: R02-G23-05

```swift
public struct ErosionPainterHintPlan: Sendable, Equatable { public let actions: [ErosionPainterAction] }
public enum ErosionPainterHintKind: String, Sendable, Codable {
    case raise, lower, spillway, rain, clearRain, run, stuck, retry }
public struct ErosionPainterHint: Sendable, Equatable { public let level: Int
    public let kind: ErosionPainterHintKind; public let action: ErosionPainterAction?; public var text: String }
public enum ErosionPainterHints {
    public static let workBound: Int                                                       // 2,000 arrangements judged
    public static func plan(_ play: ErosionPainterPlay, certified: [ErosionPainterAction]?,
                            workBound: Int = workBound) -> ErosionPainterHintPlan?      // nil: none in the actions left
    public static func hint(level: Int, play: ErosionPainterPlay,
                            certified: [ErosionPainterAction]?) -> ErosionPainterHint? } // won / not playing: nil
public struct ErosionPainterFailureExplanation: Sendable, Equatable {
    public let failure: ErosionPainterFailure; public var text: String
    public init?(play: ErosionPainterPlay) }
public enum ErosionPainterTutorialStep: String, Sendable, Equatable, Codable { case shape, erode, recover, done
    public var text: String
    public func advanced(afterAction: Bool, actionsThisOpening: Int, ended: Bool) -> ErosionPainterTutorialStep }
public struct ErosionPainterProgress: Sendable, Equatable, Codable { /* best actions spent and stars per level,
    frontier; record(level:actionsSpent:certified:opens:) */
    public static func stars(actionsSpent: Int, certified: Int) -> Int
    public static func dailyLevel(year: Int, month: Int, day: Int) -> Int? }               // × 7
public enum ErosionPainterMode: Sendable, Equatable, Codable { case campaign, practice, daily(level: Int) }
// `certified` is the certified plan's arrangement actions (the witness without its final run).
// Adapter controls added: level.select [1…100], mode.daily [y, m, d], mode.practice, mode.campaign, tutorial.dismiss;
// level.next stops wrapping; codes r02-g23.locked, r02-g23.date; digest domain "r02-g23.erosion-painter.v2";
// snapshot schema 2 with migration from 1.
```
