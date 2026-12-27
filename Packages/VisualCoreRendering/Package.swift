// swift-tools-version: 6.0
// VisualCoreRendering — iOS-only modules over the owner's prebuilt ANGLE (Metal backend) frameworks,
// reused in place from the read-only reference (ADR-0002; built by its scripts/build_angle_xcframework.py
// at pin 29d1823). Package map and rules R1–R5: specs/002-architecture-contracts/contracts/package-map.md.
// Version 1.0.0-rc.1. Tests run on iOS simulators.
import PackageDescription

let package = Package(
    name: "VisualCoreRendering",
    defaultLocalization: "en",
    // macOS 15 matches VisualCore's floor so a macOS host can resolve a package that depends on this one with an
    // iOS-only condition (ExperiencesRound02 host tests; Swift 6.3 enforces the floor); nothing here builds for macOS.
    platforms: [.iOS("26.0"), .macOS("15.0")],
    products: [
        .library(name: "VisualCoreRendering", targets: ["VisualCoreRendering"]),
        .library(name: "VisualCoreEffects", targets: ["VisualCoreEffects"]),
        .library(name: "VisualCoreUI", targets: ["VisualCoreUI"]),
        .library(name: "VisualCoreAudio", targets: ["VisualCoreAudio"]),
        .library(name: "VisualCoreAutomation", targets: ["VisualCoreAutomation"]),
        .library(name: "VisualCoreExperienceHost", targets: ["VisualCoreExperienceHost"]),
        .library(name: "VisualCoreStore", targets: ["VisualCoreStore"]),
    ],
    dependencies: [.package(path: "../VisualCore")],
    targets: [
        .binaryTarget(name: "libEGL", path: "../../External/projectm-ios/Build/ANGLEFrameworks/libEGL.xcframework"),
        // libEGL loads libGLESv2 at run time; depending on it embeds it next to libEGL (as in the reference).
        .binaryTarget(name: "libGLESv2", path: "../../External/projectm-ios/Build/ANGLEFrameworks/libGLESv2.xcframework"),
        .target(name: "CVisualCoreEGL", dependencies: ["libEGL", "libGLESv2"]),
        .target(name: "CVisualCoreGL", dependencies: ["CVisualCoreEGL"]),
        .target(name: "VisualCoreRendering",
                dependencies: ["CVisualCoreEGL", "CVisualCoreGL",
                               .product(name: "VisualCoreDiagnostics", package: "VisualCore"),
                               .product(name: "VisualCoreShaderSource", package: "VisualCore"),
                               .product(name: "VisualCoreMath", package: "VisualCore"),
                               .product(name: "VisualCoreSimulation", package: "VisualCore"),
                               .product(name: "VisualCoreScenes", package: "VisualCore"),
                               .product(name: "VisualCorePersistence", package: "VisualCore"),
                               // Feature 206 T-R02F06-007: ParameterUniformBinding binds a ParameterSchema to u_<name> uniforms.
                               .product(name: "VisualCoreParameters", package: "VisualCore")],
                // VisualCore GLSL include library (vc/*.glsl), loaded by ShaderBundle (feature 012).
                resources: [.copy("GLSL")],
                linkerSettings: [.linkedFramework("QuartzCore"), .linkedFramework("UIKit")]),
        .target(name: "VisualCoreEffects",
                dependencies: ["VisualCoreRendering", .product(name: "VisualCoreEffectsGraph", package: "VisualCore")]),
        .target(name: "VisualCoreUI",
                dependencies: ["VisualCoreRendering", .product(name: "VisualCoreDiagnostics", package: "VisualCore"),
                               .product(name: "VisualCoreScenes", package: "VisualCore"),  // R03-F08 T-R03F08-002
                               .product(name: "VisualCoreParameters", package: "VisualCore"),
                               .product(name: "VisualCoreSimulation", package: "VisualCore"),
                               // R03-G02-06 T-005: SceneTextSize reads HUDScale.
                               .product(name: "VisualCoreExperience", package: "VisualCore"),
                               // R03-G05-06 T-008: SceneInputHost's pointer events carry Vec2.
                               .product(name: "VisualCoreMath", package: "VisualCore")]),
        .target(name: "VisualCoreAudio", dependencies: [.product(name: "VisualCoreAudioDSP", package: "VisualCore")],
                linkerSettings: [.linkedFramework("AVFAudio")]),
        .target(name: "VisualCoreAutomation", dependencies: ["VisualCoreRendering", .product(name: "VisualCoreDiagnostics", package: "VisualCore")]),
        .target(name: "VisualCoreExperienceHost",
                dependencies: ["VisualCoreRendering", "VisualCoreUI", .product(name: "VisualCoreExperience", package: "VisualCore"),
                               .product(name: "VisualCoreDiagnostics", package: "VisualCore"),
                               .product(name: "VisualCoreMath", package: "VisualCore"),
                               .product(name: "VisualCoreScenes", package: "VisualCore"),
                               .product(name: "VisualCoreSimulation", package: "VisualCore")],
                resources: [.process("Resources")]),
        // Feature 194 (UA-F08): the StoreKit 2 store client, the scripted fake (DEBUG || VISUALCORE_AUTOMATION only)
        // and the purchase controller over VisualCoreExperience's entitlement policy.
        .target(name: "VisualCoreStore",
                dependencies: [.product(name: "VisualCoreExperience", package: "VisualCore")],
                linkerSettings: [.linkedFramework("StoreKit")]),
        .testTarget(name: "VisualCoreStoreTests",
                    dependencies: ["VisualCoreStore", .product(name: "VisualCoreExperience", package: "VisualCore")]),
        .testTarget(name: "VisualCoreExperienceHostTests",
                    dependencies: ["VisualCoreExperienceHost", "VisualCoreRendering", "CVisualCoreGL", "VisualCoreUI",
                                   .product(name: "VisualCoreSimulation", package: "VisualCore"),
                                   .product(name: "VisualCoreExperience", package: "VisualCore"),
                                   .product(name: "VisualCoreDiagnostics", package: "VisualCore"),
                                   .product(name: "VisualCoreTestSupport", package: "VisualCore"),
                                   .product(name: "VisualCoreMath", package: "VisualCore"),
                                   .product(name: "VisualCoreScenes", package: "VisualCore")]),
        .testTarget(name: "VisualCoreUITests", dependencies: ["VisualCoreUI", "VisualCoreRendering",
                                                             .product(name: "VisualCoreScenes", package: "VisualCore"),
                                                             .product(name: "VisualCoreMath", package: "VisualCore"),
                                                             .product(name: "VisualCoreParameters", package: "VisualCore"),
                                                             .product(name: "VisualCoreSimulation", package: "VisualCore"),
                                                             .product(name: "VisualCoreExperience", package: "VisualCore")]),
        .testTarget(name: "VisualCoreAudioTests",
                    dependencies: ["VisualCoreAudio", .product(name: "VisualCoreAudioDSP", package: "VisualCore")]),
        .testTarget(name: "VisualCoreAutomationTests", dependencies: ["VisualCoreAutomation", "VisualCoreRendering"]),
        .testTarget(name: "VisualCoreEffectsTests",
                    dependencies: ["VisualCoreEffects", "VisualCoreRendering", "CVisualCoreGL",
                                   .product(name: "VisualCoreEffectsGraph", package: "VisualCore"),
                                   // R04-F05: the glow stills draw tubes through the lit part drawing.
                                   .product(name: "VisualCoreMath", package: "VisualCore"),
                                   .product(name: "VisualCoreScenes", package: "VisualCore"),
                                   .product(name: "VisualCoreTestSupport", package: "VisualCore")]),
        .testTarget(name: "VisualCoreRenderingTests",
                    dependencies: ["VisualCoreRendering", "CVisualCoreGL",
                                   .product(name: "VisualCoreShaderSource", package: "VisualCore"),
                                   .product(name: "VisualCoreTestSupport", package: "VisualCore"),
                                   .product(name: "VisualCoreDiagnostics", package: "VisualCore"),
                                   .product(name: "VisualCoreMath", package: "VisualCore"),
                                   .product(name: "VisualCoreSimulation", package: "VisualCore"),
                                   .product(name: "VisualCoreScenes", package: "VisualCore"),
                                   .product(name: "VisualCorePersistence", package: "VisualCore"),
                                   .product(name: "VisualCoreParameters", package: "VisualCore")]),
    ],
    swiftLanguageModes: [.v6]
)
