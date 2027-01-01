--!strict
-- Fähigkeiten des Kettenwächters: der Boss, der nur bei der Flucht kommt (Flucht.luau). Ein vierbeiniger Luftabwehr-Läufer, der niemanden vom Dach lassen will.
-- Gebaut aus denselben Bausteinen wie in Bosse.luau (BO.bausteine): Fläche malen, warten, zuschlagen, verschnaufen. tests/bosse.sh prüft jede Fähigkeit einzeln.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
return function(BO: any)
	local W = BO.bausteine
	local warnen, warte, melden, schlag, luecke, hagel, hinsprung = W.warnen, W.warte, W.melden, W.schlag, W.luecke, W.hagel, W.hinsprung
	local fuss, drehen, schau, steh = W.fuss, W.drehen, W.schau, W.steh
	local jetzt = os.clock

	local function zu(b: any, z: any): Vector3 return W.richtung(z.wurzel.Position - b.k.wurzel.Position, b.blick) end
	local function anschauen(b: any, z: any, sek: number, tempo: number?)
		steh(b)
		local bis = jetzt() + sek
		repeat
			if z.lebt and z.wurzel then schau(b, W.vorhalt(b, z), tempo or 9) end
			coroutine.yield()
		until jetzt() >= bis
	end

	BO.ARTEN.waechter = { id = "waechter", boss = true, n = "Kettenwächter", hp = 25, dmg = 1, sc = 1, pts = 1500, breite = 3.2, tempo = 0.72, reich = 1, belohnung = 3000, dreh = 3, nah = 15, auftritt = 3 }
	local V = 34 -- Studs je Sekunde: So schnell fliegt der Anker
	BO.TATEN.waechter = {
		-- Der Anker rast an der Kette hinaus und wird wieder eingeholt: Er trifft auf beiden Wegen. In der zweiten Hälfte wirft er zwei auf einmal, dazwischen bleibt eine Gasse
		ankerwurf = { pause = 6, nah = 6, weit = 44, wert = 4, geht = function(b: any, z: any): boolean
			return (W.freieLaenge(fuss(b), zu(b, z), 42, 1.4)) > 9
		end, f = function(b: any, z: any)
			anschauen(b, z, 0.45, 6)
			local fs, nach = {}, {}
			local winkel = if b.phase == 2 then { -0.3, 0.3 } else { 0 }
			local laengste = 0
			for i, w in winkel do
				local von, dir = fuss(b), drehen(b.blick, w)
				local lang = (W.freieLaenge(von, dir, 42, 1.4))
				fs[i] = { form = "bahn", pos = von, dir = dir, lang = math.max(6, lang), breit = 6 }
				nach[i] = von + dir * math.max(5, lang - 1.5)
				laengste = math.max(laengste, fs[i].lang)
			end
			local dauer = 2 * laengste / V
			for _, f in fs do warnen(b, f, 1.5, dauer) end
			melden(b, "ankerwurf", { warn = 1.5, dauer = dauer, luecke = 1.7, ziele = nach, start = fuss(b) })
			warte(1.5)
			W.fliegen(b, fs, V, 34, true)
			luecke(b, 1.7)
		end },
		-- Der große Scheinwerfer brennt: Er schwenkt einmal durch den Fächer, in der zweiten Hälfte gleich noch einmal zurück
		suchlicht = { pause = 7, nah = 0, weit = 26, wert = 3.5, f = function(b: any, z: any)
			anschauen(b, z, 0.4, 6)
			local seite = if math.random() < 0.5 then 1 else -1
			for i = 1, b.phase do
				local letzte = i == b.phase
				local f = warnen(b, { form = "faecher", pos = fuss(b), dir = b.blick, r = 25, winkel = math.rad(84) }, 1.5, 1.1)
				melden(b, "suchlicht", { warn = 1.5, dauer = 1.1, luecke = if letzte then 1.8 else 0, r = 25, winkel = f.winkel, seite = seite })
				warte(1.5)
				W.fegen(b, f, 1.1, 32, seite)
				seite = -seite
			end
			luecke(b, 1.8)
		end },
		-- Beide Rohre schießen steil nach oben, die Granaten kommen einzeln wieder herunter
		flakhagel = { pause = 8, nah = 0, weit = 90, wert = 3, f = function(b: any, z: any)
			anschauen(b, z, 0.25)
			local zahl = if b.phase == 2 then 6 else 4
			melden(b, "flakhagel", { warn = 0.8, dauer = (zahl - 1) * 0.35 + 1.5, luecke = 1.5, zahl = zahl })
			warte(0.8)
			hagel(b, { zahl = zahl, takt = 0.35, sek = 1.5, r = 5.5, streu = 13, schaden = 28, flug = 0.9, art = "brocken", von = function(): Vector3 return fuss(b) + Vector3.new(0, 9, 0) end })
			luecke(b, 1.5)
		end },
		-- Alle vier Beine zugleich: Direkt unter ihm ist es sicher, danach gleich nicht mehr (zweite Hälfte)
		stampfer = { pause = 7, nah = 0, weit = 17, wert = 3.5, f = function(b: any)
			steh(b)
			melden(b, "stampfer", { warn = 1.4, dauer = 0.2, luecke = 1.4 })
			local f = warnen(b, { form = "ring", pos = fuss(b), r0 = 6, r = 16 }, 1.4)
			warte(1.4)
			schlag(b, f, 30)
			warte(0.2)
			if b.phase == 2 then
				melden(b, "stampfer", { warn = 1.3, dauer = 0.2, luecke = 1.4, innen = true })
				local f2 = warnen(b, { form = "kreis", pos = f.pos, r = 7.5 }, 1.3)
				warte(1.3)
				schlag(b, f2, 30)
				warte(0.2)
			end
			luecke(b, 1.4)
		end },
		sprung = { pause = 13, nah = 40, weit = 400, wert = 1.5, f = function(b: any, z: any)
			if hinsprung(b, z, 11, 1.7, 36) then luecke(b, 1.8) end
		end },
	}
	for _, n in { "ankerwurf", "suchlicht", "flakhagel", "stampfer" } do BO.KETTE[n] = true end
end
