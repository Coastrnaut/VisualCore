// CurriculumStore — feature R03-G10-03 T-R03G1003-005 (US5; research D1; contracts/curriculum-lifts.md). The stored
// catalog decode the curriculum games each wrote after ``CurriculumDocument/decoded(_:schema:)``, lifted from Polar
// Waveglass's `PolarCurriculum.decode`: the shared document (its refusals mapped to the game's error), then the
// game's own entry and catalog build, then the digest check last. The game keeps its entries, its catalog and its
// digest line; the order of the checks, and so the precedence of the errors, is unchanged.
import Foundation

/// An error type that can carry the refusals of ``CurriculumDocument/decodeCatalog(_:schema:as:build:digest:)``. The
/// curriculum games' error enums conform with their existing cases `resource`, `schema(Int)` and `digest`, which
/// satisfy these requirements as written (enum-case witnesses) through an empty extension.
public protocol CurriculumStoreFailure: Error {
    /// Unreadable bytes, a missing or mistyped field, or a seed text that is not canonical.
    static var resource: Self { get }
    /// A readable document of another schema, with the schema found (any `Int`).
    static func schema(_ found: Int) -> Self
    /// A catalog whose recomputed digest differs from the stored one.
    static var digest: Self { get }
}

extension CurriculumDocument {
    /// Decodes and checks a stored catalog. Order: ``decoded(_:schema:)`` of `data`, mapping
    /// ``CurriculumDocumentError/resource`` to `Failure.resource` and ``CurriculumDocumentError/schema(_:)`` with
    /// value n to `Failure.schema(n)`; then `build(document)`, whose error passes through unchanged; then
    /// `digest(catalog) != document.digest` gives `Failure.digest`; else the catalog.
    ///
    /// Range: any bytes; `schema` any `Int`. Deterministic: the result depends only on the bytes and the closures'
    /// answers. Cost: the two JSON parses of ``decoded(_:schema:)``, O(size of `data`), plus one `build` and one
    /// `digest` call (neither is called after a refusal of the document; `digest` is not called after a `build` error).
    /// - Parameters:
    ///   - data: The stored catalog bytes.
    ///   - schema: The game's current stored schema.
    ///   - failure: The caller's error type, which carries every refusal.
    ///   - build: Builds the game's catalog from the decoded document (its entries, id, seed and rejections).
    ///   - digest: The game's digest of a built catalog, compared with the stored ``digest``.
    /// - Returns: The built catalog.
    /// - Throws: `Failure.resource`, `Failure.schema(_:)`, the error of `build`, or `Failure.digest`.
    public static func decodeCatalog<Catalog, Failure: CurriculumStoreFailure>(
        _ data: Data, schema: Int, as failure: Failure.Type,
        build: (CurriculumDocument<Entry>) throws(Failure) -> Catalog,
        digest: (Catalog) -> String
    ) throws(Failure) -> Catalog {
        let document: CurriculumDocument<Entry>
        switch decoded(data, schema: schema) {
        case .success(let value): document = value
        case .failure(.resource): throw Failure.resource
        case .failure(.schema(let found)): throw Failure.schema(found)
        }
        let catalog: Catalog = try build(document)
        guard digest(catalog) == document.digest else { throw Failure.digest }
        return catalog
    }
}

// R03-G24-04 T-R03G2404-006 (contracts/lift.md L3): the place check of a stored catalog, lifted from the identical
// `checkPlaces` of Snowflake Foundry and Geode Locksmith. It answers with a `Bool`, so the error stays the game's.
extension CurriculumDocument {
    /// Whether every stored entry stands in its place: entry count, band, index and level id.
    ///
    /// True exactly when `bands` ≥ 0, `perBand` ≥ 1, there are bands · perBand entries, and for each position p the
    /// entry's index is p, its band is p ÷ perBand and its level is an object whose `id` is the string
    /// ``CurriculumText/levelID(prefix:index:)`` of p. So every band holds exactly `perBand` entries, and no level is
    /// decoded to find out. With `bands` 0 it is true for a document without entries.
    ///
    /// Range: any integers and any entries; false, never a trap, for a negative count and for a product beyond `Int`.
    /// Deterministic. Cost: O(entries), at most one `place` call each; it stops at the first entry out of place.
    /// - Parameters:
    ///   - bands: The number of bands of the catalog.
    ///   - perBand: The number of entries of each band.
    ///   - idPrefix: The game's level id prefix, for example "sf" for "sf-001".
    ///   - place: The stored index, band and level value of an entry.
    public func standsInPlace(
        bands: Int, perBand: Int, idPrefix: String,
        place: (_ entry: Entry) -> (index: Int, band: Int, level: StoredJSONValue)
    ) -> Bool {
        guard bands >= 0, perBand >= 1 else { return false }
        let expected: (partialValue: Int, overflow: Bool) = bands.multipliedReportingOverflow(by: perBand)
        guard !expected.overflow, entries.count == expected.partialValue else { return false }
        for position in 0..<entries.count {
            let stored: (index: Int, band: Int, level: StoredJSONValue) = place(entries[position])
            guard stored.index == position, stored.band == position / perBand,
                  case .object(let fields) = stored.level,
                  fields["id"] == .string(CurriculumText.levelID(prefix: idPrefix, index: position)) else {
                return false
            }
        }
        return true
    }
}
