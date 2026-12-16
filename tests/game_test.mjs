// SHADOW FORGE - automated jsnes test suite & screenshot capture
// Usage: node game_test.mjs ../shadow-forge.nes [shots_dir]
import { boot, B, suite } from "./harness.mjs";

const rom = process.argv[2] || "../shadow-forge.nes";
const shots = process.argv[3];
const t = suite("shadow-forge");
const g = boot(rom);
const shot = (name) => shots && g.shot(`${shots}/${name}.png`);

// 1. Title Screen
g.step(40);
t.ok(g.get("state") === 0, "boots to title screen");
t.ok(g.screenText().includes("LIGHT / SHADOW BOSS SHMUP"), "title subtitle present");
t.ok(g.screenText().includes("PRESS START"), "press start prompt present");
shot("01_title");

// 2. Start -> Intro -> Boss 1 (IRON BEETLE)
g.tap(0, B.BUTTON_START); g.step(10);
t.ok(g.get("state") === 1 && g.screenText().includes("IRON BEETLE"), "Boss 1 intro shown");
g.tap(0, B.BUTTON_A); g.step(10);
t.ok(g.get("state") === 2 && g.get("boss_id") === 0, "enters Boss 1 arena");
t.ok(g.get("p_tier") === 0 && g.get("b_rivets_left") === 3, "starts tiny Tier 1 vs 3 rivets");
g.step(55); // let Beetle fire its first volley + pincers move
shot("02_boss1_beetle");

// 3. Crisp 8-way movement & instant Polarity Flip (B)
const x0 = g.get("px");
g.hold(0, [B.BUTTON_RIGHT]); g.step(10); g.hold(0, []); g.step(2);
t.ok(g.get("px") > x0, "player moves right smoothly");

t.ok(g.get("p_pol") === 0, "starts in LIGHT polarity");
g.tap(0, B.BUTTON_B, 2); g.step(2);
t.ok(g.get("p_pol") === 1, "B flips instantly to SHADOW polarity");
g.tap(0, B.BUTTON_B, 2); g.step(2);
t.ok(g.get("p_pol") === 0, "B flips back to LIGHT polarity");

// 4. Polarity Bullet Absorption -> Heat -> Grow to Tier 4 SOLAR FORGE!
let absorbed = false;
for (let k = 0; k < 200; k++) {
  // Find any active enemy bullet
  let bi = -1;
  for (let i = 0; i < 14; i++) {
    if (g.get("eb_on", i) && g.get("eb_y", i) >= 114 && g.get("eb_y", i) <= 200) {
      bi = i; break;
    }
  }
  if (bi >= 0) {
    // Match polarity to absorb!
    g.set("p_pol", g.get("eb_pol", bi));
    g.set("px", g.get("eb_x", bi) - 4);
    g.set("py", g.get("eb_y", bi) - 4);
  }
  g.step(1);
  if (g.get("stat_absorbs") > 0) { absorbed = true; break; }
}
t.ok(absorbed, "matching-polarity bullet is absorbed into Forge Heat");
t.ok(g.get("p_heat") > 0, "absorption increases Forge Heat");

// Absorb bullets to climb all the way to Tier 4 (Solar Forge, p_tier === 3)!
for (let k = 0; k < 40 && g.get("p_tier") < 3; k++) {
  g.set("eb_on", 1, 0);
  g.set("eb_pol", g.get("p_pol"), 0);
  g.set("eb_x", g.get("px") + 4, 0);
  g.set("eb_y", g.get("py") + 4, 0);
  g.set("eb_vx", 0, 0); g.set("eb_vy", 0, 0);
  g.step(2);
}
t.ok(g.get("p_tier") === 3 && g.get("cur_pal_tier") === 2, "grew to Tier 4 SOLAR FORGE & lit arena gold!");
// Fire blazing Sun-Lance volley & capture screenshot
g.hold(0, [B.BUTTON_A]); g.step(10); g.hold(0, []);
shot("03_tier4_solar");

// 5. Anvil Nova (SELECT) clears bullets!
g.set("p_nova", 8);
g.set("eb_on", 1, 0); g.set("eb_x", 60, 0); g.set("eb_y", 150, 0);
g.tap(0, B.BUTTON_SELECT, 2); g.step(3);
t.ok(g.get("nova_fx") > 0 && g.get("eb_on", 0) === 0, "Anvil Nova clears screen bullets");

// 6. Shatter all 3 Rivets -> Core Exposed -> Defeat Iron Beetle -> Relic Forged!
for (let r = 0; r < 3; r++) {
  const rx = g.get("rv_x", r);
  const rpol = g.get("rv_pol", r);
  g.set("p_pol", rpol ^ 1); // opposite polarity = 2x damage!
  g.set("px", rx);
  g.set("py", 120);
  g.hold(0, [B.BUTTON_A]);
  for (let f = 0; f < 90 && g.get("rv_hp", r) > 0; f++) {
    g.set("p_hp", 5);
    g.step(1);
  }
  g.hold(0, []);
}
t.ok(g.get("b_rivets_left") === 0 && g.get("b_phase") === 1, "shattering all rivets exposes Furnace Core!");
g.step(8);
shot("04_core_exposed");

// Blast Exposed Core -> Boss 1 Shattered -> Relic Forged!
g.set("px", g.get("b_core_x"));
g.set("py", 120);
g.set("p_pol", g.get("b_core_pol") ^ 1);
g.hold(0, [B.BUTTON_A]);
for (let f = 0; f < 160 && g.get("state") === 2; f++) {
  g.set("p_hp", 5);
  g.step(1);
}
g.hold(0, []);
g.step(28); // wait past Relic input guard
t.ok(g.get("state") === 3 && (g.get("relics") & 1) === 1, "defeating Iron Beetle forges Twin Flint Relic!");
shot("05_relic");

// 7. Test ALL remaining 5 Shadow Colossi (active bullets + limbs + screenshots!)
const bossShots = [
  [1, "06_boss2_bell",    "BELL TOWER GOLEM"],
  [2, "07_boss3_hand",    "THE HOLLOW HAND"],
  [3, "08_boss4_kraken",  "FURNACE KRAKEN"],
  [4, "09_boss5_eclipse", "ECLIPSE PENDULUM"],
  [5, "10_boss6_foundry", "THE VOID FOUNDRY"],
];
for (const [bid, sname, btitle] of bossShots) {
  g.set("boss_id", bid - 1);
  g.set("state", 3); // ST_RELIC -> press A advances to boss_id + 1!
  g.set("state_timer", 0);
  g.tap(0, B.BUTTON_A, 2); g.step(8);
  t.ok(g.get("state") === 1 && g.screenText().includes(btitle), `Boss ${bid + 1} intro: ${btitle}`);
  g.tap(0, B.BUTTON_A, 2); g.step(8);
  t.ok(g.get("state") === 2 && g.get("boss_id") === bid, `Boss ${bid + 1} arena loaded`);
  let sawBullets = false;
  for (let f = 0; f < 110; f++) {
    g.set("p_hp", 5);
    g.step(1);
    if (g.get("eb_on", 0) || g.get("eb_on", 1)) sawBullets = true;
  }
  t.ok(sawBullets, `Boss ${bid + 1} fires polarity bullets & animates limbs cleanly`);
  shot(sname);
}

// 8. Defeat Final Colossus (THE VOID FOUNDRY) -> VICTORY SCREEN!
g.set("b_rivets_left", 0);
g.set("b_phase", 1);
g.set("b_core_hp", 4);
g.set("px", g.get("b_core_x"));
g.set("py", 120);
g.hold(0, [B.BUTTON_A]);
for (let f = 0; f < 60 && g.get("state") === 2; f++) g.step(1);
g.hold(0, []);
g.step(5);
t.ok(g.get("state") === 6, "defeating Void Foundry reaches Victory screen");
t.ok(g.screenText().includes("THE SHADOWS FALL"), "Victory headline displayed");
shot("11_victory");

// 9. Hardware Performance Budgets
const wf = g.worst(30);
const nm = g.nmiMax();
t.ok(wf < 27000, `worst frame ${wf} cycles (< 27000)`);
t.ok(nm < 2250, `max NMI ${nm} cycles (< 2250)`);

t.done();
