-- ===== Raketen selbst lenken =====
-- Zwei Menschen, je einer in jedem Team, die Bots halten still. Gelenkt wird wie im Spiel: nur mit der Richtung, 15-mal je Sekunde.
M.studio = true
workspace:SetAttribute("TestModus", "rk")
workspace:SetAttribute("PauseStart", 3)
local RD, R = holen("shared/RaketenDaten"), holen("shared/Regeln")
RD.ZEIT = 1e6 -- nur hier: Es soll nicht mitten in den Prüfungen Schluss sein
local Sp = game:GetService("Players")
skript("server/Main", sv)
local Kampf, RKs, Netz = geladen["server/Kampf"], geladen["server/Raketen"], geladen["shared/Netz"]
M.karte = function() return geladen["server/Karten"].ordner end
local ich, gast = M.spieler("Tester", 1001, true), M.spieler("Gast", 1002, false)
for _, sp in { ich, gast } do Sp.PlayerAdded:Fire(sp) end
local stand: any = nil
Netz.holen("Stand").OnClientEvent:Connect(function(s) stand = s end)
local Aktion = Netz.holen("Aktion")
local MIT_CLIENT = holen("client/Raketenbild").ziel ~= nil -- (am Stand davor gibt es das alles nicht: Dort ist jede Prüfung rot, nicht das Skript kaputt)
skript("client/Main", cl)
local t0 = M.jetzt()
while not (stand and stand.phase == "spiel") and M.jetzt() - t0 < 60 do M.lauf(0.25) end
pruefe("Raketenkrieg mit zwei Menschen beginnt", stand ~= nil and stand.phase == "spiel" and stand.modus == "rk", stand and stand.modus)
for _, q in Kampf.liste do
	if q.bot then q.stunBis, q.rk.kaufAb = 1e9, 1e9 end
end
RKs.t = 0
-- Die Prüfungen 1 bis 8 lenkt der Gast: Beim Tester läuft der Spieler-Teil mit und schickte seine eigenen Meldungen dazwischen (dafür Prüfung 9)
local k, ander = Kampf.von(gast), Kampf.von(ich)
if k.team == ander.team then ander.team = 1 - k.team end
local s, es = RKs.seiten[k.team + 1], RKs.seiten[2 - k.team]
local L = R.RK_LENK or { allein = 0.6, feld = 45, tempo = 26, fest = 0.6 }
local V3 = M.Vector3
local SPATZ, HAMMER, SCHWARM, EMP, TITAN, MAGNET, HEULER = 5, 6, 7, 8, 9, 13, 14
local FLAK, TURM = 1, 0

local bots: any = nil -- ein Bot im selben Team: Seine Raketen lenkt niemand
for _, q in Kampf.liste do
	if q.bot and q.team == k.team then bots = q end
end
local function sauber()
	bots.schrott = 9000
	for _, r in RKs.raketen do r.tot = true end
	RKs.schuesse = {}
	M.lauf(0.4)
	for _, q in { s, es } do
		q.hp, q.sh, q.emp, q.rkv = q.mhp, 0, 0, {}
		for _, sl in q.slots do
			if sl.b then RKs.bauSchaden(sl.b, 1e9, nil) end
		end
	end
	for _, z in RKs.feuer do z.t = z.T end
	for _, q in { k, ander } do
		q.schrott, q.schutzBis, q.stillSek = 9000, M.jetzt() + 1e6, 0
		if not q.lebt then
			local t = M.jetzt()
			while not q.lebt and M.jetzt() - t < 12 do M.lauf(0.25) end
		end
	end
	if RKs.lenkt then RKs.lenkt = {} end
end
local function letzte(): any
	return RKs.raketen[#RKs.raketen]
end
local function lenkt(q: any): any
	return RKs.lenkt and RKs.lenkt[q]
end
local function melden(q: any, x: any, z: any)
	Aktion.OnServerEvent:Fire(q.spieler, "rkLenk", x, z)
end
-- Lenkt die Rakete von q auf einen Ort zu, bis nichts mehr fliegt. Antwort: kleinster Abstand des Zielpunkts am Ende
local function fuehren(q: any, wohin: Vector3, sek: number?, jeTakt: (() -> ())?): number?
	local ab, zuletzt = M.jetzt(), nil
	local naechst = 0
	while #RKs.raketen > 0 and M.jetzt() - ab < (sek or 30) do
		M.lauf(0.05, function()
			q.stillSek = 0
			if M.jetzt() >= naechst then
				naechst = M.jetzt() + 1 / 15
				local salve = lenkt(q)
				if salve and salve.lenk then
					local v = (wohin - salve.lenk.ziel) / 6
					v = V3.new(v.X, 0, v.Z)
					if v.Magnitude > 1 then v = v.Unit end
					melden(q, v.X, v.Z)
					zuletzt = (V3.new(wohin.X, 0, wohin.Z) - V3.new(salve.lenk.ziel.X, 0, salve.lenk.ziel.Z)).Magnitude
				end
			end
			if jeTakt then jeTakt() end
		end)
	end
	return zuletzt
end
local function warten()
	fuehren({ spieler = gast }, V3.zero)
end
local function schaden(): number
	return math.floor(es.mhp - es.hp + 0.5)
end

-- 1) Treffen
sauber()
local g = RKs.kaufen(k, HAMMER)
local r = letzte()
local start = r and (r.p1 - es.pos).Magnitude or 0
pruefe("Lenken: Nach dem Kauf führt der Käufer die Rakete, der Zielpunkt liegt erst neben dem Kern", g == "" and lenkt(k) ~= nil and start > 15 and start <= L.feld, string.format("%.1f Studs", start))
fuehren(k, es.pos)
local voll = schaden()
pruefe("Lenken: Genau auf den Kern gelenkt macht sie vollen Schaden", start > 15 and voll == RD.RAKETEN[2].dmg, voll)
sauber()
RKs.kaufen(k, HAMMER)
warten()
local allein = schaden()
pruefe("Lenken: Wer nicht lenkt, trifft den Kern auch, aber nur mit 60 %", math.abs(allein - RD.RAKETEN[2].dmg * 0.6) < 2, allein)
sauber()
RKs.kaufen(k, HAMMER)
M.lauf(3, function() melden(k, 0.5, 0.1) end)
melden(k, false)
local los = lenkt(k) == nil
warten()
pruefe("Lenken: Loslassen – sie fliegt allein weiter, trifft die Basis, 60 % Wirkung", los and schaden() > 200 and schaden() <= RD.RAKETEN[2].dmg * 0.6 + 1, schaden())
sauber()
RKs.kaufen(bots, HAMMER)
warten()
pruefe("Bots zielen wie immer: voller Schaden, ohne dass jemand lenkt", schaden() == RD.RAKETEN[2].dmg and allein < schaden(), schaden())

-- 2) Daneben und andere Ziele
sauber()
RKs.kaufen(ander, FLAK)
RKs.kaufen(ander, TURM)
for _, sl in es.slots do
	if sl.b and sl.b.art == 2 then RKs.bauSchaden(sl.b, 1e9, nil) end
end
local turm: any = nil
for _, sl in es.slots do
	if sl.b then turm = sl.b end
end
turm.warte = 1e9
RKs.kaufen(k, HAMMER)
fuehren(k, turm.pos)
pruefe("Lenken: Genau auf den Geschützturm – er ist zerstört, der Kern bekommt nur, was ihn aus der Entfernung erreicht", turm.hp <= 0 and schaden() < voll * 0.75 and lenkt(k) == nil and start > 15, "Turm " .. math.floor(turm.hp) .. ", Kern " .. schaden())
sauber()
RKs.kaufen(k, SPATZ)
fuehren(k, es.pos + (V3.zero - es.pos).Unit * 40)
pruefe("Lenken: Weit neben den Kern gelenkt macht sie dort keinen Schaden", schaden() == 0 and #RKs.raketen == 0, schaden())

-- 3) Unsinn und Betrug
sauber()
RKs.kaufen(k, HAMMER)
r = letzte()
local T0, gut = r.T, true
M.lauf(1.2)
for _, w in { { 0 / 0, 0 }, { 0, 0 / 0 }, { math.huge, 0 }, { 5, 0 }, { "1", 0 }, { nil, nil }, { {}, {} }, { true, 1 }, { V3.new(1, 0, 0), 0 } } do
	local ok = pcall(melden, k, w[1], w[2])
	local sa = lenkt(k)
	if not ok or not sa or sa.lenk.wunsch.Magnitude > 0 then gut = false end
end
pruefe("Betrug: Keine Zahl, unendlich, zu groß oder etwas anderes – nichts davon lenkt", gut and lenkt(k) ~= nil)
local weit, eng, vor = 0, 0, r.p1
local zVor = r.p1
M.lauf(3, function()
	for _ = 1, 10 do melden(k, 1, 1) end
	local d = (r.p1 - vor).Magnitude
	weit = math.max(weit, (r.p1 - es.pos).Magnitude)
	eng = math.max(eng, d)
	vor = r.p1
end)
local kk = geladen["server/Karten"].aktuell
pruefe("Betrug: Wer flutet und immer nach außen drückt, kommt nicht schneller und nicht aus der Gegner-Basis oder der Karte", MIT_CLIENT and (r.p1 - zVor).Magnitude > 3 and eng <= (L.tempo + 7) * 0.2 + 0.1 and weit <= L.feld + 0.1 and math.abs(r.p1.X) <= kk.w / 2 and math.abs(r.p1.Z) <= kk.h / 2, string.format("je Bild höchstens %.1f, weg vom Kern höchstens %.1f", eng, weit))
pruefe("Betrug: Die Flugzeit bleibt, egal was gelenkt wird", r.T == T0 and lenkt(k) ~= nil, r.T)
local pVor = lenkt(k) and lenkt(k).lenk.wunsch
melden(ander, -1, -1)
melden(ander, false)
pruefe("Betrug: Ein anderer kann die Rakete weder lenken noch loslassen", lenkt(k) ~= nil and lenkt(k).lenk.wunsch == pVor)
warten()

-- 4) Mehrere
sauber()
RKs.kaufen(k, HAMMER)
local erste = letzte()
M.lauf(0.3)
RKs.kaufen(k, SPATZ)
local zweite = letzte()
fuehren(k, es.pos + V3.new(0, 0, 0))
pruefe("Zwei Raketen: Gelenkt wird nur die erste, die zweite fliegt allein (60 %)", start > 15 and math.abs(schaden() - (800 + 260 * 0.6)) < 2 and erste ~= zweite, schaden())
sauber()
RKs.kaufen(k, SCHWARM)
local zahl, p1 = #RKs.raketen, {}
fuehren(k, es.pos, nil, function()
	for _, q in RKs.raketen do p1[q.i + 1] = q.p1 end
end)
local mitte = V3.zero
for i = 1, 6 do mitte += (p1[i] or V3.zero) / 6 end
pruefe("Schwarm: Alle sechs folgen der ersten und schlagen verstreut um ihr Ziel ein", start > 15 and zahl == 6 and p1[1] ~= p1[2] and (mitte - es.pos).Magnitude < 9 and schaden() > 400 and schaden() <= 900, schaden())
-- (seine acht Raketen streuen: Eine Salve allein macht 50 bis 125 Schaden, eine gelenkte 85 bis 200. Darum zählt der Mittelwert aus sechs, nicht ein Paar.)
local hAllein, hGelenkt = 0, 0
for _ = 1, 6 do
	sauber()
	RKs.kaufen(k, HEULER)
	warten()
	hAllein += schaden() / 6
	sauber()
	RKs.kaufen(k, HEULER)
	fuehren(k, es.pos)
	hGelenkt += schaden() / 6
end
pruefe("Heuler: gelenkt mehr als allein", start > 15 and hGelenkt > hAllein * 1.2, string.format("%.0f → %.0f", hAllein, hGelenkt))
sauber()
RKs.kaufen(ander, FLAK)
RKs.kaufen(k, EMP)
fuehren(k, es.pos)
local eVoll = es.emp
sauber()
RKs.kaufen(k, EMP)
warten()
pruefe("EMP: allein legt es die Abwehr nur 60 % so lange lahm", eVoll > 11 and es.emp > 6 and es.emp < 7.3, string.format("%.1f s, gelenkt %.1f s", es.emp, eVoll))

-- 5) Tod, Gehen, Verbindung weg
sauber()
RKs.kaufen(k, HAMMER)
M.lauf(2, function() melden(k, 0.4, 0) end)
local frueh = lenkt(k) ~= nil
k.schutzBis = 0
Kampf.tot(k, nil, false)
M.lauf(0.3)
local weg = lenkt(k) == nil
warten()
pruefe("Tod im Flug: Die Steuerung ist weg, die Rakete fliegt weiter und trifft mit 60 %", frueh and weg and schaden() > 200 and schaden() <= 481, schaden())
sauber()
RKs.kaufen(k, TITAN)
M.lauf(4, function() melden(k, 0.4, 0) end)
frueh = lenkt(k) ~= nil
local da = table.find(Kampf.liste, k)
table.remove(Kampf.liste, da)
M.lauf(0.3)
weg = lenkt(k) == nil
table.insert(Kampf.liste, da, k)
warten()
pruefe("Geht der Besitzer, fliegt sie allein weiter", frueh and weg and schaden() > 900 and schaden() <= 1321, schaden())
sauber()
RKs.kaufen(k, TITAN)
M.lauf(4, function() melden(k, 0.4, 0) end)
frueh = lenkt(k) ~= nil
local wegAb = M.jetzt()
while lenkt(k) and M.jetzt() - wegAb < 5 do
	lenkt(k).lenk.meldung = math.min(lenkt(k).lenk.meldung, wegAb)
	M.lauf(0.1)
end
pruefe("Kommt 1,5 s lang keine Meldung, fliegt sie allein weiter", frueh and lenkt(k) == nil and M.jetzt() - wegAb < 2, string.format("%.1f s", M.jetzt() - wegAb))
warten()

-- 6) Abwehr
local function quote(lenkArt: string, wieOft: number): number
	local ab = 0
	for _ = 1, wieOft do
		sauber()
		RKs.kaufen(ander, FLAK)
		RKs.kaufen(if lenkArt == "bot" then bots else k, SPATZ)
		local opfer = letzte()
		local hoch = 0
		fuehren(k, es.pos, nil, if lenkArt == "schlingern" then function()
			local sa = lenkt(k)
			if sa and sa.lenk.rest and sa.lenk.rest > 1.4 then
				hoch += 1
				local w = if hoch % 24 < 12 then 1 else -1
				melden(k, w, 0)
			end
		end else nil)
		if opfer and opfer.hp <= 0 then ab += 1 end -- wirklich abgeschossen (kein Schaden heißt auch: am Kern vorbei gelenkt)
	end
	return ab / wieOft
end
local N = tonumber(ANZAHL) or 60
local qB, qS = quote("bot", N), quote("schlingern", N)
-- 60 Raketen schwanken um gut 6 von 100: Bei knappem Unterschied kommen weitere dazu, gezählt werden alle zusammen
local runden = 1
while qB - qS < (if runden == 1 then 0.2 elseif runden == 2 then 0.15 else 0.08) and runden < 4 do
	qB, qS = (qB * runden + quote("bot", N)) / (runden + 1), (qS * runden + quote("schlingern", N)) / (runden + 1)
	runden += 1
end
pruefe("Abwehr: Sie schießt auch gelenkte Raketen ab", qB > 0.2 and qS > 0.05, string.format("%.0f %% ohne, %.0f %% mit Ausweichen", qB * 100, qS * 100))
pruefe("Abwehr: Wer Haken schlägt, wird seltener getroffen", MIT_CLIENT and qS < qB - 0.08, string.format("%.0f %% gerade, %.0f %% mit Haken, je %d Raketen", qB * 100, qS * 100, N * runden))

-- 7) Verbesserungen
sauber()
k.schrott = 399
local gGeld = RKs.kaufen(k, 26)
k.schrott = 5000
local g1, g2 = RKs.kaufen(k, 26), RKs.kaufen(k, 26)
RKs.kaufen(k, HAMMER)
fuehren(k, es.pos)
pruefe("Verbesserung: Größerer Sprengkopf kostet einmal 400 und macht 15 % mehr Schaden, fürs ganze Team", gGeld == "geld" and g1 == "" and g2 == "voll" and math.abs(schaden() - 920) < 2 and s.rkv[3] == true and not es.rkv[3], schaden())
local St = RKs.stand(k)
pruefe("Verbesserung: Der Stand sagt, was da ist und was es braucht", St.warum["26"] == "voll" and St.warum["24"] == "" and St.seiten[k.team + 1].rkv ~= nil and St.seiten[k.team + 1].rkv[3] == true, St.warum["24"])
local ab0, ab1, abAlt = 0, 0, if R.RK_VERB then R.RK_VERB[2].ab else 0
if R.RK_VERB then R.RK_VERB[2].ab = 1 end -- zum Prüfen jeden: Bei jedem dritten bräuchte es Hunderte Schüsse, bis der Zufall sicher ausgeschlossen ist
for i = 1, 2 * N do
	sauber()
	if i > N then s.rkv = { false, true, false } end
	RKs.kaufen(ander, FLAK)
	RKs.kaufen(bots, SPATZ)
	warten()
	if schaden() == 0 then
		if i > N then ab1 += 1 else ab0 += 1 end
	end
end
if R.RK_VERB then R.RK_VERB[2].ab = abAlt end
pruefe("Verbesserung: Dicke Hülle hält Treffer der Abwehr aus (Probe: jeden)", MIT_CLIENT and ab0 > 0 and ab1 == 0 and abAlt > 0.1 and abAlt < 0.5, ab0 .. " → " .. ab1 .. " von " .. N)
sauber()
s.lv, es.lv = { 3, 3, 3, 3 }, { 1, 1, 1, 1 }
local bk: any = bots
bk.schrott, bk.stufe = 3000, "schwer"
for _, sl in s.slots do sl.b = sl.b end
RKs.t = 300
local gekauft = false
local halt = M.jetzt()
for _, a in { 0, 1, 3 } do RKs.kaufen(k, a) end
for _ = 1, 400 do
	bk.schrott, bk.rk.kaufAb = 3000, 0
	RKs.botKauf(bk)
	for _, q in RKs.raketen do q.tot = true end
	if s.rkv and s.rkv[3] then gekauft = true break end
end
bk.rk.kaufAb = 1e9
pruefe("Bots kaufen die Verbesserungen auch", gekauft and halt > 0)
s.lv = { 1, 1, 1, 1 }

-- 8) Nachreichen
sauber()
RKs.kaufen(k, HAMMER)
M.lauf(3, function() melden(k, 0.6, 0.2) end)
local brief: any = nil
local hoert = Netz.holen("Effekt").OnClientEvent:Connect(function(art: any, e: any)
	if art == "rkStart" then brief = e end
end)
RKs.nachreichen(ich)
M.lauf(0.1)
hoert:Disconnect()
pruefe("Wer später dazukommt, bekommt das jetzige Ziel und wer lenkt", brief ~= nil and (brief.p1 - letzte().p1).Magnitude < 4 and brief.lenk == 1002 and brief.salve ~= nil, brief and brief.lenk)
warten()

-- 8b) Am Rand des Zielfelds
do
	local halb, mitte = V3.new(50, 0, 50), V3.new(30, 0, 0)
	local p, v = V3.new(30, 0, 0), V3.zero
	for _ = 1, 120 do p, v = R.rkLenken(p, v, V3.new(1, 0, 0), V3.zero, 1, mitte, halb, 1 / 30) end
	local steht, rest = p.X, v.X
	for _ = 1, 4 do p, v = R.rkLenken(p, v, V3.new(-1, 0, 0), V3.zero, 1, mitte, halb, 1 / 30) end
	local w = V3.new(30, 0, 0)
	v = V3.zero
	for _ = 1, 120 do w, v = R.rkLenken(w, v, V3.new(-0.6, 0, 0.8), V3.zero, 1, mitte, V3.new(1e4, 0, 1e4), 1 / 30) end
	local kreis = math.abs((w - mitte).Magnitude - 45) < 0.1 and v:Dot((w - mitte).Unit) < 0.1
	pruefe("Rand: Der Zielpunkt klebt nicht, wer zurücklenkt, kommt sofort weg (Kartengrenze und Kreis)", steht > 49.9 and math.abs(rest) < 0.1 and steht - p.X > 0.4 and kreis, string.format("Rest-Tempo %.1f, nach 0,13 s %.1f Studs weg", rest, steht - p.X))
	-- im Match: Wer dauernd gegen die Grenze drückt, sieht den Zielpunkt dort, wo der Server ihn hat
	sauber()
	local zuletzt: any = nil
	local h = Netz.holen("Effekt").OnClientEvent:Connect(function(art: any, e: any) if art == "rkZiel" then zuletzt = e end end)
	RKs.kaufen(k, TITAN)
	local x = if es.pos.X > 0 then 1 else -1
	for _ = 1, 60 do M.lauf(1 / 15, function() melden(k, x, 0) end) end
	local sa = lenkt(k)
	-- (auf dem großen Feld liegt der Kern so weit vor der Mauer, dass zuerst der Kreis um ihn die Grenze ist)
	local anGrenze = sa ~= nil and (math.abs(sa.lenk.ziel.X) > sa.lenk.halb.X - 0.1 or V3.new(sa.lenk.ziel.X - sa.lenk.mitte.X, 0, sa.lenk.ziel.Z - sa.lenk.mitte.Z).Magnitude > L.feld - 0.1)
	pruefe("Rand: An der Kartengrenze meldet der Server das wahre Tempo, nicht das gewünschte", anGrenze and zuletzt ~= nil and math.abs(zuletzt.v.X) < 1, zuletzt and string.format("%.1f", zuletzt.v.X))
	h:Disconnect()
	for _, q in RKs.raketen do q.tot = true end
	M.lauf(1)
end

-- 9) Der Spieler-Teil: Kamera, Eingaben, Menü am Rand
if MIT_CLIENT then
	local LB, BM, Gui = holen("client/Lenkbild"), holen("client/Basismenue"), geladen["client/Gui"]
	local UIS, IT, KC = game:GetService("UserInputService"), M.Enum.UserInputType, M.Enum.KeyCode
	local pg: any = ich:WaitForChild("PlayerGui")
	local cam: any = workspace.CurrentCamera
	local ichK = ander
	local function taste(kc: any)
		UIS.InputBegan:Fire({ UserInputType = IT.Keyboard, KeyCode = kc, Position = V3.zero }, false)
	end
	local function hoch(kc: any)
		UIS.InputEnded:Fire({ UserInputType = IT.Keyboard, KeyCode = kc, Position = V3.zero }, false)
	end
	local function teil(name: string): any
		return pg:FindFirstChild(name, true)
	end
	sauber()
	RKs.t = 0
	es, s = s, es -- ab hier greift der Tester an
	M.lauf(1.5)
	pruefe("Menü: Die Leiste steht im Match am Rand und zeigt den eigenen Schrott, das Fenster ist zu", teil("Basisleiste") ~= nil and teil("Basisleiste").Visible == true and teil("Basismenue").Visible == false and not BM.offen)
	taste(KC.B)
	M.lauf(0.5)
	pruefe("Menü: B klappt es auf, das große Menü bleibt zu, der Mauszeiger ist frei", BM.offen and teil("Basismenue").Visible and not Gui.menuOffen and teil("BasisDaneben").Visible and teil("BasisDaneben").Modal == true)
	local z = {}
	for a = 1, 5 do
		BM.zeigen(true, a)
		M.lauf(0.6)
		z[a] = 0
		for _, o in teil("Abteil" .. a) and teil("Basismenue"):GetDescendants() or {} do
			if o.Name:sub(1, 5) == "Zeile" and o.Parent.Name == "Abteil" .. a and o.Parent.Visible then
				z[a] += 1
				if not o:FindFirstChild("Bild") or not o.Bild:FindFirstChild("Bild3D") then z[a] -= 100 end
			end
		end
	end
	pruefe("Menü: 16 Raketen, 7 Verteidigungen, 9 zur Luftabwehr, 6 Versorgungen, 11 Verbesserungen und Kommandos, jede mit Bild", z[1] == 16 and z[2] == 7 and z[3] == 9 and z[4] == 6 and z[5] == 11, table.concat(z, " / "))
	-- Kaufen mit der Zifferntaste
	BM.zeigen(true, 2)
	local vorher = ichK.schrott
	taste(KC.One)
	taste(KC.One) -- Doppelklick
	M.lauf(0.4)
	local n0 = 0
	for _, sl in s.slots do if sl.b then n0 += 1 end end
	pruefe("Menü: Zifferntaste kauft, ein Doppelklick kauft nicht doppelt", n0 == 1 and vorher - ichK.schrott > 200, n0 .. " Geschützturm")
	ichK.schrott = 100
	BM.zeigen(true, 1)
	M.lauf(1.2)
	taste(KC.One)
	M.lauf(0.3)
	local arm = false
	for _, o in teil("Auswahl"):GetDescendants() do -- das große Feld rechts: Der Grund steht auf dem Knopf
		if o:IsA("TextLabel") and string.find(o.Text, "Es fehlen", 1, true) then arm = true end
	end
	pruefe("Menü: Zu wenig Schrott – nichts wird gekauft, und es steht da, wie viel fehlt", #RKs.raketen == 0 and arm, #RKs.raketen .. " Raketen, " .. ichK.schrott .. " Schrott, Grund: " .. tostring(stand.rk.warum["5"]) .. ", " .. teil("Auswahl").Wirkung.Text)
	-- Kaufen und lenken
	ichK.schrott, ichK.schutzBis = 5000, M.jetzt() + 1e6
	BM.zeigen(true, 1)
	M.lauf(1.2)
	for i, q in BM.ABTEILE[1].zeilen do
		if q.was == HAMMER then BM.kaufen(i) end
	end
	M.lauf(0.5)
	local art = letzte() and letzte().art
	pruefe("Lenkbild: Nach dem Kauf klappt das Menü zu, die Kamera geht zur Rakete, der Tester lenkt", LB.an and not BM.offen and not teil("Basisleiste").Visible and lenkt(ichK) ~= nil and cam.CameraType == M.Enum.CameraType.Scriptable, art)
	-- mit der Maus: jedes Bild so weit, wie das Fadenkreuz noch vom Kern weg ist
	local gesendet, zeit0 = 0, M.jetzt()
	local zahler = Aktion.OnServerEvent:Connect(function(_, was) if was == "rkLenk" then gesendet += 1 end end)
	local weg0 = V3.new(es.pos.X - s.silo.X, 0, es.pos.Z - s.silo.Z).Unit
	local nah, schoss = 99, false
	while #RKs.raketen > 0 and M.jetzt() - zeit0 < 25 do
		M.lauf(0.05, function()
			local sa = lenkt(ichK)
			if sa and sa.lenk then
				local ab = es.pos - sa.lenk.ziel
				nah = V3.new(ab.X, 0, ab.Z).Magnitude
				local x, y = ab.X * -weg0.Z + ab.Z * weg0.X, -(ab.X * weg0.X + ab.Z * weg0.Z)
				UIS.InputChanged:Fire({ UserInputType = IT.MouseMovement, KeyCode = KC.Unknown, Position = V3.zero, Delta = V3.new(math.clamp(x * 0.6, -14, 14), math.clamp(y * 0.6, -14, 14), 0) }, false)
			end
			if geladen["client/Waffe"].feuert then schoss = true end
		end)
	end
	zahler:Disconnect()
	local dauer = M.jetzt() - zeit0
	pruefe("Lenkbild: Mit der Maus trifft man den Kern", nah < 4 and schaden() > 300, string.format("%.1f Studs daneben, Schaden %d", nah, schaden()))
	pruefe("Lenkbild: höchstens 15 Meldungen je Sekunde, geschossen wird dabei nicht", gesendet > 10 and gesendet / dauer <= 15.5 and not schoss, string.format("%.1f je s", gesendet / dauer))
	M.lauf(2.5)
	pruefe("Lenkbild: Danach gehört die Kamera wieder der Figur, die Leiste ist zurück", not LB.an and cam.CameraType == M.Enum.CameraType.Custom and teil("Basisleiste").Visible and pg.Lenken.Enabled == false)
	-- Loslassen mit F
	sauber()
	RKs.kaufen(ichK, TITAN)
	M.lauf(3, function() UIS.InputChanged:Fire({ UserInputType = IT.MouseMovement, KeyCode = KC.Unknown, Position = V3.zero, Delta = V3.new(3, 0, 0) }, false) end)
	local an0 = LB.an
	taste(KC.F)
	M.lauf(0.6)
	pruefe("Lenkbild: F lässt los – sofort wieder in der Figur, die Rakete fliegt allein", an0 and not LB.an and lenkt(ichK) == nil and #RKs.raketen == 1 and cam.CameraType == M.Enum.CameraType.Custom)
	hoch(KC.F)
	warten()
	-- Getroffen und Tod
	sauber()
	RKs.kaufen(ichK, TITAN)
	M.lauf(2, function() UIS.InputChanged:Fire({ UserInputType = IT.MouseMovement, KeyCode = KC.Unknown, Position = V3.zero, Delta = V3.new(3, 0, 0) }, false) end)
	an0 = LB.an
	Netz.holen("Effekt"):FireClient(ich, "schaden", { winkel = 0 })
	M.lauf(0.2)
	local warnt = teil("Warnung") and teil("Warnung").Visible
	ichK.schutzBis = 0
	Kampf.tot(ichK, nil, false)
	M.lauf(0.4)
	pruefe("Lenkbild: Treffer an der Figur warnen, der Tod beendet das Lenken sofort", an0 and warnt == true and not LB.an and lenkt(ichK) == nil)
	warten()
	sauber()
	-- Zwei nacheinander: Die zweite reißt die Kamera nicht an sich
	RKs.kaufen(ichK, HAMMER)
	M.lauf(1)
	RKs.kaufen(ichK, SPATZ)
	M.lauf(0.5)
	pruefe("Lenkbild: Eine zweite Rakete ändert nichts an der ersten", LB.an and lenkt(ichK) ~= nil and pg.Lenken.Rakete.Name == "Rakete" and pg.Lenken.Rakete:FindFirstChild("Name") ~= nil and #RKs.raketen == 2)
	warten()
	M.lauf(2.5)
	-- Gleich nach dem Einschlag die nächste: Das Bild der ersten blendet noch aus, gelenkt wird trotzdem schon die zweite
	sauber()
	RKs.kaufen(ichK, SPATZ)
	while #RKs.raketen > 0 do M.lauf(0.05, function() UIS.InputChanged:Fire({ UserInputType = IT.MouseMovement, KeyCode = KC.Unknown, Position = V3.zero, Delta = V3.new(1, 0, 0) }, false) end) end
	M.lauf(0.2)
	local nochAn = LB.an
	RKs.kaufen(ichK, HAMMER)
	M.lauf(4.5, function() UIS.InputChanged:Fire({ UserInputType = IT.MouseMovement, KeyCode = KC.Unknown, Position = V3.zero, Delta = V3.new(1, 0, 0) }, false) end)
	pruefe("Lenkbild: Startet gleich nach einem Einschlag die nächste Rakete, wird sie gelenkt", nochAn and LB.an and lenkt(ichK) ~= nil and lenkt(ichK).lenk.gelenkt == true)
	-- Aussparung des Handys: Die Anzeige beginnt erst daneben, die Zielecken müssen trotzdem auf dem Zielpunkt sitzen
	local VB = geladen["client/Vollbild"]
	-- (die Kamera zittert beim Lenken mit Absicht: Abgezogen wird, wie weit derselbe Ort im selben Bild durch die Kamera gewandert ist)
	local fest = lenkt(ichK).lenk.ziel
	local function lage(): number return pg.Lenken.Ziel.Position.X.Offset - workspace.CurrentCamera:WorldToViewportPoint(fest).X end
	local x0 = lage()
	local l0 = VB.links
	VB.links = l0 + 59
	M.lauf(0.05)
	local x1 = lage()
	VB.links = l0
	pruefe("Lenkbild: Neben der Aussparung eines Handys sitzen die Zielecken auf dem Zielpunkt", math.abs(x0 - x1 - 59) < 6, string.format("%.1f", x0 - x1))
	-- Was am Ende dasteht, sagt der Server: Hier schlägt sie woanders ein, als das eigene Bild sie sah
	local rId = letzte().id
	Netz.holen("Effekt"):FireClient(ich, "rkEinschlag", { id = rId, pos = es.pos + V3.new(0, 0, 25) + letzte().neben, r = 10, art = 2 })
	M.lauf(0.1)
	local uWort = tostring(pg.Lenken.Urteil.Text)
	pruefe("Lenkbild: Das Urteil nach dem Einschlag gilt dem Ort, den der Server meldet", string.find(uWort, "Kern: " .. math.ceil(25 - RD.KERNBREITE / holen("shared/Daten").MASS / 2) .. " m daneben", 1, true) ~= nil, uWort)
	for _, q in RKs.raketen do q.tot = true end
	M.lauf(2.5)
	-- Während das Einschlagbild noch steht: Was man hält, gilt danach; und das große Menü bekommt sofort Platz
	sauber()
	local W = geladen["client/Waffe"]
	local function einschlagen()
		RKs.kaufen(ichK, SPATZ)
		while #RKs.raketen > 0 do M.lauf(0.05, function() UIS.InputChanged:Fire({ UserInputType = IT.MouseMovement, KeyCode = KC.Unknown, Position = V3.zero, Delta = V3.new(1, 0, 0) }, false) end) end
		M.lauf(0.15)
	end
	einschlagen()
	local steht = LB.an
	UIS.InputBegan:Fire({ UserInputType = IT.MouseButton2, KeyCode = KC.Unknown, Position = V3.zero }, false)
	M.lauf(3)
	local zielt = W.zielt
	UIS.InputEnded:Fire({ UserInputType = IT.MouseButton2, KeyCode = KC.Unknown, Position = V3.zero }, false)
	M.lauf(0.3)
	pruefe("Lenkbild: Wer beim Einschlagbild schon die Zieltaste hält, zielt, sobald die Kamera zurück ist", steht and not LB.an and zielt == true and not W.zielt, tostring(steht) .. " / " .. tostring(zielt))
	sauber()
	einschlagen()
	steht = LB.an
	taste(KC.M)
	M.lauf(0.25)
	pruefe("Lenkbild: Öffnet man beim Einschlagbild das große Menü, ist das Bild sofort weg", steht and Gui.menuOffen and not LB.an, tostring(LB.an))
	Gui.menu(false)
	M.lauf(2.5)
	-- Controller: Die Leiste zeigt die Taste, das Menü nennt sie
	UIS.GetLastInputType = function(): any return { Name = "Gamepad1" } end
	M.lauf(1.5)
	local kreuz, b = teil("Steuerkreuz"), teil("Basisleiste")
	local padDa = kreuz ~= nil and kreuz.Visible and b.Visible and not teil("Kaufknopf").Taste.Visible
	Gui.menu(true, "steuerung") -- jede Taste steht dort in ihrem eigenen Feld
	M.lauf(0.3)
	local basis, stick = false, false
	for _, o in pg:GetDescendants() do
		if not o:IsA("TextLabel") then continue end
		local t = tostring(o:GetAttribute("TextDe") or o.Text)
		if string.find(t, "Steuerkreuz runter = Basis", 1, true) then basis = true end
		if string.find(t, "linker Stick", 1, true) then stick = true end
	end
	local nennt = basis and stick
	Gui.menu(false)
	UIS.GetLastInputType = nil
	M.lauf(1.5)
	pruefe("Menü: Mit dem Controller zeigt die Leiste das Steuerkreuz, und das große Menü nennt die Taste", padDa and nennt and (kreuz == nil or not kreuz.Visible), tostring(padDa) .. " / " .. tostring(nennt))
	-- Zwei auf einmal gekauft: Er erfährt, dass die zweite allein fliegt
	sauber()
	local sagt: any = nil
	local hoertF = Netz.holen("Effekt").OnClientEvent:Connect(function(was: any, e: any) if was == "rkFrei" then sagt = e end end)
	RKs.kaufen(ichK, HAMMER)
	local vorS = sagt
	RKs.kaufen(ichK, SPATZ)
	M.lauf(0.3)
	hoertF:Disconnect()
	pruefe("Zwei auf einmal gekauft: Der Spieler erfährt, dass die zweite allein fliegt und nur 60 % wirkt, die erste lenkt er weiter", vorS == nil and sagt ~= nil and sagt.nr == 1 and sagt.allein == true and LB.an and lenkt(ichK) ~= nil)
	-- Das Match endet nach Zeit, während er lenkt: Die Kamera kommt zur Figur zurück
	local st0 = Gui.stand
	local st1 = table.clone(st0)
	st1.phase = "ende"
	Gui.stand = st1
	M.lauf(0.05)
	pruefe("Lenkbild: Endet das Match nach Zeit, steht die Kamera wieder an der Figur", not LB.an and cam.CameraType == M.Enum.CameraType.Custom and ichK.lebt)
	Gui.stand = st0
	warten()
	M.lauf(2.5)
	-- Fenster verkleinert, während das Menü offen ist: Die Zeilen kommen in der neuen Größe wieder
	do
		local e0, b0 = Gui.eingabe, cam.ViewportSize
		Gui.eingabe = function() return "tastatur" end
		cam.ViewportSize = M.Vector2.new(1280, 720)
		Gui.anordnen()
		M.lauf(1.2)
		BM.zeigen(true, 2)
		M.lauf(0.5)
		local vor = teil("Abteil2") ~= nil
		cam.ViewportSize = M.Vector2.new(900, 460)
		Gui.anordnen()
		M.lauf(1.5)
		pruefe("Menü: Ändert sich die Bildschirmgröße bei offenem Menü, stehen die Zeilen wieder da", vor and BM.offen and teil("Abteil2") ~= nil and teil("Abteil2").Visible and teil("Abteil2"):FindFirstChild("Zeile1") ~= nil)
		BM.zeigen(false)
		Gui.eingabe, cam.ViewportSize = e0, b0
		Gui.anordnen()
		M.lauf(1.2)
	end
	local function platz(): string -- liegt die Leiste oder das offene Fenster über oder unter einer anderen Anzeige?
		local HudC, l = geladen["client/Hud"], {}
		local eingabe0, touch0, bild0 = Gui.eingabe, Gui.touch, cam.ViewportSize
		local function nichts(): boolean return false end
		Gui.touchKnoepfe({ feuer = nichts, ziehen = nichts, zielen = nichts, laden = nichts, ducken = nichts, sprint = nichts, tafel = nichts, menue = nichts, basis = nichts, nutzen = nichts })
		for _, g in { { 568, 320, true }, { 667, 375, true }, { 844, 390, true }, { 1024, 768, true }, { 1180, 820, true }, { 1024, 768, false }, { 1280, 720, false }, { 1920, 1080, false } } do
			Gui.touch, cam.ViewportSize = g[3], M.Vector2.new(g[1], g[2])
			Gui.eingabe = function() return if g[3] then "touch" else "tastatur" end
			Gui.anordnen()
			M.lauf(1.2)
			BM.zeigen(true, 1)
			M.lauf(0.5)
			for _, eigen in { teil("Basisleiste"), teil("Basismenue") } do
				local p, q = eigen.AbsolutePosition, eigen.AbsoluteSize
				if p.X < 0 or p.Y < 0 or p.X + q.X > g[1] or p.Y + q.Y > g[2] then table.insert(l, g[1] .. ": " .. eigen.Name .. " ragt hinaus") end
				for _, name in { "band", "leben", "muni", "feed", "xp", "feuer", "zielen", "laden", "ducken", "sprint", "nutzen", "basis", "tafel", "menue" } do
					local o = HudC.teile[name]
					if not o or o.Visible == false or (not g[3] and o:FindFirstChild("Symbol")) then continue end
					local a, b = o.AbsolutePosition, o.AbsoluteSize
					if b.X > 0 and b.Y > 0 and p.X < a.X + b.X and a.X < p.X + q.X and p.Y < a.Y + b.Y and a.Y < p.Y + q.Y then table.insert(l, g[1] .. ": " .. eigen.Name .. " über " .. name .. string.format(" (%d,%d %dx%d)", a.X, a.Y, b.X, b.Y)) end
				end
			end
			BM.zeigen(false)
		end
		Gui.eingabe, Gui.touch, cam.ViewportSize = eingabe0, touch0, bild0
		Gui.anordnen()
		return table.concat(l, "; ")
	end
	local drueber = platz()
	pruefe("Menü: Zu und offen liegt nichts auf Knöpfen, Leben, Munition, Abschüssen und Kern-Anzeige (acht Bildschirme)", drueber == "", drueber)
	-- Der Kern fällt: Leiste weg
	Netz.holen("Effekt"):FireClient(ich, "rkKern", { team = 1 - ichK.team, pos = es.pos })
	M.lauf(0.2)
	pruefe("Menü: Fällt ein Kern, ist die Leiste weg", not teil("Basisleiste").Visible)
	BM.kernWeg = false
	M.lauf(7) -- die Kern-Kamera von eben läuft aus
	-- Die eigene, gelenkte Rakete zerstört den Kern: Kern-Kamera, Ende und danach ist alles wieder frei
	sauber()
	es.hp = 200
	es.emp = 60 -- Haben die Bots drüben inzwischen Abfangraketen gekauft, holten die den Spatz sonst vom Himmel
	RKs.kaufen(ichK, SPATZ)
	local lenkte = false
	local kAb = M.jetzt()
	while es.hp > 0 and M.jetzt() - kAb < 15 do
		M.lauf(0.05, function()
			local sa = lenkt(ichK)
			if sa and LB.an then
				lenkte = true
				local ab = es.pos - sa.lenk.ziel
				UIS.InputChanged:Fire({ UserInputType = IT.MouseMovement, KeyCode = KC.Unknown, Position = V3.zero, Delta = V3.new(math.clamp((ab.X * -weg0.Z + ab.Z * weg0.X) * 0.6, -14, 14), math.clamp(-(ab.X * weg0.X + ab.Z * weg0.Z) * 0.6, -14, 14), 0) }, false)
			end
		end)
	end
	M.lauf(0.5)
	pruefe("Kern mit der eigenen gelenkten Rakete zerstört: Die Kern-Kamera übernimmt, das Lenken ist zu Ende", lenkte and es.hp <= 0 and geladen["client/Basenbild"].faehrt() and not LB.an and lenkt(ichK) == nil and not teil("Basisleiste").Visible, table.concat({ tostring(lenkte), math.floor(es.hp), tostring(geladen["client/Basenbild"].faehrt()), tostring(LB.an), stand.phase, #RKs.raketen, tostring(RKs.vorbei) }, " "))
	kAb = M.jetzt()
	while (stand.phase ~= "pause" or geladen["client/Sieger"].laeuft() or geladen["client/Basenbild"].faehrt()) and M.jetzt() - kAb < 60 do M.lauf(0.25) end
	M.lauf(3)
	pruefe("… danach ist die Kamera frei und das Lenkbild aus", stand.phase == "pause" and not LB.an and pg.Lenken.Enabled == false and cam.CameraType == M.Enum.CameraType.Custom, stand.phase .. " " .. tostring(cam.CameraType))
else
	pruefe("Menü am Rand und Kamera hinter der Rakete", false, "gibt es an diesem Stand nicht")
end
sauber()
fehlerZeigen("Lenken")
print(if ok then "lenken: alle " .. n .. " Prüfungen bestanden" else "lenken: FEHLER")
if not ok then error("lenken: nicht alle Prüfungen bestanden", 0) end
