;=====================================================================
; SYSTEM.ASM - Modules 7 and 8: keyboard and timer interrupts,
;              frame timing and the state switch
;=====================================================================

;---------------------------------------------------------------------
; KeyboardISR  (INT 09h)
; Purpose : read the scan code from port 60h and keep the key tables
;           keys[]    = 1 while a key is held
;           key_hit[] = 1 when a key goes down (cleared by KeyHit)
;           An E0h prefix byte is ignored; the fake Shift codes that
;           some keyboards send after E0h are thrown away as well.
; Inputs  : none (hardware interrupt)   Outputs : none
; Changes : nothing (DS may be anything here, so CS: is used)
;---------------------------------------------------------------------
KeyboardISR:
        push    ax
        push    bx
        in      al,60h
        cmp     al,0E0h
        jne     .notPrefix
        mov     byte [cs:kbd_e0],1      ; remember it, code comes next
        jmp     .eoi
.notPrefix:
        mov     bl,al
        and     bx,007Fh                ; index = code without release bit
        cmp     byte [cs:kbd_e0],0
        je      .normalKey
        mov     byte [cs:kbd_e0],0
        cmp     bl,SC_LSHIFT            ; E0 2A / E0 36 are fake shifts
        je      .eoi
        cmp     bl,SC_RSHIFT
        je      .eoi
.normalKey:
        test    al,80h                  ; bit 7 set = key released
        jnz     .release
        cmp     byte [cs:keys+bx],0     ; typematic repeat is not a new hit
        jne     .held
        mov     byte [cs:key_hit+bx],1
.held:  mov     byte [cs:keys+bx],1
        jmp     .eoi
.release:
        mov     byte [cs:keys+bx],0
.eoi:   mov     al,20h                  ; end of interrupt to the PIC
        out     20h,al
        pop     bx
        pop     ax
        iret

;---------------------------------------------------------------------
; TimerISR  (INT 08h)
; Purpose : count game ticks (35 per second). The PIT runs faster than
;           normal, so the old BIOS handler is only called when 65536
;           PIT counts have passed; this keeps the DOS clock correct.
; Inputs  : none   Outputs : tick_count + 1   Changes : nothing
;---------------------------------------------------------------------
TimerISR:
        push    ax
        inc     word [cs:tick_count]
        add     word [cs:pit_accum],PIT_DIVISOR
        jc      .chain                  ; 65536 counts reached
        mov     al,20h                  ; not the BIOS's turn: EOI ourselves
        out     20h,al
        pop     ax
        iret
.chain: pop     ax
        jmp     far [cs:old_int8]       ; BIOS sends its own EOI

;---------------------------------------------------------------------
; InstallHandlers
; Purpose : save the old INT 09h / 08h vectors, install ours and set
;           the PIT channel 0 to 35 Hz
; Inputs  : none   Outputs : none   Changes : nothing
;---------------------------------------------------------------------
InstallHandlers:
        pusha
        push    es
        mov     ax,3509h                ; ES:BX = old keyboard vector
        int     21h
        mov     [old_int9],bx
        mov     [old_int9+2],es
        mov     ax,3508h                ; ES:BX = old timer vector
        int     21h
        mov     [old_int8],bx
        mov     [old_int8+2],es
        mov     ax,2509h                ; DS:DX = new handler
        mov     dx,KeyboardISR
        int     21h
        mov     ax,2508h
        mov     dx,TimerISR
        int     21h
        cli                             ; reprogram the PIT in one piece
        mov     al,36h                  ; channel 0, low+high byte, mode 3
        out     43h,al
        mov     ax,PIT_DIVISOR
        out     40h,al
        mov     al,ah
        out     40h,al
        sti
        pop     es
        popa
        ret

;---------------------------------------------------------------------
; RestoreHandlers
; Purpose : put the PIT back to 18.2 Hz and restore both old vectors
; Inputs  : none   Outputs : none   Changes : nothing
;---------------------------------------------------------------------
RestoreHandlers:
        pusha
        cli
        mov     al,36h
        out     43h,al
        xor     al,al                   ; divisor 0 = 65536 = 18.2 Hz
        out     40h,al
        out     40h,al
        sti
        push    ds                      ; LDS changes DS, so save it
        lds     dx,[old_int8]
        mov     ax,2508h
        int     21h
        pop     ds
        push    ds
        lds     dx,[old_int9]
        mov     ax,2509h
        int     21h
        pop     ds
        popa
        ret

;---------------------------------------------------------------------
; WaitTick
; Purpose : wait until the timer tick counter changes (no delay loop),
;           then store how many ticks passed in frame_delta (1..4)
; Inputs  : none   Outputs : frame_delta
; Changes : nothing
;---------------------------------------------------------------------
WaitTick:
        push    ax
.wait:  mov     ax,[tick_count]
        cmp     ax,[last_tick]
        jne     .ticked
        sti
        hlt                             ; sleep until the next interrupt
        jmp     .wait
.ticked:
        push    ax
        sub     ax,[last_tick]          ; ticks since the last frame
        cmp     ax,MAX_UPDATES          ; after a very long pause do not
        jbe     .deltaOk                ; run dozens of updates at once
        mov     ax,MAX_UPDATES
.deltaOk:
        mov     [frame_delta],ax
        pop     ax
        mov     [last_tick],ax
        pop     ax
        ret

;---------------------------------------------------------------------
; KeyHit
; Purpose : tell whether a key was pressed since the last call, and
;           clear that "pressed" flag
; Inputs  : [stack] scan code
; Outputs : AX = 1 pressed, 0 not pressed
; Changes : AX
;---------------------------------------------------------------------
%define ARG_CODE word [bp+4]
KeyHit:
        push    bp
        mov     bp,sp
        pusha
        mov     bx,ARG_CODE
        and     bx,007Fh
        xor     ax,ax
        xchg    al,[key_hit+bx]         ; read and clear in one step
        mov     [bp-2],ax               ; returned AX
        popa
        pop     bp
        ret     2

;---------------------------------------------------------------------
; ClearHits
; Purpose : forget all key presses (used when the state changes)
; Inputs  : none   Outputs : none   Changes : nothing
;---------------------------------------------------------------------
ClearHits:
        pusha
        mov     di,key_hit
        mov     cx,128
        xor     al,al
        cld
        rep     stosb
        popa
        ret

;---------------------------------------------------------------------
; SetState
; Purpose : switch the state machine to a new state. The new screen is
;           marked "dirty" so that it is drawn once.
; Inputs  : [stack] new state number
; Outputs : game_state, screen_dirty   Changes : nothing
;---------------------------------------------------------------------
%define ARG_STATE word [bp+4]
SetState:
        push    bp
        mov     bp,sp
        pusha
        mov     ax,ARG_STATE
        mov     [game_state],ax
        mov     byte [screen_dirty],1
        call    ClearHits               ; old presses must not leak through
        popa
        pop     bp
        ret     2
