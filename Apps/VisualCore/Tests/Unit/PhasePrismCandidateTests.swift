// PhasePrismCandidateTests — feature R03-G08-10 T-R03G0810-027 (agent K) (US1; FR-R03G0810-001, 003, 011),
// updated at X-R03-G08's follow-through (2026-12-11). Phase Prism (R03-G08) was a candidate from R03-G08-10 until
// X-R03-G08 and is now integrated: it is listed once in `ExperienceRegistry.all` with its scenario manifest (141
// scenarios: 9 standard, `full-playthrough`, `hero`, 80 acceptance, 50 fault), its schema-1 snapshot example
// (`PhasePrismExperienceCore.schemaOneMigrationExample()`, the shared `SchemaOneExampling`; the migration check finds
// nothing missing for the schema-2 core, and the example restores to the fresh preparation's digest) and opening
// seed 0 (pp-001), and no longer in `ExperienceRegistry.candidates` (now empty). The bundled catalog makes it
// available, so without `-vcCandidates` 58 experiences are available (A01–A25, R02-G01 … R02-G25 and
// R03-G01 … R03-G08). As a premium experience it is refused without the entitlement (the paywall when chosen,
// nothing built; the session itself answers `.refused(.notEntitled)` as the purchase scenario
// `locked-without-entitlement` expects) and opens with it.
// Modelled on `BesselFountainCandidateTests` as updated at X-R03-G07, `AppModelTests`, `EntitlementGateTests`
// and `ScenarioLaunch.purchase`. Bounded waits only (2 s in 10 ms steps).
// R03-G09-10 T-R03G0910-016 (agent G): adopts the shared `CandidateRegistrationChecks` (research R2 D4); each
// test method keeps its name and its assertions and messages word for word, made by one call on `subject`.
import Foundation
import PhasePrismScene
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreStore
import XCTest
@testable import VisualCoreApp

/// The app unit tests of Phase Prism as an integrated premium experience: registration, catalog and
/// entitlement.
@MainActor
final class PhasePrismCandidateTests: XCTestCase {
    /// The catalog id of Phase Prism.
    private static let rawID = "r03-g08.phase-prism"
    /// Phase Prism as the shared checks name it (research R2 D4): integrated since X-R03-G08, opening pp-001,
    /// 141 scenarios, its `schemaOneMigrationExample()`; the fresh digest at seed 0 is checked.
    private static let subject = CandidateRegistrationChecks.Subject(
        rawID: rawID, displayName: "Phase Prism", gateCode: "X-R03-G08",
        actionIDs: PhasePrismExperienceCore.actionIDs,
        schemaVersion: PhasePrismExperienceCore.schemaVersion,
        openingLevel: "pp-001", scenarioCount: 141, state: .integrated, checksCatalogFlags: true,
        example: .migration { PhasePrismExperienceCore.schemaOneMigrationExample() },
        freshDigest: CandidateRegistrationChecks.freshDigest(of: PhasePrismExperienceCore.self, rawID: rawID))

    // MARK: Registration

    /// X-R03-G08: integrated, once in `all`, no longer a candidate, with opening seed 0, the core's controls and a
    /// schema-1 example (the migration check reports nothing missing for the earlier schema 1 of the schema-2 core).
    func testPhasePrismIsIntegratedWithItsExampleAndNotACandidate() async throws {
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

    /// X-R03-G08: the bundled catalog makes Phase Prism available; without `-vcCandidates` every integrated
    /// experience is available (as the catalog's own flags say), the registry is `all` and the launcher shows its
    /// tile.
    func testWithoutTheCandidatesArgumentTheIntegratedAreAvailableWithPhasePrism() throws {
        try CandidateRegistrationChecks.catalog(Self.subject, candidatesArgument: false, in: self)
    }

    /// With `-vcCandidates` (no candidates left) Phase Prism stays available and registered once.
    func testTheCandidatesArgumentKeepsPhasePrismAvailableAndRegistered() throws {
        try CandidateRegistrationChecks.catalog(Self.subject, candidatesArgument: true, in: self)
    }

    // MARK: Entitlement

    /// FR-R03G0810-011: the session refuses the premium open without the entitlement before anything is built
    /// (`.refused(.notEntitled)`, as `ScenarioLaunch.purchase` checks for `locked-without-entitlement`).
    func testTheSessionRefusesPhasePrismWithoutTheEntitlementAndBuildsNothing() async throws {
        try await CandidateRegistrationChecks.refusedWithoutEntitlement(Self.subject, by: .session, in: self)
    }

    /// With `-vcCandidates` and a store that owns nothing, choosing Phase Prism shows the paywall and opens nothing;
    /// the launch argument's open (not chosen) is refused silently.
    func testWithoutTheEntitlementTheModelRefusesPhasePrism() async throws {
        try await CandidateRegistrationChecks.refusedWithoutEntitlement(Self.subject, by: .model, in: self)
    }

    /// With `-vcCandidates` and the premium entitlement Phase Prism opens in the session and closes again.
    func testWithTheEntitlementPhasePrismOpens() async throws {
        try await CandidateRegistrationChecks.opensWithEntitlement(Self.subject, in: self)
    }
}
