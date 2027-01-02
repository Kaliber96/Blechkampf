--!strict
-- Aussehen der Skins, Teil 1 von 3: Tiere, Süßes, Pflanzen, Himmel, Holzkiste.
-- GRUND: Material, Glanz, Leuchtfarbe (baut Bau.luau gleich ein). KOPFSCHMUCK: siehe SkinBild.kroneHoch. BAU[Name](w): alles Übrige, gebaut beim Spieler.
local Werk = require(script.Parent.SkinWerk)
local Fo = require(script.Parent.SkinForm)
type Bauer = Werk.Bauer
local C, V, CF, W = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local sin, cos, abs, max, min, PI = math.sin, math.cos, math.abs, math.max, math.min, math.pi
local FA = Werk.FARBE
local WEISS, GELB, GRUEN, CYAN, LILA, PINK, EIS = FA.WEISS, FA.GELB, FA.GRUEN, FA.CYAN, FA.LILA, FA.PINK, FA.EIS

local T = Werk.teil()
local BAU = T.BAU
Werk.grund(T, "Panda", M.SmoothPlastic, 0.02, C(120, 230, 120))
Werk.grund(T, "Kätzchen", M.SmoothPlastic, 0.03, C(120, 255, 170))
Werk.grund(T, "Marienkäfer", M.SmoothPlastic, 0.2, GELB)
Werk.grund(T, "Tiger", M.SmoothPlastic, 0.03, C(120, 255, 120))
Werk.grund(T, "Zebra", M.SmoothPlastic, 0.04, WEISS)
Werk.grund(T, "Tarnfleck", M.Leather, 0, C(170, 255, 90))
Werk.grund(T, "Honigwabe", M.SmoothPlastic, 0.16, C(255, 190, 40))
Werk.grund(T, "Bonbon", M.SmoothPlastic, 0.18, PINK)
Werk.grund(T, "Zuckerwatte", M.SmoothPlastic, 0.02, C(255, 150, 220))
Werk.grund(T, "Eiscreme", M.Cardboard, 0, C(120, 255, 210))
Werk.grund(T, "Schokolade", M.CeramicTiles, 0.05, C(255, 180, 70))
Werk.grund(T, "Geburtstagstorte", M.SmoothPlastic, 0.04, C(255, 170, 70))
Werk.grund(T, "Erdbeere", M.SmoothPlastic, 0.12, C(120, 255, 110))
Werk.grund(T, "Wassermelone", M.SmoothPlastic, 0.1, C(255, 80, 100))
Werk.grund(T, "Kaktus", M.LeafyGrass, 0, C(255, 110, 190))
Werk.grund(T, "Wolken", M.SmoothPlastic, 0.02, EIS)
Werk.grund(T, "Regenbogen", M.SmoothPlastic, 0.1, WEISS)
Werk.grund(T, "Holzkiste", M.WoodPlanks, 0, C(255, 190, 90))
-- Höchste Stelle mitten auf dem Kopf (ohne Hut): Darüber schwebt die Siegerkrone
local HOCH: { [string]: number } = {
	["Erdbeere"] = 2.6, ["Panda"] = 2.17, ["Kätzchen"] = 2.4, ["Marienkäfer"] = 2.1, ["Eiscreme"] = 2.4, ["Schokolade"] = 2.1, ["Tarnfleck"] = 2.25, ["Zebra"] = 2.5, ["Wassermelone"] = 2.5, ["Wolken"] = 2.7, ["Regenbogen"] = 2.1, ["Zuckerwatte"] = 3.2, ["Kaktus"] = 2.2, ["Honigwabe"] = 2.6, ["Tiger"] = 2.2, ["Holzkiste"] = 2.6, ["Geburtstagstorte"] = 2.8,
}
for n, hoch in HOCH do T.KOPFSCHMUCK[n] = hoch end
for n in T.GRUND do T.NEU[n] = true end -- alle Skins dieses Teils bauen mit dem neuen Werkzeug

-- ---------- Kleine Helfer dieses Teils ----------
-- Grundteile, die unter Fell, Teig und Frucht verschwinden
local KOPFTEILE = { "Stirn", "Kinn", "Wange", "Ohr" }
local MECHANIK = { "Brustplatte", "Ader", "Rippe", "Schulterlicht" }
local RUECKEN = { "Tornister", "Tornisterdeckel", "Rueckenlicht", "Auspuff", "Auspuffglut", "Duese", "Duesenglut" }
local TECHNIK = { "Brustplatte", "Rippe", "Schulterlicht", "Tornister", "Tornisterdeckel", "Rueckenlicht", "Auspuff", "Duesenglut" } -- alles davon außer den Paaren für klein()
local TAILLE = { "Taille", "Balg", "Guertelring", "Guertelstreifen", "Schnalle" }
local BEINTECHNIK = { "Beinlicht", "Kolben" }
-- Stelle auf einem Ei (Mitte m, Maße g): a = Winkel (0 vorn, plus rechts, PI hinten), h = Höhe −1 bis 1. Die Lage blickt mit −z nach außen
local function aufEi(m: Vector3, g: Vector3, a: number, h: number): CFrame
	local r = math.sqrt(1 - h * h)
	local n = V(sin(a) * r, h, -cos(a) * r)
	local p = m + V(n.X * g.X, n.Y * g.Y, n.Z * g.Z) / 2
	return CFrame.lookAt(p, p + V(n.X / g.X, n.Y / g.Y, n.Z / g.Z))
end
-- dasselbe auf einem Kegel mit der Spitze nach unten: f = 0 oben am Rand, 1 an der Spitze
local function aufTuete(m: Vector3, g: Vector3, a: number, f: number): CFrame
	local p = m + V(sin(a) * g.X * (1 - f) / 2, g.Y * (0.5 - f), -cos(a) * g.Z * (1 - f) / 2)
	return CFrame.lookAt(p, p + V(sin(a), -g.X / g.Y / 2, -cos(a)))
end
-- Reif um ein rundes Ei (Breite = Tiefe) auf der Höhe h (−1 bis 1), etwas breiter als der Körper
local function reif(w: Bauer, glied: string, m: Vector3, g: Vector3, h: number, dick: number, farbe: Color3, kipp: CFrame?, mehr: number?): any
	local d = g.X * math.sqrt(1 - h * h) + (mehr or 0.05)
	return w.n(glied, "z", V(dick, d, d), CF(m + V(0, h * g.Y / 2, 0)) * (kipp or CF()) * Fo.STEHT, farbe, w.stoff)
end
-- Längsstreifen vom Scheitel bis unten: n flache Eier durch die Mitte ergeben 2n Streifen
local function laengs(w: Bauer, glied: string, m: Vector3, g: Vector3, n: number, dick: number, farbe: Color3, ab: number?)
	for i = 1, n do w.n(glied, "e", V(dick, g.Y + 0.05, g.Z + 0.07), CF(m) * W(0, (ab or 0) + (i - 0.5) * PI / n, 0), farbe) end
end
-- Teil, das um einen Fußpunkt wippt, beim Laufen stärker
local function wippe(w: Bauer, glied: string, form: string, g: Vector3, fuss: CFrame, cf: CFrame, farbe: Color3, mat: Enum.Material?, weit: number, tempo: number, durch: number?)
	local z = w.zn(glied, form, g, farbe, mat, durch)
	local nr = w.anzahl
	w.immer(function(t, v)
		local a = weit * (1 + min(1, v * 0.06))
		w.stell(z, fuss * W(sin(t * tempo + nr * 0.8) * a, 0, cos(t * tempo * 0.8 + nr * 1.3) * a * 0.6) * cf)
	end)
end
-- Schwanz aus Gliedern, die ineinander stecken (Fo.kette reiht sie Ende an Ende): Länge jedes Glieds in y, krumm und seit wie dort
local function schwanz(w: Bauer, ort: CFrame, stuecke: { Fo.Glied }, krumm: number, seit: number, tempo: number)
	local z: { any } = {}
	for _, e in stuecke do table.insert(z, w.zn("huefte", e.form, e.g, e.farbe, e.mat)) end
	w.immer(function(t, v)
		local cf = ort
		for i, e in stuecke do
			local a = t * (tempo + min(2, v * 0.1)) - i * 0.7
			local halb = CF(0, -e.g.Y * 0.34, 0)
			cf = cf * W(sin(a * 0.7) * 0.05 - krumm, 0, cos(a) * seit) * halb
			w.stell(z[i], cf)
			cf = cf * halb
		end
	end)
end
-- Farbe an Grundteilen: gleiche Farbe für mehrere Namen, dazu glatter Stoff für alles, was sonst Metall ist
local function faerben(w: Bauer, namen: { string }, farbe: Color3)
	for _, n in namen do w.setze(n, { farbe = farbe, mat = if Werk.LACK[n] then nil else M.SmoothPlastic }) end
end
-- Nimmt ein Grundteil, wenn der Roboter es hat: Das kostet kein neues Teil. Der kleine Roboter der Kacheln hat nur die großen, er bekommt ein eigenes.
-- Lackteile (Schurz) tragen im Team von selbst die Teamfarbe
local function statt(w: Bauer, name: string, glied: string, form: string, g: Vector3, cf: CFrame, farbe: Color3)
	if w.figur:FindFirstChild(name) then w.setze(name, { form = form, g = g, cf = cf, farbe = farbe, mat = if Werk.LACK[name] then nil else M.SmoothPlastic })
	else w.n(glied, form, g, cf, if Werk.LACK[name] then w.frei(farbe, 0) else farbe, w.stoff) end
end
-- Farbe der Gelenke und Rohre an Armen und Beinen, damit kein blanker Stahl aus Fell, Teig oder Schale schaut
local function gelenke(w: Bauer, farbe: Color3)
	for _, n in { "Oberarm", "Kugelgelenk", "Ellbogen", "Knieplatte", "OberschenkelL", "OberschenkelR", "SchienbeinL", "SchienbeinR" } do w.setze(n, { farbe = farbe, mat = M.SmoothPlastic }) end
end
-- Kleinteile umsonst: drei Paar Grundteile am Rumpf, die unter der Hülle verschwunden wären, werden zu Kernen, Stacheln oder Streuseln.
-- lage(s) = Ort links (−1) und rechts (1) für jedes Paar; auf „Niedrig“ bleiben sie weg
local FREIE = { "Ader", "Auspuffglut", "Duese" }
local function klein(w: Bauer, form: string, g: Vector3, lagen: { (number) -> CFrame }, farbe: (number) -> Color3)
	if w.stufe < 2 then
		w.weg(FREIE)
		return
	end
	for i, n in FREIE do w.setze(n, function(s) return { form = form, g = g, cf = lagen[i](s), farbe = farbe(i), mat = M.SmoothPlastic } end) end
end
-- Runde Unterarme in eigener Farbe
local function arme(w: Bauer, farbe: Color3)
	for _, n in { "UnterarmL", "UnterarmR" } do w.setze(n, { form = "e", farbe = farbe, mat = M.SmoothPlastic }) end
end
-- Kopf: ohne Hut umgeformt, mit Hut nur gefärbt (der Hut sitzt auf dem runden Helm). kamm = der Helmkamm bleibt da und wird danach umgeformt
local function kopf(w: Bauer, form: string, g: Vector3, farbe: Color3, kamm: boolean?)
	Fo.kopf(w, form, g, nil, if kamm then { "Ohrfinne", "Ohrlicht" } else nil)
	w.setze("Kuppel", { farbe = farbe, mat = w.stoff, glanz = w.glanz })
end

BAU["Bonbon"] = function(w: Bauer)
	if w.hut then w.tief = 0.16 end
	local ROSA, HELL, MINZE = w.frei(C(255, 70, 150), -0.3), C(255, 214, 234), C(110, 226, 236)
	-- Kopf: eine runde Zuckerkugel mit schrägem Streifen, links und rechts das zugedrehte Papier
	Fo.kopf(w, "e", V(1.38, 1.3, 1.34), 0, { "Ohrfinne", "Ohrlicht", "Ohr" })
	w.weg({ "Stirn", "Kinn", "Wange", "Brustplatte", "BrustL", "BrustR", "Ader", "Rippe", "Schulterlicht", "Schurz", "Finger" })
	Fo.visier(w, "e", V(1.06, 0.56, 0.5), CF(0, 1.44, -0.48))
	if not w.hut then w.setze("Helmkamm", { g = V(0.24, 1.42, 1.42), cf = CF(0, 1.38, 0.02) * W(0, 0, 0.55), farbe = ROSA }) end
	Fo.augen(w, "z", V(0.1, 0.34, 0.34), 0.25, 1.45, -0.7)
	w.paar(function(s)
		local tuete = w.zn("kopf", "c", V(0.66, 0.56, 0.66), ROSA)
		local saum = w.zn("kopf", "z", V(0.07, 0.8, 0.8), HELL)
		w.immer(function(t, v)
			local lage = CF((if w.hut then 0.76 else 0.62) * s, 1.38, 0.02) * W(0, sin(t * 2.3 + s) * 0.12, (0.05 + sin(t * 3.1) * (0.07 + min(0.1, v * 0.01))) * s)
			w.stell(tuete, lage * CF(0.36 * s, 0, 0) * W(0, 0, PI / 2 * s))
			w.stell(saum, lage * CF(0.64 * s, 0, 0))
		end)
		if w.stufe >= 2 then w.n("kopf", "k", V(0.3, 0.3, 0.3), CF((if w.hut then 0.8 else 0.72) * s, 1.38, 0.02), MINZE) end
	end)
	-- Schultern: Lutscher mit wanderndem Kringel
	w.paar(function(s, q)
		local mitte = CF(1.2 * s, 0.86, -0.02) * W(0, PI / 2 - 0.35 * s, 0)
		w.setze("Panzer" .. q, { form = "z", g = V(0.24, 1.0, 1.0), cf = mitte })
		local a = w.zn("arm" .. q, "z", V(0.27, 0.72, 0.72), ROSA)
		local b = if w.stufe >= 2 then w.zn("arm" .. q, "z", V(0.3, 0.42, 0.42), HELL) else nil
		w.immer(function(t)
			local x, y = cos(t * 1.8) * 0.07, sin(t * 1.8) * 0.07
			w.stell(a, mitte * CF(0, y, x))
			w.stell(b, mitte * CF(0, -y, -x))
		end)
	end)
	-- Rumpf: dickes Bonbon mit zwei Streifen; Beine wie Zuckerstangen
	w.setze("Bauch", { form = "e", g = V(1.56, 1.4, 1.3), ton = 0 })
	for i = -1, 1, 2 do w.n("brust", "z", V(0.22, 1.3, 1.3), CF(0.27 * i, 0.42 + 0.14 * i, 0) * W(0, 0, -0.5), ROSA) end
	w.setze("Brustlicht", { cf = CF(0, 0.44, -0.74) * Fo.VORN })
	w.setze("Lampenring", { cf = CF(0, 0.44, -0.7) * Fo.VORN, farbe = MINZE })
	Fo.stulpe(w, "e", V(0.5, 0.5, 0.6), 0.45)
	w.paar(function(_, q) w.setze("Stiefel" .. q, { form = "e", g = V(0.62, 0.48, 1.06) }) end)
	Fo.beine(w, { form = "e", g = V(0.52, 0.6, 0.5), z = 0.1 }, { form = "z", g = V(0.66, 0.44, 0.44), z = 0.1, dreh = Fo.STEHT }, { form = "e", g = V(0.6, 0.42, 0.64) })
	for i = 0, if w.stufe >= 2 then 1 else 0 do
		w.paar(function(s, q) w.n("schiene" .. q, "z", V(0.12, 0.49, 0.49), CF(0.37 * s, -1.44 - 0.28 * i, 0) * Fo.STEHT * W(0, 0.32, 0), ROSA) end)
	end
	if w.stufe < 2 then return end
	Fo.kranz(w, "huefte", 6, "e", V(0.62, 0.42, 0.1), CF(0, -0.66, 0), 0.6, -0.65, { HELL, ROSA }) -- Papiersaum
	if w.stufe < 3 then return end
	-- Zuckerstange quer über dem Rücken
	w.weg({ "Tornister", "Tornisterdeckel", "Rueckenlicht", "Auspuff", "Auspuffglut", "Duese", "Duesenglut" })
	local a, b, c, d = V(-0.62, -0.5, 0.7), V(0.5, 1.42, 0.74), V(0.86, 1.74, 0.74), V(1.2, 1.46, 0.74)
	Fo.rohr(w, "brust", a, b, 0.22, WEISS, M.SmoothPlastic)
	Fo.rohr(w, "brust", b, c, 0.22, ROSA, M.SmoothPlastic)
	Fo.rohr(w, "brust", c, d, 0.22, WEISS, M.SmoothPlastic)
	for i = 1, 3 do Fo.rohr(w, "brust", a:Lerp(b, i * 0.27 - 0.08), a:Lerp(b, i * 0.27 + 0.03), 0.25, ROSA, M.SmoothPlastic) end
end
BAU["Erdbeere"] = function(w: Bauer)
	local BLATT, TIEF, KERN = C(92, 184, 66), C(48, 126, 48), C(255, 226, 110)
	w.weg(KOPFTEILE)
	w.weg(TECHNIK)
	w.weg(TAILLE)
	w.weg(BEINTECHNIK)
	w.weg({ "Kragen", "BrustL", "BrustR", "Finger", "Knieplatte", "Schurz" })
	-- Die Frucht: oben rund, nach unten spitz; der Kopf steckt halb unter den Blättern
	local KEGEL, KG = V(0, -0.44, 0), V(1.94, 1.7, 1.66)
	w.setze("Bauch", { form = "e", g = V(1.96, 1.5, 1.68), ton = 0 })
	w.l("brust", "c", KG, CF(KEGEL) * W(PI, 0, 0), 0)
	kopf(w, "e", V(1.34, 1.24, 1.28), w.ton(0.06))
	Fo.visier(w, "e", V(1.08, 0.52, 0.5), CF(0, 1.38, -0.46))
	Fo.augen(w, "e", V(0.27, 0.31, 0.1), 0.24, 1.39, -0.69)
	w.setze("Lampenring", { cf = CF(0, 0.5, -0.82) * Fo.VORN, farbe = BLATT })
	w.setze("Brustlicht", { cf = CF(0, 0.5, -0.86) * Fo.VORN })
	-- Blätterkranz: breit wie ein Hutrand; unter einem Hut liegt er als Kragen auf den Schultern
	local glied, mitte, tief = "kopf", CF(0, 1.9, 0), -0.2
	if w.hut then glied, mitte, tief = "brust", CF(0, 1.02, 0), -0.42 end
	for i = 1, 6 do
		local vorn = if (i == 1 or i == 6) and not w.hut then 0.26 else 0 -- vorn heben sich die Blätter: Das Gesicht bleibt frei
		wippe(w, glied, "e", V(0.7, 0.12, 1.24), mitte * W(0, (i - 0.5) * PI / 3, 0) * W(tief + vorn - (i % 2) * 0.12, 0, 0), CF(0, 0, -0.62), if i % 2 == 0 then BLATT else TIEF, nil, 0.05, 2.6)
	end
	if not w.hut then
		Fo.rohr(w, "kopf", V(0, 1.8, 0), V(0.03, 2.28, 0.03), 0.2, TIEF, M.SmoothPlastic)
		Fo.rohr(w, "kopf", V(0.02, 2.24, 0.03), V(0.3, 2.56, 0.1), 0.17, BLATT, M.SmoothPlastic)
	end
	-- Schultern: hängende Blätter; Arme und Beine sind Stängel
	w.paar(function(s, q) w.setze("Panzer" .. q, { form = "e", g = V(0.34, 1.0, 0.84), cf = CF(1.16 * s, 0.6, 0) * W(0, 0, 0.32 * s), farbe = BLATT }) end)
	faerben(w, { "Kugelgelenk", "Oberarm", "OberschenkelL", "OberschenkelR", "Hals" }, TIEF)
	faerben(w, { "SchienbeinL", "SchienbeinR", "Becken" }, BLATT)
	Fo.stulpe(w, "e", V(0.46, 0.46, 0.62), 0.42)
	w.paar(function(_, q)
		w.setze("Stiefel" .. q, { form = "e", g = V(0.66, 0.46, 1.06), ton = -0.12 })
		w.setze("Faust" .. q, { form = "e", g = V(0.5, 0.46, 0.52), farbe = BLATT, mat = M.SmoothPlastic })
	end)
	arme(w, TIEF)
	Fo.beine(w, { form = "z", g = V(0.62, 0.45, 0.45), z = 0.1, dreh = Fo.STEHT }, { form = "z", g = V(0.62, 0.43, 0.43), z = 0.1, dreh = Fo.STEHT }, { form = "e", g = V(0.56, 0.36, 0.5), y = 0.02 })
	faerben(w, { "SchenkelL", "SchenkelR" }, TIEF)
	faerben(w, { "SchieneL", "SchieneR" }, BLATT)
	klein(w, "e", V(0.15, 0.26, 0.09), {
		function(s) return aufTuete(KEGEL, KG, 1.15 * s, 0.12) end,
		function(s) return aufTuete(KEGEL, KG, 1.9 * s, 0.14) end,
		function(s) return aufTuete(KEGEL, KG, 2.72 * s, 0.5) end,
	}, function() return KERN end)
	if w.stufe < 2 then return end
	-- Kerne in versetzten Reihen, vorn und hinten; Ranken an den Beinen
	local function kern(cf: CFrame) w.n("brust", "e", V(0.15, 0.26, 0.09), cf, KERN) end
	for _, a in { -0.62, 0.62 } do
		kern(aufEi(V(0, 0.42, 0), V(1.96, 1.5, 1.68), a, 0.42))
		kern(aufTuete(KEGEL, KG, a * 1.25, 0.2))
		kern(aufTuete(KEGEL, KG, a * 0.8, 0.44))
		kern(aufTuete(KEGEL, KG, PI + a, 0.2))
	end
	w.paar(function(s, q) w.n("schiene" .. q, "z", V(0.12, 0.52, 0.52), CF(0.37 * s, -1.56, 0) * W(0.2, 0, 0.35 * s) * Fo.STEHT, TIEF) end)
	if w.stufe < 3 then return end
	kern(aufTuete(KEGEL, KG, 0, 0.32))
	kern(aufTuete(KEGEL, KG, PI, 0.42))
	-- Blüte auf dem Rücken
	local bl = aufEi(V(0, 0.42, 0), V(1.96, 1.5, 1.68), PI, 0.2)
	for i = 1, 5 do w.n("brust", "e", V(0.3, 0.38, 0.08), bl * W(0, 0, i * 2 * PI / 5) * CF(0, 0.24, -0.02), WEISS) end
	w.n("brust", "k", V(0.24, 0.24, 0.24), bl, C(255, 206, 60))
end
BAU["Panda"] = function(w: Bauer)
	local NACHT, GRAU, HALM, BLATT = C(36, 36, 44), C(196, 194, 188), C(122, 190, 78), C(84, 158, 60)
	w.weg(KOPFTEILE)
	w.weg(MECHANIK)
	w.weg(RUECKEN)
	w.weg(TAILLE)
	w.weg(BEINTECHNIK)
	w.weg({ "BrustL", "BrustR", "Finger", "Gesicht" })
	-- Kopf: breit und rund, schräge schwarze Augenflecken, Schnauze
	kopf(w, "e", V(1.66, 1.36, 1.4), w.ton(0))
	w.paar(function(s) w.n("kopf", "e", V(0.46, 0.58, 0.2), CF(0.31 * s, 1.42, -0.6) * W(0, -0.3 * s, 0.5 * s), NACHT) end)
	Fo.augen(w, "z", V(0.1, 0.27, 0.27), 0.29, 1.46, -0.7)
	w.n("kopf", "e", V(0.6, 0.4, 0.4), CF(0, 1.13, -0.62), WEISS)
	w.n("kopf", "e", V(0.24, 0.15, 0.14), CF(0, 1.24, -0.81), NACHT)
	if not w.hut then
		w.paar(function(s)
			local ohr = w.zn("kopf", "k", V(0.56, 0.56, 0.56), NACHT)
			local innen = if w.stufe >= 3 then w.zn("kopf", "e", V(0.32, 0.32, 0.12), C(110, 104, 116)) else nil
			w.immer(function(t)
				local zuck = if (t + s) % 3.7 < 0.3 then sin((t + s) % 3.7 / 0.3 * PI) * 0.3 else 0
				local lage = CF(0.6 * s, 1.84, 0.06) * W(0, 0, -zuck * s)
				w.stell(ohr, lage * CF(0.03 * s, 0.1, 0))
				w.stell(innen, lage * CF(0.03 * s, 0.1, -0.25))
			end)
		end)
	end
	-- Rumpf: Kugelbauch, der atmet, schwarzes Joch über den Schultern, runder Po
	w.setze("Bauch", { form = "e", g = V(1.86, 1.66, 1.56), ton = 0 })
	w.setze("Kragen", { form = "e", g = V(1.72, 0.66, 1.5), cf = CF(0, 0.94, 0.02), farbe = NACHT })
	statt(w, "Schurz", "huefte", "e", V(1.5, 0.96, 1.3), CF(0, -0.66, 0.02), w.lackfarbe)
	arme(w, NACHT)
	local bauch = w.zn("brust", "e", V(1.56, 1.4, 1.2), w.ton(0.3), w.stoff)
	w.immer(function(t) w.stell(bauch, CF(0, 0.16, -0.3 + sin(t * 1.7) * 0.035)) end)
	w.setze("Lampenring", { cf = CF(0, 0.44, -0.91) * Fo.VORN, farbe = NACHT })
	w.setze("Brustlicht", { cf = CF(0, 0.44, -0.96) * Fo.VORN })
	gelenke(w, NACHT)
	-- Arme und Beine: dicke schwarze Fellrollen
	w.paar(function(s, q)
		w.setze("Panzer" .. q, { form = "e", g = V(0.84, 0.86, 0.9), cf = CF(1.06 * s, 0.68, 0), farbe = NACHT })
		w.setze("Faust" .. q, { form = "e", g = V(0.6, 0.54, 0.62), farbe = NACHT, mat = M.SmoothPlastic })
		w.setze("Stiefel" .. q, { form = "e", g = V(0.8, 0.54, 1.12), farbe = NACHT, mat = M.SmoothPlastic })
	end)
	Fo.stulpe(w, "e", V(0.6, 0.58, 0.72), 0.4)
	Fo.beine(w, { form = "e", g = V(0.76, 0.8, 0.8), z = 0.1, y = -0.06 }, { form = "e", g = V(0.7, 0.74, 0.7), z = 0.1 }, { form = "e", g = V(0.66, 0.4, 0.5), z = 0.02 })
	faerben(w, { "ArmschieneL", "ArmschieneR", "SchenkelL", "SchenkelR", "SchieneL", "SchieneR", "Stiefelkappe", "Knieplatte" }, NACHT)
	-- Rücken: Bündel Bambus, schräg geschnürt
	local function halm(i: number): (Vector3, Vector3) return V(-0.86 + 0.24 * i, -0.7 - 0.1 * (i % 2), 0.86), V(0.46 + 0.3 * i, 2.0 + 0.26 * (i % 2), 0.9) end
	for i = 0, if w.stufe >= 2 then 2 else 1 do
		local a, b = halm(i)
		Fo.rohr(w, "brust", a, b, 0.22, if i == 1 then BLATT else HALM, M.SmoothPlastic)
	end
	if w.stufe < 2 then return end
	w.n("huefte", "k", V(0.34, 0.34, 0.34), CF(0, -0.62, 0.72), WEISS) -- Schwänzchen
	for i = 0, 2 do
		local a, b = halm(i)
		local d = CFrame.lookAt(a, b)
		wippe(w, "brust", "e", V(0.24, 0.06, 0.74), CF(a:Lerp(b, 0.96)) * W(0.2, 2.2 + i * 1.3, 0.3), CF(0, 0, -0.36), if i == 1 then HALM else BLATT, nil, 0.14, 2.1)
		w.n("brust", "z", V(0.07, 0.27, 0.27), CF(a:Lerp(b, 0.76 - i * 0.06)) * d.Rotation * Fo.VORN, GRAU)
	end
	w.n("brust", "q", V(0.86, 0.16, 0.3), CF(-0.06, 0.56, 0.86) * W(0, 0, 0.98 - PI / 2), C(150, 96, 52), M.Leather)
	if w.stufe < 3 then return end
	for i = 0, 2 do
		local a, b = halm(i)
		w.n("brust", "z", V(0.07, 0.27, 0.27), CF(a:Lerp(b, 0.2 + i * 0.07)) * CFrame.lookAt(a, b).Rotation * Fo.VORN, GRAU)
	end
	w.paar(function(s, q)
		for i = -1, 1 do w.n("fuss" .. q, "e", V(0.15, 0.12, 0.08), CF((0.37 + 0.18 * i) * s, -2.0 - 0.05 * abs(i), -0.66 + 0.04 * abs(i)), C(150, 144, 156)) end
	end)
end
BAU["Kätzchen"] = function(w: Bauer)
	local CREME, TIGER, ROSA, GOLDEN = C(255, 238, 208), C(150, 66, 14), C(255, 150, 160), C(255, 204, 70)
	w.weg({ "Stirn", "Ohr", "Finger", "Brustplatte", "Rueckenlicht", "Auspuffglut", "Duesenglut", "Schulterlicht", "Schnalle", "Kolben", "Beinlicht" })
	local vor = if w.hut then -0.12 else 0
	-- Kopf: ein breiter Kasten mit abgeschrägter Stirn, große spitze Ohren, helle Schnauze, senkrechte Augen
	kopf(w, "q", V(1.3, 0.78, 0.98), w.ton(0), true)
	if not w.hut then w.setze("Helmkamm", { form = "w", g = V(1.14, 0.2, 0.9), cf = CF(0, 1.86, 0.02), ton = -0.06 }) end
	Fo.visier(w, "q", V(1.12, 0.46, 0.2), CF(0, 1.47, -0.44))
	Fo.augen(w, "q", V(0.2, 0.34, 0.1), 0.3, 1.48, -0.57, 0.16)
	w.setze("Wange", function(s) return Fo.alsKlinge(s, V(0.56, 1.2, -0.26), V(0.98, 1.08, 0.08), V(0, 1, 0), 0.34, 0.2, nil, 0.1) end)
	w.setze("Kinn", { form = "w", g = V(0.4, 0.14, 0.36), cf = CF(0, 0.96, -0.56 + vor) * W(0, 0, PI), farbe = CREME })
	if not w.hut then
		w.paar(function(s)
			local teile: { { any } } = {}
			for _, x in { -1, 1 } do
				table.insert(teile, { w.zn("kopf", "w", V(0.2, 0.7, 0.3), w.ton(-0.04), w.stoff), CF(0.15 * x, 0.35, 0) * W(0, -PI / 2 * x, 0) })
				if w.stufe >= 2 then table.insert(teile, { w.zn("kopf", "w", V(0.06, 0.44, 0.18), ROSA), CF(0.09 * x, 0.26, -0.1) * W(0, -PI / 2 * x, 0) }) end
			end
			w.immer(function(t)
				local zuck = if t % 3.4 < 0.3 then sin(t % 3.4 / 0.3 * PI) * 0.3 else 0 -- ab und zu zuckt ein Ohr
				local lage = CF(0.42 * s, 1.76, 0.08) * W(0.06, 0.2 * s, -0.24 * s - (if s > 0 then zuck else 0))
				for _, e in teile do w.stell(e[1], lage * e[2]) end
			end)
		end)
	end
	w.n("kopf", "q", V(0.5, 0.28, 0.26), CF(0, 1.14, -0.6 + vor), CREME)
	w.n("kopf", "w", V(0.18, 0.1, 0.12), CF(0, 1.28, -0.7 + vor), ROSA)
	-- Schwanz: steht im Bogen hoch, geringelt, heller Zipfel
	local glieder: { Fo.Glied } = {}
	local zahl = if w.stufe >= 2 then 6 else 4
	for i = 1, zahl do table.insert(glieder, { form = if i == zahl then "w" else "q", g = V(0.3 - i * 0.012, 2.64 / zahl, 0.3 - i * 0.012), farbe = if i == zahl then CREME elseif i % 2 == 0 then TIGER else w.ton(0), mat = w.stoff }) end
	Fo.kette(w, "huefte", CF(0.2, -0.62, 0.3) * W(0, 1.0, 0) * W(-1.3, 0, 0), glieder, { krumm = 2.28 / zahl, schwung = 0.1, seit = 0.16, wind = -0.012, tempo = 2.4 })
	-- Leib: klein und kompakt, heller Latz, große eckige Pfoten
	Fo.kantig(w, { rumpf = V(1.16, 1.02, 0.96), huefte = V(0.86, 0.4, 0.6), schenkel = V(0.5, 0.56, 0.56), schiene = V(0.4, 0.5, 0.4), fuss = V(0.6, 0.38, 0.92), arm = V(0.42, 0.42, 0.6), faust = 0.52, gelenk = TIGER, pfote = CREME, mat = M.SmoothPlastic })
	w.setze("Schurz", { form = "w", g = V(0.42, 0.42, 0.18), cf = CF(0, -0.8, -0.34) * W(0, 0, PI), farbe = CREME })
	w.setze("Tornister", { g = V(0.86, 0.8, 0.26), cf = CF(0, 0.44, 0.56), farbe = w.ton(-0.12), mat = w.stoff })
	w.setze("Tornisterdeckel", { form = "q", g = V(0.4, 0.4, 0.12), cf = CF(0, 0.46, 0.7) * Fo.RAUTE, farbe = TIGER })
	w.setze("Lampenring", { form = "q", g = V(0.12, 0.46, 0.46), cf = CF(0, 0.44, -0.6) * Fo.VORN, farbe = TIGER })
	w.setze("Brustlicht", { form = "q", g = V(0.14, 0.32, 0.32), cf = CF(0, 0.44, -0.64) * Fo.VORN })
	w.paar(function(s, q)
		w.setze("Brust" .. q, { form = "q", g = V(0.42, 0.74, 0.16), cf = CF(0.24 * s, 0.54, -0.5) * W(0.08, -0.22 * s, 0), farbe = CREME })
		w.setze("Panzer" .. q, { form = "q", g = V(0.6, 0.5, 0.76), cf = CF(0.98 * s, 0.76, 0) * W(0, 0, -0.3 * s), ton = 0.06 })
	end)
	w.setze("Stiefelkappe", { farbe = CREME })
	for _, q in { "L", "R" } do w.setze("Oberschenkel" .. q, { farbe = w.ton(-0.1) }) end
	-- Streifen aus Grundteilen: Flanken und Rücken
	local nr = 0
	w.setze("Rippe", function(s)
		nr += 1
		return { form = "w", g = V(0.05, 0.14, 0.66), cf = CF(0.585 * s, 0.6 - 0.3 * ((nr - 1) % 2), 0.12) * W(0.2, PI, 0), farbe = TIGER, mat = M.SmoothPlastic }
	end)
	w.setze("Ader", function(s) return { form = "w", g = V(0.05, 0.14, 0.4), cf = CF(0.26 * s, 0.74, 0.7) * W(0, PI / 2 * s, 0) * W(0.3, 0, 0), farbe = TIGER, mat = M.SmoothPlastic } end)
	w.setze("Auspuff", function(s) return { form = "w", g = V(0.05, 0.14, 0.4), cf = CF(0.26 * s, 0.18, 0.7) * W(0, PI / 2 * s, 0) * W(0.3, 0, 0), farbe = TIGER, mat = M.SmoothPlastic } end)
	w.weg({ "Duese" })
	if w.stufe < 2 then return end
	-- Halsband mit eckiger Schelle
	w.setze("Kragen", { farbe = w.frei(C(214, 40, 60)), form = "q", g = V(0.16, 0.94, 0.98), cf = CF(0, 0.94, 0) * Fo.STEHT, mat = M.Leather })
	Fo.vieleck(w, "brust", CF(0, 0.84, -0.6), 3, 0.28, 0.2, GOLDEN, M.Foil)
	w.paar(function(s, q)
		w.n("schiene" .. q, "q", V(0.42, 0.1, 0.46), CF(0.37 * s, -1.56, -0.04), TIGER, w.stoff)
		w.n("arm" .. q, "w", V(0.52, 0.06, 0.3), CF(1.02 * s, 1.0, 0) * W(0, 0, -0.3 * s), TIGER, w.stoff)
	end)
	if w.stufe < 3 then return end
	if not w.hut then for i = -1, 1 do w.n("kopf", "w", V(0.12, 0.05, 0.56), CF(0.22 * i, 1.85, -0.08) * W(-0.22, 0, 0) * W(0, PI, 0), TIGER, w.stoff) end end
	w.n("brust", "q", V(0.18, 0.04, 0.03), CF(0, 0.81, -0.71), C(90, 50, 10))
	w.paar(function(s, q)
		for i = 0, 1 do w.n("kopf", "q", V(0.5, 0.03, 0.03), CF(0.5 * s, 1.2 - 0.1 * i, -0.66 + vor) * W(0, 0.35 * s, (0.12 - 0.26 * i) * s), WEISS) end
		for i = -1, 1, 2 do w.n("fuss" .. q, "q", V(0.04, 0.2, 0.06), CF((0.37 + 0.11 * i) * s, -2.1, -0.6), C(170, 120, 80)) end -- Zehen
		w.n("schenkel" .. q, "w", V(0.05, 0.14, 0.44), CF(0.63 * s, -0.98, 0) * W(0.2, PI, 0), TIGER)
	end)
end
BAU["Marienkäfer"] = function(w: Bauer)
	local NACHT, MATT, ELFENBEIN = C(28, 26, 32), C(62, 58, 72), C(246, 240, 226)
	w.weg(KOPFTEILE)
	w.weg(MECHANIK)
	w.weg(RUECKEN)
	w.weg(BEINTECHNIK)
	w.weg({ "Finger", "Schurz", "Schnalle", "BrustL", "BrustR" })
	-- Kopf: klein, flach, schwarz, zwei helle Wangenflecken, zwei Fühler
	kopf(w, "e", V(1.24, 1.0, 1.12), NACHT)
	Fo.visier(w, "e", V(0.98, 0.5, 0.46), CF(0, 1.42, -0.4), C(58, 50, 60))
	Fo.augen(w, "z", V(0.1, 0.32, 0.32), 0.25, 1.43, -0.65)
	-- Panzer: zwei Deckflügel als große Halbkugel auf dem Rücken. Ab und zu klappen sie auf, darunter zittern die hellen Flügel
	local G = V(1.72, 2.86, 1.2)
	local ORTE = { { PI + 0.62, 0.42 }, { PI - 0.1, 0.02 }, { PI + 0.66, -0.36 } }
	w.paar(function(s)
		local deck = w.zn("brust", "e", G, w.ton(0), w.stoff)
		if deck then
			deck.teil.Reflectance = w.glanz
			table.insert(w.lack, deck.teil)
		end
		local punkte: { any } = {}
		for i = 1, if w.stufe >= 2 then 3 else 1 do
			local o = ORTE[i]
			table.insert(punkte, { w.zn("brust", "e", V(0.56, 0.56, 0.12), NACHT), aufEi(Vector3.zero, G, if s > 0 then 2 * PI - o[1] else o[1], o[2]) })
		end
		local zart = if w.stufe >= 2 then w.zn("brust", "e", V(0.86, 2.3, 0.06), C(226, 240, 255), M.Glass, 0.45) else nil
		w.immer(function(t, v)
			local auf = math.clamp(sin(t * 0.8) * 3 - 1.7 + min(0.3, v * 0.03), 0, 1) * (if w.hut then 0.1 else 1) -- unter einem Hut bleibt oben kein Platz
			local lage = CF(0.08 * s, 1.34, 0.6) * W(-0.1 - auf * 0.42, 0, (0.02 + auf * 0.75) * s) * CF(0.44 * s, -1.2, 0.34)
			w.stell(deck, lage)
			for _, p in punkte do w.stell(p[1], lage * p[2]) end
			w.stell(zart, CF(0.1 * s, 1.1, 0.72) * W(-0.12, 0, (0.24 + auf * (0.95 + sin(t * 38) * 0.14)) * s) * CF(0.2 * s, -1.1, 0.1))
		end)
	end)
	if not w.hut then
		w.paar(function(s)
			Fo.rohr(w, "kopf", V(0.26 * s, 1.74, -0.24), V(0.62 * s, 2.36, -0.4), 0.09, MATT, M.SmoothPlastic)
			w.n("kopf", "k", V(0.26, 0.26, 0.26), CF(0.64 * s, 2.42, -0.41), NACHT)
		end)
	end
	-- Rumpf: schwarzer Leib mit Ringen, Halsschild mit zwei hellen Flecken, schmale Schultern
	w.setze("Bauch", { form = "e", g = V(1.4, 1.5, 1.4), farbe = MATT })
	w.setze("Kragen", { form = "e", g = V(1.66, 0.62, 1.4), cf = CF(0, 0.96, 0), farbe = NACHT })
	w.setze("Lampenring", { cf = CF(0, 0.44, -0.72) * Fo.VORN, farbe = NACHT, mat = M.SmoothPlastic })
	w.setze("Brustlicht", { cf = CF(0, 0.44, -0.77) * Fo.VORN })
	gelenke(w, NACHT)
	faerben(w, { "Taille" }, MATT)
	w.paar(function(s, q)
		w.setze("Panzer" .. q, { form = "e", g = V(0.56, 0.6, 0.72), cf = CF(1.02 * s, 0.7, 0), farbe = NACHT })
		w.setze("Stiefel" .. q, { form = "e", g = V(0.6, 0.42, 1.04) })
		w.setze("Schenkel" .. q, { form = "z", g = V(0.5, 0.42, 0.42), cf = CF(0.37 * s, -1.06, 0) * Fo.STEHT, farbe = NACHT })
		w.setze("Schiene" .. q, { form = "e", g = V(0.4, 0.62, 0.42), cf = CF(0.37 * s, -1.66, 0), farbe = NACHT })
	end)
	w.setze("Stiefelkappe", { form = "e", g = V(0.5, 0.36, 0.42) })
	arme(w, NACHT)
	Fo.stulpe(w, "e", V(0.42, 0.42, 0.6), 0.42)
	if w.stufe < 2 then return end
	w.paar(function(s)
		w.n("kopf", "e", V(0.2, 0.32, 0.36), CF(0.54 * s, 1.5, -0.22), ELFENBEIN)
		w.n("brust", "e", V(0.42, 0.26, 0.2), CF(0.5 * s, 0.98, -0.52) * W(0, -0.7 * s, 0.3 * s), ELFENBEIN)
		-- ein Paar kurze Käferbeinchen an der Hüfte
		Fo.rohr(w, "huefte", V(0.4 * s, -0.5, -0.12), V(1.12 * s, -0.66, -0.34), 0.13, NACHT, M.SmoothPlastic)
		Fo.rohr(w, "huefte", V(1.1 * s, -0.64, -0.34), V(1.3 * s, -1.22, -0.44), 0.1, MATT, M.SmoothPlastic)
	end)
	if w.stufe < 3 then return end
	for i = 0, 1 do reif(w, "brust", V(0, 0.42, 0), V(1.4, 1.5, 1.4), 0.3 - 0.85 * i, 0.08, NACHT) end -- Bauchringe
	w.n("brust", "e", V(0.12, 0.5, 0.3), CF(0, 1.2, 0.86), NACHT) -- Schildchen zwischen den Flügeln
end
BAU["Eiscreme"] = function(w: Bauer)
	local MINT, VANILLE, BEERE, ROST, GUSS = w.frei(C(150, 240, 206), 0.2), C(255, 238, 190), C(255, 158, 190), C(164, 104, 48), w.frei(C(236, 84, 138), -0.3)
	w.weg(KOPFTEILE)
	w.weg(MECHANIK)
	w.weg(RUECKEN)
	w.weg(TAILLE)
	w.weg(BEINTECHNIK)
	w.weg({ "BrustL", "BrustR", "Finger", "Kragen", "Schurz" })
	arme(w, C(196, 140, 82))
	gelenke(w, C(196, 140, 82))
	-- Oberste Kugel: Minze mit Beerenguss, Kirsche und Waffelröllchen
	local KM, KG = V(0, 1.38, 0), V(1.5, 1.36, 1.46)
	kopf(w, "e", KG, MINT)
	Fo.visier(w, "e", V(1.08, 0.54, 0.5), CF(0, 1.36, -0.5))
	Fo.augen(w, "z", V(0.1, 0.32, 0.32), 0.25, 1.37, -0.73)
	if not w.hut then
		w.n("kopf", "e", V(1.42, 0.72, 1.4), CF(0, 1.82, 0.02), GUSS, nil, nil, 0.1)
		w.n("kopf", "k", V(0.36, 0.36, 0.36), CF(-0.08, 2.26, -0.06), C(196, 24, 44), nil, nil, 0.2)
		Fo.rohr(w, "kopf", V(0.3, 1.9, 0.2), V(0.72, 2.92, 0.5), 0.26, C(224, 170, 100), M.Cardboard)
	end
	-- Zweite Kugel und Schulterkugeln
	local BM, BG = V(0, 0.42, 0), V(1.72, 1.56, 1.6)
	w.setze("Bauch", { form = "e", g = BG, farbe = VANILLE })
	w.setze("Lampenring", { cf = CF(0, 0.5, -0.78) * Fo.VORN, farbe = ROST, mat = M.SmoothPlastic })
	w.setze("Brustlicht", { cf = CF(0, 0.5, -0.83) * Fo.VORN })
	w.paar(function(s, q)
		w.setze("Panzer" .. q, { form = "k", g = V(0.94, 0.94, 0.94), cf = CF(1.12 * s, 0.78, 0), farbe = if s < 0 then BEERE else C(150, 240, 206) })
		w.setze("Faust" .. q, { form = "k", g = V(0.5, 0.5, 0.5), farbe = VANILLE, mat = M.SmoothPlastic })
		w.setze("Stiefel" .. q, { form = "e", g = V(0.62, 0.44, 1.02), farbe = C(196, 140, 82), mat = M.Cardboard })
	end)
	-- Waffeltüte: umgedrehter Kegel unter der Kugel
	local TM, TG = V(0, -0.86, 0), V(1.66, 1.7, 1.66)
	w.l("huefte", "c", TG, CF(TM) * W(PI, 0, 0), 0)
	w.n("huefte", "z", V(0.2, 1.72, 1.72), CF(0, -0.16, 0) * Fo.STEHT, ROST, M.Cardboard)
	Fo.stulpe(w, "z", V(0.5, 0.5, 0.5), 0.45, 0, ROST)
	Fo.beine(w, { form = "e", g = V(0.44, 0.6, 0.44), z = 0.1 }, { form = "z", g = V(0.6, 0.5, 0.5), z = 0.1, dreh = Fo.STEHT }, { form = "e", g = V(0.58, 0.36, 0.5) })
	-- Guss läuft an der Brust herunter: Nasen fest, ein Tropfen wandert und wächst neu
	local function nase(m: Vector3, g: Vector3, a: number, h: number, lang: number, farbe: Color3, glied: string)
		w.n(glied, "e", V(0.3, lang, 0.2), aufEi(m, g, a, h) * CF(0, 0, 0.03), farbe, nil, nil, 0.1)
	end
	local tropfen = w.zn("brust", "e", V(0.2, 0.3, 0.2), GUSS)
	w.immer(function(t)
		local k = t * 0.22 % 1
		w.stell(tropfen, aufEi(BM, BG, 0.62, 0.35 - k * 1.1))
		if tropfen then tropfen.teil.Transparency = if k > 0.88 then (k - 0.88) / 0.12 else 0 end
	end)
	if w.stufe < 2 then return end
	for i = 1, 3 do nase(BM, BG, 0.62 + (i - 2) * 1.05 - 0.5, 0.52 - 0.12 * (i % 2), 0.5 + 0.14 * (i % 2), GUSS, "brust") end
	if not w.hut then
		for _, a in { -0.95, 0.95, 2.3, -2.4 } do nase(KM, KG, a, 0.34, 0.56, GUSS, "kopf") end
	end
	-- Waffelrillen: gegeneinander gekippte Reifen ergeben Rauten
	for i = 0, 3 do
		local f = 0.18 + 0.17 * i
		local d = TG.X * (1 - f) + 0.05
		w.n("huefte", "z", V(0.045, d, d), CF(0, TM.Y + TG.Y * (0.5 - f), 0) * W(0, 0, if i % 2 == 0 then 0.24 else -0.24) * Fo.STEHT, ROST)
	end
	w.paar(function(s, q) w.n("schiene" .. q, "z", V(0.05, 0.55, 0.55), CF(0.37 * s, -1.62, 0) * W(0, 0, 0.3 * s) * Fo.STEHT, ROST) end)
	if w.stufe < 3 then return end
	-- Rücken: ein bunter Eislöffel steckt schräg im Eis; oben Streusel
	Fo.rohr(w, "brust", V(-0.42, -0.3, 0.84), V(0.36, 1.02, 0.8), 0.13, C(70, 200, 230), M.SmoothPlastic)
	w.n("brust", "e", V(0.46, 0.62, 0.14), CF(0.47, 1.22, 0.78) * W(-0.1, 0, -0.5), C(70, 200, 230))
	for i = 1, 5 do
		local cf = if w.hut then aufEi(BM, BG, i * 1.3, 0.62) else aufEi(V(0, 1.82, 0.02), V(1.42, 0.72, 1.4), i * 1.25, 0.72)
		w.n(if w.hut then "brust" else "kopf", "q", V(0.06, 0.22, 0.06), cf * W(0, 0, i * 1.1), Werk.wert({ GELB, CYAN, WEISS, GRUEN, LILA }, i))
	end
end
BAU["Schokolade"] = function(w: Bauer)
	if w.hut then w.tief = 0.2 end
	local SILBER, CREME, SCHLEIFE = C(214, 220, 232), C(240, 214, 168), w.frei(C(190, 34, 52), -0.4)
	w.weg(KOPFTEILE)
	w.weg(MECHANIK)
	w.weg(RUECKEN)
	w.weg(BEINTECHNIK)
	w.weg({ "Kragen", "Finger", "Schurz", "Schnalle", "Guertelstreifen" })
	-- Die Tafel: ein breites Brett hinter dem ganzen Körper, oben rechts abgebissen
	local Z = 0.72
	local tafel = {}
	local function stueck(glied: string, g: Vector3, cf: CFrame, ton: number) table.insert(tafel, w.l(glied, "q", g, cf, ton)) end
	stueck("brust", V(2.24, 2.36, 0.28), CF(0, 0.32, Z), -0.26)
	if not w.hut then -- hinter dem Kopf wäre das obere Stück einer Krempe im Weg
		stueck("brust", V(1.02, 1.0, 0.28), CF(-0.61, 2.0, Z), -0.26)
		stueck("brust", V(0.62, 0.86, 0.25), CF(0.06, 1.58, Z) * W(0, 0, -0.42), -0.26)
	end
	local rueckwand = #tafel
	-- Silberpapier steht unten ab, die Banderole hält es zusammen
	w.n("brust", "q", V(2.4, 1.1, 0.42), CF(0, -0.5, Z), SILBER, M.Foil, nil, 0.25)
	w.n("brust", "q", V(2.46, 0.4, 0.5), CF(0, -0.42, Z), SCHLEIFE, M.Leather)
	-- Kopf: ein quadratisches Riegelstück mit erhabenem Feld
	kopf(w, "q", V(1.2, 0.98, 1.06), w.ton(0), true)
	if not w.hut then w.setze("Helmkamm", { form = "q", g = V(0.84, 0.16, 0.74), cf = CF(0, 1.92, 0), ton = 0.14 }) end
	Fo.visier(w, "q", V(0.98, 0.44, 0.24), CF(0, 1.43, -0.46))
	Fo.augen(w, "q", V(0.28, 0.24, 0.1), 0.24, 1.44, -0.58)
	-- Rumpf: zwei mal drei Stücke mit tiefen Fugen
	w.setze("Bauch", { form = "q", g = V(1.24, 1.42, 0.86), ton = -0.4 })
	w.paar(function(s, q)
		w.setze("Brust" .. q, { g = V(0.62, 0.48, 0.28), cf = CF(0.34 * s, 0.94, -0.48), ton = 0.1 })
		stueck("brust", V(0.62, 0.48, 0.28), CF(0.34 * s, 0.4, -0.48), 0.1)
		if w.stufe >= 2 then stueck("brust", V(0.62, 0.44, 0.28), CF(0.34 * s, -0.12, -0.46), 0.1) end
		w.setze("Panzer" .. q, { form = "q", g = V(0.36, 0.72, 0.98), cf = CF(0.94 * s, 0.82, 0), ton = 0.06 })
		stueck("arm" .. q, V(0.34, 0.6, 0.9), CF(1.32 * s, 0.74, 0), 0.06)
		w.setze("Faust" .. q, { form = "q", g = V(0.46, 0.44, 0.46), farbe = CREME, mat = M.SmoothPlastic })
		w.setze("Stiefel" .. q, { form = "q", g = V(0.62, 0.36, 1.02), ton = -0.2 })
	end)
	w.setze("Lampenring", { cf = CF(0, 0.67, -0.62) * Fo.VORN, farbe = CREME, mat = M.SmoothPlastic })
	w.setze("Brustlicht", { cf = CF(0, 0.67, -0.67) * Fo.VORN })
	gelenke(w, w.ton(-0.3))
	Fo.stulpe(w, "q", V(0.52, 0.5, 0.52), 0.42, 0.1)
	Fo.beine(w, { form = "q", g = V(0.54, 0.54, 0.52), z = 0.1, ton = 0.06 }, { form = "q", g = V(0.56, 0.6, 0.56), z = 0.08, ton = 0.06 }, { form = "q", g = V(0.68, 0.24, 0.5), y = 0.02, z = -0.03, ton = 0.1 })
	if w.stufe < 2 then return end
	-- Papierecken flattern
	w.paar(function(s)
		wippe(w, "brust", "c", V(0.86, 0.5, 0.06), CF(0.74 * s, -1.0, Z - 0.12) * W(-0.3, 0, 0.16 * s), CF(0, -0.24, 0) * W(PI, 0, 0), SILBER, M.Foil, 0.12, 3.1)
	end)
	w.paar(function(s) w.l("kopf", "q", V(0.1, 0.62, 0.7), CF(0.62 * s, 1.4, 0), 0.14) end)
	-- Rücken: Rippen der Tafel
	local ruecken = {}
	for i = 0, 1 do
		for _, x in { -0.54, 0.54 } do table.insert(ruecken, w.l("brust", "q", V(0.92, 0.6, 0.14), CF(x, 1.12 - i * 0.74, Z + 0.17), 0.08)) end
	end
	local alle = table.clone(ruecken)
	for i = rueckwand + 1, #tafel do table.insert(alle, tafel[i]) end
	w.immer(function(t) -- Glanz wandert über die Stücke
		local k = t * 1.6 % (#alle + 4)
		for i, p in alle do p.Color = w.ton(0.08 + 0.17 * max(0, 1 - abs(i - k) / 1.4)) end
	end)
	if w.stufe < 3 then return end
	if not w.hut then w.l("brust", "q", V(0.86, 0.6, 0.14), CF(-0.58, 2.04, Z + 0.17), 0.08) end
	w.n("brust", "q", V(0.6, 0.3, 0.06), CF(0, -0.42, Z + 0.26), CREME) -- helles Feld auf der Banderole
	w.paar(function(s) -- Papierzacken vorn
		w.n("brust", "q", V(0.5, 0.16, 0.05), CF(0.62 * s, 0.06, Z + 0.2) * W(-0.3, 0, 0.1 * s), SILBER, M.Foil, nil, 0.25)
		w.n("brust", "k", V(0.13, 0.13, 0.13), CF(0.34 * s, 0.94, -0.62), CREME) -- Nüsse
	end)
end
BAU["Tarnfleck"] = function(w: Bauer)
	local OLIV, SAND, MOOS, BRAUN, NETZ = C(38, 50, 26), C(190, 172, 116), C(118, 136, 66), C(92, 66, 40), C(120, 146, 62)
	local TARN = { OLIV, SAND, C(120, 82, 46) }
	w.weg({ "Stirn", "Wange", "Ohr", "Schulterlicht", "Ader", "Rippe", "Tornisterdeckel", "Rueckenlicht", "Auspuff", "Auspuffglut", "Duese", "Duesenglut", "Finger", "Brustplatte", "Beinlicht" })
	-- Kopf: niedrig, darüber der Schlapphut mit breiter Krempe, im Nacken Tarnfransen
	kopf(w, "e", V(1.22, 1.14, 1.2), w.ton(-0.3), true)
	Fo.visier(w, "e", V(1.02, 0.5, 0.5), CF(0, 1.4, -0.42))
	Fo.augen(w, "e", V(0.32, 0.22, 0.1), 0.24, 1.42, -0.67, -0.1)
	if not w.hut then
		w.setze("Helmkamm", { form = "z", g = V(0.46, 1.16, 1.16), cf = CF(0, 1.98, 0.02) * Fo.STEHT, ton = 0.08 })
		w.l("kopf", "e", V(2.36, 0.22, 2.3), CF(0, 1.76, 0.02) * W(0.04, 0, 0.03), -0.08)
	end
	-- Rücken: großer Rucksack, quer darauf die Schlafrolle, seitlich die Peilstange
	w.setze("Tornister", { form = "q", g = V(1.5, 1.56, 0.72), cf = CF(0, 0.24, 0.92), ton = -0.18 })
	w.n("brust", "z", V(2.9, 0.62, 0.62), CF(0, 1.32, 1.0), SAND, M.Leather)
	local stange = w.zn("brust", "z", V(1.9, 0.08, 0.08), OLIV, M.Metal)
	w.immer(function(t, v) w.stell(stange, CF(-0.84, 0.9, 1.3) * W(sin(t * 2.1) * 0.03 + min(0.2, v * 0.01), 0, 0.06 + sin(t * 1.7) * 0.05) * CF(0, 0.95, 0) * Fo.STEHT) end)
	-- Weste mit vier Magazintaschen
	w.setze("Bauch", { form = "e", g = V(1.56, 1.42, 1.24), ton = -0.12 })
	w.setze("Kragen", { form = "e", g = V(1.3, 0.5, 1.2), cf = CF(0, 0.98, 0.02), ton = 0.1 })
	w.paar(function(s, q)
		w.setze("Brust" .. q, { g = V(0.44, 0.56, 0.26), cf = CF(0.46 * s, 0.58, -0.56) * W(0.06, -0.3 * s, 0), ton = 0.08 })
		w.l("brust", "q", V(0.42, 0.46, 0.26), CF(0.42 * s, 0.02, -0.5) * W(-0.14, -0.3 * s, 0), 0.08)
		-- Schultern: Taschen mit Klappe
		w.setze("Panzer" .. q, { form = "q", g = V(0.52, 0.66, 0.78), cf = CF(1.12 * s, 0.7, 0) * W(0, 0, -0.1 * s) })
		w.l("arm" .. q, "q", V(0.6, 0.24, 0.86), CF(1.13 * s, 0.98, 0) * W(0, 0, -0.1 * s), -0.2)
		w.setze("Stiefel" .. q, { form = "q", g = V(0.6, 0.38, 1.0), farbe = BRAUN, mat = M.Leather })
		w.setze("Faust" .. q, { farbe = OLIV, mat = M.Leather })
	end)
	w.setze("Lampenring", { cf = CF(0, 0.44, -0.66) * Fo.VORN, farbe = OLIV })
	w.setze("Brustlicht", { cf = CF(0, 0.44, -0.7) * Fo.VORN })
	Fo.stulpe(w, "q", V(0.5, 0.44, 0.54), 0.42, -0.1)
	if not w.team then -- schon die Grundteile wechseln zwischen Hell, Mittel und Dunkel
		for _, e in { { MOOS, "BrustL", "PanzerR", "SchenkelR", "SchieneL" }, { OLIV, "PanzerL", "SchenkelL", "Kragen" }, { SAND, "ArmschieneL" }, { BRAUN, "Schurz" } } :: { { any } } do
			for i = 2, #e do w.setze(e[i], { farbe = e[1] }) end
		end
	end
	-- Beine: weite Hose, Knieschützer, hohe Stiefel
	Fo.beine(w, { form = "e", g = V(0.62, 0.78, 0.62), z = 0.1 }, { form = "z", g = V(0.6, 0.52, 0.52), z = 0.08, y = -0.06, dreh = Fo.STEHT, ton = -0.35 }, { form = "e", g = V(0.58, 0.36, 0.5), ton = -0.2 })
	w.setze("Knieplatte", { form = "e", g = V(0.5, 0.42, 0.46), farbe = OLIV, mat = M.Leather })
	if w.stufe < 2 then return end
	-- Fransen im Nacken
	for i = 1, 4 do
		local a = PI + (({ -1.66, -1.12, 1.12, 1.66 })[i]) -- in der Mitte liegt die Schlafrolle
		if w.hut then wippe(w, "brust", "e", V(0.34, 0.6, 0.08), CF(0, 1.06, 0.04) * W(0, -a, 0) * CF(0, 0, -0.62), CF(0, -0.26, 0), if i % 2 == 0 then NETZ else MOOS, nil, 0.16, 2)
		else wippe(w, "kopf", "e", V(0.34, 0.72, 0.08), CF(0, 1.74, 0.02) * W(0, -a, 0) * CF(0, 0, -0.98), CF(0, -0.3, 0), if i % 2 == 0 then NETZ else MOOS, nil, 0.16, 2) end
	end
	-- Flecken in drei Tönen, jeder anders groß und gedreht
	local function fleck(glied: string, cf: CFrame, b: number, h: number, i: number, dick: number?) w.n(glied, "e", V(b, h, dick or 0.1), cf * W(0, 0, i * 1.7), Werk.wert(TARN, i)) end
	fleck("brust", CF(-0.34, 0.72, 1.28), 0.9, 0.56, 1)
	w.l("brust", "q", V(1.02, 0.66, 0.2), CF(0, -0.12, 1.32), 0.06) -- Außentasche mit Klappe
	fleck("brust", CF(0.26, -0.2, 1.42), 0.6, 0.46, 2)
	fleck("brust", CF(0.5, 0.62, -0.7) * W(0.06, -0.3, 0), 0.46, 0.38, 1)
	fleck("brust", CF(-0.42, 0.06, -0.64) * W(-0.14, 0.3, 0), 0.5, 0.34, 2)
	fleck("brust", CF(-0.5, 0.76, -0.68) * W(0.06, 0.3, 0), 0.34, 0.26, 3)
	w.paar(function(s, q) fleck("arm" .. q, CF(1.36 * s, 0.68, -0.1) * W(0, -PI / 2 * s, 0), 0.66, 0.46, if s < 0 then 2 else 1, 0.14) end)
	w.paar(function(s, q) fleck("schenkel" .. q, CF(0.42 * s, -0.98, -0.24) * W(0, -0.3 * s, 0), 0.5, 0.42, if s < 0 then 1 else 2) end)
	if not w.hut then
		w.n("kopf", "z", V(0.12, 1.2, 1.2), CF(0, 1.84, 0.02) * Fo.STEHT, BRAUN, M.Leather)
	end
	if w.stufe < 3 then return end
	w.paar(function(s) w.n("brust", "z", V(0.07, 0.68, 0.68), CF(0.98 * s, 1.32, 1.0), BRAUN, M.Leather) end) -- Riemen um die Rolle
	w.l("brust", "q", V(1.1, 0.24, 0.26), CF(0, 0.2, 1.33), -0.3)
	w.n("brust", "q", V(0.14, 0.2, 0.06), CF(0, 0.06, 1.47), SAND, M.Metal)
	fleck("brust", CF(0.46, 0.7, 1.28), 0.52, 0.42, 2)
	if not w.hut then
		w.n("kopf", "e", V(0.96, 0.08, 0.62), CF(0.6, 1.84, -0.52) * W(0.1, 0.8, -0.1), OLIV)
		w.n("kopf", "e", V(0.8, 0.08, 0.56), CF(-0.68, 1.85, 0.42) * W(-0.06, 0.6, 0.1), SAND)
	end
	w.paar(function(s, q)
		fleck("schiene" .. q, CF(0.5 * s, -1.6, -0.2) * W(0, -0.7 * s, 0), 0.3, 0.4, if s < 0 then 2 else 3)
		for i = 0, 1 do w.n("schiene" .. q, "q", V(0.34, 0.035, 0.04), CF(0.37 * s, -1.6 - 0.2 * i, -0.28), SAND) end -- Schnürung
	end)
end
BAU["Zebra"] = function(w: Bauer)
	local FELL, NACHT, MAUL = C(244, 243, 238), C(30, 30, 36), C(70, 62, 66)
	local fell = w.frei(FELL, 0.1)
	w.weg({ "Stirn", "Ohr", "Rueckenlicht", "Duesenglut", "Auspuffglut", "Schulterlicht", "Tornisterdeckel", "Beinlicht", "Kolben", "Schnalle", "Finger" })
	local vor = if w.hut then -0.1 else 0
	-- Kopf: schmal und lang, aus zwei Keilen geschnitten, kantige Kiefer, hohe Ohren
	kopf(w, "q", V(0.76, 0.86, 0.9), fell)
	Fo.visier(w, "q", V(0.86, 0.26, 0.24), CF(0, 1.6, -0.42))
	Fo.augen(w, "q", V(0.22, 0.24, 0.1), 0.3, 1.6, -0.56, 0.2)
	w.n("kopf", "q", V(0.5, 0.44, 0.96), CF(0, 1.2, -0.8 + vor) * W(-0.3, 0, 0), fell, w.stoff)
	if not w.hut then w.setze("Helmkamm", { form = "w", g = V(0.7, 0.2, 0.84), cf = CF(0, 1.88, 0.02) }) end
	w.n("kopf", "q", V(0.56, 0.44, 0.34), CF(0, 1.02, -1.28 + vor) * W(-0.3, 0, 0), MAUL)
	w.setze("Kinn", { form = "w", g = V(0.4, 0.2, 0.8), cf = CF(0, 0.94, -0.66 + vor) * W(-0.1, 0, PI), farbe = FELL })
	w.setze("Wange", function(s) return { form = "q", g = V(0.08, 0.12, 0.7), cf = CF(0.37 * s, 1.2, -0.06) * W(0.5, 0, 0), farbe = NACHT } end)
	-- Bürstenmähne: gezackte Platten vom Scheitel bis in den Rücken, eine Welle läuft hindurch
	local maehne: { { any } } = {}
	local viele = if w.stufe >= 3 then 6 elseif w.stufe == 2 then 4 else 2
	if not w.hut then
		w.paar(function(s) Fo.zacke(w, "kopf", CF(0.27 * s, 1.78, 0.14) * W(0, 0.35 * s, -0.2 * s), 0.28, 0.66, 0.14, fell, w.stoff) end)
		for i = 0, viele - 1 do
			local a = -0.7 + i * 2.5 / (viele - 1)
			table.insert(maehne, { w.zn("kopf", "w", V(0.16, 0.52, 0.46 * (if viele == 6 then 1 else 1.35)), if i % 2 == 0 then NACHT else WEISS, M.SmoothPlastic), CF(0, 1.38, 0.02) * W(a, 0, 0) * CF(0, 0.66, 0) })
		end
	end
	if w.stufe >= 2 then
		for i = 0, 2 do table.insert(maehne, { w.zn("brust", "w", V(0.16, 0.46, 0.44), if i % 2 == 0 then NACHT else WEISS, M.SmoothPlastic), CF(0, 0.94 - 0.38 * i, 0.72) * W(PI / 2 - 0.2 + 0.2 * i, 0, 0) }) end
	end
	w.immer(function(t, v) for i, e in maehne do w.stell(e[1], (e[2] :: CFrame) * W(0, 0, sin(t * (3 + min(4, v * 0.2)) - i * 0.7) * 0.13)) end end)
	-- Leib: schlank, lange Unterschenkel, gespaltene Hufe
	Fo.kantig(w, { rumpf = V(1.16, 1.18, 1.12), huefte = V(0.88, 0.4, 0.66), schenkel = V(0.5, 0.7, 0.62), schiene = V(0.3, 0.66, 0.32), fuss = V(0.44, 0.36, 0.6), arm = V(0.4, 0.4, 0.66), faust = 0.4, gelenk = NACHT, mat = M.SmoothPlastic })
	w.paar(function(s, q)
		w.setze("Brust" .. q, { form = "w", g = V(0.5, 0.2, 0.86), cf = CF(0.3 * s, 0.56, -0.6) * W(PI / 2, 0, 0) * W(0, 0, 0.16 * s) })
		w.setze("Panzer" .. q, { form = "w", g = V(0.94, 0.42, 0.62), cf = CF(0.98 * s, 0.86, 0) * W(0, 0, -0.5 * s) * W(0, PI / 2 * s, 0) })
		w.setze("Oberschenkel" .. q, { farbe = fell })
		w.setze("Unterarm" .. q, { farbe = fell })
	end)
	w.setze("Stiefelkappe", function(s) return { form = "w", g = V(0.56, 0.42, 0.5), cf = CF(0.37 * s, -2.06, -0.46) } end)
	w.setze("Brustplatte", { form = "q", g = V(0.86, 0.18, 0.2), cf = CF(0, 0.02, -0.52), farbe = NACHT, mat = M.SmoothPlastic })
	w.setze("Lampenring", { form = "q", g = V(0.12, 0.46, 0.46), cf = CF(0, 0.44, -0.74) * Fo.VORN * W(PI / 4, 0, 0), farbe = NACHT })
	w.setze("Brustlicht", { form = "q", g = V(0.14, 0.32, 0.32), cf = CF(0, 0.44, -0.78) * Fo.VORN * W(PI / 4, 0, 0) })
	w.setze("Schurz", { form = "w", g = V(0.46, 0.5, 0.2), cf = CF(0, -0.82, -0.38) * W(0, 0, PI) })
	w.setze("Tornister", { g = V(0.9, 0.9, 0.22), cf = CF(0, 0.44, 0.62), farbe = fell, mat = w.stoff })
	-- Streifen: Keile, die von außen zur Mitte spitz zulaufen (Grundteile, kosten nichts)
	local function streif(cf: CFrame, lang: number): Werk.Setze return { form = "w", g = V(0.06, 0.17, lang), cf = cf, farbe = NACHT, mat = M.SmoothPlastic } end
	local nr = 0
	w.setze("Rippe", function(s)
		nr += 1
		return streif(CF(0.58 * s, 0.76 - 0.36 * ((nr - 1) % 2), 0) * W(0.24, 0, 0), 1.0)
	end)
	w.setze("Ader", function(s) return streif(CF(0.3 * s, 0.84, 0.73) * W(0, PI / 2 * s, 0) * W(-0.3, 0, 0), 0.6) end)
	w.setze("Auspuff", function(s) return streif(CF(0.3 * s, 0.48, 0.73) * W(0, PI / 2 * s, 0) * W(-0.3, 0, 0), 0.6) end)
	w.setze("Duese", function(s) return streif(CF(0.3 * s, 0.12, 0.73) * W(0, PI / 2 * s, 0) * W(-0.3, 0, 0), 0.56) end)
	for _, n in { "Bauch", "Kragen", "PanzerL", "PanzerR", "BrustL", "BrustR", "SchenkelL", "SchenkelR", "SchieneL", "SchieneR", "ArmschieneL", "ArmschieneR", "Schurz" } do w.setze(n, { farbe = FELL }) end
	w.setze("Stiefelkappe", { farbe = NACHT })
	-- Quastenschwanz schlägt zur Seite
	local glieder: { Fo.Glied } = { { form = "q", g = V(0.15, 0.7, 0.15), farbe = fell }, { form = "q", g = V(0.15, 0.6, 0.15), farbe = NACHT }, { form = "w", g = V(0.26, 0.72, 0.34), farbe = NACHT } }
	if w.stufe < 2 then table.remove(glieder, 2) end
	schwanz(w, CF(0, -0.5, 0.46) * W(-0.95, 0, 0), glieder, -0.24, 0.2, 2.6)
	if w.stufe < 2 then return end
	w.paar(function(s, q)
		w.n("arm" .. q, "w", V(0.95, 0.44, 0.13), CF(0.98 * s, 0.88, 0) * W(0, 0, -0.5 * s) * W(0, PI / 2 * s, 0) * CF(0, 0, 0.12), NACHT)
		w.n("schenkel" .. q, "q", V(0.54, 0.13, 0.7), CF(0.4 * s, -1.0, -0.04) * W(0, 0, 0.24 * s), NACHT)
		w.n("kopf", "q", V(0.04, 0.44, 0.12), CF(0.25 * s, 1.24, -0.72 + vor) * W(0.3, 0, 0), NACHT)
	end)
	if w.stufe < 3 then return end
	w.paar(function(s, q)
		for i = 0, 1 do w.n("schiene" .. q, "q", V(0.33 - 0.02 * i, 0.09, 0.42), CF(0.37 * s, -1.54 - 0.22 * i, -0.06) * W(0, 0, -0.2 * s), NACHT) end
		w.n("hand" .. q, "q", V(0.43, 0.43, 0.1), Fo.unterarm(s, 0.3) * CF(0, 0.04, 0), NACHT)
		w.n("kopf", "q", V(0.1, 0.07, 0.05), CF(0.14 * s, 1.08, -1.46 + vor) * W(0, 0, 0.5 * s), NACHT) -- Nüstern
		w.n("brust", "w", V(0.06, 0.16, 0.5), CF(0.34 * s, 0.86, -0.66) * W(0, PI / 2 * s, 0) * W(0.4, PI, 0), NACHT)
	end)
end
BAU["Wassermelone"] = function(w: Bauer)
	local TIEF, FLEISCH, RAND, KERN, STIEL = C(18, 78, 36), w.frei(C(244, 70, 84), 0.12), C(224, 246, 196), C(34, 24, 28), C(120, 150, 60)
	w.weg({ "Stirn", "Wange", "Ohr", "Schulterlicht", "Rueckenlicht", "Auspuffglut", "Duesenglut", "Tornisterdeckel", "Schnalle", "Kolben", "Beinlicht", "Finger", "BrustL", "BrustR" })
	-- Kopf: eine Würfelmelone, wie sie in der Kiste gewachsen ist: gebrochene Kanten, gezackte Streifen, eckiger Stiel
	kopf(w, "q", V(1.24, 0.98, 1.0), w.ton(0.06), true)
	if not w.hut then w.setze("Helmkamm", { form = "q", g = V(1.04, 1.2, 0.98), cf = CF(0, 1.4, 0.03), ton = 0 }) end
	Fo.visier(w, "q", V(1.0, 0.38, 0.22), CF(0, 1.42, -0.46))
	Fo.augen(w, "q", V(0.26, 0.24, 0.1), 0.25, 1.42, -0.58, 0.2)
	w.setze("Kinn", { form = "w", g = V(0.7, 0.2, 0.3), cf = CF(0, 1.02, -0.44) * W(0, 0, PI), farbe = TIEF })
	-- Eine halbe Melonenscheibe aus einzelnen Spalten auf dem Rücken: Schnittkante oben, Schale unten, leicht schief. Die Spalten wippen
	local spalten: { { any } } = {}
	local n = if w.stufe >= 2 then 5 else 3
	local winkel = 3.1 / n
	for i = 1, n do
		local teile = Fo.spalte(w, "brust", 2 * 1.64 * math.tan(winkel / 2), 1.64, 0.28 + 0.02 * (i % 2), FLEISCH, M.SmoothPlastic)
		table.insert(teile, { w.zn("brust", "q", V(2 * 1.94 * math.tan(winkel / 2), 0.24, 0.38 + 0.03 * (i % 2)), w.ton(-0.1), w.stoff), CF(0, 1.84, 0) })
		if w.stufe >= 2 then table.insert(teile, { w.zn("brust", "q", V(2 * 1.72 * math.tan(winkel / 2), 0.12, 0.31 + 0.02 * (i % 2)), RAND), CF(0, 1.68, 0) }) end
		if w.stufe >= 3 and i > 1 and i < n then table.insert(teile, { w.zn("brust", "q", V(0.12, 0.12, 0.36), KERN), CF(0, 1.2, 0) * W(0, 0, PI / 4) }) end
		table.insert(spalten, { teile, CF(0, if w.hut then 1.32 else 1.62, 0.82) * W(0, 0, PI + 0.16 + ((n + 1) / 2 - i) * winkel), i })
	end
	w.immer(function(t, v)
		for _, e in spalten do
			local lage = (e[2] :: CFrame) * W(sin(t * 2 + (e[3] :: number) * 0.9) * 0.04 + min(0.22, v * 0.012), 0, 0)
			for _, x in e[1] :: { any } do w.stell(x[1], lage * x[2]) end
		end
	end)
	-- Leib: Schalenplatten mit dunklen Streifen, vorn ein sechseckiges Stück herausgeschnitten
	Fo.kantig(w, { rumpf = V(1.44, 1.3, 1.12), huefte = V(1.06, 0.46, 0.76), schenkel = V(0.58, 0.68, 0.64), schiene = V(0.48, 0.62, 0.46), fuss = V(0.62, 0.36, 0.9), arm = V(0.5, 0.46, 0.62), faust = 0.48, gelenk = TIEF, mat = M.SmoothPlastic })
	w.setze("Lampenring", { form = "q", g = V(0.2, 1.16, 0.67), cf = CF(0, 0.44, -0.6) * Fo.VORN, farbe = RAND, mat = M.SmoothPlastic })
	w.setze("Brustplatte", { form = "q", g = V(0.2, 0.96, 0.555), cf = CF(0, 0.44, -0.63) * Fo.VORN, farbe = FLEISCH, mat = M.SmoothPlastic })
	w.setze("Brustlicht", { form = "q", g = V(0.2, 0.32, 0.32), cf = CF(0, 0.44, -0.67) * Fo.VORN * W(PI / 4, 0, 0) })
	w.setze("Schurz", { form = "w", g = V(0.5, 0.46, 0.22), cf = CF(0, -0.82, -0.42) * W(0, 0, PI), ton = -0.1 })
	w.setze("Tornister", { g = V(1.0, 0.9, 0.2), cf = CF(0, 0.44, 0.6), farbe = TIEF, mat = M.SmoothPlastic })
	local nr = 0
	w.setze("Rippe", function(s) -- Streifen an den Flanken: Keile, abwechselnd von oben und von unten
		nr += 1
		local ab = (nr - 1) % 2
		return { form = "w", g = V(0.05, 0.22, 1.1), cf = CF(0.725 * s, 0.42, -0.26 + 0.5 * ab) * W(PI / 2 + PI * ab, 0, 0), farbe = TIEF, mat = M.SmoothPlastic }
	end)
	w.setze("Ader", function(s) return { form = "w", g = V(0.2, 0.05, 0.94), cf = CF(0.5 * s, 1.09, 0.02), farbe = TIEF, mat = M.SmoothPlastic } end)
	w.weg({ "Auspuff", "Duese" })
	w.paar(function(s, q)
		w.setze("Panzer" .. q, { form = "q", g = V(0.42, 0.24, 1.04), cf = CF(1.1 * s, 0.78, 0) * W(0, 0, -0.2 * s), ton = -0.1 })
	end)
	if not w.hut then Fo.rohr(w, "kopf", V(0, 1.98, 0), V(0.05, 2.32, 0.02), 0.16, STIEL, M.SmoothPlastic) end
	if w.stufe < 2 then return end
	for i = 1, 2 do -- das Sechseck wird voll
		w.n("brust", "q", V(0.2 + 0.006 * i, 1.16, 0.67), CF(0, 0.44, -0.6) * Fo.VORN * W(i * PI / 3, 0, 0), RAND)
		if w.stufe >= 3 then w.n("brust", "q", V(0.2 + 0.006 * i, 0.96, 0.555), CF(0, 0.44, -0.63) * Fo.VORN * W(i * PI / 3, 0, 0), FLEISCH) end
	end
	if w.stufe < 3 then return end
	-- Auf jeder Schulter steckt ein Stück mit der Spitze nach oben
	w.paar(function(s, q)
		Fo.zacke(w, "arm" .. q, CF(1.12 * s, 0.88, 0) * W(0, 0, -0.2 * s) * W(0, PI / 2, 0), 0.94, if w.hut then 0.42 else 0.7, 0.3, FLEISCH, M.SmoothPlastic)
		w.n("arm" .. q, "q", V(0.36, 0.08, 0.98), CF(1.115 * s, 0.92, 0) * W(0, 0, -0.2 * s), RAND)
		w.n("schenkel" .. q, "w", V(0.1, 0.05, 0.6), CF(0.4 * s, -1.02, -0.45) * W(PI / 2 + 0.1, 0, 0), TIEF)
		w.n("schiene" .. q, "w", V(0.05, 0.16, 0.56), CF(0.565 * s, -1.68, 0) * W(PI / 2, 0, 0), TIEF)
		if not w.hut then for i = 0, 1 do w.n("kopf", "w", V(0.05, 0.22, 0.9), CF(0.625 * s, 1.4, -0.12 + 0.36 * i) * W(PI / 2 + PI * i, 0, 0), TIEF) end end
	end)
	for _, a in { 1.0, 3.1, 5.2 } do w.n("brust", "q", V(0.08, 0.16, 0.06), CF(0, 0.44, -0.74) * W(0, 0, a) * CF(0, 0.34, 0), KERN) end
	if not w.hut then Fo.rohr(w, "kopf", V(0.04, 2.28, 0.02), V(-0.2, 2.44, -0.06), 0.13, STIEL, M.SmoothPlastic) end
	local kern = w.zn("brust", "q", V(0.12, 0.2, 0.08), KERN) -- ab und zu springt ein Kern heraus
	w.immer(function(t)
		local k = min(1, t % 4 / 0.9)
		w.stell(kern, CF(0.26 + k * 0.7, 0.62 + k * 1.5 - k * k * 2.2, -0.76 - k * 0.5) * W(k * 9, 0, 0.5))
		if kern then kern.teil.Transparency = if k >= 1 then 1 else 0 end
	end)
end
BAU["Wolken"] = function(w: Bauer)
	local WATTE, SCHATTEN, SONNE, HOF = w.frei(C(250, 252, 255), 0.34), w.frei(C(206, 226, 248), 0.12), C(255, 214, 74), C(255, 238, 160)
	w.weg(KOPFTEILE)
	w.weg(MECHANIK)
	w.weg(RUECKEN)
	w.weg(TAILLE)
	w.weg(BEINTECHNIK)
	w.weg({ "BrustL", "BrustR", "Finger", "Sohle" })
	-- Ein Ballen schwebt um seine Lage
	local ballen: { { any } } = {}
	local function wolke(glied: string, g: Vector3, ort: Vector3, dreh: number, farbe: Color3)
		table.insert(ballen, { w.zn(glied, "o", g, farbe), CF(ort) * W(0, dreh, 0), #ballen * 1.7 })
	end
	w.immer(function(t) for _, e in ballen do w.stell(e[1], (e[2] :: CFrame) + V(sin(t * 0.9 + e[3]) * 0.03, sin(t * 1.3 + e[3]) * 0.05, 0)) end end)
	-- Kopf: Himmelskugel unter einem Wolkenschopf
	kopf(w, "e", V(1.3, 1.26, 1.26), w.ton(0.12))
	Fo.visier(w, "e", V(1.06, 0.54, 0.5), CF(0, 1.4, -0.44))
	Fo.augen(w, "z", V(0.1, 0.32, 0.32), 0.25, 1.41, -0.67)
	if not w.hut then
		wolke("kopf", V(1.7, 0.86, 1.36), V(0.04, 1.96, 0.08), 0.2, WATTE)
	end
	-- Eine Wolkenbank trägt ihn, die Beine stecken bis zu den Knien darin
	wolke("huefte", V(1.7, 0.92, 1.3), V(-0.62, -1.74, 0.1), 0.3, WATTE)
	wolke("huefte", V(1.7, 0.86, 1.3), V(0.64, -1.8, 0.14), -0.4, SCHATTEN)
	wolke("huefte", V(1.5, 0.76, 1.0), V(0.06, -1.94, -0.52), 0.1, WATTE)
	-- Kragen und Schulterballen
	w.setze("Kragen", { form = "e", g = V(1.56, 0.62, 1.44), cf = CF(0, 0.92, 0.02), farbe = WATTE })
	w.paar(function(s, q)
		w.setze("Panzer" .. q, { form = "o", g = V(1.24, 0.94, 1.2), cf = CF(1.16 * s, 0.84, 0) * W(0, 0.5 * s, 0), farbe = WATTE })
		w.setze("Faust" .. q, { form = "e", g = V(0.56, 0.5, 0.56), farbe = WATTE, mat = M.SmoothPlastic })
		w.setze("Stiefel" .. q, { form = "e", g = V(0.66, 0.48, 1.0), farbe = WATTE, mat = M.SmoothPlastic })
	end)
	-- Rücken: Die Sonne geht hinter ihm auf und unter
	local sonne = w.zn("brust", "z", V(0.2, 1.4, 1.4), SONNE, M.Neon)
	local hof = w.zn("brust", "z", V(0.08, 1.74, 1.74), HOF, M.SmoothPlastic, 0.35)
	w.immer(function(t)
		local lage = CF(0.72, 1.5 + sin(t * 0.5) * 0.3, 0.92) * Fo.VORN
		w.stell(sonne, lage)
		w.stell(hof, lage)
	end)
	-- Rumpf: Himmel, der nach unten heller wird
	w.setze("Bauch", { form = "e", g = V(1.52, 1.46, 1.3), ton = 0 })
	statt(w, "Schurz", "huefte", "e", V(1.2, 0.84, 1.1), CF(0, -0.62, 0), w.ton(0.3))
	arme(w, WATTE)
	gelenke(w, w.ton(0.3))
	w.setze("Lampenring", { cf = CF(0, 0.42, -0.68) * Fo.VORN, farbe = WATTE, mat = M.SmoothPlastic })
	w.setze("Brustlicht", { cf = CF(0, 0.42, -0.73) * Fo.VORN })
	Fo.stulpe(w, "e", V(0.5, 0.5, 0.62), 0.42, 0.3)
	Fo.beine(w, { form = "e", g = V(0.58, 0.76, 0.58), z = 0.1, ton = 0.4 }, { form = "e", g = V(0.52, 0.72, 0.52), z = 0.1, ton = 0.55 }, { form = "e", g = V(0.62, 0.4, 0.56), ton = 0.55 })
	w.teilchen("quadrat", EIS, nil, 4, { fall = true })
	if w.stufe < 2 then return end
	if not w.hut then
		wolke("kopf", V(0.86, 0.66, 0.8), V(-0.52, 1.78, 0.06), 1.1, SCHATTEN)
		wolke("kopf", V(0.94, 0.7, 0.86), V(0.36, 2.32, 0.14), 0.7, WATTE)
	end
	wolke("brust", V(1.7, 0.96, 0.8), V(0.4, 0.86, 1.14), 0.1, WATTE) -- davor ein Wolkenzug auf dem Rücken
	wolke("brust", V(1.4, 0.8, 0.8), V(-0.4, 0.44, 0.86), -0.2, SCHATTEN)
	wolke("huefte", V(1.3, 0.7, 1.0), V(0.1, -1.62, 0.76), 0.2, WATTE)
	w.paar(function(s, q) wolke("arm" .. q, V(0.72, 0.56, 0.72), V(1.42 * s, 0.5, 0.2), 0.4 * s, SCHATTEN) end)
	w.paar(function(s, q)
		wolke("arm" .. q, V(0.66, 0.5, 0.66), V(1.1 * s, if w.hut then 1.12 else 1.24, -0.16), 0.9 * s, WATTE)
		wolke("huefte", V(0.62, 0.42, 0.6), V(1.24 * s, -1.46, -0.26), 0.3 * s, WATTE)
	end)
	if w.stufe < 3 then return end
	w.paar(function(s, q)
		wolke("hand" .. q, V(0.6, 0.44, 0.6), V(1.1 * s, 0.02, -0.02), 0.6 * s, WATTE) -- Ärmelsaum
	end)
	wolke("brust", V(0.8, 0.42, 0.36), V(0.4, 0.04, -0.56), 0.4, WATTE) -- Wölkchen auf dem Bauch
	wolke("brust", V(0.62, 0.36, 0.3), V(-0.44, 0.24, -0.56), -0.5, SCHATTEN)
	-- Regenschnüre unter der Bank
	local regen: { any } = {}
	for i = 1, 6 do table.insert(regen, w.zn("huefte", "e", V(0.07, 0.24, 0.07), w.frei(C(120, 200, 255), 0.5), M.SmoothPlastic)) end
	w.immer(function(t)
		for i, z in regen do
			local k = (t * 1.1 + i * 0.39) % 1
			w.stell(z, CF(-1.0 + i * 0.29, -1.96 - k * 0.32, if i % 2 == 0 then -0.62 else 0.5))
		end
	end)
end
BAU["Regenbogen"] = function(w: Bauer)
	local WATTE = w.frei(C(250, 250, 255), 0.36)
	-- Farbe k (0 bis 1) der Reihe von Rot bis Violett; im Team Stufen der Teamfarbe
	local function reihe(k: number): Color3 return if w.team then w.ton(-0.5 + k * 0.95) else Color3.fromHSV(k * 0.78, 0.72, 1) end
	w.weg(KOPFTEILE)
	w.weg(MECHANIK)
	w.weg(RUECKEN)
	w.weg({ "Finger", "Schnalle", "Beinlicht", "BrustL", "BrustR" })
	-- Der Bogen: halbe Ringe von Schulter zu Schulter, hoch über dem Kopf; die Farben wandern langsam hindurch
	local baender, stuecke, breit = 2, 4, 0.36
	if w.stufe == 2 then baender, stuecke, breit = 3, 6, 0.26 elseif w.stufe >= 3 then baender, stuecke, breit = 5, 6, 0.165 end
	local hinten = if w.hut then 1.3 else 0.8 -- mit Hut steht der Bogen weiter hinten: Platz für breite Krempen
	local bogen: { { any } } = {}
	for b = 1, baender do
		for i = 1, stuecke do
			local a = (i - 0.5) / stuecke * PI - PI / 2
			local r = 1.92 - (b - 0.5) * breit
			local k = (b - 1) / max(1, baender - 1)
			local t = w.n("brust", "q", V(2 * (r + breit / 2) * math.tan(PI / stuecke / 2) + 0.01, breit, 0.24 + 0.02 * (b % 2) + 0.012 * (i % 2)), CF(0, 0.62, hinten) * W(0, 0, -a) * CF(0, r, 0), reihe(k), if w.team then M.SmoothPlastic else M.Neon)
			if t then table.insert(bogen, { t, k, i }) end
		end
	end
	w.immer(function(t)
		for _, e in bogen do
			local glanz = max(0, 1 - abs((t * 2.2) % 11 - (e[3] :: number)) / 1.5)
			e[1].Color = reihe(math.clamp((e[2] :: number) + sin(t * 0.7 - (e[3] :: number) * 0.8) * 0.09, 0, 1)):Lerp(WEISS, glanz * 0.35)
		end
	end)
	-- Wolken als Bogenfüße und Schultern
	w.paar(function(s, q)
		w.n("brust", "o", V(1.2, 0.8, if w.hut then 1.5 else 1.1), CF(1.44 * s, 0.56, if w.hut then 0.86 else 0.68) * W(0, 0.3 * s, 0), WATTE)
		w.setze("Panzer" .. q, { form = "o", g = V(0.94, 0.74, 1.0), cf = CF(1.08 * s, 0.82, 0) * W(0, 0.4 * s, 0), farbe = WATTE })
		w.setze("Faust" .. q, { form = "e", g = V(0.48, 0.46, 0.5) })
	end)
	-- Kopf: glatter heller Helm mit umlaufendem Farbband
	kopf(w, "e", V(1.32, 1.28, 1.3), w.frei(C(248, 248, 255), 0.3), true)
	if not w.hut then w.setze("Helmkamm", { form = "z", g = V(0.16, 1.3, 1.3), cf = CF(0, 1.68, 0) * W(0.14, 0, 0) * Fo.STEHT, ton = 0 }) end
	Fo.visier(w, "e", V(1.12, 0.52, 0.5), CF(0, 1.4, -0.46))
	Fo.augen(w, "z", V(0.1, 0.32, 0.32), 0.25, 1.41, -0.69)
	-- Rumpf hell, Farbbänder laufen schräg darüber
	local BM, BG = V(0, 0.42, 0), V(1.5, 1.5, 1.5)
	w.setze("Bauch", { form = "e", g = BG, farbe = C(244, 244, 252) })
	w.setze("Kragen", { ton = 0 })
	w.paar(function(s, q)

		w.setze("Stiefel" .. q, { form = "e", g = V(0.6, 0.44, 1.02) })
	end)
	w.setze("Lampenring", { cf = CF(0, 0.42, -0.78) * Fo.VORN, farbe = WATTE, mat = M.SmoothPlastic })
	w.setze("Brustlicht", { cf = CF(0, 0.42, -0.83) * Fo.VORN })
	arme(w, WATTE)
	gelenke(w, C(226, 226, 238))
	Fo.stulpe(w, "z", V(0.44, 0.48, 0.48), 0.42)
	Fo.beine(w, { form = "e", g = V(0.54, 0.7, 0.54), z = 0.1 }, { form = "z", g = V(0.66, 0.46, 0.46), z = 0.1, dreh = Fo.STEHT }, { form = "e", g = V(0.58, 0.38, 0.5) })
	-- Lack von oben nach unten durch die Farben
	if not w.team then
		local lack = {}
		for _, p in w.lack do table.insert(lack, { p, ({ Helmkamm = 0.0, Kragen = 0.1, BrustL = 0.2, BrustR = 0.2, ArmschieneL = 0.35, ArmschieneR = 0.35, Schurz = 0.45, SchenkelL = 0.55, SchenkelR = 0.55, SchieneL = 0.72, SchieneR = 0.72, Stiefelkappe = 0.95 } :: any)[p.Name] }) end
		w.immer(function(t) for _, e in lack do if e[2] then e[1].Color = Color3.fromHSV((e[2] * 0.78 + t * 0.05) % 1, 0.5, 1) end end end)
	end
	w.teilchen("funke", WEISS, nil, 5)
	w.schweif(C(255, 90, 90), C(90, 140, 255))
	if w.stufe < 2 then return end
	-- Hinten flattert ein buntes Band
	local band: { Fo.Glied } = {}
	for i = 1, 3 do table.insert(band, { form = "q", g = V(0.62 - i * 0.05, 0.6, 0.05), farbe = reihe((i - 1) * 0.42), mat = M.Leather }) end
	Fo.kette(w, "brust", CF(0, 0.52, 0.72) * W(-0.25, 0, 0), band, { schwung = 0.16, seit = 0.05, wind = 0.035, tempo = 2.6 })
	if w.stufe < 3 then return end
	for i = 0, 2 do reif(w, "brust", BM, BG, 0.3 - 0.3 * i, 0.15, reihe(0.05 + i * 0.4), W(0, 0, -0.55), 0.05) end -- Schärpe
	w.paar(function(s, q)
		for i = 0, 1 do w.n("schiene" .. q, "z", V(0.12, 0.5, 0.5), CF(0.37 * s, -1.48 - 0.26 * i, 0) * Fo.STEHT, reihe(0.18 + i * 0.4)) end
	end)
end
BAU["Zuckerwatte"] = function(w: Bauer)
	local ROSA, BLAUWEISS, PAPIER, STREIF, STAB = w.frei(C(255, 158, 208), 0.1), w.frei(C(164, 214, 255), 0.35), C(255, 250, 244), w.frei(C(240, 92, 150), -0.3), C(214, 176, 122)
	w.weg(KOPFTEILE)
	w.weg(MECHANIK)
	w.weg(RUECKEN)
	w.weg(TAILLE)
	w.weg(BEINTECHNIK)
	w.weg({ "BrustL", "BrustR", "Finger", "Kragen", "PanzerL", "PanzerR" })
	-- Kopf: bis zu den Augen in Watte, darüber ein schiefer, gezwirbelter Turm, der sich träge dreht
	kopf(w, "e", V(1.42, 1.16, 1.36), ROSA)
	Fo.visier(w, "e", V(1.08, 0.5, 0.5), CF(0, 1.3, -0.48))
	Fo.augen(w, "z", V(0.1, 0.31, 0.31), 0.25, 1.3, -0.71)
	local turm: { { any } } = {}
	local function lage(breit: number, hoch: number, x: number, y: number, z: number, farbe: Color3, schief: number)
		table.insert(turm, { w.zn(if w.hut then "brust" else "kopf", "e", V(breit, hoch, breit * 0.94), farbe), CF(x, y, z), W(0, 0, schief), schief * 0.22 })
	end
	if not w.hut then
		lage(1.9, 0.72, 0, 1.76, 0.1, ROSA, 0.16)
		lage(1.6, 0.68, 0.05, 2.1, 0.14, BLAUWEISS, -0.2)
		lage(1.24, 0.62, 0.02, 2.42, 0.2, ROSA, 0.24)
		lage(0.86, 0.54, 0.1, 2.68, 0.26, BLAUWEISS, -0.28)
		if w.stufe >= 2 then lage(0.48, 0.42, 0.2, 2.9, 0.3, ROSA, -0.5) end
	else -- unter einem Hut liegt die Watte als dicker Kragen auf den Schultern
		lage(1.44, 0.5, 0, 0.98, 0.08, ROSA, 0.12)
		lage(1.72, 0.48, 0, 0.78, 0.14, BLAUWEISS, -0.14)
	end
	w.immer(function(t)
		for i, e in turm do
			w.stell(e[1], (e[2] :: CFrame) * W(0, t * 0.7 + i * 0.5, 0) * CF(e[4] :: number, 0, 0) * (e[3] :: CFrame))
		end
	end)
	-- Rumpf: schmal und hell, am Rücken das Holzstäbchen mit Papiermanschette
	local BM, BG = V(0, 0.42, 0), V(1.16, 1.36, 1.02)
	w.setze("Bauch", { form = "e", g = BG, ton = 0 })
	statt(w, "Schurz", "huefte", "e", V(0.98, 0.8, 0.86), CF(0, -0.52, 0), w.lackfarbe)
	arme(w, w.ton(-0.08))
	w.setze("Lampenring", { cf = CF(0, 0.36, -0.54) * Fo.VORN, farbe = STREIF, mat = M.SmoothPlastic })
	w.setze("Brustlicht", { cf = CF(0, 0.36, -0.59) * Fo.VORN })
	faerben(w, { "Oberarm", "Kugelgelenk", "Ellbogen", "Hals", "OberschenkelL", "OberschenkelR", "Becken" }, w.ton(-0.08))
	w.setze("Kugelgelenk", function(s) return { form = "e", g = V(0.86, 0.46, 0.46), cf = CF(0.72 * s, 0.6, 0) } end)
	Fo.rohr(w, "brust", V(0, -1.3, 0.58), V(0, 1.24, 0.56), 0.2, STAB, M.Wood)
	Fo.stulpe(w, "e", V(0.44, 0.44, 0.6), 0.42)
	-- Beine: zwei gestreifte Papiertüten, Spitze unten
	w.paar(function(s, q)
		w.setze("Schiene" .. q, { form = "c", g = V(0.7, 0.9, 0.7), cf = CF(0.4 * s, -1.76, 0) * W(PI, 0, 0), farbe = PAPIER })
		w.setze("Schenkel" .. q, { form = "e", g = V(0.58, 0.8, 0.58), cf = CF(0.4 * s, -1.04, 0), farbe = ROSA })
		w.setze("Stiefel" .. q, { form = "e", g = V(0.52, 0.38, 0.9), farbe = STREIF, mat = M.SmoothPlastic })
		w.setze("Faust" .. q, { form = "e", g = V(0.5, 0.46, 0.5), farbe = ROSA, mat = M.SmoothPlastic })
	end)
	w.setze("Knieplatte", { form = "e", g = V(0.68, 0.56, 0.68), farbe = ROSA, mat = M.SmoothPlastic }) -- Watte quillt aus der Tüte: Beim Laufen klafft am Knie nichts auf
	w.setze("Stiefelkappe", { form = "e", g = V(0.46, 0.32, 0.42) })
	w.teilchen("funke", C(255, 190, 235), C(180, 220, 255), 6)
	if w.stufe < 2 then return end
	w.paar(function(s, q)
		for i = 0, 1 do
			local d = 0.7 * (0.8 - 0.3 * i) + 0.05
			w.n("schiene" .. q, "z", V(0.1, d, d), CF(0.4 * s, -1.76 + 0.9 * (0.3 - 0.3 * i), 0) * W(0, 0, 0.16 * s) * Fo.STEHT, STREIF)
		end
		-- dünne Fäden statt Schulterplatten
		for i = 0, 1 do wippe(w, "arm" .. q, "e", V(0.86, 0.09, 0.09), CF(0.8 * s, 0.76 - 0.12 * i, -0.1 + 0.24 * i) * W(0, 0.4 * i * s, (-0.2 - 0.3 * i) * s), CF(0.4 * s, 0, 0), if i == 0 then ROSA else BLAUWEISS, nil, 0.16, 2.2) end
	end)
	w.n("brust", "c", V(0.62, 0.56, 0.5), CF(0, 0.92, 0.56) * W(PI, 0, 0), PAPIER) -- Papiermanschette am Stäbchen
	if w.stufe < 3 then return end
	-- Kringelbänder um den Rumpf
	for i = 0, 2 do reif(w, "brust", BM, V(BG.X, BG.Y, BG.X), 0.44 - 0.46 * i, 0.08, if i == 1 then BLAUWEISS else ROSA, W(0.1, 0, if i % 2 == 0 then 0.2 else -0.2), -0.02) end
	w.n("brust", "z", V(0.08, 0.36, 0.36), CF(0, -0.6, 0.575) * Fo.STEHT, STREIF)
	w.n("brust", "z", V(0.08, 0.3, 0.3), CF(0, -0.8, 0.577) * Fo.STEHT, STREIF)
end
BAU["Kaktus"] = function(w: Bauer)
	local TON, TONHELL, ERDE, STACHEL = w.frei(C(188, 98, 58), -0.4), w.frei(C(214, 124, 78), -0.2), C(74, 48, 34), C(250, 244, 206)
	w.weg(KOPFTEILE)
	w.weg(TECHNIK)
	w.weg(TAILLE)
	w.weg(BEINTECHNIK)
	w.weg({ "BrustL", "BrustR", "Finger", "PanzerL", "PanzerR", "Schurz" })
	arme(w, w.ton(0.04))
	-- Säule: Kopf und Rumpf gehen ohne Hals ineinander über, Längsrippen laufen darüber
	local KM, KG = V(0, 1.38, 0), V(1.36, 1.56, 1.36)
	kopf(w, "e", KG, w.ton(0.1))
	Fo.visier(w, "e", V(1.08, 0.56, 0.5), CF(0, 1.42, -0.46))
	Fo.augen(w, "z", V(0.1, 0.32, 0.32), 0.25, 1.43, -0.69)
	local RM, RG = V(0, 0.32, 0), V(1.5, 1.9, 1.5)
	w.setze("Bauch", { form = "e", g = V(1.4, 1.8, 1.4), ton = 0.04 })
	w.setze("Kragen", { form = "z", g = V(1.3, 1.36, 1.36), cf = CF(0, 0.42, 0) * Fo.STEHT, ton = 0.04 })
	w.setze("Lampenring", { cf = CF(0, 0.46, -0.74) * Fo.VORN, farbe = TON, mat = M.SmoothPlastic })
	w.setze("Brustlicht", { cf = CF(0, 0.46, -0.79) * Fo.VORN })
	-- Topf: breiter Rand, darunter der Kübel, oben Erde
	w.n("huefte", "z", V(0.3, 2.24, 2.24), CF(0, -0.6, 0) * Fo.STEHT, TONHELL)
	w.n("huefte", "z", V(0.44, 1.78, 1.78), CF(0, -0.92, 0) * Fo.STEHT, TON) -- kurz: Beim Laufen und Hocken bleiben Knie und Schuhe draußen
	-- Zwei Arme wachsen zur Seite und knicken nach oben, einer höher als der andere
	w.paar(function(s)
		local y, hoch = if s < 0 then 0.94 else 0.72, if s < 0 then 1.0 else 0.74
		w.l("brust", "z", V(1.0, 0.46, 0.46), CF(1.16 * s, y, 0.12), 0.04)
		w.l("brust", "z", V(hoch, 0.48, 0.48), CF(1.66 * s, y + hoch / 2, 0.12) * Fo.STEHT, 0.04)
		w.l("brust", "k", V(0.48, 0.48, 0.48), CF(1.66 * s, y, 0.12), 0.04)
		w.l("brust", "k", V(0.48, 0.48, 0.48), CF(1.66 * s, y + hoch, 0.12), 0.18)
	end)
	-- Arme und Beine: Tonscherben
	faerben(w, { "Kugelgelenk", "Oberarm", "Ellbogen", "OberschenkelL", "OberschenkelR" }, w.ton(-0.15))
	Fo.stulpe(w, "z", V(0.44, 0.48, 0.48), 0.42, 0)
	Fo.beine(w, { form = "z", g = V(0.6, 0.46, 0.46), z = 0.1, dreh = Fo.STEHT }, { form = "z", g = V(0.44, 0.52, 0.52), z = 0.1, y = 0.04, dreh = Fo.STEHT }, { form = "e", g = V(0.52, 0.34, 0.46) })
	w.paar(function(_, q)
		w.setze("Stiefel" .. q, { form = "q", g = V(0.64, 0.36, 1.0), farbe = TON, mat = M.SmoothPlastic })
		w.setze("Faust" .. q, { form = "e", g = V(0.48, 0.46, 0.5), farbe = w.ton(0.04), mat = M.SmoothPlastic })
	end)
	klein(w, "q", V(0.05, 0.05, 0.3), {
		function(s) return CF(1.94 * s, if s < 0 then 1.66 else 1.3, 0.12) * W(0.2, -PI / 2 * s, 0) end,
		function(s) return CF(1.66 * s, if s < 0 then 1.36 else 1.02, -0.16) * W(0.2, 0, 0) end,
		function(s) return CF(1.2 * s, if s < 0 then 0.98 else 0.76, -0.14) * W(-0.2, 0, 0) end,
	}, function() return STACHEL end)
	if w.stufe < 2 then return end
	w.n("huefte", "z", V(0.06, 2.0, 2.0), CF(0, -0.44, 0) * Fo.STEHT, ERDE)
	for i = 1, 3 do w.l("brust", "q", V(0.16, 1.26, 1.5), CF(0, 0.42, 0) * W(0, i * PI / 3 + PI / 6, 0), 0.16) end
	-- Stachelbündel
	local function stachel(glied: string, cf: CFrame) w.n(glied, "q", V(0.05, 0.05, 0.34), cf * CF(0, 0, -0.08), STACHEL) end
	for i, a in { -0.52, 0.52 } do
		stachel("brust", CF(0, 0.8 - 0.1 * i, 0) * W(0, -a, 0) * CF(0, 0, -0.76) * W(0.3, 0, 0))
		stachel("brust", CF(0, 0.02 + 0.1 * i, 0) * W(0, -a, 0) * CF(0, 0, -0.76) * W(-0.2, 0, 0))
		if w.stufe >= 3 then stachel("brust", CF(0, 0.7, 0) * W(0, PI - a, 0) * CF(0, 0, -0.76) * W(0.3, 0, 0)) end
	end
	-- Blüte seitlich auf dem Kopf (mit Hut an der Brust): öffnet und schließt sich
	local glied = if w.hut then "brust" else "kopf"
	local ort = if w.hut then aufEi(RM, RG, 0.75, 0.62) else aufEi(KM, KG, 0.9, 0.8)
	local BLUETE = C(255, 116, 190)
	local blaetter: { any } = {}
	for _ = 1, 5 do table.insert(blaetter, w.zn(glied, "e", V(0.3, 0.44, 0.09), BLUETE)) end
	w.immer(function(t)
		local auf = 0.55 + sin(t * 1.1) * 0.45
		for i, z in blaetter do w.stell(z, ort * W(0, 0, i * 2 * PI / #blaetter) * W(-0.2 - auf * 1.1, 0, 0) * CF(0, 0, -0.2) * W(PI / 2, 0, 0)) end
	end)
	w.n(glied, "k", V(0.2, 0.2, 0.2), ort * CF(0, 0, -0.03), GELB, M.Neon)
	if w.stufe < 3 then return end
	if not w.hut then laengs(w, "kopf", KM, KG, 2, 0.6, w.ton(0.24)) end
end
BAU["Honigwabe"] = function(w: Bauer)
	local HONIG, WACHS, NACHT, FLUEGEL = C(255, 176, 24), C(255, 220, 112), C(44, 30, 20), C(236, 246, 255)
	local mittel, hoch = w.stufe >= 2, w.stufe >= 3
	w.weg({ "Stirn", "Wange", "Ohr", "Brustplatte", "Ader", "Rippe", "Schulterlicht", "Tornisterdeckel", "Rueckenlicht", "Auspuff", "Auspuffglut", "Duese", "Duesenglut", "Kolben", "Beinlicht", "BrustL", "BrustR", "Finger", "Schurz", "Schnalle" })
	-- Alles an diesem Bienenstock ist sechseckig. prisma = zwei gedrehte Quader, die aus einem Grundteil (tan 30° · breit, hoch, breit) eine sechseckige Säule machen
	local T30 = math.tan(PI / 6)
	local function prisma(glied: string, y: number, breit: number, dicke: number, ton: number)
		for i = 1, 2 do w.l(glied, "q", V(breit * T30, dicke + 0.006 * i, breit), CF(0, y, 0) * W(0, i * PI / 3, 0), ton) end
	end
	-- Kopf: drei Säulen übereinander wie ein gestapelter Korb; das Gesicht schaut aus dem Flugloch
	kopf(w, "q", V(1.36 * T30, 0.84, 1.36), w.ton(0), true)
	Fo.visier(w, "q", V(0.74, 0.44, 0.2), CF(0, 1.4, -0.62))
	Fo.augen(w, "q", V(0.24, 0.32, 0.1), 0.2, 1.41, -0.73, 0.22)
	w.setze("Kinn", { form = "q", g = V(0.8, 0.12, 0.26), cf = CF(0, 1.1, -0.64), farbe = WACHS })
	if not w.hut then
		prisma("kopf", 1.38, 1.36, 0.84, 0)
		w.setze("Helmkamm", { form = "q", g = V(1.06 * T30, 0.32, 1.06), cf = CF(0, 1.94, 0), ton = 0.16 })
		if mittel then prisma("kopf", 1.94, 1.06, 0.32, 0.16) end
		if hoch then
			w.l("kopf", "q", V(0.7 * T30, 0.3, 0.7), CF(0, 2.22, 0), 0)
			prisma("kopf", 2.22, 0.7, 0.3, 0)
		else w.l("kopf", "q", V(0.6, 0.3, 0.6), CF(0, 2.22, 0) * W(0, PI / 4, 0), 0) end
	end
	-- Leib
	Fo.kantig(w, { rumpf = V(1.6 * T30, 1.2, 1.6), huefte = V(0.92, 0.42, 0.66), schenkel = V(0.54, 0.62, 0.56), schiene = V(0.46, 0.6, 0.44), fuss = V(0.6, 0.36, 0.96), arm = V(0.46, 0.44, 0.62), faust = 0.46, gelenk = NACHT, mat = M.SmoothPlastic })
	prisma("brust", 0.42, 1.6, 1.2, 0)
	w.setze("Kragen", { form = "q", g = V(0.2, 0.94, 0.94), cf = CF(0, 1.02, 0) * Fo.STEHT, ton = 0.16 })
	w.setze("Tornister", { form = "q", g = V(0.84, 0.94, 0.12), cf = CF(0, 0.42, 0.8), farbe = NACHT, mat = M.SmoothPlastic })
	w.setze("Lampenring", { form = "q", g = V(0.16, 0.62, 0.62 * T30), cf = CF(0, 0.44, -0.8) * Fo.VORN, farbe = NACHT, mat = M.SmoothPlastic })
	w.setze("Brustlicht", { form = "q", g = V(0.16, 0.36, 0.36), cf = CF(0, 0.44, -0.84) * Fo.VORN * W(PI / 4, 0, 0) })
	w.setze("Stiefelkappe", { farbe = HONIG })
	-- Hinterleib: drei Segmente, nach hinten schmaler, dann der Stachel
	w.n("huefte", "q", V(0.96, 0.8, 0.6), CF(0, -0.7, 0.5) * W(-0.3, 0, 0), HONIG)
	w.n("huefte", "q", V(0.8, 0.66, 0.44), CF(0, -0.88, 0.94) * W(-0.3, 0, 0), NACHT)
	Fo.klinge(w, "huefte", V(0, -0.98, 1.06), V(0, -1.36, 1.86), V(0, 1, 0), 0.5, 0.36, HONIG)
	w.paar(function(s, q)
		w.setze("Panzer" .. q, { form = "q", g = V(0.22, 1.0, 1.0 * T30), cf = CF(1.34 * s, 0.7, 0) * W(0, 0, 0.12 * s), farbe = WACHS })
	end)
	w.setze("Kugelgelenk", function(s) return { form = "q", g = V(0.86, 0.36, 0.36), cf = CF(0.94 * s, 0.68, 0) } end)
	if not mittel then return end
	-- Sechseckige Wabenplatten auf den Schultern, sechseckiger Rand ums Licht
	w.paar(function(s, q)
		for i = 1, 2 do w.n("arm" .. q, "q", V(0.22 + 0.006 * i, 1.0, 1.0 * T30), CF(1.34 * s, 0.7, 0) * W(0, 0, 0.12 * s) * W(i * PI / 3, 0, 0), if w.team then w.ton(0) else WACHS, w.stoff) end
	end)
	for i = 1, 2 do w.n("brust", "q", V(0.16 + 0.006 * i, 0.62, 0.62 * T30), CF(0, 0.44, -0.8) * Fo.VORN * W(i * PI / 3, 0, 0), NACHT) end
	-- spitze Insektenflügel sirren
	local fluegel: { { any } } = {}
	w.paar(function(s)
		for i = 0, if hoch then 1 else 0 do table.insert(fluegel, { w.zn("brust", "w", V(0.04, 0.5 - 0.14 * i, 1.24 - 0.3 * i), FLUEGEL, M.Glass, 0.35), s, i }) end
	end)
	w.immer(function(t)
		for _, e in fluegel do
			local s, i = e[2] :: number, e[3] :: number
			w.stell(e[1], CF(0.2 * s, 0.86 - 0.3 * i, 0.9) * W(0, 0.5 * s + sin(t * 46 + i) * 0.16 * s, (0.42 - 0.62 * i) * s) * CF(0.6 * s, 0, 0) * W(0, -PI / 2 * s, 0))
		end
	end)
	-- Bienen umkreisen den Korb
	for n = 1, if hoch then 2 else 1 do
		local k, st, f = w.zn("brust", "q", V(0.2, 0.2, 0.34), C(255, 204, 40)), w.zn("brust", "q", V(0.22, 0.22, 0.1), NACHT), w.zn("brust", "q", V(0.54, 0.03, 0.18), WEISS, M.Glass, 0.35)
		w.immer(function(t)
			local cf = W(0, t * 1.5 + n * PI, 0) * CF(0, 1.62 + sin(t * 2.3 + n * 2) * 0.24, -1.42) * W(0, PI / 2, sin(t * 5 + n) * 0.3)
			w.stell(k, cf)
			w.stell(st, cf * CF(0, 0, 0.03))
			w.stell(f, cf * CF(0, 0.12, 0) * W(0, 0, sin(t * 50) * 0.5))
		end)
	end
	if not hoch then return end
	-- Rücken: drei offene Zellen, voll Honig
	for _, e in { { 0, 0.68 }, { -0.22, 0.28 }, { 0.22, 0.28 } } do Fo.vieleck(w, "brust", CF(e[1], e[2], 0.84), 3, 0.38, 0.12, HONIG) end
	-- Honig läuft in kantigen Nasen herab, ein Tropfen fällt
	for i, e in { { -0.24, 0.42 }, { 0.26, 0.56 } } do Fo.klinge(w, "brust", V(e[1], 1.06, -0.82), V(e[1], 1.0 - e[2], -0.8), V(0, 0, -1), 0.1, 0.16, HONIG) end
	local tropfen = w.zn("brust", "q", V(0.12, 0.2, 0.12), HONIG)
	w.immer(function(t)
		local k = t * 0.4 % 1
		w.stell(tropfen, CF(0.26, 0.4 - k * k * 2.3, -0.9) * W(0, PI / 4, 0))
		if tropfen then tropfen.teil.Transparency = if k > 0.85 then 1 else 0 end
	end)
	w.paar(function(s, q)
		w.n("arm" .. q, "q", V(0.26, 0.4, 0.4), CF(1.35 * s, 0.7, 0) * W(0, 0, 0.12 * s) * W(PI / 4, 0, 0), HONIG)
		w.n("schenkel" .. q, "q", V(0.56, 0.1, 0.6), CF(0.4 * s, -1.0, -0.12), NACHT)
		w.n("schiene" .. q, "q", V(0.48, 0.1, 0.5), CF(0.37 * s, -1.62, -0.06), NACHT)
	end)
end
BAU["Tiger"] = function(w: Bauer)
	local FELL, NACHT, CREME, KRALLE = C(255, 138, 30), C(32, 22, 20), C(255, 236, 206), C(250, 246, 232)
	local fell = w.frei(FELL, 0.04)
	local hoch = w.stufe >= 3
	w.weg({ "Stirn", "Ohr", "Rueckenlicht", "Duesenglut", "Auspuffglut", "Schulterlicht", "Brustplatte", "Schnalle", "Beinlicht", "Kolben" })
	local vor = if w.hut then -0.12 else 0
	-- Kopf: flacher, breiter Raubkatzenschädel mit schräger Stirn, eckigem Maul und Säbelzähnen
	kopf(w, "q", V(1.22, 0.62, 1.0), fell, true)
	if not w.hut then w.setze("Helmkamm", { form = "w", g = V(1.1, 0.28, 0.94), cf = CF(0, 1.82, 0.02) }) end
	Fo.visier(w, "q", V(1.1, 0.26, 0.24), CF(0, 1.48, -0.46))
	Fo.augen(w, "q", V(0.34, 0.15, 0.1), 0.31, 1.49, -0.6, 0.36)
	w.n("kopf", "q", V(0.66, 0.3, 0.5), CF(0, 1.17, -0.68 + vor), CREME) -- Maul
	w.setze("Kinn", { form = "w", g = V(0.5, 0.16, 0.46), cf = CF(0, 0.94, -0.62 + vor) * W(-0.1, 0, PI), farbe = CREME })
	w.setze("Wange", function(s) return Fo.alsKlinge(s, V(0.5, 1.14, -0.3), V(1.06, 0.98, 0.16), V(0, 1, 0), 0.4, 0.2, CREME) end) -- Backenbart
	if not w.hut then w.paar(function(s) Fo.zacke(w, "kopf", CF(0.46 * s, 1.84, 0.1) * W(0.1, 0.25 * s, -0.42 * s), 0.46, 0.42, 0.14, fell, w.stoff) end) end
	-- Rumpf: mächtige Brust, schmale Hüfte; Platten wie Muskeln
	Fo.kantig(w, { rumpf = V(1.5, 1.16, 1.06), huefte = V(0.96, 0.42, 0.6), schenkel = V(0.62, 0.72, 0.7), schiene = V(0.44, 0.62, 0.4), fuss = V(0.62, 0.32, 1.0), arm = V(0.54, 0.46, 0.7), faust = 0.52, gelenk = NACHT, pfote = CREME, mat = M.SmoothPlastic })
	w.paar(function(s, q)
		w.setze("Brust" .. q, { form = "q", g = V(0.56, 0.72, 0.18), cf = CF(0.34 * s, 0.56, -0.56) * W(0.14, -0.26 * s, 0.12 * s), farbe = CREME })
		w.setze("Panzer" .. q, { form = "q", g = V(0.92, 0.5, 1.12), cf = CF(1.14 * s, 1.0, 0.04) * W(0, 0, -0.34 * s) })
	end)
	w.setze("Lampenring", { form = "q", g = V(0.12, 0.5, 0.5), cf = CF(0, 0.46, -0.66) * Fo.VORN, farbe = NACHT })
	w.setze("Brustlicht", { form = "q", g = V(0.14, 0.34, 0.34), cf = CF(0, 0.46, -0.7) * Fo.VORN })
	w.setze("Schurz", { form = "w", g = V(0.5, 0.5, 0.2), cf = CF(0, -0.82, -0.36) * W(0, 0, PI) })
	w.setze("Tornister", { g = V(1.16, 0.96, 0.3), cf = CF(0, 0.5, 0.62), farbe = fell, mat = w.stoff })
	w.setze("Tornisterdeckel", { form = "w", g = V(0.7, 0.36, 0.94), cf = CF(0, 0.56, 0.86) * W(-PI / 2, 0, 0) * W(0, PI, 0) }) -- Widerrist: ein Keil vom Nacken abwärts
	-- Streifen aus Grundteilen: zwei an jeder Flanke, zwei über dem Rücken, je einer am Schulterblatt
	local function streif(cf: CFrame, lang: number): Werk.Setze return { form = "w", g = V(0.05, 0.2, lang), cf = cf, farbe = NACHT, mat = M.SmoothPlastic } end
	local nr = 0
	w.setze("Rippe", function(s)
		nr += 1
		return streif(CF(0.75 * s, 0.62 - 0.36 * ((nr - 1) % 2), 0.12) * W(0.2, PI, 0), 0.76)
	end)
	w.setze("Ader", function(s) return streif(CF(0.4 * s, 0.86, 0.79) * W(0, PI / 2 * s, 0) * W(0.3, 0, 0), 0.6) end)
	w.setze("Auspuff", function(s) return streif(CF(0.4 * s, 0.46, 0.79) * W(0, PI / 2 * s, 0) * W(0.2, 0, 0), 0.62) end)
	w.setze("Duese", function(s) return streif(CF(0.4 * s, 0.1, 0.79) * W(0, PI / 2 * s, 0) * W(0.1, 0, 0), 0.5) end)
	w.setze("Finger", function(s) return Fo.alsKlinge(s, V(1.04, -0.02, -0.8), V(1.04, -0.2, -1.16), V(0, 1, 0), 0.18, 0.12, KRALLE, nil, M.SmoothPlastic) end)
	for _, n in { "Bauch", "Kragen", "PanzerL", "PanzerR", "SchenkelL", "SchenkelR", "SchieneL", "SchieneR", "ArmschieneL", "ArmschieneR", "Helmkamm", "Schurz", "Tornisterdeckel" } do w.setze(n, { farbe = FELL }) end
	w.setze("Stiefelkappe", { farbe = CREME })
	for _, q in { "L", "R" } do w.setze("Oberschenkel" .. q, { farbe = fell }) end
	-- Schwanz: kantige Glieder, orange und schwarz im Wechsel, peitscht
	local glieder: { Fo.Glied } = {}
	local n = if w.stufe >= 2 then 6 else 4
	for i = 1, n do table.insert(glieder, { form = if i == n then "w" else "q", g = V(0.34 - 0.02 * i, 2.5 / n, 0.34 - 0.02 * i), farbe = if i % 2 == 0 then NACHT else fell, mat = w.stoff }) end
	schwanz(w, CF(0, -0.56, 0.3) * W(-1.2, 0, 0), glieder, 0.12, 0.17, 3)
	if w.stufe < 2 then return end
	w.n("kopf", "w", V(0.26, 0.14, 0.2), CF(0, 1.32, -0.88 + vor), C(196, 80, 88)) -- Nase
	w.paar(function(s, q)
		local x = V(s, 1, 1)
		Fo.klinge(w, "kopf", V(0.24, 1.08, -0.88 + vor) * x, V(0.22, 0.66, -0.96 + vor) * x, V(0, 0, -1), 0.17, 0.1, KRALLE) -- Säbelzahn
		Fo.klinge(w, "kopf", V(0.12, 1.66, -0.52 + vor) * x, V(0.68, 1.78, -0.36 + vor) * x, V(0, 1, 0), 0.12, 0.18, NACHT) -- Braue
		w.n("arm" .. q, "w", V(0.62, 0.06, 0.24), CF(1.2 * s, 1.24, -0.2) * W(0, 0, -0.34 * s) * W(0, 0, 0), NACHT)
		w.n("arm" .. q, "w", V(0.7, 0.06, 0.24), CF(1.18 * s, 1.24, 0.22) * W(0, 0, -0.34 * s), NACHT)
	end)
	if not hoch then return end
	w.paar(function(s, q)
		local x = V(s, 1, 1)
		w.l("arm" .. q, "q", V(0.6, 0.36, 0.9), CF(1.42 * s, 0.68, 0.04) * W(0, 0, -0.7 * s), -0.14) -- zweite Schulterplatte
		if not w.team then w.lack[#w.lack].Color = FELL:Lerp(NACHT, 0.2) end
		Fo.klinge(w, "kopf", V(0.5, 1.28, -0.12) * x, V(1.0, 1.3, 0.36) * x, V(0, 1, 0), 0.3, 0.16, fell, w.stoff) -- zweite Zotte
		w.n("schenkel" .. q, "w", V(0.05, 0.18, 0.56), CF(0.68 * s, -0.96, 0.02) * W(0.2, PI, 0), NACHT)
		w.n("schiene" .. q, "w", V(0.46, 0.16, 0.06), CF(0.37 * s, -1.62, -0.38), NACHT)
		for i = 0, 1 do
			local z = w.zn("hand" .. q, "w", V(0.1, 0.16, 0.4), KRALLE) -- Krallen fahren aus
			w.immer(function(t, v)
				local aus = max(0, sin(t * 1.3 + s)) * 0.12 + min(0.05, v * 0.01)
				w.stell(z, CF((1.04 + 0.34 * (i - 0.5)) * s, -0.06, -0.94 - aus) * W(-0.3, 0, 0))
			end)
		end
		for i = -1, 1 do Fo.klinge(w, "fuss" .. q, V(0.37 + 0.2 * i, -2.16, -0.56) * x, V(0.37 + 0.22 * i, -2.31, -0.94) * x, V(0, 1, 0), 0.16, 0.11, KRALLE) end
	end)
	if not w.hut then for i = -1, 1 do w.n("kopf", "w", V(0.12, 0.05, 0.62), CF(0.26 * i, 1.81, -0.06) * W(-0.29, 0, 0) * W(0, PI + 0.16 * i, 0), NACHT) end end
end
BAU["Holzkiste"] = function(w: Bauer)
	local EISEN, SEIL, GLUT = C(82, 86, 98), C(214, 184, 128), C(255, 200, 96)
	w.weg(KOPFTEILE)
	w.weg(MECHANIK)
	w.weg(RUECKEN)
	w.weg({ "Kragen", "BrustL", "BrustR", "Finger", "Beinlicht", "Schurz", "Schnalle" })
	-- Rumpf: ein Würfel mit Rahmen aus Kanthölzern (jedes Teil reicht von vorn bis hinten durch)
	w.setze("Bauch", { form = "q", g = V(1.7, 1.44, 1.4), ton = -0.16 })
	w.l("brust", "q", V(1.92, 0.24, 1.6), CF(0, 1.04, 0), 0.3)
	w.l("brust", "q", V(1.92, 0.24, 1.6), CF(0, -0.2, 0), 0.3)
	w.paar(function(s) w.l("brust", "q", V(0.24, 1.02, 1.56), CF(0.82 * s, 0.42, 0), 0.24) end)
	w.setze("Lampenring", { cf = CF(0, 0.42, -0.78) * Fo.VORN, farbe = EISEN })
	w.setze("Brustlicht", { cf = CF(0, 0.42, -0.83) * Fo.VORN })
	-- Kopf: kleinere Kiste, der Deckel steht schräg offen und klappert, innen glüht es
	kopf(w, "q", V(1.3, 0.86, 1.14), w.ton(0), true)
	Fo.visier(w, "q", V(1.04, 0.4, 0.2), CF(0, 1.48, -0.52))
	Fo.augen(w, "q", V(0.3, 0.2, 0.1), 0.25, 1.49, -0.62, -0.06)
	if not w.hut then
		w.setze("Helmkamm", { form = "q", g = V(1.38, 0.16, 1.22), cf = CF(0, 1.06, 0), ton = 0.16 })
		w.n("kopf", "q", V(1.12, 0.08, 0.96), CF(0, 1.81, 0), GLUT, M.Neon)
		local deckel = w.zn("kopf", "q", V(1.42, 0.16, 1.26), w.ton(0.1), w.stoff)
		if deckel then table.insert(w.lack, deckel.teil) end
		local leisten: { any } = {}
		if w.stufe >= 2 then w.paar(function(s) table.insert(leisten, { w.zn("kopf", "q", V(0.18, 0.08, 1.3), w.ton(-0.2), w.stoff), CF(0.44 * s, 0.1, -0.62) }) end) end
		w.immer(function(t, v)
			local auf = 0.42 + sin(t * 1.3) * 0.08 + abs(sin(t * 9)) * min(0.22, v * 0.02)
			local lage = CF(0, 1.88, 0.6) * W(auf, 0, 0)
			w.stell(deckel, lage * CF(0, 0, -0.62))
			for _, e in leisten do w.stell(e[1], lage * e[2]) end
		end)
	end
	-- Schultern: halbe Fässer, mit Eisen beschlagen
	w.paar(function(s, q)
		w.setze("Panzer" .. q, { form = "z", g = V(1.06, 0.78, 0.78), cf = CF(1.3 * s, 0.78, 0) * Fo.VORN })
		w.setze("Faust" .. q, { form = "q", g = V(0.44, 0.42, 0.44), farbe = EISEN })
		w.setze("Stiefel" .. q, { form = "q", g = V(0.66, 0.4, 1.02), ton = -0.2 })
	end)
	Fo.stulpe(w, "q", V(0.5, 0.48, 0.56), 0.42)
	Fo.beine(w, { form = "q", g = V(0.46, 0.62, 0.46), z = 0.1, ton = 0.1 }, { form = "q", g = V(0.62, 0.58, 0.62), z = 0.08, y = -0.04 }, { form = "q", g = V(0.72, 0.16, 0.5), y = 0.1, z = -0.03, ton = 0.16 })
	if w.stufe < 2 then return end
	w.paar(function(s, q)
		for i = -1, 1, 2 do w.n("arm" .. q, "z", V(0.1, 0.84, 0.84), CF(1.3 * s, 0.78, 0.34 * i) * Fo.VORN, EISEN, M.Metal) end
		w.l("schiene" .. q, "q", V(0.68, 0.12, 0.68), CF(0.37 * s, -1.42, -0.02), 0.3)
	end)
	-- Vorn und hinten eine Strebe, auf dem Rücken eine Rolle Seil
	w.l("brust", "q", V(1.56, 0.2, 0.1), CF(0, 0.42, -0.69) * W(0, 0, 0.6), 0.3)
	w.l("brust", "q", V(1.56, 0.2, 0.1), CF(0, 0.42, 0.7) * W(0, 0, 0.6), 0.3)
	w.n("brust", "z", V(0.22, 0.92, 0.92), CF(0.1, 0.4, 0.84) * Fo.VORN, SEIL, M.Leather)
	w.n("brust", "z", V(0.25, 0.5, 0.5), CF(0.1, 0.4, 0.84) * Fo.VORN, C(66, 42, 24), M.Wood)
	if w.stufe < 3 then return end
	w.n("brust", "z", V(0.27, 0.34, 0.34), CF(0.1, 0.4, 0.84) * Fo.VORN, w.ton(-0.12), w.stoff)
	Fo.rohr(w, "brust", V(0.46, 0.3, 0.9), V(0.62, -0.5, 0.86), 0.12, SEIL, M.Leather)
	w.paar(function(s) w.n("brust", "q", V(0.05, 1.06, 1.42), CF(0.3 * s, 0.42, 0), w.ton(-0.5)) end) -- Fugen zwischen den Brettern
	-- Nägel in den Ecken
	w.paar(function(s)
		for _, y in { 1.04, -0.2 } do w.n("brust", "k", V(0.13, 0.13, 0.13), CF(0.82 * s, y, -0.79), EISEN, M.Metal) end
	end)
end
BAU["Geburtstagstorte"] = function(w: Bauer)
	local SAHNE, ROSA, KARAMELL = C(255, 250, 240), C(255, 166, 200), C(196, 124, 66)
	local KERZEN = { C(255, 96, 160), C(80, 200, 240), C(255, 208, 64), C(126, 214, 110), C(176, 120, 255) }
	w.weg(KOPFTEILE)
	w.weg(TECHNIK)
	w.weg({ "Balg", "Guertelring", "Guertelstreifen", "Schnalle", "Schurz" })
	w.setze("Taille", { g = V(0.4, 1.56, 1.56), cf = CF(0, -0.32, 0) * Fo.STEHT, farbe = SAHNE, mat = M.SmoothPlastic })
	w.weg(BEINTECHNIK)
	w.weg({ "BrustL", "BrustR", "Finger", "Kragen" })
	arme(w, ROSA)
	gelenke(w, C(255, 206, 224))
	-- Unterste Stufe: ein breiter Rock aus Teig mit Sahnerand
	w.l("huefte", "z", V(0.72, 2.5, 2.5), CF(0, -0.92, 0) * Fo.STEHT, 0)
	w.n("huefte", "z", V(0.16, 2.6, 2.6), CF(0, -0.52, 0) * Fo.STEHT, SAHNE)
	-- Mittlere Stufe um den Rumpf
	w.setze("Bauch", { form = "e", g = V(1.5, 1.5, 1.5) })
	w.l("brust", "z", V(1.22, 1.74, 1.74), CF(0, 0.34, 0) * Fo.STEHT, 0.12)
	w.n("brust", "z", V(0.16, 1.84, 1.84), CF(0, 0.94, 0) * Fo.STEHT, ROSA)
	w.setze("Lampenring", { g = V(0.12, 0.6, 0.6), cf = CF(0, 0.46, -0.87) * Fo.VORN, farbe = KARAMELL, mat = M.SmoothPlastic })
	w.setze("Brustlicht", { cf = CF(0, 0.46, -0.91) * Fo.VORN })
	-- Oberste Stufe: der Kopf
	local flammen = {}
	local function kerze(glied: string, ort: Vector3, lang: number, i: number)
		w.n(glied, "z", V(lang, 0.14, 0.14), CF(ort + V(0, lang / 2, 0)) * Fo.STEHT, KERZEN[i])
		local f = w.zn(glied, "e", V(0.17, 0.32, 0.17), C(255, 190, 60), M.Neon)
		if f then table.insert(flammen, { f, CF(ort + V(0, lang + 0.02, 0)), i }) end
	end
	w.immer(function(t, v)
		for _, e in flammen do
			local i = e[3] :: number
			w.stell(e[1], (e[2] :: CFrame) * W(sin(t * 9 + i * 2) * 0.2 + min(0.6, v * 0.04), 0, sin(t * 11 + i * 3.1) * 0.2) * CF(0, 0.13 + sin(t * 17 + i) * 0.02, 0))
			e[1].teil.Color = C(255, 150, 40):Lerp(C(255, 232, 130), 0.5 + 0.5 * sin(t * 13 + i * 1.7))
		end
	end)
	kopf(w, "e", V(1.16, 1.3, 1.16), w.ton(0), true)
	Fo.visier(w, "e", V(1.0, 0.5, 0.5), CF(0, 1.42, -0.46))
	Fo.augen(w, "z", V(0.1, 0.32, 0.32), 0.24, 1.43, -0.69)
	if not w.hut then
		w.setze("Helmkamm", { form = "z", g = V(0.86, 1.3, 1.3), cf = CF(0, 1.42, 0) * Fo.STEHT, ton = 0 })
		w.n("kopf", "z", V(0.15, 1.4, 1.4), CF(0, 1.85, 0) * Fo.STEHT, SAHNE)
		kerze("kopf", V(0, 1.92, 0.05), 0.56, 1)
		kerze("kopf", V(0.42, 1.92, -0.1), 0.42, 2)
		if w.stufe >= 2 then
			kerze("kopf", V(-0.42, 1.92, -0.1), 0.42, 3)
			kerze("kopf", V(0.24, 1.92, 0.44), 0.42, 4)
			kerze("kopf", V(-0.24, 1.92, 0.44), 0.42, 5)
		end
	else
		w.paar(function(s, q) kerze("arm" .. q, V(1.1 * s, 1.02, 0), 0.48, if s < 0 then 1 else 2) end)
	end
	-- Schultern: Sahnetupfer; Arme und Beine dünn
	w.paar(function(s, q)
		w.setze("Panzer" .. q, { form = "e", g = V(0.76, 0.6, 0.76), cf = CF(1.12 * s, 0.76, 0), farbe = SAHNE })
		w.setze("Stiefel" .. q, { form = "e", g = V(0.6, 0.44, 0.98), farbe = ROSA, mat = M.SmoothPlastic })
	end)
	Fo.stulpe(w, "e", V(0.46, 0.46, 0.58), 0.42)
	Fo.beine(w, { form = "z", g = V(0.5, 0.4, 0.4), z = 0.1, dreh = Fo.STEHT }, { form = "z", g = V(0.62, 0.44, 0.44), z = 0.1, dreh = Fo.STEHT }, { form = "e", g = V(0.56, 0.36, 0.46) })
	klein(w, "q", V(0.06, 0.2, 0.05), { -- Streusel an den Seiten und hinten
		function(s) return W(0, -1.7 * s, 0) * CF(0, 0.6, -0.88) * W(0, 0, 0.9 * s) end,
		function(s) return W(0, -2.3 * s, 0) * CF(0, 0.2, -0.88) * W(0, 0, -0.6) end,
		function(s) return W(0, (PI - 0.24) * s, 0) * CF(0, 0.16 + 0.1 * s, -0.88) * W(0, 0, 1.4 * s) end,
	}, function(i) return KERZEN[i + 1] end)
	if w.stufe < 2 then return end
	w.paar(function(s, q) w.n("arm" .. q, "c", V(0.6, 0.36, 0.6), CF(1.12 * s, 1.12 - (if w.hut then 0.1 else 0), 0) * W(0, 0, -0.12 * s), ROSA) end)
	Fo.kranz(w, "huefte", if w.stufe >= 3 then 8 else 6, "e", V(0.7, 0.34, 0.2), CF(0, -0.68, 0), 1.24, 0, { ROSA }, nil, PI / 8, 2 * PI + PI / 8) -- Girlande
	if w.stufe < 3 then return end
	-- Rücken: Schleife; vorn bunte Streusel
	local BAND = C(255, 110, 170)
	w.paar(function(s) w.n("brust", "e", V(0.62, 0.42, 0.2), CF(0.3 * s, 0.62, 0.96) * W(0, 0, 0.3 * s), BAND) end)
	w.n("brust", "k", V(0.24, 0.24, 0.24), CF(0, 0.58, 1.0), SAHNE)
	for i, e in { { -0.62, 0.62 }, { 0.6, 0.24 }, { -0.5, 0.1 }, { 0.7, 0.68 } } do
		w.n("brust", "q", V(0.06, 0.2, 0.05), W(0, -e[1], 0) * CF(0, e[2], -0.88) * W(0, 0, i * 1.1), KERZEN[i])
	end
end

return T
