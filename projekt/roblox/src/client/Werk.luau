--!strict
-- Baukasten für die Belohnungs-Anzeigen: Farben, Beschriftungen, Balken, Strahlenkranz, Konfetti, Töne.
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")
local RS = game:GetService("ReplicatedStorage")
local Bau = require(RS.Shared.Bau)
local PD: any = require(RS.Shared.PerkDaten)
local Leistung = require(script.Parent.Leistung)

local W = {}
W.BG = Color3.fromRGB(18, 23, 34)
W.BG2 = Color3.fromRGB(32, 40, 58)
W.GELB = Color3.fromRGB(255, 194, 58)
W.WEISS = Color3.fromRGB(240, 244, 252)
W.GRAU = Color3.fromRGB(154, 166, 191)
W.GRUEN = Color3.fromRGB(110, 226, 110)
W.BLAU = Color3.fromRGB(61, 200, 255)
W.FETT = Enum.Font.GothamBold
W.NORMAL = Enum.Font.GothamMedium
W.TITEL = Enum.Font.FredokaOne
W.MEDAILLE = { Color3.fromRGB(205, 127, 70), Color3.fromRGB(200, 212, 226), Color3.fromRGB(255, 200, 60), Color3.fromRGB(150, 236, 255) }

function W.neu(klasse: string, eigenschaften: { [string]: any }, eltern: Instance?): any
	local i: any = Instance.new(klasse)
	for k, v in eigenschaften do i[k] = v end
	if eltern then i.Parent = eltern end
	return i
end
local neu = W.neu
function W.rund(i: Instance, r: number?)
	neu("UICorner", { CornerRadius = UDim.new(0, r or 8) }, i)
end
function W.kreis(i: Instance)
	neu("UICorner", { CornerRadius = UDim.new(1, 0) }, i)
end
function W.strich(i: Instance, farbe: Color3, dicke: number?, durch: number?): any
	return neu("UIStroke", { Color = farbe, Thickness = dicke or 1.5, Transparency = durch or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, i)
end
-- Beschriftung, die sich in ihren Kasten einpasst (Handy!): gross = größte Schriftgröße
function W.text(eltern: Instance, t: string, pos: UDim2, groesse: UDim2, gross: number, farbe: Color3?, z: number?, links: boolean?): any
	local l = neu("TextLabel", { BackgroundTransparency = 1, Text = t, Position = pos, Size = groesse, TextScaled = true, TextWrapped = true, Font = W.FETT, TextColor3 = farbe or W.WEISS,
		TextXAlignment = if links then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center, ZIndex = z or 12 }, eltern)
	neu("UITextSizeConstraint", { MaxTextSize = gross, MinTextSize = 7 }, l)
	return l
end
-- Bild einer Belohnung, aus einfachen Flächen gezeichnet: "c" Coin (Blechmünze mit Robotergesicht), "gem" Juwel, "tok" Pass-Punkte.
-- Es passt sich mittig in den Kasten ein (anteil = Höhe im Verhältnis zum Kasten).
local GOLD, GOLD_HELL, GOLD_TIEF = Color3.fromRGB(255, 194, 58), Color3.fromRGB(255, 236, 150), Color3.fromRGB(176, 104, 20)
function W.wert(eltern: Instance, art: string, z: number, anteil: number?): any
	local g = anteil or 0.72
	local k = neu("Frame", { Name = "Wert_" .. art, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(g, g), ZIndex = z }, eltern)
	neu("UIAspectRatioConstraint", { AspectRatio = 1 }, k)
	local function flaeche(x: number, y: number, b: number, h: number, farbe: Color3, oben: number, ecke: number?, drehen: number?, durch: number?): any
		local f = neu("Frame", { BackgroundColor3 = farbe, BackgroundTransparency = durch or 0, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(b, h), Rotation = drehen or 0, ZIndex = z + oben }, k)
		if ecke then neu("UICorner", { CornerRadius = UDim.new(ecke, 0) }, f) end
		return f
	end
	local function verlauf(f: any, hell: Color3, tief: Color3, winkel: number)
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		neu("UIGradient", { Color = ColorSequence.new(hell, tief), Rotation = winkel }, f)
	end
	if art == "gem" then
		-- auf der Spitze stehendes Quadrat mit vier Schliff-Flächen
		verlauf(flaeche(0.5, 0.5, 0.7, 0.7, W.BLAU, 0, 0.08, 45), Color3.fromRGB(150, 240, 255), Color3.fromRGB(18, 96, 220), 45)
		verlauf(flaeche(0.5, 0.5, 0.44, 0.44, W.BLAU, 1, 0.06, 45), Color3.fromRGB(214, 252, 255), Color3.fromRGB(46, 168, 255), 90)
		flaeche(0.5, 0.36, 0.17, 0.17, W.WEISS, 2, 0.1, 45, 0.25)
		flaeche(0.8, 0.2, 0.2, 0.045, W.WEISS, 2, 0.5)
		flaeche(0.8, 0.2, 0.045, 0.2, W.WEISS, 2, 0.5)
	else
		local tok = art == "tok"
		local hell, mittel, tief = if tok then Color3.fromRGB(190, 255, 176) else GOLD_HELL, if tok then W.GRUEN else GOLD, if tok then Color3.fromRGB(24, 104, 52) else GOLD_TIEF
		flaeche(0.5, 0.54, 0.96, 0.96, tief, 0, 1) -- dicker Rand
		verlauf(flaeche(0.5, 0.48, 0.96, 0.96, mittel, 0, 1), hell, mittel, 60)
		flaeche(0.5, 0.48, 0.76, 0.76, tief, 1, 1, nil, 0.35)
		verlauf(flaeche(0.5, 0.49, 0.71, 0.71, mittel, 1, 1), mittel, hell, 60)
		if tok then
			W.text(k, "★", UDim2.fromScale(0.2, 0.16), UDim2.fromScale(0.6, 0.62), 90, tief, z + 2):SetAttribute("Fest", true)
		else
			-- eingeprägtes Robotergesicht: Fühler, Kopf, zwei Augen
			flaeche(0.5, 0.29, 0.05, 0.14, tief, 2)
			flaeche(0.5, 0.23, 0.1, 0.1, tief, 2, 1)
			flaeche(0.5, 0.51, 0.46, 0.34, tief, 2, 0.24)
			flaeche(0.4, 0.5, 0.12, 0.12, hell, 3, 1)
			flaeche(0.6, 0.5, 0.12, 0.12, hell, 3, 1)
		end
		flaeche(0.24, 0.22, 0.2, 0.07, W.WEISS, 2, 0.5, -42, 0.2) -- Glanz am Rand
	end
	return k
end
-- Balken; gibt den Kasten und die Füllung zurück
function W.balken(eltern: Instance, pos: UDim2, groesse: UDim2, anteil: number, farbe: Color3, z: number?): (any, any)
	local k = neu("Frame", { BackgroundColor3 = W.BG, BackgroundTransparency = 0.2, BorderSizePixel = 0, Position = pos, Size = groesse, ZIndex = z or 12 }, eltern)
	W.kreis(k)
	local f = neu("Frame", { Name = "Fuellung", BackgroundColor3 = farbe, BorderSizePixel = 0, Size = UDim2.fromScale(math.clamp(anteil, 0, 1), 1), ZIndex = (z or 12) + 1 }, k)
	W.kreis(f)
	return k, f
end
function W.tween(i: Instance, sek: number, ziel: { [string]: any }, stil: Enum.EasingStyle?, richtung: Enum.EasingDirection?)
	TweenService:Create(i, TweenInfo.new(sek, stil or Enum.EasingStyle.Quad, richtung or Enum.EasingDirection.Out), ziel):Play()
end
-- Springt herein (von klein auf volle Größe, leicht überschwingend)
function W.plopp(i: Instance, sek: number?, von: number?): any
	local s = neu("UIScale", { Scale = von or 0.2 }, i)
	W.tween(s, sek or 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	return s
end
-- Ruhiges Pulsieren für Marken: „hier liegt etwas für dich“
function W.puls(i: Instance)
	local s = neu("UIScale", { Name = "Puls", Scale = 1 }, i)
	TweenService:Create(s, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.22 }):Play()
end
function W.seltenFarbe(s: string?): Color3
	local e = s and PD.SELTEN[s]
	return if e then Bau.farbe(e.farbe) else W.GRAU
end
function W.seltenName(s: string?): string
	local e = s and PD.SELTEN[s]
	return if e then e.n else ""
end

-- Strahlenkranz: dreht sich langsam hinter Kiste, Gewinn oder Level-Zahl
function W.strahlen(eltern: Instance, pos: UDim2, farbe: Color3, laenge: number, z: number, durch: number?): (any, { any })
	local kranz = neu("Frame", { Name = "Strahlen", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(2, 2), ZIndex = z }, eltern)
	local l: { any } = {}
	local n = if Leistung.stufe <= 1 then 5 else 9
	for i = 0, n - 1 do
		local s = neu("Frame", { BackgroundColor3 = farbe, BackgroundTransparency = durch or 0.82, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(if i % 2 == 0 then 30 else 14, laenge), Rotation = i * 180 / n, ZIndex = z }, kranz)
		neu("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }), Rotation = 90 }, s)
		table.insert(l, s)
	end
	TweenService:Create(kranz, TweenInfo.new(24, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 }):Play()
	return kranz, l
end

-- Konfetti: Stücke fliegen aus einem Punkt heraus und fallen. Nur Tweens (keine Arbeit je Bild), räumt sich selbst weg.
W.konfettiZahl = 0 -- zuletzt gestreute Stücke (für die Prüfungen)
function W.konfetti(eltern: Instance, x: number, y: number, anzahl: number, farben: { Color3 }, z: number)
	local n = if Leistung.stufe >= 3 then anzahl elseif Leistung.stufe == 2 then math.ceil(anzahl * 0.6) else math.ceil(anzahl * 0.3)
	W.konfettiZahl = n
	if n <= 0 then return end
	local feld = neu("Frame", { Name = "Konfetti", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z }, eltern)
	for i = 1, n do
		local w = math.random() * math.pi * 2
		local weit = 0.12 + math.random() * 0.32
		local px, py = x + math.cos(w) * weit, y + math.sin(w) * weit * 0.7 - 0.12
		local s = neu("Frame", { BackgroundColor3 = farben[(i - 1) % #farben + 1], BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y),
			Size = UDim2.fromOffset(5 + math.random(0, 6), 8 + math.random(0, 6)), Rotation = math.random(0, 360), ZIndex = z }, feld)
		local auf = 0.35 + math.random() * 0.25
		W.tween(s, auf, { Position = UDim2.fromScale(px, py), Rotation = math.random(0, 720) })
		task.delay(auf, function()
			if s.Parent then W.tween(s, 1.3, { Position = UDim2.fromScale(px + (math.random() - 0.5) * 0.1, 1.1), Rotation = math.random(0, 1400), BackgroundTransparency = 0.4 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
		end)
	end
	task.delay(2.1, function()
		if feld.Parent then feld:Destroy() end
	end)
end

-- ---------- Töne ----------
-- Das Modul Ton.luau (eigene Klänge) wird benutzt, sobald es da ist; sonst die vorhandenen Töne der Waffe.
W.ton = nil :: ((string, number?, number?) -> any)?
W.gespielt = {} :: { [string]: number } -- wie oft welcher Klang verlangt wurde (für die Prüfungen)
local ERSATZ: { [string]: { any } } = {
	klick = { "knopf", 1, 0.3 }, kauf = { "coin", 1, 0.5 }, levelauf = { "level", 1, 0.7 }, aufgabe = { "coin", 1.2, 0.4 }, kisteWackeln = { "zaehler", 1, 0.3 }, kisteAuf = { "kiste", 0.8, 0.6 },
	selten1 = { "coin", 1, 0.4 }, selten2 = { "coin", 1.15, 0.45 }, selten3 = { "level", 1.2, 0.5 }, selten4 = { "level", 1, 0.6 }, selten5 = { "sieg", 1, 0.7 }, medaille = { "abschuss", 0.8, 0.5 },
}
local eigen: any = nil
function W.klang(name: string)
	W.gespielt[name] = (W.gespielt[name] or 0) + 1
	if eigen == nil then
		local m = script.Parent:FindFirstChild("Ton")
		local ok, t = false, nil :: any
		if m then ok, t = pcall(require :: any, m) end
		eigen = if ok and type(t) == "table" and type(t.spiele) == "function" then t else false
	end
	if eigen and pcall(eigen.spiele, name) then return end
	local e = ERSATZ[name]
	if e and W.ton then W.ton(e[1], e[2], e[3]) end
end
-- Leises Ticken des Zählwerks
function W.tick(tempo: number)
	if W.ton then W.ton("zaehler", tempo, 0.12) end
end
-- Der Roblox-Chat liegt über unseren Fenstern: solange ein Grund (Menü, Belohnung, Kiste) gilt, ist er weg.
-- Führt das Modul Hud.luau schon Buch darüber, geht es dorthin – sonst zählt diese Datei selbst.
local gruende: { [string]: boolean } = {}
local hud: any = nil
W.chatAn = true
function W.chat(grund: string, weg: boolean)
	gruende[grund] = if weg then true else nil :: any
	W.chatAn = next(gruende) == nil
	if hud == nil then
		local m = script.Parent:FindFirstChild("Hud")
		local ok, t = false, nil :: any
		if m then ok, t = pcall(require :: any, m) end
		hud = if ok and type(t) == "table" and type(t.chat) == "function" then t else false
	end
	if hud and pcall(hud.chat, grund, weg) then return end
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, W.chatAn) end)
end

return W
