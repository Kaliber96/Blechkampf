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

	-- ---------- Trefferzonen (Größe und Lage nie ändern) ----------
	zone("Rumpf", Vector3.new(2.6, 2.6, 2.6), o.farbe, CFrame.new(), METALL, BALL)
	zone("Head", Vector3.new(1.5, 1.0, 1.4), o.arm or DUNKEL, ort(0, 1.5, 0))
	zone("Visier", Vector3.new(if zombie then 1.15 else 0.9, 0.32, 0.2), DUNKEL, ort(0, if zombie then 1.55 else 1.45, if zombie then -0.66 else -0.62))
	local guertel = zone("Guertel", Vector3.new(0.3, 2.7, 2.7), if zombie then ROST_DUNKEL else o.arm or DUNKEL, ort(0, -0.35, 0) * STEHT, if zombie then ROSTIG else METALL, ZYL)
	if zombie then guertel.Transparency = 0 end -- der Kampfroboter ist schmaler gebaut: bei ihm bleibt die Zone unsichtbar
	local sockel = zone("Sockel", Vector3.new(0.5, 2.0, 2.0), DUNKEL, ort(0, -1.7, 0) * STEHT, METALL, ZYL)
	local schweber = zone("Schweber", Vector3.new(0.14, 1.6, 1.6), if zombie then Color3.fromRGB(120, 255, 106) else ak, ort(0, -2.0, 0) * STEHT, NEON, ZYL)

	-- Bauart: auf Beinen – oder auf dem Schwebesockel, wenn dafür ein Modell aus Blender im Ordner „Modelle“ liegt
	local schwebt = not zombie and (vorlage("Roboter", "Sockel") ~= nil or vorlage("Roboter", "Schweber") ~= nil)
	m:SetAttribute("Bauart", if zombie then "zombie" elseif schwebt then "schweber" else "beine")

	if zombie then
		-- ---------- Zombie: rostiger Schrott-Roboter, je Art eine eigene Gestalt ----------
		m:SetAttribute("Art", art)
		local auge = ZOMBIE_AUGEN[art]
		local haut = o.farbe
		local wuchtig = art == 3 or art == "boss"
		local bauch: Part
		if art == 4 then
			bauch = setzen("Bauch", Vector3.new(2.1, 2.35, 2.35), Color3.fromRGB(150, 54, 34), ort(0, -0.05, 0) * STEHT, ROSTIG, ZYL)
		elseif art == 2 then
			bauch = setzen("Bauch", Vector3.new(2.6, 1.95, 1.95), haut, ort(0, 0, 0.05) * VORN, ROSTIG, ZYL)
		else
			bauch = setzen("Bauch", Vector3.new(2.6, 2.6, 2.6), haut, CFrame.new(), ROSTIG, BALL)
		end
		stumm(bauch)
		bauch.CastShadow = true
		gelenk("G_Rumpf", wurzel, bauch, ort(0, -0.7, 0))
		-- Kopf: Schädel, Unterkiefer, zwei leuchtende Augen
		local kopfY = if art == 2 then 1.42 else 1.58
		local schaedel = setzen("Schaedel", if art == 2 then Vector3.new(1.5, 0.66, 1.4) else Vector3.new(1.35, 0.85, 1.25), if wuchtig then ROST_DUNKEL else haut:Lerp(ROST, 0.35), ort(0, kopfY, 0), ROSTIG)
		stumm(schaedel)
		schaedel.CastShadow = true
		gelenk("G_Kopf", bauch, schaedel, ort(0, 1.05, 0.1))
		zier(schaedel, "Kiefer", Vector3.new(1.05, 0.24, 1.0), ROST_DUNKEL, ort(0, kopfY - 0.52, -0.2) * CFrame.Angles(0.16, 0, 0.06), ROSTIG)
		for _, x in { -1, 1 } do
			local gross = if art == 1 and x > 0 then 0.24 else 0.36 -- beim Schlurfer ist ein Auge halb kaputt
			zier(schaedel, if x < 0 then "AugeL" else "AugeR", Vector3.new(0.12, gross, gross), auge, ort(0.32 * x, kopfY + 0.02, if art == 2 then -0.68 else -0.62) * VORN, NEON, ZYL)
		end
		-- Arme: nach vorn ausgestreckt; Schulter und Hand sind wie bisher auch Trefferfläche
		for _, x in { -1, 1 } do
			local seite = if x < 0 then "L" else "R"
			local schulter = setzen("Schulter" .. seite, Vector3.new(0.5, 0.9, 1.0), if wuchtig then ROST_DUNKEL else haut:Lerp(ROST, 0.6), ort(1.35 * x, 0.55, 0), ROSTIG)
			gelenk("G_Arm" .. seite, bauch, schulter, ort(1.35 * x, 0.55, 0))
			local hand = setzen("Hand" .. seite, Vector3.new(0.7, 0.7, 0.7), ROST_DUNKEL, ort(1.45 * x, -0.1, -1.2), ROSTIG, BALL)
			haengen(schulter, hand)
			local cf, l = rohrLage(Vector3.new(1.38 * x, 0.5, -0.1), Vector3.new(1.45 * x, -0.06, -1.1))
			local dick = if wuchtig then 0.62 else 0.36
			zier(schulter, "Arm" .. seite, Vector3.new(l, dick, dick), STAHL:Lerp(ROST, 0.5), cf, ROSTIG, ZYL)
		end
		-- Beine: steif aus der Hüfte (der humpelnde Gang kommt aus Regung.luau)
		for _, x in { -1, 1 } do
			local seite = if x < 0 then "L" else "R"
			local bx = if wuchtig then 0.7 else 0.58
			local dick = if wuchtig then 0.72 elseif art == 2 then 0.3 else 0.44
			local lang = if art == 2 then 1.4 else 1.0
			local bein = setzen("Bein" .. seite, Vector3.new(lang, dick, dick), STAHL:Lerp(ROST, 0.55), ort(bx * x, -2 + lang / 2, 0) * STEHT, ROSTIG, ZYL)
			stumm(bein)
			gelenk("G_Bein" .. seite, wurzel, bein, ort(bx * x, -1.05, 0))
			zier(bein, "Fuss" .. seite, if wuchtig then Vector3.new(0.95, 0.4, 1.25) else Vector3.new(0.62, 0.3, 1.0), ROST_DUNKEL, ort(bx * x, if wuchtig then -2.1 else -2.15, -0.15) * CFrame.Angles(0, -0.18 * x, 0), ROSTIG)
			if art == 2 then
				-- Krabbler: zweites Beinpaar, schräg nach außen
				local cf, l = rohrLage(Vector3.new(0.72 * x, -0.2, 0.55), Vector3.new(1.5 * x, -2.2, 1.15))
				zier(bein, "Hinterbein" .. seite, Vector3.new(l, 0.26, 0.26), STAHL:Lerp(ROST, 0.55), cf, ROSTIG, ZYL)
			end
		end
		if art == 1 then
			for i = 1, 3 do zier(bauch, "Rippe", Vector3.new(1.5 - i * 0.18, 0.12, 0.2), STAHL:Lerp(ROST, 0.3), ort(0, 0.62 - i * 0.28, -1.16 - i * 0.03), ROSTIG) end
			zier(bauch, "Flicken", Vector3.new(0.8, 0.7, 0.12), ROST, ort(0.55, 0.35, 1.12) * CFrame.Angles(0.15, 0.45, 0.3), Enum.Material.DiamondPlate)
			zier(bauch, "Ruecken", Vector3.new(1.1, 0.8, 0.5), ROST_DUNKEL, ort(-0.2, 0.15, 1.2) * CFrame.Angles(0, 0, 0.14), ROSTIG)
			zier(schaedel, "Antennenstumpf", Vector3.new(0.5, 0.1, 0.1), STAHL, ort(0.42, 2.15, 0.1) * CFrame.Angles(0, 0, 1.1), METALL, ZYL)
		elseif art == 2 then
			for i = 0, 3 do
				zier(bauch, "Stachel", Vector3.new(0.16, 0.75 - i * 0.08, 0.3), ROST, ort(0, 0.95 - i * 0.04, -0.65 + i * 0.5) * CFrame.Angles(0.45, 0, 0), ROSTIG)
			end
		elseif art == 3 then
			zier(bauch, "Brustpanzer", Vector3.new(1.9, 1.3, 0.35), ROST, ort(0, 0.1, -1.2), Enum.Material.DiamondPlate)
			zier(bauch, "Panzernaht", Vector3.new(0.18, 1.35, 0.42), ROST_DUNKEL, ort(0, 0.1, -1.22), ROSTIG)
			zier(bauch, "Kessel", Vector3.new(1.7, 1.2, 1.2), ROST_DUNKEL, ort(0, 0.35, 1.05), ROSTIG, ZYL)
			zier(bauch, "Schlot", Vector3.new(1.2, 0.34, 0.34), STAHL:Lerp(ROST, 0.4), ort(0.5, 1.3, 1.1) * STEHT, ROSTIG, ZYL)
		elseif art == 4 then
			for _, y in { 0.55, -0.75 } do zier(bauch, "Fassring", Vector3.new(0.16, 2.5, 2.5), WARNGELB, ort(0, y, 0) * STEHT, LACK, ZYL) end
			zier(bauch, "Zuendkern", Vector3.new(0.2, 0.8, 0.8), Color3.fromRGB(255, 110, 20), ort(0, 0.02, -1.12) * VORN, NEON, ZYL)
			zier(bauch, "Kernring", Vector3.new(0.16, 1.05, 1.05), DUNKEL, ort(0, 0.02, -1.11) * VORN, METALL, ZYL)
			zier(schaedel, "Zuendschnur", Vector3.new(0.7, 0.12, 0.12), Color3.fromRGB(196, 178, 140), ort(0.1, 2.25, 0.1) * CFrame.Angles(0, 0, 1.25), Enum.Material.Fabric, ZYL)
			zier(schaedel, "Zuendfunke", Vector3.new(0.3, 0.3, 0.3), Color3.fromRGB(255, 190, 60), ort(0.22, 2.62, 0.1), NEON, BALL)
		end
		if wuchtig then
			for _, x in { -1, 1 } do
				local arm = m:FindFirstChild(if x < 0 then "SchulterL" else "SchulterR") :: BasePart
				zier(arm, "Schulterpanzer", Vector3.new(0.4, 1.5, 1.5), if art == "boss" then Color3.fromRGB(120, 30, 34) else ROST, ort(1.6 * x, 0.85, 0) * CFrame.Angles(0, 0, 0.7 * x), Enum.Material.DiamondPlate, ZYL)
				zier(arm, "Faust", Vector3.new(0.95, 0.85, 0.95), ROST_DUNKEL, ort(1.45 * x, -0.12, -1.35), ROSTIG)
			end
		end
		if art == "boss" then
			-- Boss: glühender Kern hinter Gitter, Hörner, zwei Schlote
			zier(bauch, "Bosskern", Vector3.new(0.3, 1.1, 1.1), auge, ort(0, 0.36, -1.2) * VORN, NEON, ZYL)
			zier(bauch, "Kerngitter", Vector3.new(1.4, 0.16, 0.2), DUNKEL, ort(0, 0.36, -1.38), METALL)
			for _, x in { -1, 1 } do
				zier(schaedel, "Horn", Vector3.new(1.0, 0.26, 0.26), STAHL, ort(0.85 * x, 2.15, -0.1) * CFrame.Angles(0, 0, 0.95 * x), METALL, ZYL)
				zier(bauch, "Schlot", Vector3.new(1.4, 0.4, 0.4), ROST_DUNKEL, ort(0.55 * x, 1.2, 1.05) * STEHT, ROSTIG, ZYL)
			end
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
		-- Ei: Kugel mit drei verschiedenen Durchmessern (ein Kugel-Teil allein ist immer rund)
		local function ei(p: Part, x: number?, y: number?, z: number?): Part
			local e = Instance.new("SpecialMesh")
			e.MeshType = Enum.MeshType.Sphere
			if x and y and z then e.Scale = Vector3.new(x, y, z) end
			e.Parent = p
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
		-- Gürtel und Hüfte (fest an der Wurzel)
		zier(wurzel, "Guertelring", Vector3.new(0.2, 1.02, 1.02), dunkel, ort(0, -0.56, 0) * STEHT, METALL, ZYL)
		zier(wurzel, "Guertelstreifen", Vector3.new(0.05, 1.06, 1.06), ak, ort(0, -0.56, 0) * STEHT, NEON, ZYL)
		zier(wurzel, "Schnalle", Vector3.new(0.3, 0.24, 0.12), STAHL, ort(0, -0.56, -0.53), METALL)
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
		haengen(kuppel, ant)
		local kugel = setzen("Antennenkugel", Vector3.new(0.24, 0.24, 0.24), ak, ort(0.35, 2.7, 0), NEON, BALL)
		haengen(kuppel, kugel)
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
			zier(schulter, "Unterarm" .. seite, Vector3.new(l2, 0.34, 0.34), dunkel, c2, METALL, ZYL)
			lack(zier(schulter, "Armschiene" .. seite, Vector3.new(0.3, 0.14, 0.5), o.farbe, ort(1.08 * x, 0.05, -0.16) * CFrame.Angles(0.1, 0, 0), LACK))
			local ring = handP + (ellbogen - handP).Unit * 0.24
			zier(schulter, "Handgelenk", Vector3.new(0.09, 0.4, 0.4), ak, CFrame.new(ring * s) * c2.Rotation, NEON, ZYL)
			local hand = setzen("Hand" .. seite, Vector3.new(0.7, 0.7, 0.7), o.arm or STAHL, ort(1.45 * x, -0.1, -0.6), METALL, BALL)
			hand.Transparency = 1
			hand.CastShadow = false
			haengen(schulter, hand)
			zier(schulter, "Faust" .. seite, Vector3.new(0.42, 0.42, 0.42), o.arm or STAHL, CFrame.new(handP * s), METALL, BALL)
			-- Finger umschließen rechts den Griff der Waffe
			zier(schulter, "Finger", Vector3.new(0.32, 0.26, 0.3), DUNKEL, ort(1.04 * x, -0.27, -0.76), METALL)
		end
		if schwebt then
			sockel.Transparency = 0
			schweber.Transparency = 0
			zier(sockel, "Sockelflansch", Vector3.new(0.1, 2.25, 2.25), STAHL, ort(0, -1.42, 0) * STEHT, METALL, ZYL)
			zier(sockel, "Sockelstreifen", Vector3.new(0.06, 2.06, 2.06), ak, ort(0, -1.75, 0) * STEHT, NEON, ZYL)
		else
			-- Beine: Oberschenkel, Knie, Schienbein, Stiefel – drei Gelenke je Bein
			zier(wurzel, "Becken", Vector3.new(0.86, 0.5, 0.5), dunkel, ort(0, -0.78, 0), METALL, ZYL)
			lack(zier(wurzel, "Schurz", Vector3.new(0.34, 0.42, 0.1), o.farbe, ort(0, -0.84, -0.32) * CFrame.Angles(0.14, 0, 0), LACK))
			for _, x in { -1, 1 } do
				local seite = if x < 0 then "L" else "R"
				local bx = B.BEIN.x * x
				local ob = setzen("Oberschenkel" .. seite, Vector3.new(B.BEIN.l + 0.08, 0.38, 0.38), STAHL, ort(bx, B.BEIN.huefte - B.BEIN.l / 2, 0) * STEHT, METALL, ZYL)
				stumm(ob)
				gelenk("G_Bein" .. seite, wurzel, ob, ort(bx, B.BEIN.huefte, 0))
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
			local vor = klotz and vorlage("Roboter", name)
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
