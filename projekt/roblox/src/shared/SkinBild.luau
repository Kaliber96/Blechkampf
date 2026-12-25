--!strict
-- Aussehen der Skins: Material, Leuchtfarbe, Muster, Anbauten, Funken und Bewegung – von Hand gepflegt (Namen, Farben, Preise: Daten.luau und FortschrittDaten.luau).
-- grund(nr): was Bau.luau gleich in den Roboter baut (Material des Lacks, Leuchtfarbe). anziehen(figur, nr, stufe): alles Übrige, gebaut nur auf dem
-- Rechner, der es zeigt (SkinLeben.luau im Match und in der Lobby, Buehne.luau im Menü). Alles ist Zierde: Kugeln gehen hindurch, Trefferzonen bleiben gleich.
-- Neuer Skin: eine Zeile in GRUND und eine Funktion in BAU, beide mit dem Namen aus D.SKINS.
local D: any = require(script.Parent.Daten)
local HutBau = require(script.Parent.HutBau)

local S = {}
local C, V, CF, W = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local sin, cos, abs, max, floor, PI = math.sin, math.cos, math.abs, math.max, math.floor, math.pi
local WEISS, SCHWARZ, GOLD, ROT, ORANGE, GELB = C(248, 249, 255), C(20, 20, 26), C(255, 196, 64), C(236, 48, 52), C(255, 122, 30), C(255, 220, 80)
local GRUEN, CYAN, BLAU, LILA, PINK, EIS = C(70, 210, 90), C(60, 236, 255), C(50, 110, 255), C(160, 80, 255), C(255, 90, 180), C(160, 230, 255)

-- Teile in der Lackfarbe (so heißen sie in Bau.luau)
S.LACK = {} :: { [string]: boolean }
for _, n in { "Bauch", "Kragen", "BrustL", "BrustR", "Tornisterdeckel", "Helmkamm", "Stirn", "Kinn", "Wange", "Ohrfinne", "PanzerL", "PanzerR", "ArmschieneL", "ArmschieneR", "Schurz", "SchenkelL", "SchenkelR", "SchieneL", "SchieneR", "Stiefelkappe" } do S.LACK[n] = true end

-- ---------- Grundausstattung: mat = Material, glanz = Spiegelung, ak = Leuchtfarbe, durch = Durchsicht ----------
export type Grund = { mat: Enum.Material, glanz: number, durch: number, ak: Color3? }
local STANDARD: Grund = { mat = M.SmoothPlastic, glanz = 0.06, durch = 0, ak = CYAN }
local GRUND: { [string]: Grund } = {}
local function gr(name: string, mat: Enum.Material, glanz: number, ak: Color3, durch: number?) GRUND[name] = { mat = mat, glanz = glanz, durch = durch or 0, ak = ak } end
gr("Bonbon", M.SmoothPlastic, 0.18, PINK)
gr("Erdbeere", M.SmoothPlastic, 0.12, C(120, 255, 110))
gr("Panda", M.SmoothPlastic, 0.02, C(120, 230, 120))
gr("Kätzchen", M.SmoothPlastic, 0.03, C(120, 255, 170))
gr("Marienkäfer", M.SmoothPlastic, 0.2, GELB)
gr("Eiscreme", M.Cardboard, 0, C(120, 255, 210))
gr("Regenbogen", M.SmoothPlastic, 0.1, WEISS)
gr("Wolken", M.SmoothPlastic, 0.02, EIS)
gr("Galaxie", M.SmoothPlastic, 0.12, LILA)
gr("Neon", M.SmoothPlastic, 0.1, CYAN)
gr("Lava", M.CrackedLava, 0, ORANGE)
gr("Gold", M.Foil, 0.28, GELB)
gr("Chrom", M.Metal, 0.55, EIS)
gr("Tarnfleck", M.Leather, 0, C(170, 255, 90))
gr("Zebra", M.SmoothPlastic, 0.04, WEISS)
gr("Wassermelone", M.SmoothPlastic, 0.1, C(255, 80, 100))
gr("Feuer", M.SmoothPlastic, 0.06, ORANGE)
gr("Matrix", M.SmoothPlastic, 0.08, C(50, 255, 110))
gr("Diamant", M.Glass, 0.3, C(150, 240, 255), 0.18)
gr("Kupfer", M.Metal, 0.18, C(90, 255, 200))
gr("Polarlicht", M.SmoothPlastic, 0.12, C(80, 255, 190))
gr("Pixel", M.Plastic, 0, GELB)
gr("Schokolade", M.CeramicTiles, 0.05, C(255, 180, 70))
gr("Ozean", M.SmoothPlastic, 0.16, CYAN)
gr("Magmariss", M.Basalt, 0, C(255, 90, 20))
gr("Zuckerwatte", M.SmoothPlastic, 0.02, C(255, 150, 220))
gr("Gewitter", M.SmoothPlastic, 0.08, C(170, 190, 255))
gr("Kaktus", M.LeafyGrass, 0, C(255, 110, 190))
gr("Honigwabe", M.SmoothPlastic, 0.16, C(255, 190, 40))
gr("Schachbrett", M.Marble, 0.1, C(255, 214, 120))
gr("Tiger", M.SmoothPlastic, 0.03, C(120, 255, 120))
gr("Sternbild", M.SmoothPlastic, 0.12, C(190, 215, 255))
gr("Holzkiste", M.WoodPlanks, 0, C(255, 190, 90))
gr("Graffiti", M.Concrete, 0, PINK)
gr("Geburtstagstorte", M.SmoothPlastic, 0.04, C(255, 170, 70))
gr("Schaltkreis", M.SmoothPlastic, 0.1, C(80, 255, 140))
gr("Lavalampe", M.SmoothPlastic, 0.14, C(255, 120, 60))
gr("Holo-Glitzer", M.Foil, 0.3, C(200, 160, 255))
gr("Plasmakern", M.SmoothPlastic, 0.14, C(120, 200, 255))
gr("Drachenglut", M.Pebble, 0.04, C(255, 110, 20))
gr("Schwarzes Loch", M.SmoothPlastic, 0.05, C(190, 90, 255))
gr("Hochspannung", M.SmoothPlastic, 0.1, C(110, 190, 255))
gr("Titan", M.Metal, 0.16, C(255, 60, 60))
gr("Bronzeveteran", M.Foil, 0.12, C(255, 170, 90))
gr("Silberwache", M.Metal, 0.34, C(190, 220, 255))
gr("Goldritter", M.Foil, 0.24, C(255, 220, 110))
gr("Smaragdgarde", M.Glass, 0.2, C(80, 255, 160), 0.05)
gr("Saphirkern", M.Glass, 0.2, C(90, 170, 255), 0.05)
gr("Amethystmantel", M.Glass, 0.2, C(205, 120, 255), 0.05)
gr("Rubinfürst", M.Glass, 0.2, C(255, 70, 100), 0.05)
gr("Zwielicht", M.SmoothPlastic, 0.14, C(180, 150, 255))
gr("Frostkaiser", M.Ice, 0.12, C(170, 235, 255))
gr("Ewige Legende", M.SmoothPlastic, 0.2, C(255, 180, 50))
gr("Drachenfürst", M.Metal, 0.1, C(255, 74, 24)) -- mythisch, nur aus dem Pass+ (Fortschritt.luau)

local function name(nr: number?): string?
	local s = nr and D.SKINS[nr + 1]
	return if s and nr ~= 0 then s.n else nil
end
function S.grund(nr: number?): Grund
	local n = name(nr)
	return if n then GRUND[n] or STANDARD else STANDARD
end
-- Siegerkrone: Was ein Skin ohne Hut auf dem Kopf trägt. 0 = eine eigene Krone (eine zweite sähe albern aus), sonst die höchste Stelle über der Mitte des Roboters
-- (Ohren, Blätter, Flammen, Strahlenkranz): Darüber schwebt die Krone dann, statt darin zu stecken
local KOPFSCHMUCK: { [string]: number } = {
	Schachbrett = 0, Bronzeveteran = 0, ["Rubinfürst"] = 0, Frostkaiser = 0,
	Goldritter = 2.47, ["Ewige Legende"] = 2.47, Erdbeere = 2.22, Panda = 2.17, Feuer = 2.51, Gewitter = 2.26, Honigwabe = 2, Tiger = 2.15, Holzkiste = 2.73, ["Drachenfürst"] = 2.75,
}
-- So hoch über der Mitte schwebt sie bei diesem Hut und Skin; nil = keine zweite Krone
function S.kroneHoch(hut: number, nr: number?): number?
	local n = name(nr)
	local hoch = if hut <= 0 and n then KOPFSCHMUCK[n] else nil
	if not hoch then return HutBau.kroneHoch(hut) end
	return if hoch > 0 then hoch + 0.34 else nil
end
-- Farben eines Skins: Lack und Arme (nil = Standard-Skin, dann gilt die Spielerfarbe)
function S.farben(nr: number?): (Color3?, Color3?)
	local s = nr and nr > 0 and D.SKINS[nr + 1]
	if not s or not s.c1 then return nil, nil end
	local ok1, a = pcall(Color3.fromHex, s.c1)
	local ok2, b = pcall(Color3.fromHex, s.arm or s.c2)
	return if ok1 then a else nil, if ok2 then b else nil
end

-- ---------- Werkzeug zum Anbauen ----------
-- an = Name des Roboterteils. form: q Quader, k Kugel, e Ei, z Walze (Achse x), w Keil. Maße in Studs bei Größe 1, Lage vom Mittelpunkt des Teils aus; vorn ist −z.
export type Zug = { teil: any, an: BasePart, motor: Motor6D?, ruhe: CFrame }
type Bauer = {
	figur: Model, hut: boolean, stufe: number, s: number, team: boolean, zuege: { Zug }, bewegt: { (number, number) -> () }, lack: { BasePart }, funken: { any }, licht: { any }, anzahl: number,
	b: (string, string, Vector3, CFrame, Color3, Enum.Material?, number?) -> any,
	z: (string, string, Vector3, CFrame, Color3, Enum.Material?, number?) -> Zug?,
	stell: (Zug?, CFrame) -> (),
	immer: ((number, number) -> ()) -> (),
	teilchen: (string, Color3, Color3?, number, any?) -> (),
	leuchten: (Color3, number?) -> any,
	schweif: (Color3, Color3) -> (),
}
local FORM: { [string]: Enum.PartType } = { q = Enum.PartType.Block, k = Enum.PartType.Ball, z = Enum.PartType.Cylinder, e = Enum.PartType.Block }
S.HOECHSTENS = { 6, 14, 30 } -- Anbauteile je Grafikstufe (Niedrig, Mittel, Hoch)
S.BILD = { funke = "rbxasset://textures/particles/sparkles_main.dds", feuer = "rbxasset://textures/particles/fire_main.dds", rauch = "rbxasset://textures/particles/smoke_main.dds", quadrat = "rbxasset://textures/particles/SquareParticle.png" }

-- Stellen auf den Panzerplatten: Teil, Punkt, Blick nach außen (für Tupfen, Streifen, Sterne …) – das Auffälligste zuerst
local PLATZ: { { any } } = {
	{ "BrustL", V(0, 0.02, -0.1), V(0, 0, -1) }, { "BrustR", V(0, 0.02, -0.1), V(0, 0, -1) }, { "PanzerL", V(-0.17, 0.25, -0.1), V(-0.6, 0.8, -0.2) }, { "PanzerR", V(0.17, 0.25, -0.1), V(0.6, 0.8, -0.2) },
	{ "Tornisterdeckel", V(0.2, 0, 0.06), V(0, 0, 1) }, { "PanzerL", V(-0.14, 0.1, -0.4), V(-0.4, 0.3, -0.9) }, { "PanzerR", V(0.14, 0.1, -0.4), V(0.4, 0.3, -0.9) },
	{ "SchieneL", V(0, 0.02, -0.09), V(0, 0, -1) }, { "SchieneR", V(0, 0.02, -0.09), V(0, 0, -1) }, { "SchenkelL", V(0, 0.02, -0.13), V(0, 0, -1) }, { "SchenkelR", V(0, 0.02, -0.13), V(0, 0, -1) },
	{ "Kuppel", V(-0.36, 0.44, -0.2), V(-0.6, 0.8, -0.3) }, { "Kuppel", V(0.36, 0.44, -0.2), V(0.6, 0.8, -0.3) }, { "PanzerL", V(-0.16, 0.12, 0.38), V(-0.4, 0.4, 0.9) }, { "PanzerR", V(0.16, 0.12, 0.38), V(0.4, 0.4, 0.9) },
	{ "ArmschieneL", V(0, 0.08, 0), V(0, 1, 0) }, { "ArmschieneR", V(0, 0.08, 0), V(0, 1, 0) }, { "Kuppel", V(-0.3, 0.3, 0.46), V(-0.5, 0.4, 0.8) }, { "Kuppel", V(0.3, 0.3, 0.46), V(0.5, 0.4, 0.8) },
	{ "Tornisterdeckel", V(-0.2, 0.12, 0.06), V(0, 0, 1) }, { "Schurz", V(0, 0, -0.06), V(0, 0, -1) },
}
local function platzCF(i: number): (string, CFrame)
	local p = PLATZ[(i - 1) % #PLATZ + 1]
	local o = p[2] :: Vector3
	return p[1], CFrame.lookAt(o, o + (p[3] :: Vector3))
end
local function wert(f: any, i: number): any return if typeof(f) == "table" then f[(i - 1) % #f + 1] else f end

-- Flecken auf n Panzerplatten; dreh(i) = Drehung um die Blickachse
local function flecken(w: Bauer, n: number, form: string, g: Vector3, farben: any, mat: Enum.Material?, dreh: ((number) -> number)?, versatz: Vector3?, ab: number?): { any }
	local l = {}
	for i = 1, n do
		local an, cf = platzCF(i + (ab or 0))
		local t = w.b(an, form, g, cf * CF(versatz or Vector3.zero) * W(0, 0, if dreh then dreh(i) else 0), wert(farben, i), mat)
		if t then table.insert(l, t) end
	end
	return l
end
-- Leuchten: Farbe wandert zwischen zwei Tönen, je Teil etwas versetzt
local function pulsen(w: Bauer, l: { any }, a: Color3, b: Color3, tempo: number, versatz: number)
	w.immer(function(t) for i, p in l do p.Color = a:Lerp(b, 0.5 + 0.5 * sin(t * tempo - i * versatz)) end end)
end
-- Lauflicht: immer nur ein Stück ist hell
local function lauf(w: Bauer, l: { any }, dunkel: Color3, hell: Color3, tempo: number)
	w.immer(function(t)
		local k = t * tempo % max(1, #l)
		for i, p in l do
			local d = abs((i - k + #l / 2) % #l - #l / 2)
			p.Color = dunkel:Lerp(hell, max(0, 1 - d / 2))
		end
	end)
end
-- Kreisen um ein Roboterteil: Radius, Höhe, Tempo, Neigung der Bahn
local function kreisen(w: Bauer, an: string, l: { { any } }, r: number, h: number, tempo: number, neig: CFrame?, eigen: number?)
	local z: { Zug } = {}
	for _, e in l do
		local t = w.z(an, e[1], e[2], CF(), e[3], e[4], e[5])
		if t then table.insert(z, t) end
	end
	local bahn = CF(0, h, 0) * (neig or CF())
	w.immer(function(t)
		for i, x in z do
			local a = t * tempo + i * 2 * PI / #z
			w.stell(x, bahn * W(0, a, 0) * CF(0, 0, -r) * W(t * (eigen or 0), 0, 0))
		end
	end)
end
-- Ring aus Bogenstücken, der sich dreht (Heiligenschein, Saturnring, Kernring)
local function ring(w: Bauer, an: string, n: number, r: number, dick: number, h: number, tempo: number, farbe: any, neig: CFrame?, mat: Enum.Material?, flach: number?)
	local l = {}
	local lang = 2 * r * math.tan(PI / n) * 1.04
	for i = 1, n do table.insert(l, { "q", V(lang, flach or dick, dick), wert(farbe, i), mat or M.Neon }) end
	kreisen(w, an, l, r, h, tempo, neig)
end
local function ohren(w: Bauer, form: string, g: Vector3, farbe: Color3, innen: Color3?, x: number, y: number)
	if w.hut then return end
	for _, s in { -1, 1 } do
		local z = w.z("Kuppel", form, g, CF(), farbe)
		local iz = innen and w.z("Kuppel", form, V(g.X * 0.6, g.Y * 0.6, g.Z * 0.6), CF(), innen)
		w.immer(function(t)
			local zuck = if t % 3.4 < 0.3 then sin(t % 3.4 / 0.3 * PI) * 0.35 else 0 -- ab und zu zuckt ein Ohr
			local lage = CF(x * s, y, 0) * W(0, 0, -0.32 * s - (if s > 0 then zuck else 0))
			w.stell(z, lage)
			w.stell(iz or nil, lage * CF(0, -g.Y * 0.06, -g.Z * 0.32))
		end)
	end
end
-- Schwanz aus Gliedern, wedelt
local function schwanz(w: Bauer, n: number, dick: number, farben: any, spitze: Color3?)
	local z = {}
	for i = 1, n do table.insert(z, w.z("Bauch", "e", V(dick * (1.1 - i * 0.08), dick * (1.1 - i * 0.08), 0.46), CF(), if i == n and spitze then spitze else wert(farben, i))) end
	w.immer(function(t)
		local cf = CF(0, -0.72, 0.42) * W(0.5, 0, 0)
		for i, x in z do
			cf = cf * W(0.24, sin(t * 3.2 - i * 0.7) * 0.32, 0) * CF(0, 0, 0.36)
			w.stell(x, cf)
		end
	end)
end
-- Umhang aus drei Bahnen, weht (schneller, wenn die Figur läuft)
local function umhang(w: Bauer, farbe: Color3, saum: Color3)
	local z = {}
	for i = 1, 4 do table.insert(z, w.z("Bauch", "q", V(1.1 + i * 0.13, if i == 4 then 0.12 else 0.56, 0.06), CF(), if i == 4 then saum else farbe:Lerp(SCHWARZ, 0.1 * (i - 1)), if i == 4 then M.Neon else M.SmoothPlastic)) end
	for _, s in { -1, 1 } do w.b("Bauch", "k", V(0.26, 0.26, 0.26), CF(0.5 * s, 0.52, 0.42), saum, M.Neon) end
	w.immer(function(t, tempo)
		local weht = math.min(0.5, tempo * 0.03)
		local cf = CF(0, 0.52, 1.06) * W(-0.1 - weht, 0, 0)
		for i, x in z do
			local h = if i == 4 then 0.06 else 0.27
			cf = cf * W(sin(t * (2 + weht * 8) - i * 0.9) * (0.07 + weht * 0.16), 0, 0) * CF(0, -h, 0)
			w.stell(x, cf)
			cf = cf * CF(0, -h, 0)
		end
	end)
end
-- Flügel: je Seite n Federn, schlagen langsam
local function fluegel(w: Bauer, n: number, lang: number, farben: any, mat: Enum.Material?, tempo: number, durch: number?)
	-- Feder für Feder links und rechts im Wechsel: Reicht die Höchstzahl der Grafikstufe nicht für alle, werden beide Flügel gleich kleiner
	local federn: { [number]: { any } } = { [-1] = {}, [1] = {} }
	for i = 1, n do
		for _, s in { -1, 1 } do table.insert(federn[s], w.z("Bauch", "e", V(lang * (1.05 - i * 0.12), 0.34, 0.07), CF(), wert(farben, i), mat, durch)) end
	end
	for _, s in { -1, 1 } do
		local z = federn[s]
		w.immer(function(t, v)
			local schlag = sin(t * (tempo + v * 0.12)) * 0.3
			for i, x in z do
				local g = 0.95 - i * 0.42 + schlag * (1.1 - i * 0.12)
				w.stell(x, CF(0.28 * s, 0.4 - i * 0.07, 0.98) * W(0, -0.45 * s, 0) * W(0, 0, g * s) * CF(lang * (1.05 - i * 0.12) * 0.5 * s, 0, 0))
			end
		end)
	end
end
-- Flammenkamm auf Kopf und Schultern: flackert
local function flammen(w: Bauer, farben: { Color3 }, hoch: number)
	local z: { { any } } = {}
	for i = 1, 5 do table.insert(z, { w.z("Kuppel", "e", V(0.26, hoch * (1.1 - abs(i - 2.5) * 0.16), 0.3), CF(), wert(farben, i), M.Neon), CF(0, 0.56 - (i - 2) * (i - 2) * 0.05, -0.36 + i * 0.2) * W(0.2 + i * 0.16, 0, 0), hoch }) end
	for _, s in { -1, 1 } do
		for i = 1, 2 do table.insert(z, { w.z(if s < 0 then "PanzerL" else "PanzerR", "e", V(0.2, hoch * 0.8, 0.24), CF(), wert(farben, i + 1), M.Neon), CF(0.1 * s, 0.3, -0.2 + i * 0.16) * W(0.3, 0, -0.3 * s), hoch * 0.8 }) end
	end
	w.immer(function(t)
		for i, e in z do
			local f = 0.5 + 0.5 * sin(t * 9 + i * 2.1) * sin(t * 5.3 + i)
			w.stell(e[1], e[2] * W(0, 0, sin(t * 7 + i * 1.7) * 0.2) * CF(0, e[3] * (0.22 + 0.2 * f), 0))
			if e[1] then e[1].teil.Color = (wert(farben, i) :: Color3):Lerp(wert(farben, i + 1), f) end
		end
	end)
end
-- Kristalle auf Schultern und Rücken
local function kristalle(w: Bauer, a: Color3, b: Color3)
	local l = {}
	for _, s in { -1, 1 } do
		local an = if s < 0 then "PanzerL" else "PanzerR"
		for i = 1, 3 do table.insert(l, w.b(an, "q", V(0.17, 0.72 - i * 0.12, 0.17), CF(0.08 * i * s, 0.42 - i * 0.05, -0.38 + i * 0.19) * W(-0.3 + i * 0.16, 0.78, -0.2 * i * s), if i == 2 then b else a, if i == 2 then M.Neon else M.Glass, if i == 2 then 0 else 0.1)) end
	end
	for i = -1, 1 do table.insert(l, w.b("Bauch", "q", V(0.16, 0.8 - abs(i) * 0.24, 0.16), CF(0.24 * i, 0.72, 0.62) * W(0.4, 0.78, -0.3 * i), if i == 0 then b else a, if i == 0 then M.Neon else M.Glass)) end
	local hell = {}
	for _, p in l do if p.Material == M.Neon then table.insert(hell, p) end end
	pulsen(w, hell, b, a, 2.4, 1.1)
end
-- Krone: Reif mit Zacken
local function krone(w: Bauer, farbe: Color3, stein: Color3, mat: Enum.Material?)
	if w.hut then return end
	local l = {}
	for i = 1, 6 do table.insert(l, { "q", V(0.14, 0.42, 0.1), if i % 2 == 0 then farbe else stein, if i % 2 == 0 then mat or M.Foil else M.Neon }) end
	w.b("Kuppel", "z", V(0.16, 1.0, 1.0), CF(0, 0.54, 0) * W(0, 0, PI / 2), farbe, mat or M.Foil)
	kreisen(w, "Kuppel", l, 0.46, 0.74, 0.6)
end
local function wattebausch(w: Bauer, farben: any)
	local l = {}
	for i, e in { { "PanzerL", V(-0.05, 0.28, 0), 0.7 }, { "PanzerR", V(0.05, 0.28, 0), 0.7 }, { "PanzerL", V(-0.26, 0.1, 0.22), 0.5 }, { "PanzerR", V(0.26, 0.1, 0.22), 0.5 }, { "PanzerL", V(-0.2, 0.14, -0.3), 0.48 }, { "PanzerR", V(0.2, 0.14, -0.3), 0.48 }, { "Bauch", V(0, 0.5, 0.62), 0.6 }, { "Bauch", V(-0.32, 0.36, 0.66), 0.5 }, { "Bauch", V(0.32, 0.36, 0.66), 0.5 } } do
		local z = w.z(e[1] :: string, "k", V(e[3] :: number, e[3] :: number, e[3] :: number), CF(e[2] :: Vector3), wert(farben, i))
		if z then table.insert(l, { z, CF(e[2] :: Vector3) }) end
	end
	w.immer(function(t) for i, e in l do w.stell(e[1], (e[2] :: CFrame) * CF(0, sin(t * 1.6 + i) * 0.045, 0)) end end)
end
-- Lack wechselt die Farbe durch alle Regenbogentöne
local function regenbogen(w: Bauer, tempo: number, satt: number, hell: number)
	if w.team then return end
	w.immer(function(t) for i, p in w.lack do p.Color = Color3.fromHSV((t * tempo + i * 0.045) % 1, satt, hell) end end)
end
-- Kurze Blitze zwischen zwei Punkten: drei Stücke, die für einen Augenblick aufleuchten
local function blitze(w: Bauer, paare: { { any } }, farbe: Color3, licht: any)
	for n, e in paare do
		local z = {}
		for _ = 1, 3 do table.insert(z, w.z(e[1], "q", V(0.07, 0.07, 1), CF(), farbe, M.Neon, 1)) end
		local bis, ab, saat = 0, n * 0.4, n
		w.immer(function(t)
			if t >= ab or ab > t + 5 then
				saat = (saat * 7.31 + 1.7) % 10
				ab = t + 0.35 + saat * 0.12
				bis = t + 0.13
				local a, b = e[2] :: Vector3, e[3] :: Vector3
				local p = a
				for i, x in z do
					local ziel = if i == 3 then b else a:Lerp(b, i / 3) + V(sin(saat * 9 + i * 5), cos(saat * 7 + i * 3), sin(saat * 5 + i)) * 0.22
					w.stell(x, CFrame.lookAt((p + ziel) / 2, ziel))
					p = ziel
				end
			end
			local an = t < bis
			for _, x in z do x.teil.Transparency = if an then 0 else 1 end
			if licht and n == 1 then licht.Brightness = if an then 2.6 else 0.7 end
		end)
	end
end
-- Teil, das im Wind wippt (Blätter, Mähne, Kirsche …): dreht sich um seinen Fußpunkt
local function wippen(w: Bauer, an: string, form: string, g: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material?, weit: number?, tempo: number?)
	local z = w.z(an, form, g, cf, farbe, mat)
	local nr = w.anzahl
	w.immer(function(t, v)
		local a = (weit or 0.14) * (1 + math.min(1, v * 0.06))
		w.stell(z, cf * W(sin(t * (tempo or 2.4) + nr * 0.8) * a, 0, cos(t * (tempo or 2.4) * 0.8 + nr * 1.3) * a))
	end)
end
local function zuf(i: number): number return (sin(i * 12.9898) * 43758.5453) % 1 end

-- ---------- Die Skins ----------
local BAU: { [string]: (Bauer) -> () } = {}
BAU["Bonbon"] = function(w: Bauer)
	lauf(w, flecken(w, 12, "e", V(0.15, 0.6, 0.08), PINK, nil, function() return 0.7 end), PINK, C(255, 210, 235), 5)
	kreisen(w, "Bauch", { { "e", V(0.34, 0.26, 0.26), PINK }, { "e", V(0.34, 0.26, 0.26), C(120, 220, 255) }, { "e", V(0.34, 0.26, 0.26), GELB } }, 1.5, 0.1, 1.4, W(0.3, 0, 0.1), 3)
end
BAU["Erdbeere"] = function(w: Bauer)
	flecken(w, 16, "e", V(0.09, 0.16, 0.06), C(255, 232, 130), nil, nil, V(0.13, 0.08, 0))
	flecken(w, 6, "e", V(0.09, 0.16, 0.06), C(255, 232, 130), nil, nil, V(-0.12, -0.1, 0))
	if not w.hut then
		for i = 1, 5 do wippen(w, "Kuppel", "e", V(0.3, 0.09, 0.66), CF(0, 0.66, 0) * W(0, i * 2 * PI / 5, 0) * CF(0, 0, -0.3) * W(-0.45, 0, 0), C(60, 170, 70)) end
	end
end
BAU["Panda"] = function(w: Bauer)
	ohren(w, "k", V(0.48, 0.48, 0.48), SCHWARZ, nil, 0.46, 0.56)
	for _, s in { -1, 1 } do
		w.b("Kuppel", "e", V(0.42, 0.5, 0.1), CF(0.25 * s, 0.05, -0.66) * W(0, 0, 0.5 * s), C(34, 34, 42))
		w.b(if s < 0 then "PanzerL" else "PanzerR", "e", V(0.6, 0.72, 0.88), CF(), SCHWARZ)
		w.b(if s < 0 then "SchenkelL" else "SchenkelR", "q", V(0.44, 0.46, 0.28), CF(), SCHWARZ)
	end
	-- ein Bambuszweig auf dem Rücken
	for i = 0, 2 do w.b("Bauch", "z", V(0.5, 0.18, 0.18), CF(-0.3 + 0.3 * i, -0.2 + 0.42 * i, 0.66) * W(0, 0, 0.95), if i == 1 then C(110, 190, 80) else C(90, 170, 66)) end
	for i = 1, 3 do wippen(w, "Bauch", "e", V(0.5, 0.05, 0.18), CF(0.5 + 0.1 * i, 0.7 - 0.12 * i, 0.68) * W(0, 0, 0.5 * i - 1), C(130, 220, 90), nil, 0.3) end
end
BAU["Kätzchen"] = function(w: Bauer)
	ohren(w, "w", V(0.2, 0.46, 0.4), C(228, 122, 30), C(255, 170, 170), 0.4, 0.68)
	schwanz(w, 5, 0.24, { C(228, 122, 30), C(255, 180, 90) }, WEISS)
	for _, s in { -1, 1 } do for i = 0, 1 do w.b("Kuppel", "q", V(0.5, 0.03, 0.03), CF(0.5 * s, -0.24 - 0.1 * i, -0.6) * W(0, 0.3 * s, (0.1 - 0.24 * i) * s), WEISS) end end
	w.b("Kuppel", "e", V(0.14, 0.1, 0.1), CF(0, -0.2, -0.7), PINK)
	flecken(w, 8, "e", V(0.5, 0.09, 0.05), C(170, 78, 14), nil, function(i) return if i % 2 == 0 then 0.3 else -0.3 end)
end
BAU["Marienkäfer"] = function(w: Bauer)
	flecken(w, 15, "e", V(0.24, 0.24, 0.06), SCHWARZ)
	-- Deckflügel, die sich ab und zu öffnen; darunter schwirren die durchsichtigen
	for _, s in { -1, 1 } do
		local d = w.z("Bauch", "e", V(0.66, 1.3, 0.34), CF(), ROT)
		local p = w.z("Bauch", "e", V(0.16, 0.16, 0.36), CF(), SCHWARZ)
		local f = w.z("Bauch", "e", V(0.5, 1.2, 0.05), CF(), WEISS, M.Glass, 0.5)
		w.immer(function(t, v)
			local auf = math.clamp(sin(t * 0.8) * 3 - 1.6 + v * 0.05, 0, 1)
			local lage = CF(0.12 * s, 0.6, 0.72) * W(-0.25 - auf * 0.5, 0, 0.16 * s + auf * 0.9 * s) * CF(0.2 * s, -0.55, 0.12)
			w.stell(d, lage)
			w.stell(p, lage * CF(0.05 * s, 0.1, 0.02))
			w.stell(f, CF(0.1 * s, 0.6, 0.66) * W(-0.2, 0, (0.2 + auf * (1.1 + sin(t * 40) * 0.2)) * s) * CF(0.16 * s, -0.5, 0.05))
		end)
	end
end
BAU["Eiscreme"] = function(w: Bauer)
	local mint, erd = C(150, 245, 212), C(255, 150, 190)
	for _, e in { { "PanzerL", mint }, { "PanzerR", erd } } do w.b(e[1] :: string, "k", V(0.7, 0.7, 0.7), CF(0, 0.16, 0), e[2] :: Color3) end
	if not w.hut then
		w.b("Kuppel", "k", V(1.06, 1.06, 1.06), CF(0, 0.44, 0.04), mint)
		local kirsche = w.z("Kuppel", "k", V(0.34, 0.34, 0.34), CF(), ROT)
		w.immer(function(t, v) w.stell(kirsche, CF(sin(t * 1.7) * 0.06, 1.06 + abs(sin(t * (2.4 + v * 0.2))) * 0.12, 0.04)) end)
	end
	for i = 1, 14 do
		local a, h = i * 2.4, 0.2 + zuf(i) * 0.26
		w.b(if i % 3 == 0 and not w.hut then "Kuppel" elseif i % 2 == 0 then "PanzerL" else "PanzerR", "q", V(0.05, 0.17, 0.05), CF(cos(a) * 0.3, h + (if i % 3 == 0 and not w.hut then 0.56 else 0), sin(a) * 0.3) * W(a, a, 1), wert({ PINK, GELB, CYAN, WEISS, LILA }, i))
	end
end
BAU["Regenbogen"] = function(w: Bauer)
	regenbogen(w, 0.12, 0.62, 1)
	fluegel(w, 5, 1.3, { ROT, ORANGE, GELB, GRUEN, BLAU }, M.Neon, 1.6, 0.25)
	w.teilchen("funke", WEISS, nil, 5)
	w.schweif(C(255, 90, 90), C(90, 140, 255))
end
BAU["Wolken"] = function(w: Bauer)
	wattebausch(w, { WEISS, WEISS, C(226, 240, 255) })
	kreisen(w, "Kuppel", { { "k", V(0.4, 0.4, 0.4), GELB, M.Neon }, { "e", V(0.6, 0.34, 0.4), WEISS } }, 1.15, 0.5, 0.7, W(0.15, 0, 0.1))
	w.teilchen("quadrat", EIS, nil, 4, { fall = true })
end
BAU["Galaxie"] = function(w: Bauer)
	local l = flecken(w, 14, "k", V(0.09, 0.09, 0.09), { WEISS, EIS, C(255, 200, 255) }, M.Neon, nil, V(0.1, 0.1, 0))
	pulsen(w, l, WEISS, C(90, 60, 190), 3, 2.3)
	kreisen(w, "Bauch", { { "k", V(0.34, 0.34, 0.34), C(255, 150, 70) }, { "k", V(0.22, 0.22, 0.22), C(90, 190, 255) }, { "k", V(0.28, 0.28, 0.28), C(200, 110, 255) } }, 1.6, 0.1, 0.9, W(0.35, 0, 0.2))
	ring(w, "Bauch", 10, 1.25, 0.05, 0.1, 0.5, { LILA, C(90, 60, 220) }, W(0.35, 0, 0.2))
	w.teilchen("funke", C(200, 150, 255), C(90, 120, 255), 6)
	w.schweif(LILA, BLAU)
end
BAU["Neon"] = function(w: Bauer)
	local l = {}
	for _, e in { { "BrustL", V(0.6, 0.05, 0.05), V(0, -0.22, -0.1) }, { "BrustR", V(0.6, 0.05, 0.05), V(0, -0.22, -0.1) }, { "BrustL", V(0.05, 0.46, 0.05), V(-0.28, 0, -0.1) }, { "BrustR", V(0.05, 0.46, 0.05), V(0.28, 0, -0.1) },
		{ "SchienbeinL", V(0.6, 0.06, 0.06), V(0, 0.16, 0.12) }, { "SchienbeinR", V(0.6, 0.06, 0.06), V(0, -0.16, 0.12) }, { "ArmschieneL", V(0.06, 0.06, 0.5), V(-0.13, 0.06, 0) }, { "ArmschieneR", V(0.06, 0.06, 0.5), V(0.13, 0.06, 0) },
		{ "SchieneL", V(0.05, 0.42, 0.05), V(0.12, 0, -0.09) }, { "SchieneR", V(0.05, 0.42, 0.05), V(-0.12, 0, -0.09) }, { "Tornisterdeckel", V(0.6, 0.05, 0.05), V(0, 0.22, 0.05) }, { "Tornisterdeckel", V(0.6, 0.05, 0.05), V(0, -0.22, 0.05) }, { "Stirn", V(0.84, 0.05, 0.05), V(0, 0, -0.18) } } do
		table.insert(l, w.b(e[1] :: string, "q", e[2] :: Vector3, CF(e[3] :: Vector3), CYAN, M.Neon))
	end
	for _, s in { -1, 1 } do table.insert(l, w.b(if s < 0 then "PanzerL" else "PanzerR", "z", V(0.05, 0.78, 0.94), CF(0.1 * s, 0, 0) * W(0, 0, 0.5 * s), CYAN, M.Neon)) end
	pulsen(w, l, CYAN, C(255, 40, 200), 2.6, 0.45)
	w.leuchten(CYAN)
	w.schweif(CYAN, C(255, 40, 200))
end
BAU["Lava"] = function(w: Bauer)
	pulsen(w, flecken(w, 12, "q", V(0.07, 0.44, 0.05), ORANGE, M.Neon, function(i) return zuf(i) * 3 end), C(255, 70, 10), C(255, 210, 60), 2.2, 0.8)
	for _, s in { -1, 1 } do for i = 1, 2 do w.b(if s < 0 then "PanzerL" else "PanzerR", "q", V(0.4, 0.34, 0.4), CF(0.1 * s, 0.24 + i * 0.05, -0.36 + i * 0.24) * W(i, i * 2, 0.4), C(56, 40, 36), M.Basalt) end end
	w.teilchen("feuer", ORANGE, C(120, 20, 0), 7)
	w.leuchten(ORANGE)
end
BAU["Gold"] = function(w: Bauer)
	kreisen(w, "Bauch", { { "z", V(0.09, 0.4, 0.4), GOLD, M.Foil }, { "z", V(0.09, 0.4, 0.4), GOLD, M.Foil }, { "z", V(0.09, 0.4, 0.4), GOLD, M.Foil }, { "z", V(0.09, 0.4, 0.4), GOLD, M.Foil } }, 1.5, 0, 1.2, W(0.25, 0, 0), 4)
	flecken(w, 6, "q", V(0.16, 0.16, 0.08), C(255, 250, 210), M.Neon, function() return PI / 4 end)
	w.teilchen("funke", C(255, 236, 150), nil, 8)
end
BAU["Chrom"] = function(w: Bauer)
	-- Lichtring fährt am Körper auf und ab
	local z: { { any } } = {}
	for i = 1, 10 do table.insert(z, { w.z("Bauch", "q", V(0.62, 0.05, 0.05), CF(), EIS, M.Neon), i * 2 * PI / 10 }) end
	w.immer(function(t)
		local h = -0.6 + sin(t * 1.4) * 1.3
		for _, e in z do w.stell(e[1], CF(0, h, 0) * W(0, (e[2] :: number) + t * 0.6, 0) * CF(0, 0, -0.96)) end
	end)
	flecken(w, 8, "q", V(0.4, 0.04, 0.05), WEISS, M.Neon, function() return 0.5 end)
end
BAU["Tarnfleck"] = function(w: Bauer)
	flecken(w, 16, "e", V(0.42, 0.26, 0.05), { C(66, 82, 38), C(150, 138, 84), C(46, 54, 30) }, M.Leather, function(i) return zuf(i) * 3 end)
	for i = 1, 8 do wippen(w, if i % 2 == 0 then "PanzerL" else "PanzerR", "e", V(0.4, 0.06, 0.16), CF(0, 0.32, 0) * W(0, i * 0.9, 0.5) * CF(0.2, 0, 0), wert({ C(90, 130, 50), C(120, 150, 60) }, floor(i / 2)), M.LeafyGrass) end
end
BAU["Zebra"] = function(w: Bauer)
	flecken(w, 17, "e", V(0.62, 0.1, 0.05), WEISS, nil, function(i) return if i % 2 == 0 then 0.45 else -0.45 end)
	flecken(w, 7, "e", V(0.5, 0.09, 0.05), WEISS, nil, function(i) return if i % 2 == 0 then 0.45 else -0.45 end, V(0, 0.17, 0))
	if not w.hut then for i = 0, 5 do wippen(w, "Kuppel", "q", V(0.14, 0.34, 0.2), CF(0, 0.8, 0) * W(-0.7 + i * 0.32, 0, 0) * CF(0, 0, 0) * CF(0, 0.02 - i * i * 0.028, -0.1 + i * 0.12), if i % 2 == 0 then WEISS else SCHWARZ, M.Leather) end end
end
BAU["Wassermelone"] = function(w: Bauer)
	flecken(w, 14, "e", V(0.12, 0.56, 0.05), C(22, 88, 40), nil, function(i) return zuf(i) * 0.7 - 0.35 end, nil, 2)
	for _, n in { "BrustL", "BrustR" } do
		w.b(n, "q", V(0.6, 0.48, 0.05), CF(0, 0, -0.09), C(240, 70, 84))
		for i = 0, 2 do w.b(n, "e", V(0.07, 0.12, 0.04), CF(-0.17 + 0.17 * i, 0.09 - 0.18 * (i % 2), -0.12), SCHWARZ) end
	end
	-- Melonenkerne kreisen wie kleine Geschosse, oben wippt ein Blatt
	kreisen(w, "Bauch", { { "e", V(0.12, 0.12, 0.24), SCHWARZ }, { "e", V(0.12, 0.12, 0.24), WEISS }, { "e", V(0.12, 0.12, 0.24), SCHWARZ }, { "e", V(0.3, 0.3, 0.3), C(240, 70, 84) } }, 1.45, 0.2, 1.6, W(0.3, 0, 0.1))
	if not w.hut then for i = 0, 1 do wippen(w, "Kuppel", "e", V(0.2, 0.07, 0.6), CF(0, 0.74, 0) * W(0, i * 2.4, 0) * CF(0, 0, -0.24) * W(0.4, 0, 0), C(60, 170, 70), nil, 0.25) end end
end
BAU["Feuer"] = function(w: Bauer)
	flammen(w, { C(255, 70, 10), ORANGE, C(255, 220, 90) }, 0.72)
	pulsen(w, flecken(w, 10, "e", V(0.16, 0.46, 0.05), ORANGE, M.Neon, function(i) return zuf(i) - 0.5 end), C(255, 60, 0), GELB, 5, 1.4)
	w.teilchen("feuer", C(255, 160, 40), C(200, 30, 0), 12)
	w.leuchten(ORANGE)
	w.schweif(GELB, C(255, 40, 0))
end
BAU["Matrix"] = function(w: Bauer)
	-- grüne Zeichen fallen an den Platten herunter
	local gruen = C(40, 255, 100)
	local l: { { any } } = {}
	for i = 1, 16 do
		local an, cf = platzCF(floor((i - 1) / 2) + 1)
		local z = w.z(an, "q", V(0.07, 0.13, 0.04), CF(), gruen, M.Neon)
		if z then table.insert(l, { z, cf, i }) end
	end
	w.immer(function(t)
		for _, e in l do
			local i = e[3] :: number
			local k = (t * (0.7 + zuf(i) * 0.6) + zuf(i * 3)) % 1
			w.stell(e[1], (e[2] :: CFrame) * CF(if i % 2 == 0 then 0.13 else -0.13, 0.2 - k * 0.42, 0))
			local teil = (e[1] :: any).teil
			teil.Transparency = if k > 0.85 then 0.7 else 0
			teil.Color = if k < 0.2 then C(210, 255, 220) else gruen:Lerp(C(0, 90, 30), k)
		end
	end)
	kreisen(w, "Kuppel", { { "q", V(0.12, 0.18, 0.04), gruen, M.Neon }, { "q", V(0.12, 0.18, 0.04), gruen, M.Neon }, { "q", V(0.12, 0.18, 0.04), gruen, M.Neon }, { "q", V(0.12, 0.18, 0.04), gruen, M.Neon } }, 1, 0.5, -0.9)
	w.leuchten(gruen)
end
BAU["Diamant"] = function(w: Bauer)
	kristalle(w, C(210, 245, 255), C(120, 230, 255))
	kreisen(w, "Bauch", { { "q", V(0.2, 0.34, 0.2), WEISS, M.Neon }, { "q", V(0.2, 0.34, 0.2), CYAN, M.Neon }, { "q", V(0.2, 0.34, 0.2), WEISS, M.Neon } }, 1.5, 0.3, 1, W(0.2, 0, 0.2), 2)
	w.teilchen("funke", WEISS, C(150, 230, 255), 9)
end
BAU["Kupfer"] = function(w: Bauer)
	-- drehende Zahnräder auf dem Rücken und an der Schulter, Dampf
	for n, e in { { "Bauch", CF(-0.24, 0.3, 1.02), 0.34, 1 }, { "Bauch", CF(0.3, -0.06, 1.04), 0.24, -1.42 }, { "PanzerL", CF(-0.33, 0.06, 0) * W(0, PI / 2, 0), 0.24, 1 }, { "PanzerR", CF(0.33, 0.06, 0) * W(0, PI / 2, 0), 0.24, -1 } } do
		local z = {}
		for i = 1, 3 do table.insert(z, w.z(e[1] :: string, "q", V((e[3] :: number) * 2.3, 0.12, 0.08), CF(), if n % 2 == 0 then C(214, 160, 70) else C(240, 166, 106), M.Metal)) end
		w.b(e[1] :: string, "z", V(0.12, (e[3] :: number) * 1.7, (e[3] :: number) * 1.7), (e[2] :: CFrame) * W(0, PI / 2, 0), C(150, 84, 44), M.Metal)
		w.immer(function(t) for i, x in z do w.stell(x, (e[2] :: CFrame) * W(0, 0, t * 1.6 * (e[4] :: number) + i * PI / 3)) end end)
	end
	flecken(w, 8, "k", V(0.12, 0.12, 0.12), C(242, 190, 120), M.Metal, nil, V(0.2, 0.15, 0))
	w.teilchen("rauch", C(220, 230, 230), nil, 4)
end
BAU["Polarlicht"] = function(w: Bauer)
	-- wehende Lichtschleier hinter dem Rücken
	local z = {}
	for b = 0, 2 do for i = 1, 5 do table.insert(z, { w.z("Bauch", "q", V(0.44, 1.5 - b * 0.25, 0.04), CF(), CYAN, M.Neon, 0.45), b, i }) end end
	w.immer(function(t)
		for _, e in z do
			local b, i = e[2] :: number, e[3] :: number
			local x = (i - 3) * 0.42
			local y = sin(t * 1.3 + i * 0.8 + b * 2) * 0.18
			w.stell(e[1], CF(x, 0.65 + b * 0.2 + y, 1.1 + b * 0.16 + sin(t * 1.7 + i + b) * 0.12) * W(0, cos(t * 1.7 + i + b) * 0.4, 0))
			if e[1] then (e[1] :: any).teil.Color = Color3.fromHSV(0.38 + 0.2 * (0.5 + 0.5 * sin(t * 0.7 + i * 0.5 + b)) + b * 0.06, 0.75, 1) end
		end
	end)
	w.teilchen("funke", C(130, 255, 210), C(150, 110, 255), 6)
	w.leuchten(C(80, 255, 190))
end
BAU["Pixel"] = function(w: Bauer)
	local f = { C(255, 90, 78), C(110, 226, 110), C(80, 160, 255), GELB, WEISS }
	local l = flecken(w, 14, "q", V(0.2, 0.2, 0.08), f, nil, nil, V(0.1, 0.1, 0))
	w.immer(function(t) for i, p in l do p.Color = f[(floor(t * 2.5) + i * 3) % 5 + 1] end end)
	local z = {}
	for i = 1, 8 do table.insert(z, w.z("Bauch", "q", V(0.2, 0.2, 0.2), CF(), f[i % 5 + 1], M.Neon)) end
	w.immer(function(t)
		local k = floor(t * 6) / 6 -- ruckt wie ein altes Videospiel
		for i, x in z do w.stell(x, W(0, i * PI / 4 + k, 0) * CF(0, -0.4 + floor(3 * sin(k * 2 + i)) * 0.2, -1.4)) end
	end)
end
BAU["Schokolade"] = function(w: Bauer)
	local kara = C(238, 168, 70)
	for i = 1, 8 do w.b("Bauch", "e", V(0.24, 0.34 + zuf(i) * 0.4, 0.2), W(0, i * PI / 4, 0) * CF(0, 0.46 - zuf(i) * 0.15, -0.5), kara) end
	if not w.hut then
		w.b("Kuppel", "e", V(1.12, 0.5, 1.12), CF(0, 0.44, 0), kara)
		for i = 1, 5 do w.b("Kuppel", "e", V(0.2, 0.5, 0.2), W(0, i * 2 * PI / 5 + 0.6, 0) * CF(0, 0.26, -0.5), kara) end
	end
	flecken(w, 6, "e", V(0.2, 0.14, 0.12), C(250, 226, 180), nil, function(i) return i end, nil, 2)
	-- Karamell tropft langsam an den Schultern herunter
	for n, an in { "PanzerL", "PanzerR", "SchieneL", "SchieneR" } do
		local z = w.z(an, "e", V(0.14, 0.24, 0.14), CF(), kara)
		w.immer(function(t)
			local k = (t * 0.35 + n * 0.27) % 1
			w.stell(z, CF(0, 0.3 - k * k * 0.75, if n > 2 then -0.1 else -0.36))
			if z then z.teil.Transparency = max(0, k * 5 - 4) end
		end)
	end
end
BAU["Ozean"] = function(w: Bauer)
	-- Wellen laufen um den Körper, eine Flosse, Blasen
	local z = {}
	for b = 0, 1 do for i = 1, 8 do table.insert(z, { w.z("Bauch", "e", V(0.7, 0.16, 0.14), CF(), if b == 0 then C(90, 216, 255) else WEISS, if b == 0 then M.Neon else M.SmoothPlastic, 0.15), i * PI / 4 + b * 0.4, b }) end end
	w.immer(function(t)
		for _, e in z do
			local a, b = e[2] :: number, e[3] :: number
			w.stell(e[1], W(0, a + t * (0.5 + b * 0.3), 0) * CF(0, -0.2 + b * 0.12 + sin(a * 3 + t * 3) * 0.12, -0.98 - b * 0.1))
		end
	end)
	w.b("Tornisterdeckel", "w", V(0.1, 0.9, 0.7), CF(0, 0.3, 0.36), C(30, 110, 220))
	w.teilchen("funke", C(190, 240, 255), CYAN, 6)
end
BAU["Magmariss"] = function(w: Bauer)
	local l = {}
	for _, p in flecken(w, 12, "q", V(0.07, 0.3, 0.05), ORANGE, M.Neon, function(i) return 0.6 + zuf(i) end, V(0, 0.08, 0)) do table.insert(l, p) end
	for _, p in flecken(w, 12, "q", V(0.06, 0.28, 0.05), ORANGE, M.Neon, function(i) return -0.7 - zuf(i) end, V(0.05, -0.1, 0)) do table.insert(l, p) end
	lauf(w, l, C(110, 24, 6), C(255, 170, 40), 7)
	w.teilchen("feuer", C(255, 110, 20), C(80, 10, 0), 4)
	w.leuchten(C(255, 90, 20))
end
BAU["Zuckerwatte"] = function(w: Bauer)
	wattebausch(w, { C(255, 176, 220), C(170, 220, 255) })
	if not w.hut then for i, e in { V(0, 0.72, 0), V(0.26, 0.56, 0.1), V(-0.26, 0.56, 0.1), V(0, 0.94, 0.02) } do w.b("Kuppel", "k", V(1, 1, 1) * (0.62 - (if i == 4 then 0.24 else 0)), CF(e), if i % 2 == 0 then C(170, 220, 255) else C(255, 176, 220)) end end
	w.teilchen("funke", C(255, 190, 235), C(180, 220, 255), 6)
end
BAU["Gewitter"] = function(w: Bauer)
	wattebausch(w, { C(74, 70, 104), C(96, 92, 130), C(54, 50, 80) })
	local licht = w.leuchten(C(170, 190, 255))
	blitze(w, { { "Bauch", V(-1.2, 0.5, 0), V(-0.9, -1.4, -0.3) }, { "Bauch", V(1.2, 0.5, 0), V(1, -1.3, 0.3) }, { "Kuppel", V(-0.7, 0.4, 0.3), V(0.7, 0.5, 0.3) } }, C(220, 230, 255), licht)
end
BAU["Kaktus"] = function(w: Bauer)
	flecken(w, 17, "q", V(0.05, 0.05, 0.34), C(240, 236, 200), nil, nil, V(0.08, 0.06, -0.12))
	if not w.hut then
		for i = 1, 6 do
			-- die Blüte öffnet und schließt sich
			local z = w.z("Kuppel", "e", V(0.26, 0.09, 0.42), CF(), PINK)
			w.immer(function(t) w.stell(z, CF(0, 0.72, 0) * W(0, i * PI / 3, 0) * W(0.6 + sin(t * 1.3) * 0.55, 0, 0) * CF(0, 0, -0.22)) end)
		end
		w.b("Kuppel", "k", V(0.2, 0.2, 0.2), CF(0, 0.8, 0), GELB, M.Neon)
	end
end
BAU["Honigwabe"] = function(w: Bauer)
	pulsen(w, flecken(w, 16, "z", V(0.05, 0.26, 0.26), GELB, M.Neon, nil, nil), C(255, 170, 20), C(255, 226, 110), 2, 0.7)
	-- drei Bienen schwirren um den Roboter
	for n = 1, 3 do
		local k = w.z("Bauch", "e", V(0.2, 0.2, 0.32), CF(), C(255, 200, 30))
		local st = w.z("Bauch", "e", V(0.21, 0.21, 0.09), CF(), SCHWARZ)
		local f = w.z("Bauch", "e", V(0.5, 0.03, 0.16), CF(), WEISS, M.Glass, 0.35)
		w.immer(function(t)
			local a = t * (1.7 + n * 0.2) + n * 2.1
			local cf = W(0, a, 0) * CF(0, 0.4 + sin(t * 3 + n * 2) * 0.4, -1.35 - 0.15 * sin(t * 2.2 + n)) * W(0, PI / 2, sin(t * 5 + n) * 0.3)
			w.stell(k, cf)
			w.stell(st, cf * CF(0, 0, 0.03))
			w.stell(f, cf * CF(0, 0.12, 0) * W(0, 0, sin(t * 50) * 0.5))
		end)
	end
end
BAU["Schachbrett"] = function(w: Bauer)
	for _, v in { V(-0.13, 0.11, 0), V(0.13, -0.11, 0) } do flecken(w, 11, "q", V(0.24, 0.2, 0.05), SCHWARZ, M.Marble, nil, v) end
	krone(w, C(250, 226, 160), C(255, 214, 120))
end
BAU["Tiger"] = function(w: Bauer)
	flecken(w, 17, "e", V(0.56, 0.11, 0.05), C(255, 138, 26), nil, function(i) return if i % 2 == 0 then 0.35 else -0.35 end)
	ohren(w, "k", V(0.4, 0.4, 0.26), C(255, 138, 26), WEISS, 0.44, 0.58)
	schwanz(w, 5, 0.22, { C(255, 138, 26), SCHWARZ })
end
BAU["Sternbild"] = function(w: Bauer)
	-- Sterne mit Linien dazwischen; einer nach dem anderen leuchtet auf
	flecken(w, 9, "q", V(0.025, 0.46, 0.04), C(120, 150, 230), M.Neon, function(i) return 0.8 + zuf(i) end)
	lauf(w, flecken(w, 12, "q", V(0.13, 0.13, 0.07), WEISS, M.Neon, function() return PI / 4 end, V(0.14, 0.12, 0)), C(110, 130, 220), WEISS, 3)
	kreisen(w, "Kuppel", { { "q", V(0.2, 0.2, 0.06), GELB, M.Neon }, { "q", V(0.14, 0.14, 0.06), WEISS, M.Neon }, { "q", V(0.14, 0.14, 0.06), WEISS, M.Neon } }, 1.05, 0.35, 0.9, W(0.3, 0, 0.2), 2)
	w.teilchen("funke", C(210, 225, 255), nil, 5)
end
BAU["Holzkiste"] = function(w: Bauer)
	local eisen = C(86, 90, 104)
	for _, n in { "BrustL", "BrustR", "Tornisterdeckel" } do
		local z = if n == "Tornisterdeckel" then 0.06 else -0.1
		for _, x in { -0.27, 0.27 } do for _, y in { -0.2, 0.2 } do w.b(n, "q", V(0.13, 0.13, 0.06), CF(x, y, z), eisen, M.Metal) end end
		w.b(n, "q", V(0.6, 0.1, 0.04), CF(0, 0, z) * W(0, 0, 0.6), C(110, 66, 28), M.Wood)
	end
	for _, n in { "PanzerL", "PanzerR" } do w.b(n, "e", V(0.62, 0.12, 0.9), CF(0, 0.02, 0), eisen, M.Metal) end
	if not w.hut then
		-- offener Kistendeckel auf dem Kopf, klappt ab und zu auf; innen leuchtet es
		w.b("Kuppel", "q", V(0.7, 0.1, 0.7), CF(0, 0.66, 0), GELB, M.Neon)
		local d = w.z("Kuppel", "q", V(0.86, 0.16, 0.86), CF(), C(150, 92, 42), M.WoodPlanks)
		w.immer(function(t) w.stell(d, CF(0, 0.72, 0.4) * W(max(0, sin(t * 1.1)) * 0.7, 0, 0) * CF(0, 0.04, -0.4)) end)
	end
end
BAU["Graffiti"] = function(w: Bauer)
	local f = { C(255, 60, 122), C(60, 236, 255), C(255, 226, 60), C(120, 255, 90), C(180, 90, 255) }
	local l = flecken(w, 16, "e", V(0.4, 0.24, 0.05), f, M.Neon, function(i) return zuf(i) * 3 end)
	flecken(w, 8, "e", V(0.05, 0.3, 0.05), f, M.Neon, nil, V(0.08, -0.16, 0))
	w.immer(function(t) for i, p in l do p.Color = (f[(floor(t * 0.6) + i) % 5 + 1]):Lerp(f[(floor(t * 0.6) + i + 1) % 5 + 1], math.clamp((t * 0.6 % 1) * 3 - 2, 0, 1)) end end)
	w.teilchen("rauch", PINK, CYAN, 4)
end
BAU["Geburtstagstorte"] = function(w: Bauer)
	local kf = { PINK, CYAN, GELB }
	local fl = {}
	local function kerze(an: string, x: number, y: number, z: number, i: number)
		w.b(an, "z", V(0.42, 0.12, 0.12), CF(x, y, z) * W(0, 0, PI / 2), kf[i % 3 + 1])
		local f = w.z(an, "e", V(0.13, 0.24, 0.13), CF(), C(255, 190, 60), M.Neon)
		if f then table.insert(fl, { f, CF(x, y + 0.33, z) }) end
	end
	if not w.hut then
		w.b("Kuppel", "z", V(0.3, 1.1, 1.1), CF(0, 0.56, 0) * W(0, 0, PI / 2), WEISS)
		for i = 1, 3 do kerze("Kuppel", cos(i * 2.1) * 0.3, 0.88, sin(i * 2.1) * 0.3, i) end
	end
	kerze("PanzerL", -0.05, 0.52, 0, 1)
	kerze("PanzerR", 0.05, 0.52, 0, 2)
	w.immer(function(t) for i, e in fl do w.stell(e[1], (e[2] :: CFrame) * W(sin(t * 9 + i) * 0.2, 0, sin(t * 11 + i * 2) * 0.2) * CF(0, sin(t * 17 + i) * 0.02, 0)) end end)
	flecken(w, 14, "q", V(0.05, 0.18, 0.05), { PINK, CYAN, GELB, LILA, GRUEN }, nil, function(i) return zuf(i) * 3 end)
	w.teilchen("quadrat", PINK, CYAN, 5, { fall = true })
end
BAU["Schaltkreis"] = function(w: Bauer)
	local l = {}
	for _, v in { { V(0.05, 0.4, 0.04), V(-0.12, 0, 0) }, { V(0.24, 0.05, 0.04), V(0, -0.16, 0) } } do
		for _, p in flecken(w, 11, "q", v[1], GRUEN, M.Neon, nil, v[2]) do table.insert(l, p) end
	end
	lauf(w, l, C(20, 90, 50), C(150, 255, 180), 9)
	w.b("Tornisterdeckel", "q", V(0.36, 0.36, 0.08), CF(0, 0, 0.07), C(24, 28, 34))
	kreisen(w, "Bauch", { { "q", V(0.1, 0.1, 0.1), GRUEN, M.Neon }, { "q", V(0.1, 0.1, 0.1), GELB, M.Neon } }, 1.2, 0.4, 2.6, W(0.5, 0, 0))
end
BAU["Lavalampe"] = function(w: Bauer)
	-- Glasröhren auf den Schultern und am Rücken, darin steigen Blasen
	local f = { C(255, 120, 40), C(255, 70, 160), C(255, 200, 60) }
	for n, e in { { "Bauch", V(-0.34, 0.4, 1.06), 1.3, 0.42 }, { "Bauch", V(0.34, 0.4, 1.06), 1.3, 0.42 }, { "PanzerL", V(0, 0.62, 0), 0.8, 0.36 }, { "PanzerR", V(0, 0.62, 0), 0.8, 0.36 } } do
		local lang, d = e[3] :: number, e[4] :: number
		w.b(e[1] :: string, "z", V(lang, d, d), CF(e[2] :: Vector3) * W(0, 0, PI / 2), C(210, 180, 255), M.Glass, 0.6)
		for i = 1, 3 do
			local g = d * (0.75 - i * 0.12)
			local z = w.z(e[1] :: string, "k", V(g, g, g), CF(), f[i], M.Neon)
			w.immer(function(t) w.stell(z, CF(e[2] :: Vector3) * CF(0, sin(t * (0.5 + i * 0.17) + i * 2 + n) * lang * 0.38, 0)) end)
		end
	end
	w.leuchten(C(255, 110, 90))
end
BAU["Holo-Glitzer"] = function(w: Bauer)
	regenbogen(w, 0.2, 0.32, 1)
	w.b("Bauch", "e", V(1.86, 1.5, 1.36), CF(), C(220, 190, 255), M.ForceField, 0.2)
	kreisen(w, "Bauch", { { "q", V(0.3, 0.3, 0.03), WEISS, M.Glass, 0.2 }, { "q", V(0.24, 0.24, 0.03), PINK, M.Neon }, { "q", V(0.3, 0.3, 0.03), CYAN, M.Glass, 0.2 }, { "q", V(0.24, 0.24, 0.03), LILA, M.Neon } }, 1.45, 0.2, 0.8, W(0.2, 0, 0.3), 2)
	w.teilchen("funke", C(255, 200, 255), C(190, 240, 255), 12)
	w.schweif(C(255, 170, 240), C(160, 230, 255))
end
BAU["Plasmakern"] = function(w: Bauer)
	local kern = w.z("Bauch", "k", V(0.62, 0.62, 0.62), CF(), WEISS, M.Neon)
	w.b("Bauch", "k", V(0.92, 0.92, 0.92), CF(0, 0.1, 1.2), C(120, 90, 255), M.ForceField, 0.1)
	w.immer(function(t)
		w.stell(kern, CF(0, 0.1 + sin(t * 2) * 0.04, 1.2))
		if kern then kern.teil.Color = C(140, 90, 255):Lerp(C(200, 250, 255), 0.5 + 0.5 * sin(t * 6)) end
	end)
	for i = 0, 2 do kreisen(w, "Bauch", { { "k", V(0.18, 0.18, 0.18), wert({ CYAN, LILA, PINK }, i + 1), M.Neon }, { "k", V(0.12, 0.12, 0.12), WEISS, M.Neon } }, 1.45, 0, 3 + i * 0.4, W(PI / 3 * (i - 1), 0, 0.5)) end
	pulsen(w, flecken(w, 11, "q", V(0.06, 0.4, 0.05), CYAN, M.Neon, function(i) return zuf(i) * 2 end), C(90, 50, 220), CYAN, 6, 0.6)
	w.teilchen("funke", CYAN, LILA, 8)
	w.leuchten(C(130, 170, 255))
end
BAU["Drachenglut"] = function(w: Bauer)
	fluegel(w, 4, 1.7, { C(150, 34, 12), C(255, 96, 20), C(120, 24, 10) }, nil, 2.2)
	schwanz(w, 5, 0.3, C(190, 50, 14), C(255, 190, 60))
	if not w.hut then for _, s in { -1, 1 } do for i = 0, 1 do w.b("Kuppel", "e", V(0.2 - i * 0.06, 0.5, 0.2 - i * 0.06), CF((0.42 + i * 0.12) * s, 0.62 + i * 0.36, 0.1 + i * 0.12) * W(0.4, 0, -0.35 * s), if i == 0 then C(60, 30, 24) else ORANGE, if i == 0 then nil else M.Neon) end end end
	w.teilchen("feuer", ORANGE, C(140, 20, 0), 10)
	w.leuchten(C(255, 110, 20))
end
BAU["Schwarzes Loch"] = function(w: Bauer)
	local mitte = V(0, 0.5, 1.35)
	w.b("Bauch", "k", V(0.8, 0.8, 0.8), CF(mitte), C(0, 0, 0))
	for n, r in { 0.62, 0.86 } do
		local z = {}
		for i = 1, 9 do table.insert(z, w.z("Bauch", "q", V(r * 0.7, 0.04, 0.17), CF(), C(255, 150, 60), M.Neon)) end
		w.immer(function(t)
			for i, x in z do
				local a = i * 2 * PI / 9 + t * (3.4 - n)
				w.stell(x, CF(mitte) * W(0.5, 0, 0.35) * W(0, a, 0) * CF(0, 0, -r))
				if x then x.teil.Color = C(120, 40, 220):Lerp(C(255, 190, 110), 0.5 + 0.5 * sin(a)) end
			end
		end)
	end
	kreisen(w, "Bauch", { { "q", V(0.16, 0.16, 0.16), C(80, 60, 110) }, { "q", V(0.12, 0.12, 0.12), C(110, 80, 150) }, { "q", V(0.14, 0.14, 0.14), LILA, M.Neon } }, 1.5, 0, -1.1, W(0.4, 0, 0), 3)
	w.teilchen("funke", C(190, 100, 255), C(255, 150, 60), 9)
	w.leuchten(LILA)
	w.schweif(LILA, C(20, 0, 50))
end
BAU["Hochspannung"] = function(w: Bauer)
	for _, s in { -1, 1 } do
		local an = if s < 0 then "PanzerL" else "PanzerR"
		for i = 0, 2 do w.b(an, "z", V(0.09, 0.46 - i * 0.07, 0.46 - i * 0.07), CF(0, 0.42 + i * 0.16, 0) * W(0, 0, PI / 2), C(220, 140, 70), M.Metal) end
		w.b(an, "k", V(0.3, 0.3, 0.3), CF(0, 0.94, 0), C(150, 210, 255), M.Neon)
	end
	local licht = w.leuchten(C(110, 190, 255))
	blitze(w, { { "Bauch", V(-1.2, 1.25, 0), V(1.2, 1.25, 0) }, { "Bauch", V(-1.2, 1.25, 0), V(-0.3, 1.5, 0.2) }, { "Bauch", V(1.2, 1.25, 0), V(0.3, 1.5, 0.2) }, { "Bauch", V(-1.1, 0, -0.5), V(0, 0.1, -0.75) } }, C(190, 230, 255), licht)
	pulsen(w, flecken(w, 8, "q", V(0.07, 0.4, 0.05), CYAN, M.Neon, function(i) return if i % 2 == 0 then 0.5 else -0.5 end), C(30, 60, 160), C(150, 220, 255), 8, 0.9)
	w.teilchen("funke", C(170, 220, 255), nil, 6)
end
BAU["Titan"] = function(w: Bauer)
	for _, n in { "PanzerL", "PanzerR" } do
		local s = if n == "PanzerL" then -1 else 1
		for i = 0, 1 do w.b(n, "q", V(0.12, 0.5, 0.86 - i * 0.2), CF((0.24 + i * 0.13) * s, 0.02 - i * 0.12, 0) * W(0, 0, 0.3 * s), C(70, 78, 94), M.DiamondPlate) end
		w.b(n, "q", V(0.5, 0.1, 0.2), CF(0, 0.38, 0), ROT, M.Neon)
	end
	for _, n in { "BrustL", "BrustR" } do w.b(n, "q", V(0.5, 0.36, 0.06), CF(0, 0, -0.11), C(50, 56, 70), M.DiamondPlate) end
	-- rotes Suchlicht wandert über das Gesicht
	local a = w.z("Kuppel", "q", V(0.26, 0.09, 0.06), CF(), ROT, M.Neon)
	w.b("Kuppel", "q", V(0.96, 0.14, 0.06), CF(0, 0.06, -0.68), C(30, 6, 8))
	w.immer(function(t) w.stell(a, CF(sin(t * 2.6) * 0.32, 0.06, -0.72)) end)
	pulsen(w, flecken(w, 4, "q", V(0.3, 0.05, 0.05), ROT, M.Neon, nil, nil, 7), C(90, 10, 14), C(255, 70, 60), 3, 0.6)
	w.teilchen("rauch", C(150, 154, 166), nil, 3)
end
BAU["Bronzeveteran"] = function(w: Bauer)
	umhang(w, C(120, 60, 30), C(255, 190, 110))
	krone(w, C(214, 142, 84), C(255, 170, 90))
	for i, f in { ROT, GOLD, BLAU } do w.b("BrustL", "z", V(0.05, 0.15, 0.15), CF(-0.18 + (i - 1) * 0.18, -0.04, -0.12) * W(0, PI / 2, 0), f, M.Neon) end
end
BAU["Silberwache"] = function(w: Bauer)
	umhang(w, C(40, 74, 170), C(200, 226, 255))
	if not w.hut then for i = 0, 4 do w.b("Kuppel", "e", V(0.16, 0.6 - i * 0.05, 0.28), CF(0, 0.84 - i * i * 0.035, -0.24 + i * 0.2) * W(0.3 + i * 0.22, 0, 0), C(70, 120, 230)) end end
	flecken(w, 7, "q", V(0.2, 0.2, 0.06), C(190, 220, 255), M.Neon, function() return PI / 4 end)
	w.teilchen("funke", C(220, 236, 255), nil, 4)
end
BAU["Goldritter"] = function(w: Bauer)
	umhang(w, C(150, 20, 30), GOLD)
	ring(w, "Kuppel", 10, 0.6, 0.08, 1.05, 1, { GELB, C(255, 246, 200) })
	flecken(w, 7, "q", V(0.18, 0.18, 0.06), C(255, 80, 70), M.Neon, function() return PI / 4 end)
	w.teilchen("funke", C(255, 230, 140), nil, 7)
	w.leuchten(C(255, 210, 110))
end
local function juwel(a: Color3, b: Color3): (Bauer) -> ()
	return function(w: Bauer)
		kristalle(w, a, b)
		local sp = {}
		for i = 1, 4 do table.insert(sp, { "q", V(0.15, 0.36, 0.15), if i % 2 == 0 then a else b, if i % 2 == 0 then M.Glass else M.Neon }) end
		kreisen(w, "Bauch", sp, 1.5, 0.1, 1.1, W(0.25, 0, 0.15), 1.5)
		w.teilchen("funke", b, a, 7)
		w.leuchten(b)
	end
end
BAU["Smaragdgarde"] = juwel(C(20, 170, 90), C(110, 255, 170))
BAU["Saphirkern"] = function(w: Bauer)
	juwel(C(30, 90, 220), C(130, 200, 255))(w)
	ring(w, "Bauch", 8, 0.52, 0.06, 0.02, 2, { C(130, 200, 255), C(30, 90, 220) }, CF(0, 0, -0.78) * W(PI / 2, 0, 0))
end
BAU["Amethystmantel"] = function(w: Bauer)
	umhang(w, C(84, 30, 140), C(224, 176, 255))
	kristalle(w, C(140, 60, 220), C(225, 160, 255))
	w.teilchen("funke", C(224, 176, 255), LILA, 8)
	w.leuchten(C(200, 120, 255))
end
BAU["Rubinfürst"] = function(w: Bauer)
	umhang(w, C(120, 6, 26), C(255, 211, 106))
	krone(w, C(255, 211, 106), C(255, 60, 90))
	flecken(w, 9, "q", V(0.2, 0.2, 0.08), C(255, 50, 80), M.Neon, function() return PI / 4 end)
	w.teilchen("funke", C(255, 130, 150), C(255, 211, 106), 7)
	w.leuchten(C(255, 70, 100))
end
BAU["Zwielicht"] = function(w: Bauer)
	-- Sonne und Mond umkreisen den Roboter, der Lack wandert zwischen Tag und Nacht
	kreisen(w, "Bauch", { { "k", V(0.46, 0.46, 0.46), C(255, 170, 60), M.Neon }, { "k", V(0.4, 0.4, 0.4), C(200, 215, 255), M.Neon } }, 1.6, 0.4, 0.9, W(0.3, 0, 0.25))
	local tag, nacht = C(255, 120, 90), C(24, 18, 70)
	if not w.team then w.immer(function(t) for i, p in w.lack do p.Color = nacht:Lerp(tag, max(0, sin(t * 0.9 + i * 0.12)) ^ 2 * 0.8) end end) end
	pulsen(w, flecken(w, 12, "k", V(0.08, 0.08, 0.08), WEISS, M.Neon, nil, V(0.12, 0.1, 0)), WEISS, C(70, 50, 150), 2.6, 1.9)
	w.teilchen("funke", C(255, 190, 120), C(150, 130, 255), 7)
	w.schweif(C(255, 140, 80), C(80, 60, 200))
end
BAU["Frostkaiser"] = function(w: Bauer)
	krone(w, C(200, 240, 255), C(120, 220, 255), M.Ice)
	kristalle(w, C(190, 236, 255), C(130, 220, 255))
	umhang(w, C(60, 130, 190), WEISS)
	w.teilchen("quadrat", WEISS, EIS, 10, { fall = true })
	w.leuchten(C(150, 225, 255))
end
BAU["Ewige Legende"] = function(w: Bauer)
	fluegel(w, 5, 1.75, { C(255, 214, 110), C(255, 160, 40), C(255, 236, 170) }, M.Neon, 1.8, 0.1)
	ring(w, "Kuppel", 10, 0.62, 0.08, 1.05, 1.4, { C(255, 226, 130), C(255, 150, 40) })
	lauf(w, flecken(w, 12, "q", V(0.07, 0.46, 0.05), GOLD, M.Neon, function(i) return zuf(i) * 2.4 end), C(150, 84, 10), C(255, 240, 180), 7)
	w.teilchen("feuer", C(255, 200, 80), C(255, 90, 10), 9)
	w.leuchten(C(255, 190, 70), 1.3)
	w.schweif(C(255, 230, 140), C(255, 90, 10))
end
-- ---------- Drachenfürst (mythisch, nur aus dem Pass+) ----------
-- Schwarzer und blutroter Panzer mit Glut darunter, Schwingen aus glühenden Klingen, Hörner, brennende Augen, Stachelschwanz. Alles atmet in derselben
-- Glut, und alle paar Sekunden bricht sie aus: Die Schwingen reißen auf, die Adern laufen hell an.
-- Gebaut wird paarweise vom Wichtigsten zum Feinsten: Auf „Niedrig“ bleiben Hörner und zwei Klingen je Seite, ab „Mittel“ kommen Glut, Augenfeuer und Dornen dazu.
local GLUTTEILE: { [string]: number } = { Brustlicht = 0, Ader = 0.12, AugeL = 0.05, AugeR = 0.05, Rueckenlicht = 0.1, Guertelstreifen = 0.3, Schulterlicht = 0.25, Ohrlicht = 0.1, Handgelenk = 0.5, Beinlicht = 0.6, Sohle = 0.75, Duesenglut = 0.15, Antennenkugel = 0 }
-- Lackteile in Schwarz statt Rot: So liegen die Platten wie Schuppen abwechselnd übereinander
local NACHT: { [string]: boolean } = { Helmkamm = true, Kragen = true, Kinn = true, Ohrfinne = true, Schurz = true, SchenkelL = true, SchenkelR = true, ArmschieneL = true, ArmschieneR = true, Stiefelkappe = true, Tornisterdeckel = true, Bauch = true }
BAU["Drachenfürst"] = function(w: Bauer)
	local OBSIDIAN, BLUT, GLUT, HELL = C(26, 17, 21), C(150, 8, 22), C(255, 58, 14), C(255, 196, 92)
	local lackteil = if w.team then w.figur:FindFirstChild("PanzerL") else nil
	if lackteil and lackteil:IsA("BasePart") then BLUT, GLUT = lackteil.Color:Lerp(SCHWARZ, 0.25), lackteil.Color:Lerp(WEISS, 0.3) end -- im Team: alles in der Teamfarbe
	-- Ausbruch: 0 = ruhige Glut, 1 = alles steht in Flammen (alle 7 Sekunden, schnell auf, langsam aus)
	local function ausbruch(t: number): number
		local x = t % 7
		return if x < 0.35 then x / 0.35 elseif x < 1.9 then 1 - (x - 0.35) / 1.55 else 0
	end
	local glut: { { any } } = {} -- Teil, Versatz der Welle, Grundhitze, Farbe beim Bau
	local function glueht(p: any, versatz: number, heiss: number?)
		if p then table.insert(glut, { p, versatz, heiss or 0, p.Color }) end
	end
	-- Ohne Team trägt der Panzer sein eigenes Muster und glüht selbst (kostet kein einziges Teil); im Team bleiben Lack und Lichter in der Teamfarbe
	if not w.team then
		for _, p in w.lack do p.Color = if NACHT[p.Name] then OBSIDIAN else BLUT end
		for _, p in w.figur:GetChildren() do
			local v = GLUTTEILE[p.Name]
			if v and p:IsA("BasePart") then glueht(p, v, if v <= 0.05 then 0.5 else 0) end -- Augen und Brustlicht brennen am hellsten
			if (p.Name == "Antenne" or p.Name == "Antennenkugel") and p:IsA("BasePart") then p.Transparency = 1 end -- statt der Antenne trägt er Hörner
		end
	end
	-- Schwingen: jede Klinge ist ein dunkler Keil, darin steckt dieselbe Form etwas größer und dünner aus Glut – zu sehen ist nur ihre glühende Kante
	local KLINGEN = { { 2.6, 0.72, 1.1 }, { 2.4, 0.78, 0.6 }, { 1.95, 0.72, 0.12 } } -- Länge, Breite am Ansatz, Winkel nach oben
	local schwinge: { { any } } = {}
	local function klinge(i: number, kante: boolean)
		for _, s in { -1, 1 } do
			local k = KLINGEN[i]
			local g = if kante then V(0.05, k[2] + 0.14, k[1] + 0.3) else V(0.11, k[2], k[1])
			local z = w.z("Bauch", "w", g, CF(), if kante then GLUT else (if i == 2 then BLUT else OBSIDIAN), if kante then M.Neon else M.Metal)
			if z then
				table.insert(schwinge, { z, s, i, k })
				if kante then glueht(z.teil, 0.2 + i * 0.12) else z.teil.Reflectance = 0.1 end
			end
		end
	end
	local function paar(f: (number, string) -> ())
		f(-1, "L")
		f(1, "R")
	end
	-- Hörner: nach außen geschwungen, mit derselben glühenden Kante
	local function horn(kante: boolean)
		if w.hut then return end
		paar(function(s)
			local lage = CF(0.4 * s, 0.42, 0.02) * W(0.3, 0, 0) * W(0, 0, -0.42 * s) * W(PI / 2, 0, 0) * W(0, 0, -PI / 2 * s)
			if kante then
				glueht(w.b("Kuppel", "w", V(0.06, 0.46, 1.5), lage * CF(0, 0, -0.7), GLUT, M.Neon), 0.05)
			else
				w.b("Kuppel", "w", V(0.2, 0.36, 1.3), lage * CF(0, 0, -0.62), OBSIDIAN, M.Metal)
			end
		end)
	end
	-- Dorn auf der Schulter: zeigt nach außen oben
	local function dorn(g: Vector3, y: number, z: number, schraeg: number, farbe: Color3, mat: Enum.Material)
		paar(function(s, seite)
			local p = w.b("Panzer" .. seite, "w", g, CF(0.06 * s, y, z) * W(0, 0, -schraeg * s) * W(PI / 2, 0, 0) * W(0, 0, -PI / 2 * s) * CF(0, 0, -g.Z / 2), farbe, mat)
			if mat == M.Neon then glueht(p, 0.25) end
		end)
	end
	horn(false)
	klinge(1, w.stufe == 1) -- auf „Niedrig“ ist sonst kein Platz für Glut: Dort glüht die oberste Klinge ganz
	klinge(2, false)
	-- ab „Mittel“
	klinge(1, true)
	klinge(2, true)
	horn(true)
	dorn(V(0.22, 0.34, 0.95), 0.12, -0.1, 0.62, OBSIDIAN, M.Metal)
	-- ab „Hoch“
	klinge(3, false)
	klinge(3, true)
	-- Augenfeuer: lodert von jedem Auge schräg nach oben außen
	paar(function(s) glueht(w.b("Kuppel", "w", V(0.06, 0.2, 0.52), CF(0.26 * s, 0.05, -0.7) * W(0, 0.5 * s, 0) * W(0, 0, 0.75 * s) * W(0, -PI / 2 * s, 0) * CF(0, 0, -0.22), GLUT, M.Neon), 0, 0.5) end)
	dorn(V(0.14, 0.24, 0.8), 0.06, 0.22, 1.0, GLUT, M.Neon)
	paar(function(_, seite) w.b("Schiene" .. seite, "w", V(0.16, 0.2, 0.5), CF(0, 0.2, -0.1) * W(PI / 2 - 0.5, 0, 0) * CF(0, 0, -0.16), OBSIDIAN, M.Metal) end)
	-- Schwanz: vier Glieder und eine glühende Speerspitze
	local schwanzteile = {}
	for i = 1, 4 do table.insert(schwanzteile, w.z("Bauch", "w", V(0.4 - i * 0.06, 0.34 - i * 0.05, 0.62), CF(), if i % 2 == 0 then BLUT else OBSIDIAN, M.Metal)) end
	paar(function(s)
		local z = w.z("Bauch", "w", V(0.06, 0.26, 0.6), CF(), GLUT, M.Neon)
		if z then glueht(z.teil, 0.8) end
		table.insert(schwanzteile, z)
	end)
	w.immer(function(t, v)
		local auf = ausbruch(t)
		local schlag = sin(t * (1.7 + v * 0.1)) * 0.1 + auf * 0.2
		for _, e in schwinge do
			local s, i, k = e[2] :: number, e[3] :: number, e[4] :: any
			local hoch = k[3] + schlag * (1.2 - i * 0.2) - math.min(0.35, v * 0.015) * i * 0.5
			w.stell(e[1], CF(0.24 * s, 0.66 - i * 0.14, 1.0 + i * 0.07) * W(0, -(PI / 2 + 0.36 - auf * 0.2) * s, 0) * W(hoch, 0, 0) * W(0, 0, PI) * CF(0, k[2] / 2 - 0.12, -k[1] / 2 + 0.1))
		end
		local cf = CF(0, -0.72, 0.42) * W(0.35, 0, 0)
		for i, x in schwanzteile do
			if i <= 4 then
				cf = cf * W(0.2, sin(t * 2.6 - i * 0.7) * 0.26, 0) * CF(0, 0, 0.42)
				w.stell(x, cf * W(0, PI, 0) * CF(0, 0, 0))
			else
				w.stell(x, cf * CF(0, 0, 0.5) * W(0, PI, 0) * W(0, 0, if i == 5 then PI / 2 else -PI / 2) * CF(0, 0.13, 0))
			end
		end
	end)
	w.immer(function(t)
		local auf = ausbruch(t)
		for _, e in glut do
			local welle = 0.5 + 0.5 * sin((t * 0.55 - e[2]) * 2 * PI)
			-- Im Team glühen die Kanten in der Farbe, die sie beim Bau bekommen haben (große Flächen: Teamfarbe)
			e[1].Color = if w.team then (e[4] :: Color3):Lerp(SCHWARZ, 0.4 * (1 - welle)):Lerp(WEISS, auf * 0.45) else BLUT:Lerp(GLUT, 0.35 + 0.65 * welle):Lerp(HELL, max(auf, e[3] + welle * welle * 0.35))
		end
	end)
	w.teilchen("feuer", GLUT, C(120, 0, 12), 12)
	w.leuchten(C(255, 50, 20), 1.3)
	w.schweif(C(255, 120, 40), C(120, 0, 16))
end
S.BAU, S.GRUND = BAU, GRUND

-- ---------- Anziehen ----------
export type Kleid = { ordner: Folder, bild: (number, number) -> (), funken: { any }, licht: { any }, anzahl: number, sichtbar: (boolean) -> () }
-- stufe 1–3 wie die Grafikstufe; still = steht im Menü (Viewport): keine Funken, kein Licht, Teile werden gesetzt statt über Gelenke bewegt
-- (gelenke = auch dort Gelenke: für Roboter in einem WorldModel, die sich bewegen)
function S.anziehen(figur: Model, nr: number, stufe: number, still: boolean?, gelenke: boolean?): Kleid?
	local starr = still and not gelenke
	local alt = figur:FindFirstChild("SkinBild")
	if alt then alt:Destroy() end
	local n = name(nr)
	local bau = n and BAU[n]
	if not bau then return nil end
	local ordner = Instance.new("Folder")
	ordner.Name = "SkinBild"
	local mass = figur:GetAttribute("Mass")
	local s: number = if type(mass) == "number" then mass else 1
	local grenze = S.HOECHSTENS[math.clamp(stufe, 1, 3)]
	local w: Bauer = { figur = figur, hut = figur:FindFirstChild("Hut") ~= nil, stufe = stufe, s = s, team = figur:GetAttribute("SkinTeam") == true, zuege = {}, bewegt = {}, lack = {}, funken = {}, licht = {}, anzahl = 0 } :: any
	for _, t in figur:GetChildren() do
		if t:IsA("BasePart") and S.LACK[t.Name] then table.insert(w.lack, t) end
	end
	local function mal(cf: CFrame): CFrame return if s == 1 then cf else CF(cf.Position * s) * cf.Rotation end
	local function rohteil(anName: string, form: string, g: Vector3, farbe: Color3, mat: Enum.Material?, durch: number?): (any, BasePart?)
		local an = figur:FindFirstChild(anName)
		if not an or not an:IsA("BasePart") or w.anzahl >= grenze then return nil, nil end
		w.anzahl += 1
		-- Im Team trägt niemand große Flächen in Rot oder Blau (die Farben der beiden Teams), sondern dort seine Teamfarbe
		if w.team and g.X * g.Y + g.Y * g.Z + g.X * g.Z > 0.28 then
			local h, sat, v = farbe:ToHSV()
			local bauch = figur:FindFirstChild("PanzerL")
			if sat > 0.4 and v > 0.25 and (h < 0.07 or h > 0.92 or h > 0.5 and h < 0.72) and bauch and bauch:IsA("BasePart") then farbe = bauch.Color:Lerp(farbe, 0.12) end
		end
		local p: any = Instance.new(if form == "w" then "WedgePart" else "Part")
		if FORM[form] then p.Shape = FORM[form] end
		p.Name = "SkinTeil"
		p.Size, p.Color, p.Material, p.Transparency = g * s, farbe, mat or M.SmoothPlastic, durch or 0
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if form == "e" then
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = p
		end
		return p, an
	end
	w.b = function(anName, form, g, cf, farbe, mat, durch)
		local p, an = rohteil(anName, form, g, farbe, mat, durch)
		if not p or not an then return nil end
		cf = mal(cf)
		if starr then
			p.Anchored = true
		else
			local we = Instance.new("Weld")
			we.Part0, we.Part1, we.C0 = an, p, cf
			we.Parent = p
		end
		p.CFrame = an.CFrame * cf
		p.Parent = ordner
		return p
	end
	w.z = function(anName, form, g, cf, farbe, mat, durch): Zug?
		local p, an = rohteil(anName, form, g, farbe, mat, durch)
		if not p or not an then return nil end
		local z: Zug = { teil = p, an = an, motor = nil, ruhe = mal(cf) }
		if starr then
			p.Anchored = true
		else
			local mo = Instance.new("Motor6D")
			mo.Name = "SkinZug"
			mo.Part0, mo.Part1 = an, p
			mo.Parent = p
			z.motor = mo
		end
		p.CFrame = an.CFrame * z.ruhe
		p.Parent = ordner
		table.insert(w.zuege, z)
		return z
	end
	w.stell = function(z: Zug?, cf: CFrame)
		if not z then return end
		cf = mal(cf)
		local mo = z.motor
		if mo then mo.Transform = cf else z.teil.CFrame = z.an.CFrame * cf end
	end
	w.immer = function(f) table.insert(w.bewegt, f) end
	w.teilchen = function(bild: string, a: Color3, b: Color3?, rate: number, wahl: any?)
		if still or stufe < 2 then return end
		local an = figur:FindFirstChild("Bauch")
		if not an then return end
		local e = Instance.new("ParticleEmitter")
		e.Name = "SkinFunken"
		e.Texture = S.BILD[bild]
		e.Color = ColorSequence.new(a, b or a)
		e.Rate = rate * (if stufe >= 3 then 1 else 0.5)
		e.Lifetime = NumberRange.new(0.6, 1.3)
		local faellt = wahl and wahl.fall
		e.Speed = NumberRange.new(0.4, 1.4)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Acceleration = V(0, if faellt then -5 elseif bild == "feuer" or bild == "rauch" then 4 else 1, 0)
		local g = if bild == "rauch" then 0.7 elseif bild == "feuer" then 0.6 elseif bild == "quadrat" then 0.12 else 0.34
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, g * s), NumberSequenceKeypoint.new(1, if bild == "rauch" then g * s * 1.6 else 0) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, if bild == "rauch" then 0.75 else 0.15), NumberSequenceKeypoint.new(1, 1) })
		e.LightEmission = if bild == "rauch" then 0.2 else 0.8
		e.LightInfluence = if bild == "rauch" then 0.8 else 0
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-90, 90)
		e.Parent = ordner
		table.insert(w.funken, { e, an })
	end
	w.leuchten = function(farbe: Color3, stark: number?): any
		if still or stufe < 3 then return nil end
		local an = figur:FindFirstChild("Bauch")
		if not an then return nil end
		local l = Instance.new("PointLight")
		l.Name = "SkinLicht"
		l.Color, l.Range, l.Brightness, l.Shadows, l.Enabled = farbe, 9 * s, stark or 1, false, false
		table.insert(w.licht, { l, an })
		return l
	end
	w.schweif = function(a, b)
		if still or stufe < 3 then return end
		local an = figur:FindFirstChild("Bauch")
		if not an then return end
		local tr: any = Instance.new("Trail")
		tr.Name = "SkinFunken"
		tr.Color = ColorSequence.new(a, b)
		tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
		tr.Lifetime, tr.LightEmission, tr.MinLength, tr.FaceCamera = 0.35, 0.8, 0.3, false
		tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.2) })
		table.insert(w.funken, { tr, an, true })
	end
	bau(w)
	-- Funken, Lichter und Schweife hängen an einem unsichtbaren Punkt im eigenen Ordner-Teil: so verschwinden sie mit dem Skin
	if #w.funken + #w.licht > 0 then
		local traeger = Instance.new("Part")
		traeger.Name = "SkinTraeger"
		traeger.Size = V(1.3, 1.6, 1) * s
		traeger.Transparency = 1
		traeger.CanCollide, traeger.CanQuery, traeger.CanTouch, traeger.CastShadow, traeger.Massless = false, false, false, false, true
		local an = figur:FindFirstChild("Bauch") :: BasePart
		local we = Instance.new("Weld")
		we.Part0, we.Part1, we.C0 = an, traeger, CF(0, -0.1 * s, 0)
		we.Parent = traeger
		traeger.CFrame = an.CFrame * we.C0
		for _, e in w.funken do
			if e[3] then
				local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
				a0.Position, a1.Position = V(0, 0.55 * s, 0.4 * s), V(0, -0.75 * s, 0.4 * s)
				a0.Parent, a1.Parent = traeger, traeger
				e[1].Attachment0, e[1].Attachment1 = a0, a1
			end
			e[1].Parent = traeger
		end
		for _, e in w.licht do e[1].Parent = traeger end
		traeger.Parent = ordner
	end
	local function bild(t: number, tempo: number)
		for _, f in w.bewegt do f(t, tempo) end
	end
	bild(nr * 1.37, 0)
	ordner.Parent = figur
	local funken, licht = {}, {}
	for _, e in w.funken do table.insert(funken, e[1]) end
	for _, e in w.licht do table.insert(licht, e[1]) end
	return { ordner = ordner, bild = bild, funken = funken, licht = licht, anzahl = w.anzahl, sichtbar = function(an: boolean) for _, e in funken do e.Enabled = an end end }
end

return S
