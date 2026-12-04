// FingerprintChainTests — feature R03-G03-02 T-R03G0302-003 (FR-R03G0302-010; clarification 9; research D6).
// The expected digests are rebuilt here from the text by hand with `StableHash.sha256Hex` (FIPS 180-4 SHA-256).
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreSimulation

@Test func fingerprintChainEmptyDigestIsHashOfNoBytes() {
    let chain = FingerprintChain()
    let empty: [UInt8] = []
    #expect(chain.count == 0)
    #expect(chain.digest == StableHash.sha256Hex(empty))
    #expect(chain.digest == "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
}

@Test func fingerprintChainDigestEqualsHashOfLineText() {
    var chain = FingerprintChain()
    let parts: [String] = ["a", "b", "c"]
    for part in parts { chain.append(part) }
    let text: String = "a\nb\nc\n"
    #expect(chain.digest == StableHash.sha256Hex(Array(text.utf8)))
    #expect(chain.digest.count == 64)
}

@Test func fingerprintChainCountsAppends() {
    var chain = FingerprintChain()
    for n in 1...5 {
        chain.append("state-\(n)")
        #expect(chain.count == n)
    }
    chain.append("")
    #expect(chain.count == 6)
}

@Test func fingerprintChainStaticDigestEqualsIncremental() {
    let fingerprints: [String] = ["start|0,1,2", "turn|1", "commit|solved", "ünïcode"]
    var chain = FingerprintChain()
    for fingerprint in fingerprints { chain.append(fingerprint) }
    #expect(FingerprintChain.digest(fingerprints) == chain.digest)
    let joined: String = fingerprints.joined(separator: "\n") + "\n"
    #expect(chain.digest == StableHash.sha256Hex(Array(joined.utf8)))
    let none: [String] = []
    #expect(FingerprintChain.digest(none) == FingerprintChain().digest)
}

@Test func fingerprintChainDiffersWhenOrderDiffers() {
    let forward: [String] = ["x", "y"]
    let backward: [String] = ["y", "x"]
    #expect(FingerprintChain.digest(forward) != FingerprintChain.digest(backward))
}
