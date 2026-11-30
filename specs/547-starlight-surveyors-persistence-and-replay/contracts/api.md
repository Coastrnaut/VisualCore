# API contract: R02-G25-07 (StarlightSurveyorsCore additions)

```swift
extension StarlightSurveyorsProgress.Result {                 // on feature 545's result (actionsSpent, stars)
    public let trace: [StarlightSurveyorsAction]               // turns, zooms and locks; the last is .commit
    public let verified: Bool
    public init(actionsSpent: Int, stars: Int)                 // empty trace, unverified (today's callers)
    public init(actionsSpent: Int, stars: Int, trace: [StarlightSurveyorsAction], verified: Bool) }
extension StarlightSurveyorsProgress {
    public mutating func record(level: Int, actionsSpent: Int, certified: Int, mode: StarlightSurveyorsMode,
                                trace: [StarlightSurveyorsAction]) -> Bool // verified result; practice, replay: false
    public mutating func drop(level: Int) }                    // reconciliation only; the frontier is kept
extension StarlightSurveyorsMode { case replay(level: Int) }   // {"level": n, "mode": "replay"}; no stars, no unlocks
public enum StarlightSurveyorsReconciliation {
    public static let maxTraceLength: Int                     // 64
    public static func winningTrace(_ play: StarlightSurveyorsPlay) -> [StarlightSurveyorsAction] // play.records only
    public static func verifies(level: Int, result: StarlightSurveyorsProgress.Result) -> Bool
    public static func reconcile(_ progress: StarlightSurveyorsProgress)
        -> (progress: StarlightSurveyorsProgress, dropped: Int)
}
extension StarlightSurveyorsExperienceRule {
    public static let noReplay: String                        // "r02-g25.no-replay"
    public static let replayEnd: String                       // "r02-g25.replay-end"
    public static let replay: String }                        // "r02-g25.replay"
// StarlightSurveyorsExperienceCore: schemaVersion 3; digestDomain "r02-g25.starlight-surveyors.v3" (level, play
// fingerprint, progress with traces, mode); migrations 1 → 2 (feature 545, `migratedToSchemaTwo(_:)`) → 3
// (`public static func migratedToSchemaThree(_ object: [String: Any]) throws -> [String: Any]`); actionIDs gain
// "replay.start" [1…100], "replay.step", "replay.stop", "settings.sound" [0…1] (`public static let soundRange:
// ClosedRange<Int>`, 0...1; `r02-g25.not-whole` for a fractional value), 13 → 17;
// `public private(set) var reconciliationDropped: Int` (not digested, not in ==);
// `public private(set) var soundOn: Bool` (snapshot key "sound", in ==, not digested; off at opening, reset and
// migration); `public static let replayControls: Set<String>` (the three replay controls, "tutorial.dismiss",
// "settings.sound"); `public func canReplay(level: Int) -> Bool`; `public var replayPosition: Int`,
// `public var replayLength: Int` (0 outside replay); internal `actionRecordCount(_:)` (turn, zoom, lock and commit
// records), `isReplaying`, `checkReplayPrefix(_:trace:)` (throws `.damaged`); a win records `winningTrace(play)`
// outside replay and practice; `hint(level:)` is nil in replay; restore reconciles, checks a saved replay's prefix
// (`damaged` otherwise) and returns a replay whose result is gone or unverified to campaign at its level or the
// frontier. `StarlightSurveyorsRestoreRefusal` is unchanged (`damaged` also covers a replay mode naming another level
// and a saved replay off its trace).
// StarlightSurveyorsFeedbackPlan (feature 546): `refusalText(code:)` words "There is no saved solution to replay for
// this level.", "The replay is over.", "Stop the replay first." for the three codes; a replay step planned like the
// action it applies; replay start and stop like a fresh opening (mode "replay" or "campaign"); a replayed win claims
// no stars; modeName(.replay) == "replay".
```

Experience (`StarlightSurveyorsExperience`, internal): `StarlightSurveyorsPresenter.startReplay(port:)`,
`stepReplay(port:)`, `stopReplay(port:)`, `saveSound(on:port:)` (sends `settings.sound`; `setSound(on:)` stays the
presentation path), `droppedText(_:)` ("n saved results could not be checked and were removed.", "1 saved result could
not be checked and was removed."), `droppedPlan(_:)` (kind `state`, trigger `droppedTrigger` "dropped"), announced
once per presenter (`droppedAnnounced`); `absorbSaved(_:previous:)` applies `core.soundOn` on the first core and on
change, `absorbReplay(_:)` fills the mirror's `replayAvailable`, `replaying`, `replayPosition`, `replayLength`
(`replayPositionLabel` "Step p of n", `replayStepValue` "step p of n", `replayStopValue` "n steps", `replayValue`
"level n") and `soundOn` comes from the core; the mirror's `modeName(.replay)` is "replay"; refused replay actions join
544's `refusalLog` by code; the commit step's crystallization starts at `noteShown(time:)` as after any won commit.
`StarlightSurveyorsControls` identifiers `replay`, `replay-step`, `replay-stop`, `replay-position` (in
`identifierNames`) with labels and values; the Sound button calls `saveSound(on: !mirror.soundOn)`.
