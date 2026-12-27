# Contract: `ColorVaultsExperience` additions (R03-G16-07, iOS only)

Proposed. Main actor; GL is touched only inside a draw with the context current.

```swift
// ColorVaultsLitDrawing.swift
extension ColorVaultsLitDrawing {                     // members of the class itself
    public func setClues(_ on: Bool)
    public func setCelebration(factor: Double)
}
// internal, for tests: private(set) var cluesOn: Bool (false), private(set) var celebrationFactor: Double (1)
```

- `setClues(true)` publishes the vault part in class 9 and the targets part in class 10, or in 11 and 12 while
  selected. The same value twice does nothing. The flat fallback draws no mark.
- `setCelebration` clamps to 1 … 2, 1 when not finite. Factor 1 writes the look's uniform bits.

```swift
// ColorVaultsGuideViews.swift
public typealias ColorVaultsLevelListView = LevelListView<VaultLevelRules>
public typealias ColorVaultsGuideView = GuidePanelView
extension GuidePanelView { convenience init() }       // internal; identifier prefix "cv"
```

## Shader surface (`ColorVaultsShaders`, internal)

```swift
static let vaultClueProgram: Int = 9
static let targetsClueProgram: Int = 10
static let vaultClueHighlightProgram: Int = 11
static let targetsClueHighlightProgram: Int = 12
static let cluePrograms: [Int] = [9, 10, 11, 12]
static let programOrder: [Int] = [5, 0, 9, 1, 2, 3, 10, 4, 6, 11, 7, 8, 12]
static func clueVariant(of program: Int) -> Int?       // 0→9, 3→10, 6→11, 8→12, else nil
static func isClueVariant(_ program: Int) -> Bool
static func highlightVariant(of program: Int) -> Int?  // adds 9→11, 10→12
static func baseProgram(of program: Int) -> Int        // adds 9, 11→0 and 10, 12→3
static func isHighlightVariant(_ program: Int) -> Bool // adds 11, 12
static func targetRoomFloats(_ level: ColorVaultsLevel) -> [Float]   // 44 floats, by VaultClueSet.beaconCentre
static func celebrationFactor(_ factor: Double) -> Double
@MainActor static func setTargetRooms(_ program: ShaderProgram, level: ColorVaultsLevel)
@MainActor static func setCelebration(_ program: ShaderProgram, look: VaultLook, variety: VaultVariety, factor: Double)
```

`highlightPrograms` keeps 6, 7, 8, so `isHighlightVariant` can no longer be `highlightPrograms.contains`. Three existing
bodies change with it: `partFragment` writes `#define CV_PROGRAM` from `baseProgram(of:)` for every variant, adds
`CV_CLUE` for a clue class and `CV_HIGHLIGHT` for a highlight class; `table` takes `cluePrograms` as well; and
`fragmentName(classIndex:)` names a clue class "color-vaults-<program>-clue.frag" or "…-clue-highlight.frag", so no two
classes share a name. The table and the unknown-class text cover 0 … 12.

```glsl
#ifdef CV_CLUE                       // only in classes 9 … 12
#include "vc/hueclue.glsl"           // includes vc/clue3d.glsl (vc_clueSurface) itself
#if CV_PROGRAM == 3
uniform vec4 u_targetRooms[11];      // x, beacon centre y, z, radius
#endif
// The room-relative clue point (`VaultClueSet.cluePoint`).
vec3 cv_cluePoint(vec3 world, vec3 centre, float cell);
// Coverage of a hue mark or of a star mark (leaks: crosshatch, else solid).
float cv_hueMark(vec3 world, vec3 n, vec3 centre, float radius, float hueStep);
float cv_starMark(vec3 world, vec3 n, vec3 centre, float radius, bool leaks);
#endif
```

`main` keeps `float mark = 0.0;` under `CV_CLUE`, sets it only inside the branches for a lit floor or a counted target,
and writes `linear *= 1.0 - 0.45 * mark;` after the highlight and before `cv_fitEncode`.

## Tests' probe lines

`PROBE uniform-vectors <class> <count>`, `PROBE mark-parity <case> <worst>`, `PROBE mark-contrast <still> <lowest
ratio>` (asserted ≥ 1.2, close still, lit depth-1 floors),
`PROBE cv-progress-digest <name> <hex>`, `PROBE still <id> <runtime> sha256=<hex>`. Host suites also print `PROBE
cv-sentence <level> <text>`, `PROBE cv-hint-solves <n>/100` and `PROBE cv-hint-targets <n>/100` (feedback) and
`PROBE first-view <passed>/<views>` (first view).
