--!strict
-- Hallenzier (25.12.): Einrichtung der Lobby-Halle zwischen Portalen, Kojen und Dach. Promenade vor den Fenstern, fünf Winkel unter dem Laufgang (jeder mit
-- eigener Stimmung), Sitzplätze und Spielautomaten oben, dazu alles, was an Wand und Decke hängt: Rohre, Kabelbahnen, Lüfter, Lampen, Banner.
-- Wo man hinkommt, macht Huelle.luau die Teile fest. Maße: shared/Hallenmass.luau.
local RS = game:GetService("ReplicatedStorage")
local Form = require(RS.Shared.Form)
local HM = require(RS.Shared.Hallenmass)
local W = require(script.Parent.Hallenzeug)
local Hallenbau = require(script.Parent.Hallenbau)

local Z = {}
local M = Enum.Material
local V = Vector3.new
local C = Color3.fromRGB
local F, S = W.F, W.S
local PI = math.pi
local kasten, walze, liegend, keil, kugel, rohr = W.kasten, W.walze, W.liegend, W.keil, W.kugel, W.rohr
local GANG = HM.GANG_HOCH
local function welt(grad: number, r: number, y: number): Vector3 return W.mitte + HM.ort(grad, r) + V(0, y, 0) end

-- ---------- Einzelne Dinge ----------
-- Kübel mit Farn, Rohrkolben oder jungem Baum. Die Blätter sind fertige Formen (Form.luau)
local LAUB = { C(74, 116, 58), C(92, 132, 66), C(58, 98, 62), C(112, 140, 72) }
local function kuebel(b: CFrame, art: number, g: number)
	if art == 1 then
		kasten(b, 3.6 * g, 2.4 * g, 3.6 * g, 0, 1.2 * g, 0, F.beton, M.Concrete, S.beton, false, nil, nil, nil, "Topf")
		kasten(b, 3.9 * g, 0.4 * g, 3.9 * g, 0, 2.3 * g, 0, F.beton2, M.Concrete, nil, false, nil, nil, nil, "Topf")
	else
		walze(b, 2.8 * g, 3.2 * g, 0, 1.4 * g, 0, F.rost, M.CorrodedMetal, S.rost, false, "Topf")
		walze(b, 0.3 * g, 3.45 * g, 0, 2.5 * g, 0, F.dunkel, M.Metal, nil, false, "Topf")
	end
	walze(b, 0.3 * g, 2.9 * g, 0, 2.62 * g, 0, C(64, 50, 40), M.Ground, nil, false, "Fassade")
	if art == 1 then
		walze(b, 5 * g, 0.5 * g, 0.1 * g, 4.8 * g, 0, C(96, 74, 54), M.Wood, nil, false, "Stiel")
		W.form(b, "wolke", 5.4 * g, 3.8 * g, 5 * g, 0.2 * g, 8 * g, 0, LAUB[1], "Laub", 0.6)
		W.form(b, "wolke", 4 * g, 3 * g, 3.8 * g, -0.9 * g, 9.6 * g, 0.5 * g, LAUB[2], "Laub", 2.1)
		W.form(b, "wolke", 3.4 * g, 2.6 * g, 3.4 * g, 1.3 * g, 6.6 * g, 0.8 * g, LAUB[3], "Laub", 4)
	else
		for i = 0, 5 do
			local p = W.kasten(b, 4.6 * g, 1.7 * g, 1.9 * g, math.cos(i * PI / 3) * 1.5 * g, (3.7 + (i % 2) * 0.7) * g, math.sin(i * PI / 3) * 1.5 * g, LAUB[1 + i % 4], M.SmoothPlastic, nil, false, nil, -i * PI / 3, 0.5, "Laub")
			Form.netz(p, "blatt")
		end
	end
end
-- Schwere Bank: Bohlen auf Stahlwangen
local function bank(b: CFrame, l: number)
	for i = -1, 1 do kasten(b, l, 0.35, 0.84, 0, 1.75, i * 0.9, W.dunkler(F.holz, 0.08 * (i + 1)), M.WoodPlanks, S.holz, false, nil, nil, nil, "Sitz") end
	kasten(b, l, 1.7, 0.35, 0, 3.1, -1.5, F.holz, M.WoodPlanks, S.holz, false, -0.14, nil, nil, "Lehne")
	for _, s in { -1, 1 } do
		kasten(b, 0.5, 1.6, 2.9, s * (l / 2 - 0.9), 0.8, 0, F.traeger, M.Metal, nil, false, nil, nil, nil, "Bankfuss")
		kasten(b, 0.4, 2.4, 0.5, s * (l / 2 - 0.9), 2.7, -1.66, F.traeger, M.Metal, nil, false, -0.14, nil, nil, "Bankfuss")
	end
end
-- Ledersofa auf Paletten
local function sofa(b: CFrame, l: number, f: Color3)
	kasten(b, l, 0.8, 3.8, 0, 0.4, 0, F.holz, M.WoodPlanks, S.holz, false, nil, nil, nil, "Palette")
	local n = math.floor(l / 3)
	for i = 1, n do kasten(b, (l - 1.6) / n - 0.1, 0.9, 3, -l / 2 + 0.8 + (i - 0.5) * (l - 1.6) / n, 1.3, 0.3, W.dunkler(f, (i % 2) * 0.07), M.Leather, nil, false, nil, nil, nil, "Polster") end
	kasten(b, l, 2.6, 0.9, 0, 2.5, -1.6, f, M.Leather, nil, false, -0.12, nil, nil, "Polster")
	for _, s in { -1, 1 } do kasten(b, 0.85, 1.6, 3.6, s * (l / 2 - 0.4), 1.9, 0, W.dunkler(f, 0.12), M.Leather, nil, false, nil, nil, nil, "Polster") end
end
-- Kabeltrommel als Tisch, darauf Kram
local function trommel(b: CFrame)
	walze(b, 0.3, 4.4, 0, 0.2, 0, F.holz, M.WoodPlanks, S.holz, false, "Tisch")
	walze(b, 1.7, 2.2, 0, 1.2, 0, W.dunkler(F.holz, 0.25), M.WoodPlanks, nil, false, "Tisch")
	walze(b, 0.3, 4.4, 0, 2.15, 0, F.holz, M.WoodPlanks, S.holz, false, "Tisch")
	walze(b, 0.7, 0.5, 0.8, 2.6, 0.5, F.rot, M.Metal)
	walze(b, 0.5, 0.55, -0.7, 2.5, -0.6, F.stahl, M.Metal)
	kasten(b, 1.3, 0.12, 0.9, -0.5, 2.36, 0.8, F.kreide, M.SmoothPlastic, nil, false, nil, 0.5)
end
-- Hängelampe: Seil, Schirm, warme Scheibe
local function haenge(ort: Vector3, seil: number, d: number, f: Color3, weit: number?, hell: number?)
	local b = CFrame.new(ort)
	walze(b, seil, 0.18, 0, seil / 2 + d * 0.3, 0, F.dunkel, M.Metal, nil, false, "Haengeseil")
	W.form(b, "kegel", d, d * 0.42, d, 0, d * 0.12, 0, F.dunkel, "Haengeschirm")
	walze(b, 0.5, d * 0.3, 0, d * 0.32, 0, F.stahl, M.Metal, nil, false, "Haengeschirm")
	local l = walze(b, 0.2, d * 0.72, 0, -d * 0.08, 0, f, M.Neon, nil, false, "Haengelicht")
	if weit then W.licht(l, f, weit, hell or 1) end
end
-- Wandlampe mit Gitterkorb; b: an der Wand, +Z in den Raum
local function korb(b: CFrame, x: number, y: number, z: number, f: Color3, weit: number?, hell: number?)
	kasten(b, 1.7, 2.6, 0.5, x, y, z + 0.2, F.dunkel, M.Metal, nil, false, nil, nil, nil, "Wandlampe")
	local l = kasten(b, 1, 1.8, 0.7, x, y, z + 0.7, f, M.Neon, nil, false, nil, nil, nil, "Wandlampe")
	for i = -1, 1 do kasten(b, 1.5, 0.14, 1.1, x, y + i * 0.65, z + 0.7, F.stahl, M.Metal, nil, false, nil, nil, nil, "Feinheit") end
	if weit then W.licht(l, f, weit, hell or 1) end
end
-- Spielautomat (Lobby oben und Winkel 4). Auf dem Bildschirm glotzt der Endgegner
local function automat(b: CFrame, f: Color3)
	local dunkel = W.dunkler(f, 0.62)
	kasten(b, 3.4, 3.8, 3, 0, 1.9, 0, dunkel, M.Metal, S.blech)
	kasten(b, 3.4, 5, 1.9, 0, 6.2, -0.55, dunkel, M.Metal, S.blech)
	kasten(b, 3.6, 1.1, 2.4, 0, 8.7, -0.2, W.dunkler(f, 0.2), M.Neon)
	kasten(b, 3.3, 0.3, 1.7, 0, 3.95, 0.8, F.dunkel, M.Metal, nil, false, 0.2)
	for _, s in { -1, 1 } do kasten(b, 0.3, 8.8, 3.1, s * 1.75, 4.4, -0.1, F.dunkel, M.Metal) end
	local bild = kasten(b, 2.8, 2.5, 0.1, 0, 6.2, 0.45, C(10, 14, 34), M.SmoothPlastic, nil, false, -0.12)
	bild:SetAttribute("Klang", "automat") -- hört client/Effekthalle.luau
	bild:SetAttribute("KlangFarbe", f)
	for _, s in { -1, 1 } do
		keil(bild.CFrame, 0.06, 0.5, 0.95, s * 0.66, 0.4, 0.06, f, M.Neon, nil, false, nil, s * PI / 2, nil) -- innen tief, außen hoch: Er schaut böse
		keil(bild.CFrame, 0.06, 0.85, 0.4, s * 0.45, -0.5, 0.06, Color3.new(1, 1, 1), M.Neon, nil, false, nil, s * PI / 2, PI, "Feinheit") -- Fangzahn, Spitze unten
	end
	kasten(b, 0.16, 0.7, 0.16, -0.8, 4.4, 0.9, F.stahl, M.Metal)
	kugel(b, 0.42, -0.8, 4.85, 0.9, F.rot, M.SmoothPlastic)
	for i = 0, 2 do walze(b, 0.16, 0.36, 0.3 + i * 0.5, 4.2, 0.9, ({ F.gold, F.cyan, F.magenta })[1 + i], M.Neon) end
end
-- Fass, liegend oder stehend
local function fass(b: CFrame, x: number, z: number, f: Color3)
	walze(b, 3.7, 2.7, x, 1.85, z, f, M.Metal, S.rost, false, "Fass")
	for _, y in { 0.3, 1.85, 3.4 } do walze(b, 0.2, 2.9, x, y, z, W.dunkler(f, 0.35), M.Metal, nil, false, "Fassade") end
end
local function kiste(b: CFrame, x: number, y: number, z: number, g: number, dreh: number, art: number)
	local q = b * CFrame.new(x, y + g / 2, z) * CFrame.Angles(0, dreh, 0)
	if art == 1 then
		kasten(q, g, g, g, 0, 0, 0, F.holz, M.WoodPlanks, S.holz, false, nil, nil, nil, "Kiste")
		for _, s in { -1, 1 } do
			kasten(q, g + 0.14, 0.4, g + 0.14, 0, s * (g / 2 - 0.3), 0, W.dunkler(F.holz, 0.35), M.Wood, nil, false, nil, nil, nil, "Kistenband")
			kasten(q, 0.4, g, g + 0.14, s * (g / 2 - 0.2), 0, 0, W.dunkler(F.holz, 0.35), M.Wood, nil, false, nil, nil, nil, "Kistenband")
		end
	else
		kasten(q, g, g, g, 0, 0, 0, if art == 2 then F.oliv else F.blech2, M.Metal, if art == 2 then S.rost else S.platten, false, nil, nil, nil, "Kiste")
		kasten(q, g + 0.12, g * 0.16, g + 0.12, 0, g * 0.28, 0, F.dunkel, M.Metal, nil, false, nil, nil, nil, "Kistenband")
		kasten(q, g * 0.3, g * 0.14, 0.2, 0, g * 0.12, g / 2 + 0.05, F.gelb, M.Metal, nil, false, nil, nil, nil, "Feinheit")
	end
end

-- ---------- Promenade vor der Fensterfront ----------
function Z.promenade(o: Instance, mitte: Vector3)
	W.beginn(o, mitte)
	-- Bänke mit Blick aufs Landedeck, dazwischen Kübel und kaltes Bodenlicht
	for _, g in { -22, -9.5, 9.5, 22 } do bank(W.platz(g, HM.RADIUS - 12.6), 10) end
	for i, g in { -53, -17, 0, 17, 53 } do
		kuebel(W.platz(g, HM.RADIUS - 9.2), if i % 2 == 0 then 2 else 1, 1.3)
	end
	-- Poller mit Kette vor dem Glas
	for i = 0, 8 do
		local g = -50 + i * 12.5
		local b = W.platz(g, HM.RADIUS - 5)
		walze(b, 3, 0.8, 0, 1.5, 0, F.traeger, M.Metal, nil, false, "Poller")
		walze(b, 0.4, 1.1, 0, 3, 0, F.gelb, M.Metal, nil, false, "Poller")
		if i < 8 then W.kabel(welt(g, HM.RADIUS - 5, 2.7), welt(g + 12.5, HM.RADIUS - 5, 2.7), 1, 3, 0.22, F.dunkel, "Fassade") end
	end
	-- Zwei Fernrohre auf Dreibein
	for _, g in { -5.5, 5.5 } do
		local b = W.platz(g, HM.RADIUS - 8)
		walze(b, 4, 0.7, 0, 2, 0, F.dunkel, M.Metal)
		walze(b, 0.4, 2.4, 0, 0.2, 0, F.traeger, M.Metal)
		W.neu("Detail", W.WALZE, V(4.6, 1.3, 1.3), b * CFrame.new(0, 4.7, -0.3) * CFrame.Angles(0, PI / 2, 0) * CFrame.Angles(0, 0, -0.16), F.gelb, M.Metal, S.rost)
		W.neu("Detail", W.WALZE, V(1, 1.7, 1.7), b * CFrame.new(0, 5.1, -2.5) * CFrame.Angles(0, PI / 2, 0) * CFrame.Angles(0, 0, -0.16), F.dunkel, M.Metal)
	end
	-- Fluter oben an der Stirnwand: kaltes Licht von draußen (vier echte Lampen)
	for _, g in { -45, -15, 15, 45 } do
		local b = W.platz(g, HM.RADIUS - 4)
		kasten(b, 7, 2.2, 1.4, 0, 45.5, 0, F.dunkel, M.Metal, nil, false, 0.5, nil, nil, "Fluter")
		local l = kasten(b, 6.2, 1.5, 0.3, 0, 45, 0.9, F.kalt, M.Neon, nil, false, 0.5, nil, nil, "Fluter")
		W.licht(l, C(186, 220, 255), 60, 1)
	end
	-- Name der Halle auf der Stirnwand über den Fenstern
	local b = W.platz(0, HM.RADIUS - 2.2)
	kasten(b, 43, 8.3, 0.8, 0, 51.6, 0, F.dunkel, M.Metal, S.platten, false, nil, nil, nil, "Namenstafel")
	Z.name(kasten(b, 41, 7.3, 0.2, 0, 51.6, 0.5, F.schwarz, M.Metal, nil, false, nil, nil, nil, "Namenstafel"), Color3.fromRGB(255, 58, 64), 16) -- so breit, dass der Name vom Startplatz aus zwischen den Schildern der Portale steht
	for i = -3, 3 do
		kasten(b, 0.4, 0.4, 2.6, i * 9, 57.6, 1.6, F.traeger, M.Metal)
		kasten(b, 2, 0.8, 1, i * 9, 57.3, 3, F.warm, M.Neon, nil, false, 0.5)
	end
	for _, s in { -1, 1 } do for _, y in { 48, 55.2 } do liegend(b, "z", 0.3, 1.1, s * 20.2, y, 0.7, F.stahl, M.Metal) end end
	-- Schwere Kabelbündel von der Stirnwand zum Druckring
	for i, g in { -40, -20, 20, 40 } do W.kabel(welt(g, HM.RADIUS + 0.4, 52), Z.ring(g * 0.8), 1 + i % 2 * 0.5, 6, 0.7, F.gummi, "Fassade") end
end
-- Hier endet ein Kabel oben: innen am Druckring des Dachs (Hallenbau.dach), nicht in der Luft
function Z.ring(g: number): Vector3 return welt(g, HM.AUGE + 0.5, Hallenbau.dachhoch(HM.AUGE) - 2.4) end
-- Schriftzug „BLECHDUELL“ auf einer Fläche, die mit +Z in die Halle zeigt
function Z.name(p: Part, f: Color3, px: number)
	local s = Instance.new("SurfaceGui")
	s.AutoLocalize = false
	s.Face = Enum.NormalId.Back
	s.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	s.PixelsPerStud = px
	s.LightInfluence = 0.35
	s.Brightness = 1.3
	s.Parent = p
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position, l.Size = UDim2.fromScale(0.02, 0.04), UDim2.fromScale(0.96, 0.92)
	l.Font = Enum.Font.GothamBlack
	l.TextScaled = true
	l.TextColor3 = f
	l.Text = "BLECHDUELL"
	l.Parent = s
end

-- ---------- Fünf Winkel unter dem Laufgang ----------
-- b: Rückwand am Boden (2,5 Studs vor der Hallenwand), +Z zeigt zur Halle; frei sind rund 20 mal 14 Studs
local function winkelwand(b: CFrame, f: Color3, stoff: string)
	kasten(b, 21, 10, 0.5, 0, 14, -0.2, f, M.Metal, stoff)
	for _, s in { -1, 1 } do kasten(b, 0.9, 18, 1.2, s * 10.4, 9.2, 0, F.traeger, M.Metal, S.traeger) end
	-- Rohre unter der Decke
	for i = 0, 2 do liegend(b, "x", 21, 0.8 + (i % 2) * 0.5, 0, 17.4 - i * 0.3, 1.4 + i * 1.7, ({ F.rost2, F.stahl, F.blech2 })[1 + i], M.Metal, nil, false, "Fassade") end
end
local WINKEL: { (b: CFrame, leben: Instance) -> () } = {
	-- 1 · Sofaecke im warmen Licht
	function(b)
		winkelwand(b, F.oliv, S.rost)
		sofa(b * CFrame.new(-1, 0, 2.6), 11, F.leder)
		sofa(b * CFrame.new(7.6, 0, 8) * CFrame.Angles(0, -PI / 2, 0), 7, W.dunkler(F.leder, 0.2))
		trommel(b * CFrame.new(0.4, 0, 7.6))
		kuebel(b * CFrame.new(-8.2, 0, 4), 2, 1.1)
		local t = kasten(b, 8, 7, 0.1, -1, 13.4, 0.15, F.dunkel, M.Leather)
		t.Transparency = 1
		t:SetAttribute("Wappen", "Wolf eis 0 hinten")
		haenge((b * CFrame.new(0.4, 11.4, 7.6)).Position, 6, 4, F.warm, 26, 1.2)
	end,
	-- 2 · Kraftwerk: Kessel, Ventile, zwei pumpende Kolben
	function(b, leben)
		winkelwand(b, F.blech2, S.platten)
		liegend(b, "x", 13, 6.6, -1.4, 5.2, 4.4, F.rost, M.CorrodedMetal, S.rost, false, "Kessel")
		for i = 0, 3 do liegend(b, "x", 0.6, 7, -6.6 + i * 3.6, 5.2, 4.4, F.dunkel, M.Metal, nil, false, "Kessel") end
		for _, x in { -5, 2.4 } do kasten(b, 1.6, 2.4, 6, x, 1.2, 4.4, F.traeger, M.Metal, S.traeger) end
		liegend(b, "z", 0.5, 3, -1.4, 5.4, 7.8, F.glut, M.Neon)
		for i = -1, 1 do kasten(b, 3.4, 0.3, 0.4, -1.4, 5.4 + i * 0.85, 8.1, F.dunkel, M.Metal) end
		walze(b, 10, 1.7, -5.8, 12.6, 4.4, F.stahl, M.Metal)
		walze(b, 9, 1.2, 1, 12.6, 4.4, F.rost2, M.Metal)
		-- Schaltpult mit Anzeigen
		kasten(b, 4.6, 4, 2.6, 7.6, 2, 5, F.blech2, M.Metal, S.maschine)
		kasten(b, 4.8, 0.3, 3, 7.6, 4.2, 5.2, F.dunkel, M.Metal, nil, false, 0.3)
		for i = 0, 5 do kasten(b, 0.4, 0.3, 0.4, 6.1 + (i % 3) * 1.4, 4.5 - (i // 3) * 0.3, 5 + (i // 3) * 0.9, ({ F.gruen, F.warm, F.alarm })[1 + i % 3], M.Neon, nil, false, 0.3) end
		for i = 0, 2 do
			liegend(b, "z", 0.4, 1.7, 6 + i * 2, 8.6 + (i % 2), 0.4, F.kreide, M.SmoothPlastic)
			kasten(b, 0.14, 0.7, 0.1, 6 + i * 2, 8.8 + (i % 2), 0.66, F.rot, M.SmoothPlastic, nil, false, nil, nil, 0.7 - i * 0.8)
		end
		local alt = W.ziel()
		for i = 0, 1 do
			W.beginn(W.lebend(leben, "kolben", 1.6 + i * 0.35), W.mitte)
			walze(b, 4, 0.9, -8.6, 7 + i, 7.4 - i * 3.4, F.stahl, M.Metal)
			walze(b, 1, 2, -8.6, 9.4 + i, 7.4 - i * 3.4, F.gelb, M.Metal)
			W.beginn(alt, W.mitte)
			walze(b, 5, 2, -8.6, 2.5, 7.4 - i * 3.4, F.blech2, M.Metal, S.maschine)
		end
		korb(b, 1, 11.4, 6, F.glut, 28, 1.3)
	end,
	-- 3 · Süden: Schrottkunst. Ein Drachenschädel aus Karosserieblech, davor Bänke
	function(b)
		winkelwand(b, F.dunkel, S.blech)
		local d = b * CFrame.new(0, 9.6, 3.2)
		kasten(d, 5.4, 4, 6.4, 0, 0, 0, F.rost, M.CorrodedMetal, S.rost, false, 0.2)
		keil(d, 4.6, 3, 5.4, 0, -0.9, 5.2, F.rost, M.CorrodedMetal, S.rost, false, 0.2, PI)
		keil(d, 4, 1.3, 5.6, 0, -4, 4.6, F.rost2, M.CorrodedMetal, S.rost, false, 0.5, PI)
		for _, s in { -1, 1 } do
			keil(d, 1.3, 1.6, 6.4, s * 2.6, 2.6, -2.6, F.stahl, M.Metal, nil, false, 0.5, s * 0.35)
			keil(d, 1, 1.2, 4.4, s * 3.6, 0.4, -3, F.stahl, M.Metal, nil, false, 0.2, s * 0.7)
			kasten(d, 1.6, 0.7, 0.5, s * 1.6, 1, 3.4, F.glut, M.Neon, nil, false, 0.2, s * 0.35, s * -0.4)
			kasten(d, 2.4, 0.9, 2.2, s * 1.6, 1.8, 3, F.blech2, M.Metal, S.maschine, false, 0.3, s * 0.35, s * -0.4)
			for i = 0, 3 do
				keil(d, 0.45, 1.5, 0.6, s * (1.9 - i * 0.12), -2.6 - i * 0.25, 3.4 + i * 1.3, F.kreide, M.Metal, nil, false, PI, 0)
				if i < 3 then keil(d, 0.4, 1.1, 0.5, s * (1.7 - i * 0.12), -3.2 - i * 0.55, 3 + i * 1.2, F.kreide, M.Metal, nil, false, 0, 0) end
			end
		end
		for i = 0, 4 do keil(d, 0.8, 1.5 + (i % 2) * 0.6, 1.8, 0, 2.6 - i * 0.05, 2 - i * 1.5, F.stahl, M.Metal, nil, false, 0.2, 0) end
		for i = 0, 3 do liegend(d, "z", 1.3, 3.4 - i * 0.3, 0, -0.6 - i * 0.2, -3.6 - i * 1.1, if i % 2 == 0 then F.dunkel else F.rost2, M.Metal, S.maschine) end
		-- Ständer aus Trägern auf einer Betonplatte
		kasten(b, 1.2, 7, 1.2, 0, 3.5, 2.4, F.traeger, M.Metal, S.traeger)
		kasten(b, 6, 0.6, 5, 0, 0.3, 3, F.beton2, M.Concrete, S.beton)
		for _, s in { -1, 1 } do
			bank(b * CFrame.new(s * 7.6, 0, 7.4) * CFrame.Angles(0, s * -PI / 2, 0), 7)
			fass(b, s * 8.4, 1.8, if s > 0 then F.rot else F.blau)
			korb(b, s * 6.4, 12.6, 0.2, F.warm)
		end
		local l = kasten(b, 1.6, 0.5, 1.6, 0, 0.8, 7.4, F.glut, M.Neon, nil, false, 0.4)
		W.licht(l, F.glut, 24, 1.6)
	end,
	-- 4 · Spielhalle: drei Automaten im Neonlicht
	function(b)
		winkelwand(b, C(70, 58, 84), S.blech)
		for i, f in { F.magenta, F.cyan, F.gold } do automat(b * CFrame.new(-6.4 + i * 4.1 - 1.2, 0, 2.4), f) end
		for i = 0, 1 do kiste(b, -8.6 + i * 1.7, 0, 5.4 + i * 1.4, 2 - i * 0.5, 0.3 + i * 0.9, 2 + i) end -- zwei Blechkisten an der Seite, die Automaten bleiben frei
		-- Akku-Automat: neun Ladezellen hinter der Scheibe
		kasten(b, 4, 8.4, 3, 7.8, 4.2, 2, F.rot, M.Metal, S.rost)
		kasten(b, 2.6, 5, 0.2, 7.4, 5.2, 3.5, C(30, 40, 60), M.SmoothPlastic)
		for i = 0, 8 do kasten(b, 0.5, 1.05, 0.2, 6.65 + (i % 3) * 0.75, 3.7 + (i // 3) * 1.5, 3.6, if (i * 2) % 3 == 0 then F.gold else F.gruen, M.Neon, nil, false, nil, nil, nil, "Feinheit") end
		kasten(b, 2.6, 0.9, 0.3, 7.4, 1.6, 3.5, F.schwarz, M.Metal)
		local l = kasten(b, 14, 0.4, 0.4, -1.4, 11.4, 0.4, F.magenta, M.Neon)
		W.licht(l, F.magenta, 26, 1.1)
	end,
	-- 5 · Ersatzteillager: Arme und Köpfe an Haken, Kisten, Werkbank
	function(b)
		winkelwand(b, F.blech, S.platten)
		liegend(b, "x", 18, 0.5, 0, 14.4, 5.2, F.stahl, M.Metal)
		for _, s in { -1, 1 } do rohr((b * CFrame.new(s * 8, 14.4, 5.2)).Position, (b * CFrame.new(s * 8, 18.6, 5.2)).Position, 0.3, F.stahl, M.Metal) end
		for i = 0, 5 do
			local f = ({ F.rot, F.blau, F.gelb, F.oliv, F.stahl, F.rost })[1 + i]
			local a = b * CFrame.new(-7 + i * 2.8, 13.4, 5.2) * CFrame.Angles(0, i * 0.7, math.sin(i * 2) * 0.08)
			walze(a, 1.4, 0.2, 0, 0.4, 0, F.stahl, M.Metal)
			if i % 3 == 2 then
				kasten(a, 1.8, 1.7, 1.8, 0, -1.2, 0, f, M.Metal, S.rost)
				kasten(a, 1.4, 0.4, 0.2, 0, -1.1, 0.95, F.schwarz, M.SmoothPlastic)
				kasten(a, 0.4, 0.2, 0.1, 0.3, -1.1, 1.06, F.alarm, M.Neon)
			else
				kugel(a, 1.4, 0, -0.8, 0, F.stahl, M.Metal)
				kasten(a, 1.1, 2, 1.1, 0, -2.2, 0, f, M.Metal, S.rost)
				liegend(a, "x", 1.4, 1, 0, -3.4, 0, F.dunkel, M.Metal)
				kasten(a, 0.9, 1.8, 0.9, 0, -4.6, 0.2, f, M.Metal, S.rost, false, -0.2)
				for q = -1, 1 do kasten(a, 0.24, 0.8, 0.3, q * 0.3, -5.9, 0.5, F.stahl, M.Metal, nil, false, -0.2) end
			end
		end
		kasten(b, 12, 0.5, 3.4, -2.4, 3.6, 2.2, F.holz, M.WoodPlanks, S.holz)
		for _, x in { -7.6, 2.8 } do kasten(b, 1, 3.4, 3, x, 1.7, 2.2, F.traeger, M.Metal, S.traeger) end
		for i = 0, 3 do kasten(b, 1.6, 0.5 + (i % 2) * 0.5, 1.2, -6.4 + i * 2.6, 4.2, 2.2, ({ F.rot, F.stahl, F.oliv, F.gelb })[1 + i], M.Metal, nil, false, nil, i * 0.6) end
		kiste(b, 5.8, 0, 2, 3.5, 0.1, 2)
		kiste(b, 5.7, 3.5, 2.2, 3, -0.3, 1)
		kiste(b, 7.8, 0, 7.6, 3, 0.4, 3)
		haenge((b * CFrame.new(-2, 11, 8.4)).Position, 7, 3.6, F.kalt, 26, 1.1)
	end,
}
Z.WINKEL = { 125, 151, 180, 209, 235 }
function Z.winkel(o: Instance, mitte: Vector3, leben: Instance)
	for i, g in Z.WINKEL do
		W.beginn(o, mitte)
		WINKEL[i](W.platz(g, HM.RADIUS - 2.5), leben)
	end
	W.ausduennen(o, 2)
end

-- ---------- Laufgang oben ----------
function Z.oben(o: Instance, mitte: Vector3)
	W.beginn(o, mitte)
	local function platz(g: number, r: number): CFrame return W.platz(g, r) * CFrame.new(0, GANG + 0.04, 0) end
	-- Sitzgruppen, Automaten, Kübel
	for i, g in { 125, 235 } do
		sofa(platz(g, HM.RADIUS - 3.6), 10, if i == 1 then W.dunkler(F.blau, 0.1) else F.leder)
		trommel(platz(g + 0.6, HM.RADIUS - 9.2))
	end
	for i, g in { 172.4, 175, 177.6, 182.4, 185, 187.6 } do automat(platz(g, HM.RADIUS - 3.6), ({ F.magenta, F.cyan, F.gold, F.gruen, F.magenta, F.alarm })[i]) end
	for i, g in { 107, 118, 132.5, 148, 163, 197, 212, 227.5, 242, 253 } do kuebel(platz(g, HM.RADIUS - 4), 1 + i % 2, 1.15) end
	for i, g in { 140, 156, 204, 220 } do bank(platz(g, HM.RADIUS - 3.8), 9) end
	-- Blumenkästen außen am Geländer: Grün quillt darüber, Ranken hängen herunter und werden nach unten schmaler
	for i, g in { 108, 117, 143, 160, 199, 215, 243, 252 } do
		local b = W.platz(g, HM.GANG_INNEN - 0.75)
		kasten(b, 7, 1.1, 1.2, 0, GANG + 1.3, 0, F.rost2, M.CorrodedMetal, S.rost, false, nil, nil, nil, "Laubkasten")
		for k = 0, 1 do W.form(b, "wolke", 4, 1.5, 1.2, k * 3.1 - 1.5, GANG + 2.1 + (i + k) % 2 * 0.2, 0.25, LAUB[1 + (i + k) % 4], "Laub", k * PI) end
		for k = 0, 2 do
			local x, lang = k * 2.3 - 2.4 + (i % 3) * 0.2, 1.5 + ((i * 3 + k * 5) % 4) * 0.4
			for q = 0, 1 do W.form(b, "wolke", 1.5 - q * 0.6, lang * (1 - q * 0.2), 0.8 - q * 0.25, x + q * 0.2, GANG + 1.5 - q * lang * 0.75 - lang * 0.2, 0.95, LAUB[1 + (i + k * 3 + q) % 4], "Feinheit", k + q) end
		end
	end
	-- Leuchten an der Wand (zwei echte)
	for i, g in { 111, 137, 163, 197, 223, 249 } do korb(W.platz(g, HM.RADIUS), 0, GANG + 9, 0, F.warm, if i == 2 or i == 5 then 50 else nil, 1.2) end
end

-- ---------- Wand und Decke ----------
local BESTIEN = { { 93, "Haimaul eis 90" }, { 113, "Kobra gift 0" }, { 147, "Drache rot -90" }, { 213, "Skorpion gift 0" }, { 247, "Oni rot 0" }, { 267, "Wolf eis 0" } }
function Z.wand(o: Instance, mitte: Vector3, leben: Instance)
	W.beginn(o, mitte)
	local R = HM.RADIUS
	for i = 6, 30 do
		local g = i * HM.FELD
		if Hallenbau.fenster(g) then continue end
		local b = W.platz(g, R)
		local l = Hallenbau.sehne(R - 1.4, HM.FELD)
		-- Rohrbahn: zwei dicke Rohre mit Schellen, darunter die Kabelpritsche
		liegend(b, "x", l, 1.9, 0, 40.6, 1.3, if i % 4 == 0 then F.stahl else F.rost2, M.Metal, if i % 4 == 0 then nil else S.rost, false, "Fassade")
		liegend(b, "x", l, 1.1, 0, 38.7, 1, F.blech2, M.Metal, nil, false, "Feinheit")
		kasten(b, l, 0.3, 2, 0, 36.8, 1.1, F.dunkel, M.Metal, nil, false, nil, nil, nil, "Fassade")
		for k = 0, 1 do liegend(b, "x", l, 0.5, 0, 37.15, 0.6 + k * 0.8, ({ F.gummi, F.rot })[1 + k], M.Rubber, nil, false, "Feinheit") end
		kasten(b, 0.7, 5.6, 0.5, -l / 4, 39.3, 2.2, F.dunkel, M.Metal, nil, false, nil, nil, nil, "Feinheit")
		if i % 3 == 0 then
			walze(b, 14, 1.3, 5, 47.6, 1.1, F.rost2, M.Metal, S.rost, false, "Fassade")
			W.neu("Rad", W.WALZE, V(0.4, 2.6, 2.6), b * CFrame.new(5, 44.6, 2.2) * CFrame.Angles(0, PI / 2, 0), F.rot, M.Metal)
		elseif i % 3 == 1 then
			kasten(b, 5, 6, 1.4, 3.6, 50.6, 0.5, F.blech2, M.Metal, S.platten, false, nil, nil, nil, "Fassade")
			kasten(b, 0.5, 0.5, 0.2, 2.2, 52.4, 1.3, F.alarm, M.Neon, nil, false, nil, nil, nil, "Feinheit")
		end
	end
	-- Banner mit den Bestien: schwere Planen an Ketten. Das Bild malt jeder Rechner selbst (client/Wappen.luau)
	for i, q in BESTIEN do
		local oben = 32.6
		local b = W.platz(q[1] :: number, R - 2.4) * CFrame.new(0, oben, 0) * CFrame.Angles(0, PI, 0) -- −Z zeigt zur Halle
		kasten(b, 10, 7.6, 0.35, 0, 0, 0, ({ C(38, 52, 66), C(46, 56, 40), C(78, 34, 30) })[1 + i % 3], M.Leather, nil, false, nil, nil, nil, "Banner"):SetAttribute("Wappen", q[2])
		kasten(b, 10.8, 0.6, 0.7, 0, 4, 0, F.stahl, M.Metal, nil, false, nil, nil, nil, "Fassade")
		kasten(b, 10.2, 0.5, 0.5, 0, -3.9, 0, F.dunkel, M.Metal, nil, false, nil, nil, nil, "Fassade")
	end
	-- Vier große Lüfter in der Wand (man hört sie bis auf den Laufgang) über dem Laufgang; das Rad dreht jeder Rechner selbst („rad“)
	for i, g in { 90, 130, 230, 270 } do
		local b = W.platz(g, R + 0.2)
		liegend(b, "z", 1.4, 13, 0, 50.4, 0.6, F.dunkel, M.Metal, S.maschine, false, "Luefter"):SetAttribute("Klang", "luefter") -- hört client/Effekthalle.luau
		liegend(b, "z", 1.5, 11, 0, 50.4, 0.7, C(150, 176, 198), M.Neon, nil, false, "Luefter")
		local alt = W.ziel()
		W.beginn(W.lebend(leben, "rad", if i % 2 == 0 then 0.9 else -0.7), W.mitte)
		liegend(b, "z", 1, 2.4, 0, 50.4, 2, F.stahl, M.Metal)
		for k = 0, 4 do
			local w = k * 2 * PI / 5
			W.neu("Fassade", nil, V(2.6, 4.4, 0.3), b * CFrame.new(0, 50.4, 1.8) * CFrame.Angles(0, 0, w) * CFrame.new(0, 3.1, 0) * CFrame.Angles(0, 0.45, 0), F.dunkel, M.Metal)
		end
		W.beginn(alt, W.mitte)
		for k = 0, 1 do kasten(b, 12.6, 0.5, 0.4, 0, 50.4, 2.8, F.traeger, M.Metal, nil, false, nil, nil, k * PI / 2, "Fassade") end
	end
	-- Sechs schwere Hallenlampen über dem Weg zu den Geräten und Portalen
	for i, q in { { 34, -98 }, { 80, 8 }, { 40, 72 }, { -40, 72 }, { -80, 8 }, { -34, -98 } } do
		local g, r = HM.richtung(q[1], q[2])
		haenge(welt(g, r, 36), Hallenbau.dachhoch(r) - 38.6, 8, F.warm, 60, if i == 1 or i == 6 then 1 else 1.35)
	end
	-- Kabelbündel vom Kran zu den Wänden
	for i, g in { 75, 115, 160, 200, 245, 285 } do W.kabel(Z.ring(g), welt(g + 4, HM.RADIUS + 0.4, if i == 1 or i == 6 then 52 else 42), if i == 1 or i == 6 then 2 else 6 + (i % 3) * 2, 6, 0.6 + (i % 2) * 0.3, F.gummi, "Fassade") end
end

-- Kisten, Fässer und Kübel an den Rändern: neben Werkstatt, Ersatzteil-Theke und Treppen
function Z.rand(o: Instance, mitte: Vector3)
	W.beginn(o, mitte)
	for _, s in { -1, 1 } do
		local b = W.platz(s * 58.5, HM.RADIUS - 7)
		kiste(b, -s * 1, 0, 0, 4.4, 0.08, 1)
		kiste(b, -s * 0.6, 4.4, 0.2, 3.2, 0.5, 3)
		kiste(b, s * 3.8, 0, 0.8, 3.6, -0.25, 2)
		fass(b, -s * 4.8, 1.6, if s > 0 then F.blau else F.rot)
		fass(b, -s * 5.2, -1.6, F.gelb)
		kuebel(W.platz(s * 80.6, HM.RADIUS - 5), 1, 1.35)
	end
	-- Gleiswagen: im Osten mit einem Ersatzkopf, im Westen mit Schrott
	for _, s in { -1, 1 } do
		local b = Hallenbau.gleis(s) * CFrame.new(0, 0, if s > 0 then -35 else -38) -- vor dem Tor
		kasten(b, 6.4, 0.7, 9, 0, 1.8, 0, F.gelb, M.Metal, S.rost, false, nil, nil, nil, "Wagen")
		kasten(b, 5.6, 0.7, 8.4, 0, 1.2, 0, F.dunkel, M.Metal, nil, false, nil, nil, nil, "Wagen")
		for _, x in { -2.6, 2.6 } do for _, z in { -3, 3 } do liegend(b, "x", 0.6, 1.7, x, 0.95, z, F.stahl, M.Metal, nil, false, "Rad") end end
		if s > 0 then
			kasten(b, 4.6, 3.6, 4.6, 0, 4, 0, F.oliv, M.Metal, S.rost)
			keil(b, 4.6, 1.2, 4.6, 0, 6.4, 0, W.dunkler(F.oliv, 0.3), M.Metal, nil, false, 0, PI)
			kasten(b, 3.8, 1, 0.5, 0, 4.5, 2.3, F.schwarz, M.Metal)
			for _, q in { -1, 1 } do
				kasten(b, 1, 0.4, 0.2, q * 0.95, 4.5, 2.6, F.dunkel, M.Metal, nil, false, nil, nil, q * 0.2)
				kasten(b, 0.7, 3, 3.2, q * 2.6, 3.6, 0.3, F.blech2, M.Metal, S.maschine)
			end
		else
			kasten(b, 3, 2.4, 3.4, -1, 3.3, -1.8, F.rost, M.CorrodedMetal, S.rost, false, 0.2, 0.4)
			walze(b, 3.4, 2, 1.4, 3.8, 0.4, F.blau, M.Metal, S.rost)
			kasten(b, 2.4, 0.4, 4.6, -0.8, 3, 2, F.blech2, M.Metal, S.platten, false, 0.3, -0.5, 0.2)
			W.neu("Rad", W.WALZE, V(0.8, 3.4, 3.4), b * CFrame.new(0.4, 3, 3) * CFrame.Angles(0.5, 0.6, 1.2), F.gummi, M.Rubber)
		end
	end
	-- Leitkegel und Absperrung an der Baustelle des Kolosses
	for i, g in { 62, 78, 282, 298 } do
		local b = HM.platz(mitte + HM.KOLOSS, g, 20.4)
		kasten(b, 1.5, 0.2, 1.5, 0, 0.1, 0, F.dunkel, M.Rubber)
		W.form(b, "kegel", 1.2, 2.2, 1.2, 0, 1.3, 0, C(226, 92, 34), "Kegel")
		if i % 2 == 1 then walze(b, 0.4, 0.8, 0, 1.5, 0, F.kreide, M.SmoothPlastic, nil, false, "Feinheit") end
	end
end

return Z
