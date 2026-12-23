# Wasted Coast Forever (WC4ever)

Addon til vennegruppen: grafisk overblik over jer alle, et scoreboard, en oversigt
over alle karakterer hver ven spiller, en loot-tracker for rare og bedre, en
dødstæller, wipe- og boss-tæller pr. instance, egne trofæer, popups, en
levelling-race, dødsstatistik, uheldsrating for rolls, en guldgraf, professions,
gear, reputation og drillerier (dødsannoncer, Skammens hat, Need-politiet,
emote-angreb og held-rangering). Alt synkroniserer mellem jer.

Version 0.48.0. Kun til WoW Forever (interface 16001).

Addonet hed før WC4L. Mappen hedder stadig `WastedCoast`, så jeres gemte data,
indstillinger og synk med venner på en ældre version virker uændret, og
`/wc4l` virker stadig ved siden af `/wc4ever`.

---

## Installation

### Windows, med installeren

1. Pak zip-filen ud (hele den, ikke kun én fil).
2. Dobbeltklik på `install.bat`.
3. Følg anvisningerne. Installeren lægger addonet i WoW Forevers AddOns-mappe.
4. Start WoW, eller skriv `/reload` hvis spillet allerede kører.

### Manuelt (Windows og Mac)

Kopiér mappen `WastedCoast` ind i WoW Forevers AddOns-mappe:

| | Windows | Mac |
|---|---|---|
| WoW Forever | `World of Warcraft\_forever_\Interface\AddOns\` | `/Applications/World of Warcraft/_forever_/Interface/AddOns/` |

Spillede du betaen, kan mappen hedde `_classic_beta_` i stedet. Installeren prøver
`_forever_` og derefter `_classic_beta_`.

Til sidst skal du have: `...\AddOns\WastedCoast\WastedCoast.toc`
(altså `.toc`-filen direkte i mappen, ikke i en undermappe).

### Opdatering

Kør `install.bat` igen (eller overskriv mappen manuelt) og skriv `/reload`.
Dine gemte data bliver ikke slettet. Gamle data fra 0.2 og 0.3 bliver flyttet over
automatisk. Med 0.5 kommer der fem nye faner; de fyldes, efterhånden som I logger ind
med den nye version. Første gang med 0.4 låser addonet de trofæer op, du allerede har
fortjent, uden at vise en byge af popups.
**Alle bør opdatere**, ellers kan nogle ikke se hinandens instans-tal, trofæer
og popups.
**Nye filer:** `Sounds.lua`, mappen `sounds`, (fra 0.6) `Drilleri.lua`, (fra 0.7.2) mappen `media`, (fra 0.9) `Dueller.lua`, (fra 0.10) `Groups.lua` (fra 0.11) `Bank.lua` og `Gossip.lua` (fra 0.13) `Played.lua`, (fra 0.16) `Rares.lua`, (fra 0.18) `Locale.lua` og `Locale_en.lua` (fra 0.20) `Bar.lua` (fra 0.22) `Stomi.lua` og `media/stomi.tga` (fra 0.24) `Haan.lua` og `sounds/prut1.ogg`, `prut2.ogg`, `prut3.ogg` (fra 0.25) `Weekly.lua`, (fra 0.27) `Gz.lua`, (fra 0.28) `Hjemmesko.lua`, (fra 0.29) `Milestones.lua`, (fra 0.30) `Avis.lua` (fra 0.31) `Spilletid.lua` (fra 0.31.2) `Videresend.lua` , (fra 0.34) `StomiAngreb.lua`, (fra 0.37) `Lugt.lua`, (fra 0.38) `RageQuit.lua`, (fra 0.40) `Boers.lua`, (fra 0.41) `Rygte.lua`, (fra 0.42) `Skamduel.lua`, (fra 0.43) `Dodstyper.lua`, (fra 0.45) `Bis.lua` og (fra 0.47) `Lavloot.lua`. Kopiér hele
`WastedCoast`-mappen.

---

## Vinduet

Åbn med WC4ever-logoet ved minimappet eller `/wc4ever`. Der er fem faner, og hver har
nogle små undersider lige under fanerne:

| Fane | Undersider |
|---|---|
| **Venner** | Kort (forsiden), Karakterer, Gear, Professions, Reputation, Guld |
| **Rangliste** | Scoreboard, Spilletid, Timer pr. dag, Race, Dueller, Bank & repair |
| **Loot** | Loot, Rolls |
| **Død** | Statistik, Instanser |
| **Sjov** | Avisen, Trofæer, Drilleri, Ugens pokaler, Milepæle |

Klik på en vens kort for at se vennens karakterer. Venner online har en grøn kant. De offline står
tre på en række med, hvornår de sidst var online, i hjørnet. Er der plads til flere i gruppen, står
der et **Inviter en ven**-kort til sidst, som åbner gruppevinduet med koden.

I højre side af vinduet står **nyhedspanelet**, uanset hvilken fane du er på. Det er de samme
nyheder som på bande-baren (levels, dødsfald, loot, trofæer, rare mobs, dueller og stomi), men
de **100 seneste**, også dem ældre end et døgn. Hver nyhed har et ikon for, hvad der skete (loot
viser itemets ikon), og tiden står i sin egen kolonne. Knapperne øverst filtrerer: **Alle**,
**Død**, **Loot**, **Level** og **Sjov** (trofæer, rares, dueller, stomi, prutter og pokaler).
Scroll med musehjulet. Musen over en loot-linje viser itemets tooltip, og shift-klik linker
itemet i chatten.

Vinduet bruger spillets egne rammer, faner og knapper, så det ligner resten af Forevers
UI: titellinje med logoet som portræt, fanerne hængende under vinduet og røde knapper
forneden. Vil du hellere have addonets egen mørke stil, så skift med `/wc4ever stil` og
skriv `/reload` bagefter.

---

## Første gang: dit navn og din gruppe

Første gang du logger ind, åbner addonet vinduet **"Kom i gang"**:

1. **Skriv dit navn.** Det er det navn, vennerne ser. Du kan altid ændre det
   (knappen "Gruppe" nederst i vinduet eller `/wc4ever gruppe`). Bag navnet får du
   et fast, unikt ID, så dine data følger dig, selvom du skifter navn.
2. **Deltag i en vens gruppe:** indsæt koden, du har fået (den ligner
   `WC-ABCD-EFGH-JKLM-NPQR`), og tryk "Deltag".
   **Eller opret en ny gruppe:** du bliver admin og får en kode, som du sender til
   dine venner. Koden står altid i gruppevinduet, klar til Ctrl+C.

Navnet og gruppen gælder hele din konto, så alle dine karakterer bliver koblet til dig.
Der er plads til 10 venner i vinduet. Man er med i én gruppe ad gangen; indsætter du en
ny kode, skifter du gruppe.

**Admin** (den, der oprettede gruppen) kan fjerne medlemmer i gruppevinduet og tage
dem ind igen. En fjernet spiller forsvinder hos alle og kan ikke melde sig ind igen
med koden. WoW har ingen kryptografi, så det holder blandt venner, men er ikke
skudsikkert mod en, der virkelig vil snyde.

**De oprindelige 8 venner** (Mikkel, Mathias, Nick, Andreas, Frode, Søren, Rasmus og
Jeppe) behøver ikke gøre noget: ved opdateringen bliver I automatisk til gruppen
"Wasted Coast" med Mathias som admin, og al jeres historik er der stadig. Gruppen
bruger den samme skjulte kanal som før, så venner på en ældre version stadig ses.
Installerer en af jer forfra, så skriv dit navn præcis som før (fx Nick) og indsæt
gruppens kode (`WC-WASTED-COAST`, står også i Mathias' gruppevindue), så får du dit
gamle ID og din historik tilbage.

### Spil fra flere computere (fra 0.48)

Har du addonet på to pc'er (fx en stationær og en bærbar), så log ind på den nye pc og
skriv **dit navn præcis som på den gamle** og den samme gruppekode. Så er du den samme ven
begge steder, og de to pc'er holder hinanden opdateret gennem vennerne:

- Når du logger ind, sender vennerne dig det, de ved om *dig selv*, som den nye pc mangler:
  dine andre karakterer (level, guld, zone, sidst set), dine dødsfald og din loot. Store huller
  fyldes op lidt ad gangen (25 ad gangen, resten ved næste synk 10 minutter senere).
- Er dine to pc'er online samtidig, ser de også hinandens karakterer direkte.
- Den karakter, du spiller lige nu, styrer pc'en selv. Det, din anden pc siger om den, bruges ikke.
- Trofæer, instans-tal, rolls og guldgraf følger ikke med fra den gamle pc, men trofæerne låses
  igen op af sig selv ud fra dine dødsfald, din loot og dine levels.
- Vil du have **alt** med fra start, så kopier filen `WastedCoast.lua` fra den gamle pc's
  `WTF\Account\<KONTONAVN>\SavedVariables` til samme sted på den nye pc, før du logger ind.
- Det kræver, at de venner, der er online, har version 0.48 eller nyere.
- Websitet gemmer ikke en fil, der er under halvt så stor som den, siden allerede har (fx fra en
  ny pc, der ikke har fået vennernes data endnu). Er der ikke sendt noget i 2 døgn, tages den alligevel.

I behøver ikke være i samme guild: hver gruppe har sin egen skjulte kanal
(se "Sådan virker synkroniseringen"). Beskeder fra spillere uden for gruppen
ignoreres, også i guild og party.

Skriv `/wc4ever` for at åbne vinduet. Indstillingerne finder du under **Options >
AddOns > Wasted Coast Forever**, med knappen "Indstillinger" nederst i vinduet eller med
`/wc4ever config`. Vil du se, hvordan det ser ud med data i,
så skriv `/wc4ever demo` (og `/wc4ever demo slut` for at fjerne det igen).

---

## Hvad kan det?

### Overblik
Vennerne er delt i to grupper: **Online** øverst og **Offline** nedenunder.
De online venner har et stort kort med klasse-ikon, navn, den karakter vedkommende
spiller (fornavn og efternavn), level, zone, online-prik, antal dødsfald, antal
rare+ loot (med bar), antal karakterer og titler. De offline venner har et lille,
dæmpet kort med "OFFLINE", karakteren og hvornår de sidst var online (senest set
øverst). Hold musen over et kort for at se alle vennens karakterer, "værste fjende"
og seneste loot. Klik på et kort for at se alle karakterer. Nederst står de seneste
dødsfald og det seneste loot, når der er plads.

### Bande-baren
En lille bjælke, der altid er på skærmen (som standard øverst i midten), også når
hovedvinduet er lukket:

- **Ét ikon pr. ven, der er online**, i klassefarve. Level står i hjørnet, og en tynd ring rundt
  om ikonet fyldes med XP'en i det nuværende level (fuld guldring på max level). Den, der bærer
  **Skammens hat** (døde sidst eller tabte en skam-duel), har en lille hat på ikonet.
- **Hold musen over et ikon** for at se karakter, level, zone, hvad vennen laver (i en dungeon,
  døde lige til en kylling, fik ny loot, dingede ...) og hvor mange gange vennen er død i dag.
  Klik for at åbne vennens karakterer.
- **De 5 seneste nyheder** står under ikonerne, det nyeste øverst: levels, dødsfald (de pinlige
  bliver kaldt pinlige), loot, trofæer, rare mobs og dueller. Hver linje har et lille ikon for
  typen (kranie, sværd, item ...), så man kan se dødsfaldene uden at læse, og tiden står for sig
  selv yderst til højre. Navne står i klassefarve og det vigtige (dræberen, itemet, trofæet) lyser
  op. Musen over en loot-linje viser itemets tooltip, og shift-klik linker itemet i chatten. Prut og
  gz sker kun fra popupperne, ikke ved at klikke på nyhederne.
- WC4ever-logoet til venstre åbner hovedvinduet. Til højre står, hvor mange venner der er online
  (uden nyhederne står tallet ved logoet).
- **Pilen øverst til højre** folder nyhederne ind og ud, og valget huskes. Foldet ind står kun den
  nyeste nyhed, men når der sker noget vigtigt (dødsfald, gank, levels, trofæer, epic loot, ugens
  pokaler, stomi og prutter), folder baren sig ud i 15 sekunder. Klik på pilen imens for at holde
  den åben. Alle starter foldet ud.
- **Guild-chat:** når nogen skriver i guild-chatten, lyser baren grønt op og blinker et par
  sekunder, så du opdager det, selv om chatvinduet er gemt væk. Dine egne beskeder tæller ikke.
  Slå det fra med afkrydsningen **Guild-chat** i indstillingerne eller `/wc4ever bar guild`.

Træk i baren for at flytte den, og højreklik for indstillingerne. Under **Indstillinger** kan
du slå baren og nyhederne til og fra og låse baren. Det kan også gøres med `/wc4ever bar`
(vis/skjul), `/wc4ever bar lås`, `/wc4ever bar nyheder`, `/wc4ever bar fold` (fold nyhederne ind/ud), `/wc4ever bar guild` (lys op ved guild-chat til/fra) og `/wc4ever bar nulstil` (tilbage
øverst på skærmen). Baren bygger kun på data, addonet allerede har, så den sender intet ekstra.

### Scoreboard
Alle venner i en rangliste. Klik på en kolonne for at sortere (klik igen for at
vende rækkefølgen): navn, højeste level, antal karakterer, døde (delt i **PvE** og
**PvP**), loot, point og guld. Guld er summen af alle vennens karakterer. Førstepladsen får guldkant, og
din egen række er markeret.

**Point = loot x 5 + højeste level - døde x 3.**

### PvP- og PvE-dødsfald
Alle dødsfald deles op i **PvP** (slået ihjel af en anden spiller eller dennes pet)
og **PvE** (mobs, bosser, fald, lava og alt andet). Opdelingen sendes med til
vennerne og står på kortene ("Døde: 12 (3 PvP)"), i Ranglisten (kolonnerne PvE og
PvP), under Karakterer og Spilletid (fx "9+3" = 9 PvE og 3 PvP), i deaths/hr
(PvE og PvP pr. time i tooltippen), i dødsstatistikken ("Farligste spiller") og i
seneste dødsfald. PvP-dødsfald får deres egne dødsannoncer, trofæerne *Ganket* og
*Kanonføde* og titlen **Gank-offeret**. Dødsfald fra før 0.15 tæller som PvE.

### Dødsfald efter type
Fra 0.43 får hvert dødsfald også en type:

| Type | Hvornår |
|---|---|
| **Raid** | Død inde i en raid (også fald og lava derinde) |
| **Dungeon** | Død inde i en dungeon |
| **PvP** | Slået ihjel af en spiller, eller død i en battleground eller arena. PvP vinder over alt andet |
| **Open world** | Slået ihjel af et mob ude i verden (eller af noget ukendt) |
| **Omgivelser** | Fald, drukning, udmattelse og lava ude i verden |

Oven i typen kan et dødsfald få mærket **Ankh** eller **Soulstone**: du kom tilbage på stedet med
shamanens Reincarnation (Ankh) eller en warlocks Soulstone uden at løbe tilbage til liget. Addonet ser
det, når du trykker på knappen i døds-popuppen, og sender det til vennerne. Bliver du genoplivet af en
anden (priest, paladin, druid), er det ikke Ankh/Soulstone.

**Skammens hat:** et Ankh/Soulstone-dødsfald tæller stadig som et dødsfald (kirkegården, tal,
trofæer), men det flytter ikke hatten. Hatten er til den, der skulle løbe hele vejen tilbage til
liget. Den, der havde hatten før, får den igen, så snart beskeden om Ankh/Soulstone kommer.

Typerne står i dødsstatistikken under Død, som mærker ved seneste dødsfald (fx `[Raid]`,
`[Soulstone]`), i dødsbeskeden i chatten og i tooltippen på hver vens kort. Dødsfald fra før 0.43
gættes ud fra zonen (kendte raids og dungeons). Ankh/Soulstone kan ikke gættes bagud.

### Karakterer
Vælg en ven til venstre og se **alle karakterer vedkommende har været logget ind
med** (fornavn og efternavn): level, døde, rare+ loot og hvornår karakteren sidst var online og hvor.
Hold musen over en karakter for guld og flere detaljer. Har en ven mange
karakterer, kan du rulle med musehjulet. Knappen "Se loot" hopper til lootlisten
filtreret til den ven.

En karakter dukker først op, når vennen har logget ind med den og addonet var
aktivt (eller når vennens andre klienter sender den under synk).

### Loot
Alle loot wins af kvalitet **rare eller bedre**, nyeste først. For hver vinder
ses item (med ikon og farve), hvem der vandt det (ven og karakter), **hvordan**
og **hvor**:

- **Hvordan:** Need, Greed, Disenchant, Roll (roll-sejr uden kendt valg) eller
  Drop (looted direkte, fx boss-drop uden roll eller fra loot master)
- **Hvor:** Dungeon, Raid, Verden eller PvP, plus zonens eller instansens navn

Filtrér på type (Alle, Dungeon, Raid, Verden, PvP) og på ven. Hold musen over et
item for Blizzards egen tooltip, og shift-klik for at sætte linket i chatten.

Hvad der **ikke** tæller: items fra quests, bytte og crafting, items andre
vinder, og crafting-materialer (fx Void Crystals fra disenchant). Vil du kun have epic og bedre,
så skriv `/wc4ever loot epic` (og `/wc4ever loot rare` for at gå tilbage).

### Toasts for rare/epic loot og rare mobs
Når en ven får et **rare** (blåt), **epic** (lilla) eller legendary item, får alle
en popup øverst på skærmen med vennens fulde karakternavn (fornavn + efternavn)
og item-linket, farvet efter kvaliteten. Det samme sker, når en ven **dræber et
rare eller rare elite mob**: popuppen viser mobbets navn, level og zone. Er flere
venner med til drabet, kommer den kun én gang. Rare mobs ses via target, focus,
mouseover, gruppens targets og nameplates, så hav mobbet i target, når det dør.
Slå dem fra hver for sig med `/wc4ever loottoast` og `/wc4ever raretoast`.

### Samlet loot fra lave dungeons
Farmer du en dungeon, der er langt under dit level (fx level 60 i Zul'Farrak), bliver
nyhederne ikke fyldt med hver eneste ting. Lootet fra turen samles i én linje på bande-baren og
i nyhedspanelet, **"Mathias fik 14 ting i Zul'Farrak"**, som tæller op, mens du farmer. Hold
musen over linjen for at se tingene. De enkelte ting giver ingen toast, chat-linje eller lyd,
heller ikke epics. Alt tæller stadig i Loot-fanen, rolls, avisen og sladderen.

- **Reglen:** dit level er mindst 10 over dungeonens. Dungeonens level er slutbossens level i de
  klassiske dungeons (Zul'Farrak er 48, så det gælder fra level 58), eller det højeste level på de
  mobs, du har set derinde, hvis det er højere. Det fanger også Forevers nye og ombyggede dungeons.
  Raids og verden vises altid som før.
- **En tur** er samme ven i samme dungeon med højst en time mellem to ting. Får man kun én ting,
  står den som en almindelig loot-linje.
- Det gælder for alle i gruppen, der har version 0.47 eller nyere. Loot fra ældre versioner står
  som før.

### Instanser
Vælg en ven og se, hvor mange gange vedkommende har **klaret** hver dungeon og
raid (clear), hvor mange **wipes** der har været, og hvor mange af instancens
bosser der er dræbt (fx 3/4). Klik på en instance for at se **hver boss** med
antal kills. Slutbossen er markeret med en stjerne, og det er den, der giver en
clear. Hold musen over en instance for en hurtig oversigt.

- **Wipe:** alle i din gruppe (eller 90 % i en raid) er døde eller spøgelser, og
  der har lige været kamp. Hver spiller får sit eget wipe talt med.
- **Boss kill:** registreres via spillets boss-events og via kamploggen. Navnene
  på bosserne står i addonet på engelsk, så det virker med en engelsk klient.
  Instanser, addonet ikke kender, tæller stadig wipes og bosser, men aldrig clears.

### Trofæer
28 egne achievements til gruppen, fx *Første til at dø*, *Tyngdekraften vinder*
(dø af fald), *AFK midt i en pull*, *Gulvet er lava*, *Hat-trick*, *Ærkefjenden*,
*Healeren er ikke hjemme*, *Wipe-veteran*, *Lilla fingre* og *Nattergalen*.
Når du låser et op, kommer der en guldfarvet popup i Blizzard-stil, og vennerne
får en lille besked om det. Fanen **Trofæer** viser alle trofæerne, hvem der har
dem (hold musen over), og du kan skifte mellem venner. Rul med musehjulet.

### Race
En bar pr. ven, der viser, hvem der er længst fremme (vennens karakter med
højest level, inkl. XP-procent). Den forreste har guldkant, og barren bliver
guld ved max level (60).

### Spilletid (Rangliste > Spilletid)
Spilletiden (`/played`) for hver ven og hele gruppen tilsammen, og **deaths/hr**:
dødsfald pr. times spilletid. Klik på en ven for at se spilletid, dødsfald og
deaths/hr på hver af vennens karakterer (med fornavn og efternavn). Spilletiden
måles automatisk lidt efter login (uden at skrive "Total time played" i chatten),
tæller videre, mens du spiller, og sendes til de andre hvert kvarter og ved synk.
Deaths/hr regnes kun på karakterer med kendt spilletid og mindst en halv times
spil. Spilletiden kan også ses i karakter-tooltippen under Venner > Karakterer.

### Timer pr. dag (Rangliste > Timer pr. dag)
En graf over, hvor meget hver ven har spillet hver dag, lidt ligesom guldgrafen. Hver
ven måler sin egen spilletid (alle karakterer lagt sammen) og sender tallene til de
andre. Målingen starter den dag, du får versionen: spilletid fra før tæller ikke, og
en gammel alt, du logger på første gang, giver ikke en kæmpe dag. Dagen følger dansk
tid. Vælg 7, 14, 30 eller 90 dage, og skift mellem **Pr. dag** og **Samlet** (spilletiden
lagt sammen hen over perioden). Klik på et navn for at skjule eller vise vennen, hold
musen over et navn for at se i dag, i perioden, snit pr. dag og den længste dag, og
hold musen over en dag i grafen for at se alles tal den dag. `/wc4ever timer` viser
de sidste 7 dage i chatten.

### Statistik (under Død)
**Dødsstatistik:** fordelingen mellem PvE og PvP, dødsfald efter type (Raid, Dungeon, PvP, Open world, Omgivelser og Ankh/Soulstone), de tre mobs, der har slået flest af jer ihjel,
de tre spillere, der har ganket jer mest, de tre farligste zoner, de tre med flest **deaths/hr** og **faldskade-kongen** (flest dødsfald af fald). Ud for hver står, hvem der
er døde til den. Til højre står **seneste dødsfald**: hvem (med karakterens fornavn og efternavn), hvornår, hvad der
slog dem ihjel og hvor.

### Rolls (under Loot)
**Uheldsrating for rolls:** hver gang du vælger Need, Greed eller Disenchant på et
item, tæller det som et roll. Addonet gemmer, hvor mange du har deltaget i, hvor
mange du vandt, og selve tallene du slog. **Need tabt** er andelen af dine
*need*-rolls, du ikke vandt (fra 5 need-rolls); greed og disenchant tæller ikke med.
**Snit** er dit gennemsnitlige roll (held er 50,5). Den med højest need-tabt-procent
står øverst og får titlen *Uheldsfuglen*.

**Seneste need** (fra 0.33) er din track record for de seneste 10 items, du har
needet på: grønt **V** for vundet og rødt **T** for tabt, nyeste til højre. Et need
tæller som tabt, når en anden vinder itemet, eller hvis der ikke kommer en sejr
inden for 3 minutter. Hold musen over en ven for at se fx "3 vundet, 7 tabt" og en
eventuel stime ("Tabt de sidste 4 i træk"). Websitet viser det samme som prikker
på hvert vennekort og *Need tabt* i ranglisten.

**Need / Greed og Pass** (fra 0.21): addonet skelner mellem dine valg. Kolonnen
*Need / Greed* viser, hvor mange gange du har trykket hvad, og *Pass* hvor mange
items du har passet på (også automatiske pass). Hold musen over en ven for at se,
hvor mange need-, greed- og disenchant-rolls der blev vundet, og vennens need-andel.
Den med højest need-andel (mindst 5 rolls) får sit need-tal i orange: gruppens
need-goblin. Tallene tæller fra 0.21; venner på en ældre version vises med `-`,
indtil de opdaterer, og deres samlede tal virker som før.

### Guld
En graf over hver vens samlede guld over tid. Guldet huskes pr. karakter, og
grafen lægger alle vennens karakterer sammen, hvor dem, der ikke er logget på,
tæller med deres senest kendte guld. Så hopper grafen ikke, når nogen spiller en
alt. Der måles, mens du spiller (højst hvert 10. minut pr. karakter, og kun når
guldet har ændret sig), og målingerne sendes til vennerne. Grafen starter, da
målingerne pr. karakter begyndte, så en kort periode vises med klokkeslæt. Vælg
7, 30 eller 90 dage eller det hele, og klik på et navn for at skjule eller vise vennen. Hold
musen over et navn for at se, hvor meget vennen har tjent eller brugt i perioden.

### Guld-børsen (Loot > Guld-børs)
Hvor kommer guldet fra, og hvor bliver det af? Fra 0.40 tæller addonet hver gang dit guld
ændrer sig og sorterer det efter, hvad du havde gang i:

- **Indtægter:** loot (også din andel af delt loot i gruppen), quests, salg hos vendor,
  auktionshuset (penge fra et AH-salg i posten), post, handel, guild bank og andet.
- **Udgifter:** repair, køb hos vendor, træning, fly, auktionshuset (depositum og bud),
  post og COD, handel, guild bank og andet.

Siden viser tjent, brugt og netto for hver ven (sortér med *Tjent*, *Brugt* og *Netto*), og
hold musen over en ven for at se alle kategorier, guld pr. time spillet og den største
enkelte indtægt og udgift. Til højre står *Børsnyt*: Børshajen, Ødelandet, Timelønnen,
Flyvebjørnen, Den evige elev, bandens største guldkilde og bandens sorte hul.
`/wc4ever børs` viser listen i chatten.

Hver ven måler kun sine egne penge, fra den dag de får 0.40. Guld, du sender til dine egne
alts med posten, tæller både som udgift og indtægt. Endnu mere statistik (kurser, bedste og
værste dag, rekorder og titler) står på [skammenshat.dk/boers](https://skammenshat.dk/boers).

### Professions
Hvem kan crafte hvad: en linje pr. profession med hver ven og deres bedste skill.
375 er guld. Hold musen over en linje for at se alle karakterer med den.

### Gear
Hver karakters gennemsnitlige item level, hvor godt gearet er ifølge
[Loon Best In Slot](https://www.curseforge.com/wow/addons/loon-best-in-slot) (LoonBiS, Forever-udgaven) og hvilke slots
der mangler enchant (hoved, skuldre, bryst, ben, fødder, håndled, hænder, kappe,
våben og off-hand-våben eller skjold; ringe tæller ikke). Gear måles, når du logger
ind og når du skifter udstyr. Filtrér på ven, sortér efter item level eller BiS, og
rul med musehjulet.

**BiS-bjælken** har én firkant pr. slot i LoonBiS' farver:
orange = Raid BiS, lilla = Raid alt, blå = Pre-raid BiS, grøn = Pre-raid alt og
grå = ikke på listen. Tallet ved siden af er "på listen / slots med noget i", fx
`9/16`. Hold musen over rækken for at se slot for slot, hvilken ting det er, og
hvilken spec der er regnet med.

- Hver ven regner sin egen status ud med den spec, de har valgt i LoonBiS (`/bis`).
  Har de ikke valgt en spec af deres egen klasse, bruges den spec, der passer bedst.
- Har vennen ikke LoonBiS, men du har, regner din LoonBiS det ud ud fra deres
  item-id'er. Har ingen af jer det, står der "ingen LoonBiS".
- LoonBiS' lister er til level 60. En leveler uden noget på listen viser bare
  "leveler stadig".

### Reputation
For hver ven: hvor mange fraktioner vennen er exalted med på mindst én karakter. Hold
musen over et felt for at se hvilke, og med hvilke karakterer.

### Dueller (Rangliste > Dueller)
Alle dueller, du er med i, bliver talt: vundet, tabt, og om nogen flygtede. Ranglisten
viser sejre, tab, sejrsprocent, stillingen mod vennerne og den aktuelle stime (+3 = tre
sejre i træk). Hold musen over en ven for at se alle modstandere, også dem uden for
vennegruppen. Til højre står det indbyrdes regnskab mellem vennerne (rækken mod
kolonnen, grøn = rækken fører) og de seneste dueller. Når to venner duellerer, får de
andre en popup med stillingen.

### Skam-duellen: dueller om Skammens hat

Bærer du **Skammens hat**, kan du slippe af med den ved at udfordre en ven til duel
(højreklik > Duel). Taber vennen, får vennen hatten. **Siger vennen nej** til duellen (eller
lader den løbe ud), får vennen også hatten. Vinder vennen, bliver hatten hos dig.

- Det gælder **kun, når I er højst 2 levels fra hinanden**. Ellers er det en helt almindelig duel.
- Den udfordrede får en advarsel og en popup, når udfordringen gælder hatten, og hatbæreren får
  at vide i chatten, om duellen gælder.
- Når hatten skifter hoved, får hele banden en popup, og det står i nyhederne og i hattens
  historik på skammenshat.dk. Tiden med hatten tæller i hattens hall of shame.
- Det er den udfordredes addon, der afgør det (kun den ser udfordringen og svaret), så den
  udfordrede skal have version 0.42 eller nyere.

### Bank & repair (Rangliste > Bank & repair)
**Guild bank:** hvem har taget mest ud af guild banken, og hvem har lagt mest i den.
Både guld og ting tæller; ting regnes om til deres vendor-pris, så en stak Major Healing
Potions vejer mere end en grå klud. Skift mellem *Taget*, *Lagt* og *Netto* (lagt ind
minus taget ud) øverst. Under listen står titlerne *Bankrøveren*, *Bankens bedste ven*,
*Snylteren* og den ting, der er hævet flest af. Hold musen over en ven for at se guld og
ting hver for sig og vennens yndlingsting i banken.

**Repair:** hvor meget hver ven har betalt for at reparere, hvor meget guild banken har
betalt (Repair med guildens penge), antal reparationer og den største enkelte regning.
Titlerne er *Rustbunken*, *Guildens regning* og *Største regning*.

Hver ven måler kun sine egne handler, så alle skal have 0.11 for at tælle med, og der
tælles fra det tidspunkt, man opdaterer. Spillets egen bank-log bruges ikke, fordi den
kun gemmer de seneste handler og ikke har præcise tider. Totalerne sendes som én lille
besked efter et bank-besøg og ved synk. Tager eller lægger en ven mindst 50g, eller får
en repair-regning på mindst 15g, står det i chatten hos de andre (kan slås fra med
annonceringerne).

### Drilleri
Fanen samler alt det, der er lavet for at genere hinanden:
- **Held-rangering:** hvem har haft de bedste rolls på det seneste. Addonet gemmer
  dine seneste 30 rolls (need/greed og `/roll` 1-100) og sammenligner snittet med
  rent held. *Held 80%* betyder, at dine rolls er bedre end 80% af, hvad tilfældighed
  ville give; 50% er helt normalt. Kræver mindst 5 rolls. Den heldigste får titlen
  *Fætter Højben*.
- **Skammens hat:** den, der døde sidst, bærer hatten (den grimme lilla troldmandshat på kortet og bande-baren),
  indtil en anden dør. Fanen viser, hvor længe hatten har siddet, og hvem der har
  båret den længst i alt. Hatten kan også skifte hoved ved en skam-duel (se nedenfor).
- **Emote-angreb:** klik på en ven (eller skriv `/wc4ever angrib nick`) for at sende en
  tilfældig fornærmelse. Vennen får en popup, og står I sammen (i gruppe eller med
  vennen som target), laver din karakter også en rigtig emote. Én gang pr. 15
  sekunder.
- **Need-politiet:** når du vinder noget på need, holder addonet øje med det. Tager du
  det på, er du frikendt. Sælger, disenchanter eller giver du det væk uden at have haft
  det på, eller ligger det ubrugt i tasken i 3 dage, bliver du hængt ud hos alle.
- **Level-snegl:** den, der er længst bagud i level (højeste karakter), får en snegl
  ved navnet på kortet (det er en skildpadde; WoW har ingen snegle-ikoner) og titlen
  *Level-snegl*. Hold musen over kortet for at se, hvor længe det er siden sidste
  level. Står der "mindst", har addonet ikke set selve level-up'et endnu.

### Stomi-fælden
Den gamle leg, bare i WoW. **Højreklik** på en ven under Sjov > Drilleri og vælg et
angreb i menuen (eller skriv `/wc4ever stomi nick`). Den klassiske popup virker sådan:

1. Vennen får en popup med noget, man har lyst til at sige ja til: en gave med et rigtigt
   item fra din taske, lidt af dit guld, en summon til din zone, en gruppe-invite, en
   dungeon-carry eller (hvis vennen er død, og du kan rezze) en rez. Navnet er din karakters.
2. Popuppen dukker op med en **stor JA-knap lige under musen** og en **lille "nej"** i hjørnet.
3. I samme øjeblik vennen trykker ned på JA, skifter spørgsmålet til **"HAR DU STOMI?"**.
   Slipper vennen knappen, er det et ja. Den eneste udvej er den lille nej.
4. Ja = **stomi i 24 timer**: en stomipose på vennens ikon i bande-baren, en toast og en
   besked hos alle, en linje i nyhederne og i dagens sladder, og tællere for flest givne og
   flest modtagne stomier nederst i Emote-angreb-boksen.

Du kan sætte én fælde i **timen**, og en ven, der allerede har stomi, kan ikke få en til.
Popuppen kommer aldrig midt i kamp (den venter, til kampen er slut), og knapperne gør intet
i spillet: der bliver ikke invitet, summonet, rezzet eller handlet noget. Vil du være fri,
så slå **Stomi-fælden** fra i indstillingerne (eller `/wc4ever stomi fra`). Se, hvordan
den ser ud, med `/wc4ever stomi test` (giver ikke stomi og sendes ikke).

#### Stomi-angreb, der ligner spillet (fra 0.34)
Den klassiske popup var blevet lidt for nem at genkende. Derfor kan du nu vælge et angreb, der
ligner helt normale ting i spillet. Angrebet **lægges i stilhed** hos vennen og springer først,
når der sker noget ægte, der passer (tidligst 2 minutter efter og højst 24 timer efter). Så kan
ingen koble det til, at du lige har klikket på noget, og afsenderen vises først bagefter.

| Angreb | Hvornår det springer | Hvad vennen ser |
|---|---|---|
| **Fake loot-roll** | Vennen er i en gruppe, og der bliver rullet om loot, eller nogen looter et grønt item eller bedre | Et ekstra need/greed-roll, der ligner spillets eget, med et troværdigt item, der passer til vennens level: det item, der lige bliver rullet om, dit bedste item fra tasken, hvis det passer, eller et item fra loot-historikken på vennens level. **Need** eller **Greed** = stomi: itemmet bliver til **[Stomipose]**, i samme øjeblik knappen trykkes ned, rammen bliver stående i 10 sekunder med "Du vandt: [Stomipose]", og chatten viser det hele som et rigtigt roll. Pass = slap |
| **Delt quest** | Vennen er i en gruppe og tager imod eller afleverer en quest | "En fra gruppen starter questen ..." (navnet er altid en tilfældig fra vennens party eller raid) med en quest fra din egen log (en, vennen ikke selv har) og spillets Accept/Decline. Accept = stomi |
| **Summon** | Vennen er i en gruppe, uden for instancer og i en anden zone end dig | En summon til din zone med spillets nedtælling og Accept/Cancel. Accept = stomi |
| **Mob-loot** (fra 0.35) | Næste gang vennen looter et mob, også solo | En ekstra **[Stomipose]** øverst i loot-vinduet (de rigtige ting rykker en plads ned). Auto-loot slås fra, mens fælden venter, og til igen bagefter (kun hvis det var slået til). Looter vennen stomiposen, har vennen stomi. Lukker vennen vinduet uden at tage den, slap vennen |
| **Falsk mail** (fra 0.36) | Næste gang vennen åbner en postkasse | Et brev fra din karakter øverst i indbakken med et venligt emne og en **[Stomipose]** vedhæftet. Tager vennen posen, har vennen stomi. Lukker vennen postkassen uden at tage den, slap vennen |

Teksterne og knapperne bruger spillets egne ord, så de står på samme sprog som resten af spillet.
I quest og summon skifter teksten til **"HAR DU STOMI?"**, i samme øjeblik musen trykkes ned på
Accept. Samme regler som før: én fælde i timen, intet sker i spillet, ingen fælder midt i
kamp, og **Stomi-fælden** i indstillingerne slår også angrebene fra. Hold musen over vennen under
Drilleri for at se, om din fælde stadig ligger og venter. Prøv dem selv med
`/wc4ever stomitest 1` til `6` (1 klassisk popup, 2 fake loot-roll, 3 delt quest, 4 summon,
5 stomipose i loot-vinduet næste gang du looter et mob, 6 falsk mail næste gang du åbner en
postkasse). Testene giver ikke stomi og sendes ikke.

**Stomi-statistik** (fra 0.36): knappen **Statistik** i Emote-angreb-boksen (eller
`/wc4ever stomistat`) viser, hvem der oftest falder i fælden, hvem der lægger flest fælder (og
hvor mange der fanger), og hvilken fælde der virker bedst, med procent. Vennen skal have version 0.34 eller
nyere; ellers springer angrebet aldrig (brug den klassiske popup).

### Hån-knappen: prut af de døde
Når en ven dør, har dødsannoncen en lille **Prut**-knap i højre side (annoncen bliver
stående, mens musen er over den). Et klik sender vennen en **pruttelyd** og en lille
hilsen, fx *"Mathias prutter af dig."* eller *"Mathias holder et minuts prutten for dig."*,
som popup og i chatten. Du hører selv pruttet med, og står vennen lige ved siden af dig,
laver din karakter også spillets egen `/fart` på vennen.

- Du kan også klikke på dødsfaldet i bande-barens nyheder eller i nyhedspanelet, eller
  skrive `/wc4ever prut` (den ven, der døde senest) eller `/wc4ever prut nick`.
- Kun i **15 minutter** efter dødsfaldet, **én prut pr. dødsfald** fra hver ven og højst
  én prut hver **20. sekund**.
- Prutterne tælles: bande-barens tooltip viser prutter givet og fået, nyhederne viser
  *"Mathias pruttede af Nick"*, sladderen hænger den værste prutter ud, og
  `/wc4ever prut tal` viser, hvem der har givet og fået flest.
- Vil du være fri, så slå **Prutter mod dig** fra i indstillingerne (eller
  `/wc4ever prut fra`). Så kommer der ingen lyd og ingen popup fra vennerne, kun en linje
  i chatten. Men så er du en **frygtsom prut-nægter**: du får en **straffeprut hvert 5.
  minut**, så længe du er logget ind, og vennerne kan se det i nyhederne og i
  bande-barens tooltip. Slå prutter til igen, så stopper det.
- Lyden er en af tre pruttere, der følger med i `sounds` (`prut1-3.ogg`). Vil du have din
  egen, så skriv `haan = { "minprut.ogg" }` i `Sounds.lua`. `/wc4ever prut test` afspiller
  en prut og viser popuppen kun hos dig.
- **Nye lydfiler kræver, at spillet genstartes helt** efter opdateringen. `/reload` er
  ikke nok, før WoW kan finde pruttefilerne.

### Lugtemeteret: hvem prutter mest?

Hver gang du laver spillets egen `/fart` på en af vennernes karakterer, tæller addonet det.
Det virker med `/fart` på dit target, `/fart nickchar` med et navn og emote-angrebet, der
prutter. Prutterne fra hån-knappen lægges til, så Lugtemeteret viser alle prutter.

- `/wc4ever lugt` viser i chatten, hvem der har pruttet flest gange, hvem der er blevet
  pruttet af flest gange, og det værste par.
- [skammenshat.dk](https://skammenshat.dk) har en Lugtemeter-sektion med begge lister og en
  matrix over, hvem der prutter på hvem.
- Kun dine egne prutter tælles hos dig. Tallene synkroniseres til vennerne (og videre til
  websitet). Højst én prut hvert 1,5 sekund tæller.
- **Hævnprutter** (fra 0.39): har en ven lige pruttet på dig (`/fart` eller prut-knappen),
  og prutter du tilbage inden for **2 minutter**, er det en hævnprut. Du får en besked, vennen
  får en **HÆVNPRUT**-popup, og de andre ser det i chatten. Svarer vennen igen på hævnen, er
  det en **modhævn**. Én prut giver ret til én hævn. Lugtemeteret viser, hvem der har flest
  hævnprutter.

### Gz-knappen: sig tillykke med levelet
Prutternes venlige modstykke. Når en ven stiger i level, har level-popuppen en lille **Gz**-knap.
Et klik sender vennen en hilsen, fx *"Mathias klapper ad dig. Level 31!"* eller *"Mathias
rækker dig en kold en for level 31."*, som popup med ding-lyden og i chatten. Rammer vennen max
level, er teksten lidt mere højtidelig.

- Det kan også gøres med `/wc4ever gz` (den ven, der dingede senest) eller `/wc4ever gz nick`.
- Kun i **15 minutter** efter levelet, **ét gz pr. level** fra hver ven og højst ét gz hvert
  **10. sekund**.
- Gz tælles: bande-barens tooltip viser gz givet og fået, og nyhederne viser
  *"Mathias sagde tillykke til Nick med level 31"*.
- Vil du ikke have popups, så skriv `/wc4ever gz fra`. Så kommer gz kun som en linje i chatten.
  `/wc4ever gz test` viser popuppen kun hos dig.

### Hjemmesko-alarmen: væk de AFK-venner
Står en ven **AFK i en by** (eller på en kro) i over **20 minutter**, er vennen faldet i søvn i
hjemmeskoene: ikonet på bande-baren får et blåt **zZz**, og tooltippen viser, hvor længe og hvor
vennen har sovet (*"Sover i hjemmeskoene (AFK i 34 min. i Stormwind City)"*).

- **Klik på det sovende ikon** for at prikke til vennen. Vennen får en vækkelyd (ready check-lyden),
  en popup og en linje i chatten, fx *"Mathias hælder koldt vand i hjemmeskoene på dig."*, og
  spillets ikon blinker på proceslinjen. Shift-klik åbner vennens karakterer som før.
- Det kan også gøres med `/wc4ever væk` (den, der har sovet længst) eller `/wc4ever væk nick`.
- Højst én prik hvert **30. sekund** fra dig og én pr. **minut** til samme ven.
- Når du selv kommer tilbage fra AFK, får du at vide, hvem der prikkede til dig, mens du sov.
- Prik tælles: bande-barens tooltip viser vækninger givet og fået, og nyhederne viser
  *"Mathias vækkede Nick i hjemmeskoene"*.
- Vil du ikke vækkes, så slå **Vækkelyd** fra i indstillingerne (eller `/wc4ever væk fra`). Så
  kommer prik kun som en linje i chatten. `/wc4ever væk test` viser popuppen kun hos dig. Din egen
  lyd kan lægges ind som `vaek` i `Sounds.lua`.
- Spillet logger selv folk ud efter lang tids AFK, så zZz når ikke altid at komme frem.

### Rage quit-tælleren
Logger du ud **inden for 2 minutter efter at du døde**, er det et rage quit. Addonet opdager det
selv: det husker dit seneste dødsfald, og ved logout ser det efter, om du lige er død. En `/reload`
tæller ikke.

- Under selve logout kan addonet ikke sende noget, så rage quittet bliver sendt, **næste gang du
  logger ind**. Vennerne, der er online, får en popup og en linje i chatten, fx *"Alt+F4 er også en
  evne. Jeppe brugte den 9 sekunder efter Defias Pillager."*, og du selv bliver budt velkommen
  tilbage med en bemærkning om dit rage quit.
- Rage quits står i nyhederne (*"Nick rage quittede efter Hogger"*), i den daglige sladder og på
  **skammenshat.dk** i *Rage quit-tavlen* (antal, hurtigste rage quit og det seneste).
- **Bus Knud-bonussen:** Jeppe (Bus Knud) har rage quittet så mange gange, før tælleren fandtes, at
  han starter med **50 rage quits** i bonus. Han står derfor som nummer 1 fra dag ét, og vil nogen
  andre have tronen, skal de rage quitte mere end ham. Bonussen står fast i addonet og på siden, så
  den kan ikke forsvinde, og den står i sin egen kolonne, så hans rigtige tal også kan ses.
- `/wc4ever ragequit` viser tavlen i chatten. `ragequit test` viser popuppen kun hos dig, og
  `ragequit fra`/`til` slår popuppen fra eller til hos dig (rage quits tælles stadig).

### Ugens pokaler (Sjov > Ugens pokaler)
Hver **søndag kl. 20** (dansk tid, også om sommeren) kåres ugens vindere:

| Pokal | Hvem vinder |
|---|---|
| Kirkegårdens stamgæst | Flest dødsfald |
| Ugens pinligste død | Døde til det mob, der lå længst under ens eget level (mindst 3 levels, ikke PvP) |
| Loot-goblin | Flest rare (eller bedre) items |
| Need-goblin | Flest sager hos Need-politiet |
| Ugens nolifer | Længst spilletid (mindst en time) |
| Ding-maskinen | Flest levels |
| Duel-kongen | Flest vundne dueller |
| Rare-jægeren | Flest dræbte rare mobs |
| Stomi-mesteren | Gav flest stomier |
| Stomi-patienten | Fik flest stomier |
| Prut-kongen | Pruttede mest af venner, der lige var døde (hån-knappen) |
| Udødelig | Ingen dødsfald og mest spilletid (mindst to timer) |

Ved uddelingen får alle en toast og en besked i chatten, og der kommer en linje i nyhederne.
Vinderne har en lille pokal på deres kort i en uge (tallet ved siden af er antal pokaler), og
kortets tooltip og bande-barens tooltip viser hvilke. Siden viser sidste uges vindere, hvem der
fører i denne uge, hvor lang tid der er til næste uddeling, og **pokalskabet** med alle pokaler
fra de seneste 26 uger. Hold musen over en pokal for at se top 5. `/wc4ever pokaler` skriver det
samme i chatten.

Alle får de samme vindere: ugen regnes ud fra spillets UTC-ur, og pokalerne bygger på data,
der allerede synker (dødsfald, loot, Need-politiet, dueller, rare mobs, stomi og prutter). Står to lige,
vinder den, der nåede tallet først. Spilletid og levels i ugen måler hver ven selv og sender
til de andre. Kommer en vens data for sent (fx fordi vennen først logger ind om mandagen),
bliver ugen rettet i en uge endnu; derefter står den fast i pokalskabet. Vennerne skal have
0.25, for at deres spilletid og levels kommer med.

### Gruppe-milepæle (Sjov > Milepæle)
Fælles mål for hele banden. Når I sammen når et mål, kommer der en **fest-popup med konfetti**
hos alle, en linje i chatten og en nyhed på bande-baren, fx *"Gruppe-milepæl! 1.000 levels
tilsammen! Nick stod for nummer 1.000."* Hvert mål fejres kun én gang.

| Kategori | Mål |
|---|---|
| Levels tilsammen (alle karakterer) | 100, 250, 500, 750, 1.000, 1.500, 2.000, 3.000 |
| Max level-karakterer | 1, 3, 5, 8, 12, 16, 24 |
| Dødsfald | 10, 25, 50, 100, 200, 300, 500, 750, 1.000 |
| Rare loot (eller bedre) | 10, 25, 50, 100, 250, 500, 1.000 |
| Guld tilsammen (lige nu) | 100, 500, 1.000, 2.500, 5.000, 10.000, 25.000 |
| Boss-kills | 10, 50, 100, 250, 500, 1.000, 2.500 |
| Timer spillet (/played) | 24, 100, 250, 500, 1.000, 2.500, 5.000 |
| Rare mobs | 5, 10, 25, 50, 100 |
| Prutter (hån-knappen) | 10, 25, 50, 100, 200 |

Siden viser en bjælke mod næste mål for hver kategori og de seneste fester. Hold musen over en
række for at se alle målene, hvornår de blev nået, og hvem der stod for det. For dødsfald, loot,
rare mobs og prutter er det den, der stod for netop nummer 100 (eller hvad målet var), så alle
ser den samme "skyldige".

Det hele regnes ud fra data, der allerede synker, og demo-data tæller ikke. Den første, der ser
et mål blive nået, fortæller de andre om det, så festen også kommer hos venner, hvis data ikke er
nået frem endnu. Er du offline, får du festen, når du logger ind, hvis målet højst er to døgn
gammelt. Første gang du kører 0.29, bliver det, I allerede har nået, gemt stille (ingen byge af
popups). `/wc4ever milepæle` skriver fremskridtet i chatten, `milepæle test` viser popuppen, og
`milepæle fra`/`til` slår popuppen fra/til hos dig (så kommer festen kun i chatten).

### Wasted Coast Tidende: dagens avis (Sjov > Avisen)
Første gang du logger ind hver dag (ikke ved `/reload` eller zone-skift), kommer der efter et halvt minut en
**avis** med det vigtigste, der er sket i banden i dag (fra kl. 00.00 til nu). Fra 0.32 er den
skåret ned til det væsentlige: én faktuel linje pr. begivenhed med klokkeslæt, nyeste først.

Øverst står **dagens store begivenhed**, fx *"Blok ryddede Gnomeregan"*, og ved siden af fire tal:
dødsfald, loot, levels og bedrifter i dag. Under den står fire rubrikker:

| Rubrik | Hvad står der |
|---|---|
| **Dødsfald** | Alle dagens dødsfald: hvem, hvad der dræbte dem (med mobbens level) og hvor |
| **Loot** | Rare, epic og legendary items. Legendary og epic står øverst |
| **Levels** | Hvem der fik levels, fx *"Søren nåede level 29"* eller *"Nick gik fra level 20 til 23"* |
| **Bedrifter** | Instanser ryddet (med antal bosser), max level, maxet profession, Revered og Exalted, rare mobs og trofæer |

Nederst står stillingen i **level-løbet** på én linje med dagens levels i parentes. Der er højst 4
linjer i hver rubrik i vinduet. Alle fire rubrikker står der altid, også på en stille dag, hvor en
tom rubrik får en kort grå linje (*"Ingen dødsfald i dag."*), så avisen holder sin størrelse. Forsiden er den tungeste begivenhed: legendary og max level slår første epic, som slår
mange levels, instanser og Exalted. Horoskop, annoncer, vejret, Skammens hat og skandalerne er
taget ud af avisen (hatten og drillerierne findes stadig andre steder i addonet).

**Kopiér til Discord** giver avisen som ren tekst, klar til Ctrl+C. Sjov > Avisen viser dagens
linjer i hovedvinduet. `/wc4ever avis` viser avisen igen, og `avis fra`/`til` slår den fra/til
ved login. Når avisen er slået til, popper den daglige sladder ikke op (`/wc4ever sladder` virker stadig).

Avisen sender ingen beskeder. Den bygger på det, addonet allerede har og synker. Levels, professions,
reputation og instanser sammenlignes med et øjebliksbillede, der tages første gang addonet kører på
en ny dato. Demo-data kommer aldrig i avisen.

Avisen kommer kun af sig selv én gang om dagen for hele kontoen: logger du ind på en alt senere
samme dag, kommer den ikke igen (`/wc4ever avis` viser den altid).

### Anonym sladder: skriv selv i avisen
Har du noget, banden bør vide, men ikke vil stå ved? Skriv `/wc4ever rygte Nick græd, da han
mistede sin epic` eller tryk på **Insend sladder til avisen** nederst i avisen (fra 0.42.1). Feltet **Anonym sladder**
nederst under Sjov > Avisen virker også. Rygtet kommer i
dagens avis i striben **Anonym sladder** under rubrikkerne, i Discord-teksten og på
[skammenshat.dk](https://skammenshat.dk). Vennerne får en linje i chatten, når et nyt rygte kommer.
På en stille dag uden andre begivenheder bliver rygtet forsiden.

- **Ingen navne.** Hverken avisen, hjemmesiden eller nogens gemte data ved, hvem der skrev det.
  Din egen tæller ligger pr. karakter i en fil, som ikke sendes til hjemmesiden.
- Rygtet sendes først efter en tilfældig pause (20 sekunder til 2 minutter), og alle venner sender
  døgnets rygter videre ved synk, så det er svært at se, hvem det kom fra. (Helt usynligt er det
  ikke: en ven, der læser de rå addon-beskeder, kan se, hvilken karakter der sendte det første gang.)
- Højst 120 tegn og 3 rygter pr. karakter om dagen, og højst 12 rygter i avisen om dagen i alt.
- Kan du ikke tåle sladderen, skjuler `/wc4ever rygte fra` den i din avis og chat (`rygte til` viser
  den igen).

### Dødsannoncer
Når en ven dør, får alle en popup med en dødsannonce, fx *"Nick blev overlistet af
en level 12 Murloc Forager"*. Annoncen afhænger af, hvordan man døde (fald, drukning,
lava, et alt for lavt eller højt mob osv.), og alle får den samme tekst. Mobbets level
kommer med, hvis det kunne ses (target eller nameplate), da man døde. Slå dem fra med
`/wc4ever annonce`.

### Daglig sladder
Første gang du logger ind på en ny dato (pr. konto, så et alt-skifte samme dag ikke tæller),
kommer der efter et halvt minut et lille vindue med højdepunkterne siden sidst, fx hvem der tog flest levels, hvem der døde mest,
den mest pinlige død (fald, lava eller et mob langt under ens eget level), epic og legendary loot,
de flotteste rare items (med navn), hvem der vandt flest need-rolls, rare mobs, der blev nedlagt,
maxede professions og store skill-hop, ny reputation (Honored, Revered, Exalted), hvem der steg mest
i item level, hvem der har spillet mest, instanser klaret (og wipes), hvem der rullede og rullede uden at vinde,
hvem der trykkede Need på alt (og næsten aldrig Greed), hvem der passede mest,
legacy points (WoW Forever), nye trofæer, dueller, Need-politiets anholdelser, hvem der tjente eller brugte mest guld,
hvem der bærer Skammens hat, og hvem der ikke har været online i flere dage. Højst 10 linjer, og højst 3 om
samme ven, så længe der er andet at fortælle.
Sladderen står også i chatten. Den bygges af de data, addonet allerede har, så den sender
ingen ekstra beskeder. Første gang dækker den det seneste døgn, ellers tiden siden du sidst
var online (højst en uge). Vis den igen med `/wc4ever sladder`, og slå den fra ved login
med `/wc4ever sladder fra`.

### Indstillinger
Under **Options > AddOns > Wasted Coast Forever** kan du slå lyd, chatbeskeder og popups
til og fra, slå synk uden guild til og fra, slå bande-baren og dens nyheder til og fra (og låse den), vælge minimumskvalitet for loot og vælge, hvem du er. Der er også
knapper til at åbne vinduet, vise test-popups og synkronisere.

### Sprog / Language
Nederst i indstillingerne vælger du **Dansk** (standard) eller **English**. Sproget gælder
alt, hvad addonet viser: faner, kolonner, tooltips, popups, dødsannoncer, sladder,
trofæer og chatbeskeder. Det er en lokal indstilling, så hver ven vælger selv, og I kan
sagtens spille sammen med hver sit sprog (dødsannoncer og sladder er de samme, bare
oversat). Skiftet kræver en genindlæsning: addonet spørger, om det skal gøre det nu,
eller du kan skrive `/reload`. Du kan også skifte med `/wc4ever language en` eller
`/wc4ever sprog da`. På engelsk virker kommandoerne også med engelske navne, fx
`/wc4ever group`, `channel`, `style`, `surname`, `gossip`, `attack`, `obits`,
`testobit`, `demo clear` og `reset yes`.

### Popups (toasts)
Små beskeder øverst på skærmen:
- **Ven logger ind** (højst en gang pr. ven pr. 10 minutter)
- **Ven stiger i level** (og dig selv), med det samme og med hvor lang tid det tog siden karakterens sidste level
- **Wipe:** "Hvad FAaanden laver healer mand, kraftedme hele *Navn* party er død
  i *Instance*" (sendes til alle med addonet)
- **Boss nedlagt** og **instance klaret** (kun til dig)
- **Trofæer** (dine egne som stor popup, vennernes som lille)
- **Rare/epic loot** og **rare mobs dræbt** (sendes til alle med addonet)

Slå dem fra med `/wc4ever toast`, og se eksempler med `/wc4ever testtoast`.

### Egne lyde
Læg dine egne lydklip (`.ogg` eller `.mp3`) i mappen `WastedCoast\sounds` og skriv
filnavnene i `Sounds.lua` (der står en vejledning i filen). Du kan vælge lyd til
disse events: `death`, `loot`, `wipe`, `online`, `levelup`, `achievement`,
`bosskill`, og give hver ven sin egen lyd (fx Nick har sit eget *av*-skrig).
Står der flere filer på et event, vælges en tilfældig. Test med
`/wc4ever sound death`. Uden egen lyd bruger addonet Blizzards lyd til dødsfald,
wipes, level-up og trofæer, mens loot, online og bosskill er tavse.
Efter du har lagt **nye lydfiler** i mappen, skal spillet genstartes helt (ikke
kun `/reload`).

### Titler
Uddeles automatisk og vises på kortene og under scoreboardet:
- **Klovnen**: flest dødsfald
- **Gank-offeret**: flest PvP-dødsfald
- **Lootgoblin**: flest rare+ loot
- **Rigmanden**: mest guld i alt
- **Højest level**
- **Alt-junkie**: flest karakterer (mindst to)
- **Wipe-konge**: flest wipes
- **Faldskade-konge**: flest dødsfald af fald
- **Uheldsfuglen**: højest andel tabte need-rolls (mindst 5 need-rolls)
- **Fætter Højben**: bedst held i de seneste rolls (over 50%)
- **Skammens hat**: den, der døde sidst (eller tabte en skam-duel)
- **Level-snegl**: længst bagud i level

---

## Kommandoer

| Kommando | Hvad den gør |
|---|---|
| `/wc4ever` | Vis/skjul vinduet (`/wc4l` virker også) |
| `/wc4ever gruppe` | Dit navn, opret eller deltag i en gruppe, del koden, fjern medlemmer (admin) |
| `/wc4ever config` | Åbn indstillingerne |
| `/wc4ever language en` | Skift sprog til engelsk (`/wc4ever sprog da` = dansk). Kræver /reload |
| `/wc4ever loot` | Vis, hvilken kvalitet loot registreres fra |
| `/wc4ever loot epic` | Registrér kun epic og bedre (også `uncommon`, `rare`, `legendary`) |
| `/wc4ever demo` | Fyld med demo-data, så du kan se, hvordan det ser ud (kun lokalt) |
| `/wc4ever demo slut` | Fjern demo-data igen (rører ikke dine rigtige data) |
| `/wc4ever sync` | Det samme som knappen "Opdater": bed vennerne sende deres data nu |
| `/wc4ever status` | Se, hvordan hver ven nås: guild, party/raid, skjult kanal eller whisper |
| `/wc4ever kanal` | Slå synk uden guild (skjult kanal og whispers) til/fra |
| `/wc4ever sound` | Slå lyd til/fra |
| `/wc4ever sound <event>` | Test en lyd: `death`, `loot`, `wipe`, `online`, `levelup`, `achievement`, `bosskill` |
| `/wc4ever toast` | Slå alle popups (online, level, wipe, loot, rares) til/fra |
| `/wc4ever loottoast` | Slå popups for rare/epic loot til/fra |
| `/wc4ever raretoast` | Slå popups for dræbte rare mobs til/fra |
| `/wc4ever stil` | Skift mellem spillets egne rammer (native) og addonets egen stil (kræver /reload) |
| `/wc4ever minimap` | Vis/skjul WC4ever-logoet ved minimappet (klik åbner vinduet, træk flytter det) |
| `/wc4ever testtoast` | Vis eksempler på popups (sendes ikke til de andre) |
| `/wc4ever efternavn X` | Sæt din karakters efternavn (WoW Forever). `auto` = find det selv. Uden navn: vis det |
| `/wc4ever announce` | Slå chat-beskeder til/fra (dødsfald og loot) |
| `/wc4ever sladder` | Vis sladderen siden sidst igen (`sladder fra`/`til` styrer den ved login) |
| `/wc4ever avis` | Vis dagens avis igen. `avis fra`/`til` styrer den ved login, `avis discord` giver den som tekst til Discord (`news` virker også) |
| `/wc4ever angrib <ven>` | Send et emote-angreb til en ven (det er nok at skrive starten af navnet) |
| `/wc4ever pokaler` | Vis sidste uges pokaler og hvem der fører i denne uge |
| `/wc4ever timer` | Vis hver vens spilletid de sidste 7 dage (grafen ligger under Rangliste > Timer pr. dag, `hours` virker også) |
| `/wc4ever milepæle` | Vis bandens fælles mål og hvor langt I er. `milepæle test` viser fest-popuppen, `milepæle fra`/`til` slår den fra/til hos dig (`milestones` og `mål` virker også) |
| `/wc4ever stomi <ven>` | Sæt en stomi-fælde for en ven (`stomi test` viser popuppen, `stomi fra`/`til` slår den fra/til hos dig) |
| `/wc4ever stomi <ven> loot\|quest\|summon\|mob\|mail` | Læg et stomi-angreb, der springer på en ægte hændelse |
| `/wc4ever stomitest 1-6` | Prøv en stomi-fælde på dig selv: 1 popup, 2 loot-roll, 3 quest, 4 summon, 5 stomipose i loot-vinduet, 6 falsk mail |
| `/wc4ever stomistat` | Stomi-statistik: hvem falder, hvem lægger fælder, og hvilken fælde virker bedst |
| `/wc4ever gz [ven]` | Sig tillykke til en ven, der lige er steget i level (uden navn: den senest). `gz test` viser popuppen, `gz fra`/`til` slår gz-popups fra/til |
| `/wc4ever væk [ven]` | Væk en ven, der sover AFK i en by (uden navn: den, der har sovet længst). `væk test` viser popuppen, `væk fra`/`til` slår vækkelyden fra/til hos dig (`vaek` og `wake` virker også) |
| `/wc4ever rygte <tekst>` | Anonym sladder i dagens avis, uden dit navn (højst 3 om dagen). Uden tekst: dagens rygter og hvor mange du har tilbage. `rygte fra`/`til` skjuler/viser rygterne hos dig (`anonym` og `rumor` virker også) |
| `/wc4ever lugt` | Lugtemeteret: flest prutter givet, flest fået, det værste par og flest hævnprutter |
| `/wc4ever børs` | Guld-børsen i chatten: tjent, brugt og netto for hver ven (`boers` og `market` virker også) |
| `/wc4ever ragequit` | Rage quit-tavlen i chatten. `ragequit test` viser popuppen, `ragequit fra`/`til` slår popuppen fra/til hos dig (`rq` virker også) |
| `/wc4ever prut [ven]` | Prut af en ven, der lige er død (uden navn: den senest døde). `prut test` prøver lyden, `prut fra`/`til` slår prutter mod dig fra/til, `prut tal` viser flest givet og fået |
| `/wc4ever annonce` | Slå dødsannoncer til/fra |
| `/wc4ever emotes` | Slå popups for emote-angreb mod dig til/fra |
| `/wc4ever testannonce` | Vis eksempler på dødsannonce, Need-politi og emote-angreb |
| `/wc4ever test` | Lav et falsk dødsfald (sendes ikke til de andre) |
| `/wc4ever testloot` | Lav en falsk loot win (sendes ikke til de andre) |
| `/wc4ever reset ja` | Slet alle data (inkl. valg af, hvem du er) |

`/wastedcoast` virker også.

---

## Sådan virker synkroniseringen

- Alt sendes via usynlige addon-beskeder i **party, raid og guild**, og fra 0.5.1
  også i en **skjult kanal**, som addonet melder dig ind i, når du logger ind. Fra 0.10
  har hver gruppe sin egen kanal, afledt af koden (gruppen "Wasted Coast" bruger
  stadig `WC4Lsync`). Så kan I følge hinanden **uden at være i samme guild eller gruppe**.
  Kanalen vises ikke i dine chatvinduer, og dens beskeder bliver skjult.
- **Whisper som reserve:** Kan en ven ikke nås i guild, gruppe eller kanal (fx hvis
  klienten ikke kan sende addon-beskeder i kanaler), sender addonet usynlige
  whispers til vennens karakter i stedet. For at finde hinanden spørger det ved
  login og ved synk de seneste karakterer, det kender for hver ven, og de online
  karakterer på din venneliste i spillet. Fejlbeskeden "No player named ... is
  currently playing" for karakterer, der er offline, bliver skjult.
  **Første gang** uden fælles guild: tilføj vennernes karakterer til vennelisten
  (`/friend Navn`), så finder addonet dem selv.
- **Køen (fra 0.31.4):** Den samme besked står kun i køen én gang, så et nyt synk-svar ikke
  lægger sig oven i et, der stadig er ved at blive sendt. Synk-forespørgsler og videresendelse
  springer foran historikken, og løber køen fuld (500), smides historikken væk først. Kø og
  droppede beskeder kan ses med `/wc4ever status`.
- **Hver besked sendes kun én gang:** Spillet lader et addon sende omkring én besked i
  sekundet. Er den skjulte kanal forbundet, går alt derigennem, og guild og party bruges
  kun til venner, der ikke er hørt i kanalen. (Før 0.10.1 blev alt sendt både i guild og
  kanal, og køen hobede sig op, så vennernes tal kun kom igennem i party.)
- `/wc4ever status` viser, hvordan hver ven nås lige nu, hvilke veje der sendes ad, og
  hvor mange beskeder der står i kø. Slå kanal og whispers fra med
  `/wc4ever kanal` eller under Indstillinger ("Synk uden guild").
- **Online-status:** Hver spiller sender et livstegn hvert minut. En ven vises som
  online, hvis der er hørt fra vedkommende inden for de seneste par minutter.
  Level, klasse, zone og guld følger med.
- **Karakterer:** Hver gang du logger ind, bliver den karakter registreret hos dig
  selv. Når nogen beder om en synk, sender du alle dine karakterer med.
- **Loot og dødsfald:** Registreres af den, der vinder eller dør, og sendes til
  alle med det samme.
- **Instanser og trofæer:** Hver spiller tæller sine egne wipes, clears og
  bosskills og sender de samlede tal. Trofæer sendes, når de låses op. Ved
  synk sendes alle dine egne tal og trofæer igen.
- **Rolls, guld, professions, gear og reputation:** Hver spiller måler sine egne
  og sender dem, når de ændrer sig. Guld måles løbende og sendes med det samme.
  Ved synk sendes det hele igen (de seneste 30 guldmålinger).
- **Automatisk synk:** Hvert 10. minut beder addonet vennerne om deres seneste data, så
  du får det, du har misset, uden at logge ud. Den sender ikke hele historikken igen
  (den kommer, når du logger ind). Ét svar går til alle, så spørger flere venner på
  samme tid, svarer hver spiller kun én gang.
- **Knappen "Opdater"** nederst i vinduet (eller `/wc4ever sync`) beder vennerne sende
  alt med det samme. De svarer højst hvert 30. sekund på den, og ellers højst hvert
  10. minut. Svaret kan tage op til et halvt minut at komme igennem.
- **Wipe-popup:** Sendes, når hele din gruppe er død. Flere i samme gruppe giver
  kun én popup hos de andre.
- **Når du logger ind:** Addonet beder vennerne om at sende deres egne karakterer,
  dødsfald og loot (de seneste 60 af hver), så du får historikken, selvom du har
  været offline.
- **Videresendelse (fra 0.31.2):** Venner, der er online, giver også det videre, de ved
  om venner, der er offline: karakterer (level, XP, guld, zone, sidst set), dødsfald og
  loot. Så ser du en vens nye level, selvom I aldrig har været online samtidig. Ved hver
  synk sender addonet et lille resumé af, hvad du allerede har, og de andre sender kun
  det, der er nyere. Store huller fyldes op lidt ad gangen (højst 25 dødsfald og loot pr.
  ven ad gangen, resten ved næste synk 10 minutter senere). Det virker kun, når både du
  og den, der giver det videre, har version 0.31.2 eller nyere, og I er online samtidig.
- **Versioner (fra 0.31.3):** `/wc4ever status` viser hver vens version (rød = ældre end
  din, "version ukendt" = ældre end 0.31.3 eller ikke hørt endnu) og hvor meget der er
  givet videre siden login. Brug den, hvis en vens scoreboard ikke opdaterer.

---

## Hvor ligger dataene?

Når du logger ud eller skriver `/reload`, gemmer WoW dem her:

```
World of Warcraft\_forever_\WTF\Account\<DIT KONTONAVN>\SavedVariables\WastedCoast.lua
```

## Websitet: skammenshat.dk

[skammenshat.dk](https://skammenshat.dk) viser bandens data uden for spillet: hvem der bærer
Skammens hat, et kort til hver ven (kan sorteres), ranglisten, kirkegården, loot, drillerier og trofæskabet.
Derudover:

- **Hattens hall of shame**: hvor mange gange og hvor længe hver har båret hatten, og et
  skam-indeks = andel af hattetiden ÷ andel af bandens spilletid × 100. Så den, der spiller meget,
  ikke straffes for at være online. 100 er som forventet, over 100 er ekstra skam.
  Skam-dueller tæller med, og hattens historik viser, hvem der fik hatten i en duel (⚔️).
- **No-lifer-kalenderen**: timer spillet pr. dag for hver ven (fra Rangliste > Timer pr. dag).
- **Duel-matrix**: hvem har slået hvem i dueller.
- **Lugtemeteret**: hvem har pruttet flest gange, hvem er blevet pruttet af flest gange, og
  hvem prutter på hvem (`/fart` på hinanden og hån-knappen), og hvem der har flest hævnprutter.
- **Anonym sladder**: de seneste rygter fra `/wc4ever rygte`, uden afsender.
- **Guld-børsen** (skammenshat.dk/boers): bandens samlede guld over tid, en kursliste med
  hver vens guld, ændring over 24 timer, 7 og 30 dage, rekord, største fald fra en top, bedste og
  værste dag, regnskabet (tjent og brugt pr. kategori og guld pr. time, fra addon 0.40), guild
  bank og repair, og titler som Rigmanden, Ugens krak, Sort mandag, AH-baronen og Rustbunken.
- **Dødsfald efter type** (fra addon 0.43): kirkegården viser Raid, Dungeon, PvP, Omgivelser og
  Ankh/Soulstone som mærker og søjler, både for hele banden og for hver ven.
- **En side for hver ven** (klik på navnet): alle karakterer, dødsfald, ærkefjender, loot, stor
  guldgraf, kalender, dueller og de trofæer, man er tættest på.

Dataene kommer fra filen ovenfor. Det lille program `WC4everSync.exe` (mappen `sync/`) holder
øje med filen og sender den til websitet, hver gang WoW gemmer den. Det starter selv med
Windows. Da addonet synker alles data i spillet, er det nok, at én af jer kører det. Du kan godt
køre det på flere pc'er (samme ini-fil); den nyeste upload vinder, men en meget mindre fil fra en
ny pc springes over (fra 0.48).

- Brug programmet: se [sync/README.md](sync/README.md)
- Sæt websitet op (Vercel og Neon, gratis): se [web/README.md](web/README.md)

---

## Ændre vennerne

Listen står øverst i `WastedCoast.lua`, i linjen der starter med
`local ROSTER = {`. Navnene bestemmer rækkefølgen på kortene. Alle skal have
samme liste, så del den ændrede fil med gruppen. Der er plads til ti venner
i layoutet.

---

## Fejlfinding

**Addonet er ikke på listen ved karaktervalg**
Tjek, at `WastedCoast.toc` ligger direkte i `AddOns\WastedCoast\`, og at du
bruger den rigtige mappe til din version.

**"Out of date"**
Sæt hak i "Load out of date AddOns" på addon-skærmen. Eller ret tallet i
`WastedCoast.toc` (`## Interface:`) til det, spillet bruger. Skriv
`/dump select(4, GetBuildInfo())` i spillet for at se tallet.

**Vennerne vises som offline, eller deres karakterer mangler**
De skal have den nye version og have valgt, hvem de er. Uden fælles guild eller
gruppe går det via den skjulte kanal; skriv `/wc4ever status` for at se, om den er
forbundet, og hvem der er hørt fra. Står kanalen som ikke forbundet, så tilføj
vennernes karakterer til vennelisten i spillet, så bruger addonet whispers. Prøv
`/wc4ever sync` og vent et halvt minut.

**Mit loot dukker ikke op**
Tjek kvaliteten med `/wc4ever loot`, og at du har valgt, hvem du er (ellers
gemmes loot kun hos dig selv). Prøv `/wc4ever testloot` for at se, om listen virker.
Virker det ikke med rigtigt loot, så skriv `/dump LOOT_ITEM_SELF` og send mig
teksten, så kan jeg tilpasse genkendelsen.

**Ingen lyd fra mine egne klip**
Tjek, at filen ligger i `WastedCoast\sounds`, at navnet i `Sounds.lua` er stavet
helt ens (ingen mellemrum, æ, ø eller å), og at du har genstartet spillet efter at
have lagt filen der. `/wc4ever sound death` fortæller, hvad der gik galt.

**Bosser eller wipes tæller ikke**
Skriv `/dump GetInstanceInfo()` inde i instancen og send mig det første navn, så
kan jeg rette stavningen i addonet. Spillet skal køre på engelsk for bossnavnene.

**WoW Forever: hvad skal man vide?**
Forever kører på Blizzards nye motor, og det betyder:
- Max level er 60, så race og trofæer går til 60.
- Bosser og clears i Forevers dungeons og raids (også de nye, fx Barrow Deeps og
  Forevers egen Hyjal Summit) hentes fra spillets Encounter Journal.
- Addons kan ikke læse combat log. Mens du er i kamp, holder addonet øje med
  fjender, der har dig i target (dit target, focus, mouseover og alle nameplates),
  og ved et dødsfald er den seneste af dem dræberen. Fald, drukning og udmattelse
  genkendes også. Slå nameplates til for fjender (tasten V), så rammer det oftest
  rigtigt. Kun hvis der slet ikke er noget at gå efter, står der "Ukendt".
  Er dræberen en spiller (eller en spillers pet), tæller dødsfaldet som PvP.
- Karakterer har fornavn og efternavn. Addonet prøver selv at finde efternavnet;
  lykkes det ikke, skriver det det i chatten, og så sætter du det med
  `/wc4ever efternavn Ditefternavn`. Efternavnet sendes til vennerne og vises i
  dødsbeskeder, dødsannoncer, på kortene og under Karakterer.
- Under bosskampe kan spillet blokere addon-beskeder. De bliver sendt, når det er
  muligt igen.
- Hver vens **legacy points** (fra Legacy Challenges) vises på vennekortet, i
  kortets tooltip og på vennens side. De gælder hele Battle.net-kontoen, så det er
  ét tal pr. ven, og det opdateres, når nogen klarer en challenge.

**Honor**
Vennekortet viser hver vens honor points (lagt sammen på tværs af karakterer), og
tooltippet viser også honorable kills.

**Lua-fejl**
Skriv `/console scriptErrors 1` og `/reload`, og send fejlteksten videre.

**Den gamle demo "VennerneForever" kører stadig**
Slet mappen `VennerneForever` fra AddOns.

## Tests

Testene kører addonet mod en lille attrap af WoW's API (kræver Python og `pip install lupa`).
Alt testes som WoW Forever (ingen combat log, kun `C_Item`). Kør dem alle med:

```
python tests/run_all.py
```

Eller én ad gangen:

```
python3 tests/test_drilleri.py WastedCoast          # hele addonet med spillets egne rammer
python3 tests/test_drilleri.py WastedCoast classic  # det samme i addonets egen mørke stil
python3 tests/test_robust.py WastedCoast            # fejlrettelser, synk og ødelagte beskeder
python3 tests/test_language.py WastedCoast          # engelsk: ingen dansk tekst nogen steder; dansk er standard
python3 tests/test_bar.py WastedCoast               # bande-baren: ikoner, XP-ring, tooltip, nyheder, hat, flyt, lås og guild-lys
python3 tests/test_rolls.py WastedCoast             # need/greed/disenchant/pass i rolls, need tabt og track record, synk, Rolls-siden og sladder
python3 tests/test_news.py WastedCoast              # nyhedspanelet i hovedvinduet og "[Loot]"-rettelsen
python3 tests/test_haan.py WastedCoast              # hån-knappen: prut på dødsannoncen, cooldown, spam-værn, slå fra, nyheder og synk
python3 tests/test_lugt.py WastedCoast              # Lugtemeteret: /fart tælles, navne bekræftes, XF-synk, oversigt og demo
python3 tests/test_rygte.py WastedCoast             # anonym sladder: ingen afsender, grænser, XO-synk og videresendelse, avisen og feltet
python3 tests/test_gz.py WastedCoast                # gz-knappen: Gz på level-popuppen, cooldown, spam-værn, slå fra, baren og synk
python3 tests/test_hjemmesko.py WastedCoast         # hjemmesko-alarmen: AFK i byen, zZz på baren, prik, cooldown, slå fra og synk
python3 tests/test_ragequit.py WastedCoast          # rage quits: død + logout inden for 2 min., /reload, besked ved login, Bus Knud-bonus og synk
python3 tests/test_boers.py WastedCoast             # guld-børsen: vinduer -> kategorier, dage, XB/XC, siden, demo og /wc4ever børs
python3 tests/test_skamduel.py WastedCoast          # skam-duellen: nej og tab giver hatten, sejr gør ikke, 2 levels, XJ-synk, nyheder og demo
python3 tests/test_dodstyper.py WastedCoast         # dødsfald efter type: raid/dungeon/PvP/verden/omgivelser, gæt ud fra zonen, Ankh/Soulstone, XI, synk og hatten
python3 tests/test_milestones.py WastedCoast        # gruppe-milepæle: tal, stille første gang, fest, XM, dubletter, synk, demo og side
python3 tests/test_avis.py WastedCoast              # avisen: øjebliksbillede, de fire rubrikker, tal, forside, level-løb, tomme rubrikker og størrelse, login, Discord og side
python3 tests/test_stomiangreb.py WastedCoast       # stomi-angreb: menu, lagt fælde, fake loot-roll, quest, summon, stomipose i loot-vinduet, falsk mail, statistik, stomitest og slå fra
python3 tests/test_weekly.py WastedCoast            # ugens pokaler: dansk uge-tid, vindere, XW, uddeling, kort og side
python3 tests/test_spilletid.py WastedCoast         # timer pr. dag: måling, dansk dagsskifte, loft, XP, graf, tooltips, demo og timer
python3 tests/test_bis.py WastedCoast               # BiS på Gear-siden: LoonBiS-opslag, spec-valg, E-feltet, udregning hos dig, bjælke, tooltip og sortering
python3 tests/test_lavloot.py WastedCoast          # samlet loot fra lave dungeons: reglen, sete mobs, én linje pr. tur, ingen toasts, L-feltet og tooltip
python3 tests/test_videresend.py WastedCoast        # videresendelse: QV-resumé, CV, D/L nyere end spørgerens, loft, ingen gentagelse, ødelagte beskeder, versioner og flere pc'er (v0.48)
```

---

## Udgivelse til CurseForge (automatisk)

Når `## Version:` i `WastedCoast/WastedCoast.toc` ændres og lander på `main`, pakker
GitHub Actions addonet med BigWigs-packageren, laver et tag (fx `v0.26.2`) og uploader
zip-filen til CurseForge-projektet. Den bliver markeret til WoW Forever (16001) ud fra
`## Interface`-linjen. Er versionen allerede udgivet, sker der
ingenting. Selve upload'en sker i en ekstra kørsel, som push-kørslen starter, fordi
packageren ikke pakker ved et push til en branch med et tag på HEAD. Under Actions er der
derfor to kørsler pr. version. Workflowet kan også køres manuelt under fanen Actions. Det
kræver repo-secret `CF_API_KEY`. Opsætningen ligger i `.pkgmeta` og `.github/workflows/release.yml`.
Nye filer skal godkendes af CurseForge, før de kan ses på projektsiden.
