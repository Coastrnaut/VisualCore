// RippleClockworkCandidateTests — feature R03-G02-10 T-R03G0210-015 (agent J) (US1; FR-R03G0210-001, 003, 011),
// updated at X-R03-G02's follow-through (2026-12-03). Ripple Clockwork (R03-G02) was a candidate from R03-G02-10
// until X-R03-G02 and is now integrated: it is listed once in `ExperienceRegistry.all` with its scenario manifest (141
// scenarios: 9 standard, `full-playthrough`, `hero`, 80 acceptance, 50 fault), its schema-1 snapshot example (the
// migration check finds nothing missing for the schema-2 core) and opening seed 0 (rc-001), and no longer in
// `ExperienceRegistry.candidates` (empty since X-R03-G03). The bundled catalog makes it available, so without
// `-vcCandidates` every integrated experience is available (52 at X-R03-G02, 53 at X-R03-G03). As a
// premium experience it is refused without the entitlement (the paywall when chosen, nothing built; the session
// itself answers `.refused(.notEntitled)` as the purchase scenario `locked-without-entitlement` expects) and opens
// with it.
// Modelled on `HarmonicHelixCandidateTests` as written at R03-G01-10 (T-R03G0110-013), `AppModelTests`,
// `EntitlementGateTests` and `ScenarioLaunch.purchase`. Bounded waits only (2 s in 10 ms steps).
// R03-G09-10 T-R03G0910-016 (agent G): adopts the shared `CandidateRegistrationChecks` (research R2 D4); each
// test method keeps its name and its assertions and messages word for word, made by one call on `subject`.
import Foundation
import RippleClockworkScene
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreStore
import XCTest
@testable import VisualCoreApp

/// The app unit tests of Ripple Clockwork as an integrated premium experience: registration, catalog and
/// entitlement.
@MainActor
final class RippleClockworkCandidateTests: XCTestCase {
    /// The catalog id of Ripple Clockwork.
    private static let rawID = "r03-g02.ripple-clockwork"
    /// Ripple Clockwork as the shared checks name it (research R2 D4): integrated since X-R03-G02, opening rc-001,
    /// 141 scenarios, its `schemaOneMigrationExample()`; no fresh-digest check (none in this file).
    private static let subject = CandidateRegistrationChecks.Subject(
        rawID: rawID, displayName: "Ripple Clockwork", gateCode: "X-R03-G02",
        actionIDs: RippleClockworkExperienceCore.actionIDs,
        schemaVersion: RippleClockworkExperienceCore.schemaVersion,
        openingLevel: "rc-001", scenarioCount: 141, state: .integrated, checksCatalogFlags: true,
        example: .migration { RippleClockworkExperienceCore.schemaOneMigrationExample() },
        freshDigest: nil)

    // MARK: Registration

    /// X-R03-G02: integrated, once in `all`, no longer a candidate, with opening seed 0, the core's controls and a
    /// schema-1 example (the migration check reports nothing missing for the earlier schema 1 of the schema-2 core).
    func testRippleClockworkIsIntegratedWithItsExampleAndNotACandidate() async throws {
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

    /// X-R03-G02: the bundled catalog makes Ripple Clockwork available; without `-vcCandidates` every integrated
    /// experience is available (as the catalog's own flags say), the registry is `all` and the launcher shows its
    /// tile.
    func testWithoutTheCandidatesArgumentTheIntegratedAreAvailableWithRippleClockwork() throws {
        try CandidateRegistrationChecks.catalog(Self.subject, candidatesArgument: false, in: self)
    }

    /// With `-vcCandidates` (only later candidates added) Ripple Clockwork stays available and registered once.
    func testTheCandidatesArgumentKeepsRippleClockworkAvailableAndRegistered() throws {
        try CandidateRegistrationChecks.catalog(Self.subject, candidatesArgument: true, in: self)
    }

    // MARK: Entitlement

    /// FR-R03G0210-011: the session refuses the premium open without the entitlement before anything is built
    /// (`.refused(.notEntitled)`, as `ScenarioLaunch.purchase` checks for `locked-without-entitlement`).
    func testTheSessionRefusesRippleClockworkWithoutTheEntitlementAndBuildsNothing() async throws {
        try await CandidateRegistrationChecks.refusedWithoutEntitlement(Self.subject, by: .session, in: self)
    }

    /// With `-vcCandidates` and a store that owns nothing, choosing Ripple Clockwork shows the paywall and opens
    /// nothing; the launch argument's open (not chosen) is refused silently.
    func testWithoutTheEntitlementTheModelRefusesRippleClockwork() async throws {
        try await CandidateRegistrationChecks.refusedWithoutEntitlement(Self.subject, by: .model, in: self)
    }

    /// With `-vcCandidates` and the premium entitlement Ripple Clockwork opens in the session and closes again.
    func testWithTheEntitlementRippleClockworkOpens() async throws {
        try await CandidateRegistrationChecks.opensWithEntitlement(Self.subject, in: self)
    }
}
