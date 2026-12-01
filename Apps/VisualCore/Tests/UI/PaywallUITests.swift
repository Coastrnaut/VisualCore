// PaywallUITests — feature 194 T-U08-018 (US1, US2, US3, US5; FR-U08-006, FR-U08-010, FR-U08-016, FR-U08-017;
// SC-U08-003). The paywall a premium tile opens without entitlement: its copy, the store's price, Buy, Restore and
// Close; each of the nine entitlement states reached with the two debug fixtures (`-uitestEntitlement`,
// `-uitestPurchaseOutcome`) and read from the status line's accessibility value; Restore in the settings; premium
// opens with `premium`; `revoked` locks again; Buy and Close reachable at the largest text size.
import XCTest

final class PaywallUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    private static let entitlement = "-uitestEntitlement"
    private static let outcome = "-uitestPurchaseOutcome"
    private static let base = [VC.reset, VC.fixture, VC.skipWelcome]

    private enum ID {
        static let root = "vc.paywall"
        static let body = "vc.paywall.body"
        static let price = "vc.paywall.price"
        static let status = "vc.paywall.status"
        static let buy = "vc.paywall.buy"
        static let restore = "vc.paywall.restore"
        static let close = "vc.paywall.close"
        static let settingsRestore = "vc.settings.restore"
        static let settingsStatus = "vc.settings.restore.status"
    }

    /// The fixture launch with an entitlement and, when given, a scripted purchase outcome.
    private static func arguments(entitlement: String?, outcome: String? = nil) -> [String] {
        var result = base
        if let entitlement { result += [Self.entitlement, entitlement] }
        if let outcome { result += [Self.outcome, outcome] }
        return result
    }

    // MARK: Helpers

    /// Taps the premium fixture tile.
    @MainActor
    private func tapPremiumTile(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        waitFor(element(app, "vc.route.catalog"), file: file, line: line)
        waitFor(tile(app).firstMatch, timeout: VC.wait, file: file, line: line)
        let premium = firstTile(app, tier: "Premium")
        // At the largest text size the tiles are tall: up to 12 scrolls reach the premium tile.
        for _ in 0..<12 where !premium.exists { scrollCatalog(app) }
        revealAndTap(app, premium, file: file, line: line)
    }

    /// Taps the premium tile and waits for the paywall's status line.
    @MainActor
    private func openPaywall(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        tapPremiumTile(app, file: file, line: line)
        waitFor(element(app, ID.status), timeout: VC.wait, "the paywall did not appear", file: file, line: line)
        XCTAssertFalse(element(app, "vc.route.experience").exists, "a locked premium experience is not opened",
                       file: file, line: line)
    }

    /// The accessibility value of the element `id` (the state token of a status line).
    @MainActor
    private func value(_ app: XCUIApplication, _ id: String) -> String {
        element(app, id).value as? String ?? ""
    }

    /// Waits up to `VC.wait` until the element `id` has the accessibility value `token`; fails at the caller's line.
    @MainActor
    private func expectToken(_ app: XCUIApplication, _ token: String, of id: String = ID.status,
                             file: StaticString = #filePath, line: UInt = #line) {
        let deadline = Date().addingTimeInterval(VC.wait)
        while value(app, id) != token, Date() < deadline { usleep(200_000) }
        XCTAssertEqual(value(app, id), token, "state of \(id); text: \(text(app, of: id))", file: file, line: line)
    }

    /// Swipes the paywall up to six times until `item` can be tapped (the largest text size needs scrolling).
    @MainActor
    @discardableResult
    private func reach(_ app: XCUIApplication, _ item: XCUIElement,
                       file: StaticString = #filePath, line: UInt = #line) -> Bool {
        let root = element(app, ID.root)
        for _ in 0..<6 where !(item.exists && item.isHittable) {
            if root.exists { root.swipeUp() } else { app.swipeUp() }
        }
        let found = item.exists && item.isHittable
        XCTAssertTrue(found, "not reached in the paywall: \(item)", file: file, line: line)
        return found
    }

    /// Opens the paywall with `outcome`, taps `control` and expects the state `token`.
    @MainActor
    private func runOutcome(_ outcome: String, tapping control: String, expect token: String,
                            file: StaticString = #filePath, line: UInt = #line) {
        let app = launchApp(arguments: Self.arguments(entitlement: "free", outcome: outcome))
        openPaywall(app, file: file, line: line)
        expectToken(app, "free", file: file, line: line)
        let button = element(app, control)
        guard reach(app, button, file: file, line: line) else { return }
        XCTAssertTrue(button.isEnabled, "\(control) is enabled in the free state", file: file, line: line)
        button.tap()
        expectToken(app, token, file: file, line: line)
    }

    // MARK: Free: copy, price, controls, Close

    /// FR-U08-006, FR-U08-017: a premium tile without entitlement opens the paywall and no experience; the paywall
    /// states the one-time purchase for current and future premium experiences, shows the store's price and has
    /// Buy, Restore and Close, without a link, a switch or a picker.
    @MainActor
    func testFreeOpensThePaywallWithItsCopyPriceAndControls() {
        let app = launchApp(arguments: Self.arguments(entitlement: "free", outcome: "success"))
        openPaywall(app)
        expectToken(app, "free")
        let body = text(app, of: ID.body)
        XCTAssertTrue(body.contains("One purchase"), body)
        XCTAssertTrue(body.contains("every premium experience"), body)
        XCTAssertTrue(body.contains("added later"), body)
        let price = value(app, ID.price)
        XCTAssertFalse(price.isEmpty, "the store's price is shown")
        XCTAssertNotEqual(price, "unavailable", "the fake store answers with a price")
        for id in [ID.buy, ID.restore, ID.close] {
            let button = app.buttons[id]
            waitFor(button, timeout: VC.wait)
            XCTAssertTrue(button.isEnabled, "\(id) is enabled")
        }
        let sheet = element(app, ID.root)
        XCTAssertEqual(sheet.links.count, 0, "no external link")
        XCTAssertEqual(sheet.switches.count, 0, "no pre-selected option")
        XCTAssertEqual(sheet.segmentedControls.count, 0, "no pre-selected option")
        XCTAssertFalse(element(app, VC.canvas).exists)
    }

    /// Close dismisses the paywall and leaves the catalog as it was; nothing prompts again by itself.
    @MainActor
    func testCloseDismissesThePaywall() {
        let app = launchApp(arguments: Self.arguments(entitlement: "free", outcome: "success"))
        openPaywall(app)
        let close = app.buttons[ID.close]
        guard reach(app, close) else { return }
        close.tap()
        XCTAssertTrue(waitUntilGone(element(app, ID.status)), "the paywall is gone after Close")
        XCTAssertTrue(element(app, "vc.route.catalog").exists)
        usleep(1_000_000)
        XCTAssertFalse(element(app, ID.status).exists, "no repeated prompt")
    }

    // MARK: Purchase outcomes

    /// US2 scenario 1: a purchase that succeeds gives premium; the paywall says so and Buy is no longer offered.
    @MainActor
    func testSuccessUnlocksPremium() {
        let app = launchApp(arguments: Self.arguments(entitlement: "free", outcome: "success"))
        openPaywall(app)
        let buy = app.buttons[ID.buy]
        guard reach(app, buy) else { return }
        buy.tap()
        expectToken(app, "premium")
        XCTAssertFalse(buy.isEnabled, "Buy is not offered once premium is unlocked")
    }

    /// US2 scenario 3: a purchase that needs approval waits for it.
    @MainActor
    func testPendingWaitsForApproval() { runOutcome("pending", tapping: ID.buy, expect: "pending") }

    /// US2 scenario 2: a cancelled purchase says so and leaves premium locked.
    @MainActor
    func testCancelSaysCancelled() { runOutcome("cancel", tapping: ID.buy, expect: "cancelled") }

    /// US2 scenario 4: a failed purchase names the failure and Buy can be tried again.
    @MainActor
    func testFailureIsNamed() {
        runOutcome("fail", tapping: ID.buy, expect: "failed")
    }

    /// US3 scenario 1: Restore on the paywall finds the purchase.
    @MainActor
    func testRestoreOnThePaywallRestores() { runOutcome("restore", tapping: ID.restore, expect: "restored") }

    /// FR-U08-016 `hold`: before the store's first answer the state is unknown; a Buy that is never answered stays
    /// purchasing, and Buy and Restore are disabled meanwhile (one tap starts at most one purchase).
    @MainActor
    func testHoldIsUnknownAtStartAndPurchasingAfterBuy() {
        let app = launchApp(arguments: Self.base + [Self.outcome, "hold"])
        openPaywall(app)
        expectToken(app, "unknown")
        let buy = app.buttons[ID.buy]
        guard reach(app, buy) else { return }
        XCTAssertTrue(buy.isEnabled, "hold answers the price, so Buy can start a purchase")
        buy.tap()
        expectToken(app, "purchasing")
        XCTAssertFalse(buy.isEnabled, "Buy is disabled while a purchase is in progress")
        XCTAssertFalse(app.buttons[ID.restore].isEnabled, "Restore is disabled while a purchase is in progress")
        XCTAssertTrue(app.buttons[ID.close].isEnabled, "Close always works")
    }

    // MARK: Entitlement fixtures

    /// US1: with the entitlement a premium tile opens like a free one, without the paywall.
    @MainActor
    func testPremiumOpensTheExperience() {
        let app = launchApp(arguments: Self.arguments(entitlement: "premium"))
        tapPremiumTile(app)
        waitFor(element(app, "vc.route.experience"), timeout: VC.wait, "the premium experience opens")
        XCTAssertFalse(element(app, ID.status).exists, "no paywall with the entitlement")
    }

    /// US3: a refunded or revoked purchase locks again; the paywall says why.
    @MainActor
    func testRevokedLocksAgain() {
        let app = launchApp(arguments: Self.arguments(entitlement: "revoked"))
        openPaywall(app)
        expectToken(app, "revoked")
    }

    // MARK: Settings

    /// FR-U08-010: Settings has an explicit Restore Purchases row; it restores with the `restore` outcome.
    @MainActor
    func testSettingsRestoreRowRestores() {
        let app = launchApp(arguments: Self.arguments(entitlement: "free", outcome: "restore"))
        waitFor(element(app, "vc.route.catalog"))
        openSettings(app)
        let restore = app.buttons[ID.settingsRestore]
        guard scrollRoute(app, "vc.route.settings", to: restore) else { return }
        expectToken(app, "free", of: ID.settingsStatus)
        restore.tap()
        expectToken(app, "restored", of: ID.settingsStatus)
    }

    /// The premium state as the settings row presents it (the paywall never opens with the entitlement).
    @MainActor
    func testSettingsShowsPremiumWithTheEntitlement() {
        let app = launchApp(arguments: Self.arguments(entitlement: "premium"))
        waitFor(element(app, "vc.route.catalog"))
        openSettings(app)
        let status = element(app, ID.settingsStatus)
        guard scrollRoute(app, "vc.route.settings", to: status) else { return }
        expectToken(app, "premium", of: ID.settingsStatus)
    }

    // MARK: Largest text size

    /// At the largest accessibility text size the paywall's Buy and Close can be reached and tapped.
    @MainActor
    func testBuyAndCloseAreHittableAtTheLargestTextSize() {
        let app = launchApp(arguments: Self.arguments(entitlement: "free", outcome: "success"), largeText: true)
        openPaywall(app)
        expectToken(app, "free")
        let buy = app.buttons[ID.buy]
        reach(app, buy)
        XCTAssertTrue(buy.isEnabled)
        let close = app.buttons[ID.close]
        guard reach(app, close) else { return }
        close.tap()
        XCTAssertTrue(waitUntilGone(element(app, ID.status)), "Close works at the largest text size")
    }
}
