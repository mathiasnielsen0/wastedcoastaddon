local _, ns = ...
local L = ns.L

-- =============================================================================
-- Skam-duellen (v0.42): Skammens hat kan skifte hoved ved en duel.
--   * Den, der bærer Skammens hat, kan udfordre en ven til duel. Taber vennen, får vennen
--     hatten. Siger vennen nej til duellen (eller lader den løbe ud), får vennen også hatten.
--     Vinder vennen, bliver hatten, hvor den er.
--   * Det gælder kun, når de to er højst 2 levels fra hinanden. Kendes et af de to levels
--     ikke, gælder det ikke.
--   * Den udfordrede vens addon afgør det: kun den ser udfordringen (DUEL_REQUESTED) og sit
--     eget svar (AcceptDuel/CancelDuel). Resultatet sendes til banden. Den udfordrede skal
--     altså have addonet, og udfordreren får en lille besked, når udfordringen gælder hatten.
--   * Hatten sidder hos den seneste af dødsfald og skam-dueller (Drilleri.lua, ns.HatLatest).
--
-- Besked:
--   XJ;ven;id;fra;hvorfor;tid;level;modstanderens level;zone
--     ven = den, der fik hatten. fra = den, der bar den. hvorfor = "duel" (tabte) eller "nej" (afslog).
-- db.hatDuels[ven] = { { id, from, why, t, lvl, olvl, zone }, ... }   (ejes af vennen, der fik hatten)
-- =============================================================================

local C = ns.core
local ROSTER, ROSTER_SET = C.ROSTER, C.ROSTER_SET
local Print, Name = C.Print, C.Name
local Plain = C.GAME.Plain

local Skamduel = {}
ns.Skamduel = Skamduel

Skamduel.MAX_DIFF = 2      -- højst så mange levels mellem de to
Skamduel.KEEP = 100        -- så mange skam-dueller gemmes pr. ven
Skamduel.WINDOW = 15 * 60  -- så længe (sekunder) efter udfordringen tæller et svar eller et resultat
local WHY = { duel = true, nej = true }

local function DB()
    local db = WastedCoastDB
    db.hatDuels = db.hatDuels or {}
    return db
end
Skamduel.DB = DB

local function Short(name)
    name = tostring(name or "")
    return (Ambiguate and Ambiguate(name, "none")) or name:match("^[^%-]+") or name
end

-- =============================================================================
-- Data
-- =============================================================================
local function Add(friend, m)
    local db = DB()
    local list = db.hatDuels[friend]
    if not list then list = {}; db.hatDuels[friend] = list end
    for _, old in ipairs(list) do
        if old.id == m.id then return false end
    end
    list[#list + 1] = m
    table.sort(list, function(a, b) return (a.t or 0) < (b.t or 0) end)
    while #list > Skamduel.KEEP do table.remove(list, 1) end
    if ns.RefreshUI then ns.RefreshUI() end
    return true
end

-- Alle skam-dueller: { { to, from, why, t, id, demo }, ... } ældste først
function Skamduel.Moves()
    local out = {}
    local db = WastedCoastDB
    for to, list in pairs((db and db.hatDuels) or {}) do
        if ROSTER_SET[to] and type(list) == "table" then
            for _, m in ipairs(list) do
                if ROSTER_SET[m.from] and m.from ~= to and WHY[m.why] and tonumber(m.t) then
                    out[#out + 1] = { to = to, from = m.from, why = m.why, t = m.t, id = m.id, demo = m.demo }
                end
            end
        end
    end
    table.sort(out, function(a, b)
        if a.t ~= b.t then return a.t < b.t end
        return tostring(a.id) < tostring(b.id)
    end)
    return out
end

-- "Nick tabte en skam-duel til Mathias" / "Nick sagde nej til en skam-duel med Mathias"
function Skamduel.Text(m, who)
    who = who or Name
    local fmt = m.why == "nej" and L("%s sagde nej til en skam-duel med %s") or L("%s tabte en skam-duel til %s")
    return string.format(fmt, who(m.to), who(m.from))
end

-- Nyhedslinjen i bande-baren
function Skamduel.NewsText(m, who)
    local fmt = m.why == "nej" and L("%s sagde nej til en duel med %s og fik Skammens hat")
        or L("%s tabte en duel til %s og fik Skammens hat")
    return string.format(fmt, who(m.to), who(m.from))
end

local function Serialize(friend, m)
    return table.concat({ "XJ", C.Clean(friend), C.Clean(m.id), C.Clean(m.from), m.why, tostring(m.t),
        tostring(m.lvl or ""), tostring(m.olvl or ""), C.Clean(m.zone or ""):sub(1, 30) }, ";")
end

-- Toast og chat, når hatten skifter hoved ved en skam-duel
local function Announce(to, m)
    local db = DB()
    local mv = { to = to, from = m.from, why = m.why }
    local title = (to == db.me) and (m.why == "nej" and L("Du sagde nej og fik Skammens hat") or L("Du tabte og fik Skammens hat"))
        or string.format(L("%s fik Skammens hat"), Name(to))
    ns.Toast({ kind = "duel", head = L("SKAM-DUEL"), title = title, text = Skamduel.Text(mv) .. ".",
               icon = ns.HAT_ICON, friend = to })
    if db.settings.announce then
        Print(L("|cffffd100Skammens hat|r går videre fra ") .. Name(m.from) .. L(" til ") .. Name(to) .. " ("
            .. (m.why == "nej" and L("sagde nej til duellen") or L("tabte duellen")) .. ").")
    end
end

-- =============================================================================
-- Udfordringen
-- =============================================================================
-- Vennens karakters level: først fra en synlig enhed (target, nameplates ...), ellers fra synk
local function LevelOf(char, friend)
    local l = ns.KillerLevel and ns.KillerLevel(char)
    if tonumber(l) and l > 0 then return l end
    local db = WastedCoastDB
    local info = db.friends and db.friends[friend]
    local c = info and info.chars and info.chars[char]
    return c and tonumber(c.level) or nil
end

local function MyLevel()
    local l = tonumber(Plain(UnitLevel("player")))
    return (l and l > 0) and l or nil
end

-- Gælder en duel mellem mig og vennen hatten? Returnerer ok, mit level, vennens level
function Skamduel.Counts(friend, char)
    local my, their = MyLevel(), LevelOf(char, friend)
    return (my and their and math.abs(my - their) <= Skamduel.MAX_DIFF) and true or false, my, their
end

local pending    -- { char, friend, at, lvl, olvl, accepted }
Skamduel.hooked = false

function Skamduel.Pending() return pending end

-- Gem og send, at jeg fik hatten
local function Record(p, why)
    local db = DB()
    pending = nil
    if not db.me or ns.HatHolder() ~= p.friend then return end   -- hatten er flyttet imens (fx et dødsfald)
    local now = time()
    local zone = GetZoneText and Plain(GetZoneText()) or ""
    local m = { id = string.format("%s-%d-%s", Short(Plain(UnitName("player"))), now, why), from = p.friend, why = why, t = now,
                lvl = p.lvl, olvl = p.olvl, zone = type(zone) == "string" and zone or "" }
    if Add(db.me, m) then
        C.Send(Serialize(db.me, m), true)
        Announce(db.me, m)
    end
end

-- En ven udfordrer dig (DUEL_REQUESTED)
function Skamduel.OnRequested(name)
    pending = nil
    local db = DB()
    name = Plain(name)
    if not db.me or type(name) ~= "string" or name == "" then return end
    name = Short(name)
    local friend = C.FriendOfChar(name)
    if not friend or friend == db.me or not ROSTER_SET[friend] then return end
    if ns.HatHolder() ~= friend then return end
    local ok, my, their = Skamduel.Counts(friend, name)
    if ok then
        pending = { char = name, friend = friend, at = GetTime(), lvl = my, olvl = their }
        Print(string.format(L("%s bærer |cffffd100Skammens hat|r og udfordrer dig. Taber du eller siger nej, får du hatten."), Name(friend)))
        ns.Toast({ kind = "duel", head = L("SKAM-DUEL"), title = string.format(L("%s vil af med Skammens hat"), Name(friend)),
                   text = L("Taber du eller siger nej, får du hatten."), icon = ns.HAT_ICON, friend = friend })
    else
        Print(string.format(L("%s bærer |cffffd100Skammens hat|r, men I er mere end %d levels fra hinanden. Duellen gælder ikke hatten."),
            Name(friend), Skamduel.MAX_DIFF))
    end
end

-- Du sagde ja
function Skamduel.OnAccept()
    if pending then pending.accepted = true end
end

-- Du sagde nej (eller lod udfordringen løbe ud)
function Skamduel.OnCancel()
    local p = pending
    if p and not p.accepted and GetTime() - p.at < Skamduel.WINDOW then Record(p, "nej") end
end

-- Duellen er slut eller aflyst. Aflyste udfordreren, før du svarede, gælder den ikke.
function Skamduel.OnFinished()
    if pending and not pending.accepted and Skamduel.hooked then pending = nil end
end

-- Du udfordrer selv nogen: en gammel udfordring gælder ikke længere. Bærer du hatten, får du at vide,
-- om duellen gælder den.
function Skamduel.OnStart(unit)
    pending = nil
    local db = DB()
    if not db.me or not unit or ns.HatHolder() ~= db.me then return end
    local name = Plain(UnitName(unit))
    if type(name) ~= "string" then return end
    name = Short(name)
    local friend = C.FriendOfChar(name)
    if not friend or friend == db.me or not ROSTER_SET[friend] then return end
    if Skamduel.Counts(friend, name) then
        Print(string.format(L("Duellen gælder |cffffd100Skammens hat|r: taber %s eller siger nej, går hatten videre."), Name(friend)))
    else
        Print(string.format(L("Duellen gælder ikke |cffffd100Skammens hat|r: I er mere end %d levels fra hinanden."), Skamduel.MAX_DIFF))
    end
end

-- Systembeskeden om en afsluttet duel
function Skamduel.OnSystemMessage(msg)
    local p = pending
    if not p or not ns.ParseDuel then return end
    local winner, loser = ns.ParseDuel(msg)
    if not winner then return end
    winner, loser = Short(winner), Short(loser)
    local me = Short(Plain(UnitName("player")))
    if GetTime() - p.at >= Skamduel.WINDOW then pending = nil return end
    if loser == me and winner == p.char then
        Record(p, "duel")
    elseif winner == me and loser == p.char then
        pending = nil
        Print(string.format(L("Du slog %s. |cffffd100Skammens hat|r bliver, hvor den er."), Name(p.friend)))
    end
end

-- =============================================================================
-- Beskeder og synk
-- =============================================================================
-- XJ;ven;id;fra;hvorfor;tid;level;modstanderens level;zone
function ns.HandleHatDuelMessage(t)
    local db = DB()
    local to, id, from, why, at = t[2], t[3], t[4], t[5], tonumber(t[6])
    if not ROSTER_SET[to] or to == db.me or not ROSTER_SET[from] or from == to or not WHY[why]
        or not id or id == "" or #id > 60 or not at or at <= 0 or at > time() + 3600 then return end
    local m = { id = id, from = from, why = why, t = at, lvl = tonumber(t[7]), olvl = tonumber(t[8]),
                zone = (t[9] or ""):sub(1, 30) }
    if Add(to, m) and time() - at < 120 then Announce(to, m) end
end

-- Ved den fulde synk: dine seneste skam-dueller
function Skamduel.SendLog()
    local db = DB()
    if not db.me then return end
    local list = db.hatDuels[db.me] or {}
    for i = #list, math.max(1, #list - 19), -1 do
        if not list[i].demo then C.Send(Serialize(db.me, list[i])) end
    end
end

-- =============================================================================
-- Demo og nulstilling
-- =============================================================================
function Skamduel.MakeDemo()
    local db = DB()
    if #ROSTER < 2 then return end
    local now = time()
    for k = 1, 3 do
        local a, b = ROSTER[math.random(#ROSTER)], ROSTER[math.random(#ROSTER)]
        if a ~= b and a ~= db.me then
            Add(a, { id = "demo-C-" .. k, from = b, why = (k == 2) and "nej" or "duel", t = now - math.random(600, 400000),
                     zone = "Shattrath City", demo = true })
        end
    end
end

function Skamduel.ClearDemo()
    local db = DB()
    for friend, list in pairs(db.hatDuels) do
        for i = #list, 1, -1 do
            if list[i].demo then table.remove(list, i) end
        end
        if #list == 0 then db.hatDuels[friend] = nil end
    end
end

function Skamduel.Reset()
    wipe(DB().hatDuels)
    pending = nil
end

-- =============================================================================
-- Events og hooks
-- =============================================================================
local function Hook()
    if Skamduel.hooked or not hooksecurefunc then return end
    local ok = false
    if type(AcceptDuel) == "function" and type(CancelDuel) == "function" then
        ok = pcall(hooksecurefunc, "AcceptDuel", function() Skamduel.OnAccept() end)
            and pcall(hooksecurefunc, "CancelDuel", function() Skamduel.OnCancel() end)
    elseif C_Duel and type(C_Duel.AcceptDuel) == "function" and type(C_Duel.CancelDuel) == "function" then
        ok = pcall(hooksecurefunc, C_Duel, "AcceptDuel", function() Skamduel.OnAccept() end)
            and pcall(hooksecurefunc, C_Duel, "CancelDuel", function() Skamduel.OnCancel() end)
    end
    if type(StartDuel) == "function" then
        pcall(hooksecurefunc, "StartDuel", function(unit) pcall(Skamduel.OnStart, unit) end)
    end
    Skamduel.hooked = ok and true or false
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("DUEL_REQUESTED")
frame:RegisterEvent("DUEL_FINISHED")
frame:RegisterEvent("CHAT_MSG_SYSTEM")
frame:SetScript("OnEvent", function(_, event, arg1)
    if event == "PLAYER_LOGIN" then
        Hook()
        return
    end
    if not WastedCoastDB then return end
    if event == "DUEL_REQUESTED" then
        Skamduel.OnRequested(arg1)
    elseif event == "DUEL_FINISHED" then
        Skamduel.OnFinished()
    elseif event == "CHAT_MSG_SYSTEM" then
        Skamduel.OnSystemMessage(arg1)
    end
end)
