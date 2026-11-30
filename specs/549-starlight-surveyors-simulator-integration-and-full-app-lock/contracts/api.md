# Contract: R02-G25-09

```swift
extension StarlightSurveyorsExperienceCore {
    public static func schemaExamplePayload(version: Int) -> [String: Any]?   // 1 or 2
    public static func schemaExample(version: Int, seed: UInt64 = 3_549) -> MigrationExample?
    public static func schemaOneExample(seed: UInt64 = 3_549) -> MigrationExample?
    public static func schemaTwoExample(seed: UInt64 = 3_549) -> MigrationExample?
}
// Panel identifiers: experience.r02-g25.starlight-surveyors.<name> for the 57 names (56 plus `target`) of
// StarlightSurveyorsControls.identifierNames (actions, status, tutorial, failure, progress, pose, text-line, …,
// turn-x-minus … turn-z-plus, zoom-minus, zoom-plus, lock, unlock, commit, …, gimbal-x, gimbal-y, gimbal-z, zoom,
// summary, sound, replay, replay-step, replay-stop, replay-position): 44 literal once (target among them), failure
// twice (exclusive), 12 through the templates turn-\(lower)-minus, turn-\(lower)-plus, gimbal-\(lower),
// inspect-gimbal-\(name); target is the new identifier of the level description Text(mirror.targetLabel).
// ExperienceRegistry.starlightSurveyors: examples: [schemaOneExample(), schemaTwoExample()].compactMap { $0 }
// release_check.py: UI_CHUNKS["h4"] = ["STSPlayUITests", "STSReplayUITests"]; "h4" in SERIAL_CHUNKS
// test_scripts.py: test_starlight_surveyors_ui_chunk pins the key once, its classes in no other chunk, no --parallel
```
