-- Baut Roboter und Waffen aus einfachen Roblox-Teilen (Server und Spieler benutzen dieselben Formen).
-- Jeder Roboter besteht aus festen, unsichtbaren Trefferzonen und sichtbaren Teilen, die an wenigen Gelenken (Motor6D) hängen.
-- Bewegt werden die Gelenke nur auf dem Rechner des Spielers (src/client/Regung.luau); auf dem Server bleibt die Figur in Grundstellung.
local D: any = require(script.Parent.Daten)
local MD = require(script.Parent.ModellDaten)
local WB = require(script.Parent.WaffenBau)
local SkinBild = require(script.Parent.SkinBild)

local B = {}

function B.farbe(hex: string?): Color3
	if not hex then return Color3.fromRGB(160, 170, 190) end
	local ok, c = pcall(Color3.fromHex, hex)
	return if ok then c else Color3.fromRGB(160, 170, 190)
end

local DUNKEL = Color3.fromRGB(38, 42, 54)
local STAHL = Color3.fromRGB(120, 128, 145)
local HOLZ = Color3.fromRGB(122, 78, 44)

local function teil(model: Instance, name: string, size: Vector3, farbe: Color3, mat: Enum.Material?, form: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = farbe
	p.Material = mat or Enum.Material.Metal
	p.Shape = form or Enum.PartType.Block
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.Massless = true
	p.Anchored = false
	p.Parent = model
	return p
end

local function schweissen(wurzel: BasePart, p: BasePart, cf: CFrame)
	p.CFrame = wurzel.CFrame * cf
	local w = Instance.new("WeldConstraint")
	w.Part0 = wurzel
	w.Part1 = p
	w.Parent = p
end

-- ---------- Modelle aus Blender (R-0.7) ----------
-- Liegt in ReplicatedStorage → Modelle → Waffen / Huete / Roboter ein Modell mit dem richtigen Namen, benutzt das Spiel es
-- statt der Klötze. Größe, Lage und Farben stellt das Spiel selbst ein. Fehlt es oder passt etwas nicht, bleiben die Klötze.
local gemeldet: { [string]: boolean } = {}
local function einmal(text: string)
	if gemeldet[text] then return end
	gemeldet[text] = true
	warn("[Blechduell] " .. text)
end
local function vorlage(ordner: string, name: string): Instance?
	-- Es darf mehrere Ordner „Modelle“ geben (der leere aus der Spieldatei und ein eingefügter): alle werden durchsucht
	local v: Instance? = nil
	for _, m in game:GetService("ReplicatedStorage"):GetChildren() do
		if m.Name == "Modelle" then
			for _, o in m:GetChildren() do
				if o.Name == ordner then v = v or o:FindFirstChild(name) end
			end
		end
	end
	if not v then return nil end
	if v:IsA("BasePart") then return v end
	for _, t in v:GetDescendants() do
		if t:IsA("BasePart") then return v end
	end
	einmal("Modell „" .. name .. "“ in Modelle/" .. ordner .. " enthält keine Teile – es wird nicht benutzt.")
	return nil
end
B.vorlage = vorlage

-- Kopie der Vorlage: auf die Größe g bringen (mal mass), Mitte an die Stelle ziel × m, an die Wurzel schweißen.
-- faerben(Teil) setzt Farbe und Material nach dem Namen des Teils.
local function einpassen(v: Instance, ziel: CFrame, g: { number }, mitte: Vector3, mass: number, wurzel: BasePart, faerben: (BasePart) -> ()): Model?
	local ok, erg = pcall(function(): Model
		local k = v:Clone()
		local modell: Model
		if k:IsA("Model") then
			modell = k
		else
			modell = Instance.new("Model")
			k.Parent = modell
		end
		local _, groesse = modell:GetBoundingBox()
		local soll = math.max(g[1], g[2], g[3]) * mass
		local ist = math.max(groesse.X, groesse.Y, groesse.Z)
		assert(ist > 0.001, "Modell ohne Ausdehnung")
		modell:ScaleTo(modell:GetScale() * soll / ist)
		local kasten = modell:GetBoundingBox()
		local dreh = modell:GetPivot()
		modell:PivotTo(ziel * CFrame.new(mitte * mass + (dreh.Position - kasten.Position)))
		for _, t in modell:GetDescendants() do
			if t:IsA("BasePart") then
				t.Anchored = false
				t.CanCollide = false
				t.CanQuery = false
				t.CanTouch = false
				t.Massless = true
				faerben(t)
				local w = Instance.new("WeldConstraint")
				w.Part0 = wurzel
				w.Part1 = t
				w.Parent = t
			end
		end
		return modell
	end)
	if ok then return erg end
	einmal("Modell „" .. v.Name .. "“ ließ sich nicht einsetzen (" .. tostring(erg) .. ") – das Spiel nimmt die Klötze.")
	return nil
end

local function v3(t: { number }): Vector3 return Vector3.new(t[1], t[2], t[3]) end

-- Farbe je Teil einer Blender-Waffe (Name des Teils = Rolle in der Modelldatei)
local W_ROLLE: { [string]: Color3 } = {
	shell = Color3.fromRGB(58, 66, 82), hand = Color3.fromRGB(58, 66, 82), stock = Color3.fromRGB(58, 66, 82), body = DUNKEL,
	grip = Color3.fromRGB(31, 34, 43), mag = Color3.fromRGB(43, 48, 60), metal = STAHL, tip = Color3.fromRGB(138, 145, 163), dk = Color3.fromRGB(25, 27, 34),
}

-- Blender-Waffen mit Holz am Schaft
local HOLZ_AN: { [string]: boolean } = { shotgun = true, ak = true, jagd = true }

-- Waffe als Modell. Vorn ist −Z, der Griff (PrimaryPart, unsichtbar) liegt im Ursprung. Anhang „Muendung“ sitzt an der Laufspitze,
-- „Ziel“ dort, wo beim Zielen der Blick durchgeht. Die Formen stehen in WaffenBau.
-- `einfach` (Waffe in der Hand der anderen Roboter): ohne Kleinteile – aus der Entfernung sieht man sie nicht, sie kosten aber bei jeder Figur Leistung.
function B.waffe(wi: number, akzent: Color3?, einfach: boolean?): Model
	local W = D.WAFFEN[wi] or D.WAFFEN[1]
	local ak = akzent or Color3.fromRGB(255, 194, 58)
	local m = Instance.new("Model")
	m.Name = "Waffe"
	local griff = teil(m, "Griff", Vector3.new(0.22, 0.6, 0.3), DUNKEL)
	griff.CFrame = CFrame.new()
	griff.Transparency = 1
	griff.CanQuery = false
	griff.CanTouch = false
	griff.CastShadow = false
	m.PrimaryPart = griff
	local md = MD.WAFFEN[W.m]
	local vor = md and vorlage("Waffen", W.m)
	local fertig: Model? = nil
	if md and vor then
		fertig = einpassen(vor, CFrame.new(), md.g, v3(md.m) - v3(md.griff), 1, griff, function(t)
			local n = string.lower(t.Name)
			t.CastShadow = false
			if n == "gl" then
				t.Color = ak
				t.Material = Enum.Material.Neon
			elseif W_ROLLE[n] then
				local holz = HOLZ_AN[W.m] and (n == "stock" or n == "hand")
				t.Color = if holz then HOLZ else W_ROLLE[n]
				t.Material = if holz then Enum.Material.Wood else Enum.Material.Metal
			end
		end)
	end
	if fertig and md then
		fertig.Name = "Blender"
		fertig.Parent = m
		WB.blender(W.m, m, griff, md, einfach)
	else
		WB.bauen(W.m, m, griff, ak, einfach)
	end
	return m
end

local KOPF_MITTE = 1.38 -- Mitte der Kopfkuppel über der Wurzel
-- Beine der Kampfroboter (Studs bei Größe 1, vom Mittelpunkt der Wurzel): seitlicher Abstand, Höhe der Hüfte, Länge von Ober- und Unterschenkel
B.BEIN = { x = 0.37, huefte = -0.78, l = 0.58 }
-- Zombies haben gleich lange Beine, stehen aber je Art verschieden breit
B.ZOMBIE_BEIN = { 0.34, 0.5, 0.6, 0.42, boss = 0.62 } :: { [number | string]: number }

export type RoboterWahl = { name: string, farbe: Color3, akzent: Color3?, zombie: boolean?, mass: number?, waffe: number?, arm: Color3?, hut: number?, schlicht: boolean?, skin: number?, team: boolean?, art: (number | string)? }

-- Hüte, deren Ersatz-Grundformen aus dem Browser-Modell zu grob wären (gleiche Schreibweise wie MD.HUT_FORMEN).
-- Krone: Reif, Samt, sechs Zacken (auf die Spitze gestellte Platten) mit Edelsteinen. Sie sitzt um die Kopfkuppel statt darüber zu schweben.
local HUT_EIGEN: { [number]: { any } } = {}
do
	local krone: { any } = {
		{ a = "z", c = { 0, -0.12, 0, 0, 0, 1, 1, 0, 0, 0, 1, 0 }, s = { 0.3, 1.34, 1.34 }, f = "#ffa411" },
		{ a = "z", c = { 0, 0.0, 0, 0, 0, 1, 1, 0, 0, 0, 1, 0 }, s = { 0.14, 1.2, 1.2 }, f = "#8c1026" },
	}
	for i = 0, 5 do
		local w = i * math.pi / 3
		local si, co = math.sin(w), math.cos(w)
		local q = math.sqrt(0.5)
		-- Achsen der Platte: zwei Diagonalen in der Tangentialebene, Dicke nach außen
		table.insert(krone, { a = "b", c = { si * 0.62, 0.08, -co * 0.62, co * q, -co * q, si, q, q, 0, si * q, -si * q, -co }, s = { 0.44, 0.44, 0.1 }, f = "#ffb52e" })
		table.insert(krone, { a = "k", c = { si * 0.62, 0.42, -co * 0.62, 1, 0, 0, 0, 1, 0, 0, 0, 1 }, s = { 0.15, 0.15, 0.15 }, f = "#ff0b24", n = true })
	end
	HUT_EIGEN[7] = krone
	-- Ringförmig verteilte Teile: Lage c für einen Punkt im Winkel w, um `kipp` nach außen geneigt, in der Ebene um `roll` gedreht
	local function rundum(w: number, r: number, y: number, kipp: number, roll: number): { number }
		local cf = CFrame.Angles(0, -w, 0) * CFrame.new(0, y, -r) * CFrame.Angles(-kipp, 0, 0) * CFrame.Angles(0, 0, roll)
		local p, a, b, c = cf.Position, cf.RightVector, cf.UpVector, -cf.LookVector
		return { p.X, p.Y, p.Z, a.X, b.X, c.X, a.Y, b.Y, c.Y, a.Z, b.Z, c.Z }
	end
	local LIEGT = { 0, 0, 1, 1, 0, 0, 0, 1, 0 } -- Drehung für stehende Walzen
	local function scheibe(y: number, h: number, d: number, f: string, n: boolean?): any
		return { a = "z", c = { 0, y, 0, table.unpack(LIEGT) }, s = { h, d, d }, f = f, n = n }
	end
	-- Hasenohren: zwei hohe Ohren mit runder Spitze und rosa Innenseite
	local hase: { any } = {}
	for _, x in { -1, 1 } do
		local function ohr(y: number, z: number, walze: boolean?): { number }
			local cf = CFrame.new(0.26 * x, -0.12, 0) * CFrame.Angles(0, 0, -0.16 * x) * CFrame.new(0, y, z) * (if walze then CFrame.Angles(0, math.pi / 2, 0) else CFrame.new())
			local p, a, b, c = cf.Position, cf.RightVector, cf.UpVector, -cf.LookVector
			return { p.X, p.Y, p.Z, a.X, b.X, c.X, a.Y, b.Y, c.Y, a.Z, b.Z, c.Z }
		end
		table.insert(hase, { a = "b", c = ohr(0.55, 0), s = { 0.34, 1.0, 0.14 }, f = "#f5f5eb" })
		table.insert(hase, { a = "z", c = ohr(1.05, 0, true), s = { 0.14, 0.34, 0.34 }, f = "#f5f5eb" })
		table.insert(hase, { a = "b", c = ohr(0.58, -0.05), s = { 0.17, 0.8, 0.08 }, f = "#ff3677" })
		table.insert(hase, { a = "z", c = ohr(0.98, -0.05, true), s = { 0.08, 0.17, 0.17 }, f = "#ff3677" })
	end
	HUT_EIGEN[4] = hase
	-- Flammenkrone: Goldreif, darüber Flammenzacken in zwei Höhen
	local flamme: { any } = { scheibe(-0.12, 0.28, 1.36, "#ff9f11"), scheibe(0, 0.12, 1.2, "#7a1206") }
	for i = 0, 7 do
		local g = if i % 2 == 0 then 0.5 else 0.36
		table.insert(flamme, { a = "b", c = rundum(i * math.pi / 4, 0.62, if i % 2 == 0 then 0.16 else 0.06, 0.12, math.pi / 4), s = { g, g, 0.1 }, f = if i % 2 == 0 then "#ff1a00" else "#ff7a12", n = true })
	end
	HUT_EIGEN[20] = flamme
	-- Piratenhut: Krempe, Kopf, vorn und hinten hochgeschlagen mit Goldkante, Totenkopf mit Knochen
	HUT_EIGEN[23] = {
		scheibe(-0.12, 0.1, 1.9, "#101014"), scheibe(0.12, 0.45, 1.15, "#101014"),
		{ a = "b", c = rundum(0, 0.66, 0.2, 0.3, 0), s = { 1.7, 0.66, 0.1 }, f = "#101014" }, { a = "b", c = rundum(math.pi, 0.66, 0.2, 0.3, 0), s = { 1.7, 0.66, 0.1 }, f = "#101014" },
		{ a = "b", c = rundum(0, 0.77, 0.53, 0.3, 0), s = { 1.74, 0.08, 0.14 }, f = "#ff9f11" }, { a = "b", c = rundum(math.pi, 0.77, 0.53, 0.3, 0), s = { 1.74, 0.08, 0.14 }, f = "#ff9f11" },
		{ a = "k", c = rundum(0, 0.75, 0.27, 0, 0), s = { 0.32, 0.32, 0.32 }, f = "#f5f5eb" },
		{ a = "b", c = rundum(0, 0.73, 0.18, 0.3, 0.6), s = { 0.72, 0.09, 0.09 }, f = "#f5f5eb" }, { a = "b", c = rundum(0, 0.73, 0.18, 0.3, -0.6), s = { 0.72, 0.09, 0.09 }, f = "#f5f5eb" },
	}
	-- Stachelkrone: schwarzer Reif, acht schräge Stacheln mit glühenden Spitzen
	local stachel: { any } = { scheibe(-0.12, 0.32, 1.38, "#101016") }
	for i = 0, 7 do
		table.insert(stachel, { a = "b", c = rundum(i * math.pi / 4, 0.72, 0.28, 0.3, 0), s = { 0.15, 0.7, 0.15 }, f = "#101016" })
		table.insert(stachel, { a = "k", c = rundum(i * math.pi / 4, 0.84, 0.66, 0, 0), s = { 0.2, 0.2, 0.2 }, f = "#ff0a05", n = true })
	end
	HUT_EIGEN[26] = stachel
end
-- Grundformen eines Huts (eigene oder die aus dem Browser-Modell)
function B.hutFormen(nr: number): { any }
	return HUT_EIGEN[nr] or MD.HUT_FORMEN[nr] or {}
end

-- Hut (1–27) auf eine Figur setzen; 0 oder nil nimmt ihn ab. Ursprung des Huts = Scheitel des Kopfes.
function B.hut(figur: Model, nr: number?, akzent: Color3?, mass: number?)
	local alt = figur:FindFirstChild("Hut")
	if alt then alt:Destroy() end
	local basis = figur:FindFirstChild("HumanoidRootPart") :: BasePart?
	local h = nr and MD.HUETE[nr]
	-- Unter einem Hut stört die Antenne: sie wird unsichtbar (und bleibt Trefferfläche)
	for _, n in { "Antenne", "Antennenkugel" } do
		local t = figur:FindFirstChild(n)
		if t and t:IsA("BasePart") and not figur:FindFirstChild(n .. "Blender") then t.Transparency = if h then 1 else 0 end
	end
	if not basis or not h then return end
	-- Der Hut hängt an der Kopfkuppel und nickt mit ihr mit
	local wurzel = (figur:FindFirstChild("Kuppel") or basis) :: BasePart
	local s = mass or 1
	local ak = akzent or Color3.fromRGB(61, 252, 255)
	local hoch = if wurzel == basis then 2.0 else 2.0 - KOPF_MITTE -- Scheitel über der Mitte der Kuppel
	local ziel = wurzel.CFrame * CFrame.new(0, hoch * s, 0)
	local function faerben(t: BasePart, e: any)
		t.Color = if e.ak then ak else B.farbe(e.f)
		t.Material = if e.n then Enum.Material.Neon elseif e.d then Enum.Material.Glass else Enum.Material.SmoothPlastic
		t.Transparency = e.d or 0
		t.CastShadow = false
	end
	local vor = vorlage("Huete", h.datei)
	if vor then
		local m = einpassen(vor, ziel, h.g, v3(h.m), s, wurzel, function(t)
			local e = h.teile[string.lower(t.Name)]
			if e then faerben(t, e) end
		end)
		if m then
			m.Name = "Hut"
			m:SetAttribute("Blender", true)
			m.Parent = figur
			return
		end
	end
	local m = Instance.new("Model")
	m.Name = "Hut"
	for i, e in B.hutFormen(nr :: number) do
		local c = e.c
		local form = if e.a == "z" then Enum.PartType.Cylinder elseif e.a == "k" then Enum.PartType.Ball else Enum.PartType.Block
		local p = teil(m, "Teil" .. i, v3(e.s) * s, Color3.new(), nil, form)
		faerben(p, e)
		p.CanQuery = false
		p.CanTouch = false
		schweissen(wurzel, p, CFrame.new(0, hoch * s, 0) * CFrame.new(c[1] * s, c[2] * s, c[3] * s, c[4], c[5], c[6], c[7], c[8], c[9], c[10], c[11], c[12]))
	end
	m.Parent = figur
end

-- Waffe an die rechte Hand hängen. Das Gelenkteil des Arms ist die Schulterkugel; der Versatz steht fest in der Schweißung
-- (nicht aus der augenblicklichen Lage gemessen), damit sie auch in einem schwingenden Arm richtig sitzt.
local function waffeAnbringen(figur: Model, wurzel: BasePart, w: Model)
	local s = tonumber((figur :: any):GetAttribute("Mass")) or 1
	w.Parent = figur
	w:PivotTo(wurzel.CFrame * CFrame.new(1.04 * s, -0.35 * s, -0.75 * s))
	local arm = figur:FindFirstChild("SchulterR") :: BasePart?
	local wc = Instance.new("Weld")
	wc.Name = "Waffengriff"
	wc.Part0 = arm or wurzel
	wc.Part1 = w.PrimaryPart :: BasePart
	wc.C0 = if arm then CFrame.new(-0.31 * s, -0.9 * s, -0.75 * s) else CFrame.new(1.04 * s, -0.35 * s, -0.75 * s)
	wc.Parent = w.PrimaryPart
end

local ROST = Color3.fromRGB(126, 70, 40)
local ROST_DUNKEL = Color3.fromRGB(74, 48, 36)
local WARNGELB = Color3.fromRGB(226, 172, 40)
-- Augenfarbe je Zombie-Art (Schlurfer, Krabbler, Koloss, Zünder, Boss)
local ZOMBIE_AUGEN: { [number | string]: Color3 } = { Color3.fromRGB(255, 60, 40), Color3.fromRGB(170, 255, 60), Color3.fromRGB(255, 120, 30), Color3.fromRGB(255, 200, 40), boss = Color3.fromRGB(255, 30, 70) }
local BOSS_MASS = 2.2

-- Roboter als Figur mit Humanoid. Höhe rund 4,6 Studs, Augenhöhe 3,7. Trefferzonen: „Head“ (Kopf) und „Rumpf“.
-- Zombies: `art` = 1 Schlurfer, 2 Krabbler, 3 Koloss, 4 Zünder oder "boss" (ohne `mass` 2,2-fach groß).
function B.roboter(o: RoboterWahl): Model
	local zombie = o.zombie == true
	local art: number | string = if o.art == "boss" then "boss" elseif type(o.art) == "number" and ZOMBIE_AUGEN[o.art] then o.art else 1
	local s = o.mass or (if zombie and art == "boss" then BOSS_MASS else 1)
	local ak = o.akzent or Color3.fromRGB(61, 252, 255)
	local METALL, LACK, NEON, ROSTIG = Enum.Material.Metal, Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.CorrodedMetal
	local ZYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
	local STEHT = CFrame.Angles(0, 0, math.pi / 2) -- Walze mit senkrechter Achse
	local VORN = CFrame.Angles(0, math.pi / 2, 0) -- Walze mit Achse nach vorn
	local m = Instance.new("Model")
	m.Name = o.name
	m:SetAttribute("Mass", s)
	local wurzel = Instance.new("Part")
	wurzel.Name = "HumanoidRootPart"
	wurzel.Size = Vector3.new(2.6, 2.6, 2.6) * s
	wurzel.Transparency = 1
	wurzel.CanCollide = true
	wurzel.CanQuery = false
	wurzel.TopSurface = Enum.SurfaceType.Smooth
	wurzel.BottomSurface = Enum.SurfaceType.Smooth
	wurzel.CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0, 1, 1)
	wurzel.CFrame = CFrame.new(0, 2.3 * s, 0)
	wurzel.Parent = m
	m.PrimaryPart = wurzel

	-- ---------- Bausteine: Maße und Lagen in Studs bei Größe 1, vom Mittelpunkt der Wurzel aus ----------
	local lage: { [BasePart]: CFrame } = { [wurzel] = CFrame.new() }
	local function ort(x: number, y: number, z: number): CFrame return CFrame.new(x * s, y * s, z * s) end
	local function setzen(name: string, size: Vector3, farbe: Color3, cf: CFrame, mat: Enum.Material?, form: Enum.PartType?): Part
		local p = teil(m, name, size * s, farbe, mat, form)
		p.CFrame = wurzel.CFrame * cf
		lage[p] = cf
		return p
	end
	-- Trefferfläche: liegt fest an der Wurzel und bewegt sich nie
	local function zone(name: string, size: Vector3, farbe: Color3, cf: CFrame, mat: Enum.Material?, form: Enum.PartType?): Part
		local p = setzen(name, size, farbe, cf, mat, form)
		p.Transparency = 1
		p.CastShadow = false
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0 = wurzel, p, cf
		w.Parent = p
		return p
	end
	local function haengen(an: BasePart, p: BasePart)
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0 = an, p, lage[an]:Inverse() * lage[p]
		w.Parent = p
	end
	local function stumm(p: BasePart)
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
	end
	-- Zierteil: hängt an einem Gelenkteil, kein Treffer, kein Schatten
	local function zier(an: BasePart, name: string, size: Vector3, farbe: Color3, cf: CFrame, mat: Enum.Material?, form: Enum.PartType?): Part
		local p = setzen(name, size, farbe, cf, mat, form)
		stumm(p)
		haengen(an, p)
		return p
	end
	local gelenke = 0
	-- Gelenk: p dreht sich gegen „an“ um den Punkt `um`. Bewegt wird nur Motor6D.Transform, und nur beim Spieler.
	local function gelenk(name: string, an: BasePart, p: BasePart, um: CFrame)
		local g = Instance.new("Motor6D")
		g.Name = name
		g.Part0, g.Part1 = an, p
		g.C0 = lage[an]:Inverse() * um
		g.C1 = lage[p]:Inverse() * um
		g.Parent = p
		gelenke += 1
	end
	-- Walze von Punkt a nach Punkt b
	local function rohrLage(a: Vector3, b: Vector3): (CFrame, number)
		return CFrame.lookAt((a + b) / 2 * s, b * s) * VORN, (b - a).Magnitude
	end

	-- Ei: Kugel mit drei verschiedenen Durchmessern (ein Kugel-Teil allein ist immer rund)
	local function ei(p: Part, x: number?, y: number?, z: number?): Part
		local e = Instance.new("SpecialMesh")
		e.MeshType = Enum.MeshType.Sphere
		if x and y and z then e.Scale = Vector3.new(x, y, z) end
		e.Parent = p
		return p
	end

	-- ---------- Trefferzonen (Größe und Lage nie ändern) ----------
	zone("Rumpf", Vector3.new(2.6, 2.6, 2.6), o.farbe, CFrame.new(), METALL, BALL)
	zone("Head", Vector3.new(1.5, 1.0, 1.4), o.arm or DUNKEL, ort(0, 1.5, 0))
	zone("Visier", Vector3.new(if zombie then 1.15 else 0.9, 0.32, 0.2), DUNKEL, ort(0, if zombie then 1.55 else 1.45, if zombie then -0.66 else -0.62))
	zone("Guertel", Vector3.new(0.3, 2.7, 2.7), if zombie then ROST_DUNKEL else o.arm or DUNKEL, ort(0, -0.35, 0) * STEHT, if zombie then ROSTIG else METALL, ZYL)
	zone("Sockel", Vector3.new(0.5, 2.0, 2.0), DUNKEL, ort(0, -1.7, 0) * STEHT, METALL, ZYL)
	zone("Schweber", Vector3.new(0.14, 1.6, 1.6), if zombie then Color3.fromRGB(120, 255, 106) else ak, ort(0, -2.0, 0) * STEHT, NEON, ZYL)

	m:SetAttribute("Bauart", if zombie then "zombie" else "beine")

	if zombie then
		-- ---------- Zombie (R-1.9): verrosteter Kampfroboter, je Art eine eigene Gestalt ----------
		-- Beine mit Knien, Arme mit Ellbogen, Kiefer und baumelnde Kabel bewegt Regung.luau. Schultern und Hände bleiben als unsichtbare Trefferflächen, wo sie immer waren.
		m:SetAttribute("Art", art)
		local auge = ZOMBIE_AUGEN[art]
		local haut = o.farbe
		local wuchtig = art == 3 or art == "boss"
		local fein = not o.schlicht or art == "boss" -- bei vielen Figuren ohne die feinsten Teile
		local RUSS = Color3.fromRGB(16, 15, 18)
		local KNOCHEN = Color3.fromRGB(198, 190, 164)
		local BLECH = Enum.Material.DiamondPlate
		local eisen = STAHL:Lerp(ROST, 0.4)
		local function dreh(x: number, y: number, z: number): CFrame return CFrame.Angles(x, y, z) end
		-- Rohr von a nach b, hängt an einem Gelenkteil
		local function rohr(an: BasePart, name: string, a: Vector3, b: Vector3, dick: number, farbe: Color3, mat: Enum.Material?): Part
			local cf, l = rohrLage(a, b)
			return zier(an, name, Vector3.new(l, dick, dick), farbe, cf, mat or ROSTIG, ZYL)
		end
		-- Gelenkteil als Rohr
		local function glied(name: string, a: Vector3, b: Vector3, dick: number, farbe: Color3): Part
			local cf, l = rohrLage(a, b)
			local p = setzen(name, Vector3.new(l, dick, dick), farbe, cf, ROSTIG, ZYL)
			stumm(p)
			return p
		end

		-- Rumpf
		local bauch: Part
		if art == 4 then
			bauch = setzen("Bauch", Vector3.new(1.75, 1.8, 1.8), Color3.fromRGB(150, 54, 34), ort(0, 0.24, 0.05) * STEHT, ROSTIG, ZYL)
		elseif art == 2 then
			bauch = ei(setzen("Bauch", Vector3.new(1.35, 1.1, 1.9), haut:Lerp(DUNKEL, 0.25), ort(0, 0.2, 0.25), ROSTIG))
		elseif wuchtig then
			bauch = ei(setzen("Bauch", Vector3.new(2.3, 2.1, 2.0), haut, ort(0, 0.3, 0.08), ROSTIG))
		else
			bauch = ei(setzen("Bauch", Vector3.new(1.5, 1.5, 1.2), haut, ort(0, 0.4, 0.1), ROSTIG))
		end
		stumm(bauch)
		bauch.CastShadow = true
		gelenk("G_Rumpf", wurzel, bauch, ort(0, -0.6, 0))
		if art ~= 4 then rohr(bauch, "Wirbel", Vector3.new(0, 0, 0.12), Vector3.new(0, -0.72, 0.04), if wuchtig then 0.9 else 0.42, DUNKEL, METALL) end

		-- Kopf: rußiges Gesicht, glühende Augen, Glut im Rachen, loser Kiefer mit Zähnen
		local kopfY = if art == 2 then 1.38 elseif wuchtig then 1.5 else 1.52
		local kopfZ = if art == 2 then -0.02 else 0.08
		local schaedel = setzen("Schaedel", if art == 2 then Vector3.new(1.1, 0.7, 1.2) elseif wuchtig then Vector3.new(1.05, 0.95, 1.05) else Vector3.new(0.98, 0.96, 1.06), if wuchtig then ROST_DUNKEL else haut:Lerp(ROST, 0.35), ort(0, kopfY, kopfZ), ROSTIG)
		if art == "boss" then schaedel.Size = Vector3.new(1.0, 0.9, 1.0) * s else ei(schaedel) end
		stumm(schaedel)
		schaedel.CastShadow = true
		gelenk("G_Kopf", bauch, schaedel, ort(0, 1.02, 0.16))
		local gesicht = kopfZ - (if art == 2 then 0.36 else 0.3)
		zier(schaedel, "Gesicht", if art == 2 then Vector3.new(0.86, 0.42, 0.5) else Vector3.new(0.78, 0.54, 0.54), RUSS, ort(0, kopfY - 0.02, gesicht), LACK, ZYL)
		zier(schaedel, "Schlund", Vector3.new(0.46, 0.2, 0.3), auge:Lerp(Color3.new(0, 0, 0), 0.25), ort(0, kopfY - 0.33, gesicht - 0.02), NEON)
		for _, x in { -1, 1 } do
			local gross = if art == 1 and x < 0 then 0.16 elseif art == 2 then 0.3 else 0.27 -- beim Schlurfer ist ein Auge halb kaputt
			zier(schaedel, if x < 0 then "AugeL" else "AugeR", Vector3.new(0.1, gross, gross), auge, ort((if art == 2 then 0.27 else 0.2) * x, kopfY + (if art == 1 and x < 0 then -0.03 else 0.03), gesicht - 0.25) * VORN, NEON, ZYL)
		end
		-- schiefe Stirnplatte: der böse Blick
		zier(schaedel, "Stirn", if art == 2 then Vector3.new(1.0, 0.12, 0.5) else Vector3.new(0.92, 0.16, 0.42), ROST, ort(0, kopfY + (if art == 2 then 0.23 else 0.27), gesicht - 0.02) * dreh(-0.38, 0, if art == 1 then 0.14 elseif art == 4 then -0.1 else 0.05), if wuchtig then BLECH else ROSTIG)
		local kiefer = setzen("Kiefer", if art == 2 then Vector3.new(0.78, 0.13, 0.86) elseif wuchtig then Vector3.new(0.84, 0.24, 0.72) else Vector3.new(0.62, 0.17, 0.66), ROST_DUNKEL, ort(0, kopfY - 0.48, gesicht + 0.02) * dreh(0.06, 0, 0), ROSTIG)
		stumm(kiefer)
		gelenk("G_Kiefer", schaedel, kiefer, ort(0, kopfY - 0.34, kopfZ + 0.06))
		zier(kiefer, "Zaehne", if art == 2 then Vector3.new(0.66, 0.14, 0.05) elseif wuchtig then Vector3.new(0.66, 0.16, 0.06) else Vector3.new(0.48, 0.12, 0.05), KNOCHEN, ort(0, kopfY - 0.36, gesicht - (if art == 2 then 0.38 else 0.29)), METALL)

		-- Arme: Schulter, Ellbogen, Klauen. In Grundstellung liegt die Hand genau dort, wo der Server sie treffen lässt.
		for _, x in { -1, 1 } do
			local seite = if x < 0 then "L" else "R"
			local schulter = setzen("Schulter" .. seite, Vector3.new(0.5, 0.9, 1.0), haut, ort(1.35 * x, 0.55, 0), ROSTIG)
			schulter.Transparency = 1
			schulter.CastShadow = false
			local oben = if art == 2 then Vector3.new(0.58 * x, 0.5, -0.2) elseif wuchtig then Vector3.new(1.12 * x, 0.72, 0) elseif art == 4 then Vector3.new(0.92 * x, 0.68, 0) else Vector3.new(0.78 * x, 0.72, 0.05)
			-- beim Krabbler stehen die Ellbogen hoch wie Spinnenbeine
			local ellbogen = if art == 2 then Vector3.new(1.42 * x, 1.06, -0.34) elseif wuchtig then Vector3.new(1.5 * x, 0.02, -0.2) else Vector3.new(1.24 * x, 0.04, -0.2)
			local hand = Vector3.new(1.45 * x, -0.1, -1.08)
			gelenk("G_Arm" .. seite, bauch, schulter, CFrame.new(oben * s))
			local dick = if wuchtig then 0.56 elseif art == 2 then 0.22 else 0.26
			rohr(schulter, "Oberarm" .. seite, oben, ellbogen, dick, eisen)
			local unterarm = glied("Unterarm" .. seite, ellbogen, hand, if wuchtig then 0.7 elseif art == 2 then 0.18 else 0.3, if art == 1 and x > 0 then DUNKEL else ROST_DUNKEL)
			gelenk("G_Ellbogen" .. seite, schulter, unterarm, CFrame.new(ellbogen * s))
			local handZone = setzen("Hand" .. seite, Vector3.new(0.7, 0.7, 0.7), ROST_DUNKEL, ort(1.45 * x, -0.1, -1.2), ROSTIG, BALL)
			handZone.Transparency = 1
			handZone.CastShadow = false
			haengen(unterarm, handZone)
			if wuchtig then
				zier(unterarm, "Faust" .. seite, Vector3.new(0.9, 0.84, 0.86), ROST_DUNKEL, ort(1.45 * x, -0.12, -1.32), ROSTIG)
				if fein then zier(unterarm, "Knoechel", Vector3.new(0.96, 0.2, 0.3), STAHL, ort(1.45 * x, 0.04, -1.66) * dreh(0.2, 0, 0), BLECH) end
				ei(zier(schulter, "Panzer" .. seite, Vector3.new(0.95, 0.86, 1.3), if art == "boss" then Color3.fromRGB(132, 28, 34) else ROST, ort(1.4 * x, 0.95, 0) * dreh(0, 0, -0.45 * x), if art == "boss" then METALL else ROSTIG))
			elseif art == 2 then
				-- Sensenklauen
				zier(unterarm, "Klaue" .. seite, Vector3.new(0.1, 0.62, 0.2), KNOCHEN:Lerp(ROST, 0.35), ort(1.42 * x, -0.3, -1.24) * dreh(0.5, 0, 0.08 * x), METALL)
				if fein then zier(unterarm, "Finger", Vector3.new(0.08, 0.44, 0.14), KNOCHEN:Lerp(ROST, 0.5), ort(1.56 * x, -0.2, -1.12) * dreh(0.3, 0, 0.3 * x), METALL) end
			else
				for i = if fein then -1 else 1, 1 do
					zier(unterarm, if i == 1 then "Klaue" .. seite else "Finger", Vector3.new(if fein then 0.09 else 0.32, 0.1, 0.52), KNOCHEN:Lerp(ROST, 0.45), ort((1.45 + (if fein then 0.13 * i else 0)) * x, -0.12 + (if i == 0 then 0.06 else 0), -1.34) * dreh(-0.35, if fein then -0.2 * i * x else 0, 0), METALL)
				end
			end
		end

		-- Becken und Beine: Oberschenkel, Knie, Schienbein, Fuß wie beim Kampfroboter (gleiche Längen)
		local hy, l = B.BEIN.huefte, B.BEIN.l
		local bx = B.ZOMBIE_BEIN[art]
		local becken = setzen("Becken", Vector3.new(bx * 2 + 0.3, if wuchtig then 0.62 else 0.4, if wuchtig then 0.62 else 0.4), ROST_DUNKEL, ort(0, hy, 0), ROSTIG, ZYL)
		stumm(becken)
		gelenk("G_Becken", wurzel, becken, ort(0, hy, 0))
		for _, x in { -1, 1 } do
			local seite = if x < 0 then "L" else "R"
			local duenn = art == 1 and x > 0 -- dem Schlurfer fehlt rechts der halbe Unterschenkel
			local dick = if wuchtig then 0.6 elseif art == 2 then 0.24 else 0.34
			local ob = glied("Bein" .. seite, Vector3.new(bx * x, hy, 0), Vector3.new(bx * x, hy - l - 0.06, 0), dick, eisen)
			gelenk("G_Bein" .. seite, becken, ob, ort(bx * x, hy, 0))
			local un = glied("Schienbein" .. seite, Vector3.new(bx * x, hy - l + 0.04, 0), Vector3.new(bx * x, hy - 2 * l, 0), if duenn then 0.16 elseif wuchtig then 0.7 else dick * 0.9, if duenn then STAHL else ROST_DUNKEL)
			gelenk("G_Knie" .. seite, ob, un, ort(bx * x, hy - l, 0))
			if fein and not duenn then zier(un, "Knie", Vector3.new(dick + 0.08, dick + 0.12, 0.2), ROST, ort(bx * x, hy - l - 0.02, -dick / 2) * dreh(0.12, 0, 0.1 * x), if wuchtig then BLECH else ROSTIG) end
			local unten = hy - 2 * l
			local g = if wuchtig then Vector3.new(0.92, 0.42, 1.3) elseif art == 2 then Vector3.new(0.3, 0.24, 0.8) else Vector3.new(0.46, 0.3, 0.86)
			local fuss = setzen("Fuss" .. seite, g, ROST_DUNKEL, ort(bx * x, unten - 0.345 + g.Y / 2, -0.1) * dreh(0, if duenn then -0.55 else -0.12 * x, 0), ROSTIG)
			stumm(fuss)
			gelenk("G_Fuss" .. seite, un, fuss, ort(bx * x, unten, 0))
		end

		-- Baumelndes Kabel mit sprühendem Ende (Gelenk oben, schwingt nach)
		local function kabel(an: BasePart, x: number, y: number, z: number, lang: number)
			if not fein then return end
			local k = glied("Kabel", Vector3.new(x, y, z), Vector3.new(x, y - lang, z - 0.03), 0.09, RUSS)
			k.Material = LACK
			gelenk("G_Kabel", an, k, ort(x, y, z))
			zier(k, "Kabelende", Vector3.new(0.13, 0.13, 0.13), Color3.fromRGB(150, 220, 255), ort(x, y - lang - 0.04, z - 0.03), NEON, BALL)
		end

		if art == 1 then
			-- Schlurfer: aufgerissene Brust mit glühendem Rest-Kern, Buckel, nur noch eine Schulterplatte
			zier(bauch, "Buckel", Vector3.new(1.05, 0.9, 0.55), ROST_DUNKEL, ort(0.05, 0.66, 0.62) * dreh(-0.35, 0, 0.12), ROSTIG)
			zier(bauch, "Loch", Vector3.new(0.12, 0.74, 0.74), RUSS, ort(0.24, 0.36, -0.46) * dreh(0, -0.3, 0) * VORN, LACK, ZYL)
			zier(bauch, "Glut", Vector3.new(0.14, 0.34, 0.34), auge, ort(0.25, 0.36, -0.48) * dreh(0, -0.3, 0) * VORN, NEON, ZYL)
			zier(bauch, "PlatteL", Vector3.new(0.74, 0.86, 0.1), haut:Lerp(ROST, 0.2), ort(-0.36, 0.5, -0.5) * dreh(0.14, 0.4, 0.16), BLECH)
			ei(zier(m:FindFirstChild("SchulterL") :: BasePart, "PanzerL", Vector3.new(0.62, 0.66, 0.86), ROST, ort(-0.98, 0.84, 0.02) * dreh(0, 0, 0.4), ROSTIG))
			kabel(bauch, -0.14, -0.02, -0.42, 0.6)
			if fein then
				zier(bauch, "PlatteR", Vector3.new(0.5, 0.42, 0.08), ROST, ort(0.36, -0.16, -0.48) * dreh(-0.5, -0.35, 0.6), BLECH)
				for i = 0, 1 do zier(bauch, "Rippe", Vector3.new(0.86 - i * 0.16, 0.09, 0.4), eisen, ort(-0.06, -0.26 - i * 0.19, -0.1) * dreh(0, 0, 0.08 - 0.2 * i), METALL) end
				zier(schaedel, "Riss", Vector3.new(0.05, 0.42, 0.05), auge, ort(-0.32, 1.84, -0.12) * dreh(-0.9, 0.2, 0.5), NEON)
				rohr(schaedel, "Antennenstumpf", Vector3.new(0.3, 1.9, 0.16), Vector3.new(0.52, 2.22, 0.24), 0.08, STAHL, METALL)
			end
		elseif art == 2 then
			-- Krabbler: langer Leib, Rückenstacheln, vier kleine Nebenaugen
			rohr(bauch, "Hals", Vector3.new(0, 0.45, -0.2), Vector3.new(0, 1.16, 0.02), 0.4, DUNKEL, METALL)
			for i = 0, if fein then 3 else 1 do
				zier(bauch, "Stachel", Vector3.new(0.12, 0.66 - i * 0.07, 0.26), KNOCHEN:Lerp(ROST, 0.55), ort(0, 0.86 - i * 0.1, 0.02 + i * 0.34) * dreh(0.5 + i * 0.12, 0, 0), METALL)
			end
			for _, x in { -1, 1 } do
				zier(bauch, if x < 0 then "PlatteL" else "PlatteR", Vector3.new(0.56, 0.08, 1.15), ROST, ort(0.42 * x, 0.6, 0.35) * dreh(0.1, 0.1 * x, -0.62 * x), BLECH)
				if fein then zier(schaedel, "Nebenauge", Vector3.new(0.08, 0.12, 0.12), auge, ort(0.44 * x, 1.52, -0.5) * VORN, NEON, ZYL) end
			end
			zier(bauch, "Glut", Vector3.new(0.5, 0.06, 0.9), auge, ort(0, -0.33, 0.25), NEON)
			kabel(bauch, 0.12, -0.2, 0.85, 0.7)
		elseif art == 3 then
			-- Koloss: gesprungener Brustpanzer, aus dem Riss glüht der Kessel
			for _, x in { -1, 1 } do zier(bauch, if x < 0 then "PlatteL" else "PlatteR", Vector3.new(0.86, 1.2 - 0.2 * (x + 1) / 2, 0.24), ROST, ort(0.5 * x, 0.3 + 0.05 * x, -0.88) * dreh(0.06 * x, -0.3 * x, 0.07 * x), BLECH) end
			zier(bauch, "Glut", Vector3.new(0.2, 1.1, 0.2), auge, ort(0.02, 0.3, -0.86) * dreh(0, 0, 0.1), NEON)
			zier(bauch, "Kessel", Vector3.new(1.6, 1.2, 1.2), ROST_DUNKEL, ort(0, 0.55, 0.86), ROSTIG, ZYL)
			rohr(bauch, "Schlot", Vector3.new(0.5, 1.0, 0.95), Vector3.new(0.62, 1.95, 1.05), 0.34, eisen)
			if fein then
				rohr(bauch, "Schlotglut", Vector3.new(0.62, 1.94, 1.05), Vector3.new(0.625, 1.99, 1.055), 0.24, auge, NEON)
				zier(bauch, "Bauchring", Vector3.new(0.2, 1.9, 1.7), ROST_DUNKEL, ort(0, -0.42, 0.06) * STEHT, METALL, ZYL)
			end
			kabel(bauch, -0.62, -0.32, -0.7, 0.55)
		elseif art == 4 then
			-- Zünder: laufendes Pulverfass. Der Kern pocht schneller, je näher ein Gegner ist (Regung.luau)
			for _, y in { 0.86, -0.4 } do zier(bauch, "Fassring", Vector3.new(0.14, 1.94, 1.94), WARNGELB, ort(0, y, 0.05) * STEHT, LACK, ZYL) end
			zier(bauch, "Kernring", Vector3.new(0.16, 0.98, 0.98), DUNKEL, ort(0, 0.24, -0.82) * VORN, METALL, ZYL)
			zier(bauch, "Glut", Vector3.new(0.18, 0.72, 0.72), Color3.fromRGB(255, 110, 20), ort(0, 0.24, -0.84) * VORN, NEON, ZYL)
			zier(bauch, "PlatteL", Vector3.new(0.6, 0.7, 0.08), ROST, ort(-0.72, 0.28, -0.6) * dreh(0.1, 0.9, 0.35), BLECH)
			rohr(schaedel, "Zuendschnur", Vector3.new(0.05, 1.95, 0.1), Vector3.new(0.24, 2.42, 0.2), 0.1, Color3.fromRGB(196, 178, 140), Enum.Material.Fabric)
			zier(schaedel, "Zuendfunke", Vector3.new(0.26, 0.26, 0.26), Color3.fromRGB(255, 190, 60), ort(0.26, 2.48, 0.21), NEON, BALL)
			if fein then
				for i = -1, 1 do zier(bauch, "Stange", Vector3.new(0.95, 0.28, 0.28), Color3.fromRGB(178, 40, 30), ort(0.3 * i, 0.3, 1.0 - 0.06 * i * i) * STEHT, LACK, ZYL) end
				zier(bauch, "Riss", Vector3.new(0.06, 0.62, 0.06), Color3.fromRGB(255, 110, 20), ort(0.62, 0.0, -0.64) * dreh(0, -0.8, 0.5), NEON)
			end
			kabel(bauch, 0.5, -0.5, -0.55, 0.5)
		else
			-- Boss, der Schrottkönig: Krone aus Schrott, glühender Kern hinter Gittern, zwei Schlote, Dornen auf den Schultern
			zier(bauch, "Kernring", Vector3.new(0.2, 1.3, 1.3), DUNKEL, ort(0, 0.36, -0.88) * VORN, METALL, ZYL)
			zier(bauch, "Glut", Vector3.new(0.24, 1.0, 1.0), auge, ort(0, 0.36, -0.9) * VORN, NEON, ZYL)
			for _, x in { -1, 1 } do
				zier(bauch, "Gitter", Vector3.new(0.12, 1.3, 0.12), STAHL, ort(0.22 * x, 0.36, -1.04) * dreh(0, 0, 0.12 * x), METALL)
				zier(bauch, if x < 0 then "PlatteL" else "PlatteR", Vector3.new(0.6, 1.3, 0.22), Color3.fromRGB(112, 30, 34), ort(0.82 * x, 0.34, -0.72) * dreh(0.05, -0.62 * x, 0.12 * x), BLECH)
				rohr(bauch, "Schlot", Vector3.new(0.5 * x, 0.9, 0.9), Vector3.new(0.72 * x, 2.1, 1.05), 0.38, ROST_DUNKEL)
				rohr(bauch, "Schlotglut", Vector3.new(0.72 * x, 2.09, 1.05), Vector3.new(0.73 * x, 2.15, 1.06), 0.28, auge, NEON)
				local an = m:FindFirstChild(if x < 0 then "SchulterL" else "SchulterR") :: BasePart
				for i = -1, 1, 2 do rohr(an, "Dorn", Vector3.new(1.45 * x, 1.2, 0.3 * i), Vector3.new((1.72 + 0.06 * i) * x, 1.75, 0.42 * i), 0.18, KNOCHEN:Lerp(ROST, 0.4), METALL) end
				-- Ketten statt Umhang
				rohr(bauch, "Kette", Vector3.new(0.45 * x, 0.6, 0.98), Vector3.new(0.6 * x, -0.95, 1.05), 0.16, DUNKEL, METALL)
			end
			zier(bauch, "Kessel", Vector3.new(1.5, 1.1, 1.1), ROST_DUNKEL, ort(0, 0.5, 0.82), ROSTIG, ZYL)
			local GOLD = Color3.fromRGB(214, 150, 46)
			zier(schaedel, "Kronreif", Vector3.new(0.2, 1.22, 1.22), GOLD, ort(0, kopfY + 0.46, kopfZ) * STEHT, METALL, ZYL)
			for i = 0, 5 do
				local w = i * math.pi / 3
				local si, co = math.sin(w), math.cos(w)
				zier(schaedel, "Kronzacke", Vector3.new(0.2, if i == 0 then 0.62 else 0.46, 0.1), if i == 3 then ROST else GOLD, CFrame.new(si * 0.56 * s, (kopfY + 0.72) * s, (kopfZ - co * 0.56) * s) * dreh(0, -w, 0) * dreh(-0.16, 0, if i == 2 then 0.4 else 0), METALL)
			end
			zier(schaedel, "Kronstein", Vector3.new(0.1, 0.24, 0.24), auge, ort(0, kopfY + 0.5, kopfZ - 0.62) * VORN, NEON, ZYL)
			kabel(bauch, -0.5, -0.5, -0.72, 0.6)
		end
	else
		-- ---------- Kampfroboter (R-1.7: schlank, lange Beine, Panzerplatten über sichtbarer Mechanik) ----------
		-- Große Flächen in der Lackfarbe (Skin oder Team), Mechanik in Stahl, Lichter in der Akzentfarbe. Was dieser Skin sonst noch
		-- mitbringt (Muster, Flügel, Umlaufbahnen, Funken), baut SkinBild.luau beim Spieler an.
		local grund = SkinBild.grund(o.skin)
		local dunkel = o.arm or DUNKEL
		local platte = o.farbe:Lerp(Color3.new(0, 0, 0), 0.5)
		local fein = not o.schlicht
		local ohneHut = (o.hut or 0) == 0
		if o.skin and not o.team and grund.ak then ak = grund.ak end
		-- Im Team zählt zuerst die Teamfarbe: Stoffe mit eigener kräftiger Zeichnung (Gras, Lava, Holz …) würden sie verschlucken, starker Spiegelglanz auch
		local stoff, glanz = grund.mat, grund.glanz
		if o.team then
			if stoff ~= Enum.Material.Metal and stoff ~= Enum.Material.Foil then stoff = Enum.Material.SmoothPlastic end
			glanz = math.min(glanz, 0.16)
		end
		local function lack(p: Part): Part
			p.Material = stoff
			p.Reflectance = glanz
			p.Transparency = grund.durch
			return p
		end
		-- Brustkorb
		local bauch = lack(ei(setzen("Bauch", Vector3.new(1.52, 1.35, 1.16), o.farbe:Lerp(Color3.new(0, 0, 0), 0.25), ort(0, 0.42, 0), LACK)))
		bauch.CanQuery = false
		bauch.CanTouch = false
		gelenk("G_Rumpf", wurzel, bauch, ort(0, -0.55, 0))
		zier(bauch, "Hals", Vector3.new(0.34, 0.6, 0.6), STAHL, ort(0, 1.06, 0) * STEHT, METALL, ZYL)
		lack(zier(bauch, "Kragen", Vector3.new(0.16, 0.98, 0.98), o.farbe, ort(0, 0.98, 0) * STEHT, LACK, ZYL))
		zier(bauch, "Brustplatte", Vector3.new(0.46, 0.78, 0.2), platte, ort(0, 0.36, -0.55), METALL)
		zier(bauch, "Lampenring", Vector3.new(0.12, 0.56, 0.56), STAHL, ort(0, 0.44, -0.64) * VORN, METALL, ZYL)
		zier(bauch, "Brustlicht", Vector3.new(0.14, 0.4, 0.4), ak, ort(0, 0.44, -0.67) * VORN, NEON, ZYL)
		-- Taille: Stahlrohr mit Faltenbalg
		zier(bauch, "Taille", Vector3.new(0.72, 0.72, 0.72), STAHL, ort(0, -0.3, 0) * STEHT, METALL, ZYL)
		for i = 0, 1 do zier(bauch, "Balg", Vector3.new(0.1, 0.86, 0.86), DUNKEL, ort(0, -0.14 - 0.2 * i, 0) * STEHT, METALL, ZYL) end
		for _, x in { -1, 1 } do
			local seite = if x < 0 then "L" else "R"
			lack(zier(bauch, "Brust" .. seite, Vector3.new(0.57, 0.5, 0.2), o.farbe, ort(0.39 * x, 0.62, -0.49) * CFrame.Angles(0.16, -0.36 * x, 0.1 * x), LACK))
			zier(bauch, "Ader", Vector3.new(0.05, 0.36, 0.05), ak, ort(0.33 * x, 0.14, -0.56) * CFrame.Angles(-0.2, 0, 0.32 * x), NEON)
			-- Auspuff: zwei Rohre am Rückengerät, oben glühend; darunter die Düsen
			zier(bauch, "Auspuff", Vector3.new(0.8, 0.22, 0.22), STAHL, ort(0.4 * x, 0.86, 0.84) * CFrame.Angles(0, 0, -0.16 * x) * STEHT, METALL, ZYL)
			zier(bauch, "Auspuffglut", Vector3.new(0.06, 0.15, 0.15), Color3.fromRGB(255, 140, 50), ort(0.465 * x, 1.26, 0.84) * CFrame.Angles(0, 0, -0.16 * x) * STEHT, NEON, ZYL)
			if fein then
				for i = 0, 1 do zier(bauch, "Rippe", Vector3.new(0.12, 0.07, 0.56), DUNKEL, ort((0.69 - 0.09 * i) * x, 0.24 - 0.15 * i, -0.08), METALL) end
				zier(bauch, "Duese", Vector3.new(0.26, 0.3, 0.3), DUNKEL, ort(0.27 * x, -0.02, 0.76) * STEHT, METALL, ZYL)
				zier(bauch, "Duesenglut", Vector3.new(0.06, 0.2, 0.2), ak, ort(0.27 * x, -0.16, 0.76) * STEHT, NEON, ZYL)
			end
		end
		zier(bauch, "Tornister", Vector3.new(0.96, 0.84, 0.4), dunkel, ort(0, 0.48, 0.7), METALL)
		lack(zier(bauch, "Tornisterdeckel", Vector3.new(0.66, 0.54, 0.1), o.farbe, ort(0, 0.5, 0.92), LACK))
		zier(bauch, "Rueckenlicht", Vector3.new(0.09, 0.44, 0.06), ak, ort(0, 0.5, 0.97), NEON)
		-- Gürtel und Hüfte: eigenes Gelenk, damit die Hüfte beim Gehen mitschwingt (R-1.8)
		local becken = setzen("Becken", Vector3.new(0.86, 0.5, 0.5), dunkel, ort(0, B.BEIN.huefte, 0), METALL, ZYL)
		stumm(becken)
		gelenk("G_Becken", wurzel, becken, ort(0, B.BEIN.huefte, 0))
		zier(becken, "Guertelring", Vector3.new(0.2, 1.02, 1.02), dunkel, ort(0, -0.56, 0) * STEHT, METALL, ZYL)
		zier(becken, "Guertelstreifen", Vector3.new(0.05, 1.06, 1.06), ak, ort(0, -0.56, 0) * STEHT, NEON, ZYL)
		zier(becken, "Schnalle", Vector3.new(0.3, 0.24, 0.12), STAHL, ort(0, -0.56, -0.53), METALL)
		-- Kopf: schmaler Helm mit Stirn, Wangen und Kinn in der Lackfarbe, dunkles Gesicht, zwei Augen
		local kuppel = ei(setzen("Kuppel", Vector3.new(1.4, 1.4, 1.4), dunkel, ort(0, KOPF_MITTE, 0), METALL, BALL), 0.86, 0.96, 0.92)
		kuppel.CanQuery = false
		kuppel.CanTouch = false
		gelenk("G_Kopf", bauch, kuppel, ort(0, 1.08, 0))
		lack(zier(kuppel, "Helmkamm", Vector3.new(0.3, 1.42, 1.42), o.farbe, ort(0, KOPF_MITTE, 0.03), LACK, ZYL))
		zier(kuppel, "Gesicht", Vector3.new(1.0, 0.58, 0.58), Color3.fromRGB(12, 14, 20), ort(0, 1.42, -0.41), LACK, ZYL).Reflectance = 0.12
		lack(zier(kuppel, "Stirn", Vector3.new(0.86, 0.16, 0.34), o.farbe, ort(0, 1.78, -0.47) * CFrame.Angles(-0.42, 0, 0), LACK))
		lack(zier(kuppel, "Kinn", Vector3.new(0.5, 0.2, 0.3), o.farbe, ort(0, 1.05, -0.5) * CFrame.Angles(0.25, 0, 0), LACK))
		for _, x in { -1, 1 } do
			zier(kuppel, if x < 0 then "AugeL" else "AugeR", Vector3.new(0.1, 0.29, 0.29), ak, ort(0.24 * x, 1.44, -0.68) * VORN, NEON, ZYL)
			lack(zier(kuppel, "Wange", Vector3.new(0.13, 0.46, 0.56), o.farbe, ort(0.55 * x, 1.24, -0.24) * CFrame.Angles(0, 0.22 * x, 0), LACK))
			zier(kuppel, "Ohr", Vector3.new(0.16, 0.44, 0.44), STAHL, ort(0.64 * x, 1.46, 0.06), METALL, ZYL)
			if fein and ohneHut then
				zier(kuppel, "Ohrlicht", Vector3.new(0.05, 0.24, 0.24), ak, ort(0.73 * x, 1.46, 0.06), NEON, ZYL)
				lack(zier(kuppel, "Ohrfinne", Vector3.new(0.07, 0.62, 0.2), o.farbe, ort(0.72 * x, 1.82, 0.2) * CFrame.Angles(0.42, 0, -0.14 * x), LACK))
			end
		end
		local ant = setzen("Antenne", Vector3.new(0.7, 0.08, 0.08), STAHL, ort(0.35, 2.3, 0) * STEHT, METALL, ZYL)
		gelenk("G_Antenne", kuppel, ant, ort(0.35, 1.95, 0)) -- wippt nach
		local kugel = setzen("Antennenkugel", Vector3.new(0.24, 0.24, 0.24), ak, ort(0.35, 2.7, 0), NEON, BALL)
		haengen(ant, kugel)
		-- Schultern und Arme. „SchulterL/R“ und „HandL/R“ bleiben als unsichtbare Trefferflächen, wo sie immer waren; zu sehen ist der schlanke Arm.
		for _, x in { -1, 1 } do
			local seite = if x < 0 then "L" else "R"
			local schulter = setzen("Schulter" .. seite, Vector3.new(0.95, 0.95, 0.95), o.arm or STAHL, ort(1.35 * x, 0.55, 0), METALL, BALL)
			schulter.Transparency = 1
			schulter.CastShadow = false
			gelenk("G_Arm" .. seite, bauch, schulter, ort(0.94 * x, 0.62, 0))
			zier(schulter, "Kugelgelenk", Vector3.new(0.5, 0.5, 0.5), STAHL, ort(0.86 * x, 0.6, 0), METALL, BALL)
			lack(ei(zier(schulter, "Panzer" .. seite, Vector3.new(0.56, 0.68, 0.84), o.farbe, ort(1.05 * x, 0.76, 0) * CFrame.Angles(0, 0, -0.3 * x), LACK)))
			zier(schulter, "Schulterlicht", Vector3.new(0.05, 0.07, 0.46), ak, ort(1.32 * x, 0.69, 0) * CFrame.Angles(0, 0, -0.3 * x), NEON)
			local ellbogen, handP = Vector3.new(1.1 * x, -0.18, 0.16), Vector3.new(1.04 * x, -0.1, -0.6)
			local c1, l1 = rohrLage(Vector3.new(1.0 * x, 0.5, 0.02), ellbogen)
			zier(schulter, "Oberarm", Vector3.new(l1, 0.28, 0.28), STAHL, c1, METALL, ZYL)
			zier(schulter, "Ellbogen", Vector3.new(0.34, 0.34, 0.34), dunkel, CFrame.new(ellbogen * s), METALL, BALL)
			local c2, l2 = rohrLage(ellbogen, handP)
			-- Der linke Arm hat einen Ellbogen (er schwingt frei), der rechte trägt starr die Waffe
			local unterarm = setzen("Unterarm" .. seite, Vector3.new(l2, 0.34, 0.34), dunkel, c2, METALL, ZYL)
			stumm(unterarm)
			if x < 0 then gelenk("G_EllbogenL", schulter, unterarm, CFrame.new(ellbogen * s)) else haengen(schulter, unterarm) end
			lack(zier(unterarm, "Armschiene" .. seite, Vector3.new(0.3, 0.14, 0.5), o.farbe, ort(1.08 * x, 0.05, -0.16) * CFrame.Angles(0.1, 0, 0), LACK))
			local ring = handP + (ellbogen - handP).Unit * 0.24
			zier(unterarm, "Handgelenk", Vector3.new(0.09, 0.4, 0.4), ak, CFrame.new(ring * s) * c2.Rotation, NEON, ZYL)
			local hand = setzen("Hand" .. seite, Vector3.new(0.7, 0.7, 0.7), o.arm or STAHL, ort(1.45 * x, -0.1, -0.6), METALL, BALL)
			hand.Transparency = 1
			hand.CastShadow = false
			haengen(unterarm, hand)
			zier(unterarm, "Faust" .. seite, Vector3.new(0.42, 0.42, 0.42), o.arm or STAHL, CFrame.new(handP * s), METALL, BALL)
			-- Finger umschließen rechts den Griff der Waffe
			zier(unterarm, "Finger", Vector3.new(0.32, 0.26, 0.3), DUNKEL, ort(1.04 * x, -0.27, -0.76), METALL)
		end
		-- Beine: Oberschenkel, Knie, Schienbein, Stiefel – drei Gelenke je Bein
		lack(zier(becken, "Schurz", Vector3.new(0.34, 0.42, 0.1), o.farbe, ort(0, -0.84, -0.32) * CFrame.Angles(0.14, 0, 0), LACK))
		for _, x in { -1, 1 } do
			local seite = if x < 0 then "L" else "R"
			local bx = B.BEIN.x * x
			local ob = setzen("Oberschenkel" .. seite, Vector3.new(B.BEIN.l + 0.08, 0.38, 0.38), STAHL, ort(bx, B.BEIN.huefte - B.BEIN.l / 2, 0) * STEHT, METALL, ZYL)
			stumm(ob)
			gelenk("G_Bein" .. seite, becken, ob, ort(bx, B.BEIN.huefte, 0))
			lack(zier(ob, "Schenkel" .. seite, Vector3.new(0.4, 0.42, 0.24), o.farbe, ort(bx + 0.03 * x, B.BEIN.huefte - 0.24, -0.12), LACK))
			local knieY = B.BEIN.huefte - B.BEIN.l
			local un = setzen("Schienbein" .. seite, Vector3.new(B.BEIN.l, 0.36, 0.36), dunkel, ort(bx, knieY - B.BEIN.l / 2, 0) * STEHT, METALL, ZYL)
			stumm(un)
			gelenk("G_Knie" .. seite, ob, un, ort(bx, knieY, 0))
			zier(un, "Knieplatte", Vector3.new(0.38, 0.38, 0.38), STAHL, ort(bx, knieY, -0.05), METALL, BALL)
			lack(zier(un, "Schiene" .. seite, Vector3.new(0.36, 0.44, 0.16), o.farbe, ort(bx, knieY - 0.27, -0.17), LACK))
			if fein then
				zier(un, "Beinlicht", Vector3.new(0.05, 0.28, 0.07), ak, ort(bx + 0.19 * x, knieY - 0.27, 0), NEON)
				zier(un, "Kolben", Vector3.new(0.44, 0.1, 0.1), STAHL, ort(bx, knieY - 0.27, 0.22) * STEHT, METALL, ZYL)
			end
			local knoechel = knieY - B.BEIN.l
			local st = setzen("Stiefel" .. seite, Vector3.new(0.46, 0.34, 0.88), dunkel, ort(bx, knoechel - 0.1, -0.12), METALL)
			stumm(st)
			gelenk("G_Fuss" .. seite, un, st, ort(bx, knoechel, 0))
			lack(zier(st, "Stiefelkappe", Vector3.new(0.5, 0.26, 0.38), o.farbe, ort(bx, knoechel - 0.13, -0.4), LACK))
			zier(st, "Sohle", Vector3.new(0.5, 0.08, 0.96), ak, ort(bx, knoechel - 0.305, -0.13), NEON)
		end
		if o.skin and o.skin > 0 then
			m:SetAttribute("Skin", o.skin)
			if o.team then m:SetAttribute("SkinTeam", true) end
		end
		-- Kein eigenes Licht an der Figur: jedes bewegte Licht lässt die Beleuchtung ringsum neu rechnen; Leuchtteile und Bloom reichen
		-- Roboterteile aus Blender ersetzen den gleichnamigen Klotz (der Klotz bleibt unsichtbar als Trefferzone)
		local R_ROLLE: { [string]: Color3 } = { dk = DUNKEL, ac = ak, ar = o.arm or STAHL, st = STAHL, sk = o.farbe }
		for name, md in MD.ROBOTER do
			local klotz = m:FindFirstChild(name) :: BasePart?
			-- Schultern, Hände und Gürtel haben seit R-1.7 eine eigene schlanke Gestalt (der alte Klotz ist nur noch Trefferzone): dort passt kein altes Modell mehr
			local vor = klotz and klotz.Transparency < 1 and vorlage("Roboter", name)
			if klotz and vor then
				local e = einpassen(vor, CFrame.new(klotz.Position), md.g, Vector3.zero, s, klotz, function(t)
					local n = string.lower(t.Name)
					if R_ROLLE[n] then
						t.Color = R_ROLLE[n]
						t.Material = if n == "ac" then NEON else METALL
					end
				end)
				if e then
					e.Name = name .. "Blender"
					e.Parent = m
					klotz.Transparency = 1
				end
			end
		end
	end
	m:SetAttribute("Gelenke", gelenke)
	if o.hut and o.hut > 0 and not zombie then B.hut(m, o.hut, ak, s) end
	if o.waffe then waffeAnbringen(m, wurzel, B.waffe(o.waffe, ak, true)) end

	local h = Instance.new("Humanoid")
	h.RigType = Enum.HumanoidRigType.R15
	h.HipHeight = 1.0 * s
	h.RequiresNeck = false
	h.BreakJointsOnDeath = false
	h.DisplayName = o.name
	h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	h.NameDisplayDistance = if o.zombie then 0 else 70
	h.NameOcclusion = Enum.NameOcclusion.OccludeAll
	-- Zustände, die ein Roboter nie braucht, kosten sonst laufend Prüfungen (Klettern und Schwimmen tasten die Umgebung ab)
	for _, z in { Enum.HumanoidStateType.Climbing, Enum.HumanoidStateType.Swimming, Enum.HumanoidStateType.Seated, Enum.HumanoidStateType.Ragdoll, Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.PlatformStanding } do
		h:SetStateEnabled(z, false)
	end
	h.MaxHealth = 100
	h.Health = 100
	h.WalkSpeed = 16.9
	h.UseJumpPower = false
	h.JumpHeight = 3.85 -- wie im Browser-Spiel: Absprung 430 bei Schwerkraft 1500 = 61,6 Einheiten = 3,85 Studs
	h.Parent = m
	return m
end

-- Waffe einer Figur austauschen (Gun Game, neues Leben)
function B.waffeTauschen(figur: Model, wi: number, akzent: Color3?)
	local alt = figur:FindFirstChild("Waffe")
	if alt then alt:Destroy() end
	local wurzel = figur:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not wurzel then return end
	waffeAnbringen(figur, wurzel, B.waffe(wi, akzent, true))
end

return B
