# Contract: R02-G24-09

```swift
extension CrystalQuarryExperienceCore {
    public static func schemaExamplePayload(version: Int) -> [String: Any]?   // 1 or 2
    public static func schemaExample(version: Int, seed: UInt64 = 3_539) -> MigrationExample?
    public static func schemaOneExample(seed: UInt64 = 3_539) -> MigrationExample?
    public static func schemaTwoExample(seed: UInt64 = 3_539) -> MigrationExample?
}
// Panel identifiers: experience.r02-g24.crystal-quarry.<name> for the 51 names of
// CrystalQuarryControls.identifierNames (actions, status, tutorial, failure, progress, plan, message, preview,
// column-minus, …, summary, sound, replay, replay-step, replay-stop, replay-position), each used once in the panel.
// ExperienceRegistry.crystalQuarry: examples: [schemaOneExample(), schemaTwoExample()].compactMap { $0 }
// release_check.py: UI_CHUNKS["g4"] = ["CQPlayUITests", "CQReplayUITests"]; "g4" in SERIAL_CHUNKS
// test_scripts.py: test_crystal_quarry_ui_chunk pins the key once, its classes in no other chunk, no --parallel
```
