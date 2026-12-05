// CurriculumDocument — feature R03-G06-03 T-R03G0603-004 (FR-R03G0603-012; clarification 5; research D1). The
// stored-catalog envelope of a procedural curriculum, lifted from the five curriculum games that each copied it
// (Color Alchemy Spires and four earlier games): a schema number, the catalog id, the 16-digit hex seed text, the
// game's entries, the rejection tally and the catalog digest, with synthesized coding keys of exactly those names.
// `encoded(using:)` writes the caller's encoder bytes and one LF; `decoded(_:schema:)` reads a `{schema}` probe first,
// then the whole document, then checks that the seed text is canonical, in exactly the order of the earlier copies,
// so their stored resources stay byte-identical and their errors keep their precedence. The digest check stays in
// each game (each game's digest line differs).
import Foundation

/// Why stored catalog bytes were refused by ``CurriculumDocument/decoded(_:schema:)`` before the game's own checks.
public enum CurriculumDocumentError: Error, Sendable, Equatable {
    /// Unreadable JSON, a missing or mistyped field, or a seed text that is not 16 canonical lowercase hex digits.
    case resource
    /// A readable document whose `schema` (the value carried, any `Int`) differs from the expected schema.
    case schema(Int)
}

/// The stored-catalog envelope shared by the curriculum games (research D1): `schema`, `id`, `seed` (hex text),
/// `entries`, `rejections` and `digest`, encoded with synthesized coding keys of exactly those names.
///
/// A plain value: deterministic, no state beyond its fields. The game supplies `Entry` (its stored entry form) and
/// the encoder; all games use sorted keys and no whitespace, so the stored bytes are identical on every platform.
public struct CurriculumDocument<Entry: Codable & Sendable>: Codable, Sendable {
    /// The stored schema number (any `Int`; the game's current schema when the game builds the document).
    public let schema: Int
    /// The catalog id, stored as given (the game checks its form).
    public let id: String
    /// The seed as ``CurriculumText/seedHex(_:)`` text: 16 lowercase hex digits ("0000000000000000" …
    /// "ffffffffffffffff") when built by the initializer or accepted by ``decoded(_:schema:)``.
    public let seed: String
    /// The game's stored entries, in catalog order, as given.
    public let entries: [Entry]
    /// The rejection tally: reason text → count, as given (stored with the encoder's key order).
    public let rejections: [String: Int]
    /// The catalog digest text, as given (the game computes and checks it).
    public let digest: String

    /// Stores the fields as given and the seed as ``CurriculumText/seedHex(_:)`` of `seed` (any `UInt64`).
    /// Nothing is checked. Deterministic. Cost: O(1) beyond the seed text.
    public init(schema: Int, id: String, seed: UInt64, entries: [Entry], rejections: [String: Int], digest: String) {
        self.schema = schema
        self.id = id
        self.seed = CurriculumText.seedHex(seed)
        self.entries = entries
        self.rejections = rejections
        self.digest = digest
    }

    /// The seed of the stored text: ``CurriculumText/seed(hex:)`` of ``seed``, or 0 when it does not read (never the
    /// case for a document built by the initializer or accepted by ``decoded(_:schema:)``). Deterministic. Cost: O(1).
    public var seedValue: UInt64 {
        CurriculumText.seed(hex: seed) ?? 0
    }

    /// The stored form: `encoder`'s bytes of the document followed by one LF (0x0A). With a sorted-keys encoder and no
    /// pretty printing the keys appear as digest, entries, id, rejections, schema, seed.
    ///
    /// Deterministic for a deterministic encoder and `Entry` encoding. Cost: O(size of the document).
    /// An encoding failure (an `Entry` that refuses to encode) is a programming error and stops with
    /// `preconditionFailure`.
    public func encoded(using encoder: JSONEncoder) -> Data {
        var data: Data
        do {
            data = try encoder.encode(self)
        } catch {
            preconditionFailure("a curriculum document always encodes: \(error)")
        }
        data.append(0x0A)
        return data
    }

    /// Decodes stored catalog bytes. Order: a `{schema}` probe that does not read →
    /// ``CurriculumDocumentError/resource``; a probe schema other than `schema` →
    /// ``CurriculumDocumentError/schema(_:)`` with the value found; the whole document that does not read →
    /// `.resource`; a seed text that ``CurriculumText/seed(hex:)`` refuses or whose
    /// ``CurriculumText/seedHex(_:)`` differs from it (upper-case or "+" forms) → `.resource`; else the document.
    ///
    /// Uses fresh `JSONDecoder`s with default settings. The digest is not checked here. Deterministic.
    /// Cost: two JSON parses, O(size of `data`).
    public static func decoded(_ data: Data, schema: Int) -> Result<CurriculumDocument, CurriculumDocumentError> {
        let probe: CurriculumDocumentProbe
        do {
            probe = try JSONDecoder().decode(CurriculumDocumentProbe.self, from: data)
        } catch {
            return .failure(.resource)
        }
        guard probe.schema == schema else { return .failure(.schema(probe.schema)) }
        let document: CurriculumDocument
        do {
            document = try JSONDecoder().decode(CurriculumDocument.self, from: data)
        } catch {
            return .failure(.resource)
        }
        guard let value = CurriculumText.seed(hex: document.seed),
              CurriculumText.seedHex(value) == document.seed else { return .failure(.resource) }
        return .success(document)
    }
}

/// Field-wise equality (synthesized) when the entries are equatable. Deterministic. Cost: O(size of the documents).
extension CurriculumDocument: Equatable where Entry: Equatable {}

/// The schema alone, read before the whole document.
private struct CurriculumDocumentProbe: Decodable {
    let schema: Int
}
