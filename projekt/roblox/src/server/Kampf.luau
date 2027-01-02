--!strict
-- Kämpfer (Spieler, Bots, Zombies), Schüsse, Schaden, Abschüsse. Der Server entscheidet über jeden Treffer.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local R = require(RS.Shared.Regeln)
local F = require(RS.Shared.Fortschritt)
local Bau = require(RS.Shared.Bau)
local BossBau = require(RS.Shared.BossBau)
local Lack = require(RS.Shared.Lack)
local Netz = require(RS.Shared.Netz)
local Zier = require(RS.Shared.Zier)
local Karten = require(script.Parent.Karten)
local Sprengung = require(script.Parent.Sprengung) -- Explosionen reißen Löcher in Wände
local RkWege = require(script.Parent.RkWege) -- Raketenfeld: Gräben und Tunnel
local ZmWege = require(script.Parent.ZmWege) -- Karte mit mehreren Ebenen (nur Zombies): Höhe des Bodens, Räume, Treppen
local Spielstand = require(script.Parent.Spielstand)
local Lernen = require(script.Parent.Lernen) -- schreibt mit, wie Menschen spielen
local Regelwerk = require(script.Parent.Rundenregeln) -- Leben, Tempo, Schaden … dieser Runde (normal: unverändert)
local Bosse = require(script.Parent.Bosse) -- Bosse der Zombies: wer sie sind und was sie können
local Weise = require(script.Parent.Spielweise) -- und so spielen es die Bots nach (k.weise = nil: Bot ohne Stil, nur in Prüfungen)

local ZmWaren = require(RS.Shared.ZmWaren) -- [B]
local K = {}
K.liste = {} :: { any }
K.modus = "dm" -- dm, tdm, gg, bz, kl, zm
K.laeuft = false
K.ggFolge = {} :: { number }
K.beiTod = function(_opfer: any, _taeter: any) end :: any
-- Sekunden bis zum Wiederkommen in der laufenden Spielart (nil = erst mit der nächsten Welle oder Runde); Main.server trägt die Regel ein
K.wiederSek = function(_opfer: any): number? return nil end :: any
K.beiGGSieg = function(_k: any) end :: any
-- Raketenkrieg: Treffer auf etwas anderes als einen Kämpfer (Kern, Bauwerk, Rakete), Explosionen, Plan der Bots
-- _meldung und _auge gibt es nur bei Spielern: was sie gemeldet haben und von wo aus die Bahn zu diesem Punkt frei ist
K.beiTeil = function(_k: any, _teil: Instance?, _pos: Vector3, _betrag: number, _meldung: any, _auge: Vector3?) end :: any
K.beiExplosion = function(_pos: Vector3, _radius: number, _schaden: number, _von: any) end :: any
K.botPlan = function(_k: any): any return nil end :: any
-- Ereignisse und Belohnungen der laufenden Spielart (Zusatz.luau trägt sich ein und erklärt die Namen); nil = niemand kümmert sich darum
K.sichtWeit = 160 -- so weit sehen Bots Gegner (Studs); bei Sturm, Nacht und Nebel stellt der Zusatz es herunter und danach wieder auf 160
K.zusatz = function(_name: string, ...: any): any return nil end :: any
-- Raketenkrieg: Liegt der Punkt mitten in einem Kern oder Bauwerk? Zweiter Wert nur, wenn es eben erst dort entstand: die freie Stelle daneben
K.inBauwerk = function(_pos: Vector3): (boolean, Vector3?) return false, nil end :: any

K.rkAlle = false -- Raketenkrieg „Alle gegen alle“ (setzt Raketen.luau): k.team ist dann nur die Nummer der eigenen Stellung, jeder andere ist ein Gegner

local function teams(): boolean
	return K.modus == "tdm" or (K.modus == "rk" and not K.rkAlle)
end
K.teams = teams
local naechsteId = 0
local naechsteSalve = 0
K.minen = {} :: { any }
local vonFigur: { [Model]: any } = {}
local vonSpieler: { [Player]: any } = {}
local gefallen: { any } = {} -- wer in der letzten Sekunde gefallen ist: wo er stand und eben noch war, der Älteste zuerst (siehe ebenGefallen)

local Effekt = Netz.holen("Effekt")
local WaffeEv = Netz.holen("Waffe")

-- Werte einer Zombie-Art. Bosse (Name statt Nummer) gibt es nur in Roblox, sie stehen in Bosse.luau und nicht in den erzeugten Daten.
local function zombieArt(art: any): any
	return Bosse.ARTEN[art] or K.ARTEN[art] or D.ZOMBIE[art or 1] or D.ZOMBIE[1]
end
K.zombieArt = zombieArt
-- Haken für Zombies.luau (Laden, neue Arten, Akkus): Es trägt sich dort selbst ein, hier steht nur, was ohne es gilt
K.ARTEN = {} :: { [any]: any }
K.zmPunkteMal = 1 -- Bonus-Welle: doppelte Punkte
K.zmPunkte = function(k: any, n: number) k.punkte += n * K.zmPunkteMal end :: any -- [B] Punkte für Treffer und Abschüsse (ZmKauf: Extra „Doppelte Punkte“, Schrottmagnet)
K.zmGnade = 0 -- Sekunden zwischen zwei Hieben auf denselben Spieler (Wellen.GNADE)
K.zmSchaden = nil :: any -- (ziel, betrag, von, kopf, o) → betrag
K.zmWerte = nil :: any -- (k): Magazin nach dem Einkauf
K.zmFigur = nil :: any -- (k): Teile der neuen Arten anbauen
K.zmBasis = nil :: any -- (art) → Skelett, das Bau.luau kennt
K.zmDenken = nil :: ((any, any, number) -> boolean)? -- (k, ziel, abstand) → wahr: bleibt stehen
-- Der Boss ruft kleine Zombies (Zombies.luau stellt sie auf); _ort: nur dort, sonst rund um ihn
K.beiRuf = function(_k: any, _anzahl: number, _ort: Vector3?) end :: any

-- ---------- Stärke der Bots ----------
-- Jeder Spieler hat ein „Können“ von 0 (Bots „leicht“) über 1 („normal“) und 2 („schwer“) bis 3 („meister“). Zerstört er einen Bot, steigt es, zerstört ihn
-- einer, sinkt es – über alle Matches hinweg, es steht im Spielstand (kn).
-- (Seit R-4.13 sind Bots überall leichter: Wer 2,2-mal so oft zerstört, wie er zerstört wird, bleibt, wo er ist. Davor 1,5-mal.)
-- Ein Bot kämpft gegen jeden Spieler mit der Stärke, die zu diesem passt (dazu eine kleine eigene Neigung): So haben in einem Match
-- Anfänger und Könner zugleich passende Gegner. Bis Level 3 sind Bots höchstens etwas stärker als „leicht“.
K.KOENNEN = { hoch = 0.05, runter = 0.11, anfang = 0.1, anfaengerMax = 0.4, anfaengerLevel = 3 }
local koennen: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
function K.koennen(sp: Player): number
	local level = Spielstand.level(sp)
	local p = Spielstand.von(sp)
	local w: number? = if p then (if p.kn >= 0 then p.kn else nil) else koennen[sp] -- der Spielstand gilt, auch wenn er erst später nachgeladen wird
	if not w then w = if level <= K.KOENNEN.anfaengerLevel then K.KOENNEN.anfang else math.clamp(0.6 + level * 0.01, 0.6, 1.2) end
	local v: number = w :: number
	return if level <= K.KOENNEN.anfaengerLevel then math.min(v, K.KOENNEN.anfaengerMax) else v
end
function K.koennenSetzen(sp: Player, wert: number)
	koennen[sp] = math.clamp(wert, 0, K.KOENNEN_MAX)
	local p = Spielstand.von(sp)
	if p then p.kn = koennen[sp] end -- gilt so auch beim nächsten Besuch
end
-- 31 Stufen vorab gerechnet (0, 0,1 … 3,0): Bots fragen bei jedem Denkschritt
local STUFEN: { any } = {}
-- Über „schwer“ gibt es noch „meister“ (Können 2 bis 3): halber Zielfehler, kürzere Pausen zwischen den Schüssen; Schaden je Kugel wie „schwer“ (voll)
K.MEISTER = { react = 0.12, err = 0.03, dodge = 1, cool = 0.4, lead = 1, jump = 0.5, dm = 1, see = 0.18 }
K.KOENNEN_MAX = 3
-- Unter „leicht“ gibt es „sanft“: Er braucht fast eine Sekunde, bis er reagiert, und schießt oft daneben. Dahinter steigt die Stärke langsamer als früher:
-- „normal“ erst bei Können 1,6 (war 1), „schwer“ bei 2,6 (war 2); ganz „meister“ wird keiner mehr
K.SANFT = { react = 0.95, err = 0.58, dodge = 0, cool = 3.3, lead = 0.1, jump = 0, dm = 0.45, see = 1.1 }
K.LEITER = { { 0, K.SANFT }, { 0.6, D.BOTSTUFE.leicht }, { 1.6, D.BOTSTUFE.normal }, { 2.6, D.BOTSTUFE.schwer }, { 3.6, K.MEISTER } } :: { { any } }
K.NORMAL = 1.6
for i = 0, 10 * K.KOENNEN_MAX do
	local s, n = i / 10, 1
	while s >= K.LEITER[n + 1][1] do n += 1 end
	local u, o = K.LEITER[n], K.LEITER[n + 1]
	local a, b, t = u[2], o[2], (s - u[1]) / (o[1] - u[1])
	local w = {}
	for name, v in a do w[name] = v + (b[name] - v) * t end
	STUFEN[i + 1] = w
end
-- Bots untereinander: Wo jeder für sich um die Wette zählt (Deathmatch, Gun Game, Blitz), kämpfen sie so stark wie die Menschen im Match im Mittel.
-- Mit fester Stärke hatte bei einem Anfänger immer ein Bot zuerst 20 Abschüsse. In Teams und in Klassik bleibt es bei „normal“.
K.UNTEREINANDER = { dm = true, gg = true, bz = true } :: { [string]: boolean }
local schnittWert, schnittAb = 1, 0
function K.schnitt(): number
	local jetzt = os.clock()
	if jetzt >= schnittAb then
		schnittAb = jetzt + 1
		local summe, zahl = 0, 0
		for _, k in K.liste do
			if k.spieler then
				summe += K.koennen(k.spieler)
				zahl += 1
			end
		end
		schnittWert = if zahl > 0 then summe / zahl else 1
	end
	return schnittWert
end
-- Werte eines Bots gegen dieses Ziel. Ohne „neigung“ (feste Stufe) gelten die Werte seiner Stufe.
function K.botWerte(k: any, ziel: any?): any
	if not k.neigung then return D.BOTSTUFE[k.stufe] or D.BOTSTUFE.normal end
	local s = k.neigung + (if Regelwerk.botKoennen() then Regelwerk.botKoennen() :: number elseif ziel and ziel.spieler then K.koennen(ziel.spieler) elseif K.UNTEREINANDER[K.modus] then K.schnitt() else K.NORMAL)
	return STUFEN[math.clamp(math.floor(s * 10 + 0.5), 0, 10 * K.KOENNEN_MAX) + 1]
end
local function koennenRechnen(opfer: any, taeter: any)
	if not taeter or K.modus == "zm" or Regelwerk.privat or Regelwerk.botKoennen() then return end -- (gegen selbst gewählte Stärke sagt ein Sieg nichts)
	if taeter.spieler and opfer.bot then
		K.koennenSetzen(taeter.spieler, K.koennen(taeter.spieler) + K.KOENNEN.hoch)
	elseif opfer.spieler and taeter.bot then
		K.koennenSetzen(opfer.spieler, K.koennen(opfer.spieler) - K.KOENNEN.runter)
	end
end

-- Untätige Spieler: Sekunden ohne Bewegung, Umsehen, Schuss oder Knopfdruck (gezählt nur, solange die Figur lebt und gekämpft wird)
function K.aktiv(sp: Player)
	local k = vonSpieler[sp]
	if k then k.stillSek = 0 end
end

function K.von(sp: Player)
	return vonSpieler[sp]
end

function K.vonTeil(inst: Instance?)
	local n = inst
	while n and n ~= workspace do
		if n:IsA("Model") and vonFigur[n] then return vonFigur[n] end
		n = n.Parent
	end
	return nil
end

function K.feind(a: any, b: any): boolean
	if a == b then return false end
	if K.modus == "zm" then return a.zombie ~= b.zombie end
	if teams() then return a.team ~= b.team end
	return true
end

-- Darf a diesem b schaden? Wie K.feind, dazu in privaten Runden auf Wunsch das eigene Team (nur Schüsse von Menschen: Bots zielen nie darauf)
function K.treffbar(a: any, b: any): boolean
	if K.feind(a, b) then return true end
	return a ~= b and a.spieler ~= nil and teams() and not b.zombie and Regelwerk.wert("teamTreffbar") == true
end

function K.akzent(k: any): Color3
	return if teams() or (K.rkAlle and k.team ~= nil) then Bau.farbe(D.TEAMFARBEN[(k.team or 0) + 1][1]) else k.farbe
end

-- Waffen-Lack (Meisterschaft, reines Aussehen): Stufe für die Waffe in der Hand, mit den Abschüssen dieses Matches; Bots haben keinen
local function lack(k: any): number
	if not k.spieler then return 0 end
	local id = D.WAFFEN[k.wi].id
	return Spielstand.lack(k.spieler, id, k.jeWaffe[id])
end
-- Waffe in die Hand der Figur geben, für alle sichtbar mit Lack
local function waffeZeigen(k: any)
	if not k.figur then return end
	Bau.waffeTauschen(k.figur, k.wi, K.akzent(k))
	Lack.auf(k.figur:FindFirstChild("Waffe"), lack(k))
	k.besitzAb = 0 -- Anbauen verteilt neu, wer die Figur bewegt: gleich beim nächsten Schritt nachsehen (selbstBewegen), nicht erst nach einer Sekunde
end
-- Abschuss für die Meisterschaft der Waffe zählen. Ergebnis: Stand dieser Waffe (gespeichert + dieses Match) für die Anzeige beim Spieler
local function meister(k: any, opfer: any): number
	local id = D.WAFFEN[k.wi].id
	local plus = if opfer.zombie then F.MEISTER_ZOMBIE else 1
	local vorher = lack(k)
	k.jeWaffe[id] = (k.jeWaffe[id] or 0) + plus
	local jetzt = lack(k)
	if jetzt ~= vorher and k.lebt then
		-- Neue Stufe: Der Lack kommt sofort auf die Waffe, bei allen
		waffeZeigen(k)
		Effekt:FireClient(k.spieler, "lack", { wi = k.wi, stufe = jetzt })
	end
	return Spielstand.meister(k.spieler, id) + k.jeWaffe[id]
end

-- Waffe eines Kämpfers setzen (Werte, volles Magazin) und dem Spieler mitteilen
function K.waffeSetzen(k: any, wi: number, att: { number }?, weste: number?, helm: number?)
	k.wi, k.waffeSeit = wi, os.clock()
	k.att = att -- die Aufsätze zeigt der Spieler an seiner Waffe (WaffenBau.aufsaetze)
	k.werte = Regelwerk.werte(R.waffe(wi, att, weste, helm))
	K.zusatz("werte", k, k.werte)
	if K.modus == "zm" and K.zmWerte then K.zmWerte(k) end
	k.ammo = k.werte.mag
	k.ladenBis = 0
	if k.hum then
		k.hum.WalkSpeed = 16.9 * k.werte.spd
		if k.werte.sprung ~= 1 then k.hum.JumpHeight = 3.85 * k.werte.sprung end
	end
	waffeZeigen(k)
	K.waffeSenden(k)
end

-- Waffe dem Spieler (erneut) mitteilen – auch wenn er mitten im Match dazukommt und sein Skript beim ersten Mal noch nicht lauschte
function K.waffeSenden(k: any)
	if k.spieler and k.werte then WaffeEv:FireClient(k.spieler, { wi = k.wi, w = k.werte, ammo = k.ammo, stufe = k.ggStufe, stufen = #K.ggFolge, modus = K.modus, lack = lack(k), att = k.att }) end
end

-- Tempo und Feuerrate eines Kämpfers nach seinem Zustand: gebremst 0,6-fach, Adrenalin 1,3-fach, gelähmt 0.
-- Bots stellt der Server selbst ein; Spieler lesen die Angaben "Tempo" und "Feuer" an ihrer Figur.
function K.tempo(k: any)
	if not k.hum or not k.figur or k.zombie then return end
	local jetzt = os.clock()
	local adren = jetzt < (k.adrenBis or 0)
	local f = 1
	if jetzt < (k.langsamBis or 0) then f *= 0.6 end
	if adren then f *= 1.3 end
	if k.tempoMehr then f *= k.tempoMehr end -- vom Zusatz der Spielart (Verstärker, Sturm); danach K.tempo(k) rufen
	if jetzt < (k.stunBis or 0) then f = 0 end
	if k.tempoF ~= f then
		k.tempoF = f
		k.figur:SetAttribute("Tempo", f)
		k.figur:SetAttribute("Feuer", if adren then 1.3 else 1)
		if not k.spieler then k.hum.WalkSpeed = 16.9 * k.werte.spd * f end
	end
end

local function feuerF(k: any): number
	return if os.clock() < (k.adrenBis or 0) then 1.3 else 1
end

-- Schwebender Text über einer Stelle (Ausgewichen, Schild, Phönix, Gelähmt)
local function wort(pos: Vector3?, t: string, farbe: Color3, ton: string?)
	if pos then Effekt:FireAllClients("wort", { pos = pos, t = t, farbe = farbe, ton = ton, fern = ton ~= nil }) end
end

-- Klassik: alle tragen den Blaster, die Werte kommen aus den gewählten Fähigkeiten
function K.klWaffe(k: any)
	k.wi, k.att = 1, nil
	k.werte = Regelwerk.werte(R.perkWerte(k.ups or {}))
	K.zusatz("werte", k, k.werte)
	k.ammo = k.werte.mag
	k.ladenBis = 0
	k.tempoF = nil
	if k.hum then
		k.hum.WalkSpeed = 16.9 * k.werte.spd
		k.hum.JumpHeight = 3.85 * k.werte.sprung
	end
	K.tempo(k)
	waffeZeigen(k)
	if k.spieler then WaffeEv:FireClient(k.spieler, { wi = 1, w = k.werte, ammo = k.ammo, stufe = 1, stufen = 0, modus = K.modus, ups = k.ups, lack = lack(k) }) end
end

-- Blitz: jedes Leben eine zufällige Waffe (nie zweimal dieselbe hintereinander, kein Blaster, weder Schrotflinte noch Scharfschützengewehr), Aufsätze
-- zufällig (je Platz 40 %)
K.BZ_WAFFEN = { 2, 3, 5, 6, 7, 9 }
function K.bzWaffe(k: any)
	local l = Regelwerk.waffenliste(K.BZ_WAFFEN)
	local i = math.random(1, #l)
	if l[i] == k.bzLetzte and #l > 1 then i = (i - 1 + math.random(1, #l - 1)) % #l + 1 end
	k.bzLetzte = l[i]
	local att = {}
	for n = 1, 4 do att[n] = if math.random() < 0.4 then math.random(1, 3) else 0 end
	K.waffeSetzen(k, l[i], att)
end

function K.ausruestung(k: any)
	if K.modus == "bz" then
		K.bzWaffe(k)
	elseif K.modus == "kl" then
		K.klWaffe(k)
	elseif K.modus == "rk" then
		-- Raketenkrieg: alle mit dem Blaster (Weste und Helm bleiben); eine am Ständer gekaufte Waffe hält bis zum nächsten Tod
		local p = k.spieler and Spielstand.von(k.spieler)
		local wp = (p and p.wp) or { 1, 0, 0, 0, 0, 0, 0 }
		K.waffeSetzen(k, k.rkWaffe or 1, nil, wp[6], wp[7])
	elseif K.modus == "gg" then
		K.waffeSetzen(k, K.ggFolge[math.min(k.ggStufe, #K.ggFolge)] or 1)
	elseif k.spieler then
		local p = Spielstand.von(k.spieler)
		local wp = (p and p.wp) or { 1, 0, 0, 0, 0, 0, 0 }
		K.waffeSetzen(k, k.zmWaffe or Regelwerk.waffe(wp[1]), if k.zmWaffe then nil else { wp[2], wp[3], wp[4], wp[5] }, wp[6], wp[7])
	else
		K.waffeSetzen(k, Regelwerk.waffe(k.botWaffe or 1))
	end
end

-- Nummer einer Aura (sorte „a“) oder Schussfarbe („s“); nil, wenn es sie nicht gibt oder nichts getragen wird
local function zierNr(sorte: string, nr: any): number?
	return if Zier.stueck(sorte, nr) then nr else nil
end
-- Was ein Bot trägt: Etwa jeder dritte zeigt eine Aura, vier von zehn eine Schussfarbe – so sieht man im Spiel, was es zu kaufen gibt.
-- Erst wird die Seltenheit gewürfelt, dann ein Stück daraus: Legendäres bleibt etwas Besonderes, auch wenn die Listen wachsen.
K.BOT_ZIER = { a = 0.35, s = 0.4 } :: { [string]: number }
K.BOT_SELTEN = { { "c", 40 }, { "u", 28 }, { "r", 18 }, { "e", 10 }, { "l", 4 }, { "m", 2 } } :: { { any } }
function K.botZier(sorte: string): number
	if math.random() >= K.BOT_ZIER[sorte] then return 0 end
	local summe = 0
	for _, g in K.BOT_SELTEN do summe += g[2] end
	local wurf = math.random() * summe
	local selten = K.BOT_SELTEN[1][1]
	for _, g in K.BOT_SELTEN do
		selten = g[1]
		wurf -= g[2]
		if wurf < 0 then break end
	end
	local wahl = {}
	for nr, x in Zier.SORTEN[sorte].liste do
		if x.r == selten then table.insert(wahl, nr) end
	end
	return if #wahl > 0 then wahl[math.random(1, #wahl)] else 0
end

function K.neu(o: any)
	naechsteId += 1
	local k: any = {
		id = naechsteId, name = o.name, spieler = o.spieler, bot = o.bot == true, zombie = o.zombie == true, team = o.team,
		farbe = o.farbe or Color3.fromRGB(160, 170, 190), arm = o.arm, skin = o.skin, hut = o.hut, stufe = o.stufe or "normal", art = o.art,
		aura = zierNr("a", o.aura), sf = zierNr("s", o.schuss), -- Aura und Schussfarbe (nil = keine); „sf“ heißt sie auch im Ereignis „spur“
		jeWaffe = {}, -- Abschüsse je Waffe in diesem Match (Meisterschaft)
		wi = 1, werte = R.waffe(1), ammo = 10, ladenBis = 0, letzterSchuss = 0, lebt = false, schutzBis = 0, hp = 100, maxHp = 100,
		k = 0, t = 0, d = 0, hs = 0, serie = 0, bs = 0, ggStufe = 1, punkte = 0, start = os.clock(), totSeit = 0, botWaffe = o.botWaffe,
		ki = { naechst = 0, wp = nil, wpBis = 0, gesehen = 0, seite = 1, seiteBis = 0, letztePos = nil, festSeit = 0, hieb = 0 },
	}
	table.insert(K.liste, k)
	if k.spieler then vonSpieler[k.spieler] = k end
	return k
end

-- Im laufenden Match gewechselt: gilt sofort. Die Figur bleibt dieselbe, nur ihr Attribut ändert sich.
function K.zier(sp: Player, aura: number, schuss: number)
	local k = vonSpieler[sp]
	if not k then return end
	k.aura, k.sf = zierNr("a", aura), zierNr("s", schuss)
	if k.figur then k.figur:SetAttribute("Aura", k.aura) end
end

K.SCHUTZ_SEK = 1.6
K.SCHUTZ_BLITZ = 1.3

-- Wer schießt, verliert den Startschutz (und das sichtbare Schild)
local function schutzWeg(k: any)
	if k.schutzFest and os.clock() < k.schutzFest then return end -- Zombies: Nach einem Ersatz-Akku hält er auch, wenn man gleich schießt
	if k.schutzBis > 0 then
		k.schutzBis = 0
		local s = k.figur and k.figur:FindFirstChild("Startschutz")
		if s then s:Destroy() end
	end
end

function K.figurWeg(k: any)
	Bosse.weg(k)
	if k.figur then
		vonFigur[k.figur] = nil
		local f = k.figur
		k.figur, k.hum, k.wurzel = nil, nil, nil
		if k.spieler and k.spieler.Character == f then k.spieler.Character = nil end
		f:Destroy()
	end
end

function K.entfernen(k: any)
	K.figurWeg(k)
	k.lebt = false
	local i = table.find(K.liste, k)
	if i then table.remove(K.liste, i) end
	if k.spieler and vonSpieler[k.spieler] == k then vonSpieler[k.spieler] = nil end
end

function K.alleWeg()
	for i = #K.liste, 1, -1 do
		K.entfernen(K.liste[i])
	end
end

-- Figur bauen und an den Startpunkt stellen
-- Wer zuletzt (höchstens 6 s her) getroffen hat, bekommt den Abschuss, wenn jemand sich zurücksetzt oder abstürzt – sonst könnte man ihn so wegnehmen
local function letzterFeind(k: any): any
	local best, wannBest = nil, os.clock() - 6
	for h, wann in k.helfer or {} do
		if wann > wannBest and table.find(K.liste, h) and K.feind(h, k) then best, wannBest = h, wann end
	end
	return best
end

function K.aufstellen(k: any, pos: Vector3)
	K.figurWeg(k)
	local mass = if k.zombie then zombieArt(k.art).sc else 1
	if K.modus == "kl" and not k.zombie then
		-- Klassik: Leben und Größe kommen aus den Fähigkeiten (Koloss, Winzling, Panzerplatten …)
		local w = R.perkWerte(k.ups or {})
		k.maxHp = Regelwerk.leben(w.maxHp)
		mass = w.mass
		local jetzt = os.clock()
		k.schildDa, k.schildAb, k.schildSalve = w.p.shield > 0, 0, nil
		k.phoenixWeg, k.gift, k.langsamBis, k.stunBis, k.adrenBis, k.schussNr = false, nil, 0, 0, 0, 0
		k.granateAb, k.mineAb, k.pflege = jetzt + 2.5, jetzt + 3, jetzt
	end
	if K.modus ~= "kl" and K.modus ~= "zm" and not k.zombie and Regelwerk.wert("leben") ~= 100 then k.maxHp = Regelwerk.leben(100) end
	local gestalt: any = { name = k.name, farbe = if (teams() or K.rkAlle) and not k.zombie then K.akzent(k):Lerp(k.farbe, 0.25) else k.farbe, akzent = K.akzent(k), zombie = k.zombie, mass = mass, arm = k.arm, hut = k.hut, schlicht = #K.liste > 8, skin = k.skin, team = teams(), art = if K.zmBasis then K.zmBasis(k.art) else k.art, aura = if k.zombie then nil else k.aura }
	local boss = k.zombie and Bosse.ist(k.art)
	local figur = if boss then BossBau.figur(k.art, k.name) else Bau.roboter(gestalt)
	figur:PivotTo(CFrame.new(pos + Vector3.new(0, (mass - 1) * 2.3, 0)) * CFrame.Angles(0, math.random() * math.pi * 2, 0))
	if k.zombie and K.zmFigur then
		k.figur = figur
		K.zmFigur(k)
	end
	if teams() then figur:SetAttribute("Seite", k.team) elseif K.modus == "zm" then figur:SetAttribute("Seite", if k.zombie then 1 else 0) end -- wer zusammengehört: Das Fadenkreuz wird nur bei Gegnern grau (Waffe.luau)
	if k.zombie then figur:SetAttribute("Zombie", true) end -- Ton.luau: Zombies stöhnen und schlurfen
	local hum = figur:FindFirstChildOfClass("Humanoid") :: Humanoid
	k.figur, k.hum, k.wurzel = figur, hum, figur.PrimaryPart
	k.groesse, k.spur = mass, nil
	k.startOrt, k.startZeit, k.startKarte = k.wurzel.Position, os.clock(), Karten.ordner -- hier hat der Server die Figur hingestellt: Von hier rechnet der Schummel-Schutz
	vonFigur[figur] = k
	k.hp = k.maxHp
	hum.MaxHealth = k.maxHp
	hum.Health = k.maxHp
	k.lebt = true
	if boss then Bosse.aufgestellt(k) end
	local schutzSek = if K.modus == "bz" then K.SCHUTZ_BLITZ else K.SCHUTZ_SEK
	k.schutzBis = os.clock() + (if k.zombie then 0 else schutzSek)
	if K.modus == "kl" and k.ups and next(k.ups) then
		-- Aufsatz.luau zeigt den anderen, welche Fähigkeiten dieser Roboter hat
		local l = {}
		for id, n in k.ups do table.insert(l, id .. n) end
		table.sort(l)
		figur:SetAttribute("Ups", table.concat(l, ","))
	end
	if not k.zombie then
		figur:SetAttribute("Nr", k.id) -- daran erkennt das Zuschauen die Roboter (Zombies haben keine)
		-- Startschutz sichtbar machen: Schutzschild um die Figur, bis der Schutz endet oder die Figur schießt
		local schild = Instance.new("ForceField")
		schild.Name = "Startschutz"
		schild.Visible = true
		schild.Parent = figur
		os.spaeter(schutzSek, function()
			if schild.Parent then schild:Destroy() end
		end)
	end
	k.ki.letztePos = nil
	-- neues Leben: nichts vom alten Gefecht mitnehmen (sonst liefe ein Bot nach dem Wiederkommen erst zu der Stelle, an der er fiel)
	k.ki.ziel, k.ki.zuletzt, k.ki.blickWeg, k.ki.blickWer, k.ki.nachBis, k.ki.planWp, k.ki.planBis = nil, nil, nil, nil, nil, nil, nil
	k.ki.fleck, k.ki.druckBis = nil, nil
	k.ki.deck, k.ki.deckAb, k.ki.rueckBis, k.ki.rueckAb, k.ki.rutschBis, k.ki.rutschAb, k.ki.duckt, k.ki.duckAb, k.ki.deckNr = nil, nil, nil, nil, nil, nil, nil, nil, nil
	Weise.neu(k)
	k.knallOrt, k.knallZeit = nil, nil
	k.ki.wp, k.ki.wpBis = nil, 0 -- auch der alte Wegpunkt (z. B. die Stelle des letzten Gefechts) gilt nach dem Wiederkommen nicht mehr
	k.schutzWort = nil
	k.imSchuss, k.waffeNeu = false, nil
	k.helfer = nil -- Treffer aus dem letzten Leben zählen nicht als Vorlage
	if k.spieler then
		k.spieler.Character = figur
		figur.Parent = workspace
		pcall(function() k.wurzel:SetNetworkOwner(k.spieler) end)
	else
		hum.AutoRotate = k.zombie and not boss
		k.ausricht = nil
		if not k.zombie or boss then
			local at = Instance.new("Attachment")
			at.Name = "AusrichtungAnker"
			at.Parent = k.wurzel
			local al = Instance.new("AlignOrientation")
			al.Name = "Ausrichtung"
			al.Mode = Enum.OrientationAlignmentMode.OneAttachment
			al.Attachment0 = at
			al.RigidityEnabled = false
			al.MaxTorque = 1e8
			al.MaxAngularVelocity = if boss then zombieArt(k.art).dreh elseif k.weise then Weise.drehtempo(k) else 40
			al.Responsiveness = 45
			al.CFrame = k.wurzel.CFrame.Rotation
			al.Parent = k.wurzel
			k.ausricht = al
		end
		figur.Parent = workspace
		pcall(function() k.wurzel:SetNetworkOwner(nil) end)
	end
	if not k.zombie then
		K.ausruestung(k)
	else
		hum.WalkSpeed = k.tempo or 12
	end
	if not k.zombie then K.zusatz("aufgestellt", k) end
	hum.Died:Connect(function()
		if k.figur == figur and k.lebt then K.tot(k, letzterFeind(k), false) end
	end)
end

function K.tot(opfer: any, taeter: any, kopf: boolean?, direkt: boolean?)
	if not opfer.lebt then return end
	opfer.lebt = false
	opfer.t += 1
	local serieVorher: number = opfer.serie or 0 -- so viele Abschüsse hatte das Opfer in Folge (für „SERIE BEENDET“ beim Täter)
	opfer.serie = 0
	opfer.totSeit = os.clock()
	local pos = if opfer.wurzel then opfer.wurzel.Position else Vector3.zero
	opfer.totPos = pos
	-- Vorlage: Wer das Opfer in den letzten 6 s getroffen hat und es nicht selbst erledigt, bekommt eine Meldung (kein Punkt, keine Coins).
	-- Nur wenn es wirklich ein anderer erledigt hat – nicht bei Absturz oder verschwundener Figur (dann gibt es keinen Täter).
	local helfer = opfer.helfer
	opfer.helfer = nil
	if helfer and taeter then
		for h, wann in helfer do
			if h ~= taeter and h.spieler and h.spieler.Parent and opfer.totSeit - wann < 6 and K.feind(h, opfer) then
				Effekt:FireClient(h.spieler, "vorlage", { opfer = opfer.name })
			end
		end
	end
	local kopfgeld = false
	if taeter and taeter ~= opfer and K.modus == "bz" then
		-- Kopfgeld: Wer den alleinigen Anführer (mindestens 3 Punkte) erwischt, bekommt 2 statt 1
		kopfgeld = opfer.punkte >= 3
		for _, q in K.liste do
			if q ~= opfer and not q.zombie and q.punkte >= opfer.punkte then kopfgeld = false end
		end
		taeter.punkte += if kopfgeld then 2 else 1
	end
	koennenRechnen(opfer, taeter)
	local mz: number? = nil -- Stand der Waffen-Meisterschaft
	if taeter and taeter ~= opfer then
		taeter.k += 1
		-- Für die Waffe zählt, was sie selbst getroffen hat (auch Splitter der eigenen Rakete), nicht Turm, Mine oder Brandfeld.
		-- In Klassik gehört alles zum Blaster (Gift, Kettenblitz)
		if taeter.spieler and (direkt or taeter.werte.ex > 0 or K.modus == "kl") then mz = meister(taeter, opfer) end
		-- Serie = Abschüsse ohne eigenen Tod: Was nach dem eigenen Tod noch trifft (Mine, Turm, Brandfeld, Letzter Knall), zählt
		-- nicht mit – sonst begänne das nächste Leben schon mit einer Serie
		if taeter.lebt then
			taeter.serie += 1
			taeter.bs = math.max(taeter.bs, taeter.serie)
		end
		if kopf then taeter.hs += 1 end
		local tp = taeter.werte.p
		if tp and taeter.lebt then
			-- Sanitäter: Abschuss repariert; Adrenalin: 3 s je Stufe schneller laufen und feuern
			if tp.medkit > 0 then
				taeter.hp = math.min(taeter.maxHp, taeter.hp + tp.medkit)
				if taeter.hum then taeter.hum.Health = taeter.hp end
			end
			if tp.adren > 0 then
				taeter.adrenBis = os.clock() + 3 * tp.adren
				K.tempo(taeter)
			end
		end
		-- Wer einen Kampf gewinnt, bekommt etwas Leben zurück – sonst zerstört ihn gleich der Nächste
		if taeter.lebt and R.HEIL_ARTEN[K.modus] then
			taeter.hp = math.min(taeter.maxHp, taeter.hp + R.HEIL_ABSCHUSS)
			if taeter.hum then taeter.hum.Health = taeter.hp end
		end
	end
	Effekt:FireAllClients("kill", { taeter = taeter and taeter.name, opfer = opfer.name,
		taeterId = taeter and taeter.spieler and taeter.spieler.UserId, opferId = opfer.spieler and opfer.spieler.UserId, kopf = kopf == true, wi = taeter and taeter.wi, mz = mz, pos = pos, zombie = opfer.zombie,
		serie = taeter and taeter.serie, ende = if serieVorher >= 3 then serieVorher else nil, kopfgeld = kopfgeld, modus = K.modus, sek = if opfer.zombie then nil else K.wiederSek(opfer),
		boss = opfer.trefferWeit ~= nil, tf = taeter and K.akzent(taeter), of = K.akzent(opfer) })
	if opfer.trefferWeit then Bosse.tot(opfer, taeter) end
	-- Blick auf den Gegner: Die Kamera des Zerstörten schaut kurz dorthin, von wo der Treffer kam. Das geht nur an das Opfer selbst
	-- und nur bei einem gezielten Treffer (Kugel, Volltreffer, Hieb). Bei Turm, Mine, Brandfeld, Gift oder Granate steht der Gegner,
	-- dem der Abschuss angerechnet wird, irgendwo – dort gäbe es nichts zu sehen, und sein Ort geht niemanden etwas an
	-- (auch der Richtungsstrich beim Treffer zeigt dann auf Turm, Mine oder Feuer, siehe „quelle“ in K.schaden).
	if direkt and opfer.spieler and taeter and taeter ~= opfer and taeter.wurzel then
		Effekt:FireClient(opfer.spieler, "blick", { ort = pos, von = taeter.wurzel.Position, sek = K.wiederSek(opfer) })
	end
	if opfer.wurzel then
		while gefallen[1] and opfer.totSeit - gefallen[1].t > 1 do table.remove(gefallen, 1) end
		table.insert(gefallen, { t = opfer.totSeit, wurzel = { Position = pos }, groesse = opfer.groesse or 1, spur = if opfer.spurFigur == opfer.figur then opfer.spur else nil })
	end
	K.figurWeg(opfer)
	local op = opfer.werte.p
	if op and op.deathBomb > 0 and not opfer.zombie then
		-- Letzter Knall: Explosion an der Stelle, an der man fällt
		K.explosion(pos, (150 + 40 * (op.deathBomb - 1)) / D.MASS, 55 * op.deathBomb, opfer)
	end
	K.zusatz("tot", opfer, taeter, kopf == true, direkt == true)
	K.beiTod(opfer, taeter)
	-- Gun Game: nächste Stufe – hier und nicht in K.schaden, damit niemand sie dem Gegner durch Zurücksetzen oder einen Absturz wegnimmt
	if K.modus == "gg" and K.laeuft and taeter and taeter ~= opfer and taeter.lebt and not opfer.zombie then
		taeter.ggStufe += 1
		if taeter.ggStufe > #K.ggFolge then
			K.beiGGSieg(taeter)
		elseif taeter.imSchuss then
			taeter.waffeNeu = true -- erst, wenn der Schuss ganz verrechnet ist (siehe schussAus)
		else
			K.ausruestung(taeter)
		end
	end
end

-- o (alles freiwillig): fx = gezielter Treffer einer Kugel oder Volltreffer einer Explosivwaffe (löst die Fähigkeiten des Schützen aus:
-- Gift, Frost, Rückstoß, Lähmung – heute hat nur der Blaster in Klassik solche Fähigkeiten), salve = Nummer des Schusses (ein Schild
-- hält alle Kugeln desselben Schusses ab), neben = Folgeschaden (Stacheln, Gift – kein Ausweichen, kein Schild, keine Stacheln zurück),
-- fest = kein Ausweichen (Kettenblitz), nah = Hieb eines Zombies, gezielt = Sprengwirkung des eigenen Volltreffers (zählt für den Blick
-- nach dem Abschuss als gezielt, löst aber keine Fähigkeiten ein zweites Mal aus), quelle = Ort, von dem der Schaden kommt, wenn das
-- nicht der Schütze selbst ist (Turm, Mine, Feuer, Kettenblitz; false = keine Richtung) – der Getroffene erfährt dann nur diesen Ort
function K.schaden(ziel: any, betrag: number, von: any, kopf: boolean?, pos: Vector3?, o: any?)
	if not ziel.lebt or not K.laeuft or betrag <= 0 then return end
	if os.clock() < ziel.schutzBis then
		-- Der Schütze sieht und hört, dass sein Treffer am Startschutz abprallt – sonst wirkt es, als zähle der Treffer grundlos nicht.
		-- Nur bei gezielten Treffern (Kugel oder Volltreffer einer Explosivwaffe – nicht bei Splitterwirkung oder Kettenblitz) und höchstens zweimal je Sekunde
		-- für jeden Schützen (Schrot und Dauerfeuer melden sonst jede Kugel).
		local jetzt0 = os.clock()
		local gemeldet: { [any]: number } = ziel.schutzWort or {}
		ziel.schutzWort = gemeldet
		if von and von.spieler and o and o.fx and K.feind(von, ziel) and jetzt0 >= (gemeldet[von] or 0) then
			gemeldet[von] = jetzt0 + 0.5
			local ort0 = pos or (ziel.wurzel and ziel.wurzel.Position)
			if ort0 then Effekt:FireClient(von.spieler, "wort", { pos = ort0, t = "Geschützt", farbe = Color3.fromRGB(127, 231, 255), ton = "schild" }) end
		end
		return
	end
	if von and not K.treffbar(von, ziel) then return end
	local opt: any = o or {}
	if von and von ~= ziel and not von.zombie and not opt.neben then
		betrag = Regelwerk.treffer(betrag, kopf == true, von.werte.ex > 0)
		if betrag <= 0 then return end
	end
	local anders = K.zusatz("treffer", ziel, betrag, von, kopf == true, opt)
	if type(anders) == "number" then
		betrag = anders
		if betrag <= 0 then return end
	end
	local jetzt = os.clock()
	local zp: any = ziel.werte.p
	local vp: any = von and von.werte.p
	local ort = pos or (ziel.wurzel and ziel.wurzel.Position)
	local krit = false
	if ziel.trefferWeit then
		if K.modus == "zm" and K.zmSchaden then betrag = K.zmSchaden(ziel, betrag, von, kopf, o) end -- hier schon: Auch die Arme des Haldentitans spüren die Verstärkung
		betrag = Bosse.vorSchaden(ziel, betrag, von, kopf)
		if betrag <= 0 then
			-- Der Schirm des Magnetkolosses hält die Kugel ab: Wer schießt, sieht es (höchstens zweimal je Sekunde)
			if von and von.spieler and jetzt >= (ziel.abprallAb or 0) then
				ziel.abprallAb = jetzt + 0.5
				Effekt:FireClient(von.spieler, "wort", { pos = ort, t = "Geschützt", farbe = Color3.fromRGB(127, 231, 255), ton = "schild" })
			end
			return
		end
	end
	if K.modus == "bz" and von and von ~= ziel then betrag = ziel.hp end -- Blitz: ein Treffer reicht
	if zp and not opt.neben then
		if not opt.fest and zp.dodge > 0 and math.random() < zp.dodge then
			wort(ort, "Ausgewichen", Color3.fromRGB(232, 235, 242))
			return
		end
		if zp.shield > 0 then
			if opt.salve and ziel.schildSalve == opt.salve then return end
			if ziel.schildDa then
				ziel.schildDa = false
				ziel.schildSalve = opt.salve
				ziel.schildAb = jetzt + math.max(2.5, 6.5 - 1.5 * (zp.shield - 1))
				wort(ort, "Schild", Color3.fromRGB(127, 231, 255), "schild")
				return
			end
		end
	end
	if vp and von ~= ziel and not opt.neben then
		if vp.crit > 0 and math.random() < vp.crit then
			betrag *= 2
			krit = true
		end
		if vp.lastst > 0 and von.hp < von.maxHp * 0.3 then betrag *= 1.35 end
	end
	if zp and zp.phoenix > 0 and not ziel.phoenixWeg and betrag >= ziel.hp then
		-- Phönix: einmal pro Leben mit 40 % wieder aufstehen
		ziel.phoenixWeg = true
		ziel.hp = ziel.maxHp * 0.4
		if ziel.hum then ziel.hum.Health = ziel.hp end
		wort(ort, "PHÖNIX!", Color3.fromRGB(255, 176, 64))
		return
	end
	if vp and opt.fx and von ~= ziel and vp.stun > 0 and math.random() < vp.stun then
		ziel.stunBis = jetzt + 0.6
		K.tempo(ziel)
		wort(ort, "Gelähmt", Color3.fromRGB(127, 231, 255))
	end
	if zp and zp.thorns > 0 and von and von ~= ziel and not opt.neben and von.lebt then
		K.schaden(von, betrag * zp.thorns, ziel, false, nil, { neben = true })
		if not ziel.lebt then return end
	end
	if K.modus == "zm" and K.zmSchaden and not ziel.trefferWeit then betrag = K.zmSchaden(ziel, betrag, von, kopf, o) end
	betrag = math.min(betrag, ziel.hp)
	ziel.hp -= betrag
	ziel.letzterSchaden = jetzt
	-- Merken, wer diesen Gegner wann zuletzt getroffen hat: für die Vorlage (nur Spieler bekommen die Meldung) und dafür, wem der
	-- Abschuss gehört, wenn der Getroffene sich zurücksetzt oder abstürzt (auch Bots)
	if von and not von.zombie and von ~= ziel and not ziel.zombie then
		local h: { [any]: number } = ziel.helfer or {}
		ziel.helfer = h
		h[von] = jetzt
	end
	if ziel.hum then ziel.hum.Health = math.max(0.01, ziel.hp) end
	if von then
		von.d += betrag
		if K.modus == "zm" and von.spieler then K.zmPunkte(von, 10) end
		if von.spieler then Effekt:FireClient(von.spieler, "treffer", { dmg = betrag, kopf = kopf == true, krit = krit, tot = ziel.hp <= 0, pos = ort }) end
		if vp and von ~= ziel and von.lebt and not opt.neben and vp.leech > 0 then
			-- Vampirkern: heilt um einen Teil des Schadens
			von.hp = math.min(von.maxHp, von.hp + betrag * vp.leech)
			if von.hum then von.hum.Health = von.hp end
		end
	end
	if ziel.spieler then
		local woher: Vector3? = nil
		if opt.quelle ~= nil then
			woher = opt.quelle or nil
		elseif von and von.wurzel then
			woher = von.wurzel.Position
		end
		Effekt:FireClient(ziel.spieler, "schaden", { von = woher, dmg = betrag })
	end
	if vp and opt.fx and von ~= ziel and ziel.hp > 0 then
		if vp.poison > 0 then
			local g = ziel.gift -- ätzt er schon, läuft der Takt weiter: Sonst verschöbe jeder neue Treffer den nächsten Schaden
			ziel.gift = { bis = jetzt + 3, d = vp.poison, von = von, ab = if g and jetzt < g.bis then g.ab else jetzt + 0.5 }
		end
		if vp.slow > 0 then
			ziel.langsamBis = jetzt + 1.5
			K.tempo(ziel)
		end
		if vp.knock > 0 and von.wurzel and ziel.wurzel then
			local r = ziel.wurzel.Position - von.wurzel.Position
			r = Vector3.new(r.X, 0, r.Z)
			if r.Magnitude > 0.01 then
				local stoss = r.Unit * (vp.knock / D.MASS)
				if ziel.spieler then
					ziel.stossBis = os.clock() + 1.2 -- der Schummel-Schutz rechnet diesen Weg nicht mit
					Effekt:FireClient(ziel.spieler, "stoss", { v = stoss })
				else
					ziel.wurzel.AssemblyLinearVelocity += stoss
				end
			end
		end
	end
	if ziel.hp <= 0 then
		if von and K.modus == "zm" and von.spieler then K.zmPunkte(von, ((if kopf then 100 else 60) + (zombieArt(ziel.art).pts or 0)) * (if ziel.istBoss then 1 else ZmWaren.ABSCHUSS)) end
		K.tot(ziel, if von and von ~= ziel and not K.feind(von, ziel) then nil else von, kopf, o ~= nil and (o.fx == true or o.nah == true or o.gezielt == true))
	end
end

-- Kettenblitz: 40 % des Schadens springen auf den nächsten anderen Gegner im Umkreis von 15 Studs (240 Einheiten) über.
-- Der Richtungsstrich des zweiten Getroffenen zeigt zum ersten (von dort springt der Blitz), nicht zum Schützen.
function K.kette(von: any, erster: any, betrag: number)
	if not erster.wurzel and not erster.totPos then return end
	local mitte = if erster.wurzel then erster.wurzel.Position else erster.totPos
	local best, bd = nil, 240 / D.MASS
	for _, z in K.liste do
		if z ~= erster and z.lebt and z.wurzel and K.feind(von, z) then
			local d = (z.wurzel.Position - mitte).Magnitude
			if d < bd then best, bd = z, d end
		end
	end
	if best then
		Effekt:FireAllClients("blitz", { von = mitte, nach = best.wurzel.Position })
		K.schaden(best, betrag, von, false, best.wurzel.Position, { fest = true, quelle = mitte })
	end
end

-- Was ein Kugeltreffer in Klassik zusätzlich auslöst: Sprenggeschosse und Kettenblitz
local function nachTreffer(k: any, ziel: any, pos: Vector3, mal: number)
	local p: any = k.werte.p
	if not p then return end
	if p.explode > 0 then K.explosion(pos, p.explode / D.MASS, k.werte.dmg * mal * (if ziel then 0.55 else 0.7), k, nil, ziel) end
	if ziel and p.chain > 0 then K.kette(k, ziel, k.werte.dmg * mal * 0.4) end
end

-- Nummer für den nächsten Schuss und Faktor der Kanonenkugel (jeder 6. Schuss dreifacher Schaden)
local function salve(k: any): (number, number)
	naechsteSalve += 1
	k.schussNr = (k.schussNr or 0) + 1
	local p: any = k.werte.p
	return naechsteSalve, if p and p.bigshot > 0 and k.schussNr % 6 == 0 then 3 else 1
end

local function mauerAuf(von: Vector3, nach: Vector3): RaycastResult? -- erste Mauer auf der Strecke, Hüllen zählen nicht
	local p = Karten.strahlKarte()
	local t = workspace:Raycast(von, nach - von, p)
	for _ = 1, 8 do
		if not t or t.Instance.Name ~= "Huelle" then break end
		local ab = t.Position + (nach - von).Unit * 0.02 -- weiter im Inneren der Hülle: Ein Strahl trifft das Teil nicht, in dem er beginnt
		t = workspace:Raycast(ab, nach - ab, p)
	end
	return t
end

-- Schützt etwas Festes vor einer Druckwelle, die von „mitte“ aus um v weit reicht? Mauern immer. Schmale Zierde (Laterne, Pfosten, Baumstamm – fest,
-- seit es Huelle.luau gibt) hält sie nicht auf: Ist es anderthalb Studs daneben frei, geht sie vorbei. So bleibt der Schaden von Explosionen wie zuvor.
local function gedeckt(mitte: Vector3, v: Vector3): boolean
	local nurKarte = Karten.strahlKarte()
	local wand = workspace:Raycast(mitte, v, nurKarte)
	if not wand or wand.Instance.Name ~= "Huelle" then return wand ~= nil end
	if mauerAuf(mitte, mitte + v) then return true end -- hinter der Hülle steht eine Mauer: Die schützt wie immer
	local quer = Vector3.new(-v.Z, 0, v.X)
	if quer.Magnitude < 0.05 then return true end
	quer = quer.Unit * 1.5
	for _, q in { quer, -quer } do
		if not workspace:Raycast(mitte, q, nurKarte) and not workspace:Raycast(mitte + q, v - q, nurKarte) then return false end
	end
	return true
end
K.gedeckt = gedeckt

-- Explosion: voller Schaden in der Mitte, am Rand 25 %; Wände schützen
-- direkt: wen der Schuss selbst getroffen hat (Volltreffer) – für ihn gilt die Explosion als gezielter Treffer
-- gezielt: wen die Kugel davor schon getroffen hat (Sprenggeschosse) – gezielt für den Blick, aber ohne die Fähigkeiten noch einmal auszulösen
-- fremd: Die Explosion kommt nicht vom Schützen her (Mine, Granate, Rakete) – der Richtungsstrich zeigt auf die Explosion, nicht auf den Besitzer
function K.explosion(pos: Vector3, radius: number, schaden: number, von: any, direkt: any?, gezielt: any?, fremd: boolean?, ohneBild: boolean?)
	if not ohneBild then Effekt:FireAllClients("explosion", { pos = pos, r = radius }) end
	K.beiExplosion(pos, radius, schaden, von)
	K.zusatz("knall", pos, radius, schaden, von)
	local nurKarte = Karten.strahlKarte()
	-- Die Sicht beginnt etwas über dem Einschlag (sonst schützte schon der Boden) – außer dicht unter einer Decke, dort steckte sie in ihr
	local hoch = Vector3.new(0, 0.5, 0)
	local mitte = if workspace:Raycast(pos, hoch, nurKarte) then pos else pos + hoch
	for _, z in table.clone(K.liste) do
		if z.lebt and z.wurzel and (z == von or K.treffbar(von, z)) then
			local koerper, rand = z.wurzel.Position, 0
			if z.trefferWeit then koerper, rand = Bosse.koerper(z, pos) end
			local v = koerper - pos
			local weit = math.max(0, v.Magnitude - rand) -- ein Boss ist breit: gerechnet ab seinem Rand
			if weit <= radius and not gedeckt(mitte, v) then
				local f = 1 - 0.75 * (weit / radius)
				if z == von then
					-- Eigene Rakete: halber Schaden (Schutz gegen Selbstabschuss aus Versehen bleibt spürbar)
					z.hp = math.max(1, z.hp - schaden * f * 0.5)
					if z.hum then z.hum.Health = z.hp end
				else
					K.schaden(z, schaden * f * z.werte.ruestung, von, false, z.wurzel.Position,
						if z == direkt then { fx = true } elseif z == gezielt then { gezielt = true } elseif fremd then { quelle = pos } else nil)
				end
			end
		end
	end
	-- zuletzt: Gegen diese Explosion schützt die Wand noch (Sprenggeschosse einer Waffe sind zu klein für ein Loch)
	if radius >= 6 and not ohneBild then Sprengung.knall(pos, radius, "granate") end
end

local function auge(k: any): Vector3
	return k.wurzel.Position + Vector3.new(0, 1.45, 0)
end

local function sicht(von: Vector3, nach: Vector3): boolean
	local p = Karten.strahlKarte()
	return workspace:Raycast(von, nach - von, p) == nil
end
K.sicht = sicht

-- Wie „sicht“, aber hin und zurück geprüft – für alles, was ein Spieler selbst meldet. In Roblox trifft ein Strahl das Teil nicht, in dem oder auf
-- dessen Fläche er beginnt (in Studio nachgemessen). Nur hin geprüft, schösse man mit dem Auge in einer Wand durch sie hindurch, und ein Punkt
-- im Boden hinter einer Mauer gälte als freie Stelle.
local function linieFrei(a: Vector3, b: Vector3): boolean
	return sicht(a, b) and sicht(b, a)
end

-- Auge der Figur, „hoch“ Studs über ihrer Mitte. Springt sie in einer Tür, steckt es im Sturz: Dann zählt die Stelle dicht darunter.
local function augeBei(k: any, hoch: number): Vector3
	local mitte: Vector3 = k.wurzel.Position
	local decke = workspace:Raycast(mitte, Vector3.new(0, hoch, 0), Karten.strahlKarte())
	return if decke then decke.Position - Vector3.new(0, 0.05, 0) else mitte + Vector3.new(0, hoch, 0)
end

-- Bahn einer Kugel vom Auge zum gemeldeten Punkt: frei? Dazu die Wand kurz vor dem Punkt (1,5 Studs Spielraum, der Server sieht alles leicht versetzt)
-- und die Stelle, an der die Kugel ankommt. Vor einer Wand liegt sie 0,05 Studs davor: Genau auf der Fläche ginge eine Explosion durch die Wand.
local VOR_WAND = 0.05
local function bahnVon(von: Vector3, pos: Vector3): (boolean, RaycastResult?, Vector3)
	local weg = pos - von
	local wand = workspace:Raycast(von, weg, Karten.strahlKarte())
	local vorn = if wand then wand.Position - weg.Unit * VOR_WAND else pos
	return (not wand or (wand.Position - von).Magnitude >= weg.Magnitude - 1.5) and sicht(vorn, von), wand, vorn
end
-- Seit auch Laternen, Bäume und Automaten fest sind (Huelle.luau), steht überall etwas Schmales im Feld. Der Server sieht den Schützen einen Augenblick
-- später als er sich selbst, im Lauf ein bis zwei Studs versetzt: Eine Kugel, die am Bildschirm knapp an der Laterne vorbeiging, träfe sie hier.
-- Stehen nur Hüllen im Weg, zählt darum auch die Bahn von ein oder zwei Studs daneben. Großzügiger als ohne Hüllen wird es dabei nie: Jede Mauer auf
-- der geraden Bahn sperrt wie immer. Und wer ehrlich spielt, schießt durch keine Hülle: Seine Kugel endet schon auf dem eigenen Rechner an ihr.
local DANEBEN = { 1, -1, 2, -2 }
-- wie bahnVon; der vierte Wert ist das Auge, von dem aus die Bahn frei ist
local function bahnPruefen(von: Vector3, pos: Vector3): (boolean, RaycastResult?, Vector3, Vector3)
	local frei, wand, vorn = bahnVon(von, pos)
	if not wand or wand.Instance.Name ~= "Huelle" or (wand.Position - pos).Magnitude <= 0.3 then return frei, wand, vorn, von end
	local weg = pos - von
	local quer = Vector3.new(-weg.Z, 0, weg.X)
	local mauer = mauerAuf(von, pos)
	local ende = if mauer then mauer.Position - weg.Unit * VOR_WAND else pos
	if quer.Magnitude < 0.05 or (mauer and (mauer.Position - von).Magnitude < weg.Magnitude - 1.5) or mauerAuf(ende, von) then return frei, wand, vorn, von end
	quer = quer.Unit
	for _, s in DANEBEN do
		local ab = von + quer * s
		if linieFrei(von, ab) then
			local frei2, wand2, vorn2 = bahnVon(ab, pos)
			if frei2 and (not wand2 or wand2.Instance.Name ~= "Huelle" or (wand2.Position - pos).Magnitude <= 0.3) then
				if mauer then return true, mauer, ende, von end
				return true, wand2, vorn2, ab
			end
		end
	end
	return frei, wand, vorn, von
end

-- Der Schuss ist ganz verrechnet. Gun Game: Erst jetzt gibt es die nächste Waffe. Bis hierher gilt für alle seine Kugeln, für Bild und Ton bei den
-- anderen und für jeden Abschuss die Waffe, mit der er abgegeben wurde.
local function schussAus(k: any)
	k.imSchuss = false
	if k.wurzel then k.knallOrt, k.knallZeit = k.wurzel.Position, os.clock() end -- Bots hören Schüsse (siehe suchen)
	if k.waffeNeu then
		k.waffeNeu = nil
		if K.laeuft then K.ausruestung(k) end -- war es der Schuss zum Sieg, bleibt die Waffe, mit der man auf dem Treppchen steht
	end
end

-- Magazin: Nachladen läuft über die Uhr des Servers (vorlauf: so viel früher darf der erste Schuss danach ankommen – siehe SCHUTZ.eimer)
local function magazin(k: any, vorlauf: number?): boolean
	local jetzt = os.clock()
	if k.ladenBis > 0 then
		if jetzt < k.ladenBis - (vorlauf or 0) then return false end
		k.ammo = k.werte.mag
		k.ladenEnde = k.ladenBis
		k.ladenBis = 0
	end
	return k.ammo > 0
end

function K.nachladen(k: any)
	if not k.lebt or k.ladenBis > 0 or k.ammo >= k.werte.mag then return end
	if k.spieler then
		-- volle Ladezeit, gerechnet ab dem letzten Schuss, den der Eimer schon vorgezogen hat; Schwankungen der Leitung fängt der Eimer ab
		k.ladenBis = math.max(os.clock(), k.letzterSchuss) + k.werte.reload
	else
		k.ladenBis = os.clock() + k.werte.reload * 0.92
	end
	Lernen.geladen(k)
end

-- Schuss eines Spielers: Der Spieler meldet, was er getroffen hat – der Server prüft Takt, Magazin, Reichweite und freie Schussbahn.
-- ---------- Schummel-Schutz ----------
-- Die Figur eines Spielers bewegt sein eigener Rechner, und wohin ein Schuss geht, meldet er auch selbst.
-- Der Server glaubt das nur, soweit es zum Spiel passt:
--  1. Tempo: Er rechnet mit, wie weit die Figur höchstens gekommen sein kann (Sprint, Rutschen, Stiefel, Adrenalin,
--     dazu ein Viertel Luft). Stockt die Verbindung, darf sie bis zu 2,5 s nachholen. Wer weiter kommt, schießt 1 s
--     lang nicht; beim dritten Mal in 10 s – oder bei einem Sprung, den auch das Nachholen nicht erklärt – stellt der
--     Server die Figur an die letzte gute Stelle zurück.
--  2. Blick: In der Ich-Sicht dreht Roblox die Figur mit der Kamera. Ein Schuss, der mehr als 100° an der Blickrichtung
--     der Figur vorbeigeht (also nach hinten), zählt nicht. Das gilt erst, wenn bei diesem Spieler fünf Schüsse zur
--     Blickrichtung gepasst haben – so sperrt die Prüfung niemanden aus, dessen Gerät die Figur anders dreht.
--     Ein einzelner Ausreißer geht durch (blitzschnelle Drehung, Verzögerung im Netz), der nächste binnen 2 s nicht.
--  3. Garbe: Alle Kugeln eines Schusses liegen in einem Kegel, so weit die Waffe streut. Kugeln außerhalb zählen nicht.
-- Nah am Schützen schwanken die Winkel (der Server sieht die Figur leicht verspätet) – darum der Zuschlag „versatz“.
--  4. Feuerrate (Eimer): „letzterSchuss“ ist bei Spielern die Zeit, zu der dieser Schuss nach dem Takt der Waffe frühestens fällig war.
--     Jeder Schuss schiebt sie um einen vollen Takt weiter; er zählt, solange er höchstens „eimer“ Sekunden vor seiner Zeit ankommt.
--     Kommen Schüsse durch eine schwankende Leitung in Klumpen an, zählen darum alle. Auf Dauer schießt aber niemand schneller als seine
--     Waffe (vorher galt nur ein Mindestabstand von 60 % des Takts: 67 % schneller war erlaubt, und Klumpen verloren Schüsse).
--  6. Mauern: Die Mitte der Figur darf nie in einem festen Teil der Karte liegen (Karten.imMauerwerk), auch nicht im Kern oder in einem Bauwerk
--     (K.inBauwerk). Wer durch eine Wand geht, kommt zurück an die letzte freie Stelle und schießt 1 s lang nicht – sonst träfe man aus einem
--     Haus heraus alle und wäre selbst unverwundbar.
--  5. Fliegen: Wer länger ohne Boden ist, als Sprünge und Fall es erlauben, kommt zurück an die letzte Stelle mit Boden (siehe flugPruefen).
K.SCHUTZ = { an = true, luft = 1.25, fest = 6, nachholen = 2.5, sperre = 1, blick = math.rad(100), blickFrist = 2, versatz = 4, eimer = 0.3, flugLuft = 0.5, flugHoch = 3,
	ort = 3.2, kopf = 1.7, -- so weit darf ein gemeldeter Treffer von Rumpf- und Kopfmitte liegen (mal Größe)
	kante = 0.4, -- schneidet die Schussbahn weniger Studs Wand an, ist das nur eine Kante
	zaehler = { tempo = 0, zurueck = 0, mauer = 0, blick = 0, garbe = 0, takt = 0, flug = 0, ort = 0 } }
local SCHUTZ = K.SCHUTZ

local function tempoMax(k: any): number
	local p = k.werte and k.werte.p
	local stiefel = if p then (p.boots or 0) else 0
	return 16.9 * (if k.werte then k.werte.spd else 1) * math.max(1.6, 1.3 + stiefel) * math.max(1, k.tempoF or 1) * SCHUTZ.luft + SCHUTZ.fest
end

-- So schnell kommt man auf Dauer voran (Rutschen gilt nur etwa die halbe Zeit, dazu ein Zehntel Luft). Damit füllt sich der Weg-Vorrat;
-- wie viel er höchstens fasst, bestimmt weiter tempoMax. Vorher füllte er sich mit dem Höchsttempo: 39 statt 22 Studs je Sekunde fielen nie auf.
local function tempoSchnitt(k: any): number
	local p = k.werte and k.werte.p
	local stiefel = if p then (p.boots or 0) else 0
	return 16.9 * (if k.werte then k.werte.spd else 1) * math.max(1.46, 1.3 + stiefel) * math.max(1, k.tempoF or 1) * 1.1 + 2
end

-- Wo eine Figur in den letzten 0,7 s war: Der Schütze sieht sie wegen der Leitung etwas später als der Server.
local SPUR_SEK = 0.7
local function spurMerken(k: any)
	local jetzt = os.clock()
	local s = k.spur
	if not s or k.spurFigur ~= k.figur then
		s = {}
		k.spur, k.spurFigur = s, k.figur
	end
	if #s > 0 and jetzt - s[#s].t < 0.06 then return end
	table.insert(s, { t = jetzt, p = k.wurzel.Position })
	while s[2] and jetzt - s[2].t > SPUR_SEK do table.remove(s, 1) end
end
-- Lag dieser Punkt wirklich an der Figur (jetzt oder eben noch)? hoch = Höhe über der Figurmitte. Ohne diese Prüfung ließ sich ein Punkt
-- über einer Mauer melden und so jemand dahinter treffen.
-- mindest: So hoch über der Figurmitte muss der Punkt liegen – an derselben Stelle der Spur (Kopf). Mit der Höhe von jetzt verglichen, zählten
-- Kopftreffer auf Springende oft nur als Körper: Bis der Schuss ankommt, sind sie 2 bis 3 Studs höher.
local function amZiel(ziel: any, pos: Vector3, hoch: number, weit: number, mindest: number?): boolean
	local plus = Vector3.new(0, hoch, 0)
	local unten = if mindest then mindest - hoch else -1e9
	local b: Vector3 = ziel.wurzel.Position + plus
	if (pos - b).Magnitude <= weit and pos.Y >= b.Y + unten then return true end
	local s = ziel.spur
	if not s or ziel.spurFigur ~= ziel.figur then return false end
	for i = #s, 1, -1 do
		local a: Vector3 = s[i].p + plus
		local ab = b - a
		local l = ab:Dot(ab)
		local t = if l > 1e-6 then math.clamp((pos - a):Dot(ab) / l, 0, 1) else 0
		local q = a + ab * t
		if (q - pos).Magnitude <= weit and pos.Y >= q.Y + unten then return true end
		b = a
	end
	return false
end

-- Stand hier eben noch jemand, dessen Figur jetzt weg ist? Fällt das Ziel, während die Rakete zu ihm fliegt, kommt die Meldung ohne Ziel an.
local function ebenGefallen(pos: Vector3): boolean
	local jetzt = os.clock()
	for _, g in gefallen do
		if jetzt - g.t <= SPUR_SEK and amZiel(g, pos, 0, SCHUTZ.ort * g.groesse) then return true end
	end
	return false
end

-- Die Stelle der Spur, die dem gemeldeten Punkt am nächsten liegt: Dort stand die Figur, als der Schütze sie traf. Von dort wird die freie
-- Sicht geprüft – bis der Schuss beim Server ankommt, ist sie oft schon 3 bis 5 Studs weiter hinter einer Deckung.
local function stelleVon(ziel: any, pos: Vector3): Vector3
	local b: Vector3 = ziel.wurzel.Position
	local best, nah = b, (pos - b).Magnitude
	local s = ziel.spur
	if not s or ziel.spurFigur ~= ziel.figur then return best end
	for i = #s, 1, -1 do
		local a: Vector3 = s[i].p
		local ab = b - a
		local l = ab:Dot(ab)
		local q = a + ab * (if l > 1e-6 then math.clamp((pos - a):Dot(ab) / l, 0, 1) else 0)
		if (q - pos).Magnitude < nah then best, nah = q, (q - pos).Magnitude end
		b = a
	end
	return best
end

local function winkel(a: Vector3, b: Vector3): number
	return math.acos(math.clamp(a.Unit:Dot(b.Unit), -1, 1))
end

-- In einer Mauer der Karte, im Kern oder in einem Bauwerk (die kennt der Kartenplan nicht)
local function imFesten(pos: Vector3): boolean
	return Karten.imMauerwerk(pos) or (K.inBauwerk(pos))
end
-- Startpunkt, an dem auch kein Kern oder Bauwerk steht
local function freierStart(): Vector3
	local p = Karten.startpunkt()
	for _ = 1, 20 do
		if not imFesten(p) then break end
		p = Karten.startpunkt()
	end
	return p
end
-- Der Server setzt eine Figur an eine andere Stelle: Von dort rechnet der Schummel-Schutz weiter
function K.versetzen(k: any, ort: Vector3)
	k.wurzel.CFrame = CFrame.new(ort) * k.wurzel.CFrame.Rotation
	k.wurzel.AssemblyLinearVelocity = Vector3.zero
	k.pruefPos, k.gutPos, k.gutKarte, k.wegSeit = ort, ort, Karten.ordner, os.clock()
	if k.flugBoden then k.flugBoden, k.flugSeit, k.flugFehl, k.flugLetzte = ort, nil, 0, ort end -- auch der Flug-Schutz rechnet ab hier (in ein anderes Stockwerk)
end

-- Sprung durch eine Wand? Der Weg-Vorrat reicht für 2,5 s stockende Leitung, also für rund 100 Studs am Stück: So sprang man bis 80 Studs weit zum Gegner
-- hinter der Mauer, schoss und war wieder weg. Darum zählt auch der gerade Weg: Steht eine Mauer zwischen hier und einer Stelle der letzten 0,7 s, darf sie
-- nicht weiter weg sein, als die Figur seither laufen konnte (dazu 0,35 s Stocken: zusammen rund 14 bis 19 Studs). Gemessen wird 2,5 Studs über der
-- niedrigeren Mitte: Was dort nicht hinaufreicht, darüber kann man springen.
local function durchWand(k: any): boolean
	if k.spurFigur ~= k.figur then return false end
	local jetzt, max = os.clock(), tempoMax(k)
	local seit = math.max(k.stossBis or 0, k.wegSeit or 0) -- davor hat ihn der Server versetzt oder ein Gegner weggestoßen
	local pos: Vector3 = k.wurzel.Position
	for _, s in k.spur do
		local alt: Vector3 = s.p
		if s.t > seit and Vector3.new(pos.X - alt.X, 0, pos.Z - alt.Z).Magnitude > max * (jetzt - s.t + 0.35) then
			local hoch = math.min(pos.Y, alt.Y) + 2.5
			if mauerAuf(Vector3.new(alt.X, hoch, alt.Z), Vector3.new(pos.X, hoch, pos.Z)) then return true end
		end
	end
	return false
end

local function bewegungPruefen(k: any)
	if not SCHUTZ.an then return end
	local jetzt = os.clock()
	local pos: Vector3 = k.wurzel.Position
	local max = tempoMax(k)
	if k.pruefFigur ~= k.figur or jetzt - (k.pruefZeit or jetzt) > 1 then
		-- neue Figur (Start, Wiedereinstieg): von vorn rechnen. Ebenso, wenn die Prüfung länger als 1 s geruht hat (Klassik: Pause
		-- zwischen zwei Runden – der Sieger läuft mit derselben Figur weiter und wurde sonst beim Rundenstart zurückgestellt).
		local dieselbe = k.pruefFigur == k.figur
		k.pruefFigur, k.pruefPos, k.pruefZeit, k.wegGut, k.wegSeit = k.figur, pos, jetzt, max, jetzt
		if dieselbe or not k.startOrt or jetzt - k.startZeit > 1 then
			if not k.gutPos or not imFesten(pos) then k.gutPos, k.gutKarte = pos, Karten.ordner end
			return
		end
		-- Frisch aufgestellt: Schon die erste Meldung zählt ab dem Startpunkt des Servers (sonst durfte sie auch mitten in einer Wand liegen)
		-- (startKarte: Wechselt die Karte noch vor der ersten Meldung, gehört der Startpunkt zur alten – sonst gälte er auf der neuen als „in der Wand“)
		k.pruefPos, k.pruefZeit, k.gutPos, k.gutKarte = k.startOrt, k.startZeit, k.startOrt, k.startKarte
	end
	local dt = math.clamp(jetzt - k.pruefZeit, 0, 1)
	local alt: Vector3 = k.pruefPos
	k.pruefPos, k.pruefZeit = pos, jetzt
	local weg = Vector3.new(pos.X - alt.X, 0, pos.Z - alt.Z).Magnitude
	-- gerade weggestoßen (Rückstoß-Fähigkeit eines Gegners). Eigener Schub (Sprungdüse, k.schub): Nur so weit, wie sie wirklich trägt – sonst sprang man mit ihr quer über das Feld
	local sb = k.schub
	if jetzt < (k.stossBis or 0) and not (sb and jetzt < sb.bis and Vector3.new(pos.X - sb.von.X, 0, pos.Z - sb.von.Z).Magnitude > sb.weit) then
		-- der eigene Schub zählt nur einmal: Mehrmals hin und her springen geht damit nicht
		if sb and jetzt < sb.bis then
			local frei = math.min(weg, sb.rest)
			sb.rest -= frei
			weg -= frei
		else
			weg = 0
		end
	end
	k.wegGut = math.min(max * SCHUTZ.nachholen, k.wegGut + tempoSchnitt(k) * dt) - weg
	local inWand = Karten.imMauerwerk(pos)
	-- Mehrere Ebenen: In ein anderes Stockwerk führt nur eine Treppe (oder der Sprung von der Galerie). Sonst ging es durch die Decke
	if not inWand and ZmWege.an and jetzt >= (k.stossBis or 0) and not ZmWege.wechselGeht(alt, pos, max * (dt + 0.35) + 4) then inWand = true end
	if not inWand and RkWege.an and jetzt >= (k.stossBis or 0) and not RkWege.wechselGeht(alt, pos, max * (dt + 0.35) + 4) then inWand = true end
	if inWand and k.gutKarte ~= Karten.ordner then
		-- Die Karte ist gerade eine andere geworden, die letzte gute Stelle gehört zur alten. Dafür kann niemand etwas: 3 s Zeit, dann geht es an einen freien Startpunkt.
		if k.wandKarte ~= Karten.ordner then k.wandKarte, k.wandBis = Karten.ordner, jetzt + 3 end
		if jetzt < k.wandBis then
			k.wegGut = math.max(0, k.wegGut)
			return
		end
	end
	if not inWand then
		local daneben: Vector3? = nil
		inWand, daneben = K.inBauwerk(pos)
		if daneben then
			-- Das Bauwerk entstand eben erst dort, wo er stand (oder sein Rechner weiß noch nicht, dass er schon daneben steht): kein Verstoß, nur heraus
			k.wegGut = math.max(0, k.wegGut)
			K.versetzen(k, daneben)
			return
		end
	end
	if inWand then
		-- in einer Wand: zurück an die letzte freie Stelle
		SCHUTZ.zaehler.mauer += 1
		SCHUTZ.zaehler.zurueck += 1
		k.wegGut = math.max(0, k.wegGut) -- der Weg ist zurückgenommen: Er zählt nicht noch einmal als „zu schnell“
		k.schussSperre = jetzt + SCHUTZ.sperre
		K.versetzen(k, if imFesten(k.gutPos) then freierStart() else k.gutPos)
		return
	end
	if k.wegGut >= 0 and not durchWand(k) then
		-- Solange er gesperrt ist, gilt keine neue Stelle: Sonst führte das Zurückstellen neben den Gegner
		if jetzt >= (k.schussSperre or 0) then k.gutPos, k.gutKarte = pos, Karten.ordner end
		return
	end
	-- Weiter gekommen, als die Figur laufen kann
	local sprung = weg > max * SCHUTZ.nachholen + 20
	-- Der Weg-Vorrat reicht noch, nur durchWand schlägt an: So sieht es auch aus, wenn jemand um eine Ecke läuft und seine Leitung eine Sekunde steht.
	-- Schießen darf er danach genauso lange nicht, zum Zurückstellen zählt es aber nur halb.
	local nurWand = k.wegGut >= 0
	k.wegGut, k.wegSeit = 0, jetzt -- wegSeit: Derselbe Sprung zählt nur einmal
	k.schussSperre = jetzt + SCHUTZ.sperre
	if jetzt - (k.verstossZeit or -100) > 10 then k.verstoesse = 0 end
	k.verstossZeit = jetzt
	k.verstoesse = (k.verstoesse or 0) + (if nurWand then 0.5 else 1)
	SCHUTZ.zaehler.tempo += 1
	if sprung or k.verstoesse >= 3 then
		k.verstoesse = 0
		SCHUTZ.zaehler.zurueck += 1
		local ziel: Vector3 = k.gutPos
		k.wurzel.CFrame = CFrame.new(ziel) * k.wurzel.CFrame.Rotation
		k.wurzel.AssemblyLinearVelocity = Vector3.zero
		k.pruefPos = ziel
	end
end

-- Steht die Figur auf etwas (Boden, Kiste, Mauer, anderer Roboter)? An einer Kante hängt die Mitte schon in der Luft: Dann eine Platte nach unten
-- schieben, so groß wie der Kern der Figur und genauso gedreht, mit 0,3 Studs Rand. Bis R-3.1 waren es vier Strahlen an den Ecken. Die gingen am Ende
-- einer schmalen Sperre und am Rand eines Fasses daneben: Wer dort stand, „flog“ nach 6,5 s, wurde zurückgestellt und konnte 1 s nicht schießen.
-- (Andere Roboter trifft der Strahl nur an Rumpf und Kopf, die selbst nirgends anstoßen – darum zählt hier jedes Teil, nicht nur feste.)
local bodenStrahl = RaycastParams.new()
bodenStrahl.FilterType = Enum.RaycastFilterType.Exclude
local function aufBoden(k: any): boolean
	local w: BasePart = k.wurzel
	local effekte = workspace:FindFirstChild("Effekte")
	bodenStrahl.FilterDescendantsInstances = if effekte then { k.figur, effekte } else { k.figur }
	local runter = Vector3.new(0, -(w.Size.Y / 2 + k.hum.HipHeight + 1.8), 0)
	local unten = workspace:Raycast(w.Position, runter, bodenStrahl)
	k.bodenAbstand = if unten then w.Position.Y - unten.Position.Y else nil -- wer duckt, liegt tiefer (Lernen.luau)
	if unten then return true end
	local blick = w.CFrame.LookVector
	local platte = CFrame.new(w.Position) * CFrame.Angles(0, math.atan2(-blick.X, -blick.Z), 0) -- nur waagerecht gedreht: Wer sich kippt, reicht damit nicht tiefer
	return workspace:Blockcast(platte, Vector3.new(w.Size.X + 0.6, 0.2, w.Size.Z + 0.6), runter, bodenStrahl) ~= nil
end

-- Fliegen und Schweben: Ohne Boden unter sich darf eine Figur nur so hoch und so lange in der Luft sein, wie ihre Sprünge es hergeben, danach
-- muss sie fallen. Erlaubt ist die Höhe über dem letzten Boden: Sprunghöhe mal Sprünge plus 3 Studs, und wenn alle Sprünge vorbei sind
-- (plus 0,5 s Luft), davon abgezogen der freie Fall. Steht die Figur für den Server ganz still in der Luft, stockt meist nur die Leitung:
-- Diese Zeit zählt nicht, höchstens 2,5 s. Erst zwei Verstöße hintereinander stellen sie zurück.
-- Dicht über dem Boden (nicht höher, als ihre Sprünge reichen) gilt statt der 0,5 s je Sprung 3 s: Wer ständig hüpft, berührt den Boden
-- jedes Mal nur für ein, zwei Bilder – bei schwankender Leitung sieht der Server manche Landung nicht.
local function flugPruefen(k: any)
	if not SCHUTZ.an or not k.hum then return end
	local jetzt = os.clock()
	local pos: Vector3 = k.wurzel.Position
	local dt = math.clamp(jetzt - (k.flugZeit or jetzt), 0, 1)
	local neu = k.flugFigur ~= k.figur or jetzt - (k.flugZeit or -100) > 1
	k.flugZeit = jetzt
	-- Steht er wieder, aber viel höher als zuletzt (doppelte Sprunghöhe plus 3 Studs), war das kein Sprung: So kam man senkrecht auf jeden Turm,
	-- wo in Zombies niemand herankommt. Bis dahin bleibt Luft für eine Kistentreppe, die bei stockender Leitung in einem Stück ankommt.
	-- (Mehrere Ebenen: gemessen über dem Boden des Raums, sonst wäre eine Treppe bei stockender Leitung ein Flug. In das falsche Stockwerk kommt dabei
	-- niemand: siehe ZmWege.wechselGeht in bewegungPruefen)
	local hoehe = pos.Y - (if k.flugBoden then k.flugBoden.Y else pos.Y)
	-- (nur nach oben: Wer von der Galerie in die Gießerei springt, hat plötzlich 18 Studs mehr unter sich und ist trotzdem nicht höher gestiegen)
	if ZmWege.an and k.flugBoden then hoehe -= math.max(0, ZmWege.bodenBei(pos) - ZmWege.bodenBei(k.flugBoden)) end
	if RkWege.an and k.flugBoden then hoehe -= math.max(0, RkWege.bodenBei(pos) - RkWege.bodenBei(k.flugBoden)) end
	local gestossen = jetzt < (k.stossBis or 0)
	local steht = neu or gestossen or aufBoden(k)
	local zuHoch = steht and not neu and not gestossen
		and hoehe > k.hum.JumpHeight * 2 * math.max(1, if k.werte then k.werte.spruenge or 1 else 1) + SCHUTZ.flugHoch
	if steht and not zuHoch then
		k.flugFigur, k.flugBoden, k.flugSeit, k.flugStill, k.flugFehl, k.flugLetzte = k.figur, pos, nil, 0, 0, pos
		return
	end
	if not k.flugSeit then k.flugSeit = jetzt - dt end
	if (pos - k.flugLetzte).Magnitude < 0.01 and k.flugStill < SCHUTZ.nachholen then
		k.flugStill += dt
		k.flugSeit += dt
	end
	k.flugLetzte = pos
	local g = workspace.Gravity
	local spruenge = math.max(1, if k.werte then k.werte.spruenge or 1 else 1)
	local ab = math.sqrt(2 * g * k.hum.JumpHeight) -- Absprung-Tempo
	local stand = k.wurzel.Size.Y / 2 + k.hum.HipHeight
	local tief = workspace:Raycast(pos, Vector3.new(0, -(stand + k.hum.JumpHeight * spruenge + 1.5), 0), bodenStrahl) ~= nil
	local fall = math.max(0, jetzt - k.flugSeit - spruenge * 2 * ab / g - (if tief then 3 * spruenge else SCHUTZ.flugLuft))
	local erlaubt = k.hum.JumpHeight * spruenge + SCHUTZ.flugHoch - g / 2 * fall * fall
	if not zuHoch and hoehe <= erlaubt then
		k.flugFehl = 0
		return
	end
	k.flugFehl += 1
	if k.flugFehl < 2 then return end
	SCHUTZ.zaehler.flug += 1
	k.schussSperre = jetzt + SCHUTZ.sperre
	local ziel: Vector3 = k.flugBoden
	if imFesten(ziel) then ziel = if k.gutPos and not imFesten(k.gutPos) then k.gutPos else freierStart() end -- auch in einem Haus ist „Boden“
	k.wurzel.CFrame = CFrame.new(ziel) * k.wurzel.CFrame.Rotation
	k.wurzel.AssemblyLinearVelocity = Vector3.zero
	k.pruefPos, k.gutPos, k.flugBoden, k.flugSeit, k.flugStill, k.flugFehl, k.flugLetzte = ziel, ziel, ziel, nil, 0, 0, ziel
	k.wegSeit = jetzt -- vom Server versetzt: Sonst zählte dieselbe Rückstellung gleich noch einmal als zu schnell
end

-- Untätig? Bewegen (3 Studs) oder Umsehen (3°) stellt die Zeit auf 0; Schüsse und Knöpfe melden sich über K.aktiv.
local function stillPruefen(k: any)
	local jetzt = os.clock()
	local dt = math.clamp(jetzt - (k.stillZeit or jetzt), 0, 0.5)
	k.stillZeit = jetzt
	k.stillSek = (k.stillSek or 0) + dt
	local pos: Vector3, blick: Vector3 = k.wurzel.Position, k.wurzel.CFrame.LookVector
	if k.stillFigur ~= k.figur then
		-- neue Figur: neuer Ort und neue Richtung kommen vom Server, das ist noch keine Bewegung
		k.stillFigur, k.stillPos, k.stillBlick, k.stillAb = k.figur, pos, blick, jetzt + 1
	elseif jetzt < k.stillAb then
		k.stillPos, k.stillBlick = pos, blick
	elseif (pos - k.stillPos).Magnitude > 3 or blick:Dot(k.stillBlick) < 0.9986 then
		k.stillPos, k.stillBlick, k.stillSek = pos, blick, 0
	end
end

-- wi: die Waffe, mit der er schoss. Gibt es die nächste (Gun Game, Einkauf), sind bei langsamer Leitung noch Schüsse der alten unterwegs: Sie gelten nicht
-- mehr. Sonst zählten sie mit den Werten der neuen und nähmen ihr eine Kugel, die der Spieler auf seinem Bildschirm noch hat.
local function schussVomSpieler(sp: Player, treffer: any, wi: any)
	local k = vonSpieler[sp]
	if not k or not k.lebt or not K.laeuft or os.steht() or not k.wurzel or type(treffer) ~= "table" then return end
	local jetzt = os.clock()
	if type(wi) == "number" and wi ~= k.wi and jetzt - (k.waffeSeit or 0) < 1 then return end
	k.stillSek = 0
	if not magazin(k, SCHUTZ.eimer) then return end
	if jetzt < (k.stunBis or 0) then return end
	if jetzt < (k.schussSperre or 0) then return end -- Schummel-Schutz: Figur war eben schneller, als sie laufen kann
	-- Adrenalin: Der Spieler hört vom Ende etwas später – 0,5 s lang gilt der schnelle Takt noch
	local schnell = if jetzt < (k.adrenBis or 0) + 0.5 and k.werte.p and k.werte.p.adren > 0 then 1.3 else 1
	local faellig = math.max(k.letzterSchuss + 1 / (k.werte.rate * schnell), jetzt, k.ladenEnde or 0) -- nie in die Vergangenheit: sonst sammelte eine Pause Schüsse an
	if faellig > jetzt + SCHUTZ.eimer + 0.001 then
		SCHUTZ.zaehler.takt += 1
		return
	end
	-- Kann die Figur überhaupt hier sein? Die laufende Prüfung kommt nur alle 0,12 s: Dazwischen sprang man zum Gegner, schoss und war wieder weg.
	-- Erst nach Takt und Magazin, so kostet ein Hagel von Meldungen nichts. Der Weg-Vorrat rechnet nach der Uhr, öfter nachsehen verbraucht ihn nicht.
	if k.imFlug then return end
	bewegungPruefen(k)
	if jetzt < (k.schussSperre or 0) then return end
	if not k.werte.endlos then k.ammo -= 1 end
	k.letzterSchuss = faellig
	k.imSchuss = true
	schutzWeg(k)
	local nr, mal = salve(k)
	-- Auge wie im Kameraskript von Roblox (hängt an der Größe der Figur). Vorher lag es 0,35 Studs tiefer: Schüsse knapp über eine Deckung
	-- trafen auf dem Bildschirm, aber für den Server die Kante. Ist die Bahn von dort versperrt, zählt auch die vom tieferen Auge (geduckt).
	local von = augeBei(k, 1.5 + (k.wurzel.Size.Y - 2) / 2)
	local tiefer = augeBei(k, 1.45)
	local hocke = augeBei(k, 0.6 + (k.wurzel.Size.Y - 2) / 2) -- geduckt sitzt die Kamera 0,9 tiefer (Main.client): unter einem Schirm oder Vordach hindurch
	local start = k.wurzel.Position + Vector3.new(0, 0.6, 0) -- vorher merken: Die eigene Explosion kann den Schützen umwerfen
	local enden = {}
	local n = 0
	local wen: any = nil -- getroffener Gegner (Lernen.luau)
	-- Schummel-Schutz: Blickrichtung der Figur (waagerecht) und Kegel der Garbe
	local blick: Vector3 = k.wurzel.CFrame.LookVector
	blick = Vector3.new(blick.X, 0, blick.Z)
	local w0 = k.werte
	local kegel = math.max((if w0.sg then w0.spread * (w0.acc or 1) else (w0.inacc or 0)) * 2.6 * 2, w0.faecher or 0) + 0.15
	local erste: Vector3? = nil
	local blickFrei = jetzt - (k.blickFehlZeit or -100) >= SCHUTZ.blickFrist
	local blickFehl = false
	for _, t in treffer do
		n += 1
		if n > k.werte.count then break end
		if type(t) == "table" and typeof(t.pos) == "Vector3" then
			local pos: Vector3 = t.pos
			local weg = pos - von
			local gilt = weg.Magnitude <= k.werte.reichweite + 10
			if gilt and SCHUTZ.an and weg.Magnitude > 0.05 then
				local nah = math.atan2(SCHUTZ.versatz, weg.Magnitude)
				local flach = Vector3.new(weg.X, 0, weg.Z)
				if blick.Magnitude > 0.1 and flach.Magnitude > weg.Magnitude * 0.25 then
					if winkel(blick, flach) <= SCHUTZ.blick + nah then
						k.blickGut = math.min(20, (k.blickGut or 0) + 1)
					elseif (k.blickGut or 0) >= 5 then
						-- Ein einzelner Ausreißer geht durch: Nach einer blitzschnellen Drehung kennt der Server die neue
						-- Blickrichtung der Figur manchmal noch nicht. Erst der nächste solche Schuss binnen 2 s zählt nicht.
						blickFehl = true
						if not blickFrei then
							gilt = false
							SCHUTZ.zaehler.blick += 1
							k.verdacht = (k.verdacht or 0) + 1 -- wer auffällt, von dem lernen die Bots nicht (Lernen.luau)
						end
					end
				end
				if gilt and erste and winkel(erste, weg) > kegel + nah + math.atan2(SCHUTZ.versatz, erste.Magnitude) then
					gilt = false
					SCHUTZ.zaehler.garbe += 1
					k.verdacht = (k.verdacht or 0) + 1
				end
				if gilt and not erste then erste = weg end
			end
			if gilt then
				local frei, davor, vorn, ab = bahnPruefen(von, pos) -- ab: Von diesem Auge aus ist die Bahn frei
				if not frei then
					local frei2, davor2, vorn2, ab2 = bahnPruefen(tiefer, pos)
					if not frei2 then frei2, davor2, vorn2, ab2 = bahnPruefen(hocke, pos) end
					if frei2 then
						frei, davor, vorn, ab = true, davor2, vorn2, ab2
					elseif davor then
						pos = davor.Position
					end
				end
				table.insert(enden, pos)
				if frei then
					local ziel = if typeof(t.teil) == "Instance" then K.vonTeil(t.teil) else nil
					local figurDa = ziel ~= nil and ziel.wurzel ~= nil
					local sc = if ziel then (ziel.groesse or 1) else 1
					local da = figurDa and ziel.lebt and K.treffbar(k, ziel)
					local knall = vorn -- hier geht eine Rakete hoch
					if da then
						local stelle = if ziel.trefferWeit then Bosse.mitte(ziel, pos) else stelleVon(ziel, pos)
						-- Liegt der gemeldete Punkt frei, vom Ziel aus gesehen? (nicht in einer Wand, nicht auf ihrer anderen Seite)
						-- Nur vom Ziel aus geprüft: Steckt seine Mitte in einer Kiste oder Hülle, trifft der Strahl von dort dieses Teil nicht, der Rückweg aber immer –
						-- wer sich hineinstellt (Anstoßen abgeschaltet), wäre sonst zu sehen und unverwundbar. Ehrliche Mitten liegen vor jeder Wand.
						local offen = sicht(stelle, pos) or sicht(ziel.wurzel.Position, pos)
						if davor then
							-- Die Bahn endet kurz vor dem Punkt an einer Wand. Ein Kopf hinter der Deckung, die der Server knapp streift, ist ein ehrlicher Treffer:
							-- Der Schütze sieht dann Kopf oder Mitte (von sich aus oder dicht vor der Deckung), oder die Bahn schneidet nur eine Kante an.
							local kopfHoch = stelle + Vector3.new(0, 1.5 * sc, 0)
							da = sicht(stelle, vorn) or linieFrei(vorn, kopfHoch) or linieFrei(von, stelle) or linieFrei(von, kopfHoch) or linieFrei(tiefer, stelle)
							if not da and offen then
								local hinten = workspace:Raycast(pos, davor.Position - pos, Karten.strahlKarte())
								da = hinten ~= nil and (hinten.Position - davor.Position).Magnitude < SCHUTZ.kante
							end
						else
							da = offen
						end
						if da and offen then knall = pos end
					end
					if da and SCHUTZ.an and not (if ziel.trefferWeit then amZiel(ziel, pos, ziel.trefferHoch, ziel.trefferWeit) or Bosse.imFlug(ziel, pos) else amZiel(ziel, pos, 0, SCHUTZ.ort * sc)) then
						da = false
						SCHUTZ.zaehler.ort += 1
						k.verdacht = (k.verdacht or 0) + 1
					end
					if da then
						-- Der Spieler sagt nur, welches Teil er getroffen hat; der Server glaubt „Kopf“ nur, wenn der Treffpunkt auch wirklich am Kopf liegt
						wen = ziel
						if ziel.trefferWeit then ziel.trefferTeil = t.teil.Name end -- hat er Arme, die man abschießen kann? (Bosse.vorSchaden)
						local kopf = if ziel.trefferWeit then Bosse.kern(ziel, t.teil, pos) else (t.teil.Name == "Head" or t.teil.Name == "Visier") and (if SCHUTZ.an then amZiel(ziel, pos, 1.5 * sc, SCHUTZ.kopf * sc * (ziel.kopfMal or 1), 0.7 * sc) else pos.Y >= ziel.wurzel.Position.Y + 0.7 * sc)
						if k.werte.ex <= 0 then
							K.schaden(ziel, R.schaden(k.werte, weg.Magnitude, kopf, ziel.werte.kopf, ziel.werte.ruestung) * mal, k, kopf, pos, { fx = true, salve = nr })
						end
					else
						-- Kein Gegner, keine Wand: Eine Rakete geht nicht mitten in der Luft hoch, sie fliegt bis zur nächsten Wand (sonst ließe sie sich hinter
						-- jeder Ecke zünden). Trifft sie eine Figur, die hier nicht zählt (Mitspieler) oder eben erst gefallen ist, bleibt der Punkt.
						if not davor and weg.Magnitude > 0.05 and not (figurDa and amZiel(ziel, pos, 0, SCHUTZ.ort * sc)) and not ebenGefallen(pos) then
							local bahn = (pos - ab).Unit
							local weiter = workspace:Raycast(ab, bahn * w0.reichweite, Karten.strahlKarte())
							knall = if weiter then weiter.Position - bahn * VOR_WAND else ab + bahn * w0.reichweite
						else
							knall = vorn
						end
						ziel = nil
						if k.werte.ex <= 0 then
							local teil, wucht = if typeof(t.teil) == "Instance" then t.teil else nil, R.schaden(k.werte, weg.Magnitude, false, 1, 1) * mal
							if not K.zusatz("teil", k, teil, vorn, wucht) then K.beiTeil(k, teil, vorn, wucht, t, ab) end
						end
					end
					nachTreffer(k, ziel, knall, mal)
					if w0.ex > 0 then K.explosion(knall, w0.ex, w0.dmg, k, ziel) end
					if ziel then ziel.trefferTeil = nil end
				end
			end
		end
	end
	if blickFehl then k.blickFehlZeit = jetzt end
	for _, anderer in Players:GetPlayers() do
		if anderer ~= sp then Effekt:FireClient(anderer, "spur", { von = start, nach = enden, wi = k.wi, sil = k.werte.sil, sf = k.sf }) end
	end
	Lernen.schuss(k, von, enden, wen)
	schussAus(k)
end

K.salve = salve

-- ---------- Bots ----------
local function schwenk(v: Vector3, winkel: number): Vector3
	local c, s = math.cos(winkel), math.sin(winkel)
	return Vector3.new(v.X * c - v.Z * s, 0, v.X * s + v.Z * c)
end

-- Steht hier ein lebender Spieler (oder Mitspieler-Bot) in Schlagweite? (für Zombies: zuschlagen statt springen)
local function beimSpieler(ort: Vector3): boolean
	for _, f in K.liste do
		if f.lebt and not f.zombie and f.wurzel and (f.wurzel.Position - ort).Magnitude < 9 then return true end
	end
	return false
end
-- Laufrichtung mit Ausweichen: Ist der gerade Weg versperrt, die nächste freie Richtung nehmen; niedrige Hindernisse überspringen
-- weit: wie weit der Fühler nach vorn tastet (höchstens bis zum nächsten Wegpunkt – sonst trifft er die Wand dahinter)
local function steuern(k: any, wunsch: Vector3, weit: number?)
	local hum, wurzel = k.hum, k.wurzel
	wunsch = Vector3.new(wunsch.X, 0, wunsch.Z)
	if wunsch.Magnitude < 0.05 then
		hum:Move(Vector3.zero)
		if k.weise then k.weise.lauf = nil end
		return
	end
	local tast = math.clamp(weit or 5, 2, 5)
	wunsch = wunsch.Unit
	local p = Karten.strahlKarte()
	local unten = wurzel.Position + Vector3.new(0, -1.2, 0)
	local oben = wurzel.Position + Vector3.new(0, 3.6, 0)
	local dir = wunsch
	local entlang: ((Vector3, Vector3, number) -> Vector3)? = if ZmWege.an then ZmWege.entlang :: any elseif RkWege.an then RkWege.entlang :: any else nil
	for _, w in { 0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, 2.6, -2.6 } do
		local r = schwenk(wunsch, w * k.ki.seite)
		if not workspace:Raycast(unten, if entlang then entlang(wurzel.Position, r, tast) else r * tast, p) then
			dir = r
			break
		elseif w == 0 and not workspace:Raycast(oben, r * tast, p) and not k.zombie then
			hum.Jump = true
			dir = r
			break
		end
	end
	hum:Move(dir)
	if k.weise then k.weise.lauf = dir end
	if k.trefferWeit then return end -- ein Boss hüpft nicht auf der Stelle, er springt zum Ziel (Bosse.luau)
	-- Hängt die Figur fest? Dann springen und die Ausweichseite wechseln.
	local jetzt = os.clock()
	if not k.ki.letztePos or (wurzel.Position - k.ki.letztePos).Magnitude > 1.5 then
		k.ki.letztePos = wurzel.Position
		k.ki.festSeit = jetzt
	elseif jetzt - k.ki.festSeit > 1.2 then
		k.ki.festSeit = jetzt
		k.ki.seite = -k.ki.seite
		k.ki.wp = nil
		-- Ein Zombie, der beim Spieler steht und zuschlägt, steht auch still. Er springt dann nur, wenn wirklich etwas im Weg ist – sonst hüpft er ihm auf den Kopf (in Studio standen drei übereinander).
		if not k.zombie or not beimSpieler(wurzel.Position) or workspace:Raycast(unten, dir * 3, p) then hum.Jump = true end
	end
end

-- Richtung zum Ziel: geradeaus, wenn nichts im Weg steht, sonst entlang des Wegenetzes um die Hindernisse herum
K.steuern = steuern
local function wegZu(k: any, ziel: Vector3): Vector3
	local von = k.wurzel.Position
	if Karten.geradeFrei(von, ziel) then return ziel - von end
	local punkt, laenge = Karten.wegpunkt(Karten.feld(ziel, von), von, k.wurzel.Size.X / 2, true)
	local ki = k.ki
	if punkt then
		if ki then ki.wegAlt, ki.wegZeit = punkt, os.clock() end
		return punkt - von
	end
	-- Der Weg wird noch gerechnet (ein paar Takte): so lange weiter zum letzten Wegpunkt
	if laenge < 0 and ki and ki.wegAlt and os.clock() - ki.wegZeit < 1 and (ki.wegAlt - von).Magnitude > 1 then return ki.wegAlt - von end
	return ziel - von
end
K.wegZu = wegZu

-- Was ein Bot merkt: Er sieht 80° nach jeder Seite. Hinter sich merkt er nur, wer näher als 12 Studs ist, wer eben geschossen hat oder wer ihn gerade trifft.
-- Einen Schuss hört er 90 Studs weit (mit Schalldämpfer 25) und weiß dann 4 s lang ungefähr, wo er fiel.
K.SINNE = { blick = math.cos(math.rad(80)), nah = 12, hoeren = 90, leise = 25, merken = 4 }
local function hoerweite(z: any): number
	return if z.werte.sil then K.SINNE.leise else K.SINNE.hoeren
end
local function bemerkt(k: any, z: any, d: number): boolean
	local jetzt = os.clock()
	if d < K.SINNE.nah or k.ki.ziel == z or (k.helfer and jetzt - (k.helfer[z] or -9) < 2) then return true end
	if jetzt - (z.knallZeit or -9) < 0.8 and d < hoerweite(z) then return true end
	local b, v = k.wurzel.CFrame.LookVector, z.wurzel.Position - k.wurzel.Position
	return v.X * b.X + v.Z * b.Z >= K.SINNE.blick * math.sqrt((v.X * v.X + v.Z * v.Z) * (b.X * b.X + b.Z * b.Z))
end

-- Sieht der Bot diesen Gegner? Ist es ein Mensch, sieht der auch ihn: Lernen.luau spart sich damit eigene Strahlen
local function siehtIhn(k: any, z: any): boolean
	local frei = sicht(auge(k), auge(z))
	if z.spieler then Lernen.gesehen(k, z, frei) end
	return frei
end

-- Der nächste Gegner. Mit Sicht gilt das bisherige Ziel als ein Viertel näher: Stehen zwei etwa gleich weit weg, spränge das Ziel sonst
-- hin und her, und jeder Wechsel kostet den Bot seine Reaktionszeit – er schoss dann kaum. Nur in Schussweite: Sonst liefe er einem
-- Fliehenden hinterher und ließe den in Ruhe, der vor ihm steht
local function naechsterFeind(k: any, mitSicht: boolean)
	local best, bd, bw = nil, 1e9, 1e9
	local bisher = if mitSicht and k.ki then k.ki.ziel else nil
	local treu = if k.weise then math.clamp(0.62 + k.weise.s.zielwechsel * 0.022, 0.6, 0.95) else 0.75 -- mancher wechselt gern das Ziel
	for _, z in K.liste do
		if z.lebt and z.wurzel and K.feind(k, z) then
			local d = (z.wurzel.Position - k.wurzel.Position).Magnitude
			local wert = if z == bisher and d <= k.werte.reichweite then d * treu else d
			if wert < bw and (not mitSicht or (d < K.sichtWeit and bemerkt(k, z, d) and siehtIhn(k, z))) then
				best, bd, bw = z, d, wert
			end
		end
	end
	return best, bd
end

-- Ein erreichbarer Punkt höchstens „streu“ Studs neben dieser Stelle
local function daneben(ort: Vector3, streu: number): Vector3?
	for _ = 1, 4 do
		local w, r = math.random() * 2 * math.pi, streu * math.sqrt(math.random())
		local e = Karten.endpunkt(Vector3.new(ort.X + math.cos(w) * r, 0, ort.Z + math.sin(w) * r))
		if e and Karten.erreichbar(e.X, e.Z) then return Vector3.new(e.X, ort.Y, e.Z) end
	end
	return nil
end
-- Wohin geht ein Bot, der niemanden sieht? Dem nächsten Knall nach (ungefähr), sonst grob in die Richtung des nächsten Gegners oder irgendwohin,
-- am liebsten dorthin, wo Menschen laufen.
-- Den genauen Ort eines Gegners, den er nicht sieht, kennt er nie.
local function gehoert(k: any): (any, number) -- wer hat eben hörbar geschossen, und wie weit weg war das?
	local jetzt = os.clock()
	local best, bd = nil, 1e9
	for _, z in K.liste do
		if z.lebt and z.knallOrt and jetzt - z.knallZeit < K.SINNE.merken and K.feind(k, z) then
			local d = (z.knallOrt - k.wurzel.Position).Magnitude
			if d < bd and d < hoerweite(z) then best, bd = z, d end
		end
	end
	return best, bd
end
-- Am Laufziel, von oben gesehen (steht er höher als sein Ziel, träte er sonst auf der Stelle, bis die Zeit um ist)
local function angekommen(k: any, ort: Vector3): boolean
	local p: Vector3 = k.wurzel.Position
	return (ort.X - p.X) ^ 2 + (ort.Z - p.Z) ^ 2 < 25
end
local function suchen(k: any): Vector3
	local w = if K.modus ~= "rk" then k.weise else nil -- (Raketenkrieg: Wege wie ohne Stil)
	if w and w.danach then return Weise.aufbruch(k, w.danach) end -- nach einem Bogen weiter zum eigentlichen Ziel
	local wer, bd = gehoert(k)
	if wer and w and math.random() > 0.75 + w.s.drang * 0.5 then wer = nil end -- nicht jeder läuft jedem Knall nach
	local ort = if wer then daneben(wer.knallOrt, 6 + bd * 0.15) else nil
	if not ort and math.random() < 0.4 then
		local f, d = naechsterFeind(k, false)
		if f then ort = daneben(f.wurzel.Position, math.max(20, d * 0.4)) end
	end
	if w then return Weise.aufbruch(k, ort or Weise.wegpunkt(k) or Karten.startpunkt()) end
	return ort or Karten.startpunkt()
end

-- Nächste Stelle, an der ihn dieser Gegner nicht sieht: zwölf Richtungen, 5, 9, 14 und 20 Studs weit, geradeaus erreichbar. Er sucht zuerst vom Gegner
-- weg und dann immer weiter zur Seite: Von gleich weiten ist die erste gute auch die beste. Alle 0,4 s und nur beim Nachladen oder mit wenig Leben.
local DECKUNG_WEIT = { 5, 9, 14, 20 }
local DECKUNG_WINKEL = { 0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6 } -- mal 30°
local DECKUNG_JE = 12 -- so viele Sichtlinien je Denkschritt, beim nächsten sucht er dort weiter (ki.deckNr): sonst rechnete der Server in einem Bild bis zu 48
local function deckung(k: any, ziel: any): Vector3?
	local hier, a = k.wurzel.Position, auge(ziel)
	local weg = Vector3.new(hier.X - a.X, 0, hier.Z - a.Z)
	weg = if weg.Magnitude > 0.1 then weg.Unit else Vector3.xAxis
	local ab, zahl = k.ki.deckNr or 1, 0
	k.ki.deckNr = nil
	for nr = ab, #DECKUNG_WEIT * #DECKUNG_WINKEL do
		local ort = hier + schwenk(weg, DECKUNG_WINKEL[(nr - 1) % #DECKUNG_WINKEL + 1] * math.pi / 6) * DECKUNG_WEIT[(nr - 1) // #DECKUNG_WINKEL + 1]
		if Karten.geradeFrei(hier, ort) then
			if zahl >= DECKUNG_JE then
				k.ki.deckNr = nr
				return nil
			end
			zahl += 1
			if not sicht(a, ort + Vector3.new(0, 1.45, 0)) then return ort end
		end
	end
	return nil
end
-- Gangart wie beim Spieler: 1 = laufen, 1,3 = rennen, 1,6 = rutschen. weit = so nah ist die Stelle, an der er stehen bleiben will: Dann bremst er vorher ab.
-- Ohne das lief er in einem Denkschritt (0,12 s) bis zu 3 Studs weit, also über eine nahe Deckung hinaus, zurück und wieder darüber
local function gang(k: any, mal: number, weit: number?)
	local v = 16.9 * k.werte.spd * (k.tempoF or 1) * mal
	if weit then v = math.min(v, math.max(3, weit / 0.12)) end
	if math.abs(k.hum.WalkSpeed - v) > 0.05 then k.hum.WalkSpeed = v end
end

-- Hocken wie beim Spieler (Main.client.luau: Hüfthöhe 0,5 statt 1): Die Figur sinkt ab und ist ein kleineres Ziel. Regung.luau zeigt es von selbst
local function ducken(k: any, an: boolean)
	if (k.ki.duckt == true) == an then return end
	k.ki.duckt = an
	k.hum.HipHeight = (if an then 0.5 else 1) * (k.groesse or 1)
end

local function botSchuss(k: any, ziel: any, abstand: number)
	local st = K.botWerte(k, ziel)
	local weise = if ziel.hum then k.weise else nil -- auf Bauwerke schießen alle gleich
	if weise then st = Weise.werte(k, st) end
	local jetzt = os.clock()
	if not magazin(k) then
		if k.ladenBis == 0 then K.nachladen(k) end
		return
	end
	local kurz = 1 / (k.werte.rate * feuerF(k)) -- schneller schießt die Waffe nie
	local lang = kurz * (1 + st.cool * 0.5)
	local takt = if weise and weise.taktWaffe == k.wi then math.max(kurz, weise.takt) else lang -- (eben die Waffe gewechselt: Der alte Feuerstoß gilt nicht mehr)
	if jetzt - k.letzterSchuss < takt then return end
	if abstand > k.werte.reichweite then return end
	if not k.werte.endlos then k.ammo -= 1 end
	if weise then weise.takt, weise.taktWaffe = Weise.takt(k, kurz, lang, jetzt - k.letzterSchuss > math.max(1.5, weise.takt + 0.5) or weise.taktWaffe ~= k.wi), k.wi end
	-- Takt mit Aufholen: Bots denken nur alle ~0,13 s, der Abstand darf nicht jedes Mal aufgerundet werden
	k.letzterSchuss = if jetzt - k.letzterSchuss < takt * 2 then k.letzterSchuss + takt else jetzt
	k.imSchuss = true
	schutzWeg(k)
	local nr, mal = salve(k)
	local w0 = k.werte
	local faecher = k.werte.faecher
	local von = auge(k)
	local enden = {}
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.FilterDescendantsInstances = { k.figur, workspace:FindFirstChild("Effekte") :: Instance }
	local start = k.wurzel.Position + Vector3.new(0, 0.6, 0)
	local wen: any = nil
	for i = 1, k.werte.count do
		-- Stirbt das Ziel (oder der Schütze durch die eigene Explosion) mitten in der Salve, ist Schluss
		if not ziel.lebt or not ziel.wurzel or not k.lebt then break end
		local mitte = ziel.wurzel.Position + Vector3.new(0, 0.3, 0)
		-- Schaut hinter einer Kiste nur der Kopf heraus, geht jeder zweite Schuss dorthin (sonst zielte er immer auf den verdeckten Rumpf und traf nur die Kiste)
		if ziel.hum and math.random() < 0.5 and not sicht(von, mitte) then mitte = auge(ziel) end
		if ziel.hum and Regelwerk.wert("nurKopf") then mitte = auge(ziel) end -- nur Kopftreffer zählen: Auch Bots zielen dann dorthin
		-- Die Kugel ist sofort da, Vorhalten ginge vorbei. Wie ein Mensch hinkt er dem Ziel ein wenig hinterher, je langsamer er reagiert, desto mehr.
		local zielpunkt = mitte - ziel.wurzel.AssemblyLinearVelocity * (0.2 * st.react)
		-- Die ersten 0,8 s eines Kampfes zielt er ungenauer: am Anfang 1,9-facher Fehler, dann immer weniger
		local hand = st.err * 0.55 * (1 + (st.anfang or 0.9) * math.clamp(1 - (jetzt - k.ki.gesehen - st.react) / 0.8, 0, 1))
		local waffe = if k.werte.sg then k.werte.spread else k.werte.inacc
		local fehler = if weise then waffe else hand + waffe
		if weise then hand = math.sqrt(hand * hand + 2 * hand * waffe) end -- Hand und Waffe streuen unabhängig: So sind beide zusammen so weit daneben wie hand + waffe
		-- Blitz: Dort reicht ein Treffer, der kleinere Schaden schwacher Bots zählt also nicht. Dafür zielen sie im selben Maß ungenauer.
		if K.modus == "bz" then fehler, hand = fehler / st.dm, hand / st.dm end
		local r = (zielpunkt - von).Unit
		if weise then
			-- Seine Hand wandert um das Ziel (Spielweise.luau): im Schnitt so weit daneben wie ein Bot ohne Stil, aber nicht bei jeder Kugel woandershin
			local quer, hoch = Weise.hand(k)
			r += Vector3.new(-r.Z, 0, r.X) * (quer * hand) + Vector3.new(0, hoch * hand * 0.5, 0)
		end
		r = (r + Vector3.new((math.random() - 0.5) * 2 * fehler, (math.random() - 0.5) * fehler, (math.random() - 0.5) * 2 * fehler)).Unit
		if faecher > 0 then
			-- Klassik: mehrere Kugeln fliegen als Fächer nebeneinander
			local w = ((i - 1) / (k.werte.count - 1) - 0.5) * faecher
			local c, sn = math.cos(w), math.sin(w)
			r = Vector3.new(r.X * c - r.Z * sn, r.Y, r.X * sn + r.Z * c)
		end
		local hit = workspace:Raycast(von, r * k.werte.reichweite, p)
		local ende = if hit then hit.Position else von + r * k.werte.reichweite
		table.insert(enden, ende)
		if hit then
			local z = K.vonTeil(hit.Instance)
			if z and not K.feind(k, z) then z = nil end
			wen = z or wen
			if z and k.werte.ex <= 0 then
				local kopf = hit.Instance.Name == "Head" or hit.Instance.Name == "Visier"
				K.schaden(z, R.schaden(k.werte, (ende - von).Magnitude, kopf, z.werte.kopf, z.werte.ruestung) * st.dm * mal, k, kopf, ende, { fx = true, salve = nr })
			end
			if not z and k.werte.ex <= 0 then
				local wucht = R.schaden(k.werte, (ende - von).Magnitude, false, 1, 1) * st.dm * mal
				if not K.zusatz("teil", k, hit.Instance, ende, wucht) then K.beiTeil(k, hit.Instance, ende, wucht, nil) end
			end
			-- Es knallt dicht vor der Wand, nicht genau auf ihr: Sonst traf jede zweite Bot-Rakete auch, wer sicher dahinter stand (siehe bahnPruefen)
			local knall = ende - r * VOR_WAND
			nachTreffer(k, z, knall, mal * st.dm)
			if w0.ex > 0 then K.explosion(knall, w0.ex, w0.dmg * st.dm, k, z) end
		end
	end
	Effekt:FireAllClients("spur", { von = start, nach = enden, wi = k.wi, sf = k.sf })
	Lernen.schuss(k, von, enden, wen) -- misst Bots nur in den Prüfungen (Lernen.messen)
	schussAus(k)
end

-- Bot dreht sich weich: eine Ausrichtungs-Kraft (AlignOrientation) statt den Körper bei jedem Denkschritt ruckartig zu versetzen
local function drehen(k: any, richtung: Vector3, weich: boolean?)
	local a = k.ausricht
	if a and a.Parent then
		a.CFrame = CFrame.lookAt(Vector3.zero, richtung)
	elseif richtung.Magnitude > 0.1 then
		k.wurzel.CFrame = CFrame.lookAt(k.wurzel.Position, k.wurzel.Position + richtung)
	end
end

local function botDenken(k: any)
	local jetzt = os.clock()
	if jetzt < (k.stunBis or 0) then
		k.hum:Move(Vector3.zero)
		return
	end
	local ki = k.ki
	local ziel, abstand = naechsterFeind(k, true)
	local st = K.botWerte(k, ziel)
	local weise = k.weise
	if weise then
		Weise.schritt(k, jetzt)
		st = Weise.werte(k, st)
	end
	-- Der Gegner, dem der Bot zuletzt nachlief, ist gefallen, während der Bot einen anderen im Blick hatte: vergessen. Sonst liefe der Bot
	-- geradewegs auf sein nächstes Leben zu, wenn der gleich wieder auftaucht (Blitz: nach 1,1 s).
	if ziel and ki.blickWer and not ki.blickWer.lebt then ki.blickWer, ki.blickWeg, ki.nachBis, ki.wp = nil, nil, nil, nil end
	if ziel then
		if ki.ziel ~= ziel then
			ki.ziel = ziel
			ki.gesehen = jetzt
			-- Reaktion: jedes Mal etwas anders, und bis 0,3 s länger, wenn der Gegner neben oder hinter ihm auftaucht
			local b, v = k.wurzel.CFrame.LookVector, ziel.wurzel.Position - k.wurzel.Position
			local seitlich = 1 - (v.X * b.X + v.Z * b.Z) / math.max(0.1, math.sqrt((v.X * v.X + v.Z * v.Z) * (b.X * b.X + b.Z * b.Z))) -- 0 = genau vor ihm, 2 = genau hinter ihm
			ki.schreck = st.react * (math.random() * 0.7 - 0.15) + seitlich * 0.15
			-- Wiedersehen desselben Gegners kurz nach dem Abreißen der Sicht (bis 4 s): 2,5 s lang weiter auf ihn zu (Regel 1 unten).
			-- Bei einem anderen Gegner gilt das nicht – auf den liefe der Bot sonst geradewegs zu.
			ki.nachBis = if ki.blickWer == ziel and jetzt - (ki.blickWeg or -99) < 4 then jetzt + 2.5 else nil
			if weise then ki.schreck += Weise.entdeckt(k, v, st, ki.blickWer == ziel and jetzt - (ki.blickWeg or -99) < 1.5, jetzt) end
		end
		ki.zuletzt = ziel.wurzel.Position
		local hin = ziel.wurzel.Position - k.wurzel.Position
		local flach = Vector3.new(hin.X, 0, hin.Z)
		if weise and jetzt < weise.merktBis then
			-- noch nicht bemerkt: Er läuft einen Augenblick weiter wie eben
			local lauf = weise.lauf
			steuern(k, if lauf and Karten.geradeFrei(k.wurzel.Position, k.wurzel.Position + lauf * 3.5) then lauf else Vector3.zero, 3.5)
			return
		end
		if flach.Magnitude > 0.1 then
			drehen(k, if weise then Weise.blick(k, flach, st.err * 0.55) else flach)
		else
			flach = Vector3.new(0, 0, -1)
		end
		local bereit = jetzt - ki.gesehen >= st.react + (ki.schreck or 0) and (not weise or Weise.schautHin(k, flach)) -- er hat reagiert und schaut hin
		-- Kann er gerade nicht schießen (zu weit weg, er lädt, noch nicht bereit, Pause zwischen zwei Feuerstößen), rennt er – so oft, wie es sein Stil vorgibt
		local eilt = weise ~= nil and K.modus ~= "rk" and (abstand > k.werte.reichweite or k.ladenBis > jetzt or not bereit or (weise.taktWaffe == k.wi and k.letzterSchuss + weise.takt - jetzt > 0.2)) and Weise.eilt(k, jetzt)
		-- Deckung: beim Nachladen und mit wenig Leben (ohne Stil: weniger als 35 %, höchstens alle 9 s für 2,2 s). Ein weiter Weg dorthin beginnt mit einem Rutscher.
		local knapp, dauer, danach = 0.35, 2.2, 9
		if weise and K.modus ~= "rk" then knapp, dauer, danach = Weise.rueckzug(k) end -- (Raketenkrieg: Basis und Angriff gehen vor)
		if k.hp < k.maxHp * knapp and jetzt > (ki.rueckAb or 0) then ki.rueckBis, ki.rueckAb = jetzt + dauer, jetzt + danach end
		local spart = weise ~= nil and K.modus ~= "rk" and Weise.spart(k)
		if spart then ki.rueckBis = math.max(ki.rueckBis or 0, jetzt + 0.5) end
		if k.ladenBis <= jetzt + 0.35 and jetzt >= (ki.rueckBis or 0) then
			ki.deck, ki.deckNr = nil, nil
		elseif jetzt >= (ki.deckAb or 0) then
			ki.deckAb = jetzt + 0.4
			-- Die gewählte Stelle behält er, solange der Gegner sie nicht einsieht
			if not ki.deck or sicht(auge(ziel), ki.deck + Vector3.new(0, 1.45, 0)) then ki.deck = deckung(k, ziel) end
			if ki.deckNr then ki.deckAb = jetzt end -- noch nicht alle Stellen angesehen
		end
		if ki.deck then
			local weg: Vector3 = ki.deck - k.wurzel.Position
			local weit = Vector3.new(weg.X, 0, weg.Z).Magnitude
			if weit > 6 and jetzt > (ki.rutschAb or 0) then ki.rutschBis, ki.rutschAb = if weise and not Weise.rutscht(k) then 0 else jetzt + 0.6, jetzt + 1.75 end
			if weise and Weise.springt(k, jetzt) then k.hum.Jump = true end
			gang(k, if jetzt < (ki.rutschBis or 0) then 1.6 elseif k.ladenBis > jetzt or spart or eilt then 1.3 else 1, weit) -- wer schießt, rennt nicht (gilt auch für Spieler)
			ducken(k, jetzt < (ki.rutschBis or 0))
			steuern(k, weg, weit)
			if k.ladenBis <= jetzt and bereit and not spart then botSchuss(k, ziel, abstand) end
			return
		end
		if spart and not ki.deckNr then K.nachladen(k) end -- keine Deckung zu finden: gleich hier laden
		gang(k, if eilt or (weise and K.modus == "rk" and weise.rennt and abstand > k.werte.reichweite) then 1.3 else 1)
		-- Keine Deckung in der Nähe: beim Nachladen wenigstens zurückweichen statt weiter auf den Gegner zuzugehen
		local wunschAbstand = (if weise then Weise.abstand(k) else math.clamp(k.werte.reichweite * 0.45, 10, 32)) + (if k.ladenBis > jetzt then 14 else 0)
		if weise then
			if jetzt > ki.seiteBis then
				ki.seite = -ki.seite
				ki.seiteBis = jetzt + Weise.seite(k, jetzt)
			end
			if Weise.springt(k, jetzt) then k.hum.Jump = true end
		elseif jetzt > ki.seiteBis then
			ki.seite = if math.random() < 0.5 then -1 else 1
			ki.seiteBis = jetzt + 0.8 + math.random() * 1.6
			if math.random() < st.jump * 0.5 then k.hum.Jump = true end
		end
		local quer = Vector3.new(-flach.Z, 0, flach.X).Unit * ki.seite
		local lauf = quer * (0.4 + st.dodge * 0.6)
		if abstand > wunschAbstand + 3 then lauf += flach.Unit elseif abstand < wunschAbstand - 4 then lauf -= flach.Unit * 0.7 end
		-- Sein Stil: mancher drängt nach vorn, mancher weicht, und mancher bleibt zum Schießen stehen
		local steht = false
		if weise then
			local drang = weise.s.drang
			if (drang > 0 and abstand > math.max(6, wunschAbstand - 4)) or (drang < 0 and abstand < wunschAbstand + 6) then lauf += flach.Unit * drang * 0.6 end
			steht = jetzt < weise.stehBis and k.ladenBis <= jetzt and K.modus ~= "rk" and abstand <= k.werte.reichweite * Weise.ZAHLEN.STEHEN_WEIT
			if steht then lauf = Vector3.zero end
		end
		-- Seitwärts nur ausweichen, wo Platz ist – sonst bleibt der Bot an der Wand hängen
		if lauf.Magnitude > 0.05 and not Karten.geradeFrei(k.wurzel.Position, k.wurzel.Position + lauf.Unit * 3.5) then
			local w = wegZu(k, ziel.wurzel.Position)
			w = Vector3.new(w.X, 0, w.Z)
			local hier: Vector3 = k.wurzel.Position
			if abstand > wunschAbstand and w.Magnitude > 0.1 then
				lauf = w.Unit
				ki.seite = -ki.seite
			elseif Karten.geradeFrei(hier, hier - quer * 3.5) then
				lauf = -quer
				ki.seite = -ki.seite
			else
				-- Zu beiden Seiten ist kein Platz (enger Gang zwischen niedrigen Kisten): stehen und schießen, zu nah am Gegner rückwärts.
				-- Früher kippte die Laufrichtung hier bei jedem Denkschritt um (89-mal in 12 s).
				lauf = if abstand < wunschAbstand - 4 and Karten.geradeFrei(hier, hier - flach.Unit * 3.5) then -flach.Unit else Vector3.zero
			end
		end
		-- Nicht hinter die Deckung zurücklaufen: Sah der Bot den Gegner eben noch nicht (Sichtkante an einer Mauer), pendelte er sonst
		-- auf der Stelle – ausweichen, Sicht weg, zurücklaufen, Sicht da, ausweichen … Zwei Regeln dagegen:
		-- 1. Kurz nach dem Wiedersehen (2,5 s) läuft er weiter auf den Gegner zu statt zur Seite.
		-- 2. Er macht keinen Schritt, nach dem er den Gegner nicht mehr sähe (solange der in Schussweite ist): erst die andere Seite, sonst stehen bleiben.
		local augeZiel = auge(ziel)
		local nachlauf = jetzt < (ki.nachBis or 0)
		if nachlauf then
			local w = wegZu(k, ziel.wurzel.Position)
			w = Vector3.new(w.X, 0, w.Z)
			lauf = if abstand > 8 and w.Magnitude > 0.1 then w.Unit else Vector3.zero
		end
		-- Regel 2 gilt auch für das Nachlaufen: Führt der Weg zum Gegner gleich wieder hinter eine Mauer, bleibt der Bot stehen und schießt.
		if abstand <= k.werte.reichweite and lauf.Magnitude > 0.05 and jetzt >= (ki.druckBis or 0)
			and not (sicht(auge(k) + lauf.Unit * 1.2, augeZiel) and sicht(auge(k) + lauf.Unit * 3.5, augeZiel)) then
			if not nachlauf and Karten.geradeFrei(k.wurzel.Position, k.wurzel.Position - quer * 3.5)
				and sicht(auge(k) - quer * 1.2, augeZiel) and sicht(auge(k) - quer * 3.5, augeZiel) then
				lauf = -quer
				ki.seite = -ki.seite
			else
				lauf = Vector3.zero
			end
		end
		-- Kommt er 1,2 s lang nicht weiter als 3 Studs vom Fleck (er steht, oder er zappelt an einer schmalen Sichtkante hin und her), geht er 1,5 s lang
		-- auf dem Weg zum Gegner weiter, auch wenn die Sicht dabei kurz abreißt. Sonst standen sich zwei Bots bis zu 13 s lang so gegenüber.
		if not ki.fleck or (k.wurzel.Position - ki.fleck).Magnitude > 3 then
			ki.fleck, ki.fleckAb = k.wurzel.Position, jetzt
		elseif steht then
			ki.fleckAb += (weise :: any).dt -- er will hier stehen: Das zählt nicht mit
		elseif jetzt - ki.fleckAb > 1.2 then
			ki.fleck = nil
			ki.nachBis, ki.druckBis = jetzt + 1.5, jetzt + 1.5
		end
		-- Wer länger als 0,3 s steht und schießt, hockt sich hin – aber nur, wenn er den Gegner auch von dort unten sieht
		if lauf.Magnitude >= 0.05 then ki.duckAb = jetzt + 0.3 end
		local tief = not weise and jetzt >= (ki.duckAb or 0)
		if tief and ki.duckt ~= true and not sicht(auge(k) - Vector3.new(0, 0.5, 0), augeZiel) then tief, ki.duckAb = false, jetzt + 0.4 end
		if weise then
			tief = Weise.duckt(k, jetzt, function(): boolean return sicht(auge(k) - Vector3.new(0, 0.5, 0), augeZiel) end)
			if tief then gang(k, 0.55) end
		end
		ducken(k, tief)
		steuern(k, lauf, 3.5)
		if bereit then botSchuss(k, ziel, abstand) end
	else
		-- eben noch gesehen: merken, wann die Sicht abriss (nicht, wenn der Gegner gefallen ist – dann gibt es nichts nachzulaufen)
		if ki.ziel and ki.ziel.lebt then
			ki.blickWeg, ki.blickWer = jetzt, ki.ziel
		elseif ki.ziel then
			-- gefallen: auch nicht mehr zu seiner letzten Stelle laufen (der Wegpunkt dorthin wird gleich neu gewählt)
			ki.wp = nil
			ki.zuletzt, ki.blickWer, ki.nachBis = nil, nil, nil
		end
		ki.ziel = nil
		-- Fiel er erst, nachdem die Sicht abgerissen war (durch jemand anderen), gilt dasselbe – auch für sein nächstes Leben
		if ki.blickWer and not ki.blickWer.lebt then
			ki.wp = nil
			ki.zuletzt, ki.blickWer, ki.blickWeg, ki.nachBis = nil, nil, nil, nil
		end
		local plan: any = K.zusatz("botPlan", k) or K.botPlan(k)
		if plan and plan.ziel then
			-- Raketenkrieg: Bauwerk oder Kern des Gegners in Schussweite – hinsehen und feuern, ein wenig seitwärts laufen
			local zp: Vector3 = plan.ziel.wurzel.Position
			local hin = zp - k.wurzel.Position
			local flach = Vector3.new(hin.X, 0, hin.Z)
			if flach.Magnitude > 0.1 then drehen(k, flach) end
			gang(k, 1)
			ducken(k, false)
			if jetzt > ki.seiteBis then
				ki.seite = if math.random() < 0.5 then -1 else 1
				ki.seiteBis = jetzt + 0.8 + math.random() * 1.6
			end
			local quer = if flach.Magnitude > 0.1 then Vector3.new(-flach.Z, 0, flach.X).Unit * ki.seite else Vector3.zero
			if Karten.geradeFrei(k.wurzel.Position, k.wurzel.Position + quer * 3.5) then steuern(k, quer, 3.5) else k.hum:Move(Vector3.zero) end
			botSchuss(k, plan.ziel, plan.abstand)
			return
		end
		if ki.deck and not (plan and plan.eilig) and (k.ladenBis > jetzt or jetzt < (ki.rueckBis or 0)) then
			-- In Deckung: fertig laden, erst dann wieder heraus
			if k.ladenBis == 0 and (not weise or jetzt - (ki.blickWeg or 0) > 0.55) then K.nachladen(k) end -- (mit Stil: erst um die Ecke, dann laden)
			local weg: Vector3 = ki.deck - k.wurzel.Position
			local w = Vector3.new(weg.X, 0, weg.Z)
			-- die letzten Schritte gehend und 1,2 Studs genau: Ein Denkschritt sind 2 Studs, sonst liefe er über die Stelle hinaus und zurück
			local da = w.Magnitude < 1.2
			gang(k, if w.Magnitude < 4 then 1 elseif jetzt < (ki.rutschBis or 0) then 1.6 else 1.3, w.Magnitude)
			ducken(k, (da and (not weise or weise.s.ducken > 3)) or (w.Magnitude >= 4 and jetzt < (ki.rutschBis or 0)))
			steuern(k, if da then Vector3.zero else w, w.Magnitude)
			return
		end
		ki.deck = nil
		ducken(k, false)
		if k.ladenBis == 0 and (if weise and K.modus ~= "rk" then Weise.laedt(k, jetzt) else k.ammo < k.werte.mag * 0.4) then K.nachladen(k) end
		-- Riss die Sicht eben erst ab (2 s), läuft der Bot dem Gegner nach, statt sofort zu seinem alten Vorhaben umzukehren –
		-- sonst pendelt er an der Sichtkante: Gegner gesehen, hin, Sicht weg, zurück, wieder gesehen …
		local nach = ki.zuletzt ~= nil and jetzt - (ki.blickWeg or -99) < 2 and (ki.zuletzt - k.wurzel.Position).Magnitude > 5
			and Karten.erreichbar(ki.zuletzt.X, ki.zuletzt.Z)
		local hatPlan = false
		if plan and plan.wp and not (nach and not plan.eilig) then
			hatPlan = true
			nach = false -- das Vorhaben geht vor (es eilt): nicht nachlaufen – der gemerkte Ort wird gleich gelöscht
			-- Ein neuer Plan mit ganz anderem Ziel gilt erst, wenn der alte 1,2 s alt ist (außer es eilt: raus aus dem Feuer).
			-- Sonst kippt der Bot an einer Entfernungs-Grenze bei jedem Denkschritt um und läuft auf der Stelle hin und her.
			local neu: Vector3 = plan.wp
			if not plan.eilig and ki.planWp and jetzt < (ki.planBis or 0) and (neu - ki.planWp).Magnitude > 10 then
				neu = ki.planWp
			elseif not ki.planWp or (neu - ki.planWp).Magnitude > 10 then
				ki.planBis = jetzt + 1.2
			end
			ki.planWp = neu
			ki.wp = neu
			ki.wpBis = jetzt + 7
			ki.zuletzt = nil
		end
		if nach or (ki.zuletzt and (ki.zuletzt - k.wurzel.Position).Magnitude > 5 and jetzt - ki.gesehen < 6 and Karten.erreichbar(ki.zuletzt.X, ki.zuletzt.Z)) then
			ki.wp = ki.zuletzt
		elseif not hatPlan and (not ki.wp or jetzt > ki.wpBis or (ki.wp - k.wurzel.Position).Magnitude < 5 or (weise and angekommen(k, ki.wp))) then
			-- (Mit einem Vorhaben – Schrott holen, Basis verteidigen – läuft der Bot bis ans Ziel. Früher suchte er sich 5 Studs davor
			-- ein neues Streifziel, das Vorhaben holte ihn im nächsten Denkschritt zurück: Er zappelte kurz vor dem Schrotthaufen.)
			-- Einem Knall nach, grob zum nächsten Gegner oder frei streifen – immer an eine Stelle, zu der ein Weg führt
			if weise and K.modus ~= "rk" and (not ki.wp or angekommen(k, ki.wp)) then -- (nur wer angekommen ist: Dauerte der Weg zu lange, geht es gleich anderswohin weiter)
				local wer = gehoert(k)
				if Weise.rastet(k, jetzt, if wer then wer.knallZeit else -99) then
					-- angekommen: stehen bleiben und sich umsehen
					ki.wp = nil
					steuern(k, Vector3.zero)
					weise.vorn = weise.vorn or k.wurzel.CFrame.LookVector
					drehen(k, Weise.umsehen(k, weise.vorn, jetzt))
					return
				end
			end
			ki.wp = suchen(k)
			ki.wpBis = jetzt + 7
			ki.zuletzt = nil
		end
		local hin = wegZu(k, ki.wp)
		local flach = Vector3.new(hin.X, 0, hin.Z)
		if weise then
			weise.rastBis = nil
			if not hatPlan and K.modus ~= "rk" then flach = Weise.schlenker(k, flach, jetzt) end
			if flach.Magnitude > 0.1 then
				weise.vorn = flach.Unit
				drehen(k, Weise.umsehen(k, flach, jetzt))
			end
		elseif flach.Magnitude > 0.1 then
			drehen(k, flach)
		end
		-- Am Ziel des Vorhabens stehen bleiben statt darüber hinauszulaufen. Gemessen wird der Abstand zum Ziel selbst –
		-- „flach“ zeigt um Hindernisse herum nur zum nächsten Abzweig, der kann gleich nebenan liegen (dann blieb der Bot mitten auf dem Weg stehen).
		local zumZiel = Vector3.new(ki.wp.X - k.wurzel.Position.X, 0, ki.wp.Z - k.wurzel.Position.Z).Magnitude
		if hatPlan and zumZiel >= 1.2 and zumZiel < 12 then
			-- Steckt das Ziel in einem Hindernis, endet der Weg im freien Feld davor: Auch dort ist der Bot angekommen
			-- (sonst lief er über die Feldmitte hinaus und zurück, immer wieder).
			local ersatz = Karten.endpunkt(ki.wp)
			if ersatz and Vector3.new(ersatz.X - ki.wp.X, 0, ersatz.Z - ki.wp.Z).Magnitude > 1.2
				and Vector3.new(ersatz.X - k.wurzel.Position.X, 0, ersatz.Z - k.wurzel.Position.Z).Magnitude < 1.2 then
				zumZiel = 0
			end
		end
		if hatPlan and zumZiel < 1.2 then flach = Vector3.zero end
		-- Weiter Weg, niemand zu sehen: rennen – aber nur, solange der nächste Wegpunkt weit genug weg ist (sonst schießt er in engen Gängen über ihn hinaus)
		-- Die letzten Schritte zu einem Vorhaben bremst er ab: Liegt das Ziel dicht an einem Hindernis, ist der letzte Wegpunkt die Mitte des freien Felds
		-- davor. Mit vollem Tempo (2 Studs je Denkschritt) lief er darüber hinaus, drehte um, wieder darüber – und kam nie auf 1,2 Studs ans Ziel heran.
		local bremsen = if hatPlan and zumZiel < 4 then flach.Magnitude else nil
		gang(k, if zumZiel > (if weise then 10 else 20) and flach.Magnitude > 8 and k.ladenBis <= jetzt and (not weise or weise.rennt or K.modus == "rk" or hatPlan or nach) then 1.3 else 1, bremsen)
		steuern(k, flach, flach.Magnitude)
	end
end

-- Seit Huelle.luau steht man auf Dächern, Pagoden und Kristallen bis 20 Studs hoch: Dort käme kein Zombie heran. Steht das Ziel 4 s lang mehr als 9 Studs
-- über ihm (oder er auf einem Dach über dem Ziel), springt er hin, wie der Boss: auf den höchsten Boden gleich neben dem Ziel, je Spieler höchstens einer
-- alle 1,5 s. Zuschlagen kann er frühestens 1 s nach der Landung. Unter 9 Studs kommt es auf die Breite an: Mitten auf einem 8 Studs hohen Dach reicht auch aus
-- dem Sprung kein Hieb hin. Dort springt er, wenn er am Ende seines Wegs steht und das Ziel seit 4 s niemand traf.
local function hinspringen(k: any, ziel: any, sc: number)
	local jetzt, ki = os.clock(), k.ki
	local mitte: Vector3 = ziel.wurzel.Position
	local v = mitte - k.wurzel.Position
	if ZmWege.an then
		-- nur im selben Raum (nie durch eine Decke), und gemessen über dem Boden, auf dem jeder steht: Auf einer Treppe liegt der verschieden hoch
		if ZmWege.flaecheVon(mitte) ~= ZmWege.flaecheVon(k.wurzel.Position) then
			ki.fernSeit = nil
			return
		end
		v = Vector3.new(v.X, (mitte.Y - ZmWege.bodenBei(mitte)) - (k.wurzel.Position.Y - ZmWege.bodenBei(k.wurzel.Position)), v.Z)
	end
	local hoch = v.Y + 2.3 * (sc - 1) -- so weit stehen die Füße des Ziels über seinen
	local amEnde = false
	if hoch > (if ZmWege.an then 0.9 else 2) and hoch < 9 then -- (Sperrwerk: Auf den Boxring und andere flache, breite Podeste kommen sie zu Fuß nicht)
		local e = Karten.endpunkt(mitte)
		amEnde = e ~= nil and Vector3.new(e.X - k.wurzel.Position.X, 0, e.Z - k.wurzel.Position.Z).Magnitude < 3
		-- Sperrwerk: breite Tische, Bänder und Maschinen. Am Rand davor sucht er alle paar Sekunden einen anderen Weg; die 4 s laufen dabei weiter, sonst stünde man oben für immer sicher
		if ZmWege.an and Vector3.new(v.X, 0, v.Z).Magnitude < 12 then amEnde = true end
	end
	if (hoch < 9 and hoch > -6 and not amEnde) or Vector3.new(v.X, 0, v.Z).Magnitude > 20 then
		if k.hum.FloorMaterial ~= Enum.Material.Air then ki.fernSeit = nil end -- mitten im Sprung stimmt die Höhe nicht: Die 4 s laufen weiter
		return
	end
	local seit: number = ki.fernSeit or jetzt
	ki.fernSeit = seit
	if jetzt - math.max(seit, ki.hieb) < 4 or jetzt < (ziel.zombieAb or 0) then return end
	if amEnde and jetzt - (ziel.letzterSchaden or 0) < 4 then return end -- andere erreichen ihn von unten
	ziel.zombieAb = jetzt + 1.5
	local karte, m = Karten.strahlKarte(), Karten.aktuell
	local breit: number = k.wurzel.Size.X / 2
	local ort: Vector3? = nil
	for i = 0, 7 do
		local r = schwenk(Vector3.xAxis, i * math.pi / 4 + jetzt)
		local p = mitte + r * (2 + 1.42 * breit) -- so weit, dass sich die beiden Figuren nicht berühren
		-- im Feld, bis dorthin frei, darunter Boden, darüber Platz
		if m and math.abs(p.X) < m.w / 2 - breit and math.abs(p.Z) < m.h / 2 - breit and not workspace:Raycast(mitte, r * (2 + 2.42 * breit), karte) then
			local boden = workspace:Raycast(p, Vector3.new(0, -10, 0), karte)
			if boden and (not ort or boden.Position.Y > (ort :: Vector3).Y) and not workspace:Raycast(boden.Position + Vector3.new(0, 0.1, 0), Vector3.new(0, 3.7 * sc, 0), karte) then
				-- Sperrwerk: Rundum muss Boden sein. In einem schmalen Spalt zwischen zwei Maschinen rutschte er nach jedem Sprung wieder hinunter
				local halt = true
				if ZmWege.an then
					for e = 0, 3 do
						local q = boden.Position + schwenk(r, e * math.pi / 2) * (breit * 0.8)
						if not workspace:Raycast(q + Vector3.new(0, 0.5, 0), Vector3.new(0, -1.5, 0), karte) then
							halt = false
							break
						end
					end
				end
				if halt then ort = boden.Position end
			end
		end
	end
	-- Daneben geht es überall tief hinunter: auf seinen Kopf. Von einem Boden, der mehr als 2,5 Studs unter seinen Füßen liegt, reicht kein Hieb hinauf
	if ort and ZmWege.an and mitte.Y - 2.3 * (ziel.groesse or 1) - (ort :: Vector3).Y > 2.5 then ort = nil end
	if not ort then
		-- Knapp unter einer Decke käme er sonst im Stockwerk darüber heraus
		local decke = if ZmWege.an then workspace:Raycast(mitte, Vector3.new(0, 2 + 4.8 * sc, 0), karte) else nil
		ort = mitte + Vector3.new(0, if decke then math.min(1.4, decke.Position.Y - mitte.Y - 4.9 * sc) else 1.4, 0)
	end
	if not ort then return end
	k.figur:PivotTo(CFrame.new((ort :: Vector3) + Vector3.new(0, 2.3 * sc + 0.2, 0)) * k.wurzel.CFrame.Rotation)
	k.wurzel.AssemblyLinearVelocity = Vector3.zero
	ki.fernSeit, ki.hieb = nil, jetzt
end

-- Eine Wand dazwischen schützt vor Hieb und Zünder. Zwei Linien, Mitte zu Mitte und Kopf zu Kopf: Nur wenn beide auf eine Wand treffen, hält sie den
-- Hieb ab – mit einer Linie schützte schon die Kante der Kiste, auf der man steht.
local function hinterWand(von: Vector3, groesse: number, z: any): boolean
	local hin: Vector3 = z.wurzel.Position
	return not sicht(von, hin) and not sicht(von + Vector3.new(0, 1.5 * groesse, 0), hin + Vector3.new(0, 1.5 * (z.groesse or 1), 0))
end
K.hinterWand = hinterWand

-- Auf der Karte mit mehreren Ebenen zählt der Weg, nicht die Luftlinie: Wer ein Stockwerk höher genau über ihm steht, ist weit weg. Das Ziel gilt eine halbe Sekunde
local function naechsterZuFuss(k: any): (any, number)
	local jetzt, ki = os.clock(), k.ki
	local z = ki.fussZiel
	if z and z.lebt and z.wurzel and not z.imFlug and jetzt < ki.fussAb then return z, (z.wurzel.Position - k.wurzel.Position).Magnitude end
	local best, bw = nil, math.huge
	for _, m in K.liste do
		if m.lebt and m.wurzel and not m.imFlug and K.feind(k, m) then -- (wer im Hubschrauber sitzt, ist kein Ziel mehr: Flucht.luau)
			local d = math.min(1e6, ZmWege.entfernung(k.wurzel.Position, m.wurzel.Position)) * (if m == z then 0.8 else 1)
			if d < bw then best, bw = m, d end
		end
	end
	ki.fussZiel, ki.fussAb, ki.fussWeit = best, jetzt + 0.4 + math.random() * 0.2, bw
	return best, if best then (best.wurzel.Position - k.wurzel.Position).Magnitude else 1e9
end

local function zombieDenken(k: any)
	local ziel, abstand
	if ZmWege.an then ziel, abstand = naechsterZuFuss(k) else ziel, abstand = naechsterFeind(k, false) end
	if not ziel then
		k.hum:Move(Vector3.zero)
		return
	end
	local art = zombieArt(k.art)
	local jetzt = os.clock()
	local eigen = K.zmDenken
	local halt: any = eigen and eigen(k, ziel, abstand)
	if halt then
		if k.hum and halt ~= "selbst" then k.hum:Move(Vector3.zero) end -- [B] „selbst“: Er läuft zu einer Magnetgranate
		return
	end
	hinspringen(k, ziel, art.sc)
	local hin: Vector3 = ziel.wurzel.Position - k.wurzel.Position
	-- Oben neben dem Ziel geht es geradeaus: Das Wegenetz kennt nur den Boden und führte ihn gleich wieder vom Dach
	if k.wurzel.Position.Y - 2.3 * art.sc - (if ZmWege.an then ZmWege.bodenBei(k.wurzel.Position) else 0) < (if ZmWege.an then 1 else 4) or math.abs(hin.Y) > 9 or Vector3.new(hin.X, 0, hin.Z).Magnitude > 8 then hin = wegZu(k, ziel.wurzel.Position) end
	steuern(k, hin, Vector3.new(hin.X, 0, hin.Z).Magnitude)
	if abstand < 3.6 * (art.reich or art.sc) + 1.6 and jetzt - k.ki.hieb > 1 and jetzt >= (ziel.hiebAb or 0) and not hinterWand(k.wurzel.Position, k.groesse or 1, ziel) then
		k.ki.hieb = jetzt
		ziel.hiebAb = jetzt + K.zmGnade -- so lange schlägt kein anderer Zombie auf ihn ein (Wellen.GNADE)
		if k.art == 4 then
			-- Zünder: sprengt sich neben dem Spieler
			local pos: Vector3, groesse: number = k.wurzel.Position, k.groesse or 1
			K.tot(k, nil, false)
			Effekt:FireAllClients("explosion", { pos = pos, r = 9 })
			for _, z in table.clone(K.liste) do
				if z.lebt and not z.zombie and z.wurzel and (z.wurzel.Position - pos).Magnitude < 9 and not hinterWand(pos, groesse, z) then K.schaden(z, 32 * z.werte.ruestung, k, false, pos) end
			end
		else
			k.figur:SetAttribute("Schlag", jetzt) -- Regung.luau: Die Arme hauen herunter
			K.schaden(ziel, (k.hieb or 16) * art.dmg * ziel.werte.ruestung, k, false, ziel.wurzel.Position, { nah = true })
		end
	end
end

-- ---------- Klassik: Minen und Granaten ----------
function K.minenWeg()
	for _, m in K.minen do
		if m.teil then m.teil:Destroy() end
	end
	K.minen = {}
end

local function mineLegen(k: any)
	local eigene = {}
	for _, m in K.minen do
		if m.von == k then table.insert(eigene, m) end
	end
	if #eigene >= 4 then
		-- höchstens 4 je Roboter: die älteste verschwindet
		local alt = eigene[1]
		if alt.teil then alt.teil:Destroy() end
		table.remove(K.minen, table.find(K.minen, alt) :: number)
	end
	local pos = k.wurzel.Position - Vector3.new(0, 2.2 * k.werte.mass, 0)
	local teil = Instance.new("Part")
	teil.Name = "Mine"
	teil.Shape = Enum.PartType.Cylinder
	teil.Size = Vector3.new(0.4, 1.6, 1.6)
	teil.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)
	teil.Anchored = true
	teil.CanCollide = false
	teil.CanQuery = false
	teil.CanTouch = false
	teil.Material = Enum.Material.Neon
	teil.Color = K.akzent(k)
	teil.Parent = workspace:FindFirstChild("Effekte") or workspace
	table.insert(K.minen, { von = k, pos = pos, scharf = os.clock() + 0.8, bis = os.clock() + 25, teil = teil })
end

local function minenPruefen()
	local jetzt = os.clock()
	for i = #K.minen, 1, -1 do
		local m = K.minen[i]
		local los = false
		if jetzt >= m.bis then
			if m.teil then m.teil:Destroy() end
			table.remove(K.minen, i)
		elseif jetzt >= m.scharf then
			for _, z in K.liste do
				local v = if z.lebt and z.wurzel then z.wurzel.Position - m.pos else nil
				-- löst aus, wenn ein Gegner näher kommt als sein Radius + 38 Einheiten (auf dem Boden gemessen)
				if v and K.feind(m.von, z) and math.abs(v.Y) < 6 and Vector3.new(v.X, 0, v.Z).Magnitude < (22 * z.werte.mass + 38) / D.MASS then
					los = true
					break
				end
			end
			if los then
				if m.teil then m.teil:Destroy() end
				table.remove(K.minen, i)
				K.explosion(m.pos + Vector3.new(0, 1, 0), 90 / D.MASS, 38, m.von, nil, nil, true)
				Sprengung.knall(m.pos + Vector3.new(0, 0.6, 0), 7, "mine")
			end
		end
	end
end

local function granate(k: any, n: number)
	local jetzt = os.clock()
	local best, bd = nil, 700 / D.MASS
	for _, z in K.liste do
		if z.lebt and z.wurzel and K.feind(k, z) then
			local d = (z.wurzel.Position - k.wurzel.Position).Magnitude
			if d < bd then best, bd = z, d end
		end
	end
	if not best or (not sicht(auge(k), auge(best)) and math.random() < 0.6) then
		k.granateAb = jetzt + 1.2
		return
	end
	k.granateAb = jetzt + 5 / (1 + 0.5 * (n - 1))
	local ziel = best.wurzel.Position + Vector3.new((math.random() - 0.5) * 140 / D.MASS, 0, (math.random() - 0.5) * 140 / D.MASS)
	Effekt:FireAllClients("granate", { von = k.wurzel.Position, nach = ziel, sek = 1 })
	os.spaeter(1, function()
		if K.laeuft and K.modus == "kl" then K.explosion(ziel, 105 / D.MASS, 32, k, nil, nil, true) end
	end)
end

-- Zombies: Wer 5 s nicht getroffen wird, repariert sich langsam. In den anderen Spielarten nur, wenn es eingestellt ist (Regel „heilen“), dann alle, auch Bots
local function vonSelbstHeilen(k: any)
	local je, pause = Regelwerk.heilen(if K.modus == "zm" then 9 else 0, 5)
	if je <= 0 or os.clock() - (k.letzterSchaden or 0) <= pause then return end
	local t0 = os.clock()
	local dt = math.min(0.5, t0 - (k.heilZeit or t0))
	k.heilZeit = t0
	k.hp = math.min(k.maxHp, k.hp + je * dt)
	k.hum.Health = k.hp
end

-- Dauerwirkungen in Klassik: Selbstreparatur, Ruhepuls, Gift, Schild lädt nach, Granaten, Minen
local function pflege(k: any)
	local p: any = k.werte.p
	local jetzt = os.clock()
	local dt = math.clamp(jetzt - (k.pflege or jetzt), 0, 0.5)
	k.pflege = jetzt
	if not p then return end
	local heil = p.regen
	if p.camper > 0 and k.hum.FloorMaterial ~= Enum.Material.Air then
		local v = k.wurzel.AssemblyLinearVelocity
		if Vector3.new(v.X, 0, v.Z).Magnitude < 25 / D.MASS then heil += p.camper end
	end
	if heil > 0 and k.hp < k.maxHp then
		k.hp = math.min(k.maxHp, k.hp + heil * dt)
		k.hum.Health = k.hp
	end
	if p.shield > 0 and not k.schildDa and jetzt >= k.schildAb then k.schildDa = true end
	if (k.figur:GetAttribute("Schild") == true) ~= (k.schildDa == true) then k.figur:SetAttribute("Schild", k.schildDa == true) end
	K.tempo(k)
	if p.grenade > 0 and jetzt >= k.granateAb then granate(k, p.grenade) end
	if p.mines > 0 and jetzt >= k.mineAb and k.hum.FloorMaterial ~= Enum.Material.Air then
		k.mineAb = jetzt + 7 / (1 + 0.4 * (p.mines - 1))
		mineLegen(k)
	end
	local g = k.gift
	if g then
		if jetzt >= g.bis then
			k.gift = nil
		elseif jetzt >= g.ab then
			-- Säure: alle 0,5 s die Hälfte der Giftstärke
			g.ab += 0.5
			K.schaden(k, g.d * 0.5, g.von, false, nil, { neben = true, quelle = false })
		end
	end
end

-- Bots und Zombies bewegt der Server selbst. Der Befehl in K.aufstellen wirkt nicht immer: Er kommt im selben Augenblick wie die Figur, danach werden noch
-- Waffe und Hut angebaut, und Roblox verteilt neu. Bis R-3.0 rechnete darum der Rechner des nächsten Spielers die Bots – er sah sie rund 3 Studs weiter vorn als
-- der Server, und ehrliche Treffer auf laufende Bots galten als „daneben“. Darum gleich nach dem Aufstellen und dann jede Sekunde nachsehen.
local function selbstBewegen(k: any)
	local jetzt = os.clock()
	if k.besitzFigur == k.figur and jetzt < (k.besitzAb or 0) then return end
	k.besitzFigur, k.besitzAb = k.figur, jetzt + 1
	pcall(function()
		if k.wurzel:GetNetworkOwnershipAuto() then k.wurzel:SetNetworkOwner(nil) end
	end)
end

Bosse.anbinden(K)
function K.start()
	Netz.holen("Schuss").OnServerEvent:Connect(schussVomSpieler)
	Lernen.start(K, Spielstand)
	local scheibe, lief, lernWarnung = 0, false, 0
	local function figurSchritt(k: any)
		if k.lebt and k.wurzel and k.figur and k.figur.Parent then
			spurMerken(k)
			if not k.spieler then selbstBewegen(k) end
			if not k.zombie and k.hp < k.maxHp then vonSelbstHeilen(k) end
			if k.wurzel.Position.Y < -30 then
				K.tot(k, letzterFeind(k), false)
			elseif k.trefferWeit then
				return -- Bosse denken in jedem Takt, siehe unten
			elseif k.zombie then
				local ok, f = pcall(zombieDenken, k)
				if not ok then warn("[Blechduell] Zombie:", f) end
			elseif k.bot then
				local ok, f = pcall(botDenken, k)
				if not ok then warn("[Blechduell] Bot:", f) end
				if K.modus == "kl" and k.lebt and k.hum then pflege(k) end
			else
				if k.spieler and not k.imFlug then
					bewegungPruefen(k)
					stillPruefen(k)
				end
				if K.modus == "kl" then pflege(k) end
			end
		elseif k.lebt then
			K.tot(k, nil, false)
		end
	end
	task.spawn(function()
		while true do
			-- Verteilt: jeder Denkschritt-Takt (0,03 s) bedient nur ein Viertel der Figuren – so rechnen nie alle Bots im selben Bild (das gab Ruckler)
			task.wait(0.03)
			scheibe = (scheibe + 1) % 4
			if K.laeuft and not os.steht() then
				-- Die Wegsuche rechnet in jedem Takt nur ein Stück. Ein Fehler darin darf diese Schleife nie beenden: An ihr hängen alle Bots und Zombies
				local wegOk, wegFehler = pcall(Karten.takt)
				if not wegOk then warn("[Blechduell] Wegsuche:", wegFehler) end
				local nr = 0
				for _, k in table.clone(K.liste) do
					nr += 1
					if k.spieler and k.lebt and k.wurzel and k.figur and k.figur.Parent then
						-- jedes Mal, nicht nur im Viertel-Takt: Eine Landung dauert oft nur ein, zwei Bilder (höchstens 8 Spieler, je 1 bis 6 Strahlen)
						local gut, was = pcall(flugPruefen, k)
						if not gut then warn("[Blechduell] Figur:", was) end
					elseif k.trefferWeit and k.lebt and k.wurzel and k.figur and k.figur.Parent then
						local gut, was = pcall(Bosse.denken, k)
						if not gut then warn("[Blechduell] Boss:", was) end
					end
					if nr % 4 ~= scheibe then continue end
					local ok, f = pcall(figurSchritt, k)
					if not ok then warn("[Blechduell] Figur:", f) end
				end
				-- Mitschreiben, wie die Menschen spielen: höchstens zwei je Takt, ein Fehler darin hält nichts auf
				local lernOk, lernFehler = pcall(Lernen.takt)
				if not lernOk and os.clock() >= lernWarnung then
					lernWarnung = os.clock() + 60 -- höchstens eine Warnung je Minute
					warn("[Blechduell] Lernen:", lernFehler)
				end
				if K.modus == "kl" and scheibe == 0 then
					local ok, f = pcall(minenPruefen)
					if not ok then warn("[Blechduell] Minen:", f) end
				end
				lief = true
			elseif lief then
				-- Entschieden (Kern gefallen, Match oder Runde aus): Bots und Zombies bleiben stehen. Ein Laufbefehl gilt, bis der nächste kommt – sonst rennen sie
				-- geradeaus gegen die nächste Wand, während alle zusehen
				lief = false
				for _, k in K.liste do
					if k.trefferWeit then Bosse.anhalten(k) end -- mitten in einer Fähigkeit: Flächen weg, nichts trifft mehr
					if not k.spieler and k.hum then k.hum:Move(Vector3.zero) end
				end
			end
		end
	end)
end

return K
