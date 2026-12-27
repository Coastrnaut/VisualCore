# VisualCore (pure modules)

Host-testable Swift modules with no GPU and no UIKit. They run on macOS for `swift test` and on
iOS 26+ inside apps. The package map and dependency rules R1–R5 are in
[`specs/002-architecture-contracts/contracts/package-map.md`](../../specs/002-architecture-contracts/contracts/package-map.md).

| Product | Purpose |
|---|---|
| VisualCoreMath | vectors, matrices, quaternions, cameras, double-precision plane viewports (PlaneViewport) and size-independent framings (PlaneFraming), log-scale framing flights and tour timelines (FramingFlight, TourTimeline), precision advice (PrecisionAdvisor), easing, camera rails with comfort limits (CameraRail, RailPose, ComfortLimits, RailFlight) origin rebasing for long journeys (OriginRebase), anchored-label layout (AnchoredLabelLayout), the hue ring of Z_12 with chord kinds (HueStep, HueGlyph, ChordKind), integer grid points (GridPoint), standing waves on the harmonic kernel (StandingMode) and polyline course judgements (PolylineCourse, CourseSphere, CourseCapsule, CourseContact, CourseClosePair), ring turns (RingTurns), rectangular cell grids with orthogonal neighbours and pairs (CellGrid, CellPair), signed drive trees of follower chains (DriveTree) and ranked bounded stacks with push/pop edits (BoundedStacks) and, from R03-G07-01, the pinned integer table of radial drum modes D_R(n, k) = round(1,024 · J₀(j₀,ₙ k / R)) for R 8, 12, 16 and modes 1 … 5 with summed profiles (DrumModes, DrumTerm) and, from its convergence, the bounded breadth-first digest walk of reachable boards (ReachableDigest) and, from R03-G08-01, exact light through quarter-turn couplers: Gaussian-integer amplitudes on a doubled scale, a coupler (1 ± iᵖ)/2 applied twice, and per-layer intensities over 4^layer (GaussianInt, Coupling, OpticsReadout, QuarterTurnOptics) and, from R03-G09-01, integer cosine tables, cyclic crests and swept ranges of closed profiles (CyclicProfile) and, from R03-G10-01, integer sine tables, rounded phase indices and samples of standing modes on intervals of any length (IntervalModes) and, from R03-G11-01, inclusive integer boxes with exact segment contact (GridBox2) and the in-order match of targets on a cycle (CyclicOrder, CyclicOrderMatch) and, from R03-G12-01, the overflow-safe count of distinct arrangements of a multiset (TileArrangements) and the connectivity of a cell region (CellGrid.isConnected) and, from R03-G13-01, the neighbour pairs between two cell sets (CellGrid.pairs(between:and:)) and one ±1 step of an indexed dial (DialTurn) and, from R03-G14-01, the summed table profile of a ring (CyclicProfile.harmonicSum) and the steepest strict descent of a marker on a closed profile (CyclicProfile.descent, CyclicDescent) and, from R03-G15-01, the weighted table sum at arbitrary indices (CyclicProfile.weightedSum) and the Manhattan distance of grid points (GridPoint.manhattanDistance) and, from R03-G16-01, the arc test of the hue ring (HueStep.isOnArc) and the parent–child and sibling pairs of a drive tree (DriveTree.adjacentPairs) and, from R03-G17-01, the six axis directions of the integer lattice (LatticeAxis) and the one-cell step and box test of grid points (GridPoint.stepped(along:), GridPoint.isInside(size:)) and, from R03-G18-01, the overflow-checked travel index k · d + o of a wave (CyclicProfile.travelIndex) and, from R03-G19-01, the exact triangle-wave shuttle of a swinging body (ShuttleStep) and the first shared-position or swap contact among moving bodies (BodyContact.first(previous:current:)) and, from R03-G12-03, the board symmetries of a cell grid (GridSymmetry, CellGrid.symmetries, CellGrid.image(of:under:)) and, from R03-G13-03, modular rank and independence (ModularRank) and the transposing grid maps (CellGrid.transposed, CellGrid.transposedImage(of:under:)) |
| VisualCoreSimulation | fixed-step clock, seeded RNG, timelines, particle pool, NaN guard, CPU field grids, storage precision, time-step policy, bounded steering and neighbour search, 2D overlap and swept collision tests; R03-G02-07: the level progression shared by puzzle games (`LevelProgressRules`, `LevelProgress<Rules>` with one canonical JSON form and SHA-256 digest, the band opening rule, `LevelOpenRefusal`, `LevelProgressError`, `LevelList<Rules>`, `HintLadder`); R03-G02-08: kept solutions (`TraceableAction`, `ActionTrace` of the effective actions since the last restart, `KeptSolution`, `KeptSolutions` with the 64-action bound, keep rule and reconciliation, `SolutionWatch` "Step p of n"); R03-G03-08: the keep-and-merge of a new solution into the sorted kept list (`KeptSolutions.merge`) and the watching value (`PuzzleWatching`: a `SolutionWatch` and the play copy it drives, `stepped(apply:)`); R03-G03-02: the product search with a refutation certificate (`ProductSearch`, `ProductSearchOutcome`, `ProductRefutation`, `RefutationEntry`, `RefutationChecker`) and the replay digest chain (`FingerprintChain`); R03-G03-03: curriculum band filling (`CurriculumBandFiller`, `CurriculumCandidate`, `CurriculumRejection`, `CurriculumBandFill`, `CurriculumFillError`) and the stored JSON value of catalog entries (`StoredJSONValue`); R03-G04-03: the curriculum text helpers (`CurriculumText`); R03-G05-03: the level id, range check, resource read and curriculum variety plan (`CurriculumText.levelID`, `isWithin`, `resourceData`, `LevelVarietyPlanner.planCurriculum`) and the front Fisher–Yates pass (`SeededRandom.partialShuffle`); R03-G06-01: the canonical stored form of a `Codable` value (`CanonicalJSON`: sorted keys, no whitespace, one LF, and the state fingerprint) and the undo and redo snapshot lists (`SnapshotHistory`); R03-G06-02: the shared replay loop (`PuzzleReplay`: the `FingerprintChain` digest of a play over actions, and the state `PuzzleRules` reach by moves); R03-G06-03: the stored-catalog envelope of the curricula (`CurriculumDocument`, `CurriculumDocumentError`), the manifest check (`CurriculumManifestCheck`, `CurriculumManifestFailure`), the mapped band fill (`CurriculumFillFailure`); R03-G06-07: the hint dispatch of the level puzzles (`GuideHintRoute` with `GuideSolveOutcome` and `GuidePlayEnd`: ladder level, ended play, one solve, cost against the moves left, the witness level) and the idea-card notes loader `LevelProgress.cardNotes(catalogNotes:)`, lifted from the five round-three feedback and tutorial layers, which adopt them with every hint, card and digest unchanged, and used by Gradient Locksmith; R03-G06-08: the load-once bundled catalog (`BundledCatalogCache`: one load, its typed failure kept for every later read, and the first-match level lookup), lifted from the five round-three catalog caches, which adopt it with every save byte and digest unchanged, and used by Gradient Locksmith's save; and, from its convergence, the restore verdict's shared rules (`PlayRestoreCheck.countersInRange(movesSpent:budget:lastTick:)` and `PlayRestoreCheck.status(_:playing:committed:)`), adopted by six round-three restore checks with every suite unchanged; R03-G07-02: the cheapest-solution keeper (`CheapestSolution`) and the contrast search (`PuzzleContrast`) the round-three solvers wrote by hand, used by Bessel Fountain; R03-G07-03: the authored-then-generated band assembly (`CurriculumBandAssembly`, `CurriculumBandAssembled`) the curriculum compilers copied, adopted by five round-three compilers with every stored curriculum unchanged and used by Bessel Fountain; R03-G08-03: the acceptance verdict after a curriculum solve (`CurriculumAcceptance`, `CurriculumSolveSummary`, `CurriculumSolveKind`), adopted by five round-three compilers and used by Phase Prism; R03-G09-03: the start draw over domain-index vectors and the competitor pick (`CurriculumDraw`), adopted by Phase Prism and used by Polar Waveglass; R03-G11-02: the cheapest dial search (`CheapestDialSearch.run`, `CheapestDialOutcome`: the product search with every solution kept by `CheapestSolution` over `RingTurns.costRows(from:sizes:wraps:)` and the step list of the best vector), lifted from the search-and-keep body seven round-three solvers wrote by hand, adopted by Standing Wave Garden with its suite unchanged and used by Sinewave Sculptor, and, from R03-G21-02, its unit-cost overload (any change costs 1; one step per changed entry), used by Phase Garden; R03-G11-03: the idea gate and twin search (`CurriculumIdeas.isTaught`, `CurriculumIdeas.firstTwin`), adopted by Standing Wave Garden and used by Sinewave Sculptor; R03-G12-02: the breadth-first fewest-moves search (`PuzzleShortestPath.search`, `ShortestPathOutcome`, `ShortestPathError`: the start tested first, the goal tested on discovery, the first shortest list in move order, a budget of discovered states), used by Neon Mosaic Route; R03-G12-03: the seeded walk over any puzzle (`PuzzleWalk.walk`), used by Neon Mosaic Route; R03-G20-02: the per-call block judgement memo (`BlockJudgementMemo`: one judgement kept per block depth, the judge passed on every call, degrading to a fresh judgement rather than trapping) and the binary block search (`BinaryBlockSearch.run`, `BinaryBlockOutcome`, `BlockToggle`: the cheapest dial search over blocks of on/off slots and the toggle list of the best vector), lifted from Pendulum Timeglass and used by Time-Lock Labyrinth |
| VisualCoreScenes | input mapping, pointer tracking and velocity, seeded synthetic gesture scripts, mesh generators, export geometry, streaming piece windows (SegmentWindow), fixed-size slot pools (SlotPool) and per-quality-level streaming budgets (StreamingBudget, StreamingLevel); feature 062 (A08-P02): `Primitive.polyline` (a bounded multi-point line of up to 8,192 finite points with a width); R03-G06-09: `ScenePointerScript.twist(direction:)` scripts a twist against the ring's sense; R03-G08-06: `TwistControlSession.reframe(framer:viewport:)`, `resetView()` returning whether the view moved, history-command titles (`SceneHistoryCommandMap.title(of:)`, `command(for:)`), `VertexCode.bounds(of:codes:scale:)` and the test geometry `SceneTestGeometry` |
| VisualCoreShaderSource | shader library, includes, line maps, diagnostics parsing; R03-G08-06: `LitShading.saturatedIfWhite(_:role:)` with its GLSL twin `vc_saturatedIfWhite` (`vc/saturate.glsl` in VisualCoreRendering); R03-G16-05: `LitShading.lamp(colour:albedo:base:specular:core:)` (the lit term plus an emissive core) with its twin `vc_litLamp` (`vc/lamp.glsl`), used by Color Vaults and adopted by Polar Waveglass's CPU twin |
| VisualCoreEffectsGraph | effect DAG model, validation, quotas, flash-limiter model |
| VisualCoreDiagnostics | render lifecycle state machine, frame statistics, reports, relative render-cost estimates (RenderCostEstimate); `TessellationChoice` — segments from a quality tier's share, monotonic, optionally fitted to a mesh budget (feature 044, A05-P05) |
| VisualCoreAudioDSP | feature 047 (A06-P01): `SampleRingBuffer` (single-producer/single-consumer, atomic positions, never blocks or allocates while writing, drops the oldest on overflow), `DemoSignal` (seeded pentatonic melody, 440 Hz and 1 kHz tones, silence), `SpectrumAnalyzer` (Hann-windowed vDSP FFT, 256–4,096 points, magnitudes in dBFS, peak bin); feature 048 (A06-P02): `LevelMeter` (RMS, peak, dBFS with a −120 floor), `BandLayout` (log bands over the bins), `SpectrumWorkspace` + `powerSpectrum` (allocation-free), `FeatureSmoother` (attack/release in seconds), `OnsetDetector` (adaptive spectral-flux threshold), `AudioFeatures` and `FeatureExtractor` (one window per update, buffers allocated once); feature 049 (A06-P03): `AudioFeatureKind` (level, peak, beat, four frequency regions, normalised 0…1), `AudioMapping` (feature, gain, attack, release, clamp; versioned and validated) and `AudioMapper` (maps features into a parameter range); feature 051 (A06-P05): `AnalysisQuality` (window size and band count per quality level 0…2); feature 061 (A08-P01): `TestSignal` (deterministic sine, naive square and logarithmic sweep, optional second channel with frequency ratio and phase), `StereoSampleBuffer` (interleaved two-channel single-writer buffer with reads by absolute frame that refuse overwritten or unwritten ranges), `ScopeTrigger` with `TriggerSettings` (level, rising/falling slope, hysteresis, auto/normal) and `TimebaseWindow` (time per division × 10 divisions → samples, capped at 4,096); feature 062 (A08-P02): `MinMaxDecimator` with `ColumnRange` (per-column minimum and maximum of a window, at most 8,192 columns, identity when the window fits, non-finite samples skipped); feature 077 (A10-P03): `SoundEffect` (sine/triangle/square, exponential 40–4,000 Hz sweep, 0.02–1 s, linear attack and release ≥ 2 ms, deterministic noise, gain ≤ 0.9) and `SoundEffectSynth.render` (deterministic, finite, clamped to the gain, silent first and last sample; invalid effects give no samples); feature 155 (A21-P04): `AmbientLoopRecipe` with `AmbientLoopPartial` (4–16 whole seconds at 48 kHz, 1–6 sine partials of whole cycles per loop and amplitude 0…1, a slow swell of whole cycles per loop, gain ≤ 0.3, `gentle` default) and `AmbientLoopSynth.render` (deterministic, finite, normalised to the gain, seamless at the wrap; invalid recipes give no samples) |
| VisualCorePersistence | `DocumentStore` (versioned envelopes, atomic writes, migrations, per-file problem reports), A01-P03; app-owned temporary folders (TemporaryFolder); named, favoritable document libraries (NamedLibrary), A03-P03; R03-G02-08: `StrictJSON` (size check before parsing, strict integer and boolean readers, exact-key objects, canonical sorted-key bytes) |
| VisualCoreParameters | parameter schemas (units, ranges, linear/log sliders), resolution, palettes (sRGB, linear-light sampling), presets, stable `ParameterHash`; R03-G03-07: the hue-glyph clue (`HueGlyphClue`: a 12-step hue as a shape and a pattern, its surface coverage on a world-space cell, CPU twin of `vc/hueclue.glsl`); R03-G07-07: the surface clue mark (`SurfaceClueMark`: a clue shape, a pattern and the spoken name, adopted by Harmonic Helix, Ripple Clockwork, Harmonic Archipelago and Bessel Fountain) and the spoken pattern word (`CluePattern.spokenName`); R03-G08-07: the spoken shape word (`ClueShape.spokenName`) and `SurfaceClueMark(shape:pattern:)`, which names a mark from its shape and pattern (adopted by Bessel Fountain, Harmonic Archipelago and Phase Prism) |
| VisualCoreExperience | experience identity (`ExperienceID`, `ExperienceCode`), descriptors, tiers and categories, the validated runtime catalog (`CatalogManifest`: bounded loading with typed errors, launch allocation, search, registry check), UA-F01; the pure part of the experience contract (`ExperienceCore`, `ExperienceEngine`, `ExperienceLifecycle`, `StateDigest`, `ExperienceSnapshot`, `ExperienceDiagnostics`, `ExperienceConformance`), UA-F02; controls carry at most `ExperienceControl.maxValues` = 24 values per action (8 until feature 043, A05-P04, raised so one action can restore a saved document); feature 131 (A18-P01): the wall-clock source (`ClockSource`, `SystemClock` — `Date()` with no offset, `FixedClock` for tests and replays with `set` and `advance(by:)`) and `TimeChangeMonitor` (maps notification names to `TimeChangeKind` — foreground, significantTime, timeZone, locale, calendarDay — over an injected `NotificationCenter`, one handler call per notification; `foundationNames` holds the time-zone, locale and calendar-day names); R03-G02-07: guide comfort (`GuideSettings`, `GuideSystemFlags`, `GuideComfort` resolving the shell choice and system flags, `GuideCameraTransition`, `GuideRefusalCue`, `GuideCuePresentation`, `GuideCelebration` with a reduced curve that the flash limiter never clips; R03-G05-07: `GuideComfort.heldBeat(_:)`, the beat held at 0 under Reduce Motion, and `GuideComfort.clueNotice(_:fallbackActive:)`, the unlit-fallback clue note, lifted from Prism Symphony, Harmonic Archipelago and Color Alchemy Spires; and in VisualCoreSimulation the tutorial restore `TutorialContractProgress.restored(contract:events:step:)`, the instruction `TutorialContractProgress.instruction(in:levels:levelID:enabled:text:)` and the idea card `LevelProgress.ideaCard(levelID:notes:enabled:)`, lifted from the five round-three tutorials, and the two guide sentences `GuideSentences.outOfMoves`, `GuideSentences.nothingToAcknowledge` and the two hint sentences `notEnoughMoves` and `noAnswerInTime`, which `SteppedControls`, all five round-three feedback tables and Harmonic Helix's presenter read, and the fallback marks notice `GuideSentences.marksNeedRenderer(_:)` with its condition `GuideSentences.clueNotice(_:cluesOn:fallbackActive:)`, which `GuideComfort.clueNotice` and three round-three clue mappings read); R03-G02-08: the puzzle save form (`PuzzleCodePrefix`, `PuzzleSaveRefusal` with eight cases coded `<prefix>.save.<case>`, `PuzzleRuleCode`, the guide settings' JSON form `GuideSettings.jsonObject` and `decode(jsonObject:)`); R03-G03-08: the shared save parts of puzzle games (`PuzzleSaveParts`: the size-checked top object with exact keys, the kept list and its entries, strict and reconciling screening, the integer, action-text and settings readers, and `DigestBuilder.addKept`); R03-G02-09: the shared regression failure `RegressionFailure` ("level <id> <part>", ordered) and the golden frame set `GoldenFrame` / `GoldenFrameSet` (band levels × tiers, then the hero); R03-G03-09: the shared catalog checker `RegressionCheck` (the digest part, then each entry's failed parts once, sorted); R03-G02-10: the archived scenario plan `ArchivedScenarioPlan` (a round-three game's 80 acceptance rows and 50 fault cases: names, conditions, kinds, levels and byte-stable titles) and the generic scenario script `ScenarioScript<Core>` (validated sends, recorded digests, expectations and specs; debug and automation builds only); R03-G03-10: the archived scenario builder `ArchivedScenarioBuilder<Game>` over the protocol `ArchivedScenarioGame` (a round-three game's 141-scenario manifest — 9 standard, `full-playthrough`, `hero`, 80 acceptance rows, 50 fault cases — assembled from the game's values and moves, its nudge and injections read from the current script; nil instead of a broken expectation; debug and automation builds only), adopted by Harmonic Helix and Ripple Clockwork with both scenario manifests byte-identical; the solve celebration's clock `GuideCelebrationClock` (fingerprint and start of the solve, then `GuideCelebration.glowFactor`) and the clue button's title `GuideSettings.cluesTitle(_:)`, lifted from the three round-three presenters; R03-G04-08: the shared experience-core parts of puzzle games (`PuzzleCoreParts`: the whole-number limit and check, rule refusals, the solved and failed outcome codes, the tail controls — level, restart, undo, redo, hint, watch and the two guide settings — and the guide-setting writer) and three more save parts (`PuzzleSaveParts.progressObject`, `progressValue(_:codes:)`, `keptIsValid(_:progress:known:)`), adopted by Harmonic Helix, Ripple Clockwork and Prism Symphony with every save byte, digest and refusal code unchanged; and, from its convergence, the whole save and session of a level puzzle: `PuzzleSave<Game>` (schema 2: encode, strict and reconciling decode in a fixed refusal order, migration 1 → 2 and its chain `migrations`) over `PuzzleGame`, and `PuzzleSession<Game>` (level, play, progress, kept solutions, settings, aided flag, hint ladder, watching, trace; its aliases `Rule` and `Watching`; the apply prelude — declared controls, then whole numbers — the tail controls, the solve record and the digest) over `PuzzleSessionGame` with `PuzzleMoveResult` and `PuzzleEnd`, which Prism Symphony, Ripple Clockwork and Harmonic Archipelago conform to with every save byte, digest and refusal code unchanged (Harmonic Helix keeps its own: no aided flag); R03-G04-10: the presenter and scenario pieces the three earlier presenters repeated — `SchemaOneExample` (a game's schema-1 migration example from its encoded payload), the `ArchivedScenarioGame` defaults (`scenarios()`, `manifest(for:)`, `open`, `reach`, `watch`, `levelID(number:)` over the requirement `keptActionCount(_:level:)`) with `ScenarioScript.refuse`, `BackdropFrameProbes` (two backdrop corners of one colour class), `TierSnapshotCache` (one compile per key and tier, `keepOnly(tier:)`), the presenter parts of `PuzzleCoreParts` (outcome, probe, status, clue-index and refusal texts), `PuzzleInputSource`, `PuzzleHintKey`, `GuideComfort.init(settings:reduceMotion:reduceFlashing:system:)` and `PuzzleSummaryText.compose` — adopted by Harmonic Helix, Ripple Clockwork and Prism Symphony with every scenario manifest byte-identical, and used by Harmonic Archipelago's presenter; from its convergence, `PuzzleHintSearch<Key>` (the hint key, its text and the cancellable search off the main actor; a stale result is dropped and the previous text stays until the new one is found) and `GuideAcknowledgement.decide(cardShown:cardDismissed:tutorialStep:)` (dismiss the idea card, finish the tutorial, or nothing), adopted by all four round-three presenters; from its second convergence, `PuzzleSession.shown` (the level and state shown: the watched copy while watching, else the play), read by three round-three cores; R03-G05-08: the whole experience core of a level puzzle, `PuzzleExperienceCore` (a protocol over `PuzzleSession` whose defaults supply the controls — the game's own, then the shared tail — migrations, prepare, apply, reset, outcome, digest, snapshot, restore and every read-only view; a game declares only its session, constants, game controls, `playAction`, two catalog texts and its quality tier), with `ReasonCodedError` (VisualCoreSimulation: the catalog error's code read from an untyped throw), the kept-solution replay `KeptSolutions.verifies(_:levelID:fresh:apply:solvedMoves:)` and `reconcile(_:levels:verifies:)`, and the restore verdict `PlayRestoreCheck` with `PuzzleSaveRefusal.check(_:)`; Prism Symphony, Ripple Clockwork and Harmonic Archipelago adopt them with every save byte, digest, refusal code and control list unchanged, and Color Alchemy Spires is written on them; a control over whole-number ranges is `ExperienceControl(id:wholeRanges:)` (convergence, used by `PuzzleCoreParts` and the four games in place of their private copies); R03-G05-10: the `ArchivedScenarioGame` defaults over `PuzzleExperienceCore` (`keptActionCount`, `accessibilityPrelude`, the builder constants) with `ArchivedScenarioMoving`, `ArchivedScenarioMoves` and `ScenarioScript.refuseShared(_:)` over `SharedRefusalRows`, the presenter defaults `levelNumber`, `levelID`, `isSolved` and `QualityTierReading`, `GuideTutorialSteps.advance`, and `CueLog<Cue>(limit:)` with `append(_:)`, adopted by the four earlier round-three games with every scenario manifest byte-identical and used by Color Alchemy Spires; R03-G06-10: `PuzzleTutorialText` (the three tutorial texts every tutorial enum gives) with `GuideTutorialState<Tutorial>` (follow, instruction, card, `acknowledge(...) -> GuideAcknowledgement`, advance), `PuzzleCoreParts.index(_:limit:)`, `refusedCopy` and `presenterRefusal`, the scenario witness scripts `ScenarioScript.playWitness`, `sendAlternating`, `spendAndFail` and `failByPatterns`, and `SchemaOneExampling` (the schema-1 example, its restored digest and migration example from an id, a seed and a payload), adopted by the five earlier round-three games with every scenario manifest byte-identical and used by Gradient Locksmith; R03-G07-08: the per-game save limit `PuzzleGame.maxSaveBytes` (65,536 unless a game declares more; `PuzzleSave.maxBytes` returns it), declared as 131,072 by Bessel Fountain, whose largest honest save of kept solutions passes the shared 65,536, with every earlier game's save suite unchanged; R03-G07-10: the first-pair scenario scripts `ScenarioScript.failOnFirstUnsolvedPair`, `sweepFirstPair` and `orderedIfLegal` (a pair failure and sweep built from the open level's first unsolved pair, a step order kept only when every prefix is legal), adopted by Gradient Locksmith and Color Alchemy Spires with every scenario manifest unchanged; R03-G08-08: the move result of a play's `Result`, `PuzzleMoveResult.init(_:_:reason:solved:)` (a failure is `rejected` with its reason, a carried-out action whose `traceKind` is `commit` is `committed(solved:)`, any other is `moved`), lifted from the identical `perform(_:on:)` of six games and adopted by Bessel Fountain, Gradient Locksmith, Color Alchemy Spires, Prism Symphony, Ripple Clockwork and Harmonic Archipelago with every save and core suite unchanged, and in VisualCoreSimulation `TraceableAction.commitEntersHistory` (L2: true by default; a game whose commit records nothing in its play's history, Phase Prism, declares false and `ActionTrace` then does not trace its commits); R03-G08-10: `ScenarioScript.stablySorted(_:by:)` (a stable sort of moves by an integer key, never dropping or duplicating one) and `firstUnsolvedPair(_:...)` (the first (move, back) pair of the open level that leaves it unsolved, or nil), which `failOnFirstUnsolvedPair` now calls, adopted by Gradient Locksmith and Bessel Fountain with every scenario manifest unchanged and used by Phase Prism's open-ended failure analog; R03-G09-07: in VisualCoreSimulation `GuideSentences.counted(_:_:plural:)` (a count and its noun, "1 step" or "3 steps"), lifted from the step counts of seven round-three hint sentences and adopted by Ripple Clockwork, Prism Symphony, Harmonic Archipelago, Color Alchemy Spires, Gradient Locksmith, Bessel Fountain and Phase Prism with every sentence unchanged, and used by Polar Waveglass; R03-G09-10: `ScenarioScript.failOpenOnFirstUnsolvedPair` (the open-ended failure analog: the first unsolved move pair alternated over the remaining budget, a commit that leaves the play open, then the move refused with the game's budget code; never `level-failed`), lifted from Phase Prism's `fail()` with its scenario manifest byte-identical and used by Polar Waveglass |
| VisualCoreTestSupport | test-only (rule R5): `ImageComparison`, `ImageDifference`, `ImageStatistics` for pixel tests; the sample experience `SampleExperienceCore` with its fault markers and `SampleExperience` (UA-F02); fake clock and fixtures still planned (ADR-0006); R03-G02-08: `SourcePrivacyAudit` (forbidden imports and tokens in game sources, comments stripped; test-only so the denylist never ships); R03-G02-09: `GoldenManifest` (schema 1 manifest of frame digests: parse, problems, mismatches, canonical text), `ShaderSourcePins`, `SessionCheckpoint` / `SessionTranscript` (decode, canonical encoding, differences) and `FootprintCycles` (memory drift bound); R03-G03-09: `RegressionFixtures` (fixture load and write, the write switches, byte flips; failures `RegressionFixtureError`), `ParityGrid` (worst error per cell) and `FootprintCycles.run` (the memory cycle loop); R03-G04-09: `CoreDriver` (an `ExperienceCore` with its tick: `act`, `must`, digest, watch to end; failures `CoreDriverError`) and `WatchRun`, `RegressionExpect` with `RegressionBand` (expected failures, band runs with their probe, flipped digests), `TierChecks` (tier clamp and presentation-only tiers), the shared test bodies `GoldenManifest.namingProblems` / `checkOrWrite` / `alterationProblems`, `ShaderSourcePins.check`, `FootprintCycles.recordRun`, `SessionTranscript.checkOrWrite`, `SessionCheckpoint.probe`, and `ParityGrid.normal` / `toViewer`; R03-G05-09: `GoldenFrameSuite` (key tiers, wanted frames, pins or issue, committed pins, shader sources), `ParityGrid.inspect`, `PuzzleSaveAlteration` (refusal, flipped bytes inside the first key, altering the last kept solution) with `CoreDriver.witnessRun` and `WitnessMove`, `RegressionCurriculum` with `RegressionExpect.pair` / `parts` / `digestFailure` / `digestAlterationProblems`, `FootprintCycles.isolatedKey`, and `PuzzleSessionScript.staleAndLocked` / `saveRestoreWatch` with `PuzzleSessionHosting` and `PuzzleSessionTail`, lifted from the four round-three games; R03-G05-10: `ArchivedScenarioChecks<Game>` (count, names, titles, seeds, declared controls, replay twice, size, regeneration, schema example), which every round-three ScenarioTests file reads; R03-G06-09: `FootprintCycles.recordMessages` (the memory frame of every round-three MemoryTests file: footprint read, `PROBE memory`, early stop or summary), adopted by the five earlier games; R03-G07-10: `ArchivedScenarioChecks.declaredProbes`, `declaredSolvedCode` and `isDarkBackdropPair` (the probe and solved-code contract of a scenario file), adopted by Gradient Locksmith and Bessel Fountain; R03-G08-09: `ParityGrid.pair` / `everyPair` / `pairs` / `tierCases` (the class × tier pair bookkeeping of the look parity tests) and `GoldenFrameSuite.shaderSources(vertices:fragments:expand:)` / `programs(count:name:)` (several vertex stages and the fragment programs in one call), adopted by Color Alchemy Spires, Gradient Locksmith, Bessel Fountain and Phase Prism; R03-G09-09: `PuzzleSessionTestHosting.moves(fromOutput:)` (the moves of the recorded outputs from one index on) and `GoldenFrameSuite.drawingProblems(label:frame:state:)` with `GoldenDrawingState` (the shared golden drawing-state checks); R03-G08-10: `ArchivedScenarioChecks.compatibilityRows` (the iOS compatibility rows each reach the solved code through move controls with the commit last) and `rejectionCarries` (the rejection scenario carries every required refusal code and accepts no action), adopted by Gradient Locksmith and Bessel Fountain with every issue text unchanged and used by Phase Prism; R03-G09-10: `ArchivedScenarioChecks.openFailureRows` (the open Failure rows: no outcome, an accepted commit, a last dial move refused with the budget code after the commit) and `injectionResults` (each injecting fault case's last actions have their shapes and refusal codes, judged by the game), adopted by Phase Prism with every test name and issue text unchanged and used by Polar Waveglass; R03-G16-09: `PuzzleSessionScript.staleProblems` (what a refused stale action must leave behind) and `PuzzleMemoryCore.open` (the prepared core of one memory cycle), both used by Polar Waveglass and Color Vaults |

Imports allowed (R2): Foundation-level system modules (`Foundation`, `Dispatch`, `os`, `simd`,
`Accelerate`, `Synchronization`) and other modules of this package.

```bash
swift test --package-path Packages/VisualCore
python3 scripts/check_dependencies.py
```

Version 1.0.0-rc.1 (semantic versioning; release candidate from the F09 stabilization gate — see [release notes](../../docs/release/release-notes-1.0.0-rc.1.md)).

## Input, animation, scenes and particles (feature 006, gate F05)

Contract: [`specs/006-input-animation-scenes/contracts/interaction-api.md`](../../specs/006-input-animation-scenes/contracts/interaction-api.md).

**Coordinate spaces** (`VisualCoreScenes.ViewMetrics`, `VisualCoreMath.Camera2D`):

| Space | Origin | Axes | Units |
|---|---|---|---|
| view points | top-left | x right, y down | UIKit points |
| pixels | top-left | x right, y down | points × `scale` |
| NDC | center | x right, y up | −1…1 |
| camera | view center | x right, y up | points |
| world | `Camera2D.center` | x right, y up | points at zoom 1 (`zoom` 0.1…100) |

Conversions round-trip within 0.001 pt (SC-F501) and return nil for a zero-size view.
`worldToNDC(camera:)` is the matrix renderers use.

**Gestures** (`PointerTracker` + recognizers; feed the tracker first, then each recognizer; call `tick(now:)`
for time-based transitions). Defaults: tap ≤ 10 pt and ≤ 0.3 s; double-tap second tap within 0.3 s and 30 pt;
long-press ≥ 0.5 s within 10 pt; drag after 10 pt. Pinch and rotate run together; a second finger cancels an
active drag and fails a pending tap. At most 10 pointers; more are ignored and counted.

**Touches as forces** (`PointerVelocityTracker`, feature 020): turns pointer events into samples at most `spacing`
points apart along each finger's path, each with a smoothed velocity in points per second.
- **Smoothing**: an exponential average with α = `smoothing`. The first move uses the raw velocity, and intervals
  under 1 ms keep the previous velocity.
- **Phases**: `began` gives one still sample, `ended` a final sample, and `cancelled` nothing.
- **Limits**: at most 10 pointers and `maxSamplesPerUpdate` samples per update (the newest location is always
  included). Non-finite events are rejected. Every limit is counted.
- **Uses**: fluid splats, physics pushes and brush strokes get a continuous trail with bounded work.

**Timing and determinism** (`VisualCoreSimulation`): `FixedStepClock` (1/120 s, ≤ 8 steps per frame, excess
time dropped and counted, 1e-9 s boundary tolerance, invalid deltas = 0). `SeededRandom` is xoshiro256** seeded
through SplitMix64; integer sequences are identical on every platform. Simulations driven by the clock and the
generator are bit-identical per platform and independent of the display rate (proven at 60 and 120 Hz); float
identity across CPU architectures is not promised.

**Frame pacing** (`VisualCoreDiagnostics`): `FramePacing(thermal:lowPower:requestedMaxFPS:)` gives the display-link
cap and render scale; `FramePacing.Range` is its minimum, maximum and preferred frame rate (`CAFrameRateRange` on
iOS). `FramePacing.Thermal` (`nominal`, `fair`, `serious`, `critical`) mirrors
`ProcessInfo.ThermalState`, so the module stays platform-neutral. Low Power Mode or a serious or critical thermal
state caps the rate at 30 fps (never below 30), and a critical state also scales rendering to 0.75. Simulations
receive frame deltas clamped to `FramePacing.maximumDelta` (0.1 s).

**Quality tiers** (`QualityPolicy`, feature 021): an app defines an ordered list of tiers (0 is the best) and what
each one means, for example solver iterations, particle counts or effect passes. `decide(thermal:lowPower:now:)` picks
the tier:
- **Stepping down**: one tier down on a serious or critical thermal state, or when Low Power Mode is on and the tier
  is better than `lowPowerCeiling`.
- **Stepping up**: one tier up after `calmPeriod` seconds (default 10) of a nominal or fair state without Low Power.
- **Limits**: at most one change per `decisionInterval` (default 2 s), never below the last tier.

**Particle budget and device conditions** (feature 034, gap G-PQUALITY): `ParticleBudget` turns a tier into a count
cap, `limit(requested:tier:) = min(requested, max(minimum, ⌊requested × share⌋))` (`.standard`: shares 1, 0.6, 0.35,
0.2, minimum 100). `DeviceConditions.current()` reads the thermal state and Low Power Mode from `ProcessInfo` for
`QualityPolicy.decide`. `ParticleSystem.liveLimit` applies the cap: emission stops at it, nobody is removed.

Time is passed in, so decisions are deterministic and host-testable. `reset()` returns to the best tier.

**Bounded steering** (`VisualCoreSimulation`, feature 069): `NeighbourSearch.neighbours(of:in:radius:limit:)` returns at
most `limit` indices of `SteeringAgent`s within `radius`, nearest first with ties broken by index, never the agent itself
(a linear scan, meant for a few dozen agents). `Steering.force(for:agents:neighbours:parameters:bounds:)` adds weighted
separation (all neighbours inside `separationRadius`; coincident agents part along ±x by index), alignment and cohesion
(only neighbours of the same `group`) and an inward boundary push inside `boundaryMargin` of valid `SteeringBounds`;
each term and the sum are capped to `maxForce`, and non-finite input gives zero force. Deterministic, no randomness;
host tests `SteeringForceTests` and `NeighbourSearchTests`.

**2D collision** (`VisualCoreSimulation`, feature 075): `CollisionCircle` and `CollisionCapsule` (a segment with a
radius) are plain values; `Collision2D.overlaps` answers circle–circle and circle–capsule overlap with touching counting
(tolerance 1e-9), `Collision2D.closestPoint(on:to:)` gives the nearest point of a capsule's segment, and
`Collision2D.sweep(_:moving:_:moving:)` returns the earliest fraction 0…1 of one step at which two linearly moving
circles first touch (0 when already touching, nil for no contact), so a fast object cannot pass through another
between steps. Non-finite input or a negative radius gives no hit. Pure and deterministic; host tests
`Collision2DTests`.

**2D rigid-body contacts and impulse solver** (`VisualCoreSimulation`, feature 082): `Shape2D` is a circle (radius)
or a box (half-extents) with its `area` and `inertia(mass:)`; `Pose2D` places it (position, angle) and maps points
with `toWorld` and `toLocal`. `Contacts2D.collide(_:_:_:_:)` returns a `ContactManifold2D` for circle–circle,
circle–box and box–box — a unit normal from the first shape to the second, a depth ≥ 0 and one or two world points
(boxes by the separating-axis test with reference-face clipping) — with touching counting (tolerance 1e-9) and nil
for separated shapes, non-finite poses or non-positive sizes. `ImpulseSolver2D.solve(_:contacts:settings:)` resolves
`Contact2D`s between `RigidBodyState2D`s (inverse mass and inertia, restitution, friction) by sequential impulses:
a fixed number of velocity iterations (default 10) with restitution max(eA, eB) above a 0.5 m/s closing speed and
Coulomb friction √(μA·μB), then a positional correction of 80 % of the depth beyond a 0.005 slop. Inverse mass 0 is
static and never changes; nothing non-finite is written. Pure and deterministic; host tests `Contacts2DTests` and
`ImpulseSolver2DTests`.

**Springs, broad phase and warm starting** (`VisualCoreSimulation`, feature 083): a `Spring2D` joins two
`SpringAnchor2D`s (a body index with a body-local point, or a fixed world point) with a rest length, stiffness and
damping ratio; `Springs2D.apply(_:springs:dt:)` applies its force as impulses at the anchors, with stiffness clamped to
`stableStiffness` (0.1·m/dt²) and damping to `stableDamping` (m/dt) for the ends' effective mass, so a spring can never
make the step unstable; a zero-length or static–static spring does nothing. `Shape2D.bounds(at:)` gives an `AABB2D`, and
`BroadPhase2D.pairs(_:)` sweeps and prunes along x to return exactly the overlapping pairs (inclusive within 1e-9) as
sorted `BroadPhasePair2D`s, the same as testing every pair. `Contact2D` can carry the previous tick's normal and tangent
impulses; `ImpulseSolver2D.solve(_:contacts: inout ...)` starts from them (warm starting) and writes the new ones back,
which keeps resting stacks standing; with nothing stored it gives exactly the earlier results. Host tests
`Springs2DTests`, `BroadPhase2DTests` and `ImpulseSolver2DTests`.

**Seeded noise and height-field terrain** (`VisualCoreScenes`, feature 089): `GradientNoise2D(seed:)` gives 2D
gradient noise in −1…1 (lattice corners hashed with the SplitMix64 finalizer, eight gradient directions, quintic fade;
only +, −, × and floor, so values are bit-identical on every device; non-finite input gives 0). `FractalNoise2D` sums
1…8 octaves (lacunarity 1…4, gain 0…1, frequency > 0; invalid settings give nil) normalised to −1…1. `HeightField`
samples a height function on a grid of 1…512 columns and rows at a cell size from an origin in the x–z plane (y up),
keeping one ring beyond the grid so its normals come from the field itself: two pieces that share an edge from one
function get bit-identical edge heights and normals (for cell sizes exact in binary). It offers grid heights, a
bilinear sampler clamped to the grid, normals, and `mesh(budget:)` (one vertex per grid point, two counter-clockwise
triangles per cell seen from +y, checked against the `MeshBudget` before building; non-finite input is refused with
`MeshError.invalidInput`). Used by Tiny Worlds (A12) for its preset terrains.

**Anchored-label layout** (`VisualCoreMath`, feature 127, A17-P04): `AnchoredLabelLayout.place(_:camera:aspect:canvas:budget:)`
places text-label boxes (`Candidate`: id, model-space anchor, size in points, priority) on a canvas overlay (points,
origin top-left, y down) and returns `Placement`s (id, projected anchor, box). Candidates are taken by priority, then
id; an anchor behind the camera or outside clip depth is culled (`canvasPoint(of:camera:aspect:canvas:)` gives nil);
the box sits `offset` = 6 points right of and above the projected anchor (minX = x + 6, maxY = y − 6); a box not wholly
inside the canvas, or overlapping an already placed box by a positive area (`overlaps`; touching edges do not
overlap), is skipped; at most `budget` boxes are placed, and non-finite anchors or sizes are skipped. Deterministic and
independent of input order. The generic form of the Solar System Explorer (A14) and Molecular Explorer (A15) label
layouts; used by Interactive Anatomy (A17).

**Grid points, standing modes and polyline courses** (`VisualCoreMath`, R03-G04-01, 2026-12-04):
- `GridPoint(x:y:z:)` is a point in integer grid units (keys x, y, z). `vector` is exact for coordinates up to 2⁵³,
  and `roundedQuotient(_:_:)` divides with rounding half away from zero (divisor > 0). It moved here from Harmonic
  Helix and Ripple Clockwork, whose encodings and pins are unchanged.
- `StandingMode(mode:amplitude:phase:)` covers mode 1 … 8, an even amplitude of 2 … 32,768 grid units and a phase of
  0 … 65,535; it is nil outside those ranges. `terms(tick:drift:)` writes A · sin(πnk/M) · cos(θ + n·Ω·t) as two
  `Harmonic` terms of amplitude A/2. `HarmonicKernel.sum` evaluates them at `kernelTick(sample:segments:)` = k ·
  32,768 / M, for M of 8, 16 or 32.
- `PolylineCourse` judges a polyline of grid points:
  - `entry` and `entries` find the first segment certainly inside each `CourseSphere`; an uncertain segment never
    counts. Entries are in order only when every sphere is entered on strictly increasing segments.
  - `firstContact` finds the first segment, then `CourseCapsule`, that is inside or uncertain.
  - `firstClose` finds the first segment pair of two polylines closer than a clearance, with exempt end segments; it
    is nil at clearance 0.
  - Harmonic Helix's ring and volume rules moved here, and Harmonic Archipelago (R03-G04) uses them.
- All three are deterministic, use integer and exact `Double` arithmetic only, and cost O(segments × shapes).

**Drive trees** (`VisualCoreMath`, R03-G06-01, 2026-12-05):
- `DriveTree(parents:signs:)` is nil unless every parent is nil or a smaller index, every sign is ±1, every root's
  sign is +1 and there are at most 64 nodes (`maxNodes`).
- `root(of:)`, `depth(of:)` and `sign(of:)` (the product of the link signs up to the root) walk a node's chain and
  require a node inside the tree; `followers(of:)` lists every node whose chain passes through it, ascending.
- `turned(_:node:by:moduli:)` moves the node by t and each follower f by sign(f) · sign(node) · t, each reduced modulo
  its own ring size, overflow-free for any `Int`.
- Moonlit Mechanism's gear train (R02-G14) forwards its distance, direction and turn to it; Gradient Locksmith
  (R03-G06) couples its geared wheels with it.

**Cell grids** (`VisualCoreMath`, R03-G05-01, 2026-12-04):
- `CellGrid(rows:columns:)` is nil unless both are at least 1 and their product is at most 65,536. Cells are
  row-major (cell = row · columns + column) with row 0 at the north edge.
- `index(row:column:)`, `row(of:)`, `column(of:)` and `contains(_:)` convert and check cells; out-of-range input gives
  nil or an empty list (`row(of:)` and `column(of:)` require a cell inside the grid).
- `neighbours(of:)` gives the in-grid 4-neighbours in the order east, south, west, north; `rowCells(_:)` runs west to
  east and `columnCells(_:)` north to south.
- `pairs` lists every orthogonal neighbour pair as a `CellPair` (first < second), row-major, each cell's east pair
  before its south pair.
- Colorfall Canyons (R02-G05) forwards both of its neighbour rules here with every pin unchanged; Color Alchemy
  Spires (R03-G05) traces its beams and checks its exclusion on it. Deterministic, integer only, O(cells) at most.

**Bounded stacks** (`VisualCoreMath`, R03-G05-02, 2026-12-04):
- `BoundedStacks.count(alphabet:maxHeight:)` is the number of stacks of 0 … H symbols over an alphabet of k,
  1 + k + … + k^H, and nil when it would pass 2⁶².
- `stack(at:alphabet:maxHeight:)` and `rank(of:alphabet:maxHeight:)` convert between a rank and a stack (bottom
  first) in one order: the empty stack first, then shorter stacks before longer ones, each length in lexicographic
  order from the bottom symbol. Out-of-range input gives nil.
- `edit(from:to:)` gives the fewest pops and the pushes that turn one stack into another: pop down to the longest
  common bottom part, then push the rest; `distance(from:to:)` is their total.
- Color Alchemy Spires' solver (R03-G05) values each plinth by a rank and plans its witness moves with the edit.
  Deterministic, integer only, O(height) per call.

**Ring turns** (`VisualCoreMath`, R03-G04-02, 2026-12-04): `RingTurns.distance(from:to:count:)` is the circular
distance min(d, n − d) for d = (to − from) mod n, and `plan(from:to:count:)` gives the single turns the shorter way
round, (+1, d) when d ≤ n − d (an exact half and d = 0 turn +1) and (−1, n − d) otherwise. Both require n ≥ 1 and
cost O(1). Harmonic Helix, Ripple Clockwork (its dials) and Prism Symphony forward their ring arithmetic to it with
every pin unchanged, and Harmonic Archipelago's solver uses it. `wrapped(_:count:)` (the non-negative remainder) and
`stepped(_:direction:count:)` (one ±1 turn that wraps) were added for R03-G08-01, 2026-12-06; Phase Prism's phase
dials and harmonic lists step through them, and its `dialSteps` sums `distance` over the dials.
`holds(moves:sizes:distances:)` (R03-G09-08 L1, 2026-12-22) decides whether independent rings, each at its ring
distance from the start, are reached by a walk of exactly `moves` ±1 turns (no ring: only 0; else moves ≥ Σ distances
and an even excess, or an odd one through a ring of odd size c with excess ≥ c − 2·distance); Phase Prism's and Polar
Waveglass's restore checks use it, and `RingTurnsHoldsTests` proves it against a breadth-first walk enumeration.
The list forms `costRows(from:sizes:)` (row v holds `distance` from start v to every index of ring v) and
`steps(from:to:sizes:)` (ring by ring, `plan`'s delta repeated its count) were lifted for R03-G09-02, 2026-12-11, from
the copies in three earlier solvers; both return nil, never trap, on unequal lengths, a size below 1 or an index
outside its ring, and cost O(Σ sizes) and O(Σ distances). Polar Waveglass's solver uses them. Their `wraps:`
overloads `costRows(from:sizes:wraps:)` and `steps(from:to:sizes:wraps:)` (R03-G10-02, 2026-12-24) mix rings and
lines: an entry with `wraps[v]` false is a dial that stops at its ends, costing |i − start| and stepping all +1 or all
−1, never past an end; with every entry wrapping they equal the ring forms (`RingTurnsLinesTests`). Standing Wave
Garden's solver uses them, its bed modes wrapping and its walls not.

**Quarter-turn optics** (`VisualCoreMath`, R03-G08-01, 2026-12-06): `QuarterTurnOptics.propagate(lanes:source:layers:)`
sends unit light from a source lane through layers of couplers, each joining lanes l and l + 1 at a phase p (mod 4).
A coupler applies twice the unitary ((1 + q)a + (1 − q)b, (1 − q)a + (1 + q)b) / 2 with q = iᵖ, and lanes outside a
coupler are doubled, so layer k holds Gaussian-integer amplitudes over 2^k and `OpticsReadout` gives exact
intensities as numerators over 4^k: full and dark are integer comparisons, with no tolerance. Phase 0 keeps the
light in its lane, phase 2 swaps lanes, phases 1 and 3 split it evenly, and two couplers on one pair compose by
adding phases. At most 64 lanes and 16 layers; invalid crystals give nil. Pure and deterministic; suite
`QuarterTurnOpticsTests`.

**Cyclic profile** (`VisualCoreMath`, R03-G09-01, 2026-12-11): `CyclicProfile.cosineTable(steps:scale:)` gives the
integer cosine table round-half-even(scale · cos) of `steps` equal angles, taken from `HarmonicKernel.sinCos` and
rounded on the Q30 product in integers, so it is bit-identical on every runtime (steps 1 … 65,536, scale 1 … 2²⁰;
nil outside). `crests(_:)` lists the strict cyclic local maxima of a closed profile (a flat top is not a crest),
`sweep(_:segment:)` the range a segment between neighbours sweeps (the last segment wraps to index 0) and
`meets(_:_:)` whether two closed ranges share a value. Polar Waveglass judges its rim with them. Suite
`CyclicProfileTests`.

**Interval modes** (`VisualCoreMath`, R03-G10-01, 2026-12-22): `IntervalModes.sineTable(halfTurnSteps:scale:)` is
the cosine table of `CyclicProfile` read a quarter turn later (2h entries of scale · sin(π k / h); h even, 2 …
32,768; nil outside). `phaseIndex(mode:position:length:halfTurnSteps:)` is h · m · x / L rounded half away from zero
through `GridPoint.roundedQuotient` (nil on bad ranges or overflow), and `sample(_:mode:position:length:)` reads the
table there, so a standing mode on an interval of any whole length is sampled exactly and identically on every
runtime; positions 0 and L are nodes. Standing Wave Garden lifts its seeds with them. Suite `IntervalModesTests`.

**Pairs between cell sets and dial steps** (`VisualCoreMath`, R03-G13-01, 2026-12-22):
`CellGrid.pairs(between:and:)` keeps the neighbour pairs of `pairs` with one cell in each of two sets, in `pairs` order
and as (smaller, larger); with the same set twice it gives the pairs inside one set, and cells outside the grid are
ignored. `DialTurn` is one step of an indexed dial (`control`, `direction` +1 or −1; `init?` and decoding refuse any
other direction). Spectrum Garden finds its panes and names its moves with them. Suites `CellGridPairsBetweenTests`
and `DialTurnTests`.

**Travel index** (`VisualCoreMath`, R03-G18-01, 2026-12-23):
`CyclicProfile.travelIndex(waveNumber:distance:offset:)` gives waveNumber · distance + offset, the table index a wave
reaches after travelling `distance` cells from a source with phase `offset`; nil when the product or the sum overflows
`Int`. It is not wrapped: `weightedSum` and `RingTurns.wrapped` reduce it. Wavefront Weaver reads its arrivals with it.
Suite `CyclicProfileTravelTests`.

**Shuttles and body contacts** (`VisualCoreMath`, R03-G19-01, 2026-12-23):
`ShuttleStep` is an integer body between −amplitude and +amplitude moving one step per `stepped()` and reversing exactly
at the ends, an exact triangle wave of period 4 × amplitude; `init?(amplitude:offset:direction:)` and decoding refuse
amplitude < 1, |offset| > amplitude, a direction other than ±1 and an outward direction at an end.
`BodyContact.first(previous:current:)` returns the first contact among bodies on integer positions, pairs in order
(0, 1), (0, 2), …, (1, 2), …, testing a shared position before a swap (two bodies that exchanged positions since
`previous`); nil when none. Pendulum Timeglass steps and judges its bobs with them. Suites `ShuttleStepTests` and
`BodyContactTests`.

**Lattice axes and steps** (`VisualCoreMath`, R03-G17-01, 2026-12-23):
`LatticeAxis` names the six axis directions +x, +y, +z, −x, −y, −z (raw values 0 … 5) with their unit `GridPoint`,
their `opposite` and a dial turn `turned(by:)` that wraps −z onto +x (through `RingTurns.stepped`).
`GridPoint.stepped(along:)` moves one cell along an axis, nil on overflow, and `GridPoint.isInside(size:)` tests
0 ≤ coordinate < side on all three axes (false whenever a side is ≤ 0). Photon Orchard traces its beams with them.
Suites `LatticeAxisTests` and `GridPointLatticeTests`.

**Hue arcs and tree walls** (`VisualCoreMath`, R03-G16-01, 2026-12-23):
`HueStep.isOnArc(from:width:)` tells whether a hue lies on the arc of `width` steps from `start` up the ring
((h − a) mod 12 < w; false for width ≤ 0, true for width ≥ 12). `DriveTree.adjacentPairs()` lists every parent–child
pair and every pair of nodes sharing a parent as (lower, higher), sorted; roots are never paired and signs do not
matter. Color Vaults darkens chambers behind subtractive filters and finds its walls with them. Suites
`HueStepArcTests` and `DriveTreeAdjacencyTests`.

**Weighted table sums and grid distance** (`VisualCoreMath`, R03-G15-01, 2026-12-23):
`CyclicProfile.weightedSum(table:weights:indices:)` gives Σ wᵢ · table[iᵢ mod n] at arbitrary indices (negative
allowed), nil on an empty table, lists of unequal length or an overflow; it is `harmonicSum`'s sample x when the
indices are fᵢ · x + oᵢ. `GridPoint.manhattanDistance(to:)` gives |Δx| + |Δy| + |Δz|, nil on overflow (the distance
`GridGraph` keeps internal). Interference Orchard sums its delayed waves at each spot with them. Suites
`CyclicProfileWeightedSumTests` and `GridPointDistanceTests`.

**Summed profiles and descent on a ring** (`VisualCoreMath`, R03-G14-01, 2026-12-22):
`CyclicProfile.harmonicSum(table:amplitudes:frequencies:offsets:)` gives Σ aᵢ · table[(fᵢ · x + oᵢ) mod n] at every
sample of a ring of n = `table.count` samples, nil on lists of unequal length or an overflow (the profile Polar
Waveglass and Sinewave Sculptor sum by hand). `CyclicProfile.descent(_:from:)` walks a marker to the strictly lower
neighbour, or the lower of two lower neighbours, and stops at rest when neither is lower or teetering when both are
equally lower (`CyclicDescent`: path, rest, teeters). Surface Sonata builds its membrane and rolls its beads with them.
Suites `CyclicProfileHarmonicSumTests` and `CyclicProfileDescentTests`.

**Tile arrangements and cell regions** (`VisualCoreMath`, R03-G12-01, 2026-12-22):
`TileArrangements.count(of:limit:)` is the number of distinct orderings of a list whose equal items are
interchangeable (the multinomial n! / Π kᵢ!), built as a product of binomials reduced by greatest common divisors and
compared with `limit` before every multiplication, so it returns nil above the limit and never overflows.
`CellGrid.isConnected(_:)` tells whether a set of cells is one region under the grid's 4-neighbourhood (false for an
empty set or a cell outside the grid). Neon Mosaic Route bounds its levels and checks their walls with them. Suites
`TileArrangementsTests` and `CellGridRegionTests`.

**Integer boxes and cyclic order** (`VisualCoreMath`, R03-G11-01, 2026-12-22): `GridBox2` is an inclusive
axis-aligned integer box (coordinates within ±2^30; `init?` refuses an inverted box) with `contains(x:y:)`,
`overlaps(xRange:yRange:)` and `meetsSegment(from:to:)`, the exact contact of a closed segment with the box: a
bounding-box test, then the sides of the four corners decided by comparing products (no tolerance, no overflow); a
degenerate segment is point containment. `CyclicOrder.match(count:targets:meets:)` matches ordered targets on a cycle
of samples by distinct samples from any start (greedy per start, at most count² calls) and returns the first full
start with its samples or the most targets any start meets (`CyclicOrderMatch`). Sinewave Sculptor judges its loop's
windows and voids with them. Suites `GridBox2Tests` and `CyclicOrderTests`.

**Drum modes** (`VisualCoreMath`, R03-G07-01, 2026-12-06): `DrumModes.shape(rings:mode:)` is the row
D_R(n, 0 … R) = round(1,024 · J₀(j₀,ₙ k / R)), rounded half away from zero, of a circular membrane fixed at its rim,
for R in `ringCounts` (8, 12, 16) and n in `modeRange` (1 … 5): 195 pinned integer literals, every row starting at
`scale` (1,024) and ending at 0, checked by the tests against a power series of J₀. `profile(rings:terms:)` sums
level · D_R(mode, k) over `DrumTerm(mode:level:)` values at every ring, `peak(rings:mode:ring:)` is |D_R(n, k)|, and
each returns nil for an unknown ring count, mode or ring. `zeros` holds j₀,₁ … j₀,₅ for a renderer's frequencies;
no Bessel, sine or cosine is evaluated at run time. Integer only, O(R · terms). Bessel Fountain (R03-G07) builds its
basin on it.

**Reachable digest** (`VisualCoreMath`, R03-G07-01 convergence, 2026-12-06): `ReachableDigest.sha256(from:limit:
line:successors:)` walks every board reachable from a start breadth-first, successors in the caller's order and each
new board once, and returns `StableHash.sha256Hex` of the concatenated lines, or nil as soon as more than `limit`
boards are reached. Gradient Locksmith, Color Alchemy Spires and Bessel Fountain compute their judgement digests with
it, every pinned digest unchanged. O(boards · (successors + line)).

**Ray intersection** (`VisualCoreMath`, feature 090): `Ray3(origin:direction:)` (nil for non-finite values or a zero
direction; the direction is normalised) intersects an axis-aligned box (slab method), a sphere and a triangle
(two-sided Möller–Trumbore) and returns the nearest `RayHit3` at distance ≥ 0 with a unit normal facing against the
ray; a start inside a box or sphere hits at distance 0 with the normal −direction, a tangent ray hits once, and a ray
parallel to a triangle, a degenerate triangle or an invalid shape gives nil (tolerance 1e-12); `Ray3.nearest` picks
the closest of several hits. With `OrbitCamera.ray(ndc:aspect:)` it gives picking. **2D ray casting and reflection**
(`VisualCoreMath`, feature 096): `Ray2(origin:direction:)` (nil for non-finite values or a zero direction; the direction
is normalised) casts against an array of `Segment2` with `cast(against:excluding:minimumDistance:)` and returns the
nearest `RayHit2` (distance above the minimum, default 1e-9; point; segment index; unit normal facing against the ray);
parallel and collinear segments miss (tolerance 1e-12), end points count, segments with non-finite or coincident end
points are skipped, equal distances go to the lower index, and `excluding` ignores the segment just left so a reflected
ray never hits its own surface at distance 0. `Vec2.reflected(about:)` mirrors a direction about a normal
(`d − 2(d·n)n`, the normal normalised first; a zero or non-finite normal leaves it unchanged), keeping its length and
making the angle of incidence equal the angle of reflection. Used by Light Maze (A13). **Per-vertex colours**
(`VisualCoreRendering`, feature 090): `MeshRenderer(mesh:colors:registry:)` takes one RGBA (0…1) per vertex,
multiplied into the draw colour before lighting (also through `DepthMeshPass`); without colours the attribute is a
constant 1, so existing pixels are unchanged; a wrong count or a value that is non-finite or outside 0…1 is refused
with `MeshError.invalidInput`; the stream is rebuilt after a context recreation. Used by Tiny Worlds (A12).
**Kepler orbits** (`VisualCoreMath`, feature 104): `KeplerOrbit(semiMajorAxis:eccentricity:inclination:ascendingNode:
argumentOfPeriapsis:meanAnomalyAtEpoch:meanMotion:)` (radians and radians per time unit; nil for a non-finite value,
e outside 0 ≤ e < 1, or a non-positive axis or mean motion) propagates an elliptical two-body orbit approximately:
`meanAnomaly(at:)` is M₀ + n·t normalised to (−π, π]; `eccentricAnomaly(meanAnomaly:eccentricity:)` solves Kepler's
equation by Newton's method from E₀ = M (e < 0.8) or π, at most 32 steps, stopping below 1e-12 rad (residual below
1e-10 for e up to 0.95); `position(at:)` returns the position in the reference frame (x toward the reference
direction, z toward the plane's north) after rotating by ω, i and Ω, in the axis's unit, always finite (a non-finite
time is the epoch); `period` is 2π/n. No secular rates or perturbations. Used by Solar System Explorer (A14).

**CPU field references** (`VisualCoreSimulation`, feature 019): a `FieldGrid` is a W×H grid with 1…4 channels,
row-major from the bottom row up, as in GL. `StoragePrecision` (`float32`, `float16`, `float16TowardZero`, `unorm8`) rounds values the
way GPU storage does after every step. GLES leaves the rounding of half-float color writes implementation-defined,
and the iOS 27.2 and 26.5 simulators truncate, so compare against both half modes. Half precision uses portable round-to-nearest-even with no `Float16` dependency;
unorm8 is clamped to 0…1 and stored as n/255. Its `tolerance` is one storage step (1e-6, 1e-3, 1.5/255), so a GPU pass
can be compared with a CPU reference of the same precision. `FieldGrid.sampleBilinear(cellX:cellY:)` interpolates exactly, with cell centers at `i + 0.5` and the edge clamped,
using `a + (b − a)·t` in x and then y. It is the CPU twin of the `vc/field.glsl` shader include, so semi-Lagrangian
advection references match the GPU. `SignedRangeEncoding` stores −range…range in 0…1 for RGBA8 fallbacks.
Use `SignedRangeEncoding.unorm8(range:)`, which puts zero at the exactly storable 128/255. With a 0.5 center, a field
at rest would decode to a small non-zero value and drift. `TimeStepPolicy` gives one bounded step per frame (1/240…1/30 s; invalid deltas
use the minimum), so a resume after a pause takes neither a huge step nor a catch-up loop.

**Animation**: `ease(_:_:_:)` (linear, quad, cubic, sine, expo, back, elastic, bounce × in/out/inOut; f(0)=0,
f(1)=1), `Tween` (repeat count or forever, autoreverse) and `Timeline` (play, pause, seek, reverse via negative
`rate`, completion events once per pass, `reduceMotion` jumps to end values and disables repeats).

**Scenes and particles**: `SceneNode` (TRS transform, z-order, visibility, primitive rect/circle/line/polygon
≤ 256 points, hit testing); `ParticleSystem` (capacity 10,000 default, ≤ 100,000; `Emitter`s with rate, burst, lifetime, speed, direction/spread,
size and color over life; `ParticleForce` gravity/drag/attractor and (feature 034, G-FIELDS) repulsor, softened
`gravityWell`, `wind` and `vortex`, each with `clamped()`, `bound(speed:)` and `acceleration(at:velocity:)`, finite at
every position including the center; `liveLimit`; `liveCount(source:)` (feature 035); `TrailDecay` (feature 035: frame-rate-independent fade of 8-bit trail
images, `factor`, `subtraction`, `step8`); NaN removal, `checksum()`; `instances()` →
`ParticleInstance` for `ParticleRenderer`); 3D: `OrbitCamera` (pitch ±89°, `project`, `ray`), symmetry (feature 040, A05-P01: `PointGroup` cyclic and
dihedral of order 1–24 and `WallpaperLattice` square p4m and hexagonal p6m, each with `images` in a fixed order and an
idempotent `fold` into the fundamental region), camera bounds (feature 041, A05-P02: `ViewBounds2D` clamps a `Camera2D`'s
zoom and centre, `Camera2D.panned(by:within:)` and `zoomed(by:within:)`; `OrbitBounds` clamps an `OrbitCamera`'s pitch and
distance and wraps yaw, `OrbitCamera.orbited(yaw:pitch:within:)` and `zoomed(by:within:)`; non-finite or non-positive
inputs leave the camera unchanged), mesh cache (feature 044, A05-P05: `MeshCache`, least-recently-used by a use counter,
limits of 16 entries and 32 MiB by default, hit/miss/eviction counts; `Mesh.byteSize`), orbit view bounds (feature 042, A05-P03: `OrbitViewBounds` adds a target radius, a
field-of-view range and the bounding-sphere rule — minimum distance = max(lower bound, |target| + clearance + 2 · near);
`OrbitCamera.forward/right/up`, `panned(by:within:)` in view space, `withFieldOfView(_:within:)`), `Mesh.plane/cube/uvSphere`
(segments 3–256, rings 2–256, subdivisions ≤ 256). Feature 205 (R02-F05) adds the mesh compiler: `MeshBuilder` (welding of
equal vertices, `MeshBudget` default 262,144 vertices and 1,572,864 indices, typed `MeshError`), the shapes
`Mesh.surface`, `.revolution`, `.extrusion`, `.tube` (rotation-minimizing frames) and `.bevelledBox`,
`withSmoothNormals(creaseAngle:)` and `withFlatNormals()`, `bounds` (`MeshBounds`), a SHA-256 `digest`, and
`validate(requireClosed:budget:)` returning a `MeshReport` of up to 100 `MeshProblem`s (14 kinds) with a
`MeshSummary`; topology is judged by welded position.

## Parameters (feature 012, A01-P01)

`ParameterDefinition(name:title:unit:range:defaultValue:transform:)` validates a user-adjustable value. Names match
`^[a-zA-Z][a-zA-Z0-9_]{0,31}$`, and ranges must be finite; `logarithmic` needs a minimum above 0.
`normalized(_:)`/`value(normalized:)` map to slider positions. `ParameterSchema.resolve(_:)` throws `.nonFinite` for
NaN or ±∞, clamps out-of-range values, fills defaults and drops unknown names (each with a warning in
`ResolvedParameters.warnings`).

`Palette` stores 2–8 sRGB stops. `sample(_:)` interpolates in linear light, `linearStops` are what shaders receive,
and there are six `Palette.builtIns`.

`Preset` encodes its 64-bit seed as a decimal string. `ParameterHash.of(scope:seed:paletteID:values:)` is a stable
FNV-1a key (16 hex digits), suitable for caches that persist across launches.

`VisualCoreTestSupport` (test targets only) compares RGBA8 buffers. `ImageComparison.compare(a, b)` gives an
`ImageDifference` with `meanAbsolute`, `maxAbsolute` and `fractionWithin(_:)` over RGB channels.
`ImageStatistics.meanLuminance(_:)` and `distinctColors(_:)` flag blank renders.

`ParameterEditor(schema:values:)` (feature 013) holds the values being edited plus the baseline that reset returns to.
- `set(_:to:)` clamps a value and refuses non-finite ones.
- `set(_:normalized:)` takes a slider position; a non-finite position counts as 0.
- `reset(_:)` and `resetAll()` return to the baseline; `isModified(_:)` and `modifiedNames` report changes.
- `rebase(_:)` replaces the baseline.
- `formatted(_:)` gives the value with 3 significant digits and its unit.

## Scene clock (feature 013, A01-P02)

`SceneClock(duration:speed:isPlaying:)` turns frame deltas into deterministic scene time, without using the wall
clock.
- `advance(by:)` caps one delta at 0.25 s, so returning from the background never jumps. It multiplies by `speed`
  (0…4) and by 0.5 when `reducedMotion` is on, and wraps at `duration`.
- `scrub(to:)` clamps to the timeline.
- `play()`, `pause()` and `toggle()` switch state; paused time never changes.

## Persistence (feature 014, A01-P03)

`DocumentStore<Value>(directory:kind:migrations:maxBytes:)` keeps `Codable` values as `<id>.json` envelopes
(`kind`, `schemaVersion`, ISO 8601 `savedAt`, `payload`).

- **Writes** (`save(_:id:)`) go to a hidden temporary file in the same folder and then replace the target, so a crash
  leaves either the old or the new complete file. Ids match `^[A-Za-z0-9._-]{1,128}$`.
- **Reads**: `load()` returns a `LoadReport` of readable `StoredItem`s plus one `StoreProblem` per unreadable file:
  `.corrupt`, `.wrongKind`, `.newerVersion` or `.tooLarge`. The size is checked before reading. Problem files are
  never modified, moved or deleted.
- **Migrations**: `MigrationChain(currentVersion:steps:)` upgrades older payloads (JSON objects) step by step on
  load. The file is rewritten only by a later save. Newer versions are rejected.

## Export geometry (feature 015, A01-P04)

`ExportGeometry(maxEdge:maxPixels:)` turns a requested long edge and an `ExportAspect` (built-ins `square` 1:1,
`portrait` 4:5, `landscape` 16:9, `story` 9:16, or any positive ratio) into an even `ExportSize`:

- long edge = min(requested, `maxEdge`, 8192);
- short edge = the ratio's share of the long edge, rounded to an even number (1080 at 4:5 → 864 × 1080; at 16:9 →
  1080 × 608);
- the long edge shrinks in steps of 2 until width × height ≤ `maxPixels` (default 64 million).

Pass `RenderHost.maxRenderSize` as `maxEdge` to stay within the device's renderer limits.

## Accessibility preferences (feature 016, A01-P05)

`AccessibilityPreferences` (VisualCoreSimulation) holds an app's choices for Reduce Motion and Reduce Flashing, each an
`AccessibilityChoice`: `.system` (default), `.on` or `.off`. `resolve(_:)` combines them with `SystemAccessibility`
(the system's Reduce Motion and Dim Flashing Lights flags) into `EffectiveAccessibility`:

- `.system` takes the system flag, while `.on` and `.off` override it (Off is the user's explicit choice);
- `playbackRate` is `SceneClock.reducedMotionFactor` (0.5) under Reduce Motion, else 1;
- `AccessibilityChoice(storedValue:)` and decoding turn an unknown stored value into `.system`.

- `AccessibilityPreferences.keys(prefix:)`, `load(from:keyPrefix:)` and `save(to:keyPrefix:)` store the choices in
  `UserDefaults` as `<prefix>.reduceMotion` and `<prefix>.reduceFlashing` (the keys also work with `@AppStorage`).

On iOS, `VisualCoreUI.SystemAccessibilityObserver` supplies the system values.

## Experience contract (feature 188, UA-F02)

Every experience of the unified app has two parts. The pure part is a value type that conforms to `ExperienceCore`:
it is prepared from a 64-bit seed, advances in fixed steps, carries out validated actions, writes its state into a
`DigestBuilder` (SHA-256 through `StableHash` of VisualCoreMath) and can be captured in a versioned
`ExperienceSnapshot`. `ExperienceEngine<Core>` drives a core through `ExperienceLifecycle` (registered, preparing,
ready, active, suspended, deactivating, inactive, failed) and answers every call in every state: an operation that
is not legal is refused with a typed error, counted, and never reaches the core.

```swift
var engine = ExperienceEngine<MyCore>(id: myID)
try await engine.prepare(seed: 42)          // deterministic: the same seed gives the same digest
try engine.activate()
try engine.advance(frame: 1.0 / 60)         // fixed steps, at most 8 per frame, no catch-up after resume()
let result = engine.handle(control: "move", values: [1, 0])   // .accepted or .rejected(reason); a rejection changes nothing
let snapshot = try engine.snapshot()        // versioned envelope with seed, step index, digest and checksum
try engine.restore(snapshot)                // typed refusal for a foreign, newer, damaged or mismatching snapshot
try engine.reset()                          // the state of a fresh preparation with the same seed
```

Each experience's tests hand its core to the conformance helper, which runs seven checks and names every failure:

```swift
let report = await ExperienceConformance.run(MyCore.self, id: myID, plan: plan)
#expect(report.passed, "\(report.failed)")
```

`ExperienceDiagnostics` is the readable state for evidence files (state, seed, step index, tier, GPU counts, last
error, digest, counters). `ExperienceScenario` and the engine's `run(_:)` exist only under `DEBUG` or
`VISUALCORE_AUTOMATION`; `scripts/check_experience_symbols.py` proves that a release build has none of them.
Contract: [experience-core-api.md](../../specs/188-ua-f02-experience-sdk/contracts/experience-core-api.md).

## Verification scenarios (feature 195, UA-F09)

An experience's `ScenarioManifest` lists its scenarios. Each `ScenarioSpec` has a name, a seed, a list of
`ScenarioStep` entries (a number of fixed steps, then an optional `ScriptedAction` with its expected result and
digest) and `ScenarioExpectations` (initial and final digest, outcome, frame-probe classes, reset digest; an absent
item is not checked). `ScenarioManifestValidator.problems(_:controls:)` rejects a manifest that names an undeclared
control or lacks a standard scenario. A run's `EvidenceRecord` names the experience, the build, and in
`EvidenceRecord.Environment` the kind of machine and its operating system; `EvidenceRecord.Configuration` says how
the app was built and run. What the runner saw while playing one scenario is a `ScenarioObservation`: one
`StepObservation` per step, the `ObservedDigests`, a `FrameObservation` of the probes, the `ScenarioTiming` and the
`ScenarioResources` (named in R03-G04-10 for the documented-API check of `VisualCoreExperienceHost`).
Contract: [verification-api.md](../../specs/195-ua-f09-verification-runner/contracts/verification-api.md).

A run's `EvidenceRecord.Environment` may carry a `RendererRecord` (feature 202): the renderer's versions, a few
limits, the missing entry points, the context generation and the floor findings, every field optional, under the key
`renderer`; a record without it stays valid.

## Games input, accessibility and haptics (feature 226, R02-F26)

`GestureArbiter` (VisualCoreScenes) takes pointer events and a game's `GestureDeclaration`s (kind, priority, pointer
count) and lets one gesture at a time own the touch; a loser or a cancelled touch ends as `cancelled`. It is pure and
deterministic. `GestureAlternatives.missing(gesture:native:)` (VisualCoreExperience) names every gesture action no native
control sends. `AnnouncementPlanner` and `HapticPlanner` (VisualCoreSimulation) apply rate limits (0.5 s and 0.05 s)
and the person's switches; `stateSignProblems` checks that every state has a distinct non-colour sign;
`transitionDuration(_:reduceMotion:)` makes animated transitions instant under Reduce Motion. `ShellPreferences.haptics`
is the Settings switch (absent means on).

## Shader expansion, variants, precision and uniform layouts (feature 206, R02-F06)

VisualCoreShaderSource expands shader text safely: `ShaderLibrary` pastes each included file once and refuses cycles,
depth above 8 and more than 64 KiB (counted in bytes); `DefineSet` validates defines; `ShaderVariantSet` declares a
shader's switches (at most 64 combinations, stable order and keys); `PrecisionPolicy` gives a fragment shader without
a float precision statement `highp` or `mediump` from the device report and flags `highp` where it is missing;
`UniformLayout` declares uniforms and checks them against a program's active ones; `ShaderReasonCode` and
`ShaderFailureReport` name every refusal. Rules: [docs/architecture/shaders.md](../../docs/architecture/shaders.md).

## Emissive reference and pass schema (feature 207, R02-F07)

VisualCoreEffectsGraph declares the `emissive` pass (threshold, knee, intensity, radius, quality, exposure, tonemap)
and holds its CPU reference, `EmissiveReference` (sRGB transfer, luminance, soft-knee prefilter, tone maps,
composite, premultiplied over); `composite` mode 2 is premultiplied over; the validator refuses non-finite parameters
and out-of-range emissive ones. `RenderState.premultipliedBlended` draws premultiplied layers. Rules:
[docs/architecture/shaders.md](../../docs/architecture/shaders.md).

## Content catalogs and tutorials (feature 224, R02-F24)

VisualCoreSimulation builds level catalogs from code: `PuzzleCatalogPlan` and `PuzzleCatalogStage`, `PuzzleDifficulty`
and `ProgressionRule`, `PuzzleCatalogBuilder` into a `PuzzleCatalog` of `PuzzleCatalogEntry`s with a pinned digest
(JSON schema 1), `PuzzleCatalogChecker` with `PuzzleCatalogReport` and `PuzzleCatalogIssue`, and tutorial contracts
(`TutorialContract`, `TutorialContractStep`, `TutorialCondition`, `TutorialEvent`, `TutorialContractProgress`). Refusals
are `ContentError` with `r2-f24.*` codes. Rules: [docs/architecture/content-catalogs.md](../../docs/architecture/content-catalogs.md).

## Puzzle contract (feature 223, R02-F23)

VisualCoreSimulation certifies puzzle levels: `PuzzleRules` (the pure rules an experience supplies), `PuzzleLevel`
(immutable, with a content-derived `StableHash` identity; JSON schema 1, edited forms refused), `PuzzleUniqueness`,
`FairnessBudget`, `PuzzleValidator` with `PuzzleCertificate` and `PuzzleVerdict` (replay, length bounds, bounded
breadth-first proof of branching, shortest length and uniqueness) and `PuzzleGenerator` with `PuzzleGeneration`
(seeded attempts that hand out only certified levels). Refusals are `PuzzleError` with `r2-f23.*` codes. Rules:
[docs/architecture/puzzle-contract.md](../../docs/architecture/puzzle-contract.md).

## Product search, refutation certificates and the replay chain (R03-G03-02)

VisualCoreSimulation searches a product of small finite domains: `ProductSearch.run(domainSizes:budget:keepLimit:
violated:onSolution:)` walks every setting in odometer order (last variable fastest, values ascending), counts one unit
of work per node (the root and each single assignment), prunes a prefix as soon as the caller names a violated
constraint, stops unfinished at the budget and returns a `ProductSearchOutcome` with a saturating solution count and,
when finished within `keepLimit` entries, a `ProductRefutation` of `RefutationEntry` dead ends and solutions.
`RefutationChecker.verify(_:violates:solves:)` checks such a certificate on its own: sizes, then the tiling (a `next`
vector advanced with carry, so no product of domain sizes is ever formed), then each entry's judgement; refusals are
`ProductSearchError` (`vc.search.*`) and `RefutationError` (`vc.refutation.size|gap|overlap|incomplete|notViolated|
notSolved`). `FingerprintChain` hashes state fingerprints, each followed by LF, with SHA-256; Harmonic Helix, Ripple
Clockwork and Prism Symphony build their replay digests with it.

## Curriculum band filling (R03-G03-03)

VisualCoreSimulation fills the generated levels of one curriculum band without knowing the game:
`CurriculumBandFiller.fill(band:perBand:authored:attempts:seed:seen:candidate:)` visits the positions
`authored ..< perBand` of the band (global index band · perBand + position), seeds each level with
`SeedDerivation.derive(seed, index:)` and attempt k with `SeededRandom(seed: derive(levelSeed, index: k))`, calls the
caller's candidate step until it returns a `CurriculumCandidate` (value, sort order, fingerprint, geometry key) or the
attempts run out, tallies each `CurriculumRejection` reason, adds every accepted key and fingerprint to `seen` and
returns a `CurriculumBandFill` sorted by (order, fingerprint). A level without an accepted attempt throws
`CurriculumFillError.exhausted(band:level:rejections:)` (`vc.curriculum.exhausted`); a bad band, size or authored count
throws `.shape` (`vc.curriculum.shape`). Ripple Clockwork and Prism Symphony compile their curricula with it.
`StoredJSONValue` (null, booleans, integers, strings, arrays, objects; no fractions) embeds a level's own stored form in
a catalog entry and re-encodes it byte for byte; Harmonic Helix, Ripple Clockwork and Prism Symphony store their
curricula with it.
`CurriculumText` (R03-G04-03) holds the text the curricula share: `isSlug(_:maxLength:)` (1 … maxLength characters of
[a-z0-9-]), `seedHex(_:)` and `seed(hex:)` (a seed as exactly 16 hex digits), `joined(_:)` (decimal integers joined
by ","), `catalogDigest(id:lines:)` (the SHA-256 of "<id>\n" and each line with "\n") and, since R03-G04-08,
`canonicalInteger(_:)` (a non-negative decimal with no sign, no leading zero and ASCII digits only). Harmonic Helix,
Ripple Clockwork, Prism Symphony and Harmonic Archipelago use it instead of private copies. Since R03-G05-03 it also
holds `levelID(prefix:index:)` ("<prefix>-" and index + 1 padded to 3 digits), `isWithin(_:_:)` (a range inside
bounds) and `resourceData(bundle:name:)` (the bytes of "<name>.json" in a bundle, or nil), and
`LevelVarietyPlanner.planCurriculum(_:seed:bands:perBand:)` plans the variety of a whole curriculum from its seed;
the five round-three curricula use them. `SeededRandom.partialShuffle(_:count:)` (R03-G05-03) is the front
Fisher–Yates pass the Prism Symphony, Harmonic Archipelago and Color Alchemy Spires generators share.
`CanonicalJSON` (R03-G06-01) is the canonical stored form of a `Codable` value: `encoder` (exactly `.sortedKeys`)
and `data(_:)` (its output followed by one LF), and `fingerprint(_:)` (the SHA-256 hex of the encoding with sorted
keys and unescaped slashes, no LF: the state fingerprint of the round-three plays). Gradient Locksmith's level and
play state forward to it, and its id check forwards to `CurriculumText.isSlug`; the five earlier round-three games
still hold byte-identical private copies.
`SnapshotHistory<Snapshot>` (R03-G06-01) is the unbounded undo and redo bookkeeping of the puzzle plays:
`record(_:)` pushes the snapshot before an accepted action and clears redo, and `undo(from:)` and `redo(from:)`
exchange the current snapshot between the lists. Gradient Locksmith's play uses it; the earlier plays keep their own.
`PuzzleReplay` (R03-G06-02) is the replay loop the round-three solvers wrote by hand: `digest(from:actions:apply:
fingerprint:)` hashes the play's fingerprint before the first action and after each one, refused actions included,
through `FingerprintChain`, and `replayed(_:moves:from:)` gives the state a `PuzzleRules` reaches by a move list, or
nil at the first move that is not listed or is refused. Gradient Locksmith's replay uses it; the five earlier games
keep their private loops until a later gate touches them.
`CheapestSolution` (R03-G07-02) is the keeper of the cheapest solution the round-three solvers wrote as a private
`Tracker`: given the start value and a cost table per position, `record(_:)` keeps the least (Σ cost, changed
positions), the first of a tie, which is the lexicographically least when solutions arrive in odometer order, and
counts the accepted records and the fewest changed positions; it refuses a malformed vector. `PuzzleContrast`
(R03-G07-02) is the contrast search they wrote by hand: `first(_:from:reason:)` returns the first move of
`moves(in:)` that `apply` accepts and whose result a reason closure judges failing, with that reason. Bessel Fountain's
solver uses both.
`CurriculumDocument<Entry>` (R03-G06-03) is the stored-catalog envelope the curricula copied: `schema`, `id`, `seed`
(the `seedHex` text), `entries`, `rejections` and `digest` with exactly those keys; `encoded(using:)` writes the
caller's encoder bytes and one LF, and `decoded(_:schema:)` returns the document or `CurriculumDocumentError`
(`resource`, `schema(n)`) after reading the schema first and checking the seed text. The digest check stays in each
game. Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago, Color Alchemy Spires and Gradient
Locksmith store their curricula through it, byte-identically.
`CurriculumManifestCheck.validate` (R03-G06-03 convergence) is the manifest validation order the same six games
copied: band count, authored count, first band with a shape problem, first authored recipe with a problem. The game
keeps its id check and its own shape and recipe checks, and receives the first problem as its own error through
`CurriculumManifestFailure`, whose requirements the games' existing `manifest`, `shape` and `recipe` cases satisfy.
`CurriculumText.catalogDigest(id:entries:line:)` builds the catalog digest from one line per entry for all six.
A second convergence pass lifted two more copies: `CurriculumBandFiller.fill(…, as:)` throws the game's own error
through `CurriculumFillFailure` (the four compilers' mapping of `exhausted` and `shape`), and
`StoredJSONValue(trustedJSON:)` embeds a level's own canonical bytes in a stored entry for all six curricula.
`CurriculumBandAssembly.assemble` (R03-G07-03) is the band assembly five compilers copied: the band and authored-count
guards, the band's authored levels through the game's own check with a shared `seen` set, then the filler; Gradient
Locksmith, Color Alchemy Spires, Harmonic Archipelago, Prism Symphony and Ripple Clockwork adopt it with every stored
curriculum byte-identical, and Bessel Fountain's compiler uses it.
`CurriculumAcceptance.verdict` (R03-G08-03) is the check chain after a curriculum solve that the compilers copied:
the solver's kind, then certificate, uniqueness, target, move band, budget, contrast and, last and at most once, the
replay. Color Alchemy Spires, Harmonic Archipelago, Prism Symphony (no target check), Gradient Locksmith and Bessel
Fountain adopt it with every stored curriculum byte-identical, and Phase Prism's compiler uses it.
`CurriculumDraw` (R03-G09-03) holds two more compiler steps on domain-index vectors: `start` draws up to `tries`
starts, one cyclic offset in `-halfWidth … halfWidth` per variable in order, skipping the target, a solving draw and
one whose distance (the game's own, as a closure) lies outside `moves`; its input checks consume no randomness.
`competitor` is the first certificate solution other than the goal vector. Phase Prism forwards both with its stored
curriculum and digest byte-identical, and Polar Waveglass's compiler uses them.
Six more steps (R03-G10-03) lift what Polar Waveglass's compiler still held: `CurriculumRepair.repaired` (the
bounded repair loop over a game's `CurriculumProbe` and repair closures, refusing "ambiguous" at the round limit or
without a separator), `CurriculumDraw.indices` (a setting's domain-index vector), `CurriculumAcceptance.accept` (the
verdict from a witness and its kind), `CanonicalJSON.leastFingerprint` (the order-free key over a level's images),
`CurriculumBandAssembly.joinBands` (bands in order, rejections summed, a repeated key refused) and
`CurriculumDocument.decodeCatalog` with `CurriculumStoreFailure` (the stored catalog's decode order, digest last).
Polar Waveglass adopts all six with its stored curriculum byte-identical, and Standing Wave Garden's compiler uses them.

Two more (R03-G11-03): `CurriculumIdeas.isTaught` (every idea a level uses introduced in its band or earlier, the
gate six compilers copied) and `CurriculumIdeas.firstTwin` (the first setting other than the target with the same
observable key). Standing Wave Garden adopts both with its stored curriculum byte-identical, and Sinewave Sculptor's
compiler uses them.

Two more (R03-G12-03): `PuzzleWalk.walk` (a seeded walk of a given length over any `PuzzleRules` that never moves
back to the state it just left; nil for negative steps or a dead end; one `int` draw per step) and, in VisualCoreMath,
`GridSymmetry` with `CellGrid.symmetries` and `CellGrid.image(of:under:)` (the 8 symmetries of a square grid or the 4
of a rectangular one, and a cell's image). Neon Mosaic Route's compiler scrambles its starts with the walk and keys its
levels over the board symmetries. Suites `PuzzleWalkTests` and `GridSymmetryTests`.

Two more (R03-G13-03), in VisualCoreMath: `ModularRank` (`rank(_:modulo:)`, the rank of an integer table over a prime
field, and `columnsIndependent(_:modulo:)`, whether no non-zero vector over Z_n has a zero product, tested over every
prime dividing n) and `CellGrid.transposed` with `CellGrid.transposedImage(of:under:)` (the four row–column swapping
symmetries of a rectangular grid onto its transpose). Spectrum Garden's compiler tests its lamps for twins and keys
its levels over all board maps with them. Suites `ModularRankTests` and `CellGridTransposeTests`.

Two more (R03-G20-03): `CellGrid.stepImage(axis:sign:under:)` (`GridSymmetry+Step.swift`) gives the axis and sign
of a unit step after any of the eight grid symmetries, and `ShuttleStep.starts(amplitude:standingAt:afterTicks:)`
(`ShuttleStep+Starts.swift`) lists every shuttle start that stands on an offset after a number of steps; Time-Lock
Labyrinth's compiler keys its sentinels and times its catcher sentinels with them. Suites `GridSymmetryStepTests` and
`ShuttleStepStartsTests`.

One more (R03-G21-03), in VisualCoreMath: `IndexPermutations` (`IndexPermutations.swift`) lists every order of the
indices 0 ..< n in ascending lexicographic order (`all(count:)`, n ≤ 8) and steps a multiset to its next order
(`next(after:)`). Phase Garden's compiler keys its gardens over every flower relabeling with it; Wavefront Weaver's
and Neon Mosaic Route's tests use it for their brute-force searches. Suite `IndexPermutationsTests`.

One more (R03-G24-03), in VisualCoreMath: `HexSymmetry` (`HexSymmetry.swift`) holds the twelve symmetries of the axial
hexagonal lattice about 0.0 (six sixth-turns, each with or without the mirror (q, r) → (r, q)), their inverses, the
direction permutation and the image of a half-plane form. It is lifted for the level compilers of Snowflake Foundry and
Geode Locksmith, which compare levels up to these symmetries. Suite `HexSymmetryTests`.

Six more pieces (R03-G24-04), lifted for Snowflake Foundry and Geode Locksmith. In VisualCoreSimulation,
`CurriculumBandAssembly.assemble(…, stamped:)` hands every generated value its slot and the attempt that was accepted,
`CurriculumDocument.standsInPlace(bands:perBand:idPrefix:place:)` checks count, band, index and level id of a stored
catalog before any level is decoded, and `CurriculumRepair.locked(_:maxRounds:mostLocked:probe:variables:)` adds locks
one a round, each at the place that leaves the fewest solutions, until the game's probe is settled. In VisualCoreMath,
`HexSymmetry.facetIndex(_:)` gives the image of a facet of a hexagon and `images(of:shift:)` the sorted, shifted images
of a cell list. Both games' compilers and catalogs forward to these five with every stored curriculum, digest and test
unchanged. In VisualCoreScenes, `HexLayout` places the axial lattice in the world (`rowStep` = √3 ÷ 2, `point` for a
cell or a place between cells, `direction` for the six unit steps), and `ProjectedCoverage.nearest(_:viewProjection:
size:)` (debug and automation builds only) names the nearest mesh and triangle at every pixel centre, −1 where nothing
is. Suites `CurriculumBandAssemblyTests`, `CurriculumLiftTests`, `HexSymmetryTests`, `HexLayoutTests` and
`ProjectedCoverageTests`. Contract:
[lift.md](../../specs/r03-g24-04-procedural-geometry-scene-compiler/contracts/lift.md).

## Round 4 math kernels (R04-F03)

The Round 4 audit ([`docs/architecture/math-audit-round4.md`](../../docs/architecture/math-audit-round4.md)) maps 51
math needs of the 25 Round 4 games: 35 reuse existing declarations, 2 compose them (volume through
`PolytopeMeshes.mesh` → `ConvexSolid(mesh:)` → `volume`), 4 stay in their games, 5 are portrayal only, and 5 needed
four new exact kernels, each with a replay hash equal to an independent model:

- **K1 contact** (`ExactPolytope+Contact.swift`, VisualCoreMath): `PolytopeContact` decides exactly whether two
  `ExactPolytope` values are apart or touch at a vertex, an edge or a face, or overlap, and returns the intersection
  region; the result does not depend on argument order. Suite `PolytopeContactTests`.
- **K2 placement** (`ExactPolytope+Placement.swift`): `ExactPolytope.placed(rotation:translation:)` moves a solid by
  one of the 24 proper lattice rotations (`LatticeSymmetry.properRotations`) and an integer translation, exactly;
  mirrors and out-of-range placements are refused with `PlacementError`. Suite `PolytopePlacementTests`.
- **K3 outline distance** (`CoverageMask+Hausdorff.swift`, VisualCoreScenes): `MaskHausdorff` gives the exact squared
  Hausdorff distances between the boundaries of two coverage masks in cell units, in O(width × height) (0.27 s for
  two 2,048² masks on the host). Suite `MaskHausdorffTests`.
- **K4 refraction** (`LatticeRefraction.swift`): `LatticeRefraction` decides total internal reflection and the
  critical angle exactly in integers, reflects exactly, and returns the refracted direction scaled to a largest
  component of 2¹⁵ within a stated angle bound. Suite `LatticeRefractionTests`.

`ExactPolytope.canonicalBytes()` exposes the byte layout its `hash()` digests, so every kernel hashes solids the same
way.

## Round 4 geometry (R04-F04)

The Round 4 geometry audit
([`docs/architecture/geometry-audit-round4.md`](../../docs/architecture/geometry-audit-round4.md)) maps 58 geometry
needs of the 25 Round 4 games: 20 are covered by one existing builder, 17 compose existing builders, 9 are portrayal
only, and 12 needed four new builders in VisualCoreScenes. Each is a pure function whose digests equal an independent
model:

- **L1 frame placement** (`MeshPlacement+Frame.swift`): `Mesh.framed(origin:x:y:z:scale:)` turns, scales and moves a
  mesh by a right-handed orthonormal frame (checked within 1e-9; mirrors are refused), and
  `Mesh.aligned(along:at:scale:)` stands its +y axis along a direction. `Mesh.capsule` shares the loop. Suites
  `MeshFrameTests`, `MeshCapsulePinTests`.
- **L2 polytope points and chosen edges** (`PolytopeMeshes+Edges.swift`): `PolytopeMeshes.points(_:)` gives the
  converted vertices, `PolytopeMeshes.edges(_:)` the unique edges as `PolytopeEdge` values, and
  `PolytopeMeshes.edgeTubes(_:edges:radius:sides:budget:)` tubes along a chosen subset. A contact region that is an
  edge or a vertex has no faces; its points are drawn as a capsule or a sphere. Suite `PolytopeEdgesTests`.
- **L3 tick ribbon** (`CurveMeshes+Ticks.swift`): `Mesh.tickRibbon(_:width:initialNormal:budget:)` is a trail ribbon
  whose texture v is the tick ÷ (ticks − 1), so a shader parts past from future at an exact tick, also at a rest.
  Suite `TickRibbonTests`.
- **L4 loft** (`MeshShapes+Loft.swift`): `Mesh.loft(lower:upper:closed:budget:)` is the flat side wall between two
  loops of equal count, for light shafts and penumbra bands; a collapsed loop is refused. Suite `MeshLoftTests`.

The tubes, the tick ribbon and the loft are open surfaces, and `MeshRenderer` culls their back. Contracts:
[l1](../../specs/r04-f04-procedural-surface-ribbon-and-shape/contracts/l1-frame-placement.md),
[l2](../../specs/r04-f04-procedural-surface-ribbon-and-shape/contracts/l2-polytope-edges.md),
[l3](../../specs/r04-f04-procedural-surface-ribbon-and-shape/contracts/l3-tick-ribbon.md),
[l4](../../specs/r04-f04-procedural-surface-ribbon-and-shape/contracts/l4-loft.md).

## Round 4 shading (R04-F05)

CPU twins of four shader pieces of round four (2026-12-27). Every twin follows the order of operations of its GLSL text
and throws where the shader clamps. Contract:
[shaders.md](../../specs/r04-f05-shader-variant-compilation-and-emis/contracts/shaders.md).

- **Dispersion** (`VisualCoreShaderSource`, `DispersionShading.rays(incident:normal:ratios:)`): one refraction per colour
  channel at one facet, as `DispersedRays`. Vector lengths 1e-10 … 1e150, ratios outside ÷ inside 0.5 … 2; a channel
  above its critical angle gives the mirror direction. At most five square roots. `DispersionError` names the input.
  It shows how glass looks; a rule of play uses `LatticeRefraction`. GPU twin `vc/disperse.glsl`; suite
  `DispersionShadingTests`.
- **Contour** (`VisualCoreShaderSource`, `ContourShading.value(_:spacing:halfWidth:footprint:)`): the brightness 0 … 1 of
  a line at every multiple of a spacing, which fades to one even tone when it is thinner than a pixel. Value within
  ±1e12, spacing 1e-6 … 1e6, half width up to a quarter spacing, footprint 0 or more; `ContourError` otherwise. No
  power and no root. GPU twin `vc/contour.glsl`; suite `ContourShadingTests`.
- **Vertex motion** (`VisualCoreShaderSource`, `VertexMotion.Move` and `VertexMotion.Twist`): a turn with growth and
  shift, and a turn that grows with the height along an axis. `original(_:)` takes a touch point on the drawn shape back
  to the shape at rest; normals have no inverse. Centre and shift within ±1e6, growth 1e-3 … 1e3, rate within ±1e3;
  `VertexMotionError` otherwise. GPU twin `vc/motion.glsl`; suite `VertexMotionTests`.
- **Peak cap** (`VisualCoreShaderSource`, `LitShading.capPeak(_:cap:)`): keeps the largest channel at or below a cap of
  0 … 1e6 and the hue unchanged. GPU twin `vc_capPeak` in `vc/peak.glsl`; suite `LitPeakTests`.
- **Glow key** (`VisualCoreEffectsGraph`): `GlowKey` chooses what the threshold of the glow measures, luminance (the
  default) or the largest channel. `GlowSetting.graph(reduceFlashing:key:)` adds the parameter `key` for `.peak` only,
  and `EmissiveReference.prefilter(_:threshold:knee:key:)` is its CPU reference. A look that uses `.peak` caps its parts
  with `capPeak` and adds the key to its own encoding. GPU text `EffectShaders.emissivePrefilterPeak`; suites
  `GlowKeyTests` and `EmissiveSchemaTests`.
- **Breath** (`VisualCoreParameters`, `TravellingWave.breath(rhythm:beat:period:)`): the breathing gain of an emitter,
  1 ± |rhythm|, bit for bit the travelling-wave gain with the wave switched off. Suite `TravellingWaveBreathTests`.

One digest over 264 values of the twins equals an independent Python model (`ShaderTwinDigestTests`).

## Spatial controls (feature 222, R02-F22)

VisualCoreMath adds `Plane3`, `Ray3.intersect(plane:)` and `ScreenProjection` (screen point to world ray and back for any
camera). VisualCoreScenes adds `SpatialHandle` and `HandleKind` with `HandlePicker` (depth-aware picking within a 44-point
target), `DragConstraint` and `HandleDrag` (exact, grazing-safe drags along an axis or across a plane), `ControlHistory`
(bounded, coalescing undo and redo of any `Codable` value; schema 1) and `AssistiveStep` (exact discrete steps with a
spoken value). Refusals are `SpatialControlError` with `r2-f22.*` codes. Rules:
[docs/architecture/spatial-controls.md](../../docs/architecture/spatial-controls.md).

## Nutrient fields (feature 221, R02-F21)

VisualCoreSimulation spreads nutrients exactly: `NutrientField` (walled grid, 1 … 4 channels of integer quanta, stable
explicit diffusion in bounded sub-steps, decay), `NutrientSource` (sources and sinks with exact long-run rates),
`ViabilityBand` (where life thrives), `GrowthNetwork` (deterministic bounded growth into viable cells, handed on as a
`RouteGraph`), `NutrientLedger` and `NutrientAccount` (exact conservation) and `NutrientStepReport` (what a frame did);
`Codable` schema 1; fields and viability as `FieldGrid`s. Refusals are `NutrientError` with `r2-f21.*` codes. Rules:
[docs/architecture/nutrient-fields.md](../../docs/architecture/nutrient-fields.md).

## Bounded swarms (feature 220, R02-F20)

VisualCoreSimulation steps swarms on top of the unchanged steering: `NeighbourGrid` (hashed integer cells; exactly the
lists of `NeighbourSearch`), `MagneticField` and `MagneticPole` (an exact uniform-field turn and softened, bounded pole
forces), `Swarm` with `SwarmEdges` (fixed steps with a speed limit, walled or wrapping bounds, parallel charges; `Codable`
schema 1) and `DensityRaster` (bilinear splatting whose total is the in-area count, handed on as a `FieldGrid`).
Refusals are `SwarmError` with `r2-f20.*` codes. Rules: [docs/architecture/swarms.md](../../docs/architecture/swarms.md).

## Grammar-grown vegetation (feature 219, R02-F19)

VisualCoreScenes grows plants from code: `PlantGrammar` (start word, weighted rules, generations, turtle settings, seed;
`Codable` schema 1), `LSystem.derive` (seeded rewriting), `PlantTurtle.interpret` and `grow` (bracketed turtle to
`PlantBranch`es and petal, cap and leaf `PlantMarker`s), `PetalShape`, `CapShape` and `StemShape` (parametric part
meshes), `PlantMesh.build` (branches through `Mesh.tube`, parts at markers, merged) and `PlantScatter.scatter`
(seeded dart throwing with a minimum spacing into `PlantInstance`s with model matrices for instanced drawing).
Refusals are `PlantError` with `r2-f19.*` codes. Rules: [docs/architecture/vegetation.md](../../docs/architecture/vegetation.md).

## Terrain levels of detail, masks and sky (feature 218, R02-F18)

VisualCoreScenes splits a large terrain into pieces: `TerrainSettings` (P × P pieces of C × C cells, L levels, a
distance per level, a vertex budget; `Codable` schema 1) and `TerrainLOD.select` (levels by distance, neighbours within
one level, farthest pieces coarsened first to fit the budget) choose `TerrainPiece`s, and `TerrainLOD.mesh(for:height:)`
samples each through `HeightField` with crack-free edges towards coarser neighbours. `ErosionMask.masks(of:)` gives
steepness, D8 flow and wear as a `FieldGrid`. `SkyParameters` and `SkyModel.colour` are the CPU reference of the analytic
sky drawn by `vc/sky.glsl` and `SkyRenderer` in VisualCoreRendering. Refusals are `TerrainError` and `SkyError` with
`r2-f18.*` codes. Rules: [docs/architecture/terrain-and-sky.md](../../docs/architecture/terrain-and-sky.md).

## Heightfield transport (feature 217, R02-F17)

VisualCoreSimulation moves water, dye and rock over terrain without gaining or losing a quantum: `Heightfield` keeps
every amount as `Int64` quanta (65,536 per height unit) and steps the virtual-pipe shallow-water law in bounded
sub-steps (stability limit, at most 64 per frame, dropped time in a `HeightfieldStepReport`); dye and sediment travel in
proportion to the water, open borders drain into a `HeightfieldLedger`, and optional erosion exchanges rock and
sediment within cells. `fieldGrid()` and `dyeField()` hand the heights to the existing field passes; the state is
`Codable` (schema 1). Refusals are `HeightfieldError` with `r2-f17.*` codes. Rules: [docs/architecture/heightfield-transport.md](../../docs/architecture/heightfield-transport.md).

## Route solvers (feature 216, R02-F16)

VisualCoreSimulation solves and proves routing puzzles with integer costs: `RouteGraph` (directed, costs 0…1,000,000)
and `GridGraph` (four or eight neighbours, no corner cutting); `RouteSearch.breadthFirst` and `.bestFirst` (ties by
(g + h, h, node id), a budget, "gave up" never "unreachable"); `TimeExpandedGraph.earliestArrival` over a
`RouteSchedule`; `MinimumCut.between` with edge-disjoint routes; `SubgraphMatcher` placements and isomorphism. Every
answer carries a `SolverCertificate` (JSON schema 1) that `CertificateChecker` verifies without the solvers.
Refusals are `RouteError` with `r2-f16.*` codes. Rules: [docs/architecture/route-solvers.md](../../docs/architecture/route-solvers.md).

## Conic orbits and eclipses (feature 215, R02-F15)

VisualCoreMath moves bodies on two-body conics and decides eclipses: `KeplerSolver` solves the elliptic (reusing
`KeplerOrbit.eccentricAnomaly`), hyperbolic and parabolic (Barker) forms of Kepler's equation, always finite;
`ConicOrbit` (periapsis distance, eccentricity, orientation, time of periapsis, μ; `Codable` schema 1) gives an
`OrbitState` (position, velocity, true anomaly) and equals `KeplerOrbit` for e < 1; `PhaseStepper` keeps drift-free
time t₀ + k·Δt (ticks 0…1,000,000,000) with phases and periapsis/apoapsis `Passage`s in half-open spans;
`DiskOverlap` gives the exact lens area; `EclipseGeometry.classify` returns an `EclipseVerdict` (angular radii,
separation, covered fraction) with an `EclipseClass` (none, partial, annular, total, hidden).
Refusals are `OrbitError` with `r2-f15.*` codes. Rules: [docs/architecture/conic-orbits.md](../../docs/architecture/conic-orbits.md).

## Reversible timeline (feature 214, R02-F14)

VisualCoreSimulation scrubs any deterministic `FixedStepSimulation` value type: `EventLog` holds commands by step
(steps 0…10,000,000, at most 1,048,576 commands, applied in insertion order just before their step advances);
`SnapshotRing` keeps (step, state, hash) every `interval` steps (default 64, at most 32 kept); `ReplayHash` chains
SHA-256 over every step's checksum; `ReversibleTimeline` seeks back by restoring the latest kept snapshot and replaying,
recomputes after `insert`/`remove`/`replace` edits, and refuses a non-deterministic simulation (`hashMismatch`).
VisualCoreExperience stores a run as `TimelineRunDocument` (schema 1, migrated from schema 0, verified by replay).
Refusals are `TimelineError` with `r2-f14.*` codes. Rules: [docs/architecture/reversible-timeline.md](../../docs/architecture/reversible-timeline.md).

## Shadows and silhouettes (feature 213, R02-F13)

VisualCoreScenes decides shadow puzzles on the CPU: `ShadowProjector` projects points, triangles, meshes and convex
solids onto a `ProjectionPlane` (a `ClipPlane` with a fixed u, v basis) from a point or directional `ShadowLight`,
clipped to the slab where shadows are cast, and gives the same projection as a matrix; `ConvexHull2D` gives a solid's
outline; `CoverageMask` rasterises polygons by cell centres (1…2,048 cells a side, half-open edges, packed bits, digest,
`CoverageMaskDocument` schema 1); `MaskComparison` gives intersection, union and IoU. Refusals are `ShadowError` with
`r2-f13.*` codes. Rules: [docs/architecture/shadow-silhouettes.md](../../docs/architecture/shadow-silhouettes.md).

## Convex solids and cuts (feature 212, R02-F12)

VisualCoreScenes: `ConvexSolid` holds vertices and outward convex polygon faces (at most 4,096 vertices, 1,024 faces,
256 corners per face), made from a box, from `ClipPlane`s bounded by a box, or from a closed convex `Mesh`;
`cut(by:)` returns the kept and removed parts, the cap and both volumes under a tolerance of 1e-9 × the bounding
diagonal, with no sliver, repeated or zero-area face; `VolumeLedger` records every cut and keeps original = remaining +
Σ removed within 1e-9; `PolygonCleanup` removes repeated and collinear points and orients a polygon; `ConvexSolidDocument`
stores a solid and its ledger (schema 1); `mesh()` gives a `Mesh` that validates closed. Refusals are
`ConvexSolidError` with `r2-f12.*` codes. Rules: [docs/architecture/convex-cutting.md](../../docs/architecture/convex-cutting.md).

## Signed-distance shapes (feature 211, R02-F11)

VisualCoreScenes: `SDFShape` describes a shape from planes, spheres, boxes, rounded boxes, capsules and tori with
union, intersection, subtraction, smooth union, translation, rotation and uniform scale (validating makers, at most 256
nodes and depth 32, refusals as `SDFError` with `r2-f11.*` codes); it gives the signed distance, the normal and
containment on the CPU — the proxy that decides outcomes — and `glslFunction(name:)` emits the same description for
the shader. `SDFMarch` sphere-traces a `Ray3` (conservative or fast, neither skips a surface), `SDFVolume` samples an
n³ grid with a replayable digest, `SDFDocument` stores a description (schema 1). Rules:
[docs/architecture/sdf-proxies.md](../../docs/architecture/sdf-proxies.md).

## Colour accessibility (feature 210, R02-F10)

VisualCoreParameters: `PerceptualColor` (sRGB ↔ linear ↔ OKLab ↔ OKLCh, relative luminance, WCAG `contrastRatio`, ΔE_OK
`difference`, `rotateHue` keeping lightness with a 24-step chroma bisection back into gamut, `outline(for:on:)`),
`ColorVisionCondition` (Machado 2009 protanopia, deuteranopia, tritanopia; achromatopsia), `PaletteSeparation` (pairs
closer than ΔE_OK 0.08 under any condition), `ColorVisionPresets` (three original six-colour palettes that pass it), and
coded states with a non-colour clue: `ClueShape` × `CluePattern` (8 × 4), `CodedState`, `CodedStateSet` (refusals with
`ColorAccessError` and `r2-f10.*` reason codes) and the CPU drawing reference `ClueReference`. VisualCoreSimulation:
`ColorVisionChoice` and `AccessibilityPreferences.colorVision` (older data decodes as `standard`). Rules:
[docs/architecture/color-accessibility.md](../../docs/architecture/color-accessibility.md).

## Instance order and beam profile (feature 209, R02-F09)

`InstanceOrder.backToFront(depths:)` (VisualCoreScenes) orders translucent instances by view-space z, farthest first,
ties in submission order, and refuses a non-finite depth with `MeshError.invalidInput`. `BeamProfile` is the CPU
reference of a beam's cross-section: `falloff(r)` = exp(−4 r²) for r ≤ 1 and 0 beyond, `distanceToSegment` and
`coverage(point:a:b:width:)`; a beam whose ends coincide is a round point. `BeamRenderer` and `InstancedMeshRenderer`
in VisualCoreRendering use them.

## Curves, ribbons and tubes (feature 208, R02-F08)

VisualCoreScenes builds curves from code: `CubicBezierChain` and centripetal `CatmullRomSpline` (open or closed),
`CurveSampler.sample` (samples within a tolerance, dense where the curve bends, with arc length),
`CurveFrames.parallelTransport` (frames that do not twist, closing on loops, defined through cusps and reversals),
`Mesh.ribbon` and `Mesh.tube(samples:)` (texture coordinate along the curve in world units, continuous across closed
seams; tiled values above 1 are reported by the validator's 0…1 rule, which applies to atlased meshes) and
`Mesh.merged`, so the existing `MeshRenderer` draws many curves in one call.
`Mesh.strip` (R03-G04-04) is a closed, capped tube of elliptical section whose flat side faces a given up direction,
with ring i centred exactly on path point i; Harmonic Archipelago's membranes are strips through the walkway samples.
The scene compilers' shared text and placement helpers (R03-G05-04) are `MeshError.summary`, `BatchPlanError.summary`
and `MeshReport.firstLine` (`SceneMeshText.swift`), `MeshBounds.sphere(enclosing:)` (the box midpoint and the largest
distance from it) and `Mesh.laidFlat()` ((x, y, z) → (x, z, −y), a quarter turn about +x that keeps the winding); the
five round-three scene compilers use them instead of private copies.
The scene part builder (R03-G06-04) is `SceneMeshBuild.meshed` and `SceneMeshBuild.closed` (`SceneMeshBuild.swift`):
a mesh error or a failed closed validation becomes the game's `.mesh(part:reason:)` through `SceneMeshFailure`, whose
one requirement a game's enum case satisfies. `MeshOutline.annularSector` is the outline of a ring sector (outer arc,
then inner arc back, counter-clockwise; a pie slice when the inner radius is 0), and `Mesh.flatPrism` extrudes an
outline, lays it flat and moves it into place. Gradient Locksmith's rings of blocks and gear teeth are built from them,
and the five earlier round-three scene compilers forward their private copies to them.
`MeshOutline.polar(radii:samples:from:)` (R03-G09-04, `MeshOutline+Polar.swift`) is a closed star-shaped outline with
one radius per equally spaced spoke plus a turn and `samples` points per spoke whose radius moves linearly in angle;
the spoke points are exact. Polar Waveglass's disk and rim use it, and Harmonic Archipelago's crown adopts it with one
sample per vertex, bit for bit.
`MinimumSpan.widened(low:high:minimumLength:)` (R03-G10-04, `MinimumSpan.swift`) widens an interval about its middle
to a minimum length, and `Mesh.dialMark(at:adjustable:…)` (`MeshPlacement+DialMark.swift`) is a dial mark: a sphere
when the dial is adjustable, a bevelled cube when it is fixed. Standing Wave Garden's sockets, thorn bands and mode
marks use them, and Polar Waveglass's gate posts, shard bands and dial marks adopt them bit for bit.
`Mesh.sectorRing(around:inner:outer:heights:share:firstSpoke:steps:)` (R03-G16-04, `MeshPlacement+SectorRing.swift`)
is a ring of closed annular-sector prisms, one per spoke, with sector 0 pointing north and the sectors running clockwise
seen from above; Color Vaults' gate rings use it, and Gradient Locksmith's wheel blocks and teeth adopt it bit for bit.
`MeshOutline.hueGlyph(_:circumradius:)` (R03-G17-04, `MeshOutline+HueGlyph.swift`) is the counter-clockwise outline
of a hue glyph's shape (circle 12-gon, triangle, square or diamond) at a circumradius; Color Vaults' beacons adopt it
bit for bit, and Photon Orchard's badges use it.
`MeshOutline.glyphShape(_:circumradius:)` (R03-G19-04, `MeshOutline+HueGlyph.swift`) is the same four colour-free
glyph outlines keyed by a shape index alone (any other index is the diamond); `hueGlyph` forwards to it bit for bit,
and Pendulum Timeglass's badges, dials and tags use it.
`MeshOutline.star(points:outer:inner:)` (R03-G22-04, `MeshOutline+Star.swift`) is the closed outline of a star whose
corners alternate between two radii; Photon Orchard's leaves and Color Vaults' dark beacons forward to it bit for bit,
and Moire Observatory's star caps are built with it.
`LatticeLayout.cellCentre(_:size:lift:)` and `LatticeLayout.bed(size:margin:thickness:)` (R03-G18-04,
`LatticeLayout.swift`) centre a cell of an integer lattice and build the flat bed under it; Wavefront Weaver's scene
places its lattice with it, and Photon Orchard's `cellCentre(_:_:)` and ground slab forward to it bit for bit.
`Mesh.beads(at:shapes:)` (R03-G21-04, `MeshPlacement+Beads.swift`) merges a stack or trail of small marks, each a
`BeadShape` (sphere, bevelled cube or flat badge), into one mesh in index order; Pendulum Timeglass's echo stacks forward
to it bit for bit, and Phase Garden's bloom trails are built with it.
`SpokeLayout.point(around:radius:spoke:of:y:)` (R03-G21-04, `SpokeLayout.swift`) is the point on one of n equal spokes
around a centre, spoke 0 north and clockwise seen from above as in `Mesh.sectorRing`; Pendulum Timeglass's dial pointer
forwards to it bit for bit, and Phase Garden places every spoke with it.
The detail-row fallback (R03-G06-04, convergence) is `SceneRowPlan.firstFitting` (`SceneRowPlan.swift`): it plans
one opaque identity-model draw item per part, steps to the next coarser row while the plan is over budget, and reports
through `SceneBudgetFailure` (the game's `.budget(tier:vertices:)` on the last row, `.mesh(part: "scene", reason:)` for
any other plan error); all six round-three scene compilers use it instead of their own loops.
The closed band of revolution (R03-G07-04) is `Mesh.band(inner:outer:bottom:top:segments:)` (`MeshPlacement.swift`):
the rectangle inner … outer × bottom … top revolved about +y, a solid cylinder when the inner radius is 0 and a thick
ring otherwise (its profile repeats its first point so the last ring meets the first). Bessel Fountain builds its rim,
crown sleeves, lid slabs, emitter plinths, columns and level discs from it.

The per-vertex part code (R03-G06-05) is `VertexCode` (`VertexCode.swift`): `coded(_:runs:scale:)` copies a merged
mesh and writes uv.x = code ÷ scale for consecutive runs of vertices (`VertexCodeRun(count:code:)`; scale 2 … 256,
counts adding up to the vertex count, refusals `VertexCodeError.runs(reason:)` "scale", "count", "code", "total",
"uvs"); `code(uvx:scale:)` decodes by rounding and clamping (non-finite → 0); `cappedTube(_:start:points:sides:)`
sets a capped tube's two cap fans to arc fraction 0 and 1. `vc/code.glsl`'s `vc_vertexCode` is its GPU twin, equal at
every code of scales 8, 16 and 64 on both runtimes. Color Alchemy Spires' disc codes and beam caps and Gradient
Locksmith's block, peg and belt codes use it. Contract:
[look.md](../../specs/r03-g06-05-glsl-lighting-and-post-processing-v/contracts/look.md).

Since the R03-G06-05 convergence the lit games also share five small pieces that Color Alchemy Spires and Gradient
Locksmith each held: `LookConstant` with `LookEncoding.constantsLine(_:)` (the "constants" line of a look digest),
`LitLight.refusal(_:keyLight:ambientSky:ambientGround:)` (the "light.<field>" name and value of a refused light),
`RadialGradient.firstChannel(above:prefix:)` (the "backdrop.inner.r" … "backdrop.outer.b" brightness check),
`Mesh.subMesh(triangles:)` and `Mesh.screenQuad` (`MeshSelection.swift`), and
`ProjectedCoverage.meanColour(rgba:decode:)`. Both games' look digests and stills were unchanged by the adoption.
A second round lifted the glass terms into `GlassShading` (VisualCoreShaderSource: `facing`, `rim`, `film` and
`tint`) and the wrapping hue lookup into `HueWheel.linear(wrapping:)` (any integer hue, taken modulo the wheel's
step count); again both games' digests and stills stayed the same. A third round added
`GlassShading.colour(...)` (the uncapped glass composition, GPU twin `vc_glassColour` in `vc/glass.glsl`),
`VertexCode.uncoded(_:)` (a part drawn with code 0 when its coding is refused) and
`RadialGradientError.prefixed(_:)` (the "backdrop.<field>" refusal of a look). A fourth added
`RadialGradient.encodingFields` (the backdrop's part of a look tier line, beside `LitLight.encodingFields`).

## Numerical foundations (feature 203, R02-F03)

Time and randomness reuse `FixedStepClock`, `SceneClock`, `SplitMix64` and `SeededRandom` unchanged; their output and
every committed scenario digest stay the same. Added (all pure, value types or caseless enums):
`SeedDerivation` (VisualCoreSimulation) derives independent sub-seeds from a seed and a label or an index (SplitMix64
finalizer and FNV-1a-64); `SeededRandom(seed:label:)` and `SeededRandom(seed:index:)` start such a stream.
`SeededRandom.index(below:)`, `shuffle(_:)`, `shuffled(_:)`, `pick(_:)` and `weightedIndex(_:)` are owned algorithms
with a fixed draw count (one draw per random index), so results never change with the toolchain; they report bad input
with `RandomChoiceError`. `SeededRandom.state` and `SeededRandom(restoring:)` save and resume a generator
(`SeededRandom.State`, version 1, hexadecimal words; `RandomStateError` refuses other versions, malformed words and the
all-zero state). `ShaderHash` (VisualCoreMath) computes on the CPU exactly what `vc/hash.glsl` computes (`vc_pcg`
matches the GPU bit for bit; the float hashes lie in [0, 1]). `NumericHygiene` provides `finite(_:or:)`,
`normalizedAngle(_:)` ([−π, π)), `wrapped(_:modulus:)` ([0, modulus)) and `quantized(_:step:)` (`NumericError`). The rules
and conventions are in `docs/architecture/determinism.md`.

## Camera rails and comfort (feature 054, A07-P01)

`CameraRail` (VisualCoreMath) is a closed centripetal Catmull–Rom loop through at least four control points, sampled
into an arc-length table so equal travelled distances are equal lengths; `pose(at:)` wraps the distance and returns a
level frame (right = direction × world up), so the horizon never tilts and the frame is identical at the wrap point.
Rails whose direction comes within 30° of vertical are refused. `orbitCamera(at:fovY:near:far:)` expresses a pose as an
`OrbitCamera`, so existing drawing passes can fly a rail. `ComfortLimits` caps speed, acceleration, turn rate, sway and
roll (`.standard`, `.reducedMotion`); `RailFlight` eases speed toward a target within the limits, caps a time step at
0.1 s and ignores invalid ones. `OriginRebase` snaps an origin to a 1,024-unit grid near the camera, so positions far
along a journey are drawn relative to it in single precision without losing accuracy.

## Clock source (feature 131, A18-P01)

`SystemClock.now` (VisualCoreExperience) is the only reader of the wall clock in production; tests and replays inject
`FixedClock`, and nothing adds an offset. `TimeChangeMonitor(center:names:handler:)` observes a `NotificationCenter`
and calls its handler once per posted notification, synchronously, with the notification's `TimeChangeKind`; `start()`
twice observes once, and `stop()` or deinitialization ends the observation. `foundationNames` covers the system time
zone, the current locale and the calendar day; `TimeChangeMonitor.applicationNames` (VisualCoreExperienceHost, UIKit)
adds `UIApplication.significantTimeChangeNotification` and `willEnterForegroundNotification`, so every kind is mapped
once. Contract: [clock.md](../../specs/131-ac-p01-clock-a11y/contracts/clock.md).

## Benchmark timing sources (feature 175, A24-P03)

The renderer's facts reach a presenter as `ResourceRegistry.renderCapabilities`, and GPU frame times come only from
`GPUFrameTimer` (both in VisualCoreRendering) where `GL_EXT_disjoint_timer_query` is offered; without it no GPU time is
reported.

## Pictures as pass inputs (feature 183, A25-P04)

A picture decoded on the CPU becomes a pass input through `RenderTarget.upload(rgba:)` (VisualCoreRendering), one byte
per channel; the experience keeps the bytes to upload them again after a context loss.

## Mesh placement and loop periods (R03-G02-04)

VisualCoreScenes places closed primitives in world space: `Mesh.sphere(centre:radius:segments:budget:)`,
`Mesh.capsule(from:to:radius:segments:minimumLength:budget:)` (a sphere at the midpoint when the axis is shorter than
`minimumLength`), `Mesh.translated(by:)` and `Mesh.orthonormalFrame(_:)` (two unit vectors perpendicular to an axis).
VisualCoreMath's `LoopPeriod.minimal(_:)` gives the shortest period of a cyclic sample list, so a closed path that
repeats its loop is drawn once and stays manifold. Contract:
[scene.md](../../specs/r03-g02-04-procedural-geometry-scene-compiler/contracts/scene.md).

## Projected coverage (R03-G03-04)

VisualCoreScenes' `ProjectedCoverage` is the CPU mask of the cells that a list of meshes covers under one
view-projection (`mask(_:viewProjection:size:)`, 1 … 4,096 cells a side, rows top down like `StillImage`): a cell is
set when its centre lies inside a projected triangle, edges included, either winding; triangles with a vertex at clip
w ≤ 1e-9 or a doubled area ≤ 1e-12 are skipped. `dilated(radius:)` and `eroded(radius:)` (cells outside count as
unset) run separably in O(size²); `ratios(lit:)` gives the still measure (drawn: covered cells with a lit cell within
1; stray: lit cells outside the mask grown by 1). Ripple Clockwork, Harmonic Helix and Prism Symphony check their
stills against it. Contract:
[scene.md](../../specs/r03-g03-04-procedural-geometry-scene-compiler/contracts/scene.md).

## Frame-time governor and base lighting (R03-G02-05)

VisualCoreDiagnostics' `FrameTimeGovernor` steps a quality level from frame intervals: one level down after 30 frames
over the budget (default 1/60 s), one up after 120 frames under 0.7 × budget, a cooldown of 30 frames, non-finite or
negative intervals ignored, `FrameTimeGovernorError` for an invalid level count, level or budget.
VisualCoreShaderSource's `LitShading` is the CPU twin of `vc/lighting.glsl` (hemisphere ambient, Lambert key light,
Blinn–Phong specular, Rec. 709 luminance cap, sRGB encoding) with a validated `LitLight`; lit experiences shade on it
and prove GPU parity within 2/255. VisualCoreEffectsGraph's `EffectGraphDescription.passThrough` is the one-copy
graph an `EffectScene` holds while its effects are bypassed. Contract:
[look.md](../../specs/r03-g02-05-glsl-lighting-and-post-processing-v/contracts/look.md).

## Glow setting and hue wheel (R03-G03-05)

VisualCoreEffectsGraph's `GlowSetting` validates one glow look (threshold, knee, intensity up to `intensityCap` 1.5,
radius, quality, `softStartAbove`; `GlowSettingError.range(field:value:)` names the first bad field) and builds its
emissive graph with `graph(reduceFlashing:)`: Reduce Flashing halves the intensity and appends the `flashLimit` pass.
VisualCoreParameters' `HueWheel` places a cyclic hue scale on the perceptual colour wheel (`z12` is the twelve-step
wheel; `angle(step:)`, `linear(step:)` and `uniforms` for the shader, `HueWheelError` for bad steps or ranges);
`vc/hue.glsl`'s `vc_hueWheel` is its GPU twin. Prism Symphony colours its voices with both. Contract:
[look.md](../../specs/r03-g03-05-glsl-lighting-and-post-processing-v/contracts/look.md).

## Look encoding and travelling wave (R03-G04-05)

VisualCoreMath's `FieldRangeCheck` (`firstNonFinite`, `firstOutOfRange`, `firstRefusal`) finds the first refused
named value in list order, a non-finite value before any out-of-range one. The four round-three looks and `GlowSetting`
use it, so VisualCoreEffectsGraph now depends on VisualCoreMath (pure and acyclic). Ripple Clockwork's `ClockGlow` is
checked by `GlowSetting` and draws its graph.

VisualCoreMath's `LookEncoding` is the canonical text of a look table: `number(_:)` writes a Double as `%.17g` (C
locale; "nan", "inf", "-inf" for non-finite values), `vector(_:)` three numbers, `line(_:)` fields joined by one space
and an LF, and `digest(_:)` the SHA-256 (`StableHash.sha256Hex`) of the joined lines. VisualCoreParameters'
`TravellingWave.gain(core:wave:length:rhythm:position:beat:period:)` is the beat-driven gain core · (1 + wave ·
sin(2π fract(position ÷ length − b ÷ P)) + rhythm · sin(2π b ÷ P)), b = beat mod P, with `maxStep` its per-beat bound
at a fixed position; `vc/wave.glsl`'s `vc_travellingGain` is its GPU twin. No clock, no randomness. Harmonic
Archipelago's look uses both. Contract:
[look.md](../../specs/r03-g04-05-glsl-lighting-and-post-processing-v/contracts/look.md).

VisualCoreShaderSource's `GLSLLiteral` writes the numbers a shader source interpolates from Swift constants:
`float(_:)` is Swift's shortest round-trip text with ".0" added when it has no point or exponent ("0.0" for a
non-finite value), `vec3(_:)` three of them in `vec3(…)`. Harmonic Archipelago, Prism Symphony, Ripple Clockwork and
Harmonic Helix build their shaders with it (their copies removed, every shader pin and golden frame unchanged).

`LitShading.fitted(_:)` (VisualCoreShaderSource) is the luminance-preserving fit of a linear colour: negative channels
to 0, and above 1 a mix towards its own grey until the largest channel is 1, keeping luminance and hue.
`TravellingWave.reducedBeat(_:period:)` (VisualCoreParameters) is the beat a shader receives, in 0 … period − 1. Both
were lifted from Prism Symphony and Harmonic Archipelago (R03-G04-05) with every look digest unchanged.

## Levelled colour and translucent draw order (R03-G17-05)

`LitShading.levelled(_:luminance:)` (VisualCoreShaderSource) scales a linear colour to a given relative luminance,
`colour / Y(colour) * luminance`, so hues of unequal luminance glow equally; a colour with Y ≤ 0 gives zero and a NaN
propagates. Its GPU twin is `vc_litLevelled` of `vc/level.glsl` (VisualCoreRendering). Contract:
[level.md](../../specs/r03-g17-05-glsl-lighting-and-post-processing-v/contracts/level.md).

`SphereFraming.farToNear(_:eye:)` (VisualCoreScenes) gives the indices of part centres by falling distance from the eye,
ties by rising index and non-finite centres first: the order in which a caller hands translucent parts to
`LitPartDrawing`, whose `translucentClasses` (VisualCoreRendering) sorts nothing itself. Contract:
[translucent.md](../../specs/r03-g17-05-glsl-lighting-and-post-processing-v/contracts/translucent.md).

## Tick blend (R03-G19-05)

VisualCoreParameters' `TickBlend(from:to:frame:length:)` is the present τ between two adjacent ticks while a step plays:
`tau` is `lower` + `progress`, and `progress` is the shared `ease(frame ÷ length, .sine, .inOut)`, exactly 0 at the
lower tick and exactly 1 at the upper one. The initialiser stores the lower tick and mirrors a backward frame j as
`length` − j, so a step forward and the step back build equal values and draw the same frames in reverse, bit for bit; a
blend written from the direction of travel differs in the last bits. It returns nil for ticks that are not adjacent and
for a frame outside 0 … `length`: the caller then cuts to the end tick. `restingTick` names the tick at either end of
the step. O(1), no clock and no state. There is no GLSL form: a shader receives τ and the values derived from it as
uniforms. Pendulum Timeglass moves its pendulums with it. Contract:
[tick-blend.md](../../specs/r03-g19-05-glsl-lighting-and-post-processing-v/contracts/tick-blend.md).

`TickBlend.windowShare(_:from:to:)` gives the part of a step's share that falls into a window, clamp((share − from) ÷
(to − from), 0, 1), so one step can play several movements one after another; an empty or reversed window is a cut and a
non-finite input gives 0. Contract:
[window-share.md](../../specs/r03-g22-05-glsl-lighting-and-post-processing-v/contracts/window-share.md).

## Drawn-state pacer (R03-G18-06)

VisualCoreParameters' `DrawnStatePacer<State>(spacing: 10)` keeps two changes of a drawn picture at least `spacing`
frames apart, so nothing on screen changes more than six times in 60 frames. The caller asks once per drawn frame with
`state(at:wanted:)` and says what it wants now: the first state is drawn at once, the newest wanted state wins, a return
to the drawn state changes nothing, and after the last request the wanted state is drawn at most `spacing` frames later.
`isReady(at:)` changes nothing and tells a replay when its next step would be drawn; `record(_:at:)` notes a frame of a
blend that the caller drew itself. A lower frame number starts the count afresh. O(1), frame numbers only, no clock. The
interval is a limit on changes, not a proof about flashes: a game still counts the flashes of its own picture. First
users: Wavefront Weaver and Photon Orchard. Contract:
[shared.md](../../specs/r03-g18-06-touch-and-spatial-interaction/contracts/shared.md).

## Tick pacer (R03-G19-06)

VisualCoreParameters' `TickPacer<Content>(turnRest: 6, cutGap: 10)` paces a picture with a time axis over one
`DrawnStatePacer`. The caller asks once per drawn frame with `picture(at:wanted:stepLength:)` for a `TickState` (content
and tick). The next or previous tick of the same content is a played step, `.step(from:to:frame:length:)`, whose frames
`TickBlend` turns into a blend; everything else is a `.cut` at least `cutGap` frames after the last change. Steps in one
direction join without a pause; a step that turns back, or follows a cut, rests `turnRest` frames first. A step length
below 16 (Reduce Motion passes 0) is a cut. Nothing is queued: the newest wanted state wins, and a falling frame number
never draws it at once. O(1), frame numbers only, no clock; at most 60 frames a second, which the presenter keeps. The
flashes of its own picture are still counted by each game. First user: Pendulum Timeglass. Contract:
[shared.md](../../specs/r03-g19-06-touch-and-spatial-interaction/contracts/shared.md).

## Blend pacer (R03-G23-06)

VisualCoreParameters' `BlendPacer<Picture>(blendGap:cutGap:)` paces a picture that may cut or blend from one state to
the next. The caller asks once per drawn frame with `paint(at:wanted:length:next:)` and gets a `BlendPaint`: `.hold`,
`.cut(picture)` or `.blend(from:to:frame:length:)`. `shown` is the picture at rest or the end of the running blend.

| State | Answer |
|---|---|
| first call | a cut to the wanted picture |
| a blend runs | its next frame, whatever is wanted, with the length it began with |
| a blend is over | a cut to its end once, or directly the next start when its gap is over |
| nothing new is wanted, or the gap is not over | hold |
| the gap is over | `next(shown, wanted)` names the picture to go to and whether it may blend; a length of 0 cuts |
| the frame number falls back | a running blend ends as a cut to its end; else hold; the gap counts anew |

`blendGap` counts from a blend's start and `cutGap` from a cut; after a blend the later of gap and length decides. The
newest wish wins and nothing is queued. O(1), frame numbers only, no clock. Which gaps are safe depends on the picture,
so each game counts the flashes of its own: Moire Observatory plans 16 and 16, Aurora Geode 36 and 16. Contract:
[interaction.md](../../specs/r03-g23-06-touch-and-spatial-interaction/contracts/interaction.md).

## Ghost trail (R03-G20-05)

VisualCoreShaderSource's `GhostTrail` weighs a stack of echoes, one per tick, around a real-valued present:
`weight(age:life:curve:ghostFloor:opacity:)` is min(1, ghostFloor + (1 − ghostFloor) · fade · opacity) with the shared
`SurfaceShading.ghostFade`, so an echo fades with its distance from the present and never vanishes;
`presence(tick:present:)` is 1 on the present and 0 one tick away, `past(tick:present:)` 0 at the present and
1 from one tick before it. `tick(at:origin:pitch:)` finds the tick of a vertex from one scalar of the caller's choice
(an axis or a computed radius) and gives −1 where there is none. O(1), one power for a weight, no clock and no state.
The GPU twin is `vc/ghosttrail.glsl` (`vc_ghostWeight` and its companions, VisualCoreRendering). Pendulum Timeglass and
Time-Lock Labyrinth draw their echoes with it. Contract:
[ghost-trail.md](../../specs/r03-g20-05-glsl-lighting-and-post-processing-v/contracts/ghost-trail.md).

## Radial gradient and flash counter (R03-G05-05)

VisualCoreParameters' `RadialGradient(inner:outer:radius:falloff:)` is a validated backdrop gradient: `color(at:)` is
mix(inner, outer, clamp(q ÷ radius, 0, 1)^falloff), a non-finite q counting as 0, and `uniforms` carries the Float
values for a shader. The init refuses non-finite or out-of-range channels (0 … 1), radius ≤ 0 and falloff ≤ 0 with
`RadialGradientError.range(field:value:)`, fields checked in the order inner r g b, outer r g b, radius, falloff.
`vc/radial.glsl`'s `vc_radialGradient` is its GPU twin. Color Alchemy Spires' backdrop uses it.

VisualCoreTestSupport's `FlashCounter` is the test-only photosensitivity count of a luminance series: `flashes` counts
opposing swings of at least `swing` (0.1) whose darker end is below `darker` (0.8), two counted swings making one
flash; `mostInWindow` is the most flashes in any `window` (60) consecutive frames; `regionMeans` and
`linearLuminance` turn RGBA frames into per-region linear luminance. The lit still tests of Prism Symphony, Ripple
Clockwork, Harmonic Helix and Harmonic Archipelago forward to it (their copies removed). Contract:
[look.md](../../specs/r03-g05-05-glsl-lighting-and-post-processing-v/contracts/look.md).

## Look encoding, light planes, parity tables and coverage layers (R03-G05-05)

The convergence of R03-G05-05 lifted what the lit round-three games repeated. `LitLight.encodingFields` (12 fields:
key x y z, key intensity, sky r g b, ground r g b, specular power and intensity) and `GlowSetting.encodingFields(_:)`
(threshold, knee, intensity, radius, quality, or `GlowSetting.noneField` "none") give a look line the same text it
had; `GlowSettingError.prefixed(_:)` maps a glow refusal to `("glow.<field>", value)`. Color Alchemy Spires, Harmonic
Archipelago, Prism Symphony and Ripple Clockwork use them with every look digest unchanged.

VisualCoreTestSupport adds `LightPlane` (`normalized(_:zeroBelow:)`, `cross`, `perpendicular(to:zeroBelow:)`,
`inPlane(_:_:angle:)`, `gridAngle(_:span:count:)`, `inUnitRange`, `isFinite`), the light-plane sweep helpers of the five
look tests, and `ParityGrid.byte(_:)`, `ParityGrid.expectedTable(grid:_:)` (cy outer, cx inner) and
`ParityGrid.glslCellPreamble(grid:)`, the CPU table and GLSL cell preamble of every look parity test.
`HueReading.hue(_:)` (HSV hue 0 ..< 360, nil for a grey within `greySpan`) and `HueReading.distance(_:_:)` (0 … 180)
read the hues of the lit still and input tests of Prism Symphony, Ripple Clockwork and Harmonic Helix
(T-R03G0505-045). VisualCoreScenes
adds `ProjectedCoverage.depth(_:)`, `union(_:size:)`, `exclusive(depth:erode:)`, `background(margin:)` and
`glowBand(source:parts:bandRadius:farRadius:farAllowed:glowing:plain:)`, which returns a `GlowBandStatistic` (gain,
band, far, farCount): the still masks and the glow-band statistic of the five lit still tests. Contract:
[look.md](../../specs/r03-g05-05-glsl-lighting-and-post-processing-v/contracts/look.md).

## Height ramp (R03-G07-05)

VisualCoreScenes' `MeshHeightRamp` writes the normalised height of every vertex along an axis into uv.x, for looks
that colour a surface by its height. `ramp(_:plane:scale:)` is (s + 1) ÷ 2 with s = clamp((value − plane) ÷ scale,
−1, 1); a scale that is ≤ 0 or non-finite, or a NaN height, gives 0.5, never NaN. `ramped(_:axis:plane:scale:)`
returns a copy of a mesh with uv.x set from h = p · axis for each position, uv.y, positions, normals and indices kept
(one uv per position). For the axes (0, 0, 1) and (0, 1, 0) the result is bit-equal to the inline loop it replaces.
Ripple Clockwork's sheet uses it with its scene digests and lit stills' SHA-256 unchanged, and Bessel Fountain ramps
its fountain sheet over the level's reach. Contract:
[look.md](../../specs/r03-g07-05-glsl-lighting-and-post-processing-v/contracts/look.md).

## Stepped controls and sphere framing (R03-G02-06)

VisualCoreScenes holds the pieces every dial-and-orbit game shares: `SteppedDrag.steps(travel:stepTravel:limit:)`
(round half away from zero, clamped, 0 for non-finite input), `ScreenAxis.direction` (the on-screen direction of a
world axis with foreshortening), `RingTwist` (the signed tangential travel of a finger around a projected ring, nil
when the ring is edge-on, too small or behind the camera), `SceneKeyModifiers`, `SceneKeyInput`,
`SceneKeyBinding<Command>`, `SceneAnnouncements`, `SceneElement.grown(minimum:viewport:)` (accessibility frames grown
to the touch target inside the viewport), `GestureDeclaration.sceneDefaults`, `CameraGestureMap.standard` and
`kind(ofDeclaration:)`, and `PickShape.curve(_:closed:radius:)`. `SphereFraming` gives the authored camera, the orbit
limits and the orbit camera of a bounding sphere. Contract:
[interaction.md](../../specs/r03-g02-06-touch-and-spatial-interaction/contracts/interaction.md).

**Twist control flow** (`VisualCoreScenes`, R03-G03-06, 2026-12-04): `TwistControlGesture<Control>` is the one pointer
flow of a dial-and-orbit game, over `GestureDeclaration.sceneDefaults`. The first touch-down of a gesture asks the game
once for a `TwistTarget` (`.control(_:twist:limit:)`, `.selectable`, `.blocker`, `.empty`), and the flow answers with
`TwistGestureEvent`s (select, pending, commit, blocked, discardPending, clearSelection, explain) and moves its
`BoundedOrbit`. A tap selects; a drag on a control pends signed steps (`RingTwist` travel through `SteppedDrag`,
restated on every move) and commits once on release when not 0; a drag on a fixed control (limit ≤ 0) sends `.blocked`
once and then orbits; other drags orbit at π/600 rad per point, a pinch zooms within the limits, and a double tap on
empty space resets the view. `time(now:)` advances the tap timeouts, `cancel()` discards a pending step, `resetView()`
restores the authored camera and `makeInert()` quiets a press or twist until every pointer lifts. No clock, no
randomness, no UIKit. Ripple Clockwork and Prism Symphony both run on it (Ripple's interaction digest unchanged).
`ScenePicker.nearestProjectedMesh(touch:viewport:viewProjection:among:radius:eligible:)` is the screen fallback for mesh
pickables: a `ScenePicker.MeshScreenHit` with the id, the screen distance and the world point of the projected triangle
nearest a touch within the radius (ties to the lower id). Prism Symphony picks its glass and rings through it. Contract:
[interaction.md](../../specs/r03-g03-06-touch-and-spatial-interaction/contracts/interaction.md).

**Applied count** (`VisualCoreScenes`, R03-G04-06, 2026-12-04): `SteppedCommit.resolve(current:count:places:)` turns
a pending count of places on a control with `places` values into the one action it costs: `.step(±1)` for one place,
`.set(index:)` to the wrapped place ((current + k) mod places) otherwise, the count clamped to ±(places − 1) first;
nil for 0, fewer than two places or a current place outside the range. Pure Int arithmetic. Prism Symphony (turn or
set a prism, interaction digest unchanged) and Harmonic Archipelago (tune or set a mode or phase) apply their
gestures, keys and accessibility adjustments through it. Contract:
[interaction.md](../../specs/r03-g04-06-touch-and-spatial-interaction/contracts/interaction.md).

**Carry flow, selection highlight and input ranges** (`VisualCoreScenes`, R03-G05-06, 2026-12-05):
`CarryGesture<Source, Target>` is the sibling of the twist flow for games that move a thing from one place to another.
Over the same `GestureDeclaration.sceneDefaults` and `BoundedOrbit`, the first touch-down asks the game once for a
`CarryTarget` (`.source`, `.blockedSource`, `.selectable`, `.blocker`, `.empty`). A drag from a source past 10 points
carries it: every move asks the game for the drop target under the finger and reports `.hover` only when it changes;
release reports one `.drop(source, target)` over a target and `.cancelCarry` otherwise. A second finger, a cancelled
touch or `cancel()` ends a carry with `.cancelCarry` and the pinch takes the camera; a blocked source reports `.blocked`
once and orbits. Taps select or clear, a double tap on empty space resets the view. `SelectionHighlight<Key>` holds the
one highlighted key and its strength (`strength(_:)`: 0 for a non-finite or non-positive gain, else min(gain, 1);
`cap` 0.40, the luminance cap of a highlighted non-emissive part). `SceneInputRanges` holds the shared input-setting
ranges (step travel 8 … 64 points, touch radius 22 … 44 points, highlight gain 0 … 1) and `check(_:in:)` (finite and
inside). Color Alchemy Spires carries its discs through the flow; Prism Symphony, Ripple Clockwork, Harmonic
Archipelago and Harmonic Helix take their clamps and ranges from the shared pieces. Contract:
[interaction.md](../../specs/r03-g05-06-touch-and-spatial-interaction/contracts/interaction.md).

**Carry session** (`VisualCoreScenes`, R03-G18-06, 2026-12-27): `CarrySession<Source, Target>` holds what a carry game
keeps round `CarryGesture`: the pointers down, the carryable source of the touch, the carry with its hover, and the flag
that the rest of a touch sends nothing. One event runs `beginsTouch(_:)` (with `reframe(framer:viewport:)`),
`handle(_:viewport:usable:ended:target:dropTarget:)`, the game's own handling of the events, then `settle()`. `forget()`
ends a carry before a command or on another level: the release then gives no drop and no selection, while a camera drag
goes on. Color Alchemy Spires and Wavefront Weaver use it. `SceneAnnouncements.finished` is the text after a solved level
whose rules refuse undo and restart. Contract:
[shared.md](../../specs/r03-g18-06-touch-and-spatial-interaction/contracts/shared.md).

**Tick scrub** (`VisualCoreScenes`, R03-G19-06, 2026-12-27): `TickScrub(start:last:)` turns the signed steps of a drag
along a time axis into a tick between 0 and `last`. The steps stay unclamped, so a drag that went too far comes back the
same way; `moved(_:by:last:)` is the same clamp for a key. `TickScrubSession(tick:last:)` keeps what a controller needs
round it: the wanted tick, the scrub in progress (`move(to:)`, `keep()`, `discard()`), `show(_:)` for a tick that a key
or a tap names, and `endForCommand(isTouched:)`, after which the rest of the touch sends nothing until `touchBegan()`.
First user: Pendulum Timeglass. Contract:
[shared.md](../../specs/r03-g19-06-touch-and-spatial-interaction/contracts/shared.md).

**Ring-twist camera form and the twist-control lifts** (`VisualCoreScenes`, R03-G06-06, 2026-12-05): eight bodies
that the round-three twist-control games each repeated now live once. `RingTwist.init?(centre:axis:radius:camera:
viewport:minimumExtent:)` builds the ring from a camera and a viewport (nil when the projected ring is smaller than
`minimumExtent`) and `usable(at:touchRadius:)` says whether a touch lies close enough to the ring to turn it.
`SteppedCommit.wrap(_:places:)` wraps a signed place count into 0 ..< places. `SceneSelectionCycle.next(in:current:
forward:)` and `next(count:current:forward:)` step a keyboard or VoiceOver selection forward or back with wrap-around.
`SceneAnnouncements.levelEnded(failed:)` is the shared end-of-level sentence. `SceneInputRanges.firstRefusal(_:)`
names the first out-of-range input setting in field order. `ScenePicker.touchPick(…fallbackEligible:)` and
`touchHit(…)` pick by depth inside the touch radius and fall back to the mesh only for eligible parts, returning the
id, the point and whether the fallback was used. `ScenePickCache` keeps the pickables of
the last snapshot by a key, so repeated touches on one scene cut its meshes once, and `Pickable.wholeMeshes(_:)`
(R03-G16-06) gives every part as one whole mesh for a snapshot that must only block; Polar Waveglass and Color Vaults
use both. `SphereFraming.reframed(_:centre:radius:aspect:)` keeps a user's
orbit while the aspect changes. `SelectionHighlight.raisedCap(_:)` lifts a class cap to leave room for the highlight,
and `covered(strength:want:code:)` says whether a vertex code is covered (want rounded to the nearest whole; a negative
want covers the whole part); its GLSL twin is `vc_highlightCovered` in VisualCoreRendering. Prism Symphony, Ripple
Clockwork, Harmonic Archipelago, Harmonic Helix and Color Alchemy Spires delegate to them with every interaction digest
and probe unchanged, and Gradient Locksmith is built on them. Contract:
[interaction.md](../../specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md).

**Twist session, sphere framer, history commands and input-test kit** (`VisualCoreScenes`, R03-G06-06 convergence,
2026-12-05): `TwistControlSession<ID>` holds what a twist-control game's interaction kept beside its
`TwistControlGesture`: the pointers down, the `suppressed` and `twisting` flags and the pending turn
(`TwistPendingTurn`), with `handle(_:viewport:usable:ended:target:)`, `time(now:)`, `cancel()`, `pend`, `takeCommit()`,
`discardPending()`, `choose(keeping:)` and `rebuild(orbit:)`. `SphereFramer` holds a scene's framing sphere, its
initial orbit and the framed aspect; `reframe(_:viewport:pointersDown:)` re-frames for a new aspect once and never
while a pointer is down. `SceneHistoryCommand` names Undo, Redo, Restart, Check and Reset view with their action names
and five key bindings (⌘Z, ⇧⌘Z, ⌘R, Space, 0), and `SceneHistoryCommandMap` maps them onto a game's own command type.
`SteppedDrag.nudge(_:by:limit:)` and `place(digit:current:places:)` are the keyboard's pending-turn nudge and digit
place. Gradient Locksmith, Harmonic Archipelago, Prism Symphony and Color Alchemy Spires delegate to the session and
framer, all six round-three games to the history commands, with every digest, key and control unchanged. For tests
only (`#if DEBUG || VISUALCORE_AUTOMATION`): `ScenePointerScript` (drag, twist and tap scripts), `PickableSampling`,
`SceneOutputLog` and `ProjectedCoverage.exclusivePixels(own:others:viewProjection:size:erosion:)`; VisualCoreTestSupport
gains `PixelStatistics` (encoded luminance, linear mean, lift hue distance).

**Authored view and near question** (`VisualCoreScenes`, R03-G23-06, 2026-12-27): `SphereView(yaw:pitch:pitchRange:)` is
the direction from which a framed sphere is first seen and how far a look may tilt. It is the last parameter `view` of
`SphereFraming.authoredCamera`, `orbitLimits` and `reframed` and of `SphereFramer`; `SphereView.standard` (0.6, 0.35,
−1.2 … 1.2) is the default and gives the bits of before. The framer keeps its `view` through every re-frame. Values that
are not finite fall back to the standard, so the limits never trap. `BoundedOrbit.isNearerThanAuthored` tells whether the
eye is nearer than in the first view; a game whose steps are judged at that distance asks it before it plays one.

**Twist touch handling and session-test host** (`VisualCoreScenes`, `VisualCoreTestSupport`, R03-G06-06 convergence
round 2, 2026-12-05): `TwistTouchHandling` (with `TwistTouchOutput`) is the touch wrapper around a
`TwistControlSession`: `handleTwistTouch(_:viewport:state:tick:usable:ended:target:)` (finite guard, selection cleared
for another level, a re-frame on the first touch-down, session, apply, settle), `timeTwistTouch(now:)` and
`cancelTwistTouch()`; Gradient Locksmith, Harmonic Archipelago and Prism Symphony delegate with every interaction digest
unchanged. For tests only, `PuzzleSessionTestHosting` gives a session-test host `drain()`, `apply(_:)`,
`act(_:_:)`, `checkpoint(_:)` and `controlID(identifier:prefix:)` over a game's own core, tick and feedback hooks;
the five round-three SessionTests delegate with every checkpoint probe unchanged.
Round 3 of that convergence added `PickableSampling.centroids(of:limit:)`, `isInside`, `firstPoint(among:...)` and
`point(among:...)` and `gridPoint(viewport:margin:steps:accepts:)` (the pick-point and empty-point searches of the
input tests) and `ParityGrid.highlightReadback` (the highlight-parity
readback check with its PROBE line) for tests only.

**Polar Waveglass interaction lift** (`VisualCoreScenes`, R03-G09-06, 2026-12-11): `PickShape.codedBox(_:codes:scale:)`
is the box pick shape of a code range of a coded mesh (nil when no triangle carries the range) and
`PickShape.codedMesh(_:codes:scale:)` the exact sub-mesh of that range, so a merged part splits into one pickable per
coded piece. Phase Prism's private `codedBox` adopts L1a with its interaction digest and stills unchanged; Polar
Waveglass picks its lenses, rim, gates and shards through both. Contract:
[interaction.md](../../specs/r03-g09-06-touch-and-spatial-interaction/contracts/interaction.md).

**Phase Prism interaction lifts** (`VisualCoreScenes`, `VisualCoreShaderSource`, R03-G08-06, 2026-12-10):
`TwistControlSession.reframe(framer:viewport:)` refits the orbit after an aspect change;
`TwistControlGesture.resetView()` and `CarryGesture.resetView()` now return whether the view had moved
(`@discardableResult`); `SceneHistoryCommand.title`, `resetViewTitle` and `SceneHistoryCommandMap.title(of:)` and `command(for:)` give the key and VoiceOver titles of the
history commands; `VertexCode.bounds(of:codes:scale:)` is the bounding box of a code range (`.empty` when no triangle
matches); `SceneTestGeometry` (debug and automation builds only) projects, tests rays against boxes and triangles and
checks screen margins for the interaction suites; `LitShading.saturatedIfWhite(_:role:)` and its GLSL twin
`vc_saturatedIfWhite` (`vc/saturate.glsl`, a new include so no includer's source changes) turn a highlighted colour
that already fits to white into its role colour scaled to peak 1 (GPU parity 1/255). Prism Symphony, Ripple
Clockwork, Harmonic Helix, Color Alchemy Spires, Bessel Fountain, Gradient Locksmith and Harmonic Archipelago adopt
them with every test unchanged; Bessel Fountain's five highlight shader pins were re-recorded and its stills and look
digest stay unchanged. Contract:
[interaction.md](../../specs/r03-g08-06-touch-and-spatial-interaction/contracts/interaction.md).

**Round-three copy-check lifts** (`VisualCoreScenes`, R03-G07-06, 2026-12-06): `SceneHitSplit.isUpper(_:at:)` and
`upper(point:meshFallback:at:fallbackUpper:)` split one hit by height (Harmonic Archipelago's crown rule);
`SceneNearest.index(of:among:)` (Double and `Vec3`, ties to the lower index, non-finite skipped),
`index(of:spans:)` and `radial(_:)` pick the nearest of n (Color Alchemy Spires and Gradient Locksmith adopt; Prism
Symphony keeps its own body); `SceneAnnouncements.minusSign`, `signed(_:)` and `decimal(_:places:)` write locale-free
signed numbers (four input maps adopt); `TwistGestureOutput.startsTwist(at:)` and `SteppedCommit.unitStep(current:
count:places:)` (Gradient Locksmith adopts); `VertexCode.triangles(of:codes:scale:)` lists the triangles of a code
range; `SelectionHighlight.covered(strength:low:high:code:)` covers a code range and equals the single-code form when
low = high. Every adopter's pinned digests and tests are unchanged. Contract:
[interaction.md](../../specs/r03-g07-06-touch-and-spatial-interaction/contracts/interaction.md).

**Aspect-aware first view** (`VisualCoreScenes`, R03-G04-07, 2026-12-04): `SphereFraming.authoredDistance(radius:
aspect:)`, `authoredCamera(centre:radius:aspect:)` and `orbitLimits(centre:radius:aspect:)` frame a bounding sphere for
a view narrower than it is tall. For an aspect of 1 or wider, or one that is not finite or not positive, they return
the two-argument values exactly. Below 1 the aspect is clamped to 0.25 (`minimumAspect`) and the eye moves back to
d = 2.2 r · sin(π/6) ÷ sin(atan(tan(π/6) · a)), capped at 550,000 (`maximumAuthoredDistance`), so the sphere fits the
horizontal field of view; far is d + 1.8 r and the orbit distance range is 1.2 r … max(4 r, d · 4 ÷ 2.2).
`adaptedAspect(_:)` gives the clamped aspect or nil. Harmonic Archipelago frames its first view with them. Contract:
[guide.md](../../specs/r03-g04-07-onboarding-progression-and-accessib/contracts/guide.md).

**Hue ring and chord kinds** (`VisualCoreMath`, R03-G03-01, 2026-12-03): `HueStep` is a hue index of Z_12
(`init?(_:)` refuses values outside 0 … 11, `init(wrapping:)` reduces any integer, `adding(_:)`, `difference(to:)` in
−5 … 6 and `distance(to:)` in 0 … 6, all constant-time integer arithmetic). Each step has an injective
colour-independent `HueGlyph` (shape = step / 3, marks = step % 3 + 1) and a `name`, so a view can state a hue without
colour. `ChordKind` (major, minor, diminished, augmented, suspended, quartal) gives its `intervals`, the `steps(root:)`
of a chord and the sorted `roots(sounding:)` of three distinct steps (augmented is symmetric: three roots). No game
state; Prism Symphony judges its junctions with it. Contract:
[prism-symphony-core.md](../../specs/r03-g03-01-domain-rules-normalized-action-cont/contracts/prism-symphony-core.md).

**Photon Orchard interaction lifts** (`VisualCoreScenes`, R03-G17-06, 2026-12-27): `Pickable.slices(of:count:firstID:)`
cuts a merged part of equal pieces into one pickable per piece, and `Pickable.coded(_:count:scale:firstID:)` cuts a part
whose vertices carry a piece code; both give nothing for input they cannot cut. `Mesh.mergedOrFirst(_:)` makes one mesh
of the parts that only block a touch. `TwistInputSettings<Game>` and `TwistInputError<Game>` hold step travel, touch
radius and highlight gain; a game's `TwistInputGame` tag carries its reason code.
`TwistControlSession.endForCommand()` ends a sweep or a press on a control before a key, button or accessibility
command runs, so the release sends nothing; a camera drag and a pending turn set by keyboard go on. Color Vaults adopts
all of them; its interaction digest is unchanged. Contract:
[shared.md](../../specs/r03-g17-06-touch-and-spatial-interaction/contracts/shared.md).
