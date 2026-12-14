import { test } from "node:test";
import assert from "node:assert/strict";
import { buildModel } from "../lib/model.ts";
import { buildBoers, ledger, quote, valueAt } from "../lib/boers.ts";

const G = 10000;
const NOW = Date.UTC(2026, 11, 14, 12) / 1000;
const DAY = 86400;

test("valueAt følger trappen", () => {
  const h: [number, number][] = [[100, 5], [200, 9]];
  assert.equal(valueAt(h, 50), null);
  assert.equal(valueAt(h, 150), 5);
  assert.equal(valueAt(h, 999), 9);
});

test("kursen: døgn, uge, rekord, største fald og dage op/ned", () => {
  const h: [number, number][] = [
    [NOW - 10 * DAY, 100 * G], [NOW - 8 * DAY, 300 * G], [NOW - 5 * DAY, 50 * G], [NOW - 2 * DAY, 120 * G], [NOW - 3600, 150 * G],
  ];
  const q = quote("a", h, NOW)!;
  assert.equal(q.now, 150 * G);
  assert.equal(q.d1, 30 * G);
  assert.equal(q.d7, -150 * G, "for 7 dage siden stod den på 300");
  assert.equal(q.d30, null, "ingen måling for 30 dage siden");
  assert.equal(q.ath, 300 * G);
  assert.equal(q.drawdown, 250 * G);
  assert.equal(q.bestDay!.v, 200 * G);
  assert.equal(q.worstDay!.v, -250 * G);
  assert.equal(q.upDays, 3);
  assert.equal(q.downDays, 1);
});

test("regnskabet: kategorier, netto, pr. time og demo springes over", () => {
  const today = Math.floor(NOW / DAY);
  const l = ledger({ t: NOW, since: NOW - 3 * DAY, i: { loot: 50 * G, ah: 150 * G, bogus: 9 }, o: { repair: 20 * G }, bi: { v: 100 * G, k: "ah", t: NOW } },
    { [today]: { i: 5, o: 2 } }, { [today]: 2 * 3600, [today - 30]: 99 * 3600 })!;
  assert.equal(l.incSum, 200 * G);
  assert.equal(l.net, 180 * G);
  assert.equal(l.perHour, 100 * G, "kun timer siden målingen startede");
  assert.equal(l.inc.bogus, undefined);
  assert.equal(l.bigIn!.k, "ah");
  assert.equal(ledger({ demo: true, i: { loot: 5 } }, {}), null);
});

test("buildBoers samler venner, bank og bandens graf", () => {
  const db = {
    friends: {
      a: { chars: { A: { class: "MAGE", level: 20, gold: 10 * G, seen: NOW } } },
      b: { chars: { B: { class: "ROGUE", level: 20, gold: 5 * G, seen: NOW } } },
    },
    goldChar: { a: { A: [[NOW - DAY * 2, 4 * G], [NOW - 100, 10 * G]] }, b: { B: [[NOW - DAY, 5 * G], [NOW - 50, 6 * G]] } },
    boers: { a: { t: NOW, since: NOW - DAY, i: { quest: 3 * G }, o: { taxi: G } } },
    bank: { b: { dg: G, wg: 4 * G, rep: 2 * G, nrep: 1, maxrep: 2 * G } },
  };
  const m = buildModel(db, { now: NOW });
  const b = buildBoers(db, m);
  assert.equal(b.quotes.length, 2);
  assert.equal(b.ledgers.a.net, 2 * G);
  assert.equal(b.gangIn.quest, 3 * G);
  assert.equal(b.banks[0].wg, 4 * G);
  assert.equal(b.gang[b.gang.length - 1][1], 16 * G);
});
