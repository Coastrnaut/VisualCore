# API contract: R02-G24-07 (CrystalQuarryCore additions)

```swift
extension CrystalQuarryProgress.Result {                     // on feature 535's result (actionsSpent, stars)
    public let trace: [CrystalQuarryAction]                  // selects, splits and lifts by name; the last is .commit
    public let verified: Bool }
extension CrystalQuarryProgress {
    public mutating func record(level: Int, actionsSpent: Int, certified: Int, mode: CrystalQuarryMode = .campaign,
                                trace: [CrystalQuarryAction]) -> Bool    // verified result; practice, replay: false
    public mutating func drop(level: Int) }                  // reconciliation only; the frontier is kept
extension CrystalQuarryMode { case replay(level: Int) }       // {"level": n, "mode": "replay"}
public enum CrystalQuarryReconciliation {
    public static let maxTraceLength: Int                   // 64
    public static func winningTrace(_ play: CrystalQuarryPlay) -> [CrystalQuarryAction]   // play.records on play.level
    public static func verifies(level: Int, result: CrystalQuarryProgress.Result) -> Bool
    public static func reconcile(_ progress: CrystalQuarryProgress) -> (progress: CrystalQuarryProgress, dropped: Int)
}
extension CrystalQuarryExperienceRule {
    public static let noReplay: String                      // "r02-g24.no-replay"
    public static let replayEnd: String                     // "r02-g24.replay-end"
    public static let replay: String }                      // "r02-g24.replay"
// CrystalQuarryExperienceCore: schemaVersion 3; digestDomain "r02-g24.crystal-quarry.v3" (level, play fingerprint,
// progress with traces, mode); migrations 1 → 2 (feature 535) → 3 (`migratedToSchemaThree(_:)`); actionIDs gain
// "replay.start" [1…100], "replay.step", "replay.stop", "settings.sound" [0…1] (`soundRange`; `r02-g24.not-whole`
// for a fractional value), 15 → 19; `public private(set) var reconciliationDropped: Int` (not digested, not in ==);
// `public private(set) var soundOn: Bool` (snapshot key "sound", in ==, not digested; off at opening, reset and
// migration); `static let replayControls: Set<String>`; `canReplay(level:)`; `replayPosition`, `replayLength`; a win
// records `winningTrace(play)` outside replay and practice; restore reconciles, checks a saved replay's prefix
// (`damaged` otherwise) and returns a replay whose result is gone or unverified to campaign at its level or the
// frontier.
// CrystalQuarryFeedbackPlan (feature 536): refusal words "There is no saved solution to replay for this level.",
// "The replay is over.", "Stop the replay first." for the three codes; a replay step planned like the action it
// applies; replay start and stop like a fresh opening (mode "replay" or "campaign"); a replayed win claims no stars;
// modeName(.replay) == "replay".
```

Experience (`CrystalQuarryExperience`, internal): `CrystalQuarryPresenter.startReplay(port:)`, `stepReplay(port:)`,
`stopReplay(port:)`, `saveSound(on:port:)` (sends `settings.sound`), `droppedText(_:)` ("n saved results could not be
checked and were removed.", "1 saved result could not be checked and was removed."), announced once per presenter as
`state`; the mirror's `replayAvailable`, `replaying`, `replayPosition`, `replayLength` and `soundOn` (from the core);
refused replay actions join 534's `refusalLog` by code; the commit step's rise starts at `noteShown(time:)` as after
any commit. `CrystalQuarryControls` identifiers `replay`, `replay-step`, `replay-stop`, `replay-position` with labels
and values ("Step p of n").
