-- Spielregeln ohne Roblox-Befehle: Level, Rang, Daily-Code, Waffenwerte, Belohnung.
-- Läuft auch außerhalb von Roblox (tests/regeln.test.luau prüft diese Datei mit den Zahlen aus Blechduell).
local D: any = require(script.Parent.Daten)
local P: any = require(script.Parent.PerkDaten)
local RK: any = require(script.Parent.RaketenDaten)

-- Aufsätze, die hier anders sind als in Blechduell: Zwei Texte versprachen Dinge, die es nicht gibt (Minikarte, Laserpunkt), und das Zielfernrohr
-- und der Schalldämpfer machten jede Waffe schlechter. Darum vergrößert das eine wirklich (zoom = Bildwinkel beim Zielen in Grad), der andere
-- streut weniger. Schaden und Feuerrate bleiben.
for platz, neu in {
	sight = { "Zielfernrohr", "Vergrößert beim Zielen, −60 % Streuung, +25 % Reichweite, etwas langsamer", { zoom = 45 } },
	barrel = { "Schalldämpfer", "Gegner hören deine Schüsse nicht, kein Mündungsfeuer, −40 % Streuung, −8 % Schaden", { inacc = 0.6 } },
	grip = { "Laser", "−30 % Streuung", {} },
} :: { [string]: any } do
	for _, a in D.AUFSATZ[platz] do
		if a.n == neu[1] then
			a.d = neu[2]
			for k, v in neu[3] do a.e[k] = v end
		end
	end
end
-- Preise, Magazine, Nachladezeit und Tempo, die hier anders sind (Daten.luau wird erzeugt). Schaden und Feuerrate bleiben auch hier.
do
	local function setze(id: string, neu: { [string]: number }, preis: number?)
		for _, W in D.WAFFEN do
			if W.id == id then
				for k, v in neu do W.d[k] = v end
				if preis then W.p = preis end
			end
		end
	end
	setze("glock", { mag = 18, reload = 0.9, spd = 1.12 })
	setze("pump", {}, 6000)
	setze("m4", { mag = 30, reload = 1.7 }, 24000)
	setze("deagle", { mag = 9, reload = 1.5 }, 28000)
	setze("sniper", {}, 35000)
	setze("lmg", { reload = 3.8, spd = 0.92 })
	D.HELM[2].p = 5000
end

P.VON.sniper.aus = true -- „Scharfschütze“ machte schwächer: nicht mehr im Angebot

local R = {}
R.PERKS = P
R.MAXLEVEL = 100
R.DAILY_LEVEL = 25
R.DAILY_COINS = 1500
R.MIN_SEK = 60 -- ein Match zählt erst ab 60 Sekunden (wie in Blechduell seit 0.52)
R.KOPF = 1.35 -- Kopftreffer: +35 % Schaden (mit Helm nur +10 %)
R.HEIL_ABSCHUSS = 30 -- Deathmatch, Team-Deathmatch, Gun Game: So viel Leben bringt ein Abschuss, Spielern wie Bots (nie über das volle Leben)
R.HEIL_ARTEN = { dm = true, tdm = true, gg = true } :: { [string]: boolean }

-- XP, die man in Level l für das nächste Level braucht (l ab 1)
function R.xpBedarf(l: number): number
	return 120 + (l - 1) * 40 + (if l >= 50 then (l - 49) * (l - 49) * 2.5 else 0)
end

function R.xpMax(): number
	local s = 0
	for l = 1, R.MAXLEVEL - 1 do
		s += R.xpBedarf(l)
	end
	-- aufgerundet: Die Summe endet auf ,5 – gespeichert werden aber ganze XP, und Level 100 muss erreichbar sein
	return math.ceil(s)
end

-- Level aus den gesammelten XP: Level, XP im Level, Bedarf fürs nächste
function R.level(xp: number): (number, number, number)
	xp = math.max(0, math.floor(xp))
	local l = 1
	while l < R.MAXLEVEL and xp >= R.xpBedarf(l) do
		xp -= R.xpBedarf(l)
		l += 1
	end
	if l >= R.MAXLEVEL then
		return R.MAXLEVEL, 0, 0
	end
	return l, xp, R.xpBedarf(l)
end

function R.rang(level: number)
	local r = D.RAENGE[1]
	for _, x in D.RAENGE do
		if level >= x.l then
			r = x
		end
	end
	return r
end

-- Daily-Code des Tages (Tag nach Weltzeit). Dieselbe Rechnung wie im Browser-Spiel: Wort Nr. (Tag·7+3) mod 31, dahinter 1500.
function R.tagNr(unix: number): number
	return math.floor(unix / 86400)
end

function R.dailyCode(unix: number): string
	local W = D.DAILY
	return W[(R.tagNr(unix) * 7 + 3) % #W + 1] .. tostring(R.DAILY_COINS)
end

function R.codeNorm(s: string): string
	return (string.gsub(string.upper(s), "[^%w]", ""))
end
-- Ist das irgendein Daily-Code, egal von welchem Tag? (So darf kein verteilbarer Code heißen, siehe Codes.luau)
function R.istDaily(wort: string): boolean
	for _, w in D.DAILY do
		if w .. tostring(R.DAILY_COINS) == wort then return true end
	end
	return false
end

-- Seltenheit der Ausrüstung: nur Farbe und Wort im Arsenal, wie bei den Skins (Kennungen aus PerkDaten.SELTEN). Kein Wert hängt daran.
R.SELTEN = { blaster = "c", glock = "c", mp5 = "u", pump = "u", ak47 = "r", m4 = "r", deagle = "e", sniper = "e", lmg = "l" } :: { [string]: string }
R.SELTEN_STUFE = { weste = { "u", "r", "e" }, helm = { "r" } } :: { [string]: { string } }
local AUFSATZ_SELTEN = { "c", "u", "r" }
-- art: „weste“, „helm“ oder Platz eines Aufsatzes („sight“, „barrel“, „mag“, „grip“); Stufe 0 (nichts angelegt) hat keine
function R.seltenStufe(art: string, stufe: number): string?
	return (R.SELTEN_STUFE[art] or AUFSATZ_SELTEN)[stufe]
end

-- Werte einer Waffe mit Aufsätzen (wie applyLoadout im Spiel). att = {Visier, Lauf, Magazin, Griff}, jeweils 0–3.
export type Werte = {
	wi: number, dmg: number, rate: number, mag: number, reload: number, bspd: number, range: number, count: number,
	spread: number, inacc: number, acc: number, adsI: number, sg: boolean, ex: number, spd: number, sil: boolean,
	rec: number, reichweite: number, ruestung: number, kopf: number,
	maxHp: number, mass: number, sprung: number, spruenge: number, faecher: number, p: any?, zoom: number?,
	abfall: number?, -- Raketenkrieg mit gekaufter Reichweite: Bis hierhin wird Schrot schwächer (die Reichweite von vorher)
	endlos: boolean?, -- private Runde: Das Magazin wird nie leer
}

function R.waffe(wi: number, att: { number }?, weste: number?, helm: number?): Werte
	local W = D.WAFFEN[wi] or D.WAFFEN[1]
	local d = W.d
	local s: Werte = {
		wi = wi, dmg = d.dmg, rate = d.rate, mag = d.mag, reload = d.reload, bspd = d.bspd, range = d.range, count = d.count,
		spread = d.spread, inacc = d.inacc, acc = 1, adsI = if d.adsI ~= nil then d.adsI else 0.3, sg = d.sg == 1,
		ex = (d.ex or 0) / D.MASS, spd = d.spd, sil = false, rec = W.rec, reichweite = 0, ruestung = 1, kopf = R.KOPF,
		maxHp = 100, mass = 1, sprung = 1, spruenge = 1, faecher = 0, p = nil,
	}
	for n, k in D.AUFSATZ_PLATZ do
		local a = D.AUFSATZ[k][((att and att[n]) or 0) + 1]
		local e = a and a.e
		if e then
			if e.inacc then
				s.inacc *= e.inacc
				s.acc *= e.inacc
			end
			if e.range then s.range *= e.range end
			if e.rate then s.rate *= e.rate end
			if e.bspd then s.bspd *= e.bspd end
			if e.dmg then s.dmg *= e.dmg end
			if e.mag then s.mag = math.floor(s.mag * e.mag + 0.5) end
			if e.reload then s.reload *= e.reload end
			if e.spd then s.spd *= e.spd end
			if e.sil then s.sil = true end
			if e.zoom then s.zoom = e.zoom end
		end
	end
	local v = D.WESTE[(weste or 0) + 1]
	if v then
		if v.a then s.ruestung *= v.a end
		if v.spd then s.spd *= v.spd end
	end
	local h = D.HELM[(helm or 0) + 1]
	if h and h.h then s.kopf = h.h end
	-- Reichweite in Studs: Kugeltempo × Flugzeit
	s.reichweite = s.bspd * s.range / D.MASS
	return s
end

-- ---------- Klassik: Fähigkeiten ----------
-- Angebot nach einer Runde: n verschiedene Fähigkeiten, gewichtet nach Seltenheit, nur solche unter ihrer Höchststufe (offer im Spiel)
function R.perkAngebot(ups: { [string]: number }, n: number, zufall: (() -> number)?): { string }
	local z = zufall or math.random
	local topf: { any } = {}
	for _, u in P.LISTE do
		if not u.aus and (ups[u.id] or 0) < u.max then table.insert(topf, u) end
	end
	local aus = {}
	while #aus < n and #topf > 0 do
		local summe = 0
		for _, u in topf do summe += P.SELTEN[u.r].w end
		local x = z() * summe
		local k = #topf
		for i, u in topf do
			x -= P.SELTEN[u.r].w
			if x <= 0 then
				k = i
				break
			end
		end
		table.insert(aus, table.remove(topf, k).id)
	end
	return aus
end

-- Werte eines Roboters in Klassik: Blaster plus alle gewählten Fähigkeiten (ups: Kennung → Stufe)
function R.perkWerte(ups: { [string]: number }): Werte
	local st = P.GRUND()
	for _, u in P.LISTE do
		for _ = 1, math.min(u.max, ups[u.id] or 0) do u.f(st) end
	end
	local s = R.waffe(1)
	s.dmg, s.rate, s.mag, s.reload, s.bspd, s.range, s.count, s.spread = st.dmg, st.rate, st.mag, st.reload, st.bspd, st.range, st.count, st.spread
	s.spd = st.speed / 270
	s.ruestung = st.armor
	s.maxHp = st.maxHp
	s.mass = st.radius / 22
	s.sprung = (st.jumpV / 430) ^ 2 -- Sprunghöhe wächst mit dem Quadrat des Absprungtempos
	s.spruenge = st.jumps
	-- Mehrere Kugeln fliegen als Fächer: enger als im Browser-Spiel (dort Streuung × (Kugeln − 1), höchstens 1,25), sonst ging fast jede vorbei
	s.faecher = if st.count > 1 then math.min(0.25, st.spread * (st.count - 1) * 0.4) else 0
	s.reichweite = s.bspd * s.range / D.MASS
	s.p = st
	return s
end

-- Preis eines Aufsatzes: richtet sich nach dem Preis der Waffe (bis zur LMG ist das mehr, bei billigen Waffen viel weniger als im Browser-Spiel)
function R.aufsatzPreis(wi: number, platz: string, stufe: number): number
	local a = D.AUFSATZ[platz][stufe + 1]
	if not a or not a.p then return 0 end
	return math.floor(a.p * math.max(0.1, D.WAFFEN[wi].p / 40000) / 100 + 0.5) * 100
end

-- Schaden eines Treffers. Schrot wird mit der Entfernung schwächer (auf voller Reichweite noch 35 %).
function R.schaden(s: Werte, abstand: number, kopf: boolean, kopfFaktor: number, ruestung: number): number
	local dm = s.dmg
	if s.sg then
		local f = math.clamp(abstand / math.max(1, s.abfall or s.reichweite), 0, 1)
		dm *= 1 - 0.65 * f
	end
	if kopf then dm *= kopfFaktor end
	return dm * ruestung
end

-- ---------- Zombies ----------
-- Preise im Zombie-Shop (Kennung der Waffe → Punkte); Server, Shop und Anzeige lesen alle diese Liste
R.ZM_PREIS = { glock = 500, mp5 = 1000, pump = 1250, deagle = 1500, ak47 = 1750, m4 = 2000, sniper = 2750, jagd = 3000, rpg = 3000, lmg = 3500 } :: { [string]: number }

-- ---------- Raketenkrieg ----------
RK.ZEIT = 360 -- Spielzeit 6 Minuten (im Browser-Spiel 12): So kommt der Endspurt, bevor ein Kern fällt
R.RAK = RK
-- Leben des Kerns: Teams zu zweit 5.000, zu dritt 7.500
function R.rkKern(teamGroesse: number): number
	return RK.KERN_TEAM * (if teamGroesse >= 3 then 3 else 2)
end
-- Ort einer Rakete t Sekunden nach dem Start (Flugzeit T, Maße in Studs): erst senkrecht hoch, dann im Bogen zum Ziel.
-- Zweiter Wert: Anteil des Bogens (0 beim Steigen, 1 am Ziel). flach = Faktor für eine flachere Bahn (Tarnkappe).
function R.rkOrt(p0: Vector3, p1: Vector3, T: number, t: number, flach: number?): (Vector3, number)
	local F = RK.FLUG
	local u = math.clamp(t / T, 0, 1)
	local hoch = F.hoch / D.MASS
	if u < F.steig then
		local e = u / F.steig
		return Vector3.new(p0.X, p0.Y + e * e * hoch, p0.Z), 0
	end
	local q = (u - F.steig) / (1 - F.steig)
	local weit = Vector3.new(p1.X - p0.X, 0, p1.Z - p0.Z).Magnitude * D.MASS
	local bogen = math.clamp(weit * F.bogen, F.bogenMin, F.bogenMax) * (flach or 1) / D.MASS
	return Vector3.new(p0.X + (p1.X - p0.X) * q, p0.Y + (1 - q) * hoch + 4 * bogen * q * (1 - q), p0.Z + (p1.Z - p0.Z) * q), q
end
-- Endspurt: in den letzten 4 Minuten (höchstens ein Drittel der Spielzeit, bei 6 Minuten also 2) gibt es doppelt so viel Schrott
function R.rkEndspurt(rest: number, zeit: number): boolean
	return zeit > 0 and rest <= math.min(RK.ENDSPURT, zeit / 3)
end
-- Preis fürs Heilen am eigenen Kern
function R.rkHeilPreis(fehlt: number): number
	return math.max(RK.HEILEN.min, math.ceil(fehlt * RK.HEILEN.p))
end

-- Rakete selbst lenken: Der Käufer schiebt den Zielpunkt am Boden der Gegner-Basis, die Flugzeit bleibt. Der Rechner des Spielers schickt nur
-- eine Richtung (x und z, zusammen höchstens 1 lang); wohin das führt, rechnet allein der Server (Server/Raketen). Längen in Studs.
R.RK_LENK = {
	feld = 45, -- so weit weg vom Kern lässt sich höchstens zielen
	tempo = 26, -- so schnell wandert der Zielpunkt (Studs je Sekunde)
	kraft = 70, -- so schnell ändert er seine Richtung (Studs je Sekunde²)
	start = { 20, 32 }, -- so weit daneben liegt er beim Abheben
	allein = 0.6, -- so viel Wirkung hat eine Rakete, die niemand lenkt (Schaden am Kern, Dauer des EMP, Beute des Magneten)
	genau = 0.6, -- Anteil des Schadens für ein Bauwerk, das man genau trifft (sonst RaketenDaten.BAUTEN_ANTEIL)
	takt = 1 / 15, -- so oft meldet der Rechner des Spielers seine Richtung
	stumm = 1.5, -- so lange darf keine Meldung kommen, dann fliegt sie allein
	still = 2.5, -- hat er bis dahin nach dem Abheben nie gelenkt, ebenso
	fest = 0.6, -- so kurz vor dem Einschlag ändert Loslassen nichts mehr
	stoer = { 2.5, 6 }, -- Störung: So schnell zieht es den Zielpunkt weg, ohne und mit Raketenabwehr am Ziel (Studs je Sekunde)
	haken = { 4, 0.55 }, -- weicht die Rakete dem Geschoss der Abwehr so weit aus, trifft es nur noch mit diesem Anteil
}
-- Verbesserungen für die Raketen des Teams, nur für dieses Match (Kauf-Nummern 24, 25 und 26)
R.RK_VERB = {
	{ id = "lenk", n = "Bessere Lenkung", p = 200, d = "Lenkt 30 % schneller, halbe Störung", mal = 1.3, stoer = 0.5 },
	{ id = "panzer", n = "Dicke Hülle", p = 300, d = "Hält jeden 3. Treffer der Abwehr aus", ab = 1 / 3 },
	{ id = "kopf", n = "Größerer Sprengkopf", p = 400, d = "+15 % Schaden", mal = 1.15 },
}
-- Ein Schritt des Zielpunkts: richtung = Wunsch, stoer = Störung (Studs je Sekunde), mitte = Kern am Ziel, halb = halbe Karte (innen).
-- Antwort: neuer Zielpunkt, neue Geschwindigkeit
function R.rkLenken(ziel: Vector3, v: Vector3, richtung: Vector3, stoer: Vector3, mal: number, mitte: Vector3, halb: Vector3, dt: number): (Vector3, Vector3)
	local L = R.RK_LENK
	local w = Vector3.new(richtung.X, 0, richtung.Z)
	if w.Magnitude > 1 then w = w.Unit end
	local fehlt = w * L.tempo * mal - v
	local schritt = L.kraft * mal * dt
	v = if fehlt.Magnitude <= schritt then v + fehlt else v + fehlt.Unit * schritt
	local neu = R.rkFeld(ziel + (v + stoer) * dt, mitte, halb)
	-- Am Rand (Kreis um den Kern, Kartengrenze) geht das Tempo nach außen verloren. Sonst klebte der Zielpunkt dort noch, wenn man schon zurücklenkt.
	local ab = Vector3.new(neu.X - mitte.X, 0, neu.Z - mitte.Z)
	if ab.Magnitude > L.feld - 0.01 then
		local raus = v:Dot(ab.Unit)
		if raus > 0 then v -= ab.Unit * raus end
	end
	if math.abs(neu.X) > halb.X - 0.01 and v.X * neu.X > 0 then v = Vector3.new(0, 0, v.Z) end
	if math.abs(neu.Z) > halb.Z - 0.01 and v.Z * neu.Z > 0 then v = Vector3.new(v.X, 0, 0) end
	return neu, v
end
-- Der Zielpunkt bleibt in der Gegner-Basis und auf der Karte
function R.rkFeld(p: Vector3, mitte: Vector3, halb: Vector3): Vector3
	local ab = Vector3.new(p.X - mitte.X, 0, p.Z - mitte.Z)
	if ab.Magnitude > R.RK_LENK.feld then ab = ab.Unit * R.RK_LENK.feld end
	return Vector3.new(math.clamp(mitte.X + ab.X, -halb.X, halb.X), p.Y, math.clamp(mitte.Z + ab.Z, -halb.Z, halb.Z))
end

-- ---------- Abstimmung: sieben feste Portale ----------
-- Jede Spielart hat ihr eigenes Portal, in jeder Pause am selben Ort (Wunsch des Besitzers). Der Platz in dieser Liste ist die Nummer des Portals und die
-- der Stimme; wo Nummer 1 bis 7 in der Halle stehen, legt allein die Halle fest.
R.PORTALE = { "dm", "tdm", "gg", "bz", "kl", "rk", "zm" }
-- Farbe je Spielart: Rand und Schild des Portals (client/Portalstoff.luau hat dieselben Werte), Boden davor und Kachel im Menü
R.PORTALFARBE = { dm = "#ff2c30", tdm = "#407cff", gg = "#ffc838", bz = "#6ec4ff", kl = "#b056ff", rk = "#ff7a18", zm = "#9cf032" } :: { [string]: string }
R.PORTALFARBE2 = { tdm = "#ff3a34" } :: { [string]: string } -- zwei Heere: die andere Hälfte des Portals und seines Wegs

-- Klassik nur auf normal großen Karten (auf den riesigen wären die Wege zu lang), Blitz nur auf den großen (wie im Browser-Spiel). Zombies spielen immer im Sperrwerk
function R.karteErlaubt(modus: string, gross: boolean): boolean
	if modus == "bz" then return gross end
	return not (gross and modus == "kl")
end

-- Welche Karte steht in dieser Pause hinter welchem Portal? gross[i]: ist Karte i eine große; gezeigt[Spielart][Karte]: in welcher Pause dort zuletzt;
-- gespielt: Karte des letzten Matches (kommt nicht gleich wieder); nr: Nummer dieser Pause (wird in gezeigt eingetragen).
-- Jedes Portal geht seine Karten reihum durch – die am längsten nicht gezeigte zuerst, Zufall unter gleichen –, und nie steht eine Karte an zwei Portalen.
-- Die Spielarten mit der kleinsten Auswahl suchen zuerst aus. Raketenkrieg und Zombies haben ihre eigene Karte: Dort steht 0.
function R.portalKarten(gross: { boolean }, gezeigt: { [string]: { [number]: number } }, gespielt: number?, nr: number): { [string]: number }
	local aus: { [string]: number } = { rk = 0, zm = 0 }
	local belegt: { [number]: boolean } = {}
	if gespielt then belegt[gespielt] = true end
	for _, m in { "bz", "kl", "dm", "tdm", "gg" } do
		local z = gezeigt[m] or {}
		gezeigt[m] = z
		local best: number, l: { number } = math.huge, {}
		for i, g in gross do
			if belegt[i] or not R.karteErlaubt(m, g) then continue end
			local wann = z[i] or 0
			if wann < best then best, l = wann, { i } elseif wann == best then table.insert(l, i) end
		end
		local k = l[math.random(1, #l)]
		aus[m], belegt[k], z[k] = k, true, nr
	end
	return aus
end

-- Welches Portal gewinnt? zaehl: Stimmen je Portal, gespielt: in welchem Match jede Spielart zuletzt dran war. Die meisten Stimmen; bei Gleichstand der Zufall
-- unter den besten. Hat niemand gestimmt, kommt dran, was am längsten nicht gespielt wurde.
function R.wahlSieger(zaehl: { number }, gespielt: { [string]: number }, bisher: number?): number
	local stimmt = false
	for i in R.PORTALE do
		if (zaehl[i] or 0) > 0 then stimmt = true end
	end
	local best: number, l: { number } = -math.huge, {}
	for i, m in R.PORTALE do
		local wert = if stimmt then zaehl[i] or 0 else -(gespielt[m] or 0)
		if wert > best then best, l = wert, { i } elseif wert == best then table.insert(l, i) end
	end
	if bisher and table.find(l, bisher) then return bisher end -- bei Gleichstand bleibt es bei der Karte, die schon vorgebaut wird
	return l[math.random(1, #l)]
end

return R
