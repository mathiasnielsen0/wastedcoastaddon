// Guld-børsen: guldstatistik til /boers. Bygger på guldgrafen (goldChar, alle versioner),
// addonets Guld-børs (boers/boersDay, v0.40: indtægter og udgifter pr. kategori) og guild bank &
// repair (bank, v0.11). Se docs/data.md for felterne.
/* eslint-disable @typescript-eslint/no-explicit-any */
import type { Model } from "./model";

// Dagnummer i dansk tid, som i model.ts (gentaget her, så filen kan testes uden at importere)
const DK_DATE = new Intl.DateTimeFormat("en-CA", { timeZone: "Europe/Copenhagen", year: "numeric", month: "2-digit", day: "2-digit" });
function dkDay(t: number): number {
  const [y, mo, d] = DK_DATE.format(new Date(t * 1000)).split("-").map(Number);
  return Math.floor(Date.UTC(y, mo - 1, d) / 86400000);
}

export const IN_CATS = ["loot", "quest", "sell", "ah", "mail", "trade", "gbank", "other"] as const;
export const OUT_CATS = ["repair", "buy", "train", "taxi", "ah", "mail", "trade", "gbank", "other"] as const;
export const IN_NAMES: Record<string, string> = {
  loot: "Loot", quest: "Quests", sell: "Solgt hos vendor", ah: "Auktionshuset", mail: "Post",
  trade: "Handel", gbank: "Guild bank", other: "Andet",
};
export const OUT_NAMES: Record<string, string> = {
  repair: "Repair", buy: "Købt hos vendor", train: "Træning", taxi: "Fly", ah: "Auktionshuset",
  mail: "Post og COD", trade: "Handel", gbank: "Guild bank", other: "Andet",
};

const obj = (x: any): Record<string, any> => (x && typeof x === "object" && !Array.isArray(x) ? x : {});
const num = (x: any): number => (typeof x === "number" && isFinite(x) ? x : 0);

export type Big = { v: number; k: string; t: number } | null;
export type Ledger = {
  since: number; t: number; inc: Record<string, number>; out: Record<string, number>;
  incSum: number; outSum: number; net: number; hours: number; perHour: number | null;
  bigIn: Big; bigOut: Big; days: Record<number, { i: number; o: number }>;
};
export type Quote = {
  id: string; now: number; d1: number | null; d7: number | null; d30: number | null; pct30: number | null;
  ath: number; athT: number; atl: number; drawdown: number; bestDay: { day: number; v: number } | null;
  worstDay: { day: number; v: number } | null; upDays: number; downDays: number; perHour30: number | null;
  hist: [number, number][];
};
export type BankRow = { id: string; dg: number; wg: number; rep: number; grep: number; nrep: number; maxrep: number };

// Guldet på et tidspunkt ud fra en trappe-serie (det senest kendte beløb). null før første måling.
export function valueAt(hist: [number, number][], t: number): number | null {
  let v: number | null = null;
  for (const [pt, pv] of hist) {
    if (pt > t) break;
    v = pv;
  }
  return v;
}

// Kursen for én ven: ændringer, rekorder, dage op/ned og største fald fra en top
export function quote(id: string, hist: [number, number][], now: number, playedDays: Record<number, number> = {}): Quote | null {
  if (!hist.length) return null;
  const cur = hist[hist.length - 1][1];
  const diff = (s: number) => {
    const v = valueAt(hist, now - s);
    return v === null ? null : cur - v;
  };
  let ath = 0, athT = 0, atl = Infinity, peak = 0, drawdown = 0;
  for (const [t, v] of hist) {
    if (v > ath) { ath = v; athT = t; }
    atl = Math.min(atl, v);
    peak = Math.max(peak, v);
    drawdown = Math.max(drawdown, peak - v);
  }
  // Dag for dag (dansk tid): beløbet ved dagens slutning minus dagen før. Første dag tæller ikke.
  const first = dkDay(hist[0][0]), today = dkDay(now);
  let prev: number | null = null, best: Quote["bestDay"] = null, worst: Quote["worstDay"] = null, up = 0, down = 0;
  const endOf = new Map<number, number>();
  for (const [t, v] of hist) endOf.set(dkDay(t), v);
  for (let d = first; d <= today; d++) {
    const v: number | null = endOf.has(d) ? endOf.get(d)! : prev;
    if (prev !== null && v !== null && v !== prev) {
      const ch = v - prev;
      if (ch > 0) up++; else down++;
      if (!best || ch > best.v) best = { day: d, v: ch };
      if (!worst || ch < worst.v) worst = { day: d, v: ch };
    }
    prev = v;
  }
  const d30 = diff(30 * 86400);
  const base30 = valueAt(hist, now - 30 * 86400);
  let secs30 = 0;
  for (const [d, s] of Object.entries(playedDays)) if (Number(d) > today - 30) secs30 += s;
  return {
    id, now: cur, d1: diff(86400), d7: diff(7 * 86400), d30, pct30: base30 ? Math.round(((cur - base30) / base30) * 100) : null,
    ath, athT, atl: atl === Infinity ? 0 : atl, drawdown, bestDay: best, worstDay: worst && worst.v < 0 ? worst : null,
    upDays: up, downDays: down, perHour30: d30 !== null && secs30 >= 3600 ? d30 / (secs30 / 3600) : null, hist,
  };
}

function cats(src: any, keys: readonly string[]): Record<string, number> {
  const out: Record<string, number> = {};
  for (const k of keys) {
    const v = num(obj(src)[k]);
    if (v > 0 && v < 1e13) out[k] = v;
  }
  return out;
}

function big(x: any, names: Record<string, string>): Big {
  const b = obj(x);
  return num(b.v) > 0 && names[b.k] ? { v: num(b.v), k: String(b.k), t: num(b.t) } : null;
}

// Vennens regnskab fra addonets Guld-børs (kun venner med v0.40 eller nyere)
export function ledger(raw: any, rawDays: any, playedDays: Record<number, number> = {}): Ledger | null {
  const e = obj(raw);
  if (e.demo || (!e.i && !e.o)) return null;
  const inc = cats(e.i, IN_CATS), out = cats(e.o, OUT_CATS);
  const incSum = Object.values(inc).reduce((s, v) => s + v, 0), outSum = Object.values(out).reduce((s, v) => s + v, 0);
  if (!incSum && !outSum) return null;
  const since = num(e.since) || num(e.t);
  const from = dkDay(since);
  let secs = 0;
  for (const [d, s] of Object.entries(playedDays)) if (Number(d) >= from) secs += s;
  const hours = secs / 3600;
  const days: Record<number, { i: number; o: number }> = {};
  for (const [d, row] of Object.entries(obj(rawDays))) {
    const r = obj(row);
    if (r.demo || !Number.isInteger(Number(d))) continue;
    days[Number(d)] = { i: num(r.i), o: num(r.o) };
  }
  return {
    since, t: num(e.t), inc, out, incSum, outSum, net: incSum - outSum, hours, perHour: hours >= 1 ? incSum / hours : null,
    bigIn: big(e.bi, IN_NAMES), bigOut: big(e.bo, OUT_NAMES), days,
  };
}

export function bankRow(id: string, raw: any): BankRow | null {
  const e = obj(raw);
  if (e.demo) return null;
  const r = { id, dg: num(e.dg), wg: num(e.wg), rep: num(e.rep), grep: num(e.grep), nrep: num(e.nrep), maxrep: num(e.maxrep) };
  return r.dg || r.wg || r.rep ? r : null;
}

export type Boers = ReturnType<typeof buildBoers>;

// Hele børsen: kurser for alle, regnskaber for dem med Guld-børsen, bank og repair, og bandens kategorier
export function buildBoers(db: any, m: Model) {
  const quotes: Quote[] = [];
  const ledgers: Record<string, Ledger> = {};
  const banks: BankRow[] = [];
  for (const p of m.people) {
    const q = quote(p.id, p.goldHist, m.now, m.playedDays[p.id]);
    if (q) quotes.push(q);
  }
  for (const [rawId, e] of Object.entries(obj(db?.boers))) {
    const id = m.canon(rawId);
    if (!m.byId[id]) continue;
    const l = ledger(e, obj(db?.boersDay)[rawId], m.playedDays[id]);
    if (l && (!ledgers[id] || l.t > ledgers[id].t)) ledgers[id] = l;
  }
  const seenBank = new Set<string>();
  for (const [rawId, e] of Object.entries(obj(db?.bank))) {
    const id = m.canon(rawId);
    if (!m.byId[id] || seenBank.has(id)) continue;
    const r = bankRow(id, e);
    if (r) { banks.push(r); seenBank.add(id); }
  }
  const gangIn: Record<string, number> = {}, gangOut: Record<string, number> = {};
  for (const l of Object.values(ledgers)) {
    for (const [k, v] of Object.entries(l.inc)) gangIn[k] = (gangIn[k] || 0) + v;
    for (const [k, v] of Object.entries(l.out)) gangOut[k] = (gangOut[k] || 0) + v;
  }
  // Bandens samlede guld over tid (summen af alles trapper), til den store graf
  const times = [...new Set(quotes.flatMap((q) => q.hist.map((h) => h[0])))].sort((a, b) => a - b);
  const gang: [number, number][] = [];
  for (const t of times) {
    const v = quotes.reduce((s, q) => s + (valueAt(q.hist, t) ?? q.hist[0][1]), 0);
    if (!gang.length || gang[gang.length - 1][1] !== v) gang.push([t, v]);
  }
  return { quotes, ledgers, banks, gangIn, gangOut, gang, today: dkDay(m.now) };
}
