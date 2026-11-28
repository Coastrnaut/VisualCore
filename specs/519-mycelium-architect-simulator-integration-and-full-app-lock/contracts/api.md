# Contract: R02-G22-09

```swift
extension MyceliumArchitectExperienceCore {
    public static func schemaExamplePayload(version: Int) -> [String: Any]?   // 1 or 2
    public static func schemaExample(version: Int, seed: UInt64 = 2_519) -> MigrationExample?
    public static func schemaOneExample(seed: UInt64 = 2_519) -> MigrationExample?
    public static func schemaTwoExample(seed: UInt64 = 2_519) -> MigrationExample?
}
// Panel identifiers: experience.r02-g22.mycelium-architect.<name> for the 56 names of
// MyceliumArchitectControls.identifierNames (actions, status, tutorial, failure, progress, message, column-minus, …,
// replay, replay-position, replay-step, replay-stop, explanation), each used once in the panel.
// ExperienceRegistry.myceliumArchitect: examples: [schemaOneExample(), schemaTwoExample()].compactMap { $0 }
// release_check.py: UI_CHUNKS["e4"] = ["MYCPlayUITests", "MYCReplayUITests"]; "e4" in SERIAL_CHUNKS
```
