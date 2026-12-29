--!strict
-- Seite „Eigene Regeln“: Paket wählen oder jede Einstellung selbst drehen. Zeigt nur an und sammelt den Wunsch; gültig wird er erst, wenn der
-- Server ihn mit Regelfelder.sauber prüft. Welche Felder und Werte es gibt, steht allein in shared/Regelfelder.luau.
-- Eine Zeile antippen klappt ihre Werte auf. Es gibt nur feste Werte zum Antippen, kein Textfeld: gleich zu bedienen mit Finger, Maus und Controller.
local GuiService = game:GetService("GuiService")
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local RD: any = require(RS.Shared.RaketenDaten)
local Felder = require(RS.Shared.Regelfelder)
local W: any = require(script.Parent.Werk)
local Glas: any = require(script.Parent.Glas)
local neu = W.neu

local M = {}
-- ---------- Namen (deutsch, übersetzt wird beim Anzeigen) ----------
M.MODI = { dm = "Deathmatch", tdm = "Team-Deathmatch", gg = "Gun Game", bz = "Blitz", kl = "Klassik", rk = "Raketenkrieg", zm = "Zombies" } :: { [string]: string }
M.PAKETE = { normal = "Normal", chaos = "Chaos-Runde", scharf = "Nur Scharfschützen", kopf = "Kopfjagd", mond = "Mondlandung", panzer = "Panzerschlacht", duell = "Duell zu zweit",
	ruhig = "Entspannte Runde", karten = "Kartenrausch", raketen = "Raketenhagel", hoelle = "Zombie-Hölle" } :: { [string]: string }
M.GRUPPEN = { { "runde", "Runde" }, { "teams", "Teamregeln" }, { "kampf", "Kampfregeln" }, { "tdm", "Team-Deathmatch" }, { "kl", "Klassik" }, { "rk", "Raketenkrieg" }, { "zm", "Zombies" } }
M.NAMEN = { modus = "Spielart", karte = "Karte", spieler = "Plätze für Spieler", bots = "Zahl der Bots", kaempfer = "Kämpfer auf dem Feld", runden = "Runden hintereinander", wellen = "Letzte Welle", botStaerke = "Stärke der Bots", zeit = "Länge der Runde", ziel = "Punkte zum Sieg", extras = "Extras der Spielart",
	teams = "Teams einteilen", teamGroesse = "Kämpfer je Team", teamTreffbar = "Eigenes Team treffbar", waffen = "Erlaubte Waffen", leben = "Leben", tempo = "Tempo", sprung = "Sprungkraft", schwerkraft = "Schwerkraft",
	schaden = "Schaden", nachladen = "Dauer des Nachladens", munition = "Magazin", nurKopf = "Nur Kopftreffer zählen", wieder = "Wartezeit nach dem Tod", karten = "Karten je Wahl", startKarten = "Fähigkeiten zum Start",
	besonders = "Sonderrunden", ring = "Schrottring", startSchrott = "Schrott zum Start", einkommen = "Schrott-Einkommen", kern = "Leben des Kerns", raketen = "Erlaubte Raketen", startWelle = "Erste Welle",
	tdmNeu = "Extras im Einzelnen", klNeu = "Extras im Einzelnen", rkNeu = "Extras im Einzelnen", haerte = "Härte der Zombies", bosse = "Bosse in den Wellen" } :: { [string]: string }
local WIE, AN, AUS = "Wie immer", "An", "Aus"
local WERT = {
	karte = { [0] = "Zufall" }, kaempfer = { [0] = WIE }, wellen = { [0] = "Ohne Ende" }, bots = { [-1] = WIE }, botStaerke = { [0] = "Passend zu euch", "Leicht", "Mittel", "Schwer" }, zeit = { [0] = WIE }, ziel = { [0] = WIE }, teamGroesse = { [0] = WIE },
	wieder = { [0] = WIE }, karten = { [0] = WIE }, teams = { koennen = "Nach Können", zufall = "Zufall", waehlen = "Selbst wählen" },
	munition = { normal = "Normal", halb = "Halb so groß", doppelt = "Doppelt so groß", endlos = "Ohne Ende" }, besonders = { nie = "Keine Sonderrunden", manchmal = "Ab und zu", immer = "Jede Runde" },
	bosse = { normal = "Normal", keine = "Ohne Bosse", oft = "Viele Bosse" },
} :: { [string]: { [any]: string } }
local PROZENT = { leben = true, tempo = true, sprung = true, schwerkraft = true, schaden = true, nachladen = true, einkommen = true, kern = true, haerte = true } :: { [string]: boolean }

-- modus: dann steht bei „Wie immer“ dabei, was das in dieser Spielart heißt
function M.wertName(id: string, v: any, modus: string?): string
	local f = Felder.VON[id]
	local immer = if modus and v == 0 and Felder.IMMER[modus] then Felder.IMMER[modus][id] else nil
	if immer then return WIE .. " (" .. (if id == "zeit" then string.format("%d:%02d", immer // 60, immer % 60) else tostring(immer)) .. ")" end
	local fest = WERT[id] and WERT[id][v]
	if fest then return fest end
	if id == "modus" then return M.MODI[v] end
	if id == "karte" then return D.KARTEN[v].n end
	if f.art == "schalter" then return if v then AN else AUS end
	if f.art == "mehrere" then
		if v == true then return "Alle erlaubt" end
		local n = 0
		for _ in v do n += 1 end
		return n .. " / " .. #(f.liste :: { any })
	end
	if PROZENT[id] then return v .. " %" end
	if id == "zeit" then return string.format("%d:%02d", v // 60, v % 60) end
	if id == "wieder" then return v .. " s" end
	return tostring(v)
end
-- Extras einzeln: gleiche Wörter wie im Match
M.STUECK = {
	tdmNeu = { lohn = "Serienlohn", marken = "Marken", zone = "Sendezone", verst = "Verstärker", gesucht = "Kopfgeld", hilfe = "Hilfe bei Rückstand", schluss = "Schlussphase" },
	klNeu = { perks = "Neue Fähigkeiten", kombos = "Kombos", mischen = "Neu mischen und Rache", gold = "Goldkarten", entsch = "Alles oder nichts", zwei = "Zweikampf" },
	rkNeu = { wetter = "Wetter", kiste = "Versorgungskiste", kom = "Kommando", stoer = "Störsender", netz = "Fangnetz", stufen = "Basis-Stufen", funk = "Vorteile des Funkturms", ["not"] = "Notstrom", ueber = "Überstunde" },
} :: { [string]: { [string]: string } }
local function stueckName(id: string, k: string): string
	if M.STUECK[id] then return M.STUECK[id][k] or k end
	for _, x in (if id == "waffen" then D.WAFFEN else RD.RAKETEN) do
		if x.id == k then return x.n end
	end
	return k
end

-- ---------- Rechnen am Wunsch ----------
-- Ein Paket ersetzt alles außer der Spielart (die nur, wenn es eine eigene nennt)
function M.paket(regeln: Felder.Regeln, id: string): Felder.Regeln
	for _, p in Felder.PAKETE do
		if p.id == id then
			local w: Felder.Regeln = table.clone(p.regeln)
			w.modus = w.modus or regeln.modus
			return Felder.sauber(w)
		end
	end
	return regeln
end
-- Welches Paket steht gerade eingestellt? nil = selbst gedreht
function M.paketVon(regeln: Felder.Regeln): string?
	for _, p in Felder.PAKETE do
		local q, gleich = M.paket(regeln, p.id), true
		for _, f in Felder.FELDER do
			local a, b = q[f.id], regeln[f.id]
			if type(a) == "table" and type(b) == "table" then
				for _, k in f.liste :: { any } do if a[k] ~= b[k] then gleich = false end end
			elseif a ~= b then
				gleich = false
			end
		end
		if gleich then return p.id end
	end
	return nil
end
-- Wert setzen; bei Listen schaltet v ein Stück an oder aus (das letzte bleibt an)
function M.setzen(regeln: Felder.Regeln, id: string, v: any): Felder.Regeln
	local w = table.clone(regeln)
	local f = Felder.VON[id]
	if f.art == "mehrere" then
		local an = {}
		for _, k in f.liste :: { any } do an[k] = if regeln[id] == true or (regeln[id] :: any)[k] then true else nil end
		an[v] = if an[v] then nil else true
		if next(an) == nil then return regeln end
		w[id] = an
		-- Gun Game braucht drei Waffen: Lieber bleibt die letzte an, als dass plötzlich wieder alle erlaubt sind
		local n = 0
		for _ in an do n += 1 end
		if n < #(f.liste :: { any }) and Felder.sauber(w)[id] == true then return regeln end
	else
		w[id] = v
	end
	return Felder.sauber(w)
end
-- Nur was in dieser Spielart geht (Karten: keine riesigen in Klassik, nur die riesigen in Blitz)
function M.werteVon(regeln: Felder.Regeln, f: Felder.Feld): { any }
	if f.art == "schalter" then return { true, false } end
	if f.id ~= "karte" then return f.liste :: { any } end
	local l = {}
	for _, v in f.liste :: { any } do
		if v <= 0 or Felder.karteErlaubt(regeln.modus, v) then table.insert(l, v) end
	end
	return l
end

-- ---------- Seite ----------
local HOCH, LUFT, TASTE = 44, 6, 40 -- Tasten sind mit Abstand mindestens 44 hoch: groß genug für Finger
M.OBEN = { "modus", "spieler", "bots", "zeit" } -- das Wichtigste zuerst, immer offen; alles andere steckt in zugeklappten Gruppen
-- auf: aufgeklappte Gruppen
export type Seite = { rahmen: any, regeln: Felder.Regeln, offen: string?, auf: { [string]: boolean }, setzen: (Felder.Regeln) -> (), malen: () -> () }

-- o: spalten (Werte nebeneinander), nurLesen (nichts lässt sich antippen), geaendert (neuer Wunsch)
function M.bauen(eltern: Instance, regeln: any, o: { spalten: number?, nurLesen: boolean?, geaendert: ((Felder.Regeln) -> ())? }): Seite
	local spalten = o.spalten or 5
	local fest = o.nurLesen == true
	local s = { regeln = Felder.sauber(regeln), offen = nil, auf = {} } :: any
	s.rahmen = neu("Frame", { Name = "Regelwahl", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), ZIndex = 12 }, eltern)
	local y = 0

	local function taste(name: string, t: string, an: boolean, i: number, n: number, oben: number, klick: () -> ()): any
		local b = neu("TextButton", { Name = name, Text = t, TextScaled = true, TextWrapped = true, Font = W.FETT, TextColor3 = W.WEISS, BorderSizePixel = 0, AutoButtonColor = not fest, Active = not fest, Selectable = not fest,
			BackgroundColor3 = if an then Glas.AKZENT else W.WEISS, BackgroundTransparency = if an then 0.08 else Glas.KNOPF, ZIndex = 13,
			Position = UDim2.new((i % n) / n, 3, 0, oben + (i // n) * (TASTE + LUFT)), Size = UDim2.new(1 / n, -6, 0, TASTE) }, s.rahmen)
		W.rund(b, 9)
		W.strich(b, W.WEISS, if an then 2 else 1.2, if an then 0.1 else 0.7) -- gewählt: Farbe UND dicker heller Rand (auch ohne Farben zu erkennen)
		neu("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 9 }, b)
		neu("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, b)
		if not fest then
			b.Activated:Connect(function()
				W.klang("klick")
				klick()
			end)
		end
		return b
	end
	-- Eine Gruppe zum Auf- und Zuklappen; rechts steht, wie viel darin anders ist als sonst
	local function gruppe(id: string, t: string, anders: number)
		local auf = s.auf[id] == true
		local z = neu("TextButton", { Name = "Gruppe_" .. id, Text = "", AutoButtonColor = true, BorderSizePixel = 0, BackgroundColor3 = if auf then Glas.AKZENT else W.WEISS,
			BackgroundTransparency = if auf then 0.7 else Glas.KNOPF, Position = UDim2.fromOffset(2, y), Size = UDim2.new(1, -4, 0, HOCH), ZIndex = 12 }, s.rahmen)
		W.rund(z, 10)
		W.strich(z, if auf then Glas.AKZENT else W.WEISS, if auf then 2 else 1.2, if auf then 0.1 else 0.6)
		W.text(z, t, UDim2.new(0, 16, 0, 11), UDim2.new(0.56, -20, 0, 22), 17, W.WEISS, 13, true)
		local w = W.text(z, if anders > 0 then "Geändert: " .. anders elseif auf then "Zuklappen" else "Aufklappen", UDim2.new(0.56, 0, 0, 11), UDim2.new(0.44, -14, 0, 22), 15, if anders > 0 then W.COIN else W.GRAU, 13)
		w.Name = "Wert"
		w.TextXAlignment = Enum.TextXAlignment.Right
		y += HOCH + LUFT
		z.Activated:Connect(function()
			W.klang("klick")
			s.auf[id] = if auf then nil else true
			s.offen = nil
			s.malen()
		end)
	end
	local function kopf(t: string)
		W.text(s.rahmen, t, UDim2.fromOffset(4, y + 6), UDim2.new(1, -8, 0, 20), 16, Glas.AKZENT, 12, true)
		y += 32
	end
	local function neueRegeln(r: Felder.Regeln)
		M.erklaert = true
		s.regeln = r
		s.malen()
		if o.geaendert then o.geaendert(r) end
	end
	local function zeile(f: Felder.Feld)
		local v = s.regeln[f.id]
		local offen, anders = s.offen == f.id, v ~= f.vorgabe and f.id ~= "modus"
		local z = neu("TextButton", { Name = "Feld_" .. f.id, Text = "", AutoButtonColor = not fest, Active = not fest, Selectable = not fest, BorderSizePixel = 0, BackgroundColor3 = W.WEISS,
			BackgroundTransparency = if offen then 0.8 else Glas.KARTE, Position = UDim2.fromOffset(2, y), Size = UDim2.new(1, -4, 0, HOCH), ZIndex = 12 }, s.rahmen)
		W.rund(z, 10)
		W.strich(z, if offen then Glas.AKZENT else W.WEISS, 1.2, if offen then 0.2 else 0.8)
		if anders then neu("Frame", { Name = "Marke", BackgroundColor3 = Glas.AKZENT, BorderSizePixel = 0, Position = UDim2.fromOffset(4, 8), Size = UDim2.new(0, 4, 1, -16), ZIndex = 13 }, z) end
		W.text(z, M.NAMEN[f.id], UDim2.new(0, 16, 0, 11), UDim2.new(0.56, -20, 0, 22), 16, W.WEISS, 13, true)
		local w = W.text(z, M.wertName(f.id, v, s.regeln.modus), UDim2.new(0.56, 0, 0, 11), UDim2.new(0.44, -14, 0, 22), 16, if anders then W.COIN else W.GRAU, 13)
		w.Name = "Wert"
		w.TextXAlignment = Enum.TextXAlignment.Right
		y += HOCH + LUFT
		if not fest then
			z.Activated:Connect(function()
				W.klang("klick")
				s.offen = if s.offen == f.id then nil else f.id
				s.malen()
			end)
		end
		if not offen then return end
		local werte = M.werteVon(s.regeln, f)
		for i, x in werte do
			local an = if f.art == "mehrere" then v == true or v[x] == true else v == x
			taste("Wert_" .. f.id .. "_" .. tostring(x), if f.art == "mehrere" then stueckName(f.id, x) else M.wertName(f.id, x, s.regeln.modus), an, i - 1, spalten, y, function() neueRegeln(M.setzen(s.regeln, f.id, x)) end)
		end
		y += math.ceil(#werte / spalten) * (TASTE + LUFT) + LUFT
	end

	function s.malen()
		local wahl = GuiService.SelectedObject
		local gemerkt = if wahl and wahl:IsDescendantOf(s.rahmen) then wahl.Name else nil -- Controller: nach dem Neuzeichnen steht die Auswahl wieder auf derselben Taste
		s.rahmen:ClearAllChildren()
		y = 0
		local lohn = not Felder.veraendert(s.regeln)
		local hinweis = W.text(s.rahmen, if lohn then "Normale Regeln: Ab zwei echten Spielern gibt es die Hälfte der Coins und XP." else "Geänderte Regeln: Diese Runde ist nur zum Spaß, ohne Coins und XP.", UDim2.fromOffset(4, 2), UDim2.new(1, -8, 0, 34), 14, if lohn then W.GRUEN else W.COIN, 12, true)
		hinweis.Name = "Lohn"
		y = 40
		if not fest then
			for _, id in M.OBEN do
				local f = Felder.VON[id]
				if not Felder.gilt(f, s.regeln.modus) then continue end
				zeile(f)
				if id == "bots" then -- Plätze und Bots zusammen ergeben erst, wie voll es wird
					local von, bis = Felder.botsVoll(s.regeln)
					W.text(s.rahmen, "Auf dem Feld: " .. s.regeln.spieler .. " Spieler + " .. (if bis > von then von .. "–" .. bis else tostring(von)) .. " Bots", UDim2.fromOffset(18, y - 2), UDim2.new(1, -30, 0, 20), 14, W.WEISS, 12, true).Name = "Kaempfer"
					y += 24
				end
			end
			if not M.erklaert then
				W.text(s.rahmen, "Nimm ein fertiges Paket oder tippe eine Zeile an und wähle selbst.", UDim2.fromOffset(4, y), UDim2.new(1, -8, 0, 34), 14, W.WEISS, 12, true).Name = "Erklaerung"
				y += 38
			end
			kopf("Fertige Pakete")
			local jetzt = M.paketVon(s.regeln)
			for i, p in Felder.PAKETE do
				taste("Paket_" .. p.id, M.PAKETE[p.id], jetzt == p.id, i - 1, spalten, y, function()
					neueRegeln(M.paket(s.regeln, p.id))
				end)
			end
			y += math.ceil(#Felder.PAKETE / spalten) * (TASTE + LUFT) + LUFT
		end
		for _, g in M.GRUPPEN do
			local l: { Felder.Feld }, anders = {}, 0
			for _, f in Felder.FELDER do
				if f.gruppe ~= g[1] or not Felder.gilt(f, s.regeln.modus) then continue end
				if f.extra and not s.regeln.extras then continue end -- Extras sind ganz aus: einzeln gibt es nichts einzustellen
				if fest and s.regeln[f.id] == f.vorgabe and f.id ~= "modus" then continue end -- Mitspieler sehen nur, was anders ist
				if not fest and table.find(M.OBEN, f.id) then continue end
				if s.regeln[f.id] ~= f.vorgabe then anders += 1 end
				table.insert(l, f)
			end
			if #l == 0 then continue end
			if fest then kopf(g[2]) else gruppe(g[1], if g[1] == "runde" then "Mehr zur Runde" else g[2], anders) end
			if fest or s.auf[g[1]] then
				for _, f in l do zeile(f) end
			end
		end
		s.rahmen.Size = UDim2.new(1, 0, 0, y + 8)
		if gemerkt then GuiService.SelectedObject = s.rahmen:FindFirstChild(gemerkt) end
	end
	function s.setzen(r: Felder.Regeln)
		s.regeln = Felder.sauber(r)
		s.malen()
	end
	s.malen()
	return s :: Seite
end
M.erklaert = false :: boolean -- die kurze Erklärung steht da, bis man das erste Paket antippt

return M
