# API contract: R02-G25-03 (StarlightSurveyorsCore presentation and StarlightSurveyorsExperience)

Every new public name carries `///` documentation. Modelled one for one on feature 533's contract. The kernel already
declares `StarlightSurveyorsCamera` (camera coordinates) and `StarlightSurveyorsEdge`; the presentation names below do
not reuse them.

```swift
public enum StarlightSurveyorsPalette { /* the 26 named colours of clarification Q2 as Vec4 */
    public static let hex: [String] }                    // ["#03050C", "#10162B", "#E9E4F7", "#D4A443", "#0B1022"]
public struct StarlightSurveyorsTier: Sendable, Equatable, Hashable { public let name: String; public let index: Int
    public let ringSegments, ringSides, tubeSegments, tubeSides, sparkle, dust, glowShells: Int
    public let starDetail: Bool                          // falloff, rays and twinkle (level-0, level-1)
    public static let all: [StarlightSurveyorsTier]; public static func of(_ index: Int) -> StarlightSurveyorsTier }
public struct StarlightSurveyorsSceneSnapshot: Sendable, Equatable {
    public let level: StarlightSurveyorsLevel; public let stage: StarlightSurveyorsStage
    public let pose: StarlightSurveyorsPose; public let locks: [StarlightSurveyorsPose]
    public let report: StarlightSurveyorsReport; public let failure: StarlightSurveyorsFailure?
    public let sky: [StarlightSurveyorsCamera]           // every star at the current pose, the kernel's sky
    public let actionsLeft: Int; public let budget: Int; public let levelNumber: Int
    public let crystalFraction: Double; public let time: Double
    public init(play: StarlightSurveyorsPlay, crystalFraction: Double, levelNumber: Int, time: Double)
    public var isWon: Bool { get }
    public var isCommitted: Bool { get }                 // stage won, failed or result
    public var drawnPairs: [StarlightSurveyorsPairReport] { get }  // preview while playing; every locked checkpoint's
                                                                   // pairs after a commit
    public var ghostPairs: [StarlightSurveyorsPairReport] { get }  // locked checkpoints' pairs while playing
    public func isHeld(lens: Int) -> Bool                // a drawn pair with this lens is inside it (kernel verdict)
    public func skyPosition(star: Int) -> (u: StarlightSurveyorsFraction, v: StarlightSurveyorsFraction)?
                                                         // plain or bright star: the kernel's law on `sky`, research R3
    public func constellationLines(checkpoint: Int) -> [(Int, Int)] }   // pair indices, Q2
public struct StarlightSurveyorsViewCamera: Sendable, Equatable { public let eye, target: SIMD3<Double>
    public let fovY, aspect, near, far: Double; public let view, projection, viewProjection: Mat4 }
public struct StarlightSurveyorsReferencePoint: Sendable, Equatable {
    public enum Kind: Int, Sendable, CaseIterable {
        case designatedStar, brightStar, plainStar, lensPoint, bezelPoint, plateCorner, pip, actionsBar, gaugeMargin }
    public let kind: Kind; public let index: Int; public let centre: SIMD3<Double> }
public enum StarlightSurveyorsSceneGeometry {
    public static let centre: SIMD3<Double>              // O = (0, 0, 1.0)
    public static let ringRadii: [Double]                // 1.06, 0.96, 0.86 (outer z, middle y, inner x)
    public static let ringTube, rayTube, anchorRadius: Double     // 0.025, 0.006, 1.4
    public static let bezelInner, bezelOuter, lensLineWidth: Double // 0.74, 0.80, 0.008
    public static let eye, lookAt, boxLow, boxHigh: SIMD3<Double>  // (0, −5.6, 0.9), (0, 0, 0.7), box of Q1
    public static let aspectRange: ClosedRange<Double>   // 0.4 … 2.5
    public static func scene(_ kernel: SIMD3<Double>) -> SIMD3<Double>   // the transform adapter (x, y, z) → (x, z, y)
    public static func platePoint(u: StarlightSurveyorsFraction, v: StarlightSurveyorsFraction) -> SIMD3<Double>
                                                         // (0.5·u, −0.004, 1.0 + 0.5·v)
    public static func lensCentre(_ lens: StarlightSurveyorsLens) -> SIMD3<Double>   // (0.5·Lx/256, ·, 1 + 0.5·Ly/256)
    public static func lensRadius(_ lens: StarlightSurveyorsLens) -> Double          // 0.5·r/256
    public static func anchor(_ star: StarlightSurveyorsStar) -> SIMD3<Double>       // O + 1.4·ŵ
    public static func ringRotation(_ ring: Int, pose: StarlightSurveyorsPose) -> [[Double]]
                                                         // Rz, Rz·Ry, Rz·Ry·Rx from the kernel's sine table
    public static func camera(aspect: Double) -> StarlightSurveyorsViewCamera
    public static func referencePoints(_ snapshot: StarlightSurveyorsSceneSnapshot)
        -> [StarlightSurveyorsReferencePoint]
    public static func instrument(_ snapshot: StarlightSurveyorsSceneSnapshot, tier: StarlightSurveyorsTier) -> Mesh
    public static func sprites(_ snapshot: StarlightSurveyorsSceneSnapshot, tier: StarlightSurveyorsTier,
                               camera: StarlightSurveyorsViewCamera) -> Mesh
    public static func glow(_ snapshot: StarlightSurveyorsSceneSnapshot, tier: StarlightSurveyorsTier) -> Mesh
    public static func drawCalls(_ tier: StarlightSurveyorsTier) -> Int }  // 3, 3, 2
public enum StarlightSurveyorsShaders {
    public static let instrumentVertex, instrumentFragment, spriteVertex, spriteFragment: String
    public static let glowVertex, glowFragment: String
    public static let uniformSlots: [String: Int] }      // instrument 8, sprites 7, glow 8 (≤ 16)
public enum StarlightSurveyorsExperienceRule {
    public static let notWhole: String                   // "r02-g25.not-whole"
    public static let step: String }                     // "r02-g25.step"
public enum StarlightSurveyorsRestoreRefusal: Error, Equatable, Sendable { /* damaged payload, level, trace */ }
public struct StarlightSurveyorsExperienceCore: ExperienceCore, Equatable {   // the shared contract (as Crystal Quarry)
    public static let experienceID: String              // "r02-g25.starlight-surveyors"
    public static let digestDomain: String              // "r02-g25.starlight-surveyors.v1"
    public static let schemaVersion: Int                 // 1
    public static let actionIDs: [String]                // gimbal.turn, zoom.step, checkpoint.lock,
                                                         // checkpoint.unlock, alignment.commit, play.undo,
                                                         // play.redo, level.next
    public static let axisRange: ClosedRange<Int>        // 0 … 2 (x, y, z)
    public static let stepRange: ClosedRange<Int>        // −1 … 1 (0 refused with r02-g25.step)
    public static let crystalSeconds: Double             // 0.5
    public static var qualityTiers: Int { get }          // 3; names level-0 … level-2 in qualityProfile
    public private(set) var levelNumber: Int; public private(set) var play: StarlightSurveyorsPlay
    public static let certifiedCandidates: [Int]         // each R02-G25-02 witness's `skipped`, copied at
                                                         // implementation
    public func crystalFraction(time: Double, reduceMotion: Bool) -> Double   // research R11
    public mutating func noteShown(time: Double)         // sets committedAt after the first won snapshot
    public func snapshot(time: Double, reduceMotion: Bool) -> StarlightSurveyorsSceneSnapshot
    public var snapshotForRendering: StarlightSurveyorsSceneSnapshot { get } }  // time 0, f = 1 when won
// Experience (iOS): StarlightSurveyorsExperience (id, factory make(id:storage:reduceMotion:reduceFlashing:)), and,
// internal as at feature 533: StarlightSurveyorsPresenter (probes(_:), qualityLevels, tierLog, fallbackReason),
// StarlightSurveyorsInstrumentScene (three programs, unlit fallback), StarlightSurveyorsControls (labelled panel).
```

Kernel and content names used (features 541 and 542, read 2026-11-29): `StarlightSurveyorsPlay` (`level`, `stage`,
`pose`, `locks`, `actionsSpent`, `actionsLeft`, `report`, `failure`, `records`, `fingerprint`, `canUndo`, `canRedo`,
`handle(_:)`, `apply(_:expecting:)`, `undo()`, `redo()`, `replay(level:records:)`), `StarlightSurveyorsAction`
(`turn`, `zoom`, `lock`, `unlock`, `commit`), `StarlightSurveyorsAxis`, `StarlightSurveyorsStep` (`down` −1, `up` 1),
`StarlightSurveyorsStage`, `StarlightSurveyorsSky` (`scale`, `sine(_:)`, `cosine(_:)`, `basis(_:)`, `camera(_:basis:)`,
`report(_:pose:locks:)`), `StarlightSurveyorsReport`, `StarlightSurveyorsCheckpointReport`,
`StarlightSurveyorsPairReport`, `StarlightSurveyorsGlare`, `StarlightSurveyorsFailure` (`code`),
`StarlightSurveyorsFraction`, `StarlightSurveyorsError.reasonCode`, the level's `starDescription`,
`lensDescription`, `pairDescription`, `failureDescription` and `progressDescription`;
`StarlightSurveyorsCatalog.levels()` and `digest(_:)`, pinned catalog digest
`c96489928486697434c08de96a6e22bfac4267aa47fdb4d39cd6c81ae3696e53`, `StarlightSurveyorsManifest.entries`,
`StarlightSurveyorsGeneratedLevel` (`level`, `solution.actions`, `skipped`) and the internal
`StarlightSurveyorsGenerator.attempt(_:index:previous:profile:)` (same module). The pinned catalog digest is copied
into the registration's content facts at implementation.

## Names expected beyond this listing (to be recorded at convergence, as feature 533's)

- The adapter's further constants (`levelNumbers`, `wonCode`, `failedCode`), state (`openingNumber`, `qualityTier`,
  `renderTier`, `committedAt`, `crystalSettled`), functions (`levelNumber(forSeed:)`, `level(number:)`,
  `generated(number:)`, `certify(_:index:)`, `freshPlay(of:)`, `opening(number:)`, `setQualityTier(_:)`) and the
  scenario statics, as Crystal Quarry's adapter exposed at R02-G24-03.
- `StarlightSurveyorsElement` (with `Kind`), `StarlightSurveyorsColouredMesh`, `StarlightSurveyorsMaterial`,
  `StarlightSurveyorsSceneGeometry.paintOrder(_:)`, `instrumentPart(_:tier:)`, `spritePart(_:tier:camera:)`,
  `glowPart(_:tier:)`, `fallback(_:)`, `actionsBar(_:_:)`, `pip(_:_:)`, `decorationPoints(_:tier:)`,
  `project(_:camera:)` and the backdrop helpers: the scene, the fallback renderer and the frame checks use them.
- `StarlightSurveyorsShaders`' instrument, sprite and glow uniform lists, palette constants, tuning constants,
  `StarlightSurveyorsShaderMaterial` and `glowGain(gain:limit:)`: the scene and the shader-source tests use them.

## Names added beyond the contract (convergence, T-R02G2503-014)

- `StarlightSurveyorsExperienceCore`'s conformance members to the shared experience-core protocol
  (`StarlightSurveyorsExperienceCore.swift`): `controls`, `migrations`, `outcome`, `prepare`, `restore`,
  `snapshotPayload`, `writeDigest`; the host calls them.
- `StarlightSurveyorsExperienceCore`'s scenario and acceptance-table statics and `AcceptanceFamily`
  (`StarlightSurveyorsScenarios.swift`): `AcceptanceFamily`, `acceptanceAreas`, `acceptanceCommand`,
  `acceptanceCommands`, `acceptanceConditions`, `acceptanceEntries`, `acceptanceFamily`, `acceptanceFamilySize`,
  `acceptanceIllegal`, `acceptanceLevel`, `acceptanceLevels`, `acceptanceName`, `acceptanceRowID`, `acceptanceRows`,
  `acceptanceScenarios`, `acceptanceTitle`, `certifiedActions`, `commitFailsEntries`, `completionEntries`,
  `expectedDigest`, `fixtures`, `heroEntries`, `inputActions`, `inputEntries`, `manifest`, `manifestRound`,
  `manifestSeed`, `nextLevel`, `played`, `playthroughEntries`, `playthroughLevels`, `probeAction`, `rejectionEntries`,
  `secondAction`, `seed`, `undoRedoEntries`, `winningEntries`; the scenario manifest, the acceptance rows and their
  tests use them.
- `StarlightSurveyorsSceneGeometry`'s backdrop, bezel, particle and fit constants and `StarlightSurveyorsElement`'s
  initializer and predicates (`StarlightSurveyorsSceneGeometry.swift`): `backdropAspects`, `backdropCentre`,
  `backdropColour`, `backdropDistance`, `backdropHalf`, `backdropHeight`, `bezelMiddle`, `dustHalf`, `fitMargin`,
  `isHiddenByPlate`, `isInstrument`, `isSprite`, `item`, `mesh`, `sparkleHalf`; the scene, the fallback and the frame
  checks use them.
- the palette colours of `StarlightSurveyorsPalette` (`StarlightSurveyorsSceneSnapshot.swift`): `actionsLit`,
  `actionsUnlit`, `brightHalo`, `broken`, `gaugePlate`, `gold`, `goldDeep`, `goldHighlight`, `inkHigh`, `inkLow`,
  `lensHeld`, `lensRing`, `pearl`, `pearlRay`, `plateRim`, `skyProjection`, `stardust`, `tick`, `zoomLit`, `zoomUnlit`;
  the geometry, the generated shader palette and the colour tests use them.
- `StarlightSurveyorsShaders`' uniform names, attribute list, palette and tuning constants and `wonLight`
  (`StarlightSurveyorsShaders.swift`): `attributes`, `backdropColour`, `blazeMax`, `blazed`, `brokenOffset`,
  `chevronHalf`, `constantName`, `constellationDim`, `crossArm`, `crystalUniform`, `dashDuty`, `detailUniform`,
  `diamondBand`, `dotRadius`, `dotSpacing`, `dustAlpha`, `dustDrift`, `dustRate`, `facetShade`, `ghostDots`, `glowCore`,
  `glowGainUniform`, `glowLimitUniform`, `glowUniforms`, `glowWeight`, `goldColour`, `haloInner`, `highlightPower`,
  `highlightStrength`, `instrumentUniforms`, `lensDashLit`, `lensDashes`, `lightDirection`, `markFeather`,
  `maxGlowGain`, `maxMaterial`, `maxUniformVec`, `motionUniform`, `mvpUniform`, `paletteConstants`, `pulsePeriod`,
  `pulseRate`, `pulseStrength`, `pulseWidth`, `rayLevel`, `rayPlaying`, `rayWidth`, `ringHalf`, `ringRadiance`,
  `sparkleArm`, `sparkleRate`, `spriteUniforms`, `starCore`, `starVolume`, `timeUniform`, `timeWrap`, `twinkleRate`,
  `uniformNames`, `valueScale`, `versionLine`, `wonLight`, `wonUniform`; the instrument scene binds them and the
  shader-source tests check them.
