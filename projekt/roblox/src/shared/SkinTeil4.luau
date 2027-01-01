--!strict
-- Aussehen der Skins, Teil 4: die mythischen Skins aus dem Pass+ ab Februar 2027 (Gletscherfürst, Tiefseetitan, Skorpionfürst). Welcher in welchem Monat kommt,
-- steht in Passmonat.luau. Der vierte, der Drachenfürst, steht in SkinTeil3.luau.
-- Alle drei sind kantig gebaut wie er, jeder mit eigenem Umriss, eigenem Leuchten und einem eigenen großen Augenblick alle paar Sekunden. Den Leib tragen
-- umgeformte Grundteile, er ist darum auf jeder Stufe da. „Niedrig“ zeigt nur das, woran man ihn von Weitem erkennt (10 Teile), „Mittel“ 34, „Hoch“ höchstens 80.
local Werk = require(script.Parent.SkinWerk)
local Fo = require(script.Parent.SkinForm)
type Bauer = Werk.Bauer
type Zug = Werk.Zug
local C, V, CF, W = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local sin, cos, max, min, PI = math.sin, math.cos, math.max, math.min, math.pi
local WEISS, SCHWARZ = Werk.FARBE.WEISS, Werk.FARBE.SCHWARZ
local OBEN, VORN, HINTEN = V(0, 1, 0), V(0, 0, -1), V(0, 0, 1)

local T = Werk.teil()
local BAU = T.BAU
Werk.grund(T, "Gletscherfürst", M.Glacier, 0.06, C(96, 236, 255))
Werk.grund(T, "Tiefseetitan", M.Metal, 0.08, C(64, 255, 214))
Werk.grund(T, "Skorpionfürst", M.Metal, 0.12, C(196, 255, 40))
for _, n in { "Gletscherfürst", "Tiefseetitan", "Skorpionfürst" } do T.NEU[n] = true end
T.KOPFSCHMUCK["Gletscherfürst"] = 2.5
T.KOPFSCHMUCK["Tiefseetitan"] = 2.95
T.KOPFSCHMUCK["Skorpionfürst"] = 3.6 -- so weit ragt der Schwanz über den Kopf

-- ---------- Bauteile nur für diesen Teil ----------
-- Balken von a nach b (Lage: −z zeigt nach b); dreh = Drehung um die eigene Achse
local function balken(a: Vector3, b: Vector3, breit: number, hoch: number, dreh: CFrame?): (Vector3, CFrame)
	return V(breit, hoch, (b - a).Magnitude + 0.05), CFrame.lookAt((a + b) / 2, b) * (dreh or CF())
end
-- Bewegte Gruppe: Teile, die zusammen um einen Angelpunkt schwenken. Gemerkt wird ihre Lage zum Angelpunkt, das kostet je Bild nur eine Rechnung je Teil
type Gruppe = { { any } }
local function dazu(l: Gruppe, z: Zug?, punkt: Vector3, cf: CFrame): any
	if not z then return nil end
	table.insert(l, { z, CF(-punkt) * cf })
	return z.teil
end
local function stellen(w: Bauer, l: Gruppe, lage: CFrame)
	for _, e in l do w.stell(e[1], lage * e[2]) end
end
-- Großer Augenblick: alle `alle` Sekunden von 0 schnell auf 1 und langsam zurück
local function welle(t: number, alle: number, auf: number, ab: number): number
	local x = t % alle
	return if x < auf then x / auf elseif x < auf + ab then 1 - (x - auf) / ab else 0
end
-- Leuchtende Teile: Grundteile des Roboters (nur ohne Team, dort behalten sie die Teamfarbe) und eigene. Je Teil: Versatz der Welle und Grundhelligkeit
type Glut = { { any } }
local function grundglut(w: Bauer, l: Glut, versatz: { [string]: number }, hell: { [string]: boolean })
	if w.team then return end
	for _, p in w.figur:GetChildren() do
		local v = versatz[p.Name]
		if v and p:IsA("BasePart") then table.insert(l, { p, v, if hell[p.Name] then 0.55 else 0 }) end
	end
end

-- ---------- Gletscherfürst (mythisch, Februar) ----------
-- Ein Kriegsherr, der im Eis geschlafen hat: schwarzer Stahl, darüber Platten aus gebrochenem Gletschereis. Helm mit Nasensteg und zwei mächtigen Stoßzähnen,
-- auf dem Rücken eine geborstene Wand aus Eisschollen, links eine ganze Scholle als Schulter, rechts drei Stahlplatten. In den Rissen leuchtet das Eis.
-- Alle acht Sekunden kracht es: Die Schollen reißen auseinander, aus den Spalten bricht Licht, dann ziehen sie sich langsam wieder zusammen.
BAU["Gletscherfürst"] = function(w: Bauer)
	local hoch, mittel = w.stufe >= 3, w.stufe >= 2
	local STAHL, GRAU = w.frei(C(20, 29, 42), -0.74), w.frei(C(50, 68, 90), -0.5)
	local EIS, FIRN, TIEF = w.frei(C(150, 205, 232), 0.12), w.frei(C(226, 242, 250), 0.42), w.frei(C(44, 112, 160), -0.22)
	local LICHT = w.frei(C(60, 222, 255), 0.45)
	local METALL, GLAS = M.Metal, M.Ice
	local glut: Glut = {}
	local function leuchtet(p: any, versatz: number, hell: number?) if p then table.insert(glut, { p, versatz, hell or 0 }) end end
	w.weg({ "Antenne", "Antennenkugel", "Ohrlicht", "Schulterlicht" })

	-- ---------- Leib ----------
	if not w.hut then
		w.setze("Kuppel", { form = "q", g = V(0.92, 0.66, 0.9), farbe = STAHL, mat = METALL })
		w.setze("Helmkamm", { form = "w", g = V(0.84, 0.34, 0.98), cf = CF(0, 1.86, 0.0), farbe = GRAU, mat = METALL })
		w.setze("Stirn", Fo.alsKlinge(1, V(0, 1.98, -0.42), V(0, 1.24, -0.72), VORN, 0.3, 0.13, FIRN)) -- Nasensteg
		w.setze("Ohrfinne", function(s) return Fo.alsKlinge(s, V(0.46, 1.66, 0.1), V(0.66, 2.3, 0.5), V(1, 0, 0), 0.34, 0.2, EIS) end)
	else
		w.weg({ "Helmkamm", "Stirn", "Ohrfinne" })
	end
	local vor = if w.hut then -0.12 else 0
	w.setze("Gesicht", { form = "q", g = V(0.86, 0.3, 0.3), cf = CF(0, 1.46, -0.4 + vor), farbe = C(8, 14, 22) })
	Fo.augen(w, "q", V(0.28, 0.13, 0.1), 0.25, 1.5, -0.57, 0.26)
	w.setze("Wange", function(s) return Fo.alsKlinge(s, V(0.42, 1.42, -0.1), V(0.28, 0.82, -0.66), V(1, 0, -0.5), 0.5, 0.16, GRAU, nil, METALL) end)
	w.setze("Kinn", Fo.alsKlinge(1, V(0, 1.14, -0.54), V(0, 0.64, -0.78), VORN, 0.24, 0.3, EIS)) -- Bart aus Eis
	w.setze("Ohr", function(s) return { form = "q", g = V(0.26, 0.42, 0.42), cf = CF(0.5 * s, 1.26, -0.16) * W(0.6, 0.3 * s, 0), farbe = STAHL } end) -- Fassung der Stoßzähne
	w.setze("Bauch", { form = "q", g = V(1.34, 1.14, 0.9), farbe = STAHL, mat = METALL })
	w.setze("Kragen", { form = "q", g = V(0.26, 1.06, 0.94), cf = CF(0, 1.0, 0.06) * Fo.STEHT, farbe = GRAU, mat = METALL })
	w.setze("Hals", { form = "q", g = V(0.4, 0.56, 0.58), farbe = STAHL })
	w.paar(function(s, q)
		w.setze("Brust" .. q, { form = "q", g = V(0.62, 0.52, 0.18), cf = CF(0.39 * s, 0.72, -0.5) * W(0.2, -0.3 * s, 0.16 * s), farbe = EIS, mat = GLAS })
		w.setze("Schenkel" .. q, { form = "q", g = V(0.5, 0.46, 0.2), cf = CF(0.42 * s, -1.0, -0.24) * W(0.16, -0.16 * s, 0.1 * s), farbe = GRAU, mat = METALL })
		w.setze("Schiene" .. q, { form = "w", g = V(0.5, 0.66, 0.32), cf = CF(0.37 * s, -1.66, -0.22) * W(0, 0, PI), farbe = EIS, mat = GLAS })
		w.setze("Oberschenkel" .. q, { form = "q", g = V(0.66, 0.48, 0.56), farbe = STAHL })
		w.setze("Schienbein" .. q, { form = "q", g = V(0.58, 0.36, 0.38), farbe = STAHL })
		w.setze("Unterarm" .. q, { form = "q", g = V(0.8, 0.36, 0.36), farbe = STAHL })
		w.setze("Faust" .. q, { form = "q", g = V(0.42, 0.42, 0.42), farbe = GRAU })
		w.setze("Stiefel" .. q, { form = "q", g = V(0.54, 0.42, 0.9), farbe = STAHL })
	end)
	-- links die Scholle, rechts der Stahl
	w.setze("PanzerL", { form = "q", g = V(0.94, 0.5, 1.02), cf = CF(-1.2, 0.92, 0) * W(0.06, 0.1, 0.3), farbe = EIS, mat = GLAS })
	w.setze("PanzerR", { form = "q", g = V(0.84, 0.24, 0.94), cf = CF(1.1, 1.02, 0) * W(0, 0, -0.42), farbe = GRAU, mat = METALL })
	w.setze("ArmschieneL", { form = "q", g = V(0.5, 0.42, 0.56), cf = Fo.unterarm(-1, 0.34) * CF(-0.04, 0.06, 0) * W(0, 0, 0.3), farbe = EIS, mat = GLAS })
	w.setze("ArmschieneR", { form = "q", g = V(0.46, 0.4, 0.54), cf = Fo.unterarm(1, 0.36) * CF(0.02, 0.04, 0), farbe = GRAU, mat = METALL })
	w.setze("Lampenring", { form = "q", g = V(0.12, 0.5, 0.5), cf = CF(0, 0.44, -0.6) * Fo.VORN * W(PI / 4, 0, 0), farbe = GRAU })
	w.setze("Brustlicht", { form = "q", g = V(0.14, 0.33, 0.33), cf = CF(0, 0.44, -0.66) * Fo.VORN * W(PI / 4, 0, 0) })
	w.setze("Brustplatte", { form = "w", g = V(0.74, 0.34, 0.24), cf = CF(0, 0.1, -0.46) * W(0, 0, PI), farbe = GRAU })
	w.setze("Taille", { form = "q", g = V(0.72, 0.7, 0.62), farbe = STAHL })
	local nr = 0
	w.setze("Balg", function()
		nr += 1
		return { form = "q", g = V(0.16, 0.92 - 0.1 * nr, 0.84 - 0.08 * nr), cf = CF(0, 0.04 - 0.19 * nr, -0.03) * W(0.1, 0, 0) * Fo.STEHT, farbe = GRAU }
	end)
	nr = 0
	w.setze("Rippe", function(s)
		nr += 1
		local tief = (nr - 1) % 2
		return Fo.alsKlinge(s, V(0.62 - 0.04 * tief, 0.34 - 0.26 * tief, -0.4), V(0.74 - 0.06 * tief, 0.1 - 0.26 * tief, 0.34), OBEN, 0.22, 0.14, TIEF)
	end)
	w.setze("Ader", function(s) return { g = V(0.05, 0.44, 0.05), cf = CF(0.34 * s, 0.24, -0.58) * W(-0.1, 0, 0.7 * s) } end)
	w.setze("Tornister", { g = V(1.0, 1.0, 0.34), cf = CF(0, 0.52, 0.56), farbe = STAHL })
	w.setze("Tornisterdeckel", { form = "q", g = V(0.5, 0.86, 0.14), cf = CF(0, 0.42, 0.78), farbe = GRAU, mat = METALL })
	w.setze("Rueckenlicht", { g = V(0.1, 0.74, 0.06), cf = CF(0, 0.42, 0.86) })
	w.setze("Kugelgelenk", { form = "q", g = V(0.44, 0.44, 0.44), farbe = STAHL })
	w.setze("Oberarm", { form = "q", g = V(0.7, 0.36, 0.36), farbe = STAHL })
	w.setze("Ellbogen", { form = "q", g = V(0.38, 0.38, 0.38), farbe = GRAU })
	w.setze("Handgelenk", { form = "q", g = V(0.08, 0.42, 0.42) })
	w.setze("Becken", { form = "q", g = V(0.98, 0.38, 0.56), farbe = STAHL })
	w.setze("Guertelring", { form = "q", g = V(0.24, 1.0, 0.82), farbe = GRAU })
	w.setze("Guertelstreifen", { form = "q", g = V(0.05, 1.04, 0.86) })
	w.setze("Schnalle", { form = "q", g = V(0.34, 0.34, 0.14), cf = CF(0, -0.56, -0.44) * Fo.RAUTE, farbe = EIS, mat = GLAS })
	w.setze("Schurz", Fo.alsKlinge(1, V(0, -0.66, -0.34), V(0, -1.34, -0.42), VORN, 0.16, 0.46, GRAU, nil, METALL))
	w.setze("Knieplatte", function(s) return Fo.alsKlinge(s, V(0.37, -1.46, -0.14), V(0.37, -1.04, -0.62), VORN, 0.34, 0.36, STAHL, nil, METALL) end)
	w.setze("Stiefelkappe", function(s) return { form = "w", g = V(0.6, 0.36, 0.5), cf = CF(0.37 * s, -2.08, -0.46), farbe = GRAU, mat = METALL } end)
	w.setze("Sohle", function(s) return { g = V(0.5, 0.06, 0.8), cf = CF(0.37 * s, -2.29, -0.08) } end)
	w.setze("Kolben", function(s) return Fo.alsKlinge(s, V(0.37, -1.66, 0.14), V(0.4, -1.3, 0.56), OBEN, 0.34, 0.26, TIEF) end)
	w.setze("Finger", { g = V(0.34, 0.22, 0.28), farbe = STAHL })
	-- Auspuff und Düsen des Grundroboters hängen als Eiszapfen am Rücken
	local a = 0
	local function zapfen(x: number, y: number, lang: number): Werk.Setze return Fo.alsKlinge(1, V(x, y, 0.66), V(x * 1.1, y - lang, 0.74), HINTEN, 0.22, 0.2, EIS, nil, GLAS) end
	w.setze("Auspuff", function() a += 1; return zapfen(if a == 1 then -0.44 else 0.44, 0.1, 0.72) end)
	w.setze("Duese", function() a += 1; return zapfen(if a == 3 then -0.2 else 0.2, 0.02, 0.96) end)
	w.weg({ "Auspuffglut", "Duesenglut" })
	grundglut(w, glut, { Brustlicht = 0, Ader = 0.1, AugeL = 0.05, AugeR = 0.05, Rueckenlicht = 0.2, Guertelstreifen = 0.3, Handgelenk = 0.45, Beinlicht = 0.6, Sohle = 0.7 }, { Brustlicht = true, AugeL = true, AugeR = true })

	-- ---------- Stoßzähne: aus der Fassung nach außen, nach vorn, die Spitze wieder hoch ----------
	local Z0, Z1, Z2, Z3 = V(0.5, 1.2, -0.24), V(1.0, 0.84, -0.7), V(1.16, 0.96, -1.1), V(0.84, 1.6, -1.46)
	w.paar(function(s)
		local x = V(s, 1, 1)
		if not mittel then
			Fo.klinge(w, "kopf", Z0 * x, V(0.92, 1.36, -1.5) * x, OBEN, 0.34, 0.26, FIRN)
			return
		end
		local g, cf = balken(Z0 * x, Z1 * x, 0.34, 0.34, Fo.RAUTE)
		w.n("kopf", "q", g, cf, FIRN)
		g, cf = balken(Z1 * x, Z2 * x, 0.29, 0.29, Fo.RAUTE)
		w.n("kopf", "q", g, cf, FIRN)
		Fo.klinge(w, "kopf", Z2 * x + V(0, -0.04, 0.1), Z3 * x, V(0, -0.4, -1), 0.34, 0.26, EIS, GLAS)
		if hoch then
			g, cf = balken(Z0:Lerp(Z1, 0.3) * x, Z0:Lerp(Z1, 0.5) * x, 0.42, 0.42, Fo.RAUTE)
			w.n("kopf", "q", g, cf, STAHL, METALL) -- Reif um den Zahn
		end
	end)

	-- ---------- Geborstene Wand auf dem Rücken ----------
	-- je Scholle: Fuß, Spitze, Breite, Dicke, Farbe, wie weit sie beim Krachen ausweicht, erst ab Stufe
	local wand: { { any } } = {}
	local function scholle(fuss: Vector3, spitze: Vector3, breit: number, dick: number, farbe: Color3, weit: number, schief: number)
		-- Schaft und darüber die Bruchkante: ein Keil, dessen Schräge zur Seite zeigt
		local ganz = (spitze - fuss).Magnitude
		local kante = min(breit * 1.5, ganz * 0.5)
		local lage = CFrame.lookAt(fuss, spitze) * W(-PI / 2, 0, 0) -- +y zeigt zur Spitze
		local gruppe: Gruppe = {}
		dazu(gruppe, w.zn("brust", "q", V(breit, ganz - kante, dick), farbe, GLAS), Vector3.zero, lage * CF(0, (ganz - kante) / 2, 0))
		dazu(gruppe, w.zn("brust", "w", V(dick, kante, breit), farbe, GLAS), Vector3.zero, lage * CF(0, ganz - kante / 2, 0) * W(0, PI / 2 * schief, 0))
		if hoch then
			local p = dazu(gruppe, w.zn("brust", "q", V(0.05, (ganz - kante) * 0.8, dick + 0.04), LICHT, M.Neon), Vector3.zero, lage * CF(breit * 0.18 * schief, (ganz - kante) * 0.5, 0) * W(0, 0, 0.2 * schief))
			leuchtet(p, 0.15 * #wand)
		end
		table.insert(wand, { gruppe, (spitze - fuss).Unit * weit * 0.35 + V(fuss.X + spitze.X, 0, 0.5).Unit * weit })
	end
	if mittel then
		scholle(V(-0.1, 0.9, 0.84), V(-0.22, 3.5, 1.12), 0.52, 0.3, EIS, 0.1, 1)
		scholle(V(0.42, 0.9, 0.8), V(0.86, 2.96, 1.02), 0.46, 0.26, TIEF, 0.16, -1)
		scholle(V(-0.56, 0.86, 0.8), V(-1.14, 2.86, 1.0), 0.5, 0.28, FIRN, 0.18, 1)
		scholle(V(0.72, 0.66, 0.84), V(1.66, 2.06, 1.04), 0.4, 0.22, EIS, 0.24, -1)
		if hoch then scholle(V(-0.8, 0.56, 0.84), V(-1.86, 1.9, 1.06), 0.38, 0.22, TIEF, 0.26, 1) end
	else
		local l: Gruppe = {}
		for _, e: { any } in { { V(-0.1, 0.9, 0.84), V(-0.22, 3.4, 1.1), EIS }, { V(0.5, 0.86, 0.82), V(1.1, 2.7, 1.0), TIEF }, { V(-0.6, 0.86, 0.82), V(-1.3, 2.6, 1.0), FIRN } } :: { { any } } do
			local g, cf = Fo.klingeLage(e[1], e[2], HINTEN, 0.3, 0.6)
			dazu(l, w.zn("brust", "w", g, e[3], GLAS), Vector3.zero, cf)
		end
		table.insert(wand, { l, V(0, 0, 0) })
	end
	-- ---------- Schultern ----------
	Fo.klinge(w, "armL", V(-1.2, 1.1, 0.1), V(-1.5, 1.98, 0.24), V(-1, 0, 0), 0.5, 0.56, FIRN, GLAS)
	Fo.klinge(w, "armR", V(1.24, 1.06, 0), V(1.72, 1.62, 0.1), V(-1, 0, 0), 0.3, 0.26, EIS, GLAS)
	if mittel then
		w.n("armL", "q", V(0.66, 0.5, 0.8), CF(-1.42, 0.52, 0.02) * W(-0.1, -0.2, 0.66), TIEF, GLAS)
		Fo.klinge(w, "armL", V(-1.5, 0.9, -0.24), V(-2.06, 1.44, -0.34), V(-0.4, 1, 0), 0.38, 0.34, EIS, GLAS)
		w.n("armR", "q", V(0.72, 0.2, 0.86), CF(1.36, 0.74, 0) * W(0, 0, -0.8), STAHL, METALL)
		w.n("armR", "q", V(0.9, 0.08, 1.0), CF(1.13, 0.96, 0) * W(0, 0, -0.42), EIS, GLAS) -- Reif am Rand der Platte
		w.paar(function(s, q)
			Fo.klinge(w, "schiene" .. q, V(0.37, -1.3, -0.3) * V(s, 1, 1), V(0.42, -0.84, -0.66) * V(s, 1, 1), VORN, 0.24, 0.2, FIRN, GLAS) -- Zacke am Knie
			w.n("huefte", "q", V(0.14, 0.56, 0.5), CF(0.6 * s, -0.88, 0.02) * W(0, 0, 0.24 * s), GRAU, METALL) -- Hüftplatte
		end)
	end
	if hoch then
		w.n("armR", "q", V(0.58, 0.18, 0.76), CF(1.54, 0.42, 0) * W(0, 0, -1.1), GRAU, METALL)
		w.n("armR", "q", V(0.76, 0.07, 0.92), CF(1.385, 0.69, 0) * W(0, 0, -0.8), EIS, GLAS)
		Fo.klinge(w, "armL", V(-1.34, 0.96, 0.36), V(-1.86, 1.62, 0.62), V(-0.6, 1, 0), 0.34, 0.3, TIEF, GLAS)
		leuchtet(w.n("armL", "q", V(0.05, 0.46, 1.04), CF(-1.02, 0.94, 0) * W(0.06, 0.1, 0.3) * W(0, 0, 0.35), LICHT, M.Neon), 0.3)
		leuchtet(w.n("armL", "q", V(0.05, 0.05, 1.06), CF(-1.4, 1.09, 0) * W(0.06, 0.1, 0.3) * W(0, 0.14, 0), LICHT, M.Neon), 0.34)
		-- Pelzkragen aus Reif: Zacken rund um den Hals
		for i = -3, 3 do
			if i == 0 then continue end
			local r = i * 0.52
			local o = V(sin(r) * 0.5, 1.0, -cos(r) * 0.42 + 0.08)
			Fo.klinge(w, "brust", o, o + V(sin(r) * 0.34, -0.2, -cos(r) * 0.26), OBEN, 0.2, 0.26, FIRN)
		end
		w.paar(function(s, q)
			local x = V(s, 1, 1)
			Fo.klinge(w, "kopf", V(0.15, 1.1, -0.58 + vor) * x, V(0.2, 0.74, -0.74 + vor) * x, VORN, 0.16, 0.14, FIRN, GLAS) -- Bart
			Fo.klinge(w, "kopf", V(0.06, 1.64, -0.52 + vor) * x, V(0.56, 1.78, -0.36 + vor) * x, OBEN, 0.16, 0.22, EIS, GLAS) -- Braue
			w.n("brust", "q", V(0.5, 0.1, 0.14), CF(0.4 * s, 0.46, -0.56) * W(0.2, -0.3 * s, 0.26 * s), FIRN, GLAS) -- Bruchkante der Brustplatte
			w.n("brust", "q", V(0.56, 0.2, 0.18), CF(0.36 * s, 0.98, -0.4) * W(0.5, -0.3 * s, 0.1 * s), GRAU, METALL)
			w.n("fuss" .. q, "q", V(0.62, 0.1, 0.56), CF(0.37 * s, -1.92, -0.2) * W(0.3, 0, 0), EIS, GLAS)
			for i = -1, 1 do Fo.klinge(w, "fuss" .. q, V(0.37 + 0.18 * i, -2.12, -0.6) * x, V(0.37 + 0.2 * i, -2.32, -0.98 - 0.06 * (1 - i * i)) * x, OBEN, 0.24, 0.13, if i == 0 then FIRN else EIS, GLAS) end
			w.n("schiene" .. q, "w", V(0.34, 0.4, 0.2), CF(0.38 * s, -1.56, -0.42) * W(0, 0, PI), GRAU, METALL) -- zweite Lage am Schienbein
			Fo.klinge(w, "schenkel" .. q, V(0.56, -0.86, -0.3) * x, V(0.6, -1.34, -0.3) * x, VORN, 0.2, 0.3, EIS, GLAS)
			leuchtet(w.n("schiene" .. q, "q", V(0.05, 0.5, 0.05), CF(0.58 * s, -1.66, -0.36) * W(-0.12, 0, 0.1 * s), LICHT, M.Neon), 0.55)
			w.n("huefte", "q", V(0.12, 0.34, 0.44), CF(0.68 * s, -0.74, 0.02) * W(0, 0, 0.36 * s), EIS, GLAS)
		end)
		Fo.klinge(w, "handL", V(-1.3, 0.14, 0.06), V(-1.62, 0.5, 0.34), OBEN, 0.3, 0.24, FIRN, GLAS)
		Fo.klinge(w, "handL", V(-1.28, 0.1, -0.24), V(-1.6, 0.4, -0.12), OBEN, 0.26, 0.2, EIS, GLAS)
		w.n("handR", "q", V(0.52, 0.46, 0.1), Fo.unterarm(1, 0.66) * CF(0.02, 0.04, 0), EIS, GLAS)
	end
	-- ---------- Splitter, die neben den Schultern schweben ----------
	local splitter: { { any } } = {}
	if hoch then
		for i, o in { V(-1.5, 2.5, 0.6), V(1.62, 2.66, 0.62), V(-2.1, 2.2, 0.7), V(2.0, 2.04, 0.66) } do
			table.insert(splitter, { w.zn("brust", "w", V(0.16, 0.34 - 0.04 * i, 0.24), if i % 2 == 0 then FIRN else EIS, GLAS), o, i * 1.7 })
		end
	end
	local function krachen(t: number): number return welle(t, 8, 0.16, 2.6) end
	w.immer(function(t)
		local auf = krachen(t)
		for _, e in wand do stellen(w, e[1], CF((e[2] :: Vector3) * (auf * 1.5 + 0.1 * sin(t * 1.3 + (e[2] :: Vector3).X * 9)))) end
		for _, e in splitter do
			local o = e[2] :: Vector3
			w.stell(e[1], CF(o + V(o.X * 0.16 * auf, sin(t * 1.1 + e[3]) * 0.1 + auf * 0.24, 0)) * W(t * 0.5 + e[3], e[3] + t * 0.3, 0.4))
		end
		for _, e in glut do
			local p, hell = e[1], max(auf, (e[3] :: number) + 0.3 + 0.3 * sin(t * 1.5 - (e[2] :: number) * 6))
			p.Color = if w.team then LICHT:Lerp(WEISS, auf * 0.5) else C(24, 120, 190):Lerp(C(96, 236, 255), min(1, hell * 1.3)):Lerp(WEISS, max(0, hell - 0.6) * 1.4)
		end
	end)
	w.teilchen("quadrat", FIRN, LICHT, 9, { fall = true })
	w.leuchten(C(90, 220, 255), 1.1)
	w.schweif(C(190, 240, 255), C(40, 120, 190))
end

-- ---------- Tiefseetitan (mythisch, März) ----------
-- Ein Riese vom Meeresgrund: runder Taucherpanzer aus petrolblauem Stahl mit Reifen aus alter Bronze, der Kopf ein hoher Krakenmantel mit Leuchtflecken, darunter
-- ein Bart aus Fangarmen. Auf den Schultern gerippte Muscheln, aus dem Rücken kommen vier lange Fangarme mit leuchtenden Saugnäpfen.
-- Das Leuchten wandert vom Herzen bis in die Spitzen. Alle neun Sekunden strecken sich die Fangarme, und alles leuchtet auf einmal.
BAU["Tiefseetitan"] = function(w: Bauer)
	local hoch, mittel = w.stufe >= 3, w.stufe >= 2
	local PETROL, NACHT = w.frei(C(18, 84, 104), -0.12), w.frei(C(9, 27, 42), -0.72)
	local BRONZE, ALTGOLD = w.frei(C(160, 102, 52), 0.1), w.frei(C(216, 156, 84), 0.4)
	local HAUT, HELLHAUT = w.frei(C(66, 40, 104), -0.4), w.frei(C(138, 84, 176), 0.06)
	local LICHT = w.frei(C(64, 255, 214), 0.5)
	local METALL, WEICH = M.Metal, M.SmoothPlastic
	local glut: Glut = {}
	local function leuchtet(p: any, versatz: number) if p then table.insert(glut, { p, versatz, 0 }) end end
	w.weg({ "Antenne", "Antennenkugel", "Ohrlicht", "Schulterlicht", "Ohrfinne", "Helmkamm" })

	-- ---------- Leib: rund wie ein Taucherpanzer ----------
	local vor = if w.hut then -0.12 else 0
	if not w.hut then
		w.setze("Kuppel", { form = "e", g = V(1.16, 1.2, 1.2), farbe = HAUT, mat = WEICH })
	end
	w.setze("Stirn", { form = "z", g = V(0.16, 1.1, 1.06), cf = CF(0, 1.66, -0.06 + vor * 0.4) * W(0.12, 0, 0) * Fo.STEHT, farbe = BRONZE, mat = METALL }) -- Reif um die Stirn
	w.setze("Gesicht", { form = "e", g = V(0.94, 0.5, 0.5), cf = CF(0, 1.42, -0.34 + vor), farbe = C(4, 14, 20) })
	Fo.augen(w, "e", V(0.34, 0.24, 0.14), 0.25, 1.43, -0.55, 0.42)
	w.setze("Wange", function(s) return { form = "e", g = V(0.34, 0.52, 0.56), cf = CF(0.46 * s, 1.18, -0.26) * W(0.3, 0, 0.3 * s), farbe = PETROL, mat = METALL } end)
	w.setze("Kinn", { form = "e", g = V(0.62, 0.36, 0.44), cf = CF(0, 1.1, -0.44), farbe = HAUT, mat = WEICH })
	w.setze("Ohr", function(s) return { form = "z", g = V(0.2, 0.42, 0.42), cf = CF(0.55 * s, 1.46, 0.02), farbe = BRONZE, mat = METALL } end)
	w.setze("Bauch", { form = "e", g = V(1.66, 1.5, 1.24), farbe = PETROL, mat = METALL })
	w.setze("Kragen", { form = "z", g = V(0.2, 1.24, 1.16), cf = CF(0, 0.99, 0.04) * Fo.STEHT, farbe = BRONZE, mat = METALL })
	w.setze("Hals", { form = "z", g = V(0.4, 0.8, 0.8), farbe = NACHT })
	w.setze("Lampenring", { form = "z", g = V(0.14, 0.66, 0.66), cf = CF(0, 0.42, -0.62) * Fo.VORN, farbe = BRONZE, mat = METALL })
	w.setze("Brustlicht", { form = "k", g = V(0.42, 0.42, 0.28), cf = CF(0, 0.42, -0.7) })
	w.setze("Brustplatte", { form = "z", g = V(0.1, 0.84, 0.84), cf = CF(0, 0.42, -0.57) * Fo.VORN, farbe = NACHT })
	w.paar(function(s, q)
		w.setze("Brust" .. q, { form = "e", g = V(0.62, 0.66, 0.3), cf = CF(0.48 * s, 0.68, -0.42) * W(0.2, -0.5 * s, 0.3 * s), farbe = PETROL, mat = METALL })
		w.setze("Schenkel" .. q, { form = "e", g = V(0.56, 0.62, 0.4), cf = CF(0.43 * s, -1.0, -0.14) * W(0, 0, 0.12 * s), farbe = PETROL, mat = METALL })
		w.setze("Schiene" .. q, { form = "z", g = V(0.56, 0.6, 0.6), cf = CF(0.37 * s, -1.74, 0) * Fo.STEHT, farbe = PETROL, mat = METALL })
		w.setze("Oberschenkel" .. q, { form = "z", g = V(0.66, 0.5, 0.5), farbe = NACHT })
		w.setze("Schienbein" .. q, { form = "z", g = V(0.58, 0.44, 0.44), farbe = NACHT })
		w.setze("Unterarm" .. q, { form = "z", g = V(0.8, 0.4, 0.4), farbe = NACHT })
		w.setze("Faust" .. q, { form = "k", g = V(0.5, 0.5, 0.5), farbe = NACHT })
		w.setze("Stiefel" .. q, { form = "e", g = V(0.7, 0.6, 1.1), farbe = NACHT })
		w.setze("Armschiene" .. q, { form = "z", g = V(0.52, 0.56, 0.56), cf = Fo.unterarm(s, 0.34) * Fo.VORN, farbe = PETROL, mat = METALL })
		w.setze("Panzer" .. q, { form = "e", g = V(1.0, 0.74, 1.08), cf = CF(1.16 * s, 0.94, 0) * W(0, 0, -0.5 * s), farbe = PETROL, mat = METALL })
	end)
	w.setze("Taille", { form = "z", g = V(0.72, 0.8, 0.72), farbe = NACHT })
	local nr = 0
	w.setze("Balg", function()
		nr += 1
		return { form = "z", g = V(0.16, 1.14 - 0.14 * nr, 0.98 - 0.12 * nr), cf = CF(0, 0.0 - 0.18 * nr, 0) * Fo.STEHT, farbe = if nr == 1 then BRONZE else PETROL, mat = METALL }
	end)
	nr = 0
	w.setze("Rippe", function(s)
		nr += 1
		local y = 0.3 - 0.26 * ((nr - 1) % 2)
		return { form = "z", g = V(0.08, 0.3, 0.3), cf = CF(0.79 * s, y, -0.02), farbe = BRONZE, mat = METALL }
	end)
	w.setze("Ader", function(s) return { form = "e", g = V(0.11, 0.11, 0.09), cf = CF(0.5 * s, 0.12, -0.52) } end)
	w.setze("Tornister", { form = "e", g = V(1.24, 1.3, 0.8), cf = CF(0, 0.54, 0.48), farbe = NACHT })
	w.setze("Tornisterdeckel", { form = "z", g = V(0.14, 0.72, 0.72), cf = CF(0, 0.56, 0.84) * Fo.VORN, farbe = BRONZE, mat = METALL })
	w.setze("Rueckenlicht", { form = "k", g = V(0.44, 0.44, 0.24), cf = CF(0, 0.56, 0.9) })
	w.setze("Kugelgelenk", { form = "k", g = V(0.52, 0.52, 0.52), farbe = NACHT })
	w.setze("Oberarm", { form = "z", g = V(0.7, 0.42, 0.42), farbe = HAUT, mat = WEICH })
	w.setze("Ellbogen", { form = "k", g = V(0.46, 0.46, 0.46), farbe = BRONZE, mat = METALL })
	w.setze("Handgelenk", { form = "z", g = V(0.08, 0.5, 0.5) })
	w.setze("Becken", { form = "e", g = V(1.1, 0.56, 0.74), farbe = NACHT })
	w.setze("Guertelring", { form = "z", g = V(0.22, 1.02, 0.9), farbe = BRONZE, mat = METALL })
	w.setze("Guertelstreifen", { form = "z", g = V(0.06, 1.06, 0.94) })
	w.setze("Schnalle", { form = "z", g = V(0.14, 0.36, 0.36), cf = CF(0, -0.56, -0.46) * Fo.VORN, farbe = ALTGOLD, mat = METALL })
	w.setze("Schurz", { form = "e", g = V(0.44, 0.7, 0.16), cf = CF(0, -0.96, -0.36) * W(0.1, 0, 0), farbe = PETROL, mat = METALL })
	w.setze("Knieplatte", function(s) return { form = "k", g = V(0.46, 0.46, 0.4), cf = CF(0.37 * s, -1.36, -0.16), farbe = BRONZE, mat = METALL } end)
	w.setze("Stiefelkappe", function(s) return { form = "e", g = V(0.72, 0.5, 0.76), cf = CF(0.37 * s, -2.08, -0.38), farbe = PETROL, mat = METALL } end)
	w.setze("Sohle", function(s) return { form = "z", g = V(0.07, 0.72, 0.9), cf = CF(0.37 * s, -2.3, -0.08) * Fo.STEHT } end)
	w.setze("Kolben", function(s) return { form = "z", g = V(0.5, 0.18, 0.18), cf = CF(0.37 * s, -1.7, 0.34) * Fo.STEHT, farbe = BRONZE, mat = METALL } end)
	w.setze("Finger", { form = "e", g = V(0.4, 0.24, 0.3), farbe = NACHT })
	w.weg({ "Auspuff", "Auspuffglut", "Duese", "Duesenglut" })
	grundglut(w, glut, { Brustlicht = 0, Ader = 0.12, AugeL = 0.1, AugeR = 0.1, Rueckenlicht = 0.1, Guertelstreifen = 0.3, Handgelenk = 0.5, Beinlicht = 0.6, Sohle = 0.8 }, { Brustlicht = true, AugeL = true, AugeR = true })

	local function strecken(t: number): number return welle(t, 9, 0.7, 2.2) end
	-- ---------- Fangarme ----------
	-- Jeder Arm ist eine Reihe von Eiern, die ineinanderstecken. wurzel = Anfang und Richtung (+y zeigt zur Spitze), biegung = Winkel je Glied nach innen
	local arme: { { any } } = {}
	local function fangarm(glied: string, s: number, wurzel: CFrame, zahl: number, lang: number, dick: number, biegung: { number }, versatz: number, napf: number, regung: number, hellab: number)
		local stuecke, naepfe = {}, {}
		for i = 1, zahl do
			local f = (i - 1) / zahl
			local d = dick * (1 - 0.72 * f)
			table.insert(stuecke, w.zn(glied, "e", V(d, lang * 1.55, d), HAUT:Lerp(HELLHAUT, hellab + (1 - hellab) * f), WEICH) or false)
		end
		for i = 1, napf do -- Saugnäpfe innen auf den hinteren Gliedern
			local an = zahl - napf + i
			local d = dick * (1 - 0.72 * (an - 1) / zahl)
			local z = w.zn(glied, "k", V(d * 0.7, d * 1.0, d * 0.7), LICHT, M.Neon)
			if z then
				naepfe[an] = { z, d * 0.34 }
				leuchtet(z.teil, 0.25 + 0.7 * an / zahl)
			end
		end
		table.insert(arme, { stuecke, naepfe, s, wurzel, lang, biegung, versatz, regung })
	end
	local function reihe(zahl: number, a: number, b: number): { number } -- Biegung je Glied, von a nach b anwachsend
		local l = {}
		for i = 1, zahl do l[i] = a + (b - a) * (i - 1) / max(1, zahl - 1) end
		return l
	end
	local n = if hoch then 6 elseif mittel then 5 else 4
	w.paar(function(s)
		-- oben: hinaus, hoch und mit der Spitze wieder herein
		fangarm("brust", s, CF(0.4 * s, 0.82, 0.78) * W(0.3, 0, -1.25 * s), n, 3.3 / n, 0.5, reihe(n, 0.5 / n, 3.9 / n), if s < 0 then 0 else 1.9, if hoch then 3 elseif mittel then 1 else 0, 1, 0)
		-- unten: hinaus, hinab und mit der Spitze nach außen hoch (auf „Niedrig“ nur die oberen)
		if mittel then fangarm("brust", s, CF(0.42 * s, 0.24, 0.76) * W(0.26, 0, -1.75 * s), n, 2.7 / n, 0.44, reihe(n, -1.0 / n, 5.0 / n), if s < 0 then 3.1 else 4.6, if hoch then 2 else 1, 1, 0) end
	end)
	-- Bart
	if mittel then
		w.paar(function(s)
			fangarm("kopf", s, CF(0.13 * s, 1.08, -0.6 + vor) * W(-0.24, 0, PI - 0.1 * s), if hoch then 3 else 1, if hoch then 0.27 else 0.6, 0.25, reihe(3, 0.1, 0.5), 1 + s, 0, 0.7, 0.5)
			if hoch then fangarm("kopf", s, CF(0.34 * s, 1.1, -0.5 + vor) * W(-0.3, 0, PI - 0.5 * s), 3, 0.3, 0.25, reihe(3, -0.1, -0.5), 2.4 + s, 0, 0.7, 0.35) end
		end)
	else
		w.paar(function(s) w.n("kopf", "e", V(0.2, 0.56, 0.2), CF(0.15 * s, 0.9, -0.66 + vor) * W(0.2, 0, 0.16 * s), HELLHAUT) end)
	end
	w.immer(function(t, v)
		local auf = strecken(t)
		for _, e in arme do
			local stuecke, naepfe, s, lang, biegung, ab = e[1], e[2], e[3] :: number, e[5] :: number, e[6], e[7] :: number
			local kraft = (e[8] :: number) * (1 - 0.34 * auf)
			local cf = (e[4] :: CFrame)
			local weh = min(0.1, v * 0.006)
			for i, z in stuecke do
				local a = t * 1.5 - i * 0.75 + ab
				cf = cf * W(sin(a) * 0.1 + weh, 0, (biegung[i] * kraft + cos(a * 0.8) * 0.07) * s)
				local hoeh = cf.UpVector * (lang / 2)
				if z then w.stell(z, cf + hoeh) end
				local napf = naepfe[i]
				if napf then w.stell(napf[1], cf + hoeh - cf.RightVector * ((napf[2] :: number) * s)) end
				cf = cf + hoeh * 2
			end
		end
	end)

	-- ---------- Kopf, Schultern, Beschläge ----------
	if mittel then
		if not w.hut then
			w.n("kopf", "e", V(1.2, 1.62, 1.28), CF(0, 2.0, 0.26) * W(0.46, 0, 0), HAUT, WEICH)
			w.n("kopf", "e", V(0.8, 1.2, 0.84), CF(0, 2.42, 0.66) * W(0.86, 0, 0), HAUT, WEICH)
		end
		w.paar(function(s, q)
			w.n("arm" .. q, "z", V(0.1, 0.96, 1.16), CF(1.3 * s, 0.86, 0) * W(0, 0, -0.5 * s), BRONZE, METALL) -- Reif der Muschel
			w.n("arm" .. q, "e", V(0.66, 0.58, 0.9), CF(1.44 * s, 0.56, 0) * W(0, 0, -0.9 * s), NACHT, METALL)
			if not w.hut then leuchtet(w.n("kopf", "e", V(0.12, 0.2, 0.2), CF(0.585 * s, 1.98, 0.12) * W(0.4, 0, 0.1 * s), LICHT, M.Neon), 0.2) end
		end)
	end
	if hoch then
		if not w.hut then
			w.paar(function(s)
				leuchtet(w.n("kopf", "e", V(0.1, 0.16, 0.16), CF(0.5 * s, 2.34, 0.2) * W(0.5, 0, 0.45 * s), LICHT, M.Neon), 0.32)
				leuchtet(w.n("kopf", "e", V(0.16, 0.12, 0.08), CF(0.2 * s, 2.13, -0.38) * W(-0.5, 0, 0), LICHT, M.Neon), 0.26)
				w.n("kopf", "e", V(0.44, 0.17, 0.26), CF(0.27 * s, 1.59, -0.57) * W(0, 0, 0.42 * s), HAUT, WEICH) -- Brauen
			end)
		end
		w.paar(function(s, q)
			-- Rippen der Muschel laufen über die Schulter
			for i = -1, 1 do w.n("arm" .. q, "e", V(0.96, 0.2, 0.16), CF(1.19 * s, 1.16 - 0.06 * i * i, 0.3 * i) * W(0.5 * i, 0, -0.5 * s), if i == 0 then ALTGOLD else BRONZE, METALL) end
			leuchtet(w.n("arm" .. q, "k", V(0.18, 0.18, 0.18), CF(1.62 * s, 0.66, -0.3), LICHT, M.Neon), 0.45)
			w.n("hand" .. q, "z", V(0.1, 0.64, 0.64), Fo.unterarm(s, 0.1) * Fo.VORN, BRONZE, METALL)
			w.n("schiene" .. q, "z", V(0.1, 0.68, 0.68), CF(0.37 * s, -1.98, 0) * Fo.STEHT, BRONZE, METALL)
			leuchtet(w.n("schiene" .. q, "k", V(0.16, 0.16, 0.12), CF(0.37 * s, -1.7, -0.29), LICHT, M.Neon), 0.7)
			w.n("brust", "z", V(0.1, 0.13, 0.13), CF(0.25 * s, 0.67, -0.66) * Fo.VORN, ALTGOLD, METALL) -- Schrauben am Bullauge
			w.n("brust", "z", V(0.1, 0.13, 0.13), CF(0.25 * s, 0.17, -0.66) * Fo.VORN, ALTGOLD, METALL)
			w.n("huefte", "e", V(0.24, 0.56, 0.62), CF(0.62 * s, -0.86, 0) * W(0, 0, 0.3 * s), PETROL, METALL) -- Hüftschale
		end)
	end
	w.immer(function(t)
		local auf = strecken(t)
		for _, e in glut do
			local x = 0.5 + 0.5 * sin((t * 0.42 - (e[2] :: number)) * 2 * PI)
			local hell = max(auf, x * x)
			e[1].Color = if w.team then LICHT:Lerp(SCHWARZ, 0.35 * (1 - hell)):Lerp(WEISS, auf * 0.4) else C(20, 110, 190):Lerp(C(64, 255, 214), min(1, 0.25 + hell)):Lerp(WEISS, max(0, hell - 0.7) * 1.2)
		end
	end)
	w.teilchen("rauch", C(120, 255, 230), C(20, 90, 140), 6)
	w.leuchten(C(50, 240, 210), 1.2)
	w.schweif(C(110, 255, 225), C(60, 30, 130))
end

-- ---------- Skorpionfürst (mythisch, April) ----------
-- Geschmiedet aus schwarzem Stahl: flacher, breiter Helm mit sechs Augen und Kieferzangen, geschichtete Rückenschilde und zwei große Scheren auf eigenen Armen.
-- Der Schwanz steigt hinter dem Rücken auf und hängt mit seinem giftgelben Stachel über dem Kopf. Zwischen den Schilden glüht das Gift und steigt bis in den Stachel.
-- Alle sieben Sekunden spannt sich der Schwanz und sticht zu, dazu schnappen die Scheren.
BAU["Skorpionfürst"] = function(w: Bauer)
	local hoch, mittel = w.stufe >= 3, w.stufe >= 2
	local STAHL, TIEF = w.frei(C(42, 45, 58), -0.3), w.frei(C(15, 16, 21), -0.78)
	local KANTE, MESSER = w.frei(C(98, 104, 124), 0.06), w.frei(C(186, 192, 208), 0.4)
	local GIFT = w.frei(C(196, 255, 40), 0.5)
	local METALL = M.Metal
	local glut: Glut = {}
	local function leuchtet(p: any, versatz: number) if p then table.insert(glut, { p, versatz, 0 }) end end
	w.weg({ "Antenne", "Antennenkugel", "Ohrlicht", "Schulterlicht", "Auspuff", "Auspuffglut" })

	-- ---------- Leib ----------
	local vor = if w.hut then -0.12 else 0
	if not w.hut then
		w.setze("Kuppel", { form = "q", g = V(1.06, 0.72, 0.92), farbe = STAHL, mat = METALL })
		w.setze("Helmkamm", { form = "w", g = V(1.0, 0.34, 1.3), cf = CF(0, 1.88, -0.1), farbe = STAHL, mat = METALL }) -- flacher Schild über der Stirn
		w.setze("Ohrfinne", function(s) return Fo.alsKlinge(s, V(0.5, 1.7, 0.1), V(1.0, 1.94, 0.62), OBEN, 0.3, 0.2, KANTE, nil, METALL) end)
	else
		w.weg({ "Helmkamm", "Ohrfinne" })
	end
	w.setze("Gesicht", { form = "q", g = V(0.94, 0.3, 0.3), cf = CF(0, 1.44, -0.4 + vor), farbe = C(8, 8, 10) })
	Fo.augen(w, "q", V(0.3, 0.12, 0.1), 0.23, 1.42, -0.57, 0.32)
	w.setze("Stirn", { form = "w", g = V(0.5, 0.16, 0.6), cf = CF(0, 1.68, -0.44 + vor), farbe = STAHL, mat = METALL })
	w.setze("Wange", function(s) return Fo.alsKlinge(s, V(0.5, 1.24, -0.16), V(0.16, 1.02, -0.9), V(1, 0, -0.3), 0.34, 0.2, KANTE, nil, METALL) end) -- Kieferzangen
	w.setze("Kinn", { form = "q", g = V(0.5, 0.24, 0.4), cf = CF(0, 1.14, -0.42), farbe = TIEF })
	w.setze("Ohr", function(s) return { form = "q", g = V(0.2, 0.44, 0.5), cf = CF(0.56 * s, 1.36, 0.02) * W(0.3, 0, 0), farbe = TIEF } end)
	w.setze("Bauch", { form = "q", g = V(1.28, 1.12, 0.84), farbe = TIEF })
	w.setze("Kragen", { form = "q", g = V(0.24, 1.16, 0.94), cf = CF(0, 0.98, 0.04) * Fo.STEHT, farbe = STAHL, mat = METALL })
	w.setze("Hals", { form = "q", g = V(0.4, 0.56, 0.58), farbe = TIEF })
	w.paar(function(s, q)
		w.setze("Brust" .. q, Fo.alsKlinge(s, V(0.68, 0.94, -0.38), V(0.08, 0.2, -0.66), V(0.6, -0.8, 0), 0.62, 0.2, STAHL, nil, METALL))
		w.setze("Schenkel" .. q, Fo.alsKlinge(s, V(0.44, -0.78, -0.24), V(0.42, -1.36, -0.4), V(1, 0, 0), 0.5, 0.2, STAHL, nil, METALL))
		w.setze("Schiene" .. q, Fo.alsKlinge(s, V(0.37, -1.4, -0.24), V(0.37, -2.04, -0.34), VORN, 0.44, 0.46, STAHL, nil, METALL))
		w.setze("Oberschenkel" .. q, { form = "q", g = V(0.66, 0.42, 0.48), farbe = TIEF })
		w.setze("Schienbein" .. q, { form = "q", g = V(0.58, 0.34, 0.36), farbe = TIEF })
		w.setze("Unterarm" .. q, { form = "q", g = V(0.8, 0.32, 0.32), farbe = TIEF })
		w.setze("Faust" .. q, { form = "q", g = V(0.4, 0.38, 0.4), farbe = TIEF })
		w.setze("Stiefel" .. q, { form = "q", g = V(0.5, 0.36, 0.86), farbe = TIEF })
		w.setze("Armschiene" .. q, { form = "w", g = V(0.5, 0.44, 0.7), cf = Fo.unterarm(s, 0.3) * CF(0, 0.08, 0), farbe = STAHL, mat = METALL })
		w.setze("Panzer" .. q, { form = "w", g = V(0.94, 0.3, 0.94), cf = CF(1.14 * s, 1.02, 0) * W(0, -PI / 2 * s, 0) * W(0.2, 0, 0), farbe = STAHL, mat = METALL })
	end)
	w.setze("Lampenring", { form = "q", g = V(0.12, 0.46, 0.46), cf = CF(0, 0.44, -0.62) * Fo.VORN * W(PI / 4, 0, 0), farbe = KANTE, mat = METALL })
	w.setze("Brustlicht", { form = "q", g = V(0.14, 0.3, 0.3), cf = CF(0, 0.44, -0.68) * Fo.VORN * W(PI / 4, 0, 0) })
	w.setze("Brustplatte", { form = "w", g = V(0.66, 0.34, 0.22), cf = CF(0, 0.06, -0.46) * W(0, 0, PI), farbe = STAHL, mat = METALL })
	w.setze("Taille", { form = "q", g = V(0.72, 0.6, 0.56), farbe = TIEF })
	local nr = 0
	w.setze("Balg", function()
		nr += 1
		return { form = "w", g = V(0.98 - 0.14 * nr, 0.22, 0.86 - 0.08 * nr), cf = CF(0, 0.02 - 0.2 * nr, -0.02) * W(0, 0, PI), farbe = STAHL, mat = METALL }
	end)
	nr = 0
	w.setze("Rippe", function(s)
		nr += 1
		local i = (nr - 1) % 2
		return Fo.alsKlinge(s, V(0.56 - 0.06 * i, 0.34 - 0.28 * i, 0.1), V(0.86 - 0.1 * i, 0.2 - 0.28 * i, -0.42), OBEN, 0.2, 0.2, KANTE, nil, METALL)
	end)
	w.setze("Ader", function(s) return { g = V(0.06, 0.44, 0.05), cf = CF(0.27 * s, 0.1, -0.58) * W(0, 0, -0.5 * s) } end)
	w.setze("Tornister", { g = V(1.02, 0.5, 0.42), cf = CF(0, 0.82, 0.56) * W(-0.3, 0, 0), farbe = STAHL, mat = METALL })
	w.setze("Tornisterdeckel", { form = "q", g = V(0.84, 0.44, 0.34), cf = CF(0, 0.4, 0.62) * W(-0.15, 0, 0), farbe = KANTE, mat = METALL })
	w.setze("Rueckenlicht", { g = V(0.66, 0.07, 0.3), cf = CF(0, 0.61, 0.68) })
	w.setze("Duese", function(s) return Fo.alsKlinge(s, V(0.3, 0.06, 0.5), V(0.62, -0.5, 0.86), V(1, 0, 0), 0.3, 0.16, STAHL, nil, METALL) end)
	w.weg({ "Duesenglut" })
	w.setze("Kugelgelenk", { form = "q", g = V(0.4, 0.4, 0.4), farbe = TIEF })
	w.setze("Oberarm", { form = "q", g = V(0.7, 0.3, 0.32), farbe = TIEF })
	w.setze("Ellbogen", { form = "q", g = V(0.36, 0.36, 0.36), farbe = STAHL, mat = METALL })
	w.setze("Handgelenk", { form = "q", g = V(0.08, 0.38, 0.38) })
	w.setze("Becken", { form = "q", g = V(0.9, 0.36, 0.5), farbe = TIEF })
	w.setze("Guertelring", { form = "q", g = V(0.22, 0.92, 0.74), farbe = STAHL, mat = METALL })
	w.setze("Guertelstreifen", { form = "q", g = V(0.05, 0.96, 0.78) })
	w.setze("Schnalle", { form = "w", g = V(0.34, 0.34, 0.14), cf = CF(0, -0.58, -0.42) * W(0, 0, PI), farbe = KANTE, mat = METALL })
	w.setze("Schurz", Fo.alsKlinge(1, V(0, -0.7, -0.32), V(0, -1.38, -0.38), VORN, 0.14, 0.36, STAHL, nil, METALL))
	w.setze("Knieplatte", function(s) return Fo.alsKlinge(s, V(0.37, -1.44, -0.16), V(0.4, -0.98, -0.62), VORN, 0.36, 0.32, KANTE, nil, METALL) end)
	w.setze("Stiefelkappe", function(s) return Fo.alsKlinge(s, V(0.37, -2.12, -0.3), V(0.37, -2.28, -1.06), OBEN, 0.4, 0.44, STAHL, nil, METALL) end)
	w.setze("Sohle", function(s) return { g = V(0.44, 0.06, 0.78), cf = CF(0.37 * s, -2.29, -0.06) } end)
	w.setze("Kolben", function(s) return Fo.alsKlinge(s, V(0.37, -1.6, 0.14), V(0.42, -2.0, 0.62), HINTEN, 0.34, 0.16, KANTE, nil, METALL) end)
	w.setze("Finger", { g = V(0.34, 0.2, 0.28), farbe = TIEF })
	grundglut(w, glut, { Brustlicht = 0, Ader = 0.05, AugeL = 0.05, AugeR = 0.05, Rueckenlicht = 0.1, Guertelstreifen = 0.2, Handgelenk = 0.4, Beinlicht = 0.5, Sohle = 0.6 }, { Brustlicht = true, AugeL = true, AugeR = true })

	-- Zustechen: kurz ausholen, zuschlagen, langsam zurück. Gibt −1 (gespannt) bis 1 (gestochen)
	local function stich(t: number): number
		local x = t % 7
		if x < 0.5 then return -x / 0.5 elseif x < 0.66 then return -1 + (x - 0.5) / 0.16 * 2 elseif x < 1.9 then return 1 - (x - 0.66) / 1.24 end
		return 0
	end
	-- ---------- Schwanz ----------
	-- Winkel je Glied gegen die Senkrechte (1,57 = nach hinten, 0 = hoch, −1,57 = nach vorn) und Länge
	local seit = if w.hut then 0.42 else 0 -- mit Hut hängt er seitlich daran vorbei
	local WINKEL = if hoch then { 1.3, 0.86, 0.36, -0.02, -0.4, -0.86, -1.36 } elseif mittel then { 1.1, 0.2, -0.46, -1.2 } else { 0.7, -0.5 }
	if w.hut then WINKEL = if hoch then { 1.15, 0.74, 0.3, 0.06, -0.02, -0.2, -0.5 } elseif mittel then { 1.1, 0.2, -0.2, -0.6 } else { 0.7, -0.2 } end -- und bleibt hinter ihm
	local LAENGE = if hoch then { 0.56, 0.62, 0.68, 0.7, 0.68, 0.6, 0.5 } elseif mittel then { 1.05, 1.25, 1.15, 0.8 } else { 2.3, 1.9 }
	local zahl = #WINKEL
	local glieder: { { any } } = {}
	for i = 1, zahl do
		local d, lang = 0.6 - 0.26 * (i - 1) / zahl, LAENGE[i]
		local kern = w.zn("brust", "q", V(d * 0.62, lang + 0.1, d * 0.62), TIEF, METALL)
		-- Schild auf dem Rücken des Gliedes: ein Keil, der nach hinten absteht
		local schild = if mittel then w.zn("brust", "w", V(d * 1.16, d * 0.62, lang * 0.94), if i % 2 == 0 then KANTE else STAHL, METALL) else nil
		local licht = if hoch and i >= 2 and i <= 7 then w.zn("brust", "q", V(d * 0.9, 0.07, d * 0.72), GIFT, M.Neon) else nil
		if licht then leuchtet(licht.teil, 0.12 * i) end
		table.insert(glieder, { kern or false, schild or false, licht or false, lang, CF(0, 0, d * 0.34) * W(PI / 2, 0, 0) * W(0, PI, 0) })
	end
	local stachel: { { any } } = {}
	do
		local blase = w.zn("brust", "q", V(0.4, 0.5, 0.44), if mittel then KANTE else GIFT, if mittel then METALL else M.Neon)
		table.insert(stachel, { blase, CF(0, 0.22, 0) * W(0, PI / 4, 0) })
		for _, s in { -1, 1 } do
			if not mittel and s > 0 then continue end
			local g, cf = Fo.klingeLage(V(0.07 * (if mittel then s else 0), 0.42, 0), V(0, 1.1, -0.34), V(s, 0, 0), if mittel then 0.15 else 0.3, if mittel then 0.3 else 0.24)
			local z = w.zn("brust", "w", g, GIFT, M.Neon)
			table.insert(stachel, { z, cf })
			if z then leuchtet(z.teil, 1) end
		end
		if hoch then
			for _, s in { -1, 1 } do
				local g, cf = Fo.klingeLage(V(0.18 * s, 0.1, 0), V(0.34 * s, 0.56, -0.12), V(s, 0, 0), 0.2, 0.2)
				table.insert(stachel, { w.zn("brust", "w", g, STAHL, METALL), cf })
			end
		end
	end
	w.immer(function(t, v)
		local st = stich(t)
		local ort = V(0, 0.0, 0.62)
		local leg = min(0.12, v * 0.006)
		for i, e in glieder do
			local f = i / zahl
			local winkel = WINKEL[i] + sin(t * 1.4 - f * 2.4) * 0.07 * f - st * (if st > 0 then 0.3 else 0.24) * f + leg
			local dreh = W(0, 0, -seit * f - sin(t * 0.9 - f * 1.6) * 0.12 * f) * W(winkel, 0, 0)
			local hoeh = dreh.UpVector * ((e[4] :: number) / 2)
			local mitte = dreh + (ort + hoeh)
			if e[1] then w.stell(e[1], mitte) end
			if e[2] then w.stell(e[2], mitte * e[5]) end
			if e[3] then w.stell(e[3], dreh + ort) end
			ort += hoeh * 2
			if i == zahl then
				local ende = dreh * W(-0.55 - max(0, st) * 0.2, 0, 0) + ort
				for _, x in stachel do w.stell(x[1], ende * x[2]) end
			end
		end
	end)

	-- ---------- Scheren auf eigenen Armen ----------
	local ACHSE, ELLE, HAND = V(0.52, 0.84, 0.62), V(1.5, 0.9, 0.98), V(1.72, 1.74, 0.8)
	local finger: { { any } } = {}
	w.paar(function(s, q)
		local x = V(s, 1, 1)
		local gross = if s > 0 then 1.12 else 1 -- die rechte ist größer
		if mittel then
			local g, cf = balken(ACHSE * x, ELLE * x, 0.26, 0.26, Fo.RAUTE)
			w.n("brust", "q", g, cf, TIEF, METALL)
			g, cf = balken(ELLE * x, HAND * x, 0.3, 0.3, Fo.RAUTE)
			w.n("brust", "q", g, cf, STAHL, METALL)
		else
			local g, cf = balken(ACHSE * x, (HAND + V(-0.02, 0.3, -0.16)) * x, 0.3, 0.3, Fo.RAUTE)
			w.n("brust", "q", g, cf, STAHL, METALL)
		end
		-- Hand der Schere: zwei Finger aus Keilen, der innere bewegt sich
		local lage = CFrame.lookAt(HAND * x, (HAND + V(-0.1, 0.9, -0.5)) * x) * W(-PI / 2, 0, 0) -- +y zur Spitze
		local function teil(form: string, groesse: Vector3, cf: CFrame, farbe: Color3, beweglich: boolean?, mat: Enum.Material?): any
			local z = w.zn("brust", form, groesse * gross, farbe, mat or METALL)
			if z then
				cf = cf.Rotation + cf.Position * gross
				table.insert(finger, { z, lage, if beweglich then CF(-0.14 * s, 0.2, 0) * W(0, 0, 0) else nil, if beweglich then CF(0.14 * s, -0.2, 0) * cf else lage * cf, s })
				return z.teil
			end
			return nil
		end
		if mittel then teil("q", V(0.56, 0.5, 0.4), CF(0, 0.16, 0) * W(0, 0, 0.12 * s), STAHL) end
		local g, cf = Fo.klingeLage(V(0.2 * s, 0.34, 0), V(0.02 * s, 1.34, -0.06), V(s, 0, 0), 0.42, 0.3)
		teil("w", g, cf, if hoch then KANTE else STAHL)
		g, cf = Fo.klingeLage(V(-0.18 * s, 0.3, 0), V(-0.12 * s, 1.1, -0.06), V(-s, 0, 0), 0.3, 0.26)
		teil("w", g, cf, if mittel then MESSER else KANTE, true)
		if hoch then
			g, cf = Fo.klingeLage(V(0.3 * s, 0.1, 0), V(0.56 * s, 0.6, 0.06), V(s, 0, 0), 0.24, 0.2)
			teil("w", g, cf, STAHL) -- Dorn außen
			leuchtet(teil("q", V(0.07, 0.42, 0.43), CF(0.02 * s, 0.18, 0) * W(0, 0, 0.3 * s), GIFT, false, M.Neon), 0.7)
			w.n("brust", "q", V(0.42, 0.42, 0.42), CF(ELLE * x) * W(0.5, 0.4 * s, PI / 4), KANTE, METALL) -- Gelenk
			Fo.klinge(w, "brust", ELLE * x, (ELLE + V(0.36, -0.42, 0.24)) * x, V(s, 0, 0), 0.3, 0.2, STAHL, METALL)
		end
	end)
	w.immer(function(t)
		local st = stich(t)
		for _, e in finger do
			if e[3] then
				local zu = if st > 0 then -0.1 else 0.16 + 0.07 * sin(t * 1.7 + (e[5] :: number)) - st * 0.3
				w.stell(e[1], (e[2] :: CFrame) * (e[3] :: CFrame) * W(0, 0, zu * (e[5] :: number)) * (e[4] :: CFrame))
			else
				w.stell(e[1], e[4])
			end
		end
	end)

	-- ---------- Panzer ----------
	if mittel then
		w.paar(function(s, q)
			local x = V(s, 1, 1)
			Fo.klinge(w, "arm" .. q, V(1.3, 0.86, 0) * x, V(1.86, 0.42, 0) * x, OBEN, 0.36, 0.84, KANTE, METALL) -- zweite Schulterlage
			if not w.hut then w.n("kopf", "q", V(0.13, 0.1, 0.08), CF(0.18 * s, 1.63, -0.7) * W(-0.3, 0, 0.3 * s), GIFT, M.Neon) end
		end)
	end
	if hoch then
		if not w.hut then Fo.klinge(w, "kopf", V(0, 1.94, 0.3), V(0, 1.66, -0.98), OBEN, 0.34, 0.2, KANTE, METALL) end -- Grat auf dem Helm
		w.paar(function(s, q)
			local x = V(s, 1, 1)
			if not w.hut then Fo.klinge(w, "kopf", V(0.12, 1.74, -0.62) * x, V(0.92, 2.14, -0.2) * x, OBEN, 0.26, 0.3, KANTE, METALL) end -- Braue, läuft in ein Horn aus
			-- zwei Paar Laufbeine, am Rücken angelegt
			for i = 0, 1 do
				local a, b, c = V(0.46, 0.3 - 0.34 * i, 0.62), V(1.24 - 0.16 * i, 0.16 - 0.4 * i, 1.12 - 0.1 * i), V(1.5 - 0.2 * i, -0.86 - 0.42 * i, 0.9 - 0.1 * i)
				local g, cf = balken(a * x, b * x, 0.17, 0.17, Fo.RAUTE)
				w.n("brust", "q", g, cf, STAHL, METALL)
				Fo.klinge(w, "brust", b * x, c * x, V(s, 0, 0), 0.26, 0.16, KANTE, METALL)
			end
			Fo.klinge(w, "arm" .. q, V(1.26, 0.56, 0) * x, V(1.66, 0.12, 0) * x, OBEN, 0.3, 0.68, STAHL, METALL)
			leuchtet(w.n("arm" .. q, "q", V(0.5, 0.05, 0.86), CF(1.38 * s, 0.84, 0) * W(0, 0, -0.62 * s), GIFT, M.Neon), 0.3)
			Fo.klinge(w, "kopf", V(0.34, 1.06, -0.5 + vor) * x, V(0.1, 0.82, -1.02 + vor) * x, V(s, 0, 0), 0.2, 0.14, MESSER, METALL) -- zweites Kieferpaar
			if not w.hut then w.n("kopf", "q", V(0.1, 0.08, 0.08), CF(0.4 * s, 1.63, -0.6) * W(-0.3, -0.3 * s, 0.3 * s), GIFT, M.Neon) end
			w.n("brust", "q", V(0.05, 0.05, 0.72), CF(0.4 * s, 0.56, -0.6) * W(0, 0, 0) * CFrame.lookAt(Vector3.zero, V(-0.6 * s, -0.74, -0.26)), MESSER, METALL) -- blanke Kante der Brust
			Fo.klinge(w, "hand" .. q, V(1.12, 0.1, 0.2) * x, V(1.4, 0.42, 0.62) * x, OBEN, 0.26, 0.16, KANTE, METALL)
			Fo.klinge(w, "schenkel" .. q, V(0.6, -0.74, 0) * x, V(0.74, -1.3, -0.04) * x, V(s, 0, 0), 0.24, 0.44, KANTE, METALL)
			Fo.klinge(w, "fuss" .. q, V(0.37, -2.02, -0.3) * x, V(0.37, -1.94, -0.9) * x, OBEN, 0.14, 0.12, MESSER, METALL)
			leuchtet(w.n("schiene" .. q, "q", V(0.05, 0.46, 0.05), CF(0.37 * s, -1.66, -0.47) * W(0.18, 0, 0), GIFT, M.Neon), 0.6)
		end)
	end
	w.immer(function(t)
		local st = stich(t)
		for _, e in glut do
			local x = 0.5 + 0.5 * sin((t * 0.5 - (e[2] :: number)) * 2 * PI)
			local hell = max(if st > 0 then st else -st * 0.7, x * x)
			e[1].Color = if w.team then GIFT:Lerp(SCHWARZ, 0.35 * (1 - hell)):Lerp(WEISS, max(0, st) * 0.4) else C(70, 130, 10):Lerp(C(196, 255, 40), min(1, 0.3 + hell)):Lerp(WEISS, max(0, hell - 0.75) * 1.1)
		end
	end)
	w.teilchen("funke", GIFT, C(50, 120, 10), 7)
	w.leuchten(C(180, 255, 40), 1.1)
	w.schweif(C(210, 255, 90), C(40, 90, 10))
end

return T
