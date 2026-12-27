# Feature Specification: R03-G16-09 — Color Vaults: Unit, integration, simulator and shader regression

**Feature Branch**: `r03-g16-09-unit-integration-simulator-and-shad` (spec directory only; work on `main`)

**Created**: 2026-12-27

**Status**: Clarified

**Ledger gate**: R03-G16-09 (migration ledger, game feature of experience R03-G16) · FR-R03G1609-###,
SC-R03G1609-###, T-R03G1609-###

**Input**: the archived R03-G16-09 `/speckit-specify` prompt with the canonical overrides of the invocation. Product
intent: "Route light through nested chambers with subtractive filter gates." Feature contract: "Make native app compile
on all supported simulators, test real game states, generate goldens and capture evidence." Math basis: a hue index in
Z_12, moved by whole gate steps along a tree of nested chambers and cut by filter arcs. Solver basis: constraint
propagation and backtracking with a uniqueness proof. Hero art: colourful pools of light inside faceted rooms, made
of GLSL hue transforms, procedural glass polygons, light tubes and glow.

Canonical overrides:

- **Packaging (ADR-0009).** Experience R03-G16 inside the single VisualCore app. "Native app compile" means that the
  game's package targets build and test on the simulator. There is no app target, bundle identifier, scheme or store
  listing of its own. Registration and the app link belong to X-R03-G16; the presenter with its probes, the scenario
  manifest and the package manifest belong to R03-G16-10.
- **Simulators.** The archived text says "all supported simulators". Under the owner's rule of 2026-11-14 this gate
  makes one pass on iOS 27.2, from an export outside the documents folder; iOS 26.5 is run once, at X-R03-G16.
- **Money.** Premium tier, unlocked by the shared one-time purchase through the shared purchase controller. The game
  never asks the store. No advertising, tracking, subscriptions, consumables or accounts.
- **Shared pieces (owner ruling 2026-12-03).** Nine round-three games already have this regression. Their shared
  pieces are used unchanged; Color Vaults is the tenth caller. VisualCore gains only the two test-support lifts of
  answer O3.
- **Device-only items:** frame time and memory per quality tier on D1–D3 after ImplementationLock-100, and every
  system accessibility audit. **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G16-07 (pass, work dated 2026-12-26): the four-step tutorial on levels 1 and 2, the idea cards, the progress
    over cv-001 … cv-100 in 5 bands of 20 with six pinned digests, the level list, the three-level hint, the check
    sentences, colour-free hue marks as clue programs 9–12, the comfort settings, six guide stills.
  - R03-G16-08 (pass, 2026-12-27): the schema 2 save (at most 65,536 bytes) with checked restore, kept solutions and
    watching, the offline completion of all 100 levels, the privacy audit, the experience core with 14 controls and
    four quality tiers; 14 save and 14 state digests pinned; four persistence stills.

## Clarifications

### Session 2026-12-27 (specify)

Every figure below is marked **read** (in a file of commit 65e290bd5), **computed** (from a committed file by a
read-only script) or **estimated**. Nothing was built or run for this specification.

Rules and solver (read):

- `ColorVaultsSolver.solve(_:start:budget:)` with a default budget of 4,000,000 and a largest budget of 100,000,000;
  its results are solved, trivial, unsolvable with a certificate, and undecided. The witness carries target, moves,
  solution count, work, contrast, certificate and changed entries.
- `ColorVaultsReplay`: `actions(for:in:)` turns a witness into play actions on ticks 1 … n and a check on n + 1.
- `ColorVaultsPlay`: the actions turn, undo, redo, restart and commit; the outcomes open, failed commit, solved and
  impossible. A stale tick is refused with no cue.
- `ColorVaultsExperienceCore`: digest domain `r03-g16.color-vaults.v2`, 14 controls, four quality tiers, first level
  cv-001.

Curriculum (read and computed):

- 100 entries, schema 1, digest `933083ea…a03498` (read; pinned). Bands start at cv-001, 021, 041, 061 and 081.
- Every entry has one solving setting; none is certified impossible; the witnesses have 751 turns together; the total
  solver work is 2,260, the largest is 37; budget − moves is 4 on 40 levels, 3 on 40 and 2 on 20 (computed).
- cv-001: 2 chambers, budget 7, 3 turns `g1 +1`. cv-081: 9 chambers, a dark target, 12 turns, budget 14. The hero
  cv-100: 8 chambers, 16 turns, budget 18, tier 10, palette glacier (computed).
- 42 gates in 36 levels stand exactly 6 steps, half the ring, from their target, so both ways are equally short. The
  stored moves go `+1` at all 42. The first such level is cv-038; cv-061, cv-081 and cv-100 are among them (computed).

Drawing (read):

- 11 surface classes (floorLit, floorDark, tileOpen, tileFilter, pointerPass, pointerClosed, tube, beaconHeld,
  beaconDim, starHeld, warn) and the backdrop. Four tiers; film, pulse, rhythm and glow differ by tier, and glow is off
  at tier 3. Tiers 0 and 1 have equal surface looks and differ in glow and mesh only.
- 13 fragment programs (0 … 12) and 2 vertex stages. `programSource(classIndex:)` returns the text with its shared
  includes expanded, but gives the raw text when an expansion fails; the pins therefore expand once more with the
  throwing function (FR-006).
- The lit drawing exposes its scene and code fallback reasons, its GPU part count and its release.

Existing evidence and what is missing: the section "Coverage today" below.

Hand-overs: R03-G16-07 and R03-G16-08 hand work to R03-G16-10, X-R03-G16 and the device campaign. **Neither names
R03-G16-09** (read). This gate therefore takes its scope from the archived contract and from the gap table.

Autonomous decisions (no question to the owner):

- D1. The regression adds five properties only: named alterations, pinned frames and shader text, parity at every
  tier, one joined session, and open/close cycles. Everything else is already covered and is not repeated.
- D2. The checker reports a named part and the level id; it changes in-memory copies only.
- D3. The golden set is the shared set of 21 frames and one more frame of an unsolved vault (O1).
- D4. The session runs on cv-001, the one level that a fresh player can open and that solves in three turns.
- D5. The pinned fixtures are written by one run inside `<export>`, copied back, and then checked by a second run
  with the write switch off (O5).

### Session 2026-12-27 (clarify)

Answered by the lead under the owner's standing delegation; the rejected alternatives stand with each answer.

- Q: Does the golden set hold a frame of an unsolved vault? → A: Yes: `start`, cv-081, tier 0, 1,024 px. Its closed
  pointer covers about 4 px, enough for a digest. Rejected: only solved frames, which never show a warning; 2,048 px,
  four times the data for one pointer; the start of cv-001, already the checkpoint `fresh`. (O1)
- Q: Which surface classes are compared with the CPU twin at tiers 1 … 3? → A: All 11, 33 new grids. Rejected: only the
  classes whose looks differ by tier, because that trusts the claim that the test is to prove. (O2)
- Q: Are repeated test bodies lifted into the shared packages? → A: The plan repeats the copy check on its drafted
  calls. If Color Vaults needs the check after a stale action or the prepared core of a memory cycle, that body is
  lifted, at most these two, in a commit of its own with the full shared-change procedure; second named caller Polar
  Waveglass. Rejected: one more silent copy; a lift decided on a rough comparison of texts. (O3)
- Q: What does the local command do about iOS 26.5? → A: It has the five parts of the earlier games. Here only `host`
  runs through it, the simulator suites run from `<export>`, and 26.5 is neither run nor claimed until X-R03-G16.
  Rejected: leaving the part out; running it now against the owner's rule. (O4)
- Q: Where are the pins written? → A: By one write run inside `<export>`; the two JSON files and the stills are copied
  back and committed, and the checks run from a fresh export of that commit with the switch off. Rejected: a simulator
  run inside the documents folder, where file access has stalled since 2026-12-26; pins typed by hand. (O5)

### Amended at checklist, 2026-12-27

Findings of [checklists/regression.md](checklists/regression.md):

- F1: a pinned shader text comes from an expansion that can fail; no raw or `#error` text can be pinned (FR-006).
- F2: solved frames do hold dark floors and closed pointers; only warnings and dim beacons are new in `start`.
- F3: 46 surface grids cover the 44 pairs; the 33 new grids hold 33 different pairs (US3, FR-007).
- F4: the exit gates name every row of the plan; the two lifts and Polar Waveglass are named (FR-012, files).
- F5: a row proves that no existing Core or Scene file changed (`core-scene-unchanged`).
- F6: `<base>` follows the whole adoption of R03-G17-06; a later shared change repeats the simulator rows.
- F7: the still switch is set for the golden run only, because five older suites read it.
- F8: the picture after a memory warning is tested already; the planned second memory test is dropped (US5).
- F9: a part that was not asked for has no line; NOT RUN is for a part that was asked for (US5, schema).
- F10: the two save alterations add one case each; the shared body's repeats are accepted (FR-003).
- F11: ten kinds of alteration, the tenth is a changed contrast (FR-003, SC-002).
- F12: the digest alteration changes the expected digest, not the catalog (US1).
- F13: the transcript holds the panel's check sentence only (§Edge Cases).
- F14: the digest builder's domain and the core's own domain are told apart (data-model.md).
- F15: the coverage table counts 13 surface grids and names the pinned lit stills and the lifecycle test.
- F16: `SHA256SUMS` is checked for the committed folder only (plan.md, row 15).
- F17: cv-001 has no idea card; the session starts with the tutorial text and sends no guide record (US4).

### Corrected at tasks, 2026-12-27

- K1, K2: `pw-27` and the reference regression run right after Polar Waveglass's adoption and before its push, so this
  gate's VisualCore change is closed before the simulator pass.
- K3: three builds, three rows: `sim-build-27-lift`, `sim-build-27-draft` and `sim-build-27` for the check run.
- K4: `vc-lift-only` lists the files of this gate's own commits in VisualCore and VisualCoreRendering;
  `game-unchanged` no longer names VisualCoreRendering; `api` looks for the lines of `api-update`.
- K5: `<base>` follows the adoption in Color Vaults and the repair commit of R03-G17-06.
- K6: README and testing document are edited before `docs` runs.
- K7: `sim-build-27` has no `--result-name`; the tool uses it for test runs only.

### Amended at analyze, 2026-12-27

Findings of the independent review of all documents against the code of e16220b3d:

- A1: a parity grid at the wrong tier would have passed; the tier of the look and the differences between the expected
  tables are checked (FR-007).
- A2: the shared alteration body has no renamed key, no changed digit and only one text; own expectations are added.
- A3: the alteration test gets a `recordTask`, else the write run has a failure that nobody announced.
- A4: the stored actions already hold the check; the replay does not send it twice.
- A5: "the running core is unchanged" cannot fail after a static restore; the restore must throw the named refusal.
- A6: the host test of the prepared core uses a core with four tiers, so that a forgotten setter fails.
- A7: the script class writes its seven test methods; the shared class has none.
- A8: `<base>` and the host part wait neither for the record of R03-G17-06 nor for the VisualCore window, only
  for a working tree without uncommitted edits of another gate.
- A9: the comment "The text itself is not pinned" of the highlight parity suite is corrected in this gate.
- A10: the drawing of a memory cycle is checked for its tier.
- A11 to A17: a tuple label, a conformance, line numbers, the early leak failure, the paths of `since-export` and
  `game-unchanged`, the order of a table.

## Coverage today

The gate must not repeat the left columns. Host total before this gate: 371 tests in 28 suites, 103.7 s with the build
(read, check `ci-mirror-f-r3` of R03-G16-08).

| Existing suite | Covers already | Not covered: added here |
|---|---|---|
| Core: Level, Field, Play, Puzzle, Solver, Counterexample, Replay, Compiler, PlayRestore | rules, refusals, solver, 751-turn replays | nothing to add |
| Core: Curriculum | digest pin; re-solve of all 100 levels: target, moves, work, contrast, certificate; brute force agreement | which kind of fault it was, by name; budget and count faults told apart |
| Core: Solutions, Progress, Tutorial, Feedback, PrivacyAudit, Probe | kept solutions, order, texts, privacy | nothing to add |
| Scene: Scene, Look, LookProbe, SceneProbe, HighlightTwin, Clues, FirstView | scene and look digests, clue data | the golden frame list as data |
| Scene: Interaction | touch and key transcripts of the input model | the same input joined with core, panel, drawing and save |
| Scene: Save | refusals, flipped bytes, faulty kept entries | nothing to add; the two shared alterations are only counted here |
| Scene: ExperienceCore | 100 witnesses offline, reset, tier outside digest and save on a fresh core | the same play at tiers 0 … 3 gives one digest and one save |
| Experience: LookParity | 11 classes at tier 0 (13 grids: floorLit and tube twice), 5 backdrops, zero grids | the 33 class grids of tiers 1 … 3 |
| Experience: HighlightParity, Guide | highlight and mark programs against the CPU twin | the text of the 13 programs |
| Experience: LitStill, Still, PersistenceStill | stored stills; start checks measured and not stored; the same frame after release, new context, resize and memory warning | frame digests at every tier; one stored unsolved frame |
| Experience: Input, Guide | view elements and panel, each alone; the five lit stills at tier 0 pinned by digest | one session through both |
| none | — | repeated open, draw, warn and close; one local command |

## Product meaning

Color Vaults is finished as a game and as a picture; nothing yet says in one run that it is still both. After this gate
a change anywhere in the shared packages, the levels, the shaders or the input is answered with a name: this level,
this part, this program, this frame, this step of the session. The player gets vaults that stay solvable, look the
same tomorrow, and resume where they were left.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every vault stays solvable and a fault is named (Priority: P1)

A developer changes a level, the solver or the rules. The regression replays and re-solves all 100 vaults and, when
something is wrong, says which vault and which part.

**Why this priority**: a paid vault that cannot be solved is the worst fault the game can ship. The existing tests
notice most faults, but do not tell a lost solution from a too small budget or from another equally short route.

**Independent Test**: host only. The committed catalog gives no failure; each altered in-memory copy gives exactly the
expected failure.

**Acceptance Scenarios**:

1. **Given** the committed catalog, **When** it is checked, **Then** the list of failures is empty and 100 levels were
   counted.
2. **Given** a copy of cv-037 whose budget is lowered from 9 to 4 while its witness needs 5 turns, **When** it is
   checked, **Then** every failure names cv-037 and the part `budget` is among them.
3. **Given** a copy of cv-061 in which every turn of one half-ring gate has the other direction, **When** it is
   checked, **Then** the only failure names cv-061 and the part `moves`.
4. **Given** an expected digest that differs from the catalog's in one digit, **When** the catalog is checked against
   it, **Then** the only failure names `catalog` and the part `digest`.

---

### User Story 2 - The picture is pinned, frame by frame and program by program (Priority: P1)

A developer edits a shared shader include or a look value. The regression says which programs changed their text and
which frames changed their pixels.

**Why this priority**: the vaults are drawn by code alone. A shared include is used by many games, so an edit made for
one game can change another one unseen; this has happened to Color Vaults (counterexample 1).

**Independent Test**: one simulator suite with a stored manifest of frames and a table of 15 text digests.

**Acceptance Scenarios**:

1. **Given** the stored manifest, **When** the 22 frames are drawn, **Then** each frame's digest equals its pin and no
   drawing reports a fallback.
2. **Given** one digit changed in an in-memory copy of a program's text, **When** the pins are compared, **Then** the
   problem names that program and no other.
3. **Given** the unsolved frame of cv-081, **When** its stored still is looked at, **Then** a red warning and dim
   beacons are visible, which no solved frame shows, beside a dark floor.
4. **Given** a manifest with a missing, an additional or a renamed key, **When** it is compared, **Then** the key is
   named and nothing is written.

---

### User Story 3 - GPU and CPU agree on every tier (Priority: P2)

A player with an older device gets a lower quality tier. The picture has less film, pulse and glow, but the hues that
carry the puzzle are the same as those the rules describe.

**Why this priority**: today the comparison runs at tier 0 only, while four tiers ship.

**Independent Test**: 46 grids that cover the 44 pairs of surface class and tier, drawn by the shader and computed by
the CPU twin; 33 of them are new, one for each pair of tiers 1 … 3.

**Acceptance Scenarios**:

1. **Given** the 11 surface classes, **When** each is drawn at tiers 0 … 3, **Then** every channel of every cell is
   within 2/255 of the CPU twin.
2. **Given** the list of grids, **When** it is counted, **Then** all 44 pairs are covered, the 33 new grids hold 33
   different pairs, and every name occurs once; a missing pair is named.
3. **Given** one witness played at each tier, **When** the core digests and saves are compared, **Then** all four are
   equal.

---

### User Story 4 - One whole play session, from the first instruction to watching the solution (Priority: P1)

A player opens the first vault, turns the gate with a finger and with VoiceOver, checks too early, undoes, solves,
leaves, comes back and watches the solution.

**Why this priority**: input, rules, panel, drawing and save are tested one by one. Only a joined session shows that
they work together.

**Independent Test**: one simulator suite that drives the real input view and compares 12 checkpoints with a stored
transcript.

**Acceptance Scenarios**:

1. **Given** a fresh start on cv-001, **When** a turn with an old tick is sent and level 2 is opened, **Then** both
   are refused, the state digest and the save do not change, and only the locked level is announced.
2. **Given** the gate at step 0, **When** a drag turns it back by one step and a VoiceOver increment turns it forward,
   **Then** it shows step 11 and then step 0, and a check fails with a sentence that names chamber 1.
3. **Given** the restarted level, **When** three forward turns and a check are made, **Then** the vault is solved and
   level 2 is open.
4. **Given** the solved session, **When** it is saved, restored into a new core and the solution is watched to its
   end, **Then** the restored digest equals the saved one and the watched end shows the solved setting.

---

### User Story 5 - Opening and closing leaves nothing behind, and one command tells it all (Priority: P2)

A player opens and closes the game many times in the single app. A developer runs one local command and reads one
summary.

**Why this priority**: in one app, a leak of one game harms the other ninety-nine.

**Independent Test**: 12 open, draw, warn and close cycles in a process of their own; the command's plan is checked by
a script test without starting a process.

**Acceptance Scenarios**:

1. **Given** 12 cycles over the four tiers, **When** each closes, **Then** no GPU object is alive, and in the isolated
   run every reading of cycles 2 … 12 is within 16 MB of cycle 1.
2. **Given** a memory warning in the middle of a cycle, **When** the scene is drawn again, **Then** it is rebuilt with
   the same picture (the picture by the existing lifecycle test of the lit still suite, the parts by the cycles).
3. **Given** the local command with one failing part, **When** it ends, **Then** that part is named, the others still
   ran, and the exit code is not 0.
4. **Given** a part that was asked for and whose runtime or still folder is missing, **When** the summary is printed,
   **Then** its line says NOT RUN and never PASS, and the exit code is not 0; a part that was not asked for has no line.

### Edge Cases

- cv-081 has a dark target: a missing leak check would pass on every level without one.
- A gate at half a ring: both directions are right for the player; only the stored route is pinned.
- The undo after a failed check reopens the play; the check sentence leaves the panel.
- The check sentence has two sources today, the input model and the panel. Neither the input view nor the session asks
  the input model for it, so the transcript holds the panel's sentence. One spoken sentence in the shipped presenter
  belongs to R03-G16-10.
- Another gate changes shared code after the check run: the changed file is shown before the record, and the simulator
  rows run again from an export of the new commit.
- The still switch stays exported after the golden run: older suites would write into the golden folder and the input
  suite would skip its digests. It is unset before the next row.
- A shared include that no longer expands: the shader pin fails by program name, also in a write run.
- A pinned gate has an adjustable element as well; it answers with its text and turns nothing.
- The memory suite also runs inside the full pass; there it checks GPU objects only, because other suites share the
  process.
- An optimised build may differ in the last bit of a mesh; pins are written and compared in debug builds only.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1609-001**: The regression MUST check all 100 vaults: the stored witness solves the level through the play
  rules, stays inside the budget, has the stored fewest move count, and the re-solve gives the stored target, moves,
  contrast and exactly one solving setting. The committed catalog MUST give no failure.
- **FR-R03G1609-002**: Every failure MUST name one item (a level id or `catalog`) and one part out of `witness`,
  `budget`, `fewest`, `moves`, `unique`, `target` and `digest`, in a fixed order, equal on every run.
- **FR-R03G1609-003**: Ten kinds of alteration MUST each be detected with their name: a dropped turn, a
  reversed half-ring route, a budget below the move count, a changed move count, a second solving setting, a changed
  target, a changed expected digest, a flipped byte in a save, an altered kept solution, and a changed contrast (named
  `target`). All act on in-memory copies. The two save alterations MUST use the shared bodies and MUST each add a case
  that the save suite lacks; positions that the shared body always repeats are accepted.
- **FR-R03G1609-004**: The golden set MUST be data: levels cv-001, 021, 041, 061 and 081 at tiers 0 … 3 and the hero
  cv-100 at tier 0, each at its solving setting, 256 × 256 px; and the frame `start`, cv-081 at its start setting, tier
  0, 1,024 × 1,024 px (O1). All frames are drawn lit, without glow, at beat 0, with marks and highlight off.
- **FR-R03G1609-005**: Each golden frame's digest MUST equal its pin on iOS 27.2. A drawing that fell back, is at
  another tier or beat, has marks, a highlight or a camera of its own, or keeps GPU parts after it was replaced MUST
  be reported by frame key.
- **FR-R03G1609-006**: The text of all 2 vertex stages and 13 fragment programs, with shared includes expanded, MUST be
  pinned by digest under its program name. A changed, missing or additional program MUST be named. Placeholders MUST
  fail outside a write run. A text that does not expand, still holds `#include` or `#error`, or differs from the text
  the drawing compiles MUST be named and MUST NOT be pinned, also in a write run.
- **FR-R03G1609-007**: Every one of the 11 surface classes MUST be compared with the CPU twin at each of the four
  tiers within 2/255 per channel: 13 existing grids at tier 0 and 33 new ones, 46 grids for 44 pairs. The 33 new pairs
  MUST be different and the coverage of all 44 MUST be checked. A grid drawn or computed at another tier than its own
  MUST fail. The existing grids and their names stay.
- **FR-R03G1609-008**: The quality tier MUST be presentation only: the same actions at tiers 0 … 3 give the same core
  digest and the same save, and the declared number of tiers equals the number of looks.
- **FR-R03G1609-009**: One session through the input view, the experience core, the guide panel, the lit drawing and
  the save MUST produce the 12 checkpoints `fresh`, `tutorial`, `stale`, `drag`, `voiceover`, `check`, `undo`, `solve`,
  `save`, `restore`, `watch-start` and `watch-end`, each with a core digest, a frame digest and an accessibility value,
  equal to the stored transcript.
- **FR-R03G1609-010**: Twelve open, draw, warn, draw and close cycles over the four tiers MUST leave 0 live GPU parts
  after each warning release and each close. The footprint bound of 16 MB MUST be applied only in a process of its
  own.
- **FR-R03G1609-011**: Pins, manifest and transcript MUST be written only when the write switch is set; without it a
  difference fails and no file changes. One local command MUST run the parts and print one summary in which a part
  that did not run is NOT RUN and makes the exit code non-zero when it was asked for.
- **FR-R03G1609-012**: The feature MUST NOT change the game's rules, levels, look, shaders, input, saves or earlier
  stills. VisualCore gains only the two lifts of the plan's copy check, both in VisualCoreTestSupport: the check after a
  stale action (`PuzzleSessionScript.staleProblems`) and the prepared core of a memory cycle (`PuzzleMemoryCore.open`).
  Their callers are Color Vaults and Polar Waveglass, and the full procedure for shared changes runs. New host tests
  together take at most 30 s, without a clock assertion, a random source or a soak.

### Input schema (proposal)

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `VC_WRITE_GOLDENS` | switch | unset | Write the golden manifest and the session transcript (on purpose only). |
| `VC_WRITE_STILLS` | folder | unset | Write the golden frames as PNG files; set in the shell only, never in a recorded command. |
| `COLOR_VAULTS_MEMORY_ISOLATED` | switch | unset | Apply the 16 MB bound; own process. |
| `--only` | part names | all | Parts of the local command: host, sim27, sim26, memory, stills. |
| `--skip-simulator` | flag | off | Leave the simulator parts out; they have no line in the summary. |

On the simulator a switch is passed with the prefix `TEST_RUNNER_`. Range of `--only`: the listed names; any other name
is refused before anything starts.

### Key Entities

- **Regression failure** (shared): an item and a part, ordered.
- **Golden frame** (shared): a key, a level, a tier, a beat and a size, with its pinned digest.
- **Golden manifest** (shared): schema 1, the frames and digests.
- **Shader pin**: a program name and the digest of its expanded text.
- **Parity pair** (shared): a surface class and a tier.
- **Session transcript** (shared): 12 checkpoints in order.
- **Memory cycle** (shared): one open, draw, warn, draw and close with its readings.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G1609-001**: 100 of 100 vaults pass the check with 0 failures, 751 witness turns in all.
- **SC-R03G1609-002**: 10 of 10 kinds of alteration are detected, each with exactly the expected names.
- **SC-R03G1609-003**: 22 of 22 golden frames and 15 of 15 shader texts equal their pins on iOS 27.2; a second run of
  the same build gives the same bytes.
- **SC-R03G1609-004**: 44 of 44 parity pairs, in 46 grids, are within 2/255 per channel.
- **SC-R03G1609-005**: 12 of 12 session checkpoints equal the stored transcript.
- **SC-R03G1609-006**: 12 of 12 cycles end with 0 GPU parts; in the isolated run the largest distance from cycle 1 is
  at most 16 MB.
- **SC-R03G1609-007**: Every Color Vaults test passes on the host and on iOS 27.2 with 0 failures; the host mirror of
  the CI group stays below 432 s; all earlier stills are byte-equal to `<base>`.
- **SC-R03G1609-008** {device}: after ImplementationLock-100, frame time and memory at each tier are recorded on
  D1–D3.

## Non-functional guardrails

- **Deterministic:** no clock, random source, network or device state decides a result.
- **Short:** new host tests at most 30 s together; each simulator command at most 540 s. Estimated: host 5 to 10 s,
  the 33 new grids 2 to 3 s, golden suite below 10 s, session and memory below 20 s each.
- **Code-only pictures:** every golden is a frame of the GL renderer; no mock-up and no stored art as input.
- **Offline and private:** the test uses no network, account or personal data; fixtures hold synthetic values only.
- **Portable shaders:** no shader is changed; the pins make a later change visible.
- **Repository size:** 22 PNG files; estimated below 3 MB.
- **Builds:** pins of frames and meshes are compared in debug builds. Test support reaches no release product.

## Replay, invalid actions, UI and limits

- **Replay strategy:** a stored witness is replayed as player actions with ticks 1 … n and a check. The session
  replays scripted touches and accessibility actions through the real view. Both compare digests of the state, not
  times.
- **Response to an invalid action:** the stale turn answers `r03-g16.staleTick`, without sound, text or change. The
  locked level answers `r03-g16.locked`, its text is shown and announced. After each, digest and save are the same.
  Nothing is retried, repaired or guessed.
- **UI behaviour:** this feature adds no control, text or screen. The session reads the existing panel, the gate
  element 201 and the watching state. Numbers and marks, not colour alone, carry the values it compares.
- **Limits:** 100 levels; 22 frames; 15 texts; 44 pairs; 12 checkpoints; 12 cycles; 65,536 bytes per save; a solver
  budget of 4,000,000 per level (largest need 37, computed).

## Counterexamples (real cases the feature must catch)

1. **A shared shader edit that nobody named.** Commit ed4933388 (2026-12-26, gate R03-G17-05) changed Color Vaults'
   pool function and added `vc/level.glsl` to its header, for the sake of another game. The look digest stayed equal,
   the commit message says "simulator proof T-042 open", and the parity suite states "The text itself is not pinned".
   With the pins, all 13 fragment programs would have been named in the same change, because every one contains the
   header and the shading functions.
2. **A wrong warning or closed-pointer colour.** The start checks are "measured, never stored", and the one closed
   pointer of cv-081's start covers 1 px at 512, about 4 at 1,024 and 13 to 16 at 2,048. Frames of solved vaults contain
   no warning and no dim beacon. They do contain closed pointers (four in cv-081, one in cv-100), which may cover a
   pixel or less at 256 px. A change of these colours that keeps the caps can leave every solved still equal. The frame
   `start` and the class grids at every tier catch it.
3. **Another equally short route.** In 36 of 100 vaults a gate stands half a ring from its target. A solver that
   prefers `−1` there keeps target, count and uniqueness, but the stored route, the hint and the watched solution no
   longer agree with it. The checker names the level, for example cv-061, and the part `moves`; a check of target and
   count alone would pass.

## Impossible states

- A pin, manifest or transcript written without the switch, or a placeholder that passes.
- A part that did not run and is reported as passed; an iOS 26.5 result claimed by this gate.
- A golden frame drawn by the fallback, with marks, a highlight or glow, or at a tier other than its key says.
- A session checkpoint whose digest changed on a refused action.
- A tier that is part of the state digest or of the save.
- A live GPU part after a close.
- An alteration written to the committed catalog or to a player's save.

## Acceptance by GL stills

- The golden suite writes 22 PNG files `golden-<key>.png` into `docs/apps/color-vaults/stills-golden/ios27`, with their
  digests, from the renderer. Their digests equal those of the manifest.
- They are looked at once by the lead before the gate is recorded, against this list: the hue pools are told apart; the
  hero cv-100 shows nested rooms, tubes and lit targets; tier 3 is plainer than tier 0 with the same hues; `start`
  shows a dark floor, dim beacons and a red warning; no frame is empty, cut off or grey.
- A second run compares the files with limit 0. The iOS 26.5 set is made at X-R03-G16, at most 2/255 apart.
- The stills of R03-G16-04 … 08 stay byte-equal.

## Source provenance

Read at commit 65e290bd5. Paths are below `Packages/ExperiencesRound03/ColorVaults/` unless they start at the root.

| Fact | Source |
|---|---|
| Solver budgets and certificate limit; `solve` | Core/ColorVaultsSolver.swift:143, 145, 148; :159 |
| Witness to actions; digest; verify | Core/ColorVaultsReplay.swift:59; :46; :79 |
| Order of the checks; stale tick | Core/ColorVaultsPlay.swift:256; :261 |
| Catalog entry and digest | Core/ColorVaultsCurriculum.swift:389; :487 |
| Pinned catalog digest | CoreTests/ColorVaultsCurriculumTests.swift:75 |
| Re-solve of all levels; brute force | CoreTests/ColorVaultsCurriculumTests.swift:609; :644 |
| Surface classes; programs | Scene/ColorVaultsLook.swift:527; :538 |
| Pinned look digest | SceneTests/ColorVaultsLookTests.swift:82 |
| CPU twin of the pool and of a class | Scene/VaultShading.swift:106; :317 |
| Shader header; pool; table; program source | Experience/ColorVaultsShaders.swift:325; :385; :826; :838 |
| Vertex stage names | Experience/ColorVaultsShaders.swift:806, 808 |
| Fallback reasons; release | Experience/ColorVaultsLitDrawing.swift:120, 124; :307 |
| Parity at tier 0 only | ExperienceTests/ColorVaultsLookParityTests.swift:129 |
| "The text itself is not pinned" | ExperienceTests/ColorVaultsHighlightParityTests.swift:17 |
| "measured, never stored"; pointer sizes | ExperienceTests/ColorVaultsLitStillTests.swift:37; :80–83 |
| Two sources of the check sentence | Scene/ColorVaultsInputMap.swift:277; Core/ColorVaultsFeedback.swift:91 |
| Witnesses through the core; tier outside the digest | SceneTests/ColorVaultsExperienceCoreTests.swift:542; :273 |
| Save alterations in use | SceneTests/ColorVaultsSaveTests.swift:627 |
| Test target without resources | Packages/ExperiencesRound03/Package.swift:722–743 |
| CI group of the game | .github/workflows/ci.yml:339 |
| Archived prompt | docs/archive/planning/rounds/round3.md:17751 |

## Rejection as a duplicate

The feature is rejected as a duplicate, in whole or for the part concerned, when it

- re-implements the solver, the compiler, the renderer, the CPU twin, the save alterations or the still comparison;
- copies a regression piece of an earlier game instead of using the shared one;
- repeats a test of the table "Coverage today" without one of the five new properties (D1);
- adds a second table of levels, looks or program names next to the existing ones;
- finds, when the plan is made, that a file named below already exists in the repository.

## Exit gates

Each row is `python3 scripts/migration_ledger.py run-check --gate R03-G16-09 --name <name> -- <argv>`, run from the
repository root. Long arguments are written `P` = `Packages/ExperiencesRound03`, `S` = `ExperiencesRound03-Package`,
`E` = `ColorVaultsExperienceTests`, `X` = `python3 <export>/scripts/xcodebuild_package.py --package P --scheme S
--destination sim-27.2`; the recorded commands write them out. Switches are exported in the shell. The rows are those of
plan.md, section Checks, which adds order, times and the switch of each row.

| Name | Command | Passes when |
|---|---|---|
| `api-before` | `python3 scripts/check_public_api.py` | exit 0; count noted |
| `cv-before` | `timeout 540 swift test --package-path P --filter ColorVaults` | 371 tests in 28 suites today, 372 expected with the test of R03-G17-06; the count at `<base>` is noted |
| `vc-host` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreTestSupportTests` | exit 0; 6 new tests |
| `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources` | exit 0 |
| `api-update` | `python3 scripts/check_public_api.py --update` | only the lift lines added; `git diff` read |
| `pw-manifest-write` | `python3 scripts/check_package_manifest.py --experience r03-g09.polar-waveglass --write` | exit 0; two test hashes change |
| `pw-manifest` | `python3 scripts/check_package_manifest.py --experience r03-g09.polar-waveglass` | exit 0 |
| `cv-regression` | `timeout 540 swift test --package-path P --filter 'ColorVaults(Regression\|Golden)Tests'` | 19 tests in 2 suites; 0 failures of 100 levels; 10 alterations named |
| `type-scan-cv` | `timeout 540 swift build --package-path P --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no warning in a Color Vaults file; objects counted |
| `cv-api` | `python3 scripts/check_public_api.py --packages P/ColorVaults --baseline .build/r03g1609-cv-api.txt --update` | 0 undocumented |
| `ci-mirror-f` | `timeout 540 swift test --package-path P --filter ColorVaults` | exit 0, below 432 s (last 103.7 s) |
| `sim-build-27-lift` | `X --action build-for-testing` | exit 0 on the commit of Polar Waveglass's adoption |
| `sim-build-27-draft` | `X --action build-for-testing` | exit 0 on the commit of the iOS suites, before its push |
| `sim-build-27` | `X --action build-for-testing` | exit 0 on the commit with the pins |
| `pw-27` | `X --action test --only-testing PolarWaveglassExperienceTests/PolarWaveglassSessionTests PolarWaveglassExperienceTests/PolarWaveglassMemoryTests --result-name r03g1609-pw-27` | 2 tests; pinned transcript unchanged |
| `golden-27` | `X --action test --only-testing E/ColorVaultsGoldenFrameTests E/ColorVaultsLookParityTests --result-name r03g1609-golden-27` | 4 and 8 tests; 22 frames, 15 texts, 46 grids for 44 pairs; pin switch off, still switch on |
| `session-27` | `X --action test --only-testing E/ColorVaultsSessionTests --result-name r03g1609-session-27` | 12 checkpoints; both write switches off |
| `memory-27` | `X --action test --only-testing E/ColorVaultsMemoryTests --result-name r03g1609-memory-27` | 12 cycles, 0 parts, at most 16 MB; isolated switch set |
| `suites-27` | `X --action test --only-testing ColorVaultsCoreTests ColorVaultsSceneTests E --result-name r03g1609-suites-27` | 0 failures; both write switches off; split by suite if it nears 540 s |
| `golden-copy-equal-27` | `python3 scripts/compare_stills.py --a docs/apps/color-vaults/stills-golden/ios27 --b <export>/docs/apps/color-vaults/stills-golden/ios27 --limit 0` | worst 0/255 over 22 stills |
| `earlier-stills` | `git diff --exit-code --stat <base> -- docs/apps/color-vaults/stills docs/apps/color-vaults/stills-lit docs/apps/color-vaults/stills-input docs/apps/color-vaults/stills-guide docs/apps/color-vaults/stills-persistence` | no output |
| `game-unchanged` | `git diff --exit-code --stat <base> -- P/ColorVaults/Experience P/ColorVaults/Core/Resources External` | no output |
| `core-scene-unchanged` | `git diff --exit-code --stat --diff-filter=a <base> -- P/ColorVaults/Core P/ColorVaults/Scene` | no output: files were added, none was changed or removed |
| `vc-lift-only` | `git log --name-only --oneline --grep=R03-G16-09 <base>..HEAD -- Packages/VisualCore Packages/VisualCoreRendering` | this gate's own commits list exactly the five files of the lifts: two sources, two test files and the README; none in VisualCoreRendering |
| `local-command` | `python3 scripts/color_vaults_regression.py --only host` | exit 0 with one summary |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | exit 0 |
| `reference-2-x` | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | exit 0 |
| `script-tests-1` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` | exit 0 |
| `script-tests-2` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` | exit 0 |
| `script-tests-3` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` | exit 0 |
| `api` | `python3 scripts/check_public_api.py` | exit 0; the lines that `api-update` added are still there; lines of a later gate are quoted |
| `docs` | `python3 scripts/validate_docs.py` | exit 0 |
| `steering` | `python3 scripts/validate_autocreator.py` | exit 0 |
| `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | read and stated as it is; the gate does not wait for it |
| `since-export` | `git diff --exit-code --stat --diff-filter=a <export-head> -- Packages/VisualCore/Sources Packages/VisualCore/Package.swift Packages/VisualCoreRendering/Sources Packages/VisualCoreRendering/Package.swift P/ColorVaults` | no output; otherwise rows 12 to 18 run again from a new export |
| `catalog` | `python3 scripts/build_catalog.py --check` | exit 0; the last check before the record |

Later, not here: iOS 26.5 and the app link at X-R03-G16; frame time, memory and audits on devices.

## Traceability

| From | Used here | Requirement |
|---|---|---|
| R03-G16-07 tutorial, panel, hint, check sentences | checkpoints `tutorial`, `check`, `undo` | FR-009 |
| R03-G16-07 progress and locked levels | checkpoint `stale` with level 2 locked, `solve` opens it | FR-009 |
| R03-G16-07 clue programs 9–12 | 4 of the 15 shader texts | FR-006 |
| R03-G16-08 save, restore, watching | checkpoints `save` to `watch-end`; two alterations | FR-003, FR-009 |
| R03-G16-08 core with four tiers | tier neutrality | FR-008 |
| R03-G09-09 Polar Waveglass session and memory bodies | the two lifts and their second caller | FR-012 |
| US1 | FR-001, 002, 003, 012 | SC-001, 002 |
| US2 | FR-004, 005, 006, 011 | SC-003, 007 |
| US3 | FR-007, 008 | SC-004 |
| US4 | FR-009, 011 | SC-005 |
| US5 | FR-010, 011 | SC-006, 007, 008 |

## Proposed files (not yet built)

New, below `Packages/ExperiencesRound03/ColorVaults/`:

- `Core/ColorVaultsRegression.swift`: the catalog checker on the shared `RegressionCheck`, one enum.
- `Scene/ColorVaultsGolden.swift`: the frame list on the shared `GoldenFrameSet`, with the frame `start`.
- `CoreTests/ColorVaultsRegressionTests.swift`: the committed catalog and the alterations.
- `SceneTests/ColorVaultsGoldenTests.swift`: the frame list, the tier declaration, tier neutrality.
- `ExperienceTests/ColorVaultsGoldenFrameTests.swift`: the frames and the 15 pins, in the table form that the package
  manifest tool reads at R03-G16-10.
- `ExperienceTests/ColorVaultsSessionTests.swift` and `ExperienceTests/ColorVaultsMemoryTests.swift`.
- `ExperienceTests/Fixtures/golden-frames.json` and `ExperienceTests/Fixtures/session-transcript.json`.

New elsewhere:

- `scripts/color_vaults_regression.py`: the game's settings for the shared runner.
- `docs/apps/color-vaults/stills-golden/ios27/`: 22 PNG files and their digest list.
- `Packages/VisualCore/Sources/VisualCoreTestSupport/PuzzleMemoryCore.swift`, and below
  `Packages/VisualCore/Tests/VisualCoreTestSupportTests/` the files `PuzzleSessionStaleTests.swift` and
  `PuzzleMemoryCoreTests.swift`.

Edited: `ExperienceTests/ColorVaultsLookParityTests.swift` (tiers 1 … 3),
`ExperienceTests/ColorVaultsHighlightParityTests.swift` (one header comment),
`Packages/ExperiencesRound03/Package.swift` (the resource folder of the experience tests), `scripts/test_scripts.py`
(one test class), `README.md`, `docs/automatedtesting.md`, and the planning index and catalog after the new spec
directory. For the lifts: `PuzzleSessionScript.swift` of VisualCoreTestSupport, `docs/api/visualcore-public-api.txt`,
`Packages/VisualCore/README.md`, Polar Waveglass's session and memory tests and its package manifest.

## Assumptions

- The rules, levels, look, input, core and save of R03-G16-01 … 08 are right; this feature adds checks to them.
- The 16 MB bound is a cautious simulator bound, as in the earlier games; device bounds come from the device campaign.
- Frames of one build are byte-equal between runs of iOS 27.2, as recorded in the earlier gates of this game.
- cv-081's start setting shows warnings, dark floor and one closed pointer, as the start checks measured.
- CI runs the host suites of the game in its own group already, so the workflow file needs no change.
- The shared regression pieces stay as they are at 65e290bd5 until the plan; the plan reads them again and adds two.
- R03-G17-06 has committed its adoption in Color Vaults and its repair of Polar Waveglass before `<base>` is taken.
