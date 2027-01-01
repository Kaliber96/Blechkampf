--!strict
-- Bosse der Zombies: wer wann kommt, wie sie laufen, was sie können. Der Server entscheidet über jeden Treffer.
-- Jede Fähigkeit ist ein kleiner Ablauf (Coroutine), der aus denselben Bausteinen besteht: Warnfläche malen, warten, zuschlagen, verschnaufen. BO.denken führt
-- ihn bei jedem Takt weiter. Fällt der Boss oder endet das Match mitten darin, wird der Ablauf einfach nicht weitergeführt und BO.weg räumt auf.
-- Getroffen wird nur, wer wirklich in der gemalten Fläche steht (BossBau.drin – dieselbe Rechnung, nach der die Spieler sie zeichnen).
-- Gestalt: shared/BossBau.luau. Bewegung und Effekte: client/Bossbild.luau. Kampf.luau und Main.server.luau rufen hier nur an wenigen Stellen herein.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local RS = game:GetService("ReplicatedStorage")
local Netz = require(RS.Shared.Netz)
local BB = require(RS.Shared.BossBau)
local Karten = require(script.Parent.Karten)
local Weg = require(script.Parent.Bossweg)
local ZmWege = require(script.Parent.ZmWege)
local Regelwerk = require(script.Parent.Rundenregeln) -- private Runden: Härte

local BO = {}
local Effekt = Netz.holen("Effekt")
local K: any = nil -- Kampf.luau (trägt sich in BO.anbinden ein: Zwei Module dürfen sich nicht gegenseitig laden)
function BO.anbinden(kampf: any) K = kampf end

-- ---------- Wer kommt wann? ----------
-- hp: Vielfaches des Zombie-Lebens dieser Welle (ab Welle 50 wächst es für Bosse langsamer: Wellen.BOSS_LEBEN). tempo: gegenüber den Zombies der Welle. pts: Punkte für den, der ihn erledigt; belohnung: für alle.
-- flieger: b.hoch bestimmt seine Höhe, tief = so dicht am Boden. auftritt: Sekunden, wenn länger als sonst. luft: so viel Platz ringsum braucht er. rand: so weit außen trifft eine Rakete noch voll.
-- sc, breite, dmg, reich: wie bei den anderen Arten (Kampf.zombieArt). dreh: Bogenmaß je Sekunde. taten: Fähigkeiten, siehe unten.
BO.ARTEN = {
	koenig = { n = "Schrottkönig", hp = 49, dmg = 1, sc = 1, pts = 400, breite = 3.2, tempo = 0.62, reich = 1, belohnung = 1000, dreh = 4, nah = 6 },
	saege = { n = "Sägewalze", hp = 35, dmg = 1, sc = 1, pts = 600, breite = 3.2, tempo = 0.95, reich = 1, belohnung = 1250, dreh = 5, nah = 12 },
	magnet = { n = "Magnetkoloss", hp = 15, dmg = 1, sc = 1, pts = 700, breite = 3.2, tempo = 0.55, reich = 1, belohnung = 1500, dreh = 2.6, nah = 14 },
	hornisse = { n = "Schrotthornisse", hp = 17, dmg = 1, sc = 1, pts = 700, breite = 3.2, tempo = 0.9, reich = 1, belohnung = 1500, dreh = 6, nah = 17, flieger = true, tief = 3.5, kreist = true },
	ofen = { n = "Glutofen", hp = 20, dmg = 1, sc = 1, pts = 800, breite = 3.2, tempo = 0.5, reich = 1, belohnung = 1750, dreh = 2.4, nah = 13 },
	drache = { n = "Schrottdrache", hp = 19, dmg = 1, sc = 1, pts = 1000, breite = 3.2, tempo = 0.8, reich = 1, belohnung = 2500, dreh = 2.6, nah = 15, flieger = true, tief = 4.2, auftritt = 3.6, rand = 5.5 },
	titan = { n = "Haldentitan", hp = 29, dmg = 1, sc = 1, pts = 2000, breite = 3.2, tempo = 0.36, reich = 1, belohnung = 5000, dreh = 1.2, nah = 20, auftritt = 4.2, luft = 5.5, rand = 8.5,
		-- sechs Arme, jeder mit eigenem Leben (Anteil am ganzen): abgeschossen fehlt ihm, was dieser Arm konnte
		arme = { "saegeL", "saegeR", "faustL", "faustR", "rohrL", "rohrR" }, armLeben = 0.05 },
} :: { [string]: any }
for id, a in BO.ARTEN do
	a.id = id
	a.boss = true
end

-- Ist diese Zombie-Art ein Boss? („boss“ ist der alte Name des Schrottkönigs)
function BO.ist(art: any): boolean
	return type(art) == "string" and BO.ARTEN[art] ~= nil
end

-- Plan der Wellen. Ab 105 gemischt: alle 5 Wellen der nächste, alle 25 Wellen zwei zugleich.
BO.PLAN = { [10] = { "koenig" }, [20] = { "koenig" }, [30] = { "saege" }, [35] = { "magnet" }, [40] = { "hornisse" }, [45] = { "ofen" }, [50] = { "drache" },
	[75] = { "drache", "magnet" }, [100] = { "titan" } } :: { [number]: { string } }
BO.REIHE = { "saege", "hornisse", "ofen", "magnet", "drache" } :: { string }
BO.PAARE = { { "saege", "hornisse" }, { "magnet", "ofen" }, { "drache", "saege" }, { "hornisse", "titan" } } :: { { string } }
function BO.fuerWelle(r: number): (string?, string?)
	if r < 10 or r % 5 ~= 0 or (r < 30 and r % 10 ~= 0) then return nil, nil end
	local p = BO.PLAN[r]
	if not p then
		if r > 100 and r % 25 == 0 then
			p = BO.PAARE[(r // 25 - 5) % #BO.PAARE + 1]
		else
			p = { BO.REIHE[(r // 5 - 11) % #BO.REIHE + 1] }
		end
	end
	return p[1], p[2]
end

-- Für Main.server: Angaben am Workspace für den Lebensbalken (Boss… für den ersten, Boss2… für einen zweiten); nil = keiner
local BALKEN = { "Boss", "Boss2" }
function BO.angaben(liste: { any })
	for i, n in BALKEN do
		local k = liste[i]
		workspace:SetAttribute(n .. "Name", if k then k.name else nil)
		workspace:SetAttribute(n .. "Max", if k then math.ceil(k.maxHp) else nil)
		workspace:SetAttribute(n .. "Leben", if k then math.max(0, math.ceil(k.hp)) else nil)
	end
end
-- Wo er auftaucht: die nächste Stelle mit genug Platz ringsum
function BO.startort(p: Vector3): Vector3
	local s = Weg.stelle(p)
	return if s then Vector3.new(s.X, if ZmWege.an then s.Y + 3.4 else p.Y, s.Z) else p
end
-- Meldung zur Welle
function BO.ansage(r: number, id: string?, id2: string?): string
	if not id then return "Welle " .. r end
	if id2 then return "Welle " .. r .. " – zwei Bosse: " .. BO.ARTEN[id].n .. " und " .. BO.ARTEN[id2].n end
	return if id == "koenig" then "Welle " .. r .. " – der Schrottkönig kommt!" else "Welle " .. r .. " – Boss: " .. BO.ARTEN[id].n
end

-- Härte: Schaden und Pausen. Die Warnzeiten hängen nicht daran (nur unter Welle 30 sind sie länger).
function BO.stufe(r: number): number
	if r <= 10 then return 0.45 end
	if r <= 20 then return 0.45 + 0.035 * (r - 10) end
	if r <= 30 then return 0.8 + 0.02 * (r - 20) end
	return math.min(1.7, 1 + 0.02 * (r - 30))
end
-- Leben als Vielfaches des Zombie-Lebens. In Welle 10 sind die Zombies noch so schwach, dass er sonst nach ein paar Sekunden fiele; kommen zwei zugleich, hat jeder weniger
function BO.leben(id: string, r: number, zwei: boolean?): number
	return BO.ARTEN[id].hp * (if r <= 10 then 1.25 else 1) * (if zwei then 0.7 else 1)
end
-- Ab Welle 35 drängt er mehr: kürzere Lücken und Pausen, und in der zweiten Hälfte hängt er manchmal gleich den nächsten Angriff an (BO.KETTE). Die Warnzeiten bleiben immer gleich lang
function BO.eile(r: number): number return if r >= 35 then 0.75 else 1 end
BO.KETTE_CHANCE = 0.5
BO.KETTE_SEK = 0.45 -- so kurz ist die Lücke dazwischen
BO.KETTE = { saegenwurf = true, kreisel = true, hagel = true, polschlag = true, umpolen = true, stachelregen = true, schwarmstern = true, windstoss = true, glutwurf = true, feuerstoss = true, dampfring = true, schaufel = true,
	feueratem = true, schwanzhieb = true, biss = true, faustregen = true, rohrfeuer = true } :: { [string]: boolean }
-- diese Angriffe malen schon viele Flächen auf einmal: kein Wurf hinterher
local VIELE = { hagel = true, stachelregen = true, schwarmstern = true, glutwurf = true, himmelsfeuer = true, haldenbeben = true, kernlicht = true, flakhagel = true } :: { [string]: boolean }
local VOLL = { ueberhitzen = true, armab = true } :: { [string]: boolean } -- die großen Lücken bleiben ganz
BO.HOECHSTENS = 45 -- kein einzelner Treffer nimmt mehr (volles Leben: 100)
BO.RUHE = 1 -- so viele Sekunden nach einem Treffer trifft kein Boss denselben Spieler noch einmal (Glut am Boden zählt nicht als Treffer, wartet dann aber auch)
BO.FENSTER = { sek = 1.5, summe = 80 } -- alle Bosse zusammen nehmen einem Spieler in dieser Zeit höchstens so viel: Niemand fällt aus vollem Leben in einer Kette
-- Druck je Welle. vor: so weit zielt er in die Laufrichtung voraus (Sekunden). nach: Anteil der Angriffe, denen er etwas hinterherwirft (BO.NACH). pause: Verschnaufen zwischen zwei Angriffen.
-- Die Wellen 10 und 20 (Schrottkönig) bleiben zum Lernen: wenig voraus, seltener ein Wurf hinterher, und der mit längerer Warnung
-- Hornisse und Titan trafen sonst deutlich seltener als die anderen: Sie zielen etwas weiter voraus und verschnaufen kürzer
function BO.druck(r: number, id: string?): { vor: number, nach: number, pause: number, zahl: number, warn: number }
	if r <= 10 then return { vor = 0.2, nach = 0.5, pause = 1, zahl = 3, warn = 1.2 } end
	if r <= 20 then return { vor = 0.3, nach = 0.45, pause = 0.95, zahl = 4, warn = 1.1 } end
	if id == "hornisse" or id == "titan" then return { vor = 0.65, nach = 1, pause = 0.8, zahl = 5, warn = 1.05 } end
	return { vor = 0.45, nach = 0.9, pause = 0.85, zahl = 4, warn = 1.05 }
end
-- Folgeangriff: Läuft jemand gerade aus der Fläche, wirft der Boss ihm Kreise in den Weg. Sie schlagen kurz nach dem ersten Angriff ein und liegen so, dass immer eine Seite
-- frei bleibt: Wer hinsieht, kommt heraus, wer blind weiterläuft, wird ab und zu getroffen. art: was fliegt (Bosseffekt.luau), r: Größe, schaden: bei Härte 1
BO.NACH = {
	koenig = { art = "brocken", r = 6.5, schaden = 24 }, saege = { art = "brocken", r = 6, schaden = 24 }, magnet = { art = "brocken", r = 6.5, schaden = 24 }, hornisse = { art = "stachel", r = 6.8, schaden = 22 },
	ofen = { art = "glut", r = 6.5, schaden = 24 }, drache = { art = "glut", r = 6.5, schaden = 26 }, titan = { art = "brocken", r = 6.8, schaden = 26 }, waechter = { art = "brocken", r = 6, schaden = 24 },
} :: { [string]: { art: string, r: number, schaden: number } }
BO.AUFTRITT = 2.6
BO.BOGEN = 11 -- so hoch springt er (Bossbild.luau zeichnet denselben Bogen)
BO.UMBAU = 1.8

-- ---------- Bausteine ----------
local jetzt = os.clock
local naechsteFlaeche = 0
local RUNTER = Vector3.new(0, -1, 0)
local function flach(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end
local function richtung(v: Vector3, sonst: Vector3): Vector3
	local f = flach(v)
	return if f.Magnitude > 0.05 then f.Unit else sonst
end
local function drehen(v: Vector3, w: number): Vector3
	local c, s = math.cos(w), math.sin(w)
	return Vector3.new(v.X * c - v.Z * s, 0, v.X * s + v.Z * c)
end

-- Fuß des Bosses auf dem Boden
local function fuss(b: any): Vector3
	return b.k.wurzel.Position - Vector3.new(0, 2.3 * b.art.sc, 0)
end
-- Höhe der Fläche, auf der man an dieser Stelle steht (Kiste, Dach, Boden)
local function standhoehe(p: Vector3): number
	local t = workspace:Raycast(p + Vector3.new(0, 0.5, 0), RUNTER * 40, Karten.strahlKarte())
	return if t then t.Position.Y elseif ZmWege.an then ZmWege.bodenBei(p) else 0
end
-- Höhe des Bodens, auf dem Bosse laufen (auf den gewöhnlichen Karten immer 0)
local function grund(p: Vector3): number return if ZmWege.an then ZmWege.bodenBei(p) else 0 end
local function warte(sek: number)
	local bis = jetzt() + sek
	repeat coroutine.yield() until jetzt() >= bis
end

-- Meldung an alle: „Dieser Boss tut jetzt das.“ Zeiten sind Dauern (die Uhren der Rechner gehen verschieden)
local function lueckeSek(b: any, tat: string?, sek: number): number
	if sek <= 0 or (tat and VOLL[tat]) then return sek end
	return if b.kette then math.min(sek, BO.KETTE_SEK) else sek * b.eile
end
local function melden(b: any, tat: string, e: any?)
	local m = e or {}
	if m.luecke then m.luecke = lueckeSek(b, tat, m.luecke) end
	m.nr, m.tat = b.k.id, tat
	Effekt:FireAllClients("bosstat", m)
end

-- Eine Warnfläche: f.form = kreis (pos, r) · ring (pos, r0, r) · bahn (pos, dir, lang, breit) · faecher (pos, dir, r, winkel). sek = bis zum Schlag, halt = so lange bleibt sie danach gefährlich
local function warnen(b: any, f: any, sek: number, halt: number?): any
	naechsteFlaeche += 1
	f.nr, f.boss, f.sek, f.halt = naechsteFlaeche, b.k.id, sek, halt or 0
	Effekt:FireAllClients("bossflaeche", f)
	table.insert(b.flaechen, { f = f, glut = f.glut, ab = jetzt() + sek, bis = jetzt() + sek + (halt or 0) + 0.2 })
	-- der erste Schlag dieses Angriffs ist gemalt: Der Wurf hinterher kommt, wenn das Ziel gerade davonläuft (nachsetzen)
	if b.nachWill and not f.glut then
		b.nachWill = false
		b.nachMalen, b.nachSchlag = jetzt() + math.max(0.3, sek - b.druck.warn + 0.3), nil
	end
	return f
end

local function spieler(): { any }
	local l = {}
	for _, z in K.liste do
		if z.lebt and not z.zombie and z.wurzel and not z.imFlug then table.insert(l, z) end
	end
	return l
end

-- Trifft einen Spieler. basis = Schaden bei Härte 1. feuer: Glut am Boden (viele kleine Treffer)
local function treffen(b: any, z: any, basis: number, von: Vector3, stoss: number?, feuer: boolean?)
	local t = jetzt()
	if t < (z.bossRuhe or 0) then return end -- eben erst getroffen, egal von welchem Boss
	local summe, letzte = 0, {}
	for _, x in z.bossTreffer or {} do
		if t - x.t < BO.FENSTER.sek then
			summe += x.n
			table.insert(letzte, x)
		end
	end
	local schaden = math.min(BO.HOECHSTENS, basis * b.h, BO.FENSTER.summe - summe)
	if schaden < 1 then return end
	table.insert(letzte, { t = t, n = schaden })
	z.bossTreffer = letzte
	if not feuer then z.bossRuhe = t + BO.RUHE end
	K.schaden(z, schaden * z.werte.ruestung, b.k, false, z.wurzel.Position, { quelle = von, glut = feuer })
	if stoss and z.lebt and z.spieler and z.wurzel then
		z.stossBis = jetzt() + 1.2 -- der Schummel-Schutz rechnet diesen Weg nicht mit
		Effekt:FireClient(z.spieler, "stoss", { v = richtung(z.wurzel.Position - von, b.blick) * stoss + Vector3.new(0, stoss * 0.45, 0) })
	end
end
-- Kern offen oder zu. In der letzten Phase des Titans bleibt er offen
local function kernOffen(b: any, an: boolean)
	b.offen = an or b.dauerOffen == true
	if b.k.figur then b.k.figur:SetAttribute("Offen", if b.offen then true else nil) end
end
-- Alle, die in der Fläche stehen (GNADE vom Rand weg) und keine Wand vor sich haben. wo: Ort, von dem der Schlag kommt (sonst die Mitte der Fläche)
BO.GNADE = 0.5
local function drin(f: any, z: any, wo: Vector3?): boolean
	local p: Vector3 = z.wurzel.Position
	if not BB.drin(f, p, BO.GNADE) then return false end
	local von = (wo or f.pos) + Vector3.new(0, 2.5, 0)
	return not K.gedeckt(von, p - von)
end
local function schlag(b: any, f: any, basis: number, stoss: number?, wo: Vector3?): number
	local n = 0
	for _, z in spieler() do
		if drin(f, z, wo) then
			n += 1
			treffen(b, z, basis, wo or f.pos, stoss)
		end
	end
	return n
end

-- Etwas rast eine Bahn entlang und trifft jeden darin einmal. ort(z) wird von Takt zu Takt weitergegeben; „kopf“ = so weit reicht es vor der Mitte
local function strecke(b: any, f: any, a: number, e: number, basis: number, schon: { [any]: boolean }, kopf: number?)
	if e < a then a, e = e, a end
	for _, z in spieler() do
		if schon[z] or not BB.drin(f, z.wurzel.Position, BO.GNADE) then continue end
		local s = flach(z.wurzel.Position - f.pos):Dot(f.dir)
		if s < a - 1 or s > e + (kopf or 1) then continue end
		local von = f.pos + f.dir * math.clamp(e, 0, f.lang) + Vector3.new(0, 2.5, 0)
		if K.gedeckt(von, z.wurzel.Position - von) then continue end
		schon[z] = true
		treffen(b, z, basis, f.pos + f.dir * a)
	end
end

-- Wie weit ist es in diese Richtung frei? seit = halbe Breite dessen, was hindurch soll
local function freieLaenge(von: Vector3, dir: Vector3, weit: number, seit: number): (number, boolean)
	local quer = Vector3.new(-dir.Z, 0, dir.X)
	local p = Karten.strahlKarte()
	local best, wand = weit, false
	if ZmWege.an then best = ZmWege.ebenLang(von, dir, weit) end -- nie über eine Kante hinaus und nicht auf eine Treppe
	for _, s in { 0, seit, -seit } do
		for _, y in { 1.2, 3.4 } do
			local t = workspace:Raycast(von + quer * s + Vector3.new(0, y, 0), dir * weit, p)
			if t then
				local d = (t.Position - von):Dot(dir)
				if d < best then best, wand = math.max(0, d), true end
			end
		end
	end
	return best, wand
end

-- ---------- Laufen, Drehen, Springen ----------
local function schau(b: any, dir: Vector3, tempo: number?)
	b.blick = dir
	local al = b.k.ausricht
	if al then
		al.MaxAngularVelocity = tempo or b.art.dreh
		al.CFrame = CFrame.lookAt(Vector3.zero, dir)
	end
end
local function steh(b: any) b.k.hum:Move(Vector3.zero) end
local function tempo(b: any, v: number) b.k.hum.WalkSpeed = v end

-- Wohin das Ziel gerade läuft (waagerecht, höchstens so schnell wie ein Läufer: Ein Stoß oder die Schnellbahn zählt nicht)
local function lauf(z: any): Vector3
	local v = flach(z.wurzel.AssemblyLinearVelocity)
	return if v.Magnitude > 20 then v.Unit * 20 elseif v.Magnitude > 2 then v else Vector3.zero
end
-- Richtung zum Ziel, ein Stück in seine Laufrichtung voraus
local function vorhalt(b: any, z: any): Vector3
	return richtung(z.wurzel.Position + lauf(z) * b.druck.vor - b.k.wurzel.Position, b.blick)
end

-- Ein Schritt zum Ziel: durch breite Gassen, sonst auf dem gewöhnlichen Weg
local function geh(b: any, ziel: Vector3)
	local k = b.k
	local r = Weg.richtung(k.wurzel.Position, ziel, b.art.luft)
	if r and flach(r).Magnitude > 0.3 then
		k.hum:Move(flach(r).Unit)
		b.wohin = flach(r).Unit
	elseif b.art.luft then
		k.hum:Move(Vector3.zero) -- zu Fuß kommt er nicht hin: Er gräbt sich gleich durch (sprung)
	else
		local hin = K.wegZu(k, ziel)
		K.steuern(k, hin, flach(hin).Magnitude)
		b.wohin = richtung(hin, b.blick)
	end
end

-- Nach jedem Rasen und Springen: Steht er wirklich dort, wo er wieder wegkommt? Sonst auf die nächste freie Stelle
local function absetzen(b: any, ort: Vector3?)
	local k = b.k
	local p = ort or fuss(b)
	if math.abs(p.Y - grund(p)) > 1 or Karten.imMauerwerk(p + Vector3.new(0, 2.3, 0)) or not Karten.erreichbar(p.X, p.Z, p.Y) then
		local e = Karten.endpunkt(p)
		p = if e then e else p
	end
	p = Vector3.new(p.X, grund(p), p.Z)
	if ort or (p - fuss(b)).Magnitude > 0.5 then
		k.figur:PivotTo(CFrame.new(p + Vector3.new(0, 2.3 * b.art.sc + 0.1, 0)) * k.wurzel.CFrame.Rotation)
	end
	k.wurzel.AssemblyLinearVelocity = Vector3.zero
	b.festPos, b.festSeit = k.wurzel.Position, jetzt()
end

-- Rast die Bahn f entlang (bis „halt“ Studs vor ihrem Ende) und trifft jeden darin
local function rasen(b: any, f: any, v: number, basis: number, halt: number, kopf: number)
	local k = b.k
	local ende = math.max(0, f.lang - halt)
	local start, s, schon = jetzt(), 0, {}
	local dauer = ende / v
	tempo(b, v)
	while s < ende - 0.5 and jetzt() - start < dauer * 1.25 + 0.25 do
		k.hum:Move(f.dir)
		coroutine.yield()
		-- Getroffen wird, wo der Boss laut Bahn ist, nicht wo ihn eine Bordsteinkante aufhielt: So sehen ihn auch die Spieler
		local s1 = math.min(ende, (jetzt() - start) * v)
		strecke(b, f, s, s1, basis, schon, kopf)
		s = s1
	end
	steh(b)
	tempo(b, b.lauf)
	local ziel = f.pos + f.dir * ende
	absetzen(b, if (flach(k.wurzel.Position) - flach(ziel)).Magnitude > 1.5 then Vector3.new(ziel.X, if ZmWege.an then ziel.Y else 0, ziel.Z) else nil)
end

-- Springt (fliegt, rollt) an eine Stelle neben dem Ziel. Der Server versetzt ihn beim Aufschlag, den Bogen zeichnen die Spieler
local function hinsprung(b: any, ziel: any, r: number, sek: number, basis: number): boolean
	local ort = Weg.stelle(ziel.wurzel.Position, 14, b.art.luft)
	if not ort then
		local e = Karten.endpunkt(ziel.wurzel.Position)
		if not e or not Karten.erreichbar(e.X, e.Z, e.Y) then return false end
		ort = Vector3.new(e.X, grund(e), e.Z)
	end
	local hin = ort :: Vector3
	steh(b)
	schau(b, richtung(hin - fuss(b), b.blick), 12)
	-- Unter einer Decke springt er flacher; durch Wände und Decken gräbt er sich hindurch
	local drinnen = ZmWege.an
	local graben = drinnen and (math.abs(hin.Y - fuss(b).Y) > 3 or not K.sicht(fuss(b) + Vector3.new(0, 2.5, 0), hin + Vector3.new(0, 2.5, 0)))
	if graben then sek = math.max(sek, 2) end
	local hoch = if drinnen then 5 else nil
	melden(b, "sprung", { warn = sek, dauer = 0, luecke = if b.sanft then 2.4 else 1.7, von = fuss(b), nach = hin, grab = if graben then true else nil, hoch = hoch })
	local flug = math.min(0.8, sek * 0.5)
	b.bogen = if graben then { von = hin, nach = hin, ab = jetzt() + 1.1, sek = 0.9, hoch = 0 } else { von = fuss(b), nach = hin, ab = jetzt() + sek - flug, sek = flug, hoch = hoch }
	local f = warnen(b, { form = "kreis", pos = hin, r = r }, sek)
	warte(sek)
	b.bogen = nil
	absetzen(b, hin)
	schlag(b, f, basis)
	-- Das Ziel steht auf einem Dach, der Boss darunter: ein zweiter Kreis oben
	local y = standhoehe(ziel.wurzel and ziel.wurzel.Position or hin)
	if y - hin.Y > 3 and ziel.lebt and ziel.wurzel then
		local p: Vector3 = ziel.wurzel.Position
		local f2 = warnen(b, { form = "kreis", pos = Vector3.new(p.X, y, p.Z), r = 6 }, 1.2)
		Effekt:FireAllClients("bossgeschoss", { nr = b.k.id, art = "brocken", von = fuss(b) + Vector3.new(0, 6, 0), nach = f2.pos, sek = 0.7, warten = 0.5 })
		warte(1.2)
		schlag(b, f2, basis * 0.7, nil, f2.pos)
	end
	return true
end

-- Die Lücke: Er kann nichts tun, der Kern liegt offen
local function luecke(b: any, sek: number)
	steh(b)
	sek = lueckeSek(b, b.tat, sek)
	if b.kette then -- gleich kommt der nächste Angriff
		warte(sek)
		return
	end
	kernOffen(b, true)
	warte(sek)
	kernOffen(b, false)
end

-- So weit kommt das Ziel in dieser Zeit, wenn es weiterläuft (vor einer Wand ist Schluss)
local function voraus(z: any, sek: number): Vector3
	local v = lauf(z) * sek
	if v.Magnitude < 0.5 then return Vector3.zero end
	local t = workspace:Raycast(z.wurzel.Position, v, Karten.strahlKarte())
	return if t then v.Unit * math.max(0, t.Distance - 1) else v
end

-- Nach und nach mehrere Kreise auf die Spieler (der erste genau auf das Ziel, die übrigen drumherum oder ihm nach)
local function hagel(b: any, o: any)
	local fs = {}
	local t0 = jetzt()
	local gesetzt, gefallen = 0, 0
	while gefallen < o.zahl do
		local t = jetzt() - t0
		while gesetzt < o.zahl and t >= gesetzt * o.takt do
			local l = spieler()
			if #l == 0 then break end
			local z = l[gesetzt % #l + 1]
			local p: Vector3 = z.wurzel.Position
			if gesetzt >= #l and o.streu > 0 then
				local w = math.random() * math.pi * 2
				local weit = o.streu * (0.45 + 0.55 * math.random())
				p += Vector3.new(math.cos(w) * weit, 0, math.sin(w) * weit)
			end
			if gesetzt % 3 == 2 then p += voraus(z, b.druck.vor) end -- jeder dritte dorthin, wo er gleich ist
			gesetzt += 1
			local y = standhoehe(Vector3.new(p.X, z.wurzel.Position.Y, p.Z))
			local f = warnen(b, { form = "kreis", pos = Vector3.new(p.X, y, p.Z), r = o.r, glut = o.feld ~= nil }, o.sek, if o.feld then o.feld.halt else nil)
			table.insert(fs, { f = f, ab = jetzt() + o.sek })
			Effekt:FireAllClients("bossgeschoss", { nr = b.k.id, art = o.art, von = o.von(), nach = f.pos, sek = o.flug, warten = o.sek - o.flug, i = gesetzt, lebt = o.ruf == gesetzt })
		end
		if #spieler() == 0 and gefallen == gesetzt then return end
		while fs[gefallen + 1] and jetzt() >= fs[gefallen + 1].ab do
			gefallen += 1
			schlag(b, fs[gefallen].f, o.schaden)
			if o.feld then table.insert(b.felder, { f = fs[gefallen].f, bis = jetzt() + o.feld.halt, basis = o.feld.schaden }) end
			if o.ruf == gefallen then K.beiRuf(b.k, 1, fs[gefallen].f.pos) end
		end
		coroutine.yield()
	end
end

-- Geschosse, die je eine Bahn hinausfliegen (und mit zurueck = true wiederkommen)
local function fliegen(b: any, fs: { any }, v: number, basis: number, zurueck: boolean?)
	local t0 = jetzt()
	local s: { number } = table.create(#fs, 0)
	local hin: { any }, her: { any } = {}, {}
	local laengste = 0
	for i, f in fs do
		hin[i], her[i] = {}, {}
		laengste = math.max(laengste, f.lang)
	end
	local ganz = laengste / v * (if zurueck then 2 else 1)
	repeat
		coroutine.yield()
		local t = jetzt() - t0
		for i, f in fs do
			-- alle brauchen gleich lang: So kommen sie auch gemeinsam zurück
			local u = math.min(1, t / (laengste / v))
			local s1 = f.lang * u
			if u < 1 or s[i] < f.lang then strecke(b, f, s[i], s1, basis, hin[i]) end
			if zurueck and t > laengste / v then
				local r1 = f.lang * math.max(0, 2 - t / (laengste / v))
				strecke(b, f, r1, math.min(f.lang, r1 + v * 0.05), basis, her[i])
			end
			s[i] = s1
		end
	until jetzt() - t0 >= ganz
end

-- Folgeangriff (BO.NACH): erst malen, kurz nach dem ersten Schlag einschlagen. BO.denken ruft das in jedem Takt, neben dem eigentlichen Angriff
local function nachsetzen(b: any)
	local t = jetzt()
	local o = BO.NACH[b.id]
	if b.nachMalen and t >= b.nachMalen then
		b.nachMalen = nil
		local z = b.ziel
		if not z or not z.lebt or not z.wurzel or z.imFlug then return end
		local v = lauf(z)
		local vorn = if v.Magnitude > 0 then v.Unit else drehen(Vector3.zAxis, math.random() * math.pi * 2)
		local quer = Vector3.new(-vorn.Z, 0, vorn.X) * (if math.random() < 0.5 then 1 else -1)
		local mitte = z.wurzel.Position + voraus(z, 0.5)
		local fs = {}
		for i = 1, b.druck.zahl do
			local p = mitte + (if i == 1 then Vector3.zero elseif i == 2 then vorn * o.r * 1.5 elseif i == 3 then (vorn * 0.5 + quer) * o.r * 1.3 elseif i == 4 then (quer - vorn) * o.r * 1.1 else (vorn * 1.6 - quer * 0.9) * o.r)
			local y = standhoehe(Vector3.new(p.X, z.wurzel.Position.Y, p.Z))
			fs[i] = warnen(b, { form = "kreis", pos = Vector3.new(p.X, y, p.Z), r = o.r }, b.druck.warn)
			Effekt:FireAllClients("bossgeschoss", { nr = b.k.id, art = o.art, von = fuss(b) + Vector3.new(0, BB.hoehe(b.id) + 3, 0), nach = fs[i].pos, sek = 0.8, warten = b.druck.warn - 0.8, i = i })
		end
		b.nachSchlag = { fs = fs, ab = t + b.druck.warn, schaden = o.schaden }
	elseif b.nachSchlag and t >= b.nachSchlag.ab then
		local n = b.nachSchlag
		b.nachSchlag = nil
		for _, f in n.fs do schlag(b, f, n.schaden) end
	end
end
local function nachWeg(b: any) b.nachWill, b.nachMalen, b.nachSchlag = false, nil, nil end

-- Feuer: Wer in dieser Zeit in der Fläche ist oder hineinläuft, wird einmal getroffen
local function brennen(b: any, f: any, dauer: number, basis: number, stoss: number?)
	local schon: { [any]: boolean } = {}
	local bis = jetzt() + dauer
	repeat
		for _, z in spieler() do
			if not schon[z] and drin(f, z) then
				schon[z] = true
				treffen(b, z, basis, f.pos, stoss)
			end
		end
		coroutine.yield()
	until jetzt() >= bis
end
-- Ein Strahl (Kopf, Schwanz) schwenkt durch den Fächer f, von einer Seite (seite = -1 oder 1) zur anderen: Getroffen wird, über wen er gerade geht
local function fegen(b: any, f: any, dauer: number, basis: number, seite: number, stoss: number?)
	local schon: { [any]: boolean } = {}
	local start, vor = jetzt(), -1.0
	repeat
		coroutine.yield()
		local u = math.min(1, (jetzt() - start) / dauer)
		local da = u * 2 - 1
		for _, z in spieler() do
			if schon[z] or not drin(f, z) then continue end
			local v = flach(z.wurzel.Position - f.pos)
			local w = math.atan2(f.dir.X * v.Z - f.dir.Z * v.X, v:Dot(f.dir)) / (f.winkel / 2) * seite
			local rand = 1.6 / math.max(2, v.Magnitude) / (f.winkel / 2)
			if w >= vor - rand and w <= da + rand then
				schon[z] = true
				treffen(b, z, basis, f.pos, stoss)
			end
		end
		vor = da
	until u >= 1
end
-- Glutfeld: eine Fläche, die nach dem Einschlag weiterbrennt (BO.denken rechnet sie, auch wenn der Boss längst etwas anderes tut)
local function glut(b: any, f: any, sek: number, halt: number, basis: number): any
	f.glut = true
	warnen(b, f, sek, halt)
	table.insert(b.felder, { f = f, ab = jetzt() + sek, bis = jetzt() + sek + halt, basis = basis })
	return f
end
BO.GLUTTAKT = 0.5
local function felderBrennen(b: any)
	local t = jetzt()
	for i = #b.felder, 1, -1 do
		local x = b.felder[i]
		if t >= x.bis then
			table.remove(b.felder, i)
		elseif t >= (x.ab or 0) then
			for _, z in spieler() do
				-- mehrere Felder übereinander brennen nicht stärker als eines
				if t >= (b.glutAb[z] or 0) and drin(x.f, z) then
					b.glutAb[z] = t + BO.GLUTTAKT
					treffen(b, z, x.basis, x.f.pos, nil, true)
				end
			end
		end
	end
end

BO.bausteine = { vorhalt = vorhalt, brennen = brennen, fegen = fegen, glut = glut, kernOffen = kernOffen, warnen = warnen, warte = warte, melden = melden, schlag = schlag, strecke = strecke, rasen = rasen, hinsprung = hinsprung, luecke = luecke, hagel = hagel, fliegen = fliegen, freieLaenge = freieLaenge,
	schau = schau, steh = steh, geh = geh, tempo = tempo, fuss = fuss, richtung = richtung, drehen = drehen, flach = flach, spieler = spieler, treffen = treffen, drin = drin, standhoehe = standhoehe, absetzen = absetzen,
	stelle = function(b: any, p: Vector3): Vector3?
		-- Sperrwerk: In vollen Räumen gibt es nur einen einzigen ganz breiten Fleck, oft weit weg vom Ziel. Dann reicht ihm auch ein engerer Platz daneben
		if ZmWege.an then
			local z = b.zielen()
			local erste: Vector3? = nil
			for _, luft in { b.art.luft or Weg.LUFT, 4.4, Weg.LUFT } do
				local ort = Weg.stelle(p, 14, luft)
				if ort and (not z or K.sicht(ort + Vector3.new(0, 2.3, 0), z.wurzel.Position)) then return ort end -- am liebsten ohne Wand dazwischen
				erste = erste or ort
			end
			if erste then return erste end
		end
		return Weg.stelle(p, 60, b.art.luft)
	end }
function BO.rufen(k: any, zahl: number) K.beiRuf(k, zahl) end

-- ---------- Fähigkeiten ----------
-- pause: so lange nicht noch einmal. nah, weit: Abstand zum Ziel. phase: erst ab dieser Phase. ab: erst ab dieser Härte. f(b, ziel): der Ablauf. geht(b, ziel): passt es gerade?
export type Tat = { pause: number, nah: number, weit: number, wert: number, phase: number?, neu: number?, ab: number?, geht: ((any, any) -> boolean)?, f: (any, any) -> () }
BO.TATEN = {} :: { [string]: { [string]: Tat } }
BO.TRITT = {} :: { [string]: (any) -> () } -- was er beim Laufen nebenher tut

local function abstand(b: any, z: any): number return flach(z.wurzel.Position - b.k.wurzel.Position).Magnitude end
local function zu(b: any, z: any): Vector3 return richtung(z.wurzel.Position - b.k.wurzel.Position, b.blick) end
local function bahn(b: any, dir: Vector3, breit: number, weit: number, seit: number): (any, boolean)
	local von = fuss(b)
	local lang, wand = freieLaenge(von, dir, weit, seit)
	return { form = "bahn", pos = von, dir = dir, lang = lang, breit = breit }, wand
end
-- Weicht das Ziel in der Vorbereitung aus, zielt er noch einmal neu: erst drehen, dann malen (nie umgekehrt – die gemalte Fläche gilt)
local function anschauen(b: any, z: any, sek: number)
	steh(b)
	local bis = jetzt() + sek
	repeat
		if z.lebt and z.wurzel then schau(b, vorhalt(b, z), 9) end
		coroutine.yield()
	until jetzt() >= bis
end

-- Schrottkönig
BO.TATEN.koenig = {
	stampf = { pause = 5.5, nah = 0, weit = 14, wert = 3, f = function(b)
		local r, sek = if b.sanft then 10 else 12, if b.sanft then 2.1 else 1.5
		steh(b)
		melden(b, "stampf", { warn = sek, dauer = 0, luecke = if b.sanft then 2.4 else 1.6, r = r })
		local f = warnen(b, { form = "kreis", pos = fuss(b), r = r }, sek)
		warte(sek)
		if b.phase == 2 then
			local f2 = warnen(b, { form = "ring", pos = f.pos, r0 = r, r = r + 9 }, 1.2)
			schlag(b, f, 38)
			melden(b, "welle", { warn = 1.2, dauer = 0, luecke = 1.2 })
			warte(1.2)
			schlag(b, f2, 28, nil, f.pos)
		else
			schlag(b, f, 38)
		end
		luecke(b, if b.sanft then 2.4 else 1.6)
	end },
	zepter = { pause = 7, nah = 0, weit = 16, wert = 3, ab = 0.6, f = function(b, z)
		anschauen(b, z, 0.35)
		local dir = b.blick
		melden(b, "zepter", { warn = 1.3, dauer = 0.25, luecke = 1.3, dir = dir })
		local f = warnen(b, { form = "faecher", pos = fuss(b), dir = dir, r = 17, winkel = math.rad(80) }, 1.3)
		schau(b, drehen(dir, -0.6), 5)
		warte(1.3)
		schau(b, drehen(dir, 0.6), 14)
		schlag(b, f, 32)
		warte(0.25)
		luecke(b, 1.3)
	end },
	ruf = { pause = 13, nah = 0, weit = 200, wert = 1.5, ab = 0.6, f = function(b)
		steh(b)
		melden(b, "ruf", { warn = 1, dauer = 0, luecke = 1.5 })
		warte(1)
		K.beiRuf(b.k, 3)
		luecke(b, 1.5)
	end },
	sprung = { pause = 12, nah = 32, weit = 400, wert = 2, f = function(b, z)
		local ok = hinsprung(b, z, if b.sanft then 10 else 12, if b.sanft then 2.2 else 1.6, 38)
		if ok then
			luecke(b, if b.sanft then 2.4 else 1.8)
		end
	end },
}

-- Sägewalze
local SAEGE_RAND = 3.4 -- so dicht kommt die Nabe an die Wand: Die Blätter beißen sich hinein
BO.TATEN.saege = {
	saegebahn = { pause = 6, nah = 8, weit = 80, wert = 4, geht = function(b, z)
		local l = freieLaenge(fuss(b), zu(b, z), 90, 1.8)
		return l > 14
	end, f = function(b, z)
		local mal = if b.phase == 2 then 3 else 1
		local wand = false
		for i = 1, mal do
			if not z.lebt or not z.wurzel then z = b.zielen() end
			if not z then break end
			anschauen(b, z, if i == 1 then 0.4 else 0.25)
			local f
			f, wand = bahn(b, b.blick, 7, 90, 1.8)
			if f.lang < 8 then break end
			local sek = if i == 1 then 1.35 else 1.05
			melden(b, "saegebahn", { warn = sek, dauer = math.max(0, f.lang - SAEGE_RAND) / 48, luecke = if i == mal and wand then 3 else 0.5, von = f.pos, nach = f.pos + f.dir * math.max(0, f.lang - SAEGE_RAND), fest = i == mal and wand })
			warnen(b, f, sek, f.lang / 48)
			warte(sek)
			rasen(b, f, 48, 40, SAEGE_RAND, 4)
			if i < mal then warte(0.15) end
		end
		luecke(b, if wand then 3 else 1.6)
	end },
	saegenwurf = { pause = 8, nah = 6, weit = 34, wert = 2.5, f = function(b, z)
		anschauen(b, z, 0.35)
		local seite = if math.random() < 0.5 then 1 else -1
		local fs = {}
		for i, w in if b.phase == 2 then { 0, 0.32, -0.32 } else { 0, 0.32 * seite } do
			fs[i] = (bahn(b, drehen(b.blick, w), 3.4, 30, 0.8))
			warnen(b, fs[i], 1.2, 1.8)
		end
		melden(b, "saegenwurf", { warn = 1.2, dauer = 1.8, luecke = 1.2 })
		warte(1.2)
		local laengste = 0
		for _, f in fs do laengste = math.max(laengste, f.lang) end
		for i, f in fs do Effekt:FireAllClients("bossgeschoss", { nr = b.k.id, art = "blatt", von = f.pos + Vector3.new(0, 1.7, 0), nach = f.pos + f.dir * f.lang + Vector3.new(0, 1.7, 0), sek = 0.9, zurueck = true, i = i }) end
		fliegen(b, fs, math.max(4, laengste) / 0.9, 24, true)
		luecke(b, 1.2)
	end },
	kreisel = { pause = 7, nah = 0, weit = 12, wert = 4, f = function(b)
		steh(b)
		melden(b, "kreisel", { warn = 1.4, dauer = 0.9, luecke = 1.8 })
		local f = warnen(b, { form = "kreis", pos = fuss(b), r = 11 }, 1.4)
		warte(1.4)
		schlag(b, f, 30)
		warte(0.9)
		luecke(b, 1.8)
	end },
	sprung = { pause = 14, nah = 60, weit = 400, wert = 1, f = function(b, z)
		if hinsprung(b, z, 9, 1.5, 36) then luecke(b, 1.7) end
	end },
}

-- Magnetkoloss
BO.TATEN.magnet = {
	hagel = { pause = 8, nah = 0, weit = 90, wert = 3, f = function(b, z)
		anschauen(b, z, 0.2)
		local zahl = if b.phase == 2 then 8 else 5
		local ganz = (zahl - 1) * 0.3 + 1.5
		melden(b, "hagel", { warn = 1.2, dauer = ganz, luecke = 2.2, zahl = zahl })
		warte(1.2)
		hagel(b, { zahl = zahl, takt = 0.3, sek = 1.5, r = 5, streu = 11, schaden = 26, flug = 0.8, art = "brocken", ruf = zahl, von = function() return fuss(b) + Vector3.new(0, 13, 0) end })
		luecke(b, 2.2)
	end },
	polschlag = { pause = 6, nah = 0, weit = 32, wert = 3.5, f = function(b, z)
		anschauen(b, z, 0.4)
		local f = bahn(b, b.blick, 6, 34, 1.6)
		local dauer = f.lang / 42
		melden(b, "polschlag", { warn = 1.3, dauer = dauer, luecke = 2, von = f.pos, nach = f.pos + f.dir * math.max(3, f.lang - 1.6) })
		warnen(b, f, 1.3, dauer)
		warte(1.3)
		b.aus = { f } -- die Faust liegt draußen: Dort trifft man sie auch (amArm)
		fliegen(b, { f }, 42, 34)
		luecke(b, 2)
		b.aus = nil
	end },
	polschild = { pause = 15, nah = 0, weit = 60, wert = 1.6, f = function(b: any, z: any)
		steh(b)
		melden(b, "polschild", { warn = 0.8, dauer = 4, luecke = 0.6 })
		warte(0.8)
		b.schild = true
		b.k.figur:SetAttribute("Schirm", true)
		local bis = jetzt() + 4
		tempo(b, b.lauf * 0.7)
		repeat
			if not z.lebt or not z.wurzel then z = b.zielen() end
			if z then
				schau(b, zu(b, z), 0.7) -- langsam: Wer um ihn herumläuft, kommt an den Rücken
				if abstand(b, z) > 12 then geh(b, z.wurzel.Position) else steh(b) end
			end
			coroutine.yield()
		until jetzt() >= bis or not z
		b.schild = false
		b.k.figur:SetAttribute("Schirm", nil)
		tempo(b, b.lauf)
		luecke(b, 0.6)
	end },
	umpolen = { pause = 9, nah = 0, weit = 13, wert = 4, phase = 2, f = function(b)
		steh(b)
		melden(b, "umpolen", { warn = 1.6, dauer = 0, luecke = 1.8 })
		local f = warnen(b, { form = "kreis", pos = fuss(b), r = 13 }, 1.6)
		warte(1.6)
		schlag(b, f, 30, 42)
		luecke(b, 1.8)
	end },
	sprung = { pause = 14, nah = 45, weit = 400, wert = 1, f = function(b, z)
		if hinsprung(b, z, 11, 1.7, 36) then luecke(b, 1.8) end
	end },
}

-- Schrotthornisse. b.hoch = Höhe der Körpermitte über dem Boden
local FLUG = 8.6
local TIEF = 3.5
BO.TATEN.hornisse = {
	sturzflug = { pause = 6.5, nah = 8, weit = 40, wert = 4, geht = function(b, z)
		return (freieLaenge(fuss(b), zu(b, z), 36, 1.6)) > 12
	end, f = function(b, z)
		local mal = if b.phase == 2 then 2 else 1
		for i = 1, mal do
			if not z.lebt or not z.wurzel then z = b.zielen() end
			if not z then break end
			anschauen(b, z, 0.35)
			local f = bahn(b, b.blick, 6, math.min(36, (if z.wurzel then abstand(b, z) else 24) + 12), 1.6)
			if f.lang < 6 then break end
			local sek = if i == 1 then 1.3 else 1.05
			local dauer = math.max(0, f.lang - 2.4) / 42
			melden(b, "sturzflug", { warn = sek, dauer = dauer, luecke = if i == mal then 2.8 else 0.5, von = f.pos, nach = f.pos + f.dir * math.max(0, f.lang - 2.4), fest = i == mal })
			warnen(b, f, sek, dauer)
			warte(sek)
			b.hoch = TIEF
			rasen(b, f, 42, 38, 2.4, 2.5)
			if i < mal then
				b.hoch = FLUG
				warte(0.3)
			end
		end
		b.hoch = TIEF
		luecke(b, 2.8)
		b.hoch = FLUG
	end },
	stachelregen = { pause = 7, nah = 0, weit = 70, wert = 3, f = function(b, z)
		anschauen(b, z, 0.25)
		local zahl = if b.phase == 2 then 6 else 4
		melden(b, "stachelregen", { warn = 0.4, dauer = (zahl - 1) * 0.45 + 1.3, luecke = 1, zahl = zahl })
		warte(0.4)
		hagel(b, { zahl = zahl, takt = 0.45, sek = 1.3, r = 4.5, streu = 0, schaden = 22, flug = 0.45, art = "stachel", von = function(): Vector3 return fuss(b) + Vector3.new(0, (b.hoch :: number) - 2, 0) end })
		luecke(b, 1)
	end },
	schwarmstern = { pause = 10, nah = 0, weit = 28, wert = 3, f = function(b)
		steh(b)
		local fs = {}
		local w0 = math.random() * math.pi * 2
		for i = 1, 8 do
			local f = bahn(b, drehen(Vector3.zAxis, w0 + i * math.pi / 4), 3, 26, 0.7)
			fs[i] = warnen(b, f, 1.5, 0.9)
		end
		b.hoch = 6.4
		melden(b, "schwarmstern", { warn = 1.5, dauer = 0.9, luecke = 1.6 })
		warte(1.5)
		for i, f in fs do Effekt:FireAllClients("bossgeschoss", { nr = b.k.id, art = "biene", von = f.pos + Vector3.new(0, 2.2, 0), nach = f.pos + f.dir * f.lang + Vector3.new(0, 2.2, 0), sek = 0.87, i = i }) end
		fliegen(b, fs, 26 / 0.87, 24)
		luecke(b, 1.6)
		b.hoch = FLUG
	end },
	windstoss = { pause = 9, nah = 0, weit = 22, wert = 3, phase = 2, f = function(b, z)
		anschauen(b, z, 0.35)
		local f = warnen(b, { form = "faecher", pos = fuss(b), dir = b.blick, r = 24, winkel = math.rad(70) }, 1.4)
		melden(b, "windstoss", { warn = 1.4, dauer = 0.6, luecke = 1.4, dir = b.blick })
		warte(1.4)
		schlag(b, f, 20, 40)
		warte(0.6)
		luecke(b, 1.4)
	end },
	sprung = { pause = 12, nah = 55, weit = 400, wert = 1, f = function(b, z)
		b.hoch = TIEF
		if hinsprung(b, z, 8, 1.5, 34) then luecke(b, 1.6) end
		b.hoch = FLUG
	end },
}

-- ---------- Denken ----------
local function neu(k: any): any
	local art = BO.ARTEN[k.art]
	local r = k.welle or 30
	local b: any = { k = k, art = art, id = k.art, h = BO.stufe(r) * Regelwerk.wert("haerte") / 100, eile = BO.eile(r), druck = BO.druck(r, k.art), nachWill = false, kette = false, sanft = r <= 10, phase = 1, flaechen = {}, ab = {}, blick = k.wurzel.CFrame.LookVector, wohin = Vector3.zAxis, offen = false, schild = false,
		lauf = k.tempo or 12, start = jetzt() + BO.AUFTRITT, pause = 0, festPos = k.wurzel.Position, festSeit = jetzt(), letzte = "", kreis = if math.random() < 0.5 then 1 else -1, hoch = BB.hoehe(k.art), felder = {}, glutAb = setmetatable({}, { __mode = "k" }), hitze = 0 }
	b.start = jetzt() + (art.auftritt or BO.AUFTRITT)
	b.phasen = BB.phasen(k.art)
	if art.arme then
		b.arme = {}
		for _, n in art.arme do b.arme[n] = k.maxHp * art.armLeben end
	end
	b.blick = richtung(b.blick, Vector3.zAxis)
	b.zielen = function(): any
		-- der Nächste; wer schon Ziel ist, gilt als ein Viertel näher
		local best, bw = nil, math.huge
		for _, z in spieler() do
			local d = (if ZmWege.an then math.min(9999, ZmWege.entfernung(k.wurzel.Position, z.wurzel.Position)) else (z.wurzel.Position - k.wurzel.Position).Magnitude) * (if z == b.ziel then 0.75 else 1)
			if d < bw then best, bw = z, d end
		end
		b.ziel = best
		return best
	end
	for n in BO.TATEN[k.art] do b.ab[n] = b.start + math.random() * 1.5 end
	k.b = b
	Weg.vorbereiten(art.luft)
	return b
end

local function hoeheMerken(b: any)
	local k = b.k
	if b.art.flieger then
		-- unter einer Decke tiefer fliegen
		local von = fuss(b) + Vector3.new(0, 1.5, 0)
		local t = workspace:Raycast(von, Vector3.new(0, 14, 0), Karten.strahlKarte())
		local h = math.min(b.hoch, if t then math.max(b.art.tief, t.Position.Y - fuss(b).Y - 2.6) else 99)
		h = math.floor(h * 2 + 0.5) / 2
		if h ~= b.hochDa then
			b.hochDa = h
			k.figur:SetAttribute("Hoch", h)
		end
		k.trefferHoch = h - 2.3
	end
end

local function losgehen(b: any, name: string, tat: Tat, ziel: any)
	b.letzte = name
	b.tat = name
	-- nie zwei Ketten hintereinander, und nicht zu zweit (dann nutzt der Partner die Lücke)
	b.kette = not b.kette and b.eile < 1 and b.phase >= 2 and BO.KETTE[name] == true and math.random() < BO.KETTE_CHANCE and BO.partner(b) == nil
	-- (nach einem Sprung oder Hagel nicht: Da liegen schon genug Flächen)
	b.nachWill = b.nachSchlag == nil and name ~= "sprung" and not VIELE[name] and math.random() < b.druck.nach
	b.co = coroutine.create(function() tat.f(b, ziel) end)
	b.ab[name] = jetzt() + tat.pause / (0.7 + 0.3 * b.h)
end
local function zurRuhe(b: any)
	local k = b.k
	b.tat, b.co, b.schild, b.bogen, b.aus = nil, nil, false, nil, nil
	kernOffen(b, false)
	if b.art.flieger then b.hoch = BB.hoehe(k.art) end
	if k.figur and k.figur:GetAttribute("Schirm") ~= nil then k.figur:SetAttribute("Schirm", nil) end
	if k.hum then k.hum.WalkSpeed = b.lauf end
end

-- Zwei Bosse zugleich sind ein Duett: Es greift immer nur einer an. Der andere wartet, bis dessen Schlag vorbei ist, und nutzt dann dessen Lücke
local function partner(b: any): any
	for _, z in K.liste do
		if z ~= b.k and z.b and z.lebt and z.zombie then return z.b end
	end
	return nil
end
BO.partner = partner
local FRIEDLICH = { polschild = true, ruf = true, weckruf = true, umbau = true, armab = true }
BO.DUETT = true -- nur die Prüfung „Nie festhängen“ schaltet das ab: Sie stellt alle sechs zugleich auf
local function besetzt(b: any): boolean
	local p = if BO.DUETT then partner(b) else nil
	if p ~= nil and (p.nachMalen or p.nachSchlag) then return true end
	return p ~= nil and p.co ~= nil and not (p.offen and not p.dauerOffen) and not FRIEDLICH[p.tat]
end

-- Ein Arm ist ab (oder die nächste Phase beginnt): Was er gerade tat, bricht ab
local function abbrechen(b: any)
	local co = b.co
	zurRuhe(b)
	if co and coroutine.status(co) == "suspended" then coroutine.close(co) end
	b.flaechen, b.felder = {}, {}
	nachWeg(b)
	Effekt:FireAllClients("bossflaecheweg", { nr = b.k.id })
end
BO.ARMLUECKE = 4
local function armAb(b: any, name: string)
	abbrechen(b)
	b.kette = false
	b.tat = "armab"
	b.co = coroutine.create(function()
		steh(b)
		melden(b, "armab", { warn = 0, dauer = 0.7, luecke = BO.ARMLUECKE, arm = name })
		warte(0.7)
		luecke(b, BO.ARMLUECKE)
	end)
end
local function umbauen(b: any)
	b.phase += 1
	b.kette = false
	-- Sofort, nicht erst nach dem Umbau: Fällt mitten darin ein Arm, bricht der Umbau ab
	if b.phase >= 3 and not b.dauerOffen then
		b.dauerOffen = true
		b.lauf *= 1.3
	end
	b.k.figur:SetAttribute("Phase", b.phase)
	b.tat = "umbau"
	b.co = coroutine.create(function()
		steh(b)
		melden(b, "umbau", { warn = 0, dauer = BO.UMBAU, luecke = 0, phase = b.phase })
		warte(BO.UMBAU)
		if b.phase >= 3 then
			kernOffen(b, true)
			tempo(b, b.lauf)
		end
	end)
end
BO.umbauen = umbauen

function BO.denken(k: any)
	local b = k.b or neu(k)
	local t = jetzt()
	hoeheMerken(b)
	felderBrennen(b)
	if k.lebt and k.figur then nachsetzen(b) end
	if not k.lebt or not k.figur then return end
	if b.armWeg then
		local n = b.armWeg
		b.armWeg = nil
		armAb(b, n)
	end
	for i = #b.flaechen, 1, -1 do
		if t >= b.flaechen[i].bis then table.remove(b.flaechen, i) end
	end
	if b.co then
		local ok, f = coroutine.resume(b.co)
		if not k.lebt or not k.figur then return end
		if not ok then
			warn("[Blechduell] Boss:", b.id, b.tat, f)
			BO.anhalten(k)
		elseif b.co and coroutine.status(b.co) == "dead" then
			zurRuhe(b)
			b.pause = if b.kette then t else t + (if b.sanft then 2.6 else 1.5) / (0.6 + 0.4 * b.h) * b.eile * b.druck.pause
			b.festPos, b.festSeit = k.wurzel.Position, t
		end
		return
	end
	local ziel = b.zielen()
	if t < b.start or not ziel then
		steh(b)
		if ziel then schau(b, zu(b, ziel)) end
		return
	end
	local schwelle = b.phasen[b.phase]
	if schwelle and not b.sanft and (k.hp <= k.maxHp * schwelle or (b.wut and b.phase == 1)) then
		umbauen(b) -- kein Schutz, aber auch kein Angriff
		return
	end
	local d = abstand(b, ziel)
	-- Mehrere Ebenen: Ist das Ziel in einem anderen Stockwerk, greift er nicht an, sondern geht hin; steht eine Wand dazwischen, zählt der Weg darum herum
	local woanders = false
	if ZmWege.an then
		local zp: Vector3 = ziel.wurzel.Position
		woanders = math.abs(grund(zp) - grund(k.wurzel.Position)) > 5
		-- Hinter einer Wand ist er noch nicht da, auch wenn es zu Fuß nicht weit ist: Sonst bliebe er stehen und schlüge nur gegen die Wand
		if woanders or not K.sicht(k.wurzel.Position, zp) then d = math.max(d, b.art.nah + 7, math.min(400, ZmWege.entfernung(k.wurzel.Position, zp))) end
	end
	local taten = BO.TATEN[k.art]
	-- hängt er fest (oder kommt nicht zum Ziel), springt er
	if (k.wurzel.Position - b.festPos).Magnitude > 2.5 then b.festPos, b.festSeit = k.wurzel.Position, t end
	local frei = not besetzt(b)
	-- (Sperrwerk: Ist er gerade erst gesprungen und im selben Stockwerk, greift er zuerst an. Sonst spränge er in engen Räumen immer nur im Kreis)
	local erstAngriff = ZmWege.an and not woanders and b.letzte == "sprung" and t - b.festSeit < 8
	if frei and not erstAngriff and t - b.festSeit > 3 and d > b.art.nah + 6 then
		b.festSeit = t
		losgehen(b, "sprung", taten.sprung, ziel)
		return
	end
	if frei and not woanders and t >= b.pause then
		local summe = 0
		local neue: string? = nil -- was erst in dieser Phase dazukommt, zeigt er als Erstes
		local liste: { { n: string, w: number } } = {}
		for n, tat in taten do
			if t >= b.ab[n] and d >= tat.nah and d <= tat.weit and b.phase >= (tat.phase or 1) and b.h >= (tat.ab or 0) and (not tat.geht or tat.geht(b, ziel)) then
				local w = tat.wert * (if n == b.letzte then 0.25 else 1)
				summe += w
				table.insert(liste, { n = n :: string, w = w })
				if b.phase > 1 and (tat.phase == b.phase or tat.neu == b.phase) and b.gezeigt ~= b.phase then neue = n :: string end
			end
		end
		if #liste > 0 then
			table.sort(liste, function(x: { n: string, w: number }, y: { n: string, w: number }): boolean return x.n < y.n end)
			local wurf = math.random() * summe
			local wahl = liste[#liste].n
			if neue then b.gezeigt = b.phase end
			for _, x in liste do
				wurf -= x.w
				if wurf < 0 then
					wahl = x.n
					break
				end
			end
			wahl = neue or wahl
			losgehen(b, wahl, taten[wahl], ziel)
			return
		end
	end
	-- Laufen: bis auf seinen Lieblingsabstand heran. Die Hornisse kreist um ihr Ziel
	local p: Vector3 = ziel.wurzel.Position
	if b.art.kreist and d < 30 then
		local r = drehen(richtung(k.wurzel.Position - p, b.blick), 0.7 * b.kreis) * b.art.nah
		local ort = p + r
		if Weg.frei(ort) and Weg.gerade(if ZmWege.an then k.wurzel.Position else flach(k.wurzel.Position), if ZmWege.an then ort else flach(ort)) then
			geh(b, ort)
		else
			if t > (b.wendeAb or 0) then
				b.kreis, b.wendeAb = -b.kreis, t + 1.5
			end
			if d > b.art.nah then geh(b, p) else steh(b) end
		end
		b.festSeit = t
		schau(b, zu(b, ziel))
	elseif d > b.art.nah then
		if ZmWege.an then
			-- Auf der großen Karte holt er auf, wenn jemand zwei Räume weiter ist. Es zählt der Weg zu Fuß, nicht die Luftlinie durch die Wand
			if t > (b.wegAb or 0) then
				b.wegAb = t + 0.5
				b.fussWeg = ZmWege.entfernung(k.wurzel.Position, p)
			end
			local weit = math.max(d, math.min(b.fussWeg or d, 400))
			tempo(b, b.lauf * (if weit > 60 then 1.7 elseif weit > 32 then 1.45 else 1))
		end
		geh(b, p)
		local tritt = BO.TRITT[k.art]
		if tritt then tritt(b) end
		schau(b, if d < 30 and k.art ~= "saege" then zu(b, ziel) else b.wohin)
	else
		steh(b)
		b.festSeit = t
		schau(b, zu(b, ziel))
	end
end

-- Mitten in einer Fähigkeit aufhören (Match vorbei, Fehler): Flächen weg, nichts trifft mehr
function BO.anhalten(k: any)
	local b = k.b
	if not b then return end
	local co = b.co
	zurRuhe(b)
	if co and coroutine.status(co) == "suspended" then coroutine.close(co) end
	b.felder, b.armWeg = {}, nil
	nachWeg(b)
	if #b.flaechen > 0 then
		b.flaechen = {}
		Effekt:FireAllClients("bossflaecheweg", { nr = k.id })
	end
	if k.hum then k.hum:Move(Vector3.zero) end
end
-- Er fällt: Seine Spieler sehen den Tod auf ihrem eigenen Rechner (Bossbild.luau), die Figur selbst verschwindet sofort
function BO.tot(k: any, von: any)
	if not k.b then return end
	Effekt:FireAllClients("bosstod", { nr = k.id, id = k.art, pos = if k.wurzel then fuss(k.b) else k.totPos, von = if von and von.wurzel then von.wurzel.Position else nil })
	-- Sein Partner wird wütend
	local p = partner(k.b)
	if p then p.wut = true end
	BO.weg(k)
end
function BO.weg(k: any)
	if not k.b then return end
	BO.anhalten(k)
	k.b = nil
end

-- Neue Figur eines Bosses: was Kampf.luau über seine Größe wissen muss
function BO.aufgestellt(k: any)
	k.b = nil
	local art = BO.ARTEN[k.art]
	k.trefferWeit = BB.weite(k.art) -- so weit darf ein gemeldeter Treffer von der Körpermitte liegen
	k.trefferHoch = BB.hoehe(k.art) - 2.3 * art.sc -- Körpermitte über der Wurzel
	k.trefferRand = art.rand or math.min(4.2, k.trefferWeit * 0.6) -- eine Rakete am Rand trifft einen großen Boss nicht schwächer als einen kleinen Zombie
	k.fuehler = -1.2 * art.sc
	if art.luft then
		-- der Titan steigt nur dort aus dem Boden, wo Platz für ihn ist
		local ort = Weg.stelle(k.wurzel.Position, 400, art.luft)
		if ort then k.figur:PivotTo(CFrame.new(ort + Vector3.new(0, 2.3 * art.sc + 0.1, 0)) * k.wurzel.CFrame.Rotation) end
	end
	k.figur:SetAttribute("Boss", k.art)
	k.figur:SetAttribute("BossNr", k.id)
	-- vor der Figur losgeschickt: So beginnt der Auftritt mit ihrem ersten Bild
	Effekt:FireAllClients("bossda", { nr = k.id, id = k.art, name = art.n, sek = art.auftritt or BO.AUFTRITT, pos = k.wurzel.Position - Vector3.new(0, 2.3 * art.sc, 0) })
end

-- ---------- Treffer auf einen Boss ----------
BO.OFFEN = 1.5
-- Mitte des Körpers. Im Sprung steht die Wurzel noch am Absprung, die Spieler sehen ihn aber schon fliegen: Dort zählt ein Treffer genauso
local function bogen(k: any, wann: number): Vector3?
	local s = k.b and k.b.bogen
	if not s then return nil end
	local u = math.clamp((wann - s.ab) / s.sek, 0, 1)
	return s.von:Lerp(s.nach, u) + Vector3.new(0, math.sin(u * math.pi) * (s.hoch or BO.BOGEN) + k.trefferHoch + 2.3, 0)
end
-- Ausgefahrener Arm (b.aus = Bahn, von der Schulter bis zum Ende): Er ist weit weg vom Körper und trotzdem ein Teil von ihm. Gibt den nächsten Punkt darauf
local function amArm(k: any, pos: Vector3): Vector3?
	local l = k.b and k.b.aus
	if not l then return nil end
	for _, f in l do
		local s = math.clamp((pos - f.pos):Dot(f.dir), 0, f.lang)
		local p = f.pos + f.dir * s + Vector3.new(0, 3, 0)
		if (pos - p).Magnitude <= 5.5 then return p end
	end
	return nil
end
function BO.imFlug(k: any, pos: Vector3): boolean
	if amArm(k, pos) then return true end
	local s = k.b and k.b.bogen
	if not s or jetzt() > s.ab + s.sek + 0.5 then return false end
	for i = 0, 6 do
		local m = bogen(k, jetzt() - i * 0.09)
		if m and (pos - m).Magnitude <= k.trefferWeit then return true end
	end
	return false
end
-- Für Explosionen: Welcher Punkt des Bosses zählt, und wie weit reicht sein Körper von dort?
function BO.koerper(k: any, pos: Vector3): (Vector3, number)
	local a = amArm(k, pos)
	if a then return a, 2.5 end
	return k.wurzel.Position + Vector3.new(0, k.trefferHoch, 0), k.trefferRand
end
function BO.mitte(k: any, pos: Vector3): Vector3
	local a = amArm(k, pos)
	if a then return a end
	local m: Vector3 = k.wurzel.Position + Vector3.new(0, k.trefferHoch, 0)
	local f = if BO.imFlug(k, pos) then bogen(k, jetzt()) else nil
	return if f and (pos - f).Magnitude < (pos - m).Magnitude then f else m
end
-- Hat der Schuss den Kern getroffen? Der Spieler meldet nur das Teil; geglaubt wird es, wenn der Punkt dort liegt, wo der Kern ist
function BO.kern(k: any, teil: Instance, pos: Vector3): boolean
	if teil.Name ~= "Kern" and teil.Name ~= "Head" and teil.Name ~= "Visier" then return false end
	local ort, weit = BB.kern(k.art, k.wurzel.CFrame, k.trefferHoch)
	return (pos - ort).Magnitude <= weit
end
-- Schaden, der wirklich ankommt: Der Schirm des Magnetkolosses hält alles von vorn ab, ein offener Kern zählt mehr
function BO.vorSchaden(k: any, betrag: number, von: any, kopf: boolean?): number
	local b = k.b
	if not b then return betrag end
	if b.schild and von and von.wurzel then
		local r = richtung(von.wurzel.Position - k.wurzel.Position, b.blick)
		local v = richtung(k.wurzel.CFrame.LookVector, b.blick)
		if r:Dot(v) > 0.1 then return 0 end
	end
	local wieviel = if kopf and b.offen then betrag * BO.OFFEN else betrag
	-- Trifft es einen Arm, verliert auch der Arm Leben
	local arm = if b.arme and k.trefferTeil then BB.arm(k.trefferTeil) else nil
	if arm and b.arme[arm] and jetzt() >= b.start then
		local ganz = k.maxHp * b.art.armLeben
		local rest = b.arme[arm] - wieviel
		if rest <= 0 then
			b.arme[arm] = nil
			b.armWeg = arm
			k.figur:SetAttribute("Arm_" .. arm, 4)
			k.figur:SetAttribute("Armlos", (k.figur:GetAttribute("Armlos") or 0) + 1)
			for _, t in k.figur:GetChildren() do
				if t:IsA("BasePart") and BB.arm(t.Name) == arm then t.CanQuery = false end
			end
		else
			b.arme[arm] = rest
			local stufe = math.min(3, math.floor((1 - rest / ganz) * 4))
			if k.figur:GetAttribute("Arm_" .. arm) ~= stufe then k.figur:SetAttribute("Arm_" .. arm, stufe) end
		end
	end
	return wieviel
end

require(script.Parent.Bosstaten)(BO) -- Glutofen, Schrottdrache, Haldentitan
require(script.Parent.Fluchtboss)(BO) -- Kettenwächter: nur bei der Flucht (Flucht.luau), nie in einer gewöhnlichen Welle
for _, a in BO.ARTEN do assert(BO.TATEN[a.id], a.id) end

return BO
