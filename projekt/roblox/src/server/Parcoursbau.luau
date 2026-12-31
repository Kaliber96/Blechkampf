--!strict
-- Parcoursbau (31.12.): stellt das Jump and Run in die Lobby-Halle. Wo jede Station liegt und wie sie sich bewegt, steht in shared/Parcours.luau; hier steht nur,
-- wie sie aussieht. Jede Station ist ein Modell „PcStation“ mit ihrer Nummer. Was darin in einem Unterordner liegt (Bew, Klappe, Seil, Arm, Ramme, Band), bewegt
-- client/Parcoursbild.luau auf jedem Rechner selbst; der Server stellt es nur einmal in die Grundstellung. Worauf man steht, heißt „PcTritt“ und ist fest.
-- „Fassade“ fällt auf „Niedrig“ weg, „Feinheit“ schon auf „Mittel“ (Leistung.luau). Nichts hängt tiefer als nötig: Boden, Wege und Geräte darunter bleiben frei.
local RS = game:GetService("ReplicatedStorage")
local P = require(RS.Shared.Parcours)
local HM = require(RS.Shared.Hallenmass)
local W = require(script.Parent.Hallenzeug)
local Hallenbau = require(script.Parent.Hallenbau)
local Bestenliste = require(script.Parent.Bestenliste)

local B = {}
local V = Vector3.new
local PI = math.pi
local M = Enum.Material
local F, S = W.F, W.S
-- Leuchtkante je Abschnitt: So sieht man von Weitem, welche Tritte zusammengehören
local FARBE: { Color3 } = { F.glut, F.cyan, F.alarm, F.gold, F.gruen, F.kalt, F.magenta, F.warm }
B.FARBE = FARBE
local mitte = Vector3.zero

local function gruppe(m: Instance, name: string)
	local g = Instance.new("Model")
	g.Name = name
	g.Parent = m
	W.beginn(g, mitte)
end
local function zurueck(m: Instance) W.beginn(m, mitte) end

-- Tritt: ein Kasten, dessen Oberseite genau in Höhe der Station liegt
local function tritt(c: CFrame, s: P.Station, dick: number, f: Color3, m: Enum.Material, stoff: string?): Part
	if s.rund then return W.walze(c, dick, s.b, 0, -dick / 2, 0, f, m, stoff, true, "PcTritt") end
	return W.kasten(c, s.b, dick, s.l, 0, -dick / 2, 0, f, m, stoff, true, nil, nil, nil, "PcTritt")
end
-- Leuchtkante an der Seite, von der man kommt, knapp unter der Oberseite
local function kante(c: CFrame, s: P.Station, tief: number)
	W.kasten(c, s.b - 0.3, 0.16, 0.12, 0, -tief, s.l / 2 + 0.06, FARBE[s.ab], M.Neon, nil, false, nil, nil, nil, "PcKante")
end

-- Woran hängt sie? Unter dem Dach an Seilen, im offenen Auge an Streben vom Druckring. punkte: Orte an der Station (lokal)
local function haengen(c: CFrame, punkte: { Vector3 })
	for i, q in punkte do
		local a = (c * CFrame.new(q)).Position
		local l = a - mitte
		local grad, r = HM.richtung(l.X, l.Z)
		if r >= HM.AUGE - 0.5 and l.Y < Hallenbau.dachhoch(r) - 1.5 then
			W.rohr(a, V(a.X, mitte.Y + Hallenbau.dachhoch(r) - 0.3, a.Z), 0.24, F.dunkel, M.Metal, nil, false, "PcSeil")
		else
			local oben = l.Y > HM.AUGE_HOCH - 3
			local ring = mitte + HM.ort(grad + (if i % 2 == 0 then 4 else -4), HM.AUGE + 0.2) + V(0, if oben then HM.AUGE_HOCH + 0.8 else HM.AUGE_HOCH - 4.6, 0)
			W.balken(a, ring, 0.5, 0.6, F.traeger, M.Metal, S.traeger, false, "PcStrebe")
		end
	end
end
-- Schrott, der die Stationen des ersten Abschnitts vom Boden an trägt
local function stapel(c: CFrame, s: P.Station, dick: number, zufall: () -> number)
	local rest = s.y - dick
	local farben = { F.rost, F.oliv, F.blau, F.rost2, F.blech2 }
	local i = 0
	while rest > 0.3 do
		local h = math.min(rest, 1.7 + zufall() * 1.1)
		if rest - h < 0.6 then h = rest end
		i += 1
		local k = 0.82 + zufall() * 0.12
		local y = -(s.y - rest) - h / 2
		W.kasten(c, math.max(2.4, s.b * k), h - 0.04, math.max(2.4, math.min(s.l, 5) * k), (zufall() - 0.5) * 0.5, y, (zufall() - 0.5) * 0.5, farben[math.floor(zufall() * #farben) + 1], if i % 2 == 0 then M.CorrodedMetal else M.Metal,
			if i % 2 == 0 then S.rost else S.maschine, true, nil, (zufall() - 0.5) * 0.35, nil, "PcStapel")
		W.kasten(c, math.max(2.6, s.b * k + 0.2), 0.24, 0.5, 0, y + h * 0.2, 0, F.dunkel, M.Metal, nil, false, nil, (zufall() - 0.5) * 0.3, nil, "Fassade")
		rest -= h
	end
end

local function schrift(sg: Instance, text: string, y: number, hoch: number, gross: number, f: Color3, schwer: boolean?): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position, t.Size = UDim2.fromScale(0.04, y), UDim2.fromScale(0.92, hoch)
	t.Text = text
	t.TextScaled = true
	t.Font = if schwer then Enum.Font.GothamBlack else Enum.Font.GothamBold
	t.TextColor3 = f
	t.Parent = sg
	local g = Instance.new("UITextSizeConstraint")
	g.MaxTextSize = gross
	g.Parent = t
	return t
end
local function flaeche(t: Part): SurfaceGui
	local sg = Instance.new("SurfaceGui")
	sg.AutoLocalize = false
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.LightInfluence = 0
	sg.Brightness = 1.5
	sg.Parent = t
	return sg
end

local ART: { [string]: (CFrame, P.Station, Model, () -> number) -> () } = {}

-- ---------- 1 · Schrottplatz ----------
-- Startplatte mit Torbogen und großem Schild; man sieht es vom Startplatz aus, sobald man nach rechts schaut (kein Portal steht dahinter)
ART.start = function(c: CFrame, s: P.Station, m: Model)
	tritt(c, s, 0.5, F.riffel, M.DiamondPlate, S.riffel)
	for _, x in { -1, 1 } do
		W.kasten(c, 0.5, 0.1, s.l - 1.2, x * (s.b / 2 - 0.5), 0.08, 0, F.gelb, M.Metal, nil, false, nil, nil, nil, "Detail")
		-- Pfosten aus Gittermast
		W.kasten(c, 1, 12, 1, x * (s.b / 2 + 0.9), 5.5, 2.6, F.traeger, M.Metal, S.traeger, true, nil, nil, nil, "PcPfosten")
		W.kasten(c, 1.8, 0.6, 1.8, x * (s.b / 2 + 0.9), -0.2, 2.6, F.rost, M.CorrodedMetal, S.rost, false, nil, nil, nil, "Detail")
		for i = 0, 2 do W.kasten(c, 1.12, 0.7, 1.12, x * (s.b / 2 + 0.9), 1.6 + i * 1.5, 2.6, if i % 2 == 0 then F.gelb else F.schwarz, M.Metal, nil, false, nil, nil, nil, "Fassade") end
		local lampe = W.kasten(c, 0.5, 5, 0.12, x * (s.b / 2 + 0.9), 7.4, 3.17, F.glut, M.Neon, nil, false, nil, nil, nil, "PcKante")
		W.licht(lampe, F.glut, 20, 0.9)
		-- Zahnrad als Zier obenauf
		W.liegend(c, "z", 0.7, 2.6, x * (s.b / 2 + 0.9), 12.9, 2.6, F.rost, M.CorrodedMetal, S.rost, false, "Detail")
		W.liegend(c, "z", 0.9, 1.2, x * (s.b / 2 + 0.9), 12.9, 2.6, F.dunkel, M.Metal, nil, false, "Detail")
		for i = 0, 3 do W.kasten(c * CFrame.new(x * (s.b / 2 + 0.9), 12.9, 2.6) * CFrame.Angles(0, 0, i * PI / 4), 0.55, 3.2, 0.5, 0, 0, 0, F.rost2, M.CorrodedMetal, nil, false, nil, nil, nil, "Fassade") end
	end
	W.kasten(c, s.b + 3, 0.8, 0.8, 0, 11.1, 2.6, F.traeger, M.Metal, S.traeger, false, nil, nil, nil, "Detail")
	-- Schild zum Startplatz (−Z des Schilds zeigt zurück)
	local q = c * CFrame.new(0, 13.6, 3.2) * CFrame.Angles(0, PI, 0)
	W.kasten(q, 13.4, 4.4, 0.5, 0, 0, 0.42, F.blech2, M.Metal, S.maschine, false, nil, nil, nil, "Detail")
	for _, y in { -1, 1 } do W.kasten(q, 13, 0.18, 0.2, 0, y * 2.06, 0.1, F.glut, M.Neon, nil, false, nil, nil, nil, "PcKante") end
	local bild = W.kasten(q, 12.8, 3.8, 0.14, 0, 0, 0.05, F.schwarz, M.SmoothPlastic, nil, false, nil, nil, nil, "PcSchild")
	local sg = flaeche(bild)
	schrift(sg, "SCHROTT-PARCOURS", 0.08, 0.5, 100, F.gold, true)
	schrift(sg, "Jump and Run bis unters Dach", 0.62, 0.28, 46, Color3.fromRGB(235, 240, 250))
	-- Bestzeiten von heute rechts daneben
	Bestenliste.parcours(m, c * CFrame.new(s.b / 2 + 8.4, 6.4, 3) * CFrame.Angles(0, PI, 0))
end
ART.kiste = function(c: CFrame, s: P.Station, m: Model, zufall: () -> number)
	tritt(c, s, 2, if s.nr % 2 == 0 then F.rost else F.oliv, M.CorrodedMetal, S.rost)
	for _, q in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do W.kasten(c, 0.5, 2.1, 0.5, q[1] * (s.b / 2 - 0.12), -1.1, q[2] * (s.l / 2 - 0.12), F.traeger, M.Metal, nil, false, nil, nil, nil, "Fassade") end
	kante(c, s, 0.5)
	if s.ab == 1 then stapel(c, s, 2, zufall) else haengen(c, { V(-s.b / 2 - 0.1, -0.3, 0), V(s.b / 2 + 0.1, -0.3, 0) }) end
end
ART.reifen = function(c: CFrame, s: P.Station, m: Model, zufall: () -> number)
	tritt(c, s, 1.5, F.gummi, M.Rubber)
	W.walze(c, 0.1, s.b * 0.52, 0, 0.02, 0, F.rost, M.CorrodedMetal, S.rost, false, "Detail")
	W.walze(c, 0.12, s.b * 0.2, 0, 0.05, 0, F.dunkel, M.Metal, nil, false, "Detail")
	W.walze(c, 0.18, s.b + 0.24, 0, -0.75, 0, FARBE[1], M.Neon, nil, false, "PcKante")
	W.walze(c, math.max(0.5, s.y - 1.55), s.b * 0.96, 0.15, -1.54 - math.max(0.5, s.y - 1.55) / 2, 0.1, W.heller(F.gummi, 0.08), M.Rubber, nil, true, "PcStapel")
end
ART.motor = function(c: CFrame, s: P.Station, m: Model, zufall: () -> number)
	tritt(c, s, 1.6, F.blech, M.Metal, S.maschine)
	for _, x in { -1, 1 } do
		for i = -1, 1 do W.kasten(c, 0.5, 1.1, 1, x * (s.b / 2 + 0.2), -0.9, i * s.l * 0.3, F.rost2, M.CorrodedMetal, nil, false, nil, nil, nil, "Fassade") end
		W.liegend(c, "z", s.l * 0.9, 0.5, x * (s.b / 2 + 0.3), -1.8, 0, F.stahl, M.Metal, nil, false, "Detail")
	end
	kante(c, s, 0.4)
	stapel(c, s, 1.6, zufall)
end
ART.fass = function(c: CFrame, s: P.Station, m: Model, zufall: () -> number)
	tritt(c, s, 2.6, F.blau, M.Metal, S.blech)
	W.walze(c, 0.3, s.b + 0.2, 0, -0.5, 0, F.rost, M.CorrodedMetal, nil, false, "Detail")
	W.walze(c, 0.16, s.b + 0.16, 0, -1.4, 0, FARBE[1], M.Neon, nil, false, "PcKante")
	stapel(c, s, 2.6, zufall)
end
-- Doppel-T-Träger: Ober- und Untergurt, Steg, Knotenbleche
ART.traeger = function(c: CFrame, s: P.Station, m: Model, zufall: () -> number)
	tritt(c, s, 0.35, F.gelb, M.Metal, S.traeger)
	W.kasten(c, 0.4, 0.96, s.l - 0.1, 0, -0.85, 0, F.traeger, M.Metal, nil, s.ab == 1, nil, nil, nil, "Detail")
	W.kasten(c, s.b, 0.3, s.l, 0, -1.5, 0, F.traeger, M.Metal, S.traeger, s.ab == 1, nil, nil, nil, "Detail")
	kante(c, s, 0.18)
	if s.ab == 1 then
		for _, v in { -1, 1 } do W.kasten(c, 0.9, s.y - 1.68, 0.9, 0, -1.67 - (s.y - 1.68) / 2, v * s.l * 0.32, F.traeger, M.Metal, S.traeger, true, nil, nil, nil, "PcPfosten") end
		W.balken((c * CFrame.new(0, -s.y + 0.5, -s.l * 0.32)).Position, (c * CFrame.new(0, -2.2, s.l * 0.32)).Position, 0.4, 0.4, F.rost, M.CorrodedMetal, nil, true, "Fassade") -- (unten läuft man dagegen)
	else
		haengen(c, { V(0, -1.3, -s.l * 0.36), V(0, -1.3, s.l * 0.36) })
	end
end

-- ---------- Kontrollpunkt ----------
ART.punkt = function(c: CFrame, s: P.Station, m: Model, zufall: () -> number)
	tritt(c, s, 0.5, F.riffel, M.DiamondPlate, S.riffel)
	for _, x in { -1, 1 } do
		W.kasten(c, 0.4, 0.9, s.l, x * (s.b / 2 + 0.22), -0.4, 0, F.gelb, M.Metal, S.traeger, false, nil, nil, nil, "Detail")
		for i = -1, 1 do W.kasten(c, 0.44, 0.92, 0.5, x * (s.b / 2 + 0.24), -0.4, i * s.l * 0.3, F.schwarz, M.Metal, nil, false, nil, nil, nil, "Feinheit") end
	end
	-- Leuchtring im Boden: wird grün, sobald man den Punkt hat (Parcoursbild.luau)
	for _, v in { -1, 1 } do W.kasten(c, s.b - 1.4, 0.06, 0.24, 0, 0.03, v * (s.l / 2 - 0.7), FARBE[s.ab], M.Neon, nil, false, nil, nil, nil, "PcRing") end
	for _, x in { -1, 1 } do W.kasten(c, 0.24, 0.06, s.l - 1.8, x * (s.b / 2 - 0.7), 0.03, 0, FARBE[s.ab], M.Neon, nil, false, nil, nil, nil, "PcRing") end
	-- Pult mit der Nummer am Rand
	W.kasten(c, 0.36, 3, 0.36, s.b / 2 - 0.1, 1.5, s.l / 2 - 0.4, F.traeger, M.Metal, nil, false, nil, nil, nil, "Detail")
	local q = c * CFrame.new(s.b / 2 - 0.1, 3.7, s.l / 2 - 0.4) * CFrame.Angles(0, PI + 0.5, 0)
	W.kasten(q, 2, 1.7, 0.3, 0, 0, 0.24, F.blech2, M.Metal, nil, false, nil, nil, nil, "Detail")
	local bild = W.kasten(q, 1.8, 1.5, 0.12, 0, 0, 0, F.schwarz, M.SmoothPlastic, nil, false, nil, nil, nil, "PcNummer")
	local t = schrift(flaeche(bild), tostring((s.punkt or 1) - 1), 0.05, 0.9, 60, F.gruen, true)
	t:SetAttribute("Fest", true)
	local lampe = W.kasten(c, 0.4, 0.3, 0.4, s.b / 2 - 0.1, 4.75, s.l / 2 - 0.4, FARBE[s.ab], M.Neon, nil, false, nil, nil, nil, "PcRing")
	W.licht(lampe, FARBE[s.ab], 16, 0.8)
	W.kasten(c, s.b - 1, 0.5, s.l - 1, 0, -0.8, 0, F.traeger, M.Metal, S.traeger, false, nil, nil, nil, "Fassade")
	haengen(c, { V(-s.b / 2 - 0.22, -0.3, -s.l * 0.3), V(s.b / 2 + 0.22, -0.3, -s.l * 0.3), V(-s.b / 2 - 0.22, -0.3, s.l * 0.4), V(s.b / 2 + 0.22, -0.3, s.l * 0.4) })
end

-- ---------- 2 · Förderbänder ----------
ART.band = function(c: CFrame, s: P.Station, m: Model)
	local quer = s.quer ~= nil
	local gurt = tritt(c, s, 0.6, F.gummi, M.Rubber)
	-- Ein verankertes Teil mit Tempo ist in Roblox ein Förderband: Es bewegt sich nicht, aber es trägt, was darauf steht
	gurt.AssemblyLinearVelocity = if quer then c.RightVector * (s.quer or 0) else c.LookVector * (s.band or 0)
	local laeng, breit = if quer then s.b else s.l, if quer then s.l else s.b
	local q = if quer then c * CFrame.Angles(0, -PI / 2, 0) else c -- −Z = Laufrichtung des Bands
	for _, x in { -1, 1 } do
		W.kasten(q, 0.36, 1.1, laeng, x * (breit / 2 + 0.2), -0.6, 0, F.gelb, M.Metal, S.traeger, false, nil, nil, nil, "Detail")
		W.kasten(q, 0.14, 0.16, laeng - 0.4, x * (breit / 2 + 0.44), -0.45, 0, FARBE[2], M.Neon, nil, false, nil, nil, nil, "PcKante")
		W.liegend(q, "x", breit - 0.1, 1, 0, -0.62, x * (laeng / 2 - 0.1), F.stahl, M.Metal, nil, false, "Detail") -- Umlenkrollen
	end
	W.kasten(q, breit - 0.8, 0.8, laeng - 2.4, 0, -1.05, 0, F.blech2, M.Metal, S.maschine, false, nil, nil, nil, "Fassade")
	W.kasten(q, 1.4, 1.2, 1.8, breit / 2 + 1, -1.4, laeng * 0.25, F.rost2, M.CorrodedMetal, S.rost, false, nil, nil, nil, "Fassade") -- Motor
	gruppe(m, "Band")
	for i = 1, 4 do W.kasten(q, breit - 0.3, 0.1, 0.3, 0, 0.05, ((i - 1) / 4 - 0.5) * laeng, F.gelb, M.Metal, nil, false, nil, nil, nil, "PcLatte") end
	zurueck(m)
	haengen(q, { V(-breit / 2 - 0.2, -0.2, -laeng * 0.36), V(breit / 2 + 0.2, -0.2, -laeng * 0.36), V(-breit / 2 - 0.2, -0.2, laeng * 0.36), V(breit / 2 + 0.2, -0.2, laeng * 0.36) })
end

-- ---------- 3 · Schrottpresse ----------
ART.block = function(c: CFrame, s: P.Station, m: Model)
	tritt(c, s, 1.4, F.beton2, M.Concrete, S.beton)
	W.kasten(c, s.b + 0.16, 0.4, s.l + 0.16, 0, -1.05, 0, F.rost, M.CorrodedMetal, S.rost, false, nil, nil, nil, "Detail")
	kante(c, s, 0.35)
	haengen(c, { V(-s.b / 2 - 0.12, -1, 0), V(s.b / 2 + 0.12, -1, 0) })
end
ART.presse = function(c: CFrame, s: P.Station, m: Model)
	tritt(c, s, 1, F.rost2, M.CorrodedMetal, S.rost)
	for _, v in { -1, 1 } do W.kasten(c, s.b - 0.6, 0.06, 0.5, 0, 0.03, v * (s.l / 2 - 0.4), F.gelb, M.Metal, nil, false, nil, nil, nil, "Detail") end -- hier ist es sicher zu Ende
	kante(c, s, 0.5)
	for _, x in { -1, 1 } do
		W.kasten(c, 0.9, 12.6, 1.4, x * (s.b / 2 + 0.6), 4.6, 0, F.traeger, M.Metal, S.traeger, false, nil, nil, nil, "Detail")
		W.kasten(c, 1, 0.8, 1.5, x * (s.b / 2 + 0.6), 3, 0, F.gelb, M.Metal, nil, false, nil, nil, nil, "Fassade")
		W.kasten(c, 0.3, 0.7, 0.16, x * (s.b / 2 + 0.6), 6, 0.8, FARBE[3], M.Neon, nil, false, nil, nil, nil, "PcWarn")
	end
	W.kasten(c, s.b + 2.1, 1.2, 2.2, 0, 10.9 + 0.6, 0, F.blech2, M.Metal, S.maschine, false, nil, nil, nil, "Detail")
	gruppe(m, "Ramme") -- Grundstellung: unten auf der Platte
	W.kasten(c, s.b - 0.7, 1.7, s.l - 1.4, 0, 0.85, 0, F.dunkel, M.Metal, S.maschine, false, nil, nil, nil, "PcRamme")
	W.kasten(c, s.b - 0.56, 0.3, s.l - 1.26, 0, 0.35, 0, FARBE[3], M.Neon, nil, false, nil, nil, nil, "PcWarn")
	W.walze(c, 3.6, 1.3, 0, 3.5, 0, F.stahl, M.Metal, nil, false, "PcRamme")
	zurueck(m)
	haengen(c, { V(-s.b / 2 - 0.6, 10.8, 0), V(s.b / 2 + 0.6, 10.8, 0) })
end

-- ---------- 4 · Zahnräder ----------
ART.rad = function(c: CFrame, s: P.Station, m: Model)
	gruppe(m, "Bew")
	tritt(c, s, 0.9, F.rost, M.CorrodedMetal, S.rost)
	local n = if s.b > 7 then 8 else 6
	for i = 0, n - 1 do W.kasten(c * CFrame.Angles(0, i * 2 * PI / n, 0), 1.2, 0.8, 1.1, 0, -0.46, s.b / 2 + 0.4, F.rost2, M.CorrodedMetal, nil, false, nil, nil, nil, "Detail") end
	for i = 0, 1 do W.kasten(c * CFrame.Angles(0, i * PI / 2, 0), 0.5, 0.08, s.b - 1.4, 0, 0.04 + i * 0.035, 0, F.dunkel, M.Metal, nil, false, nil, nil, nil, "Detail") end
	W.walze(c, 0.16, s.b * 0.24, 0, 0.1, 0, FARBE[4], M.Neon, nil, false, "PcKante")
	zurueck(m)
	W.walze(c, 2.2, 1.1, 0, -2, 0, F.stahl, M.Metal, nil, false, "Detail")
	W.kasten(c, s.b + 2.4, 0.6, 0.9, 0, -3.3, 0, F.traeger, M.Metal, S.traeger, false, nil, nil, nil, "Detail")
	haengen(c, { V(-s.b / 2 - 1, -3.2, 0), V(s.b / 2 + 1, -3.2, 0) })
end
-- Schaufelrad: zwei Arme heben die Plattform im Kreis, sie selbst bleibt waagerecht
ART.schaufel = function(c: CFrame, s: P.Station, m: Model)
	local r = s.weit or 2
	gruppe(m, "Bew")
	tritt(c, s, 0.6, F.gelb, M.Metal, S.riffel)
	kante(c, s, 0.3)
	W.kasten(c, s.b - 0.8, 0.9, s.l - 0.8, 0, -1.06, 0, F.rost2, M.CorrodedMetal, S.rost, false, nil, nil, nil, "Fassade")
	zurueck(m)
	gruppe(m, "Arm")
	for _, x in { -1, 1 } do
		W.kasten(c, 0.4, r + 0.8, 0.7, x * (s.b / 2 + 0.4), -r / 2, 0, F.rost, M.CorrodedMetal, S.rost, false, nil, nil, nil, "Detail")
		W.liegend(c, "x", 0.9, 0.7, x * (s.b / 2 + 0.3), -r - 0.4, 0, F.stahl, M.Metal, nil, false, "Detail")
	end
	zurueck(m)
	for _, x in { -1, 1 } do
		W.liegend(c, "x", 0.4, 2 * r + 1.6, x * (s.b / 2 + 0.95), 0, 0, F.dunkel, M.Metal, S.maschine, false, "Detail")
		W.liegend(c, "x", 0.5, 1.4, x * (s.b / 2 + 1), 0, 0, FARBE[4], M.Neon, nil, false, "PcKante")
	end
	haengen(c, { V(-s.b / 2 - 1.3, 0, 0), V(s.b / 2 + 1.3, 0, 0) })
end

-- ---------- 5 · Rohrbahn ----------
ART.rohr = function(c: CFrame, s: P.Station, m: Model)
	W.liegend(c, "z", s.l, s.b, 0, -s.b / 2, 0, if s.nr % 2 == 0 then F.rost else F.blech, if s.nr % 2 == 0 then M.CorrodedMetal else M.Metal, if s.nr % 2 == 0 then S.rost else S.blech, true, "PcTritt")
	for _, v in { -1, 1 } do
		W.liegend(c, "z", 0.5, s.b + 0.5, 0, -s.b / 2 - 0.22, v * (s.l / 2 - 0.35), F.stahl, M.Metal, nil, false, "Detail") -- Flansch, oben bündig
		W.liegend(c, "z", 0.14, s.b - 0.3, 0, -s.b / 2, v * (s.l / 2 + 0.06), FARBE[s.ab], M.Neon, nil, false, "PcKante")
	end
	haengen(c, { V(0, -s.b / 2, -s.l / 2 + 0.35), V(0, -s.b / 2, s.l / 2 - 0.35) })
end
ART.ventil = function(c: CFrame, s: P.Station, m: Model)
	tritt(c, s, 0.5, F.rot, M.Metal, S.blech)
	W.walze(c, 0.12, 1, 0, 0.05, 0, F.stahl, M.Metal, nil, false, "Detail")
	W.walze(c, 0.14, s.b + 0.12, 0, -0.25, 0, FARBE[s.ab], M.Neon, nil, false, "PcKante")
	W.walze(c, 1.6, 0.8, 0, -1.3, 0, F.stahl, M.Metal, nil, false, "Detail")
	W.liegend(c, "z", 4.4, 1.5, 0, -2.6, 0, F.blech, M.Metal, S.blech, false, "Detail")
	haengen(c, { V(0, -2.6, -2.1), V(0, -2.6, 2.1) })
end

-- ---------- 6 · Krankette ----------
local LACK = { F.rot, F.blau, F.oliv }
ART.container = function(c: CFrame, s: P.Station, m: Model)
	local l = s.seil or 20
	gruppe(m, "Bew")
	tritt(c, s, 2.6, LACK[s.nr % 3 + 1], M.Metal, S.blech)
	for _, x in { -1, 1 } do
		for i = -1, 1 do W.kasten(c, 0.2, 2.2, 0.5, x * (s.b / 2 + 0.08), -1.3, i * s.l * 0.3, W.dunkler(LACK[s.nr % 3 + 1], 0.25), M.Metal, nil, false, nil, nil, nil, "Fassade") end
		W.kasten(c, 0.24, 0.3, s.l + 0.1, x * (s.b / 2 + 0.1), -0.2, 0, F.gelb, M.Metal, nil, false, nil, nil, nil, "Detail")
	end
	kante(c, s, 0.4)
	zurueck(m)
	gruppe(m, "Seil")
	for _, x in { -1, 1 } do W.rohr((c * CFrame.new(x * (s.b / 2 + 0.1), -0.2, 0)).Position, (c * CFrame.new(x * 0.5, l, 0)).Position, 0.22, F.dunkel, M.Metal, nil, false, "PcSeil") end
	zurueck(m)
	W.kasten(c, 2.4, 1.1, 2.4, 0, l + 0.5, 0, F.gelb, M.Metal, S.maschine, false, nil, nil, nil, "Detail") -- Laufkatze unter dem Dach
	haengen(c, { V(0, l + 0.9, 0) })
end
ART.haken = function(c: CFrame, s: P.Station, m: Model)
	local l = s.seil or 20
	gruppe(m, "Bew")
	tritt(c, s, 0.5, F.riffel, M.DiamondPlate, S.riffel)
	kante(c, s, 0.25)
	W.kasten(c, s.b + 0.3, 0.4, 0.7, 0, -0.75, 0, F.gelb, M.Metal, S.traeger, false, nil, nil, nil, "Detail")
	zurueck(m)
	gruppe(m, "Seil")
	for _, x in { -1, 1 } do W.rohr((c * CFrame.new(x * (s.b / 2 + 0.12), -0.7, 0)).Position, (c * CFrame.new(0, 10, 0)).Position, 0.2, F.dunkel, M.Metal, nil, false, "PcSeil") end
	W.walze(c, 1.4, 1.1, 0, 10.6, 0, F.gelb, M.Metal, S.maschine, false, "Detail") -- Hakenflasche
	W.rohr((c * CFrame.new(0, 11.2, 0)).Position, (c * CFrame.new(0, l, 0)).Position, 0.3, F.dunkel, M.Metal, nil, false, "PcSeil")
	zurueck(m)
	W.kasten(c, 2, 1, 2, 0, l + 0.5, 0, F.gelb, M.Metal, S.maschine, false, nil, nil, nil, "Detail")
	haengen(c, { V(0, l + 0.9, 0) })
end

-- ---------- 7 · Kippbleche ----------
ART.blech = function(c: CFrame, s: P.Station, m: Model)
	gruppe(m, "Klappe")
	tritt(c, s, 0.3, F.blech, M.Metal, S.riffel)
	W.kasten(c, s.b - 0.5, 0.05, 0.36, 0, 0.03, -s.l / 2 + 0.4, F.gelb, M.Metal, nil, false, nil, nil, nil, "Detail")
	W.kasten(c, s.b - 0.3, 0.14, 0.12, 0, -0.15, -s.l / 2 - 0.06, FARBE[s.ab], M.Neon, nil, false, nil, nil, nil, "PcWarn")
	W.kasten(c, 0.4, 0.4, s.l - 0.6, 0, -0.52, 0, F.rost2, M.CorrodedMetal, nil, false, nil, nil, nil, "Fassade")
	zurueck(m)
	W.liegend(c, "x", s.b + 1, 0.5, 0, -0.2, s.l / 2 + 0.32, F.stahl, M.Metal, nil, false, "Detail") -- Scharnier
	for _, x in { -1, 1 } do W.kasten(c, 0.36, 0.7, s.l + 0.8, x * (s.b / 2 + 0.34), -0.75, 0, F.traeger, M.Metal, S.traeger, false, nil, nil, nil, "Detail") end
	haengen(c, { V(-s.b / 2 - 0.34, -0.5, s.l / 2 + 0.2), V(s.b / 2 + 0.34, -0.5, s.l / 2 + 0.2) })
end

-- ---------- 8 · Dachauge ----------
ART.gitter = function(c: CFrame, s: P.Station, m: Model)
	tritt(c, s, 0.3, F.riffel, M.DiamondPlate, S.riffel)
	for _, x in { -1, 1 } do W.kasten(c, 0.24, 0.6, s.l, x * (s.b / 2 + 0.14), -0.2, 0, F.gelb, M.Metal, nil, false, nil, nil, nil, "Detail") end
	W.kasten(c, s.b - 0.3, 0.4, 0.4, 0, -0.52, 0, F.traeger, M.Metal, nil, false, nil, nil, nil, "Fassade")
	kante(c, s, 0.18)
	haengen(c, { V(-s.b / 2, -0.5, 0), V(s.b / 2, -0.5, 0) })
end
-- Laufkatze: fährt auf ihrer Schiene hin und her
ART.katze = function(c: CFrame, s: P.Station, m: Model)
	local q = if s.laengs then c else c * CFrame.Angles(0, -PI / 2, 0) -- Schiene entlang Z
	local lang = 2 * (s.weit or 3) + 3.4
	gruppe(m, "Bew")
	tritt(c, s, 0.5, F.gelb, M.Metal, S.maschine)
	kante(c, s, 0.25)
	for _, v in { -1, 1 } do W.liegend(q, "x", 1.5, 0.8, 0, -0.94, v * 1, F.stahl, M.Metal, nil, false, "Detail") end
	zurueck(m)
	W.kasten(q, 0.9, 0.7, lang, 0, -1.72, 0, F.traeger, M.Metal, S.traeger, false, nil, nil, nil, "Detail")
	for _, v in { -1, 1 } do W.kasten(q, 1.3, 1.1, 0.4, 0, -1.5, v * (lang / 2 + 0.2), F.rost, M.CorrodedMetal, nil, false, nil, nil, nil, "Detail") end
	haengen(q, { V(0, -2, -lang * 0.4), V(0, -2, lang * 0.4) })
end
ART.luefter = function(c: CFrame, s: P.Station, m: Model)
	gruppe(m, "Bew")
	tritt(c, s, 0.4, F.blech2, M.Metal, S.blech)
	for i = 0, 1 do W.kasten(c * CFrame.Angles(0, i * PI / 2, 0), 0.7, 0.07, s.b - 0.5, 0, 0.035 + i * 0.035, 0, F.gelb, M.Metal, nil, false, nil, nil, nil, "Detail") end
	W.walze(c, 0.16, 1, 0, 0.1, 0, FARBE[s.ab], M.Neon, nil, false, "PcKante")
	zurueck(m)
	W.walze(c, 0.8, s.b + 0.6, 0, -0.85, 0, F.dunkel, M.Metal, S.maschine, false, "Detail")
	W.walze(c, 1, 1.8, 0, -1.7, 0, F.rost2, M.CorrodedMetal, nil, false, "Fassade")
	haengen(c, { V(-s.b / 2, -1, 0), V(s.b / 2, -1, 0) })
end

-- Ziel: Aussichtsplattform auf der Kranbrücke, im offenen Dachauge
ART.ziel = function(c: CFrame, s: P.Station, m: Model)
	tritt(c, s, 0.6, F.riffel, M.DiamondPlate, S.riffel)
	for _, x in { -1, 1 } do
		W.kasten(c, 0.5, 1, s.l, x * (s.b / 2 + 0.27), -0.4, 0, F.gelb, M.Metal, S.traeger, false, nil, nil, nil, "Detail")
		W.kasten(c, 0.2, 0.2, s.l - 0.6, x * (s.b / 2 - 0.3), 2.6, 0, F.stahl, M.Metal, nil, true, nil, nil, nil, "PcGelaender")
		W.kasten(c, 0.14, 0.14, s.l - 0.6, x * (s.b / 2 - 0.3), 1.4, 0, F.stahl, M.Metal, nil, true, nil, nil, nil, "PcGelaender")
		for _, v in { -1, 0, 1 } do W.kasten(c, 0.24, 2.6, 0.24, x * (s.b / 2 - 0.3), 1.3, v * (s.l / 2 - 0.5), F.traeger, M.Metal, nil, false, nil, nil, nil, "Detail") end
		-- Beine auf die Kranbrücke
		for _, v in { -1, 1 } do W.balken((c * CFrame.new(x * (s.b / 2 - 1), -0.6, v * (s.l / 2 - 1))).Position, (c * CFrame.new(x * 1.6, 73 - s.y, v * 2.6)).Position, 0.7, 0.7, F.traeger, M.Metal, S.traeger, false, "PcStrebe") end
	end
	W.kasten(c, s.b - 0.6, 0.2, 0.2, 0, 2.6, -s.l / 2 + 0.3, F.stahl, M.Metal, nil, true, nil, nil, nil, "PcGelaender")
	W.kasten(c, 5.2, 0.5, 5.2, 0, -6, 0, F.traeger, M.Metal, S.traeger, false, nil, nil, nil, "Fassade")
	for _, v in { -1, 1 } do W.kasten(c, s.b - 1.6, 0.06, 0.3, 0, 0.03, v * (s.l / 2 - 1), F.gold, M.Neon, nil, false, nil, nil, nil, "PcRing") end
	-- Bogen mit dem Wort, das man auf dem ganzen Weg sucht
	for _, x in { -1, 1 } do W.kasten(c, 0.6, 8, 0.6, x * (s.b / 2 - 0.4), 4, -s.l / 2 + 1, F.traeger, M.Metal, S.traeger, false, nil, nil, nil, "Detail") end
	local q = c * CFrame.new(0, 8.6, -s.l / 2 + 1) * CFrame.Angles(0, PI, 0)
	W.kasten(q, s.b + 0.4, 2.8, 0.5, 0, 0, 0.4, F.blech2, M.Metal, S.maschine, false, nil, nil, nil, "Detail")
	local bild = W.kasten(q, s.b - 0.2, 2.3, 0.14, 0, 0, 0.05, F.schwarz, M.SmoothPlastic, nil, false, nil, nil, nil, "PcSchild")
	schrift(flaeche(bild), "ZIEL", 0.06, 0.88, 90, F.gold, true)
	local lampe = W.kugel(c, 0.9, 0, 10.6, -s.l / 2 + 1, F.gold, M.Neon, "PcRing")
	W.licht(lampe, F.gold, 26, 1)
	-- Bank mit Blick nach Norden über die Portale zur Stadt
	W.kasten(c, 1, 0.3, 4, s.b / 2 - 1.6, 1.2, 0, F.holz, M.WoodPlanks, S.holz, true, nil, nil, nil, "PcBank")
	for _, v in { -1, 1 } do W.kasten(c, 0.8, 1.05, 0.3, s.b / 2 - 1.6, 0.52, v * 1.5, F.dunkel, M.Metal, nil, false, nil, nil, nil, "Detail") end
end

-- Ordner „Parcours“ in der Halle: Den sucht der Rechner des Spielers. Die Stationen kommen in Häppchen (Lobby.luau: je Schritt ein Teil des Wegs)
B.TEILE = 6 -- so viele Schritte
function B.bauen(o: Instance, m: Vector3, teil: number)
	mitte = m
	local n = #P.STATIONEN
	for nr = math.floor((teil - 1) * n / B.TEILE) + 1, math.floor(teil * n / B.TEILE) do
		local s = P.STATIONEN[nr]
		local mo = Instance.new("Model")
		mo.Name = "PcStation"
		mo:SetAttribute("Nr", nr)
		W.beginn(mo, m)
		ART[s.art](CFrame.new(m) * P.grund(s), s, mo, W.zufall(nr * 77 + 5))
		mo.Parent = o
	end
end

return B
