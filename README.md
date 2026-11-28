# Super Mario Engine — COAL LAB Project

A 16-bit side-scrolling platform game written in x86 assembly (NASM), running in
VGA Mode 13h inside DOSBox. Everything — drawing, keyboard, timer, physics,
collisions, scoring and screens — is done by our own code.

## Team

| Name      | Roll number | Modules built |
|-----------|-------------|---------------|
| Salman Zulfiqar    | 25F-0505    | Mario, Video, Art, System, Enemies, Text, Hud, Data |
| Ayyan Ahmad        | 25F-0680    | Level, Map, Items, Hero, States |

Repository / report name: `COAL_Project_BCS_3A_25F-0505_25F-0680`

## Folder layout

```
src/mario.asm     entry point, main loop, uninitialised data (includes the rest)
src/const.inc     every constant (screen, tiles, scan codes, physics, limits) + macros
src/system.asm    keyboard ISR (INT 09h), timer ISR (INT 08h), WaitTick, KeyHit, SetState
src/video.asm     video mode, palette, PutPixel, FillRect, ClearFrame, PresentFrame, DrawSprite
src/text.asm      BIOS font copy, DrawChar/DrawText, NumToStr (32-bit -> decimal)
src/level.asm     GetTile, SetTile, IsSolidAt, ResetMap, DrawTile, DrawMap, UpdateCamera
src/hero.asm      Mario: input, 8.8 physics, tile collision, blocks, health, death/win start
src/enemies.asm   enemy records, Goomba/Koopa/shell logic, RectOverlap, stomp/hurt rules
src/items.asm     mushrooms and the coin that pops out of "?" blocks
src/hud.asm       AddScore (ADD/ADC + clamp), AddCoin, AddLife, HUD
src/states.asm    state machine handlers and every screen, NewGame, ResetLevel
src/data.asm      variables, tables, palette, strings, enemy start table
src/map.inc       the 60 x 12 level
src/art.asm       all tiles and sprites (letters converted to colours at start-up)
build.bat         builds MARIO.COM
```

## Build and run

Build (in Windows or DOSBox with NASM on the path):

```
build.bat
```

which runs `nasm -f bin -i src\ src\mario.asm -o MARIO.COM`.

Run inside DOSBox (0.74-3 or later):

```
mount c C:\path\to\COAL_Project
c:
MARIO
```

**Speed:** the game always runs at the correct speed, even on DOSBox's default
`cycles=auto` (3000 cycles), where it draws about 29 frames per second. For the
full, smoothest 35 frames per second, press `Ctrl+F12` two or three times after
starting (6000 cycles or more), or set `cycles=max` in the DOSBox options.

A test build that shows the frames per second in place of "1-1" on the HUD:
`nasm -f bin -dSHOW_FPS -i src\ src\mario.asm -o FPS.COM`

## Controls

| Key | Action |
|-----|--------|
| Left / Right arrow | walk |
| Left Shift (held) | run |
| Space | jump (hold for a higher jump) |
| Up / Down arrow | move the menu highlight |
| Enter | select / continue on end screens |
| P | pause / resume |
| Esc | back to title / exit from the title |

### Debug keys (allowed by Section 7.7)

| Key | Where | Effect |
|-----|-------|--------|
| T | playing | time = 5 seconds (test death by time) |
| C | playing | coins = 99 (next coin gives a life) |
| V (held) | title | colour test screen (Module 2) |

## Memory choices

`MARIO.COM` is a single 64 KB segment (code, data, stack). At start-up the
program shrinks its own memory block to 64 KB with INT 21h AH=4Ah and then asks
DOS for 4000 paragraphs (64000 bytes) with INT 21h AH=48h. The returned segment
is stored in `fb_seg` and used as the off-screen frame buffer. It is cleared
with `REP STOSW` and copied to `A000h` with one `REP MOVSW` every frame, then
freed with AH=49h on exit.

Two copies of the map exist: `original_map` (never written) and `work_map`
(changed by bricks, "?" blocks and coins). `ResetMap` copies the original over
the working copy with `REP MOVSB`. Enemies are reset the same way from
`enemy_start`.

The `.bss` area (key tables, font copy, working map, enemy tables) is not stored
in the file and is cleared with `REP STOSB` at start-up, because DOS does not
zero memory for a .COM program.

## Timing and smoothness

* **35 updates per second.** VGA Mode 13h refreshes at 70 Hz. At 30 Hz the
  frames would be shown for 2, 2, 3, 2, 2, 3 ... refreshes, an uneven judder
  that is easiest to see while Mario jumps. At 35 Hz every frame is shown for
  exactly 2 refreshes. The physics constants of Appendix A.5 are scaled for
  35 Hz as A.5 allows (speeds x 30/35, accelerations x (30/35)^2), so jump
  height, distances and times in seconds are the same as the manual's.
* **Fixed time step.** `WaitTick` returns how many timer ticks passed. The
  main loop runs the state's logic once per tick (at most 4) and then draws
  once. A slow frame never slows the game down; it just catches up.
* **Two jump tables.** `update_table` (logic of each state, per tick) and
  `draw_table` (picture of each state, per frame).
* **Retrace sync.** `PresentFrame` waits for the vertical retrace before the
  `REP MOVSW` copy (no tearing) when the game is on time. When it is running
  late it copies at once.

## Drawing optimisations

* Solid tiles (ground, brick, "?", empty, stair) have no transparent pixels,
  so `DrawSprite` copies their rows with `REP MOVSW` instead of testing
  every pixel.
* `DrawSprite` works out the screen and bitmap addresses once and then just
  adds 320 / the width for each row.
* Only rows 16-159 are cleared each frame. The HUD (rows 0-15) and the two
  ground rows (160-191) are always drawn over completely (`DrawMap` fills
  sky under pits).
* The HUD is kept in a 5120-byte cache and only drawn again when the score,
  coins, time, lives or health change; otherwise it is copied with one
  `REP MOVSW`. It is drawn last, so it always stays on top.
* Text at scale 1 is written straight into the frame buffer instead of one
  `PutPixel` call per pixel.
* Screens that do not move (title, pause, life lost, level complete, game
  over) are drawn once when they appear, not every frame.

Result in DOSBox at 3000 cycles: about 9 frames per second (and slow motion)
before, about 29 frames per second at full game speed after.

## Timer and keyboard

* INT 08h is replaced. The PIT is set to 35 Hz (divisor 34091). The handler
  adds 1 to `tick_count`; it also adds the divisor to an accumulator and only
  chains to the old BIOS handler when that overflows (every 65536 PIT counts),
  so the DOS clock still runs at the correct speed. The divisor is set back to
  0 (18.2 Hz) on exit.
* INT 09h is replaced. The handler reads port 60h, ignores the E0h prefix
  (and the fake Shift codes some keyboards send with it), keeps a 128-byte
  "held" table and a 128-byte "pressed since last read" table, and sends EOI.
* Both old vectors are restored on exit (the only exit path).

## Game states (jump tables `update_table` and `draw_table`)

* **TITLE** — Up/Down move the highlight. Enter on START GAME starts a new
  game (PLAYING); Enter on EXIT or Esc goes to EXIT.
* **PLAYING** — runs the 10-step frame of Section 5.13. P → PAUSED, Esc →
  TITLE, Mario dies → DYING, flag touched → WIN.
* **PAUSED** — nothing updates, the clock is frozen, the picture stays with a
  "PAUSED" box. P → PLAYING, Esc → TITLE.
* **DYING** — 1.5 s: Mario hops up (enemy or time death) or keeps falling
  (pit) with no collisions. Then lives − 1 → LIFE LOST, or GAME OVER at 0.
* **LIFE LOST** — "WORLD 1-1", Mario icon and lives for 2 s, then the level is
  reset and PLAYING starts again.
* **WIN** — Mario slides down the pole to the base (≈1 s), then walks right
  (≈1 s) and disappears. Time × 50 is added → LEVEL COMPLETE.
* **LEVEL COMPLETE** — coins, time left, time bonus and final score. Enter →
  TITLE.
* **GAME OVER** — final score. Enter → TITLE.
* **EXIT** — the main loop ends, vectors and PIT are restored, text mode,
  frame buffer freed, back to DOS.

## Level

60 × 12 tiles. Two pits (2 and 3 tiles wide), a 2-high and a 3-high pipe,
3 coin "?" blocks, 2 mushroom "?" blocks (one at column 9, early), two groups
of 3 bricks, 13 free coins (above both pits and on top of both brick groups
and the tall pipe), 4 Goombas, 2 Koopas, four stair steps and a 7-tile flag
pole with a base block.

## Deviations from the manual

* The game runs at 35 updates per second instead of about 30, with the
  Appendix A.5 constants scaled for 35 Hz (allowed by A.5; reason above).
  Times are counted in ticks: invulnerability 70, flat Goomba 35, kick grace
  9, death 53, life lost 70.
* The HUD strip is drawn on top of everything, so Mario's head is hidden
  under it if he jumps into row 0 (row 0 is reserved for the HUD).
* `cpu 186` is used: PUSHA/POPA, PUSH immediate and shifts by an immediate
  count. The program is still 16-bit real mode code.
* An extra tile code 13 (top of the flag pole with the flag) is used only for
  drawing; the game logic treats it exactly like code 12.
* Stomping a stationary shell kicks it (+400) and bounces Mario; it gives no
  stomp-chain points (the manual lists kicking as the only score for it).
* Walking enemies also turn around at stationary shells.
* There is no castle; after the slide Mario walks right and disappears
  (allowed by Section 5.11 step 3).

## Bonus features

None.

## Known limitations

* At DOSBox's default 3000 cycles the game draws about 29 instead of 35
  frames per second (game speed is still correct). Raise cycles for the
  smoothest picture.
* No sound.
* The flag itself does not slide down with Mario.
* Enemies standing on a brick are not knocked out when the brick is bumped.
* Collecting a mushroom directly under a low block can leave Super Mario's head
  inside that block for a moment.
