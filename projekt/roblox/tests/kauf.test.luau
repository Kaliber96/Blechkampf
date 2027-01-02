-- ===== Kauf gegen Robux (wird von tests/kauf.sh über tests/spielstand.sh gestartet) =====
local F, FD = geladen["shared/Fortschritt"], geladen["shared/Fortschritt"].D
local Verkauf, Kauf = geladen["shared/Verkauf"], geladen["server/Kauf"]
local Gui, Karte, Waffe = geladen["client/Gui"], geladen["client/Kaufkarte"], geladen["client/Waffe"]
local Sp, UIS = game:GetService("Players"), game:GetService("UserInputService")
local Aktion = geladen["shared/Netz"].holen("Aktion")
local X = M.kauf
local TAG = 86400
local STUFEN = FD.PASS.stufen

-- Was der Server wem schickt
local profile: { [any]: any }, meldungen: { [any]: { string } }, fensterAn: { [any]: number }, saetze = {}, {}, {}, {} :: { [string]: boolean }
do
	local echt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(r: any, an: any, a: any, ...)
		local name = r._p.Name
		if name == "Profil" then profile[an] = a end
		if name == "Meldung" then
			meldungen[an] = meldungen[an] or {}
			table.insert(meldungen[an], a)
			saetze[a] = true
		end
		if name == "Effekt" and a == "kauf" then fensterAn[an] = (fensterAn[an] or 0) + 1 end
		return echt(r, an, a, ...)
	end
end
-- Nebenher laufen Matches: Was sie zahlen, gehört nicht in die Rechnung mit dem Pass
local ausMatch: { [number]: number } = {}
do
	local echt = Spielstand.abrechnen
	Spielstand.abrechnen = function(s: any, ...)
		local p = Spielstand.von(s)
		local vor = if p then p.coins else 0
		local r = echt(s, ...)
		if p then ausMatch[s.UserId] = (ausMatch[s.UserId] or 0) + p.coins - vor end
		return r
	end
end
local function letzte(s: any): string
	local l = meldungen[s]
	return if l and #l > 0 then l[#l] else ""
end
local function gesagt(s: any, teil: string): boolean
	for _, t in meldungen[s] or {} do
		if string.find(t, teil, 1, true) then return true end
	end
	return false
end
local function kommt(name: string, id: number, warte: number?): any
	local s = M.spieler(name, id)
	Sp.PlayerAdded:Fire(s)
	M.lauf(warte or 1)
	return s
end
local function geht(s: any, warte: number?)
	Sp.PlayerRemoving:Fire(s)
	s.Parent = nil
	M.lauf(warte or 0.3)
end
-- Genau der Weg, den auch ein Schummler nähme: die Leitung vom Spieler zum Server
local function schickt(s: any, ...)
	Aktion.OnServerEvent:Fire(s, ...)
	M.lauf(0.06)
end
local function zahl(t: any): number
	local n = 0
	for _ in t do n += 1 end
	return n
end
local function kisten(p: any): number
	local n = 0
	for _, art in F.KISTEN_ARTEN do n += p.boxes[art] or 0 end
	return n
end
-- Pass-Stand setzen: so viele volle Stufen
local function stufe(s: any, n: number): any
	local p = Spielstand.von(s)
	p.bp.tok = n * FD.PASS.punkte
	return p
end
-- Was die Pass+-Reihe bis Stufe n wert ist
local function wertPlus(n: number, ohne: boolean?): { c: number, g: number, k: number }
	local w = { c = 0, g = 0, k = 0 }
	for i = 1, n do
		local r = F.passLohn("p", i)
		if ohne then r = Verkauf.ohneZufall(r) end
		if r.k == "c" then w.c += r.v elseif r.k == "gem" then w.g += r.v elseif r.k == "box" then w.k += 1 end
	end
	return w
end
local function texte(wo: any): string
	local t = {}
	for _, o in wo:GetDescendants() do
		if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text ~= "" then table.insert(t, o.Text) end
	end
	return table.concat(t, "\n")
end
local pg = ich:WaitForChild("PlayerGui")
local function karte(): any return pg:FindFirstChild("KaufKarte", true) end
local function druck(name: string)
	M.lauf(0.4) -- die Sperre gegen Doppeltipps abwarten
	local k = pg:FindFirstChild(name, true)
	if k then k.Activated:Fire() end
	M.lauf(0.06)
	return k ~= nil
end

if not Verkauf.an() then
	-- ---------- Verkauf aus: alles wie ohne ----------
	local s = kommt("Aus", 5101)
	local p = stufe(s, 10)
	schickt(s, "stand")
	local pass = profile[s].pass
	pruefe("Aus: Niemand fragt Roblox (Besitz, Richtlinie, Preis)", X.fragen == 0 and X.richtFragen == 0 and X.preisFragen == 0, X.fragen .. "/" .. X.richtFragen .. "/" .. X.preisFragen)
	-- Ohne Empfänger hakt Roblox einen Kauf von selbst ab, und die Ware käme nie an: Er ist auch ohne Nummern da und sagt „noch nicht“
	local beleg = X.bezahlt(s, 950, 5)
	M.lauf(0.5)
	pruefe("Aus: Eine Kaufbestätigung wird angenommen, aber nie abgehakt; im Spielstand ändert sich nichts", X.handlerZahl == 1 and X.antworten[beleg.PurchaseId] == "nein" and X.belege[beleg.PurchaseId] ~= nil and p.kb == nil and p.kv == nil, X.antworten[beleg.PurchaseId])
	pruefe("Aus: Im Profil steht nichts vom Verkauf", pass.robux == nil and pass.saison == nil and pass.ersatz == nil and pass.own == false)
	Gui.menu(true, "pass")
	M.lauf(0.1)
	local t = texte(pg)
	pruefe("Aus: keine Kaufkarte, kein Wort von Robux, der Satz „nie mit echtem Geld“ steht da", karte() == nil and not string.find(t, "Robux", 1, true) and string.find(t, "nie mit echtem Geld", 1, true) ~= nil)
	Gui.menu(true, "kistenkauf")
	M.lauf(0.1)
	pruefe("Aus: Auch auf der Seite „Kisten kaufen“ steht der Satz", string.find(texte(pg), "nie mit echtem Geld", 1, true) ~= nil)
	-- Kauf auf der Webseite, gefälschtes Signal und gefälschte Aktionen: alles ohne Wirkung
	X.fertig(s, "ja")
	local zuvor = #(meldungen[s] or {})
	schickt(s, "robuxPass")
	schickt(s, "passSchau")
	schickt(s, "pass", "p", 1)
	pruefe("Aus: Kaufsignal und gefälschte Aktionen ändern nichts", next(p.bp.cp) == nil and profile[s].pass.own == false and (fensterAn[s] or 0) == 0 and #X.fenster == 0 and X.fragen == 0 and letzte(s) == "Diese Reihe gehört zum Pass+." and #meldungen[s] == zuvor + 1)
	p.coins = FD.PASS.preis + 5
	schickt(s, "passPlus", "coin")
	pruefe("Aus: Pass+ mit Coins geht wie immer", p.bp.own == true and p.coins == 5 and profile[s].pass.own == true)
	local c0, g0, k0 = p.coins, p.gems, kisten(p)
	schickt(s, "pass", "f", 0)
	local w, frei = wertPlus(10), { c = 0, g = 0, k = 0 }
	for i = 1, 10 do
		local r = F.passLohn("f", i)
		if r.k == "c" then frei.c += r.v elseif r.k == "gem" then frei.g += r.v elseif r.k == "box" then frei.k += 1 end
	end
	pruefe("Aus: „Alles abholen“ gibt beide Reihen", zahl(p.bp.cp) == 10 and zahl(p.bp.cf) == 10 and p.coins == c0 + w.c + frei.c and p.gems == g0 + w.g + frei.g and kisten(p) == k0 + w.k + frei.k)
	-- Saisonwechsel ohne Pass+: Es bleibt nichts liegen
	local s2 = kommt("AusZwei", 5102)
	local p2 = stufe(s2, 10)
	M.zeitPlus = 20 * TAG
	schickt(s2, "stand")
	pruefe("Aus: Saisonwechsel legt nichts beiseite", p2.bp.s == "2027-01" and p2.bpo == nil and p2.bp.z == nil)
	M.zeitPlus = 0
	-- Abschuss-Effekte gibt es auch ohne Laden: zwei für Coins, einer ab 100 Abschüssen
	local e = kommt("AusEffekt", 5103)
	local pe = Spielstand.von(e)
	pe.st.kills = 100
	for _ = 1, 12 do schickt(e, "zier", "e", 0) M.lauf(1) end -- Erfolge, die jetzt fällig werden, zahlen sofort Coins: erst danach zählen
	pe.coins, pe.st.kills = 2000, 99
	schickt(e, "zier", "e", 1)
	pruefe("Effekte: „Frostbruch“ ist mit 99 Abschüssen zu und kostet nie Coins", e:GetAttribute("KaufEffekt") == nil and pe.coins == 2000 and next(pe.effekte) == nil, pe.coins)
	pe.st.kills = 100
	schickt(e, "zier", "e", 1)
	pruefe("Effekte: … mit 100 Abschüssen lässt er sich anlegen", e:GetAttribute("KaufEffekt") == 1 and pe.coins == 2000, e:GetAttribute("KaufEffekt"))
	schickt(e, "zier", "e", 2)
	pruefe("Effekte: „Schaumparty“ kostet einmal 1800 Coins und ist gleich angelegt", e:GetAttribute("KaufEffekt") == 2 and pe.coins == 200 and pe.effekte["2"] == true, pe.coins)
	schickt(e, "zier", "e", 3)
	schickt(e, "zier", "e", 1001)
	schickt(e, "zier", "e", 0.5)
	schickt(e, "zier", "e", "2")
	pruefe("Effekte: zu wenig Coins, Robux-Teil und Unsinn ändern nichts", e:GetAttribute("KaufEffekt") == 2 and pe.coins == 200 and pe.effekt == 2)
	geht(e, 1)
	e = kommt("AusEffekt", 5103)
	pruefe("Effekte: nach dem Wiederkommen noch da", e:GetAttribute("KaufEffekt") == 2 and Spielstand.von(e).effekte["2"] == true)
	schickt(e, "zier", "e", 0)
	pruefe("Effekte: „Ohne Effekt“ legt ab, der Besitz bleibt", e:GetAttribute("KaufEffekt") == nil and Spielstand.von(e).effekte["2"] == true)
	geht(e)
	fehlerZeigen("Verkauf aus")
	print(if ok then "Alle " .. n .. " Prüfungen mit Verkauf aus bestanden" else "FEHLER mit Verkauf aus")
	if not ok then error("Kauf-Prüfungen fehlgeschlagen") end
	return
end

-- ---------- 1) Kauf, Abbruch, Gratis-Probe ----------
do
	local s = kommt("Kaeufer", 5001)
	local p = stufe(s, 12)
	schickt(s, "stand")
	pruefe("Neu dabei: Pass+ zu, Kauf möglich", profile[s].pass.own == false and profile[s].pass.robux.s == "kaufen" and profile[s].pass.saison == false)
	schickt(s, "robuxPass")
	M.lauf(0.5)
	pruefe("Kaufknopf: Der Server fragt nach und gibt das Fenster genau einmal frei", fensterAn[s] == 1, fensterAn[s])
	X.fertig(s, "nein")
	M.lauf(1)
	pruefe("Abbruch: nichts frei, nichts gesagt, neuer Versuch möglich", profile[s].pass.own == false and profile[s].pass.robux.s == "kaufen" and meldungen[s] == nil)
	-- Doppelklick und Dauerklicken
	M.lauf(3)
	X.dauer = 1.5
	M.lauf(6) -- die letzte Antwort ist dann nicht mehr frisch
	local vor, fragen = fensterAn[s], X.fragen
	for _ = 1, 8 do schickt(s, "robuxPass") end
	M.lauf(2)
	pruefe("Doppelklick: acht Tipps, eine Frage an Roblox, ein Fenster", fensterAn[s] == vor + 1 and X.fragen == fragen + 1, (fensterAn[s] - vor) .. " Fenster, " .. (X.fragen - fragen) .. " Fragen")
	X.dauer = 0.2
	-- Gratis-Probe: dasselbe Signal wie ein Kauf
	X.fertig(s, "probe")
	M.lauf(2)
	schickt(s, "pass", "p", 1)
	M.lauf(1)
	pruefe("Gratis-Probe: Signal „gekauft“ schaltet nichts frei", profile[s].pass.own == false and next(p.bp.cp) == nil and gesagt(s, "Gratis-Probe") and profile[s].pass.robux.probe == true)
	-- Der echte Kauf danach
	X.fertig(s, "ja")
	M.lauf(1)
	pruefe("Kauf: sofort frei, mit Dank", profile[s].pass.own == true and profile[s].pass.robux.s == "gehoert" and gesagt(s, "für immer"))
	pruefe("Kauf: Im Spielstand steht nicht, wem der Pass gehört", p.bp.own == false and p.bp.v == nil)
	-- Abholen, auch doppelt und gleichzeitig
	local c0, g0, k0 = p.coins, p.gems, kisten(p)
	M.lauf(6)
	for _ = 1, 3 do Aktion.OnServerEvent:Fire(s, "pass", "p", 3) end
	M.lauf(1)
	local r3 = F.passLohn("p", 3)
	pruefe("Drei Tipps auf dieselbe Stufe: genau eine Belohnung", p.bp.cp["3"] == true and zahl(p.bp.cp) == 1 and (p.coins - c0) + (p.gems - g0) + (kisten(p) - k0) == (if r3.k == "box" then 1 else r3.v))
	for i = 1, 12 do p.bp.cf[tostring(i)] = true end
	p.bp.cp = {}
	c0, g0, k0 = p.coins, p.gems, kisten(p)
	M.lauf(6)
	for _ = 1, 3 do Aktion.OnServerEvent:Fire(s, "pass", "f", 0) end
	M.lauf(1)
	local w = wertPlus(12)
	pruefe("„Alles abholen“ dreimal: jede Stufe genau einmal", zahl(p.bp.cp) == 12 and p.coins == c0 + w.c and p.gems == g0 + w.g and kisten(p) == k0 + w.k, string.format("%d/%d Coins", p.coins - c0, w.c))
	-- Nicht noch einmal bezahlen
	p.coins, p.gems = 1e6, 1e4
	schickt(s, "passPlus", "coin")
	schickt(s, "passPlus", "gem")
	pruefe("Käufer bezahlt nicht noch einmal mit Coins oder Juwelen", p.coins == 1e6 and p.gems == 1e4 and p.bp.own == false and gesagt(s, "gehört dir schon für immer"))
	vor = fensterAn[s]
	schickt(s, "robuxPass")
	M.lauf(1)
	pruefe("Käufer: Der Server öffnet kein zweites Kauffenster", fensterAn[s] == vor)
	-- Rückerstattung: Neues bleibt zu, Abgeholtes bleibt
	X.konto[s.UserId] = nil
	stufe(s, 14)
	M.lauf(6)
	local c1 = p.coins
	schickt(s, "pass", "p", 13)
	M.lauf(1)
	pruefe("Rückerstattung: nichts Neues mehr, das Abgeholte bleibt", p.bp.cp["13"] == nil and p.coins == c1 and zahl(p.bp.cp) == 12 and profile[s].pass.own == false and profile[s].pass.robux.s == "kaufen")
	geht(s)
	fehlerZeigen("Kauf")
end

-- ---------- 2) Roblox zeigt den Kauf erst später ----------
do
	local s = kommt("Spaet", 5002)
	stufe(s, 5)
	X.fertig(s, "ja", 8)
	M.lauf(2)
	schickt(s, "stand")
	local p = Spielstand.von(s)
	p.coins = 1e6
	schickt(s, "passPlus", "coin")
	pruefe("Kauf noch nicht sichtbar: „wird geprüft“, keine Freischaltung, keine Coins weg", profile[s].pass.robux.s == "prueft" and profile[s].pass.own == false and p.coins == 1e6 and p.bp.own == false)
	M.lauf(30)
	pruefe("… wird von selbst nachgeholt", profile[s].pass.own == true and gesagt(s, "Danke!"))
	geht(s)
	-- Signal, aber nie Besitz: Das Nachfragen hört auf
	local s2 = kommt("Nie", 5003)
	game:GetService("MarketplaceService").PromptGamePassPurchaseFinished:Fire(s2, 777, true)
	M.lauf(150)
	local f = X.fragen
	M.lauf(60)
	pruefe("Signal ohne Kauf: Der Server hört nach zwei Minuten auf zu fragen, nichts ist frei", X.fragen == f and profile[s2].pass.own == false and profile[s2].pass.robux.s == "kaufen", X.fragen - f)
	-- Fremder Pass, Signal für einen anderen
	game:GetService("MarketplaceService").PromptGamePassPurchaseFinished:Fire(s2, 778, true)
	M.lauf(1)
	pruefe("Signal zu einem anderen Pass: keine Frage", X.fragen == f)
	geht(s2)
	fehlerZeigen("Verspäteter Kauf")
end

-- ---------- 3) Ausfall und Wiederkehr ----------
do
	X.konto[5004] = "ja"
	X.ausfall = true
	local s = kommt("Ausfall", 5004)
	local p = stufe(s, 6)
	M.lauf(8)
	pruefe("Ausfall beim Betreten: Zustand „nicht erreichbar“, nichts frei", profile[s].pass.own == false and profile[s].pass.robux.s == "aus", profile[s].pass.robux.s)
	p.coins = 1e6
	schickt(s, "passPlus", "coin")
	pruefe("Ausfall: Coins werden nicht abgebucht, höfliche Meldung", p.coins == 1e6 and letzte(s) == Kauf.AUSFALL)
	schickt(s, "pass", "p", 1)
	pruefe("Ausfall: Die Belohnung bleibt liegen", next(p.bp.cp) == nil and letzte(s) == Kauf.AUSFALL)
	schickt(s, "robuxPass")
	M.lauf(1)
	pruefe("Ausfall: kein Kauffenster", (fensterAn[s] or 0) == 0)
	schickt(s, "pass", "f", 0)
	pruefe("Ausfall: Die freie Reihe geht trotzdem", zahl(p.bp.cf) == 6 and next(p.bp.cp) == nil)
	X.ausfall = false
	M.lauf(35)
	pruefe("Wiederkehr: von selbst frei", profile[s].pass.own == true)
	-- Ausfall mitten in der Sitzung: Der alte Besitz reicht nicht zum Auszahlen
	X.ausfall = true
	M.lauf(6)
	local c = p.coins
	schickt(s, "pass", "f", 0)
	M.lauf(1)
	pruefe("Ausfall später: nichts ausgezahlt, nichts verloren, Meldung", next(p.bp.cp) == nil and p.coins == c and letzte(s) == Kauf.AUSFALL)
	X.ausfall = false
	M.lauf(10)
	schickt(s, "pass", "f", 0)
	M.lauf(1)
	pruefe("… danach kommt alles", zahl(p.bp.cp) == 6)
	-- Kaputte Antworten gelten als Ausfall
	stufe(s, 8)
	for _, w in { {}, { wert = "ja" }, { wert = {} }, { wert = { Owned = 1 } } } do
		X.kaputt = w
		M.lauf(8)
		schickt(s, "pass", "p", 7)
		M.lauf(1)
	end
	pruefe("Kaputte Antworten (nichts, Text, leere Tabelle, falsche Art) schalten nichts frei", p.bp.cp["7"] == nil)
	X.kaputt = nil
	geht(s)
	X.kaputt = { wert = { Owned = 1, Active = 1 } }
	local s3 = kommt("Falsch", 5008, 8)
	pruefe("Falsche Art der Antwort von Anfang an: gilt als Ausfall", profile[s3].pass.robux.s == "aus" and profile[s3].pass.own == false, profile[s3].pass.robux.s)
	X.kaputt = nil
	-- Signal „gekauft“, während Roblox nicht antwortet
	M.lauf(40)
	X.ausfall = true
	local p3 = stufe(s3, 3)
	X.fertig(s3, "ja")
	M.lauf(3)
	schickt(s3, "stand")
	schickt(s3, "pass", "p", 1)
	M.lauf(1)
	pruefe("Signal „gekauft“ während eines Ausfalls: noch nichts frei", profile[s3].pass.own == false and next(p3.bp.cp) == nil and profile[s3].pass.robux.s == "prueft", profile[s3].pass.robux.s)
	-- Er geht: Danach fragt niemand mehr nach ihm
	geht(s3, 1)
	local f3 = X.fragen
	M.lauf(70)
	pruefe("Nach dem Verlassen wird nicht weiter gefragt", X.fragen == f3, X.fragen - f3)
	X.ausfall = false
	s3 = kommt("Falsch", 5008, 2)
	pruefe("… und beim nächsten Besuch ist der Kauf da", profile[s3].pass.own == true)
	geht(s3)
	-- Eine Antwort, die nie kommt
	X.haengt = true
	X.konto[5005] = "ja"
	local s2 = kommt("Haenger", 5005)
	M.lauf(50)
	pruefe("Roblox antwortet gar nicht: Nach der Frist gilt es als Ausfall", profile[s2].pass.robux.s == "aus", profile[s2].pass.robux.s)
	X.haengt = false
	M.lauf(40)
	pruefe("… und wird danach geklärt", profile[s2].pass.own == true)
	geht(s2)
	fehlerZeigen("Ausfall")
end

-- ---------- 4) Kauf außerhalb des Spiels ----------
do
	X.konto[5006] = "ja"
	local s = kommt("Webseite", 5006)
	pruefe("Vorher auf der Webseite gekauft: beim Betreten frei", profile[s].pass.own == true and meldungen[s] == nil)
	geht(s)
	local s2 = kommt("Nebenbei", 5007)
	X.konto[5007] = "ja"
	M.lauf(20)
	schickt(s2, "passSchau")
	M.lauf(0.5)
	local frueh = profile[s2].pass.own
	M.lauf(15)
	local f = X.fragen
	schickt(s2, "passSchau")
	M.lauf(0.5)
	pruefe("Während des Spiels auf der Webseite gekauft: frei, sobald man die Pass-Seite öffnet", frueh == false and profile[s2].pass.own == true and X.fragen == f + 1)
	for _ = 1, 20 do schickt(s2, "passSchau") end
	M.lauf(1)
	pruefe("Pass-Seite zwanzigmal geöffnet: keine weitere Frage", X.fragen == f + 1)
	geht(s2)
	fehlerZeigen("Kauf außerhalb")
end

-- ---------- 5) Saisonwechsel ----------
local function altesLager(id: number, bp: any, mehr: any?)
	local st: any = { v = 1, coins = 100, gems = 0, xp = 1000, wf = { blaster = true }, skins = { ["0"] = true }, st = { matches = 5, kills = 3 }, bp = bp, sf = 1, ev = 1, ew = {} }
	for k, v in mehr or {} do st[k] = v end
	for _, x in F.SCHRITTE do st.ew[x.id] = true end
	M.lager["u" .. id] = st
end
do
	local w = wertPlus(20)
	local frei: { [string]: boolean } = {}
	for i = 1, 20 do frei[tostring(i)] = true end
	-- offline: gekauft, im November Stufe 20, jetzt ist Dezember
	X.konto[5010] = "ja"
	altesLager(5010, { s = "2026-11", own = false, tok = 20 * FD.PASS.punkte, cf = table.clone(frei), cp = { ["2"] = true } })
	local s = kommt("Wechsel", 5010, 2)
	local p = Spielstand.von(s)
	local r2 = F.passLohn("p", 2)
	local c, g, k = w.c - (if r2.k == "c" then r2.v else 0), w.g - (if r2.k == "gem" then r2.v else 0), w.k - (if r2.k == "box" then 1 else 0)
	pruefe("Saisonwechsel offline: Käufer bekommt die offene Pass+-Reihe der alten Saison, Abgeholtes nicht noch einmal", p.coins == 100 + c and p.gems == g and kisten(p) == k and p.bpo == nil and gesagt(s, "Pass+-Belohnungen gutgeschrieben"), string.format("%d von %d Coins, %d Kisten", p.coins - 100, c, kisten(p)))
	pruefe("… und die neue Saison ist wieder frei und leer", profile[s].pass.own == true and p.bp.s == "2026-12" and next(p.bp.cp) == nil)
	M.lauf(70)
	schickt(s, "stand")
	pruefe("… nur einmal", p.coins == 100 + c + (ausMatch[5010] or 0), (ausMatch[5010] or 0) .. " Coins aus einem Match")
	geht(s)
	s = kommt("Wechsel", 5010, 2)
	pruefe("… auch nach dem Wiederkommen", Spielstand.von(s).coins == 100 + c + (ausMatch[5010] or 0))
	geht(s)
	-- Wem er nicht gehört: nichts
	altesLager(5011, { s = "2026-11", own = false, tok = 20 * FD.PASS.punkte, cf = table.clone(frei), cp = {} })
	s = kommt("OhnePass", 5011, 2)
	p = Spielstand.von(s)
	pruefe("Saisonwechsel ohne Pass: nichts gutgeschrieben, nichts liegt herum", p.coins == 100 and p.bpo == nil and kisten(p) == 0 and meldungen[s] == nil)
	geht(s)
	-- Mit Coins gekaufte Saison: wie immer, sofort
	X.ausfall = true
	altesLager(5012, { s = "2026-11", own = true, v = F.PASS_FASSUNG, tok = 20 * FD.PASS.punkte, cf = table.clone(frei), cp = {} })
	s = kommt("MitCoins", 5012, 0.1)
	p = Spielstand.von(s)
	pruefe("Saison mit Coins gekauft: Auszahlung wie immer, ohne auf Roblox zu warten", p.coins == 100 + w.c and p.bpo == nil and kisten(p) == w.k)
	geht(s)
	-- Ausfall beim Wechsel, Spieler geht, kommt wieder
	X.konto[5013] = "ja"
	altesLager(5013, { s = "2026-11", own = false, tok = 20 * FD.PASS.punkte, cf = table.clone(frei), cp = {} })
	s = kommt("Geduld", 5013, 3)
	p = Spielstand.von(s)
	pruefe("Wechsel während eines Ausfalls: Die alte Reihe bleibt liegen", p.coins == 100 and p.bpo ~= nil and p.bpo["2026-11"].tok == 20 * FD.PASS.punkte)
	geht(s, 1)
	pruefe("… sie wird gespeichert", M.lager["u5013"].bpo ~= nil and M.lager["u5013"].bpo["2026-11"] ~= nil)
	s = kommt("Geduld", 5013, 3)
	M.lauf(4)
	X.ausfall = false
	M.lauf(40)
	p = Spielstand.von(s)
	pruefe("… und kommt, sobald Roblox wieder antwortet – genau einmal", p.coins == 100 + w.c + (ausMatch[5013] or 0) and p.gems == w.g and kisten(p) == w.k and p.bpo == nil)
	geht(s)
	-- online: Mitternacht am Monatsende
	X.konto[5014] = "ja"
	s = kommt("Mitternacht", 5014, 1)
	p = stufe(s, 20)
	p.bp.cf = table.clone(frei)
	local c0 = p.coins
	M.lauf(6) -- die Antwort vom Betreten ist dann nicht mehr frisch
	M.zeitPlus = 20 * TAG
	Spielstand.senden(s)
	pruefe("Wechsel im laufenden Spiel: Erst fragen, dann zahlen", p.coins == c0 and p.bpo ~= nil)
	M.lauf(1)
	pruefe("… Antwort da: ausgezahlt", p.coins == c0 + w.c and p.bpo == nil and p.bp.s == "2027-01")
	geht(s)
	M.zeitPlus = 0
	-- Beschädigter Stand
	altesLager(5015, { s = "2026-12", own = false, tok = 0, cf = {}, cp = {}, z = "ja" }, { bpo = { ["2026-11"] = "kaputt", ["2026-10"] = { tok = 1e12, cp = {} }, ["2026-09"] = { tok = -5, cp = {} }, [3] = {} } })
	X.ausfall = true
	s = kommt("Kaputt", 5015, 1)
	p = Spielstand.von(s)
	pruefe("Beschädigte Merkliste: nur der brauchbare Teil bleibt, höchstens " .. STUFEN .. " Stufen", zahl(p.bpo) == 1 and p.bpo["2026-10"].tok == STUFEN * FD.PASS.punkte and p.bp.z == nil)
	X.ausfall = false
	geht(s)
	fehlerZeigen("Saisonwechsel")
end

-- ---------- 6) Schnelles Verlassen ----------
do
	local s = kommt("Fluechtig", 5020)
	local p = stufe(s, 5)
	X.dauer = 2
	X.fertig(s, "ja")
	Aktion.OnServerEvent:Fire(s, "pass", "f", 0)
	geht(s, 5)
	pruefe("Während des Kaufs gegangen: kein Fehler, nichts halb gebucht", next(p.bp.cp) == nil and #M.fehler == 0)
	X.dauer = 0.2
	s = kommt("Fluechtig", 5020, 2)
	p = Spielstand.von(s)
	pruefe("… beim Wiederkommen ist der Pass da, die Stufen auch", profile[s].pass.own == true and F.passStufe(p.bp.tok) == 5)
	M.lauf(6)
	X.dauer = 2
	schickt(s, "pass", "f", 0)
	geht(s, 5)
	X.dauer = 0.2
	s = kommt("Fluechtig", 5020, 2)
	pruefe("Beim Abholen gegangen: Die Belohnungen liegen noch da", next(Spielstand.von(s).bp.cp) == nil)
	geht(s)
	-- schon weg, bevor der Stand geladen ist
	local f = X.fragen
	M.leseWarten = { u5021 = 2 }
	M.lagerWarten = { u5021 = 2 }
	local s2 = M.spieler("Blitz", 5021)
	Sp.PlayerAdded:Fire(s2)
	M.lauf(0.5)
	geht(s2, 5)
	M.leseWarten, M.lagerWarten = nil, nil
	pruefe("Weg, bevor der Stand geladen ist: keine Frage an Roblox", X.fragen == f)
	fehlerZeigen("Schnelles Verlassen")
end

-- ---------- 7) Gefälschte Aktionen ----------
do
	local s = kommt("Schummler", 5030)
	local p = stufe(s, STUFEN)
	local c0, g0, k0 = p.coins, p.gems, kisten(p)
	for _, a in { { "pass", "p", 1 }, { "pass", "p", STUFEN }, { "pass", "p", 0 / 0 }, { "pass", "p", "1" }, { "pass", { "p" }, 1 }, { "robuxPass", true, 777 }, { "passSchau", { Owned = true } }, { "passPlus", "robux" }, { "passPlus", "ja" }, { "kauf" }, { "gehoert", true } } do
		schickt(s, table.unpack(a))
		M.lauf(0.3)
	end
	pruefe("Gefälschte Aktionen: Pass+ bleibt zu, nichts gutgeschrieben", next(p.bp.cp) == nil and p.coins == c0 and p.gems == g0 and kisten(p) == k0 and p.bp.own == false and profile[s].pass.own == false)
	local f, w0 = X.fragen, M.jetzt()
	for _ = 1, 300 do Aktion.OnServerEvent:Fire(s, "robuxPass") Aktion.OnServerEvent:Fire(s, "pass", "p", 1) Aktion.OnServerEvent:Fire(s, "passSchau") end
	M.lauf(5)
	pruefe("900 Anfragen auf einmal: höchstens zwei Fragen an Roblox", X.fragen - f <= 2, X.fragen - f)
	geht(s)
	fehlerZeigen("Gefälschte Aktionen")
end

-- ---------- 8) Bezahlter Zufall gesperrt oder unbekannt ----------
do
	X.sperre[5040] = true
	local s = kommt("Gesperrt", 5040)
	local p = stufe(s, 30)
	schickt(s, "robuxPass")
	M.lauf(1)
	pruefe("Gesperrtes Land: kein Kaufangebot, kein Fenster", profile[s].pass.robux.s == "gesperrt" and (fensterAn[s] or 0) == 0 and gesagt(s, "nicht verfügbar"))
	p.coins, p.gems = 1e6, 1e5
	schickt(s, "kisteKauf", "b", 1)
	pruefe("Gesperrtes Land ohne Pass: Kisten für Coins wie immer", p.boxes.b == 1 and p.coins == 1e6 - F.KISTEN_PREIS.b)
	-- außerhalb gekauft
	X.konto[5040] = "ja"
	M.lauf(31)
	schickt(s, "passSchau")
	M.lauf(1)
	pruefe("Außerhalb gekauft: Reihe frei, der feste Ersatz steht im Profil", profile[s].pass.own == true and profile[s].pass.ersatz == true)
	for i = 1, 30 do p.bp.cf[tostring(i)] = true end
	p.coins, p.gems = 0, 0
	local k0, w = kisten(p), wertPlus(30, true)
	schickt(s, "pass", "f", 0)
	M.lauf(1)
	pruefe("Gesperrt mit Pass: feste Coins statt Kisten", p.coins == w.c and w.k == 0 and w.c > wertPlus(30).c and kisten(p) == k0 and p.gems == w.g, p.coins .. " statt " .. wertPlus(30).c .. " Coins")
	p.coins, p.gems = 1e6, 1e5
	local tok = p.bp.tok
	for _, a in { { "kisteKauf", "b", 1 }, { "kisteKauf", "m", 5 }, { "kisteJetzt", "g" }, { "titan", "coin" }, { "titan", "gem" }, { "drache", "gem" }, { "passStufe", "coin" } } do schickt(s, table.unpack(a)) end
	local mitKiste, ohne = 0, 0
	for tag = 0, 11 do
		M.zeitPlus = tag * TAG
		for _, o in F.angebote(geladen["shared/Regeln"].tagNr(M.os.time())) do
			local drin = false
			for _, g in o.give do drin = drin or g[1] == "box" or g[1] == "tier" end
			local c, g = p.coins, p.gems
			schickt(s, "angebot", o.id)
			if drin then mitKiste += 1 elseif p.coins == c and p.gems == g then ohne += 1 end
			if drin and (p.coins ~= c or p.gems ~= g) then ohne += 100 end
		end
	end
	M.zeitPlus = 0
	pruefe("Gesperrt mit Pass: kein Weg zu einer Kiste über Coins oder Juwelen, freundliche Meldung", kisten(p) == k0 and p.bp.tok == tok and mitKiste > 0 and ohne == 0 and gesagt(s, "Erspielte Kisten gehören dir weiter"), mitKiste .. " Angebote mit Kiste, " .. ohne)
	schickt(s, "kiste", "b")
	pruefe("… erspielte Kisten lassen sich öffnen", p.boxes.b == 0)
	-- Saisonwechsel mit Sperre
	stufe(s, 30)
	p.bp.cp, p.coins, p.gems = {}, 0, 0
	local frei: { [string]: boolean } = {}
	for i = 1, 30 do frei[tostring(i)] = true end
	p.bp.cf = frei
	k0 = kisten(p)
	M.zeitPlus = 20 * TAG
	Spielstand.senden(s)
	M.lauf(2)
	pruefe("Gesperrt, Saisonwechsel: ebenfalls feste Coins statt Kisten", p.coins == w.c and kisten(p) == k0 and p.bpo == nil)
	M.zeitPlus = 0
	geht(s)
	-- noch unbekannt
	X.richtAusfall = true
	local s2 = kommt("Unbekannt", 5041)
	local p2 = stufe(s2, 30)
	M.lauf(8)
	schickt(s2, "robuxPass")
	M.lauf(1)
	pruefe("Land unbekannt: kein Fenster", (fensterAn[s2] or 0) == 0 and profile[s2].pass.robux.s == "aus" and letzte(s2) == Kauf.AUSFALL)
	X.konto[5041] = "ja"
	M.lauf(31)
	schickt(s2, "passSchau")
	M.lauf(1)
	p2.coins = 1e6
	local k2 = kisten(p2)
	schickt(s2, "kisteKauf", "b", 1)
	pruefe("Land unbekannt, Pass gehört ihm: keine Kiste für Coins, die Meldung spricht nur vom Ausfall", p2.coins == 1e6 and kisten(p2) == k2 and letzte(s2) == Kauf.AUSFALL, letzte(s2))
	schickt(s2, "pass", "f", 0)
	M.lauf(1)
	local kistenStufen = wertPlus(30).k
	local freiK = 0
	for i = 1, 30 do if F.passLohn("f", i).k == "box" then freiK += 1 end end
	pruefe("Land unbekannt, Pass gehört ihm: alles außer den Kisten der Pass+-Reihe, die bleiben liegen", zahl(p2.bp.cp) == 30 - kistenStufen and kisten(p2) == k2 + freiK, zahl(p2.bp.cp) .. " Stufen")
	X.richtAusfall = false
	M.lauf(65)
	schickt(s2, "pass", "f", 0)
	M.lauf(1)
	pruefe("… Antwort da (erlaubt): Die Kisten kommen", zahl(p2.bp.cp) == 30 and kisten(p2) == k2 + freiK + kistenStufen)
	geht(s2)
	fehlerZeigen("Bezahlter Zufall")
end

-- ---------- 9) Seite, Preis, Fenster ----------
do
	local p = Spielstand.von(ich)
	Gui.menu(true, "pass")
	M.lauf(1)
	local t = texte(karte())
	pruefe("Karte: Preis von Roblox auf dem Knopf", string.find(t, "Kaufen · 123 Robux", 1, true) ~= nil, t)
	pruefe("Karte: einmalig, durch Spielen, Inhalt und Chancen stehen da", string.find(t, "Einmal kaufen", 1, true) and string.find(t, "durch Spielen", 1, true) and string.find(t, "Kisten: 9", 1, true) and string.find(t, "Chancen", 1, true) and string.find(t, "Drachenfürst", 1, true))
	local alles = texte(pg)
	pruefe("Verkauf an: Der Satz „nie mit echtem Geld“ ist weg", not string.find(alles, "nie mit echtem Geld", 1, true))
	pruefe("Karte: kein Druck", not string.find(t, "heute", 1, true) and not string.find(t, "nur noch", 1, true) and not string.find(t, "!", 1, true))
	-- Knopf: groß genug und in der Liste, die der Controller abläuft
	local k = pg:FindFirstChild("RobuxKaufen", true)
	pruefe("Kaufknopf: mit Controller wählbar, hoch genug", k ~= nil and k.Selectable ~= false and k.Size.Y.Offset >= 40)
	local kam = M.workspace.CurrentCamera
	local altB = kam.ViewportSize
	kam.ViewportSize = M.Vector2.new(800, 360)
	Gui.menu(true, "pass")
	k = pg:FindFirstChild("RobuxKaufen", true)
	pruefe("Handy: Knopf über die volle Breite, 44 hoch", k ~= nil and k.Size.X.Scale == 1 and k.Size.Y.Offset >= 44)
	kam.ViewportSize = altB
	-- Fenster
	local vor = #X.fenster
	Gui.menu(true, "pass")
	druck("RobuxKaufen")
	M.lauf(1)
	pruefe("Tipp auf „Kaufen“: genau ein Fenster von Roblox, mit der Nummer aus Verkauf.luau", #X.fenster == vor + 1 and X.fenster[#X.fenster].id == Verkauf.PASS_PLUS and X.fenster[#X.fenster].sp == ich and Gui.kaufOffen == true)
	-- Das Match beginnt, während das Fenster offen ist
	Gui.menu(false)
	M.lauf(0.2)
	local decke = pg:FindFirstChild("BlechduellKauf")
	pruefe("Menü zu, Fenster offen: Maus frei", UIS.MouseIconEnabled == true and decke ~= nil and decke.Enabled == true and Gui.kaufOffen == true)
	UIS.InputBegan:Fire({ UserInputType = M.Enum.UserInputType.MouseButton1, KeyCode = M.Enum.KeyCode.Unknown }, false)
	UIS.InputEnded:Fire({ UserInputType = M.Enum.UserInputType.MouseButton1, KeyCode = M.Enum.KeyCode.Unknown }, false)
	-- derselbe Klick mitten im Match: einmal mit offenem Fenster, zur Gegenprobe einmal ohne
	local function klick(offen: boolean): boolean
		local stand, figur, menue = Gui.stand, Waffe.figur, Gui.menuOffen
		local s2 = table.clone(stand)
		Waffe.figur = function(): any return {}, {}, {} end -- wer gerade ausgeschieden ist, könnte so oder so nicht schießen
		s2.phase, s2.untaetig = "spiel", nil
		Gui.stand, Gui.kaufOffen, Waffe.feuert = s2, offen, false
		Gui.menuOffen = false -- am Ende eines Matches geht das Menü von selbst auf
		UIS.InputBegan:Fire({ UserInputType = M.Enum.UserInputType.MouseButton1, KeyCode = M.Enum.KeyCode.Unknown }, false)
		local f = Waffe.feuert == true
		UIS.InputEnded:Fire({ UserInputType = M.Enum.UserInputType.MouseButton1, KeyCode = M.Enum.KeyCode.Unknown }, false)
		Gui.stand, Gui.kaufOffen, Waffe.feuert, Waffe.figur, Gui.menuOffen = stand, true, false, figur, menue
		return f
	end
	local mit, ohneF = klick(true), klick(false)
	pruefe("… und kein Schuss, auch mitten im Match (ohne Fenster schießt derselbe Klick)", mit == false and ohneF == true, tostring(mit) .. "/" .. tostring(ohneF) .. " Menü " .. tostring(Gui.menuOffen) .. ", Art " .. tostring(Gui.stand.modus) .. ", Phase " .. tostring(Gui.stand.phase) .. ", Rakete " .. tostring(geladen["client/Lenkbild"].aktiv) .. ", Sprachwahl " .. tostring(Gui.sprachwahl.offen))
	X.fertig(ich, "nein")
	M.lauf(0.2)
	pruefe("Abbruch: Alles ist wieder wie vorher", Gui.kaufOffen == false and decke.Enabled == false)
	-- Signal bleibt aus: Zeitgrenze, Tipp daneben, Menü-Taste
	local function auf(): boolean
		M.lauf(3)
		Gui.menu(true, "pass")
		druck("RobuxKaufen")
		M.lauf(1)
		return Gui.kaufOffen
	end
	local a1 = auf()
	Gui.menu(false)
	M.lauf(Karte.FRIST + 1)
	pruefe("Signal bleibt aus: Nach der Frist ist nichts verklemmt", a1 and Gui.kaufOffen == false and decke.Enabled == false)
	local a2 = auf()
	Gui.menu(false)
	decke:FindFirstChild("MausFrei").Activated:Fire()
	pruefe("Ein Tipp daneben beendet es", a2 and Gui.kaufOffen == false)
	local a3 = auf()
	Gui.menu(false)
	UIS.InputBegan:Fire({ UserInputType = M.Enum.UserInputType.Keyboard, KeyCode = M.Enum.KeyCode.M }, false)
	pruefe("Die Menü-Taste beendet es", a3 and Gui.kaufOffen == false and Gui.menuOffen == true)
	local a4 = auf()
	UIS.InputBegan:Fire({ UserInputType = M.Enum.UserInputType.Gamepad1, KeyCode = M.Enum.KeyCode.ButtonB }, true)
	pruefe("Controller: B im Kauffenster schließt nicht das Menü dahinter", a4 and Gui.menuOffen == true)
	X.fertig(ich, "nein")
	-- Fenster kommt nicht mehr, wenn das Menü schon zu ist
	vor = #X.fenster
	M.lauf(6)
	Gui.menu(true, "pass")
	X.dauer = 2
	druck("RobuxKaufen")
	Gui.menu(false)
	M.lauf(3)
	X.dauer = 0.2
	pruefe("Menü geschlossen, bevor die Antwort da ist: kein Fenster mitten im Spiel", #X.fenster == vor and Gui.kaufOffen == false)
	M.lauf(3)
	X.fensterFehler = true
	Gui.menu(true, "pass")
	druck("RobuxKaufen")
	M.lauf(1)
	pruefe("Fenster lässt sich nicht öffnen: nichts verklemmt", Gui.kaufOffen == false)
	X.fensterFehler = false
	-- Saison schon mit Coins gekauft
	p.bp.own, p.bp.v = true, F.PASS_FASSUNG
	Spielstand.senden(ich)
	M.lauf(0.2)
	pruefe("Saison schon mit Coins gekauft: Das steht vor dem Kauf auf der Karte", string.find(texte(karte()), "In dieser Saison hast du Pass+ schon", 1, true) ~= nil and pg:FindFirstChild("RobuxKaufen", true) ~= nil)
	stufe(ich, 4)
	p.bp.cp = { ["1"] = true }
	M.lauf(3)
	druck("RobuxKaufen")
	M.lauf(1)
	X.fertig(ich, "ja")
	M.lauf(1)
	pruefe("Danach gekauft: nichts verloren, Karte sagt „gehört dir“, kein Kaufknopf mehr", p.bp.own == true and p.bp.cp["1"] == true and string.find(texte(karte()), "Gehört dir für immer", 1, true) ~= nil and pg:FindFirstChild("RobuxKaufen", true) == nil)
	p.bp.own, p.bp.v, p.bp.cp = false, nil, {}
	X.konto[ich.UserId] = nil
	M.lauf(31)
	schickt(ich, "passSchau")
	M.lauf(1)
	-- Preis: Ausfall, nicht im Verkauf
	X.pass[777].PriceInRobux, X.pass[777].IsForSale = nil, false
	M.lauf(301)
	Gui.menu(true, "pass")
	M.lauf(1)
	k = pg:FindFirstChild("RobuxKaufen", true)
	pruefe("Nicht im Verkauf: kein Knopf, ein ruhiger Satz", k ~= nil and k.Visible == false and pg:FindFirstChild("NichtDa", true).Visible == true)
	X.pass[777].PriceInRobux, X.pass[777].IsForSale = 77, true
	X.preisAusfall = true
	geladen["client/Kauffenster"].vergessen("passplus") -- wie beim ersten Öffnen: noch nie ein Preis da gewesen
	Gui.menu(true, "pass")
	M.lauf(1)
	k = pg:FindFirstChild("RobuxKaufen", true)
	pruefe("Preis nicht abrufbar: neutraler Knopf ohne Zahl", k.Visible == true and k.Text == "Preis ansehen", k.Text)
	X.preisAusfall = false
	local profilVor, phaseVor = profile[ich], Gui.stand.phase
	M.lauf(8)
	-- (Endet nebenher ein Match, baut das neue Profil die Seite ohnehin neu auf: Dann zählt nur der Preis auf dem Knopf)
	local ruhig = profile[ich] == profilVor and Gui.stand.phase == phaseVor
	local k2 = pg:FindFirstChild("RobuxKaufen", true)
	pruefe("Preis kommt nach: derselbe Knopf, jetzt mit dem neuen Preis", k2 ~= nil and (k2 == k or not ruhig) and k2.Text == "Kaufen · 77 Robux", tostring(k2 and k2.Text) .. (if ruhig then "" else ", Seite nebenher neu"))
	-- Zustände der Karte
	for z, teil in { gesperrt = "nicht verfügbar", aus = "nicht erreichbar", prueft = "geprüft" } do
		local q = table.clone(profile[ich])
		q.pass = table.clone(q.pass)
		q.pass.robux = { s = z }
		Gui.menu(true, "pass") -- ein Matchbeginn kann es geschlossen haben
		Gui.profilNeu(q)
		pruefe("Karte im Zustand „" .. z .. "“: Satz da, kein Kaufknopf", string.find(texte(karte()), teil, 1, true) ~= nil and pg:FindFirstChild("RobuxKaufen", true) == nil)
	end
	-- Ersatz auf der Schiene
	local q = table.clone(profile[ich])
	q.pass = table.clone(q.pass)
	q.pass.ersatz, q.pass.own, q.pass.robux = true, true, { s = "gehoert" }
	Gui.menu(true, "pass")
	Gui.profilNeu(q)
	local kisteDa = false
	for _, o in pg:FindFirstChild("PassSchiene", true):GetChildren() do
		if string.find(o.Name, "Lohn_p", 1, true) and string.find(texte(o), "Kiste", 1, true) then kisteDa = true end
	end
	pruefe("Gesperrt mit Pass: Auf der Leiste stehen in der Pass+-Reihe Coins statt Kisten", not kisteDa and string.find(texte(karte()), "Coins statt Kisten", 1, true) ~= nil)
	Spielstand.senden(ich)
	Gui.menu(false)
	fehlerZeigen("Seite und Fenster")
end

-- ---------- 10) Besitzer-Menü ----------
do
	(M.game :: any)._p.CreatorId, (M.game :: any)._p.CreatorType = 5050, M.Enum.CreatorType.User
	local s = kommt("Chef", 5050)
	schickt(s, "besitzer", "alles")
	M.lauf(0.5)
	pruefe("Besitzer-Menü „alles freischalten“: Pass+ ist auf wie bisher", profile[s].pass.own == true and Spielstand.von(s).bp.own == true)
	geht(s)
	;(M.game :: any)._p.CreatorId = 0
	fehlerZeigen("Besitzer")
end

print(if ok then "Alle " .. n .. " Kauf-Prüfungen bestanden" else "FEHLER in den Kauf-Prüfungen")
if not ok then error("Kauf-Prüfungen fehlgeschlagen") end
