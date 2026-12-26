// ScenePickCacheTests — feature R03-G16-06 T-R03G1606-005 (research D8, lift L1; contract
// specs/r03-g16-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). `ScenePickCache` keeps
// one list by its key: an equal key returns it without a cut, another key replaces it, `clear()` forgets it, and an
// empty list is kept like any other. `Pickable.wholeMeshes` names each mesh by its place in the list. Fixed inputs
// only, plain loops and explicit types.
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

/// A key with two fields, as a game's (setting, tier) key.
private struct Key: Equatable, Sendable {
    let setting: Int
    let tier: Int
}

/// `count` unit boxes named `first`, `first + 1`, … one unit apart.
private func boxes(first: Int, count: Int) -> [Pickable] {
    var out: [Pickable] = []
    for index in 0..<count {
        let low: Vec3 = Vec3(Double(index), 0, 0)
        out.append(Pickable(id: first + index, shape: .box(min: low, max: low + Vec3(1, 1, 1))))
    }
    return out
}

@Suite("ScenePickCacheTests")
struct ScenePickCacheTests {
    @Test func equalKeyKeepsTheList() {
        var cache: ScenePickCache<Key> = ScenePickCache()
        #expect(cache.key == nil)
        #expect(cache.cuts == 0)
        let key: Key = Key(setting: 3, tier: 0)
        let first: [Pickable] = cache.pickables(for: key) { boxes(first: 100, count: 3) }
        #expect(first == boxes(first: 100, count: 3))
        #expect(cache.key == key)
        #expect(cache.cuts == 1)
        var ran: Bool = false
        let second: [Pickable] = cache.pickables(for: Key(setting: 3, tier: 0)) {
            ran = true
            return boxes(first: 900, count: 1)
        }
        #expect(!ran)
        #expect(second == first)
        #expect(cache.cuts == 1)
    }

    @Test func anotherKeyReplacesTheList() {
        var cache: ScenePickCache<Key> = ScenePickCache()
        let a: Key = Key(setting: 1, tier: 0)
        let b: Key = Key(setting: 1, tier: 2)
        _ = cache.pickables(for: a) { boxes(first: 0, count: 2) }
        let other: [Pickable] = cache.pickables(for: b) { boxes(first: 10, count: 1) }
        #expect(other == boxes(first: 10, count: 1))
        #expect(cache.key == b)
        #expect(cache.cuts == 2)
        let again: [Pickable] = cache.pickables(for: a) { boxes(first: 20, count: 4) }
        #expect(again == boxes(first: 20, count: 4))
        #expect(cache.key == a)
        #expect(cache.cuts == 3)
    }

    @Test func clearForgetsTheList() {
        var cache: ScenePickCache<Key> = ScenePickCache()
        let key: Key = Key(setting: 7, tier: 1)
        _ = cache.pickables(for: key) { boxes(first: 0, count: 1) }
        cache.clear()
        #expect(cache.key == nil)
        #expect(cache.cuts == 1)
        let next: [Pickable] = cache.pickables(for: key) { boxes(first: 5, count: 1) }
        #expect(next == boxes(first: 5, count: 1))
        #expect(cache.cuts == 2)
    }

    @Test func anEmptyListIsKept() {
        var cache: ScenePickCache<Key> = ScenePickCache()
        let key: Key = Key(setting: 0, tier: 0)
        #expect(cache.pickables(for: key) { [] }.isEmpty)
        #expect(cache.pickables(for: key) { boxes(first: 0, count: 2) }.isEmpty)
        #expect(cache.cuts == 1)
    }

    @Test func wholeMeshesNamesEachMeshByItsPlace() {
        let meshes: [Mesh] = [Mesh.cube(), Mesh.cube().translated(by: Vec3(4, 0, 0)),
                              Mesh.uvSphere(segments: 8, rings: 4, radius: 0.5)]
        let pickables: [Pickable] = Pickable.wholeMeshes(meshes)
        #expect(pickables.count == 3)
        for index in 0..<pickables.count {
            #expect(pickables[index].id == index)
            #expect(pickables[index].shape == .mesh(meshes[index]))
        }
        #expect(Pickable.wholeMeshes([]).isEmpty)
    }
}
