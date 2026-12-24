--!strict
-- Fassaden (seit R-2.6): Schmuck für die großen Wandflächen der Karten – Fabrikfenster, Rolltore, Luftschleusen, Eisblöcke, Leuchtschilder … und seit dem
-- 24.12. statt Nummern, Zielscheiben und Rauten: Dämonenfratzen, Panzerplatten mit Krallenhieb, Haigebiss, Harpunen, Skorpion, Stachelschild.
-- Gerufen von Detail.luau. Die Teile selbst sind Zierde (kein Stoß, keine Kugel). Die meisten Bilder sind höchstens 0,6 Studs tief: Daran bleibt niemand
-- hängen, und die Wand dahinter fängt die Kugel. Was weiter vorsteht (höchstens 1,3 Studs: Vordächer, Automaten, Kästen), macht Huelle.luau danach fest.
-- Jedes Bild bekommt die Mitte seines Wandstücks: b steht am Boden, +Z zeigt aus der Wand heraus; h ist die Höhe der Wand.
-- Was flach auf der Wand liegt, beginnt bei 0,5 Studs: Darunter liegen schon Leisten und Platten aus Weltding.wandseite (bis 0,45).
local HU = require(script.Parent.Huelle)
local FA = {}

local PI = math.pi
local M = Enum.Material
local c = Color3.fromRGB
type Zufall = () -> number
type Bau = (name: string, form: Enum.PartType?, size: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material, eltern: Instance?) -> Part
type Bild = { f: (b: CFrame, h: number, z: Zufall) -> (), breit: number, hoch: number, boden: boolean?, ganz: boolean?, schrift: boolean?, tief: number?, sprueh: boolean?, oben: boolean? }

FA.SCHILDER = 7 -- so viele Schriften je Karte (jede ist eine eigene Fläche für den Bildschirm)

local bau: Bau = nil :: any
local akzent = Color3.new(1, 1, 1)
local schilder = 0
local gesprueht = 0
local voll = true -- mit allen Feinheiten. Stehen auf einer Karte sehr viele große Wände, bekommen nur die größten diese, die übrigen ein einfacheres Bild (siehe FA.bauen)

-- Platte auf der Wand: Breite, Höhe, Ort, von Tiefe v bis Tiefe n
local function pl(b: CFrame, sx: number, sy: number, x: number, y: number, v: number, n: number, f: Color3, m: Enum.Material, rz: number?): Part
	return bau("Fassade", nil, Vector3.new(sx, sy, n - v), b * CFrame.new(x, y, (v + n) / 2) * CFrame.Angles(0, 0, rz or 0), f, m)
end
-- Scheibe, die aus der Wand schaut
local function rund(b: CFrame, d: number, x: number, y: number, v: number, n: number, f: Color3, m: Enum.Material): Part
	return bau("Fassade", Enum.PartType.Cylinder, Vector3.new(n - v, d, d), b * CFrame.new(x, y, (v + n) / 2) * CFrame.Angles(0, PI / 2, 0), f, m)
end
-- stehendes und liegendes Rohr vor der Wand
local function rohr(b: CFrame, l: number, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material): Part
	return bau("Fassade", Enum.PartType.Cylinder, Vector3.new(l, d, d), b * CFrame.new(x, y, z) * CFrame.Angles(0, 0, PI / 2), f, m)
end
local function quer(b: CFrame, l: number, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material): Part
	return bau("Fassade", Enum.PartType.Cylinder, Vector3.new(l, d, d), b * CFrame.new(x, y, z), f, m)
end
local function ball(b: CFrame, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material): Part
	return bau("Fassade", Enum.PartType.Ball, Vector3.new(d, d, d), b * CFrame.new(x, y, z), f, m)
end
local function wahl(l: { any }, z: Zufall): any
	return l[1 + math.floor(z() * #l) % #l]
end
-- Dreieck mit rechtem Winkel, flach auf der Wand, von Tiefe v bis n: Der Winkel sitzt in (x, y), ein Schenkel zeigt l weit in Richtung w, der andere q weit nach links davon (q < 0: nach rechts)
local function eck(b: CFrame, x: number, y: number, w: number, l: number, q: number, v: number, n: number, f: Color3, m: Enum.Material): Part
	local a, s = Vector3.new(math.cos(w), math.sin(w), 0), if q < 0 then -1 else 1
	local e = Vector3.new(-a.Y * s, a.X * s, 0)
	return bau("Fassade", Enum.PartType.Wedge, Vector3.new(n - v, math.abs(q), l), b * CFrame.fromMatrix(Vector3.new(x, y, (v + n) / 2) + a * (l / 2) + e * (math.abs(q) / 2), a:Cross(e), e, -a), f, m)
end
-- Spitze mit zwei gleichen Seiten: Fuß (d breit) bei (x, y), l lang in Richtung w
local function spitze(b: CFrame, x: number, y: number, w: number, l: number, d: number, v: number, n: number, f: Color3, m: Enum.Material)
	for _, s in { -1, 1 } do eck(b, x, y, w, l, s * d / 2, v, n, f, m) end
end
-- Krallenhieb: breit hineingeschlagen, läuft in Richtung w spitz aus; an einer Seite steht die frische, helle Kante
local function hieb(b: CFrame, x: number, y: number, w: number, l: number, d: number, v: number, tief: Color3, kante: Color3, glut: boolean?)
	local qx, qy = x - math.cos(w) * l * 0.2, y - math.sin(w) * l * 0.2
	eck(b, qx, qy, w, l * 0.7, d, v - 0.1, v + 0.03, tief, if glut then M.Neon else M.SmoothPlastic)
	if voll then eck(b, qx, qy, w + PI, l * 0.3, -d, v - 0.1, v + 0.03, tief, if glut then M.Neon else M.SmoothPlastic) end
	eck(b, qx, qy, w, l * 0.66, -d * 0.45, v - 0.1, v + 0.07, kante, M.Metal)
end
-- Große Leuchtschrift auf der Wand (nur Namen, die in jeder Sprache gleich sind), leicht schief wie von Hand montiert
local function schrift(b: CFrame, text: string, sx: number, sy: number, y: number, tief: number, f: Color3, hell: boolean?)
	if schilder >= FA.SCHILDER then return end
	schilder += 1
	local p = bau("Fassade", nil, Vector3.new(sx, sy, 0.05), b * CFrame.new(0, y, tief) * CFrame.Angles(0, 0, 0.035), f, M.SmoothPlastic)
	p.Transparency = 1
	local g = Instance.new("SurfaceGui")
	g.AutoLocalize = false
	g.Name = "Wandschrift"
	g.Face = Enum.NormalId.Back -- +Z zeigt aus der Wand
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 24
	g.MaxDistance = 130
	g.LightInfluence = if hell then 0 else 1
	g.Brightness = if hell then 2.2 else 1
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position, t.Size = UDim2.fromScale(0.06, 0.06), UDim2.fromScale(0.88, 0.88) -- die schrägen Buchstaben ragen über ihr Feld hinaus
	t.Font = Enum.Font.Bangers
	t.Text = text
	t.TextScaled = true
	t.TextColor3 = f
	t.TextTransparency = if hell then 0 else 0.12
	t:SetAttribute("Fest", true) -- nie übersetzen
	local rand = Instance.new("UIStroke")
	rand.Thickness = 5
	rand.Color = f:Lerp(Color3.new(0, 0, 0), 0.86)
	rand.Parent = t
	t.Parent = g
	g.Parent = p
end

local STAHL, DUNKEL, HELL = c(112, 120, 136), c(36, 40, 50), c(196, 202, 212)
local WARM, ROT = c(226, 160, 84), c(196, 52, 44)
local HOLZ, HOLZ2, GOLD = c(120, 80, 50), c(86, 58, 40), c(228, 176, 62)
local STEIN, STEIN2, SCHNEE = c(196, 186, 156), c(120, 114, 96), c(240, 246, 252)
local GLUT, TUERKIS, SAND = c(255, 112, 28), c(40, 150, 158), c(224, 188, 134)

-- ---------- in mehreren Welten ----------
-- Dämonenfratze: kantiger Schädel mit Hörnern, bösen Augen und Reißzähnen (Tempel: Stein, Lavagrube: Basalt mit Glut im Rachen, Kirschgarten: Oni-Maske). g: so breit ist das Gesicht
type Fratze = { haut: Color3, horn: Color3, zahn: Color3, auge: Color3, maul: Color3, stoff: Enum.Material, glut: boolean? }
local function daemon(b: CFrame, y: number, g: number, o: Fratze)
	local dunkel, hell = o.haut:Lerp(c(10, 8, 10), 0.55), o.haut:Lerp(Color3.new(1, 1, 1), 0.14)
	pl(b, g * 0.62, g * 0.46, 0, y + g * 0.11, 0, 0.5, o.haut, o.stoff) -- Stirn
	pl(b, g * 0.42, g * 0.42, 0, y - g * 0.33, 0, 0.5, o.haut:Lerp(dunkel, 0.25), o.stoff) -- Kiefer
	if voll then pl(b, g * 0.1, g * 0.36, 0, y + g * 0.04, 0.4, 0.6, hell, o.stoff) end -- Nasenrücken
	pl(b, g * 0.4, g * 0.24, 0, y - g * 0.31, 0.4, 0.54, o.maul, if o.glut then M.Neon else M.SmoothPlastic) -- Rachen
	for _, s in { -1, 1 } do
		local aus = if s > 0 then 0 else PI -- nach außen
		if voll then eck(b, s * g * 0.31, y + g * 0.34, aus, g * 0.15, -s * g * 0.5, 0, 0.48, o.haut, o.stoff) end -- Schläfe
		eck(b, s * g * 0.21, y - g * 0.12, aus, g * 0.2, -s * g * 0.4, 0, 0.52, hell, o.stoff) -- Wange
		local hx, hy = if voll then 0.53 else 0.36, if voll then 0.4 else 0.33
		if voll then pl(b, g * 0.3, g * 0.15, s * g * 0.36, y + g * 0.37, 0, 0.46, o.horn:Lerp(dunkel, 0.35), o.stoff, s * 0.5) end -- das Horn: erst hinaus …
		eck(b, s * g * hx, y + g * hy, PI / 2 - s * (if voll then 0.12 else 0.4), g * 0.44, s * g * 0.14, 0, 0.44, o.horn, o.stoff) -- … dann hinauf
		pl(b, g * 0.36, g * 0.09, s * g * 0.2, y + g * 0.17, 0.4, 0.59, dunkel, o.stoff, s * 0.44) -- Braue, böse nach innen geneigt
		eck(b, s * g * 0.07, y + g * 0.07, if s > 0 then 0.44 else PI - 0.44, g * 0.29, -s * g * 0.12, 0.4, 0.55, o.auge, M.Neon)
		eck(b, s * g * 0.2, y - g * 0.19, -PI / 2, g * 0.17, -s * g * 0.1, 0.4, 0.57, o.zahn, M.SmoothPlastic) -- Reißzahn
		if voll then
			eck(b, s * g * 0.02, y - g * 0.19, -PI / 2, g * 0.1, s * g * 0.08, 0.4, 0.57, o.zahn, M.SmoothPlastic)
			eck(b, s * g * 0.21, y - g * 0.46, PI / 2, g * 0.26, s * g * 0.1, 0.4, 0.58, o.zahn, M.SmoothPlastic) -- Hauer von unten
		end
	end
end
-- Genietete Panzerplatte, in die etwas seine Krallen geschlagen hat (glut: Dahinter glimmt es)
local function panzerplatte(farbe: Color3, tief: Color3, glut: boolean?): (CFrame, number, Zufall) -> ()
	return function(b: CFrame, h: number, z: Zufall)
		local y, hh = h * 0.55, math.min(3.6, h * 0.52)
		local s, weit = if z() < 0.5 then -1 else 1, (z() - 0.5) * 0.5
		pl(b, 4.6, hh, 0, y, 0, 0.5, farbe, M.Metal)
		for _, k in { -1, 1 } do pl(b, 4.8, 0.26, 0, y + k * hh / 2, 0, 0.58, farbe:Lerp(c(20, 22, 28), 0.45), M.Metal) end
		for i = 1, 3 do hieb(b, weit + (i - 2) * 0.86, y + s * (i - 2) * 0.16, -PI / 2 - s * 0.36, hh * ({ 0.7, 0.92, 0.66 })[i], 0.28, 0.5, tief, farbe:Lerp(Color3.new(1, 1, 1), 0.6), glut) end
	end
end
-- Krallenspur im blanken Mauerwerk: vier Hiebe nebeneinander
local function krallenspur(tief: Color3, kante: Color3, glut: boolean?): (CFrame, number, Zufall) -> ()
	return function(b: CFrame, h: number, z: Zufall)
		local g = math.min(4, h - 1)
		local y, s = h * (0.5 + z() * 0.08), if z() < 0.5 then -1 else 1
		for i = 1, 4 do
			local x, l = (i - 2.5) * g * 0.19, g * ({ 0.66, 0.95, 0.86, 0.58 })[i]
			if voll then hieb(b, x, y + s * x * 0.25, -PI / 2 - s * 0.32, l, g * 0.07, 0.5, tief, kante, glut) else eck(b, x - s * l * 0.1, y + l * 0.4 + s * x * 0.25, -PI / 2 - s * 0.32, l, g * 0.07, 0.4, 0.53, tief, if glut then M.Neon else M.SmoothPlastic) end
		end
	end
end

-- ---------- Werkhalle, Schrottplatz, Großstadt ----------
local function fabrikfenster(b: CFrame, h: number, z: Zufall)
	local y = math.min(h - 2.7, h * 0.62)
	pl(b, 5.2, 3.5, 0, y, 0, 0.5, DUNKEL, M.Metal)
	local an = z() < 0.75
	for i = 0, 3 do
		local hell = an and z() < 0.85
		pl(b, 2.3, 1.45, if i % 2 == 0 then -1.25 else 1.25, y + (if i < 2 then 0.8 else -0.8), 0.4, 0.56, if hell then WARM else c(70, 92, 124), if hell then M.Neon else M.SmoothPlastic)
	end
	pl(b, 5.6, 0.3, 0, y - 1.9, 0, 0.6, STAHL, M.Metal)
	pl(b, 5.5, 0.24, 0, y + 1.85, 0, 0.6, STAHL, M.Metal)
end
local function rolltor(b: CFrame, _h: number, _z: Zufall)
	pl(b, 4.8, 4, 0, 2, 0, 0.5, c(126, 134, 150), M.Metal)
	for i = 1, 4 do pl(b, 4.8, 0.09, 0, i * 0.8, 0.4, 0.55, DUNKEL, M.Metal) end
	pl(b, 5.4, 0.7, 0, 4.2, 0, 0.6, STAHL, M.Metal)
	for _, x in { -2.55, 2.55 } do pl(b, 0.34, 4, x, 2, 0, 0.58, ROT, M.Metal) end
	pl(b, 4.8, 0.34, 0, 0.2, 0.4, 0.57, ROT, M.SmoothPlastic)
	pl(b, 0.9, 0.24, 0, 4.7, 0, 0.6, c(255, 214, 140), M.Neon)
end
local function rohrbuendel(b: CFrame, h: number, z: Zufall)
	for i = 1, 3 do rohr(b, h - 0.6, 0.42 + (i % 2) * 0.2, (i - 2) * 0.85, (h - 0.6) / 2, 0.72, if i == 2 then c(206, 118, 52) else HELL, M.Metal) end
	for _, y in { h * 0.28, h * 0.78 } do pl(b, 2.7, 0.3, 0, y, 0, 1.08, DUNKEL, M.Metal) end
	local y = 2.2 + z() * 0.6
	rund(b, 1.3, 0, y, 1, 1.16, ROT, M.Metal)
	rund(b, 0.5, 0, y, 1.1, 1.26, DUNKEL, M.Metal)
end

-- ---------- Neon ----------
local NEONFARBEN = { c(255, 70, 210), c(60, 210, 255), c(255, 48, 58), c(140, 96, 255) }
local function leuchtschild(b: CFrame, h: number, z: Zufall)
	local f, g = wahl(NEONFARBEN, z), wahl(NEONFARBEN, z)
	local y, l = h * 0.6, math.min(5, h * 0.6)
	pl(b, 0.5, l, 0, y, 0.3, 1.3, c(28, 24, 50), M.Metal)
	for _, x in { -0.29, 0.29 } do pl(b, 0.08, l - 0.3, x, y, 0.42, 1.18, f, M.Neon) end
	-- drei Reißzähne aus Licht quer durch das Schild, von der Straße aus zu sehen
	for i = 1, 3 do eck(b * CFrame.new(0, 0, 0.44) * CFrame.Angles(0, -PI / 2, 0), 0, y + (i - 2) * l * 0.27 + 0.4, -PI / 2, l * 0.22, 0.72, -0.38, 0.38, g, M.Neon) end
	for _, s in { -1, 1 } do pl(b, 0.3, 0.2, 0, y + s * l * 0.36, 0, 0.4, STAHL, M.Metal) end
end
-- Lauernde Fratze aus Neonröhren auf einer dunklen Tafel: böse Augen, schiefes Grinsen, zwei Fangzähne (je nach n fehlt etwas davon)
local function kiemen(b: CFrame, h: number, z: Zufall)
	local f, y = wahl(NEONFARBEN, z), h * (0.52 + z() * 0.1)
	local s = if z() < 0.5 then -1 else 1
	local n = 3 + math.floor(z() * 3)
	pl(b, 4, 2.5, 0, y, 0, 0.46, c(16, 13, 30), M.Metal)
	for _, k in { -1, 1 } do eck(b, k * 1.72, y + 0.22, if k > 0 then PI + 0.3 else -0.3, 1.5, -k * 0.66, 0.42, 0.56, f, M.Neon) end
	if n ~= 4 then eck(b, -s * 1.5, y - 0.72, s * 0.12 + (if s > 0 then 0 else PI), 2.9, s * 0.3, 0.42, 0.54, f, M.Neon) end
	for _, k in if n > 3 then { -1, 1 } else {} do eck(b, k * 0.62, y - 0.34 - (if n > 4 then 0.12 else 0), -PI / 2 - k * 0.12, 0.8, -k * 0.34, 0.42, 0.57, f:Lerp(c(255, 255, 255), 0.55), M.Neon) end
	pl(b, 4.2, 0.18, 0, y - 1.28, 0, 0.58, STAHL, M.Metal)
end
-- Kabelstrang: dicke Leitungen laufen in einen Kasten mit Warnlicht
local function kabel(b: CFrame, h: number, z: Zufall)
	local f, y = wahl(NEONFARBEN, z), h * (0.55 + z() * 0.12)
	local x = if z() < 0.5 then -0.9 else 0.9
	for i = 1, 3 do quer(b, 4, 0.16 + (i % 2) * 0.12, 0, y + (i - 2) * 0.44, 0.3, if i == 2 then f else c(44, 40, 66), M.SmoothPlastic) end
	pl(b, 1.2, 1.9, x, y, 0, 0.56, c(108, 112, 140), M.Metal)
	eck(b, x - 0.5, y + 0.3, 0.3, 1.1, 0.24, 0.5, 0.6, c(255, 60, 50), M.Neon) -- Warnlicht wie ein halb zugekniffenes Auge
	pl(b, 0.24, 1.5, -x * 1.5, y, 0, 0.5, STAHL, M.Metal)
end
-- Platz für ein gesprühtes Wandbild: Hier hängt nur ein unsichtbarer Halter, damit nichts anderes diese Wand nimmt. Ganz am Ende des Kartenbaus
-- macht Spruehwand.luau daraus den richtigen Träger, besprüht wird er beim Spieler (client/Graffiti.luau).
FA.SPRUEH = { neon = 10, roof = 4, hall = 3, zmb = 3, port = 3, desert = 2 } :: { [string]: number } -- so viele Wände hält diese Datei je Karte dafür frei (auf den großen Karten vier mehr)
local function graffiti(b: CFrame, h: number, _z: Zufall)
	gesprueht += 1
	local p = pl(b, 4, 4, 0, h * 0.55, 0.03, 0.08, akzent, M.SmoothPlastic)
	p.Transparency = 1
	p:SetAttribute("Graffiti", 0)
end
local function klimageraete(b: CFrame, h: number, z: Zufall)
	for i = 0, 1 do
		local y = h * (0.42 + i * 0.28)
		pl(b, 2, 1.4, -0.4 + i * 0.7, y, 0, 0.56, c(108, 112, 140), M.Metal)
		rund(b, 1.1, -0.4 + i * 0.7, y, 0.5, 0.6, DUNKEL, M.Metal)
	end
	rohr(b, h * 0.6, 0.2, 1.7, h * 0.35, 0.3, wahl(NEONFARBEN, z), M.SmoothPlastic)
end

-- ---------- Mondbasis ----------
local function bullauge(b: CFrame, h: number, z: Zufall)
	local y = h * 0.58
	rund(b, 3.2, 0, y, 0, 0.54, c(120, 130, 152), M.Metal)
	rund(b, 2.4, 0, y, 0.4, 0.57, if z() < 0.6 then c(78, 170, 214) else c(24, 40, 78), if z() < 0.6 then M.Neon else M.SmoothPlastic)
	-- von innen drückt sich etwas an die Scheibe: glühende Augen und zwei Reißzähne
	for _, k in { -1, 1 } do
		eck(b, k * 1.02, y + 0.06, if k > 0 then PI + 0.34 else -0.34, 0.98, -k * 0.52, 0.5, 0.6, c(255, 44, 40), M.Neon)
		eck(b, k * 0.56, y - 0.42, -PI / 2 - k * 0.1, 0.66, -k * 0.32, 0.5, 0.59, c(240, 244, 250), M.Metal)
	end
end
local function luftschleuse(b: CFrame, _h: number, _z: Zufall)
	pl(b, 4, 4.3, 0, 2.15, 0, 0.5, c(112, 122, 144), M.Metal)
	for _, s in { -1, 1 } do pl(b, 1.44, 3.6, s * 0.75, 1.85, 0.4, 0.54, c(196, 202, 216), M.Metal) end
	for _, s in { -1, 1 } do eck(b, s * 1.46, 2.5, if s > 0 then PI + 0.3 else -0.3, 1.42, -s * 0.7, 0.5, 0.59, c(214, 44, 40), M.SmoothPlastic) end -- aufgemalter böser Blick
	pl(b, 0.09, 3.6, 0, 1.85, 0.5, 0.565, akzent, M.Neon)
	pl(b, 2.8, 0.2, 0, 3.95, 0.4, 0.57, akzent, M.Neon)
	pl(b, 0.5, 0.8, 2.4, 2, 0, 0.5, DUNKEL, M.Metal)
	pl(b, 0.3, 0.3, 2.4, 2.1, 0.45, 0.56, c(90, 230, 130), M.Neon)
end
local function sonnensegel(b: CFrame, h: number, _z: Zufall)
	local y = h * 0.62
	for _, s in { -1, 1 } do
		pl(b, 2.2, 2.6, s * 1.25, y, 0.46, 0.55, c(28, 46, 104), M.SmoothPlastic)
		for i = -1, 1 do pl(b, 2.2, 0.07, s * 1.25, y + i * 0.65, 0.5, 0.58, c(150, 176, 226), M.Metal) end
	end
	pl(b, 0.3, 3, 0, y, 0, 0.6, HELL, M.Metal)
end

-- ---------- Eis ----------
local function eisbloecke(b: CFrame, h: number, z: Zufall)
	-- Fugen wie bei einem Iglu: Reihen versetzter Blöcke
	local reihen = math.clamp(math.floor(h / 2.1), 2, 5)
	local rh = (h - 1) / reihen
	local f = c(92, 156, 206)
	for i = 1, reihen - 1 do pl(b, 6, 0.09, 0, 0.6 + i * rh, 0, 0.2, f, M.Ice) end
	for i = 0, reihen - 1 do
		for k = 0, 1 do pl(b, 0.09, rh, (k - 0.5) * 3 + (if i % 2 == 0 then 0.75 else -0.75), 0.6 + (i + 0.5) * rh, 0, 0.2, f, M.Ice) end
	end
	pl(b, 2.6, rh - 0.12, 0.75 * (if z() < 0.5 then -1 else 1), 0.6 + 1.5 * rh, 0, 0.18, c(176, 220, 246), M.Ice)
end
local function huettenfenster(b: CFrame, h: number, z: Zufall)
	local y = math.max(2.6, h * 0.55)
	pl(b, 3, 2.6, 0, y, 0, 0.5, c(108, 70, 48), M.Wood)
	for _, s in { -1, 1 } do pl(b, 1.15, 2, s * 0.66, y, 0.4, 0.56, WARM, M.Neon) end
	pl(b, 3.4, 0.4, 0, y - 1.4, 0, 0.6, SCHNEE, M.Snow)
	pl(b, 3.5, 0.45, 0, y + 1.45, 0, 0.6, SCHNEE, M.Snow)
	for i = 1, 3 do pl(b, 0.16, 0.5 + z() * 0.6, i - 2, y + 1, 0.5, 0.585, c(214, 240, 252), M.Ice) end
end
-- Zwei schwere Eispickel, über Kreuz an die Wand gehängt
local function ski(b: CFrame, _h: number, _z: Zufall)
	for _, s in { -1, 1 } do
		pl(b, 0.26, 4.4, 0, 2.5, 0.48 + s * 0.03, 0.54 + s * 0.03, HOLZ2, M.Wood, s * 0.42)
		eck(b, -s * 0.22, 4.86, if s > 0 then PI + 0.3 else -0.3, 1.3, s * 0.6, 0.46, 0.58 + s * 0.02, c(196, 210, 226), M.Metal)
	end
	pl(b, 0.9, 0.62, 0, 2.5, 0.4, 0.6, ROT, M.Leather, 0.08)
end
-- Kriegsbanner: unten zerfetzt, quer darüber ein Krallenhieb. Auf „Hoch“ und „Mittel“ sprüht jeder Rechner noch den Wolf darauf (Attribut „Wappen“, client/Zierwerk.luau)
local function banner(b: CFrame, h: number, z: Zufall)
	local l = math.min(4.4, h * 0.58)
	local y, f = h * 0.62, wahl({ c(128, 30, 34), c(26, 44, 86), c(34, 36, 48) }, z)
	quer(b, 3, 0.22, 0, y + l / 2, 0.48, HOLZ2, M.Wood)
	for _, s in { -1, 1 } do eck(b, s * 1.5, y + l / 2 - 0.16, if s > 0 then 0 else PI, 0.5, s * 0.32, 0.42, 0.54, STAHL, M.Metal) end
	local tuch = pl(b, 2.6, l, 0, y, 0.46, 0.52, f, M.Fabric)
	tuch:SetAttribute("Wappen", "Wolf weiss")
	for i = 0, 3 do eck(b, -1.3 + i * 0.65 + (if i % 2 == 0 then 0 else 0.65), y - l / 2, -PI / 2, 0.5 + (i * 0.37) % 0.6, if i % 2 == 0 then 0.65 else -0.65, 0.46, 0.52, f, M.Fabric) end
	for i = 0, 2 do eck(b, -0.5 + i * 0.5, y - l * 0.16 + (i % 2) * 0.14, -PI / 2 - 0.3, l * (0.3 - math.abs(i - 1) * 0.06), 0.13, 0.48, 0.54, c(12, 12, 18), M.SmoothPlastic) end
end

-- ---------- Tempel ----------
local function maske(b: CFrame, h: number, z: Zufall)
	local y, f = h * 0.52, if z() < 0.5 then c(168, 142, 98) else c(136, 134, 112)
	for i = if voll then -1 else 3, 2 do eck(b, i * 0.42 - 0.2, y + 1, PI / 2 - (i - 0.5) * 0.26, 1.7 - math.abs(i - 0.5) * 0.4, if i < 1 then -0.42 else 0.42, 0.05, 0.42, if i % 2 == 0 then GOLD else c(150, 52, 42), M.Slate) end -- Kopfschmuck aus Klingen
	daemon(b, y, 3.6, { haut = f, horn = c(226, 214, 180), zahn = c(238, 230, 206), auge = c(120, 255, 140), maul = c(34, 28, 24), stoff = M.Limestone })
end
local function nische(b: CFrame, _h: number, _z: Zufall)
	pl(b, 2.6, 4.2, 0, 2.5, 0, 0.48, c(52, 50, 44), M.Slate)
	for _, s in { -1, 1 } do pl(b, 0.5, 4.4, s * 1.5, 2.4, 0, 0.58, STEIN, M.Limestone) end
	pl(b, 3.8, 0.55, 0, 4.8, 0, 0.6, STEIN, M.Limestone)
	pl(b, 2.4, 0.7, 0, 0.6, 0, 1.1, STEIN2, M.Limestone)
	pl(b, 1.1, 1.6, 0, 1.8, 0.48, 1, GOLD, M.Metal)
	ball(b, 1.1, 0, 3, 0.75, GOLD, M.Metal)
	for _, s in { -1, 1 } do -- böse Augen, darüber die Hörner
		eck(b, s * 0.08, 3.06, if s > 0 then 0.5 else PI - 0.5, 0.4, -s * 0.18, 1.1, 1.3, c(120, 255, 140), M.Neon)
		if voll then eck(b, s * 0.36, 3.3, PI / 2 - s * 0.5, 0.95, s * 0.3, 0.6, 0.9, GOLD, M.Metal) end
	end
end
-- Stachelschild vor zwei gekreuzten Speeren, zerkratzt vom letzten Kampf
local function schild(b: CFrame, h: number, z: Zufall)
	local y, bronze = h * 0.56, wahl({ c(142, 98, 52), c(92, 104, 86), c(132, 66, 48) }, z)
	for _, s in { -1, 1 } do
		pl(b, 0.16, 4.2, 0, y, 0.44, 0.52, HOLZ, M.Wood, s * 0.7)
		local px, py = -math.sin(s * 0.7) * 2.05, y + math.cos(0.7) * 2.05
		if voll then spitze(b, px, py, PI / 2 + s * 0.7, 0.95, 0.46, 0.42, 0.54, HELL, M.Metal) else eck(b, px + s * 0.14, py + 0.1, PI / 2 + s * 0.7, 0.95, s * 0.4, 0.42, 0.54, HELL, M.Metal) end
	end
	for i = 0, if voll then 7 else -1 do
		local a = i * PI / 4 + 0.2
		eck(b, math.cos(a) * 1.3, y + math.sin(a) * 1.3, a, 0.66, 0.42, 0.44, 0.53, STAHL, M.Metal)
	end
	rund(b, 2.9, 0, y, 0.4, 0.55, bronze, M.Metal)
	rund(b, 2.2, 0, y, 0.5, 0.57, bronze:Lerp(c(20, 18, 16), 0.45), M.Metal)
	rund(b, 0.8, 0, y, 0.5, 0.6, bronze:Lerp(HELL, 0.35), M.Metal)
	for i = -1, if voll then 1 else -2 do eck(b, i * 0.5 + 0.35, y + 1.05 - math.abs(i) * 0.3, -PI / 2 - 0.42, 2 - math.abs(i) * 0.5, 0.16, 0.5, 0.585, c(14, 12, 12), M.SmoothPlastic) end
end
-- Schädelsteine: in jeden Block ist ein Totenkopf gemeißelt, in manche hat etwas seine Krallen geschlagen
local function schaedelsteine(b: CFrame, h: number, z: Zufall)
	local n = math.clamp(math.floor(h / 2.4), 1, if voll then 4 else 2)
	local tief = c(44, 40, 34)
	for i = 1, n do
		local y = (i - 0.5) * (h - 1.6) / n + 1
		pl(b, 1.9, 1.7, 0, y, 0, 0.54, STEIN, M.Limestone)
		if z() < 0.6 then
			for _, s in { -1, 1 } do eck(b, s * 0.14, y + 0.08, if s > 0 then 0.35 else PI - 0.35, 0.6, s * 0.36, 0.4, 0.57, tief, M.Slate) end
			if voll then
				eck(b, -0.12, y - 0.24, 0, 0.26, 0.26, 0.4, 0.57, tief, M.Slate)
				for k = -1, 1 do pl(b, 0.12, 0.34, k * 0.3, y - 0.56, 0.4, 0.57, tief, M.Slate) end
			else
				pl(b, 0.9, 0.16, 0, y - 0.5, 0.4, 0.57, tief, M.Slate)
			end
		else
			for k = -1, 1 do eck(b, k * 0.42 + 0.2, y + 0.66 - math.abs(k) * 0.14, -PI / 2 - 0.36, 1.3 - math.abs(k) * 0.3, 0.17, 0.4, 0.57, tief, M.Slate) end
		end
	end
end

-- ---------- Wüste ----------
local function erker(b: CFrame, h: number, _z: Zufall)
	local y = h * 0.62
	pl(b, 3, 3, 0, y, 0, 1.1, HOLZ, M.Wood)
	pl(b, 2.4, 2.1, 0, y, 1, 1.14, c(56, 38, 30), M.Wood)
	for i = -1, 1 do
		pl(b, 0.14, 2.1, i * 0.7, y, 1.1, 1.22, c(176, 124, 76), M.Wood)
		pl(b, 2.4, 0.14, 0, y + i * 0.6, 1.1, 1.2, c(176, 124, 76), M.Wood)
	end
	pl(b, 3.4, 0.4, 0, y + 1.7, 0, 1.3, TUERKIS, M.Slate)
	pl(b, 2.2, 0.5, 0, y - 1.7, 0, 0.8, HOLZ2, M.Wood)
end
local function bogentuer(b: CFrame, _h: number, z: Zufall)
	pl(b, 3.4, 4, 0, 2, 0, 0.5, SAND, M.Sandstone)
	rund(b, 3.4, 0, 4, 0, 0.49, SAND, M.Sandstone)
	local f = wahl({ c(40, 104, 168), TUERKIS, c(168, 72, 48) }, z)
	pl(b, 2.4, 3.8, 0, 1.9, 0.4, 0.56, f, M.Wood)
	rund(b, 2.4, 0, 3.8, 0.4, 0.55, f, M.Wood)
	pl(b, 0.09, 4.6, 0, 2.4, 0.5, 0.58, HOLZ2, M.Wood)
	for _, s in { -1, 1 } do rund(b, 0.34, s * 0.4, 2, 0.5, 0.6, GOLD, M.Metal) end
end
-- Skorpion aus Bronze: Scheren oben, der Stachel holt von der Seite aus
local function skorpion(b: CFrame, h: number, z: Zufall)
	local g = math.min(1.25, (h - 1) / 4)
	local y, s = h * 0.55, if z() < 0.5 then -1 else 1
	local f = wahl({ c(120, 78, 44), c(70, 58, 56), c(140, 60, 44) }, z)
	local dunkel, hell = f:Lerp(c(16, 12, 12), 0.45), f:Lerp(c(255, 232, 190), 0.3 + z() * 0.1)
	local function glied(xa: number, ya: number, xb: number, yb: number, d: number, n: number, farbe: Color3)
		local dx, dy = (xb - xa) * g, (yb - ya) * g
		pl(b, math.sqrt(dx * dx + dy * dy) + d * g * 0.5, d * g, (xa + xb) / 2 * g, y + (ya + yb) / 2 * g, 0.36, n, farbe, M.Metal, math.atan2(dy, dx))
	end
	for i = 0, 2 do -- Panzer: drei Platten, nach hinten schmaler
		pl(b, (1.05 - i * 0.16) * g, 0.42 * g, 0, y + (0.42 - i * 0.44) * g, 0.36, 0.56 - i * 0.02, if i % 2 == 0 then f else hell, M.Metal)
	end
	pl(b, 0.7 * g, 0.08 * g, 0, y + 0.5 * g, 0.5, 0.58, c(255, 60, 40), M.Neon) -- Augen
	local letzter = { 0, -0.62 }
	for i = 1, 4 do -- der Schwanz rollt sich zur Seite und nach oben
		local a = PI + i * PI * 0.31
		local punkt = { s * (0.8 + math.cos(a) * 0.8), -0.75 + math.sin(a) * 0.75 }
		glied(letzter[1], letzter[2], punkt[1], punkt[2], 0.36 - i * 0.03, if i % 2 == 0 then 0.55 else 0.53, if i % 2 == 0 then f else hell)
		letzter = punkt
	end
	eck(b, letzter[1] * g, y + letzter[2] * g, PI / 2 + s * 0.5, 0.85 * g, s * 0.36 * g, 0.36, 0.58, c(214, 44, 34), M.Metal) -- der Stachel
	for _, k in { -1, 1 } do
		glied(k * 0.4, 0.55, k * 1.15, 1, 0.2, 0.52, dunkel)
		eck(b, k * 1.12 * g, y + 0.9 * g, PI / 2 + k * 0.12, 1.05 * g, -k * 0.42 * g, 0.36, 0.56, f, M.Metal) -- Schere: die große Backe
		eck(b, k * 1.12 * g, y + 0.95 * g, PI / 2 + k * 0.5, 0.75 * g, k * 0.26 * g, 0.36, 0.54, hell, M.Metal)
		for i = 0, 2 do glied(k * 0.4, 0.3 - i * 0.36, k * (1.25 - i * 0.08), 0.1 - i * 0.55, 0.12, 0.5, dunkel) end
	end
end
local function markise(b: CFrame, _h: number, z: Zufall)
	local f = wahl({ c(200, 62, 48), c(44, 128, 138), c(220, 150, 44) }, z)
	local tuch = b * CFrame.new(0, 5.4, 0.62) * CFrame.Angles(0.55, 0, 0)
	pl(tuch, 4.8, 0.12, 0, 0, -0.62, 0.62, f, M.Leather)
	for i = -1, 1, 2 do pl(tuch, 0.96, 0.16, i * 0.96, 0, -0.63, 0.63, c(244, 234, 210), M.Leather) end
	pl(b, 4.9, 0.2, 0, 5.75, 0, 0.3, HOLZ, M.Wood)
	pl(b, 3.6, 0.8, 0, 2.6, 0, 1, HOLZ, M.WoodPlanks)
	for i = -1, 1 do ball(b, 0.6, i * 0.9, 3.15, 0.6, ({ c(214, 120, 40), c(150, 178, 60), c(196, 52, 44) })[i + 2], M.SmoothPlastic) end
end
local function balkon(b: CFrame, h: number, z: Zufall)
	local y = h * 0.55
	pl(b, 4.4, 0.35, 0, y, 0, 1.3, HOLZ, M.WoodPlanks)
	pl(b, 4.4, 0.2, 0, y + 1.5, 1.12, 1.3, HOLZ2, M.Wood)
	for i = -2, 2 do pl(b, 0.18, 1.4, i * 1.02, y + 0.8, 1.12, 1.28, HOLZ2, M.Wood) end
	pl(b, 1.8, 2.8, 0, y + 1.6, 0, 0.5, c(56, 38, 30), M.Wood)
	pl(b, 1.3, 1.6, -1.5, y + 0.7, 1.28, 1.36, wahl({ c(196, 64, 48), c(214, 146, 44), c(120, 58, 110) }, z), M.Carpet)
end

-- ---------- Lava ----------
local function fratze(b: CFrame, h: number, _z: Zufall)
	daemon(b, h * 0.5, 3.8, { haut = c(92, 78, 80), horn = c(58, 48, 50), zahn = c(38, 32, 34), auge = c(255, 170, 50), maul = GLUT, stoff = M.Basalt, glut = true })
end
local function ofentor(b: CFrame, _h: number, _z: Zufall)
	pl(b, 4, 4, 0, 2, 0, 0.5, c(66, 60, 64), M.Metal)
	pl(b, 2.8, 2.7, 0, 1.9, 0.4, 0.54, GLUT, M.Neon)
	for i = -1, 1 do pl(b, 0.28, 2.9, i * 0.8, 1.9, 0.5, 0.58, c(44, 40, 44), M.Metal) end
	pl(b, 3.2, 0.3, 0, 1.9, 0.5, 0.6, c(44, 40, 44), M.Metal)
	for _, s in { -1, 1 } do rund(b, 0.4, s * 1.7, 3.6, 0.45, 0.59, c(150, 132, 128), M.Metal) end
end
local function eisenplatte(b: CFrame, h: number, z: Zufall)
	-- gehörnte Eisenmaske, hinter der die Glut steht
	local y, l = h * 0.52, math.min(3.4, h - 1.6)
	pl(b, 4, l, 0, y, 0, 0.5, c(74, 66, 70), M.Metal)
	for _, s in { -1, 1 } do eck(b, s * 1.86, y + l * 0.3, PI / 2 - s * 0.16, l * 0.2 + 0.62, s * 0.8, 0.3, 0.6, c(132, 112, 108), M.Metal) end
	for i = -1, 1 do
		local g = 0.9 + z() * 0.2
		if i ~= 0 then eck(b, i * 1.6, y + l * 0.1, if i > 0 then PI + 0.36 else -0.36, 1.45 * g, -i * l * 0.24, 0.4, 0.58, GLUT, M.Neon) else eck(b, -1.35, y - l * 0.2, -0.1, 2.75, -l * 0.17 * g, 0.4, 0.58, GLUT, M.Neon) end
	end
end
local function glutrohr(b: CFrame, h: number, _z: Zufall)
	for _, s in { -1, 1 } do
		rohr(b, h - 0.8, 0.7, s * 0.7, (h - 0.8) / 2, 0.75, c(92, 80, 82), M.Metal)
		for i = 1, 2 do rohr(b, 0.24, 0.8, s * 0.7, h * (0.2 + i * 0.25), 0.75, GLUT, M.Neon) end
	end
	pl(b, 2.4, 0.4, 0, h * 0.86, 0, 1.15, c(60, 50, 52), M.Metal)
end
local function haken(b: CFrame, h: number, z: Zufall)
	for i = -1, 1 do
		local l = h * (0.35 + z() * 0.25)
		pl(b, 0.22, l, i * 1.1, h - 0.6 - l / 2, 0.46, 0.56, c(130, 122, 124), M.Metal)
		eck(b, i * 1.1 - 0.16, h - 0.82 - l, 0.85, 1.25, 0.42, 0.46, 0.59, GLUT, M.Neon) -- die Spitze glüht noch
	end
	quer(b, 3.4, 0.3, 0, h - 0.8, 0.44, c(60, 50, 52), M.Metal)
end

-- ---------- Kirschgarten ----------
local ROT_S, HOLZ_S = c(190, 48, 40), c(88, 58, 44)
local function mondfenster(b: CFrame, h: number, _z: Zufall)
	local y = h * 0.55
	rund(b, 3.5, 0, y, 0, 0.52, HOLZ_S, M.Wood)
	rund(b, 2.9, 0, y, 0.4, 0.55, c(255, 236, 196), M.SmoothPlastic)
	for i = -1, 1, 2 do
		pl(b, 0.12, 2.6, i * 0.5, y, 0.5, 0.6, HOLZ_S, M.Wood)
		pl(b, 2.6, 0.12, 0, y + i * 0.5, 0.5, 0.58, HOLZ_S, M.Wood)
	end
end
local function rollbild(b: CFrame, h: number, z: Zufall)
	local y, l = h * 0.54, math.min(4.4, h * 0.62)
	pl(b, 1.9, l, 0, y, 0.45, 0.54, c(250, 242, 222), M.SmoothPlastic)
	for _, s in { -1, 1 } do quer(b, 2.4, 0.26, 0, y + s * l / 2, 0.46, HOLZ_S, M.Wood) end
	rund(b, 1.3, 0.1, y + l * 0.14, 0.5, 0.56, ROT_S, M.SmoothPlastic) -- der rote Mond, mit drei Schwerthieben durchgestrichen
	for i = 0, 2 do
		local w = -PI / 2 - 0.42 - (if i < 2 then (z() - 0.5) * 0.2 else 0)
		eck(b, 0.2 + i * 0.32, y + l * (0.36 - i * 0.1), w, l * (0.5 - i * 0.08), 0.17, 0.5, 0.585, c(28, 24, 28), M.SmoothPlastic)
	end
end
-- Oni-Maske: Dämon mit goldenen Augen
local function oni(b: CFrame, h: number, z: Zufall)
	daemon(b, h * 0.5, 3.5, { haut = wahl({ c(186, 34, 32), c(44, 40, 50), c(38, 62, 118) }, z), horn = c(238, 226, 196), zahn = c(250, 246, 234), auge = c(255, 200, 60), maul = c(26, 14, 18), stoff = M.SmoothPlastic })
end
local function laternenpaar(b: CFrame, h: number, _z: Zufall)
	local y = math.min(h - 1, 7)
	quer(b, 4, 0.24, 0, y, 0.48, HOLZ_S, M.Wood)
	pl(b, 0.3, 0.3, 0, y, 0, 0.48, HOLZ_S, M.Wood)
	for _, s in { -1, 1 } do
		rohr(b, 1.2, 0.9, s * 1.5, y - 1, 0.55, c(236, 72, 48), M.Neon)
		for _, k in { -0.4, -1.6 } do rohr(b, 0.16, 0.64, s * 1.5, y + k, 0.55, c(40, 34, 36), M.Wood) end
	end
end

-- ---------- Kristallhöhle ----------
local function stollen(b: CFrame, _h: number, _z: Zufall)
	pl(b, 3.2, 3.9, 0, 1.95, 0, 0.48, c(20, 16, 26), M.Slate)
	for _, s in { -1, 1 } do pl(b, 0.6, 4.2, s * 1.8, 2.1, 0, 0.58, c(128, 92, 62), M.Wood, s * 0.05) end
	pl(b, 4.6, 0.7, 0, 4.3, 0, 0.6, c(140, 102, 70), M.Wood)
	for _, s in { -1, 1 } do eck(b, s * 1.2, 2.75, if s > 0 then PI + 0.32 else -0.32, 1.05, -s * 0.46, 0.4, 0.52, c(255, 60, 44), M.Neon) end -- im Dunkeln wartet etwas
	-- mit Brettern vernagelt: Man sieht von Weitem, dass es hier nicht weitergeht
	for _, s in { -1, 1 } do pl(b, 3.9, 0.52, 0, 1.35 + s * 0.62 - (if s > 0 then 0 else 0.1), 0.45, 0.535 + s * 0.02, c(140, 102, 70), M.WoodPlanks, 0.06 + s * 0.13) end
end
local function erzader(b: CFrame, h: number, z: Zufall)
	-- eine Ader, aus der an jedem Knick eine scharfe Scherbe bricht
	local f = wahl({ GOLD, c(112, 206, 222), c(214, 128, 236) }, z)
	local x, y = -2.5, h * (0.3 + z() * 0.15)
	for i = 1, 5 do
		local nx, ny = x + 1, math.clamp(y + (if i % 2 == 0 then -0.6 else 1) * (0.5 + z() * 0.7), 1, h - 1)
		local dx, dy = nx - x, ny - y
		pl(b, math.sqrt(dx * dx + dy * dy) + 0.1, 0.24 + z() * 0.16, (x + nx) / 2, (y + ny) / 2, 0, 0.48, f:Lerp(c(30, 24, 40), 0.35), M.Metal, math.atan2(dy, dx))
		local g = 0.35 + z() * 0.45
		local dick, sx, sy, tief = g * (0.7 + z() * 0.5), nx + (z() - 0.5) * 0.3, ny + (z() - 0.5) * 0.3, 0.5 + z() * 0.1
		eck(b, sx, sy - 0.2, PI * 0.5 + (z() - 0.5) * 1.4 + (if i == 5 then 0.4 else 0), 0.7 + g * 0.8, if i % 2 == 0 then dick else -dick, 0, tief, f, M.Metal)
		x, y = nx, ny
	end
end
local function pilzbank(b: CFrame, h: number, z: Zufall)
	for i = 1, 5 do
		local y = 1.2 + (i - 1) * math.min(1.1, (h - 2) / 5)
		local d = 1.1 + z() * 0.6
		rohr(b, 0.22, d, (i % 2 - 0.5) * 1.6 + z() * 0.4, y, 0.6 - d / 2, if i % 2 == 0 then c(66, 176, 168) else c(168, 88, 176), if i % 3 == 0 then M.Neon else M.SmoothPlastic)
	end
end

-- ---------- Dachgarten ----------
local function blumenfenster(b: CFrame, h: number, z: Zufall)
	local y = math.max(2.9, h * 0.58)
	pl(b, 3, 2.7, 0, y, 0, 0.5, c(240, 236, 226), M.Wood)
	for _, s in { -1, 1 } do
		pl(b, 1.2, 2.2, s * 0.68, y, 0.4, 0.55, c(132, 188, 222), M.SmoothPlastic)
		pl(b, 0.9, 2.7, s * 2, y, 0, 0.52, wahl({ c(52, 112, 92), c(60, 96, 150) }, function() return if h % 2 < 1 then 0 else 0.6 end), M.Wood)
	end
	pl(b, 3.2, 0.7, 0, y - 1.7, 0, 1.1, c(150, 92, 60), M.WoodPlanks)
	for i = -1, 1 do ball(b, 0.8, i * 0.95, y - 1.2, 0.65, c(92, 146, 70), M.Grass) end
	for i = 1, 4 do ball(b, 0.34, (i - 2.5) * 0.7, y - 0.86 + (i % 2) * 0.16, 0.95, wahl({ c(236, 84, 96), c(250, 200, 70), c(236, 236, 246) }, z), M.SmoothPlastic) end
end
local function feuertreppe(b: CFrame, h: number, _z: Zufall)
	local f = c(58, 62, 72)
	for i = 1, 2 do
		local y = h * (0.3 + (i - 1) * 0.36)
		pl(b, 4.4, 0.2, 0, y, 0, 1.3, f, M.DiamondPlate)
		pl(b, 4.4, 0.12, 0, y + 1.3, 1.16, 1.28, f, M.Metal)
		for k = -1, 1 do pl(b, 0.12, 1.3, k * 2.1, y + 0.65, 1.16, 1.28, f, M.Metal) end
		pl(b, 0.2, math.sqrt((h * 0.36) ^ 2 + 9), if i == 1 then 0 else 0, y + h * 0.18, 0.5, 0.9, f, M.Metal, if i == 1 then 0.75 else -0.75)
	end
end
local function reklame(b: CFrame, h: number, z: Zufall)
	local wort, farbe = wahl({ "SCRAP CITY", "NO MERCY", "BLECHDUELL" }, z), wahl({ c(255, 176, 60), c(120, 220, 255) }, z)
	schrift(b, wort, 6, math.min(2.6, h * 0.36), h * 0.62, 0.52, if wort == "BLECHDUELL" then c(255, 58, 64) else farbe, true)
end

-- ---------- Hafen ----------
local function containertuer(b: CFrame, h: number, _z: Zufall)
	local hh = math.min(h - 1.4, 7)
	for _, s in { -1, 1 } do
		pl(b, 2.3, hh, s * 1.2, 0.7 + hh / 2, 0, 0.5, c(60, 92, 118), M.Metal)
		for _, k in { 0.65, 1.7 } do rohr(b, hh, 0.16, s * k, 0.7 + hh / 2, 0.5, HELL, M.Metal) end
		pl(b, 0.8, 0.14, s * 0.9, 2.4, 0.5, 0.6, HELL, M.Metal, s * 0.2)
	end
	eck(b, 2.2, 0.7 + hh * 0.9, -PI / 2 - 0.42, math.min(hh * 0.62, 3.6), 0.42, 0.4, 0.56, c(20, 24, 32), M.SmoothPlastic) -- aufgeschlitzt
end
-- Gebiss eines Riesenhais als Trophäe: zwei Kieferbögen voller Zähne
local function haigebiss(b: CFrame, h: number, z: Zufall)
	local g = math.min(1, (h - 0.8) / 4)
	local y, knochen = h * 0.56, c(206, 190, 154):Lerp(c(150, 132, 104), z() * 0.6)
	for _, s in { -1, 1 } do -- oben, unten
		local hoch = (if s > 0 then 1.35 else 1.6) * g
		for i = 0, 3 do
			local a0, a1 = i * PI / 4, (i + 1) * PI / 4
			local x0, y0, x1, y1 = math.cos(a0) * 2.3 * g, s * math.sin(a0) * hoch, math.cos(a1) * 2.3 * g, s * math.sin(a1) * hoch
			pl(b, math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2) + 0.2, 0.42 * g, (x0 + x1) / 2, y + (y0 + y1) / 2, 0.1, if i % 2 == 0 then 0.54 else 0.5, knochen, M.Limestone, math.atan2(y1 - y0, x1 - x0))
		end
		for i = 1, 6 do -- alle Zähne zeigen in den Rachen
			local a = (i - 0.5) * PI / 6
			local x0, y0 = math.cos(a) * 2.12 * g, s * math.sin(a) * hoch * 0.9
			eck(b, x0 + (if x0 < 0 then 0.22 else -0.22) * g, y + y0, math.atan2(-y0, -x0 * 0.45), (0.66 + math.sin(a) * 0.34) * g, (if x0 * s < 0 then -0.46 else 0.46) * g, 0.3, 0.57, c(248, 246, 236), M.SmoothPlastic)
		end
	end
end
-- Zwei gekreuzte Harpunen mit Widerhaken, in der Mitte mit Tau zusammengebunden
local function harpunen(b: CFrame, h: number, _z: Zufall)
	local l, y = math.min(4.2, h - 1.6), h * 0.5
	for i, s in { -1, 1 } do
		local w, v = PI / 2 + s * 0.62, 0.38 + i * 0.07
		local tx, ty = -math.sin(s * 0.62) * l * 0.48, y + math.cos(0.62) * l * 0.48
		pl(b, 0.17, l, 0, y, v, v + 0.07, HOLZ, M.Wood, s * 0.62)
		spitze(b, tx, ty, w, 0.95, 0.36, v, v + 0.08, HELL, M.Metal)
		for _, k in { -1, 1 } do eck(b, tx + math.cos(w) * 0.2, ty + math.sin(w) * 0.2, w + PI - k * 0.5, 0.62, k * 0.2, v, v + 0.08, HELL, M.Metal) end
	end
	for i = -1, 1 do pl(b, 0.62, 0.13, 0, y + i * 0.15, 0.4, 0.58, if i == 0 then c(150, 118, 74) else c(186, 152, 100), M.Fabric) end
	for i, l2 in { 1.5, 1.1 } do pl(b, 0.12, l2, 0.18 - i * 0.24, y - 0.2 - l2 / 2, 0.46, 0.54, c(186, 152, 100), M.Fabric, (i - 1.5) * 0.24) end -- lose Enden
end
local function schiffslampe(b: CFrame, h: number, _z: Zufall)
	local y = math.min(h - 1.2, 7)
	pl(b, 0.3, 0.3, 0, y + 0.9, 0, 0.9, DUNKEL, M.Metal)
	rohr(b, 0.9, 0.8, 0, y, 0.75, c(255, 208, 120), M.Neon)
	for _, k in { 0.55, -0.55 } do rohr(b, 0.2, 1.1, 0, y + k, 0.75, c(168, 124, 60), M.Metal) end
end

-- Je Welt eine Liste. breit: so viel Wand braucht es, hoch: ab dieser Wandhöhe, boden: steht unten (davor muss Platz sein), ganz: geht über die ganze Wandhöhe, schrift: nichts als Schrift (gibt es nur FA.SCHILDER-mal je Karte), tief: ragt so weit vor, dass es eine Hülle bekommt (davor muss eine Gasse frei bleiben), sprueh: hält die Wand für ein gesprühtes Bild frei (FA.SPRUEH-mal je Karte), oben: nur weit oben an Türmen
local BILDER: { [string]: { Bild } } = {
	hall = { { f = fabrikfenster, breit = 5.8, hoch = 7 }, { f = rolltor, breit = 5.8, hoch = 5.2, boden = true }, { f = rohrbuendel, breit = 3.2, hoch = 5, boden = true, ganz = true, tief = 1.3 }, { f = panzerplatte(c(104, 112, 128), c(12, 12, 16)), breit = 5, hoch = 5 }, { f = graffiti, breit = 5.6, hoch = 6, sprueh = true, oben = true } },
	neon = { { f = leuchtschild, breit = 1.6, hoch = 6, tief = 1.3 }, { f = graffiti, breit = 5, hoch = 5, sprueh = true }, { f = kiemen, breit = 4, hoch = 4.8 }, { f = klimageraete, breit = 4, hoch = 6 }, { f = kabel, breit = 4, hoch = 4.8 } },
	moon = { { f = bullauge, breit = 3.6, hoch = 5 }, { f = luftschleuse, breit = 5.6, hoch = 5, boden = true }, { f = sonnensegel, breit = 5, hoch = 6 }, { f = panzerplatte(c(214, 220, 230), c(255, 138, 44), true), breit = 5, hoch = 5 } },
	ice = { { f = eisbloecke, breit = 6.2, hoch = 4.5 }, { f = huettenfenster, breit = 3.8, hoch = 5 }, { f = eisbloecke, breit = 6.2, hoch = 4.5 }, { f = banner, breit = 4, hoch = 7 }, { f = ski, breit = 3, hoch = 5.4, boden = true } },
	temple = { { f = maske, breit = 5, hoch = 7.5 }, { f = nische, breit = 4.4, hoch = 5.4, boden = true, tief = 1.3 }, { f = schild, breit = 4, hoch = 6 }, { f = schaedelsteine, breit = 2.4, hoch = 5 }, { f = krallenspur(c(40, 34, 28), c(214, 202, 168)), breit = 4.4, hoch = 4.6 } },
	desert = { { f = erker, breit = 3.8, hoch = 8, tief = 1.3 }, { f = graffiti, breit = 5.6, hoch = 6, sprueh = true, oben = true }, { f = bogentuer, breit = 4, hoch = 6.4, boden = true }, { f = skorpion, breit = 4.6, hoch = 4.5 }, { f = balkon, breit = 4.8, hoch = 9, tief = 1.4 }, { f = markise, breit = 5.4, hoch = 6.4, boden = true, tief = 1.4 } },
	lava = { { f = fratze, breit = 5, hoch = 7.5 }, { f = ofentor, breit = 4.6, hoch = 5, boden = true }, { f = eisenplatte, breit = 4.4, hoch = 4.5 }, { f = glutrohr, breit = 3, hoch = 6, boden = true, ganz = true, tief = 1.2 }, { f = haken, breit = 4, hoch = 6, ganz = true }, { f = krallenspur(GLUT, c(134, 120, 120), true), breit = 4.4, hoch = 4.6 } },
	sakura = { { f = mondfenster, breit = 4, hoch = 5 }, { f = rollbild, breit = 2.8, hoch = 5 }, { f = oni, breit = 4.6, hoch = 6 }, { f = laternenpaar, breit = 4.6, hoch = 6, tief = 1 } },
	cave = { { f = stollen, breit = 5, hoch = 5.2, boden = true }, { f = erzader, breit = 6, hoch = 4.5 }, { f = pilzbank, breit = 3.4, hoch = 5 } },
	roof = { { f = blumenfenster, breit = 5.2, hoch = 5.4, tief = 1.2 }, { f = feuertreppe, breit = 5.6, hoch = 9, tief = 1.3 }, { f = graffiti, breit = 5.6, hoch = 6, sprueh = true }, { f = reklame, schrift = true, breit = 6.4, hoch = 7 }, { f = klimageraete, breit = 4, hoch = 6 } },
	port = { { f = containertuer, breit = 5.2, hoch = 5, boden = true }, { f = haigebiss, breit = 5.2, hoch = 4.6 }, { f = harpunen, breit = 3.6, hoch = 5 }, { f = schiffslampe, breit = 2, hoch = 5, tief = 1.3 }, { f = graffiti, breit = 5.6, hoch = 6, sprueh = true, oben = true } },
}
BILDER.zmb = BILDER.hall
FA.BILDER = BILDER

FA.stellen = {} :: { { b: CFrame, breit: number, von: number, bis: number, steht: boolean } } -- wo beim letzten Bauen Bilder hinkamen (Detail nimmt dort alte Fenster weg)
FA.leer = 0 -- Plätze der letzten Karte, an denen trotz Bild nichts hängt (muss 0 sein)
FA.PLAETZE = 8 -- höchstens so viele Bilder auf einer Wandfläche
FA.GROSS = 40 -- ab so vielen Quadrat-Studs gilt eine Wandfläche als groß (für die Zählung)
FA.MAX = 600 -- seit R-2.9 mehr: Hinter den Bildern verschwindet alter Wandschmuck (Detail.dahinterWeg), die Karte bleibt gleich groß
FA.MAX_GROSS = 790
FA.DECKT, FA.EINFACH = 0.66, 9 -- so viel der großen Wände soll ein Bild bekommen; so viele Teile hat ein einfaches Bild
FA.MAX_FELD = 260

type Flaeche = { b: CFrame, L: number, h: number, i: number, p: any }

-- parts: Kartenteile; frei(x, z, rand, ausser): Höhe des höchsten Teils an dieser Stelle; stehen: Orte der Dinge am Wandfuß. Gibt die Zahl der großen Flächen zurück und wie viele davon ein Bild tragen.
function FA.bauen(neu: Bau, m: any, welt: string, akz: Color3, z: Zufall, hoehe: (x: number, zz: number, r: number, ausser: any?) -> number, stehen: { Vector3 }): (number, number)
	bau, akzent, schilder, gesprueht = neu, akz, 0, 0
	FA.leer = 0
	FA.stellen = {}
	local liste = BILDER[welt] or BILDER.hall
	local W, H = m.w :: number, m.h :: number
	local zahl = 0
	local teile: { Part } = {} -- die Teile des Bildes, das gerade entsteht
	bau = function(name, form, size, cf, farbe, mat, eltern)
		zahl += 1
		local t = neu(name, form, size, cf, farbe, mat, eltern)
		table.insert(teile, t)
		return t
	end
	local max = if m.rk then FA.MAX_FELD elseif m.big then FA.MAX_GROSS else FA.MAX
	local freihalten = (FA.SPRUEH[welt] or 0) + if m.big and FA.SPRUEH[welt] then 4 else 0
	-- Alle Seiten der glatten Wände, große zuerst (dort sieht man die Leere am meisten)
	local flaechen: { Flaeche } = {}
	for i, p in m.parts :: { { any } } do
		if p[5] == 0 and p[6] >= 4.5 and not p[7] then
			local cx, cz = p[1] + p[3] / 2 - W / 2, p[2] + p[4] / 2 - H / 2
			for s = 1, 4 do
				local L = if s < 3 then p[3] else p[4]
				local tief = if s < 3 then p[4] else p[3]
				if L >= 2.4 then
					local b = CFrame.new(cx, 0, cz) * CFrame.Angles(0, ({ 0, PI, PI / 2, -PI / 2 })[s], 0) * CFrame.new(0, 0, tief / 2)
					local v = (b * CFrame.new(0, 0, 1)).Position
					if math.abs(v.X) < W / 2 - 1.5 and math.abs(v.Z) < H / 2 - 1.5 then table.insert(flaechen, { b = b, L = L, h = p[6], i = i * 4 + s, p = p }) end
				end
			end
		end
	end
	table.sort(flaechen, function(a: Flaeche, b: Flaeche)
		local u, v = a.L * a.h, b.L * b.h
		if math.abs(u - v) > 0.01 then return u > v end
		return a.i < b.i
	end)
	local geschmueckt: { [number]: boolean } = {}
	local da, grosse = 0, 0
	for _, fl in flaechen do
		if fl.L * fl.h >= FA.GROSS then grosse += 1 end
	end
	local nr = math.floor(z() * #liste)
	-- Jede Fläche hat Plätze: nebeneinander je 6,4 Studs, übereinander je 7,5. In der ersten Runde bekommt jede Fläche ein Bild, dann die großen noch mehr.
	-- Ist an dieser Stelle der Wand Platz? Nichts davor, und was unten steht, kommt keinem Ding am Wandfuß in die Quere
	local function platz(b: CFrame, bild: Bild, unten: number, p: any): boolean
		for _, x in { -bild.breit / 2 + 0.4, 0, bild.breit / 2 - 0.4 } do
			local v = (b * CFrame.new(x, 0, 0.7)).Position
			local w = (b * CFrame.new(x, 0, 2.4)).Position
			if hoehe(v.X, v.Z, 0.1, p) > unten or (bild.boden and hoehe(w.X, w.Z, 0.6, p) > 0) then return false end
		end
		if bild.boden then
			local v = (b * CFrame.new(0, 0, 0.8)).Position
			for _, s in stehen do
				if (s - v).Magnitude < bild.breit / 2 + 1.7 then return false end
			end
		end
		return not bild.tief or unten > 0 or HU.gasse(b, bild.breit, bild.tief)
	end
	local reihen: { [number]: { any } } = {} -- je Wandfläche und Ebene die Bilder, die dort hängen
	local belegt: { [number]: boolean } = {} -- Spalten, in denen etwas über die ganze Höhe geht (Rohre, Leitern)
	for runde = 1, FA.PLAETZE do
		for _, fl in flaechen do
			if zahl >= max then break end
			local spalten = math.clamp(math.floor(fl.L / 6.4), 1, 4)
			local stock = math.clamp(math.floor(fl.h / 7.5), 1, 3)
			if runde > spalten * stock then continue end
			local ebene = (runde - 1) % stock
			local spalte = (math.floor((runde - 1) / stock) + fl.i) % spalten
			if belegt[fl.i * 8 + spalte] then continue end
			local breit = fl.L / spalten - 0.3
			local hoch = fl.h / stock
			local b = fl.b * CFrame.new(((spalte + 0.5) / spalten - 0.5) * fl.L, 0, 0)
			for versuch = 1, #liste do
				local bild = liste[1 + (nr + versuch) % #liste]
				if (bild.schrift and schilder >= FA.SCHILDER) or (bild.sprueh and gesprueht >= freihalten) or (bild.oben and ebene == 0) then continue end -- sonst bliebe der Platz leer
				local h = if bild.ganz then fl.h else hoch
				if bild.breit <= breit and bild.hoch <= h and not (ebene > 0 and (bild.boden or bild.ganz)) and not (bild.ganz and stock > 1 and runde == 1 and spalten == 1) then
					if platz(b, bild, ebene * hoch, fl.p) then
						teile = {}
						voll = zahl + math.max(0, grosse * FA.DECKT - da) * FA.EINFACH < max -- es muss noch für zwei Drittel der großen Wände reichen
						bild.f(b * CFrame.new(0, ebene * hoch, 0), h, z)
						if #teile == 0 then FA.leer += 1 end
						if bild.tief and ebene == 0 then HU.gasse(b, bild.breit, bild.tief, true) end
						local stelle = { b = b, breit = bild.breit, von = ebene * hoch, bis = ebene * hoch + h, steht = (bild.boden or bild.ganz) == true }
						table.insert(FA.stellen, stelle)
						local reihe = reihen[fl.i * 8 + ebene] or {}
						reihen[fl.i * 8 + ebene] = reihe
						table.insert(reihe, { fl = fl, bild = bild, stelle = stelle, teile = teile })
						nr += versuch
						if bild.ganz then belegt[fl.i * 8 + spalte] = true end
						if fl.L * fl.h >= FA.GROSS and not geschmueckt[fl.i] then
							geschmueckt[fl.i] = true
							da += 1
						end
						break
					end
				end
			end
		end
	end
	-- Hängt in einer Reihe nur ein Bild, rückt es in die Mitte der Wand (die Plätze daneben blieben leer, es hinge sonst schief)
	for _, reihe in reihen do
		local e = reihe[1]
		if #reihe > 1 or e.bild.ganz then continue end
		local imWeg = false -- ein Rohr oder eine Kette über die ganze Höhe bliebe sonst im Weg
		for s = 0, 3 do imWeg = imWeg or belegt[e.fl.i * 8 + s] == true end
		if imWeg then continue end
		local weg = e.fl.b.Position - e.stelle.b.Position
		if weg.Magnitude > 0.05 and platz(e.fl.b, e.bild, e.stelle.von, e.fl.p) then
			for _, t in e.teile do t.CFrame += weg end
			if e.bild.tief and e.stelle.von == 0 then HU.gasse(e.fl.b, e.bild.breit, e.bild.tief, true) end
			e.stelle.b = e.fl.b
		end
	end
	return grosse, da
end

return FA
