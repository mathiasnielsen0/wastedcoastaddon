# Test af Guld-børsen (Boers.lua): pengebevægelser sorteres efter vindue (vendor, repair, trainer,
# fly, AH, post, handel, guild bank, loot, quest), dage, største indtægt/udgift, XB/XC-beskederne
# (send, modtag, ødelagte og gamle), siden med tooltips, demo, /wc4ever børs og nulstilling.
# Kør: pip install lupa && python3 tests/test_boers.py WastedCoast [forever]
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
lua.execute('''
TT = {}
GameTooltip.AddLine = function(_, s) TT[#TT+1] = tostring(s) end
GameTooltip.AddDoubleLine = function(_, a, b) TT[#TT+1] = tostring(a) .. " | " .. tostring(b) end
INVOICE = {}
function GetInboxInvoiceInfo(i) return INVOICE[i] end
function TakeInboxMoney(i) end
function AutoLootMailItem(i) end
function TakeTaxiNode(i) end
''')
ns = lua.table()
load_addon(lua, ADDON, ns)
G = lua.globals()

PASSES = 0
def check(cond, msg):
    global PASSES
    if not cond:
        raise SystemExit("FAIL: " + msg)
    PASSES += 1

def pump():
    for _ in range(600):
        for tk in G.TICKERS.values():
            if tk.d == 0.3: tk.f()

def sent(prefix):
    pump()
    return list(dict.fromkeys(s.msg for s in G.SENT.values() if s.msg.startswith(prefix)))

def msg(m, char="Nickchar"):
    G.Fire("CHAT_MSG_ADDON", "WCOAST", m, "GUILD", char)

lua.execute('''
Fire("ADDON_LOADED", "WastedCoast")
WastedCoastDB.me = "Mathias"
MONEY = 1000000
Fire("PLAYER_LOGIN")
RunTimers()
''')
B = ns.Boers
db = G.WastedCoastDB

def money(delta):
    G.MONEY = G.MONEY + delta
    G.Fire("PLAYER_MONEY")

def tick(s=10):
    G.CLOCK = G.CLOCK + s
    G.NOW = G.NOW + s

def mine():
    return db.boers["Mathias"]

# ---------- Måling ----------
tick(); money(5000)                       # intet åbent
check(mine().i.other == 5000, "uden vindue er det 'andet'")
G.Fire("LOOT_OPENED"); money(2500); G.Fire("LOOT_CLOSED")
check(mine().i.loot == 2500, "loot-vinduet")
tick(); G.Fire("CHAT_MSG_MONEY", "Din andel af byttet: 3 sølv"); money(300)
check(mine().i.loot == 2800, "delt loot i gruppen (CHAT_MSG_MONEY)")
tick(); G.Fire("QUEST_COMPLETE"); G.Fire("QUEST_TURNED_IN", 1, 100, 4000); money(4000); G.Fire("QUEST_FINISHED")
check(mine().i.quest == 4000, "quest-belønning")

tick(); G.Fire("MERCHANT_SHOW"); money(1500)
check(mine().i.sell == 1500, "solgt hos vendor")
money(-700)
check(mine().o.buy == 700, "købt hos vendor")
G.REPAIR_COST = 9000; G.RepairAllItems(False)
lua.execute('Fire("PLAYER_MONEY")')
check(mine().o.repair == 9000, "repair: %s" % mine().o.repair)
G.Fire("MERCHANT_CLOSED")

tick(30); G.Fire("TRAINER_SHOW"); money(-20000); G.Fire("TRAINER_CLOSED")
check(mine().o.train == 20000, "træning")
tick(30); G.Fire("TAXIMAP_OPENED"); G.TakeTaxiNode(3); G.Fire("TAXIMAP_CLOSED"); tick(1); money(-450)
check(mine().o.taxi == 450, "fly, betalt lige efter kortet lukker")
tick(30); G.Fire("AUCTION_HOUSE_SHOW"); money(-600); G.Fire("AUCTION_HOUSE_CLOSED")
check(mine().o.ah == 600, "depositum i AH")
tick(30); G.Fire("MAIL_SHOW")
G.INVOICE[1] = "seller"; G.TakeInboxMoney(1); money(250000)
check(mine().i.ah == 250000, "penge fra et AH-salg i posten")
G.INVOICE[2] = None; G.TakeInboxMoney(2); tick(5); money(1000)
check(mine().i.mail == 1000, "almindelig post")
money(-30)
check(mine().o.mail == 30, "porto")
G.Fire("MAIL_CLOSED")
tick(30); G.Fire("TRADE_SHOW"); G.Fire("TRADE_CLOSED"); tick(1); money(-50000)
check(mine().o.trade == 50000, "handel")
tick(30); G.Fire("GUILDBANKFRAME_OPENED"); money(10000); money(-3000); G.Fire("GUILDBANKFRAME_CLOSED")
check(mine().i.gbank == 10000 and mine().o.gbank == 3000, "guild bank ind og ud")
tick(30); money(-77)
check(mine().o.other == 77, "udgift uden vindue")

# Forever: vinduer via PLAYER_INTERACTION_MANAGER_FRAME_SHOW
tick(30); G.Fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 7); money(-1000); G.Fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", 7)
check(mine().o.train == 21000, "trainer på den moderne motor")

# Logout-nul uden vindue tæller ikke, og beløbet bagefter heller ikke som indtægt
tick(30); before_other = mine().o.other
save = G.MONEY
G.MONEY = 0; G.Fire("PLAYER_MONEY")
G.MONEY = save; G.Fire("PLAYER_MONEY")
check(mine().o.other == before_other and mine().i.other == 5000, "0 fra spillet ved logout ignoreres")

check(mine().bi.v == 250000 and mine().bi.k == "ah", "største indtægt")
check(mine().bo.v == 50000 and mine().bo.k == "trade", "største udgift")
day = B.Day()
row = db.boersDay["Mathias"][day]
check(row.i > 0 and row.o > 0, "dagens tal")

st = B.Stats("Mathias")
check(st.inc == 5000 + 2800 + 4000 + 1500 + 250000 + 1000 + 10000, "ind i alt: %d" % st.inc)
check(st.topi == "ah", "største kilde")
check(st.net == st.inc - st.out, "netto")

# ---------- Synk ----------
G.SENT = lua.table()
G.RunTimers()
xb = sent("XB;Mathias;")
check(len(xb) == 1, "XB sendes 30 sek. efter en ændring: %s" % xb)
check(len(xb[0]) <= 255, "XB under 255 tegn")
parts = xb[0].split(";")
check(parts[4].split(",")[3] == "2500", "AH i sølv i XB: %s" % parts[4])
check(parts[6].startswith("2500:ah:"), "største indtægt i XB")
check(len(sent("XC;Mathias;%d=" % day)) == 1, "dagene sendes (XC)")
G.SENT = lua.table()
ns.SendMyExtras(False)
check(len(sent("XB;Mathias;")) == 1, "XB med i den fulde synk")

# Det længste mulige XB holder sig under 255 tegn
lua.globals().ns_B = B
lua.execute('''
local e = { t = NOW, since = NOW, i = {}, o = {} }
for _, k in ipairs(ns_B.IN_CATS) do e.i[k] = 9999999999 end
for _, k in ipairs(ns_B.OUT_CATS) do e.o[k] = 9999999999 end
e.bi = { v = 9999999999, k = "gbank", t = NOW } e.bo = { v = 9999999999, k = "repair", t = NOW }
WastedCoastDB.boers.Rasmus = e
LONG = ns_B.Serialize("Rasmus")
WastedCoastDB.boers.Rasmus = nil
''')
check(len(G.LONG) <= 255, "værst tænkelige XB: %d tegn" % len(G.LONG))

# Modtag fra en ven
now = G.NOW
msg("XB;Nick;%d;%d;100,0,50,0,0,0,0,7;20,0,0,3,0,0,0,0,0;100:loot:%d;20:repair:%d" % (now, now - 86400, now, now))
n = db.boers["Nick"]
check(n and n.i.loot == 10000 and n.i.sell == 5000 and n.i.other == 700, "XB modtaget")
check(n.o.repair == 2000 and n.o.taxi == 300 and n.bi.k == "loot", "udgifter og største modtaget")
msg("XB;Nick;%d;0;1,1,1,1,1,1,1,1;1,1,1,1,1,1,1,1,1;;" % (now - 50))
check(db.boers["Nick"].i.loot == 10000, "en ældre XB overskriver ikke")
msg("XB;Nick;%d;0;5,0,0,0,0,0,0,0,0,9,9;1;;" % (now + 5))
check(db.boers["Nick"].i.loot == 500 and db.boers["Nick"].o.repair == 100, "nyere kategorier og manglende felter tåles")
for bad in ["XB;Nick", "XB;Nick;x;1;1;1", "XB;Nick;%d;1;abc;1" % (now + 9), "XB;Ukendt;%d;1;1;1" % (now + 9),
            "XB;Nick;%d;1;-5;1" % (now + 9), "XB;Nick;%d;1;1e400;1" % (now + 9), "XB;Mathias;%d;1;1;1" % (now + 9),
            "XC;Nick", "XC;Nick;abc", "XC;Ukendt;%d=1:1" % day, "XC;Nick;99999999=1:1"]:
    msg(bad)
check(db.boers["Nick"].i.loot == 500, "ødelagte beskeder gør intet")
check(db.boers["Mathias"].i.ah == 250000, "en besked om mig selv ignoreres")
check(db.boers["Ukendt"] is None, "ukendt ven ignoreres")
msg("XC;Nick;%d=100:50,%d=1:2" % (day, day - 1))
check(db.boersDay["Nick"][day].i == 10000 and db.boersDay["Nick"][day].o == 5000, "XC modtaget")
msg("XC;Nick;%d=10:500" % day)
check(db.boersDay["Nick"][day].i == 10000 and db.boersDay["Nick"][day].o == 50000, "dagens tal vokser kun")
check(db.boersDay["Nick"][99999999] is None, "dag i fremtiden ignoreres")

# ---------- Siden, tooltips og kommando ----------
lua.execute('''
local ns = ...
ns.frame:Show()
ns.ShowTab(22)
ns.RefreshUI()
for _, r in ipairs(ns.Boers.ui.rows) do if rawget(r, "data") and r.scripts.OnEnter then r.scripts.OnEnter(r) end end
''', ns)
facts = B.ui.facts.text_
check("Børshajen" in facts, "børsnyt: %s" % facts)
check(any("Auktionshuset" in s for s in G.TT.values()), "tooltip med kategorier")
G.PRINTS = lua.table()
G.SlashCmdList["WASTEDCOAST"]("børs")
out = "\n".join(G.PRINTS.values())
check("Guld-børsen" in out and "Nick" in out, "/wc4ever børs: %s" % out)

# ---------- Demo og nulstilling ----------
G.SlashCmdList["WASTEDCOAST"]("demo")
check(any(e.demo for e in db.boers.values() if e.demo), "demo laver tal")
G.SENT = lua.table()
ns.SendMyExtras(False)
check(all(m.startswith("XB;Mathias;") for m in sent("XB;")), "demo sendes aldrig")
G.SlashCmdList["WASTEDCOAST"]("demo slut")
check(not any(e.demo for e in db.boers.values()), "demo fjernet")
check(db.boers["Nick"].i.loot == 500, "rigtige tal bliver")
ns.ResetPranks()
check(len(list(db.boers.keys())) == 0 and len(list(db.boersDay.keys())) == 0, "nulstilling")

print("OK,", PASSES, "checks passed", "(forever)" if FOREVER else "")
