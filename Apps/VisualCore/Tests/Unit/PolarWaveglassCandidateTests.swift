// PolarWaveglassCandidateTests — feature R03-G09-10 T-R03G0910-032 (agent G) (US1; FR-R03G0910-003, 011; research
// R2 D4). Polar Waveglass (R03-G09) is a candidate of the one app, not an integrated experience: it is the only entry
// of `ExperienceRegistry.candidates` (empty since X-R03-G08 moved Phase Prism to `all`), with its scenario manifest
// (141 scenarios: 9 standard, `full-playthrough`, `hero`, 80 acceptance, 50 fault), its schema-1 snapshot example
// (`PolarWaveglassExperienceCore.schemaOneMigrationExample()`, the shared `SchemaOneExampling`; the migration check
// finds nothing missing for the schema-2 core, and the example restores to the fresh preparation's digest) and
// opening seed 0 (pw-001), and never in `ExperienceRegistry.all`. The bundled catalog keeps it unavailable, so
// without `-vcCandidates` the available count is unchanged (every integrated experience, as the catalog's own flags
// say) and Polar Waveglass is not one of them. With `-vcCandidates` it becomes available and registered after
// `all`; as a premium experience it is then refused without the entitlement (the paywall when chosen, nothing
// built; the session itself answers `.refused(.notEntitled)` as the purchase scenario `locked-without-entitlement`
// expects) and opens with it.
// The seven test methods are named as Phase Prism's candidate-era tests (R03-G08-10 T-R03G0810-027); each is one
// call on the shared `CandidateRegistrationChecks` (`.candidate`), which holds their assertions and messages.
import Foundation
import PolarWaveglassScene
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreStore
import XCTest
@testable import VisualCoreApp

/// The app unit tests of Polar Waveglass as the premium candidate: registration, catalog and entitlement.
@MainActor
final class PolarWaveglassCandidateTests: XCTestCase {
    /// The catalog id of Polar Waveglass.
    private static let rawID = "r03-g09.polar-waveglass"
    /// Polar Waveglass as the shared checks name it (research R2 D4): a candidate until X-R03-G09, opening pw-001,
    /// 141 scenarios, its `schemaOneMigrationExample()` restoring to the fresh digest at seed 0.
    private static let subject = CandidateRegistrationChecks.Subject(
        rawID: rawID, displayName: "Polar Waveglass", gateCode: "X-R03-G09",
        actionIDs: PolarWaveglassExperienceCore.actionIDs,
        schemaVersion: PolarWaveglassExperienceCore.schemaVersion,
        openingLevel: "pw-001", scenarioCount: 141, state: .candidate, checksCatalogFlags: true,
        example: .migration { PolarWaveglassExperienceCore.schemaOneMigrationExample() },
        freshDigest: CandidateRegistrationChecks.freshDigest(of: PolarWaveglassExperienceCore.self, rawID: rawID))

    // MARK: Registration

    /// FR-R03G0910-003: the only candidate, once, outside `all`, with opening seed 0, the core's controls and a
    /// schema-1 example (the migration check reports nothing missing for the earlier schema 1 of the schema-2 core;
    /// the example restores to the fresh preparation's digest).
    func testPolarWaveglassIsTheOnlyCandidateWithItsExampleAndOutsideAll() async throws {
        try await CandidateRegistrationChecks.registration(Self.subject, in: self)
    }

    #if DEBUG
    /// The candidate carries its scenario manifest (141 valid scenarios for its own id, a round-three game), so the
    /// verification runner can open it; it is one of the runner's targets.
    func testTheCandidateCarriesAValidScenarioManifest() throws {
        try CandidateRegistrationChecks.scenarioManifest(Self.subject, in: self)
    }
    #endif

    // MARK: Catalog

    /// FR-R03G0910-011: the bundled catalog keeps Polar Waveglass unavailable; without `-vcCandidates` the available
    /// count is unchanged (every integrated experience, as the catalog's own flags say), the registry is `all` and
    /// the launcher shows no Polar Waveglass tile.
    func testWithoutTheCandidatesArgumentTheAvailableCountIsUnchangedAndPolarWaveglassIsAbsent() throws {
        try CandidateRegistrationChecks.catalog(Self.subject, candidatesArgument: false, in: self)
    }

    /// With `-vcCandidates` the entry becomes available and the candidate is registered after `all`.
    func testTheCandidatesArgumentMakesPolarWaveglassAvailableAndRegistered() throws {
        try CandidateRegistrationChecks.catalog(Self.subject, candidatesArgument: true, in: self)
    }

    // MARK: Entitlement

    /// FR-R03G0910-011: the session refuses the premium open without the entitlement before anything is built
    /// (`.refused(.notEntitled)`, as `ScenarioLaunch.purchase` checks for `locked-without-entitlement`).
    func testTheSessionRefusesPolarWaveglassWithoutTheEntitlementAndBuildsNothing() async throws {
        try await CandidateRegistrationChecks.refusedWithoutEntitlement(Self.subject, by: .session, in: self)
    }

    /// With `-vcCandidates` and a store that owns nothing, choosing Polar Waveglass shows the paywall and opens
    /// nothing; the launch argument's open (not chosen) is refused silently.
    func testWithoutTheEntitlementTheModelRefusesPolarWaveglass() async throws {
        try await CandidateRegistrationChecks.refusedWithoutEntitlement(Self.subject, by: .model, in: self)
    }

    /// With `-vcCandidates` and the premium entitlement Polar Waveglass opens in the session and closes again.
    func testWithTheEntitlementPolarWaveglassOpens() async throws {
        try await CandidateRegistrationChecks.opensWithEntitlement(Self.subject, in: self)
    }
}
