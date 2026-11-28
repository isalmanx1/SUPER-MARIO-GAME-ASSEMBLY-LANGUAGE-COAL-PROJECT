;=====================================================================
; STATES.ASM - Modules 14 and 15: the state machine, every screen,
;              new game / level reset, death and win sequences
;
;   Every state has two procedures, reached through two jump tables:
;     Up<State>  - the logic, run once for every timer tick (35 per s)
;     Dr<State>  - the picture, run once per drawn frame
;   Screens that do not move (title, pause, life lost, level complete,
;   game over) are drawn only when screen_dirty is set; the frame
;   buffer keeps the picture between frames.
;=====================================================================

;---------------------------------------------------------------------
; NewGame
; Purpose : score, coins and lives back to the start, then ResetLevel
; Inputs  : none   Outputs : game variables   Changes : nothing
;---------------------------------------------------------------------
NewGame:
        mov     word [score_lo],0
        mov     word [score_hi],0
        mov     word [coins],0
        mov     word [lives],START_LIVES
        call    ResetLevel
        ret

;---------------------------------------------------------------------
; ResetLevel
; Purpose : map, enemies, mushrooms, clock, camera and Mario back to the
;           start of the level (score, coins and lives are kept)
; Inputs  : none   Outputs : game variables   Changes : nothing
;---------------------------------------------------------------------
ResetLevel:
        call    ResetMap
        call    ResetEnemies
        call    ClearItems
        call    ResetHero
        mov     word [camera_x],0
        mov     word [time_left],LEVEL_TIME
        mov     word [clock_acc],0
        ret

;---------------------------------------------------------------------
; UpdateClock
; Purpose : frame step 6 - one second off the clock every 35 ticks,
;           and the invulnerability countdown (called once per tick)
; Inputs  : clock_acc   Outputs : time_left, hero_invuln
; Changes : nothing
;---------------------------------------------------------------------
UpdateClock:
        inc     word [clock_acc]
        cmp     word [clock_acc],FPS
        jb      .invuln
        mov     word [clock_acc],0
%ifdef SHOW_FPS
        mov     ax,[render_counter]
        push    ax
        sub     ax,[fps_mark]
        mov     [fps_shown],ax
        pop     word [fps_mark]
%endif
        cmp     word [time_left],0
        je      .invuln
        dec     word [time_left]
.invuln:
        cmp     word [hero_invuln],0
        je      .done
        dec     word [hero_invuln]
.done:  ret

;---------------------------------------------------------------------
; DrawScene
; Purpose : frame step 9 - sky, tiles, items, enemies, Mario, HUD.
;           Only rows 16-159 are cleared: the HUD (rows 0-15) and the
;           ground rows (160-191) are always drawn over completely.
; Inputs  : everything   Outputs : frame buffer   Changes : nothing
;---------------------------------------------------------------------
DrawScene:
        pusha
        push    word SKY_TOP
        push    word SKY_ROWS
        push    word COL_SKY
        call    ClearRows               ; REP STOSW
        push    word PLAY_BOTTOM
        push    word SCREEN_H-PLAY_BOTTOM
        push    word COL_BLACK
        call    ClearRows               ; black strip under the map
        call    DrawMap
        call    DrawItems
        call    DrawEnemies
        call    DrawHero
        call    DrawHUD                 ; last, so it stays on top
        popa
        ret

;=====================================================================
; STATE: TITLE
;=====================================================================
UpTitle:
        pusha
        push    word SC_UP
        call    KeyHit
        or      ax,ax
        jz      .noUp
        mov     byte [menu_sel],0
        mov     byte [screen_dirty],1
.noUp:  push    word SC_DOWN
        call    KeyHit
        or      ax,ax
        jz      .noDown
        mov     byte [menu_sel],1
        mov     byte [screen_dirty],1
.noDown:
        mov     al,[keys+SC_V]          ; debug: colour test while V held
        cmp     al,[colour_test_on]
        je      .noV
        mov     [colour_test_on],al
        mov     byte [screen_dirty],1
.noV:   push    word SC_ESC
        call    KeyHit
        or      ax,ax
        jnz     .exit
        push    word SC_ENTER
        call    KeyHit
        or      ax,ax
        jz      .done
        cmp     byte [menu_sel],0
        jne     .exit
        call    NewGame                 ; START GAME
        push    word ST_PLAYING
        call    SetState
        jmp     .done
.exit:  push    word ST_EXIT
        call    SetState
.done:  popa
        ret

DrTitle:
        cmp     byte [screen_dirty],0
        je      .done
        mov     byte [screen_dirty],0
        cmp     byte [colour_test_on],0
        je      .title
        call    DrawColourTest
        ret
.title: call    DrawTitleScreen
.done:  ret

;---------------------------------------------------------------------
; DrawTitleScreen
; Purpose : title, menu with highlight, team roll numbers, a little scene
; Inputs  : menu_sel   Outputs : frame buffer   Changes : nothing
;---------------------------------------------------------------------
DrawTitleScreen:
        pusha
        push    word COL_NAVY
        call    ClearFrame
        ; two rows of ground tiles along the bottom
        xor     bx,bx
.ground:
        SPRITE  bx,168,desc_ground,SPR_OPAQUE
        SPRITE  bx,184,desc_ground,SPR_OPAQUE
        add     bx,TILE
        cmp     bx,SCREEN_W
        jl      .ground
        SPRITE  20,152,desc_small_stand,0
        SPRITE  284,152,desc_goomba,0
        SPRITE  20,104,desc_qblock,SPR_OPAQUE
        SPRITE  284,104,desc_brick,SPR_OPAQUE
        push    word COL_GOLD
        call    DrawBorder
        TEXTC   14,str_title1,COL_RED,3
        TEXTC   42,str_title2,COL_YELLOW,2
        TEXTC   62,str_subtitle,COL_GRAY,1
        ; menu: the selected line is yellow with arrows
        mov     ax,str_menu_start
        mov     bx,COL_WHITE
        cmp     byte [menu_sel],0
        jne     .startDone
        mov     ax,str_menu_start_sel
        mov     bx,COL_YELLOW
.startDone:
        TEXTC   82,ax,bx,1
        mov     ax,str_menu_exit
        mov     bx,COL_WHITE
        cmp     byte [menu_sel],1
        jne     .exitDone
        mov     ax,str_menu_exit_sel
        mov     bx,COL_YELLOW
.exitDone:
        TEXTC   96,ax,bx,1
        TEXTC   114,str_team,COL_GRAY,1
        TEXTC   125,str_team1,COL_LGREEN,1
        TEXTC   136,str_team2,COL_LGREEN,1
        TEXTC   152,str_course,COL_WHITE,1
        popa
        ret

;---------------------------------------------------------------------
; DrawColourTest
; Purpose : Module 2 test screen - one box per game colour with its number
; Inputs  : none   Outputs : frame buffer   Changes : nothing
;---------------------------------------------------------------------
DrawColourTest:
        pusha
        push    word COL_BLACK
        call    ClearFrame
        TEXTC   4,str_colour_test,COL_WHITE,1
        mov     cx,1                    ; CX = colour index 1..19
.box:   mov     ax,cx
        dec     ax
        xor     dx,dx
        mov     bx,5
        div     bx                      ; AX = grid row, DX = grid column
        mov     si,dx
        shl     si,6                    ; column * 64
        add     si,8
        mov     di,ax
        mov     bx,ax
        shl     di,5                    ; row * 44 = row*32 + row*8 + row*4
        shl     bx,3
        add     di,bx
        shr     bx,1
        add     di,bx
        add     di,20
        FILL    si,di,48,32,cx
        push    cx
        push    word 0
        push    word 2
        push    word num_buf
        call    NumToStr
        add     di,34
        TEXT    si,di,num_buf,COL_WHITE,1
        inc     cx
        cmp     cx,PAL_COUNT
        jbe     .box
        popa
        ret

;=====================================================================
; STATE: PLAYING  (one tick of the frame order of Section 5.13;
;                  steps 9-10 are DrawScene and PresentFrame)
;=====================================================================
UpPlaying:
        pusha
        push    word SC_ESC
        call    KeyHit
        or      ax,ax
        jz      .noEsc
        push    word ST_TITLE
        call    SetState
        jmp     .done
.noEsc: push    word SC_P
        call    KeyHit
        or      ax,ax
        jz      .noPause
        push    word ST_PAUSED
        call    SetState
        jmp     .done
.noPause:
        ; debug keys, listed in the README
        push    word SC_T
        call    KeyHit
        or      ax,ax
        jz      .noDebugT
        mov     word [time_left],5
.noDebugT:
        push    word SC_C
        call    KeyHit
        or      ax,ax
        jz      .noDebugC
        mov     word [coins],99
.noDebugC:
        call    UpdateHero              ; 3. Mario
        call    UpdateEnemies           ; 4. enemies, shells, mushrooms
        call    UpdateItems
        call    ResolveHeroEnemies      ; 5. stomp, damage, kick
        call    ResolveHeroItems        ;    collect mushroom
        call    ScanHeroTiles           ;    collect coins, touch pole
        call    UpdateClock             ; 6. clock and invulnerability
        ; 7. death (damage, pit, time) and flag pole
        cmp     word [time_left],0
        jne     .timeOk
        cmp     byte [die_request],DIE_NONE
        jne     .timeOk
        mov     byte [die_request],DIE_TIME
.timeOk:
        cmp     word [hero_y],PLAY_BOTTOM
        jl      .notPit
        mov     byte [die_request],DIE_PIT
.notPit:
        cmp     byte [die_request],DIE_NONE
        je      .alive
        call    StartDeath
        jmp     .camera
.alive: cmp     byte [flag_touched],0
        je      .camera
        call    StartWin
.camera:
        call    UpdateCamera            ; 8. camera
.done:  popa
        ret

;=====================================================================
; STATE: PAUSED - nothing moves, the picture stays with a box on it
;=====================================================================
UpPaused:
        pusha
        push    word SC_P
        call    KeyHit
        or      ax,ax
        jz      .noResume
        push    word ST_PLAYING
        call    SetState
        jmp     .done
.noResume:
        push    word SC_ESC
        call    KeyHit
        or      ax,ax
        jz      .done
        push    word ST_TITLE
        call    SetState
.done:  popa
        ret

DrPaused:
        cmp     byte [screen_dirty],0
        je      .done
        mov     byte [screen_dirty],0
        call    DrawScene
        FILL    56,66,208,52,COL_GOLD
        FILL    60,70,200,44,COL_NAVY
        TEXTC   76,str_paused,COL_YELLOW,2
        TEXTC   100,str_pause_help,COL_WHITE,1
.done:  ret

;=====================================================================
; STATE: DYING - Mario hops (or keeps falling), no collisions
;=====================================================================
UpDying:
        pusha
        mov     ax,[hero_vy]
        add     ax,GRAVITY
        cmp     ax,FALL_MAX
        jle     .vyOk
        mov     ax,FALL_MAX
.vyOk:  mov     [hero_vy],ax
        add     [hero_yf],al
        mov     al,ah
        cbw
        adc     [hero_y],ax
        dec     word [state_timer]
        jnz     .done
        dec     word [lives]            ; 5.8 step 3
        jz      .gameOver
        mov     word [state_timer],LIFELOST_FRAMES
        push    word ST_LIFELOST
        call    SetState
        jmp     .done
.gameOver:
        push    word ST_GAMEOVER
        call    SetState
.done:  popa
        ret

;=====================================================================
; STATE: LIFE LOST - world name, Mario icon and lives for about 2 s
;=====================================================================
UpLifeLost:
        dec     word [state_timer]
        jnz     .done
        call    ResetLevel
        push    word ST_PLAYING
        call    SetState
.done:  ret

DrLifeLost:
        cmp     byte [screen_dirty],0
        je      .done
        mov     byte [screen_dirty],0
        pusha
        push    word COL_BLACK
        call    ClearFrame
        push    word COL_RED
        call    DrawBorder
        TEXTC   60,str_world_big,COL_WHITE,2
        SPRITE  128,94,desc_small_stand,0
        TEXT    156,98,str_x,COL_WHITE,2
        push    word [lives]
        push    word 0
        push    word 2
        push    word num_buf
        call    NumToStr
        TEXT    176,98,num_buf,COL_WHITE,2
        TEXTC   140,str_get_ready,COL_YELLOW,1
        popa
.done:  ret

;=====================================================================
; STATE: WIN SEQUENCE - slide down the pole, then walk right
;=====================================================================
UpWin:
        pusha
        call    HeroHeight
        mov     cx,ax
        cmp     byte [win_phase],0
        jne     .walk
        ;---- part 1: slide down to the base block
        mov     byte [hero_on_ground],0
        mov     bx,FLAG_BASE_Y
        sub     bx,cx                   ; BX = lowest y on the pole
        mov     ax,[hero_y]
        add     ax,3
        cmp     ax,bx
        jle     .slideSet
        mov     ax,bx
.slideSet:
        mov     [hero_y],ax
        dec     word [state_timer]
        jnz     .done
        cmp     ax,bx
        je      .startWalk
        mov     word [state_timer],1    ; not at the bottom yet
        jmp     .done
.startWalk:
        mov     byte [win_phase],1
        mov     word [state_timer],WIN_FRAMES
        mov     word [hero_vx],WALK_MAX ; only used to choose the run pose
        jmp     .done
        ;---- part 2: walk to the right and step off the base block
.walk:  mov     ax,[hero_x]
        inc     ax
        test    word [state_timer],1    ; 1.5 px per tick on average
        jz      .walkStep
        inc     ax
.walkStep:
        cmp     ax,HERO_MAX_X
        jle     .walkSet
        mov     ax,HERO_MAX_X
.walkSet:
        mov     [hero_x],ax
        mov     ax,[hero_vy]
        add     ax,GRAVITY
        mov     [hero_vy],ax
        call    HeroMoveY
        dec     word [state_timer]
        jnz     .done
        ;---- finished: he disappears, time bonus, level complete
        mov     byte [hero_visible],0
        mov     ax,[time_left]
        mov     bx,50
        mul     bx                      ; 300 * 50 still fits in 16 bits
        mov     [time_bonus],ax
        push    ax
        call    AddScore
        push    word ST_COMPLETE
        call    SetState
.done:  popa
        ret

;=====================================================================
; STATE: LEVEL COMPLETE - score, coins, time left x 50 bonus
;=====================================================================
UpComplete:
UpGameOver:                             ; both screens wait for Enter
        pusha
        push    word SC_ENTER
        call    KeyHit
        or      ax,ax
        jz      .done
        push    word ST_TITLE
        call    SetState
.done:  popa
        ret

DrComplete:
        cmp     byte [screen_dirty],0
        je      .done
        mov     byte [screen_dirty],0
        pusha
        push    word COL_NAVY
        call    ClearFrame
        push    word COL_GOLD
        call    DrawBorder
        TEXTC   24,str_complete,COL_YELLOW,2
        TEXTC   46,str_world_big,COL_WHITE,1
        ; coins
        TEXT    64,70,str_coins_lbl,COL_WHITE,1
        push    word 200
        push    word 70
        push    word [coins]
        push    word 2
        call    DrawNumber
        ; time left
        TEXT    64,84,str_time_left,COL_WHITE,1
        push    word 200
        push    word 84
        push    word [time_left]
        push    word 3
        call    DrawNumber
        ; time bonus = time x 50
        TEXT    64,98,str_bonus,COL_WHITE,1
        push    word [time_bonus]
        push    word 0
        push    word 5
        push    word num_buf
        call    NumToStr
        push    word num_buf
        call    SkipZeros
        TEXT    200,98,ax,COL_LGREEN,1
        ; final score
        FILL    64,114,192,1,COL_WHITE
        TEXT    64,122,str_final,COL_YELLOW,1
        push    word [score_lo]
        push    word [score_hi]
        push    word 6
        push    word num_buf
        call    NumToStr
        TEXT    200,122,num_buf,COL_YELLOW,1
        TEXTC   160,str_press_enter,COL_WHITE,1
        popa
.done:  ret

;=====================================================================
; STATE: GAME OVER
;=====================================================================
DrGameOver:
        cmp     byte [screen_dirty],0
        je      .done
        mov     byte [screen_dirty],0
        pusha
        push    word COL_BLACK
        call    ClearFrame
        push    word COL_RED
        call    DrawBorder
        TEXTC   50,str_game_over,COL_RED,3
        TEXTC   100,str_final,COL_WHITE,1
        push    word [score_lo]
        push    word [score_hi]
        push    word 6
        push    word num_buf
        call    NumToStr
        TEXTC   114,num_buf,COL_YELLOW,2
        TEXTC   160,str_press_enter,COL_WHITE,1
        popa
.done:  ret
