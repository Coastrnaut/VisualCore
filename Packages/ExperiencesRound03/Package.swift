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
        // R03-G01-01: Harmonic Helix's rule kernel, a candidate until X-R03-G01.
        .library(name: "HarmonicHelixCore", targets: ["HarmonicHelixCore"]),
    ],
    dependencies: [
        .package(name: visualCore, path: "../VisualCore"),
    ],
    targets: [
        // R03-G01-01: Harmonic Helix's pure rule kernel (levels, field, play, puzzle contract).
        .target(name: "HarmonicHelixCore",
                dependencies: [.product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "HarmonicHelix/Core",
                // R03-G01-03: the compiled, digest-checked 100-level curriculum (regenerated only by its test).
                resources: [.copy("Resources/HarmonicHelixCurriculum.json")]),
        .testTarget(name: "HarmonicHelixCoreTests",
                    dependencies: ["HarmonicHelixCore",
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore)],
                    path: "HarmonicHelix/CoreTests"),
    ]
)
