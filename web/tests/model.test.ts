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
