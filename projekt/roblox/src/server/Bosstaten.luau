--!strict
-- Fähigkeiten von Glutofen, Schrottdrache und Haldentitan. Gebaut aus denselben Bausteinen wie in Bosse.luau (BO.bausteine): Fläche malen, warten, zuschlagen, verschnaufen.
-- Regeln und Zeiten stehen im Kopf von Bosse.luau; tests/bosse.sh prüft jede Fähigkeit einzeln.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local RS = game:GetService("ReplicatedStorage")
local BB = require(RS.Shared.BossBau)
local Karten = require(script.Parent.Karten)

return function(BO: any)
	local W = BO.bausteine
	local warnen, warte, melden, schlag, luecke, hagel, hinsprung = W.warnen, W.warte, W.melden, W.schlag, W.luecke, W.hagel, W.hinsprung
	local fuss, drehen, schau, steh, brennen, fegen, glut = W.fuss, W.drehen, W.schau, W.steh, W.brennen, W.fegen, W.glut
	local jetzt = os.clock
	local rad = math.rad

	local function zu(b: any, z: any): Vector3 return W.richtung(z.wurzel.Position - b.k.wurzel.Position, b.blick) end
	local function anschauen(b: any, z: any, sek: number, tempo: number?)
		steh(b)
		local bis = jetzt() + sek
		repeat
			if z.lebt and z.wurzel then schau(b, W.vorhalt(b, z), tempo or 9) end
			coroutine.yield()
		until jetzt() >= bis
	end
	local function bahn(b: any, dir: Vector3, breit: number, weit: number, seit: number): (any, boolean)
		local von = fuss(b)
		local lang, wand = W.freieLaenge(von, dir, weit, seit)
		return { form = "bahn", pos = von, dir = dir, lang = lang, breit = breit }, wand
	end
	local function faecher(b: any, dir: Vector3, r: number, grad: number): any
		return { form = "faecher", pos = fuss(b), dir = dir, r = r, winkel = rad(grad) }
	end
	local function kreis(p: Vector3, r: number): any return { form = "kreis", pos = p, r = r } end
	local function ring(p: Vector3, r0: number, r: number): any return { form = "ring", pos = p, r0 = r0, r = r } end
	-- So viel Luft ist über ihm (höchstens 30 Studs)
	local function luft(b: any): number
		local t = workspace:Raycast(fuss(b) + Vector3.new(0, 1.5, 0), Vector3.new(0, 30, 0), Karten.strahlKarte())
		return if t then t.Position.Y - fuss(b).Y else 30
	end

	-- ---------- Glutofen ----------
	-- Jede Fähigkeit heizt ihn auf. Ist die Anzeige voll, muss er die Tür öffnen: Das ist die große Lücke
	local function hitzeMax(b: any): number return if b.phase == 2 then 2 else 3 end
	local function heiss(b: any)
		b.hitze += 1
		b.k.figur:SetAttribute("Hitze", math.min(1, b.hitze / hitzeMax(b)))
	end
	BO.TATEN.ofen = {
		glutwurf = { pause = 7, nah = 0, weit = 80, wert = 3, f = function(b: any, z: any)
			anschauen(b, z, 0.3)
			local zahl = if b.phase == 2 then 4 else 3
			melden(b, "glutwurf", { warn = 0.7, dauer = (zahl - 1) * 0.35 + 1.5, luecke = 1.2, zahl = zahl })
			warte(0.7)
			hagel(b, { zahl = zahl, takt = 0.35, sek = 1.5, r = 6, streu = 13, schaden = 24, flug = 0.9, art = "glut", feld = { halt = 5, schaden = 10 }, von = function(): Vector3 return fuss(b) + Vector3.new(0, 11, 0) end })
			heiss(b)
			luecke(b, 1.2)
		end },
		feuerstoss = { pause = 6, nah = 0, weit = 24, wert = 3.5, f = function(b: any, z: any)
			anschauen(b, z, 0.4, 5)
			local f = warnen(b, faecher(b, b.blick, 24, 60), 1.4, 0.9)
			melden(b, "feuerstoss", { warn = 1.4, dauer = 0.9, luecke = 1.4, dir = b.blick, r = 24, winkel = f.winkel })
			warte(1.4)
			brennen(b, f, 0.9, 36)
			heiss(b)
			luecke(b, 1.4)
		end },
		dampfring = { pause = 7, nah = 0, weit = 18, wert = 3, f = function(b: any)
			steh(b)
			melden(b, "dampfring", { warn = 1.5, dauer = 0.3, luecke = 1.2 })
			local f = warnen(b, ring(fuss(b), 6, 16), 1.5)
			warte(1.5)
			schlag(b, f, 28)
			warte(0.3)
			if b.phase == 2 then
				-- gleich hinterher: Jetzt ist es innen gefährlich und außen sicher
				melden(b, "dampfring", { warn = 1.3, dauer = 0.3, luecke = 1.2, innen = true })
				local f2 = warnen(b, kreis(f.pos, 7.5), 1.3)
				warte(1.3)
				schlag(b, f2, 28)
				warte(0.3)
			end
			heiss(b)
			luecke(b, 1.2)
		end },
		schaufel = { pause = 5, nah = 0, weit = 11, wert = 3.5, f = function(b: any, z: any)
			anschauen(b, z, 0.35, 6)
			local f = warnen(b, faecher(b, b.blick, 13, 100), 1.2, 0.25)
			melden(b, "schaufel", { warn = 1.2, dauer = 0.25, luecke = 1.2 })
			warte(1.2)
			brennen(b, f, 0.25, 32, 30)
			heiss(b)
			luecke(b, 1.2)
		end },
		ueberhitzen = { pause = 0, nah = 0, weit = 1000, wert = 1e6, geht = function(b: any): boolean return b.hitze >= hitzeMax(b) end, f = function(b: any)
			steh(b)
			melden(b, "ueberhitzen", { warn = 1, dauer = 0, luecke = 5 })
			warte(1)
			b.hitze = 0
			b.k.figur:SetAttribute("Hitze", 0)
			luecke(b, 5)
		end },
		sprung = { pause = 14, nah = 45, weit = 400, wert = 1, f = function(b: any, z: any)
			if hinsprung(b, z, 11, 1.7, 36) then luecke(b, 1.8) end
		end },
	}
	-- Phase 2: Aus seinen Füßen tropft Glut
	BO.TRITT.ofen = function(b: any)
		local t = jetzt()
		if b.phase ~= 2 or t < (b.trittAb or 0) then return end
		b.trittAb = t + 1.7
		glut(b, kreis(fuss(b), 3.4), 1.2, 3.5, 8)
	end

	-- ---------- Schrottdrache ----------
	local KOERPER = BB.hoehe("drache")
	local OBEN = 15
	BO.TATEN.drache = {
		feueratem = { pause = 6, nah = 0, weit = 28, wert = 4, f = function(b: any, z: any)
			anschauen(b, z, 0.45, 5)
			local seite = if math.random() < 0.5 then 1 else -1
			local f = warnen(b, faecher(b, b.blick, 28, 56), 1.5, 1)
			melden(b, "feueratem", { warn = 1.5, dauer = 1, luecke = 2.2, r = 28, winkel = f.winkel, seite = seite, dir = b.blick })
			if b.phase == 2 then
				-- der Boden brennt weiter: schon jetzt gemalt, brennt erst nach dem Atem
				for i = -1, 1 do glut(b, kreis(f.pos + drehen(b.blick, i * 0.32) * (if i == 0 then 13 else 21), 4.5), 2.5, 4, 10) end
			end
			warte(1.5)
			fegen(b, f, 1, 38, seite)
			luecke(b, 2.2)
		end },
		schwanzhieb = { pause = 5, nah = 0, weit = 14, wert = 6, geht = function(b: any, z: any): boolean
			return zu(b, z):Dot(b.blick) < 0.3
		end, f = function(b: any)
			steh(b)
			local seite = if math.random() < 0.5 then 1 else -1
			local dir = b.blick
			schau(b, dir)
			local f = warnen(b, faecher(b, -dir, 16, 190), 1.3, 0.35)
			melden(b, "schwanzhieb", { warn = 1.3, dauer = 0.35, luecke = 1.4, seite = seite })
			warte(1.3)
			fegen(b, f, 0.35, 34, seite, 34)
			luecke(b, 1.4)
		end },
		biss = { pause = 4, nah = 0, weit = 11, wert = 3, geht = function(b: any, z: any): boolean return zu(b, z):Dot(b.blick) > 0.4 end, f = function(b: any, z: any)
			anschauen(b, z, 0.3, 6)
			local f = warnen(b, faecher(b, b.blick, 13, 70), 1.1)
			melden(b, "biss", { warn = 1.1, dauer = 0.15, luecke = 1 })
			warte(1.1)
			schlag(b, f, 32)
			warte(0.15)
			luecke(b, 1)
		end },
		ueberflug = { pause = 9, nah = 10, weit = 90, wert = 3.5, geht = function(b: any, z: any): boolean
			return (W.freieLaenge(fuss(b), zu(b, z), 80, 2.4)) > 22 and luft(b) > 14
		end, f = function(b: any, z: any)
			local mal = if b.phase == 2 then 2 else 1
			for i = 1, mal do
				if not z.lebt or not z.wurzel then z = b.zielen() end
				if not z then break end
				anschauen(b, z, if i == 1 then 0.5 else 0.6, 7)
				local f = bahn(b, b.blick, 9, 80, 2.4)
				if f.lang < 14 then break end
				local sek = if i == 1 then 1.8 else 1.5
				local v = 44
				local ende = math.max(0, f.lang - 5)
				melden(b, "ueberflug", { warn = sek, dauer = ende / v, luecke = if i == mal then 2.4 else 0.6, von = f.pos, nach = f.pos + f.dir * ende, fest = i == mal })
				warnen(b, f, sek, ende / v)
				b.hoch = 10
				warte(sek)
				b.hoch = KOERPER + 0.8
				W.rasen(b, f, v, 40, 5, 6)
			end
			b.hoch = KOERPER
			luecke(b, 2.4)
		end },
		-- Phase 2: steigt auf, spuckt Feuerbälle und lässt sich mit ganzem Gewicht fallen
		himmelsfeuer = { pause = 16, nah = 0, weit = 200, wert = 4, phase = 2, geht = function(b: any): boolean return luft(b) > 17 end, f = function(b: any)
			steh(b)
			local zahl = 6
			local ganz = (zahl - 1) * 0.45 + 1.5
			melden(b, "himmelsfeuer", { warn = 1.3, dauer = ganz, luecke = 0, zahl = zahl })
			local oben = math.min(OBEN, luft(b) - 7) -- in Hallen bleibt er unter dem Dach
			b.hoch = oben
			warte(1.3)
			hagel(b, { zahl = zahl, takt = 0.45, sek = 1.5, r = 5.5, streu = 12, schaden = 28, flug = 0.6, art = "glut", feld = { halt = 3, schaden = 10 }, von = function(): Vector3 return fuss(b) + b.blick * 8 + Vector3.new(0, oben + 2, 0) end })
			melden(b, "landung", { warn = 1.6, dauer = 0, luecke = 3 })
			local f = warnen(b, kreis(fuss(b), 13), 1.6)
			warte(1.05)
			b.hoch = KOERPER
			warte(0.55)
			schlag(b, f, 40, 30)
			luecke(b, 3)
		end },
		sprung = { pause = 14, nah = 50, weit = 400, wert = 1, f = function(b: any, z: any)
			if hinsprung(b, z, 12, 1.7, 38) then luecke(b, 1.8) end
		end },
	}

	-- ---------- Haldentitan ----------
	local function hat(b: any, art: string): { string }
		local l = {}
		for _, s in { "L", "R" } do
			if b.arme[art .. s] then table.insert(l, art .. s) end
		end
		return l
	end
	BO.TATEN.titan = {
		saegearm = { pause = 6, nah = 0, weit = 42, wert = 4, geht = function(b: any): boolean return #hat(b, "saege") > 0 end, f = function(b: any, z: any)
			anschauen(b, z, 0.6, 2)
			local da = hat(b, "saege")
			if b.phase == 1 and #da > 1 then da = { da[math.random(2)] } end
			local dir = if z.wurzel then zu(b, z) else b.blick
			local fs, arme = {}, {}
			for i, n in da do
				local s = if #da == 1 then 0 elseif n == "saegeL" then -0.24 else 0.24
				local f = bahn(b, drehen(dir, s), 7, 42, 1.4)
				fs[i] = f
				arme[i] = { arm = n, nach = f.pos + f.dir * math.max(6, f.lang - 1.5), pos = f.pos }
			end
			local laengste = 0
			for _, f in fs do laengste = math.max(laengste, f.lang) end
			local dauer = laengste / 62
			for _, f in fs do warnen(b, f, 1.5, dauer) end
			melden(b, "saegearm", { warn = 1.5, dauer = dauer, luecke = 2.6, arme = arme })
			warte(1.5)
			b.aus = fs -- die Arme liegen draußen: Dort trifft man sie auch (Bosse.luau, amArm)
			W.fliegen(b, fs, 62, 42)
			luecke(b, 2.2)
			b.aus = nil
			warte(0.4)
		end },
		-- mit den Magnetfäusten wirft er sechs, ohne sie (ab Phase 2) schüttelt er vier von der Halde
		faustregen = { pause = 8, nah = 0, weit = 90, wert = 3, geht = function(b: any): boolean return #hat(b, "faust") > 0 or b.phase >= 2 end, f = function(b: any, z: any)
			anschauen(b, z, 0.2, 2)
			local da = hat(b, "faust")
			local zahl = (if #da > 0 then 4 + #da else 4) + (if b.phase >= 2 and #da > 0 then 1 else 0)
			melden(b, "faustregen", { warn = 0.9, dauer = (zahl - 1) * 0.4 + 1.6, luecke = 2, zahl = zahl })
			warte(0.9)
			hagel(b, { zahl = zahl, takt = 0.4, sek = 1.6, r = 6, streu = 14, schaden = 36, flug = 0.9, art = "brocken", von = function(): Vector3 return fuss(b) + Vector3.new(0, 18, 0) end })
			luecke(b, 2)
		end },
		rohrfeuer = { pause = 7, nah = 0, weit = 28, wert = 3.5, geht = function(b: any): boolean return #hat(b, "rohr") > 0 end, f = function(b: any, z: any)
			anschauen(b, z, 0.6, 2)
			local da = hat(b, "rohr")
			local dir = b.blick
			local fs = {}
			-- zwei Rohre: rechts und links brennt es, genau vor ihm bleibt eine Gasse. Ein Rohr allein zielt auf den Spieler
			for i, n in da do fs[i] = faecher(b, if #da == 1 then dir else drehen(dir, if n == "rohrL" then -0.62 else 0.62), 28, 45) end
			for _, f in fs do warnen(b, f, 1.6, 0.8) end
			melden(b, "rohrfeuer", { warn = 1.6, dauer = 0.8, luecke = if b.phase >= 2 then 0 else 1.8, rohre = da })
			warte(1.6)
			local mitte
			if b.phase >= 2 then mitte = warnen(b, faecher(b, dir, 28, 50), 1.6, 0.8) end
			local schon = jetzt()
			-- beide brennen zugleich
			local getroffen: { [any]: boolean } = {}
			repeat
				for _, m in W.spieler() do
					for _, f in fs do
						if not getroffen[m] and W.drin(f, m) then
							getroffen[m] = true
							W.treffen(b, m, 38, f.pos)
						end
					end
				end
				coroutine.yield()
			until jetzt() - schon >= 0.8
			if mitte then
				melden(b, "rohrfeuer", { warn = 0.8, dauer = 0.8, luecke = 1.8, rohre = da, mitte = true })
				warte(0.8)
				brennen(b, mitte, 0.8, 38)
			end
			luecke(b, 1.8)
		end },
		-- Ringe laufen nach außen, dazwischen ist Platz zum Stehen. Zuletzt kommen die Lücken dran
		haldenbeben = { pause = 9, nah = 0, weit = 36, wert = 3.5, neu = 2, geht = function(b: any): boolean return b.phase >= 2 or next(b.arme) == nil end, f = function(b: any)
			steh(b)
			local p = fuss(b)
			local mal = if b.phase >= 3 then 2 else 1
			for m = 1, mal do
				melden(b, "haldenbeben", { warn = 1.5, dauer = 1.4, luecke = if m == mal then 2.5 else 0.3, zahl = 3, weit = m })
				local fs = {}
				for i = 1, 3 do
					local r0 = if m == 1 then 7 + (i - 1) * 10 else 12 + (i - 1) * 10
					fs[i] = warnen(b, ring(p, r0, r0 + 6), 1.5 + (i - 1) * 0.7)
				end
				warte(1.5)
				for i = 1, 3 do
					schlag(b, fs[i], 34, nil, p)
					if i < 3 then warte(0.7) end
				end
				if m < mal then warte(0.3) end
			end
			luecke(b, 2.5)
		end },
		weckruf = { pause = 20, nah = 0, weit = 400, wert = 1.5, f = function(b: any)
			steh(b)
			melden(b, "weckruf", { warn = 1.5, dauer = 0, luecke = 2 })
			warte(1.5)
			BO.rufen(b.k, 4)
			luecke(b, 2)
		end },
		-- Phase 3: Aus der offenen Brust bricht Licht, im Wechsel durch jedes zweite Achtel des Kreises
		kernlicht = { pause = 11, nah = 0, weit = 38, wert = 5, phase = 3, f = function(b: any)
			steh(b)
			local p = fuss(b)
			local w0 = math.random() * math.pi * 2
			local schlaege = 4
			melden(b, "kernlicht", { warn = 1.6, dauer = (schlaege - 1) * 1.7 + 0.4, luecke = 3, zahl = schlaege, w0 = w0, r = 36, je = 1.7 })
			for n = 1, schlaege do
				local fs = {}
				for i = 0, 3 do fs[i + 1] = warnen(b, { form = "faecher", pos = p, dir = drehen(Vector3.zAxis, w0 + (i * 2 + n % 2) * math.pi / 4), r = 36, winkel = math.pi / 4 }, 1.6, 0.1) end
				warte(1.6)
				local schon: { [any]: boolean } = {}
				for _, f in fs do
					for _, m in W.spieler() do
						if not schon[m] and W.drin(f, m) then
							schon[m] = true
							W.treffen(b, m, 38, p)
						end
					end
				end
				warte(0.1)
			end
			luecke(b, 3)
		end },
		-- Er springt nicht: Er versinkt und taucht neben dem Ziel wieder auf
		sprung = { pause = 12, nah = 34, weit = 400, wert = 2, f = function(b: any, z: any)
			local w = math.random() * math.pi * 2
			local ort = BO.bausteine.stelle(b, z.wurzel.Position + Vector3.new(math.cos(w) * 7, 0, math.sin(w) * 7))
			if not ort then return end
			steh(b)
			melden(b, "sprung", { warn = 2, dauer = 0, luecke = 2.2, von = fuss(b), nach = ort, grab = true })
			b.bogen = { von = ort, nach = ort, ab = jetzt() + 1.1, sek = 0.9, hoch = 0 }
			local f = warnen(b, kreis(ort, 13), 2)
			warte(2)
			b.bogen = nil
			W.absetzen(b, ort)
			schlag(b, f, 42)
			luecke(b, 2.2)
		end },
	}
end
