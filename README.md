# SHADOW FORGE (NES)

A Light-vs-Shadow **Colossus Boss-Rush Shoot-'Em-Up** for the NES. NROM-256 (mapper 0: 32KB PRG-ROM + 8KB CHR-ROM, no extra chips), written in `ca65` 6502 assembly on the shared NROM kit.

Begin as a tiny 8×8 spark of starlight facing **six screen-spanning 128×80 Shadow Colossi**. Flip your polarity between **LIGHT** and **SHADOW** to absorb matching bullets into **Forge Heat**, grow visually across **4 power tiers** until your radiance lights up the dark arena, shatter each Colossus's destructible armor rivets to expose its Furnace Core, and forge permanent relics between battles.

## Controls

| Button | Action |
|---|---|
| **D-Pad** | 8-way shmup movement |
| **A (Hold)** | Forge Cannon autofire (deals 2× damage to opposite polarity!) |
| **B (Tap)** | Instant **Light / Shadow Polarity Flip** (absorb matching bullets!) |
| **Select** | **Anvil Nova** (when `NOVA:RDY` — clears all bullets & slams boss!) |
| **Start** | Pause / Start |

## Key Mechanics
- **Light & Shadow Polarity**:
  - **LIGHT (Gold/White)** absorbs round golden Light orbs and deals **2× damage** to Shadow rivets/cores.
  - **SHADOW (Violet/Cyan)** absorbs hollow violet Shadow diamonds and deals **2× damage** to Light rivets/cores.
  - Every absorbed bullet grants **+18 Forge Heat**, **+100 Score**, charges **Anvil Nova**, and launches a blazing **Counter-Spark** straight back at the Colossus!
- **Growing Powerful (4 Visual Tiers + 5 Permanent Relics)**:
  1. **Tier 1 — Cinder**: Tiny 8×8 flickering spark, single bolt.
  2. **Tier 2 — Ember**: 16×16 hooded Forge-Sprite, twin bolts.
  3. **Tier 3 — White-Hot**: Armored knight + twin orbiting Spark-Wisps, wide triple spread.
  4. **Tier 4 — Solar Forge**: Blazing winged Titan firing twin **Sun-Lances** + flares — shifting the dark arena palette into molten gold!
- **The 6 Shadow Colossi**:
  1. **Iron Beetle** *(Forges: Twin Flint Base)*
  2. **Bell Tower Golem** *(Forges: Echo Spark Wisp)*
  3. **The Hollow Hand** *(Forges: Wide Magnet Ring)*
  4. **Furnace Kraken** *(Forges: Piercing Slag)*
  5. **Eclipse Pendulum** *(Forges: Twin Wisp Crown)*
  6. **The Void Foundry** *(Final Titan — Phase 2 Void Blackout climax!)*

## Building & Testing
```sh
make          # builds shadow-forge.nes + checks PRG/ZP/RAM budgets
make test     # runs automated jsnes test suite across all 6 Colossi
make shots    # runs tests and saves PNG screenshots to tests/shots/
make run      # launches shadow-forge.nes in RetroArch (Mesen core)
```
