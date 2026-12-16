; =============================================================================
; SHADOW FORGE - 6 Colossal Shadow Bosses, Destructible BG Rivets,
; Exposed Core, Articulated Limbs, and Polarity Enemy Bullets
; =============================================================================
.segment "CODE"

; -----------------------------------------------------------------------------
; init_boss_state: populate rivets, core HP/coords, and articulated limbs
; -----------------------------------------------------------------------------
init_boss_state:
    ldx boss_id
    lda #0
    sta b_phase
    sta b_step
    lda #40
    sta b_timer
    lda boss_core_hp,x
    sta b_core_hp
    sta b_core_max
    lda boss_rcount,x
    sta b_rivets_left
    lda boss_core_tx,x
    asl a
    asl a
    asl a
    sta b_core_x
    lda boss_core_ty,x
    asl a
    asl a
    asl a
    sta b_core_y
    ; Core starts SHADOW on even bosses, LIGHT on odd bosses
    txa
    and #$01
    sta b_core_pol

    ; Populate 4 rivet slots from boss_r_*[boss_id*4 + i]
    txa
    asl a
    asl a
    sta tmp0                    ; base index in boss_r_*
    lda boss_rivet_hp,x
    sta tmp1                    ; rivet HP
    lda boss_rcount,x
    sta tmp2                    ; rivet count

    ldy #0
@riv_lp:
    cpy tmp2
    bcs @riv_empty
    tya
    clc
    adc tmp0
    tax
    lda boss_r_tx,x
    sta rv_tx,y
    asl a
    asl a
    asl a
    sta rv_x,y
    lda boss_r_ty,x
    sta rv_ty,y
    asl a
    asl a
    asl a
    sta rv_y,y
    lda boss_r_pol,x
    sta rv_pol,y
    lda tmp1
    sta rv_hp,y
    jmp @riv_nxt
@riv_empty:
    lda #0
    sta rv_hp,y
@riv_nxt:
    iny
    cpy #MAX_RIV
    bne @riv_lp

    ; Setup articulated limbs for this boss!
    lda #0
    sta lm_on
    sta lm_on+1
    sta lm_phase
    lda #16
    sta lm_phase+1

    ldx boss_id
    beq @limb_beetle
    cpx #1
    beq @limb_bell
    cpx #2
    beq @limb_hand
    cpx #3
    beq @limb_kraken
    cpx #4
    bne :+
    jmp @limb_eclipse
:   jmp @limb_foundry

@limb_beetle: ; Twin Pincers
    lda #1
    sta lm_on
    sta lm_on+1
    lda #SPR_PINCER
    sta lm_spr
    sta lm_spr+1
    lda #POL_SHADOW
    sta lm_pol
    lda #POL_LIGHT
    sta lm_pol+1
    lda #64
    sta lm_x
    lda #176
    sta lm_x+1
    lda #118
    sta lm_y
    sta lm_y+1
    rts

@limb_bell: ; Single Giant Swinging Iron Clapper
    lda #1
    sta lm_on
    lda #SPR_CLAPPER
    sta lm_spr
    lda #POL_LIGHT
    sta lm_pol
    lda #120
    sta lm_x
    lda #122
    sta lm_y
    rts

@limb_hand: ; Slamming Hollow Fist
    lda #1
    sta lm_on
    lda #SPR_FIST
    sta lm_spr
    lda #POL_SHADOW
    sta lm_pol
    lda #120
    sta lm_x
    lda #118
    sta lm_y
    rts

@limb_kraken: ; Twin Writhing Tentacles
    lda #1
    sta lm_on
    sta lm_on+1
    lda #SPR_TENTACLE
    sta lm_spr
    sta lm_spr+1
    lda #POL_SHADOW
    sta lm_pol
    lda #POL_LIGHT
    sta lm_pol+1
    lda #52
    sta lm_x
    lda #188
    sta lm_x+1
    lda #124
    sta lm_y
    sta lm_y+1
    rts

@limb_eclipse: ; Swinging Eclipse Pendulum Orb
    lda #1
    sta lm_on
    lda #SPR_PENDULUM
    sta lm_spr
    lda #POL_LIGHT
    sta lm_pol
    lda #120
    sta lm_x
    lda #126
    sta lm_y
    rts

@limb_foundry: ; Twin Foundry Fists!
    lda #1
    sta lm_on
    sta lm_on+1
    lda #SPR_FIST
    sta lm_spr
    sta lm_spr+1
    lda #POL_SHADOW
    sta lm_pol
    lda #POL_LIGHT
    sta lm_pol+1
    lda #60
    sta lm_x
    lda #180
    sta lm_x+1
    lda #120
    sta lm_y
    sta lm_y+1
    rts

; -----------------------------------------------------------------------------
; pshot_check_boss: test player shot Y (loop_i) against Rivets & Exposed Core!
; Returns Carry SET if shot hit & should be destroyed.
; -----------------------------------------------------------------------------
pshot_check_boss:
    ; 1. Check active Rivets first (in Phase 0, or any remaining rivet)
    ldx #0
@rlp:
    stx loop_j
    lda rv_hp,x
    beq @rnxt
    ldy loop_i
    ; X overlap: |ps_x - (rv_x+4)| < 12
    lda ps_x,y
    sec
    sbc rv_x,x
    sec
    sbc #4
    jsr abs_a
    cmp #12
    bcs @rnxt
    ; Y overlap: |ps_y - (rv_y+4)| < 12
    lda ps_y,y
    sec
    sbc rv_y,x
    sec
    sbc #4
    jsr abs_a
    cmp #12
    bcs @rnxt

    ; HIT RIVET X! Polarity advantage: opposite polarity deals 2x damage!
    lda ps_dmg,y
    sta tmp0
    lda ps_pol,y
    cmp rv_pol,x
    beq @same_pol
    asl tmp0                    ; 2x OPPOSITE POLARITY BONUS!
@same_pol:
    jsr damage_rivet_x
    sec                         ; shot consumed!
    rts
@rnxt:
    ldx loop_j
    inx
    cpx #MAX_RIV
    bne @rlp

    ; 2. If Phase 1 (Core Exposed!), check Core hitbox!
    lda b_phase
    beq @miss
    ldy loop_i
    lda ps_x,y
    sec
    sbc b_core_x
    sec
    sbc #4
    jsr abs_a
    cmp #14
    bcs @miss
    lda ps_y,y
    sec
    sbc b_core_y
    sec
    sbc #4
    jsr abs_a
    cmp #14
    bcs @miss

    ; HIT EXPOSED CORE!
    lda ps_dmg,y
    sta tmp0
    lda ps_pol,y
    cmp b_core_pol
    beq :+
    asl tmp0                    ; 2x opposite polarity damage!
:   jsr damage_boss_core
    sec
    rts
@miss:
    clc
    rts

; damage_rivet_x: apply tmp0 damage to rivet X (loop_j)
damage_rivet_x:
    lda #6
    sta b_flash
    lda #1
    ldx #4                      ; +10 score per hit
    jsr add_score_digit

    ldx loop_j
    lda rv_hp,x
    sec
    sbc tmp0
    beq @brk
    bcc @brk
    sta rv_hp,x
    lda #SFX_RIVET_HIT
    jsr play_sfx
    rts

@brk:
    ; RIVET SHATTERED!!
    lda #0
    sta rv_hp,x
    lda #SFX_RIVET_BRK
    jsr play_sfx
    lda #14
    sta b_shake
    lda rv_x,x
    sta boom_x
    lda rv_y,x
    sta boom_y
    lda #22
    sta boom_timer

    ; Live VRAM swap: replace 16x16 rivet tiles with BG_RIVET_BROKEN!
    lda rv_tx,x
    sta tmp3
    lda rv_ty,x
    sta tmp4
    lda #BG_RIVET_BROKEN
    jsr queue_bg_2x2

    ; +500 score & +25 Forge Heat!
    lda #5
    ldx #3
    jsr add_score_digit
    lda #25
    jsr add_forge_heat

    dec b_rivets_left
    bne @done
    ; ALL RIVETS SHATTERED -> EXPOSE THE FURNACE CORE (PHASE 1)!!
    lda #1
    sta b_phase
    lda #20
    sta b_shake
    lda #SFX_TIER_UP
    jsr play_sfx

    ; Swap Sealed Core -> Glowing Exposed Furnace Core live in VRAM!
    ldx boss_id
    lda boss_core_tx,x
    sta tmp3
    lda boss_core_ty,x
    sta tmp4
    lda #BG_CORE_OPEN
    jsr queue_bg_2x2
    lda #$FF
    sta hud_dirty
@done:
    rts

; damage_boss_core: apply tmp0 damage to b_core_hp
damage_boss_core:
    lda #6
    sta b_flash
    lda #$FF
    sta hud_dirty
    lda #2
    ldx #4                      ; +20 score per core hit
    jsr add_score_digit
    lda #SFX_RIVET_HIT
    jsr play_sfx

    lda b_core_hp
    sec
    sbc tmp0
    beq @dead
    bcc @dead
    sta b_core_hp
    rts

@dead:
    ; COLOSSUS SHATTERED!!
    lda #0
    sta b_core_hp
    lda #SFX_BOSS_BOOM
    jsr play_sfx
    ; +1000 boss kill score
    lda #1
    ldx #2
    jsr add_score_digit

    lda boss_id
    cmp #(NUM_BOSSES - 1)
    bcc @next_rel
    jmp enter_story_end
@next_rel:
    jmp enter_relic

; boss_take_nova_hit: Anvil Nova slams all active rivets or the exposed core!
boss_take_nova_hit:
    lda b_phase
    bne @nova_core
    ; Hit every remaining rivet for 10 damage!
    ldx #0
@nlp:
    stx loop_j
    lda rv_hp,x
    beq @nnxt
    lda #10
    sta tmp0
    jsr damage_rivet_x
@nnxt:
    ldx loop_j
    inx
    cpx #MAX_RIV
    bne @nlp
    rts
@nova_core:
    lda #16
    sta tmp0
    jmp damage_boss_core

; -----------------------------------------------------------------------------
; update_boss: animate articulated limbs & fire Light/Shadow bullet patterns!
; -----------------------------------------------------------------------------
update_boss:
    jsr update_boss_limbs

    ; Boss 4 & 5 periodically flip their exposed Core polarity (Eclipse Rhythm!)
    lda boss_id
    cmp #4
    bcc @pat_tick
    lda frame
    and #$7F
    bne @pat_tick
    lda b_core_pol
    eor #1
    sta b_core_pol

@pat_tick:
    dec b_timer
    beq :+
    rts
:   inc b_step

    ; Faster firing cadence in Phase 1 (Core Exposed) and on higher bosses!
    lda #46
    sec
    sbc boss_id
    sbc boss_id
    sbc boss_id
    ldy b_phase
    beq :+
    sec
    sbc #10                     ; faster in Phase 2!
:   cmp #18
    bcs :+
    lda #18
:   sta b_timer

    ; Alternate Light (0) and Shadow (1) volleys so polarity flipping shines!
    lda b_step
    and #$01
    sta tmp5                    ; bullet polarity for this volley

    ; Dispatch signature attack pattern per boss!
    lda boss_id
    beq @pat_beetle
    cmp #1
    beq @pat_bell
    cmp #2
    beq @pat_hand
    cmp #3
    bne :+
    jmp @pat_kraken
:   cmp #4
    bne :+
    jmp @pat_eclipse
:   jmp @pat_foundry

@pat_beetle: ; 3-way alternating Light/Shadow gear spread from center!
    lda #124
    sta tmp0
    lda #104
    sta tmp1
    lda #$FF                    ; -1
    sta tmp2
    lda #2                      ; vy = 2
    sta tmp3
    jsr spawn_ebul
    lda #0
    sta tmp2
    jsr spawn_ebul
    lda #1
    sta tmp2
    jsr spawn_ebul
    rts

@pat_bell: ; Wide 4-way ringing wave from the swinging Clapper!
    lda lm_x
    clc
    adc #4
    sta tmp0
    lda lm_y
    clc
    adc #10
    sta tmp1
    lda #$FE                    ; -2
    sta tmp2
    lda #2
    sta tmp3
    jsr spawn_ebul
    lda #$FF
    sta tmp2
    jsr spawn_ebul
    lda #1
    sta tmp2
    jsr spawn_ebul
    lda #2
    sta tmp2
    jsr spawn_ebul
    rts

@pat_hand: ; 5-finger fan alternating Light & Shadow bullets!
    lda #56
    sta tmp0
    lda #104
    sta tmp1
    lda #0
    sta tmp2
    lda #2
    sta tmp3
    ldy #5
@hf:
    sty loop_j
    jsr spawn_ebul
    lda tmp0
    clc
    adc #34
    sta tmp0
    lda tmp5
    eor #1                      ; alternate Light/Shadow across the 5 fingers!
    sta tmp5
    ldy loop_j
    dey
    bne @hf
    rts

@pat_kraken: ; Twin streams from left & right furnace vents (opposite polarities!)
    lda #84
    sta tmp0
    lda #98
    sta tmp1
    lda #$FF
    sta tmp2
    lda #2
    sta tmp3
    jsr spawn_ebul
    lda #0
    sta tmp2
    jsr spawn_ebul

    ; Flip polarity for right vent!
    lda tmp5
    eor #1
    sta tmp5
    lda #164
    sta tmp0
    lda #0
    sta tmp2
    jsr spawn_ebul
    lda #1
    sta tmp2
    jsr spawn_ebul
    rts

@pat_eclipse: ; Sweeping dual-polarity eclipse spiral!
    lda lm_x
    clc
    adc #4
    sta tmp0
    lda lm_y
    clc
    adc #8
    sta tmp1
    lda #2
    sta tmp3
    lda #$FE
    sta tmp2
    jsr spawn_ebul
    lda #2
    sta tmp2
    jsr spawn_ebul
    ; Inner pair of opposite polarity!
    lda tmp5
    eor #1
    sta tmp5
    lda #$FF
    sta tmp2
    lda #3
    sta tmp3
    jsr spawn_ebul
    lda #1
    sta tmp2
    jsr spawn_ebul
    rts

@pat_foundry: ; Final Titan: 5-way crossfire from twin fists + center core!
    ; Left fist (Shadow)
    lda lm_x
    clc
    adc #4
    sta tmp0
    lda lm_y
    clc
    adc #10
    sta tmp1
    lda #0
    sta tmp2
    lda #3
    sta tmp3
    lda #POL_SHADOW
    sta tmp5
    jsr spawn_ebul
    lda #1
    sta tmp2
    lda #2
    sta tmp3
    jsr spawn_ebul

    ; Right fist (Light)
    lda lm_x+1
    clc
    adc #4
    sta tmp0
    lda lm_y+1
    clc
    adc #10
    sta tmp1
    lda #0
    sta tmp2
    lda #3
    sta tmp3
    lda #POL_LIGHT
    sta tmp5
    jsr spawn_ebul
    lda #$FF
    sta tmp2
    lda #2
    sta tmp3
    jsr spawn_ebul

    ; Center core burst
    lda #124
    sta tmp0
    lda #102
    sta tmp1
    lda #0
    sta tmp2
    lda #2
    sta tmp3
    lda b_core_pol
    sta tmp5
    jsr spawn_ebul
    rts

; -----------------------------------------------------------------------------
; update_boss_limbs: smooth sine-sweeping articulated limbs + touch check!
; -----------------------------------------------------------------------------
update_boss_limbs:
    ldy #0
@lp:
    sty loop_i
    lda lm_on,y
    bne :+
    jmp @nxt
:

    ; Advance sine phase every 3 frames
    lda frame
    and #$03
    bne @pos
    lda lm_phase,y
    clc
    adc #1
    sta lm_phase,y
@pos:
    lda lm_phase,y
    and #$1F
    tax
    lda sin32,x
    sta tmp0                    ; signed -28..+28

    ; Compute limb position based on boss type!
    lda boss_id
    cmp #1
    beq @m_swing                ; Bell clapper swings wide X
    cmp #4
    beq @m_swing                ; Eclipse pendulum swings wide X
    cmp #2
    beq @m_slam                 ; Hollow hand slams Y down & up!

    ; Twin limbs (Beetle Pincers, Kraken Tentacles, Foundry Fists):
    ; Left limb around X=68, Right around X=172, bobbing Y=118..146!
    tya
    beq @l_left
    lda #172
    clc
    adc tmp0
    sta lm_x,y
    jmp @bob_y
@l_left:
    lda #68
    sec
    sbc tmp0
    sta lm_x,y
@bob_y:
    lda lm_phase,y
    clc
    adc #8
    and #$1F
    tax
    lda sin32,x
    cmp #$80
    ror a                       ; /2 (-14..+14)
    clc
    adc #130
    sta lm_y,y
    jmp @chk_hit

@m_swing:
    ; Wide pendulum sweep: X = 120 + sin32*2 (-56..+56)
    lda tmp0
    asl a
    clc
    adc #120
    sta lm_x,y
    lda #124
    sta lm_y,y
    jmp @chk_hit

@m_slam:
    ; Hollow Hand tracks player X slowly & slams Y down to 170!
    lda lm_x,y
    cmp px
    beq @sy
    bcc @sx_inc
    sec
    sbc #1
    sta lm_x,y
    jmp @sy
@sx_inc:
    clc
    adc #1
    sta lm_x,y
@sy:
    lda tmp0
    clc
    adc #146                    ; 118..174 slam arc!
    sta lm_y,y

@chk_hit:
    ldy loop_i
    lda px
    sec
    sbc lm_x,y
    jsr abs_a
    cmp #12
    bcs @nxt
    lda py
    sec
    sbc lm_y,y
    jsr abs_a
    cmp #12
    bcs @nxt
    jsr damage_player
@nxt:
    ldy loop_i
    iny
    cpy #MAX_LIMB
    beq :+
    jmp @lp
:   rts

; -----------------------------------------------------------------------------
; spawn_ebul: tmp0=x, tmp1=y, tmp2=vx, tmp3=vy, tmp5=pol. Preserves tmp0..tmp5.
; -----------------------------------------------------------------------------
spawn_ebul:
    ldx #0
@lp:
    lda eb_on,x
    beq @found
    inx
    cpx #MAX_EBUL
    bne @lp
    rts
@found:
    lda #1
    sta eb_on,x
    lda tmp0
    sta eb_x,x
    lda tmp1
    sta eb_y,x
    lda tmp2
    sta eb_vx,x
    lda tmp3
    sta eb_vy,x
    lda tmp5
    sta eb_pol,x
    rts

; -----------------------------------------------------------------------------
; update_ebullets: move enemy bullets & check POLARITY ABSORPTION vs DAMAGE!
; -----------------------------------------------------------------------------
update_ebullets:
    ldy #0
@lp:
    sty loop_i
    lda eb_on,y
    bne :+
    jmp @nxt
:

    ; Move every frame (or X every 2nd frame for smooth gentle diagonals)
    lda eb_y,y
    clc
    adc eb_vy,y
    cmp #220
    bcs @kill
    sta eb_y,y

    lda frame
    and #$01
    bne @chk_p
    lda eb_x,y
    clc
    adc eb_vx,y
    cmp #10
    bcc @kill
    cmp #242
    bcs @kill
    sta eb_x,y

@chk_p:
    ; Check collision with player center (px+4, py+4)!
    ; Matching polarity uses generous ABSORPTION radius (12px, or 16px with Magnet Relic!)
    ; Opposite polarity uses tight shmup hitbox (6px) so dodging feels super fair!
    lda eb_pol,y
    cmp p_pol
    beq @same_pol

    ; OPPOSITE POLARITY -> tight 6px damage hitbox!
    lda eb_x,y
    sec
    sbc px
    sec
    sbc #4
    jsr abs_a
    cmp #7
    bcs @nxt
    lda eb_y,y
    sec
    sbc py
    sec
    sbc #4
    jsr abs_a
    cmp #7
    bcs @nxt
    ; Hit!
    jsr damage_player
    jmp @kill

@same_pol:
    ; MATCHING POLARITY -> generous Absorption Magnet radius!
    lda #12
    sta tmp0
    lda relics
    and #REL_MAGNET
    beq :+
    lda #17                     ; Wide Magnet Ring relic!
    sta tmp0
:   lda eb_x,y
    sec
    sbc px
    sec
    sbc #4
    jsr abs_a
    cmp tmp0
    bcs @nxt
    lda eb_y,y
    sec
    sbc py
    sec
    sbc #4
    jsr abs_a
    cmp tmp0
    bcs @nxt
    ; ABSORBED!! Fuel Forge Heat + Counter-Spark!
    jsr on_bullet_absorbed
@kill:
    ldy loop_i
    lda #0
    sta eb_on,y
@nxt:
    ldy loop_i
    iny
    cpy #MAX_EBUL
    beq :+
    jmp @lp
:   rts

; abs_a: signed 8-bit |A| -> A
abs_a:
    bpl :+
    eor #$FF
    clc
    adc #1
:   rts
