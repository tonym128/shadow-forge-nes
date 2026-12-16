#!/usr/bin/env python3
"""Asset generator for SHADOW FORGE (NES - NROM-256).

Builds:
  gen/chr.bin    8KB CHR-ROM (font, HUD, hazard warning stripes, curved &
                 beveled forged-iron colossus tiles, rivets, 4-tier player
                 sprites, polarity bullets, boss limbs, FX)
  gen/data.inc   Palettes, 6 geometrically distinct 192x80 boss arenas (RLE):
                 FLAT, LONG, TRIANGLE, ROUND, HEXAGON, SQUARE,
                 opening & ending story scroller scripts, title screen
  gen/sound.inc  4 dark-baroque / synth-metal chiptunes + 13 crisp SFX
"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tools.nesgfx import (
    Chr, Sound, EMPTY, rle, attr_bytes, asm_bytes, asm_table, write, pal32,
)

# =============================================================================
# 1. CHR-ROM ARTWORK
# =============================================================================
chr_rom = Chr(font_bg=True, font_spr=False, font_color=3, font_shadow=None)
chr_rom.put(0, 0x00, EMPTY)
chr_rom.put(1, 0x00, EMPTY)

# ---- HUD & UI BG tiles ($01-$1F) --------------------------------------------
UI_TILES = {
    0x01: [  # Solid bar full (Heat / Boss HP)
        "........",
        ".333333.",
        ".322223.",
        ".322223.",
        ".322223.",
        ".322223.",
        ".333333.",
        "........",
    ],
    0x02: [  # Empty bar pip
        "........",
        ".111111.",
        ".1....1.",
        ".1....1.",
        ".1....1.",
        ".1....1.",
        ".111111.",
        "........",
    ],
    0x03: [  # Forged-iron HUD divider
        "........",
        "........",
        "11111111",
        "22322232",
        "11111111",
        "........",
        "........",
        "........",
    ],
    0x04: [  # Heart full
        "........",
        ".22..22.",
        "23322332",
        "23333332",
        ".233332.",
        "..2332..",
        "...22...",
        "........",
    ],
    0x05: [  # Heart empty
        "........",
        ".11..11.",
        "1..11..1",
        "1......1",
        ".1....1.",
        "..1..1..",
        "...11...",
        "........",
    ],
    0x06: [  # Title block bevel
        "33333332",
        "32222221",
        "32222221",
        "32222221",
        "32222221",
        "32222221",
        "32222221",
        "21111111",
    ],
    0x07: [  # Light sun icon
        "...33...",
        "3..22..3",
        ".233332.",
        "32333323",
        "32333323",
        ".233332.",
        "3..22..3",
        "...33...",
    ],
    0x08: [  # Shadow crescent icon
        "..333...",
        ".3223...",
        "322.....",
        "322.....",
        "322.....",
        "322.....",
        ".3223...",
        "..333...",
    ],
    0x09: [  # Anvil floor subtle star/slag tile
        "........",
        "........",
        "..1.....",
        "........",
        "........",
        "......1.",
        "........",
        "........",
    ],
    0x0A: [  # Arena stone pillar left rim
        "12321...",
        "12221...",
        "12321...",
        "11111...",
        "12221...",
        "12321...",
        "12221...",
        "11111...",
    ],
    0x0B: [  # Arena stone pillar right rim
        "...12321",
        "...12221",
        "...12321",
        "...11111",
        "...12221",
        "...12321",
        "...12221",
        "...11111",
    ],
    0x0C: [  # WARNING diagonal hazard stripe!
        "3332....",
        "332....3",
        "32....33",
        "2....333",
        "....3332",
        "...3332.",
        "..3332..",
        ".3332...",
    ],
    0x0D: [  # WARNING triangle exclamation icon TL/single
        "...33...",
        "..3223..",
        "..3223..",
        ".323323.",
        ".323323.",
        "32222223",
        "32233223",
        "33333333",
    ],
}
for idx, rows in UI_TILES.items():
    chr_rom.put(0, idx, rows)

# ---- Forged-Iron & Curved/Geometric Colossus BG Tiles ($60+) ----------------
COL_TILES = {
    "#": [  # Solid dark iron hull plate
        "22222221",
        "21111111",
        "21111111",
        "21111111",
        "21111111",
        "21111111",
        "21111111",
        "11111111",
    ],
    "R": [  # Riveted steel armor plate
        "33333332",
        "32111121",
        "31311311",
        "31111111",
        "31111111",
        "31311311",
        "32111121",
        "21111111",
    ],
    "|": [  # Vertical iron rib
        "12322111",
        "12322111",
        "12322111",
        "12322111",
        "12322111",
        "12322111",
        "12322111",
        "12322111",
    ],
    "=": [  # Horizontal iron girder
        "33333333",
        "22222222",
        "11111111",
        "11211211",
        "11111111",
        "22222222",
        "11111111",
        "........",
    ],
    "/": [  # Sharp 45-deg slope TL -> BR (triangle/hexagon upper-left)
        "......32",
        ".....321",
        "....3211",
        "...32111",
        "..321111",
        ".3211111",
        "32111111",
        "21111111",
    ],
    "\\": [  # Sharp 45-deg slope TR -> BL (triangle/hexagon upper-right)
        "23......",
        "123.....",
        "1123....",
        "11123...",
        "111123..",
        "1111123.",
        "11111123",
        "11111112",
    ],
    "L": [  # Sharp 45-deg lower-left taper (hexagon/inverted triangle)
        "21111111",
        "32111111",
        ".3211111",
        "..321111",
        "...32111",
        "....3211",
        ".....321",
        "......32",
    ],
    "J": [  # Sharp 45-deg lower-right taper
        "11111112",
        "11111123",
        "1111123.",
        "111123..",
        "11123...",
        "1123....",
        "123.....",
        "23......",
    ],
    "(": [  # Curved round sphere arc - top-left
        "....3332",
        "..332211",
        ".3221111",
        ".3211111",
        "32111111",
        "32111111",
        "21111111",
        "21111111",
    ],
    ")": [  # Curved round sphere arc - top-right
        "2333....",
        "112233..",
        "1111223.",
        "1111123.",
        "11111123",
        "11111123",
        "11111112",
        "11111112",
    ],
    "{": [  # Curved round sphere arc - bottom-left
        "21111111",
        "21111111",
        "32111111",
        "32111111",
        ".3211111",
        ".3221111",
        "..332211",
        "....3332",
    ],
    "}": [  # Curved round sphere arc - bottom-right
        "11111112",
        "11111112",
        "11111123",
        "11111123",
        "1111123.",
        "1111223.",
        "112233..",
        "2333....",
    ],
    "[": [  # Crisp 90-deg square wall left edge
        "33211111",
        "32111111",
        "32111111",
        "32111111",
        "32111111",
        "32111111",
        "32111111",
        "33211111",
    ],
    "]": [  # Crisp 90-deg square wall right edge
        "11111233",
        "11111123",
        "11111123",
        "11111123",
        "11111123",
        "11111123",
        "11111123",
        "11111233",
    ],
    "-": [  # Crisp 90-deg flat top/bottom armor bar
        "33333333",
        "32222223",
        "21111112",
        "21111112",
        "21111112",
        "21111112",
        "32222223",
        "33333333",
    ],
    "^": [  # Sharp spire / triangle apex
        "...33...",
        "...32...",
        "..3221..",
        "..3211..",
        ".322111.",
        ".321111.",
        "32211111",
        "21111111",
    ],
    "v": [  # Hanging blade / fang
        "21111111",
        "32211111",
        ".321111.",
        ".322111.",
        "..3211..",
        "..3221..",
        "...32...",
        "...33...",
    ],
    "F": [  # Glowing furnace grate
        "11111111",
        "13333331",
        "12222221",
        "11111111",
        "13333331",
        "12222221",
        "11111111",
        "12222221",
    ],
    "X": [  # Dark iron lattice
        "21....12",
        "121..121",
        ".121121.",
        "..1221..",
        "..1221..",
        ".121121.",
        "121..121",
        "21....12",
    ],
    "E": [  # Menacing glowing eye slit
        "11111111",
        "11222211",
        "12333321",
        "13333331",
        "12333321",
        "11222211",
        "11111111",
        "11111111",
    ],
    "o": [  # Mechanical ring / orb stud
        "..3333..",
        ".322223.",
        "32111123",
        "321..123",
        "321..123",
        "32111123",
        ".322223.",
        "..3333..",
    ],
}

COL_TILE_ID = {}
for ch, rows in COL_TILES.items():
    COL_TILE_ID[ch] = chr_rom.add(0, f"COL_{ord(ch):02X}", [rows])

# ---- 16x16 Interactive Boss BG Blocks ---------------------------------------
BG_RIVET_LIGHT = chr_rom.add16(0, "BG_RIVET_LIGHT", [
    "....22222222....",
    "..223333333322..",
    ".23333333333332.",
    ".23322333322332.",
    "2332112332112332",
    "2332113333112332",
    "2333233333323332",
    "2333333223333332",
    "2333333223333332",
    "2333233333323332",
    "2332113333112332",
    "2332112332112332",
    ".23322333322332.",
    ".23333333333332.",
    "..223333333322..",
    "....22222222....",
])

BG_RIVET_SHADOW = chr_rom.add16(0, "BG_RIVET_SHADOW", [
    "....33333333....",
    "..332222222233..",
    ".32211111111223.",
    ".32111333311123.",
    "3211132222311123",
    "3211321111231123",
    "3213211331123123",
    "3213213333123123",
    "3213213333123123",
    "3213211331123123",
    "3211321111231123",
    "3211132222311123",
    ".32111333311123.",
    ".32211111111223.",
    "..332222222233..",
    "....33333333....",
])

BG_RIVET_BROKEN = chr_rom.add16(0, "BG_RIVET_BROKEN", [
    "....11....11....",
    "..11.21..12.11..",
    ".1...121121...1.",
    ".1..12333321..1.",
    "1..1231111321..1",
    "..1231....1321..",
    ".1231..22..1321.",
    "1231..2332..1321",
    "1231..2332..1321",
    ".1231..22..1321.",
    "..1231....1321..",
    "1..1231111321..1",
    ".1..12333321..1.",
    ".1...121121...1.",
    "..11.21..12.11..",
    "....11....11....",
])

BG_CORE_SEALED = chr_rom.add16(0, "BG_CORE_SEALED", [
    "3333333333333332",
    "3222222222222211",
    "3211111221111111",
    "3212221221222111",
    "3212111221112111",
    "3212111221112111",
    "3211111331111111",
    "3222223333222211",
    "3222223333222211",
    "3211111331111111",
    "3212111221112111",
    "3212111221112111",
    "3212221221222111",
    "3211111221111111",
    "3222222222222211",
    "2111111111111111",
])

BG_CORE_OPEN = chr_rom.add16(0, "BG_CORE_OPEN", [
    "1112223333222111",
    "1122333333332211",
    "1223322332233221",
    "2233223333223322",
    "2332233333322332",
    "2332333333332332",
    "3323333223333233",
    "3333332332333333",
    "3333332332333333",
    "3323333223333233",
    "2332333333332332",
    "2332233333322332",
    "2233223333223322",
    "1223322332233221",
    "1122333333332211",
    "1112223333222111",
])

# ---- SPRITES (Pattern Table 1: $1000-$1FFF) ---------------------------------
chr_rom.next[1] = 0x04

def spr16(name, rows16):
    return chr_rom.add16(1, name, rows16)

def spr8(name, rows8):
    return chr_rom.add(1, name, [rows8])

SPR_P_T1_A = spr8("P_T1_A", [
    "...33...",
    "..3223..",
    ".323323.",
    "32333323",
    "32333323",
    ".323323.",
    "..3223..",
    "...33...",
])
SPR_P_T1_B = spr8("P_T1_B", [
    "...22...",
    "..2332..",
    ".233332.",
    "23322332",
    "23322332",
    ".233332.",
    "..2332..",
    "...22...",
])
SPR_P_T2 = spr16("P_T2", [
    "......3333......",
    ".....322223.....",
    "....32233223....",
    "....32133123....",
    "....32133123....",
    ".....322223.....",
    "...3322332233...",
    "..322233332223..",
    "..321233332123..",
    "...3122332213...",
    "....12222221....",
    "...1221221221...",
    "...121.22.121...",
    "....1..22..1....",
    ".......33.......",
    "................",
])
SPR_P_T3 = spr16("P_T3", [
    ".....333333.....",
    "....33222233....",
    "...3223333223...",
    "...3213333123...",
    "..332133331233..",
    ".32232233223223.",
    "3223323333233223",
    "3233223333223323",
    ".32222333322223.",
    "..321223322123..",
    "..312223322213..",
    "..122122221221..",
    ".1221.2332.1221.",
    ".121..2332..121.",
    "......3333......",
    ".......33.......",
])
SPR_P_T4 = spr16("P_T4", [
    "....33333333....",
    "...3332222333...",
    "..332233332233..",
    "..322333333223..",
    ".33233333333233.",
    "3323323333233233",
    "3233233333323323",
    "3233333333333323",
    "3233333333333323",
    ".32332333323323.",
    ".33222333322233.",
    "..322233332223..",
    "..322333333223..",
    "...3333333333...",
    ".....333333.....",
    "......3333......",
])
SPR_WING_L = spr8("WING_L", [
    "......33",
    "....3323",
    "..33223.",
    ".32233..",
    "3223....",
    ".323....",
    "..33....",
    "...3....",
])
SPR_WING_R = spr8("WING_R", [
    "33......",
    "3233....",
    ".32233..",
    "..33223.",
    "....3223",
    "....323.",
    "....33..",
    "....3...",
])
SPR_WISP = spr8("WISP", [
    "...33...",
    "..3223..",
    ".323323.",
    "323..323",
    "323..323",
    ".323323.",
    "..3223..",
    "...33...",
])
SPR_SHOT_SM = spr8("SHOT_SM", [
    "...33...",
    "...33...",
    "..3223..",
    "..3223..",
    "..3223..",
    "...22...",
    "...11...",
    "........",
])
SPR_SHOT_LG = spr8("SHOT_LG", [
    "..3333..",
    ".332233.",
    ".323323.",
    ".323323.",
    ".323323.",
    ".332233.",
    "..3223..",
    "...22...",
])
SPR_SUNLANCE = spr8("SUNLANCE", [
    ".333333.",
    "33233233",
    "32333323",
    "32333323",
    "32333323",
    "32333323",
    "33233233",
    ".333333.",
])
SPR_EBUL_LIGHT = spr8("EBUL_LIGHT", [
    "..2332..",
    ".233332.",
    "23333332",
    "33322333",
    "33322333",
    "23333332",
    ".233332.",
    "..2332..",
])
SPR_EBUL_SHADOW = spr8("EBUL_SHADOW", [
    "...33...",
    "..3223..",
    ".321123.",
    "321..123",
    "321..123",
    ".321123.",
    "..3223..",
    "...33...",
])
SPR_PINCER = spr16("PINCER", [
    "....22222222....",
    "...2111111112...",
    "..211222222112..",
    ".21122....22112.",
    "21122......22112",
    "2112........2112",
    "2112........2112",
    "2112........2112",
    "2112........2112",
    "2113........3112",
    ".2133......3312.",
    "..2333....3332..",
    "...233....332...",
    "....23....32....",
    ".....2....2.....",
    "................",
])
SPR_CLAPPER = spr16("CLAPPER", [
    "......2222......",
    "......2112......",
    "......2112......",
    ".....211112.....",
    "....21122112....",
    "...2112332112...",
    "..211233332112..",
    "..211233332112..",
    "..211233332112..",
    "..211233332112..",
    "...2112332112...",
    "....21122112....",
    ".....211112.....",
    "......2222......",
    "................",
    "................",
])
SPR_FIST = spr16("FIST", [
    "..222222222222..",
    ".21111111111112.",
    "2112211221122112",
    "2112211221122112",
    "2111111111111112",
    "2113333333333112",
    "2113222222223112",
    "2113333333333112",
    "2111111111111112",
    "2112211221122112",
    "2112211221122112",
    "2112211221122112",
    ".21221122112212.",
    "..222..22..222..",
    "................",
    "................",
])
SPR_TENTACLE = spr16("TENTACLE", [
    ".....222222.....",
    "....21111112....",
    "...2113333112...",
    "...2111111112...",
    "....21122112....",
    ".....211112.....",
    "....21133112....",
    "...2111111112...",
    "...2112222112...",
    "....21111112....",
    ".....213312.....",
    "......2112......",
    ".....211112.....",
    "......2222......",
    ".......22.......",
    "................",
])
SPR_PENDULUM = spr16("PENDULUM", [
    ".....333333.....",
    "...3322222233...",
    "..322111111223..",
    ".32113333331123.",
    ".32132222223123.",
    "3213211331123123",
    "3213213333123123",
    "3213213333123123",
    "3213213333123123",
    "3213211331123123",
    ".32132222223123.",
    ".32113333331123.",
    "..322111111223..",
    "...3322222233...",
    ".....333333.....",
    "................",
])
SPR_ABSORB = spr8("ABSORB", [
    "..3333..",
    ".32..23.",
    "32....23",
    "3......3",
    "3......3",
    "32....23",
    ".32..23.",
    "..3333..",
])
SPR_BOOM0 = spr8("BOOM0", [
    ".3.22.3.",
    "32333323",
    ".333333.",
    "23333332",
    "23333332",
    ".333333.",
    "32333323",
    ".3.22.3.",
])
SPR_BOOM1 = spr8("BOOM1", [
    "3......3",
    ".2....2.",
    "..3..3..",
    "...22...",
    "...22...",
    "..3..3..",
    ".2....2.",
    "3......3",
])

print(f"CHR usage: BG {chr_rom.used(0)}/256, SPR {chr_rom.used(1)}/256")
assert chr_rom.used(0) <= 256 and chr_rom.used(1) <= 256
write("gen/chr.bin", chr_rom.bytes())

# =============================================================================
# 2. PALETTES (including flashing WARNING alert palette!)
# =============================================================================
SPR_PAL = [
    [0x0F, 0x17, 0x27, 0x30],  # 0: LIGHT polarity (amber, gold, pure white)
    [0x0F, 0x03, 0x13, 0x2C],  # 1: SHADOW polarity (violet, purple, cyan)
    [0x0F, 0x00, 0x10, 0x16],  # 2: Boss iron limbs (dark grey, steel, crimson)
    [0x0F, 0x16, 0x28, 0x30],  # 3: Anvil Nova / Explosions / Solar flare
]

PALETTES = {
    "pal_tier0": pal32([
        [0x0F, 0x00, 0x10, 0x30],
        [0x0F, 0x17, 0x27, 0x30],
        [0x0F, 0x03, 0x13, 0x2C],
        [0x0F, 0x06, 0x16, 0x28],
    ], SPR_PAL),
    "pal_tier1": pal32([
        [0x0F, 0x02, 0x12, 0x30],
        [0x0F, 0x17, 0x27, 0x30],
        [0x0F, 0x03, 0x13, 0x2C],
        [0x0F, 0x06, 0x16, 0x28],
    ], SPR_PAL),
    "pal_tier2": pal32([
        [0x0F, 0x07, 0x27, 0x37],
        [0x0F, 0x17, 0x28, 0x30],
        [0x0F, 0x03, 0x13, 0x3C],
        [0x0F, 0x16, 0x27, 0x30],
    ], SPR_PAL),
    "pal_void": pal32([
        [0x0F, 0x0F, 0x00, 0x10],
        [0x0F, 0x17, 0x27, 0x30],
        [0x0F, 0x03, 0x13, 0x2C],
        [0x0F, 0x06, 0x16, 0x28],
    ], SPR_PAL),
    "pal_title": pal32([
        [0x0F, 0x17, 0x27, 0x30],  # 0: Gold Forge
        [0x0F, 0x03, 0x13, 0x2C],  # 1: Violet Shadow
        [0x0F, 0x00, 0x10, 0x30],  # 2: White UI text
        [0x0F, 0x06, 0x16, 0x28],  # 3: Crimson/Gold alert
    ], SPR_PAL),
    # WARNING screen flashing palettes (red/gold hazard vs bright alert!)
    "pal_warn0": pal32([
        [0x0F, 0x06, 0x16, 0x28],  # 0: Crimson/gold hazard stripes & WARNING!
        [0x0F, 0x17, 0x27, 0x30],  # 1: Bright gold boss name
        [0x0F, 0x00, 0x10, 0x30],  # 2: Crisp white intel
        [0x0F, 0x03, 0x13, 0x2C],  # 3: Shadow accent
    ], SPR_PAL),
    "pal_warn1": pal32([
        [0x0F, 0x16, 0x27, 0x30],  # 0: Flashing white-hot hazard!
        [0x0F, 0x17, 0x27, 0x30],
        [0x0F, 0x00, 0x10, 0x30],
        [0x0F, 0x03, 0x13, 0x2C],
    ], SPR_PAL),
}

# =============================================================================
# 3. SIX GEOMETRICALLY DISTINCT 24x10 (192x80px) SHADOW COLOSSI!
#    1. FLAT      - Iron Beetle       (ultra-wide razor-flat 24x4 wing slab!)
#    2. LONG      - Bell Tower Golem  (tall narrow 8x10 gothic spire!)
#    3. TRIANGLE  - Prism Hand        (massive sharp 20x10 pyramid!)
#    4. ROUND     - Furnace Kraken    (curved 14x10 iron orb/sphere!)
#    5. HEXAGON   - Eclipse Pendulum  (crisp 18x10 6-sided monolith!)
#    6. SQUARE    - The Void Foundry  (brutalist 14x10 90-deg iron cube!)
# =============================================================================
# Canvas is 24 cols (screen cols 4..27) x 10 rows (screen rows 4..13).
# Rivet coords (tx, ty) are in SCREEN tiles (even aligned for pure 2x2 attrs!).

BOSSES = [
    {
        "name": "IRON BEETLE",
        "shape": "CLASS: FLAT CARAPACE",
        "relic": "TWIN FLINT BASE",
        "core_hp": 42,
        "rivet_hp": 14,
        "rivets": [
            (6, 6, 1),    # Far-left wing Shadow
            (15, 6, 0),   # Center crown Light (will align to 14 -> let's use even!)
            (24, 6, 1),   # Far-right wing Shadow
        ],
        "core": (15, 8),
        "art": [
            "........................",
            "........................",
            "/======================\\",
            "[#..####RR#EE#RR####..#]",
            "[#..####FF#..#FF####..#]",
            "L===vv====#..#====vv===J",
            "....v.....====.....v....",
            "........................",
            "........................",
            "........................",
        ],
    },
    {
        "name": "BELL TOWER GOLEM",
        "shape": "CLASS: LONG SPIRE",
        "relic": "ECHO SPARK WISP",
        "core_hp": 50,
        "rivet_hp": 16,
        "rivets": [
            (14, 4, 0),   # Top spire Light (aligned even!)
            (14, 8, 1),   # Mid shaft Shadow
            (14, 12, 0),  # Lower belfry Light
        ],
        "core": (15, 10),
        "art": [
            "..........^##^..........",
            "........./#..#\\.........",
            ".........[#RR#].........",
            ".........[#EE#].........",
            ".........[#..#].........",
            ".........[#..#].........",
            ".........[#..#].........",
            ".........[#..#].........",
            "......../[#..#]\\........",
            "........==X..X==........",
        ],
    },
    {
        "name": "THE HOLLOW HAND",
        "shape": "CLASS: TRIANGLE PRISM",
        "relic": "WIDE MAGNET RING",
        "core_hp": 58,
        "rivet_hp": 18,
        "rivets": [
            (14, 6, 0),   # Apex Light
            (8, 10, 1),   # Left base vertex Shadow
            (22, 10, 1),  # Right base vertex Shadow
        ],
        "core": (15, 10),
        "art": [
            "...........^^...........",
            "........../##\\..........",
            "........./#..#\\.........",
            "......../##..##\\........",
            "......./#R#EE#R#\\.......",
            "......|#R##FF##R#|......",
            "...../###..##..###\\.....",
            "..../####..##..####\\....",
            ".../#RRRR##..##RRRR#\\...",
            "..======================.",
        ][:10],
    },
    {
        "name": "FURNACE KRAKEN",
        "shape": "CLASS: ROUND SPHERE",
        "relic": "PIERCING SLAG",
        "core_hp": 66,
        "rivet_hp": 18,
        "rivets": [
            (10, 6, 0),   # Upper-left orb Light
            (20, 6, 1),   # Upper-right orb Shadow
            (10, 10, 1),  # Lower-left orb Shadow
            (20, 10, 0),  # Lower-right orb Light
        ],
        "core": (15, 8),
        "art": [
            "........(------)........",
            "......((#RRRRRR#))......",
            ".....(#..#F##F#..#).....",
            "....(#...#E##E#...#)....",
            "....[#RRR##..##RRR#]....",
            "....[#FFF##..##FFF#]....",
            ".....{#..######..#}.....",
            ".....{#..#X##X#..#}.....",
            "......{{#RRRRRR#}}......",
            "........{------}........",
        ],
    },
    {
        "name": "ECLIPSE PENDULUM",
        "shape": "CLASS: HEXAGON ENGINE",
        "relic": "TWIN WISP CROWN",
        "core_hp": 74,
        "rivet_hp": 20,
        "rivets": [
            (14, 4, 1),   # Top hex edge Shadow
            (8, 8, 0),    # Left hex flank Light
            (22, 8, 0),   # Right hex flank Light
            (14, 12, 1),  # Bottom hex edge Shadow
        ],
        "core": (15, 8),
        "art": [
            "......----------........",
            "...../###..##..#\\.......",
            "..../#o#R######R#\\......",
            ".../#R##R#E##E#R##\\.....",
            "...[#..####..####..#]...",
            "...[#..####..####..#]...",
            "...\\#R##R#F##F#R##/.....",
            "....\\#o#R######R#/......",
            ".....\\###..##..#/.......",
            "......----------........",
        ],
    },
    {
        "name": "THE VOID FOUNDRY",
        "shape": "CLASS: SQUARE MONOLITH",
        "relic": "SOLAR SOVEREIGN",
        "core_hp": 96,
        "rivet_hp": 22,
        "rivets": [
            (10, 6, 1),   # Top-left corner Shadow
            (20, 6, 0),   # Top-right corner Light
            (10, 10, 0),  # Bottom-left corner Light
            (20, 10, 1),  # Bottom-right corner Shadow
        ],
        "core": (15, 8),
        "art": [
            ".....--------------.....",
            ".....[#RRRRRRRRRR#].....",
            ".....[#..#FFFF#..#].....",
            ".....[#..#E##E#..#].....",
            ".....[#RR##..##RR#].....",
            ".....[#RR##..##RR#].....",
            ".....[#..#XXXX#..#].....",
            ".....[#..#FFFF#..#].....",
            ".....[#RRRRRRRRRR#].....",
            ".....--------------.....",
        ],
    },
]

# Fix exact 24-char symmetry on Boss 2 (Triangle) & Boss 4 (Hexagon)!
BOSSES[0]["rivets"] = [(6, 6, 1), (14, 4, 0), (24, 6, 1)]
BOSSES[0]["art"] = [
    "........................",
    "........../--\\..........",
    "/========/#..#\\========\\",
    "[#..####RR#EE#RR####..#]",
    "[#..####FF#..#FF####..#]",
    "L===vv====#..#====vv===J",
    "....v.....====.....v....",
    "........................",
    "........................",
    "........................",
]
BOSSES[2]["art"] = [
    "...........^^...........",
    "........../##\\..........",
    "........./#..#\\.........",
    "......../##..##\\........",
    "......./#R#EE#R#\\.......",
    "......|#R##FF##R#|......",
    "...../###..##..###\\.....",
    "..../####..##..####\\....",
    ".../#RRRR##..##RRRR#\\...",
    "..======================",
]
BOSSES[4]["art"] = [
    ".......----------.......",
    "....../##o#..#o##\\......",
    "...../#R###..###R#\\.....",
    "..../#R##R#EE#R##R#\\....",
    "...[#..####..####..#]...",
    "...[#..####..####..#]...",
    "....\\#R##R#FF#R##R#/....",
    ".....\\#R###..###R#/.....",
    "......\\##o#..#o##/......",
    ".......----------.......",
]

for bi, b in enumerate(BOSSES):
    assert len(b["art"]) == 10, f"boss {bi} rows"
    for ri, row in enumerate(b["art"]):
        assert len(row) == 24, f"boss {bi} row {ri} len={len(row)}: {row}"
    # Ensure all rivet screen coords are even-aligned for crisp 2x2 attribute blocks!
    for rx, ry, pol in b["rivets"]:
        assert (rx % 2 == 0) and (ry % 2 == 0), f"boss {bi} rivet ({rx},{ry}) not even-aligned"

def build_boss_arena_nt(boss):
    nt = [0x20] * 960
    pal = [[0] * 16 for _ in range(15)]

    def put_text(row, col, s):
        for i, ch in enumerate(s):
            if 0 <= col + i < 32:
                nt[row * 32 + col + i] = ord(ch)

    # Top HUD (rows 0..3)
    put_text(1, 1, "HP:      POL:     T:1  B: /6")
    put_text(2, 1, "HT:      SC:000000  NOVA:---")
    for x in range(32):
        nt[3 * 32 + x] = 0x03

    # Arena border pillars & subtle anvil floor
    for y in range(4, 28):
        nt[y * 32 + 0] = 0x0A
        nt[y * 32 + 31] = 0x0B
        if y >= 14:
            for x in range(1, 31):
                if ((x + y) & 3) == 0:
                    nt[y * 32 + x] = 0x09

    # Stamp 24x10 geometric Colossus silhouette at cols 4..27, rows 4..13!
    for ry, line in enumerate(boss["art"]):
        for rx, ch in enumerate(line):
            tx = 4 + rx
            ty = 4 + ry
            if ch in COL_TILE_ID:
                nt[ty * 32 + tx] = COL_TILE_ID[ch]
                if ch in ("E", "F"):
                    pal[ty // 2][tx // 2] = 3

    # Stamp Sealed Furnace Core (2x2 at screen tile cx, cy)
    gx, gy = boss["core"]
    nt[gy * 32 + gx] = BG_CORE_SEALED
    nt[gy * 32 + gx + 1] = BG_CORE_SEALED + 1
    nt[(gy + 1) * 32 + gx] = BG_CORE_SEALED + 2
    nt[(gy + 1) * 32 + gx + 1] = BG_CORE_SEALED + 3

    # Stamp Destructible Rivets (even screen tile coords tx, ty)
    for tx, ty, pol in boss["rivets"]:
        base = BG_RIVET_LIGHT if pol == 0 else BG_RIVET_SHADOW
        nt[ty * 32 + tx] = base
        nt[ty * 32 + tx + 1] = base + 1
        nt[(ty + 1) * 32 + tx] = base + 2
        nt[(ty + 1) * 32 + tx + 1] = base + 3
        pal[ty // 2][tx // 2] = 1 if pol == 0 else 2

    # Bottom Boss Bar (row 28)
    put_text(28, 1, boss["name"].ljust(16)[:16])
    put_text(28, 18, "HP:")
    for i in range(10):
        nt[28 * 32 + 21 + i] = 0x01
    for ax in range(9, 16):
        pal[14][ax] = 3

    return rle(bytes(nt) + attr_bytes(pal))

BOSS_NTS = [build_boss_arena_nt(b) for b in BOSSES]

# =============================================================================
# 4. TITLE SCREEN NAMETABLE (RLE)
# =============================================================================
def build_title_nt():
    nt = [0x20] * 960
    pal = [[2] * 16 for _ in range(15)]

    def put_text(row, col, s, p=2):
        for i, ch in enumerate(s):
            if 0 <= col + i < 32:
                nt[row * 32 + col + i] = ord(ch)
                pal[row // 2][(col + i) // 2] = p

    SHADOW_B = [
        " ### # #  #  ###  ### #   #",
        " #   # # # # #  # # # #   #",
        " ### ### ### #  # # # # # #",
        "   # # # # # #  # # # ## ##",
        " ### # # # # ###  ### #   #",
    ]
    FORGE_B = [
        "  ###  ### ###   ### ###",
        "  #    # # #  # #    #  ",
        "  ###  # # ###  # ## ###",
        "  #    # # #  # #  # #  ",
        "  #    ### #  #  ### ###",
    ]
    for ry, line in enumerate(SHADOW_B):
        for rx, ch in enumerate(line):
            if ch == "#":
                nt[(3 + ry) * 32 + 2 + rx] = 0x06
                pal[(3 + ry) // 2][(2 + rx) // 2] = 1
    for ry, line in enumerate(FORGE_B):
        for rx, ch in enumerate(line):
            if ch == "#":
                nt[(9 + ry) * 32 + 3 + rx] = 0x06
                pal[(9 + ry) // 2][(3 + rx) // 2] = 0

    put_text(16, 4, "LIGHT / SHADOW BOSS SHMUP", p=0)
    put_text(18, 5, "6 COLOSSI * 4 POWER TIERS", p=1)
    put_text(21, 8, "- PRESS START -", p=3)
    put_text(24, 3, "A:FIRE   B:FLIP LIGHT/SHDW", p=2)
    put_text(25, 3, "ABSORB MATCHING BULLETS!", p=0)
    put_text(26, 3, "SEL:ANVIL NOVA  STA:PAUSE", p=2)
    put_text(28, 4, "GROW FROM SPARK TO TITAN", p=1)

    return rle(bytes(nt) + attr_bytes(pal))

TITLE_NT_RLE = build_title_nt()

# =============================================================================
# 5. OPENING & ENDING STORY SCROLLER SCRIPTS (28 chars per line)
# =============================================================================
STORY_OPEN = [
    "LONG AGO, THE GREAT FORGE",
    "LIT THE SKY WITH GOLDEN",
    "STARLIGHT AND WARMTH.",
    "",
    "THEN CAME THE SIX COLOSSI",
    "OF BLACKENED IRON--",
    "SHAPED AS FLAT, LONG,",
    "TRIANGLE, ROUND, HEXAGON,",
    "AND MONOLITH SQUARE.",
    "",
    "THEY SWALLOWED THE SUN",
    "AND DROWNED THE WORLD",
    "IN ETERNAL SHADOW.",
    "",
    "YET ON THE COLD ANVIL,",
    "ONE TINY SPARK REMAINS.",
    "",
    "FLIP LIGHT AND SHADOW.",
    "ABSORB THEIR FURY.",
    "GROW FROM SPARK TO TITAN!",
    "",
    "    PRESS A TO BEGIN",
]

STORY_END = [
    "THE VOID FOUNDRY CRACKS...",
    "ITS SHADOW MANTLE TURNS",
    "TO FALLING STARLIGHT.",
    "",
    "ONE BY ONE, ALL SIX",
    "COLOSSI OF DARK IRON",
    "HAVE BEEN SHATTERED.",
    "",
    "FROM A TINY 8-PIXEL SPARK",
    "BENEATH TOWERING GIANTS,",
    "YOU GREW INTO A RADIANT",
    "SOLAR SOVEREIGN.",
    "",
    "THE GREAT ANVIL BLAZES",
    "WARM AND BRIGHT ONCE MORE.",
    "",
    "LIGHT AND SHADOW NOW REST",
    "IN PERFECT BALANCE.",
    "",
    "   THANK YOU FOR PLAYING!",
]

# =============================================================================
# 6. CHIPTUNE SOUNDTRACK & SFX (gen/sound.inc)
# =============================================================================
snd = Sound()

snd.song(
    "title",
    melody=(
        "D4:2 R:1 A4:1 G4:2 F4:2 | E4:2 F4:2 G4:4 | A4:2 C5:2 Bb4:2 A4:2 | G4:4 F4:4 | "
        "D4:2 A4:2 D5:2 C5:2 | Bb4:2 A4:2 G4:2 F4:2 | E4:2 G4:2 F4:2 E4:2 | D4:6 R:2"
    ),
    bass=(
        "D2:2 D2:2 A2:2 D2:2 | C2:2 C2:2 G2:2 C2:2 | Bb2:2 Bb2:2 F2:2 Bb2:2 | A2:2 A2:2 E2:2 A2:2 | "
        "D2:2 D2:2 A2:2 F2:2 | G2:2 G2:2 D2:2 G2:2 | A2:2 A2:2 E2:2 A2:2 | D2:4 A2:4"
    ),
    unit=7, pulse=0x88, tri=0xFF, loop=True,
)
snd.song(
    "boss",
    melody=(
        "D5:1 F5:1 A5:2 G5:1 F5:1 E5:2 | D5:1 C5:1 D5:1 E5:1 F5:2 A4:2 | "
        "Bb4:1 D5:1 F5:2 E5:1 D5:1 C5:2 | A4:2 C#5:2 E5:4 | "
        "D5:1 A5:1 G5:1 F5:1 E5:1 G5:1 F5:1 E5:1 | D5:1 F5:1 E5:1 D5:1 C#5:2 A4:2 | "
        "Bb4:2 G4:2 A4:2 C#5:2 | D5:4 R:4"
    ),
    bass=(
        "D2:1 D3:1 D2:1 D3:1 D2:1 D3:1 C2:1 C3:1 | Bb2:1 Bb3:1 Bb2:1 Bb3:1 A2:1 A3:1 A2:1 A3:1 | "
        "G2:1 G3:1 G2:1 G3:1 C2:1 C3:1 C2:1 C3:1 | A2:1 A3:1 A2:1 A3:1 A2:2 A3:2 | "
        "D2:1 D3:1 F2:1 F3:1 G2:1 G3:1 A2:1 A3:1 | Bb2:1 Bb3:1 A2:1 A3:1 G2:1 G3:1 F2:1 F3:1 | "
        "G2:2 Bb2:2 A2:2 E2:2 | D2:2 A2:2 D2:4"
    ),
    unit=5, pulse=0x89, tri=0xFF, loop=True,
)
snd.song(
    "final",
    melody=(
        "E5:1 G5:1 B5:1 E6:1 D6:1 B5:1 A5:1 G5:1 | F#5:1 A5:1 B5:1 D6:1 C6:1 B5:1 A5:1 F#5:1 | "
        "G5:1 B5:1 E6:2 D6:1 C6:1 B5:2 | A5:1 G5:1 F#5:1 E5:1 D#5:2 B4:2"
    ),
    bass=(
        "E2:1 E3:1 E2:1 E3:1 G2:1 G3:1 A2:1 A3:1 | B2:1 B3:1 B2:1 B3:1 A2:1 A3:1 G2:1 G3:1 | "
        "C2:1 C3:1 C2:1 C3:1 D2:1 D3:1 D2:1 D3:1 | B2:1 B3:1 D#3:1 B2:1 F#2:2 B2:2"
    ),
    unit=4, pulse=0x8A, tri=0xFF, loop=True,
)
snd.song(
    "victory",
    melody=(
        "D5:2 F#5:2 A5:2 D6:4 | C#6:2 B5:2 A5:4 | G5:2 B5:2 A5:2 F#5:2 | E5:4 A5:4 | "
        "D5:2 F#5:2 A5:2 D6:4 | E6:2 D6:2 C#6:2 B5:2 | A5:2 C#6:2 D6:6 | R:4"
    ),
    bass=(
        "D3:2 A3:2 F#3:2 D3:2 | A2:2 E3:2 C#3:2 A2:2 | G2:2 D3:2 F#2:2 D3:2 | A2:2 C#3:2 E3:2 A3:2 | "
        "D3:2 A3:2 F#3:2 D3:2 | G2:2 B2:2 A2:2 G2:2 | F#2:2 A2:2 D3:4 | D3:4"
    ),
    unit=7, pulse=0x89, tri=0xFF, loop=True,
)

# 13 Crisp SFX (added SFX_WARN classic arcade boss warning klaxon!)
snd.sweep("shot_l", 4, 120, 260, vol0=9, vol1=2, duty=2)
snd.sweep("shot_s", 4, 240, 420, vol0=9, vol1=2, duty=1)
snd.notes_sfx("flip_l", ["A5", "E6"], frames=2, vol=11, duty=2)
snd.notes_sfx("flip_s", ["E5", "A4"], frames=2, vol=11, duty=1)
snd.notes_sfx("absorb", ["D6", "A6"], frames=2, vol=12, duty=2)
snd.noise_sfx("rivet_hit", [(2, 10, 7, 1), (2, 5, 9, 0)])
snd.noise_sfx("rivet_brk", [(3, 15, 10, 0), (4, 12, 13, 0), (5, 7, 15, 0)])
snd.notes_sfx("tier_up", ["D5", "F#5", "A5", "D6"], frames=3, vol=13, duty=2, decay=False)
snd.noise_sfx("nova", [(4, 15, 6, 1), (6, 14, 11, 0), (8, 10, 14, 0), (6, 5, 15, 0)])
snd.noise_sfx("hurt", [(3, 14, 12, 0), (5, 10, 14, 0), (4, 4, 15, 0)])
snd.noise_sfx("boss_boom", [(6, 15, 13, 0), (8, 13, 14, 0), (10, 9, 15, 0), (8, 4, 15, 0)])
snd.notes_sfx("relic", ["A4", "D5", "F#5", "A5", "D6"], frames=4, vol=13, duty=2, decay=False)
snd.sweep("warn", 20, 180, 420, vol0=14, vol1=6, duty=2)  # 12: WARNING klaxon siren!

write("gen/sound.inc", snd.emit())

# =============================================================================
# 7. WRITE gen/data.inc
# =============================================================================
out = ["; generated by make_assets.py - do not edit\n"]
out.append(f"NUM_BOSSES = {len(BOSSES)}\n")
out.append(f"STORY_OPEN_LEN = {len(STORY_OPEN)}\n")
out.append(f"STORY_END_LEN  = {len(STORY_END)}\n")
out.append(f"BG_RIVET_LIGHT  = ${BG_RIVET_LIGHT:02X}\n")
out.append(f"BG_RIVET_SHADOW = ${BG_RIVET_SHADOW:02X}\n")
out.append(f"BG_RIVET_BROKEN = ${BG_RIVET_BROKEN:02X}\n")
out.append(f"BG_CORE_SEALED  = ${BG_CORE_SEALED:02X}\n")
out.append(f"BG_CORE_OPEN    = ${BG_CORE_OPEN:02X}\n")

for (tbl, name), idx in chr_rom.names.items():
    if tbl == 1:
        out.append(f"SPR_{name} = ${idx:02X}\n")

out.append('\n.segment "RODATA"\n')
for pname, pdata in PALETTES.items():
    out.append(asm_bytes(pname, pdata))

out.append(asm_bytes("title_nt", TITLE_NT_RLE))

out.append("boss_nt_lo: .byte " + ",".join(f"<boss_nt_{i}" for i in range(len(BOSSES))) + "\n")
out.append("boss_nt_hi: .byte " + ",".join(f">boss_nt_{i}" for i in range(len(BOSSES))) + "\n")
out.append("boss_name_lo: .byte " + ",".join(f"<boss_name_{i}" for i in range(len(BOSSES))) + "\n")
out.append("boss_name_hi: .byte " + ",".join(f">boss_name_{i}" for i in range(len(BOSSES))) + "\n")
out.append("boss_shape_lo: .byte " + ",".join(f"<boss_shape_{i}" for i in range(len(BOSSES))) + "\n")
out.append("boss_shape_hi: .byte " + ",".join(f">boss_shape_{i}" for i in range(len(BOSSES))) + "\n")
out.append("boss_relic_lo: .byte " + ",".join(f"<boss_relic_{i}" for i in range(len(BOSSES))) + "\n")
out.append("boss_relic_hi: .byte " + ",".join(f">boss_relic_{i}" for i in range(len(BOSSES))) + "\n")
out.append(asm_table("boss_core_hp", [b["core_hp"] for b in BOSSES]))
out.append(asm_table("boss_rivet_hp", [b["rivet_hp"] for b in BOSSES]))
out.append(asm_table("boss_rcount", [len(b["rivets"]) for b in BOSSES]))
out.append(asm_table("boss_core_tx", [b["core"][0] for b in BOSSES]))
out.append(asm_table("boss_core_ty", [b["core"][1] for b in BOSSES]))

r_tx, r_ty, r_pol = [], [], []
for b in BOSSES:
    for i in range(4):
        if i < len(b["rivets"]):
            tx, ty, pol = b["rivets"][i]
            r_tx.append(tx)
            r_ty.append(ty)
            r_pol.append(pol)
        else:
            r_tx.append(0)
            r_ty.append(0)
            r_pol.append(0)
out.append(asm_table("boss_r_tx", r_tx))
out.append(asm_table("boss_r_ty", r_ty))
out.append(asm_table("boss_r_pol", r_pol))

for i, b in enumerate(BOSSES):
    out.append(asm_bytes(f"boss_nt_{i}", BOSS_NTS[i]))
    out.append(f'boss_name_{i}:  .asciiz "{b["name"].ljust(16)[:16]}"\n')
    out.append(f'boss_shape_{i}: .asciiz "{b["shape"].ljust(22)[:22]}"\n')
    out.append(f'boss_relic_{i}: .asciiz "{b["relic"].ljust(16)[:16]}"\n')

# Opening & Ending Story Line Tables (each fixed 26-char ASCII line!)
out.append("story_open_lo: .byte " + ",".join(f"<sto_{i}" for i in range(len(STORY_OPEN))) + "\n")
out.append("story_open_hi: .byte " + ",".join(f">sto_{i}" for i in range(len(STORY_OPEN))) + "\n")
for i, line in enumerate(STORY_OPEN):
    out.append(f'sto_{i}: .asciiz "{line.ljust(26)[:26]}"\n')

out.append("story_end_lo: .byte " + ",".join(f"<ste_{i}" for i in range(len(STORY_END))) + "\n")
out.append("story_end_hi: .byte " + ",".join(f">ste_{i}" for i in range(len(STORY_END))) + "\n")
for i, line in enumerate(STORY_END):
    out.append(f'ste_{i}: .asciiz "{line.ljust(26)[:26]}"\n')

SIN32 = [round(math.sin(i * 2 * math.pi / 32) * 28) & 0xFF for i in range(32)]
out.append(asm_table("sin32", SIN32))

write("gen/data.inc", "".join(out))
print("Generated Shadow Forge v1.1 assets successfully!")
