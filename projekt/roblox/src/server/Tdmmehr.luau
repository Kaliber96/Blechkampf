--!strict
-- Team-Deathmatch: Serienlohn, Marken, Sendezone, Verstärker, Kopfgeld, Aufholhilfe, Schlussminute und Spieler des Matches.
-- Welche Funktionen gerufen werden, steht oben in Zusatz.luau. Zahlen: shared/TdmDaten.luau. Bild und Ton: client/Tdmmehrbild.luau.
--
-- Alles, was in der Welt steht oder fliegt, ist ein unsichtbares Teil im Ordner workspace.TdmDinge mit Angaben (Art, Team, Bis …). Der Spieler-Teil baut dazu
-- die Gestalt. So sieht auch jeder alles, der erst mitten im Match dazukommt, und mit dem Ordner ist auf einen Schlag alles weg.
-- Drohnen liegen mit Absicht nicht bei den Effekten: Nur so trifft sie eine Kugel.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local RS = game:GetService("ReplicatedStorage")
local T = require(RS.Shared.TdmDaten)
local Netz = require(RS.Shared.Netz)
local Kampf: any = require(script.Parent.Kampf)
local Karten: any = require(script.Parent.Karten)
local Regelwerk: any = require(script.Parent.Rundenregeln)
local Effekt = Netz.holen("Effekt")

local M = {}
M.welt = nil :: any -- was Main bereitstellt: Z, senden, melden, menschen, teamPunkte, hinstellen
M.zahlen = {} :: { [string]: number } -- wie oft was benutzt wurde (für Prüfung und Messung)

type Punktzahl = { number }
local S: any = nil -- das laufende Match
local ordner: Folder? = nil
local masten: { any } = {} -- { teil, sperre }
local werte: { [any]: any } = {} -- je Kämpfer: Vorrat, Leistung, laufende Verstärker
local gemerkt: { [number]: any } = {} -- je Spielernummer, falls er kurz in der Lobby war
local imLohn = false -- ein Abschuss durch Lohn zählt fürs Team, nicht für die Serie
local knallOrt: Vector3?, knallZeit = nil, -9

local function zaehle(was: string, n: number?) M.zahlen[was] = (M.zahlen[was] or 0) + (n or 1) end
local function flach(a: Vector3, b: Vector3): number
	return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
end
local function lebt(k: any): boolean return k.lebt and k.wurzel ~= nil end
local function von(k: any): any
	local w = werte[k]
	if not w then
		w = { vorrat = { false, false, false, false }, bekommen = {}, vorlagen = 0, zone = 0, marken = 0, gesucht = 0, schutz = 0, treffer = {}, panzer = 0, panzerBis = 0, tempoBis = 0, spaeherBis = 0 }
		werte[k] = w
	end
	return w
end
local function heilen(k: any, n: number)
	if not lebt(k) or k.hp >= k.maxHp then return end
	k.hp = math.min(k.maxHp, k.hp + n)
	if k.hum then k.hum.Health = k.hp end
end
local function boden(p: Vector3): Vector3
	local r = workspace:Raycast(p + Vector3.new(0, 0.4, 0), Vector3.new(0, -60, 0), Karten.strahlKarte())
	return Vector3.new(p.X, if r then r.Position.Y else 0, p.Z)
end

-- Ein unsichtbares Teil als Träger. Drohnen (fest = true) fängt jede Kugel, alles andere geht sie nichts an.
local function ding(art: string, pos: Vector3, groesse: Vector3, angaben: { [string]: any }, fest: boolean?): Part
	local p = Instance.new("Part")
	p.Name = "Tdm" .. art
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, fest == true
	p.CastShadow = false
	p.Transparency = 1
	p.Size = groesse
	p.CFrame = CFrame.new(pos)
	S.nr += 1
	p:SetAttribute("Art", art)
	p:SetAttribute("Id", S.nr)
	for n, v in angaben do p:SetAttribute(n, v) end
	p.Parent = ordner
	return p
end
local function weg(p: Instance?) if p then p:Destroy() end end

-- ---------- Punkte ----------
local function ziel(): number return Regelwerk.ziel(50) end
local function entschieden()
	if M.welt.Z.phase ~= "spiel" then return end -- nach torloser Verlängerung stirbt noch jemand: Das darf die Siegerehrung nicht abbrechen
	-- Goldener Punkt: Damit ist es vorbei, noch bevor jemand anderes trifft
	S.gold = "gefallen"
	Kampf.laeuft = false
	M.welt.Z.bis = os.clock()
end
local function punkt(team: number, n: number)
	S.punkte[team + 1] += n
	if S.gold == true then entschieden() end
end
function M.punkte(team: number): number
	return if S then S.punkte[team + 1] else 0
end
local function stand2(): (number, number) return M.welt.teamPunkte(0), M.welt.teamPunkte(1) end

-- ---------- Plätze: für beide Teams gleich weit ----------
-- Zu jedem Streifen der Karte die Stelle nahe der Mittellinie, zu der beide Teams gleich weit laufen und um die herum am meisten Platz ist.
local function plaetze(): ({ Vector3 }, { Vector3 })
	local karte = Karten.aktuell
	local b, h = karte.w, karte.h
	local felder: { { any } } = { {}, {} }
	local orte: { { Vector3 } } = { {}, {} }
	for seite = 0, 1 do
		for _, fz in { 0.2, 0.5, 0.8 } do
			-- eine freie Startstelle in der Mitte des Startgebiets
			local x0, z0 = (if seite == 0 then 0.16 else 0.84) * b - b / 2, fz * h - h / 2
			local p = Karten.endpunkt(Vector3.new(x0, 0, z0))
			if p and Karten.erreichbar(p.X, p.Z) then
				local f: any = Karten.feld(p)
				table.insert(felder[seite + 1], f)
				table.insert(orte[seite + 1], p)
			end
		end
	end
	-- Weglänge nur nachschlagen (Karten.wegpunkt sucht dazu jedes Mal den nächsten Wegpunkt – das dauerte hier zusammen über eine Sekunde)
	local n = Karten.netz
	local zelle = n.w / n.nx
	local function weit(p: Vector3): (number?, number)
		local c = math.clamp(math.floor((p.Z + n.h / 2) / zelle), 0, n.nz - 1) * n.nx + math.clamp(math.floor((p.X + n.w / 2) / zelle), 0, n.nx - 1) + 1
		local l = { 0, 0 }
		for i = 1, 2 do
			for _, f in felder[i] do
				local d = f.d[c]
				if not d or d < 0 then return nil, 0 end
				l[i] += d * zelle
			end
			l[i] /= math.max(1, #felder[i])
		end
		return l[1], l[2]
	end
	-- Steht der Mast, ist die Gasse dort für eine Seite womöglich zu: um wie viel ist ihr Weg dann länger?
	local function mitMast(p: Vector3): (number, any)
		local r = T.ZONE.BREIT / 2
		local sperre = Karten.sperren(p.X - r, p.X + r, p.Z - r, p.Z + r)
		local f, l = Karten.feld(p + Vector3.new(0, 0, 1.6)), { 0, 0 }
		for i = 1, 2 do
			for _, ort in orte[i] do
				local wohin, d = Karten.wegpunkt(f, ort)
				if not wohin then return math.huge, sperre end
				l[i] += d / #orte[i]
			end
		end
		return math.abs(l[1] - l[2]), sperre
	end
	local vergeben: { Vector3 } = {}
	local verboten: { Vector3 } = {}
	local function suchen(fz: number, r: number, abstand: number, rand: number): Vector3?
		local best, bw, bu = nil, math.huge, math.huge
		-- erst nahe am Streifen; steht dort alles voll (Containerhafen), auch weiter weg – beide Teams sollen gleich weit laufen
		-- ist auch dann kein fairer Platz frei, dürfen zwei Dinge etwas näher beieinander stehen (Karten mit einem Haus genau in der Mitte)
		for schritt = 0, 61 do
			if schritt > 8 and bu <= 6 then break end
			if schritt == 41 then abstand *= 0.65 end
			local iz = math.ceil(schritt % 41 / 2) * (if schritt % 2 == 0 then 1 else -1)
			local z = fz * h - h / 2 + iz * h * 0.018
			for ix = -18, 18 do
				local x = ix * b * 0.01
				if bw - math.abs(iz) * h * 0.009 - math.abs(x) * 0.12 + 10.8 <= 0 or not Karten.frei(x, z, rand) then continue end
				local p = Vector3.new(x, 0, z)
				local eng = false
				for _, v in vergeben do if flach(v, p) < abstand then eng = true end end
				for _, v in verboten do if flach(v, p) < 3 then eng = true end end
				if eng then continue end
				local r1, r2 = weit(p)
				if not r1 then continue end
				local unterschied = math.abs(r1 - r2)
				local grund = unterschied * 1.4 + (if unterschied > 6 then 30 else 0) + math.abs(iz) * h * 0.009 + math.abs(x) * 0.12 -- über 6 nur, wenn sonst nichts frei ist
				if grund - 10.8 >= bw then continue end -- auch mit freiem Rundumblick nicht besser
				local offen = 0
				for i = 0, 11 do
					local w = i * math.pi / 6
					if Karten.geradeFrei(p, p + Vector3.new(math.cos(w), 0, math.sin(w)) * r) then offen += 1 end
				end
				local wert = grund - offen * 0.9
				if wert < bw then best, bw, bu = p, wert, unterschied end
			end
		end
		return best
	end
	local zonen, verst = {}, {}
	local sperren = {}
	for _, fz in T.ZONE.STREIFEN do
		local gut, wie, wo = nil, math.huge, nil
		table.clear(verboten)
		for _ = 1, 6 do -- höchstens sechs Plätze probieren, sonst den besten davon nehmen
			local p = suchen(fz, T.ZONE.R - 1, 9, 3)
			if not p then break end
			local d, sperre = mitMast(p)
			if not gut or d < wie then
				Karten.freigeben(wo)
				gut, wie, wo = p, d, sperre
			else
				Karten.freigeben(sperre)
			end
			if wie <= 6 then break end
			table.insert(verboten, p)
		end
		if gut then
			table.insert(zonen, gut)
			table.insert(vergeben, gut)
			table.insert(sperren, wo)
		end
	end
	table.clear(verboten)
	for _, fz in T.VPLATZ.STREIFEN do
		local p = suchen(fz, 4, 7, 2.6)
		if p then
			table.insert(verst, p)
			table.insert(vergeben, p)
		end
	end
	for _, s in sperren do Karten.freigeben(s) end
	return zonen, verst
end
M.plaetze = plaetze

-- ---------- Marken ----------
local function markeAb(m: any)
	local i = table.find(S.marken, m)
	if i then table.remove(S.marken, i) end
	weg(m.teil)
end
local function markeHin(opfer: any)
	local p: Vector3? = opfer.totPos
	if not p or p.Y < -3 or not Regelwerk.neu("marken") then return end
	while #S.marken >= T.MARKE.MAX do markeAb(S.marken[1]) end
	local g = boden(p) + Vector3.new(0, 1.7, 0)
	local bis = os.clock() + T.MARKE.SEK
	table.insert(S.marken, { pos = g, team = opfer.team, bis = bis, teil = ding("marke", g, Vector3.new(1.6, 1.6, 0.4), { Team = opfer.team, Sek = T.MARKE.SEK }) })
	zaehle("marke")
end
local tempoNeu: (any) -> ()
local function schwung(team: number)
	S.akku[team + 1] = 0
	S.schwungBis[team + 1] = os.clock() + T.MARKE.SCHWUNG
	zaehle("schwung")
	for _, k in Kampf.liste do
		if k.team == team and lebt(k) then
			heilen(k, k.maxHp)
			tempoNeu(k)
		end
	end
	Effekt:FireAllClients("tdm_schwung", { team = team, sek = T.MARKE.SCHWUNG })
	M.welt.senden()
end
local function marken()
	local jetzt = os.clock()
	for i = #S.marken, 1, -1 do
		local m = S.marken[i]
		if jetzt >= m.bis then
			markeAb(m)
			continue
		end
		local wer, wd = nil, T.MARKE.NAH
		for _, k in Kampf.liste do
			if lebt(k) then
				local p = k.wurzel.Position
				local d = flach(p, m.pos)
				if d < wd and math.abs(p.Y - m.pos.Y) < 5 then wer, wd = k, d end
			end
		end
		if wer then
			local fremd = wer.team ~= m.team
			markeAb(m)
			von(wer).marken += 1
			heilen(wer, if fremd then T.MARKE.HEIL else T.MARKE.HEIL_EIGEN)
			zaehle(if fremd then "markeGegner" else "markeEigen")
			local a = wer.team + 1
			if fremd then S.akku[a] = math.min(T.MARKE.AKKU, S.akku[a] + (if S.schluss then 2 else 1)) end
			Effekt:FireAllClients("tdm_marke", { pos = m.pos, wer = wer.id, u = wer.spieler and wer.spieler.UserId, fremd = fremd, team = wer.team, akku = S.akku[a] })
			if S.akku[a] >= T.MARKE.AKKU then schwung(wer.team) end
		end
	end
end

-- ---------- Tempo aus Verstärker und Team-Schub (es zählt der größere) ----------
function tempoNeu(k: any)
	local jetzt, w = os.clock(), von(k)
	local f = 1
	if jetzt < w.tempoBis then f = T.VPLATZ.TEMPO end
	if S and k.team and jetzt < (S.schwungBis[k.team + 1] or 0) then f = math.max(f, T.MARKE.TEMPO) end
	local neu = if f > 1 then f else nil
	if k.tempoMehr ~= neu then
		k.tempoMehr = neu
		Kampf.tempo(k)
	end
end

-- ---------- Verstärker ----------
local function verstZeigen(v: any)
	v.teil:SetAttribute("Sorte", v.sorte)
	v.teil:SetAttribute("Bereit", v.bereit)
end
local function zeigen(sp: Player?, figuren: { any }, sek: number, art: string)
	if sp and #figuren > 0 then Effekt:FireClient(sp, "tdm_sicht", { figuren = figuren, sek = sek, art = art }) end
end
-- Gegner von „team“ in der Nähe einer Stelle (ohne die mit Startschutz)
local function gegnerNah(team: number, pos: Vector3, r: number): ({ any }, { any })
	local figuren, wer = {}, {}
	local jetzt = os.clock()
	for _, z in Kampf.liste do
		if z.team ~= team and lebt(z) and jetzt >= z.schutzBis and flach(z.wurzel.Position, pos) <= r then
			table.insert(figuren, z.figur)
			table.insert(wer, z)
		end
	end
	return figuren, wer
end
local function sehen(team: number, wer: { any }, sek: number)
	-- Bots des Teams wissen für diese Zeit, wo diese Gegner sind
	local bis = os.clock() + sek
	for _, z in wer do S.gesehen[team + 1][z] = bis end
end
local function verstaerker()
	local jetzt = os.clock()
	for _, v in S.verst do
		if not v.bereit then
			if jetzt >= v.ab then
				v.bereit = true
				verstZeigen(v)
			end
			continue
		end
		local wer, wd = nil, T.VPLATZ.NAH
		for _, k in Kampf.liste do
			if lebt(k) then
				local p = k.wurzel.Position
				local d = flach(p, v.pos)
				if d < wd and p.Y < v.pos.Y + 6 and (T.VERST[v.sorte].id ~= "reparatur" or k.hp < k.maxHp) then wer, wd = k, d end
			end
		end
		if not wer then continue end
		local art = T.VERST[v.sorte]
		local w = von(wer)
		zaehle("verst_" .. art.id)
		if art.id == "tempo" then
			w.tempoBis = jetzt + art.sek
			tempoNeu(wer)
		elseif art.id == "panzer" then
			w.panzer, w.panzerBis = T.VPLATZ.PANZER, jetzt + art.sek
			wer.figur:SetAttribute("TdmPanzer", w.panzer)
		elseif art.id == "reparatur" then
			heilen(wer, wer.maxHp)
		else
			w.spaeherBis, w.spaeherAb = jetzt + art.sek, 0
		end
		Effekt:FireAllClients("tdm_verst", { pos = v.pos, sorte = v.sorte, wer = wer.id, u = wer.spieler and wer.spieler.UserId, sek = art.sek })
		v.sorte = v.sorte % #T.VERST + 1
		v.bereit, v.ab = false, jetzt + T.VPLATZ.PAUSE
		v.teil:SetAttribute("Pause", T.VPLATZ.PAUSE)
		verstZeigen(v)
	end
	for k, w in werte do
		if w.tempoBis > 0 and jetzt >= w.tempoBis then
			w.tempoBis = 0
			tempoNeu(k)
		end
		if w.panzer > 0 and jetzt >= w.panzerBis then
			w.panzer = 0
			if k.figur then k.figur:SetAttribute("TdmPanzer", nil) end
		end
		if jetzt < w.spaeherBis and jetzt >= (w.spaeherAb or 0) and lebt(k) then
			w.spaeherAb = jetzt + 0.4
			local figuren, wer = gegnerNah(k.team, k.wurzel.Position, T.VPLATZ.WEIT)
			zeigen(k.spieler, figuren, 0.7, "spaeher")
			if k.bot then sehen(k.team, wer, 0.7) end
		end
	end
	for t = 1, 2 do
		if S.schwungBis[t] > 0 and jetzt >= S.schwungBis[t] then
			S.schwungBis[t] = 0
			for _, k in Kampf.liste do if k.team == t - 1 then tempoNeu(k) end end
		end
	end
end

-- ---------- Sendezone ----------
local function zoneZustand(nr: number, z: string)
	local d = S.zonen[nr]
	if d and d.teil:GetAttribute("Zustand") ~= z then
		d.teil:SetAttribute("Zustand", z)
		d.teil:SetAttribute("Halter", -1)
		d.teil:SetAttribute("Anteil", 0)
	end
end
local function zoneZu()
	local z = S.zone
	if not z then return end
	S.zone = nil
	zoneZustand(z.nr, "aus")
	Effekt:FireAllClients("tdm_zone", { nr = z.nr, was = "zu", punkte = z.punkte })
end
local function zoneAuf(nr: number, bis: number, max: number)
	zoneZu()
	S.zone = { nr = nr, pos = S.zonen[nr].pos, bis = bis, max = max, punkte = { 0, 0 }, halter = -1, seit = 0 }
	S.zoneVor = nr
	S.zoneBald = nil
	zoneZustand(nr, "an")
	S.zonen[nr].teil:SetAttribute("Bis", math.max(0, math.ceil(bis - os.clock())))
	zaehle("zone")
	Effekt:FireAllClients("tdm_zone", { nr = nr, was = "auf", schluss = S.schluss })
	M.welt.senden()
end
local function darf(k: any): boolean -- zählt in der Zone: lebt, steht nicht untätig herum
	return lebt(k) and (k.bot or (k.stillSek or 0) < T.ZONE.STILL)
end
local function zone(dt: number)
	if #S.zonen == 0 then return end
	local jetzt = os.clock()
	local z = S.zone
	if not z then
		if S.schluss then return end
		if not S.zoneBald and jetzt >= S.zoneAb - T.ZONE.VORHER then
			local nr
			repeat nr = math.random(#S.zonen) until nr ~= S.zoneVor or #S.zonen == 1
			S.zoneBald = nr
			zoneZustand(nr, "bald")
			Effekt:FireAllClients("tdm_zone", { nr = nr, was = "bald" })
			M.welt.senden()
		elseif S.zoneBald and jetzt >= S.zoneAb then
			S.zoneAb += T.ZONE.TAKT
			zoneAuf(S.zoneBald, jetzt + T.ZONE.DAUER, T.ZONE.MAX)
		end
		return
	end
	if jetzt >= z.bis then
		zoneZu()
		return
	end
	local da: { { any } } = { {}, {} }
	for _, k in Kampf.liste do
		if k.team and darf(k) then
			local p = k.wurzel.Position
			if flach(p, z.pos) <= T.ZONE.R and p.Y < z.pos.Y + 9 then table.insert(da[k.team + 1], k) end
		end
	end
	local halter = if #da[1] > 0 and #da[2] > 0 then 2 elseif #da[1] > 0 then 0 elseif #da[2] > 0 then 1 else -1
	local teil = S.zonen[z.nr].teil
	if halter == 0 or halter == 1 then
		if z.team ~= halter then z.team, z.seit = halter, 0 end
		z.seit += dt
		for _, k in da[halter + 1] do von(k).zone += dt end
		if z.seit >= T.ZONE.TICK then
			z.seit -= T.ZONE.TICK
			z.punkte[halter + 1] += 1
			zaehle("zonenpunkt")
			S.zonenpunkte[halter + 1] += 1
			Effekt:FireAllClients("tdm_zone", { nr = z.nr, was = "punkt", team = halter })
			punkt(halter, 1)
			if not Kampf.laeuft then return end
			if z.punkte[1] + z.punkte[2] >= z.max then
				zoneZu()
				return
			end
		end
	end
	if halter ~= z.halter then
		z.halter = halter
		teil:SetAttribute("Halter", halter)
	end
	local a = math.floor(z.seit / T.ZONE.TICK * 20) / 20
	if teil:GetAttribute("Anteil") ~= a then teil:SetAttribute("Anteil", a) end
end

-- ---------- Serienlohn ----------
local function frueh(k: any): boolean return S ~= nil and S.hilfe == k.team end
local function verdient(k: any)
	if not Regelwerk.neu("lohn") then return end
	local w = von(k)
	-- „mindestens“ statt „genau“: Setzt die Aufholhilfe mitten in der Serie ein, darf keine Stufe verloren gehen
	for i, l in T.LOHN do
		if k.serie < (if frueh(k) then l.frueh else l.ab) or w.bekommen[i] then continue end
		w.bekommen[i] = true
		w.vorrat[i] = true
		zaehle("verdient_" .. l.id)
		if k.spieler then Effekt:FireClient(k.spieler, "tdm_lohn", { nr = i }) end
	end
end
-- Schaden durch Lohn: Der Abschuss zählt fürs Team und für seine Abschüsse, aber nicht für die Serie
local function lohnSchaden(k: any, z: any, betrag: number, quelle: Vector3)
	local serie = k.serie
	k.serie = -1
	imLohn = true
	local ok, f = pcall(Kampf.schaden, z, betrag, k, false, z.wurzel.Position, { quelle = quelle })
	imLohn = false
	k.serie = serie
	if not ok then error(f, 0) end
end
local function fliegerZahl(team: number): number
	local n = 0
	for _, d in S.flieger do if d.team == team then n += 1 end end
	return n
end
local function fliegerWeg(d: any, kaputt: boolean)
	local i = table.find(S.flieger, d)
	if i then table.remove(S.flieger, i) end
	Effekt:FireAllClients("tdm_flieger", { pos = d.teil.Position, kaputt = kaputt, art = d.art })
	weg(d.teil)
end
local function decke(p: Vector3, hoch: number): number
	local r = workspace:Raycast(p, Vector3.new(0, hoch + 1.5, 0), Karten.strahlKarte())
	return if r then math.max(2.6, r.Position.Y - p.Y - 1.6) else hoch
end
local function flieger(dt: number)
	local jetzt = os.clock()
	for i = #S.flieger, 1, -1 do
		local d = S.flieger[i]
		if not d then continue end
		local k = d.k
		if jetzt >= d.bis or not table.find(Kampf.liste, k) then
			fliegerWeg(d, false)
			continue
		end
		if lebt(k) then d.anker = d.anker:Lerp(k.wurzel.Position, math.min(1, dt * (if d.art == "drohne" then 0.9 else 5))) end
		local hier: Vector3 = d.teil.Position
		local soll: Vector3
		if d.art == "drohne" then
			d.winkel += dt * 0.9
			d.hoch += (decke(d.anker, T.DROHNE.HOCH) - d.hoch) * math.min(1, dt * 3)
			soll = d.anker + Vector3.new(math.cos(d.winkel) * T.DROHNE.KREIS, d.hoch, math.sin(d.winkel) * T.DROHNE.KREIS)
			if jetzt >= d.ab then
				d.ab = jetzt + 0.3
				local figuren, wer = gegnerNah(d.team, d.anker, T.DROHNE.WEIT)
				sehen(d.team, wer, 0.6)
				for _, q in Kampf.liste do
					if q.team == d.team and q.spieler then zeigen(q.spieler, figuren, 0.6, "drohne") end
				end
			end
		else
			local blick = if lebt(k) then k.wurzel.CFrame.LookVector else Vector3.new(0, 0, -1)
			local quer = Vector3.new(-blick.Z, 0, blick.X)
			soll = d.anker + quer * 2.3 - Vector3.new(blick.X, 0, blick.Z) * 0.8 + Vector3.new(0, decke(d.anker, 3.4), 0)
			if jetzt >= d.ab and lebt(k) then
				local best, bd = nil, T.WAECHTER.WEIT
				for _, z in Kampf.liste do
					if lebt(z) and Kampf.feind(k, z) and jetzt >= z.schutzBis then
						local w = (z.wurzel.Position - hier).Magnitude
						if w < bd and Kampf.sicht(hier, z.wurzel.Position + Vector3.new(0, 0.5, 0)) then best, bd = z, w end
					end
				end
				d.ab = jetzt + (if best then T.WAECHTER.TAKT else 0.2)
				if best then
					local wo = best.wurzel.Position + Vector3.new(0, 0.3, 0)
					Effekt:FireAllClients("tdm_schuss", { id = d.teil:GetAttribute("Id"), von = hier, nach = wo, team = d.team })
					zaehle("waechterSchuss")
					lohnSchaden(k, best, T.WAECHTER.DMG, hier)
					if not Kampf.laeuft then return end
				end
			end
		end
		d.teil.CFrame = CFrame.new(soll)
	end
end
-- Halbe Größe des Treffkastens = halbe Größe des Bildes (T.DROHNE.HALB): getroffen wird, was man sieht
local function fliegerStart(k: any, art: string)
	local z = if art == "drohne" then T.DROHNE else T.WAECHTER
	local p: Vector3 = k.wurzel.Position
	local teil = ding(art, p + Vector3.new(0, 3, 0), Vector3.new(z.HALB * 2, 1.1, z.HALB * 2), { Team = k.team, Nr = k.id, U = k.spieler and k.spieler.UserId or 0, Sek = z.SEK }, true)
	table.insert(S.flieger, { art = art, k = k, team = k.team, hp = z.HP, bis = os.clock() + z.SEK, teil = teil, anker = p, winkel = math.random() * 6.28, hoch = 3, ab = os.clock() + 0.6 })
end
local function nahAmStart(pos: Vector3): boolean
	local jetzt = os.clock()
	for i = #S.starts, 1, -1 do
		if jetzt - S.starts[i].t > 10 then table.remove(S.starts, i) elseif flach(S.starts[i].pos, pos) < T.SCHILD.START_WEG then return true end
	end
	return false
end
-- Freier Himmel: Der Strahl kommt von oben
local function himmel(p: Vector3): boolean
	return workspace:Raycast(p + Vector3.new(0, 0.5, 0), Vector3.new(0, T.ORBITAL.DACH, 0), Karten.strahlKarte()) == nil
end
-- Wohin der Spieler schaut – aber nie weiter, als der Server ihn selbst sehen lässt
local function zielpunkt(k: any, wunsch: any): Vector3?
	local auge = k.wurzel.Position + Vector3.new(0, 1.45, 0)
	local nach: Vector3
	if typeof(wunsch) == "Vector3" then
		local v: Vector3 = wunsch
		if v ~= v or v.Magnitude > 5000 then return nil end
		nach = v + Vector3.new(0, 0.6, 0)
	else
		nach = auge + k.wurzel.CFrame.LookVector * 40
	end
	local hin = nach - auge
	if hin.Magnitude < 0.5 then return nil end
	if hin.Magnitude > T.ORBITAL.WEIT then hin = hin.Unit * T.ORBITAL.WEIT end
	local r = workspace:Raycast(auge, hin, Karten.strahlKarte())
	local wo = if r then r.Position - hin.Unit * 0.6 else auge + hin
	return boden(wo)
end
-- Benutzen; Rückgabe: Grund, warum es nicht geht (nil = benutzt)
local function benutzen(k: any, i: number, wo: any): string?
	local w = von(k)
	if not w.vorrat[i] then return "leer" end
	if not lebt(k) then return "tot" end
	local id = T.LOHN[i].id
	local p: Vector3 = k.wurzel.Position
	local jetzt = os.clock()
	if id == "drohne" or id == "waechter" then
		if fliegerZahl(k.team) >= T.FLIEGER_MAX then return "Zwei Drohnen deines Teams sind schon in der Luft" end
		fliegerStart(k, id)
	elseif id == "schild" then
		if nahAmStart(p) then return "Zu nah an einem Startplatz" end
		local g = boden(p)
		local teil = ding("schild", g, Vector3.new(1, 1, 1), { Team = k.team, Sek = T.SCHILD.SEK, Anteil = 1 })
		table.insert(S.schilde, { k = k, team = k.team, pos = g, hp = T.SCHILD.HP, bis = jetzt + T.SCHILD.SEK, teil = teil })
	else
		if jetzt < S.orbitalAb[k.team + 1] then return "Der Satellit lädt noch" end
		local g = zielpunkt(k, wo)
		if not g then return "leer" end
		if not himmel(g) then return "Kein freier Himmel an dieser Stelle" end
		S.orbitalAb[k.team + 1] = jetzt + T.ORBITAL.PAUSE
		local teil = ding("orbital", g, Vector3.new(1, 1, 1), { Team = k.team, Sek = T.ORBITAL.WARN, U = k.spieler and k.spieler.UserId or 0 })
		table.insert(S.orbital, { k = k, team = k.team, pos = g, ab = jetzt, bis = jetzt + T.ORBITAL.WARN, teil = teil })
	end
	w.vorrat[i] = false
	zaehle("benutzt_" .. id)
	return nil
end
M.benutzen = benutzen
local function schilde()
	local jetzt = os.clock()
	for i = #S.schilde, 1, -1 do
		local s = S.schilde[i]
		if jetzt >= s.bis or s.hp <= 0 then
			table.remove(S.schilde, i)
			Effekt:FireAllClients("tdm_schildAus", { pos = s.pos, kaputt = s.hp <= 0, team = s.team })
			weg(s.teil)
		end
	end
end
local function orbital()
	local jetzt = os.clock()
	for i = #S.orbital, 1, -1 do
		local o = S.orbital[i]
		if jetzt < o.bis then continue end
		table.remove(S.orbital, i)
		weg(o.teil)
		Effekt:FireAllClients("tdm_einschlag", { pos = o.pos })
		if not table.find(Kampf.liste, o.k) then continue end
		knallOrt, knallZeit = o.pos + Vector3.new(0, 30, 0), jetzt
		for _, z in table.clone(Kampf.liste) do
			if not lebt(z) or not Kampf.feind(o.k, z) then continue end
			local p: Vector3 = z.wurzel.Position
			local d = flach(p, o.pos)
			local dmg = T.orbital(d)
			-- Mauern schützen: Er trifft, wen die Mitte des Einschlags sieht (oder wer unter freiem Himmel steht)
			if dmg > 0 and math.abs(p.Y - o.pos.Y) < 12 and (Kampf.sicht(o.pos + Vector3.new(0, 1.5, 0), p) or himmel(p)) then
				zaehle("orbitalTreffer")
				lohnSchaden(o.k, z, dmg, o.pos)
				if not Kampf.laeuft then return end
			end
		end
	end
end

-- Wie er aussieht: für den Steckbrief und die Karte am Ende
local function aussehen(k: any): any
	return { farbe = k.farbe, arm = k.arm, akzent = Kampf.akzent(k), hut = k.hut, skin = k.skin, wi = k.wi }
end

-- ---------- Kopfgeld ----------
local function gesuchtAus(g: any)
	local i = table.find(S.gesucht, g)
	if i then table.remove(S.gesucht, i) end
	if g.k.figur then g.k.figur:SetAttribute("TdmGesucht", nil) end
end
local function gesucht()
	if not Regelwerk.neu("gesucht") then return end
	local jetzt = os.clock()
	if jetzt >= S.gesuchtAb then
		S.gesuchtAb += T.GESUCHT.TAKT
		local beste: { any } = {}
		for t = 0, 1 do
			local best: any = nil
			for _, k in Kampf.liste do
				if k.team == t and k.k >= T.GESUCHT.MINDEST and (not best or k.k > best.k or (k.k == best.k and k.t < best.t)) then best = k end
			end
			if best then table.insert(beste, best) end
		end
		if #beste == 2 and not S.gold and #S.gesucht == 0 then
			for _, k in beste do
				table.insert(S.gesucht, { k = k, bis = jetzt + T.GESUCHT.SEK, ab = jetzt + 1 })
				if k.figur then k.figur:SetAttribute("TdmGesucht", true) end
				zaehle("gesucht")
				Effekt:FireAllClients("tdm_gesucht", { was = "neu", name = k.name, id = k.id, u = k.spieler and k.spieler.UserId, team = k.team, bild = aussehen(k), sek = T.GESUCHT.SEK })
			end
			M.welt.senden()
		end
	end
	for _, g in table.clone(S.gesucht) do
		local k = g.k
		if jetzt >= g.bis then
			gesuchtAus(g)
			zaehle("ueberlebt")
			if k.lebt then
				-- überstanden: zählt wie ein Abschuss für seine Serie
				k.serie += 1
				verdient(k)
			end
			Effekt:FireAllClients("tdm_gesucht", { was = "ueberlebt", name = k.name, u = k.spieler and k.spieler.UserId, team = k.team })
		elseif jetzt >= g.ab and lebt(k) then
			g.ab = jetzt + T.GESUCHT.ZEIGEN
			sehen(1 - k.team, { k }, T.GESUCHT.ZEIGE_SEK + 1)
			for _, q in Kampf.liste do
				if q.team ~= k.team then zeigen(q.spieler, { k.figur }, T.GESUCHT.ZEIGE_SEK, "gesucht") end
			end
		end
	end
end

-- ---------- Aufholhilfe und Schlussphase ----------
local function lage()
	local a, b = stand2()
	local hinten = if a < b then 0 else 1
	local ab = math.abs(a - b)
	if S.hilfe == nil then
		if ab >= T.HILFE.AB and not S.gold and Regelwerk.neu("hilfe") then
			S.hilfe = hinten
			zaehle("hilfe")
			Effekt:FireAllClients("tdm_hilfe", { team = hinten, an = true })
			M.welt.senden()
		end
	elseif ab < T.HILFE.BIS or hinten ~= S.hilfe then
		Effekt:FireAllClients("tdm_hilfe", { team = S.hilfe, an = false })
		S.hilfe = nil
	end
	if not S.schluss and Regelwerk.neu("schluss") and (M.welt.Z.bis - os.clock() <= T.SCHLUSS.SEK or math.max(a, b) >= T.schlussAb(ziel())) then
		S.schluss = true
		zaehle("schluss")
		if S.zoneBald then
			zoneZustand(S.zoneBald, "aus")
			S.zoneBald = nil
		end
		Effekt:FireAllClients("tdm_schluss", { gold = false })
		if #S.zonen > 0 then zoneAuf(math.ceil(#S.zonen / 2), math.huge, math.huge) else M.welt.senden() end
	end
end
-- Gleichstand am Ende der Zeit: einmal 60 s, der nächste Punkt gewinnt
function M.nachspiel(): number?
	if not S or S.gold or not Regelwerk.neu("schluss") then return nil end
	local a, b = stand2()
	if a ~= b then return nil end
	S.gold = true
	zaehle("gold")
	Effekt:FireAllClients("tdm_schluss", { gold = true })
	return T.SCHLUSS.GOLD
end
function M.wiederSek(opfer: any): number?
	return if S and S.hilfe ~= nil and opfer.team == S.hilfe then T.HILFE.WIEDER else nil
end

-- ---------- Bots ----------
-- Warnfläche: hinaus, auch mitten im Gefecht (er schießt dabei weiter). Wer langsam denkt, merkt es später.
local function ausweichen(k: any): boolean
	local jetzt = os.clock()
	local hier: Vector3 = k.wurzel.Position
	for _, o in S.orbital do
		if o.team == k.team or flach(hier, o.pos) > T.ORBITAL.R + 1.5 then continue end
		local st = Kampf.botWerte(k, nil)
		if jetzt - o.ab < 0.25 + (st.react or 0.3) then continue end
		local w = von(k)
		if w.fluchtVor ~= o then
			w.fluchtVor = o
			local v = Vector3.new(hier.X - o.pos.X, 0, hier.Z - o.pos.Z)
			local grund = if v.Magnitude > 0.2 then math.atan2(v.Z, v.X) else math.random() * 6.28
			local best, bd = nil, math.huge
			for i = 0, 11 do
				local a = grund + (if i % 2 == 0 then 1 else -1) * math.ceil(i / 2) * math.pi / 6
				local p = Vector3.new(o.pos.X + math.cos(a) * (T.ORBITAL.R + 2.5), hier.Y, o.pos.Z + math.sin(a) * (T.ORBITAL.R + 2.5))
				local d = flach(hier, p)
				if d < bd and Karten.erreichbar(p.X, p.Z) and Karten.geradeFrei(hier, p) then best, bd = p, d end
			end
			w.flucht = best or Vector3.new(o.pos.X + math.cos(grund) * (T.ORBITAL.R + 2.5), hier.Y, o.pos.Z + math.sin(grund) * (T.ORBITAL.R + 2.5))
			zaehle("ausgewichen")
		end
		local ki = k.ki
		ki.deck, ki.deckNr, ki.deckAb, ki.rueckBis = w.flucht, nil, jetzt + 0.5, jetzt + 0.35
		return true
	end
	return false
end
local function botLohn(k: any)
	local w = von(k)
	local jetzt = os.clock()
	if jetzt < (w.botAb or 0) then return end
	w.botAb = jetzt + 0.5 + math.random() * 0.5
	local v = w.vorrat
	if v[1] and fliegerZahl(k.team) < T.FLIEGER_MAX then benutzen(k, 1, nil) end
	if v[4] and fliegerZahl(k.team) < T.FLIEGER_MAX then benutzen(k, 4, nil) end
	if v[2] and k.hp < k.maxHp * 0.6 and k.ki.ziel and k.ki.ziel.lebt then benutzen(k, 2, nil) end
	if v[3] and jetzt >= S.orbitalAb[k.team + 1] then
		-- zwei Gegner dicht beisammen, niemand vom eigenen Team in der Fläche, und er sieht wenigstens einen
		local auge = k.wurzel.Position + Vector3.new(0, 1.45, 0)
		for _, a in Kampf.liste do
			if not (lebt(a) and Kampf.feind(k, a) and flach(a.wurzel.Position, k.wurzel.Position) < T.ORBITAL.WEIT - 10 and Kampf.sicht(auge, a.wurzel.Position)) then continue end
			for _, b in Kampf.liste do
				if a == b or not lebt(b) or not Kampf.feind(k, b) or flach(a.wurzel.Position, b.wurzel.Position) > T.ORBITAL.R + 3 then continue end
				local mitte = (a.wurzel.Position + b.wurzel.Position) / 2
				local frei = flach(k.wurzel.Position, mitte) > T.ORBITAL.R + 1
				for _, q in Kampf.liste do
					if q.team == k.team and lebt(q) and flach(q.wurzel.Position, mitte) < T.ORBITAL.R + 1 then frei = false end
				end
				if frei and benutzen(k, 3, boden(mitte)) == nil then return end
			end
		end
		-- lange nichts gefunden: dann auf einen einzelnen, der steht
		w.orbitalSeit = w.orbitalSeit or jetzt
		if jetzt - w.orbitalSeit > 15 and k.ki.ziel and lebt(k.ki.ziel) and flach(k.ki.ziel.wurzel.Position, k.wurzel.Position) > T.ORBITAL.R + 2 then
			if benutzen(k, 3, k.ki.ziel.wurzel.Position) == nil then w.orbitalSeit = nil end
		end
	else
		w.orbitalSeit = nil
	end
end
-- Wer läuft zur Zone? Die zwei (in der Schlussphase drei) Bots des Teams, die am nächsten sind; alle 2 s neu bestimmt, wer schon geht, bleibt dabei
local function zonenlaeufer()
	local jetzt = os.clock()
	local wo = if S.zone then S.zone.pos elseif S.zoneBald then S.zonen[S.zoneBald].pos else nil
	if not wo then
		S.laeufer = {}
		return
	end
	if jetzt < S.laeuferAb then return end
	S.laeuferAb = jetzt + 2
	local neu: { [any]: Vector3 } = {}
	for t = 0, 1 do
		local l: { { k: any, d: number } } = {}
		for _, k in Kampf.liste do
			if k.bot and k.team == t and lebt(k) then table.insert(l, { k = k, d = flach(k.wurzel.Position, wo) - (if S.laeufer[k] then 25 else 0) }) end
		end
		table.sort(l, function(a: any, b: any): boolean return if a.d == b.d then a.k.id < b.k.id else a.d < b.d end)
		for i = 1, math.min(#l, if S.schluss then 3 else 2) do
			local k = l[i].k
			local alt = S.laeufer[k]
			if alt and flach(alt, wo) < T.ZONE.R then
				neu[k] = alt
				continue
			end
			local p = wo
			for _ = 1, 12 do
				local w, r = math.random() * 6.28, 2.6 + math.random() * (T.ZONE.R - 4)
				local q = wo + Vector3.new(math.cos(w) * r, 0, math.sin(w) * r)
				if Karten.frei(q.X, q.Z, 2) then
					p = q
					break
				end
			end
			neu[k] = p
		end
	end
	S.laeufer = neu
end
function M.botPlan(k: any): any
	if not S or not lebt(k) then return nil end
	local jetzt = os.clock()
	local hier: Vector3 = k.wurzel.Position
	local w = von(k)
	if ausweichen(k) then return { wp = w.flucht, eilig = true } end
	-- leer geschossen? Heilung zuerst
	if k.hp < k.maxHp * 0.5 then
		for _, v in S.verst do
			if T.VERST[v.sorte].id == "reparatur" and v.bereit and flach(hier, v.pos) < 45 then return { wp = v.pos, eilig = true } end
		end
	end
	-- fremde Drohne in Sicht: herunterholen
	for _, d in S.flieger do
		if d.team ~= k.team then
			local ab = (d.teil.Position - hier).Magnitude
			if ab < math.min(45, k.werte.reichweite) and k.werte.ex <= 0 and Kampf.sicht(hier + Vector3.new(0, 1.45, 0), d.teil.Position) then
				return { ziel = { wurzel = d.teil, lebt = true }, abstand = ab }
			end
		end
	end
	-- Marke in der Nähe (wer zur Zone unterwegs ist, bückt sich nur nach denen am Weg)
	local z = S.laeufer[k]
	local unterwegs = z ~= nil and flach(hier, z) > T.ZONE.R - 1
	local best, bd = nil, if unterwegs then 5 else 15
	for _, m in S.marken do
		local d = flach(hier, m.pos)
		if d < bd and m.bis - jetzt > d / 16 and math.abs(m.pos.Y - hier.Y) < 5 and Karten.erreichbar(m.pos.X, m.pos.Z) then best, bd = m, d end
	end
	if best then return { wp = best.pos } end
	-- Verstärker im Vorbeigehen
	for _, v in S.verst do
		if v.bereit and flach(hier, v.pos) < (if unterwegs then 5 else 12) and (T.VERST[v.sorte].id ~= "reparatur" or k.hp < k.maxHp * 0.9) then return { wp = v.pos } end
	end
	if z then return { wp = z, eilig = unterwegs } end
	-- einer je Team jagt den Gesuchten
	for _, g in S.gesucht do
		if g.k.team ~= k.team and lebt(g.k) then
			if not g.jaeger or not g.jaeger.lebt or not table.find(Kampf.liste, g.jaeger) then g.jaeger = k end
			if g.jaeger == k then
				if jetzt >= (g.ortAb or 0) then g.ort, g.ortAb = g.k.wurzel.Position, jetzt + T.GESUCHT.ZEIGEN end
				if g.ort and flach(hier, g.ort) > 6 then return { wp = g.ort } end
			end
		end
	end
	-- was die eigene Drohne (oder der Späher) gerade zeigt
	local nah, nd = nil, 60
	for q, bis in S.gesehen[k.team + 1] do
		if jetzt < bis and lebt(q) then
			local d = flach(hier, q.wurzel.Position)
			if d < nd and d > 6 then nah, nd = q, d end
		elseif jetzt >= bis then
			S.gesehen[k.team + 1][q] = nil
		end
	end
	return if nah then { wp = nah.wurzel.Position } else nil
end

-- ---------- Haken ----------
function M.start(welt: any)
	M.welt = welt
end
function M.weg()
	for _, x in masten do
		Karten.freigeben(x.sperre)
		weg(x.teil)
	end
	masten = {}
	weg(ordner)
	ordner = nil
	if S then
		S = nil
		for _, k in Kampf.liste do
			if k.tempoMehr then
				k.tempoMehr = nil
				Kampf.tempo(k)
			end
			if k.figur then
				k.figur:SetAttribute("TdmPanzer", nil)
				k.figur:SetAttribute("TdmGesucht", nil)
			end
		end
	end
	werte, gemerkt = {}, {}
	imLohn, knallOrt = false, nil
end
function M.beginn()
	M.weg()
	local jetzt = os.clock()
	M.zahlen = {}
	S = { nr = 0, ab = jetzt, punkte = { 0, 0 }, zonenpunkte = { 0, 0 }, akku = { 0, 0 }, schwungBis = { 0, 0 }, marken = {}, verst = {}, zonen = {}, zone = nil, zoneBald = nil, zoneVor = 0, zoneAb = jetzt + T.ZONE.AB, laeufer = {}, laeuferAb = 0,
		flieger = {}, schilde = {}, orbital = {}, orbitalAb = { 0, 0 }, starts = {}, gesucht = {}, gesuchtAb = jetzt + T.GESUCHT.AB, gesehen = { {}, {} }, hilfe = nil, schluss = false, gold = false, lageAb = 0 }
	local o = Instance.new("Folder")
	o.Name = "TdmDinge"
	o.Parent = workspace
	ordner = o
	local zonen, verst = plaetze()
	if not Regelwerk.neu("zone") then zonen = {} end
	if not Regelwerk.neu("verst") then verst = {} end
	for i, p in zonen do
		local g = boden(p)
		-- Der Mast ist fest wie jede Mauer: Man kann dahinter Deckung suchen, Bots laufen um ihn herum
		local m = Instance.new("Part")
		m.Name = "TdmMast"
		m.Anchored = true
		m.Size = Vector3.new(T.ZONE.BREIT, T.ZONE.HOCH, T.ZONE.BREIT)
		m.Position = g + Vector3.new(0, T.ZONE.HOCH / 2, 0)
		m.Color = Color3.fromRGB(54, 60, 74)
		m.Material = Enum.Material.Metal
		m.TopSurface, m.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		m.Parent = Karten.ordner
		local b = T.ZONE.BREIT / 2
		table.insert(masten, { teil = m, sperre = Karten.sperren(p.X - b, p.X + b, p.Z - b, p.Z + b) })
		table.insert(S.zonen, { pos = g, teil = ding("zone", g, Vector3.new(1, 1, 1), { Nr = i, Zustand = "aus", Halter = -1, Anteil = 0 }) })
	end
	local ab = math.random(#T.VERST)
	for i, p in verst do
		local g = boden(p)
		local v = { pos = g, sorte = (ab + i - 2) % #T.VERST + 1, bereit = false, ab = jetzt + 10, teil = ding("verst", g, Vector3.new(1, 1, 1), { Pause = 10 }) }
		table.insert(S.verst, v)
		verstZeigen(v)
	end
end
function M.dazu(k: any)
	if not S then return end
	local u = k.spieler and k.spieler.UserId
	if u and gemerkt[u] then
		-- war kurz in der Lobby: Vorrat und Leistung sind noch da
		werte[k] = gemerkt[u]
		gemerkt[u] = nil
	end
	von(k)
end
function M.geht(k: any)
	if not S then return end
	for _, g in table.clone(S.gesucht) do if g.k == k then gesuchtAus(g) end end
	for i = #S.flieger, 1, -1 do if S.flieger[i].k == k then fliegerWeg(S.flieger[i], false) end end
	local w = werte[k]
	werte[k] = nil
	S.laeufer[k] = nil
	S.gesehen[1][k], S.gesehen[2][k] = nil, nil
	if w and k.spieler then
		w.treffer, w.bekommen, w.panzer, w.tempoBis, w.spaeherBis = {}, {}, 0, 0, 0
		w.flucht, w.fluchtVor = nil, nil
		gemerkt[k.spieler.UserId] = w
	end
end
function M.aufgestellt(k: any)
	if not S then return end
	table.insert(S.starts, { pos = k.wurzel.Position, t = os.clock() })
	k.tempoMehr = nil
	k.tempoF = nil -- neue Figur: Die Angabe steht noch nicht an ihr
	tempoNeu(k)
	Kampf.tempo(k)
	for _, g in S.gesucht do if g.k == k then k.figur:SetAttribute("TdmGesucht", true) end end
end
function M.treffer(z: any, betrag: number, schuetze: any, _kopf: boolean, opt: any): number?
	if not S or not lebt(z) then return nil end
	local jetzt = os.clock()
	if schuetze and schuetze ~= z and schuetze.wurzel then
		-- Kuppel: Kommt der Schuss von außen durch sie hindurch? Bei einer Explosion zählt, wo sie losging
		for _, s in S.schilde do
			if s.team ~= z.team or s.hp <= 0 then continue end
			local ab: any = if typeof(opt.quelle) == "Vector3" then opt.quelle elseif not opt.fx and knallOrt and jetzt - knallZeit < 0.05 then knallOrt else schuetze.wurzel.Position + Vector3.new(0, 1.2, 0)
			if imLohn and knallOrt and jetzt - knallZeit < 0.05 then ab = knallOrt end -- Orbitalschlag: von oben
			local zu, wo = T.kuppel(s.pos, T.SCHILD.R, ab, z.wurzel.Position)
			if zu then
				local haelt = math.min(betrag, s.hp)
				s.hp -= haelt
				betrag -= haelt
				von(s.k).schutz += haelt
				zaehle("schildSchaden", haelt)
				s.teil:SetAttribute("Anteil", math.max(0, s.hp / T.SCHILD.HP))
				if jetzt >= (s.zeigAb or 0) then
					s.zeigAb = jetzt + 0.08
					Effekt:FireAllClients("tdm_schildTreffer", { pos = wo, mitte = s.pos, team = s.team })
				end
				if betrag <= 0 then return 0 end
			end
		end
	end
	local w = von(z)
	if w.panzer > 0 and jetzt < w.panzerBis and schuetze ~= z then
		local haelt = math.min(betrag, w.panzer)
		w.panzer -= haelt
		betrag -= haelt
		zaehle("panzerSchaden", haelt)
		if z.figur then (z.figur :: Instance):SetAttribute("TdmPanzer", if w.panzer > 0 then w.panzer else nil) end
		Effekt:FireAllClients("tdm_panzer", { figur = z.figur, leer = w.panzer <= 0, u = z.spieler and z.spieler.UserId, rest = w.panzer })
	end
	if schuetze and schuetze ~= z and betrag > 0 then w.treffer[schuetze] = jetzt end
	return betrag
end
function M.knall(pos: Vector3, radius: number, schaden: number, wer: any)
	if not S then return end
	knallOrt, knallZeit = pos, os.clock()
	-- auch eine Drohne in der Explosion bekommt etwas ab
	for _, d in table.clone(S.flieger) do
		if wer and wer.team ~= d.team and (d.teil.Position - pos).Magnitude <= radius then M.teil(wer, d.teil, pos, schaden * 0.6) end
	end
end
function M.teil(k: any, teil0: any, pos: Vector3, betrag: number): boolean?
	if not S or typeof(teil0) ~= "Instance" or not ordner or teil0.Parent ~= ordner then return nil end
	local teil: BasePart = teil0
	for _, d in table.clone(S.flieger) do
		if d.teil ~= teil then continue end
		-- Der Spieler meldet nur, was er traf. Der Server glaubt es, wenn die Kugel wirklich in ihrer Nähe war
		if d.team == k.team or (pos - teil.Position).Magnitude > 6 then return true end
		d.hp -= betrag
		if k.spieler then Effekt:FireClient(k.spieler, "treffer", { dmg = betrag, kopf = false, krit = false, tot = d.hp <= 0, pos = teil.Position }) end
		teil:SetAttribute("Leben", math.max(0, d.hp))
		if d.hp <= 0 then
			zaehle("abgeschossen")
			fliegerWeg(d, true)
		end
		return true
	end
	return true
end
function M.tot(opfer: any, taeter: any, _kopf: boolean, _direkt: boolean)
	if not S then return end
	local jetzt = os.clock()
	local w = von(opfer)
	w.bekommen = {}
	w.panzer, w.tempoBis, w.spaeherBis = 0, 0, 0
	local gegner = taeter and taeter ~= opfer and taeter.team ~= opfer.team
	for h, wann in w.treffer do
		if h ~= taeter and h.team ~= opfer.team and jetzt - wann < 6 and werte[h] then werte[h].vorlagen += 1 end
	end
	w.treffer = {}
	markeHin(opfer)
	if gegner and taeter.lebt and not imLohn then verdient(taeter) end
	if imLohn and gegner then zaehle("lohnAbschuss") end
	for _, g in table.clone(S.gesucht) do
		if g.k ~= opfer then continue end
		gesuchtAus(g)
		if gegner then
			von(taeter).gesucht += 1
			zaehle("gefasst")
			Effekt:FireAllClients("tdm_gesucht", { was = "gefasst", name = taeter.name, u = taeter.spieler and taeter.spieler.UserId, team = taeter.team })
			punkt(taeter.team, T.GESUCHT.PUNKTE)
		else
			Effekt:FireAllClients("tdm_gesucht", { was = "weg", name = opfer.name, team = opfer.team })
		end
	end
	if gegner and S.gold == true then entschieden() end
end
function M.schritt(dt: number)
	if not S or not ordner then return end
	local jetzt = os.clock()
	marken()
	verstaerker()
	zone(dt)
	if not Kampf.laeuft then return end
	schilde()
	orbital()
	if not Kampf.laeuft then return end
	flieger(dt)
	if not Kampf.laeuft then return end
	gesucht()
	zonenlaeufer()
	if jetzt >= S.lageAb then
		S.lageAb = jetzt + 0.5
		lage()
	end
	for _, k in Kampf.liste do
		if k.bot and lebt(k) then
			ausweichen(k)
			botLohn(k)
		end
	end
end
function M.aktion(k: any, was: string, wert: any)
	if not S or was ~= "lohn" or type(wert) ~= "table" then return end
	local i = wert.nr
	if type(i) ~= "number" or i ~= i or i % 1 ~= 0 or not T.LOHN[i] then return end
	Kampf.aktiv(k.spieler)
	local grund = benutzen(k, i, wert.ort)
	if grund == nil then
		Effekt:FireClient(k.spieler, "tdm_benutzt", { nr = i })
	elseif grund ~= "leer" and grund ~= "tot" then
		M.welt.melden(grund, false, k.spieler)
	end
end
function M.stand(k: any, _sp: any): any
	if not S then return nil end
	local jetzt = os.clock()
	local s: any = { tdm = true, akku = S.akku, hilfe = S.hilfe, schluss = S.schluss, gold = S.gold ~= false, aus = Regelwerk.neuAus(),
		zone = if S.zone then { nr = S.zone.nr, rest = if S.zone.bis == math.huge then nil else math.max(0, math.ceil(S.zone.bis - jetzt)), pos = S.zone.pos } elseif S.zoneBald then { nr = S.zoneBald, bald = math.max(0, math.ceil(S.zoneAb - jetzt)), pos = S.zonen[S.zoneBald].pos } else nil }
	if #S.gesucht > 0 then
		s.gesucht = {}
		for _, g in S.gesucht do table.insert(s.gesucht, { name = g.k.name, team = g.k.team, u = g.k.spieler and g.k.spieler.UserId, rest = math.max(0, math.ceil(g.bis - jetzt)) }) end
	end
	local w = k and werte[k]
	if w then
		s.team = k.team
		s.vorrat = table.clone(w.vorrat)
		s.serie = math.max(0, k.serie)
		local noch, naechster = T.bisLohn(s.serie, frueh(k))
		s.noch, s.naechster = noch, naechster
		s.satellit = math.max(0, math.ceil(S.orbitalAb[k.team + 1] - jetzt))
		s.panzer = if w.panzer > 0 then math.ceil(w.panzer) else nil
	end
	return s
end
-- Spieler des Matches: nur Ehre, keine Coins. Bots können es werden und heißen dann auch Bot
function M.held(): any
	local l = {}
	for _, k in Kampf.liste do
		local w = von(k)
		table.insert(l, { id = k.id, k0 = k, k = k.k, t = k.t, vorlagen = w.vorlagen, zone = w.zone, marken = w.marken, gesucht = w.gesucht, schutz = w.schutz })
	end
	local best, titel = T.bester(l)
	if not best then return nil end
	local function wer(x: any): any
		local k = x.k0
		return { name = k.name, u = k.spieler and k.spieler.UserId, bot = k.spieler == nil, team = k.team }
	end
	local e = wer(best)
	e.wert, e.k, e.t, e.vorlagen, e.zone, e.marken, e.schutz = T.wert(best), best.k, best.t, best.vorlagen, math.floor(best.zone), best.marken, math.floor(best.schutz)
	e.bild = aussehen(best.k0)
	e.titel = {}
	for _, t in titel do
		local x = wer(t.wer)
		x.titel, x.zahl = t.titel, t.zahl
		table.insert(e.titel, x)
	end
	return e
end
function M.ende()
	if not S then return end
	local e = M.held()
	if e then Effekt:FireAllClients("tdm_held", e) end
	if S.gold == true then S.gold = "aus" end
	-- nichts läuft in die Siegerehrung hinein
	zoneZu()
	for _, d in table.clone(S.flieger) do fliegerWeg(d, false) end
	for _, liste in { S.schilde, S.orbital, S.marken } do
		for _, x in liste do weg(x.teil) end
		table.clear(liste)
	end
	for _, g in table.clone(S.gesucht) do gesuchtAus(g) end
	for k, w in werte do
		w.tempoBis, w.panzer, w.spaeherBis = 0, 0, 0
		k.tempoMehr = nil
		Kampf.tempo(k)
		if k.figur then k.figur:SetAttribute("TdmPanzer", nil) end
	end
	S.schwungBis = { 0, 0 }
end
M.lage = function(): any return S end -- für die Prüfungen
M.werteVon = von

return M
