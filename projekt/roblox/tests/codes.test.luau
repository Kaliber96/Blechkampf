-- ===== Codes, Freunde, Neuheiten, Laden-Übersicht (wird von tests/codes.sh über tests/spielstand.sh gestartet) =====
local F, R, D = geladen["shared/Fortschritt"], geladen["shared/Regeln"], geladen["shared/Daten"]
local Zier: any, MD: any, Codes, Neu = geladen["shared/Zier"], geladen["shared/ModellDaten"], geladen["shared/Codes"], geladen["shared/Neuheiten"]
local Lager, Freunde, Kampf = geladen["server/Codelager"], geladen["server/Freunde"], geladen["server/Kampf"]
local Gui = geladen["client/Gui"]
local Sp = game:GetService("Players")
local Aktion = geladen["shared/Netz"].holen("Aktion")
local spiel: any = M.game
local DS = "Blechduell_Codes_v1"
local function teil(nr: number): boolean return TEILE == "" or string.find(" " .. TEILE .. " ", " " .. nr .. " ", 1, true) ~= nil end
local function gehoert(nr: number)
	spiel._p.CreatorId, spiel._p.CreatorType = nr, M.Enum.CreatorType.User
end
gehoert(0)
-- Alles, was der Server verschickt, an wen auch immer
local profile: { [any]: any }, meldungen: { [any]: { string } } = {}, {}
local post: { { an: any, was: { any } } } = {}
do
	local echt, alle = M.meta.METH.FireClient, M.meta.METH.FireAllClients
	M.meta.METH.FireClient = function(r: any, an: any, a: any, ...)
		local name = r._p.Name
		if name == "Profil" then profile[an] = a end
		if name == "Meldung" then
			meldungen[an] = meldungen[an] or {}
			table.insert(meldungen[an], a)
		end
		table.insert(post, { an = an, was = { a, ... } })
		return echt(r, an, a, ...)
	end
	M.meta.METH.FireAllClients = function(r: any, ...)
		table.insert(post, { an = "alle", was = { ... } })
		return alle(r, ...)
	end
end
local function steckt(v: any, wort: string): boolean
	if type(v) == "string" then return string.find(string.upper(v), wort, 1, true) ~= nil end
	if type(v) ~= "table" or (getmetatable(v) :: any) ~= nil then return false end
	for k, w in v do
		if steckt(k, wort) or steckt(w, wort) then return true end
	end
	return false
end
local function letzte(s: any): string
	local l = meldungen[s] or {}
	return l[#l] or ""
end
local function gesagt(s: any, t: string): number
	local z = 0
	for _, x in meldungen[s] or {} do
		if string.find(x, t, 1, true) then z += 1 end
	end
	return z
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
local function schickt(s: any, ...)
	Aktion.OnServerEvent:Fire(s, ...)
	M.lauf(0.1)
end
local function liste(): any return M.lagerNach[DS].liste or {} end
local function zaehler(wort: string): any return M.lagerNach[DS]["z" .. liste()[wort].id] end
-- Der Hauptspeicher (Spielstände) allein fällt aus: wie ein Server, der vor dem Speichern abstürzt
local standWeg = false
do
	local echt = M.meta.METH.UpdateAsync
	M.meta.METH.UpdateAsync = function(d: any, key: any, f: any)
		if standWeg and rawget(d, "_lager") == nil then error("503 Dienst nicht erreichbar") end
		return echt(d, key, f)
	end
end
-- Codes dieser Prüfungen (erfunden, gibt es im Spiel nicht)
local chef = kommt("Chef", 7000)
gehoert(7000)
local function neuerCode(wort: any, lohn: any, frist: any, max: any): string
	schickt(chef, "besitzer", "codeNeu", { w = wort, lohn = lohn, frist = frist, max = max })
	M.lauf(0.3)
	return letzte(chef)
end

-- ---------- 0) Ein echtes Match bis zum Ende, mit Freunden (zuerst: Die Portale der ersten Pause sind bekannt) ----------
if teil(6) then
	M.freunde["7055/7056"] = true
	local a, b, c = kommt("Rosa", 7055), kommt("Sam", 7056), kommt("Toni", 7057)
	local modus, fertig, letzterModus = nil, false, ""
	for _ = 1, 900 do -- die erste Pause (PauseStart in tests/spiel.test.luau) und ein ganzes Match; sobald der Dank da ist, geht es weiter
		local st = Gui.stand
		if st and st.phase == "pause" and not modus then
			for i, w in st.wahl do
				if w.modus == "dm" or w.modus == "tdm" or w.modus == "bz" then
					for _, s in { ich, a, b, c } do schickt(s, "stimme", i) end
					modus = w.modus
					break
				end
			end
		end
		M.lauf(1)
		for _, s in { a, b, c } do
			local k = Kampf.von(s)
			if k then
				Kampf.aktiv(s)
				k.d = math.max(k.d or 0, 500)
				letzterModus = Kampf.modus
			end
		end
		if Spielstand.von(a).fr then
			fertig = true
			break
		end
	end
	M.lauf(0.5)
	local fa, fb, fc = Spielstand.von(a).fr, Spielstand.von(b).fr, Spielstand.von(c).fr
	pruefe("Echtes Match bis zum Ende: Beide Freunde bekommen den Dank, der Fremde nicht", fertig and fa.n == 1 and fb ~= nil and fb.n == 1 and fc == nil, tostring(modus) .. " " .. letzterModus)
	geht(a)
	geht(b)
	geht(c)
	fehlerZeigen("Match mit Freunden")
end

-- ---------- 1) Anlegen: nur der Besitzer, nur was es zur Auswahl gibt ----------
if teil(1) then
	local s = kommt("Fremder", 7001)
	for _, b in { { "codes" }, { "codeNeu", { w = "FREMD1", lohn = "c500", frist = 7, max = 1000 } }, { "codeAus", "FREMD1" }, { "laden" } } do schickt(s, "besitzer", b[1], b[2]) end
	M.lauf(0.5)
	Spielstand.senden(s)
	pruefe("Fremde: legen keinen Code an und bekommen weder Codes noch die Übersicht „Laden“ zu sehen", next(liste()) == nil and profile[s].codes == nil and profile[s].ladenListe == nil and M.kauf.preisFragen == 0)
	schickt(chef, "besitzer", "codes")
	M.lauf(0.5)
	pruefe("Besitzer: bekommt die (leere) Liste", profile[chef].codes ~= nil and profile[chef].codes.zustand == "" and #profile[chef].codes.codes == 0, profile[chef].codes and profile[chef].codes.zustand)
	local nein = {}
	for _, x in { { "AB", "c500", 7, 1000 }, { "ÄÖÜX", "c500", 7, 1000 }, { string.rep("A", 21), "c500", 7, 1000 }, { 5, "c500", 7, 1000 }, { {}, "c500", 7, 1000 }, { R.dailyCode(M.os.time()), "c500", 7, 1000 }, { R.dailyCode(M.os.time() + 40 * 86400), "c500", 7, 1000 },
		{ "GUTESWORT", "c999999", 7, 1000 }, { "GUTESWORT", nil, 7, 1000 }, { "GUTESWORT", "c500", 8, 1000 }, { "GUTESWORT", "c500", 0 / 0, 1000 }, { "GUTESWORT", "c500", 7, 1e9 }, { "GUTESWORT", "c500", 7, "viel" } } do
		neuerCode(x[1], x[2], x[3], x[4])
		if next(liste()) ~= nil then table.insert(nein, tostring(x[1])) end
	end
	schickt(chef, "besitzer", "codeNeu", "quatsch")
	schickt(chef, "besitzer", "codeNeu")
	schickt(chef, "besitzer", "codeAus", {})
	pruefe("Anlegen: zu kurz, zu lang, Umlaute, Tageswörter und Werte außerhalb der Auswahl gehen nicht", #nein == 0 and next(liste()) == nil, table.concat(nein, ", "))
	local satz = neuerCode(" probe-eins ", "c1000", 7, 1000)
	local e = liste().PROBEEINS
	pruefe("Anlegen: Wort gesäubert, Ende um 24 Uhr Weltzeit, Zähler auf 0", e ~= nil and e.lohn == "c1000" and e.bis == (R.tagNr(M.os.time()) + 8) * 86400 and zaehler("PROBEEINS").n == 0 and zaehler("PROBEEINS").max == 1000, satz)
	pruefe("Anlegen: Die Antwort nennt das Datum, die Liste im Menü zeigt den Code", string.find(satz, "21.12.2026", 1, true) ~= nil and #profile[chef].codes.codes == 1 and profile[chef].codes.codes[1].w == "PROBEEINS" and profile[chef].codes.codes[1].gilt == true, satz)
	satz = neuerCode("PROBEEINS", "c500", 7, 1000)
	pruefe("Anlegen: Ein laufender Code wird nicht überschrieben", liste().PROBEEINS.lohn == "c1000" and string.find(satz, "gibt es schon", 1, true) ~= nil, satz)
	-- zwanzig sind genug
	for i = 1, 19 do neuerCode("REIHE" .. i, "c500", 1, 100) end
	satz = neuerCode("ZUVIEL", "c500", 1, 100)
	local waisen = 0
	for k in M.lagerNach[DS] do
		if k ~= "liste" then waisen += 1 end
	end
	pruefe("Anlegen: höchstens 20 laufende Codes, vom abgelehnten bleibt kein Zähler liegen", liste().ZUVIEL == nil and liste().REIHE19 ~= nil and waisen == 20, satz .. " " .. waisen)
	schickt(chef, "besitzer", "codeAus", "REIHE1")
	M.lauf(0.3)
	satz = neuerCode("NEUPLATZ", "c500", 1, 100)
	pruefe("Anlegen: Ist einer beendet, macht er dem nächsten Platz", liste().NEUPLATZ ~= nil and liste().REIHE1 == nil, satz)
	for i = 2, 19 do
		schickt(chef, "besitzer", "codeAus", "REIHE" .. i)
		M.lauf(0.2)
	end
	-- Dasselbe Wort noch einmal: zählt als neuer Code, und das Menü sagt es
	local ohne = satz
	schickt(chef, "besitzer", "codeAus", "NEUPLATZ")
	M.lauf(0.3)
	satz = neuerCode("NEUPLATZ", "c500", 1, 100)
	pruefe("Anlegen: Ein beendetes Wort noch einmal – das Menü warnt, dass alle es wieder einlösen können; bei einem neuen Wort steht das nicht da", string.find(satz, "Das Wort gab es schon", 1, true) ~= nil and string.find(ohne, "Das Wort gab es schon", 1, true) == nil, satz)
	-- Speicher gestört
	M.nachFehler = DS
	satz = neuerCode("KAPUTT", "c500", 7, 1000)
	M.nachFehler = nil
	pruefe("Anlegen: Fällt der Speicher aus, sagt das Menü es", liste().KAPUTT == nil and string.find(satz, "nicht geklappt", 1, true) ~= nil, satz)
	M.antwortWeg = "liste"
	satz = neuerCode("UNKLAR", "c500", 7, 1000)
	pruefe("Anlegen: Geht nur die Antwort verloren, behauptet das Menü nichts Falsches, und der Code hat seinen Zähler", liste().UNKLAR ~= nil and zaehler("UNKLAR") ~= nil and string.find(satz, "Schau in der Liste nach", 1, true) ~= nil, satz)
	geht(s)
	fehlerZeigen("Codes anlegen")
end

-- ---------- 2) Einlösen ----------
if teil(2) then
	neuerCode("PROBEZWEI", "c1000", 7, 1000)
	neuerCode("FARBE", "blau", 7, 1000)
	local s, zwei = kommt("Anna", 7010), kommt("Ben", 7011)
	local p = Spielstand.von(s)
	schickt(s, "code", R.dailyCode(M.os.time()))
	pruefe("Neuling mit Level 1: Den Daily-Code gibt es noch nicht, die verteilten Codes (gleich) schon", Spielstand.level(s) == 1 and string.find(letzte(s), "Den Daily-Code gibt es ab Level", 1, true) ~= nil, letzte(s))
	local c = p.coins
	post = {}
	schickt(s, "code", " probe zwei ")
	M.lauf(0.5)
	pruefe("Einlösen: 1.000 Coins, Vermerk im Spielstand, ein Platz verbraucht", p.coins == c + 1000 and p.cd ~= nil and p.cd[liste().PROBEZWEI.id] == liste().PROBEZWEI.bis and zaehler("PROBEZWEI").n == 1, letzte(s))
	pruefe("Einlösen: Beides steht sofort zusammen im Speicher", M.lager.u7010.coins == c + 1000 and M.lager.u7010.cd[liste().PROBEZWEI.id] ~= nil)
	schickt(s, "code", "PROBEZWEI")
	M.lauf(0.5)
	pruefe("Einlösen: Beim zweiten Mal gibt es nichts und eine freundliche Antwort", p.coins == c + 1000 and zaehler("PROBEZWEI").n == 1 and letzte(s) == "Diesen Code hast du schon eingelöst.", letzte(s))
	geht(s, 1)
	s = kommt("Anna", 7010)
	p = Spielstand.von(s)
	schickt(s, "code", "PROBEZWEI")
	M.lauf(0.5)
	pruefe("Einlösen: Auch nach Verlassen und Wiederkommen nur einmal", p.coins == c + 1000 and zaehler("PROBEZWEI").n == 1, letzte(s))
	-- Doppeltipp
	local pz, cz = Spielstand.von(zwei), Spielstand.von(zwei).coins
	M.lagerWarten = { ["z" .. liste().PROBEZWEI.id] = 0.5 }
	for _ = 1, 4 do Aktion.OnServerEvent:Fire(zwei, "code", "PROBEZWEI") end
	M.lauf(2)
	M.lagerWarten = nil
	pruefe("Einlösen: Viermal schnell getippt gibt genau einmal", pz.coins == cz + 1000 and zaehler("PROBEZWEI").n == 2, pz.coins - cz)
	-- Teil, und wer es schon hat
	schickt(s, "code", "farbe")
	M.lauf(0.5)
	local satz = letzte(s)
	pruefe("Einlösen: Schussfarbe gehört ihm, wird aber nicht ungefragt angelegt", Zier.hat(p, "s", 2) and Zier.traegt(p, "s") ~= 2, satz)
	pz[Zier.SORTEN.s.besitz]["2"] = true
	cz = pz.coins
	schickt(zwei, "code", "farbe")
	M.lauf(0.5)
	pruefe("Einlösen: Wer das Teil schon hat, bekommt dessen Coins-Preis", pz.coins == cz + Zier.stueck("s", 2).p, letzte(zwei))
	-- niemand sonst erfährt etwas
	local verraten = 0
	for _, x in post do
		if x.an ~= chef and (steckt(x.was, "PROBEZWEI") or steckt(x.was, "PROBE ZWEI")) then verraten += 1 end
	end
	pruefe("Einlösen: Das Wort steht in keiner Nachricht an irgendeinen Spieler und nicht im Protokoll", verraten == 0 and not steckt(M.warnungen or {}, "PROBEZWEI"), verraten)
	-- Daily-Code bleibt, wie er war
	p.lvl = 60
	local vorTag = p.coins
	local tag = R.dailyCode(M.os.time())
	schickt(s, "code", tag)
	M.lauf(0.3)
	pruefe("Daily-Code: dasselbe Feld, unabhängig von den verteilten Codes", type(tag) == "string" and (p.coins == vorTag + R.DAILY_COINS or string.find(letzte(s), "Level", 1, true) ~= nil), letzte(s))
	for _, x in { {}, 5, true, 0 / 0, string.rep("X", 5000), "", "   ", "\0\0\0\0\0" } do schickt(s, "code", x) end
	M.lauf(0.5)
	geht(s)
	geht(zwei)
	fehlerZeigen("Codes einlösen")
end

-- ---------- 3) Vorbei, beendet, aufgebraucht ----------
if teil(3) then
	neuerCode("KURZEZEIT", "c500", 1, 100)
	neuerCode("GESTOPPT", "c500", 7, 100)
	neuerCode("KNAPP", "c500", 7, 100)
	local a, b = kommt("Cem", 7020), kommt("Dora", 7021)
	local pa, pb = Spielstand.von(a), Spielstand.von(b)
	local ca, cb = pa.coins, pb.coins
	-- ein anderer Server beendet ihn, dieser kennt noch die alte Liste
	local andere = MOD["server/Codelager"]()
	andere.schau(function() end)
	M.lauf(0.5)
	local antwort = ""
	andere.befehl("codeAus", "GESTOPPT", function(t: string) antwort = t end)
	M.lauf(0.5)
	schickt(a, "code", "GESTOPPT")
	M.lauf(0.5)
	pruefe("Beendet auf einem anderen Server: gilt hier sofort nicht mehr", pa.coins == ca and letzte(a) == "Dieser Code gilt nicht mehr." and next(zaehler("GESTOPPT").o) == nil, antwort .. " / " .. letzte(a))
	-- nur noch ein Platz, zwei Server zugleich
	zaehler("KNAPP").n = 99
	local pf = { coins = 0, huete = {}, boxes = {} }
	local fremd = { UserId = 7022, Parent = true, Name = "Fern" }
	local fernSatz = ""
	andere.sagen = function(_: any, t: string) fernSatz = t end
	andere.von, andere.gespeichert, andere.speichern, andere.senden = function() return pf end, function() return true end, function() return true end, function() end
	andere.geben = function(p: any, r: any) p.coins += r.v end
	andere.einloesen(fremd, pf, "KNAPP")
	Aktion.OnServerEvent:Fire(a, "code", "KNAPP")
	M.lauf(1)
	pruefe("Letzter Platz, zwei Server zugleich: genau einer bekommt ihn", (pa.coins - ca) + pf.coins == 500 and zaehler("KNAPP").n == 100, (pa.coins - ca) .. " + " .. pf.coins)
	schickt(b, "code", "KNAPP")
	M.lauf(0.5)
	pruefe("Aufgebraucht: freundlich gesagt, nichts gutgeschrieben", pb.coins == cb and letzte(b) == "Dieser Code ist schon aufgebraucht.", letzte(b))
	-- der letzte Tag gilt ganz, danach nicht mehr
	M.zeitPlus = (M.zeitPlus or 0) + liste().KURZEZEIT.bis - M.os.time() - 30
	schickt(b, "code", "KURZEZEIT")
	M.lauf(0.5)
	local vorher = pb.coins
	M.zeitPlus += 60
	schickt(a, "code", "KURZEZEIT")
	M.lauf(0.5)
	pruefe("Ende-Datum: eine halbe Minute vorher gilt er noch, danach nicht", vorher == cb + 500 and letzte(a) == "Dieser Code gilt nicht mehr.", vorher - cb .. " / " .. letzte(a))
	-- alte Vermerke
	pb.cd.alt = M.os.time() - 3 * 86400
	geht(b, 1)
	b = kommt("Dora", 7021)
	pb = Spielstand.von(b)
	pruefe("Spielstand: Vermerke zu längst vergangenen Codes verschwinden, frische bleiben", pb.cd ~= nil and pb.cd.alt == nil and pb.cd[liste().KURZEZEIT.id] ~= nil)
	-- der Besitzer schaut: UserIds vergangener Codes werden gelöscht
	local vorIds = next(zaehler("KURZEZEIT").o) ~= nil
	M.lauf(16)
	schickt(chef, "besitzer", "codes")
	M.lauf(1)
	pruefe("Datenschutz: Bei vergangenen Codes löscht das Menü die gemerkten UserIds", vorIds and next(zaehler("KURZEZEIT").o) == nil and zaehler("KURZEZEIT").n == 1)
	geht(a)
	geht(b)
	fehlerZeigen("Codes vorbei")
end

-- ---------- 4) Absturz, Verlassen, Speicherfehler, zwei Server ----------
if teil(4) then
	neuerCode("HALTFEST", "c2000", 7, 1000)
	local s = kommt("Ela", 7030)
	local p = Spielstand.von(s)
	local c = p.coins
	local function n(): number return zaehler("HALTFEST").n end
	M.nachFehler = DS
	for _ = 1, 7 do
		schickt(s, "code", "HALTFEST")
		M.lauf(0.2)
	end
	M.nachFehler = nil
	pruefe("Codespeicher weg: nichts gutgeschrieben, ehrliche Meldung, und es zählt nicht als falsch geraten", p.coins == c and letzte(s) == "Codes gehen gerade nicht. Versuch es gleich noch einmal.", letzte(s))
	M.antwortWeg = "z" .. liste().HALTFEST.id
	schickt(s, "code", "HALTFEST")
	M.lauf(0.5)
	local zwischen = p.coins
	schickt(s, "code", "HALTFEST")
	M.lauf(0.5)
	pruefe("Antwort verloren, Platz aber vergeben: Beim nächsten Versuch kommt die Belohnung, ohne zweiten Platz", zwischen == c and p.coins == c + 2000 and n() == 1, zwischen - c .. " / " .. p.coins - c .. " / " .. n())
	geht(s)
	-- Absturz nach dem Platz, vor dem Speichern
	s = kommt("Finn", 7031)
	p = Spielstand.von(s)
	c = M.lager.u7031 and M.lager.u7031.coins or 500
	standWeg = true
	schickt(s, "code", "HALTFEST")
	M.lauf(3)
	geht(s, 40)
	standWeg = false
	local da = M.lager.u7031
	pruefe("Absturz vor dem Speichern: Im Speicher fehlt beides, Coins und Vermerk; der Platz ist vergeben", (da == nil or ((da.coins == nil or da.coins == c) and da.cd == nil)) and n() == 2, tostring(da and da.coins) .. " " .. c .. " " .. tostring(da and da.cd) .. " " .. n())
	if da then da.sitz = nil end
	s = kommt("Finn", 7031, 3)
	p = Spielstand.von(s)
	local vor = p.coins
	schickt(s, "code", "HALTFEST")
	M.lauf(1)
	pruefe("… nach dem Neustart klappt es genau einmal und kostet keinen zweiten Platz", p.coins == vor + 2000 and n() == 2 and M.lager.u7031.cd[liste().HALTFEST.id] ~= nil, p.coins - vor .. " / " .. n())
	geht(s)
	-- gegangen, während der Platz vergeben wird
	s = kommt("Gina", 7032)
	c = Spielstand.von(s).coins
	M.lagerWarten = { ["z" .. liste().HALTFEST.id] = 2 }
	schickt(s, "code", "HALTFEST")
	M.lauf(0.3)
	geht(s, 4)
	M.lagerWarten = nil
	local gelagert = M.lager.u7032.coins
	s = kommt("Gina", 7032)
	schickt(s, "code", "HALTFEST")
	M.lauf(1)
	pruefe("Mitten drin gegangen: nichts verloren, nach dem Wiederkommen genau einmal", gelagert == c and Spielstand.von(s).coins == c + 2000 and n() == 3, gelagert - c .. " / " .. Spielstand.von(s).coins - c .. " / " .. n())
	geht(s)
	-- ein anderer Server hat seinen Stand übernommen
	s = kommt("Hugo", 7033)
	c = Spielstand.von(s).coins
	M.lauf(1)
	Spielstand.speichern(s)
	M.lager.u7033.sitz = { id = "anderer-server", t = M.os.time() }
	M.lager.u7033.sn += 1
	schickt(s, "code", "HALTFEST")
	M.lauf(2)
	pruefe("Zwei Server: Der alte schreibt nichts in den Stand, den ein anderer führt", M.lager.u7033.coins == c and M.lager.u7033.cd == nil)
	geht(s, 1)
	M.lager.u7033.sitz = nil
	s = kommt("Hugo", 7033)
	schickt(s, "code", "HALTFEST")
	M.lauf(1)
	pruefe("… der mit dem gültigen Stand schreibt genau einmal gut", M.lager.u7033.coins == c + 2000 and n() == 4, M.lager.u7033.coins - c .. " / " .. n())
	geht(s)
	-- der andere Server übernimmt den Stand, während der Platz noch vergeben wird
	s = kommt("Ivo", 7035)
	c = Spielstand.von(s).coins
	Spielstand.speichern(s)
	M.lagerWarten = { ["z" .. liste().HALTFEST.id] = 2 }
	schickt(s, "code", "HALTFEST")
	M.lager.u7035.sitz = { id = "anderer-server", t = M.os.time() }
	M.lager.u7035.sn += 1
	Spielstand.speichern(s) -- dabei merkt der alte Server es
	M.lauf(3)
	M.lagerWarten = nil
	pruefe("Stand während des Einlösens verloren: Niemand behauptet „Code eingelöst“, und es ist nichts gutgeschrieben", gesagt(s, "Code eingelöst") == 0 and M.lager.u7035.coins == c and M.lager.u7035.cd == nil and n() == 5, letzte(s) .. " / " .. n())
	geht(s, 1)
	M.lager.u7035.sitz = nil
	s = kommt("Ivo", 7035)
	schickt(s, "code", "HALTFEST")
	M.lauf(1)
	pruefe("… danach klappt es genau einmal, ohne zweiten Platz", M.lager.u7035.coins == c + 2000 and n() == 5, M.lager.u7035.coins - c .. " / " .. n())
	geht(s)
	-- viele Einlösungen: der Zähler wächst nicht endlos
	local z = zaehler("HALTFEST")
	for i = 1, 300 do z.o[tostring(900000 + i)] = M.os.time() - i end
	for i = 1, 3 do z.o[tostring(800000 + i)] = M.os.time() - 3 * 86400 end
	s = kommt("Ida", 7034)
	schickt(s, "code", "HALTFEST")
	M.lauf(1)
	local alte = z.o ~= nil and zaehler("HALTFEST").o["800001"]
	pruefe("Zähler: UserIds älter als zwei Tage fallen heraus, die eigene bleibt", not alte and zaehler("HALTFEST").o["7034"] ~= nil)
	geht(s)
	M.warnungen = {}
	fehlerZeigen("Codes Absturz")
end

-- ---------- 5) Raten wird gebremst ----------
if teil(5) then
	neuerCode("RICHTIG", "c500", 7, 1000)
	local s = kommt("Jan", 7040)
	local p = Spielstand.von(s)
	local c = p.coins
	local vorFragen = M.anfragen[DS .. "/lesen"] or 0
	for i = 1, 5 do
		schickt(s, "code", "RATEN" .. i)
		M.lauf(0.2)
	end
	local fragen = (M.anfragen[DS .. "/lesen"] or 0) - vorFragen
	schickt(s, "code", "RICHTIG")
	M.lauf(0.3)
	local gebremst = p.coins == c and string.find(letzte(s), "Zu viele falsche Codes", 1, true) ~= nil
	pruefe("Bremse: Nach fünf falschen geht auch der richtige erst einmal nicht; fünf Versuche laden die Liste höchstens einmal", gebremst and fragen <= 1, letzte(s) .. " / " .. fragen)
	geht(s)
	s = kommt("Jan", 7040)
	p = Spielstand.von(s)
	schickt(s, "code", "RICHTIG")
	M.lauf(0.3)
	pruefe("Bremse: Gehen und wiederkommen hilft nicht", p.coins == c and string.find(letzte(s), "Zu viele falsche Codes", 1, true) ~= nil, letzte(s))
	M.lauf(62)
	schickt(s, "code", "RICHTIG")
	M.lauf(0.5)
	pruefe("Bremse: Nach einer Minute geht es weiter", Spielstand.von(s).coins >= c + 500 and p.cd ~= nil, letzte(s))
	geht(s)
	fehlerZeigen("Bremse")
end

-- ---------- 6) Matches mit Freunden ----------
if teil(6) then
	local a, b, c = kommt("Kim", 7050), kommt("Lea", 7051), kommt("Mo", 7052)
	M.freunde["7050/7051"] = true
	M.lauf(1)
	-- beim Beitritt schon gefragt: „nicht befreundet“ gilt zehn Minuten, „befreundet“ bleibt
	M.lauf(1)
	Freunde.NEU_FRAGEN = 0
	Freunde.nachsehen()
	M.lauf(3)
	Freunde.NEU_FRAGEN = 600
	pruefe("Freunde: zählt nur echte Freunde, in beiden Richtungen", Freunde.zahl(a, { a, b, c }) == 1 and Freunde.zahl(b, { a, b, c }) == 1 and Freunde.zahl(c, { a, b, c }) == 0)
	Spielstand.senden(c)
	Spielstand.senden(a)
	pruefe("Freunde: Im Profil steht nur eine Zahl, nie wer", profile[a].freunde.da == 1 and profile[c].freunde.da == 0 and not steckt(profile[a].freunde, "LEA") and not steckt(profile[a].freunde, "7051"))
	local function match(s: any, freunde: number?, mehr: any?): any
		local e = { t = 200, k = 5, d = 900, sieg = false, ende = true, modus = "dm", freunde = freunde }
		for k, v in mehr or {} do e[k] = v end
		return Spielstand.abrechnen(s, e)
	end
	local p = Spielstand.von(a)
	local function kopie(v: any): any
		if type(v) ~= "table" then return v end
		local n = {}
		for k, w in v do n[k] = kopie(w) end
		return n
	end
	-- Dasselbe Match zweimal vom selben Stand aus, einmal ohne und einmal mit Freunden: Der Unterschied ist genau der Dank
	local function unterschied(freunde: number): (number, number, any)
		local saat, vorher = math.random(1, 1e6), kopie(p)
		local function tok(f: number): (number, number, any)
			math.randomseed(saat)
			local erg = match(a, f)
			return p.bp.tok, p.coins + p.gems * 1000 + p.xp * 7, erg
		end
		local t0, w0 = tok(0)
		table.clear(p)
		for k, v in vorher do p[k] = v end
		local t1, w1, erg = tok(freunde)
		return t1 - t0, w1 - w0, erg
	end
	local mit, zeilen, sonst = {}, 0, 0
	for i = 1, 5 do
		local d, w, erg = unterschied(1)
		mit[i] = d
		sonst += math.abs(w)
		for _, x in erg.extras or {} do
			if string.find(tostring(x), "Mit Freunden gespielt", 1, true) then zeilen += 1 end
		end
	end
	pruefe("Freunde: keine Coins, keine Juwelen, keine XP dafür", sonst == 0, sonst)
	pruefe("Freunde: dreimal am Tag 60 Pass-Punkte, danach nichts mehr", mit[1] == 60 and mit[2] == 60 and mit[3] == 60 and mit[4] == 0 and mit[5] == 0 and zeilen == 3, table.concat(mit, " ") .. " / " .. zeilen)
	M.zeitPlus = (M.zeitPlus or 0) + 86400
	local d1 = unterschied(3)
	pruefe("Freunde: morgen wieder, und mehr Freunde bringen nicht mehr", p.fr.n == 1 and d1 == 60, d1)
	local vorN = p.fr.n
	match(a, 1, { t = 5, k = 0, d = 0 })
	pruefe("Freunde: Ein Match, das nicht zählt, bringt nichts und verbraucht nichts", p.fr.n == vorN)
	for _, x in { { d = "x", n = 1 }, 5, { d = 1 }, { d = 1, n = -3 }, { d = 1, n = 0 / 0 } } do
		p.fr = x
		Freunde.flicken(p)
		if p.fr ~= nil then vorN = -1 end
	end
	pruefe("Freunde: Kaputte Werte im Spielstand werden weggeräumt", vorN ~= -1)
	M.freundeFehler = true
	local d = kommt("Nele", 7053, 2)
	M.freundeFehler = false
	M.freunde["7050/7053"] = true
	pruefe("Freunde: Antwortet Roblox nicht, gibt es nichts, und der Beitritt klappt trotzdem", Spielstand.von(d) ~= nil and Freunde.zahl(d, { a, b, c, d }) == 0)
	Freunde.nachsehen()
	M.lauf(2)
	pruefe("… beim nächsten Nachsehen ist es bekannt", Freunde.zahl(d, { a, d }) == 1)
	geht(d)
	pruefe("Freunde: Wer geht, wird vergessen", Freunde.zahl(d, { a }) == 0)
	geht(a)
	geht(b)
	geht(c)
	fehlerZeigen("Freunde")
end

-- ---------- 7) Neue Teile mit Datum ----------
if teil(7) then
	local s, spaet = kommt("Olga", 7060), nil
	local p = Spielstand.von(s)
	p.coins = 1e6
	local nS, nA, nH = #Zier.SCHUESSE, #Zier.AUREN, #MD.HUETE
	schickt(s, "zier", "s", 22)
	schickt(s, "zier", "a", 37)
	schickt(s, "hut", 28)
	pruefe("Vor dem Datum: nicht zu kaufen, in keiner Liste, der Server sagt nichts darüber", p.coins == 1e6 and p.hut ~= 28 and not Zier.hat(p, "s", 22) and not Zier.hat(p, "a", 37) and nS == 21 and nA == 36 and nH == 27 and #(meldungen[s] or {}) == 0, nS .. " " .. nA .. " " .. nH .. " " .. letzte(s))
	local topf = 0
	for _, x in F.ZIER_TEILE do
		if (x.t == "f" and x.i > 21) or (x.t == "a" and x.i > 36) then topf += 1 end
	end
	pruefe("Vor dem Datum: in keiner Kiste", topf == 0)
	schickt(chef, "besitzer", "alles")
	local pc = Spielstand.von(chef)
	schickt(chef, "hut", 28)
	schickt(chef, "zier", "s", 22)
	pruefe("Besitzer: kann sie mit „Alles freischalten“ schon vorher tragen", pc.hut == 28 and Zier.traegt(pc, "s") == 22 and pc.huete["28"] == true and Zier.hat(pc, "a", 37) and Zier.hat(pc, "s", 23))
	schickt(chef, "besitzer", "zurueck")
	-- eine Sekunde vor und nach Mitternacht Weltzeit
	local erst = Neu.LISTE[1]
	local function stelleAuf(zeit: number) M.zeitPlus = (M.zeitPlus or 0) + zeit - M.os.time() end
	stelleAuf(Neu.zeit(erst) - 5)
	schickt(s, "zier", "s", 22)
	local vorher = Zier.hat(p, "s", 22)
	stelleAuf(Neu.zeit(erst) + 1)
	schickt(s, "zier", "s", 22)
	pruefe("Am Datum, 0 Uhr Weltzeit: zu kaufen, zum richtigen Preis", not vorher and Zier.hat(p, "s", 22) and p.coins == 1e6 - 5200 and #Zier.SCHUESSE == 22 and #Zier.AUREN == 36 and #MD.HUETE == 27, tostring(os.date("!%d.%m.%Y", Neu.zeit(erst))) .. " " .. tostring(vorher) .. " " .. p.coins .. " " .. letzte(s))
	Spielstand.senden(s)
	pruefe("„NEU“: zwei Wochen lang, dann nicht mehr; der Preis und das Teil bleiben", Neu.neu("s", 22, M.os.time()) and not Neu.neu("s", 22, Neu.zeit(erst) + 14 * 86400) and not Neu.neu("s", 3, M.os.time()) and not Neu.neu("h", 28, M.os.time()) and profile[s].jetzt == M.os.time())
	pruefe("Alle zwei Wochen eines", (function(): boolean
		local l = Neu.nachDatum()
		for i = 2, #l do
			if Neu.zeit(l[i]) - Neu.zeit(l[i - 1]) ~= 14 * 86400 then return false end
		end
		return #l == 4
	end)())
	-- Sammler-Stufe, die durch das neue Teil verloren ginge
	local paul = kommt("Paul", 7061)
	local q = Spielstand.von(paul)
	local hat, alle = F.sammlungVon(q)
	-- die Stufe suchen, die mit vier Teilen mehr ein Teil mehr verlangt, und ihm genau so viele Teile geben, wie sie heute braucht
	local bis = 0
	for i = 0, #F.SAMMLER - 1 do
		local x, y = F.sammlerStufe(0, alle, i), F.sammlerStufe(0, alle + 3, i)
		if y.ab > x.ab then bis = x.ab end
	end
	for i = 1, #D.SKINS - 1 do
		if (F.sammlungVon(q)) >= bis then break end
		if not D.SKINS[i + 1].ps then q.skins[tostring(i)] = true end -- der Skin aus dem Pass+ zählt erst, wenn man ihn hat
	end
	for i = 1, 27 do
		if (F.sammlungVon(q)) >= bis then break end
		q.huete[tostring(i)] = true
	end
	for _, z in { "a", "s" } do
		for i = 1, #Zier.SORTEN[z].liste do
			if (F.sammlungVon(q)) >= bis then break end
			q[Zier.SORTEN[z].besitz][tostring(i)] = true
		end
	end
	hat, alle = F.sammlungVon(q)
	q.sm = 0
	q.nz = Neu.zahl()
	local zuvor = 0
	while true do
		local st = F.sammlerStufe(hat, alle, zuvor)
		if not st or not st.da then break end
		zuvor = st.nr
	end
	local function summe(): number
		local z = 0
		for _, v in q.boxes do z += v end
		return z
	end
	local vorKisten = summe()
	stelleAuf(Neu.zeit(Neu.LISTE[4]) + 1)
	Neu.einraeumen(M.os.time())
	local hat2, alle2 = F.sammlungVon(q)
	local danach = 0
	while true do
		local st = F.sammlerStufe(hat2, alle2, danach)
		if not st or not st.da then break end
		danach = st.nr
	end
	Spielstand.senden(paul) -- so kommt es im Spiel an die Reihe
	local bekam = summe() - vorKisten
	local rest = 0
	local sm = q.sm
	while true do
		local st = F.sammlerStufe(hat2, alle2, sm)
		if not st or not st.da then break end
		sm = st.nr
		rest += 1
	end
	Spielstand.senden(paul)
	pruefe("Sammler-Stufen: Eine schon erreichte geht durch neue Teile nicht verloren und wird nicht doppelt bezahlt", hat == bis and bekam + rest == zuvor and summe() - vorKisten == bekam and danach < zuvor, "vorher " .. zuvor .. ", nach neuer Zählung " .. danach .. ", ausgezahlt " .. bekam .. ", noch abholbar " .. rest .. ", Teile " .. hat .. "/" .. bis)
	pruefe("Alle vier da: 23 Schussfarben, 37 Auren, 28 Hüte, die alten Nummern unverändert", #Zier.SCHUESSE == 23 and #Zier.AUREN == 37 and #MD.HUETE == 28 and Zier.SCHUESSE[23].n == "Lichtperlen" and Zier.AUREN[37].n == "Himmelslaternen" and MD.HUETE[28].n == "Satellitenschüssel" and MD.HUT_PREIS[28] == 1600 and MD.HUT_SELTEN[28] == "r")
	local vorKauf = p.coins
	schickt(s, "hut", 28)
	schickt(s, "zier", "a", 37)
	-- (nebenbei darf ein Erfolg der Sammlung ein paar Coins bringen)
	pruefe("… und zu kaufen und zu tragen", p.hut == 28 and Zier.traegt(p, "a") == 37 and vorKauf - p.coins <= 18600 and vorKauf - p.coins > 17000, vorKauf - p.coins)
	geht(s)
	fehlerZeigen("Neuheiten")
end

-- ---------- 8) Übersicht „Laden“ und die Seiten ----------
if teil(8) then
	local X = M.kauf
	X.pass[901] = { Name = "Fresh Paint", PriceInRobux = 60, IsForSale = true, Creator = { CreatorTargetId = 7000 } }
	X.pass[902] = nil
	X.pass[903] = { Name = "Night", PriceInRobux = nil, IsForSale = false, Creator = { CreatorTargetId = 7000 } }
	Spielstand.senden(chef)
	local vorher = profile[chef].ladenListe
	local vorFragen = X.preisFragen
	schickt(chef, "besitzer", "laden")
	schickt(chef, "besitzer", "laden")
	M.lauf(3)
	Spielstand.senden(chef)
	local l: { [string]: any } = {}
	for _, a in profile[chef].ladenListe.artikel do l[a.id] = a end
	pruefe("Laden-Übersicht: welche Nummer steht, was an ist, was Roblox kennt", not vorher.gefragt and vorher.artikel[1].roblox == nil and l.fresh.an and l.fresh.roblox.s == "da" and l.fresh.roblox.preis == 60 and l.vip.roblox.s == "nein" and l.night.roblox.verkauf == false and l.amber.nummer == 0 and not l.amber.an and l.amber.roblox == nil)
	pruefe("Laden-Übersicht: fragt je Nummer einmal, auch bei zwei Tipps", X.preisFragen - vorFragen == 3, X.preisFragen - vorFragen)
	pruefe("Laden-Übersicht: Pass+ für immer steht als gesperrt da", l.passplus.gesperrt == true and not l.passplus.an)

	-- Seiten am Bildschirm des Spielers
	local pg = ich:WaitForChild("PlayerGui")
	local function finde(name: string): any
		for _, d in pg:GetDescendants() do
			if d.Name == name and not rawget(d, "_weg") then return d end
		end
		return nil
	end
	local function alleMit(name: string): { any }
		local r = {}
		for _, d in pg:GetDescendants() do
			if d.Name == name and not rawget(d, "_weg") then table.insert(r, d) end
		end
		return r
	end
	local function druecke(k: any)
		Gui.klickZeit = -1
		k.Activated:Fire()
		M.lauf(0.3)
	end
	local function feldImMenue(): any
		for _, d in pg:GetDescendants() do
			if d.ClassName == "TextBox" and not rawget(d, "_weg") then return d end
		end
		return nil
	end
	local p = Spielstand.von(ich)
	Gui.menu(true, "code")
	M.lauf(0.2)
	local feld = feldImMenue()
	pruefe("Code-Seite: Das Feld ist auch auf Level 1 da", feld ~= nil and Spielstand.level(ich) < R.DAILY_LEVEL, Spielstand.level(ich))
	gehoert(ich.UserId)
	Spielstand.senden(ich)
	Gui.menu(true, "besitzer")
	M.lauf(0.2)
	druecke(finde("Reiter_codes"))
	M.lauf(0.5)
	local wort = finde("CodeFeld")
	wort.Text = "seitencode"
	Spielstand.senden(ich) -- ein neues Profil baut die Seite frisch: Das Getippte bleibt
	M.lauf(0.2)
	local bleibt = finde("CodeFeld").Text == "seitencode"
	local function tippe(kasten: string, text: string)
		local da = {}
		for _, d in finde(kasten):GetDescendants() do
			if d.ClassName == "TextButton" and d.Text == text then return druecke(d) end
			if d.ClassName == "TextButton" then table.insert(da, d.Text) end
		end
		error("Knopf fehlt: " .. text .. " in " .. table.concat(da, " | "))
	end
	tippe("CodeLohn", "2000 Coins")
	tippe("CodeFrist", "3 Tage")
	tippe("CodeMenge", "100-mal")
	druecke(finde("CodeAnlegen"))
	M.lauf(0.5)
	local e = liste().SEITENCODE
	pruefe("Besitzer-Seite: Wort, Belohnung, Ende und Menge kommen so an, wie getippt", bleibt and e ~= nil and e.lohn == "c2000" and e.max == 100 and e.bis == (R.tagNr(M.os.time()) + 4) * 86400, tostring(bleibt))
	local function zeileVon(w: string): any
		for _, z in alleMit("CodeZeile") do
			for _, d in z:GetDescendants() do
				if d.ClassName == "TextLabel" and d.Text == w then return z end
			end
		end
		return nil
	end
	local function beendenKnopf(): any
		local z = zeileVon("SEITENCODE")
		return z and z:FindFirstChild("CodeBeenden")
	end
	-- der Besitzer löst ihn selbst ein: über das Feld auf der Code-Seite
	Gui.menu(true, "code")
	M.lauf(0.2)
	feld = feldImMenue()
	feld.Text = "seitencode"
	local c = p.coins
	for _, d in pg:GetDescendants() do
		if d.ClassName == "TextButton" and not rawget(d, "_weg") and d.Text == "Einlösen" then
			druecke(d)
			break
		end
	end
	M.lauf(0.5)
	pruefe("Code-Seite: Eintippen und „Einlösen“ schreibt gut", p.coins == c + 2000, p.coins - c)
	Gui.menu(true, "besitzer")
	M.lauf(0.3)
	druecke(beendenKnopf())
	local fragt = liste().SEITENCODE.aus ~= true and beendenKnopf().Text == "Wirklich?"
	druecke(beendenKnopf())
	M.lauf(0.5)
	pruefe("Besitzer-Seite: „Beenden“ fragt nach und beendet dann", fragt and liste().SEITENCODE.aus == true and beendenKnopf() == nil)
	druecke(finde("Reiter_laden"))
	M.lauf(0.2)
	druecke(finde("LadenNachsehen"))
	M.lauf(1)
	pruefe("Besitzer-Seite „Laden“: elf Artikel und vier neue Teile", #alleMit("LadenZeile") == 11 and #alleMit("NeuZeile") == 4, #alleMit("LadenZeile") .. " / " .. #alleMit("NeuZeile"))
	druecke(finde("Reiter_"))
	pruefe("Besitzer-Seite: zurück zum Menü", finde("Besitzer_coins") ~= nil and #alleMit("LadenZeile") == 0)
	gehoert(0)
	Spielstand.senden(ich)
	Gui.besitzerSeite = "codes"
	Gui.menu(true, "besitzer")
	M.lauf(0.2)
	pruefe("Ohne das Merkmal vom Server bleibt auch die Codes-Seite leer", finde("BesitzerReiter") == nil and finde("CodeFeld") == nil)
	Gui.menu(false)
	fehlerZeigen("Seiten")
end

print(if ok then "Alle " .. n .. " Code-Prüfungen bestanden" else "FEHLER in den Code-Prüfungen")
if not ok then error("Code-Prüfungen fehlgeschlagen") end
