// HarmonicHelixCandidateTests — feature R03-G01-10 T-R03G0110-013 (agent G) (US1; FR-R03G0110-003, 011; research
// R1, R7), updated at X-R03-G01's follow-through (2026-12-03). Harmonic Helix (R03-G01) was a candidate from
// R03-G01-10 until X-R03-G01 and is now integrated: it is listed once in `ExperienceRegistry.all` with its scenario
// manifest (141 scenarios), its schema-1 snapshot example (the migration check finds nothing missing) and opening seed
// 0, and no longer in `ExperienceRegistry.candidates`; the bundled catalog makes it available, so every integrated
// experience (51 at X-R03-G01) is available without `-vcCandidates`. As a premium experience it is refused without
// the entitlement (the paywall when chosen, nothing built; the session itself answers `.refused(.notEntitled)` as the
// purchase scenario `locked-without-entitlement` expects) and opens with it.
// Modelled on `AppModelTests.testTheCandidatesArgumentMakesTheCandidatesAvailableAndRegistersThem`,
// `EntitlementGateTests` and `ScenarioLaunch.purchase`. Bounded waits only (2 s in 10 ms steps).
// R03-G09-10 T-R03G0910-016 (agent G): adopts the shared `CandidateRegistrationChecks` (research R2 D4); each
// test method keeps its name and its assertions and messages word for word, made by one call on `subject`.
import Foundation
import HarmonicHelixScene
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreStore
import XCTest
@testable import VisualCoreApp

/// The app unit tests of Harmonic Helix as an integrated premium experience: registration, catalog and
/// entitlement.
@MainActor
final class HarmonicHelixCandidateTests: XCTestCase {
    /// The catalog id of Harmonic Helix.
    private static let rawID = "r03-g01.harmonic-helix"
    /// Harmonic Helix as the shared checks name it (research R2 D4): integrated since X-R03-G01, opening hh-001,
    /// 141 scenarios, its `schemaOneExample()` snapshot; no catalog-flags or fresh-digest check (none in this file).
    private static let subject = CandidateRegistrationChecks.Subject(
        rawID: rawID, displayName: "Harmonic Helix", gateCode: "X-R03-G01",
        actionIDs: HarmonicHelixExperienceCore.actionIDs,
        schemaVersion: HarmonicHelixExperienceCore.schemaVersion,
        openingLevel: "hh-001", scenarioCount: 141, state: .integrated, checksCatalogFlags: false,
        example: .snapshot { HarmonicHelixExperienceCore.schemaOneExample() },
        freshDigest: nil)

    // MARK: Registration

    /// X-R03-G01: integrated, once in `all`, no longer a candidate, with opening seed 0, the core's 12 controls and a
    /// schema-1 example (the migration check reports nothing missing for the earlier schema 1 of the schema-2 core).
    func testHarmonicHelixIsIntegratedWithItsExampleAndNotACandidate() async throws {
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

    /// X-R03-G01: the bundled catalog makes Harmonic Helix available; without `-vcCandidates` every integrated
    /// experience is available, the registry is `all` and the launcher shows the Harmonic Helix tile.
    func testWithoutTheCandidatesArgumentTheIntegratedAreAvailableWithHarmonicHelix() throws {
        try CandidateRegistrationChecks.catalog(Self.subject, candidatesArgument: false, in: self)
    }

    /// With `-vcCandidates` (no candidates left) Harmonic Helix stays available and registered once.
    func testTheCandidatesArgumentKeepsHarmonicHelixAvailableAndRegistered() throws {
        try CandidateRegistrationChecks.catalog(Self.subject, candidatesArgument: true, in: self)
    }

    // MARK: Entitlement

    /// FR-R03G0110-011, research R7: the session refuses the premium open without the entitlement before anything is
    /// built (`.refused(.notEntitled)`, as `ScenarioLaunch.purchase` checks for `locked-without-entitlement`).
    func testTheSessionRefusesHarmonicHelixWithoutTheEntitlementAndBuildsNothing() async throws {
        try await CandidateRegistrationChecks.refusedWithoutEntitlement(Self.subject, by: .session, in: self)
    }

    /// With `-vcCandidates` and a store that owns nothing, choosing Harmonic Helix shows the paywall and opens
    /// nothing; the launch argument's open (not chosen) is refused silently.
    func testWithoutTheEntitlementTheModelRefusesHarmonicHelix() async throws {
        try await CandidateRegistrationChecks.refusedWithoutEntitlement(Self.subject, by: .model, in: self)
    }

    /// With `-vcCandidates` and the premium entitlement Harmonic Helix opens in the session and closes again.
    func testWithTheEntitlementHarmonicHelixOpens() async throws {
        try await CandidateRegistrationChecks.opensWithEntitlement(Self.subject, in: self)
    }
}
