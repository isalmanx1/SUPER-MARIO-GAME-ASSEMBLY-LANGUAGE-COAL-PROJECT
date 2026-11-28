;=====================================================================
; MARIO.ASM - Super Mario Engine
; EL2003 Computer Organization and Assembly Language, Semester Project
;
; Build : nasm -f bin src\mario.asm -i src\ -o MARIO.COM   (see build.bat)
; Run   : inside DOSBox type MARIO
;
; Calling convention used by every procedure in this program
;   - the caller pushes the parameters in the order they are written in
;     the procedure header (first parameter is pushed first)
;   - the procedure builds a BP frame, so the LAST parameter is at [bp+4]
;   - the procedure removes its own parameters with RET n
;   - a value is returned in AX; all other registers are preserved
;     (PUSHA/POPA, the returned AX is written into the saved copy at [bp-2])
;=====================================================================
        cpu     186
        org     100h

%include "const.inc"

;---------------------------------------------------------------------
; Start
; Purpose : program entry. Prepares memory, video, interrupts, then runs
;           the state machine until the EXIT state is reached.
;---------------------------------------------------------------------
Start:
        cld                             ; string instructions go forward
        ; uninitialised data is NOT zero in a .COM file, clear it first
        mov     di,bss_start
        mov     cx,bss_end-bss_start
        xor     al,al
        rep     stosb                   ; ES = CS = PSP at entry

        ; give back all memory above our 64 KB segment ...
        mov     ah,4Ah
        mov     bx,1000h                ; 1000h paragraphs = 64 KB
        int     21h
        jc      .noMemory
        ; ... and ask DOS for a 64000-byte block for the frame buffer
        mov     ah,48h
        mov     bx,FB_PARAS
        int     21h
        jc      .noMemory
        mov     [fb_seg],ax

        call    LoadFont                ; copy the 8x8 BIOS font
        call    ConvertArt              ; turn the art letters into colours

        push    word 13h
        call    SetVideoMode            ; 320 x 200 x 256
        call    SetPalette
        call    InstallHandlers         ; keyboard 09h + timer 08h

        push    word ST_TITLE
        call    SetState

;---------------- main loop: one pass = one drawn frame ----------------
; The game logic runs once for EVERY timer tick that passed (fixed time
; step), the picture is drawn once. If a frame ever takes longer than a
; tick the game does not slow down or stutter, it just catches up.
.mainLoop:
        call    WaitTick                ; frame order step 1
        mov     cx,[frame_delta]        ; ticks to catch up (1..4)
.update:
        mov     bx,[game_state]
        shl     bx,1                    ; word table
        call    [update_table+bx]       ; jump table: logic of the state
        cmp     word [game_state],ST_EXIT
        je      .leave
        loop    .update
        mov     bx,[game_state]
        shl     bx,1
        call    [draw_table+bx]         ; jump table: picture of the state
        inc     word [render_counter]
        call    PresentFrame            ; frame order step 10
        jmp     .mainLoop

;---------------- clean exit: the only way back to DOS -----------------
.leave:
        call    RestoreHandlers
        push    word 03h
        call    SetVideoMode            ; text mode also restores the palette
        mov     es,[fb_seg]
        mov     ah,49h                  ; free the frame buffer block
        int     21h
        mov     ax,4C00h
        int     21h

.noMemory:                              ; nothing is hooked yet, just leave
        mov     dx,msg_no_memory
        mov     ah,09h
        int     21h
        mov     ax,4C01h
        int     21h

%include "system.asm"
%include "video.asm"
%include "text.asm"
%include "level.asm"
%include "hero.asm"
%include "enemies.asm"
%include "items.asm"
%include "hud.asm"
%include "states.asm"
%include "data.asm"
%include "art.asm"

;=====================================================================
; Uninitialised data (cleared at Start, not stored in MARIO.COM)
;=====================================================================
section .bss
bss_start:
keys            resb 128                ; 1 = key held (index = scan code)
key_hit         resb 128                ; 1 = key went down since last read
xlat_table      resb 256                ; art letter -> colour index
font_data       resb 1024               ; 128 characters x 8 rows
work_map        resb MAP_SIZE           ; map that changes during play
enemy_table     resb MAX_ENEMIES*E_SIZE
item_table      resb MAX_ITEMS*E_SIZE   ; mushrooms
num_buf         resb 16                 ; digits made by NumToStr
hud_cache       resb SCREEN_W*HUD_H     ; last drawn HUD strip (5120 bytes)
bss_end:
