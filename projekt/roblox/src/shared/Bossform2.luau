--!strict
-- Baupläne: Glutofen und Schrottdrache. Wie ein Plan entsteht, steht in BossWerk.luau; wie er sich bewegt, in client/Bossregung2.luau.
-- Höchstens 220 Teile (Hoch), 140 (Mittel, st <= 2) und 80 (Niedrig, st = 1); tests/bosse.sh zählt nach.
local W = require(script.Parent.BossWerk)
local rgb = Color3.fromRGB
local STAHL, EISEN, DUNKEL, KUPFER, KERN = W.STAHL, W.EISEN, W.DUNKEL, W.KUPFER, W.KERN
local METALL, LACK, NEON = W.METALL, W.LACK, W.NEON
local S2, S3 = { st = 2 }, { st = 3 }
local F = {}

-- ---------- Glutofen ----------
-- Bauchiger Kessel auf vier Stummelbeinen, hoher Schlot, zwei Schaufelarme. Das Maul ist die Ofenklappe: Geht sie auf, liegt der Kern frei.
do
	local GUSS, ROT, HELL, GLUT, MESSING = rgb(66, 66, 76), rgb(168, 52, 34), rgb(255, 214, 110), rgb(255, 122, 34), rgb(226, 170, 82)
	local P = W.neu(4.9, 8.4, Vector3.new(0, -0.6, -3.0), 3.8)
	P.g("koerper", nil, 0, 4.7, 0)
	P.g("maul", "koerper", 0, -1.75, -3.05)
	P.g("lid", "koerper", 0, 1.75, -2.75)
	P.g("schlot1", "koerper", 0, 2.9, 0.7)
	P.g("schlot2", "schlot1", 0, 2.0, 0)
	P.g("schlot3", "schlot2", 0, 1.8, 0)
	P.g("deckel", "schlot3", 0, 1.35, 0.75)
	for _, s in { "L", "R" } do
		local x = if s == "L" then -1 else 1
		for _, v in { "V", "H" } do
			P.g("bein" .. v .. s, "koerper", 1.95 * x, -2.3, if v == "V" then -1.7 else 1.8)
			P.g("fuss" .. v .. s, "bein" .. v .. s, 0, -2.0, 0)
		end
		P.g("arm" .. s, "koerper", 3.5 * x, 0.5, -0.3)
		P.g("ell" .. s, "arm" .. s, 0.65 * x, -1.7, -0.7)
		P.g("schaufel" .. s, "ell" .. s, -0.1 * x, -0.7, -2.0)
	end
	-- Kessel: Kugel, Bauchring, Sockel und Haube
	P.k("koerper", { 7.0, 7.0, 7.0 }, { 0, 0, 0 }, GUSS, METALL)
	P.z("koerper", { 1.5, 7.25 }, { 0, -0.3, 0, 0, 0, 90 }, GUSS, METALL)
	P.z("koerper", { 0.36, 7.5 }, { 0, 0.6, 0, 0, 0, 90 }, KUPFER, METALL)
	P.z("koerper", { 0.36, 7.5 }, { 0, -1.15, 0, 0, 0, 90 }, KUPFER, METALL)
	P.z("koerper", { 1.0, 5.6 }, { 0, -2.6, 0, 0, 0, 90 }, DUNKEL, METALL)
	P.z("koerper", { 0.8, 4.4 }, { 0, 2.85, 0, 0, 0, 90 }, DUNKEL, METALL)
	P.z("koerper", { 0.3, 4.8 }, { 0, 2.55, 0, 0, 0, 90 }, KUPFER, METALL, S2)
	-- Panzerbleche (Phase 1), darunter glühende Risse (Phase 2)
	for i = 0, 5 do
		local w = i * 60 + 30
		if i == 2 or i == 3 then -- vorn liegt das Maul
			local x = if i == 2 then 1 else -1
			P.b("koerper", { 1.5, 2.2, 0.3 }, { 2.95 * x, 1.5, -2.15, 22, -54 * x, 0 }, ROT, LACK, { ph = 1 })
		else
			local c, s = math.cos(math.rad(w)), math.sin(math.rad(w))
			P.b("koerper", { 2.9, 2.2, 0.32 }, { 3.3 * s, 1.75, 3.3 * c, -24, w, 0 }, if i % 2 == 0 then ROT else rgb(140, 42, 30), LACK, { ph = 1 })
			P.b("koerper", { 2.6, 1.5, 0.3 }, { 3.35 * s, -1.9, 3.35 * c, 24, w, 0 }, rgb(120, 38, 28), LACK, { ph = 1, st = 2 })
		end
	end
	for i = 0, 7 do
		local w = i * 45 + 22.5
		local c, s = math.cos(math.rad(w)), math.sin(math.rad(w))
		if not (i == 3 or i == 4) then
			P.b("koerper", { 0.34, 2.5, 0.3 }, { 3.28 * s, 1.35, 3.28 * c, -22, w, if i % 2 == 0 then 24 else -20 }, GLUT, NEON, { ph = 2, glut = "glut" })
			P.b("koerper", { 0.28, 1.7, 0.3 }, { 3.28 * s, -1.75, 3.28 * c, 26, w, if i % 2 == 0 then -30 else 26 }, GLUT, NEON, { ph = 2, glut = "glut", st = 2 })
		end
	end
	for i = 0, 11 do
		local w = math.rad(i * 30 + 15)
		P.k("koerper", { 0.36, 0.36, 0.36 }, { math.sin(w) * 3.72, 0.6, math.cos(w) * 3.72 }, MESSING, METALL, if i % 2 == 0 then S2 else S3)
		P.k("koerper", { 0.36, 0.36, 0.36 }, { math.sin(w) * 3.72, -1.15, math.cos(w) * 3.72 }, MESSING, METALL, S3)
	end
	-- Rückseite: runde Klappe mit Handrad, zwei Dampfrohre
	P.z("koerper", { 0.5, 2.6 }, { 0, 0.1, 3.45, 0, 90, 0 }, DUNKEL, METALL, S2)
	P.z("koerper", { 0.25, 1.7 }, { 0, 0.1, 3.85, 0, 90, 0 }, KUPFER, METALL, S2)
	P.z("koerper", { 0.28, 0.9 }, { 0, 0.1, 3.9, 0, 90, 0 }, GLUT, NEON, { st = 2, glut = "glut" })
	for _, x in { -1, 1 } do
		P.s("koerper", 0.6, { 2.2 * x, -1.6, 3.0 }, { 2.5 * x, 2.0, 2.9 }, KUPFER, METALL)
		P.s("koerper", 0.6, { 2.5 * x, 2.0, 2.9 }, { 1.7 * x, 3.7, 2.2 }, KUPFER, METALL, S2)
		P.z("koerper", { 0.3, 0.9 }, { 1.68 * x, 3.75, 2.18, 0, 0, 90 }, MESSING, METALL, S3)
	end
	-- Maul: Rahmen, Glut dahinter, der Kern, unten die Klappe mit Rost als Zähne
	P.z("koerper", { 1.0, 4.3 }, { 0, -0.35, -2.95, 0, 90, 0 }, DUNKEL, METALL)
	P.z("koerper", { 0.5, 4.7 }, { 0, -0.35, -2.75, 0, 90, 0 }, KUPFER, METALL)
	P.z("koerper", { 0.9, 3.5 }, { 0, -0.35, -3.05, 0, 90, 0 }, GLUT, NEON, { glut = "glut" })
	P.k("koerper", { 2.3, 2.3, 2.3 }, { 0, -0.45, -2.95 }, KERN, NEON, { glut = "kern" })
	P.b("maul", { 3.5, 2.5, 0.35 }, { 0, 1.15, -0.65 }, GUSS, METALL)
	P.b("maul", { 3.0, 0.5, 0.42 }, { 0, 0.2, -0.68 }, KUPFER, METALL, S2)
	for i = -1, 1 do P.b("maul", { 0.55, 1.1, 0.44 }, { i * 0.95, 1.2, -0.68 }, GLUT, NEON, { glut = "glut" }) end
	for i = 0, 4 do P.w("maul", { 0.5, 0.75, 0.42 }, { (i - 2) * 0.68, 2.65, -0.62 }, STAHL, METALL, if i % 2 == 0 then nil else S2) end
	P.z("maul", { 3.7, 0.5 }, { 0, -0.05, -0.3 }, DUNKEL, METALL)
	for i = 0, 3 do P.w("koerper", { 0.5, 0.7, 0.42 }, { (i - 1.5) * 0.74, 1.05, -3.62, 0, 0, 180 }, STAHL, METALL, S2) end
	-- Augen: zwei runde Schaugläser unter schweren Lidern, darüber die Hitze-Anzeige aus fünf Lampen
	for _, x in { -1, 1 } do
		P.z("koerper", { 0.9, 1.5 }, { 1.15 * x, 2.0, -2.75, 0, 90 + 16 * x, 0 }, KUPFER, METALL)
		P.z("koerper", { 1.0, 1.08 }, { 1.17 * x, 2.0, -2.8, 0, 90 + 16 * x, 0 }, HELL, NEON, { glut = "auge" })
	end
	P.b("lid", { 4.3, 0.5, 1.3 }, { 0, 0.95, -0.15, -10, 0, 0 }, GUSS, METALL)
	for _, x in { -1, 1 } do P.b("lid", { 1.9, 0.45, 1.25 }, { 1.2 * x, 0.72, -0.3, -10, 0, 15 * x }, ROT, LACK) end
	for i = 1, 5 do
		local x = (i - 3) * 0.75
		P.z("lid", { 0.4, 0.62 }, { x, 1.28, -0.3, 0, 90, 0 }, DUNKEL, METALL, S2)
		P.z("lid", { 0.5, 0.46 }, { x, 1.28, -0.34, 0, 90, 0 }, if i < 4 then rgb(255, 176, 60) else rgb(255, 80, 40), NEON, { nur = "h" .. i })
	end
	-- Schlot aus drei Schüssen, oben Kranz und Deckel
	P.z("schlot1", { 2.3, 2.3 }, { 0, 0.9, 0, 0, 0, 90 }, GUSS, METALL)
	P.z("schlot1", { 0.5, 3.0 }, { 0, 0.1, 0, 0, 0, 90 }, KUPFER, METALL)
	P.z("schlot2", { 2.1, 1.95 }, { 0, 0.85, 0, 0, 0, 90 }, ROT, LACK)
	P.z("schlot2", { 0.4, 2.45 }, { 0, 0, 0, 0, 0, 90 }, KUPFER, METALL)
	P.z("schlot2", { 0.4, 2.1 }, { 0, 0.95, 0, 0, 0, 90 }, rgb(240, 226, 200), LACK, S2)
	P.z("schlot3", { 1.5, 2.1 }, { 0, 0.55, 0, 0, 0, 90 }, GUSS, METALL)
	P.z("schlot3", { 0.55, 2.8 }, { 0, 1.2, 0, 0, 0, 90 }, KUPFER, METALL)
	P.z("schlot3", { 0.2, 1.9 }, { 0, 1.46, 0, 0, 0, 90 }, GLUT, NEON, { glut = "glut" })
	for i = 0, 5 do P.b("schlot3", { 0.4, 0.55, 0.3 }, { math.sin(math.rad(i * 60)) * 1.3, 1.65, math.cos(math.rad(i * 60)) * 1.3, 0, i * 60, 0 }, KUPFER, METALL, if i % 2 == 0 then S2 else S3) end
	P.b("deckel", { 0.4, 0.4, 0.4 }, { 0, 0.25, 0 }, DUNKEL, METALL, S3)
	P.z("deckel", { 0.2, 2.5 }, { 0, 0.55, -0.85, 0, 0, 90 }, MESSING, METALL, S2)
	P.kegel("schlot3", { 1.9, 3.2, 1.9 }, { 0, 2.9, 0 }, rgb(255, 140, 40), NEON, { nur = "flamme", t = 0.25 })
	P.kegel("schlot3", { 1.1, 2.0, 1.1 }, { 0, 2.4, 0 }, rgb(255, 238, 180), NEON, { nur = "flamme" })
	-- Beine und Arme
	for _, s in { "L", "R" } do
		local x = if s == "L" then -1 else 1
		for _, v in { "V", "H" } do
			P.k("bein" .. v .. s, { 1.9, 1.9, 1.9 }, { 0, 0, 0 }, DUNKEL, METALL, S2)
			P.z("bein" .. v .. s, { 1.9, 1.55 }, { 0, -0.95, 0, 0, 0, 90 }, GUSS, METALL)
			P.z("bein" .. v .. s, { 0.3, 1.85 }, { 0, -0.9, 0, 0, 0, 90 }, KUPFER, METALL, S2)
			P.z("fuss" .. v .. s, { 0.75, 2.3 }, { 0, -0.05, 0, 0, 0, 90 }, DUNKEL, METALL)
			for i = -1, 1 do P.b("fuss" .. v .. s, { 0.5, 0.45, 0.6 }, { i * 0.66, -0.15, -1.05 + 0.14 * math.abs(i) }, MESSING, METALL, if v == "V" and i == 0 then S2 else S3) end
		end
		P.k("arm" .. s, { 1.9, 1.9, 1.9 }, { 0, 0, 0 }, KUPFER, METALL)
		P.s("arm" .. s, 1.1, { 0.1 * x, 0, 0 }, { 0.65 * x, -1.7, -0.7 }, GUSS, METALL)
		P.b("arm" .. s, { 1.5, 0.4, 1.9 }, { 0.3 * x, 0.85, -0.1, 0, 0, -18 * x }, ROT, LACK, S2)
		P.k("ell" .. s, { 1.35, 1.35, 1.35 }, { 0, 0, 0 }, KUPFER, METALL)
		P.s("ell" .. s, 0.95, { 0, 0, 0 }, { -0.1 * x, -0.7, -2.0 }, GUSS, METALL)
		P.s("ell" .. s, 0.3, { 0.35 * x, 0.45, -0.1 }, { 0.2 * x, -0.1, -1.9 }, STAHL, METALL, S3)
		-- Schaufel: Boden, Rückwand, zwei Seiten, Zähne
		local j = "schaufel" .. s
		P.b(j, { 2.4, 0.3, 2.0 }, { 0, -0.75, -1.1, -8, 0, 0 }, STAHL, METALL)
		P.b(j, { 2.4, 1.7, 0.3 }, { 0, 0, -0.15, 12, 0, 0 }, EISEN, METALL)
		for _, q in { -1, 1 } do P.w(j, { 0.25, 1.35, 1.8 }, { 1.12 * q, -0.1, -1.0 }, EISEN, METALL, if q == x then nil else S2) end
		for i = -1, 1 do P.w(j, { 0.42, 0.35, 0.8 }, { i * 0.85, -0.65, -2.4, 0, 0, 0 }, MESSING, METALL, if i == 0 then S2 else S3) end
	end
	P.zone("Rumpf", "koerper", "kugel", { 7.2, 7.2, 7.2 }, { 0, 0, 0 })
	P.zone("Sockel", "koerper", "walze", { 1.2, 5.6, 5.6 }, { 0, -2.6, 0, 0, 0, 90 })
	P.zone("Stirn", "lid", "block", { 4.4, 1.9, 1.7 }, { 0, 0.75, -0.2 })
	P.zone("Kern", "koerper", "block", { 3.4, 3.2, 1.5 }, { 0, -0.4, -3.2 })
	P.zone("Klappe", "maul", "block", { 3.6, 3.1, 0.8 }, { 0, 1.35, -0.75 })
	P.zone("Schlot", "schlot1", "walze", { 2.4, 2.7, 2.7 }, { 0, 0.9, 0, 0, 0, 90 })
	P.zone("SchlotM", "schlot2", "walze", { 2.0, 2.2, 2.2 }, { 0, 0.9, 0, 0, 0, 90 })
	P.zone("SchlotO", "schlot3", "walze", { 1.7, 2.6, 2.6 }, { 0, 0.8, 0, 0, 0, 90 })
	for _, s in { "L", "R" } do
		local x = if s == "L" then -1 else 1
		for _, v in { "V", "H" } do P.zone("Bein" .. v .. s, "bein" .. v .. s, "block", { 1.9, 2.9, 1.9 }, { 0, -1.1, 0 }) end
		P.zone("Oberarm" .. s, "arm" .. s, "block", { 1.9, 2.8, 2.0 }, { 0.3 * x, -0.6, -0.2 })
		P.zone("Unterarm" .. s, "ell" .. s, "block", { 1.2, 1.4, 2.4 }, { 0, -0.3, -0.9 })
		P.zone("Schaufel" .. s, "schaufel" .. s, "block", { 2.5, 1.7, 2.6 }, { 0, -0.15, -1.2 })
	end
	F.ofen = P.plan
end

-- ---------- Schrottdrache ----------
-- Lang und flach: Hals aus sechs, Schwanz aus acht Gliedern, Flügel aus geflickten Planen. Der Kern sitzt in der Kehle.
do
	local GRUEN, GRUEND, HELLGR, PLANE, PLANE2, GLUT, BEIN = rgb(74, 152, 124), rgb(46, 104, 90), rgb(134, 206, 168), rgb(150, 84, 52), rgb(196, 138, 76), rgb(255, 128, 36), rgb(226, 214, 186)
	local P = W.neu(4.2, 13, Vector3.new(0, 1.4, -4.6), 7)
	P.g("koerper", nil, 0, 4.2, 0)
	P.g("huefte", "koerper", 0, 0, 1.5)
	-- Hals
	local STEIG = { 34, 14, 6, -12, -20, -22 }
	for i = 1, 6 do P.g("hals" .. i, if i == 1 then "koerper" else "hals" .. i - 1, 0, if i == 1 then 0.75 else 0, if i == 1 then -2.0 else -1.15, { STEIG[i], 0, 0 }) end
	P.g("kopf", "hals6", 0, 0.1, -1.0)
	P.g("kiefer", "kopf", 0, -0.45, 0.1)
	-- Schwanz
	local SINK = { 12, 10, 2, -6, -8, -6, -4, -2 }
	for i = 1, 8 do P.g("schwanz" .. i, if i == 1 then "huefte" else "schwanz" .. i - 1, 0, if i == 1 then 0.25 else 0, if i == 1 then 1.4 else 1.25, { SINK[i], 0, 0 }) end
	P.g("klinge", "schwanz8", 0, 0, 1.2)
	for _, s in { "L", "R" } do
		local x = if s == "L" then -1 else 1
		P.g("beinV" .. s, "koerper", 1.75 * x, -0.1, -1.5)
		P.g("knieV" .. s, "beinV" .. s, 0.25 * x, -1.85, 0.35)
		P.g("fussV" .. s, "knieV" .. s, 0, -1.85, -0.45)
		P.g("beinH" .. s, "huefte", 1.65 * x, 0, 0.5)
		P.g("knieH" .. s, "beinH" .. s, 0.25 * x, -1.9, -0.6)
		P.g("fussH" .. s, "knieH" .. s, 0, -1.9, 0.6)
		P.g("fluegel" .. s, "koerper", 1.1 * x, 1.5, -1.0)
		P.g("elle" .. s, "fluegel" .. s, 5.0 * x, 0.2, 0)
		for i = 1, 3 do P.g("finger" .. i .. s, "elle" .. s, 0, 0, 0, { 0, (14 - i * 34) * x, 0 }) end
	end
	-- Leib: Brust, Mitte, Hüfte; darüber Kotflügel wie Schuppen, ein Kamm aus Zahnplatten
	P.k("koerper", { 4.0, 4.0, 4.0 }, { 0, 0, -0.9 }, GRUEND, METALL)
	P.z("koerper", { 3.0, 3.5 }, { 0, 0, 0.6, 0, 90, 0 }, GRUEND, METALL)
	P.k("huefte", { 3.5, 3.5, 3.5 }, { 0, 0, 0.5 }, GRUEND, METALL)
	P.z("koerper", { 4.2, 2.5 }, { 0, -0.75, -0.2, 0, 90, 0 }, KUPFER, METALL)
	for i = 0, 4 do P.z("koerper", { 0.25, 2.65 }, { 0, -0.75, -1.9 + i * 0.85, 0, 90, 0 }, rgb(150, 84, 48), METALL, if i % 2 == 0 then S2 else S3) end
	for i = 0, 3 do
		local z = -1.9 + i * 1.15
		for _, x in { -1, 1 } do
			P.b(if i < 3 then "koerper" else "huefte", { 1.9, 0.28, 1.7 }, { 1.15 * x, 1.45, if i < 3 then z else 0.5, 16, 0, -36 * x }, if i % 2 == 0 then GRUEN else HELLGR, LACK, { ph = if i == 1 then 1 else nil, st = if i % 2 == 0 then 1 else 2 })
			P.b(if i < 3 then "koerper" else "huefte", { 0.28, 1.6, 1.6 }, { 1.95 * x, 0.35, if i < 3 then z else 0.5, 0, 6 * x, -8 * x }, if i % 2 == 0 then HELLGR else GRUEN, LACK, { st = 2, ph = if i == 1 or i == 2 then 1 else nil })
			if i == 1 or i == 2 then P.b("koerper", { 0.3, 1.7, 0.3 }, { 1.85 * x, 0.35, z - 0.1, 0, 0, -10 * x }, GLUT, NEON, { ph = 2, glut = "glut", st = 2 }) end
		end
		P.w(if i < 3 then "koerper" else "huefte", { 0.3, 1.25 - 0.1 * i, 1.3 }, { 0, 2.3 - 0.06 * i, if i < 3 then z else 0.5 }, KUPFER, METALL, if i % 2 == 0 then nil else S2)
	end
	-- Hals: Glieder mit Kotflügel oben, Kehle unten; der Feuerschein wandert als Ring nach vorn
	for i = 1, 6 do
		local j = "hals" .. i
		local d = 2.6 - i * 0.18
		P.k(j, { d, d, d }, { 0, 0, -0.1 }, GRUEND, METALL)
		P.z(j, { 1.0, d * 0.86 }, { 0, -0.05, -0.6, 0, 90, 0 }, DUNKEL, METALL, S3)
		P.b(j, { d * 0.95, 0.26, 1.35 }, { 0, d * 0.46, -0.5, 10, 0, 0 }, if i % 2 == 0 then HELLGR else GRUEN, LACK)
		P.w(j, { 0.24, 0.85 - i * 0.05, 0.8 }, { 0, d * 0.5 + 0.42, -0.35 }, KUPFER, METALL, if i % 2 == 1 then S2 else S3)
		P.z(j, { 0.5, d * 0.98 }, { 0, -0.08, -0.6, 0, 90, 0 }, GLUT, NEON, { nur = "k" .. i, glut = "glut", st = if i % 2 == 0 then 1 else 2 })
	end
	P.k("hals2", { 2.05, 2.05, 2.05 }, { 0, -0.75, -0.45 }, KERN, NEON, { glut = "kern" })
	for _, x in { -1, 1 } do P.b("hals2", { 0.26, 0.4, 2.3 }, { 0.72 * x, -1.3, -0.5, 0, 0, 38 * x }, KUPFER, METALL, S2) end
	-- Kopf: Baggerschaufel als Unterkiefer, Auspuffrohre als Hörner
	P.b("kopf", { 2.1, 1.25, 2.2 }, { 0, 0.35, -0.6 }, GRUEND, METALL)
	P.w("kopf", { 1.9, 1.0, 2.1 }, { 0, 0.22, -2.6, 0, 0, 0 }, GRUEN, LACK)
	P.b("kopf", { 1.55, 0.5, 2.2 }, { 0, -0.2, -2.55 }, GRUEND, METALL)
	P.b("kopf", { 2.2, 0.32, 1.9 }, { 0, 1.02, -0.6, 8, 0, 0 }, HELLGR, LACK)
	for _, x in { -1, 1 } do
		P.b("kopf", { 0.24, 0.42, 0.85 }, { 1.05 * x, 0.55, -1.0, 0, 0, 0 }, rgb(255, 196, 48), NEON, { glut = "auge" })
		P.b("kopf", { 0.5, 0.34, 1.5 }, { 0.98 * x, 0.92, -1.05, -14, 0, 14 * x }, GRUEN, LACK, S2)
		P.s("kopf", 0.5, { 0.75 * x, 0.9, 0.2 }, { 1.15 * x, 1.75, 1.7 }, STAHL, METALL)
		P.s("kopf", 0.36, { 1.15 * x, 1.75, 1.7 }, { 1.25 * x, 2.7, 2.6 }, BEIN, LACK)
		P.k("kopf", { 0.36, 0.36, 0.36 }, { 0.5 * x, 0.35, -3.6 }, DUNKEL, METALL, S3)
		for i = 0, 2 do P.w("kopf", { 0.26, 0.5, 0.34 }, { 0.68 * x, -0.62, -1.7 - i * 0.75, 0, 0, 180 }, BEIN, LACK, if i == 2 then nil else (if i == 1 then S2 else S3)) end
		P.b("kiefer", { 0.24, 0.7, 2.6 }, { 0.85 * x, -0.1, -1.9 }, KUPFER, METALL, S2)
		for i = 0, 2 do P.w("kiefer", { 0.26, 0.5, 0.36 }, { 0.62 * x, 0.38, -1.5 - i * 0.8 }, BEIN, LACK, if i == 2 then S2 else S3) end
	end
	P.b("kiefer", { 1.9, 0.34, 3.0 }, { 0, -0.5, -1.7, 3, 0, 0 }, KUPFER, METALL)
	P.b("kiefer", { 1.9, 0.9, 0.3 }, { 0, -0.12, -3.2, -16, 0, 0 }, STAHL, METALL)
	P.b("kiefer", { 1.2, 0.2, 2.2 }, { 0, -0.25, -1.7 }, GLUT, NEON, { st = 2, nur = "k6", glut = "glut" })
	-- Schwanz: Glieder werden schmaler, am Ende ein Pflugblatt
	for i = 1, 8 do
		local j = "schwanz" .. i
		local d = 2.45 - i * 0.22
		P.z(j, { 1.3, d }, { 0, 0, 0.6, 0, 90, 0 }, if i % 2 == 0 then GRUEND else GRUEN, if i % 2 == 0 then METALL else LACK)
		P.k(j, { d * 1.02, d * 1.02, d * 1.02 }, { 0, 0, 0 }, DUNKEL, METALL, if i <= 2 then S2 else S3)
		P.w(j, { 0.22, 0.95 - i * 0.07, 0.9 }, { 0, d * 0.5 + 0.36, 0.55 }, KUPFER, METALL, S3)
		if i % 2 == 0 then P.z(j, { 0.2, d + 0.16 }, { 0, 0, 0.6, 0, 90, 0 }, GLUT, NEON, { ph = 2, glut = "glut", st = 2 }) end
	end
	P.b("klinge", { 0.35, 2.3, 2.0 }, { 0, 0, 0.8, 45, 0, 0 }, STAHL, METALL)
	P.b("klinge", { 2.2, 0.3, 1.6 }, { 0, 0, 0.7, 0, 45, 0 }, EISEN, METALL)
	-- Beine
	for _, s in { "L", "R" } do
		local x = if s == "L" then -1 else 1
		for _, v in { "V", "H" } do
			local h = if v == "V" then 1 else -1
			local a, k, f = "bein" .. v .. s, "knie" .. v .. s, "fuss" .. v .. s
			P.s(a, 1.25, { 0, 0.2, 0 }, { 0.25 * x, -1.85, 0.4 * h }, GRUEND, METALL)
			P.b(a, { 0.5, 1.7, 1.7 }, { 0.6 * x, -0.45, 0.1 * h, 0, 0, 8 * x }, GRUEN, LACK, S2)
			P.k(k, { 1.15, 1.15, 1.15 }, { 0, 0, 0 }, KUPFER, METALL, S3)
			P.s(k, 0.85, { 0, 0, 0 }, { 0, -1.8, -0.5 * h }, DUNKEL, METALL)
			P.s(k, 0.26, { 0.35 * x, 0, 0.35 * h }, { 0.35 * x, -1.5, -0.1 * h }, STAHL, METALL, S3)
			P.b(f, { 1.5, 0.45, 1.8 }, { 0, -0.02, -0.35 }, GRUEND, METALL)
			for i = -1, 1 do P.w(f, { 0.36, 0.42, 0.8 }, { i * 0.5, -0.02, -1.5 }, BEIN, LACK, S3) end
		end
		-- Flügel: Holm, drei Finger, dazwischen Planen. Auf der linken Seite reißt in Phase 2 eine Plane ab
		P.k("fluegel" .. s, { 1.3, 1.3, 1.3 }, { 0, 0, 0 }, KUPFER, METALL, S3)
		P.s("fluegel" .. s, 0.55, { 0, 0, 0 }, { 5.0 * x, 0.2, 0 }, KUPFER, METALL)
		P.b("fluegel" .. s, { 4.8, 0.12, 4.6 }, { 2.6 * x, 0.02, 2.35, 0, 0, 3 * x }, PLANE, LACK)
		P.b("fluegel" .. s, { 1.3, 0.16, 1.2 }, { 3.0 * x, 0.08, 2.6, 0, 12, 3 * x }, PLANE2, LACK, S3)
		P.k("elle" .. s, { 0.95, 0.95, 0.95 }, { 0, 0, 0 }, STAHL, METALL, S3)
		P.kegel("elle" .. s, { 0.4, 1.3, 0.4 }, { 0.1 * x, 0.6, -0.4, -30, 0, 0 }, BEIN, LACK, S3)
		for i = 1, 3 do
			local j = "finger" .. i .. s
			local lang = 7.9 - i * 0.75
			P.s(j, 0.34, { 0, 0, 0 }, { lang * x, 0, 0 }, KUPFER, METALL)
			local weg = if s == "L" and i == 1 then 1 else nil
			P.b(j, { lang * 0.55, 0.1, lang * 0.42 }, { lang * 0.66 * x, -0.02, lang * 0.2 }, if i == 2 then PLANE2 else PLANE, LACK, { ph = weg })
			P.b(j, { lang * 0.42, 0.1, lang * 0.24 }, { lang * 0.27 * x, -0.02, lang * 0.1 }, if i == 2 then PLANE2 else PLANE, LACK, { ph = weg, st = 2 })
			P.s(j, 0.16, { lang * 0.3 * x, 0.02, 0.1 }, { lang * 0.98 * x, 0.02, 0.05 }, GLUT, NEON, { ph = 2, glut = "glut", st = 2 })
		end
	end
	P.zone("Rumpf", "koerper", "block", { 4.2, 3.9, 4.8 }, { 0, 0.1, -0.3 })
	P.zone("Becken", "huefte", "block", { 3.7, 3.6, 2.9 }, { 0, 0.1, 0.7 })
	P.zone("Hals", "hals1", "block", { 2.6, 2.9, 1.9 }, { 0, 0.15, -0.6 })
	P.zone("Kern", "hals2", "block", { 2.3, 2.6, 1.6 }, { 0, -0.5, -0.5 })
	P.zone("HalsM", "hals3", "block", { 2.2, 2.5, 2.5 }, { 0, 0.15, -0.9 })
	P.zone("HalsO", "hals5", "block", { 1.9, 2.2, 2.3 }, { 0, 0.15, -0.7 })
	P.zone("Schaedel", "kopf", "block", { 2.1, 1.6, 4.1 }, { 0, 0.4, -1.6 })
	P.zone("Hoerner", "kopf", "block", { 2.1, 1.1, 1.8 }, { 0, 1.55, 1.25 })
	P.zone("Kiefer", "kiefer", "block", { 2.0, 0.9, 3.4 }, { 0, -0.2, -1.7 })
	for i = 1, 7, 2 do
		local d = 2.5 - i * 0.2
		P.zone("Schwanz" .. i, "schwanz" .. i, "block", { d - 0.25, d + 0.1, 2.5 }, { 0, 0.05, 1.1 })
	end
	P.zone("Klinge", "klinge", "block", { 0.9, 2.1, 2.2 }, { 0, 0, 0.7 })
	for _, s in { "L", "R" } do
		local x = if s == "L" then -1 else 1
		for _, v in { "V", "H" } do
			local h = if v == "V" then 1 else -1
			P.zone("Bein" .. v .. s, "bein" .. v .. s, "block", { 1.5, 2.6, 1.8 }, { 0.3 * x, -0.7, 0.15 * h })
			P.zone("Fuss" .. v .. s, "knie" .. v .. s, "block", { 1.05, 2.5, 1.2 }, { 0, -1.0, -0.4 * h })
		end
		P.zone("Fluegel" .. s, "fluegel" .. s, "block", { 5.0, 0.4, 4.7 }, { 2.6 * x, 0.05, 2.25, 0, 0, 3 * x })
		for i = 1, 3 do
			local lang = 7.9 - i * 0.75
			P.zone("Finger" .. i .. s, "finger" .. i .. s, "block", { lang * 0.62, 0.3, lang * 0.4 }, { lang * 0.65 * x, 0, lang * 0.19 })
		end
	end
	F.drache = P.plan
end

return F :: { [string]: W.Plan }
