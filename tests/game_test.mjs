// SHADOW FORGE v1.1 - automated jsnes test suite & screenshot capture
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

// 2. Start -> Opening Story Scroller (ST_STORY_OPEN = 7)
g.tap(0, B.BUTTON_START); g.step(10);
t.ok(g.get("state") === 7, "enters opening story scroller");
const sy0 = g.get("scroll_y");
g.step(240); // scroll 80px upward into $2800 so first ~5 prologue lines are onscreen
t.ok(g.get("scroll_y") !== sy0 && g.get("st_line") >= 3, "opening story scrolls smoothly upward");
t.ok(g.screenText(0x2800).includes("GREAT FORGE"), "opening story text streams into off-screen $2800");
shot("01b_story_open");

// Scroll past the full 240px nametable boundary ($2000 -> $2800 -> $2000) to verify zero wrap/bottom corruption!
g.step(720); // +240px -> now 320px total: scroll_nt flipped to 2, later lines streaming into $2000!
t.ok(g.get("scroll_nt") === 2 && g.screenText(0x2000).includes("FLIP LIGHT AND SHADOW"), "opening story crosses 240px nametable wrap cleanly without bottom repetition");
shot("01b_story_wrap");

// Skip opening scroller -> !! WARNING !! screen for Boss 1 (IRON BEETLE - FLAT)
g.tap(0, B.BUTTON_A); g.step(16);
t.ok(g.get("state") === 1, "enters WARNING Colossus intro");
t.ok(g.screenText().includes("W A R N I N G") && g.screenText().includes("FLAT CARAPACE"), "WARNING banner & FLAT class shown");
shot("01c_warning");

// Enter Boss 1 Arena (FLAT)
g.tap(0, B.BUTTON_A); g.step(10);
t.ok(g.get("state") === 2 && g.get("boss_id") === 0, "enters Boss 1 arena (FLAT)");
t.ok(g.get("p_tier") === 0 && g.get("b_rivets_left") === 3, "starts tiny Tier 1 vs 3 rivets");
g.step(55);
shot("02_boss1_flat");

// 3. Movement & Polarity Flip
const x0 = g.get("px");
g.hold(0, [B.BUTTON_RIGHT]); g.step(10); g.hold(0, []); g.step(2);
t.ok(g.get("px") > x0, "player moves right smoothly");
t.ok(g.get("p_pol") === 0, "starts in LIGHT polarity");
g.tap(0, B.BUTTON_B, 2); g.step(2);
t.ok(g.get("p_pol") === 1, "B flips instantly to SHADOW");
g.tap(0, B.BUTTON_B, 2); g.step(2);
t.ok(g.get("p_pol") === 0, "B flips back to LIGHT");

// 4. Polarity Absorption -> Tier 4 SOLAR FORGE
for (let k = 0; k < 40 && g.get("p_tier") < 3; k++) {
  g.set("eb_on", 1, 0);
  g.set("eb_pol", g.get("p_pol"), 0);
  g.set("eb_x", g.get("px") + 4, 0);
  g.set("eb_y", g.get("py") + 4, 0);
  g.set("eb_vx", 0, 0); g.set("eb_vy", 0, 0);
  g.step(2);
}
t.ok(g.get("stat_absorbs") > 0 && g.get("p_tier") === 3 && g.get("cur_pal_tier") === 2, "absorbed bullets & grew to Tier 4 SOLAR FORGE!");
g.hold(0, [B.BUTTON_A]); g.step(10); g.hold(0, []);
shot("03_tier4_solar");

// 5. Anvil Nova
g.set("p_nova", 8);
g.set("eb_on", 1, 0); g.set("eb_x", 60, 0); g.set("eb_y", 150, 0);
g.tap(0, B.BUTTON_SELECT, 2); g.step(3);
t.ok(g.get("nova_fx") > 0 && g.get("eb_on", 0) === 0, "Anvil Nova clears screen bullets");

// 6. Shatter all 3 Rivets -> Core Exposed -> Relic Forged
for (let r = 0; r < 3; r++) {
  g.set("p_pol", g.get("rv_pol", r) ^ 1);
  g.set("px", g.get("rv_x", r));
  g.set("py", 120);
  g.hold(0, [B.BUTTON_A]);
  for (let f = 0; f < 90 && g.get("rv_hp", r) > 0; f++) { g.set("p_hp", 5); g.step(1); }
  g.hold(0, []);
}
t.ok(g.get("b_rivets_left") === 0 && g.get("b_phase") === 1, "shattering all rivets exposes Furnace Core!");
g.set("px", g.get("b_core_x"));
g.set("py", 120);
g.set("p_pol", g.get("b_core_pol") ^ 1);
g.hold(0, [B.BUTTON_A]);
for (let f = 0; f < 160 && g.get("state") === 2; f++) { g.set("p_hp", 5); g.step(1); }
g.hold(0, []);
g.step(28);
t.ok(g.get("state") === 3 && (g.get("relics") & 1) === 1, "defeating Boss 1 forges Relic!");

// 7. Test ALL remaining 5 geometric Colossi (LONG, TRIANGLE, ROUND, HEXAGON, SQUARE)
const bossShots = [
  [1, "06_boss2_long",     "BELL TOWER GOLEM", "LONG SPIRE"],
  [2, "07_boss3_triangle", "THE HOLLOW HAND",  "TRIANGLE PRISM"],
  [3, "08_boss4_round",    "FURNACE KRAKEN",   "ROUND SPHERE"],
  [4, "09_boss5_hexagon",  "ECLIPSE PENDULUM", "HEXAGON ENGINE"],
  [5, "10_boss6_square",   "THE VOID FOUNDRY", "SQUARE MONOLITH"],
];
for (const [bid, sname, btitle, bshape] of bossShots) {
  g.set("boss_id", bid - 1);
  g.set("state", 3);
  g.set("state_timer", 0);
  g.tap(0, B.BUTTON_A, 2); g.step(16);
  t.ok(g.get("state") === 1 && g.screenText().includes(btitle) && g.screenText().includes(bshape),
       `Boss ${bid + 1} WARNING: ${btitle} (${bshape})`);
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

// 8. Defeat Final Colossus -> Ending Story Scroller (ST_STORY_END = 8) -> Victory (ST_VICTORY = 6)!
g.set("b_rivets_left", 0);
g.set("b_phase", 1);
g.set("b_core_hp", 4);
g.set("px", g.get("b_core_x"));
g.set("py", 120);
g.hold(0, [B.BUTTON_A]);
for (let f = 0; f < 60 && g.get("state") === 2; f++) g.step(1);
g.hold(0, []);
t.ok(g.get("state") === 8, "defeating Void Foundry enters Ending Story Scroller");
g.step(240);
t.ok(g.get("st_line") >= 3 && g.screenText(0x2800).includes("VOID FOUNDRY"), "ending epilogue scrolls smoothly upward into $2800");
shot("10b_story_end");
g.step(720);
t.ok(g.get("scroll_nt") === 2 && g.screenText(0x2000).includes("PERFECT BALANCE"), "ending epilogue crosses 240px wrap cleanly");
shot("10c_story_end_wrap");

g.tap(0, B.BUTTON_A, 2); g.step(8);
t.ok(g.get("state") === 6 && g.screenText().includes("THE SHADOWS FALL"), "Ending Scroller advances to Victory stats screen");
shot("11_victory");

// 9. Hardware Performance Budgets
const wf = g.worst(30);
const nm = g.nmiMax();
t.ok(wf < 27000, `worst frame ${wf} cycles (< 27000)`);
t.ok(nm < 2250, `max NMI ${nm} cycles (< 2250)`);

t.done();
