--!strict
-- Bodenlicht (23.12.): weiche Schatten unter allem, was auf dem Boden steht, nachts der farbige Schein der Leuchtstreifen auf dem Boden
-- und ein kleiner Schatten unter jedem Roboter. Vorher standen Häuser und Kisten wie aufgeklebt auf der Fläche.
-- Alles liegt auf EINEM durchsichtigen Teil knapp über dem Boden: Roblox malt es in einem Zug, egal wie viele Schatten darauf sind
-- (in Studio gemessen: 82 Schatten kosten einen Zeichenbefehl, 60 Bilder je Sekunde mit und ohne).
-- Zierwerk.luau sucht die Teile der Karte heraus und ruft B.bauen; die Schatten der Roboter laufen in B.start von selbst.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Leistung = require(script.Parent.Leistung)

local B = {}
B.HOEHE = 0.26 -- was flach auf dem Boden liegt, ist höchstens 0,2 Studs hoch (Weltding.lege)
B.PUNKTE = 10 -- Bildpunkte je Stud
B.SCHATTEN = 420 -- so viele Schatten je Karte
B.zahl = 0 -- beim letzten Bauen
B.schein = 0 -- davon farbig

local PI = math.pi

-- Umriss eines Teils von oben: Mitte, Breite, Tiefe, Drehung um die Hochachse
export type Umriss = { x: number, z: number, sx: number, sz: number, w: number, rund: boolean, unten: number, oben: number }

function B.umriss(t: BasePart): Umriss
	local cf, s = t.CFrame, t.Size
	local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
	local p = cf.Position
	local walze = t:IsA("Part") and t.Shape == Enum.PartType.Cylinder
	if walze and math.abs(r.Y) > 0.99 then -- stehende Walze
		local d = math.min(s.Y, s.Z)
		return { x = p.X, z = p.Z, sx = d, sz = d, w = 0, rund = true, unten = p.Y - s.X / 2, oben = p.Y + s.X / 2 }
	end
	if math.abs(u.Y) > 0.99 then
		local kugel = t:IsA("Part") and t.Shape == Enum.PartType.Ball
		return { x = p.X, z = p.Z, sx = s.X, sz = s.Z, w = math.atan2(-r.Z, r.X), rund = kugel, unten = p.Y - s.Y / 2, oben = p.Y + s.Y / 2 }
	end
	local hx = (math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z) / 2
	local hy = (math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(l.Y) * s.Z) / 2
	local hz = (math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z) / 2
	return { x = p.X, z = p.Z, sx = hx * 2, sz = hz * 2, w = 0, rund = false, unten = p.Y - hy, oben = p.Y + hy }
end

-- Durchsichtiges Teil mit einer Fläche obendrauf. b/h: Ausdehnung in X und Z. Auf der Fläche zeigt rechts nach +X und unten nach +Z –
-- dafür liegt das Teil um eine Vierteldrehung verdreht (mit vertauschten Maßen).
local function flaeche(name: string, x: number, z: number, b: number, h: number, hoehe: number, lage: number, eltern: Instance): (Part, SurfaceGui)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(h, 0.05, b)
	p.CFrame = CFrame.new(x, hoehe - 0.025, z) * CFrame.Angles(0, -PI / 2, 0)
	local g = Instance.new("SurfaceGui")
	g.AutoLocalize = false
	g.Name = "Flaeche"
	g.Face = Enum.NormalId.Top
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = B.PUNKTE
	g.LightInfluence = 0
	g.MaxDistance = 0
	g.ZOffset = lage -- was darüber liegt, wird später gemalt
	g.ResetOnSpawn = false
	g.Parent = p
	p.Parent = eltern
	return p, g
end

-- Ein leeres Feld mit weichem Rand außen herum: Nur der Schatten ist zu sehen. Fehlt die Schattenart (sie ist neu in Roblox), bleibt der Boden wie er war.
local function fleck(g: Instance, rund: boolean, farbe: Color3, durch: number, weich: number, breiter: number): (Frame, any)
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	if rund then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = f
	end
	local s: any = nil
	pcall(function()
		local n: any = Instance.new("UIShadow" :: any)
		n.Color = farbe
		n.Transparency = durch
		n.BlurRadius = UDim.new(0, weich * B.PUNKTE)
		n.Spread = UDim2.fromOffset(breiter * B.PUNKTE, breiter * B.PUNKTE)
		n.Parent = f
		s = n
	end)
	f.Parent = g
	return f, s
end

-- Schattenfarbe: der Boden selbst, sehr dunkel (auf Schnee blau, auf Sand braun – reines Schwarz sähe schmutzig aus)
function B.schattenfarbe(boden: Color3): Color3
	local h, s, v = boden:ToHSV()
	return Color3.fromHSV(h, math.min(1, s * 1.2 + 0.2), math.clamp(v * 0.2, 0.06, 0.17))
end

-- Was Zierwerk aus der Karte heraussucht: alles Feste, die Leuchtteile an Häusern und Kisten, die Leuchtstriche auf dem Boden (beide nur nachts
-- gebraucht) und die Mulden der Mondkrater
export type Teile = { koerper: { BasePart }, leuchten: { BasePart }, striche: { BasePart }, krater: { BasePart } }

-- Schatten und Schein der ganzen Karte. boden: das Bodenteil (Oberkante auf Höhe 0). weiter(): Pause machen, false = abbrechen.
function B.bauen(boden: BasePart, teile: Teile, nacht: boolean, stufe: number, eltern: Instance, weiter: () -> boolean): Part?
	local W, H = boden.Size.X, boden.Size.Z
	local bx, bz = boden.Position.X, boden.Position.Z
	local liste: { { u: Umriss, farbe: Color3?, wert: number } } = {}
	local ZELLE = 12
	local gitter: { [number]: { number } } = {}
	local function schluessel(x: number, z: number): number
		return math.floor(x / ZELLE) * 1000 + math.floor(z / ZELLE)
	end
	for i, t in teile.koerper do
		local u = B.umriss(t)
		if u.unten > 0.4 or u.oben < 0.5 or math.min(u.sx, u.sz) < (if stufe >= 3 then 0.8 else 1.6) then continue end
		if math.abs(u.x) > W / 2 or math.abs(u.z) > H / 2 then continue end
		table.insert(liste, { u = u, farbe = nil, wert = 0 })
		if nacht then
			local n = #liste
			local r = math.sqrt(u.sx * u.sx + u.sz * u.sz) / 2 + 1
			for x = math.floor((u.x - r) / ZELLE), math.floor((u.x + r) / ZELLE) do
				for z = math.floor((u.z - r) / ZELLE), math.floor((u.z + r) / ZELLE) do
					local k = x * 1000 + z
					local l = gitter[k]
					if l then table.insert(l, n) else gitter[k] = { n } end
				end
			end
		end
		if i % 60 == 0 and not weiter() then return nil end
	end
	-- Nachts: Welche Leuchtfarbe sitzt am Fuß? Die längste und tiefste gewinnt.
	if nacht then
		for i, t in teile.leuchten do
			local p, s = t.Position, t.Size
			if p.Y > 0.3 and p.Y < 3.2 then
				local lang = math.max(s.X, s.Y, s.Z)
				for _, n in gitter[schluessel(p.X, p.Z)] or {} do
					local e = liste[n]
					local u = e.u
					local dx, dz = p.X - u.x, p.Z - u.z
					local c, q = math.cos(u.w), math.sin(u.w)
					if math.abs(dx * c - dz * q) < u.sx / 2 + 0.7 and math.abs(dx * q + dz * c) < u.sz / 2 + 0.7 then
						local wert = math.min(lang, math.max(u.sx, u.sz) + 1) / (0.8 + p.Y)
						if wert > e.wert then e.wert, e.farbe = wert, t.Color end
					end
				end
			end
			if i % 200 == 0 and not weiter() then return nil end
		end
	end
	-- große zuerst: Reicht die Zahl nicht, fehlen die Schatten der kleinsten Dinge
	table.sort(liste, function(a: any, b: any) return a.u.sx * a.u.sz > b.u.sx * b.u.sz end)
	local p, g = flaeche("Bodenlicht", bx, bz, W, H, B.HOEHE, 1, eltern)
	local dunkel = B.schattenfarbe(boden.Color)
	B.zahl, B.schein = 0, 0
	local function hin(f: Frame, x: number, z: number, sx: number, sz: number, w: number, ebene: number)
		f.Position = UDim2.fromScale(0.5 + (x - bx) / W, 0.5 + (z - bz) / H)
		f.Size = UDim2.fromScale(sx / W, sz / H)
		f.Rotation = -math.deg(w)
		f.ZIndex = ebene
		B.zahl += 1
	end
	-- Mondkrater: Die Wand zur Sonne hin liegt im Schatten, die gegenüber fängt das Licht – so wird aus zwei flachen Scheiben eine Mulde
	local sonne = if nacht then Lighting:GetMoonDirection() else Lighting:GetSunDirection()
	local flach = Vector3.new(sonne.X, 0, sonne.Z)
	local sr = if flach.Magnitude > 0.01 then flach.Unit else Vector3.new(1, 0, 0)
	for _, t in teile.krater do
		local u = B.umriss(t)
		local d = u.sx
		hin((fleck(g, true, dunkel, 0.3, d * 0.2, d * 0.02)), u.x + sr.X * d * 0.13, u.z + sr.Z * d * 0.13, d * 0.52, d * 0.52, 0, 1)
		hin((fleck(g, true, boden.Color:Lerp(Color3.new(1, 1, 1), 0.6), 0.62, d * 0.14, 0)), u.x - sr.X * d * 0.4, u.z - sr.Z * d * 0.4, d * 0.2, d * 0.2, 0, 1)
	end
	-- Leuchtstriche auf dem Boden (Wegränder, Mittelzeichen, Lavaadern): Licht läuft links und rechts davon aus
	if nacht then
		for i, t in teile.striche do
			local u = B.umriss(t)
			local kurz = math.max(u.sx, u.sz) < 1.2
			hin((fleck(g, u.rund, t.Color, 0.66, if kurz then 1.2 else 2.6, if kurz then 0.4 else 1)), u.x, u.z, u.sx, u.sz, u.w, 2)
			B.schein += 1
			if i % 40 == 0 and not weiter() then
				p:Destroy()
				return nil
			end
			if stufe <= 2 and i >= 60 then break end
		end
	end
	for i = 1, math.min(#liste, if stufe >= 3 then B.SCHATTEN else math.floor(B.SCHATTEN / 3)) do
		local e = liste[i]
		local u = e.u
		local hell = e.farbe ~= nil and e.wert > 0.6
		-- hohe Dinge werfen einen breiten Schatten, eine Bank nur einen schmalen Saum
		local weich = if hell then math.min(7, 2.4 + (u.oben - u.unten)) else math.min(3.6, 0.6 + (u.oben - u.unten) * 0.6)
		local f = fleck(g, u.rund, if hell then e.farbe :: Color3 else dunkel, if hell then 0.52 elseif nacht then 0.36 else 0.3, weich, if hell then weich * 0.72 else weich)
		hin(f, u.x, u.z, u.sx, u.sz, u.w, if hell then 2 else 1) -- Licht liegt über dem Schatten des Nachbarn
		if hell then B.schein += 1 end
		if i % 30 == 0 and not weiter() then
			p:Destroy()
			return nil
		end
	end
	return p
end

-- ---------- Schatten unter den Robotern ----------
-- Ein eigenes Teil, das dem Spieler in Schritten von 20 Studs folgt; je Roboter ein runder Fleck. Springt der Roboter, wird der Fleck blasser und größer.
B.NAH = 70 -- weiter weg sieht man ihn nicht
B.STOCK = 18 -- Stockwerkshöhe (ZmKarte.ETAGE)
local SEITE = 200
local fuss: Part? = nil
local flecken: { { f: Frame, s: any, x: number, z: number, b: number, d: number } } = {} -- x, z, b, d: zuletzt gesetzt (Ort und Breite in Punkten, Durchsicht)
local figuren: { { w: BasePart, h: Humanoid } } = {}
local bodenfarbe = Color3.fromRGB(12, 14, 22)

function B.farbe(boden: Color3?)
	bodenfarbe = if boden then B.schattenfarbe(boden) else Color3.fromRGB(12, 14, 22)
	for _, e in flecken do
		if e.s then e.s.Color = bodenfarbe end
	end
end

local function sammeln()
	table.clear(figuren)
	for _, m in workspace:GetChildren() do
		local h = if m:IsA("Model") then m:FindFirstChildOfClass("Humanoid") else nil
		local w = if h then m:FindFirstChild("HumanoidRootPart") else nil
		if h and w and w:IsA("BasePart") then table.insert(figuren, { w = w, h = h }) end
	end
end

local function fuesse()
	local cam = workspace.CurrentCamera
	if not cam or Leistung.stufe <= 1 then
		if fuss then fuss:Destroy() end
		fuss = nil
		table.clear(flecken)
		return
	end
	local mitte = cam.CFrame.Position -- nicht Focus: Den führt Roblox beim Zuschauen und bei der Siegerehrung (Scriptable) nicht nach
	local p = fuss
	if not p or not p.Parent then
		table.clear(flecken)
		local neu, g = flaeche("Fussschatten", 0, 0, SEITE, SEITE, B.HOEHE + 0.04, 2, workspace)
		fuss, p = neu, neu
		for i = 1, 24 do
			local f, s = fleck(g, true, bodenfarbe, 1, 1.1, 0.35)
			f.Visible = false
			f.Size = UDim2.fromOffset(1.5 * B.PUNKTE, 1.5 * B.PUNKTE)
			flecken[i] = { f = f, s = s, x = -1, z = -1, b = -1, d = -1 }
		end
	end
	local platte = p :: Part
	local ox, oz = math.round(mitte.X / 20) * 20, math.round(mitte.Z / 20) * 20
	-- Karte mit mehreren Stockwerken („Sperrwerk“): Die Fläche liegt auf dem Boden, auf dem man gerade steht
	local karte = workspace:FindFirstChild("Karte")
	local ebenen = karte ~= nil and karte:GetAttribute("Ebenen") == true
	local stock = if not ebenen or not karte then 0 elseif karte:GetAttribute("Feld") then (if mitte.Y < -3.5 then -12 else 0) else math.floor((mitte.Y - 1) / B.STOCK) * B.STOCK -- (Raketenfeld: Feld oder Tunnel)
	local oy = B.HOEHE + 0.015 + stock
	if platte.Position.X ~= ox or platte.Position.Z ~= oz or math.abs(platte.Position.Y - oy) > 0.01 then platte.CFrame = CFrame.new(ox, oy, oz) * CFrame.Angles(0, -PI / 2, 0) end
	-- „Hoch“ hat am Tag echte Schatten: Dort reicht ein Hauch, damit die Füße den Boden berühren
	local grund = if Leistung.stufe >= 3 then 0.5 else 0.3
	local n = 0
	for _, k in figuren do
		local w = k.w
		if n >= #flecken then break end
		if not w.Parent then continue end
		local o = w.Position
		local dx, dz = o.X - mitte.X, o.Z - mitte.Z
		if dx * dx + dz * dz > B.NAH * B.NAH or o.Y < stock or o.Y > stock + (if ebenen then B.STOCK - 2 else 26) then continue end
		n += 1
		local e = flecken[n]
		local hoch = math.max(0, o.Y - stock - w.Size.Y / 2 - k.h.HipHeight)
		local breit = (1.3 + math.min(1.6, hoch * 0.12)) * math.max(1, w.Size.X / 2) * B.PUNKTE
		-- Nur setzen, was sich ändert: Jede Änderung lässt Roblox die ganze Fläche neu rechnen
		local x, z = math.round((o.X - ox + SEITE / 2) * B.PUNKTE), math.round((o.Z - oz + SEITE / 2) * B.PUNKTE)
		if x ~= e.x or z ~= e.z then
			e.x, e.z = x, z
			e.f.Position = UDim2.fromOffset(x, z)
		end
		breit = math.round(breit)
		if breit ~= e.b then
			e.b = breit
			e.f.Size = UDim2.fromOffset(breit, breit)
		end
		if not e.f.Visible then e.f.Visible = true end
		local durch = math.round(math.min(1, grund + hoch * 0.07) * 50) / 50
		if e.s and durch ~= e.d then
			e.d = durch
			e.s.Transparency = durch
		end
	end
	for i = n + 1, #flecken do
		if flecken[i].f.Visible then flecken[i].f.Visible = false end
	end
end

function B.start()
	local zeit = 1
	RunService.RenderStepped:Connect(function(dt: number)
		zeit += dt
		if zeit > 0.3 then
			zeit = 0
			sammeln()
		end
		fuesse()
	end)
end

return B
