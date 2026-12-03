# Contracts: R03-G01-10 (proposals until implemented)

## Swift (package ExperiencesRound03)

```swift
// Scene target (pure)
public enum HarmonicHelixScenarios {
    public static let manifestSeed: UInt64            // 0
    public static let manifestRound: Int              // 3
    public static let acceptanceRows: Int             // 80
    public static let faultCases: Int                 // 50
    public static func manifest(for id: ExperienceID) -> ScenarioManifest?
    public static func scenarios() -> [Scenario]      // 141, in manifest order
}
extension HarmonicHelixExperienceCore {
    public static func schemaOneExample() -> ExperienceSnapshot?   // version 1, restores through the chain
}

// Experience target (iOS only)
public enum HarmonicHelixExperience {
    public static let id: ExperienceID?               // "r03-g01.harmonic-helix"
    @MainActor public static func make(id: ExperienceID, storage: ExperienceStorage, reduceMotion: Bool,
                                       reduceFlashing: Bool) -> any Experience
}
@MainActor final class HarmonicHelixPresenter: ExperiencePresenter {   // Core = HarmonicHelixExperienceCore
    init(reduceMotion: Bool, reduceFlashing: Bool)
    // setup / resize / draw(core, tier:) / teardown / shedCaches / describe / makeControls / probes / pointer /
    // cancelPointers; probes "level" (hh-NNN) and "solved" (true|false)
}
```

## Command line

```text
python3 scripts/check_package_manifest.py --experience r03-g01.harmonic-helix [--write] [--root <repo>]
  exit 0: "PASS: package manifest r03-g01.harmonic-helix: <n> files, curriculum <digest12>, 4 shader pins"
  exit 1: one "FAIL: changed|missing|unlisted <path>" (or "FAIL: <reason>") line per problem
python3 scripts/check_device_rows.py --experience r03-g01.harmonic-helix      (unchanged CLI and rules)
python3 scripts/harmonic_helix_regression.py --only package                   (new part)
release_check.py steps: package-manifest-r03-g01, device-rows-r03-g01
```
