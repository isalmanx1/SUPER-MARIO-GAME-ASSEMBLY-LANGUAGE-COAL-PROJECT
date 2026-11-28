;=====================================================================
; ENEMIES.ASM - Modules 10 (part) and 11: enemy records, movement,
;               shells, rectangle overlap and Mario-vs-enemy rules
;               Every record is E_SIZE bytes; SI/DI point at a record and
;               fields are reached with based addressing [si+E_X] etc.
;=====================================================================

;---------------------------------------------------------------------
; ResetEnemies
; Purpose : copy the start table over the working enemy table
; Inputs  : enemy_start   Outputs : enemy_table   Changes : nothing
;---------------------------------------------------------------------
ResetEnemies:
        pusha
        mov     si,enemy_start
        mov     di,enemy_table
        mov     cx,MAX_ENEMIES*E_SIZE
        cld
        rep     movsb
        popa
        ret

;---------------------------------------------------------------------
; RectOverlap
; Purpose : do two rectangles overlap?
; Inputs  : [stack] ax, ay, aw, ah, bx, by, bw, bh
; Outputs : AX = 1 overlap, 0 no overlap   Changes : AX
;---------------------------------------------------------------------
%define ARG_AX word [bp+18]
%define ARG_AY word [bp+16]
%define ARG_AW word [bp+14]
%define ARG_AH word [bp+12]
%define ARG_BX word [bp+10]
%define ARG_BY word [bp+8]
%define ARG_BW word [bp+6]
%define ARG_BH word [bp+4]
RectOverlap:
        push    bp
        mov     bp,sp
        pusha
        mov     ax,ARG_BX               ; a.x < b.x + b.w ?
        add     ax,ARG_BW
        cmp     ARG_AX,ax
        jge     .no
        mov     ax,ARG_AX               ; b.x < a.x + a.w ?
        add     ax,ARG_AW
        cmp     ARG_BX,ax
        jge     .no
        mov     ax,ARG_BY               ; a.y < b.y + b.h ?
        add     ax,ARG_BH
        cmp     ARG_AY,ax
        jge     .no
        mov     ax,ARG_AY               ; b.y < a.y + a.h ?
        add     ax,ARG_AH
        cmp     ARG_BY,ax
        jge     .no
        mov     ax,1
        jmp     .ret
.no:    xor     ax,ax
.ret:   mov     [bp-2],ax
        popa
        pop     bp
        ret     16

;---------------------------------------------------------------------
; HeroTouchesBox
; Purpose : does Mario's hitbox (x+2, y, 12, height) overlap a box?
; Inputs  : [stack] x, y, w, h of the box   Outputs : AX = 1 / 0
; Changes : AX
;---------------------------------------------------------------------
%define ARG_X word [bp+10]
%define ARG_Y word [bp+8]
%define ARG_W word [bp+6]
%define ARG_H word [bp+4]
HeroTouchesBox:
        push    bp
        mov     bp,sp
        pusha
        call    HeroHeight
        mov     bx,[hero_x]
        add     bx,HB_LEFT
        push    bx
        push    word [hero_y]
        push    word HB_RIGHT-HB_LEFT+1
        push    ax
        push    ARG_X
        push    ARG_Y
        push    ARG_W
        push    ARG_H
        call    RectOverlap
        mov     [bp-2],ax
        popa
        pop     bp
        ret     8

;---------------------------------------------------------------------
; EnemiesTouch
; Purpose : do two enemy records overlap? (hitbox x+1, y+2, 14 x 14)
; Inputs  : [stack] record A, record B   Outputs : AX = 1 / 0
; Changes : AX
;---------------------------------------------------------------------
%define ARG_RA word [bp+6]
%define ARG_RB word [bp+4]
EnemiesTouch:
        push    bp
        mov     bp,sp
        pusha
        mov     si,ARG_RA
        mov     di,ARG_RB
        mov     ax,[si+E_X]
        inc     ax
        push    ax
        mov     ax,[si+E_Y]
        add     ax,2
        push    ax
        push    word 14
        push    word 14
        mov     ax,[di+E_X]
        inc     ax
        push    ax
        mov     ax,[di+E_Y]
        add     ax,2
        push    ax
        push    word 14
        push    word 14
        call    RectOverlap
        mov     [bp-2],ax
        popa
        pop     bp
        ret     4

;---------------------------------------------------------------------
; EntityWalk
; Purpose : horizontal move of a record (enemy, shell or mushroom):
;           walking Koopas turn at platform edges, everything turns
;           (bounces) at walls and at the ends of the level
; Inputs  : [stack] record   Outputs : record x / dir   Changes : nothing
;---------------------------------------------------------------------
%define ARG_REC word [bp+4]
EntityWalk:
        push    bp
        mov     bp,sp
        pusha
        mov     si,ARG_REC
        ;---- Koopa edge test: no ground in front -> turn round
        cmp     byte [si+E_TYPE],TY_KOOPA
        jne     .move
        cmp     byte [si+E_STATE],ES_WALK
        jne     .move
        cmp     byte [si+E_GROUND],0
        je      .move
        mov     ax,[si+E_X]
        cmp     byte [si+E_DIR],DIR_RIGHT
        jne     .edgeLeft
        add     ax,TILE                 ; pixel right of the body
        jmp     .edgeTest
.edgeLeft:
        dec     ax                      ; pixel left of the body
.edgeTest:
        mov     dx,[si+E_Y]
        add     dx,TILE                 ; one pixel under the feet
        push    ax
        push    dx
        call    IsSolidAt
        or      ax,ax
        jnz     .move
        xor     byte [si+E_DIR],1
.move:  ;---- x += speed in the facing direction
        mov     ax,[si+E_SPEED]
        cmp     byte [si+E_DIR],DIR_RIGHT
        je      .positive
        neg     ax
.positive:
        add     [si+E_XF],al
        mov     al,ah
        cbw
        adc     [si+E_X],ax
        ;---- wall test at the middle of the body
        mov     dx,[si+E_Y]
        add     dx,8
        cmp     byte [si+E_DIR],DIR_RIGHT
        jne     .wallLeft
        mov     bx,[si+E_X]
        add     bx,TILE-1
        push    bx
        push    dx
        call    IsSolidAt
        or      ax,ax
        jz      .done
        and     bx,0FFF0h
        sub     bx,TILE
        mov     [si+E_X],bx
        mov     byte [si+E_DIR],DIR_LEFT
        jmp     .stopFrac
.wallLeft:
        mov     bx,[si+E_X]
        push    bx
        push    dx
        call    IsSolidAt
        or      ax,ax
        jz      .done
        and     bx,0FFF0h
        add     bx,TILE
        mov     [si+E_X],bx
        mov     byte [si+E_DIR],DIR_RIGHT
.stopFrac:
        mov     byte [si+E_XF],0
.done:  popa
        pop     bp
        ret     2

;---------------------------------------------------------------------
; EntityFall
; Purpose : gravity for a record and landing on solid tiles
; Inputs  : [stack] record   Outputs : record y / vy / ground
; Changes : nothing
;---------------------------------------------------------------------
EntityFall:
        push    bp
        mov     bp,sp
        pusha
        mov     si,ARG_REC
        mov     byte [si+E_GROUND],0
        mov     ax,[si+E_VY]
        add     ax,GRAVITY
        cmp     ax,FALL_MAX
        jle     .vyOk
        mov     ax,FALL_MAX
.vyOk:  mov     [si+E_VY],ax
        add     [si+E_YF],al
        mov     al,ah
        cbw
        adc     [si+E_Y],ax
        mov     dx,[si+E_Y]
        add     dx,TILE                 ; pixel row under the feet
        mov     bx,[si+E_X]
        add     bx,2
        push    bx
        push    dx
        call    IsSolidAt
        or      ax,ax
        jnz     .land
        add     bx,11
        push    bx
        push    dx
        call    IsSolidAt
        or      ax,ax
        jz      .done
.land:  and     dx,0FFF0h
        sub     dx,TILE
        mov     [si+E_Y],dx
        mov     byte [si+E_YF],0
        mov     word [si+E_VY],0
        mov     byte [si+E_GROUND],1
.done:  popa
        pop     bp
        ret     2

;---------------------------------------------------------------------
; EnemyBumpOthers
; Purpose : a walking enemy that touches another enemy turns away from it
; Inputs  : [stack] record   Outputs : record dir   Changes : nothing
;---------------------------------------------------------------------
EnemyBumpOthers:
        push    bp
        mov     bp,sp
        pusha
        mov     si,ARG_REC
        mov     di,enemy_table
        mov     cx,MAX_ENEMIES
.next:  cmp     di,si
        je      .skip
        cmp     byte [di+E_TYPE],TY_NONE
        je      .skip
        cmp     byte [di+E_STATE],ES_FLAT
        je      .skip
        cmp     byte [di+E_STATE],ES_SLIDE ; a sliding shell kills instead
        je      .skip
        push    si
        push    di
        call    EnemiesTouch
        or      ax,ax
        jz      .skip
        mov     ax,[si+E_X]
        cmp     ax,[di+E_X]
        jl      .goLeft
        mov     byte [si+E_DIR],DIR_RIGHT
        jmp     .skip
.goLeft:
        mov     byte [si+E_DIR],DIR_LEFT
.skip:  add     di,E_SIZE
        loop    .next
        popa
        pop     bp
        ret     2

;---------------------------------------------------------------------
; ShellHitEnemies
; Purpose : a sliding shell removes every Goomba / Koopa it touches,
;           +500 for each
; Inputs  : [stack] shell record   Outputs : enemy table, score
; Changes : nothing
;---------------------------------------------------------------------
ShellHitEnemies:
        push    bp
        mov     bp,sp
        pusha
        mov     si,ARG_REC
        mov     di,enemy_table
        mov     cx,MAX_ENEMIES
.next:  cmp     di,si
        je      .skip
        cmp     byte [di+E_TYPE],TY_NONE
        je      .skip
        cmp     byte [di+E_STATE],ES_FLAT
        je      .skip
        push    si
        push    di
        call    EnemiesTouch
        or      ax,ax
        jz      .skip
        mov     byte [di+E_TYPE],TY_NONE
        push    word 500
        call    AddScore
.skip:  add     di,E_SIZE
        loop    .next
        popa
        pop     bp
        ret     2

;---------------------------------------------------------------------
; UpdateOneEnemy
; Purpose : frame step 4 for one record: activation, removal, flat timer,
;           kick grace timer, walking / sliding and falling
; Inputs  : [stack] record   Outputs : record   Changes : nothing
;---------------------------------------------------------------------
UpdateOneEnemy:
        push    bp
        mov     bp,sp
        pusha
        mov     si,ARG_REC
        ;---- wait until within one tile of the visible screen
        cmp     byte [si+E_STATE],ES_IDLE
        jne     .active
        mov     ax,[camera_x]
        add     ax,SCREEN_W+TILE
        cmp     [si+E_X],ax
        jge     .done
        mov     byte [si+E_STATE],ES_WALK
.active:
        ;---- removed when far left of the camera or below the map
        mov     ax,[camera_x]
        sub     ax,32+TILE              ; right side more than 32 px left
        cmp     [si+E_X],ax
        jl      .remove
        cmp     word [si+E_Y],PLAY_BOTTOM
        jge     .remove
        mov     al,[si+E_STATE]
        cmp     al,ES_FLAT
        jne     .notFlat
        dec     byte [si+E_TIMER]       ; flat Goomba stays about 1 s
        jnz     .done
        jmp     .remove
.notFlat:
        cmp     byte [si+E_TIMER],0     ; shell kick grace frames
        je      .graceDone
        dec     byte [si+E_TIMER]
.graceDone:
        cmp     al,ES_SHELL
        je      .fall                   ; still shell: gravity only
        cmp     al,ES_WALK
        jne     .walk
        push    si
        call    EnemyBumpOthers
.walk:  push    si
        call    EntityWalk
        cmp     byte [si+E_STATE],ES_SLIDE
        jne     .fall
        push    si
        call    ShellHitEnemies
.fall:  push    si
        call    EntityFall
        jmp     .done
.remove:
        mov     byte [si+E_TYPE],TY_NONE
.done:  popa
        pop     bp
        ret     2

;---------------------------------------------------------------------
; UpdateEnemies
; Purpose : run UpdateOneEnemy for every used record of the table
; Inputs  : enemy_table   Outputs : enemy_table   Changes : nothing
;---------------------------------------------------------------------
UpdateEnemies:
        pusha
        mov     si,enemy_table
        mov     cx,MAX_ENEMIES
.next:  cmp     byte [si+E_TYPE],TY_NONE
        je      .skip
        push    si
        call    UpdateOneEnemy
.skip:  add     si,E_SIZE
        loop    .next
        popa
        ret

;---------------------------------------------------------------------
; ResolveHeroEnemies
; Purpose : frame step 5, Section 5.6 rules for Mario against enemies:
;           stomp (moving down, feet were above the enemy's upper half),
;           side contact (hurt), still shell (kick +400), sliding shell
; Inputs  : hero and enemy tables   Outputs : enemies, score, hero
; Changes : nothing
;---------------------------------------------------------------------
ResolveHeroEnemies:
        pusha
        mov     si,enemy_table
        mov     cx,MAX_ENEMIES
.next:  cmp     byte [si+E_TYPE],TY_NONE
        je      .skip
        cmp     byte [si+E_STATE],ES_IDLE
        je      .skip
        cmp     byte [si+E_STATE],ES_FLAT
        je      .skip
        mov     ax,[si+E_X]
        inc     ax
        push    ax
        mov     ax,[si+E_Y]
        add     ax,2
        push    ax
        push    word 14
        push    word 14
        call    HeroTouchesBox
        or      ax,ax
        jz      .skip
        ;---- stomp test, DL = 1 when it is a stomp
        xor     dl,dl
        cmp     word [hero_vy],0
        jle     .stompKnown
        mov     ax,[si+E_Y]
        add     ax,8                    ; middle of the enemy
        cmp     [hero_prev_bottom],ax
        jg      .stompKnown
        mov     dl,1
.stompKnown:
        mov     al,[si+E_STATE]
        cmp     al,ES_SHELL
        je      .stillShell
        cmp     al,ES_SLIDE
        je      .slidingShell
        ;---- walking Goomba or Koopa
        or      dl,dl
        jz      .hurt
        cmp     byte [si+E_TYPE],TY_GOOMBA
        jne     .koopaToShell
        mov     byte [si+E_STATE],ES_FLAT
        mov     byte [si+E_TIMER],FLAT_FRAMES
        jmp     .reward
.koopaToShell:
        mov     byte [si+E_STATE],ES_SHELL
        mov     word [si+E_SPEED],0
        mov     byte [si+E_TIMER],KICK_GRACE
.reward:
        call    StompReward
        push    si
        call    HeroBounce
        jmp     .skip
.hurt:  call    HurtHero
        jmp     .skip
        ;---- stationary shell: kick it away from Mario
.stillShell:
        cmp     byte [si+E_TIMER],0
        jne     .skip
        push    word 400
        call    AddScore
        mov     ax,[hero_x]
        add     ax,8
        mov     bx,[si+E_X]
        add     bx,8
        mov     byte [si+E_DIR],DIR_RIGHT
        cmp     ax,bx
        jl      .kickSet
        mov     byte [si+E_DIR],DIR_LEFT
.kickSet:
        mov     byte [si+E_STATE],ES_SLIDE
        mov     word [si+E_SPEED],SHELL_SPD
        mov     byte [si+E_TIMER],KICK_GRACE
        or      dl,dl
        jz      .skip
        push    si
        call    HeroBounce
        jmp     .skip
        ;---- sliding shell: stomp stops it, side contact hurts
.slidingShell:
        cmp     byte [si+E_TIMER],0
        jne     .skip
        or      dl,dl
        jz      .hurt
        mov     byte [si+E_STATE],ES_SHELL
        mov     word [si+E_SPEED],0
        mov     byte [si+E_TIMER],KICK_GRACE
        jmp     .reward
.skip:  add     si,E_SIZE
        dec     cx                      ; LOOP cannot reach that far back
        jz      .finished
        jmp     .next
.finished:
        popa
        ret

;---------------------------------------------------------------------
; DrawEnemies
; Purpose : draw every enemy that is on the screen (-16 < sx < 320)
; Inputs  : enemy_table, camera_x   Outputs : none   Changes : nothing
;---------------------------------------------------------------------
DrawEnemies:
        pusha
        mov     si,enemy_table
        mov     cx,MAX_ENEMIES
.next:  cmp     byte [si+E_TYPE],TY_NONE
        je      .skip
        mov     ax,[si+E_X]
        sub     ax,[camera_x]
        cmp     ax,-TILE
        jle     .skip
        cmp     ax,SCREEN_W
        jge     .skip
        xor     dx,dx                   ; DX = flags
        cmp     byte [si+E_TYPE],TY_GOOMBA
        jne     .koopa
        mov     bx,desc_goomba
        cmp     byte [si+E_STATE],ES_FLAT
        jne     .draw
        mov     bx,desc_goomba_flat
        jmp     .draw
.koopa: mov     bx,desc_shell
        cmp     byte [si+E_STATE],ES_SHELL
        jae     .draw                   ; SHELL or SLIDE
        mov     bx,desc_koopa
        cmp     byte [si+E_DIR],DIR_RIGHT
        je      .draw
        mov     dx,1                    ; art faces right, mirror for left
.draw:  SPRITE  ax,word [si+E_Y],bx,dx
.skip:  add     si,E_SIZE
        loop    .next
        popa
        ret
