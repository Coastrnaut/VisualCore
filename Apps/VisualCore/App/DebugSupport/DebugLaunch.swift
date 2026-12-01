// DebugLaunch — feature 190 T-U04-005 (FR-U04-043, FR-U04-081; research R3). The launch arguments of builds made
// for testing and the fixture catalog. The whole file is inside `#if DEBUG`: in a release build the arguments
// have no effect, because their handling does not exist.
//
//   -vcFixtureCatalog      use the fixture catalog and the fixture registry
//   -vcEmptyRegistry       use the fixture catalog and register nothing
//   -vcResetData           remove the stored preferences, every experience folder, every experience value and
//                          the stray items of an earlier `-vcStrayItems` and the defaults files of the unit
//                          tests, before the model starts
//   -vcSkipWelcome         mark the welcome as seen before the model starts
//   -vcDamagedCatalog      use catalog data that cannot be read, so that the launcher shows its error state
//   -vcFailingExperience   with the fixture: every fixture experience fails when it is set up
//   -vcSeedData            write one file through the storage handle of the first two free fixture experiences
//   -vcDamageState <kind>  damage every stored state before the model starts: truncated (cut to half), garbage
//                          (not JSON), newer (a valid snapshot of schema 99), other (a valid snapshot of another
//                          experience id)
//   -vcStrayItems          write one file and one defaults key that no rule of the inventory lists
//   -vcCandidates          make the candidates' catalog entries available and register them (feature 193): the
//                          adopted experiences before their X gate, for the ported interface tests
//   -openExperience <id>   open that experience directly after the start, without the welcome (which stays
//                          unseen); an id that cannot be opened is recorded in the diagnostics and the catalog,
//                          or on a first start the welcome, is shown
#if DEBUG
import Foundation
import VisualCoreExperience

/// The debug launch arguments and the fixture catalog.
enum DebugLaunch {
    static let fixtureCatalogArgument = "-vcFixtureCatalog"
    static let emptyRegistryArgument = "-vcEmptyRegistry"
    static let resetDataArgument = "-vcResetData"
    static let skipWelcomeArgument = "-vcSkipWelcome"
    static let damagedCatalogArgument = "-vcDamagedCatalog"
    static let seedDataArgument = "-vcSeedData"
    static let failingExperienceArgument = "-vcFailingExperience"
    static let openExperienceArgument = "-openExperience"
    static let damageStateArgument = "-vcDamageState"
    static let strayItemsArgument = "-vcStrayItems"
    static let candidatesArgument = "-vcCandidates"
    /// The real catalog with nothing available and no registration: the empty launcher (UA-F04), which the app no
    /// longer shows by itself since A01–A03 are integrated.
    static let nothingAvailableArgument = "-vcNothingAvailable"
    /// The kinds of damage `-vcDamageState` knows.
    static let damageKinds = ["truncated", "garbage", "newer", "other"]
    /// The stray file `-vcStrayItems` writes beside the experience folders, and its stray defaults key.
    static let strayFileName = "stray.txt"
    static let strayKey = "stray.key"

    /// The debug arguments that take no value.
    static let flags = [fixtureCatalogArgument, emptyRegistryArgument, resetDataArgument, skipWelcomeArgument,
                        damagedCatalogArgument, seedDataArgument, failingExperienceArgument, strayItemsArgument,
                        candidatesArgument, nothingAvailableArgument]

    // MARK: - Environment

    /// The environment the debug arguments of `base.arguments` ask for. A reset and a skipped welcome act on the
    /// stores of `base` right here, before a model exists. `candidates` are the registrations `-vcCandidates`
    /// adds (feature 193).
    static func environment(base: AppEnvironment,
                            candidates: [ExperienceRegistration] = ExperienceRegistry.candidates) -> AppEnvironment {
        var environment = base
        let arguments = base.arguments
        let preferences = PreferencesStore(defaults: base.defaults)
        if arguments.contains(resetDataArgument) {
            preferences.remove()
            let folders = ExperienceDataStore(root: base.dataRoot)
            folders.remove(namespaces: folders.existing())
            ExperienceStorage.removeAllValues(in: base.defaults)
            // What `-vcStrayItems` wrote in an earlier start is test material, not data of the app.
            try? FileManager.default.removeItem(at: base.dataRoot.deletingLastPathComponent()
                .appendingPathComponent(strayFileName))
            base.defaults.removeObject(forKey: strayKey)
            removeTestSuiteLists()
        }
        if arguments.contains(skipWelcomeArgument) {
            var stored = preferences.load().preferences
            if !stored.welcomeSeen {
                stored.welcomeSeen = true
                preferences.save(stored)
            }
        }
        let empty = arguments.contains(emptyRegistryArgument)
        if empty || arguments.contains(fixtureCatalogArgument) {
            environment.catalogData = fixtureCatalogData
            environment.categoriesData = fixtureCategoriesData
            environment.registry = empty ? [] : fixtureRegistry
            if !empty, arguments.contains(failingExperienceArgument) {
                environment.registry = fixtureFreeIDs.map(DebugExperience.failingRegistration(for:))
            }
        }
        if arguments.contains(nothingAvailableArgument), let data = environment.catalogData,
           let none = makeUnavailable(in: data) {
            environment.catalogData = none
            environment.registry = []
        }
        if arguments.contains(candidatesArgument), !candidates.isEmpty {
            let ids = Set(candidates.map(\.id.rawValue))
            if let data = environment.catalogData, let marked = makeAvailable(ids, in: data) {
                environment.catalogData = marked
            }
            let known = Set(environment.registry.map(\.id))
            environment.registry += candidates.filter { !known.contains($0.id) }
        }
        if arguments.contains(damagedCatalogArgument) {
            environment.catalogData = Data("{ damaged".utf8)
        }
        if arguments.contains(seedDataArgument) {
            for id in fixtureFreeIDs.prefix(2) {
                let storage = ExperienceStorage(id: id, root: base.dataRoot, defaults: base.defaults)
                try? storage.write(Data("seed".utf8), to: "seed.txt")
            }
        }
        if let kind = value(of: damageStateArgument, in: arguments), damageKinds.contains(kind) {
            damageStates(kind: kind, root: base.dataRoot)
        }
        if arguments.contains(strayItemsArgument) {
            let folder = base.dataRoot.deletingLastPathComponent()
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try? Data("stray".utf8).write(to: folder.appendingPathComponent(strayFileName))
            base.defaults.set("stray", forKey: strayKey)
        }
        return environment
    }

    /// The value of `-openExperience` in `arguments`; nil when the argument or its value is absent.
    static func openExperienceID(in arguments: [String]) -> String? {
        value(of: openExperienceArgument, in: arguments)
    }

    /// The argument that follows `name` in `arguments`; nil when `name` or its value is absent.
    static func value(of name: String, in arguments: [String]) -> String? {
        guard let index = arguments.firstIndex(of: name), index + 1 < arguments.count else { return nil }
        return arguments[index + 1]
    }

    /// Arguments that start with `-vc` and are no debug argument; `-vcDamageState` with a kind it does not know
    /// (or without one) is listed with that kind.
    static func unknownArguments(in arguments: [String]) -> [String] {
        var unknown = arguments.filter { $0.hasPrefix("-vc") && !flags.contains($0) && $0 != damageStateArgument }
        if arguments.contains(damageStateArgument) {
            let kind = value(of: damageStateArgument, in: arguments) ?? ""
            if !damageKinds.contains(kind) { unknown.append((damageStateArgument + " " + kind)) }
        }
        return unknown
    }

    /// Removes the property lists the app's unit tests left in the container: each test uses a private defaults
    /// suite `<bundle id>.tests.<uuid>`, and the unit tests run inside the app. They are test material.
    static func removeTestSuiteLists() {
        guard let bundle = Bundle.main.bundleIdentifier else { return }
        let folder = URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true)
            .appendingPathComponent("Library/Preferences", isDirectory: true)
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        for name in names where name.hasPrefix(bundle + ".tests.") && name.hasSuffix(".plist") {
            try? FileManager.default.removeItem(at: folder.appendingPathComponent(name))
        }
    }

    /// Damages the stored state of every experience folder below `root` in the way `kind` names. A state that
    /// cannot be rebuilt for `newer` or `other` is made garbage, so that every stored state ends unreadable.
    static func damageStates(kind: String, root: URL) {
        let states = SavedStateStore(root: root)
        for namespace in ExperienceDataStore(root: root).existing() {
            guard let id = ExperienceID(rawValue: namespace) else { continue }
            let url = states.stateURL(for: id)
            guard let stored = try? Data(contentsOf: url) else { continue }
            var damaged = Data("not a saved state".utf8)
            switch kind {
            case "truncated":
                damaged = stored.prefix(stored.count / 2)
            case "newer", "other":
                let other = ExperienceID(rawValue: "a98.another-experience")
                if let snapshot = try? ExperienceSnapshot(data: stored),
                   let rebuilt = try? ExperienceSnapshot(
                       experience: kind == "other" ? (other ?? snapshot.experience) : snapshot.experience,
                       schemaVersion: kind == "newer" ? 99 : snapshot.schemaVersion, seed: snapshot.seed,
                       stepIndex: snapshot.stepIndex, digest: snapshot.digest,
                       payload: Data(snapshot.payload.utf8)),
                   let text = try? rebuilt.encoded() {
                    damaged = text
                }
            default:
                break
            }
            try? damaged.write(to: url, options: .atomic)
        }
    }

    /// Acts on the arguments that need the model: records unknown `-vc` arguments and opens the experience of
    /// `-openExperience`. An id that is malformed or cannot be opened is recorded and the catalog is shown.
    /// It acts once per model.
    @MainActor
    static func start(_ model: AppModel) async {
        guard !model.debugLaunchStarted else { return }
        model.debugLaunchStarted = true
        model.noteUnknownArguments(unknownArguments(in: model.arguments))
        guard let text = openExperienceID(in: model.arguments) else {
            if model.arguments.last == openExperienceArgument { model.noteUnknownArguments([openExperienceArgument]) }
            return
        }
        if let id = ExperienceID(rawValue: text), model.shown.contains(where: { $0.id == id }) {
            model.hideWelcomeForThisLaunch()
            await model.open(id)
        } else {
            model.noteUnknownArguments([openExperienceArgument + " " + text])
            model.go(.catalog)
        }
    }

    // MARK: - Fixture

    /// The fixture: the bundled catalog with six entries made available.
    struct Fixture: Sendable {
        /// The catalog data; empty when the bundled catalog could not be read.
        var catalog = Data()
        /// The five free fixture ids, in catalog order.
        var freeIDs: [ExperienceID] = []
        /// The premium fixture id.
        var premiumID: ExperienceID?
    }

    /// The fixture, built once from the bundled catalog.
    static let fixture = makeFixture(from: AppEnvironment.bundled("experiences"))

    /// The fixture catalog: the bundled catalog in which six experiences are available — five free ones and one
    /// premium one, in three categories. Every other entry stays unavailable.
    static var fixtureCatalogData: Data { fixture.catalog }

    /// The category list of the fixture: the bundled one.
    static var fixtureCategoriesData: Data { AppEnvironment.bundled("categories") ?? Data() }

    /// The five free fixture ids, in catalog order.
    static var fixtureFreeIDs: [ExperienceID] { fixture.freeIDs }

    /// The premium fixture id.
    static var fixturePremiumID: ExperienceID? { fixture.premiumID }

    /// The fixture registry: the debug experience for each of the five free fixture ids and for the premium
    /// fixture id, which opens only with the premium entitlement (feature 194, gates 1 and 2).
    static var fixtureRegistry: [ExperienceRegistration] {
        (fixture.freeIDs + [fixture.premiumID].compactMap { $0 }).map(DebugExperience.registration(for:))
    }

    /// The catalog `data` with `available` set to true for the entries whose id is in `ids`; nil when `data` is
    /// not a catalog. The launch allocation stays as it is (feature 193, `-vcCandidates`).
    static func makeAvailable(_ ids: Set<String>, in data: Data) -> Data? {
        guard var root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              var entries = root["experiences"] as? [[String: Any]] else { return nil }
        for index in entries.indices where ids.contains(entries[index]["id"] as? String ?? "") {
            entries[index]["available"] = true
        }
        root["experiences"] = entries
        return try? JSONSerialization.data(withJSONObject: root, options: [.sortedKeys])
    }

    /// The catalog `data` with every entry unavailable; nil when `data` is not a catalog (`-vcNothingAvailable`).
    static func makeUnavailable(in data: Data) -> Data? {
        guard var root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              var entries = root["experiences"] as? [[String: Any]] else { return nil }
        for index in entries.indices { entries[index]["available"] = false }
        root["experiences"] = entries
        return try? JSONSerialization.data(withJSONObject: root, options: [.sortedKeys])
    }

    /// Builds the fixture from the data of a real catalog by switching `available` to true for six entries.
    ///
    /// The entries are chosen by rule, not by name: the first premium entry; the first free entry of its
    /// category; and the first two free entries of each of the first two other categories, in catalog order.
    /// The launch allocation of the catalog stays as it is, so the result passes the validated loader.
    static func makeFixture(from data: Data?) -> Fixture {
        guard let data, var root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              var entries = root["experiences"] as? [[String: Any]] else {
            return Fixture()
        }
        func text(_ index: Int, _ key: String) -> String { entries[index][key] as? String ?? "" }
        // Every other entry stays unavailable, also those the real catalog makes available (A01–A03 since their X
        // gates), so that the fixture is exactly these six.
        for index in entries.indices { entries[index]["available"] = false }
        guard let premium = entries.indices.first(where: { text($0, "tier") == "premium" }) else { return Fixture() }
        let premiumCategory = text(premium, "category")
        var chosen: [Int] = []
        var others: [String] = []
        var perCategory: [String: Int] = [:]
        for index in entries.indices where text(index, "tier") == "free" {
            let category = text(index, "category")
            let limit: Int
            if category == premiumCategory {
                limit = 1
            } else {
                if !others.contains(category) {
                    guard others.count < 2 else { continue }
                    others.append(category)
                }
                limit = 2
            }
            guard perCategory[category, default: 0] < limit else { continue }
            perCategory[category, default: 0] += 1
            chosen.append(index)
        }
        var fixture = Fixture()
        for index in chosen + [premium] {
            entries[index]["available"] = true
        }
        fixture.freeIDs = chosen.compactMap { ExperienceID(rawValue: text($0, "id")) }
        fixture.premiumID = ExperienceID(rawValue: text(premium, "id"))
        root["experiences"] = entries
        fixture.catalog = (try? JSONSerialization.data(withJSONObject: root, options: [.sortedKeys])) ?? Data()
        return fixture
    }
}
#endif
