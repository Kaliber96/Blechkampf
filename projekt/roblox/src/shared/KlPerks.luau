--!strict
-- Klassik: neue Fähigkeiten, Sonderrunden und Kombos. Neue Fähigkeiten hängt dieses Modul hinten an PerkDaten.LISTE an (und trägt sie in PerkDaten.VON ein),
-- die erzeugte Datei bleibt, wie sie ist. Regelfelder.luau lädt es als Erstes, damit Server und Spieler dieselbe Liste sehen.
-- Hier stehen nur Daten: Was sie im Kampf tun, steht in server/Klmehr.luau, wie sie aussehen in client/PerkBild.luau, Aufsatz.luau und Klmehrbild.luau.
local P: any = require(script.Parent.PerkDaten)

local X = {}

-- ---------- Sechs neue Fähigkeiten ----------
-- Kennungen nur aus Buchstaben: Die Figur trägt sie als „start1,wall1“. „f“ schreibt eine Zahl in die Werte; gewirkt wird erst im Kampf (Klmehr.luau).
X.NEU = {
	{ id = "start", n = "Blitzstart", d = "Die ersten 6 s jeder Runde: 30 % schneller, 40 % weniger Schaden", r = "c", max = 1, f = function(s: any) s.start = 1 end },
	{ id = "reserve", n = "Reservemagazin", d = "Ist das Magazin leer, ist es sofort wieder voll – alle 8 s", r = "c", max = 1, f = function(s: any) s.reserve = 1 end },
	{ id = "sammler", n = "Schrottsammler", d = "Jeder Abschuss gibt 10 Leben dazu, bis die Runde endet", r = "u", max = 2, f = function(s: any) s.sammler = (s.sammler or 0) + 10 end },
	{ id = "wall", n = "Notpanzer", d = "Unter 30 % Leben 3 s lang nur halber Schaden, einmal je Runde", r = "r", max = 1, f = function(s: any) s.wall = 1 end },
	{ id = "beben", n = "Nachbeben", d = "Landest du nach einem Sprung, bebt der Boden: 25 Schaden für alle Gegner ringsum", r = "e", max = 2, f = function(s: any) s.beben = (s.beben or 0) + 1 end },
	{ id = "koeder", n = "Köder", d = "Unter halbem Leben bleibt ein falscher Roboter stehen und lenkt ab", r = "e", max = 1, f = function(s: any) s.koeder = 1 end },
} :: { any }
for _, u in X.NEU do
	if not P.VON[u.id] then
		table.insert(P.LISTE, u)
		P.VON[u.id] = u
	end
end
-- Private Runde ohne Extras: Die neuen Fähigkeiten tun dort nichts, also liegen sie auch nicht im Topf
function X.imTopf(ja: boolean)
	for _, u in X.NEU do u.aus = if ja then nil else true end
end

-- ---------- Sonderrunden ----------
-- regeln: nur Werte, die auch in privaten Runden einstellbar sind (Regelfelder.luau). sicht: so weit sehen Bots. kopf: so viel größer sind Köpfe.
export type Sonder = { id: string, n: string, d: string, farbe: Color3, regeln: { [string]: any }?, sicht: number?, kopf: number?, licht: string? }
local C = Color3.fromRGB
X.SONDER = {
	{ id = "mond", n = "Mondsprung", d = "Kaum Schwerkraft: Alle springen doppelt so hoch.", farbe = C(196, 206, 255), regeln = { schwerkraft = 35, sprung = 200 } },
	{ id = "dunkel", n = "Finsternis", d = "Das Licht ist aus. Jeder trägt einen Scheinwerfer.", farbe = C(255, 214, 120), sicht = 45, licht = "dunkel" },
	{ id = "nebel", n = "Nebelbank", d = "Dichter Nebel: Gegner siehst du erst aus der Nähe.", farbe = C(188, 206, 222), sicht = 40, licht = "nebel" },
	{ id = "dick", n = "Dickschädel", d = "Alle Köpfe sind riesig und leicht zu treffen.", farbe = C(255, 170, 90), kopf = 1.6 },
	{ id = "kopf", n = "Nur Kopf", d = "Nur Kopftreffer zählen. Alle haben weniger Leben.", farbe = C(255, 108, 96), regeln = { nurKopf = true, leben = 75 } },
	{ id = "duenn", n = "Hauchdünn", d = "Alle haben nur halb so viel Leben.", farbe = C(150, 226, 255), regeln = { leben = 50 } },
	{ id = "koloss", n = "Panzerkolosse", d = "Alle haben doppelt so viel Leben, laufen aber langsamer.", farbe = C(170, 190, 224), regeln = { leben = 200, tempo = 90 } },
	{ id = "vollgas", n = "Vollgas", d = "Alle laufen viel schneller.", farbe = C(255, 134, 44), regeln = { tempo = 130 } },
	{ id = "dauer", n = "Dauerfeuer", d = "Die Magazine werden nie leer.", farbe = C(255, 200, 70), regeln = { munition = "endlos" } },
} :: { Sonder }
X.SONDERVON = {} :: { [string]: Sonder }
for _, s in X.SONDER do X.SONDERVON[s.id] = s end

-- ---------- Kombos ----------
-- Wer beide Fähigkeiten hat, bekommt die Kombo von selbst dazu.
export type Kombo = { id: string, a: string, b: string, n: string, d: string, farbe: Color3 }
X.KOMBOS = {
	{ id = "eis", a = "slow", b = "chain", n = "Eissturm", d = "Dein Kettenblitz bremst jetzt auch", farbe = C(120, 214, 255) },
	{ id = "gift", a = "poison", b = "boom", n = "Giftwolke", d = "Deine Einschläge hinterlassen giftigen Dampf", farbe = C(140, 235, 80) },
	{ id = "feld", a = "mines", b = "dbomb", n = "Minenfeld", d = "Fällst du, bleiben drei Minen zurück", farbe = C(255, 96, 76) },
	{ id = "oel", a = "leech", b = "lastst", n = "Ölrausch", d = "Unter 30 % Leben heilst du dich doppelt", farbe = C(214, 60, 96) },
	{ id = "schall", a = "spd", b = "boots", n = "Überschall", d = "Nach 2 s Sprint wirft dein erster Treffer den Gegner zurück", farbe = C(90, 232, 255) },
	{ id = "burg", a = "giant", b = "tank", n = "Festung", d = "Kein Rückstoß; nach 5 s Ruhe zählt der erste Treffer nur halb", farbe = C(186, 200, 226) },
	{ id = "meteor", a = "triple", b = "beben", n = "Meteor", d = "Dein Nachbeben wird viel größer und stärker", farbe = C(255, 140, 50) },
	{ id = "trommel", a = "mag", b = "rel", n = "Trommelfeuer", d = "Nach dem Laden läufst du 2 s lang schneller", farbe = C(255, 206, 80) },
} :: { Kombo }
-- Welche Kombos hat jemand? (Kennung → true)
function X.kombos(ups: any): { [string]: boolean }
	local l: { [string]: boolean } = {}
	for _, c in X.KOMBOS do
		if (ups[c.a] or 0) > 0 and (ups[c.b] or 0) > 0 then l[c.id] = true end
	end
	return l
end
-- Welche neue Kombo brächte diese Karte? Dazu die Fähigkeit, mit der sie zusammengeht
function X.kombo(ups: any, id: string): (Kombo?, string?)
	if (ups[id] or 0) > 0 then return nil, nil end
	for _, c in X.KOMBOS do
		if c.a == id and (ups[c.b] or 0) > 0 then return c, c.b end
		if c.b == id and (ups[c.a] or 0) > 0 then return c, c.a end
	end
	return nil, nil
end

return X
