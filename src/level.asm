;=====================================================================
; LEVEL.ASM - Modules 3 and 6: level map, tile lookup, tile drawing and
;             the scrolling camera
;=====================================================================

;---------------------------------------------------------------------
; GetTile
; Purpose : tile code at a world pixel position (working map).
;           Left/right of the level counts as ground (a wall),
;           above or below the map counts as sky.
; Inputs  : [stack] px, py   Outputs : AX = tile code
; Changes : AX
;---------------------------------------------------------------------
%define ARG_PX word [bp+6]
%define ARG_PY word [bp+4]
GetTile:
        push    bp
        mov     bp,sp
        pusha
        mov     ax,ARG_PX
        mov     bx,ARG_PY
        cmp     ax,0
        jl      .wall
        cmp     ax,WORLD_W
        jge     .wall
        cmp     bx,0
        jl      .sky
        cmp     bx,PLAY_BOTTOM
        jge     .sky
        shr     ax,4                    ; column = px / 16
        shr     bx,4                    ; row    = py / 16
        mov     si,bx                   ; row*60 = row*64 - row*4
        shl     si,6
        shl     bx,2
        sub     si,bx
        add     si,ax
        mov     al,[work_map+si]
        xor     ah,ah
        jmp     .ret
.wall:  mov     ax,T_GROUND
        jmp     .ret
.sky:   xor     ax,ax
.ret:   mov     [bp-2],ax
        popa
        pop     bp
        ret     4

;---------------------------------------------------------------------
; IsSolidAt
; Purpose : is the tile under a world pixel solid?
; Inputs  : [stack] px, py   Outputs : AX = 1 solid, 0 not solid
; Changes : AX
;---------------------------------------------------------------------
IsSolidAt:
        push    bp
        mov     bp,sp
        pusha
        push    ARG_PX
        push    ARG_PY
        call    GetTile
        mov     bx,ax
        mov     al,[solid_table+bx]
        xor     ah,ah
        mov     [bp-2],ax
        popa
        pop     bp
        ret     4

;---------------------------------------------------------------------
; SetTile
; Purpose : change one tile of the working map (the original is never
;           touched). Positions outside the map are ignored.
; Inputs  : [stack] px, py, code   Outputs : none   Changes : nothing
;---------------------------------------------------------------------
%define ARG_PX   word [bp+8]
%define ARG_PY   word [bp+6]
%define ARG_CODE word [bp+4]
SetTile:
        push    bp
        mov     bp,sp
        pusha
        mov     ax,ARG_PX
        mov     bx,ARG_PY
        cmp     ax,WORLD_W              ; unsigned: negative also fails
        jae     .done
        cmp     bx,PLAY_BOTTOM
        jae     .done
        shr     ax,4
        shr     bx,4
        mov     si,bx
        shl     si,6
        shl     bx,2
        sub     si,bx
        add     si,ax
        mov     al,byte ARG_CODE
        mov     [work_map+si],al
.done:  popa
        pop     bp
        ret     6

;---------------------------------------------------------------------
; ResetMap
; Purpose : copy the original map over the working map (REP MOVSB)
; Inputs  : none   Outputs : work_map   Changes : nothing
;---------------------------------------------------------------------
ResetMap:
        pusha
        mov     si,original_map
        mov     di,work_map             ; ES = DS = our segment
        mov     cx,MAP_SIZE
        cld
        rep     movsb
        popa
        ret

;---------------------------------------------------------------------
; DrawTile
; Purpose : draw one tile at a screen position
; Inputs  : [stack] sx, sy, code   Outputs : none   Changes : nothing
;---------------------------------------------------------------------
%define ARG_SX   word [bp+8]
%define ARG_SY   word [bp+6]
%define ARG_CODE word [bp+4]
DrawTile:
        push    bp
        mov     bp,sp
        pusha
        mov     bx,ARG_CODE
        or      bx,bx
        jz      .done                   ; sky is the cleared background
        mov     al,[opaque_table+bx]    ; SPR_OPAQUE for solid-looking tiles
        xor     ah,ah
        shl     bx,1
        SPRITE  ARG_SX,ARG_SY,word [tile_desc+bx],ax
.done:  popa
        pop     bp
        ret     6

;---------------------------------------------------------------------
; DrawMap
; Purpose : draw the visible part of the working map: 21 columns from
;           camera_x/16, starting at screen x = -(camera_x mod 16) so the
;           picture scrolls one pixel at a time. Row 0 is the HUD.
;           Rows 10-11 are not cleared by ClearSky, so every cell there is
;           drawn completely (sky is filled under pits and coins).
; Inputs  : camera_x, work_map   Outputs : none   Changes : nothing
;---------------------------------------------------------------------
DrawMap:
        pusha
        mov     ax,[camera_x]
        mov     si,ax
        shr     si,4                    ; SI = first map column
        and     ax,15
        neg     ax
        mov     dx,ax                   ; DX = screen x of that column
        mov     cx,21
.column:
        cmp     si,MAP_W
        jae     .done                   ; past the end of the level
        mov     bx,1                    ; BX = row (skip HUD row 0)
.row:   mov     di,bx                   ; DI = row*60 + column
        shl     di,6
        mov     ax,bx
        shl     ax,2
        sub     di,ax
        add     di,si
        mov     al,[work_map+di]
        xor     ah,ah
        mov     di,ax                   ; DI = tile code
        mov     ax,bx
        shl     ax,4                    ; AX = screen y
        cmp     bx,GROUND_ROW
        jb      .drawIt
        cmp     byte [opaque_table+di],0
        jne     .drawIt                 ; tile covers the whole cell
        FILL    dx,ax,TILE,TILE,COL_SKY ; sky behind pits / coins
.drawIt:
        or      di,di
        jz      .nextRow
        push    dx
        push    ax
        push    di
        call    DrawTile
.nextRow:
        inc     bx
        cmp     bx,MAP_H
        jb      .row
        inc     si
        add     dx,TILE
        loop    .column
.done:  popa
        ret

;---------------------------------------------------------------------
; UpdateCamera
; Purpose : camera rule of Section 5.3, once per frame after Mario moved
;           1-2 follow Mario when his screen x passes 160
;           3   limit to 640 (level width - 320)
;           4   never move the camera back
;           5   left edge of the screen is a wall for Mario
; Inputs  : hero_x, camera_x   Outputs : camera_x, hero_x, hero_vx
; Changes : nothing
;---------------------------------------------------------------------
UpdateCamera:
        pusha
        mov     ax,[hero_x]             ; whole pixels only, no jitter
        mov     bx,ax
        sub     bx,[camera_x]           ; BX = screen x
        cmp     bx,CAM_FOLLOW
        jle     .leftWall
        sub     ax,CAM_FOLLOW           ; new camera = world x - 160
        cmp     ax,CAM_MAX
        jle     .limited
        mov     ax,CAM_MAX
.limited:
        cmp     ax,[camera_x]
        jle     .leftWall               ; max(old, new)
        mov     [camera_x],ax
.leftWall:
        mov     ax,[camera_x]
        cmp     [hero_x],ax
        jge     .done
        mov     [hero_x],ax
        mov     byte [hero_xf],0
        mov     word [hero_vx],0
.done:  popa
        ret
