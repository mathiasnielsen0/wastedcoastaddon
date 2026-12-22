# Arkitektur

## Filer og indlæsning

WoW indlæser filerne i den rækkefølge, `WastedCoast/WastedCoast.toc` angiver. Alle filer får
samme private tabel `ns` (`local _, ns = ...`).

| Fil | Ansvar |
|---|---|
| `Locale.lua` | `ns.L(tekst)`, `ns.LT(tabel)`, sprogvalg. Skal indlæses først |
| `Locale_en.lua` | `ns.EN`: dansk tekst -> engelsk tekst |
| `Sounds.lua` | Spillernes egne lydfiler pr. event (redigeres af brugeren) |
| `WastedCoast.lua` | Kernen: db, netværk, dødsfald, loot, instanser, trofæer, guld, gear, rep, alle hovedsider, toasts, indstillinger, demo, events og slash-kommandoer. Eksporterer `ns.core` til sidst |
| `Groups.lua` | Grupper, koder, ID'er, admin, skjult kanal pr. gruppe |
| `Drilleri.lua` | Dødsannoncer, Skammens hat, Need-politiet, emote-angreb, held, level-snegl. Dispatcher alle `X*`-beskeder og modul-kommandoer (`ns.PrankSlash`) |
| `Dueller.lua` | Dueller |
| `Bank.lua` | Guild bank og repair |
| `Played.lua` | Spilletid og deaths/hr |
| `Gossip.lua` | Daglig sladder |
| `Rares.lua` | Rare mobs |
| `Stomi.lua` | Stomi-fælden |
| `Haan.lua` | Hån-knappen (prutter) |
| `Lugt.lua` | Lugtemeteret: tæller dine `/fart` på vennerne (hook på `DoEmote`) |
| `Gz.lua` | Gz-knappen (tillykke med levelet) |
| `Hjemmesko.lua` | Hjemmesko-alarmen: zZz på sovende AFK-venner og vækkelyd |
| `Skamduel.lua` | Skam-duellen: hatbæreren udfordrer, taber/nej giver Skammens hat (hook på `AcceptDuel`/`CancelDuel`) |
| `Dodstyper.lua` | Dødsfald efter type (Raid, Dungeon, PvP, Open world, Omgivelser) og Ankh/Soulstone (hook på `UseSoulstone`/`C_DeathInfo.UseSelfResurrectOption`, `PLAYER_ALIVE`). Ankh/Soulstone flytter ikke hatten |
| `RageQuit.lua` | Rage quit-tælleren: logout inden for 2 min. efter et dødsfald, Bus Knud-bonussen |
| `Weekly.lua` | Ugens pokaler |
| `Spilletid.lua` | Timer pr. dag: spilletid pr. ven pr. dag og grafen (side 21) |
| `Milestones.lua` | Gruppe-milepæle (fælles mål og fest-popup) |
| `Videresend.lua` | Online venner giver karakterer, dødsfald og loot videre om offline venner (`QV`/`CV`) |
| `Rygte.lua` | Anonym sladder: rygter, vennerne selv skriver, til avisen og hjemmesiden (uden afsender) |
| `Bis.lua` | BiS-status på Gear-siden: slår gearet op i LoonBiS (globalt `LBIS`) og giver koder, farver og spec til siden i kernen |
| `Lavloot.lua` | Samlet loot fra lave dungeons: afgør om en dungeon er mindst 10 levels under dig (tabel + sete mobs), mærker loot `lo` og deler det op i ture til nyhederne i `Bar.lua` |
| `Avis.lua` | Wasted Coast Tidende: dagens avis ved login (dødsfald, loot, levels og bedrifter med vægt til forsiden) |
| `Bar.lua` | Bande-baren og nyhedslisten (samler nyheder fra alle moduler) |

`tests/wowmock.py` har sin egen kopi af fillisten (`FILES`). Den skal holdes i takt med `.toc`.

## Kernen og modulerne

`WastedCoast.lua` er stor (~8000 linjer) og delt i sektioner med `-- ====`-overskrifter
(`grep -n '^-- [A-ZÆØÅ]' WastedCoast/WastedCoast.lua` giver en indholdsfortegnelse). Filen
er tæt på **Luas grænse på 200 lokale variabler** i ét scope: læg nye ting i et modul eller i
en eksisterende tabel (som `route` og `GAME`), ikke som nye `local` på topniveau.

Moduler indlæses efter kernen og bruger den via `local C = ns.core` (`ROSTER`, `ROSTER_SET`,
`Send`, `Print`, `Name`, `GAME`, UI-byggeklodser som `MakeBox`, `Txt`, `MakeButton` osv.). Har et
modul brug for noget nyt fra kernen, så tilføj det til `ns.core` med en kommentar om versionen.

Kernen kalder modulerne gennem valgfrie hooks på `ns`, altid beskyttet med `if ns.X then`
(modulerne findes ikke endnu, når kernen indlæses):

| Hook | Kaldes når |
|---|---|
| `ns.HandlePrankMessage(kind, t)` | En `X*`-besked kommer ind (videre til `ns.HandleStomiMessage`, `ns.HandleHaanMessage`, `ns.HandleHjemmeskoMessage`, `ns.HandleRageQuitMessage`, `ns.HandleWeeklyMessage` …) |
| `ns.OnBankMessage`, `ns.OnPlayedMessage`, `ns.OnRareMessage` | Deres beskedtype kommer ind |
| `ns.SendMyExtras(light)` | Synk-svar: kalder `ns.SendPrankExtras`, `ns.SendBank`, `ns.SendPlayed`, `ns.SendWeekly` |
| `ns.OnFreshDeath(ev, friend)`, `ns.OnMyDeath(ev)` | Et nyt dødsfald (en vens eller dit eget) |
| `ns.OnFriendHeartbeat(...)` | Livstegn fra en ven |
| `ns.AfterEvent()` | Efter de fleste ændringer (trofæer m.m. tjekkes) |
| `ns.PrankSlash(cmd, arg)` | Ukendt slash-kommando (videre til `ns.StomiSlash`, `ns.HaanSlash`, `ns.GzSlash`, `ns.HjemmeskoSlash`, `ns.RageQuitSlash`, `ns.WeeklySlash`, `ns.AvisSlash`) |
| `ns.GossipSlash`, `ns.BarSlash` | Deres kommandoer |
| `ns.MakePrankDemo`, `ns.ClearPrankDemo` | `/wc4ever demo` og `demo slut` |
| `ns.RefreshUI()` | Kald den efter ændringer, der skal vises |

Moduler laver selv deres egen event-frame (`CreateFrame("Frame")` nederst i filen) og
tickers (`C_Timer.NewTicker`).

## Vinduet

`GROUPS` (`WastedCoast.lua`, sektionen "UI: hovedvindue") definerer de fem faner og deres
undersider. Sidenumrene er historiske: 1-7 er kernens første sider, resten er registreret i
`EXTRA_PAGES[n] = { build = ..., refresh = ... }`, enten i kernen (8-12, 16) eller i et
modul (13 Drilleri, 14 Dueller, 15 Bank, 17 Played, 18 Weekly, 19 Milestones, 20 Avis, 21 Spilletid). En ny side får næste ledige
nummer og indsættes i `GROUPS`.

Der er to udseender: spillets egne rammer (`ns.native`, standard) og addonets mørke stil
(`/wc4ever stil`). `ns.UseNativeSkin()` afgør det. Test begge (`tests/test_drilleri.py WastedCoast classic`).

Nyhedspanelet og bande-baren henter nyheder i `Bar.lua`, sladderen i `Gossip.lua` og avisen i `Avis.lua` (hver linje er et `add(rubrik, vægt, ven, overskrift, tekst, tidspunkt)` i `A.Collect`). Et modul,
der skal give nyheder eller sladder, tilføjes eksplicit der.

## Spilversion

Addonet er kun til **WoW Forever** (interface 16001). `GAME` (`WastedCoast.lua`) har `label`,
`maxLevel` (60), `Plain`, `ItemInfo` og `ItemInfoInstant`.

Forever kører på den moderne motor: ingen combat log for addons, kun `C_Item`, karakterer har
efternavn, max level 60, og nogle værdier er "secret values", som skal gennem `GAME.Plain(v)`,
før de sammenlignes. Addon-beskeder kan være spærret under bosskampe; køen prøver igen.
Brug `pcall` eller nil-tjek for API'er, Blizzard kan finde på at fjerne eller omdøbe.

## Sprog

Al brugertekst står på dansk i koden og pakkes i `ns.L("...")` (eller i en tabel registreret med
`ns.LT`). Den engelske tekst lægges i `Locale_en.lua` med den danske tekst som nøgle, ordret,
inklusive farvekoder og `%s`. `tests/test_language.py` fejler, hvis der dukker dansk op i
engelsk tilstand.
