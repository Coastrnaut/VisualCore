// HostedUIViewTests — feature R03-G02-10 T-R03G0210-004 (FR-R03G0210-012): the hosted-view wrapper and the
// single-view host lifted from Harmonic Helix.
import UIKit
import XCTest
@testable import VisualCoreUI

@MainActor
final class HostedUIViewTests: XCTestCase {
    func testHostIsNotAnElementAndCarriesIdentifier() {
        let host = SingleViewHost(identifier: "test.host")
        XCTAssertFalse(host.isAccessibilityElement)
        XCTAssertEqual(host.accessibilityIdentifier, "test.host")
        XCTAssertEqual(host.backgroundColor, .clear)
        XCTAssertNil(host.shown)
    }

    func testInstallPinsViewToBounds() {
        let host = SingleViewHost(identifier: "test.host")
        host.frame = CGRect(x: 0, y: 0, width: 200, height: 120)
        let view = UIView()
        host.install(view)
        XCTAssertTrue(host.shown === view)
        XCTAssertTrue(view.superview === host)
        XCTAssertEqual(view.frame, host.bounds)
        XCTAssertEqual(view.autoresizingMask, [.flexibleWidth, .flexibleHeight])
    }

    func testSecondInstallRemovesFirstAndCancelsItOnce() {
        let host = SingleViewHost(identifier: "test.host")
        let first = UIView()
        let second = UIView()
        var cancelled: [UIView] = []
        host.install(first) { cancelled.append($0) }
        XCTAssertTrue(cancelled.isEmpty, "no cancel on the first install")
        host.install(second) { cancelled.append($0) }
        XCTAssertEqual(cancelled.count, 1)
        XCTAssertTrue(cancelled.first === first)
        XCTAssertNil(first.superview)
        XCTAssertTrue(second.superview === host)
        XCTAssertTrue(host.shown === second)
        XCTAssertEqual(host.subviews.count, 1)
    }

    func testHostedUIViewKeepsTheGivenView() {
        let view = UIView()
        XCTAssertTrue(HostedUIView(view).view === view)
    }
}
