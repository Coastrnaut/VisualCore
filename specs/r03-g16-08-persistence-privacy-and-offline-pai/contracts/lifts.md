# Contract: the two lifts of R03-G16-08

VC stands for `Packages/VisualCore/Sources`, R3 for `Packages/ExperiencesRound03`. Line numbers were read on
2026-12-26 at commit `72fba3178`. The signatures are proposals; the types they use exist.

## L1 — the optional last tick

### `VC/VisualCoreSimulation/PlayRestoreCheck.swift` (enum at `:12`)

```swift
extension PlayRestoreCheck {
    /// Whether a stored last tick is possible for a play whose tick is absent before its first accepted action.
    ///
    /// `nil` only for the untouched play: `movesSpent` 0 and `isOpen`. Otherwise at least 0 and at least
    /// `movesSpent` − 1 for an open play (the first action may carry tick 0 and every action has its own tick), or at
    /// least `movesSpent` for a judged play (the commit came after the moves). Never traps for any integer.
    /// Cost: O(1). Deterministic.
    /// - Parameters:
    ///   - lastTick: The stored last tick, or `nil`.
    ///   - movesSpent: The moves the stored play has spent; the caller has checked 0 … budget.
    ///   - isOpen: Whether the stored outcome is the game's in-progress one.
    public static func tickIsPossible(_ lastTick: Int?, movesSpent: Int, isOpen: Bool) -> Bool
}
```

`movesSpent - 1` is formed only after `movesSpent >= 0` is known, so no integer overflows. A negative `movesSpent`
gives false. The existing `countersInRange(movesSpent:budget:lastTick:)` (`:33`) stays; its tick is not optional.

### `VC/VisualCoreExperience/PuzzleSaveParts.swift` (enum at `:41`)

```swift
extension PuzzleSaveParts {
    /// The JSON value of an optional last tick: the integer, or `null` for `nil`. Cost: O(1). Deterministic.
    public static func tickValue(_ lastTick: Int?) -> Any

    /// The optional last tick of a stored play: `nil` for JSON `null`, the integer for a JSON integer.
    ///
    /// A missing key, a boolean, a string and a fraction (1.0 included) are refused. Cost: O(1). Deterministic.
    /// - Parameter codes: the game's code type, which names the refusal type.
    /// - Throws: `PuzzleSaveRefusal<G>.damaged`.
    public static func tick<G: PuzzleCodePrefix>(_ value: Any?, codes: G.Type)
        throws(PuzzleSaveRefusal<G>) -> Int?
}
```

The form (`codes: G.Type`, typed throw) is that of `settings(_:codes:)` (`:187`) and `progressValue(_:codes:)`
(`:216`). The integer test is `StrictJSON.integer`, as in `integers(_:)` (`:162`).

### What Polar Waveglass changes

Two sources and its package manifest. No test, fixture, pin, control or code.

| Place | Today | After |
|---|---|---|
| `R3/PolarWaveglass/Core/PolarWaveglassPlay.swift:441-448` | the private `if let lastTick … else if` block | `guard PlayRestoreCheck.tickIsPossible(state.lastTick, movesSpent: moves, isOpen: state.outcome == .open) else { return .invalidPlay }` |
| `R3/PolarWaveglass/Scene/PolarWaveglassSave.swift:132` | `state.lastTick.map { … } ?? NSNull()` | `PuzzleSaveParts.tickValue(state.lastTick)` |
| `R3/PolarWaveglass/Scene/PolarWaveglassSave.swift:155-162` | the private `NSNull` / `StrictJSON.integer` / `throw .damaged` branch | `let lastTick: Int? = try PuzzleSaveParts.tick(object["lastTick"], codes: PolarCodes.self)` |
| `docs/apps/polar-waveglass/package-manifest.json` | hashes of the two sources | rewritten in the same commit |

Why nothing visible changes:

- **Bytes.** `tickValue` returns the same integer or `null` for the same key.
- **Refusals.** `tick` stands where the branch stood: after the other `damaged` guards, before the outcome's
  `invalidPlay`. A save with two faults is still refused for the same one. The restore check keeps its order as well.
- **Digests.** The digest never covers the last tick, and no digest code changes.
- **Controls and codes.** `PolarWaveglassExperienceCore.swift` is not touched.

Proof: rows `polar-*` of the plan. The pinned tables are `PolarWaveglassSaveTests.swift:361-374` (14 saves) and
`PolarWaveglassExperienceCoreTests.swift:60-73` (14 states).

## L2 — recording the guide facts (opt-in)

### `VC/VisualCoreExperience/PuzzleCoreParts.swift` (beside `tailControls` at `:63`)

```swift
extension PuzzleCoreParts {
    /// The two guide-record controls of a puzzle that stores its guide facts, in this order: `guide.card` (no value)
    /// and `guide.step` [0 … `finishedStep`]. They stand after the shared tail.
    ///
    /// Range: `finishedStep` ≥ 0. Cost: O(1). Deterministic.
    public static func guideControls(finishedStep: Int) -> [ExperienceControl]
}
```

### `VC/VisualCoreExperience/PuzzleExperienceCore.swift` (protocol at `:34`, `controls` at `:70`)

```swift
public protocol PuzzleExperienceCore: ExperienceCore {
    // … the seven requirements of today, unchanged …

    /// Whether the game declares `guide.card` and `guide.step` and so stores the seen idea cards and the tutorial
    /// step in its progress. Default: false (the control list is then exactly the game's controls and the tail).
    static var recordsGuide: Bool { get }
}

extension PuzzleExperienceCore {
    /// False: a game opts in by declaring its own value.
    public static var recordsGuide: Bool { false }

    /// The game's controls, the shared tail and, when ``recordsGuide``, the two guide-record controls.
    public static var controls: [ExperienceControl] {
        let shared: [ExperienceControl] = gameControls
            + PuzzleCoreParts.tailControls(levelNumbers: 1...100, hints: true)
        return recordsGuide ? shared + PuzzleCoreParts.guideControls(finishedStep: Game.Rules.finishedStep) : shared
    }
}
```

`recordsGuide` must be a requirement, not only an extension member. A game's own value would otherwise not be read by
the shared `controls`.

### `VC/VisualCoreExperience/PuzzleSession.swift` (`apply(control:values:move:)` at `:244`)

The signature is unchanged. Its `switch` gains two cases before `default`:

```swift
case "guide.card":
    guard watchState == nil else { return PuzzleCoreParts.refuse(Rule.watching) }
    if settings.tutorial { progress = progress.markCardSeen(levelID) }
    return .accepted
case "guide.step":
    guard watchState == nil else { return PuzzleCoreParts.refuse(Rule.watching) }
    progress = progress.setTutorialStep(max(values[0], progress.tutorialStep))
    return .accepted
```

| Request | Result | Change |
|---|---|---|
| `guide.card` on a card level, tutorial on, not yet seen | accepted | the open level joins `progress.cards` |
| `guide.card` elsewhere, already seen, or tutorial off | accepted | none |
| `guide.step` above the stored step | accepted | the stored step grows |
| `guide.step` at or below the stored step | accepted | none |
| either while watching | `<prefix>.watching` | none |
| `guide.step` outside 0 … `finishedStep`, a fraction, a wrong value count | refused by the shared input check | none |
| either in a game that did not opt in | `unknownControl` | none |

Neither control resets the hint ladder, ends the trace, spends a move or marks the play aided. A change of the progress
changes the digest, because the digest covers the progress. `guide.step` does not depend on the tutorial setting: a
player who switches the tutorial off keeps the step reached.

The rules used exist: `markCardSeen` (`VC/VisualCoreSimulation/LevelProgression.swift:225`) changes nothing for an id
outside `Rules.cardIDs`; `setTutorialStep` (`:243`) changes nothing outside 0 … `finishedStep`. In all games the card
ids are level ids, so the open level names the card.

### Why the nine integrated games stay the same

- Eight of them take `controls` from the shared default. `recordsGuide` stays false, so the list is the same expression
  as today. Harmonic Helix builds its own list (`HarmonicHelixExperienceCore.swift:232`) and has no `PuzzleSession`.
- An undeclared control is refused by `ExperienceInput.validate` in `apply(_:controls:playAction:)` (`:226`) before the
  new cases are reached.
- No save field, digest field, key order or code changes.
- Proof: no edit in their folders (Polar's two sources apart), no `recordsGuide` in their cores, their pinned control
  lists and digests.

## API baseline

`docs/api/visualcore-public-api.txt` holds 6,592 declarations today (measured, 0 undocumented). Expected additions:
`tickIsPossible`, `tickValue`, `tick`, `guideControls` and the default of `recordsGuide`; the protocol requirement may
be listed as a sixth. The delta is measured, and no line may disappear. The baseline is updated in the lift commit.
