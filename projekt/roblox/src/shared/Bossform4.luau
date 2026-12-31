--!strict
-- Bauplan: Kettenwächter, der Boss der Flucht. Ein flacher Panzer auf vier Spinnenbeinen, oben ein Drehturm mit zwei Flakrohren, vorn der große Suchscheinwerfer
-- und darunter der Kern, an den Flanken zwei Winden mit Schiffsankern an der Kette.
-- Wie ein Plan entsteht, steht in BossWerk.luau; wie er sich bewegt, in client/Bossregung4.luau. Höchstens 220 / 140 / 80 Teile.
local W = require(script.Parent.BossWerk)
local rgb = Color3.fromRGB
local STAHL, EISEN, DUNKEL, ROST, KUPFER, KERN = W.STAHL, W.EISEN, W.DUNKEL, W.ROST, W.KUPFER, W.KERN
local METALL, LACK, NEON, ROSTIG = W.METALL, W.LACK, W.NEON, W.ROSTIG
local S2, S3 = { st = 2 }, { st = 3 }
local F = {}

do
	local BLAU, HELLBLAU, GELB, LICHT, GLUT = rgb(52, 78, 104), rgb(84, 118, 146), rgb(232, 176, 56), rgb(255, 240, 196), rgb(255, 120, 48)
	local P = W.neu(4.6, 8.4, Vector3.new(0, -0.7, -3.3), 3.6)
	P.g("koerper", nil, 0, 4.6, 0)
	P.g("turm", "koerper", 0, 1.7, 0.5)
	P.g("rohre", "turm", 0, 1.1, -0.4)
	P.g("lampe", "koerper", 0, 1.0, -3.0)
	for _, s in { "L", "R" } do
		local x = if s == "L" then -1 else 1
		for _, v in { "V", "H" } do
			local z = if v == "V" then -1 else 1
			P.g("bein" .. v .. s, "koerper", 2.3 * x, -0.4, 2.0 * z)
			P.g("knie" .. v .. s, "bein" .. v .. s, 1.7 * x, 1.0, 1.1 * z)
			P.g("fuss" .. v .. s, "knie" .. v .. s, 0.5 * x, -4.85, 0.4 * z)
		end
		P.g("winde" .. s, "koerper", 2.75 * x, 0.1, -0.2)
		P.g("anker" .. s, "koerper", 2.0 * x, -1.1, -3.1)
		for i = 1, 7 do P.g("glied" .. i .. s, nil, 0, -40, 0) end -- die Kette; sonst tief unter der Erde
	end
	-- Rumpf: flacher Kasten mit schrägen Kanten
	P.b("koerper", { 4.6, 2.0, 5.6 }, { 0, 0, 0 }, BLAU, METALL)
	P.b("koerper", { 5.2, 0.7, 4.6 }, { 0, -0.3, 0 }, EISEN, METALL)
	P.w("koerper", { 4.6, 1.3, 1.5 }, { 0, 0.35, -3.3 }, BLAU, METALL)
	P.w("koerper", { 4.6, 1.3, 1.4 }, { 0, 0.35, 3.4, 0, 180, 0 }, BLAU, METALL)
	P.b("koerper", { 3.8, 0.7, 5.2 }, { 0, 1.2, 0.2 }, HELLBLAU, LACK, { ph = 1 })
	P.b("koerper", { 3.4, 0.5, 4.8 }, { 0, 1.15, 0.2 }, DUNKEL, METALL, { ph = 2 })
	P.b("koerper", { 3.6, 0.8, 4.4 }, { 0, -1.3, 0 }, DUNKEL, METALL)
	for _, x in { -1, 1 } do
		P.b("koerper", { 0.3, 1.5, 4.4 }, { 2.45 * x, 0.2, 0.2, 0, 0, -8 * x }, HELLBLAU, LACK, { ph = 1 })
		P.b("koerper", { 0.34, 0.3, 3.9 }, { 2.42 * x, 0.45, 0.2 }, GLUT, NEON, { ph = 2, glut = "glut" })
		P.b("koerper", { 0.34, 0.24, 3.4 }, { 2.5 * x, -0.25, 0.3 }, GLUT, NEON, { ph = 2, glut = "glut", st = 2 })
		for i = -1, 1 do P.b("koerper", { 0.36, 0.34, 0.7 }, { 2.56 * x, 0.65, 0.2 + i * 1.35, 0, 0, -8 * x }, GELB, LACK, { ph = 1, st = 2 }) end
		P.b("koerper", { 0.7, 0.4, 5.0 }, { 1.7 * x, 1.6, 0.2 }, EISEN, METALL, S2)
		-- Auspuff hinten
		P.s("koerper", 0.55, { 1.3 * x, 0.6, 3.2 }, { 1.7 * x, 2.4, 4.0 }, KUPFER, METALL)
		P.z("koerper", { 0.3, 0.8 }, { 1.72 * x, 2.5, 4.04, 20, 0, 90 }, DUNKEL, METALL, S2)
		for i = 0, 3 do P.k("koerper", { 0.28, 0.28, 0.28 }, { 2.32 * x, 1.0, -1.9 + i * 1.35 }, STAHL, METALL, S3) end
	end
	-- Kühlrippen am Heck
	for i = 0, 4 do P.b("koerper", { 2.8, 0.16, 0.5 }, { 0, -0.6 + i * 0.3, 4.0 }, if i % 2 == 0 then STAHL else EISEN, METALL, if i % 2 == 0 then S2 else S3) end
	-- Kern: vorn unter dem Scheinwerfer, von zwei Backen gehalten
	P.z("koerper", { 0.8, 2.9 }, { 0, -0.75, -3.1, 0, 90, 0 }, DUNKEL, METALL)
	P.z("koerper", { 0.5, 3.2 }, { 0, -0.75, -2.95, 0, 90, 0 }, KUPFER, METALL)
	P.k("koerper", { 2.0, 2.0, 2.0 }, { 0, -0.75, -3.2 }, KERN, NEON, { glut = "kern" })
	for i = 0, 5 do
		local w = math.rad(i * 60 + 30)
		P.b("koerper", { 0.35, 0.7, 0.5 }, { math.sin(w) * 1.35, -0.75 + math.cos(w) * 1.35, -3.5, 0, 0, -(i * 60 + 30) }, STAHL, METALL, if i % 2 == 0 then S2 else S3)
	end
	-- Suchscheinwerfer: Topf, Rand, Glas, Schute; dazu der Lichtkegel, den man nur beim Schwenken sieht
	P.z("lampe", { 1.5, 2.2 }, { 0, 0.3, -0.3, 0, 90, 0 }, EISEN, METALL)
	P.z("lampe", { 0.4, 2.7 }, { 0, 0.3, -1.05, 0, 90, 0 }, GELB, LACK)
	P.z("lampe", { 0.3, 2.1 }, { 0, 0.3, -1.2, 0, 90, 0 }, LICHT, NEON, { glut = "auge" })
	P.b("lampe", { 2.6, 0.22, 1.1 }, { 0, 1.65, -1.4, -12, 0, 0 }, DUNKEL, METALL)
	for i = -1, 1 do P.b("lampe", { 0.14, 2.1, 0.2 }, { i * 0.6, 0.3, -1.38 }, DUNKEL, METALL, S2) end
	P.z("lampe", { 23, 1.5 }, { 0, -1.35, -12.8, -7, 90, 0 }, LICHT, NEON, { nur = "strahl", t = 0.55 })
	P.z("lampe", { 23, 0.6 }, { 0, -1.35, -12.8, -7, 90, 0 }, rgb(255, 255, 240), NEON, { nur = "strahl", t = 0.15 })
	-- Drehturm
	P.z("turm", { 0.7, 3.6 }, { 0, 0, 0, 0, 0, 90 }, EISEN, METALL)
	P.b("turm", { 2.5, 1.5, 2.6 }, { 0, 0.95, 0.2 }, BLAU, METALL)
	P.w("turm", { 2.5, 1.3, 1.0 }, { 0, 0.85, -1.55 }, HELLBLAU, LACK)
	P.b("turm", { 2.1, 0.3, 1.8 }, { 0, 1.8, 0.3 }, HELLBLAU, LACK, S2)
	P.z("turm", { 0.4, 1.1 }, { 0.5, 2.0, 0.6, 0, 0, 90 }, DUNKEL, METALL, S2)
	P.s("turm", 0.14, { -0.9, 1.6, 1.0 }, { -1.1, 3.8, 1.3 }, STAHL, METALL, S3)
	P.k("turm", { 0.4, 0.4, 0.4 }, { -1.1, 3.85, 1.3 }, GLUT, NEON, { st = 3, glut = "auge" })
	P.b("turm", { 0.8, 1.1, 1.6 }, { 1.6, 0.9, 0.3 }, ROST, ROSTIG, S2)
	P.b("turm", { 0.8, 1.1, 1.6 }, { -1.6, 0.9, 0.3 }, ROST, ROSTIG, S2)
	for _, x in { -1, 1 } do
		P.z("rohre", { 3.6, 0.62 }, { 0.7 * x, 0, -1.8, 0, 90, 0 }, STAHL, METALL)
		P.z("rohre", { 1.2, 0.95 }, { 0.7 * x, 0, -0.8, 0, 90, 0 }, EISEN, METALL)
		P.z("rohre", { 0.6, 0.95 }, { 0.7 * x, 0, -3.6, 0, 90, 0 }, DUNKEL, METALL)
		P.z("rohre", { 0.1, 0.5 }, { 0.7 * x, 0, -3.93, 0, 90, 0 }, GLUT, NEON, { glut = "glut", st = 2 })
		for i = 0, 2 do P.z("rohre", { 0.16, 0.8 }, { 0.7 * x, 0, -1.7 - i * 0.55, 0, 90, 0 }, KUPFER, METALL, S3) end
	end
	-- Beine
	for _, s in { "L", "R" } do
		local x = if s == "L" then -1 else 1
		for _, v in { "V", "H" } do
			local z = if v == "V" then -1 else 1
			local b, k, f = "bein" .. v .. s, "knie" .. v .. s, "fuss" .. v .. s
			P.k(b, { 1.5, 1.5, 1.5 }, { 0, 0, 0 }, DUNKEL, METALL)
			P.s(b, 0.95, { 0, 0, 0 }, { 1.7 * x, 1.0, 1.1 * z }, BLAU, METALL)
			P.s(b, 0.3, { 0, -0.6, 0 }, { 1.5 * x, 0.4, 1.0 * z }, STAHL, METALL, S3)
			P.k(k, { 1.35, 1.35, 1.35 }, { 0, 0, 0 }, GELB, LACK)
			P.s(k, 0.85, { 0, 0, 0 }, { 0.3 * x, -2.6, 0.22 * z }, EISEN, METALL)
			P.s(k, 0.6, { 0.3 * x, -2.4, 0.22 * z }, { 0.5 * x, -4.7, 0.4 * z }, STAHL, METALL)
			P.b(k, { 0.4, 1.9, 0.9 }, { 0.65 * x, -1.2, 0.35 * z, 0, 0, 6 * x }, HELLBLAU, LACK, { st = 2, ph = 1 })
			P.z(k, { 0.24, 1.05 }, { 0.3 * x, -2.55, 0.22 * z, 0, 0, 90 }, KUPFER, METALL, S3)
			P.z(f, { 0.5, 1.7 }, { 0, -0.05, 0, 0, 0, 90 }, DUNKEL, METALL)
			for i = 0, 2 do
				local w = i * 120 + (if z < 0 then 0 else 180)
				P.w(f, { 0.45, 0.45, 0.8 }, { -math.sin(math.rad(w)) * 0.95, -0.08, -math.cos(math.rad(w)) * 0.95, 0, w, 0 }, STAHL, METALL, if i == 0 then S2 else S3)
			end
		end
		-- Winde: Trommel mit aufgewickelter Kette
		local w = "winde" .. s
		P.z(w, { 0.9, 1.9 }, { 0.2 * x, 0, 0 }, ROST, ROSTIG)
		P.z(w, { 0.2, 2.4 }, { 0.72 * x, 0, 0 }, EISEN, METALL)
		P.z(w, { 0.24, 1.2 }, { 0.86 * x, 0, 0 }, STAHL, METALL, S2)
		P.z(w, { 0.5, 0.42 }, { 0.98 * x, 0.8, 0 }, GELB, LACK, S2) -- Kurbelzapfen: daran sieht man, wie sie läuft
		-- Anker: Schaft, Stock, zwei gebogene Arme mit Schaufeln
		local a = "anker" .. s
		P.b(a, { 0.42, 0.42, 2.2 }, { 0, 0, -0.4 }, STAHL, METALL)
		P.b(a, { 1.7, 0.3, 0.3 }, { 0, 0, 0.4 }, EISEN, METALL, S2)
		for _, q in { -1, 1 } do
			P.b(a, { 1.25, 0.42, 0.42 }, { 0.5 * q, 0, -1.3, 0, 30 * q, 0 }, STAHL, METALL)
			P.w(a, { 0.7, 0.5, 0.9 }, { 1.05 * q, 0, -0.95, 0, 180, 0 }, GELB, LACK, S2)
		end
		P.z(a, { 0.22, 0.75 }, { 0, 0, 0.8 }, EISEN, METALL, S3)
		for i = 1, 7 do
			P.b("glied" .. i .. s, { 0.34, 0.6, 1.0 }, { 0, 0, 0 }, STAHL, METALL, { nur = "kette" .. s })
			P.b("glied" .. i .. s, { 0.6, 0.34, 1.0 }, { 0, 0, 1.0 }, EISEN, METALL, { nur = "kette" .. s, st = 2 })
		end
	end
	P.zone("Rumpf", "koerper", "block", { 4.9, 2.9, 6.6 }, { 0, -0.1, 0.1 })
	P.zone("Kern", "koerper", "block", { 3.0, 2.7, 1.5 }, { 0, -0.75, -3.5 })
	P.zone("Lampe", "lampe", "walze", { 1.9, 2.7, 2.7 }, { 0, 0.4, -0.6, 0, 90, 0 })
	P.zone("Turm", "turm", "block", { 3.6, 2.0, 3.0 }, { 0, 0.8, -0.2 })
	P.zone("Rohre", "rohre", "block", { 2.2, 0.95, 3.6 }, { 0, 0, -2.2 })
	for _, s in { "L", "R" } do
		local x = if s == "L" then -1 else 1
		for _, v in { "V", "H" } do
			local z = if v == "V" then -1 else 1
			P.zone("Bein" .. v .. s, "bein" .. v .. s, "block", { 2.2, 1.5, 1.6 }, { 0.8 * x, 0.5, 0.5 * z })
			P.zone("Knie" .. v .. s, "knie" .. v .. s, "block", { 1.0, 5.0, 1.0 }, { 0.25 * x, -2.1, 0.2 * z })
		end
		P.zone("Winde" .. s, "winde" .. s, "walze", { 1.3, 2.3, 2.3 }, { 0.35 * x, 0, 0 })
	end
	F.waechter = P.plan
end

return F
