--!strict
-- Ablauf der Spielart Zombies: Wellen und Pausen, Bosse, Laden, Ersatz-Akkus, Meilensteine und die Eigenarten der neuen Zombies.
-- Die Zahlen stehen in Wellen.luau und ZmLaden.luau. Main.server ruft Zm.schritt alle 0,25 s, Kampf fragt über kleine Haken nach (K.zm…).
local RS = game:GetService("ReplicatedStorage")
local F: any = require(RS.Shared.Fortschritt)
local L = require(RS.Shared.ZmLaden)
local ZombieBau = require(RS.Shared.ZombieBau)
local Netz = require(RS.Shared.Netz)
local Karten = require(script.Parent.Karten)
local ZmWege = require(script.Parent.ZmWege)
local Bosse = require(script.Parent.Bosse)
local Kampf = require(script.Parent.Kampf)
local Spielstand = require(script.Parent.Spielstand)
local W = require(script.Parent.Wellen)
local Regelwerk = require(script.Parent.Rundenregeln) -- private Runden: erste Welle, Leben (normal: ändert nichts)
local ZmKauf = require(script.Parent.ZmKauf) -- [B] Kaufen auf der Karte

local Zm = {}
local Effekt, Meldung = Netz.holen("Effekt"), Netz.holen("Meldung")

-- Main trägt hier seine Tabelle Z und zwei Funktionen ein (Zm.einrichten)
local Z: any = {}
local menschen: () -> { any } = function() return {} end
local hinstellen: (any) -> () = function() end
local st = {
	werte = nil :: any, -- Zahlen der laufenden Welle
	bosse = {} :: { any }, bossOffen = {} :: { string },
	bereit = {} :: { [any]: boolean }, akkus = 0, laeuft = false, runde = 0, aufstehen = false,
	konto = {} :: { [number]: any }, -- UserId → sein Kämpfer in diesem Match: Wer das Spiel verlässt und wiederkommt, macht damit weiter
}
Zm.zustand = st -- (für die Prüfungen)

local function an(): boolean return Z.modus == "zm" and Z.phase == "spiel" end
-- Stelle am Boden unter einer Figur (dort malt der Client Kreise)
local function fuss(k: any, pos: Vector3): Vector3 return pos - Vector3.new(0, 2.3 * (k.groesse or 1), 0) end
local function allen(t: string, gut: boolean?)
	for _, k in menschen() do Meldung:FireClient(k.spieler, t, gut ~= false) end
end

-- ---------- Lebensbalken der Bosse ----------
local function bossAngaben()
	Bosse.angaben(st.bosse)
	Z.zmBoss = st.bosse[1]
end

-- ---------- Aufstellen ----------
Zm.ABSTAND = 22 -- so weit weg vom nächsten Spieler entsteht ein Zombie mindestens (wenn der Rand es hergibt)
Zm.NAEHE = 50 -- Welle 1 bis 9: aber auch nicht weiter weg, sonst wartet man auf sie
Zm.ERSTER_HIEB = 0.5 -- wer eben erst aus dem Boden steigt, schlägt frühestens 1 s + so viele Sekunden später zu
local function dazu(art: any, pos: Vector3): any
	local a = Kampf.zombieArt(art)
	local w = st.werte
	local k = Kampf.neu({ name = a.n, zombie = true, art = art, farbe = ZombieBau.farbe(art) or Color3.fromRGB(96 + math.random(0, 30), 104 + math.random(0, 20), 70 + math.random(0, 20)) })
	k.maxHp = math.max(10, w.leben * a.hp)
	k.tempo = w.tempo * W.tempoArt(art)
	k.hieb = w.hieb
	Kampf.aufstellen(k, pos)
	k.ki.hieb = os.clock() + Zm.ERSTER_HIEB
	return k
end
Zm.dazu = dazu
local einstieg: () -> Vector3
-- Wo stehen die Spieler?
local function orte(): { Vector3 }
	local l = {}
	for _, k in menschen() do
		if k.lebt and k.wurzel then table.insert(l, k.wurzel.Position) end
	end
	return l
end

-- ---------- Einstiege der Karte „Sperrwerk“ ----------
Zm.WEIT = 75 -- ab Welle 10: Zombies steigen höchstens so weit (zu Fuß) vom nächsten Spieler entfernt ein, wenn es geht
-- Schaut gerade ein Spieler auf diese Stelle? (vorn, 55 Grad nach jeder Seite, ohne Wand dazwischen)
local function gesehen(ort: Vector3): boolean
	for _, k in menschen() do
		if k.lebt and k.wurzel then
			local v = ort - k.wurzel.Position
			local b: Vector3 = k.wurzel.CFrame.LookVector
			local l = math.sqrt(v.X * v.X + v.Z * v.Z)
			if l < 90 and v.X * b.X + v.Z * b.Z > 0.57 * l then
				local auge = k.wurzel.Position + Vector3.new(0, 1.45, 0)
				if Kampf.sicht(auge, ort + Vector3.new(0, 1.5, 0)) or Kampf.sicht(auge, ort + Vector3.new(0, 4, 0)) then return true end
			end
		end
	end
	return false
end
function einstieg(): Vector3
	local p = ZmWege.einstieg(orte(), Zm.ABSTAND, if Z.runde <= 9 then Zm.NAEHE else Zm.WEIT, gesehen)
	return (p or ZmWege.start()) + Vector3.new(0, if p then 3.4 else 0.2, 0)
end
Zm.gesehen, Zm.einstieg = gesehen, einstieg -- (für die Prüfungen)
-- Die Karte ist groß: Wer weit zurückbleibt oder nicht vom Fleck kommt, und den gerade keiner sieht, steigt in der Nähe der Spieler neu ein. So zieht
-- sich keine Welle, weil der letzte Zombie noch drei Stockwerke entfernt ist
Zm.NACHZUG = { weit = 130, sek = 5, fest = 9 }
Zm.nachgezogen = 0 -- (für die Prüfungen)
Zm.festgesessen = 0
local function nachziehen()
	local jetzt = os.clock()
	local l = orte()
	if #l == 0 then return end
	for _, k in Kampf.liste do
		if not k.zombie or k.istBoss or not k.lebt or not k.wurzel or not k.ki then continue end
		local ki, p = k.ki, k.wurzel.Position
		if not ki.ortAlt or (p - ki.ortAlt).Magnitude > 4 then ki.ortAlt, ki.ortSeit = p, jetzt end
		local nah = math.huge
		for _, o in l do nah = math.min(nah, (o - p).Magnitude) end
		local weit = (ki.fussWeit or 0) > Zm.NACHZUG.weit
		ki.weitSeit = if weit then ki.weitSeit or jetzt else nil
		local fest = jetzt - ki.ortSeit > Zm.NACHZUG.fest and nah > 14
		if (ki.weitSeit and jetzt - ki.weitSeit > Zm.NACHZUG.sek) or fest then
			if gesehen(p) and not (fest and jetzt - ki.ortSeit > 2 * Zm.NACHZUG.fest) then continue end
			if fest then Zm.festgesessen += 1 else Zm.nachgezogen += 1 end
			local ort = einstieg() + Vector3.new(0, 2.3 * ((k.groesse or 1) - 1), 0)
			k.figur:PivotTo(CFrame.new(ort) * k.wurzel.CFrame.Rotation)
			k.wurzel.AssemblyLinearVelocity = Vector3.zero
			ki.ortAlt, ki.ortSeit, ki.weitSeit, ki.fussAb = nil, nil, nil, 0
			ki.hieb = jetzt + Zm.ERSTER_HIEB
			return -- höchstens einer je Schritt
		end
	end
end

local function bossDazu(id: string)
	local a = Kampf.zombieArt(id)
	local w = st.werte
	local k = Kampf.neu({ name = a.n, zombie = true, art = id, farbe = Color3.fromRGB(110, 114, 80) })
	k.istBoss, k.welle = true, Z.runde
	k.maxHp = W.bossLeben(id, Z.runde, math.max(1, #menschen()))
	k.tempo = w.tempo * a.tempo
	k.hieb = w.hieb
	local ort = if ZmWege.an then ZmWege.bossort(orte(), if id == "titan" then 5.5 else 3.4) else nil
	Kampf.aufstellen(k, if ort then ort + Vector3.new(0, 3.4, 0) else Bosse.startort(Karten.randpunkt(orte(), Zm.ABSTAND))) -- dort, wo ringsum genug Platz ist
	table.insert(st.bosse, k)
	bossAngaben()
end

Zm.bossDazu = bossDazu -- (für die Prüfungen)

local function lebende(): (number, number, number) -- Zombies, Menschen, Flicker
	local z, m, f = 0, 0, 0
	for _, k in Kampf.liste do
		if k.lebt then
			if k.zombie then
				z += 1
				if k.art == 8 then f += 1 end
			elseif k.spieler then
				m += 1
			end
		end
	end
	return z, m, f
end

-- ---------- Wellen ----------
local function welleStart()
	Z.runde += 1
	Z.zmPause = 0
	local r = Z.runde
	local w = W.werte(r, math.max(1, #menschen()))
	st.werte, st.laeuft, st.runde = w, true, r
	st.bosse, st.bossOffen, st.bereit = {}, table.clone(w.bosse), {}
	Z.zmOffen = w.zahl
	Kampf.zmPunkteMal, Kampf.zmGnade = w.punkteMal, w.gnade
	local text = Bosse.ansage(r, w.bosse[1], w.bosse[2])
	if w.besonders == "regen" then
		text ..= " – Krabbler-Regen: doppelte Punkte!"
	elseif w.besonders == "atem" then
		text ..= " – kurz durchatmen"
	end
	for _, k in menschen() do
		k.zmDabei = true
		k.zmSchussVor = k.letzterSchuss
		if not k.lebt then hinstellen(k) end
		Meldung:FireClient(k.spieler, text, true)
		if W.NEU[r] then Meldung:FireClient(k.spieler, W.NEU[r], true) end
	end
end

local function heilen(k: any)
	if not k.lebt or not k.hum then return end
	k.hp = k.maxHp
	k.hum.Health = k.hp
end

-- Geschenkte Punkte (Startgeld, Team-Hilfe): Sie zählen am Ende nicht als Leistung (punkte + ausgegeben), darum gehen sie dort wieder ab
local function schenken(k: any, n: number)
	k.punkte += n
	k.ausgegeben = (k.ausgegeben or 0) - n
	k.zmGeschenkt = (k.zmGeschenkt or 0) + n
end

-- Welle überstanden: Alle stehen wieder und sind repariert, dazu Punkte für die Welle. Als überstanden zählt sie nur, wer von Anfang an dabei war und
-- mindestens einmal geschossen hat: Wer nur herumsteht, wird nicht durchgezogen (weder XP noch Bestwert).
local function welleAus()
	st.laeuft = false
	local r = Z.runde
	local meile = W.meilenstein(r)
	local mit: { any } = {}
	for _, k in menschen() do
		if not k.lebt then hinstellen(k) end
		heilen(k)
		k.punkte += W.bonus(r)
		if k.zmDabei and k.letzterSchuss ~= k.zmSchussVor then
			k.wellen = (k.wellen or 0) + 1
			table.insert(mit, k)
			local p = Spielstand.von(k.spieler)
			local best = if p then p.st.zmBest or 0 else 0
			if Regelwerk.privat then
				-- private Runde: kein Bestwert, kein Lohn, also auch keine Feier dafür
			elseif meile and k.wellen >= r then
				local lohn = Zm.meilenLohn(r)
				Effekt:FireClient(k.spieler, "zmMeile", { r = r, lohn = if p and lohn and best < r then lohn else nil })
			elseif best >= 5 and k.wellen == best + 1 then
				Meldung:FireClient(k.spieler, "Neuer Bestwert: Welle " .. k.wellen, true)
			end
		end
		k.zmDabei = false
	end
	-- Team-Hilfe: Wer mitgekämpft hat und zurückliegt, wird auf das Startgeld aufgefüllt, das ein Neuer jetzt bekäme – so lohnt es sich auch nicht, zu gehen und wiederzukommen
	if #mit > 0 and #menschen() > 1 then
		local soll = W.startgeld(r + 1)
		for _, k in mit do
			local fehlt = soll - (k.punkte + (k.ausgegeben or 0) + (k.zmGeschenkt or 0))
			fehlt = math.floor(fehlt / 10) * 10
			if fehlt >= 50 then
				schenken(k, fehlt)
				Meldung:FireClient(k.spieler, "Team-Hilfe: +" .. fehlt .. " Punkte", true)
			end
		end
	end
	Kampf.zmPunkteMal = 1
	Z.zmPause = os.clock() + W.pause(r + 1)
end

-- Der Lohn eines Meilensteins ist ein Erfolg (einmalig, wird mit dem Match gutgeschrieben): Text dazu, zum Beispiel „200 Coins + 5 Juwelen“
function Zm.meilenLohn(r: number): string?
	for _, a in F.ERFOLG_STUFEN.zmBest do
		if a.v == r then return F.erfolgLohn(a.c, a.g) end
	end
	return nil
end

-- Private Runde, die gleich mit einer späteren Welle beginnt: Jeder bekommt das Startgeld, das ein Neuer in dieser Welle bekäme, und dazu die Pause vor
-- dieser Welle, um es auszugeben. Wer später dazukommt, bekommt es ohnehin (dazuKommen rechnet mit Z.runde)
local function vorsprung(jetzt: number)
	local start: number = Regelwerk.wert("startWelle")
	if start <= 1 then return end
	Z.runde = start - 1
	for _, k in menschen() do schenken(k, W.startgeld(start) - W.START) end
	Z.zmPause = jetzt + math.max(W.VORSPRUNG, W.pause(start))
end

-- Ein Schritt des Ablaufs (Main, alle 0,25 s); "ende": Das Match ist aus
function Zm.schritt(): string?
	local jetzt = os.clock()
	local l = menschen()
	if #l == 0 then return "ende" end
	ZmKauf.schritt() -- [B]
	local lebend, stehen, flicker = lebende()
	if stehen == 0 and Z.runde > 0 and not st.aufstehen then return "ende" end
	if #st.bosse > 0 then bossAngaben() end
	if ZmWege.an and st.laeuft then nachziehen() end
	if not st.laeuft then
		if Z.runde == 0 and stehen > 0 then vorsprung(jetzt) end
		if Z.zmPause == 0 then Z.zmPause = jetzt + W.pause(Z.runde + 1) end
		-- alle bereit: gleich weiter
		local alle = Z.runde > 0
		for _, k in l do
			if not st.bereit[k.spieler] then alle = false end
		end
		if alle then Z.zmPause = math.min(Z.zmPause, jetzt + W.BEREIT) end
		if jetzt >= Z.zmPause then welleStart() end
		return nil
	end
	if #st.bossOffen > 0 then
		bossDazu(table.remove(st.bossOffen, 1) :: string)
		return nil
	end
	if Z.zmOffen <= 0 and lebend == 0 then
		welleAus()
		return nil
	end
	local platz = st.werte.zugleich - lebend
	if Z.zmOffen > 0 and platz > 0 then
		local art = W.wahl(Z.runde, math.random(), st.werte.besonders)
		if art == 8 and flicker >= W.FLICKER_MAX then art = 1 end
		-- Neue Art angekündigt: Der erste Zombie dieser Welle ist auch einer
		if W.NEU[Z.runde] and Z.zmOffen == st.werte.zahl then art = W.NEUE_ART[W.block(Z.runde)] end
		local ort = if ZmWege.an then einstieg() else Karten.randpunkt(orte(), Zm.ABSTAND, if Z.runde <= 9 then Zm.NAEHE else nil)
		-- Rudel kommen gemeinsam aus einer Ecke
		local n = math.min(Z.zmOffen, W.art(art).rudel or 1, platz)
		for i = 1, n do
			Z.zmOffen -= 1
			local o = ort
			if i > 1 then
				local e = if ZmWege.an then ZmWege.neben(ort, 5) else Karten.endpunkt(ort + Vector3.new(math.random(-6, 6), 0, math.random(-6, 6)))
				if e then o = Vector3.new(e.X, ort.Y, e.Z) end
			end
			dazu(art, o)
		end
	end
	return nil
end

-- Neues Match
function Zm.beginn()
	st.werte, st.bosse, st.bossOffen, st.bereit = nil, {}, {}, {}
	st.akkus, st.laeuft, st.aufstehen = W.AKKU.start, false, false
	st.konto = {}
	Kampf.zmPunkteMal = 1
	bossAngaben()
	ZmKauf.beginn() -- [B]
end

-- Match aus: keine Balken mehr
function Zm.aus()
	st.bosse, st.bossOffen, st.laeuft, st.aufstehen = {}, {}, false, false
	Kampf.zmGnade = 0
	bossAngaben()
	ZmKauf.aus() -- [B]
end

-- ---------- Spieler ----------
-- Wer dazukommt (neu = nicht aus der Lobby zurück): Startgeld nach Welle; „ausgegeben“ zieht das Geschenkte am Ende wieder ab. Wahr, wenn er sofort mitspielen darf.
function Zm.dazuKommen(k: any, neu: boolean): boolean
	k.zmStufen = k.zmStufen or {}
	local konto = st.konto[k.spieler.UserId]
	st.konto[k.spieler.UserId] = k
	if neu then
		local geld = W.startgeld(math.max(1, Z.runde))
		k.punkte, k.ausgegeben, k.zmGeschenkt = W.START, 0, 0
		if konto then
			-- In diesem Match war er schon: seine Punkte, Käufe und Stufen von vorhin. Bekäme er stattdessen neues Startgeld, könnte man es für Türen ausgeben, gehen, wiederkommen und so weiter
			for _, feld in { "punkte", "ausgegeben", "zmGeschenkt", "zmStufen", "zm", "zmWaffe" } do k[feld] = konto[feld] end
			geld -= k.punkte + (k.ausgegeben or 0) + (k.zmGeschenkt or 0) -- wie die Team-Hilfe: nur, was ihm inzwischen fehlt
			if geld > 0 then schenken(k, geld) end
		else
			schenken(k, geld - W.START)
		end
		local p = Spielstand.von(k.spieler)
		k.zmBestVor = if p then p.st.zmBest or 0 else 0
	end
	k.maxHp = Regelwerk.leben(L.leben(k.zmStufen.panzer or 0) + ZmKauf.mehrLeben(k)) -- [B] Perk Stahlhaut
	return Z.runde == 0 or not st.laeuft
end

-- Springt ein Ersatz-Akku ein, wenn jetzt niemand mehr steht?
local function akkuDa(): boolean
	if not an() or st.akkus <= 0 then return false end
	local _, stehen = lebende()
	return stehen == 0
end
-- Sekunden bis zum Wiederkommen (Main, Anzeige beim Tod); nil = kein Akku im Spiel
function Zm.akkuSek(): number?
	return if akkuDa() then W.AKKU.sek else nil
end

-- Ein Mensch ist gefallen. Wahr, wenn er mit einem Ersatz-Akku an Ort und Stelle wieder aufsteht (dann gilt keine Wartezeit).
function Zm.gefallen(k: any): boolean
	if st.aufstehen or not akkuDa() then return false end
	st.akkus -= 1
	st.aufstehen = true
	local tode, ort = k.t, k.totPos
	task.delay(W.AKKU.sek, function()
		st.aufstehen = false
		if not an() or k.lebt or k.t ~= tode or not table.find(Kampf.liste, k) then return end
		if typeof(ort) == "Vector3" and ort.Y > (if ZmWege.an then -20 else -5) and not Karten.imMauerwerk(ort) then Kampf.aufstellen(k, ort + Vector3.new(0, 0.6, 0)) else hinstellen(k) end
		local jetzt = os.clock()
		k.schutzBis, k.schutzFest = jetzt + W.AKKU.schutz, jetzt + W.AKKU.schutz -- dieser Schutz hält auch, wenn man gleich schießt
		if not k.wurzel then return end
		local mitte: Vector3 = k.wurzel.Position
		-- Druckwelle: Wer zu nah steht, wird weggeschoben und schlägt kurz nicht zu
		for _, z in Kampf.liste do
			if z.zombie and z.lebt and z.wurzel then
				local v = z.wurzel.Position - mitte
				local flach = Vector3.new(v.X, 0, v.Z)
				if flach.Magnitude < W.AKKU.stoss and math.abs(v.Y) < 9 then -- nicht durch die Decke
					z.ki.hieb = jetzt + 1
					if not z.istBoss then z.wurzel.AssemblyLinearVelocity += (if flach.Magnitude > 0.1 then flach.Unit else Vector3.xAxis) * 55 + Vector3.new(0, 12, 0) end
				end
			end
		end
		Effekt:FireAllClients("zmAkku", { pos = fuss(k, mitte), r = W.AKKU.stoss, id = k.spieler.UserId })
		allen(if st.akkus == 0 then "Ersatz-Akku eingesetzt – das war der letzte!" else "Ersatz-Akku eingesetzt. Übrig: " .. st.akkus)
	end)
	return true
end

-- ---------- Zombies fallen ----------
local function knall(pos: Vector3, r: number, spielerSchaden: number, zombieAnteil: number, von: any, wer: any)
	Effekt:FireAllClients("explosion", { pos = pos, r = r })
	for _, z in table.clone(Kampf.liste) do
		if not z.lebt or not z.wurzel or (z.wurzel.Position - pos).Magnitude >= r or Kampf.hinterWand(pos, 1, z) then continue end
		if z.zombie then
			if zombieAnteil > 0 and von and not z.istBoss then Kampf.schaden(z, z.maxHp * zombieAnteil, von, false, z.wurzel.Position, { quelle = pos, kette = true }) end
		else
			Kampf.schaden(z, spielerSchaden * z.werte.ruestung, wer, false, pos, { quelle = pos })
		end
	end
end
Zm.ZUENDER = { r = 9, warn = 0.75, mal = 2 } -- Radius, Sekunden Warnung, Schaden als Vielfaches eines Hiebs
Zm.KETTE = { r = 10, warn = 0.6, mal = 1.2, zombies = 0.6 }

function Zm.zombieTod(k: any, taeter: any)
	ZmKauf.zombieTod(k, taeter) -- [B] lässt manchmal ein Extra fallen
	if k.art == 7 and an() then
		-- Kettenzünder: Wo er fällt, geht gleich darauf seine Ladung hoch. Sie trifft auch Zombies – und zündet die nächsten
		local pos: Vector3 = k.totPos
		local hieb = k.hieb or 16
		Effekt:FireAllClients("zmZuend", { pos = fuss(k, pos), r = Zm.KETTE.r, sek = Zm.KETTE.warn })
		task.delay(Zm.KETTE.warn, function()
			if an() and Kampf.laeuft then knall(pos, Zm.KETTE.r, hieb * Zm.KETTE.mal, Zm.KETTE.zombies, if taeter and taeter.spieler and taeter.lebt then taeter else nil, k) end
		end)
	end
	local i = table.find(st.bosse, k)
	if not i then return end
	table.remove(st.bosse, i)
	bossAngaben()
	-- Boss besiegt: Belohnung für alle, die mitspielen (auch wer gerade am Boden liegt)
	local neu = st.akkus < W.AKKU.max
	if neu then st.akkus = math.min(W.AKKU.max, st.akkus + W.AKKU.jeBoss) end
	local lohn = Bosse.ARTEN[k.art].belohnung
	for _, m in menschen() do
		m.punkte += lohn
		Meldung:FireClient(m.spieler, k.name .. " besiegt: +" .. lohn .. " Punkte für alle!", true)
		if neu then Meldung:FireClient(m.spieler, "+1 Ersatz-Akku", true) end
	end
end

-- ---------- Haken in Kampf ----------
Kampf.ARTEN = W.ARTEN
-- Schaden an einem Zombie: Verstärkung des Schützen, Schild von vorn
Kampf.zmSchaden = function(ziel: any, betrag: number, von: any, kopf: boolean?, o: any): number
	if not ziel.zombie or not von or not von.spieler then return betrag end
	if o and o.kette then return betrag end
	betrag *= L.kraft(von.zmStufen and von.zmStufen.kraft or 0)
	local art = W.ARTEN[ziel.art]
	if art and art.front and not kopf and o and o.fx and ziel.wurzel and von.wurzel then
		local v: Vector3 = von.wurzel.Position - ziel.wurzel.Position
		local b: Vector3 = ziel.wurzel.CFrame.LookVector
		local flach, blick = Vector3.new(v.X, 0, v.Z), Vector3.new(b.X, 0, b.Z)
		if flach.Magnitude > 0.1 and blick.Magnitude > 0.1 and flach.Unit:Dot(blick.Unit) > 0.4 then
			betrag *= art.front
			local jetzt = os.clock()
			if jetzt >= (ziel.schildWort or 0) then
				ziel.schildWort = jetzt + 0.7
				Effekt:FireClient(von.spieler, "wort", { pos = ziel.wurzel.Position + Vector3.new(0, 1, 0), t = "Schild", farbe = Color3.fromRGB(127, 231, 255), ton = "schild" })
			end
		end
	end
	return betrag
end
-- Magazin und Nachladen nach den gekauften Stufen (Schaden und Feuerrate der Waffe bleiben)
Kampf.zmWerte = function(k: any)
	local n = k.zmStufen and k.zmStufen.magazin or 0
	if n > 0 then k.werte.mag, k.werte.reload = L.magazin(k.werte.mag, n), L.nachladen(k.werte.reload, n) end
end
Kampf.zmFigur = function(k: any)
	if W.ARTEN[k.art] then ZombieBau.anziehen(k.figur, k.art) end
end
Kampf.zmBasis = function(art: any): any
	return if W.ARTEN[art] then W.ARTEN[art].basis else art
end

-- Eigenarten der Zombies, bei jedem Denkschritt vor dem Laufen gefragt; wahr = er bleibt stehen
Kampf.zmDenken = function(k: any, ziel: any, abstand: number): boolean
	local art, jetzt = k.art, os.clock()
	if art == 4 or art == 7 then
		-- Zünder: Neben dem Spieler bleibt er stehen, der Kreis am Boden füllt sich, dann knallt es. Wer wegläuft oder ihn vorher erledigt, bleibt heil
		if k.zuendAb then
			if jetzt < k.zuendAb then return true end
			local pos: Vector3 = k.wurzel.Position
			local hieb = (k.hieb or 16) * Zm.ZUENDER.mal
			local a = k.art
			k.art = 4 -- geht hier selbst hoch, nicht noch einmal als Kette
			Kampf.tot(k, nil, false)
			k.art = a
			knall(pos, Zm.ZUENDER.r, hieb, 0, nil, k)
			return true
		end
		if abstand < 5.4 and not Kampf.hinterWand(k.wurzel.Position, k.groesse or 1, ziel) then
			k.zuendAb = jetzt + Zm.ZUENDER.warn
			Effekt:FireAllClients("zmZuend", { pos = fuss(k, k.wurzel.Position), r = Zm.ZUENDER.r, sek = Zm.ZUENDER.warn })
			return true
		end
	elseif art == 8 then
		-- Flicker: repariert alle 3 s die Zombies um sich herum
		if jetzt >= (k.pulsAb or 0) then
			local einer = false
			for _, z in Kampf.liste do
				if z ~= k and z.zombie and z.lebt and z.wurzel and not z.istBoss and z.hp < z.maxHp and (z.wurzel.Position - k.wurzel.Position).Magnitude < 14 and math.abs(z.wurzel.Position.Y - k.wurzel.Position.Y) < 9 then
					z.hp = math.min(z.maxHp, z.hp + 0.12 * z.maxHp)
					if z.hum then z.hum.Health = z.hp end
					einer = true
				end
			end
			k.pulsAb = jetzt + (if einer then 3 else 0.5)
			if einer then Effekt:FireAllClients("zmPuls", { pos = fuss(k, k.wurzel.Position), r = 14 }) end
		end
	end
	return false
end

-- Der Boss ruft: kleine Krabbler tauchen rund um ihn auf (nie mehr Zombies als erlaubt; allein ruft er einen, zu zweit zwei, ab drei Spielern drei)
Kampf.beiRuf = function(boss: any, anzahl: number, wo: Vector3?) -- wo: nur dort, sonst rund um ihn
	if not an() or not boss.wurzel or not st.werte then return end
	local mitte: Vector3 = wo or boss.wurzel.Position
	local weit = if wo then 0 else 7
	anzahl = math.min(anzahl, math.max(1, #menschen()))
	for i = 1, math.min(anzahl, st.werte.zugleich - (lebende())) do
		local w = i / anzahl * math.pi * 2 + math.random()
		local ort = if ZmWege.an then ZmWege.neben(mitte, weit) else Karten.endpunkt(mitte + Vector3.new(math.cos(w) * weit, 0, math.sin(w) * weit))
		if ort then dazu(2, Vector3.new(ort.X, (if ZmWege.an then ort.Y else 0) + 3.4, ort.Z)) end
	end
end

-- ---------- Laden ----------
-- Verstärken, Panzerung, Munition, Reparatur und „bereit“ (Waffen: Kampf.zmKauf)
function Zm.kaufen(sp: Player, was: any)
	local k = Kampf.von(sp)
	if not k or not an() or type(was) ~= "string" then return end
	if was == "bereit" then
		if not st.laeuft and Z.runde > 0 then st.bereit[sp] = true end
		return
	end
	if not k.lebt then return end
	local stufen: { [string]: number } = k.zmStufen or {}
	k.zmStufen = stufen
	local preis: number?
	if was == "repar" then
		if k.hp >= k.maxHp then
			Meldung:FireClient(sp, "Du bist schon ganz heil", false)
			return
		end
		preis = L.reparatur(Z.runde)
	elseif L.VON[was] then
		preis = L.preis(was, (stufen[was] or 0) + 1)
		if not preis then
			Meldung:FireClient(sp, "Du hast schon die höchste Stufe.", false)
			return
		end
	else
		return
	end
	local p: number = preis :: number
	if k.punkte < p then
		Meldung:FireClient(sp, "Zu wenig Punkte (" .. p .. " nötig).", false)
		return
	end
	k.punkte -= p
	k.ausgegeben = (k.ausgegeben or 0) + p
	if was == "repar" then
		heilen(k)
		Meldung:FireClient(sp, "Repariert", true, "laden")
		return
	end
	stufen[was] = (stufen[was] or 0) + 1
	if was == "panzer" then
		local mehr = Regelwerk.leben(L.leben(stufen.panzer) - L.leben(stufen.panzer - 1))
		k.maxHp += mehr
		k.hp += mehr
		if k.hum then
			k.hum.MaxHealth = k.maxHp
			k.hum.Health = k.hp
		end
	elseif was == "magazin" then
		Kampf.ausruestung(k) -- dieselbe Waffe noch einmal, mit dem größeren Magazin
	end
	Meldung:FireClient(sp, L.VON[was].n .. " (Stufe " .. stufen[was] .. ")", true, "laden")
end

-- Was das Menü und die Anzeige dieses Spielers brauchen (im Stand, jede Sekunde)
function Zm.stand(sp: Player): any
	local k = Kampf.von(sp)
	local p = Spielstand.von(sp)
	local pause = if Z.phase == "spiel" and not st.laeuft and Z.zmPause > 0 and Z.runde > 0 then math.max(0, math.ceil(Z.zmPause - os.clock())) else nil
	local bereit = 0
	for _, m in menschen() do
		if st.bereit[m.spieler] then bereit += 1 end
	end
	return {
		stufen = if k then k.zmStufen or {} else {}, akkus = st.akkus, pause = pause, bereit = if pause then bereit else nil, ich = st.bereit[sp] == true, menschen = #menschen(),
		best = math.max(if p then p.st.zmBest or 0 else 0, if k then k.wellen or 0 else 0),
		neu = k ~= nil and (k.wellen or 0) > (k.zmBestVor or 0), -- in diesem Match verbessert
		kauf = ZmKauf.stand(sp), -- [B]
		naechst = if pause then W.besonders(Z.runde + 1) else nil,
	}
end

function Zm.einrichten(o: any)
	Z, menschen, hinstellen = o.Z, o.menschen, o.hinstellen
	ZmKauf.einrichten({ Z = Z, menschen = menschen }) -- [B]
end

return Zm
