local _, ns = ...
local L = ns.L

-- =============================================================================
-- BiS-status på Gear-siden (v0.45)
--   Item level siger ikke meget om, hvor godt gearet er. Derfor slår vi hvert stykke udstyr op
--   i LoonBiS (addonet "Loon Best In Slot", globalt LBIS), og Gear-siden viser en lille bjælke
--   med én firkant pr. slot i LoonBiS' farver:
--     4 = Raid BiS, 3 = Raid alt, 2 = Pre-raid BiS, 1 = Pre-raid alt, 0 = ikke på listen,
--     "-" = tomt slot.
--   * Hver ven regner sin egen status ud med den spec, de har valgt i LoonBiS (/bis). Er den
--     valgte spec en anden klasses, eller har de ikke valgt nogen, tages den spec af deres
--     klasse, som flest af deres ting står på listen for.
--   * Har vennen ikke LoonBiS, men du har, regner du den ud hos dig selv ud fra deres item-id'er
--     (med den spec af klassen, der passer bedst).
--   * Ingen af jer har LoonBiS: så står der bare "ingen LoonBiS".
--
-- Beskeden er den gamle E-besked med tre nye felter sidst (gamle versioner ignorerer dem):
--   E;ven;karakter;ilvl×10;manglende enchants;manglende gems (altid 0 i Forever);tid;
--     bis-koder (ét tegn pr. slot);spec;item-id'er (kommasepareret, tomt = intet i slottet)
-- db: c.gear = { il, me, mg, t, bis = "4321-0...", spec = "Fury", ids = "12640,,15063,..." }
-- =============================================================================

local C = ns.core

local Bis = {}
ns.Bis = Bis

-- Samme rækkefølge som GEAR_SLOTS i kernen
Bis.SLOTS = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 }

-- Farver og navne pr. kode (LoonBiS' egne betegnelser)
Bis.TIERS = {
    ["4"] = { hex = "ff8000", label = "Raid BiS" },
    ["3"] = { hex = "a335ee", label = "Raid alt" },
    ["2"] = { hex = "0070dd", label = "Pre-raid BiS" },
    ["1"] = { hex = "1eff00", label = "Pre-raid alt" },
    ["0"] = { hex = "4a4a52" },
}
Bis.ORDER = { "4", "3", "2", "1", "0" }

function Bis.TierLabel(code)
    if code == "0" then return L("Ikke på listen") end
    local t = Bis.TIERS[code]
    return t and t.label or "?"
end

function Bis.RGB(code)
    local hex = (Bis.TIERS[code] or Bis.TIERS["0"]).hex
    return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
end

local function Loon()
    local lbis = rawget(_G, "LBIS")
    if type(lbis) ~= "table" or type(lbis.ClassSpec) ~= "table" or type(lbis.ItemsBySpecAndId) ~= "table" then return nil end
    if not next(lbis.ItemsBySpecAndId) then return nil end   -- LoonBiS har ikke indlæst sine guides endnu
    return lbis
end
Bis.Loon = Loon

function Bis.Available() return Loon() ~= nil end

-- "WARRIOR" -> LoonBiS' (lokaliserede) klassenavn
local function LoonClass(lbis, classFile)
    if type(classFile) ~= "string" or classFile == "" then return nil end
    local english = classFile:sub(1, 1):upper() .. classFile:sub(2):lower()
    local Lb = type(lbis.L) == "table" and lbis.L or {}
    return Lb[english] or english
end

-- En guide-post -> kode. PreRaid-listen er "pre", alt andet (Raid og egne lister) er raid
local function EntryCode(lbis, entry)
    local preName = (type(lbis.L) == "table" and lbis.L["PreRaid"]) or "PreRaid"
    local pre = entry.GearSet == preName or entry.GearSet == "PreRaid"
    local bis = tostring(entry.Rank or entry.Bis or ""):upper():find("BIS", 1, true) ~= nil
    if pre then return bis and 2 or 1 end
    return bis and 4 or 3
end

-- itemId -> bedste kode for én spec (bygges, når der spørges, og gemmes et minut)
local cache, cacheAt = {}, 0
local function SpecIndex(lbis, specId)
    local now = GetTime and GetTime() or 0
    if now - cacheAt > 60 then cache, cacheAt = {}, now end
    if cache[specId] then return cache[specId] end
    local idx = {}
    for _, entry in pairs(lbis.ItemsBySpecAndId[specId] or {}) do
        local id = type(entry) == "table" and tonumber(entry.Id)
        if id then
            local code = EntryCode(lbis, entry)
            if code > (idx[id] or 0) then idx[id] = code end
        end
    end
    cache[specId] = idx
    return idx
end
function Bis.ClearCache() cache, cacheAt = {}, 0 end

local function Codes(idx, ids)
    local out, score = {}, 0
    for i = 1, #Bis.SLOTS do
        local id = ids[i]
        if id and id > 0 then
            local code = idx[id] or 0
            out[i] = tostring(code)
            score = score + code
        else
            out[i] = "-"
        end
    end
    return table.concat(out), score
end

-- Specs for en klasse, sorteret så det er det samme valg hver gang
local function ClassSpecs(lbis, classFile)
    local cls = LoonClass(lbis, classFile)
    local list = {}
    for specId, spec in pairs(lbis.ClassSpec) do
        if type(spec) == "table" and spec.Class == cls and lbis.ItemsBySpecAndId[specId] then
            list[#list + 1] = specId
        end
    end
    table.sort(list)
    return list
end

-- ids: { [1..17] = itemId eller 0 }. preferred: LoonBiS-specnavn ("Warrior: Fury") eller nil.
-- Returnerer koder og specnavn, eller nil hvis LoonBiS ikke er der (eller klassen er ukendt).
function Bis.Evaluate(classFile, ids, preferred)
    local lbis = Loon()
    if not lbis or type(ids) ~= "table" then return nil end
    local specs = ClassSpecs(lbis, classFile)
    if #specs == 0 then return nil end
    local chosen
    if type(preferred) == "string" and type(lbis.NameToSpecId) == "table" then
        local id = lbis.NameToSpecId[preferred]
        for _, s in ipairs(specs) do if s == id then chosen = id end end
    end
    local codes, best
    if chosen then
        codes = Codes(SpecIndex(lbis, chosen), ids)
    else
        for _, specId in ipairs(specs) do
            local c, score = Codes(SpecIndex(lbis, specId), ids)
            if not best or score > best then best, codes, chosen = score, c, specId end
        end
    end
    local spec = lbis.ClassSpec[chosen]
    local name = spec and spec.Spec ~= "" and spec.Spec or (spec and spec.Class) or ""
    return codes, (C.Clean(name):gsub(",", " "):sub(1, 24))
end

-- Dine egne: brug den spec, du har valgt i LoonBiS
function Bis.ForPlayer(ids)
    local _, class = UnitClass("player")
    local settings = rawget(_G, "LBISSettings")
    local pref = type(settings) == "table" and settings.SelectedSpec or nil
    local ok, codes, spec = pcall(Bis.Evaluate, class, ids, pref)
    if ok then return codes, spec end
end

function Bis.ParseIds(s)
    local ids = {}
    local i = 0
    for v in (tostring(s or "") .. ","):gmatch("([^,]*),") do
        i = i + 1
        if i > #Bis.SLOTS then break end
        ids[i] = tonumber(v) or 0
    end
    return ids
end

-- Gyldig kodestreng fra en ven (kun 0-4 og "-", præcis ét tegn pr. slot)
function Bis.ValidCodes(s)
    s = tostring(s or "")
    if #s ~= #Bis.SLOTS or s:find("[^0-4%-]") then return nil end
    return s
end

-- Status til visning: vennens egen udregning, ellers din (hvis du har LoonBiS og deres item-id'er)
-- Returnerer koder, spec, kilde ("ven"/"lokal") eller nil.
function Bis.Status(g, classFile)
    if type(g) ~= "table" then return nil end
    local own = Bis.ValidCodes(g.bis)
    if own then return own, g.spec, "ven" end
    if g.ids and g.ids ~= "" then
        local ok, codes, spec = pcall(Bis.Evaluate, classFile, Bis.ParseIds(g.ids))
        if ok and codes then return codes, spec, "lokal" end
    end
end

-- Antal pr. kode, antal udfyldte slots og point (til sortering)
function Bis.Count(codes)
    local n, filled, score = { ["0"] = 0, ["1"] = 0, ["2"] = 0, ["3"] = 0, ["4"] = 0 }, 0, 0
    for ch in tostring(codes or ""):gmatch(".") do
        if n[ch] then
            n[ch] = n[ch] + 1
            filled = filled + 1
            score = score + tonumber(ch)
        end
    end
    return n, filled, score
end

function Bis.Score(g, classFile)
    local codes = Bis.Status(g, classFile)
    if not codes then return -1 end
    local _, _, score = Bis.Count(codes)
    return score
end

-- Tilfældige koder til demo-data (højere level giver bedre gear)
function Bis.Demo(level)
    local out = {}
    local good = math.max(0, ((level or 0) - 50) / 10)
    for i = 1, #Bis.SLOTS do
        if i == 16 and math.random() < 0.4 then
            out[i] = "-"
        elseif math.random() < good then
            out[i] = tostring(math.random(1, 4))
        else
            out[i] = "0"
        end
    end
    return table.concat(out)
end
