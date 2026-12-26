--!strict
-- Vorschau im Laden (und auf der Seite „Effekte“) für alles, was der Roboter in der 3D-Bühne nicht zeigen kann: Abschuss-Effekt, Schild und
-- Feuerwerk. Gezeichnet, nicht 3D; der Abschuss-Effekt fliegt aber genau auf der Bahn aus AbgangBahn.luau, wie später in der Arena.
-- Laden.luau ruft nur die beiden Funktionen unten; ihre Aufrufe sind fest (siehe die Tabelle „Vorschau“ in der Schnittstelle der Kauf-Technik).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Kaufteile = require(RS.Shared.Kaufteile)
local Zier = require(RS.Shared.Zier)
local Bahn = require(RS.Shared.AbgangBahn)
local W = require(script.Parent.Werk)
local Goldschild = require(script.Parent.Goldschild)
local neu = W.neu
local sin, cos, PI = math.sin, math.cos, math.pi

export type Bild = { rahmen: any, takt: (number) -> () }
local K = {}
local FEUERWERK = { Color3.fromRGB(255, 206, 84), Color3.fromRGB(255, 92, 72), Color3.fromRGB(110, 210, 255) }

local function feld(eltern: Instance, z: number): any
	return neu("Frame", { Name = "Kaufbild", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = z }, eltern)
end

-- Schild: so, wie es in der Lobby über dem Roboter steht – oben die Metalltafel, darunter der eigene Name in Gold
local function schild(eltern: Instance, nr: number, z: number, gross: boolean): Bild
	local r = feld(eltern, z)
	local gold: Color3 = Kaufteile.wie("schild", nr).f[1]
	W.licht(r, { gold }, UDim2.fromScale(0.5, 0.46), UDim2.fromScale(0.95, 0.9), z, 0.72)
	-- In der kleinen Kachel ist der Name fast doppelt so hoch, sonst wäre er am Handy nicht zu lesen
	local hoch = if gross then 0.4 else 0.34
	local ort = neu("Frame", { Name = "Tafel", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, hoch), Size = UDim2.fromScale(0.72, 0.42), ZIndex = z + 1 }, r)
	neu("UISizeConstraint", { MaxSize = Vector2.new(190, 82) }, ort)
	neu("UIAspectRatioConstraint", { AspectRatio = 2.3 }, ort)
	local t = Goldschild.tafel(ort, nr, z + 1)
	local ich = Players.LocalPlayer
	local l = W.text(r, if ich then ich.DisplayName else "", if gross then UDim2.fromScale(0.08, 0.66) else UDim2.fromScale(0.03, 0.61), if gross then UDim2.fromScale(0.84, 0.17) else UDim2.fromScale(0.94, 0.3), 26, gold, z + 1)
	l.Name = "Name"
	l:SetAttribute("Fest", true)
	Goldschild.vergolden(l, nr)
	return { rahmen = r, takt = function(s: number)
		ort.Position = UDim2.fromScale(0.5, hoch + 0.012 * sin(s * 2))
		if t then t.glanz.Offset = Vector2.new(-1 + 2 * math.clamp((s % 2.8) / 0.9, 0, 1), 0) end
	end }
end

-- Quadratisches Feld in der Mitte: Darin zählen alle Maße in Studs, STUDS davon passen hinein
local STUDS = 8.4
local function welt(r: any, z: number): any
	local q = neu("Frame", { Name = "Welt", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = z }, r)
	neu("UIAspectRatioConstraint", { AspectRatio = 1 }, q)
	return q
end
local function ort(x: number, y: number): UDim2 return UDim2.fromScale(0.5 + x / STUDS, 0.56 - y / STUDS) end
local BODEN = -2.3

-- Roboter von vorn, aus wenigen Blechen: Mitte x, y, Breite, Höhe (Studs), Rundung (Anteil), Ton (1 hell, 2 dunkel, 3 Augen)
local BLECHE = {
	{ -0.36, -1.55, 0.5, 1.1, 0.25, 2 }, { 0.36, -1.55, 0.5, 1.1, 0.25, 2 }, { -1, 0, 0.42, 1.3, 0.3, 2 }, { 1, 0, 0.42, 1.3, 0.3, 2 },
	{ 0, -0.1, 1.5, 1.6, 0.16, 1 }, { 0, 1.35, 1.2, 1, 0.26, 1 }, { 0, 1.38, 0.86, 0.3, 0.45, 3 },
}
local TON = { Color3.fromRGB(150, 162, 186), Color3.fromRGB(92, 102, 124), Color3.fromRGB(255, 84, 72) }
-- Ablauf: erst steht der Roboter da, dann zerfällt er; am Ende kurz Ruhe
K.STEHT, K.RUNDE = 0.5, 3.4

-- Abschuss-Effekt: Bleche fliegen auseinander, dazu die Stückchen
local function abgang(eltern: Instance, x: Zier.Stueck?, z: number, gross: boolean): Bild
	local r = feld(eltern, z)
	local art = if x and x.art then Bahn.ARTEN[x.art] else nil
	local f = if x then x.f else TON
	W.licht(r, { f[1] }, UDim2.fromScale(0.5, 0.55), UDim2.fromScale(1, 1.2), z, if x then 0.86 else 0.94)
	local q = welt(r, z)
	local schatten = neu("Frame", { Name = "Boden", BackgroundColor3 = Color3.fromRGB(150, 170, 210), BackgroundTransparency = 0.84, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = ort(0, BODEN), Size = UDim2.new(0.9, 0, 0, 2), ZIndex = z }, q)
	W.rund(schatten, 1)
	-- fester Zufall: Das Bild sieht jedes Mal gleich aus
	local nr = 0
	local function zufall(): number
		nr += 1
		local k = sin(nr * 127.1) * 43758.5453
		return k - math.floor(k)
	end
	local bleche, stuecke = {}, {}
	for i, b in BLECHE do
		local t = neu("Frame", { Name = "Blech", BackgroundColor3 = TON[b[6]], BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(b[3] / STUDS, b[4] / STUDS), ZIndex = z + 1 + (if b[6] == 3 then 1 else 0) }, q)
		neu("UICorner", { CornerRadius = UDim.new(b[5], 0) }, t)
		table.insert(bleche, { t = t, b = b, vx = b[1] * 2.6 + (zufall() - 0.5) * 2, vy = 2.5 + zufall() * 3, dreh = (zufall() - 0.5) * 420 })
	end
	if art and x then
		local zahl = if gross then art.zahl[3] else art.zahl[2]
		local durch, form = art.durch, art.form
		for i = 1, zahl do
			local s = Bahn.neu(x.art :: string, i, x.f, BODEN, zufall)
			local t = neu("Frame", { Name = "Stueck", BackgroundColor3 = s.f, BackgroundTransparency = durch, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = z + 3 }, q)
			if form == "K" then
				W.kreis(t)
				W.strich(t, s.f:Lerp(Color3.new(1, 1, 1), 0.5), if gross then 1.5 else 1, 0.2) -- Seifenhaut: heller Rand
				local glanz = neu("Frame", { Name = "Glanz", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.15, BorderSizePixel = 0, Position = UDim2.fromScale(0.22, 0.18), Size = UDim2.fromScale(0.24, 0.18), ZIndex = z + 3 }, t)
				W.kreis(glanz)
			elseif form == "Z" then
				neu("UIGradient", { Rotation = 90, Color = ColorSequence.new(s.f:Lerp(Color3.new(1, 1, 1), 0.5), s.f) }, t)
				t.BackgroundColor3 = Color3.new(1, 1, 1)
				neu("UICorner", { CornerRadius = UDim.new(0.3, 0) }, t)
			end
			table.insert(stuecke, { t = t, s = s })
		end
	end
	local wrack = if art then art.wrack else ""
	local function takt(zeit: number)
		local t = zeit % K.RUNDE - K.STEHT
		for _, e in bleche do
			local b = e.b
			local u = math.max(0, t)
			local y = b[2] + e.vy * u - 6.5 * u * u
			local liegt = y < BODEN + 0.25
			local ende = if wrack == "weg" then 0.42 else Bahn.DAUER - 0.3
			e.t.Position = ort(b[1] + e.vx * (if liegt then math.min(u, 0.9) else u), math.max(y, BODEN + 0.25))
			e.t.Rotation = e.dreh * math.min(u, 0.85)
			e.t.Visible = u < ende
			e.t.BackgroundTransparency = math.clamp((u - ende + 0.35) / 0.35, 0, 1)
			local grund = TON[b[6]]
			e.t.BackgroundColor3 = if not art or u <= 0 then grund elseif wrack == "glut" then Bahn.glut(f, grund, u) elseif wrack == "eis" then grund:Lerp(f[1], math.min(1, u / 0.3)) else grund:Lerp(f[1], math.min(1, u / 0.25))
		end
		for _, e in stuecke do
			local cf, k = Bahn.lage(e.s, t)
			e.t.Visible = t > 0 and k > 0
			if not e.t.Visible then continue end
			e.t.Position = ort(cf.X, cf.Y)
			-- Schattenriss des Stücks von vorn: längste sichtbare Kante, dazu die Breite quer dazu
			local g = e.s.g * (k * (if gross then 1.15 else 1.7)) -- in der kleinen Kachel gröber, sonst sähe man sie kaum
			local kanten = { cf.RightVector * g.X, cf.UpVector * g.Y, cf.LookVector * g.Z }
			local lang, wo = 0, kanten[1]
			for _, v in kanten do
				local l = math.sqrt(v.X * v.X + v.Y * v.Y)
				if l > lang then lang, wo = l, v end
			end
			local dx, dy = wo.X / math.max(lang, 1e-3), wo.Y / math.max(lang, 1e-3)
			local breit = 0
			for _, v in kanten do
				if v ~= wo then breit = math.max(breit, math.abs(v.Y * dx - v.X * dy)) end
			end
			if e.s.a.form == "K" then lang, breit = g.X, g.X end
			e.t.Size = UDim2.fromScale(lang / STUDS, math.max(breit, 0.05) / STUDS)
			e.t.Rotation = if e.s.a.form == "K" then 0 else -math.deg(math.atan2(dy, dx))
		end
	end
	takt(K.STEHT + (if gross then 0.42 else 0.27))
	return { rahmen = r, takt = takt }
end

-- Feuerwerk: Raketen steigen nacheinander auf und platzen zu runden Sternen aus Funken
local SALVE = { { 0, -2.3, 1.5, 1.5 }, { 0.75, 2.1, 2, 1.25 }, { 1.5, 0.1, 2.5, 1.8 } } -- Start, Ort x, y, Größe
local function feuerwerk(eltern: Instance, z: number, gross: boolean): Bild
	local r = feld(eltern, z)
	local nacht = neu("Frame", { Name = "Nacht", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = z }, r)
	neu("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(8, 11, 26), Color3.fromRGB(30, 34, 66)) }, nacht)
	local q = welt(r, z)
	local sterne = {}
	for i, s in SALVE do
		local c = FEUERWERK[i]
		local rakete = neu("Frame", { Name = "Rakete", BackgroundColor3 = c:Lerp(Color3.new(1, 1, 1), 0.6), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromScale(0.012, 0.1), ZIndex = z + 1 }, q)
		neu("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0, 1) }, rakete)
		local schein = W.licht(q, { c }, ort(s[2], s[3]), UDim2.fromScale(0.5 * s[4], 0.5 * s[4]), z + 1, 1)
		local funken = {}
		local zahl = if gross then 30 else 20
		for k = 1, zahl do
			local innen = k % 3 == 0
			local w = k * 2 * PI / zahl
			local g = if gross then 6 else 3
			local t = neu("Frame", { Name = "Funke", BackgroundColor3 = if innen then Color3.fromRGB(255, 244, 214) else c, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(g * 2.4, g * 0.7), ZIndex = z + 2 }, q)
			W.kreis(t)
			table.insert(funken, { t = t, x = cos(w), y = sin(w), r = (if innen then 0.62 else 1) * s[4] })
		end
		table.insert(sterne, { s = s, rakete = rakete, schein = schein, funken = funken })
	end
	local function takt(zeit: number)
		for _, e in sterne do
			local s = e.s
			local t = (zeit - s[1]) % 3.2
			local steigt = t < 0.55
			e.rakete.Visible = steigt
			e.rakete.Position = ort(s[2] * (0.5 + 0.5 * math.min(1, t / 0.55)), -3.6 + (s[3] + 3.6) * math.sin(math.min(1, t / 0.55) * PI / 2))
			local u = (t - 0.55) / 1.7
			e.schein.BackgroundTransparency = if steigt or u >= 1 then 1 else 0.45 + 0.55 * math.min(1, u * 2)
			local weit = 1 - math.exp(-4 * u)
			local weg = math.clamp((u - 0.45) / 0.55, 0, 1)
			for _, k in e.funken do
				k.t.Visible = not steigt and u < 1
				local fall = 1.5 * u * u
				k.t.Position = ort(s[2] + k.x * k.r * weit, s[3] + k.y * k.r * weit - fall)
				k.t.Rotation = -math.deg(math.atan2(k.y * k.r * 4 * math.exp(-4 * u) - 3 * u, k.x * k.r * 4 * math.exp(-4 * u)))
				k.t.BackgroundTransparency = weg
			end
		end
	end
	takt(2.5)
	return { rahmen = r, takt = takt }
end

-- streifen = true: kleines Feld am Rand der Bühne, die Schrift braucht mehr Platz
function K.buehne(eltern: Instance, art: string, nr: number, z: number, streifen: boolean?): Bild
	local x = Kaufteile.wie(art, nr)
	if art == "schild" and x then return schild(eltern, nr, z, not streifen) end
	if art == "feuerwerk" then return feuerwerk(eltern, z, true) end
	return abgang(eltern, Zier.stueck("e", nr), z, true)
end
function K.kachel(eltern: Instance, art: string, nr: number, z: number)
	if art == "schild" then
		if Kaufteile.wie(art, nr) then schild(eltern, nr, z, false) end
	elseif art == "feuerwerk" then
		feuerwerk(eltern, z, false)
	else
		abgang(eltern, Zier.stueck("e", nr), z, false)
	end
end

return K
