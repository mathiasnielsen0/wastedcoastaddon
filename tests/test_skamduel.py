# Test af skam-duellen (Skamduel.lua): hatbæreren udfordrer en ven. Taber vennen eller siger nej,
# får vennen Skammens hat; vinder vennen, bliver hatten. Kun inden for 2 levels. XJ-beskeden sendes
# og modtages, ødelagte beskeder afvises, hattens tid og nyheder tæller duellen med, demo og nulstilling.
# Kør: pip install lupa && python3 tests/test_skamduel.py WastedCoast [forever]
import sys, lupa.lua51 as L
from wowmock import MOCK, load_addon

ADDON = sys.argv[1]
FOREVER = len(sys.argv) > 2 and sys.argv[2] == "forever"
lua = L.LuaRuntime(unpack_returned_tuples=True)
lua.execute(MOCK)
if FOREVER:
    lua.execute('''
function GetBuildInfo() return "1.60.0", "1", "", 16001 end
C_Item = {
  GetItemInfo = GetItemInfo, IsEquippableItem = IsEquippableItem, IsEquippedItem = IsEquippedItem,
  GetItemCount = GetItemCount, GetItemIconByID = GetItemIcon,
}
GetItemInfo, IsEquippableItem, IsEquippedItem, GetItemCount, GetItemIcon = nil, nil, nil, nil, nil
''')
# Spillets duel-funktioner (addonet hooker dem ved login)
lua.execute('''
DUELS = {}
function AcceptDuel() DUELS[#DUELS+1] = "accept" end
function CancelDuel() DUELS[#DUELS+1] = "cancel" end
function StartDuel(unit) DUELS[#DUELS+1] = "start:" .. tostring(unit) end
''')
ns = lua.table()
load_addon(lua, ADDON, ns)

TESTS = r'''
local ns = ...
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end PASSES = (PASSES or 0) + 1 end
local function hb(friend, char, class, level, zone)
    Fire("CHAT_MSG_ADDON", "WCOAST", table.concat({ "H", friend, char, class, level, 100, zone, 0, "", "1" }, ";"), "GUILD", char)
end
local function pump() for _, tk in ipairs(TICKERS) do if tk.d == 0.3 then for i = 1, 600 do tk.f() end end end end
local function sentWith(prefix) pump() local out, seen = {}, {} for _, s in ipairs(SENT) do if s.msg:sub(1, #prefix) == prefix and not seen[s.msg] then seen[s.msg] = true out[#out+1] = s.msg end end return out end
local function split(s) local t = {} for p in (s .. ";"):gmatch("(.-);") do t[#t+1] = p end return t end
local function printed(s) for _, p in ipairs(PRINTS) do if p:find(s, 1, true) then return true end end end
local function xj(msg) Fire("CHAT_MSG_ADDON", "WCOAST", msg, "GUILD", "Nickchar") end
local function sys(msg) Fire("CHAT_MSG_SYSTEM", msg) end

Fire("ADDON_LOADED", "WastedCoast")
local db = WastedCoastDB
db.me = "Mathias"
db.settings.announce = true
Fire("PLAYER_LOGIN")
RunTimers()
CLOCK = CLOCK + 1000
local toasts = {}
local realToast = ns.Toast
ns.Toast = function(o) toasts[#toasts+1] = o return realToast(o) end
local S = ns.Skamduel
check(S ~= nil and ns.HandleHatDuelMessage ~= nil, "Skamduel.lua er indlæst")
check(S.hooked, "AcceptDuel og CancelDuel er hooket")
hb("Nick", "Nickchar", "MAGE", 39, "Westfall")     -- du er level 40 i attrappen
hb("Jeppe", "Jepchar", "ROGUE", 30, "Westfall")
hb("Frode", "Frodechar", "PRIEST", 42, "Westfall")
local function moves(f) return db.hatDuels[f] or {} end

-- Nick døde sidst og bærer hatten
table.insert(db.events, { id = "d1", friend = "Nick", name = "Nickchar", time = NOW - 500, killer = "Hogger", zone = "Elwynn" })
check(ns.HatHolder() == "Nick", "Nick bærer hatten")

-- -----------------------------------------------------------------------------
-- Afslag: du siger nej til hatbærerens duel
-- -----------------------------------------------------------------------------
SENT, PRINTS = {}, {}
Fire("DUEL_REQUESTED", "Nickchar")
check(S.Pending() ~= nil, "udfordringen fra hatbæreren gælder")
check(printed("udfordrer dig"), "du bliver advaret: " .. table.concat(PRINTS, " | "))
CancelDuel()
Fire("DUEL_FINISHED")
check(#moves("Mathias") == 1 and moves("Mathias")[1].why == "nej" and moves("Mathias")[1].from == "Nick", "nej giver dig hatten")
check(ns.HatHolder() == "Mathias", "du bærer hatten nu")
local _, ev, mv = ns.HatLatest()
check(ev == nil and mv and mv.why == "nej", "hatten kom med en skam-duel")
local xjs = sentWith("XJ;")
check(#xjs == 1, "én XJ-besked sendt: " .. #xjs)
local p = split(xjs[1])
check(p[2] == "Mathias" and p[4] == "Nick" and p[5] == "nej" and tonumber(p[6]) == NOW and p[7] == "40" and p[8] == "39", "XJ-felterne: " .. xjs[1])
check(#xjs[1] <= 255, "under 255 tegn")
check(toasts[#toasts] and toasts[#toasts].head == "SKAM-DUEL", "toast om hatten")
check(printed("går videre fra"), "chatbesked om hatten")

-- -----------------------------------------------------------------------------
-- Nu bærer du hatten: du udfordrer Nick, han taber (hans addon sender XJ)
-- -----------------------------------------------------------------------------
PRINTS = {}
TARGET_NAME, TARGET_LEVEL = "Nickchar", 39
StartDuel("target")
check(printed("Duellen gælder"), "hatbæreren får at vide, at duellen gælder hatten")
TARGET_NAME = "Jepchar"; TARGET_LEVEL = 30
PRINTS = {}
StartDuel("target")
check(printed("gælder ikke"), "for stor level-forskel: gælder ikke")
TARGET_NAME = nil

NOW = NOW + 100
toasts = {}
xj(table.concat({ "XJ", "Nick", "Mathiasx-" .. NOW .. "-duel", "Mathias", "duel", NOW, 39, 40, "Westfall" }, ";"))
check(#moves("Nick") == 1 and ns.HatHolder() == "Nick", "Nick tabte og har hatten")
check(#toasts == 1 and toasts[1].head == "SKAM-DUEL", "frisk skam-duel giver toast")
xj(table.concat({ "XJ", "Nick", "Mathiasx-" .. NOW .. "-duel", "Mathias", "duel", NOW, 39, 40, "Westfall" }, ";"))
check(#moves("Nick") == 1 and #toasts == 1, "samme besked to gange tæller én gang")

-- -----------------------------------------------------------------------------
-- Tab: Nick udfordrer dig og vinder
-- -----------------------------------------------------------------------------
NOW = NOW + 100
Fire("DUEL_REQUESTED", "Nickchar")
AcceptDuel()
Fire("DUEL_FINISHED")
check(S.Pending() ~= nil, "accepteret: venter på resultatet")
sys("Nickchar has defeated Mathiasx in a duel")
check(#moves("Mathias") == 2 and moves("Mathias")[2].why == "duel", "tabt duel giver dig hatten")
check(ns.HatHolder() == "Mathias", "du har hatten igen")

-- Du vinder over hatbæreren: hatten bliver
NOW = NOW + 100
xj(table.concat({ "XJ", "Nick", "id-x", "Mathias", "duel", NOW, 39, 40, "" }, ";"))
check(ns.HatHolder() == "Nick", "Nick har den")
NOW = NOW + 100
PRINTS = {}
Fire("DUEL_REQUESTED", "Nickchar")
AcceptDuel()
sys("Mathiasx has defeated Nickchar in a duel")
check(#moves("Mathias") == 2 and ns.HatHolder() == "Nick", "vinder du, bliver hatten hos Nick")
check(printed("bliver, hvor den er"), "besked om, at du slap")

-- Udfordreren aflyser, før du svarer: tæller ikke
Fire("DUEL_REQUESTED", "Nickchar")
Fire("DUEL_FINISHED")
check(S.Pending() == nil, "aflyst af udfordreren")
CancelDuel()
check(#moves("Mathias") == 2, "intet afslag, når udfordringen er væk")

-- -----------------------------------------------------------------------------
-- Gælder ikke: for stor level-forskel, ikke hatbæreren, ukendt level, en fremmed
-- -----------------------------------------------------------------------------
db.events[#db.events + 1] = { id = "d2", friend = "Jeppe", name = "Jepchar", time = NOW + 1 }
NOW = NOW + 10
check(ns.HatHolder() == "Jeppe", "Jeppe døde og har hatten")
PRINTS = {}
Fire("DUEL_REQUESTED", "Jepchar")
check(S.Pending() == nil and printed("mere end 2 levels"), "10 levels fra hinanden: gælder ikke")
CancelDuel()
check(ns.HatHolder() == "Jeppe", "Jeppe har stadig hatten")
Fire("DUEL_REQUESTED", "Frodechar")
check(S.Pending() == nil, "Frode bærer ikke hatten")
CancelDuel()
Fire("DUEL_REQUESTED", "Gankmaster")
check(S.Pending() == nil, "en fremmed tæller ikke")
CancelDuel()
db.friends.Jeppe.chars.Jepchar.level = 41
Fire("DUEL_REQUESTED", "Jepchar")
check(S.Pending() ~= nil, "inden for 2 levels (40 mod 41)")
-- Hatten skifter hoved, før du svarer (Frode dør): så gælder afslaget ikke
db.events[#db.events + 1] = { id = "d3", friend = "Frode", name = "Frodechar", time = NOW + 1 }
NOW = NOW + 10
CancelDuel()
check(ns.HatHolder() == "Frode", "afslaget gælder ikke, når hatten er flyttet imens")
db.friends.Frode.chars.Frodechar.level = nil
Fire("DUEL_REQUESTED", "Frodechar")
check(S.Pending() == nil, "ukendt level: gælder ikke")
CancelDuel()

-- -----------------------------------------------------------------------------
-- Ødelagte beskeder
-- -----------------------------------------------------------------------------
local n = #moves("Nick")
xj("XJ;Nick;id1;Fremmed;duel;" .. NOW)
xj("XJ;Nick;id2;Nick;duel;" .. NOW)
xj("XJ;Nick;id3;Mathias;vandt;" .. NOW)
xj("XJ;Nick;id4;Mathias;duel;abc")
xj("XJ;Nick;;Mathias;duel;" .. NOW)
xj("XJ;Nick;id5;Mathias;duel;" .. (NOW + 99999))
xj("XJ;Mathias;id6;Nick;duel;" .. NOW)
xj("XJ;Ukendt;id7;Nick;duel;" .. NOW)
xj("XJ;Nick")
check(#moves("Nick") == n and #moves("Mathias") == 2 and not db.hatDuels.Ukendt, "ødelagte beskeder afvises")
-- Gammel duel fra synk: gemmes, men ingen toast
toasts = {}
xj(table.concat({ "XJ", "Nick", "gammel", "Jeppe", "nej", NOW - 90000 }, ";"))
check(#moves("Nick") == n + 1 and #toasts == 0, "historik fra synk giver ingen toast")

-- -----------------------------------------------------------------------------
-- Hattens tid, nyheder og synk
-- -----------------------------------------------------------------------------
local items = ns.Bar.Items(NOW, 100, 10 * 86400)
local hatNews = 0
for _, it in ipairs(items) do if it.kind == "hat" then hatNews = hatNews + 1 end end
check(hatNews >= 4, "skam-duellerne står i nyhederne: " .. hatNews)
SENT = {}
S.SendLog()
local log = sentWith("XJ;Mathias;")
check(#log == 2, "synk sender dine skam-dueller: " .. #log)
check(S.Text({ to = "Mathias", from = "Nick", why = "nej" }):find("sagde nej", 1, true), "teksten til hatte-panelet")

-- -----------------------------------------------------------------------------
-- Demo og nulstilling
-- -----------------------------------------------------------------------------
S.MakeDemo()
SENT = {}
S.SendLog()
for _, s in ipairs(sentWith("XJ;")) do check(not s:find("demo", 1, true), "demo sendes aldrig") end
S.ClearDemo()
for _, list in pairs(db.hatDuels) do for _, m in ipairs(list) do check(not m.demo, "demo fjernet") end end
ns.ResetPranks()
check(next(db.hatDuels) == nil, "nulstillet sammen med de andre drillerier")
check(ns.HatHolder() == "Frode", "uden skam-dueller: den, der døde sidst")
return PASSES
'''
passes = lua.execute(TESTS, ns)
print("OK,", passes, "checks passed" + (" (forever)" if FOREVER else ""))
