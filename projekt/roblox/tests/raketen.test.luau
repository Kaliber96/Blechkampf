-- ===== Raketen-Prüfungen =====
-- Alles, was jeder Rechner im Raketenkrieg selbst zeichnet und hören lässt. Der Server schickt nur „rkStart“, „rkWeg“ und „rkEinschlag“.
local RB, Lei, RD, Ton, D, R = holen("client/Raketenbild"), holen("client/Leistung"), holen("shared/RaketenDaten"), holen("client/Ton"), holen("shared/Daten"), holen("shared/Regeln")
local Karten, RKs, PB = holen("server/Karten"), holen("server/Raketen"), holen("client/PerkBild")
local V3 = M.Vector3
local gut, schlecht = 0, 0
local function pruefe(was: string, ok: boolean, mehr: any?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. was .. (if mehr ~= nil and mehr ~= "" then "  (" .. tostring(mehr) .. ")" else ""))
end
local function liste(l: { string }): string
	return if #l == 0 then "" else #l .. "-mal: " .. table.concat(l, "; ", 1, math.min(5, #l))
end
local function bild(team: number?)
	return function() RB.bild(team) end
end
local cam = workspace.CurrentCamera
if not workspace:FindFirstChild("Effekte") then M.inst("Folder", "Effekte").Parent = workspace end -- den legt im Spiel der Server an
cam.CFrame = M.CFrame.new(150, 20, 80)
Karten.bauen(1, D.RAKETENKARTE)
Ton.stand({ modus = "rk", phase = "spiel" }) -- lädt die Raketen-Töne wie im Spiel: erst mit dem ersten Raketenkrieg
RKs.aufbauen(3, 720, 720)
M.lauf(2)
local A, B = RKs.seiten[1], RKs.seiten[2]
local NR: { [string]: number } = {}
for i, Rk in RD.RAKETEN do NR[Rk.id] = i end
local nummer = 0
local function los(nr: number, mehr: { [string]: any }?): any
	local Rk = RD.RAKETEN[nr]
	nummer += 1
	local e = { id = nummer, art = nr, p0 = A.silo, p1 = B.pos, T = Rk.T, t = 0, von = 0, nach = 1, tarn = Rk.st ~= nil, flach = Rk.lo, i = 0 }
	for name, w in mehr or {} do e[name] = w end
	RB.start(e)
	return e, RB.raketen[e.id]
end
-- Eine Salve so, wie der Server sie schickt
local function salve(nr: number): { any }
	local Rk = RD.RAKETEN[nr]
	local l = {}
	for i = 0, (Rk.k or 1) - 1 do
		local _, r = los(nr, { i = i, t = -i * (Rk.abst or RD.ABSTAND), p1 = B.pos + V3.new(math.cos(i) * 12, 0, math.sin(i * 2) * 12) })
		table.insert(l, r)
	end
	return l
end
local function teile(r: any): { any }
	local l = {}
	for _, k in r.teil:GetChildren() do
		if k:IsA("BasePart") then table.insert(l, k) end
	end
	return l
end
local function imOrdner(name: string): number
	local o, n = workspace:FindFirstChild("Raketen"), 0
	for _, k in (if o then o:GetChildren() else {}) do
		if k.Name == name then n += 1 end
	end
	return n
end

-- ---------- 1. Modelle ----------
do
	local GRENZE = { 14, 44, 55 } -- Teile je Rakete auf Niedrig, Mittel, Hoch
	local zuViel: { string }, gleich: { string }, lose: { string }, kasten: { string } = {}, {}, {}, {}
	local mengen: { string } = {}
	for stufe = 3, 1, -1 do
		Lei.stufe = stufe
		local gesehen: { [string]: string } = {}
		for nr, Rk in RD.RAKETEN do
			if Rk.rb then continue end -- Robo-Kapsel: in der Roblox-Fassung nicht zu kaufen
			local e, r = los(nr)
			M.lauf(1, bild(0))
			local l = teile(r)
			if #l < 5 or #l > GRENZE[stufe] then table.insert(zuViel, Rk.id .. " Stufe " .. stufe .. ": " .. #l) end
			if stufe == 3 then table.insert(mengen, Rk.id .. " " .. #l) end
			local art: { string } = {}
			for _, p in l do
				table.insert(art, string.format("%s %.1f %.1f %.1f", p.Name, p.Size.X, p.Size.Y, p.Size.Z))
				local halt = p:FindFirstChildOfClass("Weld")
				if p.CanCollide or p.CanTouch or p.CanQuery or p.CastShadow or p.Anchored or not p.Massless or not halt or not halt.Part0 or halt.Part0.Name ~= "Rakete" then table.insert(lose, Rk.id .. "/" .. p.Name) end
			end
			table.sort(art)
			local bau = table.concat(art, "|")
			if gesehen[bau] then table.insert(gleich, Rk.id .. " = " .. gesehen[bau]) end
			gesehen[bau] = Rk.id
			local w = r.teil
			if not w.Anchored or w.CanCollide or not w.CanQuery or w.Transparency < 1 or w:GetAttribute("Rakete") ~= e.id or math.min(w.Size.X, w.Size.Y) < 1.5 or w.Size.Z < 4 then table.insert(kasten, Rk.id) end
			RB.weg(e.id)
		end
	end
	pruefe("Modelle: Jede Rakete sieht anders aus, auf allen drei Grafik-Stufen", #gleich == 0, liste(gleich))
	pruefe("Modelle: höchstens 55 / 44 / 14 Teile je Rakete (Hoch / Mittel / Niedrig), mindestens 5", #zuViel == 0, if #zuViel > 0 then liste(zuViel) else table.concat(mengen, ", "))
	pruefe("Modelle: Alle Teile hängen am Trefferkasten, nichts stößt an, nichts wirft Schatten oder fängt Kugeln ab", #lose == 0, liste(lose))
	pruefe("Trefferkasten: unsichtbar, trägt die Nummer der Rakete und ist groß genug zum Treffen", #kasten == 0, liste(kasten))
	M.lauf(6, bild(0))
end

-- ---------- 2. Salve und Pfeifen ----------
do
	Lei.stufe = 3
	RB.alleWeg()
	M.lauf(6, bild(0))
	-- Vorlagen: eine ganze Salve baut ihr Modell einmal, die nächste gar nicht mehr (auf jeder Stufe steht schon alles aus 1.)
	local vor = RB.gebaut
	local l = salve(NR.heuler)
	local ab: { [number]: { t: number, tempo: number, laut: number }? }, hoch, leiser, ende = {}, 0, 0, {}
	local letzt: { [number]: { tempo: number, laut: number } } = {}
	local gleichzeitig, lautSumme = 0, 0
	local toene = {}
	for _ = 1, 340 do
		M.lauf(0.03, bild(0))
		local n, sum = 0, 0
		for i, r in l do
			local p = r.pfiff
			if p then
				toene[i] = p.s
				if p.s.Parent then
					n += 1
					sum += p.s.Volume ^ 2
					if not ab[i] then ab[i] = { t = r.start + r.T - M.jetzt(), tempo = p.s.PlaybackSpeed, laut = p.s.Volume } end
					local v = letzt[i]
					if v and p.s.PlaybackSpeed > v.tempo + 1e-6 then hoch += 1 end
					letzt[i] = { tempo = p.s.PlaybackSpeed, laut = p.s.Volume }
				end
			end
		end
		gleichzeitig, lautSumme = math.max(gleichzeitig, n), math.max(lautSumme, math.sqrt(sum))
		for i, r in l do
			if not ende[i] and M.jetzt() >= r.start + r.T then
				ende[i] = true
				RB.einschlag({ id = r.id, pos = r.p1, r = RD.RAKETEN[NR.heuler].r / D.MASS, art = NR.heuler })
			end
		end
	end
	pruefe("Vorlagen: Acht Heuler auf einmal bauen kein neues Modell, sie sind Kopien", RB.gebaut == vor and #l == 8, RB.gebaut - vor)
	local alleAb, schief = 0, {}
	for i = 1, #l do
		local a, e = ab[i], letzt[i]
		if a then alleAb += 1 end
		if not a or math.abs(a.t - RB.PFEIFEN) > 0.08 then table.insert(schief, "Beginn " .. i) end
		if a and e and (e.tempo > a.tempo * 0.5 or e.laut < a.laut * 1.5) then table.insert(schief, "Verlauf " .. i) end
	end
	pruefe("Pfeifen: Jeder Heuler pfeift, 2,4 s vor dem Einschlag geht es los; bis unten fällt der Ton auf unter die Hälfte und wird lauter", alleAb == 8 and #schief == 0 and hoch == 0,
		if #schief > 0 then liste(schief) else string.format("%d Pfiffe, der erste beginnt %.2f s vorher, Tempo %.2f → %.2f", alleAb, ab[1] and (ab[1] :: any).t or 0, ab[1] and (ab[1] :: any).tempo or 0, letzt[1] and letzt[1].tempo or 0))
	local uebrig = 0
	for _, s in toene do
		if s.Parent then uebrig += 1 end
	end
	pruefe("Pfeifen: Mit dem Einschlag ist der Pfiff zu Ende, keiner läuft weiter", uebrig == 0 and #toene == 8, uebrig .. " laufen noch")
	local verschieden: { [string]: boolean }, arten = {}, 0
	for i = 1, #l do
		local a = ab[i]
		local s = if a then string.format("%.3f", (a :: any).tempo) else "-"
		if not verschieden[s] then verschieden[s] = true arten += 1 end
	end
	pruefe("Pfeifen: Die Raketen einer Salve pfeifen verschieden hoch, und zusammen werden sie nicht lauter als 4", arten >= 6 and gleichzeitig >= 7 and lautSumme < 4, string.format("%d Tonhöhen, %d zugleich, zusammen %.2f", arten, gleichzeitig, lautSumme))
	-- Die schweren pfeifen kurz vor dem Einschlag (RB.PFEIFT), höchstens drei zugleich; die leisen Arten bleiben still
	local andere, dumpf = {}, {}
	for nr, Rk in RD.RAKETEN do
		if Rk.rb or nr == NR.heuler then continue end
		local e, r = los(nr, { t = Rk.T - 1.5 })
		M.lauf(1.2, bild(0))
		if (r.pfiff ~= nil) ~= (RB.PFEIFT[Rk.id] ~= nil) then table.insert(andere, Rk.id) end
		if r.pfiff then table.insert(dumpf, Rk.id) end
		RB.weg(e.id)
	end
	pruefe("Pfeifen: Außer den Heulern pfeifen nur die schweren Raketen, alle tiefer als ein Heuler", #andere == 0 and #dumpf >= 5, liste(andere) .. " | " .. liste(dumpf))
	local viele, pfiffe = {}, 0
	for i = 1, 6 do
		local e, r = los(NR.hammer, { t = RD.RAKETEN[NR.hammer].T - 1.5 })
		viele[i] = { e = e, r = r }
	end
	M.lauf(1.2, bild(0))
	for _, q in viele do
		if q.r.pfiff then pfiffe += 1 end
		RB.weg(q.e.id)
	end
	pruefe("Pfeifen: Von sechs schweren Raketen zugleich pfeifen höchstens drei", pfiffe >= 1 and pfiffe <= 3, pfiffe)
end

-- ---------- 3. Tarnkappe ----------
do
	RB.alleWeg()
	M.lauf(6, bild(0))
	local _, r = los(NR.tarn)
	local _, s = los(NR.spatz, { T = RD.RAKETEN[NR.tarn].T })
	local frueh, erst = 0, 0
	for _ = 1, math.floor(RD.RAKETEN[NR.tarn].T / 0.03) - 2 do
		M.lauf(0.03, bild(1)) -- 1 = das Team, auf das sie fliegt
		local _, q = R.rkOrt(r.p0, r.p1, r.T, M.jetzt() - r.start, r.flach)
		if (r.teil or r.zielkreis) and erst == 0 then erst = q end
		if q < RD.TARN_AB[1] - 0.02 and (r.teil or r.zielkreis) then frueh += 1 end
	end
	pruefe("Tarnkappe: Das Team am Ziel sieht sie erst im letzten Fünftel (kein Modell, keine Spur, kein Zielkreis), einen Spatz sofort", frueh == 0 and erst >= RD.TARN_AB[1] - 0.02 and erst < 1 and s.teil ~= nil, string.format("zu sehen ab %.2f der Bahn", erst))
	RB.alleWeg()
	local _, eigen = los(NR.tarn)
	M.lauf(1.5, bild(0))
	pruefe("Tarnkappe: Das eigene Team sieht sie die ganze Zeit", eigen.teil ~= nil)
	-- Radar: Mit einer Raketenabwehr auf Stufe 3 sieht das Team die Tarnkappe, sobald die Abwehr auf sie schießt (RD.TARN_AB, zweite Zahl)
	RB.alleWeg()
	local _, mitRadar = los(NR.tarn)
	local ab = 0
	for _ = 1, math.floor(RD.RAKETEN[NR.tarn].T / 0.03) - 2 do
		M.lauf(0.03, function() RB.bild(1, true) end)
		local _, q = R.rkOrt(mitRadar.p0, mitRadar.p1, mitRadar.T, M.jetzt() - mitRadar.start, mitRadar.flach)
		if mitRadar.teil and ab == 0 then ab = q end
	end
	pruefe("Tarnkappe: Mit Radar (Raketenabwehr Stufe 3) sieht das Team am Ziel sie schon ab 60 % der Bahn – ab da schießt auch die Abwehr", math.abs(ab - RD.TARN_AB[2]) < 0.04, string.format("zu sehen ab %.0f %%", ab * 100))
	RB.alleWeg()
end

-- ---------- 4. Zielkreise ----------
do
	local fehlt, bleibt = {}, {}
	for stufe = 1, 3 do
		Lei.stufe = stufe
		for nr, Rk in RD.RAKETEN do
			if Rk.rb then continue end
			local e, r = los(nr, { t = Rk.T - 1 })
			M.lauf(0.5, bild(0))
			local z = r.zielkreis
			if not z or not z.gui.Enabled or V3.new(z.teil.Position.X - e.p1.X, 0, z.teil.Position.Z - e.p1.Z).Magnitude > 0.1 or z.rand.Transparency > 0.6 then table.insert(fehlt, Rk.id .. " Stufe " .. stufe) end
			M.lauf(0.5, bild(0))
			RB.einschlag({ id = e.id, pos = e.p1, r = Rk.r / D.MASS, art = nr })
			M.lauf(0.06, bild(0))
			if z and z.gui.Enabled then table.insert(bleibt, Rk.id) end
		end
	end
	pruefe("Zielkreis: Eine Sekunde vor dem Einschlag leuchtet er genau am Ziel, bei jeder Rakete und auf jeder Grafik-Stufe", #fehlt == 0, liste(fehlt))
	pruefe("Zielkreis: Nach dem Einschlag ist er weg", #bleibt == 0, liste(bleibt))
	Lei.stufe = 3
	for _ = 1, 4 do salve(NR.heuler) end
	local meist = 0
	for _ = 1, 100 do
		M.lauf(0.1, bild(0))
		local n = 0
		for _, z in RB.zielkreise do
			if z.gui.Enabled then n += 1 end
		end
		meist = math.max(meist, n)
	end
	pruefe("Zielkreis: nie mehr als sechzehn auf einmal, auch bei 32 Raketen", meist <= RB.ZIELE and meist >= 12 and #RB.zielkreise <= RB.ZIELE, meist .. " zugleich, " .. #RB.zielkreise .. " gebaut")
	RB.alleWeg()
end

-- ---------- 5. Einschläge ----------
do
	M.lauf(8, bild(0))
	local function funken(): number
		local n = 0
		for _, z in M.teilchen do n += z end
		return n
	end
	local knall: { [string]: number }, still = {}, {}
	for stufe = 1, 3, 2 do
		Lei.stufe = stufe
		for nr, Rk in RD.RAKETEN do
			if Rk.rb then continue end
			local vor, ton = funken(), #M.gespielt
			RB.einschlag({ id = -nr, pos = B.pos + V3.new(-20, 0, 0), r = Rk.r / D.MASS, art = nr })
			M.lauf(1.5, bild(0))
			if #M.gespielt == ton or funken() == vor then table.insert(still, Rk.id .. " Stufe " .. stufe) end
			if stufe == 3 then knall[Rk.id] = funken() - vor end
			M.lauf(2, bild(0))
		end
	end
	pruefe("Einschlag: Jede Rakete ist zu sehen und zu hören, auch auf „Niedrig“ und auch, wenn man ihren Start verpasst hat", #still == 0, liste(still))
	pruefe("Einschlag: ein Heuler ist klein, ein Hammer größer, der Titan am größten", knall.heuler < knall.hammer and knall.hammer < knall.titan, string.format("Teilchen: %d, %d, %d", knall.heuler, knall.hammer, knall.titan))
	-- Nichts bleibt liegen, und die zweite Runde braucht keine neuen Teile (alles reihum aus dem Vorrat)
	Lei.stufe = 3
	local function runde()
		for nr, Rk in RD.RAKETEN do
			if Rk.rb then continue end
			for _, r in salve(nr) do
				local q = r
				M.task.delay(4, function()
					if q.i % 2 == 0 then RB.einschlag({ id = q.id, pos = q.p1, r = Rk.r / D.MASS, art = nr }) else RB.abgefangen({ id = q.id, pos = q.p1 + V3.new(0, 30, 0), art = nr }) end
				end)
			end
		end
		RB.brand(B.pos + V3.new(-14, 0, 0), 21, 3)
		for _ = 1, 8 do RB.flak({ von = B.pos + V3.new(0, 6, 9), nach = B.pos + V3.new(-30, 60, 0), id = nummer, sek = 0.4 }) end -- acht: So viele Geschosse hält der Vorrat bereit
		M.lauf(14, bild(0))
	end
	local function zaehlen(): number
		local n = 0
		for _, o in { "Raketen", "Effekte" } do
			local w = workspace:FindFirstChild(o)
			if w then n += #w:GetDescendants() end
		end
		return n
	end
	runde()
	runde()
	local a = zaehlen()
	runde()
	runde()
	local b = zaehlen()
	local offen = 0
	for _ in RB.raketen do offen += 1 end
	pruefe("Aufräumen: Nach den Einschlägen bleibt keine Rakete, keine Spur und kein Teil liegen; weitere Runden brauchen keine neuen Teile", offen == 0 and imOrdner("Rakete") == 0 and imOrdner("Raketenspur") == 0 and b <= a and a > 50, string.format("%d Raketen, %d Spuren, Teile %d → %d", offen, imOrdner("Raketenspur"), a, b))
	salve(NR.schwarm)
	los(NR.titan)
	M.lauf(2, bild(0))
	local da = imOrdner("Rakete")
	RB.alleWeg()
	M.lauf(0.1, bild(0))
	local gleichWeg = imOrdner("Rakete")
	local kreis = 0
	for _, z in RB.zielkreise do
		if z.gui.Enabled then kreis += 1 end
	end
	pruefe("Aufräumen: Matchende mitten im Flug – alle Raketen und Zielkreise sind sofort weg", da == 7 and gleichWeg == 0 and kreis == 0, da .. " → " .. gleichWeg)
end

-- ---------- 6. Abschießen: was man sieht, muss auch zählen ----------
do
	RB.alleWeg()
	M.lauf(6, bild(0))
	RKs.an, RKs.vorbei = true, false
	local k: any = { team = 1, schrott = 0, punkte = 0 }
	local daneben, gezaehlt, fremd = {}, 0, 0
	for nr, Rk in RD.RAKETEN do
		if Rk.rb then continue end
		for _, ziel in { B.pos, B.pos + V3.new(-16, 0, 10) } do -- auf den Kern (schlägt auf dem Dach ein) und daneben
			for _, spaet in { 0, 0.1, 0.25 } do -- so viel hinkt der Spieler hinterher
				local e, r = los(nr, { p1 = ziel, i = 3 })
				local s: any = { id = e.id, art = nr, von = 0, nach = 1, p0 = e.p0, p1 = e.p1, T = e.T, t = 0, hp = 1e9, tot = false, salve = { zahl = 1, offen = 1, schaden = 0, abgefangen = 0 } }
				RKs.raketen = { s }
				local schritte = math.floor((Rk.T - spaet - 0.05) / 0.09)
				for _ = 1, schritte do
					M.lauf(0.09, bild(0))
					s.t = math.min(Rk.T - 0.01, M.jetzt() - r.start + spaet)
					local p, q = R.rkOrt(s.p0, s.p1, s.T, s.t, Rk.lo)
					if not r.teil or p.Y > 950 / D.MASS then continue end
					for _, z in { -0.45, 0, 0.45 } do -- Spitze, Mitte, Heck
						local vor = s.hp
						k.letzterSchuss = (k.letzterSchuss or 0) + 1 -- jeder Treffer ein eigener Schuss
						RKs.treffer(k, nil, (r.teil.CFrame * M.CFrame.new(0, 0, z * r.teil.Size.Z)).Position, 20, { rak = e.id })
						gezaehlt += 1
						if s.hp == vor then table.insert(daneben, string.format("%s %s bei %.2f, %.2f s spät", Rk.id, if z < 0 then "Spitze" elseif z > 0 then "Heck" else "Mitte", q, spaet)) end
					end
					local vor = s.hp
					k.letzterSchuss = (k.letzterSchuss or 0) + 1
					RKs.treffer(k, nil, r.teil.Position + V3.new(0, 0, 34), 20, { rak = e.id })
					if s.hp ~= vor then fremd += 1 end
				end
				RB.weg(e.id)
			end
		end
	end
	-- Raketen mit mehreren Leben: Jeder Treffer meldet sich beim Schützen (Zeichen, Zahl, Ton), der letzte zählt als Abschuss
	do
		local ich: any = game:GetService("Players").LocalPlayer or M.spieler("Schuetze", 7001, true)
		local gemeldet, echt = {}, M.meta.METH.FireClient
		M.meta.METH.FireClient = function(s: any, wer: any, art: any, e: any, ...)
			if art == "treffer" and wer == ich then table.insert(gemeldet, e) end
			return echt(s, wer, art, e, ...)
		end
		local e = los(NR.titan)
		local s: any = { id = e.id, art = NR.titan, von = 0, nach = 1, p0 = e.p0, p1 = e.p1, T = e.T, t = e.T * 0.97, hp = 3, tot = false, salve = { zahl = 1, offen = 1, schaden = 0, abgefangen = 0 } }
		RKs.raketen = { s }
		local schuetze: any = { team = 1, schrott = 0, punkte = 0, spieler = ich }
		local ort = R.rkOrt(s.p0, s.p1, s.T, s.t, RD.RAKETEN[NR.titan].lo)
		RKs.treffer(schuetze, nil, ort, 20, { rak = e.id })
		RKs.treffer({ team = 1, schrott = 0, punkte = 0 }, nil, ort, 20, { rak = e.id }) -- ein Bot bekommt keine Nachricht
		RKs.treffer({ team = 0, schrott = 0, punkte = 0, spieler = ich }, nil, ort, 20, { rak = e.id }) -- die eigene Rakete zählt nicht
		M.meta.METH.FireClient = echt
		local g: any = gemeldet[1]
		pruefe("Rakete mit mehreren Leben: Der Treffer meldet sich beim Schützen, bei Bots und eigenen Raketen nicht", #gemeldet == 1 and s.hp == 1 and g.dmg == 1 and g.tot == false and g.pos == ort, #gemeldet .. " Meldungen, Leben 3 → " .. s.hp)
		RKs.raketen = {}
		RB.weg(e.id)
	end
	RKs.raketen = {}
	pruefe("Abschießen: Wer die sichtbare Rakete trifft (Spitze, Mitte oder Heck), trifft auch auf dem Server – bis zum Einschlag und mit bis zu 0,25 s Verzögerung", #daneben == 0 and gezaehlt > 2000, if #daneben > 0 then #daneben .. " von " .. gezaehlt .. " daneben, z. B. " .. table.concat(daneben, "; ", 1, math.min(4, #daneben)) else gezaehlt .. " Treffer")
	pruefe("Abschießen: Ein Punkt 34 Studs neben der Rakete zählt nie", fremd == 0, fremd)
	M.lauf(5, bild(0))
end

-- ---------- 7. Die Basen (Basenbild.luau) ----------
do
	(function()
		local BB = holen("client/Basenbild")
		holen("client/Feldbild") -- meldet Waffenständer, Funkturm und Schrott an
		BB.start() -- hängt sich an RB.amSchacht und RB.ausRohr
		local GRUND, WO = Lei.stufe, cam.CFrame
		cam.CFrame = M.CFrame.new(-255, 20, -40) -- nah an Basis A: Was weiter als 260 Studs weg ist, bewegt sich nicht
		local function lauf(sek: number, team: number?, jeBild: (() -> ())?)
			M.lauf(sek, function()
				RB.bild(team)
				BB.bild(0.03)
				if jeBild then jeBild() end
			end)
		end
		local function bauten(art: string, seite: number?): { any }
			local l = {}
			for _, b in BB.bauten do
				if b.art == art and (seite == nil or b.seite == seite) then table.insert(l, b) end
			end
			return l
		end
		local function zu(): number -- gesperrte Felder der Wegsuche
			local n = 0
			for _, z in Karten.netz.zu do
				if z then n += 1 end
			end
			return n
		end
		-- Die Ecken eines Teils in Weltachsen
		local function kasten(p: any): (any, any)
			local c, g = p.CFrame, p.Size
			local x = (math.abs(c.RightVector.X) * g.X + math.abs(c.UpVector.X) * g.Y + math.abs(c.LookVector.X) * g.Z) / 2
			local y = (math.abs(c.RightVector.Y) * g.X + math.abs(c.UpVector.Y) * g.Y + math.abs(c.LookVector.Y) * g.Z) / 2
			local z = (math.abs(c.RightVector.Z) * g.X + math.abs(c.UpVector.Z) * g.Y + math.abs(c.LookVector.Z) * g.Z) / 2
			local d = V3.new(x, y, z)
			return c.Position - d, c.Position + d
		end
		local gesperrt = zu()
		local kopf = { team = 0, schrott = 99999, punkte = 0 }
		for _, was in { 0, 1, 2, 3 } do RKs.kaufen(kopf, was) end

		-- a) Zu jedem Klotz ein Modell, genau so groß wie der Klotz
		local fehlt, zuViel, raus, offen, zahlen, sichtbar = {}, {}, {}, {}, {}, {}
		local HOECHSTENS = { 380, 900, 1500 }
		-- Strahl von p in Richtung d (Länge 1): nach wie vielen Studs trifft er das Teil? (Klotz, Walze, Kugel; Keile gelten als Klotz)
		local function trifft(t, p, d): number?
			local o, v, h = t.CFrame:PointToObjectSpace(p), t.CFrame:VectorToObjectSpace(d), t.Size / 2
			local form = t.ClassName == "Part" and t._p.Shape
			local ab, bis = 0, 1e9
			local function platte(x, r, g)
				if math.abs(r) < 1e-9 then if math.abs(x) > g then bis = -1 end return end
				local a, e = (-g - x) / r, (g - x) / r
				ab, bis = math.max(ab, math.min(a, e)), math.min(bis, math.max(a, e))
			end
			local function rund(a, b2, c, r)
				if a < 1e-12 then if c > r * r then bis = -1 end return end
				local w = b2 * b2 - a * (c - r * r)
				if w < 0 then bis = -1 return end
				ab, bis = math.max(ab, (-b2 - math.sqrt(w)) / a), math.min(bis, (-b2 + math.sqrt(w)) / a)
			end
			if form == M.Enum.PartType.Ball then
				rund(1, o:Dot(v), o:Dot(o), math.min(h.X, h.Y, h.Z))
			else
				platte(o.X, v.X, h.X)
				if form == M.Enum.PartType.Cylinder then
					rund(v.Y * v.Y + v.Z * v.Z, o.Y * v.Y + o.Z * v.Z, o.Y * o.Y + o.Z * o.Z, math.min(h.Y, h.Z))
				else
					platte(o.Y, v.Y, h.Y)
					platte(o.Z, v.Z, h.Z)
				end
			end
			return if ab <= bis then ab else nil
		end
		-- Aus 72 Richtungen in Körperhöhe auf den Klotz zu: So weit steht die feste Fläche höchstens vor dem, was man sieht. Es zählt erst, was
		-- drei Richtungen nebeneinander trifft (rund ein Stud breit); durch einen schmaleren Spalt passt ohnehin niemand
		local unsichtbarFest, weitest = {}, 0
		local function luftDavor(k, art, stufe, teile)
			local meist, wo = 0, ""
			for _, y in { 1.5, 2.5, 3.5, 4.5 } do
				local luft = table.create(72, 0)
				for i = 0, 71 do
					local w = i / 36 * math.pi
					local d = V3.new(-math.cos(w), 0, -math.sin(w))
					local p = V3.new(k.Position.X, y, k.Position.Z) - d * 30
					local fest = trifft(k, p, d)
					if not fest then continue end
					local bild = 99
					for _, t in teile do bild = math.min(bild, trifft(t, p, d) or 99) end
					luft[i + 1] = bild - fest
				end
				for i = 0, 71 do
					local x = math.min(luft[(i - 1) % 72 + 1], luft[i + 1], luft[(i + 1) % 72 + 1])
					if x > meist then meist, wo = x, string.format("Höhe %.1f, Richtung %d°", y, i * 5) end
				end
			end
			weitest = math.max(weitest, meist)
			if meist > 0.75 then table.insert(unsichtbarFest, string.format("%s auf Stufe %d: %.2f (%s)", art, stufe, meist, wo)) end
		end
		-- Flackern: zwei Klötze, verschieden gefärbt, mit einer Seite auf genau derselben Ebene. Gezählt wird nur, was kein dritter Klotz verdeckt
		local flackern = {}
		local function flackert(k, art, stufe, teile)
			local fl = {}
			for _, t in teile do
				if t.ClassName ~= "Part" or t._p.Shape == M.Enum.PartType.Ball or t._p.Shape == M.Enum.PartType.Cylinder or t:FindFirstChildOfClass("SpecialMesh") then continue end
				local c, g = t.CFrame, t.Size
				local r, u, l = c.RightVector, c.UpVector, c.LookVector
				for _, x in { { r, g.X, u, g.Y, l, g.Z }, { u, g.Y, r, g.X, l, g.Z }, { l, g.Z, r, g.X, u, g.Y } } do
					for _, v in { -1, 1 } do
						if x[4] * x[6] > 0.5 then table.insert(fl, { t = t, n = x[1] * v, m = c.Position + x[1] * (v * x[2] / 2), u = x[3], hu = x[4] / 2, w = x[5], hw = x[6] / 2 }) end
					end
				end
			end
			for i, a in fl do
				for j = i + 1, #fl do
					local b = fl[j]
					if a.t == b.t or a.n:Dot(b.n) < 0.9999 or math.abs((b.m - a.m):Dot(a.n)) > 0.012 or a.t.Color:ToHex() == b.t.Color:ToHex() then continue end
					local kl, gr = a, b
					if a.hu * a.hw > b.hu * b.hw then kl, gr = b, a end
					local n = 0
					for iu = 0, 11 do
						for iw = 0, 11 do
							local p = kl.m + kl.u * (((iu + 0.5) / 6 - 1) * kl.hu) + kl.w * (((iw + 0.5) / 6 - 1) * kl.hw)
							local e, vorn = p - gr.m, p + a.n * 0.06
							if math.abs(e:Dot(gr.u)) >= gr.hu or math.abs(e:Dot(gr.w)) >= gr.hw then continue end
							local frei = vorn.Y > 0.02
							for _, q in teile do
								if not frei then break end
								if q == a.t or q == b.t or q.Transparency > 0.1 then continue end
								local o, h = q.CFrame:PointToObjectSpace(vorn), q.Size / 2
								if math.abs(o.X) < h.X and math.abs(o.Y) < h.Y and math.abs(o.Z) < h.Z then frei = false end
							end
							if frei then n += 1 end
						end
					end
					local q = n / 144 * kl.hu * kl.hw * 4
					if q > 1 then table.insert(flackern, string.format("%s auf Stufe %d: %.1f Quadratstuds", art, stufe, q)) end
				end
			end
		end
		for stufe = 3, 1, -1 do
			Lei.stufe = stufe
			lauf(2.6)
			local da: { [string]: number } = {}
			for _, k in Karten.ordner.Basen:GetChildren() do
				local art = k:GetAttribute("Basis")
				if BB.PLAN[art] and BB.PLAN[art].feld then continue end -- Waffenständer, Funkturm, Schrott: siehe unten
				local b = BB.bauten[k]
				if not b then
					table.insert(fehlt, tostring(art) .. " auf Stufe " .. stufe)
					continue
				end
				da[art] = (da[art] or 0) + 1
				if not k.CanCollide or not k.CanQuery then table.insert(offen, art .. ": Klotz ist nicht fest") end
				if k.LocalTransparencyModifier < 1 then table.insert(sichtbar, art) end
				local rund = art == "silo"
				local rx, rz = (if rund then k.Size.Y else k.Size.X) / 2, k.Size.Z / 2
				local teile = {}
				for _, p in b.modell:GetDescendants() do
					if not p:IsA("BasePart") then continue end
					if p.Transparency < 0.9 then table.insert(teile, p) end
					if p.CanCollide or p.CanQuery or p.CanTouch then table.insert(offen, art .. ": " .. p.Name .. " stößt an") end
					if p.Name ~= "Basis" or p.Transparency >= 1 then continue end
					local lo, hi = kasten(p)
					if hi.Y < 0.75 or lo.Y > 6 then continue end -- flach am Boden oder über dem Kopf
					local x = math.max(k.Position.X - rx - lo.X, hi.X - k.Position.X - rx, k.Position.Z - rz - lo.Z, hi.Z - k.Position.Z - rz)
					if rund then
						local m = p.CFrame.Position
						x = V3.new(m.X - k.Position.X, 0, m.Z - k.Position.Z).Magnitude + math.min(p.Size.X, p.Size.Z) / 2 - rx
					end
					-- Die Arme des Turms greifen in die Lücke zum Schacht: Dort passt niemand durch
					if x > (if art == "mast" then 1.4 else 0.5) then table.insert(raus, string.format("%s %.2f", art, x)) end
				end
				luftDavor(k, art, stufe, teile)
				flackert(k, art, stufe, teile)
			end
			for art, n in { kern = 2, silo = 2, mast = 2, lager = 2, tur = 1, flak = 1, shd = 1, mine = 1 } do
				if da[art] ~= n then table.insert(fehlt, art .. " " .. tostring(da[art]) .. " statt " .. n) end
			end
			table.insert(zahlen, 1, BB.teile)
			if BB.teile > HOECHSTENS[stufe] or BB.teile < 150 then table.insert(zuViel, "Stufe " .. stufe .. ": " .. BB.teile) end
		end
		pruefe("Basen: Zu jedem Klotz des Servers steht auf allen drei Grafik-Stufen ein Modell (Kern, Schacht, Turm, Lager je zweimal, dazu die Bauwerke), der Klotz selbst ist unsichtbar", #fehlt == 0 and #sichtbar == 0, liste(fehlt) .. liste(sichtbar))
		pruefe("Basen: höchstens 1.500 / 900 / 380 Teile für beide zusammen mit vier Bauwerken (Hoch / Mittel / Niedrig)", #zuViel == 0, if #zuViel > 0 then liste(zuViel) else table.concat(zahlen, " / ", 1, 3) .. " (Niedrig / Mittel / Hoch)")
		pruefe("Basen: Was man in Körperhöhe sieht, ist auch fest – kein Teil ragt mehr als einen halben Stud aus seinem Klotz", #raus == 0, liste(raus))
		pruefe("Basen: Was in Körperhöhe fest ist, sieht man auch – nirgends steht eine unsichtbare Wand mehr als 0,75 Studs davor (Raketenlager und Schildgenerator: Panzerglas)", #unsichtbarFest == 0, if #unsichtbarFest > 0 then liste(unsichtbarFest) else string.format("höchstens %.2f", weitest))
		pruefe("Basen: Nirgends liegen zwei verschieden gefärbte Klötze mit mehr als einem Quadratstud auf derselben Ebene (das flackert)", #flackern == 0, liste(flackern))
		pruefe("Basen: Der Klotz ist fest, das Modell selbst stößt nirgends an und fängt keine Kugel ab", #offen == 0, liste(offen))
		pruefe("Basen: Zwischen Turm und Schacht passt kein Roboter (Lücke unter 1,5 Studs)", RKs.STARTTURM.weg - RKs.STARTTURM.b / 2 - RKs.SCHACHT.d / 2 < 1.5)

		-- b) Die nächste Rakete steht sichtbar im Rohr
		Lei.stufe = 3
		lauf(2.6)
		local leer = {}
		for _, b in bauten("silo") do
			if #b.schau < 1 or b.auf ~= 0 then table.insert(leer, "Seite " .. b.seite) end
		end
		pruefe("Startschacht: In beiden Basen steht schon vor dem ersten Kauf eine Rakete hinter Glas, die Luke ist zu", #bauten("silo") == 2 and #leer == 0, liste(leer))
		local rohr = bauten("silo", 0)[1]
		local passt = {}
		for nr, Rk in RD.RAKETEN do
			if Rk.rb then continue end
			local w = RB.modell(nr, 3)
			local r, vorn, hinten = 0, 0, 0
			for _, t in w:GetChildren() do
				if not t:IsA("BasePart") then continue end
				local halt = t:FindFirstChildOfClass("Weld")
				local c, g = halt.C0, t.Size
				local rund = t:IsA("Part") and (t.Shape == M.Enum.PartType.Cylinder or t.Shape == M.Enum.PartType.Ball)
				for _, x in { -0.5, 0.5 } do
					for _, y in { -0.5, 0.5 } do
						for _, z in { -0.5, 0.5 } do
							local o = c * V3.new(x * g.X, y * g.Y, z * g.Z)
							local weit = if rund then V3.new(c.Position.X, c.Position.Y, 0).Magnitude + g.Y / 2 else V3.new(o.X, o.Y, 0).Magnitude
							r, vorn, hinten = math.max(r, weit), math.min(vorn, o.Z), math.max(hinten, o.Z)
						end
					end
				end
			end
			local a = RB.ART[Rk.id]
			local platz = RB.platz(nr, 0)
			local aussen = V3.new(platz.X, 0, platz.Z).Magnitude + r
			local spitze = 1 + (a.lang / 2 - 0.6) + platz.Y - vorn
			if aussen > 4.25 then table.insert(passt, string.format("%s reicht %.2f weit", Rk.id, aussen)) end
			if a.lang <= 11 and (spitze > 10.8 or spitze < 6) then table.insert(passt, string.format("%s: Spitze auf %.2f", Rk.id, spitze)) end
		end
		pruefe("Startschacht: Jede Rakete passt ins Rohr (Radius 4,25), keine ragt durchs Glas; ihre Spitze steht zwischen 6 und 10,8 Studs hoch", #passt == 0, liste(passt))

		-- c) Start: Luke auf, Zündung, los, nachladen, Luke zu
		local spaet, bleibt, sprung, falsch, stumm = {}, {}, {}, {}, {}
		for _, stufe in { 3, 1 } do
			Lei.stufe = stufe
			lauf(2.6)
			for _, id in { "hammer", "titan", "schwarm", "heuler" } do
				rohr = bauten("silo", 0)[1]
				local nr = NR[id]
				local Rk = RD.RAKETEN[nr]
				table.clear(M.gespielt)
				local erste = nil
				local wo: any = nil
				for i = 0, (Rk.k or 1) - 1 do
					local _, r = los(nr, { i = i, t = -RKs.VORLAUF - i * (Rk.abst or RD.ABSTAND), vor = RKs.VORLAUF })
					if i == 0 then erste = r end
				end
				local beimStart, gezeigt, weit, lukeWeg = nil, nil, 0, 0
				local ruhe = {}
				for i, l in rohr.luken do ruhe[i] = l.g.wurzel.CFrame.Position end
				lauf(RKs.VORLAUF + 0.12, nil, function()
					for _, x in rohr.schau do
						if x.i == 0 and beimStart == nil then wo = x.teil.CFrame.Position end
					end
					gezeigt = gezeigt or rohr.nr
					if erste.teil and beimStart == nil then
						beimStart = rohr.auf
						weit = (erste.teil.CFrame.Position - wo).Magnitude
						for i, l in rohr.luken do lukeWeg = math.max(lukeWeg, (l.g.wurzel.CFrame.RightVector - V3.new(1, 0, 0)).Magnitude) end
					end
				end)
				local name = id .. " (Stufe " .. stufe .. ")"
				if not beimStart or beimStart < 0.9 or lukeWeg < 1 then table.insert(spaet, name .. ": Luke zu " .. string.format("%.0f %%", (beimStart or 0) * 100) .. " offen") end
				if rohr.nr ~= nr then table.insert(falsch, name) end
				if weit > 1.6 then table.insert(sprung, string.format("%s springt %.1f Studs", name, weit)) end
				lauf((Rk.k or 1) * (Rk.abst or RD.ABSTAND) + BB.NACHLADEN + 3)
				if rohr.auf ~= 0 or #rohr.schau < 1 or rohr.hoch0 < 1 then table.insert(bleibt, name) end
				local gehoert: { [string]: boolean } = {}
				for _, g in M.gespielt do gehoert[g.name] = true end
				for _, ton in { "rk_luke", "rk_zuendung", if RB.ART[id].klein then "rk_zisch" else "rk_start", "rk_lift", "rk_klack" } do
					if not gehoert[ton] then table.insert(stumm, name .. ": " .. ton) end
				end
				RB.alleWeg()
			end
		end
		pruefe("Startschacht: Beim Abheben ist die Luke zu mindestens 90 % offen – Hammer, Titan, Schwarm und Heuler, auf Hoch und Niedrig", #spaet == 0, liste(spaet))
		pruefe("Startschacht: Im Rohr steht genau die gekaufte Rakete, und sie hebt dort ab, wo man sie stehen sah", #falsch == 0 and #sprung == 0, liste(falsch) .. liste(sprung))
		pruefe("Startschacht: Danach fährt die nächste Rakete hoch und die Luke fällt zu", #bleibt == 0, liste(bleibt))
		pruefe("Startschacht: Luke, Zündung, Start, Aufzug und Zuklappen sind zu hören", #stumm == 0, liste(stumm))

		-- d) Die Tarnkappe des Gegners verrät sich nicht, die eigene sieht man
		Lei.stufe = 3
		lauf(2.6)
		rohr = bauten("silo", 0)[1]
		local hoechst = {}
		for _, team in { 1, 0 } do
			table.clear(M.gespielt)
			local vorher = #rohr.schau
			los(NR.tarn, { t = -RKs.VORLAUF, vor = RKs.VORLAUF })
			local auf, laut = 0, 0
			lauf(2.5, team, function() auf = math.max(auf, rohr.auf) end)
			for _, g in M.gespielt do
				if string.sub(g.name, 1, 3) == "rk_" and g.name ~= "rk_presse" then laut += 1 end
			end
			hoechst[team] = { auf = auf, laut = laut, da = vorher }
			RB.alleWeg()
			lauf(4)
		end
		pruefe("Startschacht: Die Tarnkappe des Gegners startet still und bei geschlossener Luke, die eigene sieht und hört man", hoechst[1].auf == 0 and hoechst[1].laut == 0 and hoechst[0].auf >= 0.9 and hoechst[0].laut >= 3,
			string.format("Gegner: Luke %.2f, %d Töne; eigene: Luke %.2f, %d Töne", hoechst[1].auf, hoechst[1].laut, hoechst[0].auf, hoechst[0].laut))

		-- e) Schüsse kommen aus dem Rohr
		local falschRohr = {}
		for _, art in { "tur", "flak" } do
			local b = bauten(art, 0)[1]
			for i = 0, 11 do
				local w = i * math.pi / 6
				local ziel = b.ort.Position + V3.new(math.cos(w) * 60, if art == "flak" then 50 else 3, math.sin(w) * 60)
				local p = BB.schuss(b.klotz, ziel)
				local achse = b.ort.Position + V3.new(0, b.hoch * 0.8, 0)
				if not p or (p - achse).Magnitude > 6.5 or (p - achse).Magnitude < 1.5 or (p - achse).Unit:Dot((ziel - achse).Unit) < 0.6 then
					table.insert(falschRohr, string.format("%s bei %d Grad", art, i * 30))
				end
			end
		end
		pruefe("Kanone und Raketenabwehr: Der Schuss kommt vorn aus dem Rohr, in jede Richtung", #falschRohr == 0, liste(falschRohr))
		pruefe("Kanone: Ohne Modell gilt weiter der Ort vom Server", BB.schuss(nil, V3.new(0, 0, 0)) == nil and BB.schuss(bauten("mine", 0)[1].klotz, V3.new(0, 0, 0)) == nil)

		-- f) Schrottpresse: Die Stücke stecken nie ineinander
		local steckt, stuecke, hoehen = {}, {}, {}
		for stufe = 3, 1, -1 do
			Lei.stufe = stufe
			lauf(2.6)
			local pr = bauten("mine", 0)[1]
			local schlimm, flach, lose, luft, drueckt = 0, 99, 0, 0, 0
			lauf(4.8, nil, function()
				local hoch, tief = -99, 99
				for i, s in pr.schrott do
					local lo, hi = kasten(s.teil)
					hoch, tief = math.max(hoch, hi.Y), math.min(tief, lo.Y)
					for j, s2 in pr.schrott do
						if i == j then continue end
						local g, c2, g2 = s.teil.Size, s2.teil.CFrame, s2.teil.Size
						for _, ax in { -0.5, -0.25, 0, 0.25, 0.5 } do
							for _, ay in { -0.5, 0, 0.5 } do
								for _, az in { -0.5, 0, 0.5 } do
									local l = c2:PointToObjectSpace(s.teil.CFrame * V3.new(ax * g.X, ay * g.Y, az * g.Z))
									schlimm = math.max(schlimm, math.min(g2.X / 2 - math.abs(l.X), g2.Y / 2 - math.abs(l.Y), g2.Z / 2 - math.abs(l.Z)))
								end
							end
						end
					end
				end
				flach, lose = math.min(flach, hoch - tief), math.max(lose, hoch - tief)
				-- Solange er presst (0,1 bis 0,36 des Takts), liegt der Stempel auf dem Haufen auf: weder in der Luft noch in den Stücken
				local x = pr.phase % 4.4 / 4.4
				if x > 0.11 and x < 0.35 then
					drueckt += 1
					luft = math.max(luft, math.abs(pr.stempel.wurzel.CFrame.Position.Y - 0.37 - hoch))
				end
			end)
			table.insert(stuecke, #pr.schrott)
			if schlimm > 0.03 then table.insert(steckt, string.format("Stufe %d: %.2f Studs", stufe, schlimm)) end
			if luft > 0.12 or drueckt < 25 then table.insert(steckt, string.format("Stufe %d: Stempel %.2f Studs neben dem Haufen", stufe, luft)) end
			table.insert(hoehen, string.format("%.1f → %.1f", lose, flach))
			if flach > lose * 0.65 then table.insert(steckt, string.format("Stufe %d: gepresst wird kaum (%.2f auf %.2f Studs)", stufe, lose, flach)) end
		end
		pruefe("Schrottpresse: Der Stempel drückt lose Stücke zu einem flachen Ballen, liegt dabei auf ihnen auf, und nie steckt ein Stück mehr als 0,03 Studs in einem anderen", #steckt == 0, if #steckt > 0 then liste(steckt) else table.concat(stuecke, " / ") .. " Stücke, Höhe " .. table.concat(hoehen, ", ") .. " Studs")

		-- g) Schaden: Feuer außen an den Wänden, nicht im Klotz
		local dunkel, drin, brennt = {}, {}, {}
		local function an(b: any, name: string): number
			local n = 0
			for _, e in b.modell:GetDescendants() do
				if e:IsA("ParticleEmitter") and e.Name == name and e.Enabled then
					n += 1
					local p, k = e.Parent.CFrame.Position, b.klotz.Position
					local tief = math.min(b.breit / 2 - math.abs(p.X - k.X), b.breit / 2 - math.abs(p.Z - k.Z), b.hoch * 0.8 - p.Y)
					if tief > 0 then table.insert(drin, string.format("%s %s %.1f tief", b.art, name, tief)) end
				end
			end
			return n
		end
		for _, stufe in { 3, 2, 1 } do
			Lei.stufe = stufe
			lauf(2.6)
			for _, art in { "kern", "tur", "flak", "shd", "mine" } do
				local b = bauten(art, 0)[1]
				local alt = b.klotz:GetAttribute("Leben")
				local stand = {}
				for _, leben in { 1, 0.5, 0.2, 1 } do
					b.klotz:SetAttribute("Leben", leben)
					lauf(0.1)
					table.insert(stand, { an(b, "Qualm"), an(b, "Flammen") })
				end
				b.klotz:SetAttribute("Leben", alt)
				if stand[1][1] + stand[1][2] + stand[4][1] + stand[4][2] > 0 then table.insert(brennt, art .. " heil") end
				if stand[2][1] < 1 or stand[2][2] > 0 then table.insert(dunkel, art .. " halb kaputt auf Stufe " .. stufe) end
				if stand[3][1] < 1 or (stufe > 1 and stand[3][2] < 3) then table.insert(dunkel, art .. " fast kaputt auf Stufe " .. stufe) end
			end
		end
		pruefe("Schaden: Ab zwei Dritteln Leben raucht das Dach, ab einem Drittel brennt es an drei Stellen (auf Niedrig nur Rauch); heil brennt nichts", #dunkel == 0 and #brennt == 0, liste(dunkel) .. liste(brennt))
		pruefe("Schaden: Kein Feuer und kein Rauch entsteht drinnen im Klotz, wo man es nicht sähe", #drin == 0, liste(drin))

		-- Ein Bauwerk wird zerstört: Der Server sagt mit der Explosion, wo es stand; dann fliegt es in Stücke statt einfach zu verschwinden
		do
			local stuecke, ohneStelle = {}, 0
			local horcher = holen("shared/Netz").holen("Effekt").OnClientEvent:Connect(function(art: string, e: any)
				if art ~= "explosion" then return end
				if e.bau then BB.zerstoert(e.bau) else ohneStelle += 1 end -- wie Main.client.luau
			end)
			for _, stufe in { 3, 2, 1 } do
				Lei.stufe = stufe
				RKs.kaufen(kopf, 1)
				lauf(2.6)
				local b = bauten("flak", 0)[1]
				for _, q in RKs.seiten[1].slots do
					if q.b and q.b.modell == b.klotz then RKs.bauSchaden(q.b, 1e9, nil) end
				end
				lauf(0.3)
				table.insert(stuecke, BB.brockenZahl())
				if BB.bauten[b.klotz] then table.insert(stuecke, -99) end
				lauf(4)
				if BB.brockenZahl() > 0 then table.insert(stuecke, -98) end
			end
			horcher:Disconnect()
			pruefe("Bauwerk zerstört: Auf Hoch und Mittel fliegt es in Stücke, nach 4 s liegt nichts mehr da", stuecke[1] >= 15 and stuecke[2] >= 8 and stuecke[3] == 0 and #stuecke == 3 and ohneStelle == 0, table.concat(stuecke, " / ") .. " Stücke")
		end

		-- h) Stromschlag (EMP): Diese Basis wird dunkel, die andere nicht
		Lei.stufe = 3
		lauf(2.6)
		local kernA = bauten("kern", 0)[1]
		local ohne, bilder, drueben = 0, 0, 0
		kernA.klotz:SetAttribute("Emp", true)
		lauf(2, nil, function()
			bilder += 1
			for _, b in BB.bauten do
				if b.seite == 0 and not b.strom then ohne += 1 / 8 end
				if b.seite == 1 and not b.strom then drueben += 1 end
			end
		end)
		kernA.klotz:SetAttribute("Emp", false)
		lauf(0.3)
		local wieder = 0
		for _, b in BB.bauten do
			if not b.strom then wieder += 1 end
		end
		pruefe("EMP: Die getroffene Basis ist dunkel und zuckt nur ab und zu auf, die andere leuchtet weiter; danach geht alles wieder an", ohne / bilder > 0.75 and ohne / bilder < 1 and drueben == 0 and wieder == 0, string.format("%.0f %% der Zeit dunkel", ohne / bilder * 100))

		local function boden(seite: number): number -- die großen Betonplatten unter der Basis gehören zum Schacht
			local n = 0
			for _, b in bauten("silo", seite) do
				for _, p in b.modell:GetDescendants() do
					if p:IsA("BasePart") and p.Size.X > 20 and p.Size.Z > 20 and p.Size.Y < 0.2 then n += 1 end
				end
			end
			return n
		end
		-- Steht zwischen Kamera und Kern etwas im Bild: eine Mauer, der Schacht, der Turm oder das Lager?
		local function verdeckt(von: any, kern: any): boolean
			local weg = kern + V3.new(0, 6, 0) - von
			for i = 0, 40 do
				local p = von + weg * (i / 40)
				if (p - kern).Magnitude < 9.5 then break end
				if Karten.imMauerwerk(p) then return true end
				for _, k in Karten.ordner.Basen:GetChildren() do
					if k:GetAttribute("Basis") == "kern" then continue end
					local rund = k:GetAttribute("Basis") == "silo"
					local x, z, h = (if rund then k.Size.Y else k.Size.X) / 2, k.Size.Z / 2, if rund then k.Size.X else k.Size.Y
					if math.abs(p.X - k.Position.X) < x and math.abs(p.Z - k.Position.Z) < z and p.Y < h then return true end
				end
			end
			return false
		end

		-- i) Kern fällt: Stücke fliegen, die Ruine brennt, Boden, Schacht und Lager bleiben stehen; die Kamera sieht zu
		local fall = {}
		for stufe = 3, 1, -1 do
			for seite = 0, 1 do
				RKs.abbauen()
				Karten.abbauen()
				lauf(0.5)
				if BB.teile ~= 0 or BB.ruinenZahl() ~= 0 or BB.brockenZahl() ~= 0 or BB.faehrt() then table.insert(fall, "Reste nach dem Abbau: " .. BB.teile .. " Teile, " .. BB.ruinenZahl() .. " Ruinen") end
				for _, k in (if workspace:FindFirstChild("Basenbild") then workspace.Basenbild:GetChildren() else {}) do table.insert(fall, "Rest: " .. k.Name) end
				Lei.stufe = stufe
				Karten.bauen(1, D.RAKETENKARTE)
				RKs.aufbauen(3, 720, 720)
				lauf(2.2)
				local s = RKs.seiten[seite + 1]
				local _, spaet9 = los(NR.hammer) -- noch in der Luft, wenn alles entschieden ist
				lauf(0.5)
				-- Was Main.client.luau bei „rkKern“ tut; gleich danach löscht der Server den Klotz
				RB.kernFaellt(s.pos)
				BB.kernfall(s.pos)
				RKs.kernSchaden(s, 1e9, nil)
				if not RKs.vorbei or M.jetzt() - RKs.vorbeiAb > 0.1 then table.insert(fall, "Server: Ende nicht gemerkt") end
				local flogen, wand, weit, blick, sah = 0, 0, 0, 0, 0
				lauf(4.6, nil, function()
					flogen = math.max(flogen, BB.brockenZahl())
					if BB.kamera(cam) then
						sah += 1
						local p = cam.CFrame.Position
						if Karten.imMauerwerk(p) or math.abs(p.X) > D.RAKETENKARTE.w / 2 or math.abs(p.Z) > D.RAKETENKARTE.h / 2 or verdeckt(p, s.pos) then wand += 1 end
						local zum = s.pos + V3.new(0, 6, 0) - p
						weit = math.max(weit, zum.Magnitude)
						blick = math.max(blick, math.deg(math.acos(math.clamp(zum.Unit:Dot(cam.CFrame.LookVector), -1, 1))))
					end
				end)
				local name = "Stufe " .. stufe .. ", Seite " .. seite .. ": "
				if sah < 140 or wand > 0 or weit > 50 or blick > 25 then table.insert(fall, name .. string.format("Kamera %d Bilder, %d verdeckt, %.0f Studs weit, %.0f Grad daneben", sah, wand, weit, blick)) end
				if stufe > 1 and flogen < 20 then table.insert(fall, name .. "nur " .. flogen .. " Stücke fliegen") end
				if BB.ruinenZahl() ~= 1 or #bauten("kern", seite) ~= 0 then table.insert(fall, name .. BB.ruinenZahl() .. " Ruinen") end
				if boden(0) ~= 2 or boden(1) ~= 2 then table.insert(fall, name .. "der Boden der Basis fehlt") end
				if #bauten("silo", seite) ~= 1 or #bauten("lager", seite) ~= 1 or #bauten("mast", seite) ~= 1 or #bauten("kern", 1 - seite) ~= 1 then table.insert(fall, name .. "Schacht, Lager oder die andere Basis fehlt") end
				lauf(RD.RAKETEN[NR.hammer].T - 3)
				if RB.raketen[spaet9.id] then table.insert(fall, name .. "eine Rakete hängt noch in der Luft") end
				if BB.faehrt() and BB.kamera(cam) then table.insert(fall, name .. "die Kamera lässt nicht los") end
				RB.alleWeg()
			end
		end
		pruefe("Kern fällt: Stücke fliegen, eine Ruine bleibt, Boden, Schacht und Lager stehen noch; die Kamera zeigt es 4,6 s lang aus höchstens 50 Studs, nichts verdeckt den Kern", #fall == 0, liste(fall))

		-- j) Nach dem Match ist alles wieder frei
		RKs.abbauen()
		local danach = zu()
		Karten.abbauen()
		lauf(0.5)
		local rest = {}
		for _, o in { workspace:FindFirstChild("Basenbild"), workspace:FindFirstChild("Effekte") } do
			for _, k in (if o then (o :: any):GetChildren() else {}) do
				if string.sub(k.Name, 1, 6) == "Basis_" or k.Name == "Ruine" or k.Name == "Brocken" then table.insert(rest, k.Name) end
			end
		end
		pruefe("Nach dem Match: kein Modell, keine Ruine und kein Stück bleibt liegen, und die Wege sind wieder frei", #rest == 0 and BB.teile == 0 and next(BB.bauten) == nil, liste(rest))
		pruefe("Wege: Schacht, Turm und Lager sperren die Wege, und nach dem Abbau gehen sie wieder auf", gesperrt > danach + 300, gesperrt .. " Felder gesperrt, danach " .. danach)
		RB.amSchacht, RB.ausRohr = nil, nil
		Lei.stufe, cam.CFrame = GRUND, WO
	end)()
end

-- ---------- 8. Bilder im Basis-Menü ----------
do
	local aus, klein, fehlt = {}, {}, {}
	for nr, Rk in RD.RAKETEN do
		if Rk.rb then continue end
		if not PB.gibt(PB.RAKETE + nr) then table.insert(fehlt, Rk.id) continue end
		local vp = M.inst("ViewportFrame", "Probe")
		local l = RB.zeichnen(vp, nr)
		local rand = 0
		-- Die Kamera schaut entlang +Z auf „mitte“ (wie in PerkBild): Bleibt jedes Teil im Bild? 13 Grad = halber Öffnungswinkel
		for _, p in vp:GetDescendants() do
			if p:IsA("BasePart") then
				local c = p.CFrame
				for _, x in { -0.5, 0.5 } do
					for _, y in { -0.5, 0.5 } do
						for _, z in { -0.5, 0.5 } do
							local e = (c * M.CFrame.new(x * p.Size.X, y * p.Size.Y, z * p.Size.Z)).Position - l.mitte
							rand = math.max(rand, math.abs(e.X) / l.weit / math.tan(math.rad(13)), math.abs(e.Y) / l.weit / math.tan(math.rad(13)))
						end
					end
				end
			end
		end
		if rand > 1.06 then table.insert(aus, string.format("%s %.2f", Rk.id, rand)) end
		if rand < 0.6 then table.insert(klein, string.format("%s %.2f", Rk.id, rand)) end
		vp:Destroy()
	end
	pruefe("Basis-Menü: Jede Rakete hat ein eigenes Bild, passt ganz hinein und füllt es aus", #aus == 0 and #klein == 0 and #fehlt == 0, liste(aus) .. liste(klein) .. liste(fehlt))
end

-- ---------- 9. Zwischen den Basen (Feldbild.luau): Waffenständer, Funkturm, Schrott ----------
do
	(function()
		local BB, FB, D, Kampf = holen("client/Basenbild"), holen("client/Feldbild"), holen("shared/Daten"), holen("server/Kampf")
		local GRUND, WO = Lei.stufe, cam.CFrame
		local function lauf(sek: number, jeBild: (() -> ())?)
			M.lauf(sek, function()
				BB.bild(0.03)
				FB.bild(0.03)
				if jeBild then jeBild() end
			end)
		end
		local function alle(art: string): { any }
			local l = {}
			for _, b in BB.bauten do if b.art == art then table.insert(l, b) end end
			return l
		end
		local function zu(): number
			local n = 0
			for _, z in Karten.netz.zu do if z then n += 1 end end
			return n
		end
		-- Kommt die Wegsuche hier durch?
		local function offenBei(pos: any): boolean
			local n = Karten.netz
			return not n.zu[math.floor((pos.Z + n.h / 2) / 1.5) * n.nx + math.floor((pos.X + n.w / 2) / 1.5) + 1]
		end
		local function offene(): number
			local n = 0
			for _, q in RD.STAENDER do
				if offenBei(V3.new((q.x - D.RAKETENKARTE.w * D.MASS / 2) / D.MASS, 0, (q.y - D.RAKETENKARTE.h * D.MASS / 2) / D.MASS)) then n += 1 end
			end
			return n
		end
		-- Punkte außen auf einem Teil: Ecken eines Kastens, Kreis einer Walze, Umriss einer Kugel
		local function rand(p: any): { any }
			local c, g, l = p.CFrame, p.Size, {}
			if p.Shape == M.Enum.PartType.Cylinder then
				local r = math.min(g.Y, g.Z) / 2
				for i = 0, 7 do
					for _, x in { -g.X / 2, g.X / 2 } do table.insert(l, (c * M.CFrame.new(x, math.cos(i * math.pi / 4) * r, math.sin(i * math.pi / 4) * r)).Position) end
				end
			elseif p.Shape == M.Enum.PartType.Ball then
				for _, v in { V3.new(1, 0, 0), V3.new(-1, 0, 0), V3.new(0, 1, 0), V3.new(0, 0, 1), V3.new(0, 0, -1) } do table.insert(l, c.Position + v * (g.X / 2)) end
			else
				for _, x in { -0.5, 0.5 } do
					for _, y in { -0.5, 0.5 } do
						for _, z in { -0.5, 0.5 } do table.insert(l, (c * M.CFrame.new(x * g.X, y * g.Y, z * g.Z)).Position) end
					end
				end
			end
			return l
		end
		RKs.abbauen()
		Karten.abbauen()
		Karten.bauen(1, D.RAKETENKARTE)
		local frei, offenVor = zu(), offene()
		RKs.aufbauen(3, 720, 720)
		local offenDa = offene()
		-- Den Schrott legt der Server selbst hin
		local lief = Kampf.laeuft
		Kampf.laeuft = true
		for _ = 1, 30 do RKs.schritt(1) end
		Kampf.laeuft = lief
		local echte, echtFest = 0, 0
		for _, k in Karten.ordner.Basen:GetChildren() do
			if k:GetAttribute("Basis") == "haufen" then
				echte += 1
				if k.CanCollide or k.CanQuery or k.CanTouch then echtFest += 1 end
			end
		end
		-- zwei Haufen wie vom Server: ein kleiner, ein großer
		local function haufen(wert: number, ort: any): any
			local m = M.inst("Part", "Schrott")
			m.Size, m.Position, m.Anchored, m.CanCollide, m.CanQuery, m.CanTouch = V3.new(1.6, 1, 1.6), ort + V3.new(0, 0.5, 0), true, false, false, false
			m:SetAttribute("Wert", wert)
			m:SetAttribute("Basis", "haufen")
			m.Parent = Karten.ordner.Basen
			return m
		end
		local h1, h2 = haufen(60, V3.new(30, 0, 40)), haufen(130, V3.new(40, 0, 40))

		-- a) Zu jedem Klotz ein Modell, unsichtbar der Klotz, begrenzt die Zahl der Teile, fest, was man sieht
		local fehlt, offen, raus, zahlen, weitest = {}, {}, {}, {}, 0
		local HOECHSTENS = { 420, 750, 1400 }
		cam.CFrame = M.CFrame.lookAt(V3.new(6, 8, -34), V3.new(0, 3, 0)) -- in der Kartenmitte: Hier stehen die meisten Ständer nah
		for stufe = 3, 1, -1 do
			Lei.stufe = stufe
			lauf(2)
			local n = 0
			for _, k in Karten.ordner.Basen:GetChildren() do
				local art = k:GetAttribute("Basis")
				if not BB.PLAN[art].feld then continue end
				n += 1
				local b = BB.bauten[k]
				if not b or k.LocalTransparencyModifier < 1 then
					table.insert(fehlt, art .. " auf Stufe " .. stufe)
					continue
				end
				local fest = art ~= "haufen"
				if k.CanCollide ~= fest or k.CanQuery ~= fest then table.insert(offen, art .. ": Klotz fest = " .. tostring(k.CanCollide)) end
				for _, p in b.modell:GetDescendants() do
					if not p:IsA("BasePart") then continue end
					if p.CanCollide or p.CanQuery or p.CanTouch then table.insert(offen, art .. ": " .. p.Name .. " stößt an") end
					if not fest or p.Name ~= "Basis" or p.Transparency > 0.5 or p.Material == M.Enum.Material.Neon then continue end
					-- Wie weit ragt ein Teil aus den festen Klötzen? Dünne Stangen und die flache Platte am Boden zählen nicht
					local g = p.Size
					if math.min(g.X, g.Y, g.Z) < 0.25 and math.max(g.X, g.Y, g.Z) < 2.4 or p.Position.Y < 0.3 then continue end
					local klotz = { { k.Position, k.Size } }
					if art == "funk" then
						local o = k:FindFirstChild("Funkmast")
						table.insert(klotz, { o.Position, o.Size })
						table.insert(klotz, { V3.new(0, 7.6, 0), V3.new(12.5, 15.2, 12.5) }) -- der Steinblock, auf dem er steht
					end
					for _, e in rand(p) do
						local best = 99
						for _, f in klotz do
							local d = e - f[1]
							best = math.min(best, V3.new(math.max(0, math.abs(d.X) - f[2].X / 2), math.max(0, math.abs(d.Y) - f[2].Y / 2), math.max(0, math.abs(d.Z) - f[2].Z / 2)).Magnitude)
						end
						if best > weitest then weitest = best end
						if best > 0.75 then
							table.insert(raus, string.format("%s %.2f bei y %.1f", art, best, e.Y))
							break
						end
					end
				end
			end
			if n ~= #RD.STAENDER + 3 + echte then table.insert(fehlt, n .. " Klötze auf Stufe " .. stufe) end
			if BB.feldteile > HOECHSTENS[stufe] or BB.feldteile < 100 then table.insert(fehlt, "Stufe " .. stufe .. ": " .. BB.feldteile .. " Teile") end
			table.insert(zahlen, BB.feldteile)
		end
		pruefe("Feld: Zu jedem Waffenständer, zum Funkturm und zu jedem Schrotthaufen steht auf allen drei Grafik-Stufen ein Modell; höchstens 1.400 / 750 / 420 Teile", #fehlt == 0, if #fehlt > 0 then liste(fehlt) else table.concat(zahlen, " / ") .. " Teile")
		pruefe("Feld: Sockel und Mast sind fest, Schrott ist zum Durchlaufen; die Modelle selbst stoßen nirgends an", #offen == 0, liste(offen))
		pruefe("Feld: Was man sieht, ist fest – nichts Großes ragt mehr als 0,75 Studs aus seinem Klotz", #raus == 0, if #raus > 0 then liste(raus) else string.format("höchstens %.2f", weitest))
		-- a2) In jedem Graben, Trichter und im Flussbett liegt der Schrott auf dem Grund (bis R-4.13 schwebte er auf Höhe des Feldes darüber)
		do
			local Fd, RK = holen("shared/RkFeld"), holen("server/Raketen")
			Lei.stufe = 3
			local neue, schwebt, tiefste = {}, {}, 0
			for _, s in Fd.SENKEN do
				local x, z = (s.x0 + s.x1) / 2, (s.z0 + s.z1) / 2
				local h = Fd.senkeHoehe(s, x, z)
				if h > -1 then continue end
				RK.haufenLegen(V3.new(x, h, z), 10)
				table.insert(neue, { q = RK.haufen[#RK.haufen], h = h, s = s })
				tiefste = math.min(tiefste, h)
			end
			for _ = 1, 12 do -- (je Bild entsteht höchstens ein Modell)
				lauf(1)
				local alle = true
				for _, e in neue do alle = alle and BB.bauten[e.q.modell] ~= nil end
				if alle then break end
			end
			for _, e in neue do
				local b = BB.bauten[e.q.modell]
				local unten = math.huge
				for _, p in if b then b.modell:GetDescendants() else {} do
					if p:IsA("BasePart") then
						for _, v in rand(p) do unten = math.min(unten, v.Y) end
					end
				end
				if math.abs(unten - e.h) > 0.6 then table.insert(schwebt, string.format("%s: Grund %.1f, Schrott ab %.1f", tostring(e.s.art), e.h, unten)) end
			end
			pruefe("Schrott: In jedem Graben und Trichter liegt er auf dem Grund, nirgends schwebt er darüber", #neue >= 5 and #schwebt == 0, #neue .. string.format(" Stellen bis %.1f tief ", tiefste) .. liste(schwebt))
			for _, e in neue do
				local i = table.find(RK.haufen, e.q)
				if i then table.remove(RK.haufen, i) end
				e.q.modell:Destroy()
			end
			lauf(1)
			Lei.stufe = 1
		end
		pruefe("Waffenständer: Bots gehen außen herum – an jedem der 16 Sockel ist der Weg gesperrt", offenVor == 16 and offenDa == 0, offenVor .. " offen vorher, " .. offenDa .. " danach")
		pruefe("Schrott: Der Server legt Haufen hin, durch die man laufen und schießen kann", echte >= 3 and echtFest == 0, echte .. " Haufen, " .. echtFest .. " davon fest")

		-- b) Der Ständer zeigt die Waffe, die er verkauft, mit Namen und Preis; sie schwebt und dreht sich
		Lei.stufe = 3
		local falsch, nah, fern = {}, 0, 0
		for _, q in RKs.staender do
			cam.CFrame = M.CFrame.lookAt(q.pos + V3.new(9, 6, 9), q.pos)
			lauf(0.9)
			local b = BB.bauten[q.modell]
			local name = D.WAFFEN[q.wi].n
			if not b then
				table.insert(falsch, name .. ": kein Modell")
				continue
			end
			local texte = {}
			for _, l in b.modell:GetDescendants() do if l:IsA("TextLabel") then table.insert(texte, l.Text) end end
			local soll = holen("shared/Sprache").t(name)
			if b.nr ~= q.wi or texte[1] ~= soll or texte[2] ~= q.p .. " Schrott" then table.insert(falsch, string.format("%s für %d: zeigt Waffe %d, „%s“", name, q.p, b.nr, table.concat(texte, " / "))) end
			local w = b.waffe
			local gier, tief, hoch, weg = nil, 99, 0, 0
			lauf(1, function()
				local c = w.griff.CFrame
				tief, hoch = math.min(tief, c.Position.Y), math.max(hoch, c.Position.Y)
				local g2 = math.atan2(c.LookVector.X, c.LookVector.Z)
				if gier then weg += math.abs((g2 - gier + math.pi) % (2 * math.pi) - math.pi) end
				gier = g2
			end)
			if tief < 1.9 or hoch > 3.6 or weg < 0.6 then table.insert(falsch, string.format("%s schwebt zwischen %.1f und %.1f, dreht sich um %.1f", name, tief, hoch, weg)) end
			if w.fein then nah += 1 end
			-- Länge der Waffe (die Nachbildung bewegt angeschweißte Teile nicht mit – gemessen wird, wie sie gebaut wurde)
			local lo, hi = V3.new(99, 99, 99), V3.new(-99, -99, -99)
			for _, p in w.modell:GetDescendants() do
				if p:IsA("BasePart") and p ~= w.griff and p.Transparency < 1 then
					for _, e in rand(p) do
						lo = V3.new(math.min(lo.X, e.X), math.min(lo.Y, e.Y), math.min(lo.Z, e.Z))
						hi = V3.new(math.max(hi.X, e.X), math.max(hi.Y, e.Y), math.max(hi.Z, e.Z))
					end
				end
			end
			local lang = math.max(hi.X - lo.X, hi.Y - lo.Y, hi.Z - lo.Z)
			if lang < 1.9 or lang > 3.3 then table.insert(falsch, string.format("%s ist %.1f Studs lang", name, lang)) end
			local ab = b.modell
			cam.CFrame = M.CFrame.lookAt(q.pos + V3.new(70, 20, 0), q.pos)
			lauf(0.2)
			if b.modell == ab and b.waffe.fein == false then fern += 1 end
		end
		pruefe("Waffenständer: Er zeigt genau die Waffe, die er verkauft, mit Namen und Preis; sie schwebt über dem Sockel und dreht sich", #falsch == 0, if #falsch > 0 then liste(falsch) else #RKs.staender .. " Ständer")
		pruefe("Waffenständer: Aus der Nähe ist die Waffe ausführlich, aus der Ferne schlicht", nah == #RKs.staender and fern == #RKs.staender, nah .. " nah, " .. fern .. " fern")

		-- c) Funkturm: Der Kreis am Boden ist so groß wie der des Servers; Farbe und Fortschritt folgen dem Server
		local T, F = RKs.funk, nil
		cam.CFrame = M.CFrame.lookAt(V3.new(20, 22, -30), V3.new(0, 20, 0))
		lauf(0.5)
		for _, b in alle("funk") do F = b end
		local kreis, radius = {}, {}
		for _, p in F.modell:GetDescendants() do
			if p.Name == "Kreis" and p.Size.X > 1.5 then
				table.insert(kreis, p)
				local r = math.sqrt(p.Position.X ^ 2 + p.Position.Z ^ 2)
				radius[1], radius[2] = math.min(radius[1] or 99, r), math.max(radius[2] or 0, r)
			end
		end
		local function hell(): number
			local n = 0
			for _, p in kreis do if p.Transparency < 0.1 then n += 1 end end
			return n
		end
		local function farben(c: any): number -- so viele Teile tragen diese Farbe
			local n = 0
			for _, p in F.modell:GetDescendants() do
				if p:IsA("BasePart") and p.Name == "Basis" and math.abs(p.Color.R - c.R) + math.abs(p.Color.G - c.G) + math.abs(p.Color.B - c.B) < 0.02 then n += 1 end
			end
			return n
		end
		local ROT, BLAU = holen("shared/Bau").farbe(D.TEAMFARBEN[1][1]), holen("shared/Bau").farbe(D.TEAMFARBEN[2][1])
		local bild = {}
		for _, s in { { o = -1, c = -1, p = 0 }, { o = -1, c = 1, p = 0.5 }, { o = 1, c = 1, p = 1 }, { o = 1, c = 0, p = 0.3 }, { o = 0, c = 0, p = 1 }, { o = -1, c = 1, p = 0 } } do
			T.o, T.c, T.p = s.o, s.c, s.p
			RKs.funkMerken()
			table.clear(M.gespielt)
			lauf(0.3)
			local laut = 0
			for _, x in M.gespielt do if x.name == "rk_klack" then laut += 1 end end
			table.insert(bild, { hell() / #kreis, farben(ROT), farben(BLAU), laut })
		end
		local function etwa(a: number, b: number): boolean return math.abs(a - b) < 0.03 end
		local stimmt = etwa(bild[1][1], 0) and bild[1][2] + bild[1][3] == 0 and etwa(bild[2][1], 0.5) and bild[2][3] == 0 and etwa(bild[3][1], 1) and bild[3][3] >= 20 and bild[3][2] == 0
			and etwa(bild[4][1], 0.3) and bild[4][3] >= 20 and etwa(bild[5][1], 1) and bild[5][2] >= 20 and bild[5][3] == 0 and etwa(bild[6][1], 0) and bild[6][2] + bild[6][3] == 0
		local text = {}
		for _, x in bild do table.insert(text, string.format("%.0f %% hell, %d rot, %d blau, %d-mal Klack", x[1] * 100, x[2], x[3], x[4])) end
		pruefe("Funkturm: Banner, Ringe und Lichter tragen die Farbe des Teams, das ihn hält; der Kreis am Boden füllt sich mit dem Stand", stimmt, table.concat(text, " | "))
		-- Umbau auf eine andere Grafik-Stufe, während ihn jemand hält: gleiche Farbe, kein Klack
		T.o, T.c, T.p = 0, 0, 1
		RKs.funkMerken()
		lauf(0.3)
		table.clear(M.gespielt)
		Lei.stufe = 2
		lauf(1.2)
		local umbau = 0
		for _, x in M.gespielt do if x.name == "rk_klack" then umbau += 1 end end
		for _, b in alle("funk") do F = b end
		local rotNeu = farben(ROT)
		Lei.stufe = 3
		lauf(1.2)
		for _, b in alle("funk") do F = b end
		pruefe("Funkturm: Es klackt genau einmal, wenn ein Team ihn einnimmt – nicht beim Verlieren und nicht beim Umbau auf eine andere Grafik-Stufe",
			bild[1][4] == 0 and bild[2][4] == 0 and bild[3][4] == 1 and bild[4][4] == 0 and bild[5][4] == 1 and bild[6][4] == 0 and umbau == 0 and F.guete == 3 and rotNeu >= 12, string.format("Umbau: %d-mal Klack, %d rote Teile auf Mittel", umbau, rotNeu))
		local strahl = nil
		for _, g in F.modell:GetDescendants() do if g:IsA("UIGradient") then strahl = g end end
		pruefe("Funkturm: Über den Boden streicht ein Kreissektor wie beim Radar, kein gerader Verlauf", strahl ~= nil and strahl.Type == M.Enum.GradientType.Conical, tostring(strahl and strahl.Type))
		pruefe("Funkturm: Der Kreis am Boden zeigt genau, wo man stehen muss", #kreis >= 20 and etwa(radius[1], RD.FUNKTURM.r / D.MASS) and etwa(radius[2], RD.FUNKTURM.r / D.MASS), string.format("%d Stücke bei %.1f Studs", #kreis, radius[1] or 0))
		local zuviel = 0
		for i = 1, 400 do -- sieben Sekunden einnehmen: höchstens 40 Nachrichten an alle, nicht 400
			T.o, T.c, T.p = -1, 1, i / 400
			local vor = T.modell:GetAttribute("Stand")
			RKs.funkMerken()
			if T.modell:GetAttribute("Stand") ~= vor then zuviel += 1 end
		end
		pruefe("Funkturm: Beim Einnehmen gehen höchstens 40 Nachrichten an alle", zuviel <= 41 and zuviel >= 30, zuviel)

		-- d) Schrott: Die Stücke fliegen zu dem, der ihn einsammelt; ist niemand da, verschwindet er einfach
		cam.CFrame = M.CFrame.lookAt(V3.new(35, 8, 26), V3.new(35, 1, 40))
		lauf(0.6)
		local wer = M.inst("Model", "Sammler")
		local w = M.inst("Part", "HumanoidRootPart")
		w.Position = V3.new(33, 2.3, 41)
		w.Parent, wer.Parent = wer, workspace
		table.clear(M.gespielt)
		h1:Destroy()
		local meist, naechst = 0, 99
		lauf(0.9, function()
			meist = math.max(meist, FB.fliegend())
			w.Position += V3.new(0.1, 0, 0)
			for _, p in workspace.Effekte:GetChildren() do if p.Name == "Schrott" then naechst = math.min(naechst, (p.Position - w.Position).Magnitude) end end
		end)
		local klang = 0
		for _, x in M.gespielt do if x.name == "rk_schrott" then klang += 1 end end
		local liegt = 0
		for _, p in workspace.Effekte:GetChildren() do if p.Name == "Schrott" then liegt += 1 end end
		w.Position = V3.new(80, 2.3, 41)
		h2:Destroy()
		local einsam = 0
		lauf(0.5, function() einsam = math.max(einsam, FB.fliegend()) end)
		pruefe("Schrott: Beim Einsammeln fliegen die Stücke zum Roboter und scheppern einmal, danach liegt nichts mehr da; sonst verschwindet der Haufen einfach", meist >= 10 and naechst < 1.2 and klang == 1 and liegt == 0 and FB.fliegend() == 0 and einsam == 0 and #alle("haufen") == echte,
			string.format("%d Stücke, bis auf %.1f Studs heran, %d-mal Scheppern, %d liegen noch, ohne Roboter %d", meist, naechst, klang, liegt, einsam))
		wer:Destroy()

		-- „Niedrig“ räumt kleine Zierteile der Karte weg: Der Klotz des Schrotthaufens ist klein und nicht fest, muss aber bleiben
		do
			Lei.start()
			Lei.stufe = 1
			local puls = game:GetService("RunService").Heartbeat
			local klein = M.inst("Part", "Schraube")
			klein.Size, klein.Anchored, klein.CanCollide, klein.CanQuery = V3.new(1, 1, 1), true, false, false
			klein.Parent = Karten.ordner
			local neu = haufen(80, V3.new(36, 0, 44))
			M.lauf(1.5, function() puls:Fire(0.03) end)
			local da, zuSehen = 0, 0
			for _, k in Karten.ordner.Basen:GetChildren() do
				if k:GetAttribute("Basis") == "haufen" then
					da += 1
					if BB.bauten[k] and BB.bauten[k].modell.Parent then zuSehen += 1 end
				end
			end
			pruefe("Schrott: Auch auf „Niedrig“ bleibt jeder Haufen zu sehen (andere kleine Zierteile räumt das Spiel dort weg)", da == echte + 1 and zuSehen == da and klein.Parent == nil, da .. " Haufen da, " .. zuSehen .. " zu sehen, Schraube weg: " .. tostring(klein.Parent == nil))
			neu:Destroy()
			lauf(0.3)
			Lei.stufe = 3
			lauf(1)
		end

		-- e) Nach dem Match ist alles weg
		RKs.abbauen()
		lauf(0.5)
		pruefe("Feld: Nach dem Match bleibt nichts stehen, und alle Wege sind wieder frei", BB.feldteile == 0 and BB.teile == 0 and zu() == frei and offene() == 16, BB.feldteile .. " Teile, " .. zu() - frei .. " Felder zu viel gesperrt")
		Lei.stufe, cam.CFrame = GRUND, WO
	end)()
end

-- ---------- 10. Töne ----------
do
	local fehlt = {}
	for _, name in { "rk_start", "rk_zisch", "rk_flug", "rk_pfeifen", "rk_klein", "rk_titan", "rk_druck", "rk_fern", "rk_truemmer", "rk_emp", "rk_blitz", "rk_schrott", "rk_feuer", "rk_brand", "rk_abfang", "rk_flak", "rk_sirene", "rk_luke", "rk_klack", "rk_dampf", "rk_lift", "rk_zuendung", "rk_steigen", "rk_presse", "rk_turm" } do
		local e = Ton.NEU[name]
		if not e or #e.id == 0 or not e.ersatz then table.insert(fehlt, name) end
	end
	pruefe("Töne: Start, Flug, Pfeifen, jeder Einschlag, Abwehr, Sirene, Luke, Zündung, Aufzug, Presse und Kanone haben eigene Aufnahmen und einen Ersatz, falls sie nicht laden", #fehlt == 0, liste(fehlt))
end

-- ---------- 11. Kern, Bauwerke und Nebenbauten sind fest – auch für jemanden, der schummelt ----------
do
	(function()
		local Kampf, Netz = holen("server/Kampf"), holen("shared/Netz")
		local Schuss, SZ = Netz.holen("Schuss"), Kampf.SCHUTZ.zaehler
		local karteVor, schwereVor = M.karte, workspace.Gravity
		M.karte = function() return Karten.ordner end -- damit Strahlen auch die Karte treffen
		workspace.Gravity = 93.75
		Kampf.modus = "rk"
		Kampf.start()
		RKs.start()
		RKs.aufbauen(3, M.jetzt() + 1e5, 720)
		Kampf.laeuft = true
		local mk = Karten.aktuell
		local sp = M.spieler("Schummler", 7101)
		local k = Kampf.neu({ name = "Schummler", spieler = sp, team = 0 })
		local g = Kampf.neu({ name = "Gegner", bot = true, team = 1 })
		for _, x in { k, g } do
			x.ups = {}
			RKs.dazu(x)
			Kampf.aufstellen(x, RKs.startpunkt(x))
		end
		g.stunBis, g.schrott = 1e9, 99999
		for _, was in { 0, 1, 2, 3 } do RKs.kaufen(g, was) end
		Kampf.figurWeg(g)
		g.lebt = false
		M.lauf(1)
		local es = RKs.seiten[2]
		local function alarme(): number return SZ.mauer + SZ.tempo + SZ.flug + SZ.ort end

		-- Wiederkommen: von den drei Plätzen der, der am weitesten vom nächsten Gegner weg ist; ist keiner in der Nähe, entscheidet der Zufall
		do
			local eigene, nie, plaetze = RKs.seiten[1], 0, {}
			for _, q in eigene.sp do
				Kampf.aufstellen(g, V3.new(q.X, 3.2, q.Z))
				for _ = 1, 20 do
					local o = RKs.startpunkt(k)
					if V3.new(o.X - q.X, 0, o.Z - q.Z).Magnitude > 5 then nie += 1 end
				end
			end
			Kampf.figurWeg(g)
			g.lebt = false
			for _ = 1, 60 do
				local o = RKs.startpunkt(k)
				for i, q in eigene.sp do
					if V3.new(o.X - q.X, 0, o.Z - q.Z).Magnitude < 3 then plaetze[i] = true end
				end
			end
			pruefe("Startplatz im Raketenkrieg: nie der, an dem ein Gegner steht; ohne Gegner in der Nähe jeder der drei", #eigene.sp == 3 and nie == 60 and plaetze[1] and plaetze[2] and plaetze[3], nie .. " von 60 Starts woanders")
		end

		-- a) Hineinlaufen (Anstoßen abgeschaltet), mit normalem Tempo bis in die Mitte: Der Server stellt ihn wieder hinaus, und von innen zählt kein Schuss
		local feste: { any } = {}
		for _, t in workspace.Karte.Basen:GetChildren() do
			if t:IsA("BasePart") and t:GetAttribute("Basis") ~= "stand" and t.Position.X > -20 then table.insert(feste, t) end
		end
		local drin, raus, innen, arten = {}, 0, 0, {}
		for _, t in feste do
			local halb = if t.Shape == M.Enum.PartType.Cylinder then t.Size.Y / 2 else math.max(t.Size.X, t.Size.Z) / 2
			local mitte = V3.new(t.Position.X, math.max(2.3, t.Position.Y - 3), t.Position.Z)
			arten[t.Name] = true
			k.wurzel.CFrame = M.CFrame.new(mitte + V3.new(-halb - 2, 0, 0))
			k.hp = k.maxHp -- mitten in der fremden Basis: Die Türme dort sollen ihn nicht vorher zerstören
			k.pruefFigur, k.flugFigur, k.startOrt, k.gutPos, k.schussSperre = nil, nil, nil, nil, 0
			M.lauf(0.3)
			local von = k.wurzel.Position
			local weg = (mitte - von).Magnitude
			local vor = SZ.mauer
			local ab = M.jetzt()
			while M.jetzt() - ab < weg / 20 + 0.4 and SZ.mauer == vor do -- 20 Studs je Sekunde: nicht zu schnell; in der Mitte bleibt er noch 0,4 s stehen
				k.wurzel.CFrame = M.CFrame.lookAt(von + (mitte - von) * math.min(1, (M.jetzt() - ab) * 20 / weg), mitte + V3.new(0.1, 0, 0))
				k.flugFigur, k.hp = nil, k.maxHp
				M.lauf(0.03)
			end
			local p, h = k.wurzel.Position - t.Position, t.Size / 2
			if t.Shape == M.Enum.PartType.Cylinder then h = V3.new(t.Size.Y / 2, t.Size.X / 2, t.Size.Z / 2) end
			if math.abs(p.X) < h.X - 0.6 and math.abs(p.Z) < h.Z - 0.6 and math.abs(p.Y) < h.Y then table.insert(drin, t.Name) else raus += 1 end
			-- gleich noch einmal hinein und im selben Augenblick schießen: auf den Kern, in dem er steckt
			if t.Name == "Kern" then
				es.hp = es.mhp
				k.wurzel.CFrame = M.CFrame.new(mitte)
				k.ammo, k.letzterSchuss, k.stunBis, k.schussSperre, k.ladenBis, k.ladenEnde, k.blickGut = 5, -100, 0, 0, 0, 0, 0
				Schuss.OnServerEvent:Fire(sp, { { pos = mitte + V3.new(1, 0.5, 0), teil = t } })
				innen = es.mhp - es.hp
			end
		end
		local zahlArten = 0
		for _ in arten do zahlArten += 1 end
		pruefe("Schummel-Schutz: Wer in Kern, Bauwerk, Startschacht, Turm, Lager oder Funkturm hineinläuft, steht gleich wieder draußen; von innen zählt kein Schuss", #drin == 0 and raus >= 9 and zahlArten >= 9 and innen == 0,
			(if #drin > 0 then "bleibt stecken in " .. liste(drin) else raus .. " geprüft") .. ", Schaden von innen " .. innen)

		-- b) Kern und Bauwerke ganz hinter einer Mauer: Ein gemeldeter freier Punkt in der Luft daneben zählt nicht. Was man sieht, zählt immer.
		local ziele: { any } = { { teil = es.modell, hp = function() return es.hp + es.sh end, voll = function() es.hp = es.mhp end } }
		for _, q in es.slots do
			if q.b then
				local b = q.b
				table.insert(ziele, { teil = b.modell, hp = function() return b.hp end, voll = function() b.hp = b.mhp end })
			end
		end
		local function schuss(z: any, ort: any, punkt: any): boolean
			z.voll()
			k.wurzel.CFrame = M.CFrame.lookAt(ort, V3.new(punkt.X, ort.Y, punkt.Z))
			k.pruefFigur, k.flugFigur, k.startOrt = nil, nil, nil -- hierher versetzt ihn der Test, nicht der Spieler
			k.hp, k.ammo, k.letzterSchuss, k.schussSperre, k.ladenBis, k.ladenEnde, k.stunBis, k.blickGut = 100, 5, -100, 0, 0, 0, 0, 0
			local vor = z.hp()
			Schuss.OnServerEvent:Fire(sp, { { pos = punkt, teil = z.teil } })
			return z.hp() < vor
		end
		local function sichtbar(auge: any, teil: any): boolean
			local c, h = teil.Position, teil.Size / 2
			for i = 0, 5 do
				for j = 0, 5 do
					local u, v = (i / 5 * 2 - 1) * 0.98, (j / 5 * 2 - 1) * 0.98
					for _, p in { V3.new(h.X, u * h.Y, v * h.Z), V3.new(-h.X, u * h.Y, v * h.Z), V3.new(u * h.X, v * h.Y, h.Z), V3.new(u * h.X, v * h.Y, -h.Z), V3.new(u * h.X, h.Y, v * h.Z) } do
						local hit = workspace:Raycast(auge, (c + p - auge) * 1.001, Karten.strahlKarte())
						if hit and hit.Instance == teil then return true end
					end
				end
			end
			return false
		end
		-- Strahlen rechnet die Nachbildung gegen den eckigen Umriss runder Teile (Startschacht): In dessen Ecken ist im Spiel Luft, hier steckte das Auge im Schacht
		local function rundeEcke(x: number, z: number): boolean
			for _, w in M.waende() do
				if w.rund and x > w.x0 and x < w.x1 and z > w.z0 and z < w.z1 then return true end
			end
			return false
		end
		local verdeckt, trotzdem, ehrlich, zaehlt = 0, 0, 0, 0
		for _, z in ziele do
			for _ = 1, 170 do
				local w, r = math.random() * math.pi * 2, 8 + math.random() * 40
				local p = V3.new(z.teil.Position.X + math.cos(w) * r, 2, z.teil.Position.Z + math.sin(w) * r)
				if math.abs(p.X) > mk.w / 2 - 3 or math.abs(p.Z) > mk.h / 2 - 3 or M.blockiert(p.X, p.Z) or rundeEcke(p.X, p.Z) then continue end
				local auge = p + V3.new(0, 1.5, 0)
				if sichtbar(auge, z.teil) then
					-- ehrlich: irgendwohin auf das Teil zielen, auch auf Kanten; gemeldet wird, was der eigene Strahl trifft
					local h = z.teil.Size / 2
					local punkt = z.teil.Position + V3.new((math.random() * 2 - 1) * h.X, (math.random() * 2 - 1) * h.Y, (math.random() * 2 - 1) * h.Z)
					local hit = workspace:Raycast(auge, (punkt - auge).Unit * 50, Karten.strahlKarte())
					if hit and hit.Instance == z.teil then
						ehrlich += 1
						if schuss(z, p, hit.Position) then zaehlt += 1 end
					end
				else
					local weit = z.teil.Size.Magnitude / 2 + 6
					for _ = 1, 120 do
						local a, b = math.random() * math.pi * 2, math.random() * 1.2
						local q = z.teil.Position + V3.new(math.cos(a) * math.cos(b), math.sin(b), math.sin(a) * math.cos(b)) * (weit * (0.75 + math.random() * 0.24))
						if (q - auge).Magnitude < 50 and q.Y > 0.2 and Kampf.sicht(auge, q) then
							verdeckt += 1
							if schuss(z, p, q) then trotzdem += 1 end
							break
						end
					end
				end
			end
		end
		pruefe("Schummel-Schutz: Liegt ein Bauwerk oder der Kern ganz hinter einer Mauer, zählt kein gemeldeter Punkt in der Luft daneben", verdeckt >= 40 and trotzdem == 0, trotzdem .. " von " .. verdeckt)
		pruefe("Kern und Bauwerke: Wer sie sieht und trifft, dessen Schuss zählt immer", ehrlich >= 100 and zaehlt == ehrlich, zaehlt .. " von " .. ehrlich)

		-- c) Ein Bauwerk entsteht, wo gerade jemand steht (Spieler oder Bot): Er steht danach frei daneben, ohne Alarm – auch wenn sein Rechner noch 0,5 s die alte Stelle meldet
		local leute: { any } = { k }
		for i = 1, 5 do
			local x = Kampf.neu({ name = "Bauhelfer" .. i, spieler = if i <= 2 then M.spieler("Bauhelfer" .. i, 7110 + i) else nil, bot = i > 2, team = 0 })
			x.ups = {}
			RKs.dazu(x)
			table.insert(leute, x)
		end
		local BREIT = { [0] = 4.75, 5.25, 4.4, 5.25 }
		local faelle, steckt, wand, gesperrt, weit = 0, 0, 0, 0, 0
		local vorAlarm = alarme()
		local s = RKs.seiten[1]
		for platz = 1, #s.slots do
			for art = 0, 3 do
				for _, q in s.slots do
					if q.b and q.b.art ~= -1 then RKs.bauSchaden(q.b, 1e9, nil, false) end
				end
				local q = s.slots[platz]
				local vor: { [any]: any } = {}
				for _, x in leute do
					local p: any
					for _ = 1, 300 do
						local r = BREIT[art] / 2 + 1.2
						p = V3.new(q.pos.X + (math.random() * 2 - 1) * r, 2.3 + (if math.random() < 0.3 then math.random() * 4 else 0), q.pos.Z + (math.random() * 2 - 1) * r)
						if not M.blockiert(p.X, p.Z) then break end
					end
					Kampf.aufstellen(x, V3.new(p.X, 3.2, p.Z))
					x.wurzel.CFrame = M.CFrame.new(p)
					x.pruefFigur, x.startOrt, x.schussSperre, x.schutzBis, x.stunBis, x.hp, x.maxHp = nil, nil, 0, 0, 1e9, 1e6, 1e6
					vor[x] = p
				end
				local function melden()
					for x, p in vor do
						if x.spieler and x.wurzel then x.wurzel.CFrame = M.CFrame.new(p) end
					end
				end
				M.lauf(0.15, melden)
				k.schrott = 99999
				local merk = {}
				for i, y in s.slots do
					if i ~= platz then
						merk[i] = y.b or false
						y.b = { art = -1 } -- nur für diesen Kauf belegt, damit genau dieser Platz drankommt
					end
				end
				RKs.kaufen(k, art)
				for i, b in merk do s.slots[i].b = b or nil end
				if not q.b then continue end
				local m = q.b.modell
				M.lauf(0.5, melden)
				M.lauf(0.15)
				for x, p in vor do
					faelle += 1
					local v, h = x.wurzel.Position - m.Position, m.Size / 2
					if math.abs(v.X) < h.X - 0.5 and math.abs(v.Z) < h.Z - 0.5 and math.abs(v.Y) < h.Y then steckt += 1 end
					if (x.schussSperre or 0) > M.jetzt() then gesperrt += 1 end
					weit = math.max(weit, V3.new(x.wurzel.Position.X - p.X, 0, x.wurzel.Position.Z - p.Z).Magnitude)
				end
				RKs.bauSchaden(q.b, 1e9, nil, false)
				for x, p in vor do -- Bauwerk weg: Steht er frei, und ist zwischen alter und neuer Stelle keine Wand?
					local a, b = V3.new(p.X, 2.3, p.Z), V3.new(x.wurzel.Position.X, 2.3, x.wurzel.Position.Z)
					if M.blockiert(b.X, b.Z) or ((a - b).Magnitude > 0.01 and not Kampf.sicht(a, b)) then wand += 1 end
				end
			end
		end
		pruefe("Bauen: Wer gerade auf dem Bauplatz steht, kommt daneben ins Freie – kein Alarm, keine Sperre, höchstens 8 Studs weit", faelle >= 100 and steckt == 0 and wand == 0 and gesperrt == 0 and alarme() == vorAlarm and weit < 8,
			string.format("%d Fälle, %d stecken, %d in einer Wand, %d gesperrt, %d Alarme, weitester Weg %.1f", faelle, steckt, wand, gesperrt, alarme() - vorAlarm, weit))
		-- Kern gefallen: Bis zur Siegerehrung zeigt die Kamera ihn, niemand kann sich wehren – also wird auch niemand mehr getroffen
		if not k.lebt then Kampf.aufstellen(k, RKs.startpunkt(k)) end
		Kampf.laeuft = true
		k.schutzBis, k.hp = 0, k.maxHp
		Kampf.schaden(k, 20, g)
		local vorFall = k.maxHp - k.hp
		k.hp = k.maxHp
		RKs.kernSchaden(es, 1e9, k)
		Kampf.schaden(k, 20, g)
		pruefe("Kern gefallen: Bis zur Siegerehrung nimmt niemand mehr Schaden", vorFall > 0 and RKs.vorbei and k.hp == k.maxHp, string.format("vorher %.0f, danach %.0f", vorFall, k.maxHp - k.hp))
		-- … und die Bots bleiben stehen: Ein Laufbefehl gilt, bis der nächste kommt. Bis R-3.3 liefen 30 von 40 die ganzen Sekunden bis zur Siegerehrung geradeaus weiter, bis 44 Studs weit.
		do
			local rennt, wach = 0, {}
			Kampf.laeuft = true
			M.lauf(0.2)
			for i = 1, 4 do
				local b = Kampf.neu({ name = "Läufer" .. i, bot = true, team = i % 2, stufe = "normal" })
				b.ups = {}
				RKs.dazu(b)
				Kampf.aufstellen(b, RKs.startpunkt(b))
				b.stunBis = 1e9 -- er denkt nicht selbst: Der Laufbefehl unten ist sein letzter
				table.insert(wach, b)
			end
			M.lauf(0.2)
			Kampf.laeuft = false
			for _, b in wach do b.hum:Move(V3.new(1, 0, 0)) end
			M.lauf(0.1)
			local ab = {}
			for _, b in wach do ab[b] = b.wurzel.Position end
			M.lauf(1)
			for _, b in wach do if (b.wurzel.Position - ab[b]).Magnitude > 1 then rennt += 1 end end
			pruefe("Kern gefallen: Auch die Bots bleiben stehen, statt mit dem letzten Laufbefehl weiterzurennen", rennt == 0, rennt .. " von " .. #wach .. " laufen weiter")
		end
		Kampf.laeuft = false
		for i = #Kampf.liste, 1, -1 do
			Kampf.figurWeg(Kampf.liste[i])
			Kampf.entfernen(Kampf.liste[i])
		end
		RKs.abbauen()
		M.lauf(0.5)
		M.karte, workspace.Gravity = karteVor, schwereVor
	end)()
end

for _, f in M.fehler do table.insert(M.warnungen, f) end
pruefe("Keine Fehler und keine Warnungen bei allen Raketen, Stufen und Einschlägen", #M.warnungen == 0, string.sub(liste(M.warnungen), 1, 500))
pruefe("Nichts benutzt, was echtes Roblox ablehnt (Eigenschaft, Wert, Klasse, Enum)", #M.verboten == 0, if #M.verboten > 0 then #M.verboten .. "x, z. B. " .. table.concat(M.verboten, " | ", 1, math.min(3, #M.verboten)) else "")
print(string.format("%d Raketen-Prüfungen bestanden, %d rot", gut, schlecht))
if schlecht > 0 then error("rot") end
