--!strict
-- Zombies: Aufträge von der Tafel, der Versorgungsabwurf und die Suche nach drei Sicherungen. Der Server entscheidet alles; Zahlen und Sätze stehen in shared/ZmPlan.luau.
-- ZmKauf.luau ruft hier an: beginn, aus, schritt, zombieTod, stand und die drei Bitten annehmen (Tafel), einsetzen (Sicherungskasten), fund (Kiste oder Sicherung nehmen).
-- Alles gehört der Gruppe, nichts hängt an einem einzelnen Spieler: Geht jemand mitten in einem Auftrag, läuft er für die anderen weiter.
-- Punkte von hier sind geschenkt (Zombies.luau, schenken): Sie zählen nicht als Leistung und bringen darum weder XP noch Coins.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local RS = game:GetService("ReplicatedStorage")
local P = require(RS.Shared.ZmPlan)
local L = require(RS.Shared.ZmLaden)
local W = require(RS.Shared.ZmWaren)
local Netz = require(RS.Shared.Netz)
local Karten = require(script.Parent.Karten)
local Kampf: any = require(script.Parent.Kampf)
local Wellen = require(script.Parent.Wellen)
local Granaten = require(script.Parent.Granaten)

local Zz = {}
local Effekt = Netz.holen("Effekt")
local o: any = nil -- von ZmKauf: Z, menschen, wellen (Stand von Zombies.luau), schenken, von, sagen, allen, frei, fuss, lebenSetzen, karte(), wege()
local wuerfel = Random.new()

local si = {
	auf = nil :: any, letzteArt = "", -- der Auftrag dieser Welle: { art, ziel, lohn, raum, n, phase, hat, welle }; phase: offen, laeuft, fertig, vorbei
	kiste = nil :: any, kisten = 0, -- der Abwurf: { nr, phase, ab, pos, hoch, inhalt, da, bis, raum }; phase: kommt, da
	teile = {} :: { any }, gefunden = 0, fertig = false, -- die drei Sicherungen: { nr, raum, pos, da }
	lief = false, runde = 0, koepfe = {} :: { [any]: number },
}
Zz.zustand = si -- (für die Prüfungen)

function Zz.einrichten(x: any) o = x end

-- ---------- Aufträge ----------
local function uebrig(): number
	local n = math.max(0, o.Z.zmOffen or 0)
	for _, z in Kampf.liste do
		if z.zombie and z.lebt then n += 1 end
	end
	return n
end
local function wellenZahl(r: number): number return Wellen.werte(r, math.max(1, #o.menschen())).zahl end
function Zz.neuerAuftrag(r: number, art: string?)
	local karte, wege = o.karte(), o.wege()
	local l = {}
	for _, a in P.AUFTRAEGE do
		if a.art ~= si.letzteArt and (a.art ~= "raum" or (karte and wege)) then table.insert(l, a.art) end
	end
	local was = art or l[wuerfel:NextInteger(1, #l)]
	local a: any = { art = was, ziel = P.ziel(was, wellenZahl(r)), lohn = P.lohn(r), phase = "offen", hat = 0, welle = r }
	if was == "raum" then
		local offen = wege.offene()
		a.raum = offen[wuerfel:NextInteger(1, #offen)]
		a.n = karte.RAEUME[a.raum].n
	end
	si.letzteArt = was
	si.auf = a
end
local function geschafft(a: any)
	a.phase = "fertig"
	for _, k in o.menschen() do o.schenken(k, a.lohn) end
	Effekt:FireAllClients("zmAuftrag", { phase = "fertig" })
	o.allen("Auftrag geschafft: +" .. a.lohn .. " Punkte für alle!", true)
end
local function verloren(a: any)
	a.phase = "vorbei"
	Effekt:FireAllClients("zmAuftrag", { phase = "vorbei" })
	o.allen("Der Auftrag hat nicht geklappt. In der Pause hängt ein neuer.", false)
end
-- Wie oft ist jeder schon gefallen? (für „Keiner darf fallen“)
local function merkeTode(a: any)
	a.tode = a.tode or {}
	for _, k in o.menschen() do
		if a.tode[k] == nil then a.tode[k] = k.t end
	end
end
function Zz.annehmen(k: any): boolean
	local a = si.auf
	if not a or a.phase ~= "offen" then return false end
	if o.wellen.laeuft and not P.reicht(a, uebrig(), wellenZahl(a.welle)) then
		a.phase = "vorbei"
		return false
	end
	a.phase, a.hat = "laeuft", 0
	for _, m in o.menschen() do si.koepfe[m] = m.hs or 0 end
	merkeTode(a)
	Effekt:FireAllClients("zmAuftrag", { phase = "laeuft" })
	o.allen("Neuer Auftrag: " .. P.satz(a), true)
	return true
end
-- Ein Zombie ist gefallen (auch Bosse zählen)
function Zz.zombieTod(z: any, taeter: any)
	if not taeter or not taeter.spieler then return end
	local kopf = (taeter.hs or 0) > (si.koepfe[taeter] or 0) -- Kampf zählt den Kopfschuss, bevor es hier Bescheid gibt
	si.koepfe[taeter] = taeter.hs or 0
	local a = si.auf
	if not a or a.phase ~= "laeuft" or not o.wellen.laeuft then return end
	local zaehlt = false
	if a.art == "kopf" then
		zaehlt = kopf
	elseif a.art == "granate" then
		zaehlt = Granaten.wirkt == true
	elseif a.art == "nah" then
		zaehlt = Granaten.wirkt ~= true and taeter.wurzel ~= nil and typeof(z.totPos) == "Vector3" and (taeter.wurzel.Position - z.totPos).Magnitude <= P.NAH
	elseif a.art == "raum" then
		zaehlt = typeof(z.totPos) == "Vector3" and o.wege() ~= nil and o.wege().raumVon(z.totPos) == a.raum
	end
	if not zaehlt then return end
	a.hat += 1
	if a.hat >= a.ziel then geschafft(a) end
end

-- ---------- Versorgungsabwurf ----------
-- Eine Stelle, zu der jeder hinkommt: freier Boden in einem offenen Raum, nicht vor einer Tür oder einem Kaufplatz, nicht gleich neben jemandem
local function landeplatz(): (Vector3?, string?)
	local karte, wege = o.karte(), o.wege()
	if not karte or not wege then return nil, nil end
	local offen = wege.offene()
	local not_: Vector3?, notRaum: string? = nil, nil
	for _ = 1, 24 do
		local raum = offen[wuerfel:NextInteger(1, #offen)]
		local p: Vector3? = if raum then wege.irgendwo(raum) else nil
		if not p then continue end
		if not not_ then not_, notRaum = p, raum end
		local gut = true
		for _, x in karte.PLAETZE do
			if math.abs(x.pos.Y - p.Y) < 9 and (x.pos - p).Magnitude < 9 then gut = false end
		end
		for _, liste in { karte.TUEREN, karte.DURCHGAENGE } do
			for _, t in liste do
				if math.abs(t.pos.Y - p.Y) < 9 and (t.pos - p).Magnitude < 9 then gut = false end
			end
		end
		local nah = math.huge
		for _, k in o.menschen() do
			if k.lebt and k.wurzel then nah = math.min(nah, (k.wurzel.Position - p).Magnitude) end
		end
		if gut and nah > 14 and nah < 130 then return p, raum end
	end
	return not_, notRaum
end
function Zz.abwerfen(jetzt: number, inhalt: string?, ort: Vector3?): boolean -- ort: nur für die Prüfungen
	local pos, raum = landeplatz()
	if ort then pos, raum = ort, o.wege().raumVon(ort) end
	if not pos or not raum then return false end
	-- so hoch wie der Raum: drinnen kommt sie unter der Decke herein, draußen vom Himmel
	local treffer = workspace:Raycast(pos + Vector3.new(0, 1, 0), Vector3.new(0, 60, 0), Karten.strahlKarte())
	local hoch = if treffer then math.clamp(treffer.Position.Y - pos.Y - 3, 4, 45) else 45
	si.kisten += 1
	local was = inhalt or P.INHALT[(si.kisten - 1) % #P.INHALT + 1].id
	if was == "akku" and o.wellen.akkus >= Wellen.AKKU.max then was = "geld" end -- mehr Akkus passen nicht: Außen steht dann auch nichts anderes dran
	si.kiste = { nr = si.kisten, phase = "da", pos = pos, raum = raum, hoch = hoch, inhalt = was, da = jetzt + P.ABWURF.fall, bis = jetzt + P.ABWURF.fall + P.ABWURF.liegt }
	Effekt:FireAllClients("zmAbwurf", { nr = si.kisten, pos = pos, hoch = hoch, inhalt = si.kiste.inhalt, sek = P.ABWURF.fall, rest = P.ABWURF.fall + P.ABWURF.liegt })
	o.allen("Versorgungskiste im Anflug: " .. o.karte().RAEUME[raum].n, true)
	return true
end
local function punkteFuer(k: any)
	o.schenken(k, P.ABWURF.punkte)
	o.sagen(k, "+" .. P.ABWURF.punkte .. " Punkte aus der Versorgungskiste", true)
end
local function auspacken(k: any, was: string)
	if was == "panzer" then
		local stufen: { [string]: number } = k.zmStufen or {}
		k.zmStufen = stufen
		local n = stufen.panzer or 0
		if L.preis("panzer", n + 1) then
			stufen.panzer = n + 1
			o.lebenSetzen(k, L.leben(n + 1) - L.leben(n))
			o.sagen(k, "Eine Stufe Panzerung geschenkt", true)
			return
		end
	elseif was == "akku" then
		if o.wellen.akkus < Wellen.AKKU.max then
			o.wellen.akkus += 1
			o.allen("+1 Ersatz-Akku", true)
			return
		end
	elseif was == "voll" then
		local z = o.von(k)
		z.n = W.vorrat(z.perks)
		k.hp = k.maxHp
		if k.hum then k.hum.Health = k.hp end
		k.ammo, k.ladenBis = k.werte.mag, 0
		Kampf.waffeSenden(k)
		o.sagen(k, "Volles Leben, volles Magazin, volle Granaten", true)
		return
	end
	punkteFuer(k) -- auch, wenn es Panzerung oder Akkus nicht mehr weiter hinauf gibt
end

-- ---------- Drei Sicherungen ----------
local function verstecken()
	si.teile, si.gefunden, si.fertig = {}, 0, false
	local karte = o.karte()
	if not karte then return end
	for i, l in P.VERSTECKE do
		local x = l[wuerfel:NextInteger(1, #l)]
		table.insert(si.teile, { nr = i, raum = x.raum, pos = Vector3.new(x.x, karte.RAEUME[x.raum].y, x.z), da = true })
	end
end
-- Etage der ersten, die noch fehlt
local function woFehlt(): number
	for _, t in si.teile do
		if t.da then return o.karte().RAEUME[t.raum].ebene end
	end
	return 0
end
function Zz.einsetzen(k: any): boolean
	if si.fertig or si.gefunden < P.TEILE then return false end
	si.fertig = true
	if o.wellen.akkus < Wellen.AKKU.max then
		o.wellen.akkus += 1
		o.allen("+1 Ersatz-Akku", true)
	end
	Effekt:FireAllClients("zmZusatz", { id = k.spieler.UserId })
	o.allen("Zusatzstrom! Alle bekommen einen Perk-Platz und 1.000 Punkte.", true)
	for _, m in o.menschen() do
		local z = o.von(m)
		o.schenken(m, P.SUCHE.punkte)
		if z.plaetze < W.PLAETZE_MAX then
			z.plaetze += 1
		else
			o.schenken(m, P.SUCHE.punkte)
			o.sagen(m, "Du hast schon alle Perk-Plätze und bekommst dafür noch einmal 1.000 Punkte.", true)
		end
	end
	return true
end

-- Kiste oder Sicherung nehmen („kiste“, „teil1“ bis „teil3“). Geprüft wie jeder Kauf: nah genug, gleiche Etage, freie Sicht, noch da
local function erreicht(k: any, pos: Vector3): boolean
	local v: Vector3 = k.wurzel.Position - pos
	return Vector3.new(v.X, 0, v.Z).Magnitude <= P.FUND_SERVER and W.gleicheHoehe(pos.Y, o.fuss(k)) and o.frei(k, pos + Vector3.new(0, 1.6, 0))
end
function Zz.fund(k: any, was: string): boolean
	if was == "kiste" then
		local x, jetzt = si.kiste, os.clock()
		if not x or x.phase ~= "da" or jetzt < x.da or jetzt >= x.bis or not erreicht(k, x.pos) then return false end
		si.kiste = nil -- zuerst weg: Der Zweite im selben Augenblick bekommt nichts mehr
		Effekt:FireAllClients("zmFund", { was = "kiste", pos = x.pos, id = k.spieler.UserId })
		o.allen(k.name .. " hat die Versorgungskiste geöffnet.", true)
		auspacken(k, x.inhalt)
		return true
	end
	local t = si.teile[tonumber(string.match(was, "^teil(%d)$")) or 0]
	if not t or not t.da or not erreicht(k, t.pos) then return false end
	t.da = false
	si.gefunden += 1
	Effekt:FireAllClients("zmFund", { was = "teil", nr = t.nr, pos = t.pos, id = k.spieler.UserId })
	o.allen(if si.gefunden >= P.TEILE then "Alle drei Sicherungen gefunden! Bringt sie zum Sicherungskasten in der Start-Halle." else "Sicherung gefunden: " .. si.gefunden .. " von 3", true)
	return true
end

-- ---------- Ablauf ----------
local function leer()
	si.auf, si.letzteArt, si.kiste, si.kisten, si.teile, si.gefunden, si.fertig, si.lief, si.runde = nil, "", nil, 0, {}, 0, false, false, 0
	table.clear(si.koepfe)
end
function Zz.beginn()
	leer()
	verstecken()
end
function Zz.aus() leer() end
function Zz.schritt(jetzt: number)
	local r, laeuft = o.Z.runde, o.wellen.laeuft == true
	local a = si.auf
	if laeuft and (not si.lief or r ~= si.runde) then -- eine Welle beginnt
		if a and a.welle < r then a = nil end
		if P.kommt(r) and not si.kiste then si.kiste = { phase = "kommt", ab = jetzt + P.ABWURF.nach } end
	elseif si.lief and not laeuft then -- und ist überstanden
		if a and a.phase == "laeuft" then
			if a.art == "heil" then geschafft(a) else verloren(a) end
		end
		a = nil
	end
	si.lief, si.runde = laeuft, r
	if not a then
		Zz.neuerAuftrag(if laeuft then r else r + 1)
		a = si.auf
	end
	if a.phase == "offen" and laeuft and not P.reicht(a, uebrig(), wellenZahl(a.welle)) then a.phase = "vorbei" end
	if a.phase == "laeuft" and a.art == "heil" then
		merkeTode(a)
		for _, k in o.menschen() do
			if k.t > a.tode[k] then
				verloren(a)
				break
			end
		end
	end
	local x = si.kiste
	if x and x.phase == "kommt" and jetzt >= x.ab then
		si.kiste = nil
		Zz.abwerfen(jetzt)
	elseif x and x.phase == "da" and jetzt >= x.bis then
		si.kiste = nil
	end
end

-- Für die Anzeige eines Spielers. Sicherungen nennt der Server erst, wenn man in ihrer Nähe ist: Der Rechner des Spielers weiß sonst nichts von ihnen
Zz.SICHT = 80
function Zz.stand(k: any, jetzt: number): any
	local a, x = si.auf, si.kiste
	local teile = {}
	for _, t in si.teile do
		if t.da and k and k.wurzel and math.abs(k.wurzel.Position.Y - t.pos.Y) < 14 and (k.wurzel.Position - t.pos).Magnitude < Zz.SICHT then table.insert(teile, { nr = t.nr, pos = t.pos }) end
	end
	return {
		auf = if a then { art = a.art, ziel = a.ziel, lohn = a.lohn, n = a.n, phase = a.phase, hat = a.hat } else nil,
		such = { n = si.gefunden, fertig = si.fertig, wo = woFehlt(), teile = teile },
		kiste = if x and x.phase == "da" then { nr = x.nr, pos = x.pos, hoch = x.hoch, inhalt = x.inhalt, sek = math.max(0, x.da - jetzt), rest = math.max(0, x.bis - jetzt) } else nil,
	}
end

return Zz
