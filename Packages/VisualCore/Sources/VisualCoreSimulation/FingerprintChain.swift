// FingerprintChain — feature R03-G03-02 T-R03G0302-004 (FR-R03G0302-010; clarification 9; research D6). The replay
// digest shared by puzzle experiences: the SHA-256 (FIPS 180-4, `StableHash` in VisualCoreMath) of the UTF-8 text of
// every fingerprint, each followed by LF. Byte-for-byte the digest the earlier round-three replays computed by hand.
import VisualCoreMath

/// An append-only chain of state fingerprints whose digest is the SHA-256 hex of their UTF-8 bytes, each followed by
/// LF (0x0A). Storage is linear in the total fingerprint length; the digest is deterministic on every platform.
public struct FingerprintChain: Sendable, Equatable {
    /// The UTF-8 bytes appended so far.
    private var bytes: [UInt8] = []

    /// The number of fingerprints appended, ≥ 0.
    public private(set) var count: Int = 0

    /// An empty chain (count 0; its digest is the SHA-256 of no bytes). O(1).
    public init() {}

    /// Appends `fingerprint`'s UTF-8 bytes, then LF. Any string is accepted (an LF inside it is kept as is).
    /// O(fingerprint length) amortised; deterministic.
    public mutating func append(_ fingerprint: String) {
        bytes.append(contentsOf: fingerprint.utf8)
        bytes.append(0x0A)
        count += 1
    }

    /// The SHA-256 of the appended bytes as 64 lower-case hexadecimal digits. O(total length); deterministic.
    public var digest: String { StableHash.sha256Hex(bytes) }

    /// The digest of a chain built by appending `fingerprints` in order. O(total length); deterministic.
    public static func digest(_ fingerprints: [String]) -> String {
        var chain = FingerprintChain()
        for fingerprint in fingerprints { chain.append(fingerprint) }
        return chain.digest
    }
}
