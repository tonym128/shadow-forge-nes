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
:   cmp #ST_STORY_OPEN
    bne :+
    jmp frame_story
:   cmp #ST_STORY_END
    bne :+
    jmp frame_story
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
    sta scroll_nt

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
    jsr enter_story_open
    rts

; =============================================================================
; OPENING & ENDING STORY SCROLLERS (ST_STORY_OPEN / ST_STORY_END)
; Smooth 60fps hardware PPU vertical scroll streaming lines off-screen via vbuf
; =============================================================================
enter_story_open:
    lda #ST_STORY_OPEN
    sta state
    lda #SONG_TITLE
    jsr set_song
    jmp story_setup

enter_story_end:
    lda #ST_STORY_END
    sta state
    lda #SONG_VICTORY
    jsr set_song
    ; fall through
story_setup:
    jsr ppu_off
    jsr oam_clear
    lda #0
    sta scroll_x
    sta scroll_y
    sta scroll_nt               ; visible starts on $2000 (blank)
    sta st_line
    sta st_row                  ; feed starts at row 0 of off-screen $2800!
    sta st_sub
    sta st_px
    sta st_tail
    lda #2
    sta st_nt                   ; off-screen nametable = $2800
    lda #18                     ; brief guard so title START doesn't skip crawl
    sta st_guard

    ; Clear BOTH vertical nametables ($2000 and $2800) to blank spaces!
    lda #$20
    ldx #$20
    jsr clear_nt
    lda #$28
    ldx #$20
    jsr clear_nt

    ; Palette: gold text on void black (pal_title)
    lda #<pal_title
    sta ptr0
    lda #>pal_title
    sta ptr0+1
    jsr load_palette
    jsr ppu_on
    rts

frame_story:
    ; Subtle sprite escort in the left margin!
    lda state
    cmp #ST_STORY_END
    beq @end_spr
    ; Opening: tiny flickering 8x8 Cinder Spark in left margin!
    lda #8
    sta spr_x
    lda #200
    sta spr_y
    lda frame
    and #$08
    beq :+
    lda #SPR_P_T1_B
    bne :++
:   lda #SPR_P_T1_A
:   sta spr_t
    lda #0
    sta spr_a
    jsr spr
    jmp @spr_done
@end_spr:
    ; Ending: radiant Tier 4 Solar Forge in left margin!
    lda #4
    sta spr_x
    lda #194
    sta spr_y
    lda #SPR_P_T4
    sta spr_t
    lda #0
    sta spr_a
    jsr meta16
@spr_done:
    jsr oam_finish

    ; Skip anytime on A or START (after brief guard)
    lda st_guard
    beq @chk_skip
    dec st_guard
    jmp @do_scroll
@chk_skip:
    lda pad_new
    and #(BTN_START | BTN_A | BTN_B)
    beq @do_scroll
    jmp @finish_story

@do_scroll:
    ; Advance scroll_y by +1px every 3 frames (smooth classic cinema crawl!)
    inc st_sub
    lda st_sub
    cmp #3
    bcs :+
    rts
:   lda #0
    sta st_sub

    ; Before revealing the next 8-pixel row at scanline 239, write it OFF-SCREEN
    ; into (st_nt, st_row) so it scrolls smoothly up from below with zero wrap artifacts!
    lda st_px
    bne @step_scroll

    ; Blank spacer on odd rows for clean 16px line spacing
    lda st_row
    and #$01
    bne @feed_blank

    lda state
    cmp #ST_STORY_END
    beq @len_end
    lda #STORY_OPEN_LEN
    bne @cmp_len
@len_end:
    lda #STORY_END_LEN
@cmp_len:
    cmp st_line
    beq @feed_tail
    bcc @feed_tail

    ldx st_line
    lda state
    cmp #ST_STORY_END
    beq @ptr_end
    lda story_open_lo,x
    sta ptr0
    lda story_open_hi,x
    sta ptr0+1
    jmp @write_row
@ptr_end:
    lda story_end_lo,x
    sta ptr0
    lda story_end_hi,x
    sta ptr0+1
@write_row:
    inc st_line
    jsr story_queue_row
    jmp @adv_row

@feed_tail:
    inc st_tail
    lda st_tail
    cmp #18                     ; let final line scroll cleanly all the way off!
    bcc @feed_blank
    jmp @finish_story
@feed_blank:
    lda #<str_blank26
    sta ptr0
    lda #>str_blank26
    sta ptr0+1
    jsr story_queue_row

@adv_row:
    inc st_row
    lda st_row
    cmp #30
    bcc @step_scroll
    lda #0
    sta st_row
    lda st_nt
    eor #2                      ; flip off-screen write target $2800 <-> $2000!
    sta st_nt

@step_scroll:
    inc scroll_y
    lda scroll_y
    cmp #240
    bcc :+
    lda #0
    sta scroll_y
    lda scroll_nt
    eor #2                      ; flip visible nametable $2000 <-> $2800!
    sta scroll_nt
:   inc st_px
    lda st_px
    cmp #8
    bcc :+
    lda #0
    sta st_px
:   rts

@finish_story:
    lda #0
    sta scroll_y
    sta scroll_nt
    lda state
    cmp #ST_STORY_END
    beq @go_vic
    jmp enter_intro
@go_vic:
    jmp enter_victory

; story_queue_row: queue ptr0 (26 chars) to (st_nt, st_row, col 3) via vbuf
story_queue_row:
    lda st_row
    ldy #3
    jsr nt_addr                 ; tmp1:tmp0 in $2000..$23BF
    lda st_nt
    beq :+
    lda tmp1
    ora #$08                    ; redirect to $2800..$2BBF!
    sta tmp1
:   jmp vb_text

; =============================================================================
; COLOSSUS !! WARNING !! INTRO SCREEN (ST_INTRO)
; =============================================================================
enter_intro:
    jsr ppu_off
    jsr oam_clear
    lda #ST_INTRO
    sta state
    lda #130                    ; ~2.1s dramatic warning (skippable with A/START!)
    sta state_timer
    lda #0
    sta scroll_x
    sta scroll_y
    sta scroll_nt

    lda #$20
    ldx #$20
    jsr clear_nt

    ; Draw top & bottom diagonal hazard stripes (rows 4..5 and rows 24..25)
    lda #$20
    ldx #$80
    jsr vram_addr
    lda #$0C
    ldx #64
@hs1:
    sta PPUDATA
    dex
    bne @hs1

    lda #$23
    ldx #$00
    jsr vram_addr
    lda #$0C
    ldx #64
@hs2:
    sta PPUDATA
    dex
    bne @hs2

    ; Bold !! WARNING !! sign with warning triangles (row 8)
    lda #<str_warn_banner
    sta ptr0
    lda #>str_warn_banner
    sta ptr0+1
    lda #$21
    ldx #$05
    jsr print_now
    ; Stamp warning triangle icons ($0D) at cols 3 & 28 of row 8
    lda #$21
    ldx #$03
    jsr vram_addr
    lda #$0D
    sta PPUDATA
    lda #$21
    ldx #$1C
    jsr vram_addr
    lda #$0D
    sta PPUDATA

    ; Approaching Colossus header (row 11)
    lda #<str_warn_sub
    sta ptr0
    lda #>str_warn_sub
    sta ptr0+1
    lda #$21
    ldx #$64
    jsr print_now

    ; COLOSSUS X / 6 (row 13)
    lda #<str_col_hdr
    sta ptr0
    lda #>str_col_hdr
    sta ptr0+1
    lda #$21
    ldx #$A5
    jsr print_now
    lda #$21
    ldx #$B3
    jsr vram_addr
    lda boss_id
    clc
    adc #$31
    sta PPUDATA

    ; Boss Name (row 16, gold pal 1!)
    ldx boss_id
    lda boss_name_lo,x
    sta ptr0
    lda boss_name_hi,x
    sta ptr0+1
    lda #$22
    ldx #$08
    jsr print_now

    ; Geometric Class Designation (row 18, white pal 2!)
    ldx boss_id
    lda boss_shape_lo,x
    sta ptr0
    lda boss_shape_hi,x
    sta ptr0+1
    lda #$22
    ldx #$45
    jsr print_now

    ; Hint (row 21)
    lda #<str_intro_hint
    sta ptr0
    lda #>str_intro_hint
    sta ptr0+1
    lda #$22
    ldx #$A3
    jsr print_now

    ; Attributes: rows 16..17 (ay=4) = pal 1 (gold boss name), rows 18..23 (ay=4/5) = pal 2
    lda #$23
    ldx #$E0                    ; ay=4 (rows 16..19): top=pal1 ($05), bot=pal2 ($A0) -> $A5
    jsr vram_addr
    lda #$A5
    ldx #8
@wa4:
    sta PPUDATA
    dex
    bne @wa4
    lda #$AA                    ; ay=5 (rows 20..23): pal 2 white
    ldx #8
@wa5:
    sta PPUDATA
    dex
    bne @wa5

    lda #<pal_warn0
    sta ptr0
    lda #>pal_warn0
    sta ptr0+1
    jsr load_palette
    lda #SFX_WARN
    jsr play_sfx
    jsr ppu_on
    rts

frame_intro:
    jsr oam_finish

    ; Pulse WARNING hazard stripe palette every 10 frames!
    lda state_timer
    and #$08
    beq @wp0
    lda #<pal_warn1
    sta ptr0
    lda #>pal_warn1
    sta ptr0+1
    jmp @wpal
@wp0:
    lda #<pal_warn0
    sta ptr0
    lda #>pal_warn0
    sta ptr0+1
@wpal:
    jsr load_palette

    ; Second klaxon siren beep midway through warning!
    lda state_timer
    cmp #80
    bne :+
    lda #SFX_WARN
    jsr play_sfx
:
    ; Allow skip after brief 12-frame guard
    lda state_timer
    cmp #118
    bcs @dec_w
    lda pad_new
    and #(BTN_START | BTN_A | BTN_B)
    bne @go
@dec_w:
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
    sta scroll_nt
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
    sta scroll_nt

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
    sta scroll_nt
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
    sta scroll_nt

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

str_warn_banner: .asciiz "!!  W A R N I N G  !!"
str_warn_sub:    .asciiz "SHADOW COLOSSUS DETECTED"
str_col_hdr:     .asciiz "=== COLOSSUS   / 6 ==="
str_intro_hint:  .asciiz "BREAK RIVETS * EXPOSE CORE"
str_blank26:     .asciiz "                          "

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
