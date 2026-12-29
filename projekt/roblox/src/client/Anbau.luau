--!strict
-- Anbau (25.12.): Karten mit neuem Aussehen (shared/Kartenbild.luau) bekommen am Boden, was draußen im Winter dort liegt – angewehter Schnee am Fuß der
-- Wände und Kisten, Brocken in kleinen Gruppen, Trittspuren vor den Türen. Rohre und Kabel an den Wänden macht Mauerwerk.luau gleich mit.
-- Jeder Rechner baut es selbst, mit eigenem festem Zufall: Zweimal gebaut sieht es gleich aus. Alles bleibt niedriger als 0,55 Studs, niemand stößt daran,
-- kein Schuss trifft es. „Mittel“ bekommt nur ein paar Trittspuren aus einfachen Teilen, „Niedrig“ nichts.
-- Was nur zu einer Kartengruppe gehört, steht in Anbauneon, Anbaurost und Anbaustadt.
-- Dazu schaltet dieses Modul auf „Hoch“ die Schatten einiger großer Teile ein (Dächer, Bögen) und nimmt sie bei Ruckeln als Erstes wieder weg.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local KB = require(RS.Shared.Kartenbild)
local Form = require(RS.Shared.Form)
local Leistung = require(script.Parent.Leistung)
local Zierwerk = require(script.Parent.Zierwerk)
local Bildart = require(RS.Shared.Bildart)
local Weichfleck = require(script.Parent.Weichfleck)
local Laubwerk = require(script.Parent.Laubwerk)
local EIGEN: Bildart.Eigenbau = {} -- Name der Karte → ihre eigenen Anbauten
for _, gruppe in { require(script.Parent.Anbauneon), require(script.Parent.Anbaurost), require(script.Parent.Anbaustadt), require(script.Parent.Anbauhoehe), require(script.Parent.Anbautempel), require(script.Parent.Anbauwueste), require(script.Parent.Anbaueis), require(script.Parent.Anbaulava) } do
	for name, f in gruppe do EIGEN[name] = f end
end
local LEER: KB.Anbauten = { teile = { 0, 0, 0 }, schatten = 0, netze = 0 } -- Karten, die nur zusätzliche Schatten bestellen

local A = {}
A.HOCH = 0.55 -- höher wird hier nichts: Darüber bräuchte es auf dem Server einen festen Körper (Huelle.luau)
A.fertig = false
A.teile, A.schatten, A.netze = 0, 0, 0
A.spuren, A.platten = 0, 0 -- Abdrücke, Betonplatten
A.wirft = false -- sind die zusätzlichen Schatten gerade an?
A.sekunden = 0
A.GEDULD = 45
A.WEG = 110 -- so viele Schneebrocken ungefähr an allen Wegrändern zusammen

type Kasten = { x: number, z: number, hx: number, hz: number, oben: number, rand: boolean } -- fester Block von oben gesehen

local ordner: Folder?, laub: Folder? = nil, nil
local karte: Instance? = nil
local werfer: { BasePart } = {} -- alles, was hier einen Schatten dazubekommt
local stufe, lauf = 0, 0
local saat = 1
local function z(): number
	saat = (saat * 16807) % 2147483647
	return saat / 2147483647
end

local function teil(groesse: Vector3, cf: CFrame, farbe: Color3, stoff: Enum.Material, form: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = "Anbau"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	if form then p.Shape = form end
	p.Size, p.CFrame, p.Color, p.Material = groesse, cf, farbe, stoff
	p.Parent = ordner
	A.teile += 1
	return p
end

-- fertige Form (gezählt: davon gibt es nur einen kleinen Vorrat)
local function netz(p: Part, art: Form.Art)
	Form.netz(p, art)
	A.netze += 1
end
local function schatten(an: boolean)
	A.wirft = an
	for _, t in werfer do t.CastShadow = an end
end

local function abbauen()
	lauf += 1
	schatten(false)
	table.clear(werfer)
	Weichfleck.aus()
	if ordner then ordner:Destroy() end
	if laub then laub:Destroy() end
	ordner, laub = nil, nil
	A.teile, A.schatten, A.netze, A.fertig = 0, 0, 0, false
end

local function bauen(kt: Instance, bild: KB.Bild, plan: KB.Anbauten)
	local meiner = lauf
	-- wie das Mauerwerk: erst wenn die Karte ganz da ist
	local ende = os.clock() + A.GEDULD
	while not Zierwerk.fertig and os.clock() < ende and lauf == meiner do task.wait(0.1) end
	if lauf ~= meiner or not kt.Parent then return end
	local zeit = Leistung.bauzeit(function(): boolean return lauf == meiner and kt.Parent ~= nil end)
	local weiter = zeit.weiter
	local o = Instance.new("Folder")
	o.Name = "Anbau"
	o.Parent = workspace
	ordner = o
	local grenze = plan.teile[math.clamp(stufe, 1, 3)]
	local vorrat = plan.netze - (if stufe >= 3 and plan.laub then Laubwerk.bedarf(kt, plan.laub.krone, plan.laub.palme) else 0) -- so viele fertige Formen bleiben neben den Laubschöpfen
	local bx, bz = ((kt:GetAttribute("Breite") or 0) :: number) / 2, ((kt:GetAttribute("Tiefe") or 0) :: number) / 2

	local weiche = if grenze > 0 then Weichfleck.ersetzen(kt) else {} -- zuerst: Auf den alten Scheiben soll nichts mehr liegen
	-- Was steht am Boden? Alles steht rechtwinklig, manche Hütte aber um eine Vierteldrehung gedreht: Breite und Tiefe entlang der Karte ausrechnen
	local fest: { Kasten } = {}
	local bloecke: { BasePart } = {}
	local tueren: { BasePart }, haeuser: { BasePart } = {}, {}
	local hausboeden: { BasePart } = {}
	type Platte = { t: Part, x: number, z: number, r: number, oben: number }
	local flach: { Platte } = {} -- was als Platte auf dem Boden liegt: Wege, Flecken, Pfützen; r = so weit reicht sie höchstens
	local gross = bild.schatten or {}
	for i, t in kt:GetDescendants() do
		if t:IsA("Part") then
			local p, g = t.Position, t.Size
			if g.X * g.Z > 200 and g.Y < 0.4 and t:GetAttribute("Hausboden") then table.insert(hausboeden, t) end
			if t.CanCollide and (t.Name == "Wand" or t.Name == "Kiste" or t.Name == "Mauer") and p.Y - g.Y / 2 < 0.3 and p.Y < 40 then
				local walze = t.Shape == Enum.PartType.Cylinder
				local r, l = t.CFrame.RightVector, t.CFrame.LookVector
				local hx = if walze then g.Y / 2 else (math.abs(r.X) * g.X + math.abs(l.X) * g.Z) / 2
				local hz = if walze then g.Z / 2 else (math.abs(r.Z) * g.X + math.abs(l.Z) * g.Z) / 2
				table.insert(fest, { x = p.X, z = p.Z, hx = hx, hz = hz, oben = if walze then g.X else g.Y, rand = t.Name == "Mauer" })
				table.insert(bloecke, t)
				if t.Name == "Wand" and t.Material == Enum.Material.WoodPlanks then table.insert(haeuser, t) end
			elseif t.Name == "Tuer" and p.Y - g.Y / 2 < 0.5 then
				table.insert(tueren, t)
			elseif not t.CanCollide and t.Transparency < 0.95 and p.Y < 0.4 and p.Y > -1 and g.X * g.Z + g.Y * g.Z > 1 and t.CFrame.LookVector.Y < 0.01 then
				local cf = t.CFrame
				table.insert(flach, { t = t, x = p.X, z = p.Z, r = g.Magnitude / 2, oben = p.Y + (math.abs(cf.RightVector.Y) * g.X + math.abs(cf.UpVector.Y) * g.Y + math.abs(cf.LookVector.Y) * g.Z) / 2 })
			end
			if stufe >= 3 and gross[t.Name] then table.insert(werfer, t) end
		end
		if i % 200 == 0 and not weiter() then return end
	end
	local function frei(x: number, zz: number, r: number): boolean
		if math.abs(x) > bx - r or math.abs(zz) > bz - r then return false end
		for _, k in fest do
			if math.abs(x - k.x) < k.hx + r and math.abs(zz - k.z) < k.hz + r then return false end
		end
		return true
	end

	local function hausFrei(): boolean
		-- Zebrastreifen, Bordsteine, Abläufe und Eisbrocken gehören nach draußen: Was auf dem Fußboden eines begehbaren Hauses gelandet ist, kommt wieder weg.
		-- (Erst hinterher: Ein anderes „frei“ würde den festen Zufall verschieben, und die ganze Karte sähe anders aus.)
		if #hausboeden == 0 then return true end
		for i, t in (ordner :: Instance):GetChildren() do
			if t:IsA("BasePart") and t.Position.Y < 2 then
				local p, cf, g = t.Position, t.CFrame, t.Size
				local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
				local hy = (math.abs(r.Y) * g.X + math.abs(u.Y) * g.Y + math.abs(l.Y) * g.Z) / 2
				for _, h in hausboeden do
					local quer = math.abs(h.CFrame.RightVector.X) < 0.5
					local hx, hz = (if quer then h.Size.Z else h.Size.X) / 2, (if quer then h.Size.X else h.Size.Z) / 2
					if math.abs(p.X - h.Position.X) < hx + (math.abs(r.X) * g.X + math.abs(u.X) * g.Y + math.abs(l.X) * g.Z) / 2 - 1.2
						and math.abs(p.Z - h.Position.Z) < hz + (math.abs(r.Z) * g.X + math.abs(u.Z) * g.Y + math.abs(l.Z) * g.Z) / 2 - 1.2
						and p.Y + hy > h.Position.Y + h.Size.Y / 2 then
						t:Destroy()
						local n = table.find(werfer, t)
						if n then table.remove(werfer, n) end
						A.teile -= 1
						break
					end
				end
			end
			if i % 200 == 0 and not weiter() then return false end
		end
		return true
	end

	-- Alle Seiten sammeln, an denen Schnee liegen bleibt; die von der Sonne beschienenen zuerst: Dort sieht man im Streiflicht sein Relief
	type Seite = { x: number, z: number, nx: number, nz: number, lang: number, wert: number, saat: number }
	local seiten: { Seite } = {}
	local s = if bild.sonne then bild.sonne.richtung else Vector3.new(0, 1, 0)
	for _, k in fest do
		for _, n in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local nx, nz = n[1], n[2]
			local lang = if nx ~= 0 then k.hz * 2 else k.hx * 2
			if lang < 1.6 then continue end
			local x, zz = k.x + nx * k.hx, k.z + nz * k.hz
			if k.rand and nx * x + nz * zz > 0 then continue end -- Außenseite der Mauer
			-- lange Mauern in Stücke
			local st = math.max(1, math.floor(lang / 12 + 0.5))
			for j = 1, st do
				local v = (j - 0.5) / st * lang - lang / 2
				local sx, sz = x + math.abs(nz) * v, zz + math.abs(nx) * v
				if not frei(sx + nx * 0.9, sz + nz * 0.9, 0.7) then continue end
				local nr = math.floor(math.abs(sx * 31 + sz * 57 + nx * 7 + nz * 13)) % 99991 + 11
				saat = nr
				z()
				table.insert(seiten, { x = sx, z = sz, nx = nx, nz = nz, lang = lang / st, wert = (if nx * s.X + nz * s.Z > 0.2 then 1 else 0.35) * (0.6 + z() * 0.8) * (if k.rand then 0.8 else 1), saat = nr })
			end
		end
		if not weiter() then return end
	end
	table.sort(seiten, function(a: Seite, b: Seite): boolean
		if a.wert ~= b.wert then return a.wert > b.wert end
		if a.x ~= b.x then return a.x < b.x end
		return a.z < b.z
	end)

	-- Höhe des Bodens an einer Stelle und das Teil, das dort oben liegt (nil = der Boden selbst)
	local hier: { Platte } = {} -- nur was in der Nähe der Tür liegt: Alle Platten bei jedem Schritt zu prüfen, dauerte 30-mal so lange
	local function boden(x: number, zz: number): (number, BasePart?)
		local oben, was: BasePart? = 0, nil
		for _, k in hier do
			local t = k.t
			if k.oben <= oben or math.abs(x - k.x) > k.r or math.abs(zz - k.z) > k.r then continue end
			local g = t.Size
			local o = t.CFrame:PointToObjectSpace(Vector3.new(x, t.Position.Y, zz))
			local drin
			if t.Shape == Enum.PartType.Cylinder then
				drin = (o * Vector3.new(0, 1, 1)).Magnitude < math.min(g.Y, g.Z) / 2
			else
				drin = math.abs(o.X) < g.X / 2 and math.abs(o.Z) < g.Z / 2
			end
			if drin then oben, was = k.oben, t end
		end
		return oben, was
	end
	-- Alte Betonplatten in der Gasse: abgelaufen, leicht verrutscht, hier und da fehlt eine. Flach wie die Wege, niemand bleibt daran hängen
	A.platten = 0
	for _, f in if stufe >= 3 then plan.platten or {} else {} do
		hier = flach
		local nx, nz = math.max(1, math.floor((f.x1 - f.x0) / f.lang + 0.5)), math.max(1, math.floor((f.z1 - f.z0) / f.breit + 0.5))
		local lx, lz = (f.x1 - f.x0) / nx, (f.z1 - f.z0) / nz
		for i = 1, nx do
			for j = 1, nz do
				saat = 9000 + i * 311 + j * 7919
				z()
				local fehlt = z() < 0.1
				local x, zz = f.x0 + (i - 0.5) * lx + (z() - 0.5) * 0.12, f.z0 + (j - 0.5) * lz + (z() - 0.5) * 0.12
				local ton, dreh = 0.88 + z() * 0.2, (z() - 0.5) * 0.02
				if fehlt or A.teile > grenze * 0.4 then continue end
				local gut = true
				for _, eck in { { 0, 0 }, { -0.45, -0.45 }, { 0.45, -0.45 }, { -0.45, 0.45 }, { 0.45, 0.45 } } do
					local px, pz = x + eck[1] * lx, zz + eck[2] * lz
					if not frei(px, pz, 0.35) or boden(px, pz) > 0 then gut = false end
				end
				if not gut then continue end
				local c0 = f.farbe
				local p = teil(Vector3.new(lx - 0.16, 0.08, lz - 0.16), CFrame.new(x, 0.02 + z() * 0.012, zz) * CFrame.Angles(0, dreh, 0), Color3.new(c0.R * ton, c0.G * ton, c0.B * ton), Enum.Material.Concrete)
				KB.auftragen(p, f.stoff)
				table.insert(flach, { t = p, x = x, z = zz, r = p.Size.Magnitude / 2, oben = p.Position.Y + 0.04 })
				A.platten += 1
			end
		end
		if not weiter() then return end
	end

	local eigen = EIGEN[(kt:GetAttribute("Bild") or "") :: string]
	if eigen or #weiche > 0 then
		local zeug: Bildart.Anbauzeug = { karte = kt, bild = bild, stufe = stufe, breite = bx * 2, tiefe = bz * 2, bloecke = bloecke, weiter = weiter, frei = frei, z = z,
			seiten = function(b: BasePart): { Bildart.Seite }
				local l, g = {}, b.Size
				for i, w in { 0, math.pi / 2, math.pi, -math.pi / 2 } do
					local quer = i % 2 == 0
					l[i] = { cf = b.CFrame * CFrame.Angles(0, w, 0) * CFrame.new(0, 0, (if quer then g.X else g.Z) / 2), b = if quer then g.Z else g.X, h = g.Y }
				end
				return l
			end,
			teil = function(groesse: Vector3, cf: CFrame, farbe: Color3, stoff: Enum.Material, form: Enum.PartType?, variante: string?): Part
				local p = teil(groesse, cf, farbe, stoff, form)
				if variante then KB.auftragen(p, variante) end
				return p
			end,
			netz = function(p: Part, art: string) if stufe >= 3 and A.netze < vorrat then netz(p, art :: any) end end,
			boden = function(x: number, zz: number): (number, BasePart?)
				hier = flach
				return boden(x, zz)
			end,
			saat = function(nr: number)
				saat = math.floor(math.abs(nr)) % 99991 + 11
				z()
			end,
			platz = function(): number return grenze - A.teile end }
		for i, e in weiche do
			Weichfleck.fleck(zeug, e.x, e.z, e.r, e.f, e.art)
			if i % 12 == 0 and not weiter() then return end
		end
		if eigen then eigen(zeug) end
		if not weiter() then return end
	end

	local baum = plan.laub
	if baum and stufe >= 3 then
		local f = Instance.new("Folder")
		f.Name = "Laubwerk"
		f.Parent = workspace
		laub = f
		Laubwerk.bauen(kt, baum.krone, baum.palme, f, weiter)
		if not weiter() then return end
	end

	-- ab hier Schnee: nur für Karten mit einer Schneefarbe
	local schnee = plan.schneefarbe
	if not schnee then
		if not hausFrei() then return end
		if stufe >= 3 then schatten(Leistung.sparen < 1) end
		A.spuren = 0
		A.sekunden = zeit.sekunden()
		A.fertig = true
		return
	end
	-- Trittspuren: von jeder Tür ein paar Schritte hinaus in den Schnee. Geräumte Wege behalten keine: Dort lägen sie unter der Platte.
	-- Ein Abdruck sind zwei flache runde Mulden (Ballen und Ferse), auf „Hoch“ mit hellem aufgeworfenem Rand
	local spur, rand = schnee:Lerp(Color3.fromRGB(96, 112, 138), 0.42), schnee:Lerp(Color3.new(1, 1, 1), 0.35)
	local SCHNEE = Enum.Material.Snow
	local function mulde(x: number, zz: number, d: number, hoch: number, farbe: Color3)
		teil(Vector3.new(0.02, d, d), CFrame.new(x, hoch - 0.01, zz) * CFrame.Angles(0, 0, math.pi / 2), farbe, SCHNEE, Enum.PartType.Cylinder)
	end
	A.spuren = 0
	for nr, t in tueren do
		if A.teile > grenze * (if stufe >= 3 then 0.35 else 0.9) then break end
		local p = t.Position
		local quer = (t.Size.X < t.Size.Z) == (math.abs(t.CFrame.RightVector.X) > 0.5) -- die Tür schaut nach ±X
		local haus: BasePart?, nah = nil, 1e9
		for _, h in haeuser do
			local d = (Vector3.new(h.Position.X, 0, h.Position.Z) - Vector3.new(p.X, 0, p.Z)).Magnitude
			if d < nah then haus, nah = h, d end
		end
		if not haus or nah > 16 then continue end
		local rx, rz = if quer then math.sign(p.X - haus.Position.X) else 0, if quer then 0 else math.sign(p.Z - haus.Position.Z)
		if rx == 0 and rz == 0 then continue end
		hier = {}
		for _, k in flach do
			if math.abs(p.X - k.x) < k.r + 13 and math.abs(p.Z - k.z) < k.r + 13 then table.insert(hier, k) end
		end
		-- fünf Richtungen probieren und die nehmen, die am weitesten durch Schnee führt
		local beste: { { number } } = {}
		for versuch = 1, 5 do
			saat = 77 + nr * 131 + versuch * 977
			z()
			local w = math.atan2(rz, rx) + (versuch - 3) * 0.42 + (z() - 0.5) * 0.3
			local x, zz = p.X + rx * 1.1, p.Z + rz * 1.1
			local weg: { { number } } = {}
			for i = 1, if stufe >= 3 then 11 else 6 do
				w += (z() - 0.5) * 0.22
				x += math.cos(w) * 0.95
				zz += math.sin(w) * 0.95
				local seite = if i % 2 == 0 then 0.26 else -0.26
				local fx, fz = x - math.sin(w) * seite, zz + math.cos(w) * seite
				if not frei(fx, fz, 0.5) then break end
				local h, was = boden(fx, fz)
				if was and select(2, KB.roh(was)) ~= SCHNEE then continue end
				local h2 = boden(fx - math.cos(w) * 0.34, fz - math.sin(w) * 0.34)
				if math.abs(h - h2) < 0.004 then table.insert(weg, { fx, fz, w, h }) end
			end
			if #weg > #beste then beste = weg end
		end
		for _, b in beste do
			local fx, fz, w, h = b[1], b[2], b[3], b[4]
			if stufe >= 3 then mulde(fx + 0.02, fz + 0.03, 0.66, h + 0.012, rand) end
			mulde(fx, fz, 0.52, h + 0.022, spur)
			mulde(fx - math.cos(w) * 0.34, fz - math.sin(w) * 0.34, 0.38, h + 0.022, spur)
			A.spuren += 1
		end
		if not weiter() then return end
	end

	-- An den Rändern der geräumten Wege liegen Brocken vom Räumen, in Haufen und ungleich weit weg: Sonst wäre der Übergang eine Linie wie mit dem Lineal
	if stufe >= 3 then
		local wege: { Platte } = {}
		for _, k in flach do
			if k.t.Name == "Weg" and k.t.Shape == Enum.PartType.Block then table.insert(wege, k) end
		end
		local jeder = math.floor(A.WEG / math.max(1, #wege * 2) / 4 + 0.5)
		for nr, k in wege do
			local g, cf = k.t.Size, k.t.CFrame
			local laengs = g.X >= g.Z
			local lang, breit = if laengs then g.X else g.Z, if laengs then g.Z else g.X
			for _, s2 in { -1, 1 } do
				saat = 5000 + nr * 211 + s2 * 37
				z()
				for i = 1, jeder do
					local v = ((i - 0.15 - z() * 0.7) / jeder - 0.5) * lang
					for _ = 1, 3 + math.floor(z() * 3) do
						local v2, q = v + (z() + z() - 1) * 2.6, s2 * (breit / 2 + (z() - 0.35) * 0.9)
						local p = cf * (if laengs then Vector3.new(v2, 0, q) else Vector3.new(q, 0, v2))
						local d = math.min(0.2 + z() * z() * 0.34, (A.HOCH - k.oben) / 1.05) -- schräg gelegt reicht ein Brocken bis zum 1,05-Fachen über den Weg
						if A.netze >= vorrat * 0.5 or not frei(p.X, p.Z, 0.6) then continue end
						local b = teil(Vector3.new(d * (1 + z() * 0.6), d * 0.8, d), CFrame.new(p.X, k.oben + d * 0.2, p.Z) * CFrame.Angles(z() * 0.5, z() * 6, z() * 0.5), schnee, Enum.Material.SmoothPlastic)
						netz(b, "fels")
					end
				end
			end
			if not weiter() then return end
		end
	end

	-- Wehen und Brocken
	for _, e in if stufe >= 3 then seiten else {} do -- fertige Formen nur auf „Hoch“
		if A.teile > grenze - 9 or A.netze > vorrat - 9 then break end
		saat = e.saat * 7 + 3
		z()
		local qx, qz = math.abs(e.nz), math.abs(e.nx) -- die Wand entlang
		local cf = CFrame.lookAt(Vector3.new(), Vector3.new(e.nx, 0, e.nz)) -- −Z zeigt von der Wand weg: Dorthin läuft der Keil flach aus
		local n = if e.lang > 8 then 2 else 1
		for i = 1, n do
			local b = math.min(e.lang - 0.8, 2.2 + z() * 3.4)
			local v = (z() - 0.5) * math.max(0, e.lang - b - 0.8)
			local tief, hoch = 1.5 + z() * 1.1, 0.3 + z() * 0.22
			local x, zz = e.x + qx * v, e.z + qz * v
			if not frei(x + e.nx * (tief + 0.2), zz + e.nz * (tief + 0.2), 0.2) then continue end
			-- eine flache Wehe an der Wand, daneben eine kleinere: zusammen eine unruhige Kante statt einer glatten Beule
			local ton = schnee:Lerp(Color3.new(1, 1, 1), z() * 0.1)
			for j = 0, if e.lang > 4 then 1 else 0 do
				local m = if j == 0 then 1 else 0.5 + z() * 0.25
				local seite = if j == 0 then 0 else (if z() < 0.5 then -1 else 1) * b * 0.46
				local h = hoch * m
				local w = teil(Vector3.new(b * m, h * 1.9, tief * 2 * m), CFrame.new(x + qx * seite + e.nx * 0.3, h * 0.05, zz + qz * seite + e.nz * 0.3) * cf.Rotation * CFrame.Angles(0, (z() - 0.5) * 0.3, 0), ton, Enum.Material.SmoothPlastic)
				netz(w, "wolke")
			end
		end
		-- Brocken in einer Gruppe, nie einzeln verstreut; kleinere als 0,3 Studs sieht niemand, sie kosten aber gleich viel
		if z() < 0.62 then
			local v = (z() - 0.5) * math.max(0, e.lang - 2)
			for i = 1, 2 + math.floor(z() * 3) do
				local g = 0.3 + z() * z() * 0.24
				local x, zz = e.x + qx * (v + (z() - 0.5) * 2.4) + e.nx * (1.2 + z() * 1.5), e.z + qz * (v + (z() - 0.5) * 2.4) + e.nz * (1.2 + z() * 1.5)
				if not frei(x, zz, 0.5) then continue end
				local p = teil(Vector3.new(g * (1 + z() * 0.5), g * 0.8, g), CFrame.new(x, g * 0.26, zz) * CFrame.Angles(z() * 0.5, z() * 6, z() * 0.5), schnee:Lerp(Color3.fromRGB(150, 172, 200), z() * 0.35), Enum.Material.SmoothPlastic)
				netz(p, "fels")
				if g > 0.38 and A.schatten < plan.schatten then
					table.insert(werfer, p)
					A.schatten += 1
				end
			end
		end
		if not weiter() then return end
	end
	if not hausFrei() then return end
	if stufe >= 3 then schatten(Leistung.sparen < 1) end
	A.sekunden = zeit.sekunden()
	A.fertig = true
end

-- Nachsehen, ob sich Karte oder Grafikstufe geändert haben
function A.pruefen()
	local kt, s = workspace:FindFirstChild("Karte"), Leistung.stufe
	if kt == karte and s == stufe then
		-- Wird es eng, fallen die zusätzlichen Schatten als Erstes weg (und kommen mit der Entlastung zurück)
		if A.fertig and #werfer > 0 and A.wirft ~= (Leistung.sparen < 1) then schatten(Leistung.sparen < 1) end
		return
	end
	karte, stufe = kt, s
	abbauen()
	local bild = KB.fuer(if kt then kt:GetAttribute("Bild") :: string? else nil)
	local plan = bild and (bild.anbau or (if bild.schatten then LEER else nil))
	if kt and bild and plan and s >= 2 then
		Zierwerk.pruefen() -- sonst gälte sein „fertig“ gleich noch für die alte Karte
		task.spawn(bauen, kt, bild, plan)
	else
		A.fertig = true
	end
end

function A.start()
	local zeit = 0
	RunService.Heartbeat:Connect(function(dt: number)
		zeit += dt
		if zeit < 0.5 then return end
		zeit = 0
		A.pruefen()
	end)
end

return A
