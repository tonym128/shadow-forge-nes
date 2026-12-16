; =============================================================================
; SHADOW FORGE - Live BG 2x2 Tile Swaps, Incremental HUD, & Sprite Renderer
; (All sprite loops strictly use Y so spr/meta16 never clobber loop counters!)
; =============================================================================
.segment "CODE"

; -----------------------------------------------------------------------------
; queue_bg_2x2: swap a 16x16 BG block at tile (tmp3=tx, tmp4=ty) to tile A..A+3
; -----------------------------------------------------------------------------
queue_bg_2x2:
    sta tmp5                    ; base tile ID
    ; Top 2 tiles
    lda tmp4
    ldy tmp3
    jsr nt_addr                 ; tmp1:tmp0
    lda #2
    jsr vb_start
    bcs @done
    lda tmp5
    sta vbuf,x
    clc
    adc #1
    sta vbuf+1,x

    ; Bottom 2 tiles
    lda tmp4
    clc
    adc #1
    ldy tmp3
    jsr nt_addr
    lda #2
    jsr vb_start
    bcs @done
    lda tmp5
    clc
    adc #2
    sta vbuf,x
    clc
    adc #1
    sta vbuf+1,x
@done:
    rts

; -----------------------------------------------------------------------------
; update_hud_vbuf: update HUD rows 1, 2 & bottom Boss HP bar when hud_dirty != 0
; -----------------------------------------------------------------------------
update_hud_vbuf:
    lda hud_dirty
    bne :+
    rts
:   lda #0
    sta hud_dirty

    ; 1. HP hearts (5 tiles at $2024)
    lda #$20
    sta tmp1
    lda #$24
    sta tmp0
    lda #5
    jsr vb_start
    bcc :+
    rts
:   ldy #0
@hp_lp:
    cpy p_hp
    bcc @hp_f
    lda #$05                    ; empty heart
    bne @hp_w
@hp_f:
    lda #$04                    ; full heart
@hp_w:
    sta vbuf,x
    inx
    iny
    cpy #5
    bne @hp_lp

    ; 2. Polarity label (4 chars at $202E: "LGHT" or "SHDW")
    lda #$20
    sta tmp1
    lda #$2E
    sta tmp0
    lda #4
    jsr vb_start
    bcc :+
    rts
:   lda p_pol
    bne @pol_s
    lda #'L'
    sta vbuf,x
    lda #'G'
    sta vbuf+1,x
    lda #'H'
    sta vbuf+2,x
    lda #'T'
    sta vbuf+3,x
    jmp @tier_u
@pol_s:
    lda #'S'
    sta vbuf,x
    lda #'H'
    sta vbuf+1,x
    lda #'D'
    sta vbuf+2,x
    lda #'W'
    sta vbuf+3,x

@tier_u:
    ; 3. Tier digit (1..4 at $2035)
    lda #$20
    sta tmp1
    lda #$35
    sta tmp0
    lda #1
    jsr vb_start
    bcc :+
    rts
:   lda p_tier
    clc
    adc #$31
    sta vbuf,x

    ; 4. Heat bar (5 pips at $2044; each pip = 20 heat)
    lda #$20
    sta tmp1
    lda #$44
    sta tmp0
    lda #5
    jsr vb_start
    bcc :+
    rts
:   lda p_heat
    ldy #0
@ht_lp:
    cmp #20
    bcc @ht_e
    sec
    sbc #20
    pha
    lda #$01                    ; solid pip
    sta vbuf,x
    pla
    jmp @ht_n
@ht_e:
    pha
    lda #$02                    ; empty pip
    sta vbuf,x
    pla
@ht_n:
    inx
    iny
    cpy #5
    bne @ht_lp

    ; 5. 6-digit Score (at $204D)
    lda #$20
    sta tmp1
    lda #$4D
    sta tmp0
    lda #6
    jsr vb_start
    bcc :+
    rts
:   ldy #0
@sc_lp:
    lda score,y
    clc
    adc #$30
    sta vbuf,x
    inx
    iny
    cpy #6
    bne @sc_lp

    ; 6. Nova indicator (3 chars at $205A: "RDY" or charge digit)
    lda #$20
    sta tmp1
    lda #$5A
    sta tmp0
    lda #3
    jsr vb_start
    bcc :+
    rts
:   lda p_nova
    cmp #8
    bcc @nv_chg
    lda #'R'
    sta vbuf,x
    lda #'D'
    sta vbuf+1,x
    lda #'Y'
    sta vbuf+2,x
    jmp @boss_bar
@nv_chg:
    lda p_nova
    clc
    adc #$30
    sta vbuf,x
    lda #'/'
    sta vbuf+1,x
    lda #'8'
    sta vbuf+2,x

@boss_bar:
    ; 7. Bottom Boss HP Bar (10 pips at $2395 = row 28, col 21)
    lda #$23
    sta tmp1
    lda #$95
    sta tmp0
    lda #10
    jsr vb_start
    bcc :+
    rts
:   ; If Phase 0 (Rivets still up), show full bar (or bright blocks)
    ; In Phase 1 (Core Exposed), scale b_core_hp / (b_core_max/10)!
    lda b_phase
    bne @core_pips
    lda #10
    sta tmp2
    jmp @draw_bp
@core_pips:
    ; Approximate filled pips = (b_core_hp * 10) / b_core_max via repeated subtract
    ; Keep super fast: step = max(1, b_core_max >> 3)
    lda b_core_max
    lsr a
    lsr a
    lsr a                       ; ~max/8
    bne :+
    lda #1
:   sta tmp3
    lda b_core_hp
    ldy #0
@bp_div:
    cmp tmp3
    bcc @bp_got
    sec
    sbc tmp3
    iny
    cpy #10
    bne @bp_div
@bp_got:
    lda b_core_hp
    beq @bp_z
    cpy #0
    bne @bp_z
    ldy #1                      ; always at least 1 pip while alive!
@bp_z:
    sty tmp2

@draw_bp:
    ldy #0
@bp_lp:
    cpy tmp2
    bcc @bp_f
    lda #$02
    bne @bp_w
@bp_f:
    lda #$01
@bp_w:
    sta vbuf,x
    inx
    iny
    cpy #10
    bne @bp_lp
    rts

; =============================================================================
; SPRITE RENDERING (draw_sprites)
; =============================================================================
draw_sprites:
    jsr draw_player_sprite
    jsr draw_boss_limbs_and_fx
    jsr draw_pshots
    jsr draw_ebullets
    rts

; -----------------------------------------------------------------------------
; draw_player_sprite: grows visually from 8x8 Cinder -> 32px Solar Forge Titan!
; -----------------------------------------------------------------------------
draw_player_sprite:
    ; Invulnerability blink
    lda p_invul
    and #$04
    beq :+
    rts
:   lda p_pol                   ; Pal 0 = LIGHT (gold/white), Pal 1 = SHADOW (violet/cyan)
    sta spr_a

    lda p_tier
    beq @t0
    cmp #1
    beq @t1
    cmp #2
    beq @t2
    jmp @t3

@t0: ; TIER 1: TINY 8x8 CINDER SPARK! (Big vs Small contrast!)
    lda px
    clc
    adc #4
    sta spr_x
    lda py
    clc
    adc #4
    sta spr_y
    lda frame
    and #$08
    beq :+
    lda #SPR_P_T1_B
    bne :++
:   lda #SPR_P_T1_A
:   sta spr_t
    jsr spr
    ; Permanent Echo Wisp relic if unlocked!
    lda relics
    and #REL_ECHO_WISP
    bne :+
    jmp @flip_ring
:   jmp @draw_wisps

@t1: ; TIER 2: 16x16 EMBER SMITH
    lda px
    sta spr_x
    lda py
    sta spr_y
    lda #SPR_P_T2
    sta spr_t
    jsr meta16
    lda relics
    and #REL_ECHO_WISP
    bne :+
    jmp @flip_ring
:   jmp @draw_wisps

@t2: ; TIER 3: 16x16 WHITE-HOT KNIGHT + TWIN ORBITING WISPS!
    lda px
    sta spr_x
    lda py
    sta spr_y
    lda #SPR_P_T3
    sta spr_t
    jsr meta16
    jmp @draw_wisps

@t3: ; TIER 4: SOLAR FORGE RADIANT TITAN + TWIN GLOWING WINGS + TWIN WISPS!
    lda px
    sta spr_x
    lda py
    sta spr_y
    lda #SPR_P_T4
    sta spr_t
    jsr meta16
    ; Left glowing wing halo
    lda px
    sec
    sbc #8
    sta spr_x
    lda py
    clc
    adc #3
    sta spr_y
    lda #SPR_WING_L
    sta spr_t
    jsr spr
    ; Right glowing wing halo
    lda px
    clc
    adc #16
    sta spr_x
    lda #SPR_WING_R
    sta spr_t
    jsr spr

@draw_wisps:
    ; Orbiting Spark-Wisps flanking left & right (bob gently with frame)
    lda frame
    and #$10
    lsr a
    lsr a
    lsr a                       ; 0 or 2px bob
    clc
    adc py
    clc
    adc #4
    sta spr_y
    lda #SPR_WISP
    sta spr_t
    lda p_pol
    sta spr_a
    ; Right wisp
    lda px
    clc
    adc #18
    sta spr_x
    jsr spr
    ; Left wisp (if Tier >= 2 or Twin Crown relic)
    lda p_tier
    cmp #2
    bcs @lw
    lda relics
    and #REL_CROWN
    beq @flip_ring
@lw:
    lda px
    sec
    sbc #10
    bcc @flip_ring
    sta spr_x
    jsr spr

@flip_ring:
    ; Brief glowing absorption / polarity-flip aura ring!
    lda p_flip_fx
    beq @done
    lda px
    clc
    adc #4
    sta spr_x
    lda py
    clc
    adc #4
    sta spr_y
    lda #SPR_ABSORB
    sta spr_t
    lda p_pol
    sta spr_a
    jsr spr
@done:
    rts

; -----------------------------------------------------------------------------
; draw_boss_limbs_and_fx: articulated limbs, exposed core glint, Nova, Boom!
; -----------------------------------------------------------------------------
draw_boss_limbs_and_fx:
    ; Articulated boss limbs (strictly using Y!)
    ldy #0
@llp:
    lda lm_on,y
    beq @lnxt
    lda lm_x,y
    sta spr_x
    lda lm_y,y
    sta spr_y
    lda lm_spr,y
    sta spr_t
    ; Boss 4 Eclipse Pendulum uses live core polarity color; others use iron pal 2
    lda boss_id
    cmp #4
    bne @iron_p
    lda b_core_pol
    jmp @set_la
@iron_p:
    lda #2
@set_la:
    sta spr_a
    jsr meta16                  ; preserves Y!
@lnxt:
    iny
    cpy #MAX_LIMB
    bne @llp

    ; Pulsing polarity indicator glint on Exposed Core (Phase 1!)
    lda b_phase
    beq @chk_nova
    lda frame
    and #$08
    beq @chk_nova
    lda b_core_x
    clc
    adc #4
    sta spr_x
    lda b_core_y
    clc
    adc #4
    sta spr_y
    lda #SPR_ABSORB
    sta spr_t
    lda b_core_pol              ; shows whether Core is currently LIGHT or SHADOW!
    sta spr_a
    jsr spr

@chk_nova:
    lda nova_fx
    beq @chk_boom
    lda #SPR_ABSORB
    sta spr_t
    lda #3                      ; Solar flare palette 3
    sta spr_a
    ; 4-direction expanding Anvil Nova wave around player!
    lda px
    clc
    adc nova_fx
    bcs @nv_l
    sta spr_x
    lda py
    sta spr_y
    jsr spr
@nv_l:
    lda px
    sec
    sbc nova_fx
    bcc @nv_u
    sta spr_x
    lda py
    sta spr_y
    jsr spr
@nv_u:
    lda py
    sec
    sbc nova_fx
    cmp #32
    bcc @chk_boom
    sta spr_y
    lda px
    sta spr_x
    jsr spr

@chk_boom:
    lda boom_timer
    beq @done
    lda boom_x
    sta spr_x
    lda boom_y
    sta spr_y
    lda boom_timer
    and #$04
    beq :+
    lda #SPR_BOOM0
    bne :++
:   lda #SPR_BOOM1
:   sta spr_t
    lda #3
    sta spr_a
    jsr spr
    lda spr_x
    clc
    adc #8
    sta spr_x
    jsr spr
@done:
    rts

; -----------------------------------------------------------------------------
; draw_pshots: strictly uses Y (spr preserves Y!)
; -----------------------------------------------------------------------------
draw_pshots:
    ldy #0
@lp:
    lda ps_on,y
    beq @nxt
    lda ps_x,y
    sta spr_x
    lda ps_y,y
    sta spr_y
    lda ps_pol,y
    sta spr_a
    lda ps_big,y
    beq @sm
    cmp #1
    beq @lg
    lda #SPR_SUNLANCE
    bne @go
@sm:
    lda #SPR_SHOT_SM
    bne @go
@lg:
    lda #SPR_SHOT_LG
@go:
    sta spr_t
    jsr spr                     ; preserves Y!
@nxt:
    iny
    cpy #MAX_PSHOT
    bne @lp
    rts

; -----------------------------------------------------------------------------
; draw_ebullets: alternates draw order (even=forward, odd=reverse), uses Y!
; -----------------------------------------------------------------------------
draw_ebullets:
    lda frame
    and #$01
    bne @rev
    ldy #0
@flp:
    lda eb_on,y
    beq @fnxt
    jsr draw_one_ebul
@fnxt:
    iny
    cpy #MAX_EBUL
    bne @flp
    rts

@rev:
    ldy #(MAX_EBUL - 1)
@rlp:
    lda eb_on,y
    beq @rnxt
    jsr draw_one_ebul
@rnxt:
    dey
    bpl @rlp
    rts

; draw_one_ebul: Y = bullet index (preserved!)
draw_one_ebul:
    lda eb_x,y
    sta spr_x
    lda eb_y,y
    sta spr_y
    lda eb_pol,y
    sta spr_a                   ; 0 = LIGHT gold/white, 1 = SHADOW violet/cyan
    beq @el
    lda #SPR_EBUL_SHADOW        ; hollow shadow diamond!
    bne @ep
@el:
    lda #SPR_EBUL_LIGHT         ; blazing sun orb!
@ep:
    sta spr_t
    jmp spr                     ; preserves Y!
