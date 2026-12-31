--!strict
-- Bewegung des Kettenwächters (Boss der Flucht). Aufbau und Vorzeichen wie in Bossregung1.luau: Zielwerte laufen durch Federn, b.J sagt, wie weit jedes Gelenk aus der Ruhe gedreht ist.
-- Vier Beine im Kreuzgang; sinkt oder kippt der Rumpf, gleichen die Hüften es aus, damit die Füße stehen bleiben. Anker und Kette stehen beim Wurf frei im Raum (b.W).
local FX = require(script.Parent.Bosseffekt)
local H = require(script.Parent.Bosshilfe)
local A, L, klemm, rampe, raus, zufall, tat, takt = H.A, H.L, H.klemm, H.rampe, H.raus, H.zufall, H.tat, H.takt
local sin, cos, max, min, pi = math.sin, math.cos, math.max, math.min, math.pi
local rgb = Color3.fromRGB
local HOCH = Vector3.yAxis
local LICHT = rgb(255, 236, 180)

local R = {} :: { [string]: (any, number) -> () }
local ALLE = { "koerper", "turm", "rohre", "lampe", "beinVL", "beinVR", "beinHL", "beinHR", "knieVL", "knieVR", "knieHL", "knieHR", "windeL", "windeR", "ankerL", "ankerR" }

R.waechter = function(b: any, dt: number)
	local J = b.J
	local t = b.jetzt
	local was, art, u, s = tat(b)
	local e = if b.akt then b.akt.e else nil
	local atem = sin(t * 1.3)
	local nick, roll, gier, hebt = 0, 0, 0, 0
	local rohr, turm, lampeY, lampeX = 0.12, 0, b.blickY * 0.5, 0
	local vornHoch = 0 -- Vorderbeine heben (Stampfer, Auftritt)
	local strahl, winde = 0, 0
	local schnell = 2.8
	local draussen: { [string]: boolean } = {}

	if was == "ankerwurf" and e and e.ziele then
		local ziele: { Vector3 } = e.ziele
		local seiten = if #ziele > 1 then { "L", "R" } else { "R" }
		if art == "warn" then
			local z = rampe(u, 0, 0.8)
			-- duckt sich nach hinten, die Trommeln laufen an
			hebt, nick, winde = -0.7 * z, 0.16 * z, -6 * u
			if b:einmal("holt") then b:klang("anlauf", 0.9, 0.8) end
			if takt(b, "f", 22 * u) then FX.funken(b:ort("windeR").Position, HOCH, 3) end
		elseif art == "schlag" or art == "luecke" then
			hebt, nick, schnell = -0.35, -0.1, 5
			if b:einmal("los") then
				b:klang("rasen", 0.9, 0.7)
				b:klang("schwung")
				b:stoss("nick", 1.6)
				FX.beben(b.fuss.Position, 0.5)
			end
			if art == "schlag" then
				local hin = u < 0.5
				local weit = if hin then u * 2 else 2 - u * 2
				winde = if hin then 26 else -20
				if not hin and b:einmal("fest") then
					b:klang("fest", 0.9, 1.1)
					for _, p in ziele do
						FX.einschlag(p, 5, 0.7)
						FX.funken(p + HOCH, HOCH, 16)
					end
				end
				for i, n in seiten do
					local ziel = ziele[i]
					draussen[n] = true
					local von = b:ort("winde" .. n).Position + b.fuss.LookVector * 2.4
					local boden: Vector3 = e.start or b.fuss.Position
					local flach = boden:Lerp(ziel, max(0.12, weit)) + Vector3.new(0, 1.1 + 0.9 * sin(weit * pi), 0)
					local dir = ziel - boden
					dir = if dir.Magnitude > 0.5 then dir.Unit else b.fuss.LookVector
					b.W["anker" .. n] = CFrame.lookAt(flach, flach + dir) * A(0, 0, if hin then t * 9 else sin(t * 24) * 0.12)
					-- sieben Glieder zwischen Winde und Anker; sie hängen in der Mitte ein wenig durch
					local ende = flach - dir * 1
					for k = 1, 7 do
						local q0, q1 = (k - 0.5) / 7.5, (k + 0.1) / 7.5
						local function auf(q: number): Vector3 return von:Lerp(ende, q) - Vector3.new(0, sin(q * pi) * 0.9 * (1 - weit * 0.6), 0) end
						b.W["glied" .. k .. n] = CFrame.lookAt(auf(q0), auf(q1)) * A(0, 0, k * 1.1)
					end
					if takt(b, "s" .. n, 34) then FX.staub(Vector3.new(flach.X, boden.Y, flach.Z), 2, 2) end
				end
			else
				local r = 1 - rampe(u, 0.3, 1)
				hebt, nick = -0.5 * r, 0.06 * r
				if b:einmal("zu") then b:klang("fest", 0.5, 1.3) end
			end
		end
	elseif was == "suchlicht" and e then
		local w = (e.winkel or 1.4) / 2
		local seite = e.seite or 1
		if art == "warn" then
			local z = rampe(u, 0, 0.6)
			lampeY, lampeX, hebt, turm = w * seite * z, 0.1 * z, 0.35 * z, -0.4 * seite * z
			strahl = if u > 0.55 then 0.18 + 0.12 * sin(t * 40) else 0
			if b:einmal("holt") then
				b:klang("licht", 0.6, 1.3)
				b:klang("holtaus", 0.5, 1.3)
			end
			FX.licht(1, b:ort("lampe").Position + b.fuss.LookVector * 3, LICHT, 1 + 3 * u, 0.2, 26)
		elseif art == "schlag" then
			lampeY, hebt, turm, schnell = -seite * (u * 2 - 1) * w, 0.35, -seite * (u * 2 - 1) * 0.3, 14
			strahl = 1
			if b:einmal("los") then b:klang("feuer", 0.8, 1.4) end
			local dir = (b.fuss.Rotation * A(0, lampeY, 0)).LookVector
			for _ = 1, 2 do
				local p = b.fuss.Position + dir * zufall(5, 24)
				FX.funken(p + HOCH * 0.3, HOCH, 1, LICHT)
			end
			if takt(b, "d", 26) then FX.dampf(b.fuss.Position + dir * zufall(8, 23), HOCH, 1, 1.8) end
			FX.licht(1, b.fuss.Position + dir * 14 + HOCH * 3, LICHT, 5, 0.2, 34)
		else
			local r = 1 - rampe(u, 0.2, 0.9)
			lampeY, lampeX, hebt = -0.4 * seite * r, -0.3 * r, -0.4 * r
		end
	elseif was == "flakhagel" and e then
		if art == "warn" then
			local z = rampe(u, 0, 0.8)
			rohr, hebt = 0.12 + 1.15 * z, -0.4 * z
			if b:einmal("holt") then b:klang("holtaus", 0.8, 1.2) end
		elseif art == "schlag" then
			rohr, hebt = 1.27, -0.4
			local nr = math.floor(s / 0.35)
			if nr < (e.zahl or 4) and b:einmal("w" .. nr) then
				b:stoss("hebt", -6)
				b:stoss("rueck", 9)
				b:klang("wurf", 0.8, 0.6)
				b:klang("klein", 0.7, 1.4)
				local seite = if nr % 2 == 0 then 0.7 else -0.7
				local muendung = b:ort("rohre") * CFrame.new(seite, 0, -4.1)
				for _ = 1, 4 do FX.flamme(muendung.Position, muendung.LookVector * zufall(9, 16), 0.25, 1.8) end
				FX.licht(2, muendung.Position, rgb(255, 180, 90), 4, 0.15, 26)
			end
		else
			rohr = 0.12 + 1.1 * (1 - rampe(u, 0.2, 1))
			if takt(b, "d", 9) then FX.dampf((b:ort("rohre") * CFrame.new(if math.random() < 0.5 then 0.7 else -0.7, 0, -4)).Position, HOCH, 1, 1.2) end
		end
	elseif was == "stampfer" and e then
		if art == "warn" then
			local z = rampe(u, 0, 0.75)
			hebt, nick, vornHoch = 0.75 * z, 0.34 * z, 0.8 * z
			if b:einmal("holt") then b:klang("holtaus", 1, 0.8) end
		else
			local r = if art == "luecke" then rampe(u, 0.4, 1) else 0
			hebt, nick, schnell = -1.1 * (1 - r), -0.08 * (1 - r), 6
			if b:einmal("los") then
				b:klang("einschlag")
				FX.einschlag(b.fuss.Position, if e.innen then 7 else 15, 1)
				FX.beben(b.fuss.Position, 0.8)
				for i = 0, 9 do
					local d = Vector3.new(cos(i * pi / 5), 0, sin(i * pi / 5))
					FX.staub(b.fuss.Position + d * (if e.innen then 4 else 11), 3, 2)
				end
			end
		end
	elseif was == "sprung" then
		if art == "warn" then
			if b.flug then
				hebt, nick, vornHoch, schnell = 0.5, 0.1, 0.4, 4
				if b:einmal("ab") then
					b:klang("absprung")
					FX.staub(b.akt.e.von, 9, 12)
				end
			else
				hebt, nick = -1.3, -0.12
				if b:einmal("holt") then b:klang("holtaus", 1, 0.9) end
			end
		else
			local r = 1 - rampe(u, 0.4, 1)
			hebt, schnell = -1.2 * r, if s < 0.4 then 7 else 2.6
			if b:einmal("auf") then
				b:stoss("hebt", -11)
				FX.einschlag(b.akt.e.nach, 11, 1)
				b:klang("einschlag")
			end
		end
	elseif was == "umbau" then
		hebt, nick, rohr = if u < 0.35 then -1.1 else 0.6, 0.26 * rampe(u, 0.35, 0.55), 0.12 + 0.8 * rampe(u, 0.3, 0.6)
		roll = sin(t * 34) * 0.02 * (1 - u)
		strahl = if u > 0.5 then 0.25 * (1 - u) * 2 else 0
		if b:einmal("umbau") then b:klang("umbau") end
		if u > 0.35 and b:einmal("dampf") then
			for i = 0, 7 do
				local d = Vector3.new(cos(i * pi / 4), 0.4, sin(i * pi / 4))
				FX.dampf(b:ort("koerper").Position + d * 3, d, 2, 2.6)
			end
			FX.licht(2, b:ort("koerper").Position, rgb(255, 130, 60), 4, 0.8, 34)
		end
	end
	local y, tot = 0, nil
	if b.kommt then
		-- klettert aus dem Boden, richtet sich auf, der Scheinwerfer geht an und sucht einmal von links nach rechts
		local k = b.kommt
		y = -12 * (1 - raus(klemm(k / 0.45, 0, 1)))
		if k < 0.45 then
			vornHoch = 0.7
			if takt(b, "s", 16) then FX.staub(b.fuss.Position + Vector3.new(zufall(-3, 3), 0, zufall(-3, 3)), 5, 3) end
			FX.beben(b.fuss.Position, 0.35)
		else
			hebt, nick, vornHoch = 0.5, 0.2, 0.5 * (1 - rampe(k, 0.75, 0.9))
			lampeY = 0.9 * sin((k - 0.45) / 0.55 * 2 * pi)
			strahl = 0.6 * rampe(k, 0.5, 0.56) * (1 - rampe(k, 0.92, 1))
			if not b.hallo then
				b.hallo = true
				b:klang("licht", 0.9, 1.2)
				b:klang("einschlag", 0.6)
			end
		end
	end
	if b.tot then
		-- die Beine knicken nacheinander ein, das Licht flackert, dann zerreißt es ihn
		tot = t - b.tot.seit
		local k = tot :: number
		hebt, roll, nick = -1.6 * rampe(k, 0.2, 1.3), 0.32 * rampe(k, 0.3, 1.1), -0.14 * rampe(k, 0.7, 1.4)
		rohr, strahl = -0.25, if k < 1.4 and sin(k * 31) > 0.2 then 0.5 else 0
		lampeY = 0.5 * sin(k * 5)
		if takt(b, "f", 18) then FX.funken(b:ort("turm").Position, HOCH, 5) end
		if k > 1.7 and not b.tot.zerfall then
			b.tot.zerfall = true
			b.totSek = 3.6
			H.zerfall(b, ALLE, 13, 17)
			FX.einschlag(b.fuss.Position, 13, 1)
			b:klang("feuer", 1.1, 0.8)
			for i = 0, 15 do FX.flamme(b.fuss.Position + HOCH * 4, Vector3.new(cos(i * 1.1) * zufall(9, 18), zufall(4, 20), sin(i * 1.1) * zufall(9, 18)), 0.6, 4) end
			FX.licht(2, b.fuss.Position + HOCH * 5, rgb(255, 150, 60), 5, 0.6, 44)
		end
		b.weg = rampe(k, 2.9, 3.5)
	end

	-- ---- Gang ----
	local gang = b:feder("gang", klemm(b.tempo / 7, 0, 1), 2, 1)
	local vor = b.schritt
	b.schritt += b.tempo * dt / 3.6 * pi
	local w = b.schritt
	if math.floor(vor / pi + 0.5) ~= math.floor(w / pi + 0.5) and gang > 0.25 then
		b:stoss("sack", -3 * gang)
		b:klang("tritt", 0.9, 1.05)
		FX.beben(b.fuss.Position, 0.2 * gang)
		FX.staub((b.fuss * CFrame.new(if sin(w) > 0 then 3.8 else -3.8, 0, -2.8)).Position, 2.2, 3)
	end
	local hoch = b:feder("hebt", hebt, schnell, 0.5) + b:feder("sack", 0, 2.8, 0.4) * 0.07
	local nickF = b:feder("nick", nick, schnell, 0.5) + b:feder("zuck", 0, 5, 0.4) * 0.03 + atem * 0.01
	local rollF = b:feder("roll", roll, 2.4, 0.6) + sin(w) * 0.03 * gang
	local gierF = b:feder("gier", gier, schnell, 0.6) + sin(w) * 0.05 * gang
	J.koerper = L(0, hoch + y, 0) * A(nickF, gierF, rollF)
	local heb = b:feder("vorn", vornHoch, schnell, 0.6)
	for _, v in { "V", "H" } do
		for _, n in { "L", "R" } do
			local x = if n == "L" then -1 else 1
			local z = if v == "V" then -1 else 1
			local q = w + (if (v == "V") == (n == "L") then 0 else pi)
			local auf = max(0, cos(q)) * 0.4 * gang + (if v == "V" then heb else 0)
			-- so viel muss die Hüfte ausgleichen: Rumpf höher oder nach vorn gekippt, Fuß bleibt unten (rund 1,9 Studs Hebel)
			local fehlt = if y < -0.1 or b.flug then 0 else -(hoch - z * 2.0 * nickF + x * 2.3 * rollF) / 1.9
			local w1 = klemm(fehlt * 0.8 + auf, -0.9, 1.1)
			local schwung = -sin(q) * 0.3 * gang * x
			J["bein" .. v .. n] = A(-nickF, schwung, w1 * x - rollF)
			J["knie" .. v .. n] = A(0, 0, -(w1 + auf * 0.5) * x)
			J["fuss" .. v .. n] = A(0, 0, auf * 0.4 * x)
		end
	end
	-- ---- Turm, Lampe, Winden, Anker ----
	local rueck = b:feder("rueck", 0, 5, 0.45)
	J.turm = A(0, b:feder("turm", turm + b.blickY * 0.7, 2.6, 0.8), 0)
	J.rohre = A(b:feder("rohr", rohr, 3, 0.7), 0, 0) * L(0, 0, klemm(rueck, -0.2, 0.7))
	J.lampe = A(b:feder("lampeX", lampeX, 3, 0.7) - nickF * 0.7, if was == "suchlicht" and art == "schlag" then lampeY - gierF else b:feder("lampeY", lampeY, max(3, schnell), 0.8), 0)
	b.trommel = (b.trommel or 0) + winde * dt
	for _, n in { "L", "R" } do
		local x = if n == "L" then -1 else 1
		J["winde" .. n] = A(b.trommel, 0, 0)
		J["anker" .. n] = A(0.35 + 0.1 * sin(t * 2.2 + x) + 0.12 * sin(w) * gang, 0.15 * x, 0.1 * sin(t * 1.7) * x)
		b.nur["kette" .. n] = if draussen[n] then 1 else 0
	end
	b.nur.strahl = b:feder("strahl", if tot and tot > 1.6 then 0 else strahl, 9, 1)
	b.hoch = 4.6 + min(0.8, hoch)
end

return R
