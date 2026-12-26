--!strict
-- Bauplan: Haldentitan, der Boss von Welle 100. Ein Oberkörper, der aus einem Wall von Schrott ragt, dreimal so hoch wie ein Spieler. Seine sechs Arme stammen von
-- den anderen Bossen: zwei Sägen (tief), zwei Magnetfäuste (Schultern), zwei Ofenrohre (Rücken). Jeder lässt sich abschießen (P.arm, Trefferflächen „Arm_<name>“).
-- Wie ein Plan entsteht, steht in BossWerk.luau; wie er sich bewegt, in client/Bossregung3.luau. Höchstens 220 / 140 / 80 Teile.
local W = require(script.Parent.BossWerk)
local rgb = Color3.fromRGB
local STAHL, EISEN, DUNKEL, ROST, ROSTHELL, KUPFER, KERN = W.STAHL, W.EISEN, W.DUNKEL, W.ROST, W.ROSTHELL, W.KUPFER, W.KERN
local METALL, LACK, NEON, ROSTIG = W.METALL, W.LACK, W.NEON, W.ROSTIG
local S2, S3 = { st = 2 }, { st = 3 }
local SONNE = { 96, 62, 24, -24, -62, -96 } -- Winkel der Kranträger im Rücken
local F = {}

do
	local WEISS, GRAU, LILA, GOLD, ORANGE, ROT = rgb(222, 224, 232), rgb(150, 154, 168), rgb(176, 104, 255), rgb(240, 190, 72), rgb(244, 120, 28), rgb(196, 40, 44)
	local P = W.neu(7.8, 12, Vector3.new(0, 0.7, -3.4), 5)
	P.plan.phasen = { 0.6, 0.25 }
	P.g("halde", nil, 0, 0, 0)
	P.g("leib", nil, 0, 3.4, 0)
	P.g("rumpf", "leib", 0, 2.4, 0)
	P.g("brustL", "rumpf", -0.25, 2.6, -2.35)
	P.g("brustR", "rumpf", 0.25, 2.6, -2.35)
	P.g("hals", "rumpf", 0, 5.1, -0.8)
	P.g("kopf", "hals", 0, 0.6, -0.4)
	P.g("kiefer", "kopf", 0, -0.35, -0.5)
	P.g("krone", "kopf", 0, 2.1, 0.1, { 9, 0, -9 })
	for i = 1, 6 do P.g("brocken" .. i, nil, 0, 0, 0) end
	for i = 1, 4 do P.g("strahl" .. i, "rumpf", 0, 2.4, 0) end
	for _, s in { "L", "R" } do
		local x = if s == "L" then -1 else 1
		P.g("saege" .. s, "rumpf", 3.0 * x, 0.4, -0.8)
		P.g("saegeU" .. s, "saege" .. s, 2.9 * x, -0.9, -0.6)
		P.g("saegeB" .. s, "saegeU" .. s, 0.2 * x, -0.6, -3.4)
		P.g("faust" .. s, "rumpf", 3.7 * x, 3.7, 0)
		P.g("faustU" .. s, "faust" .. s, 2.6 * x, -1.6, -0.2)
		P.g("faustB" .. s, "faustU" .. s, 0.9 * x, -2.9, -1.2)
		P.g("rohr" .. s, "rumpf", 2.0 * x, 4.4, 1.7)
		P.g("rohrU" .. s, "rohr" .. s, 0.9 * x, 2.1, 0.7)
		for i = 1, 5 do P.g("mast" .. i .. s, nil, 0, -40, 0) end -- der ausgefahrene Sägearm; sonst tief unter der Erde
	end
	-- Die Halde: ein Wall aus gekipptem Schrott. Fester Zufall, damit alle dasselbe sehen
	local zahl = 7
	local function wurf(): number
		zahl = (zahl * 73 + 41) % 1009
		return zahl / 1009
	end
	local FARBEN = { ROST, EISEN, rgb(92, 104, 116), ROSTHELL, rgb(104, 104, 78), DUNKEL }
	P.z("halde", { 1.3, 10.4 }, { 0, 0.5, 0, 0, 0, 90 }, rgb(84, 74, 68), ROSTIG)
	P.z("halde", { 1.5, 7.6 }, { 0, 1.7, 0, 0, 0, 90 }, rgb(70, 66, 68), ROSTIG)
	for i = 0, 12 do
		local w = i / 13 * 360 + wurf() * 14
		local c, s = math.cos(math.rad(w)), math.sin(math.rad(w))
		local r = 4.5 + wurf() * 0.9
		P.b("halde", { 2.6 + wurf() * 1.2, 1.2 + wurf() * 1.0, 1.7 + wurf() * 0.9 }, { s * r, 0.75 + wurf() * 0.5, c * r, 22 + wurf() * 26, w + wurf() * 30, wurf() * 40 - 20 }, FARBEN[i % 6 + 1], if i % 3 == 0 then METALL else ROSTIG, if i % 3 == 0 then nil elseif i % 4 == 1 or i % 4 == 2 then S2 else S3)
	end
	for i = 0, 7 do
		local w = i / 8 * 360 + 20 + wurf() * 20
		local c, s = math.cos(math.rad(w)), math.sin(math.rad(w))
		P.b("halde", { 2.2 + wurf(), 1.1 + wurf(), 1.6 + wurf() * 0.6 }, { s * 3.2, 2.2 + wurf() * 0.6, c * 3.2, 30 + wurf() * 20, w + wurf() * 30, wurf() * 50 - 25 }, FARBEN[(i * 5 + 2) % 6 + 1], ROSTIG, S3)
	end
	-- was so alles im Haufen steckt: ein Autoreifen, ein Sägeblatt, ein Magnet, Rohre
	P.z("halde", { 0.9, 2.6 }, { 3.8, 1.7, -2.6, 0, 40, 28 }, DUNKEL, LACK, S3)
	P.z("halde", { 0.95, 1.3 }, { 3.8, 1.7, -2.6, 0, 40, 28 }, STAHL, METALL, S3)
	for i = 0, 2 do P.b("halde", { 0.25, 2.5, 2.5 }, { -4.4, 2.0, -1.4, i * 30, 24, -14 }, STAHL, METALL, S3) end
	P.s("halde", 0.5, { -2.6, 1.0, 4.2 }, { -3.8, 4.2, 5.0 }, KUPFER, METALL, S3)
	P.s("halde", 0.4, { 2.4, 1.0, 4.0 }, { 4.6, 3.4, 4.4 }, STAHL, METALL, S3)
	P.b("halde", { 0.4, 2.6, 0.4 }, { 1.6, 2.6, -4.0, -30, 0, 24 }, GOLD, METALL, S3)
	for i = 0, 4 do -- violettes Glimmen zwischen dem Schrott
		local w = math.rad(i * 72 + 16)
		P.b("halde", { 1.9, 0.4, 0.5 }, { math.sin(w) * 4.6, 0.8, math.cos(w) * 4.6, 0, i * 72 + 16, 18 }, LILA, NEON, { glut = "glut", st = if i % 2 == 0 then 1 else 2 })
	end
	-- Leib: Wirbelsäule aus Tonnen, Brustkorb aus weißen Trägern
	P.z("leib", { 3.0, 4.6 }, { 0, 0.4, 0, 0, 0, 90 }, EISEN, METALL)
	P.z("leib", { 0.6, 5.2 }, { 0, 1.5, 0, 0, 0, 90 }, GRAU, METALL, S2)
	P.z("leib", { 0.34, 4.9 }, { 0, 0.7, 0, 0, 0, 90 }, LILA, NEON, { ph = 2, glut = "glut", st = 2 })
	P.b("rumpf", { 4.8, 2.0, 3.6 }, { 0, 0.4, 0.2 }, EISEN, METALL)
	P.b("rumpf", { 6.0, 3.6, 4.0 }, { 0, 3.0, 0.4 }, GRAU, METALL)
	P.b("rumpf", { 7.4, 1.5, 3.4 }, { 0, 4.3, 0.3 }, WEISS, LACK)
	P.b("rumpf", { 4.6, 0.9, 2.2 }, { 0, 5.0, 0.2, 8, 0, 0 }, EISEN, METALL, S3)
	P.b("rumpf", { 3.8, 3.4, 0.8 }, { 0, 2.6, -1.75 }, DUNKEL, METALL)
	P.k("rumpf", { 3.3, 3.3, 3.3 }, { 0, 2.6, -1.8 }, KERN, NEON, { glut = "kern" })
	P.b("rumpf", { 5.0, 0.8, 1.0 }, { 0, 0.85, -1.9 }, WEISS, LACK, S2)
	P.b("rumpf", { 4.2, 0.7, 0.9 }, { 0, 4.45, -1.85 }, GOLD, METALL, S3)
	for _, x in { -1, 1 } do
		P.b("rumpf", { 1.2, 4.0, 1.0 }, { 2.7 * x, 2.6, -1.7, 0, -22 * x, 6 * x }, WEISS, LACK)
		P.b("rumpf", { 0.4, 3.2, 0.5 }, { 2.75 * x, 2.6, -2.2, 0, -22 * x, 6 * x }, LILA, NEON, { glut = "glut" })
		P.b("rumpf", { 1.6, 3.4, 0.9 }, { 1.8 * x, 2.8, 2.5, -6, 14 * x, 0 }, WEISS, LACK, { ph = 1, st = 2 })
		P.b("rumpf", { 1.2, 2.8, 0.6 }, { 1.8 * x, 2.8, 2.3, -6, 14 * x, 0 }, LILA, NEON, { ph = 2, glut = "glut", st = 2 })
		P.b("rumpf", { 2.6, 0.9, 3.8 }, { 3.6 * x, 5.0, 0.3, 0, 0, -20 * x }, WEISS, LACK, { ph = 1 })
		P.b("rumpf", { 1.8, 0.5, 3.0 }, { 3.4 * x, 4.9, 0.3, 0, 0, -20 * x }, LILA, NEON, { ph = 2, glut = "glut", st = 2 })
		P.kegel("rumpf", { 1.2, 3.0, 1.2 }, { 4.5 * x, 6.2, 0.4, 0, 0, -34 * x }, GRAU, METALL, S2)
		P.kegel("rumpf", { 0.7, 1.6, 0.7 }, { 3.2 * x, 6.0, 1.2, 16, 0, -16 * x }, GRAU, METALL, S3)
		P.s("rumpf", 0.45, { 1.2 * x, 0.2, 1.9 }, { 1.0 * x, 4.6, 2.4 }, KUPFER, METALL, S3)
		-- Brustplatten: zwei schwere Flügeltüren vor dem Kern, bis Phase 3
		local j = if x < 0 then "brustL" else "brustR"
		P.arm = "brust" -- sprengt er in Phase 3 selbst ab
		P.b(j, { 1.55, 2.9, 0.5 }, { 0.78 * x, 0, -0.25, 0, -8 * x, 0 }, WEISS, LACK)
		P.b(j, { 1.3, 0.3, 0.6 }, { 0.8 * x, 0.8, -0.3, 0, -8 * x, 0 }, GOLD, METALL, S2)
		P.b(j, { 1.3, 0.3, 0.6 }, { 0.8 * x, -0.8, -0.3, 0, -8 * x, 0 }, GOLD, METALL, S2)
		P.b(j, { 0.2, 2.3, 0.55 }, { 0.14 * x, 0, -0.28 }, KERN, NEON, { glut = "kern", st = 2 })
		for i = -1, 1, 2 do P.k(j, { 0.36, 0.36, 0.36 }, { 1.3 * x, i * 1.15, -0.55 }, STAHL, METALL, S3) end
		P.arm = nil
	end
	-- Geknickte Kranträger stehen ihm wie Strahlen aus dem Rücken: Daran erkennt man ihn schon von weitem
	for i, w in SONNE do
		local x, y = math.sin(math.rad(w)) * -1, math.cos(math.rad(w))
		local lang = if i % 2 == 0 then 6.4 else 5.4
		P.b("rumpf", { 0.6, lang, 0.6 }, { x * (2.6 + lang / 2), 3.6 + y * (2.6 + lang / 2), 2.9, 0, 0, w }, if i % 2 == 0 then ORANGE else GRAU, LACK, { st = if i == 2 or i == 5 then 1 else 2 })
		P.b("rumpf", { 1.5, 0.35, 0.8 }, { x * (1.8 + lang), 3.6 + y * (1.8 + lang), 2.9, 0, 0, w + 20 }, LILA, NEON, { ph = 2, glut = "glut", st = 3 })
	end
	-- Wirbel im Rücken
	for i = 0, 3 do P.w("rumpf", { 0.5, 1.5, 1.3 }, { 0, 0.6 + i * 1.35, 2.7 + i * 0.12 }, WEISS, LACK, if i % 2 == 0 then S2 else S3) end
	-- Kopf: ein breiter, müder Schädel. Ein Sehschlitz, darunter ein Kühlergrill als Kiefer
	P.z("hals", { 1.6, 2.2 }, { 0, 0, 0, 0, 0, 90 }, DUNKEL, METALL)
	P.b("kopf", { 3.3, 2.0, 3.0 }, { 0, 0.8, -0.3 }, WEISS, LACK)
	P.b("kopf", { 3.7, 0.7, 3.2 }, { 0, 1.75, -0.35, 6, 0, 0 }, GRAU, METALL)
	P.w("kopf", { 3.4, 0.7, 1.0 }, { 0, 1.65, -2.3, 6, 0, 180 }, GRAU, METALL, S2)
	P.b("kopf", { 2.9, 0.62, 0.4 }, { 0, 0.95, -1.75 }, DUNKEL, METALL, S2)
	P.b("kopf", { 2.6, 0.42, 0.5 }, { 0, 0.95, -1.8 }, LILA, NEON, { glut = "auge" })
	for _, x in { -1, 1 } do
		P.b("kopf", { 0.7, 1.7, 2.2 }, { 1.8 * x, 0.55, -0.2, 0, 0, 5 * x }, GRAU, METALL)
		P.b("kopf", { 0.9, 0.9, 0.6 }, { 1.1 * x, 0.1, -1.65, 0, 0, 0 }, WEISS, LACK, S2)
		P.s("kopf", 0.3, { 1.9 * x, 0.2, 0.8 }, { 1.4 * x, -1.2, 1.4 }, KUPFER, METALL, S3)
	end
	P.b("kiefer", { 2.7, 0.9, 1.7 }, { 0, -0.35, -0.6 }, EISEN, METALL)
	for i = -2, 2 do P.b("kiefer", { 0.24, 0.85, 0.3 }, { i * 0.5, -0.2, -1.5 }, WEISS, LACK, if i % 2 == 0 then S2 else S3) end
	-- die Krone des Schrottkönigs sitzt ihm schief auf dem Schädel
	P.z("krone", { 0.7, 3.3 }, { 0, 0.2, 0, 0, 0, 90 }, GOLD, METALL)
	for i = 0, 5 do
		local w = i * 60
		P.b("krone", { 0.75, if i % 2 == 0 then 2.1 else 1.2, 0.3 }, { 1.6 * math.sin(math.rad(w)), if i % 2 == 0 then 1.3 else 0.9, 1.6 * math.cos(math.rad(w)), 10, w, 0 }, GOLD, METALL, if i % 2 == 0 then nil else S2)
	end
	-- Brocken, die in Phase 2 um ihn kreisen
	for i = 1, 6 do P.b("brocken" .. i, { 1.3 + (i % 3) * 0.4, 1.1, 1.0 + (i % 2) * 0.5 }, { 0, 0, 0, i * 40, i * 25, 0 }, FARBEN[i], ROSTIG, { ph = 2, st = if i <= 3 then 1 else 2 }) end
	-- Kernlicht: vier Strahlen (nur beim Schlag zu sehen)
	for i = 1, 4 do
		P.b("strahl" .. i, { 2.6, 1.6, 34 }, { 0, 0, -18.5 }, rgb(236, 214, 255), NEON, { nur = "strahl", t = 0.15 })
		P.b("strahl" .. i, { 4.4, 2.8, 33 }, { 0, 0, -18.5 }, LILA, NEON, { nur = "strahl", t = 0.6, st = 3 })
	end
	-- ---------- Die sechs Arme ----------
	for _, s in { "L", "R" } do
		local x = if s == "L" then -1 else 1
		-- Sägearm: orange wie die Sägewalze, vorn ein Blatt
		P.arm = "saege" .. s
		local a, u, b = "saege" .. s, "saegeU" .. s, "saegeB" .. s
		P.k(a, { 1.9, 1.9, 1.9 }, { 0, 0, 0 }, DUNKEL, METALL)
		P.s(a, 1.05, { 0, 0, 0 }, { 2.9 * x, -0.9, -0.6 }, ORANGE, LACK)
		P.s(a, 1.25, { 0.9 * x, -0.28, -0.18 }, { 1.5 * x, -0.46, -0.3 }, DUNKEL, METALL, S3)
		P.k(u, { 1.6, 1.6, 1.6 }, { 0, 0, 0 }, STAHL, METALL, S3)
		P.s(u, 0.85, { 0, 0, 0 }, { 0.2 * x, -0.6, -3.4 }, ORANGE, LACK)
		P.s(u, 0.3, { 0, 0.6, -0.2 }, { 0.2 * x, 0.1, -3.1 }, STAHL, METALL, S3)
		for i = 0, 2 do P.b(b, { 0.34 + i * 0.03, 3.3, 3.3 }, { 0, 0, -0.9, i * 30, 0, 0 }, rgb(206, 212, 220), METALL, { st = i + 1, glut = "zahn" }) end
		P.z(b, { 0.46, 3.6 }, { 0, 0, -0.9 }, STAHL, METALL)
		P.z(b, { 0.9, 1.3 }, { 0, 0, -0.9 }, ORANGE, LACK, S3)
		P.b(a, { 0.5, 1.3, 1.3 }, { 1.7 * x, -0.5, -0.35, 20, 30, 45 }, rgb(255, 220, 120), NEON, { nur = "riss_saege" .. s, st = 2 })
		P.zone("Arm_saege" .. s, a, "block", { 3.4, 1.7, 1.8 }, { 1.45 * x, -0.45, -0.3, 0, 0, -17 * x })
		P.zone("Arm_saege" .. s, u, "block", { 1.3, 1.5, 3.4 }, { 0.1 * x, -0.3, -1.6 })
		P.zone("Arm_saege" .. s, b, "block", { 1.0, 3.8, 3.8 }, { 0, 0, -0.9 })
		-- fährt aus wie ein Kran: fünf Glieder, zusammen 42 Studs
		for i = 1, 5 do
			local m = "mast" .. i .. s
			P.b(m, { 1.0, 1.0, 8.4 }, { 0, 0, 0 }, if i % 2 == 0 then DUNKEL else ORANGE, if i % 2 == 0 then METALL else LACK, { nur = "mast" .. s })
			P.b(m, { 1.3, 1.3, 0.5 }, { 0, 0, -4.0 }, STAHL, METALL, { nur = "mast" .. s, st = 3 })
			P.zone("Arm_saege" .. s, m, "block", { 1.2, 1.2, 8.4 }, { 0, 0, 0 })
		end
		-- Magnetfaust: rot wie der Koloss, die Faust schwebt frei
		P.arm = "faust" .. s
		a, u, b = "faust" .. s, "faustU" .. s, "faustB" .. s
		P.k(a, { 2.5, 2.5, 2.5 }, { 0, 0, 0 }, DUNKEL, METALL)
		P.b(a, { 2.2, 0.7, 2.7 }, { 0.5 * x, 1.0, 0, 0, 0, -22 * x }, ROT, LACK, S2)
		P.s(a, 1.4, { 0.3 * x, -0.2, 0 }, { 2.6 * x, -1.6, -0.2 }, ROT, LACK)
		P.z(u, { 0.6, 2.2 }, { 0, -0.2, 0, 0, 0, 90 }, STAHL, METALL)
		P.z(u, { 0.25, 1.8 }, { 0, -0.6, 0, 0, 0, 90 }, rgb(110, 176, 255), NEON, { st = 2, glut = "glut" })
		P.b(b, { 3.5, 3.3, 3.5 }, { 0, 0, 0 }, ROST, ROSTIG)
		P.b(b, { 4.0, 1.3, 2.5 }, { 0.1 * x, 0.8, 0.2, 6, 12, 5 }, EISEN, METALL, S2)
		P.b(b, { 2.1, 2.5, 4.1 }, { -0.5 * x, -0.2, -0.1, -8, 6, 9 }, rgb(92, 116, 128), ROSTIG, S3)
		for i = 0, 2 do P.b(b, { 0.95, 1.3, 0.9 }, { (i - 1) * 1.12, -0.25 + 0.12 * i, -2.05, 4, 0, 0 }, STAHL, METALL, S3) end
		P.b(a, { 0.5, 1.6, 1.6 }, { 1.5 * x, -0.9, -0.1, 45, 0, 40 * x }, rgb(255, 220, 120), NEON, { nur = "riss_faust" .. s, st = 2 })
		P.zone("Arm_faust" .. s, a, "block", { 3.6, 2.6, 2.6 }, { 1.1 * x, -0.2, 0, 0, 0, -24 * x })
		P.zone("Arm_faust" .. s, b, "block", { 4.0, 3.6, 4.2 }, { 0, 0.1, -0.1 })
		-- Ofenrohr: Gusseisen und Kupfer wie der Glutofen, über der Schulter nach vorn gerichtet
		P.arm = "rohr" .. s
		a, u = "rohr" .. s, "rohrU" .. s
		P.k(a, { 1.8, 1.8, 1.8 }, { 0, 0, 0 }, DUNKEL, METALL, S3)
		P.s(a, 1.2, { 0, 0, 0 }, { 0.9 * x, 2.1, 0.7 }, rgb(66, 66, 76), METALL)
		P.z(u, { 3.6, 1.7 }, { 0, 0, -0.9, 0, 90, 0 }, rgb(66, 66, 76), METALL)
		P.z(u, { 0.5, 2.3 }, { 0, 0, -2.6, 0, 90, 0 }, KUPFER, METALL)
		P.z(u, { 0.4, 2.0 }, { 0, 0, -0.4, 0, 90, 0 }, KUPFER, METALL, S3)
		P.z(u, { 0.3, 1.5 }, { 0, 0, -2.8, 0, 90, 0 }, rgb(255, 122, 34), NEON, { glut = "glut" })
		P.b(u, { 1.5, 0.5, 1.5 }, { 0, 0.75, -1.4, 0, 45, 0 }, rgb(255, 220, 120), NEON, { nur = "riss_rohr" .. s, st = 2 })
		P.zone("Arm_rohr" .. s, a, "block", { 1.5, 2.6, 1.7 }, { 0.45 * x, 1.0, 0.35, 18, 0, -20 * x })
		P.zone("Arm_rohr" .. s, u, "block", { 2.0, 2.0, 4.2 }, { 0, 0, -0.9 })
	end
	P.arm = nil
	P.zone("Halde", "halde", "walze", { 1.9, 10.8, 10.8 }, { 0, 0.85, 0, 0, 0, 90 })
	P.zone("HaldeO", "halde", "walze", { 1.4, 7.6, 7.6 }, { 0, 2.4, 0, 0, 0, 90 })
	P.zone("Leib", "leib", "walze", { 3.4, 5.0, 5.0 }, { 0, 0.6, 0, 0, 0, 90 })
	P.zone("Rumpf", "rumpf", "block", { 6.6, 5.4, 4.6 }, { 0, 2.7, 0.4 })
	P.zone("Schultern", "rumpf", "block", { 9.4, 1.6, 3.4 }, { 0, 5.0, 0.4 })
	P.zone("Kern", "rumpf", "block", { 3.2, 3.2, 1.6 }, { 0, 2.6, -2.8 })
	P.zone("Schaedel", "kopf", "block", { 4.0, 3.2, 3.8 }, { 0, 0.6, -0.4 })
	P.zone("Krone", "krone", "walze", { 2.2, 3.6, 3.6 }, { 0, 0.9, 0, 0, 0, 90 })
	for i = 1, 6 do
		local w = SONNE[i]
		P.zone("Traeger" .. i, "rumpf", "block", { 0.8, 6.4, 0.8 }, { math.sin(math.rad(w)) * -5.6, 3.6 + math.cos(math.rad(w)) * 5.6, 2.9, 0, 0, w })
	end
	F.titan = P.plan
end

return F :: { [string]: W.Plan }
