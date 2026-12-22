local _, ns = ...

-- =============================================================================
-- Samlet loot fra lave dungeons (v0.47)
--   Når en ven farmer en dungeon, der er langt under deres eget level (fx level 60 i
--   Zul'Farrak), ville hver eneste rare give sin egen nyhed, toast og lyd. I stedet bliver
--   lootet fra den tur samlet til én linje i nyhederne (bande-baren og nyhedspanelet):
--     "Mathias fik 14 ting i Zul'Farrak"
--   Musen over linjen viser tingene. Alt loot gemmes og tæller stadig i Loot-fanen, rolls,
--   avisen og sladderen; det er kun nyhederne, der bliver kortere, og der kommer ingen toast,
--   chat-linje eller lyd for de enkelte ting (heller ikke for epics).
--
-- Reglen: dungeonens level er det højeste mob-level, vi kender for den: fra tabellen nedenfor
--   (slutbossens level i de klassiske dungeons) eller fra mobs, du har set derinde (target, musen
--   over og navneplader), hvis de er højere. Det sidste fanger Forevers nye og ombyggede dungeons.
--   Er dit level mindst Lavloot.GAP (10) over dungeonens, er lootet "lavt". Kun party-dungeons,
--   aldrig raids. Kendes dungeonens level ikke, vises lootet som altid.
--   Eksempel: Zul'Farrak har level 48 (Chief Ukorz Sandscalp), så det gælder fra level 58.
--
-- Besked: den gamle L-besked med et nyt felt sidst (ældre versioner overser det):
--   L;id;ven;karakter;klasse;item;kvalitet;hvordan;kontekst;zone;tid;navn;lav ("1" eller tomt)
-- db: hvert loot-event i db.loot kan have lo = true. Intet andet gemmes; de sete mob-levels
--   huskes kun, mens du er logget ind.
-- En tur = samme ven og samme zone, uden mere end Lavloot.RUN_GAP sekunder mellem to ting.
-- =============================================================================

local C = ns.core
local GAME = C.GAME

local Lav = {}
ns.Lavloot = Lav

Lav.GAP = 10            -- så mange levels over dungeonen, før lootet samles
Lav.RUN_GAP = 3600      -- mere end en time mellem to ting = en ny tur
Lav.TIP_MAX = 15        -- så mange ting står i tooltippen

local function Key(s) return (tostring(s or ""):lower():gsub("[^%w]", ""):gsub("^the", "")) end

-- Klassiske dungeons: slutbossens (eller de højeste mobs') level
local LEVELS = {
    ["Ragefire Chasm"] = 16,
    ["The Deadmines"] = 21,
    ["Wailing Caverns"] = 22,
    ["Shadowfang Keep"] = 26,
    ["Blackfathom Deeps"] = 29,
    ["Stormwind Stockade"] = 30,
    ["The Stockade"] = 30,
    ["Gnomeregan"] = 34,
    ["Razorfen Kraul"] = 33,
    ["Scarlet Monastery"] = 42,
    ["Razorfen Downs"] = 41,
    ["Uldaman"] = 47,
    ["Zul'Farrak"] = 48,
    ["Maraudon"] = 51,
    ["The Temple of Atal'Hakkar"] = 55,
    ["Sunken Temple"] = 55,
    ["Blackrock Depths"] = 59,
    ["Blackrock Spire"] = 62,
    ["Dire Maul"] = 61,
    ["Stratholme"] = 62,
    ["Scholomance"] = 61,
}
Lav.LEVELS = {}
for name, lvl in pairs(LEVELS) do Lav.LEVELS[Key(name)] = lvl end

local seen = {}   -- Key(dungeon) -> højeste mob-level set derinde (kun denne session)
Lav.seen = seen

local function Num(v)
    v = GAME.Plain(v)
    return type(v) == "number" and v or nil
end

-- Den dungeon (party-instans), du står i, eller nil
local function CurrentDungeon()
    local inInst, kind = IsInInstance()
    if not GAME.Plain(inInst) or kind ~= "party" then return nil end
    local name = GetInstanceInfo and GAME.Plain((GetInstanceInfo()))
    if type(name) ~= "string" or name == "" then name = GAME.Plain(GetZoneText and GetZoneText()) end
    if type(name) ~= "string" or name == "" then return nil end
    return name
end

-- Husk en fjendtlig mobs level (spillere og venlige NPC'er tæller ikke)
function Lav.NoteUnit(unit)
    pcall(function()
        if not (UnitExists and GAME.Plain(UnitExists(unit))) then return end
        if UnitIsPlayer and GAME.Plain(UnitIsPlayer(unit)) ~= false then return end
        if UnitCanAttack and GAME.Plain(UnitCanAttack("player", unit)) ~= true then return end
        local dungeon = CurrentDungeon()
        if not dungeon then return end
        local lvl = Num(UnitLevel(unit))
        if not lvl or lvl == 0 then return end
        if lvl < 0 then
            -- Kranie: mindst 10 levels over dig, så dungeonen er aldrig "lav"
            lvl = (Num(UnitLevel("player")) or GAME.maxLevel) + Lav.GAP
        end
        local k = Key(dungeon)
        if not seen[k] or lvl > seen[k] then seen[k] = lvl end
    end)
end

-- Dungeonens level: det højeste af tabellen og det, vi har set. nil = ukendt.
function Lav.DungeonLevel(name)
    if not name then return nil end
    local k = Key(name)
    local a, b = Lav.LEVELS[k], seen[k]
    if a and b then return math.max(a, b) end
    return a or b
end

-- Er lootet, du får lige nu, fra en dungeon langt under dit level?
function Lav.IsLow()
    local ok, low = pcall(function()
        local dungeon = CurrentDungeon()
        local dl = Lav.DungeonLevel(dungeon)
        local pl = Num(UnitLevel("player"))
        return dl ~= nil and pl ~= nil and pl - dl >= Lav.GAP
    end)
    return ok and low == true
end

-- Deler loot-events (samme ven, allerede filtreret) op i ture: samme zone, højst RUN_GAP mellem
-- to ting. Returnerer { { zone, list = { ev, ... } (ældst først), t = sidste tid }, ... }
function Lav.Runs(events)
    local byZone, order = {}, {}
    for _, ev in ipairs(events) do
        local z = ev.zone or ""
        if not byZone[z] then byZone[z] = {} order[#order + 1] = z end
        table.insert(byZone[z], ev)
    end
    local runs = {}
    for _, z in ipairs(order) do
        local list = byZone[z]
        table.sort(list, function(a, b)
            if (a.time or 0) ~= (b.time or 0) then return (a.time or 0) < (b.time or 0) end
            return tostring(a.id) < tostring(b.id)
        end)
        local cur
        for _, ev in ipairs(list) do
            if not cur or (ev.time or 0) - cur.t > Lav.RUN_GAP then
                cur = { zone = z, list = {}, t = ev.time or 0 }
                runs[#runs + 1] = cur
            end
            cur.list[#cur.list + 1] = ev
            cur.t = ev.time or 0
        end
    end
    return runs
end

-- Tooltip-linjerne for en tur: de nyeste ting først
function Lav.TipLines(run)
    local out = {}
    local n = #run.list
    for i = n, math.max(1, n - Lav.TIP_MAX + 1), -1 do
        local ev = run.list[i]
        local how = (ev.how == "need" or ev.how == "greed" or ev.how == "de") and C.HOW_LABEL and C.HOW_LABEL[ev.how]
        out[#out + 1] = C.LootLink(ev) .. (how and (" |cff9aa0a6(" .. how .. ")|r") or "")
    end
    if n > Lav.TIP_MAX then
        out[#out + 1] = "|cff888888" .. string.format(ns.L("... og %d mere"), n - Lav.TIP_MAX) .. "|r"
    end
    return out
end

do
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_TARGET_CHANGED")
    f:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
    f:RegisterEvent("NAME_PLATE_UNIT_ADDED")
    f:SetScript("OnEvent", function(_, event, unit)
        if event == "PLAYER_TARGET_CHANGED" then Lav.NoteUnit("target")
        elseif event == "UPDATE_MOUSEOVER_UNIT" then Lav.NoteUnit("mouseover")
        elseif type(unit) == "string" then Lav.NoteUnit(unit) end
    end)
end
