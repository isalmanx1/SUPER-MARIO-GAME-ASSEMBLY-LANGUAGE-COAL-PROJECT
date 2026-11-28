;=====================================================================
; TEXT.ASM - Module 13 (part): font, text drawing and number conversion
;=====================================================================

;---------------------------------------------------------------------
; LoadFont
; Purpose : get the 8x8 ROM font pointer (INT 10h AX=1130h BH=03h) and
;           copy the 128 characters into font_data
; Inputs  : none   Outputs : font_data   Changes : nothing
;---------------------------------------------------------------------
LoadFont:
        pusha
        push    ds
        push    es
        mov     ax,1130h
        mov     bh,03h                  ; 8x8 font, characters 0-127
        int     10h                     ; ES:BP -> font in ROM
        push    es
        pop     ds                      ; DS:SI = source
        mov     si,bp
        push    cs
        pop     es                      ; ES:DI = our copy
        mov     di,font_data
        mov     cx,512                  ; 1024 bytes as words
        cld
        rep     movsw
        pop     es
        pop     ds
        popa
        ret

;---------------------------------------------------------------------
; StrLen
; Purpose : length of a 0-terminated string
; Inputs  : [stack] string address   Outputs : AX = length
; Changes : AX
;---------------------------------------------------------------------
%define ARG_STR word [bp+4]
StrLen:
        push    bp
        mov     bp,sp
        pusha
        mov     si,ARG_STR
        xor     cx,cx
.next:  cmp     byte [si],0
        je      .end
        inc     si
        inc     cx
        jmp     .next
.end:   mov     [bp-2],cx
        popa
        pop     bp
        ret     2

;---------------------------------------------------------------------
; DrawChar
; Purpose : draw one font character, each font pixel as scale x scale
; Inputs  : [stack] x, y, character, colour, scale
; Outputs : none   Changes : nothing
;---------------------------------------------------------------------
%define ARG_X     word [bp+12]
%define ARG_Y     word [bp+10]
%define ARG_CHAR  word [bp+8]
%define ARG_COL   word [bp+6]
%define ARG_SCALE word [bp+4]
DrawChar:
        push    bp
        mov     bp,sp
        pusha
        mov     si,ARG_CHAR
        and     si,007Fh
        shl     si,3                    ; 8 bytes per character
        add     si,font_data
        ;---- fast path: scale 1 and the whole character is on the screen
        cmp     word [bp+4],1           ; scale
        jne     .slow
        mov     ax,ARG_X
        cmp     ax,SCREEN_W-8           ; unsigned: also rejects x < 0
        ja      .slow
        mov     dx,ARG_Y
        cmp     dx,SCREEN_H-8
        ja      .slow
        push    es
        mov     es,[fb_seg]
        mov     di,dx                   ; DI = y*320 + x
        shl     di,8
        shl     dx,6
        add     di,dx
        add     di,ax
        mov     al,byte ARG_COL
        mov     cx,8
.fastRow:
        mov     ah,[si]                 ; bits of this row
        inc     si
        mov     bx,di
.fastBit:
        shl     ah,1
        jnc     .fastNoPixel
        mov     [es:bx],al
.fastNoPixel:
        inc     bx
        or      ah,ah                   ; stop when no bits are left
        jnz     .fastBit
        add     di,SCREEN_W
        loop    .fastRow
        pop     es
        jmp     .done
        ;---- general path: clipped or scaled characters
.slow:  mov     dx,ARG_Y                ; DX = current y
        mov     cx,8
.row:   push    cx
        lodsb
        mov     ah,al                   ; AH = bits of this row
        mov     bx,ARG_X                ; BX = current x
        mov     cx,8
.col:   shl     ah,1                    ; leftmost bit first
        jnc     .noPixel
        cmp     word [bp+4],1           ; scale
        jne     .big
        push    bx
        push    dx
        push    ARG_COL
        call    PutPixel
        jmp     .noPixel
.big:   push    bx
        push    dx
        push    ARG_SCALE
        push    ARG_SCALE
        push    ARG_COL
        call    FillRect
.noPixel:
        add     bx,ARG_SCALE
        loop    .col
        pop     cx
        add     dx,ARG_SCALE
        loop    .row
.done:  popa
        pop     bp
        ret     10

;---------------------------------------------------------------------
; DrawText
; Purpose : draw a 0-terminated string
; Inputs  : [stack] x, y, string, colour, scale
; Outputs : none   Changes : nothing
;---------------------------------------------------------------------
%define ARG_X     word [bp+12]
%define ARG_Y     word [bp+10]
%define ARG_STR   word [bp+8]
%define ARG_COL   word [bp+6]
%define ARG_SCALE word [bp+4]
DrawText:
        push    bp
        mov     bp,sp
        pusha
        mov     si,ARG_STR
        mov     bx,ARG_X
        mov     dx,ARG_SCALE
        shl     dx,3                    ; step = 8 * scale
        cld
.next:  lodsb
        or      al,al
        jz      .done
        xor     ah,ah
        push    bx
        push    ARG_Y
        push    ax
        push    ARG_COL
        push    ARG_SCALE
        call    DrawChar
        add     bx,dx
        jmp     .next
.done:  popa
        pop     bp
        ret     10

;---------------------------------------------------------------------
; DrawTextShadow
; Purpose : same as DrawText but with a black shadow one scale step
;           down and right, so text is readable on any background
; Inputs  : [stack] x, y, string, colour, scale
; Outputs : none   Changes : nothing
;---------------------------------------------------------------------
DrawTextShadow:
        push    bp
        mov     bp,sp
        pusha
        mov     ax,ARG_X
        add     ax,ARG_SCALE
        push    ax
        mov     ax,ARG_Y
        add     ax,ARG_SCALE
        push    ax
        push    ARG_STR
        push    word COL_BLACK
        push    ARG_SCALE
        call    DrawText
        push    ARG_X
        push    ARG_Y
        push    ARG_STR
        push    ARG_COL
        push    ARG_SCALE
        call    DrawText
        popa
        pop     bp
        ret     10

;---------------------------------------------------------------------
; DrawTextCenter
; Purpose : draw shadowed text centred horizontally
; Inputs  : [stack] y, string, colour, scale
; Outputs : none   Changes : nothing
;---------------------------------------------------------------------
%define ARG_Y     word [bp+10]
%define ARG_STR   word [bp+8]
%define ARG_COL   word [bp+6]
%define ARG_SCALE word [bp+4]
DrawTextCenter:
        push    bp
        mov     bp,sp
        pusha
        push    ARG_STR
        call    StrLen
        shl     ax,3
        mul     ARG_SCALE               ; AX = pixel width
        mov     bx,SCREEN_W
        sub     bx,ax
        sar     bx,1                    ; x = (320 - width) / 2
        push    bx
        push    ARG_Y
        push    ARG_STR
        push    ARG_COL
        push    ARG_SCALE
        call    DrawTextShadow
        popa
        pop     bp
        ret     8

;---------------------------------------------------------------------
; NumToStr
; Purpose : turn a 32-bit number into a fixed number of decimal digits
;           (zero padded). Repeated division by 10; the remainders are
;           pushed on the stack and popped back in reverse order.
; Inputs  : [stack] low word, high word, digit count, buffer address
; Outputs : 0-terminated string in the buffer   Changes : nothing
;---------------------------------------------------------------------
%define ARG_LO   word [bp+10]
%define ARG_HI   word [bp+8]
%define ARG_DIG  word [bp+6]
%define ARG_BUF  word [bp+4]
NumToStr:
        push    bp
        mov     bp,sp
        pusha
        mov     ax,ARG_LO
        mov     dx,ARG_HI
        mov     bx,10
        mov     cx,ARG_DIG
.divide:
        ; 32-bit / 10 in two steps: high word first, its remainder
        ; becomes the top half of the second division
        mov     si,ax                   ; keep low word
        mov     ax,dx
        xor     dx,dx
        div     bx                      ; AX = high/10, DX = remainder
        mov     di,ax                   ; new high word
        mov     ax,si
        div     bx                      ; DX:AX / 10 -> AX, digit in DX
        push    dx
        mov     dx,di
        loop    .divide
        mov     cx,ARG_DIG
        mov     di,ARG_BUF
.store: pop     ax                      ; most significant digit first
        add     al,'0'
        mov     [di],al
        inc     di
        loop    .store
        mov     byte [di],0
        popa
        pop     bp
        ret     8

;---------------------------------------------------------------------
; SkipZeros
; Purpose : find the first non-zero digit of a number string (keeps at
;           least one digit), so 09350 is shown as 9350
; Inputs  : [stack] string   Outputs : AX = address of first digit
; Changes : AX
;---------------------------------------------------------------------
%define ARG_STR word [bp+4]
SkipZeros:
        push    bp
        mov     bp,sp
        pusha
        mov     si,ARG_STR
.next:  cmp     byte [si],'0'
        jne     .end
        cmp     byte [si+1],0
        je      .end
        inc     si
        jmp     .next
.end:   mov     [bp-2],si
        popa
        pop     bp
        ret     2
