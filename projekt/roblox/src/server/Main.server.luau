--!strict
-- Blechduell für Roblox – Ablauf auf dem Server: Pause mit Abstimmung → Match → Ergebnis → von vorn.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local D: any = require(RS.Shared.Daten)
local R = require(RS.Shared.Regeln)
local P: any = require(RS.Shared.PerkDaten)
local Bau = require(RS.Shared.Bau)
local SkinBild = require(RS.Shared.SkinBild)
local Truhen = require(RS.Shared.Truhen)
local os = require(RS.Shared.Uhr).os -- die Spieluhr: steht, solange das Match pausiert
local Netz = require(RS.Shared.Netz)
Netz.anlegen()
local Karten = require(script.Parent.Karten)
local Spielstand = require(script.Parent.Spielstand)
local Besitzer = require(script.Parent.Besitzer)
local Kauf = require(script.Parent.Kauf)
local Ladenstand = require(script.Parent.Ladenstand)
local Freunde = require(script.Parent.Freunde) -- kleiner Dank für Matches mit Freunden
local Kampf = require(script.Parent.Kampf)
local Zombies = require(script.Parent.Zombies)
local ZmKauf, Granaten = require(script.Parent.ZmKauf), require(script.Parent.Granaten) -- [B]
local Lernen = require(script.Parent.Lernen)
local Weise = require(script.Parent.Spielweise)
local Raketen = require(script.Parent.Raketen)
local Lobby = require(script.Parent.Lobby)
local Bestenliste = require(script.Parent.Bestenliste)
local Regelwerk = require(script.Parent.Rundenregeln) -- Zeit, Ziel, Bots … dieser Runde (normal: genau die Werte von hier)
local Spielereien = require(script.Parent.Spielereien)
local Zusatz = require(script.Parent.Zusatz) -- Ereignisse und Belohnungen der Spielarten
local Privat: any = require(script.Parent.Privat) -- private Runden
local Pause = require(script.Parent.Pause) -- gemeinsam anhalten
local Spielwahl = require(RS.Shared.Spielwahl) -- Runden, Länge, Spielerzahl, Bots aus dem Menü nach der Wahl
local RD: any = require(RS.Shared.RaketenDaten)
local ZmKarte = require(RS.Shared.ZmKarte)
local Gesten = require(RS.Shared.Gesten)

local VERSION = "R-4.16 (nach Blechduell 0.53.0-beta)"
local PAUSE_SEK = 22
local ENDE_SEK = 12
local FUELLEN = 6 -- so viele Kämpfer stehen mindestens auf dem Feld (Rest sind Bots)
local MODI = {
	dm = { n = "Deathmatch", d = "Jeder gegen jeden. Wer zuerst 20 Abschüsse hat, gewinnt.", ziel = 20, sek = 360 },
	tdm = { n = "Team-Deathmatch", d = "Rot gegen Blau. Das Team mit 50 Abschüssen gewinnt.", ziel = 50, sek = 420 },
	gg = { n = "Gun Game", d = "Jeder Abschuss gibt die nächste Waffe. Wer alle Stufen schafft, gewinnt.", ziel = 0, sek = 480 },
	bz = { n = "Blitz", d = "Ein Treffer reicht – für alle. Jedes Leben mit einer zufälligen Waffe. Wer den Anführer erwischt, kassiert das Kopfgeld (+2). Wer zuerst 25 hat, gewinnt.", ziel = 25, sek = 180 },
	kl = { n = "Klassik", d = "Alle mit dem Blaster. Wer als Letzter steht, gewinnt die Runde. Nach jeder Runde wählt jeder eine Fähigkeit. 5 Rundensiege gewinnen.", ziel = 5, sek = 0 },
	rk = { n = "Raketenkrieg", d = "Rot gegen Blau, alle mit dem Blaster. Jedes Team hat eine Basis. Schrott verdienen, Verteidigung bauen und Raketen auf den Kern des Gegners schießen. Fällt ein Kern, ist Schluss.", ziel = 0, sek = RD.ZEIT },
	zm = { n = "Zombies", d = "Gemeinsam gegen Wellen von Schrott-Zombies. Punkte geben neue Waffen.", ziel = 0, sek = 0 },
}
local KL_RUNDE_SEK = 150 -- Klassik: längste Dauer einer Runde
local KL_WAHL_SEK = 30 -- so lange darf man eine Fähigkeit aussuchen
local KL_NACH_SEK = 1.9 -- Pause nach dem Ende einer Runde
local ZM_WIEDER_SEK = 30 -- Zombies: Wer gefallen ist oder mitten in einer Welle dazukommt, steht spätestens nach dieser Zeit auf dem Feld
local STILL_SEK = tonumber(workspace:GetAttribute("StillSek")) or 120 -- so lange darf man im Match nichts tun, dann wartet man in der Lobby (Tests stellen es über das Attribut ein)

Players.CharacterAutoLoads = false
workspace.Gravity = 93.75 -- Schwerkraft des Browser-Spiels (1500 Einheiten/s² bei 16 Einheiten je Stud)
StarterPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
StarterPlayer.EnableMouseLockOption = false
do
	local e = Instance.new("Folder")
	e.Name = "Effekte"
	e.Parent = workspace
end

local Stand = Netz.holen("Stand")
local Meldung = Netz.holen("Meldung")
local Z = {
	wartet = false, phase = "pause", modus = "dm", karte = 1, bis = 0, start = 0, wahl = {} :: { any }, stimmen = {} :: { [Player]: number },
	kl = { phase = "kampf", bis = 0, angebot = {} :: { [any]: { string } }, dran = {} :: { [any]: boolean }, neu = {} :: { [any]: boolean }, sieger = nil :: any, umbau = false, tauschBis = 0 }, mitte = nil :: { number }?,
	sieger = nil :: string?, siegerId = nil :: any, siegerTeam = nil :: number?, runde = 0, zmOffen = 0, zmPause = 0, ergebnis = {} :: { [Player]: any },
	teamRest = { 0, 0 }, -- Abschüsse von Kämpfern, die ihr Team verlassen haben (die Punkte bleiben am Team)
	zmBoss = nil :: any, podest = nil :: { any }?, top = nil :: { any }?,
	wunsch = {} :: { [Player]: any }, -- zu jeder Stimme: was derjenige eingestellt hat { wahl, nr (Reihenfolge) }
	stimmNr = 0,
	serie = nil :: any, -- mehrere Runden hintereinander: { nr, von, wahl (Start der Serie), siege = { [Name]: Zahl } }
	untaetig = {} :: { [Player]: any }, -- wartet in der Lobby, weil er im Match nichts tat: { werte = gemerkter Stand, pos, blick, ab }
}

local function teamModus(): boolean
	return Z.modus == "tdm" or (Z.modus == "rk" and not Kampf.rkAlle)
end

local function karte(): any
	if Z.modus == "zm" and Z.phase ~= "pause" then return ZmKarte.PLAN end
	return if Z.modus == "rk" and Z.phase ~= "pause" then D.RAKETENKARTE else (D.KARTEN[Z.karte] or D.KARTEN[1])
end

local function menschen(): { any }
	local l = {}
	for _, k in Kampf.liste do
		if k.spieler then table.insert(l, k) end
	end
	return l
end

-- Der Besitzer filmt (Besitzer-Menü): kein eigener Roboter, aber das Match läuft für ihn weiter
local function filmt(sp: Player): boolean
	return sp:GetAttribute("Film") == true
end
local function filmAus()
	for _, sp in Players:GetPlayers() do
		if filmt(sp) then sp:SetAttribute("Film", nil) end
	end
end
local function niemandDa(): boolean
	if #menschen() > 0 then return false end
	for _, sp in Players:GetPlayers() do
		if filmt(sp) then return false end
	end
	return true
end

-- Punkte eines Teams: Abschüsse aller, die da sind, und derer, die gegangen sind. teamAbzug: Abschüsse, die ein Rückkehrer aus der
-- Lobby mitbringt – sie zählen schon in teamRest (vielleicht sogar beim anderen Team).
local function teamPunkte(t: number): number
	local s: number = Z.teamRest[t + 1]
	for _, k in Kampf.liste do
		if k.team == t and not k.zombie then s += k.k - (k.teamAbzug or 0) end
	end
	return s + (if Z.modus == "tdm" then Zusatz.ruf("punkte", t) or 0 else 0)
end

-- Ein Kämpfer verlässt das laufende Match (Spieler geht, Bot macht Platz): Seine Abschüsse bleiben beim Team
local function kaempferWeg(k: any)
	if teamModus() and k.team ~= nil and not k.zombie then Z.teamRest[k.team + 1] += k.k - (k.teamAbzug or 0) end
	if Z.modus == "rk" then Raketen.geht(k) end
	Zusatz.ruf("geht", k)
	Z.kl.angebot[k] = nil -- Klassik: Auf seine Wahl wartet niemand mehr
	Kampf.entfernen(k)
end

local function tafel()
	local l = {}
	for _, k in Kampf.liste do
		if not k.zombie then
			local punkte = k.punkte + (if Z.modus == "zm" and Z.phase == "ende" then k.ausgegeben or 0 else 0) -- im Spiel ist es das Geld für den Laden, am Ende die Leistung
			table.insert(l, { id = k.id, name = k.name, k = k.k, t = k.t, team = if Kampf.rkAlle then nil else k.team, farbe = Kampf.akzent(k), bot = k.bot, stufe = k.ggStufe, punkte = punkte, lebt = k.lebt, uid = k.spieler and k.spieler.UserId, wellen = if k.spieler and Z.modus == "zm" then k.wellen or 0 else nil })
		end
	end
	table.sort(l, function(a: any, b: any)
		-- Trafen zwei zugleich das Ziel: Oben steht am Ende, wen auch Überschrift und Treppchen nennen
		if Z.phase == "ende" and Z.siegerId ~= nil and (a.id == Z.siegerId) ~= (b.id == Z.siegerId) then return a.id == Z.siegerId end
		if Z.modus == "gg" and a.stufe ~= b.stufe then return a.stufe > b.stufe end
		if (Z.modus == "zm" or Z.modus == "bz" or Z.modus == "kl" or Z.modus == "rk") and a.punkte ~= b.punkte then return a.punkte > b.punkte end
		if a.k ~= b.k then return a.k > b.k end
		return a.t < b.t
	end)
	return l
end

-- Wie sieht ein Kämpfer aus, und was hat er geleistet? Namen und Punkte stehen schon in der Tafel, darum reicht dafür die Nummer.
local function aussehen(k: any): any
	return { id = k.id, farbe = if teamModus() or Kampf.rkAlle then Kampf.akzent(k):Lerp(k.farbe, 0.25) else k.farbe, arm = k.arm, skin = k.skin, hut = k.hut, au = k.aura, wi = k.wi, hs = k.hs, d = math.floor(k.d + 0.5),
		g = if k.spieler then Spielstand.geste(k.spieler) else Gesten.LISTE[math.random(2, #Gesten.LISTE)].id, -- Bots zeigen auch, was man noch nicht hat
		lack = if k.spieler then Spielstand.lack(k.spieler, D.WAFFEN[k.wi].id) else nil } -- die Abschüsse dieses Matches sind hier schon gutgeschrieben
end
-- Siegerehrung und Rangkarten (nur in der Endmeldung). Treppchen: in Teamspielen die drei Besten des Siegerteams (unentschieden: aller), bei Zombies
-- die ganze Gruppe. Karten: die ersten drei der Tafel, gleich aus welchem Team.
local TREPPCHEN, GRUPPE = 3, 8
local function karten(t: { any }): { any }
	local l: { any } = {}
	for i = 1, math.min(3, #t) do
		for _, k in Kampf.liste do
			if k.id == t[i].id then
				table.insert(l, aussehen(k))
				break
			end
		end
	end
	return l
end
local function podest(t: { any }): { any }
	local l: { any } = {}
	for _, e in t do
		if teamModus() and Z.siegerTeam ~= nil and e.team ~= Z.siegerTeam then continue end
		for _, k in Kampf.liste do
			if k.id == e.id then
				table.insert(l, aussehen(k))
				break
			end
		end
	end
	for i = #l, (if Z.modus == "zm" then GRUPPE else TREPPCHEN) + 1, -1 do l[i] = nil end
	return l
end

-- Stimmen je Portal
local function stimmenZahl(): { number }
	local zaehl = {}
	for i = 1, #Z.wahl do zaehl[i] = 0 end
	for _, i in Z.stimmen do
		if zaehl[i] then zaehl[i] += 1 end
	end
	return zaehl
end

local function senden(nur: Player?)
	local pause = Z.phase == "pause" -- nur dann braucht jemand die Abstimmung: Sieben Einträge mit Beschreibung gingen sonst im Match jede Sekunde umsonst hinaus
	local zomb = 0
	for _, k in Kampf.liste do
		if k.zombie and k.lebt then zomb += 1 end
	end
	-- ohneUhr: keine Uhr oben (Zombies). Klassik hat zwar keine Match-Uhr, aber eine Uhr je Runde – die zeigt das Spiel.
	local s: any = {
		version = VERSION, phase = Z.phase, modus = Z.modus, modusName = MODI[Z.modus].n, modusText = if Kampf.rkAlle then "Jeder für sich: eigene Stellung, eigener Kern. Wer am Ende die meisten Punkte hat, gewinnt" else MODI[Z.modus].d, alle = if Kampf.rkAlle then true else nil, karte = karte().n,
		wartet = Z.wartet and Z.phase == "pause", rest = if Z.wartet and Z.phase == "pause" then 0 else math.max(0, math.ceil((if Z.modus == "kl" and Z.phase == "spiel" then Z.kl.bis else Z.bis) - os.clock())), klPhase = if Z.modus == "kl" then Z.kl.phase else nil, ohneUhr = Z.phase == "spiel" and MODI[Z.modus].sek == 0 and Z.modus ~= "kl", ziel = Regelwerk.ziel(MODI[Z.modus].ziel), stufen = #Kampf.ggFolge,
		tafel = tafel(), teams = { teamPunkte(0), teamPunkte(1) }, wahl = if pause then Z.wahl else {}, stimmen = if pause then stimmenZahl() else {}, sieger = Z.sieger, siegerTeam = Z.siegerTeam, podest = Z.podest, top = Z.top,
		boss = if Z.zmBoss then { name = Z.zmBoss.name, leben = math.max(0, math.ceil(Z.zmBoss.hp)), max = math.ceil(Z.zmBoss.maxHp), zahl = #Zombies.zustand.bosse } else nil,
		runde = Z.runde, zombies = zomb + Z.zmOffen + #Zombies.zustand.kommen, mitte = if Karten.aktuell then { Karten.aktuell.w, Karten.aktuell.h } else Z.mitte or { 100, 60 },
		regeln = Regelwerk.kurz(), -- was in dieser Runde anders ist als sonst
		pause = nil :: any,
		serie = if Z.serie then { nr = Z.serie.nr, von = Z.serie.von } else nil,
	}
	-- Klassik: Jeder sieht nur sein eigenes Angebot an Fähigkeiten und seine eigenen Stufen
	local function eigenes(sp: Player)
		s.ergebnis = Z.ergebnis[sp]
		s.meineStimme = Z.stimmen[sp]
		s.pause = Pause.stand(sp)
		s.untaetig = if Z.untaetig[sp] then true else nil
		s.klWahl, s.ups, s.rk = nil, nil, nil
		local k = Kampf.von(sp)
		s.mehr = if Z.phase ~= "pause" then Zusatz.ruf("stand", k, sp) else nil
		s.privat = Privat.stand(sp)
		s.zm = if Z.modus == "zm" and Z.phase ~= "pause" then Zombies.stand(sp) else nil
		if Z.modus == "rk" and Z.phase ~= "pause" and Raketen.seiten[1] then s.rk = Raketen.stand(k) end
		if Z.modus == "kl" and k then
			s.ups = k.ups
			local a = Z.phase == "spiel" and Z.kl.angebot[k] -- auch mitten in der Runde: Wer gefallen ist, wählt schon
			if a then
				local l = {}
				for i, id in a do
					local u = P.VON[id]
					l[i] = { id = id, n = u.n, d = u.d, r = u.r, selten = P.SELTEN[u.r].n, farbe = P.SELTEN[u.r].farbe, stufe = (k.ups[id] or 0) + 1, max = u.max }
				end
				s.klWahl = l
			end
		end
		Stand:FireClient(sp, table.clone(s))
	end
	if nur then
		eigenes(nur)
	else
		for _, sp in Players:GetPlayers() do
			local ok, f = pcall(eigenes, sp) -- ein kaputter Stand nimmt den anderen nicht die Anzeige
			if not ok then warn("[Blechduell] Stand senden:", f) end
		end
	end
end

local function skinFarben(sp: Player, nr: number): (Color3, Color3?)
	local skin = Spielstand.kleid(sp).skin
	local s = D.SKINS[skin + 1]
	if s and skin > 0 and s.c1 then return Bau.farbe(s.c1), Bau.farbe(s.arm or s.c2) end
	return Bau.farbe(D.FARBEN[(nr - 1) % #D.FARBEN + 1]), nil
end

-- Aura und Schussfarbe, die dieser Spieler gerade trägt (0 = keine)
local function zierde(sp: Player): (number, number)
	local k = Spielstand.kleid(sp)
	return k.aura, k.schuss
end

-- Lobby: In der Pause stehen alle Spieler in der Halle (statt ohne Figur vor einem Menü)
local LOBBY_SEK = 20 -- so lange läuft der Start herunter, nachdem die erste Stimme da ist
local function lobbyDazu(sp: Player)
	if Z.phase ~= "pause" or not Spielstand.von(sp) or Kampf.von(sp) then return end
	local farbe, arm = skinFarben(sp, #Players:GetPlayers())
	local kleid = Spielstand.kleid(sp)
	Lobby.dazu(sp, farbe, arm, kleid.hut, kleid.skin, kleid.aura)
end
-- Neuer Skin oder Hut in der Lobby: Die eigene Figur zieht sich gleich um. Höchstens alle 0,4 s, denn jede Figur hat rund 110 Teile.
local umzug: { [Player]: boolean } = {}
local function umziehen(sp: Player)
	if umzug[sp] or not Lobby.hat(sp) then return end
	umzug[sp] = true
	os.spaeter(0.4, function()
		umzug[sp] = nil
		local p = Spielstand.von(sp)
		if not sp.Parent or not p or Z.phase ~= "pause" or not Lobby.hat(sp) then return end
		local farbe, arm = skinFarben(sp, #Players:GetPlayers())
		local kleid = Spielstand.kleid(sp)
		Lobby.umziehen(sp, farbe, arm, kleid.hut, kleid.skin, kleid.aura)
	end)
end
-- Der echte Stand kam verspätet: Bis hierher trug die Figur, was im leeren Ersatz-Stand stand. Aura und Schussfarbe gelten sofort,
-- Skin und Hut in der Lobby gleich, im laufenden Match ab dem nächsten Leben (samt Körperfarbe, die gehört zum Skin).
Spielstand.nachgeholt = function(sp: Player)
	umziehen(sp)
	Kampf.zier(sp, zierde(sp))
	local k = Kampf.von(sp)
	if k and Spielstand.von(sp) then
		local kleid = Spielstand.kleid(sp)
		if kleid.skin ~= (k.skin or 0) then k.farbe, k.arm = skinFarben(sp, k.id) end
		k.skin, k.hut = kleid.skin, kleid.hut
	end
end
local function lobbyAnzeigen()
	for sp in Z.stimmen do Spielstand.ereignis(sp, "stimme") end -- erster Schritt für neue Spieler
	if Privat.an then
		Lobby.schild = { Privat.schild() }
	elseif Z.serie then
		Lobby.schild = { "Nächste Runde in " .. math.max(0, math.ceil(Z.bis - os.clock())) .. " s", "Runde " .. Z.serie.nr + 1 .. " von " .. Z.serie.von }
	else
		Lobby.schild = nil
	end
	Lobby.anzeigen(Z.wahl, stimmenZahl(), math.max(0, math.ceil(Z.bis - os.clock())), Z.wartet)
end
local function lobbyStart()
	Lobby.bauen()
	Karten.stimmungSetzen("roof", "halle")
	Privat.halle()
	for _, sp in Players:GetPlayers() do lobbyDazu(sp) end
	lobbyAnzeigen()
end

local function kleineresTeam(): number
	local a, b = 0, 0
	for _, k in Kampf.liste do
		if not k.zombie then
			if k.team == 0 then a += 1 elseif k.team == 1 then b += 1 end
		end
	end
	return if a <= b then 0 else 1
end

-- Menschen in Team 0 und Team 1
local function menschenJeTeam(): (number, number)
	local a, b = 0, 0
	for _, k in Kampf.liste do
		if k.spieler then
			if k.team == 0 then a += 1 elseif k.team == 1 then b += 1 end
		end
	end
	return a, b
end
-- Team für einen neuen Menschen: dorthin, wo weniger Menschen sind; sonst ins kleinere Team. Bots machen danach Platz.
local function teamFuerMensch(): number
	local a, b = menschenJeTeam()
	return if a < b then 0 elseif b < a then 1 else kleineresTeam()
end

-- Klassik: Wer später dazukommt, bekommt so viele zufällige Fähigkeiten, wie die anderen im Mittel haben – sonst stünde er mit 100 Leben
-- gegen voll ausgebaute Gegner. Gibt die Anzahl zurück.
local function klAufholen(k: any): number
	local summe, zahl = 0, 0
	for _, a in Kampf.liste do
		if a ~= k and a.ups then
			for _, n in a.ups do summe += n end
			if Z.kl.phase == "wahl" then
				if Z.kl.angebot[a] then summe += 1 end -- überlegt noch, bekommt aber sicher eine; der Neue hat in dieser Wahl keine Karten
			elseif Z.kl.neu[a] then
				summe -= 1 -- in dieser Runde schon gewählt: Der Neue wählt nach der Runde selbst noch
			end
			zahl += 1
		end
	end
	local da = 0
	local eigen = 0 -- wer aus der Lobby zurückkommt, hat schon welche: nur bis zum Mittel auffüllen
	for _, n in k.ups do eigen += n end
	for _ = 1, if zahl > 0 then math.floor(summe / zahl) - eigen else 0 do
		local a = R.perkAngebot(k.ups, 3)
		if #a == 0 then break end
		local id = a[math.random(1, #a)]
		k.ups[id] = math.min(P.VON[id].max, (k.ups[id] or 0) + 1)
		da += 1
	end
	return da
end

local function positionen(): { Vector3 }
	local l = {}
	for _, k in Kampf.liste do
		if k.lebt and k.wurzel and not k.zombie then table.insert(l, k.wurzel.Position) end
	end
	return l
end

-- Startpunkt, den möglichst kein Gegner sieht: bis zu sechs Vorschläge (jeder schon weit weg von allen). Es zählt der Abstand zum nächsten Gegner
-- (höchstens 90), jeder, der die Stelle sieht, kostet 25. Sieht sie niemand und sind es 60 Studs, ist sie gut genug.
local START = { versuche = 6, weit = 60, blick = 25 }
local function ruhigerStart(k: any): Vector3
	local seite, alle = if Z.modus == "tdm" then k.team else nil, positionen()
	local gegner: { Vector3 } = {}
	for _, v in Kampf.liste do
		if v.lebt and v.wurzel and Kampf.feind(k, v) then table.insert(gegner, v.wurzel.Position) end
	end
	local best, wert = Vector3.zero, -math.huge
	for _ = 1, START.versuche do
		local ort = Karten.startpunkt(seite, alle)
		local nah, seher = 90, 0
		for _, v in gegner do
			nah = math.min(nah, Vector3.new(ort.X - v.X, 0, ort.Z - v.Z).Magnitude)
			if Kampf.sicht(ort + Vector3.new(0, 1.5, 0), v + Vector3.new(0, 1.5, 0)) then seher += 1 end
		end
		if nah - START.blick * seher > wert then best, wert = ort, nah - START.blick * seher end
		if seher == 0 and nah >= START.weit then break end
	end
	return best
end

local function hinstellen(k: any)
	Kampf.aufstellen(k, if Z.modus == "rk" then Raketen.startpunkt(k) else ruhigerStart(k))
end

-- Private Runde: Jeder beginnt schon mit einigen zufälligen Fähigkeiten (wer später kommt, holt über klAufholen auf)
local function klStart(k: any)
	if Z.modus ~= "kl" or Z.runde > 0 then return end
	for _ = 1, Regelwerk.wert("startKarten") do
		local id = R.perkAngebot(k.ups, 1)[1]
		if id then k.ups[id] = (k.ups[id] or 0) + 1 end
	end
end

local function spielerDazu(sp: Player, werte: any?)
	if Kampf.von(sp) or Z.phase ~= "spiel" or filmt(sp) then return end
	if Z.modus == "rk" then Raketen.platzMachen(kaempferWeg) end
	local farbe, arm = skinFarben(sp, #Kampf.liste + 1)
	local kleid = Spielstand.kleid(sp)
	local k = Kampf.neu({ name = sp.DisplayName, spieler = sp, farbe = farbe, arm = arm, skin = kleid.skin, hut = kleid.hut, aura = kleid.aura, schuss = kleid.schuss, team = if teamModus() then (if werte and werte.team ~= nil then werte.team else Regelwerk.team(sp) or teamFuerMensch()) else nil })
	k.ups = {}
	klStart(k)
	if Z.modus == "rk" then Raketen.dazu(k) end
	if Z.modus == "rk" and werte and werte.alt then Raketen.uebergeben(werte.alt, k) end
	if werte then
		-- zurück aus der Lobby: der Stand von vorher gilt weiter, die Wartezeit zählt nicht als Spielzeit
		for name, w in werte.felder do k[name] = w end
		k.start = os.clock() - werte.dauer
		k.teamAbzug = k.k
	end
	Zusatz.ruf("dazu", k)
	if Z.modus == "kl" and Z.runde > 0 then
		-- Klassik: Wer mitten in einer Runde dazukommt, steigt mit der nächsten ein
		local da = klAufholen(k)
		Meldung:FireClient(sp, if da > 0 then "Du steigst mit der nächsten Runde ein. Fähigkeiten zum Aufholen: " .. da else "Du steigst mit der nächsten Runde ein.", true)
		return
	end
	if Z.modus == "zm" then
		if not Zombies.dazuKommen(k, not werte) then
			-- Wer mitten in einer Welle dazukommt, steigt mit der nächsten ein, spätestens nach 30 s
			Meldung:FireClient(sp, "Du steigst mit der nächsten Welle ein.", true)
			local tode = k.t
			os.spaeter(ZM_WIEDER_SEK, function()
				if Z.phase == "spiel" and table.find(Kampf.liste, k) and not k.lebt and k.t == tode then hinstellen(k) end
			end)
			return
		end
	end
	hinstellen(k)
end

local function botDazu(team: number?)
	local nr = #Kampf.liste + 1
	local benutzt = {}
	for _, k in Kampf.liste do benutzt[k.name] = true end
	local name = "Bot"
	for _ = 1, 30 do
		name = D.BOTNAMEN[math.random(1, #D.BOTNAMEN)]
		if not benutzt[name] then break end
	end
	-- Bots tragen eine der kaufbaren Waffen (keine Gun-Game-Waffen), meist aus der unteren Hälfte
	local wahl = {}
	for i, w in D.WAFFEN do
		if not w.gg and w.id ~= "sniper" then table.insert(wahl, i) end
	end
	-- Stärke: passend zu den Spielern (siehe Kampf.koennen), dazu eine eigene Neigung. „stufe“ steuert nur noch, wie klug der Bot im
	-- Raketenkrieg einkauft – nach dem Mittel aller Spieler.
	local neigung = (math.random() - 0.5) * 0.5
	local summe, zahl = 0, 0
	for _, m in menschen() do
		summe += Kampf.koennen(m.spieler)
		zahl += 1
	end
	local mittel = (Regelwerk.botKoennen() or if zahl > 0 then summe / zahl else 1) + neigung
	-- Bots führen die Skins vor: alle kaufbaren, keine Prestige-Skins
	local skinNr = math.random(1, 43)
	local skinFarbe, skinArm = SkinBild.farben(skinNr)
	local k = Kampf.neu({ name = name, bot = true, team = team, farbe = skinFarbe or Bau.farbe(D.FARBEN[(nr - 1) % #D.FARBEN + 1]), arm = skinArm, skin = skinNr,
		hut = if math.random() < 0.4 then math.random(1, 27) else 0, aura = Kampf.botZier("a"), schuss = Kampf.botZier("s"), stufe = if mittel < 0.7 then "leicht" elseif mittel < 1.8 then "normal" else "schwer", botWaffe = wahl[math.random(1, math.min(#wahl, 6))] })
	k.neigung = neigung
	Weise.geben(k, mittel - neigung) -- sein Spielstil: von Menschen abgeschaut oder, solange wenig gelernt ist, geschätzt
	k.ups = {}
	klStart(k)
	if Z.modus == "kl" then klAufholen(k) end -- vor dem Hinstellen: Leben und Größe hängen daran
	if Z.modus == "rk" then Raketen.dazu(k) end
	Zusatz.ruf("dazu", k)
	hinstellen(k)
end

-- Für jeden Menschen unter Level 5 bleibt ein Bot im Match, höchstens drei: Sonst stünden Neulinge auf vollen Servern nur gegen voll ausgerüstete Spieler.
-- In Team-Deathmatch so viele, dass beide Teams gleich groß bleiben (m = Menschen im Match).
local BOTS_NEULING = { level = 5, max = 3, arten = { dm = true, gg = true, tdm = true } :: { [string]: boolean } }
local function neulingBots(m: number): number
	if not BOTS_NEULING.arten[Z.modus] then return 0 end
	local n = 0
	for _, k in menschen() do
		if Spielstand.level(k.spieler) < BOTS_NEULING.level then n += 1 end
	end
	n = math.min(n, BOTS_NEULING.max)
	if teamModus() and n > 0 and (m + n) % 2 == 1 then n += if n < BOTS_NEULING.max then 1 else -1 end
	return n
end

-- Bots auffüllen oder wegnehmen, damit immer genug Gegner da sind (hoechstens: nur so viele auf einmal dazu; dann geht es mit dem nächsten Aufruf weiter)
local function botsAnpassen(hoechstens: number?)
	if Z.phase ~= "spiel" or Z.modus == "zm" then return end
	if Z.modus == "kl" and Z.runde > 0 and not Z.kl.umbau then return end -- Klassik: nur zwischen den Runden
	local m, bots = 0, {}
	for _, k in Kampf.liste do
		if k.spieler then m += 1 elseif k.bot then table.insert(bots, k) end
	end
	local soll = math.max(0, (if Z.modus == "bz" or Kampf.rkAlle then 8 else FUELLEN) - m, neulingBots(m)) -- Blitz: große Karten, darum acht Kämpfer
	local fest = false -- private Runde: genau so viele Bots, wie eingestellt
	soll, fest = Regelwerk.bots(m, soll)
	if Kampf.rkAlle then soll = math.min(soll, math.max(0, 8 - m)) end -- mehr Stellungen gibt es nicht
	if m > 0 and soll == 0 and not teamModus() and m < 2 then soll = 1 end
	if teamModus() and not fest then
		-- Gehen Menschen aus einem Team, springen Bots ein, bis beide gleich stark sind (auch bei vollem Server)
		local a, b = menschenJeTeam()
		soll = math.max(soll, math.abs(a - b))
	end
	while #bots > soll do
		-- In Team-Spielarten geht der Bot aus dem größeren Team
		local i = #bots
		if teamModus() then
			local gross = 1 - kleineresTeam()
			for j = #bots, 1, -1 do
				if bots[j].team == gross then
					i = j
					break
				end
			end
		end
		kaempferWeg(table.remove(bots, i))
	end
	local neu = 0
	while #bots < soll do
		if hoechstens and neu >= hoechstens then return end
		botDazu(if teamModus() then kleineresTeam() else nil)
		table.insert(bots, Kampf.liste[#Kampf.liste])
		neu += 1
	end
	-- Gehen Menschen aus einem Team, steht ein Bot für Neulinge manchmal im größeren: Er wechselt hinüber, bis beide gleich groß sind
	if teamModus() and BOTS_NEULING.arten[Z.modus] then
		for i = #bots, 1, -1 do
			local zahl = { [0] = 0, [1] = 0 }
			for _, k in Kampf.liste do zahl[k.team] += 1 end
			local gross = if zahl[0] > zahl[1] then 0 else 1
			if zahl[gross] - zahl[1 - gross] < 2 then break end
			if bots[i].team == gross then
				kaempferWeg(bots[i])
				botDazu(1 - gross)
			end
		end
	end
end

-- ---------- Zombies ----------
Zombies.einrichten({ Z = Z, menschen = menschen, hinstellen = hinstellen, aussehen = aussehen }) -- Wellen, Laden, Akkus: Zombies.luau

-- ---------- Klassik: Runden mit Fähigkeiten ----------
local function klMelden(t: string)
	for _, k in menschen() do Meldung:FireClient(k.spieler, t, true) end
end

local function klNehmen(k: any, nr: number)
	local a = Z.kl.angebot[k]
	if not a then return end
	local id = a[math.clamp(math.floor(nr), 1, #a)]
	Z.kl.angebot[k] = nil
	if not id then return end
	k.ups[id] = math.min(P.VON[id].max, (k.ups[id] or 0) + 1)
	Z.kl.neu[k] = true
	if k.spieler then Meldung:FireClient(k.spieler, P.VON[id].n .. " (Stufe " .. k.ups[id] .. ")", true) end
end

-- Einem Kämpfer seine Karten geben, je Runde einmal: gleich nach dem eigenen Tod (die anderen kämpfen noch) oder nach dem Ende der Runde.
-- „dran“ gilt je Spieler, nicht je Kämpfer: Wer zwischendurch in der Lobby wartete, wählt nicht zweimal. Bots nehmen sofort.
local function klAnbieten(k: any, zahl: number)
	local wer: any = k.spieler or k
	if Z.kl.dran[wer] then return end
	Z.kl.dran[wer] = true
	zahl = Regelwerk.karten(zahl)
	local a: { string } = Zusatz.ruf("angebot", k, zahl) or R.perkAngebot(k.ups, zahl)
	if #a == 0 then return end
	Z.kl.angebot[k] = a
	if k.bot then
		-- Bots nehmen meist das Seltenste (Gewicht der Seltenheit plus Zufall −4 bis 4, das kleinste gewinnt)
		local nr, bw = 1, 1e9
		for i, id in a do
			local w = P.SELTEN[P.VON[id].r].w + (math.random() * 8 - 4)
			if w < bw then nr, bw = i, w end
		end
		klNehmen(k, nr)
	end
end

local function klRundeStart()
	Z.runde += 1
	Z.kl.phase = "kampf"
	Z.kl.bis = os.clock() + Regelwerk.sek(KL_RUNDE_SEK)
	Z.kl.sieger = nil
	Z.kl.angebot, Z.kl.dran, Z.kl.neu = {}, {}, {}
	Kampf.minenWeg()
	Zusatz.ruf("runde", Z.runde)
	Kampf.laeuft = true
	-- je Bild eine Figur: Acht auf einmal sind fast 2.000 Teile (wer zuerst steht, ist noch geschützt)
	for i, k in table.clone(Kampf.liste) do
		if i > 1 then task.wait() end
		if not k.lebt and table.find(Kampf.liste, k) then hinstellen(k) end
	end
end

local function klRundeAus(sieger: any)
	Z.kl.phase = "vorbei"
	Z.kl.bis = os.clock() + KL_NACH_SEK
	Z.kl.sieger = sieger
	Kampf.laeuft = false
	for _, k in Kampf.liste do
		if k.bot and k.hum then k.hum:Move(Vector3.zero) end -- Bots bleiben stehen, statt bis zur Wahl weiterzulaufen
	end
	if sieger then sieger.punkte += 1 end
	Zusatz.ruf("rundeAus", sieger)
	if sieger and sieger.punkte >= Regelwerk.ziel(MODI.kl.ziel) then Z.kl.angebot = {} end -- das Match ist entschieden: Offene Karten zählen nicht mehr
	klMelden(if sieger then "Runde " .. Z.runde .. ": " .. sieger.name .. " gewinnt (" .. sieger.punkte .. "/" .. Regelwerk.ziel(MODI.kl.ziel) .. ")" else "Runde " .. Z.runde .. ": unentschieden")
end

local function klSchritt(): string?
	local jetzt = os.clock()
	local kl = Z.kl
	if niemandDa() then return "ende" end
	if kl.phase == "kampf" then
		local lebend = {}
		for _, k in Kampf.liste do
			if k.lebt then table.insert(lebend, k) end
		end
		if #lebend <= 1 then
			klRundeAus(lebend[1])
		elseif jetzt >= kl.bis then
			-- Zeit um: Wer anteilig am meisten Leben hat, gewinnt; bei Gleichstand niemand
			local best, wert, gleich = nil, -1, false
			for _, k in lebend do
				local a = k.hp / k.maxHp
				if a > wert + 1e-6 then best, wert, gleich = k, a, false elseif math.abs(a - wert) <= 1e-6 then gleich = true end
			end
			klRundeAus(if gleich then nil else best)
		end
	elseif kl.phase == "vorbei" then
		if jetzt < kl.bis then return nil end
		if kl.sieger and kl.sieger.punkte >= Regelwerk.ziel(MODI.kl.ziel) then
			Z.sieger, Z.siegerId = kl.sieger.name, kl.sieger.id
			return "ende"
		end
		-- Fähigkeiten-Wahl: Der Sieger der Runde bekommt 3 zur Auswahl, alle anderen 4. Wer gefallen ist, hat seine Karten schon seit seinem Tod
		kl.phase = "wahl"
		kl.bis = jetzt + KL_WAHL_SEK
		Kampf.minenWeg()
		for _, k in table.clone(Kampf.liste) do
			Kampf.figurWeg(k)
			k.lebt = false
			klAnbieten(k, if k == kl.sieger then 3 else 4)
		end
		-- Jede Runde eine andere der normal großen Karten
		local karte: any = Regelwerk.festeKarte() or Zusatz.ruf("karte", Z.runde + 1)
		if not karte or not D.KARTEN[karte] then
			repeat karte = math.random(1, #D.KARTEN) until not D.KARTEN[karte].big and karte ~= Z.karte
		end
		kl.tauschBis = 0
		if Karten.aktuell then Z.mitte = { Karten.aktuell.w, Karten.aktuell.h } end
		Z.karte = karte
		senden()
		Karten.naechste(karte)
	elseif kl.phase == "wahl" then
		local offen, warten = false, 0
		for k in kl.angebot do
			if table.find(Kampf.liste, k) then
				offen = true
				if k.spieler then
					warten += 1
					k.stillSek = (k.stillSek or 0) + 0.25 -- die Untätig-Uhr läuft auch hier: Wer weg ist, hält nicht jede Runde alle auf
				end
			else
				kl.angebot[k] = nil
			end
		end
		-- Hat mindestens die Hälfte gewählt, bleiben den anderen noch 8 s
		if warten > 0 and warten * 2 <= #menschen() then kl.bis = math.min(kl.bis, jetzt + 8) end
		if offen and jetzt < kl.bis and kl.tauschBis == 0 then return nil end -- (die alte Karte geht schon: jetzt wartet niemand mehr)
		for k in table.clone(kl.angebot) do klNehmen(k, 1) end -- Zeit um: die erste Karte
		-- Die nächste Karte entsteht seit dem Anfang der Wahl (Karten.naechste); jetzt tauscht sie in wenigen Bildern mit der alten
		if kl.tauschBis == 0 then
			kl.tauschBis = jetzt + 5
			Karten.wechseln()
			return nil
		end
		if not Karten.bereit(Z.karte) and Karten.baut() and jetzt < kl.tauschBis then return nil end
		kl.tauschBis = 0
		Karten.bauen(Z.karte, nil, true) -- steht sie schon, wird nur noch umgeschaltet
		kl.umbau = true
		botsAnpassen()
		kl.umbau = false
		klRundeStart()
		senden()
	end
	return nil
end

-- ---------- Untätige ----------
-- Wer im Match 2 Minuten lang nichts tut (nicht laufen, umsehen, schießen, drücken), wartet in der Lobby; ein Bot übernimmt seinen Platz.
-- Sobald er sich dort bewegt, spielt er mit seinem alten Stand weiter. Er wird nie vom Server geworfen.
local MERKEN = { "wellen", "k", "jeWaffe", "t", "d", "hs", "bs", "punkte", "ausgegeben", "ggStufe", "ups", "zmWaffe", "zmStufen", "zm", "zmBestVor", "zmGeschenkt", "rkWaffe", "schrott", "rkGestartet", "rkAbgefangen", "rkSchaden", "rkPunkte", "rkBauten", "rkTurm", "kommando", "rkHalb", "zaehlSek", "mitSek", "menschSek" }
local function wartendHinstellen(sp: Player)
	if not Lobby.da() then
		Lobby.bauen()
		local namen = {}
		for i, m in R.PORTALE do namen[i] = MODI[m].n end
		Lobby.ruhend(namen)
	end
	local farbe, arm = skinFarben(sp, #Players:GetPlayers())
	local kleid = Spielstand.kleid(sp)
	Lobby.dazu(sp, farbe, arm, kleid.hut, kleid.skin, kleid.aura)
	local u = Z.untaetig[sp]
	u.figur = nil
end

local function insWarten(k: any)
	local sp: Player = k.spieler
	if Z.modus == "kl" and Z.kl.angebot and Z.kl.angebot[k] then klNehmen(k, 1) end -- offene Karten verfallen nicht: wie am Ende der Wahlzeit die erste
	local felder = {}
	for _, name in MERKEN do felder[name] = k[name] end
	Z.untaetig[sp] = { werte = { felder = felder, dauer = os.clock() - k.start, id = k.id, team = k.team, alt = k } }
	kaempferWeg(k)
	wartendHinstellen(sp)
	botsAnpassen()
	senden(sp)
end

-- Er ist wieder da: zurück ins Match (oder, wenn gerade keins läuft, einfach nicht mehr untätig)
local function wiederDa(sp: Player)
	local u = Z.untaetig[sp]
	if not u then return end
	Z.untaetig[sp] = nil
	if Z.phase == "spiel" and sp.Parent then
		Lobby.weg(sp)
		spielerDazu(sp, u.werte)
		botsAnpassen()
		if next(Z.untaetig) == nil then Lobby.abbauen() end
	end
	senden(sp)
end

local function untaetigePruefen()
	if Z.phase == "spiel" then
		local gegangen: { Player } = {}
		for _, k in menschen() do
			local still = k.stillSek or 0
			if still >= STILL_SEK then
				insWarten(k)
				table.insert(gegangen, k.spieler)
			elseif still >= STILL_SEK - 20 and not k.stillGewarnt then
				k.stillGewarnt = true
				Meldung:FireClient(k.spieler, "Bist du noch da? In 20 Sekunden wartest du in der Lobby.", false)
			elseif still < 1 then
				k.stillGewarnt = nil
			end
		end
		-- Spielt kein Mensch mehr mit, endet das Match gleich danach: Dann verspricht die Meldung nichts, was nicht geht
		if #menschen() > 0 then
			for _, sp in gegangen do Meldung:FireClient(sp, "Du hast 2 Minuten nichts getan und wartest in der Lobby. Beweg dich, dann spielst du wieder mit.", false) end
		end
	end
	if Z.phase == "spiel" and next(Z.untaetig) == nil and Lobby.da() then Lobby.abbauen() end -- der Letzte, der dort wartete, ist gegangen
	for sp, u in table.clone(Z.untaetig) do
		local f = sp.Character
		local w = f and f.PrimaryPart
		if f and w then
			if u.figur ~= f then
				-- gerade hingestellt: 1,5 s warten, bis die Figur ruhig steht
				u.figur, u.ab = f, os.clock() + 1.5
			elseif os.clock() < u.ab or not u.pos then
				u.pos, u.blick = w.Position, w.CFrame.LookVector
			elseif (w.Position - u.pos).Magnitude > 1.5 or w.CFrame.LookVector:Dot(u.blick) < 0.9986 then
				wiederDa(sp)
			end
		end
	end
end

-- ---------- Match ----------
local function mischen(l: any)
	for i = #l, 2, -1 do
		local j = math.random(1, i)
		l[i], l[j] = l[j], l[i]
	end
	return l
end

-- Sieben feste Portale, für jede Spielart eines (R.PORTALE): Nur die Karte dahinter wechselt von Pause zu Pause
local GROSS: { boolean } = {} -- welche Karten sind groß?
for i, k in D.KARTEN do GROSS[i] = k.big == true end
local gezeigt: { [string]: { [number]: number } } = {} -- in welcher Pause stand die Karte zuletzt am Portal dieser Spielart?
local gespielt: { [string]: number } = {} -- in welchem Match war die Spielart zuletzt dran?
local pauseNr, matchNr = 0, 0
local karteVorher: number? = nil -- Karte des letzten Matches

-- Raketenkrieg und Zombies haben ihre eigene Karte
local function karteVon(modus: string, nr: number): string
	return if modus == "rk" then D.RAKETENKARTE.n elseif modus == "zm" then ZmKarte.NAME else D.KARTEN[nr].n
end
local function wahlBauen()
	Z.wahl = {}
	Z.stimmen, Z.wunsch = {}, {}
	pauseNr += 1
	local karten = R.portalKarten(GROSS, gezeigt, karteVorher, pauseNr)
	for i, m in R.PORTALE do
		local nr = if karten[m] == 0 then math.random(1, #D.KARTEN) else karten[m] -- (Raketenkrieg und Zombies haben ihre eigene Karte)
		Z.wahl[i] = { modus = m, modusName = MODI[m].n, text = MODI[m].d, karte = nr, karteName = karteVon(m, nr) }
	end
	-- Nur in Roblox Studio: Mit den Merkmalen „TestModus“ (z. B. „zm“) und „TestKarte“ (Nummer) am Workspace führt jedes Portal zu genau diesem Match.
	-- Im veröffentlichten Spiel wirkt das nie.
	local tm, tk = workspace:GetAttribute("TestModus"), tonumber(workspace:GetAttribute("TestKarte"))
	if (tm or tk) and game:GetService("RunService"):IsStudio() then
		for _, w in Z.wahl do
			if MODI[tm] then w.modus, w.modusName, w.text = tm, MODI[tm].n, MODI[tm].d end
			if tk and D.KARTEN[tk] then w.karte = tk end
			w.karteName = karteVon(w.modus, w.karte)
		end
	end
end

-- Teams vor jedem Match nach Können mischen: Der Reihe nach kommen sie abwechselnd zu Rot und Blau (teamFuerMensch), also muss die Reihe 2, 1, 3, 4, 6, 5, 7, 8
-- heißen – dann spielen 1, 4, 5, 8 gegen 2, 3, 6, 7. Der kleine Zufall (Können geht von 0 bis 3) sorgt dafür, dass dieselbe Gruppe nicht immer dieselben Teams bekommt.
local function nachKoennen(da: { Player })
	local wert: { [Player]: number } = {}
	for _, sp in da do wert[sp] = Kampf.koennen(sp) + math.random() * 0.4 end
	table.sort(da, function(a: Player, b: Player) return wert[a] > wert[b] end)
	for i = 1, #da - 1, 4 do da[i], da[i + 1] = da[i + 1], da[i] end
end

-- Wer mit wem befreundet ist, vorab bei Roblox erfragen (am Matchende muss es bekannt sein, dort wird nicht gewartet)
local function freundeNachsehen()
	Freunde.nachsehen(function()
		for _, x in Players:GetPlayers() do
			if Spielstand.von(x) and Freunde.zahl(x, Players:GetPlayers()) > 0 then Spielstand.senden(x) end
		end
	end)
end
-- ---------- Mehrere Runden hintereinander ----------
local Serie: any = {}
Serie.PAUSE = 6 -- so lange steht man zwischen zwei Runden in der Lobby
function Serie.beginn(wahl: any)
	local von = Regelwerk.wert("runden")
	if wahl.serie then
		Z.serie.nr += 1
		Z.serie.folgt = nil
	else
		Z.serie = if von > 1 then { nr = 1, von = von, wahl = wahl, siege = {} } else nil
	end
	local t = if Z.serie then "Runde " .. Z.serie.nr .. " von " .. Z.serie.von else nil
	if t then
		for _, sp in Players:GetPlayers() do Meldung:FireClient(sp, t, true) end
	end
end
-- Eine Runde ist aus: Wer hat sie gewonnen? Nach der letzten steht der Sieger der ganzen Serie fest
function Serie.gewertet()
	local s = Z.serie
	if not s then return end
	if Z.sieger and Z.sieger ~= "Unentschieden" then s.siege[Z.sieger] = (s.siege[Z.sieger] or 0) + 1 end
	if s.nr < s.von then return end
	local best, wer = 0, nil :: string?
	for name, n in s.siege do
		if n > best then best, wer = n, name elseif n == best then wer = nil end
	end
	local t = if wer then "Gesamtsieg: " .. wer .. " gewinnt " .. best .. " von " .. s.von .. " Runden" else "Alle " .. s.von .. " Runden vorbei: unentschieden"
	for _, sp in Players:GetPlayers() do Meldung:FireClient(sp, t, true) end
end
-- Geht es weiter? Nur, wenn noch Runden offen sind und jemand da ist, der spielt
function Serie.weiter(): boolean
	local s = Z.serie
	if not s then return false end
	local da = 0
	for _, sp in Players:GetPlayers() do
		if not Z.untaetig[sp] then da += 1 end
	end
	if s.nr >= s.von or da == 0 then Z.serie = nil end
	return Z.serie ~= nil
end
-- Dieselben Einstellungen, eine andere Karte (außer der Gastgeber hat eine feste gewählt)
function Serie.naechste(): any
	if Z.serie.folgt then return Z.serie.folgt end -- einmal ausgewählt, bleibt es dabei: Die Karte entsteht schon vor dem Start
	local w = table.clone(Z.serie.wahl)
	w.serie = true
	if w.modus ~= "rk" and w.modus ~= "zm" and not (w.regeln and w.regeln.karte and w.regeln.karte > 0) then
		local l: { number } = {}
		for i, k in D.KARTEN do
			if i ~= Z.karte and R.karteErlaubt(w.modus, k.big == true) then table.insert(l, i) end
		end
		w.karte = l[math.random(1, #l)]
	end
	Z.serie.folgt = w
	return w
end
-- Aus den Stimmen am Sieger-Portal: Spielart, Karte und was die meisten dort eingestellt haben
function Serie.ausStimmen(nr: number, still: boolean?): any
	local w, l = Z.wahl[nr], {}
	for sp, i in Z.stimmen do
		if i == nr and Z.wunsch[sp] then table.insert(l, Z.wunsch[sp]) end
	end
	if #l == 0 then return w end
	table.sort(l, function(a: any, b: any) return a.nr < b.nr end)
	for i, x in l do l[i] = x.wahl end
	local da = 0
	for _, sp in Players:GetPlayers() do
		if Spielstand.von(sp) and not Z.untaetig[sp] then da += 1 end
	end
	local best = Spielwahl.mehrheit(w.modus, l, da)
	local text = Spielwahl.kurzText(w.modus, best)
	if not text then return w end
	if not still then for _, sp in Players:GetPlayers() do Meldung:FireClient(sp, text, true) end end
	local satz = Spielwahl.satz(w.modus, best, false)
	if not still and Spielwahl.spass(w.modus, best) then
		for _, sp in Players:GetPlayers() do Meldung:FireClient(sp, "Geänderte Regeln: Diese Runde ist nur zum Spaß, ohne Coins und XP.", true) end
	end
	return { modus = w.modus, karte = if satz.karte > 0 then satz.karte else w.karte, regeln = satz }
end

-- Welche fertige Karte gehört zur Spielart? (nil: die aus der Liste mit der Nummer)
function Serie.plan(modus: string): any
	return if modus == "rk" then D.RAKETENKARTE elseif modus == "zm" then ZmKarte.PLAN else nil
end
-- Während der Start herunterläuft: die Karte, die jetzt vorn liegt, schon bauen (Karten.vorbereiten; in Häppchen, damit nichts stockt)
function Serie.vorbauen()
	if not Lobby.steht() then return end
	local w: any = nil
	if Z.serie then
		if Z.serie.nr < Z.serie.von then w = Serie.naechste() end
	elseif Privat.an then
		w = Privat.naechste()
	elseif not Z.wartet and #Players:GetPlayers() > 0 then
		Serie.vorn = R.wahlSieger(stimmenZahl(), gespielt, Serie.vorn)
		w = Serie.ausStimmen(Serie.vorn, true)
	end
	if w then Karten.vorbereiten(w.karte, Serie.plan(w.modus)) end
end

local function matchStart(wahl: any)
	freundeNachsehen()
	if next(Z.untaetig) == nil then
		Lobby.abbauen()
	else
		-- Jemand ist noch untätig: Er bleibt in der Lobby, alle anderen spielen
		for _, sp in Players:GetPlayers() do
			if not Z.untaetig[sp] then Lobby.weg(sp) end
		end
	end
	Z.wartet = false
	Serie.vorn = nil -- die nächste Abstimmung beginnt frisch: Sonst gewänne bei Gleichstand immer dieselbe Spielart
	matchNr += 1
	gespielt[wahl.modus] = matchNr
	karteVorher = if wahl.modus == "rk" or wahl.modus == "zm" then nil else wahl.karte -- (die beiden haben ihre eigene Karte)
	Z.modus = wahl.modus
	if Z.modus == "zm" or Z.modus == "rk" then filmAus() end -- dort ist ohne Mitspieler sofort Schluss
	Z.karte = wahl.karte
	Z.sieger, Z.siegerId, Z.siegerTeam, Z.ergebnis = nil, nil, nil, {}
	Z.runde, Z.zmOffen, Z.zmPause = 0, 0, 0
	Z.teamRest = { 0, 0 }
	Zusatz.weg()
	Regelwerk.beginn(Z.modus, wahl.regeln, wahl.privat == true)
	Serie.beginn(wahl)
	Zombies.beginn()
	Kampf.alleWeg()
	Kampf.modus = Z.modus
	Raketen.abbauen()
	Z.phase = "spiel"
	Karten.bauen(Z.karte, Serie.plan(Z.modus), true) -- Zierde kommt in Häppchen nach (kein Ruckler beim Matchstart)
	Kampf.ggFolge = {}
	if Z.modus == "gg" then
		-- Reihenfolge je Match gewürfelt, der Blaster ist die letzte Stufe (wie im Browser-Spiel)
		local l = {}
		for i = 2, #D.WAFFEN do table.insert(l, i) end
		Kampf.ggFolge = mischen(Regelwerk.waffenliste(l))
		if Regelwerk.wert("waffen") == true then table.insert(Kampf.ggFolge, 1) end
	end
	Z.phase = "spiel"
	Z.start = os.clock()
	Z.bis = if MODI[Z.modus].sek > 0 then os.clock() + Regelwerk.sek(MODI[Z.modus].sek) else os.clock() + 1e6
	if Z.modus == "rk" then Raketen.aufbauen(3, Z.bis, Regelwerk.sek(MODI.rk.sek)) end
	Zusatz.beginn(Z.modus)
	if Z.modus == "kl" then Zusatz.ruf("runde", 1) end
	Kampf.laeuft = true
	local da: { Player } = {}
	for _, sp in Players:GetPlayers() do
		if Spielstand.von(sp) and not Z.untaetig[sp] then table.insert(da, sp) end
	end
	if teamModus() then
		if Regelwerk.wert("teams") == "zufall" then mischen(da) else nachKoennen(da) end
	end
	-- Je Bild eine Figur, zuerst die Menschen: Acht auf einmal sind fast 2.000 Teile, die jeder Rechner in einem einzigen Bild bekäme (so lange hielt es an)
	for i, sp in da do
		if i > 1 then task.wait() end
		if sp.Parent then spielerDazu(sp) end
	end
	for _ = 1, 16 do
		local vorher = #Kampf.liste
		if vorher > 0 then task.wait() end
		botsAnpassen(1)
		if #Kampf.liste <= vorher then break end
	end
	botsAnpassen()
	if Z.modus == "kl" then
		Kampf.minenWeg()
		Z.runde = 1
		Z.kl = { phase = "kampf", bis = os.clock() + Regelwerk.sek(KL_RUNDE_SEK), angebot = {}, dran = {}, neu = {}, sieger = nil, umbau = false, tauschBis = 0 }
	end
	Zusatz.ruf("los")
	senden()
end

-- Was ein Spieler in diesem Match geleistet hat, gutschreiben
-- ende: Das Match ist von selbst zu Ende (nicht: der Spieler geht)
-- Mit wie vielen Menschen jemand gespielt hat, zählt über das ganze Match (mitspielerZaehlen), nicht im Augenblick der Abrechnung: Geht der andere
-- kurz vor Schluss, bleibt der volle Lohn; kommt in der letzten Sekunde jemand dazu, macht das ein allein gespieltes Match nicht zum Online-Match
local MIT_ANTEIL = 0.5 -- so viel der eigenen Spielzeit muss ein zweiter Mensch dabei gewesen sein
local function mitWemGespielt(k: any): (boolean, number)
	local sek = k.zaehlSek or 0
	if sek <= 0 then return #menschen() >= 2, #menschen() end
	return (k.mitSek or 0) >= MIT_ANTEIL * sek, math.max(1, math.floor(k.menschSek / sek + 0.5))
end
local function mitspielerZaehlen(sek: number)
	local m = menschen()
	for _, k in m do
		k.zaehlSek = (k.zaehlSek or 0) + sek
		k.menschSek = (k.menschSek or 0) + sek * #m
		if #m >= 2 then k.mitSek = (k.mitSek or 0) + sek end
		-- für die XP-Vorschau (Lohn.luau)
		local mit, zahl = mitWemGespielt(k)
		local sp: Player = k.spieler
		if sp:GetAttribute("Mitspieler") ~= mit then sp:SetAttribute("Mitspieler", mit) end
		if sp:GetAttribute("Menschen") ~= zahl then sp:SetAttribute("Menschen", zahl) end
	end
end
local function abrechnen(k: any, sieg: boolean, ende: boolean?, platz: number?, freunde: number?): any
	local mit, zahl = mitWemGespielt(k)
	return Spielstand.abrechnen(k.spieler, {
		ende = ende == true, freunde = freunde, anteil = if Regelwerk.privat then Regelwerk.lohn(mit) else nil,
		modus = Z.modus, k = k.k, d = k.d, hs = k.hs, bs = k.bs, t = os.clock() - k.start, flucht = if Z.modus == "zm" then Zombies.flucht(k) else nil, tode = k.t, sieg = sieg, online = mit, menschen = zahl, platz = platz,
		r = if Z.modus == "zm" then k.wellen or 0 elseif Z.modus == "kl" then k.punkte else 0, jeWaffe = k.jeWaffe,
		rk = if Z.modus == "rk" then { rl = k.rkGestartet or 0, rs = k.rkAbgefangen or 0, cd = k.rkSchaden or 0, bk = k.rkBauten or 0, tw = k.rkTurm or 0 } else nil,
	})
end
-- Wer mitten im Match geht (oder der Server schließt), bekommt das Erspielte noch – ohne Sieg, genau einmal
Spielstand.vorGehen = function(sp: Player)
	local k = Kampf.von(sp)
	local u = Z.untaetig[sp]
	if not k and Z.phase == "spiel" and u and u.werte then
		-- wartet gerade untätig in der Lobby: Was er vorher geleistet hat, zählt trotzdem
		local q = table.clone(u.werte.felder)
		q.spieler, q.wartet, q.start = sp, true, os.clock() - u.werte.dauer
		u.werte = nil
		abrechnen(q, false)
		return
	end
	if not k or Z.phase ~= "spiel" or k.abgerechnet then return end
	k.abgerechnet = true
	abrechnen(k, Z.modus == "rk" and Raketen.vorbei and Raketen.siegerTeam == k.team) -- Kern schon gefallen: Der Sieg steht fest, auch wenn er vor der Siegerehrung geht
end

local function matchEnde()
	Kampf.laeuft = false
	Lernen.matchEnde() -- vor dem Speichern der Spielstände: Dort steht, wie oft jemand schon beigetragen hat
	Kampf.minenWeg()
	Zombies.aus()
	Zusatz.ruf("ende")
	if Z.modus == "rk" then
		if not Raketen.vorbei then Raketen.zeitUm() end
		Raketen.an = false
		Z.siegerTeam = Raketen.siegerTeam
		if teamModus() then Z.sieger = if Z.siegerTeam then (if Z.siegerTeam == 0 then "Team Rot" else "Team Blau") else "Unentschieden" end -- (alle gegen alle: oben in der Tafel, siehe unten)
	end
	Z.phase = "ende"
	Z.bis = os.clock() + ENDE_SEK
	local t = tafel()
	if Z.modus == "tdm" then
		local a, b = teamPunkte(0), teamPunkte(1)
		Z.siegerTeam = if a == b then nil elseif a > b then 0 else 1
		Z.sieger = if Z.siegerTeam then (if Z.siegerTeam == 0 then "Team Rot" else "Team Blau") else "Unentschieden"
	elseif Z.modus == "zm" then
		Z.sieger = Zombies.fluchtTitel() or "Welle " .. Z.runde .. " erreicht"
	elseif not Z.sieger then
		Z.sieger, Z.siegerId = t[1] and t[1].name or "Niemand", t[1] and t[1].id
	end
	-- Wer untätig in der Lobby wartet, bekommt, was er bis dahin geleistet hat – einen Sieg aber nicht
	local wertung: { any } = menschen()
	for sp, u in Z.untaetig do
		if u.werte then
			local q = table.clone(u.werte.felder)
			q.spieler, q.wartet, q.start = sp, true, os.clock() - u.werte.dauer
			table.insert(wertung, q)
			u.werte = nil
		end
	end
	local dabei: { Player } = {} -- wer lange genug mitgespielt hat, zählt für seine Freunde (Freunde.luau)
	for _, k in wertung do
		if os.clock() - k.start >= Freunde.MIN_SEK then table.insert(dabei, k.spieler) end
	end
	for _, k in wertung do
		if k.abgerechnet then continue end -- schon beim Gehen gutgeschrieben
		k.abgerechnet = true
		local sp = k.spieler
		local p = Spielstand.von(sp)
		if p then
			local sieg = if k.wartet then false elseif teamModus() then (Z.siegerTeam ~= nil and k.team == Z.siegerTeam) elseif Z.modus == "zm" then false else (Z.siegerId ~= nil and Z.siegerId == k.id)
			-- Platz in der Tafel: nur, wo jeder für sich spielt
			local platz: number? = nil
			if not teamModus() and Z.modus ~= "zm" and not k.wartet then
				for i, x in t do
					if x.id == k.id then platz = i end
				end
			end
			local abrOk, erg = pcall(abrechnen, k, sieg, true, platz, Freunde.zahl(sp, dabei))
			if not abrOk then
				warn("[Blechduell] Abrechnung fehlgeschlagen:", erg)
				erg = nil
			end
			if erg then
				erg.sieg, erg.k, erg.t = sieg, k.k, k.t
				Z.ergebnis[sp] = erg
			end
			local sendOk, sendFehler = pcall(Spielstand.senden, sp) -- ginge das schief, bekämen alle nach ihm in der Liste keinen Lohn
			if not sendOk then warn("[Blechduell] Spielstand senden:", sendFehler) end
			task.spawn(Spielstand.speichern, sp)
		end
	end
	Serie.gewertet()
	t = tafel() -- jetzt steht der Sieger fest
	Z.podest = podest(t)
	Z.top = if teamModus() then karten(t) else nil -- sonst stehen auf dem Treppchen genau die ersten drei der Tafel
	senden()
	Z.podest, Z.top = nil, nil -- nur einmal mitschicken, nicht jede Sekunde
	os.spaeter(1.5, function()
		if Z.phase == "ende" then
			for _, k in table.clone(Kampf.liste) do
				Kampf.figurWeg(k)
				k.lebt = false
			end
		end
	end)
end

-- So lange wartet man nach dem eigenen Abschuss (dieselbe Zahl zeigt der Spieler-Teil als Countdown)
Kampf.wiederSek = function(opfer: any): number?
	if Z.modus == "kl" then return nil end
	if Z.modus == "zm" then return Zombies.akkuSek() or if #menschen() > 1 then ZM_WIEDER_SEK else nil end -- nur, solange noch jemand kämpft (sonst ist das Match aus)
	return Regelwerk.wiederSek(Zusatz.ruf("wiederSek", opfer) or (if Z.modus == "bz" then 1.1 elseif Z.modus == "rk" then RD.WIEDER else 3))
end
Kampf.beiTod = function(opfer: any, _taeter: any)
	if _taeter and _taeter.spieler and _taeter ~= opfer and not Regelwerk.privat then Spielstand.ereignis(_taeter.spieler, "abschuss") end
	-- Ziel erreicht: Das Match endet mit genau diesem Abschuss (wie beim Gun Game). Sonst entschiede erst der Blick alle 0,25 s – und
	-- erreichen zwei das Ziel kurz hintereinander, gewänne der Letzte in der Liste statt dem, der zuerst dort war
	if _taeter and _taeter ~= opfer and Z.phase == "spiel" and table.find(Kampf.liste, _taeter) then
		if (Z.modus == "dm" and _taeter.k >= Regelwerk.ziel(MODI.dm.ziel)) or (Z.modus == "bz" and _taeter.punkte >= Regelwerk.ziel(MODI.bz.ziel)) then
			Kampf.beiGGSieg(_taeter)
		elseif Z.modus == "tdm" and teamPunkte(_taeter.team) >= Regelwerk.ziel(MODI.tdm.ziel) then
			matchEnde()
		end
	end
	if opfer.zombie then
		Kampf.entfernen(opfer)
		Zombies.zombieTod(opfer, _taeter)
		return
	end
	if Z.modus == "rk" then Raketen.tod(opfer, _taeter) end
	if Z.modus == "kl" and Z.phase == "spiel" and Z.kl.phase == "kampf" then klAnbieten(opfer, 4) end -- wählt schon, während die anderen kämpfen
	if Z.modus == "zm" and Zombies.gefallen(opfer) then return end -- der Letzte steht mit einem Ersatz-Akku wieder auf
	local sek = Kampf.wiederSek(opfer)
	if not sek then return end -- Klassik: erst in der nächsten Runde wieder dabei; Zombies allein: Das Match ist aus
	local tode = opfer.t -- bei Zombies kann die nächste Welle schneller sein: Es muss noch derselbe Tod sein
	os.spaeter(sek, function()
		if Z.phase == "spiel" and table.find(Kampf.liste, opfer) and not opfer.lebt and opfer.t == tode then hinstellen(opfer) end
	end)
end

Kampf.beiGGSieg = function(k: any)
	if Z.phase == "spiel" then
		Z.sieger, Z.siegerId = k.name, k.id
		matchEnde()
	end
end

-- ---------- Spieler ----------
local RK_GRUND: { [string]: string } = { geld = "Zu wenig Schrott", voll = "Mehr geht nicht", platz = "Kein Bauplatz frei", warte = "Noch nicht wieder bereit", keins = "Erst bauen, dann ausbauen", hast = "Diese Waffe hast du schon", ueber = "Nicht in der Überstunde", kern = "Erst wenn dein Kern wieder steht", ziel = "Kein Ziel da" }
local standLetzt: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
local stimmeNeu = false -- jemand hat gestimmt oder umgestimmt: Alle erfahren es im nächsten Takt (alle 0,25 s)
local gesteLetzt: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
-- Schutz vor Anfrage-Fluten: Jeder Spieler hat einen Vorrat von 40 Aktionen, der mit 20 je Sekunde nachläuft
-- (ein Mensch schafft nie so viele Klicks; zu viele gehen einfach verloren)
local aktionsVorrat: { [Player]: { n: number, t: number } } = setmetatable({}, { __mode = "k" }) :: any
local function aktionErlaubt(sp: Player): boolean
	local jetzt = os.echt()
	local v = aktionsVorrat[sp]
	if not v then
		v = { n = 40, t = jetzt }
		aktionsVorrat[sp] = v
	end
	v.n = math.min(40, v.n + (jetzt - v.t) * 20)
	v.t = jetzt
	if v.n < 1 then return false end
	v.n -= 1
	return true
end
-- Doppeltippen öffnet oder kauft nur EINE Kiste: Kommt dieselbe Bitte gleich noch einmal, hat das der Finger nicht gewollt. (Truhen.SPERRE; „Nochmal“ kommt nie so schnell.)
-- Öffnen und „kaufen und öffnen“ zählen als dieselbe Bitte, Vorratskäufe (Fünferpack, Titan-Kiste, Drachentruhe) je für sich. Jede Bitte merkt sich ihre eigene
-- Zeit, je Kiste: Eine andere dazwischen hebt die Sperre nicht auf. Bei Titan-Kiste und Drachentruhe ist es gleich, womit bezahlt wird
local KISTENBITTE: { [string]: string } = { kiste = "auf", kisteJetzt = "auf", kisteKauf = "kauf", titan = "titan", drache = "drache" }
local kisteLetzt: { [Player]: { [string]: number } } = setmetatable({}, { __mode = "k" }) :: any
local function kisteErlaubt(sp: Player, bitte: string, art: any): boolean
	local jetzt, l = os.echt(), kisteLetzt[sp] or {}
	kisteLetzt[sp] = l
	-- (nur bekannte Kisten bekommen einen eigenen Eintrag: Unsinn vom Client soll die Liste nicht füllen)
	local was = if bitte == "auf" or bitte == "kauf" then bitte .. (if Truhen.name(art) then art else "?") else bitte
	if jetzt - (l[was] or -9) < Truhen.SPERRE then return false end
	l[was] = jetzt
	return true
end
Netz.holen("Aktion").OnServerEvent:Connect(function(sp: Player, was: any, a: any, b: any)
	if type(was) ~= "string" then return end
	if Pause.an() and Pause.GESPERRT[was] then return end
	if was == "rkLenk" then -- kommt bis zu 15-mal je Sekunde, hat darum eine eigene Grenze (Raketen.lenken) und keine Antwort
		local k = Kampf.von(sp)
		if k and Raketen.lenkt[k] and Z.phase == "spiel" and Z.modus == "rk" then
			if a ~= 0 or b ~= 0 then Kampf.aktiv(sp) end
			Raketen.lenken(k, a, b)
		end
		return
	end
	if not aktionErlaubt(sp) then return end
	if KISTENBITTE[was] and not kisteErlaubt(sp, KISTENBITTE[was], a) then return end
	if was ~= "stand" then -- „stand“ schickt das Spiel von selbst
		Kampf.aktiv(sp)
		if Z.untaetig[sp] then task.defer(wiederDa, sp) end
	end
	if was == "pause" then
		Pause.wunsch(sp, a)
	elseif was == "stimme" then
		-- (erst, wenn sein Stand da ist: Sonst begänne ein Match, in dem er noch gar nicht mitspielen kann – allein wäre es sofort vorbei)
		-- b: was im Menü dazu eingestellt ist (Spielwahl.luau); geprüft wird es hier
		if Z.phase == "pause" and not Privat.an and not Z.serie and type(a) == "number" and Z.wahl[a] and Spielstand.von(sp) then
			local w, alt = Spielwahl.sauber(Z.wahl[a].modus, b, false), Z.wunsch[sp]
			if Z.stimmen[sp] == a and (b == nil or (alt and Spielwahl.gleich(alt.wahl, w))) then return end
			Z.stimmNr += 1
			Z.stimmen[sp], Z.wunsch[sp] = a, { wahl = w, nr = Z.stimmNr }
			-- Er selbst sieht es sofort, die anderen gleich danach gesammelt: Wer ständig umstimmte, löste sonst bei allen 17 Nachrichten je Sekunde aus
			senden(sp)
			stimmeNeu = true
		end
	elseif was == "spielerei" then -- ein kleines Ding an der Wand (bringt niemandem etwas, alle sehen es)
		Spielereien.benutzen(sp, a)
	elseif was == "perk" then
		local k = Kampf.von(sp)
		if k and Z.phase == "spiel" and Z.modus == "kl" and type(a) == "number" and a == a and Z.kl.angebot[k] then
			klNehmen(k, a)
			senden(sp)
		end
	elseif was == "rkKauf" or was == "rkBenutzen" then
		local k = Kampf.von(sp)
		if k and Z.phase == "spiel" and Z.modus == "rk" and (was == "rkBenutzen" or (type(a) == "number" and a == a)) then
			local grund = if was == "rkKauf" then Raketen.kaufen(k, math.floor(a)) else Raketen.benutzen(k)
			if grund ~= "" and RK_GRUND[grund] then Meldung:FireClient(sp, RK_GRUND[grund], false) end
			senden(sp)
		end
	elseif was == "laden" then
		local k = Kampf.von(sp)
		if k then Kampf.nachladen(k) end
	elseif was == "geste" then
		-- Nur in der Lobby und nur, was das Level schon hergibt
		local g = if type(a) == "number" and a == a then Gesten.LISTE[math.floor(a)] else nil
		local jetzt = os.clock()
		if g and Lobby.hat(sp) and Spielstand.level(sp) >= g.lv and jetzt - (gesteLetzt[sp] or -9) >= Gesten.PAUSE then
			gesteLetzt[sp] = jetzt
			Spielstand.gesteMerken(sp, math.floor(a))
			Netz.holen("Effekt"):FireAllClients("geste", { u = sp.UserId, g = g.id })
		end
	elseif was == "mehr" then
		local k = Kampf.von(sp)
		if k and Z.phase == "spiel" and type(a) == "string" then
			if a == "rkZiel" then Raketen.zielen(k, b) else Zusatz.ruf("aktion", k, a, b) end
			Zusatz.bald(sp, senden)
		end
	elseif was == "privat" then
		Privat.aktion(sp, a, b)
	elseif was == "pc" then -- Knöpfe im Parcours der Lobby
		require(script.Parent.Parcourslauf).wunsch(sp, a)
	elseif was == "zmOrt" or was == "zmWurf" or was == "zmHalten" then -- [B] Kaufen auf der Karte, Granate werfen: Geprüft wird alles dort
		if Z.phase == "spiel" and Z.modus == "zm" then
			if was == "zmOrt" then ZmKauf.wunsch(sp, a) elseif was == "zmHalten" then Granaten.halten(sp, a) else Granaten.werfen(sp, a) end
			if was == "zmOrt" then Zusatz.bald(sp, senden) end -- gebremst: Der Stand ist groß
		end
	elseif was == "zmBereit" then
		if Z.phase == "spiel" and Z.modus == "zm" then
			Zombies.bereit(sp)
			Zusatz.bald(sp, senden)
		end
	elseif was == "stand" then
		-- höchstens alle halbe Sekunde: Die Antwort ist groß (Stand, Profil, Waffe) und geht nur an diesen Spieler
		local jetzt = os.clock()
		if jetzt - (standLetzt[sp] or -1) < 0.5 then return end
		standLetzt[sp] = jetzt
		senden(sp)
		Spielstand.senden(sp)
		local k = Kampf.von(sp)
		if k and k.lebt then Kampf.waffeSenden(k) end
		if Z.phase == "spiel" and Z.modus == "rk" then Raketen.nachreichen(sp) end -- was gerade fliegt und brennt
		if Z.phase == "spiel" then Zusatz.ruf("nachreichen", sp) end
	else
		local p = Spielstand.von(sp)
		local vor = Spielstand.kleid(sp)
		Spielstand.aktion(sp, was, a, b)
		local nach = Spielstand.kleid(sp)
		if p and (nach.skin ~= vor.skin or nach.hut ~= vor.hut) then umziehen(sp) end
		-- Aura und Schussfarbe brauchen keine neue Figur: Sie gelten sofort, in der Lobby und mitten im Match
		if nach.aura ~= vor.aura then Lobby.aura(sp, nach.aura) end
		if nach.aura ~= vor.aura or nach.schuss ~= vor.schuss then Kampf.zier(sp, nach.aura, nach.schuss) end
	end
end)

-- Laden gegen Robux: kein Kauffenster im laufenden Kampf und keines, solange man ausgeschieden ist; Feuerwerk nur in der Lobby
Kauf.darf = function(sp: Player): boolean return not (Z.phase == "spiel" and Kampf.von(sp) ~= nil) end
-- (wer untätig in der Lobby steht, während die anderen spielen, geht mit jedem Knopfdruck zurück ins Match: Sein Feuerwerk sähe niemand)
Ladenstand.inLobby = function(sp: Player): boolean return Z.phase == "pause" and Lobby.hat(sp) end
Ladenstand.rest = function(): number return if Z.wartet then math.huge else Z.bis - os.clock() end

-- Film drehen (Besitzer-Menü). Allein auf dem Server startet das gewünschte Match sofort; sind andere da, sieht der Besitzer nur ihrem zu.
local filmStart: string? = nil
-- Leistungstest (Besitzer-Menü): immer dieselben Karten, damit sich Geräte vergleichen lassen
type Messplatz = { name: string, modus: string, karte: number, regeln: any }
local MESSPLATZ: { [string]: Messplatz } = {
	stadt = { name = "Großstadt", modus = "dm", karte = 15 },
	neon = { name = "Neonkreuzung", modus = "dm", karte = 2 },
	tempel = { name = "Tempelhof", modus = "dm", karte = 3 },
	rakete = { name = "Raketenfeld", modus = "rk", karte = 1 },
	zombie = { name = "Sperrwerk, Welle 20", modus = "zm", karte = 1, regeln = { startWelle = 20 } },
}
local messStart: Messplatz? = nil
Besitzer.filmen = function(sp: any, modus: string?): string
	if not modus then
		filmStart = nil
		if not filmt(sp) then return "Es läuft gerade kein Film." end
		sp:SetAttribute("Film", nil)
		spielerDazu(sp)
		botsAnpassen()
		senden(sp)
		return "Film aus. Du spielst wieder mit."
	end
	if Z.phase == "spiel" and (Z.modus == "zm" or Z.modus == "rk") then return "In dieser Spielart geht das nicht. Warte auf das Ende oder starte es in der Lobby." end
	sp:SetAttribute("Film", true)
	local k = Kampf.von(sp)
	if k then
		if Spielstand.vorGehen then pcall(Spielstand.vorGehen :: any, sp) end -- was er bis hierher geleistet hat, behält er
		kaempferWeg(k)
		botsAnpassen()
	end
	if Z.phase == "pause" and #Players:GetPlayers() == 1 then
		filmStart = modus
		return "Film ab! Schließ das Menü, gleich geht es los."
	end
	senden()
	return "Film ab! Schließ das Menü, du siehst den anderen zu."
end

Besitzer.messfahrt = function(sp: any, platz: string?): (string, boolean)
	if not platz then
		messStart = nil
		if sp:GetAttribute("Messen") == nil then return "Es läuft gerade kein Leistungstest.", false end
		sp:SetAttribute("Messen", nil)
		if Z.phase ~= "spiel" then return "Leistungstest beendet.", true end
		if #Players:GetPlayers() > 1 then -- inzwischen ist jemand dazugekommen: Sein Match geht weiter
			local k = Kampf.von(sp)
			if k then k.schutzBis, k.schutzFest = os.clock() + 3, nil end
			if filmt(sp) then
				sp:SetAttribute("Film", nil)
				spielerDazu(sp)
				botsAnpassen()
				senden(sp)
			end
			return "Leistungstest beendet. Das Match läuft für die anderen weiter.", true
		end
		matchEnde()
		return "Leistungstest beendet. Gleich bist du wieder in der Lobby.", true
	end
	if #Players:GetPlayers() > 1 then return "Den Leistungstest gibt es nur, wenn du allein auf dem Server bist.", false end
	if Z.phase ~= "pause" then return "Der Leistungstest startet in der Lobby. Warte auf das Ende des Matches.", false end
	messStart = MESSPLATZ[platz]
	return if platz == "zombie" then "Leistungstest: Schließ das Menü. Er dauert rund 100 Sekunden, danach kommt die Tafel." else "Leistungstest: Schließ das Menü. Er dauert rund 70 Sekunden, danach kommt die Tafel.", true
end

Players.PlayerAdded:Connect(function(sp: any)
	Spielstand.laden(sp)
	if not sp.Parent or not Privat.dazu(sp) then return end
	senden(sp)
	spielerDazu(sp)
	lobbyDazu(sp)
	botsAnpassen()
	freundeNachsehen()
end)

Players.PlayerRemoving:Connect(function(sp: any)
	-- zuerst der Lohn, dann erst die Figur weg (Spielstand ruft dasselbe vor dem Speichern; die Reihenfolge der beiden ist bei Roblox nicht sicher)
	local gutOk, gutFehler = pcall(Spielstand.vorGehen :: any, sp)
	if not gutOk then warn("[Blechduell] Gutschrift beim Gehen fehlgeschlagen:", gutFehler) end
	Privat.geht(sp)
	Lobby.weg(sp)
	Z.untaetig[sp] = nil
	local k = Kampf.von(sp)
	if k then kaempferWeg(k) end
	Z.stimmen[sp], Z.wunsch[sp] = nil, nil
	Z.ergebnis[sp] = nil
	Freunde.weg(sp)
	task.defer(function() botsAnpassen() end)
end)

Spielstand.start()
Kampf.start()
Raketen.start()
Bestenliste.start()
require(script.Parent.Parcourslauf).start() -- Jump and Run in der Lobby
do
	-- was die Zusatz-Module und die privaten Runden vom Ablauf brauchen
	local welt = { Z = Z, senden = senden, menschen = menschen, teamPunkte = teamPunkte, hinstellen = hinstellen, melden = function(text: string, gut: boolean?, nur: Player?)
		for _, sp in Players:GetPlayers() do
			if nur == nil or nur == sp then Meldung:FireClient(sp, text, gut ~= false) end
		end
	end, lobbyNeu = function()
		if Z.phase ~= "pause" then return end
		Z.stimmen, Z.wunsch = {}, {}
		Lobby.abbauen()
		lobbyStart()
	end }
	-- Wer in ein Portal tritt, bekommt das Menü dieser Spielart: Erst dort wird gewählt
	Lobby.betreten = function(sp: Player, nr: number)
		if Z.phase == "pause" and not Z.serie and Z.wahl[nr] then Netz.holen("Effekt"):FireClient(sp, "pr_portal", { nr = nr }) end
	end
	Zusatz.start(welt)
	Privat.start(welt)
end
-- Spieler, die schon vor dem Start da sind (Studio): laden, senden und in die Lobby stellen wie bei PlayerAdded
for _, sp in Players:GetPlayers() do
	task.spawn(function()
		Spielstand.laden(sp)
		if sp.Parent and Spielstand.von(sp) and Privat.dazu(sp) then
			senden(sp)
			spielerDazu(sp)
			lobbyDazu(sp)
			botsAnpassen()
		end
	end)
end

-- ---------- Ablauf ----------
wahlBauen()
Z.phase = "pause"
-- Pause vor dem ersten Match: 8 s (die Tests dehnen sie über das Attribut „PauseStart“ am Workspace, damit ihre Prüfungen nicht knapp werden)
local START_SEK = tonumber(workspace:GetAttribute("PauseStart")) or 8
-- Ohne dieses Attribut (echtes Spiel) wartet die Lobby auf die erste Stimme; mit Attribut (Tests) läuft die Uhr wie früher von selbst
local MIT_WARTEN = workspace:GetAttribute("PauseStart") == nil
Z.bis = os.clock() + START_SEK
-- Keine Karte in der Pause: Die Lobby-Halle steht allein in der Welt (weniger Teile für alle Spieler), die Karte entsteht erst beim Start
Z.wartet = MIT_WARTEN
if MIT_WARTEN then Z.bis = os.clock() + 1e6 end
lobbyStart()
Pause.start({ spiel = function(): boolean return Z.phase == "spiel" end, senden = senden, melden = function(sp: Player, t: string, gut: boolean) Meldung:FireClient(sp, t, gut) end })
task.spawn(function()
	local letzte = 0
	local tagLetzt = R.tagNr(os.time())
	while true do
		task.wait(0.25)
		local jetzt = os.clock()
		local ok, f = pcall(function()
			Pause.schritt()
			if Pause.an() then return end
			jetzt = os.clock()
			untaetigePruefen()
			if Z.phase == "pause" and not filmStart and not messStart then Serie.vorbauen() end
			if Z.phase == "pause" and messStart then
				local m: Messplatz = messStart :: Messplatz
				messStart = nil
				local ich: any = Players:GetPlayers()[1]
				if ich then
					local eigen = m.modus == "rk" or m.modus == "zm" -- dort geht es nicht ohne eigenen Roboter: Er steht geschützt herum
					if not eigen then ich:SetAttribute("Film", true) end
					matchStart({ modus = m.modus, karte = m.karte, regeln = m.regeln, privat = m.regeln ~= nil })
					local k = if eigen then Kampf.von(ich) else nil
					if k then k.schutzBis, k.schutzFest = math.huge, math.huge end
					ich:SetAttribute("Messen", m.name)
				end
			elseif Z.phase == "pause" and filmStart then
				local m = filmStart
				filmStart = nil
				local nr
				repeat nr = math.random(1, #D.KARTEN) until not D.KARTEN[nr].big
				matchStart({ modus = m, karte = nr })
			elseif Z.phase == "pause" and Z.serie then
				Z.stimmen, Z.wunsch = {}, {}
				Lobby.pruefen(0) -- (hält nur alle in der Halle)
				if jetzt >= Z.bis and not (Karten.baut() and jetzt < Z.bis + 4) then
					if Serie.weiter() then
						matchStart(Serie.naechste())
					else
						Z.wartet = MIT_WARTEN
						Z.bis = jetzt + (if MIT_WARTEN then 1e6 else PAUSE_SEK)
					end
				end
			elseif Z.phase == "pause" and Privat.an then
				-- Warteraum einer privaten Runde: Der Gastgeber startet, keine Abstimmung an den Portalen
				Z.stimmen, Z.wunsch = {}, {}
				Lobby.pruefen(#Z.wahl)
				local los = Privat.warten()
				Z.wartet = Privat.startAb == nil
				Z.bis = Privat.startAb or jetzt + 1e6
				if los then
					los.privat = true
					matchStart(los)
				end
			elseif Z.phase == "pause" then
				Lobby.pruefen(#Z.wahl)
				if stimmeNeu then
					stimmeNeu = false
					senden()
					lobbyAnzeigen() -- auch die Bildschirme an den Portalen zeigen es gleich, nicht erst zur nächsten vollen Sekunde
				end
				if MIT_WARTEN and not Z.wartet and next(Z.stimmen) == nil then
					-- der Einzige, der gewählt hatte, ist gegangen: wieder auf die erste Stimme warten
					Z.wartet = true
					Z.bis = jetzt + 1e6
					senden()
				end
				if Z.wartet and next(Z.stimmen) ~= nil then
					-- erste Stimme da: der Start läuft herunter
					Z.wartet = false
					Z.bis = jetzt + LOBBY_SEK
					senden()
				elseif not Z.wartet and MIT_WARTEN and Z.bis - jetzt > 6 then
					-- haben alle Menschen abgestimmt, geht es früher los
					local alle, n = true, 0
					for _, sp in Players:GetPlayers() do
						if Z.untaetig[sp] then continue end -- wer nicht da ist, hält die anderen nicht auf
						n += 1
						if Z.stimmen[sp] == nil then alle = false end
					end
					if alle and n > 0 then
						Z.bis = math.min(Z.bis, math.max(jetzt + 6, Ladenstand.feuerwerkBis)) -- (ein brennendes Feuerwerk darf ausbrennen)
						senden()
					end
				end
				if #Players:GetPlayers() == 0 then
					Z.bis = jetzt + START_SEK
					if MIT_WARTEN then
						Z.wartet = true
						Z.bis = jetzt + 1e6
					end
				elseif jetzt >= Z.bis and not (Karten.baut() and jetzt < Z.bis + 4) then -- (fehlt der Karte noch ein Stück, wartet der Start kurz darauf, statt alles anzuhalten)
					matchStart(Serie.ausStimmen(R.wahlSieger(stimmenZahl(), gespielt, Serie.vorn)))
				end
			elseif Z.phase == "spiel" then
				local aus = false
				if jetzt >= Z.bis and (Z.modus == "tdm" or (Z.modus == "rk" and not Raketen.vorbei)) then
					local mehr = Zusatz.ruf("nachspiel") -- Überstunde oder goldener Abschuss: so viele Sekunden kommen noch dazu
					if type(mehr) == "number" and mehr > 0 then
						Z.bis = jetzt + mehr
						Raketen.bis = Z.bis
					end
				end
				if Z.modus == "zm" then
					aus = Zombies.schritt() == "ende"
				elseif Z.modus == "kl" then
					aus = klSchritt() == "ende"
				elseif Z.modus == "rk" then
					aus = (Raketen.vorbei and jetzt - Raketen.vorbeiAb >= Raketen.NACHSPIEL) or #menschen() == 0 or (not Raketen.vorbei and jetzt >= Z.bis) -- fällt ein Kern kurz vor Schluss, sehen ihn trotzdem alle ganz explodieren
				else
					if niemandDa() then aus = true end
					if Z.modus == "dm" then
						for _, k in Kampf.liste do
							if k.k >= Regelwerk.ziel(MODI.dm.ziel) then
								Z.sieger, Z.siegerId = k.name, k.id
								aus = true
							end
						end
					elseif Z.modus == "bz" then
						for _, k in Kampf.liste do
							if k.punkte >= Regelwerk.ziel(MODI.bz.ziel) then
								Z.sieger, Z.siegerId = k.name, k.id
								aus = true
							end
						end
					elseif Z.modus == "tdm" then
						if math.max(teamPunkte(0), teamPunkte(1)) >= Regelwerk.ziel(MODI.tdm.ziel) then aus = true end
					end
					if jetzt >= Z.bis then aus = true end
				end
				if aus and Z.phase == "spiel" then matchEnde() end
			elseif Z.phase == "ende" then
				if jetzt >= Z.bis then
					filmAus() -- ein Film dauert ein Match
					for _, sp in Players:GetPlayers() do sp:SetAttribute("Messen", nil) end
					Zusatz.weg()
					Kampf.alleWeg()
					Raketen.abbauen()
					Regelwerk.ende() -- die Lobby läuft immer mit den normalen Werten
					Karten.abbauen(true)
					wahlBauen()
					Z.phase = "pause"
					Z.bis = jetzt + PAUSE_SEK
					Z.wartet = MIT_WARTEN
					if MIT_WARTEN then Z.bis = jetzt + 1e6 end
					if Serie.weiter() then Z.wartet, Z.bis = false, jetzt + Serie.PAUSE end
					lobbyStart()
					if Privat.an then Privat.zurueck() end
					senden()
				end
			end
		end)
		if not ok then warn("[Blechduell] Ablauf:", f) end
		if jetzt - letzte >= 1 then
			-- Auch hier geschützt: Ein einziger Fehler hielte sonst diese Schleife an, und auf dem Server begänne und endete nie wieder ein Match
			local sek = math.min(2, jetzt - letzte)
			letzte = jetzt
			local ok2, f2 = pcall(function()
				if Z.phase == "spiel" then mitspielerZaehlen(sek) end
				if Z.phase == "pause" then lobbyAnzeigen() end
			end)
			if not ok2 then warn("[Blechduell] Ablauf (Zähler und Lobby):", f2) end
			local ok3, f3 = pcall(function() senden() end)
			if not ok3 then warn("[Blechduell] Ablauf (Stand senden):", f3) end
			-- Mitternacht (Weltzeit): Tagesgeschenk, Aufgaben und Angebote gelten neu – allen gleich schicken
			local tag = R.tagNr(os.time())
			if tag ~= tagLetzt then
				tagLetzt = tag
				for _, sp in Players:GetPlayers() do
					local ok4, f4 = pcall(Spielstand.senden, sp)
					if not ok4 then warn("[Blechduell] Spielstand senden:", f4) end
				end
			end
		end
	end
end)

print("[Blechduell] Server gestartet – " .. VERSION)
