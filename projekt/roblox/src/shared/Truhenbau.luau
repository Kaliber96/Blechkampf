--!strict
-- Baut die Truhen aus Teilen: für den Öffnungsfilm, für die Kleinbilder im Menü und für die Schaustücke der Lobby – überall dieselbe Truhe, nur
-- verschieden fein. Farben, Zeiten und Teilchen stehen in Truhen.luau; hier steht nur die Form.
-- Maße in Studs: Die Truhe steht auf y = 0, vorn ist +z. Zu ist sie etwa 4,9 breit, 3,6 tief und 3,5 hoch (ohne den Kristall oben).
-- Neue Truhe: eine Funktion in MODELL und ein Eintrag in Truhen.luau.
local Truhen = require(script.Parent.Truhen)
local TB = {}

local V, CF, W = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local sin, cos, PI = math.sin, math.cos, math.pi
local rgb = Color3.fromRGB
local WEISS, SCHWARZ = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local STEHT = W(0, 0, PI / 2) -- Walze mit senkrechter Achse
local VORN = W(0, PI / 2, 0) -- Walze mit Achse nach vorn

-- gruppe: k Körper, d Deckel, s Schloss, l und r die beiden Riegel. glut: so stark leuchtet das Teil mit (0 = gar nicht; über 1,1 = Fuge,
-- Schlüsselloch und Inneres: sie nehmen im Film die Farbe der Seltenheit an)
-- aussen: sieht man nicht mehr, sobald der Deckel offen ist (Truhe.entlasten nimmt es weg)
export type Stueck = { teil: Part, ort: CFrame, gruppe: string, glut: number, farbe: Color3, aussen: boolean }
-- auf: 0 = zu, 1 = ganz offen (mehr = Überschwung); riegel: 0 = vor, 1 = zurückgezogen; schloss: Lage des Schlosses gegenüber seinem Platz
export type Lage = { auf: number?, riegel: number?, schloss: CFrame? }
-- fein: 0 = Kleinbild, 1 = Niedrig und Lobby, 2 = Mittel, 3 = Hoch; innen: mit Schatz und Futter (nur, wo sie aufgeht)
-- mass: Größe (1 = wie oben; andere Größen nur für Schaustücke, die sich nicht öffnen)
-- vorn: nur die Vorderseite genau (die Kamera des Films sieht die Rückseite nie)
export type Wahl = { fein: number, innen: boolean?, gesperrt: boolean?, vorn: boolean?, mass: number? }
export type Truhe = { modell: Model, stuecke: { Stueck }, stell: (CFrame, Lage?) -> (), leuchten: (number, Color3?, number?) -> (), entlasten: () -> (), anzahl: number }

-- ---------- Baukasten ----------
local function baukasten(modell: Model, wahl: Wahl)
	local b = { stuecke = {} :: { Stueck }, gruppe = "k", aussen = false, fein = wahl.fein }
	local grau = wahl.gesperrt == true
	local mass = wahl.mass or 1
	-- Gesperrt: Alle Farben verlieren ihre Kraft, und nichts leuchtet mehr
	local function ton(f: Color3, neon: boolean): Color3
		if not grau then return f end
		local h = f.R * 0.3 + f.G * 0.59 + f.B * 0.11
		return Color3.new(h, h, h):Lerp(f, if neon then 0.34 else 0.12):Lerp(rgb(96, 100, 116), if neon then 0.4 else 0.3)
	end
	function b.t(form: Enum.PartType?, g: Vector3, ort: CFrame, f: Color3, mat: Enum.Material?, glut: number?): Part
		if mass ~= 1 then g, ort = g * mass, CF(ort.Position * mass) * ort.Rotation end
		local p = Instance.new("Part")
		local neon = mat == M.Neon
		p.Name = "Truhe"
		if form then p.Shape = form end
		p.Size = g
		p.Color = ton(f, neon)
		p.Material = if grau and neon then M.SmoothPlastic else mat or M.SmoothPlastic
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CastShadow = not neon and g.X * g.Y * g.Z > 0.05
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.CFrame = ort
		p.Parent = modell
		table.insert(b.stuecke, { teil = p, ort = ort, gruppe = b.gruppe, glut = if grau then 0 elseif neon then glut or 1 else 0, farbe = p.Color, aussen = b.aussen })
		return p
	end
	function b.q(x: number, y: number, z: number, ort: CFrame, f: Color3, mat: Enum.Material?, glut: number?): Part return b.t(nil, V(x, y, z), ort, f, mat, glut) end
	-- Walze: Länge, Halbmesser; ihre Achse ist x (STEHT und VORN drehen sie)
	function b.z(l: number, r: number, ort: CFrame, f: Color3, mat: Enum.Material?, glut: number?): Part return b.t(Enum.PartType.Cylinder, V(l, r * 2, r * 2), ort, f, mat, glut) end
	function b.kugel(r: number, ort: CFrame, f: Color3, mat: Enum.Material?, glut: number?): Part return b.t(Enum.PartType.Ball, V(r * 2, r * 2, r * 2), ort, f, mat, glut) end
	function b.ei(x: number, y: number, z: number, ort: CFrame, f: Color3, mat: Enum.Material?): Part
		local p = b.t(nil, V(x, y, z), ort, f, mat)
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
		return p
	end
	-- Platte mit abgeschrägten senkrechten Kanten; c = Ort der Mitte, f = Breite der Schräge
	function b.platte(x: number, y: number, z: number, s: number, c: CFrame, f: Color3, mat: Enum.Material?, glut: number?)
		b.q(x - 2 * s, y, z, c, f, mat, glut)
		b.q(x, y, z - 2 * s, c, f, mat, glut)
		local k = s * math.sqrt(2)
		for _, i in { -1, 1 } do
			for _, j in if wahl.vorn and b.fein > 0 then { 1 } else { -1, 1 } do b.q(k, y, k, c * CF(i * (x / 2 - s), 0, j * (z / 2 - s)) * W(0, PI / 4, 0), f, mat, glut) end
		end
	end
	-- Schild mit eingezogenen Ecken (steht senkrecht, Vorderseite +z)
	function b.schild(x: number, y: number, dick: number, s: number, c: CFrame, f: Color3, mat: Enum.Material?)
		b.q(x - 2 * s, y, dick, c, f, mat)
		b.q(x, y - 2 * s, dick * 0.98, c, f, mat)
	end
	-- Achteckiger Pfosten (rund = einfache Walze)
	function b.pfosten(r: number, h: number, c: CFrame, f: Color3, mat: Enum.Material?, rund: boolean?)
		if b.fein < 2 or rund then
			b.z(h, r * 0.97, c * STEHT, f, mat)
			return
		end
		local lang, kurz = 2 * r * cos(PI / 8), 2 * r * sin(PI / 8)
		for i = 0, 3 do b.q(lang, h, kurz, c * W(0, i * PI / 4, 0), f, mat) end
	end
	-- Vierseitige Pyramide aus vier Eckkeilen, Spitze nach +y; jede Fläche hat ihren eigenen Ton: So wirkt sie auch leuchtend geschliffen
	function b.spitze(x: number, h: number, z: number, c: CFrame, toene: { Color3 }, mat: Enum.Material?, glut: number?)
		for i = 0, 3 do
			local gerade = i % 2 == 0
			b.t(Enum.PartType.CornerWedge, V((if gerade then x else z) / 2, h, (if gerade then z else x) / 2), c * W(0, i * PI / 2, 0) * CF(-(if gerade then x else z) / 4, h / 2, (if gerade then z else x) / 4), toene[i % #toene + 1], mat, glut)
		end
	end
	-- Geschliffener Kristall: vierkantiger Schaft, eine Kante zeigt nach vorn, dunkle und helle Seite; Fuß bei c, wächst nach +y
	function b.kristall(h: number, r: number, c: CFrame, toene: { Color3 }, glut: number?)
		local kante = r * math.sqrt(2)
		local schaft = h * 0.56
		local u = c * W(0, PI / 4, 0)
		if b.fein == 0 then
			b.q(kante, schaft, kante, u * CF(0, schaft / 2, 0), toene[2], M.Neon, glut)
		else
			-- zwei dreieckige Säulen, Rücken an Rücken an der Querkante
			for i = 0, 1 do b.t(Enum.PartType.Wedge, V(schaft, kante, kante), u * W(0, i * PI, 0) * CF(0, schaft / 2, 0) * W(0, 0, PI / 2), toene[2 + i], M.Neon, glut) end
		end
		b.spitze(kante, h - schaft, kante, u * CF(0, schaft, 0), toene, M.Neon, glut)
	end
	-- Linie aus kurzen Stücken durch die Punkte (auf der Fläche z = konstant): Jedes Stück reicht bis in die Ecke, darum bleibt keine Lücke
	function b.gravur(punkte: { Vector3 }, breit: number, schmal: number, tief: number, f: Color3, glut: number?)
		for i = 1, #punkte - 1 do
			local p, q = punkte[i], punkte[i + 1]
			local d = q - p
			local dick = breit + (schmal - breit) * (i - 1) / math.max(1, #punkte - 2)
			b.q(d.Magnitude + dick * 0.55, dick, tief, CF((p + q) / 2) * W(0, 0, math.atan2(d.Y, d.X)), f, M.Neon, glut)
		end
	end
	return b
end
type Bau = typeof(baukasten(nil :: any, nil :: any))

-- Umriss des Deckels von vorn nach hinten: { z, y }; aus = um so viel nach außen versetzt
local function umriss(profil: { { number } }, aus: number): { Vector3 }
	local l: { Vector3 } = {}
	for i, p in profil do
		local vor, nach = profil[i - 1], profil[i + 1]
		local function normale(a: { number }, b: { number }): Vector3
			local dz, dy = b[1] - a[1], b[2] - a[2]
			local n = math.sqrt(dz * dz + dy * dy)
			return V(0, -dz / n, dy / n)
		end
		local n1 = if vor then normale(vor, p) else normale(p, nach)
		local n2 = if nach then normale(p, nach) else n1
		local m = n1 + n2
		m = m / m.Magnitude
		table.insert(l, V(0, p[2], p[1]) + m * (aus / m:Dot(n1)))
	end
	return l
end
-- Band über den Deckel: für jede Fläche eine Leiste; sie stoßen außen genau aneinander
local function band(b: Bau, x: number, breit: number, y0: number, profil: { { number } }, aus: number, dick: number, f: Color3, mat: Enum.Material?, von: number?, bis: number?, glut: number?)
	local l = umriss(profil, aus)
	for i = von or 1, bis or #l - 1 do
		local p, q = l[i], l[i + 1]
		local d = q - p
		b.q(breit, dick, d.Magnitude, CF(x, y0, 0) * CF((p + q) / 2) * W(math.atan2(d.Y, -d.Z), 0, 0) * CF(0, -dick / 2, 0), f, mat, glut)
	end
end

local MODELL: { [string]: (Bau, Truhen.Stufe, Wahl) -> () } = {}

-- ---------- Episch: dunkles Pflaumenholz, violetter Stahl, geschliffene Kristalle ----------
local DECKEL = { { 1.42, 0 }, { 1.42, 0.3 }, { 1.02, 0.82 }, { 0.42, 1.08 }, { -0.42, 1.08 }, { -1.02, 0.82 }, { -1.42, 0.3 }, { -1.42, 0 } }
local Y1 = 2.42 -- hier beginnt die Wölbung des Deckels
TB.SCHARNIER = V(0, 2.24, -1.5)

function MODELL.episch(b: Bau, st: Truhen.Stufe, wahl: Wahl)
	local fein, innen = b.fein, wahl.innen == true
	local C = st.farben
	local L, LH, LT = C.licht, C.hell, C.tief
	local KRI = { LH, L, LT, L }
	local STEIN, STAHL, STAHL2, SILBER, HELL, MESSING, SAMT = C.stein, C.stahl, C.stahl2, C.silber, C.blank, C.messing, C.samt
	local klein = fein == 0
	-- im Kleinbild kräftigeres Holz: Auf dunklem Grund soll man sie auch 48 Bildpunkte klein sofort erkennen
	local HOLZ, HOLZ2 = if klein then C.holz:Lerp(L, 0.3) else C.holz, if klein then C.holz2:Lerp(L, 0.36) else C.holz2
	-- Sockel aus Stein mit Stahlrand
	if fein >= 2 then b.platte(4.9, 0.36, 3.6, 0.5, CF(0, 0.18, 0), STEIN, M.Slate) else b.q(4.8, 0.36, 3.5, CF(0, 0.18, 0), STEIN, M.Slate) end
	if fein >= 2 then b.platte(4.62, 0.14, 3.32, 0.46, CF(0, 0.43, 0), SILBER, M.Metal) else b.q(4.5, 0.14, 3.25, CF(0, 0.43, 0), SILBER, M.Metal) end
	-- Körper: Holz, unten eine leuchtende Fuge
	b.q(4.08, 0.07, 2.78, CF(0, 0.535, 0), L, M.Neon, 0.7)
	b.q(3.9, 1.2, 2.6, CF(0, 1.16, 0), HOLZ, M.WoodPlanks)
	-- oberer Rahmen aus Stahl (oben offen, wenn sie aufgehen kann), darauf die leuchtende Fuge zum Deckel
	if not innen then
		b.q(3.98, 0.46, 2.72, CF(0, 1.97, 0), STAHL2, M.Metal)
		b.q(4.04, 0.07, 2.78, CF(0, 2.2, 0), L, M.Neon)
	end
	for _, s in if innen then { -1, 1 } else {} do
		b.q(3.96, 0.46, 0.26, CF(0, 1.97, s * 1.23), STAHL2, M.Metal)
		b.q(0.26, 0.46, 2.6, CF(s * 1.86, 1.97, 0), STAHL2, M.Metal)
		b.q(4.02, 0.07, 0.2, CF(0, 2.2, s * 1.29), L, M.Neon, 1.2)
		b.q(0.2, 0.07, 2.6, CF(s * 1.92, 2.2, 0), L, M.Neon, 1.2)
	end
	-- Pfosten mit Kragen an allen vier Ecken
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local c = CF(x * 1.94, 1.33, z * 1.28)
			b.pfosten(if klein then 0.4 else 0.35, 1.7, c, SILBER, M.Metal, z < 0)
			if not klein and not (wahl.vorn and z < 0) then
				b.z(0.17, 0.42, c * CF(0, -0.68, 0) * STEHT, HELL, M.Metal)
				b.z(0.17, 0.42, c * CF(0, 0.76, 0) * STEHT, HELL, M.Metal)
			end
			if fein >= 3 and z > 0 then
				b.z(0.06, 0.375, c * CF(0, -0.42, 0) * STEHT, L, M.Neon, 0.8)
				b.z(0.06, 0.375, c * CF(0, 0.5, 0) * STEHT, L, M.Neon, 0.8)
				b.kugel(0.075, c * CF(0, -0.1, 0.34), MESSING, M.Metal)
				b.kugel(0.075, c * CF(0, 0.22, 0.34), MESSING, M.Metal)
			end
		end
	end
	-- Vorderseite: zwei Schilde mit glühender Ranke
	for _, s in { -1, 1 } do
		local c = CF(s * 1.02, 1.17, 1.37)
		if klein then
			b.q(0.95, 0.9, 0.1, c, STAHL, M.Metal)
			-- Ranke aus vier Stücken und Stein: Auf „Niedrig“ fällt in der Lobby die Tafel weg, die Ranke steht dann allein auf dem Holz
			local ecken: { Vector3 } = {}
			for i = 0, 4 do
				local w, r = -2.2 + i * 1.35, 0.38 - 0.03 * i
				table.insert(ecken, (c * CF(s * cos(w) * r, sin(w) * r, 0.06)).Position)
			end
			b.gravur(ecken, 0.1, 0.07, 0.05, L)
			b.kugel(0.13, c * CF(0, 0, 0.04), LH, M.Neon)
			continue
		end
		b.schild(1.14, 1.04, 0.08, 0.13, c, SILBER, M.Metal)
		b.schild(1.02, 0.92, 0.12, 0.12, c, STAHL, M.Metal)
		if fein >= 2 then
			for _, i in { -1, 1 } do
				for _, j in { -1, 1 } do
					if fein >= 3 or i * s > 0 then b.kugel(0.06, c * CF(i * 0.51, j * 0.46, 0.02), MESSING, M.Metal) end
				end
			end
			-- Ranke: läuft als Spirale in die Mitte, darin ein runder Stein
			local punkte: { Vector3 } = {}
			local n = 9
			for i = 0, n do
				local u = i / n
				local w = -2.2 + u * 7.6
				local r = 0.42 - 0.25 * u
				table.insert(punkte, (c * CF(s * (cos(w) * r * 1.08), sin(w) * r * 0.92, 0.065)).Position)
			end
			b.gravur(punkte, 0.075, 0.045, 0.04, L)
			b.kugel(0.13, c * CF(0, 0, 0.03), LH, M.Neon)
		else
			-- auf „Niedrig“ dieselbe Ranke aus fünf Stücken
			local punkte: { Vector3 } = {}
			for i = 0, 5 do
				local w, r = -2.2 + i * 1.12, 0.41 - 0.035 * i
				table.insert(punkte, (c * CF(s * (cos(w) * r * 1.08), sin(w) * r * 0.92, 0.065)).Position)
			end
			b.gravur(punkte, 0.085, 0.06, 0.04, L)
			b.kugel(0.13, c * CF(0, 0, 0.03), LH, M.Neon)
		end
	end
	-- Seiten: Tragegriffe
	b.aussen = true
	if fein >= 2 then
		for _, s in { -1, 1 } do
			local c = CF(s * 1.96, 1.2, 0) * W(0, s * PI / 2, 0)
			b.schild(1.1, 0.66, 0.08, 0.1, c, STAHL2, M.Metal)
			for _, i in { -1, 1 } do b.q(0.16, 0.2, 0.3, c * CF(i * 0.36, 0.08, 0.14), HELL, M.Metal) end
			b.z(0.86, 0.075, c * CF(0, 0.08, 0.27), SILBER, M.Metal)
		end
	end
	b.aussen = false
	-- Rückseite: zwei Scharniere und ein Flicken mit Nieten – anders als vorn
	if fein >= 1 and not wahl.vorn then
		for _, s in { -1, 1 } do
			b.q(0.42, 0.95, 0.09, CF(s * 1.02, 1.68, -1.38), SILBER, M.Metal)
			if fein >= 2 then
				b.kugel(0.07, CF(s * 1.02, 1.4, -1.43), MESSING, M.Metal)
				b.kugel(0.07, CF(s * 1.02, 1.8, -1.43), MESSING, M.Metal)
				b.z(0.2, 0.13, CF(TB.SCHARNIER + V(s * 1.02, 0, 0)), HELL, M.Metal)
			end
		end
		if fein >= 3 then
			b.schild(0.86, 0.62, 0.08, 0.08, CF(0, 1.02, -1.33), STAHL2, M.Metal)
			b.z(0.12, 0.2, CF(0, 1.02, -1.33) * VORN, L, M.Neon, 0.6)
			b.z(0.14, 0.15, CF(0, 1.02, -1.33) * VORN, STAHL, M.Metal)
		end
	end
	-- Kristalle an den Ecken
	for _, x in { -1, 1 } do
		for _, z in if klein or (wahl.vorn and fein >= 3) then { 1 } else { -1, 1 } do
			local c = CF(x * 2.14, 1.62, z * 1.46)
			local gross = if klein then 1.35 else 1
			b.kristall((if z > 0 then 1.12 else 0.95) * gross, 0.24 * gross, c * W(z * 0.26, 0, -x * 0.34), KRI)
			if z > 0 and fein >= 2 then b.kristall(0.68, 0.155, c * CF(x * 0.03, -0.05, 0) * W(z * 0.18, 0, -x * 0.98), KRI, 0.8) end
		end
	end
	-- Schatz und Glut im Inneren
	if innen then
		b.q(3.5, 0.06, 2.2, CF(0, 1.79, 0), LH, M.Neon, 1.2)
		b.ei(3.3, 0.96, 2.05, CF(0, 1.84, 0), C.schatz, M.Metal)
		local GOLD = st.gold
		for i = 0, ({ 4, 7, 8 })[fein] or 4 do
			local w, r = i * 2.4, 0.2 + 0.72 * math.sqrt((i + 0.5) / 16)
			local x, z = cos(w) * r, sin(w) * r
			local y = math.sqrt(math.max(0.05, 1 - x * x * 0.9 - z * z * 0.9))
			b.z(0.07, 0.21, CF(x * 1.55, 1.86 + y * 0.46, z * 0.95) * W(z * 0.75, 0, -x * 0.75) * STEHT, GOLD[i % #GOLD + 1], M.Metal)
		end
		for i = 1, if fein >= 3 and not wahl.vorn then 2 elseif fein >= 2 then 1 else 0 do
			local s = if i == 1 then 1 else -1
			local c = CF(s * 0.98, 2.42, -0.28 * s) * W(-0.75, s * 0.4, s * 0.3)
			b.z(0.13, 0.33, c * VORN, SILBER, M.Metal)
			for k = 0, 3 do b.q(0.86, 0.15, 0.11, c * W(0, 0, k * PI / 4), HELL, M.Metal) end
			b.z(0.16, 0.13, c * VORN, STAHL, M.Metal)
		end
		for i, p in { V(-0.3, 2.36, 0.42), V(0.55, 2.34, 0.36) } do
			if fein >= 2 then b.spitze(0.4, 0.3, 0.4, CF(p) * W(0.5, i, 0.2), if i == 2 then { rgb(150, 235, 255), rgb(70, 190, 255), rgb(30, 120, 220), rgb(70, 190, 255) } else KRI, M.Neon, 0.6) end
		end
	end

	-- Schloss: ein Zahnrad aus Stahl mit leuchtendem Schlüsselloch
	b.gruppe = "s"
	local o = CF(0, 1.68, 1.44)
	if klein then
		b.z(0.24, 0.62, o * VORN, HELL, M.Metal)
		b.z(0.3, 0.48, o * VORN, STAHL, M.Metal)
		b.z(0.36, 0.27, o * VORN, LH, M.Neon)
	else
		for k = 0, if fein >= 2 then 3 else 1 do b.q(1.24, 0.2, 0.15, o * W(0, 0, k * PI / 4 + (if fein >= 2 then PI / 8 else PI / 4)), SILBER, M.Metal) end
		b.z(0.2, 0.53, o * VORN, HELL, M.Metal)
		b.z(0.25, 0.44, o * VORN, L, M.Neon, 1.2)
		b.z(0.29, 0.38, o * VORN, STAHL, M.Metal)
		b.z(0.32, 0.11, o * CF(0, 0.07, 0) * VORN, LH, M.Neon, 1.3)
		b.t(Enum.PartType.Wedge, V(0.32, 0.26, 0.06), o * CF(-0.03, -0.1, 0) * W(0, PI / 2, 0), LH, M.Neon, 1.3)
		b.t(Enum.PartType.Wedge, V(0.32, 0.26, 0.06), o * CF(0.03, -0.1, 0) * W(0, -PI / 2, 0), LH, M.Neon, 1.3)
		if fein >= 3 then
			b.aussen = true -- am Boden liegend sieht man die winzigen Nägel nicht mehr
			for k = 0, 3 do b.kugel(0.05, o * W(0, 0, k * PI / 2 + PI / 4) * CF(0.485, 0, 0.1), MESSING, M.Metal) end
			b.aussen = false
		end
	end
	-- Riegel links und rechts neben dem Schloss
	if fein >= 1 then
		for _, s in { -1, 1 } do
			b.gruppe = if s < 0 then "l" else "r"
			b.q(0.74, 0.15, 0.15, CF(s * 0.78, 1.98, 1.42), HELL, M.Metal)
			b.gruppe = "k"
			b.q(0.15, 0.32, 0.2, CF(s * 1.0, 1.98, 1.42), STAHL, M.Metal)
		end
	end

	-- Deckel
	b.gruppe = "d"
	if fein >= 3 then b.platte(4.16, 0.2, 3.06, 0.3, CF(0, 2.33, 0), SILBER, M.Metal) else b.q(4.12, 0.2, 3.04, CF(0, 2.33, 0), SILBER, M.Metal) end
	b.aussen = true -- von hier bis zur Krone: verschwindet hinter dem offenen Deckel
	b.q(3.92, 0.3, 2.84, CF(0, Y1 + 0.15, 0), HOLZ, M.WoodPlanks)
	b.q(3.92, 0.52, 2.04, CF(0, Y1 + 0.56, 0), HOLZ, M.WoodPlanks)
	b.q(3.92, 0.26, 0.84, CF(0, Y1 + 0.95, 0), HOLZ2, M.WoodPlanks)
	for _, s in { -1, 1 } do
		local dreh = if s > 0 then PI else 0
		b.t(Enum.PartType.Wedge, V(3.92, 0.52, 0.4), CF(0, Y1 + 0.56, s * 1.22) * W(0, dreh, 0), HOLZ2, M.WoodPlanks)
		b.t(Enum.PartType.Wedge, V(3.92, 0.26, 0.6), CF(0, Y1 + 0.95, s * 0.72) * W(0, dreh, 0), HOLZ2, M.WoodPlanks)
	end
	for _, s in { -1, 1 } do
		band(b, s * 1.74, if klein then 0.62 else 0.52, Y1, DECKEL, 0.1, 0.16, SILBER, M.Metal)
		if fein >= 2 then band(b, s * 1.74, 0.1, Y1, DECKEL, 0.135, 0.1, L, M.Neon, 1, if fein >= 3 then 5 else 4, 0.9) end
		if fein >= 2 then band(b, s * 0.8, 0.22, Y1, DECKEL, 0.06, 0.12, if fein >= 3 then HELL else SILBER, M.Metal, 1, if fein >= 3 then 6 else 4) end
		if fein >= 3 then
			b.kugel(0.07, CF(s * 0.8, Y1 + 0.17, 1.49), MESSING, M.Metal)
			b.kugel(0.07, CF(s * 0.8, Y1 + 0.98, 0.76), MESSING, M.Metal)
		end
		if fein >= 2 then
			-- Stirnseiten: gefasster Stein
			local c = CF(s * 1.97, Y1 + 0.42, 0) * W(0, s * PI / 2, 0)
			b.z(0.14, 0.34, c * VORN, HELL, M.Metal)
			b.spitze(0.36, 0.14, 0.36, c * CF(0, 0, 0.06) * W(PI / 2, 0, 0), KRI, M.Neon, 0.8)
		end
		if fein >= 1 and not wahl.vorn then b.q(0.42, 0.62, 0.09, CF(s * 1.02, 2.58, -1.5), SILBER, M.Metal) end
		if fein >= 2 and not wahl.vorn then
			for _, i in { -1, 1 } do b.z(0.13, 0.115, CF(TB.SCHARNIER + V(s * 1.02 + i * 0.17, 0, 0)), SILBER, M.Metal) end
		end
	end
	-- Überwurf vorn: hält den Deckel am Schloss, darauf ein Stein
	if fein >= 1 then
		b.schild(0.64, 0.66, 0.12, 0.09, CF(0, 2.6, 1.55), HELL, M.Metal)
		b.spitze(0.4, 0.17, 0.4, CF(0, 2.64, 1.6) * W(PI / 2, 0, 0) * W(0, PI / 4, 0), KRI, M.Neon)
	end
	-- Kristallkrone auf dem Deckel
	local oben = Y1 + 1.06
	if klein then
		b.kristall(1.5, 0.42, CF(0, oben - 0.1, 0), KRI)
		for _, s in { -1, 1 } do b.kristall(0.95, 0.27, CF(s * 0.42, oben - 0.1, 0) * W(0, 0, -s * 0.5), KRI) end
	else
		b.z(0.16, 0.62, CF(0, oben + 0.07, 0) * STEHT, HELL, M.Metal)
		b.z(0.2, 0.5, CF(0, oben + 0.09, 0) * STEHT, STAHL, M.Metal)
		b.kristall(1.3, 0.31, CF(0, oben + 0.05, 0), KRI)
		for _, s in { -1, 1 } do b.kristall(0.82, 0.2, CF(s * 0.3, oben + 0.05, 0.04) * W(0.1, 0, -s * 0.46), KRI, 0.9) end
		if fein >= 3 then
			b.kristall(0.55, 0.15, CF(0.1, oben + 0.05, 0.28) * W(0.62, 0, -0.12), KRI, 0.8)
			for k = 0, 3 do b.q(0.16, 0.3, 0.12, CF(0, oben + 0.14, 0) * W(0, k * PI / 2 + PI / 4, 0) * CF(0, 0, 0.58) * W(-0.3, 0, 0), HELL, M.Metal) end
		end
	end
	b.aussen = false
	-- Innenseite des Deckels: Samt mit Polstern und leuchtendem Rand
	if innen then
		b.q(3.62, 0.05, 2.5, CF(0, 2.215, 0), L, M.Neon, 0.7)
		b.q(3.46, 0.05, 2.34, CF(0, 2.195, 0), SAMT, M.Fabric)
		if fein >= 2 then
			for i = -1, 1 do
				for _, z in { -1, 1 } do b.ei(1.1, 0.2, 1.1, CF(i * 1.13, 2.18, z * 0.57), SAMT:Lerp(WEISS, 0.08), M.Fabric) end
			end
			for _, i in { -1, 1 } do b.kugel(0.075, CF(i * 0.565, 2.13, 0), MESSING, M.Metal) end
		end
	end
	b.gruppe = "k"

	-- Gesperrt: eine Kette liegt quer davor und um die Seiten, in der Mitte hängt ein Vorhängeschloss
	if wahl.gesperrt then
		local EISEN, EISEN2 = rgb(150, 156, 172), rgb(92, 98, 114)
		local g = if klein then 1.7 else 1
		local n = if klein then 4 else 7
		local function glied(c: CFrame, i: number)
			b.q(0.42 * g, (if i % 2 == 0 then 0.24 else 0.1) * g, (if i % 2 == 0 then 0.1 else 0.24) * g, c, if i % 2 == 0 then EISEN else EISEN2, M.Metal)
		end
		for i = -n, n do
			local u = i / n
			local steil = -0.62 * 2 * u / 2.3
			glied(CF(u * 2.3, 1.55 + 0.62 * u * u - 0.1, 1.8) * W(0, 0, -steil), i)
		end
		for _, s in { -1, 1 } do
			for i = 0, if klein then 2 else 4 do glied(CF(s * 2.42, 2.06, 1.6 - i * (if klein then 0.9 else 0.52)) * W(0, PI / 2, 0), i) end
		end
		local v = CF(0, if klein then 1.15 else 1.12, 1.98)
		b.schild(0.86 * (if klein then 1.3 else 1), 0.74 * (if klein then 1.3 else 1), 0.32, 0.1, v, rgb(188, 194, 208), M.Metal)
		for _, s in { -1, 1 } do b.z(0.42, 0.075, v * CF(s * 0.24, 0.5, 0) * STEHT, EISEN, M.Metal) end
		b.z(0.63, 0.08, v * CF(0, 0.7, 0), EISEN, M.Metal)
		b.z(0.36, 0.11, v * CF(0, 0.06, 0) * VORN, rgb(24, 26, 34))
		b.q(0.09, 0.24, 0.36, v * CF(0, -0.1, 0), rgb(24, 26, 34))
	end
end

-- ---------- Zusammensetzen ----------
function TB.bauen(name: string, wahl: Wahl): Truhe
	local st = Truhen.STUFEN[name]
	local modell = Instance.new("Model")
	modell.Name = "Truhe"
	local b = baukasten(modell, wahl)
	MODELL[st.modell](b, st, wahl)
	local stuecke = b.stuecke
	local teile: { BasePart }, orte: { CFrame } = {}, {}
	for i, s in stuecke do teile[i] = s.teil end
	local gelenk = CF(TB.SCHARNIER)
	local zurueck = gelenk:Inverse()
	local weit = math.rad(st.deckel.winkel)
	local t: Truhe
	t = {
		modell = modell, stuecke = stuecke, anzahl = #stuecke,
		-- Stellt die ganze Truhe hin: wurzel = Mitte des Bodens
		stell = function(wurzel: CFrame, lage: Lage?)
			local l: Lage = lage or {}
			local d = wurzel * gelenk * W(-(l.auf or 0) * weit, 0, 0) * zurueck
			local s = wurzel * (l.schloss or CF())
			local r = (l.riegel or 0) * 0.34
			local links, rechts = wurzel * CF(-r, 0, 0), wurzel * CF(r, 0, 0)
			for i, x in stuecke do
				local g = x.gruppe
				orte[i] = (if g == "k" then wurzel elseif g == "d" then d elseif g == "s" then s elseif g == "l" then links else rechts) * x.ort
			end
			if modell:IsDescendantOf(workspace) then
				workspace:BulkMoveTo(teile, orte, Enum.BulkMoveMode.FireCFrameChanged)
			else
				for i, p in teile do p.CFrame = orte[i] end
			end
		end,
		-- Alles Leuchtende heller oder dunkler: k = 0 fast aus, 1 = normal, 2 = weißglühend; farbe mischt sich mit dem Anteil misch hinein
		leuchten = function(k: number, farbe: Color3?, misch: number?)
			for _, x in stuecke do
				if x.glut <= 0 then continue end
				local f = if farbe then x.farbe:Lerp(farbe, (misch or 0) * (if x.glut > 1.1 then 1 else 0.16)) else x.farbe
				local h = k * x.glut + (1 - x.glut) * 0.6
				x.teil.Color = if h < 1 then SCHWARZ:Lerp(f, 0.22 + 0.78 * math.max(0, h)) else f:Lerp(WEISS, math.min(0.85, (h - 1) * 0.8))
			end
		end,
		-- Der Deckel steht offen: Seine Außenseite (Holz, Bänder, Krone) und die Griffe sieht niemand mehr. Weg damit, dafür ist Platz für den Fund
		entlasten = function()
			local n = 0
			for i, x in stuecke do
				if x.aussen then
					x.teil:Destroy()
				else
					n += 1
					stuecke[n], teile[n], orte[n] = x, teile[i], orte[i]
				end
			end
			for i = #stuecke, n + 1, -1 do stuecke[i], teile[i], orte[i] = nil :: any, nil :: any, nil :: any end
			t.anzahl = n
		end,
	}
	return t
end
TB.MODELL = MODELL

-- Einzelne Kristalle in den Farben der Stufe (Schmuck der Truhenkammer)
function TB.kristalle(name: string, eltern: Instance, orte: { { ort: CFrame, hoch: number, dick: number } }, fein: number)
	local modell = Instance.new("Model")
	modell.Name = "Kristalle"
	local st = Truhen.STUFEN[name]
	local b = baukasten(modell, { fein = fein })
	for _, o in orte do b.kristall(o.hoch, o.dick, o.ort, { st.farben.licht, st.farben.tief, st.farben.tief:Lerp(SCHWARZ, 0.4), st.farben.tief }) end
	modell.Parent = eltern
end

return TB
