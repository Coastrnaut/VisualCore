// PhotonOrchardProbeTests — feature R03-G17-03 (tasks T-R03G1703-012, 044; research §Tuning), modelled on Color
// Vaults' and Interference Orchard's probes. Runs the compiler's own candidate step (generate, twin, screen, repair,
// start, build, accept, the move-count and idea checks) on each standard band shape until 20 candidates are accepted
// or the shape's attempts are spent, and prints one `PROBE <band> …` line per band with the attempts, the
// acceptances, the rejections by reason, the repair rounds, the move range and median, the median and largest search
// work, the largest certificate and the seconds spent in the candidate step (the walk checks and the key timing
// below are left out), so the Swift figures can be set beside the planning model's.
//
// The walk = trace check (`PhotonOrchardCompilerTests.confirmWalk`) runs on the candidate step's own drafts
// (T-R03G1703-044): before each attempt the probe copies the generator (a value type) and drafts from the copy, which
// is exactly the draft the attempt's `generate` draws (the draft is `generate`'s first and only random step). Every
// draft that reaches the trace level as the candidate step does (its target solves: `targetRejection` is nil, and
// `traceSearch` finds a level) is walk-checked, and its trace-level build count is recorded. For every accepted
// candidate the probe times `PhotonOrchardCompiler.geometryKey` again and counts its key images (lattice symmetries
// of the box · 2 hue signs · 12 hue rotations). The line adds `traceDrafts`, `traceBuildsMedian`, `traceBuildsMax`,
// `keys`, `keyImages`, `keyImagesMax`, `keySeconds` and `walkChecked`. It asserts only that every band accepts at least
// one candidate, that at least one draft was walk-checked, that the walks agree and that each re-timed key equals the
// candidate's; the figures are read from the log (no wall-clock assertion). Duplicates are not counted (empty `seen`).
//
// With `VC_WRITE_CURRICULUM` set ("1" names the module resource, any other value is an output path) the full standard
// catalog is compiled once (`PhotonOrchardCompiler.compile`), its seconds printed, and its canonical bytes written;
// this is the only way the stored resource is made. Without the switch that test does nothing.

import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhotonOrchardCore

@Suite struct PhotonOrchardProbeTests {
    /// The acceptances wanted per band before the probe stops.
    static let wanted: Int = 20

    /// The output path of the write switch, or nil ("1" names the module resource).
    static let writePath: String? = {
        guard let value = ProcessInfo.processInfo.environment["VC_WRITE_CURRICULUM"], !value.isEmpty else {
            return nil
        }
        if value != "1" { return value }
        let tests: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let resource: URL = tests.deletingLastPathComponent().appendingPathComponent("Core")
            .appendingPathComponent("Resources")
            .appendingPathComponent(PhotonOrchardCurriculum.resourceName + ".json")
        return resource.path
    }()

    /// The median of `values` (0 for none).
    static func median(_ values: [Int]) -> Double {
        let sorted: [Int] = values.sorted()
        guard !sorted.isEmpty else { return 0 }
        let middle: Int = sorted.count / 2
        if sorted.count % 2 == 1 { return Double(sorted[middle]) }
        return Double(sorted[middle - 1] + sorted[middle]) / 2
    }

    /// Seconds since `start` with two decimals.
    static func seconds(since start: ContinuousClock.Instant) -> String {
        String(format: "%.2f", value(ContinuousClock.now - start))
    }

    /// Seconds of `duration` as a `Double`.
    static func value(_ duration: Duration) -> Double {
        Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
    }

    /// The trace-level build count of the draft the next candidate attempt draws from `random` (a copy: `random` is
    /// not advanced), after walk-checking that draft; nil when the draft is rejected or does not reach the trace level
    /// (its target does not solve, or `traceSearch` finds no level), as in the candidate step.
    static func checkedDraft(_ shape: PhotonBandShape, random: SeededRandom) throws -> Int? {
        var copy: SeededRandom = random
        guard case .success(let draft) = PhotonOrchardCompiler.draft(shape, random: &copy) else { return nil }
        guard PhotonOrchardCompiler.targetRejection(draft.recipe) == nil else { return nil }
        guard case .found(_, builds: let builds) = PhotonOrchardCompiler.traceSearch(draft.recipe) else { return nil }
        try PhotonOrchardCompilerTests.confirmWalk(draft)
        return builds
    }

    /// The number of key images `PhotonOrchardCompiler.geometryKey` builds for `recipe`: the lattice symmetries of
    /// its box times 2 hue signs times 12 hue rotations.
    static func keyImageCount(_ recipe: PhotonRecipe) -> Int {
        LatticeSymmetry.symmetries(of: PhotonOrchardCompiler.boxOf(recipe.size)).count * 2
            * PhotonOrchardCompiler.hueRing
    }

    @Test(arguments: 0..<5)
    func probe(band: Int) throws {
        let manifest: PhotonCurriculumManifest = PhotonCurriculumManifest.standard
        let shape: PhotonBandShape = manifest.shapes[band]
        var random: SeededRandom = SeededRandom(seed: manifest.seed ^ (0x9E37_79B9_7F4A_7C15 &* UInt64(band + 1)))
        var attempts: Int = 0
        var rejections: [String: Int] = [:]
        var works: [Int] = []
        var moves: [Int] = []
        var repairs: [Int] = []
        var leaves: [Int] = []
        var largestCertificate: Int = 0
        var traceBuilds: [Int] = []
        var keyImages: [Int] = []
        var keyTime: Duration = .zero
        var searchTime: Duration = .zero
        while works.count < Self.wanted && attempts < shape.attempts {
            attempts += 1
            // The candidate step's own draft, walk-checked outside the timed search.
            if let builds = try Self.checkedDraft(shape, random: random) { traceBuilds.append(builds) }
            let start: ContinuousClock.Instant = ContinuousClock.now
            let result: Result<CurriculumCandidate<PhotonOrchardCompiler.Accepted>, CurriculumRejection> =
                PhotonOrchardCompiler.candidate(shape, band: band, random: &random, seen: [])
            searchTime += ContinuousClock.now - start
            switch result {
            case .failure(let rejection):
                rejections[rejection.reason, default: 0] += 1
            case .success(let found):
                let witness: PhotonWitness = found.value.witness
                works.append(witness.work)
                moves.append(witness.moveCount)
                repairs.append(found.value.repairs)
                leaves.append(found.value.recipe.leafCells.count)
                largestCertificate = max(largestCertificate, witness.certificate?.entries.count ?? 0)
                let keyStart: ContinuousClock.Instant = ContinuousClock.now
                let key: String = PhotonOrchardCompiler.geometryKey(found.value.recipe)
                keyTime += ContinuousClock.now - keyStart
                #expect(key == found.key)
                keyImages.append(Self.keyImageCount(found.value.recipe))
            }
        }
        var reasons: [String] = []
        for reason in rejections.keys.sorted() { reasons.append("\(reason)=\(rejections[reason] ?? 0)") }
        var imageTotal: Int = 0
        for count in keyImages { imageTotal += count }
        print("PROBE \(shape.name) attempts=\(attempts) accepted=\(works.count)"
              + " rejected=[\(reasons.joined(separator: ","))]"
              + " moves=\(moves.min() ?? 0)-\(moves.max() ?? 0) movesMedian=\(Self.median(moves))"
              + " repairsMedian=\(Self.median(repairs)) repairsMax=\(repairs.max() ?? 0)"
              + " leavesMax=\(leaves.max() ?? 0)"
              + " workMedian=\(Self.median(works)) workMax=\(works.max() ?? 0)"
              + " certificateMax=\(largestCertificate)"
              + " seconds=\(String(format: "%.2f", Self.value(searchTime)))"
              + " traceDrafts=\(traceBuilds.count) traceBuildsMedian=\(Self.median(traceBuilds))"
              + " traceBuildsMax=\(traceBuilds.max() ?? 0)"
              + " keys=\(keyImages.count) keyImages=\(imageTotal) keyImagesMax=\(keyImages.max() ?? 0)"
              + " keySeconds=\(String(format: "%.4f", Self.value(keyTime)))"
              + " walkChecked=\(traceBuilds.count)")
        #expect(!works.isEmpty)
        #expect(!traceBuilds.isEmpty, "band \(band): no draft of the candidate step was walk-checked")
    }

    @Test func writeCurriculum() throws {
        guard let path = Self.writePath else { return }
        let start: ContinuousClock.Instant = ContinuousClock.now
        let fresh: PhotonOrchardCurriculum = try PhotonOrchardCompiler.compile(PhotonCurriculumManifest.standard)
        print("PROBE compile seconds=\(Self.seconds(since: start)) entries=\(fresh.entries.count)"
              + " digest=\(fresh.digest)")
        try fresh.encoded().write(to: URL(fileURLWithPath: path))
    }
}
