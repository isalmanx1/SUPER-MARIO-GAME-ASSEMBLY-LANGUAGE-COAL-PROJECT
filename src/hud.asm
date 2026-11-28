;=====================================================================
; HUD.ASM - Module 13: score (32-bit), coins, lives and the HUD strip
;=====================================================================

;---------------------------------------------------------------------
; AddScore
; Purpose : the only way points are added. 32-bit add with ADD/ADC,
;           then clamp to 999,999
; Inputs  : [stack] points   Outputs : score_lo, score_hi
; Changes : nothing
;---------------------------------------------------------------------
%define ARG_POINTS word [bp+4]
AddScore:
        push    bp
        mov     bp,sp
        pusha
        mov     ax,ARG_POINTS
        add     [score_lo],ax
        adc     word [score_hi],0       ; carry into the high word
        cmp     word [score_hi],SCORE_MAX_HI
        jb      .ok
        ja      .clamp
        cmp     word [score_lo],SCORE_MAX_LO
        jbe     .ok
.clamp: mov     word [score_hi],SCORE_MAX_HI
        mov     word [score_lo],SCORE_MAX_LO
.ok:    popa
        pop     bp
        ret     2

;---------------------------------------------------------------------
; AddLife
; Purpose : one extra life, never more than 99
; Inputs  : lives   Outputs : lives   Changes : nothing
;---------------------------------------------------------------------
AddLife:
        cmp     word [lives],MAX_LIVES
        jae     .done
        inc     word [lives]
.done:  ret

;---------------------------------------------------------------------
; AddCoin
; Purpose : coins + 1; at 100 coins: counter back to 0 and +1 life
; Inputs  : coins   Outputs : coins, lives   Changes : nothing
;---------------------------------------------------------------------
AddCoin:
        inc     word [coins]
        cmp     word [coins],100
        jb      .done
        mov     word [coins],0
        call    AddLife
.done:  ret

;---------------------------------------------------------------------
; DrawNumber
; Purpose : convert a 16-bit number with NumToStr and draw it
; Inputs  : [stack] x, y, value, digits   Outputs : none
; Changes : nothing
;---------------------------------------------------------------------
%define ARG_X     word [bp+10]
%define ARG_Y     word [bp+8]
%define ARG_VALUE word [bp+6]
%define ARG_DIG   word [bp+4]
DrawNumber:
        push    bp
        mov     bp,sp
        pusha
        push    ARG_VALUE
        push    word 0
        push    ARG_DIG
        push    word num_buf
        call    NumToStr
        TEXT    ARG_X,ARG_Y,num_buf,COL_WHITE,1
        popa
        pop     bp
        ret     8

;---------------------------------------------------------------------
; DrawHUD
; Purpose : top 16-pixel strip: SCORE, COINS, WORLD, TIME, LIVES, HEALTH.
;           Drawing ~90 characters every frame is slow, so the finished
;           strip is kept in hud_cache. It is only drawn again when one
;           of the shown values changed; otherwise the cache is copied
;           to the frame with one REP MOVSW (the HUD is drawn last, so it
;           always stays on top).
; Inputs  : game variables   Outputs : frame buffer rows 0-15
; Changes : nothing
;---------------------------------------------------------------------
DrawHUD:
        pusha
        push    ds
        push    es
        ;---- has anything on the HUD changed since the last drawing?
        cmp     byte [hud_valid],0
        je      .redraw
        mov     ax,[score_lo]
        cmp     ax,[hud_last+0]
        jne     .redraw
        mov     ax,[score_hi]
        cmp     ax,[hud_last+2]
        jne     .redraw
        mov     ax,[coins]
        cmp     ax,[hud_last+4]
        jne     .redraw
        mov     ax,[time_left]
        cmp     ax,[hud_last+6]
        jne     .redraw
        mov     ax,[lives]
        cmp     ax,[hud_last+8]
        jne     .redraw
        mov     al,[hero_hp]
        xor     ah,ah
        cmp     ax,[hud_last+10]
        jne     .redraw
        ;---- nothing changed: cache -> frame buffer
        mov     es,[fb_seg]
        xor     di,di
        mov     si,hud_cache
        mov     cx,SCREEN_W*HUD_H/2
        cld
        rep     movsw
        jmp     .done
.redraw:
        call    DrawHUDText
        ;---- remember the values and save the strip: frame buffer -> cache
        mov     ax,[score_lo]
        mov     [hud_last+0],ax
        mov     ax,[score_hi]
        mov     [hud_last+2],ax
        mov     ax,[coins]
        mov     [hud_last+4],ax
        mov     ax,[time_left]
        mov     [hud_last+6],ax
        mov     ax,[lives]
        mov     [hud_last+8],ax
        mov     al,[hero_hp]
        xor     ah,ah
        mov     [hud_last+10],ax
        mov     byte [hud_valid],1
        mov     ax,[fb_seg]
        push    cs
        pop     es                      ; ES:DI = cache in our segment
        mov     di,hud_cache
        mov     ds,ax                   ; DS:SI = frame buffer (set DS last)
        xor     si,si
        mov     cx,SCREEN_W*HUD_H/2
        cld
        rep     movsw
.done:  pop     es
        pop     ds
        popa
        ret

;---------------------------------------------------------------------
; DrawHUDText
; Purpose : draw the HUD strip from scratch over a sky background
; Inputs  : game variables   Outputs : frame buffer rows 0-15
; Changes : nothing
;---------------------------------------------------------------------
DrawHUDText:
        pusha
        FILL    0,0,SCREEN_W,HUD_H,COL_SKY
        TEXT    8,0,str_score,COL_YELLOW,1
        TEXT    72,0,str_coins,COL_YELLOW,1
        TEXT    120,0,str_world,COL_YELLOW,1
        TEXT    176,0,str_time,COL_YELLOW,1
        TEXT    216,0,str_lives,COL_YELLOW,1
        TEXT    264,0,str_health,COL_YELLOW,1
        ; values on the second line (y = 7, so the shadow stays in the strip)
        ; score: 6 digits from the 32-bit value
        push    word [score_lo]
        push    word [score_hi]
        push    word 6
        push    word num_buf
        call    NumToStr
        TEXT    8,7,num_buf,COL_WHITE,1
        ; coins and lives as "x" + 2 digits
        TEXT    72,7,str_x,COL_WHITE,1
        push    word 80
        push    word 7
        push    word [coins]
        push    word 2
        call    DrawNumber
%ifdef SHOW_FPS
        push    word 128
        push    word 7
        push    word [fps_shown]
        push    word 3
        call    DrawNumber
%else
        TEXT    128,7,str_world_no,COL_WHITE,1
%endif
        push    word 180
        push    word 7
        push    word [time_left]
        push    word 3
        call    DrawNumber
        TEXT    216,7,str_x,COL_WHITE,1
        push    word 224
        push    word 7
        push    word [lives]
        push    word 2
        call    DrawNumber
        ; health: two hearts, the second is filled only for Super Mario
        SPRITE  272,7,desc_heart_full,0
        mov     bx,desc_heart_empty
        cmp     byte [hero_hp],2
        jne     .second
        mov     bx,desc_heart_full
.second:
        SPRITE  282,7,bx,0
        popa
        ret
