// CurriculumBandAssembly — feature R03-G07-03 T-R03G0703-004 (FR-R03G0703-012; clarification 5, second-pass
// clarification 3; research D1). The authored-then-generated assembly of one curriculum band, lifted from the five
// round-three compilers that each copied it in `compileDetailed`: the band index check, the authored count check, the
// authored checks in written order sharing one seen set, then ``CurriculumBandFiller`` with that set. The game keeps
// its own authored check, candidate closure, final entries and error type; only the order and the bookkeeping move.

/// One assembled band: the authored values in written order, then the generated ones in the filler's order.
public struct CurriculumBandAssembled<Value: Sendable>: Sendable {
    /// The band's values: `authored` checked values in ascending global index, then the perBand − authored generated
    /// values sorted by the filler's (order, fingerprint); perBand values in all.
    public let values: [Value]
    /// The filler's rejection counts by reason, summed over the band's generated levels (empty when none rejected).
    public let rejections: [String: Int]

    /// Stores the two values as given; nothing is checked. O(1).
    public init(values: [Value], rejections: [String: Int]) {
        self.values = values
        self.rejections = rejections
    }
}

/// The authored-then-generated band assembly the curriculum compilers shared (game-free; research D1).
public enum CurriculumBandAssembly {
    /// Assembles band `band`: checks, in order, `band` in `0 ..< shapeCount` and `authoredCount ≥ (band + 1) ·
    /// authored`; calls `check(band · authored + position, &seen)` for position in `0 ..< authored` with `seen`
    /// starting empty; then fills the generated positions with
    /// ``CurriculumBandFiller/fill(band:perBand:authored:attempts:seed:seen:as:candidate:)`` given that `seen`.
    ///
    /// The values are the checked values in call order followed by each generated candidate's `value` in the filler's
    /// order; the rejections are the filler's totals.
    ///
    /// Deterministic: the result depends only on the arguments and the closures' answers; `check` is called for
    /// ascending positions, then `candidate` as the filler documents. Cost: `authored` `check` calls plus the
    /// filler's at most (perBand − authored) · max(0, attempts) `candidate` calls and its O(n log n) sort.
    /// - Parameters:
    ///   - band: The band index, `0 ..< shapeCount`.
    ///   - shapeCount: The number of band shapes of the manifest.
    ///   - perBand: The levels per band, ≥ 1 (checked by the filler).
    ///   - authored: The authored levels at the start of each band, 0 … perBand (checked by the filler, after the
    ///     authored checks; a negative count makes no `check` call).
    ///   - authoredCount: The manifest's authored recipe count, all bands together.
    ///   - attempts: The attempts per generated level; 0 or below exhausts the first generated level at once.
    ///   - seed: The curriculum (manifest) seed.
    ///   - failure: The caller's error type, which carries every refusal.
    ///   - check: Checks the authored recipe at the given global index, records its keys in `seen` and returns its
    ///     value; its error propagates unchanged and ends the assembly.
    ///   - candidate: The filler's closure: draws one candidate from `random` given the current seen set, which
    ///     already holds the keys `check` recorded.
    /// - Throws: `Failure.shape(band: band, reason: "band")` for a band outside `0 ..< shapeCount` and
    ///   `Failure.manifest("authored")` for too few authored recipes, both before any `check` call; the error of
    ///   `check`; the filler's mapped refusals, `Failure.shape(band:reason:)` and
    ///   `Failure.exhausted(band:level:rejections:)` with the first generated level's global index and own counts.
    public static func assemble<Value: Sendable, Failure: CurriculumFillFailure>(
        band: Int, shapeCount: Int, perBand: Int, authored: Int, authoredCount: Int, attempts: Int, seed: UInt64,
        as failure: Failure.Type,
        check: (_ index: Int, _ seen: inout Set<String>) throws(Failure) -> Value,
        candidate: (_ random: inout SeededRandom, _ seen: Set<String>) -> Result<CurriculumCandidate<Value>,
                                                                                 CurriculumRejection>
    ) throws(Failure) -> CurriculumBandAssembled<Value> {
        guard band >= 0 && band < shapeCount else { throw Failure.shape(band: band, reason: "band") }
        guard authoredCount >= (band + 1) * authored else { throw Failure.manifest("authored") }
        var seen: Set<String> = []
        var values: [Value] = []
        for position in 0..<max(0, authored) {
            values.append(try check(band * authored + position, &seen))
        }
        let filled: CurriculumBandFill<Value> = try CurriculumBandFiller.fill(
            band: band, perBand: perBand, authored: authored, attempts: attempts, seed: seed, seen: seen,
            as: Failure.self, candidate: candidate
        )
        for generated in filled.generated { values.append(generated.value) }
        return CurriculumBandAssembled(values: values, rejections: filled.rejections)
    }
}

// R03-G10-03 T-R03G1003-005 (US5; research D1; contracts/curriculum-lifts.md): the catalog driver, lifted from Polar
// Waveglass's `compile` (and the seven other compilers' copies): every band in order, entries concatenated,
// rejections summed, then one pass over the joined entries refusing a repeated key at the later entry.
extension CurriculumBandAssembly {
    /// The joined bands: `band(0)`, …, `band(bandCount − 1)` called in order, their entries concatenated and their
    /// rejection counts summed by reason; then, in entry order, the first entry whose `key` was already seen throws
    /// `Failure.exhausted(band:level:rejections: ["duplicate": 1])` with that entry's `position`.
    ///
    /// Range: `bandCount` any `Int` (below 0 behaves as 0: empty entries and rejections). Deterministic: the result
    /// depends only on the arguments and the closures' answers. Cost: `max(0, bandCount)` `band` calls, then one
    /// `key` call per entry (stopping at the first repeat) and O(entries + reasons) bookkeeping.
    /// - Parameters:
    ///   - bandCount: The number of bands.
    ///   - failure: The caller's error type, which carries every refusal.
    ///   - band: Compiles one band: its entries in band order and its rejection counts; its error ends the join.
    ///   - key: The key two entries of the catalog must not share (for example a geometry key).
    ///   - position: The band and global level index of an entry, reported for a repeated key.
    /// - Returns: The entries of every band in order and the summed rejections.
    /// - Throws: the first error of `band`, or `Failure.exhausted(band:level:rejections:)` for a repeated key.
    public static func joinBands<Entry, Failure: CurriculumFillFailure>(
        bandCount: Int, as failure: Failure.Type,
        band: (Int) throws(Failure) -> (entries: [Entry], rejections: [String: Int]),
        key: (Entry) -> String, position: (Entry) -> (band: Int, level: Int)
    ) throws(Failure) -> (entries: [Entry], rejections: [String: Int]) {
        var entries: [Entry] = []
        var totals: [String: Int] = [:]
        for index in 0..<max(0, bandCount) {
            let part: (entries: [Entry], rejections: [String: Int]) = try band(index)
            entries.append(contentsOf: part.entries)
            for (reason, count) in part.rejections { totals[reason, default: 0] += count }
        }
        var seen: Set<String> = []
        for entry in entries {
            guard seen.insert(key(entry)).inserted else {
                let place: (band: Int, level: Int) = position(entry)
                throw Failure.exhausted(band: place.band, level: place.level, rejections: ["duplicate": 1])
            }
        }
        return (entries: entries, rejections: totals)
    }
}
