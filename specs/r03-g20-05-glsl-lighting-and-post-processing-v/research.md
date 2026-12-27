# Research: R03-G20-05 — Time-Lock Labyrinth look

Read from the source at `4336289df` (2026-12-26). Tags: **[M]** the independent model
(`.autonomy/private/lead-scripts/g2005/run_all.py`), **[R]** read in the source, **[C]** a figure of the spec, **[E]**
an estimate. The model is a prediction: nothing here is a measurement of the Swift code, the simulator or a device.

## §0 Audit of the shared and game pieces

| Piece | Where | State |
|---|---|---|
| `LitShading.levelled`, `vc/level.glsl` | LitShading+Levelled.swift:22 | in the repository; every emission |
| `LitPartDrawing.translucentClasses` | LitPartDrawing.swift:117 | in the repository; the pane class |
| `SphereFraming.farToNear(_:eye:)` | SphereFraming+DrawOrder.swift:21 | in the repository; the pane order |
| `TickBlend` | VisualCoreParameters (R03-G19-05, `f238fda1d`) | in the repository; every step |
| `SurfaceShading.ghostFade`, `vc_ghostFade` | SurfaceShading.swift:93, vc/surface.glsl | throws in Swift, clamps in GLSL |
| `Mat3.rotation(_:)` | VisualCoreMath/Matrix.swift:18 | the pointers' path (D4) |
| `Mesh.subMesh(triangles:)` | VisualCoreScenes/MeshSelection.swift:14 | keeps every vertex; splits frame and pane |
| `VertexCode.coded`, `uncoded` | VertexCode.swift:71, :47 | scales 16 and 64 |
| `FlashCounter.flashes`, `mostInWindow`, `regionMeans` | FlashCounter.swift:8 | swing 0.1, darker state below 0.8, pairs |
| Scene records, compiler, flat drawing | R03-G20-04 | input, not edited |

The other pieces are those of R03-G19-05 research §0, unchanged. The first three rows were awaited when the spec was
drafted. R03-G19-05's look itself (`TimeglassShading` and its shaders) is in the repository since `ca7d9fdf2`; the lift
waits for that gate's record, not for its files (P14).

## D0 — Copy check (rule 13)

- **Decision**: lift `GhostTrail` with its GLSL twin (spec Q1); nothing else.
- **Compared**: the eleven round-three looks in the repository when this was written (none uses `ghostFade`, a presence
  or an echo band) and R03-G17-05 … R03-G19-05, of which Pendulum Timeglass's is committed since `ca7d9fdf2` (P14).
  T-002 repeats the comparison. Starlit Cartouche (round two) fades its trail ghosts by index, another formula. The
  ghost weight, presence, past weight and band rule would be second copies. A pointer turn in GLSL would be one too, but
  this look needs none (D4).
- **The band rule takes a scalar, not an axis.** `GhostTrail.tick(at:origin:pitch:)` and `vc_ghostTick` get the already
  computed coordinate. Pendulum Timeglass passes z, this game passes y, and the R03-G21-05 draft (Phase Garden) passes a
  plan radius. The caller owns the axis or the radius, so the third caller needs no change of the declaration. A pitch
  of either sign is allowed, because Pendulum Timeglass's ticks run toward −z.
- **Lifted with this window after all** (A21, 2026-12-27, as `TickBlend.windowShare`); the first decision was: the held
  share clamp((p − hold) ÷ (1 − hold), 0, 1). It is `doorHold` here
  and `bloomHold` in the R03-G21-05 draft. Today it has one caller, so rule 13 and FR-R03G2005-012 forbid the lift. The
  later of the two gates to implement lifts it and the earlier forwards (spec R03-G21-05); `LabyrinthShading.doorShare`
  is kept as one pure function with no game type but the look, so that the later forwarding is one line. It has no GLSL
  form: the CPU computes c.
- **Rejected**: a lifted "slat" or "closure" vertex stage (one user).

## D1 — `GhostTrail` semantics

- **Decision**: Pendulum's formula, with `opacity` multiplying the fading part only. A refused fade gives the floor.
- **Evidence [M]**: over 9,801 coordinates the form with pitch −0.5 equals Pendulum's inline (0.20 − z) ÷ 0.5 + 0.5 bit
  for bit, in double and in single precision. With origin 1.60 and pitch 0.25, 0 of 363 cases miss.
- **Rejected**: a throwing weight (the checked look never triggers it, and the GLSL cannot throw); an axis enum.

## D2 — Codes, bands, states

- **Decision**: runs from the merge order and builder counts (data-model §Part codes); the echo tick from undeformed y.
- **Evidence [M]**: 1,056,648 coded vertices and 368,391 echo vertices on row 0 over 200 focus scenes, 0 mismatches. The
  states are 83 of 225 doors, 265 of 760 sectors, 868 of 868 tiles, 100 goals and 236 rings at the targets; 105, 377,
  533, 0 goals, 24 travelers on the exit, 86 contacts, 13 swaps and 14 stranded at the starts. All equal the spec.
- The model first reproduces R03-G20-04's records digest over 200 scenes, `5cf6284cc9bd70d4…506afad0`, and tl-001's
  target `24bbd19cf820eedc…dd56aae7`, so its rules and records are the repository's.

## D3 — Classes and bounds [M]

Over every normal of a 256-direction set, four views, five palettes, full variety, all tiers and a beat period:

| Class | Luminance | Class | Luminance |
|---|---|---|---|
| bed | 0.0369 … 0.0700 | sector closed (R1) | 0.0204 … 0.1625 |
| tile | 0.0753 … 0.25 | hub free, cursor | 0.25 |
| walked tile | 0.1486 … 0.25 | hub locked | 0.0338 … 0.25 |
| goal dim | 0.1779 … 0.25 | body | 0.0502 … 0.25 |
| rail | 0.0435 … 0.25 | path past, future | 0.0595 … 0.25, 0.0857 … 0.25 |
| glyph | 0.1406 … 0.25 | sweep | 0.0349 … 0.25 |
| brass | 0.0313 … 0.25 | contact | 0.2307 … 0.25 |
| sector open | 0.0709 … 0.25 | pane bright, dark | 0.0845 … 0.20, 0.0338 … 0.08 |

Emitters with specular: lintel 0.5624 … 0.9324, traveler 0.7117 … 0.9430, present echo 0.7788 … 0.9010, goal lit 0.8379
… 0.9100, ring 0.7071 … 0.9500. All lie in 0.55 … 0.96. The spec's minima of the last four are 0.0003 … 0.0004 higher,
because the model also takes the normals that receive no key light; the difference is inside the band and needs no edit.
Only the closed sector has normals at or below the brightest backdrop centre (0.0251); its top face, the one the camera
sees, is at 0.0270.

- **Contradiction (R1)**: the closed sector as written, cap(metal · closedShade · use, 0.25), reaches the open sector's
  cap. The ratio open ÷ closed is then 1.00 (use 0), 0.92 (use 1) and 0.81 at the pulse's trough, against the spec's own
  "at least 1.13 at every normal". With the cap 0.25 · closedShade = 0.1625 it is 1.13, 1.19 and at least 1.026.

## D4 — The slot pointers (R4) [M]

- **Measured on centres**: at p = 1 a pointer's centre lands within 3.6e-16 of the next slot, over loops 2 … 8. This is
  all that SC-R03G2005-004 asks.
- **Measured on every vertex**: a sphere turned as one body misses the next tick's mesh by 0.1 · sin(π ÷ L): 0.1000 at
  loop 2, 0.0866 at 3, 0.0707 at 4, 0.0588 at 5. The sphere is compiled unturned in each slot. The picture would pop
  when the step ends. The planning model of R03-G21-05 found the same.
- **Decision**: shift the sphere by R(2π p ÷ L) · c − c, c its compiled centre relative to the axis. The centre keeps
  its circle and every vertex meets the next mesh within 4.9e-16. Normals stay. The CPU computes the shifts through
  `Mat3.rotation(_:)`; the shader only adds them.
- **Other moving parts** are translations of meshes that are compiled unturned (traveler, sentinel cube and tag, rail),
  so their vertices meet the next mesh too; the host test checks every vertex.
- **No lift**: R03-G19-05 announced one for the second copy of its deforming stage (its O5). Nothing of that stage is
  copied: Pendulum shears a rod and turns in GLSL, this game adds shifts and rolls a pane.

## D5 — Panes [M]

- Over the bed at opacity 0.55: 0.0439 … 0.1085; bright ÷ dark slat 1.768 … 1.846; the traveler behind a pane 0.2801 …
  0.4454, at least 4.0969 times the pane over the bed. These ranges hold over the film shares of tiers 0 … 3; at tier 0
  alone the lower ends are 0.0584 and 0.3211.
- No still has a pixel behind two panes, so the two-deep composite is proved on the parity grid only.
- The camera is the same at every tick of a level and pattern set: the bed's corner is the farthest vertex by at least
  0.1029. So the far-to-near order is computed once per snapshot set.
- A pane at closure 0 leaves its top face as a sheet at y 0.84 unless it is moved out of the clip volume
  (contracts/shaders.md §Moving vertex stage).

## D6 — Programs and uniform vectors

- **Decision**: nine part programs and the backdrop. Counts 17 board, 16 route, 15 door, 17 pane, 20 dial, 17 echoes, 17
  bodies, 12 cursor, 14 verdict, 5 backdrop [M]; limit 32. The largest is 20, one above the siblings' 19.
- **Rejected**: one program with a class switch (over 40 vectors and every branch in each fragment); `vec4[6]` gate
  arrays in every program (one gate is one part, so its values are plain uniforms).
- Draws: at most 25 parts, 6 panes and the backdrop, 32 [C]; the largest curriculum scene has 21 parts [M].

## D7 — Steps and doors [M]

1,365 steps, 768 moves, 461 waits, 225 passages, 209 through a door that closes next. 26,305 frame pairs with 1,548
mismatches of the direction-of-travel form; at every N in 16 … 20, 129,675 pairs, 7,468 mismatches of that form and 0 of
`TickBlend`'s. 2,048 door changes; 0, 1, 2, 3 and 4 doors change in 175, 508, 529, 130 and 23 steps.

## D8 — Refusal order

A tier outside 0 … 3 is refused first. Then `FieldRangeCheck.firstRefusal` over the 45 plain ranges in encoding order:
any non-finite field, else the first out of range. Then `transitionFrames`, 0 or 16 … 60: its gap cannot be written as
one range, so it is checked right after all plain ranges (P11). Then "filmOrder", "amplitudeSum", the palette count and
stop counts, the backdrop count and channels, and "glow.softStart". A look with a wrong `transitionFrames` and a wrong
`doorHold` therefore names `doorHold`.

The fields of a broken `LitLight`, `GlowSetting` or `RadialGradient` are refused by those types before a look exists;
three internal helpers give them this game's error and names (contracts/look.md).

## D9 — Flashes

Method [M]: a software raster at 128 px with an approximated glow, 8 × 8 regions, N = 16, tier 0, and the shared
counter's rule. A step runs forward, rests r frames, runs back and rests again.

- **Contradiction (R2)**: tl-094's ticks 1 and 2 (4 doors) change no region by more than 0.0457, so the spec's "at least
  0.1" would fail. Doors alone hardly move a region mean on that wide grid. tl-015's target, ticks 2 and 3 (one door, a
  4 × 3 grid) changes one by 0.4654.
- **Contradiction (R3)**: the spec's bound of 2 flashes counts door changes only. The traveler and its present echo also
  leave and enter regions, so one step can hold two swings. In tl-015's step without a rest one region shows 4 flashes
  in some 60-frame window; the first 60 frames alone show 3.
- **Search over every step**: `flash_search.py` (about 25 min, not part of `run_all.py`; output in
  `flash_search_out.txt`) ran all 1,365 steps of the 100 targets. Steps that reach 4 flashes: 120 without a rest, 57
  with 2 resting frames, 2 with 4 (tl-019 from tick 1, tl-038 from tick 5), 0 with 6 and 0 with 8. No step passes 4.
  Only target patterns, tier 0 and N = 16 were searched, at every second window start.
- **Decision**: opposite steps leave at least 6 resting frames, and the safety test runs that series on tl-015 and
  tl-019. The measured pixels of row 33 decide; the model only says where to look.
- **The limit is right.** WCAG 2.x fails on more than three general flashes in one second, so 3 passes and 4 fails.
- **The margin (analyze A1)** hides in the pairing: 8 counted swings are 4 flashes, 6 and 7 are both 3. Swings in the
  worst window at N = 16, every window start of 180 frames: 8 without a rest, 8 with 4 resting frames (7 on tl-015), 7
  with 5 (6 on tl-015), 6 with 6, 7 and 8 resting frames, on tl-015, tl-019 and tl-038. So 6 resting frames leave one
  whole swing and one resting frame. The count stays 6 for swing thresholds of 0.08 … 0.12 and for windows of 60 or 61
  frames. The analyze step ran this with the model's raster; it is not part of `run_all.py`.
- **The series, frame by frame**: with r resting frames and x = k mod 2(N + r), step frame min(x, N) of a → b while x <
  N + r, else frame min(x − N − r, N) of b → a. The resting frames are x = N … N + r − 1; steps start N + r frames
  apart.
- **One second is 60 frames only at 60 frames per second.** `RenderHost` asks for at most 60 today; a host that drew 120
  and advanced the frame index with every drawing would double every count. R03-G20-06 keeps that rule.

## D10 — Stills and class order [M]

- At 512 px the class order holds in 5 of 5 stills and every class is above the backdrop's mean. Smallest masks: present
  echo 20 px, open lintel 25, locked hub 25, free hub 28, future echo 37. At 256 px the present echo has 6 … 14 px, so
  the order is measured on 512-px draws that are not stored.
- Glow band gains predicted at 512 px: tl-001 0.0602, tl-021 0.0480, tl-041 0.0573, tl-061 0.0507, tl-081 0.0400. The
  far backdrop stays at or below 0.0216 (bound 0.05).
- **The band is judged at 1,024 px on all five levels (P1)**, bound 0.02, band 4 px and far limit 16 px as before; the
  512-px gain is printed only. Pendulum Timeglass predicted 0.0218 … 0.0373 at 512 px and measured 0.0073 … 0.0299
  there, and 0.0223 … 0.0527 at 1,024 px. The model has no figure for 1,024 px here.
- **Gap (R6)**: no still holds an unwalked tile, a dim goal or a contact frame. The extra draws do: tl-001's start at
  tick 4 (contact 100 px, dim goal 315 px) and tl-063's start in the step 4 → 5 at frame 9 (contact 50, tile 861 at
  0.0949 against walked 0.1762, dim goal 85). The order holds in both, and in tl-002 at tick 5 and tl-001 at frame 9.

## D11 — Digest

The model builds Color Vaults' digest `5c9ae0cc9571f070…3d0b30` first, so its encoder is the shared one. This look's
prediction is `87c5d40e197e101cc9fe39ba0d701ec245331fc945cb8ef8af324ed1d5936e64`. The spec's sentence allows other
orders; two of them give `2dcce58d…3e188e` and `253e02ed…aea719` (R5).

## D12 — Simulator evidence

As R03-G19-05 D9: the export route, iOS 27.2 only, the still suite alone with the write switch. iOS 26.5 is X-R03-G20's.

## The five lit stills, looked at (T-042, 2026-12-27, iOS 27.2 simulator, 256 px)

Read at full size and enlarged eight times, before the scene record was opened. No picture is device evidence.

- **tl-001** (aurora): one door, closed: a dark iridescent pane hangs behind the bright traveler, who stands in the
  round
  ring of the lit goal; two more bright echoes stand above.
- **tl-021** (verdigris): two doors, both open: no pane, a lit green lintel on each; the traveler waits in its ring
  beside the second one; one bright echo above.
- **tl-041** (verdigris): the left door is closed (rainbow pane, no lit lintel), the right one is open (lit lintel,
  nothing between the posts).
- **tl-061** (ember): three closed doors with panes close together, one partly behind another; the traveler's ring is
  hidden behind the nearest door, its glow is not; two sentinels on a blue and a violet sweep.
- **tl-081** (aurora): three doors, the middle one open and the other two closed; three sweeps cross the board and
  leave the path tiles visible.

**Not readable at 256 px**: how many slats of a pane are bright (tl-001, tl-061) and which glyph a sentinel carries
(tl-061). A door is about 20 px wide here. Their contrast is a measured bound of the host tests, but no picture shows
them yet. They are looked at in the full-screen interface evidence of R03-G20-10; if they cannot be read there,
`panelAlpha` rises first, as in the pre-mortem.
