# Contract: R02-G23-09

```swift
extension ErosionPainterExperienceCore {
    public static func schemaExamplePayload(version: Int) -> [String: Any]?   // 1 or 2
    public static func schemaExample(version: Int, seed: UInt64 = 2_529) -> MigrationExample?
    public static func schemaOneExample(seed: UInt64 = 2_529) -> MigrationExample?
    public static func schemaTwoExample(seed: UInt64 = 2_529) -> MigrationExample?
}
// Panel identifiers: experience.r02-g23.erosion-painter.<name> for the 55 names of
// ErosionPainterControls.identifierNames (actions, status, tutorial, failure, progress, message, column-minus, …,
// replay, replay-position, replay-step, replay-stop), each used once in the panel.
// ExperienceRegistry.myceliumArchitect: examples: [schemaOneExample(), schemaTwoExample()].compactMap { $0 }
// release_check.py: UI_CHUNKS["f4"] = ["EROPlayUITests", "EROReplayUITests"]; "f4" in SERIAL_CHUNKS
```
