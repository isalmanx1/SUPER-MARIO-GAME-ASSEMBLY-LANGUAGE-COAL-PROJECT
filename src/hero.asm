;=====================================================================
; HERO.ASM - Modules 9, 10 and 12 (part): Mario's movement, physics,
;            tile collision, block hits, health, death and win start
;            Position = whole pixels (word) + fraction (byte), velocity
;            = 8.8 fixed point word. Adding them uses ADD then ADC.
;=====================================================================

;---------------------------------------------------------------------
; ResetHero
; Purpose : put Mario at the level start as Small Mario
; Inputs  : none   Outputs : hero variables   Changes : nothing
;---------------------------------------------------------------------
ResetHero:
        mov     word [hero_x],HERO_START_X
        mov     byte [hero_xf],0
        mov     word [hero_y],GROUND_Y-16
        mov     byte [hero_yf],0
        mov     word [hero_vx],0
        mov     word [hero_vy],0
        mov     byte [hero_on_ground],1
        mov     byte [hero_hp],1
        mov     word [hero_invuln],0
        mov     word [stomp_chain],0
        mov     byte [hero_facing],0
        mov     byte [hero_visible],1
        mov     byte [die_request],DIE_NONE
        mov     byte [flag_touched],0
        ret

;---------------------------------------------------------------------
; HeroHeight
; Purpose : sprite height of the current form
; Inputs  : hero_hp   Outputs : AX = 16 (Small) or 32 (Super)
; Changes : AX
;---------------------------------------------------------------------
HeroHeight:
        mov     ax,16
        cmp     byte [hero_hp],2
        jne     .small
        mov     ax,32
.small: ret

;---------------------------------------------------------------------
; UpdateHero
; Purpose : frame step 3 - input, speed, gravity, jump, then move one
;           axis at a time with tile collision
; Inputs  : key tables, hero variables   Outputs : hero variables
; Changes : nothing
;---------------------------------------------------------------------
UpdateHero:
        pusha
        call    HeroHeight              ; feet position of the previous
        add     ax,[hero_y]             ; frame, needed by the stomp test
        mov     [hero_prev_bottom],ax
        call    HeroInputX
        call    HeroMoveX
        call    HeroJumpGravity
        call    HeroMoveY
        popa
        ret

;---------------------------------------------------------------------
; HeroInputX
; Purpose : horizontal speed from the arrow keys and Shift:
;           accelerate to the walk/run limit, brake when the opposite
;           key is held, friction when no direction key is held
; Inputs  : keys[]   Outputs : hero_vx, hero_facing   Changes : nothing
;---------------------------------------------------------------------
HeroInputX:
        pusha
        mov     bx,WALK_MAX             ; BX = speed limit
        cmp     byte [keys+SC_LSHIFT],0
        je      .limitSet
        mov     bx,RUN_MAX
.limitSet:
        mov     al,[keys+SC_LEFT]
        mov     ah,[keys+SC_RIGHT]
        cmp     al,ah
        je      .friction               ; none or both held
        or      ah,ah
        jz      .goLeft
        ;---- right arrow
        mov     byte [hero_facing],0
        mov     ax,[hero_vx]
        cmp     ax,0
        jge     .rightAccel
        add     ax,BRAKE                ; still moving left: brake
        jmp     .rightLimit
.rightAccel:
        add     ax,ACCEL
.rightLimit:
        cmp     ax,bx
        jle     .store
        mov     ax,[hero_vx]            ; above the limit (Shift let go):
        sub     ax,FRICTION             ; slow down gently to the limit
        cmp     ax,bx
        jge     .store
        mov     ax,bx
        jmp     .store
        ;---- left arrow (mirror of the right side, limit is negative)
.goLeft:
        mov     byte [hero_facing],1
        neg     bx
        mov     ax,[hero_vx]
        cmp     ax,0
        jle     .leftAccel
        sub     ax,BRAKE
        jmp     .leftLimit
.leftAccel:
        sub     ax,ACCEL
.leftLimit:
        cmp     ax,bx
        jge     .store
        mov     ax,[hero_vx]
        add     ax,FRICTION
        cmp     ax,bx
        jle     .store
        mov     ax,bx
        jmp     .store
        ;---- no direction: friction towards zero
.friction:
        mov     ax,[hero_vx]
        cmp     ax,0
        je      .store
        jl      .fricLeft
        sub     ax,FRICTION
        jge     .store
        xor     ax,ax
        jmp     .store
.fricLeft:
        add     ax,FRICTION
        jle     .store
        xor     ax,ax
.store: mov     [hero_vx],ax
        popa
        ret

;---------------------------------------------------------------------
; HeroMoveX
; Purpose : add hero_vx to hero_x, keep him inside the screen/level and
;           stop him against walls (tile in the direction of movement)
; Inputs  : hero_vx   Outputs : hero_x, hero_vx   Changes : nothing
;---------------------------------------------------------------------
HeroMoveX:
        pusha
        mov     ax,[hero_vx]            ; x += vx  (8.8 into 16.8)
        add     [hero_xf],al
        mov     al,ah
        cbw                             ; CBW does not touch CF
        adc     [hero_x],ax
        ; left edge of the screen and right end of the level
        mov     ax,[camera_x]
        cmp     [hero_x],ax
        jge     .notLeftEdge
        mov     [hero_x],ax
        mov     byte [hero_xf],0
        mov     word [hero_vx],0
.notLeftEdge:
        cmp     word [hero_x],HERO_MAX_X
        jle     .notRightEnd
        mov     word [hero_x],HERO_MAX_X
        mov     byte [hero_xf],0
        mov     word [hero_vx],0
.notRightEnd:
        cmp     word [hero_vx],0
        je      .done
        jl      .movingLeft
        ;---- moving right: right side of the hitbox
        mov     bx,[hero_x]
        add     bx,HB_RIGHT
        push    bx
        call    HeroSideSolid
        or      ax,ax
        jz      .done
        and     bx,0FFF0h               ; left edge of the wall tile
        sub     bx,HB_RIGHT+1
        mov     [hero_x],bx
        jmp     .stop
.movingLeft:
        mov     bx,[hero_x]
        add     bx,HB_LEFT
        push    bx
        call    HeroSideSolid
        or      ax,ax
        jz      .done
        and     bx,0FFF0h
        add     bx,TILE-HB_LEFT         ; right edge of the wall tile
        mov     [hero_x],bx
.stop:  mov     byte [hero_xf],0
        mov     word [hero_vx],0
.done:  popa
        ret

;---------------------------------------------------------------------
; HeroSideSolid
; Purpose : test the head, middle and feet of one side of Mario
; Inputs  : [stack] px of that side   Outputs : AX = 1 if any is solid
; Changes : AX
;---------------------------------------------------------------------
%define ARG_PX word [bp+4]
HeroSideSolid:
        push    bp
        mov     bp,sp
        pusha
        call    HeroHeight
        mov     cx,ax                   ; CX = height
        mov     dx,[hero_y]             ; head
        push    ARG_PX
        push    dx
        call    IsSolidAt
        or      ax,ax
        jnz     .solid
        mov     bx,cx                   ; middle
        shr     bx,1
        add     bx,dx
        push    ARG_PX
        push    bx
        call    IsSolidAt
        or      ax,ax
        jnz     .solid
        mov     bx,dx                   ; feet (last pixel row)
        add     bx,cx
        dec     bx
        push    ARG_PX
        push    bx
        call    IsSolidAt
        or      ax,ax
        jnz     .solid
        xor     ax,ax
        jmp     .ret
.solid: mov     ax,1
.ret:   mov     [bp-2],ax
        popa
        pop     bp
        ret     2

;---------------------------------------------------------------------
; RowSolid
; Purpose : test the left and right side of Mario's hitbox on one row
; Inputs  : [stack] py   Outputs : AX = 1 if either is solid
; Changes : AX
;---------------------------------------------------------------------
%define ARG_PY word [bp+4]
RowSolid:
        push    bp
        mov     bp,sp
        pusha
        mov     bx,[hero_x]
        add     bx,HB_LEFT
        push    bx
        push    ARG_PY
        call    IsSolidAt
        or      ax,ax
        jnz     .ret
        mov     bx,[hero_x]
        add     bx,HB_RIGHT
        push    bx
        push    ARG_PY
        call    IsSolidAt
.ret:   mov     [bp-2],ax
        popa
        pop     bp
        ret     2

;---------------------------------------------------------------------
; HeroJumpGravity
; Purpose : start a jump (ground only, fresh Space press), cut the jump
;           when Space is released, add gravity and limit fall speed
; Inputs  : key tables   Outputs : hero_vy, hero_on_ground
; Changes : nothing
;---------------------------------------------------------------------
HeroJumpGravity:
        pusha
        push    word SC_SPACE
        call    KeyHit                  ; read every frame: no jump buffer
        or      ax,ax
        jz      .noJump
        cmp     byte [hero_on_ground],0
        je      .noJump                 ; no double jump
        mov     word [hero_vy],JUMP_V
        mov     byte [hero_on_ground],0
.noJump:
        ; variable jump height
        mov     ax,[hero_vy]
        cmp     ax,0
        jge     .gravity                ; not rising
        cmp     byte [keys+SC_SPACE],0
        jne     .gravity                ; still held
        cmp     ax,JUMP_CUT
        jge     .gravity                ; already slower than the cut-off
        mov     word [hero_vy],JUMP_CUT
.gravity:
        mov     ax,[hero_vy]
        add     ax,GRAVITY
        cmp     ax,FALL_MAX
        jle     .stored
        mov     ax,FALL_MAX
.stored:
        mov     [hero_vy],ax
        popa
        ret

;---------------------------------------------------------------------
; HeroMoveY
; Purpose : add hero_vy to hero_y, then
;           falling: land on a solid tile (on_ground = 1, chain = 0)
;           rising : head hits a solid tile -> trigger it, start falling
; Inputs  : hero_vy   Outputs : hero_y, hero_vy, hero_on_ground
; Changes : nothing
;---------------------------------------------------------------------
HeroMoveY:
        pusha
        mov     byte [hero_on_ground],0
        mov     ax,[hero_vy]
        add     [hero_yf],al
        mov     al,ah
        cbw
        adc     [hero_y],ax
        call    HeroHeight
        mov     cx,ax                   ; CX = height
        cmp     word [hero_vy],0
        jl      .rising
        ;---- falling or standing: look at the pixel row under the feet
        mov     dx,[hero_y]
        add     dx,cx
        push    dx
        call    RowSolid
        or      ax,ax
        jz      .done
        and     dx,0FFF0h               ; top of that tile
        sub     dx,cx
        mov     [hero_y],dx
        mov     byte [hero_yf],0
        mov     word [hero_vy],0
        mov     byte [hero_on_ground],1
        mov     word [stomp_chain],0    ; landing ends the stomp chain
        jmp     .done
.rising:
        push    word [hero_y]
        call    RowSolid
        or      ax,ax
        jz      .done
        call    HeroHeadHit
        mov     dx,[hero_y]             ; put the head under the tile
        and     dx,0FFF0h
        add     dx,TILE
        mov     [hero_y],dx
        mov     byte [hero_yf],0
        mov     word [hero_vy],0
.done:  popa
        ret

;---------------------------------------------------------------------
; HeroHeadHit
; Purpose : choose the block hit by the head (the tile under the centre
;           of the head if solid, otherwise the solid side) and trigger it
; Inputs  : hero_x, hero_y   Outputs : none   Changes : nothing
;---------------------------------------------------------------------
HeroHeadHit:
        pusha
        mov     dx,[hero_y]
        mov     bx,[hero_x]
        add     bx,8                    ; centre of the head
        push    bx
        push    dx
        call    IsSolidAt
        or      ax,ax
        jnz     .hit
        mov     bx,[hero_x]
        add     bx,HB_LEFT
        push    bx
        push    dx
        call    IsSolidAt
        or      ax,ax
        jnz     .hit
        mov     bx,[hero_x]
        add     bx,HB_RIGHT
.hit:   push    bx
        push    dx
        call    HitBlock
        popa
        ret

;---------------------------------------------------------------------
; HitBlock
; Purpose : block rules of Section 5.9 for a tile hit from below
;           brick : Super breaks it (+50), Small only bumps it
;           ? coin: becomes empty, +200, coins +1, coin pops out
;           ? mush: becomes empty, a mushroom appears on top
; Inputs  : [stack] px, py of the tile   Outputs : map, score
; Changes : nothing
;---------------------------------------------------------------------
%define ARG_PX word [bp+6]
%define ARG_PY word [bp+4]
HitBlock:
        push    bp
        mov     bp,sp
        pusha
        mov     bx,ARG_PX
        and     bx,0FFF0h               ; BX = tile x
        mov     dx,ARG_PY
        and     dx,0FFF0h               ; DX = tile y
        push    bx
        push    dx
        call    GetTile
        cmp     al,T_BRICK
        je      .brick
        cmp     al,T_QCOIN
        je      .coinBlock
        cmp     al,T_QMUSH
        je      .mushBlock
        jmp     .done                   ; empty or other solid: nothing
.brick: cmp     byte [hero_hp],2
        jne     .done                   ; Small Mario: just a bump
        push    bx
        push    dx
        push    word T_SKY
        call    SetTile
        push    word 50
        call    AddScore
        jmp     .done
.coinBlock:
        push    bx
        push    dx
        push    word T_EMPTY
        call    SetTile
        push    word 200
        call    AddScore
        call    AddCoin
        sub     dx,TILE
        push    bx
        push    dx
        call    SpawnCoinPop
        jmp     .done
.mushBlock:
        push    bx
        push    dx
        push    word T_EMPTY
        call    SetTile
        sub     dx,TILE                 ; on top of the block
        push    bx
        push    dx
        call    SpawnMushroom
.done:  popa
        pop     bp
        ret     4

;---------------------------------------------------------------------
; SetHeroHP
; Purpose : change the form (HP 1 Small / HP 2 Super) keeping the feet
;           in place: y_top = y_feet - new height
; Inputs  : [stack] new HP   Outputs : hero_hp, hero_y   Changes : nothing
;---------------------------------------------------------------------
%define ARG_HP word [bp+4]
SetHeroHP:
        push    bp
        mov     bp,sp
        pusha
        call    HeroHeight
        add     ax,[hero_y]
        mov     dx,ax                   ; DX = feet
        mov     al,byte ARG_HP
        mov     [hero_hp],al
        call    HeroHeight
        sub     dx,ax
        mov     [hero_y],dx
        popa
        pop     bp
        ret     2

;---------------------------------------------------------------------
; HurtHero
; Purpose : Section 5.7 - enemy touched Mario without a stomp
;           invulnerable: nothing; Super: becomes Small + 2 s blink;
;           Small: dies
; Inputs  : hero_hp, hero_invuln   Outputs : hero state, die_request
; Changes : nothing
;---------------------------------------------------------------------
HurtHero:
        pusha
        cmp     word [hero_invuln],0
        jne     .done
        cmp     byte [hero_hp],2
        jne     .dies
        push    word 1
        call    SetHeroHP               ; HUD and sprite change at once
        mov     word [hero_invuln],INVULN_FRAMES
        jmp     .done
.dies:  mov     byte [die_request],DIE_ENEMY
.done:  popa
        ret

;---------------------------------------------------------------------
; HeroBounce
; Purpose : bounce Mario up after a stomp (higher if Space is held)
; Inputs  : [stack] address of the stomped enemy record
; Outputs : hero_y, hero_vy   Changes : nothing
;---------------------------------------------------------------------
%define ARG_REC word [bp+4]
HeroBounce:
        push    bp
        mov     bp,sp
        pusha
        mov     si,ARG_REC
        call    HeroHeight
        mov     dx,[si+E_Y]             ; stand him on top of the enemy
        sub     dx,ax
        mov     [hero_y],dx
        mov     byte [hero_yf],0
        mov     word [hero_vy],STOMP_V
        cmp     byte [keys+SC_SPACE],0
        je      .done
        mov     word [hero_vy],STOMP_V_HELD
.done:  mov     byte [hero_on_ground],0
        popa
        pop     bp
        ret     2

;---------------------------------------------------------------------
; StompReward
; Purpose : stomp chain points 100..8000 from the word table, 11th and
;           later stomps give a life; chain + 1
; Inputs  : stomp_chain   Outputs : score / lives, stomp_chain
; Changes : nothing
;---------------------------------------------------------------------
StompReward:
        pusha
        mov     bx,[stomp_chain]
        cmp     bx,10
        jae     .oneUp
        shl     bx,1
        push    word [stomp_table+bx]
        call    AddScore
        inc     word [stomp_chain]
        jmp     .done
.oneUp: call    AddLife
.done:  popa
        ret

;---------------------------------------------------------------------
; ScanHeroTiles
; Purpose : look at every map cell covered by Mario's hitbox:
;           coin tile -> collect it, flag pole -> remember the touch
; Inputs  : hero position   Outputs : map, score, flag_touched, pole_col
; Changes : nothing
;---------------------------------------------------------------------
ScanHeroTiles:
        pusha
        call    HeroHeight
        mov     di,[hero_y]
        add     di,ax
        dec     di                      ; DI = bottom pixel row
        mov     dx,[hero_y]
        and     dx,0FFF0h               ; DX = first cell row (pixels)
        mov     cx,[hero_x]
        add     cx,HB_RIGHT             ; CX = right edge
.rowLoop:
        mov     bx,[hero_x]
        add     bx,HB_LEFT
        and     bx,0FFF0h               ; BX = first cell column (pixels)
.colLoop:
        push    bx
        push    dx
        call    GetTile
        cmp     al,T_COIN
        jne     .notCoin
        push    bx
        push    dx
        push    word T_SKY
        call    SetTile
        push    word 200
        call    AddScore
        call    AddCoin
        jmp     .nextCol
.notCoin:
        cmp     al,T_POLE
        je      .pole
        cmp     al,T_POLETOP
        jne     .nextCol
.pole:  mov     byte [flag_touched],1
        mov     ax,bx
        shr     ax,4
        mov     [pole_col],ax
.nextCol:
        add     bx,TILE
        cmp     bx,cx
        jle     .colLoop
        add     dx,TILE
        cmp     dx,di
        jle     .rowLoop
        popa
        ret

;---------------------------------------------------------------------
; StartDeath
; Purpose : Section 5.8 step 1 - freeze the game, start the DYING state.
;           Enemy/time death: hop up. Pit death: keep falling.
; Inputs  : die_request   Outputs : hero_vy, state   Changes : nothing
;---------------------------------------------------------------------
StartDeath:
        pusha
        cmp     byte [die_request],DIE_PIT
        je      .pit
        mov     word [hero_vy],DEATH_HOP
.pit:   mov     word [hero_vx],0
        mov     word [hero_invuln],0    ; always drawn while dying
        mov     word [state_timer],DEATH_FRAMES
        push    word ST_DYING
        call    SetState
        popa
        ret

;---------------------------------------------------------------------
; StartWin
; Purpose : Section 5.11 step 1 - flag points from the row of Mario's
;           feet, snap him to the pole and start the WIN state
; Inputs  : hero_y, pole_col   Outputs : score, hero_x, state
; Changes : nothing
;---------------------------------------------------------------------
StartWin:
        pusha
        call    HeroHeight
        mov     bx,[hero_y]
        add     bx,ax
        dec     bx
        sar     bx,4                    ; BX = map row of the feet
        cmp     bx,0
        jge     .rowLow
        xor     bx,bx
.rowLow:
        cmp     bx,MAP_H-1
        jle     .rowHigh
        mov     bx,MAP_H-1
.rowHigh:
        shl     bx,1
        push    word [flag_points+bx]
        call    AddScore
        mov     ax,[pole_col]           ; right side of Mario at the pole
        shl     ax,4
        sub     ax,6
        mov     [hero_x],ax
        mov     byte [hero_xf],0
        mov     word [hero_vx],0
        mov     word [hero_vy],0
        mov     byte [hero_facing],0
        mov     word [hero_invuln],0
        mov     byte [win_phase],0
        mov     word [state_timer],WIN_FRAMES
        push    word ST_WIN
        call    SetState
        popa
        ret

;---------------------------------------------------------------------
; DrawHero
; Purpose : draw Mario with the right form and pose, mirrored when he
;           faces left, only on alternate frames while invulnerable
; Inputs  : hero variables, camera_x   Outputs : none   Changes : nothing
;---------------------------------------------------------------------
DrawHero:
        pusha
        cmp     byte [hero_visible],0
        je      .done
        cmp     word [hero_invuln],0
        je      .visible
        test    word [render_counter],1 ; blink: drawn on alternate frames
        jnz     .done
.visible:
        xor     bx,bx                   ; pose 0 = stand
        cmp     word [game_state],ST_DYING
        je      .jumpPose
        cmp     byte [hero_on_ground],0
        je      .jumpPose
        cmp     word [hero_vx],0
        je      .form
        mov     bx,1                    ; pose 1 = run
        jmp     .form
.jumpPose:
        mov     bx,2                    ; pose 2 = jump
.form:  cmp     byte [hero_hp],2
        jne     .small
        add     bx,3                    ; Super sprites follow the Small ones
.small: shl     bx,1
        mov     ax,[hero_x]
        sub     ax,[camera_x]           ; screen x = world x - camera x
        mov     cl,[hero_facing]
        xor     ch,ch
        SPRITE  ax,word [hero_y],word [hero_sprites+bx],cx
.done:  popa
        ret
