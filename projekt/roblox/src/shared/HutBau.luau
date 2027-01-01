--!strict
-- Die Hüte: Bauplan und Bewegung (Nummern, Namen, Preise: ModellDaten.luau). Aufgesetzt werden sie von Bau.hut, auf dem Server und im Menü.
-- Ein Hut hat höchstens 14 Teile, fast alle rund; das Auffälligste steht vorn (auf „Niedrig“ zeigt Leistung.luau nur die ersten zehn).
-- Bewegte Teile hängen an Gelenken „HutZug“. Verstellt werden sie nur auf dem Rechner, der sie zeigt: SkinLeben.luau im Match und in der
-- Lobby, Buehne.luau im Menü. Alles ist Zierde: Kugeln gehen hindurch.
-- Maße in Studs bei Größe 1, vom Scheitel des Helms aus: oben +y, vorn −z, rechts +x. Die Augen beginnen bei y = −0,41, die Ohren reichen bis x = 0,72.
-- Neuer Hut: eine Funktion in HUT, danach seine Bewegung. Nummern ab 501 gibt es nur im Blech-Pass (Passmonat.luau), ab 1001 sind es Hüte aus dem Laden (Kaufteile.luau).
local HB = {}

local C, V, CF, W = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local sin, cos, abs, min, exp, clamp, PI = math.sin, math.cos, math.abs, math.min, math.exp, math.clamp, math.pi
local GOLD, WEISS, CREME, SCHWARZ, STAHL, ROT, PINK, GELB = C(255, 184, 48), C(240, 238, 228), C(236, 222, 190), C(34, 36, 46), C(150, 158, 174), C(206, 30, 38), C(255, 92, 150), C(255, 212, 64)
local STEHT = W(0, 0, PI / 2) -- Walze mit senkrechter Achse
local VORN = W(0, PI / 2, 0) -- Walze mit Achse nach vorn

HB.HOECHSTENS = 14

-- a: q Quader, k Kugel, e Ei (Kugel mit drei Durchmessern), z Walze (Achse x), w Keil. f = nil: Leuchtfarbe des Roboters. zug = Nummer des Gelenks (0 = fest am Kopf)
export type Form = { a: string, g: Vector3, c: CFrame, f: Color3?, m: Enum.Material, glanz: number, durch: number, zug: number }
-- um = Drehpunkt vom Scheitel aus, an = Gelenk, an dem dieses hängt (0 = Kopf)
type Zug = { um: CFrame, an: number }
export type Leben = {
	modell: Model, t: number, dt: number, tempo: number, b: Vector3, bv: Vector3, phase: number, dreh: number, lichtAb: number,
	stell: (number, CFrame) -> (), farbe: (number, Color3) -> (), grund: { Color3 }, bild: (number, number, Vector3, number?) -> (),
}
type Plan = { formen: { Form }, zuege: { Zug }, zug: ((Leben) -> ())?, licht: ((Leben) -> ())? }
type Zeichner = {
	-- Teil: Form, Größe, Lage, Farbe (nil = Leuchtfarbe des Roboters), Material, Glanz, Durchsicht. Gibt seine Nummer zurück.
	t: (string, Vector3, CFrame, Color3?, Enum.Material?, number?, number?) -> number,
	zug: (CFrame, number?) -> number, -- ab hier hängen die Teile an einem neuen Gelenk; Lagen zählen vom Drehpunkt aus
	fest: (number?) -> (), -- ab hier wieder fest am Kopf (oder an einem früheren Gelenk)
	bewegt: ((Leben) -> ()) -> (), licht: ((Leben) -> ()) -> (),
}
local HUT: { [number]: (Zeichner) -> () } = {}

-- ---------- Helfer ----------
-- Rund um den Kopf: w = Winkel (0 = vorn), r = Abstand, y = Höhe, kipp = nach außen geneigt, roll = in der Ebene gedreht
local function rund(w: number, r: number, y: number, kipp: number?, roll: number?): CFrame
	return W(0, -w, 0) * CF(0, y, -r) * W(-(kipp or 0), 0, 0) * W(0, 0, roll or 0)
end
-- Reif um die Stirn: Höhe y, Dicke, Durchmesser. Er sitzt etwas weiter vorn, sonst stechen die Ecken des Stirnblechs hindurch (ab 1,5 sind sie verdeckt)
local REIF_Z = -0.06
local function reif(h: Zeichner, y: number, dick: number, d: number, f: Color3?, m: Enum.Material?, glanz: number?): number
	return h.t("z", V(dick, d, d), CF(0, y, REIF_Z) * STEHT, f, m, glanz)
end
-- Kegel: Eier mit gemeinsamer Mitte, die alle dieselbe Kegellinie berühren. r = Radius unten, hoch = Höhe, w = Winkel je Ei (klein = breit, groß = spitz)
local function kegel(h: Zeichner, c: CFrame, r: number, hoch: number, tief: number, w: { number }, f: { any }, m: { Enum.Material }?, glanz: number?)
	for i, a in w do h.t("e", V(2 * r * cos(a), 2 * hoch * sin(a), 2 * tief * cos(a)), c, f[i] or nil, if m then m[i] else nil, glanz) end
end
-- Haarreif von Ohr zu Ohr: eine Scheibe, von der nur der Rand aus dem Helm schaut
local function haarreif(h: Zeichner, f: Color3?, m: Enum.Material?, dick: number?): number
	return h.t("z", V(dick or 0.14, 1.34, 1.34), CF(0, -0.55, 0.04) * VORN, f, m)
end
-- Neigung aus dem Schwung (siehe `bild`): Was hoch steht, bleibt zurück und federt nach
local function neig(l: Leben, k: number): CFrame return W(l.b.Z * k, 0, -l.b.X * k) end
-- Kurzes Zucken alle `alle` Sekunden (Ohren)
local function zuck(t: number, alle: number): number
	local k = t % alle
	return if k < 0.45 then sin(k / 0.45 * PI * 3) * (1 - k / 0.45) else 0
end
-- Loser Hut: hüpft beim Landen und rutscht ein wenig mit
local function lose(l: Leben, nr: number, hoch: number?)
	l.stell(nr, CF(0, math.max(0, l.b.Y) * (hoch or 0.5), 0) * neig(l, 0.16))
end

-- ---------- 1 Schleife: zwei bauschige Flügel, Knoten, Bänder ----------
HUT[1] = function(h: Zeichner)
	local HELL, TIEF = C(255, 84, 146), C(190, 20, 82)
	h.t("e", V(0.24, 0.3, 0.32), CF(0.22, 0.2, -0.1), C(255, 140, 184), M.Leather)
	for _, x in { -1, 1 } do
		-- je Flügel zwei gefächerte Eier, zur Mitte hin gerafft; außen die dunkle Öffnung der Schlaufe
		h.zug(CF(0.22, 0.2, -0.1) * W(0, 0, -0.16))
		h.t("e", V(0.76, 0.46, 0.28), CF(0.38 * x, 0.13, 0) * W(0, 0, 0.36 * x), HELL, M.Leather)
		h.t("e", V(0.72, 0.44, 0.28), CF(0.36 * x, -0.09, 0) * W(0, 0, -0.32 * x), HELL, M.Leather)
		h.t("e", V(0.3, 0.36, 0.14), CF(0.47 * x, 0.03, -0.1) * W(0, -0.15 * x, 0.05 * x), TIEF, M.Leather)
	end
	for _, x in { -1, 1 } do
		h.zug(CF(0.22, 0.14, -0.13))
		h.t("e", V(0.2, 0.6, 0.07), CF(0.15 * x, -0.22, -0.03) * W(-0.16, 0, 0.5 * x), HELL, M.Leather)
	end
	h.fest()
	haarreif(h, TIEF, M.Leather, 0.12)
	-- Perle in der Mitte, goldene Knöpfe außen am Reif
	h.t("k", V(0.13, 0.13, 0.13), CF(0.22, 0.2, -0.24), C(255, 236, 214), nil, 0.2)
	for _, x in { -1, 1 } do h.t("k", V(0.14, 0.14, 0.14), CF(0.55 * x, -0.17, 0.04), GOLD, M.Foil, 0.2) end
	h.bewegt(function(l: Leben)
		for i, x in { -1, 1 } do
			l.stell(i, W(0, l.b.Z * 0.9 * x + 0.06 * sin(l.t * 1.9 + i), (-l.b.Y * 0.8 + 0.05 * sin(l.t * 2.3)) * x))
			l.stell(i + 2, W(l.b.Z * 1.3 + 0.08 * sin(l.t * 2.7 + i), 0, -l.b.X * 1.2 + (0.1 * sin(l.t * 2.1) - l.b.Y) * x))
		end
	end)
end

-- ---------- 2 Blume: Margerite auf einem Stiel, ein Marienkäfer auf dem Blatt ----------
HUT[2] = function(h: Zeichner)
	local GRUEN = C(70, 160, 62)
	h.zug(CF(0, 0.02, 0.05))
	h.t("z", V(0.6, 0.08, 0.08), CF(0, 0.26, 0) * STEHT, GRUEN)
	h.zug(CF(0, 0.6, -0.02) * W(0.62, 0, 0), 1) -- Blüte: schaut schräg nach oben vorn
	h.t("e", V(0.34, 0.34, 0.26), CF(0, 0, -0.05), C(255, 190, 40), M.Leather)
	for i = 0, 6 do
		local w = i * 2 * PI / 7
		h.t("e", V(0.3, 0.46, 0.12), W(0, 0, w) * CF(0, 0.33, 0) * W(0.18, 0, 0), if i % 2 == 0 then PINK else C(255, 134, 178))
	end
	h.t("e", V(0.18, 0.18, 0.12), CF(0, 0, -0.14), C(232, 112, 24), M.Leather)
	h.fest()
	h.t("e", V(0.22, 0.07, 0.52), CF(0.26, 0.12, -0.02) * W(0, -1.25, 0) * W(0.42, 0, 0), GRUEN)
	h.t("e", V(0.22, 0.07, 0.46), CF(-0.24, 0.1, 0.1) * W(0, 1.9, 0) * W(0.42, 0, 0), C(96, 190, 80))
	h.t("e", V(0.13, 0.11, 0.15), CF(0.3, 0.2, -0.04) * W(0, -1.25, 0.2), ROT, nil, 0.1)
	h.t("k", V(0.07, 0.07, 0.07), CF(0.37, 0.215, -0.06), SCHWARZ)
	h.bewegt(function(l: Leben)
		l.stell(1, neig(l, 0.9) * W(0.05 * sin(l.t * 1.3), 0, 0.07 * sin(l.t * 0.9)))
		l.stell(2, W(0, 0, 0.22 * sin(l.t * 0.6)) * neig(l, 0.5))
	end)
end

-- ---------- 3 Katzenohren ----------
HUT[3] = function(h: Zeichner)
	for _, x in { -1, 1 } do
		h.zug(CF(0.36 * x, -0.14, 0) * W(0, -0.2 * x, -0.3 * x))
		kegel(h, CF(0, 0.1, 0), 0.34, 0.82, 0.2, { 0.45, 0.8, 1.12 }, {})
		h.t("e", V(0.31, 0.9, 0.14), CF(0, 0.13, -0.115) * W(-0.12, 0, 0), PINK, M.Leather)
	end
	h.fest()
	haarreif(h, SCHWARZ, M.Leather)
	-- Glöckchen an einem Schleifchen
	h.t("k", V(0.2, 0.2, 0.2), CF(0, 0.15, -0.08), GOLD, M.Foil, 0.2)
	for _, x in { -1, 1 } do h.t("e", V(0.26, 0.17, 0.12), CF(0.15 * x, 0.2, -0.02) * W(0, 0, 0.35 * x), ROT, M.Leather) end
	h.t("e", V(0.13, 0.03, 0.05), CF(0, 0.135, -0.17), SCHWARZ)
	-- goldener Ohrring
	h.zug(CF(0.36, -0.14, 0) * W(0, -0.2, -0.3), 0)
	h.t("k", V(0.1, 0.1, 0.1), CF(0.25, 0.32, -0.02), GOLD, M.Foil, 0.2)
	h.bewegt(function(l: Leben)
		for i, x in { -1, 1 } do
			local z = zuck(l.t + i * 1.7, 4.3 + i)
			local c = W(l.b.Z * 0.7, 0.45 * z * x, (-l.b.Y * 0.5 + 0.22 * z) * -x)
			l.stell(i, c)
			if x > 0 then l.stell(3, c) end
		end
	end)
end

-- ---------- 4 Hasenohren: eins steht, eins knickt um ----------
HUT[4] = function(h: Zeichner)
	local FELL, ROSA = C(240, 236, 228), C(255, 128, 166)
	h.zug(CF(-0.24, -0.02, 0.05) * W(0, 0.1, 0.13))
	h.t("e", V(0.36, 1.3, 0.22), CF(0, 0.56, 0), FELL, M.Carpet)
	h.t("e", V(0.2, 0.96, 0.12), CF(0, 0.56, -0.07), ROSA, M.Leather)
	h.zug(CF(0.24, -0.02, 0.05) * W(0, -0.1, -0.16))
	h.t("e", V(0.36, 0.94, 0.22), CF(0, 0.38, 0), FELL, M.Carpet)
	h.t("e", V(0.2, 0.66, 0.12), CF(0, 0.38, -0.07), ROSA, M.Leather)
	h.zug(CF(0.03, 0.74, -0.02) * W(-0.35, 0, -1.9), 2)
	h.t("e", V(0.34, 0.66, 0.2), CF(0, 0.22, 0), FELL, M.Carpet)
	h.t("e", V(0.18, 0.44, 0.1), CF(0, 0.22, 0.07), ROSA, M.Leather)
	h.fest()
	haarreif(h, FELL, M.Carpet, 0.18)
	for _, x in { -1, 1 } do h.t("e", V(0.26, 0.2, 0.26), CF(0.24 * x, 0.03, 0.03), FELL, M.Carpet) end
	-- Karotte am Reif
	h.t("e", V(0.15, 0.42, 0.15), CF(-0.02, 0.17, -0.12) * W(0, 0, 1.15), C(255, 132, 36))
	for i = 0, 1 do h.t("e", V(0.07, 0.24, 0.07), CF(0.22 + 0.03 * i, 0.27 - 0.1 * i, -0.12) * W(0, 0, -0.8 - 0.7 * i), C(84, 178, 70)) end
	h.bewegt(function(l: Leben)
		for i, x in { -1, 1 } do
			l.stell(i, neig(l, 1.1) * W(-l.b.Y * 0.5 + 0.04 * sin(l.t * 1.4 + i), 0, (0.18 * zuck(l.t + i * 2.3, 5.1 + i) - l.b.Y * 0.25) * x))
		end
		l.stell(3, W(0, 0, l.b.Y * 1.6 + l.b.Z * 0.8 + 0.1 * sin(l.t * 1.8)))
	end)
end

-- ---------- 5 Bärenohren: Teddy mit genähtem Flicken und Fliege ----------
HUT[5] = function(h: Zeichner)
	local BRAUN, HELL = C(142, 86, 46), C(232, 178, 122)
	for _, x in { -1, 1 } do
		h.zug(CF(0.42 * x, -0.17, 0.02) * W(0, -0.15 * x, -0.42 * x))
		h.t("e", V(0.58, 0.58, 0.3), CF(0, 0.18, 0), BRAUN, M.Carpet)
		h.t("e", V(0.36, 0.36, 0.16), CF(0, 0.17, -0.1), HELL, M.Leather)
	end
	-- Flicken am rechten Ohr, mit zwei Stichen angenäht
	h.t("e", V(0.24, 0.24, 0.1), CF(0.17, 0.32, -0.1) * W(0.3, -0.4, 0), C(92, 150, 220), M.Leather)
	for i = 0, 1 do h.t("e", V(0.2, 0.035, 0.05), CF(0.185, 0.335, -0.145) * W(0.3, -0.4, PI / 4 + i * PI / 2), CREME) end
	h.fest()
	haarreif(h, BRAUN, M.Carpet, 0.2)
	for _, x in { -1, 1 } do h.t("e", V(0.34, 0.26, 0.16), CF(0.17 * x, 0.15, -0.08) * W(0, 0, 0.22 * x), ROT, M.Leather) end
	h.t("k", V(0.14, 0.14, 0.14), CF(0, 0.15, -0.11), C(255, 120, 100), M.Leather)
	for _, x in { -1, 1 } do h.t("k", V(0.06, 0.06, 0.06), CF(0.2 * x, 0.18, -0.165), WEISS) end
	h.bewegt(function(l: Leben)
		for i, x in { -1, 1 } do
			local z = zuck(l.t + i * 2.1, 3.7 + i * 1.3)
			l.stell(i, W(l.b.Z * 0.6 + 0.2 * z, 0, (l.b.Y * 0.5 - 0.2 * z) * x))
		end
	end)
end

-- ---------- 6 Einhorn: Horn mit goldener Spirale, Öhrchen, bunte Mähne ----------
HUT[6] = function(h: Zeichner)
	local PERL = C(246, 240, 250)
	local horn = CF(0, -0.06, -0.3) * W(-0.42, 0, 0)
	kegel(h, horn, 0.25, 1.36, 0.25, { 0.42, 0.82, 1.22 }, { PERL, PERL, C(255, 222, 242) }, nil, 0.15)
	-- Mähne: vier Locken über den Hinterkopf
	for i, f in { C(255, 128, 190), C(255, 190, 120), C(168, 116, 255), C(96, 190, 255) } do
		h.zug(CF(0, -0.62, 0.03) * W(0.02 + (i - 1) * 0.5, 0, 0) * CF(0, 0.68, 0))
		h.t("e", V(0.36, 0.44, 0.58), CF(0.05 * (if i % 2 == 0 then -1 else 1), 0.03, 0.08) * W(-0.3, 0, 0), f, M.Leather)
	end
	for _, x in { -1, 1 } do
		h.zug(CF(0.36 * x, -0.1, 0.02) * W(0, -0.2 * x, -0.3 * x))
		h.t("e", V(0.24, 0.54, 0.18), CF(0, 0.16, 0), PERL, M.Leather)
		h.t("e", V(0.12, 0.34, 0.08), CF(0, 0.16, -0.07), PINK, M.Leather)
	end
	h.fest()
	-- goldene Windungen: schräge Scheiben, von denen nur der Rand aus dem Horn schaut
	for i, y in { 0.3, 0.62, 0.94 } do
		local d = 0.5 * (1 - y / 1.36) + 0.04
		h.t("z", V(0.06, d, d), horn * CF(0, y, 0) * W(0.3, 0, 0) * STEHT, GOLD, M.Foil, 0.25)
	end
	h.bewegt(function(l: Leben)
		for i = 1, 4 do l.stell(i, W(l.b.Z * 0.3 * i + 0.05 * sin(l.t * 2 - i), 0, (0.09 * sin(l.t * 1.6 - i * 0.9) - l.b.X) * (0.6 + 0.2 * i))) end
		for i, x in { -1, 1 } do l.stell(4 + i, W(l.b.Z * 0.5, 0, (l.b.Y * 0.5 - 0.22 * zuck(l.t + i * 1.9, 4.1 + i)) * x)) end
	end)
	h.licht(function(l: Leben)
		-- ein Schimmer läuft die Windungen hinauf
		for i = 12, 14 do l.farbe(i, l.grund[i]:Lerp(C(255, 250, 220), 0.85 * math.max(0, sin(l.t * 2.4 - i * 0.9)) ^ 4)) end
	end)
end

-- ---------- 7 Krone: Goldreif, Samt, fünf Blätter mit Edelsteinen ----------
HUT[7] = function(h: Zeichner)
	h.zug(CF(0, -0.1, REIF_Z))
	h.t("z", V(0.26, 1.5, 1.5), CF(0, -0.05, 0) * STEHT, GOLD, M.Foil, 0.22)
	h.t("e", V(1.36, 0.9, 1.36), CF(0, 0.04, 0), C(150, 18, 44), M.Leather)
	for i = 0, 4 do h.t("e", V(0.46, 0.82, 0.14), rund(i * 2 * PI / 5, 0.71, 0.22, 0.14), C(255, 194, 64), M.Foil, 0.22) end
	h.t("z", V(0.07, 1.58, 1.58), CF(0, -0.16, 0) * STEHT, C(255, 206, 96), M.Foil, 0.25)
	local STEIN = { C(255, 40, 66), C(70, 200, 255), C(120, 255, 120), C(255, 120, 240), C(255, 226, 90) }
	for i = 0, 4 do h.t("k", V(0.18, 0.18, 0.18), rund(i * 2 * PI / 5, 0.78, 0.64), STEIN[i + 1], M.Neon) end
	h.t("e", V(0.28, 0.2, 0.14), CF(0, -0.03, -0.75), C(255, 40, 66), M.Neon)
	h.bewegt(function(l: Leben) lose(l, 1) end)
	h.licht(function(l: Leben)
		for i = 9, 14 do l.farbe(i, l.grund[i]:Lerp(WEISS, 0.75 * math.max(0, sin(l.t * 2.6 - i * 1.25)) ^ 3)) end
	end)
end

-- ---------- 8 Partyhut: bunter Kegel, Lametta-Bommel ----------
HUT[8] = function(h: Zeichner)
	h.zug(CF(0, -0.04, 0) * W(0.04, 0, -0.12))
	kegel(h, CF(), 0.54, 1.24, 0.54, { 0.3, 0.7, 1.06, 1.36 }, { false, GELB, PINK, WEISS } :: { any }, nil, 0.05)
	h.zug(CF(0, 1.2, 0), 1)
	h.t("k", V(0.3, 0.3, 0.3), CF(), nil, M.Neon)
	for i = 0, 2 do h.t("e", V(0.07, 0.56, 0.07), W(0, i * 1.05, 0) * W(0, 0, 0.5 + i * 0.55), GOLD, M.Foil, 0.3) end
	h.fest(1)
	h.t("e", V(1.26, 0.26, 1.26), CF(0, 0.02, 0), WEISS, M.Leather)
	for i, e in { { 0.35, 0.3 }, { -0.6, 0.62 }, { 2.4, 0.35 }, { 4, 0.6 }, { 0.5, 0.86 } } do
		h.t("k", V(0.13, 0.13, 0.13), rund(e[1], 0.52 * (1 - e[2] / 1.24) - 0.015, e[2]), if i % 2 == 0 then C(80, 220, 255) else C(255, 90, 90))
	end
	h.bewegt(function(l: Leben)
		lose(l, 1, 0.35)
		l.stell(2, neig(l, 1.8) * W(0.06 * sin(l.t * 3), l.t * 0.5, -l.b.Y * 0.4))
	end)
end

-- Leuchtring aus Walzen, die sich an den Enden überlappen
local function ring(h: Zeichner, n: number, r: number, dick: number, luecke: number?, f: { Color3 }?)
	for i = 0, n - 1 do
		h.t("z", V(2 * r * math.tan(PI / n) * (luecke or 1.1), dick, dick), rund(i * 2 * PI / n, r, 0), if f then f[i % #f + 1] else nil, M.Neon)
	end
end

-- ---------- 9 Heiligenschein ----------
HUT[9] = function(h: Zeichner)
	h.zug(CF(0, 0.54, 0.02) * W(-0.24, 0, 0)) -- vorn etwas tiefer: So sieht man auch von vorn einen Ring
	ring(h, 14, 0.66, 0.13, 1.12, { C(255, 190, 40), C(255, 206, 84) })
	h.bewegt(function(l: Leben)
		l.stell(1, CF(-l.b.X * 0.2, 0.07 * sin(l.t * 1.7) + l.b.Y * 0.5, l.b.Z * 0.2) * neig(l, 0.5) * W(0.05 * sin(l.t * 1.1), 0, 0.06 * sin(l.t * 0.8)) * W(0, l.t * 0.5, 0))
	end)
	h.licht(function(l: Leben)
		-- ein heller Punkt läuft im Kreis
		for i = 1, 14 do
			local d = abs((i - l.t * 5) % 14 - 7) / 7
			l.farbe(i, l.grund[i]:Lerp(C(255, 246, 206), clamp(d * 3 - 2, 0, 1)))
		end
	end)
end

-- ---------- 10 Propeller: bunte Mütze mit Schirm ----------
HUT[10] = function(h: Zeichner)
	local mitte = CF(0, -0.3, 0.02)
	h.t("k", V(1.38, 1.38, 1.38), mitte, nil, M.Leather)
	h.t("z", V(0.34, 1.41, 1.41), mitte, GELB, M.Leather)
	h.t("z", V(0.34, 1.405, 1.405), mitte * VORN, C(236, 70, 70), M.Leather)
	h.t("e", V(1.3, 0.3, 1.08), CF(0, -0.17, -0.54) * W(-0.1, 0, 0), C(236, 70, 70), M.Leather)
	h.zug(CF(0, 0.66, 0.02))
	for i = 0, 2 do h.t("e", V(0.24, 0.06, 0.78), W(0, i * 2 * PI / 3, 0) * CF(0, 0, -0.38) * W(0, 0, 0.45), if i == 0 then GELB elseif i == 1 then C(236, 70, 70) else C(90, 190, 255), nil, 0.08) end
	h.t("k", V(0.2, 0.2, 0.2), CF(), nil, M.Neon)
	for i = 0, 2 do h.t("k", V(0.09, 0.09, 0.09), W(0, i * 2 * PI / 3, 0) * CF(0, 0, -0.74), nil, M.Neon) end
	h.fest()
	h.t("z", V(0.34, 0.08, 0.08), CF(0, 0.5, 0.02) * STEHT, STAHL, M.Metal)
	h.t("e", V(0.3, 0.12, 0.3), CF(0, 0.39, 0.02), SCHWARZ)
	h.bewegt(function(l: Leben)
		-- im Stand gemütlich, beim Laufen und Springen schnell – mit Schwung, nicht schlagartig
		l.dreh += (3.2 + l.tempo * 0.9 + math.max(0, l.b.Y) * 30 - l.dreh) * (1 - exp(-l.dt * 2.5))
		l.phase = (l.phase + l.dreh * l.dt) % (2 * PI)
		l.stell(1, W(0, l.phase, 0))
	end)
end

-- ---------- 11 Zylinder: ab und zu guckt ein Kaninchen heraus ----------
HUT[11] = function(h: Zeichner)
	local STOFF = C(44, 46, 60)
	h.zug(CF(0, -0.1, 0) * W(0, 0, -0.06))
	h.t("e", V(1.86, 0.15, 1.7), CF(0, 0.02, 0), STOFF, M.Leather)
	h.t("z", V(0.86, 1.06, 1.06), CF(0, 0.42, 0) * STEHT, STOFF, M.Leather)
	h.t("z", V(0.09, 1.16, 1.16), CF(0, 0.83, 0) * STEHT, STOFF, M.Leather)
	h.t("z", V(0.2, 1.09, 1.09), CF(0, 0.16, 0) * STEHT, nil, M.Neon)
	h.zug(CF(0, 0.5, 0), 1)
	h.t("e", V(0.5, 0.46, 0.46), CF(0, 0.02, 0), WEISS, M.Leather)
	for _, x in { -1, 1 } do h.t("e", V(0.15, 0.52, 0.12), CF(0.11 * x, 0.36, 0.04) * W(0, 0, -0.14 * x), WEISS, M.Leather) end
	for _, x in { -1, 1 } do h.t("k", V(0.08, 0.08, 0.08), CF(0.1 * x, 0.07, -0.2), SCHWARZ, nil, 0.2) end
	h.fest(1)
	h.t("q", V(0.3, 0.26, 0.05), CF(0, 0.16, -0.545), GOLD, M.Foil, 0.25)
	h.t("q", V(0.18, 0.14, 0.06), CF(0, 0.16, -0.55), STOFF)
	-- Spielkarte im Band
	h.t("q", V(0.24, 0.36, 0.03), rund(0.75, 0.55, 0.32, 0.05, -0.2), WEISS)
	h.t("q", V(0.09, 0.09, 0.04), rund(0.75, 0.555, 0.35, 0.05, -0.2 + PI / 4), ROT)
	h.bewegt(function(l: Leben)
		lose(l, 1, 0.45)
		-- alle 7 Sekunden für 2,4 Sekunden: hochkommen, umschauen, wieder weg
		local k = l.t % 7
		local hoch = clamp(k * 4, 0, 1) * clamp((2.4 - k) * 4, 0, 1)
		hoch = hoch * hoch * (3 - 2 * hoch)
		l.stell(2, CF(0, -0.32 + 0.72 * hoch, 0) * W(0, if hoch > 0 then 0.8 * sin(k * 2.6) else 0, 0))
	end)
end

-- ---------- 12 Kochmütze: Wolke mit Kochlöffel ----------
HUT[12] = function(h: Zeichner)
	h.t("z", V(0.44, 1.5, 1.5), CF(0, -0.06, REIF_Z) * STEHT, WEISS, M.Leather)
	h.zug(CF(0, 0.12, REIF_Z))
	h.t("e", V(1.4, 1.02, 1.4), CF(0, 0.42, 0), WEISS, M.Leather)
	for i = 0, 5 do h.t("k", V(1, 1, 1) * (if i % 2 == 0 then 0.84 else 0.74), rund(i * PI / 3, 0.5, if i % 2 == 0 then 0.32 else 0.42), if i % 2 == 0 then WEISS else C(250, 249, 242), M.Leather) end
	h.fest()
	reif(h, -0.22, 0.09, 1.55, nil, M.SmoothPlastic)
	h.t("z", V(0.86, 0.09, 0.09), CF(0.76, 0.2, -0.24) * W(0, 0, -0.14) * STEHT, C(176, 116, 62), M.Wood)
	h.t("e", V(0.26, 0.38, 0.12), CF(0.85, 0.72, -0.24) * W(0, 0, -0.14), C(196, 134, 76), M.Wood)
	for i = -1, 1 do h.t("e", V(0.05, 0.26, 0.06), CF(0, 0, REIF_Z) * rund(i * 0.42, 0.745, 0), C(204, 202, 192), M.Leather) end
	h.bewegt(function(l: Leben)
		-- wabbelt wie Pudding
		l.stell(1, CF(l.b.X * 0.25, l.b.Y * 0.35, l.b.Z * 0.25) * neig(l, 0.75) * W(0.015 * sin(l.t * 2.1), 0, 0.02 * sin(l.t * 1.7)))
	end)
end

-- ---------- 13 Cowboyhut: hochgebogene Krempe, Stern, Feder ----------
HUT[13] = function(h: Zeichner)
	local LEDER, HELL = C(150, 92, 48), C(172, 110, 60)
	h.zug(CF(0, -0.1, 0) * W(0.03, 0, 0))
	h.t("e", V(1.7, 0.16, 2.24), CF(0, 0, 0), LEDER, M.Leather)
	for _, x in { -1, 1 } do h.t("e", V(0.8, 0.13, 1.9), CF(0.78 * x, 0.15, 0) * W(0, 0, 0.62 * x), LEDER, M.Leather) end
	-- Kopf: oben zwei breite Wülste, dazwischen der dunkle Kniff
	for _, x in { -1, 1 } do h.t("e", V(0.8, 1.24, 1.18), CF(0.13 * x, 0.18, 0.02), HELL, M.Leather) end
	h.t("e", V(0.13, 0.34, 0.86), CF(0, 0.63, 0.02), C(96, 56, 28), M.Leather)
	h.t("z", V(0.15, 1.08, 1.08), CF(0, 0.13, 0.02) * STEHT, C(64, 34, 20), M.Leather)
	for i = 0, 2 do h.t("e", V(0.42, 0.13, 0.08), CF(0, 0.16, -0.54) * W(0, 0, i * PI / 3), GOLD, M.Foil, 0.25) end
	h.zug(CF(0.52, 0.14, 0.12), 1)
	h.t("e", V(0.09, 0.66, 0.2), CF(0.05, 0.3, 0.06) * W(0.3, 0, -0.16), ROT, M.Leather)
	h.t("e", V(0.1, 0.36, 0.12), CF(0.055, 0.46, 0.115) * W(0.3, 0, -0.16), WEISS, M.Leather)
	h.bewegt(function(l: Leben)
		lose(l, 1)
		l.stell(2, neig(l, 1.1) * W(0.07 * sin(l.t * 2.2), 0, 0.03 * sin(l.t * 1.5)))
	end)
end

-- ---------- 14 Irokese: Kamm aus Licht, eine Welle läuft hindurch ----------
HUT[14] = function(h: Zeichner)
	local mitte = CF(0, -0.52, 0.12)
	local LANG = { 0.62, 0.86, 1.04, 1.12, 1.08, 0.98, 0.84, 0.68, 0.52 }
	for i = 1, 9 do
		h.zug(mitte * W(-1.02 + (i - 1) * 0.33, 0, 0) * CF(0, 0.68, 0))
		h.t("e", V(0.2, LANG[i] * 1.16, 0.32), CF(0, LANG[i] * 0.24, 0) * W(0.22, 0, 0), nil, M.Neon)
	end
	h.fest()
	h.t("z", V(0.28, 1.46, 1.46), mitte, SCHWARZ, M.Metal)
	for i = 0, 3 do
		h.t("k", V(0.13, 0.13, 0.13), mitte * W(-0.62 + (i // 2) * 1.1, 0, 0) * CF(if i % 2 == 0 then -0.14 else 0.14, 0.68, 0), STAHL, M.Metal, 0.15)
	end
	h.bewegt(function(l: Leben)
		for i = 1, 9 do l.stell(i, W(l.b.Z * 0.7, 0, 0.12 * sin(l.t * 3.4 - i * 0.6) - l.b.X * 0.7)) end
	end)
	h.licht(function(l: Leben)
		for i = 1, 9 do l.farbe(i, l.grund[i]:Lerp(WEISS, 0.55 * math.max(0, sin(l.t * 3.4 - i * 0.6)) ^ 2)) end
	end)
end

-- Horn aus drei Eiern entlang eines Bogens: von p1 über p2 und p3 nach p4, wird dabei dünner
local function horn(h: Zeichner, p: { Vector3 }, dick: { number }, f: { Color3 }, m: { Enum.Material }, glanz: number)
	for i = 1, 3 do
		local a, b = p[i], p[i + 1]
		h.t("e", V(dick[i], dick[i], (b - a).Magnitude * 1.62), CFrame.lookAt((a + b) / 2, b), f[i], m[i], glanz)
	end
end

-- ---------- 15 Wikingerhelm ----------
HUT[15] = function(h: Zeichner)
	local BRONZE, BEIN = C(214, 150, 60), C(240, 224, 188)
	h.zug(CF(0, -0.28, 0.01))
	h.t("k", V(1.4, 1.4, 1.4), CF(), C(122, 132, 152), M.Metal, 0.12)
	h.t("z", V(0.26, 1.56, 1.56), CF(0, 0.07, REIF_Z) * STEHT, BRONZE, M.Metal, 0.12)
	for _, x in { -1, 1 } do
		horn(h, { V(0.66 * x, 0.2, 0), V(1.02 * x, 0.28, -0.02), V(1.22 * x, 0.55, -0.06), V(1.2 * x, 0.89, -0.12) }, { 0.36, 0.29, 0.19 }, { BEIN, BEIN, C(120, 92, 66) }, { M.SmoothPlastic, M.SmoothPlastic, M.SmoothPlastic }, 0.06)
	end
	h.t("z", V(0.17, 1.45, 1.45), CF(), BRONZE, M.Metal, 0.12)
	h.t("z", V(0.17, 1.445, 1.445), VORN, BRONZE, M.Metal, 0.12)
	for _, x in { -1, 1 } do h.t("z", V(0.14, 0.44, 0.44), CF(0.78 * x, 0.21, 0) * W(0, 0, 0.2 * x), BRONZE, M.Metal, 0.12) end
	h.t("e", V(0.12, 0.42, 0.14), CF(0, -0.1, -0.82), BRONZE, M.Metal, 0.12)
	h.t("k", V(0.2, 0.2, 0.2), CF(0, 0.74, 0), BRONZE, M.Metal, 0.2)
	h.bewegt(function(l: Leben) lose(l, 1, 0.3) end)
end

-- Stern aus zwei gekreuzten Eiern
local function stern(h: Zeichner, c: CFrame, g: number, f: Color3)
	for i = 0, 1 do h.t("e", V(g, g * 0.3, 0.06), c * W(0, 0, 0.3 + i * PI / 2), f, M.Neon) end
end

-- ---------- 16 Zauberhut: geknickte Spitze, Sterne und Mond ----------
HUT[16] = function(h: Zeichner)
	local SAMT, HELL = C(82, 46, 176), C(108, 66, 210)
	h.zug(CF(0, -0.1, 0))
	h.t("e", V(2.16, 0.16, 2.06), CF(0, 0, 0), SAMT, M.Leather)
	h.t("e", V(1.08, 1.16, 1.08), CF(), SAMT, M.Leather)
	h.t("e", V(0.8, 1.9, 0.8), CF(), HELL, M.Leather)
	h.t("z", V(0.17, 1.08, 1.08), CF(0, 0.12, 0) * STEHT, GOLD, M.Foil, 0.2)
	h.zug(CF(0, 0.74, 0.02), 1)
	h.t("e", V(0.5, 0.78, 0.5), CF(0.05, 0.2, 0.1) * W(0.42, 0, -0.2), HELL, M.Leather)
	h.zug(CF(0.12, 0.46, 0.24), 2)
	h.t("e", V(0.3, 0.62, 0.3), CF(0.08, 0.12, 0.18) * W(1.0, 0, -0.4), HELL, M.Leather)
	h.t("k", V(0.2, 0.2, 0.2), CF(0.17, 0.27, 0.42), GELB, M.Neon)
	h.fest(1)
	stern(h, rund(0.55, 0.42, 0.52, -0.42), 0.26, GELB)
	stern(h, rund(-1.5, 0.45, 0.42, -0.4), 0.24, GELB)
	-- Mondsichel: helle Scheibe, eine dunkle davor
	h.t("e", V(0.32, 0.32, 0.08), rund(-0.36, 0.42, 0.48, -0.42), C(255, 236, 170), M.Neon)
	h.t("e", V(0.27, 0.27, 0.1), rund(-0.22, 0.425, 0.53, -0.42), HELL, M.Leather)
	h.bewegt(function(l: Leben)
		lose(l, 1, 0.4)
		l.stell(2, neig(l, 1.1) * W(0.05 * sin(l.t * 1.5), 0, 0.05 * sin(l.t * 1.1)))
		l.stell(3, neig(l, 1.6) * W(-l.b.Y * 1.2 + 0.1 * sin(l.t * 1.9), 0, 0.12 * sin(l.t * 1.3)))
	end)
	h.licht(function(l: Leben)
		for i = 8, 11 do l.farbe(i, l.grund[i]:Lerp(C(255, 252, 226), 0.5 + 0.5 * sin(l.t * 3 + i // 2 * 2.6))) end
		l.farbe(7, l.grund[7]:Lerp(C(150, 230, 255), 0.5 + 0.5 * sin(l.t * 2.2)))
	end)
end

-- ---------- 17 Pilz: Fliegenpilz mit Kind ----------
HUT[17] = function(h: Zeichner)
	local KAPPE = C(222, 40, 44)
	h.zug(CF(0, -0.15, 0))
	h.t("e", V(1.86, 1.16, 1.86), CF(0, 0.24, 0), KAPPE, nil, 0.1)
	h.t("e", V(1.74, 0.42, 1.74), CF(0, -0.02, 0), CREME, M.Leather) -- Lamellen
	for i, e in { { 0.2, 0.62, 0.34 }, { -0.85, 0.7, 0.28 }, { 1.35, 0.6, 0.32 }, { 2.4, 0.78, 0.3 }, { 3.6, 0.62, 0.34 }, { 4.75, 0.72, 0.26 }, { 0, 0.02, 0.3 } } do
		-- Tupfen liegen auf der Haut der Kappe: Höhe aus dem Abstand zur Mitte
		local r = e[2]
		local y = 0.58 * math.sqrt(1 - (r / 0.93) ^ 2)
		local kipp = math.atan2(r / (0.93 * 0.93), y / (0.58 * 0.58))
		h.t("e", V(e[3], 0.09, e[3]), rund(e[1], r, 0.24 + y, kipp), WEISS, M.Leather)
	end
	h.zug(CF(0.4, 0.68, -0.26) * W(-0.3, 0, -0.5), 1)
	h.t("e", V(0.5, 0.36, 0.5), CF(0, 0.42, 0), KAPPE, nil, 0.1)
	h.t("e", V(0.2, 0.58, 0.2), CF(0, 0.18, 0), CREME, M.Leather)
	for i = 0, 1 do h.t("e", V(0.12, 0.08, 0.12), CF(-0.08 + 0.18 * i, 0.55 - 0.02 * i, -0.13 + 0.1 * i) * W(-0.5, 0, 0), WEISS, M.Leather) end
	h.bewegt(function(l: Leben)
		l.stell(1, CF(0, math.max(-0.02, l.b.Y * 0.35), 0) * neig(l, 0.35) * W(0.02 * sin(l.t * 1.6), 0, 0.03 * sin(l.t * 1.2)))
		l.stell(2, CF(0, math.max(-0.03, l.b.Y * 0.3), 0) * neig(l, 1.2) * W(0, 0, 0.07 * sin(l.t * 1.9 + 1)))
	end)
end

-- ---------- 18 Kopfhörer: Muscheln pumpen im Takt ----------
HUT[18] = function(h: Zeichner)
	h.t("z", V(0.24, 1.52, 1.52), CF(0, -0.49, 0.06) * VORN, SCHWARZ, nil, 0.08)
	for _, x in { -1, 1 } do
		h.zug(CF(0.8 * x, -0.54, 0.06))
		h.t("z", V(0.2, 0.7, 0.7), CF(0.06 * x, 0, 0), SCHWARZ, nil, 0.12)
		h.t("z", V(0.06, 0.56, 0.56), CF(0.165 * x, 0, 0), nil, M.Neon)
		h.t("e", V(0.14, 0.4, 0.4), CF(0.18 * x, 0, 0), STAHL, M.Metal, 0.2)
		h.t("e", V(0.2, 0.62, 0.62), CF(-0.07 * x, 0, 0), C(70, 74, 92), M.Leather)
	end
	h.fest()
	h.t("z", V(0.07, 1.56, 1.56), CF(0, -0.49, 0.06) * VORN, nil, M.Neon)
	h.t("e", V(0.86, 0.16, 0.34), CF(0, 0.24, 0.06), C(70, 74, 92), M.Leather)
	-- Mikrofon neben dem Kinn, unterhalb der Augen
	h.t("z", V(0.56, 0.05, 0.05), CFrame.lookAt(V(-0.8, -0.86, -0.28), V(-0.6, -1.0, -0.72)) * VORN, STAHL, M.Metal)
	h.t("e", V(0.16, 0.16, 0.22), CF(-0.62, -0.98, -0.6), SCHWARZ, M.Leather)
	h.bewegt(function(l: Leben)
		-- 112 Schläge in der Minute
		local k = l.t * 112 / 60 % 1
		local schlag = exp(-k * 7)
		for i, x in { -1, 1 } do l.stell(i, CF(0.05 * schlag * x, 0, 0) * W(0.02 * sin(l.t * 11.7), 0, 0)) end
	end)
	h.licht(function(l: Leben)
		local k = exp(-(l.t * 112 / 60 % 1) * 5)
		for _, i in { 3, 7, 10 } do l.farbe(i, l.grund[i]:Lerp(WEISS, 0.6 * k):Lerp(SCHWARZ, 0.3 * (1 - k))) end
	end)
end

-- ---------- 19 Teufelshörner: glühende Spitzen, Funken steigen auf ----------
HUT[19] = function(h: Zeichner)
	local TIEF, GLUT = C(176, 16, 26), C(255, 70, 30)
	for _, x in { -1, 1 } do
		horn(h, { V(0.26 * x, -0.1, -0.22), V(0.42 * x, 0.22, -0.26), V(0.52 * x, 0.52, -0.2), V(0.44 * x, 0.84, -0.12) }, { 0.36, 0.28, 0.18 }, { TIEF, C(206, 22, 30), GLUT }, { M.SmoothPlastic, M.SmoothPlastic, M.Neon }, 0.16)
	end
	for _, x in { -1, 1 } do
		h.t("z", V(0.1, 0.44, 0.44), CFrame.lookAt(V(0.3 * x, -0.02, -0.23), V(0.42 * x, 0.22, -0.26)) * VORN, SCHWARZ, M.Metal, 0.1)
		h.t("z", V(0.05, 0.32, 0.32), CFrame.lookAt(V(0.415 * x, 0.2, -0.26), V(0.46 * x, 0.34, -0.24)) * VORN, GLUT, M.Neon)
	end
	for i, x in { -1, 1 } do
		h.zug(CF(0.44 * x, 0.8, -0.12))
		h.t("k", V(1, 1, 1) * (0.11 - 0.02 * i), CF(), C(255, 150, 40), M.Neon)
	end
	h.bewegt(function(l: Leben)
		for i, x in { -1, 1 } do
			local k = (l.t * 0.55 + i * 0.5) % 1
			l.stell(i, CF((0.12 * sin(k * 9 + i) + l.b.X * k) * x, k * 0.75, l.b.Z * k))
		end
	end)
	h.licht(function(l: Leben)
		local k = 0.5 + 0.5 * sin(l.t * 2.6)
		for _, i in { 3, 6, 8, 10 } do l.farbe(i, C(214, 20, 16):Lerp(C(255, 146, 50), k)) end
		-- der Funke erlischt oben: er wird dunkel wie die Hörner
		for i = 1, 2 do l.farbe(10 + i, C(255, 190, 80):Lerp(TIEF, ((l.t * 0.55 + i * 0.5) % 1) ^ 2)) end
	end)
end

-- ---------- 20 Flammenkrone ----------
HUT[20] = function(h: Zeichner)
	local ROTGLUT, ORANGE, KERN = C(255, 60, 10), C(255, 124, 20), C(255, 214, 90)
	reif(h, -0.15, 0.28, 1.5, GOLD, M.Foil, 0.22)
	for i = 0, 5 do
		h.zug(CF(0, 0, REIF_Z) * rund(i * PI / 3, 0.66, -0.02))
		h.t("e", V(0.44, if i % 2 == 0 then 1.08 else 0.8, 0.26), CF(0, if i % 2 == 0 then 0.3 else 0.2, 0) * W(-0.1, 0, 0), if i % 2 == 0 then ROTGLUT else ORANGE, M.Neon)
		h.t("e", V(0.22, if i % 2 == 0 then 0.62 else 0.46, 0.16), CF(0, if i % 2 == 0 then 0.18 else 0.12, -0.1) * W(-0.1, 0, 0), KERN, M.Neon)
	end
	h.fest()
	reif(h, -0.26, 0.08, 1.57, C(96, 26, 12), M.Metal, 0.1)
	h.bewegt(function(l: Leben)
		for i = 1, 6 do
			-- zwei Takte übereinander, die nicht aufgehen: So wiederholt sich das Züngeln nicht sichtbar
			local a = sin(l.t * 7.3 + i * 2.1) * 0.6 + sin(l.t * 11.9 + i * 4.7) * 0.4
			local w = (i - 1) * PI / 3
			l.stell(i, CF(0, 0.09 * a - 0.03, 0) * W((l.b.Z * -cos(w) + l.b.X * sin(w)) * -0.9 + 0.05 * a, 0, 0.16 * sin(l.t * 5.1 + i * 1.7) + (l.b.Z * sin(w) + l.b.X * cos(w)) * -0.9))
		end
	end)
	h.licht(function(l: Leben)
		for i = 0, 5 do
			local a = 0.5 + 0.5 * sin(l.t * 8.1 + i * 2.6)
			l.farbe(2 + i * 2, l.grund[2 + i * 2]:Lerp(C(255, 160, 40), 0.55 * a))
		end
	end)
end

-- ---------- 21 Stirnband: Knoten hinten, zwei Bänder wehen im Lauf ----------
HUT[21] = function(h: Zeichner)
	local BAND, DUNKEL = C(210, 26, 34), C(150, 14, 24)
	-- hinten eine Scheibe eng am Helm, vorn ein Stück Band um das eckige Stirnblech, die Ecken mit Walzen gerundet
	local y0 = -0.27
	h.t("z", V(0.22, 1.34, 1.34), CF(0, y0, 0.03) * STEHT, BAND, M.Leather)
	h.t("q", V(0.94, 0.22, 0.5), CF(0, y0, -0.48), BAND, M.Leather)
	for _, x in { -1, 1 } do
		h.zug(CF(0.07 * x, y0, 0.74) * W(0, 0.22 * x, 0))
		h.t("e", V(0.2, 0.68, 0.06), CF(0, -0.28, 0), BAND, M.Leather)
		h.zug(CF(0, -0.52, 0), if x < 0 then 1 else 3)
		h.t("e", V(0.23, 0.66, 0.05), CF(0, -0.26, 0), BAND, M.Leather)
	end
	h.fest()
	for _, x in { -1, 1 } do h.t("e", V(0.24, 0.28, 0.2), CF(0.1 * x, y0, 0.71) * W(0, 0, 0.5 * x), DUNKEL, M.Leather) end
	-- Metallplatte mit Zeichen in der Leuchtfarbe
	h.t("e", V(0.7, 0.26, 0.16), CF(0, y0, -0.74), STAHL, M.Metal, 0.2)
	for i = 0, 1 do h.t("e", V(0.26, 0.08, 0.07), CF(0, y0, -0.82) * W(0, 0, 0.7 - 1.4 * i), nil, M.Neon) end
	for _, x in { -1, 1 } do h.t("z", V(0.22, 0.12, 0.12), CF(0.44 * x, y0, -0.7) * STEHT, BAND, M.Leather) end
	h.bewegt(function(l: Leben)
		-- Je schneller, desto waagerechter wehen die Bänder; die Welle läuft vom Knoten zur Spitze
		local hoch = clamp(-0.12 + l.b.Z * 3.6 - l.b.Y * 0.9, -0.1, 1.45)
		local kraft = 0.06 + 0.24 * clamp(l.tempo / 14, 0, 1)
		local takt = 3 + 6 * clamp(l.tempo / 14, 0, 1)
		l.phase += takt * l.dt
		for i = 0, 1 do
			local p = l.phase + i * 1.1
			l.stell(1 + i * 2, W(-hoch * (0.92 + 0.08 * i) + kraft * sin(p), 0, l.b.X * 1.2 + 0.05 * sin(p * 0.7)))
			l.stell(2 + i * 2, W(-hoch * 0.16 + kraft * 1.7 * sin(p - 1.3), 0, l.b.X * 0.6))
		end
	end)
end

-- ---------- 22 Weihnachtsmütze: Zipfel und Bommel schwingen ----------
HUT[22] = function(h: Zeichner)
	local STOFF, FELL = C(200, 24, 32), C(238, 235, 226)
	h.t("e", V(1.62, 0.44, 1.62), CF(0, -0.12, 0.02), FELL, M.Carpet)
	h.t("e", V(1.24, 1.24, 1.24), CF(0, 0.02, 0.02), STOFF, M.Leather)
	h.zug(CF(0.06, 0.46, 0.04))
	h.t("e", V(0.76, 0.84, 0.76), CF(0.12, 0.08, 0.05) * W(0.2, 0, -0.5), STOFF, M.Leather)
	h.zug(CF(0.3, 0.32, 0.12), 1)
	h.t("e", V(0.46, 0.82, 0.46), CF(0.2, 0.02, 0.08) * W(0.25, 0, -1.35), STOFF, M.Leather)
	h.zug(CF(0.5, -0.02, 0.18), 2)
	h.t("e", V(0.26, 0.5, 0.26), CF(0.04, -0.08, 0.02) * W(0.1, 0, 0.3), STOFF, M.Leather)
	h.t("k", V(0.42, 0.42, 0.42), CF(0.1, -0.36, 0.05), FELL, M.Carpet)
	h.fest()
	-- Stechpalme
	for _, x in { -1, 1 } do h.t("e", V(0.36, 0.17, 0.07), CF(-0.3 + 0.17 * x, 0.02, -0.74) * W(0, 0.38, 0.4 * x), C(40, 140, 62)) end
	for i, e in { V(-0.3, -0.03, -0.8), V(-0.23, 0.05, -0.8), V(-0.36, 0.06, -0.78) } do h.t("k", V(0.12, 0.12, 0.12), CF(e), if i == 1 then C(255, 60, 60) else C(230, 30, 40), nil, 0.15) end
	h.bewegt(function(l: Leben)
		l.stell(1, neig(l, 0.55) * W(0, 0, 0.03 * sin(l.t * 1.3)))
		l.stell(2, neig(l, 1.0) * W(0.05 * sin(l.t * 1.1), 0, l.b.Y * 1.1 + 0.05 * sin(l.t * 1.6)))
		l.stell(3, neig(l, -2.2) * W(0.07 * sin(l.t * 1.7), 0, l.b.Y * 1.3 + 0.1 * sin(l.t * 2.1)))
	end)
end

-- ---------- 23 Piratenhut: geschwungene Krempe mit Goldrand, Totenkopf, Feder ----------
HUT[23] = function(h: Zeichner)
	local STOFF = C(46, 42, 56)
	h.zug(CF(0, -0.12, 0))
	for i = 0, 1 do
		local c = rund(i * PI, 0.62, 0.2, 0.3)
		h.t("e", V(2.1, 0.92, 0.16), c, STOFF, M.Leather)
		h.t("e", V(2.2, 1.02, 0.09), c, GOLD, M.Foil, 0.2)
	end
	h.t("e", V(1.36, 0.96, 1.2), CF(0, 0.12, 0), STOFF, M.Leather)
	-- Totenkopf mit Knochen
	h.t("e", V(0.36, 0.34, 0.22), CF(0, 0.31, -0.79), WEISS)
	h.t("e", V(0.2, 0.16, 0.18), CF(0, 0.15, -0.76), WEISS)
	for _, x in { -1, 1 } do h.t("e", V(0.72, 0.09, 0.09), rund(0, 0.735, 0.16, 0.3, 0.55 * x), WEISS) end
	for _, x in { -1, 1 } do h.t("e", V(0.1, 0.11, 0.06), CF(0.08 * x, 0.3, -0.885), SCHWARZ) end
	h.zug(CF(0.72, 0.24, 0.05), 1)
	h.t("e", V(0.16, 0.9, 0.34), CF(0.08, 0.36, 0.16) * W(0.42, 0, -0.2), ROT, M.Leather)
	h.t("e", V(0.14, 0.52, 0.26), CF(0.14, 0.66, 0.36) * W(0.95, 0, -0.2), C(238, 80, 70), M.Leather)
	h.fest(1)
	h.t("k", V(0.18, 0.18, 0.18), CF(0.72, 0.24, -0.1), GOLD, M.Foil, 0.3)
	h.bewegt(function(l: Leben)
		lose(l, 1)
		l.stell(2, neig(l, 1.4) * W(0.08 * sin(l.t * 1.9), 0, 0.05 * sin(l.t * 1.3)))
	end)
end

-- ---------- 24 Glaskuppel: Raumhelm als Goldfischglas ----------
HUT[24] = function(h: Zeichner)
	h.t("k", V(2.1, 2.1, 2.1), CF(0, -0.44, 0), C(150, 214, 255), M.Glass, 0.05, 0.76)
	h.t("z", V(0.2, 1.6, 1.6), CF(0, -1.22, 0) * STEHT, C(176, 186, 206), M.Metal, 0.15)
	h.t("z", V(0.07, 1.66, 1.66), CF(0, -1.2, 0) * STEHT, nil, M.Neon)
	h.zug(CF(0, 0.26, 0))
	h.t("e", V(0.15, 0.2, 0.34), CF(-0.5, 0, 0), C(255, 126, 30), nil, 0.15)
	h.zug(CF(-0.5, 0, 0.13), 1)
	h.t("e", V(0.04, 0.24, 0.2), CF(0, 0.02, 0.09), C(255, 178, 70))
	h.fest(1)
	h.t("e", V(0.05, 0.12, 0.14), CF(-0.5, 0.11, 0.02), C(255, 178, 70))
	for _, x in { -1, 1 } do h.t("k", V(0.055, 0.055, 0.055), CF(-0.5 + 0.06 * x, 0.03, -0.1), SCHWARZ) end
	-- drei Luftblasen
	for i = 1, 3 do
		h.zug(CF(0.24 * cos(i * 2.1), 0.14, 0.3 * sin(i * 2.1)))
		h.t("k", V(1, 1, 1) * (0.07 + 0.02 * i), CF(), C(206, 238, 255), nil, 0.2) -- undurchsichtig: Durchsichtiges hinter Glas zeichnet Roblox nicht
	end
	h.fest()
	-- Lichtreflexe auf dem Glas
	h.t("e", V(0.06, 0.5, 0.2), CF(0, -0.44, 0) * W(0, 0.75, 0) * W(0.62, 0, 0) * CF(0, 0, -1.035) * W(0, PI / 2, 0), WEISS, M.Neon)
	h.t("e", V(0.05, 0.16, 0.12), CF(0, -0.44, 0) * W(0, 0.75, 0) * W(0.18, 0, 0) * CF(0, 0, -1.035) * W(0, PI / 2, 0), WEISS, M.Neon)
	h.t("z", V(0.3, 0.12, 0.12), CF(0, 0.68, 0) * STEHT, C(176, 186, 206), M.Metal, 0.15)
	h.bewegt(function(l: Leben)
		-- der Fisch schwimmt Kreise, mal schneller, mal langsamer
		local w = l.t * 1.1 + 0.5 * sin(l.t * 0.7)
		l.stell(1, CF(l.b.X * 0.2, 0.05 * sin(l.t * 1.9) + clamp(l.b.Y * 0.25, -0.06, 0.1), l.b.Z * 0.2) * W(0, -w, 0.06 * sin(l.t * 2.3)))
		l.stell(2, W(0, 0.6 * sin(l.t * 9), 0))
		for i = 1, 3 do
			local k = (l.t * (0.28 + 0.05 * i) + i * 0.37) % 1
			l.stell(2 + i, CF(0.04 * sin(k * 14 + i), k * 0.3, 0.04 * cos(k * 11)))
		end
	end)
end

-- ---------- 25 Leuchtring: zwei Ringe, die gegeneinander kreisen ----------
HUT[25] = function(h: Zeichner)
	local LICHT = C(20, 236, 255)
	h.zug(CF(0, 0.42, 0) * W(-0.2, 0, 0.16))
	ring(h, 8, 0.9, 0.12, 0.84, { LICHT })
	h.zug(CF(0, 0.42, 0) * W(-0.2, 0, 0.16))
	for i = 0, 2 do
		h.t("k", V(0.22, 0.22, 0.22), rund(i * 2 * PI / 3, 0.62, 0), WEISS, nil, 0.3)
		h.t("z", V(0.05, 0.3, 0.3), rund(i * 2 * PI / 3, 0.62, 0) * STEHT, LICHT, M.Neon)
	end
	h.bewegt(function(l: Leben)
		local wiege = CF(0, 0.05 * sin(l.t * 1.5) + l.b.Y * 0.4, 0) * neig(l, 0.5) * W(0.07 * sin(l.t * 0.9), 0, 0.07 * cos(l.t * 0.9))
		l.phase += (1.1 + l.tempo * 0.12) * l.dt
		l.stell(1, wiege * W(0, l.phase, 0))
		l.stell(2, wiege * W(0, -l.phase * 1.4, 0))
	end)
	h.licht(function(l: Leben)
		for i = 1, 8 do l.farbe(i, LICHT:Lerp(C(120, 110, 255), 0.5 + 0.5 * sin(l.t * 2 + i * PI / 4))) end
	end)
end

-- ---------- 26 Stachelkrone: dunkles Eisen mit glühenden Spitzen ----------
HUT[26] = function(h: Zeichner)
	local EISEN, GLUT = C(58, 58, 72), C(255, 34, 20)
	reif(h, -0.15, 0.28, 1.5, EISEN, M.Metal, 0.12)
	for i = 0, 5 do
		local lang = i % 2 == 0
		local c, k = CF(0, 0, REIF_Z) * rund(i * PI / 3, 0.7, -0.14, 0.32), if lang then 1.25 else 1
		h.t("e", V(0.31, 0.88 * k, 0.26), c * CF(0, 0.28 * k, 0), EISEN, M.Metal, 0.12)
		h.t("e", V(0.18, 1.06 * k, 0.17), c * CF(0, 0.57 * k, 0), GLUT, M.Neon)
	end
	reif(h, -0.15, 0.08, 1.55, GLUT, M.Neon)
	h.licht(function(l: Leben)
		-- die Glut wandert im Kreis
		for i = 0, 5 do l.farbe(3 + i * 2, C(150, 8, 12):Lerp(C(255, 92, 40), 0.5 + 0.5 * sin(l.t * 3 - i * PI / 3))) end
		l.farbe(14, C(150, 8, 12):Lerp(C(255, 60, 30), 0.5 + 0.5 * sin(l.t * 1.5)))
	end)
end

-- ---------- 27 Mini-Rakete: schwebt auf ihrer Flamme ----------
HUT[27] = function(h: Zeichner)
	local WEISSBLECH, ROTLACK = C(232, 232, 236), C(214, 34, 36)
	h.zug(CF(0, 0.3, 0.02) * W(0, 0, -0.1))
	h.t("e", V(0.64, 1.44, 0.64), CF(0, 0.56, 0), WEISSBLECH, M.SmoothPlastic, 0.12)
	h.t("e", V(0.44, 0.66, 0.44), CF(0, 1.06, 0), ROTLACK, M.SmoothPlastic, 0.12)
	for i = 0, 2 do h.t("e", V(0.1, 0.62, 0.42), rund(i * 2 * PI / 3 + PI, 0.36, 0.14, 0) * W(-0.5, 0, 0), ROTLACK, M.SmoothPlastic, 0.12) end
	h.zug(CF(0, -0.08, 0), 1)
	h.t("e", V(0.32, 0.66, 0.32), CF(0, -0.1, 0), C(255, 110, 20), M.Neon)
	h.t("e", V(0.18, 0.42, 0.18), CF(0, -0.04, -0.09), C(255, 226, 120), M.Neon)
	h.fest(1)
	h.t("z", V(0.18, 0.36, 0.36), CF(0, -0.08, 0) * STEHT, SCHWARZ, M.Metal, 0.1)
	h.t("z", V(0.1, 0.36, 0.36), CF(0, 0.68, -0.29) * VORN, STAHL, M.Metal, 0.2)
	h.t("z", V(0.1, 0.26, 0.26), CF(0, 0.68, -0.305) * VORN, C(60, 170, 255), M.Neon)
	h.t("z", V(0.07, 0.635, 0.635), CF(0, 0.38, 0) * STEHT, ROTLACK)
	h.fest()
	h.t("z", V(0.12, 0.92, 0.92), CF(0, -0.02, 0) * STEHT, SCHWARZ, M.Metal, 0.1)
	h.t("z", V(0.06, 0.7, 0.7), CF(0, 0.03, 0) * STEHT, C(255, 150, 40), M.Neon)
	h.bewegt(function(l: Leben)
		l.stell(1, CF(0.015 * sin(l.t * 31), 0.06 * sin(l.t * 2.1) + math.max(-0.1, l.b.Y * 0.7), 0.012 * sin(l.t * 37)) * neig(l, 0.6) * W(0.03 * sin(l.t * 1.3), 0, 0.04 * sin(l.t * 1.7)))
		-- die Flamme schiebt sich aus der Düse heraus und wieder hinein; beim Laufen und Springen wird sie länger
		l.stell(2, CF(0, 0.1 - 0.1 * abs(sin(l.t * 13)) - 0.05 * sin(l.t * 23) - 0.006 * l.tempo, 0) * W(0.06 * sin(l.t * 17), 0, 0.06 * sin(l.t * 19)))
	end)
	h.licht(function(l: Leben)
		l.farbe(6, C(255, 80, 10):Lerp(C(255, 160, 40), 0.5 + 0.5 * sin(l.t * 15)))
		l.farbe(13, C(180, 60, 10):Lerp(C(255, 176, 60), 0.5 + 0.5 * sin(l.t * 13)))
	end)
end

-- ---------- 501 Anglerlaterne (nur aus dem Blech-Pass, Passmonat.luau): Maul eines Tiefseefischs, an der Angel baumelt ein Licht ----------
HUT[501] = function(h: Zeichner)
	local HAUT, RUECKEN, ZAHN, MAUL, LICHT = C(24, 74, 88), C(12, 42, 56), C(236, 232, 206), C(70, 14, 36), C(110, 255, 220)
	h.t("e", V(1.5, 1.12, 1.66), CF(0, 0.02, 0.06), HAUT, M.SmoothPlastic, 0.06) -- Kopf des Fischs
	h.t("e", V(1.3, 0.34, 0.9), CF(0, -0.16, -0.42), MAUL, M.SmoothPlastic) -- offenes Maul über den Augen
	-- die Angel: zwei Stücke, am Ende die Laterne
	h.zug(CF(0, 0.5, -0.1))
	h.t("z", V(0.78, 0.09, 0.09), CF(0, 0.3, -0.22) * W(0, PI / 2, 0) * W(0, 0, 0.94), RUECKEN, M.SmoothPlastic)
	h.zug(CF(0, 0.6, -0.44), 1)
	h.t("z", V(0.56, 0.06, 0.06), CF(0, -0.02, -0.26) * W(0, PI / 2, 0) * W(0, 0, -0.1), RUECKEN, M.SmoothPlastic)
	h.zug(CF(0, -0.05, -0.52), 2)
	h.t("k", V(0.32, 0.32, 0.32), CF(0, -0.2, 0), LICHT, M.Neon)
	h.fest()
	-- Glotzaugen und Zähne: in der Mitte lang, außen kurz
	for _, x in { -0.5, 0.5 } do h.t("k", V(0.3, 0.3, 0.3), CF(x, 0.18, -0.52), C(226, 255, 236), M.Neon) end
	for _, x in { -0.17, 0.17, -0.48, 0.48 } do
		h.t("e", V(0.14, if abs(x) < 0.3 then 0.34 else 0.26, 0.12), CF(x, -0.25, -0.87 + 0.6 * x * x) * W(0.12, 0, 0), ZAHN, M.SmoothPlastic, 0.05)
	end
	-- Rückenflosse und Seitenflossen
	h.t("e", V(0.1, 0.72, 0.86), CF(0, 0.5, 0.5) * W(-0.5, 0, 0), RUECKEN, M.SmoothPlastic)
	h.zug(CF(-0.7, 0.02, 0.24))
	h.t("e", V(0.56, 0.1, 0.46), CF(-0.2, 0.06, 0.1) * W(0, 0.3, -0.5), RUECKEN, M.SmoothPlastic)
	h.zug(CF(0.7, 0.02, 0.24))
	h.t("e", V(0.56, 0.1, 0.46), CF(0.2, 0.06, 0.1) * W(0, -0.3, 0.5), RUECKEN, M.SmoothPlastic)
	h.fest()
	h.bewegt(function(l: Leben)
		-- die Angel federt nach, die Laterne pendelt daran
		local t = l.t
		l.stell(1, W(clamp(l.b.Z * 0.7 + 0.05 * sin(t * 1.5), -0.4, 0.4), 0, clamp(-l.b.X * 0.7 + 0.06 * sin(t * 1.1), -0.4, 0.4)))
		l.stell(2, W(clamp(l.b.Z * 0.8 + 0.07 * sin(t * 1.5 - 0.7), -0.4, 0.4), 0, clamp(-l.b.X * 0.8 + 0.07 * sin(t * 1.1 - 0.7), -0.4, 0.4)))
		l.stell(3, W(clamp(l.b.Z * 1.6 + 0.14 * sin(t * 2.1), -0.8, 0.8), 0, clamp(-l.b.X * 1.6 + 0.12 * sin(t * 1.7), -0.8, 0.8)))
		for i = 4, 5 do l.stell(i, W(0, 0, (if i == 4 then -1 else 1) * (0.16 * sin(t * (3 + 0.3 * min(l.tempo, 14))) + 0.05))) end
	end)
	h.licht(function(l: Leben)
		l.farbe(5, LICHT:Lerp(C(30, 150, 190), 0.3 + 0.3 * sin(l.t * 2.3)))
	end)
end

-- ---------- 1001 Farbeimer (Laden): umgestülpt und etwas schief, unter dem Rand quillt Mint hervor und tropft ----------
HUT[1001] = function(h: Zeichner)
	local EMAIL, MINT, HELL, BLECH, HOLZ = C(246, 250, 248), C(112, 226, 184), C(150, 244, 208), C(172, 184, 190), C(236, 170, 80)
	h.zug(CF(0, -0.08, 0.02) * W(-0.1, 0, -0.15))
	-- Wand in drei Stufen, nach oben enger; die mittlere ist das Etikett
	h.t("z", V(0.34, 1.38, 1.38), CF(0, 0.02, 0) * STEHT, EMAIL, M.SmoothPlastic, 0.12)
	h.t("z", V(0.32, 1.29, 1.29), CF(0, 0.33, 0) * STEHT, MINT, M.SmoothPlastic, 0.1)
	h.t("z", V(0.3, 1.2, 1.2), CF(0, 0.62, 0) * STEHT, EMAIL, M.SmoothPlastic, 0.12)
	h.t("z", V(0.09, 1.26, 1.26), CF(0, 0.78, 0) * STEHT, BLECH, M.Metal, 0.15) -- Boden des Eimers, liegt jetzt oben
	h.t("z", V(0.1, 1.5, 1.5), CF(0, -0.15, 0) * STEHT, BLECH, M.Metal, 0.15) -- Rand
	-- Farbe: Wulst unter dem Rand, lange Nasen an den Seiten und hinten, vorn nur eine kurze (die Augen bleiben frei)
	h.t("z", V(0.1, 1.42, 1.42), CF(0, -0.24, 0) * STEHT, MINT, M.SmoothPlastic, 0.16)
	h.t("e", V(0.26, 0.86, 0.2), rund(-1.25, 0.69, -0.42), MINT, M.SmoothPlastic, 0.16)
	h.t("e", V(0.3, 0.42, 0.2), rund(0.86, 0.7, -0.24), HELL, M.SmoothPlastic, 0.16)
	h.t("e", V(0.24, 0.68, 0.2), rund(1.75, 0.69, -0.36), HELL, M.SmoothPlastic, 0.16)
	h.t("e", V(0.32, 1.02, 0.22), rund(2.75, 0.68, -0.5), MINT, M.SmoothPlastic, 0.16)
	-- Henkel: hängt am Rand und pendelt hinter dem Kopf
	h.zug(CF(0, -0.15, 0) * W(0.62, 0, 0), 1)
	for _, x in { -1, 1 } do h.t("q", V(0.05, 0.05, 1.06), CF(0.75 * x, 0, 0.5), BLECH, M.Metal) end
	h.t("z", V(1.46, 0.13, 0.13), CF(0, 0, 1.02), HOLZ, M.Wood)
	-- der Tropfen, der sich von der langen Nase löst
	h.zug(CF(0, 0, 0), 1)
	h.t("e", V(0.15, 0.2, 0.15), CF(0, 0, 0), HELL, M.SmoothPlastic, 0.16)
	h.fest()
	h.bewegt(function(l: Leben)
		lose(l, 1, 0.6)
		l.stell(2, W(clamp(l.b.Z * 1.6 + 0.05 * sin(l.t * 2.2), -0.7, 0.5), 0, 0))
		-- sammelt sich, fällt immer schneller, wartet dann unsichtbar im Eimer
		local k = l.t % 2.6
		local wo = rund(-1.25, 0.72, -0.8).Position
		l.stell(3, if k < 0.7 then CF(wo + V(0, 0.12 * (1 - k / 0.7), 0)) elseif k < 1.2 then CF(wo - V(0, 5.6 * (k - 0.7) ^ 2, 0)) else CF(0, 0.3, 0))
	end)
end

-- ---------- 1002 Grubenlampe (nur aus dem Laden, Kaufteile.luau): Grubenhelm mit Stirnlampe ----------
-- Die Lampe glimmt nur als Bild: kein Licht in der Welt, sie hilft niemandem beim Sehen (geprüft in tests/abgang.test.luau)
HUT[1002] = function(h: Zeichner)
	local HELM, SAUM, LEDER, MESSING = C(236, 160, 34), C(178, 108, 22), C(74, 50, 34), C(206, 164, 84)
	h.zug(CF(0, -0.1, 0))
	h.t("e", V(1.5, 1.02, 1.6), CF(0, 0, 0.02), HELM, M.SmoothPlastic, 0.1) -- Schale
	h.t("z", V(0.09, 1.86, 1.86), CF(0, -0.05, -0.02) * STEHT, SAUM, M.SmoothPlastic, 0.05) -- Krempe
	-- Lampe: Leder dahinter, Messinggehäuse, Glas
	h.t("z", V(0.3, 0.6, 0.6), CF(0, 0.26, -0.84) * VORN, MESSING, M.Metal, 0.16)
	local glas = h.t("z", V(0.08, 0.46, 0.46), CF(0, 0.26, -0.99) * VORN, C(255, 226, 150), M.Neon)
	h.t("e", V(0.18, 1.12, 1.68), CF(0, 0.01, 0.02), SAUM, M.SmoothPlastic, 0.06) -- drei Wulste auf der Schale
	for _, x in { -1, 1 } do h.t("e", V(0.12, 0.98, 1.44), CF(0.36 * x, 0, 0.02) * W(0, 0, -0.22 * x), SAUM, M.SmoothPlastic, 0.06) end
	h.t("q", V(0.44, 0.4, 0.14), CF(0, 0.2, -0.68), LEDER, M.Leather)
	h.t("z", V(0.1, 0.24, 0.24), CF(0, 0.26, -1.02) * VORN, C(255, 250, 226), M.Neon) -- heller Kern des Glases
	h.t("z", V(0.96, 0.07, 0.07), CF(0, 0.12, 0.66), LEDER, M.Leather) -- Riemen hinten
	h.t("q", V(0.3, 0.24, 0.12), CF(0, 0.1, 0.8), LEDER, M.Leather) -- Batterie am Hinterkopf
	h.t("z", V(0.07, 0.12, 0.12), CF(0.25, 0.5, -0.82), MESSING, M.Metal, 0.16) -- Stellschraube
	h.bewegt(function(l: Leben) lose(l, 1, 0.35) end)
	h.licht(function(l: Leben)
		-- brennt ruhig, atmet nur ganz leicht
		l.farbe(glas, C(255, 206, 110):Lerp(C(255, 232, 166), 0.5 + 0.5 * sin(l.t * 1.7)))
	end)
end

-- ---------- 28 Satellitenschüssel: Sie sucht den Himmel ab und rastet ein, wenn sie ein Signal hat (kommt mit Neuheiten.luau) ----------
HUT[28] = function(h: Zeichner)
	local WEISSBLECH, INNEN, GRUEN = C(236, 240, 246), C(120, 176, 226), C(90, 255, 140)
	-- Fuß auf dem Scheitel, darauf der Drehkranz
	h.t("e", V(1.1, 0.4, 1.1), CF(0, -0.05, 0.05), STAHL, M.Metal, 0.12)
	h.zug(CF(0, 0.2, 0.05)) -- Gelenk 1: dreht die ganze Anlage
	h.t("z", V(0.14, 0.62, 0.62), CF(0, 0, 0) * STEHT, C(84, 94, 116), M.Metal, 0.1)
	h.t("z", V(0.5, 0.2, 0.2), CF(0, 0.26, 0) * STEHT, STAHL, M.Metal, 0.2)
	h.zug(CF(0, 0.56, 0), 1) -- Gelenk 2: hebt und senkt die Schüssel
	h.t("e", V(1.56, 1.56, 0.5), CF(0, 0.12, 0.08), WEISSBLECH, M.Metal, 0.08)
	h.t("z", V(0.1, 1.62, 1.62), CF(0, 0.12, -0.13) * VORN, WEISSBLECH, M.Metal, 0.12)
	h.t("z", V(0.1, 1.4, 1.4), CF(0, 0.12, -0.16) * VORN, INNEN, nil, 0.06)
	h.t("z", V(0.1, 0.86, 0.86), CF(0, 0.12, -0.175) * VORN, C(86, 138, 196), nil, 0.06)
	h.t("k", V(0.24, 0.24, 0.24), CF(0, 0.12, -0.8), nil, M.Neon)
	-- drei Streben tragen den Empfänger mit seiner Leuchte
	for i = 0, 2 do
		local w = i / 3 * 2 * PI + PI / 2
		local fuss, kopf = V(cos(w) * 0.62, 0.12 + sin(w) * 0.62, -0.2), V(0, 0.12, -0.78)
		h.t("z", V((kopf - fuss).Magnitude, 0.05, 0.05), CFrame.lookAt((fuss + kopf) / 2, kopf) * VORN, STAHL, M.Metal, 0.2)
	end
	h.fest(1)
	-- Kasten mit zwei Lämpchen
	h.t("q", V(0.34, 0.3, 0.26), CF(0, 0.2, 0.26), C(70, 80, 102), M.Metal, 0.1)
	for i = 0, 1 do h.t("k", V(0.09, 0.09, 0.09), CF(-0.08 + 0.16 * i, 0.26, 0.39), if i == 0 then GRUEN else C(255, 90, 70), M.Neon) end
	-- Suche (6,4 s): vier Richtungen, dazwischen schwenkt sie rasch und federt nach; in der letzten hat sie ein Signal
	local RUNDE = 6.4
	local ZIEL, HOCH = { 0.7, -0.55, 0.25, 0 }, { 0.2, 0.55, 0.35, 0.5 }
	h.bewegt(function(l: Leben)
		local s = l.t % RUNDE / RUNDE * 4
		local i = math.floor(s)
		local k = clamp((s - i) / 0.42, 0, 1)
		local auf = 1 - (1 - k) ^ 3 + (if k > 0.5 then 0.09 * sin((s - i - 0.21) * 16) * exp(-5 * (s - i - 0.21)) else 0)
		local vor = (i + 3) % 4 + 1
		local function zwischen(z: { number }): number return z[vor] + (z[i + 1] - z[vor]) * auf end
		l.stell(1, W(0, zwischen(ZIEL) - l.b.X * 0.7, 0))
		l.stell(2, W(zwischen(HOCH) + l.b.Z * 0.9 - l.b.Y * 0.5, 0, 0))
	end)
	h.licht(function(l: Leben)
		local s = l.t % RUNDE / RUNDE * 4
		local da = s > 3.4 -- Signal: Die Leuchte blinkt schnell und hell, das grüne Lämpchen steht
		local puls = if da then 0.5 + 0.5 * sin(l.t * 22) else 0.25 + 0.25 * sin(l.t * 3)
		l.farbe(8, l.grund[8]:Lerp(WEISS, puls))
		l.farbe(13, if da then GRUEN else GRUEN:Lerp(SCHWARZ, 0.7))
		l.farbe(14, if da or s % 0.5 > 0.25 then C(90, 30, 26) else C(255, 90, 70))
	end)
end

-- ---------- Bauplan ----------
local plaene: { [number]: Plan } = {}
function HB.plan(nr: number): Plan?
	local fertig = plaene[nr]
	if fertig then return fertig end
	local bau = HUT[nr]
	if not bau then return nil end
	local p: Plan = { formen = {}, zuege = {}, zug = nil, licht = nil }
	local jetzt = 0
	bau({
		t = function(a, g, c, f, m, glanz, durch)
			local z = p.zuege[jetzt]
			table.insert(p.formen, { a = a, g = g, c = if z then z.um * c else c, f = f, m = m or M.SmoothPlastic, glanz = glanz or 0.02, durch = durch or 0, zug = jetzt })
			return #p.formen
		end,
		zug = function(um, an)
			local vor = p.zuege[an or 0]
			table.insert(p.zuege, { um = if vor then vor.um * um else um, an = an or 0 })
			jetzt = #p.zuege
			return jetzt
		end,
		fest = function(an) jetzt = an or 0 end,
		bewegt = function(f) p.zug = f end,
		licht = function(f) p.licht = f end,
	})
	plaene[nr] = p
	return p
end

-- Wie weit der Hut reicht, vom Scheitel aus: oben, unten und zur Seite (für die Kamera im Menü)
function HB.masse(nr: number): (number, number, number)
	local p = HB.plan(nr)
	local oben, unten, weit = 0, 0, 0
	if not p then return oben, unten, weit end
	for _, e in p.formen do
		local a, b, c, o = e.c.RightVector * e.g.X / 2, e.c.UpVector * e.g.Y / 2, e.c.LookVector * e.g.Z / 2, e.c.Position
		local h = V(V(a.X, b.X, c.X).Magnitude, V(a.Y, b.Y, c.Y).Magnitude, V(a.Z, b.Z, c.Z).Magnitude)
		oben = math.max(oben, o.Y + h.Y)
		unten = math.min(unten, o.Y - h.Y)
		weit = math.max(weit, abs(o.X) + h.X, abs(o.Z) + h.Z)
	end
	return oben, unten, weit
end

local FORM: { [string]: Enum.PartType } = { q = Enum.PartType.Block, k = Enum.PartType.Ball, z = Enum.PartType.Cylinder, e = Enum.PartType.Block }

-- Baut den Hut und hängt ihn an den Kopf. scheitel = Lage des Scheitels im Kopf-Teil, ak = Leuchtfarbe des Roboters, s = Größe
function HB.bauen(kopf: BasePart, scheitel: CFrame, nr: number, ak: Color3, s: number): Model?
	local p = HB.plan(nr)
	if not p then return nil end
	local function mal(c: CFrame): CFrame return if s == 1 then c else CF(c.Position * s) * c.Rotation end
	local hut = Instance.new("Model")
	hut.Name = "Hut"
	hut:SetAttribute("Nr", nr)
	hut:SetAttribute("Mass", s)
	local erstes: { [number]: { teil: BasePart, c: CFrame } } = {} -- je Gelenk das Teil, das daran hängt; die übrigen sind an ihm fest
	for i, e in p.formen do
		local t: Part = if e.a == "w" then Instance.new("WedgePart") :: any else Instance.new("Part")
		if FORM[e.a] then t.Shape = FORM[e.a] end
		t.Name = "Teil" .. i
		t.Size, t.Color, t.Material, t.Reflectance, t.Transparency = e.g * s, e.f or ak, e.m, e.glanz, e.durch
		t.CanCollide, t.CanQuery, t.CanTouch, t.CastShadow, t.Massless, t.Anchored = false, false, false, false, true, false
		t.TopSurface, t.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if e.a == "e" then
			local me = Instance.new("SpecialMesh")
			me.MeshType = Enum.MeshType.Sphere
			me.Parent = t
		end
		local c = mal(e.c)
		t.CFrame = kopf.CFrame * scheitel * c
		local chef = erstes[e.zug]
		local z = p.zuege[e.zug]
		if z and not chef then
			local g = Instance.new("Motor6D")
			g.Name = "HutZug"
			g:SetAttribute("Zug", e.zug)
			local um = mal(z.um)
			local an = erstes[z.an]
			g.Part0, g.Part1 = if an then an.teil else kopf, t
			g.C0 = if an then an.c:Inverse() * um else scheitel * um
			g.C1 = c:Inverse() * um
			g.Parent = t
			erstes[e.zug] = { teil = t, c = c }
		else
			local w = Instance.new("Weld")
			w.Part0, w.Part1 = if chef then chef.teil else kopf, t
			w.C0 = if chef then chef.c:Inverse() * c else scheitel * c
			w.Parent = t
		end
		t.Parent = hut
	end
	return hut
end

-- ---------- Bewegung ----------
-- Der Schwung `b` ist eine Feder: Sie zeigt dahin, wohin lose Teile gedrückt werden (x rechts, y hoch, z nach hinten), und schwingt nach, wenn
-- der Roboter losläuft, bremst, springt oder sich dreht. Alle Hüte benutzen dieselbe Feder, jeder mit eigener Stärke.
local FEDER, DAEMPFUNG = 95, 5.2
HB.LICHT_ALLE = 0.07 -- so oft (Sekunden) wechseln Leuchtteile die Farbe: jeder Wechsel kostet mehr als eine Bewegung

-- still: im Menü gibt es keine Gelenke – dort werden die Teile selbst verschoben
function HB.leben(hut: Instance?, still: boolean?): Leben?
	if not hut or not hut:IsA("Model") then return nil end
	local nr = hut:GetAttribute("Nr")
	local p = if type(nr) == "number" then HB.plan(nr) else nil
	if not p or not (p.zug or p.licht) then return nil end
	local mass = hut:GetAttribute("Mass")
	local s: number = if type(mass) == "number" then mass else 1
	local teile: { BasePart } = {}
	local motoren: { Motor6D } = {}
	for i = 1, #p.formen do
		local t = hut:FindFirstChild("Teil" .. i)
		if not t or not t:IsA("BasePart") then return nil end -- noch nicht alles angekommen
		teile[i] = t
		local g = t:FindFirstChildOfClass("Motor6D")
		local z = g and g:GetAttribute("Zug")
		if g and type(z) == "number" then motoren[z] = g end
	end
	if #motoren < #p.zuege then return nil end
	local grund: { Color3 } = {}
	for i, t in teile do grund[i] = t.Color end
	-- Menü: Lage je Teil zum Drehpunkt seines Gelenks, je Bild einmal alle Gelenke der Reihe nach
	local um0: { CFrame }, rest: { CFrame }, stand: { CFrame }, welt: { CFrame } = {}, {}, {}, {}
	if still then
		for i, z in p.zuege do
			local g = motoren[i]
			um0[i] = if z.an > 0 then p.zuege[z.an].um:Inverse() * z.um else (g.Part0 :: BasePart).CFrame * g.C0
			if s ~= 1 and z.an > 0 then um0[i] = CF(um0[i].Position * s) * um0[i].Rotation end
			stand[i] = CF()
		end
		for i, e in p.formen do
			if e.zug > 0 then
				local r = p.zuege[e.zug].um:Inverse() * e.c
				rest[i] = CF(r.Position * s) * r.Rotation
			end
			teile[i].Anchored = true
		end
		for _, t in teile do
			for _, g in t:GetChildren() do
				if g:IsA("Motor6D") or g:IsA("Weld") then g:Destroy() end
			end
		end
	end
	local l: Leben
	l = {
		modell = hut, t = 0, dt = 0, tempo = 0, b = Vector3.zero, bv = V(0.8, 3, -0.8), phase = 0, dreh = 0, lichtAb = 0, grund = grund,
		stell = function(z: number, c: CFrame)
			if s ~= 1 then c = CF(c.Position * s) * c.Rotation end
			if still then stand[z] = c else motoren[z].Transform = c end
		end,
		farbe = function(i: number, f: Color3) teile[i].Color = f end,
		-- v = Tempo in Richtung der Figur (Studs je Sekunde; vorn −z), dreh = Drehung nach links (rad je Sekunde)
		bild = function(t: number, dt: number, v: Vector3, dreh: number?)
			dt = clamp(dt, 0, 0.1)
			local ziel = V(clamp(-v.X * 0.02 + (dreh or 0) * 0.05, -0.45, 0.45), clamp(-v.Y * 0.016, -0.45, 0.45), clamp(-v.Z * 0.02, -0.45, 0.45))
			local bv: Vector3 = l.bv + (ziel - l.b) * (FEDER * dt)
			bv *= exp(-DAEMPFUNG * dt)
			l.bv = bv
			l.b += bv * dt
			l.t, l.dt, l.tempo = t, dt, v.Magnitude
			if p.zug then p.zug(l) end
			if p.licht and t >= l.lichtAb then
				l.lichtAb = t + HB.LICHT_ALLE
				p.licht(l)
			end
			if still then
				for i, z in p.zuege do welt[i] = (if z.an > 0 then welt[z.an] * um0[i] else um0[i]) * stand[i] end
				for i, e in p.formen do
					if e.zug > 0 then teile[i].CFrame = welt[e.zug] * rest[i] end
				end
			end
		end,
	}
	return l
end

-- ---------- Siegerkrone ----------
-- Für den Ersten auf dem Treppchen (Sieger.luau) und auf seiner Karte (Buehne.luau): Goldreif, sechs Zacken mit Perlen, rote und blaue Steine. Kein Hut zum Sammeln,
-- sie schwebt über Kopf oder Hut. Alle Teile hängen am unsichtbaren Kern (seine Mitte liegt im Reif), bewegt wird nur er.
function HB.krone(fein: boolean): Part
	local GOLDEN = C(255, 190, 48)
	local function stueck(name: string, g: Vector3, farbe: Color3, mat: Enum.Material, glanz: number, kugel: boolean?): Part
		local t = Instance.new("Part")
		t.Name = name
		t.CanCollide, t.CanQuery, t.CanTouch, t.CastShadow, t.Massless = false, false, false, false, true
		t.TopSurface, t.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if kugel then t.Shape = Enum.PartType.Ball end
		t.Size, t.Color, t.Material, t.Reflectance = g, farbe, mat, glanz
		return t
	end
	local kern = stueck("Siegerkrone", V(0.2, 0.2, 0.2), GOLDEN, M.Metal, 0)
	kern.Anchored, kern.Transparency = true, 1
	local function dran(name: string, g: Vector3, c: CFrame, farbe: Color3, mat: Enum.Material, glanz: number, kugel: boolean?)
		local t = stueck(name, g, farbe, mat, glanz, kugel)
		t.CFrame = kern.CFrame * c
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0 = kern, t, c
		w.Parent = t
		t.Parent = kern
	end
	local r, n = 0.66, if fein then 12 else 6
	local breit = 2 * r * math.tan(PI / n)
	for i = 1, n do
		local w = W(0, i * 2 * PI / n, 0)
		dran("Reif", V(breit + 0.03, 0.26, 0.1), w * CF(0, 0, -r), GOLDEN, M.Metal, 0.25)
		if fein then dran("Reif", V(breit + 0.05, 0.07, 0.15), w * CF(0, -0.13, -r), C(255, 222, 120), M.Metal, 0.3) end
	end
	for i = 1, 6 do
		local w = W(0, (i + 0.5) * PI / 3, 0)
		dran("Zacke", V(0.3, 0.3, 0.09), w * CF(0, 0.2, -r) * W(0, 0, PI / 4), GOLDEN, M.Metal, 0.25)
		dran("Zacke", V(0.14, 0.34, 0.09), w * CF(0, 0.34, -r), C(255, 200, 66), M.Metal, 0.25)
		dran("Perle", V(0.17, 0.17, 0.17), w * CF(0, 0.56, -r), C(255, 240, 190), M.Neon, 0, true)
		dran("Stein", V(0.15, 0.15, 0.15), W(0, i * PI / 3, 0) * CF(0, 0.01, -r - 0.05), if i % 2 == 0 then C(255, 40, 60) else C(70, 190, 255), M.Neon, 0, true)
	end
	return kern
end
-- So hoch über der Mitte des Roboters schwebt sie (Studs bei Größe 1). nil: Er trägt schon eine Krone (Hut 7), eine zweite sähe albern aus.
HB.KRONENHUT = 7
function HB.kroneHoch(nr: number): number?
	if nr == HB.KRONENHUT then return nil end
	local oben = if nr > 0 then HB.masse(nr) else 0
	return if oben > 0.1 then 2 + oben + 0.34 else 1.98
end

return HB
