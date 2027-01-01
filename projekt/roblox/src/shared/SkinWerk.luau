--!strict
-- Werkzeug der Skins: Farben, Stellen auf den Panzerplatten, Bewegungen und der „Bauer“, mit dem jeder Skin seine Teile anbringt.
-- Die Skins selbst stehen in SkinTeil1 bis SkinTeil3, fertige Bauteile (Köpfe, Schultern, Platten …) in SkinForm.luau, zusammengesetzt wird in SkinBild.luau.
local Form = require(script.Parent.Form)

local Werk = {}
local C, V, CF, W = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local sin, cos, abs, max, PI = math.sin, math.cos, math.abs, math.max, math.pi
local WEISS, SCHWARZ, GOLD, ROT, ORANGE, GELB = C(248, 249, 255), C(20, 20, 26), C(255, 196, 64), C(236, 48, 52), C(255, 122, 30), C(255, 220, 80)
local GRUEN, CYAN, BLAU, LILA, PINK, EIS = C(70, 210, 90), C(60, 236, 255), C(50, 110, 255), C(160, 80, 255), C(255, 90, 180), C(160, 230, 255)


Werk.FARBE = { WEISS = WEISS, SCHWARZ = SCHWARZ, GOLD = GOLD, ROT = ROT, ORANGE = ORANGE, GELB = GELB, GRUEN = GRUEN, CYAN = CYAN, BLAU = BLAU, LILA = LILA, PINK = PINK, EIS = EIS }

-- Teile in der Lackfarbe (so heißen sie in Bau.luau)
Werk.LACK = {} :: { [string]: boolean }
for _, n in { "Bauch", "Kragen", "BrustL", "BrustR", "Tornisterdeckel", "Helmkamm", "Stirn", "Kinn", "Wange", "Ohrfinne", "PanzerL", "PanzerR", "ArmschieneL", "ArmschieneR", "Schurz", "SchenkelL", "SchenkelR", "SchieneL", "SchieneR", "Stiefelkappe" } do Werk.LACK[n] = true end

-- Grundausstattung eines Skins (Tabelle GRUND in den Teilen): mat = Material des Lacks, glanz = Spiegelung, ak = Leuchtfarbe, durch = Durchsicht
export type Grund = { mat: Enum.Material, glanz: number, durch: number, ak: Color3? }
-- NEU[Name] = true: Der Skin baut mit dem neuen Werkzeug (Grundteile umformen, SkinForm.luau) und darf mehr Teile tragen (Werk.GRENZEN)
export type Teil = { GRUND: { [string]: Grund }, KOPFSCHMUCK: { [string]: number }, BAU: { [string]: (Bauer) -> () }, NEU: { [string]: boolean } }
function Werk.teil(): Teil return { GRUND = {}, KOPFSCHMUCK = {}, BAU = {}, NEU = {} } end
function Werk.grund(t: Teil, name: string, mat: Enum.Material, glanz: number, ak: Color3, durch: number?) t.GRUND[name] = { mat = mat, glanz = glanz, durch = durch or 0, ak = ak } end

-- ---------- Werkzeug zum Anbauen ----------
-- an = Name des Roboterteils. form: q Quader, k Kugel, e Ei, z Walze (Achse x), w Keil (unten breit, hinten hoch), c Kegel (Spitze +y), f Felsbrocken, o Wolke. Maße in Studs bei Größe 1, Lage vom Mittelpunkt des Teils aus; vorn ist −z.
export type Zug = { teil: any, an: BasePart, motor: Motor6D?, ruhe: CFrame, basis: CFrame? }
export type Setze = { form: string?, g: Vector3?, cf: CFrame?, farbe: Color3?, ton: number?, mat: Enum.Material?, glanz: number?, durch: number? }
export type Bauer = {
	figur: Model, hut: boolean, stufe: number, s: number, team: boolean, zuege: { Zug }, bewegt: { (number, number) -> () }, lack: { BasePart }, funken: { any }, licht: { any }, anzahl: number,
	b: (string, string, Vector3, CFrame, Color3, Enum.Material?, number?) -> any,
	z: (string, string, Vector3, CFrame, Color3, Enum.Material?, number?) -> Zug?,
	stell: (Zug?, CFrame) -> (),
	immer: ((number, number) -> ()) -> (),
	teilchen: (string, Color3, Color3?, number, any?) -> (),
	leuchten: (Color3, number?) -> any,
	schweif: (Color3, Color3) -> (),
	-- Neues Werkzeug. Alle Lagen zählen von der Mitte des Roboters aus, wie in Bau.luau (x: außen, y: oben, z: hinten; Augen bei y = 1,44, z = −0,68).
	-- glied: kopf, brust, huefte, dazu mit L oder R am Ende: arm (Schulter und Oberarm), hand (Unterarm), schenkel, schiene, fuss
	n: (string, string, Vector3, CFrame, Color3, Enum.Material?, number?, number?) -> any, -- festes Teil (zuletzt Durchsicht, Glanz)
	l: (string, string, Vector3, CFrame, number?) -> any, -- festes Teil im Lack des Skins (im Team: Teamfarbe); ton −1 bis 1: dunkler oder heller
	zn: (string, string, Vector3, Color3, Enum.Material?, number?) -> Zug?, -- bewegtes Teil; w.stell(zug, Lage) zählt ebenfalls von der Mitte aus
	setze: (string, Setze | (number) -> Setze) -> (), -- Grundteil umformen, versetzen, umfärben; als Funktion bekommt sie die Seite (−1 links, 1 rechts)
	weg: ({ string }) -> (), -- Grundteile unsichtbar stellen
	paar: ((number, string) -> ()) -> (), -- einmal für links (−1, "L"), einmal für rechts (1, "R")
	ton: (number) -> Color3, -- Lackfarbe, dunkler oder heller
	frei: (Color3, number?) -> Color3, -- eigene Farbe, im Team ein Ton der Teamfarbe: für alles Größere in Rot, Blau oder einer anderen kräftigen Farbe
	aus: () -> (), -- stellt alle Grundteile zurück (ruft SkinBild.luau)
	tief: number, -- so viel tiefer sitzen die Schultern (Panzer und alles an armL, armR); vor dem ersten Teil setzen: Unter einem Hut brauchen Kopfhörer und breite Krempen dort Platz
	lackfarbe: Color3, armfarbe: Color3, licht1: Color3, stoff: Enum.Material, glanz: number, durch: number,
	zuviel: number, -- so viele Teile hat die Grenze der Grafikstufe abgewiesen (bei neuen Skins immer 0)
}
local FORM: { [string]: Enum.PartType } = { q = Enum.PartType.Block, k = Enum.PartType.Ball, z = Enum.PartType.Cylinder, e = Enum.PartType.Block }
Werk.HOECHSTENS = { 6, 14, 30 } -- Anbauteile je Grafikstufe (Niedrig, Mittel, Hoch)
Werk.GRENZEN = { 10, 24, 50 } -- dasselbe für neue Skins: Sie bauen nur, was auf der Stufe Platz hat (w.stufe), das Wichtigste zuerst
-- Ausnahme: Die mythischen Skins (nur am Ende von Pass+, also selten im Bild) dürfen mehr tragen. Die Rechenzeit misst tests/roboter.test.luau.
Werk.GRENZEN_EIGEN = { ["Drachenfürst"] = { 10, 34, 80 }, ["Gletscherfürst"] = { 10, 34, 80 }, ["Tiefseetitan"] = { 10, 34, 80 }, ["Skorpionfürst"] = { 10, 34, 80 } } :: { [string]: { number } }
local NETZ: { [string]: Form.Art } = { c = "kegel", f = "fels", o = "wolke" }

-- Grundstellung der Gelenkteile, gemessen von der Mitte des Roboters (muss zu Bau.luau passen, tests/roboter.test.luau vergleicht es)
local STEHT = W(0, 0, PI / 2)
Werk.RUHE = { Bauch = CF(0, 0.42, 0), Kuppel = CF(0, 1.38, 0), Becken = CF(0, -0.78, 0) } :: { [string]: CFrame }
local GLIED: { [string]: string } = { kopf = "Kuppel", brust = "Bauch", huefte = "Becken" }
for _, s in { -1, 1 } do
	local q = if s < 0 then "L" else "R"
	local a, b = V(1.1 * s, -0.18, 0.16), V(1.04 * s, -0.1, -0.6)
	Werk.RUHE["Schulter" .. q] = CF(1.35 * s, 0.55, 0)
	Werk.RUHE["Unterarm" .. q] = CFrame.lookAt((a + b) / 2, b) * W(0, PI / 2, 0)
	Werk.RUHE["Oberschenkel" .. q] = CF(0.37 * s, -1.07, 0) * STEHT
	Werk.RUHE["Schienbein" .. q] = CF(0.37 * s, -1.65, 0) * STEHT
	Werk.RUHE["Stiefel" .. q] = CF(0.37 * s, -2.04, -0.12)
	GLIED["arm" .. q], GLIED["hand" .. q], GLIED["schenkel" .. q], GLIED["schiene" .. q], GLIED["fuss" .. q] = "Schulter" .. q, "Unterarm" .. q, "Oberschenkel" .. q, "Schienbein" .. q, "Stiefel" .. q
end
-- Das Gesicht jedes Roboters: Diese Teile verschwinden nie (Augen und Brustlicht zeigen, wo er ist und zu wem er gehört; Kopf und Rumpf darf man nur umformen)
Werk.BLEIBT = { AugeL = true, AugeR = true, Brustlicht = true, Kuppel = true, Bauch = true } :: { [string]: boolean }
Werk.BILD = { funke = "rbxasset://textures/particles/sparkles_main.dds", feuer = "rbxasset://textures/particles/fire_main.dds", rauch = "rbxasset://textures/particles/smoke_main.dds", quadrat = "rbxasset://textures/particles/SquareParticle.png" }

-- Stellen auf den Panzerplatten: Teil, Punkt, Blick nach außen (für Tupfen, Streifen, Sterne …) – das Auffälligste zuerst
local PLATZ: { { any } } = {
	{ "BrustL", V(0, 0.02, -0.1), V(0, 0, -1) }, { "BrustR", V(0, 0.02, -0.1), V(0, 0, -1) }, { "PanzerL", V(-0.17, 0.25, -0.1), V(-0.6, 0.8, -0.2) }, { "PanzerR", V(0.17, 0.25, -0.1), V(0.6, 0.8, -0.2) },
	{ "Tornisterdeckel", V(0.2, 0, 0.06), V(0, 0, 1) }, { "PanzerL", V(-0.14, 0.1, -0.4), V(-0.4, 0.3, -0.9) }, { "PanzerR", V(0.14, 0.1, -0.4), V(0.4, 0.3, -0.9) },
	{ "SchieneL", V(0, 0.02, -0.09), V(0, 0, -1) }, { "SchieneR", V(0, 0.02, -0.09), V(0, 0, -1) }, { "SchenkelL", V(0, 0.02, -0.13), V(0, 0, -1) }, { "SchenkelR", V(0, 0.02, -0.13), V(0, 0, -1) },
	{ "Kuppel", V(-0.36, 0.44, -0.2), V(-0.6, 0.8, -0.3) }, { "Kuppel", V(0.36, 0.44, -0.2), V(0.6, 0.8, -0.3) }, { "PanzerL", V(-0.16, 0.12, 0.38), V(-0.4, 0.4, 0.9) }, { "PanzerR", V(0.16, 0.12, 0.38), V(0.4, 0.4, 0.9) },
	{ "ArmschieneL", V(0, 0.08, 0), V(0, 1, 0) }, { "ArmschieneR", V(0, 0.08, 0), V(0, 1, 0) }, { "Kuppel", V(-0.3, 0.3, 0.46), V(-0.5, 0.4, 0.8) }, { "Kuppel", V(0.3, 0.3, 0.46), V(0.5, 0.4, 0.8) },
	{ "Tornisterdeckel", V(-0.2, 0.12, 0.06), V(0, 0, 1) }, { "Schurz", V(0, 0, -0.06), V(0, 0, -1) },
}
function Werk.platzCF(i: number): (string, CFrame)
	local p = PLATZ[(i - 1) % #PLATZ + 1]
	local o = p[2] :: Vector3
	return p[1], CFrame.lookAt(o, o + (p[3] :: Vector3))
end
function Werk.wert(f: any, i: number): any return if typeof(f) == "table" then f[(i - 1) % #f + 1] else f end

-- Flecken auf n Panzerplatten; dreh(i) = Drehung um die Blickachse
function Werk.flecken(w: Bauer, n: number, form: string, g: Vector3, farben: any, mat: Enum.Material?, dreh: ((number) -> number)?, versatz: Vector3?, ab: number?): { any }
	local l = {}
	for i = 1, n do
		local an, cf = Werk.platzCF(i + (ab or 0))
		local t = w.b(an, form, g, cf * CF(versatz or Vector3.zero) * W(0, 0, if dreh then dreh(i) else 0), Werk.wert(farben, i), mat)
		if t then table.insert(l, t) end
	end
	return l
end
-- Leuchten: Farbe wandert zwischen zwei Tönen, je Teil etwas versetzt
function Werk.pulsen(w: Bauer, l: { any }, a: Color3, b: Color3, tempo: number, versatz: number)
	w.immer(function(t) for i, p in l do p.Color = a:Lerp(b, 0.5 + 0.5 * sin(t * tempo - i * versatz)) end end)
end
-- Lauflicht: immer nur ein Stück ist hell
function Werk.lauf(w: Bauer, l: { any }, dunkel: Color3, hell: Color3, tempo: number)
	w.immer(function(t)
		local k = t * tempo % max(1, #l)
		for i, p in l do
			local d = abs((i - k + #l / 2) % #l - #l / 2)
			p.Color = dunkel:Lerp(hell, max(0, 1 - d / 2))
		end
	end)
end
-- Kreisen um ein Roboterteil: Radius, Höhe, Tempo, Neigung der Bahn
function Werk.kreisen(w: Bauer, an: string, l: { { any } }, r: number, h: number, tempo: number, neig: CFrame?, eigen: number?)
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
function Werk.ring(w: Bauer, an: string, n: number, r: number, dick: number, h: number, tempo: number, farbe: any, neig: CFrame?, mat: Enum.Material?, flach: number?)
	local l = {}
	local lang = 2 * r * math.tan(PI / n) * 1.04
	for i = 1, n do table.insert(l, { "q", V(lang, flach or dick, dick), Werk.wert(farbe, i), mat or M.Neon }) end
	Werk.kreisen(w, an, l, r, h, tempo, neig)
end
function Werk.ohren(w: Bauer, form: string, g: Vector3, farbe: Color3, innen: Color3?, x: number, y: number)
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
function Werk.schwanz(w: Bauer, n: number, dick: number, farben: any, spitze: Color3?)
	local z = {}
	for i = 1, n do table.insert(z, w.z("Bauch", "e", V(dick * (1.1 - i * 0.08), dick * (1.1 - i * 0.08), 0.46), CF(), if i == n and spitze then spitze else Werk.wert(farben, i))) end
	w.immer(function(t)
		local cf = CF(0, -0.72, 0.42) * W(0.5, 0, 0)
		for i, x in z do
			cf = cf * W(0.24, sin(t * 3.2 - i * 0.7) * 0.32, 0) * CF(0, 0, 0.36)
			w.stell(x, cf)
		end
	end)
end
-- Umhang aus drei Bahnen, weht (schneller, wenn die Figur läuft)
function Werk.umhang(w: Bauer, farbe: Color3, saum: Color3)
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
function Werk.fluegel(w: Bauer, n: number, lang: number, farben: any, mat: Enum.Material?, tempo: number, durch: number?)
	-- Feder für Feder links und rechts im Wechsel: Reicht die Höchstzahl der Grafikstufe nicht für alle, werden beide Flügel gleich kleiner
	local federn: { [number]: { any } } = { [-1] = {}, [1] = {} }
	for i = 1, n do
		for _, s in { -1, 1 } do table.insert(federn[s], w.z("Bauch", "e", V(lang * (1.05 - i * 0.12), 0.34, 0.07), CF(), Werk.wert(farben, i), mat, durch)) end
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
function Werk.flammen(w: Bauer, farben: { Color3 }, hoch: number)
	local z: { { any } } = {}
	for i = 1, 5 do table.insert(z, { w.z("Kuppel", "e", V(0.26, hoch * (1.1 - abs(i - 2.5) * 0.16), 0.3), CF(), Werk.wert(farben, i), M.Neon), CF(0, 0.56 - (i - 2) * (i - 2) * 0.05, -0.36 + i * 0.2) * W(0.2 + i * 0.16, 0, 0), hoch }) end
	for _, s in { -1, 1 } do
		for i = 1, 2 do table.insert(z, { w.z(if s < 0 then "PanzerL" else "PanzerR", "e", V(0.2, hoch * 0.8, 0.24), CF(), Werk.wert(farben, i + 1), M.Neon), CF(0.1 * s, 0.3, -0.2 + i * 0.16) * W(0.3, 0, -0.3 * s), hoch * 0.8 }) end
	end
	w.immer(function(t)
		for i, e in z do
			local f = 0.5 + 0.5 * sin(t * 9 + i * 2.1) * sin(t * 5.3 + i)
			w.stell(e[1], e[2] * W(0, 0, sin(t * 7 + i * 1.7) * 0.2) * CF(0, e[3] * (0.22 + 0.2 * f), 0))
			if e[1] then e[1].teil.Color = (Werk.wert(farben, i) :: Color3):Lerp(Werk.wert(farben, i + 1), f) end
		end
	end)
end
-- Kristalle auf Schultern und Rücken
function Werk.kristalle(w: Bauer, a: Color3, b: Color3)
	local l = {}
	for _, s in { -1, 1 } do
		local an = if s < 0 then "PanzerL" else "PanzerR"
		for i = 1, 3 do table.insert(l, w.b(an, "q", V(0.17, 0.72 - i * 0.12, 0.17), CF(0.08 * i * s, 0.42 - i * 0.05, -0.38 + i * 0.19) * W(-0.3 + i * 0.16, 0.78, -0.2 * i * s), if i == 2 then b else a, if i == 2 then M.Neon else M.Glass, if i == 2 then 0 else 0.1)) end
	end
	for i = -1, 1 do table.insert(l, w.b("Bauch", "q", V(0.16, 0.8 - abs(i) * 0.24, 0.16), CF(0.24 * i, 0.72, 0.62) * W(0.4, 0.78, -0.3 * i), if i == 0 then b else a, if i == 0 then M.Neon else M.Glass)) end
	local hell = {}
	for _, p in l do if p.Material == M.Neon then table.insert(hell, p) end end
	Werk.pulsen(w, hell, b, a, 2.4, 1.1)
end
-- Krone: Reif mit Zacken
function Werk.krone(w: Bauer, farbe: Color3, stein: Color3, mat: Enum.Material?)
	if w.hut then return end
	local l = {}
	for i = 1, 6 do table.insert(l, { "q", V(0.14, 0.42, 0.1), if i % 2 == 0 then farbe else stein, if i % 2 == 0 then mat or M.Foil else M.Neon }) end
	w.b("Kuppel", "z", V(0.16, 1.0, 1.0), CF(0, 0.54, 0) * W(0, 0, PI / 2), farbe, mat or M.Foil)
	Werk.kreisen(w, "Kuppel", l, 0.46, 0.74, 0.6)
end
function Werk.wattebausch(w: Bauer, farben: any)
	local l = {}
	for i, e in { { "PanzerL", V(-0.05, 0.28, 0), 0.7 }, { "PanzerR", V(0.05, 0.28, 0), 0.7 }, { "PanzerL", V(-0.26, 0.1, 0.22), 0.5 }, { "PanzerR", V(0.26, 0.1, 0.22), 0.5 }, { "PanzerL", V(-0.2, 0.14, -0.3), 0.48 }, { "PanzerR", V(0.2, 0.14, -0.3), 0.48 }, { "Bauch", V(0, 0.5, 0.62), 0.6 }, { "Bauch", V(-0.32, 0.36, 0.66), 0.5 }, { "Bauch", V(0.32, 0.36, 0.66), 0.5 } } do
		local z = w.z(e[1] :: string, "k", V(e[3] :: number, e[3] :: number, e[3] :: number), CF(e[2] :: Vector3), Werk.wert(farben, i))
		if z then table.insert(l, { z, CF(e[2] :: Vector3) }) end
	end
	w.immer(function(t) for i, e in l do w.stell(e[1], (e[2] :: CFrame) * CF(0, sin(t * 1.6 + i) * 0.045, 0)) end end)
end
-- Lack wechselt die Farbe durch alle Regenbogentöne
function Werk.regenbogen(w: Bauer, tempo: number, satt: number, hell: number)
	if w.team then return end
	w.immer(function(t) for i, p in w.lack do p.Color = Color3.fromHSV((t * tempo + i * 0.045) % 1, satt, hell) end end)
end
-- Kurze Blitze zwischen zwei Punkten: drei Stücke, die für einen Augenblick aufleuchten
function Werk.blitze(w: Bauer, paare: { { any } }, farbe: Color3, licht: any)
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
					x.teil.Size = V(0.07, 0.07, (ziel - p).Magnitude + 0.03) * w.s -- genau so lang wie der Weg, sonst kreuzen sich die Stücke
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
function Werk.wippen(w: Bauer, an: string, form: string, g: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material?, weit: number?, tempo: number?)
	local z = w.z(an, form, g, cf, farbe, mat)
	local nr = w.anzahl
	w.immer(function(t, v)
		local a = (weit or 0.14) * (1 + math.min(1, v * 0.06))
		w.stell(z, cf * W(sin(t * (tempo or 2.4) + nr * 0.8) * a, 0, cos(t * (tempo or 2.4) * 0.8 + nr * 1.3) * a))
	end)
end
function Werk.zuf(i: number): number return (sin(i * 12.9898) * 43758.5453) % 1 end

-- ---------- Neues Werkzeug: Grundteile umformen, Teile in Lagen des ganzen Roboters ----------
local function neuesWerkzeug(figur: Model, w: Bauer, starr: boolean?, mal: (CFrame) -> CFrame)
	local function grundteil(n: string): BasePart?
		local p = figur:FindFirstChild(n)
		return if p and p:IsA("BasePart") then p else nil
	end
	local muster, arm, auge = grundteil("PanzerL"), grundteil("UnterarmL"), grundteil("AugeL")
	w.lackfarbe = if muster then muster.Color else WEISS
	w.stoff, w.glanz, w.durch = if muster then muster.Material else M.SmoothPlastic, if muster then muster.Reflectance else 0, if muster then muster.Transparency else 0
	w.armfarbe, w.licht1 = if arm then arm.Color else SCHWARZ, if auge then auge.Color else CYAN
	function w.ton(x: number): Color3 return if x < 0 then w.lackfarbe:Lerp(SCHWARZ, -x) else w.lackfarbe:Lerp(WEISS, x) end
	function w.frei(farbe: Color3, ton: number?): Color3 return if w.team then w.ton(ton or -0.35) else farbe end
	function w.paar(f: (number, string) -> ())
		f(-1, "L")
		f(1, "R")
	end

	-- Was an einem Grundteil geändert wird, merkt sich `alt`; w.aus stellt genau das zurück
	local alt: { [any]: { [string]: any } } = {}
	local netzWeg: { [any]: Instance }, netzNeu: { Instance } = {}, {}
	local function setz(p: any, feld: string, wert: any)
		local a = alt[p]
		if not a then
			a = {}
			alt[p] = a
		end
		if a[feld] == nil then a[feld] = p[feld] end
		p[feld] = wert
	end
	for _, p: any in figur:GetChildren() do
		if p:IsA("BasePart") then setz(p, "Color", p.Color) end -- viele Skins lassen Lack und Lichter wandern
	end
	function w.aus()
		for p, a in alt do
			for feld, wert in a do p[feld] = wert end
		end
		for _, n in netzNeu do n:Destroy() end
		for p, n in netzWeg do
			-- Räumt der Server die Figur weg, zerstört er auch das hier ausgehängte Netz: Dann gibt es nichts zurückzuhängen (sonst eine rote Zeile je Figur)
			if p.Parent then pcall(function() n.Parent = p end) end
		end
		table.clear(alt)
		table.clear(netzNeu)
		table.clear(netzWeg)
	end
	function w.weg(namen: { string })
		for _, n in namen do
			if Werk.BLEIBT[n] then error("Dieses Teil muss zu sehen bleiben: " .. n) end
		end
		for _, p in figur:GetChildren() do
			if p:IsA("BasePart") and table.find(namen, p.Name) then setz(p, "Transparency", 1) end
		end
	end

	local klein = grundteil("SchulterL") == nil
	local kehrwert: { [string]: { any } } = {}
	local function glied(n: string): (string, CFrame)
		local k = kehrwert[n]
		if not k then
			if not GLIED[n] then error("Diesen Körperteil gibt es nicht: " .. n) end
			local g = if klein then "Bauch" else GLIED[n] -- der kleine Roboter der Kacheln (Buehne.luau) hat keine Gelenkteile und steht still
			k = { g, Werk.RUHE[g]:Inverse() * CF(0, if n == "armL" or n == "armR" then -w.tief else 0, 0) }
			kehrwert[n] = k
		end
		return k[1], k[2]
	end
	local bauch = grundteil("Bauch")
	local mitte = if bauch then bauch.CFrame * mal(Werk.RUHE.Bauch):Inverse() else CF()
	function w.setze(n: string, wahl: any)
		for _, p: any in figur:GetChildren() do
			if p.Name ~= n or not p:IsA("BasePart") then continue end
			local we = p:FindFirstChildOfClass("Weld")
			local halter = we and we.Part0 and Werk.RUHE[we.Part0.Name]
			local ruhe = if halter and we then halter * we.C0 elseif klein then mitte:Inverse() * p.CFrame else Werk.RUHE[n]
			local o: Setze = if type(wahl) == "function" then (wahl :: any)(if ruhe and ruhe.Position.X < 0 then -1 else 1) else wahl
			local form = o.form
			if o.g then setz(p, "Size", o.g * w.s) end
			if form then
				local netz = p:FindFirstChildOfClass("SpecialMesh")
				if netz and table.find(netzNeu, netz) then
					netz:Destroy() -- schon einmal umgeformt
				elseif netz then
					netz.Parent = nil
					netzWeg[p] = netz
				end
				setz(p, "Shape", if form == "w" then Enum.PartType.Wedge else FORM[form] or Enum.PartType.Block)
				local neu: SpecialMesh? = nil
				if form == "e" then
					neu = Instance.new("SpecialMesh")
					neu.MeshType = Enum.MeshType.Sphere
					neu.Parent = p
				elseif NETZ[form] then
					neu = Form.netz(p, NETZ[form])
				end
				if neu then table.insert(netzNeu, neu) end
			end
			if o.cf then
				if Werk.RUHE[n] then error("Dieses Teil bewegt ein Gelenk, es behält seine Lage: " .. n) end
				local cf = mal(if n == "PanzerL" or n == "PanzerR" then CF(0, -w.tief, 0) * o.cf else o.cf)
				if we and halter then setz(we, "C0", mal(halter):Inverse() * cf) end
				if starr or p.Anchored then setz(p, "CFrame", mitte * cf) end -- verankerte Teile (Denkmäler der Lobby) folgen ihrem Gelenk nicht
			end
			-- Lack bleibt im Team genau die Teamfarbe, auch ohne Ton
			local lack = Werk.LACK[n]
			if o.ton then
				setz(p, "Color", if lack and w.team then w.lackfarbe else w.ton(o.ton))
				if not lack then
					setz(p, "Material", w.stoff)
					setz(p, "Reflectance", w.glanz)
					table.insert(w.lack, p)
				end
			elseif o.farbe and not (lack and w.team) then
				setz(p, "Color", o.farbe)
			end
			if o.mat and not (lack and w.team) then setz(p, "Material", o.mat) end
			if o.glanz and not (lack and w.team) then setz(p, "Reflectance", o.glanz) end
			if o.durch and not Werk.BLEIBT[n] then setz(p, "Transparency", o.durch) end
		end
	end
	function w.n(n: string, form: string, g: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material?, durch: number?, glanz: number?): any
		local an, kehr = glied(n)
		local p = w.b(an, form, g, kehr * cf, farbe, mat, durch)
		if p and glanz then p.Reflectance = glanz end
		return p
	end
	function w.l(n: string, form: string, g: Vector3, cf: CFrame, ton: number?): any
		local p = w.n(n, form, g, cf, w.ton(ton or 0), w.stoff, w.durch, w.glanz)
		if p then table.insert(w.lack, p) end
		return p
	end
	function w.zn(n: string, form: string, g: Vector3, farbe: Color3, mat: Enum.Material?, durch: number?): Zug?
		local an, kehr = glied(n)
		local z = w.z(an, form, g, CF(), farbe, mat, durch)
		if z then
			if z.motor then z.motor.C0 = mal(kehr) else z.basis = mal(kehr) end
		end
		return z
	end
end

-- ---------- Der Bauer ----------
-- stufe 1–3 wie die Grafikstufe; still und starr: siehe SkinBild.anziehen
function Werk.bauer(figur: Model, ordner: Folder, stufe: number, still: boolean?, starr: boolean?, neu: boolean?, name: string?): Bauer
	local mass = figur:GetAttribute("Mass")
	local s: number = if type(mass) == "number" then mass else 1
	local grenze = (name and Werk.GRENZEN_EIGEN[name] or if neu then Werk.GRENZEN else Werk.HOECHSTENS)[math.clamp(stufe, 1, 3)]
	local w: Bauer = { figur = figur, hut = figur:FindFirstChild("Hut") ~= nil, stufe = stufe, s = s, team = figur:GetAttribute("SkinTeam") == true, zuege = {}, bewegt = {}, lack = {}, funken = {}, licht = {}, anzahl = 0, zuviel = 0, tief = 0 } :: any
	for _, t in figur:GetChildren() do
		if t:IsA("BasePart") and Werk.LACK[t.Name] then table.insert(w.lack, t) end
	end
	local function mal(cf: CFrame): CFrame return if s == 1 then cf else CF(cf.Position * s) * cf.Rotation end
	local function rohteil(anName: string, form: string, g: Vector3, farbe: Color3, mat: Enum.Material?, durch: number?): (any, BasePart?)
		local an = figur:FindFirstChild(anName)
		if not an or not an:IsA("BasePart") then return nil, nil end
		if w.anzahl >= grenze then
			w.zuviel += 1
			return nil, nil
		end
		w.anzahl += 1
		-- Im Team trägt niemand große Flächen in Rot oder Blau (die Farben der beiden Teams), sondern dort seine Teamfarbe
		if w.team and g.X * g.Y + g.Y * g.Z + g.X * g.Z > 0.28 then
			local h, sat, v = farbe:ToHSV()
			local bauch = figur:FindFirstChild("PanzerL")
			if sat > 0.4 and v > 0.25 and (h < 0.07 or h > 0.92 or h > 0.5 and h < 0.72) and bauch and bauch:IsA("BasePart") then
				local d = abs(h - (bauch.Color:ToHSV()))
				if math.min(d, 1 - d) >= 0.02 then farbe = bauch.Color:Lerp(farbe, 0.12) end -- Töne der Teamfarbe selbst (w.ton, w.frei: Rahmen, Fugen, Rippen) bleiben, wie sie sind
			end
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
		elseif NETZ[form] then
			Form.netz(p, NETZ[form])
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
		if mo then
			mo.Transform = cf
		else
			local basis = z.basis
			z.teil.CFrame = z.an.CFrame * (if basis then basis * cf else cf)
		end
	end
	w.immer = function(f) table.insert(w.bewegt, f) end
	w.teilchen = function(bild: string, a: Color3, b: Color3?, rate: number, wahl: any?)
		if still or stufe < 2 then return end
		local an = figur:FindFirstChild("Bauch")
		if not an then return end
		local e = Instance.new("ParticleEmitter")
		e.Name = "SkinFunken"
		e.Texture = Werk.BILD[bild]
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
	if neu then neuesWerkzeug(figur, w, starr, mal) end
	return w
end

return Werk
