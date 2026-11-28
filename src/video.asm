;=====================================================================
; VIDEO.ASM - Modules 2, 4 and 5: video mode, palette, drawing into the
;             frame buffer, sprites and copying to video memory
;             All drawing goes to the frame buffer segment [fb_seg].
;=====================================================================

;---------------------------------------------------------------------
; SetVideoMode
; Purpose : change the BIOS video mode (13h graphics, 03h text)
; Inputs  : [stack] mode   Outputs : none   Changes : nothing
;---------------------------------------------------------------------
%define ARG_MODE word [bp+4]
SetVideoMode:
        push    bp
        mov     bp,sp
        pusha
        mov     ax,ARG_MODE
        xor     ah,ah                   ; AH = 0 set mode
        int     10h
        popa
        pop     bp
        ret     2

;---------------------------------------------------------------------
; SetPalette
; Purpose : load our own colours into DAC entries 1..19 (port 3C8h/3C9h)
; Inputs  : palette_data   Outputs : none   Changes : nothing
;---------------------------------------------------------------------
SetPalette:
        pusha
        mov     dx,3C8h
        mov     al,1                    ; start at colour 1
        out     dx,al
        inc     dx                      ; 3C9h = data port (R, G, B)
        mov     si,palette_data
        mov     cx,PAL_COUNT*3
        cld
.next:  lodsb
        out     dx,al
        loop    .next
        popa
        ret

;---------------------------------------------------------------------
; PutPixel
; Purpose : set one pixel of the frame buffer (ignored if off screen)
; Inputs  : [stack] x, y, colour   Outputs : none   Changes : nothing
;---------------------------------------------------------------------
%define ARG_X   word [bp+8]
%define ARG_Y   word [bp+6]
%define ARG_COL word [bp+4]
PutPixel:
        push    bp
        mov     bp,sp
        pusha
        push    es
        mov     ax,ARG_X
        cmp     ax,SCREEN_W             ; unsigned test also rejects x < 0
        jae     .done
        mov     bx,ARG_Y
        cmp     bx,SCREEN_H
        jae     .done
        mov     di,bx                   ; offset = y*256 + y*64 + x
        shl     di,8
        shl     bx,6
        add     di,bx
        add     di,ax
        mov     es,[fb_seg]
        mov     al,byte ARG_COL
        mov     [es:di],al
.done:  pop     es
        popa
        pop     bp
        ret     6

;---------------------------------------------------------------------
; FillRect
; Purpose : fill a rectangle, clipped to the screen
; Inputs  : [stack] x, y, w, h, colour   Outputs : none
; Changes : nothing
;---------------------------------------------------------------------
%define ARG_X   word [bp+12]
%define ARG_Y   word [bp+10]
%define ARG_W   word [bp+8]
%define ARG_H   word [bp+6]
%define ARG_COL word [bp+4]
FillRect:
        push    bp
        mov     bp,sp
        pusha
        push    es
        ; horizontal clip: AX = left, BX = width
        mov     ax,ARG_X
        mov     bx,ax
        add     bx,ARG_W                ; right edge (exclusive)
        cmp     ax,0
        jge     .leftOk
        xor     ax,ax
.leftOk:
        cmp     bx,SCREEN_W
        jle     .rightOk
        mov     bx,SCREEN_W
.rightOk:
        sub     bx,ax
        jle     .done                   ; nothing visible
        ; vertical clip: CX = top, DX = rows
        mov     cx,ARG_Y
        mov     dx,cx
        add     dx,ARG_H
        cmp     cx,0
        jge     .topOk
        xor     cx,cx
.topOk: cmp     dx,SCREEN_H
        jle     .bottomOk
        mov     dx,SCREEN_H
.bottomOk:
        sub     dx,cx
        jle     .done
        ; start offset
        mov     di,cx
        shl     di,8
        shl     cx,6
        add     di,cx
        add     di,ax
        mov     es,[fb_seg]
        mov     al,byte ARG_COL
        cld
.row:   push    di
        mov     cx,bx
        rep     stosb                   ; one row of the rectangle
        pop     di
        add     di,SCREEN_W
        dec     dx
        jnz     .row
.done:  pop     es
        popa
        pop     bp
        ret     10

;---------------------------------------------------------------------
; ClearRows
; Purpose : fill whole screen rows of the frame buffer with one colour
;           using a block fill (REP STOSW), not a pixel loop
; Inputs  : [stack] first row, number of rows, colour
; Outputs : none   Changes : nothing
;---------------------------------------------------------------------
%define ARG_ROW   word [bp+8]
%define ARG_COUNT word [bp+6]
%define ARG_COL   word [bp+4]
ClearRows:
        push    bp
        mov     bp,sp
        pusha
        push    es
        mov     es,[fb_seg]
        mov     di,ARG_ROW              ; offset = row * 320
        mov     ax,di
        shl     di,8
        shl     ax,6
        add     di,ax
        mov     ax,ARG_COUNT            ; words = rows * 160
        mov     cx,ax
        shl     cx,7
        shl     ax,5
        add     cx,ax
        mov     al,byte ARG_COL
        mov     ah,al                   ; two pixels per word
        cld
        rep     stosw
        pop     es
        popa
        pop     bp
        ret     6

;---------------------------------------------------------------------
; ClearFrame
; Purpose : fill the whole frame buffer with one colour
; Inputs  : [stack] colour   Outputs : none   Changes : nothing
;---------------------------------------------------------------------
%define ARG_COL word [bp+4]
ClearFrame:
        push    bp
        mov     bp,sp
        push    word 0
        push    word SCREEN_H
        push    ARG_COL
        call    ClearRows
        pop     bp
        ret     2

;---------------------------------------------------------------------
; PresentFrame
; Purpose : copy the finished frame buffer to video memory A000h with one
;           REP MOVSW. When the game is on time it first waits for the
;           vertical retrace (no tearing, every frame shown for exactly 2
;           of the 70 Hz refreshes). When the game is running late (the
;           last frame was late, or the next timer tick has already
;           arrived) it copies at once instead of losing more time.
; Inputs  : none   Outputs : none   Changes : nothing
;---------------------------------------------------------------------
PresentFrame:
        pusha
        push    ds
        push    es
        cmp     word [frame_delta],1
        ja      .copy                   ; last frame was late: no waiting
        mov     ax,[tick_count]
        cmp     ax,[last_tick]
        jne     .copy                   ; next tick already came: no waiting
        mov     dx,3DAh                 ; VGA input status register
        in      al,dx
        test    al,8
        jnz     .copy                   ; already in a retrace: copy now
.waitRetrace:
        in      al,dx
        test    al,8
        jz      .waitRetrace            ; wait for a retrace to start
.copy:  mov     ax,0A000h
        mov     es,ax                   ; segment registers take no immediates
        mov     ds,[fb_seg]             ; read with the old DS, then switch
        xor     si,si
        xor     di,di
        mov     cx,FB_WORDS
        cld
        rep     movsw
        pop     es
        pop     ds
        popa
        ret

;---------------------------------------------------------------------
; DrawSprite
; Purpose : draw a bitmap (tile or sprite) into the frame buffer.
;           Colour 0 is transparent. Clipped on all four edges.
; Inputs  : [stack] x, y (screen, signed), descriptor address, flags
;           descriptor = db width, height / dw address of the pixels
;           flags bit 0 = mirror left/right (SPR_MIRROR)
;           flags bit 1 = bitmap has no transparent pixels (SPR_OPAQUE):
;                         each row is copied with REP MOVSW, about 6 times
;                         faster than testing every pixel
; Outputs : none   Changes : nothing
;---------------------------------------------------------------------
%define ARG_X     word [bp+10]
%define ARG_Y     word [bp+8]
%define ARG_DESC  word [bp+6]
%define ARG_FLAGS word [bp+4]
%define LOC_C0    word [bp-20]          ; first visible column
%define LOC_COUNT word [bp-22]          ; visible columns
                                        ; [bp-24] spare
%define LOC_ROW1  word [bp-26]          ; rows left to draw
%define LOC_W     word [bp-28]          ; sprite width
DrawSprite:
        push    bp
        mov     bp,sp
        pusha
        push    es
        sub     sp,10                   ; room for the locals
        cld
        mov     es,[fb_seg]
        mov     bx,ARG_DESC
        mov     al,[bx]                 ; width
        xor     ah,ah
        mov     LOC_W,ax
        mov     cl,[bx+1]               ; height
        xor     ch,ch
        ; ---- columns: c0 = max(0,-x), c1 = min(w, 320-x)
        xor     dx,dx
        mov     ax,ARG_X
        cmp     ax,0
        jge     .c0Done
        mov     dx,ax
        neg     dx
.c0Done:
        mov     LOC_C0,dx
        mov     si,LOC_W
        mov     ax,SCREEN_W
        sub     ax,ARG_X
        cmp     si,ax
        jle     .c1Done
        mov     si,ax
.c1Done:
        sub     si,dx
        jle     .done                   ; completely left or right of screen
        mov     LOC_COUNT,si
        ; ---- rows: r0 = max(0,-y), r1 = min(h, 200-y)
        xor     dx,dx
        mov     ax,ARG_Y
        cmp     ax,0
        jge     .r0Done
        mov     dx,ax
        neg     dx
.r0Done:
        mov     ax,SCREEN_H
        sub     ax,ARG_Y
        cmp     cx,ax
        jle     .r1Done
        mov     cx,ax
.r1Done:
        cmp     dx,cx
        jge     .done                   ; completely above or below
        ;---- addresses are worked out once for the first visible row;
        ;---- after that DI steps by 320 and SI by the width per row
        ;---- first destination = (y+r0)*320 + x + c0
        mov     ax,ARG_Y
        add     ax,dx
        mov     di,ax
        shl     di,8
        shl     ax,6
        add     di,ax
        add     di,ARG_X
        add     di,LOC_C0
        mov     ax,dx                   ; first source row = pixels + r0*w
        mul     byte [bp-28]            ; AX = r0 * width (LOC_W)
        mov     si,[bx+2]
        add     si,ax
        test    ARG_FLAGS,SPR_MIRROR
        jnz     .mirrorStart
        add     si,LOC_C0               ; first visible column
        jmp     .startSet
.mirrorStart:
        add     si,LOC_W                ; mirrored: start at column w-1-c0
        dec     si
        sub     si,LOC_C0
.startSet:
        sub     cx,dx
        mov     LOC_ROW1,cx             ; rows to draw
.rowLoop:
        push    si
        push    di
        mov     cx,LOC_COUNT
        test    ARG_FLAGS,SPR_MIRROR
        jnz     .mirrored
        test    ARG_FLAGS,SPR_OPAQUE
        jz      .pixel
        shr     cx,1                    ; opaque row: no colour test needed,
        rep     movsw                   ; copy two pixels per step
        adc     cx,cx                   ; CF = 1 if the count was odd
        rep     movsb
        jmp     .nextRow
.pixel: lodsb
        or      al,al                   ; colour 0 is never drawn
        jz      .skip
        mov     [es:di],al
.skip:  inc     di
        loop    .pixel
        jmp     .nextRow
.mirrored:                              ; screen column c shows source w-1-c
.pixelM:
        mov     al,[si]
        dec     si
        or      al,al
        jz      .skipM
        mov     [es:di],al
.skipM: inc     di
        loop    .pixelM
.nextRow:
        pop     di
        pop     si
        add     di,SCREEN_W             ; next screen row
        add     si,LOC_W                ; next bitmap row
        dec     LOC_ROW1
        jnz     .rowLoop
.done:  add     sp,10
        pop     es
        popa
        pop     bp
        ret     8

;---------------------------------------------------------------------
; DrawBorder
; Purpose : draw a 4-pixel frame around the screen plus a thin inner line
; Inputs  : [stack] colour   Outputs : none   Changes : nothing
;---------------------------------------------------------------------
%define ARG_COL word [bp+4]
DrawBorder:
        push    bp
        mov     bp,sp
        pusha
        FILL    0,0,SCREEN_W,4,ARG_COL
        FILL    0,SCREEN_H-4,SCREEN_W,4,ARG_COL
        FILL    0,0,4,SCREEN_H,ARG_COL
        FILL    SCREEN_W-4,0,4,SCREEN_H,ARG_COL
        FILL    6,6,SCREEN_W-12,1,COL_WHITE
        FILL    6,SCREEN_H-7,SCREEN_W-12,1,COL_WHITE
        FILL    6,6,1,SCREEN_H-12,COL_WHITE
        FILL    SCREEN_W-7,6,1,SCREEN_H-12,COL_WHITE
        popa
        pop     bp
        ret     2

;---------------------------------------------------------------------
; ConvertArt
; Purpose : the bitmaps are written as letters ('R' = red ...). This
;           builds a 256-byte table and converts every byte once with XLAT.
; Inputs  : color_chars, art_start..art_end   Outputs : converted art
; Changes : nothing
;---------------------------------------------------------------------
ConvertArt:
        pusha
        mov     si,color_chars
        xor     bh,bh
.pair:  lodsb                           ; letter
        or      al,al
        jz      .convert
        mov     bl,al
        lodsb                           ; its colour index
        mov     [xlat_table+bx],al
        jmp     .pair
.convert:
        mov     bx,xlat_table
        mov     si,art_start
        mov     cx,art_end-art_start
.next:  mov     al,[si]
        xlatb                           ; AL = [BX+AL]
        mov     [si],al
        inc     si
        loop    .next
        popa
        ret
