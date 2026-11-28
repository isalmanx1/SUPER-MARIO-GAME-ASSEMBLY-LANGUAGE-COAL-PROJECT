;=====================================================================
; CONST.INC - every named constant of the game (Appendix A of the manual)
;=====================================================================

;---------------- display and tiles ----------------------------------
SCREEN_W        equ 320
SCREEN_H        equ 200
TILE            equ 16
MAP_W           equ 60                  ; level width in tiles
MAP_H           equ 12                  ; level height in tiles
MAP_SIZE        equ MAP_W*MAP_H         ; 720 bytes per map copy
WORLD_W         equ MAP_W*TILE          ; 960 pixels
CAM_MAX         equ WORLD_W-SCREEN_W    ; 640 = last camera position
CAM_FOLLOW      equ 160                 ; camera follows after this screen x
PLAY_BOTTOM     equ MAP_H*TILE          ; 192 = bottom of the map (pit line)
HERO_MAX_X      equ WORLD_W-TILE        ; 944 = right end of the level
FB_PARAS        equ 4000                ; 64000 bytes / 16 = paragraphs for frame buffer
FB_WORDS        equ SCREEN_W*SCREEN_H/2 ; words moved by REP STOSW / MOVSW

;---------------- timer ----------------------------------------------
PIT_DIVISOR     equ 34091               ; 1193182 Hz / 35 = 35 ticks per second
                                        ; (35 Hz = half of the 70 Hz VGA refresh,
                                        ;  so every frame is shown for 2 refreshes)
FPS             equ 35                  ; one game update per timer tick
MAX_UPDATES     equ 4                   ; most updates done to catch up in one frame

;---------------- colour indices (palette is set in SetPalette) ------
COL_TRANSPARENT equ 0
COL_SKY         equ 1
COL_BROWN       equ 2
COL_DARK        equ 3
COL_RED         equ 4
COL_SKIN        equ 5
COL_BLUE        equ 6
COL_WHITE       equ 7
COL_YELLOW      equ 8
COL_ORANGE      equ 9
COL_GREEN       equ 10
COL_LGREEN      equ 11
COL_DGREEN      equ 12
COL_GOOMBA      equ 13
COL_TAN         equ 14
COL_GRAY        equ 15
COL_DGRAY       equ 16
COL_BLACK       equ 17
COL_NAVY        equ 18
COL_GOLD        equ 19
PAL_COUNT       equ 19                  ; entries 1..19 are reprogrammed

;---------------- drawing ----------------------------------------------
HUD_H           equ 16                  ; HUD strip height (map row 0)
GROUND_ROW      equ 10                  ; rows 10-11 are drawn fully by DrawMap
SKY_TOP         equ HUD_H               ; ClearSky fills y 16 .. 159
SKY_ROWS        equ GROUND_ROW*TILE-HUD_H
SPR_MIRROR      equ 1                   ; DrawSprite flag bits
SPR_OPAQUE      equ 2                   ; no transparent pixels: copy rows

;---------------- tile codes (Appendix A.2) --------------------------
T_SKY           equ 0
T_GROUND        equ 1
T_BRICK         equ 2
T_QCOIN         equ 3
T_QMUSH         equ 4
T_EMPTY         equ 5
T_PIPE_TL       equ 6
T_PIPE_TR       equ 7
T_PIPE_BL       equ 8
T_PIPE_BR       equ 9
T_STAIR         equ 10
T_COIN          equ 11
T_POLE          equ 12
T_POLETOP       equ 13                  ; extension: top of the pole with the flag

;---------------- scan codes (Appendix A.3) --------------------------
SC_ESC          equ 01h
SC_T            equ 14h                 ; debug: time = 5
SC_P            equ 19h
SC_ENTER        equ 1Ch
SC_LSHIFT       equ 2Ah
SC_C            equ 2Eh                 ; debug: coins = 99
SC_V            equ 2Fh                 ; debug: colour test (title screen)
SC_RSHIFT       equ 36h
SC_SPACE        equ 39h
SC_UP           equ 48h
SC_LEFT         equ 4Bh
SC_RIGHT        equ 4Dh
SC_DOWN         equ 50h

;---------------- physics, 8.8 fixed point --------------------------
; Appendix A.5 gives the values for 30 frames per second. The game runs at
; 35, so (as A.5 allows) every speed is scaled by 30/35 and every
; acceleration by (30/35)^2. Jump height, distances and timing in seconds
; stay the same as the table (jump = 60 px = 3.8 tiles).
;                                         A.5 value (30 fps)
ACCEL           equ 0018h               ; 0020h  0.125 -> 0.092
BRAKE           equ 002Fh               ; opposite key brakes faster
FRICTION        equ 000Ch               ; 0010h  0.0625
WALK_MAX        equ 0149h               ; 0180h  1.5   -> 1.29
RUN_MAX         equ 0225h               ; 0280h  2.5   -> 2.14
GRAVITY         equ 002Fh               ; 0040h  0.25  -> 0.184
JUMP_V          equ 0FB49h              ; FA80h -5.5   -> -4.71
JUMP_CUT        equ 0FE49h              ; FE00h -2.0   -> -1.71
FALL_MAX        equ 036Eh               ; 0400h  4.0   -> 3.43
STOMP_V         equ 0FD6Eh              ; FD00h -3.0   -> -2.57
STOMP_V_HELD    equ 0FC92h              ;       -4.0   -> -3.43 (Space held)
DEATH_HOP       equ 0FBB7h              ;       -5.0   -> -4.29 (about 48 px)
GOOMBA_SPD      equ 006Eh               ; 0080h  0.5
KOOPA_SPD       equ 00A5h               ; 00C0h  0.75
SHELL_SPD       equ 0292h               ; 0300h  3.0
MUSH_SPD        equ 00DBh               ; 0100h  1.0

;---------------- hero -------------------------------------------------
HERO_START_X    equ 32
GROUND_Y        equ 160                 ; top of row 10
HB_LEFT         equ 2                   ; hitbox = sprite x+2 .. x+13 (12 px wide)
HB_RIGHT        equ 13
FLAG_BASE_Y     equ 144                 ; top of the flag pole base block

;---------------- game limits (Appendix A.4) -------------------------
START_LIVES     equ 3
MAX_LIVES       equ 99
LEVEL_TIME      equ 300
INVULN_FRAMES   equ 70                  ; 2 s
FLAT_FRAMES     equ 35                  ; 1 s
KICK_GRACE      equ 9                   ; ticks (about 8 frames at 30 fps)
DEATH_FRAMES    equ 53                  ; 1.5 s
LIFELOST_FRAMES equ 70                  ; 2 s
WIN_FRAMES      equ 35                  ; each part of the win sequence, 1 s
MAX_ENEMIES     equ 8
MAX_ITEMS       equ 2
SCORE_MAX_HI    equ 000Fh               ; 999999 = 000F423Fh
SCORE_MAX_LO    equ 423Fh

;---------------- reasons for death -----------------------------------
DIE_NONE        equ 0
DIE_ENEMY       equ 1
DIE_PIT         equ 2
DIE_TIME        equ 3

;---------------- game states (index into update_table and draw_table) ---------------
ST_TITLE        equ 0
ST_PLAYING      equ 1
ST_PAUSED       equ 2
ST_DYING        equ 3
ST_LIFELOST     equ 4
ST_WIN          equ 5
ST_COMPLETE     equ 6
ST_GAMEOVER     equ 7
ST_EXIT         equ 8

;---------------- entity record layout (enemies and mushrooms) -------
E_TYPE          equ 0                   ; byte
E_STATE         equ 1                   ; byte
E_X             equ 2                   ; word, whole pixels
E_XF            equ 4                   ; byte, fraction of x
E_DIR           equ 5                   ; byte, 0 = left, 1 = right
E_Y             equ 6                   ; word
E_YF            equ 8                   ; byte
E_TIMER         equ 9                   ; byte, flat timer / kick grace
E_SPEED         equ 10                  ; word 8.8, always positive
E_VY            equ 12                  ; word 8.8
E_GROUND        equ 14                  ; byte, 1 = standing on a tile
E_SIZE          equ 16

TY_NONE         equ 0
TY_GOOMBA       equ 1
TY_KOOPA        equ 2
TY_MUSH         equ 3

ES_IDLE         equ 0                   ; waiting to be activated
ES_WALK         equ 1
ES_FLAT         equ 2                   ; stomped Goomba
ES_SHELL        equ 3                   ; stationary shell
ES_SLIDE        equ 4                   ; sliding shell

DIR_LEFT        equ 0
DIR_RIGHT       equ 1

;---------------- helper macros (only push the arguments and call) ---
%macro TEXT 5                           ; x, y, string, colour, scale
        push    %1
        push    %2
        push    %3
        push    %4
        push    %5
        call    DrawTextShadow
%endmacro

%macro TEXTC 4                          ; y, string, colour, scale (centred)
        push    %1
        push    %2
        push    %3
        push    %4
        call    DrawTextCenter
%endmacro

%macro FILL 5                           ; x, y, w, h, colour
        push    %1
        push    %2
        push    %3
        push    %4
        push    %5
        call    FillRect
%endmacro

%macro SPRITE 4                         ; x, y, descriptor, flags
        push    %1
        push    %2
        push    %3
        push    %4
        call    DrawSprite
%endmacro
