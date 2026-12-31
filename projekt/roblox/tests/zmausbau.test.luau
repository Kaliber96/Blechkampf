-- ===== Zombies, Ausbau der Karte: neue Automaten, Granaten, Maschinen, Aufträge, Versorgungsabwurf und die Suche nach den Sicherungen (siehe tests/zmausbau.sh) =====
local P, Zi, L_ = holen("shared/ZmPlan"), geladen["server/ZmZiele"], holen("shared/ZmLaden")
local S, zi, st = Zk.zustand, Zi.zustand, Zm.zustand
pruefe("Match läuft: Zombies, drei Spieler", ZZ.phase == "spiel" and ZZ.modus == "zm" and kampf(A) and kampf(B) and kampf(C))
ZZ.runde = 2
st.werte = Wel.werte(2, 3)
ruhe()
M.lauf(0.6)
local A_, B_, C_ = kampf(A), kampf(B), kampf(C)
local function reich(n: number) for _, sp in { A, B, C } do kampf(sp).punkte = n end end
local function kaufen(sp: any, id: string) tun(sp, "zmOrt", id) end
local function pid(p: any): string return "platz:" .. p.nr end
local function warte() M.lauf(0.5) ruhe() end
local function vor(p: any): any
	if p.art == "falle" then return p.kauf + V3.new(-2.5, 0, -2.5) end
	if p.art == "geschuetz" then return p.pos + W.vorn(p.blick) * 3.4 end
	return p.kauf + W.vorn(p.blick) * 0.5
end
for _, t in ZK.TUEREN do ZB.oeffnen(t.id) end
S.strom = true
local function start() Zi.beginn() Zi.schritt(M.jetzt()) end
local function welle(r: number, offen: number) -- eine Welle läuft, es kommen aber keine echten Zombies
	ZZ.runde, ZZ.zmOffen, ZZ.zmPause = r, offen, M.jetzt() + 1e6
	st.werte = Wel.werte(r, 3)
	st.werte.zugleich = 0
	st.laeuft = true
end

-- ---------- 1) Daten und Plätze ----------
do
	local neu, plaetze = { perk = 0, granate = 0, maschine = 1 }, {}
	for _, x in W.PERKS do if x.neu then neu.perk += 1 plaetze["automat/" .. x.id] = 0 end end
	for _, x in W.GRANATEN do if x.neu then neu.granate += 1 plaetze["granaten/" .. x.id] = 0 end end
	for _, x in W.FALLEN do if x.neu then neu.maschine += 1 plaetze["falle/" .. x.id] = 0 end end
	plaetze["geschuetz/spule"] = 0
	for _, p in S.plaetze do local k = p.art .. "/" .. p.ware if plaetze[k] then plaetze[k] += 1 end end
	local wenig = {}
	for k, n in plaetze do if n < 2 then table.insert(wenig, k) end end
	pruefe("Fünf neue Perks, zwei neue Granaten, drei neue Maschinen; jede steht mindestens zweimal auf der Karte", neu.perk == 5 and neu.granate == 2 and neu.maschine == 3 and #wenig == 0, table.concat(wenig, " "))
	local ids, doppelt = {}, {}
	for _, l in { W.PERKS, W.GRANATEN, W.FALLEN, W.EXTRAS } do for _, x in l do if ids[x.id] then table.insert(doppelt, x.id) end ids[x.id] = true end end
	pruefe("Keine zwei Waren teilen sich eine Kennung", #doppelt == 0, table.concat(doppelt, " "))
	-- Verstecke: im richtigen Raum, zu Fuß erreichbar, nichts darin
	local schlecht_ = {}
	for i, l in P.VERSTECKE do
		for _, v in l do
			local r = ZK.RAEUME[v.raum]
			local pos = V3.new(v.x, r.y, v.z)
			local etage = if i == 1 then r.ebene == 0 elseif i == 2 then r.ebene == -1 else r.ebene >= 1
			if not etage or ZW.raumVon(pos) ~= v.raum or not ZW.erreichbar(pos) or not ZW.freiHier(pos, 1) then table.insert(schlecht_, v.raum) end
		end
	end
	pruefe("Jedes Versteck liegt frei im genannten Raum und ist zu Fuß erreichbar", #schlecht_ == 0, table.concat(schlecht_, " "))
end

-- ---------- 2) Kaufen: jede neue Ware ----------
do
	for _, x in W.PERKS do
		if not x.neu then continue end
		local p = platz("automat", x.id)
		A_.zm.perks, A_.zm.plaetze = {}, 6
		A_.punkte = x.preis - 10
		steh(A, vor(p)) kaufen(A, pid(p)) warte()
		local arm = A_.punkte == x.preis - 10 and not A_.zm.perks[x.id]
		A_.punkte = x.preis * 2
		kaufen(A, pid(p)) kaufen(A, pid(p)) warte() kaufen(A, pid(p)) warte()
		pruefe(x.n .. ": zu wenig Punkte nichts; dreimal gedrückt einmal bezahlt", arm and A_.zm.perks[x.id] == true and A_.punkte == x.preis, A_.punkte)
	end
	A_.zm.perks = {}
	for _, x in W.GRANATEN do
		if not x.neu then continue end
		local p = platz("granaten", x.id)
		A_.punkte, A_.zm.art, A_.zm.n = x.preis - 10, "splitter", 1
		steh(A, vor(p)) kaufen(A, pid(p)) warte()
		local arm = A_.zm.art == "splitter" and A_.punkte == x.preis - 10
		A_.punkte = 9000
		kaufen(A, pid(p)) kaufen(A, pid(p)) warte() kaufen(A, pid(p)) warte()
		pruefe(x.n .. ": zu wenig Punkte nichts; dreimal gedrückt einmal bezahlt, Vorrat voll", arm and A_.zm.art == x.id and A_.zm.n == 4 and A_.punkte == 9000 - x.preis, A_.punkte)
	end
end

-- ---------- 3) Wirkung der Perks ----------
do
	A_.zm.perks = {}
	Kampf.ausruestung(A_)
	local mag, dmg = A_.werte.mag, A_.werte.dmg
	local takt = A_.werte.rate
	A_.zm.perks = { trommel = true } Kampf.ausruestung(A_)
	local einmal = A_.werte.mag
	Kampf.ausruestung(A_)
	pruefe("Großtrommel: ein Viertel mehr im Magazin, nicht doppelt, Schaden und Feuerrate gleich", einmal == math.ceil(mag * 1.25) and A_.werte.mag == einmal and A_.werte.dmg == dmg and A_.werte.rate == takt, mag .. " → " .. einmal)
	A_.zm.perks = {} Kampf.ausruestung(A_)
	-- Rabatt: derselbe Preis in Anzeige und Kasse, auch an Türen
	local z = Zk.stand(A)
	A_.zm.perks = { rabatt = true }
	local p = platz("granaten", "stoss")
	A_.punkte, A_.zm.art, A_.zm.n, A_.zm.kaeufe = 5000, "", 0, {}
	steh(A, vor(p)) kaufen(A, pid(p)) warte()
	local a = W.angebot("granaten", "stoss", { strom = true, halb = false, runde = 2, wi = 1, stufen = {}, perks = { rabatt = true }, plaetze = 4, chanceN = 0, art = "", n = 0, heil = true, bahnWarte = 0 })
	pruefe("Händlerausweis: 15 % billiger, an der Kasse so viel wie auf dem Schild", a.preis == 510 and A_.punkte == 5000 - 510 and z ~= nil, a.preis)
	-- Gürtel
	A_.zm.perks = { guertel = true }
	A_.zm.art, A_.zm.n, A_.punkte = "stoss", 4, 5000
	kaufen(A, pid(p)) warte()
	pruefe("Granatengürtel: Vorrat 6 statt 4, danach ist er voll", A_.zm.n == 6 and (function() local v = A_.punkte kaufen(A, pid(p)) warte() return A_.punkte == v end)(), A_.zm.n)
	-- Fresser
	weg()
	A_.zm.perks = { fresser = true }
	A_.hp = 50
	steh(A, V3.new(0, 0, 0))
	local x = zombie(V3.new(6, 0, 0))
	Kampf.schaden(x, 1e6, A_, false, x.wurzel.Position, {})
	local nach = A_.hp
	A_.hp = A_.maxHp - 1
	local y = zombie(V3.new(6, 0, 0))
	Kampf.schaden(y, 1e6, A_, false, y.wurzel.Position, {})
	pruefe("Schrottfresser: 4 Leben je Zombie, nie über voll", math.abs(nach - 54) < 0.5 and A_.hp <= A_.maxHp, nach)
	B_.hp = 50
	local w = zombie(V3.new(6, 0, 0))
	Kampf.schaden(w, 1e6, B_, false, w.wurzel.Position, {})
	pruefe("… ohne ihn nicht", math.abs(B_.hp - 50) < 0.5, B_.hp)
	B_.hp = B_.maxHp
	-- Federpanzer
	weg()
	A_.zm.perks = { feder = true }
	A_.schutzBis, A_.schutzFest = 0, 0
	local f = zombie(V3.new(3, 0, 0))
	A_.hp = A_.maxHp
	Kampf.schaden(A_, 5, f, false, A_.wurzel.Position, { nah = true })
	local v = f.wurzel.AssemblyLinearVelocity
	f.wurzel.AssemblyLinearVelocity = V3.new(0, 0, 0)
	Kampf.schaden(A_, 5, f, false, A_.wurzel.Position, { nah = true })
	pruefe("Federpanzer: Der Zombie fliegt weg, höchstens einmal je Sekunde; der Treffer selbst zählt", v.X > 40 and f.wurzel.AssemblyLinearVelocity.Magnitude < 1 and A_.hp < A_.maxHp and f.hp == f.maxHp, v.X)
	A_.zm.perks = {} A_.hp = A_.maxHp
	weg()
end

-- ---------- 4) Granaten ----------
do
	local mitte = V3.new(0, 0.3, 20)
	steh(A, V3.new(4, 0, 20)) steh(B, V3.new(-5, 0, 20)) steh(C, V3.new(24, 0, 20))
	A_.hp, B_.hp, C_.hp = 10, A_.maxHp - 5, 10
	local z = zombie(V3.new(2, 0, 24))
	z.hp = z.maxHp / 2
	local hz, pk = z.hp, A_.punkte
	Gr.wirken(W.GRANATE.flick, mitte, A_)
	pruefe("Reparaturgranate: die Hälfte dazu, höchstens voll; wer weit weg steht und Zombies nichts; keine Punkte", math.abs(A_.hp - 10 - A_.maxHp / 2) < 0.5 and B_.hp == B_.maxHp and C_.hp < 11 and z.hp == hz and A_.punkte == pk, A_.hp)
	B_.lebt, B_.hp = false, 0
	Gr.wirken(W.GRANATE.flick, mitte, A_)
	pruefe("… wer am Boden liegt, steht davon nicht auf", B_.hp == 0)
	B_.lebt, B_.hp = true, B_.maxHp
	A_.hp, C_.hp = A_.maxHp, C_.maxHp
	weg()
	local n, fern = zombie(V3.new(6, 0, 20)), zombie(V3.new(24, 0, 20))
	fern.wurzel.AssemblyLinearVelocity = V3.new(0, 0, 0)
	Gr.wirken(W.GRANATE.stoss, mitte, A_)
	pruefe("Stoßgranate: weg von der Mitte, sechs Sekunden langsam, kein Schaden, keine Punkte; Ferne bleiben stehen", n.wurzel.AssemblyLinearVelocity.X > 50 and n.zmLahm > M.jetzt() + 5.5 and n.hp == n.maxHp and A_.punkte == pk and fern.wurzel.AssemblyLinearVelocity.Magnitude < 1)
	n.istBoss, n.zmLahm = true, nil
	n.wurzel.AssemblyLinearVelocity = V3.new(0, 0, 0)
	Gr.wirken(W.GRANATE.stoss, mitte, A_)
	pruefe("… Bosse stehen fest", n.wurzel.AssemblyLinearVelocity.Magnitude < 1 and n.zmLahm == nil)
	n.istBoss = false
	weg()
end

-- ---------- 5) Maschinen ----------
do
	for _, x in { { "falle", "schleuder" }, { "falle", "kolben" }, { "geschuetz", "spule" } } do
		weg()
		local p = platz(x[1], x[2])
		local preis = if x[1] == "falle" then W.FALLE[x[2]].preis else W.SPULE.preis
		local sek = if x[1] == "falle" then W.FALLE[x[2]].sek else W.SPULE.sek
		local pause = if x[1] == "falle" then W.FALLE[x[2]].pause else W.SPULE.pause
		A_.punkte = preis - 10
		steh(A, vor(p)) kaufen(A, pid(p)) warte()
		local arm = A_.punkte == preis - 10 and Zk.lageVon(p) ~= "an"
		reich(20000)
		local z = zombie(p.pos + (if x[1] == "falle" then V3.new(1, 0, 0) else V3.new(0, 0, 6)))
		z.ki = z.ki or {} z.ki.hieb = 1e9 -- er soll nicht zuschlagen: Gemessen wird, ob die Maschine Spielern schadet
		local daneben = zombie(p.pos + V3.new(0, 0, if x[1] == "falle" then 10 else 45))
		local pk, xp = A_.k, A_.zmGeschenkt
		steh(B, vor(p)) kaufen(A, pid(p)) kaufen(B, pid(p))
		local bezahlt = 40000 - A_.punkte - B_.punkte
		pruefe(x[2] .. ": zu wenig Punkte nichts; zwei drücken zugleich, einer zahlt", arm and bezahlt == preis and Zk.lageVon(p) == "an", bezahlt)
		A_.hp = A_.maxHp
		local warf, alt = 0, Gr.stossen
		Gr.stossen = function(o: any, v: any, weit: number, hoch: number, lahm: number) if o == z then warf = hoch end return alt(o, v, weit, hoch, lahm) end
		local pa = A_.punkte
		for _ = 1, 16 do M.lauf(0.25) ruhe() end
		Gr.stossen = alt
		pruefe(x[2] .. ": wirkt nur im Umkreis, tut Spielern nichts, gibt keine Punkte und keinen Abschuss", (not z.lebt or z.hp < z.maxHp) and daneben.hp == daneben.maxHp and A_.hp == A_.maxHp and A_.punkte == pa and A_.k == pk and A_.zmGeschenkt == xp, string.format("%.0f von %.0f; daneben %.0f; Spieler %.0f/%.0f; %s %s", z.hp, z.maxHp, daneben.hp, A_.hp, A_.maxHp, tostring(A_.punkte - pa), tostring(A_.k - pk)))
		if x[2] == "schleuder" then pruefe("schleuder: Der Zombie fliegt hoch, und die Anzeige erfährt davon", warf > 15 and effekt("zmSchleuder").nr == p.nr, warf) end
		if x[2] == "kolben" then pruefe("kolben: Alle drei Reihen schlagen reihum", S.lage[p.nr].n >= 6, S.lage[p.nr].n) end
		if x[2] == "spule" then
			local e = effekt("zmFunken")
			pruefe("spule: höchstens vier zugleich, und sie werden langsam", e and #e.orte >= 1 and #e.orte <= 4 and z.zmLahm ~= nil)
		end
		M.lauf(sek) ruhe()
		local v = A_.punkte
		steh(A, vor(p)) kaufen(A, pid(p)) warte()
		local kalt = A_.punkte == v and Zk.lageVon(p) == "ruht"
		M.lauf(pause) ruhe()
		pruefe(x[2] .. ": kühlt danach ab und ist dann wieder zu haben", kalt and Zk.lageVon(p) ~= "ruht" and Zk.lageVon(p) ~= "an", Zk.lageVon(p))
	end
	weg()
end

-- ---------- 6) Aufträge ----------
local tafel = platz("auftrag")
local function annehmen(sp: any) steh(sp, vor(tafel)) kaufen(sp, pid(tafel)) M.lauf(0.45) end
local function erlegt(k: any, o: any?, kopf: boolean?, ort: any?): any
	local z = zombie(ort or k.wurzel.Position - V3.new(0, 2.35, 0) + V3.new(5, 0, 0))
	Kampf.schaden(z, 1e6, k, kopf == true, z.wurzel.Position, o or {})
	return z
end
do
	start()
	pruefe("In der Pause hängt ein Auftrag für die nächste Welle, mit Lohn und Satz", zi.auf and zi.auf.phase == "offen" and zi.auf.welle == 3 and zi.auf.lohn == P.lohn(3) and #P.satz(zi.auf) > 10)
	local arten = {}
	for _ = 1, 60 do local vorher = zi.auf.art Zi.neuerAuftrag(3) arten[zi.auf.art] = true if vorher == zi.auf.art then arten.doppelt = true end end
	pruefe("Alle fünf Arten kommen vor, nie dieselbe zweimal hintereinander", arten.kopf and arten.nah and arten.granate and arten.raum and arten.heil and not arten.doppelt)
	local gut_ = true
	for r = 1, 60 do for n = 1, 6 do for _, a in P.AUFTRAEGE do
		local zahl = Wel.werte(r, n).zahl
		local ziel = P.ziel(a.art, zahl)
		if ziel < 1 or (a.art ~= "heil" and ziel > zahl * 0.65) then gut_ = false end
	end end end
	pruefe("Jedes Ziel ist in jeder Welle zu schaffen, der Lohn bleibt unter 900", gut_ and P.lohn(500) == 900)
	-- annehmen
	Zi.neuerAuftrag(3, "kopf")
	reich(1000)
	kaufen(A, pid(tafel)) steh(A, V3.new(0, 0, 0)) kaufen(A, pid(tafel)) M.lauf(0.5)
	local fern = zi.auf.phase == "offen"
	annehmen(A)
	local e = effekt("zmAuftrag")
	pruefe("Annehmen nur an der Tafel, kostet nichts, alle erfahren es", fern and zi.auf.phase == "laeuft" and A_.punkte == 1000 and e.phase == "laeuft" and string.find(letzte(B), "Auftrag") ~= nil, letzte(B))
	local h = zi.auf.hat
	erlegt(A_, nil, true)
	pruefe("Vor der Welle zählt noch nichts", zi.auf.hat == h)
	welle(3, 50) M.lauf(0.3)
	pruefe("Die Welle beginnt: Der angenommene Auftrag bleibt", zi.auf.phase == "laeuft" and zi.auf.art == "kopf")
	reich(1000)
	erlegt(A_, nil, false)
	local ohne = zi.auf.hat
	erlegt(B_, nil, true)
	pruefe("Kopfschüsse zählen für die ganze Gruppe, andere nicht", ohne == 0 and zi.auf.hat == 1, zi.auf.hat)
	local s = Zk.stand(C)
	pruefe("Der Stand zeigt den Fortschritt", s.ziele.auf.hat == 1 and s.ziele.auf.ziel == zi.auf.ziel and s.ziele.auf.phase == "laeuft")
	while zi.auf.phase == "laeuft" and zi.auf.hat < 50 do erlegt(A_, nil, true) end
	local g = A_.zmGeschenkt or 0
	pruefe("Geschafft: Lohn für jeden, als Geschenk verbucht (zählt nicht für XP und Coins)", zi.auf.phase == "fertig" and C_.punkte == 1000 + P.lohn(3) and g >= P.lohn(3), C_.punkte)
	local cp = C_.punkte
	erlegt(A_, nil, true) annehmen(A)
	pruefe("Kein zweiter Lohn in derselben Welle", C_.punkte == cp and zi.auf.phase == "fertig")
	ruhe() M.lauf(0.3)
	pruefe("Nach der Welle hängt der nächste", zi.auf.phase == "offen" and zi.auf.welle == 4 and zi.auf.art ~= "kopf")
	-- nah, granate, raum
	Zi.neuerAuftrag(4, "nah") annehmen(A) welle(4, 60) M.lauf(0.3)
	steh(A, V3.new(0, 0, 0))
	erlegt(A_, nil, false, V3.new(10, 0, 0)) local eins = zi.auf.hat
	erlegt(A_, nil, false, V3.new(25, 0, 0))
	pruefe("Aus der Nähe: bis 14 Studs zählt es, weiter weg nicht", eins == 1 and zi.auf.hat == 1)
	-- Welle vorbei, Ziel nicht erreicht
	local bp = B_.punkte
	ruhe() M.lauf(0.3)
	pruefe("Nicht geschafft: kein Lohn, es hängt ein neuer", B_.punkte == bp and zi.auf.phase == "offen" and zi.auf.welle == 5 and effekt("zmAuftrag").phase == "vorbei")
	Zi.neuerAuftrag(5, "granate") annehmen(A) welle(5, 60) M.lauf(0.3)
	erlegt(A_, nil, false) local null = zi.auf.hat
	steh(A, V3.new(-20, 0, 0))
	local z = zombie(V3.new(3, 0, 20)) z.hp = 1
	Gr.wirken(W.GRANATE.splitter, V3.new(0, 0.3, 20), A_)
	pruefe("Mit Granaten: nur, was die Granate erledigt", null == 0 and not z.lebt and zi.auf.hat == 1 and Gr.wirkt == false, zi.auf.hat)
	ruhe() M.lauf(0.3)
	Zi.neuerAuftrag(6, "raum") annehmen(A) welle(6, 60) M.lauf(0.3)
	pruefe("Raum-Auftrag nennt einen offenen Raum", ZW.offen(zi.auf.raum) and zi.auf.n == ZK.RAEUME[zi.auf.raum].n, zi.auf.n)
	zi.auf.raum = "halle"
	erlegt(A_, nil, false, V3.new(5, 0, 0)) local drin = zi.auf.hat
	local anderer = platz("automat", "rabatt")
	erlegt(A_, nil, false, vor(anderer))
	pruefe("… und zählt nur dort", drin == 1 and zi.auf.hat == 1, zi.auf.hat)
	-- Verlassen mitten im Auftrag
	local D = dazu("Dora", 104) M.lauf(2)
	local kd = kampf(D)
	if kd then kd.lebt = true end
	Sp.PlayerRemoving:Fire(D) D.Parent = nil M.lauf(0.5)
	pruefe("Jemand verlässt das Spiel: Der Auftrag läuft für die anderen weiter", zi.auf.phase == "laeuft" and zi.auf.hat == 1)
	ruhe() M.lauf(0.3)
	-- heil
	for _, k in { A_, B_, C_ } do k.lebt, k.hp = true, k.maxHp end
	Zi.neuerAuftrag(7, "heil") annehmen(A) reich(0) welle(7, 60) M.lauf(0.3) ruhe() M.lauf(0.3)
	pruefe("Keiner gefallen: am Ende der Welle gibt es den Lohn", A_.punkte == P.lohn(7) and C_.punkte == P.lohn(7), A_.punkte)
	Zi.neuerAuftrag(8, "heil") annehmen(A) reich(0) welle(8, 60) M.lauf(0.3)
	B_.t += 1 M.lauf(0.3)
	local aus = zi.auf.phase
	B_.t -= 1
	ruhe() M.lauf(0.3)
	pruefe("Einer gefallen: sofort verloren, kein Lohn", aus == "vorbei" and A_.punkte == 0)
	-- zu spät
	Zi.neuerAuftrag(9, "nah") welle(9, 2) M.lauf(0.3) annehmen(A)
	pruefe("Kaum noch Zombies übrig: Annehmen geht nicht mehr, und die Tafel sagt warum", zi.auf.phase == "vorbei" and string.find(letzte(A), "Zu spät") ~= nil, letzte(A))
	ruhe() M.lauf(0.3)
end

-- ---------- 7) Versorgungsabwurf ----------
do
	pruefe("Er kommt in den Wellen 3, 7, 11 …", P.kommt(3) and P.kommt(7) and P.kommt(11) and not P.kommt(1) and not P.kommt(4))
	start()
	welle(3, 50)
	M.lauf(P.ABWURF.nach - 1) local frueh = zi.kiste and zi.kiste.phase
	M.lauf(1.5)
	local x = zi.kiste
	local e = effekt("zmAbwurf")
	pruefe("Nach dem Anfang der Welle schwebt eine Kiste in einen offenen Raum, auf freien Boden", frueh == "kommt" and x and x.phase == "da" and ZW.offen(x.raum) and ZW.erreichbar(x.pos) and e.nr == x.nr and x.hoch >= 4 and e.pos == x.pos, x and x.raum)
	ruhe()
	local nahe = nil
	for _, p in S.plaetze do if math.abs(p.pos.Y - x.pos.Y) < 9 and (p.pos - x.pos).Magnitude < 7 then nahe = p.art end end
	pruefe("Sie steht vor keinem Kaufplatz", nahe == nil, nahe)
	local ort = V3.new(0, 0, 12)
	x.pos = ort
	reich(100) A_.zmStufen = nil Kampf.ausruestung(A_)
	steh(A, ort + V3.new(2, 0, 0)) steh(B, ort + V3.new(-2, 0, 0))
	kaufen(A, "fund:kiste") M.lauf(0.45)
	pruefe("Solange sie schwebt, geht sie nicht auf", zi.kiste ~= nil and A_.zmStufen == nil)
	M.lauf(P.ABWURF.fall) ruhe()
	steh(A, ort + V3.new(14, 0, 0)) kaufen(A, "fund:kiste") M.lauf(0.45)
	pruefe("Aus 14 Studs auch nicht", zi.kiste ~= nil)
	steh(A, ort + V3.new(2, 0, 0))
	local hp = A_.maxHp
	kaufen(A, "fund:kiste") kaufen(B, "fund:kiste") kaufen(A, "fund:kiste") M.lauf(0.45)
	pruefe("Zwei greifen zugleich zu: Der Erste bekommt die Panzerung, der Zweite nichts", zi.kiste == nil and A_.zmStufen.panzer == 1 and A_.maxHp == hp + L_.leben(1) - L_.leben(0) and (B_.zmStufen == nil or not B_.zmStufen.panzer), A_.maxHp)
	-- die anderen Inhalte
	local function oeffne(was: string)
		Zi.abwerfen(M.jetzt() - P.ABWURF.fall - 1, was, ort)
		local steht = zi.kiste.inhalt
		steh(A, ort + V3.new(2, 0, 0)) kaufen(A, "fund:kiste") M.lauf(0.45)
		return steht
	end
	A_.punkte = 0 local g = A_.zmGeschenkt or 0
	oeffne("geld")
	pruefe("Punkte: 600, als Geschenk verbucht", A_.punkte == 600 and A_.zmGeschenkt == g + 600)
	st.akkus = 1 oeffne("akku")
	local zwei = st.akkus
	st.akkus = Wel.AKKU.max local statt = oeffne("akku")
	pruefe("Akku: einer mehr, nie über das Höchste – dann steht gleich „Punkte“ dran", zwei == 2 and st.akkus == Wel.AKKU.max and statt == "geld")
	A_.hp, A_.ammo, A_.zm.n = 5, 0, 0 oeffne("voll")
	pruefe("Nachschub: Leben, Magazin und Granaten voll", A_.hp == A_.maxHp and A_.ammo == A_.werte.mag and A_.zm.n == 4)
	Zi.abwerfen(M.jetzt(), "geld", ort)
	local s = Zk.stand(C).ziele.kiste
	pruefe("Wer später kommt, erfährt von der Kiste aus dem Stand", s and s.nr == zi.kiste.nr and s.sek > 5 and s.rest > 60)
	M.lauf(P.ABWURF.fall + P.ABWURF.liegt + 0.5) ruhe()
	pruefe("Holt sie niemand, verschwindet sie", zi.kiste == nil)
end

-- ---------- 8) Drei Sicherungen ----------
local kasten = platz("sicherung")
do
	local orte = {}
	for _ = 1, 40 do Zi.beginn() for _, t in zi.teile do orte[t.raum] = true end end
	local n = 0 for _ in orte do n += 1 end
	pruefe("Je Match andere Verstecke, immer eins je Etage", n >= 12 and #zi.teile == 3, n)
	start()
	reich(0)
	A_.zm.plaetze, B_.zm.plaetze = 4, W.PLAETZE_MAX
	st.akkus = 1
	steh(A, vor(kasten)) kaufen(A, pid(kasten)) M.lauf(0.5)
	pruefe("Ohne Sicherungen tut der Kasten nichts und nennt eine Etage", not zi.fertig and A_.punkte == 0 and string.find(letzte(A), "0 von 3") ~= nil, letzte(A))
	steh(A, V3.new(0, 0, 0))
	local fern = Zk.stand(A).ziele.such
	local t1 = zi.teile[2]
	kaufen(A, "fund:teil2") M.lauf(0.45)
	pruefe("Aus der Ferne: nicht zu nehmen, und der Stand verrät keinen Ort", t1.da and (#fern.teile == 0 or fern.teile[1].nr ~= 2))
	for _, id in { "fund:teil0", "fund:teil4", "fund:teil", "fund:", "fund:teil11", "fund:kiste" } do kaufen(A, id) M.lauf(0.45) end
	for i, t in zi.teile do
		steh(A, t.pos + V3.new(1, 0, 0)) steh(B, t.pos + V3.new(-1, 0, 0)) M.lauf(0.1)
		if i == 1 then
			local nah = Zk.stand(A).ziele.such.teile
			pruefe("In der Nähe zeigt der Stand sie", #nah == 1 and nah[1].nr == 1)
		end
		kaufen(A, "fund:teil" .. i) kaufen(B, "fund:teil" .. i) M.lauf(0.45)
		if i == 2 then Sp.PlayerRemoving:Fire(C) C.Parent = nil M.lauf(0.5) end -- einer geht mitten in der Suche
	end
	pruefe("Alle drei gefunden, jede zählt einmal, auch wenn unterwegs jemand geht", zi.gefunden == 3 and string.find(letzte(B), "Alle drei") ~= nil, zi.gefunden .. " " .. letzte(B))
	steh(B, vor(kasten)) kaufen(B, pid(kasten)) kaufen(B, pid(kasten)) M.lauf(0.45) kaufen(B, pid(kasten)) M.lauf(0.45)
	pruefe("Eingesetzt: einmal Perk-Platz und 1.000 Punkte für alle, wer alle Plätze hat, bekommt 2.000; ein Akku", zi.fertig and A_.zm.plaetze == 5 and A_.punkte == 1000 and B_.zm.plaetze == W.PLAETZE_MAX and B_.punkte == 2000 and st.akkus == 2, A_.punkte .. "/" .. B_.punkte)
	ruhe()
end

-- ---------- 9) Aus und Neustart ----------
do
	Zi.neuerAuftrag(3, "kopf") annehmen(A) Zi.abwerfen(M.jetzt() - 20, "geld", V3.new(0, 0, 12))
	local lief = zi.auf.phase == "laeuft" and zi.kiste ~= nil
	A_.punkte = 0
	steh(A, V3.new(2, 0, 12))
	ZZ.phase = "ende" kaufen(A, "fund:kiste") Zk.wunsch(A, "fund:kiste") Zk.wunsch(A, pid(platz("automat", "rabatt"))) ZZ.phase = "spiel"
	local zu = A_.punkte == 0 and zi.kiste ~= nil
	Zk.aus()
	pruefe("Match zu Ende: nichts mehr zu nehmen, alles weg", lief and zu and zi.auf == nil and zi.kiste == nil and #zi.teile == 0 and zi.gefunden == 0 and not zi.fertig)
	Zk.wunsch(A, "fund:kiste") Zk.wunsch(A, "fund:teil1")
	pruefe("Danach bewirkt keine Bitte etwas", A_.punkte == 0)
	Zk.beginn()
	pruefe("Neues Match: Suche von vorn, keine Kiste, kein alter Auftrag", #zi.teile == 3 and zi.gefunden == 0 and not zi.fertig and zi.kiste == nil and zi.auf == nil)
end
print(string.format("zmausbau: %d gut, %d schlecht", gut, schlecht))
if schlecht > 0 then error("zmausbau: " .. schlecht .. " Prüfungen schlugen fehl", 0) end
