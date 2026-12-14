// Små byggeklodser, som både forsiden og vennesiden bruger.
import Link from "next/link";
import { BACK_NAMES, DEATH_CATS, type Bar, type Death, type DeathCounts, type Model } from "@/lib/model";
import { dayLabel, fmt, goldOf, hrs, venHref } from "@/lib/format";

// v0.43: dødsfaldets type og Ankh/Soulstone som små mærker (open world har intet mærke)
const CAT_NAME = Object.fromEntries(DEATH_CATS);
export function DeathTags({ d }: { d: Death }) {
  return (
    <>
      {d.cat !== "world" && <span className={d.cat === "pvp" ? "pvp" : `dtag ${d.cat}`}>{CAT_NAME[d.cat]}</span>}
      {d.back && <span className="dtag back" title="Kom tilbage på stedet: tæller ikke til Skammens hat">{BACK_NAMES[d.back]}</span>}
    </>
  );
}

// Dødsfald efter type som søjler; Ankh/Soulstone sidst (det er et mærke oven i typen)
export function deathCatBars(c: DeathCounts): Bar[] {
  const bars: Bar[] = DEATH_CATS.map(([k, label]) => ({ label, v: c[k] }));
  bars.push({ label: "Ankh/Soulstone", v: c.back });
  return bars.filter((b) => b.v > 0);
}

// En vens navn i klassefarven, som link til vennens side
export function Who({ m, id }: { m: Model; id: string }) {
  const p = m.byId[id];
  if (!p) return <b>{id}</b>;
  return <Link className="who-link" href={venHref(id, m.flavor)} style={{ color: p.color }}><b>{p.name}</b></Link>;
}

export function Sparkline({ hist, H = 30, label = "Guld over tid" }: { hist: [number, number][]; H?: number; label?: string }) {
  const pts = hist.slice(H > 30 ? -400 : -60);
  const t0 = pts[0][0], t1 = pts[pts.length - 1][0];
  let lo = Math.min(...pts.map((p) => p[1])), hi = Math.max(...pts.map((p) => p[1]));
  if (hi === lo) hi = lo + 1;
  const W = 200;
  const y = (v: number) => H - 2 - ((v - lo) / (hi - lo)) * (H - 4);
  const d = pts.map((p, i) => `${i ? "L" : "M"}${(((p[0] - t0) / (t1 - t0 || 1)) * W).toFixed(1)} ${y(p[1]).toFixed(1)}`).join(" ");
  return (
    <svg viewBox={`0 0 ${W} ${H}`} preserveAspectRatio="none" role="img" aria-label={label}>
      <path d={`${d} L${W} ${H} L0 ${H} Z`} fill="rgba(242,182,50,.12)" />
      <path d={d} fill="none" stroke="var(--gold)" strokeWidth={2} vectorEffect="non-scaling-stroke" strokeLinejoin="round" />
      {H <= 30 && <circle cx={W} cy={y(pts[pts.length - 1][1]).toFixed(1)} r={3} fill="var(--gold)" />}
    </svg>
  );
}

// Stor guldgraf med højeste og laveste beløb og perioden
export function GoldChart({ hist }: { hist: [number, number][] }) {
  const pts = hist.slice(-400);
  const vals = pts.map((p) => p[1]);
  const date = (t: number) => new Date(t * 1000).toLocaleDateString("da-DK", { day: "numeric", month: "short", timeZone: "Europe/Copenhagen" });
  return (
    <div className="goldchart">
      <div className="axis"><span>{fmt(goldOf(Math.max(...vals)))} g</span><span>{fmt(goldOf(Math.min(...vals)))} g</span></div>
      <div className="plot"><Sparkline hist={pts} H={120} /></div>
      <div className="dates"><span>{date(pts[0][0])}</span><span>Nu: <b>{fmt(goldOf(vals[vals.length - 1]))} g</b></span><span>{date(pts[pts.length - 1][0])}</span></div>
    </div>
  );
}

export function HBars({ m, items, unit }: { m?: Model; items: Bar[]; unit: (v: number) => string }) {
  const max = Math.max(1, ...items.map((x) => x.v));
  return (
    <ul className="hbars">
      {items.map((x) => (
        <li key={x.id || x.label}>
          <span className="n">{m && x.id ? <Who m={m} id={x.id} /> : x.label}</span>
          <span className="t"><i style={{ width: `${((100 * x.v) / max).toFixed(1)}%` }} /></span>
          <span className="v">{unit(x.v)}</span>
        </li>
      ))}
    </ul>
  );
}

// Farvetrin for timer spillet på en dag: 0 = intet, 4 = over 6 timer
export function heat(sec: number) {
  if (!sec) return 0;
  if (sec < 3600) return 1;
  if (sec < 3 * 3600) return 2;
  if (sec < 6 * 3600) return 3;
  return 4;
}

// Én dag i kalenderen. unmeasured = dagen ligger før addonet begyndte at måle vennens spilletid
export function DayCell({ day, sec, unmeasured, className }: { day: number; sec: number; unmeasured?: boolean; className?: string }) {
  const t = `${dayLabel(day)}: ${unmeasured ? "ikke målt (før addon-version 0.31)" : sec ? `${hrs(sec)} t` : "ikke spillet"}`;
  const cls = unmeasured ? "nm" : `h${heat(sec)}`;
  return <i className={className ? `${cls} ${className}` : cls} title={t} aria-label={t} />;
}

export function HeatLegend() {
  return (
    <div className="heatlegend" aria-hidden="true">
      Mindre <i className="h0" /><i className="h1" /><i className="h2" /><i className="h3" /><i className="h4" /> Mere
      <span>(under 1, 1–3, 3–6 og over 6 timer)</span>
      <i className="nm" style={{ marginLeft: 12 }} /> <span style={{ marginLeft: 0 }}>Ikke målt endnu</span>
    </div>
  );
}
