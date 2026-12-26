--!strict
-- Bewegung von Schrottkönig, Sägewalze, Magnetkoloss und Schrotthornisse. Jede Funktion bekommt den Boss b (Bossbild.luau) und schreibt in b.J, wie weit jedes
-- Gelenk aus seiner Ruhelage gedreht ist. Zielwerte laufen durch Federn (b:feder): Daraus kommen Ausholen, Gewicht und Nachschwingen von selbst.
-- Drehung um X: + kippt nach hinten (ein hängendes Bein schwingt nach vorn), um Y: + nach links, um Z: + nach links.
local FX = require(script.Parent.Bosseffekt)
local H = require(script.Parent.Bosshilfe)
local weich = FX.weich
local sin, cos, abs, max, min, pi = math.sin, math.cos, math.abs, math.max, math.min, math.pi
local rgb = Color3.fromRGB

local R = {} :: { [string]: (any, number) -> () }
local A, L, klemm, rampe, raus, zufall, tat, takt = H.A, H.L, H.klemm, H.rampe, H.raus, H.zufall, H.tat, H.takt

-- ---------- Zweibeiner (König, Koloss) ----------
-- Schwerer Gang: Das Becken sinkt bei jedem Tritt ein und wiegt zum Standbein, Knie knicken beim Vorschwingen, der Fuß bleibt flach
local function gehen(b: any, o: any): (number, number)
	local a = b:feder("gang", klemm(b.tempo / o.voll, 0, 1), 2, 1)
	local vor = b.schritt
	b.schritt += b.tempo * b.dt / o.lang * pi
	local p = b.schritt
	if math.floor(vor / pi + 0.5) ~= math.floor(p / pi + 0.5) and a > 0.25 then
		-- ein Fuß setzt auf
		b:stoss("sack", -o.wucht * a)
		local x = if math.floor(p / pi + 0.5) % 2 == 0 then 1 else -1
		local ort = (b.fuss * CFrame.new(o.breit * x, 0, -1)).Position
		FX.staub(ort, 2.6, 4)
		FX.beben(ort, o.beben * a)
		b:klang("tritt")
	end
	for i, s in { "L", "R" } do
		local q = p + (if i == 1 then 0 else pi)
		local h = sin(q) * o.weit * a
		local k = max(0, cos(q)) * o.knie * a
		local hocke = b.hocke or 0
		local hoch = (b.bein and b.bein[s]) or 0 -- Bein eigens anheben
		h += hocke + hoch
		k += hocke * 2 + hoch * 1.5
		b.J["bein" .. s] = A(h, 0, -(b.spreiz or 0) * (if i == 1 then 1 else -1))
		b.J["knie" .. s] = A(-k, 0, 0)
		b.J["fuss" .. s] = A(k - h, 0, 0)
	end
	-- Das Becken sinkt so weit, dass das Standbein auf dem Boden bleibt
	local steht = 1 - cos(sin(p) * o.weit * a)
	local tief = steht * o.bein + (1 - cos(b.hocke or 0)) * o.bein * 1.7
	return a, tief
end

-- ---------- Schrottkönig ----------
R.koenig = function(b: any, dt: number)
	local J = b.J
	local t = b.jetzt
	local was, art, u, s = tat(b)
	local atem = sin(t * 1.7)
	-- Zielwerte (Bogenmaß, Studs)
	local kippX, kippY, kippZ, hebt = 0, 0, 0, 0 -- Rumpf
	local armR, armL, seitR, seitL, ellR, ellL, zep = 0.55, 0.1, 0.18, -0.3, 0.85, 0.45, -1.15
	local kopfX, kiefer, hocke, spreiz = 0.02, 0.05, 0.1, 0.04
	local schnell, tot = 3.2, nil
	if was == "stampf" then
		if art == "warn" then
			local z = rampe(u, 0, 0.75)
			armR, armL, ellR, ellL, zep = 0.5 + 2.35 * z, 0.4 + 2.4 * z, 0.5, 0.5, -1.0 - 1.95 * z
			kippX, hebt, hocke, kopfX, kiefer = 0.3 * z, 0.35 * z, 0.05, 0.3 * z, 0.5 * z
			if u > 0.72 then kippX += sin(t * 46) * 0.012 end
			if b:einmal("holt") then b:klang("holtaus") end
			schnell = 2.2
		else
			local r = if art == "luecke" then rampe(u, 0.62, 1) else 0
			armR, armL, ellR, ellL, zep = 0.95 - 0.4 * r, 0.95 - 0.8 * r, 0.1 + 0.7 * r, 0.1 + 0.3 * r, -2.45 + 1.3 * r
			kippX, hebt, hocke, kopfX, kiefer = -0.62 * (1 - r), -0.1, 0.62 * (1 - r) + 0.1, -0.25 * (1 - r), 0.25 + 0.1 * sin(t * 6)
			schnell = if s < 0.4 then 7 else 2.6
			if b:einmal("schlag") then
				FX.einschlag(b.fuss.Position, b.akt.e.r or 12, 1)
				FX.licht(2, b.fuss.Position + Vector3.new(0, 2, 0), rgb(255, 170, 90), 3, 0.3, 26)
				b:klang("einschlag")
			end
		end
	elseif was == "welle" then
		kippX, hocke, armR, armL, ellR, zep = -0.5, 0.5, 0.9, 0.9, 0.1, -2.45
		if art == "luecke" and b:einmal("welle") then
			FX.einschlag(b.fuss.Position, 20, 0.8)
			b:klang("einschlag", 0.8, 1.2)
		end
	elseif was == "zepter" then
		if art == "warn" then
			local z = rampe(u, 0, 0.7)
			kippY, kippZ, kippX = -1.15 * z, 0.12 * z, 0.08 * z
			armR, seitR, ellR, zep = 0.7 + 1.0 * z, 0.18 + 0.75 * z, 0.55, -1.0 - 0.45 * z
			armL, seitL, hocke, spreiz = 0.9 * z, -0.2, 0.25 * z, 0.16 * z
			if b:einmal("holt") then b:klang("holtaus", 0.9, 1.2) end
			schnell = 2.3
		elseif art == "schlag" then
			kippY, kippX, armR, seitR, ellR, zep, hocke, spreiz = 1.25, -0.18, 1.25, 0.9, 0.05, -2.85, 0.35, 0.2
			schnell = 6
			if b:einmal("schwung") then
				b:klang("schwung")
				FX.beben(b.fuss.Position, 0.5)
			end
			local spitze = b:ort("zepter") * CFrame.new(0, 4, 0)
			if takt(b, "z", 40) then FX.funken(Vector3.new(spitze.X, b.fuss.Y + 0.4, spitze.Z), b.fuss.RightVector * -1 + Vector3.new(0, 0.5, 0), 5) end
		else
			local r = rampe(u, 0.5, 1)
			kippY, kippX, armR, seitR, ellR, zep, hocke = 1.05 * (1 - r), -0.3 * (1 - r), 1.0 - 0.4 * r, 0.8 - 0.6 * r, 0.1 + 0.7 * r, -2.8 + 1.65 * r, 0.4 * (1 - r) + 0.1
			kopfX, kiefer = -0.2 * (1 - r), 0.25
		end
	elseif was == "ruf" then
		local z = if art == "warn" then rampe(u, 0, 0.6) else 1 - rampe(u, 0.3, 0.9)
		armR, ellR, zep, seitR = 0.55 + 2.3 * z, 0.85 - 0.6 * z, -1.15 - 1.75 * z, 0.3
		armL, ellL, kopfX, kiefer, kippX, hebt = 0.6 * z, 1.7 * z, 0.4 * z, 0.65 * z, 0.15 * z, 0.2 * z
		if art == "luecke" and b:einmal("ruf") then
			b:klang("ruf")
			FX.licht(2, (b:ort("zepter") * CFrame.new(0, 4, 0)).Position, rgb(255, 120, 60), 3, 0.7, 24)
			FX.funken((b:ort("zepter") * CFrame.new(0, 5, 0)).Position, Vector3.yAxis, 14)
		end
	elseif was == "sprung" then
		if art == "warn" then
			if b.flug then
				armR, armL, ellR, ellL, hocke, kippX, zep = 2.6, 2.5, 0.4, 0.4, 0.75 * sin(b.flug * pi), -0.15, -2.75
				schnell = 4
				if b:einmal("ab") then
					b:klang("absprung")
					FX.staub(b.akt.e.von, 8, 12)
				end
			else
				hocke, kippX, armR, armL = 0.85, -0.4, -0.5, -0.6
				if b:einmal("holt") then b:klang("holtaus") end
			end
		else
			local r = rampe(u, 0.55, 1)
			hocke, kippX, armR, armL, ellR, ellL, kopfX, zep = 0.9 * (1 - r) + 0.1, -0.5 * (1 - r), 0.9 - 0.3 * r, 0.8 - 0.7 * r, 0.2 + 0.6 * r, 0.3, -0.2 * (1 - r), -2.4 + 1.25 * r
			schnell = if s < 0.4 then 7 else 2.4
			if b:einmal("auf") then
				FX.einschlag(b.akt.e.nach, 12, 1)
				b:klang("einschlag")
			end
		end
	elseif was == "umbau" then
		local k = u
		if k < 0.45 then
			hocke, kippX, kopfX, armR, armL = 0.8, -0.6, -0.4, 0.9, 0.7
		else
			kippX, kopfX, kiefer, armR, armL, seitL, seitR, hebt, zep = 0.35, 0.45, 0.8, 2.3, 2.2, -0.7, 0.7, 0.3, -2.9
			if b:einmal("bruell") then
				b:klang("umbau")
				FX.beben(b.fuss.Position, 0.7)
				FX.licht(2, b:ort("krone").Position, rgb(255, 150, 50), 4, 0.9, 30)
				FX.funken(b:ort("krone").Position, Vector3.yAxis, 26)
			end
			kippZ = sin(t * 30) * 0.02
		end
	end
	local y = 0
	if b.kommt then
		-- steigt aus dem Boden, stößt das Zepter auf, brüllt
		local k = b.kommt
		y = -10 * (1 - raus(klemm(k / 0.5, 0, 1)))
		if k < 0.5 then
			armR, armL, ellR, ellL, zep, kopfX = 1.3, 1.2, 0.6, 0.6, -1.8, -0.3
			if takt(b, "s", 16) then FX.staub(b.fuss.Position + Vector3.new(zufall(-3, 3), 0, zufall(-3, 3)), 5, 3) end
			FX.beben(b.fuss.Position, 0.35)
		elseif k < 0.66 then
			armR, ellR, zep, hebt = 1.7, 0.9, -2.5, 0.3
		else
			kopfX, kiefer, kippX, armL, seitL, armR, zep = 0.4, 0.75, 0.25, 1.2, -0.9, 0.6, -1.15
			if not b.hallo then
				b.hallo = true
				FX.einschlag((b.fuss * CFrame.new(2.6, 0, -2)).Position, 7, 0.7)
				b:klang("einschlag", 0.6)
			end
		end
	end
	if b.tot then
		-- sinkt auf ein Knie, die Krone hüpft davon, dann bricht er zusammen
		local k = t - b.tot.seit
		tot = k
		hocke, kippX, kopfX, armR, armL, ellR, zep, kiefer = 0.95, -0.35 - 0.5 * rampe(k, 0.9, 1.7), -0.5, 0.7, 0.2, 1.2, -1.6, 0.6
		kippZ = 0.25 * rampe(k, 0.9, 1.8)
		if k > 0.75 and not b.tot.krone then
			b.tot.krone = true
			b:los("krone", b.fuss.LookVector * 9 + Vector3.new(3, 15, 0), Vector3.new(3, 9, 5), 0.5)
			b:klang("pling", 2, 0.6)
		end
		if k > 1.15 and not b.tot.zepter then
			b.tot.zepter = true
			b:los("zepter", b.fuss.RightVector * 7 + Vector3.new(0, 8, 0), Vector3.new(4, 2, 3), 0.4)
		end
	end
	b.hocke = b:feder("hocke", hocke, schnell, 0.75)
	b.spreiz = b:feder("spreiz", spreiz, 3, 1)
	local a, tief = gehen(b, { voll = 9, lang = 4.4, wucht = 4.5, breit = 1.4, beben = 0.24, weit = 0.52, knie = 0.95, bein = 3.0 })
	local sack = b:feder("sack", 0, 2.6, 0.45)
	local zuck = b:feder("zuck", 0, 5, 0.4)
	local w = b.schritt
	local hoch = b:feder("hebt", hebt, schnell, 0.7) + sack * 0.09 - tief
	J.huefte = L(sin(w) * 0.0 + cos(w) * -0.22 * a, hoch + y, 0) * A(-0.06 * a, sin(w) * 0.13 * a, cos(w) * 0.05 * a)
	J.rumpf = A(b:feder("kippX", kippX, schnell, 0.6) - 0.07 * a + atem * 0.012 + zuck * 0.05, b:feder("kippY", kippY, schnell * 1.1, 0.62) - sin(w) * 0.2 * a, b:feder("kippZ", kippZ, 2, 0.6) - cos(w) * 0.07 * a + klemm(b.wende, -2, 2) * 0.03)
	J.hals = A(0, b.blickY * 0.45 - b:feder("halsY", kippY * 0.6, 2.5, 0.8), 0)
	J.kopf = A(b:feder("kopfX", kopfX, 2.8, 0.6) + sin(w * 2) * 0.03 * a + zuck * 0.06, b.blickY * 0.35, sin(t * 0.7) * 0.03)
	J.kiefer = A(-b:feder("kiefer", kiefer, 5, 0.6), 0, 0)
	J.krone = CFrame.new(0, 0.05 * max(0, -sack), 0) * A(0.03 * sin(t * 1.1), t * (0.15 + 0.8 * (b.phase2 or 0)), 0.05 * sin(w))
	-- Phase 2: Die Krone brennt. Die Flamme weht nach hinten und erlischt, wenn er fällt
	J.flamme = L(0, 0.18 * sin(t * 9) - 0.2, 0) * A(0.1 * sin(t * 6.3), t * 3, 0.12 * sin(t * 7.7 + 1))
	b.nur.flamme = if tot then max(0, 1 - tot * 1.6) else 0.9 + 0.1 * sin(t * 11)
	if b.phase >= 2 and not tot and takt(b, "fl", 9) then FX.funken((b:ort("krone") * CFrame.new(0, 1.5, 0)).Position, Vector3.yAxis, 2) end
	local arm = sin(w) * 0.35 * a
	local f = schnell * 1.15
	J.armR = A(b:feder("armR", armR, f, 0.62) + arm * 0.4 + atem * 0.02, 0, b:feder("seitR", seitR, 3, 0.7))
	J.armL = A(b:feder("armL", armL, f, 0.62) - arm * 1.2 - atem * 0.02, 0, b:feder("seitL", seitL, 3, 0.7))
	J.ellR = A(b:feder("ellR", ellR, f * 1.1, 0.6), 0, 0)
	J.ellL = A(b:feder("ellL", ellL + 0.25 * max(0, -arm), f * 1.1, 0.6), 0, 0)
	J.zepter = A(b:feder("zep", zep, f, 0.5) + 0.03 * sin(t * 2), 0, 0)
	-- Mantel: Jede Reihe folgt der darüber etwas später; beim Laufen weht er
	local weht = klemm(b.tempo * 0.045, 0, 0.6) + abs(klemm(b.wende, -3, 3)) * 0.05 + max(0, -kippX) * 0.25
	for i = 1, 4 do
		local z = weht * (0.5 + 0.16 * i) + sin(t * (1.3 + b.tempo * 0.2) - i * 0.7) * (0.03 + 0.05 * a) + (if b.flug then -0.35 else 0)
		J["mantel" .. i] = A(-b:feder("m" .. i, z, 2.4 - i * 0.28, 0.32), 0, b:feder("n" .. i, klemm(b.wende, -3, 3) * -0.05 + cos(w) * 0.04 * a, 1.8 - i * 0.2, 0.35))
	end
	b.hoch = 4.8 + hoch
	-- Funken und Rauch aus den Schloten
	if takt(b, "r", if b.phase >= 2 then 5 else 2.2) and not tot then
		local x = if math.random() < 0.5 then -1 else 1
		FX.dampf((b:ort("rumpf") * CFrame.new(1.86 * x, 5.4, 2.1)).Position, Vector3.new(0, 1, 0.3), 1, 1.5, rgb(92, 86, 82))
	end
	if tot and tot > 1.75 and not b.tot.zerfall then
		b.tot.zerfall = true
		b.totSek = 3.4
		FX.einschlag(b.fuss.Position, 9, 0.9)
		local r = b.fuss.RightVector
		for _, n in { "kopf", "armL", "armR", "beinL", "beinR", "mantel1", "rumpf" } do b:los(n, r * zufall(-9, 9) + b.fuss.LookVector * zufall(-7, 7) + Vector3.new(0, zufall(5, 13), 0), Vector3.new(zufall(-4, 4), zufall(-3, 3), zufall(-4, 4)), 0.8) end
	end
	if tot then b.weg = rampe(tot, 2.8, 3.35) end
end

-- ---------- Sägewalze ----------
R.saege = function(b: any, dt: number)
	local J = b.J
	local t = b.jetzt
	local was, art, u, s = tat(b)
	local nick, roll, gier, hebt, vor = 0, 0, 0, sin(t * 21) * 0.03, 0
	local dreh = 3 -- so schnell drehen die Blätter von selbst (Bogenmaß je Sekunde), dazu kommt das Rollen
	local arm, haube, kiefer, klappe, zitter = 0.1, 0, 0.05, 0, 0.012
	local klein = 1
	local schnell = 3
	local wild = b.phase >= 2
	if was == "saegebahn" then
		if art == "warn" then
			local z = rampe(u, 0, 0.35)
			nick, vor, dreh, arm, haube, kiefer = 0.24 * z, 1.9 * z, 8 + 40 * u, 0.9 * z, -0.12, 0.25
			zitter = 0.012 + 0.035 * u
			if b:einmal("holt") then b:klang("anlauf") end
			-- Räder drehen durch: Funken und Staub nach hinten
			if takt(b, "f", 26) then
				local x = if math.random() < 0.5 then -2.05 else 2.05
				FX.funken((b.fuss * CFrame.new(x, 0.3, 0.6)).Position, b.fuss.LookVector * -1 + Vector3.new(0, 0.35, 0), 6)
			end
			if takt(b, "g", 7) then FX.staub((b.fuss * CFrame.new(0, 0, 2.5)).Position, 3.5, 4) end
		elseif art == "schlag" then
			nick, vor, dreh, arm, haube, kiefer, zitter = -0.24, -0.4, 40, 1.9, 0.12, 0.5, 0.04
			schnell = 6
			if b:einmal("ras") then
				b:klang("rasen")
				FX.beben(b.fuss.Position, 0.5)
			end
			if takt(b, "f", 34) then FX.funken((b.fuss * CFrame.new(zufall(-2, 2), 0.3, 2)).Position, b.fuss.LookVector * -1 + Vector3.new(0, 0.5, 0), 7) end
			if takt(b, "g", 16) then FX.staub((b.fuss * CFrame.new(0, 0, 3)).Position, 4, 3) end
		elseif b.akt.e.fest then
			-- steckt in der Wand: Die Blätter kreischen, er zerrt daran, hinten springen die Klappen auf
			local r = rampe(u, 0.86, 1)
			local zerr = max(0, sin(s * 5.2)) ^ 3
			nick, vor, klappe, arm, haube, kiefer = -0.16 + 0.24 * zerr, -0.4 + 0.75 * zerr + 0.4 * r, 1 - r, 1.7 + 0.5 * zerr - 1.2 * r, 0.3, 0.45
			roll = sin(s * 5.2) * 0.05
			dreh = 4 + 10 * zerr
			schnell = 4.5
			if b:einmal("fest") then
				b:klang("fest")
				b:stoss("nick", -9)
				local vorn = (b.fuss * CFrame.new(0, 3, -4)).Position
				FX.einschlag(b.fuss.Position - b.fuss.LookVector * -3.4, 6, 1)
				FX.funken(vorn, b.fuss.LookVector * -1 + Vector3.new(0, 0.6, 0), 30)
				FX.licht(2, vorn, rgb(255, 180, 90), 3, 0.35, 22)
			end
			if zerr > 0.5 and takt(b, "f", 30) then FX.funken((b.fuss * CFrame.new(if math.random() < 0.5 then -2 else 2, zufall(2, 6), -4)).Position, b.fuss.LookVector * -1 + Vector3.new(0, 0.4, 0), 5) end
			if takt(b, "d", 5) then FX.dampf((b:ort("nabe") * CFrame.new(zufall(-1, 1), 1, 2.4)).Position, b.fuss.LookVector * -1 + Vector3.new(0, 1, 0), 2, 1.5) end
		else
			nick, dreh = 0.14 * (1 - u), 6
			if b:einmal("prall") then
				b:klang("fest", 0.6, 1.2)
				FX.funken((b.fuss * CFrame.new(0, 3, -4)).Position, b.fuss.LookVector * -1 + Vector3.new(0, 0.6, 0), 14)
			end
		end
	elseif was == "saegenwurf" then
		if art == "warn" then
			local z = rampe(u, 0, 0.6)
			arm, nick, vor, gier = -0.9 * z, 0.12 * z, 0.5 * z, 0.18 * sin(u * 9)
			b.kleinDreh = (b.kleinDreh or 0) + dt * 30 * u
			if b:einmal("holt") then b:klang("holtaus", 0.8, 1.5) end
			if takt(b, "f", 16 * u) then FX.funken(b:ort(if math.random() < 0.5 then "kleinL" else "kleinR").Position, Vector3.yAxis, 3) end
		elseif art == "schlag" then
			klein, arm, nick, vor, haube = 0, 1.5, -0.2, -0.3, 0.1
			schnell = 6
			if b:einmal("wurf") then b:klang("wurf") end
			if u > 0.92 then klein = 1 end
		else
			arm, nick, haube = 0.5, -0.05, 0.15
		end
	elseif was == "kreisel" then
		if art == "warn" then
			nick, hebt, dreh, arm, gier = 0.08, hebt - 0.25 * u, 10 + 22 * u, 1.2 * rampe(u, 0, 0.7), -0.7 * rampe(u, 0.1, 0.9)
			zitter = 0.012 + 0.03 * u
			if b:einmal("holt") then b:klang("anlauf", 0.8, 1.2) end
			if takt(b, "f", 18) then FX.funken((b.fuss * CFrame.new(zufall(-2.3, 2.3), 0.3, zufall(-2, 2))).Position, Vector3.yAxis, 4) end
		elseif art == "schlag" then
			gier, roll, arm, dreh = -0.7 + raus(u) * (4 * pi + 0.7), 0.16 * sin(u * pi), 1.6, 34
			schnell = 14
			if b:einmal("los") then
				b:klang("kreisel")
				FX.beben(b.fuss.Position, 0.7)
				FX.einschlag(b.fuss.Position, 11, 0.7)
			end
			if takt(b, "f", 60) then
				local w = math.random() * 2 * pi
				FX.funken(b.fuss.Position + Vector3.new(cos(w) * 5, 0.4, sin(w) * 5), Vector3.new(-sin(w), 0.3, cos(w)), 5)
			end
		else
			-- taumelt wie ein Kreisel, der ausläuft
			local r = 1 - rampe(u, 0.7, 1)
			gier = 4 * pi + 0.35 * sin(s * 4.4) * r
			nick, roll, klappe, haube, kiefer, arm = 0.2 * sin(s * 5.5) * r, 0.27 * cos(s * 5.5) * r, r, 0.3 * r, 0.5, -0.5 * r
			schnell = 5
		end
	elseif was == "sprung" then
		if art == "warn" then
			if b.flug then
				nick, dreh, arm = 0.35 - 0.8 * b.flug, 30, 1.2
				if b:einmal("ab") then
					b:klang("absprung")
					FX.staub(b.akt.e.von, 7, 12)
				end
			else
				hebt, nick, dreh = -0.6, 0.12, 24
				if b:einmal("holt") then b:klang("holtaus") end
			end
		else
			klappe = 1 - rampe(u, 0.8, 1)
			nick, roll = 0.12 * sin(s * 6) * (1 - u), 0.12 * cos(s * 6) * (1 - u)
			if b:einmal("auf") then
				b:stoss("hebt", -16)
				FX.einschlag(b.akt.e.nach, 9, 1)
				b:klang("einschlag")
			end
		end
	elseif was == "umbau" then
		dreh, zitter = 6 + 40 * u, 0.05 * (1 - abs(u * 2 - 1)) + 0.02
		nick, kiefer, arm = 0.2 * sin(u * pi), 0.7, 1.4 * sin(u * pi)
		if b:einmal("umbau") then b:klang("umbau") end
		if takt(b, "f", 40) then
			local x = if math.random() < 0.5 then -2.05 else 2.05
			local w = math.random() * 2 * pi
			FX.funken((b.fuss * CFrame.new(x, 4.6 + cos(w) * 4, sin(w) * 4)).Position, Vector3.yAxis, 5)
		end
	end
	local y, tot = 0, nil
	if b.kommt then
		-- fällt vom Himmel, hüpft einmal, dreht auf der Stelle durch
		local k = b.kommt * b.auftritt
		if k < 0.7 then
			y, dreh = 34 * (1 - (k / 0.7) ^ 2), 20
		else
			local z = k - 0.7
			y = max(0, sin(min(z / 0.55, 1) * pi) * 2.6)
			gier = raus(klemm(z / 1.3, 0, 1)) * 2 * pi
			dreh, arm, kiefer, haube = 12 + 30 * (1 - klemm(z / 1.9, 0, 1)), 1.2 * (1 - klemm(z / 1.9, 0, 1)), 0.6, -0.15
			if not b.hallo then
				b.hallo = true
				FX.einschlag(b.fuss.Position, 12, 1)
				b:klang("einschlag")
			end
			if takt(b, "f", 40) then FX.funken((b.fuss * CFrame.new(zufall(-2.3, 2.3), 0.3, 0)).Position, Vector3.new(zufall(-1, 1), 0.5, zufall(-1, 1)), 6) end
		end
		schnell = 12
	end
	if b.tot then
		-- ein Blatt löst sich und rollt davon, die Nabe kippt, die Lampen gehen aus
		tot = t - b.tot.seit
		dreh = 14 * max(0, 1 - tot / 1.4)
		roll, nick, haube, klappe, arm = 0.34 * rampe(tot, 0.4, 1.2), sin(tot * 9) * 0.08 * max(0, 1 - tot), 0.3, 1, -0.3
		hebt = -1.5 * rampe(tot, 0.5, 1.3)
		if tot > 0.45 and not b.tot.blatt then
			b.tot.blatt = true
			b.rollt = { cf = b:ort("blattR"), v = b.fuss.LookVector * 13 + b.fuss.RightVector * 3, w = 0 }
			b:klang("pling", 2, 0.5)
			FX.funken(b:ort("blattR").Position, b.fuss.RightVector, 22)
		end
		if tot > 1.9 and not b.tot.zerfall then
			b.tot.zerfall = true
			b.totSek = 3.5
			FX.einschlag(b.fuss.Position, 8, 0.9)
			for _, n in { "blattL", "haube", "kiefer", "armL", "armR", "auspuff", "nabe" } do b:los(n, Vector3.new(zufall(-9, 9), zufall(5, 14), zufall(-9, 9)), Vector3.new(zufall(-4, 4), zufall(-3, 3), zufall(-4, 4)), 0.6) end
		end
		b.weg = rampe(tot, 2.9, 3.45)
	end
	-- Rollen: Der Weg dreht die Blätter genau so weit, wie sie über den Boden laufen
	local vorwaerts = if b.lokal then -b.lokal.Z else 0
	b.dreh -= (vorwaerts / 4.4 + b:feder("dreh", dreh, 1.6, 1)) * dt
	b.kleinDreh = (b.kleinDreh or 0) - dt * 5
	local bremst = b:feder("traeg", vorwaerts, 1.6, 0.5)
	local sack = b:feder("hebt", hebt, schnell, 0.5)
	local zuck = b:feder("zuck", 0, 6, 0.35)
	local neigung = klemm(b.wende * b.tempo * 0.012, -0.24, 0.24)
	local gierF = if b.kommt or was == "kreisel" then gier else b:feder("gier", gier, 3, 0.7)
	J.koerper = L(0, sack + y, b:feder("vor", vor, schnell, 0.6)) * A(0, gierF, 0) * A(b:feder("nick", nick, schnell, 0.45) + klemm((vorwaerts - bremst) * 0.02, -0.16, 0.16) + sin(t * 57) * zitter, 0, b:feder("roll", roll + neigung, 3.2, 0.5) + sin(t * 49) * zitter)
	J.nabe = L(sin(t * 63) * zitter, 0, 0) * A(zuck * 0.05 - bremst * 0.004, b.blickY * 0.16, 0)
	J.haube = A(b:feder("haube", haube, 4, 0.35) + sin(t * 23) * 0.012 + zuck * 0.04, 0, 0)
	J.kiefer = A(-b:feder("kiefer", kiefer, 5, 0.5) + sin(t * 17) * 0.02, 0, 0)
	J.auspuff = A(sin(t * 31) * 0.02 - b:feder("puff", nick * 1.4, 2.6, 0.25), 0, sin(t * 27) * 0.03)
	J.klappeO = A(-1.75 * b:feder("klappe", max(klappe, b.offen), 4, 0.42), 0, 0)
	J.klappeU = A(1.75 * b:feder("klappu", max(klappe, b.offen), 3.6, 0.42), 0, 0)
	J.blattL = A(b.dreh, 0, 0)
	J.blattR = A(b.dreh * 1.0 + 0.2, 0, 0)
	local seite = b.phase2 or 0
	for _, n in { "L", "R" } do
		local x = if n == "L" then -1 else 1
		J["schutz" .. n] = A(sin(t * 33 + x) * zitter, 0, 0)
		J["seite" .. n] = L(1.0 * x * weich(seite), 0, 0) * A(-b.dreh * 1.6, 0, 0)
		local w = b:feder("arm" .. n, arm + 0.06 * sin(t * 2.1 + x), 3.4, 0.45)
		J["arm" .. n] = A(w * 0.7, -0.18 * x * klemm(w, 0, 1), 0)
		J["hand" .. n] = A(-w * 0.35, 0, 0)
		J["klein" .. n] = A(b.kleinDreh * 3, 0, 0)
	end
	if b.rollt then
		local r = b.rollt
		r.w -= r.v.Magnitude / 4.4 * dt
		local kipp = rampe(tot or 0, 1.7, 2.5)
		local p = r.cf.Position + r.v * dt
		r.v *= max(0, 1 - 0.35 * dt)
		p = Vector3.new(p.X, b.fuss.Y + 4.4 * cos(kipp * 1.5) + 0.3, p.Z)
		r.cf = CFrame.new(p) * r.cf.Rotation
		b.W.blattR = CFrame.lookAt(p, p + r.v.Unit) * A(0, 0, kipp * 1.5) * A(r.w, 0, 0)
	end
	b.hoch = 4.6 + sack
	b.nur.klein = klein
	if not b.tot then
		b:schleife("boss_motor", 0.5, 0.75 + klemm(b.tempo * 0.02 + dreh * 0.018, 0, 1.3))
		if takt(b, "r", if wild then 6 else 3) then FX.dampf((b:ort("auspuff") * CFrame.new(if math.random() < 0.5 then -0.8 else 0.8, 2.6, 1)).Position, Vector3.new(0, 1, 0.4), 1, 1.3, rgb(84, 80, 80)) end
		if b.tempo > 5 and takt(b, "g", 5) then FX.staub((b.fuss * CFrame.new(0, 0, 2)).Position, 2.6, 2) end
	end
end

-- ---------- Magnetkoloss ----------
R.magnet = function(b: any, dt: number)
	local J = b.J
	local t = b.jetzt
	local was, art, u, s = tat(b)
	local kippX, kippY, hebt, hocke = 0, 0, 0, 0.06
	local eisenX, eisenZ = 0, 0
	local fern, hoch, vorn, funken = 0, 0, 0, 0.5 -- Fäuste: weiter außen, höher, weiter vorn
	local schnell = 2.2
	local ring = 0
	local welt: { [string]: CFrame }? = nil
	if was == "hagel" then
		if art == "warn" then
			local z = rampe(u, 0, 0.8)
			kippX, eisenX, fern, hoch, funken, hebt = 0.22 * z, 0.18 * z, 0.8 * z, 2.4 * z, 1, 0.2 * z
			if b:einmal("holt") then b:klang("ziehen") end
			if takt(b, "s", 14) then
				local w = math.random() * 2 * pi
				FX.staub(b.fuss.Position + Vector3.new(cos(w) * 7, 0, sin(w) * 7), 2, 2)
			end
			FX.licht(1, b:ort("funke1").Position, rgb(130, 190, 255), 1.6, 0.2, 20)
		elseif art == "schlag" then
			kippX, eisenX, fern, hoch, funken = 0.18 + 0.05 * sin(t * 20), 0.12 * sin(t * 20), 0.7, 2.2, 1
			if takt(b, "k", 2.4) then b:klang("knistern", 0.7) end
		else
			local r = rampe(u, 0.8, 1)
			kippX, eisenX, hocke, hoch, funken, fern = -0.32 * (1 - r), -0.5 * (1 - r), 0.35 * (1 - r), -1.4 * (1 - r), 0, -0.4 * (1 - r)
		end
	elseif was == "polschlag" then
		local e = b.akt.e
		if art == "warn" then
			local z = rampe(u, 0, 0.75)
			kippX, vorn, hoch, fern, eisenX, funken = 0.2 * z, 3.2 * z, 1.0 * z, -0.9 * z, 0.25 * z, 1
			if u > 0.7 then vorn += sin(t * 60) * 0.12 end
			if b:einmal("holt") then
				b:klang("holtaus", 0.9, 0.8)
				b:klang("knistern")
			end
		elseif e.von and e.nach then
			kippX, eisenX, funken = -0.3, -0.35, 0
			if art == "schlag" and b:einmal("los") then
				b:klang("schwung", 1, 0.8)
				FX.beben(b.fuss.Position, 0.5)
			end
			local dir = (e.nach - e.von)
			if dir.Magnitude > 0.5 then
				local cf = CFrame.lookAt(e.von, e.nach)
				local weit = dir.Magnitude
				local p = if art == "schlag" then u else 1
				local zur = if art == "luecke" then rampe(u, 0.72, 1) else 0
				if art == "luecke" and b:einmal("auf") then
					FX.einschlag(e.nach, 5, 0.9)
					b:klang("einschlag", 0.9, 1.1)
				end
				welt = {}
				for _, n in { "L", "R" } do
					local x = if n == "L" then -1 else 1
					local bod = cf * CFrame.new(1.45 * x, 1.35 + (if art == "schlag" then 0.5 * sin(p * pi) else 0), -max(1.5, weit * p) + 0.4 * x) * A(if art == "schlag" then -p * 9 else 0.25, 0.3 * x, 0.1 * x)
					local heim = b:ort("rumpf") * CFrame.new(4.7 * x, 0.6, -0.7)
					if art == "schlag" and u < 0.12 then heim = b["alt" .. n] or heim end
					local lage = if art == "schlag" then (b["alt" .. n] or heim):Lerp(bod, klemm(u / 0.15, 0, 1)) else bod:Lerp(heim, zur) + Vector3.new(0, sin(zur * pi) * 3, 0)
					welt["faust" .. n] = lage
					if art == "schlag" and takt(b, "f", 26) then FX.funken(lage.Position - Vector3.new(0, 1, 0), Vector3.new(0, 1, 0) - cf.LookVector, 5) end
				end
				hocke = 0.2
			end
		end
	elseif was == "polschild" then
		local z = if art == "warn" then rampe(u, 0.2, 0.9) elseif art == "schlag" then 1 else 1 - u
		eisenX, kippX, fern, vorn, hoch, funken = -0.95 * z, -0.1 * z, -0.7 * z, 1.8 * z, 0.8 * z, 1
		if b:einmal("an") then b:klang("schirm") end
		if art == "schlag" and takt(b, "k", 1.5) then b:klang("knistern", 0.5) end
	elseif was == "umpolen" then
		if art == "warn" then
			local z = rampe(u, 0, 0.8)
			hocke, kippX, fern, hoch, vorn, eisenX, ring, funken = 0.5 * z, -0.25 * z, -1.9 * z, 0.4, 0.8 * z, -0.2 * z, -0.9 * z, 1
			if u > 0.6 then kippX += sin(t * 50) * 0.015 end
			if b:einmal("holt") then b:klang("ziehen", 1, 0.7) end
			FX.licht(1, b.fuss.Position + Vector3.new(0, 5, 0), rgb(150, 200, 255), 1 + 2 * u, 0.2, 24)
		else
			local r = rampe(u, 0.5, 1)
			hocke, kippX, fern, hoch, ring, funken, hebt = 0.3 * (1 - r), 0.25 * (1 - r), 2.6 * (1 - r), 0.8 * (1 - r), 2.4 * (1 - r), 0, 0
			schnell = if s < 0.4 then 6 else 2.2
			if b:einmal("los") then
				b:klang("umpolen")
				FX.einschlag(b.fuss.Position, 13, 1)
				FX.licht(2, b.fuss.Position + Vector3.new(0, 4, 0), rgb(170, 214, 255), 5, 0.45, 34)
			end
		end
	elseif was == "sprung" then
		if art == "warn" then
			if b.flug then
				hocke, fern, hoch = 0.5 * sin(b.flug * pi), 0.6, 1.2
				if b:einmal("ab") then
					b:klang("absprung", 1, 0.8)
					FX.staub(b.akt.e.von, 9, 12)
				end
			else
				hocke, kippX = 0.75, -0.2
				if b:einmal("holt") then b:klang("holtaus", 1, 0.8) end
			end
		else
			local r = rampe(u, 0.5, 1)
			hocke, kippX, hoch, funken = 0.8 * (1 - r), -0.3 * (1 - r), -1 * (1 - r), 0
			schnell = if s < 0.4 then 6 else 2
			if b:einmal("auf") then
				FX.einschlag(b.akt.e.nach, 11, 1)
				b:klang("einschlag", 1, 0.85)
			end
		end
	elseif was == "umbau" then
		kippX, eisenX, fern, hoch, funken = 0.25 * sin(u * pi), 0.3 * sin(u * pi), 1.8 * sin(u * pi), 1.6 * sin(u * pi), 1
		if b:einmal("umbau") then
			b:klang("umbau")
			b:klang("umpolen", 0.6)
		end
		FX.licht(1, b:ort("eisen").Position + Vector3.new(0, 4, 0), rgb(200, 226, 255), 3 * sin(u * pi), 0.2, 30)
	end
	local y, tot, bau = 0, nil, 1
	if b.kommt then
		-- Alles fliegt heran und setzt sich zusammen: erst Beine, dann Leib, zuletzt das Hufeisen
		local k = b.kommt
		bau = k
		if takt(b, "k", 9) then
			FX.funken(b.fuss.Position + Vector3.new(zufall(-3, 3), zufall(1, 9), zufall(-3, 3)), Vector3.yAxis, 5, rgb(120, 180, 255))
			b:klang("knistern", 0.5)
		end
		if k > 0.8 and not b.hallo then
			b.hallo = true
			FX.einschlag(b.fuss.Position, 9, 0.8)
			b:klang("einschlag", 0.8)
		end
		if k > 0.8 then kippX, eisenX, hoch = 0.2, 0.25, 1.2 end
		funken = k
	end
	if b.tot then
		tot = t - b.tot.seit
		funken = if tot < 0.6 and sin(tot * 40) > 0 then 1 else 0
		hocke, kippX, eisenX, hoch, eisenZ = 0.55 * rampe(tot, 0.2, 1), -0.25 * rampe(tot, 0.3, 1.2), -1.2 * rampe(tot, 1.4, 2.0), 0, 0.3 * rampe(tot, 1.4, 2.0)
		-- der Magnet setzt aus: Eines nach dem anderen fällt
		for i, n in { "faustL", "faustR", "platte1", "platte2", "platte5", "platte6", "platte3", "platte4" } do
			if tot > 0.15 + i * 0.13 and not b.tot[n] then
				b.tot[n] = true
				b:los(n, Vector3.new(zufall(-3, 3), zufall(0, 4), zufall(-3, 3)), Vector3.new(zufall(-2, 2), zufall(-2, 2), zufall(-2, 2)), if i <= 2 then 1.1 else 0.5)
				b:klang("pling", 1.4, zufall(0.35, 0.6))
			end
		end
		if tot > 2.0 and not b.tot.zerfall then
			b.tot.zerfall = true
			b.totSek = 3.7
			b:los("eisen", b.fuss.LookVector * 7 + Vector3.new(0, 4, 0), Vector3.new(-3, 1, 1.5), 1.0)
			b:los("rumpf", b.fuss.LookVector * -3 + Vector3.new(0, 3, 0), Vector3.new(1.5, 0, 0.6), 2.0)
			b:los("beinL", b.fuss.RightVector * -5 + Vector3.new(0, 4, 0), Vector3.new(1, 0, 2), 0.9)
			b:los("beinR", b.fuss.RightVector * 5 + Vector3.new(0, 4, 0), Vector3.new(-1, 0, -2), 0.9)
			FX.einschlag(b.fuss.Position, 10, 1)
		end
		b.weg = rampe(tot, 3.1, 3.65)
	end
	b.hocke = b:feder("hocke", hocke, schnell, 0.7)
	local a, tief = gehen(b, { voll = 7, lang = 3.6, wucht = 6, breit = 1.7, beben = 0.38, weit = 0.52, knie = 1.05, bein = 2.7 })
	local w = b.schritt
	local sack = b:feder("sack", 0, 2.1, 0.4)
	local zuck = b:feder("zuck", 0, 4.5, 0.4)
	local steigt = b:feder("hebt", hebt, schnell, 0.7) + sack * 0.09 - tief
	J.huefte = L(cos(w) * -0.42 * a, steigt + y, 0) * A(-0.05 * a, sin(w) * 0.2 * a, cos(w) * 0.1 * a)
	local schwebt = 0.95 * weich(b.phase2 or 0) * (if tot then max(0, 1 - tot * 2) else 1) -- Phase 2: Sein eigenes Feld hebt den Oberkörper von den Beinen
	J.rumpf = L(0, sin(t * 1.4) * (0.05 + 0.12 * schwebt) + schwebt, 0) * A(b:feder("kippX", kippX, schnell, 0.6) + zuck * 0.03, b:feder("kippY", kippY, 2, 0.8) - sin(w) * 0.34 * a, -cos(w) * 0.12 * a)
	J.hals = A(0, b.blickY * 0.5, 0)
	-- das schwere Hufeisen schwankt nach
	J.eisen = A(b:feder("eisenX", eisenX + klemm(b.lokal and b.lokal.Z or 0, -8, 8) * 0.012, schnell * 0.9, 0.35) + sack * -0.02 + zuck * 0.05, 0, b:feder("eisenZ", eisenZ + cos(w) * 0.07 * a - klemm(b.wende, -2, 2) * 0.06, 1.5, 0.3))
	-- Fäuste hängen an einer weichen Feder: Sie kommen dem Körper verzögert nach
	local zwei = b.phase2 or 0
	for _, n in { "L", "R" } do
		local x = if n == "L" then -1 else 1
		local traeg = b.lokal or Vector3.zero
		local fx = b:feder("fx" .. n, fern * x + klemm(traeg.X, -10, 10) * -0.1, 1.7, 0.35)
		local fy = b:feder("fy" .. n, hoch + sin(t * 1.9 + x) * 0.25 + cos(w + (if x > 0 then pi else 0)) * 0.7 * a, 1.8, 0.35)
		local fz = b:feder("fz" .. n, -vorn + klemm(-traeg.Z, -10, 10) * 0.12 + sin(w + (if x > 0 then pi else 0)) * 1.9 * a, 1.7, 0.35)
		J["faust" .. n] = L(fx, fy, fz) * A(sin(t * 1.3 + x) * 0.12, sin(t * 0.9 + x * 2) * 0.15, x * 0.08 + sin(t * 1.1) * 0.08)
		if welt then b.W["faust" .. n] = welt["faust" .. n] end
	end
	-- Panzer: liegt an; in Phase 2 löst er sich und kreist
	b.kreist = (b.kreist or 0) + dt * (0.8 + 0.9 * zwei) * zwei
	local weit = b:feder("ring", ring, 3, 0.5)
	for i = 1, 6 do
		local z = weich(klemm(zwei * 1.6 - i * 0.1, 0, 1))
		local bv = if bau < 1 then 1 - raus(klemm((bau - 0.25 - i * 0.05) / 0.35, 0, 1)) else 0
		J["platte" .. i] = A(0, b.kreist, 0) * L(0, sin(t * 1.7 + i) * 0.35 * z - bv * 2, -(1.9 + weit * 0.8) * z - bv * 12) * A(-0.25 * z + sin(t * 1.3 + i * 2) * 0.1 * z, bv * 2, sin(t + i) * 0.16 * z)
	end
	if bau < 1 then
		local function teil(name: string, ab: number, von: Vector3)
			local k = 1 - raus(klemm((bau - ab) / 0.3, 0, 1))
			if k > 0 then J[name] = L(von.X * k, von.Y * k, von.Z * k) * (J[name] or CFrame.new()) * A(k * 3, k * 2, k) end
		end
		teil("beinL", 0, Vector3.new(-9, 1, 3))
		teil("beinR", 0.06, Vector3.new(9, 1, -3))
		teil("rumpf", 0.16, Vector3.new(2, 14, 8))
		teil("faustL", 0.4, Vector3.new(-14, 3, 0))
		teil("faustR", 0.45, Vector3.new(14, 3, 0))
		teil("eisen", 0.5, Vector3.new(0, 16, 0))
	end
	for _, n in { "L", "R" } do b["alt" .. n] = b:ort("faust" .. n) end
	-- Funken zwischen den Polen: drei Stücke im Zickzack, ruhig wandernd
	b.nur.funken = b:feder("funken", funken, 4, 1)
	local vorige = 0
	for i = 1, 3 do
		local h = if i == 3 then 0 else sin(t * (7 + i) + i * 2) * 0.5
		J["funke" .. i] = L(-0.98 + (i - 1) * 0.98, (vorige + h) / 2, sin(t * 6 + i) * 0.15) * A(0, 0, math.atan2(h - vorige, 0.98))
		vorige = h
	end
	J.schirm = L(0, 0, 0.6 * (1 - (b.nur.schirm or 0))) * A(0, 0, sin(t * 2) * 0.01)
	b.hoch = 5.4 + steigt
	if schwebt > 0.3 and not b.tot then
		-- im Spalt zwischen Beinen und Leib knistert es
		if takt(b, "sp", 7) then FX.funken((b:ort("huefte") * CFrame.new(zufall(-1.2, 1.2), 0.7, zufall(-1, 1))).Position, Vector3.new(zufall(-1, 1), 0.3, zufall(-1, 1)), 3, rgb(120, 180, 255)) end
		if takt(b, "sk", 0.5) then b:klang("knistern", 0.45) end
	end
	if not b.tot then b:schleife("boss_summen", 0.35 + 0.4 * b.nur.funken, 0.8 + 0.35 * b.nur.funken) end
end

-- ---------- Schrotthornisse ----------
R.hornisse = function(b: any, dt: number)
	local J = b.J
	local t = b.jetzt
	local was, art, u, s = tat(b)
	local nick, roll, gier, hebt = 0, 0, 0, 0
	local krumm, stich = 1, 0 -- Leib: gekrümmt (Stachel nach unten) oder gestreckt; stich krümmt ihn nach vorn
	local schlag, weit = 11, 0.62 -- Flügel: Schläge je Sekunde und Ausschlag
	local zange, bohrt, schnell = 0.1, 3, 2.4
	local fest = false
	if was == "sturzflug" then
		if art == "warn" then
			local z = rampe(u, 0, 0.6)
			hebt, nick, stich, zange, bohrt, schlag = 1.4 * z, 0.5 * z - 0.95 * rampe(u, 0.72, 1), 0.55 * z, 0.6 * z, 4 + 26 * u, 14
			if u > 0.6 then roll = sin(t * 38) * 0.03 end
			if b:einmal("holt") then b:klang("holtaus", 0.8, 1.6) end
		elseif art == "schlag" then
			nick, krumm, stich, bohrt, weit, zange = -0.38 + 0.45 * rampe(u, 0.7, 1), 0.25, 0, 40, 0.25, 0.9
			schnell = 5
			if b:einmal("los") then
				b:klang("rasen", 0.8, 1.3)
				FX.beben(b.fuss.Position, 0.4)
			end
			if takt(b, "g", 22) then FX.staub((b.fuss * CFrame.new(0, 0, 2)).Position, 3.4, 3) end
		elseif b.akt.e.fest then
			-- der Bohrer steckt: Sie zerrt, die Flügel schwirren in Stößen
			fest = true
			local r = rampe(u, 0.88, 1)
			local zerr = max(0, sin(s * 5)) ^ 2
			nick, hebt, krumm, stich = 0.42 - 0.1 * zerr, 0.55 * zerr + 1.2 * r, 1, 0.12
			schlag, weit, bohrt = 5 + 9 * zerr, 0.3 + 0.35 * zerr, 0
			roll = sin(s * 5) * 0.09
			if b:einmal("fest") then
				b:klang("fest", 0.8, 1.3)
				FX.einschlag(b.fuss.Position, 5, 0.9)
				FX.funken(b.fuss.Position + Vector3.new(0, 0.5, 0), Vector3.yAxis, 20)
			end
			if zerr > 0.6 and takt(b, "s", 8) then FX.staub(b.fuss.Position, 2.4, 2) end
		else
			nick, krumm = 0.3, 0.4
		end
	elseif was == "stachelregen" then
		local z = if art == "warn" then rampe(u, 0, 1) elseif art == "schlag" then 1 else 1 - rampe(u, 0, 0.7)
		nick, stich, krumm = 0.42 * z, 0.62 * z, 1
		if art == "schlag" then
			local nr = math.floor(s / 0.45)
			if nr < (b.akt.e.zahl or 4) and b:einmal("s" .. nr) then
				b:stoss("nick", 2.4)
				b:stoss("stich", -5)
				b:klang("stich")
				FX.funken(b:ort("bohrer").Position, b:ort("bohrer").LookVector * -1, 6)
			end
		end
	elseif was == "schwarmstern" then
		if art == "warn" then
			gier, stich, krumm, weit, schlag = -0.8 * rampe(u, 0, 1), 0, 1 - 0.55 * rampe(u, 0, 0.8), 0.7, 13
			nick = 0.12
			if b:einmal("holt") then b:klang("holtaus", 0.7, 1.4) end
			if u > 0.5 then roll = sin(t * 40) * 0.025 end
		elseif art == "schlag" then
			gier, krumm = -0.8 + raus(u) * (2 * pi + 0.8), 0.3
			schnell = 6
			if b:einmal("los") then
				b:klang("schwarm")
				FX.funken(b:ort("leib3").Position, Vector3.yAxis, 16, rgb(255, 196, 60))
			end
		else
			gier = 2 * pi
			hebt, nick, krumm, schlag, weit = -0.7 * (1 - rampe(u, 0.7, 1)), -0.12, 1, 7, 0.45
			roll = 0.12 * sin(s * 3.2)
		end
	elseif was == "windstoss" then
		if art == "warn" then
			local z = rampe(u, 0, 0.7)
			nick, hebt, stich, weit, schlag = 0.75 * z, 0.8 * z, 0.35 * z, 0.62 + 0.5 * z, 11 - 7 * z
			if b:einmal("holt") then b:klang("ziehen", 0.7, 1.3) end
		elseif art == "schlag" then
			nick, weit, schlag = 0.25, 1.1, 5
			schnell = 5
			if b:einmal("los") then
				b:klang("wind")
				FX.beben(b.fuss.Position, 0.5)
			end
			if takt(b, "g", 30) then
				local w = zufall(-0.6, 0.6)
				local d = zufall(4, 18)
				FX.dampf((b.fuss * A(0, w, 0) * CFrame.new(0, 1, -d)).Position, (b.fuss * A(0, w, 0)).LookVector, 2, 2.4, rgb(196, 186, 168))
			end
		else
			nick, schlag = 0.1, 9
		end
	elseif was == "sprung" then
		if art == "warn" then
			nick, stich, krumm = if b.flug then -0.3 else 0.3, 0.2, 0.6
			if b:einmal("ab") then b:klang("absprung", 0.7, 1.4) end
		else
			fest = u < 0.8
			nick, stich, schlag, weit = 0.4, 0.12, 6, 0.35
			if b:einmal("auf") then
				FX.einschlag(b.akt.e.nach, 8, 0.9)
				b:klang("einschlag", 0.8, 1.2)
			end
		end
	elseif was == "umbau" then
		nick, roll, schlag, weit = 0.4 * sin(u * pi), sin(t * 30) * 0.05, 15, 0.9
		gier = raus(u) * 2 * pi
		if b:einmal("umbau") then b:klang("umbau", 1, 1.2) end
		if u > 0.3 and b:einmal("platzt") then
			FX.einschlag(b.fuss.Position, 9, 0.6)
			for i = 0, 9 do FX.funken(b:ort("koerper").Position, Vector3.new(cos(i * 0.63), 0.4, sin(i * 0.63)), 5, rgb(110, 220, 255)) end
			b:klang("wind")
		end
		FX.licht(1, b:ort("leib2").Position, rgb(110, 220, 255), 3 * sin(u * pi), 0.2, 26)
		if takt(b, "f", 24) then FX.funken(b:ort("leib3").Position, Vector3.new(zufall(-1, 1), 1, zufall(-1, 1)), 4, rgb(110, 220, 255)) end
	end
	local tot = nil
	local hoehe = b.hochZiel
	if b.akt and b.akt.tat == "sturzflug" and art == "schlag" then hoehe = 8.6 - 5.1 * rampe(u, 0, 0.42) end
	local yf = if b.kommt or was == "sturzflug" or was == "sprung" then 4 else 1.5
	if b.kommt then
		-- stürzt vom Himmel und fängt sich dicht über dem Boden
		local k = b.kommt
		if k < 0.4 then
			hoehe = 46 - 42 * (k / 0.4) ^ 2
			nick, krumm, weit = -1.0, 0.1, 0.2
			b.federn.hoehe = { x = hoehe, v = 0 }
		else
			hoehe = b.hochZiel
			nick, zange, stich = 0.55 * (1 - rampe(k, 0.6, 1)), 0.9 * (1 - rampe(k, 0.7, 1)), 0.4 * (1 - rampe(k, 0.6, 1))
			yf = 1.7
			if not b.hallo then
				b.hallo = true
				FX.einschlag(b.fuss.Position, 9, 0.7)
				b:klang("wind")
			end
		end
	end
	if b.tot then
		-- ein Flügel reißt ab, sie trudelt im Kreis, schlägt auf und schlittert
		tot = t - b.tot.seit
		schlag, weit = 6, 0.5
		gier = 9 * tot * (if tot < 1.1 then 1 else 0) + (if tot >= 1.1 then 9.9 else 0)
		hoehe = max(1.6, 8.6 - 7 * min(1, (tot / 1.1)) ^ 2)
		nick, roll, krumm = -0.5 * min(1, tot), 0.55, 0.3
		yf = 5
		schnell = 5
		if not b.tot.fluegel then
			b.tot.fluegel = true
			b:los("fluegelVR", b.fuss.RightVector * 12 + Vector3.new(0, 9, 0), Vector3.new(1, 7, 2), 0.3)
			FX.funken(b:ort("koerper").Position, b.fuss.RightVector, 24)
		end
		if tot > 1.1 then
			b.rutsch = (b.rutsch or 12) * max(0, 1 - 2.2 * dt)
			b.schlitter = (b.schlitter or Vector3.zero) + b.tot.weg * b.rutsch * dt
			if not b.tot.auf then
				b.tot.auf = true
				FX.einschlag(b.fuss.Position, 8, 1)
				b:klang("einschlag")
			end
			if b.rutsch > 2 and takt(b, "f", 24) then FX.funken((b.fuss + b.schlitter).Position + Vector3.new(0, 0.5, 0), b.tot.weg * -1 + Vector3.new(0, 0.5, 0), 5) end
		end
		if tot > 2.0 and not b.tot.zerfall then
			b.tot.zerfall = true
			b.totSek = 3.4
			for _, n in { "kopf", "leib3", "fluegelVL", "fluegelHL", "fluegelHR", "bohrer" } do b:los(n, Vector3.new(zufall(-7, 7), zufall(4, 10), zufall(-7, 7)), Vector3.new(zufall(-4, 4), zufall(-4, 4), zufall(-4, 4)), 0.6) end
			FX.funken(b:ort("koerper").Position, Vector3.yAxis, 20)
		end
		b.weg = rampe(tot, 2.8, 3.35)
	end
	local h = b:feder("hoehe", hoehe, yf, 0.72)
	if h < 6.4 and not fest then krumm = min(krumm, klemm((h - 2.6) / 4, 0.12, 1)) end
	local lok = b.lokal or Vector3.zero
	-- in Flugrichtung kippen
	local flugX, flugZ = b:feder("flugX", klemm(lok.Z * 0.03, -0.42, 0.42), 1.6, 0.6), b:feder("flugZ", klemm(-lok.X * 0.035, -0.45, 0.45), 1.6, 0.6)
	local zuck = b:feder("zuck", 0, 5, 0.35)
	local still = if fest then 0.15 else 1
	local nickF = b:feder("nick", nick, schnell, 0.5)
	local gierF = if b.tot or was == "schwarmstern" or was == "umbau" then gier else b:feder("gier", 0, 3, 1)
	local s3 = b.schlitter or Vector3.zero
	local schl = if b.schlitter then b.fuss:VectorToObjectSpace(s3) else Vector3.zero
	J.koerper = L(sin(t * 1.3) * 0.35 * still + schl.X, h - 8.6 + b:feder("hebt", hebt, schnell, 0.5) + sin(t * 2.3) * 0.3 * still, cos(t * 0.9) * 0.25 * still + schl.Z) * A(0, gierF, 0) * A(nickF - flugX * -1 + zuck * 0.05, 0, b:feder("roll", roll, 3, 0.5) + flugZ + sin(t * 1.7) * 0.04 * still)
	-- zuckt mit dem Kopf, wie Insekten es tun: kurze Rucke, dazwischen still
	if t > (b.ruckAb or 0) then
		b.ruckAb = t + zufall(0.35, 1.1)
		b.ruckY, b.ruckZ = zufall(-0.3, 0.3), zufall(-0.25, 0.25)
	end
	J.kopf = A(-nickF * 0.55 + b:feder("kopfX", if hoehe > 5 then -0.3 else 0, 3, 0.6), b.blickY * 0.6 + b:feder("ruckY", b.ruckY, 7, 0.7), b:feder("ruckZ", b.ruckZ, 7, 0.7))
	for i, n in { "L", "R" } do
		local x = if i == 1 then -1 else 1
		local z = b:feder("zange", zange, 6, 0.5) + max(0, sin(t * 5)) * 0.08
		J["zange" .. n] = A(0, -x * z, 0)
		J["fuehler" .. n] = A(sin(t * 3 + i) * 0.12 + b:feder("fu" .. n, flugX * 1.6 + nickF * 0.5, 3, 0.25), 0, sin(t * 2.2 + i * 2) * 0.1)
		J["rotor" .. n] = A(0, 0, t * 31 * x)
		-- Flügel: vorn und hinten gegenläufig, die Haut kippt beim Schlag
		b.fl = (b.fl or 0) + (if i == 1 then dt * schlag * 2 * pi else 0)
		local q = b.fl
		local fw = b:feder("weit", weit, 4, 0.8)
		J["fluegelV" .. n] = A(cos(q) * 0.22, 0, x * (0.14 + sin(q) * fw))
		J["fluegelH" .. n] = A(cos(q + 2.4) * 0.2, 0, x * (0.05 + sin(q + 2.4) * fw * 0.9))
		J["fluegelU" .. n] = L(-0.8 * x * (1 - (b.phase2 or 0)), 0, 0) * A(cos(q + 1.2) * 0.2, 0, x * (-0.45 + sin(q + 1.2) * fw * 0.8))
		for k = 1, 3 do
			J["bein" .. k .. n] = A(b:feder("b" .. k, flugX * 1.8 + 0.25 * nickF, 2.2 - k * 0.2, 0.25) + sin(t * 2 + k * 1.7 + i) * 0.1, 0, x * (0.1 + sin(t * 1.6 + k) * 0.06))
			J["fuss" .. k .. n] = A(b:feder("f" .. k, flugX * 2.6, 1.8 - k * 0.15, 0.2), 0, 0)
		end
	end
	-- Leib: fünf Glieder, jedes folgt dem davor etwas später
	local kr = b:feder("krumm", krumm, 2.2, 0.55)
	local st = b:feder("stich", stich, 3.2, 0.5)
	local ruhe = { 18, 16, 18, 20, 18 }
	for i = 1, 5 do
		local wedel = sin(t * 1.9 - i * 0.6) * 0.05 * still
		local folgt = b:feder("l" .. i, -flugX * 0.35 + klemm(b.tempo, 0, 20) * 0.006, 2.1 - i * 0.2, 0.3)
		local seit = b:feder("w" .. i, klemm(b.wende, -3, 3) * 0.08 + klemm(lok.X, -14, 14) * 0.008, 1.9 - i * 0.18, 0.3)
		J["leib" .. i] = A(-math.rad(ruhe[i]) * (1 - kr) + st * 0.3 + wedel - folgt, seit, 0)
	end
	b.bohr = (b.bohr or 0) + dt * bohrt
	J.bohrer = A(0, 0, b.bohr)
	b.hoch = h
	if not b.tot then
		b:schleife("boss_fluegel", 0.5 + 0.3 * klemm(weit, 0, 1), 0.7 + schlag * 0.03)
		if not fest and takt(b, "g", 3) and h < 10 then FX.staub(b.fuss.Position + Vector3.new(zufall(-3, 3), 0, zufall(-3, 3)), 4, 1) end
		if b.phase >= 2 and takt(b, "r", 5) then FX.dampf((b:ort("koerper") * CFrame.new(if math.random() < 0.5 then -1.75 else 1.75, 0.35, 1.9)).Position, b.fuss.LookVector * -1, 1, 1.1, rgb(130, 190, 220)) end
	end
end

return R
