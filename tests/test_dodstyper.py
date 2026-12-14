# Test af dødsfald efter type (Dodstyper.lua): raid, dungeon, PvP, open world og omgivelser,
# gæt for gamle dødsfald, Ankh/Soulstone (knappen, reserven, spøgelse, genoplivning fra en anden),
# XI-beskeden, nye felter i D-beskeden (synk), Skammens hat og visningen.
# Kør: pip install lupa && python3 tests/test_dodstyper.py WastedCoast [forever]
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
# Døds-API'et: selv-genoplivning, spøgelse, instans og klasse
lua.execute('''
INST = { false, "none" }
function IsInInstance() return INST[1], INST[2] end
SELFRES = nil
function HasSoulstone() return SELFRES end
USED = 0
function UseSoulstone() USED = USED + 1 end
GHOST = false
function UnitIsGhost() return GHOST end
CLASS = "WARRIOR"
function UnitClass(u) return CLASS:sub(1, 1) .. CLASS:sub(2):lower(), CLASS end
function GetSpellInfo(id) if id == 20608 then return "Reincarnation" end end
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
local function msg(s) Fire("CHAT_MSG_ADDON", "WCOAST", s, "GUILD", "Somechar") end
local function lastEv() return WastedCoastDB.events[#WastedCoastDB.events] end
-- Du dør: kom til live (som spøgelse eller ej) siden sidst, og tiden går
local function die()
    GHOST = false
    Fire("PLAYER_UNGHOST")
    NOW = NOW + 120
    CLOCK = CLOCK + 120
    local n = #WastedCoastDB.events
    Fire("PLAYER_DEAD")
    check(#WastedCoastDB.events == n + 1, "dødsfaldet er gemt")
    return lastEv()
end

local slash = SlashCmdList["WASTEDCOAST"]
Fire("ADDON_LOADED", "WastedCoast")
local db = WastedCoastDB
db.me = "Mathias"
Fire("PLAYER_LOGIN")
RunTimers()
CLOCK = CLOCK + 1000
hb("Nick", "Nickchar", "MAGE", 30, "Stormwind City")
hb("Jeppe", "Jepchar", "SHAMAN", 30, "Ironforge")
local D = ns.Dodstyper
check(D ~= nil and ns.HandleDodstypeMessage ~= nil, "Dodstyper.lua er indlæst")

-- -----------------------------------------------------------------------------
-- Typerne
-- -----------------------------------------------------------------------------
check(D.Category({ inst = "raid", zone = "X" }) == "raid", "raid")
check(D.Category({ inst = "party", zone = "X", killer = "Omgivelserne" }) == "dungeon", "fald i en dungeon er en dungeon-død")
check(D.Category({ inst = "raid", pvp = true }) == "pvp", "PvP vinder")
check(D.Category({ inst = "pvp", killer = "Defias" }) == "pvp", "battleground = PvP")
check(D.Category({ inst = "arena" }) == "pvp", "arena = PvP")
check(D.Category({ zone = "Westfall", killer = "Omgivelserne", ability = "Fald" }) == "env", "omgivelser ude i verden")
check(D.Category({ zone = "Westfall", killer = "Defias Trapper" }) == "world", "open world mob")
check(D.Category({ zone = "Westfall", killer = "Ukendt" }) == "world", "ukendt dræber ude i verden")
-- Gamle dødsfald uden inst: gæt ud fra zonen
check(D.Category({ zone = "Karazhan", killer = "Moroes" }) == "raid", "gammel raid-død gættes ud fra zonen")
check(D.Category({ zone = "Molten Core", killer = "Ragnaros" }) == "raid", "klassisk raid gættes")
check(D.Category({ zone = "The Deadmines", killer = "Edwin VanCleef" }) == "dungeon", "gammel dungeon-død gættes")
check(D.Category({ zone = "Westfall", inst = "bogus", killer = "Hogger" }) == "world", "ukendt inst ignoreres")
check(D.Category(nil) == "world", "nil crasher ikke")

-- -----------------------------------------------------------------------------
-- Egne dødsfald: inst gemmes og sendes som felt 14
-- -----------------------------------------------------------------------------
INST = { true, "raid" }
local ev = die()
check(ev.inst == "raid" and D.Category(ev) == "raid", "eget dødsfald i raid: " .. tostring(ev.inst))
local dm
for _, s in ipairs(sentWith("D;")) do if split(s)[2] == ev.id then dm = split(s) end end
check(dm and dm[14] == "raid" and dm[13] == "" and dm[15] == nil, "D-beskeden har instanstypen i felt 14: " .. tostring(dm and table.concat(dm, ";")))
check(ev.back == nil, "ingen Ankh/Soulstone uden selv-genoplivning")
-- Løb tilbage som spøgelse: intet mærke
GHOST = true
Fire("PLAYER_ALIVE")
check(ev.back == nil and #sentWith("XI;") == 0, "spøgelse: ingen Ankh/Soulstone")

INST = { false, "none" }
ev = die()
check(ev.inst == nil and D.Category(ev) == "world", "ude i verden: ingen inst")
for _, s in ipairs(sentWith("D;")) do if split(s)[2] == ev.id then dm = split(s) end end
check(dm and #dm <= 13, "D-besked uden nye felter, når de er tomme: " .. table.concat(dm, ";"))

-- -----------------------------------------------------------------------------
-- Skammens hat: Nick døde før mig, så jeg har den nu
-- -----------------------------------------------------------------------------
local nickT = NOW - 50
msg(table.concat({ "D", "Nickchar-" .. nickT, "Nickchar", "MAGE", "Hogger", "", 30, "Elwynn Forest", nickT, "Nick", 30 }, ";"))
check(ns.HatHolder() == "Mathias", "jeg døde sidst og har hatten")

-- Soulstone via knappen i døds-popuppen
SELFRES = "Use Soulstone"
INST = { true, "party" }
ev = die()
check(ns.HatHolder() == "Mathias", "lige efter døden har jeg hatten")
UseSoulstone()
check(USED == 1, "den rigtige UseSoulstone kaldes stadig")
check(ev.back == "ss", "Soulstone registreret: " .. tostring(ev.back))
local xi = sentWith("XI;")
check(#xi == 1 and split(xi[1])[2] == "Mathias" and split(xi[1])[3] == ev.id and split(xi[1])[4] == "ss", "XI sendes: " .. tostring(xi[1]))
check(printed("Soulstone"), "besked til mig selv")
-- Hatten: mit Soulstone-dødsfald flytter den ikke; mit forrige dødsfald (efter Nicks) gør stadig
check(ns.HatHolder() == "Mathias", "hatten bliver hos mig (mit forrige dødsfald)")
for _, s in ipairs(sentWith("D;")) do if split(s)[2] == ev.id then dm = split(s) end end
-- Ved synk har D-beskeden nu Ankh/Soulstone i felt 15
local ser = split(ns.core.SerializeDeath(ev))
check(ser[14] == "party" and ser[15] == "ss", "synk: felt 14 og 15: " .. ns.core.SerializeDeath(ev))
GHOST = false
Fire("PLAYER_ALIVE")
check(#sentWith("XI;") == 1, "PLAYER_ALIVE bagefter sender ikke igen")

-- Ankh via reserven: levende uden spøgelse, Reincarnation klar, ingen anden genoplivning
CLASS = "SHAMAN"
SELFRES = "Reincarnation"
INST = { false, "none" }
ev = die()
GHOST = false
Fire("PLAYER_ALIVE")
check(ev.back == "ankh", "Ankh registreret via reserven: " .. tostring(ev.back))
check(#sentWith("XI;") == 2, "XI for Ankh")

-- Genoplivet af en anden (priest/paladin): intet mærke, selvom Ankh var klar
ev = die()
Fire("RESURRECT_REQUEST", "Nickchar")
Fire("PLAYER_ALIVE")
check(ev.back == nil, "genoplivet af en ven tæller ikke som Ankh/Soulstone")

-- Ingen selv-genoplivning: genoplivet på stedet tæller ikke
SELFRES = nil
CLASS = "WARRIOR"
ev = die()
Fire("PLAYER_ALIVE")
check(ev.back == nil, "uden Ankh/Soulstone: intet mærke")
check(ns.HatHolder() == "Mathias", "almindeligt dødsfald: hatten")

-- -----------------------------------------------------------------------------
-- Venners dødsfald: D med nye felter og XI
-- -----------------------------------------------------------------------------
local t1 = NOW + 10
NOW = NOW + 100
msg(table.concat({ "D", "Jepchar-" .. t1, "Jepchar", "SHAMAN", "Moroes", "", 30, "Karazhan", t1, "Jeppe", 73, "", "", "raid" }, ";"))
local jev = lastEv()
check(jev.id == "Jepchar-" .. t1 and jev.inst == "raid" and jev.back == nil, "D med instanstype modtaget")
check(ns.HatHolder() == "Jeppe", "Jeppe døde sidst og har hatten")
PRINTS = {}
msg("XI;Jeppe;Jepchar-" .. t1 .. ";ankh")
check(jev.back == "ankh", "XI: Jeppe kom tilbage med Ankh")
check(printed("Ankh"), "XI giver en linje i chatten")
check(ns.HatHolder() == "Mathias", "Jeppes Ankh-død flytter ikke hatten, den går tilbage")
-- Ødelagte og forkerte XI-beskeder
msg("XI;Ukendt;Jepchar-" .. t1 .. ";ss")
msg("XI;Nick;Jepchar-" .. t1 .. ";ss")       -- Nick kan ikke markere Jeppes dødsfald
msg("XI;Jeppe;findes-ikke;ss")
msg("XI;Jeppe;Nickchar-" .. nickT .. ";ss")  -- ikke Jeppes dødsfald
msg("XI;Nick;Nickchar-" .. nickT .. ";bogus")
msg("XI;Nick")
msg("XI")
check(jev.back == "ankh", "ødelagt XI ændrer intet")
for _, e in ipairs(db.events) do if e.id == "Nickchar-" .. nickT then check(e.back == nil, "Nicks dødsfald urørt") end end

-- Synk: en ven, der fik dødsfaldet før Ankh-beskeden, får mærket med næste D
local t2 = NOW + 10
NOW = NOW + 100
msg(table.concat({ "D", "Nickchar-" .. t2, "Nickchar", "MAGE", "Zugzug", "", 30, "Warsong Gulch", t2, "Nick", 30, "", "1", "pvp" }, ";"))
local nev = lastEv()
check(D.Category(nev) == "pvp" and nev.back == nil, "Nick ganket i BG")
check(ns.HatHolder() == "Nick", "Nick har hatten")
msg(table.concat({ "D", "Nickchar-" .. t2, "Nickchar", "MAGE", "Zugzug", "", 30, "Warsong Gulch", t2, "Nick", 30, "", "1", "pvp", "ss" }, ";"))
check(nev.back == "ss", "synket D fylder Soulstone ind på et kendt dødsfald")
check(ns.HatHolder() == "Mathias", "og hatten går tilbage")
-- Ugyldige værdier i de nye felter
local t3 = NOW + 10
NOW = NOW + 100
msg(table.concat({ "D", "Nickchar-" .. t3, "Nickchar", "MAGE", "Hogger", "", 30, "Elwynn Forest", t3, "Nick", 30, "", "", "<script>", "evil" }, ";"))
check(lastEv().inst == nil and lastEv().back == nil, "ugyldige felter ignoreres")
-- Gammel besked (12 felter) virker stadig
local t4 = NOW + 10
NOW = NOW + 100
msg(table.concat({ "D", "Nickchar-" .. t4, "Nickchar", "MAGE", "Hogger", "", 30, "The Deadmines", t4, "Nick", 30 }, ";"))
check(lastEv().id == "Nickchar-" .. t4 and D.Category(lastEv()) == "dungeon", "gammel D-besked: dungeon gættet ud fra zonen")

-- -----------------------------------------------------------------------------
-- Tal og visning
-- -----------------------------------------------------------------------------
local c = D.Counts()
check(c.all == #db.events, "alle tælles: " .. c.all .. "/" .. #db.events)
check(c.raid == 2 and c.dungeon == 2 and c.pvp == 1 and c.back == 4, string.format("typer: raid %d dungeon %d pvp %d back %d", c.raid, c.dungeon, c.pvp, c.back))
local cj = D.Counts("Jeppe")
check(cj.all == 1 and cj.raid == 1 and cj.back == 1, "pr. ven")
local sum = D.Summary(c, 3)
check(sum and #sum == 2 and sum[1]:find("Raid") and sum[2]:find("Ankh/Soulstone"), "resumé på to linjer: " .. tostring(sum and table.concat(sum, " / ")))
check(D.Summary({ raid = 0, dungeon = 0, pvp = 0, world = 0, env = 0, back = 0, all = 0 }) == nil, "intet resumé uden dødsfald")
check(D.Tag({ inst = "raid", back = "ss" }):find("[Raid]", 1, true) and D.Tag({ inst = "raid", back = "ss" }):find("[Soulstone]", 1, true), "mærker")
check(D.Tag({ zone = "Westfall", killer = "Hogger" }) == "", "open world har intet mærke")
check(D.Tag({ pvp = true }, true) == "", "PvP-mærket springes over, hvor PvP allerede står")

slash("")
ns.ShowTab(16)
do
    check(ns.deathStatText.text_:find("Dødsfald efter type", 1, true), "Død-siden viser typerne")
    check(ns.deathRecentText.text_:find("[Raid]", 1, true) and ns.deathRecentText.text_:find("[Ankh]", 1, true),
        "seneste dødsfald har mærker: " .. ns.deathRecentText.text_)
end

-- Demo-dødsfald sendes aldrig som XI
local before = #sentWith("XI;")
SELFRES = "Use Soulstone"
ev = die()
ev.demo = true
UseSoulstone()
check(ev.back == "ss" and #sentWith("XI;") == before, "demo: intet XI")

return PASSES
'''

passes = lua.execute(TESTS, ns)
print("OK,", passes, "checks passed", "(forever)" if FOREVER else "")
