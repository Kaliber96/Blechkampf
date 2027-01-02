--!strict
-- Zombies: Kaufen auf der Karte. Der Server entscheidet alles – der Spieler-Teil schickt nur „ich möchte das hier“ (Aktion „zmOrt“ mit einer Kennung wie „tuer:giess“ oder „platz:12“).
-- Geprüft wird jedes Mal neu: Match läuft, Spieler steht, nah genug, gleiche Etage, freie Sicht, noch zu haben, genug Punkte. Erst dann wird abgebucht, im selben Atemzug mit der Ware
-- (dazwischen wartet nichts, darum können zwei Käufer nie dasselbe bezahlen). Preise, Texte und Wirkungen stehen in shared/ZmWaren.luau.
-- Zombies.luau ruft beginn(), aus(), schritt() und wunsch(). Die Wirkung der Perks hängt sich beim ersten Match an die Haken, die Kampf dafür schon hat (zmSchaden, zmWerte, zmDenken).
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local L = require(RS.Shared.ZmLaden)
local W = require(RS.Shared.ZmWaren)
local Moebel = require(RS.Shared.ZmMoebel)
local Netz = require(RS.Shared.Netz)
local Karten = require(script.Parent.Karten)
local Sprengung = require(script.Parent.Sprengung)
local Kampf: any = require(script.Parent.Kampf)
local Regelwerk = require(script.Parent.Rundenregeln) -- private Runden: Leben in Prozent
local Spielstand = require(script.Parent.Spielstand)
local Granaten = require(script.Parent.Granaten)
local Ziele = require(script.Parent.ZmZiele) -- Aufträge, Versorgungsabwurf, Suche

local Zk = {}
local Effekt, Meldung = Netz.holen("Effekt"), Netz.holen("Meldung")

local Z: any = {} -- Tabelle von Main (modus, phase, runde)
local menschen: () -> { any } = function() return {} end
-- Karte, Bau und Wege (Teil A). Fehlt eins davon, geht nur das nicht, was es braucht
local karte: any, bau: any, wege: any = nil, nil, nil
local function holen()
	if karte then return end
	local a, b, c = RS.Shared:FindFirstChild("ZmKarte"), script.Parent:FindFirstChild("ZmBau"), script.Parent:FindFirstChild("ZmWege")
	if a then karte = (require :: any)(a) end
	if b then bau = (require :: any)(b) end
	if c then wege = (require :: any)(c) end
end

local st = {
	an = false, strom = false, gebaut = nil :: any,
	plaetze = {} :: { W.Platz },
	tuer = {} :: { [string]: any }, offen = {} :: { [string]: boolean }, offenListe = {} :: { string },
	lage = {} :: { [number]: any }, -- laufende Fallen und Geschütze: { bis, frei, takt }
	kiste = nil :: any, letzt = {} :: { [any]: { [string]: number } },
	fahrt = {} :: { [any]: any }, hilfe = {} :: { [any]: any },
	extras = {} :: { any }, extraNr = 0, extraAb = 0, extraWelle = 0, runde = 0,
	halbBis = 0, doppeltBis = 0, schutzBis = 0, zuletzt = 0,
}
Zk.zustand = st -- (für die Prüfungen)
Zk.zufall = math.random :: any -- (die Prüfungen setzen hier feste Zahlen ein)

local function an(): boolean return st.an and Z.modus == "zm" and Z.phase == "spiel" end
local function sagen(k: any, t: string, gut: boolean?, wo: string?)
	if k.spieler then Meldung:FireClient(k.spieler, t, gut == true, wo) end
end
local function allen(t: string, gut: boolean?)
	for _, k in menschen() do Meldung:FireClient(k.spieler, t, gut ~= false) end
end

-- Was ein Spieler bei sich trägt. Hängt am Kämpfer (k.zm) und überlebt die Lobby (Main, MERKEN)
local function von(k: any): any
	local z = k.zm
	if not z then
		z = { perks = {}, plaetze = W.PLAETZE_START, chanceN = 0, art = W.ANFANG.art, n = W.ANFANG.n, werkAb = 0, bahnAb = 0, rest = 0, kaeufe = {} }
		k.zm = z
	end
	return z
end
Zk.von = von
local function hat(k: any, perk: string): boolean return k ~= nil and k.zm ~= nil and k.zm.perks[perk] == true end
Zk.hat = hat
-- So viel Leben kommt zu dem dazu, was die Panzerung gibt (Zombies.dazuKommen)
function Zk.mehrLeben(k: any): number return if hat(k, "haut") then W.WIRKUNG.haut else 0 end

-- ---------- Nähe und Sicht ----------
local function fuss(k: any): number return k.wurzel.Position.Y - 2.3 * (k.groesse or 1) end
local function frei(k: any, ziel: Vector3): boolean -- steht zwischen dem Kopf und dieser Stelle nichts Festes?
	local auge: Vector3 = k.wurzel.Position + Vector3.new(0, 1.45, 0)
	local weg = ziel - auge
	return weg.Magnitude < 0.5 or workspace:Raycast(auge, weg, Karten.strahlKarte()) == nil
end
local function beiPlatz(k: any, p: W.Platz): boolean
	local pos: Vector3 = k.wurzel.Position
	if W.abstand(p, pos) > W.NAH_SERVER or not W.gleicheHoehe(p.pos.Y, fuss(k)) then return false end
	return W.vonVorn(p, pos) and frei(k, W.sehen(p, pos))
end
local function beiTuer(k: any, t: any): boolean
	local pos: Vector3 = k.wurzel.Position
	if W.tuerAbstand(t, pos) > W.NAH_SERVER or not W.gleicheHoehe(t.pos.Y, fuss(k)) then return false end
	return frei(k, W.tuerSehen(t, pos))
end

-- ---------- Bezahlen ----------
local function zustand(k: any): W.Zustand
	local z, jetzt = von(k), os.clock()
	return {
		strom = st.strom, halb = jetzt < st.halbBis, runde = Z.runde or 0, wi = k.wi or 0, stufen = k.zmStufen or {}, perks = z.perks, plaetze = z.plaetze, chanceN = z.chanceN,
		art = z.art, n = z.n, heil = k.hp >= k.maxHp, bahnWarte = math.max(0, z.bahnAb - jetzt), kaeufe = z.kaeufe, mal = Regelwerk.wert("zmPreise") / 100, ziele = Ziele.stand(k, jetzt),
	}
end
Zk.zustandVon = zustand -- (für die Prüfungen)
local function zahlen(k: any, preis: number): boolean
	if k.punkte < preis then
		sagen(k, "Zu wenig Punkte (" .. preis .. " nötig).", false)
		return false
	end
	k.punkte -= preis
	k.ausgegeben = (k.ausgegeben or 0) + preis -- am Ende zählt, was er verdient hat, nicht was übrig ist
	return true
end
local function zurueck(k: any, preis: number)
	k.punkte += preis
	k.ausgegeben = (k.ausgegeben or 0) - preis
end
-- Ein Kauf mehr (oder nach einer Rückgabe einer weniger): Danach kostet dieselbe Ware diesen Spieler etwas mehr (ZmWaren.teurer)
local function zaehlen(k: any, art: string, ware: string, n: number)
	if not W.STEIGT[art] or ware == "panzer" then return end
	local l, s = von(k).kaeufe, W.zaehler(art, ware)
	l[s] = math.max(0, (l[s] or 0) + n)
end
local function gekauft(k: any, p: W.Platz?, art: string) -- Ton und kleiner Auftritt am Ort, bei allen
	Effekt:FireAllClients("zmKauf", { nr = p and p.nr, art = art, id = k.spieler.UserId })
end
local function lebenSetzen(k: any, mehr: number)
	mehr = Regelwerk.leben(mehr)
	k.maxHp += mehr
	k.hp = math.min(k.maxHp, k.hp + math.max(0, mehr))
	if k.hum then
		k.hum.MaxHealth = k.maxHp
		k.hum.Health = k.hp
	end
end
local function waffeGeben(k: any, wi: number)
	k.zmWaffe = wi
	local p = Spielstand.von(k.spieler)
	local wp = (p and p.wp) or { 1, 0, 0, 0, 0, 0, 0 }
	Kampf.waffeSetzen(k, wi, nil, wp[6], wp[7]) -- Weste und Helm bleiben 
end

-- ---------- Offene Räume ----------
local function raumOffen(id: any): boolean
	if wege ~= nil then return wege.offen(id) == true end
	local r = karte and karte.RAEUME[id]
	return r ~= nil and r.start == true
end

-- ---------- Zufallskiste ----------
local function kistenPlaetze(): { W.Platz }
	local l = {}
	for _, p in st.plaetze do
		if p.art == "kiste" and p.ware ~= "" then table.insert(l, p) end
	end
	return l
end
local function kisteHin(nr: number)
	st.kiste = { nr = nr, phase = "frei", rest = Zk.zufall(W.KISTE.von, W.KISTE.bis) }
end
local function kisteWeiter()
	local k = st.kiste
	local l = {}
	for _, p in kistenPlaetze() do
		if p.nr ~= k.nr and raumOffen(p.raum) then table.insert(l, p) end
	end
	if #l == 0 then -- es ist noch kein anderer Platz offen: Sie bleibt und zählt von vorn
		kisteHin(k.nr)
		return
	end
	local alt, neu = k.nr, l[Zk.zufall(1, #l)]
	kisteHin(neu.nr)
	if Karten.ordner then Moebel.kisteHin(Karten.ordner, neu) end
	Effekt:FireAllClients("zmKiste", { phase = "weg", nr = alt, nach = neu.nr })
	allen("Die Zufallskiste ist umgezogen: " .. karte.RAEUME[neu.raum].n)
end
local function kisteSchritt(jetzt: number)
	local k = st.kiste
	if not k or k.phase == "frei" then return end
	local wer = k.wer
	local da = table.find(Kampf.liste, wer) ~= nil and wer.spieler.Parent ~= nil
	if not da or not wer.lebt then
		if da and k.phase ~= "genommen" then
			zaehlen(wer, "kiste", "kiste", -1)
			zurueck(wer, k.preis) -- gefallen, bevor er zugreifen konnte: Er hat nichts bekommen, also zahlt er auch nichts
			sagen(wer, "Du bekommst deine Punkte für die Kiste zurück.", true)
		end
		k.bis = 0
		k.phase = "zeigt"
	end
	if jetzt < k.bis then return end
	if k.phase == "dreht" then
		k.phase, k.bis = "zeigt", jetzt + W.KISTE.zeigt
		Effekt:FireAllClients("zmKiste", { phase = "zeigt", nr = k.nr, wi = k.wi, id = wer.spieler.UserId, sek = W.KISTE.zeigt })
		return
	end
	k.rest -= 1
	k.phase, k.wer = "frei", nil
	Effekt:FireAllClients("zmKiste", { phase = "zu", nr = k.nr })
	if k.rest <= 0 then kisteWeiter() end
end
local function kisteKaufen(k: any, p: W.Platz, preis: number)
	local x = st.kiste
	if not zahlen(k, preis) then return end
	zaehlen(k, "kiste", "kiste", 1)
	x.phase, x.wer, x.preis, x.bis, x.wi = "dreht", k, preis, os.clock() + W.KISTE.dreht, W.ziehen(Zk.zufall())
	-- was darin ist, erfahren die Spieler erst, wenn sie stehen bleibt
	Effekt:FireAllClients("zmKiste", { phase = "dreht", nr = p.nr, id = k.spieler.UserId, sek = W.KISTE.dreht })
end
local function kisteNehmen(k: any)
	local x = st.kiste
	if x.wi == k.wi then
		zaehlen(k, "kiste", "kiste", -1)
		zurueck(k, x.preis)
		sagen(k, "Diese Waffe hast du schon. Du bekommst deine Punkte zurück.", true)
	else
		waffeGeben(k, x.wi)
		sagen(k, D.WAFFEN[x.wi].n, true)
	end
	x.bis, x.wer = 0, k
	x.phase = "genommen" -- der nächste Schritt räumt auf
end

-- ---------- Schnellbahn ----------
local function naechsterBahnhof(nr: number): W.Platz?
	local l: { W.Platz } = {}
	for _, p in st.plaetze do
		if p.art == "bahn" then table.insert(l, p) end
	end
	local i = 1
	for j, p in l do
		if p.nr == nr then i = j end
	end
	for n = 1, #l - 1 do
		local p = l[(i + n - 1) % #l + 1]
		if raumOffen(p.raum) then return p end
	end
	return nil
end
local function bahnSchritt(jetzt: number)
	for k, f in table.clone(st.fahrt) do
		if not k.lebt or not k.wurzel or not table.find(Kampf.liste, k) then
			st.fahrt[k] = nil
		elseif jetzt >= f.ab then
			st.fahrt[k] = nil
			local p: W.Platz = st.plaetze[f.nr]
			local ziel = if f.ziel and raumOffen(st.plaetze[f.ziel].raum) then st.plaetze[f.ziel] else naechsterBahnhof(f.nr)
			if not ziel or W.abstand(p, k.wurzel.Position) > W.BAHN.weit or not W.gleicheHoehe(p.pos.Y, fuss(k)) then
				sagen(k, "Zu weit weg von der Bahn. Es kostet nichts.", false)
			elseif zahlen(k, f.preis) then
				von(k).bahnAb = jetzt + W.BAHN.pause
				zaehlen(k, "bahn", p.ware, 1)
				local a: Vector3 = k.wurzel.Position
				local w = Zk.zufall() * math.pi * 2 -- mehrere Fahrgäste stehen nicht ineinander
				local ort = ziel.pos + Vector3.new(math.cos(w) * 2.2, 2.6 * (k.groesse or 1), math.sin(w) * 2.2)
				Kampf.versetzen(k, ort)
				Effekt:FireAllClients("zmBahn", { von = a, nach = ort, id = k.spieler.UserId })
				sagen(k, "Schnellbahn: " .. karte.RAEUME[ziel.raum].n, true)
			end
		end
	end
end

-- ---------- Fallen und Geschütz ----------
local function lageVon(p: W.Platz): string?
	if p.art == "kiste" then
		local k = st.kiste
		if not k or k.nr ~= p.nr then return "leer" end
		return if k.phase == "frei" then nil else "besetzt"
	elseif p.art == "bahn" then
		return if naechsterBahnhof(p.nr) then nil else "zu"
	end
	local l, jetzt = st.lage[p.nr], os.clock()
	if not l or jetzt >= l.frei then return nil end
	return if jetzt < l.bis then "an" else "ruht"
end
Zk.lageVon = lageVon
local function imFeld(p: W.Platz, f: W.Falle, pos: Vector3): boolean
	local o = CFrame.Angles(0, -math.rad(p.blick), 0) * (pos - p.pos)
	return math.abs(o.X) <= f.b / 2 + 0.8 and math.abs(o.Z) <= f.t / 2 + 0.8 and o.Y > -1 and o.Y < 9
end
-- Stampfkolben: Steht er über dieser Reihe? (sie liegen quer, 2,5 Studs auseinander)
local function inReihe(p: W.Platz, pos: Vector3, reihe: number): boolean
	local o = CFrame.Angles(0, -math.rad(p.blick), 0) * (pos - p.pos)
	return math.abs(o.Z - (reihe - 2) * 2.5) <= 2
end
-- Schaden ohne Schützen: keine Punkte, keine Abschüsse, keine XP – sonst liefe eine Falle als Goldesel
local function maschinenSchaden(z: any, anteil: number, boss: number, ort: Vector3)
	Kampf.schaden(z, z.maxHp * (if z.istBoss then boss else anteil), nil, false, z.wurzel.Position, { quelle = ort, neben = true })
end
local function maschinen(jetzt: number)
	for nr, l in st.lage do
		if jetzt >= l.bis then
			if not l.aus then
				l.aus = true
				Effekt:FireAllClients("zmLage", { nr = nr, an = false, sek = l.frei - jetzt })
			end
			continue
		end
		local p = st.plaetze[nr]
		if jetzt < l.takt then continue end
		if p.art == "falle" then
			local f = W.FALLE[p.ware]
			l.takt = jetzt + (f.takt or W.FALLEN_TAKT)
			l.n = (l.n or 0) + 1
			local wirft = false
			for _, z in table.clone(Kampf.liste) do
				if f.id == "kolben" and z.wurzel and not inReihe(p, z.wurzel.Position, (l.n - 1) % W.KOLBEN_REIHEN + 1) then continue end
				if z.zombie and z.lebt and z.wurzel and imFeld(p, f, z.wurzel.Position - Vector3.new(0, 2.3 * (z.groesse or 1), 0)) then
					if f.id == "dampf" and z.hum and not z.istBoss then z.zmLahm = jetzt + 0.7 end
					maschinenSchaden(z, f.anteil, f.boss, p.pos)
					if f.id == "schleuder" then
						wirft = true
						Granaten.stossen(z, -W.vorn(p.blick), W.SCHLEUDER.weit, W.SCHLEUDER.hoch, W.SCHLEUDER.lahm) -- die Platte klappt um ihre hintere Kante
					end
				end
			end
			if wirft then Effekt:FireAllClients("zmSchleuder", { nr = nr }) elseif f.id == "schleuder" then l.takt = jetzt end -- niemand darauf: Sie wartet gespannt
		elseif p.ware == "spule" then
			local G = W.SPULE
			l.takt = jetzt + G.takt
			local auge = p.pos + Vector3.new(0, 5.2, 0)
			local nah: { { z: any, d: number } } = {}
			for _, z in Kampf.liste do
				if z.zombie and z.lebt and z.wurzel then
					local d = (z.wurzel.Position - auge).Magnitude
					if d < G.weit and Kampf.sicht(auge, z.wurzel.Position) then table.insert(nah, { z = z, d = d }) end
				end
			end
			table.sort(nah, function(a: { z: any, d: number }, b: { z: any, d: number }): boolean return a.d < b.d end)
			local orte: { Vector3 } = {}
			for i = 1, math.min(G.ziele, #nah) do
				local z = nah[i].z
				table.insert(orte, z.wurzel.Position)
				if not z.istBoss then z.zmLahm = jetzt + G.lahm end
				maschinenSchaden(z, G.anteil, G.boss, p.pos)
			end
			if #orte > 0 then Effekt:FireAllClients("zmFunken", { nr = nr, orte = orte }) end
		else
			local G = W.GESCHUETZ
			l.takt = jetzt + G.takt
			local auge = p.pos + Vector3.new(0, 4.6, 0)
			local best, bd = nil, G.weit
			for _, z in Kampf.liste do
				if z.zombie and z.lebt and z.wurzel then
					local d = (z.wurzel.Position - auge).Magnitude
					if d < bd and Kampf.sicht(auge, z.wurzel.Position) then best, bd = z, d end
				end
			end
			if best then
				Effekt:FireAllClients("zmSalve", { nr = nr, nach = best.wurzel.Position })
				maschinenSchaden(best, G.anteil, G.boss, p.pos)
			end
		end
	end
end

-- ---------- Aufhelfen ----------
local function gefallene(): { any }
	local l = {}
	for _, k in menschen() do
		if not k.lebt and k.t > 0 and typeof(k.totPos) == "Vector3" and k.totPos.Y > -60 then table.insert(l, k) end
	end
	return l
end
local function nahBei(k: any, ort: Vector3, weit: number): boolean
	local v: Vector3 = k.wurzel.Position - ort
	return Vector3.new(v.X, 0, v.Z).Magnitude <= weit and math.abs(v.Y) < W.HOCH
end
local function hilfeSchritt(jetzt: number)
	for k, h in table.clone(st.hilfe) do
		local wen = h.wen
		if not k.lebt or not k.wurzel or not table.find(Kampf.liste, k) or wen.lebt or wen.t ~= h.tode or not table.find(Kampf.liste, wen) then
			st.hilfe[k] = nil
		elseif not nahBei(k, h.ort, W.HILFE.nah + 1) then
			st.hilfe[k] = nil
			Effekt:FireClient(k.spieler, "zmHilfe", { sek = 0 })
			sagen(k, "Zu weit weg. Bleib beim Aufhelfen daneben stehen.", false)
		elseif jetzt >= h.bis then
			st.hilfe[k] = nil
			Kampf.aufstellen(wen, h.ort + Vector3.new(0, 0.6, 0))
			wen.hp = wen.maxHp * W.HILFE.leben
			if wen.hum then wen.hum.Health = wen.hp end
			wen.schutzBis, wen.schutzFest = jetzt + W.HILFE.schutz, jetzt + W.HILFE.schutz
			sagen(wen, k.name .. " hat dir aufgeholfen.", true)
			sagen(k, "Aufgeholfen: " .. wen.name, true)
		end
	end
end
local function helfen(k: any, id: string)
	for _, wen in gefallene() do
		if tostring(wen.spieler.UserId) == id and wen ~= k then
			if st.hilfe[k] or not nahBei(k, wen.totPos, W.HILFE.nah) or Karten.imMauerwerk(wen.totPos) or not frei(k, wen.totPos) then return end
			local sek = if hat(k, "helfer") then W.HILFE.schnell else W.HILFE.sek
			st.hilfe[k] = { wen = wen, tode = wen.t, ort = wen.totPos, bis = os.clock() + sek }
			Effekt:FireClient(k.spieler, "zmHilfe", { sek = sek, name = wen.name })
			return
		end
	end
end

-- ---------- Extras ----------
function Zk.extraHin(art: string, pos: Vector3, sek: number?)
	st.extraNr += 1
	local e = { nr = st.extraNr, art = art, pos = pos, bis = os.clock() + (sek or W.EXTRA_LIEGT) }
	table.insert(st.extras, e)
	Effekt:FireAllClients("zmExtra", { nr = e.nr, art = art, pos = pos, sek = e.bis - os.clock() })
end
-- Ein Zombie ist gefallen (Zombies.zombieTod)
function Zk.zombieTod(z: any, taeter: any)
	if not an() then return end
	Ziele.zombieTod(z, taeter)
	if hat(taeter, "fresser") and taeter.lebt and taeter.hp < taeter.maxHp then
		taeter.hp = math.min(taeter.maxHp, taeter.hp + W.WIRKUNG.fresser)
		if taeter.hum then taeter.hum.Health = taeter.hp end
	end
	if z.istBoss or not taeter or not taeter.spieler or typeof(z.totPos) ~= "Vector3" then return end
	local jetzt = os.clock()
	if jetzt < st.extraAb or st.extraWelle >= W.EXTRA_JE_WELLE then return end
	local spuer = hat(taeter, "spuer")
	if Zk.zufall() >= W.EXTRA_CHANCE * (if spuer then W.WIRKUNG.spuer else 1) then return end
	local boden = workspace:Raycast(z.totPos, Vector3.new(0, -12, 0), Karten.strahlKarte())
	if not boden or Karten.imMauerwerk(z.totPos) then return end -- über einem Abgrund oder in der Wand holt es niemand
	st.extraAb = jetzt + W.EXTRA_ABSTAND
	st.extraWelle += 1
	Zk.extraHin(W.EXTRAS[Zk.zufall(1, #W.EXTRAS)].id, boden.Position + Vector3.new(0, 2.4, 0), W.EXTRA_LIEGT * (if spuer then 1.5 else 1))
end
local function extraNehmen(e: any, wer: any)
	local x, jetzt = W.EXTRA[e.art], os.clock()
	if e.art == "doppelt" then
		st.doppeltBis = jetzt + x.sek
	elseif e.art == "halb" then
		st.halbBis = jetzt + x.sek
	elseif e.art == "schutz" then
		st.schutzBis = jetzt + x.sek
		for _, k in menschen() do
			if k.lebt then k.schutzBis, k.schutzFest = jetzt + x.sek, jetzt + x.sek end
		end
	elseif e.art == "voll" then
		for _, k in menschen() do
			von(k).n = W.vorrat(von(k).perks)
			if k.lebt then
				k.ammo, k.ladenBis = k.werte.mag, 0
				Kampf.waffeSenden(k)
			end
		end
	elseif e.art == "kaputt" then
		for _, z in table.clone(Kampf.liste) do
			if z.zombie and z.lebt and not z.istBoss then
				z.art = if z.art == 4 or z.art == 7 then 1 else z.art -- ihre Ladung geht nicht mehr hoch
				Kampf.tot(z, nil, false)
			end
		end
		for _, k in menschen() do k.punkte += W.KAPUTT_PUNKTE end
	end
	Effekt:FireAllClients("zmExtraDa", { nr = e.nr, art = e.art, sek = x.sek, name = wer.name })
end
local function extrasSchritt(jetzt: number)
	for i = #st.extras, 1, -1 do
		local e = st.extras[i]
		if not e then continue end
		if jetzt >= e.bis then
			table.remove(st.extras, i)
			continue
		end
		for _, k in menschen() do
			if k.lebt and k.wurzel and nahBei(k, e.pos, W.EXTRA_NAH) then
				table.remove(st.extras, i)
				extraNehmen(e, k)
				break
			end
		end
	end
end

-- ---------- Ein Wunsch vom Spieler ----------
local function tuerKaufen(k: any, id: string)
	local t = st.tuer[id]
	if not t or st.offen[id] or not beiTuer(k, t) then return end -- schon offen: Der Zweite im selben Augenblick zahlt nichts
	local a = W.tuer(t, zustand(k))
	if not zahlen(k, a.preis) then return end
	st.offen[id] = true
	table.insert(st.offenListe, id)
	if bau ~= nil then bau.oeffnen(id) end
	Effekt:FireAllClients("zmTuer", { id = id, pos = t.pos, art = t.art })
	allen(k.name .. " hat den Weg geöffnet: " .. a.n)
end
-- Ohne Bezahlen (die Flucht öffnet den Weg aufs Dach)
function Zk.oeffnen(id: string)
	local t = st.tuer[id]
	if not t or st.offen[id] then return end
	st.offen[id] = true
	table.insert(st.offenListe, id)
	if bau ~= nil then bau.oeffnen(id) end
	Effekt:FireAllClients("zmTuer", { id = id, pos = t.pos, art = t.art })
end
-- ziel = Nummer der Station aus dem Fahrplan (Fahrplan.luau); ohne Ziel geht es zur nächsten offenen
local function bahnKaufen(k: any, p: W.Platz, ziel: number?)
	if st.fahrt[k] then return end
	if ziel then
		local z = st.plaetze[ziel]
		if not z or z.art ~= "bahn" or ziel == p.nr then return end
		if not raumOffen(z.raum) then
			sagen(k, "Diese Station ist noch zugesperrt.", false)
			return
		end
	end
	local a = W.angebot("bahn", p.ware, zustand(k), lageVon(p))
	if a.grund then
		sagen(k, a.grund, false)
		return
	end
	if k.punkte < a.preis then
		zahlen(k, a.preis) -- sagt nur, was fehlt
		return
	end
	-- bezahlt wird erst bei der Abfahrt
	st.fahrt[k] = { nr = p.nr, ziel = ziel, ab = os.clock() + W.BAHN.warte, preis = a.preis }
	Effekt:FireAllClients("zmBahnAb", { nr = p.nr, sek = W.BAHN.warte })
end
local function platzKaufen(k: any, nr: number)
	local p = st.plaetze[nr]
	if not p or p.ware == "" or not beiPlatz(k, p) then return end
	local x = st.kiste
	if p.art == "kiste" and x and x.nr == nr and x.phase == "zeigt" and x.wer == k then
		kisteNehmen(k)
		return
	end
	if p.art == "bahn" then
		bahnKaufen(k, p, nil)
		return
	end
	local z = von(k)
	local a = W.angebot(p.art, p.ware, zustand(k), lageVon(p))
	if a.grund then
		sagen(k, a.grund, false)
		return
	end
	if p.art == "kiste" then
		kisteKaufen(k, p, a.preis)
		return
	end
	if not zahlen(k, a.preis) then return end
	if p.art == "auftrag" then
		if Ziele.annehmen(k) then gekauft(k, p, p.art) end
		return
	elseif p.art == "sicherung" then
		if Ziele.einsetzen(k) then gekauft(k, p, p.art) end
		return
	end
	if a.was == nil then zaehlen(k, p.art, p.ware, 1) end
	local jetzt = os.clock()
	if p.art == "waffe" then
		waffeGeben(k, W.nummer(p.ware))
		sagen(k, a.n .. " gekauft.", true)
	elseif p.art == "automat" then
		if a.was == "platz" then
			z.plaetze += 1
			sagen(k, "Du hast jetzt einen Perk-Platz mehr.", true)
		else
			z.perks[p.ware] = true
			if p.ware == "haut" then
				lebenSetzen(k, W.WIRKUNG.haut)
			elseif p.ware == "lader" or p.ware == "lauf" or p.ware == "trommel" then
				Kampf.ausruestung(k) -- dieselbe Waffe noch einmal, mit den neuen Werten
			elseif p.ware == "werk" then
				z.werkAb = jetzt + W.WIRKUNG.werk
			elseif p.ware == "chance" then
				z.chanceN += 1
			end
			sagen(k, a.n .. ": " .. a.d, true)
		end
	elseif p.art == "granaten" then
		z.art, z.n = p.ware, W.vorrat(z.perks)
		sagen(k, a.n .. " gekauft.", true)
	elseif p.art == "werkbank" or p.art == "schmiede" or (p.art == "ruestung" and p.ware == "panzer") then
		local stufen: { [string]: number } = k.zmStufen or {}
		k.zmStufen = stufen
		stufen[p.ware] = (stufen[p.ware] or 0) + 1
		if p.ware == "panzer" then
			lebenSetzen(k, L.leben(stufen.panzer) - L.leben(stufen.panzer - 1))
		elseif p.ware == "magazin" then
			Kampf.ausruestung(k)
		end
		sagen(k, L.VON[p.ware].n .. " (Stufe " .. stufen[p.ware] .. ")", true)
	elseif p.art == "ruestung" then
		k.hp = k.maxHp
		if k.hum then k.hum.Health = k.hp end
		sagen(k, "Repariert", true)
	elseif p.art == "falle" or p.art == "geschuetz" then
		local G = W.geschuetz(p.ware)
		local sek, pause = G.sek, G.pause
		if p.art == "falle" then sek, pause = W.FALLE[p.ware].sek, W.FALLE[p.ware].pause end
		st.lage[nr] = { bis = jetzt + sek, frei = jetzt + sek + pause, takt = jetzt }
		Effekt:FireAllClients("zmLage", { nr = nr, an = true, sek = sek })
	elseif p.art == "strom" then
		st.strom = true
		if Karten.ordner then Moebel.strom(Karten.ordner) end
		Effekt:FireAllClients("zmStrom", { pos = p.pos })
		allen("Der Strom ist an! Automaten, Fallen, Schmiede und Schnellbahn laufen.")
	end
	gekauft(k, p, p.art)
end

Zk.flucht = nil :: ((Player, string) -> ())?
function Zk.wunsch(sp: Player, id: any)
	if type(id) ~= "string" or #id > 40 or not an() then return end
	local k = Kampf.von(sp)
	if not k or not k.lebt or not k.wurzel or k.imFlug or not table.find(Kampf.liste, k) then return end
	local art, was = string.match(id, "^(%a+):([%w_%-]+)$")
	if not art or not was then return end
	local jetzt = os.clock()
	local l = st.letzt[k] or {}
	st.letzt[k] = l
	if jetzt - (l[art] or -9) < W.DOPPELT then return end -- Doppelklick: je Art eine Bitte zur Zeit (die Liste bleibt so auch bei Unsinn kurz)
	if art == "flucht" then -- Flucht.luau: Funkgerät, Zustimmung, Einsteigen
		if Zk.flucht then Zk.flucht(sp, was) end
	elseif art == "tuer" then
		l[art] = jetzt
		tuerKaufen(k, was)
	elseif art == "platz" then
		l[art] = jetzt
		local nr = tonumber(was)
		if nr and nr == math.floor(nr) then platzKaufen(k, nr) end
	elseif art == "fahrt" then -- „von_nach“, beides Nummern von Stationen
		l[art] = jetzt
		local a, b = string.match(was, "^(%d+)_(%d+)$")
		local p = st.plaetze[tonumber(a) or 0]
		if p and p.art == "bahn" and beiPlatz(k, p) then bahnKaufen(k, p, tonumber(b)) end
	elseif art == "fund" then -- „kiste“ (Versorgungsabwurf) oder „teil1“ bis „teil3“ (Sicherungen)
		l[art] = jetzt
		Ziele.fund(k, was)
	elseif art == "hilf" then
		l[art] = jetzt
		helfen(k, was)
	end
end

-- ---------- Haken in Kampf ----------
local gehakt = false
local function haken()
	if gehakt then return end
	gehakt = true
	-- Punkte: Es gilt die stärkste Verdopplung (Bonuswelle oder Extra), nie beide; der Schrottmagnet kommt dazu
	Kampf.zmPunkte = function(k: any, n: number)
		local mal = math.max(Kampf.zmPunkteMal, if an() and os.clock() < st.doppeltBis then 2 else 1)
		if hat(k, "geld") then
			local z = von(k)
			local genau = n * mal * W.WIRKUNG.geld + z.rest
			local ganz = math.floor(genau)
			z.rest = genau - ganz
			k.punkte += ganz
		else
			k.punkte += n * mal
		end
	end
	local schadenVor: ((...any) -> number)? = Kampf.zmSchaden :: any
	Kampf.zmSchaden = function(ziel: any, betrag: number, taeter: any, kopf: boolean?, o: any): number
		if schadenVor then betrag = schadenVor(ziel, betrag, taeter, kopf, o) end
		if not ziel.spieler or not ziel.zm then return betrag end
		if hat(ziel, "druck") then
			if o and o.quelle and not o.nah then betrag *= W.WIRKUNG.druck elseif taeter and taeter.istBoss then betrag *= W.WIRKUNG.druckBoss end
		end
		if hat(ziel, "frost") and taeter and taeter.zombie and not taeter.istBoss and o and o.nah then Granaten.frieren(taeter, W.WIRKUNG.frost) end
		if hat(ziel, "feder") and taeter and taeter.zombie and not taeter.istBoss and taeter.wurzel and ziel.wurzel and o and o.nah and os.clock() >= (ziel.zm.federAb or 0) then
			ziel.zm.federAb = os.clock() + W.WIRKUNG.federPause
			Granaten.stossen(taeter, taeter.wurzel.Position - ziel.wurzel.Position, W.WIRKUNG.feder, 18, 1)
			Effekt:FireAllClients("zmFeder", { pos = ziel.wurzel.Position })
		end
		if betrag >= ziel.hp and hat(ziel, "chance") then
			ziel.zm.perks.chance = nil -- verbraucht; der Platz ist wieder frei
			local jetzt = os.clock()
			ziel.hp = ziel.maxHp * W.WIRKUNG.chance
			if ziel.hum then ziel.hum.Health = ziel.hp end
			ziel.schutzBis, ziel.schutzFest = jetzt + 2, jetzt + 2
			Effekt:FireAllClients("zmKern", { pos = ziel.wurzel.Position, id = ziel.spieler.UserId })
			sagen(ziel, "Dein Zweiter Kern ist angesprungen.", true)
			return 0
		end
		return betrag
	end
	local werteVor: ((any) -> ())? = Kampf.zmWerte :: any
	Kampf.zmWerte = function(k: any)
		if werteVor then werteVor(k) end
		if hat(k, "lader") then k.werte.reload *= W.WIRKUNG.lader end
		if hat(k, "trommel") then k.werte.mag = math.ceil(k.werte.mag * W.WIRKUNG.trommel) end
		if hat(k, "lauf") then k.werte.spd *= W.WIRKUNG.lauf end
	end
	-- Eingefroren steht er still; ein Magnet lenkt ihn ab. „selbst“ = er läuft schon, Kampf soll ihn nicht anhalten
	local denkenVor: ((...any) -> any)? = Kampf.zmDenken :: any
	Kampf.zmDenken = function(z: any, ziel: any, abstand: number): any
		local r = Granaten.denken(z)
		if r ~= nil then return r end
		return if denkenVor then denkenVor(z, ziel, abstand) else false
	end
end

-- ---------- Ablauf ----------
function Zk.einrichten(o: any)
	Z, menschen = o.Z, o.menschen
	Granaten.einrichten({ an = an, menschen = menschen, von = von })
	Ziele.einrichten({ Z = Z, menschen = menschen, wellen = o.wellen, schenken = o.schenken, von = von, sagen = sagen, allen = allen, frei = frei, fuss = fuss, lebenSetzen = lebenSetzen,
		karte = function() return karte end, wege = function() return wege end })
end
function Zk.beginn()
	holen()
	haken()
	st.an, st.strom, st.gebaut = karte ~= nil, false, nil
	st.plaetze = if karte then W.verteilen(karte) else {}
	table.clear(st.tuer)
	for _, t in if karte then karte.TUEREN else {} do st.tuer[tostring(t.id)] = t end
	st.offen, st.offenListe, st.lage, st.letzt, st.fahrt, st.hilfe, st.extras = {}, {}, {}, {}, {}, {}, {}
	st.extraNr, st.extraAb, st.extraWelle, st.runde, st.halbBis, st.doppeltBis, st.schutzBis, st.zuletzt = 0, 0, 0, 0, 0, 0, 0, os.clock()
	st.kiste = nil
	local l = kistenPlaetze()
	if l[1] then -- sie beginnt nah am Start
		local tief = W.tiefe(karte)
		table.sort(l, function(a: W.Platz, b: W.Platz): boolean
			local x: number, y: number = (tief :: any)[a.raum] or 1e9, (tief :: any)[b.raum] or 1e9
			return if x == y then a.nr < b.nr else x < y
		end)
		kisteHin(l[1].nr)
	end
	Granaten.beginn()
	Ziele.beginn()
end
function Zk.aus()
	st.an = false
	st.fahrt, st.hilfe, st.extras, st.lage = {}, {}, {}, {}
	Granaten.aus()
	Ziele.aus()
end
function Zk.schritt()
	if not an() then return end
	local jetzt = os.clock()
	local dt = math.clamp(jetzt - st.zuletzt, 0, 1)
	st.zuletzt = jetzt
	if st.gebaut ~= Karten.ordner and Karten.ordner and Karten.aktuell == karte.PLAN then -- Main baut die Karte erst nach beginn()
		st.gebaut = Karten.ordner
		Moebel.aufstellen(st.plaetze, Karten.ordner)
		local stellen: { Vector3 } = {}
		for _, p in st.plaetze do table.insert(stellen, p.pos + Vector3.new(0, 3, 0)) end
		Sprengung.kaufen = stellen -- hinter Waffen und Automaten bleibt die Wand heil
		if Regelwerk.wert("zmStrom") then -- Regel „Strom von Anfang an“
			st.strom = true
			Moebel.strom(Karten.ordner)
		end
		if st.kiste then Moebel.kisteHin(Karten.ordner, st.plaetze[st.kiste.nr]) end
	end
	if Z.runde ~= st.runde then
		st.runde, st.extraWelle = Z.runde, 0
		if Z.runde > 1 then
			for _, k in menschen() do von(k).n = math.min(W.vorrat(von(k).perks), von(k).n + W.JE_WELLE) end
		end
	end
	for _, k in menschen() do
		local z = von(k)
		if z.perks.werk and jetzt >= z.werkAb then
			z.werkAb = jetzt + W.WIRKUNG.werk
			z.n = math.min(W.vorrat(z.perks), z.n + 1)
		end
		if z.perks.helfer and k.lebt and k.hp < k.maxHp and jetzt - (k.letzterSchaden or 0) > 5 then
			k.hp = math.min(k.maxHp, k.hp + W.WIRKUNG.helfer * dt)
			if k.hum then k.hum.Health = k.hp end
		end
	end
	Granaten.schritt()
	Ziele.schritt(jetzt)
	maschinen(jetzt)
	kisteSchritt(jetzt)
	bahnSchritt(jetzt)
	hilfeSchritt(jetzt)
	extrasSchritt(jetzt)
end

-- Was die Anzeige dieses Spielers braucht (im Stand, jede Sekunde und nach jedem Kauf)
function Zk.stand(sp: Player): any
	if not st.an then return nil end
	local k, jetzt = Kampf.von(sp), os.clock()
	local z = if k then von(k) else nil
	local lagen = {}
	for nr in st.lage do
		local l = lageVon(st.plaetze[nr])
		if l then lagen[tostring(nr)] = l end
	end
	local halte = {} -- offene Stationen für den Fahrplan
	for _, p in st.plaetze do
		if p.art == "bahn" then
			if lageVon(p) == "zu" then lagen[tostring(p.nr)] = "zu" end
			if raumOffen(p.raum) then table.insert(halte, p.nr) end
		end
	end
	local liegen = {}
	for _, g in gefallene() do
		if g ~= k then table.insert(liegen, { id = g.spieler.UserId, name = g.name, pos = g.totPos }) end
	end
	local extras = {}
	for _, e in st.extras do table.insert(extras, { nr = e.nr, art = e.art, pos = e.pos, sek = e.bis - jetzt }) end
	local x = st.kiste
	return {
		mal = if Regelwerk.wert("zmPreise") ~= 100 then Regelwerk.wert("zmPreise") / 100 else nil,
		strom = st.strom, offen = st.offenListe, perks = if z then z.perks else {}, plaetze = if z then z.plaetze else W.PLAETZE_START, chanceN = if z then z.chanceN else 0, kaeufe = if z then z.kaeufe else {},
		art = if z then z.art else W.ANFANG.art, n = if z then z.n else 0, bahn = if z then math.max(0, z.bahnAb - jetzt) else 0,
		halb = math.max(0, st.halbBis - jetzt), doppelt = math.max(0, st.doppeltBis - jetzt), schutz = math.max(0, st.schutzBis - jetzt),
		kiste = if x then { nr = x.nr, phase = x.phase, wi = if x.phase == "zeigt" then x.wi else nil, ich = x.wer ~= nil and x.wer == k } else nil,
		ziele = Ziele.stand(k, jetzt), halte = halte, lagen = lagen, liegen = liegen, extras = extras,
	}
end

return Zk
