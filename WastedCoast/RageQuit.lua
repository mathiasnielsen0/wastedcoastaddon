local _, ns = ...
local L = ns.L

-- =============================================================================
-- Rage quit-tælleren (v0.38): logger du ud inden for 2 minutter efter at du døde, er det et rage quit
--   * Addonet husker dit seneste dødsfald. Ved logout (PLAYER_LOGOUT) ser det efter, om du døde
--     inden for de sidste 2 minutter, og gemmer i så fald et "ventende" rage quit i SavedVariables.
--   * Næste gang du logger ind, bliver det til et rigtigt rage quit: det gemmes, sendes til vennerne
--     (de online får en popup og en linje i chatten), og du selv får en venlig velkomst tilbage.
--     Beskeder kan ikke nå ud under selve logout, derfor sendes det først ved næste login.
--   * /reload tæller ikke: spillet fortæller ved PLAYER_ENTERING_WORLD, om det var en genindlæsning.
--   * Bus Knud-bonussen: Jeppe (Bus Knud) har rage quittet så mange gange, før tælleren fandtes, at han
--     starter med R.BONUS rage quits. De andre skal altså rage quitte mere end ham for at tage tronen.
--     Bonussen står i koden, sendes ikke og kan ikke gå tabt.
--   * /wc4ever ragequit viser tavlen, "ragequit test" viser popuppen, "ragequit fra/til" slår
--     popuppen fra eller til hos dig selv (rage quits tælles stadig).
--
-- Beskeder:
--   XQ;ven;tid;sekunder;karakter;level;dræber;zone;live
--     tid = logout-tidspunktet, sekunder = fra døden til logout, live = 1 lige efter login
--     (giver popup hos vennerne), 0 ved synk (kun tavlen).
-- db.ragequit = { log = { { id, friend, t, dt, char, level, killer, zone } }, pending = { ... } }
-- db.settings.ragequit = false: ingen popup, når en ven rage quitter
-- =============================================================================

local C = ns.core
local ROSTER, ROSTER_SET = C.ROSTER, C.ROSTER_SET
local Print, Name = C.Print, C.Name
local Plain = C.GAME.Plain

local R = {}
ns.RageQuit = R

R.WINDOW = 120     -- logger du ud senest så mange sekunder efter døden, er det et rage quit
R.BONUS = 50       -- Bus Knuds historiske rage quits fra før tælleren fandtes
R.ICON = "Interface\\Icons\\Spell_Shadow_UnholyFrenzy"
local LOG_MAX = 300

-- {N} = navnet, {K} = dræberen, {S} = sekunder
local LINES = ns.LT({
    "{N} døde til {K} og var logget ud {S} sekunder senere. Tastaturet overlevede. Måske.",
    "{N} tog en dyb indånding efter mødet med {K}. Den varede {S} sekunder, så var spillet lukket.",
    "{N} har forladt bygningen. {K} står stadig og griner.",
    "{N} \"skulle lige noget\" {S} sekunder efter at være død til {K}. Helt sikkert.",
    "Alt+F4 er også en evne. {N} brugte den {S} sekunder efter {K}.",
    "{N} smed headsettet {S} sekunder efter {K}. Naboerne hørte det.",
    "{K} 1, {N} 0. {N} valgte at gå hjem efter {S} sekunder.",
})
R.LINES = LINES

-- Til dig selv, når du logger ind igen
local WELCOME = ns.LT({
    "Velkommen tilbage. Vi så godt, at du rage quittede efter {K}. Det er noteret.",
    "Nå, er du faldet til ro? Dit rage quit efter {K} er sendt til hele banden.",
    "Du loggede ud {S} sekunder efter at være død til {K}. Banden er blevet informeret.",
})

local function DB()
    local db = WastedCoastDB
    db.ragequit = db.ragequit or {}
    db.ragequit.log = db.ragequit.log or {}
    return db, db.ragequit
end

local function Clean(s)
    return (tostring(s or ""):gsub("[;|]", ","))
end

local function Fill(line, name, killer, secs)
    local function esc(s) return (tostring(s):gsub("%%", "%%%%")) end
    return (line:gsub("{N}", esc(name)):gsub("{K}", esc(killer)):gsub("{S}", esc(secs)))
end

local function KillerText(e)
    if e.killer and e.killer ~= "" and e.killer ~= "Ukendt" then
        if e.killer == "Omgivelserne" then return L("tyngdekraften") end
        return e.killer
    end
    return L("en ukendt fjende")
end

function R.Text(idx, e)
    return Fill(LINES[idx] or LINES[1], Name(e.friend) or "?", KillerText(e), tostring(e.dt or "?"))
end

-- Er det Jeppe, også kendt som Bus Knud? (ID'et fra de oprindelige 8, eller det navn, han har valgt)
function R.IsBusKnud(friend)
    if friend == "Jeppe" then return true end
    local n = (Name(friend) or ""):lower()
    return n == "jeppe" or n:find("bus knud", 1, true) ~= nil or n:find("busknud", 1, true) ~= nil
end

function R.Bonus(friend)
    return R.IsBusKnud(friend) and R.BONUS or 0
end

local function ClassOf(friend)
    local best, lvl
    for _, c in pairs((WastedCoastDB.friends[friend] and WastedCoastDB.friends[friend].chars) or {}) do
        if c.class and (not lvl or (c.level or 0) > lvl) then best, lvl = c.class, c.level or 0 end
    end
    return best
end

-- =============================================================================
-- Tavlen
-- =============================================================================
-- Antal rage quits pr. ven (målt), siden et tidspunkt (nil = altid)
function R.Counts(since, noDemo)
    local _, r = DB()
    local n = {}
    for _, e in ipairs(r.log) do
        if ROSTER_SET[e.friend] and (not since or (e.t or 0) >= since) and not (noDemo and e.demo) then
            n[e.friend] = (n[e.friend] or 0) + 1
        end
    end
    return n
end

-- Tavlen: { { friend, total, measured, bonus, fastest, last } } sorteret efter total (bonus med)
function R.Board()
    local _, r = DB()
    local rows, by = {}, {}
    for _, f in ipairs(ROSTER) do
        by[f] = { friend = f, measured = 0, bonus = R.Bonus(f) }
        rows[#rows + 1] = by[f]
    end
    for _, e in ipairs(r.log) do
        local row = by[e.friend]
        if row then
            row.measured = row.measured + 1
            if e.dt and (not row.fastest or e.dt < row.fastest) then row.fastest = e.dt end
            if not row.last or (e.t or 0) > (row.last.t or 0) then row.last = e end
        end
    end
    for _, row in ipairs(rows) do row.total = row.measured + row.bonus end
    table.sort(rows, function(a, b)
        if a.total ~= b.total then return a.total > b.total end
        return (a.last and a.last.t or 0) > (b.last and b.last.t or 0)
    end)
    return rows
end

-- =============================================================================
-- Log
-- =============================================================================
local function Announce(e, live)
    local db = WastedCoastDB
    if e.friend == db.me then return end
    if not live then return end
    local text = R.Text(math.random(#LINES), e)
    if db.settings.announce then Print("|cffff6060" .. L("RAGE QUIT! ") .. "|r" .. text) end
    if db.settings.ragequit == false then return end
    local n = (R.Counts()[e.friend] or 0) + R.Bonus(e.friend)
    ns.Toast({ kind = "ragequit", head = L("RAGE QUIT"), title = string.format(L("%s rage quittede (nr. %d)"), Name(e.friend), n),
               text = text, icon = R.ICON, class = ClassOf(e.friend), friend = e.friend, dur = 7 })
end

-- Tilføjer et rage quit. Returnerer true, hvis det var nyt.
function R.Record(e, live)
    local _, r = DB()
    if not e or not e.id or not ROSTER_SET[e.friend] then return false end
    for _, old in ipairs(r.log) do
        if old.id == e.id then return false end
    end
    r.log[#r.log + 1] = e
    table.sort(r.log, function(a, b) return (a.t or 0) < (b.t or 0) end)
    while #r.log > LOG_MAX do table.remove(r.log, 1) end
    if not e.demo then Announce(e, live) end
    if ns.Bar and ns.Bar.MarkDirty then ns.Bar.MarkDirty() end
    if ns.RefreshUI then ns.RefreshUI() end
    return true
end

local function Serialize(e, live)
    return table.concat({ "XQ", e.friend, tostring(e.t or 0), tostring(e.dt or 0), Clean(e.char):sub(1, 40),
                          tostring(e.level or ""), Clean(e.killer):sub(1, 60), Clean(e.zone):sub(1, 40), live and "1" or "0" }, ";")
end

-- =============================================================================
-- Din egen død og logout
-- =============================================================================
local deadAt   -- time() for din seneste død i denne session (reserve, hvis dødsfaldet ikke blev gemt)

-- Dit seneste dødsfald: det, kernen har gemt (med dræber), ellers det, vi selv så
local function LastDeath(db)
    local best
    for i = #(db.events or {}), 1, -1 do
        local ev = db.events[i]
        if ev and not ev.demo and ev.friend == db.me and (not best or (ev.time or 0) > (best.time or 0)) then best = ev end
    end
    if deadAt and (not best or deadAt > (best.time or 0) + 30) then
        local ok, name = pcall(function() return Plain(UnitName("player")) end)
        return { time = deadAt, name = ok and name or nil }
    end
    return best
end

function R.OnDead()
    local now = time()
    -- Spillet kan sende PLAYER_DEAD igen (fx ved Release); den første tæller
    if deadAt and now - deadAt < R.WINDOW then return end
    deadAt = now
end

-- Ved logout (og /reload): døde du for nylig, gemmes et ventende rage quit
function R.OnLogout()
    local db = WastedCoastDB
    if not db or not db.me then return end
    local _, r = DB()
    local now = time()
    local ev = LastDeath(db)
    if not ev or not ev.time or now - ev.time < 0 or now - ev.time > R.WINDOW then return end
    local okL, lvl = pcall(function() return Plain(UnitLevel("player")) end)
    r.pending = {
        t = now, dt = now - ev.time, char = Clean(ev.name or ""), level = tonumber(ev.level) or (okL and tonumber(lvl)) or nil,
        killer = Clean(ev.killer or ""), zone = Clean(ev.zone or ""),
    }
end

-- Ved login: et ventende rage quit bliver til et rigtigt (medmindre det bare var /reload)
function R.OnEnterWorld(isLogin, isReload)
    local db = WastedCoastDB
    if not db then return end
    local _, r = DB()
    local p = r.pending
    if not p then return end
    -- Ældre klienter uden argumenterne: en genindlæsning tager kun få sekunder
    if isReload == nil and isLogin == nil then isReload = (time() - (p.t or 0)) < 15 end
    if isReload or not db.me then
        r.pending = nil
        return
    end
    r.pending = nil
    if type(p.t) ~= "number" or type(p.dt) ~= "number" then return end
    local e = { id = db.me .. "-" .. p.t, friend = db.me, t = p.t, dt = p.dt, char = p.char, level = p.level,
                killer = p.killer, zone = p.zone }
    if not R.Record(e) then return end
    C.Send(Serialize(e, true), true)
    local n = (R.Counts()[db.me] or 0) + R.Bonus(db.me)
    local line = Fill(WELCOME[math.random(#WELCOME)], Name(db.me) or "?", KillerText(e), tostring(e.dt))
    Print("|cffff6060" .. L("RAGE QUIT! ") .. "|r" .. line .. " " .. string.format(L("(rage quit nr. %d)"), n))
end

-- =============================================================================
-- Beskeder og synk
-- =============================================================================
function ns.HandleRageQuitMessage(t)
    local db = DB()
    local friend, at, dt = t[2], tonumber(t[3]), tonumber(t[4])
    if not ROSTER_SET[friend] or friend == db.me then return end
    if not at or at <= 0 or not dt or dt < 0 or dt > R.WINDOW + 5 then return end
    at, dt = math.floor(at), math.floor(dt)
    local e = { id = friend .. "-" .. at, friend = friend, t = math.min(at, time()), dt = dt,
                char = Clean(t[5] or ""):sub(1, 40), level = tonumber(t[6]),
                killer = Clean(t[7] or ""):sub(1, 60), zone = Clean(t[8] or ""):sub(1, 40) }
    if e.char == "" then e.char = nil end
    if e.killer == "" then e.killer = nil end
    if e.zone == "" then e.zone = nil end
    -- Popup kun for et frisk rage quit (sendt lige efter login, højst et døgn gammelt)
    R.Record(e, t[9] == "1" and time() - e.t < 86400)
end

-- Ved synk: dine egne rage quits (dubletter filtreres fra hos modtageren)
function R.SendLog()
    local db, r = DB()
    local sent = 0
    for i = #r.log, 1, -1 do
        local e = r.log[i]
        if not e.demo and e.friend == db.me then
            C.Send(Serialize(e, false))
            sent = sent + 1
            if sent >= 30 then break end
        end
    end
end

-- =============================================================================
-- Demo, nulstilling og kommandoer
-- =============================================================================
function R.MakeDemo()
    local db = DB()
    local others = {}
    for _, name in ipairs(ROSTER) do if name ~= db.me then others[#others + 1] = name end end
    if #others < 1 then return end
    local now = time()
    R.Record({ id = "demo-Q-1", friend = others[1], t = now - 3 * 3600, dt = 14, char = others[1], level = 27,
               killer = "Defias Pillager", zone = "Westfall", demo = true })
end

function R.ClearDemo()
    local _, r = DB()
    for i = #r.log, 1, -1 do
        if r.log[i].demo then table.remove(r.log, i) end
    end
end

function R.Reset()
    local _, r = DB()
    wipe(r.log)
    r.pending = nil
end

local function PrintBoard()
    local db = DB()
    Print(L("|cffff6060Rage quit-tavlen|r (logget ud inden for 2 minutter efter et dødsfald):"))
    for i, row in ipairs(R.Board()) do
        if row.total > 0 then
            local extra = {}
            if row.bonus > 0 then extra[#extra + 1] = string.format(L("heraf %d i Bus Knud-bonus"), row.bonus) end
            if row.fastest then extra[#extra + 1] = string.format(L("hurtigste %d sek."), row.fastest) end
            if row.last then extra[#extra + 1] = string.format(L("sidst efter %s"), KillerText(row.last)) end
            Print(string.format("%d. %s: %d%s", i, Name(row.friend) or "?", row.total,
                  #extra > 0 and (" (" .. table.concat(extra, ", ") .. ")") or ""))
        end
    end
    local any = false
    for _, row in ipairs(R.Board()) do if row.measured > 0 then any = true end end
    if not any then Print(L("Ingen har rage quittet, siden tælleren kom. Endnu.")) end
    if db.settings.ragequit == false then Print(L("Rage quit-popuppen er slået fra hos dig.")) end
end

-- Returnerer true, hvis kommandoen blev klaret her
function ns.RageQuitSlash(cmd, arg)
    if cmd ~= "ragequit" and cmd ~= "ragequits" and cmd ~= "rq" then return false end
    local db = DB()
    arg = (arg or ""):lower()
    if arg == "fra" or arg == "off" or arg == "til" or arg == "on" then
        if arg == "til" or arg == "on" then db.settings.ragequit = nil else db.settings.ragequit = false end
        Print(L("Rage quit-popup: ") .. ((db.settings.ragequit ~= false) and L("til") or L("fra")))
    elseif arg == "test" then
        -- Kun hos dig selv: intet sendes eller gemmes
        local e = { friend = db.me or "Jeppe", dt = 37, killer = "Hogger" }
        ns.Toast({ kind = "ragequit", head = L("RAGE QUIT"), title = string.format(L("%s rage quittede (nr. %d)"), Name(e.friend) or "?", 1),
                   text = R.Text(math.random(#LINES), e), icon = R.ICON, dur = 7, force = true })
    else
        PrintBoard()
    end
    return true
end

-- =============================================================================
-- Events
-- =============================================================================
do
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_DEAD")
    f:RegisterEvent("PLAYER_LOGOUT")
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    local first = true
    f:SetScript("OnEvent", function(_, event, a1, a2)
        if event == "PLAYER_DEAD" then
            R.OnDead()
        elseif event == "PLAYER_LOGOUT" then
            pcall(R.OnLogout)
        elseif event == "PLAYER_ENTERING_WORLD" and first then
            first = false
            local db = WastedCoastDB
            if not (db and db.ragequit and db.ragequit.pending) then return end
            -- Lidt senere, så gruppen og kanalerne er klar, før beskeden sendes
            local isLogin, isReload = a1, a2
            if C_Timer and C_Timer.After then
                C_Timer.After(8, function() R.OnEnterWorld(isLogin, isReload) end)
            else
                R.OnEnterWorld(isLogin, isReload)
            end
        end
    end)
end
