# Test af bande-baren (Bar.lua): ikoner, XP-ring, tooltip, nyheder, Skammens hat, flytning og indstillinger.
# Kør: pip install lupa && python3 tests/test_bar.py WastedCoast
import sys, lupa.lua51 as L
from wowmock import MOCK, load_addon

ADDON = sys.argv[1]
lua = L.LuaRuntime(unpack_returned_tuples=True)
lua.execute(MOCK)
# Tooltippen og flytning skal kunne ses i testen
lua.execute('''
TT = {}
GameTooltip.AddLine = function(_, s) TT[#TT+1] = s end
GameTooltip.AddDoubleLine = function(_, a, b) TT[#TT+1] = a .. " | " .. tostring(b) end
MOVES = 0
function SendChatMessage() end
''')
ns = lua.table()
load_addon(lua, ADDON, ns)

TESTS = r'''
local ns = ...
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end PASSES = (PASSES or 0) + 1 end
local function hb(friend, char, class, level, zone, xp)
    Fire("CHAT_MSG_ADDON", "WCOAST", table.concat({ "H", friend, char, class, level, 100, zone, xp or 0, "", "1" }, ";"), "GUILD", char)
end
local function ttHas(s) for _, l in ipairs(TT) do if tostring(l):find(s, 1, true) then return true end end end
local function lastPrint() return PRINTS[#PRINTS] or "" end

Fire("ADDON_LOADED", "WastedCoast")
local db = WastedCoastDB
db.me = "Mathias"
Fire("PLAYER_LOGIN")
RunTimers()
STARTED_LONG_AGO = true
CLOCK = CLOCK + 1000

local bar, Bar = ns.barFrame, ns.Bar
check(bar ~= nil and Bar ~= nil, "baren bygges ved login")
Bar.Tick()   -- første tik efter login: vennelisten er nu kendt
check(bar.shown == true and db.settings.bar == nil, "baren er slået til som standard")
local function shownIcons() local n = 0 for _, b in ipairs(bar.icons) do if b.shown then n = n + 1 end end return n end
check(#ns.core.ROSTER == 8 and shownIcons() == 1, "kun venner online har et ikon (lige nu kun dig)")

-- -----------------------------------------------------------------------------
-- Ikoner: online/offline, level og XP-ring
-- -----------------------------------------------------------------------------
hb("Nick", "Nickchar", "MAGE", 34, "Duskwood", 50)
db.friends.Jeppe = { chars = { Jepchar = { class = "ROGUE", level = 20, xp = 10, zone = "Westfall", seen = NOW - 7200 } } }
db.chars.Jepchar = "Jeppe"
Bar.Refresh()
local function icon(friend) for _, b in ipairs(bar.icons) do if b.shown and b.friend == friend then return b end end end
local nick, me = icon("Nick"), icon("Mathias")
check(nick and me and shownIcons() == 2, "ikonerne hører til de rigtige venner, kun dem online")
check(nick.online == true and nick.dot.shown == true, "en ven med et frisk livstegn lyser og har en grøn prik")
check(icon("Jeppe") == nil, "en ven, der ikke er set i 2 timer, har intet ikon")
check(nick.level.text_ == "34", "level står på ikonet")
check(me.online == true, "du selv er altid online")

local p, max = Bar.RingValue(34, 50)
check(math.abs(p - 0.5) < 0.001 and not max, "XP-ringen er halvt fyldt ved 50% XP")
p, max = Bar.RingValue(ns.core.MAX_LEVEL, nil)
check(p == 1 and max == true, "fuld guld ring på max level")
check(Bar.RingValue(0, nil) == 0, "tom ring, når level ikke kendes")
check(nick.ring.fill[1].shown and nick.ring.fill[2].shown and not nick.ring.fill[3].shown and not nick.ring.fill[4].shown,
      "50% XP fylder de to første kanter af ringen")
hb("Frode", "Frochar", "PRIEST", 20, "Westfall", 10)
Bar.Refresh()
local fro = icon("Frode")
check(fro.ring.fill[1].shown and not fro.ring.fill[2].shown, "10% XP fylder kun et stykke af den første kant")

-- -----------------------------------------------------------------------------
-- Tooltip: zone og hvad vennen laver
-- -----------------------------------------------------------------------------
TT = {}
nick.scripts.OnEnter(nick)
check(ttHas("Duskwood") and ttHas("Nickchar") and ttHas("Online"), "tooltippen viser karakter, zone og online")
check(ttHas("Intet farligt"), "uden nyt: vennen er bare ude i verden")
-- Nick går i en dungeon og dør
hb("Nick", "Nickchar", "MAGE", 34, "The Deadmines", 50)
Fire("CHAT_MSG_ADDON", "WCOAST", "D;bar-1;Nickchar;MAGE;Defias Pillager;Nærkamp;34;The Deadmines;" .. (NOW - 60) .. ";Nick;20", "GUILD", "Nickchar")
RunTimers()
Bar.Refresh()
nick = icon("Nick")
TT = {}
nick.scripts.OnEnter(nick)
check(ttHas("I en dungeon") and ttHas("Døde til Defias Pillager"), "tooltippen: i en dungeon og døde for nylig")
check(ttHas("Døde i dag | |cffff60601|r"), "dagens dødsfald tælles")
local jstat
for _, st in ipairs(ns.core.BuildStats()) do if st.name == "Jeppe" then jstat = st end end
TT = {}
for _, l in ipairs(Bar.TooltipLines(jstat)) do TT[#TT + 1] = l[1] .. " | " .. tostring(l[2]) end
check(ttHas("Offline") and ttHas("Sidst set") and ttHas("Westfall"), "offline: sidst set og hvor")

-- Klik åbner vennens karakterer
ns.frame:Hide()
nick.scripts.OnClick(nick, "LeftButton")
check(ns.frame.shown and ns.target == "Nick" and ns.tab == 3, "klik på ikonet åbner vennens karakterer")

-- -----------------------------------------------------------------------------
-- Live-ticker
-- -----------------------------------------------------------------------------
db.levelAt.Nick = { l = 34, t = NOW - 30 }
db.levelAt.Frode = { l = 12, t = NOW - 40, g = true }      -- gæt: vises ikke
db.levelAt["Søren"] = { l = 10, t = NOW - 90000 }             -- over et døgn gammel
table.insert(db.loot, { id = "bar-l1", char = "Nickchar", class = "MAGE", item = "item:1:0", name = "Big Sword", quality = 4, time = NOW - 120 })
db.ach.Jeppe = { first_death = NOW - 200 }
db.rareLog = { { friend = "Mikkel", mob = "Rak'shiri", lvl = 64, cls = "rareelite", zone = "Nagrand", t = NOW - 300 } }
db.duels = {
    Mathias = { { id = "du1", char = "Mathiasx", opp = "Nickchar", of = "Nick", won = true, t = NOW - 400 } },
    Nick = { { id = "du1", char = "Nickchar", opp = "Mathiasx", of = "Mathias", won = false, t = NOW - 400 } },
}
table.insert(db.events, { id = "bar-2", name = "Jepchar", friend = "Jeppe", class = "ROGUE", killer = "Chicken", klvl = 1, level = 20, time = NOW - 500 })
local items = Bar.Items()
local keys, texts = {}, {}
for i, it in ipairs(items) do keys[i] = it.key texts[i] = it.text end
local all = table.concat(texts, "\n")
check(items[1].key == "lNick34" and texts[1]:find("dingede 34"), "nyeste først: Nick dingede 34")
check(all:find("Defias Pillager") and all:find("fik ") and all:find("Big Sword"), "dødsfald og loot er med")
check(all:find("Første blod") and all:find("Rak'shiri") and all:find("vandt en duel mod"), "trofæer, rare mobs og dueller er med")
check(all:find("level 1 |cffffffffChicken|r. Pinligt.", 1, true), "dødsfald til en mob langt under ens level er pinligt")
local nd = 0
for _, t in ipairs(texts) do if t:find("duel") then nd = nd + 1 end end
check(nd == 1, "samme duel vises kun én gang")
check(not all:find("dingede 12") and not all:find("dingede 10"), "gættede og gamle levels er ikke med")
for i = 2, #items do check(items[i - 1].t >= items[i].t, "sorteret efter tid") end

-- Nyhederne: de 5 seneste står fast under ikonerne
Bar.Refresh()
local rows = {}
for _, r in ipairs(bar.rows) do if r.shown then rows[#rows + 1] = r end end
check(#rows == 5, "fem nyheder under ikonerne (" .. #rows .. ")")
check(rows[1].fs.text_:find("dingede 34") and rows[1].time.text_ == "nu" and rows[1].glyph.shown, "nyeste øverst med ikon og tid i hver sin kolonne")
-- Loot: itemets navn står på linjen, og musen over viser itemets tooltip
local lootRow
for _, r in ipairs(rows) do if r.line.item and r.line.item.link then lootRow = r end end
check(lootRow and lootRow.fs.text_:find("[Big Sword]", 1, true), "loot-linjen viser itemet")
local linked
GameTooltip.SetHyperlink = function(_, l) linked = l end
TT = {}
lootRow.scripts.OnEnter(lootRow)
check(linked == "item:1:0" and ttHas("Big Sword"), "musen over loot viser itemets tooltip")
TT = {}
rows[1].scripts.OnEnter(rows[1])
check(ttHas("dingede 34"), "musen over en anden nyhed viser hele teksten")
-- Ny begivenhed kommer øverst med det samme
db.levelAt.Rasmus = { l = 41, t = NOW }
db.friends.Rasmus = { chars = { Raschar = { class = "WARRIOR", level = 41, seen = NOW - 9000 } } }
Bar.UpdateTicker()
check(bar.rows[1].fs.text_:find("dingede 41"), "ny nyhed øverst")
-- v0.26: hver nyhed har en type og et ikon, og toppen viser "N online" og en skillelinje
local kinds = {}
for _, it in ipairs(Bar.Items()) do kinds[it.kind] = it.icon end
check(kinds.level and kinds.death and kinds.loot and kinds.ach and kinds.rare and kinds.duel, "nyhederne har type og ikon")
check(bar.onlineText.shown and bar.onlineText.text_:find("online") and bar.divider.shown and not bar.logoText.shown,
      "med nyheder: online-tekst og skillelinje")

-- v0.26: pilen folder nyhederne ind og ud, og en vigtig nyhed folder en foldet bar ud i 15 sek.
local function shownRows() local n = 0 for _, r in ipairs(bar.rows) do if r.shown then n = n + 1 end end return n end
check(bar.fold.shown and db.settings.barFolded == nil and shownRows() == 5, "alle starter foldet ud med 5 nyheder og en pil")
bar.fold.scripts.OnClick(bar.fold)
check(db.settings.barFolded == true and shownRows() == 1, "pilen folder ind: kun den nyeste nyhed")
table.insert(db.loot, { id = "fold-l1", char = "Nickchar", class = "MAGE", item = "item:2:0", name = "Groen Ting", quality = 2, time = NOW - 10 })
Bar.Refresh()
check(shownRows() == 1 and not Bar.Peeking(), "almindelig loot folder ikke baren ud")
table.insert(db.events, { id = "fold-d0", name = "Nickchar", friend = "Nick", class = "MAGE", killer = "Demo", time = NOW - 10, demo = true })
Bar.Refresh()
check(shownRows() == 1, "demo-data folder ikke baren ud")
table.insert(db.events, { id = "fold-d1", name = "Nickchar", friend = "Nick", class = "MAGE", killer = "Kobold", time = NOW - 10 })
Bar.Refresh()
check(Bar.Peeking() and shownRows() == 5, "et frisk dødsfald folder en foldet bar ud")
CLOCK = CLOCK + 10
Bar.Tick()
check(shownRows() == 5, "stadig foldet ud efter 10 sek.")
CLOCK = CLOCK + 6
Bar.Tick()
check(not Bar.Peeking() and shownRows() == 1, "efter 15 sek. folder den ind igen")
Bar.foldState.readyAt = CLOCK + 30
table.insert(db.events, { id = "fold-d2", name = "Nickchar", friend = "Nick", class = "MAGE", killer = "Kobold", time = NOW - 10 })
Bar.Refresh()
check(not Bar.Peeking(), "lige efter login folder intet ud")
Bar.foldState.readyAt = 0
table.insert(db.events, { id = "fold-d3", name = "Nickchar", friend = "Nick", class = "MAGE", killer = "Kobold", time = NOW - 3600 })
Bar.Refresh()
check(not Bar.Peeking(), "en gammel nyhed (fx fra synk) folder ikke ud")
table.insert(db.loot, { id = "fold-l2", char = "Nickchar", class = "MAGE", item = "item:3:0", name = "Epic Ting", quality = 4, time = NOW - 10 })
Bar.Refresh()
check(Bar.Peeking(), "epic loot folder baren ud")
bar.fold.scripts.OnClick(bar.fold)
check(db.settings.barFolded == nil and not Bar.Peeking(), "klik på pilen under udfoldningen låser den åben")
CLOCK = CLOCK + 20
Bar.Tick()
check(shownRows() == 5, "og den bliver åben")
local slashFold = SlashCmdList["WASTEDCOAST"]
slashFold("bar fold")
check(db.settings.barFolded == true and shownRows() == 1 and lastPrint():find("foldet ind"), "/wc4ever bar fold folder ind")
slashFold("bar fold")
check(db.settings.barFolded == nil and shownRows() == 5 and lastPrint():find("foldet ud"), "og ud igen")

-- Skammens hat: Nick døde sidst
Bar.Refresh()
check(icon("Nick").hat.shown and not icon("Mathias").hat.shown, "Skammens hat sidder på den, der døde sidst")
TT = {}
nick = icon("Nick")
nick.scripts.OnEnter(nick)
check(ttHas("Skammens hat"), "tooltippen nævner hatten")
table.insert(db.events, { id = "bar-3", name = "Mathiasx", friend = "Mathias", class = "WARRIOR", killer = "Murloc", time = NOW - 5 })
Bar.Refresh()
check(icon("Mathias").hat.shown and not icon("Nick").hat.shown, "hatten flytter, når en anden dør")

-- Ingen nyheder
local saved = { db.events, db.loot, db.levelAt, db.ach, db.rareLog, db.duels }
db.events, db.loot, db.levelAt, db.ach, db.rareLog, db.duels = {}, {}, {}, {}, {}, {}
local lines = Bar.NewsLines(Bar.Items())
check(#lines == 1 and lines[1].text:find("Stille på kysten"), "stille dag: en pladsholder")
db.events, db.loot, db.levelAt, db.ach, db.rareLog, db.duels = unpack(saved)

-- -----------------------------------------------------------------------------
-- Flyt, lås, gem position
-- -----------------------------------------------------------------------------
rawset(bar, "StartMoving", function() MOVES = MOVES + 1 end)
rawset(bar, "GetPoint", function() return "TOPLEFT", UIParent, "TOPLEFT", 120.4, -80.6 end)
bar.scripts.OnDragStart(bar)
bar.scripts.OnDragStop(bar)
check(MOVES == 1, "baren kan trækkes")
local pos = db.settings.barPos
check(pos and pos[1] == "TOPLEFT" and pos[3] == 120 and pos[4] == -81, "positionen gemmes")
local slash = SlashCmdList["WASTEDCOAST"]
slash("bar lås")
check(db.settings.barLocked == true and lastPrint():find("låst"), "/wc4ever bar lås låser")
bar.scripts.OnDragStart(bar)
nick.scripts.OnDragStart(nick)
check(MOVES == 1, "en låst bar kan ikke flyttes, heller ikke fra et ikon")
slash("bar lås")
check(not db.settings.barLocked, "og låses op igen")
nick.scripts.OnDragStart(nick)
nick.scripts.OnDragStop(nick)
check(MOVES == 2, "træk i et ikon flytter baren")

slash("bar nyheder")
check(db.settings.barTicker == false and bar.news.shown == false, "nyhederne kan slås fra")
check(bar.logoText.shown and not bar.onlineText.shown and not bar.divider.shown, "uden nyheder står tallet på logoet")
slash("bar nyheder")
check(db.settings.barTicker == true and bar.news.shown == true, "og til igen")
slash("bar")
check(db.settings.bar == false and bar.shown == false, "/wc4ever bar skjuler baren")
slash("bar")
check(db.settings.bar == true and bar.shown == true, "og viser den igen")
slash("bar nulstil")
check(db.settings.barPos == nil and bar.shown, "bar nulstil flytter den tilbage")

-- v0.46: guild-chat lyser baren op
check(rawget(bar, "glow") == nil, "baren lyser ikke, før nogen skriver")
Fire("CHAT_MSG_GUILD", "hej", PLAYER .. "-Realm")
check(rawget(bar, "glow") == nil, "dine egne guild-beskeder lyser ikke baren op")
Fire("CHAT_MSG_GUILD", "hej", "mathiasx")
check(rawget(bar, "glow") == nil, "heller ikke med små bogstaver")
Fire("CHAT_MSG_GUILD", "hej", nil, "", "", "", "", 0, 0, "", 0, 1, "guid")
check(rawget(bar, "glow") == nil, "din GUID genkendes, selv uden navn")
SendChatMessage("hej", "GUILD")
Fire("CHAT_MSG_GUILD", "hej", nil)
check(rawget(bar, "glow") == nil, "en besked, du lige har sendt, lyser ikke op (navnet kan være en secret value)")
CLOCK = CLOCK + 10
Fire("CHAT_MSG_GUILD", "nogen til dungeon?", "Nickchar-Realm")
check(bar.glow and bar.glow.shown and bar.glowFrame.scripts.OnUpdate, "en vens guild-besked lyser baren op")
check(Bar.GlowAlpha(0) == 1 and Bar.GlowAlpha(99) == 0 and Bar.GlowAlpha(0.4) < 0.5, "lyset pulserer og slukker")
bar.glowFrame.scripts.OnUpdate(bar.glowFrame, 1)
check(bar.glow.shown and bar.glowFrame.scripts.OnUpdate, "lyser stadig efter 1 sek.")
bar.glowFrame.scripts.OnUpdate(bar.glowFrame, 2)
check(not bar.glow.shown and bar.glowFrame.scripts.OnUpdate == nil, "og slukker af sig selv efter et par sek.")
Fire("CHAT_MSG_GUILD", "?", nil)
check(bar.glow.shown, "en ukendt afsender (secret value) lyser også op")
bar.glowFrame.scripts.OnUpdate(bar.glowFrame, 5)
slash("bar guild")
check(db.settings.barGuildFlash == false and lastPrint():find("slået fra"), "/wc4ever bar guild slår det fra")
Fire("CHAT_MSG_GUILD", "hallo?", "Nickchar")
check(not bar.glow.shown, "slået fra lyser baren ikke op")
slash("bar guild")
check(db.settings.barGuildFlash == nil, "og til igen")

-- Indstillinger: tre nye afkrydsninger (bar, lås, nyheder)
local opts = ns.options
local found = {}
for _, cb in ipairs(opts.checks) do found[cb.label.text_] = cb end
check(found["Bande-bar"] and found["Lås"] and found["Nyheder"], "indstillingerne har bar, lås og nyheder")
check(found["Guild-chat"], "og guild-chat")
rawset(found["Guild-chat"], "GetChecked", function() return false end)
found["Guild-chat"].scripts.OnClick(found["Guild-chat"])
check(db.settings.barGuildFlash == false, "afkrydsningen slår guild-lyset fra")
rawset(found["Guild-chat"], "GetChecked", function() return true end)
found["Guild-chat"].scripts.OnClick(found["Guild-chat"])
check(db.settings.barGuildFlash == nil, "og til igen")
rawset(found["Bande-bar"], "GetChecked", function() return false end)
found["Bande-bar"].scripts.OnClick(found["Bande-bar"])
check(db.settings.bar == false and not bar.shown, "afkrydsningen skjuler baren")
rawset(found["Bande-bar"], "GetChecked", function() return true end)
found["Bande-bar"].scripts.OnClick(found["Bande-bar"])
check(bar.shown, "og viser den igen")

-- Opdatering: nye data markerer baren, og tikket opdaterer højst én gang i sekundet
hb("Andreas", "Andchar", "PRIEST", 8, "Elwynn Forest", 70)
Bar.Tick()
check(icon("Andreas").online and icon("Andreas").level.text_ == "8", "et nyt livstegn kommer på baren ved næste tik")
return PASSES
'''

passes = lua.execute(TESTS, ns)
print("OK,", passes, "checks passed")
