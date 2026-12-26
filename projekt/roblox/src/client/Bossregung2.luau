--!strict
-- Bewegung von Glutofen und Schrottdrache. Aufbau und Vorzeichen wie in Bossregung1.luau: Zielwerte laufen durch Federn, b.J sagt, wie weit jedes Gelenk aus der Ruhe gedreht ist.
local FX = require(script.Parent.Bosseffekt)
local H = require(script.Parent.Bosshilfe)
local A, L, klemm, rampe, raus, zufall, tat, takt = H.A, H.L, H.klemm, H.rampe, H.raus, H.zufall, H.tat, H.takt
local sin, cos, abs, max, min, pi = math.sin, math.cos, math.abs, math.max, math.min, math.pi
local rgb = Color3.fromRGB
local HOCH = Vector3.yAxis

local R = {} :: { [string]: (any, number) -> () }

-- ---------- Glutofen ----------
-- Er watschelt: Die Beine sind Kolben, die sich in den Bauch schieben. Alles an ihm zeigt, wie heiß er ist: Lampen, Zittern, Dampf, Farbe
R.ofen = function(b: any, dt: number)
	local J = b.J
	local t = b.jetzt
	local was, art, u, s = tat(b)
	local atem = sin(t * 1.5)
	local nick, roll, gier, hebt = 0, 0, 0, 0
	local maul, lid, schlot = 0.06 + 0.04 * atem, 0, 0
	local armV, armS, ell = 0.15, 0.12, 0.2 -- Schultern vor und zur Seite, Ellbogen
	local armD = 0 -- Unterschied rechts gegen links (Drehung beim Schaufeln)
	local schnell, zitter = 2.8, 0
	local dampf = 1.6
	local flamme: number = 0
	local hitze: number = if b.figur.Parent then (b.figur:GetAttribute("Hitze") or 0) :: number else 0
	local vorn = b.fuss.LookVector
	if was == "glutwurf" then
		if art == "warn" then
			local z = rampe(u, 0, 0.8)
			nick, hebt, armV, armS, schlot = 0.12 * z, -0.7 * z, 0.5 * z, 0.4 * z, 0.1 * z
			zitter = 0.02 * z
			if b:einmal("holt") then b:klang("atemzug") end
		elseif art == "schlag" then
			local zahl = b.akt.e.zahl or 3
			local nr = math.floor(s / 0.35)
			armV, armS = 0.7, 0.55
			flamme = 1
			if nr < zahl and b:einmal("w" .. nr) then
				-- jeder Klumpen ruckt durch den ganzen Kessel: Der Schlot streckt sich, der Bauch sackt
				b:stoss("hebt", -7)
				b:stoss("schlot", 9)
				b:klang("glut", 1.2, 0.8)
				local oben = (b:ort("schlot3") * CFrame.new(0, 1.8, 0)).Position
				for i = 0, 6 do FX.flamme(oben, Vector3.new(cos(i * 0.9) * 5, 13, sin(i * 0.9) * 5), 0.45, 2.4) end
				FX.licht(2, oben, rgb(255, 160, 60), 3, 0.3, 26)
			end
		end
	elseif was == "feuerstoss" then
		if art == "warn" then
			local z = rampe(u, 0, 0.75)
			-- holt Luft: lehnt sich zurück, der Bauch wächst, im offenen Maul wird es hell
			nick, hebt, maul, armV, armS, lid = 0.26 * z, 0.25 * z, 0.2 + 0.7 * u, -0.6 * z, 0.35 * z, 0.18 * z
			zitter = 0.03 * u
			if b:einmal("holt") then b:klang("atemzug", 1.1) end
			FX.licht(1, b:ort("maul").Position + vorn * 1.5, rgb(255, 150, 50), 1 + 2 * u, 0.2, 20)
			if takt(b, "g", 20 * u) then FX.funken(b:ort("maul").Position + vorn * 1.4, vorn + HOCH * 0.4, 3) end
		elseif art == "schlag" then
			nick, maul, armV, armS, lid, hebt = -0.24, 1.35, 0.5, 0.75, 0.3, -0.25
			zitter = 0.035
			schnell = 6
			if b:einmal("los") then
				b:klang("feuer")
				FX.beben(b.fuss.Position, 0.5)
			end
			local von = (b:ort("koerper") * CFrame.new(0, -0.4, -3.6)).Position
			local w = (b.akt.e.winkel or 1.05) / 2
			for _ = 1, 3 do
				local x = zufall(-w, w) * 0.92
				local dir = (b.fuss.Rotation * A(0, x, 0)).LookVector
				FX.strahl(von, (dir * 24 - HOCH * 3.2).Unit, 23, dt, 34, 0.06)
			end
			FX.licht(2, von + vorn * 8, rgb(255, 140, 50), 4, 0.25, 34)
		else
			nick, maul, hebt = 0.08 * (1 - u), 0.4 * (1 - u), -0.2 * (1 - u)
		end
	elseif was == "dampfring" then
		if art == "warn" then
			local z = rampe(u, 0, 0.7)
			-- drückt sich zusammen wie ein Topf unter Druck
			hebt, armS, armV, zitter, schlot = -1.15 * z, -0.1 * z, 0.5 * z, 0.05 * u, -0.12 * z
			dampf = 4 + 14 * u
			if b:einmal("holt") then b:klang("kochen") end
		else
			hebt, armS, schlot = if art == "schlag" then 0.75 else 0, 1.3 * (1 - (if art == "luecke" then u else 0)), 0
			schnell = 5
			if b:einmal("los") then
				b:klang("dampf")
				local r = if b.akt.e.innen then 7 else 14
				FX.einschlag(b.fuss.Position, r, 0.8)
				for i = 0, 11 do
					local d = Vector3.new(cos(i * pi / 6), 0, sin(i * pi / 6))
					FX.dampf(b.fuss.Position + d * (if b.akt.e.innen then 3 else 8) + HOCH, d + HOCH * 0.25, 2, 2.6)
				end
			end
		end
	elseif was == "schaufel" then
		if art == "warn" then
			local z = rampe(u, 0, 0.7)
			gier, armS, armV, ell, nick, roll = 0.85 * z, 1.2 * z, 0.5 * z, 0.35 * z, 0.05 * z, -0.1 * z
			if b:einmal("holt") then b:klang("holtaus", 1, 0.8) end
		elseif art == "schlag" then
			gier, armS, armV, ell, nick, roll = -1.1, 1.25, 1.0, 0.1, -0.12, 0.12
			schnell = 7
			if b:einmal("los") then
				b:klang("schwung", 1.1, 0.8)
				FX.beben(b.fuss.Position, 0.5)
			end
			if takt(b, "f", 60) then FX.funken((b:ort(if math.random() < 0.5 then "schaufelL" else "schaufelR") * CFrame.new(0, -0.5, -2)).Position, b.fuss.RightVector + HOCH * 0.4, 5) end
		else
			local r = 1 - rampe(u, 0.4, 1)
			gier, armS, armV = -0.9 * r, 1.0 * r, 0.7 * r
		end
	elseif was == "ueberhitzen" then
		-- Die Klappe fällt herunter, er sackt zusammen und hechelt: DIE Lücke
		if art == "warn" then
			zitter, hebt, lid, maul = 0.08 * u, 0.3 * u, 0.25, 0.1
			dampf = 26
			if b:einmal("holt") then b:klang("kochen", 1.3) end
			FX.licht(1, b:ort("koerper").Position, rgb(255, 120, 50), 2 + 2 * u, 0.2, 26)
		else
			local r = rampe(u, 0.9, 1)
			local hechel = sin(s * 6.5)
			maul, hebt, nick, lid = 1.75 * (1 - r) + 0.1 * hechel * (1 - r), -0.95 * (1 - r) + 0.12 * hechel, -0.16 * (1 - r), -0.32 * (1 - r)
			armV, armS, ell, schlot = 0.1, 0.05 + 0.05 * hechel, 0.05, -0.22 * (1 - r) + 0.05 * hechel
			roll = 0.05 * sin(s * 2.1)
			dampf = 9
			if b:einmal("auf") then
				b:klang("dampf", 1.2, 0.8)
				b:klang("fest", 0.6)
				FX.beben(b.fuss.Position, 0.4)
				for i = -2, 2 do FX.dampf(b:ort("maul").Position + vorn * 1.5, vorn + b.fuss.RightVector * i * 0.4 + HOCH * 0.5, 3, 2.4) end
			end
			hitze = 0
		end
	elseif was == "sprung" then
		if art == "warn" then
			if b.flug then
				hebt, armS, nick, flamme = 0, 1.5, 0.12, 0.6
				if b:einmal("ab") then
					b:klang("dampf", 1, 0.7)
					FX.staub(b.akt.e.von, 9, 12)
				end
				FX.flamme(b.fuss.Position + Vector3.new(zufall(-1.5, 1.5), 0, zufall(-1.5, 1.5)), Vector3.new(0, -14, 0), 0.4, 2.4) -- Rückstoß
			else
				hebt, zitter, armS = -1.2, 0.04, -0.1
				dampf = 14
				if b:einmal("holt") then b:klang("kochen", 0.8) end
			end
		else
			local r = 1 - rampe(u, 0.4, 1)
			hebt, armS, maul = -0.9 * r, 0.9 * r, 0.9 * r
			schnell = if s < 0.4 then 6 else 2.6
			if b:einmal("auf") then
				b:stoss("hebt", -12)
				FX.einschlag(b.akt.e.nach, 11, 1)
				b:klang("einschlag", 1, 0.9)
			end
		end
	elseif was == "umbau" then
		-- die roten Platten platzen ab, Risse glühen auf, aus dem Schlot schießt eine Stichflamme
		zitter, hebt = 0.09 * (1 - u), if u < 0.35 then -0.9 else 0.5
		maul, armS, armV, nick, flamme = 1.1 * rampe(u, 0.3, 0.5), 1.5 * rampe(u, 0.3, 0.45), 0.6, 0.24 * rampe(u, 0.3, 0.5), (rampe(u, 0.35, 0.5))
		if b:einmal("umbau") then b:klang("umbau", 1, 0.85) end
		if u > 0.35 then
			if b:einmal("flamme") then b:klang("feuer", 1.2) end
			FX.strahl((b:ort("schlot3") * CFrame.new(0, 1.6, 0)).Position, HOCH, 15, dt, 60, 0.18)
			FX.licht(2, b:ort("schlot3").Position, rgb(255, 150, 50), 4, 0.25, 40)
		end
	end
	local y, tot = 0, nil
	if b.kommt then
		-- schiebt sich aus dem Boden, zündet mit einem Rülpser, die Lampen gehen der Reihe nach an und wieder aus
		local k = b.kommt
		y = -13 * (1 - raus(klemm(k / 0.55, 0, 1)))
		if k < 0.55 then
			zitter, armS = 0.05, 1.2
			if takt(b, "s", 16) then FX.staub(b.fuss.Position + Vector3.new(zufall(-3, 3), 0, zufall(-3, 3)), 5, 3) end
			FX.beben(b.fuss.Position, 0.35)
		else
			hitze = klemm((k - 0.55) / 0.3, 0, 1)
			maul, nick, armS, armV, flamme = 1.2 * rampe(k, 0.6, 0.7), 0.2, 1.1, 0.7, (rampe(k, 0.62, 0.7))
			if k > 0.62 then
				if not b.hallo then
					b.hallo = true
					b:klang("feuer", 1.1)
				end
				FX.strahl((b:ort("schlot3") * CFrame.new(0, 1.6, 0)).Position, HOCH, 11, dt, 40, 0.15)
			end
		end
	end
	if b.tot then
		-- der Druck steigt, Dampf aus allen Fugen, der Schlot knickt ab, dann platzt der Kessel
		tot = t - b.tot.seit
		zitter, hitze = 0.03 + 0.1 * klemm(tot / 1.5, 0, 1), if sin(tot * 9) > 0 then 1 else 0.3
		roll, nick, armS, maul, hebt = 0.14 * sin(tot * 3), -0.1, 0.5, 0.3 + 1.2 * rampe(tot, 0.9, 1.4), -0.5
		dampf = 30
		if tot > 0.7 and not b.tot.schlot then
			b.tot.schlot = true
			b:los("schlot2", b.fuss.RightVector * 6 + Vector3.new(0, 14, 0), Vector3.new(1, 0, -4), 0.9)
			b:klang("dampf", 1.4)
		end
		if tot > 1.7 and not b.tot.zerfall then
			b.tot.zerfall = true
			b.totSek = 3.5
			H.zerfall(b, { "koerper", "schlot1", "maul", "lid", "armL", "armR", "ellL", "ellR", "beinVL", "beinVR", "beinHL", "beinHR" }, 12, 17)
			FX.einschlag(b.fuss.Position, 13, 1)
			b:klang("feuer", 1.3, 0.8)
			for i = 0, 17 do FX.flamme(b.fuss.Position + HOCH * 4, Vector3.new(cos(i * 1.1) * zufall(9, 18), zufall(4, 20), sin(i * 1.1) * zufall(9, 18)), 0.65, 4.4) end
			FX.licht(2, b.fuss.Position + HOCH * 5, rgb(255, 150, 60), 5, 0.6, 44)
		end
		b.weg = rampe(tot, 2.8, 3.4)
	end
	-- ---- Gang ----
	local gang = b:feder("gang", klemm(b.tempo / 6, 0, 1), 2, 1)
	local vor = b.schritt
	b.schritt += b.tempo * dt / 2.7 * pi
	local w = b.schritt
	if math.floor(vor / pi + 0.5) ~= math.floor(w / pi + 0.5) and gang > 0.25 then
		b:stoss("sack", -3 * gang)
		b:klang("tritt", 0.8, 1.15)
		FX.beben(b.fuss.Position, 0.18 * gang)
		FX.staub((b.fuss * CFrame.new(if sin(w) > 0 then 2 else -2, 0, -1.5)).Position, 2.2, 3)
	end
	local hoch = b:feder("hebt", hebt, schnell, 0.5) + b:feder("sack", 0, 2.8, 0.4) * 0.08
	local wackel = sin(t * 61) * zitter
	local rollF = b:feder("roll", roll, 2.4, 0.5) + cos(w) * 0.1 * gang
	local nickF = b:feder("nick", nick, schnell, 0.5) - 0.05 * gang + atem * 0.012 + b:feder("zuck", 0, 5, 0.4) * 0.03
	local gierF = b:feder("gier", gier, schnell, 0.6) + sin(w) * 0.09 * gang
	J.koerper = L(wackel + cos(w) * -0.2 * gang, hoch + y, sin(t * 53) * zitter) * A(nickF, gierF + b.blickY * 0.22, rollF)
	for _, v in { "V", "H" } do
		for _, n in { "L", "R" } do
			local q = w + (if (v == "V") == (n == "L") then 0 else pi)
			local heben = max(0, cos(q)) * 0.75 * gang
			local gleich = if y < -0.1 or b.flug then 0 else -hoch -- der Kolben gleicht aus, was der Bauch steigt oder sinkt
			J["bein" .. v .. n] = L(0, klemm(gleich, -0.6, 1.25) + heben, -sin(q) * 0.75 * gang) * A(-nickF * 0.8, 0, -rollF * 0.8)
			J["fuss" .. v .. n] = A(sin(q) * 0.2 * gang, 0, 0)
		end
	end
	J.maul = A(-b:feder("maul", max(maul, b.offen * 1.55), schnell * 1.3, 0.45), 0, 0)
	J.lid = A(b:feder("lid", lid, 3, 0.5) + 0.03 * sin(t * 0.8), 0, 0)
	-- der Schlot schwankt nach wie eine dicke Rute
	local sx, sz = -klemm(b.lokal and b.lokal.Z or 0, -8, 8) * 0.008, -rollF * 0.5
	local st = b:feder("schlot", schlot, 3.4, 0.3)
	for i = 1, 3 do
		J["schlot" .. i] = L(0, st * 0.6, 0) * A(b:feder("sx" .. i, sx - nickF * 0.35 + st * 0.4, 2.4 - i * 0.3, 0.25) + wackel * 0.6, 0, b:feder("sz" .. i, sz, 2.2 - i * 0.3, 0.25))
	end
	J.deckel = A(b:feder("deckel", 0.12 + 0.15 * abs(sin(t * (3 + 9 * hitze))) + flamme * 1.6 + klemm(dampf * 0.03, 0, 0.7), 6, 0.35), 0, 0)
	for _, n in { "L", "R" } do
		local x = if n == "L" then -1 else 1
		local schw = sin(w + (if x > 0 then 0 else pi)) * 0.3 * gang
		J["arm" .. n] = A(b:feder("armV" .. n, armV + armD * x, schnell * 1.1, 0.5) + schw + atem * 0.03, 0, b:feder("armS" .. n, armS * x, schnell * 1.1, 0.5))
		J["ell" .. n] = A(b:feder("ell" .. n, ell, schnell, 0.5) - schw * 0.5, 0, 0)
		J["schaufel" .. n] = A(b:feder("schf" .. n, -armV * 0.6, 2.4, 0.4) + sin(t * 1.7 + x) * 0.05, 0, 0)
	end
	-- Hitze-Anzeige: fünf Lampen, sie gehen von links nach rechts an. Dazu wird er unruhig
	local bisher: number = b.hitzeZeigt or 0
	b.hitzeZeigt = bisher + (hitze - bisher) * (1 - math.exp(-7 * dt))
	for i = 1, 5 do b.nur["h" .. i] = klemm(b.hitzeZeigt * 5 - i + 1, 0, 1) * (if tot and tot > 1.7 then 0 else 1) end
	b.nur.flamme = b:feder("flamme", if tot then 0 else max(flamme, b.phase2 * (0.65 + 0.12 * sin(t * 13))), 5, 0.8)
	b.hoch = 4.9 + hoch
	if not (tot and tot > 1.7) then
		if not b.tot then b:schleife("boss_motor", 0.3 + 0.2 * hitze, 0.5 + 0.35 * hitze) end
		if takt(b, "d", dampf + 3 * hitze) then
			local x = if math.random() < 0.5 then -1 else 1
			FX.dampf((b:ort("koerper") * CFrame.new(1.7 * x, 3.7, 2.2)).Position, Vector3.new(0.3 * x, 1, 0.2), 1, 1.4)
		end
		if takt(b, "r", 3) then FX.dampf((b:ort("schlot3") * CFrame.new(0, 1.8, 0)).Position, HOCH, 1, 1.6, rgb(92, 84, 82)) end
		if b.phase >= 2 and takt(b, "gl", 7) then FX.funken((b:ort("koerper") * CFrame.new(zufall(-3, 3), zufall(-2, 2), 2.5)).Position, HOCH, 2) end
	end
end

-- ---------- Schrottdrache ----------
-- Eine lange Kette aus Gelenken: Der Hals führt, jedes Glied folgt dem davor. Der Schwanz läuft dem Weg nach, die Flügel sind am Boden gefaltet
local HALS = 6
R.drache = function(b: any, dt: number)
	local J = b.J
	local t = b.jetzt
	local was, art, u, s = tat(b)
	local atem = sin(t * 1.3)
	local halsU, halsO = 0.03 * atem, -0.03 * atem -- unten, oben (je Glied)
	local halsY: number? = nil -- Schwenk als Ganzes
	local kiefer, kopfX, kopfZ, nick, roll, hebt = 0.08, 0, 0, 0, 0, 0
	local falte, weit, schlag = 1, 0.05, 1.1 -- Flügel: gefaltet, Ausschlag, Schläge je Sekunde
	local schwY, schwX = 0, 0
	local schnell, schwS = 2.4, 1.0
	local glut, geduckt = 0, 0
	local vorn = b.fuss.LookVector
	local hoehe = b.hochZiel
	if was == "feueratem" then
		local e = b.akt.e
		local halb = (e.winkel or 1) / 2
		if art == "warn" then
			-- Hals bäumt sich auf zum S, der Feuerschein wandert von der Brust zum Maul (Ringe k1 … k6)
			local z = rampe(u, 0, 0.7)
			halsU, halsO, kopfX, kiefer, geduckt, falte, weit = 0.17 * z, -0.15 * z, -0.1 * z, 0.1 + 0.45 * rampe(u, 0.7, 1), 0.5 * z, 1 - 0.6 * z, 0.1
			halsY = halb * (e.seite or 1) * z
			glut = u * 7
			if b:einmal("holt") then
				b:klang("atemzug", 1.2)
				b:klang("drachenruf", 0.5, 1.2)
			end
			if u > 0.6 and takt(b, "g", 26) then FX.funken((b:ort("kopf") * CFrame.new(0, -0.3, -3.6)).Position, (b:ort("kopf") :: CFrame).LookVector, 3) end
			FX.licht(1, b:ort("hals" .. math.clamp(math.ceil(u * 6), 1, 6)).Position, rgb(255, 150, 50), 1 + 2 * u, 0.2, 20)
		elseif art == "schlag" then
			halsU, halsO, kopfX, kiefer, geduckt, falte = -0.13, -0.02, 0.02, 0.85, 0.75, 0.3
			local wo = -(e.seite or 1) * halb * (u * 2 - 1)
			halsY = wo
			glut = 7
			schnell = 5
			if b:einmal("los") then
				b:klang("feuer", 1.2)
				FX.beben(b.fuss.Position, 0.6)
			end
			-- der Strahl geht genau dorthin, wo der Server gerade trifft
			local dir = (b.fuss.Rotation * A(0, wo, 0)).LookVector
			local von = (b:ort("kopf") * CFrame.new(0, -0.3, -3.4)).Position
			local ziel = b.fuss.Position + dir * 27 + HOCH * 1.2
			local v = ziel - von
			FX.strahl(von, v.Unit, v.Magnitude, dt, 95, 0.05)
			FX.licht(2, von + v * 0.4, rgb(255, 150, 60), 4, 0.25, 36)
		else
			local r = 1 - rampe(u, 0.75, 1)
			-- außer Atem: Der Hals hängt, der Kern in der Kehle liegt offen
			halsU, halsO, kiefer, geduckt, kopfX = -0.1 * r, -0.05 * r + 0.03 * sin(s * 6), 0.5 * r + 0.1 * sin(s * 6), 0.35 * r, -0.12 * r
			glut = 2 * r
			if takt(b, "d", 6) then FX.dampf((b:ort("kopf") * CFrame.new(0, 0, -3.4)).Position, vorn + HOCH * 0.6, 1, 1.5, rgb(110, 100, 96)) end
		end
	elseif was == "schwanzhieb" then
		local seite = b.akt.e.seite or 1
		if art == "warn" then
			local z = rampe(u, 0, 0.75)
			schwY, schwX, roll, halsY, geduckt = 0.26 * seite * z, 0.05 * z, 0.05 * seite * z, 0.5 * seite * z, 0.4 * z
			if u > 0.7 then schwY += sin(t * 40) * 0.006 end
			schwS = 1.6
			if b:einmal("holt") then b:klang("holtaus", 1, 0.9) end
		elseif art == "schlag" then
			schwY, schwX, geduckt, roll = 0.27 * seite * (1 - 2 * u), -0.03, 0.5, -0.06 * seite
			schwS = 6
			if b:einmal("los") then
				b:klang("schwung", 1.2, 0.7)
				FX.beben(b.fuss.Position, 0.5)
			end
			local k = b:ort("klinge").Position
			if takt(b, "f", 60) then FX.funken(Vector3.new(k.X, b.fuss.Y + 0.4, k.Z), HOCH, 5) end
			if takt(b, "g", 40) then FX.staub(Vector3.new(k.X, b.fuss.Y, k.Z), 3, 3) end
		else
			schwY = -0.2 * seite * (1 - rampe(u, 0.2, 0.9))
		end
	elseif was == "biss" then
		if art == "warn" then
			local z = rampe(u, 0, 0.75)
			halsU, halsO, kiefer, geduckt, kopfX = 0.15 * z, -0.12 * z, 0.75 * z, 0.4 * z, -0.1 * z
			if u > 0.7 then kopfZ = sin(t * 40) * 0.03 end
			if b:einmal("holt") then b:klang("drachenruf", 0.5, 1.4) end
		else
			local r = if art == "luecke" then 1 - rampe(u, 0.3, 1) else 1
			halsU, halsO, kiefer, geduckt, nick = -0.2 * r, 0.02, if s < 0.09 then 0.7 else 0.02, 0.8 * r, -0.1 * r
			schnell = 7
			if s > 0.08 and b:einmal("zu") then
				b:klang("biss")
				FX.funken((b:ort("kopf") * CFrame.new(0, 0, -3)).Position, HOCH, 14)
				FX.beben(b.fuss.Position, 0.5)
			end
		end
	elseif was == "ueberflug" then
		falte = 0
		if art == "warn" then
			-- steigt auf und holt aus: Kopf hoch, Flügel schlagen schwer, kurz vor dem Stoß legt er sie an
			local z = rampe(u, 0, 0.5)
			local ab = rampe(u, 0.8, 1)
			weit, schlag, nick, halsU, halsO = 0.62 * (1 - 0.7 * ab), 2.1, 0.34 * z - 0.62 * ab, 0.05, -0.05
			if b:einmal("holt") then b:klang("drachenruf", 1.1) end
		elseif art == "schlag" then
			weit, schlag, nick, roll, halsU, halsO, kopfX, kiefer = 0.12, 3, -0.06, 0.12 * sin(t * 3), -0.12, 0.02, 0.1, 0.5
			schnell = 5
			if b:einmal("los") then
				b:klang("rasen", 0.7, 0.7)
				b:klang("wind")
				FX.beben(b.fuss.Position, 0.7)
			end
			if takt(b, "g", 24) then FX.staub((b.fuss * CFrame.new(zufall(-3, 3), 0, 3)).Position, 5, 3) end
			if b.phase >= 2 then FX.flamme((b:ort("kopf") * CFrame.new(0, -0.3, -3)).Position, vorn * -3, 0.5, 2.6) end
		else
			-- setzt schwer auf, die Krallen reißen den Boden auf
			local r = 1 - rampe(u, 0.35, 1)
			falte = 1 - r
			weit, nick, geduckt, halsU = 0.3 * r, 0.12 * r, 0.9 * r, -0.05 * r
			if b.akt.e.fest and b:einmal("auf") then
				b:klang("einschlag", 0.9, 0.9)
				FX.einschlag(b.fuss.Position, 8, 0.9)
			end
		end
	elseif was == "himmelsfeuer" then
		falte = 0
		weit, schlag, nick = 0.7, 1.9, 0.16
		if art == "warn" then
			if b:einmal("holt") then
				b:klang("drachenruf", 1.2, 0.9)
				FX.staub(b.fuss.Position, 12, 16)
			end
			halsU, halsO, kiefer = 0.12 * u, -0.1 * u, 0.4
			glut = u * 7
		else
			halsU, halsO, kopfX, kiefer, glut = -0.12, -0.1, -0.35, 0.8, 7
			local nr = math.floor(s / 0.45)
			if nr < (b.akt.e.zahl or 6) and b:einmal("s" .. nr) then
				b:stoss("halsU", -2.4)
				b:stoss("nick", 1.4)
				b:klang("glut", 1.2, 0.75)
				local m = (b:ort("kopf") * CFrame.new(0, -0.3, -3.6))
				for i = 0, 5 do FX.flamme(m.Position, m.LookVector * 12 + Vector3.new(cos(i) * 4, -4, sin(i) * 4), 0.4, 2.4) end
			end
		end
	elseif was == "landung" then
		if art == "warn" then
			-- legt die Flügel an und fällt
			local ab = rampe(u, 0.55, 0.7)
			falte, weit, schlag, nick, halsU, kiefer = 0.5 * ab, 0.7 * (1 - ab), 2.2, 0.2 * (1 - ab) - 0.12 * ab, 0.08, 0.5
			if b:einmal("holt") then b:klang("drachenruf", 0.9, 0.7) end
		else
			local r = 1 - rampe(u, 0.7, 1)
			geduckt, falte, halsU, halsO, kiefer, weit, roll = 1.1 * r, 1 - 0.65 * r, -0.1 * r, 0, 0.35 + 0.1 * sin(s * 6), 0.05, 0.06 * sin(s * 2) * r
			glut = 1.5 * r
			if b:einmal("auf") then
				b:klang("einschlag", 1.2, 0.8)
				FX.einschlag(b.fuss.Position, 13, 1)
			end
		end
	elseif was == "sprung" then
		falte = 0
		if art == "warn" then
			weit, schlag, nick = 0.7, 2, if b.flug then -0.2 else 0.2
			geduckt = if b.flug then 0 else 0.9
			if b.flug and b:einmal("ab") then
				b:klang("absprung", 1, 0.8)
				FX.staub(b.akt.e.von, 10, 12)
			end
		else
			local r = 1 - rampe(u, 0.4, 1)
			geduckt, falte = r, 1 - r
			if b:einmal("auf") then
				FX.einschlag(b.akt.e.nach, 12, 1)
				b:klang("einschlag")
			end
		end
	elseif was == "umbau" then
		-- richtet sich auf, breitet die Flügel aus und brüllt Feuer in den Himmel; eine Plane reißt ab
		local z = rampe(u, 0.1, 0.4)
		falte, weit, schlag, nick, halsU, halsO, kopfX, kiefer = 1 - z, 0.16, 2.4, 0.24 * z, 0.06 * z, 0.02 * z, 0.35 * z, 0.9 * z
		glut = u * 14
		if b:einmal("umbau") then b:klang("umbau", 1, 1.05) end
		if u > 0.45 then
			if b:einmal("bruell") then
				b:klang("drachenruf", 1.4, 0.8)
				b:klang("feuer")
				FX.beben(b.fuss.Position, 0.8)
			end
			local m = b:ort("kopf") * CFrame.new(0, -0.3, -3.4)
			FX.strahl(m.Position, (m.LookVector + HOCH * 0.4).Unit, 18, dt, 70, 0.1)
			FX.licht(2, m.Position, rgb(255, 150, 60), 4, 0.25, 40)
		end
	end
	local tot = nil
	local yf = 1.5
	if was == "landung" and hoehe < 6 then yf = 3.4 elseif was == "ueberflug" then yf = 1.9 end
	if b.kommt then
		-- kreist einmal hoch über dem Platz, stürzt herab, landet schwer und brüllt
		local k = b.kommt
		falte, weit, schlag = 0, 0.6, 1.8
		if k < 0.52 then
			local z = k / 0.52
			hoehe = 34 - 6 * z - 24 * rampe(z, 0.6, 1)
			b.federn.hoehe = { x = hoehe, v = 0 }
			local r = 17 * (1 - rampe(z, 0.6, 1))
			local w = z * 2 * pi
			b.kreis = CFrame.new(sin(w) * r, 0, (cos(w) - 1) * r * 0.6)
			b.kreisG = -w * (1 - rampe(z, 0.92, 1)) - pi / 2 * (1 - rampe(z, 0.75, 1))
			roll, nick = 0.45 * (1 - rampe(z, 0.7, 1)), -0.15
			if not b.ruft then
				b.ruft = true
				b:klang("drachenruf", 1.3, 0.8)
			end
		elseif k < 0.62 then
			hoehe, yf = b.hochZiel, 3.4
			b.kreis, b.kreisG = nil, nil
		else
			local z = rampe(k, 0.66, 0.76) * (1 - rampe(k, 0.92, 1))
			falte, weit, nick, halsU, halsO, kiefer, kopfX = 1 - z, 0.14, 0.14 * z, 0.05 * z, 0, 0.9 * z, 0.2 * z
			schlag = 2.2
			if not b.hallo then
				b.hallo = true
				FX.einschlag(b.fuss.Position, 13, 1)
				b:klang("einschlag", 1.1, 0.8)
				b:klang("drachenruf", 1.4)
			end
			if k < 0.68 then geduckt = 1 end
		end
	else
		b.kreis, b.kreisG = nil, nil
	end
	if b.tot then
		-- bäumt sich ein letztes Mal auf, das Feuer erlischt Glied für Glied, dann sinkt der Hals und alles fällt der Länge nach auseinander
		tot = t - b.tot.seit
		local fall = rampe(tot, 0.7, 1.5)
		halsU, halsO, kopfX, kiefer = 0.12 * (1 - fall) - 0.17 * fall, 0.05 * (1 - fall) - 0.02 * fall, 0.3 * (1 - fall), 0.8 * (1 - fall) + 0.2
		falte, weit, geduckt, roll, hoehe = 1 - (1 - fall) * rampe(tot, 0, 0.3), 0.1, 2.2 * fall, 0.1 * fall, b.plan.hoehe
		glut = 7 * (1 - klemm(tot / 1.2, 0, 1))
		if tot < 0.8 then FX.strahl((b:ort("kopf") * CFrame.new(0, -0.3, -3.4)).Position, (b:ort("kopf") :: CFrame).LookVector + HOCH * 0.3, 12, dt, 40 * (0.8 - tot), 0.2) end
		if tot > 1.45 and not b.tot.auf then
			b.tot.auf = true
			FX.einschlag(b.fuss.Position, 12, 1)
			b:klang("einschlag", 1, 0.7)
		end
		if tot > 2.1 and not b.tot.zerfall then
			b.tot.zerfall = true
			b.totSek = 3.9
			-- vom Kopf bis zur Schwanzspitze, nicht alles auf einmal
			local l = { "kopf", "kiefer", "hals5", "hals3", "hals1", "fluegelL", "fluegelR", "elleL", "elleR", "beinVL", "beinVR", "koerper", "huefte", "beinHL", "beinHR", "schwanz2", "schwanz4", "schwanz6", "klinge" }
			b.tot.liste = l
		end
		if b.tot.liste then
			local n = math.floor((tot - 2.1) / 0.035)
			while (b.tot.n or 0) < min(n, #b.tot.liste) do
				b.tot.n = (b.tot.n or 0) + 1
				H.zerfall(b, { b.tot.liste[b.tot.n] }, 5, 9)
				if b.tot.n % 4 == 0 then b:klang("pling", 1.6, zufall(0.35, 0.6)) end
			end
		end
		b.weg = rampe(tot, 3.2, 3.8)
	end
	-- ---- Grundbewegung ----
	local h = b:feder("hoehe", hoehe, yf, 0.8)
	local luft = max(klemm((h - 5.2) / 1.6, 0, 1), if b.flug and b.flug > 0.05 then 1 else 0)
	if luft > 0.5 then falte = min(falte, if was == "landung" then falte else 0) end
	local gang = b:feder("gang", klemm(b.tempo / 9, 0, 1), 2, 1) * (1 - luft)
	local vor = b.schritt
	b.schritt += b.tempo * dt / 4.0 * pi * (1 - luft)
	local w = b.schritt
	if math.floor(vor / pi + 0.5) ~= math.floor(w / pi + 0.5) and gang > 0.25 then
		b:stoss("sack", -2.6 * gang)
		b:klang("tritt", 0.9, 0.9)
		FX.beben(b.fuss.Position, 0.22 * gang)
		FX.staub((b.fuss * CFrame.new(if sin(w) > 0 then 2 else -2, 0, -2)).Position, 2.6, 4)
	end
	local duck = b:feder("duck", geduckt, schnell, 0.6)
	local tief = duck * 1.05 -- so weit sinkt der Leib
	local lok = b.lokal or Vector3.zero
	local nickF = b:feder("nick", nick, 2.4, 0.55) + b:feder("zuck", 0, 4, 0.4) * 0.02
	local rollF = b:feder("roll", roll, 2, 0.55) + cos(w) * 0.05 * gang + klemm(b.wende, -2, 2) * 0.05 * luft
	b.fl = (b.fl or 0) + dt * b:feder("schl", schlag, 3, 1) * 2 * pi
	local fw = b:feder("weit", weit, 3, 0.8)
	local fluegel = sin(b.fl)
	if luft > 0.5 and b.flAlt and b.flAlt > 0 and fluegel <= 0 and fw > 0.3 then
		b:klang("fluegelschlag")
		if h < 13 then FX.staub(b.fuss.Position, 7, 5) end
	end
	b.flAlt = fluegel
	local basis = L(0, h - 4.2 - tief + b:feder("sack", 0, 2.6, 0.4) * 0.08 - fluegel * fw * 0.7 * luft + b:feder("hebt", hebt, 3, 0.6), sin(t * 0.9) * 0.2 * luft)
	if b.kreis then basis = b.kreis * basis * A(0, b.kreisG or 0, 0) end
	J.koerper = basis * A(nickF, sin(w) * 0.06 * gang, rollF)
	J.huefte = A(-0.02 * atem, -sin(w) * 0.13 * gang + b:feder("huY", schwY * 0.9, 3, 0.6), cos(w) * -0.05 * gang)
	-- Hals: Blick zum Spieler, verteilt auf alle Glieder; jedes folgt etwas später
	local schwenk = if halsY ~= nil then halsY else b.blickY * 0.85
	for i = 1, HALS do
		local halb = if i <= 3 then b:feder("halsU", halsU, schnell, 0.55) else b:feder("halsO", halsO, schnell, 0.5)
		if i ~= 1 and i ~= 4 then halb = if i <= 3 then b.federn.halsU.x else b.federn.halsO.x end
		local y = b:feder("hy" .. i, schwenk / HALS, if art == "schlag" and halsY then 9 else 2.6 - i * 0.12, 0.7)
		J["hals" .. i] = A(halb - nickF * (if i <= 2 then 0.35 else 0.05) + sin(t * 1.6 - i * 0.5) * 0.018 + sin(w * 2 - i * 0.6) * 0.02 * gang, y + sin(t * 0.8 - i * 0.45) * 0.03 - sin(w - i * 0.4) * 0.03 * gang, 0)
		b.nur["k" .. i] = klemm(glut - i + 0.6, 0, 1)
	end
	J.kopf = A(b:feder("kopfX", kopfX, 3, 0.55) - duck * 0.05, 0, b:feder("kopfZ", kopfZ, 4, 0.6) + sin(t * 0.7) * 0.05)
	J.kiefer = A(-b:feder("kiefer", kiefer, 6, 0.55), 0, 0)
	-- Schwanz: läuft dem Weg nach. Beim Wenden bleibt er zurück, im Flug streckt er sich
	for i = 1, 8 do
		local folgt = klemm(-b.wende, -2.5, 2.5) * 0.09 + klemm(-lok.X, -12, 12) * 0.006
		local y = b:feder("wy" .. i, folgt + schwY, (2.3 - i * 0.14) * schwS, if schwS > 2 then 0.8 else 0.4)
		local x = b:feder("wx" .. i, schwX + nickF * 0.12 - (if luft > 0.5 then 0.05 else 0) + tief * (if i <= 2 then 0.09 else -0.03), 2.1 - i * 0.13, 0.4)
		J["schwanz" .. i] = A(-x + sin(t * 1.2 - i * 0.55) * 0.025, y + sin(t * 0.9 - i * 0.6) * 0.05 + sin(w - i * 0.5) * 0.05 * gang, 0)
	end
	J.klinge = A(0, 0, sin(t * 1.4) * 0.12)
	-- Beine: Kreuzgang; im Flug hängen sie nach hinten
	for _, v in { "V", "H" } do
		local z = if v == "V" then 1 else -1
		for _, n in { "L", "R" } do
			local x = if n == "L" then -1 else 1
			local q = w + (if (v == "V") == (n == "L") then 0 else pi)
			local haengt = b:feder("bh" .. v, luft, 3, 0.6)
			local schwung = sin(q) * 0.5 * gang - nickF * 0.8 * (1 - luft)
			local knie = (max(0, cos(q)) * 0.75 * gang + duck * 0.75) * z
			local bein = schwung - knie * 0.5
			bein = bein * (1 - haengt) + (-0.75 + 0.08 * sin(t * 2 + x)) * haengt
			knie = knie * (1 - haengt) + (if z > 0 then 0.5 else -0.35) * haengt
			J["bein" .. v .. n] = A(bein, 0, -0.1 * x * duck)
			J["knie" .. v .. n] = A(knie, 0, 0)
			J["fuss" .. v .. n] = A(-(bein + knie) * (1 - haengt) - nickF * (1 - luft) - 0.5 * haengt, 0, 0)
		end
	end
	-- Flügel: am Boden zusammengelegt wie ein Schirm; beim Abschlag gestreckt, beim Aufschlag geknickt
	local f = b:feder("falte", falte, 2.4, 0.65)
	for _, n in { "L", "R" } do
		local x = if n == "L" then -1 else 1
		local auf = fluegel * fw
		local knick = max(0, cos(b.fl)) * fw
		J["fluegel" .. n] = A(0.12 * cos(b.fl) * fw, -x * 0.62 * f, x * (0.86 * f + auf + 0.14 * (1 - f) + 0.03 * atem))
		J["elle" .. n] = A(0, -x * (0.5 * f + 0.25 * knick), x * (-0.95 * f - 0.6 * knick + auf * 0.4))
		for i = 1, 3 do J["finger" .. i .. n] = A(0, x * (i - 1) * 0.42 * f, x * (sin(b.fl - 0.7 - i * 0.25) * fw * 0.35 - 0.05 * f * i)) end
	end
	b.hoch = h - tief
	if not b.tot then
		b:schleife("boss_motor", 0.22 + 0.15 * luft, 0.55 + 0.3 * luft)
		if takt(b, "r", if b.phase >= 2 then 5 else 2) then FX.dampf((b:ort("kopf") * CFrame.new(if math.random() < 0.5 then -0.5 else 0.5, 0.4, -3.6)).Position, vorn + HOCH, 1, 1, rgb(110, 102, 98)) end
		if b.phase >= 2 and takt(b, "gl", 6) then FX.funken((b:ort("koerper") * CFrame.new(zufall(-2, 2), 1.5, zufall(-2, 2))).Position, HOCH, 2) end
	end
end

return R
