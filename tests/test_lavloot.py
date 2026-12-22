# Test af samlet loot fra lave dungeons (v0.47, Lavloot.lua): reglen (tabel og sete mobs), at lootet
# samles til én nyhed pr. tur uden toasts, synk med nye og gamle versioner og tooltippen.
# Kør: pip install lupa && python3 tests/test_lavloot.py WastedCoast
import sys, lupa.lua51 as L
from wowmock import MOCK, load_addon

ADDON = sys.argv[1]
lua = L.LuaRuntime(unpack_returned_tuples=True)
lua.execute(MOCK)
lua.execute('''
TT = {}
GameTooltip.AddLine = function(_, s) TT[#TT+1] = tostring(s) end
GameTooltip.AddDoubleLine = function(_, a, b) TT[#TT+1] = tostring(a) .. " | " .. tostring(b) end
-- En dungeon og en level 60
INST, INST_KIND, MY_LEVEL = "Zul'Farrak", "party", 60
function IsInInstance() if INST then return true, INST_KIND end return false, "none" end
function GetInstanceInfo() return INST end
function UnitLevel(u) if u == "player" then return MY_LEVEL end if u == "target" then return TARGET_LEVEL end return 40 end
TARGET_HOSTILE = true
function UnitIsPlayer(u) return false end
function UnitCanAttack(a, u) return TARGET_HOSTILE end
''')
ns = lua.table()
load_addon(lua, ADDON, ns)

TESTS = r'''
local ns = ...
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end PASSES = (PASSES or 0) + 1 end
local function pump() for _, tk in ipairs(TICKERS) do if tk.d == 0.3 then for i = 1, 600 do tk.f() end end end end
local function link(id, name, hex) return "|cff" .. (hex or "0070dd") .. "|Hitem:" .. id .. "::::::::60:::::|h[" .. name .. "]|h|r" end
local function drop(id, name, hex) Fire("CHAT_MSG_LOOT", "You receive loot: " .. link(id, name, hex) .. ".") RunTimers() NOW = NOW + 30 end
local function msg(m, sender) Fire("CHAT_MSG_ADDON", "WCOAST", m, "GUILD", sender or "Nickchar") end
local function lootLines() local out = {} for _, it in ipairs(ns.Bar.Items(nil, 100)) do if it.kind == "loot" then out[#out + 1] = it end end return out end
local function sentL() pump() local out = {} for _, s in ipairs(SENT) do if s.msg:sub(1, 2) == "L;" then out[#out + 1] = s.msg end end return out end

Fire("ADDON_LOADED", "WastedCoast")
local db = WastedCoastDB
db.me = "Mathias"
Fire("PLAYER_LOGIN")
RunTimers()
STARTED_LONG_AGO = true
CLOCK = CLOCK + 1000
wipe(db.loot) wipe(db.lootSeen)
db.levelAt, db.ach, db.rareLog, db.duels = {}, {}, {}, {}
db.settings.announce = true
local toasts = 0
local origToast = ns.LootToast
ns.LootToast = function(...) toasts = toasts + 1 return origToast(...) end
local Lav = ns.Lavloot
check(Lav ~= nil, "modulet er indlæst")

-- -----------------------------------------------------------------------------
-- Reglen
-- -----------------------------------------------------------------------------
check(Lav.DungeonLevel("Zul'Farrak") == 48, "Zul'Farrak er level 48")
check(Lav.DungeonLevel("Deadmines") == 21 and Lav.DungeonLevel("The Deadmines") == 21, "'The' foran er ligegyldigt")
check(Lav.IsLow() == true, "level 60 i Zul'Farrak er lavt")
MY_LEVEL = 58
check(Lav.IsLow() == true, "level 58 i Zul'Farrak er lige netop lavt (10 over)")
MY_LEVEL = 57
check(Lav.IsLow() == false, "level 57 i Zul'Farrak er ikke lavt")
MY_LEVEL = 60
INST = "Blackrock Depths"
check(Lav.IsLow() == false, "level 60 i Blackrock Depths er ikke lavt")
INST, INST_KIND = "Molten Core", "raid"
check(Lav.IsLow() == false, "raids er aldrig lave")
INST, INST_KIND = nil, nil
check(Lav.IsLow() == false, "uden for en instans er intet lavt")

-- En ny dungeon, vi ikke kender: de mobs, du ser derinde, afgør det
INST, INST_KIND = "Forever Crypt", "party"
check(Lav.IsLow() == false, "ukendt dungeon uden sete mobs: vises som altid")
TARGET_NAME, TARGET_LEVEL = "Ghoul", 44
Fire("PLAYER_TARGET_CHANGED")
check(Lav.DungeonLevel("Forever Crypt") == 44 and Lav.IsLow() == true, "sete mobs på level 44 gør dungeonen lav")
TARGET_HOSTILE, TARGET_LEVEL = false, 70
Fire("PLAYER_TARGET_CHANGED")
check(Lav.DungeonLevel("Forever Crypt") == 44, "venlige NPC'er tæller ikke")
TARGET_HOSTILE, TARGET_LEVEL = true, -1
Fire("PLAYER_TARGET_CHANGED")
check(Lav.IsLow() == false, "en mob med kranie gør dungeonen høj")
-- Forever har skaleret en gammel dungeon op: de sete mobs vinder over tabellen
INST = "Zul'Farrak"
TARGET_LEVEL = 60
Fire("PLAYER_TARGET_CHANGED")
check(Lav.DungeonLevel("Zul'Farrak") == 60 and Lav.IsLow() == false, "skalerede mobs vinder over tabellen")
Lav.seen.zulfarrak = nil
check(Lav.DungeonLevel("Zul'Farrak") == 48, "glemt igen")
TARGET_NAME, TARGET_LEVEL = nil, nil

-- -----------------------------------------------------------------------------
-- Din egen loot i Zul'Farrak: gemt, men samlet til én nyhed uden toasts
-- -----------------------------------------------------------------------------
local before = #PRINTS
drop(9240, "Mallet of Zul'Farrak")
drop(9243, "Shriveled Heart")
drop(9379, "Sang'thraze the Deflector", "a335ee")   -- epic: også samlet
drop(9478, "Ripsaw")
check(#db.loot == 4, "alle fire ting er gemt: " .. #db.loot)
local allLo = true
for _, ev in ipairs(db.loot) do if not ev.lo or ev.ctx ~= "dungeon" then allLo = false end end
check(allLo, "alle er mærket lo")
check(toasts == 0, "ingen toasts, heller ikke for epic")
local won = false
for i = before + 1, #PRINTS do if PRINTS[i]:find("vandt", 1, true) then won = true end end
check(not won, "ingen chat-linjer om lootet")
local ll = lootLines()
check(#ll == 1, "én samlet nyhed: " .. #ll)
check(ll[1].text:find("fik 4 ting i", 1, true) and ll[1].text:find("Zul'Farrak", 1, true), "teksten: " .. ll[1].text)
check(not ns.Bar.IsHot(ll[1]), "den samlede linje folder ikke baren ud")
check(#ll[1].lines == 4 and ll[1].lines[1]:find("Ripsaw", 1, true), "tooltippen har tingene, nyeste først")

-- Synk: L-beskeden har "1" sidst
local sl = sentL()
check(#sl >= 4, "lootet sendes stadig")
check(sl[#sl]:sub(-2) == ";1", "lav-feltet står sidst: " .. sl[#sl])

-- Tooltip ved musen over
local row = ns.barFrame.rows[1]
for _, r in ipairs(ns.barFrame.rows) do if r.line and r.line.item and r.line.item.lines then row = r end end
wipe(TT)
ns.Bar.UpdateTicker()
for _, r in ipairs(ns.barFrame.rows) do if r.line and r.line.item and r.line.item.lines then row = r end end
row.scripts.OnEnter(row)
local tt = table.concat(TT, "\n")
check(tt:find("Mallet of Zul'Farrak", 1, true) and tt:find("Sang'thraze", 1, true), "musen over viser tingene: " .. tt)

-- Over en time senere er det en ny tur
NOW = NOW + 7200
drop(9241, "Embalmed Shroud")
drop(9242, "Ancient Tablet")
ll = lootLines()
check(#ll == 2, "to ture giver to linjer: " .. #ll)
check(ll[1].text:find("fik 2 ting", 1, true), "den nyeste tur står øverst")

-- En tur med kun én ting er en almindelig loot-linje
NOW = NOW + 7200
drop(9244, "Lonely Ring")
ll = lootLines()
check(#ll == 3 and ll[1].text:find("Lonely Ring", 1, true) and ll[1].link, "én ting = almindelig linje med item-tooltip")

-- Ude i verden: som altid
INST = nil
drop(9245, "World Drop", "a335ee")
check(toasts == 1, "epic i verden giver stadig toast")
check(db.loot[#db.loot].lo == nil, "ikke mærket lo")
ll = lootLines()
check(#ll == 4 and ll[1].text:find("World Drop", 1, true), "egen linje")

-- -----------------------------------------------------------------------------
-- Venners loot: ny version med "1", gammel version uden feltet
-- -----------------------------------------------------------------------------
wipe(db.loot) wipe(db.lootSeen)
local t = NOW
local function L(id, item, name, lo, ctx)
    return table.concat({ "L", id, "Nick", "Nickchar", "MAGE", "item:" .. item, 3, "drop", ctx or "dungeon",
        "Zul'Farrak", t, name, lo }, ";")
end
toasts = 0
msg(L("L-n1", 9240, "Mallet", "1"))
msg(L("L-n2", 9243, "Heart", "1"))
msg(L("L-n3", 9478, "Ripsaw", "1"))
check(toasts == 0, "venners lave loot giver ingen toast")
ll = lootLines()
check(#ll == 1 and ll[1].text:find("fik 3 ting", 1, true), "venners lave loot samles: " .. (ll[1] and ll[1].text or "?"))
-- Ældre version: intet felt 13
local old = table.concat({ "L", "L-n4", "Nick", "Nickchar", "MAGE", "item:9300", 3, "drop", "dungeon", "Zul'Farrak", t, "Old" }, ";")
msg(old)
check(#lootLines() == 2, "loot fra en ældre version vises for sig")
-- "1" i en ikke-dungeon tæller ikke
msg(L("L-n5", 9301, "Outside", "1", "world"))
local ev5
for _, ev in ipairs(db.loot) do if ev.id == "L-n5" then ev5 = ev end end
check(ev5 and ev5.lo == nil, "lav-feltet kræver en dungeon")
check(#db.loot == 5, "alt er gemt")

return PASSES
'''
passes = lua.execute(TESTS, ns)
print("OK,", passes, "checks passed")
