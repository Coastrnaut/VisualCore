// LitProgramTable+Stages — feature R04-F05 T-R04F05-011 (agent D) (FR-R04F05-002, FR-R04F05-003; contract
// specs/r04-f05-shader-variant-compilation-and-emis/contracts/shaders.md §P1; research D1, D2, D3). The checked table
// of a lit game whose program classes bring their own vertex stage and switches: `LitProgramSource.table(programs:…)`
// of LitProgramTable.swift gives every class one shared vertex stage and no defines, so five round-three games merged
// their moving vertex stages into it by hand. Here each class is one `LitProgramStage`; both of its stages are expanded
// with the shared includes and its defines, and a wrong table is refused as a whole before any compiler sees it.
//
// Existing pieces only: the texts come from `ShaderBundle.visualCoreIncludes`, the switches are a `DefineSet` (for
// example `VariantCombination.defines`), and `ResourceRegistry` still expands, hashes, caches and warms the programs.
// An expanded text expands to itself, so a class of this table has the cache key of the same class built with
// `table(programs:…)`. `lookup` answers an unknown class as before. Pure and deterministic; no GL call.
import VisualCoreShaderSource

/// Why a stage table was refused.
public enum LitProgramTableError: Error, Sendable, Equatable {
    /// More than 64 program classes, the backdrop included; the count given.
    case tooManyClasses(Int)
    /// Two stages, or a stage and the backdrop, have this program class.
    case duplicateClass(Int)
    /// A stage did not expand: its program class, the stage and the expander's error (which names file and line).
    case expansion(programClass: Int, stage: ShaderStageKind, error: ShaderSourceError)
}

/// One program class of a lit game: its own two stages and switches. Cost: holds two texts. Deterministic.
public struct LitProgramStage: Sendable, Equatable {
    /// The program class, unique in a table.
    public let program: Int
    /// The vertex stage (unexpanded; `#include` allowed).
    public let vertex: String
    /// The vertex stage's name in error messages.
    public let vertexName: String
    /// The fragment stage (unexpanded; `#include` allowed).
    public let fragment: String
    /// The fragment stage's name in error messages.
    public let fragmentName: String
    /// The switches of both stages, for example `VariantCombination.defines`.
    public let defines: DefineSet

    /// A stage pair of class `program`; no switches by default. Nothing is checked here. Cost: O(1).
    public init(program: Int, vertex: String, vertexName: String, fragment: String, fragmentName: String,
                defines: DefineSet = .empty) {
        self.program = program
        self.vertex = vertex
        self.vertexName = vertexName
        self.fragment = fragment
        self.fragmentName = fragmentName
        self.defines = defines
    }
}

extension LitProgramSource {
    /// The most program classes of one table, 64: what the program cache holds (`ResourceRegistry.maxCachedPrograms`).
    public static let classLimit: Int = 64

    /// The sources of `stages` and `backdrop` by class, both stages expanded with the shared includes and defines.
    ///
    /// Range: 0 … 64 classes, each class once. Order of checks: the count, the first repeated class (stages in
    /// order, then the backdrop), then the expansion in the same order, vertex before fragment. Cost: two include
    /// expansions per class. Deterministic.
    public static func table(stages: [LitProgramStage], backdrop: LitBackdropProgram? = nil)
        throws(LitProgramTableError) -> [Int: LitProgramSource] {
        var all: [LitProgramStage] = stages
        if let backdrop {
            all.append(LitProgramStage(program: backdrop.program, vertex: backdrop.vertex,
                                       vertexName: backdrop.vertexName, fragment: backdrop.fragment,
                                       fragmentName: backdrop.fragmentName))
        }
        guard all.count <= classLimit else { throw .tooManyClasses(all.count) }
        var seen: Set<Int> = []
        for stage in all {
            guard seen.insert(stage.program).inserted else { throw .duplicateClass(stage.program) }
        }
        var table: [Int: LitProgramSource] = [:]
        table.reserveCapacity(all.count)
        for stage in all {
            let vertex: String = try text(of: stage, .vertex)
            let fragment: String = try text(of: stage, .fragment)
            table[stage.program] = LitProgramSource(vertex: vertex, fragment: fragment, vertexName: stage.vertexName,
                                                    fragmentName: stage.fragmentName)
        }
        return table
    }

    /// One expanded stage text, or the table error that names it.
    private static func text(of stage: LitProgramStage, _ kind: ShaderStageKind)
        throws(LitProgramTableError) -> String {
        let source: String = kind == .vertex ? stage.vertex : stage.fragment
        let name: String = kind == .vertex ? stage.vertexName : stage.fragmentName
        do {
            return try ShaderBundle.visualCoreIncludes.expand(source: source, named: name, defines: stage.defines,
                                                              precision: nil, stage: kind).text
        } catch {
            throw .expansion(programClass: stage.program, stage: kind, error: error)
        }
    }
}
