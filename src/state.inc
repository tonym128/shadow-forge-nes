; =============================================================================
; SHADOW FORGE - Constants, Zero-Page Variables, and BSS Arrays
; =============================================================================

; Game states
ST_TITLE   = 0
ST_INTRO   = 1
ST_PLAY    = 2
ST_RELIC   = 3
ST_PAUSE   = 4
ST_DEAD       = 5
ST_VICTORY    = 6
ST_STORY_OPEN = 7
ST_STORY_END  = 8

; Polarities
POL_LIGHT  = 0
POL_SHADOW = 1

; Relic bitmasks (permanently earned after defeating Bosses 0..4)
REL_TWIN_FLINT = $01            ; Boss 0: minimum tier = Tier 2 (Ember)
REL_ECHO_WISP  = $02            ; Boss 1: permanent orbiting Spark-Wisp
REL_MAGNET     = $04            ; Boss 2: wider bullet absorption radius
REL_PIERCING   = $08            ; Boss 3: bonus armor/core damage
REL_CROWN      = $10            ; Boss 4: start at Tier 3 + faster Nova charge

MAX_HP     = 5
MAX_PSHOT  = 10
MAX_EBUL   = 14
MAX_RIV    = 4
MAX_LIMB   = 2

ARENA_LEFT  = 12
ARENA_RIGHT = 232
ARENA_TOP   = 114
ARENA_BOT   = 204

.segment "ZEROPAGE"
state:        .res 1            ; ST_*
state_timer:  .res 1
boss_id:      .res 1            ; 0..5
cur_song:     .res 1

; Player state
px:           .res 1            ; center-ish X (12..232)
py:           .res 1            ; Y (114..204)
p_hp:         .res 1            ; 1..5
p_pol:        .res 1            ; 0=LIGHT, 1=SHADOW
p_tier:       .res 1            ; 0=Cinder, 1=Ember, 2=White-Hot, 3=Solar Forge
p_heat:       .res 1            ; 0..100 heat gauge -> drives tier up!
p_nova:       .res 1            ; 0..8 nova charge (8 = READY!)
p_invul:      .res 1            ; invulnerability frames
p_fire_cd:    .res 1            ; autofire cooldown
p_flip_fx:    .res 1            ; >0 brief ring flash on polarity flip / absorb
relics:       .res 1            ; permanent forged relics bitmask

; Stats & 6-digit decimal score (easy for CHGame leaderboards!)
score:        .res 6            ; score[0]=100k .. score[5]=1s (each 0..9)
stat_absorbs: .res 1            ; bullets absorbed (caps at 255)
stat_maxtier: .res 1            ; highest tier reached (0..3)
stat_hits:    .res 1            ; total damage hits taken
stat_boss_hit:.res 1            ; hits taken on current boss (for untouched bonus)

; Boss combat state
b_phase:      .res 1            ; 0 = Armor Rivets up, 1 = Core Exposed!
b_rivets_left:.res 1            ; remaining rivets
b_core_hp:    .res 1
b_core_max:   .res 1
b_core_x:     .res 1            ; pixel X of core (tx*8)
b_core_y:     .res 1            ; pixel Y of core (ty*8)
b_core_pol:   .res 1            ; current polarity of core (flips on Boss 4/5!)
b_timer:      .res 1            ; pattern timer
b_step:       .res 1            ; pattern sequence step
b_flash:      .res 1            ; boss hit flash timer
b_shake:      .res 1            ; screen shake frames!
nova_fx:      .res 1            ; >0 expanding Anvil Nova wave!
boom_timer:   .res 1
boom_x:       .res 1
boom_y:       .res 1

; HUD / Palette / Loop scratch
hud_dirty:    .res 1
cur_pal_tier: .res 1            ; tracks which arena BG palette is active
loop_i:       .res 1            ; safe loop index across JSRs!
loop_j:       .res 1
tmp_dx:       .res 1
tmp_dy:       .res 1

; Story scroller state (kept at end of ZP so CHGame RAM addresses never shift!)
st_line:      .res 1            ; current line index in story table
st_row:       .res 1            ; next off-screen nametable row (0..29) to feed
st_nt:        .res 1            ; off-screen nametable to write (0=$2000, 2=$2800)
st_sub:       .res 1            ; frame divider for 1px scroll
st_px:        .res 1            ; 0..7 pixels scrolled since last row write
st_tail:      .res 1            ; trailing blank rows after last story line
st_guard:     .res 1            ; brief input guard frames

.segment "BSS"
; Destructible Boss Rivets (up to 4)
rv_hp:        .res MAX_RIV
rv_tx:        .res MAX_RIV
rv_ty:        .res MAX_RIV
rv_x:         .res MAX_RIV
rv_y:         .res MAX_RIV
rv_pol:       .res MAX_RIV

; Articulated Boss Limbs (up to 2)
lm_on:        .res MAX_LIMB
lm_x:         .res MAX_LIMB
lm_y:         .res MAX_LIMB
lm_pol:       .res MAX_LIMB
lm_spr:       .res MAX_LIMB
lm_phase:     .res MAX_LIMB

; Player Shots (up to 10)
ps_on:        .res MAX_PSHOT
ps_x:         .res MAX_PSHOT
ps_y:         .res MAX_PSHOT
ps_vx:        .res MAX_PSHOT
ps_pol:       .res MAX_PSHOT
ps_dmg:       .res MAX_PSHOT
ps_big:       .res MAX_PSHOT

; Enemy Bullets (up to 14)
eb_on:        .res MAX_EBUL
eb_x:         .res MAX_EBUL
eb_y:         .res MAX_EBUL
eb_vx:        .res MAX_EBUL
eb_vy:        .res MAX_EBUL
eb_pol:       .res MAX_EBUL
eb_sub:       .res MAX_EBUL
