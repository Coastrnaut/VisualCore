# Research: R03-G06-07 — Gradient Locksmith onboarding, progression and accessibility

Every decision below starts from the recommended option and the existing project pattern (R03-G05-07 Color Alchemy
Spires, the latest hue game; R03-G03-07 Prism Symphony, the first). Public APIs were read in code on 2026-12-06.

## D1 — The first view

- **Decision:** no new framing code. The R03-G06-06 interaction frames through `SphereFramer` on
  `SphereFraming.authoredCamera(centre:radius:aspect:)` and `orbitLimits(centre:radius:aspect:)`. A new host test
  projects the top-face centre of every glass block and the top of every peg head of all 100 levels at 390 × 844 and
  844 × 390 (clarification 4) and checks the 22-point margin and the square-view bit equality.
- **Rationale:** the shared function is the one place the first view is decided; a second formula would be a copy.
- **Alternatives rejected:** a Locksmith-specific framing (rule 13); fitting the bounding box (depends on yaw).

## D2 — The copy check and the two lifts

- **Decision:** the round-three copy detector (eight normalised lines, comments and braces ignored) over the five
  games' `Progress`, `Tutorial`, `Feedback`, `Clues` and `GuideViews` finds, as exact copies, the hint dispatch of
  `ColorAlchemySpiresFeedback` / `HarmonicArchipelagoFeedback` (19 and 12 lines) and of `PrismSymphonyFeedback` /
  `RippleClockworkFeedback` (14 lines), and the idea-card notes loader of `ColorAlchemySpiresTutorial` /
  `HarmonicArchipelagoTutorial` (21 lines); the same two bodies recur with renamed identifiers in Harmonic Helix,
  Prism and Ripple. Gradient Locksmith would be the sixth copy of each. Two pieces go to VisualCoreSimulation:
  - **L1 `GuideHintRoute<Witness, Failure>`** with `GuideSolveOutcome<Witness>` (`solved(W)`, `trivial`,
    `unsolvable`, `undecided`) and `GuidePlayEnd<Failure>` (`solved`, `failed(F)`), and
    `route(ladderLevel:ended:movesLeft:cost:solve:)` (plan §Hint route).
  - **L2 `LevelProgress.cardNotes(catalogNotes: [String?]) -> [String: String]`**: for each id of `Rules.cardIDs`,
    the note at index `number(of: id) − 1` when present and not nil.

  The five adopters map their solver result onto `GuideSolveOutcome` and the route onto their own hint enum; their
  `witnessHint` bodies keep everything after the cost check. Harmonic Helix passes `max(level, 1)` (its ladder starts
  at 1) and its change count as the cost, and maps `solvedAlready` → `.none`, `undecided` → `.notFound`,
  `unsolvable` → `.noAnswer` (its present answers). Every adopter maps its solver's `trivial(_)` and
  `undecided(work:)` onto the payload-free `GuideSolveOutcome` cases; no hint reads those payloads.
- **Rationale:** the owner's 2026-12-03 ruling lifts any helper a second game would copy; six copies of one dispatch
  is exactly the drift the ruling forbids. Each adopter's hint, tutorial and progress tests pin the behaviour
  unchanged.
- **Alternatives rejected:** leaving the copies to convergence (the copy check would append the same task); a shared
  hint enum (every adopter's sentences and pinned case names would change); shape-only matches (rule declarations,
  contract construction, view typealiases and one-line delegations are shapes, not copies, as in earlier rounds).

## D3 — Locksmith progress rules

- **Decision:** `LockLevelRules: LevelProgressRules` with ids `gl-001` … `gl-100`, band size 20, band opening 10, the
  8 idea-card ids (`gl-021`, `gl-022`, `gl-041`, `gl-042`, `gl-061`, `gl-062`, `gl-081`, `gl-082`), tutorial length
  4, reason code `r3-g06.progress` and complete header "Every lock is open"; typealiases `LockProgress` and
  `LockLevelList`.
- **Rationale:** identical in form to `SpireLevelRules` and `ArchipelagoLevelRules`.
- **Alternatives rejected:** a game-local progress type (duplicate).

## D4 — Clue assignment

- **Decision:** clarifications 1 and 3. Glass blocks carry the clue of their spoke hue; pegs (the held ring head and
  the whole unheld dim peg) the clue of their pin's demanded hue; the stem of a held peg, handles, teeth, belts and
  the hub carry none. Cells 0.16 (blocks) and 0.14 (pegs), antialias 0.08, darkening 0.45. `LockClueSet` holds the
  constants, `clue(hue:)` and `carriesClue(_:)` (true for `glass`, `ring`, `dim`); the shader derives the clue per
  fragment from the hue it already shades, so clue and colour come from one value.
- **Rationale:** a pin holds exactly when the outer block at its spoke shows the demanded hue, so peg and block carry
  the same glyph exactly then; equal hues give equal glyphs because the glyph is injective over the 12 steps.
- **Alternatives rejected:** a clue from the outer hue on an unheld peg (it would always match its block); one cell
  for both (a peg head would show a fragment).

## D5 — Status sentences

- **Decision:** a fixed table keyed by status kind: pin unmet "Pin p needs <demand> but wheel w shows <shown> at spoke
  q." (p the pin's index in level order, w the outer wheel, hues by `HueStep.name`); conflict "Wheel a and wheel b
  both show <hue> at spoke q."; solved "Every pin holds: the lock opens."; no moves left the shared text; impossible
  "No setting of the wheels opens this lock." Playing gives none.
- **Rationale:** each sentence names the place of the failure in the words the VoiceOver elements already use.
- **Alternatives rejected:** naming every unmet pin (the judgement reports one reason; more would disagree with it).

## D6 — Hints

- **Decision:** clarification 2. `LockGuideFeedback.hint(level:play:ladderLevel:)` routes through L1 with
  `GradientLocksmithSolver.solve(level, start: offsets)` and the cost `witness.turnCount`; `.witness(w, level)` gives
  by level `.wheel(w)`, `.turn(wheel:direction:)`, `.target(wheel:sector:turns:)` from the first turn's wheel (the
  sector its target offset + 1, the turns the count of the witness's turns of that wheel). An empty witness gives
  `.ready`.
- **Rationale:** the witness turns free wheels in wheel order, each the shorter way, so its first turn is always
  applicable and every later turn of the same wheel continues it; following level 2 and re-asking reaches the target in
  exactly `turnCount` turns.
- **Alternatives rejected:** hints from the catalog witness (wrong after the player has moved).

## D7 — Tutorial

- **Decision:** `LockTutorial.contract` (`turn` `.move`, `check` `.solveLevel("gl-001")`, `back`
  `.solveLevel("gl-002")`, `free` `.acknowledge`) with the US1 texts; `event(for:)`: an accepted turn → `.moved`,
  every other action nil; the caller reports a commit that solves as `.solved(id)`; restore by replaying the step
  count; idea cards from `LockProgress.cardNotes(catalogNotes:)` over the bundled curriculum.
- **Rationale:** the Spires contract in the same form.
- **Alternatives rejected:** a per-band tutorial (the idea cards carry those teachings).

## D8 — Reduce Motion and Reduce Flashing

- **Decision:** FR-010 for the cues (`shakeWheel` → `shake`, `lockWheel` → `lock`, `flashBudget` → `flashBudget`,
  `showDriver` and `none` → `none`, presented by `GuideCelebration.cue(_:comfort:)`). The beat is 0 under Reduce
  Motion through the existing `setReduceMotion` and `GuideComfort.heldBeat`; the camera transition is the shared
  `GuideCameraTransition`. The glow graph is the existing `setReduceFlashing`.
- **Rationale:** the shared comfort layer decides; Locksmith only maps its cue names. `showDriver` is a steady
  selection highlight (R03-G06-06), not a flash.
- **Alternatives rejected:** a new shared cue case for the driver (every adopter's switch changes).

## D9 — Clue variant programs

- **Decision:** four more program classes in `GradientLocksmithShaders`: `wheelClueProgram` 8, `pinsClueProgram` 9,
  `wheelHighlightClueProgram` 10 and `pinsHighlightClueProgram` 11 (`#define LOCK_CLUE`, plus `LOCK_HIGHLIGHT` for
  10 and 11); the clue uniforms, the include and the clue branch exist only under `LOCK_CLUE`. `programOrder` gains
  the four after the highlight variants; the lit drawing publishes a wheel or the pins part in its clue class while
  clues are on.
- **Rationale:** the R03-G05-06 lesson: code added to a shared program changed a still's bytes although its
  arithmetic was equal; variants keep the base sources identical after preprocessing, so the R03-G06-05 lit stills
  and the R03-G06-06 input stills stay byte-identical.
- **Alternatives rejected:** a runtime `if (u_clues > 0.5)` in the base programs; clue variants for belt and hub (they
  carry no clue).

## D10 — Fixtures and stills

- **Decision:** `CoreTests/Fixtures/progress-fixtures.json` in the Spires form (6 sequences, 6 valid progresses with
  pinned SHA-256, 5 malformed with their typed errors). Stills per runtime in
  `docs/apps/gradient-locksmith/stills-guide/`: gl-021, gl-061 and gl-081 with clues on (greyscale-checked), the
  reduced celebration end frame of gl-001 and the first view of gl-082 at 390 × 844, each PNG with `SHA256SUMS`,
  compared across runtimes within 2/255.
- **Rationale:** the R03-G05-07 evidence form; gl-082 (six wheels, twelve sectors) is the hardest portrait fit.
- **Alternatives rejected:** host-rendered images (not renderer output).

## D11 — Wheel clash clause

- **Decision:** clarification 5, built from `GradientLocksmithLock.judge(level, offsets:).conflicts`: for wheel w, the
  conflicts on seam w − 1 (neighbour w − 1) and on seam w (neighbour w + 1), each neighbour's spokes ascending,
  "same hue as wheel k at spoke q" or "at spokes q1, q2"; appended to `wheelValue` (so to `wheelReading`) as a group
  joined by "; ". The R03-G06-06 test's own reference of the wheel value gains the same clause, computed independently
  from `shown`.
- **Rationale:** one place builds the wheel value, so the element, the announcement and the reading agree.
- **Alternatives rejected:** a separate custom content field (VoiceOver reads it only on request).
