// WarmProgramSet — feature R03-G04-10 (T-R03G0410-004, research R2 L7/L8; contracts/api.md §VisualCoreRendering).
// The program warming that Harmonic Helix, Ripple Clockwork and Prism Symphony each held privately (`warmPrograms`,
// `warmFailure`, the warming loop of `setup` and `releaseWarmPrograms`), lifted so Harmonic Archipelago and later lit
// games share one copy. `warm` first releases the programs of an earlier warm, then compiles every named source
// through the registry's program cache in the given order, so the first frame finds them cached; a source closure or
// a compile that throws is skipped and the first such failure is kept as "<name>: <error>" (the games' text format;
// the caller supplies the name, for example `"\(partClass)"`). `release` hands every held program back to the
// registry (a program a drawing already released is skipped by the registry) and is safe to call twice. The shader
// sources stay in each game's `*Shaders.swift`; only the call sites move. No GL call besides the registry's.

/// The lit programs a presenter compiles in `setup` (so the first frame finds them in the registry's cache) and
/// releases in `teardown`, with the first warming failure by name.
///
/// Cost: `warm` O(sources) registry requests (each a compile or a cache hit); `release` O(held programs).
/// Deterministic: the same sources in the same order on the same registry give the same programs and failure text.
@MainActor
public struct WarmProgramSet {
    /// The programs compiled by the last `warm`, in source order (failed sources are absent); empty after `release`.
    public private(set) var programs: [ShaderProgram] = []
    /// The first failure of the last `warm` as "<name>: <error>", or nil when every source compiled. Kept by
    /// `release`; reset by the next `warm`.
    public private(set) var failure: String?

    /// An empty set: nothing warmed, no failure. Cost: O(1).
    public init() {}

    /// The number of programs held. Cost: O(1).
    public var count: Int { programs.count }

    /// Releases the programs of an earlier warm, then compiles every source of `sources` through `registry`'s
    /// program cache in order. A source closure or a compile that throws is skipped; the first failure is recorded in
    /// ``failure`` as "<name>: <error>" and returned (nil when every source compiled). Cost: O(sources).
    @discardableResult
    public mutating func warm(_ sources: [(name: String, source: () throws -> LitProgramSource)],
                              registry: ResourceRegistry) -> String? {
        release(registry)
        failure = nil
        for entry in sources {
            do {
                let source: LitProgramSource = try entry.source()
                let program: ShaderProgram = try registry.program(
                    vertex: source.vertex, fragment: source.fragment, vertexName: source.vertexName,
                    fragmentName: source.fragmentName)
                programs.append(program)
            } catch {
                if failure == nil { failure = "\(entry.name): \(error)" }
            }
        }
        return failure
    }

    /// Releases every held program through `registry` (a program already released is skipped by the registry) and
    /// empties the set; a second call releases nothing. ``failure`` is kept. Cost: O(held programs).
    public mutating func release(_ registry: ResourceRegistry) {
        for program in programs { registry.release(program) }
        programs = []
    }
}
