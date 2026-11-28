;=====================================================================
; ART.ASM - Module 4: original tiles and sprites
;   Every bitmap is written row by row with one letter per pixel and is
;   turned into colour numbers once by ConvertArt (XLAT).
;   . transparent  U sky   C brown   K outline  R red    S skin
;   B blue         W white Y yellow  O orange   G green  L light green
;   D dark green   N goomba brown    T tan      A gray   H dark gray
;   A descriptor is: db width, height / dw address of the pixels
;=====================================================================

;---------------- descriptors ------------------------------------------
desc_ground      db 16,16
                 dw art_ground
desc_brick       db 16,16
                 dw art_brick
desc_qblock      db 16,16
                 dw art_qblock
desc_empty       db 16,16
                 dw art_empty
desc_pipe_tl     db 16,16
                 dw art_pipe_tl
desc_pipe_tr     db 16,16
                 dw art_pipe_tr
desc_pipe_bl     db 16,16
                 dw art_pipe_bl
desc_pipe_br     db 16,16
                 dw art_pipe_br
desc_stair       db 16,16
                 dw art_stair
desc_coin        db 16,16
                 dw art_coin
desc_pole        db 16,16
                 dw art_pole
desc_pole_top    db 16,16
                 dw art_pole_top
desc_small_stand db 16,16
                 dw art_small_stand
desc_small_run   db 16,16
                 dw art_small_run
desc_small_jump  db 16,16
                 dw art_small_jump
desc_super_stand db 16,32
                 dw art_super_stand
desc_super_run   db 16,32
                 dw art_super_run
desc_super_jump  db 16,32
                 dw art_super_jump
desc_goomba      db 16,16
                 dw art_goomba
desc_goomba_flat db 16,16
                 dw art_goomba_flat
desc_koopa       db 16,16
                 dw art_koopa
desc_shell       db 16,16
                 dw art_shell
desc_mushroom    db 16,16
                 dw art_mushroom
desc_heart_full  db 8,8
                 dw art_heart_full
desc_heart_empty db 8,8
                 dw art_heart_empty

;---------------- pixel data (converted at start-up) -------------------
art_start:

art_ground:
        db 'TTTTTTTTTTTTTTTT'
        db 'CCCCCCCCCCCCCCCC'
        db 'CCKCCCCCCCCCKCCC'
        db 'CCCCCCCKCCCCCCCC'
        db 'CCCCCCCCCCCCCCKC'
        db 'CKCCCCCCCCKCCCCC'
        db 'CCCCCKCCCCCCCCCC'
        db 'CCCCCCCCCCCCKCCC'
        db 'CCCKCCCCCCCCCCCC'
        db 'CCCCCCCCKCCCCCCC'
        db 'CCCCCCCCCCCCCCKC'
        db 'CKCCCCCCCCCCCCCC'
        db 'CCCCCCKCCCCKCCCC'
        db 'CCCCCCCCCCCCCCCC'
        db 'CCCCCCCCCKCCCCCC'
        db 'KKKKKKKKKKKKKKKK'

art_brick:
        db 'TTTTTTTTTTTTTTTT'
        db 'CCCCCCCKCCCCCCCK'
        db 'CCCCCCCKCCCCCCCK'
        db 'CCCCCCCKCCCCCCCK'
        db 'KKKKKKKKKKKKKKKK'
        db 'CCCKCCCCCCCKCCCC'
        db 'CCCKCCCCCCCKCCCC'
        db 'CCCKCCCCCCCKCCCC'
        db 'KKKKKKKKKKKKKKKK'
        db 'CCCCCCCKCCCCCCCK'
        db 'CCCCCCCKCCCCCCCK'
        db 'CCCCCCCKCCCCCCCK'
        db 'KKKKKKKKKKKKKKKK'
        db 'CCCKCCCCCCCKCCCC'
        db 'CCCKCCCCCCCKCCCC'
        db 'KKKKKKKKKKKKKKKK'

art_qblock:
        db 'OOOOOOOOOOOOOOOK'
        db 'OYYYYYYYYYYYYYYK'
        db 'OYKYYYYYYYYYYKYK'
        db 'OYYYYOOOOOYYYYYK'
        db 'OYYYOOKKKOOYYYYK'
        db 'OYYYOOKYYOOKYYYK'
        db 'OYYYYKKYYOOKYYYK'
        db 'OYYYYYYYOOKKYYYK'
        db 'OYYYYYYOOKKYYYYK'
        db 'OYYYYYYOOKYYYYYK'
        db 'OYYYYYYYKKYYYYYK'
        db 'OYYYYYYOOYYYYYYK'
        db 'OYYYYYYOOKYYYYYK'
        db 'OYKYYYYYKKYYYKYK'
        db 'OYYYYYYYYYYYYYYK'
        db 'KKKKKKKKKKKKKKKK'

art_empty:
        db 'KKKKKKKKKKKKKKKK'
        db 'KNNNNNNNNNNNNNNK'
        db 'KNKNNNNNNNNNNKNK'
        db 'KNNNNNNNNNNNNNNK'
        db 'KNNNNNNNNNNNNNNK'
        db 'KNNNNNNNNNNNNNNK'
        db 'KNNNNNNNNNNNNNNK'
        db 'KNNNNNNNNNNNNNNK'
        db 'KNNNNNNNNNNNNNNK'
        db 'KNNNNNNNNNNNNNNK'
        db 'KNNNNNNNNNNNNNNK'
        db 'KNNNNNNNNNNNNNNK'
        db 'KNNNNNNNNNNNNNNK'
        db 'KNKNNNNNNNNNNKNK'
        db 'KNNNNNNNNNNNNNNK'
        db 'KKKKKKKKKKKKKKKK'

art_pipe_tl:
        db 'KKKKKKKKKKKKKKKK'
        db 'KLLGGGGGGGGGGGGG'
        db 'KLLGGGGGGGGGGGGG'
        db 'KLLGGGGGGGGGGGGG'
        db 'KLLGGGGGGGGGGGGG'
        db 'KLLGGGGGGGGGGGGG'
        db 'KLLGGGGGGGGGGGGG'
        db 'KLLGGGGGGGGGGGGG'
        db 'KLLGGGGGGGGGGGGG'
        db 'KLLGGGGGGGGGGGGG'
        db 'KLLGGGGGGGGGGGGG'
        db 'KLLGGGGGGGGGGGGG'
        db 'KLLGGGGGGGGGGGGG'
        db 'KLLGGGGGGGGGGGGG'
        db 'KKKKKKKKKKKKKKKK'
        db '..KKKKKKKKKKKKKK'

art_pipe_tr:
        db 'KKKKKKKKKKKKKKKK'
        db 'GGGGGGGGGGDDGDDK'
        db 'GGGGGGGGGGDDGDDK'
        db 'GGGGGGGGGGDDGDDK'
        db 'GGGGGGGGGGDDGDDK'
        db 'GGGGGGGGGGDDGDDK'
        db 'GGGGGGGGGGDDGDDK'
        db 'GGGGGGGGGGDDGDDK'
        db 'GGGGGGGGGGDDGDDK'
        db 'GGGGGGGGGGDDGDDK'
        db 'GGGGGGGGGGDDGDDK'
        db 'GGGGGGGGGGDDGDDK'
        db 'GGGGGGGGGGDDGDDK'
        db 'GGGGGGGGGGDDGDDK'
        db 'KKKKKKKKKKKKKKKK'
        db 'KKKKKKKKKKKKKK..'

art_pipe_bl:
        db '..KLLGGGGGGGGGGG'
        db '..KLLGGGGGGGGGGG'
        db '..KLLGGGGGGGGGGG'
        db '..KLLGGGGGGGGGGG'
        db '..KLLGGGGGGGGGGG'
        db '..KLLGGGGGGGGGGG'
        db '..KLLGGGGGGGGGGG'
        db '..KLLGGGGGGGGGGG'
        db '..KLLGGGGGGGGGGG'
        db '..KLLGGGGGGGGGGG'
        db '..KLLGGGGGGGGGGG'
        db '..KLLGGGGGGGGGGG'
        db '..KLLGGGGGGGGGGG'
        db '..KLLGGGGGGGGGGG'
        db '..KLLGGGGGGGGGGG'
        db '..KLLGGGGGGGGGGG'

art_pipe_br:
        db 'GGGGGGGGDDGDDK..'
        db 'GGGGGGGGDDGDDK..'
        db 'GGGGGGGGDDGDDK..'
        db 'GGGGGGGGDDGDDK..'
        db 'GGGGGGGGDDGDDK..'
        db 'GGGGGGGGDDGDDK..'
        db 'GGGGGGGGDDGDDK..'
        db 'GGGGGGGGDDGDDK..'
        db 'GGGGGGGGDDGDDK..'
        db 'GGGGGGGGDDGDDK..'
        db 'GGGGGGGGDDGDDK..'
        db 'GGGGGGGGDDGDDK..'
        db 'GGGGGGGGDDGDDK..'
        db 'GGGGGGGGDDGDDK..'
        db 'GGGGGGGGDDGDDK..'
        db 'GGGGGGGGDDGDDK..'

art_stair:
        db 'TTTTTTTTTTTTTTTK'
        db 'TCCCCCCCCCCCCCKK'
        db 'TCTCCCCCCCCCCKCK'
        db 'TCCTCCCCCCCCKCCK'
        db 'TCCCTTTTTTTTCCCK'
        db 'TCCCTCCCCCCKCCCK'
        db 'TCCCTCCCCCCKCCCK'
        db 'TCCCTCCCCCCKCCCK'
        db 'TCCCTCCCCCCKCCCK'
        db 'TCCCTCCCCCCKCCCK'
        db 'TCCCTCCCCCCKCCCK'
        db 'TCCCKKKKKKKKCCCK'
        db 'TCCKCCCCCCCCTCCK'
        db 'TCKCCCCCCCCCCTCK'
        db 'TKCCCCCCCCCCCCTK'
        db 'KKKKKKKKKKKKKKKK'

art_coin:
        db '................'
        db '......KKKK......'
        db '.....KYYYYK.....'
        db '....KYYWYYYK....'
        db '....KYWYYYYK....'
        db '....KYWYYOYK....'
        db '....KYWYYOYK....'
        db '....KYWYYOYK....'
        db '....KYWYYOYK....'
        db '....KYWYYOYK....'
        db '....KYYYYOYK....'
        db '....KYYYYYYK....'
        db '.....KYYYYK.....'
        db '......KKKK......'
        db '................'
        db '................'

art_pole:
        db '.......LG.......'
        db '.......LG.......'
        db '.......LG.......'
        db '.......LG.......'
        db '.......LG.......'
        db '.......LG.......'
        db '.......LG.......'
        db '.......LG.......'
        db '.......LG.......'
        db '.......LG.......'
        db '.......LG.......'
        db '.......LG.......'
        db '.......LG.......'
        db '.......LG.......'
        db '.......LG.......'
        db '.......LG.......'

art_pole_top:
        db '......KKKK......'
        db '.....KLLLGK.....'
        db '.....KLLGGK.....'
        db '......KKKK......'
        db 'WWWWWWWLG.......'
        db '.WWGWWWLG.......'
        db '..WGGGWLG.......'
        db '...WGWWLG.......'
        db '....WWWLG.......'
        db '.....WWLG.......'
        db '......WLG.......'
        db '.......LG.......'
        db '.......LG.......'
        db '.......LG.......'
        db '.......LG.......'
        db '.......LG.......'

;---- Small Mario, facing right
art_small_stand:
        db '.....RRRRR......'
        db '....RRRRRRRRR...'
        db '....KKKSSKS.....'
        db '...KSKSSSKSSS...'
        db '...KSKKSSSKSSS..'
        db '...KKSSSSKKKK...'
        db '.....SSSSSSS....'
        db '....RRBRRR......'
        db '...RRRBRRBRRR...'
        db '..RRRRBBBBRRRR..'
        db '..SSRBYBBYBRSS..'
        db '..SSSBBBBBBSSS..'
        db '..SSBBBBBBBBSS..'
        db '....BBB..BBB....'
        db '...KKK....KKK...'
        db '..KKKK....KKKK..'

art_small_run:
        db '.....RRRRR......'
        db '....RRRRRRRRR...'
        db '....KKKSSKS.....'
        db '...KSKSSSKSSS...'
        db '...KSKKSSSKSSS..'
        db '...KKSSSSKKKK...'
        db '.....SSSSSSS....'
        db '..RRRRBBRR.SS...'
        db 'SSRRRRBBBRRSSS..'
        db 'SSS.RRBYBBBBK...'
        db '.S..BBBBBBBBK...'
        db '...BBBBBBBBBK...'
        db '..BBBBBB.BBBK...'
        db '..KKBBB...BB....'
        db '..KK.......KK...'
        db '...........KKK..'

art_small_jump:
        db '.............SSS'
        db '.....RRRRR...SSS'
        db '....RRRRRRRRRSS.'
        db '....KKKSSKS.RRR.'
        db '...KSKSSSKSSRRR.'
        db '...KSKKSSSKSSRR.'
        db '...KKSSSSKKKKR..'
        db '.....SSSSSSSRR..'
        db '..RRRRRBRRRBR...'
        db '.RRRRRRRBRRRB..K'
        db 'SSRRRRRRBBBBB..K'
        db 'SSS.BBBRBBYBBYBK'
        db '.S.KBBBBBBBBBBBK'
        db '..KKKBBBBBBBBBBK'
        db '.KKKBBBBBBB.....'
        db '.K..BBBB........'

;---- Super Mario (16 x 32), facing right
art_super_stand:
        db '......RRRRR.....'
        db '....RRRRRRRRR...'
        db '...RRRRRRRRRRR..'
        db '...KKKKSSKS.....'
        db '..KSSKSSSSKSS...'
        db '..KSSKKSSSKSSS..'
        db '..KKSSSSSKKKKS..'
        db '...KSSSSSSSKK...'
        db '....SSSSSSSS....'
        db '....RRRBRRR.....'
        db '...RRRRBRRRRR...'
        db '..RRRRRBBRRRRR..'
        db '.RRRRRRBBRRRRRR.'
        db '.RRRRRBBBBRRRRR.'
        db 'RRRRRBYBBYBRRRRR'
        db 'RRRRBBBBBBBBRRRR'
        db 'SSSRBBBBBBBBRSSS'
        db 'SSSSBBBBBBBBSSSS'
        db 'SSSSBBBBBBBBSSSS'
        db '.SS.BBBBBBBB.SS.'
        db '....BBBBBBBB....'
        db '...BBBBBBBBBB...'
        db '...BBBBBBBBBB...'
        db '...BBBBBBBBBB...'
        db '...BBBB..BBBB...'
        db '...BBBB..BBBB...'
        db '...BBBB..BBBB...'
        db '...BBB....BBB...'
        db '..KKKK....KKKK..'
        db '.KKKKK....KKKKK.'
        db 'KKKKKK....KKKKKK'
        db 'KKKKKK....KKKKKK'

art_super_run:
        db '......RRRRR.....'
        db '....RRRRRRRRR...'
        db '...RRRRRRRRRRR..'
        db '...KKKKSSKS.....'
        db '..KSSKSSSSKSS...'
        db '..KSSKKSSSKSSS..'
        db '..KKSSSSSKKKKS..'
        db '...KSSSSSSSKK...'
        db '....SSSSSSSS....'
        db '....RRRBRRR.....'
        db '...RRRRBRRRRR.SS'
        db '..RRRRRBBRRRRSSS'
        db '.RRRRRRBBRRRRSS.'
        db 'SSRRRRBBBBRRR...'
        db 'SSSRRBYBBYBR....'
        db 'SSS.BBBBBBBB....'
        db '.S..BBBBBBBB....'
        db '....BBBBBBBBB...'
        db '...BBBBBBBBBBB..'
        db '..BBBBBB.BBBBBB.'
        db '..BBBBB...BBBBB.'
        db '.BBBBB.....BBBB.'
        db '.BBBB......BBBB.'
        db '.BBBB.......BBB.'
        db 'BBBB........BBB.'
        db 'BBB.........BBB.'
        db 'BBB.........BBB.'
        db 'BBB..........BB.'
        db 'KKKK........KKK.'
        db 'KKKKK.......KKKK'
        db '.KKKK.......KKKK'
        db '..KKK........KKK'

art_super_jump:
        db '.............SSS'
        db '......RRRRR..SSS'
        db '....RRRRRRRRRSS.'
        db '...RRRRRRRRRRRR.'
        db '...KKKKSSKS..RR.'
        db '..KSSKSSSSKSSRR.'
        db '..KSSKKSSSKSSRR.'
        db '..KKSSSSSKKKKRR.'
        db '...KSSSSSSSKRR..'
        db '....SSSSSSSSRR..'
        db '..RRRRRBRRRBRR..'
        db '.RRRRRRBRRRBR...'
        db 'RRRRRRRBBBBBR...'
        db 'SSRRRRBYBBYBB...'
        db 'SSSRRBBBBBBBB...'
        db 'SSS.BBBBBBBBB...'
        db '.S..BBBBBBBBB...'
        db '....BBBBBBBBBB..'
        db '...BBBBBBBBBBBB.'
        db '..BBBBBB..BBBBBK'
        db '..BBBBB....BBBKK'
        db '.BBBBB......BKKK'
        db '.BBBB.......KKK.'
        db '.BBBB...........'
        db 'BBBB............'
        db 'BBB.............'
        db 'BBB.............'
        db 'KKKK............'
        db 'KKKKK...........'
        db '.KKKK...........'
        db '................'
        db '................'

;---- enemies and items
art_goomba:
        db '......NNNN......'
        db '....NNNNNNNN....'
        db '...NNNNNNNNNN...'
        db '..NKKNNNNNNKKN..'
        db '.NNNWKNNNNKWNNN.'
        db '.NNNWKKKKKKWNNN.'
        db 'NNNNWKWNNWKWNNNN'
        db 'NNNNWWWNNWWWNNNN'
        db 'NNNNNNNNNNNNNNNN'
        db '.NNNNTTTTTTNNNN.'
        db '....TTTTTTTT....'
        db '....TTTTTTTT....'
        db '..KKKTTTTTTKK...'
        db '.KKKKKTTTTKKKK..'
        db '.KKKKKK..KKKKKK.'
        db '..KKKK....KKKK..'

art_goomba_flat:
        db '................'
        db '................'
        db '................'
        db '................'
        db '................'
        db '................'
        db '................'
        db '................'
        db '....NNNNNNNN....'
        db '..NNKKNNNNKKNN..'
        db '.NNNWWNNNNWWNNN.'
        db 'NNNNNNNNNNNNNNNN'
        db '.NNNNTTTTTTNNNN.'
        db '..TTTTTTTTTTTT..'
        db '.KKKKK....KKKKK.'
        db 'KKKKKK....KKKKKK'

art_koopa:
        db '..........SSS...'
        db '.........SSSSS..'
        db '.........SWKSS..'
        db '.........SKKSS..'
        db '....GGG...SSSS..'
        db '..GGLGGGG.SSS...'
        db '.GGLLLGGGGSS....'
        db '.GLGGGLGGGSS....'
        db 'GGLGGGLLGGSS....'
        db 'GLLLLLGLGGW.....'
        db 'GGLGGLGLLGW.....'
        db '.WWWWWWWWWW.....'
        db '..SSSS..SSSS....'
        db '..SSS....SSS....'
        db '.KKK....KKKK....'
        db 'KKKK...KKKKK....'

art_shell:
        db '................'
        db '................'
        db '................'
        db '................'
        db '................'
        db '.....KKKKKK.....'
        db '...KKGGLLGGKK...'
        db '..KGGLLGGLLGGK..'
        db '.KGLGGGLLGGGLGK.'
        db '.KGLLLGLLGLLLGK.'
        db 'KGGLGGGLLGGGLGGK'
        db 'KGLLLLLLLLLLLLGK'
        db 'KWWWWWWWWWWWWWWK'
        db '.KWKWKWKWKWKWKK.'
        db '..KKKKKKKKKKKK..'
        db '................'

art_mushroom:
        db '................'
        db '.....KKKKKK.....'
        db '...KKRRWWRRKK...'
        db '..KRRRWWWWRRRK..'
        db '.KRRRRWWWWRRRRK.'
        db '.KWWRRRWWRRRWWK.'
        db 'KWWWWRRRRRRWWWWK'
        db 'KWWWWRRRRRRWWWWK'
        db 'KRWWRRRRRRRRWWRK'
        db 'KRRRRKKKKKKRRRRK'
        db '.KKKKTTTTTTKKKK.'
        db '...KTTKTTKTTK...'
        db '...KTTKTTKTTK...'
        db '...KTTTTTTTTK...'
        db '...KTTTTTTTTK...'
        db '....KKKKKKKK....'

art_heart_full:
        db '.KK..KK.'
        db 'KRRKKRRK'
        db 'KRWRRRRK'
        db 'KRRRRRRK'
        db '.KRRRRK.'
        db '..KRRK..'
        db '...KK...'
        db '........'

art_heart_empty:
        db '.KK..KK.'
        db 'KHHKKHHK'
        db 'KHHHHHHK'
        db 'KHHHHHHK'
        db '.KHHHHK.'
        db '..KHHK..'
        db '...KK...'
        db '........'

art_end:
