# Data Model: R03-G22-05 — Moire Observatory look

All types are implemented (d9b199306, dcacf5ed5), immutable values unless marked; declarations in
[contracts/look.md](contracts/look.md). Nothing
here is persisted. The only stored artifacts are five PNGs and `SHA256SUMS`. (M) marks a figure of the gate's model.

## Entities

| Entity | Fields | Rules |
|---|---|---|
| `MoirePalette` | dusk, aurora, nebula, ember, deepfield | encoding order; an unknown name is deepfield |
| `MoireVariety` | fringeGlow, shimmer, driftPace | 0.8 … 1.2, 0.85 … 1.15, 0.9 … 1.1; neutral (1, 1, 1) |
| `MoireLevels` | the 14 values that increased contrast replaces | once normal, once for increased contrast |
| `MoireLook` | tier, light, two `MoireLevels`, 18 single fields, 5 palettes, 5 backdrops, glow | ranges and refusal order in contracts/look.md |
| `MoireLookTable` | looks (4) | count equals `MoireSceneDetail.table.count` |
| `MoireLineRule` | pixels, limit, fadeFloor | plain numbers, no game type |
| `MoireProgram` | board … grating 0 … 8, backdrop 9 | raw values equal `MO_PROGRAM` |
| `MoirePartCodes` | coded copies | codes at scale 64; run totals equal the part's vertex count |
| `MoireChange` | layer, lower, upper, forward, sameVerdict, turn, slide | exactly one layer differs in exactly one of rotation and offset |
| `MoireChangeFrame` | progress, two motions, two weights, two star shares | the same bits for a frame and its mirror |
| `MoireSurface` | sky … redHoop | 24 classes; the backdrop is a function of its own |
| `MoireShadeInputs` | the scalars of one shaded point | unchecked; a class reads only its own |
| `MoireView` | camera, width, height | a size or focal length below 1 or not finite counts as 1 |
| `MoirePartState`, `MoireSide`, `MoireVerdictKind` | what one part's draw needs beside look, palette, view and beat | from records only; neutral at rest |
| `MoireGratingSlot` | layer, side | far to near; the changing layer gives lower, then upper |
| `MoireFootprint` (internal, test flag) | width, height, shapes, samples | shape −1 the backdrop, −2 outside the boxes |
| `MoireDrawKey` (internal) | kind or nil, index, side | nil kind is the backdrop; side 1 is the lower setting |
| `MoireObservatoryLitDrawing` (class, main actor) | scene cache, coded copies, look, beat, change, camera, reasons | owns every GPU object through the shared lifecycle |

## Derived values

| Value | Formula | Bounds |
|---|---|---|
| N | clamp(round(changeFrames ÷ driftPace), 18, 60), or 0; a given length outside 18 … 60 cuts | 22 … 27; levels per N 21, 28, 16, 15, 18, 2 (M) |
| beat period | round(beatPeriod ÷ driftPace) | 218 … 267 |
| q | `TickBlend.progress` from lower (0) to upper (1) | exactly 0 and 1 at rest |
| shares of stars and of a changing verdict | 1 − windowShare(q, 0, 0.4); windowShare(q, 0.6, 1); an unchanged verdict 1 | at N = 22 gone at frame 10, new from frame 13, largest step 0.167 (M) |
| g | world units per pixel across a line (contract) | > 0 |
| bar width, fade | contracts/look.md §The line rule | 0.09 … 0.30; 0.6 … 1 |
| ball radius | max(0.07, min(0.15, 0.9 g)) | 0.07 … 0.15 |
| ring width | max(0.08 or 0.10, min(0.16, 1.25 pixel)) | at most 0.16 |
| cap circumradius | max(compiled, f · min(0.40, short side ÷ 64 · pixel)) | star at most 0.40, ball and cube at most 0.30 |
| breath | 1 + 0.05 sin | 0.95 … 1.05, so a star lies in 0.722 … 0.798 |
| shine | (1 + w sin) ÷ (1 + w), w = shimmerAmplitude · shimmer | 0.757 … 1 |
| fringe light | weight · 0.115 · fringeGlow; 0 beyond 0.5 from the outermost sky points and off the front face | at most 0.138; with the board at most 0.158 |
| opacity of a bar; of a ball | 0.85 · fade · edge · weight; 0.85 · edge · weight | the two gratings of a slide together at least 0.669 (M); in a turn each alone, 0.425 at the middle |

## Light at rest (model, 256 px, before gratings, fringe and glow)

| Class | Largest, normal | Largest, increased contrast |
|---|---|---|
| star on a target | 0.76 | 0.76 |
| stray | 0.42 | 0.50 |
| rod | 0.30 | 0.30 |
| forbidden star | 0.25 | 0.25 |
| raised sector, needle, dial glyph, lock marks, used pip, diamond | 0.20 | 0.11 |
| ring, forbidden mark, tag, hoops | 0.16 | 0.105 |
| mast | 0.12 | 0.105 |
| post of c among n layers | 0.02 + 0.08 (c ÷ n)² | 0.01 + 0.09 (c ÷ n)² |
| frame, low sector, free pip (R2) | 0.08 | 0.08, 0.04, 0.04 |
| sky without fringe, console | 0.02 | 0.01 |
| backdrop | 0.0213 | 0 |

A raised sector is 2.50 times as light as a low one on its front face (2.75 with increased contrast). Over all its
pixels, side faces included, the mean ratio is 2.33 … 2.52 over 600 dials: ruling R3.

## Canonical encoding

UTF-8 text, one space between values, every line ends in one LF. Numbers use `LookEncoding` ("%.17g"); the integers
`tier`, `fringePower`, `beatPeriod`, `changeFrames`, radius and quality are written without a point.

1. `mo-look 1`
2. `constants`, then five colours of three numbers: frosted, steel, slate, red, brass; then 22 numbers in this order:
   lampAlbedo 0.30, lockAlbedo 0.40, ringCore 0.10, redCore 0.50, glyphCore 0.50, raisedCore 0.10, raisedTint 0.35,
   lockBallCore 0.50, lockCubeCore 0.03, mastCore 0.20, strayTint 0.20, faultCore 0.90, freeCore 0.10, usedCore 0.30,
   hoopCore 0.50, ringLimit 0.16, ballLimit 0.15, ballPixels 0.90, capSmall 0.75, shimmerLength 0.50, leastShare 0.02,
   glowThreshold 0.55.
3. One line per tier 0 … 3, in this order:
   1. `tier`;
   2. `LitLight.encodingFields`: 12 numbers (key direction normalised, intensity, sky, ground, power, intensity);
   3. 32 fields: boardAlbedo, boardCap, frameCap, postCap, mastCap, skyCap, consoleCap, sectorLow, barLevel, ballLevel,
      barAlpha, linePixels, lineLimit, fadeFloor, capShare, capLimit, toothInner, fringeLevel, fringeVeil, fringePower,
      windowInner, windowOuter, starLevel, strayLevel, faultCap, rodLevel, shimmerAmplitude, rhythmAmplitude,
      beatPeriod, changeFrames, starOut, starIn;
   4. all palettes, dusk, aurora, nebula, ember, deepfield, each with its five sRGB stops (75 numbers);
   5. all backdrops in the same order, each `RadialGradient.encodingFields` (40 numbers);
   6. `GlowSetting.encodingFields` (5 values, or the one word `none`);
   7. the 14 values for increased contrast: boardCap, frameCap, postCap, mastCap, skyCap, consoleCap, sectorLow,
      barLevel, ballLevel, fringeLevel, starLevel, strayLevel, faultCap, rodLevel.

The six lines hold 2, 38, 179, 179, 179 and 175 values. The digest is the SHA-256 of the whole text.

| Table | Pinned digest (predicted by the model) |
|---|---|
| the look of this gate (R1) | `4943cfa06446e91499e54078a8133ec6c70ba66a5bf18aaf24ad2e8f38af4427` |
| the clarified spec's values (rodLevel 0.45) | `1da08c621a4b7a3f5dcea3cb93652ddf123a556cb8f6ce2850a4695ec2b6098b` |

The encoder of the model reproduces the committed digest of Color Vaults' look (R03-G16-05). R2, R3, R5, R6 and R7
change no encoded value, and neither does a correction of the checklist step. The black backdrop of increased contrast
is a rule, not a value. Not encoded: the sizes of contracts/look.md §The CPU twin, "Numbers outside the encoding".

## State transitions of the drawing

```text
        update(setting)                    setChange(a → b, i, N)
 rest(a) ─────────────► rest(b)     rest(a) ──► changing(lower, upper, q) ──► rest(b)
    ▲                                                   │  frame N; or cut at once: N = 0, a bad frame,
    └────────── Reduce Motion, new edit ◄───────────────┘  Reduce Motion, two layers differ, other level or tier

 lit ──(build or draw failure)──► flat fallback(reason) ──(setup on a new context)──► lit
 lit ──(memory warning, releaseGPU)──► released ──(next frame)──► lit (rebuilt, same pixels)
 coded ──(run mismatch)──► part uncoded and dim, codeReason ──(next good mesh)──► coded
 shown(a) ──(cache refuses)──► shown(a), sceneReason ──(next good request)──► shown(b)
```

A new edit while a change runs starts from that change's end. "Cut" always means b, the setting asked for, also when b
is the lower or the older one. A flat fallback during a change shows b.

**What follows the new setting at once** (frame 0): dials, field, tally, records, judgement. **What follows q**: the two
gratings of the layer, the fringe mix, stars and a verdict that changes. So a frame and its mirror agree in every
uniform of the second group, and not in the pictures of dials, field and tally: ruling R4.

## Memory

| Row | Coded vertices, rules bound | Bytes at 32 | A change adds at most |
|---|---|---|---|
| 0 | 38,257 | 1,224,224 | 16,928 vertices, 541,696 bytes |
| 1 | 33,197 | 1,062,304 | 13,760 vertices, 440,320 bytes |
| 2 | 21,545 | 689,440 | 8,056 vertices, 257,792 bytes |
| 3 | 18,653 | 596,896 | 6,224 vertices, 199,168 bytes |

(M; row 0 at rest is also the record of R03-G22-04.)

## Fixture format

No new file and no new format. Tests read the committed `MoireObservatoryCurriculum.json` (SHA-256 `b64e96b9…`) through
its public loader and the fixtures of the scene tests. Expected numbers are Swift literals with a comment that names the
model line they come from. Evidence PNGs are 256 × 256 RGBA, one per still level, named `<level>.png`, listed in
`SHA256SUMS`.
