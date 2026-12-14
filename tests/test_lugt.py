# Test af Lugtemeteret (Lugt.lua): /fart på en vens karakter tælles, /fart med et navn tælles
# først, når spillets emote-linje kommer, hån-knappens prut tælles ikke to gange, XF-beskeden
# sendes og modtages (største tal vinder), ødelagte beskeder, oversigten, demo og nulstilling.
# Kør: pip install lupa && python3 tests/test_lugt.py WastedCoast [forever]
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
local function xf(msg) Fire("CHAT_MSG_ADDON", "WCOAST", msg, "GUILD", "Nickchar") end

Fire("ADDON_LOADED", "WastedCoast")
local db = WastedCoastDB
db.me = "Mathias"
Fire("PLAYER_LOGIN")
RunTimers()
CLOCK = CLOCK + 1000
local Lugt = ns.Lugt
check(Lugt ~= nil and ns.HandleLugtMessage ~= nil and ns.LugtSlash ~= nil, "Lugt.lua er indlæst")
hb("Nick", "Nickchar", "MAGE", 34, "Westfall")
hb("Jeppe", "Jepchar", "ROGUE", 30, "Westfall")
local function mine(friend) local r = db.lugt.rows.Mathias return r and r[friend] or 0 end

-- -----------------------------------------------------------------------------
-- /fart på target
-- -----------------------------------------------------------------------------
TARGET_NAME = "Nickchar"
DoEmote("FART", "")
check(mine("Nick") == 1, "/fart på Nicks karakter tæller: " .. tostring(mine("Nick")))
DoEmote("FART")
check(mine("Nick") == 1, "lige bagefter tæller ikke (spam-værn)")
CLOCK = CLOCK + 2
DoEmote("fart")
check(mine("Nick") == 2, "små bogstaver i token virker også")
CLOCK = CLOCK + 2
DoEmote("SLAP")
check(mine("Nick") == 2, "andre emotes tæller ikke")
TARGET_NAME = "Hogger"
DoEmote("FART")
check(mine("Nick") == 2 and not db.lugt.rows.Mathias.Hogger, "et target, der ikke er en ven, tæller ikke")
TARGET_NAME = "Mathiasx"
db.chars["Mathiasx"] = "Mathias"
CLOCK = CLOCK + 2
DoEmote("FART")
check(not db.lugt.rows.Mathias.Mathias, "din egen karakter tæller ikke")
TARGET_NAME = nil
CLOCK = CLOCK + 2
DoEmote("FART")
check(mine("Nick") == 2, "/fart uden target tæller ikke")

-- -----------------------------------------------------------------------------
-- /fart med et navn: kun når spillet siger, at det lykkedes
-- -----------------------------------------------------------------------------
CLOCK = CLOCK + 2
DoEmote("FART", "jepchar")
check(mine("Jeppe") == 0, "navnet alene tæller ikke endnu")
Fire("CHAT_MSG_TEXT_EMOTE", "You fart at Jepchar.", "Mathiasx-Realm")
check(mine("Jeppe") == 1, "spillets emote-linje bekræfter prutten")
CLOCK = CLOCK + 2
DoEmote("FART", "Jepchar")
Fire("CHAT_MSG_TEXT_EMOTE", "Nickchar farts at Jepchar.", "Nickchar")
check(mine("Jeppe") == 1, "en andens emote-linje bekræfter ikke")
CLOCK = CLOCK + 5
Fire("CHAT_MSG_TEXT_EMOTE", "You fart at Jepchar.", "Mathiasx")
check(mine("Jeppe") == 1, "for sent: tæller ikke")
DoEmote("FART", "Ukendt")
Fire("CHAT_MSG_TEXT_EMOTE", "You fart.", "Mathiasx")
check(mine("Jeppe") == 1, "ukendt navn tæller ikke")

-- -----------------------------------------------------------------------------
-- Sendes samlet efter lidt tid
-- -----------------------------------------------------------------------------
SENT = {}
RunTimers()
local msgs = sentWith("XF;")
check(#msgs == 1, "én XF-besked: " .. #msgs)
local t = split(msgs[1])
check(t[2] == "Mathias" and tonumber(t[3]) and #msgs[1] <= 255, "fra og tid")
local got = {}
for i = 4, #t - 1, 2 do got[t[i]] = tonumber(t[i + 1]) end
check(got.Nick == 2 and got.Jeppe == 1 and not got.Mathias, "rækken: Nick 2, Jeppe 1")

-- Synk sender også rækken
SENT = {}
ns.SendMyExtras(true)
check(#sentWith("XF;Mathias;") == 1, "synk sender rækken")

-- -----------------------------------------------------------------------------
-- Hån-knappens prut tælles ikke to gange
-- -----------------------------------------------------------------------------
TARGET_NAME = "Nickchar"
Fire("CHAT_MSG_ADDON", "WCOAST", table.concat({ "D", "Nickchar-" .. NOW, "Nickchar", "MAGE", "Defias", "Nærkamp", 30, "Westfall", NOW, "Nick", 31 }, ";"), "GUILD", "Nickchar")
CLOCK = CLOCK + 30
EMOTES = {}
check(ns.HaanSend("Nick") == true, "prut fra hån-knappen")
check(#EMOTES == 1 and EMOTES[1] == "FART>target", "spillets /fart blev lavet")
check(mine("Nick") == 2, "men den tælles ikke i rækken (den står i hån-loggen)")
local m, sent, recv = Lugt.Matrix(true)
check(m.Mathias.Nick == 3 and sent.Mathias == 4 and recv.Nick == 3, "oversigten lægger hån-prutten til: " .. tostring(m.Mathias.Nick) .. " " .. tostring(sent.Mathias))

-- -----------------------------------------------------------------------------
-- Modtag en vens række
-- -----------------------------------------------------------------------------
xf("XF;Nick;" .. NOW .. ";Jeppe;4;Mathias;2")
check(db.lugt.rows.Nick.Jeppe == 4 and db.lugt.rows.Nick.Mathias == 2, "Nicks række gemt")
xf("XF;Nick;" .. NOW .. ";Jeppe;3;Mathias;5")
check(db.lugt.rows.Nick.Jeppe == 4 and db.lugt.rows.Nick.Mathias == 5, "største tal vinder pr. felt")
-- Ødelagte og ondsindede beskeder
xf("XF;Nick;" .. NOW .. ";Hogger;9;Nick;9;Jeppe;abc;Jeppe;-3;Jeppe;2.5")
check(not db.lugt.rows.Nick.Hogger and not db.lugt.rows.Nick.Nick and db.lugt.rows.Nick.Jeppe == 4, "ukendte, sig selv og forkerte tal afvises")
xf("XF;Mathias;" .. NOW .. ";Nick;99")
check(mine("Nick") == 2, "din egen række kan ikke overskrives udefra")
xf("XF;Hogger;" .. NOW .. ";Nick;5")
check(not db.lugt.rows.Hogger, "ukendt afsender afvises")
xf("XF;Nick")
xf("XF;Nick;abc;Jeppe;10")
xf("XF")
check(db.lugt.rows.Nick.Jeppe == 4, "manglende felter: intet gemt")
xf("XF;Nick;" .. NOW .. ";Jeppe;5;Mathias")
check(db.lugt.rows.Nick.Jeppe == 5, "et ufuldendt sidste par ignoreres")

-- -----------------------------------------------------------------------------
-- Oversigten og kommandoen
-- -----------------------------------------------------------------------------
PRINTS = {}
check(ns.PrankSlash("lugt", "") == true, "/wc4ever lugt")
check(printed("Lugtemeteret: flest prutter givet: Nick (10). Flest fået: Nick (5).") or printed("Lugtemeteret: flest prutter givet: Nick (10). Flest fået: Jeppe (6)."), "oversigten: " .. tostring(PRINTS[1]))
check(printed("Værste par: Nick har pruttet 5 gange på"), "værste par")

-- -----------------------------------------------------------------------------
-- Demo og nulstilling
-- -----------------------------------------------------------------------------
local before = db.lugt.rows.Nick.Jeppe
Lugt.MakeDemo()
check(db.lugt.rows.Nick.Jeppe == before and not db.lugt.rows.Nick.demo, "demo overskriver ikke rigtige tal")
local demoRows = 0
for _, r in pairs(db.lugt.rows) do if r.demo then demoRows = demoRows + 1 end end
check(demoRows > 0, "demo-rækker oprettet")
SENT = {}
Lugt.SendRow()
for _, s in ipairs(sentWith("XF;")) do check(split(s)[2] == "Mathias", "kun din egen række sendes") end
Lugt.ClearDemo()
for _, r in pairs(db.lugt.rows) do check(not r.demo, "demo fjernet") end
check(db.lugt.rows.Nick.Jeppe == before, "rigtige tal står der stadig")
ns.ResetPranks()
check(next(db.lugt.rows) == nil, "nulstillet sammen med de andre drillerier")
PRINTS = {}
ns.PrankSlash("lugt", "")
check(printed("Lugtemeteret står på nul"), "tom oversigt")
return PASSES
'''
passes = lua.execute(TESTS, ns)
print("OK,", passes, "checks passed" + (" (forever)" if FOREVER else ""))
