--!strict
-- Bewegung des Haldentitanen. Er hat keine Beine: Er zieht sich mit den Fäusten voran, gräbt sich ein und taucht woanders wieder auf. Aufbau wie in Bossregung1.luau.
-- Seine sechs Arme hängen an eigenen Gelenken; ist einer ab (b.armAb), fliegt das Gelenk davon (b:los) und alles andere rechnet ohne ihn weiter.
local FX = require(script.Parent.Bosseffekt)
local H = require(script.Parent.Bosshilfe)
local A, L, klemm, rampe, raus, zufall, tat, takt = H.A, H.L, H.klemm, H.rampe, H.raus, H.zufall, H.tat, H.takt
local sin, cos, max, min, pi = math.sin, math.cos, math.max, math.min, math.pi
local rgb = Color3.fromRGB
local HOCH = Vector3.yAxis
local LILA = rgb(196, 130, 255)

local R = {} :: { [string]: (any, number) -> () }
-- Dreht ein Gelenk so, dass sein Stück „ruhe“ (Richtung im Bauplan) von ort nach ziel zeigt
local function zielen(ort: Vector3, ziel: Vector3, ruhe: Vector3): CFrame
	return CFrame.lookAt(ort, ziel) * CFrame.lookAt(Vector3.zero, ruhe):Inverse()
end

R.titan = function(b: any, dt: number)
	local J = b.J
	local t = b.jetzt
	local was, art, u, s = tat(b)
	local e = if b.akt then b.akt.e else nil
	local atem = sin(t * 0.9)
	local nick, roll, gier, hebt = 0, 0, 0, 0
	local kopfX, kopfY, kiefer = 0, 0, 0.06
	local faust: { [string]: { number } } = {} -- je Seite: vor, seit, unten (Faust: tiefer)
	for _, n in { "L", "R" } do faust[n] = { 0.1, 0.1, 0 } end
	local saegeV, saegeS, rohrY, rohrX = 0, 0, 0, 0
	local schnell = 1.7
	local blatt = 5
	local licht, funken = 0, 0
	local boden = b.fuss.Position
	local drei = b.phase3 or 0
	local function da(n: string): boolean return b.armAb[n] == nil end
	local ausgefahren: { [string]: boolean } = {}
	local function beide(v: number, seit: number, tief: number)
		faust.L, faust.R = { v, seit, tief }, { v, seit, tief }
	end

	if was == "saegearm" and e and e.arme then
		if art == "warn" then
			local z = rampe(u, 0, 0.75)
			-- zieht die Säge weit zurück, das Blatt läuft hoch
			saegeV, saegeS, nick, blatt = -0.9 * z, 0.5 * z, 0.08 * z, 5 + 34 * u
			for _, a in e.arme do gier += (if a.arm == "saegeL" then -0.32 else 0.32) * z end
			if #e.arme > 1 then gier, nick = 0, 0.16 * z end
			if b:einmal("holt") then
				b:klang("anlauf", 1.1, 0.7)
				b:klang("holtaus", 1, 0.6)
			end
			if takt(b, "f", 24 * u) then FX.funken(b:ort((e.arme[1] :: any).arm == "saegeL" and "saegeBL" or "saegeBR").Position, HOCH, 4) end
		else
			nick, blatt, schnell = -0.16, 34, 4
			if #e.arme == 1 then gier = if e.arme[1].arm == "saegeL" then 0.24 else -0.24 end
			if art == "schlag" and b:einmal("los") then
				b:klang("rasen", 1, 0.75)
				FX.beben(boden, 0.6)
			end
			local zur = if art == "luecke" then rampe(u, 0.846, 1) else 0
			if art == "luecke" then
				blatt = 6 + 14 * max(0, sin(s * 5)) ^ 2
				nick = -0.12 * (1 - zur)
				if b:einmal("fest") then
					for _, a in e.arme do
						FX.einschlag(a.nach, 6, 0.9)
						FX.funken(a.nach + HOCH, HOCH, 22)
					end
					b:klang("fest", 1, 0.8)
				end
			end
			for _, a in e.arme do
				if not da(a.arm) then continue end
				local n = if a.arm == "saegeL" then "L" else "R"
				local x = if n == "L" then -1 else 1
				ausgefahren[n] = true
				local dir = (a.nach - a.pos)
				dir = if dir.Magnitude > 0.5 then dir.Unit else b.fuss.LookVector
				local schulter = (b:ort("rumpf") * CFrame.new(3.0 * x, 0.4, -0.8)).Position
				local voll = (a.nach - a.pos).Magnitude
				local weit = max(5, if art == "schlag" then voll * u else voll * (1 - zur))
				local spitze = a.pos + dir * weit + Vector3.new(0, 1.95 + 2.2 * zur, 0)
				local knick = schulter + ((a.pos + dir * 7 + Vector3.new(0, 3.4, 0)) - schulter).Unit * 3.1
				b.W["saege" .. n] = zielen(schulter, knick, Vector3.new(2.9 * x, -0.9, -0.6))
				local lage = CFrame.lookAt(knick, spitze)
				b.W["saegeU" .. n] = lage
				local zitter = if art == "luecke" then sin(t * 44) * 0.05 * max(0, sin(s * 5)) else 0
				b.W["saegeB" .. n] = CFrame.lookAt(spitze, spitze + dir) * CFrame.new(zitter, 0, 0.9)
				-- der Mast: fünf Glieder, dicht an dicht zwischen Ellbogen und Blatt
				local frei = max(0, (spitze - knick).Magnitude - 0.8)
				for i = 1, 5 do
					local m = min(frei - 4.2, 2.6 + (i - 1) * max(0.1, (frei - 8.4) / 4))
					b.W["mast" .. i .. n] = lage * CFrame.new(0, 0, -max(1.4, m)) * (if frei < 5 then CFrame.new(0, -60, 0) else CFrame.new())
				end
				b.nur["mast" .. n] = if frei < 5 then 0 else 1
				if (art == "schlag" or sin(s * 5) > 0.5) and takt(b, "f" .. n, 34) then FX.funken(spitze - Vector3.new(0, 1.6, 0), HOCH - dir, 6) end
				if art == "schlag" and takt(b, "g" .. n, 20) then FX.staub(Vector3.new(spitze.X, boden.Y, spitze.Z), 3, 3) end
			end
		end
	elseif was == "faustregen" and e then
		local z = if art == "warn" then rampe(u, 0, 0.8) elseif art == "schlag" then 1 else 1 - rampe(u, 0.1, 0.5)
		beide(2.3 * z, 0.35 * z, -0.6 * z)
		nick, kopfX, kiefer, funken = 0.16 * z, 0.3 * z, 0.35 * z, z
		if b:einmal("holt") then
			b:klang("ziehen", 1.2, 0.7)
			b:klang("erde", 0.7)
		end
		if art == "schlag" then
			nick += sin(t * 5) * 0.03
			local nr = math.floor(s / 0.4)
			if nr < (e.zahl or 6) and b:einmal("w" .. nr) then
				b:stoss("nick", -1.2)
				b:klang("schwung", 0.6, 0.7)
			end
		elseif art == "luecke" then
			nick, kopfX = -0.2 * (1 - rampe(u, 0.7, 1)), -0.15
		end
		FX.licht(1, boden + HOCH * 16, rgb(150, 190, 255), 2.4 * z, 0.2, 30)
	elseif was == "rohrfeuer" and e then
		local mitte = e.mitte == true
		rohrY = if mitte or #(e.rohre or {}) < 2 then 0 else 0.62 -- nach außen
		if art == "warn" then
			local z = rampe(u, 0, 0.7)
			nick, rohrX, kopfX, hebt = 0.12 * z, -0.2 * z, 0.1 * z, 0.3 * z
			beide(0.35, 0.3 * z, 0.4 * z)
			if b:einmal("holt") then b:klang(if mitte then "holtaus" else "atemzug", 1.2, 0.7) end
			for _, r in e.rohre or {} do
				if da(r) and takt(b, r, 18 * u) then FX.funken((b:ort(if r == "rohrL" then "rohrUL" else "rohrUR") * CFrame.new(0, 0, -3)).Position, HOCH, 3) end
			end
		elseif art == "schlag" then
			nick, rohrX, schnell = -0.12, -0.34, 4
			beide(0.6, 0.5, 0.6)
			if b:einmal("los") then
				b:klang("feuer", 1.3, 0.8)
				FX.beben(boden, 0.6)
			end
			for _, r in e.rohre or {} do
				if not da(r) then continue end
				local m = b:ort(if r == "rohrL" then "rohrUL" else "rohrUR") * CFrame.new(0, 0, -3)
				local y0 = if mitte or #e.rohre < 2 then 0 elseif r == "rohrL" then 0.62 else -0.62
				for _ = 1, 2 do
					local y = y0 + zufall(-0.36, 0.36)
					local ziel = boden + (b.fuss.Rotation * A(0, y, 0)).LookVector * 27 + HOCH
					local v = ziel - m.Position
					FX.strahl(m.Position, v.Unit, v.Magnitude, dt, 34, 0.05)
				end
				FX.licht(2, m.Position + m.LookVector * 8, rgb(255, 150, 60), 4, 0.25, 40)
			end
		else
			nick, kopfX = -0.14 * (1 - u), -0.1
		end
	elseif was == "haldenbeben" and e then
		local hat = da("faustL") or da("faustR")
		if art == "warn" then
			local z = rampe(u, 0, 0.7) * (1 - rampe(u, 0.93, 1))
			beide(2.5 * z, 0.25 * z, -0.4 * z)
			hebt, nick, kopfX, schnell = (if hat then 0.5 else 1.8) * z, 0.24 * z, 0.2 * z, if u > 0.93 then 7 else 2.2
			if b:einmal("holt") then b:klang("holtaus", 1.2, 0.55) end
		else
			local r = if art == "luecke" then 1 - rampe(u, 0.5, 1) else 1
			beide(0.75 * r, 0.1, 1.9 * r)
			hebt, nick, kopfX, schnell = -0.7 * r, -0.36 * r, -0.2 * r, if s < 0.4 then 7 else 2
			-- jeder Ring kommt mit einem eigenen Schlag, von innen nach außen
			local vorbei = if art == "luecke" then 3 else math.floor(s / 0.69) + 1
			for i = 1, 3 do
				if i <= vorbei and b:einmal("ring" .. i) then
					local weit = (if e.weit == 2 then 15 else 10) + (i - 1) * 10
					b:klang(if i == 1 then "einschlag" else "erde", 1.1, 1 - i * 0.06)
					FX.beben(boden, 0.9)
					for k = 0, 9 do
						local w = k * pi / 5 + i
						FX.staub(boden + Vector3.new(sin(w) * weit, 0, cos(w) * weit), 5, 2)
					end
					FX.einschlag(boden, weit, 0.7)
				end
			end
		end
	elseif was == "weckruf" then
		local z = if art == "warn" then rampe(u, 0, 0.5) else 1 - rampe(u, 0.35, 0.8)
		beide(0.9 * z, 1.15 * z, -0.3 * z)
		nick, kopfX, kiefer, saegeS = 0.2 * z, 0.45 * z, 0.75 * z, 0.5 * z
		kopfY = sin(t * 3) * 0.15 * z
		if b:einmal("ruf") then b:klang("titanruf", 1.2) end
		FX.beben(boden, 0.3 * z)
		if takt(b, "s", 20) then
			local w = math.random() * 2 * pi
			FX.staub(boden + Vector3.new(sin(w) * 9, 0, cos(w) * 9), 3, 2)
		end
	elseif was == "kernlicht" and e then
		-- reißt die Brust auf: Das Licht bricht im Takt durch jedes zweite Achtel
		local je = e.je or 1.7
		local nr = if art == "warn" then 0 else math.floor(s / je) -- Schläge bisher, minus eins
		local seit = if art == "warn" then -1 else s - nr * je
		if art == "luecke" then
			local r = 1 - rampe(u, 0.7, 1)
			nick, kopfX, hebt, kiefer = -0.3 * r, -0.3 * r, -0.5 * r, 0.3
			beide(0.5 * r, 0.1, 1.2 * r)
			if s < 0.05 then licht = 1 end
		else
			local laed = if art == "warn" then u else klemm(seit / je, 0, 1)
			beide(0.4, 1.3, -0.2)
			nick, kopfX, saegeS, kiefer = 0.24 - 0.08 * laed, 0.4, 0.7, 0.5
			if b:einmal("holt") then b:klang("licht", 0.7, 0.6) end
			if art == "schlag" and nr < (e.zahl or 4) then
				if b:einmal("l" .. nr) then
					b:klang("licht", 1.2)
					FX.beben(boden, 0.7)
					FX.licht(2, boden + HOCH * 8, LILA, 6, 0.5, 60)
					b.hell = 1
				end
				licht = 1 - rampe(seit, 0.22, 0.42)
				local herz = boden + HOCH * 5
				for i = 1, 4 do
					local w = (e.w0 or 0) + ((i - 1) * 2 + (nr + 1) % 2) * pi / 4 + (seit / 0.42 - 0.5) * 0.5
					local dir = Vector3.new(-sin(w), 0, cos(w)) -- wie „drehen“ auf dem Server
					b.W["strahl" .. i] = CFrame.lookAt(herz, herz + dir * 34 - HOCH * 4)
				end
			end
			FX.licht(1, boden + HOCH * 8 + b.fuss.LookVector * 5, LILA, 1 + 3 * laed, 0.2, 40)
		end
	elseif was == "armab" and e then
		-- Er wankt zur verlorenen Seite, brüllt und bleibt lange offen stehen
		local x = if string.sub(e.arm or "", -1) == "L" then 1 else -1
		if art == "luecke" then
			local r = 1 - rampe(u, 0.8, 1)
			nick, roll, kopfX, kiefer, hebt, gier = -0.26 * r, 0.12 * x * r + 0.03 * sin(s * 2.4), -0.25 * r, 0.35 + 0.1 * sin(s * 4), -0.5 * r, 0.14 * x * r
			beide(0.3, 0.05, 1.1 * r)
		else
			nick, roll, gier, kopfX, kiefer, schnell = 0.2, 0.3 * x, 0.35 * x, 0.5, 0.9, 5
			if b:einmal("ruf") then b:klang("titanruf", 1.1, 1.25) end
		end
	elseif was == "umbau" then
		local ziel = b.phase
		if ziel == 2 then
			-- schüttelt den Panzer ab, Brocken heben sich aus der Halde
			nick, kopfX, kiefer = 0.22 * sin(u * pi), 0.4 * sin(u * pi), 0.8 * sin(u * pi)
			beide(1.8 * sin(u * pi), 1.0 * sin(u * pi), -0.3)
			roll = sin(t * 17) * 0.04 * (1 - u)
			if b:einmal("umbau") then
				b:klang("umbau", 1.2, 0.75)
				b:klang("erde")
			end
		else
			-- greift sich an die Brust und reißt die Platten heraus: Der Kern liegt von jetzt an offen
			local reisst = u > 0.45
			nick, kopfX, kiefer, schnell = if reisst then 0.34 else -0.34, if reisst then 0.5 else -0.3, if reisst then 0.95 else 0.1, if reisst then 5 else 2
			if reisst then beide(0.5, 1.5, -0.2) else beide(1.1, -0.7, 0.4) end
			if b:einmal("holt") then b:klang("ziehen", 1.2, 0.5) end
			if reisst and b:einmal("riss") then
				b:klang("umbau", 1.2, 0.65)
				b:klang("licht", 1.2, 0.8)
				local v, q = b.fuss.LookVector, b.fuss.RightVector
				b:los("brustL", v * 16 - q * 9 + HOCH * 12, Vector3.new(3, 4, 5), 0.5)
				b:los("brustR", v * 16 + q * 9 + HOCH * 12, Vector3.new(3, -4, -5), 0.5)
				b.armAb.brust = t
				FX.beben(boden, 0.8)
				b.hell = 1
			end
			FX.licht(2, boden + HOCH * 8 + b.fuss.LookVector * 5, LILA, 5 * sin(u * pi), 0.2, 50)
		end
		FX.beben(boden, 0.3)
	elseif was == "sprung" and e then
		if art == "warn" then
			local g = b.grab or 0
			beide(2.4 * g, 0.4, -0.6 * g)
			if s < 1.05 then
				if b:einmal("ab") then b:klang("erde", 1.1) end
				if takt(b, "s", 34) then
					local w = math.random() * 2 * pi
					FX.staub(boden + Vector3.new(sin(w) * 5.5, 0, cos(w) * 5.5), 4, 3)
				end
			else
				if b:einmal("auf") then b:klang("erde", 1.2, 1.2) end
				if takt(b, "s", 40) then
					local w = math.random() * 2 * pi
					FX.staub(e.nach + Vector3.new(sin(w) * 6, 0, cos(w) * 6), 5, 3)
				end
			end
			FX.beben(boden, 0.45)
		else
			local r = 1 - rampe(u, 0.4, 1)
			beide(0.7 * r, 0.1, 1.7 * r)
			nick, hebt, kiefer, schnell = -0.28 * r, -0.4 * r, 0.6 * r, if s < 0.4 then 6 else 2
			if b:einmal("da") then
				FX.einschlag(e.nach, 13, 1)
				b:klang("einschlag", 1.2, 0.75)
				b:klang("titanruf", 0.7)
			end
		end
	end

	local y, tot = 0, nil
	if b.grab then y = -21 * raus(klemm(b.grab, 0, 1)) end
	if b.kommt then
		-- Der Boden bebt, zwei Fäuste brechen durch und ziehen den Rest hinterher. Zuletzt geht das Licht in den Augen an
		local k = b.kommt
		y = -21 + 8 * rampe(k, 0.12, 0.24) + 13 * rampe(k, 0.36, 0.7)
		if k < 0.36 then beide(2.6, 0.5, -0.6) elseif k < 0.7 then beide(0.9, 0.2, 1.6) else beide(1.0, 1.2, -0.2) end
		schnell = 3
		nick = if k < 0.7 then -0.25 else 0.24
		FX.beben(boden, 0.3 + 0.3 * k)
		if k < 0.7 and takt(b, "s", 34) then
			local w = math.random() * 2 * pi
			FX.staub(boden + Vector3.new(sin(w) * 6, 0, cos(w) * 6), 5, 3)
		end
		if k > 0.12 and not b.durch then
			b.durch = true
			FX.einschlag(boden, 11, 1)
			b:klang("erde", 1.2)
		end
		if k > 0.72 then
			kopfX, kiefer, saegeS = 0.45, 0.9, 0.6
			if not b.hallo then
				b.hallo = true
				b:klang("titanruf", 1.4)
				FX.licht(2, boden + HOCH * 14, LILA, 5, 1, 60)
			end
		end
	end
	if b.armNeu then
		local n = b.armNeu
		b.armNeu = nil
		local x = if string.sub(n, -1) == "L" then -1 else 1
		b:los(n, b.fuss.RightVector * 13 * x + Vector3.new(0, 13, 0) + b.fuss.LookVector * zufall(-3, 5), Vector3.new(zufall(-3, 3), 2, -4 * x), 1.2)
		local ort = b:ort(n).Position
		FX.funken(ort, b.fuss.RightVector * x + HOCH * 0.5, 34)
		FX.dampf(ort, HOCH, 6, 3, rgb(96, 88, 88))
		FX.licht(2, ort, rgb(255, 190, 110), 5, 0.4, 36)
		FX.beben(boden, 0.8)
		b:klang("armab", 1.3)
	end
	if b.tot then
		-- Arm um Arm fällt, der Kern flackert ruhig aus, der Kopf sinkt; zum Schluss bricht das Licht aus und die ganze Halde fällt in sich zusammen
		tot = t - b.tot.seit
		local z = rampe(tot, 0.3, 2.2)
		nick, roll, kopfX, kiefer, hebt = 0.18 * (1 - z) - 0.34 * z, 0.1 * sin(tot * 1.6), 0.4 * (1 - z) - 0.5 * z, 0.7, -1.2 * z
		beide(0.5, 0.6 * (1 - z), 1.4 * z)
		local i = 0
		for _, n in { "rohrL", "saegeR", "faustL", "rohrR", "saegeL", "faustR" } do
			if da(n) then
				i += 1
				if tot > 0.25 + i * 0.27 and not b.tot[n] then
					b.tot[n] = true
					local x = if string.sub(n, -1) == "L" then -1 else 1
					b:los(n, b.fuss.RightVector * 6 * x + HOCH * 5, Vector3.new(zufall(-2, 2), 1, -2 * x), 1.1)
					FX.funken(b:ort(n).Position, HOCH, 16)
					b:klang("armab", 0.6, zufall(0.9, 1.2))
				end
			end
		end
		if tot > 2.3 and not b.tot.licht then
			b.tot.licht = true
			b:klang("licht", 1.4, 0.7)
			FX.licht(2, boden + HOCH * 8, LILA, 8, 1, 60)
			b.hell = 1
		end
		if tot > 2.3 and tot < 2.9 then
			licht = sin((tot - 2.3) / 0.6 * pi)
			for k = 1, 4 do
				local w = k * pi / 2 + tot * 1.5
				b.W["strahl" .. k] = CFrame.lookAt(boden + HOCH * 7, boden + HOCH * 13 + Vector3.new(sin(w), 0, cos(w)) * 20)
			end
		end
		if tot > 2.8 and not b.tot.zerfall then
			b.tot.zerfall = true
			b.totSek = 4.9
			H.zerfall(b, { "krone", "kopf", "hals", "rumpf", "brustL", "brustR", "leib", "halde", "brocken1", "brocken2", "brocken3", "brocken4", "brocken5", "brocken6" }, 9, 13)
			FX.einschlag(boden, 18, 1)
			b:klang("einschlag", 1.4, 0.6)
			b:klang("erde", 1.4, 0.8)
			for k = 0, 9 do FX.staub(boden + Vector3.new(sin(k * 0.63) * 8, 0, cos(k * 0.63) * 8), 7, 3) end
		end
		b.weg = rampe(tot, 4.1, 4.8)
	end

	-- ---- Fortbewegung: Faust setzen, Körper nachziehen ----
	local gang = b:feder("gang", klemm(b.tempo / 4, 0, 1), 1.6, 1)
	local vorher = b.schritt
	b.schritt += b.tempo * dt / 5 * pi
	local w = b.schritt
	if math.floor(vorher / pi) ~= math.floor(w / pi) and gang > 0.25 then
		local x = if math.floor(w / pi) % 2 == 0 then 1 else -1
		b:stoss("sack", -3 * gang)
		b:klang("tritt", 1.2, 0.7)
		b:klang("erde", 0.35, 1.3)
		FX.beben(boden, 0.4 * gang)
		FX.staub((b.fuss * CFrame.new(5.5 * x, 0, -4)).Position, 4, 6)
	end
	if gang > 0.2 and takt(b, "gs", 8) then FX.staub((b.fuss * CFrame.new(zufall(-5, 5), 0, zufall(-1, 5))).Position, 3.4, 2) end
	local sack = b:feder("sack", 0, 2, 0.4) * 0.09
	local zuck = b:feder("zuck", 0, 3.5, 0.4)
	local hoch = b:feder("hebt", hebt, schnell, 0.55) + sack
	J.halde = L(0, y + min(0, hoch) * 0.25, 0) * A(sin(w * 2) * 0.03 * gang, sin(w) * 0.05 * gang, sin(w) * 0.04 * gang)
	J.leib = L(0, y + hoch * 0.6, 0) * A(-0.05 * gang, sin(w) * 0.12 * gang, sin(t * 0.7) * 0.02)
	J.rumpf = L(0, hoch * 0.4 + atem * 0.05, 0) * A(b:feder("nick", nick, schnell, 0.5) - 0.12 * gang + sin(w * 2) * 0.05 * gang + zuck * 0.02 + atem * 0.015, b:feder("gier", gier, schnell, 0.6) - sin(w) * 0.2 * gang + b.blickY * 0.2, b:feder("roll", roll, 1.6, 0.5) + cos(w) * 0.05 * gang)
	J.hals = A(0, b.blickY * 0.35, 0)
	J.kopf = A(b:feder("kopfX", kopfX, 2, 0.5) + zuck * 0.03, b.blickY * 0.3 + b:feder("kopfY", kopfY, 2, 0.6), sin(t * 0.6) * 0.03)
	J.kiefer = A(-b:feder("kiefer", kiefer, 4, 0.5), 0, 0)
	J.krone = A(b:feder("krone", -0.05 * gang, 2.4, 0.25) + sack * 0.4, 0, sin(t * 0.8) * 0.03)
	-- Brustplatten schieben sich auseinander, wenn der Kern offen liegt
	local auf = b:feder("brust", b.offen, 2.4, 0.6)
	J.brustL = L(-1.25 * auf, 0, -0.3 * auf) * A(0, -0.35 * auf, 0)
	J.brustR = L(1.25 * auf, 0, -0.3 * auf) * A(0, 0.35 * auf, 0)
	b.blattDreh = (b.blattDreh or 0) + dt * b:feder("blatt", blatt, 1.4, 1)
	b.nur.strahl = licht
	for _, n in { "L", "R" } do
		local x = if n == "L" then -1 else 1
		-- Sägearm: tief, federt träge
		if not ausgefahren[n] then
			b.nur["mast" .. n] = 0
			local v = b:feder("sv" .. n, saegeV, schnell, 0.5) + sin(t * 1.1 + x) * 0.05 + sin(w + x) * 0.1 * gang
			J["saege" .. n] = A(v * 0.5, x * b:feder("ss" .. n, saegeS, 1.8, 0.5) * -0.5, x * (0.08 * atem + 0.25 * saegeS))
			J["saegeU" .. n] = A(v * 0.7 + 0.1 * sin(t * 1.4 + x * 2), x * 0.15, 0)
			J["saegeB" .. n] = A(-b.blattDreh, 0, 0)
		elseif b.W["saegeB" .. n] then
			b.W["saegeB" .. n] = b.W["saegeB" .. n] * L(0, 0, -0.9) * A(-b.blattDreh, 0, 0) * L(0, 0, 0.9)
		end
		-- Faust: greift beim Gehen im Wechsel nach vorn und zieht
		local f = faust[n]
		local q = w + (if x > 0 then 0 else pi)
		local greift = max(0, sin(q)) * gang
		local zieht = max(0, -sin(q)) * gang
		J["faust" .. n] = A(b:feder("fv" .. n, f[1] + cos(q) * -0.55 * gang + greift * 0.3, schnell * 1.1, 0.5), 0, x * b:feder("fs" .. n, f[2], schnell, 0.5))
		J["faustU" .. n] = A(b:feder("fu" .. n, f[1] * 0.25, 1.8, 0.4), 0, 0)
		local fall = b:feder("ft" .. n, f[3] + zieht * 1.6 - greift * 0.4, schnell * 1.2, 0.45)
		J["faustB" .. n] = L(sin(t * 1.3 + x) * 0.12, -fall + sin(t * 1.7 + x) * 0.16, b:feder("fz" .. n, klemm(b.lokal and b.lokal.Z or 0, -8, 8) * -0.06, 1.5, 0.35)) * A(sin(t * 0.9 + x) * 0.08, 0, 0.06 * x)
		-- Ofenrohr
		J["rohr" .. n] = A(b:feder("rr" .. n, 0.12 * gang * sin(w), 1.5, 0.35), 0, 0.03 * x * atem)
		J["rohrU" .. n] = A(b:feder("rx" .. n, rohrX, 2.4, 0.5) + 0.04 * sin(t * 0.8 + x), -x * b:feder("ry" .. n, rohrY, 2.4, 0.6), 0)
		-- angeschlagen: glühende Risse wachsen, es raucht
		for _, teil in { "saege", "faust", "rohr" } do
			local name = teil .. n
			local stufe = if b.figur.Parent then b.figur:GetAttribute("Arm_" .. name) or 0 else 0
			b.nur["riss_" .. name] = if stufe >= 4 then 0 else stufe / 3 * (0.75 + 0.25 * sin(t * 4))
			if stufe >= 2 and da(name) and not b.tot and takt(b, name, stufe * 1.6) then FX.dampf(b:ort(name).Position, HOCH, 1, 1.3, rgb(92, 84, 84)) end
		end
	end
	if funken > 0.5 then
		for _, n in { "L", "R" } do
			if da("faust" .. n) and takt(b, "m" .. n, 9) then FX.funken(b:ort("faustB" .. n).Position, HOCH, 4, rgb(120, 180, 255)) end
		end
	end
	-- Phase 2: Brocken kreisen um ihn, in Phase 3 schneller und enger
	b.kreist = (b.kreist or 0) + dt * (0.5 + 0.6 * drei)
	for i = 1, 6 do
		local z = b.phase2 or 0
		local r = (8.2 - 1.2 * drei) * (0.4 + 0.6 * z)
		local wi = b.kreist + i * pi / 3
		b.W["brocken" .. i] = b.fuss * CFrame.new(sin(wi) * r, y + (6.5 + 2.4 * sin(i * 2.1) + 0.5 * sin(t * 1.3 + i)) * z, cos(wi) * r) * A(t * 0.5 + i, t * 0.4, i)
	end
	b.hoch = 7.8 + hoch
	if not b.tot then
		b:schleife("boss_summen", 0.4 + 0.3 * drei, 0.5 + 0.12 * b.phase)
		if takt(b, "r", 2 + b.phase) then
			local x = if math.random() < 0.5 then -1 else 1
			FX.dampf((b:ort("rumpf") * CFrame.new(3 * x, 5.6, 1.4)).Position, HOCH, 1, 2, rgb(88, 82, 92))
		end
		if b.phase >= 3 and takt(b, "k", 8) then FX.funken((b:ort("rumpf") * CFrame.new(zufall(-1, 1), 2.6, -3)).Position, b.fuss.LookVector + HOCH, 3, LILA) end
	end
end

return R
