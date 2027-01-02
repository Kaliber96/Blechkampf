--!strict
-- Aussehen der Skins aus dem Laden (Namen, Nummern, Farben: Kaufteile.luau). Gleiches Werkzeug und gleiche Regeln wie bei den erspielten Skins (SkinTeil1 bis 3):
-- reine Zierde, gleiche Trefferzone, begrenzte Teile je Grafikstufe, Augen und Brustlicht immer sichtbar, im Team überwiegt die Teamfarbe.
-- GRUND: Material, Glanz, Leuchtfarbe (baut Bau.luau gleich ein). KOPFSCHMUCK: siehe SkinBild.kroneHoch. BAU[Name](w): alles Übrige, gebaut beim Spieler.
local Werk = require(script.Parent.SkinWerk)
local Fo = require(script.Parent.SkinForm)
type Bauer = Werk.Bauer
local C, V, CF, W = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local sin, min, max, PI = math.sin, math.min, math.max, math.pi

local T = Werk.teil()
local BAU = T.BAU
Werk.grund(T, "Frische Farbe", M.SmoothPlastic, 0.14, C(70, 255, 200))
Werk.grund(T, "Nachtschicht", M.Metal, 0.12, C(255, 190, 70))
T.KOPFSCHMUCK["Frische Farbe"] = 2.95
T.KOPFSCHMUCK["Nachtschicht"] = 2.62
for _, n in { "Frische Farbe", "Nachtschicht" } do T.NEU[n] = true end

local function sanft(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

-- ---------- Frische Farbe: ein weißer Roboter, eben kopfüber in den Farbtopf gefallen ----------
-- Der Lack ist die Farbe: Sie liegt als dicker Guss auf Kopf, Schultern und Stiefeln und läuft in Nasen herunter. Über dem Kopf steht der Spritzer, mitten im Platschen eingefroren;
-- er wabbelt wie Gelee. Hinten Farbdose und Farbrolle, die sich beim Laufen dreht.
BAU["Frische Farbe"] = function(w: Bauer)
	local WEISS, GRAU, HOLZ, BLECH = C(246, 250, 248), C(206, 222, 216), C(240, 176, 84), C(168, 180, 184)
	local FARBE = w.ton(0) -- die Farbe selbst: Mint, im Team die Teamfarbe
	w.weg({ "Ader", "Rippe", "Auspuff", "Auspuffglut", "Duese", "Duesenglut", "Rueckenlicht", "Schulterlicht", "Brustplatte", "Tornisterdeckel", "Ohrfinne", "Ohrlicht", "Ohr" })
	-- Kopf: weißer Helm, obenauf der Farbguss mit Nasen, die über die Stirn und an den Wangen herunterlaufen
	Fo.kopf(w, "e", V(1.28, 1.34, 1.3), nil, {})
	w.setze("Kuppel", { farbe = WEISS, mat = M.SmoothPlastic, glanz = 0.08 })
	Fo.visier(w, "e", V(1.12, 0.62, 0.5), CF(0, 1.36, -0.5))
	Fo.augen(w, "z", V(0.12, 0.35, 0.35), 0.25, 1.36, -0.74)
	w.setze("Kinn", { form = "e", g = V(0.62, 0.24, 0.3), cf = CF(0, 1.02, -0.5), farbe = WEISS })
	if not w.hut then
		w.setze("Helmkamm", { form = "e", g = V(1.42, 0.86, 1.44), cf = CF(0, 1.82, 0.02), ton = 0.04 })
	end
	w.setze("Stirn", { form = "e", g = V(0.3, 0.66, 0.24), cf = CF(-0.13, if w.hut then 1.78 else 1.68, -0.63) * W(-0.2, 0, 0.04), ton = 0.04 })
	w.setze("Wange", function(s) return { form = "e", g = V(0.26, if s < 0 then 0.98 else 0.7, 0.36), cf = CF(0.6 * s, if s < 0 then 1.3 else 1.46, -0.16) * W(0, 0, -0.06 * s), ton = 0.04 } end)
	-- Rumpf: weißes Blech, vom Kragen läuft die Farbe zur Brust hinunter; links länger als rechts
	w.setze("Bauch", { g = V(1.5, 1.4, 1.2), farbe = WEISS })
	w.setze("Kragen", { form = "e", g = V(1.66, 0.52, 1.38), cf = CF(0, 0.95, 0), ton = 0 })
	w.setze("BrustL", { form = "e", g = V(0.42, 0.98, 0.26), cf = CF(-0.4, 0.55, -0.53) * W(0.04, 0.4, 0.02), ton = 0 })
	w.setze("BrustR", { form = "e", g = V(0.36, 0.66, 0.26), cf = CF(0.43, 0.72, -0.5) * W(0.08, -0.44, 0), ton = 0 })
	w.setze("Lampenring", { g = V(0.14, 0.6, 0.6), farbe = GRAU, mat = M.SmoothPlastic })
	w.setze("Schurz", { form = "e", g = V(0.5, 0.42, 0.24), cf = CF(0, -0.8, -0.36), farbe = WEISS })
	-- Schultern: Kuppeln aus dickem Guss; die linke Hand steckte ganz im Topf
	w.paar(function(s, q)
		w.setze("Panzer" .. q, { form = "e", g = V(0.92, 0.72, 1.08), cf = CF(1.08 * s, 0.84, 0) * W(0, 0, -0.24 * s), ton = 0 })
		w.l("arm" .. q, "e", V(0.3, if s < 0 then 1.02 else 0.76, 0.3), CF(1.38 * s, if s < 0 then 0.42 else 0.54, -0.18), 0) -- lange Nase außen
		w.setze("Faust" .. q, { form = "k", g = V(0.52, 0.52, 0.52), farbe = if s < 0 then FARBE else WEISS, mat = M.SmoothPlastic, glanz = 0.12 })
		w.setze("Schenkel" .. q, { farbe = WEISS })
		w.setze("Stiefel" .. q, { form = "e", g = V(0.68, 0.5, 1.12), farbe = FARBE, mat = M.SmoothPlastic, glanz = 0.14 })
	end)
	Fo.stulpe(w, "e", V(0.5, 0.48, 0.66), 0.4, 0)
	w.setze("ArmschieneR", { farbe = WEISS })
	Fo.beine(w, { form = "e", g = V(0.52, 0.66, 0.52), z = 0.08 }, { form = "e", g = V(0.56, 0.74, 0.56), z = 0.08 }, { form = "e", g = V(0.6, 0.44, 0.6), z = -0.12, y = 0.04 })
	w.paar(function(_, q) w.setze("Schiene" .. q, { farbe = WEISS }) end)
	-- Rücken: Farbdose, darüber quer die Farbrolle
	w.setze("Tornister", { form = "z", g = V(1.0, 0.92, 0.92), cf = CF(0.16, 0.34, 0.92) * Fo.STEHT, farbe = WEISS, mat = M.SmoothPlastic })
	local rolle = if w.hut then CF(-1.3, 1.4, 1.24) * W(0, 0, 0.62) else CF(-1.3, 1.62, 1.0) * W(0, 0, 0.62)
	w.n("brust", "z", V(1.18, 0.56, 0.56), rolle, FARBE, M.Leather)
	Fo.rohr(w, "brust", V(0.02, 0.5, 1.1), (rolle * CF(0.72, -0.02, 0)).Position, 0.13, BLECH, M.Metal)
	-- Der Spritzer: breite Zungen steigen aus dem Guss, rollen sich nach außen und werfen Tropfen ab. Alles wabbelt in einer Welle, die um den Kopf läuft
	local zungen: { { any } } = {}
	local tropfen: { { any } } = {}
	local n = 5
	local function guss(form: string, g: Vector3): Werk.Zug?
		local z = w.zn("kopf", form, g, FARBE, w.stoff)
		if z then z.teil.Reflectance = w.glanz end
		return z
	end
	if not w.hut then
		for i = 1, n do -- ungleich hoch und breit, die höchste schräg vorn: ein Platschen, keine Krone
			local a, hoch = (i - 0.5) / n * 2 * PI + 0.3 * sin(i * 2.6), ({ 0.92, 0.62, 0.8, 0.56, 0.74 })[i]
			table.insert(zungen, { guss("e", V(0.5, hoch, 0.3)), if w.stufe >= 2 then guss("e", V(0.27, hoch * 0.62, 0.2)) else nil, W(0, -a, 0) * CF(0, 0, -0.44), hoch, i })
		end
		if w.stufe >= 2 then
			for i = 1, if w.stufe >= 3 then 5 else 3 do
				local d = ({ 0.24, 0.17, 0.2, 0.14, 0.17 })[i]
				table.insert(tropfen, { guss("k", V(d, d, d)), zungen[({ 1, 3, 5, 2, 4 })[i]], i })
			end
		end
	end
	w.immer(function(t, tempo)
		local zurueck = min(0.16, tempo * 0.008)
		for _, e in zungen do
			local i, hoch = e[5] :: number, e[4] :: number
			local welle = sin(t * 3.1 - i * 2 * PI / n)
			local fuss = CF(0, 1.92, 0.02) * W(zurueck, 0, 0) * (e[3] :: CFrame) * W(-0.3 - 0.07 * welle, 0, 0.06 * sin(t * 2.3 + i * 1.9))
			local spitze = fuss * CF(0, hoch * (0.66 + 0.04 * welle), 0) * W(-0.62 - 0.1 * welle, 0, 0)
			w.stell(e[1], fuss * CF(0, hoch * (0.36 + 0.03 * welle), 0))
			w.stell(e[2], spitze * CF(0, hoch * 0.2, 0))
			e[6] = spitze * CF(0, hoch * 0.52, 0)
		end
		for _, e in tropfen do -- hängt am Ende der Zunge, löst sich, steht kurz in der Luft und fällt zurück
			local k = (t * 0.55 + (e[3] :: number) * 0.31) % 1
			local spitze = ((e[2] :: { any })[6] :: CFrame).Position
			w.stell(e[1], CF(spitze + V(0, 0.2 * sin(k * PI) ^ 0.8 - 0.06, 0) + V(spitze.X, 0, spitze.Z) * (0.1 * sin(k * PI))))
		end
	end)
	if w.stufe < 2 then return end
	-- Dose: Blechränder, Farbe bis zum Rand, eine Nase am Etikett
	for _, y in { -0.14, 0.82 } do w.n("brust", "z", V(0.09, 1.0, 1.0), CF(0.16, y, 0.92) * Fo.STEHT, BLECH, M.Metal) end
	w.l("brust", "e", V(0.86, 0.3, 0.86), CF(0.16, 0.84, 0.92), 0.06)
	w.l("brust", "e", V(0.3, 0.66, 0.2), CF(0.28, 0.58, 1.36), 0)
	-- eine Nase, die langsam an der Brust herunterläuft, dünner wird und neu beginnt
	local laeuft = w.zn("brust", "e", V(0.17, 0.32, 0.18), FARBE, w.stoff)
	w.immer(function(t)
		local k = t * 0.16 % 1
		local y = 0.34 - 0.62 * sanft(k * 1.15)
		w.stell(laeuft, CF(-0.36 + 0.02 * sin(k * 9), y, -0.62 + 0.24 * max(0, 0.1 - y)))
		if laeuft then laeuft.teil.Transparency = if k > 0.86 then (k - 0.86) / 0.14 elseif k < 0.06 then 1 - k / 0.06 else 0 end
	end)
	w.paar(function(s, q) w.l("schiene" .. q, "e", V(0.62, 0.34, 0.62), CF(0.38 * s, -1.84, -0.02), 0) end) -- Rand der Farbe über dem Stiefel
	if w.stufe < 3 then return end
	-- zweite Nasen an Kopf, Schultern und Stiefeln, jede anders lang
	if not w.hut then
		w.l("kopf", "e", V(0.22, 0.46, 0.2), CF(0.26, 1.74, -0.6) * W(-0.25, -0.3, 0), 0.04)
		w.l("kopf", "e", V(0.28, 0.86, 0.24), CF(-0.2, 1.42, 0.62) * W(0.1, 0, 0), 0.04)
		w.l("kopf", "e", V(0.24, 0.58, 0.22), CF(0.24, 1.56, 0.6) * W(0.14, 0, 0), 0.04)
	end
	w.paar(function(s, q)
		w.l("arm" .. q, "e", V(0.26, 0.6, 0.26), CF(1.2 * s, 0.56, -0.44), 0)
		w.l("arm" .. q, "e", V(0.24, 0.72, 0.24), CF(1.3 * s, 0.5, 0.32), 0)
		w.l("schiene" .. q, "e", V(0.2, 0.5, 0.18), CF((0.38 + 0.13) * s, -1.66, -0.26), 0)
		-- Glanzlichter: So sieht die Farbe nass aus
		w.n("arm" .. q, "e", V(0.3, 0.05, 0.16), CF(1.0 * s, 1.18, -0.24) * W(-0.3, 0, -0.24 * s), WEISS, nil, 0.1)
	end)
	if not w.hut then w.n("kopf", "e", V(0.34, 0.06, 0.16), CF(-0.32, 2.12, -0.36) * W(-0.62, 0, 0.42), WEISS, nil, 0.1) end
	-- Spritzer auf dem weißen Blech
	w.n("schenkelR", "e", V(0.26, 0.2, 0.08), CF(0.43, -0.96, -0.24) * W(0.1, -0.25, 0.4), FARBE, nil, nil, 0.14)
	w.n("schenkelL", "e", V(0.15, 0.2, 0.08), CF(-0.32, -1.06, -0.25), FARBE, nil, nil, 0.14)
	w.n("handR", "e", V(0.24, 0.3, 0.1), CF(1.18, -0.02, -0.2) * W(PI / 2, 0, 0.5), FARBE, nil, nil, 0.14)
	-- Pinsel in der Dose, Griff nach oben; Ring und Griff der Rolle
	Fo.rohr(w, "brust", V(0.36, 0.9, 1.0), V(0.62, 1.5, 1.12), 0.15, HOLZ, M.Wood)
	w.n("brust", "q", V(0.26, 0.2, 0.14), CFrame.lookAt(V(0.33, 0.86, 0.99), V(0.62, 1.5, 1.12)) * W(-PI / 2, 0, 0), BLECH, M.Metal)
	-- Rolle: zwei Farbstreifen laufen um, sobald er läuft
	local streifen = {}
	for i = 0, 1 do table.insert(streifen, { w.zn("brust", "q", V(1.12, 0.12, 0.06), WEISS, M.Leather), i * PI }) end
	local weg, vor = 0, 0
	w.immer(function(t, tempo)
		local dt = t - vor
		vor = t
		if dt > 0 and dt < 0.2 then weg += dt * (0.5 + tempo * 0.7) end
		for _, e in streifen do w.stell(e[1], rolle * W(weg + (e[2] :: number), 0, 0) * CF(0, 0, -0.27)) end
	end)
	for _, x in { -0.62, 0.62 } do w.n("brust", "z", V(0.08, 0.34, 0.34), rolle * CF(x, 0, 0), HOLZ, M.SmoothPlastic) end
end

-- ---------- Nachtschicht: eine Fabrik, in der noch Licht brennt ----------
-- Schultern wie Hallendächer mit erleuchteten Fenstern, in der Brust ein Rolltor: Es geht alle paar Sekunden auf, dahinter drehen sich Zahnräder im warmen Licht.
-- Auf dem Kopf eine Rundumleuchte im Schutzkorb, hinten ein Lichtmast, der langsam schwenkt. Dunkel, aber nie versteckt: Lampen und gelbe Streifen sitzen auf jeder Seite.
BAU["Nachtschicht"] = function(w: Bauer)
	local SCHWARZ, STAHL, WARM, HELL = C(22, 24, 30), C(204, 214, 230), C(255, 184, 84), C(255, 240, 206)
	local BLECH, TIEF = w.frei(C(40, 44, 92), -0.4), w.frei(C(28, 30, 66), -0.55) -- das nachtblaue Blech (Blaugrau verschwand vor den Containern); der Lack selbst ist Warngelb (im Team die Teamfarbe)
	w.weg({ "Ader", "Rippe", "Schulterlicht", "Auspuff", "Auspuffglut", "Duese", "Duesenglut", "Ohrfinne", "Ohrlicht", "Rueckenlicht" })
	-- Kopf: runder Helm mit breitem Blendschirm über den Augen, die warm darunter hervorleuchten
	Fo.kopf(w, "e", V(1.3, 1.3, 1.34), nil, { "Ohrfinne", "Ohrlicht" })
	w.setze("Kuppel", { farbe = BLECH, mat = M.Metal })
	if not w.hut then w.setze("Helmkamm", { form = "z", g = V(0.16, 1.44, 1.44), cf = CF(0, 1.68, 0) * Fo.STEHT }) end
	Fo.visier(w, "e", V(1.12, 0.52, 0.44), CF(0, 1.36, -0.5))
	Fo.augen(w, "q", V(0.32, 0.2, 0.08), 0.26, 1.36, -0.73, 0.1)
	w.setze("Stirn", { form = "q", g = V(1.16, 0.1, 0.5), cf = CF(0, 1.68, -0.7) * W(-0.2, 0, 0) })
	w.setze("Wange", function(s) return { form = "z", g = V(0.2, 0.62, 0.62), cf = CF(0.68 * s, 1.36, -0.02) } end)
	w.setze("Kinn", { g = V(0.6, 0.22, 0.3), cf = CF(0, 1.02, -0.5), farbe = TIEF })
	-- Rumpf: Halle mit Rolltor; über dem Tor die runde Hoflampe (Brustlicht)
	w.setze("Bauch", { form = "q", g = V(1.42, 1.24, 1.0), farbe = BLECH })
	w.setze("Kragen", { form = "q", g = V(1.3, 0.22, 1.08), cf = CF(0, 1.0, 0), farbe = TIEF })
	w.weg({ "Brustplatte" })
	w.n("brust", "q", V(0.86, 0.74, 0.06), CF(0, 0.2, -0.5), WARM, M.Neon) -- das Licht in der Halle
	w.setze("Lampenring", { g = V(0.2, 0.52, 0.52), cf = CF(0, 0.78, -0.6) * Fo.VORN, farbe = STAHL })
	w.setze("Brustlicht", { g = V(0.16, 0.4, 0.4), cf = CF(0, 0.78, -0.68) * Fo.VORN })
	w.paar(function(s, q) w.setze("Brust" .. q, { form = "q", g = V(0.2, 0.92, 0.2), cf = CF(0.54 * s, 0.22, -0.58) }) end) -- Torpfosten
	w.setze("Schurz", { form = "q", g = V(0.62, 0.36, 0.16), cf = CF(0, -0.82, -0.36) })
	-- Schultern: Hallendach mit Sägezähnen, die steile Seite ist verglast
	w.paar(function(s, q)
		w.setze("Panzer" .. q, { form = "q", g = V(0.94, 0.5, 1.12), cf = CF(1.18 * s, 0.68, 0) })
		w.setze("Faust" .. q, { form = "q", g = V(0.5, 0.48, 0.5), farbe = STAHL })
		w.setze("Stiefel" .. q, { form = "q", g = V(0.66, 0.36, 1.06), farbe = STAHL, mat = M.DiamondPlate })
		w.setze("Knieplatte", function(x) return { form = "q", g = V(0.44, 0.3, 0.3), cf = CF(0.38 * x, -1.32, -0.26), farbe = STAHL } end)
	end)
	Fo.stulpe(w, "q", V(0.54, 0.52, 0.62), 0.42, 0, STAHL)
	Fo.beine(w, { form = "q", g = V(0.5, 0.58, 0.52), z = 0.08 }, { form = "q", g = V(0.54, 0.66, 0.6), z = 0.04 }, { form = "w", g = V(0.62, 0.3, 0.46), z = -0.1 })
	w.paar(function(_, q) w.setze("Schenkel" .. q, { farbe = TIEF }) end)
	local fenster: { any } = {}
	w.paar(function(s, q)
		for i = 0, 1 do -- zwei Zähne je Schulter: innen hoch, außen niedriger
			local x, h = 0.96 + 0.46 * i, 0.5 - 0.1 * i
			w.n("arm" .. q, "w", V(1.12, h, 0.46), CF(x * s, 0.93 + h / 2, 0) * W(0, PI / 2 * s, 0), STAHL, M.Metal, nil, 0.1)
		end
	end)
	-- Rücken: Stromkasten; daraus wächst der Lichtmast mit vier Strahlern, der langsam hin und her schwenkt
	w.setze("Tornister", { form = "q", g = V(1.1, 0.96, 0.56), cf = CF(0, 0.42, 0.76), farbe = BLECH, mat = M.Metal })
	w.setze("Tornisterdeckel", { form = "q", g = V(1.2, 0.24, 0.66), cf = CF(0, 0.9, 0.76) }) -- gelbe Haube, von hinten gut zu sehen
	local fuss, spitze = V(0.4, 0.7, 0.9), if w.hut then V(1.0, 1.72, 1.42) else V(0.62, 2.52, 0.98)
	Fo.rohr(w, "brust", fuss, spitze, 0.17, STAHL, M.Metal)
	local tafel = w.zn("brust", "q", V(1.06, 0.72, 0.18), STAHL, M.Metal)
	local strahler: { { any } } = {}
	for i = 0, if w.stufe >= 2 then 3 else 1 do
		local x, y = if w.stufe >= 2 then (i % 2 - 0.5) * 0.48 else (i - 0.5) * 0.48, if w.stufe >= 2 then (i // 2 - 0.5) * 0.32 else 0
		table.insert(strahler, { w.zn("brust", "q", V(0.4, if w.stufe >= 2 then 0.25 else 0.5, 0.08), HELL, M.Neon), CF(x, y, -0.1) })
	end
	w.immer(function(t)
		local lage = CF(spitze) * CF(0, 0.2, 0) * W(0.16, 0.42 * sin(t * 0.55) + 0.06 * sin(t * 1.7), 0)
		w.stell(tafel, lage)
		for _, e in strahler do w.stell(e[1], lage * (e[2] :: CFrame)) end
	end)
	w.leuchten(WARM, 1.1)
	if w.stufe < 2 then return end
	-- Rolltor: vier Lamellen. Zu bleibt zwischen ihnen ein Lichtspalt; auf rollen sie nacheinander unter den Sturz
	local tor: { any } = {}
	for _ = 1, 4 do table.insert(tor, w.zn("brust", "q", V(0.86, 0.16, 0.05), TIEF, M.Metal)) end
	w.immer(function(t)
		local k = t * 0.13 % 1
		local auf = sanft((k - 0.4) / 0.12) - sanft((k - 0.86) / 0.1)
		for i, z in tor do w.stell(z, CF(0, min(0.52, 0.47 - (i - 1) * 0.183 + auf * 0.66), -0.55 + 0.012 * i)) end
	end)
	if w.stufe >= 3 then -- dahinter dreht sich ein großes Zahnrad als Schatten vor dem Licht
		local RAD = C(120, 62, 10)
		w.n("brust", "z", V(0.022, 0.36, 0.36), CF(-0.1, 0.14, -0.535) * Fo.VORN, RAD)
		local zaehne = {}
		for i = 1, 3 do table.insert(zaehne, w.zn("brust", "q", V(0.5, 0.1, 0.02), RAD)) end
		w.immer(function(t) for i, z in zaehne do w.stell(z, CF(-0.1, 0.14, -0.535) * W(0, 0, t * 0.9 + i * PI / 3)) end end)
	end
	-- Rundumleuchte: Glas, darin dreht sich ein heller Reflektor; Schutzkorb darüber
	if not w.hut then
		w.n("kopf", "z", V(0.12, 0.6, 0.6), CF(0, 2.04, 0.04) * Fo.STEHT, STAHL, M.Metal)
		w.n("kopf", "e", V(0.44, 0.62, 0.44), CF(0, 2.22, 0.04), C(255, 146, 20), M.Neon)
		local licht = w.zn("kopf", "q", V(0.2, 0.34, 0.1), HELL, M.Neon)
		w.immer(function(t) w.stell(licht, CF(0, 2.24, 0.04) * W(0, t * 4.4, 0) * CF(0, 0, -0.2)) end)
	end
	-- Fenster in den Dächern und vorn an der Halle; ab und zu geht eins aus und wieder an
	w.paar(function(s, q)
		table.insert(fenster, w.n("arm" .. q, "q", V(0.62, 0.26, 0.04), CF(1.18 * s, 0.68, -0.565), WARM, M.Neon))
		if w.stufe >= 3 then
			for i = 0, 1 do
				local x, h = 0.96 + 0.46 * i, 0.5 - 0.1 * i
				table.insert(fenster, w.n("arm" .. q, "q", V(0.04, h * 0.62, 0.92), CF((x + 0.235) * s, 0.93 + h * 0.52, 0), WARM, M.Neon))
			end
			w.n("arm" .. q, "q", V(0.05, 0.28, 0.05), CF(1.18 * s, 0.68, -0.58), SCHWARZ, M.Metal) -- Sprosse
		end
		w.n("brust", "q", V(0.21, 0.13, 0.21), CF(0.54 * s, 0.34, -0.585) * W(0, 0, 0.6 * s), SCHWARZ)
	end)
	w.immer(function(t)
		for i, p in fenster do
			local k = t * 0.31 + i * 0.37
			local aus = if Werk.zuf(math.floor(k) * 5 + i) > 0.72 then min(1, 8 * (k % 1), 8 * (1 - k % 1)) else 0
			p.Color = WARM:Lerp(C(96, 66, 40), aus * 0.8)
		end
	end)
	if w.stufe < 3 then return end
	-- Warnstreifen: schräge schwarze Balken auf Schirm, Pfosten und Schürze
	for _, i in { -1, 1 } do w.n("kopf", "q", V(0.17, 0.11, 0.54), CF(0.27 * i, 1.68, -0.7) * W(-0.2, 0, 0) * W(0, 0.5, 0), SCHWARZ) end
	w.paar(function(s)
		w.n("brust", "q", V(0.21, 0.13, 0.21), CF(0.54 * s, 0.02, -0.585) * W(0, 0, 0.6 * s), SCHWARZ)
		w.n("huefte", "q", V(0.12, 0.38, 0.17), CF(0.15 * s, -0.82, -0.362) * W(0, 0, -0.5), SCHWARZ)
	end)
	-- Schutzkorb
	if not w.hut then
		w.n("kopf", "z", V(0.07, 0.5, 0.5), CF(0, 2.58, 0.04) * Fo.STEHT, STAHL, M.Metal)
		for i = 0, 3 do w.n("kopf", "q", V(0.06, 0.5, 0.06), CF(0, 2.32, 0.04) * W(0, i * PI / 2 + PI / 4, 0) * CF(0, 0, -0.29), STAHL, M.Metal) end
	end
	-- Rücken: Lüfter im Stromkasten, eine Kontrolllampe
	w.n("brust", "z", V(0.06, 0.62, 0.62), CF(-0.16, 0.42, 1.05) * Fo.VORN, SCHWARZ, M.Metal)
	local blaetter = {}
	for i = 1, 3 do table.insert(blaetter, w.zn("brust", "q", V(0.14, 0.28, 0.04), STAHL, M.Metal)) end
	w.immer(function(t) for i, z in blaetter do w.stell(z, CF(-0.16, 0.42, 1.09) * W(0, 0, t * 5 + i * PI / 1.5) * CF(0, 0.15, 0) * W(0, 0.5, 0)) end end)
	Werk.pulsen(w, { w.n("brust", "q", V(0.12, 0.62, 0.05), CF(0.38, 0.42, 1.05), WARM, M.Neon) }, C(255, 214, 130), C(214, 120, 30), 1.7, 0.8)
end

return T
