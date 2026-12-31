--!strict
-- Zombies: alles, was man auf der Karte kaufen kann – Preise, Wirkungen, Texte und wo es steht. Nur Daten und Rechnungen, kein Ablauf: Der Server (ZmKauf.luau, Granaten.luau)
-- entscheidet damit über jeden Kauf, der Spieler-Teil (ZmOrte.luau) zeigt mit denselben Funktionen Name, Preis und Wirkung an. So kann nie etwas anderes dastehen, als abgebucht wird.
-- Stufen (Verstärken, Panzerung, Munition, Reparatur) rechnet weiter ZmLaden.luau, Waffenpreise stehen in Regeln.ZM_PREIS. Alles gilt nur im laufenden Match und nur für Punkte.
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local R = require(RS.Shared.Regeln)
local L = require(RS.Shared.ZmLaden)
local Plan = require(RS.Shared.ZmPlan)

local W = {}

-- ---------- Regeln für jeden Kauf ----------
W.NAH = 7.5 -- so nah muss man stehen, damit der Hinweis erscheint (Studs, waagerecht)
W.NAH_SERVER = 10 -- so weit weg gilt der Kauf auf dem Server noch: Er sieht den Spieler einen Augenblick später
W.HOCH = 6 -- anderes Stockwerk: zählt nicht
W.DOPPELT = 0.4 -- dieselbe Bitte noch einmal in so kurzer Zeit: ein Doppelklick, kein zweiter Kauf
W.KAPUTT_PUNKTE = 400
-- Es kommen doppelt so viele Zombies mit halb so viel Leben (Wellen.ZAHL, Wellen.HALB): Ein Abschuss zählt darum halb so viel, 30 Punkte statt 60, mit Kopfschuss 50 statt 100.
-- Sonst wäre die ganze Karte schon um Welle 15 offen. Treffer geben weiter 10
W.ABSCHUSS = 0.5 -- „Alle kaputt“: so viele Punkte bekommt jeder

-- neu = kam mit dem Ausbau dazu und steht nur auf Plätzen, die ihre Ware selbst nennen (ZmKarte): So behält jeder ältere Platz, was er immer hatte
export type Perk = { id: string, n: string, d: string, preis: number, farbe: Color3, neu: boolean? }
-- ---------- Automaten ----------
W.PERKS = {
	{ id = "haut", n = "Stahlhaut", d = "60 Leben mehr", preis = 2500, farbe = Color3.fromRGB(58, 132, 240) },
	{ id = "geld", n = "Schrottmagnet", d = "25 % mehr Punkte", preis = 2000, farbe = Color3.fromRGB(178, 92, 255) },
	{ id = "lauf", n = "Turbobeine", d = "Du läufst 12 % schneller", preis = 2000, farbe = Color3.fromRGB(255, 190, 40) },
	{ id = "lader", n = "Schnelllader", d = "Du lädst ein Drittel schneller nach", preis = 3000, farbe = Color3.fromRGB(236, 56, 58) },
	{ id = "werk", n = "Granatenwerk", d = "Alle 30 Sekunden eine neue Granate", preis = 2500, farbe = Color3.fromRGB(128, 164, 58) },
	{ id = "helfer", n = "Rettungsfunk", d = "Hilft viel schneller auf, repariert dich doppelt so schnell", preis = 1500, farbe = Color3.fromRGB(40, 214, 160) },
	{ id = "druck", n = "Tauchpanzer", d = "Explosionen schaden dir nur noch ein Viertel", preis = 2000, farbe = Color3.fromRGB(255, 120, 34) },
	{ id = "frost", n = "Frosthülle", d = "Wer dich schlägt, friert kurz ein", preis = 2500, farbe = Color3.fromRGB(150, 226, 255) },
	{ id = "spuer", n = "Spürnase", d = "Extras fallen doppelt so oft und liegen länger", preis = 2000, farbe = Color3.fromRGB(214, 150, 84) },
	{ id = "chance", n = "Zweiter Kern", d = "Einmal stehst du sofort wieder auf, dann ist er verbraucht", preis = 3500, farbe = Color3.fromRGB(240, 246, 255) },
	{ id = "feder", n = "Federpanzer", d = "Wer dich schlägt, fliegt zurück", preis = 2500, farbe = Color3.fromRGB(196, 232, 60), neu = true },
	{ id = "trommel", n = "Großtrommel", d = "Ein Viertel mehr Schuss im Magazin", preis = 2500, farbe = Color3.fromRGB(214, 112, 60), neu = true },
	{ id = "fresser", n = "Schrottfresser", d = "Jeder zerlegte Zombie repariert dich um 4 Leben", preis = 3000, farbe = Color3.fromRGB(220, 60, 130), neu = true },
	{ id = "guertel", n = "Granatengürtel", d = "Du trägst 6 Granaten statt 4", preis = 1500, farbe = Color3.fromRGB(96, 132, 92), neu = true },
	{ id = "rabatt", n = "Händlerausweis", d = "Alles kostet dich 15 % weniger", preis = 3000, farbe = Color3.fromRGB(64, 200, 208), neu = true },
} :: { Perk }
W.PERK = {} :: { [string]: Perk }
for _, p in W.PERKS do W.PERK[p.id] = p end
W.WIRKUNG = { haut = 60, geld = 1.25, lauf = 1.12, lader = 0.67, werk = 30, helfer = 9, druck = 0.25, druckBoss = 0.75, frost = 2, spuer = 2, chance = 0.5, feder = 62, federPause = 1, trommel = 1.25, fresser = 4, guertel = 6, rabatt = 0.85 }
W.PLAETZE_START = 4 -- so viele Perks trägt man zu Beginn
W.PLATZ_PREIS = { [5] = 4000, [6] = 6000 } :: { [number]: number } -- weitere Plätze (an jedem Automaten, sobald alle belegt sind)
W.PLAETZE_MAX = 6
W.CHANCE_MAX = 3 -- so oft im Match kann man den Zweiten Kern kaufen

-- ---------- Granaten ----------
-- r = Radius · mitte, rand = Schaden als Anteil des Lebens eines Zombies (so taugt sie in Welle 3 und in Welle 60) · boss = Anteil des Lebens eines Bosses, einmal je Granate bzw. je Takt
-- tempo, hoch = Wurf (Studs je Sekunde, nach vorn und dazu nach oben) · zuender = Sekunden bis zum Knall, „aufschlag“: geht beim ersten Aufprall hoch, „klebt“: bleibt am Boden liegen
export type Granate = { id: string, n: string, d: string, preis: number, farbe: Color3, r: number, mitte: number, rand: number, boss: number, tempo: number, hoch: number, zuender: number, aufschlag: boolean?, klebt: boolean?, sek: number, takt: number?, heil: number?, neu: boolean? }
W.GRANATEN = {
	{ id = "splitter", n = "Splittergranate", d = "Großer Knall, zerlegt alles in der Nähe", preis = 500, farbe = Color3.fromRGB(236, 74, 48), r = 14, mitte = 1.3, rand = 0.4, boss = 0.02, tempo = 56, hoch = 12, zuender = 1.7, sek = 0 },
	{ id = "kaelte", n = "Kältegranate", d = "Friert Zombies 5 Sekunden ein", preis = 700, farbe = Color3.fromRGB(150, 226, 255), r = 15, mitte = 0.15, rand = 0.15, boss = 0.005, tempo = 56, hoch = 12, zuender = 3, aufschlag = true, sek = 5 },
	{ id = "brand", n = "Brandgranate", d = "Der Boden brennt 8 Sekunden", preis = 900, farbe = Color3.fromRGB(255, 150, 40), r = 10, mitte = 0.14, rand = 0.14, boss = 0.0025, tempo = 52, hoch = 12, zuender = 3, aufschlag = true, sek = 8, takt = 0.5 },
	{ id = "magnet", n = "Magnetgranate", d = "Lockt Zombies 6 Sekunden an, dann knallt es", preis = 1200, farbe = Color3.fromRGB(178, 92, 255), r = 9, mitte = 1.2, rand = 0.5, boss = 0.01, tempo = 50, hoch = 13, zuender = 3, klebt = true, sek = 6 },
	-- Diese beiden schaden niemandem, geben also auch keine Punkte. heil = Anteil des vollen Lebens
	{ id = "flick", n = "Reparaturgranate", d = "Repariert alle Spieler im Kreis um die Hälfte", preis = 800, farbe = Color3.fromRGB(80, 232, 160), r = 13, mitte = 0, rand = 0, boss = 0, tempo = 50, hoch = 12, zuender = 3, aufschlag = true, sek = 0, heil = 0.5, neu = true },
	{ id = "stoss", n = "Stoßgranate", d = "Schleudert Zombies weg und bremst sie 6 Sekunden", preis = 600, farbe = Color3.fromRGB(110, 160, 255), r = 15, mitte = 0, rand = 0, boss = 0, tempo = 56, hoch = 12, zuender = 3, aufschlag = true, sek = 6, neu = true },
} :: { Granate }
W.GRANATE = {} :: { [string]: Granate }
for _, g in W.GRANATEN do W.GRANATE[g.id] = g end
W.VORRAT = 4 -- so viele Granaten trägt man höchstens (immer eine Sorte)
function W.vorrat(perks: { [string]: boolean }?): number return if perks and perks.guertel then W.WIRKUNG.guertel else W.VORRAT end
W.ANFANG = { art = "splitter", n = 2 }
W.JE_WELLE = 2 -- so viele kommen mit jeder Welle dazu
W.LOCKWEITE = 34 -- so weit zieht eine Magnetgranate Zombies an
W.WURF_PAUSE = 0.8 -- Sekunden zwischen zwei Würfen
W.SCHWERE = 64 -- Fall der Granaten (Studs je Sekunde²)
W.BAHN_TAKT = 1 / 20 -- Zeit zwischen zwei Punkten der Wurfbahn

-- Bahn einer Granate: Punkte im Abstand BAHN_TAKT, der letzte ist die Stelle, an der sie wirkt. Server und Vorschau rechnen damit dasselbe.
-- strahl(von, weg) → Treffpunkt und Normale der ersten festen Fläche der Karte (Wand, Decke, Boden), sonst nil
-- Dazu jede Berührung (t = Sekunden seit dem Wurf, p = Ort der Granate, n = Richtung aus der Fläche heraus): daraus malt die Vorschau die Knicke, und dort klackt es.
export type Strahl = (von: Vector3, weg: Vector3) -> (Vector3?, Vector3?)
export type Stoss = { t: number, p: Vector3, n: Vector3 }
function W.flug(von: Vector3, richtung: Vector3, g: Granate, strahl: Strahl): ({ Vector3 }, { Stoss })
	local dt = W.BAHN_TAKT
	local p, v = von, richtung.Unit * g.tempo + Vector3.new(0, g.hoch, 0)
	local punkte, stoesse = { p }, {} :: { Stoss }
	local t, ruht = 0, false
	while t < g.zuender - 1e-6 do
		t += dt
		if not ruht then
			v -= Vector3.new(0, W.SCHWERE * dt, 0)
			local rest = dt
			for _ = 1, 3 do -- höchstens drei Abpraller in einem Takt (Ecken)
				local weg = v * rest
				if weg.Magnitude < 1e-4 then break end
				local ort, normale = strahl(p, weg + weg.Unit * 0.25)
				if not ort or not normale then
					p += weg
					break
				end
				local bis = math.max(0, (ort - p).Magnitude - 0.25)
				p += weg.Unit * math.min(bis, weg.Magnitude)
				local boden = normale.Y > 0.6
				table.insert(stoesse, { t = t - rest * (1 - math.clamp(bis / weg.Magnitude, 0, 1)), p = p, n = normale })
				if g.aufschlag or (g.klebt and boden) then
					table.insert(punkte, p)
					return punkte, stoesse
				end
				rest *= math.clamp(1 - bis / weg.Magnitude, 0, 1)
				v = (v - normale * (2 * v:Dot(normale))) * 0.42
				if boden and v.Magnitude < 7 then
					ruht = true
					break
				end
			end
		end
		table.insert(punkte, p)
	end
	return punkte, stoesse
end
-- Anteil des Zombie-Lebens in d Studs Abstand
function W.anteil(g: Granate, d: number): number
	if d > g.r then return 0 end
	return g.mitte + (g.rand - g.mitte) * math.clamp(d / g.r, 0, 1)
end

-- ---------- Zufallskiste ----------
W.KISTE = { preis = 950, dreht = 3.2, zeigt = 10, von = 5, bis = 9 } -- sie wandert nach fünf bis neun Käufen
-- Chancen in Prozent, zusammen 100. Sie stehen so auch im Kaufhinweis.
W.CHANCEN = {
	{ "glock", 5 }, { "mp5", 14 }, { "pump", 13 }, { "deagle", 12 }, { "ak47", 14 }, { "m4", 13 }, { "sniper", 8 }, { "jagd", 7 }, { "rpg", 7 }, { "lmg", 7 },
} :: { { any } }
function W.nummer(id: string): number
	for i, x in D.WAFFEN do
		if x.id == id then return i end
	end
	return 1
end
-- zufall 0 bis 1 → Nummer der Waffe
function W.ziehen(zufall: number): number
	local wurf = zufall * 100
	for _, c in W.CHANCEN do
		wurf -= c[2]
		if wurf < 0 then return W.nummer(c[1]) end
	end
	return W.nummer(W.CHANCEN[#W.CHANCEN][1])
end

-- ---------- Schmiede, Rüstung ----------
W.SCHMIEDE_MAL = 0.8 -- an der Schmiede kostet jede Stufe ein Fünftel weniger als an einer Werkbank, dafür braucht sie Strom. Die Stufen sind dieselben (ZmLaden „kraft“, „magazin“), es schaukelt sich nichts auf
-- ---------- Fallen, Geschütz, Bahn, Strom ----------
-- b × t = Fläche am Boden (Studs), je Takt so viel vom Leben eines Zombies bzw. eines Bosses; danach ruht sie `pause` Sekunden
export type Falle = { id: string, n: string, d: string, preis: number, farbe: Color3, b: number, t: number, sek: number, pause: number, anteil: number, boss: number, takt: number?, neu: boolean? }
W.FALLEN = {
	{ id = "gitter", n = "Stromgitter", d = "20 Sekunden Strom am Boden", preis = 1000, farbe = Color3.fromRGB(96, 214, 255), b = 12, t = 10, sek = 20, pause = 30, anteil = 0.34, boss = 0.002 },
	{ id = "saege", n = "Sägewalze", d = "15 Sekunden Klingen, zerlegt sofort", preis = 1250, farbe = Color3.fromRGB(255, 142, 40), b = 12, t = 6, sek = 15, pause = 30, anteil = 0.75, boss = 0.003 },
	{ id = "dampf", n = "Dampfsperre", d = "25 Sekunden heißer Dampf, bremst und schadet", preis = 750, farbe = Color3.fromRGB(226, 232, 240), b = 12, t = 12, sek = 25, pause = 25, anteil = 0.14, boss = 0.001 },
	{ id = "schleuder", n = "Schleuderplatte", d = "20 Sekunden lang wirft sie Zombies durch den Raum", preis = 1000, farbe = Color3.fromRGB(196, 232, 60), b = 12, t = 9, sek = 20, pause = 30, anteil = 0.4, boss = 0.002, takt = 1.6, neu = true },
	{ id = "kolben", n = "Stampfkolben", d = "18 Sekunden schlagen Kolben aus dem Boden", preis = 1250, farbe = Color3.fromRGB(255, 96, 60), b = 12, t = 9, sek = 18, pause = 30, anteil = 0.9, boss = 0.003, takt = 0.5, neu = true },
} :: { Falle }
W.FALLE = {} :: { [string]: Falle }
for _, f in W.FALLEN do W.FALLE[f.id] = f end
W.FALLEN_TAKT = 0.5
W.FALLEN_PULT = Vector3.new(5.4, 0, 5.4) -- hier steht der Schalter einer Falle, von ihrer Mitte aus
W.GESCHUETZ = { preis = 1500, sek = 45, pause = 30, weit = 55, takt = 0.25, anteil = 0.13, boss = 0.0005 }
W.SPULE = { preis = 1750, sek = 40, pause = 30, weit = 26, takt = 0.8, anteil = 0.22, boss = 0.0008, ziele = 4, lahm = 0.8 } -- trifft mehrere zugleich und bremst sie, reicht aber nicht weit
function W.geschuetz(ware: string): any return if ware == "spule" then W.SPULE else W.GESCHUETZ end
W.KOLBEN_REIHEN = 3 -- die Kolben kommen Reihe für Reihe heraus: Takt n trifft Reihe (n − 1) % 3 + 1
W.SCHLEUDER = { weit = 58, hoch = 34, lahm = 1.5 }
W.BAHN = { preis = 250, warte = 1.2, pause = 12, weit = 6 } -- pause: so lange kann derselbe Spieler danach nicht wieder fahren
W.HILFE = { sek = 4, schnell = 1, nah = 8, leben = 0.5, schutz = 3 } -- gefallenen Mitspielern aufhelfen (schnell: mit Rettungsfunk)

-- ---------- Extras von gefallenen Zombies ----------
export type Extra = { id: string, n: string, farbe: Color3, sek: number }
W.EXTRAS = {
	{ id = "doppelt", n = "Doppelte Punkte", farbe = Color3.fromRGB(255, 200, 60), sek = 30 },
	{ id = "voll", n = "Alles voll", farbe = Color3.fromRGB(90, 220, 120), sek = 0 },
	{ id = "kaputt", n = "Alle kaputt", farbe = Color3.fromRGB(255, 84, 48), sek = 0 },
	{ id = "schutz", n = "Unverwundbar", farbe = Color3.fromRGB(127, 231, 255), sek = 10 },
	{ id = "halb", n = "Halbe Preise", farbe = Color3.fromRGB(226, 120, 255), sek = 30 },
} :: { Extra }
W.EXTRA = {} :: { [string]: Extra }
for _, e in W.EXTRAS do W.EXTRA[e.id] = e end
W.EXTRA_CHANCE = 0.025 -- je Zombie, den ein Spieler zerlegt
W.EXTRA_JE_WELLE = 3
W.EXTRA_ABSTAND = 12 -- Sekunden zwischen zwei Extras
W.EXTRA_LIEGT = 30
W.EXTRA_NAH = 5

-- ---------- Was steht wo? ----------
-- Teil A legt nur Plätze fest (ZmKarte.PLAETZE). Hier bekommt jeder seine Ware: Günstiges steht nah am Start, Teures tief in der Karte.
-- kauf = die Stelle am Boden, vor der man steht, wenn man kauft (von hier messen Server und Anzeige den Abstand); wand = es steht an der Wand, man kauft nur von vorn
export type Platz = { nr: number, art: string, ware: string, raum: any, pos: Vector3, blick: number, wand: boolean, kauf: Vector3 }
local REIHE: { [string]: { string } } = {
	automat = {}, granaten = {}, falle = {}, werkbank = { "kraft", "magazin" }, schmiede = { "kraft", "magazin" }, ruestung = { "panzer", "repar" }, kiste = { "kiste" }, strom = { "strom" }, bahn = { "bahn" }, geschuetz = { "geschuetz", "spule" }, waffe = {}, auftrag = { "auftrag" }, sicherung = { "sicherung" },
}
local NEU: { [string]: boolean } = { spule = true } -- steht nur, wo die Karte es ausdrücklich nennt
for _, x in { { "automat", W.PERKS }, { "granaten", W.GRANATEN }, { "falle", W.FALLEN } } :: { { any } } do
	for _, w in x[2] do
		table.insert(REIHE[x[1]], w.id)
		if w.neu then NEU[w.id] = true end
	end
end
for id in R.ZM_PREIS do table.insert(REIHE.waffe, id) end
table.sort(REIHE.waffe, function(a, b)
	local x, y = R.ZM_PREIS[a], R.ZM_PREIS[b]
	return if x == y then a < b else x < y
end)
W.REIHE = REIHE
-- Was muss man mindestens für Türen ausgeben, um in einen Raum zu kommen? (billigster Weg vom Start; freie Durchgänge kosten nichts)
function W.tiefe(karte: any): { [any]: number }
	local t: { [any]: number } = {}
	for id, r in karte.RAEUME do
		if r.start then t[id] = 0 end
	end
	local neu = true
	while neu do
		neu = false
		for _, liste in { karte.TUEREN, karte.DURCHGAENGE or {} } do
			for _, d in liste do
				for i = 1, 2 do
					local von, nach = if i == 1 then d.von else d.nach, if i == 1 then d.nach else d.von
					local hier = t[von]
					if hier and hier + d.preis < (t[nach] or math.huge) then
						t[nach], neu = hier + d.preis, true
					end
				end
			end
		end
	end
	return t
end
-- Blickrichtung eines Platzes (0 Grad = nach -z)
function W.vorn(blick: number): Vector3
	local w = math.rad(blick)
	return Vector3.new(-math.sin(w), 0, -math.cos(w))
end
local TIEF: { [string]: number } = { waffe = 0.6, automat = 3, kiste = 4.5, werkbank = 3, schmiede = 6, geschuetz = 3, strom = 1.5, ruestung = 3, granaten = 3 } -- falls die Karte keine Maße nennt
function W.verteilen(karte: any): { Platz }
	local tief = W.tiefe(karte)
	local liste: { Platz } = {}
	local jeArt: { [string]: { Platz } } = {}
	for nr, p in karte.PLAETZE do
		local mass = karte.MASS and karte.MASS[p.art]
		local t = if mass then mass.t else TIEF[p.art] or 0
		local vorn, blick = W.vorn(p.blick or 0), p.blick or 0
		local kauf: Vector3 = p.pos
		if p.art == "falle" then
			kauf += CFrame.Angles(0, math.rad(blick), 0) * W.FALLEN_PULT
		elseif p.art ~= "bahn" and p.art ~= "geschuetz" then
			kauf += vorn * ((if p.wand == false then t / 2 else t) + 1.2)
		end
		local x: Platz = { nr = nr, art = p.art, ware = "", raum = p.raum, pos = p.pos, blick = blick, wand = p.wand ~= false and p.art ~= "falle" and p.art ~= "bahn" and p.art ~= "geschuetz", kauf = kauf }
		liste[nr] = x
		if p.ware then -- dieser Platz nennt seine Ware selbst und zählt in der Reihe nicht mit
			x.ware = p.ware
			continue
		end
		if not jeArt[p.art] then jeArt[p.art] = {} end
		table.insert(jeArt[p.art], x)
	end
	for art, l in jeArt do
		local reihe: { string } = {}
		for _, w in REIHE[art] or {} do
			if not NEU[w] then table.insert(reihe, w) end
		end
		if #reihe == 0 then continue end
		table.sort(l, function(a: Platz, b: Platz)
			local x, y = tief[a.raum] or 99, tief[b.raum] or 99
			return if x == y then a.nr < b.nr else x < y
		end)
		for i, x in l do
			-- Gibt es mehr Plätze als Waren, beginnt die Reihe von vorn. Waffen: mehr Plätze als Waffen – die Reihe wird gestreckt, jede Waffe kommt vor
			local n = if art == "waffe" and #l > #reihe then math.floor((i - 1) * #reihe / #l) + 1 else (i - 1) % #reihe + 1
			x.ware = reihe[n]
		end
	end
	return liste
end
function W.platzId(nr: number): string return "platz:" .. nr end
function W.tuerId(id: any): string return "tuer:" .. tostring(id) end

-- ---------- Angebot: Name, Preis, Wirkung – und warum es gerade nicht geht ----------
-- z = was dieser Spieler hat und was gerade gilt (der Server baut es aus seinem Stand, der Spieler-Teil bekommt es im Stand geschickt)
export type Zustand = { strom: boolean, halb: boolean, runde: number, wi: number, stufen: { [string]: number }, perks: { [string]: boolean }, plaetze: number, chanceN: number, art: string, n: number, heil: boolean, bahnWarte: number, kaeufe: { [string]: number }?, mal: number?, ziele: any? } -- ziele: Aufträge und Suche (ZmZiele.stand)
export type Angebot = { n: string, d: string, preis: number, grund: string?, was: string? }
function W.malPreis(preis: number, mal: number): number return math.floor(preis * mal / 10 + 0.5) * 10 end
local function halbiert(preis: number, z: Zustand): number
	if z.mal and z.mal ~= 1 then preis = W.malPreis(preis, z.mal) end -- Regel „Preise“
	if z.perks.rabatt then preis = math.floor(preis * W.WIRKUNG.rabatt / 10 + 0.5) * 10 end
	return if z.halb then math.floor(preis / 20 + 0.5) * 10 else preis
end
-- ---------- Nach jedem Kauf etwas teurer ----------
-- Jeder Kauf derselben Ware kostet diesen Spieler danach ein Zehntel des Grundpreises mehr, höchstens das Eineinhalbfache davon. Es zählt je Ware und Spieler, nur in diesem Match.
-- Nicht dabei: Türen (für alle, einmal) und alles mit eigenen Stufen (Verstärken, Munition, Panzerung, Perk-Plätze), das wird schon mit jeder Stufe teurer.
W.TEURER = { je = 0.1, max = 1.5 }
W.STEIGT = { waffe = true, automat = true, granaten = true, kiste = true, falle = true, geschuetz = true, bahn = true, ruestung = true } :: { [string]: boolean }
function W.zaehler(art: string, ware: string): string return art .. "_" .. ware end
function W.teurer(preis: number, n: number): number
	return math.floor(preis * math.min(W.TEURER.max, 1 + W.TEURER.je * n) / 10 + 0.5) * 10
end
local STROM = "Hier fehlt noch Strom. Der Schalter steht im Kraftwerk."
W.STROM_FEHLT = STROM
-- an: läuft die Falle oder das Geschütz gerade („an“) oder ruht sie („ruht“)?
function W.angebot(art: string, ware: string, z: Zustand, lage: string?): Angebot
	local a: Angebot = { n = "", d = "", preis = 0 }
	if art == "waffe" then
		local wi = W.nummer(ware)
		a.n, a.d, a.preis = D.WAFFEN[wi].n, D.WAFFEN[wi].info, R.ZM_PREIS[ware] or 0
		if z.wi == wi then a.grund = "Diese Waffe hast du schon" end
	elseif art == "automat" then
		local p = W.PERK[ware]
		a.n, a.d, a.preis = p.n, p.d, p.preis
		local n = 0
		for _, hat in z.perks do
			if hat then n += 1 end
		end
		if not z.strom then
			a.grund = STROM
		elseif z.perks[ware] then
			a.grund = "Das hast du schon"
		elseif ware == "chance" and z.chanceN >= W.CHANCE_MAX then
			a.grund = "Mehr davon gibt es in diesem Match nicht"
		elseif n >= z.plaetze then
			local preis = W.PLATZ_PREIS[z.plaetze + 1]
			if preis then
				a.n, a.d, a.preis, a.was = "Noch ein Perk-Platz", "Alle deine Plätze sind belegt", preis, "platz"
			else
				a.grund = "Alle deine Plätze sind belegt"
			end
		end
	elseif art == "granaten" then
		local g = W.GRANATE[ware]
		a.n, a.d, a.preis = g.n, g.d, g.preis
		if z.art == ware and z.n >= W.vorrat(z.perks) then a.grund = "Dein Vorrat ist voll" end
	elseif art == "kiste" then
		a.n, a.d, a.preis = "Zufallskiste", "Eine zufällige Waffe", W.KISTE.preis
		if lage == "besetzt" then a.grund = "Gerade ist jemand anderes dran" elseif lage == "leer" then a.grund = "Die Kiste steht gerade woanders" end
	elseif art == "werkbank" then
		local preis = L.preis(ware, (z.stufen[ware] or 0) + 1)
		a.n = if ware == "kraft" then "Waffe verstärken" else "Mehr Munition"
		a.d = if ware == "kraft" then "30 % mehr Schaden, mit jeder Waffe" else "Größeres Magazin, schneller nachladen"
		a.preis = preis or 0
		if not preis then a.grund = "Du hast schon die höchste Stufe." end
	elseif art == "schmiede" then
		local stufe = (z.stufen[ware] or 0) + 1
		local preis = L.preis(ware, stufe)
		a.n = if ware == "kraft" then "Schmiede: Waffe verstärken" else "Schmiede: mehr Munition"
		a.d = if ware == "kraft" then "30 % mehr Schaden, mit jeder Waffe" else "Größeres Magazin, schneller nachladen"
		a.preis = math.floor((preis or 0) * W.SCHMIEDE_MAL / 10 + 0.5) * 10
		if not z.strom then a.grund = STROM elseif not preis then a.grund = "Du hast schon die höchste Stufe." end
	elseif art == "ruestung" then
		if ware == "panzer" then
			local preis = L.preis("panzer", (z.stufen.panzer or 0) + 1)
			a.n, a.d, a.preis = "Panzerung", "20 Leben mehr", preis or 0
			if not preis then a.grund = "Du hast schon die höchste Stufe." end
		else
			a.n, a.d, a.preis = "Reparatur", "Sofort wieder volles Leben", L.reparatur(z.runde)
			if z.heil then a.grund = "Du bist schon ganz heil" end
		end
	elseif art == "falle" then
		local f = W.FALLE[ware]
		a.n, a.d, a.preis = f.n, f.d, f.preis
		if not z.strom then a.grund = STROM elseif lage == "an" then a.grund = "Läuft schon" elseif lage == "ruht" then a.grund = "Muss erst abkühlen" end
	elseif art == "geschuetz" then
		if ware == "spule" then
			a.n, a.d, a.preis = "Funkenspule", "40 Sekunden: Funken treffen vier Zombies zugleich und bremsen sie", W.SPULE.preis
		else
			a.n, a.d, a.preis = "Geschütz", "Schießt 45 Sekunden auf alle Zombies in Sicht", W.GESCHUETZ.preis
		end
		if not z.strom then a.grund = STROM elseif lage == "an" then a.grund = "Läuft schon" elseif lage == "ruht" then a.grund = "Muss erst abkühlen" end
	elseif art == "strom" then
		a.n, a.d = "Hauptschalter", "Schaltet Automaten, Fallen, Schmiede und Schnellbahn ein"
		if z.strom then a.grund = "Der Strom ist schon an" end
	elseif art == "bahn" then
		a.n, a.d, a.preis = "Schnellbahn", "Du suchst dir aus, wohin die Fahrt geht", W.BAHN.preis
		if not z.strom then a.grund = STROM elseif lage == "zu" then a.grund = "Alle anderen Stationen sind noch zugesperrt" elseif z.bahnWarte > 0 then a.grund = "Die Bahn ist gleich wieder bereit" end
	end
	if art == "auftrag" then
		local x = z.ziele and z.ziele.auf
		a.n = "Auftrag für alle"
		if not x then
			a.grund = "Gerade hängt hier kein Auftrag"
		else
			a.n = "Auftrag: +" .. x.lohn .. " Punkte für alle"
			a.d = Plan.satz(x)
			if x.phase == "laeuft" then
				a.n = if x.art == "heil" then "Der Auftrag läuft" else "Auftrag: " .. x.hat .. " von " .. x.ziel
				a.grund = a.d
			elseif x.phase == "fertig" then
				a.grund = "Geschafft! In der nächsten Pause hängt ein neuer Auftrag."
			elseif x.phase == "vorbei" then
				a.grund = "Zu spät für diese Welle. In der Pause hängt ein neuer Auftrag."
			end
		end
	elseif art == "sicherung" then
		local x = z.ziele and z.ziele.such
		a.n, a.d = "Sicherungskasten", "Setz alle drei ein: ein Perk-Platz und 1.000 Punkte für alle"
		if not x or x.fertig then
			a.grund = "Alle Sicherungen stecken, der Zusatzstrom läuft"
		elseif x.n < Plan.TEILE then
			a.grund = "Sicherungen gefunden: " .. x.n .. " von 3. Such hier: " .. (Plan.ETAGE[x.wo] or "")
		end
	end
	if W.STEIGT[art] and a.was == nil and ware ~= "panzer" then a.preis = W.teurer(a.preis, z.kaeufe and z.kaeufe[W.zaehler(art, ware)] or 0) end
	a.preis = halbiert(a.preis, z)
	return a
end
local TUER_ART: { [string]: string } = { tor = "Öffnet den Weg, für alle und bis zum Ende", schutt = "Räumt den Weg frei, für alle und bis zum Ende", gitter = "Hebt das Gitter, für alle und bis zum Ende" }
-- hier = der Raum, in dem man steht: Der Hinweis nennt immer den auf der anderen Seite
function W.tuer(t: any, z: Zustand, karte: any?, hier: any?): Angebot
	local n = t.n
	if karte and hier ~= nil and hier == t.nach and karte.RAEUME[t.von] then n = karte.RAEUME[t.von].n end
	return { n = n, d = TUER_ART[t.art] or TUER_ART.tor, preis = halbiert(t.preis, z) }
end

-- Abstand am Boden zur Öffnung einer Tür. quer = die Wand steht quer zu x, die Öffnung liegt also längs z
function W.tuerAbstand(t: any, pos: Vector3): number
	local dx, dz = math.abs(pos.X - t.pos.X), math.abs(pos.Z - t.pos.Z)
	local b = t.breite / 2
	if t.quer then dz = math.max(0, dz - b) else dx = math.max(0, dx - b) end
	return math.sqrt(dx * dx + dz * dz)
end
function W.abstand(p: Platz, pos: Vector3): number
	local v = pos - p.kauf
	return Vector3.new(v.X, 0, v.Z).Magnitude
end
-- Stelle, die man vom Kopf aus frei sehen muss, um hier zu kaufen (3 Studs über dem Boden)
function W.sehen(p: Platz, pos: Vector3): Vector3
	local hoch = Vector3.new(0, 3, 0)
	if p.wand or p.art == "bahn" then return p.kauf + hoch end
	local v = Vector3.new(pos.X - p.kauf.X, 0, pos.Z - p.kauf.Z)
	return p.kauf + (if v.Magnitude > 0.1 then v.Unit * math.min(v.Magnitude, if p.art == "falle" then 1 else 3) else v) + hoch -- frei stehend: die Seite, auf der man steht
end
-- dasselbe bei einer Tür: die nächste Stelle der Öffnung, zwei Studs vor der Wand auf seiner Seite
function W.tuerSehen(t: any, pos: Vector3): Vector3
	local b = math.max(0, t.breite / 2 - 1)
	local x, z = t.pos.X, t.pos.Z
	if t.quer then
		z += math.clamp(pos.Z - z, -b, b)
		x += if pos.X < x then -2 else 2
	else
		x += math.clamp(pos.X - x, -b, b)
		z += if pos.Z < z then -2 else 2
	end
	return Vector3.new(x, t.pos.Y + 3, z)
end
function W.vonVorn(p: Platz, pos: Vector3): boolean return not p.wand or (pos - p.pos):Dot(W.vorn(p.blick)) >= 0 end -- durch die Wand von hinten: nein
-- fuss = Höhe der Füße: gleiche Etage?
function W.gleicheHoehe(y: number, fuss: number): boolean return math.abs(fuss - y) < W.HOCH end

return W
