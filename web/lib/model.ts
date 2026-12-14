// Regner addonets WastedCoastDB om til det, siden viser. Samme regler som i addonet
// (fx Skammens hat = den, der døde sidst). Se docs/data.md for felterne.
/* eslint-disable @typescript-eslint/no-explicit-any */

export const CLASS_COLORS: Record<string, string> = {
  WARRIOR: "#C69B6D", PALADIN: "#F48CBA", HUNTER: "#AAD372", ROGUE: "#FFF468", PRIEST: "#FFFFFF",
  SHAMAN: "#0070DD", MAGE: "#3FC7EB", WARLOCK: "#8788EE", DRUID: "#FF7C0A", DEATHKNIGHT: "#C41E3A",
  MONK: "#00FF98", DEMONHUNTER: "#A330C9", EVOKER: "#33937F",
};
export const CLASS_NAMES: Record<string, string> = {
  WARRIOR: "Warrior", PALADIN: "Paladin", HUNTER: "Hunter", ROGUE: "Rogue", PRIEST: "Priest", SHAMAN: "Shaman",
  MAGE: "Mage", WARLOCK: "Warlock", DRUID: "Druid",
};
export const FLAVOR_NAMES: Record<string, string> = {
  _forever_: "Forever", _classic_beta_: "Forever beta", _anniversary_: "Anniversary",
  _classic_era_: "Classic Era", _classic_: "Classic", _retail_: "Retail",
};
// Trofæerne fra WastedCoast.lua: id -> [navn, beskrivelse, point]
export const TROPHIES: Record<string, [string, string, number]> = {
  first_death: ["Første blod", "Dø for første gang.", 5],
  deaths10: ["Fast gæst på kirkegården", "Dø 10 gange.", 10],
  deaths50: ["Kirkegårdsgænger", "Dø 50 gange.", 25],
  deaths100: ["Professionelt lig", "Dø 100 gange. Respekt.", 50],
  first_to_die: ["Første til at dø", "Vær den første i gruppen, der dør i en dungeon.", 10],
  pvp1: ["Ganket", "Bliv slået ihjel af en anden spiller.", 5],
  pvp10: ["Kanonføde", "Bliv slået ihjel af andre spillere 10 gange.", 15],
  fall: ["Tyngdekraften vinder", "Dø af at falde ned fra en klippe.", 10],
  lava: ["Gulvet er lava", "Dø i lava, ild eller slim.", 10],
  drown: ["Glemte at svømme", "Drukn eller dø af udmattelse.", 10],
  afk_pull: ["AFK midt i en pull", "Gå AFK, mens gruppen er i kamp, eller dø, mens du er AFK.", 15],
  nemesis: ["Ærkefjenden", "Bliv dræbt af den samme fjende 5 gange.", 15],
  triple: ["Hat-trick", "Dø 3 gange på 10 minutter.", 10],
  quick_exit: ["Hurtig exit", "Dø inden for et minut efter du er gået ind i en dungeon.", 10],
  wipe_first: ["Første wipe", "Vær med i dit første wipe.", 5],
  wipe10: ["Wipe-veteran", "Vær med i 10 wipes.", 25],
  healer_gone: ["Healeren er ikke hjemme", "Wipe 3 gange i samme dungeon-besøg.", 15],
  boss_first: ["Første boss", "Dræb din første boss.", 5],
  boss25: ["Bossjæger", "Dræb 25 bosser.", 25],
  clear_first: ["Instance klaret", "Klar en hel instance.", 10],
  clear10: ["Dungeon-diva", "Klar 10 instances.", 25],
  epic_first: ["Lilla fingre", "Vind dit første epic.", 10],
  epic10: ["Lootgoblin", "Vind 10 epics.", 25],
  legend: ["Gylden dag", "Vind et legendary item.", 50],
  need5: ["Need before greed", "Vind 5 items med Need.", 10],
  lvl60: ["Max level", "Nå level 60.", 25],
  lvl70: ["Max level", "Nå level 70.", 25],
  alts5: ["Alt-junkie", "Spil med 5 forskellige karakterer.", 15],
  gold1000: ["Rigmanden", "Eje 1000 guld på tværs af dine karakterer.", 15],
  night: ["Nattergalen", "Log ind mellem klokken 02 og 05 om natten.", 10],
};
export const MILESTONE_NAMES: Record<string, string> = {
  lvl: "Levels tilsammen", max: "Max level-karakterer", dead: "Dødsfald", loot: "Rare loot", gold: "Guld tilsammen",
  boss: "Boss-kills", hours: "Timer spillet", rare: "Rare mobs", haan: "Prutter",
};

export type Char = {
  key: string; name: string; surname?: string; class?: string; level: number; xp: number; zone?: string; seen: number;
};
export type Person = {
  id: string; name: string; color: string; chars: Char[]; main: Char; seen: number;
  gold: number; played: number; levels: number; bosses: number; clears: number; wipes: number;
  deaths: number; pvp: number; loot: number; wins: number; pts: number;
  // Need-rolls: tabt-procent (kun need, null under 5 need-rolls) og de seneste need-rolls som "V"/"T"
  needLoss: number | null; needRec: string;
  trophies: { id: string; name: string; desc: string; pts: number; t: number }[];
  goldHist: [number, number][];
  epics: number;
  // Trofæer, vennen er tættest på (kun dem, der kan tælles ud fra dataene)
  next: { id: string; name: string; desc: string; cur: number; goal: number }[];
};
// Hattens hall of shame: hvor længe og hvor tit hver ven har båret hatten
export type HatStat = {
  id: string; times: number; secs: number; longest: number; share: number; playShare: number | null; index: number | null;
};
// Skam-duel (v0.42): to tabte (why "duel") eller sagde nej ("nej") til from's duel og fik hatten
export type HatDuel = { to: string; from: string; why: "duel" | "nej"; t: number; zone: string };
// Én gang i hattens historik: et dødsfald eller en skam-duel
export type HatEvent = { id: string; t: number; death?: Death; duel?: HatDuel };
export type Death = {
  who: string; char: string; level: number | string; killer: string; zone: string; pvp: boolean; time: number;
  // v0.43 (Dodstyper.lua): type og Ankh/Soulstone (kom tilbage på stedet)
  cat: DeathCat; back: DeathBack | null;
};
export type DeathCat = "raid" | "dungeon" | "pvp" | "world" | "env";
export type DeathBack = "ankh" | "ss";
export const DEATH_CATS: [DeathCat, string][] = [
  ["raid", "Raid"], ["dungeon", "Dungeon"], ["pvp", "PvP"], ["world", "Open world"], ["env", "Omgivelser"],
];
export const BACK_NAMES: Record<DeathBack, string> = { ankh: "Ankh", ss: "Soulstone" };
export type DeathCounts = Record<DeathCat | "back", number>;
export type Loot = { who: string; name: string; quality: number; how: string; zone: string; time: number };
export type Bar = { id?: string; label: string; v: number };
export type Rumor = { t: number; text: string };
export type Model = ReturnType<typeof buildModel>;

const list = (x: any): any[] => (Array.isArray(x) ? x : x && typeof x === "object" ? Object.values(x) : []);
const obj = (x: any): Record<string, any> => (x && typeof x === "object" && !Array.isArray(x) ? x : {});
const num = (x: any): number => (typeof x === "number" && isFinite(x) ? x : 0);

// Samlet guld over tid for én ven, som guldgrafen i addonet (ns.GoldTotalSeries): summen af alle
// karakterer, hvor hver karakter tæller med sit senest kendte beløb. 0 lige efter et beløb springes
// over: spillet svarer 0 på GetMoney() ved logout, og ældre versioner gemte det (v0.33.1).
function goldTotalSeries(byChar: any, charsObj: any, oldHist: any[]): [number, number][] {
  const lists: [number, number][][] = [];
  for (const k of Object.keys(charsObj)) {
    const c = obj(charsObj[k]);
    if (c.demo) continue;
    const h: [number, number][] = [];
    for (const smp of list(byChar[k])) {
      if (!Array.isArray(smp) || (smp as any).d) continue;
      const t = num(smp[0]), v = num(smp[1]);
      if (!t) continue;
      if (v === 0 && h.length && h[h.length - 1][1] > 0) continue;
      h.push([t, v]);
    }
    h.sort((a, b) => a[0] - b[0]);
    if (h.length) lists.push(h);
    else if (num(c.gold) > 0) lists.push([[num(c.seen) || 1, num(c.gold)]]);
  }
  if (!lists.some((h) => h.length > 1)) {
    // Ingen målinger pr. karakter: de gamle samlede målinger
    return oldHist.filter((p) => Array.isArray(p) && num(p[1]) > 0).map((p) => [num(p[0]), num(p[1])] as [number, number]);
  }
  const cur = lists.map((h) => h[0][1]);
  let total = cur.reduce((s, v) => s + v, 0);
  const ev = lists.flatMap((h, i) => h.map((p) => [p[0], i, p[1]] as [number, number, number]))
    .sort((a, b) => a[0] - b[0] || a[1] - b[1]);
  const pts: [number, number][] = [];
  for (const [t, i, v] of ev) {
    total += v - cur[i];
    cur[i] = v;
    const last = pts[pts.length - 1];
    if (last && last[0] === t) last[1] = total;
    else if (!last || last[1] !== total) pts.push([t, total]);
  }
  return pts;
}

// Dagnummer i dansk tid (dage siden 1/1-1970), som Spilletid.lua's dagnumre
const DK_DATE = new Intl.DateTimeFormat("en-CA", { timeZone: "Europe/Copenhagen", year: "numeric", month: "2-digit", day: "2-digit" });
export function dkDay(t: number): number {
  const [y, mo, d] = DK_DATE.format(new Date(t * 1000)).split("-").map(Number);
  return Math.floor(Date.UTC(y, mo - 1, d) / 86400000);
}

// Fremskridt mod trofæer, som kan regnes ud fra sidens tal: [trofæ, hvilket tal, mål]
const PROGRESS: [string, "deaths" | "pvp" | "bosses" | "clears" | "wipes" | "epics" | "alts" | "gold", number][] = [
  ["first_death", "deaths", 1], ["deaths10", "deaths", 10], ["deaths50", "deaths", 50], ["deaths100", "deaths", 100],
  ["pvp1", "pvp", 1], ["pvp10", "pvp", 10], ["boss_first", "bosses", 1], ["boss25", "bosses", 25],
  ["clear_first", "clears", 1], ["clear10", "clears", 10], ["wipe_first", "wipes", 1], ["wipe10", "wipes", 10],
  ["epic_first", "epics", 1], ["epic10", "epics", 10], ["alts5", "alts", 5], ["gold1000", "gold", 1000],
];

// Rage quits (RageQuit.lua): logget ud inden for 2 minutter efter et dødsfald. Bus Knud (Jeppe) har
// rage quittet så tit, før tælleren fandtes, at han starter med RAGE_BONUS. Samme tal som i addonet.
export const RAGE_BONUS = 50;
export const isBusKnud = (id: string, name: string) => {
  const n = name.toLowerCase();
  return id === "Jeppe" || n === "jeppe" || n.includes("bus knud") || n.includes("busknud");
};
export type RageQuit = { who: string; t: number; dt: number; char: string; level: number | string; killer: string; zone: string };
export type RageRow = { id: string; total: number; measured: number; bonus: number; fastest: number | null; last: RageQuit | null };

// Dødsfald efter type, som Dodstyper.lua i addonet. Gamle dødsfald uden instanstype (ev.inst)
// gættes ud fra zonen: kendte raids og dungeons (engelske navne, som spillet bruger).
const normZone = (z: string) => z.toLowerCase().replace(/[^a-z0-9]/g, "");
const RAIDS = new Set(["Karazhan", "Gruul's Lair", "Magtheridon's Lair", "Serpentshrine Cavern", "Tempest Keep", "The Eye",
  "Hyjal Summit", "Black Temple", "Zul'Aman", "Sunwell Plateau", "Molten Core", "Blackwing Lair", "Onyxia's Lair", "Zul'Gurub",
  "Ruins of Ahn'Qiraj", "Temple of Ahn'Qiraj", "Ahn'Qiraj", "Naxxramas"].map(normZone));
const DUNGEONS = new Set(["Hellfire Ramparts", "The Blood Furnace", "The Shattered Halls", "The Slave Pens", "The Underbog",
  "The Steamvault", "Mana-Tombs", "Auchenai Crypts", "Sethekk Halls", "Shadow Labyrinth", "Old Hillsbrad Foothills",
  "The Black Morass", "The Mechanar", "The Botanica", "The Arcatraz", "Magisters' Terrace", "Ragefire Chasm", "The Deadmines",
  "Wailing Caverns", "Shadowfang Keep", "Blackfathom Deeps", "Stormwind Stockade", "The Stockade", "Gnomeregan", "Razorfen Kraul",
  "Razorfen Downs", "Uldaman", "Zul'Farrak", "Maraudon", "The Temple of Atal'Hakkar", "Blackrock Depths", "Blackrock Spire",
  "Lower Blackrock Spire", "Upper Blackrock Spire", "Dire Maul", "Stratholme", "Scholomance", "Scarlet Monastery"].map(normZone));
export function deathCat(e: any): DeathCat {
  const inst = typeof e?.inst === "string" && ["raid", "party", "pvp", "arena"].includes(e.inst) ? e.inst : "";
  if (e?.pvp === true || inst === "pvp" || inst === "arena") return "pvp";
  const z = normZone(String(e?.zone || ""));
  if (inst === "raid" || (!inst && RAIDS.has(z))) return "raid";
  if (inst === "party" || (!inst && DUNGEONS.has(z))) return "dungeon";
  if (e?.killer === "Omgivelserne") return "env";
  return "world";
}
export const deathBack = (e: any): DeathBack | null => (e?.back === "ankh" || e?.back === "ss" ? e.back : null);
export function countDeaths(ds: Death[]): DeathCounts {
  const c: DeathCounts = { raid: 0, dungeon: 0, pvp: 0, world: 0, env: 0, back: 0 };
  for (const d of ds) { c[d.cat]++; if (d.back) c.back++; }
  return c;
}

// Skam-indekset tæller kun venner med mindst så mange timer spillet (ellers bliver ét dødsfald uendeligt skamfuldt)
export const HAT_MIN_HOURS = 5;

export function buildModel(db: any, opts: { now?: number; flavor?: string } = {}) {
  const now = opts.now ?? Date.now() / 1000;
  const members = obj(db?.group?.members);
  const kicked = obj(db?.group?.kicked);
  const friends = obj(db?.friends);
  // Dublet-ID'er (Groups.lua): følg members[id].dup til det ID, vennens data ligger på. Ældre
  // addon-versioner kunne efterlade en ring (A.dup = B og B.dup = A), når det viste ID skiftede.
  // Så vælges det ID i kæden, der har data i friends, så vennen aldrig forsvinder (v0.33.2).
  const canon = (id: string) => {
    const chain = [id];
    let cur = id;
    for (;;) {
      const d = members[cur]?.dup;
      if (typeof d !== "string" || !members[d] || chain.includes(d)) break;
      chain.push(d);
      cur = d;
    }
    if (friends[cur]) return cur;
    return chain.find((x) => friends[x]) ?? cur;
  };
  const name = (id: string) => String(members[canon(id)]?.n || id);

  const ids = Object.keys(friends).filter((id) => !kicked[id] && canon(id) === id);
  const events = list(db?.events).filter((e) => e && !e.demo && e.friend)
    .sort((a, b) => num(b.time) - num(a.time));
  const loot = list(db?.loot).filter((l) => l && !l.demo && l.friend)
    .sort((a, b) => num(b.time) - num(a.time));

  const people: Person[] = ids.map((id) => {
    const charsObj = obj(friends[id].chars);
    const chars: Char[] = Object.keys(charsObj).map((k) => {
      const c = obj(charsObj[k]);
      return { key: k, name: k, surname: c.surname, class: c.class, level: num(c.level), xp: num(c.xp), zone: c.zone,
        seen: Math.max(num(c.seen), num(c.hb)) };
    }).sort((a, b) => b.level - a.level || b.xp - a.xp || b.seen - a.seen);
    let seen = 0, gold = 0, played = 0, levels = 0;
    for (const c of chars) {
      const raw = obj(charsObj[c.key]);
      seen = Math.max(seen, c.seen);
      // Guldet står som 0, hvis vennen loggede ud på en anden karakter; brug så den seneste måling
      let g = num(raw.gold);
      if (!g) {
        const gh = list(db?.goldChar?.[id]?.[c.key]).filter((x) => x && num(x[1]) > 0);
        if (gh.length) g = num(gh[gh.length - 1][1]);
      }
      gold += g;
      played += num(raw.played?.t);
      levels += c.level;
    }
    const runs = obj(db?.runs?.[id]);
    let bosses = 0, clears = 0, wipes = 0;
    for (const r of Object.values(runs) as any[]) {
      wipes += num(r?.wipes);
      clears += num(r?.clears);
      for (const v of Object.values(obj(r?.boss))) bosses += num(v);
    }
    const mine = events.filter((e) => canon(e.friend) === id);
    const ach = obj(db?.ach?.[id]);
    const trophies = Object.keys(ach).filter((k) => TROPHIES[k])
      .map((k) => ({ id: k, name: TROPHIES[k][0], desc: TROPHIES[k][1], pts: TROPHIES[k][2], t: num(ach[k]) }))
      .sort((a, b) => a.t - b.t);
    const rolls = obj(db?.rolls?.[id]);
    const nr = num(rolls.nr), nw = num(rolls.nw);
    const nh = typeof rolls.nh === "string" && /^[VT]{1,10}$/.test(rolls.nh) ? rolls.nh : "";
    const main = chars[0] || { key: "", name: "?", level: 0, xp: 0, seen: 0 };
    const epics = loot.filter((l) => canon(l.friend) === id && num(l.quality) >= 4).length;
    const counts = { deaths: mine.length, pvp: mine.filter((e) => e.pvp).length, bosses, clears, wipes, epics,
      alts: chars.length, gold: Math.floor(gold / 10000) };
    const next = PROGRESS.filter(([t, k, goal]) => !ach[t] && counts[k] < goal)
      // Kun det næste trin for hvert tal (fx 50 døde, ikke også 100)
      .filter(([, k], i, all) => all.findIndex((y) => y[1] === k) === i)
      .map(([t, k, goal]) => ({ id: t, name: TROPHIES[t][0], desc: TROPHIES[t][1], cur: counts[k], goal }))
      .filter((x) => x.cur > 0)
      .sort((a, b) => b.cur / b.goal - a.cur / a.goal || a.goal - b.goal).slice(0, 4);
    return {
      id, name: name(id), color: CLASS_COLORS[main.class || ""] || "var(--ink)", chars, main, seen, gold, played, levels,
      bosses, clears, wipes, deaths: mine.length, pvp: mine.filter((e) => e.pvp).length,
      loot: loot.filter((l) => canon(l.friend) === id).length, wins: num(rolls.wins),
      needLoss: nr >= 5 ? Math.round((Math.max(0, nr - nw) / nr) * 100) : null, needRec: nh,
      pts: trophies.reduce((s, t) => s + t.pts, 0), trophies,
      goldHist: goldTotalSeries(obj(db?.goldChar?.[id]), charsObj, list(db?.goldHist?.[id])),
      epics, next,
    };
  }).sort((a, b) => b.main.level - a.main.level || b.main.xp - a.main.xp);
  const byId: Record<string, Person> = Object.fromEntries(people.map((p) => [p.id, p]));

  const deaths: Death[] = events.map((e) => ({
    who: canon(e.friend), char: [e.name, e.sur].filter(Boolean).join(" "), level: e.level ?? "?",
    killer: e.killer && e.killer !== "Ukendt" ? String(e.killer) : "", zone: String(e.zone || ""), pvp: !!e.pvp, time: num(e.time),
    cat: deathCat(e), back: deathBack(e),
  }));

  // Skammens hat: den, der døde sidst. Fra v0.42 kan hatten også skifte hoved ved en skam-duel
  // (Skamduel.lua): hatDuels[ven] = den udfordrede ven tabte eller sagde nej til hatbærerens duel.
  const hatDuels: HatDuel[] = [];
  for (const [toRaw, rows] of Object.entries(obj(db?.hatDuels))) {
    const to = canon(toRaw);
    if (!byId[to]) continue;
    for (const x of list(rows)) {
      if (!x || x.demo || typeof x.from !== "string" || (x.why !== "duel" && x.why !== "nej") || !(num(x.t) > 0)) continue;
      const from = canon(x.from);
      if (!byId[from] || from === to) continue;
      hatDuels.push({ to, from, why: x.why, t: num(x.t), zone: typeof x.zone === "string" ? x.zone : "" });
    }
  }
  hatDuels.sort((a, b) => b.t - a.t);
  // Alle gange hatten har skiftet (eller fået et nyt dødsfald oven i), nyeste først.
  // v0.43: kom vennen tilbage på stedet med Ankh/Soulstone, flytter dødsfaldet ikke hatten.
  const hatEvents: HatEvent[] = [
    ...deaths.filter((d) => d.who && !d.back).map((d) => ({ id: d.who, t: d.time, death: d })),
    ...hatDuels.map((x) => ({ id: x.to, t: x.t, duel: x })),
  ].sort((a, b) => b.t - a.t);
  const hatHist: HatEvent[] = [];
  for (const e of hatEvents) if (!hatHist.length || hatHist[hatHist.length - 1].id !== e.id) hatHist.push(e);
  // Hatten bæres af den seneste. count = vennens dødsfald i alt
  const top = hatEvents[0];
  const hat = top ? { id: top.id, death: top.death ?? null, duel: top.duel ?? null, count: deaths.filter((d) => d.who === top.id).length,
    before: hatHist.slice(1, 6) } : null;

  // Hattens hall of shame. Hatten skifter hoved, når en anden dør eller taber en skam-duel; den, der bærer
  // den nu, tæller til nu. Skam-indeks = andel af hattetiden ÷ andel af bandens spilletid × 100, så den, der
  // spiller meget (og derfor dør mere), ikke straffes for at være online: 100 = som forventet.
  const hatAcc: Record<string, { times: number; secs: number; longest: number }> = {};
  const asc = [...hatEvents].reverse().filter((e) => byId[e.id] && e.t > 0);
  for (let i = 0; i < asc.length; ) {
    const who = asc[i].id, start = asc[i].t;
    let j = i + 1;
    while (j < asc.length && asc[j].id === who) j++;
    const end = j < asc.length ? asc[j].t : Math.max(now, start);
    const a = (hatAcc[who] ||= { times: 0, secs: 0, longest: 0 });
    a.times++;
    a.secs += end - start;
    a.longest = Math.max(a.longest, end - start);
    i = j;
  }
  const hatTotal = Object.values(hatAcc).reduce((s, a) => s + a.secs, 0);
  const playTotal = people.filter((p) => p.played >= HAT_MIN_HOURS * 3600).reduce((s, p) => s + p.played, 0);
  const hatStats: HatStat[] = people.map((p) => {
    const a = hatAcc[p.id] || { times: 0, secs: 0, longest: 0 };
    const share = hatTotal ? a.secs / hatTotal : 0;
    const playShare = p.played >= HAT_MIN_HOURS * 3600 && playTotal ? p.played / playTotal : null;
    return { id: p.id, ...a, share, playShare, index: playShare ? Math.round((share / playShare) * 100) : null };
  }).sort((a, b) => (b.index ?? -1) - (a.index ?? -1) || b.secs - a.secs);

  // Dueller mellem vennerne. Hver ven gemmer sine egne dueller, så en duel står hos begge;
  // for hvert par tælles den side, der har set flest (en ven med en gammel version mangler nogle).
  const charOwner = obj(db?.chars);
  const tally: Record<string, Record<string, Record<string, number>>> = {};
  const duelOther: Record<string, { w: number; l: number }> = {};
  for (const [owner, rows] of Object.entries(obj(db?.duels))) {
    const a = canon(owner);
    if (!byId[a]) continue;
    for (const d of list(rows)) {
      if (!d || d.demo) continue;
      const ofRaw = typeof d.of === "string" ? d.of : typeof charOwner[d.opp] === "string" ? charOwner[d.opp] : "";
      const b = ofRaw ? canon(ofRaw) : "";
      if (!b || !byId[b] || b === a) {
        const o = (duelOther[a] ||= { w: 0, l: 0 });
        if (d.won) o.w++; else o.l++;
        continue;
      }
      const [w, l] = d.won ? [a, b] : [b, a];
      const t = ((tally[a] ||= {})[w] ||= {});
      t[l] = (t[l] || 0) + 1;
    }
  }
  const duelWins: Record<string, Record<string, number>> = {};
  for (const x of people) for (const y of people) {
    if (x.id === y.id) continue;
    const n = Math.max(tally[x.id]?.[x.id]?.[y.id] || 0, tally[y.id]?.[x.id]?.[y.id] || 0);
    if (n) (duelWins[x.id] ||= {})[y.id] = n;
  }

  // Lugtemeteret (Lugt.lua, v0.37): /fart-emotes på hinanden, lugt.rows[fra][til] = antal (hver ven ejer sin række),
  // plus prutterne fra hån-knappen (haan.log). fartMatrix[fra][til] = alle prutter fra den ene på den anden.
  const fartMatrix: Record<string, Record<string, number>> = {};
  const addFart = (fromRaw: any, toRaw: any, n: number) => {
    if (typeof fromRaw !== "string" || typeof toRaw !== "string" || !(n > 0)) return;
    const a = canon(fromRaw), b = canon(toRaw);
    if (!byId[a] || !byId[b] || a === b) return;
    (fartMatrix[a] ||= {})[b] = (fartMatrix[a][b] || 0) + n;
  };
  for (const [from, row] of Object.entries(obj(db?.lugt?.rows))) {
    const r = obj(row);
    if (r.demo) continue;
    for (const [to, n] of Object.entries(r)) if (to !== "demo") addFart(from, to, Math.floor(num(n)));
  }
  for (const e of list(db?.haan?.log)) if (e && !e.demo) addFart(e.from, e.to, 1);
  const fartSum = (pick: (a: string, b: string, n: number) => string): Bar[] => {
    const c: Record<string, number> = {};
    for (const [a, row] of Object.entries(fartMatrix)) for (const [b, n] of Object.entries(row)) { const k = pick(a, b, n); c[k] = (c[k] || 0) + n; }
    return Object.entries(c).map(([id, v]) => ({ id, label: name(id), v })).sort((x, y) => y.v - x.v);
  };
  const fartsGiven = fartSum((a) => a), fartsGot = fartSum((_, b) => b);
  // Hævnprutter (v0.39): lugt.hevn[ven] = antal, hevnDemo[ven] = demo-tal
  const hevnDemo = obj(db?.lugt?.hevnDemo), hevnMap: Record<string, number> = {};
  for (const [id, n] of Object.entries(obj(db?.lugt?.hevn))) {
    const k = canon(id), v = Math.floor(num(n));
    if (byId[k] && !hevnDemo[id] && v > 0) hevnMap[k] = Math.max(hevnMap[k] || 0, v);
  }
  const fartsRevenge: Bar[] = Object.entries(hevnMap).map(([id, v]) => ({ id, label: name(id), v })).sort((a, b) => b.v - a.v);

  // Anonym sladder (Rygte.lua, v0.41): rygte.list = [{ id, t, text }], uden afsender. Nyeste først.
  const seenRumor = new Set<string>();
  const rumors: Rumor[] = [];
  for (const r of list(db?.rygte?.list)) {
    const text = typeof r?.text === "string" ? r.text.replace(/\|/g, "/").trim().slice(0, 240) : "";
    const t = num(r?.t);
    if (!text || !(t > 0) || r?.demo) continue;
    const key = String(r?.id ?? `${t}:${text}`);
    if (seenRumor.has(key)) continue;
    seenRumor.add(key);
    rumors.push({ t, text });
  }
  rumors.sort((a, b) => b.t - a.t);

  // Timer pr. dag (Spilletid.lua): playedDay[ven][dagnummer] = sekunder
  const playedDays: Record<string, Record<number, number>> = {};
  for (const [id, days] of Object.entries(obj(db?.playedDay))) {
    const k = canon(id);
    if (!byId[k]) continue;
    const dst = (playedDays[k] ||= {});
    for (const [d, s] of Object.entries(obj(days))) {
      const day = Number(d), sec = Math.min(86400, num(s));
      if (Number.isInteger(day) && sec > 0) dst[day] = Math.max(dst[day] || 0, sec);
    }
  }

  // Spilletid i den nyeste uge (Weekly.lua)
  const rep = obj(db?.weekly?.rep);
  const latest = Object.keys(rep).map(Number).sort((a, b) => b - a)[0];
  const weekMap: Record<string, number> = {};
  for (const [id, w] of Object.entries(obj(rep[latest]))) {
    const k = canon(id);
    if (byId[k]) weekMap[k] = Math.max(weekMap[k] || 0, num((w as any)?.p));
  }
  const weekPlay: Bar[] = Object.entries(weekMap).map(([id, p]) => ({ id, label: name(id), v: p / 3600 })).sort((a, b) => b.v - a.v);

  const countBy = (rows: any[], field: string): Bar[] => {
    const c: Record<string, number> = {};
    for (const r of rows) if (r?.[field]) { const k = canon(r[field]); if (byId[k]) c[k] = (c[k] || 0) + 1; }
    return Object.entries(c).map(([id, v]) => ({ id, label: name(id), v })).sort((a, b) => b.v - a.v);
  };

  const killers: Record<string, number> = {};
  for (const d of deaths) if (d.killer) killers[d.killer] = (killers[d.killer] || 0) + 1;
  const topKillers: Bar[] = Object.entries(killers).map(([label, v]) => ({ label, v })).sort((a, b) => b.v - a.v).slice(0, 5);

  // Rage quits: ét pr. ven og logout-tidspunkt (samme ID som i addonet), nyeste først
  const rqSeen = new Set<string>();
  const rageQuits: RageQuit[] = [];
  for (const e of list(db?.ragequit?.log)) {
    if (!e || e.demo || typeof e.friend !== "string") continue;
    const who = canon(e.friend), t = num(e.t);
    if (!byId[who] || !t || rqSeen.has(`${who}-${t}`)) continue;
    rqSeen.add(`${who}-${t}`);
    rageQuits.push({ who, t, dt: num(e.dt), char: String(e.char || ""), level: e.level ?? "?",
      killer: e.killer && e.killer !== "Ukendt" ? (e.killer === "Omgivelserne" ? "tyngdekraften" : String(e.killer)) : "", zone: String(e.zone || "") });
  }
  rageQuits.sort((a, b) => b.t - a.t);
  const rageBoard: RageRow[] = people.map((p) => {
    const mine = rageQuits.filter((r) => r.who === p.id);
    const bonus = isBusKnud(p.id, p.name) ? RAGE_BONUS : 0;
    return { id: p.id, measured: mine.length, bonus, total: mine.length + bonus,
      fastest: mine.length ? Math.min(...mine.map((r) => r.dt)) : null, last: mine[0] || null };
  }).sort((a, b) => b.total - a.total || (b.last?.t || 0) - (a.last?.t || 0));

  const milestones = Object.entries(obj(db?.milestones?.hit)).map(([k, v]) => {
    const [cat, goal] = k.split(":");
    return { cat, name: MILESTONE_NAMES[cat], goal: Number(goal), t: num((v as any)?.t), by: (v as any)?.by ? canon(String((v as any).by)) : "" };
  }).filter((m) => m.name).sort((a, b) => b.t - a.t);

  return {
    people, byId, canon, deaths, deathCounts: countDeaths(deaths), now, today: dkDay(now), flavor: opts.flavor || "",
    hatStats, duelWins, duelOther, playedDays,
    loot: loot.map((l): Loot => ({ who: canon(l.friend), name: String(l.name || "?"), quality: num(l.quality), how: String(l.how || ""), zone: String(l.zone || ""), time: num(l.time) })),
    rageQuits, rageBoard,
    hat, hatDuels, weekPlay, fartMatrix, fartsGiven, fartsGot, fartsRevenge, rumors: rumors.slice(0, 30), gz: countBy(list(db?.gz?.log), "from"), topKillers, milestones,
    totals: {
      levels: people.reduce((s, p) => s + p.levels, 0),
      deaths: deaths.length,
      bosses: people.reduce((s, p) => s + p.bosses, 0),
      hours: Math.round(people.reduce((s, p) => s + p.played, 0) / 3600),
      gold: Math.floor(people.reduce((s, p) => s + p.gold, 0) / 10000),
    },
  };
}
