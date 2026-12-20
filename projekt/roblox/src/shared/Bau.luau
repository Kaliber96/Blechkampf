-- Baut Roboter und Waffen aus einfachen Roblox-Teilen (Server und Spieler benutzen dieselben Formen).
-- Blechduell-Roboter schweben auf einem Sockel – darum brauchen sie keine Lauf-Animation.
local D: any = require(script.Parent.Daten)
local MD = require(script.Parent.ModellDaten)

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

-- Maße je Waffenart: L Gehäuse, H Höhe, Lf Lauf, K Kolben, M Magazin, Z Zielfernrohr, Rohr (Raketenwerfer), holz
local FORM: { [string]: any } = {
	blaster = { L = 1.2, H = 0.42, Lf = 0.5, neon = true },
	pistol = { L = 0.85, H = 0.3, Lf = 0.3, M = 0.45 },
	deagle = { L = 1.05, H = 0.4, Lf = 0.45, M = 0.5 },
	smg = { L = 1.3, H = 0.36, Lf = 0.5, K = 0.55, M = 0.75 },
	shotgun = { L = 1.5, H = 0.36, Lf = 1.5, K = 0.9, pumpe = true, holz = true },
	ak = { L = 1.6, H = 0.38, Lf = 1.2, K = 0.95, M = 0.85, holz = true },
	m4 = { L = 1.6, H = 0.38, Lf = 1.1, K = 0.85, M = 0.7 },
	sniper = { L = 1.9, H = 0.4, Lf = 2.1, K = 1.0, M = 0.4, Z = true },
	lmg = { L = 2.0, H = 0.46, Lf = 1.5, K = 0.9, M = 0.9, kasten = true },
	rpg = { L = 0.8, H = 0.3, Lf = 0, K = 0, rohr = 3.2 },
	jagd = { L = 1.7, H = 0.34, Lf = 1.9, K = 1.0, Z = true, holz = true },
}

-- Waffe als Modell. Vorn ist −Z, der Griff (PrimaryPart) liegt im Ursprung. Anhang „Muendung“ sitzt an der Laufspitze.
-- `einfach` (Waffe in der Hand der anderen Roboter): ohne Kleinteile – aus der Entfernung sieht man sie nicht, sie kosten aber bei jeder Figur Leistung.
function B.waffe(wi: number, akzent: Color3?, einfach: boolean?): Model
	local W = D.WAFFEN[wi] or D.WAFFEN[1]
	local f = FORM[W.m] or FORM.blaster
	local ak = akzent or Color3.fromRGB(255, 194, 58)
	local m = Instance.new("Model")
	m.Name = "Waffe"
	local griff = teil(m, "Griff", Vector3.new(0.22, 0.6, 0.3), DUNKEL)
	griff.CFrame = CFrame.new()
	m.PrimaryPart = griff
	local spitze = -f.L / 2
	local md = MD.WAFFEN[W.m]
	local vor = md and vorlage("Waffen", W.m)
	local fertig: Model? = nil
	if md and vor then
		local griffM = v3(md.griff)
		fertig = einpassen(vor, CFrame.new(), md.g, v3(md.m) - griffM, 1, griff, function(t)
			local n = string.lower(t.Name)
			if n == "gl" then
				t.Color = ak
				t.Material = Enum.Material.Neon
			elseif W_ROLLE[n] then
				local holz = f.holz and (n == "stock" or n == "hand")
				t.Color = if holz then HOLZ else W_ROLLE[n]
				t.Material = if holz then Enum.Material.Wood else Enum.Material.Metal
			end
		end)
		if fertig then
			fertig.Name = "Blender"
			fertig.Parent = m
			griff.Transparency = 1
			local a = Instance.new("Attachment")
			a.Name = "Muendung"
			a.Position = v3(md.muz) - griffM
			a.Parent = griff
		end
	end
	if fertig then
		-- nichts weiter: das Blender-Modell ersetzt alle Klötze
	elseif f.rohr then
		local r = teil(m, "Rohr", Vector3.new(f.rohr, 0.62, 0.62), Color3.fromRGB(70, 84, 60), Enum.Material.Metal, Enum.PartType.Cylinder)
		schweissen(griff, r, CFrame.new(0, 0.55, -0.3) * CFrame.Angles(0, math.pi / 2, 0))
		local k = teil(m, "Kopf", Vector3.new(0.7, 0.5, 0.5), ak, Enum.Material.Metal, Enum.PartType.Cylinder)
		schweissen(griff, k, CFrame.new(0, 0.55, -0.3 - f.rohr / 2 - 0.3) * CFrame.Angles(0, math.pi / 2, 0))
		spitze = -0.3 - f.rohr / 2 - 0.65
		if not einfach then
			-- Feinarbeit (nur Optik): Heckdüse mit Glut, Bänder, Spitze, Visier, Vorgriff
			local hinten = -0.3 + f.rohr / 2
			local duese = teil(m, "Heckduese", Vector3.new(0.5, 0.82, 0.82), Color3.fromRGB(48, 53, 68), Enum.Material.Metal, Enum.PartType.Cylinder)
			schweissen(griff, duese, CFrame.new(0, 0.55, hinten + 0.22) * CFrame.Angles(0, math.pi / 2, 0))
			local glut = teil(m, "Heckglut", Vector3.new(0.05, 0.6, 0.6), ak, Enum.Material.Neon, Enum.PartType.Cylinder)
			schweissen(griff, glut, CFrame.new(0, 0.55, hinten + 0.48) * CFrame.Angles(0, math.pi / 2, 0))
			for i = 1, 3 do
				local band = teil(m, "Band", Vector3.new(0.09, 0.68, 0.68), STAHL, Enum.Material.Metal, Enum.PartType.Cylinder)
				schweissen(griff, band, CFrame.new(0, 0.55, -0.3 - f.rohr / 2 + f.rohr * i / 4.2) * CFrame.Angles(0, math.pi / 2, 0))
			end
			local nase = teil(m, "Nase", Vector3.new(0.5, 0.5, 0.5), ak, Enum.Material.Metal, Enum.PartType.Ball)
			schweissen(griff, nase, CFrame.new(0, 0.55, spitze + 0.12))
			local visier = teil(m, "Visier", Vector3.new(0.06, 0.2, 0.32), DUNKEL)
			schweissen(griff, visier, CFrame.new(0, 0.55 + 0.31 + 0.08, -0.3 - f.rohr * 0.1))
			local vorgriff = teil(m, "Vorgriff", Vector3.new(0.16, 0.36, 0.16), DUNKEL)
			schweissen(griff, vorgriff, CFrame.new(0, 0.08, -0.3 - f.rohr * 0.3))
		end
	else
		local g = teil(m, "Gehaeuse", Vector3.new(0.3, f.H, f.L), if f.neon then STAHL else DUNKEL)
		schweissen(griff, g, CFrame.new(0, 0.3 + f.H / 2, -f.L / 2 + 0.25))
		spitze = -f.L + 0.25
		if f.Lf > 0 then
			local l = teil(m, "Lauf", Vector3.new(f.Lf, 0.16, 0.16), STAHL, Enum.Material.Metal, Enum.PartType.Cylinder)
			schweissen(griff, l, CFrame.new(0, 0.3 + f.H * 0.62, spitze - f.Lf / 2) * CFrame.Angles(0, math.pi / 2, 0))
			spitze -= f.Lf
		end
		if f.neon then
			local n = teil(m, "Leuchte", Vector3.new(0.34, 0.12, f.L * 0.6), ak, Enum.Material.Neon)
			schweissen(griff, n, CFrame.new(0, 0.3 + f.H / 2, -f.L / 2 + 0.25))
		end
		if f.K and f.K > 0 then
			local k = teil(m, "Kolben", Vector3.new(0.26, f.H * 0.9, f.K), if f.holz then HOLZ else DUNKEL, if f.holz then Enum.Material.Wood else Enum.Material.Metal)
			schweissen(griff, k, CFrame.new(0, 0.3 + f.H * 0.4, 0.25 + f.K / 2))
		end
		if f.M then
			local mg = teil(m, "Magazin", if f.kasten then Vector3.new(0.5, f.M * 0.7, 0.6) else Vector3.new(0.2, f.M, 0.3), STAHL)
			schweissen(griff, mg, CFrame.new(0, 0.3 - f.M * 0.35, -f.L * 0.45) * CFrame.Angles(if f.kasten then 0 else -0.15, 0, 0))
		end
		if f.pumpe then
			local p = teil(m, "Pumpe", Vector3.new(0.3, 0.26, 0.6), HOLZ, Enum.Material.Wood)
			schweissen(griff, p, CFrame.new(0, 0.3 + f.H * 0.35, -f.L - 0.3))
		end
		if f.Z then
			local z = teil(m, "Zielfernrohr", Vector3.new(0.9, 0.22, 0.22), DUNKEL, Enum.Material.Metal, Enum.PartType.Cylinder)
			schweissen(griff, z, CFrame.new(0, 0.3 + f.H + 0.2, -f.L * 0.4) * CFrame.Angles(0, math.pi / 2, 0))
			local linse = teil(m, "Linse", Vector3.new(0.04, 0.18, 0.18), ak, Enum.Material.Neon, Enum.PartType.Cylinder)
			schweissen(griff, linse, CFrame.new(0, 0.3 + f.H + 0.2, -f.L * 0.4 - 0.46) * CFrame.Angles(0, math.pi / 2, 0))
			for _, z2 in { -0.25, 0.25 } do
				local ring = teil(m, "Halter", Vector3.new(0.1, 0.2, 0.08), STAHL)
				schweissen(griff, ring, CFrame.new(0, 0.3 + f.H + 0.05, -f.L * 0.4 + z2))
			end
		else
			-- Korn (hinten sitzt das Rotpunktvisier statt der Kimme, außer beim Raketenwerfer)
			local korn = teil(m, "Korn", Vector3.new(0.05, 0.1, 0.06), STAHL)
			schweissen(griff, korn, CFrame.new(0, 0.3 + f.H + 0.08, -f.L + 0.34))
		end
		if einfach then
			if not f.neon then
				local zier = teil(m, "Zierstreifen", Vector3.new(0.32, 0.05, f.L * 0.35), ak, Enum.Material.Neon)
				schweissen(griff, zier, CFrame.new(0, 0.3 + f.H * 0.25, -f.L * 0.55 + 0.25))
			end
		else
			-- Feinarbeit (nur Optik, ändert weder Mündung noch Maße): gerundetes Dach, Schiene, Auswurföffnung, Laufmantel, Griffrillen, Abzug
			local oben = 0.3 + f.H
			local zm = -f.L / 2 + 0.25
			local RILLE = Color3.fromRGB(70, 76, 92)
			local SCHWARZ = Color3.fromRGB(16, 17, 22)
			local dach = teil(m, "Dach", Vector3.new(f.L * 0.96, 0.26, 0.26), if f.neon then STAHL else Color3.fromRGB(48, 53, 68), Enum.Material.Metal, Enum.PartType.Cylinder)
			schweissen(griff, dach, CFrame.new(0, oben - 0.085, zm) * CFrame.Angles(0, math.pi / 2, 0))
			if f.K and f.K > 0 and not f.Z then
				local laenge = f.L * 0.7
				local schiene = teil(m, "Schiene", Vector3.new(0.12, 0.03, laenge), RILLE)
				schweissen(griff, schiene, CFrame.new(0, oben + 0.06, zm - f.L * 0.08))
				for i = 0, math.floor(laenge / 0.15) - 1 do
					local z = zm - f.L * 0.08 - laenge / 2 + 0.08 + i * 0.15
					local zahn = teil(m, "Zahn", Vector3.new(0.12, 0.035, 0.07), SCHWARZ)
					schweissen(griff, zahn, CFrame.new(0, oben + 0.085, z))
				end
			end
			if not f.neon and not f.rohr then
				for _, seite in { -1, 1 } do
					local fenster = teil(m, "Auswurf", Vector3.new(0.02, f.H * 0.34, f.L * 0.2), SCHWARZ)
					schweissen(griff, fenster, CFrame.new(seite * 0.151, 0.3 + f.H * 0.6, zm - f.L * 0.12))
				end
				local hebel = teil(m, "Spannhebel", Vector3.new(0.07, 0.07, 0.14), RILLE)
				schweissen(griff, hebel, CFrame.new(0.12, 0.3 + f.H * 0.7, 0.3))
			end
			if f.Lf >= 0.9 then
				local mantel = teil(m, "Laufmantel", Vector3.new(f.Lf * 0.5, 0.27, 0.27), Color3.fromRGB(48, 53, 68), Enum.Material.Metal, Enum.PartType.Cylinder)
				schweissen(griff, mantel, CFrame.new(0, 0.3 + f.H * 0.62, -f.L + 0.25 - f.Lf * 0.25) * CFrame.Angles(0, math.pi / 2, 0))
				for i = 1, 3 do
					local ring = teil(m, "Mantelring", Vector3.new(0.05, 0.31, 0.31), RILLE, Enum.Material.Metal, Enum.PartType.Cylinder)
					schweissen(griff, ring, CFrame.new(0, 0.3 + f.H * 0.62, -f.L + 0.25 - f.Lf * 0.5 * i / 3.4) * CFrame.Angles(0, math.pi / 2, 0))
				end
			elseif f.Lf > 0 and not f.neon then
				for i = 0, 3 do
					local rille = teil(m, "Schlittenrille", Vector3.new(0.31, f.H * 0.7, 0.025), SCHWARZ)
					schweissen(griff, rille, CFrame.new(0, 0.3 + f.H * 0.5, 0.25 - 0.07 - i * 0.06))
				end
			end
			for i = 0, 3 do
				local rille = teil(m, "Griffrille", Vector3.new(0.2, 0.03, 0.02), RILLE)
				schweissen(griff, rille, CFrame.new(0, -0.2 + i * 0.1, -0.157))
			end
			local abzug = teil(m, "Abzug", Vector3.new(0.05, 0.2, 0.05), STAHL)
			schweissen(griff, abzug, CFrame.new(0, 0.16, -0.27) * CFrame.Angles(0.25, 0, 0))
			if f.M and not f.kasten then
				local fuss = teil(m, "Magazinfuss", Vector3.new(0.23, 0.05, 0.34), SCHWARZ)
				schweissen(griff, fuss, CFrame.new(0, 0.3 - f.M * 0.35 - f.M * 0.5 * 0.989, -f.L * 0.45 + f.M * 0.5 * 0.149) * CFrame.Angles(-0.15, 0, 0))
			end
			if f.K and f.K > 0 then
				local kappe = teil(m, "Kolbenkappe", Vector3.new(0.28, f.H * 1.0, 0.07), SCHWARZ)
				schweissen(griff, kappe, CFrame.new(0, 0.3 + f.H * 0.4, 0.25 + f.K + 0.035))
			end
			-- Abzugsbügel und Zierstreifen in der Akzentfarbe
			local buegel = teil(m, "Buegel", Vector3.new(0.08, 0.06, 0.34), STAHL)
			schweissen(griff, buegel, CFrame.new(0, 0.02, -0.3))
			if not f.neon then
				local zier = teil(m, "Zierstreifen", Vector3.new(0.32, 0.05, f.L * 0.35), ak, Enum.Material.Neon)
				schweissen(griff, zier, CFrame.new(0, 0.3 + f.H * 0.25, -f.L * 0.55 + 0.25))
			end
			if f.Lf > 0.6 then
				local mb = teil(m, "Muendungsbremse", Vector3.new(0.22, 0.22, 0.22), DUNKEL, Enum.Material.Metal, Enum.PartType.Cylinder)
				schweissen(griff, mb, CFrame.new(0, 0.3 + f.H * 0.62, spitze + 0.11) * CFrame.Angles(0, math.pi / 2, 0))
			end
			-- noch mehr Kleinteile (nur Optik): Mündungszinken, Statuslicht, Wangenauflage, Trageöse, Fernrohr-Türmchen
			local mh = 0.3 + f.H * 0.62
			if f.Lf > 0.6 then
				for _, w in { { 0.12, 0 }, { -0.12, 0 }, { 0, 0.12 }, { 0, -0.12 } } do
					local zinke = teil(m, "Zinke", Vector3.new(0.05, 0.05, 0.12), DUNKEL)
					schweissen(griff, zinke, CFrame.new(w[1], mh + w[2], spitze - 0.02))
				end
			end
			if not f.neon then
				local led = teil(m, "Statuslicht", Vector3.new(0.34, 0.04, 0.04), ak, Enum.Material.Neon)
				schweissen(griff, led, CFrame.new(0, 0.3 + f.H * 0.88, zm + f.L * 0.38))
				local knopf = teil(m, "Sicherung", Vector3.new(0.34, 0.05, 0.05), RILLE)
				schweissen(griff, knopf, CFrame.new(0, 0.3 + f.H * 0.18, zm + f.L * 0.25))
			end
			if f.K and f.K > 0.5 then
				local wange = teil(m, "Wange", Vector3.new(0.24, 0.07, f.K * 0.55), if f.holz then HOLZ else RILLE, if f.holz then Enum.Material.Wood else Enum.Material.Metal)
				schweissen(griff, wange, CFrame.new(0, 0.3 + f.H * 0.4 + f.H * 0.45 + 0.03, 0.25 + f.K * 0.62))
				local oese = teil(m, "Traegeoese", Vector3.new(0.06, 0.14, 0.06), STAHL)
				schweissen(griff, oese, CFrame.new(0, 0.3 + f.H * 0.1, 0.25 + f.K - 0.05))
			end
			if f.Z then
				local zb = 0.3 + f.H + 0.2
				local turm1 = teil(m, "Turm", Vector3.new(0.08, 0.08, 0.08), STAHL, Enum.Material.Metal, Enum.PartType.Cylinder)
				schweissen(griff, turm1, CFrame.new(0, zb + 0.15, -f.L * 0.4) * CFrame.Angles(0, 0, math.pi / 2))
				local turm2 = teil(m, "Turm", Vector3.new(0.08, 0.08, 0.08), STAHL, Enum.Material.Metal, Enum.PartType.Cylinder)
				schweissen(griff, turm2, CFrame.new(0.15, zb, -f.L * 0.4))
				local glocke = teil(m, "Glocke", Vector3.new(0.16, 0.3, 0.3), DUNKEL, Enum.Material.Metal, Enum.PartType.Cylinder)
				schweissen(griff, glocke, CFrame.new(0, zb, -f.L * 0.4 - 0.38) * CFrame.Angles(0, math.pi / 2, 0))
				local okular = teil(m, "Okular", Vector3.new(0.14, 0.26, 0.26), DUNKEL, Enum.Material.Metal, Enum.PartType.Cylinder)
				schweissen(griff, okular, CFrame.new(0, zb, -f.L * 0.4 + 0.45) * CFrame.Angles(0, math.pi / 2, 0))
			end
		end
	end
	if not fertig then
		local a = Instance.new("Attachment")
		a.Name = "Muendung"
		a.Position = Vector3.new(0, if f.rohr then 0.55 else 0.3 + f.H * 0.62, spitze)
		a.Parent = griff
	end
	-- Visier: Anhang „Ziel“ liegt dort, wo beim Zielen der Blick durchgeht (Punkt des Rotpunktvisiers, Mitte hinter dem Zielfernrohr, beim Raketenwerfer hinter dem Visier).
	-- Rotpunktvisier (kleiner Rahmen mit Glas und leuchtendem Punkt) sitzt auf jeder Waffe ohne Zielfernrohr und ohne Rohr; „Zielart“: 1 Rotpunkt, 2 Fernrohr, 3 Kimme
	local zielPos: Vector3
	local zielArt = 1
	local oben: number
	local hinten: number
	if fertig and md then
		local gm = v3(md.griff)
		oben = v3(md.m).Y - gm.Y + md.g[2] / 2
		hinten = v3(md.m).Z - gm.Z + md.g[3] / 2
	elseif f.rohr then
		oben = 0.55 + 0.31 + 0.2
		hinten = -0.3 + f.rohr / 2
	else
		oben = 0.3 + f.H + (if (f.K or 0) > 0 and not f.Z then 0.1 else 0.02) -- mit Schiene etwas höher
		hinten = 0.25 + (f.K or 0)
	end
	if f.Z then
		zielArt = 2
		zielPos = if fertig then Vector3.new(0, oben + 0.1, hinten - 0.5) else Vector3.new(0, 0.3 + f.H + 0.2, -f.L * 0.4 + 0.5)
	elseif f.rohr then
		zielArt = 3
		zielPos = Vector3.new(0, 0.55 + 0.31 + 0.2, -0.3 - f.rohr * 0.1)
	else
		local z0 = if fertig then hinten - (md.g[3] * 0.4) else -f.L * 0.3
		local P = Vector3.new(0, oben, z0)
		local glasF = Color3.fromRGB(150, 205, 235)
		local function rp(name: string, size: Vector3, off: Vector3, farbe: Color3, mat: Enum.Material?, form: Enum.PartType?): Part
			local t = teil(m, name, size, farbe, mat, form)
			schweissen(griff, t, CFrame.new(P + off))
			return t
		end
		if not einfach then
			rp("RotpunktFuss", Vector3.new(0.16, 0.04, 0.34), Vector3.new(0, 0.02, 0), Color3.fromRGB(24, 26, 32))
			for _, x in { -1, 1 } do rp("RotpunktPfosten", Vector3.new(0.02, 0.17, 0.06), Vector3.new(0.075 * x, 0.115, -0.06), Color3.fromRGB(24, 26, 32)) end
			rp("RotpunktDach", Vector3.new(0.17, 0.02, 0.22), Vector3.new(0, 0.205, -0.05), Color3.fromRGB(24, 26, 32))
			local gl = rp("RotpunktGlas", Vector3.new(0.13, 0.15, 0.012), Vector3.new(0, 0.125, -0.06), glasF, Enum.Material.SmoothPlastic) -- kein Glas: steht dauernd vor der Kamera, Glas rechnet die Grafik eigens
			gl.Transparency = 0.8
			rp("Rotpunkt", Vector3.new(0.02, 0.02, 0.02), Vector3.new(0, 0.125, -0.06), Color3.fromRGB(255, 60, 50), Enum.Material.Neon, Enum.PartType.Ball)
		end
		zielPos = P + Vector3.new(0, 0.125, -0.06)
	end
	local za = Instance.new("Attachment")
	za.Name = "Ziel"
	za.Position = zielPos
	za:SetAttribute("Art", zielArt)
	za.Parent = griff
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
		end
	end
	return m
end

export type RoboterWahl = { name: string, farbe: Color3, akzent: Color3?, zombie: boolean?, mass: number?, waffe: number?, arm: Color3?, hut: number?, schlicht: boolean? }

-- Hut (1–27) auf eine Figur setzen; 0 oder nil nimmt ihn ab. Ursprung des Huts = Scheitel des Kopfes.
function B.hut(figur: Model, nr: number?, akzent: Color3?, mass: number?)
	local alt = figur:FindFirstChild("Hut")
	if alt then alt:Destroy() end
	local wurzel = figur:FindFirstChild("HumanoidRootPart") :: BasePart?
	local h = nr and MD.HUETE[nr]
	if not wurzel or not h then return end
	local s = mass or 1
	local ak = akzent or Color3.fromRGB(61, 252, 255)
	local ziel = wurzel.CFrame * CFrame.new(0, 2.0 * s, 0)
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
	for i, e in MD.HUT_FORMEN[nr :: number] or {} do
		local c = e.c
		local form = if e.a == "z" then Enum.PartType.Cylinder elseif e.a == "k" then Enum.PartType.Ball else Enum.PartType.Block
		local p = teil(m, "Teil" .. i, v3(e.s) * s, Color3.new(), nil, form)
		faerben(p, e)
		p.CanQuery = false
		p.CanTouch = false
		schweissen(wurzel, p, CFrame.new(0, 2.0 * s, 0) * CFrame.new(c[1] * s, c[2] * s, c[3] * s, c[4], c[5], c[6], c[7], c[8], c[9], c[10], c[11], c[12]))
	end
	m.Parent = figur
end

-- Roboter als Figur mit Humanoid. Höhe rund 4,6 Studs, Augenhöhe 3,7. Trefferzonen: „Head“ (Kopf) und „Rumpf“.
function B.roboter(o: RoboterWahl): Model
	local s = o.mass or 1
	local ak = o.akzent or Color3.fromRGB(61, 252, 255)
	local m = Instance.new("Model")
	m.Name = o.name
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

	local rumpf = teil(m, "Rumpf", Vector3.new(2.6, 2.6, 2.6) * s, o.farbe, Enum.Material.Metal, Enum.PartType.Ball)
	schweissen(wurzel, rumpf, CFrame.new())
	local guertel = teil(m, "Guertel", Vector3.new(0.3, 2.7, 2.7) * s, o.arm or DUNKEL, Enum.Material.Metal, Enum.PartType.Cylinder)
	schweissen(wurzel, guertel, CFrame.new(0, -0.35 * s, 0) * CFrame.Angles(0, 0, math.pi / 2))
	local kopf = teil(m, "Head", Vector3.new(1.5, 1.0, 1.4) * s, o.arm or DUNKEL)
	schweissen(wurzel, kopf, CFrame.new(0, 1.5 * s, 0))
	local visier = teil(m, "Visier", Vector3.new(if o.zombie then 1.15 else 0.9, 0.32, 0.2) * s, if o.zombie then Color3.fromRGB(255, 60, 40) else ak, Enum.Material.Neon)
	schweissen(wurzel, visier, CFrame.new(0, (if o.zombie then 1.55 else 1.45) * s, (if o.zombie then -0.66 else -0.62) * s))
	if not o.zombie then
		-- sichtbarer Kopf = Kuppel (Kugel); der Klotz „Head“ bleibt unsichtbar als Trefferzone (Schwierigkeit der Kopfschüsse bleibt gleich)
		kopf.Transparency = 1
		local kuppel = teil(m, "Kuppel", Vector3.new(1.4, 1.4, 1.4) * s, o.arm or DUNKEL, Enum.Material.Metal, Enum.PartType.Ball)
		kuppel.CanQuery = false
		kuppel.CanTouch = false
		schweissen(wurzel, kuppel, CFrame.new(0, 1.38 * s, 0))
	end
	local sockel = teil(m, "Sockel", Vector3.new(0.5, 2.0, 2.0) * s, DUNKEL, Enum.Material.Metal, Enum.PartType.Cylinder)
	schweissen(wurzel, sockel, CFrame.new(0, -1.7 * s, 0) * CFrame.Angles(0, 0, math.pi / 2))
	local schweber = teil(m, "Schweber", Vector3.new(0.14, 1.6, 1.6) * s, if o.zombie then Color3.fromRGB(120, 255, 106) else ak, Enum.Material.Neon, Enum.PartType.Cylinder)
	schweissen(wurzel, schweber, CFrame.new(0, -2.0 * s, 0) * CFrame.Angles(0, 0, math.pi / 2))
	for _, x in { -1, 1 } do
		local hand = teil(m, if x < 0 then "HandL" else "HandR", Vector3.new(0.7, 0.7, 0.7) * s, o.arm or STAHL, Enum.Material.Metal, Enum.PartType.Ball)
		schweissen(wurzel, hand, CFrame.new(1.45 * x * s, -0.1 * s, if o.zombie then -1.2 * s else -0.6 * s))
		local schulter = teil(m, if x < 0 then "SchulterL" else "SchulterR", if o.zombie then Vector3.new(0.5, 0.9, 1.0) * s else Vector3.new(0.95, 0.95, 0.95) * s, o.arm or STAHL, if o.zombie then nil else Enum.Material.Metal, if o.zombie then nil else Enum.PartType.Ball)
		schweissen(wurzel, schulter, CFrame.new(1.35 * x * s, 0.55 * s, 0))
	end
	if not o.zombie then
		local ant = teil(m, "Antenne", Vector3.new(0.7, 0.08, 0.08) * s, STAHL, Enum.Material.Metal, Enum.PartType.Cylinder)
		schweissen(wurzel, ant, CFrame.new(0.35 * s, 2.3 * s, 0) * CFrame.Angles(0, 0, math.pi / 2))
		local kugel = teil(m, "Antennenkugel", Vector3.new(0.24, 0.24, 0.24) * s, ak, Enum.Material.Neon, Enum.PartType.Ball)
		schweissen(wurzel, kugel, CFrame.new(0.35 * s, 2.7 * s, 0))
	else
		rumpf.Material = Enum.Material.CorrodedMetal
		kopf.Material = Enum.Material.CorrodedMetal
	end
	if not o.zombie then
		-- Kleinteile (nur Zierde, keine Trefferzonen). Immer: Hals, Brustplatte mit Lichtern und Lüftung, Tornister mit Düsen und Tanks,
		-- Ohren, Nieten, Arme mit Ellbogen und Handgelenk, Schulterlichter, Gürtel mit Streifen und Schnalle, Visierrahmen, Stirnlicht,
		-- Sockelflansch. Zusätzlich ohne `schlicht` (viele Figuren gleichzeitig): Nähte, Taschen, Zweitantenne, Ohrlichter, Schwebelichter.
		local function zier(name: string, size: Vector3, farbe: Color3, cf: CFrame, mat: Enum.Material?, form: Enum.PartType?)
			local p = teil(m, name, size * s, farbe, mat, form)
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			schweissen(wurzel, p, cf)
			return p
		end
		local function ort(x: number, y: number, z: number): CFrame return CFrame.new(x * s, y * s, z * s) end
		local NEON, STUMPF, SENKRECHT = Enum.Material.Neon, nil, CFrame.Angles(0, 0, math.pi / 2)
		local ZYL = Enum.PartType.Cylinder
		local BALL = Enum.PartType.Ball
		local dunkel = o.arm or DUNKEL
		local platte = o.farbe:Lerp(Color3.new(0, 0, 0), 0.5)
		zier("Hals", Vector3.new(0.3, 1.1, 1.1), STAHL, ort(0, 1.05, 0) * SENKRECHT, STUMPF, ZYL)
		-- Brust: Platte, großes Licht, drei Statuspunkte, drei Lüftungsschlitze
		zier("Brustplatte", Vector3.new(1.1, 1.0, 0.12), platte, ort(0, 0.1, -1.17))
		zier("Brustlicht", Vector3.new(0.5, 0.3, 0.12), ak, ort(0, 0.45, -1.2), NEON)
		for i, c in { Color3.fromRGB(255, 80, 70), ak, Color3.fromRGB(255, 210, 80) } do
			zier("Statuspunkt", Vector3.new(0.13, 0.13, 0.13), c, ort((i - 2) * 0.3, 0.12, -1.25), NEON, BALL)
		end
		for i = 1, 3 do zier("Lueftung", Vector3.new(0.7, 0.045, 0.06), DUNKEL, ort(0, -0.05 - i * 0.12, -1.25)) end
		-- Rücken: Tornister, Düsen, zwei Tanks, Rückenlicht
		zier("Tornister", Vector3.new(1.3, 0.95, 0.95), dunkel, ort(0, 0.3, 1.15), Enum.Material.Metal, ZYL)
		zier("Rueckenlicht", Vector3.new(0.9, 0.07, 0.07), ak, ort(0, 0.3, 1.63), NEON)
		for _, x in { -1, 1 } do
			zier("Duese", Vector3.new(0.3, 0.36, 0.36), ak, ort(0.38 * x, -0.35, 1.3) * CFrame.Angles(0, 0, math.pi / 2), NEON, ZYL)
			zier("Tank", Vector3.new(0.75, 0.34, 0.34), STAHL, ort(0.78 * x, 0.35, 1.0) * SENKRECHT, Enum.Material.Metal, ZYL)
			zier("Ohr", Vector3.new(0.14, 0.5, 0.5), STAHL, ort(0.8 * x, 1.5, 0), STUMPF, ZYL)
			zier("Niete", Vector3.new(0.16, 0.16, 0.16), STAHL, ort(0.75 * x, 0.75, -0.95), STUMPF, BALL)
			-- Schulter: Ring um die Kugel und Leuchtscheibe außen
			zier("Schulterring", Vector3.new(0.07, 1.0, 1.0), dunkel, ort(1.35 * x, 0.55, 0), STUMPF, ZYL)
			zier("Schulterlicht", Vector3.new(0.06, 0.4, 0.4), ak, ort(1.8 * x, 0.55, 0), NEON, ZYL)
			-- Arm: Rohr von der Schulter zur Hand, Ellbogenkugel, Handgelenkring
			local von, zu = Vector3.new(1.35 * x, 0.45, 0.05) * s, Vector3.new(1.45 * x, -0.1, -0.6) * s
			local mitte = (von + zu) / 2
			local richt = CFrame.lookAt(mitte, zu) * CFrame.Angles(0, math.pi / 2, 0)
			zier("Arm", Vector3.new((zu - von).Magnitude / s, 0.3, 0.3), dunkel, CFrame.new(mitte) * richt.Rotation, Enum.Material.Metal, ZYL)
			zier("Ellbogen", Vector3.new(0.4, 0.4, 0.4), STAHL, CFrame.new(mitte + Vector3.new(0.14 * x * s, 0, 0.05 * s)), Enum.Material.Metal, BALL)
			local hand = zu + (von - zu).Unit * 0.34 * s
			zier("Handgelenk", Vector3.new(0.14, 0.52, 0.52), ak, CFrame.new(hand) * richt.Rotation, NEON, ZYL)
		end
		-- Gürtel: Leuchtstreifen oben und unten, Schnalle mit Licht
		for _, y in { -0.2, -0.5 } do
			zier("Guertelstreifen", Vector3.new(0.04, 2.74, 2.74), ak, ort(0, y, 0) * SENKRECHT, NEON, ZYL)
		end
		zier("Schnalle", Vector3.new(0.5, 0.3, 0.14), STAHL, ort(0, -0.35, -1.38))
		zier("Schnallenlicht", Vector3.new(0.18, 0.1, 0.06), ak, ort(0, -0.35, -1.46), NEON)
		-- Kopf: Visierrahmen und Stirnlicht
		zier("Visierrahmen", Vector3.new(1.0, 0.46, 0.12), DUNKEL, ort(0, 1.45, -0.6))
		zier("Stirnlicht", Vector3.new(0.32, 0.07, 0.1), ak, ort(0, 1.85, -0.52), NEON)
		-- Sockel: Flansch und Leuchtring
		zier("Sockelflansch", Vector3.new(0.1, 2.25, 2.25), STAHL, ort(0, -1.42, 0) * SENKRECHT, STUMPF, ZYL)
		zier("Sockelstreifen", Vector3.new(0.06, 2.06, 2.06), ak, ort(0, -1.75, 0) * SENKRECHT, NEON, ZYL)
		if not o.schlicht then
			-- Nähte um den Bauch, Taschen am Gürtel, kleine zweite Antenne, Ohrlichter, vier Schwebelichter
			zier("Naht", Vector3.new(0.07, 2.2, 2.2), DUNKEL, ort(0, 0.75, 0) * SENKRECHT, STUMPF, ZYL)
			zier("Naht", Vector3.new(0.07, 1.85, 1.85), DUNKEL, ort(0, -0.95, 0) * SENKRECHT, STUMPF, ZYL)
			for _, x in { -1, 1 } do
				local pos = Vector3.new(0.97 * x, -0.35, -0.95) * s
				zier("Tasche", Vector3.new(0.45, 0.42, 0.3), STAHL, CFrame.lookAt(pos, pos + Vector3.new(0.7 * x, 0, -0.7)), Enum.Material.Metal)
				zier("Ohrlicht", Vector3.new(0.05, 0.26, 0.26), ak, ort(0.9 * x, 1.5, 0), NEON, ZYL)
			end
			zier("Antenne2", Vector3.new(0.45, 0.06, 0.06), STAHL, ort(-0.3, 2.22, 0.15) * SENKRECHT, Enum.Material.Metal, ZYL)
			zier("Antenne2Kugel", Vector3.new(0.14, 0.14, 0.14), Color3.fromRGB(255, 210, 80), ort(-0.3, 2.5, 0.15), NEON, BALL)
			for i = 0, 3 do
				local w = math.rad(45 + 90 * i)
				zier("Schwebelicht", Vector3.new(0.18, 0.18, 0.18), ak, ort(math.cos(w) * 0.95, -2.02, math.sin(w) * 0.95), NEON, BALL)
			end
		end
		-- Kein eigenes Licht an der Figur: jedes bewegte Licht lässt die Beleuchtung ringsum neu rechnen; Leuchtteile und Bloom reichen
	end
	-- Roboterteile aus Blender ersetzen den gleichnamigen Klotz (der Klotz bleibt unsichtbar als Trefferzone)
	local R_ROLLE: { [string]: Color3 } = { dk = DUNKEL, ac = if o.zombie then Color3.fromRGB(120, 255, 106) else ak, ar = o.arm or STAHL, st = STAHL, sk = o.farbe }
	for name, md in MD.ROBOTER do
		local klotz = m:FindFirstChild(name) :: BasePart?
		local vor = klotz and vorlage("Roboter", name)
		if klotz and vor then
			local e = einpassen(vor, CFrame.new(klotz.Position), md.g, Vector3.zero, s, wurzel, function(t)
				local n = string.lower(t.Name)
				if R_ROLLE[n] then
					t.Color = R_ROLLE[n]
					t.Material = if n == "ac" then Enum.Material.Neon elseif o.zombie then Enum.Material.CorrodedMetal else Enum.Material.Metal
				end
			end)
			if e then
				e.Name = name .. "Blender"
				e.Parent = m
				klotz.Transparency = 1
			end
		end
	end
	if o.hut and o.hut > 0 and not o.zombie then B.hut(m, o.hut, ak, s) end
	if o.waffe then
		local w = B.waffe(o.waffe, ak, true)
		w.Parent = m
		w:PivotTo(wurzel.CFrame * CFrame.new(1.45 * s, -0.35 * s, -0.75 * s))
		local wc = Instance.new("WeldConstraint")
		wc.Part0 = wurzel
		wc.Part1 = w.PrimaryPart :: BasePart
		wc.Parent = w.PrimaryPart
	end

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
	local w = B.waffe(wi, akzent, true)
	w.Parent = figur
	local hum = figur:FindFirstChildOfClass("Humanoid")
	local s = if hum and hum.HipHeight > 0 then hum.HipHeight else 1 -- Größenfaktor der Figur (Hüfthöhe = 1.0 * s)
	w:PivotTo(wurzel.CFrame * CFrame.new(1.45 * s, -0.35 * s, -0.75 * s))
	local wc = Instance.new("WeldConstraint")
	wc.Part0 = wurzel
	wc.Part1 = w.PrimaryPart :: BasePart
	wc.Parent = w.PrimaryPart
end

return B
