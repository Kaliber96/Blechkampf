-- ===== Raketenkrieg „Alle gegen alle“ =====
-- TEIL 1: ein Mensch und sieben Bots über den echten Server (server/Main), dazu Band, Tafel und Basis-Menü. TEIL 2: acht Bots unter sich, ohne Main.
local V3 = M.Vector3
local RD, D, A, Wa = holen("shared/RaketenDaten"), holen("shared/Daten"), holen("shared/RkAlle"), holen("shared/RkWaren")
holen("shared/Regeln")
local Kampf, RKs, Karten, Netz, Regelwerk, Zusatz = holen("server/Kampf"), holen("server/Raketen"), holen("server/Karten"), holen("shared/Netz"), holen("server/Rundenregeln"), holen("server/Zusatz")
M.karte = function() return Karten.ordner end
local function text(l: { any }): string return if #l == 0 then "keine" else table.concat(l, ", ", 1, math.min(#l, 8)) end

-- Was jeder tut: Schüsse, Raketen, Wege; dazu jede Nachricht über Raketen und Kerne
local starts: { any }, kerne: { any } = {}, {}
do
	local alle = M.meta.METH.FireAllClients
	M.meta.METH.FireAllClients = function(self: any, a: any, b: any, ...)
		if a == "rkStart" then table.insert(starts, b) elseif a == "rkKern" then table.insert(kerne, b) end
		return alle(self, a, b, ...)
	end
end
type Spur = { pos: any, seit: number, laengste: number, schritte: number, wo: string }
local spur: { [any]: Spur } = {}
local fremdkauf: { string } = {}
local falsch: { string } = {}
local eigen = 0
local function zusehen()
	local jetzt = M.jetzt()
	for _, k in Kampf.liste do
		if not k.bot then continue end
		local s = spur[k]
		if not s then
			s = { pos = nil, seit = jetzt, laengste = 0, schritte = 0, wo = "" }
			spur[k] = s
		end
		if not k.lebt or not k.wurzel then
			s.pos, s.seit = nil, jetzt
			continue
		end
		local p = k.wurzel.Position
		-- Er hängt, wenn er lange auf der Stelle bleibt und dabei nichts tut: nicht schießt, nichts trifft, keine Rakete startet, nichts kauft
		local tat = (k.rkGestartet or 0) * 1000 + (k.rkSchaden or 0) + (k.letzterSchuss or 0)
		if not s.pos or (V3.new(p.X - s.pos.X, 0, p.Z - s.pos.Z)).Magnitude > 3 or (s :: any).tat ~= tat then
			if s.pos and (p - s.pos).Magnitude > 0.5 then s.schritte += 1 end
			s.pos, s.seit = p, jetzt
			;(s :: any).tat = tat
		end
		if DEBUG and jetzt - s.seit > 15 and jetzt - ((s :: any).sag or 0) > 10 then
			(s :: any).sag = jetzt
			local pl = RKs.botPlan(k)
			local function o(v: any): string return if v then string.format("(%.1f %.1f %.1f)", v.X, v.Y, v.Z) else "-" end
			print("STEHT", k.name, o(p), k.rk.rolle, k.rk.feind, o(pl and pl.wp), pl and pl.ziel, pl and pl.abstand, "heim", o(RKs.seiten[k.team + 1].pos), "raus", RKs.seiten[k.team + 1].raus, "stun", (k.stunBis or 0) - jetzt)
		end
		if jetzt - s.seit > s.laengste then s.laengste, s.wo = jetzt - s.seit, string.format("%s %.0f/%.0f %.0f s", k.name, p.X, p.Z, jetzt - s.seit) end
	end
	for i, s in RKs.seiten do
		local n = 0
		for _, k in Kampf.liste do if k.team == s.i then n += 1 end end
		if n > 1 then falsch[1] = "zwei in Stellung " .. i end
	end
end
local kernAlt, kaufAlt = RKs.kernSchaden, RKs.kaufen
RKs.kernSchaden = function(s: any, betrag: number, von: any, durch: any)
	local vor = s and s.hp
	kernAlt(s, betrag, von, durch)
	if von and s and von.team == s.i and s.hp < vor then eigen += 1 end
end
RKs.kaufen = function(k: any, was: number): string
	local vor: { [any]: number } = {}
	for _, x in Kampf.liste do vor[x] = x.schrott or 0 end
	local r = kaufAlt(k, was)
	for x, v in vor do if x ~= k and x.schrott ~= v then table.insert(fremdkauf, x.name) end end
	return r
end

-- ---------- Orte ----------
local function orte()
	local eng, zu = {}, {}
	for i, o in A.ORTE do
		local punkte = { { "Kern", o.pos, 8 }, { "Schacht", o.silo, 4.6 } }
		for j, p in o.slots do table.insert(punkte, { "Bauplatz " .. j, p, 2.6 }) end
		for j, p in o.sp do table.insert(punkte, { "Start " .. j, p, 1.2 }) end
		for _, q in punkte do
			local p, r = q[2] :: any, q[3] :: number
			local frei = true
			for x = -r, r, r / 3 do for z = -r, r, r / 3 do if not Karten.frei(p.X + x, p.Z + z, 0) then frei = false end end end
			if not frei then table.insert(eng, i .. " " .. (q[1] :: any)) end
		end
	end
	local W = Karten.wege or holen("server/RkWege")
	for i, o in A.ORTE do
		for j = 1, i - 1 do
			local w = W.entfernung(o.sp[1], A.ORTE[j].sp[1])
			if w > 1500 then table.insert(zu, i .. "-" .. j) end
		end
	end
	return eng, zu
end

if TEIL == 2 then
	workspace.Gravity = 93.75
	local K: any = D.RAKETENKARTE
	Karten.bauen(1, K)
	M.lauf(2)
	local eng, zu = orte()
	pruefe("Orte: Kern, Schacht, Bauplätze und Startpunkte aller acht Stellungen stehen frei auf der Karte", #eng == 0, text(eng))
	pruefe("Orte: Von jeder Stellung führt ein Weg zu jeder anderen", #zu == 0, text(zu))
	local schief = {}
	for i = 1, A.ZAHL, 2 do
		local a, b = A.ORTE[i], A.ORTE[i + 1]
		if a.pos.X ~= -b.pos.X or a.pos.Z ~= b.pos.Z then table.insert(schief, i) end
	end
	pruefe("Orte: links und rechts genau gespiegelt", #schief == 0, text(schief))
	Regelwerk.beginn("rk", { rkArt = "alle" }, false)
	Kampf.modus = "rk"
	Kampf.start()
	RKs.start()
	local SEK = if KURZ then 40 else 360
	RKs.aufbauen(3, M.jetzt() + SEK, SEK)
	Zusatz.beginn("rk")
	Kampf.laeuft = true
	for i = 1, 8 do
		local k = Kampf.neu({ name = "Blech" .. i, bot = true, stufe = "normal" })
		k.ups = k.ups or {}
		RKs.dazu(k)
		Zusatz.ruf("dazu", k)
		Kampf.aufstellen(k, RKs.startpunkt(k))
	end
	local teams = {}
	for _, k in Kampf.liste do teams[k.team] = (teams[k.team] or 0) + 1 end
	local voll = 0
	for i = 0, 7 do if teams[i] == 1 then voll += 1 end end
	pruefe("Acht Bots, acht Stellungen: jeder hat genau eine eigene", voll == 8 and #RKs.seiten == 8)
	-- eigene Treffer gelten nicht
	do
		local k = Kampf.liste[1]
		local s, f = RKs.seiten[k.team + 1], RKs.seiten[Kampf.liste[2].team + 1]
		local function schuss(z: any): number
			local vor = z.hp + z.sh + z.extra
			RKs.treffer(k, z.modell, z.modell.Position, 500, nil, nil)
			return vor - (z.hp + z.sh + z.extra)
		end
		s.schutzBis, f.schutzBis = nil, nil
		local a, b = schuss(s), schuss(f)
		pruefe("Kugeln treffen fremde Kerne, den eigenen nie", a == 0 and b > 0, string.format("eigen %.0f, fremd %.0f", a, b))
		f.hp = f.mhp
	end
	local t0 = M.jetzt()
	local tode, wieder = 0, {}
	local todAlt = RKs.tod
	RKs.tod = function(o: any, t: any)
		tode += 1
		wieder[o] = M.jetzt() + RD.WIEDER
		return todAlt(o, t)
	end
	while M.jetzt() - t0 < SEK do
		M.lauf(0.5)
		-- (im Spiel macht das server/Main)
		for _, k in Kampf.liste do
			if not k.lebt then
				if not wieder[k] then
					RKs.tod(k, nil)
				elseif M.jetzt() >= wieder[k] then
					wieder[k] = nil
					Kampf.aufstellen(k, RKs.startpunkt(k))
				end
			end
		end
		zusehen()
	end
	local ohne, haengt, faul = {}, {}, {}
	for _, k in Kampf.liste do
		if (k.rkGestartet or 0) == 0 then table.insert(ohne, k.name) end
		local s = spur[k]
		if s.laengste > 25 then table.insert(haengt, s.wo) end
		if s.schritte < SEK / 12 then table.insert(faul, k.name .. " " .. s.schritte) end
	end
	pruefe("Acht Bots, " .. SEK .. " s: keiner hängt", #haengt == 0 and #faul == 0, text(haengt) .. " / " .. text(faul))
	if not KURZ then
		pruefe("Jeder Bot startet Raketen", #ohne == 0, text(ohne) .. "; zusammen " .. #starts)
		local nach = {}
		for _, e in starts do nach[e.nach] = true end
		local ziele = 0
		for _ in nach do ziele += 1 end
		pruefe("Die Raketen gehen auf viele verschiedene Stellungen", ziele >= 4, ziele .. " von 8")
		local p = 0
		for _, k in Kampf.liste do p += k.punkte end
		pruefe("Es fallen Punkte, und Kerne gehen kaputt und stehen wieder auf", p > 20 and #kerne >= 1, p .. " Punkte, " .. #kerne .. " Kerne, " .. tode .. " Abschüsse")
	end
	pruefe("Kein Bot trifft den eigenen Kern, keiner zahlt für einen anderen, keine zwei in einer Stellung", eigen == 0 and #fremdkauf == 0 and #falsch == 0, eigen .. " / " .. text(fremdkauf) .. " / " .. text(falsch))
	pruefe("Keine Warnung", #M.warnungen == 0, M.warnungen[1])
	fehlerZeigen("Acht Bots")
else
	M.studio = true
	workspace:SetAttribute("TestModus", "rk")
	workspace:SetAttribute("PauseStart", 3)
	RD.ZEIT = 200 -- ein kurzes Match
	local beginn = Regelwerk.beginn
	Regelwerk.beginn = function(modus: string, w: any, privat: any) return beginn(modus, { rkArt = "alle" }, privat) end
	local Sp = game:GetService("Players")
	skript("server/Main", sv)
	local ich = M.spieler("Tester", 1001, true)
	Sp.PlayerAdded:Fire(ich)
	local stand: any = nil
	Netz.holen("Stand").OnClientEvent:Connect(function(s) stand = s end)
	skript("client/Main", cl)
	local Spielstand = holen("server/Spielstand")
	local Aktion = Netz.holen("Aktion")
	local k: any = nil
	local function lauf(sek: number)
		M.lauf(sek, function()
			if k then k.stillSek = 0 end
		end)
		zusehen()
	end
	local t0 = M.jetzt()
	while not (stand and stand.phase == "spiel" and stand.rk) and M.jetzt() - t0 < 60 do lauf(0.25) end
	k = Kampf.von(ich)
	lauf(1)
	pruefe("Ein Mensch und sieben Bots, acht Stellungen, keine Teams", RKs.alle and #Kampf.liste == 8 and #stand.tafel == 8 and stand.alle == true and stand.tafel[1].team == nil, #Kampf.liste .. " Kämpfer")
	local farben = {}
	local n = 0
	for _, x in Kampf.liste do
		local f = RKs.werkzeug.teamFarbe(x.team):ToHex()
		if not farben[f] then n += 1 end
		farben[f] = true
	end
	pruefe("Acht verschiedene Farben", n == 8, n)
	pruefe("Bots dürfen kaufen: Keiner hat einen Menschen im Team", (function()
		for _, x in Kampf.liste do if x.bot and not RKs.botDarf(x) then return false end end
		return true
	end)())
	-- Kauf
	local s = RKs.seiten[k.team + 1]
	k.schrott = 5000
	Aktion.OnServerEvent:Fire(ich, "rkKauf", 0)
	lauf(0.2)
	pruefe("Ein Kauf kostet den eigenen Schrott und steht in der eigenen Stellung", k.schrott < 5000 and s.slots[1].b ~= nil and #fremdkauf == 0, k.schrott)
	-- Ziel
	local feind: any = nil
	for _, q in RKs.seiten do if q.i ~= k.team then feind = q end end
	Aktion.OnServerEvent:Fire(ich, "mehr", "rkZiel", k.team)
	Aktion.OnServerEvent:Fire(ich, "mehr", "rkZiel", 99)
	Aktion.OnServerEvent:Fire(ich, "mehr", "rkZiel", 0 / 0)
	lauf(0.5)
	pruefe("Die eigene Stellung und Unsinn lassen sich nicht als Ziel wählen", k.rkZiel == nil)
	lauf(0.5)
	Aktion.OnServerEvent:Fire(ich, "mehr", "rkZiel", feind.i)
	lauf(1.2)
	k.schrott = 9000
	local vor = #starts
	Aktion.OnServerEvent:Fire(ich, "rkKauf", 5)
	lauf(0.3)
	local traf = nil
	for i = vor + 1, #starts do if starts[i].von == k.team or starts[i].wer == ich.UserId or starts[i].lenk == ich.UserId then traf = starts[i].nach end end
	pruefe("Ein gewähltes Ziel gilt: Dorthin fliegt die Rakete", k.rkZiel == feind.i and traf == feind.i, tostring(traf) .. " statt " .. feind.i)
	pruefe("Der Stand nennt Ziel, Namen und Kern jeder Stellung", stand.rk.ziel == feind.i and type(stand.rk.seiten[feind.i + 1].name) == "string" and stand.rk.team == k.team)
	-- Anzeige
	local Hud, Tafel, BM, Leben, Ansage = holen("client/Hud"), holen("client/Punktetafel"), holen("client/Basismenue"), holen("client/Leben"), holen("client/Ansage")
	local l, r, unten = Hud.bandBild(stand, ich.UserId)
	pruefe("Oben stehen der eigene Kern und der des Ziels", l and l.name == "Dein Kern" and r and r.name == stand.rk.seiten[feind.i + 1].name and r.spieler == true and string.find(unten, "Punkte: ") ~= nil, unten)
	pruefe("Die Tafel am Spielfeldrand und die Ansage nennen kein Team", Leben.tafelTexte(stand).links == "" and string.find(Ansage.ziel(stand, nil), "Team") == nil)
	for _ = 1, 60 do -- er lenkt seine Rakete noch: So lange bleibt das Menü zu
		if not holen("client/Lenkbild").an then break end
		lauf(0.5)
	end
	BM.zeigen(true, 1)
	lauf(1)
	local menue: any = nil
	for _, o in game:GetDescendants() do if o.Name == "Abteil1" then menue = o end end
	local ziele, zuGross = 0, {}
	for _, b in if menue then menue:GetChildren() else {} do if string.match(b.Name, "^Ziel%d$") and b.Visible then ziele += 1 end end
	for a, A2 in BM.ABTEILE do for _, z in A2.zeilen do if (z.ware and z.bau) or z.id == "stoer" then table.insert(zuGross, z.name) end end end
	pruefe("Basis-Menü: acht Knöpfe für das Ziel, keine Ware ohne Platz in der kleinen Stellung", ziele == 8 and #zuGross == 0, ziele .. " / " .. text(zuGross))
	BM.zielen(false)
	lauf(1.2)
	pruefe("„Von selbst“ nimmt das Ziel zurück", k.rkZiel == nil)
	BM.zeigen(false)
	-- Kern fällt: Das Match geht weiter
	k.schutzBis = 0
	local punkte = k.punkte
	feind.schutzBis, s.schutzBis = nil, nil
	for _, m in Kampf.liste do if m.team == feind.i then m.stunBis = nil end end
	RKs.kernSchaden(feind, 1e9, k)
	lauf(1)
	pruefe("Fällt ein Kern, geht das Match weiter; der Schütze bekommt seine Punkte", not RKs.vorbei and Kampf.laeuft and feind.raus and k.punkte >= punkte + 5 and stand.phase == "spiel", k.punkte - punkte)
	-- auch der eigene fällt: Man kämpft weiter, nur Raketen und Bauten warten
	RKs.kernSchaden(s, 1e9, Kampf.liste[2] ~= k and Kampf.liste[2] or Kampf.liste[3])
	lauf(1)
	k.schrott = 9000
	pruefe("Ohne Kern: kein Bau und keine Rakete, der Grund steht dabei", RKs.warum(k, 0) == "kern" and RKs.warum(k, 5) == "kern", RKs.warum(k, 0) .. " / " .. RKs.warum(k, 5))
	for _ = 1, A.WIEDER * 2 + 4 do lauf(0.5) end
	pruefe("Nach " .. A.WIEDER .. " s steht der Kern neu, geschützt und mit vollem Leben", not s.raus and not feind.raus and s.hp > 0 and RKs.warum(k, 5) ~= "kern", string.format("%.0f von %.0f", s.hp, s.mhp))
	do
		s.schutzBis = RKs.t + 5
		local hp = s.hp
		RKs.kernSchaden(s, 300, Kampf.liste[2] ~= k and Kampf.liste[2] or Kampf.liste[3])
		pruefe("Der neue Kern nimmt kurz keinen Schaden", s.hp == hp)
	end
	-- Ein zweiter Mensch kommt: Ein Bot macht ihm Platz
	local gast = M.spieler("Gast", 1002, false)
	Sp.PlayerAdded:Fire(gast)
	for _ = 1, 20 do lauf(0.5) end
	local g = Kampf.von(gast)
	pruefe("Ein zweiter Mensch bekommt eine eigene Stellung, ein Bot macht Platz", g ~= nil and g.team ~= k.team and #Kampf.liste == 8 and not RKs.seiten[g.team + 1].leer, #Kampf.liste)
	Sp.PlayerRemoving:Fire(gast)
	gast.Parent = nil
	for _ = 1, 10 do lauf(0.5) end
	pruefe("Er geht: Ein Bot füllt auf", #Kampf.liste == 8, #Kampf.liste)
	-- Ende
	while RKs.rest() > 2 do lauf(0.5) end
	local st = Spielstand.von(ich).st
	local siege = st.wins or 0
	k.punkte, k.start, k.k = 500, M.jetzt() - 300, 6
	while stand.phase == "spiel" and M.jetzt() - t0 < 600 do lauf(0.25) end
	pruefe("Am Ende gewinnt, wer die meisten Punkte hat; kein Team steht als Sieger da", stand.sieger == "Tester" and stand.siegerTeam == nil and stand.tafel[1].name == "Tester", tostring(stand.sieger))
	pruefe("Der Sieg zählt", (st.wins or 0) == siege + 1, st.wins)
	pruefe("Lohn wie immer: keine geänderte Runde", stand.ergebnis ~= nil and (stand.ergebnis.xp or 0) > 0, stand.ergebnis and tostring(stand.ergebnis.xp) .. " XP")
	local e = Ansage.endeBild(stand, ich.UserId)
	pruefe("Siegerbildschirm: SIEG!, Platz 1", e.titel == "SIEG!" and e.platz == 1, e.titel)
	local haengt = {}
	for x, q in spur do if q.laengste > 25 and table.find(Kampf.liste, x) then table.insert(haengt, q.wo) end end
	pruefe("Kein Bot hängt, keiner trifft den eigenen Kern", #haengt == 0 and eigen == 0 and #fremdkauf == 0 and #falsch == 0, text(haengt))
	Tafel.fuellen(stand)
	pruefe("Keine Warnung", #M.warnungen == 0, M.warnungen[1])
	fehlerZeigen("Alle gegen alle")
end
print(if ok then "rkalle Teil " .. TEIL .. ": alle " .. n .. " Prüfungen bestanden" else "rkalle Teil " .. TEIL .. ": FEHLER")
if not ok then error("rkalle: nicht alle Prüfungen bestanden", 0) end
