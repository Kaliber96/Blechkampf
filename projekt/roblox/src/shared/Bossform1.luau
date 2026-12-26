--!strict
-- Baupläne: Schrottkönig, Sägewalze, Magnetkoloss, Schrotthornisse. Wie ein Plan entsteht, steht in BossWerk.luau; wie er sich bewegt, in client/Bossregung1.luau.
-- Höchstens 220 Teile (Hoch), 140 (Mittel, st <= 2) und 80 (Niedrig, st = 1); tests/bosse.sh zählt nach.
local W = require(script.Parent.BossWerk)
local rgb = Color3.fromRGB
local STAHL, EISEN, DUNKEL, ROST, ROSTHELL, KUPFER, KERN = W.STAHL, W.EISEN, W.DUNKEL, W.ROST, W.ROSTHELL, W.KUPFER, W.KERN
local METALL, LACK, NEON, ROSTIG, GLAS = W.METALL, W.LACK, W.NEON, W.ROSTIG, W.GLAS
local S2, S3 = { st = 2 }, { st = 3 }
local F = {}

-- ---------- Schrottkönig ----------
-- Breiter Zweibeiner: Krone, Mantel aus Blechen, Zepter mit Zahnrad. Der Kern sitzt vorn im Brustkorb hinter Gitterstäben.
do
	local GOLD, ROT, OLIV, KNOCHEN = rgb(240, 190, 72), rgb(158, 34, 40), rgb(104, 104, 78), rgb(206, 196, 170)
	local P = W.neu(4.8, 6, Vector3.new(0, 0.6, -1.7), 3.4)
	P.g("huefte", nil, 0, 3.5, 0)
	P.g("rumpf", "huefte", 0, 0.5, 0)
	P.g("hals", "rumpf", 0, 3.6, -0.5)
	P.g("kopf", "hals", 0, 0.4, 0)
	P.g("kiefer", "kopf", 0, 0.15, -0.35)
	P.g("krone", "kopf", 0, 1.55, 0)
	P.g("flamme", "krone", 0, 0.1, 0)
	for _, s in { "L", "R" } do
		local x = if s == "L" then -1 else 1
		P.g("bein" .. s, "huefte", 1.35 * x, -0.1, 0)
		P.g("knie" .. s, "bein" .. s, 0, -1.65, 0)
		P.g("fuss" .. s, "knie" .. s, 0, -1.4, 0)
		P.g("arm" .. s, "rumpf", 2.75 * x, 2.7, 0)
		P.g("ell" .. s, "arm" .. s, 0.25 * x, -1.75, 0)
		P.g("hand" .. s, "ell" .. s, 0, -1.75, 0)
	end
	P.g("zepter", "handR", 0, -0.35, -0.2)
	P.g("mantel1", "rumpf", 0, 3.1, 1.55, { 8, 0, 0 })
	for i = 2, 4 do P.g("mantel" .. i, "mantel" .. i - 1, 0, -1.45, 0) end
	-- Becken und Beine
	P.b("huefte", { 2.9, 1.1, 1.9 }, { 0, 0.1, 0 }, EISEN, METALL)
	P.z("huefte", { 3.5, 0.9 }, { 0, -0.1, 0 }, DUNKEL, METALL)
	P.b("huefte", { 1.1, 1.3, 0.3 }, { 0, -0.35, -1.0, -8, 0, 0 }, GOLD, METALL)
	P.b("huefte", { 0.6, 0.6, 0.2 }, { 0, -0.3, -1.18, 0, 0, 45 }, ROT, LACK, S2)
	for _, s in { "L", "R" } do
		local x = if s == "L" then -1 else 1
		P.k("bein" .. s, { 1.5, 1.5, 1.5 }, { 0, 0, 0 }, DUNKEL, METALL, S2)
		P.b("bein" .. s, { 1.35, 1.7, 1.45 }, { 0.05 * x, -0.8, 0 }, OLIV, ROSTIG)
		P.b("bein" .. s, { 1.5, 0.5, 1.6 }, { 0.05 * x, -0.45, 0 }, ROST, ROSTIG, S2)
		P.z("knie" .. s, { 1.6, 1.05 }, { 0, 0, 0 }, STAHL, METALL)
		P.b("knie" .. s, { 1.15, 1.4, 1.2 }, { 0, -0.75, 0.05 }, EISEN, METALL)
		P.s("knie" .. s, 0.3, { 0.45 * x, 0.35, 0.6 }, { 0.4 * x, -1.1, 0.75 }, STAHL, METALL, S3)
		P.b("knie" .. s, { 1.25, 0.9, 0.3 }, { 0, -0.35, -0.65, 10, 0, 0 }, ROT, LACK, S2)
		P.b("fuss" .. s, { 1.7, 0.6, 2.3 }, { 0, -0.05, -0.3 }, OLIV, ROSTIG)
		P.w("fuss" .. s, { 1.7, 0.7, 1.0 }, { 0, 0.05, -1.75, 0, 0, 0 }, EISEN, METALL, S2)
		P.b("fuss" .. s, { 1.9, 0.25, 2.5 }, { 0, -0.28, -0.3 }, DUNKEL, METALL, S3)
	end
	-- Brustkorb: Tonne, vorn offen, dahinter der Kern
	P.b("rumpf", { 2.4, 1.0, 1.8 }, { 0, 0.3, 0.1 }, DUNKEL, METALL)
	P.z("rumpf", { 4.3, 3.3 }, { 0, 1.95, 0.1 }, ROST, ROSTIG)
	P.b("rumpf", { 4.6, 1.3, 2.8 }, { 0, 3.0, 0.1 }, OLIV, ROSTIG)
	P.b("rumpf", { 3.1, 0.35, 0.5 }, { 0, 3.45, -1.35, 25, 0, 0 }, GOLD, METALL)
	P.b("rumpf", { 2.0, 1.9, 0.5 }, { 0, 1.7, -1.4 }, DUNKEL, METALL)
	P.k("rumpf", { 1.5, 1.5, 1.5 }, { 0, 1.7, -1.45 }, KERN, NEON, { glut = "kern" })
	for i = -1, 1 do P.s("rumpf", 0.24, { 0.62 * i, 0.7, -1.75 }, { 0.75 * i, 2.75, -1.8 }, STAHL, METALL, if i == 0 then { st = 1, ph = 1 } else { st = 2, ph = 1 }) end
	P.b("rumpf", { 2.7, 0.35, 0.4 }, { 0, 0.72, -1.6 }, EISEN, METALL)
	P.b("rumpf", { 2.7, 0.35, 0.4 }, { 0, 2.75, -1.7 }, EISEN, METALL)
	for _, x in { -1, 1 } do
		P.b("rumpf", { 1.1, 2.3, 0.5 }, { 1.65 * x, 1.75, -1.35, 0, -18 * x, 0 }, ROT, LACK, { ph = 1 })
		P.b("rumpf", { 0.9, 0.3, 0.2 }, { 1.65 * x, 2.35, -1.65, 0, -18 * x, 0 }, GOLD, METALL, { st = 3, ph = 1 })
		P.s("rumpf", 0.75, { 1.5 * x, 2.6, 1.5 }, { 1.85 * x, 5.0, 2.1 }, EISEN, METALL)
		P.z("rumpf", { 0.35, 1.0 }, { 1.85 * x, 5.0, 2.1, 0, 0, 90 }, DUNKEL, METALL, S2)
		P.k("rumpf", { 0.62, 0.62, 0.62 }, { 1.86 * x, 5.05, 2.1 }, rgb(255, 120, 40), NEON, { st = 2, glut = "glut" })
		for i = 0, 2 do P.k("rumpf", { 0.24, 0.24, 0.24 }, { (0.6 + i * 0.7) * x, 3.45, -1.2 + 0.05 * i }, STAHL, METALL, S3) end
		P.s("rumpf", 0.2, { 0.9 * x, 0.2, -0.8 }, { 1.7 * x, 1.0, -1.1 }, KUPFER, METALL, S3)
	end
	-- Kopf: breiter Schädel, Motorhaube als Stirn, Bartplatte
	P.z("hals", { 0.8, 1.3 }, { 0, 0.05, 0, 0, 0, 90 }, DUNKEL, METALL)
	P.b("kopf", { 1.9, 1.25, 1.8 }, { 0, 0.85, 0 }, KNOCHEN, METALL)
	P.b("kopf", { 2.15, 0.45, 2.0 }, { 0, 1.35, -0.05 }, ROST, ROSTIG)
	P.w("kopf", { 2.0, 0.4, 0.6 }, { 0, 1.25, -1.2, 0, 0, 180 }, ROST, ROSTIG, S2)
	P.b("kopf", { 1.6, 0.5, 0.2 }, { 0, 0.88, -0.86 }, DUNKEL, METALL)
	for _, x in { -1, 1 } do
		P.b("kopf", { 0.52, 0.26, 0.2 }, { 0.42 * x, 0.88, -0.93, 0, 0, 14 * x }, rgb(255, 60, 40), NEON, { glut = "auge" })
		P.b("kopf", { 0.4, 0.9, 0.9 }, { 1.05 * x, 0.75, 0.1 }, EISEN, METALL, S2)
		P.b("kiefer", { 0.22, 0.42, 0.24 }, { 0.42 * x, 0.2, -0.6 }, STAHL, METALL, S3)
	end
	P.b("kopf", { 0.35, 0.5, 0.35 }, { 0, 0.55, -0.95 }, KNOCHEN, METALL, S3)
	P.b("kiefer", { 1.6, 0.45, 1.3 }, { 0, -0.1, -0.15 }, EISEN, METALL)
	P.b("kiefer", { 1.1, 1.1, 0.35 }, { 0, -0.6, -0.75, -12, 0, 0 }, ROSTHELL, ROSTIG)
	P.b("kiefer", { 0.5, 0.8, 0.3 }, { 0, -1.3, -0.62, -12, 0, 0 }, ROSTHELL, ROSTIG, S2)
	-- Krone aus einem Zahnrad: Reif und acht Zacken
	P.z("krone", { 0.5, 2.3 }, { 0, 0.15, 0, 0, 0, 90 }, GOLD, METALL)
	P.z("krone", { 0.54, 1.9 }, { 0, 0.17, 0, 0, 0, 90 }, DUNKEL, METALL, S2)
	for i = 0, 7 do
		local w = i * 45
		local c, s = math.cos(math.rad(w)), math.sin(math.rad(w))
		local gross = i % 2 == 0
		P.b("krone", { 0.5, if gross then 1.15 else 0.7, 0.2 }, { 1.08 * s, if gross then 0.75 else 0.55, 1.08 * c, 8, w, 0 }, GOLD, METALL, if gross then nil else S2)
		if gross then P.k("krone", { 0.34, 0.34, 0.34 }, { 1.2 * s, 1.4, 1.2 * c }, rgb(255, 90, 60), NEON, { st = 2, glut = "glut" }) end
	end
	P.kegel("flamme", { 1.7, 3.0, 1.7 }, { 0, 1.5, 0 }, rgb(255, 150, 50), NEON, { ph = 2, nur = "flamme", t = 0.3 })
	P.kegel("flamme", { 1.0, 1.9, 1.0 }, { 0, 1.05, 0 }, rgb(255, 240, 190), NEON, { ph = 2, nur = "flamme" })
	-- Schultern, Arme, Hände
	for _, s in { "L", "R" } do
		local x = if s == "L" then -1 else 1
		P.k("arm" .. s, { 1.7, 1.7, 1.7 }, { 0.1 * x, 0, 0 }, DUNKEL, METALL)
		P.b("arm" .. s, { 2.0, 0.55, 2.3 }, { 0.35 * x, 0.75, 0, 0, 0, -16 * x }, ROT, LACK)
		P.b("arm" .. s, { 1.7, 0.45, 2.0 }, { 0.6 * x, 0.3, 0, 0, 0, -38 * x }, ROT, LACK, S2)
		P.b("arm" .. s, { 2.1, 0.2, 0.35 }, { 0.35 * x, 0.72, -1.1, 0, 0, -16 * x }, GOLD, METALL, S2)
		P.kegel("arm" .. s, { 0.7, 1.3, 0.7 }, { 0.75 * x, 1.35, 0, 0, 0, -25 * x }, STAHL, METALL)
		P.kegel("arm" .. s, { 0.5, 0.9, 0.5 }, { 0.2 * x, 1.35, 0.7, 0, 0, -8 * x }, STAHL, METALL, S3)
		P.b("arm" .. s, { 1.0, 1.4, 1.05 }, { 0.2 * x, -0.95, 0 }, OLIV, ROSTIG)
		P.z("ell" .. s, { 1.3, 1.0 }, { 0, 0, 0 }, STAHL, METALL, S2)
		P.b("ell" .. s, { 1.25, 1.5, 1.35 }, { 0, -0.85, 0 }, EISEN, METALL)
		P.b("ell" .. s, { 1.45, 0.35, 1.55 }, { 0, -1.35, 0 }, GOLD, METALL, S2)
		P.s("ell" .. s, 0.2, { 0.7 * x, 0, 0.3 }, { 0.72 * x, -1.3, 0.35 }, KUPFER, METALL, S3)
		P.b("hand" .. s, { 1.15, 0.8, 1.2 }, { 0, -0.3, 0 }, DUNKEL, METALL)
		for i = -1, 1 do P.b("hand" .. s, { 0.32, 0.75, 0.32 }, { 0.38 * i, -0.65, -0.5, 25, 0, 0 }, EISEN, METALL, if i == 0 then S2 else S3) end
	end
	-- Zepter: Stange, Zahnrad, Motorblock obenauf
	P.s("zepter", 0.42, { 0, -2.6, 0 }, { 0, 3.6, 0 }, KUPFER, METALL)
	P.k("zepter", { 0.8, 0.8, 0.8 }, { 0, -2.7, 0 }, GOLD, METALL, S2)
	P.z("zepter", { 0.6, 2.2 }, { 0, 3.9, 0 }, EISEN, METALL)
	for i = 0, 2 do P.b("zepter", { 0.5, 2.6, 0.6 }, { 0, 3.9, 0, i * 60, 0, 0 }, STAHL, METALL, if i == 0 then nil else S2) end
	P.z("zepter", { 0.8, 1.1 }, { 0, 3.9, 0 }, rgb(255, 120, 40), NEON, { glut = "glut" })
	P.z("zepter", { 0.35, 0.8 }, { 0, 2.6, 0, 0, 0, 90 }, GOLD, METALL, S2)
	P.kegel("zepter", { 0.8, 1.2, 0.8 }, { 0, 5.4, 0 }, GOLD, METALL)
	-- Mantel: vier Reihen Wellblech, jede hängt an der darüber
	for i = 1, 4 do
		local b = 1.35 + i * 0.12
		for k = -1, 1 do
			P.b("mantel" .. i, { b, 1.6, 0.16 }, { k * (b - 0.12), -0.72, 0.1 * math.abs(k) * -1, 0, -9 * k, 0 }, if (i + k) % 2 == 0 then ROT else rgb(132, 26, 34), LACK, if k == 0 then nil else { st = if i <= 2 then 1 else 2 })
		end
	end
	P.b("mantel1", { 4.0, 0.35, 0.4 }, { 0, 0.05, 0 }, GOLD, METALL, S2)
	P.b("mantel4", { 4.9, 0.25, 0.22 }, { 0, -1.45, 0 }, GOLD, METALL, S2)
	P.zone("Rumpf", "rumpf", "block", { 5.0, 4.2, 3.6 }, { 0, 1.7, 0.3 })
	P.zone("Schultern", "rumpf", "block", { 6.9, 1.4, 2.2 }, { 0, 3.05, 0 })
	P.zone("Kern", "rumpf", "block", { 2.1, 2.1, 0.9 }, { 0, 1.7, -1.7 })
	P.zone("Schaedel", "kopf", "block", { 2.2, 3.1, 2.1 }, { 0, 1.25, -0.1 })
	P.zone("Becken", "huefte", "block", { 3.2, 1.4, 2.1 }, { 0, 0, 0 })
	for _, s in { "L", "R" } do
		P.zone("Bein" .. s, "knie" .. s, "block", { 1.7, 3.5, 2.0 }, { 0, 0, -0.2 })
		P.zone("Arm" .. s, "ell" .. s, "block", { 1.6, 3.6, 1.6 }, { 0, -0.1, 0 })
	end
	F.koenig = P.plan
end

-- ---------- Sägewalze ----------
-- Zwei stehende Sägeblätter, dazwischen eine Nabe mit Gesicht, die nie mitrollt. Hinten der Kern unter zwei Klappen.
do
	local ORANGE, HELL, HEISS = rgb(244, 120, 28), rgb(255, 176, 60), rgb(255, 120, 40)
	local P = W.neu(4.6, 6.4, Vector3.new(0, 0, 2.6), 3.4)
	P.g("koerper", nil, 0, 4.6, 0)
	P.g("nabe", "koerper", 0, 0, 0)
	P.g("haube", "nabe", 0, 1.35, -0.9)
	P.g("kiefer", "nabe", 0, -0.75, -1.2)
	P.g("klappeO", "nabe", 0, 1.05, 2.25)
	P.g("klappeU", "nabe", 0, -1.05, 2.25)
	P.g("auspuff", "nabe", 0, 1.9, 0.9)
	for _, s in { "L", "R" } do
		local x = if s == "L" then -1 else 1
		P.g("blatt" .. s, "koerper", 2.05 * x, 0, 0)
		P.g("schutz" .. s, "koerper", 2.05 * x, 0, 0)
		P.g("seite" .. s, "koerper", 2.4 * x, 0, 0)
		P.g("arm" .. s, "nabe", 0.95 * x, -1.0, -1.7)
		P.g("hand" .. s, "arm" .. s, 0.25 * x, -0.35, -2.7)
		P.g("klein" .. s, "hand" .. s, 0.3 * x, 0, -0.3)
	end
	-- Nabe
	P.z("nabe", { 3.0, 4.3 }, { 0, 0, 0 }, EISEN, METALL)
	P.z("nabe", { 2.5, 4.7 }, { 0, 0, 0 }, ORANGE, LACK)
	P.z("nabe", { 3.7, 1.5 }, { 0, 0, 0 }, STAHL, METALL)
	P.b("nabe", { 2.3, 2.6, 0.9 }, { 0, 0.15, -2.1 }, DUNKEL, METALL)
	P.b("nabe", { 2.5, 0.3, 1.0 }, { 0, -0.45, -2.15 }, STAHL, METALL, S2)
	for _, x in { -1, 1 } do
		P.z("nabe", { 0.5, 1.05 }, { 0.62 * x, 0.55, -2.5, 0, 90, 0 }, STAHL, METALL)
		P.z("nabe", { 0.55, 0.78 }, { 0.62 * x, 0.55, -2.53, 0, 90, 0 }, rgb(255, 214, 90), NEON, { glut = "auge" })
		P.b("nabe", { 0.24, 2.9, 0.24 }, { 1.28 * x, 0.1, -2.55, 6, 0, 0 }, STAHL, METALL, S2)
		P.b("nabe", { 0.5, 0.5, 3.4 }, { 1.0 * x, -1.75, -0.2 }, DUNKEL, METALL, S3)
		for i = 0, 5 do
			local w = math.rad(i * 60 + 30)
			P.k("nabe", { 0.3, 0.3, 0.3 }, { 1.27 * x, math.cos(w) * 1.95, math.sin(w) * 1.95 }, STAHL, METALL, S3)
		end
	end
	for i = -1, 1 do P.b("nabe", { 0.18, 0.7, 0.2 }, { i * 0.5, -0.05, -2.62 }, STAHL, METALL, S3) end
	-- Kern hinten
	P.z("nabe", { 0.7, 2.7 }, { 0, 0, 2.15, 0, 90, 0 }, DUNKEL, METALL)
	P.k("nabe", { 1.9, 1.9, 1.9 }, { 0, 0, 2.2 }, KERN, NEON, { glut = "kern" })
	for _, x in { -1, 1 } do
		P.b("nabe", { 0.25, 2.8, 0.5 }, { 1.3 * x, 0, 2.5 }, STAHL, METALL, S2)
		P.s("nabe", 0.28, { 0.9 * x, 1.9, 1.2 }, { 1.1 * x, -1.6, 1.6 }, KUPFER, METALL, S3)
	end
	P.b("klappeO", { 2.4, 1.2, 0.25 }, { 0, -0.5, 0.75 }, ORANGE, LACK)
	P.b("klappeO", { 2.4, 0.2, 0.3 }, { 0, -0.95, 0.78 }, DUNKEL, METALL, S3)
	P.b("klappeU", { 2.4, 1.2, 0.25 }, { 0, 0.5, 0.75 }, ORANGE, LACK)
	-- Motorhaube als Stirn: schräg über den Augen, das macht ihn zornig
	P.b("haube", { 2.7, 0.4, 2.1 }, { 0, 0.15, -0.9, -14, 0, 0 }, ORANGE, LACK)
	P.w("haube", { 2.7, 0.45, 0.8 }, { 0, -0.18, -2.15, -14, 0, 180 }, ORANGE, LACK, S2)
	P.b("haube", { 0.5, 0.44, 2.15 }, { 0, 0.18, -0.9, -14, 0, 0 }, DUNKEL, LACK)
	P.b("haube", { 1.0, 0.5, 0.9 }, { 0, 0.5, -0.4, -14, 0, 0 }, EISEN, METALL, S2)
	for i = -1, 1 do P.b("haube", { 0.16, 0.2, 0.95 }, { i * 0.3, 0.75, -0.45, -14, 0, 0 }, DUNKEL, METALL, S3) end
	-- Stoßstange als Kiefer mit Zähnen
	P.b("kiefer", { 2.7, 0.55, 0.7 }, { 0, -0.5, -1.2 }, STAHL, METALL)
	for i = 0, 3 do P.w("kiefer", { 0.42, 0.55, 0.42 }, { -0.95 + i * 0.63, -0.02, -1.3 }, STAHL, METALL, if i % 3 == 0 then nil else S2) end
	-- Auspuff
	for _, x in { -1, 1 } do
		P.s("auspuff", 0.5, { 0.6 * x, -0.2, 0 }, { 0.75 * x, 2.0, 0.7 }, STAHL, METALL)
		P.s("auspuff", 0.62, { 0.73 * x, 1.7, 0.6 }, { 0.8 * x, 2.4, 0.9 }, DUNKEL, METALL, S2)
	end
	for _, s in { "L", "R" } do
		local x = if s == "L" then -1 else 1
		local b = "blatt" .. s
		-- Sägeblatt: Scheibe und vier gedrehte Platten, ihre Ecken sind die 16 Zähne
		P.z(b, { 0.44, 8.1 }, { 0, 0, 0 }, STAHL, METALL)
		for i = 0, 3 do P.b(b, { 0.3 + i * 0.03, 6.55, 6.55 }, { 0, 0, 0, i * 22.5, 0, 0 }, rgb(206, 212, 220), METALL, { glut = "zahn" }) end
		for i = 0, 7 do P.b(b, { 0.5, 0.75, 0.3 }, { 0, math.cos(math.rad(i * 45 + 12)) * 4.1, math.sin(math.rad(i * 45 + 12)) * 4.1, i * 45 + 40, 0, 0 }, STAHL, METALL, S3) end
		P.z(b, { 0.52, 6.6 }, { 0, 0, 0 }, rgb(120, 128, 140), METALL)
		P.z(b, { 0.6, 4.2 }, { 0, 0, 0 }, ORANGE, LACK)
		P.z(b, { 0.7, 2.4 }, { 0, 0, 0 }, DUNKEL, METALL)
		P.z(b, { 1.1, 1.2 }, { 0.1 * x, 0, 0 }, HELL, METALL)
		-- dunkle Löcher: Daran sieht man, wie schnell es sich dreht
		for i = 0, 5 do
			local w = math.rad(i * 60)
			P.z(b, { 0.58, 0.95 }, { 0, math.cos(w) * 2.72, math.sin(w) * 2.72 }, DUNKEL, LACK, if i % 2 == 0 then nil else S2)
		end
		P.z(b, { 0.4, 8.35 }, { 0, 0, 0 }, HEISS, NEON, { ph = 2, glut = "glut" })
		-- Schutzblech (Phase 1)
		for i = 0, 5 do
			local w = math.rad(-52 + i * 25)
			P.b("schutz" .. s, { 1.25, 0.3, 2.25 }, { 0, math.cos(w) * 4.95, math.sin(w) * 4.95, -52 + i * 25, 0, 0 }, if i % 2 == 0 then ORANGE else DUNKEL, LACK, if i == 0 or i == 5 then { st = 2, ph = 1 } else { ph = 1 })
		end
		P.s("schutz" .. s, 0.35, { 0.55 * x, 0, 0 }, { 0.55 * x, 4.8, 0 }, EISEN, METALL, { ph = 1 })
		P.s("schutz" .. s, 0.3, { 0.55 * x, 0, 0 }, { 0.55 * x, 3.2, 3.6 }, EISEN, METALL, { st = 2, ph = 1 })
		-- Seitenblatt (Phase 2)
		P.z("seite" .. s, { 1.6, 0.6 }, { 0, 0, 0 }, DUNKEL, METALL, { ph = 2 })
		for i = 0, 2 do P.b("seite" .. s, { 0.26 + i * 0.03, 3.1, 3.1 }, { 0.5 * x, 0, 0, i * 30, 0, 0 }, STAHL, METALL, { ph = 2, glut = "zahn" }) end
		P.z("seite" .. s, { 0.5, 2.2 }, { 0.5 * x, 0, 0 }, HEISS, NEON, { ph = 2, glut = "glut" })
		-- Greifarm mit kleinem Blatt
		P.k("arm" .. s, { 0.95, 0.95, 0.95 }, { 0, 0, 0 }, DUNKEL, METALL, S2)
		P.s("arm" .. s, 0.55, { 0, 0, 0 }, { 0.25 * x, -0.35, -2.7 }, ORANGE, LACK)
		P.s("arm" .. s, 0.22, { 0, 0.4, 0 }, { 0.25 * x, 0.05, -2.3 }, STAHL, METALL, S3)
		P.b("hand" .. s, { 0.4, 0.7, 0.9 }, { 0, 0, -0.1 }, EISEN, METALL)
		P.z("klein" .. s, { 0.2, 2.1 }, { 0, 0, -0.4 }, STAHL, METALL, { nur = "klein" })
		for i = 0, 2 do P.b("klein" .. s, { 0.15 + i * 0.02, 1.75, 1.75 }, { 0, 0, -0.4, i * 30, 0, 0 }, rgb(206, 212, 220), METALL, { st = if i == 0 then 1 else 2, nur = "klein", glut = "zahn" }) end
		P.z("klein" .. s, { 0.3, 0.7 }, { 0, 0, -0.4 }, DUNKEL, METALL, { st = 2, nur = "klein" })
	end
	P.zone("Rumpf", "nabe", "kugel", { 4.8, 4.8, 4.8 }, { 0, 0, 0 })
	P.zone("Stirn", "nabe", "block", { 2.6, 3.2, 1.6 }, { 0, 0.2, -2.4 })
	P.zone("Kern", "nabe", "block", { 2.8, 2.8, 1.5 }, { 0, 0, 2.7 })
	P.zone("BlattL", "blattL", "walze", { 1.0, 8.9, 8.9 }, { 0, 0, 0 })
	P.zone("BlattR", "blattR", "walze", { 1.0, 8.9, 8.9 }, { 0, 0, 0 })
	F.saege = P.plan
end

-- ---------- Magnetkoloss ----------
-- Gedrungener Leib auf Säulenbeinen, statt des Kopfs ein Hufeisen, die Fäuste schweben frei. Der Kern sitzt im Rücken; ist er leer, sieht man ihn auch vorn.
do
	local ROT, ROTD, SILBER, BLAU = rgb(196, 40, 44), rgb(132, 28, 34), rgb(214, 220, 228), rgb(110, 176, 255)
	local P = W.neu(5.4, 7.4, Vector3.new(0, 0.4, 2.8), 3.6)
	P.g("huefte", nil, 0, 3.2, 0)
	P.g("rumpf", "huefte", 0, 0.5, 0)
	P.g("hals", "rumpf", 0, 3.5, 0)
	P.g("eisen", "hals", 0, 0.5, 0)
	for _, s in { "L", "R" } do
		local x = if s == "L" then -1 else 1
		P.g("bein" .. s, "huefte", 1.6 * x, -0.2, 0)
		P.g("knie" .. s, "bein" .. s, 0, -1.35, 0)
		P.g("fuss" .. s, "knie" .. s, 0, -1.3, 0)
		P.g("faust" .. s, "rumpf", 4.7 * x, 0.6, -0.7)
	end
	for i = 1, 6 do P.g("platte" .. i, "rumpf", 0, 2.0, 0, { 0, i * 60 - 30, 0 }) end
	P.g("schirm", "rumpf", 0, 2.4, -4.6)
	for i = 1, 3 do P.g("funke" .. i, "eisen", 0, 4.2, 0) end
	-- Beine: Säulen aus Ringen, unten breite Teller
	P.z("huefte", { 1.0, 3.9 }, { 0, 0.1, 0, 0, 0, 90 }, EISEN, METALL)
	P.b("huefte", { 4.6, 0.8, 1.6 }, { 0, -0.2, 0 }, DUNKEL, METALL)
	for _, s in { "L", "R" } do
		P.z("bein" .. s, { 1.3, 1.9 }, { 0, -0.6, 0, 0, 0, 90 }, ROTD, ROSTIG)
		P.z("bein" .. s, { 0.3, 2.15 }, { 0, -0.35, 0, 0, 0, 90 }, KUPFER, METALL, S2)
		P.z("bein" .. s, { 0.3, 2.15 }, { 0, -0.85, 0, 0, 0, 90 }, KUPFER, METALL, S3)
		P.k("knie" .. s, { 1.7, 1.7, 1.7 }, { 0, 0, 0 }, DUNKEL, METALL)
		P.z("knie" .. s, { 1.0, 2.1 }, { 0, -0.7, 0, 0, 0, 90 }, EISEN, METALL)
		P.b("knie" .. s, { 1.3, 1.1, 0.35 }, { 0, -0.35, -0.98, 8, 0, 0 }, ROT, LACK, S2)
		P.z("fuss" .. s, { 0.45, 2.9 }, { 0, -0.05, 0, 0, 0, 90 }, SILBER, METALL)
		P.z("fuss" .. s, { 0.25, 3.2 }, { 0, -0.24, 0, 0, 0, 90 }, DUNKEL, METALL, S2)
		for i = 0, 2 do P.b("fuss" .. s, { 0.5, 0.5, 0.8 }, { (i - 1) * 0.85, 0.05, -1.35 + 0.18 * math.abs(i - 1) }, EISEN, METALL, S3) end
	end
	-- Leib: Spule zwischen zwei Eisentellern
	P.z("rumpf", { 0.7, 4.7 }, { 0, 0.35, 0, 0, 0, 90 }, EISEN, METALL)
	P.z("rumpf", { 2.6, 4.1 }, { 0, 1.8, 0, 0, 0, 90 }, DUNKEL, METALL)
	for i = 0, 4 do P.z("rumpf", { 0.36, 4.55 }, { 0, 0.98 + i * 0.44, 0, 0, 0, 90 }, if i % 2 == 0 then KUPFER else rgb(168, 92, 52), METALL, if i % 2 == 0 then nil else S2) end
	P.z("rumpf", { 0.7, 5.0 }, { 0, 3.25, 0, 0, 0, 90 }, EISEN, METALL)
	P.z("rumpf", { 0.3, 4.2 }, { 0, 3.65, 0, 0, 0, 90 }, ROTD, LACK, S2)
	for i = 0, 5 do
		local w = math.rad(i * 60)
		P.s("rumpf", 0.34, { math.sin(w) * 2.38, 0.5, math.cos(w) * 2.38 }, { math.sin(w) * 2.38, 3.2, math.cos(w) * 2.38 }, STAHL, METALL, if i % 3 == 0 then S2 else S3)
	end
	P.b("rumpf", { 2.4, 2.4, 0.7 }, { 0, 1.8, 2.2 }, DUNKEL, METALL)
	P.k("rumpf", { 1.9, 1.9, 1.9 }, { 0, 1.8, 2.5 }, KERN, NEON, { glut = "kern" })
	for _, x in { -1, 1 } do
		P.b("rumpf", { 0.4, 2.7, 1.0 }, { 1.35 * x, 1.8, 2.5 }, SILBER, METALL, S2)
		P.s("rumpf", 0.3, { 1.5 * x, 3.2, 1.6 }, { 1.0 * x, 2.6, 2.7 }, KUPFER, METALL, S3)
	end
	P.z("rumpf", { 0.6, 1.9 }, { 0, 1.8, -2.1, 0, 90, 0 }, SILBER, METALL)
	P.z("rumpf", { 0.65, 1.35 }, { 0, 1.8, -2.15, 0, 90, 0 }, KERN, NEON, { glut = "vorn" })
	for i = 0, 2 do P.b("rumpf", { 1.7, 0.2, 0.2 }, { 0, 1.35 + i * 0.45, -2.5 }, DUNKEL, METALL, S2) end
	-- Panzerplatten: liegen an, in Phase 2 kreisen sie um ihn
	for i = 1, 6 do
		local j = "platte" .. i
		if i ~= 3 and i ~= 4 then -- hinten bleibt der Kern frei
			P.b(j, { 2.4, 2.1, 0.4 }, { 0, 0.05, -2.75, 6, 0, 0 }, if i % 2 == 0 then ROT else ROTD, LACK)
			P.b(j, { 2.5, 0.3, 0.5 }, { 0, 1.0, -2.68, 6, 0, 0 }, SILBER, METALL, S2)
			P.k(j, { 0.3, 0.3, 0.3 }, { 0.85, -0.6, -3.0 }, STAHL, METALL, S3)
			P.k(j, { 0.3, 0.3, 0.3 }, { -0.85, -0.6, -3.0 }, STAHL, METALL, S3)
		else
			P.b(j, { 1.0, 2.1, 0.4 }, { if i == 3 then 0.95 else -0.95, 0.05, -2.75, 6, 0, 0 }, ROTD, LACK, S2)
		end
	end
	-- Hufeisen: Bogen aus neun Stücken, zwei Schenkel, silberne Pole. Die Augen sitzen im Bogen
	P.z("hals", { 0.8, 2.4 }, { 0, 0, 0, 0, 0, 90 }, DUNKEL, METALL)
	P.z("hals", { 0.4, 3.0 }, { 0, 0.15, 0, 0, 0, 90 }, SILBER, METALL, S2)
	for i = 0, 8 do
		local w = math.rad(180 + i * 22.5)
		P.b("eisen", { 1.5, 1.22, 1.7 }, { math.cos(w) * 2.05, 2.45 + math.sin(w) * 2.05, 0, 0, 0, i * 22.5 + 90 + 90 }, ROT, LACK)
	end
	for _, x in { -1, 1 } do
		P.b("eisen", { 1.5, 1.7, 1.7 }, { 2.05 * x, 3.2, 0 }, ROT, LACK)
		P.b("eisen", { 1.6, 1.25, 1.8 }, { 2.05 * x, 4.6, 0 }, SILBER, METALL)
		P.b("eisen", { 1.4, 0.2, 1.6 }, { 2.05 * x, 5.28, 0 }, BLAU, NEON, { glut = "glut" })
		P.b("eisen", { 1.62, 0.22, 1.82 }, { 2.05 * x, 3.95, 0 }, DUNKEL, METALL, S2)
		-- Phase 2: die Pole glühen, die Spule darunter auch
		P.b("eisen", { 1.7, 0.7, 1.9 }, { 2.05 * x, 4.75, 0 }, BLAU, NEON, { ph = 2, glut = "glut" })
		P.b("eisen", { 1.6, 0.16, 1.8 }, { 2.05 * x, 3.3, 0 }, BLAU, NEON, { ph = 2, glut = "glut", st = 2 })
		P.z("eisen", { 0.4, 0.95 }, { 0.72 * x, 0.62, -0.85, 0, 90, 0 }, DUNKEL, METALL)
		P.z("eisen", { 0.45, 0.62 }, { 0.72 * x, 0.62, -0.9, 0, 90, 0 }, BLAU, NEON, { glut = "auge" })
		P.b("eisen", { 0.95, 0.24, 0.5 }, { 0.72 * x, 1.08, -0.95, 0, 0, 18 * x }, ROTD, LACK)
		for i = 0, 3 do P.z("eisen", { 1.75, 0.24 }, { 2.05 * x, 2.7 + i * 0.32, 0 }, KUPFER, METALL, S3) end
	end
	P.b("eisen", { 1.5, 0.22, 0.2 }, { 0, 0.05, -0.9 }, DUNKEL, METALL, S2)
	-- Funken zwischen den Polen
	for i = 1, 3 do P.b("funke" .. i, { 1.2, 0.26, 0.26 }, { 0, 0, 0 }, rgb(190, 224, 255), NEON, { nur = "funken" }) end
	-- Fäuste: Schrottwürfel
	for _, s in { "L", "R" } do
		local x = if s == "L" then -1 else 1
		local j = "faust" .. s
		P.b(j, { 2.1, 2.1, 2.2 }, { 0, 0, 0 }, ROST, ROSTIG)
		P.b(j, { 2.35, 0.8, 1.5 }, { 0.1 * x, 0.5, 0.2, 6, 12, 5 }, EISEN, METALL)
		P.b(j, { 1.3, 1.6, 2.5 }, { -0.35 * x, -0.2, -0.1, -8, 6, 9 }, rgb(92, 116, 128), ROSTIG)
		P.z(j, { 0.5, 1.5 }, { 1.0 * x, 0.1, 0.2, 0, 14, 0 }, DUNKEL, METALL, S2)
		P.z(j, { 0.56, 0.8 }, { 1.02 * x, 0.1, 0.2, 0, 14, 0 }, STAHL, METALL, S2)
		for i = 0, 2 do P.b(j, { 0.58, 0.8, 0.6 }, { (i - 1) * 0.68, -0.15 + 0.1 * i, -1.3, 4, 0, 0 }, SILBER, METALL, if i == 1 then nil else S2) end
		P.s(j, 0.3, { -0.6 * x, 0.8, 0.9 }, { 0.5 * x, 1.6, 0.5 }, KUPFER, METALL, S2)
		P.b(j, { 0.9, 0.2, 1.4 }, { 0.3 * x, -1.1, 0.2, 0, 20, 8 }, ROT, LACK, S3)
		P.z(j, { 0.3, 0.9 }, { -0.2 * x, 0.2, 1.2, 0, 90, 0 }, BLAU, NEON, { st = 2, glut = "glut" })
	end
	-- Schirm (nur beim Polschild): gewölbt aus drei Scheiben
	P.b("schirm", { 7.0, 7.6, 0.16 }, { 0, 0, 0 }, BLAU, NEON, { nur = "schirm", t = 0.72 })
	for _, x in { -1, 1 } do
		P.b("schirm", { 3.4, 7.0, 0.16 }, { 4.95 * x, 0, 0.75, 0, -28 * x, 0 }, BLAU, NEON, { nur = "schirm", t = 0.76 })
		P.b("schirm", { 0.18, 7.6, 0.3 }, { 3.5 * x, 0, 0 }, rgb(220, 238, 255), NEON, { nur = "schirm", t = 0.1 })
		P.b("schirm", { 7.0, 0.18, 0.3 }, { 0, 3.8 * x, 0 }, rgb(220, 238, 255), NEON, { nur = "schirm", t = 0.1 })
	end
	P.zone("Rumpf", "rumpf", "block", { 5.0, 3.8, 4.6 }, { 0, 1.9, 0 })
	P.zone("Kern", "rumpf", "block", { 2.4, 2.4, 1.4 }, { 0, 1.8, 2.7 })
	P.zone("Eisen", "eisen", "block", { 5.6, 2.6, 1.8 }, { 0, 1.2, 0 })
	for _, s in { "L", "R" } do
		local x = if s == "L" then -1 else 1
		P.zone("Pol" .. s, "eisen", "block", { 1.7, 3.0, 1.9 }, { 2.05 * x, 3.9, 0 })
		P.zone("Bein" .. s, "knie" .. s, "block", { 2.1, 3.1, 2.1 }, { 0, -0.1, 0 })
		P.zone("Faust" .. s, "faust" .. s, "block", { 2.5, 2.5, 2.7 }, { 0, 0, 0 })
	end
	F.magnet = P.plan
end

-- ---------- Schrotthornisse ----------
-- Fliegt: Kopf mit Linsen, Brust mit Turbinen, vier Flügel, Leib aus fünf Ringen, am Ende ein Bohrer. Der Kern ist der leuchtende Ring am Leib.
do
	local GELB, SCHWARZ, BERN, HAUT = rgb(250, 196, 36), rgb(34, 34, 40), rgb(255, 170, 40), rgb(190, 226, 240)
	local P = W.neu(8.6, 7.6, Vector3.new(0, -1.1, 2.9), 4.4)
	P.g("koerper", nil, 0, 8.6, 0)
	P.g("kopf", "koerper", 0, 0.05, -1.75)
	P.g("leib1", "koerper", 0, -0.15, 1.35, { 18, 0, 0 })
	P.g("leib2", "leib1", 0, 0, 1.0, { 16, 0, 0 })
	P.g("leib3", "leib2", 0, 0, 1.05, { 18, 0, 0 })
	P.g("leib4", "leib3", 0, 0, 1.0, { 20, 0, 0 })
	P.g("leib5", "leib4", 0, 0, 0.9, { 18, 0, 0 })
	P.g("bohrer", "leib5", 0, 0, 0.75)
	for _, s in { "L", "R" } do
		local x = if s == "L" then -1 else 1
		P.g("zange" .. s, "kopf", 0.42 * x, -0.5, -0.8)
		P.g("fuehler" .. s, "kopf", 0.35 * x, 0.75, -0.45)
		P.g("rotor" .. s, "koerper", 1.75 * x, 0.35, 0.25)
		P.g("fluegelV" .. s, "koerper", 0.75 * x, 1.25, -0.35, { 0, -14 * x, 0 })
		P.g("fluegelH" .. s, "koerper", 0.75 * x, 1.2, 0.65, { 0, 20 * x, 0 })
		P.g("fluegelU" .. s, "koerper", 0.8 * x, -0.5, 0.5, { 0, 8 * x, 0 })
		for i = 1, 3 do
			P.g("bein" .. i .. s, "koerper", 0.75 * x, -1.0, -0.9 + i * 0.55)
			P.g("fuss" .. i .. s, "bein" .. i .. s, 0.75 * x, -0.95, -0.1)
		end
	end
	-- Brust
	P.k("koerper", { 3.1, 3.1, 3.1 }, { 0, 0, 0 }, SCHWARZ, LACK)
	P.z("koerper", { 1.1, 3.3 }, { 0, 0.05, -0.2, 0, 90, 0 }, GELB, LACK)
	P.b("koerper", { 1.5, 0.6, 2.6 }, { 0, 1.35, 0.1 }, EISEN, METALL)
	P.b("koerper", { 0.8, 0.5, 2.0 }, { 0, 1.7, 0.1 }, GELB, LACK, S2)
	for i = -1, 1 do P.b("koerper", { 1.7, 0.2, 0.25 }, { 0, 1.65, 0.1 + i * 0.6 }, DUNKEL, METALL, S3) end
	P.z("koerper", { 0.9, 1.5 }, { 0, 0, -1.35, 0, 90, 0 }, DUNKEL, METALL, S2)
	P.b("koerper", { 1.4, 0.35, 1.6 }, { 0, -1.45, 0 }, KUPFER, METALL, S2)
	for _, s in { "L", "R" } do
		local x = if s == "L" then -1 else 1
		-- Turbine
		P.z("koerper", { 2.3, 1.5 }, { 1.75 * x, 0.35, 0.3, 0, 90, 0 }, GELB, LACK)
		P.z("koerper", { 2.5, 1.2 }, { 1.75 * x, 0.35, 0.3, 0, 90, 0 }, SCHWARZ, METALL)
		P.z("koerper", { 0.4, 1.0 }, { 1.75 * x, 0.35, 1.5, 0, 90, 0 }, BERN, NEON, { glut = "glut" })
		P.z("koerper", { 0.35, 1.62 }, { 1.75 * x, 0.35, -0.75, 0, 90, 0 }, STAHL, METALL, S2)
		for i = 0, 1 do P.b("rotor" .. s, { 1.15, 0.24, 0.12 }, { 0, 0, -0.98, 0, 0, i * 90 + 20 }, STAHL, METALL, if i == 0 then S2 else S3) end
		P.s("koerper", 0.2, { 0.8 * x, 1.1, 0.9 }, { 1.7 * x, 0.9, 0.8 }, KUPFER, METALL, S3)
		-- Flügel: Holm aus Kupfer, Haut aus trübem Blech-Glas, zwei Adern
		for _, art in { "V", "H", "U" } do
			local j = "fluegel" .. art .. s
			local lang = if art == "V" then 5.9 elseif art == "H" then 4.5 else 3.8
			local tief = if art == "V" then 1.75 elseif art == "H" then 1.45 else 1.1
			local e = if art == "U" then 2 else nil
			P.s(j, 0.24, { 0, 0, -0.1 }, { lang * x, 0.15, -0.35 }, KUPFER, METALL, { ph = e })
			P.b(j, { lang * 0.62, 0.08, tief }, { lang * 0.42 * x, 0.06, tief * 0.36 }, HAUT, GLAS, { ph = e, t = 0.35 })
			P.b(j, { lang * 0.36, 0.08, tief * 0.72 }, { lang * 0.83 * x, 0.12, tief * 0.2, 0, 6 * x, 0 }, HAUT, GLAS, { ph = e, t = 0.35 })
			P.s(j, 0.12, { 0.5 * x, 0.08, 0.1 }, { lang * 0.7 * x, 0.12, tief * 0.75 }, KUPFER, METALL, { ph = e, st = 2 })
			P.s(j, 0.1, { 1.2 * x, 0.1, -0.1 }, { lang * 0.95 * x, 0.15, tief * 0.3 }, KUPFER, METALL, { ph = e, st = 3 })
			P.k(j, { 0.55, 0.55, 0.55 }, { 0, 0, 0 }, DUNKEL, METALL, { ph = e, st = 2 })
		end
		for i = 1, 3 do
			P.s("bein" .. i .. s, 0.22, { 0, 0, 0 }, { 0.75 * x, -0.95, -0.1 }, EISEN, METALL, S2)
			P.s("fuss" .. i .. s, 0.15, { 0, 0, 0 }, { -0.15 * x, -1.15, 0.35 }, DUNKEL, METALL, S2)
			P.k("fuss" .. i .. s, { 0.34, 0.34, 0.34 }, { 0, 0, 0 }, KUPFER, METALL, S3)
		end
	end
	-- Kopf
	P.k("kopf", { 2.0, 2.0, 2.0 }, { 0, 0, -0.35 }, GELB, LACK)
	P.b("kopf", { 0.5, 0.35, 1.7 }, { 0, 0.88, -0.35, -6, 0, 0 }, SCHWARZ, LACK)
	P.b("kopf", { 1.1, 0.6, 0.5 }, { 0, -0.55, -1.15, 12, 0, 0 }, DUNKEL, METALL)
	for _, s in { "L", "R" } do
		local x = if s == "L" then -1 else 1
		P.k("kopf", { 1.25, 1.25, 1.25 }, { 0.72 * x, 0.18, -0.72 }, DUNKEL, METALL)
		P.k("kopf", { 1.05, 1.05, 1.05 }, { 0.8 * x, 0.2, -0.86 }, rgb(255, 84, 50), NEON, { glut = "auge" })
		P.b("kopf", { 1.0, 0.22, 0.9 }, { 0.72 * x, 0.72, -0.95, -8, 0, 20 * x }, SCHWARZ, LACK, S2)
		P.s("zange" .. s, 0.34, { 0, 0, 0 }, { 0.3 * x, -0.15, -0.75 }, STAHL, METALL)
		P.s("zange" .. s, 0.24, { 0.3 * x, -0.15, -0.75 }, { -0.12 * x, -0.2, -1.4 }, STAHL, METALL)
		P.s("fuehler" .. s, 0.14, { 0, 0, 0 }, { 0.35 * x, 0.9, -0.5 }, KUPFER, METALL, S2)
		P.s("fuehler" .. s, 0.1, { 0.35 * x, 0.9, -0.5 }, { 0.6 * x, 1.0, -1.4 }, KUPFER, METALL, S2)
		P.k("fuehler" .. s, { 0.3, 0.3, 0.3 }, { 0.6 * x, 1.0, -1.45 }, BERN, NEON, { st = 2, glut = "glut" })
	end
	-- Leib: fünf Ringe, abwechselnd gelb und schwarz, zum Ende hin schmaler
	for i, d in { 2.2, 2.75, 2.6, 2.1, 1.45 } do
		local j = "leib" .. i
		P.z(j, { 0.95, d }, { 0, 0, 0.5, 0, 90, 0 }, if i % 2 == 1 then SCHWARZ else GELB, LACK)
		P.z(j, { 0.24, d + 0.22 }, { 0, 0, 0.92, 0, 90, 0 }, EISEN, METALL, if i == 2 then nil else S2)
		P.k(j, { d * 0.8, d * 0.8, d * 0.8 }, { 0, 0, 0 }, DUNKEL, METALL, S2)
		for k = 0, 3 do
			local w = math.rad(45 + k * 90)
			P.k(j, { 0.24, 0.24, 0.24 }, { math.cos(w) * d / 2, math.sin(w) * d / 2, 0.45 }, STAHL, METALL, S3)
		end
		if i >= 2 and i <= 4 then
			-- Phase 2: Die Panzerung klappt auf, darunter glüht es
			P.z(j, { 0.4, d + 0.12 }, { 0, 0, 0.45, 0, 90, 0 }, BERN, NEON, { ph = 2, glut = "glut" })
			P.b(j, { d * 0.6, 0.18, 0.95 }, { 0, d / 2 + 0.05, 0.5 }, if i % 2 == 1 then GELB else SCHWARZ, LACK, { st = 2, ph = 1 })
		end
	end
	P.z("leib3", { 0.55, 3.0 }, { 0, 0, 0.02, 0, 90, 0 }, KERN, NEON, { glut = "kern" })
	for i = 0, 5 do
		local w = math.rad(i * 60)
		P.b("leib3", { 0.35, 0.3, 0.8 }, { math.cos(w) * 1.52, math.sin(w) * 1.52, 0.02, 0, 0, i * 60 }, DUNKEL, METALL, if i % 2 == 0 then S2 else S3)
	end
	-- Bohrer
	P.z("bohrer", { 0.5, 1.2 }, { 0, 0, 0.1, 0, 90, 0 }, DUNKEL, METALL)
	P.kegel("bohrer", { 1.0, 2.5, 1.0 }, { 0, 0, 1.5, 90, 0, 0 }, STAHL, METALL)
	for i = 0, 3 do P.z("bohrer", { 0.14, 1.12 - i * 0.24 }, { 0, 0, 0.55 + i * 0.45, 0, 90 + 14, 0 }, KUPFER, METALL, if i < 2 then nil else S2) end
	P.zone("Rumpf", "koerper", "kugel", { 3.6, 3.6, 3.6 }, { 0, 0, 0 })
	P.zone("Kopfteil", "kopf", "kugel", { 2.5, 2.5, 2.5 }, { 0, 0, -0.5 })
	for _, s in { "L", "R" } do P.zone("Turbine" .. s, "koerper", "block", { 1.6, 1.6, 2.6 }, { if s == "L" then -1.75 else 1.75, 0.35, 0.3 }) end
	-- Flügel: Wer sie sieht, trifft sie auch
	for _, s in { "L", "R" } do
		local x = if s == "L" then -1 else 1
		P.zone("FluegelV" .. s, "fluegelV" .. s, "block", { 4.7, 0.4, 1.9 }, { 2.4 * x, 0.08, 0.4 })
		P.zone("FluegelH" .. s, "fluegelH" .. s, "block", { 3.9, 0.4, 1.6 }, { 2.1 * x, 0.08, 0.35 })
	end
	P.zone("Leib", "leib1", "block", { 2.7, 2.7, 2.0 }, { 0, 0, 0.9 })
	P.zone("Kern", "leib3", "block", { 3.1, 3.1, 1.1 }, { 0, 0, 0.1 })
	P.zone("Hinterleib", "leib4", "block", { 2.2, 2.2, 1.9 }, { 0, 0, 0.7 })
	P.zone("Stachel", "bohrer", "block", { 1.0, 1.0, 2.6 }, { 0, 0, 1.3 })
	F.hornisse = P.plan
end

return F :: { [string]: W.Plan }
