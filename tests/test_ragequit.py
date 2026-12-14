# Test af rage quit-tælleren (RageQuit.lua): død + logout inden for 2 minutter, /reload tæller ikke,
# besked ved næste login (XQ), popup hos vennerne, synk, Bus Knud-bonussen, ødelagte beskeder,
# nyheder, sladder, demo og kommandoer.
# Kør: pip install lupa && python3 tests/test_ragequit.py WastedCoast [forever]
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
local function xq(...)
    Fire("CHAT_MSG_ADDON", "WCOAST", table.concat({ "XQ", ... }, ";"), "GUILD", "Somechar")
end
local function die()
    Fire("PLAYER_UNGHOST") Fire("PLAYER_DEAD")
end

local slash = SlashCmdList["WASTEDCOAST"]
Fire("ADDON_LOADED", "WastedCoast")
local db = WastedCoastDB
db.me = "Mathias"
Fire("PLAYER_LOGIN")
RunTimers()
CLOCK = CLOCK + 1000
local toasts = {}
local realToast = ns.Toast
ns.Toast = function(o) toasts[#toasts+1] = o return realToast(o) end
local function lastToast(kind) for i = #toasts, 1, -1 do if toasts[i].kind == kind then return toasts[i] end end end
local R = ns.RageQuit
check(R ~= nil and ns.HandleRageQuitMessage ~= nil and ns.RageQuitSlash ~= nil, "RageQuit.lua er indlæst")
hb("Nick", "Nickchar", "MAGE", 30, "Stormwind City")
hb("Jeppe", "Jepchar", "ROGUE", 30, "Ironforge")

-- -----------------------------------------------------------------------------
-- Bus Knud-bonussen: Jeppe starter som nummer 1
-- -----------------------------------------------------------------------------
check(R.IsBusKnud("Jeppe") and not R.IsBusKnud("Nick") and not R.IsBusKnud("Mathias"), "Jeppe er Bus Knud")
check(R.Bonus("Jeppe") == R.BONUS and R.BONUS > 0 and R.Bonus("Nick") == 0, "kun Jeppe har bonus")
local board = R.Board()
check(board[1].friend == "Jeppe" and board[1].total == R.BONUS and board[1].measured == 0, "Jeppe står øverst fra start")
check(#db.ragequit.log == 0, "bonussen gemmes ikke i loggen")

-- -----------------------------------------------------------------------------
-- Din egen død og logout
-- -----------------------------------------------------------------------------
-- Ingen død: logout giver intet
Fire("PLAYER_LOGOUT")
check(db.ragequit.pending == nil, "logout uden død er ikke rage quit")

-- Død, og logout 3 minutter efter: ikke rage quit
die()
local deaths = #db.events
check(deaths >= 1, "dødsfaldet er gemt af kernen")
NOW = NOW + 180
Fire("PLAYER_LOGOUT")
check(db.ragequit.pending == nil, "logout efter 3 min. er ikke rage quit")

-- Død og logout efter 40 sekunder: ventende rage quit
NOW = NOW + 2000
CLOCK = CLOCK + 2000
die()
local diedAt = NOW
NOW = NOW + 40
Fire("PLAYER_LOGOUT")
local p = db.ragequit.pending
check(p and p.dt == 40 and p.t == NOW, "logout 40 sek. efter døden er ventende rage quit")
check(#db.ragequit.log == 0, "ikke talt endnu")

-- /reload tæller ikke
SENT = {}
R.OnEnterWorld(false, true)
check(db.ragequit.pending == nil and #db.ragequit.log == 0 and #sentWith("XQ;") == 0, "/reload tæller ikke")

-- Igen, nu med et rigtigt login bagefter
Fire("PLAYER_LOGOUT")
check(db.ragequit.pending ~= nil, "ventende igen")
NOW = NOW + 3600
SENT = {}
PRINTS = {}
R.OnEnterWorld(true, false)
check(db.ragequit.pending == nil and #db.ragequit.log == 1, "rage quit talt ved login")
local e = db.ragequit.log[1]
check(e.friend == "Mathias" and e.dt == 40 and e.t == diedAt + 40, "felterne er rigtige")
local msgs = sentWith("XQ;Mathias;")
check(#msgs == 1, "vennerne får besked: " .. #msgs)
local t = split(msgs[1])
check(t[3] == tostring(diedAt + 40) and t[4] == "40" and t[9] == "1" and #msgs[1] <= 255, "beskedens felter: " .. msgs[1])
check(printed("RAGE QUIT"), "du får en velkomst tilbage")
-- Samme login igen giver ingen dublet
R.OnEnterWorld(true, false)
check(#db.ragequit.log == 1, "ingen dublet")

-- Ældre klient uden argumenter: kort pause = genindlæsning
die()
NOW = NOW + 10
Fire("PLAYER_LOGOUT")
check(db.ragequit.pending ~= nil, "ventende")
NOW = NOW + 5
R.OnEnterWorld(nil, nil)
check(#db.ragequit.log == 1, "uden argumenter og kort pause: /reload")

-- PLAYER_ENTERING_WORLD-eventet sætter det i gang (første gang i sessionen)
NOW = NOW + 3000
CLOCK = CLOCK + 3000
die()
NOW = NOW + 100
Fire("PLAYER_LOGOUT")
check(db.ragequit.pending ~= nil and db.ragequit.pending.dt == 100, "logout efter 100 sek.")
NOW = NOW + 600
TIMERS = {}
Fire("PLAYER_ENTERING_WORLD", true, false)
RunTimers()
check(db.ragequit.pending == nil and #db.ragequit.log == 2, "login-eventet tæller rage quittet")

-- -----------------------------------------------------------------------------
-- Vennernes rage quits
-- -----------------------------------------------------------------------------
toasts = {}
PRINTS = {}
xq("Nick", tostring(NOW - 30), "12", "Nickchar", "30", "Hogger", "Elwynn Forest", "1")
local qt = lastToast("ragequit")
check(qt and qt.title:find("Nick", 1, true) and qt.text:find("Hogger", 1, true), "popup hos vennerne")
check(printed("RAGE QUIT"), "linje i chatten")
check(R.Counts()["Nick"] == 1, "Nick har 1")
-- Dublet
xq("Nick", tostring(NOW - 30), "12", "Nickchar", "30", "Hogger", "Elwynn Forest", "1")
check(R.Counts()["Nick"] == 1, "dublet ignoreres")
-- Fra synk (live = 0): ingen popup
toasts = {}
xq("Nick", tostring(NOW - 86400 * 3), "50", "Nickchar", "29", "", "", "0")
check(R.Counts()["Nick"] == 2 and not lastToast("ragequit"), "synk tæller, men giver ingen popup")
-- Ældre live-besked end et døgn: ingen popup
xq("Nick", tostring(NOW - 86400 * 2), "50", "Nickchar", "29", "", "", "1")
check(R.Counts()["Nick"] == 3 and not lastToast("ragequit"), "gammelt rage quit giver ingen popup")
-- Slå popuppen fra
slash("ragequit fra")
check(db.settings.ragequit == false, "popup fra")
xq("Jeppe", tostring(NOW - 5), "7", "Jepchar", "30", "Murloc", "Westfall", "1")
check(not lastToast("ragequit") and R.Counts()["Jeppe"] == 1, "fra: tæller, men ingen popup")
slash("ragequit til")
check(db.settings.ragequit == nil, "popup til")

-- Ødelagte og falske beskeder
local before = #db.ragequit.log
xq("Fremmed", tostring(NOW), "10", "x", "1", "", "", "1")
xq("Mathias", tostring(NOW + 1), "10", "x", "1", "", "", "1")
xq("Nick", "abc", "10")
xq("Nick", tostring(NOW - 99), "500", "x", "1", "", "", "1")
xq("Nick", tostring(NOW - 98), "-1")
xq("Nick")
check(#db.ragequit.log == before, "ugyldige beskeder ignoreres")

-- Tavlen: Bus Knud er stadig nummer 1
board = R.Board()
check(board[1].friend == "Jeppe" and board[1].total == R.BONUS + 1, "Jeppe fører med bonus")
local nick
for _, row in ipairs(board) do if row.friend == "Nick" then nick = row end end
check(nick.total == 3 and nick.fastest == 12, "Nicks række")
PRINTS = {}
slash("ragequit")
check(printed("Bus Knud-bonus") and printed("Rage quit"), "/wc4ever ragequit viser tavlen")

-- Synk: kun egne, live = 0
SENT = {}
R.SendLog()
local own = {}
for _, m in ipairs(sentWith("XQ;")) do if m:sub(-2) == ";0" then own[#own+1] = m end end
check(#own == 2 and own[1]:sub(1, 11) == "XQ;Mathias;", "synk sender egne rage quits: " .. #own)

-- Nyheder og sladder
do
    local found = false
    for _, it in ipairs(ns.Bar.Items(NOW, 100, 30 * 86400) or {}) do if it.kind == "ragequit" then found = true end end
    check(found, "rage quits i nyhederne")
end
do
    local found = false
    for _, l in ipairs(ns.GossipLines(0) or {}) do if tostring(l):find("rage quit", 1, true) then found = true end end
    check(found, "rage quits i sladderen")
end

-- Popuppen kan testes uden at sende noget
SENT = {}
toasts = {}
slash("ragequit test")
check(lastToast("ragequit") and #sentWith("XQ;") == 0, "ragequit test")

-- Demo
R.MakeDemo()
local demos = 0
for _, x in ipairs(db.ragequit.log) do if x.demo then demos = demos + 1 end end
check(demos == 1, "demo")
SENT = {}
R.SendLog()
for _, m in ipairs(sentWith("XQ;")) do check(not m:find("Defias"), "demo sendes aldrig") end
R.ClearDemo()
for _, x in ipairs(db.ragequit.log) do check(not x.demo, "demo fjernet") end
R.Reset()
check(#db.ragequit.log == 0 and R.Board()[1].friend == "Jeppe", "nulstil, Jeppe er stadig nummer 1")

-- Data fra en ældre version uden db.ragequit
db.ragequit = nil
check(R.Board()[1].total == R.BONUS, "uden db.ragequit")
return PASSES
'''

passes = lua.execute(TESTS, ns)
print("OK,", passes, "checks passed", "(forever)" if FOREVER else "")
