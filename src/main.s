; =============================================================================
; SHADOW FORGE (NES - NROM-256)
; Light & Shadow Colossus Boss-Rush Shmup
; =============================================================================
.include "defs.inc"
HEADER_MIRROR = 0               ; horizontal mirroring (2 vertical nametables for seamless scrolling!)

.include "core.s"
.include "gen/data.inc"
.include "gen/sound.inc"
.include "state.inc"
.include "game.s"
.include "player.s"
.include "boss.s"
.include "render.s"

.segment "CHARS"
    .incbin "gen/chr.bin"
