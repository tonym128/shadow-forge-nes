#!/usr/bin/env python3
"""Asset generator for SHADOW FORGE (NES - NROM-256).

Builds:
  gen/chr.bin    8KB CHR-ROM (font, HUD, forged-iron colossus tiles, rivets,
                 4-tier growing player sprites, bullets, boss limbs, FX)
  gen/data.inc   Palettes, 6 colossal 128x80 boss arena nametables (RLE),
                 rivet coordinates/polarities, relic names, title screen
  gen/sound.inc  4 dark-baroque / synth-metal chiptunes + 12 crisp SFX
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tools.nesgfx import (
    Chr, Sound, split16, grid, EMPTY, rle, attr_bytes, asm_bytes, asm_table,
    write, pal32,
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
    0x07: [  # Light sun icon (HUD)
        "...33...",
        "3..22..3",
        ".233332.",
        "32333323",
        "32333323",
        ".233332.",
        "3..22..3",
        "...33...",
    ],
    0x08: [  # Shadow crescent icon (HUD)
        "..333...",
        ".3223...",
        "322.....",
        "322.....",
        "322.....",
        "322.....",
        ".3223...",
        "..333...",
    ],
    0x09: [  # Anvil floor subtle tile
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
    0x0C: [  # Arena dim border chain
        "...12...",
        "...21...",
        "..1..2..",
        "...12...",
        "...21...",
        "..2..1..",
        "...12...",
        "...21...",
    ],
}
for idx, rows in UI_TILES.items():
    chr_rom.put(0, idx, rows)

# ---- Forged-Iron Colossus Modular BG Tiles ($60+) ---------------------------
# Color 0 = deep void black, 1 = dark iron, 2 = steel mid, 3 = stark rim-light!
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
    "/": [  # Slope top-left -> bottom-right (left shoulder / horn)
        "......32",
        ".....321",
        "....3211",
        "...32111",
        "..321111",
        ".3211111",
        "32111111",
        "21111111",
    ],
    "\\": [  # Slope top-right -> bottom-left (right shoulder / horn)
        "23......",
        "123.....",
        "1123....",
        "11123...",
        "111123..",
        "1111123.",
        "11111123",
        "11111112",
    ],
    "L": [  # Lower-left diagonal taper
        "21111111",
        "32111111",
        ".3211111",
        "..321111",
        "...32111",
        "....3211",
        ".....321",
        "......32",
    ],
    "J": [  # Lower-right diagonal taper
        "11111112",
        "11111123",
        "1111123.",
        "111123..",
        "11123...",
        "1123....",
        "123.....",
        "23......",
    ],
    "^": [  # Spike / crown horn
        "...33...",
        "...32...",
        "..3221..",
        "..3211..",
        ".322111.",
        ".321111.",
        "32211111",
        "21111111",
    ],
    "v": [  # Hanging fang / mandible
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
    "X": [  # Dark iron lattice / chain mesh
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
    "~": [  # Shadow mist / aura edge
        "..1..1..",
        ".121121.",
        "121..121",
        "..1..1..",
        ".1....1.",
        "........",
        "........",
        "........",
    ],
    "o": [  # Eclipse ring arc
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

# ---- 16x16 Interactive Boss BG Blocks (Rivets, Broken Cracks, Core!) --------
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

# -- PLAYER TIER 1: TINY 8x8 CINDER SPARK! (Microscopic next to Colossi!) --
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

# -- PLAYER TIER 2: 16x16 HOODED EMBER SMITH! --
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

# -- PLAYER TIER 3: 16x16 WHITE-HOT FORGE KNIGHT! --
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

# -- PLAYER TIER 4: SOLAR FORGE RADIANT CORE + LEFT/RIGHT WING HALOS! --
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

# -- PLAYER SHOTS (Needle, Heavy Lance, Sunbeam!) --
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

# -- ENEMY BULLETS (Distinct shapes for instant Light vs Shadow readability!) --
# LIGHT bullet: blazing round sun-orb (Pal 0)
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
# SHADOW bullet: hollow razor shadow-diamond (Pal 1)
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

# -- ARTICULATED BOSS LIMB SPRITES (16x16 each!) --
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

# -- FX SPRITES (Absorb Ring, Nova Spark, Explosions!) --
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
# 2. PALETTES (Tier-Reactive Light/Dark Arena + Title + Victory!)
# =============================================================================
SPR_PAL = [
    [0x0F, 0x17, 0x27, 0x30],  # 0: LIGHT polarity (amber, gold, pure white)
    [0x0F, 0x03, 0x13, 0x2C],  # 1: SHADOW polarity (deep violet, purple, cyan)
    [0x0F, 0x00, 0x10, 0x16],  # 2: Boss iron limbs (dark grey, steel, crimson)
    [0x0F, 0x16, 0x28, 0x30],  # 3: Anvil Nova / Explosions / Solar flare
]

PALETTES = {
    # Tier 1-2: Stark cold shadow iron
    "pal_tier0": pal32([
        [0x0F, 0x00, 0x10, 0x30],  # 0: Cold shadow iron & HUD
        [0x0F, 0x17, 0x27, 0x30],  # 1: LIGHT rivets (gold/white)
        [0x0F, 0x03, 0x13, 0x2C],  # 2: SHADOW rivets (violet/cyan)
        [0x0F, 0x06, 0x16, 0x28],  # 3: Molten cracks / exposed core
    ], SPR_PAL),
    # Tier 3: Warming twilight forge
    "pal_tier1": pal32([
        [0x0F, 0x02, 0x12, 0x30],  # 0: Illuminated slate-blue iron
        [0x0F, 0x17, 0x27, 0x30],  # 1: LIGHT rivets
        [0x0F, 0x03, 0x13, 0x2C],  # 2: SHADOW rivets
        [0x0F, 0x06, 0x16, 0x28],  # 3: Molten core
    ], SPR_PAL),
    # Tier 4 SOLAR FORGE: Blazing radiant gold illuminates the dark arena!
    "pal_tier2": pal32([
        [0x0F, 0x07, 0x27, 0x37],  # 0: Warm molten-gold rim-lit iron!
        [0x0F, 0x17, 0x28, 0x30],  # 1: Blazing LIGHT
        [0x0F, 0x03, 0x13, 0x3C],  # 2: Glowing SHADOW
        [0x0F, 0x16, 0x27, 0x30],  # 3: White-hot core
    ], SPR_PAL),
    # Void Blackout (Boss 6 Phase 2): pitch shadow walls!
    "pal_void": pal32([
        [0x0F, 0x0F, 0x00, 0x10],  # 0: Pitch shadow silhouette!
        [0x0F, 0x17, 0x27, 0x30],  # 1: LIGHT rivets
        [0x0F, 0x03, 0x13, 0x2C],  # 2: SHADOW rivets
        [0x0F, 0x06, 0x16, 0x28],  # 3: Exposed core glows in the void!
    ], SPR_PAL),
    # Title Screen (Gold Light vs Violet Shadow)
    "pal_title": pal32([
        [0x0F, 0x17, 0x27, 0x30],  # 0: Gold Forge Title
        [0x0F, 0x03, 0x13, 0x2C],  # 1: Violet Shadow Title
        [0x0F, 0x00, 0x10, 0x30],  # 2: Iron & white text
        [0x0F, 0x06, 0x16, 0x28],  # 3: Molten highlights
    ], SPR_PAL),
}

# =============================================================================
# 3. SIX COLOSSAL 128x80 (16x10 tile) SHADOW COLOSSI!
# =============================================================================
# Each boss silhouette is 16 chars wide x 10 rows tall, placed at cols 8..23, rows 4..13!
# Special markers inside art:
#   '1','2','3','4' -> 2x2 Rivet anchor (top-left of a 16x16 rivet; other 3 cells ignored)
#   'C'             -> 2x2 Furnace Core anchor (cols 15..16 = center!)
#   ' '             -> void black

BOSSES = [
    {
        "name": "IRON BEETLE",
        "relic": "TWIN FLINT BASE",
        "limb": 0,  # Pincers
        "core_hp": 42,
        "rivet_hp": 14,
        "rivets": [  # (col_in_16, row_in_10, polarity: 0=LIGHT, 1=SHADOW)
            (2, 4, 1),   # Left Shadow Rivet
            (7, 2, 0),   # Crown Light Rivet
            (12, 4, 1),  # Right Shadow Rivet
        ],
        "core": (7, 6),
        "art": [
            "..^..........^..",
            ".^#\\......../#^.",
            "./##RR....RR##\\.",
            "/###R#R##R#R###\\",
            "|#..#RE##ER#..#|",
            "|#..##F##F##..#|",
            "|###R##..##R###|",
            "L##R###..###R##J",
            ".L#v#X####X#v#J.",
            "..v..~====~..v..",
        ],
    },
    {
        "name": "BELL TOWER GOLEM",
        "relic": "ECHO SPARK WISP",
        "limb": 1,  # Swinging Clapper
        "core_hp": 50,
        "rivet_hp": 16,
        "rivets": [
            (7, 1, 0),   # Top Light
            (3, 5, 1),   # Left Shadow
            (11, 5, 0),  # Right Light
        ],
        "core": (7, 5),
        "art": [
            "......^##^......",
            "...../#..#\\.....",
            "..../##..##\\....",
            "...|#RRRRRR#|...",
            "..|#R#E##E#R#|..",
            "..|#..#..#..#|..",
            ".|##..#..#..##|.",
            ".|#R########R#|.",
            "/#R#X#====#X#R#\\",
            "====~~....~~====",
        ],
    },
    {
        "name": "THE HOLLOW HAND",
        "relic": "WIDE MAGNET RING",
        "limb": 2,  # Slamming Fist
        "core_hp": 58,
        "rivet_hp": 18,
        "rivets": [
            (2, 4, 1),   # Left Shadow
            (7, 2, 0),   # Knuckle Light
            (12, 4, 1),  # Right Shadow
        ],
        "core": (7, 6),
        "art": [
            ".^..^..^^..^..^.",
            "|#||#||##||#||#|",
            "|#||#||..||#||#|",
            "|#RR#RR..RR#RR#|",
            "|#..#RE##ER#..#|",
            "|#..#R####R#..#|",
            ".L###R#..#R###J.",
            "..L##X#..#X##J..",
            "...L##F##F##J...",
            "....~======~....",
        ],
    },
    {
        "name": "FURNACE KRAKEN",
        "relic": "PIERCING SLAG",
        "limb": 3,  # Twin Tentacles
        "core_hp": 66,
        "rivet_hp": 18,
        "rivets": [
            (2, 2, 0),   # UL Light
            (12, 2, 1),  # UR Shadow
            (3, 6, 1),   # LL Shadow
            (11, 6, 0),  # LR Light
        ],
        "core": (7, 4),
        "art": [
            ".../########\\...",
            "../#RRRRRRRR#\\..",
            "./..#FF##FF#..\\.",
            "|#..#RE##ER#..#|",
            "|####R#..#R####|",
            "|#R###F..F###R#|",
            "L##..######..##J",
            ".L#..#X##X#..#J.",
            "/v\\v/v\\~~/v\\v/v\\",
            "v.v.v.v..v.v.v.v",
        ],
    },
    {
        "name": "ECLIPSE PENDULUM",
        "relic": "TWIN WISP CROWN",
        "limb": 4,  # Eclipse Orb
        "core_hp": 74,
        "rivet_hp": 20,
        "rivets": [
            (7, 1, 1),   # North Shadow
            (2, 4, 0),   # West Light
            (12, 4, 0),  # East Light
            (7, 7, 1),   # South Shadow
        ],
        "core": (7, 4),
        "art": [
            "..../o====o\\....",
            ".../###..###\\...",
            "../#R##..##R#\\..",
            ".|#o#RE##ER#o#|.",
            "|#..###..###..#|",
            "|#..###..###..#|",
            ".|#o#RF##FR#o#|.",
            "..\\#R##..##R#/..",
            "...\\###..###/...",
            "....L~o==o~J....",
        ],
    },
    {
        "name": "THE VOID FOUNDRY",
        "relic": "SOLAR SOVEREIGN",
        "limb": 5,  # Twin Foundry Fists
        "core_hp": 96,
        "rivet_hp": 22,
        "rivets": [
            (2, 2, 1),   # UL Shadow
            (12, 2, 0),  # UR Light
            (2, 6, 0),   # LL Light
            (12, 6, 1),  # LR Shadow
        ],
        "core": (7, 5),
        "art": [
            "^##^..^oo^..^##^",
            "|FF|/######\\|FF|",
            "|#..#RRRRRR#..#|",
            "|#..#RE##ER#..#|",
            "|###R#F##F#R###|",
            "|#R###R..R###R#|",
            "|#..#X#..#X#..#|",
            "L#..##====##..#J",
            ".L###XFFFFX###J.",
            "..~==========~..",
        ],
    },
]

def build_boss_arena_nt(boss):
    """Build full 32x30 nametable + 64-byte attribute table for a boss fight!"""
    nt = [0x20] * 960
    # 15x16 metatile palette grid (each cell = 16x16 px = 2x2 tiles)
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

    # Arena decorative pillars on left/right borders (rows 4..27)
    for y in range(4, 28):
        nt[y * 32 + 0] = 0x0A
        nt[y * 32 + 31] = 0x0B
        if y >= 14:
            for x in range(1, 31):
                if ((x + y) & 3) == 0:
                    nt[y * 32 + x] = 0x09

    # Stamp 16x10 Colossus silhouette at cols 8..23, rows 4..13!
    for ry, line in enumerate(boss["art"]):
        assert len(line) == 16
        for rx, ch in enumerate(line):
            tx = 8 + rx
            ty = 4 + ry
            if ch in COL_TILE_ID:
                nt[ty * 32 + tx] = COL_TILE_ID[ch]
                if ch in ("E", "F"):
                    pal[ty // 2][tx // 2] = 3

    # Stamp Sealed Furnace Core (2x2 at 8+cx, 4+cy)
    cx, cy = boss["core"]
    gx, gy = 8 + cx, 4 + cy
    nt[gy * 32 + gx] = BG_CORE_SEALED
    nt[gy * 32 + gx + 1] = BG_CORE_SEALED + 1
    nt[(gy + 1) * 32 + gx] = BG_CORE_SEALED + 2
    nt[(gy + 1) * 32 + gx + 1] = BG_CORE_SEALED + 3

    # Stamp Destructible Rivets (each 2x2 aligned on even tile coords for crisp attrs!)
    for rx, ry, pol in boss["rivets"]:
        # Ensure aligned to 2x2 attribute boundaries (even tx, even ty)
        tx = (8 + rx) & ~1
        ty = (4 + ry) & ~1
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
        pal[14][ax] = 3  # Crimson boss HP bar!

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

    # Big stark block title: "SHADOW" (violet pal 1) over "FORGE" (gold pal 0)!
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
# 5. CHIPTUNE SOUNDTRACK & SFX (gen/sound.inc)
# =============================================================================
snd = Sound()

# Song 0: TITLE ("Forge in the Dark" - brooding anvil march)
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

# Song 1: BOSS ("Iron & Shadow" - driving dark-baroque NES shmup theme!)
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

# Song 2: FINAL ("The Void Foundry" - blistering climax anthem!)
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

# Song 3: VICTORY ("Dawn of the Forge" - blazing radiant triumph!)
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

# 12 Crisp SFX
snd.sweep("shot_l", 4, 120, 260, vol0=9, vol1=2, duty=2)                 # 0: Light bolt
snd.sweep("shot_s", 4, 240, 420, vol0=9, vol1=2, duty=1)                 # 1: Shadow bolt
snd.notes_sfx("flip_l", ["A5", "E6"], frames=2, vol=11, duty=2)          # 2: Flip -> LIGHT
snd.notes_sfx("flip_s", ["E5", "A4"], frames=2, vol=11, duty=1)          # 3: Flip -> SHADOW
snd.notes_sfx("absorb", ["D6", "A6"], frames=2, vol=12, duty=2)          # 4: Absorb bullet!
snd.noise_sfx("rivet_hit", [(2, 10, 7, 1), (2, 5, 9, 0)])                # 5: Rivet ping
snd.noise_sfx("rivet_brk", [(3, 15, 10, 0), (4, 12, 13, 0), (5, 7, 15, 0)]) # 6: Rivet shatter!
snd.notes_sfx("tier_up", ["D5", "F#5", "A5", "D6"], frames=3, vol=13, duty=2, decay=False) # 7: Tier UP!
snd.noise_sfx("nova", [(4, 15, 6, 1), (6, 14, 11, 0), (8, 10, 14, 0), (6, 5, 15, 0)]) # 8: ANVIL NOVA!
snd.noise_sfx("hurt", [(3, 14, 12, 0), (5, 10, 14, 0), (4, 4, 15, 0)])   # 9: Damage crunch
snd.noise_sfx("boss_boom", [(6, 15, 13, 0), (8, 13, 14, 0), (10, 9, 15, 0), (8, 4, 15, 0)]) # 10: Colossus dies!
snd.notes_sfx("relic", ["A4", "D5", "F#5", "A5", "D6"], frames=4, vol=13, duty=2, decay=False) # 11: Relic forged!

write("gen/sound.inc", snd.emit())

# =============================================================================
# 6. WRITE gen/data.inc
# =============================================================================
out = ["; generated by make_assets.py - do not edit\n"]
out.append(f"NUM_BOSSES = {len(BOSSES)}\n")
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
out.append("boss_relic_lo: .byte " + ",".join(f"<boss_relic_{i}" for i in range(len(BOSSES))) + "\n")
out.append("boss_relic_hi: .byte " + ",".join(f">boss_relic_{i}" for i in range(len(BOSSES))) + "\n")
out.append(asm_table("boss_core_hp", [b["core_hp"] for b in BOSSES]))
out.append(asm_table("boss_rivet_hp", [b["rivet_hp"] for b in BOSSES]))
out.append(asm_table("boss_rcount", [len(b["rivets"]) for b in BOSSES]))
out.append(asm_table("boss_core_tx", [8 + b["core"][0] for b in BOSSES]))
out.append(asm_table("boss_core_ty", [4 + b["core"][1] for b in BOSSES]))

# Per-boss 4-slot rivet tables (aligned even tile coords, pixel coords = tx*8, ty*8)
r_tx, r_ty, r_pol = [], [], []
for b in BOSSES:
    for i in range(4):
        if i < len(b["rivets"]):
            rx, ry, pol = b["rivets"][i]
            r_tx.append((8 + rx) & ~1)
            r_ty.append((4 + ry) & ~1)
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
    out.append(f'boss_relic_{i}: .asciiz "{b["relic"].ljust(16)[:16]}"\n')

# Small signed sine table (32 entries, amplitude -28..+28) for smooth boss limb sweeps!
import math
SIN32 = [round(math.sin(i * 2 * math.pi / 32) * 28) & 0xFF for i in range(32)]
out.append(asm_table("sin32", SIN32))

write("gen/data.inc", "".join(out))
print("Generated gen/chr.bin, gen/data.inc, gen/sound.inc successfully!")
