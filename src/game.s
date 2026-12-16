; =============================================================================
; SHADOW FORGE - Master state machine, screens, score, palette reactivity
; =============================================================================
.segment "CODE"

game_init:
    lda #$FF
    sta cur_song
    lda #0
    sta scroll_x
    sta scroll_y
    sta scroll_nt
    jsr enter_title
    rts

; set_song: play song A only if changed (preserves X)
set_song:
    cmp cur_song
    beq @same
    sta cur_song
    txa
    pha
    lda cur_song
    jsr play_song
    pla
    tax
@same:
    rts

; -----------------------------------------------------------------------------
; game_frame: main per-frame dispatcher
; -----------------------------------------------------------------------------
game_frame:
    lda #0
    sta oam_i

    lda state
    cmp #ST_TITLE
    bne :+
    jmp frame_title
:   cmp #ST_INTRO
    bne :+
    jmp frame_intro
:   cmp #ST_PLAY
    bne :+
    jmp frame_play
:   cmp #ST_RELIC
    bne :+
    jmp frame_relic
:   cmp #ST_PAUSE
    bne :+
    jmp frame_pause
:   cmp #ST_DEAD
    bne :+
    jmp frame_dead
:   jmp frame_victory

; =============================================================================
; TITLE SCREEN (ST_TITLE)
; =============================================================================
enter_title:
    jsr ppu_off
    jsr oam_clear
    lda #ST_TITLE
    sta state
    lda #0
    sta scroll_x
    sta scroll_y

    lda #$20
    ldx #$20
    jsr clear_nt
    lda #$20
    ldx #0
    jsr vram_addr
    lda #<title_nt
    sta ptr0
    lda #>title_nt
    sta ptr0+1
    jsr unrle

    lda #<pal_title
    sta ptr0
    lda #>pal_title
    sta ptr0+1
    jsr load_palette

    lda #SONG_TITLE
    jsr set_song
    jsr ppu_on
    rts

frame_title:
    ; Orbiting Light Titan & Shadow Spark icons flanking "- PRESS START -"
    lda frame
    lsr a
    lsr a
    and #$1F
    tax
    lda sin32,x
    asr_like:
    ; Signed / 4 for gentle hover
    cmp #$80
    ror a
    cmp #$80
    ror a
    clc
    adc #160
    sta tmp2

    ; Left: Blazing Tier-4 Solar Forge (Light Pal 0)
    lda #34
    sta spr_x
    lda tmp2
    sta spr_y
    lda #SPR_P_T4
    sta spr_t
    lda #0
    sta spr_a
    jsr meta16

    ; Right: Shadow Pendulum Orb (Shadow Pal 1)
    lda #206
    sta spr_x
    lda tmp2
    sta spr_y
    lda #SPR_PENDULUM
    sta spr_t
    lda #1
    sta spr_a
    jsr meta16

    jsr oam_finish

    lda pad_new
    and #(BTN_START | BTN_A)
    beq @wait
    lda #SFX_TIER_UP
    jsr play_sfx
    jsr start_new_run
@wait:
    rts

start_new_run:
    lda #0
    sta boss_id
    sta relics
    sta stat_absorbs
    sta stat_maxtier
    sta stat_hits
    ldx #5
@clr_sc:
    sta score,x
    dex
    bpl @clr_sc
    lda #MAX_HP
    sta p_hp
    lda #POL_LIGHT
    sta p_pol
    lda #0
    sta p_tier
    sta p_heat
    lda #4
    sta p_nova
    jsr enter_intro
    rts

; =============================================================================
; COLOSSUS INTRO BANNER (ST_INTRO)
; =============================================================================
enter_intro:
    jsr ppu_off
    jsr oam_clear
    lda #ST_INTRO
    sta state
    lda #85                     ; ~1.4s or skip with A/START
    sta state_timer
    lda #0
    sta scroll_x
    sta scroll_y

    lda #$20
    ldx #$20
    jsr clear_nt

    lda #<str_col_hdr
    sta ptr0
    lda #>str_col_hdr
    sta ptr0+1
    lda #$21
    ldx #$47
    jsr print_now

    ; Boss number (1..6)
    lda #$21
    ldx #$55
    jsr vram_addr
    lda boss_id
    clc
    adc #$31
    sta PPUDATA

    ; Boss name
    ldx boss_id
    lda boss_name_lo,x
    sta ptr0
    lda boss_name_hi,x
    sta ptr0+1
    lda #$21
    ldx #$A8
    jsr print_now

    ; Hint
    lda #<str_intro_hint
    sta ptr0
    lda #>str_intro_hint
    sta ptr0+1
    lda #$22
    ldx #$24
    jsr print_now

    ; Show forged relic count if > 0
    lda relics
    beq @no_rel
    lda #<str_intro_rel
    sta ptr0
    lda #>str_intro_rel
    sta ptr0+1
    lda #$22
    ldx #$86
    jsr print_now
    lda #$22
    ldx #$96
    jsr vram_addr
    lda boss_id
    clc
    adc #$30
    sta PPUDATA
@no_rel:

    lda #<pal_title
    sta ptr0
    lda #>pal_title
    sta ptr0+1
    jsr load_palette
    jsr ppu_on
    rts

frame_intro:
    jsr oam_finish
    lda pad_new
    and #(BTN_START | BTN_A | BTN_B)
    bne @go
    dec state_timer
    bne @wait
@go:
    jsr start_boss_fight
@wait:
    rts

; =============================================================================
; START BOSS FIGHT -> ST_PLAY
; =============================================================================
start_boss_fight:
    jsr ppu_off
    jsr oam_clear

    lda #0
    sta scroll_x
    sta scroll_y
    sta p_invul
    sta p_fire_cd
    sta p_flip_fx
    sta nova_fx
    sta boom_timer
    sta b_shake
    sta b_flash
    sta stat_boss_hit

    ; Player spawn center-bottom
    lda #120
    sta px
    lda #184
    sta py

    ; Enforce minimum tier from permanent Relics!
    lda relics
    and #REL_CROWN
    beq @chk_flint
    lda p_tier
    cmp #2
    bcs @chk_maxt
    lda #2                      ; Start at Tier 3 White-Hot with Twin Crown!
    sta p_tier
    jmp @chk_maxt
@chk_flint:
    lda relics
    and #REL_TWIN_FLINT
    beq @chk_maxt
    lda p_tier
    bne @chk_maxt
    lda #1                      ; Minimum Tier 2 Ember with Twin Flint!
    sta p_tier
@chk_maxt:
    lda p_tier
    cmp stat_maxtier
    bcc :+
    sta stat_maxtier
:
    ; Clear player shots & enemy bullets
    lda #0
    ldx #0
@cp:
    sta ps_on,x
    inx
    cpx #MAX_PSHOT
    bne @cp
    ldx #0
@ce:
    sta eb_on,x
    inx
    cpx #MAX_EBUL
    bne @ce

    ; Load colossal arena nametable (RLE)
    lda #$20
    ldx #0
    jsr vram_addr
    ldx boss_id
    lda boss_nt_lo,x
    sta ptr0
    lda boss_nt_hi,x
    sta ptr0+1
    jsr unrle

    ; Stamp Boss number (1..6) in top-right HUD ($203A)
    lda #$20
    ldx #$3A
    jsr vram_addr
    lda boss_id
    clc
    adc #$31
    sta PPUDATA

    ; Initialize Boss rivets, core & articulated limbs
    jsr init_boss_state

    ; Apply tier-reactive Light/Dark palette
    lda #$FF
    sta cur_pal_tier
    jsr sync_arena_palette

    ; Music: Boss 0..3 = SONG_BOSS, Boss 4..5 = SONG_FINAL
    lda boss_id
    cmp #4
    bcs @fin_mus
    lda #SONG_BOSS
    jsr set_song
    jmp @go
@fin_mus:
    lda #SONG_FINAL
    jsr set_song
@go:
    lda #ST_PLAY
    sta state
    lda #$FF
    sta hud_dirty
    jsr ppu_on
    rts

; =============================================================================
; PALETTE REACTIVITY (Grows brighter from bleak shadow -> Solar Gold at Tier 4!)
; =============================================================================
sync_arena_palette:
    ; Boss 5 (Void Foundry) Phase 2 blackout unless player is Tier 4 Solar Forge!
    lda boss_id
    cmp #5
    bne @normal
    lda b_phase
    beq @normal
    lda p_tier
    cmp #3
    beq @use_t2
    lda #3                      ; pal_void!
    jmp @apply
@normal:
    lda p_tier
    cmp #3
    beq @use_t2
    cmp #2
    beq @use_t1
    lda #0                      ; pal_tier0 (cold shadow iron)
    jmp @apply
@use_t1:
    lda #1                      ; pal_tier1 (twilight iron)
    jmp @apply
@use_t2:
    lda #2                      ; pal_tier2 (radiant golden forge!)
@apply:
    cmp cur_pal_tier
    beq @done
    sta cur_pal_tier
    tax
    lda arena_pal_lo,x
    sta ptr0
    lda arena_pal_hi,x
    sta ptr0+1
    jsr load_palette
@done:
    rts

; =============================================================================
; LIVE SHMUP FRAME (ST_PLAY)
; =============================================================================
frame_play:
    ; Pause on START
    lda pad_new
    and #BTN_START
    beq :+
    lda #ST_PAUSE
    sta state
    lda #1
    sta mus_pause
    jsr oam_finish
    rts
:
    ; Screen shake decay
    lda b_shake
    beq @noshake
    dec b_shake
    lda b_shake
    and #$02
    beq :+
    lda #2
    bne @ssx
:   lda #0
@ssx:
    sta scroll_x
    jmp @timers
@noshake:
    lda #0
    sta scroll_x

@timers:
    lda boom_timer
    beq :+
    dec boom_timer
:   lda b_flash
    beq :+
    dec b_flash
:   lda nova_fx
    beq :+
    clc
    adc #6
    cmp #112
    bcc @knv
    lda #0
@knv:
    sta nova_fx
:
    ; Update Player, Shots, Boss, Enemy Bullets
    jsr update_player
    jsr update_pshots
    lda state
    cmp #ST_PLAY
    beq :+
    rts                         ; Boss defeated by player shot!
:   jsr update_boss
    lda state
    cmp #ST_PLAY
    beq :+
    rts                         ; Boss defeated by Nova/Boss update!
:   jsr update_ebullets

    ; Check death
    lda p_hp
    bne @alive
    jmp enter_dead
@alive:
    jsr sync_arena_palette
    jsr update_hud_vbuf
    jsr draw_sprites
    jsr oam_finish
    rts

; =============================================================================
; PAUSE (ST_PAUSE)
; =============================================================================
frame_pause:
    jsr draw_sprites
    jsr oam_finish
    lda pad_new
    and #BTN_START
    beq @wait
    lda #0
    sta mus_pause
    lda #ST_PLAY
    sta state
@wait:
    rts

; =============================================================================
; RELIC FORGED SCREEN (ST_RELIC) - Permanent Growth Between Colossi!
; =============================================================================
enter_relic:
    jsr ppu_off
    jsr oam_clear
    lda #ST_RELIC
    sta state
    lda #25                     ; brief input guard so holding A fire doesn't skip screen!
    sta state_timer
    lda #0
    sta scroll_x
    sta scroll_y

    ; Grant permanent relic bit for this boss!
    ldx boss_id
    lda relic_bit_tbl,x
    ora relics
    sta relics

    ; Heal +2 HP between colossi (up to MAX_HP)
    lda p_hp
    clc
    adc #2
    cmp #MAX_HP
    bcc :+
    lda #MAX_HP
:   sta p_hp

    ; Untouched boss bonus (+2000 pts!)
    lda stat_boss_hit
    bne :+
    lda #2
    ldx #2                      ; +2000
    jsr add_score_digit
:
    lda #SFX_RELIC
    jsr play_sfx

    lda #$20
    ldx #$20
    jsr clear_nt

    lda #<str_rel_top
    sta ptr0
    lda #>str_rel_top
    sta ptr0+1
    lda #$21
    ldx #$26
    jsr print_now

    lda #<str_rel_sub
    sta ptr0
    lda #>str_rel_sub
    sta ptr0+1
    lda #$21
    ldx #$86
    jsr print_now

    ; Relic Name
    ldx boss_id
    lda boss_relic_lo,x
    sta ptr0
    lda boss_relic_hi,x
    sta ptr0+1
    lda #$21
    ldx #$C8
    jsr print_now

    ; Show Score
    lda #<str_score_lbl
    sta ptr0
    lda #>str_score_lbl
    sta ptr0+1
    lda #$22
    ldx #$48
    jsr print_now
    lda #$22
    ldx #$4F
    jsr vram_addr
    jsr print_score_ppu

    lda #<str_rel_next
    sta ptr0
    lda #>str_rel_next
    sta ptr0+1
    lda #$22
    ldx #$E5
    jsr print_now

    lda #<pal_title
    sta ptr0
    lda #>pal_title
    sta ptr0+1
    jsr load_palette
    jsr ppu_on
    rts

frame_relic:
    ; Blazing player preview sprite centered above headline!
    lda #120
    sta spr_x
    lda #44
    sta spr_y
    lda #SPR_P_T4
    sta spr_t
    lda frame
    lsr a
    lsr a
    lsr a
    and #$01                    ; alternate Light & Shadow glow!
    sta spr_a
    jsr meta16
    jsr oam_finish

    lda state_timer
    beq @can_adv
    dec state_timer
    rts
@can_adv:
    lda pad_new
    and #(BTN_START | BTN_A)
    beq @wait
    inc boss_id
    jsr enter_intro
@wait:
    rts

; =============================================================================
; GAME OVER (ST_DEAD)
; =============================================================================
enter_dead:
    jsr ppu_off
    jsr oam_clear
    lda #ST_DEAD
    sta state
    lda #0
    sta scroll_x
    sta scroll_y
    jsr stop_song
    lda #$FF
    sta cur_song
    lda #SFX_BOSS_BOOM
    jsr play_sfx

    lda #$20
    ldx #$20
    jsr clear_nt

    lda #<str_dead_1
    sta ptr0
    lda #>str_dead_1
    sta ptr0+1
    lda #$21
    ldx #$67
    jsr print_now

    lda #<str_score_lbl
    sta ptr0
    lda #>str_score_lbl
    sta ptr0+1
    lda #$21
    ldx #$E8
    jsr print_now
    lda #$21
    ldx #$EF
    jsr vram_addr
    jsr print_score_ppu

    lda #<str_dead_2
    sta ptr0
    lda #>str_dead_2
    sta ptr0+1
    lda #$22
    ldx #$65
    jsr print_now

    lda #<str_dead_3
    sta ptr0
    lda #>str_dead_3
    sta ptr0+1
    lda #$22
    ldx #$A6
    jsr print_now

    lda #<pal_title
    sta ptr0
    lda #>pal_title
    sta ptr0+1
    jsr load_palette
    jsr ppu_on
    rts

frame_dead:
    jsr oam_finish
    lda pad_new
    and #(BTN_START | BTN_A)
    beq @chk_sel
    ; Retry current Colossus with full HP!
    lda #MAX_HP
    sta p_hp
    lda #4
    sta p_nova
    jsr start_boss_fight
    rts
@chk_sel:
    lda pad_new
    and #BTN_SELECT
    beq @wait
    jsr enter_title
@wait:
    rts

; =============================================================================
; VICTORY SCREEN (ST_VICTORY) - All 6 Shadow Colossi Shattered!
; =============================================================================
enter_victory:
    jsr ppu_off
    jsr oam_clear
    lda #ST_VICTORY
    sta state
    lda #0
    sta scroll_x
    sta scroll_y

    ; Victory bonus (+5000 pts!)
    lda #5
    ldx #2
    jsr add_score_digit

    lda #$20
    ldx #$20
    jsr clear_nt

    lda #<str_vic_1
    sta ptr0
    lda #>str_vic_1
    sta ptr0+1
    lda #$20
    ldx #$C6
    jsr print_now

    lda #<str_vic_2
    sta ptr0
    lda #>str_vic_2
    sta ptr0+1
    lda #$21
    ldx #$05
    jsr print_now

    lda #<str_score_lbl
    sta ptr0
    lda #>str_score_lbl
    sta ptr0+1
    lda #$21
    ldx #$C8
    jsr print_now
    lda #$21
    ldx #$CF
    jsr vram_addr
    jsr print_score_ppu

    lda #<str_vic_abs
    sta ptr0
    lda #>str_vic_abs
    sta ptr0+1
    lda #$22
    ldx #$07
    jsr print_now
    lda #$22
    ldx #$14
    jsr vram_addr
    lda stat_absorbs
    jsr print_dec3_ppu

    lda #<str_vic_tier
    sta ptr0
    lda #>str_vic_tier
    sta ptr0+1
    lda #$22
    ldx #$47
    jsr print_now
    lda #$22
    ldx #$54
    jsr vram_addr
    lda stat_maxtier
    clc
    adc #$31
    sta PPUDATA

    lda #<str_vic_end
    sta ptr0
    lda #>str_vic_end
    sta ptr0+1
    lda #$22
    ldx #$E5
    jsr print_now

    lda #<pal_tier2
    sta ptr0
    lda #>pal_tier2
    sta ptr0+1
    jsr load_palette
    lda #SONG_VICTORY
    jsr set_song
    jsr ppu_on
    rts

frame_victory:
    ; Blazing Solar Forge Titan celebrating with twin wings & wisps!
    lda #120
    sta spr_x
    lda #76
    sta spr_y
    lda #SPR_P_T4
    sta spr_t
    lda #0
    sta spr_a
    jsr meta16

    lda #112
    sta spr_x
    lda #78
    sta spr_y
    lda #SPR_WING_L
    sta spr_t
    jsr spr

    lda #136
    sta spr_x
    lda #SPR_WING_R
    sta spr_t
    jsr spr

    jsr oam_finish

    lda pad_new
    and #BTN_START
    beq @wait
    jsr enter_title
@wait:
    rts

; =============================================================================
; SCORE & TEXT HELPERS
; =============================================================================

; add_score_digit: add A (1..9) to score[X] (X=0..5, 0=100k, 3=100, 4=10, 5=1)
; Preserves Y.
add_score_digit:
    clc
    adc score,x
@carry:
    cmp #10
    bcc @store
    sec
    sbc #10
    sta score,x
    dex
    bmi @cap
    lda score,x
    clc
    adc #1
    jmp @carry
@store:
    sta score,x
    lda #$FF
    sta hud_dirty
    rts
@cap:
    lda #9
    ldx #5
@c9:
    sta score,x
    dex
    bpl @c9
    lda #$FF
    sta hud_dirty
    rts

print_score_ppu:
    ldx #0
@lp:
    lda score,x
    clc
    adc #$30
    sta PPUDATA
    inx
    cpx #6
    bne @lp
    rts

; print_dec3_ppu: prints 0..255 in A as 3 ASCII digits to PPUDATA
print_dec3_ppu:
    ldx #0
@h: cmp #100
    bcc @t0
    sec
    sbc #100
    inx
    bne @h
@t0:
    pha
    txa
    clc
    adc #$30
    sta PPUDATA
    pla
    ldx #0
@t: cmp #10
    bcc @o
    sec
    sbc #10
    inx
    bne @t
@o: pha
    txa
    clc
    adc #$30
    sta PPUDATA
    pla
    clc
    adc #$30
    sta PPUDATA
    rts

; =============================================================================
; RODATA
; =============================================================================
.segment "RODATA"
arena_pal_lo:  .byte <pal_tier0,<pal_tier1,<pal_tier2,<pal_void
arena_pal_hi:  .byte >pal_tier0,>pal_tier1,>pal_tier2,>pal_void
relic_bit_tbl: .byte REL_TWIN_FLINT, REL_ECHO_WISP, REL_MAGNET, REL_PIERCING, REL_CROWN, 0

str_col_hdr:    .asciiz "=== COLOSSUS   / 6 ==="
str_intro_hint: .asciiz "BREAK RIVETS * EXPOSE CORE"
str_intro_rel:  .asciiz "RELICS FORGED:  /5"

str_rel_top:    .asciiz "COLOSSUS SHATTERED!"
str_rel_sub:    .asciiz "NEW RELIC FORGED:"
str_score_lbl:  .asciiz "SCORE: "
str_rel_next:   .asciiz "PRESS A FOR NEXT TITAN"

str_dead_1:     .asciiz "FORGE EXTINGUISHED"
str_dead_2:     .asciiz "START: RETRY COLOSSUS"
str_dead_3:     .asciiz "SELECT: TITLE SCREEN"

str_vic_1:      .asciiz "THE SHADOWS FALL!"
str_vic_2:      .asciiz "YOU ARE THE SOLAR FORGE"
str_vic_abs:    .asciiz "ABSORBS:    "
str_vic_tier:   .asciiz "PEAK TIER:  "
str_vic_end:    .asciiz "PRESS START FOR TITLE"
