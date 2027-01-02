--!nolint ImplicitReturn
-- Spielstand je Spieler (Coins, XP, Waffen, Aufsätze, Skins, Zähler). Liegt bei Roblox (DataStore).
-- In Roblox Studio ohne „API-Dienste“ gibt es keinen Speicher – dann gilt der Stand nur für diese Sitzung.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local R = require(RS.Shared.Regeln)
local F = require(RS.Shared.Fortschritt)
local MD = require(RS.Shared.ModellDaten)
local FD: any = F.D
local Netz = require(RS.Shared.Netz)
local Gesten = require(RS.Shared.Gesten)
local Zier = require(RS.Shared.Zier)
local Sprache = require(RS.Shared.Sprache)
local Besitzer = require(script.Parent.Besitzer)
local Verkauf = require(RS.Shared.Verkauf)
local Kauf = require(script.Parent.Kauf)
local Kaufbeleg = require(script.Parent.Kaufbeleg)
local Ladenstand = require(script.Parent.Ladenstand) -- alles zum Laden gegen Robux; hier stehen nur die Haken
local Codelager = require(script.Parent.Codelager) -- verteilbare Codes
local Freunde = require(script.Parent.Freunde)
local Ladenpruefung = require(script.Parent.Ladenpruefung)
local Neuheiten = require(RS.Shared.Neuheiten) -- Teile mit Datum
local Parcours = require(RS.Shared.Parcours)

local S = {}
local NAME = "Blechduell_v1"
local lager: DataStore? = nil
do
	local ok, ds = pcall(function()
		return DataStoreService:GetDataStore(NAME)
	end)
	if ok then lager = ds else warn("[Blechduell] Kein Speicher verfügbar – Spielstand nur für diese Sitzung:", ds) end
end

local staende: { [Player]: any } = {}
local geladen: { [Player]: boolean } = {}

local function neu()
	return {
		v = 1, coins = 500, gems = 0, xp = 0,
		wf = { blaster = true }, -- gekaufte Waffen
		auf = {}, -- gekaufte Aufsätze: auf[Waffen-id][Platz] = {Stufe=true}
		wp = { 1, 0, 0, 0, 0, 0, 0 }, -- gewählt: Waffe, Visier, Lauf, Magazin, Griff, Weste, Helm
		weste = {}, helm = {}, skins = { ["0"] = true }, skin = 0, huete = {}, hut = 0, sprache = "",
		st = { kills = 0, wins = 0, matches = 0, kurz = 0, hs = 0, dmg = 0, zmK = 0, zmBest = 0, bestS = 0, tode = 0, kisten = 0, parcours = 0 },
		ach = {}, dly = -1,
		kn = -1, -- Können gegen Bots, 0 bis 3 (siehe Kampf.koennen); −1 = noch unbekannt
		ein = { mu = 2, ef = 4, gr = 0, geste = 2, ae = 1, mk = 1, mg = 0, mp = 0 }, -- Einstellungen: Musik und Effekte in Vierteln (0 bis 4), Grafik (0 Auto, 1 Hoch, 2 Mittel, 3 Niedrig), Abschuss-Effekte sehen (1 ja, 0 nein), Geste fürs Siegertreppchen
		-- seit R-0.6: Kisten, Blech-Pass (Saison s, Pass+ own, Punkte tok, abgeholt frei cf / Pass+ cp), Tages- und Wochenaufgaben, Prestige, gekaufte Angebote
		boxes = { b = 0, g = 0, m = 0, t = 0, d = 0 }, -- ungeöffnete Kisten (Reihe: F.KISTEN_ARTEN); „d“ = Drachentruhe, fehlt in älteren Ständen und wird ergänzt
		bp = { s = "", own = false, tok = 0, cf = {}, cp = {} },
		bpq = { d = -1, ids = {}, b = {}, done = {} },
		bpw = { w = -1, ids = {}, b = {}, done = {} },
		pr = 0, prw = {}, offB = { d = -1, l = {} },
		kg = 0, -- Glücksleiste der Kisten (seit R-1.1)
		gt = { d = -1, s = 0 }, -- Tagesgeschenk (seit R-1.1): Tag der letzten Abholung, Serientag
		sm = 0, -- Sammler-Stufen (seit R-1.1): so viele sind schon abgeholt
		sf = 1, -- Fassung der Sammlung (1 = Auren und Schussfarben zählen mit)
		-- seit R-1.2: Tag des letzten „ersten Siegs“, geschaffte erste Schritte, Kurz-Aufgabe (Tag, Nummer, heute geschafft, Zählerstand am Anfang), Abschüsse der Woche
		es = -1, ew = {}, ka = { d = -1, nr = 1, n = 0, b = 0 }, wk = { w = -1, k = 0 },
		-- Waffen-Meisterschaft (Abschüsse je Waffe, gewählter Lack je Waffe – fehlt er, gilt der beste), Kisten in Folge ohne Skin oder Hut
		mw = {}, ml = {}, pk = 0,
		pe = {}, -- private Runden: die zuletzt benutzten Einstellungen (Regelfelder.kurz; beim Lesen immer durch Regelfelder.sauber)
		pc = { b = 0, t = -1, h = 0, l = -1 }, -- Parcours der Lobby: eigene Bestzeit (Millisekunden, 0 = noch keine), Tag und beste Zeit dieses Tages, Tag der letzten kleinen Belohnung
		pv = { t = -1, c = 0, x = 0 }, -- private Runden: Coins und XP, die es heute (Tag t) schon gab
		fl = 0, -- Vorschuss (F.levelFluss): so viele Coins aus dem Paket des nächsten Levels sind schon geflossen
		zsa = "", -- zuletzt gespielte Spielart (dazu passt die getauschte Tagesaufgabe)
		ev = 1, -- Fassung der Erfolgs-Stufen (1 = mit den feinen Stufen aus F.ERFOLGE)
		sa = {}, -- Meisterschaft je Spielart: Punkte (dm, tdm, gg, bz, kl, rk, zm)
		lz = { g = -1, z = {} }, -- wie viele Matches dieses Menschen in der laufenden Runde bei den lernenden Bots schon zählten (Lernen.luau); so prägt niemand allein einen Stil
		bs = false, -- Besitzer-Menü benutzt (Besitzer.luau): Der echte Stand liegt in bsv, dieser hier zählt für keine Bestenliste
		auren = {}, aura = 0, schuesse = {}, schuss = 0, effekte = {}, effekt = 0, -- Zierde aus Zier.luau: gekaufte Auren, Schussfarben und Abschuss-Effekte ({["3"]=true}), dazu die getragene Nummer (0 = keine)
	}
end

local EINSTELLUNG: { [string]: number } = { mu = 4, ef = 4, gr = 3, geste = #Gesten.LISTE, ae = 1, mk = 1, mg = 2, mp = 1002001 } -- größter erlaubter Wert (mk, mg, mp: Minimap an/aus, Größe, Stelle, siehe client/Minikarte.luau)
local function flicken(p: any)
	local n: any = neu()
	Neuheiten.einraeumen(os.time())
	if type(p) ~= "table" then return n end
	local ohneSchritte = type(p.ew) ~= "table" -- Stand aus der Zeit vor den ersten Schritten
	local ohneStufen = type(p.ev) ~= "number" -- Stand aus der Zeit vor den feinen Erfolgs-Stufen
	local alteSammlung = type(p.sf) ~= "number" -- Stand aus der Zeit, als nur Skins und Hüte zur Sammlung zählten
	for k, v in n do
		if p[k] == nil or type(p[k]) ~= type(v) then p[k] = v end
	end
	for k, v in n.st do
		if type(p.st[k]) ~= "number" then p.st[k] = v end
	end
	-- verschachtelte Felder: fehlt etwas oder hat es die falsche Art, gilt der Startwert
	for _, feld in { "boxes", "bp", "bpq", "bpw", "offB", "gt", "ka", "wk", "ein", "pv", "pc" } do
		for k, v in n[feld] do
			if type(p[feld][k]) ~= type(v) then p[feld][k] = v end
		end
	end
	for _, k in F.KISTEN_ARTEN do
		local n0 = math.floor(p.boxes[k])
		p.boxes[k] = if n0 > 0 and n0 < math.huge then n0 else 0
	end
	p.bp.tok = math.max(0, math.floor(p.bp.tok))
	p.bp.z = if p.bp.z == true then true else nil
	if p.bpo ~= nil then -- offene Pass+-Stufen alter Saisons (robuxPass)
		local gut, zahl = {}, 0
		for s, x in if type(p.bpo) == "table" then p.bpo else {} do
			if type(s) == "string" and type(x) == "table" and type(x.cp) == "table" and type(x.tok) == "number" and x.tok == x.tok and x.tok > 0 then
				gut[s] = { tok = math.min(math.floor(x.tok), FD.PASS.stufen * FD.PASS.punkte), cp = x.cp }
				zahl += 1
			end
		end
		p.bpo = if zahl > 0 then gut else nil
	end
	p.pr = math.clamp(math.floor(p.pr), 0, FD.PRESTIGE.max)
	p.gems = math.max(0, math.floor(p.gems))
	p.kg = if p.kg == p.kg then math.clamp(math.floor(p.kg), 0, F.GLUECK.voll - 1) else 0
	-- Tagesgeschenk: nur ganze, endliche Zahlen; ein Tag in der Zukunft (beschädigter Stand) gilt als „noch nie abgeholt“
	p.gt.d = if p.gt.d == p.gt.d and math.abs(p.gt.d) ~= math.huge then math.floor(p.gt.d) else -1
	if p.gt.d > R.tagNr(os.time()) then p.gt.d = -1 end
	p.gt.s = if p.gt.s == p.gt.s then math.clamp(math.floor(p.gt.s), 0, #F.TAGESKISTE) else 0
	p.kn = if p.kn == p.kn then math.clamp(p.kn, -1, 3) else -1
	p.sm = if p.sm == p.sm then math.clamp(math.floor(p.sm), 0, #F.SAMMLER) else 0
	-- Inhalte der Tabellen: nur endliche Zahlen (beschädigte oder manipulierte Stände dürfen später keine Rechenfehler auslösen)
	local function zahlen(t: any)
		for k, v in t do
			if type(v) ~= "number" or v ~= v or math.abs(v) == math.huge then t[k] = 0 end
		end
	end
	zahlen(p.st)
	zahlen(p.ka)
	zahlen(p.pv)
	zahlen(p.pc)
	-- Zeiten, die niemand laufen kann, und Tage in der Zukunft (beschädigter Stand) gelten nicht
	local function zeit(ms: number): number return if ms >= Parcours.MINDEST * 1000 and ms <= Parcours.HOECHST * 1000 then math.floor(ms) else 0 end
	local heute = R.tagNr(os.time())
	p.pc.b, p.pc.h = zeit(p.pc.b), zeit(p.pc.h)
	p.pc.t = if p.pc.t <= heute and p.pc.h > 0 then math.floor(p.pc.t) else -1
	p.pc.l = if p.pc.l <= heute then math.floor(p.pc.l) else -1
	for k, max in EINSTELLUNG do
		local v = p.ein[k]
		if v ~= v or v ~= math.floor(v) or v < 0 or v > max then p.ein[k] = n.ein[k] end
	end
	zahlen(p.wk)
	zahlen(p.mw)
	for id, v in p.mw do p.mw[id] = math.max(0, v) end
	for id, v in p.ml do
		if type(v) ~= "number" or v ~= math.floor(v) or v < 0 or v > #F.MEISTER then p.ml[id] = nil end
	end
	p.fl = if p.fl == p.fl then math.clamp(math.floor(p.fl), 0, F.levelVorschuss((R.level(tonumber(p.xp) or 0)) + 1, 1)) else 0
	if not F.ART_ZAEHLER[p.zsa] then p.zsa = "" end
	p.pk = if p.pk == p.pk then math.clamp(math.floor(p.pk), 0, F.PECH) else 0
	p.es = if p.es == p.es and math.abs(p.es) ~= math.huge then math.floor(p.es) else -1
	p.ka.nr = math.clamp(math.floor(p.ka.nr), 1, #F.KURZ)
	p.wk.k = math.max(0, math.floor(p.wk.k))
	for _, feld in { "bpq", "bpw" } do
		local q = p[feld]
		zahlen(q.b)
		local ok = true
		for _, i in q.ids do
			if type(i) ~= "number" or i ~= i or math.abs(i) == math.huge then ok = false end
		end
		if not ok then p[feld] = n[feld] end
	end
	p.wf.blaster = true
	p.skins["0"] = true
	if type(p.bsv) ~= "table" then p.bsv = nil end
	p.bs = p.bsv ~= nil
	-- (D.SKINS: Einen Skin, den erst eine neuere Fassung kennt, behält man, getragen wird er hier nicht – die Seite „Skins“ ginge sonst nicht auf)
	if p.skin ~= 0 and not (D.SKINS[p.skin + 1] and p.skins[tostring(p.skin)]) then p.skin = 0 end
	if p.sprache ~= "auto" and not Sprache.gibt(p.sprache) then p.sprache = "" end -- leer = nie gewählt; zählt wie „auto“
	if p.hut ~= 0 and not (MD.HUETE[p.hut] and p.huete[tostring(p.hut)]) then p.hut = 0 end
	-- Auren und Schussfarben: Unsinn fliegt hinaus. Eine saubere Nummer, die diese Fassung nicht kennt, bleibt stehen: Nach einem Update laufen alte
	-- Server weiter, und wer dort hineingeht, behält so, was er auf einem neuen gekauft hat. Getragen wird nur, was es hier gibt und einem gehört.
	-- (Über 1000: Teile aus dem Laden gegen Robux. Die stehen nie im Spielstand, ihr Besitz kommt immer frisch von Roblox – Kauf.luau.)
	for sorte, s in Zier.SORTEN do
		local hat = p[s.besitz]
		for k, v in hat do
			local nr = if type(k) == "string" then tonumber(k) else nil
			if v ~= true or not nr or tostring(nr) ~= k or nr ~= math.floor(nr) or nr < 1 or nr > 1000 then hat[k] = nil end
		end
		p[s.wahl] = Zier.traegt(p, sorte)
	end
	p.coins = math.max(0, math.floor(p.coins))
	p.xp = math.max(0, math.floor(p.xp))
	if type(p.wp[1]) ~= "number" or not D.WAFFEN[p.wp[1]] or D.WAFFEN[p.wp[1]].gg then p.wp = n.wp end
	for i = 1, 7 do
		if type(p.wp[i]) ~= "number" then p.wp[i] = if i == 1 then 1 else 0 end
	end
	-- Wer schon früher gespielt hat, bekommt für längst Geschafftes keine Belohnungs-Flut; was noch fehlt, bleibt als Ziel offen
	if ohneSchritte and p.st.matches > 0 then
		for _, s in F.SCHRITTE do
			if F.schrittGeschafft(s.id, p, p.pr * 100 + (R.level(p.xp))) then p.ew[s.id] = true end
		end
	end
	-- Ebenso die neuen Erfolgs-Stufen: längst Übertroffenes gilt als geschafft, ohne Auszahlung. Die Erfolge von früher bleiben, wie sie sind.
	if ohneStufen then
		for _, a in F.ERFOLGE do
			if F.erfolgWert(a.k, p.st, p.pr * 100 + (R.level(p.xp))) >= a.v then p.ach[a.id] = true end
		end
	end
	-- Mit den Auren und Schussfarben braucht jede Sammler-Stufe mehr Teile. Was nach der alten Zählung schon erreicht, aber nicht abgeholt war, geht nicht verloren.
	if alteSammlung then
		local hat, alle = F.sammlung(function(i: number) return p.skins[tostring(i)] == true end, function(i: number) return p.huete[tostring(i)] == true end)
		local s = F.sammlerStufe(hat, alle, p.sm)
		while s and s.da do
			p.sm = s.nr
			p.boxes[s.art] += 1
			s = F.sammlerStufe(hat, alle, p.sm)
		end
	end
	zahlen(p.sa)
	for id, v in p.sa do p.sa[id] = math.max(0, math.floor(v)) end
	Ladenstand.flicken(p)
	Codelager.flicken(p)
	Freunde.flicken(p)
	return p
end

-- ---------- Sitzungssperre ----------
-- Immer nur ein Server darf den Stand eines Spielers schreiben. Beim Laden trägt sich dieser Server in den Stand ein
-- (Feld „sitz“: Kennung des Servers und Uhrzeit), bei jedem Speichern erneuert er den Eintrag, beim Gehen löscht er ihn.
-- Wechselt jemand schnell den Server, wartet der neue kurz auf das letzte Speichern des alten und übernimmt dann.
-- Der alte Server merkt beim nächsten Speichern, dass der Stand nicht mehr ihm gehört, und schreibt nichts mehr –
-- vorher konnte sein älterer Stand den neueren überschreiben (Coins, Kisten und Skins weg oder doppelt).
local SITZ = if game.JobId and game.JobId ~= "" then game.JobId else "s" .. os.time() .. "-" .. math.random(1, 1e9)
S.SPERRE = { alt = 300, warten = 3, versuche = 6 } -- Eintrag gilt 5 min (das Speichern alle 2 min erneuert ihn); 6-mal je 3 s warten, dann übernehmen
S.SITZ = SITZ
-- Sitzungsnummer: zählt bei jedem Laden um eins hoch und steht im Stand (Feld „sn“). Gespeichert wird nur, solange die Nummer im Speicher
-- noch die eigene ist. Das schützt auch dann, wenn der Eintrag „sitz“ schon wieder frei ist (der Spieler war inzwischen auf einem anderen
-- Server und ist dort gegangen) oder wenn jemand sofort auf denselben Server zurückkommt, während das letzte Speichern noch läuft.
local sitzNr: { [Player]: number } = {}
local gehend: { [Player]: boolean } = {} -- das Speichern zum Abschied hat begonnen: danach schreibt für diese Sitzung nichts anderes mehr
local unterwegs = 0 -- so viele Anfragen an den Speicher laufen gerade, auch beim Laden (der Server wartet beim Schließen darauf)
local schliesst = false -- der Server geht gerade zu
S.unterwegs = function(): number return unterwegs end

local function fremd(alt: any): boolean
	if type(alt) ~= "table" or type(alt.sitz) ~= "table" then return false end
	return alt.sitz.id ~= SITZ and os.time() - (tonumber(alt.sitz.t) or 0) < S.SPERRE.alt
end

-- Für wen gilt das Laden gerade? Wer während eines zähen Ladens geht und auf denselben Server zurückkommt, ist ein neuer Spieler. Käme die alte Anfrage
-- danach noch dran, zählte sie die Sitzungsnummer hoch, und die neue Sitzung dürfte nichts mehr speichern.
local aktuell: { [number]: Player } = {}

-- Ein Ladeversuch: trägt diesen Server ein und holt den Stand. Ergebnis: "ok" mit dem Stand, "besetzt" (ein anderer Server hält ihn), "weg" (er ist
-- gegangen und schon wieder da: nichts wurde geschrieben) oder "fehler".
-- übernehmen = auch dann nehmen, wenn ein anderer Server eingetragen ist
local function versuchLaden(sp: Player, uebernehmen: boolean): (string, any)
	local besetzt, weg, nr = false, false, 0
	unterwegs += 1 -- das Laden trägt eine Sperre ein: Ginge der Server mittendrin zu, bliebe sie stehen und der nächste wartete 18 s auf niemanden
	local ok, erg = pcall(function()
		return (lager :: DataStore):UpdateAsync("u" .. sp.UserId, function(alt: any)
			local wer = aktuell[sp.UserId]
			weg = wer ~= nil and wer ~= sp
			if weg then return nil end
			-- Hält ein anderer Server den Stand noch fest, wird nichts geschrieben (nil bricht ab)
			if fremd(alt) and not uebernehmen then
				besetzt = true
				return nil
			end
			besetzt = false
			local n: any = if type(alt) == "table" then alt else {}
			n.sitz = { id = SITZ, t = os.time() }
			nr = (tonumber(n.sn) or 0) + 1
			if nr ~= nr or nr > 9e15 then nr = 1 end
			n.sn = nr
			return n
		end)
	end)
	unterwegs -= 1
	if not ok then return "fehler", erg end
	if weg then return "weg", nil end
	if besetzt then return "besetzt", nil end
	geladen[sp] = true
	sitzNr[sp] = nr
	return "ok", erg
end
-- Eintrag wieder freigeben (der Spieler ist gegangen, bevor sein Stand da war), sonst müsste der nächste Server darauf warten
local function freigeben(sp: Player)
	local nr = sitzNr[sp]
	if geladen[sp] and lager then
		unterwegs += 1
		pcall(function()
			(lager :: DataStore):UpdateAsync("u" .. sp.UserId, function(alt: any)
				if type(alt) ~= "table" or type(alt.sitz) ~= "table" or alt.sitz.id ~= SITZ or (tonumber(alt.sn) or 0) ~= nr then return nil end
				alt.sitz = nil
				return alt
			end)
		end)
		unterwegs -= 1
	end
	geladen[sp] = nil
	sitzNr[sp] = nil
end

-- Laden misslungen: Der Spieler spielt mit einem leeren Stand, der nie gespeichert wird. Seine Matches werden mitgeschrieben, das Laden wird
-- später wiederholt – klappt es, gilt wieder der echte Stand und die Matches dieser Zeit werden darauf nachgetragen.
S.NACHLADEN = { 20, 40, 60, 120 } -- Sekunden bis zum nächsten Versuch (danach immer der letzte Wert)
S.nachgeholt = nil :: ((Player) -> ())? -- der echte Stand kam verspätet: Main zieht die Figur um
type Spaeter = { matches: { any }, laeuft: boolean }
local spaeter: { [Player]: Spaeter } = {}
-- Die Antwort eines Ladeversuchs übernehmen, während der Ersatz-Stand gilt. Direkt nach versuchLaden rufen, ohne Warten dazwischen:
-- Ab dort gilt der Stand als geladen, und ein Speichern schriebe sonst den Ersatz-Stand über den echten.
local function eintreffen(sp: Player, e: Spaeter, wie: string, erg: any): boolean
	e.laeuft = false
	if wie ~= "ok" then return false end
	if spaeter[sp] ~= e then -- inzwischen gegangen
		freigeben(sp)
		return false
	end
	spaeter[sp] = nil
	local sprache = if staende[sp] then staende[sp].sprache else ""
	staende[sp] = flicken(erg)
	if sprache ~= "" then staende[sp].sprache = sprache end -- in der Zwischenzeit gewählt
	for _, m in e.matches do S.abrechnen(sp, m) end
	return true
end
local function einholen(sp: Player): boolean
	local e = spaeter[sp]
	if not e or e.laeuft then return false end
	e.laeuft = true
	return eintreffen(sp, e, versuchLaden(sp, false))
end
local function wiederDa(sp: Player, zahl: number)
	Netz.holen("Meldung"):FireClient(sp, if zahl > 0 then "Dein Spielstand ist wieder da – deine Matches von eben sind eingetragen." else "Dein Spielstand ist wieder da – ab jetzt wird gespeichert.", true)
	S.senden(sp)
	local nachgeholt = S.nachgeholt
	if nachgeholt then task.spawn(nachgeholt, sp) end
	S.speichern(sp)
	Kaufbeleg.da(sp)
end
local function nachladen(sp: Player)
	local e = spaeter[sp]
	local i = 0
	while true do
		i += 1
		task.wait(S.NACHLADEN[math.min(i, #S.NACHLADEN)])
		if not sp.Parent or spaeter[sp] ~= e then return end
		if einholen(sp) then
			wiederDa(sp, #e.matches)
			return
		end
	end
end

-- Antwortet der Speicher einfach nicht (kein Fehler, nur Stille), wartet niemand ewig ohne Figur: Nach „hinweis“ Sekunden kommt eine Meldung,
-- nach „grenze“ Sekunden je Versuch der Ersatz-Stand. Der Versuch läuft weiter, seine späte Antwort wird übernommen; ein zweiter beginnt bis dahin nicht.
S.GEDULD = { hinweis = 8, grenze = 12 }
local function versuchMitGrenze(sp: Player, uebernehmen: boolean): (string, any)
	local faden = coroutine.running()
	local e: Spaeter = { matches = {}, laeuft = true }
	local fertig, zaeh, wartet = false, false, false
	local wie, erg = "", nil :: any
	task.spawn(function()
		local w, x = versuchLaden(sp, uebernehmen)
		if zaeh then
			if eintreffen(sp, e, w, x) then
				wiederDa(sp, #e.matches)
			elseif spaeter[sp] == e then
				nachladen(sp)
			end
			return
		end
		fertig, wie, erg = true, w, x
		if wartet then task.spawn(faden) end -- weckt S.laden sofort, ohne ein Bild zu warten
	end)
	if not fertig then
		task.delay(S.GEDULD.grenze, function()
			if fertig or zaeh then return end
			zaeh = true
			task.spawn(faden)
		end)
		wartet = true
		coroutine.yield()
	end
	if zaeh then return "zaeh", e end
	return wie, erg
end

-- So viele Abschiede (letztes Speichern) laufen je Spieler gerade: Kommt jemand sofort auf denselben Server zurück, wartet das Laden darauf.
-- Sonst läse es den älteren Stand und das noch laufende Speichern würde verworfen (das letzte Match wäre weg).
local abschied: { [number]: number } = {}

function S.laden(sp: Player)
	local warteBis = os.clock() + 20
	while (abschied[sp.UserId] or 0) > 0 and os.clock() < warteBis and sp.Parent do task.wait(0.1) end
	if sp.Parent then aktuell[sp.UserId] = sp end -- erst jetzt: Der Abschied eben durfte seinen Stand noch holen und Matches nachtragen
	local daten, wiederholen = nil, false
	local offen: Spaeter? = nil -- ein Versuch, auf den niemand mehr wartet
	if lager then
		task.delay(S.GEDULD.hinweis, function()
			if sp.Parent and not staende[sp] and not schliesst then
				Netz.holen("Meldung"):FireClient(sp, "Dein Spielstand lädt noch. Einen Moment bitte …", true)
			end
		end)
		local fehler, belegt = 0, 0
		wiederholen = true
		while true do
			-- nach der Wartezeit wird ein Eintrag eines anderen Servers übernommen
			local wie, erg = versuchMitGrenze(sp, belegt >= S.SPERRE.versuche)
			if wie == "ok" then
				daten = erg
				break
			elseif wie == "zaeh" then
				warn("[Blechduell] Laden dauert zu lange – weiter mit dem Ersatz-Stand")
				offen = erg
				break
			elseif wie == "weg" then
				break
			elseif wie == "besetzt" then
				belegt += 1
				task.wait(S.SPERRE.warten)
			else
				fehler += 1
				warn("[Blechduell] Laden fehlgeschlagen (Versuch " .. fehler .. "):", erg)
				-- In Studio ohne freigegebenen API-Zugriff hilft Wiederholen nicht: nicht 5 Sekunden Ladezeit verschwenden
				local meldung = string.lower(tostring(erg))
				if game:GetService("RunService"):IsStudio() and (string.find(meldung, "studio", 1, true) or string.find(meldung, "api services", 1, true)) then
					wiederholen = false
					break
				end
				if fehler >= 3 then break end
				task.wait(1.5 * fehler)
			end
			if not sp.Parent then break end
		end
	end
	if not sp.Parent or schliesst then
		freigeben(sp) -- schon wieder gegangen, bevor der Stand da war, oder der Server geht zu
		return
	end
	staende[sp] = flicken(daten)
	if wiederholen and not geladen[sp] then
		spaeter[sp] = offen or { matches = {}, laeuft = false }
		Netz.holen("Meldung"):FireClient(sp, "Dein Spielstand lädt gerade nicht. Spiel ruhig los – deine Matches werden nachgetragen, sobald es klappt.", false)
		if not offen then task.spawn(nachladen, sp) end -- sonst geht es weiter, wenn die Antwort da ist (versuchMitGrenze)
	end
	S.senden(sp)
	Kauf.da(sp)
	if S.gespeichert(sp) then Kaufbeleg.da(sp) end
end

-- frei = true: Der Spieler geht, der Eintrag dieses Servers wird gelöscht (der nächste Server muss nicht warten)
-- Ergebnis: true = steht jetzt sicher im Speicher (Kaufbeleg.luau bestätigt einen Kauf erst dann; vor einem Serverwechsel fragen!)
function S.speichern(sp: Player, frei: boolean?): boolean
	local p = staende[sp]
	-- Nur speichern, wenn das Laden geklappt hat – sonst würde ein leerer Stand den echten überschreiben
	if not p or not lager or not geladen[sp] then return false end
	-- Das Speichern zum Abschied läuft genau einmal; danach (und währenddessen) schreibt für diese Sitzung nichts anderes mehr –
	-- sonst trüge ein verspäteter Versuch den Server wieder ein und der nächste Server müsste darauf warten
	if gehend[sp] then return false end
	if frei then gehend[sp] = true end
	local nr = sitzNr[sp] or 0
	unterwegs += 1
	local fertig, verloren = false, false
	local kaeufe: { string }? = nil -- Kaufnummern, die mit diesem Schreiben in den Speicher gehen (nil = nichts geschrieben)
	-- bis zu dreimal versuchen (kurze Ausfälle des Dienstes gehen vorbei), beim Abschied fünfmal: danach gibt es keine zweite Gelegenheit
	local versuche = if frei then 5 else 3
	for versuch = 1, versuche do
		if not frei and gehend[sp] then break end
		local ok, f = pcall(function()
			(lager :: DataStore):UpdateAsync("u" .. sp.UserId, function(alt: any)
				-- Ein anderer Server hat den Stand übernommen (der Spieler ist längst dort) oder der Stand wurde inzwischen
				-- neu geladen (andere Sitzungsnummer): nichts schreiben
				if type(alt) == "table" and ((type(alt.sitz) == "table" and alt.sitz.id ~= SITZ) or (tonumber(alt.sn) or 0) ~= nr) then
					verloren = true
					return nil
				end
				verloren, kaeufe = false, nil
				-- Der Spieler ist inzwischen gegangen: Dieses Zwischenspeichern kam zu spät (Roblox liest und schreibt nacheinander, der Abschied
				-- kann es überholen). Schriebe es noch, stünde die Sperre wieder da und der nächste Server wartete 18 s auf niemanden.
				if not frei and (gehend[sp] or staende[sp] ~= p) then return nil end
				p.sitz = if frei then nil else { id = SITZ, t = os.time() }
				p.sn = nr
				kaeufe = Kaufbeleg.mitgeschrieben(p)
				return p
			end)
		end)
		if ok then
			fertig = true
			break
		end
		warn("[Blechduell] Speichern fehlgeschlagen (Versuch " .. versuch .. "):", f)
		if versuch < versuche then task.wait(1 + versuch) end
	end
	unterwegs -= 1
	local da = fertig and not verloren and kaeufe ~= nil
	if da then Kaufbeleg.geschrieben(p, kaeufe :: { string }) end
	if fertig and verloren then
		geladen[sp] = nil
		warn("[Blechduell] Spielstand von " .. sp.Name .. " gehört inzwischen einer anderen Sitzung – hier wird nicht mehr gespeichert")
		if sp.Parent and not frei then
			Netz.holen("Meldung"):FireClient(sp, "Dein Spielstand läuft inzwischen auf einem anderen Server – hier wird nichts mehr gespeichert.", false)
		end
	elseif not fertig and not frei and not gehend[sp] and sp.Parent then
		Netz.holen("Meldung"):FireClient(sp, "Speichern hat gerade nicht geklappt – das Spiel versucht es gleich noch einmal.", false)
	end
	return da
end

function S.von(sp: Player)
	return staende[sp]
end

-- Gehört der Stand diesem Server und wird gespeichert? (nur dann zählt er für die Bestenliste)
function S.gespeichert(sp: Player): boolean
	return lager ~= nil and geladen[sp] == true
end
-- Was er gerade trägt, gekaufte Teile eingerechnet (Ladenstand.luau): dafür nie p.skin oder p.hut nehmen
function S.kleid(sp: Player): Ladenstand.Kleid
	return Ladenstand.kleid(sp, staende[sp] or {})
end

-- Wird vor dem letzten Speichern gerufen (Main: das Erspielte eines laufenden Matches gutschreiben)
S.vorGehen = nil :: ((Player) -> ())?
S.nachGehen = nil :: ((Player, any) -> ())? -- nach dem letzten Speichern (Bestenliste: letzte Werte eintragen)
-- Der Spieler geht oder der Server schließt: Lohn gutschreiben, notfalls den Stand doch noch holen, speichern und freigeben
function S.verabschieden(sp: Player, schluss: boolean?)
	local id = sp.UserId
	abschied[id] = (abschied[id] or 0) + 1
	local vor = S.vorGehen
	if vor then
		local ok, f = pcall(vor, sp)
		if not ok then warn("[Blechduell] Gutschrift beim Gehen fehlgeschlagen:", f) end
	end
	local e = spaeter[sp]
	if e and #e.matches > 0 then
		unterwegs += 1
		if not e.laeuft then einholen(sp) end
		local bis = os.clock() + 10
		while e.laeuft and os.clock() < bis do task.wait(0.1) end
		unterwegs -= 1
	end
	S.speichern(sp, true)
	abschied[id] -= 1
	if abschied[id] <= 0 then abschied[id] = nil end
	local nach, p = S.nachGehen, staende[sp]
	if nach and p and geladen[sp] and not schluss then
		unterwegs += 1
		pcall(nach, sp, p)
		unterwegs -= 1
	end
end

-- Gesamtlevel = Prestige × 100 + Level: daran hängen Rang und Daily-Code (wie im Browser-Spiel)
local function gesamtLevel(p: any): number
	return (p.pr or 0) * 100 + (R.level(p.xp))
end

-- Level für Sperren (Waffen, Aufsätze, Daily-Code): das Gesamtlevel, damit nach einem Prestige nichts wieder zugeht
function S.level(sp: Player): number
	local p = staende[sp]
	return if p then gesamtLevel(p) else 1
end

S.gesamtLevel = gesamtLevel

-- Die zuletzt in der Lobby benutzte Geste macht man auch auf dem Siegertreppchen (nur, was das Level hergibt)
function S.gesteMerken(sp: Player, nr: number)
	local p = staende[sp]
	if p then p.ein.geste = nr end
end
function S.geste(sp: Player): string
	local p = staende[sp]
	local nr = if p then math.floor(p.ein.geste) else 2
	return Gesten.LISTE[if p and nr >= 1 and Gesten.offen(nr, gesamtLevel(p)) then nr else 2].id
end

local function sagen(sp: Player, text: string, gut: boolean?)
	Netz.holen("Meldung"):FireClient(sp, text, gut ~= false)
end

local function zaehl(p: any, k: string, v: number)
	p.st[k] = (p.st[k] or 0) + v
end

-- Blech-Pass: jede Saison (Kalendermonat) beginnt bei 0. Was vom alten Pass noch nicht abgeholt war, wird dabei gutgeschrieben –
-- niemand verliert Erspieltes, nur weil er am Monatsletzten nicht mehr auf „Alles abholen“ gedrückt hat.
local geben: (p: any, r: any) -> ()
local saisonText: { [any]: string } = setmetatable({}, { __mode = "k" }) :: any -- was gutgeschrieben wurde: steht bis zum Verlassen im Profil (Meldung und Pass-Seite)
-- Skin und Teil des Monats nachreichen: Wer die Stufe schon abgeholt hat, das Teil aber nicht besitzt, hat sie auf einem Server mit älterer Fassung geholt
-- (beim Drachenfürsten: bevor es ihn gab; beim Monatswechsel: während noch alte Server liefen). Genau einmal: Danach gehört es ihm.
-- Was er auf der Stufe damals bekommen hat, bleibt ihm.
local function passTeileNach(p: any)
	local B = p.bp
	local texte: { string } = {}
	local function nach(spur: string, stufe: number, weg: any, wo: string)
		local r = if weg[tostring(stufe)] then F.passLohn(spur, stufe, nil, B.s) else nil
		if not r or r.k ~= "i" or F.passBesitz(p)(r.i, r.t) then return end
		local teil = { k = "i", t = r.t, i = r.i }
		geben(p, teil)
		table.insert(texte, "Neu im " .. wo .. ", Stufe " .. stufe .. ": " .. F.lohnText(teil) .. " gehört jetzt dir.")
	end
	nach("f", F.PASS_MITTE, B.cf, "Blech-Pass")
	if B.own then nach("p", FD.PASS.stufen, B.cp, "Pass+") end
	if #texte > 0 then saisonText[p] = table.concat(texte, " · ") end
end
-- So viele ungeöffnete Kisten hat er, alle Arten zusammen
local function kistenZahl(p: any): number
	local n = 0
	for _, art in F.KISTEN_ARTEN do n += p.boxes[art] or 0 end
	return n
end
-- Was seit `vor` (Coins, Juwelen, Kisten) dazugekommen ist, als Text. teile = Namen der Skins und anderen Teile, die dabei waren (reiheZahlen)
local function zuwachs(p: any, vor: { any }, teile: { string }): string
	local was: { string } = table.clone(teile)
	if p.coins > vor[1] then table.insert(was, "+" .. F.punkte(p.coins - vor[1]) .. " Coins") end
	if p.gems > vor[2] then table.insert(was, "+" .. F.punkte(p.gems - vor[2]) .. " Juwelen") end
	local k = kistenZahl(p) - vor[3]
	if k > 0 then table.insert(was, "Kisten: " .. k) end
	return table.concat(was, " · ")
end
-- Alle offenen Stufen einer Reihe gutschreiben. saison = zu welcher sie gehört (deren Skin und Teil gibt es), tok = Pass-Punkte, weg = schon abgeholt.
-- Gibt die Anzahl zurück, die Namen neuer Teile kommen in `teile`
local function reiheZahlen(p: any, spur: string, saison: string, tok: any, weg: any, alt: boolean, ohneZufall: boolean, teile: { string }): number
	local n = 0
	for stufe = 1, F.passStufe(tonumber(tok) or 0) do
		local r = F.passLohn(spur, stufe, alt, saison)
		if r and not (weg and weg[tostring(stufe)]) then
			if ohneZufall then r = Verkauf.ohneZufall(r) end
			r = F.passGewinn(r, F.passBesitz(p))
			geben(p, r)
			if r.k == "i" then table.insert(teile, F.lohnText({ k = "i", t = r.t, i = r.i })) end
			n += 1
		end
	end
	return n
end
local function pass(p: any): any
	local s = F.saison(os.time())
	passTeileNach(p)
	if p.bp.s ~= s then
		local alt = p.bp
		p.bp = { s = s, own = false, tok = 0, cf = {}, cp = {} }
		local vor, teile = { p.coins, p.gems, kistenZahl(p) }, {} :: { string }
		local n = reiheZahlen(p, "f", alt.s, alt.tok, alt.cf, F.passAlt(alt), false, teile)
		if alt.own then
			n += reiheZahlen(p, "p", alt.s, alt.tok, alt.cp, F.passAlt(alt), alt.z == true and Verkauf.an(), teile)
		elseif Verkauf.an() then
			-- Vielleicht gehört ihm der Pass für Robux: Das weiß nur Roblox. Bis zur Antwort bleiben die offenen Stufen liegen (robuxPass)
			local offen = false
			for stufe = 1, F.passStufe(tonumber(alt.tok) or 0) do
				if not (alt.cp and alt.cp[tostring(stufe)]) then offen = true end
			end
			if offen then
				p.bpo = p.bpo or {}
				p.bpo[alt.s] = { tok = math.min(alt.tok, FD.PASS.stufen * FD.PASS.punkte), cp = alt.cp }
			end
		end
		if n > 0 then saisonText[p] = "Neue Saison! Offene Pass-Belohnungen gutgeschrieben: " .. zuwachs(p, vor, teile) end
		p.bp.z = alt.z
	end
	return p.bp
end

-- ---------- Pass+ für Robux (Kauf.luau): Im Spielstand steht nie, wem er gehört ----------
-- Gehört ihm der Pass, und muss Roblox bei ihm ohne Zufall auskommen? Dann stehen in seiner Pass+-Reihe feste Coins statt Kisten (bp.z).
-- Offene Stufen alter Saisons (bpo) werden ausgezahlt, sobald eine frische Antwort da ist – oder verworfen, wenn er ihn nicht hat.
local function robuxPass(sp: Player, p: any)
	if not Verkauf.an() then return end
	local B, hat, sperre = pass(p), Kauf.gehoert(sp), Kauf.gesperrt(sp)
	if hat == false then B.z = nil elseif hat and sperre ~= nil then B.z = if sperre then true else nil end
	if not p.bpo or hat == nil then return end
	local alter = if hat then Kauf.FRISCH else 60
	if not Kauf.frisch(sp, alter) then return Kauf.auffrischen(sp, alter) end
	if not hat then
		-- Bis zehn Minuten nach dem Monatswechsel warten: Ein Kauf auf der Webseite kommt beim laufenden Server verspätet an
		if not Kauf.wartet(sp) and not p.bpo[F.saison(os.time() - 600)] then p.bpo = nil end
	elseif sperre ~= nil then
		local vor, teile = { p.coins, p.gems, kistenZahl(p) }, {} :: { string }
		local alles = p.bpo
		p.bpo = nil
		for s, x in alles do reiheZahlen(p, "p", s, x.tok, x.cp, false, sperre, teile) end
		sagen(sp, "Offene Pass+-Belohnungen gutgeschrieben: " .. zuwachs(p, vor, teile))
	end
end
-- Darf er gerade keine Kisten für Coins oder Juwelen bekommen? Nur Käufer des Robux-Passes, bei denen Roblox bezahlten Zufall sperrt
-- (oder noch nichts dazu gesagt hat). Erspielte Kisten bleiben.
local function ohneKisten(sp: Player, p: any): boolean
	if not Verkauf.an() or not (pass(p).z or (Kauf.gehoert(sp) and Kauf.gesperrt(sp) ~= false)) then return false end
	-- Noch keine Antwort von Roblox: nicht behaupten, es ginge mit diesem Konto nie
	sagen(sp, if not pass(p).z and Kauf.gesperrt(sp) == nil then Kauf.AUSFALL else "Kisten kannst du mit deinem Konto nicht kaufen. Erspielte Kisten gehören dir weiter.", false)
	return true
end

-- Über Stufe 50 bringt jede volle Stufe eine Blechkiste (F.passBonus)
local function passPunkte(p: any, v: number): number
	local B = pass(p)
	local vor, bonus = F.passStufe(B.tok), F.passBonus(B.tok)
	B.tok += math.max(0, math.floor(v))
	p.boxes[F.PASS_BONUS] += F.passBonus(B.tok) - bonus
	return F.passStufe(B.tok) - vor
end

-- Aufgaben, die es in der Roblox-Fassung nicht geben kann (Bots haben hier keine wählbare Stärke): Es rückt die nächste derselben Stufe nach.
local GEHT_NICHT = { hardWins = true }
local function spielbar(ids: { number }, liste: { any }): { number }
	local aus = {}
	for _, i in ids do
		local n = 0
		while GEHT_NICHT[liste[i + 1].k] and n < #liste do
			local stufe = liste[i + 1].t
			repeat i = (i + 1) % #liste until liste[i + 1].t == stufe
			n += 1
		end
		table.insert(aus, i)
	end
	return aus
end
-- Tages- und Wochenaufgaben auf den heutigen Stand bringen (Wechsel um 0 Uhr Weltzeit bzw. Montag)
local function aufgaben(p: any)
	local tag = R.tagNr(os.time())
	if p.bpq.d ~= tag then
		local b = {}
		for _, q in FD.TAGES do b[q.k] = p.st[q.k] or 0 end
		p.bpq = { d = tag, ids = spielbar(F.tagesAufgaben(tag), FD.TAGES), b = b, done = {} }
	end
	local w = F.wocheNr(tag)
	if p.bpw.w ~= w then
		local b = {}
		for _, q in FD.WOCHEN do b[q.k] = p.st[q.k] or 0 end
		p.bpw = { w = w, ids = spielbar(F.wochenAufgaben(w), FD.WOCHEN), b = b, done = {} }
	end
	if p.wk.w ~= w then p.wk = { w = w, k = 0 } end
	-- Kurz-Aufgabe: jeden Tag von vorn, eine nach der anderen
	if p.st.matches >= F.KURZ_AB and p.ka.d ~= tag then
		local nr = tag % #F.KURZ + 1
		p.ka = { d = tag, nr = nr, n = 0, b = p.st[F.KURZ[nr].k] or 0 }
	end
end
-- Die laufende Kurz-Aufgabe (nil: noch keine) und wie weit sie ist; ihren Lohn sagt F.kurzLohn
local function kurz(p: any): (any, number)
	if p.st.matches < F.KURZ_AB or p.ka.d < 0 then return nil, 0 end
	local q = F.KURZ[p.ka.nr]
	return q, math.clamp((p.st[q.k] or 0) - p.ka.b, 0, q.v)
end
local function aufgabeStand(p: any, Q: any, q: any): number
	return math.clamp((p.st[q.k] or 0) - (Q.b[q.k] or 0), 0, q.v)
end
local function hatSkin(p: any): (number) -> boolean
	return function(i: number): boolean
		return p.skins[tostring(i)] == true
	end
end
-- Eine Belohnung gutschreiben (Coins, Juwelen, Pass-Punkte, Kiste, Skin, Hut, Aura, Schussfarbe). dazu = was es mit dem Teil zusammen gibt (Passmonat.luau)
function geben(p: any, r: any)
	if r.k == "c" then
		p.coins += r.v
	elseif r.k == "gem" then
		p.gems += r.v
	elseif r.k == "tok" then
		passPunkte(p, r.v)
	elseif r.k == "box" then
		p.boxes[r.b] += (r.n or 1)
	elseif r.k == "i" then
		local z = Zier.SORTEN[F.ZIER_SORTE[r.t]] -- Aura oder Schussfarbe
		if z then p[z.besitz][tostring(r.i)] = true elseif r.t == "h" then p.huete[tostring(r.i)] = true else p.skins[tostring(r.i)] = true end
		if r.dazu then geben(p, r.dazu) end
	end
end
local function aufgabenLohn(q: any): string
	local a = {}
	if q.c then table.insert(a, q.c .. " Coins") end
	if q.g then table.insert(a, q.g .. " Juwelen") end
	if q.b then table.insert(a, FD.KISTEN[q.b].n) end
	return table.concat(a, " + ")
end
-- Erledigte Aufgaben auszahlen – jede genau einmal. Ergebnis: Liste der Namen (für die Anzeige am Matchende)
local function aufgabenPruefen(p: any): { string }
	aufgaben(p)
	local fertig = {}
	for _, x in { { p.bpq, FD.TAGES, "" }, { p.bpw, FD.WOCHEN, "Woche: " } } do
		local Q, liste = x[1], x[2]
		for _, i in Q.ids do
			local q = liste[i + 1]
			if q and not Q.done[tostring(i)] and aufgabeStand(p, Q, q) >= q.v then
				Q.done[tostring(i)] = true
				passPunkte(p, q.tk)
				if q.c then p.coins += q.c end
				if q.g then p.gems += q.g end
				if q.b then p.boxes[q.b] += 1 end
				table.insert(fertig, x[3] .. q.n .. "  (+" .. aufgabenLohn(q) .. ")")
			end
		end
	end
	local q, ist = kurz(p)
	if q and ist >= q.v then
		local c, punkte = F.kurzLohn(q, p.ka.n)
		p.coins += c
		passPunkte(p, punkte)
		p.ka.n += 1
		p.ka.nr = p.ka.nr % #F.KURZ + 1
		p.ka.b = p.st[F.KURZ[p.ka.nr].k] or 0
		table.insert(fertig, q.n .. "  (+" .. aufgabenLohn({ c = c }) .. ")")
	end
	return fertig
end

-- Tagesaufgabe tauschen (einmal am Tag gratis, p.bpq.t): Welche käme für Aufgabe i? Die nächste derselben Stufe, die in der zuletzt gespielten
-- Spielart vorankommt, heute noch nicht gezogen und noch nicht erfüllt ist. nil = kein Tausch möglich.
local function tauschZiel(p: any, i: any): number?
	local Q = p.bpq
	local platz = table.find(Q.ids, i)
	local q = if platz then FD.TAGES[i + 1] else nil
	if Q.t or not q or Q.done[tostring(i)] then return nil end
	local n: number = i
	for _ = 1, #FD.TAGES - 1 do
		n = (n + 1) % #FD.TAGES
		local x = FD.TAGES[n + 1]
		if x.t == q.t and not GEHT_NICHT[x.k] and not table.find(Q.ids, n) and F.aufgabePasst(x.k, p.zsa) and aufgabeStand(p, Q, x) < x.v then return n end
	end
	return nil
end

-- Erste Schritte: Geschafftes genau einmal belohnen. Die Einblendung beim Spieler entsteht aus dem Profil (S.senden), nicht aus einer Meldung.
local function schrittGeben(p: any, s: any)
	if p.ew[s.id] then return end
	p.ew[s.id] = true
	p.coins += s.c
	if s.b then p.boxes[s.b] += 1 end
end
local function schrittePruefen(p: any)
	for _, s in F.SCHRITTE do
		if not p.ew[s.id] and F.schrittGeschafft(s.id, p, gesamtLevel(p)) then schrittGeben(p, s) end
	end
end
-- Etwas ist mitten im Spiel passiert ("stimme", "abschuss"): Der Schritt zählt sofort, nicht erst am Matchende
function S.ereignis(sp: Player, id: string)
	local p = staende[sp]
	if not p or p.ew[id] then return end
	for _, s in F.SCHRITTE do
		if s.id == id then
			schrittGeben(p, s)
			S.senden(sp)
			return
		end
	end
end

-- Merkmale am Spieler (Anzeige am Namen und in der Punktetafel) und „leaderstats“ für die Spielerliste von Roblox
local function merkmale(sp: Player, p: any, level: number, rang: any)
	for k, v in { Level = level, Prestige = p.pr, Rang = rang.n, RangFarbe = rang.c, Meister = F.spielartBeste(p.sa) } :: { [string]: any } do
		if sp:GetAttribute(k) ~= v then sp:SetAttribute(k, v) end
	end
	local da = sp:FindFirstChild("leaderstats")
	local ls: Instance = da or Instance.new("Folder")
	if not da then
		ls.Name = "leaderstats"
		for _, n in { "Level", "Abschüsse" } do
			local w = Instance.new("IntValue")
			w.Name = n
			w.Parent = ls
		end
		ls.Parent = sp
	end
	local a, b = ls:FindFirstChild("Level") :: IntValue?, ls:FindFirstChild("Abschüsse") :: IntValue?
	if a and a.Value ~= level then a.Value = level end
	if b and b.Value ~= p.st.kills then b.Value = p.st.kills end
end

-- Sicht des Spielers auf seinen Stand (alles, was das Menü braucht)
function S.senden(sp: Player)
	local p = staende[sp]
	if not p then return end
	Neuheiten.einraeumen(os.time())
	Neuheiten.sammler(p)
	aufgaben(p)
	robuxPass(sp, p)
	local B = pass(p)
	local an = Verkauf.an()
	local l, cur, need = R.level(p.xp)
	local gl = gesamtLevel(p)
	local liste = {}
	for _, x in { { p.bpq, FD.TAGES, false }, { p.bpw, FD.WOCHEN, true } } do
		for _, i in x[1].ids do
			local q = x[2][i + 1]
			if q then table.insert(liste, { n = q.n, v = q.v, ist = aufgabeStand(p, x[1], q), fertig = x[1].done[tostring(i)] == true, lohn = aufgabenLohn(q), punkte = q.tk, woche = x[3], stufe = q.t, modus = F.AUFGABE_ART[q.k], id = i, tausch = not x[3] and tauschZiel(p, i) ~= nil }) end
		end
	end
	local tag = R.tagNr(os.time())
	local angebote = {}
	for _, o in F.angebote(tag) do
		table.insert(angebote, { id = o.id, n = o.n, d = o.d, cost = o.cost, old = o.old, tag = o.tag, gekauft = p.offB.d == tag and p.offB.l[o.id] == true })
	end
	local jetzt = os.time()
	local gs = F.tagesKiste(p.gt.d, p.gt.s, R.tagNr(jetzt))
	local geschenk = { da = gs.da, tag = gs.tag, art = gs.art, rest = 86400 - jetzt % 86400 }
	merkmale(sp, p, l, R.rang(gl))
	-- Einstieg: erste Schritte mit dem nächsten Ziel, danach die Kurz-Aufgabe
	local schritte, erledigt, naechster = {}, 0, nil :: number?
	for i, s in F.SCHRITTE do
		local fertig = p.ew[s.id] == true
		if fertig then erledigt += 1 elseif not naechster then naechster = i end
		schritte[i] = { id = s.id, n = s.n, t = s.t, lohn = aufgabenLohn(s), fertig = fertig }
	end
	local q, ist = kurz(p)
	local kurzC, kurzP = 0, 0
	if q then kurzC, kurzP = F.kurzLohn(q, p.ka.n) end
	local paket: any = {
		serie = { tag = gs.tag, stufe = p.gt.s, geholt = not gs.da, coins = F.SERIE_COINS[gs.tag] },
		ersterSieg = { offen = p.es ~= tag, bonus = F.ERSTER_SIEG },
		einsteiger = { schritte = schritte, erledigt = erledigt, naechster = naechster },
		kurz = if q then { n = q.n, v = q.v, ist = ist, lohn = aufgabenLohn({ c = kurzC }), punkte = kurzP, geschafft = p.ka.n, max = F.KURZ_MAX } else nil,
		fl = p.fl,
		nachladen = spaeter[sp] ~= nil,
		besitzer = if Besitzer.ist(sp) then true else nil, besitzerAktiv = if Besitzer.ist(sp) then p.bs else nil, lernen = if Besitzer.ist(sp) then Besitzer.lernen() else nil,
		codes = if Besitzer.ist(sp) then Codelager.uebersicht() else nil, ladenListe = if Besitzer.ist(sp) then Ladenpruefung.uebersicht() else nil,
		jetzt = jetzt, freunde = Freunde.profil(sp, p),
		ohneSpeicher = not (lager ~= nil and geladen[sp] == true), coins = p.coins, gems = p.gems, xp = p.xp, level = l, cur = cur, need = need, rang = R.rang(gl).n, rangFarbe = R.rang(gl).c,
		wf = p.wf, auf = p.auf, wp = p.wp, weste = p.weste, helm = p.helm, skins = p.skins, skin = p.skin, huete = p.huete, hut = p.hut, sprache = p.sprache, ein = p.ein, st = p.st, ach = p.ach,
		auren = p.auren, aura = p.aura, schuesse = p.schuesse, schuss = p.schuss, effekte = p.effekte, effekt = p.effekt,
		daily = if gl >= R.DAILY_LEVEL then R.dailyCode(os.time()) else nil, dailyDa = p.dly == R.tagNr(os.time()),
		sa = p.sa,
		mw = p.mw, ml = p.ml, pech = p.pk, boxes = p.boxes, glueck = p.kg, geschenk = geschenk, sammler = p.sm, pr = p.pr, gesamt = gl, prestigeGeht = p.xp >= R.xpMax() and p.pr < FD.PRESTIGE.max,
		neuSaison = saisonText[p],
		pass = { tok = B.tok, stufe = F.passStufe(B.tok), own = B.own or Kauf.gehoert(sp) == true, alt = F.passAlt(B), cf = B.cf, cp = B.cp, s = B.s, tage = F.saisonTage(os.time()),
			saison = if an then B.own else nil, robux = Kauf.stand(sp), ersatz = if an then B.z else nil }, aufgaben = liste, angebote = angebote,
		shop = { tag = tag, rest = 86400 - jetzt % 86400, teile = F.tagesShop(tag) },
	}
	Ladenstand.profil(sp, p, paket)
	Netz.holen("Profil"):FireClient(sp, paket)
end

-- Für welche Spielarten dieser Spieler noch offene Aufgaben hat: 2 = von heute, 1 = von dieser Woche (das Schild am Portal richtet sich nach dem Profil; die Prüfungen vergleichen es hiermit)
function S.aufgabenArten(sp: Player): { [string]: number }
	local p = staende[sp]
	local l: { [string]: number } = {}
	if not p then return l end
	aufgaben(p)
	for _, x in { { p.bpw, FD.WOCHEN, 1 }, { p.bpq, FD.TAGES, 2 } } do
		for _, i in x[1].ids do
			local q = x[2][i + 1]
			local art = q and F.AUFGABE_ART[q.k]
			if art and not x[1].done[tostring(i)] then l[art] = x[3] end
		end
	end
	return l
end

-- Erfolge prüfen: jeder genau einmal. Gibt die neuen als Zeilen für die Belohnungstafel zurück
function S.erfolge(sp: Player): { string }
	local p = staende[sp]
	local neue: { string } = {}
	if not p then return neue end
	local l = (p.pr or 0) * 100 + (R.level(p.xp))
	local namen: { string }, anzahl, summeC, summeG = {}, 0, 0, 0
	for _, fam in F.ERFOLG_FAMILIE do
		-- Mehrere Stufen einer Familie in einem Match: jede zahlt, auf der Tafel steht nur die höchste
		local beste: any, c, g = nil, 0, 0
		local wert = F.erfolgWert(fam.k, p.st, l)
		for _, a in F.ERFOLG_STUFEN[fam.k] do
			if not p.ach[a.id] and wert >= a.v then
				p.ach[a.id] = true
				p.coins += a.c
				p.gems += a.g
				beste, c, g = a, c + a.c, g + a.g
				anzahl += 1
			end
		end
		if beste then
			-- Die Meldung sieht man, wenn Matches nach einer Störung nachgetragen werden; sonst steht der Erfolg auf der Belohnungstafel
			sagen(sp, "Erfolg: " .. beste.n)
			table.insert(namen, beste.n)
			summeC, summeG = summeC + c, summeG + g
		end
	end
	-- Eine Zeile für alle: In den ersten Matches kommen oft drei bis fünf zusammen, einzeln würde die Schrift auf der Tafel zu klein.
	-- Namen stehen dort nur bei einem oder zwei, sonst die Zahl (jede Stufe zählt, wie im Profil)
	if #namen > 0 then table.insert(neue, (if #namen > 2 then anzahl .. " Erfolge geschafft" elseif #namen > 1 then "Erfolge: " .. table.concat(namen, ", ") else "Erfolg: " .. namen[1]) .. "  (+" .. F.erfolgLohn(summeC, summeG) .. ")") end
	return neue
end

-- Den Parcours der Lobby geschafft (Parcourslauf.luau hat den Lauf geprüft): Bestzeit merken; beim ersten Mal der Erfolg samt Coins, danach höchstens einmal am Tag
-- eine Kleinigkeit. Nichts davon hilft im Kampf.
function S.parcours(sp: Player, ms: number): { best: boolean, vor: number, coins: number, erstes: boolean }?
	local p = staende[sp]
	if not p then return nil end
	local pc, heute, coins = p.pc, R.tagNr(os.time()), p.coins
	local vor = pc.b
	ms = math.floor(ms)
	zaehl(p, "parcours", 1)
	if vor <= 0 or ms < vor then pc.b = ms end
	if pc.t ~= heute or pc.h <= 0 or ms < pc.h then pc.t, pc.h = heute, ms end
	local da = p.ach.parcours_1 == true
	S.erfolge(sp)
	local erstes = not da and p.ach.parcours_1 == true
	if pc.l < heute then
		pc.l = heute
		if not erstes then p.coins += Parcours.TAEGLICH end
	end
	S.senden(sp)
	return { best = vor <= 0 or ms < vor, vor = vor, coins = p.coins - coins, erstes = erstes }
end

-- Meisterschaft je Spielart: Punkte dieses gewerteten Matches dazuzählen, jede neue Stufe einmal belohnen. Die Coins (c) zahlt S.abrechnen aus.
-- hoechst = war schon vor dem Match auf dem Höchstlevel (so gilt genau das, was vorher auf der Karte im Profil stand)
local function spielartZaehlen(p: any, e: any, medaille: number, hoechst: boolean): any
	local x = F.SPIELARTEN[1]
	for _, y in F.SPIELARTEN do
		if y.id == e.modus then x = y end
	end
	local plus = F.spielartPunkte(medaille, e.sieg == true, tonumber(e.t) or 0)
	local vor = p.sa[x.id] or 0
	local nach = vor + plus
	p.sa[x.id] = nach
	local c, zeilen = 0, {} :: { string }
	for s = F.spielartStufe(vor) + 1, F.spielartStufe(nach) do
		local m = F.SPIELART[s]
		c += F.spielartCoins(s, hoechst)
		if m.b then p.boxes[m.b] += 1 end
		table.insert(zeilen, x.n .. ": Stufe " .. s .. " erreicht  (+" .. F.spielartLohn(s, hoechst) .. ")")
	end
	return { id = x.id, n = x.n, plus = plus, vor = vor, nach = nach, c = c, zeilen = zeilen }
end

-- Matchende: XP, Coins, Medaille, Level-Aufstiege mit Meilensteinen, Rang, Pass-Punkte, Aufgaben, Kiste – alles wie awardMatch im Browser-Spiel.
-- e = { modus (dm, tdm, gg, bz, kl, rk, zm), k, d, hs, bs, t Sekunden, tode, sieg, r Zombie-Runden bzw. Rundensiege, online, rk = {…},
--       jeWaffe = Abschüsse je Waffen-id (Meisterschaft) }
local SPIELART = F.ART_ZAEHLER
-- Vorschuss auf das nächste Level (F.levelFluss): der Teil für den Weg von `xpVor` bis jetzt. p.fl merkt sich die Summe bis zum Aufstieg.
local function vorschuss(p: any, xpVor: number): number
	local l, cur, need = R.level(p.xp)
	if need <= 0 then return 0 end
	local c = F.levelFluss(l + 1, math.max(0, cur - (p.xp - xpVor)) / need, cur / need)
	p.fl += c
	return c
end
-- e.anteil: nur in privaten Runden (Rundenregeln.lohn). 0 = nichts; sonst dieser Teil der Coins und XP, höchstens PRIVAT_TAG am Tag. Dort zählt nichts
-- für Erfolge, Aufgaben, Meisterschaft, Statistik, Kisten und Pass – sonst ließe sich das unter Freunden beliebig aufdrehen.
S.PRIVAT_TAG = { c = 400, x = 2000 }
function S.abrechnen(sp: Player, e: any): any
	local p = staende[sp]
	if not p then return nil end
	local anteil: number? = e.anteil
	local privat = anteil ~= nil
	if anteil and anteil <= 0 then
		local l = (R.level(p.xp))
		return { privat = 0, teile = {}, xp = 0, coins = 0, zaehlt = false, medaille = 0, punkte = 0, passStufen = 0, passStufe = F.passStufe(p.bp.tok), aufgaben = {}, extras = {}, fluss = 0,
			levelVor = l, levelNach = l, lohn = { c = 0, g = 0, kisten = {}, skins = {}, huete = {} }, waffen = {} }
	end
	local w = spaeter[sp]
	if w then table.insert(w.matches, e) end -- Stand noch nicht geladen: später auf den echten Stand nachtragen
	aufgaben(p)
	local zm = e.modus == "zm"
	local gk = SPIELART[e.modus] or "dm"
	local b = F.belohnung(e)
	b.coins = F.matchCoins(b.coins, math.min(R.MAXLEVEL, gesamtLevel(p))) -- wächst mit dem Level
	if privat then
		local tag = R.tagNr(os.time())
		if p.pv.t ~= tag then p.pv = { t = tag, c = 0, x = 0 } end
		b.xp = if b.zaehlt then math.clamp(math.floor(b.xp * e.anteil), 0, math.max(0, S.PRIVAT_TAG.x - p.pv.x)) else 0
		b.coins = if b.zaehlt then math.clamp(math.floor(b.coins * e.anteil), 0, math.max(0, S.PRIVAT_TAG.c - p.pv.c)) else 0
		p.pv.x += b.xp
		p.pv.c += b.coins
		b.punkte, b.zaehlt, b.medaille, b.teile = 0, false, 0, {}
	end
	-- Erster Sieg des Tages: 50 % mehr XP (die Pass-Punkte wachsen mit, die Coins nicht)
	local heute = R.tagNr(os.time())
	if e.sieg and b.zaehlt and p.es ~= heute then
		p.es = heute
		local plus = math.floor(b.xp * F.ERSTER_SIEG + 0.5)
		b.xp += plus
		b.punkte = math.floor(b.xp * FD.PASS.anteil + 0.5)
		table.insert(b.teile, { "Erster Sieg des Tages", plus })
	end
	-- Zombies: mit dem Hubschrauber entkommen (Flucht.luau). Alles doppelt, dazu ein fester Teil, der mit der Welle wächst
	if zm and e.flucht and b.zaehlt then
		local fx, fc = F.fluchtLohn(e.flucht)
		local plus = b.xp + fx
		b.flucht = { r = e.flucht, x = plus, c = b.coins + fc }
		b.xp += plus
		b.coins += b.coins + fc
		b.punkte = math.floor(b.xp * FD.PASS.anteil + 0.5)
		table.insert(b.teile, { "Flucht geschafft", plus })
	end
	-- Das allererste gewertete Match führt immer auf Level 2, auch wenn es schlecht lief
	local fehlt = R.xpBedarf(1) - p.xp - b.xp
	if b.zaehlt and p.st.matches == 0 and p.pr == 0 and fehlt > 0 then
		b.xp += fehlt
		b.punkte = math.floor(b.xp * FD.PASS.anteil + 0.5)
		table.insert(b.teile, { "Einsteiger-Bonus", fehlt })
	end
	local rangVor, levelVor = F.rangNr(gesamtLevel(p)), (R.level(p.xp))
	local ueber = math.max(0, b.xp - math.max(0, R.xpMax() - p.xp))
	local xpDazu = math.min(R.xpMax(), p.xp + b.xp) - p.xp
	p.xp += xpDazu
	local dafuer = F.ueberlauf(ueber, b.cf)
	if privat then -- auch auf Höchstlevel, wo XP zu Coins werden, gilt die Tagesgrenze
		dafuer = math.clamp(dafuer, 0, math.max(0, S.PRIVAT_TAG.c - p.pv.c))
		p.pv.c += dafuer
	end
	local coins = b.coins + dafuer
	local levelNach = (R.level(p.xp))
	local extras: { string } = {}
	-- Was die neuen Level gebracht haben, für die Kacheln beim Aufstieg
	local lohn = { c = 0, g = 0, kisten = {} :: { string }, skins = {} :: { number }, huete = {} :: { number } }
	for l = levelVor + 1, levelNach do
		local m = F.levelLohn(l, b.cf)
		local rest = math.max(0, m.c - p.fl) -- ein Teil ist schon als Vorschuss geflossen
		p.fl = 0
		coins += rest
		lohn.c += rest
		if m.b then
			p.boxes[m.b] += 1
			table.insert(lohn.kisten, m.b)
			if m.g then
				p.gems += m.g
				lohn.g += m.g
			end
			table.insert(extras, "Level " .. l .. ": " .. FD.KISTEN[m.b].n .. (if m.g then " + " .. m.g .. " Juwelen" else ""))
		end
		if m.skin then
			local g = F.geschenk(hatSkin(p), math.random())
			if g then
				p.skins[tostring(g)] = true
				table.insert(lohn.skins, g)
				table.insert(extras, "Level " .. l .. ": Skin „" .. D.SKINS[g + 1].n .. "“ geschenkt")
			else
				p.gems += F.SKIN_ERSATZ
				lohn.g += F.SKIN_ERSATZ
				table.insert(extras, "Level " .. l .. ": " .. F.SKIN_ERSATZ .. " Juwelen (du hast schon alle Skins)")
			end
		end
		if m.hut then
			local h = F.geschenkHut(function(i: number): boolean return p.huete[tostring(i)] == true end, math.random())
			if h then
				p.huete[tostring(h)] = true
				table.insert(lohn.huete, h)
				table.insert(extras, "Level " .. l .. ": Hut „" .. MD.HUETE[h].n .. "“ geschenkt")
			else
				p.gems += F.SKIN_ERSATZ
				lohn.g += F.SKIN_ERSATZ
				table.insert(extras, "Level " .. l .. ": " .. F.SKIN_ERSATZ .. " Juwelen (du hast schon alle Hüte)")
			end
		end
		if l == R.DAILY_LEVEL and p.pr == 0 then table.insert(extras, "Level " .. l .. ": Daily-Code – jeden Tag " .. F.punkte(R.DAILY_COINS) .. " Coins") end
	end
	local fluss = if b.zaehlt then vorschuss(p, p.xp - xpDazu) else 0
	coins += fluss
	-- Waffen-Meisterschaft: Abschüsse je Waffe dazuzählen, jede neue Stufe einmal belohnen
	local waffen: { any } = {}
	for i, w0 in D.WAFFEN do
		local n = if type(e.jeWaffe) == "table" then e.jeWaffe[w0.id] else nil
		if privat or type(n) ~= "number" or not (n > 0 and n < 1e6) then continue end
		local vor = p.mw[w0.id] or 0
		local nach = vor + n
		p.mw[w0.id] = nach
		table.insert(waffen, { i = i, n = n, vor = vor, nach = nach })
		for s = F.meisterStufe(vor) + 1, F.meisterStufe(nach) do
			local m = F.MEISTER[s]
			coins += m.c
			if m.b then p.boxes[m.b] += 1 end
			table.insert(extras, w0.n .. ": " .. m.n .. "-Lack  (+" .. F.meisterLohn(s) .. ")")
		end
	end
	table.sort(waffen, function(x: any, y: any) return if x.n == y.n then x.i < y.i else x.n > y.n end)
	local rangNach = F.rangNr(gesamtLevel(p))
	for r = rangVor + 1, rangNach do -- ein starkes Match überspringt am Anfang auch einmal einen Rang: Beide zahlen
		local c = FD.RANG_COINS[r - 1] or 0
		coins += c
		p.gems += FD.RANG_JUWELEN
		table.insert(extras, "Neuer Rang: " .. D.RAENGE[r].n .. "  (+" .. c .. " Coins, +" .. FD.RANG_JUWELEN .. " Juwelen)")
	end
	if b.zaehlt then
		zaehl(p, "matches", 1)
		if (tonumber(e.t) or 0) < FD.MIN_SEK then zaehl(p, "kurz", 1) end
	end
	if b.zaehlt and F.ART_ZAEHLER[e.modus] then p.zsa = e.modus end
	if privat then e = { modus = e.modus } end -- private Runde: nichts davon zählt für Statistik und Erfolge
	zaehl(p, "tode", e.tode or 0)
	local k, hs, d = e.k or 0, e.hs or 0, e.d or 0
	if zm then k, hs, d = F.zmZaehlt(k, hs, d, tonumber(e.t) or 0) end
	zaehl(p, "kills", k)
	p.wk.k += k
	zaehl(p, "dmg", math.floor(d + 0.5))
	zaehl(p, "hs", hs)
	p.st.bestS = math.max(p.st.bestS or 0, e.bs or 0)
	if zm then
		zaehl(p, "zmK", e.k or 0)
		if b.flucht then zaehl(p, "zmFl", 1) end
		p.st.zmBest = math.max(p.st.zmBest or 0, e.r or 0)
	end
	if gk == "rounds" then zaehl(p, "rw", e.r or 0) end
	if b.zaehlt then
		if e.sieg then zaehl(p, "wins", 1) end
		zaehl(p, "m_" .. tostring(gk), 1)
		if e.sieg and not zm then zaehl(p, "w_" .. tostring(gk), 1) end
		if zm and (e.r or 0) >= F.ZM_AUFGABE then zaehl(p, "zm8", 1) end
		if e.online then zaehl(p, "onl", 1) end
		zaehl(p, "md_" .. b.medaille, 1)
	end
	local spielart = if b.zaehlt then spielartZaehlen(p, e, b.medaille, levelVor >= R.MAXLEVEL) else nil
	if spielart then coins += spielart.c end
	p.coins += coins
	local bonusVor = F.passBonus(pass(p).tok)
	local stufeVor = F.passStufe(p.bp.tok)
	local mitFreunden, freundeZeile = Freunde.lohn(p, e.freunde, b.zaehlt)
	passPunkte(p, b.punkte + mitFreunden)
	local erledigt = aufgabenPruefen(p)
	local stufen = F.passStufe(p.bp.tok) - stufeVor -- auch die Pass-Punkte der Aufgaben bringen Stufen
	local bonus = F.passBonus(p.bp.tok) - bonusVor
	if bonus > 0 then table.insert(extras, "Blech-Pass voll: Bonus-Kiste" .. (if bonus > 1 then " × " .. bonus else "")) end
	local kiste: string? = nil
	if b.zaehlt then
		-- Gegen Zombies gibt es keinen Sieg: Wer den ersten Boss übersteht, zählt hier wie ein Sieger
		kiste = F.matchKiste(e.online == true, e.sieg == true or (zm and (e.r or 0) >= F.ZM_AUFGABE), F.kistenMatches(p.st), math.random(), e.t)
		if kiste then p.boxes[kiste] += 1 end
	end
	for _, x in S.erfolge(sp) do table.insert(extras, 1, x) end -- vorn: Die Tafel zeigt nur die ersten vier Dinge
	if freundeZeile then table.insert(extras, 1, freundeZeile) end
	schrittePruefen(p)
	if levelNach > levelVor then Netz.holen("Meldung"):FireClient(sp, "Level " .. levelNach .. " erreicht!", true) end
	return { privat = anteil, teile = b.teile, xp = b.xp, coins = coins, zaehlt = b.zaehlt, medaille = b.medaille, punkte = b.punkte, passStufen = stufen, passStufe = F.passStufe(p.bp.tok),
		kiste = kiste, aufgaben = erledigt, extras = extras, fluss = fluss, levelVor = levelVor, levelNach = levelNach, lohn = lohn, waffen = waffen, spielart = spielart, flucht = b.flucht }
end

-- Waffen-Meisterschaft: gespeicherte Abschüsse mit dieser Waffe
function S.meister(sp: Player, id: string): number
	local p = staende[sp]
	return p and p.mw[id] or 0
end
-- Lack, den diese Waffe gerade trägt; dazu = Abschüsse aus dem laufenden Match (noch nicht gutgeschrieben)
function S.lack(sp: Player, id: string, dazu: number?): number
	local p = staende[sp]
	return if p then F.lack((p.mw[id] or 0) + (dazu or 0), p.ml[id]) else 0
end

local AKTION = {}

function AKTION.waffeKaufen(sp: any, p: any, wi: any)
	local W = D.WAFFEN[wi]
	if not W or W.gg then return end
	if p.wf[W.id] then return sagen(sp, W.n .. " gehört dir schon.", false) end
	if S.level(sp) < W.lv then return sagen(sp, W.n .. " gibt es ab Level " .. W.lv .. ".", false) end
	if p.coins < W.p then return sagen(sp, "Zu wenig Coins (" .. W.p .. " nötig).", false) end
	p.coins -= W.p
	p.wf[W.id] = true
	p.wp = { wi, 0, 0, 0, 0, p.wp[6], p.wp[7] }
	sagen(sp, W.n .. " gekauft und ausgerüstet.")
end

function AKTION.waffeNehmen(sp: any, p: any, wi: any)
	local W = D.WAFFEN[wi]
	if not W or W.gg or not p.wf[W.id] then return end
	local a = p.wahl and p.wahl[W.id] or { 0, 0, 0, 0 }
	p.wp = { wi, a[1], a[2], a[3], a[4], p.wp[6], p.wp[7] }
end

-- Lack einer Waffe wählen: 0 = Original; nur Stufen, die man mit genau dieser Waffe geschafft hat
function AKTION.lack(sp: any, p: any, wi: any, stufe: any)
	local W = type(wi) == "number" and D.WAFFEN[wi]
	if not W or type(stufe) ~= "number" or not (stufe >= 0 and stufe <= #F.MEISTER) then return end
	local da = F.meisterStufe(p.mw[W.id] or 0)
	if stufe > da then return sagen(sp, F.MEISTER[stufe].n .. "-Lack: erst " .. F.MEISTER[stufe].ab .. " Abschüsse mit dieser Waffe.", false) end
	-- der beste Lack heißt „immer der beste“: So kommt der nächste von selbst auf die Waffe
	p.ml[W.id] = if stufe == da then nil else stufe
end

-- Aufsatz kaufen oder anlegen: platzNr 1–4, stufe 0–3 (0 = Standard)
function AKTION.aufsatz(sp: any, p: any, platzNr: any, stufe: any)
	local platz = D.AUFSATZ_PLATZ[platzNr]
	local wi = p.wp[1]
	local W = D.WAFFEN[wi]
	if not platz or type(stufe) ~= "number" or not D.AUFSATZ[platz][stufe + 1] then return end
	if W.m == "blaster" and stufe > 0 then return sagen(sp, "Der Blaster hat keine Aufsätze.", false) end
	local a = D.AUFSATZ[platz][stufe + 1]
	p.auf[W.id] = p.auf[W.id] or {}
	p.auf[W.id][platz] = p.auf[W.id][platz] or {}
	local hat = stufe == 0 or p.auf[W.id][platz][tostring(stufe)]
	if not hat then
		local preis = R.aufsatzPreis(wi, platz, stufe)
		if S.level(sp) < (a.lv or 0) then return sagen(sp, a.n .. " gibt es ab Level " .. a.lv .. ".", false) end
		if p.coins < preis then return sagen(sp, "Zu wenig Coins (" .. preis .. " nötig).", false) end
		p.coins -= preis
		p.auf[W.id][platz][tostring(stufe)] = true
		sagen(sp, a.n .. " gekauft.")
	end
	p.wp[platzNr + 1] = stufe
	p.wahl = p.wahl or {}
	p.wahl[W.id] = { p.wp[2], p.wp[3], p.wp[4], p.wp[5] }
end

local function schutz(sp: any, p: any, liste: any, feld: any, platz: any, stufe: any, name: any)
	local v = liste[stufe + 1]
	if not v then return end
	if stufe > 0 and not p[feld][tostring(stufe)] then
		if S.level(sp) < (v.lv or 0) then return sagen(sp, v.n .. " gibt es ab Level " .. v.lv .. ".", false) end
		if p.coins < (v.p or 0) then return sagen(sp, "Zu wenig Coins (" .. v.p .. " nötig).", false) end
		p.coins -= v.p
		p[feld][tostring(stufe)] = true
		sagen(sp, v.n .. " gekauft.")
	end
	p.wp[platz] = stufe
end

function AKTION.weste(sp: any, p: any, stufe: any)
	if type(stufe) == "number" then schutz(sp, p, D.WESTE, "weste", 6, stufe, "Weste") end
end

function AKTION.helm(sp: any, p: any, stufe: any)
	if type(stufe) == "number" then schutz(sp, p, D.HELM, "helm", 7, stufe, "Helm") end
end

-- Skins: Preise wie im Browser-Spiel. Prestige-Skins gibt es nur über das Prestige.
function S.skinPreis(i: number): number
	return F.skinPreis(i)
end

function AKTION.skin(sp: any, p: any, i: any)
	local s = type(i) == "number" and D.SKINS[i + 1]
	if not s then return end
	if s.bp and not p.skins[tostring(i)] then return sagen(sp, "Diesen Skin gibt es nur über das Prestige.", false) end
	if s.ps and not p.skins[tostring(i)] then
		return sagen(sp, if i == F.passSkin(pass(p).s) then "Diesen Skin gibt es nur auf Stufe " .. FD.PASS.stufen .. " im Pass+." else "Diesen Skin gibt es nur im Pass+, und gerade ist dort ein anderer dran.", false)
	end
	if not p.skins[tostring(i)] then
		local preis = S.skinPreis(i)
		if p.coins < preis then return sagen(sp, "Zu wenig Coins (" .. preis .. " nötig).", false) end
		p.coins -= preis
		p.skins[tostring(i)] = true
		sagen(sp, "Skin „" .. s.n .. "“ gekauft.")
	end
	p.skin = i
end

local NUR_PASS = "Dieses Teil gibt es nur in der freien Reihe vom Blech-Pass."
-- Hüte (R-0.7): Preise in Coins wie im Browser-Spiel. 0 = ohne Hut.
function AKTION.hut(sp: any, p: any, i: any)
	if i == 0 then
		p.hut = 0
		return
	end
	local h = type(i) == "number" and MD.HUETE[i]
	if h and h.pass and not p.huete[tostring(i)] then return sagen(sp, NUR_PASS, false) end
	if not h or (not Neuheiten.offen("h", i) and not p.huete[tostring(i)]) then return end
	if not p.huete[tostring(i)] then
		local preis = MD.HUT_PREIS[i]
		if p.coins < preis then return sagen(sp, "Zu wenig Coins (" .. preis .. " nötig).", false) end
		p.coins -= preis
		p.huete[tostring(i)] = true
		sagen(sp, "Hut „" .. h.n .. "“ gekauft.")
	end
	p.hut = i
end

-- Auren, Schussfarben und Abschuss-Effekte: sorte „a“, „s“ oder „e“ (Zier.SORTEN), nr = Nummer in der Liste, 0 = ablegen. Den Preis nennt nur Zier.luau, nie der Spieler.
-- Der Besitz verhindert den zweiten Kauf: Was einem gehört, wird nur noch angelegt.
function AKTION.zier(sp: any, p: any, sorte: any, nr: any)
	local s = if type(sorte) == "string" then Zier.SORTEN[sorte] else nil
	if not s then return end
	if nr == 0 then
		p[s.wahl] = 0
		return
	end
	local x = Zier.stueck(sorte, nr)
	if x and x.pass and not Zier.hat(p, sorte, nr) then return sagen(sp, NUR_PASS, false) end
	if not x or (not Neuheiten.offen(sorte, nr) and not Zier.hat(p, sorte, nr)) then return end
	if not Zier.hat(p, sorte, nr) then
		if x.ab then return end -- nur erspielt: Wie viel noch fehlt, steht im Menü
		if p.coins < x.p then return sagen(sp, "Zu wenig Coins (" .. x.p .. " nötig).", false) end
		p.coins -= x.p
		p[s.besitz][tostring(nr)] = true
		sagen(sp, s.wort .. " „" .. x.n .. "“ gekauft.")
	end
	p[s.wahl] = nr
end

-- Sprache (R-0.8): nur gemerkt, damit sie beim nächsten Besuch wieder gilt. Übersetzt wird beim Spieler. „auto“ = wie in Roblox eingestellt
function AKTION.sprache(_sp: any, p: any, s: any)
	if s == "auto" or Sprache.gibt(s) then p.sprache = s end
end

-- Lautstärke und Grafik: ebenfalls nur gemerkt, eingestellt wird beim Spieler
function AKTION.einstellung(_sp: any, p: any, was: any, wert: any)
	local max = if type(was) == "string" then EINSTELLUNG[was] else nil
	if max and type(wert) == "number" and wert >= 0 and wert <= max then p.ein[was] = wert end
end

-- ---------- Kisten ----------
function AKTION.kiste(sp: any, p: any, art: any)
	local T = type(art) == "string" and FD.KISTEN[art]
	if not T then return end
	if (p.boxes[art] or 0) < 1 then return sagen(sp, "Du hast keine " .. T.n .. ".", false) end
	p.boxes[art] -= 1
	zaehl(p, "kisten", 1)
	-- seit 20.12. stecken auch Hüte in den Kisten, seit 24.12. Auren und Schussfarben (nur solche, die man noch nicht hat)
	local function hatHut(i: number): boolean return p.huete[tostring(i)] == true end
	-- In der allerersten Kiste steckt sicher ein Skin oder Hut: Der nächste Schritt heißt „Lege einen Skin oder Hut an“
	local erste = p.st.kisten == 1
	local hatZier = if erste then nil else F.zierBesitz(p)
	local inhalt = F.kiste(art, hatSkin(p), nil, hatHut, hatZier, F.zierBesitz(p)) -- die sichere mythische Aura der Drachentruhe gibt es auch in der allerersten
	-- Pech-Schutz: nach F.PECH Kisten ohne Teil steckt in dieser sicher eines
	local sicher = false
	local teilDrin = false
	for _, r in inhalt do
		if r.k == "i" then teilDrin = true end
	end
	if not teilDrin and (p.pk >= F.PECH or erste) then
		local t = F.sicherTeil(art, hatSkin(p), hatHut, nil, hatZier)
		if t then
			table.insert(inhalt, t)
			sicher, teilDrin = true, true
		end
	end
	p.pk = if teilDrin then 0 else math.min(F.PECH, p.pk + 1)
	local zeilen = {}
	for _, r in inhalt do
		geben(p, r)
		table.insert(zeilen, { text = F.lohnText(r), art = r.k, selten = if r.k == "i" then F.teilSelten(r) elseif r.k == "gem" then "r" else "c", t = r.t, i = r.i })
	end
	-- Glücksleiste: jede Kiste füllt sie; ist sie voll, kommt ein episches oder legendäres Teil dazu (gibt es keins mehr: Coins)
	local G = F.GLUECK
	local vorher = p.kg
	p.kg += G.punkte[art] or 0
	local bonus = false
	if p.kg >= G.voll then
		p.kg -= G.voll
		bonus = true
		local r: any = F.glueckGewinn(hatSkin(p), hatHut, nil, F.zierBesitz(p)) or F.GLUECK_ERSATZ
		geben(p, r)
		table.insert(zeilen, { text = F.lohnText(r), art = r.k, selten = if r.k == "i" then F.teilSelten(r) else "r", bonus = true, t = r.t, i = r.i })
	end
	Netz.holen("Kiste"):FireClient(sp, { art = art, name = T.n, inhalt = zeilen, rest = p.boxes[art], coins = p.coins, preis = F.KISTEN_PREIS[art],
		glueckVor = vorher, glueck = p.kg, glueckVoll = G.voll, bonus = bonus, sicher = sicher })
end

-- Tagesgeschenk: einmal am Tag eine Kiste gratis (welche, hängt vom Serientag ab)
function AKTION.geschenk(sp: any, p: any)
	local heute = R.tagNr(os.time())
	local g = F.tagesKiste(p.gt.d, p.gt.s, heute)
	if not g.da then return sagen(sp, "Das Tagesgeschenk hast du heute schon abgeholt.", false) end
	p.gt.d, p.gt.s = heute, g.tag
	p.boxes[g.art] += 1
	p.coins += F.SERIE_COINS[g.tag]
	sagen(sp, "Tagesgeschenk: " .. FD.KISTEN[g.art].n .. " + " .. F.SERIE_COINS[g.tag] .. " Coins   ·   Tag " .. g.tag .. " von " .. #F.TAGESKISTE)
end

-- Sammler-Stufe: Kiste als Belohnung für eine gefüllte Sammlung (jede Stufe genau einmal, der Reihe nach)
function AKTION.sammler(sp: any, p: any)
	local hat, alle = F.sammlungVon(p)
	local s = F.sammlerStufe(hat, alle, p.sm)
	if not s then return sagen(sp, "Alle Sammler-Belohnungen sind schon abgeholt.", false) end
	if not s.da then return sagen(sp, "Dafür fehlen noch " .. (s.ab - hat) .. " Teile in deiner Sammlung.", false) end
	p.sm = s.nr
	p.boxes[s.art] += 1
	sagen(sp, "Sammler-Belohnung: " .. FD.KISTEN[s.art].n .. "   ·   " .. s.ab .. " Teile gesammelt")
end

-- Kiste mit Coins kaufen: einzeln oder im Fünferpack (andere Stückzahlen gibt es nicht)
local function kisteKaufen(sp: any, p: any, art: any, n: number): boolean
	local preis = F.kistenPreis(art, n)
	if not preis then return false end
	if p.coins < preis then
		sagen(sp, "Zu wenig Coins (" .. preis .. " nötig).", false)
		return false
	end
	p.coins -= preis
	p.boxes[art] += n
	return true
end
function AKTION.kisteKauf(sp: any, p: any, art: any, anzahl: any)
	if anzahl ~= 1 and anzahl ~= F.PACK.n or ohneKisten(sp, p) then return end
	if kisteKaufen(sp, p, art, anzahl) then sagen(sp, (if anzahl > 1 then anzahl .. " × " else "") .. FD.KISTEN[art].n .. " gekauft.") end
end
-- Eine kaufen und sofort öffnen (Knopf „kaufen und öffnen“ und „Noch eine“ im Kisten-Film)
function AKTION.kisteJetzt(sp: any, p: any, art: any)
	if not ohneKisten(sp, p) and kisteKaufen(sp, p, art, 1) then AKTION.kiste(sp, p, art) end
end

-- Titan-Kiste und Drachentruhe: mit Coins oder Juwelen, je Bitte genau eine. Bezahlen und Gutschreiben geschehen in einem Zug:
-- Geht der Spieler mitten im Kauf, ist entweder beides gespeichert oder keines von beiden.
local function grosseKaufen(sp: any, p: any, art: string, T: any, wie: any)
	if ohneKisten(sp, p) then return end
	if wie == "gem" then
		if p.gems < T.gem then return sagen(sp, "Zu wenig Juwelen (" .. T.gem .. " nötig).", false) end
		p.gems -= T.gem
	elseif wie == "coin" then
		if p.coins < T.coin then return sagen(sp, "Zu wenig Coins (" .. T.coin .. " nötig).", false) end
		p.coins -= T.coin
	else
		return
	end
	p.boxes[art] = (p.boxes[art] or 0) + 1
	sagen(sp, FD.KISTEN[art].n .. " gekauft.")
end
function AKTION.titan(sp: any, p: any, wie: any) grosseKaufen(sp, p, "t", FD.TITAN, wie) end
function AKTION.drache(sp: any, p: any, wie: any) grosseKaufen(sp, p, "d", F.DRACHE, wie) end

-- ---------- Angebote des Tages (jedes einmal pro Tag) ----------
function AKTION.angebot(sp: any, p: any, id: any)
	local tag = R.tagNr(os.time())
	local o: any = nil
	for _, x in F.angebote(tag) do
		if x.id == id then o = x end
	end
	if not o then return end
	if p.offB.d ~= tag then p.offB = { d = tag, l = {} } end
	if p.offB.l[o.id] then return sagen(sp, "Dieses Angebot hast du heute schon gekauft.", false) end
	for _, g in o.give do
		if (g[1] == "box" or g[1] == "tier") and ohneKisten(sp, p) then return end -- auch hinter Pass-Stufen liegen Kisten
		if g[1] == "tier" and F.passStufe(pass(p).tok) >= FD.PASS.stufen then return sagen(sp, "Du hast schon die höchste Pass-Stufe.", false) end
		if g[1] == "tier" and F.passStufe(pass(p).tok) + g[2] > FD.PASS.stufen then return sagen(sp, "So viele Pass-Stufen fehlen dir nicht mehr. Kauf die letzten einzeln im Blech-Pass.", false) end
	end
	local feld = if o.cost[1] == "gem" then "gems" else "coins"
	if p[feld] < o.cost[2] then return sagen(sp, "Zu wenig " .. (if feld == "gems" then "Juwelen" else "Coins") .. " (" .. o.cost[2] .. " nötig).", false) end
	p[feld] -= o.cost[2]
	p.offB.l[o.id] = true
	for _, g in o.give do
		if g[1] == "box" then
			p.boxes[g[2]] += g[3]
		elseif g[1] == "gem" then
			p.gems += g[2]
		elseif g[1] == "coin" then
			p.coins += g[2]
		elseif g[1] == "tier" then
			passPunkte(p, g[2] * FD.PASS.punkte)
		end
	end
	sagen(sp, o.n .. " gekauft: " .. o.d)
end

-- Tagesaufgabe tauschen: einmal am Tag gratis. id = Stelle der Aufgabe in FD.TAGES; alles Weitere entscheidet der Server (tauschZiel).
function AKTION.tausch(sp: any, p: any, id: any)
	aufgaben(p) -- zuerst der Tageswechsel: Eine Aufgabe von gestern lässt sich nicht mehr tauschen
	local platz = table.find(p.bpq.ids, id)
	if not platz then return end
	if p.bpq.t then return sagen(sp, "Heute hast du schon getauscht. Morgen geht es wieder.", false) end
	local n = tauschZiel(p, id)
	if not n then return sagen(sp, "Diese Aufgabe lässt sich nicht tauschen.", false) end
	local x = FD.TAGES[n + 1]
	if type(p.bpq.b[x.k]) ~= "number" then p.bpq.b[x.k] = p.st[x.k] or 0 end -- fehlt der Stand vom Tagesbeginn, zählt sie ab jetzt
	p.bpq.ids[platz] = n
	p.bpq.t = true
	sagen(sp, "Getauscht! Neue Aufgabe: " .. x.n)
end

-- ---------- Tagesshop: ein Skin oder Hut zum Tagespreis. Der Besitz verhindert den zweiten Kauf. ----------
-- tag = der Tag, den der Spieler gerade sieht: Wechselt der Shop bei offenem Menü, kauft niemand aus Versehen das neue Teil.
-- Platz 0 kauft nichts: Das Menü holt sich so nach 0 Uhr die neuen Teile (S.aktion schickt danach immer das Profil).
function AKTION.shop(sp: any, p: any, platz: any, tag: any)
	if platz == 0 then return end
	local heute = R.tagNr(os.time())
	if tag ~= heute then return sagen(sp, "Der Tagesshop hat gerade gewechselt – schau dir die neuen Teile an.", false) end
	local x = if type(platz) == "number" then F.tagesShop(heute)[platz] else nil
	if not x then return end
	local meine, nr = if x.t == "h" then p.huete else p.skins, tostring(x.i)
	if meine[nr] then return sagen(sp, "Das gehört dir schon.", false) end
	if p.coins < x.neu then return sagen(sp, "Zu wenig Coins (" .. x.neu .. " nötig).", false) end
	p.coins -= x.neu
	meine[nr] = true
	if x.t == "h" then p.hut = x.i else p.skin = x.i end -- gleich angelegt, wie bei jedem Kauf auf der Seite „Skins“
	sagen(sp, F.lohnText({ k = "i", t = x.t, i = x.i }) .. " gekauft.")
end

-- ---------- Blech-Pass ----------
-- robux = Roblox hat eben bestätigt, dass ihm der Pass gehört; sperre = bezahlter Zufall verboten (nil = noch unbekannt: Kisten bleiben liegen)
local function passNehmen(p: any, spur: string, n: number, robux: boolean?, sperre: boolean?): any
	local B = pass(p)
	local weg = if spur == "f" then B.cf else B.cp
	if n < 1 or n > F.passStufe(B.tok) or weg[tostring(n)] or (spur == "p" and not B.own and not robux) then return nil end
	local r = F.passLohn(spur, n, F.passAlt(B), B.s)
	if not r then return nil end
	if spur == "p" and r.k == "box" and Verkauf.an() then
		if robux and sperre == nil then return nil end
		if B.z then r = Verkauf.ohneZufall(r) end
	end
	r = F.passGewinn(r, F.passBesitz(p))
	weg[tostring(n)] = true
	geben(p, r)
	return r
end
-- Skin und Teil des Monats bekommen denselben großen Auftritt wie ein Fund aus einer Kiste (der Film in Kiste.luau; er zeigt nur, was schon gutgeschrieben ist).
-- Ein Film für alles, was auf einmal abgeholt wurde
local function passFilm(sp: any, funde: { { r: any, n: number } })
	local zeilen = {}
	local stufe = 0
	for _, x in funde do
		local r = x.r
		if r.k == "i" then
			stufe = math.max(stufe, x.n)
			table.insert(zeilen, { text = F.lohnText({ k = "i", t = r.t, i = r.i }), art = "i", selten = F.teilSelten(r), t = r.t, i = r.i })
			if r.dazu then table.insert(zeilen, { text = F.lohnText(r.dazu), art = r.dazu.k, selten = "c" }) end
		end
	end
	if #zeilen > 0 then Netz.holen("Kiste"):FireClient(sp, { art = "pass", name = "Blech-Pass Stufe " .. stufe, inhalt = zeilen }) end
end
-- Eine Stufe abholen (n ≥ 1) oder alles, was bereitliegt (n = 0)
local function passHolen(sp: any, p: any, spur: any, n: number, robux: boolean?)
	local sperre = Kauf.gesperrt(sp)
	if n == 0 then
		local funde: { { r: any, n: number } } = {}
		for k = 1, F.passStufe(pass(p).tok) do
			for _, r in { passNehmen(p, "f", k) or false, passNehmen(p, "p", k, robux, sperre) or false } do
				if r then table.insert(funde, { r = r, n = k }) end
			end
		end
		local zahl = #funde
		passFilm(sp, funde)
		return sagen(sp, if zahl > 0 then zahl .. " Belohnungen aus dem Blech-Pass abgeholt." else "Im Blech-Pass liegt gerade nichts bereit.", zahl > 0)
	end
	if spur ~= "f" and spur ~= "p" then return end
	if spur == "p" and not pass(p).own and not robux then return sagen(sp, "Diese Reihe gehört zum Pass+.", false) end
	local r = passNehmen(p, spur, n, robux, sperre)
	if r then sagen(sp, "Blech-Pass Stufe " .. n .. ": " .. F.lohnText(r)) elseif robux and sperre == nil then sagen(sp, Kauf.AUSFALL, false) end
	if r then passFilm(sp, { { r = r, n = n } }) end
end
function AKTION.pass(sp: any, p: any, spur: any, n: any)
	if type(n) ~= "number" then return end
	if not Verkauf.an() or (n ~= 0 and spur ~= "p") then return passHolen(sp, p, spur, n) end
	local hat = Kauf.gehoert(sp)
	if hat == nil and n ~= 0 and not pass(p).own then return sagen(sp, Kauf.AUSFALL, false) end
	if not hat then return passHolen(sp, p, spur, n) end
	-- Gehört ihm der Pass für Robux, entscheidet eine frische Antwort von Roblox. Bis dahin kann sich alles geändert haben: Stand, Saison, Anwesenheit
	Kauf.fuer(sp, function(ok: boolean)
		local q = staende[sp]
		if not q then return end
		if ok then
			passHolen(sp, q, spur, n, Kauf.gehoert(sp) == true)
		elseif pass(q).own then
			passHolen(sp, q, spur, n)
		else
			if n == 0 then passHolen(sp, q, "f", 0) end
			sagen(sp, Kauf.AUSFALL, false)
		end
		schrittePruefen(q)
		S.senden(sp)
	end)
end

-- Pass+ für eine Saison kaufen – mit Coins oder Juwelen aus dem Spiel
function AKTION.passPlus(sp: any, p: any, wie: any)
	local B = pass(p)
	if B.own then return sagen(sp, "Den Pass+ hast du in dieser Saison schon.", false) end
	if Verkauf.an() then
		-- Wem er schon gehört, der soll nicht noch einmal bezahlen. Weiß Roblox es gerade nicht, wird lieber nichts abgebucht
		if Kauf.gehoert(sp) then return sagen(sp, "Pass+ gehört dir schon für immer.", true) end
		if Kauf.gehoert(sp) == nil or Kauf.wartet(sp) then return sagen(sp, Kauf.AUSFALL, false) end
	end
	if wie == "gem" then
		if p.gems < FD.PASS.juwelen then return sagen(sp, "Zu wenig Juwelen (" .. FD.PASS.juwelen .. " nötig).", false) end
		p.gems -= FD.PASS.juwelen
	elseif wie == "coin" then
		if p.coins < FD.PASS.preis then return sagen(sp, "Zu wenig Coins (" .. FD.PASS.preis .. " nötig).", false) end
		p.coins -= FD.PASS.preis
	else
		return
	end
	B.own, B.v = true, F.PASS_FASSUNG
	sagen(sp, "Pass+ freigeschaltet – die zweite Reihe gehört jetzt dir.")
end
-- Pass+ für Robux: Knopf auf der Pass-Seite. Bezahlt wird im Fenster von Roblox, freigeschaltet wird hier nichts (Kauf.luau fragt danach nach)
function AKTION.robuxPass(sp: any, p: any)
	if Verkauf.an() then Kauf.wunsch(sp, function(text: string, gut: boolean) sagen(sp, text, gut) end) end
end
-- Pass-Seite geöffnet: neu fragen, wenn die letzte Antwort älter als eine halbe Minute ist (Kauf auf der Webseite)
function AKTION.passSchau(sp: any)
	if Verkauf.an() then Kauf.auffrischen(sp, 30) end
end

function AKTION.passStufe(sp: any, p: any, wie: any)
	local B = pass(p)
	if F.passStufe(B.tok) >= FD.PASS.stufen then return sagen(sp, "Du hast schon die höchste Stufe.", false) end
	if ohneKisten(sp, p) then return end -- in der freien Reihe liegen Kisten
	if wie == "gem" then
		if p.gems < FD.PASS.stufeJuwelen then return sagen(sp, "Zu wenig Juwelen (" .. FD.PASS.stufeJuwelen .. " nötig).", false) end
		p.gems -= FD.PASS.stufeJuwelen
	elseif wie == "coin" then
		if p.coins < FD.PASS.stufePreis then return sagen(sp, "Zu wenig Coins (" .. FD.PASS.stufePreis .. " nötig).", false) end
		p.coins -= FD.PASS.stufePreis
	else
		return
	end
	passPunkte(p, FD.PASS.punkte) -- wie beim Pass-Booster: die schon gesammelten Punkte der laufenden Stufe bleiben
	sagen(sp, "Blech-Pass: Stufe " .. F.passStufe(B.tok) .. " erreicht.")
end

-- ---------- Prestige: auf Level 100 freiwillig zurück auf Level 1, dafür eine Stufe höher (bis 10). Jede Belohnung genau einmal. ----------
function AKTION.prestige(sp: any, p: any)
	if p.xp < R.xpMax() then return sagen(sp, "Prestige gibt es erst auf Level " .. R.MAXLEVEL .. ".", false) end
	if p.pr >= FD.PRESTIGE.max then return sagen(sp, "Du hast die höchste Prestige-Stufe erreicht.", false) end
	local rangVor = F.rangNr(gesamtLevel(p))
	local k = p.pr + 1
	p.pr = k
	p.xp = 0
	p.fl = 0
	local text = "Prestige " .. k .. "!"
	if not p.prw[tostring(k)] then
		p.prw[tostring(k)] = true
		local W = F.prestigeLohn(k)
		p.gems += W.g
		p.boxes[W.b] += 1
		if W.skin then p.skins[tostring(W.skin)] = true end
		text ..= "  +" .. W.g .. " Juwelen, " .. FD.KISTEN[W.b].n .. (if W.skin then ", Skin „" .. D.SKINS[W.skin + 1].n .. "“" else "")
	end
	local rangNach = F.rangNr(gesamtLevel(p))
	if rangNach > rangVor then
		p.coins += FD.RANG_COINS[rangNach - 1] or 0
		p.gems += FD.RANG_JUWELEN
	end
	sagen(sp, text)
end

-- Besitzer-Menü: nur für das Konto, dem das Spiel gehört. Alle anderen bekommen keine Antwort, auch keine Ablehnung.
function AKTION.besitzer(sp: any, p: any, was: any, wert: any)
	if not Besitzer.ist(sp) then return end
	if spaeter[sp] then return sagen(sp, "Dein Spielstand lädt noch – versuch es gleich noch einmal.", false) end -- sonst läge ein leerer Stand als „echter“ beiseite
	if was == "codes" then -- Unterseite geöffnet: Liste holen
		return Codelager.schau(function() S.senden(sp) end)
	elseif was == "codeNeu" or was == "codeAus" then
		return Codelager.befehl(was, wert, function(satz: string, gut: boolean)
			sagen(sp, satz, gut)
			S.senden(sp)
		end)
	elseif was == "laden" then
		Ladenpruefung.nachsehen(function() S.senden(sp) end)
		return
	end
	local satz, gut
	if was == "film" then
		satz, gut = Besitzer.film(sp, wert)
	elseif was == "messen" then
		satz, gut = Besitzer.messen(sp, wert)
	else
		satz, gut = Besitzer.befehl(p, was, wert, neu, flicken)
	end
	if satz then sagen(sp, satz, gut) end
end

function AKTION.code(sp: any, p: any, text: any)
	if type(text) ~= "string" or #text > 40 then return end
	local heute = R.tagNr(os.time())
	-- Ein Feld für beide: erst der Daily-Code von heute, alles andere ist vielleicht ein verteilter Code (Codelager.luau, antwortet etwas später)
	if R.codeNorm(text) ~= R.dailyCode(os.time()) then return Codelager.einloesen(sp, p, text) end
	if S.level(sp) < R.DAILY_LEVEL then return sagen(sp, "Den Daily-Code gibt es ab Level " .. R.DAILY_LEVEL .. ".", false) end
	if p.dly == heute then return sagen(sp, "Den Daily-Code hast du heute schon eingelöst.", false) end
	p.dly = heute
	p.coins += R.DAILY_COINS
	sagen(sp, "Daily-Code eingelöst: +" .. R.DAILY_COINS .. " Coins")
end

for was, f in Ladenstand.AKTION do AKTION[was] = f end
Ladenstand.sagen, Ladenstand.gespeichert = sagen, S.gespeichert
Codelager.sagen, Codelager.von, Codelager.gespeichert, Codelager.senden, Codelager.geben = sagen, S.von, S.gespeichert, S.senden, geben
Codelager.speichern = function(sp: Player): boolean return S.speichern(sp) end
-- Anfrage eines Spielers. Alles wird hier geprüft – der Spieler kann sich nichts selbst gutschreiben.
function S.aktion(sp: Player, was: string, a: any, b: any): boolean
	local p = staende[sp]
	local f = AKTION[was]
	if not p or not f then return false end
	Neuheiten.einraeumen(os.time())
	if type(a) == "number" then a = math.floor(a) end
	if type(b) == "number" and was ~= "zier" then b = math.floor(b) end -- „zier“ lehnt krumme Nummern ab: Abgerundet kaufte 2,9 ein anderes Stück
	-- Ein Fehler in einer Aktion darf die Antwort an den Spieler nicht verhindern
	local vor = Ladenstand.merken(p)
	local ok, fehler = pcall(function() -- (ein gekauftes Teil gegen Robux geht nie den Weg über die Coins)
		if not Ladenstand.abfangen(sp, p, was, a, b) then f(sp, p, a, b) end
	end)
	if not ok then warn("[Blechduell] Fehler in Aktion " .. was .. ":", fehler) end
	Ladenstand.nachher(p, vor, was, a, b)
	Ladenstand.merkmale(sp, p)
	schrittePruefen(p)
	S.senden(sp)
	return true
end

-- Neue Antwort von Roblox: Profil schicken (dabei zahlt robuxPass aus, was wartete) und dem Käufer Bescheid geben
Kauf.geklaert = function(sp: Player, neues: string?, id: string?)
	local p = staende[sp]
	if not p then return end
	local anders = Ladenstand.geklaert(sp, p, neues, id)
	S.senden(sp)
	local umziehen = S.nachgeholt
	if anders and umziehen then task.spawn(umziehen, sp) end
	if id ~= "passplus" then return end
	if neues == "gekauft" then
		sagen(sp, "Danke! Pass+ gehört jetzt dir, für immer. Deine Belohnungen liegen im Blech-Pass.")
	elseif neues == "probe" then
		sagen(sp, "Eine Gratis-Probe schaltet den Pass+ nicht frei. Er geht auf, sobald er dir gehört.", false)
	end
end

function S.start()
	Kauf.start()
	Kaufbeleg.start({ von = S.von, gespeichert = S.gespeichert, speichern = function(sp: Player): boolean return S.speichern(sp) end, geliefert = function(sp: Player, id: string)
		sagen(sp, "Danke! Gekauft: " .. (Verkauf.artikel(id) :: any).n .. ".")
		S.senden(sp)
	end })
	Players.PlayerRemoving:Connect(function(sp: any)
		Kauf.weg(sp)
		S.verabschieden(sp)
		staende[sp] = nil
		spaeter[sp] = nil
		geladen[sp] = nil
		sitzNr[sp] = nil
		gehend[sp] = nil
		if aktuell[sp.UserId] == sp then aktuell[sp.UserId] = nil end
	end)
	game:BindToClose(function()
		schliesst = true
		-- Alle gleichzeitig speichern (nacheinander reicht die Abschaltzeit von rund 30 s bei vollem Server nicht)
		local offen = 0
		for _, sp in Players:GetPlayers() do
			offen += 1
			task.spawn(function()
				S.verabschieden(sp, true)
				offen -= 1
			end)
		end
		-- Auch auf Speichervorgänge warten, die schon laufen (der letzte Spieler ist eben gegangen: die Liste oben ist dann leer,
		-- sein Speichern aber noch unterwegs – ohne Warten ginge der Server zu, bevor es fertig ist)
		local bis = os.clock() + 25
		while (offen > 0 or unterwegs > 0) and os.clock() < bis do
			task.wait(0.1)
		end
		schliesst = false -- (nur in den Prüfungen läuft der Server danach weiter)
	end)
	task.spawn(function()
		while true do
			task.wait(120)
			for _, sp in Players:GetPlayers() do
				task.spawn(function() S.speichern(sp) end)
			end
		end
	end)
end

return S
