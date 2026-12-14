local _, ns = ...
local L = ns.L

-- =============================================================================
-- Anonym sladder (v0.41): skriv selv et rygte, der kommer i avisen uden dit navn
--   * /wc4ever rygte <tekst> (eller feltet under Sjov > Avisen) sender en kort besked til
--     vennerne. Den står i Wasted Coast Tidende under "Anonym sladder" og på skammenshat.dk,
--     men hverken avisen, hjemmesiden eller nogens SavedVariables gemmer, hvem der skrev den.
--   * Højst R.MAX_CHARS tegn og R.PER_DAY rygter pr. karakter pr. dag. Højst R.DAY_MAX rygter
--     om dagen i alt, så avisen ikke drukner.
--   * For at gøre det sværere at gætte afsenderen sendes rygtet først efter en tilfældig
--     pause (R.DELAY_MIN-R.DELAY_MAX sek.), og ved fuld synk sender alle venner døgnets rygter
--     videre, så en ven, der var offline, også får dem. (En ven, der læser de rå addon-
--     beskeder, kan stadig se, hvilken karakter der sendte den første gang.)
--   * Din egen tæller for i dag ligger i WastedCoastPrivat (pr. karakter), ikke i WastedCoastDB:
--     den fil sendes til hjemmesiden, og tælleren ville afsløre dig.
--   * /wc4ever rygte fra skjuler rygterne i din avis og i chatten (de bliver stadig gemt).
--
-- Besked:
--   XO;id;tid;tekst      id = tilfældigt hex-ID (ingen afsender), tekst uden ; og |
-- db.rygte = { list = { { id, t, text } } }   de seneste R.KEEP_DAYS dage, ældste først
-- db.settings.rygte = false: rygterne vises ikke hos dig
-- WastedCoastPrivat = { rygteDay = dato, rygteN = antal sendt den dag }  (pr. karakter, sendes ikke)
-- =============================================================================

local C = ns.core
local Print = C.Print

local R = {}
ns.Rygte = R

R.MIN_CHARS = 3
R.MAX_CHARS = 120     -- tegn, som man ser dem
R.MAX_BYTES = 230     -- æøå fylder to bytes; XO;id;tid; + 230 holder sig under 255
R.PER_DAY = 3         -- pr. karakter pr. dag
R.DAY_MAX = 12        -- rygter pr. dag i alt
R.KEEP_DAYS = 14
R.DELAY_MIN, R.DELAY_MAX = 20, 120
R.RELAY_AGE = 86400   -- så gamle rygter sendes videre ved fuld synk
R.NEWS_AGE = 3600     -- nyere end dette giver en linje i chatten, når det kommer ind

local function DB()
    local db = WastedCoastDB
    db.rygte = db.rygte or {}
    db.rygte.list = db.rygte.list or {}
    return db, db.rygte
end
R.DB = DB

local function Today(t) return date("%Y-%m-%d", t or time()) end

-- Din egen tæller (pr. karakter, kommer ikke med i filen til hjemmesiden)
local function Private()
    if type(WastedCoastPrivat) ~= "table" then WastedCoastPrivat = {} end
    local p = WastedCoastPrivat
    if p.rygteDay ~= Today() then p.rygteDay, p.rygteN = Today(), 0 end
    p.rygteN = tonumber(p.rygteN) or 0
    return p
end

function R.Left()
    return math.max(0, R.PER_DAY - Private().rygteN)
end

-- Antal tegn i en UTF-8-tekst
local function Chars(s) return #(s:gsub("[\128-\191]", "")) end
R.Chars = Chars

-- Kort til højst n bytes uden at klippe et æ, ø eller å over
local function Cut(s, n)
    if #s <= n then return s end
    local i = n
    while i > 0 do
        local b = s:byte(i + 1)
        if not b or b < 0x80 or b >= 0xC0 then break end
        i = i - 1
    end
    return s:sub(1, i)
end

-- Ingen ; (feltskel), ingen | (farvekoder og links), ingen styretegn, ét mellemrum ad gangen
-- (keep = true: kort ikke af, så R.Write kan sige, at teksten er for lang)
function R.CleanText(s, keep)
    if type(s) ~= "string" then return "" end
    s = s:gsub("|", "/"):gsub(";", ","):gsub("%c", " "):gsub("%s+", " ")
    s = s:match("^%s*(.-)%s*$") or ""
    return keep and s or Cut(s, R.MAX_BYTES)
end

local function NewId()
    return string.format("%04x%04x", math.random(0, 65535), math.random(0, 65535))
end

-- Tilføjer et rygte. Returnerer true, hvis det er nyt.
function R.Add(e)
    local _, g = DB()
    for _, o in ipairs(g.list) do if o.id == e.id then return false end end
    local day, n = Today(e.t), 0
    for _, o in ipairs(g.list) do if Today(o.t) == day then n = n + 1 end end
    if n >= R.DAY_MAX then return false end
    table.insert(g.list, { id = e.id, t = e.t, text = e.text })
    table.sort(g.list, function(a, b) if a.t ~= b.t then return a.t < b.t end return a.id < b.id end)
    local cut = time() - R.KEEP_DAYS * 86400
    while g.list[1] and (tonumber(g.list[1].t) or 0) < cut do table.remove(g.list, 1) end
    return true
end

local function Hidden() return WastedCoastDB.settings.rygte == false end

-- Rygterne fra et tidspunkt (fx dagens midnat), nyeste først. Tom, hvis man har slået dem fra.
function R.Since(since, now)
    local out = {}
    if Hidden() then return out end
    local _, g = DB()
    now = (now or time()) + 60
    for _, e in ipairs(g.list) do
        local t = tonumber(e.t)
        if t and t >= since and t <= now and type(e.text) == "string" and e.text ~= "" and not e.demo then
            out[#out + 1] = { t = t, text = e.text }
        end
    end
    table.sort(out, function(a, b) return a.t > b.t end)
    return out
end

local function Send(e)
    C.Send(table.concat({ "XO", e.id, tostring(e.t), C.Clean(e.text) }, ";"))
end

-- Skriv et rygte. Returnerer true, hvis det blev sendt.
function R.Write(text)
    local db = DB()
    if not db.me then
        Print(L("Du er ikke med i en gruppe endnu. Sladderen går kun til banden."))
        return false
    end
    text = R.CleanText(text, true)
    local n = Chars(text)
    if n < R.MIN_CHARS then
        Print(L("Skriv din sladder efter kommandoen, fx |cffffd100/wc4ever rygte Nick er bange for murlocs|r."))
        return false
    end
    if n > R.MAX_CHARS or #text > R.MAX_BYTES then
        Print(string.format(L("Sladderen er for lang: %d tegn (højst %d)."), n, R.MAX_CHARS))
        return false
    end
    local p = Private()
    if p.rygteN >= R.PER_DAY then
        Print(string.format(L("Du har brugt dine %d rygter i dag. Prøv igen i morgen."), R.PER_DAY))
        return false
    end
    local e = { id = NewId(), t = time(), text = text }
    if not R.Add(e) then
        Print(L("Avisen er fuld af sladder i dag. Prøv igen i morgen."))
        return false
    end
    p.rygteN = p.rygteN + 1
    -- En tilfældig pause, så rygtet ikke dukker op i samme sekund, som du trykker
    C_Timer.After(R.DELAY_MIN + math.random() * (R.DELAY_MAX - R.DELAY_MIN), function() Send(e) end)
    Print("|cffd9a05b" .. L("Din sladder står anonymt i dagens avis. Vennerne får den om lidt, uden dit navn.") .. "|r "
        .. string.format(L("(%d tilbage i dag)"), R.Left()))
    if ns.RefreshUI then ns.RefreshUI() end
    return true
end

-- Ved fuld synk: døgnets rygter (alle, ikke kun dine) sendes videre
function R.SendRecent()
    local db, g = DB()
    if not db.me then return end
    local since = time() - R.RELAY_AGE
    for _, e in ipairs(g.list) do
        if not e.demo and (tonumber(e.t) or 0) >= since and type(e.text) == "string" and e.text ~= "" then Send(e) end
    end
end

function ns.HandleRygteMessage(t)
    local db = DB()
    if not db.me then return end
    local id, at = t[2], tonumber(t[3])
    if type(id) ~= "string" or #id < 4 or #id > 16 or not id:match("^%x+$") then return end
    if not at or at ~= math.floor(at) then return end
    local now = time()
    if at > now + 600 or at < now - R.KEEP_DAYS * 86400 then return end
    local text = R.CleanText(t[4])
    if Chars(text) < 1 then return end
    if Chars(text) > R.MAX_CHARS then return end
    at = math.min(at, now)
    if R.Add({ id = id, t = at, text = text }) then
        if not Hidden() and at >= now - R.NEWS_AGE then
            Print("|cffd9a05b" .. L("Nyt anonymt rygte i avisen:") .. "|r »" .. text .. "«")
        end
        if ns.RefreshUI then ns.RefreshUI() end
    end
end

function R.Reset()
    local _, g = DB()
    wipe(g.list)
end

-- Returnerer true, hvis kommandoen blev klaret her
function ns.RygteSlash(cmd, arg)
    if cmd ~= "rygte" and cmd ~= "anonym" and cmd ~= "rumor" and cmd ~= "rumour" then return false end
    local db = DB()
    arg = arg or ""
    if arg == "fra" or arg == "off" then
        db.settings.rygte = false
        Print(L("Anonym sladder: skjult. Du ser ikke rygterne i avisen eller chatten. |cffffd100/wc4ever rygte til|r viser dem igen."))
        return true
    elseif arg == "til" or arg == "on" then
        db.settings.rygte = nil
        Print(L("Anonym sladder: vises igen."))
        return true
    end
    -- Kernen gør kommandoen til små bogstaver; selve teksten tages fra det, der blev skrevet
    local raw = type(ns.slashInput) == "string" and ns.slashInput:match("^%s*%S+%s*(.-)%s*$") or arg
    if raw ~= "" then
        R.Write(raw)
        return true
    end
    local list = R.Since((ns.Avis and ns.Avis.Midnight) and ns.Avis.Midnight() or (time() - 86400))
    Print("|cffd9a05b" .. L("Anonym sladder") .. ":|r " .. string.format(L("skriv |cffffd100/wc4ever rygte <tekst>|r (højst %d tegn). Du har %d tilbage i dag."), R.MAX_CHARS, R.Left()))
    for i, e in ipairs(list) do
        if i > 5 then break end
        Print("  »" .. e.text .. "« |cff9aa0a6" .. date(L("%H.%M"), e.t) .. "|r")
    end
    return true
end
