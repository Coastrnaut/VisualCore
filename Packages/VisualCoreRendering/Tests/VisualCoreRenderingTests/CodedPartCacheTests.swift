// CodedPartCacheTests — feature R03-G06-06 T-R03G0606-042 (convergence round 2). CodedPartCache: the first pass codes
// every part; a pass with unchanged meshes reuses every entry (codings unchanged, entries equal); a changed mesh codes
// only that part; a vanished key is dropped and comes back coded again; refused parts give the "codes: <label>:
// <failure>; …" reason in part order and nil when none is refused; the label is asked only for refused parts. Pure CPU,
// no GL object; explicit types, plain loops.
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreRendering

/// The per-key coded-part cache shared by the lit drawings.
@Suite struct CodedPartCacheTests {
    /// A test part: a key, a mesh and whether its coding is refused.
    struct Part {
        let key: String
        let mesh: Mesh
        let refused: Bool
    }

    /// A unit plane whose first position has x = `x` (distinct x values give distinct meshes).
    static func mesh(_ x: Double) -> Mesh {
        var plane: Mesh = Mesh.plane()
        plane.positions[0] = Vec3(x, 0, 0)
        return plane
    }

    /// The coded copy of `part`: its mesh with every uv.x set to 0.5, or the mesh unchanged with a failure text.
    static func coding(_ part: Part) -> CodedPartCache<String>.Entry {
        if part.refused {
            return CodedPartCache<String>.Entry(source: part.mesh, mesh: part.mesh, failure: "refused \(part.key)")
        }
        var coded: Mesh = part.mesh
        for index in coded.uvs.indices { coded.uvs[index].x = 0.5 }
        return CodedPartCache<String>.Entry(source: part.mesh, mesh: coded, failure: nil)
    }

    /// Runs one pass of `parts` through `cache`, counting the label requests in `labels`.
    static func pass(_ cache: inout CodedPartCache<String>, _ parts: [Part],
                     labels: inout Int) -> CodedPartCache<String>.Pass {
        var asked: Int = 0
        let result: CodedPartCache<String>.Pass = cache.code(
            parts,
            key: { (part: Part) -> String in part.key },
            source: { (part: Part) -> Mesh in part.mesh },
            label: { (part: Part) -> String in
                asked += 1
                return "part \(part.key)"
            },
            coding: { (part: Part) -> CodedPartCache<String>.Entry in Self.coding(part) })
        labels += asked
        return result
    }

    @Test func firstPassCodesEveryPartInOrder() {
        var cache: CodedPartCache<String> = CodedPartCache<String>()
        var labels: Int = 0
        let parts: [Part] = [Part(key: "a", mesh: Self.mesh(1), refused: false),
                             Part(key: "b", mesh: Self.mesh(2), refused: false)]
        let result: CodedPartCache<String>.Pass = Self.pass(&cache, parts, labels: &labels)
        #expect(cache.codings == 2)
        #expect(result.failureReason == nil)
        #expect(labels == 0, "no label asked while every part is coded")
        #expect(result.entries.count == 2)
        for (part, entry) in zip(parts, result.entries) {
            #expect(entry.source == part.mesh, "entry \(part.key) source")
            #expect(entry.mesh.uvs[0].x == 0.5, "entry \(part.key) coded")
            #expect(cache[part.key] == entry, "kept entry \(part.key)")
        }
    }

    @Test func unchangedMeshesReuseEveryEntry() {
        var cache: CodedPartCache<String> = CodedPartCache<String>()
        var labels: Int = 0
        let parts: [Part] = [Part(key: "a", mesh: Self.mesh(1), refused: false),
                             Part(key: "b", mesh: Self.mesh(2), refused: false)]
        let first: CodedPartCache<String>.Pass = Self.pass(&cache, parts, labels: &labels)
        let second: CodedPartCache<String>.Pass = Self.pass(&cache, parts, labels: &labels)
        #expect(cache.codings == 2, "no part coded again (\(cache.codings))")
        #expect(second == first)
    }

    @Test func changedMeshCodesOnlyThatPart() {
        var cache: CodedPartCache<String> = CodedPartCache<String>()
        var labels: Int = 0
        let before: [Part] = [Part(key: "a", mesh: Self.mesh(1), refused: false),
                              Part(key: "b", mesh: Self.mesh(2), refused: false)]
        let after: [Part] = [Part(key: "a", mesh: Self.mesh(1), refused: false),
                             Part(key: "b", mesh: Self.mesh(3), refused: false)]
        _ = Self.pass(&cache, before, labels: &labels)
        let result: CodedPartCache<String>.Pass = Self.pass(&cache, after, labels: &labels)
        #expect(cache.codings == 3, "only b coded again (\(cache.codings))")
        #expect(result.entries[1].source == Self.mesh(3))
        #expect(cache["b"]?.source == Self.mesh(3))
    }

    @Test func vanishedKeyIsDroppedAndCodedAgainWhenItReturns() {
        var cache: CodedPartCache<String> = CodedPartCache<String>()
        var labels: Int = 0
        let both: [Part] = [Part(key: "a", mesh: Self.mesh(1), refused: false),
                            Part(key: "b", mesh: Self.mesh(2), refused: false)]
        let onlyA: [Part] = [Part(key: "a", mesh: Self.mesh(1), refused: false)]
        _ = Self.pass(&cache, both, labels: &labels)
        _ = Self.pass(&cache, onlyA, labels: &labels)
        #expect(cache["b"] == nil, "b dropped")
        #expect(cache.entries.count == 1)
        #expect(cache.codings == 2)
        _ = Self.pass(&cache, both, labels: &labels)
        #expect(cache.codings == 3, "b coded again after it returned (\(cache.codings))")
    }

    @Test func refusedPartsGiveTheReasonInPartOrder() {
        var cache: CodedPartCache<String> = CodedPartCache<String>()
        var labels: Int = 0
        let parts: [Part] = [Part(key: "c", mesh: Self.mesh(3), refused: true),
                             Part(key: "a", mesh: Self.mesh(1), refused: false),
                             Part(key: "b", mesh: Self.mesh(2), refused: true)]
        let result: CodedPartCache<String>.Pass = Self.pass(&cache, parts, labels: &labels)
        #expect(result.failureReason == "codes: part c: refused c; part b: refused b")
        #expect(labels == 2, "label asked for the two refused parts only (\(labels))")
        #expect(result.entries[0].failure == "refused c")
        #expect(result.entries[1].failure == nil)
        // A kept refused entry reports its failure again without being coded again.
        let again: CodedPartCache<String>.Pass = Self.pass(&cache, parts, labels: &labels)
        #expect(cache.codings == 3)
        #expect(again.failureReason == result.failureReason)
        let healed: [Part] = [Part(key: "a", mesh: Self.mesh(1), refused: false)]
        #expect(Self.pass(&cache, healed, labels: &labels).failureReason == nil)
    }
}
