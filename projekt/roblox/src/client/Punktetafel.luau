--!strict
-- Die Punktetafel (Tab, am Handy der Pokal-Knopf): Kopf mit Spielart, Karte und Ziel, darunter je Spieler eine Zeile aus Glas. Links der Platz (die ersten
-- drei in Gold, Silber, Bronze) und das Robotergesicht in seiner Farbe, das kaputtgeht, solange er zerstört ist; rechts die Zahlen unter ihren Überschriften.
-- Hinter jeder Zeile wächst ein Balken: so nah ist er am Besten. In Team-Spielarten stehen Rot und Blau nebeneinander.
-- Die Zeilen entstehen einmal und werden danach nur neu beschriftet, darum darf die Tafel offen mitlaufen. Reihenfolge und Zahlen kommen fertig vom Server.
local Players = game:GetService("Players")
local Glas = require(script.Parent.Glas)
local W = require(script.Parent.Werk)
local Hud = require(script.Parent.Hud)
local Rang = require(script.Parent.Rang)
local neu = W.neu
local WEISS, GRAU, AKZENT = Hud.WEISS, Hud.GRAU, Hud.AKZENT
local PLATZ = { Color3.fromRGB(255, 200, 60), Color3.fromRGB(200, 212, 226), Color3.fromRGB(214, 140, 82) }
local TEAMWORT = { "TEAM ROT", "TEAM BLAU" }
local BREIT, BREIT_TEAM = 600, 860 -- höchstens so breit

export type Zeile = { rahmen: any, name: any, marke: any, level: any, zahlen: { any }, platz: any, gesicht: any, balken: any, kante: any, e: any, werte: { string } }
type Liste = { feld: any, kopf: any, wort: any, summe: any, titel: { any }, spieler: any, zeilen: { Zeile } }
local M = {}
M.rahmen = nil :: any
M.kopf = nil :: any
M.karte = nil :: any
M.ziel = nil :: any
local leer: any = nil
local listen: { Liste } = {}
local masse: any = nil

local function punkt(n: number): string
	local s = string.gsub(string.reverse(tostring(math.floor(n + 0.5))), "(%d%d%d)", "%1.")
	return (string.gsub(string.reverse(s), "^%.", ""))
end
-- Welche Spalten hat diese Spielart? Die erste zählt für den Balken: { Überschrift, Text, Wert }
type Spalte = { t: string, f: (any, any) -> (string, number) }
local KILLS: Spalte = { t = "ABSCHÜSSE", f = function(e) return punkt(e.k), e.k end }
local TODE: Spalte = { t = "TODE", f = function(e) return punkt(e.t or 0), 0 end }
local PUNKTE: Spalte = { t = "PUNKTE", f = function(e) return punkt(e.punkte), e.punkte end }
local RUNDEN: Spalte = { t = "RUNDEN", f = function(e) return punkt(e.punkte), e.punkte end }
local STUFE: Spalte = { t = "STUFE", f = function(e, s) return math.min(e.stufe, s.stufen) .. "/" .. s.stufen, math.min(e.stufe, s.stufen) end }
local SPALTEN: { [string]: { Spalte } } = { gg = { STUFE, KILLS, TODE }, zm = { PUNKTE, KILLS }, kl = { RUNDEN, KILLS, TODE }, rk = { PUNKTE, KILLS, TODE }, bz = { PUNKTE, KILLS, TODE } }
local GEWOEHNLICH: { Spalte } = { KILLS, TODE }

local function schrift(eltern: any, name: string, gross: number, farbe: Color3, z: number, wo: Enum.TextXAlignment?, fest: boolean?): any
	local l = neu("TextLabel", { Name = name, BackgroundTransparency = 1, Text = "", TextSize = gross, Font = W.FETT, TextColor3 = farbe, TextXAlignment = wo or Enum.TextXAlignment.Left, ZIndex = z, TextStrokeColor3 = Hud.BG, TextStrokeTransparency = 0.6 }, eltern)
	if fest then l:SetAttribute("Fest", true) end
	return l
end
-- Überschriften sind je Sprache verschieden lang: Sie passen sich ihrer Spalte an
local function engText(l: any, gross: number)
	l.TextScaled = true
	neu("UITextSizeConstraint", { MaxTextSize = gross, MinTextSize = 6 }, l)
end

function M.bauen(eltern: Instance): any
	local f = neu("Frame", { Name = "Punktetafel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(BREIT, 300), Visible = false, ZIndex = 8 }, eltern)
	Glas.tafel(f, 18, AKZENT, 0.16)
	masse = neu("UIScale", { Scale = 1 }, f)
	M.rahmen = f
	local kopf = neu("Frame", { Name = "Kopf", BackgroundTransparency = 1, ZIndex = 9 }, f)
	M.kopf = kopf
	local pokal = neu("Frame", { Name = "Pokal", BackgroundTransparency = 1, ZIndex = 9 }, kopf)
	Glas.symbol(pokal, "tafel", 30, PLATZ[1], 9)
	local art = schrift(kopf, "Spielart", 24, WEISS, 9)
	art.Font = W.TITEL
	art.TextTruncate = Enum.TextTruncate.AtEnd
	M.art = art
	M.karte = schrift(kopf, "Karte", 13, GRAU, 9)
	M.karte.TextTruncate = Enum.TextTruncate.AtEnd
	M.ziel = schrift(kopf, "Ziel", 14, WEISS, 10, Enum.TextXAlignment.Center)
	M.ziel.BackgroundTransparency, M.ziel.BackgroundColor3 = 0.78, AKZENT
	W.rund(M.ziel, 9)
	local strich = neu("Frame", { Name = "Strich", BackgroundColor3 = AKZENT, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2), ZIndex = 9 }, kopf)
	neu("UIGradient", { Transparency = Glas.kurve(0, 0.1, 0.5, 0.55, 1, 1) }, strich)
	leer = schrift(f, "Leer", 15, GRAU, 9, Enum.TextXAlignment.Center)
	leer.Text = "Sobald das Match läuft, stehen hier alle Spieler"
	leer.TextWrapped = true
	return f
end

local function liste(i: number): Liste
	local da = listen[i]
	if da then return da end
	local feld = neu("Frame", { Name = "Liste" .. i, BackgroundTransparency = 1, ZIndex = 9 }, M.rahmen)
	local kopf = neu("Frame", { Name = "Teamkopf", BackgroundTransparency = 0.72, BorderSizePixel = 0, Visible = false, ZIndex = 9 }, feld)
	W.rund(kopf, 8)
	local wort = schrift(kopf, "Team", 15, WEISS, 10)
	wort.Position, wort.Size = UDim2.fromOffset(10, 0), UDim2.new(0.7, -10, 1, 0)
	local summe = schrift(kopf, "Summe", 18, WEISS, 10, Enum.TextXAlignment.Right, true)
	summe.Position, summe.Size = UDim2.fromScale(0.5, 0), UDim2.new(0.5, -12, 1, 0)
	local titel = {}
	for n = 1, 3 do
		titel[n] = schrift(feld, "Titel" .. n, 11, GRAU, 9, Enum.TextXAlignment.Center)
		engText(titel[n], 11)
	end
	local sp = schrift(feld, "TitelSpieler", 11, GRAU, 9)
	sp.Text = "SPIELER"
	engText(sp, 11)
	da = { feld = feld, kopf = kopf, wort = wort, summe = summe, titel = titel, spieler = sp, zeilen = {} }
	listen[i] = da
	return da
end

local function zeile(l: Liste, i: number): Zeile
	local da = l.zeilen[i]
	if da then return da end
	local f = neu("Frame", { Name = "Zeile" .. i, BackgroundColor3 = WEISS, BackgroundTransparency = Glas.KARTE, BorderSizePixel = 0, ZIndex = 9 }, l.feld)
	W.rund(f, 8)
	local balken = neu("Frame", { Name = "Balken", BorderSizePixel = 0, BackgroundTransparency = 0.72, Size = UDim2.fromScale(0, 1), ZIndex = 9 }, f)
	W.rund(balken, 8)
	neu("UIGradient", { Transparency = Glas.kurve(0, 0.35, 1, 0) }, balken)
	local kante = neu("Frame", { Name = "Eigen", BackgroundColor3 = AKZENT, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(0, 4, 0.7, 0), Visible = false, ZIndex = 11 }, f)
	W.rund(kante, 2)
	local platz = schrift(f, "Platz", 16, WEISS, 11, Enum.TextXAlignment.Center, true)
	W.rund(platz, 7)
	local gesicht = neu("Frame", { Name = "Gesicht", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), ZIndex = 11 }, f)
	local name = schrift(f, "Name", 16, WEISS, 11, nil, true)
	name.RichText = true
	name.TextTruncate = Enum.TextTruncate.AtEnd
	local marke = schrift(f, "Kennung", 11, GRAU, 11)
	local level = schrift(f, "Level", 11, GRAU, 11, nil, true)
	local zahlen = {}
	for n = 1, 3 do zahlen[n] = schrift(f, "Wert" .. n, 17, WEISS, 11, Enum.TextXAlignment.Center, true) end
	da = { rahmen = f, name = name, marke = marke, level = level, zahlen = zahlen, platz = platz, gesicht = gesicht, balken = balken, kante = kante, e = nil, werte = {} }
	l.zeilen[i] = da
	return da
end
-- Das Gesicht besteht aus gut dreißig Flächen: neu gezeichnet wird es nur bei anderer Größe, sonst umgefärbt
local function gesichtZeigen(z: Zeile, farbe: Color3, seite: number, lebt: boolean)
	local g = z.gesicht
	local s = g:FindFirstChild("Symbol")
	if s and g:GetAttribute("Seite") ~= seite then
		s:Destroy()
		s = nil
	end
	if not s then
		s = Glas.symbol(g, "kopf", seite, farbe, 11)
		g:SetAttribute("Seite", seite)
		g:SetAttribute("Farbe", farbe:ToHex())
	elseif g:GetAttribute("Farbe") ~= farbe:ToHex() then
		Glas.faerben(s, farbe)
		g:SetAttribute("Farbe", farbe:ToHex())
	end
	Glas.stufe(s, if lebt then 0 else 3)
end

function M.fuellen(s: any)
	local f = M.rahmen
	local ich = (Players.LocalPlayer :: any).UserId
	local schirm: Vector2 = f.Parent.AbsoluteSize
	local bild = if schirm.X > 50 then schirm else Vector2.new(1280, 662)
	local team = (s.modus == "tdm" or s.modus == "rk") and #s.tafel > 0
	local gruppen: { { any } } = if team then { {}, {} } else { {} }
	for _, e in s.tafel do table.insert(gruppen[if team and e.team == 1 then 2 else 1], e) end
	local n = math.max(1, #gruppen[1], if team then #gruppen[2] else 0)
	-- Maße: erst die Höhe, dann alles daraus. Elf Zeilen passen auch auf das kleinste Handy
	local hoch = bild.Y * 0.84
	local klein = hoch < 330
	local kopfH, titelH, luft, rand = if klein then 32 else 54, if klein then 11 else 17, if klein then 2 else 5, if klein then 7 else 14
	local teamH = if team then (if klein then 18 else 30) else 0
	local zeilenH = math.clamp(math.floor((hoch - kopfH - titelH - teamH - rand * 2) / n) - luft, 12, 40)
	local breit = math.floor(math.min(bild.X * 0.94, if team then BREIT_TEAM else BREIT))
	local gesamt = kopfH + titelH + teamH + rand * 2 + n * (zeilenH + luft)
	f.Size = UDim2.fromOffset(breit, gesamt)
	-- Kopf
	M.kopf.Position, M.kopf.Size = UDim2.fromOffset(rand, if klein then 3 else 6), UDim2.new(1, -rand * 2, 0, kopfH - 4)
	M.kopf.Pokal.Size = UDim2.new(0, 34, 1, -4)
	M.kopf.Pokal.Symbol.Size = if klein then UDim2.fromOffset(20, 20) else UDim2.fromOffset(32, 32)
	M.art.Text, M.karte.Text = s.modusName, s.karte
	M.art.TextSize = if klein then 16 else 24
	local rechts = 116
	if klein then -- eine Zeile: links die Spielart, daneben die Karte
		M.art.Position, M.art.Size = UDim2.fromOffset(38, 0), UDim2.new(0.5, -40, 1, -3)
		M.karte.Position, M.karte.Size = UDim2.new(0.5, 4, 0, 0), UDim2.new(0.5, -rechts - 8, 1, -3)
	else
		M.art.Position, M.art.Size = UDim2.fromOffset(44, 1), UDim2.new(1, -44 - rechts, 0, 27)
		M.karte.Position, M.karte.Size = UDim2.fromOffset(45, 27), UDim2.new(1, -45 - rechts, 0, 16)
	end
	local ziel = tonumber(s.ziel)
	M.ziel.Visible = ziel ~= nil and ziel > 0 and s.modus ~= "zm" and s.modus ~= "rk" and s.modus ~= "gg"
	if M.ziel.Visible then M.ziel.Text = "Ziel: " .. punkt(ziel :: number) end
	M.ziel.AnchorPoint, M.ziel.Position, M.ziel.Size = Vector2.new(1, 0.5), UDim2.new(1, 0, 0.5, -2), UDim2.fromOffset(rechts - 14, if klein then 19 else 26)
	leer.Visible = #s.tafel == 0
	leer.Position, leer.Size = UDim2.fromOffset(rand, kopfH), UDim2.new(1, -rand * 2, 1, -kopfH - rand)

	local spalten = SPALTEN[s.modus] or GEWOEHNLICH
	local best = 1 -- gemeinsam für beide Teams
	for _, e in s.tafel do
		local _, w = spalten[1].f(e, s)
		best = math.max(best, w)
	end
	if s.modus == "gg" then best = math.max(1, s.stufen) end
	local platzVon: { [any]: number } = {}
	for i, e in s.tafel do platzVon[e] = i end
	local lb = if team then math.floor((breit - rand * 3) / 2) else breit - rand * 2
	local sb = if klein then (if team then 38 else 58) elseif team then 53 else 84 -- Breite einer Spalte
	local zwei = zeilenH >= 30 -- Name oben, „Bot“ und Level darunter
	local kasten = math.min(zeilenH - 4, 28)
	for i = 1, math.max(#listen, #gruppen) do
		local g = gruppen[i]
		if not g then
			listen[i].feld.Visible = false
			continue
		end
		local l = liste(i)
		l.feld.Visible = #s.tafel > 0
		l.feld.Position, l.feld.Size = UDim2.fromOffset(rand + (i - 1) * (lb + rand), kopfH + rand / 2), UDim2.fromOffset(lb, gesamt - kopfH - rand)
		l.kopf.Visible = team
		if team then
			local farbe = Hud.TEAM[i]
			l.kopf.Size, l.kopf.BackgroundColor3 = UDim2.new(1, 0, 0, teamH - 3), farbe
			l.wort.Text, l.wort.TextSize, l.summe.TextSize = TEAMWORT[i], if klein then 11 else 15, if klein then 12 else 18
			l.summe.Text = if s.modus == "tdm" and s.teams then punkt(s.teams[i] or 0) else ""
		end
		local links = kasten + 8 + kasten + 8 -- hier beginnt der Name
		l.spieler.Position, l.spieler.Size = UDim2.fromOffset(links, teamH), UDim2.fromOffset(math.max(20, lb - links - #spalten * sb), titelH - 2)
		for c = 1, 3 do
			local sp = spalten[c]
			l.titel[c].Visible = sp ~= nil
			if sp then
				l.titel[c].Text = sp.t
				l.titel[c].Position, l.titel[c].Size = UDim2.fromOffset(lb - (#spalten - c + 1) * sb + 2, teamH), UDim2.fromOffset(sb - 4, titelH - 2)
			end
		end
		for j = 1, math.max(#l.zeilen, #g) do
			local e = g[j]
			if not e then
				l.zeilen[j].rahmen.Visible = false
				l.zeilen[j].e = nil
				continue
			end
			local z = zeile(l, j)
			local r = z.rahmen
			local eigen, lebt = e.uid == ich, e.lebt or s.phase ~= "spiel"
			z.e = e
			r.Visible = true
			r.Position, r.Size = UDim2.fromOffset(0, teamH + titelH + (j - 1) * (zeilenH + luft)), UDim2.new(1, 0, 0, zeilenH)
			-- die eigene Zeile fällt auf; wer das goldene Schild trägt, hat Gold darunter
			local gold = r:FindFirstChild("Goldkante")
			if gold then gold:Destroy() end
			r.BackgroundColor3, r.BackgroundTransparency = if eigen then AKZENT else WEISS, if eigen then 0.72 elseif Rang.gold.nrVon(e.uid) then 1 else Glas.KARTE
			Rang.gold.unterlegen(r, e.uid)
			z.kante.Visible = eigen
			local farbe: Color3 = Hud.lesbar(e.farbe)
			-- Platz: in Team-Spielarten der im eigenen Team
			local p = if team then j else platzVon[e]
			local metall = PLATZ[p]
			z.platz.Text, z.platz.TextSize = tostring(p), if zeilenH >= 24 then 16 else 11
			z.platz.Position, z.platz.Size = UDim2.new(0, 7, 0.5, -kasten / 2), UDim2.fromOffset(kasten, kasten)
			z.platz.BackgroundTransparency, z.platz.BackgroundColor3 = if metall then 0.08 else 0.9, metall or WEISS
			z.platz.TextColor3, z.platz.TextStrokeTransparency = if metall then Color3.fromRGB(34, 24, 12) else WEISS, 1
			z.gesicht.Position, z.gesicht.Size = UDim2.new(0, kasten + 12, 0.5, 0), UDim2.fromOffset(kasten, kasten)
			gesichtZeigen(z, farbe, kasten - 4, lebt)
			-- Name und darunter (oder dahinter) „DU“ oder „Bot“ und das Level
			local platzName = lb - links - 6 - #spalten * sb
			local _, rang = nil :: any, nil :: any
			local lv = nil :: number?
			if type(e.uid) == "number" then
				for _, sp in Players:GetPlayers() do
					if sp.UserId == e.uid then lv, rang = Rang.von(sp) end
				end
			end
			z.name.Text = Rang.name(e, "#" .. farbe:ToHex(), team)
			z.name.TextSize = if zwei then 16 else math.clamp(zeilenH - 6, 9, 15)
			z.marke.Text = if eigen then "DU" elseif e.bot then "Bot" else ""
			z.marke.TextColor3 = if eigen then WEISS else GRAU
			z.level.Text = if lv then "Lv " .. lv else ""
			if lv then z.level.TextColor3 = Hud.lesbar(Color3.fromHex(rang.c)) end
			z.level.Visible = zwei or not team
			local mb = if z.marke.Text == "" then 0 else 34
			if zwei then
				z.name.Position, z.name.Size = UDim2.fromOffset(links, 3), UDim2.fromOffset(platzName, zeilenH / 2)
				z.marke.Position, z.marke.Size = UDim2.new(0, links, 0.5, 1), UDim2.new(0, mb, 0.5, -4)
				z.level.Position, z.level.Size = UDim2.new(0, links + mb, 0.5, 1), UDim2.new(0, 60, 0.5, -4)
			else
				local hinten = mb * (if klein then 0.8 else 1) + (if z.level.Visible and lv then 40 else 0)
				z.name.Position, z.name.Size = UDim2.fromOffset(links, 0), UDim2.new(0, platzName - hinten, 1, 0)
				z.marke.Position, z.marke.Size = UDim2.fromOffset(links + platzName - hinten + 2, 0), UDim2.new(0, mb, 1, 0)
				z.level.Position, z.level.Size = UDim2.fromOffset(links + platzName - 38, 0), UDim2.new(0, 38, 1, 0)
			end
			local klar = if zwei then 11 else math.min(11, z.name.TextSize - 1)
			z.marke.TextSize, z.level.TextSize = klar, klar
			local dunkel = if lebt then 0 else 0.35
			z.name.TextTransparency = dunkel
			table.clear(z.werte)
			for c = 1, 3 do
				local sp, w = spalten[c], z.zahlen[c]
				w.Visible = sp ~= nil
				if sp then
					local t, wert = sp.f(e, s)
					z.werte[c] = t
					w.Text, w.TextTransparency = t, dunkel
					w.TextSize = if zeilenH >= 30 then (if c == 1 then 20 else 16) else math.clamp(zeilenH - 5, 9, 16)
					w.TextColor3 = if c == 1 then WEISS else GRAU
					w.Position, w.Size = UDim2.fromOffset(lb - (#spalten - c + 1) * sb, 0), UDim2.new(0, sb, 1, 0)
					if c == 1 then
						local anteil = math.clamp(wert / best, 0, 1)
						z.balken.Visible = anteil > 0
						z.balken.Size, z.balken.BackgroundColor3 = UDim2.fromScale(anteil, 1), farbe
					end
				end
			end
		end
	end
end

-- Zeilen, die gerade zu sehen sind (für die Prüfungen), in der Reihenfolge der Tafel
function M.zeilen(): { Zeile }
	local l: { Zeile } = {}
	for _, x in listen do
		if x.feld.Visible then
			for _, z in x.zeilen do if z.rahmen.Visible then table.insert(l, z) end end
		end
	end
	return l
end

function M.zeigen(an: boolean)
	local f = M.rahmen
	if an and not f.Visible then
		masse.Scale = 0.94
		W.tween(masse, 0.16, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	f.Visible = an
end

return M
