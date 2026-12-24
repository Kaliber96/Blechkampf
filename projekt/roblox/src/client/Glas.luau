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
-- Jedes Symbol besteht aus wenigen Flächen, Maße in Anteilen des Quadrats: Art ("b" Balken, "r" Ring), x, y, Breite, Höhe, Drehung,
-- Rundung (Anteil der kürzeren Seite) und Rundung unten, wenn sie anders ist
type Teil = { any }
local ZEICHEN: { [string]: { Teil } } = {
	feuer = { { "b", 0.5, 0.37, 0.32, 0.5, 0, 0.5, 0.06 }, { "b", 0.5, 0.76, 0.32, 0.15, 0, 0.2 }, dreh = 38 } :: any, -- Patrone
	zielen = { { "r", 0.5, 0.5, 0.6, 0.6 }, { "b", 0.5, 0.13, 0.08, 0.22, 0, 0.5 }, { "b", 0.5, 0.87, 0.08, 0.22, 0, 0.5 }, { "b", 0.13, 0.5, 0.22, 0.08, 0, 0.5 }, { "b", 0.87, 0.5, 0.22, 0.08, 0, 0.5 }, { "b", 0.5, 0.5, 0.12, 0.12, 0, 0.5 } },
	laden = { { "o", 0.5, 0.52, 0.66, 0.66 }, { "b", 0.735, 0.17, 0.3, 0.1, 8, 0.5 }, { "b", 0.83, 0.3, 0.1, 0.3, 8, 0.5 } }, -- Kreispfeil
	ducken = { { "b", 0.35, 0.33, 0.44, 0.12, 35, 0.5 }, { "b", 0.65, 0.33, 0.44, 0.12, -35, 0.5 }, { "b", 0.35, 0.66, 0.44, 0.12, 35, 0.5 }, { "b", 0.65, 0.66, 0.44, 0.12, -35, 0.5 } },
	sprint = { { "b", 0.33, 0.36, 0.42, 0.12, 45, 0.5 }, { "b", 0.33, 0.64, 0.42, 0.12, -45, 0.5 }, { "b", 0.66, 0.36, 0.42, 0.12, 45, 0.5 }, { "b", 0.66, 0.64, 0.42, 0.12, -45, 0.5 } },
	springen = { { "b", 0.355, 0.33, 0.46, 0.13, -42, 0.5 }, { "b", 0.645, 0.33, 0.46, 0.13, 42, 0.5 }, { "b", 0.5, 0.54, 0.13, 0.66, 0, 0.5 } },
	nutzen = { { "r", 0.5, 0.5, 0.66, 0.66 }, { "b", 0.5, 0.5, 0.3, 0.3, 0, 0.5 } },
	basis = { { "b", 0.31, 0.3, 0.52, 0.11, -38, 0.5 }, { "b", 0.69, 0.3, 0.52, 0.11, 38, 0.5 }, { "b", 0.5, 0.64, 0.5, 0.42, 0, 0.12 } },
	shop = { { "r", 0.5, 0.34, 0.3, 0.36 }, { "b", 0.5, 0.62, 0.66, 0.5, 0, 0.16 } },
	tafel = { { "b", 0.22, 0.65, 0.2, 0.42, 0, 0.25 }, { "b", 0.5, 0.52, 0.2, 0.68, 0, 0.25 }, { "b", 0.78, 0.71, 0.2, 0.3, 0, 0.25 } },
	menue = { { "b", 0.5, 0.26, 0.7, 0.11, 0, 0.5 }, { "b", 0.5, 0.5, 0.7, 0.11, 0, 0.5 }, { "b", 0.5, 0.74, 0.7, 0.11, 0, 0.5 } },
	welt = { { "r", 0.5, 0.5, 0.88, 0.88 }, { "r", 0.5, 0.5, 0.38, 0.88 }, { "b", 0.5, 0.5, 0.88, 0.07 }, { "b", 0.5, 0.27, 0.7, 0.06 }, { "b", 0.5, 0.73, 0.7, 0.06 } }, -- Weltkugel (Sprache wählen)
	herz = { { "b", 0.351, 0.4, 0.42, 0.42, 0, 0.5 }, { "b", 0.649, 0.4, 0.42, 0.42, 0, 0.5 }, { "b", 0.5, 0.55, 0.42, 0.42, 45, 0.08 } },
}
Glas.ZEICHEN = ZEICHEN

-- Symbol in die Mitte eines Kastens zeichnen; seite = Kantenlänge in Bildpunkten
function Glas.symbol(eltern: Instance, art: string, seite: number, farbe: Color3?, z: number?): Frame
	local teile: any = ZEICHEN[art]
	local c = farbe or WEISS
	local k: Frame = neu("Frame", { Name = "Symbol", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(seite, seite), Rotation = teile.dreh or 0, ZIndex = z or 2 }, eltern)
	k:SetAttribute("Art", art)
	for _, t in ipairs(teile) do
		local ring = t[1] ~= "b"
		local f: Frame = neu("Frame", { Name = if ring then "Ring" else "Balken", BackgroundColor3 = c, BackgroundTransparency = if ring then 1 else 0, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(t[2], t[3]), Size = UDim2.fromScale(t[4], t[5]), Rotation = t[6] or 0, ZIndex = z or 2 }, k)
		if ring then
			local s, g = Glas.ring(f, math.max(1.5, seite * 0.09), c)
			s:SetAttribute("Dicke", 0.09)
			-- „o“ = offener Ring für den Kreispfeil: rechts oben fehlt ein Stück
			if t[1] == "o" and g then
				g.Rotation = -90
				g.Transparency = kurve(0, 1, 0.12, 1, 0.121, 0, 1, 0)
			end
		elseif t[7] then
			local ecke: any = neu("UICorner", { CornerRadius = UDim.new(t[7], 0) }, f)
			if t[8] then
				pcall(function() ecke.BottomLeftRadius, ecke.BottomRightRadius = UDim.new(t[8], 0), UDim.new(t[8], 0) end)
			end
		end
	end
	return k
end
function Glas.faerben(symbol: Instance, farbe: Color3)
	for _, f in symbol:GetChildren() do
		if f:IsA("Frame") then
			f.BackgroundColor3 = farbe
			local s = f:FindFirstChildOfClass("UIStroke")
			if s then s.Color = farbe end
		end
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
