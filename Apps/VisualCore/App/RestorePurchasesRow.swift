// RestorePurchasesRow — feature 194 T-U08-016 (US3, US5; FR-U08-010). The purchases section of the settings: one
// Restore Purchases button (restore happens only on this explicit tap or the paywall's) and the current entitlement
// state as text, whose accessibility value is the state's stable token.
import SwiftUI
import VisualCoreExperience
import VisualCoreStore

/// The Restore Purchases section of the settings form.
struct RestorePurchasesRow: View {
    let purchases: PurchaseController

    var body: some View {
        Section {
            Button {
                Task { await purchases.restore() }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "arrow.clockwise")
                        .accessibilityHidden(true)
                    Text(AppStrings.text(.settingsRestore))
                        .font(.body)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    if purchases.isBusy {
                        ProgressView()
                    }
                }
                .foregroundStyle(Color(uiColor: .label))
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .disabled(purchases.isBusy)
            .accessibilityIdentifier(PaywallID.settingsRestore)
            Text(EntitlementPresentation.status(purchases.state))
                .font(.footnote)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(PaywallID.settingsRestoreStatus)
                .accessibilityValue(Text(verbatim: EntitlementPresentation.token(purchases.state)))
        } header: {
            Text(AppStrings.text(.settingsPurchasesHeader))
        } footer: {
            Text(AppStrings.text(.settingsRestoreNote))
        }
    }
}
