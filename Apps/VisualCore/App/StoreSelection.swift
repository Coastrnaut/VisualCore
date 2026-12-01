// StoreSelection — feature 194 T-U08-007 and T-U08-017 (FR-U08-004, FR-U08-015, FR-U08-016; research R5). Which
// store client the app's purchase controller uses: the platform store, except in builds for testing or automation,
// where the unit-test host, the UI-test fixture and scenario runs get the scripted fake.
import Foundation
import VisualCoreStore

/// Chooses the store client of the app.
enum StoreSelection {
    /// The client for these launch arguments and this environment: the fake when a fixture asks for one (only in
    /// builds for testing or automation), otherwise the platform store.
    static func client(arguments: [String], environment: [String: String]) -> any StoreClient {
        #if DEBUG || VISUALCORE_AUTOMATION
        if let fake = EntitlementFixture.fake(arguments: arguments, environment: environment) { return fake }
        #endif
        return LiveStoreClient()
    }
}
