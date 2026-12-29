-- ===== Gefecht und Große Kiste (tests/gefecht.sh) =====
-- 1) Spieler-Teil: Nachladen nach einem Waffenwechsel   2) Bot gegen zwei Gegner   3) Bot mit wenig Leben   4) Zähler der Großen Kiste
-- „Gegenprobe“ im Namen: Das war schon vor der Behebung richtig und muss es bleiben. Alle anderen Prüfungen waren im Stand davor rot.
M.studio = true
local GRUND = math.random(1, 1000000) -- hängt nur an SAAT: Die Läufe jeder Prüfung sind damit wiederholbar
local Sp = game:GetService("Players")
local V3 = M.Vector3
local D, R, F, Ziele, Bau = holen("shared/Daten"), holen("shared/Regeln"), holen("shared/Fortschritt"), holen("shared/Ziele"), holen("shared/Bau")
local FD = F.D
-- Bricht ein Abschnitt ab, ist das rot, und die übrigen laufen trotzdem
local function abschnitt(name: string, f: () -> ())
	local gut, warum = xpcall(f, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not gut then pruefe("Abschnitt „" .. name .. "“ läuft durch", false, warum) end
	fehlerZeigen(name)
end
local function waffeNr(id: string): number
	for i, w in D.WAFFEN do if w.id == id then return i end end
	error("Waffe fehlt: " .. id)
end

-- 1) Der echte Spieler-Teil client/Waffe. Die Antwort des Servers („neue Waffe“) spielt der Test selbst nach.
abschnitt("Nachladen nach dem Waffenwechsel", function()
	local ich = M.spieler("Schütze", 4001, true)
	local W = holen("client/Waffe")
	local figur = Bau.roboter({ name = "Schütze", farbe = M.Color3.new(1, 1, 1), akzent = M.Color3.new(1, 0, 0), mass = 1 })
	figur.Parent = workspace
	ich.Character = figur
	local laden = 0
	local alt = M.meta.METH.FireServer
	M.meta.METH.FireServer = function(selbst: any, was: any, ...)
		if was == "laden" then laden += 1 end
		return alt(selbst, was, ...)
	end
	-- Der Abzug bleibt gedrückt, die erste Waffe hat noch eine Kugel. „nach“ Sekunden nach dem letzten Schuss kommt die neue Waffe (nil = nie).
	-- Ergebnis: gemeldetes Nachladen nach dem Wechsel und insgesamt, Schüsse mit der neuen Waffe
	local function fall(von: string, zu: string?, nach: number?): (number, number, number)
		local a = waffeNr(von)
		W.setzen({ wi = a, w = R.waffe(a), ammo = 1, modus = "gg", stufe = 1, stufen = 10 })
		laden = 0
		M.lauf(1.8) -- der Takt der vorigen Waffe ist sicher vorbei
		W.feuert = true
		local leer: number? = nil
		local gewechselt, vorher = false, 0
		M.lauf(1.2, function()
			if not leer and W.ammo == 0 then leer = M.jetzt() end
			if zu and leer and not gewechselt and M.jetzt() - leer >= (nach :: number) then
				gewechselt, vorher = true, laden
				local b = waffeNr(zu)
				W.setzen({ wi = b, w = R.waffe(b), ammo = R.waffe(b).mag, modus = "gg", stufe = 2, stufen = 10 })
			end
			W.bild(0.03, true, true, nil)
		end)
		local schuesse = if gewechselt then W.w.mag - W.ammo else 0
		assert(leer, "Der letzte Schuss mit " .. von .. " fiel nicht")
		W.feuert = false
		M.lauf(0.6)
		return laden - vorher, laden, schuesse
	end
	for _, f in { { "mp5", "lmg", 6 }, { "rpg", "mp5", 6 }, { "ak47", "glock", 3 } } do
		local neu, _, schuesse = fall(f[1], f[2], 0.08)
		pruefe("Gun Game: Mit der letzten Kugel getroffen (" .. D.WAFFEN[waffeNr(f[1])].n .. "), Abzug bleibt gedrückt: Die neue Waffe (" .. D.WAFFEN[waffeNr(f[2])].n .. ") schießt weiter und lädt nicht nach",
			neu == 0 and schuesse >= f[3], schuesse .. " Schüsse, " .. neu .. "-mal nachgeladen")
	end
	local _, ohne = fall("mp5", nil, nil)
	pruefe("Gegenprobe: Ohne Wechsel lädt die leere Waffe von selbst nach, genau einmal", ohne == 1, ohne .. "-mal")
	local neu, alle, schuesse = fall("mp5", "lmg", 0.4)
	pruefe("Gegenprobe: Kommt die neue Waffe bei langsamer Leitung erst nach dem Nachladen, schießt auch sie gleich los", alle == 1 and neu == 0 and schuesse >= 5, schuesse .. " Schüsse, " .. neu .. "-mal nachgeladen")
	M.meta.METH.FireServer = alt
	W.setzen({ wi = 1, w = R.waffe(1), ammo = 10, modus = "dm" })
	ich.Character = nil
	figur:Destroy()
	ich.Parent = nil
end)

-- 2) und 3) Echte Bots auf einer echten Karte, ohne Match drumherum
local Karten, Kampf = holen("server/Karten"), holen("server/Kampf")
M.karte = function() return Karten.ordner end
Kampf.start()
local AUGE = V3.new(0, 1.5, 0)
-- Eine Stelle für den Bot und eine für den Gegner: freie Bahn, freie Sicht, um den Gegner herum etwas Platz
local function stellen(vonWeit: number, bisWeit: number): (any, any)
	for _ = 1, 4000 do
		local a, b = Karten.startpunkt(), Karten.startpunkt()
		local d = (a - b).Magnitude
		if d > vonWeit and d < bisWeit and Karten.geradeFrei(a, b) and Kampf.sicht(a + AUGE, b + AUGE) then
			local platz = true
			for _, o in { V3.new(4, 0, 0), V3.new(-4, 0, 0), V3.new(0, 0, 4), V3.new(0, 0, -4) } do
				if not Karten.geradeFrei(b, b + o) then platz = false break end
			end
			if platz then return a, b end
		end
	end
	error("Keine freie Stelle gefunden")
end
local function bot(stufe: string, waffe: string, ort: any, blick: any): any
	local k = Kampf.neu({ name = "Bot", bot = true, stufe = stufe, botWaffe = waffeNr(waffe) })
	k.ups = {}
	Kampf.aufstellen(k, ort)
	k.wurzel.CFrame = M.CFrame.lookAt(ort, blick)
	if k.ausricht then k.ausricht.CFrame = M.CFrame.lookAt(V3.new(0, 0, 0), blick - ort) end -- sonst dreht ihn die Ausrichtung wieder in die zufällige Startrichtung
	return k
end
-- Ein Gegner, der nie fällt und nicht schießt
local function gegner(name: string, ort: any): any
	local z = Kampf.neu({ name = name })
	z.ups = {}
	Kampf.aufstellen(z, ort)
	z.maxHp, z.hp, z.schutzBis = 1e6, 1e6, 0
	return z
end
local function kampfAn()
	Karten.bauen(1)
	Kampf.modus, Kampf.laeuft = "dm", true
end

-- Bots mit einem festen Ziel dicht neben einem Hindernis: ankommen und stehen bleiben, nicht mit vollem Tempo darüber hinaus und zurück
abschnitt("Ankommen dicht an einem Hindernis", function()
	kampfAn()
	local modus, plan0, feind0 = Kampf.modus, Kampf.botPlan, Kampf.feind
	Kampf.modus, Kampf.feind = "tdm", function() return false end
	local ziele: { [any]: any } = {}
	Kampf.botPlan = function(k: any): any return if ziele[k] then { wp = ziele[k] } else nil end
	local zappler, fern, zahl = 0, 0, 0
	math.randomseed(GRUND)
	for _ = 1, 6 do
		Kampf.alleWeg()
		table.clear(ziele)
		local merk: { [any]: any } = {}
		for i = 1, 14 do
			local a, g = nil :: any, nil :: any
			for _ = 1, 6000 do
				local s = Karten.startpunkt()
				local w, r = math.random() * math.pi * 2, 6 + math.random() * 12
				local q = V3.new(s.X + math.cos(w) * r, 0, s.Z + math.sin(w) * r)
				local e = Karten.endpunkt(q)
				-- im selben freien Feld, aber näher am Hindernis, als ein Läufer mit Luft herankommt
				if e and (V3.new(e.X, 0, e.Z) - q).Magnitude < 1.1 and Karten.erreichbar(q.X, q.Z) and not Karten.geradeFrei(V3.new(e.X, 0, e.Z), q) then a, g = s, q break end
			end
			if not g then continue end
			local k = bot("normal", "mp5", a, V3.new(g.X, a.Y, g.Z + 0.01))
			ziele[k], merk[k] = g, { wenden = 0, alt = nil }
			zahl += 1
		end
		M.lauf(4)
		M.lauf(3, function()
			for k, m in merk do
				local l = k.hum._p._lauf
				if l and l.Magnitude > 0.1 then
					if m.alt and m.alt:Dot(l) < -0.5 then m.wenden += 1 end
					m.alt = l
				end
			end
		end)
		for k, m in merk do
			if m.wenden > 5 then zappler += 1 end
			if (V3.new(k.wurzel.Position.X, 0, k.wurzel.Position.Z) - ziele[k]).Magnitude > 3 then fern += 1 end
		end
	end
	pruefe("Bots bleiben an einem Ziel dicht neben einem Hindernis stehen, statt darüber hin und her zu laufen", zahl >= 60 and zappler == 0, zappler .. " von " .. zahl .. " laufen hin und her")
	pruefe("… und sie kommen dort auch an", fern <= zahl * 0.05, fern .. " von " .. zahl .. " stehen weiter als 3 Studs weg")
	Kampf.alleWeg()
	Kampf.modus, Kampf.botPlan, Kampf.feind = modus, plan0, feind0
end)

abschnitt("Bot gegen zwei Gegner", function()
	kampfAn()
	-- Schüsse in SEK Sekunden gegen einen oder zwei Gegner. Die beiden stehen nebeneinander und gehen im Gegentakt je 2 Studs vor und zurück: Mal ist der eine näher, mal der andere
	local LAEUFE, SEK = 6, 4
	local function schuesse(stufe: string, zahl: number): (number, number)
		local n, wechsel = 0, 0
		for saat = 1, LAEUFE do
			math.randomseed(GRUND + saat)
			Kampf.alleWeg()
			local a, b = stellen(18, 32)
			local k = bot(stufe, "mp5", a, b)
			local hin = (b - a).Unit
			local quer = V3.new(-hin.Z, 0, hin.X)
			local zs = {}
			for i = 1, zahl do zs[i] = gegner("Gegner" .. i, b + quer * (if i == 1 then 2 else -2)) end
			local ab, letzter, ziel = M.jetzt(), k.letzterSchuss, nil
			M.lauf(SEK, function()
				local takt = math.sin((M.jetzt() - ab) * math.pi * 2 / 1.2) * 2
				for i, z in zs do
					local s = if i == 1 then 1 else -1
					z.wurzel.CFrame = M.CFrame.new(b + quer * 2 * s + hin * takt * s)
				end
				if k.letzterSchuss ~= letzter then letzter, n = k.letzterSchuss, n + 1 end
				if k.ki.ziel and ziel and k.ki.ziel ~= ziel then wechsel += 1 end
				ziel = k.ki.ziel or ziel
			end)
		end
		return n, wechsel
	end
	for _, s in { { "leicht", "leichter" }, { "normal", "normaler" } } do
		local einer = schuesse(s[1], 1)
		local zwei, wechsel = schuesse(s[1], 2)
		pruefe("Zwei Gegner nebeneinander, etwa gleich weit weg: Ein " .. s[2] .. " Bot schießt fast so oft wie auf einen (mindestens 70 %)", einer >= LAEUFE * SEK and zwei >= einer * 0.7,
			string.format("%d gegen %d Schüsse in %d s, %d Zielwechsel", zwei, einer, LAEUFE * SEK, wechsel))
	end

	-- Der Bot kämpft gegen A, dann taucht B auf. B steht immer beim selben Anteil der Entfernung zu A, auch wenn der Bot läuft
	local function dazu(anteil: number): (number, number, number)
		local gewechselt, getroffen, spaet = 0, 0, 0
		for saat = 1, LAEUFE do
			math.randomseed(GRUND + saat)
			Kampf.alleWeg()
			local a, b = stellen(22, 34)
			local k = bot("normal", "mp5", a, b)
			local eins = gegner("A", b)
			local bis = M.jetzt() + 3
			while k.ki.ziel ~= eins and M.jetzt() < bis do M.lauf(0.03) end
			assert(k.ki.ziel == eins, "Der Bot sieht den ersten Gegner nicht")
			M.lauf(0.6)
			local function ort(): any
				local p = k.wurzel.Position
				local hin = eins.wurzel.Position - p
				hin = V3.new(hin.X, 0, hin.Z)
				local quer = V3.new(-hin.Z, 0, hin.X).Unit
				-- quer zur Seite, damit er A nicht verdeckt; die Entfernung stimmt trotzdem genau
				local vor = math.sqrt((hin.Magnitude * anteil) ^ 2 - 9)
				local o = p + hin.Unit * vor + quer * 3
				return V3.new(o.X, b.Y, o.Z)
			end
			local zweite = gegner("B", ort())
			local ab, wann = M.jetzt(), nil
			M.lauf(1.2, function()
				zweite.wurzel.CFrame = M.CFrame.new(ort())
				if not wann and k.ki.ziel == zweite then wann = M.jetzt() - ab end
			end)
			if wann then
				gewechselt += 1
				spaet = math.max(spaet, wann)
			end
			if zweite.hp < zweite.maxHp then getroffen += 1 end
		end
		return gewechselt, getroffen, spaet
	end
	local knapp = dazu(0.9)
	pruefe("Kommt ein zweiter Gegner nur ein Zehntel näher heran, bleibt der Bot bei dem, auf den er schon schießt", knapp == 0, knapp .. " von " .. LAEUFE .. "-mal gewechselt")
	local halb, _, spaet = dazu(0.5)
	pruefe("Gegenprobe: Steht ein zweiter Gegner auf halber Entfernung, nimmt der Bot sofort den", halb == LAEUFE and spaet <= 0.5, string.format("%d von %d-mal gewechselt, spätestens nach %.2f s", halb, LAEUFE, spaet))

	-- A läuft knapp außerhalb der Schussweite weg, so schnell wie der Bot folgt; B steht in Schussweite
	local ohne, alle = 0, 0
	local R = holen("shared/Regeln")
	for saat = 1, LAEUFE do
		math.randomseed(GRUND + saat)
		Kampf.alleWeg()
		local weite = R.waffe(waffeNr("mp5")).reichweite
		local a, b = stellen(weite * 1.08, weite * 1.25)
		local k = bot("normal", "mp5", a, b)
		local eins = gegner("A", b)
		local bis = M.jetzt() + 3
		while k.ki.ziel ~= eins and M.jetzt() < bis do M.lauf(0.03) end
		local hin = V3.new(b.X - a.X, 0, b.Z - a.Z).Unit
		local quer = V3.new(-hin.Z, 0, hin.X)
		local function ort(anteil: number, seite: number): any
			local p = k.wurzel.Position
			return V3.new(p.X, b.Y, p.Z) + hin * weite * anteil + quer * seite
		end
		local zwei = gegner("B", ort(0.9, 3))
		local letzter, n = k.letzterSchuss, 0
		M.lauf(3, function()
			eins.wurzel.CFrame, zwei.wurzel.CFrame = M.CFrame.new(ort(1.15, 0)), M.CFrame.new(ort(0.9, 3))
			if k.letzterSchuss ~= letzter then letzter, n = k.letzterSchuss, n + 1 end
		end)
		if n == 0 then ohne += 1 end
		alle += n
	end
	pruefe("Flieht ein Gegner knapp außerhalb der Schussweite, schießt der Bot auf den anderen, der in Schussweite steht", ohne == 0, ohne .. " von " .. LAEUFE .. "-mal gar nicht geschossen, " .. alle .. " Schüsse")
	Kampf.alleWeg()
end)

abschnitt("Bot mit wenig Leben", function()
	kampfAn()
	-- Der Bot (30 % Leben) lädt fertig nach, während er niemanden sieht. Dann steht ein Gegner vor ihm.
	-- Ergebnis: mittlere Zeit bis zum ersten Schuss, Zeit im Rennschritt trotz voller Waffe, Schüsse während des Ladens
	local LAEUFE = 12
	local function lauf(wie: string): (number, number, number, number)
		local summe, rennt, verboten, deckung = 0, 0, 0, 0
		for saat = 1, LAEUFE do
			math.randomseed(GRUND + saat)
			Kampf.alleWeg()
			local a, b = stellen(15, 32)
			local k = bot("schwer", "glock", a, b)
			k.stunBis = 1e9 -- bis der Gegner kommt, bleibt er stehen
			if wie ~= "voll" then
				k.ammo = 5
				Kampf.nachladen(k)
				assert(k.ladenBis > M.jetzt(), "Der Bot lädt nicht")
			end
			if wie ~= "laedt" then M.lauf(1.2) end
			gegner("Gegner", b)
			k.hp = k.maxHp * 0.3
			k.hum.Health = k.hp
			k.stunBis = 0
			local ab, letzter, erster = M.jetzt(), k.letzterSchuss, nil
			local fertig = k.ladenBis
			local ende = ab + (if wie == "laedt" then fertig - ab - 0.02 else 4)
			while not erster and M.jetzt() < ende do
				M.lauf(0.03)
				if k.letzterSchuss ~= letzter then erster = M.jetzt() - ab end
				if k.ki.ziel and k.ki.deck then
					deckung += 0.03
					-- 1,3-facher Schritt = Rennen (Rutschen ist 1,6-fach)
					local mal = k.hum.WalkSpeed / (16.9 * k.werte.spd)
					if wie == "geladen" and mal > 1.25 and mal < 1.35 then rennt += 0.03 end
				end
			end
			if wie == "laedt" and erster then verboten += 1 end
			summe += erster or 4
		end
		return summe / LAEUFE, rennt, verboten, deckung
	end
	local voll = lauf("voll")
	local geladen, rennt, _, deckung = lauf("geladen")
	pruefe("Angeschlagener Bot mit fertig geladener Waffe schießt auf dem Weg in die Deckung so früh wie mit vollem Magazin (höchstens 0,2 s später)", deckung > 0 and geladen <= voll + 0.2,
		string.format("erster Schuss nach %.2f s statt %.2f s", geladen, voll))
	pruefe("Dabei geht er wie jeder, der schießt: Er rennt nicht, als würde er noch laden", deckung > 0 and rennt < 0.05, string.format("%.1f s gerannt", rennt))
	local _, _, verboten, weg = lauf("laedt")
	pruefe("Gegenprobe: Solange er wirklich noch lädt, fällt in der Deckung kein Schuss", verboten == 0 and weg > 0, verboten .. " von " .. LAEUFE .. "-mal geschossen")
	Kampf.alleWeg()
end)
Kampf.laeuft = false
Kampf.alleWeg()

-- 4) Große Kiste: mit dem echten Server
abschnitt("Zähler der Großen Kiste", function()
	workspace:SetAttribute("TestModus", "zm")
	workspace:SetAttribute("PauseStart", 3)
	Kampf.start = function() end -- läuft schon (oben), ein zweites Mal rechneten alle Bots und Zombies doppelt
	local profil: { [any]: any } = {}
	local phase: any, ergebnis: any = nil, nil
	local alt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(selbst: any, sp: any, a: any, ...)
		if selbst.Name == "Profil" then profil[sp] = a end
		if selbst.Name == "Stand" then
			phase = a.phase
			if a.ergebnis then ergebnis = a.ergebnis end
		end
		return alt(selbst, sp, a, ...)
	end
	skript("server/Main", sv)
	local Spielstand, Netz = geladen["server/Spielstand"], geladen["shared/Netz"]
	local function kommt(name: string, id: number, warte: number?): any
		local sp = M.spieler(name, id)
		Sp.PlayerAdded:Fire(sp)
		M.lauf(warte or 0.3)
		return sp
	end
	local function geht(sp: any)
		Sp.PlayerRemoving:Fire(sp)
		sp.Parent = nil
		M.lauf(0.3)
	end
	-- Ein Zombie-Match bis zum Ende (t Sekunden), direkt abgerechnet. Wahr, wenn es eine Große Kiste gab
	local gezaehlt = true
	local letzte: any = nil
	local function match(sp: any, t: number): boolean
		letzte = Spielstand.abrechnen(sp, { modus = "zm", k = 1, d = 110, hs = 0, bs = 1, t = t, tode = 1, sieg = false, online = false, r = 0, ende = true })
		gezaehlt = gezaehlt and letzte.zaehlt == true
		return letzte.kiste == "g"
	end
	local function viele(sp: any, zahl: number, t: number): number
		local g = 0
		for _ = 1, zahl do if match(sp, t) then g += 1 end end
		return g
	end
	-- Was dem Spieler nach dem Match angezeigt wird: aus dem Profil, das er wirklich geschickt bekam
	local function anzeige(sp: any): string
		Spielstand.senden(sp)
		for _, z in Ziele.nahe({ st = profil[sp].st, level = 1, wf = {} }, { zaehlt = true }) do
			if z.art == "kiste" then return z.text end
		end
		return "–"
	end
	local function neuling(name: string, id: number, matches: number): any
		local sp = kommt(name, id)
		Spielstand.von(sp).st.matches = matches
		return sp
	end

	local a = neuling("Kurz", 4101, 100)
	local g = viele(a, 10, 21)
	pruefe("Zehn absichtlich verlorene Zombie-Matches zu 21 Sekunden geben keine Große Kiste", gezaehlt and g == 0, "Große Kisten: " .. g)
	local b = neuling("Lang", 4102, 100)
	g = viele(b, 10, 300)
	pruefe("Gegenprobe: Zehn Zombie-Matches zu 5 Minuten geben genau eine", gezaehlt and g == 1, "Große Kisten: " .. g)
	local c = neuling("Gemischt", 4103, 100)
	local wann = {}
	for i = 1, 10 do
		if match(c, 21) then table.insert(wann, "nach dem kurzen Nr. " .. i) end
		if match(c, 300) then table.insert(wann, "nach dem langen Nr. " .. i) end
	end
	pruefe("Kurze und lange Matches im Wechsel: Die Große Kiste kommt genau einmal, nach dem zehnten langen", #wann == 1 and wann[1] == "nach dem langen Nr. 10", table.concat(wann, ", "))
	local d = neuling("Grenze", 4104, 100)
	local vor = viele(d, 10, FD.MIN_SEK - 0.5)
	local ab = viele(d, 10, FD.MIN_SEK)
	pruefe("Die Grenze liegt genau bei " .. FD.MIN_SEK .. " Sekunden: knapp darunter nie, ab da nach zehn Matches", vor == 0 and ab == 1, "Große Kisten: " .. vor .. " und " .. ab)

	-- Alter Spielstand: gespeichert, bevor es das Feld „kurz“ gab
	local function altStand(): any
		return { v = 1, coins = 5000, gems = 4, xp = 1000, wf = { blaster = true }, auf = {}, wp = { 1, 0, 0, 0, 0, 0, 0 }, weste = {}, helm = {}, skins = { ["0"] = true }, skin = 0, st = { kills = 40, wins = 2, matches = 7, hs = 1, dmg = 900 }, ach = {}, dly = -1 }
	end
	M.lager["u4105"], M.lager["u4106"] = altStand(), altStand()
	local e = kommt("Alt", 4105)
	local text = anzeige(e)
	local folge = {}
	for i = 1, 13 do if match(e, 300) then table.insert(folge, i) end end
	pruefe("Gegenprobe: Ein alter Spielstand mit 7 Matches zählt weiter wie vorher: „Noch 3 Matches“, Große Kiste nach dem 3. und dem 13. weiteren Match", text == "Noch 3 Matches" and table.concat(folge, " ") == "3 13", text .. " / " .. table.concat(folge, " "))
	local f = kommt("AltKurz", 4106)
	g = viele(f, 4, 21)
	text = anzeige(f)
	pruefe("Spielt derselbe alte Stand vier kurze Matches, gibt es keine Große Kiste, und die Anzeige bleibt bei „Noch 3 Matches“", g == 0 and text == "Noch 3 Matches", "Große Kisten: " .. g .. ", " .. text)
	-- Gehen und wiederkommen: Der Zähler steht im Spielstand
	geht(f)
	f = kommt("AltKurz", 4106)
	text = anzeige(f)
	local fruh = viele(f, 2, 300)
	local knapp = anzeige(f)
	local dann = match(f, 300)
	pruefe("Auch nach Gehen und Wiederkommen: noch 3, nach zwei langen „Im nächsten Match“, und das dritte bringt die Große Kiste", text == "Noch 3 Matches" and fruh == 0 and knapp == "Im nächsten Match" and dann, text .. " / " .. knapp .. " / " .. tostring(dann))

	-- Die Anzeige verspricht nie etwas Falsches: „Noch n“ heißt nach beliebigem Gemisch genau n lange Matches
	math.randomseed(GRUND)
	local h = neuling("Zufall", 4107, 3)
	local falsch = {}
	for runde = 1, 25 do
		viele(h, math.random(0, 4), 300)
		local vorher = anzeige(h)
		local geschenkt = viele(h, math.random(1, 6), 25)
		local t = anzeige(h)
		local n = if t == "Im nächsten Match" then 1 else tonumber(string.match(t, "%d+")) or 0
		local zuFrueh = viele(h, n - 1, 300)
		if t ~= vorher or geschenkt > 0 or zuFrueh > 0 or not match(h, 300) then table.insert(falsch, vorher .. " → " .. t) end
	end
	pruefe("25 zufällige Folgen: Kurze Matches ändern die Anzeige nicht, und „Noch n Matches“ heißt genau n lange bis zur Großen Kiste", #falsch == 0, #falsch .. " falsch" .. (if falsch[1] then ", zuerst: " .. falsch[1] else ""))
	pruefe("Gegenprobe: Kurze Matches zählen sonst ganz normal (Statistik, Aufgaben)", gezaehlt and Spielstand.von(a).st.matches == 110, Spielstand.von(a).st.matches)
	for _, sp in { a, b, c, d, e, f, h } do geht(sp) end

	-- Zum Schluss ein ganzes Match: Wahl, 20 Sekunden ausweichen, ein Zombie, dann verlieren. Es wäre das zehnte.
	local x = neuling("Echt", 4108, 9)
	local function ganzesMatch(vorgestellt: number): any
		ergebnis = nil
		local bis = M.jetzt() + 60
		while phase ~= "pause" and M.jetzt() < bis do M.lauf(0.25) end
		Netz.holen("Aktion").OnServerEvent:Fire(x, "stimme", 1)
		while not Kampf.von(x) and M.jetzt() < bis do M.lauf(0.25) end
		local k = Kampf.von(x)
		assert(k and Kampf.modus == "zm", "Das Zombie-Match beginnt nicht")
		local start, einer = M.jetzt(), false
		k.start -= vorgestellt
		geladen["server/Zombies"].zustand.akkus = 0 -- ohne Ersatz-Akku ist mit dem Letzten Schluss
		while phase == "spiel" and M.jetzt() - start < 40 do
			M.lauf(0.25)
			k.stillSek = 0
			local zombie = nil
			for _, z in Kampf.liste do if z.zombie and z.lebt then zombie = z end end
			if M.jetzt() - start < 21 then
				if k.lebt then k.hp = k.maxHp end -- steht für Ausweichen
				if zombie and not einer then
					einer = true
					Kampf.schaden(zombie, 1e5, k)
				end
			elseif k.lebt and zombie then
				Kampf.schaden(k, 1e5, zombie)
			end
		end
		return ergebnis
	end
	ganzesMatch(0)
	local st, boxen = Spielstand.von(x).st, Spielstand.von(x).boxes
	local danach = anzeige(x)
	pruefe("Ein ganzes Zombie-Match am echten Server, nach gut 20 Sekunden verloren: Es zählt, rückt die Große Kiste aber nicht näher", st.matches == 10 and boxen.g == 0 and danach == "Im nächsten Match", st.matches .. " Matches, " .. "Große Kisten: " .. boxen.g .. ", " .. danach)
	ganzesMatch(280)
	danach = anzeige(x)
	pruefe("Das nächste, 5 Minuten lang, bringt sie dann", st.matches == 11 and boxen.g == 1 and danach == "Noch 10 Matches", st.matches .. " Matches, " .. "Große Kisten: " .. boxen.g .. ", " .. danach)
	M.meta.METH.FireClient = alt
end)

print(if ok then "gefecht: alle " .. n .. " Prüfungen bestanden" else "gefecht: FEHLER")
if not ok then error("gefecht: nicht alle Prüfungen bestanden", 0) end
