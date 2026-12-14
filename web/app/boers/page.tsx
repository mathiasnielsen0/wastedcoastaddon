// Guld-børsen: alt om bandens guld. Kurser (fra guldgrafen), regnskaber pr. kategori (addonets
// Guld-børs fra v0.40), guild bank og repair. Regnes ud i lib/boers.ts.
import type { Metadata } from "next";
import type { ReactNode } from "react";
import { Header } from "@/components/Site";
import { GoldChart, HBars, Sparkline, Who } from "@/components/ui";
import { buildBoers, IN_NAMES, OUT_NAMES, type Ledger, type Quote } from "@/lib/boers";
import type { Model } from "@/lib/model";
import { load } from "@/lib/load";
import { ago, fmt, goldOf } from "@/lib/format";

export const dynamic = "force-dynamic";
export const metadata: Metadata = { title: "Guld-børsen · Skammens Hat" };

// Guld; under 1 guld vises som sølv, så små beløb ikke bliver "0 g"
const g = (c: number) => (c > 0 && c < 10000 ? `${Math.round(c / 100)} s` : `${fmt(goldOf(c))} g`);
const z = (c: number) => (c ? g(c) : "–");
// Med fortegn; under 1 guld vises som sølv, så små bevægelser ikke bliver "0 g"
const signed = (c: number | null) => {
  if (c === null) return "–";
  const a = Math.abs(c);
  const s = a < 10000 ? `${Math.round(a / 100)} s` : g(a);
  return c > 0 ? `+${s}` : c < 0 ? `−${s}` : "0";
};
const cls = (c: number | null) => (c === null || c === 0 ? undefined : c > 0 ? "up" : "down");
const dayName = (d: number) => new Date(d * 86400000).toLocaleDateString("da-DK", { weekday: "short", day: "numeric", month: "short", timeZone: "UTC" });

function Ticker({ m, quotes }: { m: Model; quotes: Quote[] }) {
  const items = [...quotes].sort((a, b) => b.now - a.now);
  return (
    <div className="ticker" aria-label="Kurserne lige nu">
      {items.map((q) => (
        <span key={q.id} className="tick">
          <Who m={m} id={q.id} /> <b>{g(q.now)}</b>{" "}
          <span className={cls(q.d1)} title="Ændring det seneste døgn">{q.d1 ? (q.d1 > 0 ? "▲ " : "▼ ") : ""}{signed(q.d1)}</span>
        </span>
      ))}
    </div>
  );
}

function Quotes({ m, quotes }: { m: Model; quotes: Quote[] }) {
  const rows = [...quotes].sort((a, b) => b.now - a.now);
  return (
    <section id="kurser">
      <h2>Kurslisten <small>Guld på alle karakterer, målt af addonet. Holder du musen over et tal, står forklaringen der</small></h2>
      <div className="tablewrap">
        <table className="boers">
          <thead>
            <tr>
              <th>Ven</th><th>Guld nu</th><th className="spark-h">Kurs</th><th>24 t</th><th>7 dage</th><th>30 dage</th>
              <th title="Det højeste, vennen har haft på én gang">Rekord</th>
              <th title="Største fald fra en top til en senere bund">Største fald</th>
              <th title="Største stigning på én dag (dansk tid)">Bedste dag</th>
              <th title="Største fald på én dag (dansk tid)">Værste dag</th>
              <th title="Dage hvor guldet steg / faldt">Dage op/ned</th>
            </tr>
          </thead>
          <tbody>
            {rows.map((q, i) => (
              <tr key={q.id}>
                <td><span className="rank">{i + 1}</span><Who m={m} id={q.id} /></td>
                <td><b>{g(q.now)}</b></td>
                <td className="spark-c">{q.hist.length > 1 ? <Sparkline hist={q.hist} label={`${m.byId[q.id]?.name}s guld over tid`} /> : "–"}</td>
                <td className={cls(q.d1)}>{signed(q.d1)}</td>
                <td className={cls(q.d7)}>{signed(q.d7)}</td>
                <td className={cls(q.d30)} title={q.pct30 !== null ? `${q.pct30 > 0 ? "+" : ""}${q.pct30} %` : undefined}>{signed(q.d30)}</td>
                <td title={q.athT ? `Sat ${ago(q.athT, m.now)}` : undefined}>{g(q.ath)}</td>
                <td className={q.drawdown ? "down" : undefined}>{q.drawdown ? `−${g(q.drawdown)}` : "–"}</td>
                <td className="up" title={q.bestDay ? dayName(q.bestDay.day) : undefined}>{q.bestDay ? signed(q.bestDay.v) : "–"}</td>
                <td className="down" title={q.worstDay ? dayName(q.worstDay.day) : undefined}>{q.worstDay ? signed(q.worstDay.v) : "–"}</td>
                <td>{q.upDays}/{q.downDays}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </section>
  );
}

type Award = { title: string; id: string; value: string; sub?: string };
function pick<T extends { id: string }>(rows: T[], f: (x: T) => number | null | undefined, min = 0): [T, number] | null {
  let best: [T, number] | null = null;
  for (const r of rows) {
    const v = f(r);
    if (v !== null && v !== undefined && v > min && (!best || v > best[1])) best = [r, v];
  }
  return best;
}

function Awards({ m, b }: { m: Model; b: ReturnType<typeof buildBoers> }) {
  const a: Award[] = [];
  const add = (title: string, hit: [{ id: string }, number] | null, value: (v: number) => string, sub?: string) => {
    if (hit) a.push({ title, id: hit[0].id, value: value(hit[1]), sub });
  };
  const q = b.quotes;
  const L = Object.entries(b.ledgers).map(([id, l]) => ({ id, ...l }));
  add("Rigmanden", pick(q, (x) => x.now), g, "mest guld lige nu");
  add("Fattigrøven", pick(q, (x) => (q.length > 1 ? 1e15 - x.now : null)), (v) => g(1e15 - v), "mindst guld lige nu");
  add("Dagens raket", pick(q, (x) => x.d1), signed, "mest tjent det seneste døgn");
  add("Ugens raket", pick(q, (x) => x.d7), signed, "mest tjent de seneste 7 dage");
  add("Ugens krak", pick(q, (x) => (x.d7 === null ? null : -x.d7)), (v) => signed(-v), "mest tabt de seneste 7 dage");
  add("Jackpot-dagen", pick(q, (x) => x.bestDay?.v), signed, "største stigning på én dag");
  add("Sort mandag", pick(q, (x) => (x.worstDay ? -x.worstDay.v : null)), (v) => signed(-v), "største fald på én dag");
  add("Boblen bristede", pick(q, (x) => x.drawdown), (v) => `−${g(v)}`, "største fald fra en top");
  add("Børshajen", pick(L, (x) => x.net), signed, "bedste netto (tjent minus brugt)");
  add("Ødelandet", pick(L, (x) => x.outSum), g, "har brugt mest i alt");
  add("Timelønnen", pick(L, (x) => x.perHour), (v) => `${g(v)}/t`, "tjent pr. time spillet");
  add("Lootgoblinen", pick(L, (x) => x.inc.loot), g, "mest guld fra loot");
  add("AH-baronen", pick(L, (x) => x.inc.ah), g, "mest tjent på auktionshuset");
  add("Questmaskinen", pick(L, (x) => x.inc.quest), g, "mest guld fra quests");
  add("Skraldekongen", pick(L, (x) => x.inc.sell), g, "mest solgt hos vendor");
  add("Rustbunken", pick(b.banks, (x) => x.rep), g, "mest brugt på repair");
  add("Flyvebjørnen", pick(L, (x) => x.out.taxi), g, "mest brugt på fly");
  add("Den evige elev", pick(L, (x) => x.out.train), g, "mest brugt på træning");
  add("Shopaholic", pick(L, (x) => x.out.buy), g, "mest købt hos vendor");
  add("Bankrøveren", pick(b.banks, (x) => x.wg - x.dg), (v) => `−${g(v)}`, "har taget mest ud af guild banken i forhold til, hvad der er lagt ind");
  add("Største gevinst", pick(L, (x) => x.bigIn?.v), g, "største enkelte indtægt");
  add("Dyreste øjeblik", pick(L, (x) => x.bigOut?.v), g, "største enkelte udgift");
  if (!a.length) return null;
  return (
    <section id="titler">
      <h2>Børsens titler</h2>
      <div className="awards">
        {a.map((x) => (
          <div className="award" key={x.title}>
            <div className="t">{x.title}</div>
            <div className="w"><Who m={m} id={x.id} /> <b>{x.value}</b></div>
            {x.sub && <div className="s">{x.sub}</div>}
          </div>
        ))}
      </div>
    </section>
  );
}

function catLine(l: Ledger, dir: "inc" | "out") {
  const names = dir === "inc" ? IN_NAMES : OUT_NAMES;
  const top = Object.entries(l[dir]).sort((a, b) => b[1] - a[1])[0];
  return top ? `${names[top[0]]} (${Math.round((top[1] / (dir === "inc" ? l.incSum : l.outSum)) * 100)} %)` : "–";
}

function Ledgers({ m, b }: { m: Model; b: ReturnType<typeof buildBoers> }) {
  const rows = Object.entries(b.ledgers).sort((x, y) => y[1].net - x[1].net);
  const bars = (src: Record<string, number>, names: Record<string, string>) =>
    Object.entries(src).sort((x, y) => y[1] - x[1]).map(([k, v]) => ({ label: names[k] || k, v }));
  const missing = m.people.filter((p) => !b.ledgers[p.id]);
  return (
    <section id="regnskab">
      <h2>Regnskabet <small>Hvor kommer guldet fra, og hvor bliver det af?</small></h2>
      {rows.length ? (
        <>
          <div className="tablewrap">
            <table className="boers">
              <thead>
                <tr>
                  <th>Ven</th><th>Tjent</th><th>Brugt</th><th>Netto</th><th title="Tjent ÷ timer spillet siden målingen startede">Pr. time</th>
                  <th>Største kilde</th><th>Største udgift</th><th>Største indtægt</th><th>Målt siden</th>
                </tr>
              </thead>
              <tbody>
                {rows.map(([id, l], i) => (
                  <tr key={id} title={[
                    ...Object.entries(l.inc).map(([k, v]) => `${IN_NAMES[k]}: +${g(v)}`),
                    ...Object.entries(l.out).map(([k, v]) => `${OUT_NAMES[k]}: −${g(v)}`)].join("\n")}>
                    <td><span className="rank">{i + 1}</span><Who m={m} id={id} /></td>
                    <td className="up">+{g(l.incSum)}</td>
                    <td className="down">−{g(l.outSum)}</td>
                    <td className={cls(l.net)}><b>{signed(l.net)}</b></td>
                    <td>{l.perHour !== null ? `${g(l.perHour)}/t` : "–"}</td>
                    <td>{catLine(l, "inc")}</td>
                    <td>{catLine(l, "out")}</td>
                    <td>{l.bigIn ? `${g(l.bigIn.v)} (${IN_NAMES[l.bigIn.k]})` : "–"}</td>
                    <td>{new Date(l.since * 1000).toLocaleDateString("da-DK", { day: "numeric", month: "short", timeZone: "Europe/Copenhagen" })}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          <div className="cols two">
            <div className="col"><h3 className="sub-h">Bandens indtægter</h3><HBars items={bars(b.gangIn, IN_NAMES)} unit={(v) => g(v)} /></div>
            <div className="col"><h3 className="sub-h">Bandens udgifter</h3><HBars items={bars(b.gangOut, OUT_NAMES)} unit={(v) => g(v)} /></div>
          </div>
        </>
      ) : (
        <p className="note">Ingen regnskaber endnu. De kommer, når vennerne har addon-version 0.40 og bruger eller tjener guld.</p>
      )}
      {rows.length > 0 && missing.length > 0 && (
        <p className="note">Mangler endnu: {missing.map((p, i) => <span key={p.id}>{i ? ", " : ""}<Who m={m} id={p.id} /></span>)} (kræver addon-version 0.40).</p>
      )}
      <p className="note">
        Addonet sorterer hver pengebevægelse efter, hvad du havde åbent: vendor (salg, køb og repair), trainer, flykort,
        auktionshuset, posten (penge fra et AH-salg tæller som auktionshuset), handel og guild bank. Loot-vinduet og delt loot i
        gruppen er loot, og en afleveret quest er quests. Resten er <b>andet</b>. Guld, du sender til dine egne alts med posten,
        tæller både som udgift og indtægt.
      </p>
    </section>
  );
}

function Bank({ m, b }: { m: Model; b: ReturnType<typeof buildBoers> }) {
  if (!b.banks.length) return null;
  const rows = [...b.banks].sort((x, y) => y.rep - x.rep);
  return (
    <section id="bank">
      <h2>Guild bank og repair <small>Målt af addonet siden version 0.11</small></h2>
      <div className="tablewrap">
        <table className="boers">
          <thead>
            <tr><th>Ven</th><th>Lagt i banken</th><th>Taget fra banken</th><th>Netto for banken</th><th>Repair</th><th>Betalt af guilden</th><th>Reparationer</th><th>Største regning</th></tr>
          </thead>
          <tbody>
            {rows.map((r) => (
              <tr key={r.id}>
                <td><Who m={m} id={r.id} /></td>
                <td>{z(r.dg)}</td>
                <td>{z(r.wg)}</td>
                <td className={cls(r.dg - r.wg)}>{r.dg || r.wg ? signed(r.dg - r.wg) : "–"}</td>
                <td>{z(r.rep)}</td>
                <td>{z(r.grep)}</td>
                <td>{r.nrep}</td>
                <td>{z(r.maxrep)}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </section>
  );
}

function Stat({ n, l, c }: { n: ReactNode; l: string; c?: string }) {
  return <div className="total"><div className={c ? `n ${c}` : "n"}>{n}</div><div className="l">{l}</div></div>;
}

export default async function Page({ searchParams }: { searchParams: Promise<{ v?: string }> }) {
  const { v } = await searchParams;
  const { meta, m, db, error } = await load(v);
  if (!m || !meta) return <div className="wrap"><Header current={meta?.flavor} /><p className="loading">{error}</p></div>;
  const b = buildBoers(db, m);
  const total = b.quotes.reduce((s, q) => s + q.now, 0);
  const sum = (f: (q: Quote) => number | null) => b.quotes.reduce((s, q) => s + (f(q) ?? 0), 0);
  const d1 = sum((q) => q.d1), d7 = sum((q) => q.d7);
  const inc = Object.values(b.ledgers).reduce((s, l) => s + l.incSum, 0);
  const out = Object.values(b.ledgers).reduce((s, l) => s + l.outSum, 0);
  return (
    <div className="wrap">
      <Header current={meta.flavor} meta={meta} />
      <div className="boers-hero">
        <div className="eyebrow">Guld-børsen</div>
        <h1>{g(total)}</h1>
        <p>Så meget guld har banden tilsammen lige nu.</p>
      </div>
      {b.quotes.length > 0 && <Ticker m={m} quotes={b.quotes} />}
      <div className="totals">
        <Stat n={signed(d1)} l="Det seneste døgn" c={cls(d1)} />
        <Stat n={signed(d7)} l="De seneste 7 dage" c={cls(d7)} />
        <Stat n={inc ? g(inc) : "–"} l="Tjent (målt)" />
        <Stat n={out ? g(out) : "–"} l="Brugt (målt)" />
        <Stat n={b.banks.length ? g(b.banks.reduce((s, r) => s + r.rep, 0)) : "–"} l="Brugt på repair" />
      </div>
      {b.gang.length > 1 && (
        <section id="graf">
          <h2>Bandens guld over tid <small>Summen af alles karakterer</small></h2>
          <GoldChart hist={b.gang} />
        </section>
      )}
      <Awards m={m} b={b} />
      {b.quotes.length > 0 && <Quotes m={m} quotes={b.quotes} />}
      <Ledgers m={m} b={b} />
      <Bank m={m} b={b} />
      <footer>Data kommer fra WC4ever-addonet og opdateres, når nogen logger ud eller skriver /reload.</footer>
    </div>
  );
}
