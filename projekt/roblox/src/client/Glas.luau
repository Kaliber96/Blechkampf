--!strict
-- Glas-Optik der Anzeige: durchsichtige Flächen mit Lichtkante und weichem Schatten wie die Tasten auf dem iPhone, dazu gezeichnete Symbole.
-- Roblox kann den Hintergrund hinter einer Anzeige nicht unscharf machen. Der Eindruck von Glas kommt darum aus vier Dingen: ein Verlauf
-- (oben heller), eine helle Kante, die nach unten ausläuft, ein Lichtsaum innen und ein Schatten, der nur außen liegt.
-- Alles sind feste Teile: Nach dem Aufbau kostet das keine Rechenzeit. Orte und Größen stehen weiter in Hud.anordnen.
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Glas = {}
Glas.AKZENT = Color3.fromRGB(255, 58, 64) -- die Hausfarbe: Schriftzug, Überschriften, Ränder, Knöpfe, auf die es ankommt (Schrift darauf ist weiß)
Glas.ACHTUNG = Color3.fromRGB(255, 150, 44) -- „wird knapp“: halbes Leben, wenig Munition
local WEISS = Color3.new(1, 1, 1)
local SCHWARZ = Color3.new(0, 0, 0)
local TINTE = Color3.fromRGB(24, 30, 44) -- Symbol auf einer eingeschalteten (weißen) Taste
Glas.GRUND = Color3.fromRGB(228, 238, 255) -- klares Glas ohne Verlauf (für Beschriftungen: Dort würde der Verlauf auch die Schrift färben)
Glas.RAUCH = Color3.fromRGB(13, 16, 24) -- Rauchglas: große Tafeln, auf denen man liest

local function neu(klasse: string, eig: { [string]: any }, eltern: Instance?): any
	local i: any = Instance.new(klasse)
	for k, v in eig do i[k] = v end
	if eltern then i.Parent = eltern end
	return i
end
-- Schatten und einzeln gerundete Ecken gibt es in Roblox erst seit 2026: Fehlt etwas davon, sieht es schlichter aus, aber nichts bricht ab
local function schatten(i: Instance, eig: { [string]: any })
	pcall(function() neu("UIShadow", eig, i) end)
end
local function kurve(...: number): NumberSequence
	local a, k = { ... }, {}
	for i = 1, #a, 2 do table.insert(k, NumberSequenceKeypoint.new(a[i], a[i + 1])) end
	return NumberSequence.new(k)
end
Glas.kurve = kurve

-- ---------- Flächen ----------
-- Klares Glas für alle Felder der Anzeige (Wunsch: nicht grau, sondern durchsichtig wie auf dem iPhone): Die Spielwelt scheint fast ungestört durch, nur
-- oben und unten bricht sich das Licht, dazu eine helle Kante und ein Lichtsaum innen. Lesbar bleibt es durch dunkle Umrisse an der Schrift.
-- durch unter 0,17: Rauchglas für große Tafeln, auf denen man viel liest, während dahinter gekämpft wird. Glas.FENSTER: Menüs, hinter denen das Bild unscharf ist.
-- r = Eckenradius (nil = ganz rund), kante = Farbe der Lichtkante. Gibt die Kante zurück
Glas.FENSTER = 0.44 -- Kennzahl für Fenster (Menü, Shop, Einstellungen …), siehe unten
Glas.KLAR = 0.8 -- so durchsichtig ist ein Feld der Anzeige an seiner dichtesten Stelle
Glas.UMRISS = 0.45 -- so durchsichtig ist der dunkle Umriss der Schrift auf klarem Glas
local GLANZ = ColorSequence.new(WEISS, Color3.fromRGB(206, 222, 255))
local RAUCHGLANZ = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(118, 134, 166)), ColorSequenceKeypoint.new(0.07, Color3.fromRGB(38, 45, 62)), ColorSequenceKeypoint.new(0.3, Glas.RAUCH), ColorSequenceKeypoint.new(0.86, Glas.RAUCH), ColorSequenceKeypoint.new(1, Color3.fromRGB(46, 54, 74)) })
local function umriss(x: any, wie: number)
	if not (x:IsA("TextLabel") or x:IsA("TextButton") or x:IsA("TextBox")) then return end
	local c = x.TextColor3
	if math.min(c.R, c.G, c.B) < 0.62 then wie *= 0.3 end -- farbige Schrift (Team Rot, Team Blau) ist dunkler als weiße und braucht einen kräftigeren Rand
	if x.TextTransparency >= 1 or x.TextStrokeTransparency <= wie or c.R + c.G + c.B < 1.1 or x:FindFirstChildOfClass("UIStroke") then return end
	if not x:GetAttribute("OhneUmriss") then x.TextStrokeColor3, x.TextStrokeTransparency = Glas.RAUCH, wie end
end
-- Jede Schrift in f, auch später dazugekommene, bekommt den feinen dunklen Umriss
function Glas.umrisse(f: Instance)
	umriss(f, Glas.UMRISS)
	for _, x in f:GetDescendants() do umriss(x, Glas.UMRISS) end
	f.DescendantAdded:Connect(function(x: Instance) task.defer(umriss, x, Glas.UMRISS) end) -- (einen Augenblick später: dann steht seine Farbe fest)
end
function Glas.tafel(f: any, r: number?, kante: Color3?, durch: number?): UIStroke
	local schrift = f:IsA("TextLabel") or f:IsA("TextButton")
	local fenster = durch == Glas.FENSTER
	local rauch = fenster or durch ~= nil and durch < 0.17
	f.BorderSizePixel = 0
	if rauch then
		f.BackgroundColor3 = if schrift then Glas.RAUCH else WEISS
		f.BackgroundTransparency = if fenster then 0.5 else 0.4
	else
		f.BackgroundColor3 = if schrift then Glas.GRUND else WEISS
		f.BackgroundTransparency = if schrift then 0.85 else Glas.KLAR
	end
	neu("UICorner", { CornerRadius = if r then UDim.new(0, r) else UDim.new(1, 0) }, f)
	if not schrift then
		neu("UIGradient", { Name = "Verlauf", Rotation = 90, Color = if rauch then RAUCHGLANZ else GLANZ, Transparency = if rauch then NumberSequence.new(0) else kurve(0, 0, 0.14, 0.45, 0.55, 0.72, 0.88, 0.5, 1, 0.15) }, f)
	end
	local s: UIStroke = neu("UIStroke", { Name = "Kante", Color = kante or WEISS, Thickness = 1.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	neu("UIGradient", { Rotation = 75, Transparency = kurve(0, 0.05, 0.35, 0.55, 0.7, 0.7, 1, 0.25) }, s)
	schatten(f, { Name = "Saum", Inset = true, Color = WEISS, Transparency = if rauch then 0.86 else 0.68, BlurRadius = UDim.new(0, 8) })
	schatten(f, { Name = "Schatten", Color = SCHWARZ, Transparency = 0.62, BlurRadius = UDim.new(0, 12), Offset = UDim2.fromOffset(0, 3), ShowBehindParent = false })
	if not rauch then Glas.umrisse(f) end
	return s
end

-- ---------- Fenster ----------
-- Menü, Shop, Belohnung, Kiste: Rauchglas vor unscharfem Bild (Glas.FENSTER). So durchsichtig sind die Teile (0 = dicht, 1 = unsichtbar):
Glas.KARTE = 0.9 -- Zeilen und Karten darauf: ein heller Schleier (weiße Fläche)
Glas.KNOPF = 0.84 -- Knöpfe ohne eigene Farbe (weiße Fläche)
Glas.TON = 0.78 -- Kacheln in einer Farbe (Seltenheit, Freischaltung)
-- Damit man auf klarem Glas lesen kann, wird die Spielwelt dahinter weich unscharf und eine Spur dunkler – wie auf dem iPhone.
-- grund = welches Fenster offen ist; erst wenn keines mehr offen ist, wird das Bild wieder scharf.
local gruende: { [string]: boolean } = {}
local weich: any, ton: any = nil, nil
Glas.unscharfAn = false
Glas.schau = false -- Siegertreppchen: Das Ergebnis-Menü ist dahinter schon offen (aber ausgeblendet), die Sieger soll man scharf sehen
local function unscharfNeu()
	local soll = next(gruende) ~= nil and not Glas.schau and not Glas.inKammer
	if soll == Glas.unscharfAn then return end
	Glas.unscharfAn = soll
	if not weich then
		weich = neu("BlurEffect", { Name = "FensterUnscharf", Size = 0 }, Lighting)
		ton = neu("ColorCorrectionEffect", { Name = "FensterTon" }, Lighting)
	end
	weich.Enabled, ton.Enabled = true, true
	local info = TweenInfo.new(0.2)
	TweenService:Create(weich, info, { Size = if soll then 18 else 0 }):Play()
	TweenService:Create(ton, info, { Brightness = if soll then -0.1 else 0, Contrast = if soll then -0.12 else 0, Saturation = if soll then 0.05 else 0 }):Play()
	if not soll then
		task.delay(0.25, function() -- im Match kostet es dann gar nichts
			if not Glas.unscharfAn then weich.Enabled, ton.Enabled = false, false end
		end)
	end
end
function Glas.unscharf(grund: string, an: boolean)
	gruende[grund] = if an then true else nil
	unscharfNeu()
end
Glas.inKammer = false -- Öffnungsfilm der Truhen: Die Kammer soll man scharf sehen, das ausgeblendete Menü zählt so lange nicht
function Glas.kammer(an: boolean)
	Glas.inKammer = an
	unscharfNeu()
end
function Glas.schauen(an: boolean)
	Glas.schau = an
	unscharfNeu()
end

-- Ring, der sich wie eine Uhr füllt (Nachladen) oder nur ein Stück zeigt (Schadensrichtung). Ohne den Kegel-Verlauf von 2026: ganzer Ring
function Glas.ring(f: Frame, dicke: number, farbe: Color3): (UIStroke, UIGradient?)
	neu("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
	local s: UIStroke = neu("UIStroke", { Name = "Ring", Color = farbe, Thickness = dicke, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	local g: any = nil
	pcall(function()
		local k: any = Instance.new("UIGradient")
		k.Type = (Enum :: any).GradientType.Conical
		k.Parent = s
		g = k
	end)
	return s, g
end

-- ---------- Symbole ----------
-- Kleine Zeichnungen statt schlichter Zeichen (Wunsch von Kaliber96: keine Pfeile, kein Herz): Bananenmagazin, geduckter Roboter, Stiefel mit Düse …
-- Jede besteht aus wenigen Flächen, Maße in Anteilen des Quadrats: Art ("b" Fläche, "x" Aussparung in der Gegenfarbe, "r" Ring, "s" Spitze nach oben),
-- x, y, Breite, Höhe, Drehung, Rundung (Anteil der kürzeren Seite) und Rundung unten, wenn sie anders ist. ab/bis: nur in diesen Stufen zu sehen (Glas.stufe)
-- ton: "n" Schattenseite, "g" Glut (bleibt auch auf der weißen Taste orange), "x" Gegenfarbe; k: Hauptteil mit Licht und Umrisslinie; d: Dicke eines Rings
type Teil = { [any]: any }
local ZEICHEN: { [string]: { Teil } } = {
	feuer = { { "s", 0.5, 0.86, 0.36, 0.36, 180, ton = "g" }, { "s", 0.31, 0.79, 0.19, 0.3, 194, ton = "g" }, { "s", 0.69, 0.79, 0.19, 0.3, 166, ton = "g" }, { "s", 0.5, 0.79, 0.17, 0.24, 180 }, -- Geschoss mit Haifischgesicht und Feuerschweif
		{ "b", 0.5, 0.31, 0.48, 0.66, 0, 0.5, 0.08, k = true }, { "b", 0.65, 0.4, 0.1, 0.4, 0, 0.5, ton = "n" }, { "x", 0.39, 0.25, 0.17, 0.095, 24, 0.3 }, { "x", 0.61, 0.25, 0.17, 0.095, -24, 0.3 },
		{ "x", 0.5, 0.42, 0.34, 0.11, 0, 0.3 }, { "s", 0.42, 0.405, 0.09, 0.08, 180 }, { "s", 0.5, 0.405, 0.09, 0.08, 180 }, { "s", 0.58, 0.405, 0.09, 0.08, 180 }, { "b", 0.5, 0.64, 0.58, 0.11, 0, 0.3, k = true }, dreh = 45 } :: any,
	zielen = { { "r", 0.5, 0.5, 0.8, 0.8, d = 0.1 }, { "r", 0.5, 0.5, 0.42, 0.42, ton = "n", d = 0.035 }, { "s", 0.5, 0.17, 0.2, 0.4, 180 }, { "s", 0.5, 0.83, 0.2, 0.4, 0 }, { "s", 0.17, 0.5, 0.2, 0.4, 90 }, { "s", 0.83, 0.5, 0.2, 0.4, -90 }, -- vier Dornen, in der Mitte glüht das Ziel
		{ "x", 0.5, 0.02, 0.05, 0.12 }, { "x", 0.5, 0.98, 0.05, 0.12 }, { "x", 0.02, 0.5, 0.12, 0.05 }, { "x", 0.98, 0.5, 0.12, 0.05 }, { "b", 0.5, 0.5, 0.17, 0.17, 0, 0.5, ton = "g" } },
	laden = { { "b", 0.52, 0.09, 0.34, 0.15, 0, 0.15 }, { "s", 0.8, 0.09, 0.15, 0.22, 90, ton = "g" }, { "b", 0.3, 0.09, 0.07, 0.19, 0, 0.2 }, { "b", 0.52, 0.27, 0.34, 0.15, 0, 0.15 }, { "s", 0.8, 0.27, 0.15, 0.22, 90, ton = "g" }, { "b", 0.3, 0.27, 0.07, 0.19, 0, 0.2 }, -- Bananenmagazin mit zwei Patronen
		{ "b", 0.33, 0.91, 0.54, 0.16, 22, 0.25, k = true }, { "b", 0.42, 0.75, 0.46, 0.26, 13, 0.1, k = true }, { "b", 0.5, 0.52, 0.46, 0.32, 0, 0.1, k = true },
		{ "x", 0.45, 0.47, 0.24, 0.06, 0, 0.5 }, { "x", 0.45, 0.6, 0.24, 0.06, 2, 0.5 }, { "x", 0.38, 0.75, 0.24, 0.06, 13, 0.5 }, { "b", 0.67, 0.52, 0.07, 0.28, 0, 0.3, ton = "n" } },
	ducken = { { "b", 0.55, 0.13, 0.05, 0.17, 14 }, { "b", 0.57, 0.05, 0.13, 0.13, 0, 0.5, ton = "g" }, { "b", 0.08, 0.68, 0.18, 0.34, 12, 0.4, k = true }, { "b", 0.92, 0.68, 0.18, 0.34, -12, 0.4, k = true }, -- Roboter, flach an den Boden gedrückt
		{ "b", 0.5, 0.76, 0.72, 0.26, 0, 0.35, k = true }, { "b", 0.5, 0.41, 0.72, 0.46, 0, 0.3, k = true }, { "b", 0.5, 0.24, 0.5, 0.06, 0, 0.5, ton = "n" }, { "x", 0.32, 0.41, 0.25, 0.17, 18, 0.3 }, { "x", 0.68, 0.41, 0.25, 0.17, -18, 0.3 },
		{ "b", 0.34, 0.43, 0.1, 0.08, 18, 0.5, ton = "g" }, { "b", 0.66, 0.43, 0.1, 0.08, -18, 0.5, ton = "g" }, { "x", 0.5, 0.77, 0.36, 0.07, 0, 0.4 }, { "b", 0.5, 0.96, 1, 0.08, 0, 0.5 } },
	sprint = { { "s", 0.18, 0.62, 0.32, 0.46, -90, ton = "g" }, { "s", 0.24, 0.41, 0.17, 0.32, -84, ton = "g" }, { "s", 0.24, 0.83, 0.17, 0.32, -96, ton = "g" }, { "s", 0.26, 0.62, 0.15, 0.28, -90 }, -- Stiefel mit Düse und Stollen
		{ "s", 0.5, 0.94, 0.13, 0.14, 180 }, { "s", 0.68, 0.94, 0.13, 0.14, 180 }, { "s", 0.86, 0.94, 0.13, 0.14, 180 },
		{ "b", 0.72, 0.65, 0.56, 0.32, 0, 0.45, 0.1, k = true }, { "b", 0.59, 0.33, 0.38, 0.56, 0, 0.1, k = true }, { "b", 0.59, 0.07, 0.5, 0.14, 0, 0.4, k = true }, { "b", 0.7, 0.83, 0.64, 0.12, 0, 0.3, k = true },
		{ "x", 0.59, 0.24, 0.38, 0.055 }, { "x", 0.59, 0.38, 0.38, 0.055 }, { "x", 0.63, 0.55, 0.3, 0.055, 24 }, { "b", 0.86, 0.63, 0.17, 0.1, 16, 0.5, ton = "n" } },
	springen = { { "s", 0.37, 0.86, 0.22, 0.34, 180, ton = "g" }, { "s", 0.63, 0.86, 0.22, 0.34, 180, ton = "g" }, { "s", 0.37, 0.79, 0.1, 0.18, 180 }, { "s", 0.63, 0.79, 0.1, 0.18, 180 }, -- Roboter mit Rückstoß unter den Füßen
		{ "b", 0.15, 0.36, 0.16, 0.42, -26, 0.45, k = true }, { "b", 0.85, 0.36, 0.16, 0.42, 26, 0.45, k = true }, { "b", 0.37, 0.67, 0.21, 0.13, 0, 0.3, k = true }, { "b", 0.63, 0.67, 0.21, 0.13, 0, 0.3, k = true },
		{ "b", 0.5, 0.49, 0.46, 0.3, 0, 0.2, k = true }, { "b", 0.5, 0.18, 0.5, 0.34, 0, 0.3, k = true }, { "x", 0.38, 0.18, 0.16, 0.12, 18, 0.3 }, { "x", 0.62, 0.18, 0.16, 0.12, -18, 0.3 }, { "x", 0.5, 0.49, 0.18, 0.18, 0, 0.5 }, { "b", 0.5, 0.49, 0.1, 0.1, 0, 0.5, ton = "g" } },
	nutzen = { { "b", 0.5, 0.94, 0.62, 0.13, 0, 0.3, k = true }, { "b", 0.5, 0.79, 0.24, 0.24, 0, 0.15, k = true }, { "s", 0.24, 0.15, 0.24, 0.42, 30 }, { "s", 0.76, 0.15, 0.24, 0.42, -30 }, { "s", 0.35, 0.28, 0.1, 0.18, 130, ton = "n" }, { "s", 0.65, 0.28, 0.1, 0.18, -130, ton = "n" }, -- Greifklaue
		{ "b", 0.18, 0.44, 0.19, 0.4, -20, 0.45, k = true }, { "b", 0.82, 0.44, 0.19, 0.4, 20, 0.45, k = true }, { "b", 0.5, 0.64, 0.62, 0.2, 0, 0.5, k = true }, { "x", 0.5, 0.64, 0.12, 0.12, 0, 0.5 }, { "x", 0.25, 0.63, 0.06, 0.06, 0, 0.5 }, { "x", 0.75, 0.63, 0.06, 0.06, 0, 0.5 },
		{ "b", 0.5, 0.33, 0.21, 0.21, 0, 0.5, ton = "g" }, { "b", 0.46, 0.29, 0.07, 0.07, 0, 0.5 } },
	basis = { { "s", 0.5, 0.85, 0.3, 0.32, 180, ton = "g" }, { "s", 0.5, 0.79, 0.14, 0.2, 180 }, { "s", 0.23, 0.58, 0.28, 0.42, 16 }, { "s", 0.77, 0.58, 0.28, 0.42, -16 }, { "x", 0.33, 0.6, 0.03, 0.2 }, { "x", 0.67, 0.6, 0.03, 0.2 }, -- Rakete mit bösem Blick über der Rampe
		{ "b", 0.5, 0.36, 0.38, 0.68, 0, 0.5, 0.1, k = true }, { "b", 0.62, 0.44, 0.08, 0.4, 0, 0.5, ton = "n" }, { "x", 0.42, 0.29, 0.13, 0.09, 24, 0.3 }, { "x", 0.58, 0.29, 0.13, 0.09, -24, 0.3 }, { "x", 0.5, 0.42, 0.24, 0.05, 0, 0.4 }, { "x", 0.5, 0.56, 0.38, 0.045 },
		{ "b", 0.16, 0.94, 0.34, 0.12, 0, 0.3, k = true }, { "b", 0.84, 0.94, 0.34, 0.12, 0, 0.3, k = true } },
	shop = { { "s", 0.98, 0.31, 0.26, 0.2, 90, ton = "g" }, { "b", 0.19, 0.72, 0.27, 0.52, 15, 0.15, k = true }, { "r", 0.47, 0.62, 0.24, 0.22, d = 0.07 }, { "b", 0.44, 0.58, 0.06, 0.16, -14 }, { "b", 0.41, 0.47, 0.64, 0.15, 0, 0.2, k = true }, -- schwere Pistole mit Mündungsfeuer
		{ "b", 0.45, 0.31, 0.88, 0.26, 0, 0.12, k = true }, { "b", 0.8, 0.15, 0.06, 0.08 }, { "b", 0.07, 0.15, 0.08, 0.08 }, { "x", 0.1, 0.31, 0.035, 0.16, 10 }, { "x", 0.17, 0.31, 0.035, 0.16, 10 }, { "x", 0.24, 0.31, 0.035, 0.16, 10 }, { "x", 0.55, 0.27, 0.24, 0.08, 0, 0.3 }, { "b", 0.52, 0.39, 0.7, 0.04, 0, 0.5, ton = "n" },
		{ "x", 0.16, 0.7, 0.16, 0.035, 15 }, { "x", 0.14, 0.78, 0.16, 0.035, 15 }, { "x", 0.12, 0.86, 0.16, 0.035, 15 } },
	tafel = { { "s", 0.33, 0.06, 0.15, 0.18 }, { "s", 0.5, 0.03, 0.17, 0.22 }, { "s", 0.67, 0.06, 0.15, 0.18 }, { "r", 0.15, 0.32, 0.26, 0.3, d = 0.075 }, { "r", 0.85, 0.32, 0.26, 0.3, d = 0.075 }, { "b", 0.5, 0.71, 0.16, 0.24, k = true }, -- Pokal mit Zackenkrone und finsterem Blick
		{ "b", 0.5, 0.37, 0.62, 0.5, 0, 0.08, 0.5, k = true }, { "b", 0.5, 0.17, 0.72, 0.11, 0, 0.4, k = true }, { "x", 0.37, 0.35, 0.2, 0.13, 20, 0.3 }, { "x", 0.63, 0.35, 0.2, 0.13, -20, 0.3 }, { "b", 0.385, 0.36, 0.08, 0.065, 20, 0.5, ton = "g" }, { "b", 0.615, 0.36, 0.08, 0.065, -20, 0.5, ton = "g" }, { "x", 0.5, 0.5, 0.24, 0.05, 0, 0.4 },
		{ "b", 0.5, 0.81, 0.42, 0.1, 0, 0.3, k = true }, { "b", 0.5, 0.93, 0.7, 0.15, 0, 0.25, k = true } },
	menue = { { "b", 0.5, 0.5, 0.22, 1, 0, 0.18 }, { "b", 0.5, 0.5, 0.22, 1, 45, 0.18 }, { "b", 0.5, 0.5, 0.22, 1, 90, 0.18 }, { "b", 0.5, 0.5, 0.22, 1, 135, 0.18 }, { "b", 0.5, 0.5, 0.78, 0.78, 0, 0.5, k = true }, { "x", 0.5, 0.5, 0.56, 0.56, 0, 0.5 }, -- schweres Zahnrad, in dem jemand wohnt
		{ "s", 0.38, 0.45, 0.13, 0.2, 116, ton = "g" }, { "s", 0.62, 0.45, 0.13, 0.2, -116, ton = "g" }, { "b", 0.5, 0.63, 0.26, 0.07, 0, 0.3 }, { "x", 0.44, 0.63, 0.025, 0.07 }, { "x", 0.5, 0.63, 0.025, 0.07 }, { "x", 0.56, 0.63, 0.025, 0.07 } },
	welt = { { "x", 0.5, 0.5, 0.92, 0.92, 0, 0.5 }, { "b", 0.31, 0.29, 0.34, 0.21, -26, 0.45, k = true }, { "b", 0.25, 0.42, 0.17, 0.2, 14, 0.45 }, { "b", 0.37, 0.67, 0.18, 0.34, -14, 0.5, k = true }, { "b", 0.62, 0.21, 0.24, 0.13, 14, 0.5 }, { "b", 0.68, 0.42, 0.34, 0.25, 10, 0.45, k = true }, -- Weltkugel mit Kontinenten (Sprache wählen)
		{ "b", 0.64, 0.61, 0.17, 0.28, 14, 0.5, k = true }, { "b", 0.83, 0.68, 0.1, 0.13, -20, 0.5, ton = "n" }, { "b", 0.5, 0.88, 0.3, 0.06, 0, 0.5, ton = "n" }, { "r", 0.5, 0.5, 0.92, 0.92, d = 0.07 } },
	-- Der eigene Roboter neben dem Lebensbalken: Er nimmt sichtbar Schaden. Stufe 0 heil, 1 angeschlagen (Risse), 2 schwer beschädigt (ein Auge erloschen, Blech abgeplatzt), 3 zerstört (beide aus, Kiefer hängt)
	kopf = { { "b", 0.5, 0.13, 0.08, 0.18, bis = 2 }, { "b", 0.5, 0.06, 0.17, 0.17, 0, 0.5, bis = 2 }, { "b", 0.6, 0.15, 0.08, 0.16, 62, ab = 3 }, { "b", 0.05, 0.55, 0.13, 0.34, 0, 0.35, k = true }, { "b", 0.95, 0.55, 0.13, 0.34, 0, 0.35, k = true },
		{ "b", 0.5, 0.82, 0.62, 0.3, 0, 0.2, k = true, bis = 2 }, { "b", 0.47, 0.88, 0.62, 0.26, 10, 0.2, k = true, ab = 3 }, { "b", 0.5, 0.49, 0.84, 0.56, 0, 0.26, k = true }, { "b", 0.5, 0.26, 0.5, 0.055, 0, 0.5, ton = "n", bis = 0 },
		{ "x", 0.29, 0.5, 0.32, 0.22, 16, 0.25 }, { "x", 0.71, 0.5, 0.32, 0.22, -16, 0.25 }, { "b", 0.31, 0.52, 0.13, 0.11, 16, 0.4, ton = "g", bis = 2 }, { "b", 0.69, 0.52, 0.13, 0.11, -16, 0.4, ton = "g", bis = 1 },
		{ "x", 0.5, 0.84, 0.48, 0.13, 0, 0.3, bis = 2 }, { "x", 0.46, 0.9, 0.48, 0.14, 10, 0.3, ab = 3 }, { "b", 0.39, 0.84, 0.045, 0.13 }, { "b", 0.5, 0.84, 0.045, 0.13, bis = 1 }, { "b", 0.61, 0.84, 0.045, 0.13, bis = 2 },
		{ "x", 0.56, 0.27, 0.05, 0.16, 28, ab = 1 }, { "x", 0.56, 0.38, 0.05, 0.13, -34, ab = 1 }, { "x", 0.17, 0.72, 0.05, 0.16, 58, ab = 1 }, -- Risse
		{ "s", 0.76, 0.32, 0.17, 0.2, 225, ton = "x", ab = 2 }, { "x", 0.86, 0.68, 0.05, 0.18, -32, ab = 2 }, { "b", 0.71, 0.46, 0.34, 0.07, 6, 0.3, ab = 2 }, -- Ecke weggesprengt, das Lid fällt zu
		{ "b", 0.29, 0.46, 0.34, 0.07, -6, 0.3, ab = 3 }, { "s", 0.26, 0.3, 0.14, 0.17, 135, ton = "x", ab = 3 } } :: any,
}
Glas.ZEICHEN = ZEICHEN
Glas.ZEICHEN.granate = { { "r", 0.8, 0.2, 0.26, 0.26, d = 0.07 }, { "b", 0.68, 0.42, 0.09, 0.46, -14, 0.4, ton = "n" }, { "b", 0.46, 0.62, 0.56, 0.68, 0, 0.3, k = true }, { "b", 0.46, 0.2, 0.28, 0.18, 0, 0.2, k = true },
	{ "x", 0.46, 0.5, 0.5, 0.05, 0, 0.5 }, { "x", 0.46, 0.76, 0.5, 0.05, 0, 0.5 }, { "b", 0.46, 0.63, 0.5, 0.12, 0, 0.3, ton = "g" }, { "x", 0.33, 0.62, 0.05, 0.56, 0, 0.5 }, { "x", 0.59, 0.62, 0.05, 0.56, 0, 0.5 } } :: any -- [B]
-- Aussparungen leuchten in der Gegenfarbe: dunkel auf heller Zeichnung, hell auf dunkler
local function gegen(farbe: Color3): Color3
	return if farbe.R + farbe.G + farbe.B > 1.5 then TINTE else WEISS
end
-- Die vier Töne einer Zeichnung, erkannt am Namen des Teils: „Loch“ Aussparung, „Schatten“ abgewandte Seite, „Glut“ bleibt immer glühend, alles andere die Farbe selbst
local GLUT = Color3.fromRGB(255, 92, 26)
local function tonVon(name: string, farbe: Color3): Color3
	return if name == "Loch" then gegen(farbe) elseif name == "Schatten" then farbe:Lerp(gegen(farbe), 0.36) elseif name == "Glut" then GLUT else farbe
end

-- Symbol in die Mitte eines Kastens zeichnen; seite = Kantenlänge in Bildpunkten
function Glas.symbol(eltern: Instance, art: string, seite: number, farbe: Color3?, z: number?): Frame
	local teile: any = ZEICHEN[art]
	local c = farbe or WEISS
	local k: Frame = neu("Frame", { Name = "Symbol", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(seite, seite), Rotation = teile.dreh or 0, ZIndex = z or 2 }, eltern)
	k:SetAttribute("Art", art)
	for _, t in ipairs(teile) do
		local ring, spitze = t[1] == "r", t[1] == "s"
		local name = if t[1] == "x" or t.ton == "x" then "Loch" elseif t.ton == "n" then "Schatten" elseif t.ton == "g" then "Glut" elseif ring then "Ring" else "Balken"
		local farbton = tonVon(name, c)
		local f: Frame = neu("Frame", { Name = if spitze and name == "Balken" then "Spitze" else name, BackgroundColor3 = farbton, BackgroundTransparency = if ring or spitze then 1 else 0, BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(t[2], t[3]), Size = UDim2.fromScale(t[4], t[5]), Rotation = t[6] or 0, ZIndex = z or 2 }, k)
		if ring then
			f:SetAttribute("Dicke", t.d or 0.09)
			Glas.ring(f, math.max(1.2, seite * (t.d or 0.09)), farbton)
		elseif spitze then
			-- gleichschenkliges Dreieck aus zwei halben Flächen: Ein harter Verlauf schneidet jede schräg ab
			local w = math.deg(math.atan2(t[4] * 0.52, t[5]))
			for s = 0, 1 do
				local h = neu("Frame", { Name = name, BackgroundColor3 = farbton, BorderSizePixel = 0, Position = UDim2.fromScale(s * 0.48, 0), Size = UDim2.fromScale(0.52, 1), ZIndex = z or 2 }, f) -- in der Mitte überlappen sie, sonst bliebe dort ein Spalt
				neu("UIGradient", { Rotation = if s == 0 then w else 180 - w, Transparency = kurve(0, 1, 0.49, 1, 0.51, 0, 1, 0) }, h)
			end
		elseif t[7] then
			local ecke: any = neu("UICorner", { CornerRadius = UDim.new(t[7], 0) }, f)
			if t[8] then
				pcall(function() ecke.BottomLeftRadius, ecke.BottomRightRadius = UDim.new(t[8], 0), UDim.new(t[8], 0) end)
			end
		end
		if t.k then -- Hauptteil: Licht von oben links, dunkle Umrisslinie
			neu("UIGradient", { Rotation = 60 - (t[6] or 0) - (teile.dreh or 0), Color = ColorSequence.new(WEISS, Color3.fromRGB(186, 194, 214)) }, f)
			f:SetAttribute("Dicke", 0.032)
			neu("UIStroke", { Name = "Umriss", Color = gegen(c), Transparency = 0.12, Thickness = math.max(0.8, seite * 0.032), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
		end
		local ab: number, bis: number = tonumber(t.ab) or 0, tonumber(t.bis) or 9
		if ab > 0 or bis < 9 then
			f:SetAttribute("Ab", ab)
			f:SetAttribute("Bis", bis)
			f.Visible = ab == 0
		end
	end
	return k
end
function Glas.faerben(symbol: Instance, farbe: Color3)
	for _, f in symbol:GetDescendants() do
		if f:IsA("Frame") then
			f.BackgroundColor3 = tonVon(f.Name, farbe)
			local s = f:FindFirstChildOfClass("UIStroke")
			if s then s.Color = if s.Name == "Umriss" then gegen(farbe) else tonVon(f.Name, farbe) end
		end
	end
end
-- Zeichnung mit Stufen (Robotergesicht): zeigt nur die Teile dieser Stufe
function Glas.stufe(symbol: Instance, n: number)
	if symbol:GetAttribute("Stufe") == n then return end
	symbol:SetAttribute("Stufe", n)
	for _, f in symbol:GetChildren() do
		local ab, bis = tonumber(f:GetAttribute("Ab")), tonumber(f:GetAttribute("Bis"))
		if ab and bis then (f :: any).Visible = n >= ab and n <= bis end
	end
end

-- ---------- Tasten am Handy ----------
type Taste = { b: any, an: boolean, finger: InputObject?, durch: number, farbe: Color3, verlauf: UIGradient, masse: UIScale, wort: TextLabel, seite: number }
local tasten: { [any]: Taste } = {}
local woerterAn = true
local KLAR = 0.82 -- so durchsichtig ist eine Taste in Ruhe

local function zeigen(t: Taste)
	t.b.BackgroundColor3 = if t.an then WEISS else t.farbe
	t.verlauf.Enabled = not t.an -- eingeschaltet ist die Taste gleichmäßig weiß
	local ziel = if t.an then (if t.finger then 0.35 else 0.12) elseif t.finger then 0.45 else t.durch
	TweenService:Create(t.b, TweenInfo.new(0.12), { BackgroundTransparency = ziel }):Play()
	TweenService:Create(t.masse, TweenInfo.new(0.12), { Scale = if t.finger then 0.92 else 1 }):Play()
end
local function einpassen(t: Taste)
	local s = t.b:FindFirstChild("Symbol")
	if not s then return end
	local wort = woerterAn and t.seite >= 40 -- auf einer kleinen Taste (MENÜ während der Kartenwahl am Handy) wäre es nicht zu lesen
	local kante = math.floor(t.seite * (if wort then 0.5 else 0.6))
	s.Size = UDim2.fromOffset(kante, kante)
	s.Position = UDim2.new(0.5, 0, 0.5, if wort then -math.floor(t.seite * 0.09) else 0)
	for _, f in s:GetChildren() do
		local r = f:FindFirstChildOfClass("UIStroke")
		if r then r.Thickness = math.max(0.8, kante * (tonumber(f:GetAttribute("Dicke")) or 0.09)) end
	end
	t.wort.Visible = wort
end

-- Losgelassen wird überall: Wer beim Feuern mit dem Finger zielt, rutscht vom Knopf – er leuchtet trotzdem, bis der Finger weg ist
UserInputService.InputEnded:Connect(function(i: InputObject)
	for _, t in tasten do
		if t.finger == i then
			t.finger = nil
			zeigen(t)
		end
	end
end)

-- Klares Glas mit Symbol. wort = Beschriftung, die Neulinge in den ersten Matches zusätzlich sehen
function Glas.taste(b: any, art: string, wort: string, farbe: Color3?)
	b.AutoButtonColor = false
	b.BorderSizePixel = 0
	b.BackgroundColor3 = farbe or WEISS
	b.BackgroundTransparency = KLAR
	neu("UICorner", { CornerRadius = UDim.new(1, 0) }, b)
	local verlauf: UIGradient = neu("UIGradient", { Name = "Verlauf", Rotation = 90, Transparency = kurve(0, 0, 0.5, 0.35, 1, 0.1) }, b)
	local s = neu("UIStroke", { Name = "Kante", Color = WEISS, Thickness = 1.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	neu("UIGradient", { Rotation = 65, Transparency = kurve(0, 0.08, 0.3, 0.6, 0.7, 0.74, 1, 0.25) }, s)
	schatten(b, { Name = "Saum", Inset = true, Color = WEISS, Transparency = 0.62, BlurRadius = UDim.new(0, 9), ZIndex = 2 })
	schatten(b, { Name = "Schatten", Color = SCHWARZ, Transparency = 0.62, BlurRadius = UDim.new(0, 14), Offset = UDim2.fromOffset(0, 3), ShowBehindParent = false, ZIndex = 1 })
	Glas.symbol(b, art, 26, WEISS, 3)
	local l: TextLabel = neu("TextLabel", { Name = "Wort", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.86), Size = UDim2.fromScale(0.74, 0.2), Text = wort, TextScaled = true,
		Font = Enum.Font.GothamBold, TextColor3 = WEISS, TextStrokeTransparency = 0.7, ZIndex = 3 }, b)
	neu("UITextSizeConstraint", { MaxTextSize = 11, MinTextSize = 6 }, l)
	local t: Taste = { b = b, an = false, finger = nil, durch = KLAR, farbe = farbe or WEISS, verlauf = verlauf, masse = neu("UIScale", { Scale = 1 }, b), wort = l, seite = 56 }
	tasten[b] = t
	b.InputBegan:Connect(function(i: InputObject)
		if i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		t.finger = i
		zeigen(t)
	end)
	b.Destroying:Connect(function() tasten[b] = nil end)
	einpassen(t)
end
-- Eingeschaltet (Zielen, Ducken, Sprint): weiße Taste mit dunklem Symbol, wie ein Schalter im Kontrollzentrum
function Glas.an(b: any, an: boolean)
	local t = tasten[b]
	if not t or t.an == an then return end
	t.an = an
	local s = b:FindFirstChild("Symbol")
	if s then Glas.faerben(s, if an then TINTE else WEISS) end
	t.wort.TextColor3 = if an then TINTE else WEISS
	t.wort.TextStrokeTransparency = if an then 1 else 0.7
	zeigen(t)
end
function Glas.istAn(b: any): boolean
	local t = tasten[b]
	return t ~= nil and t.an
end
-- Neue Größe (Hud.anordnen): Symbol und Schrift wachsen mit
function Glas.groesse(b: any, seite: number)
	local t = tasten[b]
	if not t or t.seite == seite then return end
	t.seite = seite
	einpassen(t)
end
-- Anderes Symbol und Wort auf derselben Taste (BASIS im Raketenkrieg, SHOP bei Zombies)
function Glas.wechseln(b: any, art: string, wort: string)
	local t = tasten[b]
	local s = b:FindFirstChild("Symbol")
	if not t or not s or s:GetAttribute("Art") == art then return end
	s:Destroy()
	Glas.symbol(b, art, 26, if t.an then TINTE else WEISS, 3)
	t.wort.Text = wort
	einpassen(t)
end
-- Beschriftung unter den Symbolen: nur für Neulinge
function Glas.woerter(an: boolean)
	if an == woerterAn then return end
	woerterAn = an
	for _, t in tasten do einpassen(t) end
end

return Glas
