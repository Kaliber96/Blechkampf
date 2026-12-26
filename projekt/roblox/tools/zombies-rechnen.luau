-- Schnelle Rechnung für die Zombie-Wellen: Wie weit kommt ein Anfänger, ein normaler und ein guter Spieler? Spieler und Zombies sind Punkte auf einem leeren Feld,
-- alle Zahlen kommen aus Wellen.luau und ZmLaden.luau. Nicht das Spiel selbst – aber an echten Läufen geeicht und in Sekunden fertig.
-- Gibt eine Funktion zurück: rechnen(W, R, D, Laden, Bosse)(art, spieler, hoechstens, saat) → erreichte Welle, Sekunden, je Welle { sek, zeit, kraft, tode, kills … }
-- art: "anf" (25 % Treffer, weicht schlecht aus), "normal" (40 %, hält Abstand, kauft sinnvoll), "gut" (60 %), "mix" (1 Anfänger, 2 normale, 1 guter)
-- Benutzt von tests/zombies.test.luau. Als Tabelle:  RECHNEN=1 LUAU=/pfad/zu/luau sh tests/zombies.sh
local function ZM_RECHNEN(W: any, R: any, D: any, Laden: any, Bosse: any): any
	-- ---------- Einkaufen ----------
	-- Was kauft ein Spieler? Anfänger: irgendetwas Bezahlbares. Normal und gut: nach Plan, danach Kraft und Panzerung im Wechsel.
	local PLAN = { "kraft", "w:ak47", "kraft", "panzer", "kraft", "kraft", "panzer", "w:m4", "kraft", "magazin", "kraft", "panzer" }
	local FOLGE = { "kraft", "kraft", "panzer", "kraft", "magazin", "kraft", "panzer" }
	local function KAUFWAHL(art, q, punkte, stufen, hatWaffe, welle, hpAnteil, Laden, R)
		local function preis(x)
			if string.sub(x, 1, 2) == "w:" then return R.ZM_PREIS[string.sub(x, 3)] end
			if x == "repar" then return Laden.reparatur(welle) end
			return Laden.preis(x, (stufen[x] or 0) + 1)
		end
		if hpAnteil < 0.45 and punkte >= preis("repar") and math.random() < (if art == "anf" then 0.3 else 0.9) then return "repar" end
		if art == "anf" then
			local l = {}
			for _, x in { "kraft", "kraft", "panzer", "magazin", "w:mp5", "w:ak47", "w:pump" } do
				local p = preis(x)
				if p and punkte >= p and not (string.sub(x, 1, 2) == "w:" and (hatWaffe == string.sub(x, 3) or hatWaffe == "ak47" or hatWaffe == "mp5")) then table.insert(l, x) end
			end
			return if #l > 0 then l[math.random(1, #l)] else nil
		end
		q.planNr = q.planNr or 1
		for _ = 1, 8 do
			local x = PLAN[q.planNr] or FOLGE[(q.planNr - #PLAN - 1) % #FOLGE + 1]
			local p = preis(x)
			if not p then q.planNr += 1 continue end
			if punkte >= p then
				q.planNr += 1
				return x
			end
			return nil
		end
		return nil
	end
	-- ---------- Ein Match ----------
	local KOENNEN = {
		anf = { treffer = 0.25, kopf = 0.08, seh = 0.6, denk = 0.7, nah = 11, mut = 0.55, feuer = 0.8, weit = 70, boss = 0.55 },
		normal = { treffer = 0.40, kopf = 0.15, seh = 0.35, denk = 0.35, nah = 24, mut = 0.88, feuer = 0.9, weit = 100, boss = 0.86 },
		gut = { treffer = 0.60, kopf = 0.28, seh = 0.22, denk = 0.2, nah = 30, mut = 0.98, feuer = 0.97, weit = 130, boss = 0.96 },
	}
	local rnd = math.random
	local DT = 0.1
	local BX, BZ = 105, 58
	local WAND, LAHM = 0.35, 0.75 -- geeicht an Läufen mit den echten Server-Modulen (Dezember 2026): Anteil der Richtungen, in denen etwas im Weg steht, und Tempo zwischen Hindernissen
	local function spiel(art, np, maxWelle, maxSek, startWaffe)
		local ps = {}
		for i = 1, np do
			local a = if art == "mix" then ({ "anf", "normal", "normal", "gut" })[(i - 1) % 4 + 1] else art
			ps[i] = { s = KOENNEN[a], art = a, x = rnd(-60, 60), z = rnd(-30, 30), hp = 100, max = 100, lebt = true, punkte = W.START, st = {}, waffe = startWaffe or "blaster", rx = 0, rz = 0, denkAb = 0, zielAb = 0, naechst = 0, ammo = 10, lade = 0, schaden = 0, tode = 0, schutz = 0, letzter = -9 }
		end
		local NR = {} for i, x in D.WAFFEN do NR[x.id] = i end
		local function werte(p)
			local w = table.clone(R.waffe(NR[p.waffe]))
			w.mag = Laden.magazin(w.mag, p.st.magazin or 0)
			w.reload = Laden.nachladen(w.reload, p.st.magazin or 0)
			p.w = w p.ammo = w.mag p.lade = 0
		end
		for _, p in ps do werte(p) end
		local t, akkus, info = 0, W.AKKU.start, {}
		local kills, treffer = 0, 0
		local r = 0
		while r < maxWelle and t < maxSek do
			-- Pause: heilen, wieder dabei, einkaufen
			local pause = W.pause(r + 1)
			r += 1
			local punkteVor = 0
			for _, p in ps do
				if not p.lebt then p.lebt = true p.x, p.z = rnd(-80, 80), rnd(-45, 45) end
				p.hp = p.max
				for _ = 1, (if p.art == "anf" then (if rnd() < 0.5 then 1 else 0) else 6) do
					local x = KAUFWAHL(p.art, p, p.punkte, p.st, p.waffe, r, 1, Laden, R)
					if not x then break end
					if string.sub(x, 1, 2) == "w:" then
						p.punkte -= R.ZM_PREIS[string.sub(x, 3)] p.waffe = string.sub(x, 3) werte(p)
					else
						p.punkte -= Laden.preis(x, (p.st[x] or 0) + 1) p.st[x] = (p.st[x] or 0) + 1
						if x == "panzer" then p.max = Laden.leben(p.st.panzer) p.hp = p.max elseif x == "magazin" then werte(p) end
					end
				end
			end
			t += pause
			local w = W.werte(r, np)
			local offen, zs, t0, minHp = w.zahl, {}, t, 1
			local function dazu(a, hpMal)
				local A = W.art(a)
				local seite, x, z = rnd(1, 4), rnd(-109, 109), rnd(-60, 60) -- wie Karten.randpunkt: am Rand
				if seite == 1 then x = -109 elseif seite == 2 then x = 109 elseif seite == 3 then z = -60 else z = 60 end
				table.insert(zs, { a = a, A = A, x = x, z = z, hp = math.max(10, w.leben * A.hp), max = math.max(10, w.leben * A.hp), v = w.tempo * W.tempoArt(a) * 0.86, hieb = -1, sicht = 25 + rnd() * 70, ab = t + 0.6 })
				return zs[#zs]
			end
			for _, id in w.bosse do
				local b = dazu(1)
				-- jeder Boss gleich gerechnet: alle 6 s ein Schlag in einen Kreis, dem man ausweichen kann (Bosse.luau hat je Boss eigene)
				local a = Bosse.ARTEN[id]
				b.boss, b.hp, b.v, b.sicht, b.stampf = true, W.bossLeben(id, r, np), w.tempo * a.tempo, 90, t + 5
				b.max = b.hp
				b.st = math.min(Bosse.HOECHSTENS, 36 * Bosse.stufe(r))
				b.A = { dmg = 0, pts = a.pts, sc = 2.4, lohn = a.belohnung }
			end
			local spawn = t
			while (offen > 0 or #zs > 0) and t < maxSek do
				t += DT
				while offen > 0 and #zs < w.zugleich and t >= spawn do
					spawn = t + 0.25
					local a = W.wahl(r, rnd(), w.besonders)
					local n = math.min(offen, W.art(a).rudel or 1, w.zugleich - #zs)
					local e = dazu(a)
					for _ = 2, n do local f = dazu(a) f.x, f.z = e.x + rnd() * 6, e.z + rnd() * 6 end
					offen -= n
				end
				-- Zombies
				for zi = #zs, 1, -1 do
					local z = zs[zi]
					if t < z.ab then continue end
					local best, bd = nil, 1e9
					for _, p in ps do
						if p.lebt then local d = math.sqrt((p.x - z.x) ^ 2 + (p.z - z.z) ^ 2) if d < bd then best, bd = p, d end end
					end
					if not best then break end
					local reich = 3.6 * (if z.boss then 1.7 else z.A.sc) + 1.6
					if z.boss and t >= z.stampf and bd < 14 then
						z.stampf = t + 6
						z.v0 = t + 1.4
						for _, p in ps do
							if p.lebt and (p.x - z.x) ^ 2 + (p.z - z.z) ^ 2 < 225 and rnd() > p.s.boss and t > p.schutz then p.hp -= z.st p.letzter = t end
						end
					elseif bd < reich then
						if t - z.hieb > 1 and t > best.schutz and t >= (best.hiebAb or 0) then
							z.hieb = t
							best.hiebAb = t + (w.gnade or 0)
							if z.a == 4 or z.a == 7 then
								if rnd() < 0.85 - best.s.mut * 0.4 then best.hp -= w.hieb * 2 best.letzter = t end
								table.remove(zs, zi)
								continue
							end
							best.hp -= w.hieb * z.A.dmg
							best.letzter = t
						end
					end
					if bd > 2.5 and t > (z.v0 or 0) then
						local v = z.v * DT / bd
						z.x += (best.x - z.x) * v z.z += (best.z - z.z) * v
					end
					if z.a == 8 and t >= (z.puls or 0) then
						z.puls = t + 3
						for _, y in zs do if y ~= z and (y.x - z.x) ^ 2 + (y.z - z.z) ^ 2 < 200 then y.hp = math.min(y.max, y.hp + 0.12 * y.max) end end
					end
				end
				-- Spieler
				local einer = false
				for _, p in ps do
					if p.lebt and p.hp <= 0 then
						p.lebt = false p.tode += 1 p.wieder = t + 30
					end
					if not p.lebt and t >= p.wieder then p.lebt = true p.hp = p.max p.schutz = t + 1.6 p.x, p.z = rnd(-80, 80), rnd(-45, 45) end
					if p.lebt then einer = true end
				end
				if not einer then
					if akkus <= 0 then
						table.insert(info, string.format("%d:%.0f", r, t - t0))
						return r, t, info, ps, kills, akkus
					end
					akkus -= 1
					local wer = ps[1]
					for _, p in ps do if p.wieder > wer.wieder then wer = p end end
					wer.lebt = true wer.hp = wer.max wer.schutz = t + W.AKKU.schutz
					for _, z in zs do
						local dx, dz = z.x - wer.x, z.z - wer.z
						local d = math.max(0.5, math.sqrt(dx * dx + dz * dz))
						if d < W.AKKU.stoss and not z.boss then z.x, z.z = wer.x + dx / d * W.AKKU.stoss, wer.z + dz / d * W.AKKU.stoss end
					end
				end
				for _, p in ps do
					if not p.lebt then continue end
					local s = p.s
					minHp = math.min(minHp, p.hp / p.max)
					if t - p.letzter > 5 then p.hp = math.min(p.max, p.hp + 9 * DT) end
					if p.hp < p.max * 0.45 and p.art ~= "anf" and p.punkte >= Laden.reparatur(r) and rnd() < 0.05 then p.punkte -= Laden.reparatur(r) p.hp = p.max end
					if t >= p.zielAb then
						p.zielAb = t + 0.2
						local best, bd = nil, s.weit
						for _, z in zs do
							if t < z.ab then continue end
							local d = math.sqrt((p.x - z.x) ^ 2 + (p.z - z.z) ^ 2)
							if d <= z.sicht and d <= p.w.reichweite then
								if z == p.ziel then d *= 0.8 end
								if d < bd then best, bd = z, d end
							end
						end
						if best ~= p.ziel then p.ziel, p.zielSeit = best, t end
					end
					if t >= p.denkAb then
						p.denkAb = t + s.denk
						local nd = 1e9
						for _, z in zs do nd = math.min(nd, math.sqrt((p.x - z.x) ^ 2 + (p.z - z.z) ^ 2)) end
						p.rx, p.rz, p.rennt = 0, 0, false
						if nd < s.nah then
							if rnd() < s.mut then
								local bw = -1e9
								for i = 0, 11 do
									local a = i * math.pi / 6
									local cx, cz = math.cos(a), math.sin(a)
									local dx, dz = math.clamp(p.x + cx * 9, -BX, BX), math.clamp(p.z + cz * 9, -BZ, BZ)
									local wert = rnd() * 5 - ((dx / 112) ^ 4 + (dz / 63) ^ 4) * 8 -- (Zufall: Wände, die es hier nicht gibt)
									if rnd() < WAND then wert -= 60 end -- dort steht etwas im Weg
									for _, z in zs do
										local d = math.sqrt((dx - z.x) ^ 2 + (dz - z.z) ^ 2)
										if d < 45 then wert -= 260 / math.max(3, d) ^ 1.15 end
									end
									if wert > bw then bw = wert p.rx, p.rz = cx, cz end
								end
								p.rennt = nd < 7 and s.mut > 0.8
							elseif rnd() < 0.5 then local a = rnd() * 6.28 p.rx, p.rz = math.cos(a), math.sin(a) end
						elseif not p.ziel and nd < 1e8 and nd > 35 and rnd() < s.mut then
							for _, z in zs do
								local d = math.sqrt((p.x - z.x) ^ 2 + (p.z - z.z) ^ 2)
								if d == nd then p.rx, p.rz = (z.x - p.x) / d, (z.z - p.z) / d end
							end
						end
					end
					local v = 16.9 * p.w.spd * (if p.rennt then 1.3 else 1) * DT * LAHM
					p.x, p.z = math.clamp(p.x + p.rx * v, -BX, BX), math.clamp(p.z + p.rz * v, -BZ, BZ)
					if p.lade > 0 then if t >= p.lade then p.lade = 0 p.ammo = p.w.mag end end
					while p.ziel and p.ziel.hp > 0 and not p.rennt and p.lade == 0 and t - p.zielSeit >= s.seh and t >= p.naechst do
						p.naechst = math.max(p.naechst, t - DT) + 1 / p.w.rate / s.feuer
						p.ammo -= 1
						if p.ammo <= 0 then p.lade = t + p.w.reload end
						if rnd() < s.treffer then
							local kopf = rnd() < s.kopf
							local z = p.ziel
							local dmg = p.w.dmg * p.w.count * (if kopf then R.KOPF else 1) * Laden.kraft(p.st.kraft or 0)
							if z.A.front and not kopf and rnd() < 0.75 then dmg *= z.A.front end
							dmg = math.min(dmg, z.hp)
							z.hp -= dmg
							p.schaden += dmg
							p.punkte += 10 * w.punkteMal
							treffer += 1
							if z.hp <= 0 then
								p.punkte += ((if kopf then 100 else 60) + (z.A.pts or 0)) * w.punkteMal
								p.k = (p.k or 0) + 1
								kills += 1
								local i = table.find(zs, z)
								if i then table.remove(zs, i) end
								if z.boss then for _, q in ps do q.punkte += z.A.lohn end akkus = math.min(W.AKKU.max, akkus + 1) end
								if z.a == 7 then for _, y in zs do if (y.x - z.x) ^ 2 + (y.z - z.z) ^ 2 < 100 then y.hp -= y.max * 0.5 end end for i = #zs, 1, -1 do if zs[i].hp <= 0 then table.remove(zs, i) kills += 1 end end end
							end
						end
						if p.lade > 0 then break end
					end
				end
			end
			for _, p in ps do p.punkte += W.bonus(r) end
			local ks, st, tode = 0, ps[1].st, 0
			for _, p in ps do ks += p.punkte tode += p.tode end
			info[r] = { sek = t - t0, zeit = t, kraft = st.kraft or 0, panzer = st.panzer or 0, akkus = akkus, hp = minHp, tode = tode, kills = kills, geld = ks }
		end
		return r + 1, t, info, ps, kills, akkus
	end
	return function(art: string, np: number, hoechstens: number, saat: number): (number, number, any)
		math.randomseed(saat)
		local r, t, info = spiel(art, np, hoechstens, 7200)
		return r, t, info
	end
end
