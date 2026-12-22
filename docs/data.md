# Data (SavedVariables)

Alt gemmes i én global tabel, `WastedCoastDB` (`## SavedVariables` i `WastedCoast.toc`).
I koden hedder den `db` (i modulerne via en lokal `DB()`-funktion). WoW skriver den til
`WTF\Account\<konto>\SavedVariables\WastedCoast.lua` (filen
hedder efter addonet). Websitet læser den samme fil, se `web/README.md` ved logout og `/reload`.

`InitDB()` i `WastedCoast.lua` opretter kernens felter og laver migreringer.
`SCHEMA = 5` (`db.schemaVersion`) er dataformatets version. Hvert modul opretter sine egne
felter med `db.x = db.x or {}` første gang, det bruger dem.

Undtagelse (v0.41): `WastedCoastPrivat` (`## SavedVariablesPerCharacter`) ligger pr. karakter og
sendes ikke til hjemmesiden. Den holder kun `rygteDay`/`rygteN`, hvor mange anonyme rygter karakteren
har skrevet i dag (`Rygte.lua`), så tælleren ikke afslører afsenderen.

## Regler

- **Spillernes data må aldrig gå tabt.** Nye felter oprettes med `or {}`/`== nil`-tjek, gamle
  felter migreres i `InitDB` (se migreringen fra v0.2), og mappen hedder stadig `WastedCoast`,
  så SavedVariables følger med.
- Demo-data (`/wc4ever demo`) markeres med `demo = true` på posten (eller i `db.demoAch`), sendes
  aldrig til vennerne og fjernes af `/wc4ever demo slut`. Nye moduler med demo-data skal følge
  samme mønster (se `ns.MakePrankDemo` / `ns.ClearPrankDemo` i `Drilleri.lua`).
- Lister, der vokser, har et loft (fx `LOG_MAX` i `Haan.lua`), så filen ikke bliver uendelig.
- Nøglen til en ven er vennens faste ID (`Groups.lua`). De 8 oprindelige venner har deres navn
  som ID (`ns.LEGACY_ROSTER`).

## Kernen (`WastedCoast.lua`)

| Felt | Indhold |
|---|---|
| `me`, `myId`, `myName` | Hvem du er (ID og valgt navn). Sættes af `Groups.lua` |
| `group` | Din gruppe: id, kode, admin, `members`, fjernede medlemmer (`Groups.lua`). `members[id].dup` = det ID, en dublet er slået sammen med (kun lokalt, sendes ikke) |
| `friends[ven]` | `{ chars = { [karakter] = { class, level, gold, zone, seen, xp, surname, hb, prof, gear, rep, honor, played } }, session, ver }` (`ver` = vennens addon-version fra livstegnet, v0.31.3). `gear = { il, me, mg, t, bis, spec, ids }`: `bis`/`spec`/`ids` fra v0.45 (`Bis.lua`), se `E` i protocol.md |
| `chars[karakter]` | Hvilken ven en karakter tilhører |
| `events`, `seen` | Dødsfald og ID'er til at fjerne dubletter. Fra v0.43 (`Dodstyper.lua`): `inst` = instanstype ved døden (`raid`/`party`/`pvp`/`arena`), `back` = `ankh`/`ss`, hvis man kom tilbage på stedet |
| `loot`, `lootSeen` | Loot wins og ID'er. Fra v0.47 (`Lavloot.lua`): `lo = true` = fra en lav dungeon, samles i én nyhed pr. tur |
| `runs[ven][instans]` | `{ wipes, clears, boss = { navn = antal }, last }` |
| `ach[ven][trofæ]` | Tidspunkt trofæet blev låst op. `achInit`, `demoAch` |
| `rolls[ven]` | Roll-statistik, need/greed-tal (`ROLL_TYPE_FIELDS`), seneste rolls (`last`) og need-track record (`nh`, "V"/"T", v0.33) |
| `goldHist`, `goldChar`, `goldCharSince`, `goldZeroFix` | Guldmålinger (samlet og pr. karakter). `goldZeroFix`: logout-nuller er fjernet (v0.33.1) |
| `legacy[ven]` | Legacy points (Forever) |
| `session` | Login-session (`ns.MySession`) |
| `settings` | Indstillinger, se nedenfor |

## Modulerne

| Felt | Modul |
|---|---|
| `needWatch`, `needShame`, `emoteStats`, `levelAt`, `myLevelT` | `Drilleri.lua` |
| `duels[ven]` | `Dueller.lua` |
| `hatDuels[ven]` (`{ id, from, why = "duel"/"nej", t, lvl, olvl, zone, demo }`: skam-dueller, hvor vennen fik hatten) | `Skamduel.lua` |
| `bank[ven]` | `Bank.lua` |
| `gossip` | `Gossip.lua` |
| `rareLog`, `rareKills` | `Rares.lua` |
| `stomi` (`log`, `lastSent`; fra v0.34 `armed[giver]` = angreb, der venter hos mig, `out[ven]` = mine lagte angreb og `autoLootOld` = auto-loot var til, før en mob-fælde slog det fra) | `Stomi.lua`, `StomiAngreb.lua` |
| `haan` | `Haan.lua` |
| `lugt` (`rows[fra][til]` = antal /fart, hver ven ejer sin egen række; `t[fra]` = sidst ændret; `rows[ven].demo` = demo; fra v0.39 `hevn[ven]` = hævnprutter, ejet af vennen, og `hevnDemo[ven]` = demo-tal) | `Lugt.lua` |
| `gz` | `Gz.lua` |
| `hjemmesko` (kun `log`; AFK-tilstanden ligger kun i sessionen) | `Hjemmesko.lua` |
| `ragequit` (`log` = `{ id, friend, t, dt, char, level, killer, zone }`, `pending` = dit eget rage quit fra sidste logout, som sendes ved næste login). Bus Knud-bonussen gemmes ikke, den står i koden (`RageQuit.lua`) og i `web/lib/model.ts` | `RageQuit.lua` |
| `weekly` | `Weekly.lua` |
| `boers[ven]` (`{ t, since, n, i = { [kategori] = kobber }, o = { ... }, bi/bo = { v, k, t } = største indtægt/udgift, demo }`), `boersDay[ven][dag]` (`{ i, o }` i kobber, 120 dage) | `Boers.lua` |
| `playedDay[ven][dag]` (sekunder spillet den dag; dag = dagnummer i dansk tid), `playedDayLast[ven][karakter]` (`{ s, at }`, kun dine egne: spilletid ved sidste måling), `playedDaySince`, `playedDayDemo` (demo, sendes aldrig), `playedDaySrc[id][dag]` (v0.44.1: hvert ID's egen måling; en ven på flere pc'er har flere ID'er, og `playedDay` er summen) | `Spilletid.lua` |
| `milestones` (`hit["kategori:mål"] = { t, by, s, shown }`, `init`) | `Milestones.lua` |
| `rygte` (`list` = `{ id, t, text }` de seneste 14 dage, uden afsender; højst 12 pr. dag) | `Rygte.lua` |
| `avis` (`day`, `n`, `shown` = dato for sidste automatiske avis ved login, `base` = dagens øjebliksbillede, `hist[dato]` = levels de seneste 14 dage; `on`, `peak` og `duo` fra v0.30 bruges ikke længere) | `Avis.lua` |

Spilletid ligger på karakteren (`friends[ven].chars[karakter].played`, `Played.lua`).

## `db.settings`

Lokale valg, som aldrig synkes: `toasts`, `lootToasts`, `rareToasts`, `sound`, `announce`,
`minQuality`, `fallbackSync`, `lang`, `skin`, `pos`, `minimapAngle`, `minimapHide`,
`surnames`, `bar`, `barFolded`, `barGuildFlash` (`Bar.lua`), `emotes`, `obits` (`Drilleri.lua`), `gossip`, `stomi`,
`haan`, `gz`, `hjemmesko`, `ragequit`, `milestones`, `avis`, `rygte`. Standardværdier sættes i `InitDB` eller i modulet. Tjek altid `~= false` for
indstillinger, der er slået til som standard, så gamle installationer uden feltet virker.
