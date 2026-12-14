-- Spielregeln ohne Roblox-Befehle: Level, Rang, Daily-Code, Waffenwerte, Belohnung.
-- Läuft auch außerhalb von Roblox (tests/regeln.test.luau prüft diese Datei mit den Zahlen aus Blechduell).
local D: any = require(script.Parent.Daten)
local P: any = require(script.Parent.PerkDaten)
local RK: any = require(script.Parent.RaketenDaten)

local R = {}
R.PERKS = P
R.MAXLEVEL = 100
R.DAILY_LEVEL = 25
R.DAILY_COINS = 1500
R.MIN_SEK = 60 -- ein Match zählt erst ab 60 Sekunden (wie in Blechduell seit 0.52)
R.KOPF = 1.35 -- Kopftreffer: +35 % Schaden (mit Helm nur +10 %)

-- XP, die man in Level l für das nächste Level braucht (l ab 1)
function R.xpBedarf(l: number): number
	return 120 + (l - 1) * 40 + (if l >= 50 then (l - 49) * (l - 49) * 2.5 else 0)
end

function R.xpMax(): number
	local s = 0
	for l = 1, R.MAXLEVEL - 1 do
		s += R.xpBedarf(l)
	end
	return s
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

-- Werte einer Waffe mit Aufsätzen (wie applyLoadout im Spiel). att = {Visier, Lauf, Magazin, Griff}, jeweils 0–3.
export type Werte = {
	wi: number, dmg: number, rate: number, mag: number, reload: number, bspd: number, range: number, count: number,
	spread: number, inacc: number, acc: number, adsI: number, sg: boolean, ex: number, spd: number, sil: boolean,
	rec: number, reichweite: number, ruestung: number, kopf: number,
	maxHp: number, mass: number, sprung: number, spruenge: number, faecher: number, p: any?,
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
	-- Mehrere Kugeln fliegen als Fächer (im Spiel: Bogen = Streuung × (Kugeln − 1), höchstens 1,25)
	s.faecher = if st.count > 1 then math.min(1.25, st.spread * (st.count - 1)) else 0
	s.reichweite = s.bspd * s.range / D.MASS
	s.p = st
	return s
end

-- Preis eines Aufsatzes: teurere Waffen, teurere Aufsätze (attPrice im Spiel)
function R.aufsatzPreis(wi: number, platz: string, stufe: number): number
	local a = D.AUFSATZ[platz][stufe + 1]
	if not a or not a.p then return 0 end
	return math.floor(a.p * (1 + (wi - 1) * 0.2) / 100 + 0.5) * 100
end

-- Schaden eines Treffers. Schrot wird mit der Entfernung schwächer (auf voller Reichweite noch 35 %).
function R.schaden(s: Werte, abstand: number, kopf: boolean, kopfFaktor: number, ruestung: number): number
	local dm = s.dmg
	if s.sg then
		local f = math.clamp(abstand / math.max(1, s.reichweite), 0, 1)
		dm *= 1 - 0.65 * f
	end
	if kopf then dm *= kopfFaktor end
	return dm * ruestung
end

-- Belohnung am Matchende. st = {k Abschüsse, d Schaden, hs Kopfschüsse, bs beste Serie, t Sekunden, sieg, zm Zombie-Modus, r Runden, rs Rundensiege in Klassik}
function R.belohnung(st: any): { xp: number, coins: number, zaehlt: boolean, teile: { { any } } }
	local teile = {}
	local zm = st.zm == true
	local min = math.max(0, st.t or 0) / 60
	local zaehlt = (st.t or 0) >= R.MIN_SEK and ((st.k or 0) > 0 or (st.d or 0) >= 100 or (zm and (st.r or 0) > 0))
	if (st.k or 0) > 0 then table.insert(teile, { "Abschüsse ×" .. st.k, st.k * (if zm then 6 else 35) }) end
	if (st.hs or 0) > 0 then table.insert(teile, { "Kopfschüsse ×" .. st.hs, st.hs * (if zm then 2 else 10) }) end
	if (st.d or 0) > 0 then
		table.insert(teile, { "Schaden " .. math.floor(st.d + 0.5), math.floor((if zm then math.min(st.d / 80, (st.k or 0) * 6) else st.d / 12) + 0.5) })
	end
	if zm and (st.r or 0) > 0 then table.insert(teile, { "Runden überstanden ×" .. st.r, st.r * 40 }) end
	if (st.rs or 0) > 0 then table.insert(teile, { "Rundensiege ×" .. st.rs, st.rs * 35 }) end
	if not zm and (st.bs or 0) >= 3 then table.insert(teile, { "Beste Serie: " .. st.bs, math.min(200, (st.bs - 2) * 20) }) end
	if st.sieg and zaehlt then table.insert(teile, { "Matchsieg", math.floor(150 * math.clamp(min / 3, 0.4, 1) + 0.5) }) end
	local xp = 0
	for _, t in teile do xp += t[2] end
	xp = math.floor(xp * 1.3 + 0.5) -- online zählt 1,3-fach (Roblox ist immer online)
	local coins = if zaehlt then math.floor(xp * 0.35 + (if st.sieg then 40 else 10) + 0.5) else 0
	return { xp = xp, coins = coins, zaehlt = zaehlt, teile = teile }
end

function R.levelCoins(l: number): number
	return 50 + l * 10
end

-- ---------- Raketenkrieg ----------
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
-- Endspurt: in den letzten 4 Minuten (höchstens ein Drittel der Spielzeit) gibt es doppelt so viel Schrott
function R.rkEndspurt(rest: number, zeit: number): boolean
	return zeit > 0 and rest <= math.min(RK.ENDSPURT, zeit / 3)
end
-- Preis fürs Heilen am eigenen Kern
function R.rkHeilPreis(fehlt: number): number
	return math.max(RK.HEILEN.min, math.ceil(fehlt * RK.HEILEN.p))
end

return R
