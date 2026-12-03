// HarmonicHelixPrivacyAudit — feature R03-G01-08 (FR-R03G0108-010; SC-R03G0108-005; clarification 5; research D8;
// contracts/persistence.md). A pure source audit: the host test lists every Swift source of the game's Core, Scene and
// Experience folders and fails on any finding of `findings(source:)`; a seeded source string proves the audit fails.
// Since R03-G02-08 (research D9) the audit is the shared `SourcePrivacyAudit` of VisualCoreTestSupport, lifted from
// this file with the same lists, algorithm and finding text; `HelixPrivacyAudit` keeps its names and forwards. Comments
// are stripped first (respecting plain, multi-line and raw string literals), imports are matched on `import X` lines
// and tokens as substrings of the stripped line. No clock, no random source.
// Since 2026-12-03 the audit lives in the test target, not the Core: the app links the Core since X-R03-G01, and a
// Release build folds the concatenations into whole literals, so the shipped binary carried the denylist's words
// and the app's own tracking scan (`scripts/check_no_tracking.py`, UA-F11) failed on them.
import Foundation
import VisualCoreTestSupport

/// The game's privacy audit: forbidden imports and tokens in its Swift sources (clarification 5), forwarding to the
/// shared ``SourcePrivacyAudit``.
public enum HelixPrivacyAudit {
    /// The modules the game may not import: Network, StoreKit, AdSupport, AppTrackingTransparency, CoreLocation,
    /// WebKit, CFNetwork, GameKit, AuthenticationServices (``SourcePrivacyAudit/forbiddenImports``).
    public static let forbiddenImports: [String] = SourcePrivacyAudit.forbiddenImports

    /// The tokens the game's sources may not contain: URLSession, URLRequest, NWConnection, identifierForVendor,
    /// ASIdentifierManager, the http and https schemes, the current-date initializer call and UserDefaults
    /// (``SourcePrivacyAudit/forbiddenTokens``).
    public static let forbiddenTokens: [String] = SourcePrivacyAudit.forbiddenTokens

    /// The findings in `source` after its comments are stripped, in source order: per line, at most one
    /// `import <Module>` for a forbidden import and one `token <Token>` per forbidden token present, ordered by the
    /// column where each first occurs (ties in list order). Empty when the source is clean. Deterministic;
    /// cost O(source length × tokens).
    public static func findings(source: String) -> [String] {
        SourcePrivacyAudit.findings(source: source)
    }

    /// The findings of every `.swift` file under `directory`, recursively, sorted by relative path
    /// (``SourcePrivacyAudit/scan(directory:)``).
    ///
    /// - Throws: when `directory` cannot be listed or a file is not UTF-8.
    public static func scan(directory: URL) throws -> [(file: String, findings: [String])] {
        try SourcePrivacyAudit.scan(directory: directory)
    }
}
