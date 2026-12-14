local _, ns = ...
local L = ns.L

-- =============================================================================
-- Guld-børsen (v0.40): hvor kommer guldet fra, og hvor bliver det af?
--   * Hver ven måler sine egne pengebevægelser: hver gang guldet ændrer sig (PLAYER_MONEY),
--     sorteres ændringen efter, hvad du havde gang i lige da: en vendor, en trainer, et fly,
--     auktionshuset, posten, en handel, guild banken, loot eller en quest. Resten er "andet".
--   * Indtægter: loot, quest, salg hos vendor, auktionshuset (penge fra AH i posten), post,
--     handel, guild bank og andet. Udgifter: repair, køb hos vendor, træning, fly, auktionshuset
--     (depositum og bud), post (porto og COD), handel, guild bank og andet.
--   * Pengene lægges sammen i alt og pr. dag (dansk tid, som Spilletid.lua). Den største
--     enkelte indtægt og udgift huskes også.
--   * Tallene sendes ved synk og 30 sekunder efter en ændring. Den nyeste udgave fra vennen
--     vinder (som Bank.lua). Dagene vokser kun, så det største tal vinder.
--   * skammenshat.dk viser det hele på /boers sammen med guldgrafen (db.goldChar).
--
-- Beskeder (beløb i sølv, så de kan være i 255 tegn):
--   XB;ven;t;since;ind1,ind2,...;ud1,ud2,...;størsteInd;størsteUd
--      ind/ud = beløbene i rækkefølgen fra IN_CATS / OUT_CATS. Nye kategorier lægges sidst.
--      størsteInd/Ud = "sølv:kategori:tid" eller tom
--   XC;ven;dag=ind:ud,dag=ind:ud,...   (dag = dagnummer i dansk tid, beløb i sølv)
--
-- db.boers[ven] = { t, since, n, i = { [kategori] = kobber }, o = { [kategori] = kobber },
--                   bi = { v, k, t }, bo = { v, k, t }, demo }
-- db.boersDay[ven][dag] = { i, o }   (kobber)
-- =============================================================================

local C = ns.core
local ROSTER, ROSTER_SET = C.ROSTER, C.ROSTER_SET
local Name = C.Name
local floor = math.floor

local B = {}
ns.Boers = B

B.IN_CATS = { "loot", "quest", "sell", "ah", "mail", "trade", "gbank", "other" }
B.OUT_CATS = { "repair", "buy", "train", "taxi", "ah", "mail", "trade", "gbank", "other" }
B.CAT_NAMES = ns.LT({
    i = { loot = "Loot", quest = "Quests", sell = "Solgt hos vendor", ah = "Auktionshuset", mail = "Post",
          trade = "Handel", gbank = "Guild bank", other = "Andet" },
    o = { repair = "Repair", buy = "Købt hos vendor", train = "Træning", taxi = "Fly", ah = "Auktionshuset",
          mail = "Post og COD", trade = "Handel", gbank = "Guild bank", other = "Andet" },
})
B.KEEP_DAYS = 120       -- så mange dage gemmes
B.SYNC_DAYS = 30        -- dage, der sendes ved den fulde synk
B.MAX = 1e13            -- højere beløb er en ødelagt besked (en milliard guld)

local function DB()
    local db = WastedCoastDB
    db.boers = db.boers or {}
    db.boersDay = db.boersDay or {}
    return db
end

local function Day(t)
    if ns.PlayedDays and ns.PlayedDays.Day then return ns.PlayedDays.Day(t) end
    return floor(((t or time()) + 3600) / 86400)
end
B.Day = Day

local function NewEntry(now)
    return { t = 0, since = now or time(), n = 0, i = {}, o = {} }
end

local function Mine()
    local db = DB()
    if not db.me or not ROSTER_SET[db.me] then return nil end
    local e = db.boers[db.me]
    if not e or e.demo then
        e = NewEntry()
        db.boers[db.me] = e
    end
    e.i, e.o = e.i or {}, e.o or {}
    return e, db
end

-- =============================================================================
-- Måling: hvad lavede du, da guldet ændrede sig?
-- =============================================================================
local ctx = {}      -- vindue -> { open = bool, at = GetTime() da det lukkede }
local marks = {}    -- engangs-tegn (repair, quest, taxi, post fra AH ...) -> GetTime()
local lastMoney
B.ctx, B.marks = ctx, marks

local function Open(k) ctx[k] = { open = true } end
local function Close(k)
    local c = ctx[k]
    if c and c.open then c.open, c.at = false, GetTime() end
end
local function Active(k, grace)
    local c = ctx[k]
    if not c then return false end
    return c.open or (GetTime() - (c.at or -1000)) < (grace or 3)
end
local function Recent(k, s)
    return marks[k] ~= nil and (GetTime() - marks[k]) < (s or 2)
end
local function Mark(k) marks[k] = GetTime() end
B.Mark, B.Open, B.Close = Mark, Open, Close

function B.Classify(delta)
    if delta > 0 then
        if Recent("quest", 3) then return "quest" end
        if Active("trade") then return "trade" end
        if Recent("mailah", 3) then return "ah" end
        if Recent("mailmoney", 3) or Active("mail") then return "mail" end
        if Active("ah") then return "ah" end
        if Active("gbank") then return "gbank" end
        if Active("merchant") then return "sell" end
        if Recent("lootmoney", 3) or Active("loot") then return "loot" end
        if Active("quest") then return "quest" end
        return "other"
    end
    if Recent("repair", 2) or (Active("merchant") and InRepairMode and InRepairMode()) then return "repair" end
    if Active("trade") then return "trade" end
    if Active("ah") then return "ah" end
    if Active("mail") then return "mail" end
    if Active("gbank") then return "gbank" end
    if Active("trainer") then return "train" end
    if Recent("taxi", 5) or Active("taxi", 5) then return "taxi" end
    if Active("merchant") then return "buy" end
    return "other"
end

local sendPending = false
local function ScheduleSend()
    if sendPending then return end
    sendPending = true
    C_Timer.After(30, function()
        sendPending = false
        B.Send(true)
    end)
end

-- Lægger en bevægelse til (dir = "i" eller "o", beløbet i kobber og positivt)
function B.Record(dir, cat, copper, now)
    copper = floor(tonumber(copper) or 0)
    if copper <= 0 or copper > B.MAX then return end
    local e, db = Mine()
    if not e then return end
    now = now or time()
    local t = e[dir]
    t[cat] = (t[cat] or 0) + copper
    e.n = (e.n or 0) + 1
    e.t = now
    local big = (dir == "i") and "bi" or "bo"
    if not e[big] or copper > (e[big].v or 0) then e[big] = { v = copper, k = cat, t = now } end
    local d = Day(now)
    local mine = db.boersDay[db.me] or {}
    db.boersDay[db.me] = mine
    local row = mine[d] or { i = 0, o = 0 }
    mine[d] = row
    row[dir] = (row[dir] or 0) + copper
    ScheduleSend()
    if ns.RefreshUI then ns.RefreshUI() end
end

local function Money()
    local m = GetMoney and GetMoney()
    if C.GAME and C.GAME.Plain then m = C.GAME.Plain(m) end
    return tonumber(m)
end

function B.OnMoney()
    local money = Money()
    if not money then return end
    local prev = lastMoney
    if not prev then lastMoney = money; return end
    local delta = money - prev
    if delta == 0 then return end
    -- 0 uden noget åbent er spillets svar under logout/loading, ikke ægte guld: vent på det næste beløb
    if money == 0 and B.Classify(delta) == "other" then return end
    lastMoney = money
    if delta > 0 then
        B.Record("i", B.Classify(delta), delta)
    else
        B.Record("o", B.Classify(delta), -delta)
    end
end

function B.ResetMoney() lastMoney = Money() end

-- Spillets egne knapper (og andre addons) kalder disse, så vi lytter med
if hooksecurefunc then
    local function Hook(name, f)
        if _G[name] then pcall(hooksecurefunc, name, f) end
    end
    Hook("RepairAllItems", function() Mark("repair") end)
    Hook("TakeTaxiNode", function() Mark("taxi") end)
    local function MailTake(i)
        local ok, kind = pcall(function() return GetInboxInvoiceInfo and GetInboxInvoiceInfo(i) end)
        if ok and kind == "seller" then Mark("mailah") else Mark("mailmoney") end
    end
    Hook("TakeInboxMoney", MailTake)
    Hook("AutoLootMailItem", MailTake)
end

-- Vinduer på den moderne motor (Forever), hvor de gamle åbne/luk-events er væk
local INTERACT = {}
do
    local E = Enum and Enum.PlayerInteractionType or {}
    local function Map(key, fallback, ctxName) INTERACT[E[key] or fallback] = ctxName end
    Map("TradePartner", 1, "trade")
    Map("Merchant", 5, "merchant")
    Map("TaxiNode", 6, "taxi")
    Map("Trainer", 7, "trainer")
    Map("GuildBanker", 10, "gbank")
    Map("MailInfo", 17, "mail")
    Map("Auctioneer", 21, "ah")
end

local OPEN_EVENTS = {
    MERCHANT_SHOW = "merchant", TRAINER_SHOW = "trainer", TAXIMAP_OPENED = "taxi", AUCTION_HOUSE_SHOW = "ah",
    MAIL_SHOW = "mail", TRADE_SHOW = "trade", GUILDBANKFRAME_OPENED = "gbank", LOOT_OPENED = "loot", QUEST_COMPLETE = "quest",
}
local CLOSE_EVENTS = {
    MERCHANT_CLOSED = "merchant", TRAINER_CLOSED = "trainer", TAXIMAP_CLOSED = "taxi", AUCTION_HOUSE_CLOSED = "ah",
    MAIL_CLOSED = "mail", TRADE_CLOSED = "trade", GUILDBANKFRAME_CLOSED = "gbank", LOOT_CLOSED = "loot", QUEST_FINISHED = "quest",
}

local frame = CreateFrame("Frame")
B.frame = frame
local events = { "PLAYER_MONEY", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "CHAT_MSG_MONEY", "QUEST_TURNED_IN",
                 "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" }
for ev in pairs(OPEN_EVENTS) do events[#events + 1] = ev end
for ev in pairs(CLOSE_EVENTS) do events[#events + 1] = ev end
for _, ev in ipairs(events) do pcall(frame.RegisterEvent, frame, ev) end
frame:SetScript("OnEvent", function(_, event, arg)
    if not WastedCoastDB then return end
    if event == "PLAYER_MONEY" then
        B.OnMoney()
    elseif event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
        lastMoney = Money()
        if event == "PLAYER_LOGIN" then B.Trim() end
    elseif event == "CHAT_MSG_MONEY" then
        Mark("lootmoney")
    elseif event == "QUEST_TURNED_IN" then
        Mark("quest")
    elseif OPEN_EVENTS[event] then
        Open(OPEN_EVENTS[event])
    elseif CLOSE_EVENTS[event] then
        Close(CLOSE_EVENTS[event])
    elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
        if INTERACT[arg] then Open(INTERACT[arg]) end
    elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
        if INTERACT[arg] then Close(INTERACT[arg]) end
    end
end)

-- =============================================================================
-- Tal til siden, sladderen og /wc4ever børs
-- =============================================================================
local function Sum(t)
    local s = 0
    for _, v in pairs(t or {}) do s = s + (tonumber(v) or 0) end
    return s
end

-- Vennens tal: ind, ud, netto, største kategori ind/ud og guld pr. time (spilletid målt pr. dag)
function B.Stats(friend)
    local db = DB()
    local e = db.boers[friend]
    if not e then return nil end
    local s = { e = e, inc = Sum(e.i), out = Sum(e.o) }
    s.net = s.inc - s.out
    s.any = (s.inc + s.out) > 0
    for _, dir in ipairs({ "i", "o" }) do
        local best, v = nil, 0
        for k, x in pairs(e[dir] or {}) do
            if x > v or (x == v and best and k < best) then best, v = k, x end
        end
        s["top" .. dir], s["top" .. dir .. "v"] = best, v
    end
    -- Timer spillet siden målingen begyndte (Spilletid.lua's dage)
    local secs = 0
    local days = ns.PlayedDays and ns.PlayedDays.Days and ns.PlayedDays.Days(friend)
    if days then
        local first = Day(e.since or time())
        for d, v in pairs(days) do
            if type(d) == "number" and d >= first then secs = secs + v end
        end
    end
    s.hours = secs / 3600
    s.perHour = s.hours >= 1 and s.inc / s.hours or nil
    -- Bedste og værste dag (netto)
    local best, worst
    for d, row in pairs(db.boersDay[friend] or {}) do
        local net = (row.i or 0) - (row.o or 0)
        if not best or net > best.net then best = { day = d, net = net } end
        if not worst or net < worst.net then worst = { day = d, net = net } end
    end
    s.bestDay, s.worstDay = best, worst
    return s
end

function B.CatName(dir, k)
    return (B.CAT_NAMES[dir] and B.CAT_NAMES[dir][k]) or k
end

-- =============================================================================
-- Netværk
-- =============================================================================
local function Silver(c) return floor((c or 0) / 100) end

local function BigText(b)
    if type(b) ~= "table" or not b.v then return "" end
    return Silver(b.v) .. ":" .. tostring(b.k or "other") .. ":" .. floor(b.t or 0)
end

function B.Serialize(friend)
    local e = DB().boers[friend]
    if not e then return nil end
    local ins, outs = {}, {}
    for i, k in ipairs(B.IN_CATS) do ins[i] = Silver(e.i and e.i[k]) end
    for i, k in ipairs(B.OUT_CATS) do outs[i] = Silver(e.o and e.o[k]) end
    local head = string.format("XB;%s;%d;%d;%s;%s", friend, floor(e.t or 0), floor(e.since or 0),
        table.concat(ins, ","), table.concat(outs, ","))
    local msg = head .. ";" .. BigText(e.bi) .. ";" .. BigText(e.bo)
    if #msg > 255 then msg = head .. ";;" end   -- kæmpebeløb: de største handler må vente
    return msg
end

local function SendDays(fromDay)
    local db = DB()
    local me = db.me
    local r = me and db.boersDay[me]
    if not r then return end
    local days = {}
    for d in pairs(r) do
        if type(d) == "number" and d >= fromDay then days[#days + 1] = d end
    end
    table.sort(days)
    local head = "XC;" .. me .. ";"
    local parts, len = {}, #head
    local function flush()
        if #parts > 0 then C.Send(head .. table.concat(parts, ",")) end
        parts, len = {}, #head
    end
    for _, d in ipairs(days) do
        local item = string.format("%d=%d:%d", d, Silver(r[d].i), Silver(r[d].o))
        if #parts > 0 and len + 1 + #item > 250 then flush() end
        len = len + (#parts > 0 and 1 or 0) + #item
        parts[#parts + 1] = item
    end
    flush()
end

-- Ved synk (light = kun i går og i dag)
function B.Send(light)
    local db = DB()
    local e = db.me and db.boers[db.me]
    if not e or e.demo or not e.t or e.t == 0 then return end
    local msg = B.Serialize(db.me)
    if msg and #msg <= 255 then C.Send(msg) end
    SendDays(Day() - (light and 1 or (B.SYNC_DAYS - 1)))
end
ns.SendBoers = B.Send

local function Amount(s)
    local v = tonumber(s)
    if not v or v ~= v or v < 0 or v * 100 > B.MAX then return nil end
    return floor(v) * 100
end

local function ParseBig(s, cats)
    local v, k, t = (s or ""):match("^(%d+):(%a+):(%d+)$")
    v = Amount(v)
    if not v or not cats[k] then return nil end
    return { v = v, k = k, t = tonumber(t) }
end

local IN_SET, OUT_SET = {}, {}
for _, k in ipairs(B.IN_CATS) do IN_SET[k] = true end
for _, k in ipairs(B.OUT_CATS) do OUT_SET[k] = true end

local function ParseList(s, cats)
    if type(s) ~= "string" then return nil end
    local out, i = {}, 0
    for part in (s .. ","):gmatch("([^,]*),") do
        i = i + 1
        local k = cats[i]
        if k then   -- ukendte, nyere kategorier springes over
            local v = Amount(part)
            if not v then return nil end
            if v > 0 then out[k] = v end
        end
    end
    return out
end

function B.OnTotals(t)
    local db = DB()
    local friend, at, since = t[2], tonumber(t[3]), tonumber(t[4])
    if not ROSTER_SET[friend] or friend == db.me or not at or at <= 0 then return end
    local old = db.boers[friend]
    if old and not old.demo and at <= (old.t or 0) then return end
    local i, o = ParseList(t[5], B.IN_CATS), ParseList(t[6], B.OUT_CATS)
    if not i or not o then return end
    db.boers[friend] = { t = at, since = (since and since > 0) and since or at, i = i, o = o,
                         bi = ParseBig(t[7], IN_SET), bo = ParseBig(t[8], OUT_SET), n = old and not old.demo and old.n or nil }
    if ns.RefreshUI then ns.RefreshUI() end
end

function B.OnDays(t)
    local db = DB()
    local friend, list = t[2], t[3]
    if not ROSTER_SET[friend] or friend == db.me or type(list) ~= "string" then return end
    local today = Day()
    local r = db.boersDay[friend] or {}
    local changed = false
    for ds, is, os in list:gmatch("(%d+)=(%d+):(%d+)") do
        local d, iv, ov = tonumber(ds), Amount(is), Amount(os)
        if d and iv and ov and d <= today + 1 and d >= today - B.KEEP_DAYS then
            local row = r[d]
            if not row or row.demo then row = { i = 0, o = 0 }; r[d] = row end
            if iv > row.i then row.i, changed = iv, true end
            if ov > row.o then row.o, changed = ov, true end
        end
    end
    if next(r) then db.boersDay[friend] = r end
    if changed and ns.RefreshUI then ns.RefreshUI() end
end

function ns.HandleBoersMessage(kind, t)
    if kind == "XB" then B.OnTotals(t) elseif kind == "XC" then B.OnDays(t) end
end

-- Gamle dage ud
function B.Trim(now)
    local db = DB()
    local oldest = Day(now or time()) - B.KEEP_DAYS
    for friend, days in pairs(db.boersDay) do
        for d in pairs(days) do
            if type(d) ~= "number" or d < oldest then days[d] = nil end
        end
        if not next(days) then db.boersDay[friend] = nil end
    end
end

-- =============================================================================
-- Demo, nulstilling og kommando
-- =============================================================================
function B.MakeDemo()
    local db = DB()
    local now, today = time(), Day()
    local g = 10000
    for _, name in ipairs(ROSTER) do
        if name ~= db.me and not db.boers[name] then
            local e = { demo = true, t = now - math.random(60, 90000), since = now - 30 * 86400, i = {}, o = {} }
            for _, k in ipairs(B.IN_CATS) do if math.random() < 0.8 then e.i[k] = math.random(1, 900) * g end end
            for _, k in ipairs(B.OUT_CATS) do if math.random() < 0.8 then e.o[k] = math.random(1, 600) * g end end
            e.bi = { v = math.random(50, 900) * g, k = "ah", t = now - math.random(3600, 900000) }
            e.bo = { v = math.random(50, 600) * g, k = "train", t = now - math.random(3600, 900000) }
            db.boers[name] = e
            local days = {}
            for d = today - 13, today do
                if math.random() < 0.7 then days[d] = { i = math.random(0, 200) * g, o = math.random(0, 150) * g, demo = true } end
            end
            db.boersDay[name] = days
        end
    end
end

function B.ClearDemo()
    local db = DB()
    for friend, e in pairs(db.boers) do
        if e.demo then db.boers[friend] = nil end
    end
    for friend, days in pairs(db.boersDay) do
        for d, row in pairs(days) do
            if row.demo then days[d] = nil end
        end
        if not next(days) then db.boersDay[friend] = nil end
    end
end

function B.Reset()
    local db = DB()
    wipe(db.boers)
    wipe(db.boersDay)
end

local function Gold(c) return (ns.BankMoney and ns.BankMoney(c)) or C.FormatGold(c) end
B.Gold = Gold

function ns.BoersSlash(cmd)
    if cmd ~= "børs" and cmd ~= "boers" and cmd ~= "bors" and cmd ~= "market" then return false end
    local list = {}
    for _, name in ipairs(ROSTER) do
        local s = B.Stats(name)
        if s and s.any then list[#list + 1] = { name = name, s = s } end
    end
    table.sort(list, function(a, b)
        if a.s.net ~= b.s.net then return a.s.net > b.s.net end
        return a.name < b.name
    end)
    C.Print(L("|cffffd100Guld-børsen|r (tjent - brugt = netto):"))
    for i, x in ipairs(list) do
        print(string.format(L("  %d. %s: +%s / -%s = %s"), i, Name(x.name), Gold(x.s.inc), Gold(x.s.out),
            (x.s.net >= 0 and "+" or "") .. Gold(x.s.net)))
    end
    if #list == 0 then print(L("  Ingen målinger endnu. Guld-børsen tæller, når guldet ændrer sig.")) end
    return true
end

-- =============================================================================
-- UI: side 22 - Guld-børsen (under Loot)
-- =============================================================================
local Txt, MakeBox, Field, MakeButton = C.Txt, C.MakeBox, C.Field, C.MakeButton
local COL_PANEL, COL_BORDER, COL_GOLD, COL_BTN, COL_SELECT = C.COL_PANEL, C.COL_BORDER, C.COL_GOLD, C.COL_BTN, C.COL_SELECT
local ui = {}
B.ui = ui

local SORTS = ns.LT({
    { key = "inc", label = "Tjent" },
    { key = "out", label = "Brugt" },
    { key = "net", label = "Netto" },
})

local COLS = ns.LT({
    { x = 4,   w = 18, j = "CENTER", label = "#" },
    { x = 24,  w = 86, j = "LEFT",   label = "Ven" },
    { x = 112, w = 74, j = "RIGHT",  label = "Tjent" },
    { x = 190, w = 74, j = "RIGHT",  label = "Brugt" },
    { x = 268, w = 70, j = "RIGHT",  label = "Netto" },
})

local function Line(label, value, r, g, b)
    GameTooltip:AddDoubleLine(label, value, 0.8, 0.8, 0.8, r or 1, g or 1, b or 1)
end

local function Tooltip(d)
    GameTooltip:AddLine(Name(d.name), 1, 1, 1)
    local s = d.s
    if not s or not s.any then
        GameTooltip:AddLine(L("Ingen målinger endnu"), 0.6, 0.6, 0.66)
        return
    end
    GameTooltip:AddLine(L("Indtægter"), COL_GOLD[1], COL_GOLD[2], COL_GOLD[3])
    for _, k in ipairs(B.IN_CATS) do
        local v = s.e.i[k]
        if v and v > 0 then Line(B.CatName("i", k), "+" .. Gold(v), 0.4, 0.9, 0.5) end
    end
    GameTooltip:AddLine(L("Udgifter"), COL_GOLD[1], COL_GOLD[2], COL_GOLD[3])
    for _, k in ipairs(B.OUT_CATS) do
        local v = s.e.o[k]
        if v and v > 0 then Line(B.CatName("o", k), "-" .. Gold(v), 1, 0.45, 0.45) end
    end
    GameTooltip:AddLine(" ")
    if s.perHour then Line(L("Tjent pr. time"), Gold(s.perHour)) end
    if s.e.bi then Line(L("Største indtægt"), Gold(s.e.bi.v) .. " (" .. B.CatName("i", s.e.bi.k) .. ")") end
    if s.e.bo then Line(L("Største udgift"), Gold(s.e.bo.v) .. " (" .. B.CatName("o", s.e.bo.k) .. ")") end
    GameTooltip:AddLine(L("Målt siden ") .. date("%d/%m/%Y", s.e.since or time()) .. ".", 0.5, 0.5, 0.56, true)
end

local function Header(box, text, sub)
    local h = Txt(box, "GameFontNormalLarge")
    h:SetPoint("TOPLEFT", box, "TOPLEFT", 12, -10)
    h:SetText(text)
    h:SetTextColor(COL_GOLD[1], COL_GOLD[2], COL_GOLD[3])
    if sub then
        local s = Txt(box, "GameFontHighlightSmall")
        s:SetPoint("LEFT", h, "RIGHT", 8, -1)
        s:SetTextColor(0.5, 0.5, 0.56)
        s:SetText(sub)
    end
    return h
end

local function BuildPage(page)
    ns.boersSort = ns.boersSort or "net"
    local left = MakeBox("Frame", page, COL_PANEL, COL_BORDER)
    left:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
    left:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 0, 0)
    left:SetWidth(362)
    Header(left, L("Guld-børsen"))
    ui.sortBtns = {}
    for i = #SORTS, 1, -1 do
        local s = SORTS[i]
        local b = MakeButton(left, 52, 20, s.label, function()
            ns.boersSort = s.key
            ns.RefreshUI()
        end)
        b.text:SetFontObject(GameFontHighlightSmall)
        b:SetPoint("TOPRIGHT", left, "TOPRIGHT", -10 - (#SORTS - i) * 56, -9)
        b.key = s.key
        ui.sortBtns[i] = b
    end
    for _, c in ipairs(COLS) do
        local fs = Txt(left, "GameFontHighlightSmall")
        fs:SetPoint("TOPLEFT", left, "TOPLEFT", 10 + c.x, -38)
        fs:SetWidth(c.w)
        fs:SetJustifyH(c.j)
        fs:SetTextColor(0.5, 0.5, 0.56)
        fs:SetText(c.label)
    end
    ui.rows = {}
    for i = 1, ns.MAX_MEMBERS do
        local row = MakeBox("Button", left, COL_BTN, COL_BORDER)
        row:SetSize(342, 24)
        row:SetPoint("TOPLEFT", left, "TOPLEFT", 10, -(54 + (i - 1) * 27))
        row.f = {}
        for k, c in ipairs(COLS) do
            row.f[k] = Field(row, c.x, c.w, c.j, k == 2 and "GameFontNormal" or "GameFontHighlight")
        end
        row:SetScript("OnEnter", function(self)
            self:SetBackdropBorderColor(COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 1)
            if not self.data then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            Tooltip(self.data)
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function(self)
            self:SetBackdropBorderColor(COL_BORDER[1], COL_BORDER[2], COL_BORDER[3], 1)
            GameTooltip:Hide()
        end)
        ui.rows[i] = row
    end
    local note = Txt(left, "GameFontHighlightSmall")
    note:SetPoint("BOTTOMLEFT", left, "BOTTOMLEFT", 12, 10)
    note:SetWidth(338)
    note:SetTextColor(0.5, 0.5, 0.56)
    note:SetText(L("Hver ven måler sine egne indtægter og udgifter, fra den version der har Guld-børsen. Hold musen over en ven for kategorierne."))

    local right = MakeBox("Frame", page, COL_PANEL, COL_BORDER)
    right:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, 0)
    right:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", 0, 0)
    right:SetWidth(362)
    Header(right, L("Børsnyt"), L("hvor bliver guldet af?"))
    ui.facts = Txt(right, "GameFontHighlight")
    ui.facts:SetPoint("TOPLEFT", right, "TOPLEFT", 12, -40)
    ui.facts:SetWidth(338)
    ui.facts:SetJustifyH("LEFT")
    ui.facts:SetSpacing(4)
    ui.facts:SetWordWrap(true)
    local n2 = Txt(right, "GameFontHighlightSmall")
    n2:SetPoint("BOTTOMLEFT", right, "BOTTOMLEFT", 12, 10)
    n2:SetWidth(338)
    n2:SetTextColor(0.5, 0.5, 0.56)
    n2:SetText(L("Endnu mere statistik på skammenshat.dk/boers."))
end

local function RefreshPage()
    if not ui.rows then return end
    local db = DB()
    local classOf = {}
    for _, s in ipairs(C.BuildStats()) do classOf[s.name] = s.class end
    local function Colored(name) return C.ColorName(name, classOf[name]) end
    for _, b in ipairs(ui.sortBtns) do
        local c = (b.key == ns.boersSort) and COL_SELECT or COL_BTN
        b:SetBackdropColor(c[1], c[2], c[3], 1)
    end
    local list = {}
    for _, name in ipairs(ROSTER) do list[#list + 1] = { name = name, s = B.Stats(name) } end
    local key = ns.boersSort or "net"
    table.sort(list, function(a, b)
        local aa, ba = (a.s and a.s.any) and true or false, (b.s and b.s.any) and true or false
        if aa ~= ba then return aa end
        local av, bv = aa and a.s[key] or 0, ba and b.s[key] or 0
        if av ~= bv then return av > bv end
        return a.name < b.name
    end)
    ns.ShowFirst(ui.rows, #list)
    for i, d in ipairs(list) do
        local row, s = ui.rows[i], d.s
        local any = s and s.any
        row.data = d
        local r, g, b = C.ClassColor(classOf[d.name])
        row.f[1]:SetText(any and tostring(i) or "-")
        row.f[2]:SetText(Name(d.name) .. (d.name == db.me and L(" (dig)") or ""))
        row.f[2]:SetTextColor(r, g, b)
        row.f[3]:SetText(any and ("|cff66e080+" .. Gold(s.inc) .. "|r") or "-")
        row.f[4]:SetText(any and ("|cffff7070-" .. Gold(s.out) .. "|r") or "-")
        if any then
            local col = s.net > 0 and "66e080" or (s.net < 0 and "ff7070" or "cccccc")
            row.f[5]:SetText("|cff" .. col .. (s.net > 0 and "+" or "") .. Gold(s.net) .. "|r")
        else
            row.f[5]:SetText("-")
        end
        if i == 1 and any then
            row:SetBackdropColor(0.20, 0.17, 0.06, 1)
        elseif d.name == db.me then
            row:SetBackdropColor(0.13, 0.17, 0.26, 1)
        else
            row:SetBackdropColor(COL_BTN[1], COL_BTN[2], COL_BTN[3], 1)
        end
    end

    -- Børsnyt: bandens kategorier og titler
    local facts = {}
    local function Best(f)
        local best, v = nil, 0
        for _, d in ipairs(list) do
            local x = (d.s and d.s.any) and f(d.s) or 0
            if x > v then best, v = d, x end
        end
        return best, v
    end
    local shark, sv = Best(function(s) return s.net end)
    if shark then facts[#facts + 1] = string.format(L("|cffffd100Børshajen:|r %s (+%s netto)"), Colored(shark.name), Gold(sv)) end
    local spender, ov = Best(function(s) return s.out end)
    if spender then facts[#facts + 1] = string.format(L("|cffffd100Ødelandet:|r %s (%s brugt)"), Colored(spender.name), Gold(ov)) end
    local hourly, hv = Best(function(s) return s.perHour or 0 end)
    if hourly then facts[#facts + 1] = string.format(L("|cffffd100Timeløn:|r %s tjener %s i timen"), Colored(hourly.name), Gold(hv)) end
    local taxi, tv = Best(function(s) return s.e.o.taxi or 0 end)
    if taxi then facts[#facts + 1] = string.format(L("|cffffd100Flyvebjørnen:|r %s (%s på fly)"), Colored(taxi.name), Gold(tv)) end
    local nerd, nv = Best(function(s) return s.e.o.train or 0 end)
    if nerd then facts[#facts + 1] = string.format(L("|cffffd100Den evige elev:|r %s (%s på træning)"), Colored(nerd.name), Gold(nv)) end
    local big, bv = Best(function(s) return s.e.bi and s.e.bi.v or 0 end)
    if big then
        facts[#facts + 1] = string.format(L("|cffffd100Største indtægt:|r %s fik %s (%s)"), Colored(big.name), Gold(bv), B.CatName("i", big.s.e.bi.k))
    end
    -- Hele bandens kategorier
    local ins, outs = {}, {}
    for _, d in ipairs(list) do
        if d.s and d.s.any then
            for k, v in pairs(d.s.e.i) do ins[k] = (ins[k] or 0) + v end
            for k, v in pairs(d.s.e.o) do outs[k] = (outs[k] or 0) + v end
        end
    end
    local function TopCat(t)
        local best, v = nil, 0
        for k, x in pairs(t) do if x > v then best, v = k, x end end
        return best, v
    end
    local ik, iv = TopCat(ins)
    if ik then facts[#facts + 1] = string.format(L("|cffffd100Bandens guldkilde:|r %s (%s)"), B.CatName("i", ik), Gold(iv)) end
    local ok, ovv = TopCat(outs)
    if ok then facts[#facts + 1] = string.format(L("|cffffd100Bandens sorte hul:|r %s (%s)"), B.CatName("o", ok), Gold(ovv)) end
    if #facts == 0 then facts[1] = L("|cff888888Ingen målinger endnu. Guld-børsen tæller, når guldet ændrer sig.|r") end
    ui.facts:SetText(table.concat(facts, "\n"))
end

C.EXTRA_PAGES[22] = { build = BuildPage, refresh = RefreshPage }
