// ColorAlchemySpiresCandidateTests — feature R03-G05-10 T-R03G0510-016 (agent K) (US1; FR-R03G0510-001, 003, 011),
// updated at X-R03-G05's follow-through (2026-12-05). Color Alchemy Spires (R03-G05) was a candidate from R03-G05-10
// until X-R03-G05 and is now integrated: it is listed once in `ExperienceRegistry.all` with its scenario manifest (141
// scenarios: 9 standard, `full-playthrough`, `hero`, 80 acceptance, 50 fault), its schema-1 snapshot example
// (`ColorAlchemySpiresExperienceCore.schemaOneMigrationExample()`; the migration check finds nothing missing for the
// schema-2 core) and opening seed 0 (cas-001), and no longer in `ExperienceRegistry.candidates` (now empty). The
// bundled catalog makes it available, so without `-vcCandidates` 55 experiences are available (A01–A25,
// R02-G01 … R02-G25 and R03-G01 … R03-G05). As a premium experience it is refused without the entitlement (the
// paywall when chosen, nothing built; the session itself answers `.refused(.notEntitled)` as the purchase scenario
// `locked-without-entitlement` expects) and opens with it.
// Modelled on `HarmonicArchipelagoCandidateTests` as updated at X-R03-G04, `AppModelTests`, `EntitlementGateTests`
// and `ScenarioLaunch.purchase`. Bounded waits only (2 s in 10 ms steps).
// R03-G09-10 T-R03G0910-016 (agent G): adopts the shared `CandidateRegistrationChecks` (research R2 D4); each
// test method keeps its name and its assertions and messages word for word, made by one call on `subject`.
import Foundation
import ColorAlchemySpiresScene
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreStore
import XCTest
@testable import VisualCoreApp

/// The app unit tests of Color Alchemy Spires as an integrated premium experience: registration, catalog and
/// entitlement.
@MainActor
final class ColorAlchemySpiresCandidateTests: XCTestCase {
    /// The catalog id of Color Alchemy Spires.
    private static let rawID = "r03-g05.color-alchemy-spires"
    /// Color Alchemy Spires as the shared checks name it (research R2 D4): integrated since X-R03-G05, opening cas-001,
    /// 141 scenarios, its `schemaOneMigrationExample()`; no fresh-digest check (none in this file).
    private static let subject = CandidateRegistrationChecks.Subject(
        rawID: rawID, displayName: "Color Alchemy Spires", gateCode: "X-R03-G05",
        actionIDs: ColorAlchemySpiresExperienceCore.actionIDs,
        schemaVersion: ColorAlchemySpiresExperienceCore.schemaVersion,
        openingLevel: "cas-001", scenarioCount: 141, state: .integrated, checksCatalogFlags: true,
        example: .migration { ColorAlchemySpiresExperienceCore.schemaOneMigrationExample() },
        freshDigest: nil)

    // MARK: Registration

    /// X-R03-G05: integrated, once in `all`, no longer a candidate, with opening seed 0, the core's controls and a
    /// schema-1 example (the migration check reports nothing missing for the earlier schema 1 of the schema-2 core).
    func testColorAlchemySpiresIsIntegratedWithItsExampleAndNotACandidate() async throws {
        try await CandidateRegistrationChecks.registration(Self.subject, in: self)
    }

    #if DEBUG
    /// The registration carries its scenario manifest (141 valid scenarios for its own id, a round-three game), so the
    /// verification runner can open it; it is one of the runner's targets.
    func testTheCandidateCarriesAValidScenarioManifest() throws {
        try CandidateRegistrationChecks.scenarioManifest(Self.subject, in: self)
    }
    #endif

    // MARK: Catalog

    /// X-R03-G05: the bundled catalog makes Color Alchemy Spires available; without `-vcCandidates` every integrated
    /// experience is available (as the catalog's own flags say), the registry is `all` and the launcher shows its
    /// tile.
    func testWithoutTheCandidatesArgumentTheIntegratedAreAvailableWithColorAlchemySpires() throws {
        try CandidateRegistrationChecks.catalog(Self.subject, candidatesArgument: false, in: self)
    }

    /// With `-vcCandidates` (no candidates left) Color Alchemy Spires stays available and registered once.
    func testTheCandidatesArgumentKeepsColorAlchemySpiresAvailableAndRegistered() throws {
        try CandidateRegistrationChecks.catalog(Self.subject, candidatesArgument: true, in: self)
    }

    // MARK: Entitlement

    /// FR-R03G0510-011: the session refuses the premium open without the entitlement before anything is built
    /// (`.refused(.notEntitled)`, as `ScenarioLaunch.purchase` checks for `locked-without-entitlement`).
    func testTheSessionRefusesColorAlchemySpiresWithoutTheEntitlementAndBuildsNothing() async throws {
        try await CandidateRegistrationChecks.refusedWithoutEntitlement(Self.subject, by: .session, in: self)
    }

    /// With `-vcCandidates` and a store that owns nothing, choosing Color Alchemy Spires shows the paywall and opens
    /// nothing; the launch argument's open (not chosen) is refused silently.
    func testWithoutTheEntitlementTheModelRefusesColorAlchemySpires() async throws {
        try await CandidateRegistrationChecks.refusedWithoutEntitlement(Self.subject, by: .model, in: self)
    }

    /// With `-vcCandidates` and the premium entitlement Color Alchemy Spires opens in the session and closes again.
    func testWithTheEntitlementColorAlchemySpiresOpens() async throws {
        try await CandidateRegistrationChecks.opensWithEntitlement(Self.subject, in: self)
    }
}
