// swift-tools-version: 6.0
// ExperiencesRound03 — feature R03-G01-01 (Auto-Creator.md section 16). The round-three game experiences of the one
// app (R03-G01 … R03-G25), premium under the shared purchase controller, one group of targets per experience:
//   <Name>Core         the game's pure rules, levels and solver (host-testable: `swift test` runs on macOS)
//   <Name>Experience   the adapter, scene, shaders and controls (added by each game's later features; simulator-tested)
//   ...Tests           their tests
// The app links an experience only at its integration gate X-<code>.
import PackageDescription

let visualCore = "VisualCore"

let package = Package(
    name: "ExperiencesRound03",
    platforms: [.iOS("26.0"), .macOS("15.0")],
    products: [
        // R03-G01-01: Harmonic Helix's rule kernel (integrated at X-R03-G01).
        .library(name: "HarmonicHelixCore", targets: ["HarmonicHelixCore"]),
        // R03-G01-04: the pure scene compiler and the iOS geometry drawing (integrated at X-R03-G01).
        .library(name: "HarmonicHelixScene", targets: ["HarmonicHelixScene"]),
        .library(name: "HarmonicHelixExperience", targets: ["HarmonicHelixExperience"]),
        // R03-G02-01: Ripple Clockwork's rule kernel (linked into the app from R03-G02-10).
        .library(name: "RippleClockworkCore", targets: ["RippleClockworkCore"]),
        // R03-G02-04: the pure scene compiler and the iOS geometry drawing.
        .library(name: "RippleClockworkScene", targets: ["RippleClockworkScene"]),
        .library(name: "RippleClockworkExperience", targets: ["RippleClockworkExperience"]),
        // R03-G03-01: Prism Symphony's rule kernel (levels, hue field, play, puzzle contract).
        .library(name: "PrismSymphonyCore", targets: ["PrismSymphonyCore"]),
        // R03-G03-04: the pure scene compiler and the iOS geometry drawing.
        .library(name: "PrismSymphonyScene", targets: ["PrismSymphonyScene"]),
        .library(name: "PrismSymphonyExperience", targets: ["PrismSymphonyExperience"]),
        // R03-G04-01: Harmonic Archipelago's rule kernel (levels, standing-wave bridges, play, puzzle contract).
        .library(name: "HarmonicArchipelagoCore", targets: ["HarmonicArchipelagoCore"]),
        // R03-G04-04: the scene compiler and the GL drawing of a level at a setting, tick and tier.
        .library(name: "HarmonicArchipelagoScene", targets: ["HarmonicArchipelagoScene"]),
        .library(name: "HarmonicArchipelagoExperience", targets: ["HarmonicArchipelagoExperience"]),
        // R03-G05-01: Color Alchemy Spires' rule kernel (levels, beam tracing by height, play, puzzle contract).
        .library(name: "ColorAlchemySpiresCore", targets: ["ColorAlchemySpiresCore"]),
        // R03-G05-04: the scene compiler and the GL drawing of a level at its stacks and tier.
        .library(name: "ColorAlchemySpiresScene", targets: ["ColorAlchemySpiresScene"]),
        .library(name: "ColorAlchemySpiresExperience", targets: ["ColorAlchemySpiresExperience"]),
        // R03-G06-01: Gradient Locksmith's rule kernel (lock levels, geared wheel turns, pins and seams, play, puzzle
        // contract).
        .library(name: "GradientLocksmithCore", targets: ["GradientLocksmithCore"]),
        // R03-G06-04: Gradient Locksmith's scene compiler and its GL drawing.
        .library(name: "GradientLocksmithScene", targets: ["GradientLocksmithScene"]),
        .library(name: "GradientLocksmithExperience", targets: ["GradientLocksmithExperience"]),
        // R03-G07-01: Bessel Fountain's rule kernel (basin levels, drum-mode slots, crowns, lids and pump, play,
        // puzzle contract).
        .library(name: "BesselFountainCore", targets: ["BesselFountainCore"]),
        .library(name: "BesselFountainScene", targets: ["BesselFountainScene"]),
        .library(name: "BesselFountainExperience", targets: ["BesselFountainExperience"]),
        .library(name: "PhasePrismCore", targets: ["PhasePrismCore"]),
        // R03-G08-04: Phase Prism's scene compiler and its GL drawing.
        .library(name: "PhasePrismScene", targets: ["PhasePrismScene"]),
        .library(name: "PhasePrismExperience", targets: ["PhasePrismExperience"]),
        .library(name: "PolarWaveglassCore", targets: ["PolarWaveglassCore"]),
        // R03-G09-04: Polar Waveglass's scene compiler and its GL drawing.
        .library(name: "PolarWaveglassScene", targets: ["PolarWaveglassScene"]),
        .library(name: "PolarWaveglassExperience", targets: ["PolarWaveglassExperience"]),
        // R03-G10-01: Standing Wave Garden's rule kernel (integrated at X-R03-G10).
        .library(name: "StandingWaveGardenCore", targets: ["StandingWaveGardenCore"]),
        // R03-G10-04: Standing Wave Garden's scene compiler and its GL drawing.
        .library(name: "StandingWaveGardenScene", targets: ["StandingWaveGardenScene"]),
        .library(name: "StandingWaveGardenExperience", targets: ["StandingWaveGardenExperience"]),
        // R03-G11-01: Sinewave Sculptor's rule kernel (integrated at X-R03-G11).
        .library(name: "SinewaveSculptorCore", targets: ["SinewaveSculptorCore"]),
        // R03-G12-01: Neon Mosaic Route's rule kernel (integrated at X-R03-G12).
        .library(name: "NeonMosaicRouteCore", targets: ["NeonMosaicRouteCore"]),
        // R03-G13-01: Spectrum Garden's rule kernel (integrated at X-R03-G13).
        .library(name: "SpectrumGardenCore", targets: ["SpectrumGardenCore"]),
        // R03-G14-01: Surface Sonata's rule kernel (integrated at X-R03-G14).
        .library(name: "SurfaceSonataCore", targets: ["SurfaceSonataCore"]),
        // R03-G15-01: Interference Orchard's rule kernel (integrated at X-R03-G15).
        .library(name: "InterferenceOrchardCore", targets: ["InterferenceOrchardCore"]),
        // R03-G16-01: Color Vaults' rule kernel (integrated at X-R03-G16).
        .library(name: "ColorVaultsCore", targets: ["ColorVaultsCore"]),
        // R03-G16-04: Color Vaults' scene compiler and its GL drawing.
        .library(name: "ColorVaultsScene", targets: ["ColorVaultsScene"]),
        .library(name: "ColorVaultsExperience", targets: ["ColorVaultsExperience"]),
        // R03-G17-01: Photon Orchard's rule kernel (integrated at X-R03-G17).
        .library(name: "PhotonOrchardCore", targets: ["PhotonOrchardCore"]),
        // R03-G17-04: Photon Orchard's scene compiler and its GL drawing.
        .library(name: "PhotonOrchardScene", targets: ["PhotonOrchardScene"]),
        .library(name: "PhotonOrchardExperience", targets: ["PhotonOrchardExperience"]),
        // R03-G18-01: Wavefront Weaver's rule kernel (integrated at X-R03-G18).
        .library(name: "WavefrontWeaverCore", targets: ["WavefrontWeaverCore"]),
        // R03-G18-04: Wavefront Weaver's scene compiler and its GL drawing.
        .library(name: "WavefrontWeaverScene", targets: ["WavefrontWeaverScene"]),
        .library(name: "WavefrontWeaverExperience", targets: ["WavefrontWeaverExperience"]),
        // R03-G19-01: Pendulum Timeglass's rule kernel (integrated at X-R03-G19).
        .library(name: "PendulumTimeglassCore", targets: ["PendulumTimeglassCore"]),
        // R03-G19-04: Pendulum Timeglass's scene compiler and its GL drawing.
        .library(name: "PendulumTimeglassScene", targets: ["PendulumTimeglassScene"]),
        .library(name: "PendulumTimeglassExperience", targets: ["PendulumTimeglassExperience"]),
        // R03-G20-01: Time-Lock Labyrinth's rule kernel (integrated at X-R03-G20).
        .library(name: "TimeLockLabyrinthCore", targets: ["TimeLockLabyrinthCore"]),
        // R03-G20-04: Time-Lock Labyrinth's scene compiler and its GL drawing.
        .library(name: "TimeLockLabyrinthScene", targets: ["TimeLockLabyrinthScene"]),
        .library(name: "TimeLockLabyrinthExperience", targets: ["TimeLockLabyrinthExperience"]),
        // R03-G21-01: Phase Garden's rule kernel (integrated at X-R03-G21).
        .library(name: "PhaseGardenCore", targets: ["PhaseGardenCore"]),
        // R03-G21-04: Phase Garden's scene compiler.
        .library(name: "PhaseGardenScene", targets: ["PhaseGardenScene"]),
        .library(name: "PhaseGardenExperience", targets: ["PhaseGardenExperience"]),
        // R03-G22-01: Moire Observatory's rule kernel (integrated at X-R03-G22).
        .library(name: "MoireObservatoryCore", targets: ["MoireObservatoryCore"]),
        // R03-G22-04: Moire Observatory's scene compiler and its GL drawing.
        .library(name: "MoireObservatoryScene", targets: ["MoireObservatoryScene"]),
        .library(name: "MoireObservatoryExperience", targets: ["MoireObservatoryExperience"]),
        // R03-G23-01: Aurora Geode's rule kernel (integrated at X-R03-G23).
        .library(name: "AuroraGeodeCore", targets: ["AuroraGeodeCore"]),
        // R03-G23-04: Aurora Geode's scene compiler and its GL drawing.
        .library(name: "AuroraGeodeScene", targets: ["AuroraGeodeScene"]),
        .library(name: "AuroraGeodeExperience", targets: ["AuroraGeodeExperience"]),
        // R03-G24-01: Snowflake Foundry's rule kernel (integrated at X-R03-G24).
        .library(name: "SnowflakeFoundryCore", targets: ["SnowflakeFoundryCore"]),
        // R03-G24-04: Snowflake Foundry's scene compiler and its GL drawing.
        .library(name: "SnowflakeFoundryScene", targets: ["SnowflakeFoundryScene"]),
        .library(name: "SnowflakeFoundryExperience", targets: ["SnowflakeFoundryExperience"]),
        // R03-G25-01: Geode Locksmith's rule kernel (integrated at X-R03-G25).
        .library(name: "GeodeLocksmithCore", targets: ["GeodeLocksmithCore"]),
        // R03-G25-04: Geode Locksmith's scene compiler and its GL drawing.
        .library(name: "GeodeLocksmithScene", targets: ["GeodeLocksmithScene"]),
        .library(name: "GeodeLocksmithExperience", targets: ["GeodeLocksmithExperience"]),
    ],
    dependencies: [
        .package(name: visualCore, path: "../VisualCore"),
        .package(name: "VisualCoreRendering", path: "../VisualCoreRendering"),
    ],
    targets: [
        // R03-G25-01: Geode Locksmith's pure rule kernel on the shared hexagonal cell, half-space query, puzzle
        // contract and product search.
        .target(name: "GeodeLocksmithCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "GeodeLocksmith/Core",
                resources: [.copy("Resources/GeodeLocksmithCurriculum.json")]),
        .testTarget(name: "GeodeLocksmithCoreTests",
                    dependencies: ["GeodeLocksmithCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore)],
                    path: "GeodeLocksmith/CoreTests"),
        // R03-G25-04: Geode Locksmith's scene compiler (pure: snapshot, records, digests, cache).
        .target(name: "GeodeLocksmithScene",
                dependencies: ["GeodeLocksmithCore",
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "GeodeLocksmith/Scene"),
        // R03-G25-04: Geode Locksmith's scene tests and probe.
        .testTarget(name: "GeodeLocksmithSceneTests",
                    dependencies: ["GeodeLocksmithScene", "GeodeLocksmithCore",
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore)],
                    path: "GeodeLocksmith/SceneTests"),
        // R03-G25-04: draws a scene of Geode Locksmith through the shared GL path (iOS only; empty on macOS).
        .target(name: "GeodeLocksmithExperience",
                dependencies: ["GeodeLocksmithScene", "GeodeLocksmithCore",
                               .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore)],
                path: "GeodeLocksmith/Experience"),
        .testTarget(name: "GeodeLocksmithExperienceTests",
                    dependencies: ["GeodeLocksmithExperience", "GeodeLocksmithScene", "GeodeLocksmithCore",
                                   .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "GeodeLocksmith/ExperienceTests"),
        // R03-G24-01: Snowflake Foundry's pure rule kernel on the shared half-space query, puzzle contract and product
        // search.
        .target(name: "SnowflakeFoundryCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "SnowflakeFoundry/Core",
                resources: [.copy("Resources/SnowflakeFoundryCurriculum.json")]),
        .testTarget(name: "SnowflakeFoundryCoreTests",
                    dependencies: ["SnowflakeFoundryCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore)],
                    path: "SnowflakeFoundry/CoreTests"),
        // R03-G24-04: Snowflake Foundry's scene compiler on the shared hexagonal layout, and its GL drawing.
        .target(name: "SnowflakeFoundryScene",
                dependencies: ["SnowflakeFoundryCore",
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "SnowflakeFoundry/Scene"),
        .testTarget(name: "SnowflakeFoundrySceneTests",
                    dependencies: ["SnowflakeFoundryScene", "SnowflakeFoundryCore",
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore)],
                    path: "SnowflakeFoundry/SceneTests"),
        .target(name: "SnowflakeFoundryExperience",
                dependencies: ["SnowflakeFoundryScene", "SnowflakeFoundryCore",
                               .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore)],
                path: "SnowflakeFoundry/Experience"),
        .testTarget(name: "SnowflakeFoundryExperienceTests",
                    dependencies: ["SnowflakeFoundryExperience", "SnowflakeFoundryScene", "SnowflakeFoundryCore",
                                   .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "SnowflakeFoundry/ExperienceTests"),
        // R03-G23-01: Aurora Geode's pure rule kernel on the shared half-space ray query, puzzle contract and product search.
        .target(name: "AuroraGeodeCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "AuroraGeode/Core",
                resources: [.copy("Resources/AuroraGeodeCurriculum.json")]),
        .testTarget(name: "AuroraGeodeCoreTests",
                    dependencies: ["AuroraGeodeCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore)],
                    path: "AuroraGeode/CoreTests"),
        // R03-G23-04: Aurora Geode's scene compiler (pure: snapshot, records, digests, cache).
        .target(name: "AuroraGeodeScene",
                dependencies: ["AuroraGeodeCore",
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G23-05: the shared lighting, tick blend, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore)],
                path: "AuroraGeode/Scene"),
        // R03-G23-04: Aurora Geode's scene tests and probe.
        .testTarget(name: "AuroraGeodeSceneTests",
                    dependencies: ["AuroraGeodeScene", "AuroraGeodeCore",
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G23-05: the shared lighting, tick blend, glow and governor types.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "AuroraGeode/SceneTests",
                    resources: [.copy("Fixtures")]),
        // R03-G23-04: draws a scene of Aurora Geode through the shared GL path (iOS only; empty on macOS).
        .target(name: "AuroraGeodeExperience",
                dependencies: ["AuroraGeodeScene", "AuroraGeodeCore",
                               .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G23-06: the shared input view and rows of buttons (iOS only).
                               .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G23-05: the shared emissive glow (iOS only).
                               .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G23-05: the shared lighting, tick blend, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore)],
                path: "AuroraGeode/Experience"),
        .testTarget(name: "AuroraGeodeExperienceTests",
                    dependencies: ["AuroraGeodeExperience", "AuroraGeodeScene", "AuroraGeodeCore",
                                   .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   // R03-G23-06: the shared input view and rows of buttons (iOS only).
                                   .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   // R03-G23-05: the shared emissive glow (iOS only).
                                   .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   // R03-G23-05: the shared lighting, tick blend, glow and governor types.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "AuroraGeode/ExperienceTests"),
        // R03-G22-01: Moire Observatory's pure rule kernel on the shared ring turns, puzzle contract and product search.
        .target(name: "MoireObservatoryCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "MoireObservatory/Core",
                resources: [.copy("Resources/MoireObservatoryCurriculum.json")]),
        .testTarget(name: "MoireObservatoryCoreTests",
                    dependencies: ["MoireObservatoryCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore)],
                    path: "MoireObservatory/CoreTests"),
        // R03-G22-04: Moire Observatory's scene compiler (pure: snapshot, records, digests, cache).
        .target(name: "MoireObservatoryScene",
                dependencies: ["MoireObservatoryCore",
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G22-05: the shared lighting, tick blend, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore)],
                path: "MoireObservatory/Scene"),
        // R03-G22-04: Moire Observatory's scene tests and probe.
        .testTarget(name: "MoireObservatorySceneTests",
                    dependencies: ["MoireObservatoryScene", "MoireObservatoryCore",
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G22-05: the shared lighting, tick blend, glow and governor types.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "MoireObservatory/SceneTests",
                    resources: [.copy("Fixtures")]),
        // R03-G22-04: draws a scene of Moire Observatory through the shared GL path (iOS only; empty on macOS).
        .target(name: "MoireObservatoryExperience",
                dependencies: ["MoireObservatoryScene", "MoireObservatoryCore",
                               .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G22-06: the shared input view and slot strip (iOS only).
                               .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G22-05: the shared emissive glow (iOS only).
                               .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G22-05: the shared lighting, tick blend, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore)],
                path: "MoireObservatory/Experience"),
        .testTarget(name: "MoireObservatoryExperienceTests",
                    dependencies: ["MoireObservatoryExperience", "MoireObservatoryScene", "MoireObservatoryCore",
                                   .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   // R03-G22-06: the shared input view and slot strip (iOS only).
                                   .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   // R03-G22-05: the shared emissive glow (iOS only).
                                   .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   // R03-G22-05: the shared lighting, tick blend, glow and governor types.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "MoireObservatory/ExperienceTests"),
        // R03-G21-01: Phase Garden's pure rule kernel on the shared ring turns, puzzle contract and product search.
        .target(name: "PhaseGardenCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "PhaseGarden/Core",
                resources: [.copy("Resources/PhaseGardenCurriculum.json")]),
        .testTarget(name: "PhaseGardenCoreTests",
                    dependencies: ["PhaseGardenCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore)],
                    path: "PhaseGarden/CoreTests"),
        // R03-G21-04: Phase Garden's scene compiler (pure: snapshot, records, digests, cache).
        .target(name: "PhaseGardenScene",
                dependencies: ["PhaseGardenCore",
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G21-05: the shared lighting, tick blend, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore)],
                path: "PhaseGarden/Scene"),
        // R03-G21-04: Phase Garden's scene tests and probe.
        .testTarget(name: "PhaseGardenSceneTests",
                    dependencies: ["PhaseGardenScene", "PhaseGardenCore",
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G21-05: the shared lighting, tick blend, glow and governor types.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "PhaseGarden/SceneTests",
                    resources: [.copy("Fixtures")]),
        // R03-G21-04: draws a Phase Garden scene through the shared GL path (iOS only; empty on macOS).
        .target(name: "PhaseGardenExperience",
                dependencies: ["PhaseGardenScene", "PhaseGardenCore",
                               .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G21-06: the shared input view and the two puzzle strips (iOS only).
                               .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G21-05: the shared emissive glow (iOS only).
                               .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G21-05: the shared lighting, tick blend, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore)],
                path: "PhaseGarden/Experience"),
        .testTarget(name: "PhaseGardenExperienceTests",
                    dependencies: ["PhaseGardenExperience", "PhaseGardenScene", "PhaseGardenCore",
                                   .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   // R03-G21-06: the shared input view and the two puzzle strips (iOS only).
                                   .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   // R03-G21-05: the shared emissive glow (iOS only).
                                   .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   // R03-G21-05: the shared lighting, tick blend, glow and governor types.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "PhaseGarden/ExperienceTests"),
        // R03-G20-01: Time-Lock Labyrinth's pure rule kernel on the shared shuttle step, body contact and cell grid.
        .target(name: "TimeLockLabyrinthCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "TimeLockLabyrinth/Core",
                resources: [.copy("Resources/TimeLockLabyrinthCurriculum.json")]),
        .testTarget(name: "TimeLockLabyrinthCoreTests",
                    dependencies: ["TimeLockLabyrinthCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore)],
                    path: "TimeLockLabyrinth/CoreTests"),
        // R03-G20-04: Time-Lock Labyrinth's scene compiler (pure: snapshot, records, digests, cache).
        .target(name: "TimeLockLabyrinthScene",
                dependencies: ["TimeLockLabyrinthCore",
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G20-05: the shared lighting, echo trail, tick blend, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore)],
                path: "TimeLockLabyrinth/Scene"),
        // R03-G20-04: Time-Lock Labyrinth's scene tests and probe.
        .testTarget(name: "TimeLockLabyrinthSceneTests",
                    dependencies: ["TimeLockLabyrinthScene", "TimeLockLabyrinthCore",
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G20-05: the same shared types and the projected coverage of the test support.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "TimeLockLabyrinth/SceneTests",
                    resources: [.copy("Fixtures")]),
        // R03-G20-04: draws a Time-Lock Labyrinth scene through the shared GL path (iOS only; empty on macOS).
        .target(name: "TimeLockLabyrinthExperience",
                dependencies: ["TimeLockLabyrinthScene", "TimeLockLabyrinthCore",
                               .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G20-06: the shared input view and slot strip (iOS only).
                               .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G20-05: the shared emissive glow (iOS only).
                               .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G20-05: the shared lighting, echo trail, tick blend, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore)],
                path: "TimeLockLabyrinth/Experience"),
        // R03-G20-04: the GL stills (iOS only); VisualCoreTestSupport for the shared stills folder switch.
        .testTarget(name: "TimeLockLabyrinthExperienceTests",
                    dependencies: ["TimeLockLabyrinthExperience", "TimeLockLabyrinthScene", "TimeLockLabyrinthCore",
                                   .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   // R03-G20-06: the shared input view and slot strip (iOS only).
                                   .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   // R03-G20-05: the shared emissive glow (iOS only).
                                   .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   // R03-G20-05: the shared lighting, echo trail, tick blend, glow and governor types.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "TimeLockLabyrinth/ExperienceTests"),
        // R03-G19-01: Pendulum Timeglass's pure rule kernel on the shared shuttle step and body contact.
        .target(name: "PendulumTimeglassCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "PendulumTimeglass/Core",
                resources: [.copy("Resources/PendulumTimeglassCurriculum.json")]),
        .testTarget(name: "PendulumTimeglassCoreTests",
                    dependencies: ["PendulumTimeglassCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore)],
                    path: "PendulumTimeglass/CoreTests"),
        // R03-G19-04: Pendulum Timeglass's scene compiler (pure: snapshot, records, digests, cache).
        .target(name: "PendulumTimeglassScene",
                dependencies: ["PendulumTimeglassCore",
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G19-05: the shared lighting, glass, wave, tick blend, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore)],
                path: "PendulumTimeglass/Scene"),
        // R03-G19-04: Pendulum Timeglass's scene tests and probe.
        .testTarget(name: "PendulumTimeglassSceneTests",
                    dependencies: ["PendulumTimeglassScene", "PendulumTimeglassCore",
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G19-05: the shared lighting, glass, wave, tick blend, glow and governor types.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "PendulumTimeglass/SceneTests",
                    // R03-G19-06: the interaction transcripts.
                    resources: [.copy("Fixtures")]),
        // R03-G19-04: draws a Pendulum Timeglass scene through the shared GL path (iOS only; empty on macOS).
        .target(name: "PendulumTimeglassExperience",
                dependencies: ["PendulumTimeglassScene", "PendulumTimeglassCore",
                               .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G19-06: the shared input view and slot strip (iOS only).
                               .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G19-05: the shared emissive glow (iOS only).
                               .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G19-05: the shared lighting, glass, wave, tick blend, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore)],
                path: "PendulumTimeglass/Experience"),
        .testTarget(name: "PendulumTimeglassExperienceTests",
                    dependencies: ["PendulumTimeglassExperience", "PendulumTimeglassScene", "PendulumTimeglassCore",
                                   .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   // R03-G19-06: the shared input view and slot strip (iOS only).
                                   .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   // R03-G19-05: the shared emissive glow (iOS only).
                                   .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   // R03-G19-05: the shared lighting, wave, tick blend, glow and governor types.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "PendulumTimeglass/ExperienceTests"),
        // R03-G18-01: Wavefront Weaver's pure rule kernel on the shared lattice, cosine table and travel index.
        .target(name: "WavefrontWeaverCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "WavefrontWeaver/Core",
                resources: [.copy("Resources/WavefrontWeaverCurriculum.json")]),
        .testTarget(name: "WavefrontWeaverCoreTests",
                    dependencies: ["WavefrontWeaverCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore)],
                    path: "WavefrontWeaver/CoreTests"),
        // R03-G18-04: Wavefront Weaver's scene compiler (pure: snapshot, records, digests, cache).
        .target(name: "WavefrontWeaverScene",
                dependencies: ["WavefrontWeaverCore",
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G18-05: the shared lighting, glass, wave, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore)],
                path: "WavefrontWeaver/Scene"),
        // R03-G18-04: Wavefront Weaver's scene tests and probe.
        .testTarget(name: "WavefrontWeaverSceneTests",
                    dependencies: ["WavefrontWeaverScene", "WavefrontWeaverCore",
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G18-05: the shared lighting, glass, wave, glow and governor types.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "WavefrontWeaver/SceneTests",
                    resources: [.copy("Fixtures")]),
        // R03-G18-04: draws a Wavefront Weaver scene through the shared GL path (iOS only; empty on macOS).
        .target(name: "WavefrontWeaverExperience",
                dependencies: ["WavefrontWeaverScene", "WavefrontWeaverCore",
                               .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G18-06: the shared touch view and accessibility elements (iOS only).
                               .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G18-05: the shared emissive glow (iOS only).
                               .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G18-05: the shared lighting, glass, wave, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore)],
                path: "WavefrontWeaver/Experience"),
        .testTarget(name: "WavefrontWeaverExperienceTests",
                    dependencies: ["WavefrontWeaverExperience", "WavefrontWeaverScene", "WavefrontWeaverCore",
                                   .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   // R03-G18-06: the shared touch view and accessibility elements (iOS only).
                                   .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   // R03-G18-05: the shared emissive glow (iOS only).
                                   .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   // R03-G18-05: the shared lighting, glass, wave, glow and governor types.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "WavefrontWeaver/ExperienceTests"),
        // R03-G17-01: Photon Orchard's pure rule kernel on the shared hue ring, lattice axes and lattice step.
        .target(name: "PhotonOrchardCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "PhotonOrchard/Core",
                resources: [.copy("Resources/PhotonOrchardCurriculum.json")]),
        .testTarget(name: "PhotonOrchardCoreTests",
                    dependencies: ["PhotonOrchardCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore)],
                    path: "PhotonOrchard/CoreTests"),
        // R03-G17-04: Photon Orchard's scene compiler (pure: snapshot, records, digests, cache).
        .target(name: "PhotonOrchardScene",
                dependencies: ["PhotonOrchardCore",
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G17-05: the shared lighting, glass, wave, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore)],
                path: "PhotonOrchard/Scene"),
        // R03-G17-04: Photon Orchard's scene tests and probe.
        .testTarget(name: "PhotonOrchardSceneTests",
                    dependencies: ["PhotonOrchardScene", "PhotonOrchardCore",
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G17-05: the shared lighting, glass, wave, glow and governor types.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "PhotonOrchard/SceneTests",
                    // R03-G17-06: the touch transcripts.
                    resources: [.copy("Fixtures")]),
        // R03-G17-04: draws a Photon Orchard scene through the shared GL path (iOS only; empty on macOS).
        .target(name: "PhotonOrchardExperience",
                dependencies: ["PhotonOrchardScene", "PhotonOrchardCore",
                               .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G17-05: the shared emissive glow (iOS only).
                               .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G17-05: the shared lighting, glass, wave, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore),
                               // R03-G17-06: the shared input view (iOS only).
                               .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS]))],
                path: "PhotonOrchard/Experience"),
        .testTarget(name: "PhotonOrchardExperienceTests",
                    dependencies: ["PhotonOrchardExperience", "PhotonOrchardScene", "PhotonOrchardCore",
                                   .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   // R03-G17-05: the shared emissive glow (iOS only).
                                   .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   // R03-G17-05: the shared lighting, glass, wave, glow and governor types.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore),
                                   // R03-G17-06: the shared input view (iOS only).
                                   .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS]))],
                    path: "PhotonOrchard/ExperienceTests"),
        // R03-G16-01: Color Vaults' pure rule kernel on the shared hue ring, arc test, drive tree and its wall pairs.
        .target(name: "ColorVaultsCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G16-07: the shared guide, progression and comfort types.
                               .product(name: "VisualCoreExperience", package: visualCore)],
                path: "ColorVaults/Core",
                resources: [.copy("Resources/ColorVaultsCurriculum.json")]),
        .testTarget(name: "ColorVaultsCoreTests",
                    dependencies: ["ColorVaultsCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G16-07: the shared guide, progression and comfort types.
                                   .product(name: "VisualCoreExperience", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "ColorVaults/CoreTests",
                    // R03-G16-07: the progress fixtures.
                    resources: [.copy("Fixtures")]),
        // R03-G16-04: Color Vaults' scene compiler, its tests and probe.
        .target(name: "ColorVaultsScene",
                dependencies: ["ColorVaultsCore",
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G16-05: the shared lighting, glass, wave, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore),
                               // R03-G16-07: the shared guide, progression and comfort types.
                               .product(name: "VisualCoreExperience", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G16-08: the shared save store.
                               .product(name: "VisualCorePersistence", package: visualCore)],
                path: "ColorVaults/Scene"),
        .testTarget(name: "ColorVaultsSceneTests",
                    dependencies: ["ColorVaultsScene", "ColorVaultsCore",
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G16-08: the shared save store.
                                   .product(name: "VisualCorePersistence", package: visualCore),
                                   // R03-G16-05: the shared lighting, glass, wave, glow and governor types.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore),
                                   // R03-G16-07: the shared guide, progression and comfort types.
                                   .product(name: "VisualCoreExperience", package: visualCore)],
                    path: "ColorVaults/SceneTests",
                    // R03-G16-06: the touch transcripts.
                    resources: [.copy("Fixtures")]),
        // R03-G16-04: draws a Color Vaults scene through the shared GL path (iOS only; empty on macOS).
        .target(name: "ColorVaultsExperience",
                dependencies: ["ColorVaultsScene", "ColorVaultsCore",
                               .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G16-05: the shared emissive glow (iOS only).
                               .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G16-05: the shared lighting, glass, wave, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore),
                               // R03-G16-06: the shared input view (iOS only).
                               .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G16-07: the shared guide, progression and comfort types.
                               .product(name: "VisualCoreExperience", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "ColorVaults/Experience"),
        .testTarget(name: "ColorVaultsExperienceTests",
                    dependencies: ["ColorVaultsExperience", "ColorVaultsScene", "ColorVaultsCore",
                                   .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   // R03-G16-05: the shared emissive glow (iOS only).
                                   .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   // R03-G16-05: the shared lighting, glass, wave, glow and governor types.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore),
                                   // R03-G16-06: the shared input view (iOS only).
                                   .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   // R03-G16-07: the shared guide, progression and comfort types.
                                   .product(name: "VisualCoreExperience", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore)],
                    path: "ColorVaults/ExperienceTests",
                    // R03-G16-09: the golden manifest and the session transcript.
                    resources: [.copy("Fixtures")]),
        // R03-G15-01: Interference Orchard's pure rule kernel on the shared cosine table, weighted sum and distance.
        .target(name: "InterferenceOrchardCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "InterferenceOrchard/Core",
                resources: [.copy("Resources/InterferenceOrchardCurriculum.json")]),
        .testTarget(name: "InterferenceOrchardCoreTests",
                    dependencies: ["InterferenceOrchardCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore)],
                    path: "InterferenceOrchard/CoreTests"),
        // R03-G14-01: Surface Sonata's pure rule kernel on the shared cosine table, summed profile and descent.
        .target(name: "SurfaceSonataCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "SurfaceSonata/Core",
                resources: [.copy("Resources/SurfaceSonataCurriculum.json")]),
        .testTarget(name: "SurfaceSonataCoreTests",
                    dependencies: ["SurfaceSonataCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore)],
                    path: "SurfaceSonata/CoreTests"),
        // R03-G13-01: Spectrum Garden's pure rule kernel on the shared cell grid, hue ring and dial step.
        .target(name: "SpectrumGardenCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "SpectrumGarden/Core",
                resources: [.copy("Resources/SpectrumGardenCurriculum.json")]),
        .testTarget(name: "SpectrumGardenCoreTests",
                    dependencies: ["SpectrumGardenCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore)],
                    path: "SpectrumGarden/CoreTests"),
        // R03-G12-01: Neon Mosaic Route's pure rule kernel on the shared cell grid, hue ring and tile arrangements.
        .target(name: "NeonMosaicRouteCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "NeonMosaicRoute/Core",
                // R03-G12-03: the stored curriculum of 100 levels.
                resources: [.copy("Resources/NeonMosaicRouteCurriculum.json")]),
        .testTarget(name: "NeonMosaicRouteCoreTests",
                    dependencies: ["NeonMosaicRouteCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore)],
                    path: "NeonMosaicRoute/CoreTests"),
        // R03-G11-01: Sinewave Sculptor's pure rule kernel on the shared cyclic profile, box and cyclic order.
        .target(name: "SinewaveSculptorCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "SinewaveSculptor/Core",
                // R03-G11-03: the stored curriculum of 100 levels.
                resources: [.copy("Resources/SinewaveSculptorCurriculum.json")]),
        .testTarget(name: "SinewaveSculptorCoreTests",
                    dependencies: ["SinewaveSculptorCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore)],
                    path: "SinewaveSculptor/CoreTests"),
        // R03-G10-01: Standing Wave Garden's pure rule kernel on the shared interval modes.
        .target(name: "StandingWaveGardenCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "StandingWaveGarden/Core",
                // R03-G10-03: the stored curriculum of 100 levels.
                resources: [.copy("Resources/StandingWaveGardenCurriculum.json")]),
        .testTarget(name: "StandingWaveGardenCoreTests",
                    dependencies: ["StandingWaveGardenCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore)],
                    path: "StandingWaveGarden/CoreTests"),
        // R03-G10-04: compiles a level and a setting into bounded, closed, code-generated meshes (pure).
        .target(name: "StandingWaveGardenScene",
                dependencies: ["StandingWaveGardenCore",
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G10-05: the shared lighting, glass, wave, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore)],
                path: "StandingWaveGarden/Scene"),
        // R03-G10-04: the scene tests (the probe of the shared shapes first, then the scene compiler).
        .testTarget(name: "StandingWaveGardenSceneTests",
                    dependencies: ["StandingWaveGardenScene", "StandingWaveGardenCore",
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   // R03-G10-05: the shared lighting, glass, wave, glow and governor types.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "StandingWaveGarden/SceneTests"),
        // R03-G10-04: draws a scene snapshot through the shared GL path (iOS only; empty on macOS).
        .target(name: "StandingWaveGardenExperience",
                dependencies: ["StandingWaveGardenScene", "StandingWaveGardenCore",
                               .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G10-05: the shared emissive glow (iOS only).
                               .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G10-05: the shared lighting, glass, wave, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore)],
                path: "StandingWaveGarden/Experience"),
        .testTarget(name: "StandingWaveGardenExperienceTests",
                    dependencies: ["StandingWaveGardenExperience", "StandingWaveGardenScene", "StandingWaveGardenCore",
                                   .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   // R03-G10-05: the shared emissive glow (iOS only).
                                   .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   // R03-G10-05: the shared lighting, glass, wave, glow and governor types.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "StandingWaveGarden/ExperienceTests"),
        // R03-G09-01: Polar Waveglass's pure rule kernel on the shared cyclic profile.
        .target(name: "PolarWaveglassCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G09-07: the shared tutorial text.
                               .product(name: "VisualCoreExperience", package: visualCore)],
                path: "PolarWaveglass/Core",
                resources: [.copy("Resources/PolarWaveglassCurriculum.json")]),
        .testTarget(name: "PolarWaveglassCoreTests",
                    dependencies: ["PolarWaveglassCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G09-07: the guide tests and their progress fixtures.
                                   .product(name: "VisualCoreExperience", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "PolarWaveglass/CoreTests",
                    resources: [.copy("Fixtures")]),
        // R03-G09-04: compiles a level and a setting into bounded, closed, code-generated meshes (pure).
        .target(name: "PolarWaveglassScene",
                dependencies: ["PolarWaveglassCore",
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G09-05: the shared lighting, glass, wave, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G09-07: the shared comfort mapping.
                               .product(name: "VisualCoreExperience", package: visualCore),
                               // R03-G09-08: the shared saved-state store and migration chain.
                               .product(name: "VisualCorePersistence", package: visualCore)],
                path: "PolarWaveglass/Scene"),
        // R03-G09-04: the scene tests (the probe of the shared shapes first, then the scene compiler).
        .testTarget(name: "PolarWaveglassSceneTests",
                    dependencies: ["PolarWaveglassScene", "PolarWaveglassCore",
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   // R03-G09-05: the shared lighting, glass, wave, glow and governor types.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G09-07: the shared comfort mapping.
                                   .product(name: "VisualCoreExperience", package: visualCore),
                                   // R03-G09-08: the shared saved-state store and migration chain.
                                   .product(name: "VisualCorePersistence", package: visualCore)],
                    path: "PolarWaveglass/SceneTests",
                    // R03-G09-06: the interaction transcripts.
                    resources: [.copy("Fixtures")]),
        // R03-G09-04: draws a scene snapshot through the shared GL path (iOS only; empty on macOS).
        .target(name: "PolarWaveglassExperience",
                dependencies: ["PolarWaveglassScene", "PolarWaveglassCore",
                               .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G09-05: the shared emissive glow (iOS only).
                               .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G09-05: the shared lighting, glass, wave, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore),
                               // R03-G09-06: the shared input view (iOS only).
                               .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G09-07: the shared guide pieces.
                               .product(name: "VisualCoreExperience", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G09-10: the shared presenter host (iOS only).
                               .product(name: "VisualCoreExperienceHost", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS]))],
                path: "PolarWaveglass/Experience"),
        .testTarget(name: "PolarWaveglassExperienceTests",
                    dependencies: ["PolarWaveglassExperience", "PolarWaveglassScene", "PolarWaveglassCore",
                                   .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   // R03-G09-05: the shared emissive glow (iOS only).
                                   .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   // R03-G09-05: the shared lighting, glass, wave, glow and governor types.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore),
                                   // R03-G09-06: the shared input view (iOS only).
                                   .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   // R03-G09-07: the shared guide pieces.
                                   .product(name: "VisualCoreExperience", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G09-10: the shared presenter, fault and shell kits (iOS only).
                                   .product(name: "VisualCoreExperienceHost", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS]))],
                    path: "PolarWaveglass/ExperienceTests",
                    // R03-G09-09: the golden manifest and the session transcript.
                    resources: [.copy("Fixtures")]),
        // R03-G08-01: Phase Prism's pure rule kernel on the shared quarter-turn optics.
        .target(name: "PhasePrismCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G08-09: the shared catalog regression check (pure).
                               .product(name: "VisualCoreExperience", package: visualCore)],
                path: "PhasePrism/Core",
                // R03-G08-03: the stored 100-level curriculum.
                resources: [.copy("Resources/PhasePrismCurriculum.json")]),
        .testTarget(name: "PhasePrismCoreTests",
                    dependencies: ["PhasePrismCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G08-08: the shared privacy audit and the restore verdict's refusal.
                                   .product(name: "VisualCoreTestSupport", package: visualCore),
                                   .product(name: "VisualCoreExperience", package: visualCore)],
                    path: "PhasePrism/CoreTests",
                    // R03-G08-07: the progress fixtures.
                    resources: [.copy("Fixtures")]),
        // R03-G08-04: compiles a level and a setting into bounded, closed, code-generated meshes (pure).
        .target(name: "PhasePrismScene",
                dependencies: ["PhasePrismCore",
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G08-05: the shared lighting, glass, wave, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore),
                               // R03-G08-07: the shared guide comfort and sentences.
                               .product(name: "VisualCoreExperience", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G08-08: the shared state store of the experience core.
                               .product(name: "VisualCorePersistence", package: visualCore)],
                path: "PhasePrism/Scene"),
        // R03-G08-04: the scene tests (the probe of the shared shapes first, then the scene compiler).
        .testTarget(name: "PhasePrismSceneTests",
                    dependencies: ["PhasePrismScene", "PhasePrismCore",
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   // R03-G08-05: the shared lighting, glass, wave, glow and governor types.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore),
                                   // R03-G08-07: the shared guide comfort and sentences.
                                   .product(name: "VisualCoreExperience", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G08-08: the save and migration tests.
                                   .product(name: "VisualCorePersistence", package: visualCore)],
                    path: "PhasePrism/SceneTests",
                    // R03-G08-06: the interaction transcripts.
                    resources: [.copy("Fixtures")]),
        // R03-G08-04: draws a scene snapshot through the shared GL path (iOS only; empty on macOS).
        .target(name: "PhasePrismExperience",
                dependencies: ["PhasePrismScene", "PhasePrismCore",
                               .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G08-05: the shared emissive glow (iOS only).
                               .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G08-05: the shared lighting, glass, wave, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore),
                               // R03-G08-06: the shared input view (iOS only).
                               .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G08-07: the shared guide settings, progression and views.
                               .product(name: "VisualCoreExperience", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G08-10: the experience host the presenter adapts to.
                               .product(name: "VisualCoreExperienceHost", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS]))],
                path: "PhasePrism/Experience"),
        .testTarget(name: "PhasePrismExperienceTests",
                    dependencies: ["PhasePrismExperience", "PhasePrismScene", "PhasePrismCore",
                                   .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   // R03-G08-05: the shared emissive glow (iOS only).
                                   .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   // R03-G08-05: the shared lighting, glass, wave, glow and governor types.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore),
                                   // R03-G08-06: the shared input view (iOS only).
                                   .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   // R03-G08-07: the shared guide settings, progression and views.
                                   .product(name: "VisualCoreExperience", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G08-10: the shared presenter and fault checks.
                                   .product(name: "VisualCoreExperienceHost", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS]))],
                    path: "PhasePrism/ExperienceTests",
                    // R03-G08-09: the golden manifest and the session transcript.
                    resources: [.copy("Fixtures")]),
        // R03-G07-01: Bessel Fountain's pure rule kernel on the shared drum-mode table.
        .target(name: "BesselFountainCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G07-07: the shared spoken decimals of the status sentences.
                               .product(name: "VisualCoreScenes", package: visualCore),
                               // R03-G07-09: the shared catalog regression check (pure).
                               .product(name: "VisualCoreExperience", package: visualCore)],
                path: "BesselFountain/Core",
                resources: [.copy("Resources/BesselFountainCurriculum.json")]),
        .testTarget(name: "BesselFountainCoreTests",
                    dependencies: ["BesselFountainCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   // R03-G07-08: the privacy audit and the shared kept-solution merge.
                                   .product(name: "VisualCoreTestSupport", package: visualCore),
                                   .product(name: "VisualCoreExperience", package: visualCore)],
                    path: "BesselFountain/CoreTests",
                    // R03-G07-07: the progress fixtures.
                    resources: [.copy("Fixtures")]),
        // R03-G07-04: compiles a level and a setting into bounded, closed, code-generated meshes (pure).
        .target(name: "BesselFountainScene",
                dependencies: ["BesselFountainCore",
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G07-05: the shared lighting, glass, wave, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore),
                               // R03-G07-07: the shared guide comfort, sentences and hint route.
                               .product(name: "VisualCoreExperience", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G07-08: the strict JSON and the save envelope.
                               .product(name: "VisualCorePersistence", package: visualCore)],
                path: "BesselFountain/Scene"),
        .testTarget(name: "BesselFountainSceneTests",
                    dependencies: ["BesselFountainScene", "BesselFountainCore",
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   // R03-G07-05: the shared lighting, glass, wave, glow and governor types.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore),
                                   // R03-G07-07: the shared guide comfort, sentences and hint route.
                                   .product(name: "VisualCoreExperience", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G07-08: the strict JSON of the save tests.
                                   .product(name: "VisualCorePersistence", package: visualCore)],
                    path: "BesselFountain/SceneTests",
                    // R03-G07-06: the interaction transcripts.
                    resources: [.copy("Fixtures")]),
        // R03-G07-04: draws a scene snapshot through the shared GL path (iOS only; empty on macOS).
        .target(name: "BesselFountainExperience",
                dependencies: ["BesselFountainScene", "BesselFountainCore",
                               .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G07-05: the shared emissive glow and the lit shading types.
                               .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore),
                               // R03-G07-06: the shared input view body.
                               .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G07-07: the shared guide views, comfort and progression.
                               .product(name: "VisualCoreExperience", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G07-10: the experience host the presenter adapts to.
                               .product(name: "VisualCoreExperienceHost", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS]))],
                path: "BesselFountain/Experience"),
        .testTarget(name: "BesselFountainExperienceTests",
                    dependencies: ["BesselFountainExperience", "BesselFountainScene", "BesselFountainCore",
                                   .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   // R03-G07-05: the shared emissive glow and the lit shading types.
                                   .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore),
                                   // R03-G07-06: the shared input view body.
                                   .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   // R03-G07-07: the shared guide views, comfort and progression.
                                   .product(name: "VisualCoreExperience", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G07-10: the shared presenter and fault checks.
                                   .product(name: "VisualCoreExperienceHost", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS]))],
                    path: "BesselFountain/ExperienceTests",
                    // R03-G07-09: the golden manifest and the session transcript.
                    resources: [.copy("Fixtures")]),
        // R03-G06-01: Gradient Locksmith's pure rule kernel on the shared hue ring, cell grid and drive tree.
        .target(name: "GradientLocksmithCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G06-09: the shared regression check (pure).
                               .product(name: "VisualCoreExperience", package: visualCore)],
                path: "GradientLocksmith/Core",
                // R03-G06-03: the compiled and verified curriculum.
                resources: [.copy("Resources/GradientLocksmithCurriculum.json")]),
        .testTarget(name: "GradientLocksmithCoreTests",
                    dependencies: ["GradientLocksmithCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G06-08: the privacy audit and the shared regression helpers.
                                   .product(name: "VisualCoreTestSupport", package: visualCore),
                                   .product(name: "VisualCoreExperience", package: visualCore)],
                    path: "GradientLocksmith/CoreTests",
                    // R03-G06-07: the progress fixtures.
                    resources: [.copy("Fixtures")]),
        // R03-G06-04: the pure scene compiler (rings of hue blocks, handles, teeth, belts, pegs, hub) and its cache.
        .target(name: "GradientLocksmithScene",
                dependencies: ["GradientLocksmithCore",
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G06-05: the shared lighting, surface, hue, wave, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore),
                               // R03-G06-07: the shared comfort cues and the clue notice's sentences.
                               .product(name: "VisualCoreExperience", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G06-08: the shared versioned save store.
                               .product(name: "VisualCorePersistence", package: visualCore)],
                path: "GradientLocksmith/Scene"),
        .testTarget(name: "GradientLocksmithSceneTests",
                    dependencies: ["GradientLocksmithScene", "GradientLocksmithCore",
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G06-05: the look's shared types and the test helpers.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore),
                                   // R03-G06-07: the shared comfort cues.
                                   .product(name: "VisualCoreExperience", package: visualCore),
                                   // R03-G06-08: the save store's envelope.
                                   .product(name: "VisualCorePersistence", package: visualCore)],
                    path: "GradientLocksmith/SceneTests",
                    // R03-G06-06: the interaction transcripts.
                    resources: [.copy("Fixtures")]),
        // R03-G06-04: draws a scene snapshot through the shared GL path (iOS only; empty on macOS).
        .target(name: "GradientLocksmithExperience",
                dependencies: ["GradientLocksmithScene", "GradientLocksmithCore",
                               .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G06-05: the shared emissive glow and the lit shading types.
                               .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G06-06: the shared interaction view.
                               .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore),
                               // R03-G06-10: the shared presenter pieces and the experience host the presenter
                               // adapts to.
                               .product(name: "VisualCoreExperience", package: visualCore),
                               .product(name: "VisualCoreExperienceHost", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS]))],
                path: "GradientLocksmith/Experience"),
        .testTarget(name: "GradientLocksmithExperienceTests",
                    dependencies: ["GradientLocksmithExperience", "GradientLocksmithScene", "GradientLocksmithCore",
                                   .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   // R03-G06-05: the glow, the look's shared types and the test helpers.
                                   .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore),
                                   // R03-G06-07: the comfort layer and the progress digest.
                                   .product(name: "VisualCoreExperience", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G06-10: the shared presenter and fault checks.
                                   .product(name: "VisualCoreExperienceHost", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS]))],
                    path: "GradientLocksmith/ExperienceTests",
                    // R03-G06-09: the golden manifest and the session transcript.
                    resources: [.copy("Fixtures")]),
        // R03-G05-01: Color Alchemy Spires' pure rule kernel on the shared hue ring and cell grid.
        .target(name: "ColorAlchemySpiresCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G05-09: the shared regression check (pure).
                               .product(name: "VisualCoreExperience", package: visualCore)],
                path: "ColorAlchemySpires/Core",
                // R03-G05-03: the compiled and verified curriculum.
                resources: [.copy("Resources/ColorAlchemySpiresCurriculum.json")]),
        .testTarget(name: "ColorAlchemySpiresCoreTests",
                    dependencies: ["ColorAlchemySpiresCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G05-08: the shared privacy audit and the restore verdict's refusal.
                                   .product(name: "VisualCoreTestSupport", package: visualCore),
                                   .product(name: "VisualCoreExperience", package: visualCore)],
                    path: "ColorAlchemySpires/CoreTests",
                    // R03-G05-07: the progress fixtures (schema 1).
                    resources: [.copy("Fixtures")]),
        // R03-G05-04: the pure scene compiler (cells, glyph discs, beams with trace hues, the tray) and its cache.
        .target(name: "ColorAlchemySpiresScene",
                dependencies: ["ColorAlchemySpiresCore",
                               .product(name: "VisualCoreScenes", package: visualCore),
                               // R03-G05-05: the shared lighting, surface, hue, wave, glow and governor types.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G05-07: the shared comfort layer and accessibility choice.
                               .product(name: "VisualCoreExperience", package: visualCore),
                               // R03-G05-07 T-034: the shared marks notice.
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G05-08: the canonical save JSON.
                               .product(name: "VisualCorePersistence", package: visualCore)],
                path: "ColorAlchemySpires/Scene"),
        .testTarget(name: "ColorAlchemySpiresSceneTests",
                    dependencies: ["ColorAlchemySpiresScene", "ColorAlchemySpiresCore",
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G05-05: the look's shared types and the test helpers.
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore),
                                   // R03-G05-07: the comfort layer and guide settings.
                                   .product(name: "VisualCoreExperience", package: visualCore),
                                   // R03-G05-08: the save store's strict JSON.
                                   .product(name: "VisualCorePersistence", package: visualCore)],
                    path: "ColorAlchemySpires/SceneTests",
                    // R03-G05-06: the interaction transcripts (schema 1).
                    resources: [.copy("Fixtures")]),
        // R03-G05-04: draws a scene snapshot through the shared GL path (iOS only; empty on macOS).
        .target(name: "ColorAlchemySpiresExperience",
                dependencies: ["ColorAlchemySpiresScene", "ColorAlchemySpiresCore",
                               .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G05-05: the shared emissive glow and the lit shading types.
                               .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore),
                               // R03-G05-06: the shared input bridge and host (pointer ids, keys, accessibility).
                               .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G05-10: the shared presenter pieces and the experience host the presenter
                               // adapts to.
                               .product(name: "VisualCoreExperience", package: visualCore),
                               .product(name: "VisualCoreExperienceHost", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS]))],
                path: "ColorAlchemySpires/Experience"),
        .testTarget(name: "ColorAlchemySpiresExperienceTests",
                    dependencies: ["ColorAlchemySpiresExperience", "ColorAlchemySpiresScene",
                                   "ColorAlchemySpiresCore",
                                   .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   // R03-G05-05: the lit drawing's shared types and the flash counter.
                                   .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore),
                                   .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   // R03-G05-07: the comfort layer and the progress digest.
                                   .product(name: "VisualCoreExperience", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G05-10: the shared presenter and fault checks.
                                   .product(name: "VisualCoreExperienceHost", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS]))],
                    path: "ColorAlchemySpires/ExperienceTests",
                    // R03-G05-09: the golden-frame manifest and the session transcript.
                    resources: [.copy("Fixtures")]),
        // R03-G04-01: Harmonic Archipelago's pure rule kernel on the shared standing modes and polyline courses.
        .target(name: "HarmonicArchipelagoCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G04-09: the shared regression check (pure).
                               .product(name: "VisualCoreExperience", package: visualCore)],
                path: "HarmonicArchipelago/Core",
                resources: [.copy("Resources/HarmonicArchipelagoCurriculum.json")]),
        .testTarget(name: "HarmonicArchipelagoCoreTests",
                    dependencies: ["HarmonicArchipelagoCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G04-08: the shared privacy audit and the save form's settings.
                                   .product(name: "VisualCoreTestSupport", package: visualCore),
                                   .product(name: "VisualCoreExperience", package: visualCore)],
                    path: "HarmonicArchipelago/CoreTests",
                    resources: [.copy("Fixtures")]),
        // R03-G04-04: world-space meshes of a level at a setting, tick and tier (pure, host-testable).
        .target(name: "HarmonicArchipelagoScene",
                dependencies: ["HarmonicArchipelagoCore",
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G04-05: look table, shading twin, travelling wave, glow and governor.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore),
                               // R03-G04-07: the shared guide comfort and accessibility choice for the clue set.
                               .product(name: "VisualCoreExperience", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G04-08: the migration chain and the strict JSON readers of the save.
                               .product(name: "VisualCorePersistence", package: visualCore)],
                path: "HarmonicArchipelago/Scene"),
        .testTarget(name: "HarmonicArchipelagoSceneTests",
                    dependencies: ["HarmonicArchipelagoScene", "HarmonicArchipelagoCore",
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreExperience", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   .product(name: "VisualCorePersistence", package: visualCore),
                                   // R03-G04-09: the shared regression test helpers.
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "HarmonicArchipelago/SceneTests",
                    // R03-G04-06: the interaction transcripts (schema 1).
                    resources: [.copy("Fixtures")]),
        // R03-G04-04: draws a scene snapshot through the shared GL path (iOS only; empty on macOS).
        .target(name: "HarmonicArchipelagoExperience",
                dependencies: ["HarmonicArchipelagoScene", "HarmonicArchipelagoCore",
                               .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G04-05: the shared emissive glow and the lit shading types.
                               .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               // R03-G04-06: the shared input bridge (pointer ids, key commands, accessibility).
                               .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G04-07: the shared progression and comfort behind the guide views.
                               .product(name: "VisualCoreExperience", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G04-10: the experience host the presenter adapts to.
                               .product(name: "VisualCoreExperienceHost", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS]))],
                path: "HarmonicArchipelago/Experience"),
        .testTarget(name: "HarmonicArchipelagoExperienceTests",
                    dependencies: ["HarmonicArchipelagoExperience", "HarmonicArchipelagoScene",
                                   "HarmonicArchipelagoCore",
                                   .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreExperience", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G04-09: the shared regression test helpers.
                                   .product(name: "VisualCoreTestSupport", package: visualCore),
                                   // R03-G04-10: the presenter tests drive the experience host.
                                   .product(name: "VisualCoreExperienceHost", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS]))],
                    path: "HarmonicArchipelago/ExperienceTests",
                    // R03-G04-09: the golden manifest and the session transcript (schema 1).
                    resources: [.copy("Fixtures")]),
        // R03-G03-01: Prism Symphony's pure rule kernel on the shared hue ring and chord kinds of VisualCoreMath.
        .target(name: "PrismSymphonyCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G03-09: the shared regression failure and checker.
                               .product(name: "VisualCoreExperience", package: visualCore)],
                path: "PrismSymphony/Core",
                resources: [.copy("Resources/PrismSymphonyCurriculum.json")]),
        .testTarget(name: "PrismSymphonyCoreTests",
                    dependencies: ["PrismSymphonyCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G03-08: the shared privacy audit and the save form's settings.
                                   .product(name: "VisualCoreTestSupport", package: visualCore),
                                   .product(name: "VisualCoreExperience", package: visualCore)],
                    path: "PrismSymphony/CoreTests",
                    // R03-G03-07: the progress fixtures.
                    resources: [.copy("Fixtures")]),
        // R03-G03-04: world-space meshes of a level at a prism setting and tier (pure, host-testable).
        .target(name: "PrismSymphonyScene",
                dependencies: ["PrismSymphonyCore",
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G03-05: look table, shading twin, hue wheel, glow and governor.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore),
                               // R03-G03-07: the shell's accessibility choice and the guide comfort.
                               .product(name: "VisualCoreExperience", package: visualCore),
                               // R03-G03-08: the strict JSON of the schema 2 save and the migration chain.
                               .product(name: "VisualCorePersistence", package: visualCore),
                               // R03-G05-07 T-034: the shared marks notice.
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "PrismSymphony/Scene"),
        .testTarget(name: "PrismSymphonySceneTests",
                    dependencies: ["PrismSymphonyScene", "PrismSymphonyCore",
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreExperience", package: visualCore),
                                   // R03-G03-08: the save tests' strict JSON and the shared state store.
                                   .product(name: "VisualCorePersistence", package: visualCore),
                                   // R03-G03-09: the shared regression fixtures.
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "PrismSymphony/SceneTests",
                    // R03-G03-06: the interaction transcripts.
                    resources: [.copy("Fixtures")]),
        // R03-G03-04: draws a scene snapshot through the shared GL path (iOS only; empty on macOS).
        .target(name: "PrismSymphonyExperience",
                dependencies: ["PrismSymphonyScene", "PrismSymphonyCore",
                               .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G03-05: the shared emissive glow, the glow graph and the lit shading types.
                               .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G03-06: the shared input bridge and scene accessibility.
                               .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               // R03-G03-07: the guide comfort and the shared progression.
                               .product(name: "VisualCoreExperience", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G03-10: the shared presenter and shell.
                               .product(name: "VisualCoreExperienceHost", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS]))],
                path: "PrismSymphony/Experience"),
        .testTarget(name: "PrismSymphonyExperienceTests",
                    dependencies: ["PrismSymphonyExperience", "PrismSymphonyScene", "PrismSymphonyCore",
                                   .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreExperience", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G03-09: the shared golden manifest, pins, transcript and cycles.
                                   .product(name: "VisualCoreTestSupport", package: visualCore),
                                   // R03-G03-10: the presenter and fault tests drive the shared shell.
                                   .product(name: "VisualCoreExperienceHost", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS]))],
                    path: "PrismSymphony/ExperienceTests",
                    // R03-G03-09: the golden manifest and the session transcript.
                    resources: [.copy("Fixtures")]),
        // R03-G02-01: Ripple Clockwork's pure rule kernel (levels, clock field, play, puzzle contract).
        .target(name: "RippleClockworkCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G02-09: the shared regression failure (pure).
                               .product(name: "VisualCoreExperience", package: visualCore)],
                path: "RippleClockwork/Core",
                // R03-G02-03: the compiled, digest-checked 100-level curriculum (regenerated only by its test).
                resources: [.copy("Resources/RippleClockworkCurriculum.json")]),
        .testTarget(name: "RippleClockworkCoreTests",
                    dependencies: ["RippleClockworkCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G02-08: the shared source privacy audit (test-only, rule R5).
                                   .product(name: "VisualCoreTestSupport", package: visualCore),
                                   // R03-G02-09: the shared regression failure.
                                   .product(name: "VisualCoreExperience", package: visualCore)],
                    path: "RippleClockwork/CoreTests",
                    // R03-G02-07: the progress fixtures (research D10).
                    resources: [.copy("Fixtures")]),
        // R03-G02-04: world-space meshes of a level at a control setting, tick and tier (pure, host-testable).
        .target(name: "RippleClockworkScene",
                dependencies: ["RippleClockworkCore",
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               // R03-G02-05: the look table, the shading twin, the glow graph and the governor.
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore),
                               // R03-G02-07: the shared guide comfort and the shell's AccessibilityChoice.
                               .product(name: "VisualCoreExperience", package: visualCore),
                               // R03-G02-08: MigrationChain and StrictJSON of the save; kept solutions and the ladder.
                               .product(name: "VisualCorePersistence", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "RippleClockwork/Scene"),
        .testTarget(name: "RippleClockworkSceneTests",
                    dependencies: ["RippleClockworkScene", "RippleClockworkCore",
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   .product(name: "VisualCoreExperience", package: visualCore),
                                   .product(name: "VisualCorePersistence", package: visualCore),
                                   // R03-G02-09: the shared regression support (test-only, rule R5).
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "RippleClockwork/SceneTests",
                    // R03-G02-06: the interaction transcript fixtures (research D10).
                    resources: [.copy("Fixtures")]),
        // R03-G02-04: draws a scene snapshot through the shared GL path (iOS only; empty on macOS).
        .target(name: "RippleClockworkExperience",
                dependencies: ["RippleClockworkScene", "RippleClockworkCore",
                               .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G02-05: the shared emissive glow of the lit drawing.
                               .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G02-06: the shared input bridge and scene accessibility.
                               .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               // R03-G02-07: HUDScale and the shared guide comfort for the guide views.
                               .product(name: "VisualCoreExperience", package: visualCore),
                               // R03-G02-10: the shared presenter, shell and parameter shapes.
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreExperienceHost", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS]))],
                path: "RippleClockwork/Experience"),
        .testTarget(name: "RippleClockworkExperienceTests",
                    dependencies: ["RippleClockworkExperience", "RippleClockworkScene", "RippleClockworkCore",
                                   .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreExperience", package: visualCore),
                                   // R03-G02-10: the shared presenter, shell and parameter shapes.
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreExperienceHost", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                                   // R03-G02-09: the shared regression support (test-only, rule R5).
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "RippleClockwork/ExperienceTests",
                    // R03-G02-09: the golden manifest and the session transcript (written only on purpose).
                    resources: [.copy("Fixtures")]),
        // R03-G01-01: Harmonic Helix's pure rule kernel (levels, field, play, puzzle contract).
        .target(name: "HarmonicHelixCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore),
                               // R03-G02-09: the shared regression failure (pure).
                               .product(name: "VisualCoreExperience", package: visualCore)],
                path: "HarmonicHelix/Core",
                // R03-G01-03: the compiled, digest-checked 100-level curriculum (regenerated only by its test).
                resources: [.copy("Resources/HarmonicHelixCurriculum.json")]),
        .testTarget(name: "HarmonicHelixCoreTests",
                    dependencies: ["HarmonicHelixCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore),
                                   // R03-G02-08: the shared source privacy audit (test-only, rule R5).
                                   .product(name: "VisualCoreTestSupport", package: visualCore),
                                   // R03-G02-09: the shared regression failure.
                                   .product(name: "VisualCoreExperience", package: visualCore)],
                    path: "HarmonicHelix/CoreTests",
                    // R03-G01-07: the progress fixtures (research D11).
                    resources: [.copy("Fixtures")]),
        // R03-G01-04: world-space meshes of a level at a dial setting, spin tick and tier (pure, host-testable).
        // R03-G01-05: the look table, the CPU shading twin and the quality governor (pure).
        .target(name: "HarmonicHelixScene",
                dependencies: ["HarmonicHelixCore",
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               // R03-G01-07: the shared clue shapes and the accessibility choice.
                               .product(name: "VisualCoreParameters", package: visualCore),
                               .product(name: "VisualCoreExperience", package: visualCore),
                               // R03-G01-08: the migration chain and the digest of the experience core.
                               .product(name: "VisualCorePersistence", package: visualCore),
                               .product(name: "VisualCoreDiagnostics", package: visualCore),
                               // R03-G03-08: the shared keep-and-merge of kept solutions.
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "HarmonicHelix/Scene"),
        .testTarget(name: "HarmonicHelixSceneTests",
                    dependencies: ["HarmonicHelixScene", "HarmonicHelixCore",
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreExperience", package: visualCore),
                                   .product(name: "VisualCorePersistence", package: visualCore),
                                   .product(name: "VisualCoreDiagnostics", package: visualCore),
                                   // R03-G02-09: the shared regression support (test-only, rule R5).
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "HarmonicHelix/SceneTests",
                    // R03-G01-06: the interaction transcript fixtures (research D10).
                    resources: [.copy("Fixtures")]),
        // R03-G01-04: draws a scene snapshot through the shared GL path (iOS only; empty on macOS).
        .target(name: "HarmonicHelixExperience",
                dependencies: ["HarmonicHelixScene", "HarmonicHelixCore",
                               .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G01-06: the shared scene accessibility of the input view.
                               .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G01-06: the shared HUD scale of the input view's touch targets.
                               .product(name: "VisualCoreExperience", package: visualCore),
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreShaderSource", package: visualCore),
                               .product(name: "VisualCoreEffectsGraph", package: visualCore),
                               // R03-G01-07: the clue shapes of the lit and fallback clue paths.
                               .product(name: "VisualCoreParameters", package: visualCore),
                               // R03-G01-10: the presenter and shell of the shared experience host.
                               .product(name: "VisualCoreExperienceHost", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               // R03-G05-07 T-033: the shared guide sentences.
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "HarmonicHelix/Experience"),
        .testTarget(name: "HarmonicHelixExperienceTests",
                    dependencies: ["HarmonicHelixExperience", "HarmonicHelixScene", "HarmonicHelixCore",
                                   .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreEffects", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreUI", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreShaderSource", package: visualCore),
                                   .product(name: "VisualCoreEffectsGraph", package: visualCore),
                                   .product(name: "VisualCoreParameters", package: visualCore),
                                   .product(name: "VisualCoreExperience", package: visualCore),
                                   .product(name: "VisualCoreExperienceHost", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                                   // R03-G02-09: the shared regression support (test-only, rule R5).
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "HarmonicHelix/ExperienceTests",
                    resources: [.copy("Fixtures")]),
    ]
)
