--!strict
-- Raketenkrieg, alles über den Grundablauf hinaus: Wetter, Versorgungskiste, Funkturm-Vorteile, Bohrer/Nebel/Zwilling, Störsender und Fangnetz,
-- Stufen der Basis, Kommando (F), Notstrom für den, der hinten liegt, und die Überstunde. Zahlen: shared/RkZusatz.luau.
-- Welche Funktionen gerufen werden, steht oben in Zusatz.luau; dazu fragt Raketen.luau hier nach rkSicht, rkTreff, rkFlug, rkNetz, rkPreis, rkGestartet, rkGekauft.
-- Zwei Regeln für alles hier: Vor jedem Schaden in einer Fläche steht ein Warnkreis, den man gehend verlassen kann, und jedes Ereignis trifft beide Teams gleich.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local RD: any = require(RS.Shared.RaketenDaten)
local X = require(RS.Shared.RkZusatz)
local Wa = require(RS.Shared.RkWaren)
local F = require(RS.Shared.RkFeld)
local A = require(RS.Shared.RkAlle)
local RkWege = require(script.Parent.RkWege)
local Netz = require(RS.Shared.Netz)
local Karten = require(script.Parent.Karten)
local Kampf: any = require(script.Parent.Kampf)
local Raketen: any = require(script.Parent.Raketen)
local RkKauf: any = require(script.Parent.RkKauf)
local Regelwerk: any = require(script.Parent.Rundenregeln)

local M = {}
M.welt = nil :: any -- was Main bereitstellt: Z, senden, melden, menschen, teamPunkte, hinstellen
M.zaehler = {} :: { [string]: number } -- wie oft was vorkam (für Prüfungen und Messungen)

local Effekt = Netz.holen("Effekt")
local Meldung = Netz.holen("Meldung")
local WZ = Raketen.werkzeug
local flach = WZ.flach :: (Vector3, Vector3) -> number
local E: number = WZ.E
local HAELFTE = RD.KERNBREITE * E / 2
local SICHT = 160 -- so weit sehen Bots sonst (Kampf.sichtWeit)

type Seite = { aus: number, stufe: number, netz: any, netzAb: number, strom: boolean, sehen: number }
type Zustand = {
	plan: { { ab: number, art: string } }, angesagt: boolean, jetzt: any, kisteAb: number, kiste: any, seiten: { Seite }, felder: { any }, nebel: { any },
	kreise: { any }, funkAb: number, denkAb: number, ueberWar: boolean, vergleichAb: number,
}
local z: Zustand? = nil

local function zaehle(was: string)
	M.zaehler[was] = (M.zaehler[was] or 0) + 1
end
local function anAlle(art: string, e: any)
	Effekt:FireAllClients(art, e)
end
local function anTeam(team: number?, art: string, e: any)
	for _, k in Kampf.liste do
		if k.spieler and (team == nil or k.team == team) then Effekt:FireClient(k.spieler, art, e) end
	end
end
local function sagen(team: number?, text: string, gut: boolean)
	for _, k in Kampf.liste do
		if k.spieler and (team == nil or k.team == team) then Meldung:FireClient(k.spieler, text, gut) end
	end
end
local function seite(i: number?): any return if i ~= nil then Raketen.seiten[i + 1] else nil end
local function meine(i: number?): Seite? return if z and i ~= nil then z.seiten[i + 1] else nil end
local function leer(): Seite return { aus = 0, stufe = 1, netz = nil, netzAb = 0, strom = false, sehen = 0 } end
local function heilen(k: any, n: number)
	if k.hp >= k.maxHp then return end
	k.hp = math.min(k.maxHp, k.hp + n)
	if k.hum then k.hum.Health = k.hp end
end
-- Karten.frei kennt nur die Karte selbst. Kern, Bauwerke, Lager und Kiste stehen als gesperrte Felder im Wegenetz: Auch dort landet und liegt nichts
local function platzFrei(x: number, z: number, rand: number): boolean
	if not Karten.frei(x, z, rand) then return false end
	local e = Karten.endpunkt(Vector3.new(x, 0, z)) -- steckt der Punkt in einem gesperrten Feld, kommt das nächste freie zurück
	return e ~= nil and math.max(math.abs(e.X - x), math.abs(e.Z - z)) < 1.2
end
M.platzFrei = platzFrei
local function offen(pos: Vector3): boolean -- kein Dach darüber
	return workspace:Raycast(pos + Vector3.new(0, 1, 0), Vector3.new(0, 60, 0), Karten.strahlKarte()) == nil
end

-- ---------- Warnkreise ----------
-- Jeder Kreis hat eine Frist, dann geschieht „tun“ für alle, deren Mitte mindestens 0,5 Studs innerhalb liegt
local function kreis(art: string, pos: Vector3, r: number, sek: number, tun: (any) -> ())
	local s = z :: Zustand
	local k = { pos = pos, r = r, bis = Raketen.t + sek, tun = tun, art = art }
	table.insert(s.kreise, k)
	anAlle("rk_kreis", { art = art, pos = pos, r = r, sek = sek })
end
local function kreiseSchritt()
	local s = z :: Zustand
	for i = #s.kreise, 1, -1 do
		local q = s.kreise[i]
		if Raketen.t >= q.bis then
			table.remove(s.kreise, i)
			q.tun(q)
		end
	end
end
local function darin(q: any): { any }
	local l = {}
	for _, k in table.clone(Kampf.liste) do
		if k.lebt and k.wurzel and not k.zombie and k.wurzel.Position.Y < 9 and k.wurzel.Position.Y > F.DECKE - 3 and flach(k.wurzel.Position, q.pos) <= q.r - 0.5 then table.insert(l, k) end
	end
	return l
end

-- ---------- Wetter ----------
-- EMP-Schlag: Bauwerke schweigen, Roboter werden langsam. Kein Schaden, nie auf einem Kern.
local function stromschlag(q: any)
	local W = X.WETTER.strom
	local jetzt = os.clock()
	for _, s in Raketen.seiten do
		for _, p in s.alle do
			local b = p.b
			if b and math.max(0, flach(b.pos, q.pos) - RD.BAUWERKE[b.art].w * E / 2) < q.r then
				b.still = jetzt + W.still
				if not (b.ware and (b.ware.flach or b.ware.id == "sandsack")) then WZ.merken(b.modell, "Still", true) end -- Minen, Draht und Säcke brauchen keinen Strom
				zaehle("still")
			end
		end
	end
	for _, k in darin(q) do
		k.langsamBis = math.max(k.langsamBis or 0, jetzt + W.lahm)
		Kampf.tempo(k)
		if k.spieler then Meldung:FireClient(k.spieler, "Gelähmt!", false) end
	end
	anAlle("rk_strom", { pos = q.pos, r = q.r })
end
local function stromOrt(): Vector3?
	local a = seite(0)
	if Raketen.alle then -- irgendeine besetzte Stellung
		local da = {}
		for _, s in Raketen.seiten do if not s.leer then table.insert(da, s) end end
		a = da[math.random(1, math.max(1, #da))]
	end
	if not a then return nil end
	local r = X.WETTER.strom.r
	for _ = 1, 12 do
		local p: Vector3
		local wurf = math.random()
		if wurf < 0.45 then
			local q = a.alle[math.random(1, #a.alle)]
			p = q.pos + Vector3.new(math.random() * 8 - 4, 0, math.random() * 8 - 4)
		elseif wurf < 0.75 and #Kampf.liste > 0 then
			local k = Kampf.liste[math.random(1, #Kampf.liste)]
			if not k.lebt or not k.wurzel then continue end
			p = Vector3.new(k.wurzel.Position.X, 0, k.wurzel.Position.Z)
		else
			p = Vector3.new(math.random() * 400 - 200, 0, math.random() * 300 - 150)
		end
		local gut = Karten.erreichbar(p.X, p.Z) and math.abs(p.X) > r + 2 -- sonst lägen Schlag und Spiegelbild übereinander
		for _, s in Raketen.seiten do
			for _, q in { p, F.spiegel(p) } do
				if math.max(math.abs(q.X - s.pos.X), math.abs(q.Z - s.pos.Z)) < r + HAELFTE + 0.5 then gut = false end
			end
		end
		if gut then return p end
	end
	return nil
end
local function regenOrt(): Vector3?
	local W = X.WETTER.regen
	for _ = 1, 14 do
		local a, d = math.random() * math.pi * 2, 14 + math.random() * (W.weit - 14)
		local p = Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		if math.abs(p.X) > 9 and platzFrei(p.X, p.Z, 2.5) and platzFrei(-p.X, p.Z, 2.5) and offen(p) and offen(F.spiegel(p)) then return p end
	end
	return nil
end
local function wetterEnde()
	local s = z
	if not s or not s.jetzt then return end
	if s.jetzt.art == "sturm" then Kampf.sichtWeit = SICHT end
	anAlle("rk_wetter", { art = s.jetzt.art, aus = true })
	s.jetzt = nil
end
local function wetterBeginn(art: string)
	local s = z :: Zustand
	local W = X.WETTER[art]
	s.jetzt = { art = art, bis = Raketen.t + W.sek, takt = 0, n = 0 }
	zaehle(art)
	anAlle("rk_wetter", { art = art, sek = W.sek })
	if art == "sturm" then
		Kampf.sichtWeit = W.sicht
		-- Im Sturm sehen die Türme kaum: Je Team greift ein Verteidiger mehr an
		for i = 0, if Raketen.alle then -1 else 1 do
			for _, k in WZ.leute(Raketen.seiten[i + 1]) do
				if k.bot and k.rk and k.rk.rolle ~= "atk" then
					k.rk.rolle, k.rk.rolleBis, k.rk.wp = "atk", os.clock() + W.sek, nil
					break
				end
			end
		end
	end
end
local function wetterSchritt(dt: number)
	local s = z :: Zustand
	local n = s.plan[1]
	if n and not Raketen.ueber then
		if not s.angesagt and Raketen.t >= n.ab - X.WARNEN then
			s.angesagt = true
			anAlle("rk_wetter", { art = n.art, in_ = math.max(1, n.ab - Raketen.t) })
		end
		if Raketen.t >= n.ab then
			table.remove(s.plan, 1)
			s.angesagt = false
			wetterEnde()
			wetterBeginn(n.art)
		end
	end
	local w = s.jetzt
	if not w then return end
	if Raketen.t >= w.bis then return wetterEnde() end
	w.takt -= dt
	if w.takt > 0 then return end
	if w.art == "strom" and w.bis - Raketen.t > X.WETTER.strom.warn then
		local W = X.WETTER.strom
		w.takt = W.takt
		local p = stromOrt()
		if p then
			kreis("strom", p, W.r, W.warn, stromschlag)
			kreis("strom", F.spiegel(p), W.r, W.warn, stromschlag)
		end
	elseif w.art == "regen" and w.n < X.WETTER.regen.zahl then
		local W = X.WETTER.regen
		w.takt = (W.sek - 8) / (W.zahl / 2)
		w.n += 2
		local p = regenOrt()
		if p then
			local v = math.random(W.v[1], W.v[2])
			for _, ort in { p, F.spiegel(p) } do
				kreis("regen", ort, W.r, W.warn, function(q)
					for _, k in darin(q) do
						-- fünf Punkte Schaden, aber nie der letzte: Vom Himmel fallender Schrott zählt niemandem als Abschuss
						k.hp = math.max(1, k.hp - W.schaden)
						if k.hum then k.hum.Health = k.hp end
					end
					Raketen.haufenLegen(q.pos, v)
					anAlle("rk_fall", { pos = q.pos })
				end)
			end
		end
	end
end

-- ---------- Rauch, Sturm und Störsender: Antworten für Raketen.luau ----------
local function imRauch(pos: Vector3): boolean
	for _, n in (z :: Zustand).nebel do
		if flach(n.pos, pos) < n.r then return true end
	end
	return false
end
local function gilt(art: string): boolean
	return z ~= nil and z.jetzt ~= nil and z.jetzt.art == art
end
-- Anteil der Reichweite, den ein Turm gerade hat
function M.rkSicht(_s: any, b: any): number?
	if not z then return nil end
	if imRauch(b.pos) then return 0 end
	return if gilt("sturm") then X.WETTER.sturm.turm else nil
end
function M.rkTreff(_s: any, b: any): number?
	if not z then return nil end
	return (if imRauch(b.pos) then 0.5 else 1) * (if gilt("sturm") then X.WETTER.sturm.abwehr else 1) * RkKauf.treffMal(_s)
end
function M.rkFlug(ziel: any): number?
	local b = ziel.sonder and ziel.sonder.b
	return if b and ziel.emp <= 0 and not b.still then X.STOER_SEK else nil
end
-- Hängt über dem Kern ein Fangnetz, das diese Rakete hält? Antwort: wer es gekauft hat (oder true)
function M.rkNetz(r: any): any
	local s, my = seite(r.nach), meine(r.nach)
	local Rk = RD.RAKETEN[r.art]
	if not s or not my or not my.netz or s.raus or Rk.bohrt or Rk.dmg > X.NETZ.bis then return nil end
	if math.max(0, flach(s.pos, r.p1) - HAELFTE) >= Rk.r * E then return nil end -- sie fiele ohnehin daneben
	local wer = my.netz.von
	my.netz, my.netzAb = nil, os.clock() + X.NETZ.pause
	WZ.merken(s.modell, "Netz", false)
	zaehle("gefangen")
	anAlle("rk_netz", { pos = s.pos, team = s.i })
	sagen(s.i, Rk.n .. " im Fangnetz hängen geblieben!", true)
	return wer or true
end
function M.rkEinschlag(r: any)
	local Rk = RD.RAKETEN[r.art]
	if not z or not Rk.nebel then return end
	local sek = Rk.nebel * r.salve.wirkung
	table.insert(z.nebel, { pos = r.p1, r = Rk.r * E, bis = Raketen.t + sek })
	zaehle("nebel")
	anAlle("rk_nebel", { pos = r.p1, r = Rk.r * E, sek = sek })
end
function M.rkKern(_s: any, betrag: number, _k: any): number?
	return if Raketen.ueber then betrag * X.UEBER.mal else nil
end

-- ---------- Preise, Ausgaben, Stufen ----------
function M.rkPreis(k: any, p: number): number?
	if not z then return nil end
	local n = p
	local f = Raketen.funk
	if f and f.o >= 0 and f.o == k.team and Regelwerk.neu("funk") then n = math.floor(n * X.FUNK.rabatt) end
	if k.rkHalb then n -= math.min(X.KISTE.halb, math.floor(n / 2)) end
	return n
end
function M.rkGestartet(k: any, i: number)
	k.rkHalb = nil
	zaehle("rakete " .. RD.RAKETEN[i].id)
end
function M.rkGekauft(k: any, _was: number, preis: number)
	local my, s = meine(k.team), seite(k.team)
	if not my or not s or preis <= 0 then return end
	my.aus += preis
	local ab = X.STUFE[my.stufe]
	if ab and my.aus >= ab and Regelwerk.neu("stufen") then
		my.stufe += 1
		WZ.merken(s.modell, "Ausbau", my.stufe)
		zaehle("stufe " .. my.stufe)
		anAlle("rk_stufe", { team = s.i, stufe = my.stufe, pos = s.pos })
		sagen(s.i, "Basis auf Stufe " .. my.stufe .. ": +1 Schrott pro Sekunde für jeden", true)
	end
end
function M.rkPlus(k: any): number
	local my = meine(k.team)
	if not my then return 0 end
	return my.stufe - 1 + (if my.strom then X.NOT.plus else 0) + RkKauf.plus(k)
end
function M.rkWarum(k: any, nr: number): string?
	if nr > Wa.KAUF then return if z then RkKauf.warum(k, nr) else "aus" end
	local s, my = seite(k.team), meine(k.team)
	if not s or not my or (nr ~= X.KAUF.stoer and nr ~= X.KAUF.netz) then return nil end
	if nr == X.KAUF.stoer and not s.sonder then return nil end -- (eine kleine Stellung hat dafür keinen Platz)
	if not Regelwerk.neu(if nr == X.KAUF.stoer then "stoer" else "netz") then return nil end -- in dieser privaten Runde abgestellt
	local preis
	if nr == X.KAUF.stoer then
		if s.sonder.b then return "voll" end
		preis = RD.BAUWERKE[X.STOER].p
	else
		if Raketen.ueber then return "ueber" end
		if my.netz then return "voll" end
		if my.netzAb > os.clock() then return "warte" end
		preis = X.NETZ.p
	end
	return if (k.schrott or 0) < preis then "geld" else ""
end
function M.rkKaufen(k: any, nr: number): string?
	if nr > Wa.KAUF then return if z then RkKauf.kaufen(k, nr) else "aus" end
	local s, my = seite(k.team), meine(k.team)
	if not s or not my then return "aus" end
	if nr == X.KAUF.stoer then
		WZ.zahlen(k, RD.BAUWERKE[X.STOER].p)
		WZ.hinstellen(s, #s.slots + 1, X.STOER, k) -- sein eigener Platz gleich hinter den sechs Bauplätzen
		zaehle("stoersender")
	else
		WZ.zahlen(k, X.NETZ.p)
		my.netz = { von = k }
		WZ.merken(s.modell, "Netz", true)
		zaehle("netz")
	end
	return ""
end

-- Waren aus shared/RkWaren.luau: alles dazu macht server/RkKauf.luau
M.rkBauSchaden, M.rkBauWeg, M.rkRadar, M.rkZiele, M.rkRakete, M.rkStoerung, M.rkHaufen, M.rkBotWahl, M.werte, M.treffer =
	RkKauf.bauSchaden, RkKauf.bauWeg, RkKauf.radar, RkKauf.ziele, RkKauf.raketenMal, RkKauf.stoerung, RkKauf.haufen, RkKauf.botWahl, RkKauf.werte, RkKauf.treffer

-- ---------- Versorgungskiste ----------
local INHALT = { "schrott", "schild", "halb" }
local function kisteBrief(q: any): any
	return { zustand = q.zustand, pos = q.pos, inhalt = q.inhalt, sek = math.max(0, q.bis - Raketen.t), r = X.KISTE.r }
end
local function kisteWeg(auf: number?)
	local s = z
	local q = s and s.kiste
	if not s or not q then return end
	s.kiste = nil
	if q.modell then
		Karten.freigeben(q.sperre)
		q.modell:Destroy()
	end
	anAlle("rk_kiste", { zustand = if auf then "auf" else "weg", pos = q.pos, inhalt = q.inhalt, team = auf })
end
local function kisteSteht(q: any)
	local K = X.KISTE
	local m = WZ.block(WZ.basen(), "Kiste", Vector3.new(K.b, K.h, K.b), q.pos + Vector3.new(0, K.h / 2, 0), Color3.fromRGB(78, 84, 96), Enum.Material.DiamondPlate)
	m:SetAttribute("Inhalt", q.inhalt)
	m:SetAttribute("Nimmt", -1)
	m:SetAttribute("Stand", 0)
	m:SetAttribute("Basis", "kiste")
	q.modell = m
	q.sperre = Karten.sperren(q.pos.X - K.b / 2, q.pos.X + K.b / 2, q.pos.Z - K.b / 2, q.pos.Z + K.b / 2)
	-- Wer genau darunter stand, kommt daneben ins Freie
	for _, k in Kampf.liste do
		local p: Vector3? = if k.lebt and k.wurzel then k.wurzel.Position else nil
		if p and p.Y < K.h + 2 and math.max(math.abs(p.X - q.pos.X), math.abs(p.Z - q.pos.Z)) < K.b / 2 + 1.3 then
			local frei = WZ.freiNeben(p)
			if frei then Kampf.versetzen(k, frei) end
		end
	end
end
local function kisteAuf(q: any, team: number)
	local s = seite(team)
	local bester: any, nah = nil, math.huge
	for _, k in WZ.leute(s) do
		if k.lebt and k.wurzel and flach(k.wurzel.Position, q.pos) < nah then bester, nah = k, flach(k.wurzel.Position, q.pos) end
	end
	zaehle("kiste " .. q.inhalt)
	zaehle("kiste an " .. team)
	if q.inhalt == "schild" and not Raketen.ueber then
		s.extra, s.extraBis = X.KISTE.schild, os.clock() + X.KISTE.schildSek
	elseif q.inhalt == "halb" and bester then
		bester.rkHalb = true
	else
		for _, k in WZ.leute(s) do Raketen.geben(k, X.KISTE.schrott, q.pos) end
	end
	if bester then bester.punkte += 3 end
	for i = 0, #Raketen.seiten - 1 do sagen(i, Raketen.seitenName(team) .. " öffnet die Versorgungskiste", i == team) end
	kisteWeg(team)
end
local function kisteSchritt(dt: number)
	local s = z :: Zustand
	local K = X.KISTE
	local q = s.kiste
	if not q then
		if Raketen.ueber or Raketen.t < s.kisteAb then return end
		s.kisteAb += K.takt
		if Raketen.rest() < 30 then return end
		local o = K.orte[math.random(1, #K.orte)]
		s.kiste = { zustand = "ansage", bis = Raketen.t + K.ansage, pos = Vector3.new(o[1], 0, o[2]), inhalt = INHALT[math.random(1, #INHALT)], c = -1, p = 0 }
		zaehle("kiste kommt")
		anAlle("rk_kiste", kisteBrief(s.kiste))
		return
	end
	if q.zustand == "ansage" then
		if Raketen.t >= q.bis then
			q.zustand, q.bis = "fall", Raketen.t + K.fall
			anAlle("rk_kiste", kisteBrief(q))
		end
		return
	elseif q.zustand == "fall" then
		if Raketen.t >= q.bis then
			q.zustand, q.bis = "da", Raketen.t + K.bleibt
			kisteSteht(q)
			anAlle("rk_kiste", kisteBrief(q))
		end
		return
	end
	local n: { number } = {}
	for i = 1, #Raketen.seiten do n[i] = 0 end
	for _, k in Kampf.liste do
		if k.lebt and k.wurzel and not k.zombie and k.team ~= nil and k.wurzel.Position.Y < 9 and flach(k.wurzel.Position, q.pos) <= K.r then n[k.team + 1] += 1 end
	end
	local drin, si = 0, -1
	for i, v in n do
		if v > 0 then drin, si = drin + 1, i - 1 end
	end
	if drin > 1 then
		-- umkämpft: Es geht nicht weiter, aber auch nichts verloren
	elseif si >= 0 and (q.c == si or q.p <= 0) then
		q.c = si
		q.p = math.min(1, q.p + dt / K.sek)
	else
		q.p = math.max(0, q.p - dt * 2 / K.sek)
		if q.p <= 0 then q.c = si end
	end
	WZ.merken(q.modell, "Nimmt", if q.p > 0 then q.c else -1)
	WZ.merken(q.modell, "Stand", math.floor(q.p * 20 + 0.5) / 20)
	WZ.merken(q.modell, "Streit", drin > 1)
	if q.p >= 1 then return kisteAuf(q, q.c) end
	-- wer gerade öffnet, darf fertig werden
	if Raketen.t >= q.bis and q.p <= 0 then kisteWeg(nil) end
end

-- ---------- Gegner zeigen (Funkturm, Aufklärer) ----------
local function zeigen(team: number, mitte: Vector3, weit: number, sek: number, hoechstens: number, art: string): number
	local l: { any } = {}
	for _, k in Kampf.liste do
		if k.lebt and k.wurzel and k.figur and not k.zombie and k.team ~= team and flach(k.wurzel.Position, mitte) <= weit then table.insert(l, k) end
	end
	table.sort(l, function(a, b) return flach(a.wurzel.Position, mitte) < flach(b.wurzel.Position, mitte) end)
	local figuren = {}
	for i = 1, math.min(#l, hoechstens) do table.insert(figuren, l[i].figur) end
	anTeam(team, "rk_sehen", { wer = figuren, sek = sek, art = art, pos = mitte, r = weit })
	return #figuren
end
local function funkSchritt()
	local s = z :: Zustand
	local f = Raketen.funk
	if not f or f.o < 0 or not Regelwerk.neu("funk") then
		s.funkAb = Raketen.t + 3
		return
	end
	if Raketen.t < s.funkAb then return end
	s.funkAb = Raketen.t + X.FUNK.takt
	zeigen(f.o, Vector3.zero, X.FUNK.weit, X.FUNK.sek, X.FUNK.hoechstens, "funk")
	zaehle("funk")
end
function M.rkFunk(_seite: number)
	if z then z.funkAb = Raketen.t + 2 end
end

-- ---------- Kommando ----------
-- Kommt man auf dieser Weite über alles hinweg? Der Bogen ist immer X.KOM[1].hoch hoch; geprüft werden Körpermitte und Füße, alle halben Studs
local function bahnFrei(von: Vector3, hin: Vector3, weit: number): boolean
	local n = math.ceil(weit / 0.5)
	for i = 1, n - 1 do
		local u = i / n
		local p = von + hin * (weit * u) + Vector3.new(0, 4 * X.KOM[1].hoch * u * (1 - u), 0)
		local tief = 1.1 + (if RkWege.an then math.min(0, RkWege.bodenBei(p)) else 0) -- im Graben liegt der Boden tiefer
		local fuss = Vector3.new(p.X, math.max(tief, p.Y - 1.8), p.Z) -- (geduckt liegt die Körpermitte tief: Die Füße stehen auf dem Boden, nicht darin)
		if Karten.imMauerwerk(Vector3.new(p.X, math.max(tief, p.Y), p.Z)) or Karten.imMauerwerk(fuss) or Kampf.inBauwerk(p) then return false end
	end
	return true
end
-- Wohin trägt die Sprungdüse? Der weiteste freie Platz auf der Linie, den sie ohne Anstoßen erreicht; nil = nirgends
local function duesenZiel(von: Vector3, hin: Vector3): Vector3?
	local w = X.KOM[1].weit
	for d = w, 8, -4 do
		local p = von + hin * d
		if platzFrei(p.X, p.Z, 1.4) and bahnFrei(von, hin, d) then return p end
	end
	return nil
end
M.duesenZiel = duesenZiel
local function duese(k: any, hin: Vector3): string
	local wurzel = k.wurzel
	local ziel = duesenZiel(wurzel.Position, hin)
	if not ziel then return "platz" end
	local g = math.max(20, workspace.Gravity)
	local vy = math.sqrt(2 * g * X.KOM[1].hoch)
	local T = 2 * vy / g
	local v = hin * (flach(ziel, wurzel.Position) / T)
	k.stossBis = os.clock() + math.max(1.2, T + 0.5) -- der Schummel-Schutz rechnet diesen Weg nicht mit …
	k.schub = { von = wurzel.Position, weit = X.KOM[1].weit + 12, rest = X.KOM[1].weit + 12, bis = k.stossBis } -- … aber nur bis hierher
	if k.spieler then
		Effekt:FireClient(k.spieler, "rk_schub", { v = v, hoch = vy, sek = T }) -- die eigene Figur bewegt nur der eigene Rechner
	else
		wurzel.AssemblyLinearVelocity = Vector3.new(v.X, vy, v.Z)
		-- In der Luft bremst der Humanoid quer zur Flugrichtung: bis zur Landung nachhelfen
		local bis = os.clock() + T * 0.9
		local c: RBXScriptConnection
		c = RunService.Heartbeat:Connect(function()
			if os.clock() > bis or k.wurzel ~= wurzel or not wurzel.Parent then
				c:Disconnect()
				return
			end
			local y = wurzel.AssemblyLinearVelocity.Y
			wurzel.AssemblyLinearVelocity = Vector3.new(v.X, y, v.Z)
		end)
	end
	return ""
end
-- Antwort: "" = ausgelöst, sonst warum nicht (aus, warte, platz)
function M.kommando(k: any, winkel: number?): string
	if not z or not Raketen.an or Raketen.vorbei or not Kampf.laeuft or not k.lebt or not k.wurzel or k.team == nil or not Regelwerk.neu("kom") then return "aus" end
	if (k.komAb or 0) > os.clock() then return "warte" end
	local nr = k.kommando or 1
	local W = X.KOM[nr]
	local hier: Vector3 = k.wurzel.Position
	if nr == 1 then
		local vor = k.wurzel.CFrame.LookVector
		local hin = if winkel then Vector3.new(math.sin(winkel), 0, math.cos(winkel)) else Vector3.new(vor.X, 0, vor.Z)
		if hin.Magnitude < 0.01 then return "aus" end
		local grund = duese(k, hin.Unit)
		if grund ~= "" then return grund end
	elseif nr == 2 then
		table.insert(z.felder, { pos = Vector3.new(hier.X, if RkWege.an then RkWege.bodenBei(hier) else 0, hier.Z), team = k.team, bis = Raketen.t + W.sek, y = hier.Y })
	else
		zeigen(k.team, hier, W.weit, W.sek, 8, "blick")
	end
	k.komAb = os.clock() + X.KOM.laden
	zaehle(W.id)
	anAlle("rk_kom", { art = W.id, pos = hier, team = k.team, wer = k.figur, sek = W.sek })
	return ""
end
-- Ein anderes Kommando nimmt man nur zerstört oder an der eigenen Basis
function M.darfWaehlen(k: any): boolean
	local s = seite(k.team)
	return s ~= nil and (not k.lebt or not k.wurzel or flach(k.wurzel.Position, s.pos) < 30)
end
function M.aktion(k: any, was: any, wert: any)
	if was == "kom" then
		local w = if type(wert) == "number" and wert == wert and math.abs(wert) < 100 then wert else nil
		local grund = M.kommando(k, w)
		if grund ~= "" and k.spieler then Effekt:FireClient(k.spieler, "rk_nicht", { grund = grund }) end
	elseif was == "komWahl" and type(wert) == "number" and X.KOM[wert] and wert % 1 == 0 then
		if M.darfWaehlen(k) then k.kommando = wert end
	end
end
local function felderSchritt(dt: number)
	local s = z :: Zustand
	local W = X.KOM[2]
	for i = #s.felder, 1, -1 do
		local f = s.felder[i]
		if Raketen.t >= f.bis then
			table.remove(s.felder, i)
			continue
		end
		local my = seite(f.team)
		if my and not Raketen.ueber then
			for _, q in my.alle do
				local b = q.b
				if b and b.hp < b.mhp and math.max(0, flach(b.pos, f.pos) - RD.BAUWERKE[b.art].w * E / 2) <= W.r then
					b.hp = math.min(b.mhp, b.hp + W.bau * dt)
					WZ.lebenMerken(b.modell, b.hp, b.mhp)
				end
			end
		end
		for _, k in Kampf.liste do
			if k.lebt and k.wurzel and k.team == f.team and flach(k.wurzel.Position, f.pos) <= W.r and math.abs(k.wurzel.Position.Y - (f.y or 3)) < 8 then heilen(k, W.leute * dt) end
		end
	end
end

-- ---------- Notstrom und Überstunde ----------
local function anteil(s: any): number return s.hp / math.max(1, s.mhp) end
local function vergleich()
	local a, b = Raketen.seiten[1], Raketen.seiten[2]
	local q = z
	if Raketen.alle or not a or not b or not q or not Regelwerk.neu("not") then return end
	for i = 0, 1 do
		local my, s, g = q.seiten[i + 1], Raketen.seiten[i + 1], Raketen.seiten[2 - i]
		local fehlt = anteil(g) - anteil(s)
		if not my.strom and fehlt >= X.NOT.ab then
			my.strom = true
			zaehle("notstrom")
			anAlle("rk_not", { team = i, pos = s.pos })
			for t = 0, 1 do sagen(t, "Notstrom für Team " .. Raketen.NAMEN[i + 1] .. ": +4 Schrott, schneller zurück", t == i) end
			WZ.merken(s.modell, "Notstrom", true)
		elseif my.strom and fehlt < X.NOT.aus then
			my.strom = false
			WZ.merken(s.modell, "Notstrom", false)
		end
	end
end
function M.wiederSek(opfer: any): number?
	local my = meine(opfer.team)
	return if my and my.strom then X.NOT.wieder else nil
end
function M.nachspiel(): number?
	local a, b = Raketen.seiten[1], Raketen.seiten[2]
	if not z or z.ueberWar or not a or not b or (not Raketen.alle and (a.raus or b.raus)) or Raketen.vorbei or not Regelwerk.neu("ueber") then return nil end
	z.ueberWar = true
	if Raketen.alle then
		-- knapp ist es, wenn der Zweite dem Ersten dicht auf den Fersen ist
		local p: { number } = {}
		for _, k in Kampf.liste do table.insert(p, k.punkte) end
		table.sort(p, function(m: number, n: number) return m > n end)
		if #p < 2 or p[1] - p[2] > A.UEBER then return nil end
	elseif math.abs(anteil(a) - anteil(b)) > X.UEBER.bis then
		return nil
	end
	Raketen.ueber = true
	wetterEnde()
	if z.kiste then kisteWeg(nil) end
	for i, s in Raketen.seiten do
		s.sh, s.extra = 0, 0
		if z.seiten[i].netz then
			z.seiten[i].netz = nil
			if s.modell then WZ.merken(s.modell, "Netz", false) end
		end
	end
	for _, k in Kampf.liste do
		if k.bot and k.rk then k.rk.rolle, k.rk.rolleBis, k.rk.wp, k.rk.wunsch = "atk", os.clock() + X.UEBER.sek + 5, nil, nil end
	end
	zaehle("ueberstunde")
	anAlle("rk_ueber", { sek = X.UEBER.sek })
	return X.UEBER.sek
end

-- ---------- Bots ----------
local function botKommando(k: any)
	local b = k.rk
	if not b or not k.lebt or not k.wurzel or (k.komAb or 0) > os.clock() or os.clock() < k.schutzBis then return end
	local my, hier = seite(k.team), k.wurzel.Position :: Vector3
	if not my or my.raus then return end
	local nr = k.kommando or 1
	if nr == 1 then
		-- unterwegs zum Gegner, freie Bahn voraus und noch ein gutes Stück zu laufen
		local v = k.wurzel.AssemblyLinearVelocity
		local tempo = Vector3.new(v.X, 0, v.Z)
		local gs = Raketen.gegenueber(k)
		if b.rolle == "def" or tempo.Magnitude < 8 or not gs or flach(hier, gs.pos) < 45 then return end
		local hin = tempo.Unit
		local p = duesenZiel(hier, hin)
		if p and flach(p, hier) > 20 and Karten.geradeFrei(hier, p) and math.random() < 0.35 then M.kommando(k, math.atan2(hin.X, hin.Z)) end
	elseif nr == 2 then
		local noetig = k.hp < k.maxHp * 0.45
		for _, q in my.alle do
			local o = q.b
			if o and not Raketen.ueber and o.hp < o.mhp * 0.65 and flach(o.pos, hier) < X.KOM[2].r then noetig = true end
		end
		if noetig then M.kommando(k, nil) end
	else
		for _, g in Kampf.liste do
			if g.lebt and g.wurzel and not g.zombie and g.team ~= k.team and flach(g.wurzel.Position, hier) < X.KOM[3].weit then
				if math.random() < 0.3 then M.kommando(k, nil) end
				return
			end
		end
	end
end
function M.rkBotKauf(k: any): boolean?
	local s, my = seite(k.team), meine(k.team)
	if not s or not my then return nil end
	local c = k.schrott or 0
	if M.rkWarum(k, X.KAUF.netz) == "" then
		for _, r in Raketen.raketen do
			local Rk = RD.RAKETEN[r.art]
			if r.nach == s.i and not r.tot and Rk.dmg > 400 and Rk.dmg <= X.NETZ.bis and not Rk.bohrt and not Rk.st then
				return if math.random() < (if k.stufe == "leicht" then 0.35 else 0.75) and Raketen.kaufen(k, X.KAUF.netz) == "" then true else nil
			end
		end
	end
	if my.aus >= 1500 and c >= RD.BAUWERKE[X.STOER].p + 100 and not Raketen.endspurt() and WZ.zahl(s, 2) > 0 and math.random() < 0.3 and M.rkWarum(k, X.KAUF.stoer) == "" then
		return if Raketen.kaufen(k, X.KAUF.stoer) == "" then true else nil
	end
	return RkKauf.botKauf(k)
end
-- Der wievieltnächste Bot des Teams zu diesem Ort ist er?
local function rang(k: any, ort: Vector3): number
	local d, n = flach(k.wurzel.Position, ort), 1
	for _, q in Kampf.liste do
		if q ~= k and q.bot and q.lebt and q.wurzel and q.team == k.team and flach(q.wurzel.Position, ort) < d then n += 1 end
	end
	return n
end
function M.botPlan(k: any): any
	local s = z
	local my = seite(k.team)
	if not s or not Raketen.an or Raketen.vorbei or not my or (my.raus and not Raketen.alle) or not k.wurzel or not k.rk then return nil end
	local hier: Vector3 = k.wurzel.Position
	-- Raus aus jedem Warnkreis (die dümmsten merken es nicht immer)
	local warten = false
	local function imKreis(p: Vector3): boolean
		for _, v in s.kreise do if flach(p, v.pos) < v.r + 1.5 then return true end end
		return false
	end
	for _, q in s.kreise do
		local d = flach(hier, q.pos)
		if d < q.r + 1.5 and (k.stufe ~= "leicht" or (k.id + math.floor(q.bis)) % 2 == 0) then
			local weg = Vector3.new(hier.X - q.pos.X, 0, hier.Z - q.pos.Z)
			if weg.Magnitude < 0.1 then weg = Vector3.new(1, 0, 0) end
			local p = q.pos + weg.Unit * (q.r + 4)
			k.rk.kreis = q
			-- Führt der kürzeste Weg hinaus in einen anderen Kreis, sucht er den nächsten Platz außerhalb von allen (sonst liefe er zwischen zweien hin und her)
			if #s.kreise > 1 and imKreis(p) then
				local nah = math.huge
				for _, v in s.kreise do
					for i = 0, 11 do
						local w = i * math.pi / 6
						local ort = v.pos + Vector3.new(math.cos(w), 0, math.sin(w)) * (v.r + 4)
						local e = flach(hier, ort)
						if e < nah and e < 40 and not imKreis(ort) and Karten.erreichbar(ort.X, ort.Z) then p, nah = ort, e end
					end
				end
			end
			return { wp = Karten.endpunkt(p) or p, eilig = true }
		end
		-- Eben erst hinausgelaufen: davor warten, bis es eingeschlagen hat (höchstens die paar Sekunden Warnzeit). Sonst schickte ihn sein altes Ziel
		-- im nächsten Denkschritt wieder hinein, und er lief am Rand auf der Stelle hin und her (Startwerte 1457, 1475, 1482, 1496).
		-- Aber erst alle Kreise ansehen: Wer auf der Flucht in einen zweiten geraten ist, muss auch dort hinaus (bis R-4.9 blieb er darin stehen).
		if k.rk.kreis and d < q.r + 5 then warten = true end
	end
	if warten then return { wp = Vector3.new(hier.X, 0, hier.Z), eilig = true } end
	k.rk.kreis = nil
	if Raketen.ueber or WZ.imFeuer(hier, my, 6) then return nil end
	local ware = RkKauf.botPlan(k, my, hier) -- Drohne abschießen, zur Heilstation, zur Munitionskiste, hinter die Sandsäcke
	if ware then return ware end
	-- Eindringlinge an der Basis gehen vor: Darum kümmert sich der gewöhnliche Plan
	for _, g in if my.raus then {} :: { any } else Kampf.liste do
		if g.lebt and g.wurzel and not g.zombie and g.team ~= my.i and flach(g.wurzel.Position, my.pos) < 60 and (k.rk.rolle == "def" or flach(hier, my.pos) < 94) then return nil end
	end
	-- Schrottregen: die zwei Nächsten holen die Haufen aus der Mitte
	if gilt("regen") and k.rk.rolle ~= "def" then
		local best, bd = nil, 70
		for _, h in Raketen.haufen do
			local d = flach(h.pos, hier)
			if d < bd and h.pos.Magnitude < X.WETTER.regen.weit + 2 and not WZ.imFeuer(h.pos, my, 2.5) and rang(k, h.pos) <= 2 then best, bd = h, d end
		end
		if best then return { wp = best.pos } end
	end
	-- Versorgungskiste: Einer geht hin; öffnet sie gerade der Gegner, noch einer
	local q = s.kiste
	if q and q.zustand ~= "ansage" then
		local d = flach(hier, q.pos)
		local soll = if q.zustand == "da" and q.p > 0 and q.c ~= my.i then 2 else 1
		if d < 150 and rang(k, q.pos) <= soll then
			local weg = Vector3.new(hier.X - q.pos.X, 0, hier.Z - q.pos.Z)
			if weg.Magnitude < 0.1 then weg = Vector3.new(1, 0, 0) end
			if q.zustand == "da" and d <= X.KISTE.r - 0.8 then return { wp = Vector3.new(hier.X, 0, hier.Z) } end
			local p = q.pos + weg.Unit * (X.KISTE.r - 1.6)
			return { wp = Karten.endpunkt(p) or p }
		end
	end
	return nil
end

-- Der EMP-Schlag bremst zwei Sekunden. Kampf.luau stellt das Tempo nur in Klassik von selbst zurück, hier muss es jeder Schritt tun;
-- wer zerstört ist, beginnt sein nächstes Leben mit vollem Tempo.
local function tempoSchritt(alle: boolean?)
	for _, k in Kampf.liste do
		if (k.tempoF or 1) == 1 then continue end
		if alle then k.langsamBis = 0 end
		if k.lebt and k.hum and k.figur then
			Kampf.tempo(k)
		else
			k.langsamBis, k.tempoF = 0, nil
		end
	end
end

-- ---------- Ablauf ----------
function M.start(welt: any)
	M.welt = welt
end
function M.dazu(k: any)
	k.komAb = os.clock() + X.KOM.erst -- (Gutschein „halber Preis“ und Kommando bringt er mit, wenn er nur kurz in der Lobby war)
	if type(k.kommando) ~= "number" or not X.KOM[k.kommando] then k.kommando = if k.bot then math.random(1, 3) else 1 end
end
function M.beginn()
	z = { plan = {}, angesagt = false, jetzt = nil, kisteAb = if Regelwerk.neu("kiste") then X.KISTE.ab else math.huge, kiste = nil, seiten = {}, felder = {}, nebel = {}, kreise = {}, funkAb = 0, denkAb = 0, ueberWar = false, vergleichAb = 0 } :: Zustand
	local s = z :: Zustand
	for i = 1, #Raketen.seiten do s.seiten[i] = leer() end
	local arten = { "sturm", "strom", "regen" }
	for i = #arten, 2, -1 do
		local j = math.random(1, i)
		arten[i], arten[j] = arten[j], arten[i]
	end
	for i, ab in if Regelwerk.neu("wetter") and Regelwerk.wert("wetter") then X.wetterZeiten(Raketen.zeit) else {} do table.insert(s.plan, { ab = ab, art = arten[i] }) end
	for _, q in Raketen.seiten do
		if q.leer then continue end
		WZ.merken(q.modell, "Ausbau", 1)
		WZ.merken(q.modell, "Netz", false)
	end
	RkKauf.beginn({ kreis = kreis, zeigen = zeigen, heilen = heilen, offen = offen, zaehle = zaehle, anAlle = anAlle, sicht = M.rkSicht })
end
-- Alle gegen alle: Jemand Neues hat diese Stellung (alles von vorn) · ihr Kern ist gefallen · er steht neu da
function M.rkStellung(s: any)
	if not z then return end
	z.seiten[s.i + 1] = leer()
	WZ.merken(s.modell, "Ausbau", 1)
	WZ.merken(s.modell, "Netz", false)
	RkKauf.neueSeite(s.i)
end
function M.rkKernWeg(s: any)
	local my = meine(s.i)
	if my then my.netz = nil end
end
function M.rkKernNeu(s: any)
	local my = meine(s.i)
	if not my then return end
	WZ.merken(s.modell, "Ausbau", my.stufe)
	WZ.merken(s.modell, "Netz", false)
end
function M.schritt(dt: number)
	local s = z
	if not s or not Raketen.an or Raketen.vorbei then return end
	tempoSchritt()
	kreiseSchritt()
	wetterSchritt(dt)
	kisteSchritt(dt)
	funkSchritt()
	felderSchritt(dt)
	RkKauf.schritt(dt)
	for i = #s.nebel, 1, -1 do
		if Raketen.t >= s.nebel[i].bis then table.remove(s.nebel, i) end
	end
	if Raketen.t >= s.vergleichAb then
		s.vergleichAb = Raketen.t + 1
		vergleich()
	end
	if Raketen.t >= s.denkAb then
		s.denkAb = Raketen.t + 0.5
		for _, k in table.clone(Kampf.liste) do
			if k.bot and not k.zombie then botKommando(k) end
		end
	end
end
-- Das Match ist entschieden: Licht, Ton und Kreise hören auf, damit nichts in die Siegerehrung läuft
function M.ende()
	local s = z
	tempoSchritt(true)
	wetterEnde()
	if s then
		s.plan = {}
		if s.kiste then kisteWeg(nil) end
	end
	anAlle("rk_ende", {})
end
function M.weg()
	local s = z
	if s then
		tempoSchritt(true)
		wetterEnde()
		if s.kiste then kisteWeg(nil) end
		anAlle("rk_ende", {})
	end
	z = nil
	RkKauf.weg()
	Raketen.ueber = false
	Kampf.sichtWeit = SICHT
end

-- Wer mitten im Match kommt, sieht alles, was gerade läuft
function M.nachreichen(sp: Player)
	local s = z
	if not s then return end
	if s.jetzt then Effekt:FireClient(sp, "rk_wetter", { art = s.jetzt.art, sek = s.jetzt.bis - Raketen.t, da = true }) end
	if s.kiste then Effekt:FireClient(sp, "rk_kiste", kisteBrief(s.kiste)) end
	for _, n in s.nebel do Effekt:FireClient(sp, "rk_nebel", { pos = n.pos, r = n.r, sek = n.bis - Raketen.t }) end
	for _, q in s.kreise do Effekt:FireClient(sp, "rk_kreis", { art = q.art, pos = q.pos, r = q.r, sek = q.bis - Raketen.t }) end
	if Raketen.ueber then Effekt:FireClient(sp, "rk_ueber", { sek = Raketen.rest(), da = true }) end
end

function M.stand(k: any, _sp: Player): any
	local s = z
	if not s then return nil end
	local my = if k then meine(k.team) else nil
	local preise = {}
	if k and my then
		for i, r in RD.RAKETEN do
			local p = Raketen.preis(k, i)
			if p and p ~= r.p then preise[tostring(Wa.nummer(i))] = p end
		end
	end
	local n = s.plan[1]
	local q = s.kiste
	local stufen = {}
	for i, v in s.seiten do stufen[i] = v.stufe end
	return {
		art = "rk",
		wetter = if s.jetzt then { art = s.jetzt.art, rest = math.ceil(s.jetzt.bis - Raketen.t) } elseif n and s.angesagt then { art = n.art, in_ = math.max(0, math.ceil(n.ab - Raketen.t)) } else nil,
		kiste = if q then { zustand = q.zustand, inhalt = q.inhalt, pos = q.pos, rest = math.max(0, math.ceil(q.bis - Raketen.t)) } else nil,
		kom = if k and Regelwerk.neu("kom") then { nr = k.kommando or 1, laden = math.max(0, (k.komAb or 0) - os.clock()), wahl = M.darfWaehlen(k) } else nil,
		stufen = stufen,
		stufe = if my and Regelwerk.neu("stufen") then { n = my.stufe, aus = my.aus, ab = X.STUFE[my.stufe], von = X.STUFE[my.stufe - 1] or 0 } else nil,
		netz = if my then { an = my.netz ~= nil, warte = math.max(0, math.ceil(my.netzAb - os.clock())) } else nil,
		kauf = if k then RkKauf.stand(k) else nil, -- je Ware: Anzahl, Stufe, warum Kauf oder Ausbau gerade nicht geht
		strom = if s.seiten[1].strom then 0 elseif s.seiten[2].strom then 1 else nil,
		halb = k ~= nil and k.rkHalb == true, preise = preise, ueber = Raketen.ueber, aus = Regelwerk.neuAus(),
	}
end
M.zustand = function(): any return z end -- für die Prüfungen

return M
