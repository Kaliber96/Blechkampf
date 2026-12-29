--!strict
-- Die elf Waffen aus Grundformen, jede mit eigenem Umriss und eigenen Farben (Bau.waffe ruft WB.bauen auf, wenn kein Blender-Modell da ist).
-- Vorn ist −Z, der Griff (Hauptteil) liegt im Ursprung. Anhänge am Griff: „Muendung“ (Laufspitze), „Ziel“ (Punkt, durch den man
-- beim Zielen schaut; Merkmal „Art“: 1 Rotpunkt, 2 Fernrohr, 3 Kimme), „Auswurf“ (hier fliegt die Hülse heraus).
-- Bewegliche Gruppen (Magazin, Verschluss, Pumpe, Deckel, Rakete, Patrone) hängen je an einem Weld „Gelenk“ mit dem Merkmal „Gruppe“:
-- Die Ich-Sicht (client/Waffe) bewegt sie über Weld.C0 – Nachladen, Durchladen, mitlaufender Verschluss.
-- Merkmal „Laden“ am Griff: "mag" | "einzeln" | "gurt" | "rakete"; Merkmal „Repetierer“: nach jedem Schuss von Hand durchladen.
local WB = {}

local ZYL, KUGEL = Enum.PartType.Cylinder, Enum.PartType.Ball
local METALL, LACK, HOLZM, NEON = Enum.Material.Metal, Enum.Material.SmoothPlastic, Enum.Material.Wood, Enum.Material.Neon
local rgb = Color3.fromRGB
local SCHWARZ, GUMMI, GUSS, GRAU = rgb(18, 19, 24), rgb(33, 35, 42), rgb(52, 57, 69), rgb(82, 89, 104)
local STAHL, HELL, MESSING = rgb(126, 134, 150), rgb(188, 195, 208), rgb(214, 166, 72)
local HOLZ, HOLZ2 = rgb(150, 88, 44), rgb(104, 58, 30)
local ROT = rgb(196, 48, 40)

-- mat Material · rx/ry/rz Drehung · fein = nur in der eigenen Hand (nicht an fernen Robotern, nicht auf „Niedrig“) · g = bewegliche Gruppe
type Wie = { mat: Enum.Material?, rx: number?, ry: number?, rz: number?, fein: boolean?, g: string?, glanz: number?, durch: number? }

local QUER = CFrame.Angles(0, math.pi / 2, 0) -- Walze längs zum Lauf

-- Hier (Unterseite) liegt die linke Hand
local LINKS: { [string]: Vector3 } = {
	blaster = Vector3.new(0, 0.25, -0.92), pistol = Vector3.new(-0.05, -0.43, 0.14), deagle = Vector3.new(-0.05, -0.44, 0.15), smg = Vector3.new(0, 0.375, -1.0),
	shotgun = Vector3.new(0, 0.3, -1.2), ak = Vector3.new(0, 0.36, -1.36), m4 = Vector3.new(0, 0.43, -1.26), sniper = Vector3.new(0, 0.25, -1.1),
	lmg = Vector3.new(0, 0.37, -1.6), rpg = Vector3.new(0, -0.04, -0.75), jagd = Vector3.new(0, 0.28, -1.3),
}

function WB.bauen(art: string, m: Model, griff: BasePart, ak: Color3, einfach: boolean?)
	local gruppen: { [string]: BasePart } = {}
	local function setzen(p: BasePart, name: string, groesse: Vector3, cf: CFrame, farbe: Color3, o: Wie)
		p.Name = name
		p.Size = groesse
		p.Color = farbe
		p.Material = o.mat or METALL
		if o.glanz then p.Reflectance = o.glanz end
		if o.durch then p.Transparency = o.durch end
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Massless = true
		p.Anchored = false
		p.CFrame = griff.CFrame * cf
		p.Parent = m
		local g = o.g
		if g and not gruppen[g] then
			gruppen[g] = p
			local w = Instance.new("Weld")
			w.Name = "Gelenk"
			w.Part0 = griff
			w.Part1 = p
			w.C0 = cf
			w:SetAttribute("Gruppe", g)
			w.Parent = p
		else
			local w = Instance.new("WeldConstraint")
			w.Part0 = if g then gruppen[g] else griff
			w.Part1 = p
			w.Parent = p
		end
	end
	local function lage(x: number, y: number, z: number, o: Wie): CFrame
		return CFrame.new(x, y, z) * CFrame.Angles(o.rx or 0, o.ry or 0, o.rz or 0)
	end
	local LEER: Wie = {}
	-- Quader: Breite, Höhe, Länge, dann Ort der Mitte
	local function k(name: string, b: number, h: number, l: number, x: number, y: number, z: number, farbe: Color3, wie: Wie?)
		local o = wie or LEER
		if o.fein and einfach then return end
		local p = Instance.new("Part")
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		setzen(p, name, Vector3.new(b, h, l), lage(x, y, z, o), farbe, o)
	end
	-- Walze längs zum Lauf: Durchmesser, Länge
	local function r(name: string, d: number, l: number, x: number, y: number, z: number, farbe: Color3, wie: Wie?)
		local o = wie or LEER
		if o.fein and einfach then return end
		local p = Instance.new("Part")
		p.Shape = ZYL
		setzen(p, name, Vector3.new(l, d, d), lage(x, y, z, o) * QUER, farbe, o)
	end
	-- Walze quer durch die Waffe (Schrauben, Stifte: auf beiden Seiten zu sehen)
	local function s(name: string, d: number, b: number, y: number, z: number, farbe: Color3, wie: Wie?, x: number?)
		local o: Wie = wie or { fein = true }
		if o.fein and einfach then return end
		local p = Instance.new("Part")
		p.Shape = ZYL
		setzen(p, name, Vector3.new(b, d, d), lage(x or 0, y, z, o), farbe, o)
	end
	local function kugel(name: string, d: number, x: number, y: number, z: number, farbe: Color3, wie: Wie?)
		local o = wie or LEER
		if o.fein and einfach then return end
		local p = Instance.new("Part")
		p.Shape = KUGEL
		setzen(p, name, Vector3.new(d, d, d), lage(x, y, z, o), farbe, o)
	end
	-- Keil: hohe Kante hinten (+Z), Schräge nach vorn; mit rz = pi steht er auf dem Kopf, mit ry = pi zeigt er nach hinten
	local function keil(name: string, b: number, h: number, l: number, x: number, y: number, z: number, farbe: Color3, wie: Wie?)
		local o = wie or LEER
		if o.fein and einfach then return end
		local p = Instance.new("WedgePart")
		setzen(p, name, Vector3.new(b, h, l), lage(x, y, z, o), farbe, o)
	end
	local function anhang(name: string, x: number, y: number, z: number): Attachment
		local a = Instance.new("Attachment")
		a.Name = name
		a.Position = Vector3.new(x, y, z)
		a.Parent = griff
		return a
	end
	local FEIN: Wie = { fein = true }

	-- ---------- Bausteine, die mehrere Waffen haben ----------
	-- Griffstück, nach hinten geneigt, mit Rillen und Bodenplatte
	local function griffstueck(farbe: Color3, mat: Enum.Material?, b: number?)
		local w = b or 0.2
		k("Griffstueck", w, 0.66, 0.28, 0, -0.03, 0.07, farbe, { mat = mat or LACK, rx = -0.24 })
		k("Griffruecken", w * 0.7, 0.6, 0.06, 0, -0.03, 0.225, SCHWARZ, { mat = LACK, rx = -0.24, fein = true })
		for i = 0, 3 do
			k("Griffrille", w + 0.012, 0.025, 0.2, 0, -0.2 + i * 0.1, 0.105 - i * 0.024, SCHWARZ, { mat = LACK, rx = -0.24, fein = true })
		end
	end
	local function abzug(y: number, z: number, farbe: Color3)
		k("Abzug", 0.05, 0.17, 0.05, 0, y - 0.07, z, farbe, { rx = 0.35, fein = true })
		k("Buegel", 0.06, 0.035, 0.34, 0, y - 0.19, z - 0.02, GUSS, FEIN)
		k("Buegel", 0.06, 0.2, 0.035, 0, y - 0.1, z - 0.18, GUSS, FEIN)
	end
	-- Schiene mit Zähnen, von z0 (vorn) bis z1 (hinten); y = Unterkante
	local function schiene(y: number, z0: number, z1: number)
		k("Schiene", 0.12, 0.035, z1 - z0, 0, y + 0.017, (z0 + z1) / 2, GUSS, FEIN)
		local n = math.floor((z1 - z0) / 0.17)
		for i = 0, n - 1 do
			k("Zahn", 0.14, 0.03, 0.085, 0, y + 0.048, z0 + 0.09 + i * 0.17, SCHWARZ, FEIN)
		end
	end
	-- Rotpunktvisier: Rahmen mit Glas und leuchtendem Punkt; durch den Punkt schaut man beim Zielen
	local function rotpunkt(y: number, z: number, g: string?)
		local o: Wie = { mat = LACK, fein = true, g = g }
		k("RotpunktFuss", 0.17, 0.045, 0.3, 0, y + 0.022, z + 0.03, GUMMI, o)
		for _, x in { -1, 1 } do k("RotpunktPfosten", 0.018, 0.17, 0.07, 0.083 * x, y + 0.125, z - 0.05, GUMMI, o) end
		k("RotpunktDach", 0.184, 0.018, 0.09, 0, y + 0.217, z - 0.05, GUMMI, o)
		k("RotpunktGlas", 0.15, 0.16, 0.01, 0, y + 0.127, z - 0.06, rgb(150, 205, 235), { mat = LACK, fein = true, g = g, durch = 0.86 })
		kugel("Rotpunkt", 0.016, 0, y + 0.127, z - 0.06, rgb(255, 60, 50), { mat = NEON, fein = true, g = g })
		k("RotpunktLicht", 0.02, 0.02, 0.02, -0.09, y + 0.04, z + 0.13, ak, { mat = NEON, fein = true, g = g })
		anhang("Ziel", 0, y + 0.127, z - 0.06):SetAttribute("Art", 1)
	end
	-- Zielfernrohr: d Rohr, l Länge; Mitte bei y/z
	local function fernrohr(y: number, z: number, d: number, l: number, farbe: Color3, ring: Color3)
		r("Zielfernrohr", d, l, 0, y, z, farbe, { mat = LACK })
		r("Glocke", d * 1.6, l * 0.24, 0, y, z - l * 0.46, farbe, { mat = LACK, fein = true })
		r("Okular", d * 1.35, l * 0.17, 0, y, z + l * 0.45, farbe, { mat = LACK, fein = true })
		r("Linse", d * 1.36, 0.02, 0, y, z - l * 0.585, rgb(70, 110, 190), { mat = LACK, glanz = 0.3, fein = true })
		r("Linsenring", d * 1.68, 0.05, 0, y, z - l * 0.55, ring, FEIN)
		r("Okularring", d * 1.42, 0.04, 0, y, z + l * 0.42, ring, FEIN)
		k("Turm", d * 0.62, d * 0.55, d * 0.62, 0, y + d * 0.68, z, SCHWARZ, FEIN)
		s("Turm", d * 0.55, d * 0.5, y, z, SCHWARZ, FEIN, d * 0.68)
		k("Turmring", d * 0.66, 0.02, d * 0.66, 0, y + d * 0.8, z, ring, FEIN)
		for _, dz in { -0.2, 0.2 } do
			k("Halter", d * 1.1, d * 1.5, 0.1, 0, y - d * 0.45, z + dz * l, GUSS, FEIN)
			s("Schraube", 0.05, d * 1.15, y - d * 0.35, z + dz * l, HELL)
		end
		anhang("Ziel", 0, y, z + l * 0.56):SetAttribute("Art", 2)
	end
	local function statuslicht(x: number, y: number, z: number, l: number?)
		k("Statuslicht", 0.02, 0.028, l or 0.09, x, y, z, ak, { mat = NEON, fein = true })
	end

	local laden, repetierer = "mag", false
	if art == "pistol" then
		-- Glock: Kunststoffrahmen, kantiger Schlitten, Lampe unter dem Lauf
		griffstueck(GUMMI)
		k("Gehaeuse", 0.21, 0.15, 0.86, 0, 0.33, -0.3, GUMMI, { mat = LACK })
		r("Lauf", 0.11, 0.92, 0, 0.5, -0.36, HELL)
		k("Schlitten", 0.235, 0.2, 1.02, 0, 0.5, -0.31, GUSS, { g = "Verschluss" })
		k("Schlittendach", 0.15, 0.03, 1.0, 0, 0.61, -0.31, GRAU, { g = "Verschluss", fein = true })
		for i = 0, 4 do k("Schlittenrille", 0.243, 0.15, 0.018, 0, 0.5, 0.16 - i * 0.045, SCHWARZ, { g = "Verschluss", fein = true }) end
		for i = 0, 2 do k("Schlittenrille", 0.243, 0.12, 0.018, 0, 0.5, -0.66 - i * 0.045, SCHWARZ, { g = "Verschluss", fein = true }) end
		k("Auswurffenster", 0.03, 0.1, 0.24, 0.107, 0.54, -0.28, HELL, { g = "Verschluss", fein = true })
		k("Korn", 0.04, 0.05, 0.05, 0, 0.64, -0.78, rgb(120, 255, 150), { g = "Verschluss", mat = NEON, fein = true })
		k("Lampe", 0.15, 0.12, 0.3, 0, 0.2, -0.55, SCHWARZ, { mat = LACK, fein = true })
		r("Lampenglas", 0.09, 0.02, 0, 0.2, -0.71, ak, { mat = NEON, fein = true })
		k("Schlittenfang", 0.23, 0.03, 0.14, 0, 0.385, -0.06, STAHL, FEIN)
		s("Stift", 0.05, 0.222, 0.32, -0.2, STAHL)
		s("Stift", 0.05, 0.222, 0.32, 0.02, STAHL)
		abzug(0.27, -0.24, GUMMI)
		k("Magazin", 0.14, 0.6, 0.2, 0, -0.06, 0.08, STAHL, { rx = -0.24, g = "Magazin" })
		k("Magazinfuss", 0.21, 0.06, 0.32, 0, -0.38, 0.15, SCHWARZ, { mat = LACK, rx = -0.24, g = "Magazin" })
		k("Zierstreifen", 0.215, 0.025, 0.3, 0, 0.3, -0.52, ak, { mat = NEON })
		rotpunkt(0.62, 0.03, "Verschluss")
		anhang("Muendung", 0, 0.5, -0.86)
		anhang("Auswurf", 0.14, 0.58, -0.28)
	elseif art == "deagle" then
		-- Desert Eagle: verchromt, Goldteile, schwerer Lauf mit Schlitzen
		griffstueck(HOLZ2, HOLZM, 0.23)
		s("Medaillon", 0.11, 0.25, 0.02, 0.06, MESSING)
		k("Gehaeuse", 0.24, 0.17, 1.05, 0, 0.34, -0.36, HELL, { glanz = 0.12 })
		k("Lauf", 0.21, 0.22, 0.62, 0, 0.55, -0.98, HELL, { glanz = 0.16 })
		keil("Laufkante", 0.21, 0.07, 0.62, 0, 0.69, -0.98, HELL, { glanz = 0.16, ry = math.pi, fein = true })
		for i = 0, 2 do k("Gasschlitz", 0.216, 0.05, 0.05, 0, 0.6, -1.2 + i * 0.1, SCHWARZ, FEIN) end
		r("Muendungsring", 0.17, 0.04, 0, 0.54, -1.3, MESSING, FEIN)
		r("Bohrung", 0.1, 0.05, 0, 0.54, -1.31, SCHWARZ, FEIN)
		k("Schlitten", 0.28, 0.27, 0.86, 0, 0.545, -0.23, STAHL, { g = "Verschluss", glanz = 0.18 })
		k("Schlittendach", 0.17, 0.05, 0.84, 0, 0.7, -0.23, HELL, { g = "Verschluss", glanz = 0.18, fein = true })
		for i = 0, 5 do k("Schlittenrille", 0.288, 0.2, 0.016, 0, 0.55, 0.16 - i * 0.04, SCHWARZ, { g = "Verschluss", fein = true }) end
		k("Auswurffenster", 0.03, 0.13, 0.26, 0.129, 0.6, -0.34, SCHWARZ, { g = "Verschluss", fein = true })
		k("Goldstreifen", 0.286, 0.03, 0.42, 0, 0.44, -0.4, MESSING, { g = "Verschluss", fein = true })
		k("Hahn", 0.07, 0.15, 0.08, 0, 0.56, 0.25, MESSING, { rx = -0.5, fein = true })
		k("Sicherung", 0.3, 0.05, 0.12, 0, 0.62, 0.12, MESSING, FEIN)
		k("Korn", 0.05, 0.08, 0.1, 0, 0.75, -1.2, MESSING, FEIN)
		s("Stift", 0.055, 0.25, 0.33, -0.55, MESSING)
		s("Stift", 0.055, 0.25, 0.33, 0.03, MESSING)
		abzug(0.27, -0.26, MESSING)
		k("Magazin", 0.16, 0.6, 0.22, 0, -0.06, 0.08, STAHL, { rx = -0.24, g = "Magazin" })
		k("Magazinfuss", 0.24, 0.07, 0.34, 0, -0.39, 0.16, MESSING, { rx = -0.24, g = "Magazin" })
		k("Zierstreifen", 0.246, 0.025, 0.34, 0, 0.32, -0.68, ak, { mat = NEON })
		rotpunkt(0.72, -0.02, "Verschluss")
		anhang("Muendung", 0, 0.54, -1.36)
		anhang("Auswurf", 0.17, 0.66, -0.34)
	elseif art == "smg" then
		-- MP5: runder Kasten, gebogenes Magazin, Spannrohr über dem Lauf, Schubschulterstütze
		local TUERKIS = rgb(36, 112, 122)
		griffstueck(GUMMI)
		k("Gehaeuse", 0.24, 0.26, 1.0, 0, 0.45, -0.22, GUSS)
		r("Kastenrohr", 0.25, 1.35, 0, 0.6, -0.36, GUSS, FEIN)
		k("Griffkasten", 0.25, 0.16, 0.52, 0, 0.3, -0.02, TUERKIS, { mat = LACK, fein = true })
		k("Vorderschaft", 0.27, 0.25, 0.58, 0, 0.5, -1.02, TUERKIS, { mat = LACK })
		for i = 0, 3 do k("Schaftrille", 0.278, 0.13, 0.03, 0, 0.47, -0.84 - i * 0.12, SCHWARZ, { mat = LACK, fein = true }) end
		r("Spannrohr", 0.11, 0.62, 0, 0.73, -1.04, STAHL, FEIN)
		k("Spannhebel", 0.17, 0.05, 0.06, -0.12, 0.74, -1.06, HELL, { g = "Verschluss", fein = true })
		k("Verschluss", 0.03, 0.1, 0.26, 0.115, 0.6, -0.32, HELL, { g = "Verschluss", fein = true })
		r("Lauf", 0.1, 0.34, 0, 0.56, -1.46, STAHL)
		r("Muendungsbremse", 0.16, 0.16, 0, 0.56, -1.6, SCHWARZ, FEIN)
		for i = 0, 1 do r("Bremsring", 0.18, 0.025, 0, 0.56, -1.56 - i * 0.07, STAHL, FEIN) end
		r("Kornring", 0.13, 0.05, 0, 0.77, -1.3, GUSS, FEIN) -- niedrig: Der Blick durch das Rotpunktvisier bleibt frei
		for _, x in { -1, 1 } do k("Stuetzstange", 0.035, 0.05, 0.62, 0.11 * x, 0.55, 0.56, STAHL) end
		k("Schulterstuetze", 0.22, 0.5, 0.09, 0, 0.44, 0.9, GUMMI, { mat = LACK })
		k("Kappe", 0.25, 0.3, 0.1, 0, 0.52, 0.31, GUSS, FEIN)
		k("Magazinschacht", 0.2, 0.14, 0.3, 0, 0.27, -0.5, GUSS, FEIN)
		k("Magazin", 0.15, 0.3, 0.25, 0, 0.1, -0.52, GRAU, { rx = 0.08, g = "Magazin" })
		k("Magazin2", 0.15, 0.3, 0.25, 0, -0.17, -0.56, GRAU, { rx = 0.24, g = "Magazin" })
		k("Magazin3", 0.15, 0.28, 0.25, 0, -0.42, -0.65, GRAU, { rx = 0.42, g = "Magazin", fein = true })
		k("Magazinfuss", 0.18, 0.05, 0.29, 0, -0.55, -0.72, SCHWARZ, { mat = LACK, rx = 0.42, g = "Magazin", fein = true })
		s("Wahlhebel", 0.09, 0.27, 0.34, 0.0, HELL)
		k("Wahlstrich", 0.262, 0.025, 0.12, 0, 0.36, -0.05, ROT, FEIN)
		s("Stift", 0.05, 0.255, 0.44, -0.62, STAHL)
		s("Stift", 0.05, 0.255, 0.44, 0.2, STAHL)
		abzug(0.24, -0.27, GUMMI)
		k("Zierstreifen", 0.274, 0.025, 0.4, 0, 0.6, -1.02, ak, { mat = NEON })
		schiene(0.72, -0.66, 0.12)
		rotpunkt(0.785, -0.28)
		anhang("Muendung", 0, 0.56, -1.72)
		anhang("Auswurf", 0.15, 0.64, -0.32)
	elseif art == "shotgun" then
		-- Pumpgun: Holz und Stahl, Röhrenmagazin, rote Patronen im Halter
		griffstueck(HOLZ, HOLZM, 0.21)
		k("Gehaeuse", 0.27, 0.36, 0.98, 0, 0.5, -0.24, STAHL, { glanz = 0.05 })
		r("Gehaeusedach", 0.27, 0.96, 0, 0.62, -0.24, STAHL, { glanz = 0.05, fein = true })
		k("Gravur", 0.278, 0.13, 0.42, 0, 0.42, -0.14, MESSING, FEIN)
		k("Auswurffenster", 0.03, 0.14, 0.34, 0.127, 0.56, -0.36, SCHWARZ, FEIN)
		k("Verschluss", 0.02, 0.1, 0.3, 0.138, 0.56, -0.36, HELL, { g = "Verschluss", fein = true })
		r("Lauf", 0.16, 1.95, 0, 0.63, -1.68, GUSS)
		r("Bohrung", 0.11, 0.03, 0, 0.63, -2.66, SCHWARZ, FEIN)
		r("Magazinrohr", 0.15, 1.5, 0, 0.44, -1.46, GUSS)
		r("Rohrkappe", 0.17, 0.1, 0, 0.44, -2.22, STAHL, FEIN)
		k("Schelle", 0.1, 0.36, 0.08, 0, 0.53, -2.05, STAHL, FEIN)
		k("Laufschiene", 0.06, 0.035, 1.85, 0, 0.72, -1.66, GUSS, FEIN)
		kugel("Perlkorn", 0.06, 0, 0.76, -2.55, MESSING, FEIN)
		r("Pumpe", 0.29, 0.66, 0, 0.44, -1.2, HOLZ, { mat = HOLZM, g = "Pumpe" })
		for i = 0, 4 do r("Pumpenrille", 0.3, 0.03, 0, 0.44, -1.42 + i * 0.11, HOLZ2, { mat = HOLZM, g = "Pumpe", fein = true }) end
		k("Kolbenhals", 0.2, 0.24, 0.4, 0, 0.42, 0.4, HOLZ, { mat = HOLZM, rx = 0.2 })
		k("Kolben", 0.21, 0.38, 0.72, 0, 0.29, 0.86, HOLZ, { mat = HOLZM, rx = 0.12 })
		k("Wange", 0.19, 0.06, 0.5, 0, 0.5, 0.82, HOLZ2, { mat = HOLZM, rx = 0.12, fein = true })
		k("Kolbenkappe", 0.22, 0.42, 0.08, 0, 0.245, 1.25, ROT, { mat = LACK, rx = 0.12 })
		k("Patronenhalter", 0.03, 0.2, 0.5, -0.15, 0.5, -0.2, SCHWARZ, { mat = LACK, fein = true })
		for i = 0, 3 do
			k("Ersatzpatrone", 0.09, 0.22, 0.09, -0.19, 0.54, -0.38 + i * 0.12, ROT, { mat = LACK, fein = true })
			k("Patronenboden", 0.095, 0.07, 0.095, -0.19, 0.41, -0.38 + i * 0.12, MESSING, FEIN)
		end
		s("Stift", 0.05, 0.28, 0.36, -0.55, SCHWARZ)
		s("Stift", 0.05, 0.28, 0.36, 0.1, SCHWARZ)
		abzug(0.29, -0.26, MESSING)
		r("Patrone", 0.13, 0.26, 0, 0.12, -0.42, ROT, { mat = LACK, g = "Patrone", fein = true })
		r("Patronenfuss", 0.14, 0.09, 0, 0.12, -0.25, MESSING, { g = "Patrone", fein = true })
		k("Zierstreifen", 0.274, 0.025, 0.36, 0, 0.7, -0.24, ak, { mat = NEON })
		schiene(0.755, -0.6, 0.1)
		rotpunkt(0.82, -0.28)
		anhang("Muendung", 0, 0.63, -2.72)
		anhang("Auswurf", 0.16, 0.6, -0.36)
		laden, repetierer = "einzeln", true
	elseif art == "ak" then
		-- AK-47: Holzschaft, gebogenes braunrotes Magazin, Gasrohr, hohes Korn
		local BAKELIT = rgb(158, 66, 34)
		griffstueck(BAKELIT)
		k("Gehaeuse", 0.24, 0.32, 1.3, 0, 0.46, -0.36, GUSS)
		r("Deckel", 0.25, 1.02, 0, 0.62, -0.22, GRAU)
		for i = 0, 4 do r("Deckelrippe", 0.262, 0.03, 0, 0.62, -0.58 + i * 0.18, GUSS, FEIN) end
		k("Visierblock", 0.17, 0.2, 0.26, 0, 0.7, -0.92, GUSS, FEIN)
		k("Kimme", 0.1, 0.03, 0.28, 0, 0.81, -0.84, STAHL, { rx = 0.08, fein = true })
		k("Handschutz", 0.27, 0.22, 0.72, 0, 0.47, -1.36, HOLZ, { mat = HOLZM })
		k("Handschutzoben", 0.2, 0.13, 0.62, 0, 0.7, -1.36, HOLZ, { mat = HOLZM, fein = true })
		for i = 0, 2 do k("Luftschlitz", 0.278, 0.05, 0.12, 0, 0.55, -1.16 - i * 0.18, HOLZ2, { mat = HOLZM, fein = true }) end
		k("Schaftring", 0.28, 0.27, 0.06, 0, 0.48, -1.74, STAHL, FEIN)
		r("Lauf", 0.11, 1.25, 0, 0.55, -2.2, STAHL)
		r("Gasrohr", 0.11, 0.42, 0, 0.7, -1.86, GRAU, FEIN)
		k("Gasblock", 0.12, 0.26, 0.14, 0, 0.62, -2.08, GUSS, { rx = 0.3, fein = true })
		k("Kornfuss", 0.1, 0.24, 0.12, 0, 0.66, -2.56, GUSS, FEIN)
		k("Korn", 0.03, 0.1, 0.03, 0, 0.8, -2.56, STAHL, FEIN)
		for _, x in { -1, 1 } do k("Kornschutz", 0.02, 0.12, 0.08, 0.055 * x, 0.8, -2.56, GUSS, { rz = -0.2 * x, fein = true }) end
		r("Muendungsbremse", 0.17, 0.2, 0, 0.55, -2.82, SCHWARZ, FEIN)
		r("Putzstock", 0.035, 0.9, 0, 0.44, -2.12, HELL, FEIN)
		k("Kolbenhals", 0.18, 0.24, 0.36, 0, 0.42, 0.42, HOLZ, { mat = HOLZM, rx = 0.14 })
		k("Kolben", 0.19, 0.36, 0.76, 0, 0.32, 0.9, HOLZ, { mat = HOLZM, rx = 0.1 })
		k("Kolbenkappe", 0.2, 0.4, 0.05, 0, 0.28, 1.3, STAHL, { rx = 0.1, fein = true })
		s("Schraube", 0.07, 0.196, 0.36, 0.7, HELL)
		k("Magazin", 0.17, 0.32, 0.33, 0, 0.16, -0.62, BAKELIT, { mat = LACK, rx = 0.12, g = "Magazin" })
		k("Magazin2", 0.17, 0.32, 0.33, 0, -0.12, -0.69, BAKELIT, { mat = LACK, rx = 0.32, g = "Magazin" })
		k("Magazin3", 0.17, 0.3, 0.33, 0, -0.37, -0.82, BAKELIT, { mat = LACK, rx = 0.52, g = "Magazin", fein = true })
		for i, w in { { 0.16, -0.62, 0.12 }, { -0.12, -0.69, 0.32 }, { -0.37, -0.82, 0.52 } } do
			k("Magazinrippe", 0.182, 0.27, 0.04, 0, w[1], w[2] + 0.02, HOLZ2, { mat = LACK, rx = w[3], g = "Magazin", fein = true })
			local _ = i
		end
		k("Magazinfuss", 0.19, 0.05, 0.36, 0, -0.51, -0.9, SCHWARZ, { rx = 0.52, g = "Magazin", fein = true })
		k("Magazinhalter", 0.06, 0.16, 0.05, 0, 0.18, -0.4, STAHL, { rx = -0.3, fein = true })
		k("Verschluss", 0.03, 0.1, 0.34, 0.115, 0.58, -0.4, HELL, { g = "Verschluss", fein = true })
		k("Spannhebel", 0.16, 0.05, 0.06, 0.19, 0.58, -0.5, HELL, { g = "Verschluss", fein = true })
		k("Sicherungshebel", 0.02, 0.05, 0.5, 0.128, 0.47, -0.2, STAHL, { rx = 0.08, fein = true })
		for _, z in { -0.85, -0.1, 0.18 } do s("Niete", 0.05, 0.252, 0.38, z, STAHL) end
		abzug(0.3, -0.26, STAHL)
		k("Zierstreifen", 0.246, 0.025, 0.36, 0, 0.53, -0.7, ak, { mat = NEON })
		schiene(0.745, -0.62, 0.06)
		rotpunkt(0.81, -0.26)
		anhang("Muendung", 0, 0.55, -2.94)
		anhang("Auswurf", 0.16, 0.62, -0.4)
	elseif art == "m4" then
		-- M4A1: Sandfarben und Schwarz, lange Schiene, Vordergriff, Schubschulterstütze
		local SAND = rgb(186, 158, 108)
		griffstueck(GUMMI)
		k("Gehaeuse", 0.23, 0.2, 1.2, 0, 0.6, -0.34, GUSS)
		k("Unterteil", 0.21, 0.2, 0.92, 0, 0.42, -0.24, GUMMI, { mat = LACK })
		k("Magazinschacht", 0.22, 0.24, 0.38, 0, 0.32, -0.6, GUMMI, { mat = LACK, fein = true })
		k("Handschutz", 0.3, 0.2, 1.02, 0, 0.58, -1.46, SAND, { mat = LACK })
		k("Handschutzkante", 0.2, 0.3, 1.0, 0, 0.58, -1.46, SAND, { mat = LACK, fein = true })
		for i = 0, 3 do s("Kuehlloch", 0.09, 0.306, 0.6, -1.1 - i * 0.24, SCHWARZ) end
		for i = 0, 3 do k("Kuehlschlitz", 0.206, 0.02, 0.14, 0, 0.42, -1.1 - i * 0.24, SCHWARZ, FEIN) end
		r("Lauf", 0.1, 0.62, 0, 0.58, -2.2, STAHL)
		r("Gasblock", 0.17, 0.12, 0, 0.6, -2.04, GUSS, FEIN)
		r("Muendungsfeuerdaempfer", 0.15, 0.24, 0, 0.58, -2.52, SCHWARZ, FEIN)
		for i = 0, 2 do k("Daempferschlitz", 0.156, 0.03, 0.05, 0, 0.6, -2.46 - i * 0.07, STAHL, FEIN) end
		k("Vordergriff", 0.13, 0.42, 0.16, 0, 0.24, -1.62, GUMMI, { mat = LACK, rx = 0.12, fein = true })
		for i = 0, 2 do k("Griffring", 0.14, 0.025, 0.17, 0, 0.14 + i * 0.09, -1.62, SCHWARZ, { mat = LACK, rx = 0.12, fein = true }) end
		r("Pufferrohr", 0.15, 0.5, 0, 0.55, 0.5, STAHL)
		k("Kolben", 0.2, 0.3, 0.52, 0, 0.47, 0.84, SAND, { mat = LACK })
		keil("Kolbenschraege", 0.19, 0.22, 0.5, 0, 0.21, 0.84, SAND, { mat = LACK, rz = math.pi, fein = true })
		k("Kolbenkappe", 0.21, 0.54, 0.07, 0, 0.37, 1.12, SCHWARZ, { mat = LACK })
		k("Wange", 0.17, 0.05, 0.42, 0, 0.64, 0.84, GUMMI, { mat = LACK, fein = true })
		k("Magazin", 0.16, 0.4, 0.31, 0, 0.1, -0.61, GRAU, { rx = 0.06, g = "Magazin" })
		k("Magazin2", 0.16, 0.36, 0.31, 0, -0.24, -0.67, GRAU, { rx = 0.24, g = "Magazin" })
		k("Magazinfenster", 0.168, 0.3, 0.05, 0, -0.1, -0.65, MESSING, { rx = 0.16, g = "Magazin", fein = true })
		k("Magazinfuss", 0.19, 0.06, 0.35, 0, -0.43, -0.72, SAND, { mat = LACK, rx = 0.24, g = "Magazin", fein = true })
		k("Verschluss", 0.03, 0.1, 0.32, 0.108, 0.6, -0.42, HELL, { g = "Verschluss", fein = true })
		k("Ladehebel", 0.27, 0.045, 0.08, 0, 0.67, 0.3, STAHL, { g = "Verschluss", fein = true })
		s("Schliesshilfe", 0.1, 0.1, 0.55, 0.0, STAHL, FEIN, 0.13)
		k("Staubdeckel", 0.015, 0.06, 0.32, 0.122, 0.52, -0.42, GRAU, FEIN)
		s("Stift", 0.055, 0.216, 0.42, 0.12, STAHL)
		s("Stift", 0.055, 0.216, 0.42, -0.36, STAHL)
		k("Magazinknopf", 0.225, 0.05, 0.05, 0, 0.36, -0.36, STAHL, FEIN)
		abzug(0.32, -0.26, GUMMI)
		k("Zierstreifen", 0.306, 0.025, 0.5, 0, 0.51, -1.4, ak, { mat = NEON })
		schiene(0.73, -1.94, 0.2)
		rotpunkt(0.795, -0.28)
		k("Klappkorn", 0.08, 0.05, 0.16, 0, 0.82, -1.84, GUSS, FEIN)
		anhang("Muendung", 0, 0.58, -2.66)
		anhang("Auswurf", 0.15, 0.66, -0.42)
	elseif art == "sniper" then
		-- Scharfschützengewehr: blauer Fahrgestell-Schaft, langer gerillter Lauf, großes Fernrohr, Zweibein
		local BLAU = rgb(42, 78, 120)
		griffstueck(GUMMI)
		k("Gehaeuse", 0.25, 0.22, 1.5, 0, 0.36, -0.55, BLAU, { mat = LACK, glanz = 0.04 })
		r("Verschlusshuelse", 0.25, 1.3, 0, 0.56, -0.42, GUSS)
		k("Vorderschaft", 0.24, 0.2, 0.95, 0, 0.4, -1.72, BLAU, { mat = LACK, glanz = 0.04 })
		keil("Schaftspitze", 0.24, 0.2, 0.3, 0, 0.4, -2.34, BLAU, { mat = LACK, glanz = 0.04, rz = math.pi, fein = true })
		for i = 0, 3 do k("Schaftschlitz", 0.248, 0.06, 0.14, 0, 0.42, -1.4 - i * 0.22, SCHWARZ, FEIN) end
		r("Lauf", 0.15, 2.3, 0, 0.58, -2.2, STAHL)
		for i = 0, 3 do r("Laufring", 0.158, 0.05, 0, 0.58, -2.3 - i * 0.22, GUSS, FEIN) end
		k("Muendungsbremse", 0.23, 0.19, 0.34, 0, 0.58, -3.46, GUSS)
		for i = 0, 2 do k("Bremsschlitz", 0.24, 0.1, 0.045, 0, 0.58, -3.36 - i * 0.1, SCHWARZ, FEIN) end
		r("Bohrung", 0.09, 0.02, 0, 0.58, -3.635, SCHWARZ, FEIN)
		fernrohr(0.88, -0.5, 0.2, 1.15, GUMMI, rgb(255, 140, 50))
		r("Verschluss", 0.12, 0.34, 0, 0.58, 0.3, HELL, { g = "Verschluss", fein = true })
		k("Kammerstengel", 0.2, 0.045, 0.05, 0.2, 0.52, 0.18, HELL, { rz = -0.4, g = "Verschluss", fein = true })
		kugel("Kammerkugel", 0.12, 0.31, 0.47, 0.18, SCHWARZ, { mat = LACK, g = "Verschluss", fein = true })
		k("Magazin", 0.17, 0.32, 0.42, 0, 0.13, -0.68, GUMMI, { mat = LACK, g = "Magazin" })
		k("Magazinfuss", 0.19, 0.05, 0.46, 0, -0.04, -0.68, STAHL, { g = "Magazin", fein = true })
		k("Kolbenstrebe", 0.16, 0.12, 0.8, 0, 0.44, 0.72, BLAU, { mat = LACK })
		k("Kolbenstrebe2", 0.14, 0.09, 0.72, 0, 0.12, 0.74, BLAU, { mat = LACK, rx = -0.12, fein = true })
		k("Kolben", 0.2, 0.56, 0.22, 0, 0.27, 1.16, BLAU, { mat = LACK })
		k("Kolbenkappe", 0.21, 0.6, 0.08, 0, 0.27, 1.3, SCHWARZ, { mat = LACK, fein = true })
		k("Wange", 0.19, 0.08, 0.46, 0, 0.56, 0.86, GUMMI, { mat = LACK, fein = true })
		s("Wangenschraube", 0.09, 0.2, 0.49, 0.86, rgb(255, 140, 50))
		for _, x in { -1, 1 } do
			r("Zweibein", 0.055, 0.85, 0.11 * x, 0.24, -1.85, STAHL, FEIN)
			k("Zweibeinfuss", 0.08, 0.08, 0.08, 0.11 * x, 0.24, -1.4, SCHWARZ, { mat = LACK, fein = true })
		end
		k("Zweibeinhalter", 0.28, 0.09, 0.12, 0, 0.28, -2.24, GUSS, FEIN)
		for _, z in { -1.15, -0.25 } do s("Schraube", 0.07, 0.256, 0.36, z, HELL) end
		abzug(0.27, -0.26, rgb(255, 140, 50))
		k("Zierstreifen", 0.256, 0.028, 0.6, 0, 0.44, -0.62, ak, { mat = NEON })
		statuslicht(-0.13, 0.33, -0.05)
		anhang("Muendung", 0, 0.58, -3.66)
		anhang("Auswurf", 0.17, 0.64, 0.05)
		repetierer = true
	elseif art == "lmg" then
		-- LMG: Kastenmagazin mit Gurt, Klappdeckel, Lochmantel um den Lauf, Tragegriff, Zweibein
		local OLIV = rgb(92, 102, 64)
		griffstueck(GUMMI)
		k("Gehaeuse", 0.3, 0.36, 1.6, 0, 0.44, -0.46, GUSS)
		k("Seitenplatte", 0.312, 0.16, 0.9, 0, 0.36, -0.2, OLIV, { mat = LACK, fein = true })
		k("Deckel", 0.28, 0.12, 0.86, 0, 0.69, -0.62, OLIV, { mat = LACK, g = "Deckel" })
		k("Deckelrippe", 0.12, 0.03, 0.8, 0, 0.765, -0.62, GUSS, { g = "Deckel", fein = true })
		k("Deckelgriff", 0.2, 0.05, 0.07, 0, 0.7, -0.17, STAHL, { g = "Deckel", fein = true })
		r("Lauf", 0.13, 1.9, 0, 0.5, -2.1, STAHL)
		r("Laufmantel", 0.26, 0.98, 0, 0.5, -1.72, GUSS)
		for i = 0, 3 do
			s("Mantelloch", 0.1, 0.264, 0.5, -1.36 - i * 0.22, SCHWARZ)
			r("Mantelring", 0.275, 0.035, 0, 0.5, -1.47 - i * 0.22, GRAU, FEIN)
		end
		r("Muendungstrichter", 0.2, 0.2, 0, 0.5, -3.06, SCHWARZ, FEIN)
		r("Muendungsring", 0.22, 0.04, 0, 0.5, -3.14, STAHL, FEIN)
		k("Kornfuss", 0.06, 0.16, 0.08, 0, 0.64, -2.36, GUSS, FEIN)
		k("Tragegriff", 0.09, 0.09, 0.5, 0.2, 0.75, -1.42, GUMMI, { mat = LACK, fein = true }) -- zur Seite geklappt: Der Blick durchs Visier bleibt frei
		for _, z in { -1.24, -1.6 } do k("Griffsteg", 0.05, 0.22, 0.05, 0.13, 0.66, z, STAHL, { rz = -0.6, fein = true }) end
		k("Magazin", 0.44, 0.5, 0.6, -0.08, 0.02, -0.66, OLIV, { mat = LACK, g = "Magazin" })
		k("Kastenrippe", 0.45, 0.05, 0.61, -0.08, 0.1, -0.66, GUMMI, { mat = LACK, g = "Magazin", fein = true })
		k("Kastenrippe", 0.45, 0.05, 0.61, -0.08, -0.12, -0.66, GUMMI, { mat = LACK, g = "Magazin", fein = true })
		k("Kastenschild", 0.02, 0.12, 0.24, -0.31, -0.01, -0.66, rgb(232, 196, 60), { mat = LACK, g = "Magazin", fein = true })
		for i = 0, 4 do
			r("Gurtpatrone", 0.07, 0.3, -0.24 + i * 0.03, 0.34 + i * 0.07, -0.66, MESSING, { g = "Magazin", fein = true })
			r("Gurtspitze", 0.045, 0.1, -0.24 + i * 0.03, 0.34 + i * 0.07, -0.85, rgb(176, 96, 58), { g = "Magazin", fein = true })
		end
		k("Verschluss", 0.03, 0.09, 0.4, 0.145, 0.54, -0.3, HELL, { g = "Verschluss", fein = true })
		k("Spannhebel", 0.16, 0.06, 0.07, 0.22, 0.52, -0.2, HELL, { g = "Verschluss", fein = true })
		k("Kolbenhals", 0.2, 0.22, 0.3, 0, 0.44, 0.46, GUSS)
		k("Kolben", 0.22, 0.42, 0.66, 0, 0.38, 0.88, OLIV, { mat = LACK })
		keil("Kolbenschraege", 0.21, 0.14, 0.62, 0, 0.1, 0.88, OLIV, { mat = LACK, rz = math.pi, fein = true })
		k("Kolbenkappe", 0.24, 0.56, 0.09, 0, 0.32, 1.25, SCHWARZ, { mat = LACK })
		for _, x in { -1, 1 } do
			r("Zweibein", 0.06, 0.9, 0.13 * x, 0.3, -1.85, STAHL, FEIN)
			k("Zweibeinfuss", 0.09, 0.09, 0.09, 0.13 * x, 0.3, -1.38, SCHWARZ, { mat = LACK, fein = true })
		end
		for _, z in { -1.16, 0.2 } do s("Niete", 0.06, 0.316, 0.52, z, HELL) end
		abzug(0.27, -0.26, STAHL)
		k("Zierstreifen", 0.306, 0.028, 0.4, 0, 0.55, -1.0, ak, { mat = NEON })
		k("Visiersockel", 0.13, 0.1, 0.3, 0, 0.67, 0.12, GUSS, FEIN)
		rotpunkt(0.72, 0.1)
		anhang("Muendung", 0, 0.5, -3.18)
		anhang("Auswurf", 0.2, 0.46, -0.5)
		laden = "gurt"
	elseif art == "rpg" then
		-- Raketenwerfer: olives Rohr, Holzverkleidung, Trichter hinten, dicker Gefechtskopf mit Warnring
		local OLIV, GRUEN = rgb(78, 92, 60), rgb(66, 100, 58)
		griffstueck(HOLZ2, HOLZM)
		r("Rohr", 0.4, 2.7, 0, 0.62, -0.2, OLIV)
		r("Holzmantel", 0.5, 0.74, 0, 0.62, 0.12, HOLZ, { mat = HOLZM })
		for _, z in { -0.27, 0.51 } do r("Band", 0.53, 0.07, 0, 0.62, z, STAHL, FEIN) end
		r("Trichter", 0.52, 0.18, 0, 0.62, 1.12, GUSS, FEIN)
		r("Trichter2", 0.66, 0.16, 0, 0.62, 1.28, GUSS)
		r("Trichterglut", 0.5, 0.02, 0, 0.62, 1.365, rgb(30, 22, 20), FEIN)
		r("Muendungsring", 0.46, 0.09, 0, 0.62, -1.5, GUSS)
		r("Band", 0.43, 0.06, 0, 0.62, -0.95, STAHL, FEIN)
		r("Raketenhals", 0.24, 0.4, 0, 0.62, -1.7, STAHL, { g = "Rakete" })
		r("Kopfkegel", 0.42, 0.14, 0, 0.62, -1.93, GRUEN, { mat = LACK, g = "Rakete", fein = true })
		r("Kopf", 0.54, 0.4, 0, 0.62, -2.18, GRUEN, { mat = LACK, g = "Rakete" })
		r("Warnring", 0.55, 0.07, 0, 0.62, -2.28, rgb(240, 196, 50), { mat = LACK, g = "Rakete" })
		r("Kopfkegel2", 0.42, 0.16, 0, 0.62, -2.44, GRUEN, { mat = LACK, g = "Rakete", fein = true })
		r("Kopfkegel3", 0.27, 0.16, 0, 0.62, -2.58, GRUEN, { mat = LACK, g = "Rakete", fein = true })
		r("Zuender", 0.13, 0.16, 0, 0.62, -2.72, MESSING, { g = "Rakete", fein = true })
		k("Vordergriff", 0.17, 0.5, 0.2, 0, 0.2, -0.78, HOLZ2, { mat = HOLZM, rx = 0.15, fein = true })
		k("Griffsockel", 0.2, 0.14, 0.9, 0, 0.38, -0.36, GUSS, FEIN)
		k("Zuendkasten", 0.15, 0.2, 0.3, 0, 0.32, 0.18, GUSS, FEIN)
		k("Visierarm", 0.05, 0.3, 0.08, -0.16, 0.92, -0.62, STAHL, { rz = 0.25, fein = true })
		k("Visierkasten", 0.16, 0.16, 0.42, -0.0, 1.0, -0.5, GUMMI, { mat = LACK, fein = true })
		k("Visierglas", 0.11, 0.1, 0.01, 0, 1.0, -0.715, ak, { mat = NEON, fein = true })
		k("Kimme", 0.13, 0.04, 0.05, 0, 1.1, -0.36, STAHL, FEIN)
		k("Korn", 0.03, 0.09, 0.03, 0, 1.12, -0.66, rgb(255, 90, 60), { mat = NEON, fein = true })
		k("Schulterpolster", 0.34, 0.12, 0.6, 0, 0.36, 0.78, GUMMI, { mat = LACK, fein = true })
		k("Riemenoese", 0.05, 0.12, 0.1, -0.22, 0.44, 0.62, STAHL, FEIN)
		k("Riemenoese", 0.05, 0.12, 0.1, -0.22, 0.44, -1.1, STAHL, FEIN)
		k("Zierstreifen", 0.412, 0.03, 0.4, 0, 0.62, -0.62, ak, { mat = NEON })
		abzug(0.33, -0.26, STAHL)
		anhang("Muendung", 0, 0.62, -1.7)
		anhang("Auswurf", 0, 0.62, 1.4)
		anhang("Ziel", 0, 1.17, -0.5):SetAttribute("Art", 3)
		laden = "rakete"
	elseif art == "jagd" then
		-- Jagdgewehr: durchgehender Nussholz-Schaft, brünierter Lauf, Messing, schlankes Fernrohr
		k("Griffstueck", 0.2, 0.34, 0.5, 0, 0.18, 0.18, HOLZ, { mat = HOLZM, rx = 0.55 })
		k("Gehaeuse", 0.24, 0.22, 1.5, 0, 0.38, -0.55, HOLZ, { mat = HOLZM })
		k("Vorderschaft", 0.22, 0.19, 1.0, 0, 0.4, -1.75, HOLZ, { mat = HOLZM })
		r("Schaftspitze", 0.21, 0.16, 0, 0.42, -2.3, SCHWARZ, { mat = LACK, fein = true })
		r("Schaftring", 0.25, 0.05, 0, 0.44, -1.9, MESSING, FEIN)
		for i = 0, 3 do k("Fischhaut", 0.23, 0.09, 0.05, 0, 0.38, -1.36 - i * 0.09, HOLZ2, { mat = HOLZM, fein = true }) end
		r("Huelse", 0.21, 1.2, 0, 0.54, -0.42, GUSS)
		r("Lauf", 0.12, 2.3, 0, 0.55, -2.1, GUSS)
		r("Laufmuendung", 0.14, 0.08, 0, 0.55, -3.24, STAHL, FEIN)
		k("Kornsockel", 0.05, 0.07, 0.22, 0, 0.63, -3.08, GUSS, FEIN)
		kugel("Perlkorn", 0.05, 0, 0.69, -3.12, MESSING, FEIN)
		fernrohr(0.8, -0.42, 0.15, 1.05, SCHWARZ, MESSING)
		r("Verschluss", 0.11, 0.34, 0, 0.56, 0.24, HELL, { g = "Verschluss", fein = true })
		k("Kammerstengel", 0.18, 0.04, 0.045, 0.18, 0.5, 0.14, HELL, { rz = -0.5, g = "Verschluss", fein = true })
		kugel("Kammerkugel", 0.11, 0.27, 0.44, 0.14, HELL, { g = "Verschluss", fein = true })
		k("Kolben", 0.2, 0.36, 0.86, 0, 0.2, 0.84, HOLZ, { mat = HOLZM, rx = 0.12 })
		k("Wange", 0.24, 0.12, 0.46, -0.01, 0.35, 0.82, HOLZ, { mat = HOLZM, rx = 0.12, fein = true })
		k("Kolbenkappe", 0.21, 0.42, 0.07, 0, 0.145, 1.3, rgb(120, 44, 34), { mat = LACK, rx = 0.12, fein = true })
		k("Kolbenring", 0.205, 0.39, 0.025, 0, 0.15, 1.24, MESSING, { rx = 0.12, fein = true })
		k("Messingplatte", 0.246, 0.09, 0.4, 0, 0.36, -0.4, MESSING, FEIN)
		k("Magazindeckel", 0.15, 0.03, 0.5, 0, 0.26, -0.6, MESSING, FEIN)
		for _, z in { -1.05, -0.12 } do s("Schraube", 0.055, 0.246, 0.36, z, MESSING) end
		k("Riemen", 0.09, 0.025, 1.5, -0.02, 0.2, -1.2, rgb(88, 54, 32), { mat = LACK, rx = -0.05, fein = true })
		abzug(0.24, -0.22, MESSING)
		r("Patrone", 0.07, 0.3, 0, 0.16, -0.36, MESSING, { g = "Patrone", fein = true })
		r("Patronenspitze", 0.05, 0.12, 0, 0.16, -0.56, rgb(176, 96, 58), { g = "Patrone", fein = true })
		k("Zierstreifen", 0.246, 0.025, 0.4, 0, 0.45, -0.8, ak, { mat = NEON })
		anhang("Muendung", 0, 0.55, -3.3)
		anhang("Auswurf", 0.15, 0.62, 0.02)
		laden, repetierer = "einzeln", true
	else
		-- Startblaster: weißer Lack, orange Platten, Energiezelle, Kühlringe um einen leuchtenden Laufkern
		local WEISS, ORANGE = rgb(222, 227, 235), rgb(255, 124, 40)
		griffstueck(GUMMI)
		k("Gehaeuse", 0.29, 0.32, 1.12, 0, 0.49, -0.34, WEISS, { mat = LACK, glanz = 0.04 })
		r("Gehaeusedach", 0.29, 1.08, 0, 0.61, -0.34, WEISS, { mat = LACK, glanz = 0.04, fein = true })
		keil("Bug", 0.28, 0.3, 0.26, 0, 0.5, -1.02, WEISS, { mat = LACK, glanz = 0.04 })
		k("Bauch", 0.24, 0.1, 0.84, 0, 0.3, -0.36, GUSS, FEIN)
		k("Seitenplatte", 0.304, 0.13, 0.46, 0, 0.44, -0.12, ORANGE, { mat = LACK, fein = true })
		k("Seitenplatte2", 0.304, 0.06, 0.3, 0, 0.58, -0.62, ORANGE, { mat = LACK, fein = true })
		for i = 0, 2 do k("Lueftung", 0.31, 0.03, 0.12, 0, 0.6 - i * 0.05, 0.08, SCHWARZ, FEIN) end
		r("Heckkappe", 0.29, 0.12, 0, 0.54, 0.27, GUSS)
		r("Hecklicht", 0.11, 0.02, 0, 0.54, 0.335, ak, { mat = NEON, fein = true })
		r("Lauf", 0.13, 0.62, 0, 0.52, -1.36, GRAU)
		r("Laufkern", 0.145, 0.3, 0, 0.52, -1.34, ak, { mat = NEON })
		for i = 0, 3 do r("Kuehlring", 0.23, 0.045, 0, 0.52, -1.2 - i * 0.1, GUSS, FEIN) end
		r("Muendungskappe", 0.21, 0.12, 0, 0.52, -1.66, ORANGE, { mat = LACK })
		r("Bohrung", 0.12, 0.02, 0, 0.52, -1.725, SCHWARZ, FEIN)
		k("Magazin", 0.2, 0.42, 0.27, 0, 0.1, -0.56, GUSS, { rx = 0.12, g = "Magazin" })
		k("Zellenlicht", 0.21, 0.2, 0.05, 0, 0.08, -0.565, ak, { mat = NEON, rx = 0.12, g = "Magazin", fein = true })
		k("Magazinfuss", 0.22, 0.05, 0.3, 0, -0.12, -0.59, ORANGE, { mat = LACK, rx = 0.12, g = "Magazin", fein = true })
		k("Verschluss", 0.14, 0.07, 0.3, 0, 0.77, 0.06, STAHL, { g = "Verschluss", fein = true })
		for i = 0, 2 do k("Schlittenrille", 0.15, 0.075, 0.02, 0, 0.77, 0.0 + i * 0.06, SCHWARZ, { g = "Verschluss", fein = true }) end
		for _, z in { -0.4, 0.14 } do s("Schraube", 0.055, 0.312, 0.44, z, HELL) end
		s("Schraube", 0.055, 0.302, 0.36, -0.78, HELL)
		abzug(0.29, -0.24, ORANGE)
		schiene(0.745, -0.8, -0.14)
		rotpunkt(0.81, -0.4)
		anhang("Muendung", 0, 0.52, -1.76)
		anhang("Auswurf", 0.17, 0.62, -0.1)
	end
	griff:SetAttribute("Laden", laden)
	griff:SetAttribute("Repetierer", repetierer)
	-- Die Patrone in der Hand sieht man nur beim Nachladen (die Ich-Sicht holt sie hervor)
	local patrone = gruppen.Patrone
	if patrone then
		for _, t in m:GetChildren() do
			if t:IsA("BasePart") and string.sub(t.Name, 1, 7) == "Patrone" and t.Name ~= "Patronenhalter" and t.Name ~= "Patronenboden" then t.Transparency = 1 end
		end
	end
end

-- Einfaches Rotpunktvisier aus fünf Teilen (für Blender-Waffen und die eigene Waffe auf „Niedrig“). punkt = Ort des roten Punkts am Griff
-- hoch: Das Visier sitzt frei über der Waffe (Raketenwerfer) und bekommt eine Stütze
function WB.visier(m: Model, griff: BasePart, punkt: Vector3, hoch: boolean?)
	for _, t in {
		if hoch then { "RotpunktFuss", Vector3.new(0.05, 0.26, 0.1), Vector3.new(0, -0.245, 0.06) } else nil,
		{ "RotpunktFuss", Vector3.new(0.16, 0.04, 0.3), Vector3.new(0, -0.105, 0.06) }, { "RotpunktPfosten", Vector3.new(0.02, 0.17, 0.06), Vector3.new(0.08, -0.01, 0) },
		{ "RotpunktPfosten", Vector3.new(0.02, 0.17, 0.06), Vector3.new(-0.08, -0.01, 0) }, { "RotpunktDach", Vector3.new(0.18, 0.02, 0.09), Vector3.new(0, 0.085, 0) },
		{ "Rotpunkt", Vector3.new(0.016, 0.016, 0.016), Vector3.zero },
	} :: { { any } } do
		local p = Instance.new("Part")
		p.Name = t[1]
		p.Size = t[2]
		local rot = t[1] == "Rotpunkt"
		p.Color = if rot then rgb(255, 60, 50) else GUMMI
		p.Material = if rot then NEON else LACK
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
		p.CFrame = griff.CFrame * CFrame.new(punkt + t[3])
		p.Parent = m
		local w = Instance.new("WeldConstraint")
		w.Part0 = griff
		w.Part1 = p
		w.Parent = p
	end
end

-- ---------- Gekaufte Aufsätze an der eigenen Waffe (nur Grafik „Hoch“, siehe Waffe.setzen) ----------
-- att = Stufe je Platz (Visier, Lauf, Magazin, Griff; 0 = Standard). Ein bis fünf Teile je Aufsatz. „Muendung“ und „Ziel“ bleiben, wo sie sind, und beim
-- Zielen ist die Öffnung des Visiers frei. Zurück kommen die Teile, die beim Zielen verblassen (Rohr des Zielfernrohrs).
local DICKE: { [string]: number } = { pistol = 0.15, deagle = 0.19, smg = 0.19, shotgun = 0.2, ak = 0.2, m4 = 0.19, sniper = 0.23, lmg = 0.25 } -- Hülse um die Mündung
-- Unterkante und Ort (z) vor der linken Hand, dazu halbe Breite: dort sitzt der Griff-Aufsatz
local VORN: { [string]: Vector3 } = {
	blaster = Vector3.new(0.115, 0.41, -1.38), pistol = Vector3.new(0.105, 0.26, -0.58), deagle = Vector3.new(0.105, 0.44, -1.0), smg = Vector3.new(0.135, 0.38, -1.25), shotgun = Vector3.new(0.075, 0.37, -1.98),
	ak = Vector3.new(0.135, 0.36, -1.66), m4 = Vector3.new(0.15, 0.48, -1.86), sniper = Vector3.new(0.12, 0.3, -1.62), lmg = Vector3.new(0.13, 0.38, -2.06),
}
function WB.aufsaetze(art: string, m: Model, griff: BasePart, att: { number }, ak: Color3): { BasePart }
	local blass: { BasePart } = {}
	local function teil(name: string, groesse: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material?, an: BasePart?): BasePart
		local p = Instance.new("Part")
		p.Name = "Aufsatz" .. name
		p.Size = groesse
		p.Color = farbe
		p.Material = mat or LACK
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
		p.CFrame = griff.CFrame * cf
		p.Parent = m
		local w = Instance.new("WeldConstraint")
		w.Part0 = an or griff
		w.Part1 = p
		w.Parent = p
		return p
	end
	-- Walze quer durch die Waffe (Trommel)
	local function quer(name: string, groesse: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material?, an: BasePart?)
		local p = teil(name, groesse, cf, farbe, mat, an) :: Part
		p.Shape = ZYL
	end
	-- Walze längs zum Lauf
	local function rohr(name: string, d: number, l: number, x: number, y: number, z: number, farbe: Color3, mat: Enum.Material?): BasePart
		local p = teil(name, Vector3.new(l, d, d), CFrame.new(x, y, z) * QUER, farbe, mat) :: Part
		p.Shape = ZYL
		return p
	end
	local function ort(name: string): Vector3?
		local a = griff:FindFirstChild(name)
		return if a and a:IsA("Attachment") then a.Position else nil
	end
	local ziel, muend = ort("Ziel"), ort("Muendung")

	-- Visier
	local s = att[1] or 0
	if ziel and s > 0 then
		local linse = m:FindFirstChild("Linse")
		if (griff:FindFirstChild("Ziel") :: Instance):GetAttribute("Art") == 2 then
			-- Die Waffe hat schon ein Fernrohr: Sonnenblende davor, mit jeder Stufe länger, dazu ein Ring in der Leuchtfarbe
			if linse and linse:IsA("BasePart") then
				local o = (griff.CFrame:Inverse() * linse.CFrame).Position
				local l = 0.1 + s * 0.08
				rohr("Blende", linse.Size.Y * 1.3, l, 0, o.Y, o.Z - l / 2, GUMMI)
				rohr("Blendenring", linse.Size.Y * 1.36, 0.025, 0, o.Y, o.Z - l + 0.04, ak, NEON)
				if s >= 2 then teil("Libelle", Vector3.new(0.05, 0.05, 0.16), CFrame.new(-linse.Size.Y * 0.62, o.Y + 0.02, o.Z + 0.42), GUSS) end
			end
		elseif s == 1 then
			for _, x in { -1, 1 } do teil("Backe", Vector3.new(0.022, 0.15, 0.17), CFrame.new(ziel + Vector3.new(0.104 * x, -0.02, 0.02)), GUSS, METALL) end
			teil("Drehknopf", Vector3.new(0.045, 0.035, 0.035), CFrame.new(ziel + Vector3.new(-0.137, -0.03, 0.03)), ak, NEON)
		else
			-- Holo: breiter Rahmen rund um das Glas
			for _, x in { -1, 1 } do teil("Rahmen", Vector3.new(0.03, 0.25, 0.2), CFrame.new(ziel + Vector3.new(0.11 * x, 0, 0.01)), GUSS, METALL) end
			teil("Rahmen", Vector3.new(0.25, 0.03, 0.2), CFrame.new(ziel + Vector3.new(0, 0.125, 0.01)), GUSS, METALL)
			if s == 2 then
				teil("Kasten", Vector3.new(0.25, 0.05, 0.36), CFrame.new(ziel + Vector3.new(0, -0.115, 0.06)), GUMMI)
				teil("Licht", Vector3.new(0.02, 0.025, 0.12), CFrame.new(ziel + Vector3.new(-0.128, -0.1, 0.06)), ak, NEON)
			else
				-- Zielfernrohr: Das Rohr verdeckt aus der Hüfte das Glas. Beim Zielen verblasst es, dann bleibt der Rahmen mit dem roten Punkt.
				table.insert(blass, rohr("Fernrohr", 0.2, 0.62, 0, ziel.Y, ziel.Z - 0.02, GUMMI))
				table.insert(blass, rohr("Glocke", 0.27, 0.2, 0, ziel.Y, ziel.Z - 0.38, GUMMI))
			end
		end
	end

	-- Lauf
	s = att[2] or 0
	if muend and s > 0 then
		local d = DICKE[art] or 0.23
		local y, z = muend.Y, muend.Z
		if s == 1 then
			rohr("Lauf", d, 0.4, 0, y, z + 0.1, GRAU, METALL) -- ragt nur ein Stück über die Mündung: Das Feuer kommt weiter von dort
			rohr("Laufring", d + 0.03, 0.05, 0, y, z - 0.06, SCHWARZ, METALL)
		elseif s == 2 then
			teil("Kompensator", Vector3.new(d + 0.02, d + 0.02, 0.26), CFrame.new(0, y, z + 0.07), GUSS, METALL)
			for i = 0, 1 do teil("Schlitz", Vector3.new(d + 0.03, d * 0.45, 0.035), CFrame.new(0, y + 0.02, z + 0.02 + i * 0.09), SCHWARZ) end
		else
			rohr("Daempfer", d + 0.05, 0.66, 0, y, z - 0.18, GUMMI)
			rohr("Daempferring", d + 0.065, 0.05, 0, y, z + 0.1, GUSS, METALL)
			rohr("Daempferring", d + 0.065, 0.05, 0, y, z - 0.44, GUSS, METALL)
		end
	end

	-- Magazin: hängt an der Gruppe „Magazin“ und geht beim Nachladen mit. Die Flinte hat keine, dort sitzt es am Rohr
	s = att[3] or 0
	if s > 0 and art == "shotgun" then
		if s == 1 then
			rohr("Rohr", 0.15, 0.3, 0, 0.44, -2.41, GUSS, METALL)
			rohr("Rohrkappe", 0.18, 0.05, 0, 0.44, -2.56, SCHWARZ)
		elseif s == 2 then
			for i = 0, 1 do rohr("Ladering", 0.19, 0.06, 0, 0.44, -1.72 - i * 0.12, if i == 0 then ak else GUSS, if i == 0 then NEON else METALL) end
		else
			quer("Trommel", Vector3.new(0.24, 0.42, 0.42), CFrame.new(0, 0.13, -0.6), GUSS, METALL)
			quer("Trommeldeckel", Vector3.new(0.27, 0.24, 0.24), CFrame.new(0, 0.13, -0.6), GUMMI)
		end
	elseif s > 0 then
		local stamm: BasePart? = nil
		for _, t in m:GetChildren() do
			local g = t:FindFirstChild("Gelenk")
			if t:IsA("BasePart") and g and g:GetAttribute("Gruppe") == "Magazin" then stamm = t end
		end
		local fuss = m:FindFirstChild("Magazinfuss") or stamm
		if stamm and fuss and fuss:IsA("BasePart") then
			local cf, g = griff.CFrame:Inverse() * fuss.CFrame, fuss.Size
			local unten = -g.Y / 2
			if s == 1 then
				teil("Magazin", Vector3.new(g.X * 0.9, 0.17, g.Z * 0.9), cf * CFrame.new(0, unten - 0.085, 0), GUSS, METALL, stamm)
				teil("Magazinfuss", Vector3.new(g.X * 1.04, 0.045, g.Z), cf * CFrame.new(0, unten - 0.19, 0), GUMMI, nil, stamm)
			elseif s == 2 then
				-- Lasche zum Herausreißen
				for _, x in { -1, 1 } do teil("Lasche", Vector3.new(0.025, 0.13, 0.09), cf * CFrame.new(x * g.X * 0.36, unten - 0.065, 0), GUMMI, nil, stamm) end
				teil("Lasche", Vector3.new(g.X * 0.72 + 0.025, 0.03, 0.09), cf * CFrame.new(0, unten - 0.14, 0), ak, NEON, stamm)
			else
				quer("Trommel", Vector3.new(math.max(0.22, g.X * 0.95), 0.5, 0.5), cf * CFrame.new(0, unten - 0.12, 0), GUSS, METALL, stamm)
				quer("Trommeldeckel", Vector3.new(math.max(0.25, g.X * 1.05), 0.28, 0.28), cf * CFrame.new(0, unten - 0.12, 0), GUMMI, nil, stamm)
			end
		end
	end

	-- Griff
	s = att[4] or 0
	local v = VORN[art]
	if v and s > 0 then
		local kurz = if art == "pistol" or art == "deagle" then 0.6 else 1
		if s == 1 then
			teil("Vordergriff", Vector3.new(0.11, 0.34 * kurz, 0.13), CFrame.new(0, v.Y - 0.17 * kurz, v.Z), GUMMI)
			teil("Griffkappe", Vector3.new(0.13, 0.035, 0.15), CFrame.new(0, v.Y - 0.34 * kurz, v.Z), GUSS, METALL)
		elseif s == 2 then
			-- Laser links am Vorderschaft: dort sieht man ihn aus der Ich-Sicht
			teil("Laser", Vector3.new(0.08, 0.09, 0.24), CFrame.new(-v.X - 0.04, v.Y + 0.1, v.Z), GUMMI)
			teil("Laserlicht", Vector3.new(0.035, 0.035, 0.02), CFrame.new(-v.X - 0.04, v.Y + 0.1, v.Z - 0.125), rgb(255, 60, 50), NEON)
			teil("Laserlicht", Vector3.new(0.03, 0.02, 0.05), CFrame.new(-v.X - 0.04, v.Y + 0.15, v.Z + 0.06), rgb(255, 60, 50), NEON)
		else
			-- Leichtgriff: schräge Strebe mit offenem Dreieck
			teil("Strebe", Vector3.new(0.07, 0.05, 0.34 * kurz), CFrame.new(0, v.Y - 0.1 * kurz, v.Z) * CFrame.Angles(-0.6, 0, 0), HELL, METALL)
			teil("Strebe", Vector3.new(0.07, 0.2 * kurz, 0.05), CFrame.new(0, v.Y - 0.1 * kurz, v.Z + 0.14 * kurz), HELL, METALL)
		end
	end
	return blass
end

-- ---------- Blender-Waffe: Anhänge und Rotpunktvisier ----------
-- md = Maße aus ModellDaten. Das Modell selbst steht schon am Griff; bewegliche Gruppen hat es nicht (die Ich-Sicht bewegt dann die ganze Waffe).
function WB.blender(art: string, m: Model, griff: BasePart, md: any, einfach: boolean?)
	local function anhang(name: string, pos: Vector3): Attachment
		local a = Instance.new("Attachment")
		a.Name = name
		a.Position = pos
		a.Parent = griff
		return a
	end
	local g = md.griff
	local oben, hinten = md.m[2] - g[2] + md.g[2] / 2, md.m[3] - g[3] + md.g[3] / 2
	anhang("Muendung", Vector3.new(md.muz[1] - g[1], md.muz[2] - g[2], md.muz[3] - g[3]))
	anhang("Auswurf", Vector3.new(0.15, md.muz[2] - g[2] + 0.05, -0.3))
	griff:SetAttribute("Laden", if art == "rpg" then "rakete" elseif art == "shotgun" or art == "jagd" then "einzeln" elseif art == "lmg" then "gurt" else "mag")
	griff:SetAttribute("Repetierer", art == "shotgun" or art == "sniper" or art == "jagd")
	if art == "sniper" or art == "jagd" then
		anhang("Ziel", Vector3.new(0, oben + 0.1, hinten - 0.5)):SetAttribute("Art", 2)
	elseif art == "rpg" then
		anhang("Ziel", Vector3.new(0, 1.06, -0.62)):SetAttribute("Art", 3)
	else
		local P = Vector3.new(0, oben, hinten - md.g[3] * 0.4)
		if not einfach then
			WB.visier(m, griff, P + Vector3.new(0, 0.125, -0.06))
		end
		anhang("Ziel", P + Vector3.new(0, 0.125, -0.06)):SetAttribute("Art", 1)
	end
end

-- ---------- Roboterarme der Ich-Sicht ----------
local WEG: { [string]: boolean } = { -- fallen auf „Niedrig“ weg
	Fingerkuppe = true, Knoechel = true, Handruecken = true, Gelenk = true, Armring = true, Rippe = true, Schalenrand = true, Plattenkante = true, Plattenschraube = true, Kolben = true, Kolbenstange = true,
}
local HELLER: { [string]: boolean } = { Plattenkante = true, Schalenrand = true } -- Skinfarbe, ein Viertel heller
-- Die Hände sind die Gruppen „HandL“ (greift beim Nachladen zum Magazin) und „HandR“ (zieht den Verschluss durch). haut = Farbe des eigenen Skins.
-- Ein einzelner Arm (seite: 1 rechts, −1 links) · hand = Mitte der Hand gegen den Griff, rueck = von dort zum Ellbogen. Den linken allein braucht der Granatenwurf (Wurfhand.luau)
function WB.arm(m: Model, griff: BasePart, seite: number, hand: Vector3, rueck: Vector3, haut: Color3, gelenk: Color3, ak: Color3, einfach: boolean?)
	local hell = haut:Lerp(Color3.new(1, 1, 1), 0.25)
	do
		local basis: BasePart? = nil
		local function teil(name: string, groesse: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material, form: Enum.PartType?, ei: boolean?)
			if einfach and WEG[name] then return end
			local p = Instance.new("Part")
			p.Name = (if seite < 0 then "L" else "R") .. name
			p.Shape = form or Enum.PartType.Block
			p.Size = groesse
			p.Color = farbe
			p.Material = mat
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Massless = true
			if ei then -- rundum gewölbt statt eckig
				local n = Instance.new("SpecialMesh")
				n.MeshType = Enum.MeshType.Sphere
				n.Parent = p
			end
			if farbe == haut then p:SetAttribute("Haut", 1) elseif HELLER[name] then p:SetAttribute("Haut", 2) end
			p.CFrame = griff.CFrame * cf
			p.Parent = m
			if basis == nil then
				basis = p
				local w = Instance.new("Weld")
				w.Name = "Gelenk"
				w.Part0 = griff
				w.Part1 = p
				w.C0 = cf
				w:SetAttribute("Gruppe", if seite < 0 then "HandL" else "HandR")
				w.Parent = p
			else
				local w = Instance.new("WeldConstraint")
				w.Part0 = basis or griff
				w.Part1 = p
				w.Parent = p
			end
		end
		local HOCHKANT = CFrame.Angles(0, 0, math.pi / 2) -- Walze steht senkrecht
		if seite > 0 then
			-- rechte Hand umschließt den Griff: gewölbter Handrücken hinten, die Finger laufen rechts entlang und vorn herum, der Daumen liegt links
			teil("Hand", Vector3.new(0.35, 0.54, 0.3), CFrame.new(hand + Vector3.new(0.035, 0, 0.19)) * CFrame.Angles(-0.24, 0, 0), haut, LACK, nil, true)
			teil("Handruecken", Vector3.new(0.17, 0.26, 0.08), CFrame.new(hand + Vector3.new(0.045, 0.03, 0.325)) * CFrame.Angles(-0.24, 0, 0), gelenk, METALL)
			for i = 0, 2 do
				local y, vor = 0.1 - i * 0.125, i * 0.03
				teil("Knoechel", Vector3.new(0.13, 0.13, 0.13), CFrame.new(hand + Vector3.new(0.165, y, 0.1 + vor)), haut, LACK, KUGEL)
				teil("Finger", Vector3.new(0.27, 0.105, 0.105), CFrame.new(hand + Vector3.new(0.16, y, -0.04 + vor)) * QUER, gelenk, METALL, ZYL)
				teil("Fingerkuppe", Vector3.new(0.3, 0.115, 0.115), CFrame.new(hand + Vector3.new(0.02, y, -0.175 + vor)), haut, LACK, ZYL)
			end
			teil("Daumen", Vector3.new(0.34, 0.12, 0.12), CFrame.new(hand + Vector3.new(-0.14, 0.2, 0.08)) * CFrame.Angles(0.1, -0.15, 0) * QUER, haut, LACK, ZYL)
			teil("Knoechel", Vector3.new(0.12, 0.12, 0.12), CFrame.new(hand + Vector3.new(-0.115, 0.217, -0.088)), haut, LACK, KUGEL)
		else
			-- linke Hand trägt den Vorderschaft von unten: gewölbte Handfläche, drei Finger rechts und der Daumen links hoch, die Kuppen neigen sich zur Waffe
			teil("Hand", Vector3.new(0.42, 0.24, 0.54), CFrame.new(hand + Vector3.new(-0.02, -0.08, 0.01)), haut, LACK, nil, true)
			teil("Handruecken", Vector3.new(0.22, 0.06, 0.3), CFrame.new(hand + Vector3.new(-0.02, -0.185, 0)), gelenk, METALL)
			for i = 0, 2 do
				local vor = -0.14 + i * 0.13
				teil("Finger", Vector3.new(0.2, 0.1, 0.1), CFrame.new(hand + Vector3.new(0.175, 0.02, vor)) * CFrame.Angles(0, 0, 0.12) * HOCHKANT, gelenk, METALL, ZYL)
				teil("Fingerkuppe", Vector3.new(0.13, 0.11, 0.11), CFrame.new(hand + Vector3.new(0.155, 0.16, vor)) * CFrame.Angles(0, 0, 0.42) * HOCHKANT, haut, LACK, ZYL)
			end
			teil("Daumen", Vector3.new(0.22, 0.125, 0.125), CFrame.new(hand + Vector3.new(-0.195, 0.03, 0.07)) * CFrame.Angles(0, 0, -0.14) * HOCHKANT, haut, LACK, ZYL)
			teil("Knoechel", Vector3.new(0.13, 0.13, 0.13), CFrame.new(hand + Vector3.new(-0.18, 0.15, 0.07)), haut, LACK, KUGEL)
		end
		-- Unterarm: Gelenkkugel, Leuchtring, Kühlrippen, runde Panzerschale in Skinfarbe mit Deckplatte und Leuchtlinie, daneben ein Kolben
		local start = hand + (if seite > 0 then Vector3.new(0.05, -0.06, 0.3) else Vector3.new(-0.05, -0.12, 0.2))
		local zu = start + rueck
		local L = rueck.Magnitude
		local richt = CFrame.lookAt(start, zu) -- −Z zeigt zum Ellbogen
		local function ring(name: string, wo: number, lang: number, dick: number, farbe: Color3, mat: Enum.Material)
			teil(name, Vector3.new(lang, dick, dick), richt * CFrame.new(0, 0, -wo) * QUER, farbe, mat, ZYL)
		end
		teil("Gelenk", Vector3.new(0.28, 0.28, 0.28), richt, gelenk, METALL, KUGEL)
		ring("Manschette", 0.19, 0.045, 0.31, ak, NEON)
		ring("Arm", L / 2, L, 0.23, gelenk, METALL)
		ring("Armring", 0.27, 0.11, 0.35, haut, LACK)
		for i = 0, 2 do ring("Rippe", 0.385 + i * 0.07, 0.035, 0.29, STAHL, METALL) end
		ring("Armschale", L * 0.36 + L * 0.29, L * 0.58, 0.4, haut, LACK)
		ring("Schalenrand", L * 0.36, 0.06, 0.435, hell, LACK)
		ring("Schalenrand", L * 0.66, 0.05, 0.425, hell, LACK)
		teil("Armplatte", Vector3.new(0.23, 0.08, L * 0.4), richt * CFrame.new(0, 0.2, -L * 0.6), haut, LACK)
		teil("Plattenkante", Vector3.new(0.27, 0.05, 0.07), richt * CFrame.new(0, 0.225, -L * 0.4), hell, LACK)
		teil("Leuchtlinie", Vector3.new(0.032, 0.03, L * 0.2), richt * CFrame.new(0, 0.24, -L * 0.56), ak, NEON)
		for _, s in { -1, 1 } do teil("Plattenschraube", Vector3.new(0.03, 0.07, 0.07), richt * CFrame.new(s * 0.075, 0.242, -L * 0.75) * HOCHKANT, HELL, METALL, ZYL) end
		teil("Kolbenstange", Vector3.new(L * 0.3, 0.05, 0.05), richt * CFrame.new(-0.2 * seite, -0.1, -L * 0.24) * QUER, HELL, METALL, ZYL)
		teil("Kolben", Vector3.new(L * 0.3, 0.1, 0.1), richt * CFrame.new(-0.2 * seite, -0.1, -L * 0.52) * QUER, gelenk, METALL, ZYL)
	end
end
function WB.arme(art: string, m: Model, griff: BasePart, haut: Color3, gelenk: Color3, ak: Color3, einfach: boolean?)
	WB.arm(m, griff, 1, Vector3.new(0, -0.03, 0.05), Vector3.new(0.45, -0.85, 1.5), haut, gelenk, ak, einfach)
	WB.arm(m, griff, -1, LINKS[art] or LINKS.blaster, Vector3.new(-0.62, -0.95, 1.55), haut, gelenk, ak, einfach)
end

return WB
