;=====================================================================
; ITEMS.ASM - Module 12 (part): mushrooms and the coin that pops out of
;             a "?" block. Mushrooms use the same record layout and the
;             same move procedures as the enemies.
;=====================================================================

;---------------------------------------------------------------------
; ClearItems
; Purpose : remove all mushrooms and the popping coin
; Inputs  : none   Outputs : item_table, coin_pop_timer   Changes : nothing
;---------------------------------------------------------------------
ClearItems:
        pusha
        mov     di,item_table
        mov     cx,MAX_ITEMS*E_SIZE
        xor     al,al
        cld
        rep     stosb
        mov     word [coin_pop_timer],0
        popa
        ret

;---------------------------------------------------------------------
; SpawnMushroom
; Purpose : create a mushroom on top of a block, moving right
; Inputs  : [stack] x, y   Outputs : item_table   Changes : nothing
;---------------------------------------------------------------------
%define ARG_X word [bp+6]
%define ARG_Y word [bp+4]
SpawnMushroom:
        push    bp
        mov     bp,sp
        pusha
        mov     si,item_table
        mov     cx,MAX_ITEMS
.find:  cmp     byte [si+E_TYPE],TY_NONE
        je      .found
        add     si,E_SIZE
        loop    .find
        jmp     .done                   ; no free slot
.found: mov     byte [si+E_TYPE],TY_MUSH
        mov     byte [si+E_STATE],ES_WALK
        mov     ax,ARG_X
        mov     [si+E_X],ax
        mov     byte [si+E_XF],0
        mov     byte [si+E_DIR],DIR_RIGHT
        mov     ax,ARG_Y
        mov     [si+E_Y],ax
        mov     byte [si+E_YF],0
        mov     byte [si+E_TIMER],0
        mov     word [si+E_SPEED],MUSH_SPD
        mov     word [si+E_VY],0
        mov     byte [si+E_GROUND],1
.done:  popa
        pop     bp
        ret     4

;---------------------------------------------------------------------
; SpawnCoinPop
; Purpose : start the small coin animation above a "?" block
; Inputs  : [stack] x, y   Outputs : coin_pop_*   Changes : nothing
;---------------------------------------------------------------------
SpawnCoinPop:
        push    bp
        mov     bp,sp
        pusha
        mov     ax,ARG_X
        mov     [coin_pop_x],ax
        mov     ax,ARG_Y
        mov     [coin_pop_y],ax
        mov     word [coin_pop_timer],10
        popa
        pop     bp
        ret     4

;---------------------------------------------------------------------
; UpdateItems
; Purpose : move mushrooms (walk, turn at walls, fall), remove the ones
;           that fell into a pit or left the screen on the left, and move
;           the popping coin up
; Inputs  : item_table   Outputs : item_table   Changes : nothing
;---------------------------------------------------------------------
UpdateItems:
        pusha
        mov     si,item_table
        mov     cx,MAX_ITEMS
.next:  cmp     byte [si+E_TYPE],TY_MUSH
        jne     .skip
        mov     ax,[camera_x]
        sub     ax,TILE
        cmp     [si+E_X],ax             ; completely left of the screen
        jl      .remove
        cmp     word [si+E_Y],PLAY_BOTTOM
        jge     .remove
        push    si
        call    EntityWalk
        push    si
        call    EntityFall
        jmp     .skip
.remove:
        mov     byte [si+E_TYPE],TY_NONE
.skip:  add     si,E_SIZE
        loop    .next
        cmp     word [coin_pop_timer],0
        je      .done
        dec     word [coin_pop_timer]
        sub     word [coin_pop_y],3
.done:  popa
        ret

;---------------------------------------------------------------------
; ResolveHeroItems
; Purpose : Mario touches a mushroom: +1000, Small becomes Super
; Inputs  : item_table   Outputs : score, hero_hp   Changes : nothing
;---------------------------------------------------------------------
ResolveHeroItems:
        pusha
        mov     si,item_table
        mov     cx,MAX_ITEMS
.next:  cmp     byte [si+E_TYPE],TY_MUSH
        jne     .skip
        push    word [si+E_X]
        push    word [si+E_Y]
        push    word TILE
        push    word TILE
        call    HeroTouchesBox
        or      ax,ax
        jz      .skip
        mov     byte [si+E_TYPE],TY_NONE
        push    word 1000
        call    AddScore
        cmp     byte [hero_hp],2
        je      .skip                   ; already Super: points only
        push    word 2
        call    SetHeroHP
.skip:  add     si,E_SIZE
        loop    .next
        popa
        ret

;---------------------------------------------------------------------
; DrawItems
; Purpose : draw mushrooms and the popping coin
; Inputs  : item_table, camera_x   Outputs : none   Changes : nothing
;---------------------------------------------------------------------
DrawItems:
        pusha
        mov     si,item_table
        mov     cx,MAX_ITEMS
.next:  cmp     byte [si+E_TYPE],TY_MUSH
        jne     .skip
        mov     ax,[si+E_X]
        sub     ax,[camera_x]
        SPRITE  ax,word [si+E_Y],desc_mushroom,0
.skip:  add     si,E_SIZE
        loop    .next
        cmp     word [coin_pop_timer],0
        je      .done
        mov     ax,[coin_pop_x]
        sub     ax,[camera_x]
        SPRITE  ax,word [coin_pop_y],desc_coin,0
.done:  popa
        ret
