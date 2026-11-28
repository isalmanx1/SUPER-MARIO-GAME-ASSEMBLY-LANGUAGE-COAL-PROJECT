;=====================================================================
; DATA.ASM - all initialised data, grouped by purpose
;=====================================================================

;---------------- system -----------------------------------------------
fb_seg          dw 0                    ; segment of the frame buffer
old_int8        dd 0                    ; original timer vector
old_int9        dd 0                    ; original keyboard vector
tick_count      dw 0                    ; incremented by TimerISR
pit_accum       dw 0                    ; decides when to call the BIOS
last_tick       dw 0
frame_delta     dw 1                    ; ticks since the last frame (1..4)
render_counter  dw 0                    ; frames drawn (used for blinking)
%ifdef SHOW_FPS
fps_shown       dw 0                    ; test build only
fps_mark        dw 0
%endif
kbd_e0          db 0                    ; 1 = last byte was E0h

;---------------- state machine ---------------------------------------
game_state      dw ST_TITLE
state_timer     dw 0                    ; frames left in timed states
menu_sel        db 0                    ; 0 = START GAME, 1 = EXIT
win_phase       db 0                    ; 0 = slide, 1 = walk
screen_dirty    db 1                    ; 1 = static screen must be drawn
colour_test_on  db 0                    ; title: V held, colour test shown
; two jump tables indexed by the state number: logic (run once per timer
; tick) and picture (run once per drawn frame)
update_table    dw UpTitle, UpPlaying, UpPaused, UpDying
                dw UpLifeLost, UpWin, UpComplete, UpGameOver
draw_table      dw DrTitle, DrawScene, DrPaused, DrawScene
                dw DrLifeLost, DrawScene, DrComplete, DrGameOver

;---------------- hero --------------------------------------------------
hero_x          dw HERO_START_X         ; world x, whole pixels
hero_xf         db 0                    ; fraction of x
hero_y          dw GROUND_Y-16          ; top of the sprite
hero_yf         db 0
hero_vx         dw 0                    ; 8.8 signed
hero_vy         dw 0                    ; 8.8 signed
hero_on_ground  db 1
hero_hp         db 1                    ; 1 = Small, 2 = Super
hero_invuln     dw 0                    ; frames of blinking left
stomp_chain     dw 0
hero_facing     db 0                    ; 0 = right, 1 = left (mirror)
hero_visible    db 1
hero_prev_bottom dw 0                   ; feet y in the previous frame
die_request     db DIE_NONE
flag_touched    db 0
pole_col        dw 0
hero_sprites    dw desc_small_stand, desc_small_run, desc_small_jump
                dw desc_super_stand, desc_super_run, desc_super_jump

;---------------- camera ------------------------------------------------
camera_x        dw 0

;---------------- score, clock, lives ----------------------------------
score_lo        dw 0                    ; 32-bit score
score_hi        dw 0
coins           dw 0
lives           dw START_LIVES
time_left       dw LEVEL_TIME
clock_acc       dw 0                    ; ticks towards the next second
time_bonus      dw 0
stomp_table     dw 100, 200, 400, 500, 800, 1000, 2000, 4000, 5000, 8000
flag_points     dw 5000, 5000, 5000, 5000   ; feet in rows 0-3 (top)
                dw 2000, 800, 400, 400      ; rows 4, 5, 6, 7
                dw 100, 100, 100, 100       ; rows 8+ (bottom)

;---------------- coin popping out of a "?" block ----------------------
coin_pop_x      dw 0
coin_pop_y      dw 0
coin_pop_timer  dw 0

;---------------- HUD cache --------------------------------------------
hud_valid       db 0                    ; 0 = hud_cache not drawn yet
hud_last        dw 0,0,0,0,0,0          ; score lo/hi, coins, time, lives, hp

;---------------- tiles -------------------------------------------------
;                  0 1 2 3 4 5 6 7 8 9 10 11 12 13
solid_table     db 0,1,1,1,1,1,1,1,1,1,1, 0, 0, 0
opaque_table    db 0,SPR_OPAQUE,SPR_OPAQUE,SPR_OPAQUE,SPR_OPAQUE,SPR_OPAQUE
                db 0,0,0,0,SPR_OPAQUE,0,0,0   ; pipes, coin, pole have holes
tile_desc       dw 0, desc_ground, desc_brick, desc_qblock, desc_qblock
                dw desc_empty, desc_pipe_tl, desc_pipe_tr, desc_pipe_bl
                dw desc_pipe_br, desc_stair, desc_coin, desc_pole
                dw desc_pole_top

%include "map.inc"

;---------------- enemies: start positions (copied on every reset) -----
; type, state, x, x frac, dir, y, y frac, timer, speed, vy, ground, pad
%macro ENEMY 3                          ; type, x, speed
        db      %1, ES_IDLE
        dw      %2
        db      0, DIR_LEFT
        dw      GROUND_Y-16
        db      0, 0
        dw      %3, 0
        db      1, 0
%endmacro
enemy_start:
        ENEMY   TY_GOOMBA, 15*16, GOOMBA_SPD  ; under the first bricks
        ENEMY   TY_KOOPA,  23*16, KOOPA_SPD   ; after the first pit
        ENEMY   TY_GOOMBA, 25*16, GOOMBA_SPD  ; pair for the stomp chain
        ENEMY   TY_GOOMBA, 26*16, GOOMBA_SPD  ;   and the shell kill
        ENEMY   TY_GOOMBA, 42*16, GOOMBA_SPD  ; after the second pit
        ENEMY   TY_KOOPA,  47*16, KOOPA_SPD   ; under the second bricks
        times   (MAX_ENEMIES-6)*E_SIZE db 0   ; unused records

;---------------- palette: R, G, B (0..63) for colours 1..19 -----------
palette_data:
        db      23,37,63                ;  1 sky
        db      44,20,4                 ;  2 brick brown
        db      8,4,0                   ;  3 outline
        db      54,8,4                  ;  4 red
        db      63,42,28                ;  5 skin
        db      8,14,48                 ;  6 blue
        db      63,63,63                ;  7 white
        db      63,52,10                ;  8 yellow
        db      58,30,2                 ;  9 orange
        db      6,40,6                  ; 10 green
        db      32,60,20                ; 11 light green
        db      0,22,0                  ; 12 dark green
        db      36,18,6                 ; 13 goomba brown
        db      60,46,30                ; 14 tan
        db      40,40,44                ; 15 gray
        db      22,22,24                ; 16 dark gray
        db      0,0,0                   ; 17 black
        db      4,4,18                  ; 18 navy
        db      63,48,0                 ; 19 gold

;---------------- letters used in the art and their colours ------------
color_chars:
        db      '.',0, 'U',1, 'C',2, 'K',3, 'R',4, 'S',5, 'B',6, 'W',7
        db      'Y',8, 'O',9, 'G',10, 'L',11, 'D',12, 'N',13, 'T',14
        db      'A',15, 'H',16, 'X',17
        db      0                       ; end of list

;---------------- strings ----------------------------------------------
msg_no_memory   db 'Not enough memory for the frame buffer.',13,10,'$'
str_score       db 'SCORE',0
str_coins       db 'COINS',0
str_world       db 'WORLD',0
str_time        db 'TIME',0
str_lives       db 'LIVES',0
str_health      db 'HEALTH',0
str_x           db 'x',0
str_world_no    db '1-1',0
str_world_big   db 'WORLD 1-1',0
str_title1      db 'SUPER MARIO',0
str_title2      db 'E N G I N E',0
str_subtitle    db 'A 16-BIT PLATFORM GAME IN X86 ASM',0
str_menu_start  db '  START GAME  ',0
str_menu_start_sel db '> START GAME <',0
str_menu_exit   db '     EXIT     ',0
str_menu_exit_sel db '>    EXIT    <',0
str_team        db 'TEAM MEMBERS',0
str_team1       db '25F-0505',0
str_team2       db '25F-0680',0
str_course      db 'EL2003 COAL - FAST NUCES CFD',0
str_colour_test db 'COLOUR TEST (RELEASE V)',0
str_paused      db 'PAUSED',0
str_pause_help  db 'P: RESUME    ESC: TITLE',0
str_get_ready   db 'GET READY!',0
str_complete    db 'LEVEL COMPLETE!',0
str_coins_lbl   db 'COINS',0
str_time_left   db 'TIME LEFT',0
str_bonus       db 'TIME BONUS (x50)',0
str_final       db 'FINAL SCORE',0
str_press_enter db 'PRESS ENTER FOR THE TITLE',0
str_game_over   db 'GAME OVER',0
