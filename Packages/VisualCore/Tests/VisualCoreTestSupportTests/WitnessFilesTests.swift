// WitnessFilesTests — feature R03-F07 T-R03F07-009 (FR-R03F07-005, SC-R03F07-006).
import Foundation
import Testing
import VisualCoreTestSupport

/// Three small witnesses with LF and one trailing newline, as canonical witness files are stored.
private func sampleWitnesses() -> [Data] {
    var result: [Data] = []
    for index in 0..<3 {
        result.append(Data("{\"index\":\(index),\"schema\":1}\n".utf8))
    }
    return result
}

/// A fresh, empty directory under the temporary directory, named after the test (no random component).
private func freshDirectory(_ testName: String) throws -> URL {
    let url: URL = FileManager.default.temporaryDirectory
        .appendingPathComponent("VisualCoreTestSupportTests-WitnessFiles", isDirectory: true)
        .appendingPathComponent(testName, isDirectory: true)
    if FileManager.default.fileExists(atPath: url.path) {
        try FileManager.default.removeItem(at: url)
    }
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}

/// Writes `witnesses` as `001.witness.json` … into `directory`.
private func store(_ witnesses: [Data], in directory: URL) throws {
    for index in 0..<witnesses.count {
        try witnesses[index].write(to: directory.appendingPathComponent(WitnessFiles.fileName(index)))
    }
}

/// Removes a test directory.
private func cleanUp(_ directory: URL) {
    try? FileManager.default.removeItem(at: directory)
}

/// Sorted names, contents and modification dates of the files in `directory`.
private func snapshot(_ directory: URL) throws -> [String] {
    let names: [String] = try FileManager.default.contentsOfDirectory(atPath: directory.path).sorted()
    var lines: [String] = []
    for name in names {
        let url: URL = directory.appendingPathComponent(name)
        let attributes: [FileAttributeKey: Any] = try FileManager.default.attributesOfItem(atPath: url.path)
        let date: Date = (attributes[.modificationDate] as? Date) ?? Date.distantPast
        let bytes: Data = try Data(contentsOf: url)
        lines.append("\(name) \(date.timeIntervalSinceReferenceDate) \(bytes.base64EncodedString())")
    }
    return lines
}

@Test func witnessFileNames() {
    #expect(WitnessFiles.fileName(0) == "001.witness.json")
    #expect(WitnessFiles.fileName(99) == "100.witness.json")
}

@Test func identicalSetHasNoDifferences() throws {
    let directory: URL = try freshDirectory("identicalSet")
    defer { cleanUp(directory) }
    let witnesses: [Data] = sampleWitnesses()
    try store(witnesses, in: directory)
    let differences: [WitnessFileDifference] = try WitnessFiles.check(directory: directory, witnesses: witnesses,
                                                                      rewrite: false)
    #expect(differences.isEmpty)
}

@Test func alteredFileIsDifferent() throws {
    let directory: URL = try freshDirectory("alteredFile")
    defer { cleanUp(directory) }
    let witnesses: [Data] = sampleWitnesses()
    try store(witnesses, in: directory)
    try Data("{\"index\":1,\"schema\":2}\n".utf8).write(to: directory.appendingPathComponent("002.witness.json"))
    let differences: [WitnessFileDifference] = try WitnessFiles.check(directory: directory, witnesses: witnesses,
                                                                      rewrite: false)
    #expect(differences.count == 1)
    #expect(differences.first?.name == "002.witness.json")
    #expect(differences.first?.kind == .different)
}

@Test func absentFileIsMissing() throws {
    let directory: URL = try freshDirectory("absentFile")
    defer { cleanUp(directory) }
    let witnesses: [Data] = sampleWitnesses()
    try store(witnesses, in: directory)
    try FileManager.default.removeItem(at: directory.appendingPathComponent("003.witness.json"))
    let differences: [WitnessFileDifference] = try WitnessFiles.check(directory: directory, witnesses: witnesses,
                                                                      rewrite: false)
    #expect(differences.count == 1)
    #expect(differences.first?.name == "003.witness.json")
    #expect(differences.first?.kind == .missing)
}

@Test func absentDirectoryMakesEveryWitnessMissing() throws {
    let directory: URL = try freshDirectory("absentDirectory")
    cleanUp(directory)
    let differences: [WitnessFileDifference] = try WitnessFiles.check(directory: directory,
                                                                      witnesses: sampleWitnesses(), rewrite: false)
    #expect(differences.count == 3)
    for difference in differences {
        #expect(difference.kind == .missing)
    }
    #expect(!FileManager.default.fileExists(atPath: directory.path))
}

@Test func unexpectedFileIsExtra() throws {
    let directory: URL = try freshDirectory("unexpectedFile")
    defer { cleanUp(directory) }
    let witnesses: [Data] = sampleWitnesses()
    try store(witnesses, in: directory)
    try Data("{}\n".utf8).write(to: directory.appendingPathComponent("009.witness.json"))
    try Data("notes\n".utf8).write(to: directory.appendingPathComponent("README.txt"))
    let differences: [WitnessFileDifference] = try WitnessFiles.check(directory: directory, witnesses: witnesses,
                                                                      rewrite: false)
    #expect(differences.count == 1)
    #expect(differences.first?.name == "009.witness.json")
    #expect(differences.first?.kind == .extra)
}

@Test func checkWithoutRewriteWritesNothing() throws {
    let directory: URL = try freshDirectory("withoutRewrite")
    defer { cleanUp(directory) }
    let witnesses: [Data] = sampleWitnesses()
    try store(witnesses, in: directory)
    try Data("{\"index\":0,\"schema\":9}\n".utf8).write(to: directory.appendingPathComponent("001.witness.json"))
    try FileManager.default.removeItem(at: directory.appendingPathComponent("002.witness.json"))
    try Data("{}\n".utf8).write(to: directory.appendingPathComponent("009.witness.json"))
    let before: [String] = try snapshot(directory)
    let differences: [WitnessFileDifference] = try WitnessFiles.check(directory: directory, witnesses: witnesses,
                                                                      rewrite: false)
    let after: [String] = try snapshot(directory)
    #expect(differences.count == 3)
    #expect(before == after)
}

@Test func rewriteRepairsTheDirectory() throws {
    let directory: URL = try freshDirectory("rewrite")
    defer { cleanUp(directory) }
    let witnesses: [Data] = sampleWitnesses()
    try store(witnesses, in: directory)
    try Data("{\"index\":0,\"schema\":9}\n".utf8).write(to: directory.appendingPathComponent("001.witness.json"))
    try FileManager.default.removeItem(at: directory.appendingPathComponent("002.witness.json"))
    try Data("{}\n".utf8).write(to: directory.appendingPathComponent("009.witness.json"))
    let first: [WitnessFileDifference] = try WitnessFiles.check(directory: directory, witnesses: witnesses,
                                                                rewrite: true)
    var names: [String] = []
    for difference in first {
        names.append(difference.name)
    }
    var kinds: [WitnessFileDifference.Kind] = []
    for difference in first {
        kinds.append(difference.kind)
    }
    #expect(names == ["001.witness.json", "002.witness.json", "009.witness.json"])
    #expect(kinds == [.different, .missing, .extra])
    let second: [WitnessFileDifference] = try WitnessFiles.check(directory: directory, witnesses: witnesses,
                                                                 rewrite: false)
    #expect(second.isEmpty)
    #expect(!FileManager.default.fileExists(atPath: directory.appendingPathComponent("009.witness.json").path))
    for index in 0..<witnesses.count {
        let stored: Data = try Data(contentsOf: directory.appendingPathComponent(WitnessFiles.fileName(index)))
        #expect(stored == witnesses[index])
    }
}

@Test func rewriteCreatesAnAbsentDirectory() throws {
    let directory: URL = try freshDirectory("rewriteAbsentDirectory")
    defer { cleanUp(directory) }
    cleanUp(directory)
    let witnesses: [Data] = sampleWitnesses()
    let first: [WitnessFileDifference] = try WitnessFiles.check(directory: directory, witnesses: witnesses,
                                                                rewrite: true)
    #expect(first.count == 3)
    let second: [WitnessFileDifference] = try WitnessFiles.check(directory: directory, witnesses: witnesses,
                                                                 rewrite: false)
    #expect(second.isEmpty)
}
