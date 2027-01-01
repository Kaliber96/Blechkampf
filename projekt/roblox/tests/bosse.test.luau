-- ===== Bosse der Zombies (tests/bosse.sh) =====
-- 1) Plan und Härte   2) Teile und ehrliche Trefferflächen   3) Jede Fähigkeit trifft nur in ihrer Warnfläche   4) Ausweichen geht   5) Nie festhängen (alle Karten)
-- 6) Tod und Match-Ende mitten in jeder Fähigkeit   7) Schaden am Boss (Schirm, offener Kern, Rakete, im Sprung)   8) Zwei Bosse zugleich
-- 9) Haldentitan: Arme abschießen, drei Phasen   10) Glut am Boden und Hitze
M.studio = true
local V3 = M.Vector3
local D, Netz, Karten, Kampf, Bosse, BB = holen("shared/Daten"), holen("shared/Netz"), holen("server/Karten"), holen("server/Kampf"), holen("server/Bosse"), holen("shared/BossBau")
local NUR = NUR_TEIL -- nur ein Abschnitt (tests/bosse.sh, TEIL=<Zahl>)
M.karte = function() return Karten.ordner end
local function abschnitt(nr: number, name: string, f: () -> ())
	if NUR and NUR ~= nr then return end
	local ab = os.clock()
	local gut, warum = xpcall(f, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not gut then pruefe("Abschnitt „" .. name .. "“ läuft durch", false, warum) end
	fehlerZeigen(name)
	Kampf.laeuft = false
	Kampf.alleWeg()
	for i = #Kampf.liste, 1, -1 do Kampf.entfernen(Kampf.liste[i]) end
	local _ = ab
end
local IDS = {}
for id in Bosse.ARTEN do table.insert(IDS, id) end
table.sort(IDS)
local function sortiert(t: any): { string }
	local l = {}
	for n in t do table.insert(l, n) end
	table.sort(l)
	return l
end

-- Der Spieler vor dem Bildschirm (für die Bild-Module)
M.spieler("Ich", 7000, true)
local Leistung, Bossbild, Flaeche, Bosseffekt = holen("client/Leistung"), holen("client/Bossbild"), holen("client/Bossflaeche"), holen("client/Bosseffekt")
Leistung.stufe = 3
Bossbild.start()
Kampf.start()

-- Alles mitschreiben: Warnflächen, Meldungen, Treffer der Bosse
local flaechen, taten, tode, treffer = {}, {}, {}, {}
Netz.holen("Effekt").OnClientEvent:Connect(function(art, e)
	if art == "bossflaeche" then table.insert(flaechen, { f = e, zeit = M.jetzt() })
	elseif art == "bosstat" then table.insert(taten, e)
	elseif art == "bosstod" then table.insert(tode, e) end
end)
local schadenEcht = Kampf.schaden
Kampf.schaden = function(z, betrag, von, kopf: any, pos: any, opt: any, ...)
	if von and von.zombie and not z.zombie then table.insert(treffer, { z = z, betrag = betrag, glut = opt ~= nil and opt.glut == true, von = von, zeit = M.jetzt(), pos = z.wurzel.Position }) end
	return schadenEcht(z, betrag, von, kopf, pos, opt, ...)
end
local function leeren()
	table.clear(flaechen) table.clear(taten) table.clear(tode) table.clear(treffer)
end
local function leereKarte(teile: any, w: number?, h: number?)
	Kampf.laeuft = false
	Kampf.alleWeg()
	for i = #Kampf.liste, 1, -1 do Kampf.entfernen(Kampf.liste[i]) end
	Karten.bauen(1, { w = w or 200, h = h or 160, th = "hall", n = "Bosse", parts = teile })
	Kampf.modus = "zm"
	Kampf.laeuft = true
	Kampf.beiRuf = function() end
	Kampf.beiTod = function() end
	leeren()
end
local nummer = 7100
local function mensch(ort: any): any
	nummer += 1
	local k = Kampf.neu({ name = "M" .. nummer, spieler = M.spieler("M" .. nummer, nummer) })
	k.ups = {}
	Kampf.aufstellen(k, ort)
	k.schutzBis, k.hp = 0, 1e6
	return k
end
local function boss(id: string, ort: any, welle: number?): any
	local k = Kampf.neu({ name = Bosse.ARTEN[id].n, zombie = true, art = id })
	k.welle, k.maxHp, k.tempo, k.hieb = welle or 30, 1e5, 14 * Bosse.ARTEN[id].tempo, 20
	Kampf.aufstellen(k, ort)
	return k
end
-- Genau diese Fähigkeit, sofort (2 = in Phase 2)
local function nurTat(k: any, name: string, phase: number?)
	local bis = M.jetzt() + 1
	while not k.b and M.jetzt() < bis do M.lauf(0.03) end
	local b = k.b
	b.start, b.pause = 0, 0
	if phase and phase >= 2 then b.phase = phase k.figur:SetAttribute("Phase", phase) end
	for n in Bosse.TATEN[k.art] do b.ab[n] = if n == name then 0 else math.huge end
	b.festSeit = math.huge
	if name == "ueberhitzen" then b.hitze = 9 end
	if name == "schwanzhieb" then b.blick = b.blick * -1 end -- nur, wenn jemand hinter ihm steht
	if name == "haldenbeben" and (phase or 1) == 1 then b.arme = {} end -- in Phase 1 nur, wenn alle Arme ab sind
	return b
end

-- Was er gerade tut, erst zu Ende bringen (sonst misst man die falsche Fähigkeit)
local function ausklingen(k: any)
	local b = nurTat(k, "keine")
	local bis = M.jetzt() + 14
	while b.co and M.jetzt() < bis do M.lauf(0.03, function() for _, x in Kampf.liste do if not x.zombie then x.hp = 1e6 end end end) end
	M.lauf(6)
end

abschnitt(1, "Plan und Härte", function()
	local falsch = {}
	local soll = { [10] = "koenig", [20] = "koenig", [30] = "saege", [35] = "magnet", [40] = "hornisse", [45] = "ofen", [50] = "drache", [75] = "drache", [100] = "titan" }
	for r = 1, 400 do
		local a, b = Bosse.fuerWelle(r)
		local da = r == 10 or r == 20 or (r >= 30 and r % 5 == 0)
		if (a ~= nil) ~= da or (a and not Bosse.ARTEN[a]) or (b and not Bosse.ARTEN[b]) or (a and a == b) or (b and not a) or (soll[r] and a ~= soll[r]) then table.insert(falsch, r .. ":" .. tostring(a) .. "/" .. tostring(b)) end
	end
	pruefe("Plan: Boss nur in Welle 10, 20 und ab 30 alle fünf; 10 und 20 der Schrottkönig, dann Sägewalze, Magnetkoloss, Schrotthornisse, Glutofen, Schrottdrache (50); Welle 100 der Haldentitan", #falsch == 0, table.concat(falsch, " "))
	pruefe("Plan: Welle 75 bringt zwei Bosse, die Wellen 30 bis 70 je einen", select(2, Bosse.fuerWelle(75)) ~= nil and (function() for r = 30, 70, 5 do if select(2, Bosse.fuerWelle(r)) then return false end end return true end)())
	local vor, auf = 0, true
	for r = 1, 300 do
		local s = Bosse.stufe(r)
		if s < vor then auf = false end
		vor = s
	end
	pruefe("Härte: steigt nie zurück, Welle 10 hat weniger als die Hälfte von Welle 30, Ende bei 1,7", auf and Bosse.stufe(10) <= 0.5 * Bosse.stufe(30) and Bosse.stufe(300) == 1.7)
	pruefe("Leben: Kommen zwei zugleich, hat jeder weniger als allein", Bosse.leben("saege", 75, true) < Bosse.leben("saege", 75))
	-- Hinweis über dem Lebensbalken
	Bosse.angaben({ { name = "A", maxHp = 10, hp = 4.2 }, { name = "B", maxHp = 20, hp = 20 } })
	local zwei = workspace:GetAttribute("BossName") == "A" and workspace:GetAttribute("BossLeben") == 5 and workspace:GetAttribute("Boss2Name") == "B"
	Bosse.angaben({})
	pruefe("Lebensbalken: Angaben für zwei Bosse, danach wieder leer", zwei and workspace:GetAttribute("BossName") == nil and workspace:GetAttribute("Boss2Leben") == nil)
end)

-- Strahl gegen einen Quader (gedreht): Entfernung oder nil
local function quader(cf: any, g: any, von: any, dir: any): number?
	local p, d = cf:PointToObjectSpace(von), cf:VectorToObjectSpace(dir)
	local a, e = 0, 1e9
	for _, n in { "X", "Y", "Z" } do
		local h = g[n] / 2
		if math.abs(d[n]) < 1e-9 then
			if math.abs(p[n]) > h then return nil end
		else
			local t1, t2 = (-h - p[n]) / d[n], (h - p[n]) / d[n]
			if t1 > t2 then t1, t2 = t2, t1 end
			a, e = math.max(a, t1), math.min(e, t2)
			if a > e then return nil end
		end
	end
	return a
end
local function zylinder(cf: any, g: any, von: any, dir: any): number?
	local p, d = cf:PointToObjectSpace(von), cf:VectorToObjectSpace(dir)
	local r = math.min(g.Y, g.Z) / 2
	local A, B, C = d.Y * d.Y + d.Z * d.Z, 2 * (p.Y * d.Y + p.Z * d.Z), p.Y * p.Y + p.Z * p.Z - r * r
	local a, e = 0, 1e9
	if A > 1e-9 then
		local q = B * B - 4 * A * C
		if q < 0 then return nil end
		a, e = math.max(0, (-B - math.sqrt(q)) / (2 * A)), (-B + math.sqrt(q)) / (2 * A)
	elseif C > 0 then return nil end
	local h = g.X / 2
	if math.abs(d.X) < 1e-9 then
		if math.abs(p.X) > h then return nil end
	else
		local t1, t2 = (-h - p.X) / d.X, (h - p.X) / d.X
		if t1 > t2 then t1, t2 = t2, t1 end
		a, e = math.max(a, t1), math.min(e, t2)
	end
	return if a <= e then a else nil
end
local function kugel(cf: any, g: any, von: any, dir: any): number?
	local v = von - cf.Position
	local r = math.min(g.X, g.Y, g.Z) / 2
	local b = v:Dot(dir)
	local q = b * b - (v:Dot(v) - r * r)
	return if q < 0 then nil else -b - math.sqrt(q)
end
-- Wo eine Trefferfläche wirklich ist: Die Nachbildung bewegt geschweißte Teile nicht mit, also hier die Formel von Roblox (Part0 · C0 · Transform · C1⁻¹)
local function lageVon(t: any): any
	local g = t:FindFirstChildOfClass("Motor6D")
	return if g and g.Part0 then g.Part0.CFrame * g.C0 * g.Transform * g.C1:Inverse() else t.CFrame
end
local function trifft(t: any, von: any, dir: any): number?
	local g, cf = t.Size, lageVon(t)
	if t.ClassName == "Part" and t.Shape == M.Enum.PartType.Ball then return kugel(cf, g, von, dir) end
	if t.ClassName == "Part" and t.Shape == M.Enum.PartType.Cylinder then return zylinder(cf, g, von, dir) end
	return quader(cf, g, von, dir)
end

abschnitt(2, "Teile und Trefferflächen", function()
	for _, id in IDS do
		local z = {}
		for s = 1, 3 do z[s] = #select(2, BB.bild(id, s)) end
		pruefe(Bosse.ARTEN[id].n .. ": höchstens 80 / 140 / 220 Teile auf Niedrig / Mittel / Hoch", z[1] <= 80 and z[2] <= 140 and z[3] <= 220 and z[1] >= 25, z[1] .. " / " .. z[2] .. " / " .. z[3])
	end
	leereKarte({})
	for i, id in IDS do
		local ziel = mensch(V3.new(0, 3.2, -30))
		local k = boss(id, V3.new(0, 3.4, 0))
		local nichts, daneben, gesamt = 0, 0, 0
		local schlimm = ""
		for _, lage in { "steht", "läuft", "schlägt" } do
			if lage == "läuft" then M.lauf(3.2) end
			if lage == "schlägt" then
				nurTat(k, sortiert(Bosse.TATEN[id])[1])
				M.lauf(1.1)
			elseif lage == "steht" then M.lauf((Bosse.ARTEN[id].auftritt or Bosse.AUFTRITT) + 0.4) end
			local fig = Bossbild.liste[k.figur] or (function() for _, b in Bossbild.liste do if b.figur == k.figur then return b end end return nil end)()
			assert(fig, "kein Bild")
			local sicht, zonen = {}, {}
			for _, t in fig.teile do
				if t.t.Transparency < 0.6 then table.insert(sicht, t.t) end
			end
			for _, t in k.figur:GetChildren() do
				if t:IsA("BasePart") and t ~= k.wurzel then table.insert(zonen, t) end
			end
			local mitte = k.wurzel.Position + V3.new(0, k.trefferHoch, 0)
			local gross = math.max(1, BB.weite(id) / 7) -- großer Boss: gröberes Raster, weiter weg
			for w = 0, 5 do
				local a = w * math.pi / 3
				local von = mitte + V3.new(math.sin(a) * 26 * gross, -2, math.cos(a) * 26 * gross)
				local quer = V3.new(math.cos(a), 0, -math.sin(a))
				for x = -7, 7 do
					for y = -7, 7 do
						local dir = (mitte + quer * x * 0.8 * gross + V3.new(0, y * 0.8 * gross, 0) - von).Unit
						local s, o = false, false
						for _, t in sicht do if trifft(t, von, dir) then s = true break end end
						for _, t in zonen do if trifft(t, von, dir) then o = true break end end
						if s or o then gesamt += 1 end
						if s and not o then nichts += 1 end
						if o and not s then daneben += 1 end
					end
				end
			end
			schlimm = lage
		end
		pruefe(Bosse.ARTEN[id].n .. ": Trefferflächen passen zum Bild (Stehen, Laufen, Schlagen; rundum gesehen)", nichts / gesamt < 0.17 and daneben / gesamt < 0.12,
			string.format("sichtbar ohne Treffer %.0f %%, Treffer ohne Bild %.0f %% von %d Blicken", 100 * nichts / gesamt, 100 * daneben / gesamt, gesamt))
		Kampf.entfernen(k)
		Kampf.entfernen(ziel)
		M.lauf(0.3)
		local _ = { i, schlimm }
	end
end)

-- Steht dieser Treffer in einer Fläche, die lange genug vorher da war und gerade zuschlägt?
local function gewarnt(t: any): (boolean, number)
	local warn = 0
	for _, x in flaechen do
		local f = x.f
		if f.boss == t.von.id and BB.drin(f, t.pos, 0) then
			local seit = t.zeit - x.zeit
			if seit >= f.sek - 0.07 and seit <= f.sek + (f.halt or 0) + 0.4 then warn = math.max(warn, f.sek) end
		end
	end
	return warn > 0, warn
end

abschnitt(3, "Treffer nur in der Warnfläche", function()
	for _, id in IDS do
		for _, name in sortiert(Bosse.TATEN[id]) do
			for phase = 1, #BB.phasen(id) + 1 do
				local tat = Bosse.TATEN[id][name]
				if phase < (tat.phase or 1) then continue end
				leereKarte({ { 118, 60, 3, 8, 0, 12 }, { 70, 96, 8, 3, 0, 12 } })
				local k = boss(id, V3.new(0, 3.4, 0), 40)
				local weit = math.clamp((math.max(tat.nah, 6) + math.min(tat.weit, 60)) / 2, tat.nah + 2, 66)
				local ziel = mensch(V3.new(0, 3.2, -weit))
				local leute = { ziel }
				if name ~= "sprung" then
					for _ = 1, 45 do
						local w, d = math.random() * math.pi * 2, weit + math.random() * 34
						table.insert(leute, mensch(V3.new(math.sin(w) * d, 3.2, math.cos(w) * d)))
					end
				else
					for _ = 1, 25 do
						local w, d = math.random() * math.pi * 2, 1 + math.random() * 18
						table.insert(leute, mensch(V3.new(math.sin(w) * d, 3.2, math.min(-weit + math.cos(w) * d, -tat.nah - 1))))
					end
				end
				-- Zwei Anker fliegen links und rechts am Ziel vorbei: in jede Bahn einen stellen, sonst hängt es am Zufall, ob jemand dort steht
				if name == "ankerwurf" then for _, w in { -0.3, 0.3 } do table.insert(leute, mensch(V3.new(math.sin(w) * 20, 3.2, -math.cos(w) * 20))) end end
				if name ~= "sprung" and tat.nah == 0 then
					for _ = 1, 20 do
						local w, d = math.random() * math.pi * 2, 4 + math.random() * 10
						table.insert(leute, mensch(V3.new(math.sin(w) * d, 3.2, math.cos(w) * d)))
					end
				end
				leeren()
				local b = nurTat(k, name, phase)
				local bis = M.jetzt() + 14
				local lief = false
				while M.jetzt() < bis do
					M.lauf(0.06)
					if b.tat == name then
						lief = true
						b.ab[name] = math.huge
					elseif lief then break end
				end
				M.lauf(0.5)
				local ohne, kurz, zuviel = 0, 0, 0
				for _, t in treffer do
					local ok, warn = gewarnt(t)
					if not ok then ohne += 1 elseif warn < 1 then kurz += 1 end
					if t.betrag > Bosse.HOECHSTENS + 0.01 then zuviel += 1 end
				end
				-- umgekehrt: Wer am Schluss mitten in einem Kreis steht (und keine Wand dazwischen hat), wird auch getroffen
				local vergessen = 0
				for _, x in flaechen do
					if x.f.form == "kreis" and x.f.boss == k.id and M.jetzt() - x.zeit > x.f.sek + 0.2 then
						for _, m in leute do
							local von = x.f.pos + V3.new(0, 2.5, 0)
							if BB.drin(x.f, m.wurzel.Position, 1.2) and not Kampf.gedeckt(von, m.wurzel.Position - von) then
								local da = false
								for _, t in treffer do if t.z == m then da = true end end
								if not da then vergessen += 1 end
							end
						end
					end
				end
				-- Aus der Mitte heraus muss man es schaffen: 12,5 Studs je Sekunde, eine halbe Sekunde Schreck
				local eng = 0
				for _, x in flaechen do
					if x.f.boss == k.id and BB.ausweg(x.f) > 12.5 * (x.f.sek - 0.5) + 0.01 then eng += 1 end
				end
				local greift = name ~= "ruf" and name ~= "polschild" and name ~= "ueberhitzen" and name ~= "weckruf"
				pruefe(string.format("%s, %s%s: trifft nur in der gemalten Fläche, mindestens 1 s vorher gewarnt", Bosse.ARTEN[id].n, name, if phase >= 2 then " (Phase " .. phase .. ")" else ""),
					lief and eng == 0 and ohne == 0 and kurz == 0 and zuviel == 0 and vergessen == 0 and (not greift or #treffer > 0) and (greift or #treffer == 0),
					string.format("%d Treffer, %d ohne Warnung, %d zu kurz gewarnt, %d vergessen, %d zu stark, %d zu groß zum Weglaufen, lief %s", #treffer, ohne, kurz, vergessen, zuviel, eng, tostring(lief)))
			end
		end
	end
	fehlerZeigen("Fähigkeiten")
end)

-- Ein Spieler, der ausweicht wie ein Mensch am Handy: sieht jede Fläche erst nach 0,4 s, läuft mit 16,9 Studs je Sekunde
local TEMPO, SEHEN = 16.9, 0.4
local function ausweichen(m: any, b: any)
	local jetzt = M.jetzt()
	local nah = {}
	for i = #flaechen, 1, -1 do
		local x = flaechen[i]
		local ende = x.zeit + x.f.sek + (x.f.halt or 0) + 0.15
		if jetzt > ende then
			if jetzt > ende + 3 then break end
		elseif jetzt - x.zeit >= SEHEN then table.insert(nah, x) end
	end
	local p = m.wurzel.Position
	local function schlimm(dir: any): number
		local s = 0
		for _, x in nah do
			local a, e = x.zeit + x.f.sek - jetzt, x.zeit + x.f.sek + (x.f.halt or 0) + 0.1 - jetzt
			for t = math.max(0, a), math.max(0, e), 0.12 do
				if BB.drin(x.f, p + dir * TEMPO * t, -0.6) then s += 1 end
			end
			if BB.drin(x.f, p + dir * TEMPO * math.max(0, e), -0.6) then s += 1 end
		end
		return s
	end
	-- nicht in Mauern rechnen
	local best, bw = V3.zero, schlimm(V3.zero)
	if bw > 0 then
		for i = 0, 15 do
			local w = i * math.pi / 8
			local dir = V3.new(math.sin(w), 0, math.cos(w))
			local q = p + dir * 9
			if math.abs(q.X) > 96 or math.abs(q.Z) > 76 then continue end
			local s = schlimm(dir)
			if s < bw - 0.5 then best, bw = dir, s end
		end
	end
	if best.Magnitude < 0.1 and #nah == 0 then
		-- sonst: auf Abstand 18 zum Boss bleiben und kreisen
		local v = p - b.wurzel.Position
		v = V3.new(v.X, 0, v.Z)
		local d = math.max(0.1, v.Magnitude)
		local r = v / d
		best = r * (if d < 16 then 1 elseif d > 24 then -1 else 0) + V3.new(-r.Z, 0, r.X) * 0.6
		if math.abs(p.X) > 80 or math.abs(p.Z) > 60 then best = V3.new(-p.X, 0, -p.Z) end
		if best.Magnitude > 0.1 then best = best.Unit end
	end
	m.hum.WalkSpeed = TEMPO
	m.hum:Move(best)
end

abschnitt(4, "Ausweichen", function()
	for _, id in IDS do
		local n, sek, wer = 0, 0, {}
		local verschieden = {}
		for lauf = 1, 2 do
			leereKarte({})
			local k = boss(id, V3.new(0, 3.4, 0), if lauf == 1 and id == "koenig" then 10 elseif lauf == 1 then 30 else 100)
			local m = mensch(V3.new(0, 3.2, -28))
			local ab = M.jetzt()
			M.lauf(75, function()
				ausweichen(m, k)
				if M.jetzt() - ab > 34 and k.b and k.b.phase == 1 then k.hp = k.maxHp * 0.4 end
				if M.jetzt() - ab > 34 and k.hp > k.maxHp / 2 then k.hp = k.maxHp * 0.4 end
				if M.jetzt() - ab > 52 and BB.phasen(id)[2] and k.hp > k.maxHp * 0.22 then k.hp = k.maxHp * 0.22 end
			end)
			sek += 75
			-- Glut am Boden ist kein Treffer des Bosses, sondern Feuer, in dem jemand steht: steht in der Liste, zählt aber nicht
			for _, t in treffer do
				if not t.glut then n += 1 end
				table.insert(wer, string.format("%s:%.0f%s", if t.von.b then tostring(t.von.b.tat) else "?", t.betrag, if t.glut then " Glut" else ""))
			end
			for _, e in taten do verschieden[e.tat] = (verschieden[e.tat] or 0) + 1 end
		end
		local zahl, alle = 0, {}
		for t, z in verschieden do
			zahl += z
			table.insert(alle, t .. " " .. z)
		end
		table.sort(alle)
		-- (bis zum 31.12. höchstens zweimal; seitdem zielen die Bosse voraus und werfen etwas hinterher, sie sollen ab und zu treffen: tests/bossdruck.sh)
		pruefe(Bosse.ARTEN[id].n .. ": Wer jeder Fläche ausweicht (0,4 s Schrecksekunde), wird in 150 Sekunden höchstens fünfmal getroffen; der Boss greift dabei ständig an", n <= 5 and zahl >= (if id == "koenig" then 14 elseif id == "titan" then 16 else 20),
			n .. " Treffer " .. table.concat(wer, ",") .. "; " .. table.concat(alle, ", "))
	end
end)

abschnitt(5, "Nie festhängen", function()
	Bosse.DUETT = false
	local schlimm, wo, mauer, mauerWo, sprungZahl, laeufe = 0, "", 0, "", 0, 0
	for nr = 1, #D.KARTEN do
		Kampf.laeuft = false
		Kampf.alleWeg()
		for i = #Kampf.liste, 1, -1 do Kampf.entfernen(Kampf.liste[i]) end
		Karten.bauen(nr)
		Kampf.modus, Kampf.laeuft = "zm", true
		Kampf.beiRuf, Kampf.beiTod = function() end, function() end
		leeren()
		local m = mensch(Karten.startpunkt())
		local bs = {}
		for _, id in IDS do
			local k = boss(id, Bosse.startort(Karten.randpunkt()), 30)
			table.insert(bs, { k = k, pos = k.wurzel.Position, seit = M.jetzt() + 4, m = 0, name = id })
		end
		local wechsel = M.jetzt() + 13
		M.lauf(52, function()
			local jetzt = M.jetzt()
			m.hp = 1e6
			if jetzt > wechsel then
				wechsel = jetzt + 13
				m.figur:PivotTo(M.CFrame.new(Karten.startpunkt()))
				for _, x in bs do x.seit = math.max(x.seit, jetzt) end
			end
			for _, x in bs do
				local p = x.k.wurzel.Position
				local d = (m.wurzel.Position - p).Magnitude
				if (p - x.pos).Magnitude > 2.5 or d < Bosse.ARTEN[x.name].nah + 10 or (x.k.b and x.k.b.tat) then
					x.pos, x.seit = p, math.max(x.seit, jetzt)
				elseif jetzt - x.seit > schlimm then
					schlimm, wo = jetzt - x.seit, string.format("%s auf %s bei %.0f / %.0f", x.name, D.KARTEN[nr].n, p.X, p.Z)
				end
				if Karten.imMauerwerk(p) or p.Y > 6 or p.Y < 1 then x.m += 1 else x.m = 0 end
				if x.m > mauer then mauer, mauerWo = x.m, string.format("%s auf %s bei %.0f / %.1f / %.0f", x.name, D.KARTEN[nr].n, p.X, p.Y, p.Z) end
			end
		end)
		laeufe += #bs
		for _, e in taten do if e.tat == "sprung" then sprungZahl += 1 end end
	end
	Bosse.DUETT = true
	pruefe("Alle " .. #D.KARTEN .. " Karten, jeder Boss 52 s: keiner steht länger als 4 s fern vom Ziel auf einem Fleck", schlimm <= 4 and laeufe == #D.KARTEN * #IDS, string.format("längstens %.1f s (%s), %d Läufe, %d Sprünge", schlimm, wo, laeufe, sprungZahl))
	pruefe("… und keiner steckt länger als 0,3 s in einer Mauer oder über dem Boden", mauer <= 10, mauer .. " Bilder, " .. mauerWo)
end)

abschnitt(6, "Tod und Match-Ende mitten in der Fähigkeit", function()
	local rest, traf, meldung, attr, zahl = {}, {}, {}, {}, 0
	for _, id in IDS do
		for _, name in sortiert(Bosse.TATEN[id]) do
			for _, wie in { "tod", "ende" } do
				local tat = Bosse.TATEN[id][name]
				leereKarte({})
				local k = boss(id, V3.new(0, 3.4, 0), 40)
				local weit = math.clamp(tat.nah + 3, 7, 70)
				for i = -2, 2 do mensch(V3.new(i * 2, 3.2, -weit)) end
				local b = nurTat(k, name, math.max(2, tat.phase or 1))
				local bis = M.jetzt() + 4
				while b.tat ~= name and M.jetzt() < bis do M.lauf(0.03) end
				local ort = id .. "/" .. name .. "/" .. wie
				if b.tat ~= name then table.insert(meldung, ort .. " fing nicht an") continue end
				M.lauf(0.9)
				table.clear(treffer)
				zahl += 1
				if wie == "tod" then Kampf.tot(k, Kampf.liste[1], false) else Kampf.laeuft = false end
				M.lauf(0.3)
				if #Flaeche.da > 0 or #Bosseffekt.fluege > 0 then table.insert(rest, ort .. " noch nach 0,3 s: " .. #Flaeche.da .. " Flächen, " .. #Bosseffekt.fluege .. " Geschosse") end
				M.lauf(4.7)
				if #treffer > 0 then table.insert(traf, ort) end
				local bilder = 0
				for _ in Bossbild.liste do bilder += 1 end
				if #Flaeche.da > 0 or (wie == "tod" and bilder > 0) then table.insert(rest, ort .. " " .. #Flaeche.da .. "/" .. bilder) end
				if wie == "tod" and #tode ~= 1 then table.insert(meldung, ort .. " Tod " .. #tode) end
				if wie == "ende" and (b.co ~= nil or k.figur:GetAttribute("Schirm") or k.figur:GetAttribute("Offen")) then table.insert(attr, ort) end
			end
		end
	end
	pruefe(zahl .. "-mal mitten in einer Fähigkeit gefallen oder Match vorbei: danach trifft nichts mehr", #traf == 0 and zahl >= 30, table.concat(traf, ", "))
	pruefe("… keine Warnfläche und kein Boss bleibt im Bild", #rest == 0, table.concat(rest, ", "))
	pruefe("… der Tod wird genau einmal gemeldet, Schirm und offener Kern sind aus", #meldung == 0 and #attr == 0, table.concat(meldung, ", ") .. table.concat(attr, ", "))
	Kampf.laeuft = false
	Kampf.alleWeg()
	M.lauf(6)
	local bilder = 0
	for _ in Bossbild.liste do bilder += 1 end
	pruefe("Aufräumen: Verschwindet die Figur ohne Tod, verschwindet auch das Bild", bilder == 0, tostring(bilder))
end)

abschnitt(7, "Schaden am Boss", function()
	leereKarte({})
	local k = boss("magnet", V3.new(0, 3.4, 0), 40)
	local vorn, hinten = mensch(V3.new(0, 3.2, -16)), mensch(V3.new(0, 3.2, 24))
	local b = nurTat(k, "polschild")
	local bis = M.jetzt() + 5
	while not b.schild and M.jetzt() < bis do M.lauf(0.03) end
	M.lauf(0.3)
	local function kostet(von: any, kopf: boolean): number
		local vor = k.hp
		schadenEcht(k, 100, von, kopf, k.wurzel.Position)
		return vor - k.hp
	end
	local a, c = kostet(vorn, false), kostet(hinten, false)
	pruefe("Magnetkoloss: Der Schirm hält Kugeln von vorn ab, von hinten nicht", b.schild and a == 0 and c == 100, a .. " und " .. c)
	b.schild = false
	b.offen = true
	local offen = kostet(vorn, true)
	b.offen = false
	pruefe("Offener Kern: Treffer darauf zählen anderthalbfach, sonst nicht", offen == 150 and kostet(vorn, true) == 100 and kostet(vorn, false) == 100, tostring(offen))
	for _, id in IDS do
		leereKarte({})
		local x = boss(id, V3.new(0, 3.4, 0), 40)
		local m = mensch(V3.new(0, 3.2, -30))
		M.lauf(0.6)
		local vor = x.hp
		Kampf.explosion(x.wurzel.Position + V3.new(0, x.trefferHoch, -x.trefferRand), 8, 80, m)
		local innen = vor - x.hp
		vor = x.hp
		Kampf.explosion(x.wurzel.Position + V3.new(0, 0, -30), 8, 80, m)
		pruefe(Bosse.ARTEN[id].n .. ": Rakete am Körper trifft voll, weit weg gar nicht", innen >= 70 and x.hp == vor, string.format("%.0f und %.0f", innen, vor - x.hp))
	end
	-- Schüsse, wie sie der Rechner des Spielers meldet: auf den Körper, auf den Kern, im Sprung, und erfundene daneben
	for _, id in IDS do
		leereKarte({})
		local m = mensch(V3.new(0, 3.2, -36))
		local x = boss(id, V3.new(0, 3.4, 0), 40)
		Kampf.waffeSetzen(m, 1)
		nurTat(x, "keine") -- er greift nicht an (der Schirm hielte Kugeln ab)
		M.lauf((Bosse.ARTEN[id].auftritt or Bosse.AUFTRITT) + 0.8) -- erst nach dem Auftritt: Da fällt mancher Boss noch vom Himmel
		local Schuss = Netz.holen("Schuss")
		local teile = {}
		for _, t in x.figur:GetChildren() do if t:IsA("BasePart") and t ~= x.wurzel and lageVon(t).Position.Y > -3 then table.insert(teile, t) end end -- ein eingezogener Kranarm liegt tief unter der Erde
		local function schuss(t: any, ort: any): number
			local vor = x.hp
			-- Ein Spieler schaut dorthin, wohin er schießt; sonst griffe der Schummel-Schutz (Blickrichtung) statt der Trefferfläche
			local p = m.wurzel.Position
			m.figur:PivotTo(M.CFrame.lookAt(p, V3.new(ort.X, p.Y, ort.Z)))
			Schuss.OnServerEvent:Fire(m.spieler, { { pos = ort, teil = t } })
			M.lauf(0.45)
			return vor - x.hp
		end
		local gut, fehl = 0, {}
		for i, t in teile do
			if i > 12 then break end
			if schuss(t, lageVon(t).Position) > 0 then gut += 1 else table.insert(fehl, t.Name) end
			m.ammo = 30
		end
		local falsch = schuss(teile[1], x.wurzel.Position + V3.new(0, x.trefferHoch + 14, 0)) -- hoch darüber: So weit weg war er auch in den letzten 0,7 s nie (seine Spur zählt mit)
		m.ammo = 30
		local bb = nurTat(x, "sprung")
		x.figur:PivotTo(M.CFrame.new(40, 2.4, 0))
		Kampf.aufstellen(m, V3.new(35 - Bosse.TATEN[id].sprung.nah, 3.2, 0))
		m.schutzBis, m.hp = 0, 1e6
		Kampf.waffeSetzen(m, 1)
		local ende = M.jetzt() + 5
		while not (bb.bogen and M.jetzt() > bb.bogen.ab + 0.35) and M.jetzt() < ende do M.lauf(0.03) end
		local luft = 0
		if bb.bogen then
			local s = bb.bogen
			local u = (M.jetzt() - s.ab) / s.sek
			luft = schuss(teile[1], s.von:Lerp(s.nach, u) + V3.new(0, math.sin(u * math.pi) * (s.hoch or Bosse.BOGEN) + x.trefferHoch + 2.3, 0))
		end
		pruefe(Bosse.ARTEN[id].n .. ": Schüsse auf jede Trefferfläche zählen, auch im Sprung, erfundene daneben nicht", #fehl == 0 and gut >= 4 and falsch == 0 and luft > 0, string.format("%d gut, daneben gezählt %s, erfunden %.0f, im Sprung %.0f", gut, table.concat(fehl, ","), falsch, luft))
	end
end)

abschnitt(8, "Zwei Bosse und Anzeige", function()
	leereKarte({})
	local a, b = boss((Bosse.fuerWelle(75)), V3.new(-30, 3.4, 0), 75), boss(select(2, Bosse.fuerWelle(75)) :: string, V3.new(30, 3.4, 0), 75)
	local ms = { mensch(V3.new(0, 3.2, -28)), mensch(V3.new(0, 3.2, 28)) }
	local balken, teile = 0, 0
	local Anzeige = holen("client/Boss")
	Anzeige.start()
	local schritte = 0
	M.lauf(45, function()
		schritte += 1
		Bosse.angaben({ a, b })
		for _, m in ms do m.hp = 1e6 end
		teile = math.max(teile, Flaeche.zahl())
	end)
	local g = game:GetService("Players").LocalPlayer.PlayerGui:FindFirstChild("Boss")
	if g and g.Enabled then
		for _, k in g:GetChildren() do if k:IsA("Frame") and k.Visible then balken += 1 end end
	end
	local wer = {}
	for _, e in taten do wer[e.nr] = (wer[e.nr] or 0) + 1 end
	pruefe("Zwei Bosse zugleich: beide greifen an, zwei Lebensbalken stehen untereinander", (wer[a.id] or 0) >= 3 and (wer[b.id] or 0) >= 3 and balken == 2, string.format("%d und %d Fähigkeiten, %d Balken", wer[a.id] or 0, wer[b.id] or 0, balken))
	pruefe("… der Vorrat für Warnflächen bleibt unter seiner Grenze", teile <= Flaeche.HOECHSTENS, tostring(teile))
	-- Ein Duett: Es greift immer nur einer an. Keine Fläche des einen ist scharf, während der andere eine malt oder zuschlägt (Glut am Boden darf bleiben)
	local zugleich = 0
	for i, x in flaechen do
		for j = i + 1, #flaechen do
			local y = flaechen[j]
			if x.f.boss ~= y.f.boss and not x.f.glut and not y.f.glut and y.zeit < x.zeit + x.f.sek + (x.f.halt or 0) - 0.05 then zugleich += 1 end
		end
	end
	pruefe("… ihre Angriffe überschneiden sich nie", zugleich == 0 and #flaechen > 10, zugleich .. " von " .. #flaechen .. " Flächen")
	local phaseVor = a.b.phase
	Kampf.tot(b, nil, false)
	Bosse.angaben({ a })
	M.lauf(0.5)
	M.lauf(6)
	pruefe("… fällt einer, wird der andere wütend (nächste Phase)", phaseVor == 1 and a.b.phase == 2, phaseVor .. " " .. a.b.phase)
	pruefe("… fällt einer, bleibt ein Balken", g ~= nil and g.Enabled and g.Karte.Visible and not g.Karte2.Visible)
	Bosse.angaben({})
	M.lauf(0.3)
	pruefe("… ohne Boss verschwindet die Anzeige", g ~= nil and not g.Enabled)
	-- Welle 75 zu überleben geht: ein Spieler, der ausweicht
	leereKarte({})
	local c, d = boss((Bosse.fuerWelle(75)), V3.new(-20, 3.4, 10), 75), boss(select(2, Bosse.fuerWelle(75)) :: string, V3.new(20, 3.4, 10), 75)
	local m = mensch(V3.new(0, 3.2, -28))
	local ab, zahl = M.jetzt(), 0
	M.lauf(90, function()
		local p = m.wurzel.Position
		ausweichen(m, if (c.wurzel.Position - p).Magnitude < (d.wurzel.Position - p).Magnitude then c else d)
		m.hp = 1e6
		if M.jetzt() - ab > 45 then c.hp, d.hp = math.min(c.hp, c.maxHp * 0.4), math.min(d.hp, d.maxHp * 0.4) end
	end)
	for _, e in taten do if e.tat ~= "umbau" then zahl += 1 end end
	local wo = {}
	for _, t in treffer do table.insert(wo, t.von.art .. "/" .. tostring(t.von.b and t.von.b.tat)) end
	pruefe("Zwei Bosse, 90 Sekunden: Wer ausweicht, wird höchstens dreimal getroffen; sie greifen dabei ständig an", #treffer <= 3 and zahl >= 14, #treffer .. " Treffer " .. table.concat(wo, ",") .. ", " .. zahl .. " Fähigkeiten")
	for k in M.verboten or {} do pruefe("Nur erlaubte Eigenschaften", false, tostring(k)) end
end)
abschnitt(9, "Haldentitan: Arme und Phasen", function()
	leereKarte({})
	local k = boss("titan", V3.new(0, 3.4, 0), 100)
	local m = mensch(V3.new(0, 3.2, -26))
	M.lauf(Bosse.ARTEN.titan.auftritt + 0.4)
	Kampf.waffeSetzen(m, 1)
	local b = nurTat(k, "keine")
	-- echter Schuss auf den Arm, wie ihn das Gerät meldet
	local function flaeche(name: string): any
		for _, t in k.figur:GetChildren() do if t.Name == name and lageVon(t).Position.Y > 0 then return t end end
		return nil
	end
	local t = flaeche("Arm_faustL")
	local p, ort = m.wurzel.Position, lageVon(t).Position
	m.figur:PivotTo(M.CFrame.lookAt(p, V3.new(ort.X, p.Y, ort.Z)))
	local vorArm, vorHp = b.arme.faustL, k.hp
	Netz.holen("Schuss").OnServerEvent:Fire(m.spieler, { { pos = ort, teil = t } })
	M.lauf(0.5)
	pruefe("Titan: Ein Schuss auf den Arm kostet den Arm und den Boss gleich viel", vorHp - k.hp > 0 and math.abs((vorArm - b.arme.faustL) - (vorHp - k.hp)) < 0.01 and k.trefferTeil == nil, string.format("Arm %.1f, Boss %.1f", vorArm - b.arme.faustL, vorHp - k.hp))
	local function aufArm(name: string, betrag: number)
		k.trefferTeil = "Arm_" .. name
		schadenEcht(k, betrag, m, false, k.wurzel.Position)
		k.trefferTeil = nil
	end
	k.hp = k.maxHp
	local armLeben = k.maxHp * Bosse.ARTEN.titan.armLeben
	-- mitten im Angriff abgeschossen: Der Angriff bricht ab, er steht vier Sekunden offen da
	ausklingen(k)
	nurTat(k, "saegearm")
	b.arme.saegeR = nil -- damit sicher der linke zuschlägt
	local bis = M.jetzt() + 4
	while b.tat ~= "saegearm" and M.jetzt() < bis do M.lauf(0.03) end
	M.lauf(1.0)
	local malte = #Flaeche.da
	leeren()
	aufArm("saegeL", armLeben * 0.5)
	local halb = k.figur:GetAttribute("Arm_saegeL")
	aufArm("saegeL", armLeben * 0.6)
	M.lauf(0.12)
	local weg = #Flaeche.da
	M.lauf(1.6)
	local bild: any = nil
	for _, x in Bossbild.liste do if x.figur == k.figur then bild = x end end
	pruefe("Titan: Arm im Angriff abgeschossen – die Warnfläche verschwindet, nichts trifft mehr, er steht offen da", malte > 0 and weg == 0 and #treffer == 0 and b.tat == "armab" and b.offen and halb == 2 and k.figur:GetAttribute("Arm_saegeL") == 4,
		string.format("%d → %d Flächen, %d Treffer, Tat %s, Stufe %s", malte, weg, #treffer, tostring(b.tat), tostring(halb)))
	local noch = 0
	for _, x in k.figur:GetChildren() do if x.Name == "Arm_saegeL" and x.CanQuery then noch += 1 end end
	pruefe("Titan: Der abgeschossene Arm fliegt im Bild davon und lässt sich nicht mehr treffen", bild and bild.armAb.saegeL ~= nil and bild.frei[bild.plan.nr.saegeL] ~= nil and noch == 0, tostring(noch))
	M.lauf(3)
	local sicht = 0
	for i, x in bild.teile do if x.d.arm == "saegeL" and x.t.Transparency < 0.95 then sicht += 1 end end
	pruefe("… und ist nach drei Sekunden verschwunden", sicht == 0, tostring(sicht))
	-- ohne Sägen kein Sägearm mehr
	for _, n in { "faustL", "faustR", "rohrL", "rohrR" } do aufArm(n, armLeben * 1.1) M.lauf(0.1) end
	pruefe("Titan: alle sechs Arme lassen sich abschießen", next(b.arme) == nil and k.figur:GetAttribute("Armlos") == 5, tostring(next(b.arme)))
	k.hp = k.maxHp
	for n in Bosse.TATEN.titan do b.ab[n] = 0 end
	M.lauf(6)
	leeren()
	M.lauf(45, function() m.hp = 1e6 end)
	local gab = {}
	for _, e in taten do gab[e.tat] = (gab[e.tat] or 0) + 1 end
	pruefe("Titan ohne Arme: kein Sägearm, keine Fäuste, kein Rohrfeuer mehr, dafür bebt die Halde", not gab.saegearm and not gab.faustregen and not gab.rohrfeuer and (gab.haldenbeben or 0) >= 2, tostring(gab.haldenbeben))
	-- drei Phasen, eine nach der anderen, auch wenn das Leben auf einen Schlag fällt
	leereKarte({})
	k = boss("titan", V3.new(0, 3.4, 0), 100)
	m = mensch(V3.new(0, 3.2, -26))
	M.lauf(Bosse.ARTEN.titan.auftritt + 0.4)
	k.hp = k.maxHp * 0.59
	local folge = { k.b.phase }
	local function warten(sek: number)
		M.lauf(sek, function()
			m.hp = 1e6
			if folge[#folge] ~= k.b.phase then table.insert(folge, k.b.phase) end
		end)
	end
	warten(9)
	local zwei = k.b.phase
	k.hp = k.maxHp * 0.2
	warten(9)
	pruefe("Titan: drei Phasen bei 60 und 25 Prozent; in der letzten bleibt der Kern offen", zwei == 2 and k.b.phase == 3 and #folge == 3 and k.b.dauerOffen == true and k.b.offen, table.concat(folge, ">"))
	local auf = true
	warten(0)
	M.lauf(20, function() m.hp = 1e6 if not k.b.offen then auf = false end end)
	local kern = 0
	for _, e in taten do if e.tat == "kernlicht" then kern += 1 end end
	pruefe("… auch zwischen den Angriffen, und das Kernlicht kommt", auf and kern >= 1, tostring(kern))
	-- Mitten im Umbau zur letzten Phase fällt ein Arm: Der Kern bleibt trotzdem offen, und er wird trotzdem schneller
	leereKarte({})
	k = boss("titan", V3.new(0, 3.4, 0), 100)
	m = mensch(V3.new(0, 3.2, -26))
	M.lauf(Bosse.ARTEN.titan.auftritt + 0.4)
	k.b.phase = 2
	k.hp = k.maxHp * 0.24
	local langsam = k.b.lauf
	local ende = M.jetzt() + 25
	while k.b.tat ~= "umbau" and M.jetzt() < ende do M.lauf(0.03) m.hp = 1e6 end
	M.lauf(0.6)
	local mitten = k.b.tat == "umbau"
	aufArm("faustL", k.maxHp * 0.06)
	M.lauf(6, function() m.hp = 1e6 end)
	local zu = 0
	M.lauf(12, function() m.hp = 1e6 if not k.b.offen then zu += 1 end end)
	pruefe("Titan: Fällt mitten im letzten Umbau ein Arm, bleibt der Kern danach trotzdem offen, und er läuft 1,3-mal so schnell", mitten and k.b.phase == 3 and zu == 0 and math.abs(k.b.lauf / langsam - 1.3) < 1e-6, string.format("%d Bilder zu, Tempo mal %.2f", zu, k.b.lauf / langsam))
	-- Grafikstufe mitten im Kampf umstellen
	Leistung.stufe = 1
	M.lauf(0.5)
	local wenig = 0
	for _, x in Bossbild.liste do wenig = #x.teile end
	Leistung.stufe = 3
	M.lauf(0.5)
	pruefe("Titan: Auf Niedrig umgestellt hat er höchstens 80 Teile und läuft weiter", wenig > 0 and wenig <= 80, tostring(wenig))
	-- Striche am Lebensbalken
	local Anzeige = holen("client/Boss")
	if NUR then Anzeige.start() end
	Bosse.angaben({ k })
	M.lauf(0.5)
	local g = game:GetService("Players").LocalPlayer.PlayerGui:FindFirstChild("Boss")
	local s1, s2 = g and g:FindFirstChild("Haelfte", true), g and g:FindFirstChild("Strich2", true)
	pruefe("Lebensbalken: beim Titan zwei Striche, dort wo er sich umbaut", s1 and s2 and s1.Visible and s2.Visible and math.abs(s1.Position.X.Scale - 0.6) < 0.001 and math.abs(s2.Position.X.Scale - 0.25) < 0.001)
	Bosse.angaben({})
	M.lauf(0.3)
end)

abschnitt(11, "Ab Welle 35: schneller hintereinander", function()
	pruefe("Tempo: bis Welle 34 volle Lücken, ab 35 nur drei Viertel davon", Bosse.eile(34) == 1 and Bosse.eile(35) == 0.75)
	-- eine Fähigkeit mit und ohne Kette; gemessen wird die gemeldete Lücke und wie lange er wirklich stillsteht
	local function probe(welle: number, phase: number, chance: number): (number, number, boolean)
		leereKarte({})
		local k = boss("hornisse", V3.new(0, 3.4, 0), welle)
		local m = mensch(V3.new(0, 3.2, -14))
		M.lauf(3)
		Bosse.KETTE_CHANCE = chance
		ausklingen(k)
		local b = nurTat(k, "schwarmstern", phase)
		b.gezeigt = phase
		leeren()
		local bis = M.jetzt() + 6
		while b.tat ~= "schwarmstern" and M.jetzt() < bis do M.lauf(0.03) end
		local ab, auf = M.jetzt(), false
		while b.tat == "schwarmstern" do M.lauf(0.03) m.hp = 1e6 if b.offen then auf = true end end
		return taten[1].luecke, M.jetzt() - ab, auf
	end
	local alt = Bosse.KETTE_CHANCE
	local l30, t30 = probe(30, 1, 1)
	local l40, t40, auf40 = probe(40, 1, 1)
	local lk, tk, aufk = probe(40, 2, 1)
	Bosse.KETTE_CHANCE = alt
	pruefe("Lücke: Was die Spieler gemeldet bekommen, stimmt mit dem Server überein (Welle 30: 1,6 s, Welle 40: 1,2 s, in der Kette 0,45 s und ohne offenen Kern)",
		math.abs(l30 - 1.6) < 1e-6 and math.abs(l40 - 1.2) < 1e-6 and math.abs(lk - 0.45) < 1e-6 and math.abs((t30 - t40) - 0.4) < 0.12 and math.abs((t40 - tk) - 0.75) < 0.12 and auf40 and not aufk, string.format("%.2f %.2f %.2f / %.2f %.2f %.2f", l30, l40, lk, t30, t40, tk))
	-- Im freien Kampf: Ketten kommen vor, nie zwei hintereinander, und jede Warnung bleibt mindestens eine Sekunde lang
	leereKarte({})
	local k = boss("ofen", V3.new(0, 3.4, 0), 45)
	local m = mensch(V3.new(0, 3.2, -14))
	M.lauf(3)
	k.b.phase = 2
	leeren()
	-- Ob er etwas anhängt, ist Zufall: mindestens 90 Sekunden, und weiter (höchstens 6 Minuten), bis zwei Ketten da sind. Doppelt darf in der ganzen Zeit keine sein
	local n, bisher = 0, 0
	repeat
		M.lauf(90, function() m.hp = 1e6 end)
		n, bisher = n + 1, 0
		for _, e in taten do if math.abs(e.luecke - 0.45) < 1e-6 and not e.innen then bisher += 1 end end
	until bisher >= 2 or n >= 4
	local ketten, doppelt, vor, kurz = 0, 0, false, 9
	for _, e in taten do
		local kette = math.abs(e.luecke - 0.45) < 1e-6
		if kette and not e.innen then ketten += 1 end
		if kette and vor and not e.innen then doppelt += 1 end
		vor = kette
	end
	for _, x in flaechen do kurz = math.min(kurz, x.f.sek) end
	pruefe("Ketten: kommen in der zweiten Hälfte vor, aber nie zwei hintereinander; keine Warnung ist kürzer als eine Sekunde", ketten >= 2 and doppelt == 0 and kurz >= 1, string.format("%d Ketten, %d doppelt, kürzeste Warnung %.2f s", ketten, doppelt, kurz))
	-- Das Ziel geht genau beim Anvisieren: kein Fehler im Protokoll
	local vorher = #M.warnungen
	for _, x in { { "hornisse", "sturzflug" }, { "titan", "saegearm" } } do
		for _, wann in { 0.1, 0.25, 0.4, 0.55 } do
			leereKarte({})
			local b2 = boss(x[1], V3.new(0, 3.4, 0), 40)
			local z = mensch(V3.new(0, 3.2, -14))
			M.lauf(Bosse.ARTEN[x[1]].auftritt or 2.7)
			local b = nurTat(b2, x[2])
			local bis = M.jetzt() + 4
			while b.tat ~= x[2] and M.jetzt() < bis do M.lauf(0.03) end
			M.lauf(wann)
			Kampf.entfernen(z)
			M.lauf(2)
		end
	end
	pruefe("Geht das Ziel beim Anvisieren, läuft die Fähigkeit ohne Serverfehler weiter (Sturzflug, Sägearm)", #M.warnungen == vorher, M.warnungen[#M.warnungen])
	-- Ausgefahrene Magnetfaust ist zu treffen
	leereKarte({})
	k = boss("magnet", V3.new(0, 3.4, 0), 35)
	m = mensch(V3.new(0, 3.2, -28))
	M.lauf(3)
	ausklingen(k)
	local b = nurTat(k, "polschlag")
	leeren()
	local bis = M.jetzt() + 4
	while b.tat ~= "polschlag" and M.jetzt() < bis do M.lauf(0.03) end
	local da, danach = false, true
	while b.tat == "polschlag" do
		M.lauf(0.03)
		m.hp = 1e6
		local f = flaechen[1] and flaechen[1].f
		if f and b.offen and Bosse.imFlug(k, f.pos + f.dir * (f.lang - 2) + V3.new(0, 3, 0)) then da = true end
	end
	local f = flaechen[1].f
	danach = Bosse.imFlug(k, f.pos + f.dir * (f.lang - 2) + V3.new(0, 3, 0))
	pruefe("Magnetkoloss: Ein Schuss auf die ausgefahrene Faust zählt, solange sie draußen ist", da and not danach, tostring(da) .. " " .. tostring(danach))
	-- Unsichtbarer Kern unter einem Flieger: Der Schuss geht hindurch und trifft, was dahinter steht
	leereKarte({})
	k = boss("hornisse", V3.new(0, 3.4, 0), 40)
	M.lauf(3)
	local Waffe = holen("client/Waffe")
	local von = k.wurzel.Position + V3.new(0, 0, -20)
	local wurzel = k.wurzel
	local roh = { Instance = wurzel, Position = wurzel.Position, Normal = V3.new(0, 0, -1), Distance = 20 }
	local h = Waffe.genauer(roh, von, V3.new(0, 0, 40), {})
	pruefe("Schuss unter einem Flieger hindurch: Der unsichtbare Kern am Boden zählt nicht als Treffer", h == nil or h.Instance ~= wurzel, h and h.Instance.Name)
end)

abschnitt(10, "Glut und Hitze", function()
	leereKarte({})
	local k = boss("ofen", V3.new(0, 3.4, 0), 45)
	local m = mensch(V3.new(0, 3.2, -20))
	M.lauf(3.4)
	ausklingen(k)
	local b = nurTat(k, "keine")
	k.hum.WalkSpeed = 0
	leeren()
	local ort = V3.new(m.wurzel.Position.X, m.wurzel.Position.Y - 2.3, m.wurzel.Position.Z)
	local ab = M.jetzt()
	Bosse.bausteine.glut(b, { form = "kreis", pos = ort, r = 5 }, 1.2, 3, 10)
	Bosse.bausteine.glut(b, { form = "kreis", pos = ort + V3.new(1, 0, 0), r = 5 }, 1.2, 3, 10)
	M.lauf(7, function() m.hp = 1e6 end)
	local erster, letzter = 99, 0
	for _, t in treffer do
		erster, letzter = math.min(erster, t.zeit - ab), math.max(letzter, t.zeit - ab)
	end
	pruefe("Glut am Boden: brennt erst nach der Warnung, höchstens zweimal je Sekunde (auch wo zwei Felder übereinanderliegen), und hört auf", #treffer >= 5 and #treffer <= 7 and erster >= 1.15 and letzter <= 4.3, string.format("%d Treffer, von %.2f bis %.2f s", #treffer, erster, letzter))
	-- Hitze: nach drei Fähigkeiten muss er die Klappe öffnen
	b.pause, b.hitze = 0, 0
	for n in Bosse.TATEN.ofen do b.ab[n] = 0 end
	k.hum.WalkSpeed = k.tempo
	leeren()
	M.lauf(60, function() m.hp = 1e6 end)
	local seit, falsch, mal, namen = 0, 0, 0, {}
	for _, e in taten do
		table.insert(namen, e.tat)
		if e.tat == "ueberhitzen" then
			mal += 1
			if seit ~= 3 or e.luecke < 4.9 then falsch += 1 end
			seit = 0
		elseif e.tat ~= "sprung" and e.tat ~= "umbau" and e.tat ~= "armab" then seit += 1 end
	end
	pruefe("Glutofen: überhitzt nach je drei Fähigkeiten und steht dann fünf Sekunden offen", mal >= 2 and falsch == 0, table.concat(namen, " "))
end)
do
	local l = {}
	for _, w in M.warnungen do if string.find(w, "Boss%-Bild") then table.insert(l, w) end end
	pruefe("Kein Boss-Bild ist unterwegs abgestürzt", #l == 0, l[1])
end
print(if ok then "bosse: alle " .. n .. " Prüfungen bestanden" else "bosse: FEHLER")
if not ok then error("bosse: nicht alle Prüfungen bestanden", 0) end
