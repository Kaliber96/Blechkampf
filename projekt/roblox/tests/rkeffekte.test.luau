-- ===== Raketenkrieg: was man sieht und hört =====
-- Server und Spieler-Teil laufen echt; Menschen stehen still, Bots sind betäubt. Gezählt wird, was in der Nachbildung geschieht: Ausstoß × Lebenszeit der Teilchen,
-- leuchtende Lampen, laufende Töne. Zeiten vergleichen nur alten und neuen Stand auf demselben Rechner, sie sagen nichts über echtes Roblox.
M.studio = true
workspace:SetAttribute("PauseStart", 3)
workspace:SetAttribute("TestModus", "rk")
local Sp = game:GetService("Players")
local V3 = M.Vector3
local X, RD, Wa = holen("shared/RkZusatz"), holen("shared/RaketenDaten"), holen("shared/RkWaren")
workspace.CurrentCamera.ViewportSize = M.Vector2.new(1280, 720)
-- ---------- Zähler ----------
local fliegend: { { bis: number, n: number } } = {} -- ausgestoßene Teilchen, solange sie leben
local ausstoss = {} :: { [string]: number }
local ohneRand = 0
local klingt = {} :: { [any]: number } -- Töne der Schlacht (rk_…), je Stimme bis wann: selbst gezählt, unabhängig vom Zähler des Spiels
local function schlachtToene(): number
	local n, jetzt = 0, M.jetzt()
	for s, bis in klingt do if bis > jetzt then n += 1 else klingt[s] = nil end end
	return n
end
do
	local altPlay = M.meta.METH.Play
	M.meta.METH.Play = function(s: any, ...)
		if s.ClassName == "Sound" and string.sub(s.Name, 1, 3) == "rk_" then klingt[s] = M.jetzt() + (if s.Name == "rk_turm" then 1.6 else 4) end
		return altPlay(s, ...)
	end
end
do
	local alt = M.meta.METH.Emit
	M.meta.METH.Emit = function(s: any, n: any)
		local z = n or 16
		ausstoss[s.Name] = (ausstoss[s.Name] or 0) + z
		table.insert(fliegend, { bis = M.jetzt() + s.Lifetime.Max, n = z })
		return alt(s, n)
	end
end
skript("server/Main", sv)
local Kampf, RKs, Netz, Karten, RM = geladen["server/Kampf"], geladen["server/Raketen"], geladen["shared/Netz"], geladen["server/Karten"], geladen["server/Rkmehr"]
M.karte = function() return Karten.ordner end
do -- das Match endet nicht, solange geprüft wird (und es gibt keine Überstunde)
	local Zu: any = geladen["server/Zusatz"]
	local ruf = Zu.ruf
	Zu.ruf = function(name: string, ...) if name == "nachspiel" then return 1e4 end return ruf(name, ...) end
end
local ich = M.spieler("Eins", 3001, true)
Sp.PlayerAdded:Fire(ich)
skript("client/Main", cl)
local Lei, RB, BB, Eff, Ton, KB = geladen["client/Leistung"], geladen["client/Raketenbild"], geladen["client/Basenbild"], geladen["client/Effekte"], geladen["client/Ton"], geladen["client/Kaufbau"]
local cam = workspace.CurrentCamera
local RunService = game:GetService("RunService")
local auge: any = nil -- hier steht die Kamera (nil: das Spiel entscheidet)
local lauf: any
lauf = function(sek: number, jeBild: (() -> ())?)
	M.lauf(sek, function()
		for _, k in Kampf.liste do
			if k.spieler then k.stillSek, k.hp = 0, math.max(k.hp, k.maxHp) end
			if k.bot then
				k.stunBis, k.komAb = 1e9, 1e9
				if k.rk then k.rk.kaufAb = 1e9 end
			end
		end
		if auge then cam.CFrame = auge end
		RunService.Heartbeat:Fire(0.03) -- M.lauf ruft nur die Bild-Schritte
		if jeBild then jeBild() end
	end)
end
local function bis(b: () -> any, hoechstens: number): boolean
	local ende = M.jetzt() + hoechstens
	while not b() do
		if M.jetzt() >= ende then return false end
		lauf(0.05)
	end
	return true
end
local function abschnitt(name: string, f: () -> ())
	if NUR ~= "" and not string.find(NUR, name, 1, true) then return end
	local gut, warum = xpcall(f, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not gut then pruefe("Abschnitt „" .. name .. "“ läuft durch", false, string.sub(tostring(warum), 1, 900)) end
	fehlerZeigen(name)
end
pruefe("Raketenkrieg beginnt", bis(function() return RKs.seiten[1] ~= nil and Kampf.von(ich) ~= nil and #Kampf.liste >= 6 end, 90))
lauf(4)
local ki = Kampf.von(ich)
local A, B = RKs.seiten[ki.team + 1], RKs.seiten[2 - ki.team]
if RM.zustand() then RM.zustand().plan, RM.zustand().kisteAb = {}, 1e9 end
-- Teilchen in der Luft: ausgestoßene, die noch leben, und Dauerstrahler mit Rate × mittlerer Lebenszeit
local function strahlerDa(o: any): number
	local x: any = o
	while x and x ~= workspace do x = x.Parent end
	return if x == workspace then 1 else 0
end
-- selbst gezählt, unabhängig vom Zähler des Spiels: So fällt auch auf, was an der Grenze vorbeiläuft
local function inDerLuft(): number
	local jetzt, n = M.jetzt(), 0
	for i = #fliegend, 1, -1 do
		if fliegend[i].bis <= jetzt then table.remove(fliegend, i) else n += fliegend[i].n end
	end
	return n
end
local function teilchen(): (number, number, number)
	local n = inDerLuft()
	local dauer, an = 0, 0
	for _, wo in { "Effekte", "Basenbild", "Rkstimmung" } do
		local o = workspace:FindFirstChild(wo)
		for _, e in if o then o:GetDescendants() else {} do
			if e.ClassName == "ParticleEmitter" and e.Enabled and e.Rate > 0 then
				dauer += e.Rate * (e.Lifetime.Min + e.Lifetime.Max) / 2
				an += 1
			end
		end
	end
	return n, dauer, an
end
local function lichter(): number
	local n = 0
	for _, wo in { "Effekte", "Basenbild", "Rkstimmung" } do
		local o = workspace:FindFirstChild(wo)
		for _, l in if o then o:GetDescendants() else {} do
			if (l.ClassName == "PointLight" or l.ClassName == "SpotLight") and l.Enabled and l.Brightness > 0.05 then n += 1 end
		end
	end
	return n
end
local function kauf(id: string): string
	ki.schrott, ki.rkKaufAb = 9000, 0
	return RKs.kaufen(ki, Wa.KAUF + Wa.VON[id].nr)
end
local function hoch(id: string)
	ki.schrott, ki.rkKaufAb = 9000, 0
	RKs.kaufen(ki, Wa.AUSBAU + Wa.VON[id].nr)
end
local function bauAlles()
	for _, q in Wa.LISTE do
		if q.art == "bau" then for _ = 1, q.max do kauf(q.id) end hoch(q.id) hoch(q.id) end
	end
	for nr = 1, 4 do
		ki.schrott, ki.rkKaufAb = 9000, 0
		RKs.kaufen(ki, 10 + nr)
	end
end
local function bau(id: string, j: number?): any
	local n = 0
	for _, p in A.alle do
		if p.b and p.b.art == Wa.VON[id].bau then
			n += 1
			if n == (j or 1) then return p.b end
		end
	end
	return nil
end
local function modell(id: string, j: number?): any
	local b = bau(id, j)
	return if b then BB.bauten[b.modell] else nil
end
local function nrVon(id: string): number
	for i, q in RD.RAKETEN do if q.id == id then return i end end
	error("keine Rakete " .. id)
end
local rid = 9e5
local function knall(id: string, pos: any)
	rid += 1
	local nr = nrVon(id)
	RB.einschlag({ id = rid, pos = pos, r = RD.RAKETEN[nr].r / 16, art = nr })
end
local vorn = if A.pos.X > 0 then -1 else 1

-- ---------- Messen ----------
if MESSEN then
	bauAlles()
	lauf(6)
	auge = M.CFrame.lookAt(A.pos + V3.new(vorn * 70, 26, 30), A.pos + V3.new(0, 4, 0))
	local schuetzen = {}
	for _, p in A.alle do if p.b and p.b.modell then table.insert(schuetzen, p.b.modell) end end
	local ALLE = { "hammer", "titan", "heuler", "koloss", "streu", "bunker", "stoerung", "inferno", "magnet", "bohrer", "doppel", "emp", "schwarm", "spatz" }
	local function phase(name: string, sek: number, je: ((number) -> ())?)
		local bild, summe, meist, tMax, dMax, lMax, sMax = 0, 0, 0, 0, 0, 0, 0
		local zeiten = {}
		local ab = UHR()
		lauf(sek, function()
			local dauer = (UHR() - ab) * 1000
			bild += 1
			summe += dauer
			table.insert(zeiten, dauer)
			if je then je(bild) end
			if bild % 6 == 0 then
				local n, d = teilchen()
				tMax, dMax, lMax, sMax = math.max(tMax, n), math.max(dMax, d), math.max(lMax, lichter()), math.max(sMax, Ton.zahl())
			end
			ab = UHR()
		end)
		table.sort(zeiten)
		print(string.format("  Stufe %d %-22s Mitte %.2f ms, Schnitt %.2f, 99 %% unter %.2f | Teilchen ausgestoßen %d + dauernd %d, Lichter %d, Töne %d", Lei.stufe, name, zeiten[#zeiten // 2], summe / bild, zeiten[math.ceil(#zeiten * 0.99)], tMax, dMax, lMax, sMax))
	end
	for _, stufe in { 3, 2, 1 } do
		Lei.setze(4 - stufe)
		if Lei.stufe ~= stufe then print("Stufe nicht gesetzt: " .. Lei.stufe) end
		for _, p in A.alle do if p.b then p.b.hp = p.b.mhp p.b.modell:SetAttribute("Leben", 1) end end
		lauf(8)
		phase("ruhig", 8)
		phase("Türme feuern", 8, function(n: number)
			for i, k in schuetzen do
				if (n + i) % 9 == 0 then BB.schuss(k, A.pos + V3.new(vorn * 60, 3 + i % 3 * 12, i * 6 - 40)) end
			end
		end)
		phase("28 Einschläge in 3,7 s", 6, function(n: number)
			if n % 8 == 0 and n <= 224 then knall(ALLE[(n // 8) % #ALLE + 1], A.pos + V3.new(vorn * (10 + n % 50), 0, n % 70 - 35)) end
		end)
		lauf(6)
		for _, p in A.alle do if p.b then p.b.hp = p.b.mhp * 0.25 p.b.modell:SetAttribute("Leben", 0.25) end end
		lauf(3)
		phase("alles beschädigt", 6)
		phase("beschädigt + Türme + 28 Einschläge", 6, function(n: number)
			for i, k in schuetzen do
				if (n + i) % 9 == 0 then BB.schuss(k, A.pos + V3.new(vorn * 60, 3 + i % 3 * 12, i * 6 - 40)) end
			end
			if n % 8 == 0 and n <= 224 then knall(ALLE[(n // 8) % #ALLE + 1], A.pos + V3.new(vorn * (10 + n % 50), 0, n % 70 - 35)) end
		end)
		lauf(6)
	end
	fehlerZeigen("Messen")
	return
end

-- ---------- Prüfungen ----------
local Rg, Kn, St = geladen["client/Rkregung"], geladen["client/Rkknall"], geladen["client/Rkstimmung"]
local function stufe(s: number) Lei.setze(4 - s) lauf(1.5) end
local function alle(o: any, name: string): { any }
	local l = {}
	for _, x in o:GetDescendants() do if x.Name == name then table.insert(l, x) end end
	return l
end
-- Gilt, bis die nächste kommt: Die Reparaturstation des Servers heilte sonst zwischendurch
local lebenFest: number? = nil
local function leben(wert: number) lebenFest = wert end
do
	local alt = lauf
	lauf = function(sek: number, je: (() -> ())?)
		alt(sek, function()
			local w = lebenFest
			if w then for _, p in A.alle do if p.b and p.b.modell then p.b.hp = p.b.mhp * w p.b.modell:SetAttribute("Leben", w) end end end
			if je then je() end
		end)
	end
end
local function nah(id: string) -- Kamera vor einen Bau stellen
	local o = modell(id).ort.Position
	auge = M.CFrame.lookAt(o + V3.new(vorn * 16, 9, 7), o + V3.new(0, 2, 0))
end
auge = M.CFrame.lookAt(A.pos + V3.new(vorn * 40, 20, 24), A.pos + V3.new(0, 4, 0))

abschnitt("Aufbau", function()
	stufe(3)
	local zaehlt = {}
	for s = 3, 1, -1 do
		stufe(s)
		local id = ({ "mg", "moerser", "schnellflak" })[s]
		kauf(id)
		bis(function() return modell(id) ~= nil end, 3)
		local m = modell(id)
		local unten, block = 0, bau(id).modell.CFrame
		for i, p in m.fest do if p.CFrame.Position.Y < m.lagen[i].Position.Y - 0.2 then unten += 1 end end
		local mitte = false
		lauf(0.9, function() if m.zuege then for i, p in m.fest do if p.CFrame ~= m.lagen[i] and p.CFrame.Position.Y > m.lagen[i].Position.Y - 1 then mitte = true end end end end)
		lauf(1.6)
		local schief = 0
		for i, p in m.fest do if (p.CFrame.Position - m.lagen[i].Position).Magnitude > 0.001 then schief += 1 end end
		table.insert(zaehlt, { s, unten, #m.fest, schief, mitte, bau(id).modell.CFrame == block, m.zuege == nil })
	end
	local gut, t = true, {}
	for _, z in zaehlt do
		if z[2] < z[3] * 0.5 or z[4] > 0 or not z[5] or not z[6] or not z[7] then gut = false end
		table.insert(t, string.format("Stufe %d: %d von %d Teilen fahren, %d schief", z[1], z[2], z[3], z[4]))
	end
	pruefe("Bauen: Die Teile fahren sichtbar heraus und sitzen danach genau, der Block des Servers rührt sich nicht (alle Grafik-Stufen)", gut, table.concat(t, " | "))
	stufe(3)
	hoch("mg")
	bis(function() return modell("mg") and modell("mg").stufe == 2 end, 3)
	local m = modell("mg")
	pruefe("Ausbauen: Der Kopf klappt sichtbar auf", m.zuege ~= nil and m.klapp ~= nil and m.klapp ~= M.CFrame.new())
	for _, id in { "flammen", "lager2", "heilung", "repstation", "kuppel", "mauer", "abfang" } do if Wa.VON[id] then kauf(id) end end
	lauf(4)
	local faehrt, fest, arten = 0, 0, 0
	for _, id in { "flammen", "heilung", "repstation", "kuppel", "mauer", "abfang" } do
		if not (Wa.VON[id] and bau(id)) then continue end
		hoch(id)
		if bis(function() return modell(id) and modell(id).stufe == 2 end, 2) then
			local x = modell(id)
			if x.zuege and #x.zuege > 0 then arten += 1 end
			faehrt += if x.zuege then #x.zuege else 0
			fest += #x.fest
		end
	end
	pruefe("Ausbauen: Nur die neuen Teile fahren heraus, der Rest steht", arten >= 2 and faehrt < fest * 0.8, faehrt .. " von " .. fest .. " Teilen bei " .. arten .. " Bauten")
	lauf(2)
	pruefe("Ausbauen: Danach steht alles still und der Kopf sitzt gerade", modell("mg").zuege == nil and modell("mg").klapp == nil and modell("mg").hub == 0)
end)
bauAlles()
lauf(6)

local function namen(l: any, n: string): number
	local z = 0
	for _, p in l or {} do if p.Name == n then z += 1 end end
	return z
end
abschnitt("Schaden", function()
	local zeilen, gut = {}, true
	for s = 3, 1, -1 do
		stufe(s)
		leben(1)
		lauf(1.2)
		nah("mg")
		local m = modell("mg")
		local r = {}
		for i, w in { 1, 0.8, 0.6, 0.45, 0.2 } do
			leben(w)
			lauf(1.2)
			m = modell("mg")
			local o = m.brand and m.brand[1]
			local function rate(n: string): number
				local e = o and o:FindFirstChild(n)
				return if e and e.Enabled then e.Rate else 0
			end
			local mass, stahl = 0, 0
			for _, x in BB.bauten do stahl += namen(x.risse, "Bruchstahl") end -- (Sandsäcke haben keinen)
			for _, p in m.risse do if p.Name == "Bruch" then mass = math.max(mass, p.Size.X * p.Size.Y) end end
			r[i] = { mass = mass, putz = namen(m.risse, "Bruch"), russ = namen(m.risse, "Bruchruss"), stahl = stahl, stein = namen(m.risse, "Bruchbrocken"), risse = #m.risse, qualm = rate("Qualm"), funken = rate("Funken"), feuer = rate("Flammen") }
		end
		leben(1)
		lauf(1.2)
		local heil = #modell("mg").risse
		if r[1].risse ~= 0 or r[2].risse == 0 or r[2].qualm > 0 or r[3].qualm == 0 or r[3].funken > 0 or r[4].funken == 0 or r[4].feuer > 0 or r[5].feuer == 0 or heil ~= 0 or r[2].russ > 0 or r[3].russ == 0 or r[3].stahl > 0 or r[4].stahl == 0 then gut = false end
		for i = 3, 5 do if r[i].mass <= r[i - 1].mass or r[i].stein < r[i - 1].stein or r[i].risse <= r[i - 1].risse then gut = false end end
		table.insert(zeilen, string.format("Stufe %d: Bruchteile %d/%d/%d/%d/%d, Rauch %.1f, Funken %.1f, Feuer %.1f, geheilt %d", s, r[1].risse, r[2].risse, r[3].risse, r[4].risse, r[5].risse, r[3].qualm, r[4].funken, r[5].feuer, heil))
	end
	pruefe("Schaden in vier Stufen: Putz ab, dann Loch, Ruß und Rauch, dann Stahl und Funken, dann Feuer – jede größer und mit mehr Schutt; repariert ist alles wieder weg", gut, table.concat(zeilen, " | "))
	stufe(3)
	leben(0.2)
	lauf(1)
	local frei, zahl = {}, 0
	for k, m in BB.bauten do
		for _, p in m.risse or {} do
			zahl += 1
			local haelt = false
			for _, q in m.fest do
				local o, g = q.CFrame:PointToObjectSpace(p.Position), q.Size / 2
				if math.abs(o.X) < g.X + 0.3 and math.abs(o.Y) < g.Y + 0.3 and math.abs(o.Z) < g.Z + 0.3 then haelt = true break end
			end
			-- Schutt liegt am Boden davor und ist zu klein, um daran hängen zu bleiben
			if p.Name == "Bruchbrocken" then
				local y = p.Position.Y - m.ort.Position.Y
				haelt = y > 0 and y < 0.4 and math.max(p.Size.X, p.Size.Y, p.Size.Z) <= 0.6
			end
			if not haelt then table.insert(frei, m.art) end
			if p.CanCollide or p.CanQuery or p.CanTouch then table.insert(frei, m.art .. " fest") end
		end
	end
	pruefe("Bruchstellen liegen auf den Wänden, Schutt am Boden davor; nichts schwebt oder hält etwas auf", #frei == 0 and zahl > 40, zahl .. " Teile, schwebend: " .. table.concat(frei, " "))
	local ab, tief = {}, {}
	for s = 1, 3 do
		stufe(s)
		leben(0.2)
		lauf(2)
		local _, d = teilchen()
		ab[s] = math.floor(d)
		tief[s] = 0
		for _, m in BB.bauten do
			for i, p in m.brand or {} do
				local e = p:FindFirstChild("Qualm")
				if e and e.Enabled and p.Position.Y - m.ort.Position.Y < 9 then tief[s] += e.Rate end
			end
		end
	end
	pruefe("Alles beschädigt: nie mehr als 150 / 450 / 900 Dauerteilchen", ab[1] <= 150 and ab[2] <= 450 and ab[3] <= 900, table.concat(ab, " / "))
	pruefe("Rauch, der tief anfängt, ist auf jeder Grafik-Stufe gleich dicht", tief[1] > 0 and math.abs(tief[1] - tief[2]) < 0.01 and math.abs(tief[2] - tief[3]) < 0.01, string.format("%.1f / %.1f / %.1f je Sekunde", tief[1], tief[2], tief[3]))
	leben(1)
end)

abschnitt("Türme", function()
	stufe(3)
	lauf(3)
	-- weiches Drehen
	nah("mg")
	local m = modell("mg")
	local o = m.ort.Position
	local function ziel(w: number): any return o + V3.new(math.cos(w) * 50, 3, math.sin(w) * 50) end
	BB.schuss(bau("mg").modell, ziel(0))
	lauf(1.2)
	BB.schuss(bau("mg").modell, ziel(1.6))
	local schritte, alt = {}, m.gier
	lauf(1.2, function() table.insert(schritte, math.abs((m.gier - alt + math.pi) % (2 * math.pi) - math.pi)) alt = m.gier end)
	local meist, letzte = 0, 0
	for i, x in schritte do if x > meist then meist = x end end
	for i, x in schritte do if x > meist * 0.02 and x < meist * 0.7 then letzte += 1 end end
	pruefe("Türme drehen weich: Vor dem Ziel werden die Schritte kleiner, statt hart zu enden", meist > 0.02 and letzte >= 3, string.format("größter Schritt %.3f, %d kleinere danach", meist, letzte))
	-- Hülsen, Rückstoß, heiße Rohre
	lauf(4)
	local vor = Eff.huelsenZahl()
	BB.schuss(bau("mg").modell, ziel(1.6))
	local stoss = m.stoss
	pruefe("Schuss: Rückstoß, und eine Hülse fliegt heraus", stoss > 0.9 and Eff.huelsenZahl() > vor, stoss .. ", Hülsen " .. vor .. " → " .. Eff.huelsenZahl())
	lauf(1)
	pruefe("Schuss: Das Rohr kommt wieder vor", m.stoss < 0.05, m.stoss)
	local rohr = m.rohre[1]
	for _ = 1, 40 do BB.schuss(bau("mg").modell, ziel(1.6)) lauf(0.14) end
	local rot = rohr.teil.Color.R
	lauf(6)
	pruefe("Nach langem Feuern glüht das Rohr und kühlt wieder ab", rot > rohr.farbe.R + 0.15 and math.abs(rohr.teil.Color.R - rohr.farbe.R) < 0.02, string.format("Rot %.2f → %.2f → %.2f", rohr.farbe.R, rot, rohr.teil.Color.R))
	auge = M.CFrame.lookAt(o + V3.new(vorn * 100, 20, 0), o)
	lauf(5)
	local fern = Eff.huelsenZahl()
	BB.schuss(bau("mg").modell, ziel(1.6))
	pruefe("Aus 100 Studs Entfernung fällt keine Hülse (sieht niemand, kostet nur)", Eff.huelsenZahl() == fern)
	-- Abfangrakete
	nah("abfang")
	lauf(0.5)
	local ab = modell("abfang")
	BB.schuss(bau("abfang").modell, ab.ort.Position + V3.new(vorn * 40, 50, 0))
	lauf(0.2)
	local q = nil
	for _, l in ab.ladung do if l.ab then q = l end end
	local leer = q ~= nil and q.teile[1].teil.LocalTransparencyModifier == 1
	lauf(Wa.VON.abfang.takt[ab.stufe] * 0.9 * 0.6)
	local halb = q ~= nil and q.teile[1].teil.LocalTransparencyModifier == 0 and (q.teile[1].halt.C0.Position - q.teile[1].c0.Position).Magnitude > 0.05
	lauf(Wa.VON.abfang.takt[ab.stufe] * 0.9 * 0.5)
	pruefe("Abfangrakete: Nach dem Schuss ist der Platz leer, dann schiebt sich eine neue hinein und sitzt genau", leer and halb and q.ab == nil and (q.teile[1].halt.C0.Position - q.teile[1].c0.Position).Magnitude < 0.001, tostring(leer) .. " " .. tostring(halb))
	-- Mörser
	nah("moerser")
	lauf(0.5)
	local mo = modell("moerser")
	local hoechst, sichtbar = 0, 0
	KB.ereignis({ was = "moerser", pos = mo.ort.Position, bau = bau("moerser").modell, nach = mo.ort.Position + V3.new(vorn * 60, -2, 0), sek = 1.9 })
	lauf(1.8, function()
		for _, p in alle(workspace.Effekte, "Moersergranate") do if p.Transparency < 1 then sichtbar += 1 hoechst = math.max(hoechst, p.Position.Y) end end
	end)
	lauf(0.4)
	local liegt = 0
	for _, p in alle(workspace.Effekte, "Moersergranate") do if p.Transparency < 1 then liegt += 1 end end
	pruefe("Mörser: Man sieht die Granate steil steigen und fallen, mit dem Einschlag ist sie weg", sichtbar > 20 and hoechst > 35 and liegt == 0, string.format("%d Bilder, höchstens %.0f Studs hoch", sichtbar, hoechst))
	local lud = false
	local muendung, hoeher = mo.rohrOrt.CFrame.Position.Y, 0
	lauf(Wa.VON.moerser.takt[mo.stufe] - 2, function()
		for _, w in alle(mo.modell, "Halt") do
			local p = w.Part1
			if mo.granateDa and p.Size.X == 0.9 and p.Transparency < 1 then lud = true hoeher = math.max(hoeher, (w.Part0.CFrame * w.C0).Position.Y - muendung) end
		end
	end)
	pruefe("Mörser: Vor dem nächsten Schuss wird sichtbar eine Granate über der Mündung nachgeladen", lud and hoeher > 2.5, tostring(lud) .. string.format(", %.1f Studs über dem Rohrlager", hoeher))
	-- Kuppel
	nah("kuppel")
	local k = bau("kuppel").modell
	lauf(0.5)
	local treffer = 0
	local altK = KB.kuppelTreffer -- die Nachbildung blendet sofort aus, darum zählt der Aufruf
	KB.kuppelTreffer = function(...) treffer += 1 return altK(...) end
	local function haut(): number
		local x = treffer
		treffer = 0
		return x
	end
	k:SetAttribute("Schirm", true)
	knall("spatz", modell("kuppel").ort.Position + V3.new(vorn * 20, 0, 0))
	local an = haut()
	lauf(1.5)
	local weg = haut()
	k:SetAttribute("Schirm", false)
	knall("spatz", modell("kuppel").ort.Position + V3.new(vorn * 20, 0, 0))
	local ohne = haut()
	KB.kuppelTreffer = altK
	pruefe("Schutzkuppel: Sie schimmert nur beim Einschlag auf, und nur solange sie geladen ist", an == 1 and weg == 0 and ohne == 0 and #alle(workspace.Effekte, "Kuppelhaut") >= 1, an .. " / " .. weg .. " / " .. ohne)
	lauf(1)
	-- Drohne
	local d = modell("drohne")
	if d then
		nah("drohne")
		lauf(0.5)
		d = modell("drohne")
		local o2 = d.ort.Position
		local blatt = nil
		for _, w in alle(d.modell, "Halt") do if w.Part1 and w.Part1.Size.Y <= 0.051 and w.Part1.Size.X == 1 then blatt = w end end
		local c = blatt and blatt.C0
		lauf(0.1)
		pruefe("Drohne: Rotorblätter drehen sich, ein Suchstrahl tastet den Boden ab", blatt ~= nil and blatt.C0 ~= c and #alle(d.modell, "Suchstrahl") == 1, tostring(blatt))
	end
end)

abschnitt("Start", function()
	stufe(3)
	local m = nil
	for _, x in BB.bauten do if x.umlicht and x.ort.Position.X * A.pos.X > 0 then m = x end end
	local p0 = m.ort.Position
	auge = M.CFrame.lookAt(p0 + V3.new(vorn * 26, 12, 14), p0 + V3.new(0, 8, 0))
	lauf(1)
	for _, x in BB.bauten do if x.umlicht and (x.ort.Position - p0).Magnitude < 1 then m = x end end
	local e = m.umlicht[1]
	local vorher = e.band.Enabled
	local klappe = m.luken[1].g.wurzel
	table.clear(ausstoss)
	RB.start({ id = 77001, art = nrVon("hammer"), p0 = p0, p1 = B.pos, T = 9, t = -2, vor = 2, team = A.i, i = 0 })
	local da, umlauf, alt = 1, 0, nil
	local hochSaeule, qualmHoch = 1e9, 0
	local bebt, strahlVor, strahlDa, strahlNach, hebt, ab = 0, false, 0, true, 0, nil
	local klappeAlt, sekunde = nil, 0
	local spaetSaeule, los = 0, M.jetzt() + 2
	lauf(6, function()
		local jetzt = M.jetzt()
		if e.band.Enabled then
			da = math.min(da, e.band.Transparency.a[1])
			local v = e.traeger.CFrame.LookVector
			local w = math.atan2(v.Z, v.X)
			if alt then umlauf += math.abs((w - alt + math.pi) % (2 * math.pi) - math.pi) end
			alt = w
		end
		local an = m.strahl[1].Enabled and m.strahl[2].Enabled
		if jetzt < los - RB.ZUENDUNG - 0.05 then
			strahlVor = strahlVor or an
		elseif jetzt < los then
			if an then strahlDa += 1 end
			hebt = math.max(hebt, m.schub)
		elseif jetzt > los + 1.5 then
			strahlNach = strahlNach and not an
		end
		-- Zittern: Die offene Klappe wechselt dauernd die Richtung
		if m.auf == 1 and klappeAlt then
			local d = klappe.Position.Y - klappeAlt
			if math.abs(d) > 0.004 then
				if sekunde ~= 0 and math.sign(d) ~= sekunde then bebt += 1 end
				sekunde = math.sign(d)
			end
		end
		klappeAlt = klappe.Position.Y
		for _, s in alle(workspace.Effekte, "Startsaeule") do for _, q in s:GetChildren() do if q.ClassName == "ParticleEmitter" and (q.Enabled or (ausstoss[q.Name] or 0) > 0) then hochSaeule = math.min(hochSaeule, s.Position.Y - p0.Y) end end end
		for _, s in alle(workspace.Effekte, "Raketenstart") do
			local meist = 0
			for _, k in s.Startqualm.Size.a[1] do meist = math.max(meist, k.a[2]) end
			qualmHoch = math.max(qualmHoch, s.Position.Y - p0.Y + meist / 2)
		end
	end)
	pruefe("Start: Warnlichter kreisen am Schacht als schwacher Schleier, ruhig sind sie aus", vorher == false and da < 1 and da >= 0.6 and umlauf > 3, string.format("%s, Deckkraft höchstens %.2f, Drehung %.1f", tostring(vorher), 1 - da, umlauf))
	pruefe("Start: Danach sind die Warnlichter wieder aus", e.band.Enabled == false)
	pruefe("Start: Beim Zünden steht ein heller Feuerstrahl unter der Rakete und drückt sie hoch, vorher und nachher nicht", not strahlVor and strahlDa >= 5 and strahlNach and hebt > 1.5, string.format("%s / %d Bilder / %s, gehoben %.1f", tostring(strahlVor), strahlDa, tostring(not strahlNach), hebt))
	pruefe("Start: Die Klappen beben kurz und liegen danach still", bebt >= 4 and m.bebtBis == nil, bebt .. " Richtungswechsel")
	pruefe("Start: Rauch rollt flach über den Boden – kein Ballen reicht einem Roboter bis zur Brust", (ausstoss.Startqualm or 0) >= 20 and qualmHoch > 1 and qualmHoch < 3.6, string.format("%d Ballen, bis %.1f Studs", ausstoss.Startqualm or 0, qualmHoch))
	pruefe("Start: Der Schweif aus dichten Ballen beginnt erst über Kopfhöhe", hochSaeule >= 9 and hochSaeule < 1e6 and (ausstoss.Saeulenrauch or 0) >= 40, string.format("ab %.1f Studs, %d Ballen", hochSaeule, ausstoss.Saeulenrauch or 0))
	local r = RB.raketen[77001]
	local fahne = r and r.teil and r.teil:FindFirstChild("Fahne")
	pruefe("Start: Der Schweif steht lange am Himmel", fahne ~= nil and fahne.Lifetime >= 4, fahne and fahne.Lifetime)
	local n = 0
	for _, z in ausstoss do n += z end
	pruefe("Start: Dampf, Zündung und Rauchschweif stoßen Teilchen aus", n > 30, n)
	RB.weg(77001)
	lauf(3)
end)

abschnitt("Einschläge", function()
	local ziel = A.pos + V3.new(vorn * 30, 0, 0)
	auge = M.CFrame.lookAt(ziel + V3.new(vorn * 30, 12, 20), ziel)
	local eigen = { streu = "Streukugeln", bunker = "Betonstrahl", stoerung = "Stoerflocken", koloss = "Glutfall" }
	local fehlt, t = {}, {}
	for s = 1, 3 do
		stufe(s)
		for id, merkmal in eigen do
			lauf(4)
			table.clear(ausstoss)
			local toene, alt = {}, Ton.ton
			Ton.ton = function(name: string, ...) toene[name] = (toene[name] or 0) + 1 return alt(name, ...) end
			knall(id, ziel)
			lauf(3)
			Ton.ton = alt
			if (ausstoss[merkmal] or 0) == 0 then table.insert(fehlt, id .. " auf Stufe " .. s) end
			for id2, m2 in eigen do if id2 ~= id and (ausstoss[m2] or 0) > 0 then table.insert(fehlt, id .. " sieht aus wie " .. id2) end end
			local n, tz = 0, 0
			for _, z in ausstoss do n += z end
			for _ in toene do tz += 1 end
			if tz < 2 then table.insert(fehlt, id .. " klingt nach nichts") end
			table.insert(t, string.format("%s %d/%d", id, n, tz))
		end
	end
	pruefe("Einschlag: Streurakete, Bunkerbrecher, Störrakete und Koloss haben auf jeder Grafik-Stufe ihre eigene Explosion und eigene Töne", #fehlt == 0, table.concat(fehlt, "; ") .. " | Teilchen/Töne " .. table.concat(t, ", "))
	-- Streurakete: fünf Köpfe, wie der Server sie schickt (0,12 s versetzt, jeder mit eigenem Ziel)
	for st = 1, 3 do
		stufe(st)
		local nr, ab, vorher = nrVon("streu"), M.jetzt(), RB.trennungen
		local ziele, gemeinsam, faeden, weit, zeiten, hit = {}, 0, 0, 0, {}, {}
		for i = 0, 4 do
			ziele[i] = A.pos + V3.new(vorn * (30 + i * 9), 0, i * 11 - 22)
			RB.start({ id = 78000 + i, art = nr, p0 = B.pos, p1 = ziele[i], T = 6, t = -i * 0.12, vor = 0, team = B.i, i = i, salve = 5 })
		end
		local altEx = Eff.explosion
		Eff.explosion = function(...) table.insert(zeiten, M.jetzt()) return altEx(...) end
		lauf(9, function()
			local t = M.jetzt() - ab
			local n, an = 0, 0
			for i = 0, 4 do
				local r = RB.raketen[78000 + i]
				if r and r.teil then
					local f, b = r.teil:FindFirstChild("Faden"), r.teil:FindFirstChild("Fahne") or r.teil:FindFirstChild("Spur")
					if f and f.Enabled then n += 1 end
					if b and b.Enabled then an += 1 end
					if r.teil and t > 2 and t < 4 then
						local soll = RB.ort(r, M.jetzt() - r.start)
						local server = holen("shared/Regeln").rkOrt(r.p0, r.p1, r.T, M.jetzt() - r.start, r.flach)
						weit = math.max(weit, (soll - server).Magnitude)
					end
				end
				if not hit[i] and t >= 6 + i * 0.12 then
					hit[i] = true
					RB.einschlag({ id = 78000 + i, pos = ziele[i], r = RD.RAKETEN[nr].r / 16, art = nr })
				end
			end
			if t < 0.8 then gemeinsam = math.max(gemeinsam, an) if n > 0 then gemeinsam = 99 end end
			if t > 2.5 and t < 5 then faeden = math.max(faeden, n) end
		end)
		Eff.explosion = altEx
		local kurz, lang = 1e9, 0
		for i = 2, #zeiten do kurz, lang = math.min(kurz, zeiten[i] - zeiten[i - 1]), math.max(lang, zeiten[i] - zeiten[i - 1]) end
		pruefe("Streurakete auf Stufe " .. st .. ": erst ein gemeinsamer Schweif, dann trennen sich fünf Köpfe in der Luft, jeder mit eigenem Faden, nahe an der Bahn des Servers", gemeinsam == 1 and RB.trennungen - vorher == 5 and faeden == 5 and weit < 8, string.format("%d Schweif, %d Trennungen, %d Fäden, %.1f Studs neben der Bahn", gemeinsam, RB.trennungen - vorher, faeden, weit))
		pruefe("Streurakete auf Stufe " .. st .. ": fünf klar getrennte Schläge nacheinander", #zeiten == 5 and kurz >= 0.28 and lang <= 0.45, string.format("%d Schläge, Abstand %.2f bis %.2f s", #zeiten, kurz, lang))
	end
	stufe(3)
	knall("hammer", ziel)
	lauf(0.5)
	local fliegen = Kn.fliegen
	local tiefste = 1e9
	for _, p in alle(workspace.Effekte, "Nachbrand") do if p:FindFirstChild("Nachrauch").Enabled then tiefste = math.min(tiefste, p.Position.Y - ziel.Y) end end
	pruefe("Einschlag: Trümmer fliegen, danach raucht und glüht es – der Rauch fängt über Kopfhöhe an", fliegen >= 3 and tiefste >= 9 and tiefste < 100, fliegen .. " Stücke, Rauch ab " .. tiefste)
	lauf(12)
	pruefe("Einschlag: Nach zwölf Sekunden ist alles wieder weg", Kn.fliegen == 0 and Kn.nachZahl() == 0, Kn.fliegen .. " / " .. Kn.nachZahl())
end)

abschnitt("Obergrenzen", function()
	local arten = { "hammer", "titan", "heuler", "koloss", "streu", "bunker", "stoerung", "inferno", "bohrer", "doppel", "emp" }
	local schuetzen = {}
	for _, p in A.alle do if p.b and p.b.modell then table.insert(schuetzen, p.b.modell) end end
	auge = M.CFrame.lookAt(A.pos + V3.new(vorn * 60, 24, 30), A.pos + V3.new(0, 4, 0))
	local t, gut, blitzMax, tonMax, tonGut, lichtMax = {}, true, 0, {}, true, 0
	for s = 1, 3 do
		stufe(s)
		leben(0.2)
		lauf(5)
		Eff.meistTeilchen = 0
		local bild, meist, toene, zeiten, letzte = 0, 0, 0, {}, Eff.blitzZahl
		lauf(8, function()
			bild += 1
			if bild % 5 == 0 and bild <= 200 then knall(arten[bild // 5 % #arten + 1], A.pos + V3.new(vorn * (10 + bild % 40), 0, bild % 60 - 30)) end
			for i, k in schuetzen do if (bild + i) % 6 == 0 then BB.schuss(k, A.pos + V3.new(vorn * 60, 5, i * 6 - 40)) end end
			meist, toene = math.max(meist, inDerLuft()), math.max(toene, schlachtToene())
			lichtMax = math.max(lichtMax, lichter())
			local jetzt = M.jetzt()
			for _ = letzte + 1, Eff.blitzZahl do table.insert(zeiten, jetzt) end
			letzte = Eff.blitzZahl
		end)
		for i, z in zeiten do
			local n = 0
			for j = i, #zeiten do if zeiten[j] - z < 1 then n += 1 end end
			blitzMax = math.max(blitzMax, n)
		end
		if meist > Eff.GRENZE[s] or meist < Eff.GRENZE[s] * 0.5 then gut = false end
		if toene > St.TOENE[s] * 1.6 + 1 then tonGut = false end
		table.insert(t, meist .. " von " .. Eff.GRENZE[s])
		table.insert(tonMax, toene)
	end
	pruefe("40 Einschläge in 6 Sekunden, alle Türme feuern, alles brennt: Die Teilchen bleiben unter der festen Grenze", gut, table.concat(t, " / "))
	pruefe("Dabei höchstens 3 Lichtblitze je Sekunde im ganzen Bild", blitzMax >= 2 and blitzMax <= 3, blitzMax)
	pruefe("Dabei nicht zu viele Töne der Schlacht auf einmal, selbst gezählt (Niedrig / Mittel / Hoch)", tonGut, table.concat(tonMax, " / "))
	pruefe("Dabei höchstens 12 Lampen", lichtMax <= 12, lichtMax)
	leben(1)
	lauf(8)
end)

abschnitt("Umgebung", function()
	stufe(3)
	local o = workspace:FindFirstChild("Rkstimmung")
	pruefe("Auf dem Raketenfeld läuft die Stimmung und die Obergrenzen gelten", o ~= nil and St.an and Eff.grenzeAn and Ton.deckel == St.TOENE[3])
	auge = M.CFrame.lookAt(V3.new(-120, 6, 0), V3.new(-60, 5, 0))
	local z, planen = {}, {}
	for s = 3, 1, -1 do
		stufe(s)
		lauf(1)
		o = workspace.Rkstimmung
		local n, tief = 0, 1e9
		for _, p in alle(o, "Wrackrauch") do if p:IsA("BasePart") and p:FindFirstChild("Wrackrauch").Enabled then n += 1 tief = math.min(tief, p.Position.Y) end end
		z[s] = { n = n, tief = tief, luft = #alle(o, "Treibluft") }
	end
	pruefe("Wracks rauchen, nur über Kopfhöhe; auf Niedrig weniger und nichts treibt durch die Luft", z[3].n == St.SAEULEN[3] and z[1].n == St.SAEULEN[1] and math.min(z[1].tief, z[2].tief, z[3].tief) >= 9 and z[1].luft == 0 and z[3].luft == 1, string.format("%d / %d / %d Rauchsäulen ab %.1f Studs", z[1].n, z[2].n, z[3].n, z[3].tief))
	-- Feldlager: Funkgerät, Karte, Planen, Feuertonne
	for s = 3, 1, -1 do
		auge = M.CFrame.lookAt(V3.new(-230, 5, -110), V3.new(-238, 3, -99))
		stufe(s)
		lauf(3)
		planen[s] = #alle(workspace.Rkstimmung, "Planenstueck")
	end
	stufe(3)
	lauf(3)
	o = workspace.Rkstimmung
	local karten, toene, wehen = #alle(o, "Kleinkram"), 0, alle(o, "Planenstueck")
	for _, x in o:GetDescendants() do if x.ClassName == "Sound" then toene += 1 end end
	local c = wehen[1] and wehen[1].CFrame
	lauf(0.3)
	pruefe("Feldlager: Landkarte und Funkgerät liegen da, es knistert, die Planen wehen", karten > 15 and toene >= 1 and c ~= nil and wehen[1].CFrame ~= c, karten .. " Kleinteile, " .. toene .. " Töne, " .. #wehen .. " Planenstücke")
	pruefe("Planen hängen auf jeder Grafik-Stufe gleich (niemand sieht durch sie hindurch, wo andere es nicht können)", planen[1] == planen[2] and planen[2] == planen[3] and planen[1] > 0, table.concat(planen, " / "))
	local fest = 0
	for _, p in o:GetDescendants() do if p:IsA("BasePart") and (p.CanCollide or p.CanQuery or p.CanTouch) then fest += 1 end end
	pruefe("Nichts davon hält jemanden auf", fest == 0, fest)
	auge = M.CFrame.lookAt(V3.new(0, 6, 100), V3.new(0, 5, 0))
	lauf(6)
	pruefe("Geht man weg, wird der Kleinkram abgeräumt", #alle(workspace.Rkstimmung, "Planenstueck") == 0, #alle(workspace.Rkstimmung, "Planenstueck"))
	local vor = St.ferne
	lauf(40)
	pruefe("Am Horizont leuchtet es ab und zu auf", St.ferne - vor >= 2 and St.ferne - vor <= 8, St.ferne - vor .. "-mal in 40 Sekunden")
	-- müde Lampen
	local lampe = nil
	for _, x in workspace:GetDescendants() do if x:IsA("BasePart") and x:GetAttribute("Flackern") and x:FindFirstChildOfClass("PointLight") then lampe = lampe or x end end
	if lampe then
		auge = M.CFrame.lookAt(lampe.Position + V3.new(4, 0, 4), lampe.Position)
		lauf(8)
		lampe = nil
		for _, x in workspace:GetDescendants() do if x:IsA("BasePart") and x:GetAttribute("Flackern") and x:FindFirstChildOfClass("PointLight") and (x.Position - auge.Position).Magnitude < 9 then lampe = lampe or x end end
	end
	if lampe then
		local l = lampe:FindFirstChildOfClass("PointLight")
		local hell, dunkel, heller, wechsel, alt = l.Brightness, 1e9, 0, 0, l.Brightness
		lauf(30, function()
			dunkel, heller = math.min(dunkel, l.Brightness), math.max(heller, l.Brightness)
			if alt - l.Brightness > hell * 0.4 then wechsel += 1 end
			alt = l.Brightness
		end)
		local gemerkt: any = nil -- genau dann neu nachsehen, wenn sie gerade dunkel ist
		lauf(60, function() if not gemerkt and l.Brightness < hell * 0.5 then gemerkt = St.lampeHell(l) end end)
		pruefe("Müde Lampen: Auch wer beim Nachsehen gerade zuckt, behält seine volle Helligkeit", gemerkt ~= nil and gemerkt > hell * 0.98, string.format("%s statt %.2f", tostring(gemerkt), hell))
		pruefe("Müde Lampen geben ab und zu nach: nur dunkler, nie heller, nicht schneller als alle zwei Sekunden", dunkel < hell * 0.6 and heller <= hell + 0.001 and wechsel >= 1 and wechsel <= 15, string.format("%.2f bis %.2f, %d-mal in 30 s", dunkel, heller, wechsel))
	else
		pruefe("Müde Lampen: eine gefunden", false)
	end
	-- Karte weg: alles aus
	local karte = workspace.Karte
	karte.Name = "Weg"
	for _ = 1, 20 do RunService.Heartbeat:Fire(0.03) M.lauf(0.03) end
	pruefe("Ohne Raketenfeld ist alles aus: Ordner weg, Obergrenzen und Tondeckel gelten nur dort", workspace:FindFirstChild("Rkstimmung") == nil and not St.an and not Eff.grenzeAn and Ton.deckel == nil)
	karte.Name = "Karte"
	lauf(1)
end)

abschnitt("Vorrat", function()
	stufe(3)
	auge = M.CFrame.lookAt(A.pos + V3.new(vorn * 60, 24, 30), A.pos)
	local function runde()
		for i, id in { "hammer", "koloss", "streu", "bunker", "stoerung" } do knall(id, A.pos + V3.new(vorn * (15 + i * 4), 0, i * 5)) lauf(0.3) end
		lauf(7)
	end
	for _ = 1, 7 do runde() end
	local vor = #workspace.Effekte:GetDescendants()
	runde() runde()
	local nach = #workspace.Effekte:GetDescendants()
	pruefe("Viele Einschläge hinterlassen keine neuen Teile (alles kommt aus Vorräten)", nach <= vor + 4, vor .. " → " .. nach)
end)

pruefe("Nichts benutzt, was echtes Roblox ablehnt", #(M.verboten) == 0, table.concat(M.verboten, "; "))
fehlerZeigen("rkeffekte")
print(if ok then "rkeffekte: alle " .. n .. " Prüfungen bestanden" else "rkeffekte: FEHLER")
if not ok then error("rkeffekte: nicht alle Prüfungen bestanden", 0) end
