--!strict
-- Sprengbild: macht aus den glatt geschnittenen Löchern des Servers (server/Sprengung.luau) gebrochenes Mauerwerk.
--   Loch       ausgefranster Rand aus Brocken in der Farbe der Wand (Ziegel in Lagen, Beton mit Bewehrung, Bretter mit Splittern, aufgebogenes Blech),
--              bei einem Krater ein rauer Grund, davor ein Haufen Schutt. Wandschmuck an der Stelle fällt ab
--   Weg        das Ding ist zertrümmert: Reste am Boden
--   Narbe      runder Turm, Fenster: Putz abgeplatzt, dahinter dunkel; die Wand hält
--   Trichter   aufgeworfener Rand, in der Mitte verbrannt
-- Die Marken liegen in Karte.Loecher. Wer später dazukommt, sieht darum dieselben Löcher (nur ohne Flug), und jeder sieht sie gleich: Der Zufall kommt aus der Nummer.
-- Nichts davon ist fest, kein Schuss trifft es. Zusammen höchstens SB.GRENZE Teile; wird es mehr, verschwindet der älteste Schutt, danach wird der Rand der ältesten Löcher dünner (ganz weg geht er nie).
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Form = require(RS:WaitForChild("Shared"):WaitForChild("Lochform"))
local Leistung = require(script.Parent.Leistung)
local Knallbild = require(script.Parent.Knallbild)
local Effekte = require(script.Parent.Effekte)
local Ton = require(script.Parent.Ton)

local SB = {}
SB.GRENZE = { 110, 320, 900 } -- Teile aus diesem Modul (Niedrig, Mittel, Hoch)
SB.MENGE = { 0.4, 0.7, 1 }
SB.JE_BILD = 26 -- so viele Teile entstehen höchstens in einem Bild
SB.ORTE = { "Zierwerk", "Mauerwerk", "Anbau", "Feldzierde", "Laubwerk" } -- was dieser Rechner selbst an Wände gehängt hat
SB.teile, SB.marken, SB.ab = 0, 0, 0

local PI = math.pi
local V, CF, W = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local STAUB, RUSS, ROST = rgb(196, 188, 176), rgb(30, 26, 24), rgb(118, 62, 38)

type Auftrag = { tun: () -> () }
type Werfer = (ort: Vector3, n: number, w: { [string]: any }) -> ()
type Bild = { rand: { BasePart }, schutt: { BasePart } }
local ordner: Folder? = nil
local bilder: { [Instance]: Bild } = {}
local reihe: { Auftrag } = {} -- was noch zu bauen ist
local haufen: { Bild } = {} -- wessen Schutt zuerst geht: der älteste

-- ---------- Zufall aus der Nummer ----------
local saat = 1
local function z(): number
	saat = (saat * 16807) % 2147483647
	return saat / 2147483647
end
local function um(x: number): number return (z() - 0.5) * 2 * x end
local function stufe(): number return math.clamp(Leistung.stufe, 1, 3) end
local function menge(n: number): number return math.max(1, math.floor(n * SB.MENGE[stufe()] + 0.5)) end

local function art(stoff: string): string
	if stoff == "Brick" then return "ziegel" end
	local a = Effekte.materialArt({ Name = stoff })
	return if a == "metall" or a == "holz" or a == "glas" or a == "schnee" then a else "stein"
end

local function teil(g: Vector3, cf: CFrame, farbe: Color3, stoff: Enum.Material, variante: string?): Part
	local p = Instance.new("Part")
	p.Name = "Bruch"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.CFrame, p.Color, p.Material = g, cf, farbe, stoff
	if variante and variante ~= "" then p.MaterialVariant = variante end
	p.Parent = ordner
	SB.teile += 1
	return p
end
local function weg(l: { BasePart })
	for _, p in l do p:Destroy() end
	SB.teile -= #l
	table.clear(l)
end
local duenn: { Bild } = {} -- Löcher, deren Rand noch dünner werden darf
local function platz()
	local grenze = SB.GRENZE[stufe()]
	while SB.teile > grenze and #haufen > 0 do
		local b = table.remove(haufen, 1) :: Bild
		weg(b.schutt)
		if #b.rand > 7 then table.insert(duenn, b) end
	end
	while SB.teile > grenze and #duenn > 0 do
		local b = table.remove(duenn, 1) :: Bild
		for i = #b.rand - #b.rand % 2, 2, -2 do -- jeder zweite Brocken
			(table.remove(b.rand, i) :: BasePart):Destroy()
			SB.teile -= 1
		end
		if #b.rand > 7 then table.insert(duenn, b) end
	end
end

local function stoffVon(name: string): Enum.Material
	local ok, m = pcall(function() return (Enum.Material :: any)[name] end)
	return if ok and m then m else Enum.Material.Concrete
end
local boden = RaycastParams.new()
boden.FilterType = Enum.RaycastFilterType.Include
local function unter(p: Vector3): Vector3?
	local k = Leistung.karte()
	if not k then return nil end
	boden.FilterDescendantsInstances = { k }
	local t = workspace:Raycast(p, V(0, -24, 0), boden)
	return if t and t.Normal.Y > 0.7 then t.Position else nil
end

-- ---------- Schutt ----------
-- Brocken rund um eine Stelle am Boden: in der Mitte dicht und hoch, außen einzeln und klein. raus = wohin es überwiegend flog
local function schutt(b: Bild, mitte: Vector3, raus: Vector3, breit: number, n: number, farbe: Color3, stoff: Enum.Material, wie: string)
	local fuss = unter(mitte)
	if not fuss then return end
	local quer = Vector3.yAxis:Cross(raus)
	for _ = 1, n do
		local d = z() ^ 1.5
		local ort = fuss :: Vector3 + quer * (um(1) * breit * (0.35 + 0.65 * d)) + raus * (d * (1.2 + breit * 0.8) + um(0.25))
		local s = (1.15 - 0.75 * d) * (0.55 + z() * 0.55)
		local g = if wie == "holz" then V(s * (1.6 + z()), 0.12 + z() * 0.1, 0.3 + z() * 0.25)
			elseif wie == "metall" then V(s * 1.5, 0.08, s * (0.8 + z() * 0.5))
			elseif wie == "ziegel" then V(0.72, 0.3, 0.38) * (0.75 + z() * 0.5)
			else V(s, s * (0.45 + z() * 0.35), s * (0.6 + z() * 0.5))
		local f = if wie == "stein" or wie == "ziegel" then farbe:Lerp(STAUB, 0.1 + z() * 0.3) else farbe:Lerp(RUSS, z() * 0.35)
		-- Gesicht nach unten, leicht verkantet, ein Stück im Boden; in der Mitte liegen sie übereinander
		local hoch = g.Y * 0.32 + math.max(0, 0.5 - d) * z() * 0.9
		table.insert(b.schutt, teil(g, CF(ort + V(0, hoch, 0)) * W(um(0.35), z() * PI * 2, um(0.35)), f, stoff))
	end
end

-- ---------- Loch ----------
-- Der Rand läuft als abgerundetes Rechteck um die Öffnung; die Brocken stecken zum größten Teil in der Wand und ragen unterschiedlich weit hinein
local function rand(b: Bild, cf: CFrame, g: Vector3, farbe: Color3, stoff: Enum.Material, variante: string, wie: string, durch: boolean, unten: boolean)
	local umfang = 2 * (g.X + g.Y)
	local lagen = if durch and g.Z > 0.7 then 2 else 1
	local n = menge(math.clamp(umfang / 0.85, 8, 26))
	for i = 1, n do
		local a = (i + um(0.35)) / n * PI * 2
		local c, s = math.cos(a), math.sin(a)
		if unten and s < -0.55 then continue end -- unten ist das Loch offen: Dort liegt Schutt
		local x = (if c < 0 then -1 else 1) * math.abs(c) ^ 0.5 * g.X / 2
		local y = (if s < 0 then -1 else 1) * math.abs(s) ^ 0.5 * g.Y / 2
		for l = 1, lagen do
			if l == 2 and stufe() < 3 and i % 2 == 0 then continue end
			local tief = if lagen == 2 then (if l == 1 then g.Z / 2 - 0.22 else -g.Z / 2 + 0.22) else g.Z / 2 - math.min(g.Z * 0.5, 0.3)
			local o: CFrame, m: Vector3
			local f = farbe:Lerp(STAUB, 0.08 + z() * 0.24)
			if wie == "ziegel" then
				-- ganze und halbe Steine, in ihren Lagen geblieben: Die Wand ist Stein für Stein herausgebrochen
				m = V(0.6 + z() * 0.45, 0.34, math.clamp(g.Z * 0.5, 0.3, 0.62))
				local zeile = math.floor((cf.Position.Y + y) / 0.38 + 0.5) * 0.38 - cf.Position.Y
				o = CF(x + um(0.18), zeile, tief) * W(0, um(0.12), um(0.05))
				f = farbe:Lerp(if z() < 0.5 then STAUB else ROST, 0.1 + z() * 0.2)
			elseif wie == "holz" then
				-- Bretter brechen der Länge nach: spitze Enden zeigen in die Öffnung
				m = V(0.16 + z() * 0.2, 0.7 + z() * 0.9, 0.1 + z() * 0.1)
				o = CF(x, y, tief) * W(um(0.4), um(0.3), um(0.35) + (if math.abs(c) > math.abs(s) then PI / 2 else 0))
				f = farbe:Lerp(rgb(214, 168, 112), 0.25 + z() * 0.3)
			elseif wie == "metall" then
				-- aufgerissenes Blech: Lappen, die sich nach hinten und vorn biegen
				m = V(0.7 + z() * 0.6, 0.55 + z() * 0.5, 0.07)
				o = CF(x * 0.97, y * 0.97, tief) * W(0, 0, a - PI / 2) * W((if z() < 0.65 then -1 else 1) * (0.5 + z() * 0.7), um(0.25), um(0.2))
				f = farbe:Lerp(RUSS, 0.15 + z() * 0.35)
			else
				local r = 0.55 + z() * 0.6
				m = V(r, r * (0.6 + z() * 0.4), math.clamp(g.Z * (0.5 + z() * 0.3), 0.35, 1.3))
				o = CF(x * (1.02 - z() * 0.1), y * (1.02 - z() * 0.1), tief - z() * 0.12) * W(um(0.35), um(0.35), a + um(0.6))
			end
			table.insert(b.rand, teil(m, cf * o, f, stoff, variante))
		end
	end
	-- Beton: rostige Bewehrung steht heraus
	if wie == "stein" and (stoff == Enum.Material.Concrete or stoff == Enum.Material.Pavement) and stufe() >= 2 then
		for _ = 1, menge(4) do
			local seite = if z() < 0.5 then -1 else 1
			local l = 0.8 + z() * 1.1
			local p = teil(V(l, 0.1, 0.1), cf * CF(seite * (g.X / 2 - l * 0.3), um(g.Y * 0.36), um(g.Z * 0.25)) * W(0, seite * (0.15 + z() * 0.5), um(0.4)), ROST, Enum.Material.CorrodedMetal)
			p.Shape = Enum.PartType.Cylinder
			table.insert(b.rand, p)
		end
	end
	-- Krater: der Grund ist nicht glatt
	if not durch then
		for _ = 1, menge(math.clamp(g.X * g.Y * 0.55, 3, 12)) do
			local r = 0.6 + z() * 0.8
			local m = if wie == "metall" then V(r * 1.5, r * 1.2, 0.08) elseif wie == "holz" then V(0.25, 1 + z(), 0.12) else V(r, r * (0.6 + z() * 0.4), 0.3 + z() * 0.4)
			table.insert(b.rand, teil(m, cf * CF(um(g.X * 0.42), um(g.Y * 0.42), -g.Z / 2 + 0.05) * W(um(0.3), um(0.3), z() * PI), farbe:Lerp(RUSS, 0.3 + z() * 0.3), stoff, variante))
		end
	end
end

-- ---------- Narbe ----------
-- cf: auf der Fläche, Z zeigt von der Wand weg. Alles steht höchstens 0,2 Studs vor
local function narbe(b: Bild, cf: CFrame, r: number, farbe: Color3, stoff: Enum.Material, variante: string)
	for i = 1, menge(9) do -- bloßgelegter dunkler Grund
		local w, d = i * 2.4 + um(0.4), math.sqrt(i / 9) * r * 0.55
		local s = r * (0.42 + z() * 0.3)
		table.insert(b.rand, teil(V(s, s * (0.7 + z() * 0.4), 0.24), cf * CF(math.cos(w) * d, math.sin(w) * d, -0.06 + z() * 0.03) * W(um(0.1), um(0.1), z() * PI), farbe:Lerp(RUSS, 0.5 + z() * 0.25), stoff, variante))
	end
	for i = 1, menge(12) do -- aufgeworfene Kante
		local w = (i + um(0.4)) / 12 * PI * 2
		local s = 0.35 + z() * 0.45
		table.insert(b.rand, teil(V(s * 1.3, s * 0.8, 0.3), cf * CF(math.cos(w) * r * (0.78 + z() * 0.2), math.sin(w) * r * (0.72 + z() * 0.2), 0.02) * W(um(0.35), um(0.35), w + PI / 2 + um(0.4)), farbe:Lerp(STAUB, 0.1 + z() * 0.2), stoff, variante))
	end
end

-- ---------- Trichter ----------
local function trichter(b: Bild, ort: Vector3, r: number, farbe: Color3, stoff: Enum.Material, variante: string)
	local a = Effekte.materialArt(stoff)
	local weicher = a == "erde" or a == "sand" or a == "schnee"
	local tief = farbe:Lerp(RUSS, 0.72)
	-- die Mitte: drei unregelmäßige, flache Schollen übereinander, innen am dunkelsten (0,03 Abstand: nichts flackert)
	for i = 1, if stufe() >= 2 then 3 else 1 do
		local w = r * (1.5 - i * 0.34)
		local p = teil(V(0.05, w * (0.92 + z() * 0.16), w * (0.92 + z() * 0.16)), CF(ort + V(um(r * 0.06), 0.24 + i * 0.03, um(r * 0.06))) * W(0, z() * PI, 0) * W(0, 0, PI / 2), farbe:Lerp(tief, 0.25 + i * 0.25), if weicher then stoff else Enum.Material.Slate)
		p.Shape = Enum.PartType.Cylinder
		table.insert(b.schutt, p)
	end
	-- der Rand: Platten (fester Boden) oder Klumpen (Erde, Sand, Schnee), nach außen gekippt
	local n = menge(math.clamp(r * 4.5, 8, 18))
	for i = 1, n do
		local w = (i + um(0.35)) / n * PI * 2
		local weit = r * (0.78 + z() * 0.24)
		local g = if weicher then V(0.7 + z() * 0.6, 0.35 + z() * 0.3, 0.6 + z() * 0.5) * (0.7 + r * 0.16) else V(0.8 + z() * 0.9, 0.22 + z() * 0.14, 0.7 + z() * 0.6) * (0.7 + r * 0.16)
		local kipp = if weicher then um(0.5) else 0.35 + z() * 0.4
		local cf = CF(ort) * W(0, -w, 0) * CF(weit, 0.14 + g.Y * 0.3, 0) * W(0, um(0.35), -kipp)
		table.insert(b.schutt, teil(g, cf, farbe:Lerp(RUSS, 0.12 + z() * 0.3), stoff, variante))
	end
	for _ = 1, menge(r * 3) do
		local w, weit = z() * PI * 2, r * (1.1 + z() * 0.9)
		local s = 0.16 + z() * 0.26
		table.insert(b.schutt, teil(V(s * 1.3, s * 0.7, s), CF(ort + V(math.cos(w) * weit, s * 0.25, math.sin(w) * weit)) * W(um(0.4), z() * PI, um(0.4)), farbe:Lerp(RUSS, 0.1 + z() * 0.25), stoff))
	end
end

-- ---------- Wandschmuck dieses Rechners ----------
local listen: { [Instance]: { BasePart } } = {}
local neue: { BasePart } = {} -- nachträglich gebaut: gegen alle Löcher prüfen
local function liste(o: Instance): { BasePart }
	local l = listen[o]
	if l then return l end
	l = {}
	for _, t in o:GetDescendants() do
		if t:IsA("BasePart") then table.insert(l, t) end
	end
	listen[o] = l
	o.DescendantAdded:Connect(function(t: Instance)
		if t:IsA("BasePart") and t.Name ~= "Bruch" then
			table.insert(l :: { BasePart }, t)
			if next(bilder) then table.insert(neue, t) end
		end
	end)
	o.Destroying:Connect(function() listen[o] = nil end)
	return l
end
type Kasten = { cf: CFrame, g: Vector3, weit: number }
local function kastenVon(m: Instance): Kasten?
	local cf, g = m:GetAttribute("Ort"), m:GetAttribute("Groesse")
	if typeof(cf) ~= "CFrame" or typeof(g) ~= "Vector3" then return nil end
	g = g :: Vector3 + (if m.Name == "Weg" then V(0.9, 0.9, 0.9) else V(0, 0, 1.3)) -- der Schmuck sitzt vor der Wand
	return { cf = cf :: CFrame, g = g, weit = g.Magnitude / 2 }
end
local function ausschneiden(t: BasePart, k: Kasten)
	if t.Parent == nil then return end
	local d, s = t.Position - k.cf.Position, t.Size
	local r = k.weit + math.max(s.X, s.Y, s.Z) / 2
	if math.abs(d.X) > r or math.abs(d.Y) > r or math.abs(d.Z) > r then return end
	if Form.zierde(t, k.cf, k.g) then SB.ab += 1 end
end
local function schmuckWeg(k: Kasten)
	for _, name in SB.ORTE do
		local o = workspace:FindFirstChild(name)
		if not o then continue end
		local l = liste(o)
		local n = #l -- was beim Aufschneiden dazukommt, ist schon geschnitten
		for von = 1, n, 900 do -- in Häppchen: höchstens 900 je Bild
			table.insert(reihe, { tun = function()
				for i = von, math.min(n, von + 899) do
					local t = l[i]
					if t then ausschneiden(t, k) end
				end
			end })
		end
	end
end

-- ---------- Marken ----------
local function werfen(ort: Vector3, n: number, wucht: number, farbe: Color3, stoff: Enum.Material)
	local f: Werfer? = Knallbild.werfen
	if f then f(ort, n, { wucht = wucht, farben = { farbe, farbe:Lerp(STAUB, 0.3), farbe:Lerp(RUSS, 0.4) }, stoff = stoff, karte = true, lang = 1.5 }) end
end
local function zeigen(m: Instance, frisch: boolean)
	if bilder[m] then return end
	local b: Bild = { rand = {}, schutt = {} }
	bilder[m] = b
	SB.marken += 1
	local cf = m:GetAttribute("Ort")
	if typeof(cf) ~= "CFrame" then return end
	local ort: CFrame = cf :: any
	local nr = tonumber(m:GetAttribute("Nr")) or 1
	local farbe: Color3 = (m:GetAttribute("Farbe") :: any) or rgb(150, 146, 138)
	local name: string = tostring(m:GetAttribute("Stoff") or "Concrete")
	local stoff, wie, variante = stoffVon(name), art(name), tostring(m:GetAttribute("Variante") or "")
	table.insert(haufen, b)
	if m.Name == "Trichter" then
		local r = tonumber(m:GetAttribute("Weite")) or 2
		table.insert(reihe, { tun = function()
			saat = nr * 7919 % 2147483646 + 1
			trichter(b, ort.Position, r, farbe, stoff, variante)
		end })
		return
	end
	if m.Name == "Narbe" then
		local r = tonumber(m:GetAttribute("Weite")) or 1.5
		local vor = -ort.LookVector
		table.insert(reihe, { tun = function()
			saat = nr * 7919 % 2147483646 + 1
			narbe(b, ort, r, farbe, stoff, variante)
			schutt(b, ort.Position + vor * 0.8, vor, r * 0.5, menge(4 + r * 2), farbe, stoff, wie)
			if frisch then werfen(ort.Position + vor * 0.3, 4, math.clamp(r / 2.5, 0.4, 1), farbe, stoff) end
		end })
		return
	end
	local k = kastenVon(m)
	if not k then return end
	local g: Vector3 = m:GetAttribute("Groesse") :: any
	schmuckWeg(k)
	if m.Name == "Loch" then
		local durch, unten = m:GetAttribute("Durch") == true, m:GetAttribute("Unten") == true
		local raus = -ort.LookVector
		table.insert(reihe, { tun = function()
			saat = nr * 7919 % 2147483646 + 1
			rand(b, ort, g, farbe, stoff, variante, wie, durch, unten)
		end })
		table.insert(reihe, { tun = function()
			saat = nr * 104729 % 2147483646 + 1
			local sturz = math.min(3, tonumber(m:GetAttribute("Sturz")) or 0)
			local n = menge(math.clamp(g.X * g.Y * math.min(g.Z, 2) * 0.5, 5, 20) * (1 + sturz * 0.4))
			local flach = V(raus.X, 0, raus.Z)
			if flach.Magnitude < 0.1 then flach = V(0, 0, 1) end
			flach = flach.Unit
			schutt(b, ort.Position + flach * (g.Z / 2 + 0.5), flach, g.X * 0.6, n, farbe, stoff, wie)
			if durch then schutt(b, ort.Position - flach * (g.Z / 2 + 0.5), -flach, g.X * 0.5, math.ceil(n * 0.6), farbe, stoff, wie) end
			if frisch then werfen(ort.Position + raus * (g.Z / 2 + 0.3), 5 + math.floor(g.X * 1.5), math.clamp(g.X / 3, 0.5, 1.4), farbe, stoff) end
		end })
		if frisch then Ton.spiele(if g.X > 4 or (tonumber(m:GetAttribute("Sturz")) or 0) > 0 then "rk_einsturz" else "rk_truemmer", ort.Position) end
	else -- „Weg“
		table.insert(reihe, { tun = function()
			saat = nr * 104729 % 2147483646 + 1
			local her: Vector3 = (m:GetAttribute("Her") :: any) or ort.Position
			local raus = V(ort.X - her.X, 0, ort.Z - her.Z)
			raus = if raus.Magnitude > 0.2 then raus.Unit else V(0, 0, 1)
			local gross = math.min(6, (g.X * g.Y * g.Z) ^ (1 / 3))
			schutt(b, ort.Position + V(0, 0.3, 0), raus, gross * 0.6, menge(math.clamp(gross * 2.6, 2, 12)), farbe, stoff, wie)
			if frisch then werfen(ort.Position, 2 + math.floor(gross * 2), math.clamp(gross / 3, 0.4, 1.3), farbe, stoff) end
		end })
	end
end
local function aus(m: Instance)
	local b = bilder[m]
	if not b then return end
	bilder[m] = nil
	SB.marken -= 1
	weg(b.rand)
	weg(b.schutt)
	local i = table.find(haufen, b)
	if i then table.remove(haufen, i) end
	local j = table.find(duenn, b)
	if j then table.remove(duenn, j) end
end

local function leeren()
	for m in table.clone(bilder) do aus(m) end
	table.clear(reihe)
	table.clear(neue)
	table.clear(haufen)
	table.clear(duenn)
	if ordner then ordner:ClearAllChildren() end
	SB.teile, SB.marken, SB.ab = 0, 0, 0
end
local function hoeren(k: Instance)
	leeren()
	local function da(o: Instance, frisch: boolean)
		if o.Name ~= "Loecher" then return end
		for _, m in o:GetChildren() do zeigen(m, frisch) end
		o.ChildAdded:Connect(function(m: Instance) zeigen(m, true) end)
		o.ChildRemoved:Connect(aus)
	end
	k.ChildAdded:Connect(function(o: Instance) da(o, true) end)
	local o = k:FindFirstChild("Loecher")
	if o then da(o, false) end
end

-- Je Bild ein Happen; zuerst kommt, was man sieht
function SB.schritt()
	if #neue > 0 then
		local l = neue
		neue = {}
		for m in bilder do
			local k = if m.Name == "Loch" or m.Name == "Weg" then kastenVon(m) else nil
			if k then
				for _, t in l do ausschneiden(t, k) end
			end
		end
	end
	local ab = SB.teile
	while #reihe > 0 and SB.teile - ab < SB.JE_BILD do
		local a = table.remove(reihe, 1) :: Auftrag
		a.tun()
		if SB.teile == ab then break end -- ein Happen Wandschmuck: reicht für dieses Bild
	end
	platz()
end

function SB.start()
	local o = Instance.new("Folder")
	o.Name = "Sprengbild"
	o.Parent = workspace
	ordner = o
	Leistung.beiKarte(hoeren)
	local k = workspace:FindFirstChild("Karte")
	if k then hoeren(k) end
	RunService.Heartbeat:Connect(SB.schritt)
end

return SB
