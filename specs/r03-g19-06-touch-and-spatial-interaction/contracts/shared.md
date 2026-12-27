# Contract: R03-G19-06 — the shared pieces

Three new pieces, each in its own file: `TickPacer`, `TickScrub` and the slot strip. All names are new; the searches
behind that are in [plan.md](../plan.md) §Copy check. On 2026-12-27 implementations with these signatures were
type-checked alone (Swift 6, macOS), the pacer with `DrawnStatePacer` exactly as committed in R03-G18-06's
`contracts/shared.md`, L1. That pacer was also run and compared with the Python model: 360,000 frames of 2,000 seeded
series, some with falling frame numbers, 0 differences. No repository target was built.

**Added at tasks, 2026-12-27** (K7; one line more by ruling R7): the public API baseline grows by 41 lines, 15 of
`TickPacer.swift`, 8 of `TickScrub.swift` and 18 of `PuzzleSlotStrip.swift`. The strip declares 23, but `title`,
`label`, `value`, `identifier` and `body` have the text of existing lines of VisualCoreUI, and equal text in one module
counts once. So 6,633 (after R03-G18-06) becomes 6,674. All three are installed in one VisualCore window (K1).

## 1. `TickPacer` (VisualCoreParameters, pure)

File `Packages/VisualCore/Sources/VisualCoreParameters/TickPacer.swift`. It stands beside `TickBlend`, which stays the
only blend, and holds one `DrawnStatePacer` (R03-G18-06) for its cuts.

```swift
/// What a picture shows at rest: a tick of some content (a schedule, a selection), compared as a whole.
public struct TickState<Content: Equatable & Sendable>: Equatable, Sendable {
    /// Everything but the tick; two states with unequal content are never blended.
    public let content: Content
    /// The tick.
    public let tick: Int
    /// The state of `content` at `tick`.
    public init(content: Content, tick: Int)
}

/// What to draw on one frame.
public enum TickPicture<Content: Equatable & Sendable>: Equatable, Sendable {
    /// Nothing changes: keep the picture.
    case hold
    /// Show the state at rest, at once.
    case cut(TickState<Content>)
    /// Frame `frame` of `length` of the step between two adjacent ticks of the shown content.
    case step(from: Int, to: Int, frame: Int, length: Int)
}

/// The frame-indexed pacer of a picture with a time axis: steps to the next tick, cuts to everything else.
public struct TickPacer<Content: Equatable & Sendable>: Equatable, Sendable {
    /// The shortest step that is played, 16 frames; a shorter length is drawn as a cut.
    public static var shortestStep: Int { get }
    /// The least rest before an opposite step or a step after a cut, 6 frames.
    public static var shortestTurnRest: Int { get }
    /// The least distance of a cut from the change before it, 10 frames.
    public static var shortestCutGap: Int { get }
    /// Frames from the last change to an opposite step, or from a cut to any step.
    public let turnRest: Int
    /// Frames from the last change to a cut (the spacing of the `DrawnStatePacer`).
    public var cutGap: Int { get }
    /// The state at rest, or the end of the running step; nil before the first frame.
    public var shown: TickState<Content>? { get }
    /// Whether a step is running.
    public var isStepping: Bool { get }
    /// A pacer that has drawn nothing; nil unless `turnRest` is 6 … 60 and `cutGap` 10 … 60.
    public init?(turnRest: Int = 6, cutGap: Int = 10)
    /// The picture of frame `frame` when `wanted` is asked for and a step takes `stepLength` frames (0: always cut).
    public mutating func picture(at frame: Int, wanted: TickState<Content>, stepLength: Int) -> TickPicture<Content>
}
```

`stepLength` comes with every call and is read when a step starts. So one pacer lives as long as the screen, over
several levels and looks. **Reduce Motion is `stepLength` 0.** `Content` must name the level: a new level is then a cut
like any other and keeps the 10 frames.

### State table

i is the frame, N the length of the running step, s its first frame, d the direction of the last step (0 after a cut or
a fresh count), c the frame the count runs from (`DrawnStatePacer.countedFrom`). The rows are read from the top.

| State | Condition | Answer | New state |
|---|---|---|---|
| nothing drawn | — | `cut(wanted)` | rest on `wanted`; c = i, d = 0 |
| stepping a → b | i **below** the last frame | `step(a, b, N, N)`: the end tick, at once | rest on b; c = i, d = 0, count fresh |
| rest | i **below** the last frame | `hold` | unchanged but c = i, d = 0, count fresh |
| stepping a → b | i − s < N | `step(a, b, i − s, N)`, whatever is wanted | unchanged |
| stepping a → b | i − s ≥ N | the step ends; go on with the rows for rest | rest on b; c = i, d = b − a |
| rest | `wanted` = shown | `hold`; on the frame the step ended, `step(a, b, N, N)` | unchanged |
| rest | same content, one tick away, stepLength ≥ 16, i − c ≥ wait | `step(shown, wanted, 0, stepLength)` | stepping; s = i |
| rest | the same, but i − c < wait | `hold` (or the end frame, as above) | unchanged |
| rest | any other `wanted`, i − c ≥ cutGap | `cut(wanted)` | rest on `wanted`; c = i, d = 0 |
| rest | any other `wanted`, i − c < cutGap | `hold` (or the end frame) | unchanged |

`wait` is 0 when the wanted direction equals d, else `turnRest` (also after a cut). While the count is fresh, that is
until the next change after a falling frame number, `wait` is the longer of `turnRest` and `cutGap`.

### Invariants (each one a test)

- **P1** Two cuts lie at least `cutGap` ≥ 10 frames apart, and so do a step's last frame and the next cut.
- **P2** An opposite step, and any step after a cut, starts at least `turnRest` ≥ 6 frames after the last change.
- **P3** A step that began is drawn to its end, frame by frame, with the length it began with. Only a falling frame
  number shortens it.
- **P4** Every step joins two adjacent ticks of one content. Frame 0 and frame N equal the pictures at rest, so steps
  in one direction follow each other N frames apart without a pause.
- **P5** The newest wanted state wins; nothing is queued. While frame numbers rise, a wanted state that no longer
  changes is at rest after at most max(N + cutGap, N + turnRest + stepLength) frames: 46 with N 20 and the standard
  values.
- **P6** The same calls give the same answers: no clock, no randomness. A call repeated on one frame leaves the picture
  as it is; no time has passed.
- **P7** A falling frame number never draws the wanted state at once. At rest the picture stays. A running step counts
  as finished: its end tick is shown. From that frame the next cut waits `cutGap` and the next step the longer of
  `turnRest` and `cutGap`, also in the same direction. Falling numbers again and again only make it wait longer.

**Why the longer wait in P7.** With `turnRest` alone a presenter that starts again one frame after each step began
would cause a full jump every 7 frames: 8 changes in 60 frames, 4 flashes. With 10 the jumps are at least 11 frames
apart. The shortened step cannot add a swing: its frames are a part of the full step's frames, in the same order. The
model tried falls at different points of the steps and at random, on all 100 levels and both schedules: 17,656 series,
at most 3 flashes in any 60 drawn frames (6 series) [prediction].

### Reduce Motion

- With `stepLength` 0 every change is a cut, so P1 alone rules: at most 6 changes in 60 frames, at most 3 flashes.
- Switched on during a step: the pacer still answers the rest of the step (P3). The drawing itself, told by
  `setReduceMotion(true)`, shows the end tick at once and keeps it (`PendulumTimeglassLitDrawing.setReduceMotion`). The
  picture jumps once, in the step's own direction, and P1 counts from the step's planned end.
- Switched off: the next adjacent change is a step again, after `turnRest`.

### How `DrawnStatePacer` is used

`TickPacer` holds one `DrawnStatePacer<TickState<Content>>` with `spacing` = `cutGap` for its whole life. It keeps no
second copy of the drawn state or of the frame of the last change.

- **Cut**: `state(at:wanted:)` with the wanted state; it is a cut when the answer is the wanted state.
- **Step**: `record(_:at:)` with the step's end state on every frame from 0 to N. So the spacing counts from the last
  frame of the step, and `drawn` is the end tick. A falling number during a step needs nothing more: the end state is
  recorded once more, on the lower frame.
- **Rest**: `state(at:wanted:)` with the drawn state itself. That keeps its count right when a frame number falls.

**`isReady(at:)` is not asked before a step.** R03-G18-06's contract leaves the start of a step to `TickPacer`. Asking
would be wrong in two cases, both of this gate's normal use:
1. a step that follows another in the same direction starts on the frame the first one ended, 0 frames after the last
   change. With `isReady(at:)` a scrub over several ticks would stand still for 10 frames after each step;
2. an opposite step starts after `turnRest` 6. With `isReady(at:)` every rest below `cutGap` would silently be 10.

A step does not change the picture on its frame 0, so the 10-frame rule for changes is not broken. The wait is computed
from `countedFrom` instead. No change to `DrawnStatePacer` is needed.

**The frame number counts at most 60 a second.** All numbers here are frames; at 120 a second the same 10 frames would
allow 6 flashes. Neither type can see the rate, so the presenter must keep it (R03-G19-10).

A refused drawing request is not reported back. The pacer counts it as shown: it is not repeated, and the next change
waits a little longer than it must (ruling R4 of the lead).

### Tests (`TickPacerTests`, VisualCoreParametersTests)

One case per table row; P1 … P7 over 180-frame series (alternating ticks, alternating contents, both, a level change,
Reduce Motion on, off and switched mid-step, skipped, repeated and falling frame numbers, extreme numbers); a
written-out reference pacer in the test that keeps a plain list of changes, compared over 200 seeded series; the refused
values of `init?`.

## 2. `TickScrub` (VisualCoreScenes, pure)

File `Packages/VisualCore/Sources/VisualCoreScenes/TickScrub.swift`, beside `SteppedDrag`, whose signed counts it turns
into a tick. It is no part of the pacer's file: the pacer belongs to drawing, the scrub to input, and
`VisualCoreParameters` does not see `VisualCoreScenes`.

```swift
/// A scrub in progress: the tick it began on and the signed steps of the drag since then.
public struct TickScrub: Equatable, Sendable {
    /// The tick the scrub began on and returns to when it is discarded.
    public let start: Int
    /// The last tick, H.
    public let last: Int
    /// The signed steps of the drag, unclamped.
    public private(set) var steps: Int { get }
    /// The wanted tick: `start` + `steps`, clamped to 0 … `last`.
    public var tick: Int { get }
    /// A scrub at `start`; nil unless 0 ≤ `start` ≤ `last`.
    public init?(start: Int, last: Int)
    /// Sets the steps counted since the start.
    public mutating func move(to steps: Int)
    /// `tick` moved by `steps` and clamped to 0 … `last`, saturating (keys, "Earlier" and "Later").
    public static func moved(_ tick: Int, by steps: Int, last: Int) -> Int
}
```

`SteppedDrag.nudge` clamps to −limit … limit and cannot hold the lower end 0. The nearest tick of a point is
`TimeglassPartCodes.echoTick(z:)` clamped, so no helper is added for it. Tests: `TickScrubTests` (clamps, both ends,
overshoot and return, `Int.max`, refusals).

## 3. Slot strip (VisualCoreUI, SwiftUI)

Ruling R5: it lives in VisualCoreUI, and R03-G20-06 must adopt it.

File `Packages/VisualCoreRendering/Sources/VisualCoreUI/PuzzleSlotStrip.swift`.

```swift
/// One slot of a loop as a button shows it; every text is the game's own.
public struct PuzzleSlot: Equatable, Sendable, Identifiable {
    /// The slot index.
    public let id: Int
    /// The number shown, "0".
    public let title: String
    /// The word shown, "held" or "free".
    public let state: String
    /// Whether the slot is set (drawn as a tall filled bar; a clear one as a low outline).
    public let isOn: Bool
    /// Whether the slot acts next (drawn as a small triangle above the number).
    public let isMarked: Bool
    /// Whether the slot is the chosen one (drawn as a frame, and "selected" for VoiceOver).
    public let isFocused: Bool
    /// The accessibility label, "Slot 0".
    public let label: String
    /// The accessibility value, "held, next".
    public let value: String
    /// Names of system symbols drawn beside the number, in order; empty for none. An unknown name draws nothing. They
    /// are decorative: `label` and `value` carry the words.
    public let symbols: [String]
    /// A slot with the given texts and marks.
    public init(id: Int, title: String, state: String, isOn: Bool, isMarked: Bool, isFocused: Bool, label: String,
                value: String, symbols: [String] = [])
}

/// Equal square cells side by side without gaps, in as few rows as the width allows.
public struct PuzzleSlotGrid: Layout {
    /// The cell edge in points, at least 44.
    public let cell: CGFloat
    /// A grid of cells of `cell` points, raised to 44.
    public init(cell: CGFloat)
    /// The columns of `count` cells in `width`: all of them when they fit, else rows of nearly equal length.
    public static func columns(count: Int, width: CGFloat, cell: CGFloat) -> Int
    /// The size of the grid for the proposed width.
    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize
    /// Places the cells row by row.
    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ())
}

/// One button per slot of a loop, each at least 44 by 44 points.
public struct PuzzleSlotStrip: View {
    /// The slots in order.
    public let slots: [PuzzleSlot]
    /// The accessibility identifier; a button's is "<identifier>.slot-<id>".
    public let identifier: String
    /// Whether set slots get a strong outline (Increase Contrast).
    public let isOutlined: Bool
    /// A strip that runs `action` with the slot index once per press.
    public init(slots: [PuzzleSlot], identifier: String, isOutlined: Bool = false, action: @escaping (Int) -> Void)
    /// The strip.
    public var body: some View { get }
}
```

### Why not `PuzzlePanelRow` with `PuzzlePanelButton`

- `PuzzlePanelScaffold` pads by 12 points on each side: 390 points leave **366**.
- `PuzzlePanelRow` has a fixed spacing of 6. Eight 44-point labels need 8 · 44 + 7 · 6 = **394**.
- `PuzzlePanelButton` puts the bordered style's own padding round its 44-point label, so a button is wider still.
- Without gaps eight cells need **352**, 14 points less than the panel offers. A gap of 2 would need exactly 366.

**Symbols** (ruling R7 of the lead, 2026-12-27): R03-G21-06 needs a glyph and a lock on a slot button. The symbols are
drawn beside the number inside the same cell, scaled down when they do not fit, and are hidden from accessibility.
Pendulum Timeglass passes none.

So the cells touch and the space between buttons is drawn inside them: the visible shape is inset by 2 points, the
touch area is the whole cell (`contentShape(Rectangle())`, `.buttonStyle(.plain)`). The second row (name, "Earlier",
"Later") uses `PuzzlePanelRow` and `PuzzlePanelButton` as they are, and `PuzzlePanelRow.stacks(at:)` decides the
stacking for both.

| Width of the screen | Usable | L = 5 (curriculum) | L = 8 (rules) |
|---|---|---|---|
| 390 | 366 | one row, 220 | one row, 352 |
| 375 | 351 | one row, 220 | two rows of 4 (one row misses by 1 point) |
| 320 | 296 | one row, 220 | two rows of 4 |

`cell` is `@ScaledMetric(relativeTo: .body)` from 44 and never below 44, so text sizes above the default may wrap the
row earlier. At accessibility sizes the slots stand in one column.

### Tests (`PuzzleSlotStripTests`, VisualCoreUITests, simulator)

`columns` for 2 … 8 cells at 296, 351 and 366 points and three cell sizes; the frames of all buttons hosted at 366
points for L = 2 … 8: each at least 44 × 44, no overlap; one action per press; labels, values, identifiers; one
column at an accessibility size; `symbols` empty by default, a slot with two symbols keeps its 44 × 44 cell, and the
symbols add no element and no word for accessibility.

## 4. Scrub session (VisualCoreScenes)

Second lift of this gate, 2026-12-27. The planner of R03-G20-06 found two pieces of this game that the labyrinth would
copy; the owner's rule is that no logic is copied across games, so both are lifted here, before the gate closes. Both
are additive.

File `Packages/VisualCore/Sources/VisualCoreScenes/TickScrubSession.swift`.

```swift
/// The tick a picture shall show, moved by scrubs, and what a command leaves of the touch in progress.
public struct TickScrubSession: Equatable, Sendable {
    /// The last tick, ≥ 0.
    public let last: Int
    /// The tick the picture shall show, 0 … `last`.
    public private(set) var wantedTick: Int
    /// The scrub in progress, or nil.
    public private(set) var pending: TickScrub?
    /// Whether a command ended the touch in progress: the caller drops what the rest of it sends, but for the camera.
    public private(set) var isTouchEnded: Bool
    /// A session without a scrub at `tick`, clamped to 0 … `last`; a `last` below 0 is taken as 0.
    public init(tick: Int, last: Int)
    /// A new touch begins with no other finger down.
    public mutating func touchBegan()
    /// Moves the scrub to `steps` from its first tick; the first call starts it at the wanted tick.
    public mutating func move(to steps: Int)
    /// Ends the scrub and keeps its tick.
    public mutating func keep()
    /// Ends the scrub at the tick it began on.
    public mutating func discard()
    /// The first step of a command: `discard()`, and with a finger down the rest of the touch is dropped.
    public mutating func endForCommand(isTouched: Bool)
    /// Shows `tick`, clamped; a scrub in progress ends there.
    public mutating func show(_ tick: Int)
}
```

| Id | Property | Test (`TickScrubSessionTests`) |
|---|---|---|
| S1 | `wantedTick` is in 0 … `last` for every integer given | `wantedTickStaysInRange` |
| S2 | steps count from the first tick; `discard` and `endForCommand` return to it | `movesCountFromTheFirstTick`, `discardAndCommandReturnToTheStart` |
| S3 | `keep` changes no tick, also without a scrub | `keepChangesNoTick` |
| S4 | only a command under a finger sets `isTouchEnded`, only `touchBegan` clears it | `onlyACommandUnderAFingerEndsTheTouch` |

It holds no pointer: the caller calls `TwistControlSession.endForCommand()` itself and passes
`!session.pointers.isEmpty`.

## 5. Time strip (VisualCoreUI, SwiftUI)

File `Packages/VisualCoreRendering/Sources/VisualCoreUI/PuzzleTimeStrip.swift`.

```swift
/// The slots of a loop, and below them a name with "Earlier" and "Later".
public struct PuzzleTimeStrip: View {
    /// `title` nil shows no name; without `slots` only the row below is shown.
    public init(title: String?, slots: [PuzzleSlot], hasEarlier: Bool, hasLater: Bool, identifier: String,
                isOutlined: Bool, toggle: @escaping (Int) -> Void, moveTick: @escaping (Int) -> Void)
    /// The slots, then the name with the two tick buttons.
    public var body: some View { get }
}
```

`moveTick` gets −1 or 1. Identifiers: `identifier` for the slots, then ".title", ".earlier" and ".later". A tick button
without a neighbour is disabled. Test: `PuzzleTimeStripTests` (VisualCoreUITests, simulator), and the strip tests of
Pendulum Timeglass, whose texts, identifiers and sizes stay as they were.
