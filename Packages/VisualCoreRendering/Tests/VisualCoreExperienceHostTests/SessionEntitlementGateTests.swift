// SessionEntitlementGateTests — feature 194 (UA-F08) T-U08-006 (US1; FR-U08-007; SC-U08-002). Gate 2: the session
// refuses a premium request without the entitlement before anything is built or prepared, whatever path asked for
// it; with the entitlement, and for every free request, it opens as before. Test-only.
import XCTest
import VisualCoreExperience
@testable import VisualCoreExperienceHost

@MainActor
final class SessionEntitlementGateTests: XCTestCase {
    func testAPremiumRequestWithoutEntitlementIsRefusedAndNothingIsPrepared() async {
        let session = ExperienceSession()
        defer { session.close() }
        var (request, probe) = sampleRequest()
        request.tier = .premium
        request.entitled = false
        let result = await session.open(request)
        XCTAssertEqual(result, .refused(.notEntitled))
        XCTAssertEqual(probe.makes, 0, "nothing is built for a refused open")
        XCTAssertEqual(session.state, .idle)
        XCTAssertNil(session.experience)
        XCTAssertNil(session.renderHost)
        XCTAssertEqual(session.diagnostics.opens, 0)
    }

    func testARefusedPremiumRequestLeavesTheOpenExperienceRunning() async {
        let session = ExperienceSession()
        defer { session.close() }
        let (free, freeProbe) = sampleRequest()
        let opened = await session.open(free)
        XCTAssertEqual(opened, .running)
        var (premium, premiumProbe) = sampleRequest()
        premium.tier = .premium
        let refused = await session.open(premium)
        XCTAssertEqual(refused, .refused(.notEntitled))
        XCTAssertEqual(premiumProbe.makes, 0)
        XCTAssertEqual(session.state, .running)
        XCTAssertTrue(session.experience === freeProbe.shell, "the refusal does not close what is open")
    }

    func testAPremiumRequestWithEntitlementOpens() async {
        let session = ExperienceSession()
        defer { session.close() }
        var (request, probe) = sampleRequest()
        request.tier = .premium
        request.entitled = true
        let result = await session.open(request)
        XCTAssertEqual(result, .running)
        XCTAssertEqual(probe.makes, 1)
    }

    func testAFreeRequestOpensWithoutEntitlement() async {
        let session = ExperienceSession()
        defer { session.close() }
        let (request, probe) = sampleRequest()
        XCTAssertEqual(request.tier, .free)
        XCTAssertFalse(request.entitled)
        let result = await session.open(request)
        XCTAssertEqual(result, .running)
        XCTAssertEqual(probe.makes, 1)
    }
}
