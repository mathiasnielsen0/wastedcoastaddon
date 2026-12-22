# Test af BiS-status på Gear-siden (Bis.lua): opslag i LoonBiS (LBIS), valg af spec, E-beskeden
# med de nye felter, gamle beskeder uden dem, ødelagte felter, udregning hos modtageren,
# visningen på Gear-siden (firkanter, tekst, sortering, tooltip) og demo.
# Kør: pip install lupa && python3 tests/test_bis.py WastedCoast
import sys, lupa.lua51 as L
from wowmock import MOCK, load_addon

ADDON = sys.argv[1]
lua = L.LuaRuntime(unpack_returned_tuples=True)
lua.execute(MOCK)
lua.execute('''
TT = {}
GameTooltip.AddLine = function(_, s) TT[#TT+1] = s end
GameTooltip.AddDoubleLine = function(_, a, b) TT[#TT+1] = a .. " | " .. tostring(b) end
EQUIPPED = {}
function GetInventoryItemLink(unit, slot)
    local id = EQUIPPED[slot]
    if id then return "|cffa335ee|Hitem:" .. id .. ":0:0:0:0:0:0:0|h[Item" .. id .. "]|h|r" end
end
C_Item.GetDetailedItemLevelInfo = function() return 60 end
C_Item.GetItemNameByID = function(id) return "Navn" .. id end
''')
ns = lua.table()
load_addon(lua, ADDON, ns)

TESTS = r'''
local ns = ...
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end PASSES = (PASSES or 0) + 1 end
local function hb(friend, char, class, level)
    Fire("CHAT_MSG_ADDON", "WCOAST", table.concat({ "H", friend, char, class, level, 100, "Westfall", 0, "", "1" }, ";"), "GUILD", char)
end
local function msg(m, char) Fire("CHAT_MSG_ADDON", "WCOAST", m, "GUILD", char or "Nickchar") end
local function pump() for _, tk in ipairs(TICKERS) do if tk.d == 0.3 then for i = 1, 600 do tk.f() end end end end
local function sentWith(prefix) pump() local out = {} for _, s in ipairs(SENT) do if s.msg:sub(1, #prefix) == prefix then out[#out+1] = s.msg end end return out end
local function split(s) local t = {} for p in (s .. ";"):gmatch("(.-);") do t[#t+1] = p end return t end
local function ttHas(s) for _, l in ipairs(TT) do if tostring(l):find(s, 1, true) then return true end end end

Fire("ADDON_LOADED", "WastedCoast")
local db = WastedCoastDB
db.me = "Mathias"
Fire("PLAYER_LOGIN")
RunTimers()
local B = ns.Bis
check(B ~= nil and B.Evaluate ~= nil, "Bis.lua er indlæst")
check(not B.Available(), "uden LoonBiS er der ingen data")

-- -----------------------------------------------------------------------------
-- Uden LoonBiS: gearet måles stadig, men uden BiS-koder
-- -----------------------------------------------------------------------------
EQUIPPED = { [1] = 12640, [5] = 1001, [10] = 15063, [16] = 2000 }
ns.ScheduleScan("gear", 0) RunTimers()
local me = db.friends.Mathias.chars[UnitName("player")]
check(me and me.gear and me.gear.il == 60, "gear måles uden LoonBiS")
check(not me.gear.bis, "ingen BiS-koder uden LoonBiS")
check(me.gear.ids == "12640,,,1001,,,,,15063,,,,,,2000,,", "item-id'er gemmes pr. slot (tomme slots er tomme)")
check(me.gear.mg == 0, "gems måles ikke længere")
local e = sentWith("E;Mathias;")
check(#e >= 1, "E-besked sendt")
local t = split(e[#e])
check(t[6] == "0" and t[8] == "" and t[10] == "12640,,,1001,,,,,15063,,,,,,2000,,", "E-beskeden har tomme BiS-felter og id'erne sidst")

-- -----------------------------------------------------------------------------
-- En falsk LoonBiS med to warrior-specs og en mage-spec
-- -----------------------------------------------------------------------------
LBIS = {
    L = setmetatable({ Warrior = "Warrior", Mage = "Mage", PreRaid = "PreRaid", Raid = "Raid" }, { __index = function(_, k) return k end }),
    ClassSpec = {
        FuryWarrior = { Class = "Warrior", Spec = "Fury", Id = "FuryWarrior" },
        ArmsWarrior = { Class = "Warrior", Spec = "Arms", Id = "ArmsWarrior" },
        FireMage = { Class = "Mage", Spec = "Fire", Id = "FireMage" },
    },
    NameToSpecId = { ["Warrior: Fury"] = "FuryWarrior", ["Warrior: Arms"] = "ArmsWarrior", ["Mage: Fire"] = "FireMage" },
    ItemsBySpecAndId = {
        FuryWarrior = {
            [12640] = { Id = 12640, GearSet = "PreRaid", Rank = "BIS" },
            [1001] = { Id = 1001, GearSet = "Raid", Rank = "BIS" },
            ["PreRaid:1001"] = { Id = 1001, GearSet = "PreRaid", Rank = "Alt" },
            [15063] = { Id = 15063, GearSet = "PreRaid", Rank = "Alt" },
        },
        ArmsWarrior = {
            [12640] = { Id = 12640, GearSet = "Raid", Rank = "BIS" },
            [1001] = { Id = 1001, GearSet = "Raid", Rank = "BIS" },
            [15063] = { Id = 15063, GearSet = "Raid", Rank = "Alt" },
            [2000] = { Id = 2000, GearSet = "Raid", Rank = "Alt" },
        },
        FireMage = { [3000] = { Id = 3000, GearSet = "Raid", Rank = "BIS" } },
    },
}
B.ClearCache()
check(B.Available(), "LoonBiS fundet")

-- Valgt spec i LoonBiS bruges
LBISSettings = { SelectedSpec = "Warrior: Fury" }
EQUIPPED[2] = 2
pump() SENT = {}
ns.ScheduleScan("gear", 0) RunTimers()
check(me.gear.bis == "20-4----1-----0--", "BiS-koder med den valgte spec (" .. tostring(me.gear.bis) .. ")")
check(me.gear.spec == "Fury", "specnavnet gemmes")
e = sentWith("E;Mathias;")
check(#e >= 1, "ændret BiS sendes igen")
t = split(e[#e])
check(t[8] == "20-4----1-----0--" and t[9] == "Fury" and t[10]:find("^12640,2,,1001"), "E-beskeden har koder, spec og id'er")
check(#e[#e] <= 255, "beskeden er under 255 tegn")

-- Uden valgt spec (eller en anden klasses spec) tages den spec, der passer bedst
LBISSettings = { SelectedSpec = "Mage: Fire" }
ns.ScheduleScan("gear", 0) RunTimers()
check(me.gear.bis == "40-4----3-----3--" and me.gear.spec == "Arms", "bedste spec af egen klasse vælges (" .. tostring(me.gear.bis) .. ")")
LBISSettings = nil
ns.ScheduleScan("gear", 0) RunTimers()
check(me.gear.spec == "Arms", "uden indstillinger bruges bedste spec")
pump() SENT = {}
ns.ScheduleScan("gear", 0) RunTimers()
check(#sentWith("E;Mathias;") == 0, "uændret gear sendes ikke igen")

-- Status, optælling og point
local n, filled, score = B.Count("40-4----3-----3--")
check(n["4"] == 2 and n["3"] == 2 and n["0"] == 1 and filled == 5 and score == 14, "optælling af koder")
check(B.ValidCodes("40-4----3-----3--") and not B.ValidCodes("40-4") and not B.ValidCodes("40-4----3-----3-x")
      and not B.ValidCodes("90-4----3-----3--"), "kun gyldige koder accepteres")

-- -----------------------------------------------------------------------------
-- Modtagelse fra venner
-- -----------------------------------------------------------------------------
hb("Nick", "Nickchar", "WARRIOR", 60)
hb("Jeppe", "Jepchar", "MAGE", 34)
hb("Frode", "Frodex", "WARRIOR", 60)
hb("Andreas", "Andchar", "WARRIOR", 60)
msg("E;Nick;Nickchar;600;1,3;0;" .. NOW .. ";24-4----1-----0--;Fury;12640,2,,1001", "Nickchar")
local ng = db.friends.Nick.chars.Nickchar.gear
check(ng and ng.bis == "24-4----1-----0--" and ng.spec == "Fury" and ng.ids == "12640,2,,1001", "vennens BiS-felter gemmes")
local codes, spec, src = B.Status(ng, "WARRIOR")
check(codes == "24-4----1-----0--" and spec == "Fury" and src == "ven", "vennens egen udregning bruges")

-- Gammel version uden de nye felter
msg("E;Jeppe;Jepchar;300;;0;" .. NOW, "Jepchar")
local jg = db.friends.Jeppe.chars.Jepchar.gear
check(jg and jg.il == 30 and not jg.bis and not jg.ids, "gammel E-besked virker stadig")
check(B.Status(jg, "MAGE") == nil, "ingen BiS-status uden koder og id'er")

-- Vennen har ikke LoonBiS, men sender id'er: du regner selv
msg("E;Frode;Frodex;600;;0;" .. NOW .. ";;;12640,,,1001", "Frodex")
local fg = db.friends.Frode.chars.Frodex.gear
codes, spec, src = B.Status(fg, "WARRIOR")
check(codes == "4--4-------------" and spec == "Arms" and src == "lokal", "status regnes ud hos dig (" .. tostring(codes) .. ")")

-- Ødelagte felter gemmes ikke
msg("E;Andreas;Andchar;600;;0;" .. NOW .. ";hej;" .. string.rep("x", 60) .. ";12,abc", "Andchar")
local ag = db.friends.Andreas.chars.Andchar.gear
check(ag and ag.il == 60 and not ag.bis and not ag.spec and not ag.ids, "ugyldige BiS-felter ignoreres")
msg("E;Ukendt;Ukchar;600;;0;" .. NOW .. ";24-4----1-----0--;Fury;1", "Ukchar")
check(not db.friends.Ukendt, "ukendte venner ignoreres")

-- -----------------------------------------------------------------------------
-- Gear-siden
-- -----------------------------------------------------------------------------
ns.frame:Show()
ns.ShowTab(11)
local function rowFor(char)
    for _, row in ipairs(ns.gearRows) do if row.data and row.data.char == char and row:IsShown() then return row end end
end
local function shownSquares(row) local k = 0 for _, sq in ipairs(row.sq) do if sq:IsShown() then k = k + 1 end end return k end
local nr = rowFor("Nickchar")
check(nr, "Nick står på Gear-siden")
check(shownSquares(nr) == 5, "én firkant pr. udfyldt slot")
check(nr.bis:GetText():find("4") and nr.bis:GetText():find("/5"), "tekst: på listen / udfyldte slots (" .. tostring(nr.bis:GetText()) .. ")")
local jr = rowFor("Jepchar")
check(jr and shownSquares(jr) == 0 and jr.bisNone:GetText():find("ingen LoonBiS"), "ingen data: tekst i stedet for firkanter")
-- En leveler uden noget på listen
msg("E;Jeppe;Jepchar;300;;0;" .. (NOW + 1) .. ";000-0------------;Fire;1,2,3", "Jepchar")
ns.RefreshUI()
jr = rowFor("Jepchar")
check(jr and shownSquares(jr) == 0 and jr.bisNone:GetText():find("leveler"), "leveler vises som tekst")

-- Tooltip
TT = {}
nr.scripts.OnEnter(nr)
check(ttHas("BiS-status fra LoonBiS (Fury)"), "tooltip viser spec")
check(ttHas("Raid BiS") and ttHas("Pre-raid BiS") and ttHas("Navn1001"), "tooltip viser slot for slot med navne")
check(not ttHas("gem") and not ttHas("socket"), "intet om gems")
TT = {}
local fr = rowFor("Frodex")
fr.scripts.OnEnter(fr)
check(ttHas("din LoonBiS"), "tooltip siger, når du har regnet det ud")
check(ns.gearLegend:GetText():find("Raid BiS") and ns.gearLegend:GetText():find("Ikke på listen"), "forklaring af farverne")

-- Sortering
local function order() local o = {} for _, row in ipairs(ns.gearRows) do if row:IsShown() and row.data then o[#o+1] = row.data.char end end return table.concat(o, ",") end
ns.gearSortBtn.scripts.OnClick(ns.gearSortBtn)
check(ns.gearSort == "bis" and ns.gearSortBtn.text:GetText():find("BiS"), "sortér efter BiS")
check(order():find("^%a+,Nickchar,Frodex,") and order():find("Andchar$"), "flest BiS-point øverst, ingen data nederst (" .. order() .. ")")
check(ns.gearInfo:GetText():find("sorteret efter BiS"), "infolinjen siger sorteringen")
ns.gearSortBtn.scripts.OnClick(ns.gearSortBtn)
check(ns.gearSort == nil, "tilbage til item level")

-- Uden LoonBiS hos dig: forklaring i bunden
LBIS = nil
B.ClearCache()
ns.RefreshUI()
check(ns.gearLegend:GetText():find("Installér Loon Best In Slot"), "siger, at du ikke har LoonBiS")
check(B.Status(fg, "WARRIOR") == nil and B.Status(ng, "WARRIOR") == "24-4----1-----0--", "vennens egne tal virker uden LoonBiS")

-- Demo
SlashCmdList["WASTEDCOAST"]("demo")
RunTimers()
local demoOk = false
for _, fr2 in pairs(db.friends) do
    for _, c in pairs(fr2.chars or {}) do if c.demo and c.gear and B.ValidCodes(c.gear.bis) then demoOk = true end end
end
check(demoOk, "demo-karakterer har BiS-koder")
SlashCmdList["WASTEDCOAST"]("demo slut")

return PASSES
'''

passes = lua.execute(TESTS, ns)
print("OK,", passes, "checks passed")
