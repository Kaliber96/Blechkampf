-- ===== Seite „Eigene Regeln“ (Regelwahl.luau) =====
local Fe, RW, Spr = holen("shared/Regelfelder"), holen("client/Regelwahl"), holen("shared/Sprache")
local GS = game:GetService("GuiService")
local halter = M.Instance.new("Frame")
local function gleich(a: any, b: any): boolean
	if type(a) ~= "table" or type(b) ~= "table" then return a == b end
	for k, v in a do if not gleich(v, b[k]) then return false end end
	for k in b do if a[k] == nil then return false end end
	return true
end
local function druecke(s: any, name: string): boolean
	local b = s.rahmen:FindFirstChild(name)
	if not b then return false end
	b.Activated:Fire()
	return true
end
local function alleAuf(s: any) -- jede Gruppe aufklappen
	for _, g in RW.GRUPPEN do s.auf[g[1]] = true end
	s.malen()
end
local function alleTexte(s: any): { string }
	local l = {}
	for _, x in s.rahmen:GetDescendants() do
		if (x:IsA("TextLabel") or x:IsA("TextButton")) and x.Text ~= "" then table.insert(l, x.Text) end
	end
	return l
end

-- 1) Jedes Feld, jeder Wert, jedes Paket hat einen Namen; kein Wert heißt nach außen wie im Code
do
	local ohne = {}
	for _, f in Fe.FELDER do
		if not RW.NAMEN[f.id] then table.insert(ohne, f.id) end
		if f.art == "wahl" then
			for _, v in f.liste do
				local n = RW.wertName(f.id, v)
				if type(n) ~= "string" or n == "" or (type(v) == "string" and n == v) or (type(v) == "number" and v < 0 and string.find(n, "-", 1, true)) then table.insert(ohne, f.id .. "=" .. tostring(v)) end
			end
		end
	end
	for _, p in Fe.PAKETE do if not RW.PAKETE[p.id] then table.insert(ohne, "paket " .. p.id) end end
	for id, l in RW.STUECK do for _, k in Fe.VON[id].liste do if not l[k] then table.insert(ohne, id .. "." .. k) end end end
	pruefe("Alle Felder, Werte und Pakete haben einen Namen", #ohne == 0, table.concat(ohne, ", "))
	local g = {}
	for _, x in RW.GRUPPEN do g[x[1]] = true end
	local fehlt = {}
	for _, f in Fe.FELDER do if not g[f.gruppe] then table.insert(fehlt, f.gruppe) end end
	pruefe("Jede Gruppe kommt auf der Seite vor", #fehlt == 0, table.concat(fehlt, ", "))
end

-- 2) Alle Texte der Seite in allen Spielarten sind übersetzt (Namen von Waffen, Karten, Raketen und Spielarten dürfen gleich bleiben)
do
	local eigen: { [string]: boolean } = {}
	for _, m in RW.MODI do eigen[m] = true end
	for _, l in { holen("shared/Daten").WAFFEN, holen("shared/Daten").KARTEN, holen("shared/RaketenDaten").RAKETEN } do
		for _, x in l do if x.n then eigen[x.n] = true end end
	end
	local texte: { [string]: boolean } = {}
	for _, m in Fe.MODI do
		local s = RW.bauen(halter, { modus = m }, {})
		for _, t in alleTexte(s) do texte[t] = true end
		alleAuf(s)
		for _, f in Fe.FELDER do
			s.offen = f.id
			s.malen()
			for _, t in alleTexte(s) do texte[t] = true end
		end
		s.setzen({ modus = m, tempo = 130 })
		for _, t in alleTexte(s) do texte[t] = true end
		s.rahmen:Destroy()
	end
	local anzahl, roh, wieEn = 0, {}, 0
	local en: { [string]: string } = {}
	Spr.setzen("en")
	for t in texte do en[t] = Spr.t(t) end
	for _, l in Spr.LISTE do
		if l.code == "de" then continue end
		Spr.setzen(l.code)
		for t in texte do
			if eigen[t] or not string.find(t, "%a%a%a") then continue end
			anzahl += 1
			local z = Spr.t(t)
			if z == t and t ~= "Normal" then table.insert(roh, l.code .. ": " .. t) end
			if l.code ~= "en" and z == en[t] then wieEn += 1 end
		end
	end
	Spr.setzen("de")
	pruefe("… und zwar in die eigene Sprache, nicht hilfsweise ins Englische", wieEn < anzahl * 0.03, wieEn .. " von " .. anzahl)
	pruefe("Alles übersetzt, 21 Sprachen", anzahl > 1000 and #roh == 0, #roh .. " von " .. anzahl .. " roh: " .. table.concat(roh, " | ", 1, math.min(#roh, 8)))
end

-- 3) Tippen
do
	RW.erklaert = false
	local neu: any = nil
	local s = RW.bauen(halter, { modus = "dm" }, { geaendert = function(r) neu = r end })
	pruefe("Beim ersten Mal steht die Erklärung da, der Lohn-Satz sagt „Hälfte“", s.rahmen:FindFirstChild("Erklaerung") ~= nil and string.find(s.rahmen.Lohn.Text, "Hälfte") ~= nil)
	pruefe("Oben stehen Spielart, Plätze, Bots und Länge, alles andere ist zugeklappt", s.rahmen.Feld_modus.Position.Y.Offset < s.rahmen.Feld_spieler.Position.Y.Offset and s.rahmen.Feld_spieler.Position.Y.Offset < 100 and s.rahmen.Feld_zeit.Position.Y.Offset < s.rahmen.Paket_normal.Position.Y.Offset and s.rahmen:FindFirstChild("Feld_leben") == nil and s.rahmen:FindFirstChild("Gruppe_kampf") ~= nil)
	druecke(s, "Gruppe_kampf")
	pruefe("Gruppe antippen klappt sie auf, noch einmal wieder zu", s.rahmen:FindFirstChild("Feld_leben") ~= nil and druecke(s, "Gruppe_kampf") and s.rahmen:FindFirstChild("Feld_leben") == nil)
	alleAuf(s)
	pruefe("Am Anfang ist kein Wert aufgeklappt, „Normal“ ist gewählt", s.rahmen:FindFirstChild("Wert_leben_200") == nil and RW.paketVon(s.regeln) == "normal")
	druecke(s, "Feld_leben")
	pruefe("Zeile antippen klappt die Werte auf", s.rahmen:FindFirstChild("Wert_leben_200") ~= nil and neu == nil)
	druecke(s, "Wert_leben_200")
	pruefe("Wert antippen stellt ihn ein und meldet ihn", neu ~= nil and neu.leben == 200 and s.regeln.leben == 200 and s.rahmen.Feld_leben.Wert.Text == "200 %")
	pruefe("An der Gruppe steht, dass eine Sache anders ist", s.rahmen.Gruppe_kampf.Wert.Text == "Geändert: 1", s.rahmen.Gruppe_kampf.Wert.Text)
	pruefe("Danach: keine Erklärung mehr, Hinweis „ohne Coins“, Zeile als geändert markiert", s.rahmen:FindFirstChild("Erklaerung") == nil and string.find(s.rahmen.Lohn.Text, "ohne Coins") ~= nil and s.rahmen.Feld_leben:FindFirstChild("Marke") ~= nil)
	druecke(s, "Feld_leben")
	pruefe("Nochmal antippen klappt zu", s.rahmen:FindFirstChild("Wert_leben_200") == nil)
	druecke(s, "Paket_mond")
	pruefe("Ein Paket ersetzt alles, die Spielart bleibt", s.regeln.leben == 100 and s.regeln.schwerkraft == 35 and s.regeln.modus == "dm" and RW.paketVon(s.regeln) == "mond")
	s.setzen({ modus = "zm", startWelle = 30, leben = 200 })
	alleAuf(s)
	local da = {}
	for _, f in Fe.FELDER do if f.id ~= "modus" and f.id ~= "spieler" and s.rahmen:FindFirstChild("Feld_" .. f.id) then table.insert(da, f.id) end end
	pruefe("Zombies: nichts einzustellen außer den Plätzen (keine Wellen, kein Kaufen, kein Kampf, keine Bewegung, keine Karte), und ein alter Satz wird normal", s.regeln.modus == "zm" and s.regeln.startWelle == 1 and s.regeln.leben == 100 and #da == 0 and s.rahmen:FindFirstChild("Gruppe_kampf") == nil and s.rahmen:FindFirstChild("Gruppe_zm") == nil, table.concat(da, " "))
	druecke(s, "Paket_normal")
	druecke(s, "Feld_modus")
	druecke(s, "Wert_modus_kl")
	druecke(s, "Feld_karte")
	local gross = 0
	for i in holen("shared/Daten").KARTEN do if s.rahmen:FindFirstChild("Wert_karte_" .. i) and not Fe.karteErlaubt("kl", i) then gross += 1 end end
	pruefe("Für Klassik werden keine riesigen Karten angeboten", gross == 0 and s.rahmen:FindFirstChild("Wert_karte_1") ~= nil, gross)
	druecke(s, "Feld_modus")
	druecke(s, "Wert_modus_dm")
	druecke(s, "Feld_waffen")
	local l = Fe.VON.waffen.liste
	for _, w in l do druecke(s, "Wert_waffen_" .. w) end
	local n = 0
	if type(s.regeln.waffen) == "table" then for _ in s.regeln.waffen do n += 1 end end
	pruefe("Die letzte erlaubte Waffe lässt sich nicht abwählen", n == 1 and s.regeln.waffen[l[#l]] == true, n)
	for i = 1, #l - 1 do druecke(s, "Wert_waffen_" .. l[i]) end
	pruefe("Alle wieder an: gilt als „Alle erlaubt“", s.regeln.waffen == true)
	druecke(s, "Feld_modus")
	druecke(s, "Wert_modus_gg")
	druecke(s, "Feld_waffen")
	for _, w in l do druecke(s, "Wert_waffen_" .. w) end
	n = 0
	if type(s.regeln.waffen) == "table" then for _ in s.regeln.waffen do n += 1 end end
	pruefe("Gun Game behält drei Waffen", n == 3, n)
	s.rahmen:Destroy()
end

-- 3b) Extras einzeln: nur zu sehen, solange die Extras der Spielart an sind; ganz aus räumt die Einzelwahl weg
do
	local s = RW.bauen(halter, { modus = "rk" }, {})
	alleAuf(s)
	druecke(s, "Feld_rkNeu")
	druecke(s, "Wert_rkNeu_wetter")
	pruefe("Ein einzelnes Extra abgewählt: 8 von 9, die Runde ist nur noch zum Spaß", type(s.regeln.rkNeu) == "table" and s.regeln.rkNeu.wetter == nil and s.regeln.rkNeu.kiste == true and s.rahmen.Feld_rkNeu.Wert.Text == "8 / 9" and Fe.veraendert(s.regeln))
	druecke(s, "Feld_extras")
	druecke(s, "Wert_extras_false")
	pruefe("Extras ganz aus: die Einzelzeile ist weg und wieder auf „alle“", s.rahmen:FindFirstChild("Feld_rkNeu") == nil and s.regeln.rkNeu == true)
	druecke(s, "Feld_modus")
	druecke(s, "Wert_modus_kl")
	pruefe("Klassik ohne Extras: auch Ring und Sonderrunden sind nicht mehr einzustellen", s.regeln.modus == "kl" and s.rahmen:FindFirstChild("Feld_karten") ~= nil and (s.regeln.extras == true) == (s.rahmen:FindFirstChild("Feld_ring") ~= nil))
	s.rahmen:Destroy()
end

-- 3c) „Wie immer“ nennt die echte Zahl; Plätze und Bots zusammen
do
	local main = MODTEXT and MODTEXT["server/Main"] or ""
	local falsch, geprueft = {}, 0
	for _, m in Fe.MODI do
		local ziel, sek = string.match(main, "\n\t" .. m .. " = { n = [^\n]- ziel = (%w+), sek = ([%w%.]+) }")
		local z, t = tonumber(ziel), if sek == "RD.ZEIT" then holen("shared/RaketenDaten").ZEIT else tonumber(sek)
		if m == "kl" then t = tonumber(string.match(main, "KL_RUNDE_SEK = (%d+)")) end
		if z == nil or t == nil then table.insert(falsch, m .. " nicht gefunden") continue end
		geprueft += 1
		if (Fe.IMMER[m].ziel or 0) ~= z or (Fe.IMMER[m].zeit or 0) ~= t then table.insert(falsch, m .. ": " .. t .. " s, " .. z) end
	end
	pruefe("Die Zahlen hinter „Wie immer“ sind die aus Main", geprueft == 7 and #falsch == 0, table.concat(falsch, "; "))
	pruefe("… und Main füllt auf so viele Kämpfer auf", tonumber(string.match(main, "\nlocal FUELLEN = (%d+)")) == Fe.FUELLEN)
	local s = RW.bauen(halter, { modus = "tdm", spieler = 2 }, {})
	alleAuf(s)
	pruefe("Team-Deathmatch: „Wie immer (7:00)“ und „Wie immer (50)“", s.rahmen.Feld_zeit.Wert.Text == "Wie immer (7:00)" and s.rahmen.Feld_ziel.Wert.Text == "Wie immer (50)", s.rahmen.Feld_zeit.Wert.Text)
	pruefe("Zwei Plätze, Bots wie immer: Es stehen vier Bots dabei, und das steht da", s.rahmen.Kaempfer.Text == "Auf dem Feld: 2 Spieler + 4 Bots", s.rahmen.Kaempfer.Text)
	druecke(s, "Feld_bots")
	druecke(s, "Wert_bots_0")
	pruefe("Ohne Bots: wirklich zu zweit", s.rahmen.Kaempfer.Text == "Auf dem Feld: 2 Spieler + 0 Bots", s.rahmen.Kaempfer.Text)
	s.setzen({ modus = "dm", spieler = 6 })
	pruefe("Bei vielen Plätzen bleiben für Neulinge bis zu drei Bots: „0–3“", s.rahmen.Kaempfer.Text == "Auf dem Feld: 6 Spieler + 0–3 Bots", s.rahmen.Kaempfer.Text)
	s.setzen({ modus = "zm" })
	pruefe("Zombies: keine Bot-Zeile", s.rahmen:FindFirstChild("Kaempfer") == nil and s.rahmen:FindFirstChild("Feld_bots") == nil)
	local hoch = 0
	for _, m in Fe.MODI do
		s.setzen({ modus = m })
		table.clear(s.auf)
		s.malen()
		hoch = math.max(hoch, s.rahmen.Size.Y.Offset)
	end
	pruefe("Zugeklappt ist die Seite in keiner Spielart höher als 900 Bildpunkte (vorher bis 1.590)", hoch < 900, hoch)
	s.rahmen:Destroy()
end

-- 4) 3.000 zufällige Tipps: Heraus kommt immer ein Satz, den der Server unverändert annimmt
do
	local s = RW.bauen(halter, {}, {})
	local schlecht, zu, tipps = 0, 0, 0
	for _ = 1, 3000 do
		local l = {}
		for _, x in s.rahmen:GetChildren() do if x:IsA("TextButton") then table.insert(l, x) end end
		if #l == 0 then break end
		l[math.random(1, #l)].Activated:Fire()
		tipps += 1
		if not gleich(s.regeln, Fe.sauber(s.regeln)) then schlecht += 1 end
		if not gleich(s.regeln, Fe.sauber(Fe.kurz(s.regeln))) then zu += 1 end
	end
	pruefe("3.000 zufällige Tipps: immer ein erlaubter Satz", tipps == 3000 and schlecht == 0, schlecht)
	pruefe("… der auch gekürzt gemerkt und wieder geladen gleich bleibt", zu == 0, zu)
	s.rahmen:Destroy()
end

-- 5) Größe, Überdeckung, Controller, nur lesen
do
	for _, spalten in { 3, 5 } do
		local breit = if spalten == 3 then 560 else 800
		local klein, deckt, hinaus = 0, 0, 0
		for _, m in Fe.MODI do
			local s = RW.bauen(halter, { modus = m }, { spalten = spalten })
			if spalten == 3 then alleAuf(s) end
			s.offen = "karte"
			s.malen()
			local k = {}
			for _, x in s.rahmen:GetChildren() do
				if x:IsA("GuiObject") then
					local p, g = x.Position, x.Size
					table.insert(k, { x = p.X.Scale * breit + p.X.Offset, y = p.Y.Offset, b = g.X.Scale * breit + g.X.Offset, h = g.Y.Offset, knopf = x:IsA("TextButton") })
				end
			end
			for i, a in k do
				if a.knopf and (a.h < 40 or a.b < 44) then klein += 1 end
				if a.x < 0 or a.x + a.b > breit + 0.01 or a.y + a.h > s.rahmen.Size.Y.Offset then hinaus += 1 end
				for j = i + 1, #k do
					local b = k[j]
					if a.x + a.b > b.x + 0.01 and b.x + b.b > a.x + 0.01 and a.y + a.h > b.y + 0.01 and b.y + b.h > a.y + 0.01 then deckt += 1 end
				end
			end
			s.rahmen:Destroy()
		end
		pruefe(spalten .. " Spalten: alle Tasten groß genug, nichts überdeckt sich, nichts ragt hinaus", klein == 0 and deckt == 0 and hinaus == 0, klein .. " / " .. deckt .. " / " .. hinaus)
	end
	local s = RW.bauen(halter, { modus = "dm" }, {})
	alleAuf(s)
	druecke(s, "Feld_tempo")
	GS.SelectedObject = s.rahmen:FindFirstChild("Wert_tempo_130")
	druecke(s, "Wert_tempo_130")
	pruefe("Controller: Nach dem Neuzeichnen steht die Auswahl auf derselben Taste", GS.SelectedObject ~= nil and GS.SelectedObject == s.rahmen:FindFirstChild("Wert_tempo_130"))
	GS.SelectedObject = nil
	s.rahmen:Destroy()
	local vorher = 0
	local z = RW.bauen(halter, { modus = "tdm", tempo = 130, leben = 200 }, { nurLesen = true, geaendert = function() vorher += 1 end })
	for _, x in z.rahmen:GetChildren() do if x:IsA("TextButton") then x.Activated:Fire() end end
	pruefe("Nur lesen: nur Spielart und Abweichungen, kein Tipp ändert etwas", vorher == 0 and z.regeln.tempo == 130 and z.rahmen:FindFirstChild("Feld_tempo") ~= nil and z.rahmen:FindFirstChild("Feld_schaden") == nil and z.rahmen:FindFirstChild("Paket_normal") == nil)
	z.rahmen:Destroy()
end

-- 6) Im Menü: Die Seite gibt es nur im Warteraum; ändern kann nur der Gastgeber
do
	local PM = holen("client/Privatmenue")
	local bekam: { any } = {}
	local gui: any = { stand = {}, schmal = function() return true end, menu = function() end, eintrag = function(_, _, text: string)
		local z = M.Instance.new("Frame")
		z:SetAttribute("Text", text)
		table.insert(bekam, text)
		return z
	end }
	PM.start(gui)
	gui.senden = function(...: any) table.insert(bekam, { ... }) end
	local inhalt = M.Instance.new("ScrollingFrame")
	gui.privatSeite(inhalt)
	pruefe("Im öffentlichen Spiel bleibt die Seite leer", #inhalt:GetChildren() == 0 and #bekam == 0)
	gui.stand.privat = { gast = false, regeln = { modus = "kl", startKarten = 5, unsinn = 7, leben = "viel" } }
	gui.privatSeite(inhalt)
	local s = PM.seite
	for _, x in s.rahmen:GetChildren() do if x:IsA("TextButton") then x.Activated:Fire() end end
	pruefe("Mitspieler sehen die Regeln der Runde, ändern können sie nichts; Unsinn darin fällt weg", s.regeln.modus == "kl" and s.regeln.startKarten == 5 and s.regeln.leben == 100 and s.regeln.unsinn == nil and #bekam == 1 and string.find(bekam[1], "Nur der Gastgeber") ~= nil, #bekam)
	gui.stand.privat.gast = true
	gui.privatSeite(inhalt)
	s = PM.seite
	alleAuf(s)
	druecke(s, "Feld_leben")
	druecke(s, "Wert_leben_200")
	local l = bekam[#bekam]
	pruefe("Tippt der Gastgeber, geht der ganze Satz an den Server", type(l) == "table" and l[1] == "privat" and l[2] == "regeln" and l[3].regeln.leben == 200 and l[3].regeln.startKarten == 5)
end
fehlerZeigen("Regelwahl")
print(if ok then "✓ regelwahl: " .. n .. " Prüfungen" else "✗ regelwahl: Fehler oben (" .. n .. " Prüfungen)")
if not ok then error("regelwahl") end
