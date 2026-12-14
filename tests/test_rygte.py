# Test af anonym sladder (Rygte.lua): /wc4ever rygte <tekst> gemmer rygtet uden afsender og sender
# XO-beskeden efter en pause, store bogstaver bevares, grænser (længde, pr. dag, pr. dag i alt),
# modtagelse og dubletter, ødelagte beskeder, videresendelse ved fuld synk, avisen (vindue,
# Discord-tekst og siden), feltet på siden, rygte fra/til og nulstilling.
# Kør: pip install lupa && python3 tests/test_rygte.py WastedCoast [forever]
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
local function printed(s) for _, p in ipairs(PRINTS) do if p:find(s, 1, true) then return true end end end
local function xo(msg) Fire("CHAT_MSG_ADDON", "WCOAST", msg, "GUILD", "Nickchar") end
local slash = SlashCmdList["WASTEDCOAST"]

Fire("ADDON_LOADED", "WastedCoast")
local db = WastedCoastDB
db.me = "Mathias"
Fire("PLAYER_LOGIN")
RunTimers()
CLOCK = CLOCK + 1000
local R = ns.Rygte
check(R ~= nil and ns.HandleRygteMessage ~= nil and ns.RygteSlash ~= nil, "Rygte.lua er indlæst")
hb("Nick", "Nickchar", "MAGE", 34, "Westfall")
local function list() return db.rygte and db.rygte.list or {} end

-- -----------------------------------------------------------------------------
-- Skriv et rygte
-- -----------------------------------------------------------------------------
SENT, PRINTS, TIMERS = {}, {}, {}
slash("rygte Nick er BANGE for Murlocs; helt ærligt |cffff0000rød|r")
check(#list() == 1, "rygtet er gemt: " .. #list())
local e = list()[1]
check(e.text == "Nick er BANGE for Murlocs, helt ærligt /cffff0000rød/r", "store bogstaver bevares, ; og | renses: " .. tostring(e.text))
check(e.t == NOW and e.id:match("^%x+$"), "tid og id")
for k in pairs(e) do check(k == "id" or k == "t" or k == "text", "intet felt om afsenderen: " .. tostring(k)) end
check(WastedCoastPrivat.rygteN == 1, "egen tæller pr. karakter")
check(db.rygte.n == nil and db.rygte.sent == nil and db.rygte.mine == nil, "intet om dig i WastedCoastDB")
check(printed("anonymt i dagens avis") and printed("2 tilbage i dag"), "bekræftelse med antal tilbage")
check(#sentWith("XO;") == 0, "sendes ikke med det samme")
RunTimers()
local sent = sentWith("XO;")
check(#sent == 1, "sendt efter pausen: " .. #sent)
local f = split(sent[1])
check(f[2] == e.id and tonumber(f[3]) == NOW and f[4] == e.text and #f == 4, "XO;id;tid;tekst: " .. sent[1])
check(not sent[1]:find("Mathias", 1, true), "afsenderen står ikke i beskeden")
-- Vi hører vores egen besked: ingen dublet
xo(sent[1])
check(#list() == 1, "egen besked giver ingen dublet")

-- Grænser
PRINTS = {}
slash("rygte hi")
check(#list() == 1 and printed("Skriv din sladder"), "for kort")
PRINTS = {}
slash("rygte " .. string.rep("æ", R.MAX_CHARS + 1))
check(#list() == 1 and printed("for lang"), "for lang")
slash("rygte " .. string.rep("ø", 20) .. string.rep("a", R.MAX_CHARS - 20))
check(#list() == 2, "præcis max tegn med æøå er ok")
check(#list()[2].text <= R.MAX_BYTES, "under max bytes")
slash("rygte Tredje rygte")
check(#list() == 3, "tredje rygte")
PRINTS = {}
slash("rygte Fjerde rygte")
check(#list() == 3 and printed("brugt dine 3 rygter"), "højst 3 pr. dag")
-- Ny dag: tælleren starter forfra
NOW = NOW + 86400
CLOCK = CLOCK + 86400
slash("anonym Ny dag, nyt rygte")
check(#list() == 4 and WastedCoastPrivat.rygteN == 1, "ny dag nulstiller tælleren")
for _, s in ipairs(sentWith("XO;")) do check(tonumber(split(s)[3]) ~= nil, "alle XO har tid") end

-- -----------------------------------------------------------------------------
-- Modtag
-- -----------------------------------------------------------------------------
PRINTS = {}
xo("XO;abcd1234;" .. NOW .. ";Jeppe græd over sin repair-regning")
check(#list() == 5, "rygte fra en ven gemt")
check(printed("Nyt anonymt rygte") and printed("repair-regning"), "linje i chatten")
xo("XO;abcd1234;" .. NOW .. ";Jeppe græd over sin repair-regning")
check(#list() == 5, "dublet ignoreret")
PRINTS = {}
xo("XO;abcd9999;" .. (NOW - 5 * 3600) .. ";Gammel nyhed")
check(#list() == 6 and not printed("Gammel nyhed"), "ældre rygte gemmes uden chatlinje")
-- Ødelagte og ondsindede beskeder
local n0 = #list()
for _, m in ipairs({ "XO", "XO;", "XO;zz;" .. NOW .. ";hej", "XO;abcdef01;nu;hej", "XO;abcdef02;" .. NOW .. ";",
                     "XO;abcdef03;" .. (NOW + 99999) .. ";fremtid", "XO;abcdef04;" .. (NOW - 30 * 86400) .. ";gammel",
                     "XO;abcdef05;" .. NOW .. ";" .. string.rep("x", 300), "XO;" .. string.rep("a", 40) .. ";" .. NOW .. ";hej",
                     "XO;abcdef06;" .. NOW .. ".5;hej" }) do
    local ok, err = pcall(xo, m)
    check(ok, "crasher ikke: " .. m:sub(1, 40) .. " " .. tostring(err))
end
check(#list() == n0, "ødelagte beskeder gemmer intet: " .. #list())
xo("XO;abcdef07;" .. NOW .. ";farve |cff00ff00grøn")
check(list()[#list()].text == "farve /cff00ff00grøn", "farvekoder renses ved modtagelse")
-- Højst DAY_MAX om dagen i alt
for i = 1, 20 do xo(string.format("XO;%08x;%d;spam %d", 0x1000 + i, NOW, i)) end
local today = date("%Y-%m-%d", NOW)
local n = 0
for _, o in ipairs(list()) do if date("%Y-%m-%d", o.t) == today then n = n + 1 end end
check(n == R.DAY_MAX, "højst " .. R.DAY_MAX .. " pr. dag: " .. n)
PRINTS = {}
slash("rygte Kan ikke komme med")
check(printed("fuld af sladder"), "fuld avis")
check(WastedCoastPrivat.rygteN == 1, "et afvist rygte tæller ikke")

-- -----------------------------------------------------------------------------
-- Avisen
-- -----------------------------------------------------------------------------
local A = ns.Avis
local P = A.Collect()
check(#P.rygter == R.DAY_MAX, "dagens rygter i avisen: " .. #P.rygter)
check(P.rygter[1].t >= P.rygter[#P.rygter].t, "nyeste først")
local plain = A.PlainText(P)
check(plain:find("__Anonym sladder__", 1, true) and plain:find("repair-regning", 1, true), "Discord-teksten har sladderen")
check(not plain:find("Gammel nyhed", 1, true), "kun dagens rygter (efter midnat)")
A.Show(false)
check(A.ui.rygKick.shown and A.ui.rygKick.text_ == "ANONYM SLADDER", "striben i vinduet")
check(A.ui.ryg[1].t.text_:find("»", 1, true) and A.ui.ryg[1].c.text_ ~= "", "første rygte med klokkeslæt")
check(A.ui.ryg[3].t.text_:find("rygter mere", 1, true), "og N mere: " .. tostring(A.ui.ryg[3].t.text_))
-- Stille dag: rygtet bliver forsiden
check(P.lead.h == "Rygterne svirrer i Wasted Coast" and P.lead.t:find("anonym kilde", 1, true), "rygtet er forsiden på en stille dag: " .. tostring(P.lead.h))
-- Siden Sjov > Avisen med feltet
for i = 1, #ns.pages do pcall(ns.ShowTab, i) end
pcall(ns.ShowTab, 20)
if ns.RefreshUI then pcall(ns.RefreshUI) end
check(A.page.rygEdit ~= nil, "feltet til sladder findes på siden")
ns.core.EXTRA_PAGES[20].refresh()
check(rawget(A.page.rygLeft, "text_") and A.page.rygLeft.text_:find("tilbage i dag", 1, true), "siden viser, hvor mange der er tilbage")

-- rygte fra / til
slash("rygte fra")
check(db.settings.rygte == false and #A.Collect().rygter == 0, "rygte fra skjuler rygterne i avisen")
PRINTS = {}
xo("XO;abcdef08;" .. (NOW + 86400) .. ";skjult")
check(not printed("Nyt anonymt rygte"), "ingen chatlinje, når det er slået fra")
slash("rygte til")
check(db.settings.rygte == nil and #A.Collect().rygter > 0, "rygte til viser dem igen")
PRINTS = {}
slash("rygte")
check(printed("Anonym sladder") and printed("tilbage i dag"), "/wc4ever rygte uden tekst viser hjælp og dagens rygter")

-- -----------------------------------------------------------------------------
-- Videresendelse ved fuld synk, ikke ved let synk
-- -----------------------------------------------------------------------------
SENT = {}
ns.SendPrankExtras(true)
check(#sentWith("XO;") == 0, "let synk sender ingen rygter")
SENT = {}
ns.SendPrankExtras(false)
local relayed = sentWith("XO;")
check(#relayed >= 2, "fuld synk sender døgnets rygter videre: " .. #relayed)
local hasFriend = false
for _, s in ipairs(relayed) do
    if s:find("repair-regning", 1, true) then hasFriend = true end
    check(tonumber(split(s)[3]) >= NOW - R.RELAY_AGE, "kun det seneste døgn")
end
check(hasFriend, "også vennernes rygter sendes videre")

-- Feltet på siden sender også
NOW = NOW + 86400
local before = #list()
A.page.rygEdit:SetText("Frode har aldrig læst en quest-tekst")
A.page.rygEdit.scripts.OnEnterPressed(A.page.rygEdit)
check(#list() == before + 1 and list()[#list()].text == "Frode har aldrig læst en quest-tekst", "feltet gemmer rygtet")
check(A.page.rygEdit.text_ == "", "feltet tømmes bagefter")

-- Knappen nederst i avisen åbner en boks, der sender
NOW = NOW + 86400
A.Show(false)
check(A.ui.gossipBtn ~= nil, "knappen findes i avisen")
A.ShowRygteBox()
check(A.ui.rygBox.shown and A.ui.rygBoxNote.text_:find("3 tilbage i dag", 1, true), "boksen åbner med antal tilbage: " .. tostring(A.ui.rygBoxNote.text_))
before = #list()
A.ui.rygBoxEdit:SetText("Rasmus tror, at Hogger er en raid-boss")
A.ui.rygBoxEdit.scripts.OnEnterPressed(A.ui.rygBoxEdit)
check(#list() == before + 1 and not A.ui.rygBox.shown, "boksen gemmer rygtet og lukker")
check(A.ui.ryg[1].t.text_:find("Hogger", 1, true), "avisen viser rygtet med det samme")

-- Nulstilling
ns.ResetPranks()
check(#list() == 0, "nulstillet sammen med de andre drillerier")
return PASSES
'''
passes = lua.execute(TESTS, ns)
print("OK,", passes, "checks passed" + (" (forever)" if FOREVER else ""))
