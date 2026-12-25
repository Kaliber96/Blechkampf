--!strict
-- Baukasten der Truhen: Grundformen (Kasten, Walze, Platte, Schild, Kristall, Gravur, Band), aus denen die fünf Formdateien Truhenform1 bis Truhenform5
-- ihre Truhe bauen. Zusammengesetzt wird sie in Truhenbau.luau; Farben, Zeiten und Teilchen stehen in Truhen.luau.
-- Wer hier etwas ändert, ändert alle fünf Truhen.
local Truhen = require(script.Parent.Truhen)
local K = {}

local V, CF, W = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local cos, sin, PI = math.cos, math.sin, math.pi
local rgb = Color3.fromRGB
local STEHT = W(0, 0, PI / 2) -- Walze mit senkrechter Achse
K.STEHT = STEHT
K.VORN = W(0, PI / 2, 0) -- Walze mit Achse nach vorn

-- gruppe: k Körper, d Deckel, s Schloss, l und r die beiden Riegel; jeder andere Name ist ein eigenes bewegliches Teil der Stufe (Lage.eigen). glut: so stark leuchtet das Teil mit (0 = gar nicht; über 1,1 = Fuge,
-- Schlüsselloch und Inneres: sie nehmen im Film die Farbe der Seltenheit an)
-- aussen: sieht man nicht mehr, sobald der Deckel offen ist (Truhe.entlasten nimmt es weg)
export type Stueck = { teil: Part, ort: CFrame, gruppe: string, glut: number, farbe: Color3, aussen: boolean }
-- auf: 0 = zu, 1 = ganz offen (mehr = Überschwung); riegel: 0 = vor, 1 = zurückgezogen; schloss: Lage des Schlosses gegenüber seinem Platz
-- eigen: Lage eigener Gruppen gegenüber ihrem Platz (Auge, Kiefer, Säulen …); amDeckel: diese Gruppen bewegen sich dazu mit dem Deckel mit
export type Lage = { auf: number?, riegel: number?, schloss: CFrame?, eigen: { [string]: CFrame }? }
-- fein: 0 = Kleinbild, 1 = Niedrig und Lobby, 2 = Mittel, 3 = Hoch; innen: mit Schatz und Futter (nur, wo sie aufgeht)
-- mass: Größe (1 = wie oben; andere Größen nur für Schaustücke in der Lobby)
-- vorn: nur die Vorderseite genau (die Kamera des Films sieht die Rückseite nie)
export type Wahl = { fein: number, innen: boolean?, gesperrt: boolean?, vorn: boolean?, mass: number? }
-- hell(gruppe, k): Leuchten einer eigenen Gruppe zusätzlich heller oder dunkler (1 = wie der Rest); wirkt beim nächsten leuchten()
export type Truhe = { modell: Model, stuecke: { Stueck }, stell: (CFrame, Lage?) -> (), leuchten: (number, Color3?, number?) -> (), hell: (string, number) -> (), entlasten: () -> (), anzahl: number }

-- ---------- Baukasten ----------
function K.neu(modell: Model, wahl: Wahl)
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
export type Bau = typeof(K.neu(nil :: any, nil :: any))

-- Umriss des Deckels von vorn nach hinten: { z, y }; aus = um so viel nach außen versetzt
function K.umriss(profil: { { number } }, aus: number): { Vector3 }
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
function K.band(b: Bau, x: number, breit: number, y0: number, profil: { { number } }, aus: number, dick: number, f: Color3, mat: Enum.Material?, von: number?, bis: number?, glut: number?)
	local l = K.umriss(profil, aus)
	for i = von or 1, bis or #l - 1 do
		local p, q = l[i], l[i + 1]
		local d = q - p
		b.q(breit, dick, d.Magnitude, CF(x, y0, 0) * CF((p + q) / 2) * W(math.atan2(d.Y, -d.Z), 0, 0) * CF(0, -dick / 2, 0), f, mat, glut)
	end
end

-- Gesperrt: Eine Kette liegt quer vor der Truhe und um ihre Seiten, in der Mitte hängt ein Vorhängeschloss.
-- halb = halbe Breite der Truhe, vorn = z ihrer Vorderseite samt Schloss, hoch = Höhe der Kette in der Mitte
function K.kette(b: Bau, halb: number, vorn: number, hoch: number)
	local klein = b.fein == 0
	local EISEN, EISEN2 = rgb(150, 156, 172), rgb(92, 98, 114)
	local g = if klein then 1.7 else 1
	local n = if klein then 4 else 7
	local function glied(c: CFrame, i: number)
		b.q(0.42 * g, (if i % 2 == 0 then 0.24 else 0.1) * g, (if i % 2 == 0 then 0.1 else 0.24) * g, c, if i % 2 == 0 then EISEN else EISEN2, M.Metal)
	end
	for i = -n, n do
		local u = i / n
		local steil = -0.62 * 2 * u / halb
		glied(CF(u * halb, hoch + 0.62 * u * u, vorn) * W(0, 0, -steil), i)
	end
	for _, s in { -1, 1 } do
		for i = 0, if klein then 2 else 4 do glied(CF(s * (halb + 0.12), hoch + 0.61, vorn - 0.2 - i * (if klein then 0.9 else 0.52)) * W(0, PI / 2, 0), i) end
	end
	local v = CF(0, hoch - (if klein then 0.3 else 0.33), vorn + 0.18)
	b.schild(0.86 * (if klein then 1.3 else 1), 0.74 * (if klein then 1.3 else 1), 0.32, 0.1, v, rgb(188, 194, 208), M.Metal)
	for _, s in { -1, 1 } do b.z(0.42, 0.075, v * CF(s * 0.24, 0.5, 0) * STEHT, EISEN, M.Metal) end
	b.z(0.63, 0.08, v * CF(0, 0.7, 0), EISEN, M.Metal)
	b.z(0.36, 0.11, v * CF(0, 0.06, 0) * K.VORN, rgb(24, 26, 34))
	b.q(0.09, 0.24, 0.36, v * CF(0, -0.1, 0), rgb(24, 26, 34))
end

-- Eine Form (Truhenform1 bis Truhenform5): bauen() stellt die Teile, der Rest sagt Film, Menü und Lobby, wo an dieser Truhe was ist.
-- scharnier: Achse des Deckels; schloss: Mitte des Schlosses; schlossTief: so tief fällt es (Boden vor der Truhe, gemessen von seinem Platz); mund: Öffnung,
-- aus der Licht, Münzen und Fund kommen; fuge: vorn zwischen Körper und Deckel (dort sprühen die Funken bei einem Ruck); kante: halbe Breite und Tiefe des Sockels (um diese Kante kippt sie bei einem Ruck)
-- bild: Kamera des Kleinbilds im Menü (mitte, weit = Abstand, winkel, hoch); lobby: Größe der Schaustücke in der Lobby (1 = wie die epische)
-- amDeckel: eigene Gruppen, die am Deckel hängen
export type Form = {
	bauen: (Bau, Truhen.Stufe, Wahl) -> (),
	scharnier: Vector3, schloss: CFrame, schlossTief: number, mund: Vector3, fuge: Vector3, kante: Vector2,
	bild: { mitte: Vector3, weit: number, winkel: number, hoch: number }, lobby: number,
	amDeckel: { [string]: boolean }?,
}

return K
