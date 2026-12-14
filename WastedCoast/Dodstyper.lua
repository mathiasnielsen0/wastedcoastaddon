local _, ns = ...
local L = ns.L

-- =============================================================================
-- Dødsfald efter type (v0.43): hvor og hvordan døde du?
--   * Hvert dødsfald får en type: Raid, Dungeon, PvP, Open world (mobs ude i verden) eller
--     Omgivelser (fald, drukning, lava ude i verden). PvP vinder over alt andet (også i en
--     battleground), og et fald i en raid er et raid-dødsfald.
--   * Ved døden gemmes instanstypen fra IsInInstance() i ev.inst ("raid", "party", "pvp",
--     "arena"). Ældre dødsfald uden ev.inst gættes ud fra zonen og listen over kendte instanser.
--   * Ankh/Soulstone: kom du tilbage på stedet med Ankh (shamanens Reincarnation) eller en
--     Soulstone, får dødsfaldet ev.back = "ankh" eller "ss". Det er et mærke oven i typen, ikke
--     en type for sig: en raid-død med Soulstone er stadig en raid-død.
--     Vi ser det på to måder: knappen i døds-popuppen (UseSoulstone / C_DeathInfo.UseSelfResurrectOption)
--     og, som reserve, at du blev levende uden at være spøgelse, havde en selv-genoplivning klar
--     og ikke fik en genoplivning fra en anden (RESURRECT_REQUEST).
--   * Skammens hat: et Ankh/Soulstone-dødsfald tæller stadig som et dødsfald (kirkegården, tal,
--     trofæer), men flytter ikke hatten. Hatten er til den, der skulle løbe tilbage til liget.
--     Den, der havde hatten før, får den altså igen, når beskeden om Ankh/Soulstone kommer.
--
-- Beskeder:
--   XI;ven;dødsfald-id;slags    slags = "ankh" eller "ss". Sendes, når du kommer tilbage på stedet.
--   D-beskeden (dødsfald) har fået to felter sidst: 14 = instanstype, 15 = Ankh/Soulstone
--   (se docs/protocol.md), så det også kommer med ved synk og videresendelse.
-- db-felter: db.events[i].inst og db.events[i].back (ingen nye tabeller)
-- =============================================================================

local C = ns.core
local ROSTER_SET = C.ROSTER_SET
local Plain = C.GAME.Plain

local D = {}
ns.Dodstyper = D

D.INST = { raid = true, party = true, pvp = true, arena = true }
D.BACK = { ankh = true, ss = true }

-- Rækkefølgen, typerne vises i
D.ORDER = { "raid", "dungeon", "pvp", "world", "env" }
D.LABEL = ns.LT({ raid = "Raid", dungeon = "Dungeon", pvp = "PvP", world = "Open world", env = "Omgivelser" })
D.COLOR = { raid = "ffc080ff", dungeon = "ff70c0ff", pvp = "ff80b0ff", world = "ffff8080", env = "ffd0b070" }
D.BACK_LABEL = ns.LT({ ankh = "Ankh", ss = "Soulstone" })
D.BACK_COLOR = "ff70e070"

-- Raids (engelske navne, som spillet bruger). Andre kendte instanser (ns.IsInstanceZone) er dungeons.
local RAIDS = {}
for _, n in ipairs({ "Karazhan", "Gruul's Lair", "Magtheridon's Lair", "Serpentshrine Cavern", "Tempest Keep",
    "The Eye", "Hyjal Summit", "Black Temple", "Zul'Aman", "Sunwell Plateau", "Molten Core", "Blackwing Lair",
    "Onyxia's Lair", "Zul'Gurub", "Ruins of Ahn'Qiraj", "Temple of Ahn'Qiraj", "Ahn'Qiraj", "Naxxramas" }) do
    RAIDS[(n:lower():gsub("[^%w]", ""))] = true
end
local function IsRaidZone(zone)
    return type(zone) == "string" and RAIDS[(zone:lower():gsub("[^%w]", ""))] == true
end
D.IsRaidZone = IsRaidZone

-- Dødsfaldets type: "raid", "dungeon", "pvp", "world" eller "env"
function D.Category(ev)
    if not ev then return "world" end
    local inst = D.INST[ev.inst] and ev.inst or nil
    if ev.pvp == true or inst == "pvp" or inst == "arena" then return "pvp" end
    if not inst then
        if IsRaidZone(ev.zone) then inst = "raid"
        elseif ns.IsInstanceZone and ns.IsInstanceZone(ev.zone) then inst = "party" end
    end
    if inst == "raid" then return "raid" end
    if inst == "party" then return "dungeon" end
    if ev.killer == "Omgivelserne" then return "env" end
    return "world"
end

function D.Back(ev) return ev and D.BACK[ev.back] and ev.back or nil end

-- Kort mærke til lister, fx " |cffc080ff[Raid]|r |cff70e070[Soulstone]|r". PvP har sit eget mærke.
function D.Tag(ev, skipPvp)
    local cat = D.Category(ev)
    local s = ""
    if cat ~= "world" and not (skipPvp and cat == "pvp") then
        s = " |c" .. D.COLOR[cat] .. "[" .. D.LABEL[cat] .. "]|r"
    end
    local b = D.Back(ev)
    if b then s = s .. " |c" .. D.BACK_COLOR .. "[" .. D.BACK_LABEL[b] .. "]|r" end
    return s
end

-- Tæller vennernes dødsfald pr. type. friend = nil: hele banden.
-- Returnerer { raid = n, dungeon = n, pvp = n, world = n, env = n, back = n, all = n }
function D.Counts(friend)
    local c = { raid = 0, dungeon = 0, pvp = 0, world = 0, env = 0, back = 0, all = 0 }
    for _, ev in ipairs(WastedCoastDB.events or {}) do
        local f = C.EventFriend(ev)
        if f and (not friend or f == friend) then
            local k = D.Category(ev)
            c[k] = c[k] + 1
            c.all = c.all + 1
            if D.Back(ev) then c.back = c.back + 1 end
        end
    end
    return c
end

-- "Raid 4  ·  Dungeon 7  ·  PvP 3" (kun typer med mindst ét dødsfald). nil, hvis ingen.
function D.Summary(counts, perLine)
    local parts = {}
    for _, k in ipairs(D.ORDER) do
        if counts[k] > 0 then parts[#parts + 1] = string.format("|c%s%s|r %d", D.COLOR[k], D.LABEL[k], counts[k]) end
    end
    if counts.back > 0 then
        parts[#parts + 1] = string.format("|c%s%s|r %d", D.BACK_COLOR, L("Ankh/Soulstone"), counts.back)
    end
    if #parts == 0 then return nil end
    perLine = perLine or #parts
    local lines = {}
    for i = 1, #parts, perLine do
        lines[#lines + 1] = table.concat(parts, "  ·  ", i, math.min(#parts, i + perLine - 1))
    end
    return lines
end

-- Instanstypen lige nu (til et nyt dødsfald)
function D.CurrentInstance()
    if not IsInInstance then return nil end
    local ok, inInst, kind = pcall(IsInInstance)
    inInst, kind = ok and Plain(inInst), ok and Plain(kind)
    if inInst and D.INST[kind] then return kind end
    return nil
end

-- -----------------------------------------------------------------------------
-- Ankh og Soulstone
-- -----------------------------------------------------------------------------
local cur          -- dit seneste dødsfald, så længe du ikke er kommet til live igen
local curAt        -- GetTime() for dødsfaldet
local selfOpt      -- "ankh"/"ss", hvis du havde en selv-genoplivning klar
local resAsked     -- en anden har tilbudt at genoplive dig

local function SpellName(id)
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, id)
        if ok and type(info) == "table" and type(Plain(info.name)) == "string" then return Plain(info.name) end
    end
    if GetSpellInfo then
        local ok, n = pcall(GetSpellInfo, id)
        n = ok and Plain(n)
        if type(n) == "string" then return n end
    end
end

-- Teksten på knappen ("Reincarnation", "Use Soulstone" ...) bliver til "ankh" eller "ss"
local function OptKind(text)
    local rein = SpellName(20608)   -- Reincarnation
    if type(text) == "string" and text ~= "" then
        if rein and text:find(rein, 1, true) then return "ankh" end
        if text:lower():find("reincarnat", 1, true) or text:lower():find("ankh", 1, true) then return "ankh" end
        if not text:lower():find("soul", 1, true) then
            local _, class = UnitClass("player")
            if class == "SHAMAN" then return "ankh" end
        end
        return "ss"
    end
    local _, class = UnitClass("player")
    return class == "SHAMAN" and "ankh" or "ss"
end

-- Har du en selv-genoplivning klar lige nu?
local function SelfResOption()
    if HasSoulstone then
        local ok, txt = pcall(HasSoulstone)
        txt = ok and Plain(txt)
        if type(txt) == "string" and txt ~= "" then return OptKind(txt) end
        if txt == true then return OptKind(nil) end
    end
    if C_DeathInfo and C_DeathInfo.GetSelfResurrectOptions then
        local ok, opts = pcall(C_DeathInfo.GetSelfResurrectOptions)
        if ok and type(opts) == "table" and type(opts[1]) == "table" then
            local o = opts[1]
            if Plain(o.canUse) ~= false then return OptKind(Plain(o.name)) end
        end
    end
    return nil
end
D.SelfResOption = SelfResOption

local function Refresh()
    if ns.RefreshUI then ns.RefreshUI() end
end

-- Sætter Ankh/Soulstone på et dødsfald. Returnerer true, hvis det er nyt.
local function SetBack(ev, kind)
    if not ev or not D.BACK[kind] or ev.back then return false end
    ev.back = kind
    return true
end

-- Du kom tilbage på stedet med Ankh eller Soulstone
local function MarkMine(kind)
    local ev = cur
    cur, selfOpt, resAsked = nil, nil, false
    if not ev or not SetBack(ev, kind) then return end
    if WastedCoastDB.settings.announce then
        C.Print(string.format(L("Du kom tilbage med %s. Det tæller som et dødsfald, men ikke til Skammens hat."), D.BACK_LABEL[kind]))
    end
    if not ev.demo then
        C.Send(string.format("XI;%s;%s;%s", ev.friend or WastedCoastDB.me or "", ev.id, kind), true)
    end
    Refresh()
end
D.MarkMine = MarkMine

-- Kaldes fra kernen, når du selv dør
function D.OnMyDeath(ev)
    cur, curAt, resAsked = ev, GetTime(), false
    selfOpt = SelfResOption()
    if not selfOpt and C_Timer and C_Timer.After then
        -- Døds-popuppen kan komme en anelse efter PLAYER_DEAD
        C_Timer.After(1, function() if cur == ev and not selfOpt then selfOpt = SelfResOption() end end)
    end
end

local function Fresh()
    return cur ~= nil and curAt ~= nil and (GetTime() - curAt) < 900
end

-- Knappen i døds-popuppen er trykket
local function OnUsedSelfRes()
    if not Fresh() then return end
    MarkMine(selfOpt or SelfResOption() or OptKind(nil))
end

local function IsGhost()
    if not UnitIsGhost then return false end
    local ok, g = pcall(UnitIsGhost, "player")
    return ok and Plain(g) == true
end

local function OnAlive()
    if not cur then return end
    if not Fresh() or IsGhost() then
        cur, selfOpt, resAsked = nil, nil, false   -- løb tilbage (eller spirit healer): ingen Ankh/Soulstone
        return
    end
    -- Levende uden at have været spøgelse: genoplivet på stedet
    if selfOpt and not resAsked then
        MarkMine(selfOpt)
    else
        cur, selfOpt, resAsked = nil, nil, false
    end
end

if hooksecurefunc then
    if UseSoulstone then pcall(hooksecurefunc, "UseSoulstone", OnUsedSelfRes) end
    if C_DeathInfo and C_DeathInfo.UseSelfResurrectOption then
        pcall(hooksecurefunc, C_DeathInfo, "UseSelfResurrectOption", OnUsedSelfRes)
    end
end

local events = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ALIVE", "PLAYER_UNGHOST", "RESURRECT_REQUEST" }) do
    pcall(events.RegisterEvent, events, e)
end
events:SetScript("OnEvent", function(_, event)
    if event == "RESURRECT_REQUEST" then
        if cur then resAsked = true end
    elseif event == "PLAYER_UNGHOST" then
        cur, selfOpt, resAsked = nil, nil, false
    else
        pcall(OnAlive)
    end
end)

-- -----------------------------------------------------------------------------
-- Beskeder
-- -----------------------------------------------------------------------------
-- XI;ven;dødsfald-id;slags
function ns.HandleDodstypeMessage(t)
    local friend, id, kind = t[2], t[3], t[4]
    if not ROSTER_SET[friend] or type(id) ~= "string" or id == "" or not D.BACK[kind] then return end
    local db = WastedCoastDB
    if friend == db.me then return end
    for i = #db.events, 1, -1 do
        local ev = db.events[i]
        if ev.id == id then
            if C.EventFriend(ev) ~= friend or not SetBack(ev, kind) then return end
            if db.settings.announce and (time() - (ev.time or 0)) < 900 then
                C.Print(string.format(L("%s kom tilbage med %s. Ingen løbetur til liget, så Skammens hat bliver, hvor den var."),
                    C.Name(friend), D.BACK_LABEL[kind]))
            end
            Refresh()
            return
        end
    end
end

-- En synket D-besked med Ankh/Soulstone eller instanstype på et dødsfald, vi allerede har
function D.Fill(have, ev)
    local changed = false
    if not have.inst and D.INST[ev.inst] then have.inst, changed = ev.inst, true end
    if SetBack(have, ev.back) then changed = true end
    return changed
end
