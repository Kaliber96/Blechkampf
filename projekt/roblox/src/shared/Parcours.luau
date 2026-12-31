--!strict
-- Parcours (31.12.): das Jump and Run der Lobby als reine Daten und Rechnung. Hier steht, wo jede Station liegt, wie sie sich bewegt und wie der Lauf gezählt
-- wird. Server (Parcoursbau stellt die Teile hin, Parcourslauf prüft und misst) und Spieler (Parcoursbild bewegt sie) lesen dieselben Zahlen.
-- Alle Orte von der Hallenmitte aus (Hallenmass.MITTE), y = Oberseite, auf der man steht. Richtung in Grad wie in Hallenmass: 0 = Norden (−Z), im Uhrzeigersinn.
--
-- Was sich bewegt, ist eine Formel über der gemeinsamen Uhr (workspace:GetServerTimeNow). Der Server stellt jedes Teil nur einmal in seine Grundstellung; bewegt
-- wird es auf jedem Rechner selbst, in jedem Bild neu ausgerechnet. Die Figur gehört ihrem Spieler, also rechnet auch er die Stöße: Er steht genau auf dem, was
-- er sieht, nichts ruckelt durch die Leitung, und alle sehen dasselbe zur selben Zeit.
local P = {}
local V = Vector3.new
local PI = math.pi

-- ---------- Bewegung der Figur in der Lobby (Lobby.luau, Bau.luau, Main.server.luau) ----------
P.TEMPO = 22 -- hum.WalkSpeed
P.SPRUNG = 3.85 -- hum.JumpHeight
P.SCHWERE = 93.75 -- workspace.Gravity
P.WURZEL = 2.3 -- so hoch über den Sohlen sitzt die Mitte der Figur
P.KOERPER = 4.7 -- so hoch ist sie
local AB = math.sqrt(2 * P.SCHWERE * P.SPRUNG) -- Tempo beim Absprung
-- So lange ist man in der Luft, bis man hoch Studs über der Absprungstelle landet (nil: zu hoch)
function P.flugzeit(hoch: number): number?
	local w = AB * AB - 2 * P.SCHWERE * hoch
	return if w < 0 then nil else (AB + math.sqrt(w)) / P.SCHWERE
end
-- So weit kommt man dabei von Kante zu Kante (ohne die halbe Fußlänge, die man an beiden Kanten noch übersteht: Das ist die Reserve)
function P.weite(hoch: number): number
	local t = P.flugzeit(hoch)
	return if t then t * P.TEMPO else 0
end

-- ---------- Stationen ----------
-- art: wie sie aussieht (Parcoursbau.luau). b = Breite quer zur Laufrichtung, l = Länge in Laufrichtung, h = Laufrichtung in Grad, rund = Scheibe mit Durchmesser b
-- bew: "pendel" (quer oder längs, an einem Seil), "schub" (dasselbe auf einer Schiene), "dreh" (um die Hochachse), "kreis" (senkrechter Kreis, bleibt waagerecht),
--      "kipp" (kippt im Takt weg). T = Dauer einer Runde in Sekunden, ph = Anteil, um den sie versetzt ist, weit = Ausschlag in Studs, laengs = in Laufrichtung
-- band: Tempo des Förderbands (mit dem Weg > 0). quer: das Band läuft quer (nach rechts > 0). presse: Der Stampfer darüber schlägt alle T Sekunden zu
export type Station = {
	art: string, x: number, y: number, z: number, b: number, l: number, h: number, rund: boolean?,
	bew: string?, T: number?, ph: number?, weit: number?, laengs: boolean?, seil: number?,
	band: number?, quer: number?, presse: boolean?,
	ab: number, punkt: number?, nr: number,
}
P.ABSCHNITTE = {
	{ n = "Schrottplatz" }, { n = "Förderbänder" }, { n = "Schrottpresse" }, { n = "Zahnräder" },
	{ n = "Rohrbahn" }, { n = "Krankette" }, { n = "Kippbleche" }, { n = "Dachauge" },
} :: { { n: string } }
P.STATIONEN = {} :: { Station }
P.PUNKTE = {} :: { number } -- Station jedes Kontrollpunkts; PUNKTE[1] ist der Start, der letzte das Ziel

do
	local ab = 1
	local function s(art: string, x: number, z: number, y: number, h: number, b: number, l: number, mehr: { [string]: any }?)
		local st: any = { art = art, x = x, y = y, z = z, h = h, b = b, l = l, ab = ab, nr = #P.STATIONEN + 1 }
		for k, v in mehr or {} do st[k] = v end
		table.insert(P.STATIONEN, st)
	end
	-- Kontrollpunkt: beendet einen Abschnitt, der nächste beginnt hier
	-- (halt: nur eine Rast mittendrin, der Abschnitt geht danach weiter)
	local function punkt(art: string, x: number, z: number, y: number, h: number, b: number, l: number, halt: boolean?)
		s(art, x, z, y, h, b, l)
		table.insert(P.PUNKTE, #P.STATIONEN)
		P.STATIONEN[#P.STATIONEN].punkt = #P.PUNKTE
		if #P.PUNKTE > 1 and not halt then ab += 1 end
	end
	-- 1 · Schrottplatz: vom Hallenboden über Kisten, Reifen, Motorblock und Träger. Leicht
	punkt("start", 43.5, 22, 0.5, 90, 8, 8)
	s("kiste", 52.5, 15, 2.2, 110, 4.8, 4.8)
	s("reifen", 61, 10, 3.8, 110, 4.8, 4.8, { rund = true })
	-- (in weitem Bogen um das Tor für private Runden: Es steht bei 84/0 und ist acht Studs breit nach jeder Seite)
	s("motor", 70, 12, 5.4, 95, 5, 5)
	s("kiste", 79, 15, 7, 105, 4.6, 4.6)
	s("traeger", 88.5, 15.5, 8.6, 90, 2.8, 7.5)
	s("fass", 98, 13, 10.2, 70, 4.2, 4.2, { rund = true })
	s("motor", 98, 22.5, 11.6, 180, 4.6, 4.6)
	punkt("punkt", 90, 29, 12.8, 230, 7, 7)
	-- 2 · Förderbänder: mit dem Lauf, gegen ihn, quer dazu
	s("band", 80, 36.5, 13.8, 235, 4.6, 11, { band = 7 })
	s("band", 69.5, 48, 14.9, 200, 4.6, 11, { band = -7 })
	s("kiste", 71.5, 60.5, 16, 170, 4.2, 4.2)
	s("band", 63, 69, 17, 230, 4.6, 11, { band = 9 })
	s("band", 52, 78.5, 17.8, 270, 8.5, 5.5, { quer = 6 })
	s("band", 41, 85, 18.8, 270, 4.2, 9, { band = -9 })
	punkt("punkt", 29.5, 81, 19.8, 270, 7, 7)
	-- 3 · Schrottpresse: Stampfer im Takt; dazwischen ruhige Trittsteine
	s("block", 19.5, 85.5, 20.5, 270, 4, 4)
	s("presse", 8.5, 88, 21, 270, 7, 6.5, { presse = true, T = 3.6, ph = 0 })
	s("block", -1.5, 84, 21.8, 270, 3.8, 3.8)
	s("presse", -12, 87.5, 22.4, 270, 7, 6.5, { presse = true, T = 3.2, ph = 0.3 })
	s("presse", -23, 91, 23, 270, 7, 6, { presse = true, T = 3.2, ph = 0.8 })
	s("block", -33, 88, 23.8, 280, 3.6, 3.6)
	s("presse", -42.5, 83, 24.4, 290, 7, 6, { presse = true, T = 2.8, ph = 0.1 })
	punkt("punkt", -53, 78, 25.2, 300, 7, 7)
	-- 4 · Zahnräder: liegende Räder drehen dich mit, zwei Schaufelräder heben dich
	s("rad", -62.5, 69.5, 26, 310, 9, 9, { rund = true, bew = "dreh", T = 9, ph = 0 })
	s("rad", -70, 59.5, 27.2, 320, 7.5, 7.5, { rund = true, bew = "dreh", T = -7, ph = 0 })
	s("schaufel", -78.5, 51, 29.6, 325, 4.6, 4.6, { bew = "kreis", T = 6, ph = 0, weit = 2.4 })
	s("rad", -85, 41, 31.6, 345, 7.5, 7.5, { rund = true, bew = "dreh", T = 6, ph = 0 })
	s("schaufel", -88, 30, 33.6, 0, 4.4, 4.4, { bew = "kreis", T = -5, ph = 0.5, weit = 2.4 })
	s("rad", -83, 20.5, 35.4, 40, 6.5, 6.5, { rund = true, bew = "dreh", T = -5, ph = 0 })
	punkt("punkt", -73.5, 26, 36.4, 100, 6.5, 6.5)
	-- 5 · Rohrbahn: balancieren
	s("rohr", -63.5, 24, 37.2, 100, 1.9, 9)
	s("rohr", -54, 18, 38, 60, 1.8, 8)
	s("rohr", -47, 25.5, 38.8, 170, 1.8, 9)
	s("ventil", -44.5, 37, 39.8, 160, 3, 3, { rund = true })
	s("rohr", -50.5, 45, 40.6, 235, 1.6, 9)
	s("rohr", -60, 50.5, 41.4, 225, 1.6, 8)
	punkt("punkt", -70, 60, 42.4, 160, 6, 6)
	-- 6 · Krankette: Haken und Container schwingen am Seil
	s("container", -66, 71, 43, 110, 4.6, 5.4, { bew = "pendel", T = 5, ph = 0, weit = 2.8, seil = 18 })
	s("haken", -56, 73.5, 43.8, 110, 3.4, 3.4, { bew = "pendel", T = 4, ph = 0.25, weit = 2.2, laengs = true, seil = 18 })
	s("container", -46.5, 66, 44.6, 60, 4.2, 6.4, { bew = "pendel", T = 4.6, ph = 0.5, weit = 3.4, seil = 20 })
	s("container", -36, 60, 45.4, 75, 4.2, 5.4, { bew = "pendel", T = 4.4, ph = 0.1, weit = 3.4, seil = 20 })
	s("haken", -25.5, 63, 46, 115, 3.2, 3.2, { bew = "pendel", T = 3.6, ph = 0, weit = 2, laengs = true, seil = 20 })
	s("container", -14, 69, 46.8, 100, 4, 5.4, { bew = "pendel", T = 4.2, ph = 0.3, weit = 3.8, seil = 19 })
	punkt("punkt", -1, 69, 47.4, 90, 6, 6)
	-- 7 · Kippbleche: hinter dem Koloss hinauf; jedes Blech gibt im Takt nach
	s("blech", 9, 69.5, 48.6, 90, 3.8, 3.8, { bew = "kipp", T = 4, ph = 0 })
	s("blech", 18.5, 66.5, 50.2, 80, 3.6, 3.6, { bew = "kipp", T = 4, ph = 0.35 })
	s("traeger", 27, 61, 51.8, 60, 1.6, 5.2)
	s("blech", 34.5, 54, 53.6, 45, 3.4, 3.4, { bew = "kipp", T = 3.6, ph = 0.1 })
	s("blech", 40, 45.5, 55.4, 30, 3.2, 3.2, { bew = "kipp", T = 3.6, ph = 0.5 })
	s("blech", 43, 36, 57.2, 10, 3.2, 3.2, { bew = "kipp", T = 3.4, ph = 0.8 })
	punkt("punkt", 41.5, 26, 59, 350, 5.5, 5.5)
	-- 8 · Dachauge: Laufgitter, Laufkatzen und Lüfter hoch unter offenem Himmel. Schwer
	s("gitter", 44, 15.5, 60.6, 10, 2.6, 4.2)
	s("katze", 46, 4.5, 62.2, 0, 3.2, 3.2, { bew = "schub", T = 4.4, ph = 0, weit = 3 })
	s("gitter", 46.5, -6.5, 63.8, 0, 2.2, 4.2)
	s("luefter", 43, -17, 65.4, 340, 4.6, 4.6, { rund = true, bew = "dreh", T = 4, ph = 0 })
	s("gitter", 37.5, -26.5, 67, 320, 2, 4.2)
	s("blech", 30, -35, 68.6, 315, 3, 3, { bew = "kipp", T = 3.4, ph = 0.4 })
	s("traeger", 20, -40.5, 70.2, 295, 1.4, 5.2)
	s("katze", 9, -43.5, 71.8, 280, 3.2, 3.2, { bew = "schub", T = 3.8, ph = 0.2, weit = 3, laengs = true })
	s("gitter", -3, -45, 72.8, 270, 2, 3.2)
	s("luefter", -14, -43, 73.8, 260, 4.2, 4.2, { rund = true, bew = "dreh", T = -3.4, ph = 0 })
	s("gitter", -24.5, -39, 74.8, 245, 1.8, 2.8)
	punkt("punkt", -35, -35, 75.6, 225, 5.5, 5.5, true)
	s("rohr", -42, -26.5, 76.4, 210, 1.5, 6.5)
	s("katze", -46, -16, 77.4, 195, 3.2, 3.2, { bew = "schub", T = 4, ph = 0.6, weit = 3 })
	s("blech", -47, -5.5, 78.4, 185, 3, 3, { bew = "kipp", T = 3.4, ph = 0.2 })
	s("luefter", -46.5, 5.5, 79.4, 180, 4.2, 4.2, { rund = true, bew = "dreh", T = 3.2, ph = 0 })
	s("traeger", -44, 16, 80.4, 165, 1.4, 5.2)
	s("katze", -39, 27, 81.4, 150, 3.2, 3.2, { bew = "schub", T = 3.6, ph = 0.1, weit = 3, laengs = true })
	s("blech", -31, 34.5, 82.6, 130, 3, 3, { bew = "kipp", T = 3.2, ph = 0.7 })
	s("gitter", -22.5, 40, 83.8, 120, 1.8, 2.8)
	punkt("ziel", -11, 41, 84.8, 90, 11, 10)
end

-- ---------- Bewegung ----------
-- Grundstellung der Oberseite: −Z zeigt in Laufrichtung
function P.grund(s: Station): CFrame
	return CFrame.new(s.x, s.y, s.z) * CFrame.Angles(0, -math.rad(s.h), 0)
end
local function anteil(s: Station, t: number): number
	return (t / math.abs(s.T or 1) + (s.ph or 0)) % 1
end
-- Kippblech: zwei Drittel der Zeit liegt es fest, davon die letzten 0,6 Sekunden zittert es (und seine Lampen werden rot), dann klappt es weg und kommt weich zurück
P.WARNUNG = 0.6
P.OFFEN = 1.1 -- so lange (Sekunden) ist es weg, samt Auf- und Zuklappen
function P.kipp(s: Station, t: number): (number, boolean, boolean) -- Winkel, trägt es?, warnt es?
	local T = s.T or 4
	local rest = T - anteil(s, t) * T -- Sekunden bis zum Ende der Runde
	if rest > P.OFFEN then return 0, true, rest < P.OFFEN + P.WARNUNG end
	local k = 1 - rest / P.OFFEN -- 0 … 1 während es weg ist
	local auf = if k < 0.25 then k / 0.25 elseif k > 0.65 then (1 - k) / 0.35 else 1
	auf = auf * auf * (3 - 2 * auf)
	return auf * 1.35, false, true
end
-- Stampfer: So hoch steht seine Unterseite über der Platte. Er wartet oben, zittert, fällt schnell, bleibt kurz liegen und fährt langsam wieder hoch
P.HUB = 7.4
P.PRESSE = { fall = 0.16, unten = 0.35, hoch = 0.9 } -- Sekunden
function P.stampf(s: Station, t: number): (number, boolean) -- Höhe, warnt er?
	local T = s.T or 3
	local z = anteil(s, t) * T
	local p = P.PRESSE
	local warte = T - p.fall - p.unten - p.hoch
	if z < warte then return P.HUB, warte - z < P.WARNUNG end
	z -= warte
	if z < p.fall then return P.HUB * (1 - (z / p.fall) ^ 2) + 0.08, true end
	z -= p.fall
	if z < p.unten then return 0.08, true end
	local k = (z - p.unten) / p.hoch
	return 0.08 + (P.HUB - 0.08) * k * k * (3 - 2 * k), false
end
P.QUETSCHT = 4.2 -- steht jemand darunter, wenn der Stampfer tiefer als das ist, geht es zurück zum Kontrollpunkt (nur beim Fallen und Liegen)
function P.quetscht(s: Station, t: number): boolean
	local hoch, warnt = P.stampf(s, t)
	return warnt and hoch < P.QUETSCHT
end
-- Oberseite der Station zur Zeit t (ohne das Kippen: Wer darauf steht, rutscht nicht, er fällt)
function P.lage(s: Station, t: number): CFrame
	local g = P.grund(s)
	local bew = s.bew
	if bew == nil or bew == "kipp" then return g end
	local w = anteil(s, t) * 2 * PI
	if (s.T or 1) < 0 then w = -w end
	if bew == "dreh" then return g * CFrame.Angles(0, -w, 0) end
	local weit = s.weit or 0
	if bew == "kreis" then return g * CFrame.new(0, -math.cos(w) * weit, -math.sin(w) * weit) end
	local a = math.sin(w) * weit
	local hoch = if s.seil then s.seil - math.sqrt(s.seil * s.seil - a * a) else 0
	return g * (if s.laengs then CFrame.new(0, hoch, -a) else CFrame.new(a, hoch, 0))
end

-- Dieselbe Bewegung für die Teile, die nur dazugehören (Parcoursbau stellt sie in der Grundstellung hin, alles um P.grund herum):
-- Seile eines Pendels: schwenken um ihren Aufhänger
function P.seil(s: Station, t: number): CFrame
	local g, l = P.grund(s), s.seil or 1
	local w = anteil(s, t) * 2 * PI
	local a = math.asin(math.clamp(math.sin(if (s.T or 1) < 0 then -w else w) * (s.weit or 0) / l, -1, 1))
	return g * CFrame.new(0, l, 0) * (if s.laengs then CFrame.Angles(a, 0, 0) else CFrame.Angles(0, 0, a)) * CFrame.new(0, -l, 0)
end
-- Arm eines Schaufelrads: dreht um die Achse, die Schaufel hängt an seinem Ende
function P.arm(s: Station, t: number): CFrame
	local w = anteil(s, t) * 2 * PI
	return P.grund(s) * CFrame.Angles(if (s.T or 1) < 0 then -w else w, 0, 0)
end
-- Kippblech: das Scharnier sitzt an der hinteren Kante, vorn klappt es nach unten
function P.klappe(s: Station, t: number): CFrame
	local w = P.kipp(s, t)
	return P.grund(s) * CFrame.new(0, 0, s.l / 2) * CFrame.Angles(-w, 0, 0) * CFrame.new(0, 0, -s.l / 2)
end
-- Mitnehmer eines Förderbands: Nr. i von n, Ort entlang des Bands (−0,5 … 0,5 der Länge)
function P.mitnehmer(s: Station, t: number, i: number, n: number): number
	local lang = if s.quer then s.b else s.l
	return ((i - 1) / n + (s.band or s.quer or 0) * t / lang) % 1 - 0.5
end

-- ---------- Zählen ----------
-- Weg von Station zu Station, aufaddiert: So weit ist man
P.WEG = {} :: { number }
do
	local weg = 0
	for i, s in P.STATIONEN do
		if i > 1 then
			local v = P.STATIONEN[i - 1]
			weg += V(s.x - v.x, 0, s.z - v.z).Magnitude
		end
		P.WEG[i] = weg
	end
end
P.LANG = P.WEG[#P.WEG]
P.ENDE = #P.PUNKTE
-- Kürzeste glaubhafte Zeit je Abschnitt: der gerade Weg im vollen Lauf, ohne ein einziges Mal zu warten. Darunter war es kein Laufen
P.MIN = {} :: { number }
for i = 2, #P.PUNKTE do P.MIN[i - 1] = (P.WEG[P.PUNKTE[i]] - P.WEG[P.PUNKTE[i - 1]]) / P.TEMPO * 0.9 end
P.MINDEST = 0
for _, m in P.MIN do P.MINDEST += m end
P.HOECHST = 3600 -- länger als eine Stunde gilt nicht mehr als ein Lauf

-- Steht jemand mit den Füßen bei lokal (von der Hallenmitte aus) an dieser Station? zu: so viel Luft ringsum (die Bewegung zählt mit)
function P.bei(s: Station, lokal: Vector3, zu: number): boolean
	local m = (s.weit or 0) + zu
	local d = lokal.Y - s.y
	if d < -1.6 - (if s.bew == "kreis" then s.weit or 0 else 0) or d > 5.5 + (s.weit or 0) then return false end
	return V(lokal.X - s.x, 0, lokal.Z - s.z).Magnitude <= math.max(s.b, s.l) * 0.6 + m
end
-- Neue Station eines Läufers, der zuletzt bei „ist“ war: höchstens „budget“ Studs weiter auf dem Weg, nie hinter den letzten Kontrollpunkt „punkt“ zurück
function P.weiter(ist: number, punkt: number, lokal: Vector3, budget: number): number
	local best = nil
	for i = P.PUNKTE[punkt], #P.STATIONEN do
		if P.WEG[i] - P.WEG[ist] > budget then break end
		if P.bei(P.STATIONEN[i], lokal, 0.8) then
			-- zwei Stationen liegen nie so nah, dass es zwei sein könnten; bleibt trotzdem eine Wahl, gilt die nächste am alten Stand
			if not best or math.abs(i - ist) < math.abs(best - ist) then best = i end
		end
	end
	return best or ist
end
-- Unter dieser Höhe (Füße) ist man heruntergefallen, wenn man zuletzt bei Station ist war
P.TIEF = 6.5
function P.sturz(ist: number): number
	local tief = math.huge
	for i = math.max(1, ist - 1), math.min(#P.STATIONEN, ist + 2) do
		local s = P.STATIONEN[i]
		tief = math.min(tief, s.y - (if s.bew == "kreis" then s.weit or 0 else 0))
	end
	return tief - P.TIEF
end
-- Heruntergefallen? Am Anfang ist der Boden nah: Wer schon auf der dritten Station war und wieder auf dem Hallenboden steht, zählt auch dazu
function P.gefallen(ist: number, fuss: number): boolean
	return fuss < P.sturz(ist) or (ist >= 4 and fuss < 0.6)
end
-- Hier stellt man sich an einem Kontrollpunkt wieder hin: Mitte der Figur, Blick zur nächsten Station
function P.stand(punkt: number): CFrame
	local s = P.STATIONEN[P.PUNKTE[punkt]]
	local n = P.STATIONEN[math.min(#P.STATIONEN, s.nr + 1)]
	local ort = V(s.x, s.y + P.WURZEL + 0.15, s.z)
	return if n == s then CFrame.new(ort) * CFrame.Angles(0, -math.rad(s.h), 0) else CFrame.lookAt(ort, V(n.x, ort.Y, n.z))
end

-- ---------- Zeiten und Lohn ----------
P.ERSTES = 300 -- Coins beim allerersten Durchlauf (dazu der Erfolg)
P.TAEGLICH = 60 -- danach einmal am Tag
P.JE = 10000000 -- Rangliste: Tag × 10 Millionen + (10 Millionen − Millisekunden). So steht der heutige Tag oben und die kürzeste Zeit zuerst
function P.rangWert(tag: number, ms: number): number return tag * P.JE + P.JE - math.clamp(math.floor(ms), 1, P.JE - 1) end
function P.rangZeit(tag: number, wert: number): number? -- Millisekunden, nil: von einem anderen Tag
	return if math.floor(wert / P.JE) == tag and wert % P.JE > 0 then P.JE - wert % P.JE else nil
end
-- „2:41,3“
function P.zeit(ms: number): string
	local z = math.floor(math.max(0, ms) / 100)
	return string.format("%d:%02d,%d", z // 600, z // 10 % 60, z % 10)
end

return P
