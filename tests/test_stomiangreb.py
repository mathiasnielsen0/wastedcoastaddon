# Test af stomi-angrebene (StomiAngreb.lua): menuen, en lagt fælde (XA), fake loot-roll med
# stomiposen bagefter, delt quest, summon, at intet rigtigt sker i spillet, og at alt kan slås fra.
# Kør: pip install lupa && python3 tests/test_stomiangreb.py WastedCoast [forever]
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
GetNumQuestLogEntries, GetQuestLogTitle = nil, nil
IS_FOREVER = true
''')
lua.execute('''
TT = {}
GameTooltip.AddLine = function(_, s) TT[#TT+1] = s end
GameTooltip.AddDoubleLine = function(_, a, b) TT[#TT+1] = a .. " | " .. tostring(b) end
GAME_ACTIONS = {}
for _, fn in ipairs({ "RollOnLoot", "ConfirmLootRoll", "AcceptQuest", "DeclineQuest", "ConfirmAcceptQuest",
                      "ConfirmSummon", "CancelSummon", "AcceptGroup", "InviteUnit", "StaticPopup_Show" }) do
    _G[fn] = function() GAME_ACTIONS[#GAME_ACTIONS+1] = fn end
end
IN_COMBAT = false
function UnitAffectingCombat() return IN_COMBAT end
DEAD = false
function UnitIsDeadOrGhost() return DEAD end
GROUPED = true
function IsInGroup() return GROUPED end
ZONE = "Westfall"
function GetZoneText() return ZONE end
PARTY = { party1 = { "Nickchar", "MAGE" }, party2 = { "Jepchar", "WARLOCK" } }
function UnitName(u) if u == "player" then return PLAYER end if PARTY[u] then return PARTY[u][1] end end
function UnitClass(u) if PARTY[u] then return "X", PARTY[u][2] end return "Warrior", "WARRIOR" end
QUESTS = { "The Defias Brotherhood", "Red Leather Bandanas" }
if not IS_FOREVER then
    function GetNumQuestLogEntries() return #QUESTS end
    function GetQuestLogTitle(i) return QUESTS[i], 10, nil, false end
end
C_QuestLog = C_QuestLog or {}
C_QuestLog.GetNumQuestLogEntries = function() return #QUESTS end
C_QuestLog.GetInfo = function(i) return { title = QUESTS[i], isHeader = false } end
function GetLootRollItemLink(id) return "|cff0070dd|Hitem:7719::::::::|h[Raging Berserker's Helm]|h|r" end
-- Items med level (navn, kvalitet, item-level, krævet level, slot)
ITEMINFO = {
  [28830] = { "Dragonspine Trophy", 4, 88, 38, "INVTYPE_TRINKET" },
  [9999] = { "Gyrofreeze Ice Reflector", 3, 45, 39, "INVTYPE_SHIELD" },
  [8888] = { "Thrash Blade", 3, 53, 48, "INVTYPE_WEAPON" },
  [7777] = { "Linen Cloth", 1, 5, 0, "" },
}
do
    local base = GetItemInfo or C_Item.GetItemInfo
    local function info(x)
        local id = tonumber(tostring(x):match("(%d+)"))
        local i = ITEMINFO[id]
        if i then return i[1], nil, i[2], i[3], i[4], nil, nil, nil, i[5] end
        return base(x)
    end
    if GetItemInfo then GetItemInfo = info end
    if C_Item and C_Item.GetItemInfo then C_Item.GetItemInfo = info end
end
function UnitLevel() return 40 end
CVARS = { autoLootDefault = "1" }
function GetCVar(n) return CVARS[n] end
function SetCVar(n, v) CVARS[n] = tostring(v) end
FISHING = false
function IsFishingLoot() return FISHING end
LOOT_N = 2
function GetNumLootItems() return LOOT_N end
LootFrame = CreateFrame("Frame", "LootFrame")
for i = 1, 4 do CreateFrame("Button", "LootButton" .. i) end
InboxFrame = CreateFrame("Frame", "InboxFrame")
for i = 1, 7 do
    local mi = CreateFrame("Frame", "MailItem" .. i)
    local top = 400 - (i - 1) * 45
    mi.GetTop = function() return top end
    mi.GetWidth = function() return 305 end
    mi.GetHeight = function() return 45 end
end
MI1_PTS = { { "TOPLEFT", InboxFrame, "TOPLEFT", 28, -75 } }
MailItem1.GetNumPoints = function() return #MI1_PTS end
MailItem1.GetPoint = function(_, i) local p = MI1_PTS[i] return p[1], p[2], p[3], p[4], p[5] end
MailItem1.ClearAllPoints = function() MI1_PTS = {} end
MailItem1.SetPoint = function(_, p, rel, rp, x, y) MI1_PTS[#MI1_PTS+1] = { p, rel, rp, x, y } end
CHAT = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, s) CHAT[#CHAT+1] = s end }
NEED, GREED, PASS, ACCEPT, DECLINE, CANCEL = "Need", "Greed", "Pass", "Accept", "Decline", "Cancel"
LOOT_ROLL_GREED_SELF = "You have selected Greed for: %s"
QUEST_ACCEPT = "%s is starting %s\\nWould you like to as well?"
CONFIRM_SUMMON = "%s wants to summon you to %s.  This spell will be cancelled in %d sec."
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
local function online()
    hb("Nick", "Nickchar", "MAGE", 34, "Duskwood")
    hb("Jeppe", "Jepchar", "WARLOCK", 30, "Stranglethorn Vale")
    hb("Frode", "Frochar", "PRIEST", 30, "Westfall")
end
local function sentHas(pat) for _, m in ipairs(sentWith("XT;")) do if m:find(pat) then return true end end end
local function printed(s) for _, p in ipairs(PRINTS) do if p:find(s, 1, true) then return true end end end
local function chatHas(s) for _, p in ipairs(CHAT) do if p:find(s, 1, true) then return true end end end
local function summonTicker() for _, tk in ipairs(TICKERS) do if tk.d == 20 then return tk.f end end end

Fire("ADDON_LOADED", "WastedCoast")
local db = WastedCoastDB
db.me = "Mathias"
Fire("PLAYER_LOGIN")
RunTimers()
CLOCK = CLOCK + 1000
local Stomi = ns.Stomi
check(Stomi.Arm and Stomi.OnArm and Stomi.ShowMenu, "StomiAngreb.lua er indlæst")
ns.toastsSeen = {}
local realToast = ns.Toast
ns.Toast = function(o) ns.toastsSeen[#ns.toastsSeen+1] = o return realToast(o) end
online()

-- -----------------------------------------------------------------------------
-- Giveren: menu og XA
-- -----------------------------------------------------------------------------
ITEMS[13446] = { equip = false, count = 5 }
Stomi.ShowMenu("Nick")
local m = Stomi.menu
check(m.shown and #m.btns == 6, "menuen har seks angreb")
check(m.btns[2].kind == "loot" and m.btns[3].kind == "quest" and m.btns[4].kind == "summon" and m.btns[5].kind == "mob" and m.btns[6].kind == "mail", "loot, quest, summon, mob og mail")
SENT = {}
m.btns[2].scripts.OnClick(m.btns[2])
check(not m.shown, "menuen lukker efter valget")
check(#sentWith("XS;") == 0, "ingen klassisk popup")
local xa = sentWith("XA;")
check(#xa == 1 and #xa[1] <= 255, "én XA-besked: " .. tostring(xa[1]))
local t = split(xa[1])
check(t[2] == "Mathias" and t[3] == "Nick" and t[5] == "loot" and t[9] == "13446", "fra, til, angreb og item: " .. xa[1])
check(printed("lagt hos Nick"), "giveren får besked")
check(Stomi.Pending("Nick") and Stomi.Pending("Nick").kind == "loot", "giveren kan se den lagte fælde")
check(ns.StomiTrap("Jeppe", "quest") == false and printed("Rolig nu"), "samme cooldown som den klassiske")
NOW = NOW + Stomi.COOLDOWN + 1
online()
SENT = {}
check(ns.StomiTrap("Jeppe", "quest") == true, "quest-fælde")
t = split(sentWith("XA;")[1])
check(t[5] == "quest" and t[12]:find("The Defias Brotherhood", 1, true) or t[12]:find("Red Leather", 1, true), "questnavne fra min log: " .. tostring(t[12]))
NOW = NOW + Stomi.COOLDOWN + 1
online()
QUESTS = {}
check(ns.StomiTrap("Frode", "quest") == false and printed("ingen quests"), "ingen quests = ingen quest-fælde")
QUESTS = { "The Defias Brotherhood", "Red Leather Bandanas" }
SENT = {}
SlashCmdList["WASTEDCOAST"]("stomi frode summon")
t = split(sentWith("XA;")[1] or "")
check(t[3] == "Frode" and t[5] == "summon", "/wc4ever stomi frode summon")
-- Svaret fra vennen fjerner den lagte fælde
Fire("CHAT_MSG_ADDON", "WCOAST", "XT;Frode;Mathias;" .. t[4] .. ";x;" .. NOW .. ";summon", "GUILD", "Frochar")
check(Stomi.Pending("Frode") == nil, "svaret rydder min lagte fælde")

-- -----------------------------------------------------------------------------
-- Offeret: loot-rollet
-- -----------------------------------------------------------------------------
local function arm(from, char, nonce, kind, zone, extra)
    Fire("CHAT_MSG_ADDON", "WCOAST", table.concat({ "XA", from, "Mathias", nonce, kind, char, "MAGE", zone or "Duskwood",
        "28830", "4", "Dragonspine Trophy", extra or "" }, ";"), "GUILD", char)
end
local function Roll() RunTimers() return Stomi.roll end
arm("Nick", "Nickchar", "100", "loot")
check(db.stomi.armed.Nick and db.stomi.armed.Nick.kind == "loot", "fælden ligger og venter")
check(Stomi.roll == nil or not Stomi.roll.shown, "intet vises med det samme")
-- For tidligt: under 2 minutter efter
Fire("START_LOOT_ROLL", 1)
check(Roll() == nil or not Stomi.roll.shown, "springer ikke lige efter, den er lagt")
NOW = NOW + 200
-- Ikke i gruppe
GROUPED = false
Fire("START_LOOT_ROLL", 1)
check(Roll() == nil or not Stomi.roll.shown, "kun i gruppe")
GROUPED = true
-- I kamp
IN_COMBAT = true
Fire("START_LOOT_ROLL", 1)
check(Roll() == nil or not Stomi.roll.shown, "ikke i kamp")
IN_COMBAT = false
-- Gråt loot i chatten tæller ikke
Fire("CHAT_MSG_LOOT", "Nickchar receives loot: |cff9d9d9d|Hitem:2934::::::::|h[Ruined Leather Scraps]|h|r.")
check(Roll() == nil or not Stomi.roll.shown, "gråt loot udløser ikke")
Fire("CHAT_MSG_LOOT", "Nickchar receives loot: |cff1eff00|Hitem:15210::::::::|h[Raider Shortsword]|h|r.")
local r = Roll()
check(r and r.shown, "loot-rollet dukker op, når en i gruppen looter grønt")
check(r.name.text_:find("Dragonspine Trophy", 1, true) and r.link:find("|Hitem:28830", 1, true), "giverens item: " .. tostring(r.name.text_))
check(db.stomi.armed.Nick == nil, "fælden er brugt")
TT = {}
r.icon.scripts.OnEnter(r.icon)
r.need.scripts.OnMouseDown(r.need)
check(r.name.text_:find("Stomipose", 1, true) and not r.revealed, "musen ned på Need: itemmet er allerede en stomipose")
check(Stomi.Has("Mathias") == nil, "men først slip giver stomi")
r.need.scripts.OnClick(r.need)
check(r.shown and r.revealed, "rammen bliver stående efter Need")
check(r.name.text_:find("Stomipose", 1, true) and r.icon.tex ~= nil, "itemmet er blevet til en stomipose")
check(r.won.text_:find("Stomipose", 1, true), "der står, at man vandt stomiposen: " .. tostring(r.won.text_))
check(chatHas("You have selected Need for: ") and chatHas("Dragonspine") and chatHas("You won: ") and chatHas("receive loot:"),
      "chatten viser det samme som et rigtigt roll")
check(Stomi.Has("Mathias") and Stomi.Has("Mathias").from == "Nick" and Stomi.Has("Mathias").bait == "loot", "stomi fra Nick via loot")
local xt = sentWith("XT;")
check(xt[#xt]:find("^XT;Mathias;Nick;100;y;") and xt[#xt]:find(";loot$"), "svaret sendes med angrebet: " .. xt[#xt])
local last = ns.toastsSeen[#ns.toastsSeen]
check(last.head == "STOMI!", "toast")
TT = {}
r.icon.scripts.OnEnter(r.icon)
local tipped = false
for _, l in ipairs(TT) do if tostring(l):find("Stomipose", 1, true) then tipped = true end end
check(tipped, "tooltip på stomiposen bagefter")
r.scripts.OnUpdate(r, 5)
check(r.shown, "står der stadig efter 5 sek.")
r.scripts.OnUpdate(r, Stomi.REVEAL)
check(not r.shown, "forsvinder efter et stykke tid")
check(#GAME_ACTIONS == 0, "intet rigtigt roll: " .. table.concat(GAME_ACTIONS, ","))

-- En ven ser det
Fire("CHAT_MSG_ADDON", "WCOAST", "XT;Frode;Jeppe;555;y;" .. NOW .. ";loot", "GUILD", "Jepchar")
last = ns.toastsSeen[#ns.toastsSeen]
check(last.text:find("needede en stomipose", 1, true), "vennerne får at vide, at det var et loot-roll: " .. last.text)

-- Det troværdige item: passer til mit level (40)
local function pick(e, link, fromRoll) local p = Stomi.PickRollItem(e, link, fromRoll, 40) return p and p.id end
local giver = { itemId = 28830, itemName = "Dragonspine Trophy", quality = 4 }
local green = "|cff1eff00|Hitem:15210::::::::|h[Raider Shortsword]|h|r"
check(pick(giver, green) == 28830, "giverens item passer til mit level")
check(pick(giver, "|cff0070dd|Hitem:7719::::::::|h[Raging Berserker's Helm]|h|r", true) == 7719, "et rigtigt roll vinder altid")
ITEMINFO[28830][4] = 70
check(pick(giver, green) == 15210, "for højt level: ellers det, der lige blev looted")
db.loot[#db.loot + 1] = { item = "item:8888::::", name = "Thrash Blade", quality = 3 }
db.loot[#db.loot + 1] = { item = "item:7777::::", name = "Linen Cloth", quality = 1 }
check(pick(giver, green) == 15210, "loot-historikken: for højt level og gråt/hvidt tæller ikke")
db.loot[#db.loot + 1] = { item = "item:9999::::", name = "Gyrofreeze Ice Reflector", quality = 3 }
check(pick(giver, green) == 9999, "et item fra loot-historikken, der passer til mit level")
ITEMINFO[28830][4] = 30
check(pick(giver, green) == 9999, "for lavt level tæller heller ikke")
check(pick({}, nil) == 9999, "også uden giverens item og link")
ITEMINFO[28830][4] = 38

-- Pass = slap. Uden giverens item bruges det, der blev rullet om
NOW = NOW + 25 * 3600
online()
Fire("CHAT_MSG_ADDON", "WCOAST", "XA;Jeppe;Mathias;200;loot;Jepchar;WARLOCK;Westfall;;;;", "GUILD", "Jepchar")
NOW = NOW + 200
Fire("START_LOOT_ROLL", 1)
r = Roll()
check(r.shown and r.name.text_:find("Raging Berserker", 1, true), "itemmet fra det rigtige roll: " .. tostring(r.name.text_))
r.pass.scripts.OnClick(r.pass)
check(not r.shown and Stomi.Has("Mathias") == nil, "Pass = ingen stomi")
check(sentHas(";200;d;"), "resultat d")
-- Timeout
Fire("CHAT_MSG_ADDON", "WCOAST", "XA;Frode;Mathias;300;loot;Frochar;PRIEST;Westfall;;;;", "GUILD", "Frochar")
NOW = NOW + 200
Fire("START_LOOT_ROLL", 2)
r = Roll()
r.scripts.OnUpdate(r, Stomi.ROLL_TIME + 1)
check(not r.shown and sentHas(";300;x;"), "nedtællingen løber ud = x")

-- -----------------------------------------------------------------------------
-- Delt quest
-- -----------------------------------------------------------------------------
NOW = NOW + Stomi.COOLDOWN
online()
arm("Nick", "Nickchar", "400", "quest", "Duskwood", "The Defias Brotherhood~Sweet Amber")
NOW = NOW + 200
Fire("QUEST_ACCEPTED", 5)
RunTimers()
local d = Stomi.dialog
check(d and d.shown, "quest-dialogen dukker op")
check((d.text.text_:find("Nickchar", 1, true) or d.text.text_:find("Jepchar", 1, true)) and d.text.text_:find("Sweet Amber", 1, true),
      "en fra gruppen står som afsender, og questen er en, jeg ikke selv har: " .. tostring(d.text.text_))
check(d.yes.text_ == "Accept" and d.no.text_ == "Decline", "spillets egne knapper")
d.yes.scripts.OnMouseDown(d.yes)
check(d.text.text_ == "HAR DU STOMI?", "musen ned skifter til spørgsmålet")
d.yes.scripts.OnClick(d.yes)
check(d.shown and d.revealed and not d.yes.shown, "afsløringen står lidt")
check(Stomi.Has("Mathias") and Stomi.Has("Mathias").bait == "quest", "stomi via quest")
d.scripts.OnUpdate(d, 5)
check(not d.shown, "dialogen lukker bagefter")
-- Giveren er ikke i min gruppe: navnet lånes alligevel fra en i gruppen
NOW = NOW + 25 * 3600
online()
for i = 1, 6 do
    arm("Frode", "Frochar", "41" .. i, "quest", "Westfall", "Sweet Amber")
    NOW = NOW + 200
    Fire("QUEST_TURNED_IN", 5)
    RunTimers()
    check(d.shown and not d.text.text_:find("Frochar", 1, true)
          and (d.text.text_:find("Nickchar", 1, true) or d.text.text_:find("Jepchar", 1, true)), "navnet er fra partyet: " .. tostring(d.text.text_))
    d.no.scripts.OnClick(d.no)
    NOW = NOW + Stomi.COOLDOWN
end
-- Uden nogen i gruppen springer quest-fælden ikke
local saved = PARTY
PARTY = {}
arm("Frode", "Frochar", "420", "quest", "Westfall", "Sweet Amber")
NOW = NOW + 200
Fire("QUEST_ACCEPTED", 5)
RunTimers()
check(not d.shown and db.stomi.armed.Frode ~= nil, "ingen at låne navnet fra = venter")
PARTY = saved
db.stomi.armed.Frode = nil

-- -----------------------------------------------------------------------------
-- Summon
-- -----------------------------------------------------------------------------
NOW = NOW + 25 * 3600
online()
arm("Jeppe", "Jepchar", "500", "summon", "Westfall")
NOW = NOW + 200
-- Giverens zone fra livstegnet (Stranglethorn Vale) vinder over den i fælden
local tick = summonTicker()
check(tick ~= nil, "summon tjekkes jævnligt")
Stomi.CheckSummon(0)
d = Stomi.dialog
check(d.shown and d.text.text_:find("Jepchar", 1, true) and d.text.text_:find("Stranglethorn Vale", 1, true)
      and d.text.text_:find("120", 1, true), "summon med nedtælling: " .. tostring(d.text.text_))
check(d.no.text_ == "Cancel", "Accept og Cancel")
d.scripts.OnUpdate(d, 1.5)
check(d.text.text_:find("119", 1, true), "nedtællingen går")
d.no.scripts.OnClick(d.no)
check(not d.shown and Stomi.Has("Mathias") == nil, "Cancel = ingen stomi")
check(sentHas(";500;d;.*;fsummon$"), "resultat d, og summon-angrebet hedder fsummon i svaret")
-- Samme zone: ingen summon
NOW = NOW + Stomi.COOLDOWN
hb("Frode", "Frochar", "PRIEST", 30, "Westfall")
arm("Frode", "Frochar", "600", "summon", "Westfall")
NOW = NOW + 200
Stomi.CheckSummon(0)
check(not d.shown, "ingen summon til den zone, man allerede er i")
ZONE = "Elwynn Forest"
Stomi.CheckSummon(0.9)
check(not d.shown, "tilfældigheden afgør, hvornår den kommer")
Stomi.CheckSummon(0)
check(d.shown, "summon i en anden zone")
d:Hide() d.scripts.OnHide(d)
check(sentHas(";600;x;"), "escape = x")
ZONE = "Westfall"

-- -----------------------------------------------------------------------------
-- Mob-loot: stomipose i loot-vinduet, auto-loot slås fra imens
-- -----------------------------------------------------------------------------
NOW = NOW + Stomi.COOLDOWN
online()
GROUPED = false
arm("Nick", "Nickchar", "800", "mob")
Stomi.SyncAutoLoot()
check(CVARS.autoLootDefault == "1", "auto-loot rører vi ikke, før fælden er klar")
Fire("LOOT_OPENED")
RunTimers()
check(Stomi.slot == nil or not Stomi.slot.shown, "springer ikke lige efter, den er lagt")
NOW = NOW + 200
summonTicker()()
check(CVARS.autoLootDefault == "0" and db.stomi.autoLootOld == "1", "auto-loot slås fra, mens fælden venter")
FISHING = true
Fire("LOOT_OPENED")
RunTimers()
check(Stomi.slot == nil or not Stomi.slot.shown, "ikke ved fiskeri")
FISHING = false
Fire("LOOT_OPENED")
RunTimers()
local sl = Stomi.slot
check(sl and sl.shown and not sl.alone, "stomiposen ligger i loot-vinduet (også solo)")
check(sl.name.text_:find("Stomipose", 1, true), "den hedder Stomipose")
check(CVARS.autoLootDefault == "1" and db.stomi.autoLootOld == nil, "auto-loot slås til igen")
check(db.stomi.armed.Nick == nil, "fælden er brugt")
sl.scripts.OnEnter(sl)
CHAT = {}  -- tøm
sl.scripts.OnClick(sl)
check(not sl.shown and chatHas("receive loot:") and chatHas("Stomipose"), "man looter stomiposen")
check(Stomi.Has("Mathias") and Stomi.Has("Mathias").bait == "mob", "stomi via mob-loot")
check(sentHas(";800;y;.*;mob$"), "svaret sendes")
-- Lukker man vinduet uden at tage den, slap man
NOW = NOW + 25 * 3600
online()
arm("Jeppe", "Jepchar", "801", "mob")
NOW = NOW + 200
Fire("LOOT_OPENED")
RunTimers()
check(sl.shown, "stomiposen igen")
Fire("LOOT_CLOSED")
sl.scripts.OnHide(sl)
check(not sl.shown and Stomi.Has("Mathias") == nil and sentHas(";801;d;"), "lukket loot-vindue = slap")
-- Spillets nye loot-vindue (rækker i en ScrollBox): posen bliver en række nederst inde i vinduet
local function row(top)
    local r = CreateFrame("Button")
    r.GetTop = function() return top end
    r.GetBottom = function() return top - 46 end
    r.GetWidth = function() return 230 end
    r.GetHeight = function() return 46 end
    r.GetFrameLevel = function() return 5 end
    return r
end
local rows = { row(500), row(450) }
BOX_PTS = { { "TOPLEFT", LootFrame, "TOPLEFT", 10, -30 }, { "BOTTOMRIGHT", LootFrame, "BOTTOMRIGHT", -10, 10 } }
LootFrame.ScrollBox = { ForEachFrame = function(_, fn) for _, r in ipairs(rows) do fn(r) end end,
    GetNumPoints = function() return #BOX_PTS end,
    GetPoint = function(_, i) local p = BOX_PTS[i] return p[1], p[2], p[3], p[4], p[5] end,
    ClearAllPoints = function() BOX_PTS = {} end,
    SetPoint = function(_, p, rel, rp, x, y) BOX_PTS[#BOX_PTS+1] = { p, rel, rp, x, y } end }
LootFrame.GetTop = function() return 530 end
LootFrame.GetLeft = function() return 100 end
rows[1].GetLeft = function() return 110 end
rows[2].GetLeft = function() return 110 end
LF_H = 150
LootFrame.GetHeight = function() return LF_H end
LootFrame.SetHeight = function(_, h) LF_H = h end
SLOT_PT = nil
if Stomi.slot then rawset(Stomi.slot, "SetPoint", function(_, p, rel, rp, x, y) SLOT_PT = { p, rel, rp, x, y } end) end
NOW = NOW + Stomi.COOLDOWN
arm("Frode", "Frochar", "803", "mob")
NOW = NOW + 200
Fire("LOOT_OPENED")
RunTimers()
check(sl.shown and sl.mode == "row", "posen er en række i det nye loot-vindue")
check(LF_H == 150 + 46 + 4, "vinduet er blevet en række højere: " .. LF_H)
check(SLOT_PT and SLOT_PT[2] == LootFrame and SLOT_PT[4] == 10 and SLOT_PT[5] == -30, "posen ligger øverst, hvor den første række stod")
check(BOX_PTS[1][1] == "TOPLEFT" and BOX_PTS[1][5] == -30 - 50 and BOX_PTS[2][5] == 10, "de rigtige rækker rykker en række ned")
sl.scripts.OnClick(sl)
sl.scripts.OnHide(sl)
check(LF_H == 150 and BOX_PTS[1][5] == -30, "og samme højde og plads igen bagefter")
check(Stomi.Has("Mathias") and Stomi.Has("Mathias").from == "Frode", "stomi fra Frode")
check(sentHas(";803;y;"), "svaret sendes")
LootFrame.ScrollBox = nil
NOW = NOW + 25 * 3600
online()

-- Var auto-loot slået fra i forvejen, rører vi det ikke
CVARS.autoLootDefault = "0"
NOW = NOW + Stomi.COOLDOWN
arm("Frode", "Frochar", "802", "mob")
NOW = NOW + 200
Stomi.SyncAutoLoot()
check(db.stomi.autoLootOld == nil, "auto-loot var allerede fra")
db.stomi.armed.Frode = nil
Stomi.SyncAutoLoot()
check(CVARS.autoLootDefault == "0", "og forbliver fra")
CVARS.autoLootDefault = "1"
GROUPED = true

-- -----------------------------------------------------------------------------
-- Falsk mail: et brev øverst i indbakken med stomiposen vedhæftet
-- -----------------------------------------------------------------------------
NOW = NOW + Stomi.COOLDOWN
online()
arm("Nick", "Nickchar", "900", "mail")
NOW = NOW + 200
Fire("MAIL_SHOW")
RunTimers()
local mr = Stomi.mailRow
check(mr and mr.shown, "brevet ligger i indbakken")
check(mr.sender.text_ == "Nickchar" and mr.subject.text_ ~= "", "fra Nicks karakter, med et emne")
check(MI1_PTS[1][5] == -75 - 45, "de rigtige breve rykker en plads ned")
check(not MailItem7.shown, "den nederste plads skjules imens")
mr.scripts.OnClick(mr)
local lt = Stomi.letter
check(lt and lt.shown and lt.att.name.text_:find("Stomipose", 1, true), "brevet åbnes med stomiposen vedhæftet")
lt:Hide() lt.scripts.OnHide(lt)
check(mr.shown and not Stomi.Has("Mathias"), "brevet ligger der stadig, når det lukkes")
mr.scripts.OnClick(mr)
lt.att.scripts.OnClick(lt.att)
check(not mr.shown and not lt.shown, "posen er taget")
check(MI1_PTS[1][5] == -75 and MailItem7.shown, "indbakken er som før")
check(Stomi.Has("Mathias") and Stomi.Has("Mathias").bait == "mail", "stomi via falsk mail")
check(sentHas(";900;y;.*;mail$"), "svaret sendes")
NOW = NOW + 25 * 3600
online()
arm("Jeppe", "Jepchar", "901", "mail")
NOW = NOW + 200
Fire("MAIL_SHOW")
RunTimers()
check(mr.shown, "nyt brev")
Fire("MAIL_CLOSED")
check(not mr.shown and Stomi.Has("Mathias") == nil and sentHas(";901;d;"), "lukket postkasse = slap")
check(MI1_PTS[1][5] == -75, "indbakken er som før igen")

-- -----------------------------------------------------------------------------
-- Statistik
-- -----------------------------------------------------------------------------
local stats = Stomi.Stats()
local mine
for _, r in ipairs(stats.victims) do if r.key == "Mathias" then mine = r end end
check(mine and mine.y >= 4 and mine.n > mine.y, "jeg er faldet i flere fælder: " .. tostring(mine and mine.y))
local kinds = {}
for _, r in ipairs(stats.kinds) do kinds[r.key] = r end
check(kinds.loot and kinds.quest and kinds.summon and kinds.mob and kinds.mail, "alle slags fælder tælles")
check(kinds.summon.y == 0 and kinds.mail.y == 1 and kinds.mail.n == 2, "summon og mail tælles rigtigt")
check(stats.kinds[1].pct >= stats.kinds[#stats.kinds].pct, "bedste fælde øverst")
SlashCmdList["WASTEDCOAST"]("stomistat")
local sw = Stomi.statWin
check(sw and sw.shown and sw.body.text_:find("Faldt oftest", 1, true) and sw.body.text_:find("Falsk mail", 1, true),
      "statistik-vinduet")

-- -----------------------------------------------------------------------------
-- Slået fra, udløb og spam
-- -----------------------------------------------------------------------------
db.settings.stomi = false
arm("Nick", "Nickchar", "700", "loot")
check(db.stomi.armed.Nick == nil, "slået fra: fælden gemmes ikke")
db.settings.stomi = nil
arm("Nick", "Nickchar", "701", "loot")
arm("Nick", "Nickchar", "702", "quest")
check(db.stomi.armed.Nick.nonce == "701", "ingen spam fra samme ven")
NOW = NOW + Stomi.ARM_TTL + 10
Fire("START_LOOT_ROLL", 3)
RunTimers()
check(not Stomi.roll.shown and db.stomi.armed.Nick == nil, "fælden udløber efter 24 timer")
Fire("CHAT_MSG_ADDON", "WCOAST", "XA;Nick;Mathias;703;bogus;Nickchar;MAGE;Duskwood;;;;", "GUILD", "Nickchar")
check(db.stomi.armed.Nick == nil, "ukendt angreb afvises")
Fire("CHAT_MSG_ADDON", "WCOAST", "XA;Nick;Jeppe;704;loot;Nickchar;MAGE;Duskwood;;;;", "GUILD", "Nickchar")
check(db.stomi.armed.Nick == nil, "fælder til andre gemmes ikke")

-- -----------------------------------------------------------------------------
-- Prøv selv
-- -----------------------------------------------------------------------------
SENT = {}
for _, k in ipairs({ "loot", "quest", "summon" }) do
    SlashCmdList["WASTEDCOAST"]("stomi test " .. k)
    if k == "loot" then
        check(Stomi.roll.shown, "test af loot")
        Stomi.roll.need.scripts.OnClick(Stomi.roll.need)
        Stomi.roll.scripts.OnUpdate(Stomi.roll, Stomi.REVEAL)
    else
        check(Stomi.dialog.shown, "test af " .. k)
        Stomi.dialog.yes.scripts.OnMouseDown(Stomi.dialog.yes)
        Stomi.dialog.yes.scripts.OnClick(Stomi.dialog.yes)
        Stomi.dialog.scripts.OnUpdate(Stomi.dialog, 5)
    end
end
-- /wc4ever stomitest 1-5
SlashCmdList["WASTEDCOAST"]("stomitest 1")
check(Stomi.popup and Stomi.popup.shown, "stomitest 1 = klassisk popup")
Stomi.popup.no.scripts.OnClick(Stomi.popup.no)
SlashCmdList["WASTEDCOAST"]("stomitest 2")
check(Stomi.roll.shown, "stomitest 2 = loot-roll")
Stomi.roll.pass.scripts.OnClick(Stomi.roll.pass)
SlashCmdList["WASTEDCOAST"]("stomitest 3")
check(Stomi.dialog.shown and Stomi.dialog.text.text_:find("is starting", 1, true), "stomitest 3 = quest")
Stomi.dialog.no.scripts.OnClick(Stomi.dialog.no)
SlashCmdList["WASTEDCOAST"]("stomitest 4")
check(Stomi.dialog.shown and Stomi.dialog.text.text_:find("summon", 1, true), "stomitest 4 = summon")
Stomi.dialog.no.scripts.OnClick(Stomi.dialog.no)
SlashCmdList["WASTEDCOAST"]("stomitest 5")
check(CVARS.autoLootDefault == "0" and printed("loot et mob nu"), "stomitest 5 venter på næste loot")
Fire("LOOT_OPENED")
RunTimers()
check(Stomi.slot.shown and CVARS.autoLootDefault == "1", "stomiposen i loot-vinduet, auto-loot tilbage")
Stomi.slot.scripts.OnClick(Stomi.slot)
check(printed("Test: du sagde ja"), "testen afslører uden stomi")
SlashCmdList["WASTEDCOAST"]("stomitest 6")
check(printed("postkasse nu"), "stomitest 6 venter på næste postkasse")
Fire("MAIL_SHOW")
RunTimers()
check(Stomi.mailRow.shown, "testbrevet")
Stomi.mailRow.scripts.OnClick(Stomi.mailRow)
Stomi.letter.att.scripts.OnClick(Stomi.letter.att)
SlashCmdList["WASTEDCOAST"]("stomitest 9")
check(printed("stomitest 1"), "hjælp ved forkert tal")
check(Stomi.Has("Mathias") == nil, "testene giver ikke stomi") check(#sentWith("XT;") == 0, "testene sender intet: " .. table.concat(sentWith("XT;"), " / "))
check(#GAME_ACTIONS == 0, "ingen rigtige handlinger i hele testen")
return PASSES
'''

passes = lua.execute(TESTS, ns)
print("OK,", passes, "checks passed", "(forever)" if FOREVER else "")
