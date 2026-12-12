local _, ns = ...
local L = ns.L

-- =============================================================================
-- Stomi-angreb (v0.34): fælder, der ligner helt normale ting i spillet
--   Den klassiske stomi-popup var blevet for nem at genkende. Nu kan giveren vælge et angreb
--   (højreklik på vennen under Sjov > Drilleri, eller /wc4ever stomi <ven> loot|quest|summon).
--   Angrebet "lægges" i stilhed hos vennen og springer først, når der sker noget ægte i spillet,
--   der passer, tidligst 2 minutter efter og højst 24 timer efter. Så kan ingen koble den til,
--   at du lige har klikket på noget.
--
--   * loot:   Vennen er i en gruppe, og der bliver rullet om loot (eller nogen looter et grønt
--             item eller bedre). Så dukker et ekstra loot-roll op, der ligner spillets eget, med
--             et rigtigt item (det bedste fra giverens taske, ellers det, der lige blev looted).
--             Need eller Greed = stomi: itemmet skifter til [Stomipose], rammen bliver stående et
--             stykke tid med "Du vandt: [Stomipose]", og chatten viser det samme som et rigtigt roll.
--             Pass = slap.
--   * quest:  Vennen er i en gruppe og tager imod eller afleverer en quest. Så "starter" giveren
--             (eller en anden i gruppen) en quest fra giverens egen questlog, med spillets egen
--             tekst og knapper. Accepter = stomi.
--   * summon: Vennen er i en gruppe, uden for instancer og i en anden zone end giveren. Så kommer
--             en summon til giverens zone med spillets egen nedtælling. Accepter = stomi.
--   * mob (v0.35): Næste gang vennen looter et mob (også solo), ligger der en ekstra ting
--             øverst i loot-vinduet: en [Stomipose] (de rigtige ting rykker en plads ned). Auto-loot slås fra, mens fælden venter (og slås til
--             igen bagefter), så vinduet faktisk vises. Looter vennen stomiposen, har vennen stomi.
--             Lukker vennen vinduet uden at tage den, slap vennen.
--   * mail (v0.36): Næste gang vennen åbner en postkasse, ligger der et brev fra giverens karakter
--             øverst i indbakken (de rigtige breve rykker en plads ned) med en [Stomipose]
--             vedhæftet. Tager vennen posen, har vennen stomi. Lukkes postkassen uden, slap vennen.
--   I quest og summon skifter teksten til "HAR DU STOMI?", i samme øjeblik musen trykkes ned
--   på Accepter (som i den klassiske popup).
--   Knapperne gør aldrig noget i spillet (intet roll, ingen quest, ingen summon). Fælderne kommer
--   ikke midt i kamp, og de kan slås fra som den klassiske (indstillingen "Stomi-fælden").
--
-- Beskeder:
--   XA;fra;til;nonce;angreb;karakter;klasse;zone;itemId;kvalitet;itemnavn;quests
--     (en lagt fælde, sendes af giveren; quests = op til 3 questnavne adskilt af "~")
--   Svaret går som XT med angrebet som lokkemad (loot/quest/summon), se Stomi.lua.
--   Ældre versioner kender ikke XA og ignorerer den (så springer fælden bare aldrig).
-- db.stomi.armed = { [giver] = { from, nonce, kind, at, char, class, zone, itemId, quality,
--                    itemName, quests = {} } }   (fælder, der ligger og venter hos mig)
-- db.stomi.out   = { [ven] = { kind, t, nonce } } (mine lagte fælder, til tooltip)
-- db.stomi.autoLootOld = "1": auto-loot var slået til, før en mob-fælde slog det fra (slås til igen)
-- =============================================================================

local C = ns.core
local ROSTER_SET = C.ROSTER_SET
local Print, Name = C.Print, C.Name
local Plain = C.GAME.Plain
local Stomi = ns.Stomi
if not Stomi then return end

local KINDS = { loot = true, quest = true, summon = true, mob = true, mail = true }
-- Lokkemad i XT-svaret. Angrebet "summon" hed bare "summon" i v0.34, ligesom den klassiske popups
-- summon-lokkemad; fra v0.36 hedder det "fsummon", så statistikken kan skelne dem.
Stomi.BAIT_OF = { summon = "fsummon" }
Stomi.KINDS = KINDS
Stomi.ARM_TTL = 24 * 3600     -- så længe ligger en fælde og venter
Stomi.ARM_MIN = 120           -- tidligst så længe efter, den er lagt
Stomi.ROLL_TIME = 60          -- loot-rollets nedtælling (som spillets)
Stomi.REVEAL = 10             -- så længe står [Stomipose] i loot-rammen bagefter
Stomi.SUMMON_TIME = 120       -- summonens nedtælling (som spillets)
Stomi.QUEST_TIME = 60

local QUALITY_HEX = { [0] = "9d9d9d", "ffffff", "1eff00", "0070dd", "a335ee", "ff8000" }
local STOMI_LINK = "|cffff8000[" .. "%s" .. "]|r"

local active          -- den fælde, der vises lige nu: { e = indgang, kind, test }
local dialog, roll    -- rammerne (bygges første gang)
local slot            -- den falske plads i loot-vinduet (mob)
local testMob         -- /wc4ever stomitest 5: en lokal prøve-fælde, der venter på næste loot
local testMail        -- /wc4ever stomitest 6: en lokal prøve-fælde, der venter på næste postkasse

function Stomi.AttackBusy() return active ~= nil end

local function Armed()
    local _, st = Stomi.DB()
    st.armed = st.armed or {}
    return st.armed
end

local function TryFrame(kind, name, parent, template)
    local ok, f = pcall(CreateFrame, kind, name, parent, template)
    if ok and f then return f end
    return CreateFrame(kind, name, parent)
end

-- Spillets egen tekst (så den står på klientens sprog), ellers vores
local function GameText(global, fallback, ...)
    local fmt = _G[global]
    if type(fmt) == "string" and fmt ~= "" then
        local ok, s = pcall(string.format, fmt, ...)
        if ok and type(s) == "string" then return s end
    end
    return string.format(fallback, ...)
end

local function GameWord(global, fallback)
    local s = _G[global]
    return (type(s) == "string" and s ~= "") and s or fallback
end

local function StomiName() return string.format(STOMI_LINK, L("Stomipose")) end

local function ChatLine(msg)
    local cf = DEFAULT_CHAT_FRAME
    if not (cf and cf.AddMessage) then return end
    local info = ChatTypeInfo and ChatTypeInfo.LOOT
    pcall(cf.AddMessage, cf, msg, info and info.r or 0, info and info.g or 0.67, info and info.b or 0)
end

-- =============================================================================
-- Gruppen: hvem er med, og hvem skal stå som afsender
-- =============================================================================
local function Grouped()
    return (IsInGroup and Plain(IsInGroup())) and true or false
end

-- Dem, man er i gruppe med (i raid: hele raidet), uden en selv og uden realm-navn
local function PartyNames()
    local out = {}
    local units = {}
    if IsInRaid and Plain(IsInRaid()) then
        for i = 1, 40 do units[#units + 1] = "raid" .. i end
    else
        for i = 1, 4 do units[#units + 1] = "party" .. i end
    end
    local me = UnitName and Plain(UnitName("player"))
    for _, u in ipairs(units) do
        local n = UnitName and Plain(UnitName(u))
        if type(n) == "string" and n ~= "" and n ~= me and n ~= UNKNOWNOBJECT then
            out[#out + 1] = { name = n:match("^[^%-]+") or n, unit = u }
        end
    end
    return out
end

-- Giverens karakter, hvis den er i gruppen. Ellers en anden i gruppen (helst en, der passer:
-- en warlock til summon). Ellers giverens karakter alligevel.
local function Sender(e, wantClass)
    local party = PartyNames()
    for _, p in ipairs(party) do if p.name == e.char then return p.name end end
    if wantClass then
        for _, p in ipairs(party) do
            local _, cls = UnitClass(p.unit)
            if Plain(cls) == wantClass then return p.name end
        end
    end
    if #party > 0 then return party[math.random(#party)].name end
    return e.char or Name(e.from)
end

-- =============================================================================
-- Svaret
-- =============================================================================
local function Done(result)
    local a = active
    if not a then return end
    active = nil
    if a.test then
        Print(result == "y" and L("Test: du sagde ja. I virkeligheden havde du nu stomi i 24 timer.")
            or L("Test: du slap. Sådan ser fælden ud hos dine venner."))
        return
    end
    Stomi.Respond(a.e.from, a.e.nonce, result, Stomi.BAIT_OF[a.kind] or a.kind)
end

-- =============================================================================
-- Loot-rollet: en kopi af spillets need/greed-ramme
-- =============================================================================
local ROLL_W, ROLL_H = 300, 72

local function RollButton(f, tex, x, onClick)
    local b = CreateFrame("Button", nil, f)
    b:SetSize(28, 28)
    b:SetPoint("TOPRIGHT", f, "TOPRIGHT", x, -10)
    if b.SetNormalTexture then
        pcall(b.SetNormalTexture, b, "Interface\\Buttons\\UI-GroupLoot-" .. tex .. "-Up")
        pcall(b.SetPushedTexture, b, "Interface\\Buttons\\UI-GroupLoot-" .. tex .. "-Down")
        pcall(b.SetHighlightTexture, b, "Interface\\Buttons\\UI-GroupLoot-" .. tex .. "-Highlight", "ADD")
    end
    b:RegisterForClicks("LeftButtonUp")
    b:SetScript("OnClick", onClick)
    return b
end

local function BuildRoll()
    if roll then return roll end
    local f = TryFrame("Frame", "WastedCoastStomiRoll", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(ROLL_W, ROLL_H)
    f:SetFrameStrata("DIALOG")
    f:EnableMouse(true)
    if f.SetBackdrop then
        pcall(f.SetBackdrop, f, {
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true, tileSize = 32, edgeSize = 24,
            insets = { left = 6, right = 6, top = 6, bottom = 6 },
        })
    end

    -- Ikonet (med rigtig tooltip, så længe det er lokkemad)
    local icon = CreateFrame("Button", nil, f)
    icon:SetSize(36, 36)
    icon:SetPoint("LEFT", f, "LEFT", 12, 0)
    icon.tex = icon:CreateTexture(nil, "ARTWORK")
    icon.tex:SetAllPoints(icon)
    icon:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if f.revealed or f.swapped then
            GameTooltip:AddLine(StomiName(), 1, 0.5, 0)
            GameTooltip:AddLine(GameWord("ITEM_SOULBOUND", L("Bundet til sjælen")), 1, 1, 1)
            GameTooltip:AddLine(L("Sidder på maven i 24 timer."), 1, 1, 1)
            GameTooltip:AddLine(L("\"Du sagde ja.\""), 1, 0.82, 0)
        elseif f.link then
            pcall(GameTooltip.SetHyperlink, GameTooltip, f.link)
        end
        GameTooltip:Show()
    end)
    icon:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    f.icon = icon

    f.name = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    f.name:SetPoint("TOPLEFT", icon, "TOPRIGHT", 8, -1)
    f.name:SetWidth(ROLL_W - 160)
    f.name:SetJustifyH("LEFT")
    if f.name.SetWordWrap then f.name:SetWordWrap(false) end

    -- Nedtællingen
    local bar = TryFrame("StatusBar", nil, f)
    bar:SetSize(ROLL_W - 70, 10)
    bar:SetPoint("BOTTOMLEFT", icon, "BOTTOMRIGHT", 8, 0)
    if bar.SetStatusBarTexture then pcall(bar.SetStatusBarTexture, bar, "Interface\\TargetingFrame\\UI-StatusBar") end
    if bar.SetStatusBarColor then bar:SetStatusBarColor(1, 1, 0) end
    if bar.SetMinMaxValues then bar:SetMinMaxValues(0, Stomi.ROLL_TIME) end
    f.bar = bar
    f.won = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.won:SetPoint("BOTTOMLEFT", icon, "BOTTOMRIGHT", 8, 0)
    f.won:SetJustifyH("LEFT")

    -- Need, Greed og Pass (gør intet i spillet, de svarer kun fælden)
    f.need = RollButton(f, "Dice", -64, function() Stomi.RollClick("need") end)
    f.greed = RollButton(f, "Coin", -36, function() Stomi.RollClick("greed") end)
    -- v0.36.4: i samme øjeblik man trykker ned på Need eller Greed, bliver itemmet til en stomipose
    f.need:SetScript("OnMouseDown", function() Stomi.RollSwap() end)
    f.greed:SetScript("OnMouseDown", function() Stomi.RollSwap() end)
    f.pass = RollButton(f, "Pass", -8, function() Stomi.RollClick("pass") end)
    local function Tip(b, text)
        b:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(text, 1, 1, 1)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end
    Tip(f.need, GameWord("NEED", L("Need")))
    Tip(f.greed, GameWord("GREED", L("Greed")))
    Tip(f.pass, GameWord("PASS", L("Pass")))

    f:SetScript("OnUpdate", function(self, elapsed)
        self.t = (self.t or 0) + (elapsed or 0)
        if self.revealed then
            if self.t >= Stomi.REVEAL then self:Hide() end
            return
        end
        if self.bar.SetValue then self.bar:SetValue(math.max(0, Stomi.ROLL_TIME - self.t)) end
        if self.t >= Stomi.ROLL_TIME then Stomi.RollClick("timeout") end
    end)
    f:SetScript("OnHide", function(self)
        if not self.revealed and active and active.kind == "loot" then Done("x") end
    end)
    f:Hide()
    roll = f
    Stomi.roll = f
    return f
end

-- Står der et rigtigt loot-roll, lægger vi os oven på det, ligesom spillets egne stabler
local function PlaceRoll()
    roll:ClearAllPoints()
    local real
    for i = 4, 1, -1 do
        local g = _G["GroupLootFrame" .. i]
        if g and g.IsShown and g:IsShown() then real = g break end
    end
    if real then
        roll:SetPoint("BOTTOM", real, "TOP", 0, 4)
    else
        roll:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 180)
    end
end

-- Itemmet, der rulles om: giverens bedste fra tasken, ellers det, der lige blev looted
-- Itemmets rigtige ikon. GetItemInfoInstant virker også, før itemmet er i cachen.
function Stomi.ItemIcon(id)
    local ok, _, _, _, _, icon = pcall(C.GAME.ItemInfoInstant, id)
    icon = ok and Plain(icon) or nil
    if icon then return icon end
    local fn = GetItemIcon or (C_Item and C_Item.GetItemIconByID)
    if fn then
        local ok2, tex = pcall(fn, id)
        if ok2 and Plain(tex) then return Plain(tex) end
    end
    return "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- Beder spillet hente itemmet, så navn, ikon og tooltip er klar, når fælden springer
local function Preload(id)
    if not id then return end
    if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id)
    else pcall(C.GAME.ItemInfo, id) end
end

-- Et item ud fra et link: { id, name, q }
local function FromLink(link)
    if type(link) ~= "string" then return nil end
    local id = tonumber(link:match("|Hitem:(%d+)"))
    local name = link:match("|h%[(.-)%]|h")
    if not (id and name) then return nil end
    local hex = link:match("|c%x%x(%x%x%x%x%x%x)")
    local q = 2
    for k, v in pairs(QUALITY_HEX) do if hex and v == hex:lower() then q = k end end
    return { id = id, name = name, q = q }
end

-- Passer itemmet til mit level? Grønt til episk, noget man kan tage på, og et krævet level,
-- der højst er 7 under mit og ikke over. Kender spillet ikke itemmet endnu, ved vi det ikke (nil).
function Stomi.FitsLevel(id, myLevel)
    local name, _, q, ilvl, minLevel, _, _, _, equipLoc = C.GAME.ItemInfo(id)
    name, q, ilvl, minLevel, equipLoc = Plain(name), Plain(q), Plain(ilvl), Plain(minLevel), Plain(equipLoc)
    if not name then return nil end
    if type(q) ~= "number" or q < 2 or q > 4 then return false end
    if type(equipLoc) ~= "string" or equipLoc == "" or equipLoc == "INVTYPE_BAG" or equipLoc == "INVTYPE_AMMO" then return false end
    local req = tonumber(minLevel) or 0
    if req <= 1 then req = math.max(1, (tonumber(ilvl) or 0) - 5) end
    return req <= myLevel and req >= myLevel - 7
end

-- v0.36.3: det item, der rulles om, skal være troværdigt og passe til mit level. I rækkefølge:
--   1. det rigtige roll, der lige startede (samme boss, samme indhold)
--   2. giverens item, hvis det passer til mit level
--   3. et item, vennerne (eller jeg) har fået, der passer til mit level (fra loot-historikken)
--   4. det, der lige blev looted i gruppen
--   5. giverens item alligevel
function Stomi.PickRollItem(e, link, fromRoll, myLevel)
    myLevel = myLevel or (UnitLevel and Plain(UnitLevel("player"))) or 1
    local rolled = FromLink(link)
    if rolled and fromRoll and rolled.q >= 2 then return rolled end
    local giver = (e.itemId and e.itemName and (e.quality or 0) >= 2) and { id = e.itemId, name = e.itemName, q = e.quality } or nil
    if giver and Stomi.FitsLevel(giver.id, myLevel) then return giver end
    local fits, seen = {}, {}
    local loot = (WastedCoastDB and WastedCoastDB.loot) or {}
    for i = #loot, math.max(1, #loot - 400), -1 do
        local ev = loot[i]
        local id = type(ev) == "table" and not ev.demo and tonumber((ev.item or ""):match("^item:(%d+)"))
        if id and not seen[id] then
            seen[id] = true
            if Stomi.FitsLevel(id, myLevel) then
                local n, _, q = C.GAME.ItemInfo(id)
                fits[#fits + 1] = { id = id, name = Plain(n) or ev.name, q = Plain(q) or ev.quality or 2 }
                if #fits >= 12 then break end
            end
        end
    end
    if #fits > 0 then
        -- Blå er det mest fristende, men en grøn er mere troværdig end ingenting
        local blue = {}
        for _, f in ipairs(fits) do if f.q >= 3 then blue[#blue + 1] = f end end
        local pool = (#blue > 0 and math.random() < 0.7) and blue or fits
        return pool[math.random(#pool)]
    end
    if rolled and rolled.q >= 2 then return rolled end
    return giver
end

local function RollItem(e, link, fromRoll)
    local pick = Stomi.PickRollItem(e, link, fromRoll)
    if not pick then return nil end
    local id, q, name = pick.id, pick.q, pick.name
    local full = Stomi.ItemText({ itemId = id, itemName = name, quality = q })
    -- Er itemmet i spillets cache, bruges dets rigtige navn og kvalitet (og link)
    local cname, clink, cq = C.GAME.ItemInfo(id)
    cname, clink, cq = Plain(cname), Plain(clink), Plain(cq)
    if type(cname) == "string" and cname ~= "" then name = cname end
    if type(cq) == "number" then q = cq end
    if type(clink) == "string" and clink:find("|H", 1, true) then full = clink end
    return { id = id, name = name, q = q, link = full, icon = Stomi.ItemIcon(id) }
end

local function ShowRoll(a, item)
    BuildRoll()
    roll.revealed, roll.swapped, roll.t, roll.link, roll.item = false, false, 0, item.link, item
    roll.icon.tex:SetTexture(item.icon)
    roll.name:SetText(string.format("|cff%s%s|r", QUALITY_HEX[item.q] or "1eff00", item.name))
    roll.bar:Show()
    if roll.bar.SetValue then roll.bar:SetValue(Stomi.ROLL_TIME) end
    roll.won:SetText("")
    roll.need:Show() roll.greed:Show() roll.pass:Show()
    active = a
    PlaceRoll()
    roll:Show()
    if PlaySound and SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPEN then pcall(PlaySound, SOUNDKIT.IG_MAINMENU_OPEN) end
end

-- Itemmet bliver til en stomipose (ikon, navn og tooltip)
function Stomi.RollSwap()
    if not roll or roll.revealed or roll.swapped or not active or active.kind ~= "loot" then return end
    roll.swapped = true
    roll.icon.tex:SetTexture(Stomi.ICON)
    roll.name:SetText(StomiName())
end

function Stomi.RollClick(how)
    if not roll or roll.revealed or not active or active.kind ~= "loot" then return end
    if how == "need" or how == "greed" then
        -- Afsløringen: itemmet var en stomipose, og den bliver stående et stykke tid
        Stomi.RollSwap()
        roll.revealed, roll.t = true, 0
        roll.icon.tex:SetTexture(Stomi.ICON)
        roll.name:SetText(StomiName())
        roll.bar:Hide()
        roll.need:Hide() roll.greed:Hide() roll.pass:Hide()
        roll.won:SetText(GameText("LOOT_ROLL_YOU_WON", L("Du vandt: %s"), StomiName()))
        local link = roll.link
        if how == "need" then
            ChatLine(GameText("LOOT_ROLL_NEED_SELF", L("Du valgte Need til: %s"), link))
        else
            ChatLine(GameText("LOOT_ROLL_GREED_SELF", L("Du valgte Greed til: %s"), link))
        end
        ChatLine(GameText("LOOT_ROLL_YOU_WON", L("Du vandt: %s"), StomiName()))
        ChatLine(GameText("LOOT_ITEM_SELF", L("Du modtager loot: %s."), StomiName()))
        Done("y")
    else
        Done(how == "pass" and "d" or "x")
        roll:Hide()
    end
end

-- =============================================================================
-- Mob-loot: en ekstra plads i spillets loot-vindue med en [Stomipose]
-- =============================================================================
local function CVarGet(name)
    if C_CVar and C_CVar.GetCVar then local ok, v = pcall(C_CVar.GetCVar, name) if ok then return Plain(v) end end
    if GetCVar then local ok, v = pcall(GetCVar, name) if ok then return Plain(v) end end
end

local function CVarSet(name, v)
    local fn = (C_CVar and C_CVar.SetCVar) or SetCVar
    if fn then pcall(fn, name, v) end
end

local function BuildSlot()
    if slot then return slot end
    local b = TryFrame("Button", "WastedCoastStomiLootSlot", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    b:SetSize(37, 37)
    b:SetFrameStrata("DIALOG")
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetTexture(Stomi.ICON)
    -- Gammelt loot-vindue: navnefeltet til højre for ikonet, som spillets loot-knapper
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetTexture("Interface\\QuestFrame\\UI-QuestItemNameFrame")
    b.name = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.name:SetJustifyH("LEFT")
    b.name:SetText(StomiName())
    -- Nyt loot-vindue (rækker med kvalitet i hjørnet)
    b.quality = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.quality:SetPoint("TOPRIGHT", b, "TOPRIGHT", -6, -3)
    b.quality:SetText(GameWord("ITEM_QUALITY5_DESC", L("Legendarisk")))
    if b.SetHighlightTexture then pcall(b.SetHighlightTexture, b, "Interface\\Buttons\\ButtonHilight-Square", "ADD") end
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(StomiName(), 1, 0.5, 0)
        GameTooltip:AddLine(GameWord("ITEM_UNIQUE", L("Unik")), 1, 1, 1)
        GameTooltip:AddLine(L("\"Den er stadig lun.\""), 1, 0.82, 0)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    b:SetScript("OnClick", function(self)
        if not active or active.kind ~= "mob" then self:Hide() return end
        self.taken = true
        self:Hide()
        if GameTooltip then GameTooltip:Hide() end
        ChatLine(GameText("LOOT_ITEM_SELF", L("Du modtager loot: %s."), StomiName()))
        Done("y")
    end)
    b:SetScript("OnUpdate", function(self, elapsed)
        -- Uden spillets loot-vindue (fx hvis det lukkede med det samme) står den kun et øjeblik
        if not self.alone then return end
        self.t = (self.t or 0) + (elapsed or 0)
        if self.t >= 20 then self:Hide() end
    end)
    b:SetScript("OnHide", function(self)
        Stomi.UngrowLoot()
        if not self.taken and active and active.kind == "mob" then Done("d") end
    end)
    b:Hide()
    slot = b
    Stomi.slot = b
    return b
end

-- Udseende: "button" = gammelt vindue (ikon + navnefelt), "row" = række som i nyt vindue/ElvUI
local function Style(mode, w, h)
    local b = slot
    b.mode = mode
    b.icon:ClearAllPoints()
    b.name:ClearAllPoints()
    if mode == "row" then
        b:SetSize(w, h)
        if b.SetBackdrop then
            pcall(b.SetBackdrop, b, {
                bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
                edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
                tile = true, tileSize = 16, edgeSize = 12,
                insets = { left = 3, right = 3, top = 3, bottom = 3 },
            })
            if b.SetBackdropColor then b:SetBackdropColor(0.06, 0.06, 0.08, 0.92) end
            if b.SetBackdropBorderColor then b:SetBackdropBorderColor(0.45, 0.45, 0.5, 1) end
        end
        local s = math.max(16, h - 10)
        b.icon:SetSize(s, s)
        b.icon:SetPoint("LEFT", b, "LEFT", 5, 0)
        b.name:SetPoint("LEFT", b.icon, "RIGHT", 10, 0)
        b.name:SetPoint("RIGHT", b, "RIGHT", -8, 0)
        if b.name.SetFontObject and _G.GameFontNormalMed3 then pcall(b.name.SetFontObject, b.name, _G.GameFontNormalMed3) end
        b.bg:Hide()
        b.quality:Show()
    else
        b:SetSize(37, 37)
        if b.SetBackdrop then pcall(b.SetBackdrop, b, nil) end
        b.icon:SetAllPoints(b)
        b.bg:SetSize(122, 64)
        b.bg:SetPoint("LEFT", b, "RIGHT", -2, 0)
        b.bg:Show()
        b.name:SetPoint("LEFT", b, "RIGHT", 8, 0)
        b.name:SetWidth(90)
        b.quality:Hide()
    end
end

-- Rækkerne i loot-vinduet, der vises nu: spillets nye vindue (ScrollBox) eller ElvUI
local function LootRows()
    local rows, host = {}, nil
    local lf = _G.LootFrame
    local box = lf and lf.ScrollBox
    if type(box) ~= "table" then box = nil end
    if lf and lf.IsShown and lf:IsShown() and box then
        host = lf
        local function add(f) if f and f.IsShown and f:IsShown() then rows[#rows + 1] = f end end
        if box.ForEachFrame then pcall(box.ForEachFrame, box, add)
        elseif box.GetFrames then
            local ok, list = pcall(box.GetFrames, box)
            if ok and type(list) == "table" then for _, f in ipairs(list) do add(f) end end
        end
    end
    local elv = _G.ElvLootFrame
    if #rows == 0 and elv and elv.IsShown and elv:IsShown() then
        host = elv
        for i = 1, 20 do
            local f = _G["ElvLootSlot" .. i]
            if f and f.IsShown and f:IsShown() then rows[#rows + 1] = f end
        end
    end
    return rows, host
end

-- Gør loot-vinduet en række højere og skubber de rigtige rækker ned, så posen ligger øverst
-- inde i kassen. Alt sættes tilbage, når posen forsvinder.
local grown, shifted

-- tonumber, der tåler, at en metode ikke svarer noget
local function N(v) return tonumber(v) end

local function SavePoints(f)
    local pts = {}
    local n = (f.GetNumPoints and N(f:GetNumPoints())) or 0
    for i = 1, n do
        local ok, p, rel, rp, x, y = pcall(f.GetPoint, f, i)
        if ok and p then pts[#pts + 1] = { p, rel, rp or p, N(x) or 0, N(y) or 0 } end
    end
    return pts
end

local function SetPoints(f, pts, dy)
    pcall(f.ClearAllPoints, f)
    for _, p in ipairs(pts) do
        local y = p[5]
        if dy and p[1]:find("TOP") then y = y - dy end
        pcall(f.SetPoint, f, p[1], p[2], p[3], p[4], y)
    end
end

local function ShiftDown(f, d)
    if shifted or not (f and f.GetPoint and f.SetPoint) then return end
    local pts = SavePoints(f)
    if #pts == 0 then return end
    shifted = { f = f, pts = pts }
    SetPoints(f, pts, d)
end

local function GrowLoot(host, by)
    if grown or not (host and host.GetHeight and host.SetHeight) then return end
    local h = N(host:GetHeight())
    if not h or h <= 0 then return end
    grown = { host = host, h = h }
    pcall(host.SetHeight, host, h + by)
end

function Stomi.UngrowLoot()
    local g, sh = grown, shifted
    grown, shifted = nil, nil
    if sh then SetPoints(sh.f, sh.pts) end
    if g and g.host and g.host.SetHeight then pcall(g.host.SetHeight, g.host, g.h) end
end

-- Placerer posen øverst: som en række i det nye vindue/ElvUI, på første plads i det gamle vindue,
-- eller ved musen, hvis der ikke er noget loot-vindue
local function PlaceSlot()
    slot:ClearAllPoints()
    slot.alone = false
    local rows, host = LootRows()
    if #rows > 0 then
        -- Den øverste række, og afstanden mellem rækkerne
        local top, gap = rows[1], 4
        for _, f in ipairs(rows) do
            local t1, t2 = N(f:GetTop()), N(top:GetTop())
            if t1 and t2 and t1 > t2 then top = f end
        end
        if #rows >= 2 then
            local tops = {}
            for _, f in ipairs(rows) do tops[#tops + 1] = { t = N(f:GetTop()), b = N(f:GetBottom()) } end
            table.sort(tops, function(x, y) return (x.t or 0) > (y.t or 0) end)
            if tops[1].b and tops[2].t then gap = math.max(0, math.min(12, tops[1].b - tops[2].t)) end
        end
        local w = N(top:GetWidth()) or 0
        local h = N(top:GetHeight()) or 0
        if w < 60 then w = 240 end
        if h < 16 then h = 46 end
        Style("row", w, h)
        if slot.SetParent then slot:SetParent(host) end
        slot:SetFrameStrata(host.GetFrameStrata and host:GetFrameStrata() or "HIGH")
        if slot.SetFrameLevel and top.GetFrameLevel then slot:SetFrameLevel((N(top:GetFrameLevel()) or 1) + 2) end
        -- Posen står fast i vinduet, hvor den øverste række stod
        local hl, ht = N(host.GetLeft and host:GetLeft()), N(host.GetTop and host:GetTop())
        local rl, rt = N(top.GetLeft and top:GetLeft()), N(top:GetTop())
        if hl and ht and rl and rt then
            slot:SetPoint("TOPLEFT", host, "TOPLEFT", rl - hl, rt - ht)
        else
            slot:SetPoint("TOPLEFT", top, "TOPLEFT", 0, h + gap)
        end
        -- Og de rigtige rækker rykker en række ned (spillets ScrollBox, eller ElvUI's første plads)
        local d = h + gap
        GrowLoot(host, d)
        local box = host.ScrollBox
        ShiftDown(type(box) == "table" and box or _G.ElvLootSlot1 or top, d)
        return "row"
    end
    if slot.SetParent then slot:SetParent(UIParent) end
    slot:SetFrameStrata("DIALOG")
    Style("button")
    local lf = _G.LootFrame
    local first, second = _G.LootButton1, _G.LootButton2
    if lf and lf.IsShown and lf:IsShown() and first then
        -- Gammelt vindue: posen tager første plads, og de rigtige knapper rykker en plads ned
        local pts = SavePoints(first)
        if #pts > 0 then SetPoints(slot, pts) else slot:SetAllPoints(first) end
        local t1 = N(first.GetTop and first:GetTop())
        local t2 = second and N(second.GetTop and second:GetTop())
        ShiftDown(first, (t1 and t2 and t1 > t2) and (t1 - t2) or 41)
        return "button"
    end
    slot.alone = true
    local cx, cy = 0, 0
    if GetCursorPosition then cx, cy = GetCursorPosition() end
    local scale = (UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1
    slot:SetPoint("CENTER", UIParent, "BOTTOMLEFT", (N(cx) or 0) / scale + 40, (N(cy) or 0) / scale)
    return "alone"
end

local function ShowSlot(a)
    BuildSlot()
    slot.taken, slot.t = false, 0
    Stomi.UngrowLoot()
    PlaceSlot()
    active = a
    slot:Show()
end

-- Når en rigtig ting bliver looted, rykker rækkerne: læg posen nederst igen
function Stomi.ReplaceSlot()
    if not (slot and slot:IsShown() and active and active.kind == "mob" and slot.mode == "row") then return end
    C_Timer.After(0, function()
        if not (slot and slot:IsShown()) then return end
        Stomi.UngrowLoot()
        PlaceSlot()
    end)
end

-- =============================================================================
-- Falsk mail: et brev øverst i indbakken og et brev, der kan åbnes, med stomiposen vedhæftet
-- =============================================================================
local mailRow, letter, mailMoved
local SUBJECTS = { "Glemte at give dig den her", "Fra mig til dig", "Den passer bedre til dig", "Tak for i går",
                   "Fandt den i banken" }

local function MailRestore()
    local m = mailMoved
    mailMoved = nil
    if not m then return end
    if m.first then SetPoints(m.first, m.pts) end
    if m.last and m.lastShown and m.last.Show then m.last:Show() end
end

local function MailDone(result)
    if mailRow then mailRow:Hide() end
    if letter then letter.closing = true letter:Hide() letter.closing = nil end
    MailRestore()
    if active and active.kind == "mail" then Done(result) end
end

local function BuildLetter()
    if letter then return letter end
    local f = TryFrame("Frame", "WastedCoastStomiLetter", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(300, 250)
    f:SetFrameStrata("HIGH")
    f:EnableMouse(true)
    if f.SetBackdrop then
        pcall(f.SetBackdrop, f, {
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true, tileSize = 32, edgeSize = 32,
            insets = { left = 11, right = 12, top = 12, bottom = 11 },
        })
    end
    f.from = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    f.from:SetPoint("TOPLEFT", f, "TOPLEFT", 22, -22)
    f.subject = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    f.subject:SetPoint("TOPLEFT", f.from, "BOTTOMLEFT", 0, -6)
    f.subject:SetWidth(256)
    f.subject:SetJustifyH("LEFT")
    f.body = f:CreateFontString(nil, "ARTWORK", "GameFontBlack")
    f.body:SetPoint("TOPLEFT", f.subject, "BOTTOMLEFT", 0, -12)
    f.body:SetWidth(256)
    f.body:SetJustifyH("LEFT")
    f.body:SetTextColor(0.9, 0.85, 0.7)
    -- Vedhæftningen
    local att = CreateFrame("Button", nil, f)
    att:SetSize(37, 37)
    att:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 22, 48)
    att.icon = att:CreateTexture(nil, "ARTWORK")
    att.icon:SetAllPoints(att)
    att.icon:SetTexture(Stomi.ICON)
    att.name = att:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    att.name:SetPoint("LEFT", att, "RIGHT", 8, 0)
    att.name:SetText(StomiName())
    if att.SetHighlightTexture then pcall(att.SetHighlightTexture, att, "Interface\\Buttons\\ButtonHilight-Square", "ADD") end
    att:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    att:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(StomiName(), 1, 0.5, 0)
        GameTooltip:AddLine(GameWord("ITEM_UNIQUE", L("Unik")), 1, 1, 1)
        GameTooltip:AddLine(L("\"Den er stadig lun.\""), 1, 0.82, 0)
        GameTooltip:Show()
    end)
    att:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    att:SetScript("OnClick", function()
        if GameTooltip then GameTooltip:Hide() end
        MailDone("y")
    end)
    f.att = att
    f.attLabel = f:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    f.attLabel:SetPoint("BOTTOMLEFT", att, "TOPLEFT", 0, 4)
    f.attLabel:SetText(GameWord("ATTACHMENTS", L("Vedhæftet")))
    local close = TryFrame("Button", nil, f, "UIPanelButtonTemplate")
    close:SetSize(90, 22)
    close:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -18, 16)
    close:SetText(GameWord("CLOSE", L("Luk")))
    close:SetScript("OnClick", function() f:Hide() end)
    f.close = close
    f:SetScript("OnHide", function(self)
        -- Brevet kan lukkes og åbnes igen fra indbakken, så længe postkassen er åben
        if not self.closing and not (mailRow and mailRow:IsShown()) then MailDone("d") end
    end)
    f:Hide()
    letter = f
    Stomi.letter = f
    return f
end

local function OpenLetter()
    BuildLetter()
    local e = active and active.e or {}
    letter.from:SetText(e.char or "?")
    letter.subject:SetText(active.subject or "")
    letter.body:SetText(L("Fandt den her og tænkte straks på dig. Den er lige din stil."))
    letter:ClearAllPoints()
    local host = _G.InboxFrame or _G.MailFrame
    if host and host.IsShown and host:IsShown() then
        letter:SetPoint("TOPLEFT", host, "TOPRIGHT", -2, 0)
    else
        letter:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
    end
    letter:Show()
end

local function BuildMailRow()
    if mailRow then return mailRow end
    local b = TryFrame("Button", "WastedCoastStomiMailRow", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    b:SetSize(305, 45)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(37, 37)
    b.icon:SetPoint("LEFT", b, "LEFT", 4, 0)
    b.icon:SetTexture(Stomi.ICON)
    b.sender = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.sender:SetPoint("TOPLEFT", b.icon, "TOPRIGHT", 8, -2)
    b.sender:SetJustifyH("LEFT")
    b.subject = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.subject:SetPoint("BOTTOMLEFT", b.icon, "BOTTOMRIGHT", 8, 4)
    b.subject:SetJustifyH("LEFT")
    b.expire = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.expire:SetPoint("TOPRIGHT", b, "TOPRIGHT", -6, -4)
    b.expire:SetText(L("30 dage"))
    if b.SetHighlightTexture then pcall(b.SetHighlightTexture, b, "Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD") end
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnClick", function() OpenLetter() end)
    b:Hide()
    mailRow = b
    Stomi.mailRow = b
    return b
end

-- Brevet øverst i indbakken. Uden spillets indbakke (fx et andet postkasse-addon) åbnes brevet direkte.
local function ShowMail(a)
    BuildMailRow()
    MailRestore()
    a.subject = L(SUBJECTS[math.random(#SUBJECTS)])
    active = a
    mailRow.sender:SetText(a.e.char or "?")
    mailRow.subject:SetText(a.subject)
    mailRow:ClearAllPoints()
    local first, second, inbox = _G.MailItem1, _G.MailItem2, _G.InboxFrame
    if inbox and inbox.IsShown and inbox:IsShown() and first then
        local pts = SavePoints(first)
        if mailRow.SetParent then mailRow:SetParent(inbox) end
        local w, h = N(first.GetWidth and first:GetWidth()), N(first.GetHeight and first:GetHeight())
        if w and w > 50 and h and h > 10 then mailRow:SetSize(w, h) end
        if #pts > 0 then SetPoints(mailRow, pts) else mailRow:SetPoint("TOPLEFT", first, "TOPLEFT", 0, 0) end
        if mailRow.SetFrameLevel and first.GetFrameLevel then mailRow:SetFrameLevel((N(first:GetFrameLevel()) or 1) + 2) end
        local t1 = N(first.GetTop and first:GetTop())
        local t2 = second and N(second.GetTop and second:GetTop())
        local d = (t1 and t2 and t1 > t2) and (t1 - t2) or 45
        local last
        for i = 12, 2, -1 do
            if _G["MailItem" .. i] then last = _G["MailItem" .. i] break end
        end
        mailMoved = { first = first, pts = pts, last = last, lastShown = last and last.IsShown and last:IsShown() }
        if #pts > 0 then SetPoints(first, pts, d) end
        -- Den nederste plads ville ryge ud af indbakken: den skjules, mens brevet ligger der
        if last and last.Hide then last:Hide() end
        mailRow:Show()
    else
        OpenLetter()
    end
end

-- =============================================================================
-- Delt quest og summon: en kopi af spillets egne dialoger (StaticPopup)
-- =============================================================================
local DLG_W = 320

local function BuildDialog()
    if dialog then return dialog end
    local f = TryFrame("Frame", "WastedCoastStomiDialog", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(DLG_W, 110)
    f:SetFrameStrata("DIALOG")
    if f.SetToplevel then f:SetToplevel(true) end
    f:EnableMouse(true)
    local backdrop = _G.BACKDROP_DIALOG_32_32 or {
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 },
    }
    if f.SetBackdrop then pcall(f.SetBackdrop, f, backdrop) end
    f.text = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    f.text:SetWidth(DLG_W - 50)
    f.text:SetPoint("TOP", f, "TOP", 0, -18)
    f.text:SetJustifyH("CENTER")

    local yes = TryFrame("Button", nil, f, "UIPanelButtonTemplate")
    yes:SetSize(128, 21)
    yes:SetPoint("BOTTOMRIGHT", f, "BOTTOM", -6, 16)
    yes:RegisterForClicks("LeftButtonUp")
    local no = TryFrame("Button", nil, f, "UIPanelButtonTemplate")
    no:SetSize(128, 21)
    no:SetPoint("BOTTOMLEFT", f, "BOTTOM", 6, 16)
    no:RegisterForClicks("LeftButtonUp")
    f.yes, f.no = yes, no

    -- Musen ned på Accepter: spørgsmålet skifter med det samme (som i den klassiske popup)
    yes:SetScript("OnMouseDown", function() Stomi.DialogSwap() end)
    yes:SetScript("OnClick", function()
        if f.revealed then return end
        if not f.swapped then Stomi.DialogSwap() return end
        f.revealed, f.t = true, 0
        yes:Hide() no:Hide()
        f.text:SetText(L("HAR DU STOMI?") .. "\n\n" .. L("Du sagde ja."))
        Done("y")
    end)
    no:SetScript("OnClick", function()
        if f.revealed then return end
        Done(f.swapped and "n" or "d")
        f:Hide()
    end)

    f:SetScript("OnUpdate", function(self, elapsed)
        self.t = (self.t or 0) + (elapsed or 0)
        if self.revealed then
            if self.t >= 4 then self:Hide() end
            return
        end
        if self.ticker then
            local left = math.ceil(self.limit - self.t)
            if left ~= self.left then self.left = left if not self.swapped then self.ticker(left) end end
        end
        if self.t >= self.limit then Done("x") self:Hide() end
    end)
    f:SetScript("OnHide", function(self)
        if not self.revealed and active and (active.kind == "quest" or active.kind == "summon") then Done("x") end
    end)
    if UISpecialFrames then table.insert(UISpecialFrames, "WastedCoastStomiDialog") end
    f:Hide()
    dialog = f
    Stomi.dialog = f
    return f
end

function Stomi.DialogSwap()
    if not dialog or dialog.swapped or dialog.revealed then return end
    dialog.swapped = true
    dialog.text:SetText(L("HAR DU STOMI?"))
end

local function ShowDialog(a, text, yesText, noText, limit, ticker)
    BuildDialog()
    dialog.swapped, dialog.revealed, dialog.t, dialog.left = false, false, 0, nil
    dialog.limit, dialog.ticker = limit, ticker
    dialog.text:SetText(text)
    dialog.yes:SetText(yesText)
    dialog.no:SetText(noText)
    dialog.yes:Show() dialog.no:Show()
    dialog:ClearAllPoints()
    local sp = _G.StaticPopup1
    if sp and sp.IsShown and sp:IsShown() then
        dialog:SetPoint("TOP", sp, "BOTTOM", 0, 0)
    else
        dialog:SetPoint("TOP", UIParent, "TOP", 0, -135)
    end
    active = a
    dialog:Show()
    if PlaySound and SOUNDKIT and SOUNDKIT.IG_PLAYER_INVITE then pcall(PlaySound, SOUNDKIT.IG_PLAYER_INVITE) end
end

-- Et questnavn fra giverens log, helst et, jeg ikke selv har
local function MyQuests()
    local mine = {}
    local n = 0
    if GetNumQuestLogEntries then n = Plain(GetNumQuestLogEntries()) or 0
    elseif C_QuestLog and C_QuestLog.GetNumQuestLogEntries then n = Plain(C_QuestLog.GetNumQuestLogEntries()) or 0 end
    for i = 1, math.min(tonumber(n) or 0, 50) do
        local title, header
        if GetQuestLogTitle then
            local ok, t, _, _, h = pcall(GetQuestLogTitle, i)
            if ok then title, header = Plain(t), Plain(h) end
        elseif C_QuestLog and C_QuestLog.GetInfo then
            local ok, info = pcall(C_QuestLog.GetInfo, i)
            if ok and type(info) == "table" then title, header = Plain(info.title), Plain(info.isHeader) end
        end
        if type(title) == "string" and title ~= "" and not header then mine[#mine + 1] = title end
    end
    return mine
end
Stomi.MyQuests = MyQuests

local function PickQuest(e)
    local have = {}
    for _, q in ipairs(MyQuests()) do have[q] = true end
    for _, q in ipairs(e.quests or {}) do if not have[q] then return q end end
    return (e.quests or {})[1]
end

-- v0.36.3: den, der "deler" questen, er altid en tilfældig fra gruppen, så det ligner en fra partyet
local function QuestSender(e)
    local party = PartyNames()
    if #party > 0 then return party[math.random(#party)].name end
    return e.char or Name(e.from)
end

local function ShowQuest(a)
    local who = QuestSender(a.e)
    local quest = PickQuest(a.e) or "?"
    ShowDialog(a, GameText("QUEST_ACCEPT", L("%s starter questen %s.\nVil du også?"), who, quest),
        GameWord("ACCEPT", L("Accepter")), GameWord("DECLINE", L("Afvis")), Stomi.QUEST_TIME)
end

local function SummonZone(e)
    -- Giverens seneste zone fra livstegnene, hvis den kendes, ellers den fra fælden
    local info = WastedCoastDB.friends and WastedCoastDB.friends[e.from]
    local c = info and info.chars and e.char and info.chars[e.char]
    local z = c and c.zone
    if type(z) == "string" and z ~= "" then return z end
    return e.zone
end

local function ShowSummon(a)
    local who = Sender(a.e, "WARLOCK")
    local zone = SummonZone(a.e) or "?"
    -- Spillets tekst findes i flere udgaver: "... om %d sek.", "... om %d %s" eller "... om %s"
    local fmt = type(_G.CONFIRM_SUMMON) == "string" and _G.CONFIRM_SUMMON:gsub("%%%%", "") or ""
    local specs = {}
    for c in fmt:gmatch("%%[%d%$%.]*([ds])") do specs[#specs + 1] = c end
    local function Text(left)
        local secs = left .. " sec"
        if SecondsToTime then
            local ok, s = pcall(SecondsToTime, left)
            if ok and type(s) == "string" and s ~= "" then secs = s end
        end
        if #specs == 3 and specs[3] == "s" then
            return GameText("CONFIRM_SUMMON", L("%s vil summone dig til %s. Trylleformularen stopper om %d sek."), who, zone, secs)
        end
        local unit = (#specs >= 4) and "sec" or nil
        return GameText("CONFIRM_SUMMON", L("%s vil summone dig til %s. Trylleformularen stopper om %d sek."), who, zone, left, unit)
    end
    ShowDialog(a, Text(Stomi.SUMMON_TIME), GameWord("ACCEPT", L("Accepter")), GameWord("CANCEL", L("Annuller")),
        Stomi.SUMMON_TIME, function(left) dialog.text:SetText(Text(left)) end)
end

-- =============================================================================
-- Fælderne, der ligger og venter: hvornår springer de?
-- =============================================================================
local function Prune()
    local armed = Armed()
    for from, e in pairs(armed) do
        if type(e) ~= "table" or not KINDS[e.kind] or time() - (e.at or 0) > Stomi.ARM_TTL then armed[from] = nil end
    end
    return armed
end

-- Den ældste fælde af den slags, der er klar til at springe
local function Ready(kind)
    if WastedCoastDB.settings.stomi == false then return nil end
    if active or Stomi.Busy() or Stomi.InCombat() then return nil end
    local me = WastedCoastDB.me
    if me and Stomi.Has(me) then return nil end    -- én pose ad gangen
    local best
    for _, e in pairs(Prune()) do
        if e.kind == kind and time() - (e.at or 0) >= Stomi.ARM_MIN and (not best or e.at < best.at) then best = e end
    end
    return best
end

local function Spring(e, show, ...)
    Armed()[e.from] = nil
    show({ e = e, kind = e.kind }, ...)
end

-- Et lille øjeblik efter hændelsen, ligesom spillet selv
local function Later(delay, kind, fn)
    C_Timer.After(delay, function()
        local e = Ready(kind)
        if e then fn(e) end
    end)
end

local function Quality(link)
    local hex = type(link) == "string" and link:match("|c%x%x(%x%x%x%x%x%x)")
    if not hex then return 0 end
    for k, v in pairs(QUALITY_HEX) do if v == hex:lower() then return k end end
    return 0
end

function Stomi.OnLoot(link, fromRoll)
    if not Grouped() or not Ready("loot") then return end
    Later(1.5 + math.random() * 2.5, "loot", function(e)
        local item = RollItem(e, link, fromRoll)
        if item then Spring(e, ShowRoll, item) end
    end)
end

-- Venter en mob-fælde (eller prøven), så auto-loot skal være slået fra?
local function MobWaiting()
    if testMob then return true end
    local db = WastedCoastDB
    if db.settings.stomi == false or (db.me and Stomi.Has(db.me)) then return false end
    for _, e in pairs(Prune()) do
        if e.kind == "mob" and time() - (e.at or 0) >= Stomi.ARM_MIN then return true end
    end
    return false
end

-- Slår auto-loot fra, mens en mob-fælde venter, og til igen bagefter (kun hvis det var til)
function Stomi.SyncAutoLoot()
    local _, st = Stomi.DB()
    if MobWaiting() then
        if not st.autoLootOld and CVarGet("autoLootDefault") == "1" then
            st.autoLootOld = "1"
            CVarSet("autoLootDefault", "0")
        end
    elseif st.autoLootOld then
        CVarSet("autoLootDefault", st.autoLootOld)
        st.autoLootOld = nil
    end
end

function Stomi.OnMobLoot()
    if IsFishingLoot and Plain(IsFishingLoot()) then return end
    if active or Stomi.Busy() then return end
    if testMob then
        local a = testMob
        testMob = nil
        C_Timer.After(0.05, function() ShowSlot(a) Stomi.SyncAutoLoot() end)
        return
    end
    local e = Ready("mob")
    if not e then return end
    Armed()[e.from] = nil
    C_Timer.After(0.05, function() ShowSlot({ e = e, kind = "mob" }) Stomi.SyncAutoLoot() end)
end

function Stomi.OnMailShow()
    if active or Stomi.Busy() then return end
    local a = testMail
    if a then
        testMail = nil
    else
        local e = Ready("mail")
        if not e then return end
        Armed()[e.from] = nil
        a = { e = e, kind = "mail" }
    end
    -- Et øjeblik, så spillets indbakke er bygget færdig
    C_Timer.After(0.2, function() ShowMail(a) end)
end

function Stomi.OnMailClosed()
    if active and active.kind == "mail" then MailDone("d") end
end

function Stomi.OnLootClosed()
    if slot and slot:IsShown() and not slot.alone then slot:Hide() end
end

function Stomi.OnQuest()
    if not Grouped() or not Ready("quest") then return end
    Later(3 + math.random() * 5, "quest", function(e)
        if PickQuest(e) and #PartyNames() > 0 then Spring(e, ShowQuest) end
    end)
end

-- Tjekkes jævnligt: er vennen et sted, hvor en summon giver mening?
function Stomi.CheckSummon(roll)
    if not Grouped() then return end
    local e = Ready("summon")
    if not e then return end
    if UnitIsDeadOrGhost and Plain(UnitIsDeadOrGhost("player")) then return end
    if IsInInstance and Plain((IsInInstance())) then return end
    local myZone = GetZoneText and Plain(GetZoneText()) or ""
    local zone = SummonZone(e)
    if not zone or zone == "" or zone == myZone then return end
    if (roll or math.random()) > 0.25 then return end
    Spring(e, ShowSummon)
end

-- =============================================================================
-- Beskeder: læg en fælde (giver) og modtag den (offer)
-- =============================================================================
local NAMES = { loot = "Fake loot-roll", quest = "Delt quest", summon = "Summon", mob = "Mob-loot", mail = "Falsk mail" }
Stomi.ATTACK_NAMES = NAMES

-- Kaldes fra ns.StomiTrap, efter cooldown og den slags er tjekket. item = bedste item i tasken.
function Stomi.Arm(target, kind, item)
    if not KINDS[kind] then return false end
    local db, st = Stomi.DB()
    local quests = {}
    if kind == "quest" then
        local mine = MyQuests()
        if #mine == 0 then
            Print(L("Du har ingen quests i din log at \"dele\". Tag en quest først."))
            return false
        end
        -- Op til 3 tilfældige
        for _ = 1, math.min(3, #mine) do
            local i = math.random(#mine)
            quests[#quests + 1] = Stomi.Clean(table.remove(mine, i)):gsub("~", "-"):sub(1, 40)
        end
    end
    local nonce = tostring(math.random(100000, 999999))
    local clean = Stomi.Clean
    local parts = { "XA", db.me, target, nonce, kind, clean(Plain(UnitName("player")) or ""),
        select(2, UnitClass("player")) or "", clean(GetZoneText and Plain(GetZoneText()) or ""):sub(1, 30),
        item and tostring(item.id) or "", item and tostring(item.q) or "", item and clean(item.name):sub(1, 50) or "" }
    local msg = table.concat(parts, ";") .. ";"
    local q = ""
    for _, title in ipairs(quests) do
        local nq = (q == "") and title or (q .. "~" .. title)
        if #msg + #nq > 250 then break end
        q = nq
    end
    msg = msg .. q
    C.Send(msg, true)
    st.out = st.out or {}
    st.out[target] = { kind = kind, t = time(), nonce = nonce }
    local how = {
        loot = L("Den springer, næste gang der bliver rullet om loot i %s's gruppe."),
        quest = L("Den springer, næste gang %s tager eller afleverer en quest i en gruppe."),
        summon = L("Den springer, når %s er i en gruppe og i en anden zone end dig."),
        mob = L("Den springer, næste gang %s looter et mob."),
        mail = L("Den springer, næste gang %s åbner en postkasse."),
    }
    Print(string.format(L("%s-fælden er lagt hos %s."), L(NAMES[kind]), Name(target)) .. " "
        .. string.format(how[kind], Name(target)))
    return true
end

-- Min lagte fælde mod vennen, hvis den stadig venter (til tooltip)
function Stomi.Pending(friend)
    local _, st = Stomi.DB()
    local o = st.out and st.out[friend]
    if o and time() - (o.t or 0) < Stomi.ARM_TTL then return o end
end

local seen = {}
function Stomi.OnArm(t)
    local db = WastedCoastDB
    local from, to, nonce, kind = t[2], t[3], t[4], t[5]
    if not ROSTER_SET[from] or from == db.me or to ~= db.me or not nonce or nonce == "" or not KINDS[kind] then return end
    if db.settings.stomi == false then return end
    if seen[from .. "-" .. nonce] then return end
    seen[from .. "-" .. nonce] = true
    local armed = Prune()
    local old = armed[from]
    if old and old.nonce == nonce then return end
    -- Højst én ny fælde pr. halve cooldown fra samme ven (også hvis giverens addon er pillet ved)
    if old and time() - (old.at or 0) < Stomi.COOLDOWN / 2 then return end
    local quests = {}
    for q in ((t[12] or "") .. "~"):gmatch("(.-)~") do
        if q ~= "" and #quests < 3 then quests[#quests + 1] = q:sub(1, 40) end
    end
    local itemName = (t[11] and t[11] ~= "") and t[11]:sub(1, 50) or nil
    armed[from] = {
        from = from, nonce = nonce, kind = kind, at = time(),
        char = (t[6] and t[6] ~= "") and t[6]:sub(1, 24) or Name(from), class = t[7], zone = (t[8] or ""):sub(1, 30),
        itemId = itemName and tonumber(t[9]) or nil, quality = tonumber(t[10]), itemName = itemName, quests = quests,
    }
    Preload(armed[from].itemId)
end

-- =============================================================================
-- Prøv selv: /wc4ever stomi test loot|quest|summon (intet sendes, og et ja giver ikke stomi)
-- =============================================================================
function Stomi.TestAttack(kind)
    if active or Stomi.Busy() then return end
    -- Så ægte som muligt: en vens karakter, et rigtigt item fra din taske og en quest fra din log
    local db = WastedCoastDB
    local char, class = "Nickchar", "WARLOCK"
    for name, info in pairs(db.friends or {}) do
        if name ~= db.me and type(info) == "table" then
            for cn, c in pairs(info.chars or {}) do
                if type(cn) == "string" and cn ~= "" then char, class = cn:match("^[^%-]+") or cn, type(c) == "table" and c.class or class break end
            end
        end
        if char ~= "Nickchar" then break end
    end
    local item = Stomi.BestBagItem and Stomi.BestBagItem()
    if not item then
        -- Fra din udrustning (altid i cachen), ellers et kendt item, der findes i spilversionen
        local best
        for slotId = 1, 18 do
            local l = GetInventoryItemLink and Plain(GetInventoryItemLink("player", slotId))
            local id = type(l) == "string" and tonumber(l:match("|Hitem:(%d+)"))
            if id then
                local n, _, q = C.GAME.ItemInfo(id)
                n, q = Plain(n), Plain(q)
                if n and q and q >= 2 and (not best or q > best.q) then best = { id = id, name = n, q = q } end
            end
        end
        item = best or (C.GAME.isForever and { id = 12590, name = "Felstriker", q = 4 }
            or { id = 28830, name = "Dragonspine Trophy", q = 4 })
    end
    local myZone = GetZoneText and Plain(GetZoneText()) or ""
    local quests = MyQuests()
    local e = { from = db.me or "?", nonce = "test", kind = kind, at = time(), char = char,
                class = class, zone = (myZone == "Stormwind City") and "Ironforge" or "Stormwind City",
                itemId = item.id, quality = item.q, itemName = item.name,
                quests = { quests[1] or "The Defias Brotherhood" } }
    local a = { e = e, kind = kind, test = true }
    if kind == "loot" then ShowRoll(a, RollItem(e))
    elseif kind == "quest" then ShowQuest(a)
    elseif kind == "mob" then
        testMob = a
        Stomi.SyncAutoLoot()
        Print(L("Test: loot et mob nu. Auto-loot er slået fra, indtil du har prøvet."))
    elseif kind == "mail" then
        testMail = a
        Print(L("Test: åbn en postkasse nu."))
    else ShowSummon(a) end
end

-- /wc4ever stomitest 1-5: prøv hver fælde på dig selv
local TEST_ORDER = { "popup", "loot", "quest", "summon", "mob", "mail" }
function Stomi.TestNumber(n)
    local kind = TEST_ORDER[tonumber(n) or 0]
    if not kind then
        Print(L("Skriv |cffffd100/wc4ever stomitest 1|r til |cffffd1006|r: 1 klassisk popup, 2 fake loot-roll, 3 delt quest, 4 summon, 5 stomipose i loot-vinduet, 6 falsk mail."))
        return
    end
    if kind == "popup" then Stomi.Test() else Stomi.TestAttack(kind) end
end

-- =============================================================================
-- Menuen: højreklik på en ven under Sjov > Drilleri
-- =============================================================================
local MENU = {
    { "popup", "Klassisk popup", "Med det samme: stor JA og lille nej." },
    { "loot", "Fake loot-roll", "Når der rulles om loot i vennens gruppe. Need = stomi." },
    { "quest", "Delt quest", "Når vennen tager eller afleverer en quest i en gruppe." },
    { "summon", "Summon", "Når vennen er i en gruppe og i en anden zone end dig." },
    { "mob", "Mob-loot", "En stomipose i loot-vinduet, næste gang vennen looter et mob." },
    { "mail", "Falsk mail", "Et brev med en stomipose vedhæftet, næste gang vennen åbner en postkasse." },
}
local menu

function Stomi.ShowMenu(friend, anchor)
    if not friend or friend == WastedCoastDB.me then return end
    if not menu then
        local m = C.MakeBox("Frame", UIParent, C.COL_BG, C.COL_GOLD, "WastedCoastStomiMenu")
        m:SetSize(210, 40 + #MENU * 26)
        m:SetFrameStrata("FULLSCREEN_DIALOG")
        m:EnableMouse(true)
        m.title = C.Txt(m, "GameFontNormal")
        m.title:SetPoint("TOPLEFT", m, "TOPLEFT", 12, -10)
        m.title:SetPoint("TOPRIGHT", m, "TOPRIGHT", -26, -10)
        m.title:SetJustifyH("LEFT")
        if m.title.SetWordWrap then m.title:SetWordWrap(false) end
        m.btns = {}
        for i, it in ipairs(MENU) do
            local b = C.MakeButton(m, 186, 22, L(it[2]), function()
                m:Hide()
                ns.StomiTrap(m.friend, it[1])
            end)
            b:SetPoint("TOP", m, "TOP", 0, -32 - (i - 1) * 26)
            b.kind = it[1]
            if b.HookScript then
                b:HookScript("OnEnter", function(self)
                    if not GameTooltip then return end
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:AddLine(L(it[2]), 1, 1, 1)
                    GameTooltip:AddLine(L(it[3]), 0.8, 0.8, 0.84, true)
                    GameTooltip:Show()
                end)
                b:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
            end
            m.btns[i] = b
        end
        local close = C.MakeCloseButton(m, 18, function() m:Hide() end)
        close:SetPoint("TOPRIGHT", m, "TOPRIGHT", -4, -4)
        if UISpecialFrames then table.insert(UISpecialFrames, "WastedCoastStomiMenu") end
        menu = m
        Stomi.menu = m
    end
    menu.friend = friend
    menu.title:SetText(string.format(L("Stomi-fælde mod %s"), Name(friend)))
    menu:ClearAllPoints()
    if anchor then menu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
    else menu:SetPoint("CENTER", UIParent, "CENTER", 0, 0) end
    menu:Show()
end

-- =============================================================================
-- Statistik (v0.36): hvem falder oftest i, hvem lægger flest fælder, og hvilken fælde virker
-- Regnes ud fra db.stomi.log (alle svar, også dem, vennerne har fået). Hver fælde tæller én gang.
-- =============================================================================
-- Fælde-type ud fra lokkematen i svaret (den klassiske popups lokkemad er invite, gift, gold ...)
local TYPE_OF = { loot = "loot", quest = "quest", fsummon = "summon", mob = "mob", mail = "mail" }

function Stomi.Stats()
    local _, st = Stomi.DB()
    local victims, givers, kinds = {}, {}, {}
    local function bump(t, k, hit)
        local r = t[k] or { n = 0, y = 0 }
        t[k] = r
        r.n = r.n + 1
        if hit then r.y = r.y + 1 end
    end
    for _, e in ipairs(st.log) do
        if not e.demo and ROSTER_SET[e.from] and ROSTER_SET[e.to] then
            local hit = e.r == "y"
            bump(victims, e.to, hit)
            bump(givers, e.from, hit)
            bump(kinds, TYPE_OF[e.bait or ""] or "popup", hit)
        end
    end
    local function list(t)
        local out = {}
        for k, r in pairs(t) do out[#out + 1] = { key = k, n = r.n, y = r.y, pct = r.n > 0 and r.y / r.n or 0 } end
        return out
    end
    local v, g, k = list(victims), list(givers), list(kinds)
    -- Flest fald, flest fælder, bedste fangstprocent (ved lige: flest forsøg)
    table.sort(v, function(a, b) if a.y ~= b.y then return a.y > b.y end if a.n ~= b.n then return a.n > b.n end return a.key < b.key end)
    table.sort(g, function(a, b) if a.n ~= b.n then return a.n > b.n end if a.y ~= b.y then return a.y > b.y end return a.key < b.key end)
    table.sort(k, function(a, b) if a.pct ~= b.pct then return a.pct > b.pct end if a.n ~= b.n then return a.n > b.n end return a.key < b.key end)
    return { victims = v, givers = g, kinds = k }
end

local TYPE_NAMES = { popup = "Klassisk popup", loot = "Fake loot-roll", quest = "Delt quest", summon = "Summon",
                     mob = "Mob-loot", mail = "Falsk mail" }

local function Pct(r) return math.floor(r.pct * 100 + 0.5) .. "%" end

-- Teksten til statistik-vinduet (og /wc4ever stomistat)
function Stomi.StatsLines()
    local s = Stomi.Stats()
    local lines = {}
    local function add(x) lines[#lines + 1] = x end
    add("|cffffd100" .. L("Faldt oftest i fælden") .. "|r")
    for i, r in ipairs(s.victims) do
        if i > 8 then break end
        add(string.format(L("%d. %s: %d af %d fælder (%s)"), i, Name(r.key), r.y, r.n, Pct(r)))
    end
    if #s.victims == 0 then add(L("Ingen fælder endnu.")) end
    add(" ")
    add("|cffffd100" .. L("Lagde flest fælder") .. "|r")
    for i, r in ipairs(s.givers) do
        if i > 8 then break end
        add(string.format(L("%d. %s: %d fælder, %d fanget (%s)"), i, Name(r.key), r.n, r.y, Pct(r)))
    end
    if #s.givers == 0 then add(L("Ingen fælder endnu.")) end
    add(" ")
    add("|cffffd100" .. L("Bedste fælde") .. "|r")
    for i, r in ipairs(s.kinds) do
        add(string.format(L("%d. %s: %d af %d virkede (%s)"), i, L(TYPE_NAMES[r.key] or r.key), r.y, r.n, Pct(r)))
    end
    if #s.kinds == 0 then add(L("Ingen fælder endnu.")) end
    return lines
end

local statWin
function Stomi.ShowStats()
    if not statWin then
        local w = C.MakeBox("Frame", UIParent, C.COL_BG, C.COL_GOLD, "WastedCoastStomiStats")
        w:SetSize(360, 440)
        w:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
        w:SetFrameStrata("DIALOG")
        w:EnableMouse(true)
        if w.SetMovable then w:SetMovable(true) end
        if w.RegisterForDrag then w:RegisterForDrag("LeftButton") end
        w:SetScript("OnDragStart", function(self) if self.StartMoving then self:StartMoving() end end)
        w:SetScript("OnDragStop", function(self) if self.StopMovingOrSizing then self:StopMovingOrSizing() end end)
        w.icon = w:CreateTexture(nil, "ARTWORK")
        w.icon:SetSize(24, 24)
        w.icon:SetPoint("TOPLEFT", w, "TOPLEFT", 12, -10)
        w.icon:SetTexture(Stomi.ICON)
        w.title = C.Txt(w, "GameFontNormalLarge")
        w.title:SetPoint("LEFT", w.icon, "RIGHT", 8, 0)
        w.title:SetText(L("Stomi-statistik"))
        w.body = C.Txt(w, "GameFontHighlightSmall")
        w.body:SetPoint("TOPLEFT", w, "TOPLEFT", 16, -46)
        w.body:SetWidth(328)
        w.body:SetJustifyH("LEFT")
        if w.body.SetSpacing then w.body:SetSpacing(3) end
        local close = C.MakeCloseButton(w, 20, function() w:Hide() end)
        close:SetPoint("TOPRIGHT", w, "TOPRIGHT", -6, -6)
        if UISpecialFrames then table.insert(UISpecialFrames, "WastedCoastStomiStats") end
        statWin = w
        Stomi.statWin = w
    end
    statWin.body:SetText(table.concat(Stomi.StatsLines(), "\n"))
    statWin:Show()
end

-- =============================================================================
-- Events
-- =============================================================================
local frame = CreateFrame("Frame")
for _, ev in ipairs({ "START_LOOT_ROLL", "CHAT_MSG_LOOT", "QUEST_ACCEPTED", "QUEST_TURNED_IN", "LOOT_OPENED",
                     "LOOT_CLOSED", "LOOT_SLOT_CLEARED", "PLAYER_ENTERING_WORLD", "MAIL_SHOW", "MAIL_CLOSED" }) do
    pcall(frame.RegisterEvent, frame, ev)
end
frame:SetScript("OnEvent", function(_, event, a1)
    if not WastedCoastDB or not WastedCoastDB.me then return end
    if event == "START_LOOT_ROLL" then
        local link
        if GetLootRollItemLink and a1 then
            local ok, l = pcall(GetLootRollItemLink, a1)
            if ok then link = Plain(l) end
        end
        Stomi.OnLoot(type(link) == "string" and link or nil, true)
    elseif event == "LOOT_OPENED" then
        Stomi.OnMobLoot()
    elseif event == "LOOT_CLOSED" then
        Stomi.OnLootClosed()
    elseif event == "MAIL_SHOW" then
        Stomi.OnMailShow()
    elseif event == "MAIL_CLOSED" then
        Stomi.OnMailClosed()
    elseif event == "LOOT_SLOT_CLEARED" then
        Stomi.ReplaceSlot()
    elseif event == "PLAYER_ENTERING_WORLD" then
        Stomi.SyncAutoLoot()
    elseif event == "CHAT_MSG_LOOT" then
        local msg = Plain(a1)
        if type(msg) == "string" then
            local link = msg:match("|c%x+|Hitem:.-|h|r")
            if link and Quality(link) >= 2 then Stomi.OnLoot(link) end
        end
    else
        Stomi.OnQuest()
    end
end)
C_Timer.NewTicker(20, function()
    if WastedCoastDB and WastedCoastDB.me then
        pcall(Stomi.CheckSummon)
        pcall(Stomi.SyncAutoLoot)
    end
end)
