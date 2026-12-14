// En vens egen side: alle karakterer, dødsfald, loot, guldgraf, kalender, dueller og trofæer.
import Link from "next/link";
import { notFound } from "next/navigation";
import type { Metadata } from "next";
import { Header, NeedRec } from "@/components/Site";
import { DayCell, DeathTags, GoldChart, HBars, HeatLegend, Who, deathCatBars } from "@/components/ui";
import { CLASS_NAMES, countDeaths, type Bar, type Model, type Person } from "@/lib/model";
import { load } from "@/lib/load";
import { ago, dur, fmt, goldOf, hrs } from "@/lib/format";

export const dynamic = "force-dynamic";

type Props = { params: Promise<{ id: string }>; searchParams: Promise<{ v?: string }> };

export async function generateMetadata({ params, searchParams }: Props): Promise<Metadata> {
  const [{ id }, { v }] = await Promise.all([params, searchParams]);
  const { m } = await load(v);
  const p = m?.byId[decodeURIComponent(id)];
  return { title: p ? `${p.name} · Skammens Hat` : "Skammens Hat" };
}

const WEEKS = 26;

function Calendar({ m, p }: { m: Model; p: Person }) {
  const days = m.playedDays[p.id] || {};
  // Kolonner er uger (mandag øverst), den sidste kolonne er denne uge
  const monday = m.today - ((m.today + 3) % 7);
  const first = monday - (WEEKS - 1) * 7;
  const weeks = Array.from({ length: WEEKS }, (_, w) => Array.from({ length: 7 }, (_, d) => first + w * 7 + d));
  const measuredFrom = Math.min(...Object.keys(days).map(Number));
  const inRange = Object.entries(days).filter(([d]) => Number(d) >= first && Number(d) <= m.today);
  const total = inRange.reduce((s, [, v]) => s + v, 0);
  const played = inRange.filter(([, v]) => v > 0).length;
  const best = inRange.reduce((b, [d, v]) => (v > b[1] ? [Number(d), v] : b), [0, 0]);
  // Længste stræk af dage i træk med spil (til og med i dag eller i går)
  let streak = 0, longest = 0, run = 0;
  for (let d = first; d <= m.today; d++) {
    run = days[d] ? run + 1 : 0;
    longest = Math.max(longest, run);
  }
  for (let d = days[m.today] ? m.today : m.today - 1; days[d]; d--) streak++;
  if (!Object.keys(days).length) return <p className="note">Ingen målinger af spilletid pr. dag endnu (kræver addon-version 0.31 eller nyere).</p>;
  return (
    <>
      <div className="calendar" role="img" aria-label={`Timer spillet pr. dag, de seneste ${WEEKS} uger`}>
        <span className="wd"><i>Man</i><i /><i>Ons</i><i /><i>Fre</i><i /><i>Søn</i></span>
        {weeks.map((w) => (
          <span className="wk" key={w[0]}>{w.map((d) => (d > m.today ? <i key={d} className="future" /> : <DayCell key={d} day={d} sec={days[d] || 0} unmeasured={d < measuredFrom} />))}</span>
        ))}
      </div>
      <HeatLegend />
      <div className="facts">
        <div><b>{hrs(total)}</b>timer målt siden {new Date(Math.max(first, measuredFrom) * 86400000).toLocaleDateString("da-DK", { day: "numeric", month: "short", timeZone: "UTC" })}</div>
        <div><b>{fmt(p.played / 3600)}</b>timer i alt (/played)</div>
        <div><b>{played}</b>dage med spil</div>
        <div><b>{best[1] ? hrs(best[1]) : "0"}</b>timer på den største dag</div>
        <div><b>{longest}</b>dage i træk (rekord)</div>
        <div><b>{streak}</b>dage i træk lige nu</div>
      </div>
    </>
  );
}

function Duels({ m, p }: { m: Model; p: Person }) {
  const vs = m.people.filter((q) => q.id !== p.id)
    .map((q) => ({ q, w: m.duelWins[p.id]?.[q.id] || 0, l: m.duelWins[q.id]?.[p.id] || 0 }))
    .filter((x) => x.w || x.l).sort((a, b) => b.w + b.l - (a.w + a.l));
  const o = m.duelOther[p.id];
  if (!vs.length && !o) return <p className="note">Ingen dueller endnu.</p>;
  return (
    <ul className="feed">
      {vs.map(({ q, w, l }) => (
        <li key={q.id}>
          <span className="what">Mod <Who m={m} id={q.id} /></span>
          <span className={w > l ? "when win" : w < l ? "when loss" : "when"}>{w}–{l}</span>
        </li>
      ))}
      {o && <li><span className="what">Mod fremmede</span><span className={o.w > o.l ? "when win" : o.w < o.l ? "when loss" : "when"}>{o.w}–{o.l}</span></li>}
    </ul>
  );
}

export default async function VenPage({ params, searchParams }: Props) {
  const [{ id: rawId }, { v }] = await Promise.all([params, searchParams]);
  const { meta, m, error } = await load(v);
  if (!m || !meta) return <div className="wrap"><Header /><p className="loading">{error}</p></div>;
  const id = decodeURIComponent(rawId);
  const p = m.byId[id];
  if (!p) notFound();

  const deaths = m.deaths.filter((d) => d.who === id);
  const loot = m.loot.filter((l) => l.who === id);
  const hs = m.hatStats.find((h) => h.id === id);
  const wearing = m.hat?.id === id;
  const killers: Record<string, number> = {};
  for (const d of deaths) if (d.killer) killers[d.killer] = (killers[d.killer] || 0) + 1;
  const nemesis: Bar[] = Object.entries(killers).map(([label, v]) => ({ label, v })).sort((a, b) => b.v - a.v).slice(0, 5);
  const zones: Record<string, number> = {};
  for (const d of deaths) if (d.zone) zones[d.zone] = (zones[d.zone] || 0) + 1;
  const deadly: Bar[] = Object.entries(zones).map(([label, v]) => ({ label, v })).sort((a, b) => b.v - a.v).slice(0, 5);
  const q = (n: number) => `q${Math.max(2, Math.min(5, n || 2))}`;
  const c = p.main;
  const stat = (n: string | number, l: string, cls?: string) => <div className={cls} key={l}><b>{n}</b>{l}</div>;

  return (
    <div className="wrap">
      <Header current={meta.flavor} meta={meta} />
      <p className="back"><Link href={`/?v=${encodeURIComponent(meta.flavor)}`}>← Til banden</Link></p>

      <div className={wearing ? "venhead has-hat" : "venhead"}>
        {wearing && <img src="/skammens-hat.png" alt="Bærer Skammens hat" title="Bærer Skammens hat lige nu" />}
        <div>
          <h1 style={{ color: p.color }}>{p.name}</h1>
          <p>
            <b>{[c.name, c.surname].filter(Boolean).join(" ")}</b>, level {c.level || "?"} {CLASS_NAMES[c.class || ""] || c.class}
            {c.zone ? ` i ${c.zone}` : ""} · sidst set {ago(p.seen)}
            {wearing && <> · <span className="hatnow">bærer Skammens hat</span></>}
          </p>
        </div>
      </div>

      <div className="venstats">
        {stat(p.deaths, p.pvp ? `døde (${p.pvp} PvP)` : "døde", "d")}
        {stat(p.played >= 3600 ? (p.deaths / (p.played / 36000)).toFixed(1).replace(".", ",") : "–", "døde pr. 10 timer")}
        {stat(fmt(p.played / 3600), "timer spillet")}
        {stat(fmt(goldOf(p.gold)), "guld")}
        {stat(p.loot, `loot (${p.epics} epic)`)}
        {stat(p.bosses, "bosser")}
        {stat(p.clears, "clears")}
        {stat(p.wipes, "wipes")}
        {stat(p.pts, "trofæpoint")}
        {stat(hs?.index ?? "–", "skam-indeks")}
        {stat(hs?.times ?? 0, `gange med hatten${hs?.secs ? ` (${dur(hs.secs)})` : ""}`)}
      </div>
      {p.needRec && <div className="vensub"><NeedRec rec={p.needRec} loss={p.needLoss} /></div>}

      <section>
        <h2>Karakterer <small>{p.chars.length}</small></h2>
        <div className="tablewrap">
          <table>
            <thead><tr><th>Karakter</th><th>Klasse</th><th>Level</th><th>Zone</th><th>Sidst set</th></tr></thead>
            <tbody>
              {p.chars.map((ch) => (
                <tr key={ch.key}>
                  <td><b>{[ch.name, ch.surname].filter(Boolean).join(" ")}</b></td>
                  <td>{CLASS_NAMES[ch.class || ""] || ch.class || "?"}</td>
                  <td>{ch.level || "?"}{ch.level && ch.xp ? <span className="xp"> {Math.round(ch.xp)}%</span> : null}</td>
                  <td>{ch.zone || "–"}</td>
                  <td>{ago(ch.seen)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>

      {p.next.length > 0 && (
        <section>
          <h2>Tæt på næste trofæ</h2>
          <ul className="progress">
            {p.next.map((t) => (
              <li key={t.id} title={t.desc}>
                <span className="n"><b>{t.name}</b> <small>{t.desc}</small></span>
                <span className="t"><i style={{ width: `${Math.min(100, (100 * t.cur) / t.goal).toFixed(1)}%` }} /></span>
                <span className="v">{fmt(t.cur)}/{fmt(t.goal)}</span>
              </li>
            ))}
          </ul>
        </section>
      )}

      {p.goldHist.length > 1 && (
        <section>
          <h2>Guld over tid <small>Alle karakterer tilsammen</small></h2>
          <GoldChart hist={p.goldHist} />
        </section>
      )}

      <section>
        <h2>No-lifer-kalenderen <small>Timer spillet pr. dag</small></h2>
        <Calendar m={m} p={p} />
      </section>

      <section className="cols">
        <div className="col">
          <h2>Kirkegården <small>{deaths.length} døde</small></h2>
          <ul className="feed scroll">
            {deaths.map((d, i) => (
              <li key={i}>
                <span className="what">{d.killer ? `Døde til ${d.killer}` : "Døde"}<DeathTags d={d} /></span>
                <span className="when">{ago(d.time)}</span>
                <span className="sub">{d.char}, level {d.level}{d.zone && ` · ${d.zone}`}</span>
              </li>
            ))}
            {!deaths.length && <li>Ingen døde endnu. Mistænkeligt.</li>}
          </ul>
          {deaths.length > 0 && <div className="minor"><h3>Dødsfald efter type</h3><HBars items={deathCatBars(countDeaths(deaths))} unit={(v) => `${v}×`} /></div>}
          {nemesis.length > 0 && <div className="minor"><h3>Ærkefjender</h3><HBars items={nemesis} unit={(v) => `${v}×`} /></div>}
          {deadly.length > 0 && <div className="minor"><h3>Farligste steder</h3><HBars items={deadly} unit={(v) => `${v}×`} /></div>}
        </div>
        <div className="col">
          <h2>Loot <small>{loot.length}</small></h2>
          <ul className="feed scroll">
            {loot.map((l, i) => (
              <li key={i}>
                <span className="what"><span className={q(l.quality)}>[{l.name}]</span></span>
                <span className="when">{ago(l.time)}</span>
                <span className="sub">{l.how && <><span className="how">{l.how}</span> · </>}{l.zone}</span>
              </li>
            ))}
            {!loot.length && <li>Intet loot endnu.</li>}
          </ul>
        </div>
        <div className="col">
          <h2>Dueller</h2>
          <Duels m={m} p={p} />
          <div className="minor">
            <h3>Trofæer ({p.pts} p)</h3>
            <ul className="feed">
              {[...p.trophies].reverse().map((t) => (
                <li key={t.id} title={t.desc}>
                  <span className="what"><b>{t.name}</b> <small className="muted">{t.pts} p</small></span>
                  <span className="when">{ago(t.t)}</span>
                </li>
              ))}
              {!p.trophies.length && <li>Ingen endnu.</li>}
            </ul>
          </div>
        </div>
      </section>
      <footer>Data kommer fra WC4ever-addonet og opdateres, når nogen logger ud eller skriver /reload.</footer>
    </div>
  );
}
