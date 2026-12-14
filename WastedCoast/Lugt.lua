local _, ns = ...
local L = ns.L

-- =============================================================================
-- Lugtemeteret (v0.37): hvem prutter mest, og hvem bliver pruttet mest på?
--   * Hver gang du laver spillets egen /fart på en af vennernes karakterer, tæller addonet
--     det. Det virker med /fart på dit target, /fart med et navn (fx /fart nickchar) og
--     emote-angrebet, der prutter. Kun dine egne prutter tælles hos dig; vennernes egne
--     addons tæller deres og sender tallene.
--   * Prutter fra hån-knappen (Haan.lua) tælles ikke her, men lægges til i oversigten,
--     så Lugtemeteret viser alle prutter: /fart-emotes og prut-knappen tilsammen.
--   * /wc4ever lugt viser Lugtemeteret i chatten. skammenshat.dk viser det med en matrix
--     over, hvem der prutter på hvem.
--   * Højst én prut hvert 1,5 sekund tælles (spillet spærrer alligevel for emote-spam).
--   * v0.38: hævnprutter. Har en ven pruttet på dig (/fart eller prut-knappen), og prutter du
--     tilbage inden for 2 minutter, er det en hævnprut: du får en besked, offeret får en
--     HÆVNPRUT-popup, og de andre ser det i chatten. Svarer offeret igen på hævnen, er det en
--     modhævn. Én prut giver ret til én hævn. Hævnprutterne tælles pr. ven.
--
-- Beskeder:
--   XF;fra;tid;til;antal;til;antal;...;!h;hævnprutter   (afsenderens egen række, hele tallet; største tal
--                                                        vinder. "!h" fra v0.38; ældre versioner springer
--                                                        det over, fordi det ikke er en ven)
--   XY;fra;til;nonce;tid;hævn;hævnprutter-i-alt         (v0.38: sendes med det samme ved hver prut, så
--                                                        offeret ved, at der er pruttet. hævn: 0 = almindelig,
--                                                        1 = hævnprut, 2 = modhævn)
-- db.lugt = { rows = { fra -> { til -> antal } }, t = { fra -> tid }, hevn = { ven -> antal },
--             hevnDemo = { ven -> true } }
--   rows[ven] og hevn[ven] ejes af vennen selv. Kun det, der er dit, tælles op her.
-- =============================================================================

local C = ns.core
local ROSTER, ROSTER_SET = C.ROSTER, C.ROSTER_SET
local Print, Name = C.Print, C.Name
local Plain = C.GAME.Plain

local Lugt = {}
ns.Lugt = Lugt

Lugt.GAP = 1.5        -- sekunder mellem to talte prutter
Lugt.SEND_DELAY = 20  -- så længe efter en prut sendes din række (flere prutter samles i én besked)
Lugt.CONFIRM = 3      -- /fart med et navn: så længe venter vi på spillets egen emote-linje
Lugt.REVENGE = 120    -- v0.38: så længe efter en vens prut på dig er din prut tilbage en hævnprut

local function DB()
    local db = WastedCoastDB
    db.lugt = db.lugt or {}
    db.lugt.rows = db.lugt.rows or {}
    db.lugt.t = db.lugt.t or {}
    db.lugt.hevn = db.lugt.hevn or {}
    db.lugt.hevnDemo = db.lugt.hevnDemo or {}
    return db, db.lugt
end
Lugt.DB = DB

-- =============================================================================
-- Tælling
-- =============================================================================
local lastCount = -100
local sendPending = false
local pending    -- /fart med et navn: { char, friend, at }

function Lugt.SendRow()
    local db, g = DB()
    if not db.me then return end
    local row = g.rows[db.me]
    if not row then return end
    local parts = { "XF", C.Clean(db.me), tostring(g.t[db.me] or time()) }
    for _, name in ipairs(ROSTER) do
        local n = tonumber(row[name])
        if name ~= db.me and n and n > 0 then
            parts[#parts + 1] = C.Clean(name)
            parts[#parts + 1] = tostring(math.floor(n))
        end
    end
    local hevn = tonumber(g.hevn[db.me])
    if hevn and hevn > 0 and not g.hevnDemo[db.me] then
        parts[#parts + 1] = "!h"
        parts[#parts + 1] = tostring(math.floor(hevn))
    end
    if #parts > 3 then C.Send(table.concat(parts, ";")) end
end

local function ScheduleSend()
    if sendPending then return end
    sendPending = true
    C_Timer.After(Lugt.SEND_DELAY, function()
        sendPending = false
        Lugt.SendRow()
    end)
end

-- =============================================================================
-- Hævnprutter (v0.38)
-- =============================================================================
-- {F} er hævneren, {T} den, der pruttede først. Ingen ejefald, så "dig" også passer.
local REVENGE_ME = ns.LT({
    "Hævnprut! Du gav {T} lige igen.",
    "{T} startede det. Du sluttede det. Hævnprut!",
    "Øje for øje, prut for prut. Hævnprut på {T}.",
    "Du har ikke glemt det. Hævnprut på {T}.",
})
local REVENGE_YOU = ns.LT({
    "{F} slår igen med en hævnprut!",
    "{F} glemmer aldrig en prut. Hævnprut!",
    "{F} svarer igen med samme mønt. Det lugter af hævn.",
    "Det var ikke klogt at prutte på {F}. Hævnprut!",
})
local COUNTER_ME = ns.LT({
    "Modhævn! {T} hævnede sig, men du får det sidste ord.",
    "Modhævn! Den her krig slutter aldrig, {T}.",
})
local COUNTER_YOU = ns.LT({
    "Modhævn! {F} lader sig ikke kue.",
    "{F} svarer igen på din hævn. Modhævn!",
})

local function Fill(line, from, to)
    -- Navnene kan indeholde %, som gsub ellers læser som et mønster
    from, to = tostring(from or "?"):gsub("%%", "%%%%"), tostring(to or "?"):gsub("%%", "%%%%")
    return (line:gsub("{F}", from):gsub("{T}", to))
end
local function Pick(t) return t[math.random(#t)] end

local lastBy = {}     -- ven -> { t = time(), hevn = 0|1|2 }: vennens seneste prut på dig
local seenXY = {}

-- En ven har pruttet på dig (hævn: var det selv en hævnprut?)
function Lugt.FartedBy(friend, hevn)
    local db = WastedCoastDB
    if not db or not db.me or not ROSTER_SET[friend] or friend == db.me then return end
    lastBy[friend] = { t = time(), hevn = tonumber(hevn) or 0 }
end

-- Er en prut på vennen lige nu en hævnprut? 0 = nej, 1 = hævnprut, 2 = modhævn. Bruger retten op.
function Lugt.TakeRevenge(friend)
    local b = lastBy[friend]
    if not b then return 0 end
    lastBy[friend] = nil
    if time() - b.t > Lugt.REVENGE then return 0 end
    return (b.hevn > 0) and 2 or 1
end

-- Du har pruttet på en ven (fra /fart eller prut-knappen): hævn-tjek og XY til vennerne
function Lugt.AfterFart(friend)
    local db, g = DB()
    local hevn = Lugt.TakeRevenge(friend)
    if hevn > 0 then
        if g.hevnDemo[db.me] then g.hevn[db.me], g.hevnDemo[db.me] = nil, nil end
        g.hevn[db.me] = (tonumber(g.hevn[db.me]) or 0) + 1
        Print("|cff9fdc4a" .. Fill(Pick(hevn == 2 and COUNTER_ME or REVENGE_ME), Name(db.me), Name(friend)) .. "|r")
    end
    local nonce = tostring(math.random(100000, 999999))
    C.Send(table.concat({ "XY", C.Clean(db.me), C.Clean(friend), nonce, tostring(time()), tostring(hevn),
                          tostring(math.floor(tonumber(g.hevn[db.me]) or 0)) }, ";"), true)
    return hevn
end

-- Du har pruttet på en ven. Returnerer true, hvis prutten blev talt.
function Lugt.Count(friend)
    local db, g = DB()
    if not db.me or not ROSTER_SET[friend] or friend == db.me then return false end
    if GetTime() - lastCount < Lugt.GAP then return false end
    lastCount = GetTime()
    local row = g.rows[db.me] or {}
    g.rows[db.me] = row
    row[friend] = (tonumber(row[friend]) or 0) + 1
    g.t[db.me] = time()
    Lugt.AfterFart(friend)
    ScheduleSend()
    if ns.RefreshUI then ns.RefreshUI() end
    return true
end

-- Navnet, man skriver efter /fart, kan have realm, efternavn eller forkerte store bogstaver
local function CharFromText(text)
    local db = WastedCoastDB
    text = tostring(text or "")
    local cands = { text, text:match("^[^%-]+"), text:match("^[^%-%s]+") }
    for _, n in ipairs(cands) do
        if n and n ~= "" then
            if db.chars[n] then return n, db.chars[n] end
            local low = n:lower()
            for char, friend in pairs(db.chars) do
                if type(char) == "string" and char:lower() == low then return char, friend end
            end
        end
    end
end

local function IsUnit(s)
    if s == "" then return false end
    local ok, r = pcall(UnitExists, s)
    return ok and Plain(r) == true
end

-- Spillet laver en emote (hooket på DoEmote / C_ChatInfo.PerformEmote)
function Lugt.OnEmote(token, arg)
    if Lugt.skip then return end
    token = Plain(token)
    if type(token) ~= "string" or token:upper() ~= "FART" then return end
    local db = WastedCoastDB
    if not db or not db.me or not UnitExists then return end
    arg = Plain(arg)
    if arg ~= nil and type(arg) ~= "string" then return end
    arg = arg or ""
    if arg == "" or IsUnit(arg) then
        local unit = (arg == "") and "target" or arg
        if not IsUnit(unit) then return end
        if UnitIsPlayer and Plain(UnitIsPlayer(unit)) == false then return end
        local friend = C.FriendOfChar(Plain(UnitName(unit)))
        if friend and friend ~= db.me then Lugt.Count(friend) end
    else
        -- Et navn: tæl først, når spillet selv siger, at det lykkedes
        local char, friend = CharFromText(arg)
        if char and friend ~= db.me then pending = { char = char, friend = friend, at = GetTime() } end
    end
end

-- Spillets egen emote-linje ("Du prutter på X." / "You fart at X.")
function Lugt.OnTextEmote(text, sender)
    if not pending then return end
    local p = pending
    if GetTime() - p.at > Lugt.CONFIRM then pending = nil return end
    text, sender = Plain(text), Plain(sender)
    if type(text) ~= "string" or type(sender) ~= "string" then return end
    local me = Plain(UnitName("player"))
    local who = (Ambiguate and Ambiguate(sender, "none")) or sender:match("^[^%-]+") or sender
    if who ~= me and sender:match("^[^%-%s]+") ~= me then return end
    pending = nil
    if text:lower():find(p.char:lower(), 1, true) then Lugt.Count(p.friend) end
end

-- =============================================================================
-- Tal
-- =============================================================================
-- Alle prutter (emotes + hån-knappen): matrix[fra][til], givet[ven], fået[ven]
function Lugt.Matrix(noDemo)
    local _, g = DB()
    local m, sent, recv = {}, {}, {}
    local function add(from, to, n)
        if not ROSTER_SET[from] or not ROSTER_SET[to] or from == to or not n or n <= 0 then return end
        m[from] = m[from] or {}
        m[from][to] = (m[from][to] or 0) + n
        sent[from] = (sent[from] or 0) + n
        recv[to] = (recv[to] or 0) + n
    end
    for from, row in pairs(g.rows) do
        if type(row) == "table" and not (noDemo and row.demo) then
            for to, n in pairs(row) do
                if type(to) == "string" and to ~= "demo" then add(from, to, tonumber(n)) end
            end
        end
    end
    if ns.Haan and ns.Haan.DB then
        local _, h = ns.Haan.DB()
        for _, e in ipairs(h.log) do
            if not (noDemo and e.demo) then add(e.from, e.to, 1) end
        end
    end
    return m, sent, recv
end

local function Top(t)
    local best, n
    for name, v in pairs(t) do
        if not n or v > n or (v == n and Name(name) < Name(best)) then best, n = name, v end
    end
    return best, n or 0
end

function Lugt.Summary()
    local m, sent, recv = Lugt.Matrix()
    local s, sn = Top(sent)
    if not s then return { L("Lugtemeteret står på nul. Prut på en ven med |cffffd100/fart|r.") } end
    local r, rn = Top(recv)
    local out = { string.format(L("Lugtemeteret: flest prutter givet: %s (%d). Flest fået: %s (%d)."), Name(s), sn, Name(r), rn) }
    -- Det værste par
    local pf, pt, pn
    for from, row in pairs(m) do
        for to, n in pairs(row) do
            if not pn or n > pn then pf, pt, pn = from, to, n end
        end
    end
    if pn and pn > 1 then
        out[#out + 1] = string.format(L("Værste par: %s har pruttet %d gange på %s."), Name(pf), pn, Name(pt))
    end
    local hevn = {}
    local _, g = DB()
    for name, n in pairs(g.hevn) do
        n = tonumber(n)
        if ROSTER_SET[name] and n and n > 0 then hevn[name] = n end
    end
    local h, hn = Top(hevn)
    if h then out[#out + 1] = string.format(L("Flest hævnprutter: %s (%d)."), Name(h), hn) end
    return out
end

-- =============================================================================
-- Beskeder og synk
-- =============================================================================
function ns.HandleLugtMessage(t)
    local db, g = DB()
    local from, at = t[2], tonumber(t[3])
    if not ROSTER_SET[from] or from == db.me or not at then return end
    local row = g.rows[from] or {}
    local changed = false
    for i = 4, #t - 1, 2 do
        local to, n = t[i], tonumber(t[i + 1])
        if to == "!h" then
            if Lugt.SetHevn(from, n) then changed = true end
        elseif ROSTER_SET[to] and to ~= from and n and n > 0 and n < 1000000 and n == math.floor(n) then
            if n > (tonumber(row[to]) or 0) then
                row[to] = n
                changed = true
            end
        end
    end
    if changed then
        row.demo = nil
        g.rows[from] = row
        g.t[from] = math.max(g.t[from] or 0, math.min(at, time()))
        if ns.RefreshUI then ns.RefreshUI() end
    end
end

-- Vennens samlede antal hævnprutter (største tal vinder). Returnerer true ved ændring.
function Lugt.SetHevn(from, n)
    local _, g = DB()
    if not ROSTER_SET[from] or not n or n <= 0 or n >= 1000000 or n ~= math.floor(n) then return false end
    if g.hevnDemo[from] then g.hevn[from], g.hevnDemo[from] = nil, nil end
    if n <= (tonumber(g.hevn[from]) or 0) then return false end
    g.hevn[from] = n
    return true
end

-- XY: en ven har lige pruttet (på dig eller en anden)
function ns.HandleLugtFart(t)
    local db, g = DB()
    local from, to, nonce, at, hevn, total = t[2], t[3], t[4], tonumber(t[5]), tonumber(t[6]), tonumber(t[7])
    if not ROSTER_SET[from] or not ROSTER_SET[to] or from == db.me or from == to then return end
    if not nonce or nonce == "" or not at then return end
    if hevn ~= 1 and hevn ~= 2 then hevn = 0 end
    if Lugt.SetHevn(from, total) and ns.RefreshUI then ns.RefreshUI() end
    local key = from .. "-" .. nonce
    if seenXY[key] then return end
    seenXY[key] = true
    if math.abs(time() - at) > Lugt.REVENGE then return end   -- gammel besked: ingen hævnret og ingen besked
    if to == db.me then
        Lugt.FartedBy(from, hevn)
        if hevn > 0 then
            local text = Fill(Pick(hevn == 2 and COUNTER_YOU or REVENGE_YOU), Name(from), L("dig"))
            if db.settings.haan ~= false and ns.Toast then
                ns.Toast({ kind = "haan", head = hevn == 2 and L("MODHÆVN") or L("HÆVNPRUT"),
                           title = string.format(L("%s hævner sig!"), Name(from)), text = text,
                           icon = ns.Haan and ns.Haan.ICON, friend = from, dur = 5 })
            end
            Print("|cff9fdc4a" .. text .. "|r")
        end
    elseif hevn > 0 and db.settings.announce then
        Print("|cff9fdc4a" .. string.format(L("%s hævnprutter tilbage på %s."), Name(from), Name(to)) .. "|r")
    end
end

-- =============================================================================
-- Demo, nulstilling og kommandoer
-- =============================================================================
function Lugt.MakeDemo()
    local db, g = DB()
    local others = {}
    for _, name in ipairs(ROSTER) do if name ~= db.me then others[#others + 1] = name end end
    if #others < 3 then return end
    -- Kun venner uden rigtige tal får en demo-række
    local function demoRow(from, row)
        if g.rows[from] then return end
        row.demo = true
        g.rows[from] = row
    end
    demoRow(others[1], { [others[2]] = 7, [others[3]] = 2 })
    demoRow(others[2], { [others[1]] = 3 })
    demoRow(others[3], { [others[1]] = 5, [others[2]] = 1 })
    if not g.hevn[others[1]] then g.hevn[others[1]], g.hevnDemo[others[1]] = 3, true end
end

function Lugt.ClearDemo()
    local _, g = DB()
    for from, row in pairs(g.rows) do
        if type(row) == "table" and row.demo then g.rows[from] = nil end
    end
    for name in pairs(g.hevnDemo) do g.hevn[name] = nil end
    wipe(g.hevnDemo)
end

function Lugt.Reset()
    local _, g = DB()
    wipe(g.rows)
    wipe(g.t)
    wipe(g.hevn)
    wipe(g.hevnDemo)
    wipe(lastBy)
    pending = nil
end

-- Returnerer true, hvis kommandoen blev klaret her
function ns.LugtSlash(cmd, arg)
    if cmd ~= "lugt" and cmd ~= "lugtemeter" and cmd ~= "smell" then return false end
    for _, line in ipairs(Lugt.Summary()) do Print("|cffd9a05b" .. line .. "|r") end
    return true
end

-- =============================================================================
-- Hooks og events
-- =============================================================================
if hooksecurefunc then
    -- Én prut kan gå gennem begge (DoEmote kalder måske PerformEmote); GAP tager dubletten
    if DoEmote then pcall(hooksecurefunc, "DoEmote", function(...) Lugt.OnEmote(...) end) end
    if C_ChatInfo and C_ChatInfo.PerformEmote then
        pcall(hooksecurefunc, C_ChatInfo, "PerformEmote", function(...) Lugt.OnEmote(...) end)
    end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("CHAT_MSG_TEXT_EMOTE")
frame:SetScript("OnEvent", function(_, event, text, sender)
    if event == "CHAT_MSG_TEXT_EMOTE" then Lugt.OnTextEmote(text, sender) end
end)
