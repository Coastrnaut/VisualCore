// LevelWitness — R03-F07 T-R03F07-004 (FR-R03F07-003, 004; SC-R03F07-002; research D3; contract
// level-pipeline-api.md). The checkable record of one generated level: identity, the level itself (its stored form as
// a nested object, byte-identical to `PuzzleLevel.encoded()`), seed, band, index, solution, shortest length, states
// explored, alteration outcomes and variety hash. The encoding is canonical (sorted keys, compact, one trailing LF);
// decoding rebuilds the level through its own checked decoder, so its identity is recomputed, and re-certifies it.
import Foundation

/// The result of one alteration of a level.
public enum AlterationResult: String, Sendable, Codable {
    /// The altered level's certificate differs from the original's in verdict or shortest length.
    case broken
    /// The altered level certifies exactly like the original.
    case notBroken
    /// The alteration does not apply to this level.
    case notApplicable
}

/// A named alteration and its result, as recorded in a witness.
public struct AlterationOutcome: Sendable, Equatable, Codable {
    /// The alteration's name (for example `dropLast`).
    public let name: String
    /// What the alteration did to the level.
    public let result: AlterationResult

    /// An outcome of the given values; nothing is checked. Constant time.
    public init(name: String, result: AlterationResult) {
        self.name = name
        self.result = result
    }
}

/// A refusal of a witness on decode, each with a stable reason code `r3-f07.witness.*`.
public enum LevelWitnessError: Error, Sendable, Equatable {
    /// The witness has a schema other than ``LevelWitness/schema``; the payload is that schema.
    case schema(Int)
    /// The witness could not be decoded (not JSON, a missing or mistyped key, or a nested level that breaks a rule);
    /// the payload describes the damage.
    case malformed(String)
    /// The nested level's stored identity does not match its content, or the witness's identity, rules id, seed or
    /// solution does not match the nested level.
    case identity
    /// The level does not certify (the payload is the verdict name), or its fresh certificate differs from the
    /// witness (the payload is `shortest` or `explored`).
    case certificate(String)

    /// The stable reason code: `r3-f07.witness.schema`, `.malformed`, `.identity` or `.certificate`. Constant time.
    public var reasonCode: String {
        switch self {
        case .schema: "r3-f07.witness.schema"
        case .malformed: "r3-f07.witness.malformed"
        case .identity: "r3-f07.witness.identity"
        case .certificate: "r3-f07.witness.certificate"
        }
    }
}

/// The canonical, versioned witness of one generated level.
public struct LevelWitness<Rules: PuzzleRules>: Sendable, Equatable {
    /// The witness schema this version writes and the only one it reads.
    public static var schema: Int { 1 }

    /// The level's rules id.
    public let rulesID: String
    /// The level's identity (64 lower-case hexadecimal digits).
    public let identity: String
    /// The level itself.
    public let level: PuzzleLevel<Rules>
    /// The level's seed (0 for a level without one; the pipeline always sets it).
    public let seed: UInt64
    /// The band the level belongs to (0-based).
    public let band: Int
    /// The level's global position (0-based).
    public let index: Int
    /// The level's solution.
    public let solution: [Rules.Move]
    /// The certificate's shortest solution length (0 when it has none; a valid certificate always has one).
    public let shortest: Int
    /// The states the certification search discovered.
    public let explored: Int
    /// The alteration outcomes, in the order given.
    public let counterexamples: [AlterationOutcome]
    /// The level's visual-variety hash, stored as given.
    public let varietyHash: String

    /// The witness of a generated level with the given alteration outcomes and variety hash. Constant time apart
    /// from copying the level; pure.
    public init(generated: GeneratedLevel<Rules>, counterexamples: [AlterationOutcome], varietyHash: String) {
        self.init(rulesID: generated.level.rulesID, identity: generated.level.identity, level: generated.level,
                  seed: generated.level.seed ?? 0, band: generated.band, index: generated.index,
                  solution: generated.level.solution, shortest: generated.certificate.shortest ?? 0,
                  explored: generated.certificate.explored, counterexamples: counterexamples,
                  varietyHash: varietyHash)
    }

    /// A witness of the given values, unchecked; used by the decoder after its checks.
    init(rulesID: String, identity: String, level: PuzzleLevel<Rules>, seed: UInt64, band: Int, index: Int,
         solution: [Rules.Move], shortest: Int, explored: Int, counterexamples: [AlterationOutcome],
         varietyHash: String) {
        self.rulesID = rulesID
        self.identity = identity
        self.level = level
        self.seed = seed
        self.band = band
        self.index = index
        self.solution = solution
        self.shortest = shortest
        self.explored = explored
        self.counterexamples = counterexamples
        self.varietyHash = varietyHash
    }

    private enum CodingKeys: String, CodingKey {
        case schema, rulesID, identity, level, seed, band, index, solution, shortest, explored, counterexamples,
             varietyHash
    }

    /// The written form; the level is encoded through its own `Codable` stored form.
    private struct Written: Encodable {
        let witness: LevelWitness

        func encode(to encoder: any Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(LevelWitness.schema, forKey: .schema)
            try c.encode(witness.rulesID, forKey: .rulesID)
            try c.encode(witness.identity, forKey: .identity)
            try c.encode(witness.level, forKey: .level)
            try c.encode(witness.seed, forKey: .seed)
            try c.encode(witness.band, forKey: .band)
            try c.encode(witness.index, forKey: .index)
            try c.encode(witness.solution, forKey: .solution)
            try c.encode(witness.shortest, forKey: .shortest)
            try c.encode(witness.explored, forKey: .explored)
            try c.encode(witness.counterexamples, forKey: .counterexamples)
            try c.encode(witness.varietyHash, forKey: .varietyHash)
        }
    }

    /// The nested level as read: rebuilt and checked, or refused only because its identity does not match.
    private enum LevelSlot: Decodable {
        case level(PuzzleLevel<Rules>)
        case edited

        init(from decoder: any Decoder) throws {
            do {
                self = .level(try PuzzleLevel<Rules>(from: decoder))
            } catch let DecodingError.dataCorrupted(context)
                        where context.debugDescription == PuzzleError.edited.reasonCode {
                self = .edited
            }
        }
    }

    /// The read form; every key is required.
    private struct Read: Decodable {
        let rulesID: String
        let identity: String
        let level: LevelSlot
        let seed: UInt64
        let band: Int
        let index: Int
        let solution: [Rules.Move]
        let shortest: Int
        let explored: Int
        let counterexamples: [AlterationOutcome]
        let varietyHash: String

        init(from decoder: any Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            rulesID = try c.decode(String.self, forKey: .rulesID)
            identity = try c.decode(String.self, forKey: .identity)
            level = try c.decode(LevelSlot.self, forKey: .level)
            seed = try c.decode(UInt64.self, forKey: .seed)
            band = try c.decode(Int.self, forKey: .band)
            index = try c.decode(Int.self, forKey: .index)
            solution = try c.decode([Rules.Move].self, forKey: .solution)
            shortest = try c.decode(Int.self, forKey: .shortest)
            explored = try c.decode(Int.self, forKey: .explored)
            counterexamples = try c.decode([AlterationOutcome].self, forKey: .counterexamples)
            varietyHash = try c.decode(String.self, forKey: .varietyHash)
        }
    }

    /// Only the schema, read before the rest so another layout is recognised.
    private struct SchemaProbe: Decodable {
        let schema: Int
    }

    /// The canonical witness: compact JSON with sorted keys (the nested level byte-identical to
    /// `PuzzleLevel.encoded()`), no carriage returns and exactly one trailing LF. Linear in the level's size; the same
    /// witness always gives the same bytes.
    public func encoded() -> Data {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        var data: Data
        do {
            data = try encoder.encode(Written(witness: self))
        } catch {
            // State and Move are Codable by the PuzzleRules contract and every other value is an integer, string or
            // array; an encoding that throws breaks that contract, a programming error.
            preconditionFailure("LevelWitness.encoded: \(error)")
        }
        data.append(0x0A)
        return data
    }

    /// Reads a witness, rebuilds its level through the level's checked decoder and re-certifies it with `rules`.
    ///
    /// Checks, in order: the schema is ``schema`` (1); the JSON has every key with its type and the nested level
    /// passes every rule of `PuzzleLevel`; the nested level's stored identity matches its content, and the witness's
    /// identity, rules id, seed and solution equal the level's; ``PuzzleValidator/certify(_:rules:)`` is valid; the
    /// fresh certificate's shortest length and states explored equal the witness's. Cost: one JSON decode and one
    /// certification (bounded by the level's node budget). Pure: the same bytes and rules give the same result.
    ///
    /// - Throws: `.schema(n)` for any other schema; `.malformed(description)` for anything that does not decode;
    ///   `.identity` for an identity, rules id, seed or solution mismatch; `.certificate(verdictName)` when the level
    ///   does not certify; `.certificate("shortest")` or `.certificate("explored")` when the certificate differs.
    public static func decode(_ data: Data, rules: Rules) throws(LevelWitnessError) -> LevelWitness {
        let decoder: JSONDecoder = JSONDecoder()
        let probe: SchemaProbe
        do {
            probe = try decoder.decode(SchemaProbe.self, from: data)
        } catch {
            throw .malformed("unreadable: \(error)")
        }
        guard probe.schema == schema else { throw .schema(probe.schema) }
        let read: Read
        do {
            read = try decoder.decode(Read.self, from: data)
        } catch {
            throw .malformed("unreadable: \(error)")
        }
        guard case .level(let level) = read.level else { throw .identity }
        guard read.identity == level.identity, read.rulesID == level.rulesID, read.seed == (level.seed ?? 0),
              read.solution == level.solution else {
            throw .identity
        }
        let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: rules)
        guard certificate.isValid else { throw .certificate(certificate.verdict.name) }
        guard certificate.shortest == read.shortest else { throw .certificate("shortest") }
        guard certificate.explored == read.explored else { throw .certificate("explored") }
        return LevelWitness(rulesID: read.rulesID, identity: read.identity, level: level, seed: read.seed,
                            band: read.band, index: read.index, solution: read.solution, shortest: read.shortest,
                            explored: read.explored, counterexamples: read.counterexamples,
                            varietyHash: read.varietyHash)
    }
}
