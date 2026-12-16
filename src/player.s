; =============================================================================
; Player shmup controls, Light/Shadow Polarity Flip, 4-Tier Growth & Relics,
; Anvil Nova, and Player Shot simulation
; =============================================================================
.segment "CODE"

update_player:
    lda p_invul
    beq :+
    dec p_invul
:   lda p_fire_cd
    beq :+
    dec p_fire_cd
:   lda p_flip_fx
    beq :+
    dec p_flip_fx
:
    ; ---- 1. Instant Light/Shadow Polarity Flip on B press! ----
    lda pad_new
    and #BTN_B
    beq @chk_nova
    lda p_pol
    eor #1
    sta p_pol
    lda #10
    sta p_flip_fx
    lda #$FF
    sta hud_dirty
    lda p_pol
    beq @fl_l
    lda #SFX_FLIP_S
    jsr play_sfx
    jmp @chk_nova
@fl_l:
    lda #SFX_FLIP_L
    jsr play_sfx

    ; ---- 2. ANVIL NOVA on SELECT (when p_nova >= 8)! ----
@chk_nova:
    lda pad_new
    and #BTN_SELECT
    beq @move
    lda p_nova
    cmp #8
    bcc @move
    jsr trigger_anvil_nova

    ; ---- 3. Crisp 8-Way Shmup Movement (2 px/frame!) ----
@move:
    lda pad
    and #BTN_LEFT
    beq @chk_r
    lda px
    sec
    sbc #2
    cmp #ARENA_LEFT
    bcs :+
    lda #ARENA_LEFT
:   sta px
    jmp @chk_ud
@chk_r:
    lda pad
    and #BTN_RIGHT
    beq @chk_ud
    lda px
    clc
    adc #2
    cmp #ARENA_RIGHT
    bcc :+
    lda #ARENA_RIGHT
:   sta px

@chk_ud:
    lda pad
    and #BTN_UP
    beq @chk_d
    lda py
    sec
    sbc #2
    cmp #ARENA_TOP
    bcs :+
    lda #ARENA_TOP
:   sta py
    jmp @chk_fire
@chk_d:
    lda pad
    and #BTN_DOWN
    beq @chk_fire
    lda py
    clc
    adc #2
    cmp #ARENA_BOT
    bcc :+
    lda #ARENA_BOT
:   sta py

    ; ---- 4. Growing Forge Cannon Autofire (Hold or Tap A) ----
@chk_fire:
    lda pad
    and #BTN_A
    beq @done_p
    lda p_fire_cd
    bne @done_p
    jsr fire_player_weapon
@done_p:
    rts

; -----------------------------------------------------------------------------
; fire_player_weapon: scales dramatically across Tiers 1..4 + Relics!
;   Tier 0 (Cinder):     1 narrow bolt (cd=9, dmg=1)
;   Tier 1 (Ember):      2 twin bolts (cd=8, dmg=1)
;   Tier 2 (White-Hot):  3 spread bolts + wisp shots (cd=8, dmg=2 center)
;   Tier 3 (Solar Forge):Heavy Sun-Lance center (dmg=3) + twin side flares (cd=7)
; -----------------------------------------------------------------------------
fire_player_weapon:
    ; Sound by polarity
    lda p_pol
    beq @sl
    lda #SFX_SHOT_S
    jsr play_sfx
    jmp @tiers
@sl:
    lda #SFX_SHOT_L
    jsr play_sfx

@tiers:
    ; Bonus damage from Piercing Slag relic!
    lda #0
    sta tmp7
    lda relics
    and #REL_PIERCING
    beq :+
    lda #1
    sta tmp7                    ; +1 damage per bolt!
:
    lda p_tier
    beq @t0
    cmp #1
    beq @t1
    cmp #2
    beq @t2
    jmp @t3

@t0: ; TIER 1 - CINDER (tiny single bolt)
    lda #9
    sta p_fire_cd
    lda px
    clc
    adc #4
    sta tmp0
    lda py
    sec
    sbc #4
    sta tmp1
    lda #0                      ; vx
    sta tmp2
    lda #1
    clc
    adc tmp7
    sta tmp3                    ; dmg
    lda #0                      ; small sprite
    sta tmp4
    jsr spawn_pshot
    ; If Echo Wisp relic earned, fire 1 wisp shot on odd volleys
    lda relics
    and #REL_ECHO_WISP
    beq @ret_f
    lda frame
    and #$08
    beq @ret_f
    lda px
    clc
    adc #16
    sta tmp0
    jsr spawn_pshot
@ret_f:
    rts

@t1: ; TIER 2 - EMBER (twin parallel bolts!)
    lda #8
    sta p_fire_cd
    lda py
    sec
    sbc #4
    sta tmp1
    lda #0
    sta tmp2
    lda #1
    clc
    adc tmp7
    sta tmp3
    lda #0
    sta tmp4
    lda px
    sta tmp0
    jsr spawn_pshot
    lda px
    clc
    adc #8
    sta tmp0
    jsr spawn_pshot
    rts

@t2: ; TIER 3 - WHITE-HOT (heavy center + angled twin spread!)
    lda #8
    sta p_fire_cd
    lda py
    sec
    sbc #6
    sta tmp1
    ; Center heavy bolt
    lda px
    clc
    adc #4
    sta tmp0
    lda #0
    sta tmp2
    lda #2
    clc
    adc tmp7
    sta tmp3
    lda #1                      ; large sprite
    sta tmp4
    jsr spawn_pshot
    ; Left angled flare
    lda px
    sec
    sbc #4
    sta tmp0
    lda #$FF                    ; vx = -1
    sta tmp2
    lda #1
    clc
    adc tmp7
    sta tmp3
    lda #0
    sta tmp4
    jsr spawn_pshot
    ; Right angled flare
    lda px
    clc
    adc #12
    sta tmp0
    lda #1                      ; vx = +1
    sta tmp2
    jsr spawn_pshot
    rts

@t3: ; TIER 4 - SOLAR FORGE (blazing twin SUN-LANCES + outer wing flares!)
    lda #7
    sta p_fire_cd
    lda py
    sec
    sbc #8
    sta tmp1
    ; Twin heavy Sun-Lances!
    lda #0
    sta tmp2
    lda #2
    clc
    adc tmp7
    sta tmp3
    lda #2                      ; SUNLANCE sprite!
    sta tmp4
    lda px
    sta tmp0
    jsr spawn_pshot
    lda px
    clc
    adc #8
    sta tmp0
    jsr spawn_pshot
    ; Twin angled flares from glowing wings!
    lda #1
    clc
    adc tmp7
    sta tmp3
    lda #1
    sta tmp4
    lda px
    sec
    sbc #8
    sta tmp0
    lda #$FF
    sta tmp2
    jsr spawn_pshot
    lda px
    clc
    adc #16
    sta tmp0
    lda #1
    sta tmp2
    jsr spawn_pshot
    rts

; spawn_pshot: tmp0=x, tmp1=y, tmp2=vx, tmp3=dmg, tmp4=big. Preserves tmp0..tmp7.
spawn_pshot:
    ldx #0
@lp:
    lda ps_on,x
    beq @found
    inx
    cpx #MAX_PSHOT
    bne @lp
    rts
@found:
    lda #1
    sta ps_on,x
    lda tmp0
    sta ps_x,x
    lda tmp1
    sta ps_y,x
    lda tmp2
    sta ps_vx,x
    lda p_pol
    sta ps_pol,x
    lda tmp3
    sta ps_dmg,x
    lda tmp4
    sta ps_big,x
    rts

; -----------------------------------------------------------------------------
; add_forge_heat: A = heat amount -> climbs Tiers 0 -> 1 -> 2 -> 3!
; -----------------------------------------------------------------------------
add_forge_heat:
    clc
    adc p_heat
    cmp #100
    bcc @store
    ; Level up Tier if below Tier 3 (Solar Forge)!
    lda p_tier
    cmp #3
    bcs @cap100
    inc p_tier
    lda p_tier
    cmp stat_maxtier
    bcc :+
    sta stat_maxtier
:   lda #20                     ; keep momentum into new tier
    sta p_heat
    lda #SFX_TIER_UP
    jsr play_sfx
    lda #8
    sta b_shake
    lda #$FF
    sta hud_dirty
    rts
@cap100:
    lda #100
@store:
    sta p_heat
    lda #$FF
    sta hud_dirty
    rts

; -----------------------------------------------------------------------------
; on_bullet_absorbed: called when matching-polarity bullet hits player!
;   +18 Heat, +1 Nova charge (+2 with Crown), +100 Score, fires counter-spark!
; -----------------------------------------------------------------------------
on_bullet_absorbed:
    lda stat_absorbs
    cmp #255
    beq :+
    inc stat_absorbs
:   lda #10
    sta p_flip_fx
    lda #SFX_ABSORB
    jsr play_sfx

    ; +100 score (digit 3)
    lda #1
    ldx #3
    jsr add_score_digit

    ; Nova charge (+1, or +2 with Twin Crown relic!)
    lda #1
    sta tmp0
    lda relics
    and #REL_CROWN
    beq :+
    lda #2
    sta tmp0
:   lda p_nova
    clc
    adc tmp0
    cmp #8
    bcc :+
    lda #8
:   sta p_nova

    ; +18 Forge Heat!
    lda #18
    jsr add_forge_heat

    ; Fire a blazing Homing Counter-Spark straight up!
    lda px
    clc
    adc #4
    sta tmp0
    lda py
    sec
    sbc #8
    sta tmp1
    lda #0
    sta tmp2
    lda #3                      ; high-damage counter spark!
    sta tmp3
    lda #2                      ; Sun-Lance graphic
    sta tmp4
    jsr spawn_pshot
    rts

; -----------------------------------------------------------------------------
; trigger_anvil_nova: screen-clearing light/shadow shockwave!
;   Converts ALL active enemy bullets into bonus score + slams Boss!
; -----------------------------------------------------------------------------
trigger_anvil_nova:
    lda #0
    sta p_nova
    lda #12
    sta nova_fx
    lda #16
    sta b_shake
    lda #35
    sta p_invul
    lda #SFX_NOVA
    jsr play_sfx
    lda #$FF
    sta hud_dirty

    ; Vaporize all enemy bullets into +100 score each!
    ldy #0
@clr_b:
    lda eb_on,y
    beq @nb
    lda #0
    sta eb_on,y
    lda #1
    ldx #3
    jsr add_score_digit         ; preserves Y
@nb:
    iny
    cpy #MAX_EBUL
    bne @clr_b

    ; Heavy Nova damage directly to active rivets OR exposed core!
    jsr boss_take_nova_hit
    rts

; -----------------------------------------------------------------------------
; damage_player: opposite-polarity bullet or limb hits Platty/Smith!
;   Drops 1 Power Tier (respecting Relic floor) & -1 HP!
; -----------------------------------------------------------------------------
damage_player:
    lda p_invul
    bne @inv
    lda #65
    sta p_invul
    inc stat_hits
    inc stat_boss_hit
    lda #10
    sta b_shake
    lda #SFX_HURT
    jsr play_sfx
    lda #$FF
    sta hud_dirty

    ; Drop 1 Power Tier (never below Relic minimum floor!)
    lda #0
    sta tmp0                    ; min tier
    lda relics
    and #REL_TWIN_FLINT
    beq :+
    lda #1
    sta tmp0
:   lda p_tier
    cmp tmp0
    beq @dec_hp
    bcc @dec_hp
    dec p_tier
    lda #40
    sta p_heat

@dec_hp:
    lda p_hp
    beq @inv
    dec p_hp
@inv:
    rts

; -----------------------------------------------------------------------------
; update_pshots: move player bolts upward & test hits on Boss Rivets & Core!
; -----------------------------------------------------------------------------
update_pshots:
    ldy #0
@lp:
    sty loop_i
    lda ps_on,y
    beq @nxt

    ; Move upward (-5 px/f fast arcade laser feel!)
    lda ps_y,y
    sec
    sbc #5
    cmp #30
    bcc @kill
    sta ps_y,y

    ; Move horizontal spread
    lda ps_x,y
    clc
    adc ps_vx,y
    cmp #8
    bcc @kill
    cmp #244
    bcs @kill
    sta ps_x,y

    ; Test collision against Boss Rivets / Exposed Core!
    jsr pshot_check_boss
    bcc @nxt                    ; carry set = shot hit & consumed!
    lda state
    cmp #ST_PLAY
    beq @kill
    rts                         ; Boss defeated -> exit shot loop cleanly!
@kill:
    ldy loop_i
    lda #0
    sta ps_on,y
@nxt:
    ldy loop_i
    iny
    cpy #MAX_PSHOT
    bne @lp
    rts
