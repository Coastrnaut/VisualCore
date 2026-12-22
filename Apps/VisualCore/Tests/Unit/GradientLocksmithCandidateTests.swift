// GradientLocksmithCandidateTests — feature R03-G06-10 T-R03G0610-016 (agent K) (US1; FR-R03G0610-001, 003, 011),
// updated at X-R03-G06's follow-through (2026-12-06). Gradient Locksmith (R03-G06) was a candidate from R03-G06-10
// until X-R03-G06 and is now integrated: it is listed once in `ExperienceRegistry.all` with its scenario manifest (141
// scenarios: 9 standard, `full-playthrough`, `hero`, 80 acceptance, 50 fault), its schema-1 snapshot example
// (`GradientLocksmithExperienceCore.schemaOneMigrationExample()`; the migration check finds nothing missing for the
// schema-2 core) and opening seed 0 (gl-001), and no longer in `ExperienceRegistry.candidates` (now empty). The
// bundled catalog makes it available, so without `-vcCandidates` 56 experiences are available (A01–A25,
// R02-G01 … R02-G25 and R03-G01 … R03-G06). As a premium experience it is refused without the entitlement (the
// paywall when chosen, nothing built; the session itself answers `.refused(.notEntitled)` as the purchase scenario
// `locked-without-entitlement` expects) and opens with it.
// Modelled on `ColorAlchemySpiresCandidateTests` as updated at X-R03-G05, `AppModelTests`, `EntitlementGateTests`
// and `ScenarioLaunch.purchase`. Bounded waits only (2 s in 10 ms steps).
// R03-G09-10 T-R03G0910-016 (agent G): adopts the shared `CandidateRegistrationChecks` (research R2 D4); each
// test method keeps its name and its assertions and messages word for word, made by one call on `subject`.
import Foundation
import GradientLocksmithScene
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreStore
import XCTest
@testable import VisualCoreApp

/// The app unit tests of Gradient Locksmith as an integrated premium experience: registration, catalog and
/// entitlement.
@MainActor
final class GradientLocksmithCandidateTests: XCTestCase {
    /// The catalog id of Gradient Locksmith.
    private static let rawID = "r03-g06.gradient-locksmith"
    /// Gradient Locksmith as the shared checks name it (research R2 D4): integrated since X-R03-G06, opening gl-001,
    /// 141 scenarios, its `schemaOneMigrationExample()`; no fresh-digest check (none in this file).
    private static let subject = CandidateRegistrationChecks.Subject(
        rawID: rawID, displayName: "Gradient Locksmith", gateCode: "X-R03-G06",
        actionIDs: GradientLocksmithExperienceCore.actionIDs,
        schemaVersion: GradientLocksmithExperienceCore.schemaVersion,
        openingLevel: "gl-001", scenarioCount: 141, state: .integrated, checksCatalogFlags: true,
        example: .migration { GradientLocksmithExperienceCore.schemaOneMigrationExample() },
        freshDigest: nil)

    // MARK: Registration

    /// X-R03-G06: integrated, once in `all`, no longer a candidate, with opening seed 0, the core's controls and a
    /// schema-1 example (the migration check reports nothing missing for the earlier schema 1 of the schema-2 core).
    func testGradientLocksmithIsIntegratedWithItsExampleAndNotACandidate() async throws {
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

    /// X-R03-G06: the bundled catalog makes Gradient Locksmith available; without `-vcCandidates` every integrated
    /// experience is available (as the catalog's own flags say), the registry is `all` and the launcher shows its
    /// tile.
    func testWithoutTheCandidatesArgumentTheIntegratedAreAvailableWithGradientLocksmith() throws {
        try CandidateRegistrationChecks.catalog(Self.subject, candidatesArgument: false, in: self)
    }

    /// With `-vcCandidates` (no candidates left) Gradient Locksmith stays available and registered once.
    func testTheCandidatesArgumentKeepsGradientLocksmithAvailableAndRegistered() throws {
        try CandidateRegistrationChecks.catalog(Self.subject, candidatesArgument: true, in: self)
    }

    // MARK: Entitlement

    /// FR-R03G0610-011: the session refuses the premium open without the entitlement before anything is built
    /// (`.refused(.notEntitled)`, as `ScenarioLaunch.purchase` checks for `locked-without-entitlement`).
    func testTheSessionRefusesGradientLocksmithWithoutTheEntitlementAndBuildsNothing() async throws {
        try await CandidateRegistrationChecks.refusedWithoutEntitlement(Self.subject, by: .session, in: self)
    }

    /// With `-vcCandidates` and a store that owns nothing, choosing Gradient Locksmith shows the paywall and opens
    /// nothing; the launch argument's open (not chosen) is refused silently.
    func testWithoutTheEntitlementTheModelRefusesGradientLocksmith() async throws {
        try await CandidateRegistrationChecks.refusedWithoutEntitlement(Self.subject, by: .model, in: self)
    }

    /// With `-vcCandidates` and the premium entitlement Gradient Locksmith opens in the session and closes again.
    func testWithTheEntitlementGradientLocksmithOpens() async throws {
        try await CandidateRegistrationChecks.opensWithEntitlement(Self.subject, in: self)
    }
}
