// Hele forsiden, tegnet på serveren ud fra modellen (lib/model.ts).
import Link from "next/link";
import RankTable from "./RankTable";
import SortCards from "./SortCards";
import { DayCell, DeathTags, HBars, HeatLegend, Sparkline, Who, deathCatBars } from "./ui";
import { CLASS_NAMES, HAT_MIN_HOURS, type Model, type Person } from "@/lib/model";
import type { Meta } from "@/lib/store";
import { ago, dur, fmt, goldOf, hrs, venHref } from "@/lib/format";

function Hero({ m }: { m: Model }) {
  if (!m.hat) {
    return (
      <div className="hero">
        <div className="hatbox"><img src="/skammens-hat.png" alt="" /></div>
        <div><div className="eyebrow">Skammens hat</div><h1>Ingen er døde endnu</h1><p>Hatten venter på den første.</p></div>
      </div>
    );
  }
  const d = m.hat.death, duel = m.hat.duel;
  const nameOf = (id: string) => m.byId[id]?.name || id;
  return (
    <div className="hero">
      <div className="hatbox"><img src="/skammens-hat.png" alt="Skammens hat" /></div>
      <div>
        <div className="eyebrow">Skammens hat bæres lige nu af</div>
        <h1><span className="who">{nameOf(m.hat.id)}</span></h1>
        {duel ? (
          <p>
            {duel.why === "nej" ? <>Sagde nej til en duel med <b>{nameOf(duel.from)}</b></> : <>Tabte en duel til <b>{nameOf(duel.from)}</b></>}
            {duel.zone && <> i <b>{duel.zone}</b></>} {ago(duel.t)} og fik hatten. Den sidder fast, til en anden dør eller taber en skam-duel.
          </p>
        ) : d && (
          <p>
            {d.char} (level {d.level}) {d.killer ? <>døde til <b>{d.killer}</b></> : "døde af ukendte årsager"}
            {d.zone && <> i <b>{d.zone}</b></>} {ago(d.time)}. Det er dødsfald nummer {m.hat.count}. Hatten sidder fast, til en anden dør.
          </p>
        )}
        {m.hat.before.length > 0 && (
          <div className="hat-hist">Før det: {m.hat.before.map((h, i) => (
            <span className={h.duel ? "chip duel" : "chip"} key={i}
              title={h.duel ? `${h.duel.why === "nej" ? "Sagde nej til en duel med" : "Tabte en duel til"} ${nameOf(h.duel.from)}, ${ago(h.t)}` : `Døde ${ago(h.t)}`}>
              {h.duel && <span aria-label="skam-duel">⚔️</span>}<Who m={m} id={h.id} />
            </span>
          ))}</div>
        )}
        {m.hatDuels.length > 0 && (
          <div className="hat-duels">
            <div className="eyebrow">Skam-dueller</div>
            <ul>
              {m.hatDuels.slice(0, 5).map((x, i) => (
                <li key={i}>
                  <Who m={m} id={x.to} /> {x.why === "nej" ? "sagde nej til en duel med" : "tabte en duel til"} <Who m={m} id={x.from} /> og fik hatten
                  <span className="when"> · {ago(x.t)}</span>
                </li>
              ))}
            </ul>
          </div>
        )}
      </div>
    </div>
  );
}

function Totals({ m }: { m: Model }) {
  const t = m.totals;
  const box = (n: number, l: string) => <div className="total" key={l}><div className="n">{fmt(n)}</div><div className="l">{l}</div></div>;
  return <div className="totals">{[box(t.levels, "Levels tilsammen"), box(t.deaths, "Dødsfald"), box(t.bosses, "Boss-kills"), box(t.hours, "Timer spillet"), box(t.gold, "Guld i alt")]}</div>;
}

// De seneste need-rolls som grønne og røde prikker, nyeste til højre
export function NeedRec({ rec, loss }: { rec: string; loss: number | null }) {
  const won = rec.split("").filter((c) => c === "V").length;
  const label = `Seneste ${rec.length} need: ${won} vundet, ${rec.length - won} tabt`;
  return (
    <div className="needrec" title={label}>
      <span>Need</span>
      <span className="dots" role="img" aria-label={label}>
        {rec.split("").map((c, i) => <i key={i} className={c === "V" ? "w" : "l"} />)}
      </span>
      <span>{won}/{rec.length}{loss !== null ? ` · ${loss}% tabt` : ""}</span>
    </div>
  );
}

export function Card({ m, p, snapT }: { m: Model; p: Person; snapT: number }) {
  const c = p.main;
  const now = Date.now() / 1000;
  const online = p.seen > 0 && snapT - p.seen < 300 && now - snapT < 1800;
  const hat = m.hat?.id === p.id;
  const xp = Math.max(0, Math.min(100, Math.round(c.xp)));
  return (
    <article className={hat ? "card has-hat" : "card"}>
      <div className="head">
        <span className={online ? "dot on" : "dot"} title={online ? "Online" : "Offline"} />
        <Link className="nm" href={venHref(p.id, m.flavor)} style={{ color: p.color }}>{p.name}</Link>
        {hat && <img src="/skammens-hat.png" alt="Bærer Skammens hat" title="Bærer Skammens hat" />}
      </div>
      <div className="char">
        <b>{[c.name, c.surname].filter(Boolean).join(" ")}</b> · {CLASS_NAMES[c.class || ""] || c.class}{c.zone ? ` · ${c.zone}` : ""}
      </div>
      <div className="lvl">
        <span>Level <b>{c.level || "?"}</b></span>
        <span className="bar" title={`${xp}% XP`}><i style={{ width: `${xp}%` }} /></span>
        <span>{xp}%</span>
      </div>
      <div className="stats">
        <div className="d"><b>{p.deaths}</b>døde{p.pvp ? ` (${p.pvp} PvP)` : ""}</div>
        <div><b>{p.loot}</b>loot</div>
        <div><b>{fmt(p.played / 3600)}</b>timer</div>
      </div>
      {p.goldHist.length > 1 && (
        <div className="spark"><Sparkline hist={p.goldHist} /><span>{fmt(goldOf(p.goldHist[p.goldHist.length - 1][1]))} g</span></div>
      )}
      {p.needRec && <NeedRec rec={p.needRec} loss={p.needLoss} />}
      <div className="seen">
        {online ? "Online nu" : `Sidst set ${ago(p.seen)}`} · {p.chars.length} karakter{p.chars.length === 1 ? "" : "er"}
      </div>
    </article>
  );
}

function Columns({ m }: { m: Model }) {
  const q = (n: number) => `q${Math.max(2, Math.min(5, n || 2))}`;
  return (
    <section className="cols">
      <div className="col">
        <h2>Kirkegården</h2>
        <ul className="feed">
          {m.deaths.slice(0, 8).map((d, i) => (
            <li key={i}>
              <span className="what"><Who m={m} id={d.who} /> døde{d.killer && ` til ${d.killer}`}<DeathTags d={d} /></span>
              <span className="when">{ago(d.time)}</span>
              <span className="sub">{d.char}, level {d.level}{d.zone && ` · ${d.zone}`}</span>
            </li>
          ))}
          {!m.deaths.length && <li>Ingen døde endnu.</li>}
        </ul>
        {m.deaths.length > 0 && (
          <div className="minor"><h3>Dødsfald efter type</h3><HBars items={deathCatBars(m.deathCounts)} unit={(v) => `${v}×`} /></div>
        )}
        {m.topKillers.length > 0 && (
          <div className="minor"><h3>Farligste fjender</h3><HBars items={m.topKillers} unit={(v) => `${v}×`} /></div>
        )}
      </div>
      <div className="col">
        <h2>Loot</h2>
        <ul className="feed">
          {m.loot.slice(0, 8).map((l, i) => (
            <li key={i}>
              <span className="what"><Who m={m} id={l.who} /> fik <span className={q(l.quality)}>[{l.name}]</span></span>
              <span className="when">{ago(l.time)}</span>
              <span className="sub">{l.how && <><span className="how">{l.how}</span> · </>}{l.zone}</span>
            </li>
          ))}
          {!m.loot.length && <li>Intet loot endnu.</li>}
        </ul>
        {m.weekPlay.length > 0 && (
          <div className="minor"><h3>Ugens nolifer (timer i denne uge)</h3>
            <HBars m={m} items={m.weekPlay.slice(0, 8)} unit={(v) => v.toFixed(1).replace(".", ",")} /></div>
        )}
      </div>
      <div className="col">
        <h2>Drillerier</h2>
        {m.gz.length > 0 && <div className="minor first"><h3>Flest &quot;Gz&quot; sagt</h3><HBars m={m} items={m.gz.slice(0, 6)} unit={fmt} /></div>}
        {m.milestones.length > 0 && (
          <div className="minor"><h3>Bandens milepæle</h3>
            <ul className="feed">
              {m.milestones.slice(0, 5).map((x) => (
                <li key={x.cat + x.goal}>
                  <span className="what">{x.name}: <b>{fmt(x.goal)}</b></span>
                  <span className="when">{ago(x.t)}</span>
                  {x.by && m.byId[x.by] && <span className="sub">Rundet af <Who m={m} id={x.by} /></span>}
                </li>
              ))}
            </ul>
          </div>
        )}
      </div>
    </section>
  );
}

// Hattens hall of shame: hvem har båret hatten mest, set i forhold til hvor meget de spiller
export function HatShame({ m }: { m: Model }) {
  const rows = m.hatStats.filter((h) => h.times > 0 || h.playShare !== null);
  if (!m.deaths.length) return null;
  const pct = (x: number) => `${Math.round(x * 100)}%`;
  return (
    <section id="hatten">
      <h2>Hattens hall of shame <small>Hvem har båret Skammens hat mest</small></h2>
      <div className="tablewrap">
        <table className="hatshame">
          <thead>
            <tr>
              <th>Ven</th><th title="Så mange gange har hatten skiftet over til vennen">Gange</th><th>Båret i alt</th><th>Længste stræk</th>
              <th>Andel af hattetiden</th><th>Andel af spilletiden</th><th title="Andel af hattetiden ÷ andel af spilletiden × 100">Skam-indeks</th>
            </tr>
          </thead>
          <tbody>
            {rows.map((h, i) => (
              <tr key={h.id} className={m.hat?.id === h.id ? "wearing" : undefined}>
                <td><span className="rank">{i + 1}</span><Who m={m} id={h.id} />{m.hat?.id === h.id && <img className="minihat" src="/skammens-hat.png" alt="Bærer hatten nu" title="Bærer hatten nu" />}</td>
                <td>{h.times}</td>
                <td>{h.secs ? dur(h.secs) : "–"}</td>
                <td>{h.longest ? dur(h.longest) : "–"}</td>
                <td>{pct(h.share)}</td>
                <td className={h.playShare === null ? "none" : undefined}>{h.playShare === null ? "–" : pct(h.playShare)}</td>
                <td className={h.index === null ? "none" : h.index > 100 ? "shame" : "clean"}>{h.index ?? "–"}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <p className="note">
        <b>Skam-indeks</b> = din andel af hattetiden ÷ din andel af bandens spilletid × 100. Den, der spiller meget, dør også mere,
        så indekset sammenligner med, hvor meget du er online. 100 betyder, at du har haft hatten præcis så længe, som din spilletid
        tilsiger. Over 100 er mere skam, end du har spillet dig til. Hatten skifter hoved, når en anden dør, og tæller også, mens du er
        offline. Venner med under {HAT_MIN_HOURS} timer spillet får intet indeks.
      </p>
    </section>
  );
}

// Rage quit-tavlen (RageQuit.lua): logget ud inden for 2 minutter efter et dødsfald
export function RageQuits({ m }: { m: Model }) {
  const rows = m.rageBoard.filter((r) => r.total > 0);
  if (!rows.length) return null;
  const king = rows[0];
  return (
    <section id="ragequit">
      <h2>Rage quit-tavlen <small>Logget ud inden for 2 minutter efter et dødsfald</small></h2>
      <div className="tablewrap">
        <table className="ragequit">
          <thead>
            <tr>
              <th>Ven</th><th>Rage quits</th><th title="Målt af addonet siden v0.38">Målt</th>
              <th title="Rage quits fra før tælleren fandtes. Kun Bus Knud har dem.">Bus Knud-bonus</th>
              <th title="Færrest sekunder fra døden til logout">Hurtigste</th><th>Seneste</th>
            </tr>
          </thead>
          <tbody>
            {rows.map((r, i) => (
              <tr key={r.id} className={r === king ? "king" : undefined}>
                <td><span className="rank">{i + 1}</span><Who m={m} id={r.id} />{r.bonus > 0 && <span className="chip bus" title="Bus Knud">🚌 Bus Knud</span>}</td>
                <td className="tot">{r.total}</td>
                <td>{r.measured}</td>
                <td className={r.bonus ? "bonus" : "none"}>{r.bonus ? `+${r.bonus}` : "–"}</td>
                <td>{r.fastest !== null ? `${r.fastest} sek.` : "–"}</td>
                <td>{r.last ? <>{r.last.killer ? `efter ${r.last.killer}` : "efter en ukendt fjende"} · {ago(r.last.t)}</> : "–"}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      {m.rageQuits.length > 0 && (
        <ul className="feed rq">
          {m.rageQuits.slice(0, 5).map((q, i) => (
            <li key={i}>
              <span className="what"><Who m={m} id={q.who} /> loggede ud {q.dt} sek. efter at være død{q.killer && ` til ${q.killer}`}</span>
              <span className="when">{ago(q.t)}</span>
              <span className="sub">{[q.char && `${q.char}, level ${q.level}`, q.zone].filter(Boolean).join(" · ")}</span>
            </li>
          ))}
        </ul>
      )}
      <p className="note">
        Et <b>rage quit</b> er at logge ud inden for 2 minutter efter at være død (en /reload tæller ikke). Addonet opdager det selv og
        fortæller banden det, næste gang synderen logger ind. <b>Bus Knud</b> har rage quittet så mange gange, før tælleren fandtes,
        at han starter med {m.rageBoard.find((r) => r.bonus)?.bonus ?? 50} i bonus. Vil du have tronen, skal du rage quitte mere end ham.
      </p>
    </section>
  );
}

// Duel-matrix: rækken er vinderen, kolonnen taberen
export function DuelMatrix({ m }: { m: Model }) {
  const ids = m.people.map((p) => p.id).filter((id) => m.duelWins[id] || m.people.some((q) => m.duelWins[q.id]?.[id]));
  if (!ids.length) return null;
  const w = (a: string, b: string) => m.duelWins[a]?.[b] || 0;
  const tot = (a: string) => ids.reduce((s, b) => [s[0] + w(a, b), s[1] + w(b, a)], [0, 0]);
  const order = [...ids].sort((a, b) => tot(b)[0] - tot(b)[1] - (tot(a)[0] - tot(a)[1]) || tot(b)[0] - tot(a)[0]);
  return (
    <section id="dueller">
      <h2>Duel-matrix <small>Rækken mod kolonnen: sejre–nederlag</small></h2>
      <div className="tablewrap">
        <table className="duels">
          <thead>
            <tr><th>Ven</th>{order.map((b) => <th key={b} className="opp"><Who m={m} id={b} /></th>)}<th>I alt</th></tr>
          </thead>
          <tbody>
            {order.map((a) => {
              const [tw, tl] = tot(a);
              return (
                <tr key={a}>
                  <td><Who m={m} id={a} /></td>
                  {order.map((b) => {
                    if (a === b) return <td key={b} className="self" aria-label="Sig selv" />;
                    const x = w(a, b), y = w(b, a);
                    if (!x && !y) return <td key={b} className="none">–</td>;
                    return <td key={b} className={x > y ? "win" : x < y ? "loss" : "tie"} title={`${m.byId[a]?.name} mod ${m.byId[b]?.name}: ${x} sejre, ${y} nederlag`}>{x}–{y}</td>;
                  })}
                  <td className="tot">{tw}–{tl}</td>
                </tr>
              );
            })}
          </tbody>
        </table>
      </div>
    </section>
  );
}

// Lugtemeteret: hvem prutter mest, hvem bliver pruttet mest på, og hvem på hvem (rækken prutter på kolonnen)
export function Lugtemeter({ m }: { m: Model }) {
  if (!m.fartsGiven.length) return null;
  const f = (a: string, b: string) => m.fartMatrix[a]?.[b] || 0;
  const ids = m.people.map((p) => p.id).filter((id) => m.fartMatrix[id] || m.people.some((q) => f(q.id, id)));
  const given = Object.fromEntries(m.fartsGiven.map((x) => [x.id, x.v]));
  const got = Object.fromEntries(m.fartsGot.map((x) => [x.id, x.v]));
  const order = [...ids].sort((a, b) => (given[b] || 0) - (given[a] || 0) || (got[b] || 0) - (got[a] || 0));
  const max = Math.max(1, ...ids.flatMap((a) => ids.map((b) => f(a, b))));
  let worst = { a: "", b: "", n: 0 };
  for (const a of ids) for (const b of ids) if (f(a, b) > worst.n) worst = { a, b, n: f(a, b) };
  return (
    <section id="lugtemeter">
      <h2>Lugtemeteret <small>Alle /fart på hinanden og prutterne fra hån-knappen</small></h2>
      <div className="lugt-top">
        <div className="minor first"><h3>Har pruttet flest gange</h3><HBars m={m} items={m.fartsGiven.slice(0, 8)} unit={fmt} /></div>
        <div className="minor first"><h3>Er blevet pruttet af flest gange</h3><HBars m={m} items={m.fartsGot.slice(0, 8)} unit={fmt} /></div>
        {m.fartsRevenge.length > 0 && (
          <div className="minor first"><h3 title="Prut tilbage på en, der har pruttet på dig inden for 2 minutter">Flest hævnprutter</h3>
            <HBars m={m} items={m.fartsRevenge.slice(0, 8)} unit={fmt} /></div>
        )}
      </div>
      <div className="tablewrap">
        <table className="duels farts">
          <thead>
            <tr><th>Prutter på</th>{order.map((b) => <th key={b} className="opp"><Who m={m} id={b} /></th>)}<th>I alt</th></tr>
          </thead>
          <tbody>
            {order.map((a) => (
              <tr key={a}>
                <td><Who m={m} id={a} /></td>
                {order.map((b) => {
                  if (a === b) return <td key={b} className="self" aria-label="Sig selv" />;
                  const n = f(a, b);
                  if (!n) return <td key={b} className="none">–</td>;
                  return <td key={b} style={{ background: `rgba(140, 190, 60, ${(0.08 + 0.42 * (n / max)).toFixed(2)})` }}
                    title={`${m.byId[a]?.name} har pruttet ${n} gange på ${m.byId[b]?.name}`}>{n}</td>;
                })}
                <td className="tot">{given[a] || 0}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      {worst.n > 1 && (
        <p className="note">Værste par: <Who m={m} id={worst.a} /> har pruttet <b>{worst.n} gange</b> på <Who m={m} id={worst.b} />.
          Rækken er den, der prutter, kolonnen den, der må holde sig for næsen.</p>
      )}
    </section>
  );
}

// Anonym sladder: rygter, vennerne selv har skrevet i addonet (/wc4ever rygte). Ingen afsender, heller ikke i data.
export function Sladder({ m }: { m: Model }) {
  if (!m.rumors.length) return null;
  return (
    <section id="sladder">
      <h2>Anonym sladder <small>Skrevet af en af jer. Ingen ved hvem. Skriv selv med /wc4ever rygte</small></h2>
      <ul className="feed sladder">
        {m.rumors.slice(0, 12).map((r, i) => (
          <li key={i}>
            <span className="what">»{r.text}«</span>
            <span className="when">{ago(r.t)}</span>
          </li>
        ))}
      </ul>
    </section>
  );
}

// No-lifer-kalenderen: timer spillet pr. dag, én række pr. ven. Addonet har kun målt spilletid
// pr. dag siden v0.31, så kalenderen starter ved den første måling, og dage før en vens første
// måling vises som "ikke målt". Den samlede spilletid (/played) står ved siden af.
const STRIP_DAYS = 56;
export function NoLifer({ m }: { m: Model }) {
  const ids = m.people.map((p) => p.id).filter((id) => m.playedDays[id] && Object.keys(m.playedDays[id]).length);
  if (!ids.length) return null;
  const firstOf = (id: string) => Math.min(...Object.keys(m.playedDays[id]).map(Number));
  const first = Math.max(m.today - STRIP_DAYS + 1, Math.min(...ids.map(firstOf)));
  const n = m.today - first + 1;
  const days = Array.from({ length: n }, (_, i) => first + i);
  const sum = (id: string) => days.reduce((s, d) => s + (m.playedDays[id][d] || 0), 0);
  const order = [...ids].sort((a, b) => sum(b) - sum(a));
  let rec = { id: "", day: 0, sec: 0 };
  for (const id of ids) for (const [d, sec] of Object.entries(m.playedDays[id])) if (sec > rec.sec) rec = { id, day: Number(d), sec };
  const date = (d: number) => new Date(d * 86400000).toLocaleDateString("da-DK", { day: "numeric", month: "short", timeZone: "UTC" });
  return (
    <section id="kalender">
      <h2>No-lifer-kalenderen <small>Timer spillet pr. dag, målt af addonet siden {date(first)}</small></h2>
      <div className="strips" style={{ ["--n" as string]: n, ["--nm" as string]: Math.min(n, 28) }}>
        <div className="strip head"><span /><span className="cells-h"><span>{date(first)}</span><span>I dag</span></span><span className="v">Målt</span><span className="v all">I alt</span></div>
        {order.map((id) => {
          const f = firstOf(id);
          return (
            <div className="strip" key={id}>
              <span className="n"><Who m={m} id={id} /></span>
              <span className="cells">
                {days.map((d, i) => <DayCell key={d} day={d} sec={m.playedDays[id][d] || 0} unmeasured={d < f} className={i < n - 28 ? "old" : undefined} />)}
              </span>
              <span className="v">{hrs(sum(id))} t</span>
              <span className="v all" title="Al spilletid på vennens karakterer (/played), også fra før målingen">{fmt(m.byId[id].played / 3600)} t</span>
            </div>
          );
        })}
      </div>
      <HeatLegend />
      <p className="note">
        Addonet har kun målt spilletid dag for dag siden version 0.31 (22. november), og først fra den dag, hver ven fik den version.
        Tiden før det kan ikke fordeles på dage, så den står kun i <b>I alt</b>, som er al spilletid fra spillets /played.
        {rec.sec > 0 && <> Rekorden for én dag: <Who m={m} id={rec.id} /> med <b>{hrs(rec.sec)} timer</b> ({new Date(rec.day * 86400000).toLocaleDateString("da-DK", { weekday: "long", day: "numeric", month: "long", timeZone: "UTC" })}).</>}
      </p>
    </section>
  );
}

function Trophies({ m }: { m: Model }) {
  const people = [...m.people].sort((a, b) => b.pts - a.pts);
  return (
    <section>
      <h2>Trofæskabet <small>Point fra addonets trofæer</small></h2>
      <div className="troph">
        {people.map((p) => (
          <div className="tro" key={p.id}>
            <div className="h"><Who m={m} id={p.id} /><span>{p.pts} p</span></div>
            <div className="list">
              {p.trophies.length ? p.trophies.map((t) => <span key={t.id} title={`${t.desc} (${t.pts} p)`}>{t.name}</span>) : <span>Ingen endnu</span>}
            </div>
          </div>
        ))}
      </div>
    </section>
  );
}

export function Header({ current, meta }: { current?: string; meta?: Meta }) {
  return (
    <header className="top">
      <img src="/wc4ever-logo.png" alt="" />
      <Link className="brand" href={current ? `/?v=${encodeURIComponent(current)}` : "/"}><b>Skammens Hat</b><span>Wasted Coast Forever</span></Link>
      <nav className="nav">
        <Link href={current ? `/?v=${encodeURIComponent(current)}` : "/"}>Forsiden</Link>
        <Link href={current ? `/boers?v=${encodeURIComponent(current)}` : "/boers"}>Guld-børsen</Link>
      </nav>
      {meta && <div className="sync">Opdateret <b>{ago(meta.t / 1000)}</b>{meta.navn && ` fra ${meta.navn}`}</div>}
    </header>
  );
}

export default function Site({ m, meta }: { m: Model; meta: Meta }) {
  const snapT = meta.mtime || meta.t / 1000;
  const rows = m.people.map((p) => ({
    id: p.id, name: p.name, color: p.color,
    values: { levels: p.levels, deaths: p.deaths, pvp: p.pvp, bosses: p.bosses, clears: p.clears, wipes: p.wipes,
      loot: p.loot, wins: p.wins, needLoss: p.needLoss ?? undefined, pts: p.pts, hours: Math.round(p.played / 3600), gold: goldOf(p.gold) },
  }));
  const hatIdx = Object.fromEntries(m.hatStats.map((h) => [h.id, h.index]));
  const cards = m.people.map((p) => ({
    id: p.id, name: p.name, node: <Card m={m} p={p} snapT={snapT} />,
    values: Object.fromEntries(Object.entries({
      level: p.main.level + p.main.xp / 1000, deaths: p.deaths, hours: p.played, gold: p.gold, loot: p.loot, pts: p.pts, seen: p.seen,
      deathRate: p.played >= 3600 ? p.deaths / p.played : undefined, hat: hatIdx[p.id] ?? undefined,
    }).filter(([, v]) => v !== undefined)) as Record<string, number>,
  }));
  return (
    <div className="wrap">
      <Header current={meta.flavor} meta={meta} />
      <Hero m={m} />
      <Totals m={m} />
      <section>
        <h2>Banden <small>{m.people.length} venner · klik på et navn for at se alt om vennen</small></h2>
        <SortCards items={cards} />
      </section>
      <HatShame m={m} />
      <RageQuits m={m} />
      <section id="rangliste">
        <h2>Ranglisten <small>Klik på en kolonne for at sortere</small></h2>
        <RankTable rows={rows} flavor={m.flavor} />
      </section>
      <NoLifer m={m} />
      <Columns m={m} />
      <DuelMatrix m={m} />
      <Lugtemeter m={m} />
      <Sladder m={m} />
      <Trophies m={m} />
      <footer>Data kommer fra WC4ever-addonet og opdateres, når nogen logger ud eller skriver /reload.</footer>
    </div>
  );
}
