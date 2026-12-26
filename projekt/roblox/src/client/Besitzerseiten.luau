--!strict
-- Unterseiten des Besitzer-Menüs: „Codes“ (anlegen, ansehen, beenden) und „Laden“ (welche Nummern stehen in Verkauf.luau, kennt Roblox sie?).
-- Wie das ganze Besitzer-Menü fest deutsch (Merkmal „Fest“) und ohne Macht: Prüfen und Speichern macht allein der Server.
local RS = game:GetService("ReplicatedStorage")
local Codes = require(RS.Shared.Codes)
local Neuheiten = require(RS.Shared.Neuheiten)
local F: any = require(RS.Shared.Fortschritt)

local M = {}
local SEITEN = { { id = "", t = "Menü" }, { id = "codes", t = "Codes" }, { id = "laden", t = "Laden" } }
local GRUEN, GELB, ROT = Color3.fromRGB(96, 226, 132), Color3.fromRGB(255, 200, 80), Color3.fromRGB(255, 110, 96)

-- Zeichnet die Reiterzeile und, wenn sie gewählt ist, die Unterseite. true = das eigentliche Menü bleibt weg
-- schrift: die Schreibhilfe aus Besitzermenue.luau
function M.seite(W: any, schrift: (any, string, number, number, number, Color3, Enum.Font) -> any): boolean
	local G = W.G
	local p = G.profil
	local wahl = G.besitzerSeite or ""

	-- Knopf an fester Stelle; frage: Er fragt beim ersten Tipp nach
	local function knopf(z: any, t: string, farbe: Color3, ort: UDim2, groesse: UDim2, klick: () -> (), frage: string?): any
		local b: any
		b = W.knopf(z, "", farbe, function()
			if frage and G.besitzerFrage ~= frage then
				G.besitzerFrage = frage
				b.Text = "Wirklich?"
				return
			end
			G.besitzerFrage = nil
			klick()
		end)
		b:SetAttribute("Fest", true)
		b.Text = if frage and G.besitzerFrage == frage then "Wirklich?" else t
		b.Position, b.Size, b.ZIndex = ort, groesse, 13
		b.TextScaled = true
		W.neu("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 9 }, b)
		W.neu("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, b)
		return b
	end
	-- n gleich breite Knöpfe in einer Reihe
	local function reihe(z: any, y: number, h: number, n: number, i: number): (UDim2, UDim2)
		return UDim2.new((i - 1) / n, if i == 1 then 10 else 4, 0, y), UDim2.new(1 / n, if n == 1 then -20 elseif i == 1 or i == n then -14 else -8, 0, h)
	end

	local reiter = W.zeile(0, 48)
	reiter.Name = "BesitzerReiter"
	for i, s in SEITEN do
		local ort, groesse = reihe(reiter, 7, 34, #SEITEN, i)
		knopf(reiter, s.t, if wahl == s.id then W.AKZENT else W.BG2, ort, groesse, function()
			G.besitzerSeite = s.id
			if s.id == "codes" then W.senden("besitzer", "codes") end
			G.menu(true, "besitzer")
		end).Name = "Reiter_" .. s.id
	end
	if wahl == "codes" then
		-- ---------- Codes ----------
		local neu = G.codeNeu
		if not neu then
			neu = { w = "", lohn = Codes.LOHN[1].id, frist = 7, max = 1000 }
			G.codeNeu = neu
		end
		local z = W.zeile(1, 94)
		z.Name = "CodeWort"
		schrift(z, "Neuer Code", 5, 20, 16, W.WEISS, W.FETT)
		schrift(z, Codes.KURZ .. " bis " .. Codes.LANG .. " Zeichen, A bis Z und Ziffern. Groß oder klein ist egal.", 25, 17, 12, W.GRAU, W.NORMAL)
		local feld = W.neu("TextBox", { Name = "CodeFeld", BackgroundColor3 = W.BG2, BackgroundTransparency = 0.35, BorderSizePixel = 0, Position = UDim2.fromOffset(10, 48), Size = UDim2.new(1, -20, 0, 36), Text = neu.w,
			PlaceholderText = "Wort eintippen", TextSize = 18, Font = W.FETT, TextColor3 = W.WEISS, ClearTextOnFocus = false, ZIndex = 13 })
		feld:SetAttribute("Fest", true)
		W.neu("UICorner", { CornerRadius = UDim.new(0, 8) }, feld)
		feld.Parent = z
		feld:GetPropertyChangedSignal("Text"):Connect(function() neu.w = string.sub(feld.Text, 1, 40) end) -- die Seite wird bei jedem neuen Profil frisch gebaut
		-- Auswahl: ein Tipp wählt, gefärbt wird ohne neues Zeichnen
		local function auswahl(nr: number, name: string, kopf: string, feldName: string, werte: { { t: string, w: any } }, jeZeile: number)
			local zeilen = math.ceil(#werte / jeZeile)
			local k = W.zeile(nr, 34 + zeilen * 40)
			k.Name = name
			schrift(k, kopf, 5, 20, 15, W.WEISS, W.FETT)
			local alle: { any } = {}
			local function faerben()
				for i, b in alle do
					local ja = neu[feldName] == werte[i].w
					b.BackgroundColor3 = if ja then W.AKZENT else W.WEISS
					b.BackgroundTransparency = if ja then 0.08 else 0.86
				end
			end
			for i, x in werte do
				local ort, groesse = reihe(k, 30 + (i - 1) // jeZeile * 40, 34, jeZeile, (i - 1) % jeZeile + 1)
				table.insert(alle, knopf(k, x.t, W.BG2, ort, groesse, function()
					neu[feldName] = x.w
					faerben()
				end))
			end
			faerben()
		end
		local lohn, frist, mengen = {}, {}, {}
		for _, x in Codes.LOHN do table.insert(lohn, { t = F.lohnText(x.r), w = x.id }) end
		for _, x in Codes.FRISTEN do table.insert(frist, { t = if x == 1 then "1 Tag" else x .. " Tage", w = x }) end
		for _, x in Codes.MENGEN do table.insert(mengen, { t = F.punkte(x) .. "-mal", w = x }) end
		auswahl(2, "CodeLohn", "Belohnung – für alle gleich. Wer das Teil schon hat, bekommt dafür dessen Coins-Preis", "lohn", lohn, if G.schmal() then 2 else 4)
		auswahl(3, "CodeFrist", "Gilt ab heute noch", "frist", frist, #frist)
		auswahl(4, "CodeMenge", "Höchstens so oft, jeder Spieler einmal", "max", mengen, #mengen)
		local a = W.zeile(5, 50)
		knopf(a, "Code anlegen", W.AKZENT, UDim2.fromOffset(10, 7), UDim2.new(1, -20, 0, 36), function()
			W.senden("besitzer", "codeNeu", { w = neu.w, lohn = neu.lohn, frist = neu.frist, max = neu.max })
		end).Name = "CodeAnlegen"

		local u = p.codes or { zustand = "laedt", codes = {} }
		local kopf = W.zeile(6, 54)
		kopf.Name = "CodeListe"
		schrift(kopf, if #u.codes == 0 then "Deine Codes" else "Deine Codes (" .. #u.codes .. ")", 6, 20, 16, W.WEISS, W.FETT)
		schrift(kopf, if u.zustand == "laedt" then "Die Liste wird geholt …" elseif u.zustand == "ohne" then "Kein Speicher: Codes gibt es erst im veröffentlichten Spiel." elseif u.zustand == "fehler" then "Der Speicher antwortet gerade nicht. Die Zahlen können alt sein."
			elseif #u.codes == 0 then "Noch keiner. Leg oben den ersten an." else "Nur du siehst diese Liste. Zum Auffrischen oben auf „Codes“ tippen.", 28, 18, 12, if u.zustand == "fehler" then GELB else W.GRAU, W.NORMAL)
		for i, c in u.codes do
			local k = W.zeile(6 + i, 58)
			k.Name = "CodeZeile"
			local l = Codes.lohn(c.lohn)
			local w = schrift(k, c.w, 6, 22, 17, if c.gilt then W.WEISS else W.GRAU, W.FETT)
			local s = schrift(k, (if l then F.lohnText(l.r) else "?") .. "  ·  " .. (if c.gilt then "bis " elseif c.aus then "beendet, galt bis " else "vorbei seit ") .. Codes.datum(c.bis) .. "  ·  " .. (if c.n then F.punkte(c.n) else "?") .. " von " .. F.punkte(c.max) .. " eingelöst", 30, 18, 12, W.GRAU, W.NORMAL)
			if c.gilt then
				w.Size, s.Size = UDim2.new(1, -136, 0, 22), UDim2.new(1, -136, 0, 18)
				knopf(k, "Beenden", W.BG2, UDim2.new(1, -118, 0, 12), UDim2.fromOffset(108, 34), function() W.senden("besitzer", "codeAus", c.w) end, "code" .. c.w).Name = "CodeBeenden"
			end
		end
		return true
	elseif wahl == "laden" then
		-- ---------- Laden ----------
		local u = p.ladenListe or { artikel = {}, fragt = false, gefragt = false }
		local mit, an, fehlt = 0, 0, 0
		for _, a in u.artikel do
			if a.nummer ~= 0 then mit += 1 end
			if a.an and a.angebot then an += 1 end
			if a.roblox and a.roblox.s == "nein" then fehlt += 1 end
		end
		local kopf = W.zeile(1, 96)
		kopf.Name = "LadenKopf"
		schrift(kopf, mit .. " von " .. #u.artikel .. " Artikeln haben eine Nummer, " .. an .. (if an == 1 then " ist an" else " sind an"), 6, 20, 16, W.WEISS, W.FETT)
		schrift(kopf, if u.fragt then "Roblox wird gefragt …" elseif not u.gefragt then "Die Nummern stehen in src/shared/Verkauf.luau. Ob Roblox sie kennt, zeigt der Knopf."
			elseif mit == 0 then "Es gibt noch keine Nummer zum Nachsehen." elseif fehlt == 0 then "Roblox kennt alle Nummern." else fehlt .. (if fehlt == 1 then " Nummer" else " Nummern") .. " ohne Antwort: vertippt, oder Roblox antwortet gerade nicht.", 28, 18, 12, if fehlt > 0 then GELB else W.GRAU, W.NORMAL)
		knopf(kopf, "Bei Roblox nachsehen", W.AKZENT, UDim2.fromOffset(10, 52), UDim2.new(1, -20, 0, 36), function() W.senden("besitzer", "laden") end).Name = "LadenNachsehen"
		for i, a in u.artikel do
			local z = W.zeile(1 + i, 58)
			z.Name = "LadenZeile"
			local r = a.roblox
			local stand, farbe
			if a.grund then
				stand, farbe = "Fehler", ROT
			elseif a.gesperrt then
				stand, farbe = "Gesperrt", W.GRAU
			elseif a.nummer == 0 then
				stand, farbe = "Aus", W.GRAU
			elseif r and r.s == "nein" then
				stand, farbe = "Nicht gefunden", ROT
			elseif not a.angebot then
				stand, farbe = "Nicht im Angebot", GELB
			elseif r and (r.fremd or r.verkauf == false) then
				stand, farbe = "Prüfen", GELB
			else
				stand, farbe = "An", GRUEN
			end
			local art = if a.art == "pass" then "Pass" else "Produkt"
			local nummer = if type(a.nummer) == "number" then string.format("%.0f", a.nummer) else tostring(a.nummer)
			local satz = if a.grund then a.grund
				elseif a.gesperrt and a.nummer == 0 then art .. " „" .. a.id .. "“  ·  bleibt zu, solange in der Pass+-Reihe Kisten liegen"
				elseif a.nummer == 0 then art .. " „" .. a.id .. "“  ·  noch keine Nummer, im Spiel unsichtbar"
				elseif a.gesperrt then "Nummer " .. nummer .. "  ·  bleibt zu, solange in der Pass+-Reihe Kisten liegen"
				elseif r and r.s == "nein" then art .. " " .. nummer .. "  ·  Roblox findet ihn nicht oder antwortet nicht"
				elseif r and r.fremd then art .. " " .. nummer .. "  ·  gehört bei Roblox einem anderen Konto"
				elseif r and r.verkauf == false then art .. " " .. nummer .. "  ·  steht bei Roblox nicht zum Verkauf"
				elseif not a.angebot then art .. " " .. nummer .. "  ·  Käufer behalten ihn, neu kaufen geht nicht"
				elseif r then art .. " " .. nummer .. "  ·  bei Roblox: „" .. (r.name or "?") .. "“" .. (if r.preis then ", " .. F.punkte(r.preis) .. " Robux" else "")
				else art .. " " .. nummer .. "  ·  bei Roblox noch nicht nachgesehen"
			schrift(z, a.n, 7, 21, 15, W.WEISS, W.FETT).Size = UDim2.new(1, -150, 0, 21)
			schrift(z, satz, 30, 18, 12, W.GRAU, W.NORMAL)
			local s = schrift(z, stand, 7, 21, 14, farbe, W.FETT)
			s.Position, s.Size, s.TextXAlignment = UDim2.new(1, -140, 0, 7), UDim2.fromOffset(128, 21), Enum.TextXAlignment.Right
		end
		-- Was von selbst dazukommt (Neuheiten.luau)
		local nr = #u.artikel + 2
		local k = W.zeile(nr, 54)
		schrift(k, "Neue Teile für Coins", 6, 20, 16, W.WEISS, W.FETT)
		schrift(k, "Kommen an ihrem Tag von selbst in den Shop und bleiben. Spieler sehen vorher nichts davon.", 28, 18, 12, W.GRAU, W.NORMAL)
		for i, x in Neuheiten.nachDatum() do
			local z = W.zeile(nr + i, 40)
			z.Name = "NeuZeile"
			schrift(z, (if x.art == "schuss" then "Schussfarbe" elseif x.art == "hut" then "Hut" else "Aura") .. " „" .. x.stueck.n .. "“", 9, 21, 15, W.WEISS, W.FETT).Size = UDim2.new(1, -170, 0, 21)
			local da = Neuheiten.offen(if x.art == "schuss" then "s" elseif x.art == "hut" then "h" else "a", x.nr)
			local s = schrift(z, (if da then "da seit " else "ab ") .. Codes.datum(Neuheiten.zeit(x) + 1), 9, 21, 14, if da then GRUEN else W.GRAU, W.FETT)
			s.Position, s.Size, s.TextXAlignment = UDim2.new(1, -162, 0, 9), UDim2.fromOffset(150, 21), Enum.TextXAlignment.Right
		end
		return true
	end
	return false
end

return M
