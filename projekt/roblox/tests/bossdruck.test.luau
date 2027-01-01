-- ===== Druck der Bosse (tests/bossdruck.sh) =====
M.studio = true
local V3 = M.Vector3
local Netz, Karten, Kampf, Bosse, BB = holen("shared/Netz"), holen("server/Karten"), holen("server/Kampf"), holen("server/Bosse"), holen("shared/BossBau")
M.karte = function() return Karten.ordner end
Kampf.start()
local flaechen, taten, treffer = {}, {}, {}
Netz.holen("Effekt").OnClientEvent:Connect(function(art, e)
	if art == "bossflaeche" then table.insert(flaechen, { f = e, zeit = M.jetzt() })
	elseif art == "bosstat" then table.insert(taten, { e = e, zeit = M.jetzt() }) end
end)
local nummer = 7100
local function aufbau(id: string, welle: number): (any, any)
	Kampf.laeuft = false
	Kampf.alleWeg()
	for i = #Kampf.liste, 1, -1 do Kampf.entfernen(Kampf.liste[i]) end
	-- eine Halle mit ein paar Kisten und Pfeilern, so groß wie ein großer Raum im Sperrwerk
	Karten.bauen(1, { w = 130, h = 100, th = "hall", n = "Bosse", parts = { { 34, 30, 5, 5, 0, 5 }, { 92, 26, 4, 4, 0, 14 }, { 36, 70, 4, 4, 0, 14 }, { 90, 66, 7, 4, 0, 5 } } })
	Kampf.modus, Kampf.laeuft = "zm", true
	Kampf.beiRuf, Kampf.beiTod = function() end, function() end
	table.clear(flaechen) table.clear(taten) table.clear(treffer)
	nummer += 1
	local m = Kampf.neu({ name = "M" .. nummer, spieler = M.spieler("M" .. nummer, nummer) })
	m.ups = {}
	Kampf.aufstellen(m, V3.new(0, 3.2, -26))
	m.schutzBis = 0
	local k = Kampf.neu({ name = id, zombie = true, art = id })
	local W = holen("server/Wellen")
	k.welle, k.maxHp, k.tempo, k.hieb = welle, 1e6, W.werte(welle, 1).tempo * Bosse.ARTEN[id].tempo, 20
	Kampf.aufstellen(k, V3.new(0, 3.4, 8))
	return k, m
end

-- ---------- Ein gewöhnlicher Mensch ----------
-- Sieht jede Fläche erst nach 0,45 s und läuft dann mit 16,9 Studs je Sekunde auf dem kürzesten Weg aus der, in der er steht. Was dahinter kommt, bedenkt er
-- erst, wenn er darin steht. Sonst läuft er schießend um den Boss herum, mal links, mal rechts, und geht nicht in eine Fläche hinein, die er schon sieht.
local TEMPO, SEHEN = 16.9, 0.45
local RICHTUNGEN = {}
for i = 0, 15 do RICHTUNGEN[i + 1] = V3.new(math.sin(i * math.pi / 8), 0, math.cos(i * math.pi / 8)) end
local function imRaum(q: any): boolean return math.abs(q.X) < 62 and math.abs(q.Z) < 47 and not Karten.imMauerwerk(q) end
local function mensch(s: any, m: any, k: any)
	local jetzt, p = M.jetzt(), m.wurzel.Position
	local sicht = {}
	for i = #flaechen, 1, -1 do
		local x = flaechen[i]
		local ende = x.zeit + x.f.sek + (x.f.halt or 0) + 0.1
		if jetzt > ende + 4 then break end
		if jetzt < ende and jetzt - x.zeit >= SEHEN then table.insert(sicht, x) end
	end
	local function drin(q: any): any
		local best, wann = nil, math.huge
		for _, x in sicht do
			if BB.drin(x.f, q, -0.7) and x.zeit + x.f.sek < wann then best, wann = x, x.zeit + x.f.sek end
		end
		return best
	end
	local dir = V3.zero
	local x = drin(p)
	if x then
		if s.vor ~= x then
			local bw = math.huge
			for _, r in RICHTUNGEN do
				for weit = 1, 34 do
					local q = p + r * weit
					if not imRaum(q) then break end
					if not BB.drin(x.f, q, -0.7) then
						if weit < bw then bw, s.flucht = weit, r end
						break
					end
				end
			end
			s.vor = x
		end
		dir = s.flucht or V3.zero
	else
		s.vor = nil
		if jetzt > (s.wechsel or 0) then s.wechsel, s.seite = jetzt + 0.8 + math.random() * 1.8, if math.random() < 0.5 then 1 else -1 end
		local v = p - k.wurzel.Position
		v = V3.new(v.X, 0, v.Z)
		local d = math.max(0.1, v.Magnitude)
		local r = v / d
		dir = (r * (if d < 14 then 1 elseif d > 26 then -1 else 0) + V3.new(-r.Z, 0, r.X) * (s.seite * 0.9)).Unit
		if not imRaum(p + dir * 4) then s.seite = -s.seite dir = (V3.new(-p.X, 0, -p.Z) + V3.new(0.1, 0, 0)).Unit end
		if drin(p + dir * 2.5) then dir = -dir if drin(p + dir * 2.5) then dir = V3.zero end end
	end
	m.hum.WalkSpeed = TEMPO
	m.hum:Move(dir)
end

local KEIN_ANGRIFF = { umbau = true, armab = true, polschild = true, ruf = true, weckruf = true, ueberhitzen = true }
local quoten, anzahl = 0, 0
local LAEUFE = { { "koenig", 10 }, { "koenig", 20 }, { "saege", 30 }, { "magnet", 35 }, { "hornisse", 40 }, { "ofen", 45 }, { "drache", 50 }, { "titan", 100 }, { "waechter", 30 } }
local echt = Kampf.schaden
Kampf.schaden = function(z, betrag, von, ...)
	local vor = z.hp
	local r = echt(z, betrag, von, ...)
	if von and von.zombie and not z.zombie and z.hp < vor then table.insert(treffer, { betrag = vor - z.hp, zeit = M.jetzt(), tat = von.b and von.b.tat, glut = z.bossRuhe ~= nil and z.bossRuhe < M.jetzt() + 0.5 }) end
	return r
end
print(string.format("%-14s %7s %8s %8s %9s %9s %9s", "Boss/Welle", "Angriffe", "getroff.", "Quote", "je Minute", "höchster", "1,5-s-Sum."))
for _, l in LAEUFE do
	local id, welle = l[1], l[2]
	if NUR_WER ~= "" and NUR_WER ~= id then continue end
	local angriffe, getroffen, hoechster, kette, sek, dicht, zahl = 0, 0, 0, 0, 0, 99, 0
	local womit = {}
	for lauf = 1, 6 do
		local k, m = aufbau(id, welle)
		local s, ab = {}, M.jetzt()
		M.lauf(100, function()
			m.hp = m.maxHp
			mensch(s, m, k)
			local t = M.jetzt() - ab
			if t > 40 then k.hp = math.min(k.hp, k.maxHp * 0.45) end
			if t > 70 and BB.phasen(id)[2] then k.hp = math.min(k.hp, k.maxHp * 0.2) end
		end)
		sek += 100
		-- ein Angriff = eine Meldung mit Fläche; getroffen, wenn bis zur nächsten Meldung Schaden ankam
		local echte = {}
		for _, t in taten do if not KEIN_ANGRIFF[t.e.tat] then table.insert(echte, t) end end
		angriffe += #echte
		for i, t in echte do
			local bis = if echte[i + 1] then echte[i + 1].zeit + 0.5 else math.huge
			local von = t.zeit + (if i > 1 then 0.5 else 0)
			for _, h in treffer do if h.zeit >= von and h.zeit < bis then getroffen += 1 womit[t.e.tat] = (womit[t.e.tat] or 0) + 1 break end end
		end
		local letzter: number? = nil
		for i, h in treffer do
			zahl += 1
			hoechster = math.max(hoechster, h.betrag)
			local summe = 0
			for j = i, #treffer do if treffer[j].zeit - h.zeit <= 1.5 then summe += treffer[j].betrag end end
			kette = math.max(kette, summe)
			-- (Glut am Boden brennt zweimal je Sekunde, das ist kein Treffer des Bosses)
			if not h.glut then
				if letzter then dicht = math.min(dicht, h.zeit - letzter) end
				letzter = h.zeit
			end
		end
	end
	local quote = 100 * getroffen / math.max(1, angriffe)
	local w = {}
	for n, z in womit do table.insert(w, n .. " " .. z) end
	table.sort(w)
	print(string.format("%-14s %7d %8d %6.0f %% %9.1f %9.1f %9.1f   dichteste %.2f s   %s", id .. " " .. welle, angriffe, getroffen, quote, zahl * 60 / sek, hoechster, kette, dicht, table.concat(w, ", ")))
	if not NUR_MESSEN then
		-- je Boss sind es nur gut 100 Angriffe, der Zufall streut also; genau gezielt wird im Mittel aller (unten)
		local von, bis = if welle <= 20 then 2 else 6, if welle <= 20 then 25 else 38
		if welle > 20 then quoten += quote anzahl += 1 end
		pruefe(string.format("%s (Welle %d): trifft einen gewöhnlichen Menschen ab und zu (%d bis %d von 100 Angriffen)", Bosse.ARTEN[id].n, welle, von, bis), quote >= von and quote <= bis, string.format("%.0f %%", quote))
		pruefe("… kein Treffer nimmt mehr als 45, in 1,5 s zusammen nie das ganze Leben, nach jedem Treffer eine Sekunde Ruhe", hoechster <= 45.01 and kette < 90 and dicht >= 0.99, string.format("%.1f, %.1f, %.2f s", hoechster, kette, dicht))
	end
end
if not NUR_MESSEN and NUR_WER == "" then pruefe("Ab Welle 30 treffen die Bosse im Mittel mit 15 bis 30 von 100 Angriffen", quoten / anzahl >= 15 and quoten / anzahl <= 30, string.format("%.0f %%", quoten / anzahl)) end
fehlerZeigen("Bosse")
if NUR_MESSEN then return end
print(if ok then "bossdruck: alle " .. n .. " Prüfungen bestanden" else "bossdruck: FEHLER")
if not ok then error("bossdruck: nicht alle Prüfungen bestanden", 0) end
