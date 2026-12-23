# Synk-protokollen

Alt, vennerne deler, går som usynlige addon-beskeder med prefix `WCOAST`
(`WastedCoast.lua`, `PREFIX`). En besked er felter adskilt af `;`. Felt 1 er
beskedtypen, felt 2 er næsten altid afsenderens ven-ID (`db.me`).

Kilden til sandheden er koden. Denne fil er et kort, så du ved, hvor du skal kigge.
Modulernes header-kommentar beskriver deres egne beskeder i detaljer.

## Regler

- **Bagudkompatibilitet:** venner kører forskellige versioner samtidig. Nye felter
  lægges **altid sidst** i en eksisterende besked, og modtageren skal tåle, at de
  mangler (`nil`). Se fx `R` (v0.21) og felt 12-13 i `D`.
- En eksisterende beskedtype må aldrig skifte betydning, og felter må ikke byttes rundt.
  Har du brug for noget nyt, så lav en ny type. Nye drilleri-/sjov-typer får prefix `X`
  (dispatches i `ns.HandlePrankMessage` i `Drilleri.lua`).
- `;` må ikke stå i et felt: brug `Clean()` på fri tekst (zone, navne, items).
- **Max 255 tegn** pr. besked. Lange lister deles op (se `F`, `G`, `GC`); loot falder
  tilbage til `item:ID` (`SerializeLoot`).
- Modtageren validerer alt: kendt ven (`ROSTER_SET`), ikke dig selv (`friend ~= db.me`, undtagen
  karakterer fra din anden pc, se punkt 5 under Synk-flow),
  tal med `tonumber`, tekst afkortet med `:sub(1, n)`. Ødelagte beskeder testes i
  `tests/test_robust.py`.
- Tal, der kun vokser (rolls, wipes, clears, boss-kills), flettes med "største vinder", så
  samme besked kan modtages mange gange.
- Hændelser (dødsfald, loot, dueller, prutter, stomi) har et ID, så dubletter filtreres.

## Afsendelse

`Send(msg, priority, bootstrap)` i `WastedCoast.lua` (eksporteres som `ns.core.Send`) lægger
beskeden i en kø, som tømmes af en ticker hvert 0,3 s (spillet tillader ca. én besked pr.
sekund). `priority = true` lægger den forrest (brug det til hændelser, ikke til synk-svar).
`priority = "soon"` (v0.31.4) lægger den foran synk-historikken (`Q`, `QV`, videresendelse). Den samme
besked til samme sted står kun i køen én gang, og en fuld kø (500) smider historik væk først.

`route.Targets()` vælger vejene: den skjulte kanal (`WC4Lsync` for den gamle gruppe, ellers
afledt af gruppekoden i `Groups.lua`), og kun for venner, der ikke er hørt i kanalen, også
guild, party/raid eller whisper. `/wc4ever status` viser det live.

## Synk-flow

1. `Q;ven[;1|;0;L]` beder om data. `1` = tvunget ("Opdater"), `L` = let (automatisk hvert
   10. minut, kun det seneste).
2. Modtageren svarer via `route.reply.Queue` (ét fælles svar til alle, med throttling) og
   `RespondToSync(light)`: `GM`, `H`, først de små status-beskeder (`ns.SendMySummaries`: `XP`,
   `PT`, `XW`, `BK`, `XB`/`XC`), så `C` for alle egne karakterer, egne `D` og `L`, og
   `ns.SendMyExtras(light, true)`, som kalder hvert moduls sende-funktion (instans-tal sidst).
   Rækkefølgen betyder noget: et fuldt svar er længere end køen (500), og det, der står sidst,
   smides væk (v0.44.2).
3. Et nyt modul, der har data at synke, kobles på i `ns.SendMyExtras`
   (`WastedCoast.lua`, søg efter `function ns.SendMyExtras`). Er det én lille besked med
   "status lige nu", så læg den i `ns.SendMySummaries` i stedet.
4. Videresendelse (v0.31.2, `Videresend.lua`): `RequestSync` sender også `QV` med det nyeste,
   spørgeren kender om hver ven. Andre online venner svarer efter 3-11 s med `CV`, `D` og `L` for
   venner, der er offline, men kun det, der er nyere (ældste først, højst 25 pr. ven og 120 i alt).
   Noget, der lige er set på kanalen, sendes ikke igen i 2 minutter. Kun karakterer, dødsfald og
   loot gives videre; resten (instanser, guldhistorik, spilletid osv.) kommer stadig fra vennen selv.
5. Flere pc'er (v0.48, `Videresend.lua`): spørgeren får også sine egne karakterer, dødsfald og loot
   tilbage (en ny pc starter tom). `H`, `C` og `CV` om dig selv bruges for andre karakterer end den,
   du spiller nu, når de kommer fra din anden pc (`ns.FromMyOtherPc`: dit ID eller et skjult
   dublet-ID af dig, sendt fra en anden karakter end din nuværende, så ekkoet af dine egne beskeder
   ikke tæller). `D`/`L` fra et skjult dublet-ID tælles hos det viste ID.

## Beskedtyper

| Type | Felter efter typen | Hvad | Hvor (sender / modtager) |
|---|---|---|---|
| `H` | ven, karakter, klasse, level, guld, zone, xp, efternavn, session, version (v0.31.3) | Livstegn hvert minut | `SendHeartbeat` / `OnAddonMessage` |
| `C` | ven, karakter, klasse, level, guld, zone, sidst set, xp, efternavn | En (måske offline) karakter | `RespondToSync` / `OnAddonMessage` |
| `Q` | ven, tvunget, let | Synk-forespørgsel | `RequestSync` / `OnAddonMessage` |
| `D` | id, navn, klasse, dræber, evne, level, zone, tid, ven, dræber-level, efternavn, pvp, instanstype, ankh/ss | Dødsfald. Felt 14 (v0.43) = `raid`/`party`/`pvp`/`arena` fra `IsInInstance()`, felt 15 (v0.43) = `ankh`/`ss` (kom tilbage på stedet). Tomme felter i enden udelades | `SerializeDeath` / `DeserializeDeath` |
| `L` | id, ven, karakter, klasse, item, kvalitet, hvordan, kontekst, zone, tid, navn, lav | Loot win. Felt 13 (v0.47) = `1`, hvis lootet er fra en dungeon mindst 10 levels under looteren (`Lavloot.lua`); gælder kun med kontekst `dungeon` | `SerializeLoot` / `DeserializeLoot` |
| `S` | ven, instans, wipes, clears, sidst | Instans-tal | `WastedCoast.lua` / `HandleExtraMessage` |
| `B` | ven, instans, boss, antal | Boss-kills | samme |
| `W` | ven, instans, tid | Wipe (toast hos alle) | samme |
| `A` | ven, trofæ-id, tid | Trofæ låst op | samme |
| `R` | ven, rolls, wins, sum, cnt, low, high, nr, nw, gr, gw, dr, dw, pr, nh | Roll-statistik (need/greed/de/pass fra v0.21, need-track record `nh` = op til 10 × `V`/`T` fra v0.33) | `ns.SendRollSummary` / `HandleExtraMessage` |
| `G` | ven, `tid:kobber,...` | Guldhistorik (samlet, til ældre versioner) | `ns.SendGoldHistory` / samme |
| `GC` | ven, karakter, `tid:kobber,...` | Guld pr. karakter (v0.18.7) | samme |
| `P` | ven, karakter, professions | Professions | `ns.SendProf` / samme |
| `E` | ven, karakter, ilvl×10, manglende enchants, manglende gems (altid 0 fra v0.45), tid, BiS-koder, spec, item-id'er | Gear. Fra v0.45 (`Bis.lua`): BiS-koder = ét tegn pr. slot (`4` Raid BiS, `3` Raid alt, `2` Pre-raid BiS, `1` Pre-raid alt, `0` ikke på listen, `-` tomt), tom uden LoonBiS; spec = LoonBiS-specnavn; item-id'er kommasepareret i slot-rækkefølge (udelades, hvis beskeden ellers bliver over 255 tegn) | `ns.SendGear` / samme |
| `F` | ven, karakter, `fraktion=værdi,...` | Reputation | `ns.SendRep` / samme |
| `LP` | ven, points, challenges, tid | Legacy points (Forever) | `ns.SendLegacy` / `ns.OnLegacyMessage` |
| `HP` | ven, karakter, honor, kills, tid | Honor | `ns.SendHonor` / `ns.OnHonorMessage` |
| `PT` | ven, karakter, spilletid, tid i level, målt | `/played` | `Played.lua` |
| `BK` | ven, tid, dg, wg, di, wi, dv, wv, rep, grep, nrep, maxrep, top-hævet, top-indsat, siden | Guild bank og repair | `Bank.lua` |
| `RM` | ven, karakter, klasse, mob, level, klassifikation, zone, tid, guid | Rare mob dræbt | `Rares.lua` |
| `GM` | afsender, gruppe, medlem, navn, navn-tid, kom-med-tid | Gruppemedlem | `Groups.lua` |
| `GW` | afsender, gruppe | "Hvem er med?" | `Groups.lua` |
| `GK` | afsender, gruppe, medlem, tid, 1/0 | Admin fjerner/genoptager | `Groups.lua` |
| `XE` | fra, til, angreb-nr, nonce | Emote-angreb | `Drilleri.lua` |
| `XN` | id, ven, karakter, klasse, item, kvalitet, grund, tid, navn | Need-politiet | `Drilleri.lua` |
| `XK` | ven, tid, `roll,roll,...` | Seneste 30 rolls (held) | `Drilleri.lua` |
| `XL` | ven, level, tid, gæt | Hvornår højeste level blev nået (level-snegl) | `Drilleri.lua` |
| `XU` | ven, karakter, klasse, level, sekunder | Level-up toast | `Drilleri.lua` |
| `XD` | ven, id, karakter, modstander, vandt, flygtede, tid, zone | Duel | `Dueller.lua` |
| `XS` | fra, til, nonce, karakter, klasse, zone, item-id, kvalitet, guld, item-navn | Stomi-fælde sat | `Stomi.lua` |
| `XT` | offer, fra, nonce, resultat, tid, lokkemad | Svar på stomi-fælde (lokkemad `loot`/`quest`/`mob`/`mail`/`fsummon` er et angreb; summon-angrebet svarede `summon` i v0.34-v0.35, som også er den klassiske popups summon-lokkemad) | `Stomi.lua` |
| `XA` | fra, til, nonce, angreb (`loot`/`quest`/`summon`, `mob` fra v0.35, `mail` fra v0.36), karakter, klasse, zone, item-id, kvalitet, item-navn, quests (op til 3, adskilt af `~`) | Stomi-angreb lagt (v0.34); springer senere hos offeret, svaret kommer som `XT` | `StomiAngreb.lua` |
| `XH` | fra, til, dødsfald-id, nonce, tekst-nr, lyd-nr, tid | Prut (hån-knappen) | `Haan.lua` |
| `XF` | fra, tid, til, antal, til, antal, ... | Lugtemeteret (v0.37): afsenderens egen række af /fart på vennerne. Største tal vinder pr. ven; kun afsenderen må ændre sin række. Fra v0.39 til sidst `!h;antal` = afsenderens hævnprutter (ældre versioner springer det over) | `Lugt.lua` |
| `XY` | fra, til, nonce, tid, hævn (0/1 = hævnprut/2 = modhævn), hævnprutter i alt | En prut lige nu (v0.39), så offeret kan hævne sig inden for 2 min. Popup ved hævn. I alt: største tal vinder | `Lugt.lua` |
| `XW` | ven, uge-nr, spilletid, levels | Egen spilletid og levels i ugen | `Weekly.lua` |
| `XP` | ven, `dag=sek,dag=sek,...` | Egen spilletid pr. dag (dagnummer i dansk tid). Største værdi vinder pr. afsender-ID, deles op ved 255 tegn. Fra v0.44.1 kan afsenderen være et skjult dublet-ID (samme ven på en anden pc); modtageren gemmer pr. ID og lægger vennens ID'er sammen | `Spilletid.lua` |
| `XG` | fra, til, level, nonce, tekst-nr, tid | Gz (tillykke med levelet) | `Gz.lua` |
| `XZ` | ven, 1/0, sekunder AFK, zone | AFK i en by (1, ved start og hvert 5. min.) eller vågen (0) | `Hjemmesko.lua` |
| `XV` | fra, til, nonce, tekst-nr, tid | Prik til en sovende ven (vækkelyd) | `Hjemmesko.lua` |
| `QV` | ven, `navn=d.l.c,...` | "Hvad har jeg"-resumé efter `Q`: nyeste dødsfald, loot og sidst set pr. ven (base 36). Deles op ved 255 tegn (v0.31.2). Fra v0.48 står afsenderen selv til sidst (sidst set uden den karakter, der spilles nu), og vennerne svarer med afsenderens egne data, selvom afsenderen er online (flere pc'er) | `Videresend.lua` |
| `CV` | videresender, ven, karakter, klasse, level, guld, zone, sidst set, xp, efternavn | En offline vens karakter, givet videre af en anden. Bruges kun, hvis sidst set er nyere (v0.31.2) | `Videresend.lua` |
| `XM` | fra, kategori, mål, tid, udløser, stille | Gruppe-milepæl nået (v0.29). Tidligste tid vinder; stille = ingen fest | `Milestones.lua` |
| `XB` | ven, tid, siden, `ind,ind,...`, `ud,ud,...`, største ind, største ud | Guld-børsen (v0.40): totaler i sølv i rækkefølgen fra `IN_CATS`/`OUT_CATS` (nye kategorier lægges sidst, ukendte springes over). Største = `sølv:kategori:tid` eller tom. Nyeste tid vinder | `Boers.lua` |
| `XO` | id, tid, tekst | Anonym sladder (v0.41): et rygte til avisen. **Ingen afsender**: id er tilfældigt hex. Sendes efter 20-120 s og videre af alle ved fuld synk (døgnets rygter). Tekst uden `;` og `\|`, højst 120 tegn/230 bytes; højst 12 pr. dag gemmes | `Rygte.lua` |
| `XC` | ven, `dag=ind:ud,...` | Guld-børsen pr. dag (dansk tid, sølv). Største værdi vinder, deles op ved 255 tegn | `Boers.lua` |
| `XI` | ven, dødsfald-id, slags (`ankh`/`ss`) | Ankh/Soulstone (v0.43): vennen kom tilbage på stedet efter dødsfaldet. Kun dødsfald, der tilhører vennen, kan mærkes. Flytter Skammens hat tilbage | `Dodstyper.lua` |
| `XJ` | ven, id, fra, hvorfor (`duel`/`nej`), tid, level, modstanderens level, zone | Skam-duel (v0.42): ven tabte en duel til hatbæreren (fra) eller sagde nej til den og fik Skammens hat. Kun den udfordredes addon sender den | `Skamduel.lua` |
| `XQ` | ven, tid, sekunder, karakter, level, dræber, zone, live | Rage quit (v0.38): logget ud inden for 2 min. efter et dødsfald. Tid = logout, sekunder = fra døden til logout. Sendes ved næste login med live = 1 (popup hos vennerne, hvis under et døgn gammelt) og ved synk med live = 0. ID = ven-tid | `RageQuit.lua` |

## Ny beskedtype: tjekliste

1. Vælg en ubrugt type (`grep -n 'kind == "XY"' WastedCoast/*.lua`). Sjov-features: `X`-prefix.
2. Beskriv formatet i modulets header-kommentar og tilføj en linje i tabellen ovenfor.
3. Send med `C.Send(msg, true)` for hændelser, og læg en sende-funktion i
   `ns.SendMyExtras`, hvis data skal med ved synk.
4. Modtag: `X`-typer i `ns.HandlePrankMessage` (`Drilleri.lua`), andre i `OnAddonMessage`
   (`WastedCoast.lua`). Valider alle felter.
5. Test afsendelse (`sentWith("XY;")`), modtagelse (`Fire("CHAT_MSG_ADDON", "WCOAST", ...)`) og
   en ødelagt udgave af beskeden.
