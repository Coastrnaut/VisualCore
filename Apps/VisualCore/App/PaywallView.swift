// PaywallView — feature 194 T-U08-016 (US5; FR-U08-006, FR-U08-010, FR-U08-013, FR-U08-017; SC-U08-003). The sheet a
// premium tile opens without entitlement: one purchase, paid once, that unlocks every current and future premium
// experience, the store's own price, Buy, Restore Purchases and Close, and one status line for each of the nine
// entitlement states. No timer, no pre-selected option, no external link and no repeated prompt: the sheet appears
// only when the player chooses a premium tile and goes away on Close.
import SwiftUI
import VisualCoreExperience
import VisualCoreStore

/// The accessibility identifiers of the paywall and of the Settings restore row.
enum PaywallID {
    static let root = "vc.paywall"
    static let title = "vc.paywall.title"
    static let body = "vc.paywall.body"
    static let price = "vc.paywall.price"
    static let status = "vc.paywall.status"
    static let progress = "vc.paywall.progress"
    static let buy = "vc.paywall.buy"
    static let restore = "vc.paywall.restore"
    static let close = "vc.paywall.close"
    static let settingsRestore = "vc.settings.restore"
    static let settingsRestoreStatus = "vc.settings.restore.status"
    /// The accessibility value of the price line when the store has not given a price.
    static let priceUnavailable = "unavailable"
}

/// How an entitlement state is told to the player: its stable token (the accessibility value interface tests read)
/// and its status text.
enum EntitlementPresentation {
    /// The stable token of `state`: unknown, free, premium, purchasing, pending, cancelled, failed, restored or
    /// revoked. It never changes with the language.
    static func token(_ state: EntitlementState) -> String {
        switch state {
        case .unknown: "unknown"
        case .free: "free"
        case .premium: "premium"
        case .purchasing: "purchasing"
        case .pending: "pending"
        case .cancelled: "cancelled"
        case .failed: "failed"
        case .restored: "restored"
        case .revoked: "revoked"
        }
    }

    /// The status text of `state`. A failure without a network is the honest offline statement, never an error
    /// that looks like a bug (FR-U08-013).
    static func status(_ state: EntitlementState) -> String {
        switch state {
        case .unknown: AppStrings.text(.paywallStatusUnknown)
        case .free: AppStrings.text(.paywallStatusFree)
        case .premium: AppStrings.text(.paywallStatusPremium)
        case .purchasing: AppStrings.text(.paywallStatusPurchasing)
        case .pending: AppStrings.text(.paywallStatusPending)
        case .cancelled: AppStrings.text(.paywallStatusCancelled)
        case .failed(.network): AppStrings.text(.paywallStatusFailedNetwork)
        case .failed(.notAllowed): AppStrings.text(.paywallStatusFailedNotAllowed)
        case .failed(.unavailable): AppStrings.text(.paywallStatusFailedUnavailable)
        case .failed(.unknown): AppStrings.text(.paywallStatusFailedUnknown)
        case .restored: AppStrings.text(.paywallStatusRestored)
        case .revoked: AppStrings.text(.paywallStatusRevoked)
        }
    }

    /// True while the store is working on an answer: the status line shows a progress indicator.
    static func inProgress(_ state: EntitlementState) -> Bool {
        switch state {
        case .unknown, .purchasing: true
        default: false
        }
    }
}

/// The paywall sheet.
struct PaywallView: View {
    let purchases: PurchaseController
    let onClose: @MainActor () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(AppStrings.text(.paywallTitle))
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier(PaywallID.title)
                Text(AppStrings.text(.paywallBody))
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier(PaywallID.body)
                priceLine
                statusLine
                buyButton
                restoreButton
                closeButton
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(PaywallID.root)
        .presentationDetents([.medium, .large])
    }

    /// The store's price, or the plain statement that it is not known yet (offline or before the first answer).
    @ViewBuilder private var priceLine: some View {
        if let price = purchases.price {
            Text(AppStrings.text(.paywallPrice, price))
                .font(.headline)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(PaywallID.price)
                .accessibilityValue(Text(verbatim: price))
        } else {
            Text(AppStrings.text(.paywallPriceUnavailable))
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(PaywallID.price)
                .accessibilityValue(Text(verbatim: PaywallID.priceUnavailable))
        }
    }

    /// One line for the current state; its accessibility value is the state's stable token.
    private var statusLine: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            if EntitlementPresentation.inProgress(purchases.state) {
                ProgressView()
                    .accessibilityIdentifier(PaywallID.progress)
            }
            Text(EntitlementPresentation.status(purchases.state))
                .font(.body)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(PaywallID.status)
                .accessibilityValue(Text(verbatim: EntitlementPresentation.token(purchases.state)))
            Spacer(minLength: 0)
        }
    }

    /// Buy is available only with a price, without a purchase or restore in progress and before premium is
    /// unlocked; so one tap starts at most one purchase.
    private var buyDisabled: Bool {
        purchases.isBusy || purchases.price == nil || purchases.state.unlocksPremium
    }

    private var buyButton: some View {
        Button {
            Task { await purchases.buy() }
        } label: {
            Text(AppStrings.text(.paywallBuy))
                .font(.headline)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.borderedProminent)
        .disabled(buyDisabled)
        .accessibilityIdentifier(PaywallID.buy)
    }

    private var restoreButton: some View {
        Button {
            Task { await purchases.restore() }
        } label: {
            Text(AppStrings.text(.paywallRestore))
                .font(.headline)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .disabled(purchases.isBusy)
        .accessibilityIdentifier(PaywallID.restore)
    }

    private var closeButton: some View {
        Button(action: onClose) {
            Text(AppStrings.text(.paywallClose))
                .font(.headline)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .accessibilityIdentifier(PaywallID.close)
    }
}
