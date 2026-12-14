import { test } from "node:test";
import assert from "node:assert/strict";
import { buildModel } from "../lib/model.ts";

const char = (level: number) => ({ chars: { Murer: { class: "DRUID", level, seen: 100 } } });

test("en ring i dublet-koblingen skjuler ikke vennen (v0.33.2)", () => {
  // Som i Mathias' fil: det gamle og det nye ID peger på hinanden, data ligger på det nye
  const db = {
    group: { members: {
      uNY: { n: "Andreas", dup: "uGAMMEL" },
      uGAMMEL: { n: "Andreas", dup: "uNY" },
      uNICK: { n: "Nick" },
    } },
    friends: { uNY: char(25), uNICK: { chars: { Merry: { class: "ROGUE", level: 32, seen: 100 } } } },
    events: [{ friend: "uGAMMEL", name: "Murer", time: 50 }],
  };
  const m = buildModel(db);
  assert.deepEqual(m.people.map((p) => p.name), ["Nick", "Andreas"]);
  assert.equal(m.totals.levels, 57);
  assert.equal(m.byId.uNY.deaths, 1, "dødsfald på det gamle ID tæller hos vennen");
});

test("en almindelig dublet peger stadig på det viste ID", () => {
  const db = {
    group: { members: { uNY: { n: "Andreas" }, uGAMMEL: { n: "Andreas", dup: "uNY" } } },
    friends: { uNY: char(25), uGAMMEL: char(3) },
  };
  const m = buildModel(db);
  assert.deepEqual(m.people.map((p) => p.id), ["uNY"]);
});

const ven = (cls: string, level: number, played: number) => ({ chars: { [`K${level}`]: { class: cls, level, seen: 100, played: { t: played } } } });

test("hattens hall of shame: tid, stræk og skam-indeks i forhold til spilletid", () => {
  const db = {
    group: { members: { a: { n: "A" }, b: { n: "B" } } },
    friends: { a: ven("MAGE", 20, 30 * 3600), b: ven("ROGUE", 20, 10 * 3600) },
    // A dør ved 100 og 150, B ved 400, A igen ved 1000 og bærer den til nu (2000)
    events: [{ friend: "a", time: 100 }, { friend: "a", time: 150 }, { friend: "b", time: 400 }, { friend: "a", time: 1000 }],
  };
  const m = buildModel(db, { now: 2000 });
  const a = m.hatStats.find((h) => h.id === "a")!, b = m.hatStats.find((h) => h.id === "b")!;
  assert.equal(a.times, 2);
  assert.equal(a.secs, 300 + 1000);
  assert.equal(a.longest, 1000);
  assert.equal(b.times, 1);
  assert.equal(b.secs, 600);
  // A: 1300/1900 af hattetiden, 75 % af spilletiden; B: 600/1900 og 25 %
  assert.equal(a.index, Math.round((1300 / 1900 / 0.75) * 100));
  assert.equal(b.index, Math.round((600 / 1900 / 0.25) * 100));
  assert.equal(m.hatStats[0].id, "b", "højeste indeks først");
});

test("skam-indeks kræver mindst 5 timer spillet", () => {
  const db = { friends: { a: ven("MAGE", 20, 3600), b: ven("ROGUE", 20, 10 * 3600) }, events: [{ friend: "a", time: 100 }] };
  const m = buildModel(db, { now: 200 });
  assert.equal(m.hatStats.find((h) => h.id === "a")!.index, null);
});

test("duel-matrix tæller hver duel én gang, selv om begge har gemt den", () => {
  const db = {
    friends: { a: ven("MAGE", 20, 0), b: ven("ROGUE", 20, 0) },
    chars: { K20: "b" },
    duels: {
      a: [{ opp: "Bobo", of: "b", won: true }, { opp: "Bobo", of: "b", won: true }, { opp: "Fremmed", won: false }],
      b: [{ opp: "Alfa", of: "a", won: false }, { opp: "Alfa", of: "a", won: false }, { opp: "Alfa", of: "a", won: true }],
    },
  };
  const m = buildModel(db);
  assert.equal(m.duelWins.a.b, 2);
  assert.equal(m.duelWins.b.a, 1, "kun B har gemt den duel, B vandt");
  assert.deepEqual(m.duelOther.a, { w: 0, l: 1 });
});

test("timer pr. dag og næste trofæ", () => {
  const db = {
    friends: { a: ven("MAGE", 20, 0) },
    playedDay: { a: { 20000: 7200, 20001: 999999 }, x: { 20000: 1 } },
    events: Array.from({ length: 12 }, (_, i) => ({ friend: "a", time: i + 1 })),
    ach: { a: { first_death: 1, deaths10: 2 } },
  };
  const m = buildModel(db);
  assert.deepEqual(m.playedDays.a, { 20000: 7200, 20001: 86400 });
  assert.equal(m.playedDays.x, undefined, "ukendte venner springes over");
  const d = m.byId.a.next.find((t) => t.id.startsWith("death"))!;
  assert.deepEqual([d.id, d.cur, d.goal], ["deaths50", 12, 50]);
  assert.equal(m.byId.a.next.filter((t) => t.id.startsWith("death")).length, 1);
});

test("lugtemeteret: /fart-rækker og hån-knappen lægges sammen, demo og fremmede springes over (v0.37)", () => {
  const db = {
    group: { members: { a: { n: "A" }, b: { n: "B" }, c: { n: "C" } } },
    friends: { a: ven("MAGE", 20, 0), b: ven("ROGUE", 20, 0), c: ven("PRIEST", 20, 0) },
    lugt: { rows: {
      a: { b: 5, c: 1, a: 9, x: 4 },
      b: { a: 2 },
      c: { a: 50, demo: true },
    }, hevn: { a: 3, b: 0, c: 8, x: 2 }, hevnDemo: { c: true } },
    haan: { log: [{ from: "a", to: "b" }, { from: "c", to: "b" }, { from: "c", to: "a", demo: true }] },
  };
  const m = buildModel(db);
  assert.deepEqual(m.fartMatrix, { a: { b: 6, c: 1 }, b: { a: 2 }, c: { b: 1 } });
  assert.deepEqual(m.fartsGiven.map((x) => [x.id, x.v]), [["a", 7], ["b", 2], ["c", 1]]);
  assert.deepEqual(m.fartsGot.map((x) => [x.id, x.v]), [["b", 7], ["a", 2], ["c", 1]]);
  assert.deepEqual(m.fartsRevenge.map((x) => [x.id, x.v]), [["a", 3]], "hævnprutter uden demo og fremmede");
});

test("rage quits: Bus Knud starter som nummer 1, og dubletter tæller ikke", () => {
  const db = {
    group: { members: { u1: { n: "Jeppe" }, u2: { n: "Nick" } } },
    friends: { u1: char(20), u2: char(30) },
    ragequit: { log: [
      { id: "u2-100", friend: "u2", t: 100, dt: 30, killer: "Hogger" },
      { id: "u2-100", friend: "u2", t: 100, dt: 30, killer: "Hogger" },
      { id: "u2-500", friend: "u2", t: 500, dt: 12, killer: "Ukendt" },
      { id: "demo-Q-1", friend: "u2", t: 600, dt: 5, demo: true },
      { id: "u1-300", friend: "u1", t: 300, dt: 80, killer: "Omgivelserne" },
    ] },
  };
  const m = buildModel(db);
  assert.equal(m.rageQuits.length, 3);
  assert.equal(m.rageBoard[0].id, "u1");
  assert.equal(m.rageBoard[0].total, 51);
  assert.equal(m.rageBoard[0].bonus, 50);
  assert.equal(m.rageBoard[0].last?.killer, "tyngdekraften");
  assert.deepEqual([m.rageBoard[1].total, m.rageBoard[1].fastest, m.rageBoard[1].last?.killer], [2, 12, ""]);
});

test("rage quits: ingen data fra ældre versioner", () => {
  const m = buildModel({ group: { members: { a: { n: "Jeppe" } } }, friends: { a: char(5) } });
  assert.equal(m.rageQuits.length, 0);
  assert.equal(m.rageBoard[0].total, 50);
});

test("skam-duel flytter Skammens hat og tæller i hattens tid (v0.42)", () => {
  const db = {
    group: { members: { a: { n: "A" }, b: { n: "B" }, c: { n: "C" } } },
    friends: { a: ven("MAGE", 20, 0), b: ven("ROGUE", 21, 0), c: ven("PRIEST", 22, 0) },
    // A dør ved 100; B taber en skam-duel til A ved 400; C siger nej til B ved 700; demo og ødelagte tæller ikke
    events: [{ friend: "a", time: 100 }],
    hatDuels: {
      b: [{ id: "x1", from: "a", why: "duel", t: 400, zone: "Westfall" }, { id: "x2", from: "b", why: "duel", t: 900 }],
      c: [{ id: "x3", from: "b", why: "nej", t: 700 }, { id: "x4", from: "a", why: "duel", t: 950, demo: true },
        { id: "x5", from: "a", why: "vandt", t: 960 }, { id: "x6", from: "zz", why: "duel", t: 970 }],
    },
  };
  const m = buildModel(db, { now: 1000 });
  assert.equal(m.hat?.id, "c");
  assert.equal(m.hat?.duel?.why, "nej");
  assert.equal(m.hat?.duel?.from, "b");
  assert.equal(m.hat?.death, null);
  assert.deepEqual(m.hat?.before.map((h) => h.id), ["b", "a"]);
  assert.equal(m.hatDuels.length, 2, "kun gyldige skam-dueller (x2 er fra sig selv, x4 demo, x5 og x6 ugyldige)");
  const sec = (id: string) => m.hatStats.find((h) => h.id === id)!.secs;
  assert.equal(sec("a"), 300);
  assert.equal(sec("b"), 300);
  assert.equal(sec("c"), 300);
});

test("anonym sladder: nyeste først, uden demo, dubletter og tomme (v0.41)", () => {
  const db = {
    group: { members: { a: { n: "A" } } },
    friends: { a: ven("MAGE", 20, 0) },
    rygte: { list: [
      { id: "aa01", t: 100, text: "Første rygte" },
      { id: "aa02", t: 300, text: "Nyeste |cffff0000rygte" },
      { id: "aa02", t: 300, text: "Nyeste |cffff0000rygte" },
      { id: "aa03", t: 200, text: "Demo", demo: true },
      { id: "aa04", t: 250, text: "   " },
      { id: "aa05", text: "uden tid" },
    ] },
  };
  const m = buildModel(db);
  assert.deepEqual(m.rumors, [{ t: 300, text: "Nyeste /cffff0000rygte" }, { t: 100, text: "Første rygte" }]);
  assert.equal(JSON.stringify(m.rumors).includes("from"), false);
});

test("dødsfald efter type, og Ankh/Soulstone flytter ikke hatten (v0.43)", () => {
  const db = {
    group: { members: { a: { n: "A" }, b: { n: "B" } } },
    friends: { a: ven("MAGE", 70, 10 * 3600), b: ven("SHAMAN", 70, 10 * 3600) },
    events: [
      { friend: "a", time: 100, zone: "Karazhan", killer: "Moroes" },                       // gammel raid-død (gættet)
      { friend: "a", time: 200, zone: "Westfall", killer: "Hogger", inst: "party" },        // inst vinder over zonen
      { friend: "b", time: 300, zone: "Warsong Gulch", killer: "Zugzug", inst: "pvp" },     // BG = PvP
      { friend: "b", time: 400, zone: "Westfall", killer: "Omgivelserne", ability: "Fald" },
      { friend: "a", time: 500, zone: "Nagrand", killer: "Clefthoof" },
      { friend: "b", time: 600, zone: "Black Temple", killer: "Supremus", inst: "raid", back: "ankh" },
      { friend: "a", time: 700, zone: "Nagrand", killer: "Clefthoof", back: "nonsens" },
    ],
  };
  const m = buildModel(db, { now: 1000 });
  const cats = Object.fromEntries(m.deaths.map((d) => [d.time, d.cat]));
  assert.deepEqual(cats, { 100: "raid", 200: "dungeon", 300: "pvp", 400: "env", 500: "world", 600: "raid", 700: "world" });
  assert.deepEqual(m.deathCounts, { raid: 2, dungeon: 1, pvp: 1, world: 2, env: 1, back: 1 });
  assert.equal(m.deaths.find((d) => d.time === 600)?.back, "ankh");
  assert.equal(m.deaths.find((d) => d.time === 700)?.back, null, "ukendt værdi ignoreres");
  // B's seneste død var med Ankh, så A (død ved 700) har hatten; B's Ankh-død tæller stadig som død
  assert.equal(m.hat?.id, "a");
  assert.equal(m.byId.b.deaths, 3);
  const hb = m.hatStats.find((h) => h.id === "b")!;
  assert.equal(hb.secs, 200, "B bar hatten fra 300 til 500, ikke efter Ankh-døden ved 600");
});
