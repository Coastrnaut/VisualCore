# API contract: R02-G22-07 (MyceliumArchitectCore additions)

```swift
extension MyceliumArchitectProgress.Result {                    // on feature 515's result (actionsSpent, stars)
    public let trace: [MyceliumArchitectAction]                 // arrangement actions; the last is .run
    public let verified: Bool }
extension MyceliumArchitectProgress {
    public mutating func record(level: Int, actionsSpent: Int, certified: Int, mode: MyceliumArchitectMode = .campaign,
                                trace: [MyceliumArchitectAction]) -> Bool   // verified result; practice, replay: false
    public mutating func drop(level: Int) }                  // reconciliation only; the frontier is kept
extension MyceliumArchitectMode { case replay(level: Int) }      // Codable as feature 515's other cases
public enum MyceliumArchitectReconciliation {
    public static let maxTraceLength: Int                   // 64
    public static func netTrace(_ records: [MyceliumArchitectRecord]) -> [MyceliumArchitectAction]
    public static func verifies(level: Int, result: MyceliumArchitectProgress.Result) -> Bool
    public static func reconcile(_ progress: MyceliumArchitectProgress) -> (progress: MyceliumArchitectProgress, dropped: Int)
}
extension MyceliumArchitectExperienceRule {
    public static let noReplay: String                      // "r02-g22.no-replay"
    public static let replayEnd: String                     // "r02-g22.replay-end"
    public static let replay: String }                      // "r02-g22.replay"
// MyceliumArchitectExperienceCore: schemaVersion 3; digestDomain "r02-g22.mycelium-architect.v3" (level, play fingerprint,
// progress with traces, mode); migrations 1 → 2 (feature 515) → 3 (`migratedToSchemaThree(_:)`); actionIDs gain
// "replay.start" [1…100], "replay.step", "replay.stop", "settings.sound" [0…1] (`soundRange`; `r02-g22.not-whole`
// for a fractional value); `public private(set) var reconciliationDropped: Int` (not digested, not in ==);
// `public private(set) var soundOn: Bool` (snapshot key "sound", in ==, not digested; off at opening, reset and
// migration); `static let replayControls: Set<String>`; a win records `netTrace(play.records)` outside replay and
// practice; restore reconciles, checks a saved replay's prefix (`damaged` otherwise) and returns a replay whose result
// is gone or unverified to campaign at its level or the frontier.
// MyceliumArchitectFeedbackPlan (feature 516): refusal words "There is no saved solution to replay for this level.",
// "The replay is over.", "Stop the replay first." for the three codes; a replay step planned like the action it
// applies; replay start and stop like a fresh opening (mode "replay" or "campaign"); a replayed win claims no stars;
// modeName(.replay) == "replay".
```

Experience (`MyceliumArchitectExperience`, internal): `MyceliumArchitectPresenter.startReplay(port:)`, `stepReplay(port:)`,
`stopReplay(port:)`, `saveSound(on:port:)` (sends `settings.sound`), `droppedText(_:)` ("n saved results could not be
checked and were removed.", "1 saved result could not be checked and was removed."), announced once per presenter as
`state`; the mirror's `replayAvailable`, `replaying`, `replayPosition`, `replayLength` and `soundOn` (from the core);
refused replay actions join 504's `refusalLog` by code. `MyceliumArchitectControls` identifiers `replay`, `replay-step`,
`replay-stop`, `replay-position` with labels and values ("Replay: action k of n").
