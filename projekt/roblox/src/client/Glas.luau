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
Glas.OBEN = Color3.fromRGB(62, 75, 106) -- Farbe des dunklen Glases oben; der Verlauf führt nach unten auf fast Schwarz
Glas.GRUND = Color3.fromRGB(20, 26, 40) -- dasselbe Glas ohne Verlauf (für Beschriftungen: Dort würde der Verlauf auch die Schrift färben)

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
-- Dunkles Glas für alles, worauf Text steht. r = Eckenradius (nil = ganz rund), kante = Farbe der Lichtkante. Gibt die Kante zurück
function Glas.tafel(f: any, r: number?, kante: Color3?, durch: number?): UIStroke
	local schrift = f:IsA("TextLabel") or f:IsA("TextButton")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = if schrift then Glas.GRUND else Glas.OBEN
	f.BackgroundTransparency = durch or 0.36
	neu("UICorner", { CornerRadius = if r then UDim.new(0, r) else UDim.new(1, 0) }, f)
	if not schrift then neu("UIGradient", { Name = "Verlauf", Rotation = 90, Color = ColorSequence.new(WEISS, Color3.fromRGB(58, 62, 74)) }, f) end
	local s: UIStroke = neu("UIStroke", { Name = "Kante", Color = kante or WEISS, Thickness = 1.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	neu("UIGradient", { Rotation = 80, Transparency = kurve(0, 0.28, 0.4, 0.74, 0.75, 0.86, 1, 0.6) }, s)
	schatten(f, { Color = SCHWARZ, Transparency = 0.6, BlurRadius = UDim.new(0, 12), Offset = UDim2.fromOffset(0, 4), ShowBehindParent = false })
	return s
end

-- ---------- Fenster ----------
-- Menü, Shop, Punktetafel, Belohnung, Kiste: dasselbe Glas, nur klarer. So durchsichtig sind die Teile (0 = dicht, 1 = unsichtbar):
Glas.FENSTER = 0.44 -- das Fenster selbst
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
	local soll = next(gruende) ~= nil and not Glas.schau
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
-- Kleine Zeichnungen statt schlichter Zeichen (Wunsch von Kaliber96: keine Pfeile, kein Herz): Magazin, geduckter Roboter, Stiefel mit Düse …
-- Jede besteht aus wenigen Flächen, Maße in Anteilen des Quadrats: Art ("b" Fläche, "x" Aussparung in der Gegenfarbe, "r" Ring, "s" Spitze nach oben),
-- x, y, Breite, Höhe, Drehung, Rundung (Anteil der kürzeren Seite) und Rundung unten, wenn sie anders ist. ab/bis: nur in diesen Stufen zu sehen (Glas.stufe)
type Teil = { [any]: any }
local ZEICHEN: { [string]: { Teil } } = {
	feuer = { { "b", 0.5, 0.17, 0.34, 0.42, 0, 0.5 }, { "b", 0.5, 0.42, 0.34, 0.32, 0, 0.06 }, { "x", 0.5, 0.3, 0.34, 0.045 }, { "b", 0.5, 0.61, 0.42, 0.09, 0, 0.3 }, -- Geschoss mit Feuerschweif
		{ "s", 0.5, 0.86, 0.2, 0.36, 180 }, { "s", 0.35, 0.79, 0.13, 0.22, 180 }, { "s", 0.65, 0.79, 0.13, 0.22, 180 }, dreh = 45 } :: any,
	zielen = { { "r", 0.5, 0.5, 0.72, 0.72 }, { "s", 0.5, 0.16, 0.15, 0.36, 180 }, { "s", 0.5, 0.84, 0.15, 0.36, 0 }, { "s", 0.16, 0.5, 0.15, 0.36, 90 }, { "s", 0.84, 0.5, 0.15, 0.36, -90 }, { "b", 0.5, 0.5, 0.12, 0.12, 0, 0.5 } }, -- vier Dornen auf den Punkt
	laden = { { "b", 0.5, 0.66, 0.48, 0.6, 0, 0.12 }, { "b", 0.5, 0.95, 0.62, 0.1, 0, 0.4 }, { "x", 0.5, 0.55, 0.28, 0.065, 0, 0.5 }, { "x", 0.5, 0.69, 0.28, 0.065, 0, 0.5 }, { "x", 0.5, 0.83, 0.28, 0.065, 0, 0.5 }, -- Magazin mit zwei Patronen
		{ "b", 0.42, 0.27, 0.36, 0.14, 0, 0.15 }, { "b", 0.65, 0.27, 0.26, 0.14, 0, 0.5 }, { "x", 0.59, 0.27, 0.035, 0.14 }, { "b", 0.42, 0.08, 0.36, 0.14, 0, 0.15 }, { "b", 0.65, 0.08, 0.26, 0.14, 0, 0.5 }, { "x", 0.59, 0.08, 0.035, 0.14 }, dreh = 12 } :: any,
	ducken = { { "b", 0.5, 0.17, 0.055, 0.2 }, { "b", 0.5, 0.08, 0.14, 0.14, 0, 0.5 }, { "b", 0.5, 0.42, 0.62, 0.38, 0, 0.3 }, { "x", 0.36, 0.41, 0.17, 0.12, 16, 0.3 }, { "x", 0.64, 0.41, 0.17, 0.12, -16, 0.3 }, -- Roboter, flach an den Boden gedrückt
		{ "b", 0.5, 0.75, 0.9, 0.22, 0, 0.45 }, { "x", 0.5, 0.74, 0.3, 0.06, 0, 0.5 }, { "b", 0.5, 0.95, 1, 0.075, 0, 0.5 } },
	sprint = { { "b", 0.64, 0.05, 0.42, 0.1, 0, 0.4 }, { "b", 0.64, 0.32, 0.32, 0.5, 0, 0.1 }, { "b", 0.72, 0.63, 0.52, 0.28, 0, 0.45, 0.1 }, { "b", 0.7, 0.83, 0.62, 0.1, 0, 0.4 }, { "x", 0.64, 0.22, 0.32, 0.05 }, { "x", 0.64, 0.34, 0.32, 0.05 }, -- Stiefel mit Düse
		{ "s", 0.23, 0.63, 0.26, 0.46, -90 }, { "s", 0.31, 0.45, 0.14, 0.28, -90 }, { "s", 0.31, 0.81, 0.14, 0.28, -90 } },
	springen = { { "b", 0.5, 0.17, 0.36, 0.27, 0, 0.3 }, { "x", 0.41, 0.17, 0.1, 0.08, 14, 0.3 }, { "x", 0.59, 0.17, 0.1, 0.08, -14, 0.3 }, { "b", 0.5, 0.46, 0.38, 0.27, 0, 0.2 }, { "x", 0.5, 0.45, 0.12, 0.12, 0, 0.5 }, -- Roboter mit Rückstoß unter den Füßen
		{ "b", 0.2, 0.32, 0.12, 0.38, -24, 0.5 }, { "b", 0.8, 0.32, 0.12, 0.38, 24, 0.5 }, { "b", 0.4, 0.64, 0.18, 0.09, 0, 0.3 }, { "b", 0.6, 0.64, 0.18, 0.09, 0, 0.3 }, { "s", 0.4, 0.84, 0.18, 0.32, 180 }, { "s", 0.6, 0.84, 0.18, 0.32, 180 } },
	nutzen = { { "b", 0.5, 0.94, 0.5, 0.11, 0, 0.3 }, { "b", 0.5, 0.77, 0.18, 0.28, 0, 0.15 }, { "b", 0.5, 0.59, 0.44, 0.17, 0, 0.5 }, { "x", 0.5, 0.59, 0.08, 0.08, 0, 0.5 }, { "b", 0.23, 0.44, 0.14, 0.38, -22, 0.5 }, { "b", 0.77, 0.44, 0.14, 0.38, 22, 0.5 }, -- Greifer
		{ "s", 0.27, 0.15, 0.17, 0.36, 24 }, { "s", 0.73, 0.15, 0.17, 0.36, -24 }, { "b", 0.5, 0.28, 0.19, 0.19, 45, 0.12 } },
	basis = { { "s", 0.5, 0.1, 0.3, 0.22 }, { "b", 0.5, 0.41, 0.3, 0.44, 0, 0.06 }, { "x", 0.5, 0.31, 0.14, 0.14, 0, 0.5 }, { "x", 0.5, 0.49, 0.3, 0.05 }, { "s", 0.28, 0.56, 0.2, 0.34, 14 }, { "s", 0.72, 0.56, 0.2, 0.34, -14 }, { "b", 0.5, 0.67, 0.22, 0.08, 0, 0.2 }, -- Rakete über der Rampe
		{ "s", 0.5, 0.84, 0.22, 0.26, 180 }, { "b", 0.17, 0.95, 0.34, 0.09, 0, 0.3 }, { "b", 0.83, 0.95, 0.34, 0.09, 0, 0.3 } },
	shop = { { "b", 0.46, 0.35, 0.84, 0.22, 0, 0.14 }, { "b", 0.82, 0.22, 0.05, 0.07 }, { "b", 0.38, 0.5, 0.56, 0.12, 0, 0.2 }, { "b", 0.17, 0.7, 0.23, 0.48, 14, 0.15 }, { "r", 0.45, 0.63, 0.22, 0.2 }, { "b", 0.43, 0.59, 0.05, 0.14, -14 }, -- Pistole
		{ "x", 0.12, 0.35, 0.03, 0.13 }, { "x", 0.19, 0.35, 0.03, 0.13 }, { "x", 0.26, 0.35, 0.03, 0.13 }, { "x", 0.5, 0.31, 0.2, 0.06, 0, 0.3 }, { "s", 0.95, 0.35, 0.16, 0.14, 90 } },
	tafel = { { "b", 0.5, 0.07, 0.66, 0.1, 0, 0.4 }, { "b", 0.5, 0.31, 0.54, 0.46, 0, 0.06, 0.5 }, { "r", 0.17, 0.25, 0.24, 0.28 }, { "r", 0.83, 0.25, 0.24, 0.28 }, { "x", 0.4, 0.27, 0.15, 0.1, 16, 0.3 }, { "x", 0.6, 0.27, 0.15, 0.1, -16, 0.3 }, -- Pokal mit finsterem Blick
		{ "b", 0.5, 0.63, 0.13, 0.22 }, { "b", 0.5, 0.78, 0.36, 0.1, 0, 0.3 }, { "b", 0.5, 0.92, 0.6, 0.13, 0, 0.25 } },
	menue = { { "b", 0.38, 0.17, 0.5, 0.2, 0, 0.12 }, { "b", 0.74, 0.17, 0.4, 0.2, 0, 0.5 }, { "b", 0.09, 0.17, 0.07, 0.25, 0, 0.3 }, { "x", 0.63, 0.17, 0.04, 0.2 }, -- drei Patronen im Gurt
		{ "b", 0.38, 0.5, 0.5, 0.2, 0, 0.12 }, { "b", 0.74, 0.5, 0.4, 0.2, 0, 0.5 }, { "b", 0.09, 0.5, 0.07, 0.25, 0, 0.3 }, { "x", 0.63, 0.5, 0.04, 0.2 },
		{ "b", 0.38, 0.83, 0.5, 0.2, 0, 0.12 }, { "b", 0.74, 0.83, 0.4, 0.2, 0, 0.5 }, { "b", 0.09, 0.83, 0.07, 0.25, 0, 0.3 }, { "x", 0.63, 0.83, 0.04, 0.2 } },
	welt = { { "r", 0.5, 0.5, 0.88, 0.88 }, { "r", 0.5, 0.5, 0.38, 0.88 }, { "b", 0.5, 0.5, 0.88, 0.07 }, { "b", 0.5, 0.27, 0.7, 0.06 }, { "b", 0.5, 0.73, 0.7, 0.06 } }, -- Weltkugel (Sprache wählen)
	-- Der eigene Roboter neben dem Lebensbalken: Er nimmt sichtbar Schaden. Stufe 0 heil, 1 angeschlagen (Riss), 2 schwer beschädigt (ein Auge aus), 3 zerstört
	kopf = { { "b", 0.5, 0.12, 0.08, 0.2 }, { "b", 0.5, 0.06, 0.17, 0.17, 0, 0.5, bis = 2 }, { "b", 0.03, 0.57, 0.1, 0.3, 0, 0.4 }, { "b", 0.97, 0.57, 0.1, 0.3, 0, 0.4 }, { "b", 0.5, 0.59, 0.86, 0.72, 0, 0.22 },
		{ "x", 0.3, 0.52, 0.27, 0.19, 14, 0.25, bis = 2 }, { "x", 0.7, 0.52, 0.27, 0.19, -14, 0.25, bis = 1 }, { "x", 0.5, 0.81, 0.5, 0.11, 0, 0.3 }, { "b", 0.4, 0.81, 0.04, 0.11 }, { "b", 0.5, 0.81, 0.04, 0.11 }, { "b", 0.6, 0.81, 0.04, 0.11 },
		{ "x", 0.57, 0.28, 0.06, 0.15, 28, ab = 1 }, { "x", 0.57, 0.39, 0.06, 0.14, -34, ab = 1 }, { "x", 0.62, 0.48, 0.05, 0.1, 20, ab = 1, bis = 1 },
		{ "x", 0.7, 0.52, 0.32, 0.075, 45, ab = 2 }, { "x", 0.7, 0.52, 0.32, 0.075, -45, ab = 2 }, { "x", 0.13, 0.76, 0.2, 0.06, -30, ab = 2 }, { "x", 0.22, 0.69, 0.12, 0.06, 40, ab = 2 },
		{ "x", 0.3, 0.52, 0.32, 0.075, 45, ab = 3 }, { "x", 0.3, 0.52, 0.32, 0.075, -45, ab = 3 } } :: any,
}
Glas.ZEICHEN = ZEICHEN
-- Aussparungen leuchten in der Gegenfarbe: dunkel auf heller Zeichnung, hell auf dunkler
local function gegen(farbe: Color3): Color3
	return if farbe.R + farbe.G + farbe.B > 1.5 then TINTE else WEISS
end

-- Symbol in die Mitte eines Kastens zeichnen; seite = Kantenlänge in Bildpunkten
function Glas.symbol(eltern: Instance, art: string, seite: number, farbe: Color3?, z: number?): Frame
	local teile: any = ZEICHEN[art]
	local c = farbe or WEISS
	local k: Frame = neu("Frame", { Name = "Symbol", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(seite, seite), Rotation = teile.dreh or 0, ZIndex = z or 2 }, eltern)
	k:SetAttribute("Art", art)
	for _, t in ipairs(teile) do
		local ring, spitze, loch = t[1] == "r", t[1] == "s", t[1] == "x"
		local f: Frame = neu("Frame", { Name = if ring then "Ring" elseif loch then "Loch" elseif spitze then "Spitze" else "Balken", BackgroundColor3 = if loch then gegen(c) else c, BackgroundTransparency = if ring or spitze then 1 else 0, BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(t[2], t[3]), Size = UDim2.fromScale(t[4], t[5]), Rotation = t[6] or 0, ZIndex = z or 2 }, k)
		if ring then
			Glas.ring(f, math.max(1.5, seite * 0.09), c)
		elseif spitze then
			-- gleichschenkliges Dreieck aus zwei halben Flächen: Ein harter Verlauf schneidet jede schräg ab
			local w = math.deg(math.atan2(t[4] * 0.52, t[5]))
			for s = 0, 1 do
				local h = neu("Frame", { Name = "Balken", BackgroundColor3 = c, BorderSizePixel = 0, Position = UDim2.fromScale(s * 0.48, 0), Size = UDim2.fromScale(0.52, 1), ZIndex = z or 2 }, f) -- in der Mitte überlappen sie, sonst bliebe dort ein Spalt
				neu("UIGradient", { Rotation = if s == 0 then w else 180 - w, Transparency = kurve(0, 1, 0.49, 1, 0.51, 0, 1, 0) }, h)
			end
		elseif t[7] then
			local ecke: any = neu("UICorner", { CornerRadius = UDim.new(t[7], 0) }, f)
			if t[8] then
				pcall(function() ecke.BottomLeftRadius, ecke.BottomRightRadius = UDim.new(t[8], 0), UDim.new(t[8], 0) end)
			end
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
			f.BackgroundColor3 = if f.Name == "Loch" then gegen(farbe) else farbe
			local s = f:FindFirstChildOfClass("UIStroke")
			if s then s.Color = farbe end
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
	local kante = math.floor(t.seite * (if woerterAn then 0.4 else 0.46))
	s.Size = UDim2.fromOffset(kante, kante)
	s.Position = UDim2.new(0.5, 0, 0.5, if woerterAn then -math.floor(t.seite * 0.09) else 0)
	for _, f in s:GetChildren() do
		local r = f:FindFirstChildOfClass("UIStroke")
		if r then r.Thickness = math.max(1.5, kante * 0.09) end
	end
	t.wort.Visible = woerterAn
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
