// RegistryReportTests — feature 187 T-U01-015 (FR-U01-050, FR-U01-051; SC-U01-007; data-model section 10).
import Foundation
import Testing
@testable import VisualCoreExperience

@Suite struct RegistryReportTests {
    private func manifest(available: [Int]) throws -> CatalogManifest {
        try CatalogManifest(data: ManifestBuilder.changing { b in available.forEach { b.set($0, "available", true) } })
    }

    private func id(_ text: String) -> ExperienceID { ExperienceID(rawValue: text)! }

    @Test func matchingSetsAreAMatch() throws {
        let report = try manifest(available: [0, 2]).registryReport(registered: [id("a03.e3"), id("a01.e1")])
        #expect(report.isMatch)
        #expect(report.missingRegistrations.isEmpty && report.unexpectedRegistrations.isEmpty && report.duplicates.isEmpty)
    }

    @Test func availableEntryWithoutARegistrationIsListed() throws {
        let report = try manifest(available: [2, 0, 30]).registryReport(registered: [id("a01.e1")])
        #expect(!report.isMatch)
        #expect(report.missingRegistrations == [id("a03.e3"), id("r02-g06.e31")])
        #expect(report.unexpectedRegistrations.isEmpty && report.duplicates.isEmpty)
    }

    @Test func registrationWithoutAnAvailableEntryIsListed() throws {
        // a02.e2 is in the catalog but not available; z-ids are not in the catalog at all.
        let report = try manifest(available: [0]).registryReport(registered: [id("a01.e1"), id("r12-g25.nowhere"), id("a02.e2")])
        #expect(!report.isMatch)
        #expect(report.unexpectedRegistrations == [id("a02.e2"), id("r12-g25.nowhere")])
        #expect(report.missingRegistrations.isEmpty && report.duplicates.isEmpty)
    }

    @Test func duplicateRegistrationIsListedOnce() throws {
        let report = try manifest(available: [0, 1]).registryReport(registered: [id("a02.e2"), id("a01.e1"), id("a02.e2"), id("a02.e2")])
        #expect(!report.isMatch)
        #expect(report.duplicates == [id("a02.e2")])
        #expect(report.missingRegistrations.isEmpty && report.unexpectedRegistrations.isEmpty)
    }

    @Test func todaysCatalogWithTheIntegratedExperiencesRegisteredIsAMatch() throws {
        let manifest = try CatalogFixture.manifest()
        let integrated = ["a01.generative-art-studio", "a02.fluid-art-playground", "a03.fractal-explorer",
                         "a04.particle-universe", "a05.infinite-geometry",
                         "a06.visualcore-music-lab", "a07.audio-odyssey",
                         "a08.oscilloscope-studio", "a09.digital-aquarium",
                         "a10.neon-arcade", "a11.physics-playground", "a12.tiny-worlds",
                         "a13.light-maze",
                         "a14.solar-system-explorer",
                         "a15.molecular-explorer",
                         "a16.simulation-lab",
                         "a17.interactive-anatomy",
                         "a18.ambient-clock",
                         "a19.living-wallpapers",
                         "a20.digital-zen-garden",
                         "a21.aurora",
                         "a22.shader-studio",
                         "a23.visual-programming-lab",
                         "a24.graphics-benchmark-lab",
                         "a25.effects-composer",
                         "r02-g01.aurora-loom",
                         "r02-g02.lissajous-labyrinth",
                         "r02-g03.wave-knot-keeper",
                         "r02-g04.hue-compass",
                         "r02-g05.colorfall-canyons",
                         "r02-g06.chrono-constellator",
                         "r02-g07.amethyst-escape",
                         "r02-g08.faceted-forge",
                         "r02-g09.nocturne-garden",
                         "r02-g10.backwards-aurora",
                         "r02-g11.echo-cartographer",
                         "r02-g12.harmonic-bridges",
                         "r02-g13.acoustic-constellator",
                         "r02-g14.moonlit-mechanism",
                         "r02-g15.voxel-origami",
                         "r02-g16.starlit-cartouche",
                         "r02-g17.celestial-eclipse-lab",
                         "r02-g18.apsides-workshop",
                         "r02-g19.microscopic-aurora",
                         "r02-g20.mushroom-weather",
                         "r02-g21.binary-gardens",
                         "r02-g22.mycelium-architect",
                         "r02-g23.erosion-painter",
                         "r02-g24.crystal-quarry",
                         "r02-g25.starlight-surveyors",
                         "r03-g01.harmonic-helix",
                         "r03-g02.ripple-clockwork",
                         "r03-g03.prism-symphony",
                         "r03-g04.harmonic-archipelago",
                         "r03-g05.color-alchemy-spires",
                         "r03-g06.gradient-locksmith",
                         "r03-g07.bessel-fountain",
                         "r03-g08.phase-prism",
                         "r03-g09.polar-waveglass"].compactMap(ExperienceID.init(rawValue:))
        #expect(manifest.registryReport(registered: integrated).isMatch)
        #expect(manifest.registryReport(registered: []).missingRegistrations == integrated)
    }
}
