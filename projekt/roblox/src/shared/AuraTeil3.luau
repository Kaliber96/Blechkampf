--!strict
-- Auren, Bauanleitungen Teil 3 von 4: Plasmakugel, Phönixglut, Sternenstaub, Matrixregen, Runenkreis, Geisterschar, Supernova, Drachenfeuer.
-- BODEN[Name](w) zeichnet den Kreis am Boden und gibt puls(k) zurück (kurz aufleuchten); BAU[Name](w) baut alles um den Körper.
local Werk = require(script.Parent.AuraWerk)
type Stift = Werk.Stift
type Bauer = Werk.Bauer
local C, V, CF, W = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local FELD = Enum.Material.ForceField
local sin, cos, floor, max, min, clamp, abs, PI, ZWEI = math.sin, math.cos, math.floor, math.max, math.min, math.clamp, math.abs, math.pi, math.pi * 2
local WEISS, SCHWARZ = C(255, 255, 255), C(0, 0, 0)
local zuf, weich, kreis, misch, schein, fleck, nebel, glimmen = Werk.zuf, Werk.weich, Werk.kreis, Werk.misch, Werk.schein, Werk.fleck, Werk.nebel, Werk.glimmen
local flammen, glitzern, saeulen, blitz, nachglut, ort, grund, lichtreif = Werk.flammen, Werk.glitzern, Werk.saeulen, Werk.blitz, Werk.nachglut, Werk.ort, Werk.grund, Werk.lichtreif
local flechtwerk, perlen, striche, sternzug, vieleck, lanze, zacke, steinchen = Werk.flechtwerk, Werk.perlen, Werk.striche, Werk.sternzug, Werk.vieleck, Werk.lanze, Werk.zacke, Werk.steinchen
local funkelstern, entladung, figur, HOEHE, lagen, spirale = Werk.funkelstern, Werk.entladung, Werk.figur, Werk.HOEHE, Werk.lagen, Werk.spirale

local BAU: { [string]: (Bauer) -> () } = {}
local BODEN: { [string]: (Bauer) -> (number) -> () } = {}
-- Erfundene Runen aus Klingen: spitze Striche wie mit dem Messer geritzt (keine Buchstaben, keine echten Runen). Feld −0,6 … 0,6 breit und −0,9 … 0,9 hoch
-- k = Klingen { x0, y0, x1, y1, Breite }, p = Punkte { x, y, Radius }
local GLYPHEN: { { k: { { number } }, p: { { number } } } } = {
	{ k = { { -0.5, -0.7, 0, 0.6, 0.1 }, { -0.16, -0.88, 0.3, 0.9, 0.13 }, { 0.22, -0.66, 0.56, 0.42, 0.09 } }, p = { { -0.44, 0.46, 0.11 } } }, -- Krallenspur
	{ k = { { -0.6, 0, 0.05, 0.46, 0.1 }, { -0.05, 0.46, 0.6, 0, 0.1 }, { -0.6, 0, 0.05, -0.46, 0.1 }, { -0.05, -0.46, 0.6, 0, 0.1 }, { 0, 0.94, 0, 0.52, 0.08 }, { 0, -0.94, 0, -0.52, 0.08 } }, p = { { 0, 0, 0.15 } } }, -- Auge
	{ k = { { 0.42, 0.9, -0.36, 0.3, 0.12 }, { -0.38, 0.46, -0.38, -0.46, 0.11 }, { 0.42, -0.9, -0.36, -0.3, 0.12 }, { -0.02, -0.2, 0.52, 0.22, 0.09 } }, p = { { 0.12, 0.42, 0.1 } } }, -- Sichel
	{ k = { { -0.52, -0.88, 0.44, 0.88, 0.14 }, { -0.5, 0.62, 0.5, -0.5, 0.11 } }, p = { { -0.52, -0.06, 0.1 }, { 0.52, 0.14, 0.1 } } }, -- gekreuzte Klingen
	{ k = { { -0.62, 0.7, 0.62, 0.78, 0.1 }, { -0.44, 0.6, -0.3, -0.24, 0.1 }, { 0, 0.6, 0.02, -0.92, 0.13 }, { 0.44, 0.62, 0.32, -0.24, 0.1 } }, p = { { -0.3, -0.62, 0.09 }, { 0.34, -0.62, 0.09 } } }, -- Reißzähne
	{ k = { { -0.42, -0.88, -0.14, 0.84, 0.12 }, { 0.42, -0.88, 0.14, 0.84, 0.12 }, { -0.62, 0, 0.62, 0.16, 0.09 } }, p = { { 0, -0.5, 0.11 } } }, -- Tor
	{ k = { { -0.38, -0.9, 0.36, 0.9, 0.13 }, { -0.14, -0.34, 0.46, -0.5, 0.09 }, { 0.02, 0.04, 0.58, -0.02, 0.09 }, { 0.06, 0.34, -0.5, 0.62, 0.09 } }, p = { { -0.4, 0.12, 0.09 } } }, -- Feder
	{ k = { { 0, 0.94, -0.46, 0.04, 0.11 }, { 0, 0.94, 0.46, 0.04, 0.11 }, { -0.46, -0.08, 0, -0.94, 0.11 }, { 0.46, -0.08, 0, -0.94, 0.11 }, { 0, 0.44, 0, -0.44, 0.13 } }, p = {} }, -- Schlangenauge
}
-- scharf = gefüllte Klingen mit Licht- und Schattenseite und dunklem Saum (groß, nah am Betrachter), sonst einfache Striche (klein, am Boden)
local function glyphe(st: Stift, nr: number, x: number, y: number, g: number, dreh: number, f: Color3, saum: Color3?)
	local z = GLYPHEN[(nr - 1) % #GLYPHEN + 1]
	local quer: number = if (nr - 1) // #GLYPHEN % 2 == 1 then -1 else 1 -- die zweite Runde ist gespiegelt
	local c, s = cos(dreh), sin(dreh)
	local function bei(px: number, py: number): (number, number)
		px *= quer
		return x + (px * c - py * s) * g, y + (py * c + px * s) * g
	end
	if saum then
		for _, k in z.k do
			local x0, y0 = bei(k[1], k[2])
			local x1, y1 = bei(k[3], k[4])
			local lx, ly = x1 - x0, y1 - y0
			local l = max(0.001, math.sqrt(lx * lx + ly * ly))
			local nx, ny = -ly / l * k[5] * g, lx / l * k[5] * g
			local mx, my = x0 + lx * 0.44, y0 + ly * 0.44
			st.weg({ { x0, y0 }, { mx + nx, my + ny }, { x1, y1 }, { mx - nx, my - ny } }, 0.13 * g, saum, true)
		end
	end
	for _, k in z.k do
		local x0, y0 = bei(k[1], k[2])
		local x1, y1 = bei(k[3], k[4])
		if saum then lanze(st, x0, y0, x1, y1, k[5] * g, misch(f, WEISS, 0.55), f) else st.linie(x0, y0, x1, y1, k[5] * g * 1.5, f) end
	end
	if st.grob then return end
	for _, p in z.p do
		local u, v = bei(p[1], p[2])
		if saum then st.punkt(u, v, p[3] * g * 1.7, saum) end
		st.punkt(u, v, p[3] * g, f)
	end
end
-- n Runen im Kreis, Füße nach innen
local function runen(st: Stift, n: number, r: number, g: number, f: Color3, ab: number?)
	local schritt = if st.grob then 2 else 1
	for i = 0, n - 1, schritt do
		local a = i / n * ZWEI
		local x, y = ort(a, r)
		glyphe(st, i + 1 + (ab or 0), x, y, g, a - PI / 2, f)
	end
end

-- ---------- episch ----------
-- Runden der Auren von Plasmakugel bis Drachenfeuer: Ruhe → Ankündigung → Höhepunkt → Ausklang. Boden und Körper fragen dieselbe Uhr
local A3 = {}
-- Ist die Uhr seit „war“ an der Stelle ab einer Runde vorbeigekommen? Genau einmal je Runde, nie beim ersten Bild und nie nach einem Sprung der Uhr
function A3.um(war: number, t: number, takt: number, ab: number): boolean
	return t > war and t - war < 0.4 and floor((t - ab) / takt) > floor((war - ab) / takt)
end
-- Schlag vor x Sekunden: sofort da, dann verglüht er in weg Sekunden
function A3.schlag(x: number, weg: number): number
	return if x <= 0 or x >= weg then 0 else min(1, x * 20) * (1 - x / weg) ^ 1.6
end
-- losgelassene Feder: 1 vor dem Loslassen, dann schießt sie über die Null hinaus und schwingt aus (nach 1,7 s ruht sie)
function A3.feder(x: number, tempo: number, matt: number): number
	return if x <= 0 then 1 elseif x >= 1.7 then 0 else math.exp(-x * matt) * cos(x * tempo) * (1 - weich((x - 1.1) / 0.6))
end
-- Winkel, der frei läuft (da) und sich mit k = 0 … 1 auf kürzestem Weg nach ziel ziehen lässt; start = sein freier Lauf, als das Ziehen begann (fest je Runde, sonst spränge er)
function A3.hin(da: number, start: number, ziel: number, k: number): number
	return da + (start + (ziel - start + PI) % ZWEI - PI - da) * k
end
-- Plasmakugel: Die Fäden tasten übers Glas, sammeln sich an einer Stelle, schlagen durch in den Boden und schnellen zurück
A3.PLASMA, A3.DURCH = 6, 4.3
-- Sekunden seit dem Durchschlag, Anteil gesammelter Fäden (danach kurz unter 0: Rückprall), Ladung, Runde und die Richtung des Schlags
function A3.plasma(t: number): (number, number, number, number, number)
	local r = floor(t / A3.PLASMA)
	local s = t - r * A3.PLASMA
	local x = s - A3.DURCH
	return x, if x < 0 then weich((s - 2.4) / 1.5) else A3.feder(x, 2.8, 1.9), if x < 0 then weich((s - 2.4) / 1.9) else max(0, 1 - x * 9), r, r * 2.4 + 0.7
end
-- Phönixglut: gleiten, sich zusammenfalten und verglimmen, auflodern und zweimal kräftig schlagen, ausgleiten
A3.PHOENIX, A3.LODERT = 8, 5
-- Sekunden seit dem Auflodern, so weit gefaltet (1 = ganz, unter 0 = weit aufgerissen), Kraft des Flügelschlags und seine Phase
function A3.phoenix(t: number): (number, number, number, number)
	local r = floor(t / A3.PHOENIX)
	local s = t - r * A3.PHOENIX
	local x = s - A3.LODERT
	local zu = if x < 0 then weich((s - 2.7) / 1.7) else A3.feder(x, 5.2, 3)
	local kraft = 0.13 + (if x < 0 then 0.42 * max(0, 1 - s / 1.6) ^ 2 * 0.35 else 0.42 * weich(x / 0.25) * (1 - 0.65 * weich((x - 1.2) / 1.8)))
	return x, zu, kraft, (r * 4 + s / A3.PHOENIX * 2 + 2 * weich(x / 2.6)) * ZWEI
end
-- Sternenstaub: Die Planeten wandern in eine Reihe, dann fällt ein Stern genau dorthin
A3.STERN, A3.FAELLT = 9, 6
-- Sekunden seit dem Aufprall, so weit stehen die Planeten in einer Reihe (danach federn sie zurück), Runde und Richtung des Aufpralls
function A3.stern(t: number): (number, number, number, number)
	local r = floor(t / A3.STERN)
	local s = t - r * A3.STERN
	local x = s - A3.FAELLT
	return x, if x < 0 then weich((s - 3.2) / 2.4) else A3.feder(x, 3.4, 1.8), r, r * 2.1 + 0.9
end
-- Matrixregen: Der Regen wird langsamer, bleibt flackernd stehen und kracht dann reihum herunter
A3.MATRIX, A3.KRACH = 7, 4.9
-- Sekunden seit dem ersten Aufschlag, wie sehr alles stockt, und die Runde
function A3.matrix(t: number): (number, number, number)
	local r = floor(t / A3.MATRIX)
	local s = t - r * A3.MATRIX
	return s - A3.KRACH, if s < A3.KRACH then weich((s - 3.3) / 0.9) else 0, r
end
-- Runenkreis: Ein Schloss aus Licht rastet dreimal ein, dann schießt der Zauber heraus
A3.RUNE, A3.ZAUBER = 8, 5.4
A3.RAST = { 2.4, 3.3, 4.2 }
-- Sekunden seit dem Zauber, wie weit alles eingerastet ist (0 … 1) und die Runde
function A3.rune(t: number): (number, number, number)
	local r = floor(t / A3.RUNE)
	local s = t - r * A3.RUNE
	local x = s - A3.ZAUBER
	return x, if x < 0 then weich((s - 2.2) / 2.6) else max(0, 1 - x * 4), r
end
-- Geisterschar: Einer nach dem anderen taucht in den Strudel, es wird still, dann brechen alle drei heraus
A3.GEIST, A3.BUH = 9, 6.3
-- Sekunden seit dem Ausbruch, wie still und dunkel es ist (0 … 1) und die Runde
function A3.geist(t: number): (number, number, number)
	local r = floor(t / A3.GEIST)
	local s = t - r * A3.GEIST
	local x = s - A3.BUH
	return x, if x < 0 then weich((s - 3.4) / 2) else max(0, 1 - x * 5), r
end
-- Hier taucht Geist i ab und, eine Stelle weiter, wieder auf
function A3.loch(i: number, r: number): number return i / 3 * ZWEI + r * 1.1 end
-- Supernova: Die Sonne stürzt in sich zusammen, einen Augenblick ist es still, dann explodiert sie
A3.NOVA, A3.KNALL = 7, 5.5
-- Sekunden seit dem Knall, wie weit alles hineingestürzt ist (danach federt es darüber hinaus), die Stille davor (0/1) und die Runde
function A3.nova(t: number): (number, number, number, number)
	local r = floor(t / A3.NOVA)
	local s = t - r * A3.NOVA
	local x = s - A3.KNALL
	return x, if x < 0 then clamp((s - 3.5) / 1.8, 0, 1) ^ 2.2 else A3.feder(x, 5, 2.4), if x < 0 then weich((x + 0.24) / 0.12) else max(0, 1 - x * 20), r
end
-- Drachenfeuer: Die Drachen schrauben sich hoch, speien zugleich Feuer in den Boden und stürzen wieder hinab
A3.DRACHE, A3.SPEIT = 10, 6.4
-- Sekunden seit dem Feuerstoß, wie weit sie oben sind (0 … 1) und die Runde
function A3.drache(t: number): (number, number, number)
	local r = floor(t / A3.DRACHE)
	local s = t - r * A3.DRACHE
	local x = s - A3.SPEIT
	return x, if s <= 4 then 0 elseif x < 1.15 then weich((s - 4) / 2.1) else 1 - weich((x - 1.15) / 1.5), r
end
BODEN["Plasmakugel"] = function(w: Bauer): (number) -> ()
	local pink, blau = w.f[1], w.f[2]
	local VIO = C(120, 40, 220)
	-- Sockel: Beim Durchschlag läuft eine Lichtwelle hindurch, ein Ring hinterher
	local welleS: ((number, number) -> ())?, ringS: ((number, number) -> ())? = nil, nil
	local sockel = w.siegel({ breit = 7, f = pink, h = 1.4, fein = 60, rang = 1, malen = function(st: Stift)
		grund(st, C(24, 4, 52), pink, 0.72)
		welleS = st.lichtwelle(0.95, C(255, 120, 240), 0.55)
		lichtreif(st, 0.955, 0.009, pink, WEISS)
		flechtwerk(st, 0.85, 0.055, 14, 4, 0.007, pink, blau)
		st.reif(0.74, 0.01, blau)
		vieleck(st, 10, 0.5, 0.007, misch(pink, WEISS, 0.4))
		ringS = st.laufring(0.014, WEISS)
	end })
	-- zwölf Spulen in drei Gruppen: Das Licht springt von einer zur nächsten, beim Laden immer schneller
	local spulen = {}
	for z = 0, 2 do
		spulen[z + 1] = w.siegel({ breit = 7, f = pink, h = 1.7, fein = 60, rang = if z == 0 then 2 else 3, malen = function(st: Stift)
			for i = z, 11, 3 do
				local x, y = ort(i / 12 * ZWEI, 0.62)
				st.punkt(x, y, 0.075, C(30, 6, 66), 0.1, if i % 2 == 0 then pink else blau, 0.013)
				st.reif(0.034, 0.011, WEISS, 0.1, x, y)
			end
		end })
	end
	-- Entladungen aus der Mitte: Jedes Aufflackern ist eine andere Figur, weil sie im Dunkeln weiterspringt
	local faeden = {}
	for z = 1, 2 do
		faeden[z] = w.siegel({ breit = 6.6, f = pink, h = 1.7, fein = 55, rang = 1 + z, malen = function(st: Stift) entladung(st, 7, z * 31, 0.06, 0.76, 0.012, WEISS, if z == 1 then C(226, 40, 200) else VIO) end })
	end
	-- Einschlag: Brandfigur an der Stelle, wo der Blitz durch das Glas in den Boden fährt
	local ringE: ((number, number) -> ())? = nil
	local treffer = w.siegel({ breit = 4.4, f = blau, h = 2, fein = 50, rang = 2, malen = function(st: Stift)
		if st.grob then return end
		st.scheibe(0.62, { WEISS, blau, C(90, 60, 255), C(70, 20, 200) }, { 0.1, 0.35, 0.72, 1 })
		entladung(st, 5, 77, 0.05, 0.93, 0.02, WEISS, blau)
		ringE = st.laufring(0.026, WEISS)
	end })
	w.stapel(sockel, 1)
	for z, k in spulen do w.stapel(k, 1.5 + z * 0.2) end
	for z, k in faeden do w.stapel(k, 2 + z) end
	w.stapel(treffer, 5)
	w.immer(function(t)
		local x, _, laden, r, wohin = A3.plasma(t)
		local u = weich((x + 1.9) / 1.9) -- 0 … 1 beim Laden
		local schlag = A3.schlag(x, 1.1)
		w.leg(sockel, CF(0, HOEHE, 0) * W(0, t * 0.2 + (r + u) * 0.9, 0))
		w.hell(sockel, 0.86 + 0.06 * sin(t * 2.3) - 0.2 * laden + 0.75 * schlag)
		if welleS then welleS(clamp(x / 0.6, 0, 1), if x <= 0 or x > 0.6 then 1 else 0.25 + 0.75 * (x / 0.6) ^ 2) end
		if ringS then
			local y = (x - 0.1) / 0.7
			ringS(0.1 + 0.84 * (1 - (1 - clamp(y, 0, 1)) ^ 2), if y <= 0 or y >= 1 then 1 else 0.1 + 0.9 * y * y)
		end
		for z, k in spulen do
			w.leg(k, CF(0, HOEHE + 0.02, 0) * W(0, t * 0.2 + (r + u) * 0.9, 0))
			w.hell(k, 0.5 + 0.7 * max(0, cos(t * ZWEI / 2 + (r + u * u) * ZWEI * 4 - z * ZWEI / 3)) ^ 2 + 0.5 * laden + 0.8 * schlag)
		end
		for z, k in faeden do
			local takt = t * (0.8 + 0.13 * z) + z * 0.5 + (r + u * u) * 5
			local n = floor(takt)
			if x > 0 and x < 0.9 then
				w.leg(k, CF(0, HOEHE + 0.05, 0) * W(0, r * 2 + z * 0.4, 0))
				w.hell(k, 1.7 * nachglut(x - 0.05 * z) + 0.9 * schlag)
			else
				w.leg(k, CF(0, HOEHE + 0.05, 0) * W(0, zuf(n, z) * ZWEI, 0))
				w.hell(k, (0.95 + 0.4 * laden) * sin(PI * (takt - n)) ^ 1.5)
			end
		end
		w.leg(treffer, CF(cos(wohin) * 2.5, HOEHE + 0.08, sin(wohin) * 2.5) * W(0, r * 1.7, 0))
		w.hell(treffer, if x <= 0 then 0 else 1.8 * nachglut(x) + 1.3 * max(0, 1 - x / 1.4))
		if ringE then ringE(0.08 + 0.86 * (1 - (1 - clamp(x / 0.5, 0, 1)) ^ 2), if x <= 0 or x >= 0.5 then 1 else 1.6 * x) end
	end)
	return lagen(w, {}, 7, pink)
end
BODEN["Phönixglut"] = function(w: Bauer): (number) -> ()
	local orange, gelb, rot = w.f[1], w.f[2], w.f[3]
	-- Federn in drei Kränzen, jede mit heller und dunkler Fahne, die äußeren mit Auge. Jeder Kranz ist eine eigene Lage: Das Nest schließt sich und fächert wieder auf
	local KRANZ: { { any } } = { { 20, 0.34, 0.965, 0.058, C(236, 74, 12), C(150, 16, 6) }, { 20, 0.32, 0.8, 0.052, C(255, 150, 36), C(214, 58, 8) }, { 16, 0.26, 0.6, 0.05, C(255, 232, 150), C(250, 150, 34) } }
	local function federn(st: Stift, lage: number)
		local l = KRANZ[lage]
		local n = if st.grob then l[1] // 2 else l[1]
		for i = 0, n - 1 do
			local a = (i + (lage % 2) * 0.5) / n * ZWEI
			local x0, y0 = ort(a, l[2])
			local x1, y1 = ort(a + 0.13, l[3])
			lanze(st, x0, y0, x1, y1, l[4] * (if st.grob then 1.7 else 1), l[5], l[6])
			st.linie(x0, y0, x0 + (x1 - x0) * 0.94, y0 + (y1 - y0) * 0.94, 0.006, C(255, 236, 180))
			if lage == 1 and not st.grob then
				local ax, ay = ort(a + 0.106, 0.87)
				st.punkt(ax, ay, 0.03, C(255, 214, 110))
				st.punkt(ax, ay, 0.019, C(190, 20, 8))
			end
		end
	end
	local einzeln = w.stufe >= 2
	local glutS: ((number, number) -> ())?, ringS: ((number, number) -> ())? = nil, nil
	local grundK = w.siegel({ breit = 7.2, f = orange, h = 1.3, fein = 50, rang = 1, malen = function(st: Stift)
		st.scheibe(1, { C(255, 190, 90), C(190, 60, 10), C(50, 6, 4), C(34, 4, 3), C(90, 10, 6), rot }, { 0.08, 0.08, 0.08, 0.1, 0.3, 1 })
		if not einzeln then for lage = 1, 3 do federn(st, lage) end end
		glutS = st.lichtwelle(0.97, C(255, 150, 50), 0.6)
	end })
	local kraenze = {}
	for lage = 1, if einzeln then 3 else 0 do
		kraenze[lage] = w.siegel({ breit = 7.2, f = orange, h = 1.3, fein = 60, rang = 2, malen = function(st: Stift) federn(st, lage) end })
	end
	local herz = w.siegel({ breit = 7.2, f = orange, h = 1.5, fein = 50, rang = 2, malen = function(st: Stift)
		lichtreif(st, 0.29, 0.012, orange, C(255, 240, 190))
		sternzug(st, 12, 5, 0.27, 0.008, gelb)
		ringS = st.laufring(0.02, C(255, 236, 170))
	end })
	w.stapel(grundK, 1)
	for lage, k in kraenze do w.stapel(k, 1 + lage * 0.6) end
	w.stapel(herz, 4)
	w.immer(function(t)
		local x, zu = A3.phoenix(t)
		local tot = clamp(zu, 0, 1) -- verglimmt
		-- im Nest pocht die Glut immer schneller, kurz bevor es auflodert
		local pocht = if x < 0 then tot * max(0, sin(x * x * -5 + 1)) ^ 4 else 0
		w.leg(grundK, CF(0, HOEHE, 0) * W(0, t * 0.12, 0))
		w.hell(grundK, 0.9 + 0.07 * sin(t * 2.1) - 0.35 * tot + 0.3 * pocht + 0.8 * A3.schlag(x, 1.6))
		if glutS then
			local u = x / 0.9
			glutS(clamp(1 - (1 - u) ^ 2, 0, 1), if u <= 0 or u >= 1 then 1 else 0.1 + 0.9 * u * u)
		end
		for lage, k in kraenze do
			local innen = 3 - lage -- der innerste entzündet sich zuerst und verlischt zuletzt
			local aus = clamp(tot * 1.7 - (lage - 1) * 0.35, 0, 1)
			w.leg(k, CF(0, HOEHE + 0.02 * lage, 0) * W(0, t * (0.2 - 0.1 * lage) + zu * (if lage == 2 then -0.5 else 0.42) + 0.03 * sin(t * 1.3 + lage * 2), 0))
			w.hell(k, 0.95 + 0.1 * sin(t * 2.4 - innen * 1.1) - 0.52 * aus + 0.5 * pocht + 1.1 * A3.schlag(x - 0.09 * innen, 1.5))
		end
		w.leg(herz, CF(0, HOEHE + 0.1, 0) * W(0, t * -0.3 - 1.6 * zu, 0))
		w.hell(herz, 0.95 + 0.12 * sin(t * 2.4) + 0.7 * pocht + A3.schlag(x, 1.8))
		if ringS then
			local u = (x - 0.08) / 0.7
			ringS(0.3 + 0.66 * (1 - (1 - clamp(u, 0, 1)) ^ 2), if u <= 0 or u >= 1 then 1 else u * u)
		end
	end)
	return lagen(w, {}, 7.2, orange)
end
BODEN["Sternenstaub"] = function(w: Bauer): (number) -> ()
	local gold, vio = w.f[1], w.f[2]
	local welleS: ((number, number) -> ())?, ringS: ((number, number) -> ())? = nil, nil
	local karte = w.siegel({ breit = 7.6, f = gold, h = 1.4, fein = 60, rang = 1, malen = function(st: Stift)
		grund(st, C(12, 8, 44), vio, 0.82)
		welleS = st.lichtwelle(0.95, vio, 0.5)
		lichtreif(st, 0.955, 0.008, vio, WEISS)
		striche(st, 72, 0.9, 0.925, 0.006, vio, 6, 0.875)
		st.reif(0.86, 0.006, vio, 0.2)
		-- Sternbilder
		for b = 0, 4 do
			local zug: { { number } } = {}
			for i = 0, 3 do
				local x, y = ort((b + 0.1 + i * 0.24) / 5 * ZWEI, 0.78 + 0.07 * sin(i * 2.3 + b))
				table.insert(zug, { x, y })
				st.punkt(x, y, 0.014, WEISS)
			end
			st.weg(zug, 0.005, gold)
		end
		for i = 1, if st.grob then 6 else 46 do
			local x, y = ort(zuf(i, 21) * ZWEI, 0.14 + 0.68 * zuf(i, 22))
			st.punkt(x, y, 0.004 + 0.007 * zuf(i, 23), if i % 3 == 0 then gold else WEISS, 0.15)
		end
		-- Stern in der Mitte: lange und kurze Strahlen
		for i = 0, 7 do zacke(st, i / 8 * ZWEI, 0.03, if i % 2 == 0 then 0.3 else 0.18, 0.045, C(255, 246, 206), C(240, 176, 60)) end
		ringS = st.laufring(0.012, WEISS)
	end })
	-- jede Bahn für sich: innen eilen die Planeten, außen kriechen sie; jeder zieht einen Lichtschweif hinter sich her
	local BAHN = { 0.36, 0.52, 0.7 }
	local bahnen = {}
	for i, r in BAHN do
		bahnen[i] = w.siegel({ breit = 7.6, f = gold, h = 1.5, fein = 60, rang = if i <= 2 then 2 else 3, gerade = true, malen = function(st: Stift)
			st.reif(r, 0.006, misch(vio, WEISS, 0.3), 0.15)
			st.bogen(r, 0.014, WEISS, if i % 2 == 0 then vio else gold, 0.3, 0)
			for j = 0, i do
				local x, y = ort(j / (i + 1) * ZWEI, r)
				local g = if j == 0 then 0.058 else 0.026 + 0.018 * zuf(i * 3 + j, 8)
				st.scheibe(g, { WEISS, if (i + j) % 2 == 1 then gold else vio, if (i + j) % 2 == 1 then C(190, 110, 30) else C(70, 40, 170) }, { 0, 0, 0 }, x, y)
				st.reif(g * 1.5, 0.006, gold, 0.3, x, y)
			end
		end })
	end
	-- wo der Stern aufprallt, bleibt für einen Augenblick ein strahlender Stern liegen
	local ringE: ((number, number) -> ())? = nil
	local treffer = w.siegel({ breit = 4.6, f = gold, h = 2.2, fein = 50, rang = 2, malen = function(st: Stift)
		if st.grob then return end
		st.scheibe(0.6, { WEISS, gold, vio, vio }, { 0, 0.3, 0.75, 1 })
		funkelstern(st, 0, 0, 0.8, WEISS, gold)
		for i = 0, 9 do
			local a = (i + 0.4 * zuf(i, 61)) / 10 * ZWEI
			local x0, y0 = ort(a, 0.34 + 0.1 * zuf(i, 62))
			local x1, y1 = ort(a, 0.6 + 0.34 * zuf(i, 63))
			st.linie(x0, y0, x1, y1, 0.014, if i % 2 == 0 then WEISS else gold)
		end
		ringE = st.laufring(0.022, C(255, 246, 206))
	end })
	w.stapel(karte, 1)
	for i, k in bahnen do w.stapel(k, 1 + i * 0.6) end
	w.stapel(treffer, 4)
	w.immer(function(t)
		local x, reihe, r, wohin = A3.stern(t)
		local schlag = A3.schlag(x, 1.5)
		w.leg(karte, CF(0, HOEHE, 0) * W(0, t * 0.1, 0))
		w.hell(karte, 0.9 + 0.06 * sin(t * 2.1) - 0.25 * max(0, reihe) * (if x < 0 then 1 else 0) + 0.7 * schlag)
		if welleS then
			local u = (x - 0.05) / 0.9
			welleS(clamp(1 - (1 - u) ^ 2, 0, 1), if u <= 0 or u >= 1 then 1 else 0.15 + 0.85 * u * u)
		end
		if ringS then
			local u = (x - 0.3) / 0.9
			ringS(0.06 + 0.88 * (1 - (1 - clamp(u, 0, 1)) ^ 2), if u <= 0 or u >= 1 then 1 else 0.1 + 0.9 * u * u)
		end
		for i, k in bahnen do
			local tempo = 1.15 / (0.5 + i * 0.5) ^ 1.5
			local function frei(z: number): number return z * tempo + 0.45 * sin(z * tempo) + i * 1.9 end -- in der Nähe schneller, fern langsamer
			w.leg(k, CF(0, HOEHE + 0.02 * i, 0) * W(0, A3.hin(frei(t), frei(r * A3.STERN + 3.2), -wohin, reihe), 0))
			-- stehen sie in einer Reihe, glühen sie auf, einer nach dem anderen
			w.hell(k, 0.85 + 0.08 * sin(t * 1.8 + i * 1.7) + (if x < 0 then 0.75 * weich((x + 1.9 - i * 0.3) / 0.4) else 1.1 * A3.schlag(x - 0.12 * (3 - i), 1.4)))
		end
		w.leg(treffer, CF(cos(wohin) * 2.5, HOEHE + 0.1, sin(wohin) * 2.5) * W(0, r * 0.7 + 0.25 * weich(x), 0))
		w.hell(treffer, if x <= 0 then 0 else 1.6 * max(0, 1 - x / 1.7) ^ 1.2)
		if ringE then ringE(0.08 + 0.86 * (1 - (1 - clamp(x / 0.6, 0, 1)) ^ 2), if x <= 0 or x >= 0.6 then 1 else 1.5 * x) end
	end)
	return lagen(w, {}, 7.6, vio)
end
BODEN["Matrixregen"] = function(w: Bauer): (number) -> ()
	local hell, tief = w.f[1], w.f[2]
	-- Leiterplatte: Bahnen laufen vom Chip in der Mitte nach außen und enden in Kontakten
	local function bahn(i: number, n: number): { { number } }
		local a = i / n * ZWEI
		local r1, r2 = 0.42 + 0.16 * zuf(i, 1), 0.66 + 0.18 * zuf(i, 2)
		local b = a + (if zuf(i, 3) > 0.5 then 1 else -1) * 0.12
		local l: { { number } } = {}
		for _, p in { { a, 0.3 }, { a, r1 }, { b, r1 + 0.1 }, { b, r2 + 0.04 } } do
			local x, y = ort(p[1], p[2])
			table.insert(l, { x, y })
		end
		return l
	end
	local welleS: ((number, number) -> ())?, ringS: ((number, number) -> ())? = nil, nil
	local platine = w.siegel({ breit = 7.2, f = hell, h = 1.35, fein = 60, rang = 1, malen = function(st: Stift)
		grund(st, C(2, 22, 10), hell, 0.8)
		welleS = st.lichtwelle(0.95, hell, 0.45)
		lichtreif(st, 0.955, 0.009, hell, C(214, 255, 224))
		local n = if st.grob then 12 else 28
		for i = 0, n - 1 do
			local l = bahn(i, n)
			st.weg(l, 0.011, if i % 3 == 0 then hell else misch(tief, hell, 0.45))
			st.reif(0.02, 0.009, C(200, 255, 214), 0, l[4][1], l[4][2])
		end
		-- Chip
		for k, r in { 0.3, 0.25 } do vieleck(st, 4, r * 1.2, 0.014 / k, if k == 1 then hell else C(200, 255, 214), PI / 4) end
		for i, z in { "0", "1", "1", "0" } do st.text(z, if i % 2 == 0 then 0.08 else -0.08, if i <= 2 then 0.08 else -0.08, 0.15, 0, C(214, 255, 224)) end
		-- Zahlenkranz
		local m = if st.grob then 12 else 40
		for i = 0, m - 1 do
			local a = i / m * ZWEI
			local x, y = ort(a, 0.9)
			st.text(if zuf(i, 9) > 0.5 then "1" else "0", x, y, 0.066, 90 - math.deg(a), if i % 4 == 0 then C(214, 255, 224) else hell)
		end
		ringS = st.laufring(0.014, C(214, 255, 224))
	end })
	-- Daten laufen auf den Bahnen: erst das Stück am Chip, dann der Knick, dann der Weg zum Kontakt
	local daten = {}
	for z = 1, 3 do
		daten[z] = w.siegel({ breit = 7.2, f = hell, h = 1.9, fein = 50, rang = if z == 1 then 2 else 3, malen = function(st: Stift)
			for i = 0, 27, 2 do
				local l = bahn(i, 28)
				st.linie(l[z][1], l[z][2], l[z + 1][1], l[z + 1][2], 0.022, C(220, 255, 230))
			end
		end })
	end
	w.stapel(platine, 1)
	for z, k in daten do w.stapel(k, 1 + z * 0.5) end
	w.immer(function(t)
		local x, stockt, r = A3.matrix(t)
		local s = x + A3.KRACH
		local schlag = A3.schlag(x - 0.05, 1.3)
		-- die Platte rastet weiter wie ein Schrittmotor; der Aufschlag reißt sie herum
		local rast = r * 7
		for i, ab in { 0.3, 1.3, 2.3, 4.9, 6.2 } do
			if s > ab then rast += (1 - A3.feder(s - ab, 17, 8)) * (if i == 4 then 3 else 1) end
		end
		local dreh = rast * PI / 14
		w.leg(platine, CF(0, HOEHE, 0) * W(0, dreh, 0))
		w.hell(platine, (0.92 + 0.06 * sin(t * 2.3)) * (1 - stockt * 0.55 * zuf(floor(t * 16), 5)) + 0.85 * schlag)
		if welleS then
			local u = (x - 0.05) / 0.75
			welleS(clamp(1 - (1 - u) ^ 2, 0, 1), if u <= 0 or u >= 1 then 1 else 0.1 + 0.9 * u * u)
		end
		if ringS then
			local u = (x - 0.28) / 0.8
			ringS(0.2 + 0.74 * (1 - (1 - clamp(u, 0, 1)) ^ 2), if u <= 0 or u >= 1 then 1 else u * u)
		end
		for z, k in daten do
			w.leg(k, CF(0, HOEHE + 0.04, 0) * W(0, dreh, 0))
			-- in Ruhe ein Impuls nach außen; wenn es stockt, saugt der Chip hektisch alles ein; nach dem Aufschlag jagen drei Impulse hinaus
			local ruhe = max(0, cos((t * 0.75 - z * 0.14) * ZWEI)) ^ 5
			local sog = max(0, cos((t * 3.2 + z * 0.3) * ZWEI)) ^ 2
			local jagt = if x > 0 and x < 1.3 then max(0, cos((x * 2.4 - z * 0.16) * ZWEI)) ^ 2 * (1 - x / 1.3) * 1.8 else 0
			w.hell(k, 1.05 * ruhe * (1 - stockt) + 1.2 * sog * stockt + jagt)
		end
	end)
	return lagen(w, {}, 7.2, hell)
end
BODEN["Runenkreis"] = function(w: Bauer): (number) -> ()
	local f = w.f[1]
	local hell = misch(f, WEISS, 0.5)
	local NACHT = C(24, 6, 58)
	local einzeln = w.stufe >= 2
	local welleS: ((number, number) -> ())?, ringS: ((number, number) -> ())? = nil, nil
	local aussen = w.siegel({ breit = 8, f = f, h = 1.5, fein = 60, rang = 1, malen = function(st: Stift)
		grund(st, NACHT, f, 0.76)
		welleS = st.lichtwelle(0.95, f, 0.5)
		lichtreif(st, 0.955, 0.012, f, WEISS)
		flechtwerk(st, 0.895, 0.03, 30, 3, 0.006, f, hell)
		lichtreif(st, 0.84, 0.007, f, hell)
		if not einzeln then runen(st, 24, 0.758, 0.052, hell) end
		lichtreif(st, 0.675, 0.007, f, hell)
		ringS = st.laufring(0.016, WEISS)
	end })
	-- 24 Zeichen in drei Gruppen: Jede Gruppe rastet für sich ein und bleibt dann hell
	local gruppen = {}
	for z = 0, if einzeln then 2 else -1 do
		gruppen[z + 1] = w.siegel({ breit = 8, f = f, h = 1.6, fein = 60, rang = if z == 0 then 2 else 3, malen = function(st: Stift)
			for i = z, 23, if st.grob then 6 else 3 do
				local a = i / 24 * ZWEI
				local x, y = ort(a, 0.758)
				glyphe(st, i + 1, x, y, 0.056, a - PI / 2, hell)
			end
		end })
	end
	local stern = w.siegel({ breit = 5.4, f = f, h = 1.5, fein = 70, rang = 2, malen = function(st: Stift)
		sternzug(st, 7, 3, 0.95, 0.026, C(92, 34, 190))
		sternzug(st, 7, 3, 0.95, 0.01, hell)
		sternzug(st, 7, 2, 0.95, 0.008, f)
		for i = 0, 6 do
			local x, y = ort(i / 7 * ZWEI, 0.95)
			st.punkt(x, y, 0.07, NACHT)
			st.reif(0.07, 0.014, hell, 0, x, y)
			st.punkt(x, y, 0.026, WEISS)
		end
		lichtreif(st, 0.42, 0.01, f, hell)
	end })
	local kern = w.siegel({ breit = 2.6, f = hell, h = 1.5, fein = 80, rang = 2, malen = function(st: Stift)
		for i = 0, 5 do -- Blume aus sechs Kreisen
			local x, y = ort(i / 6 * ZWEI, 0.42)
			st.reif(0.42, 0.016, hell, 0.1, x, y)
		end
		st.reif(0.42, 0.016, WEISS)
		st.reif(0.86, 0.02, f)
	end })
	local lauf = w.siegel({ breit = 8, f = f, h = 1.7, rang = 3, malen = function(st: Stift)
		for i = 0, 2 do st.bogen(0.955, 0.024, WEISS, f, 0.18, i * 120) end
		for i = 0, 1 do st.bogen(0.675, 0.014, WEISS, f, 0.2, i * 180) end
	end })
	w.stapel(aussen, 1)
	for z, k in gruppen do w.stapel(k, 1 + z * 0.3) end
	w.stapel(stern, 2.5)
	w.stapel(kern, 3)
	w.stapel(lauf, 3.5)
	local puls = lagen(w, {}, 8, f)
	local fest = { 0, 0, 0 } -- so weit sind die drei Ringe des Schlosses eingerastet
	w.immer(function(t)
		local x, zu, r = A3.rune(t)
		local s = x + A3.ZAUBER
		local schlag = A3.schlag(x, 1.7)
		if x > 0 and x < 0.2 then puls(1) end
		-- dreimal rastet das Schloss ein: ein Ruck hierhin, ein Ruck dorthin, mit kurzem Nachfedern
		local ruck, eben = 0, 0
		for i, ab in A3.RAST do
			local seite: number = if i == 2 then -1 else 1
			fest[i] = if s > ab then 1 - A3.feder(s - ab, 15, 7) else 0
			ruck += seite * fest[i]
			eben = max(eben, A3.schlag(s - ab, 0.7))
		end
		local wirbel = 1 - (1 - clamp(x / 2.4, 0, 1)) ^ 2.4 -- nach dem Zauber läuft alles schnell weiter und kommt zur Ruhe
		w.leg(aussen, CF(0, HOEHE, 0) * W(0, t * 0.08 + (r + wirbel) * 1.2, 0))
		w.hell(aussen, 0.88 + 0.06 * sin(t * 2.1) + 0.22 * eben + 0.7 * schlag)
		if welleS then
			local u = x / 0.8
			welleS(clamp(1 - (1 - u) ^ 2, 0, 1), if u <= 0 or u >= 1 then 1 else 0.15 + 0.85 * u * u)
		end
		if ringS then
			local u = (x - 0.15) / 0.8
			ringS(0.12 + 0.82 * (1 - (1 - clamp(u, 0, 1)) ^ 2), if u <= 0 or u >= 1 then 1 else u * u)
		end
		for z, k in gruppen do
			local q = s - A3.RAST[z]
			w.leg(k, CF(0, HOEHE + 0.02 * z, 0) * W(0, t * 0.08 + (r + wirbel) * 1.2 + ZWEI / 8 * (r + fest[z]), 0))
			w.hell(k, if q > 0 and x < 0 then 1.1 + 0.5 * A3.schlag(q, 0.5) + 0.25 * zu * sin(t * 19 + z) else 0.62 + 0.2 * sin(t * 1.7 + z * 2) + 1.2 * schlag)
		end
		w.leg(stern, CF(0, HOEHE + 0.07, 0) * W(0, -t * 0.12 - ruck * ZWEI / 14 - r * ZWEI / 14 - (r + wirbel) * 2.6, 0))
		w.hell(stern, 0.88 + 0.07 * sin(t * 2.1 + 2) + 0.4 * eben + 0.25 * zu * sin(t * 19) + 0.8 * schlag)
		w.leg(kern, CF(0, HOEHE + 0.1, 0) * W(0, t * 0.5 + ruck * 0.6 + r * 0.6 + (r + wirbel) * 4, 0))
		w.hell(kern, 0.9 + 0.1 * sin(t * 2.6) + 0.5 * zu + 0.8 * schlag)
		w.leg(lauf, CF(0, HOEHE + 0.12, 0) * W(0, t * 0.7 + (r + (if x < 0 then 0.45 * zu ^ 2 else 0.45 + 0.55 * wirbel)) * ZWEI, 0))
		w.hell(lauf, 0.8 + 0.4 * zu + 0.7 * schlag)
	end)
	return puls
end
BODEN["Geisterschar"] = function(w: Bauer): (number) -> ()
	local tuerkis, hell = w.f[1], w.f[2]
	local tief = C(20, 120, 130)
	local einzeln = w.stufe >= 2
	local welleS: ((number, number) -> ())?, ringS: ((number, number) -> ())? = nil, nil
	-- sechs kleine Gespenster zwischen den Schwaden; allein in ihrer Lage können sie blinzeln
	local function gespenster(st: Stift)
		for i = 0, 5 do
			local a = i / 6 * ZWEI + 0.98
			local x, y = ort(a, 0.72)
			if not st.grob then st.schein(0.17, tuerkis, 0.45, x, y) end
			st.punkt(x, y, 0.078, hell, 0.05)
			for d = -1, 1, 2 do
				local ex, ey = ort(a + d * 0.04, 0.738)
				st.punkt(ex, ey, 0.019, C(4, 40, 48))
			end
		end
	end
	-- Geistermühle: Schwaden drehen sich ineinander
	local kreisel = w.siegel({ breit = 7.2, f = tuerkis, h = 1.3, fein = 60, rang = 1, malen = function(st: Stift)
		grund(st, C(2, 28, 36), tuerkis, 0.76)
		welleS = st.lichtwelle(0.95, tuerkis, 0.5)
		lichtreif(st, 0.955, 0.008, tuerkis, hell)
		for i = 0, 5 do
			local a = i / 6 * ZWEI
			for j = 0, 2 do
				spirale(st, a + j * 0.13, 0.24, 0.88 - j * 0.09, 1.9, 0.034 - j * 0.012, ({ tief, tuerkis, hell })[j + 1])
			end
		end
		if not einzeln then gespenster(st) end
		st.scheibe(0.22, { WEISS, tuerkis, tief }, { 0, 0.1, 0.4 })
		perlen(st, if st.grob then 24 else 20, 0.9, 0.012, tuerkis, hell)
		ringS = st.laufring(0.014, hell)
	end })
	local augen = if einzeln then w.siegel({ breit = 7.2, f = hell, h = 1.4, fein = 60, rang = 2, malen = gespenster }) else nil
	w.stapel(kreisel, 1)
	w.stapel(augen, 2)
	local puls = lagen(w, {}, 7.2, tuerkis)
	w.immer(function(t)
		local x, still, r = A3.geist(t)
		local s = x + A3.BUH
		local schlag = A3.schlag(x, 1.5)
		if x > 0 and x < 0.15 then puls(0.9) end
		-- der Strudel zieht an, bis er rast; der Ausbruch bremst ihn mit einem Ruck
		local sog = r + (if x < 0 then 0.8 * clamp((s - 2.6) / 3.7, 0, 1) ^ 2 else 0.8 + 0.2 * (1 - A3.feder(x, 6, 3)))
		local dreh = -t * 0.3 - sog * ZWEI
		w.leg(kreisel, CF(0, HOEHE, 0) * W(0, dreh, 0))
		w.hell(kreisel, 0.92 + 0.13 * sin(t * 2.1) - 0.5 * still + 0.9 * schlag)
		if welleS then
			local u = x / 0.85
			welleS(clamp(1 - (1 - u) ^ 2, 0, 1), if u <= 0 or u >= 1 then 1 else 0.1 + 0.9 * u * u)
		end
		if ringS then
			-- bei jedem Abtauchen schluckt der Strudel einen Ring nach innen, beim Ausbruch läuft er hinaus
			local v = if x < 0 then (s - 4.05) % 0.55 / 0.5 else x / 0.7
			local an = if x < 0 then s > 4.05 and s < 5.65 and v < 1 else v < 1
			ringS(if x < 0 then 0.9 - 0.66 * v * v else 0.22 + 0.72 * (1 - (1 - min(v, 1)) ^ 2), if not an then 1 elseif x < 0 then 0.75 - 0.6 * v else v * v)
		end
		w.leg(augen, CF(0, HOEHE + 0.05, 0) * W(0, dreh * 0.5 + 0.12 * sin(t * 1.1), 0))
		-- in Ruhe blinzeln sie ab und zu; wenn es still wird, starren sie dich hell an
		local blinzelt = if (t * 0.62) % 1 < 0.06 or (t * 0.45 + 0.3) % 1 < 0.05 then 0 else 1
		w.hell(augen, (0.8 + 0.1 * sin(t * 1.7) + 0.65 * still + 0.6 * schlag) * (if still > 0.6 then (if x > -0.55 and x < -0.42 then 0 else 1) else blinzelt))
	end)
	return puls
end

-- ---------- legendär ----------
BODEN["Supernova"] = function(w: Bauer): (number) -> ()
	local gold, rot, hell = w.f[1], w.f[2], w.f[3]
	local ORANGE = C(255, 130, 30)
	local einzeln = w.stufe >= 2
	local function planeten(st: Stift)
		st.reif(0.9, 0.006, gold, 0.15)
		if einzeln then for i = 0, 2 do st.bogen(0.9, 0.018, WEISS, gold, 0.22, i * 120) end end
		for i = 0, 7 do
			local x, y = ort((i + 0.5) / 8 * ZWEI, 0.9)
			local g = 0.036 + 0.03 * zuf(i, 71)
			st.scheibe(g, { hell, gold, rot }, { 0, 0, 0 }, x, y)
			st.reif(g * 1.4, 0.006, hell, 0.2, x, y)
		end
	end
	-- lange Strahlen (jeder vierte) und mittlere, jeder mit Licht- und Schattenseite
	local function strahlen(st: Stift)
		for i = 0, 31 do
			local r1 = if i % 4 == 0 then 0.97 elseif i % 2 == 0 then 0.84 else 0.7
			if st.grob and i % 2 == 1 then continue end
			zacke(st, i / 32 * ZWEI, 0.46, r1, if i % 4 == 0 then 0.06 else 0.04, if i % 4 == 0 then hell else gold, if i % 4 == 0 then ORANGE else C(206, 60, 10))
		end
	end
	local setzen: { (number, number) -> () } = {}
	local sonne = w.siegel({ breit = 8, f = gold, h = 1.35, fein = 60, rang = 1, malen = function(st: Stift)
		st.scheibe(1, { C(255, 240, 180), C(255, 170, 50), C(190, 50, 10), C(60, 10, 8), C(40, 6, 10), rot }, { 0.05, 0.08, 0.14, 0.2, 0.3, 1 })
		if not einzeln then
			strahlen(st)
			planeten(st)
		end
		setzen[1] = st.lichtwelle(0.97, C(255, 176, 70), 0.6)
		setzen[2] = st.lichtwelle(0.97, C(255, 110, 40), 0.35)
		lichtreif(st, 0.455, 0.012, ORANGE, hell)
		flechtwerk(st, 0.38, 0.05, 14, 4, 0.008, ORANGE, hell)
		lichtreif(st, 0.3, 0.007, gold, hell)
		setzen[3] = st.laufring(0.024, WEISS)
	end })
	local lang = if einzeln then w.siegel({ breit = 8, f = gold, h = 1.35, fein = 60, rang = 2, malen = strahlen }) else nil
	local bahn = if einzeln then w.siegel({ breit = 8, f = gold, h = 1.5, fein = 60, rang = 2, malen = planeten }) else nil
	local kranz = w.siegel({ breit = 8, f = gold, h = 1.5, rang = 3, malen = function(st: Stift)
		for i = 0, 15 do zacke(st, (i + 0.5) / 16 * ZWEI, 0.5, 0.76, 0.02, WEISS, hell, 0, 0.1) end
	end })
	w.stapel(sonne, 1)
	w.stapel(lang, 2)
	w.stapel(kranz, 2.5)
	w.stapel(bahn, 3)
	local puls = lagen(w, {}, 8, gold)
	w.immer(function(t)
		local x, zug, still, r = A3.nova(t)
		local s = x + A3.KNALL
		local rein = clamp(zug, 0, 1)
		local knall = A3.schlag(x, 2.2)
		if x > 0 and x < 0.2 then puls(1) end
		local wild = 0.012 * rein * sin(t * 57)
		w.leg(sonne, CF(0, HOEHE, 0) * W(0, t * 0.12, 0))
		-- der Kern pocht, glüht beim Einsturz auf und ist kurz vor dem Knall fast aus
		w.hell(sonne, (0.92 + 0.09 * sin(t * 2.1) + 0.35 * rein) * (1 - 0.62 * still) + 0.95 * knall)
		-- die Strahlen drehen beim Einsturz gegeneinander und verlöschen, der Knall schleudert sie wieder auf
		w.leg(lang, CF(0, HOEHE + 0.03, 0) * W(0, t * 0.16 + zug * 0.75 + wild, 0))
		w.hell(lang, 0.94 + 0.08 * sin(t * 1.8 + 1) - 0.62 * rein + 1.1 * knall)
		w.leg(kranz, CF(0, HOEHE + 0.05, 0) * W(0, t * -0.3 - zug * 0.95 - wild, 0))
		w.hell(kranz, 0.9 + 0.12 * sin(t * 2.6) - 0.75 * rein + 1.1 * A3.schlag(x - 0.08, 1.8))
		-- Planeten: Je enger es wird, desto schneller rasen sie; nach dem Knall laufen sie langsam aus
		local lauf = r + (if x < 0 then 0.6 * clamp((s - 2.6) / 2.9, 0, 1) ^ 2.4 else 0.6 + 0.4 * (1 - (1 - x / 1.5) ^ 2.2))
		w.leg(bahn, CF(0, HOEHE + 0.07, 0) * W(0, t * 0.3 + 0.2 * sin(t * 0.9) + lauf * ZWEI, 0))
		w.hell(bahn, 0.92 + 0.1 * sin(t * 2.3) + 0.3 * rein * (1 - still) - 0.55 * still + 0.9 * knall)
		for i, setz in setzen do
			local u = (x - (if i == 2 then 0.32 elseif i == 3 then 0.03 else 0)) / (if i == 3 then 0.6 else 0.95)
			setz(0.1 + 0.86 * (1 - (1 - clamp(u, 0, 1)) ^ 2.2), if u <= 0 or u >= 1 then 1 else 0.05 + 0.95 * u * u)
		end
	end)
	return puls
end
BODEN["Drachenfeuer"] = function(w: Bauer): (number) -> ()
	local rot, gold = w.f[1], w.f[2]
	local hell = C(255, 240, 190)
	local einzeln = w.stufe >= 2
	-- Drachenschuppen: drei Kränze, die einander überdecken. Jeder Kranz ist eine eigene Lage und hebt sich wie bei einem atmenden Leib
	local function kranz(st: Stift, lage: number)
		local n, r0, r1 = if st.grob then 12 else 24, 0.93 - lage * 0.1, 0.73 - lage * 0.1
		for i = 0, n - 1 do
			local a = (i + (lage % 2) * 0.5) / n * ZWEI
			local x0, y0 = ort(a, r1)
			local x1, y1 = ort(a, r0)
			st.blatt(x0, y0, x1, y1, C(255, 170, 50), if lage == 1 then C(150, 16, 6) else C(196, 28, 8), 0, C(255, 206, 110))
		end
	end
	local setzen: { (number, number) -> () } = {}
	local grundK = w.siegel({ breit = 7.8, f = rot, h = 1.35, fein = 50, rang = 1, malen = function(st: Stift)
		grund(st, C(44, 4, 2), rot, 0.8)
		if not einzeln then
			for lage = 0, 2 do kranz(st, lage) end
			st.punkt(0, 0, 0.56, C(36, 4, 2))
			lichtreif(st, 0.555, 0.01, rot, gold)
		end
		setzen[1] = st.lichtwelle(0.98, C(255, 150, 50), 0.6)
		lichtreif(st, 0.955, 0.01, rot, gold)
	end })
	local schuppen = {}
	for lage = 0, if einzeln then 2 else -1 do
		schuppen[lage + 1] = w.siegel({ breit = 7.8, f = rot, h = 1.35, fein = 60, rang = 2, malen = function(st: Stift) kranz(st, lage) end })
	end
	local mitte = w.siegel({ breit = 4.36, f = gold, h = 1.4, fein = 70, rang = 2, malen = function(st: Stift)
		st.punkt(0, 0, 1, C(36, 4, 2), 0, gold, 0.02)
		setzen[2] = st.lichtwelle(0.98, C(255, 120, 30), 0.7)
		lichtreif(st, 0.91, 0.01, rot, gold)
		-- mäandernde Linie, wie auf alten Vasen
		local l: { { number } } = {}
		local n = 20
		for i = 0, n - 1 do
			for j, r in { 0.74, 0.86, 0.86, 0.74 } do
				local x, y = ort((i + (j - 1) * 0.25) / n * ZWEI, r)
				table.insert(l, { x, y })
			end
		end
		st.weg(l, 0.014, gold, true)
		st.reif(0.68, 0.009, rot)
		for i, z in { "龍", "炎", "龍", "炎" } do
			local a = i / 4 * ZWEI
			local x, y = ort(a, 0.46)
			st.text(z, x, y, 0.4, 90 - math.deg(a), hell)
			steinchen(st, a + PI / 4, 0.49, 0.1, hell, gold, rot)
		end
		sternzug(st, 8, 3, 0.24, 0.014, gold)
		setzen[3] = st.laufring(0.03, hell)
	end })
	w.stapel(grundK, 1)
	for lage, k in schuppen do w.stapel(k, 1 + lage * 0.5) end
	w.stapel(mitte, 4)
	local puls = lagen(w, {}, 7.8, rot)
	w.immer(function(t)
		local x, _, r = A3.drache(t)
		local laedt = if x < 0 then weich((x + 2.4) / 2.4) else 0
		local brand = if x > 0.1 then weich((x - 0.1) / 0.12) * max(0, 1 - max(0, x - 1.1) / 1.6) ^ 1.4 else 0 -- der Boden brennt, solange sie speien, und glüht nach
		if x > 0.1 and x < 1 then puls(0.8) end
		local flackert = brand * 0.12 * sin(t * 23) * sin(t * 17)
		w.leg(grundK, CF(0, HOEHE, 0) * W(0, t * 0.1, 0))
		w.hell(grundK, 0.9 + 0.06 * sin(t * 2.1) + 0.7 * brand + flackert)
		-- Atem des Drachen: Die Schuppen heben sich der Reihe nach von innen nach außen, vor dem Feuer immer hastiger
		local atem = t * 1.5 + (r + laedt * laedt + (if x >= 0 then 1 else 0)) * ZWEI * 2
		for lage, k in schuppen do
			local hub = sin(atem + lage * 0.9) -- innerster Kranz (3) zuerst
			hub = hub * abs(hub) ^ 0.5
			w.leg(k, CF(0, HOEHE + 0.015 * lage + 0.02 * max(0, hub), 0) * W(0, t * (if lage == 2 then -0.07 else 0.12) + (0.05 + 0.03 * laedt) * hub + (r + weich((x - 0.05) / 0.9)) * (if lage == 2 then -1 else 1) * ZWEI / 12, 0))
			w.hell(k, 0.82 + (0.2 + 0.25 * laedt) * hub + 1.1 * A3.schlag(x - 0.12 - 0.13 * (3 - lage), 1.9) + 0.35 * brand + flackert)
		end
		-- die Mitte dreht sich wie ein Rad mit Gewicht: zieht auf und läuft nach dem Feuer weit aus
		w.leg(mitte, CF(0, HOEHE + 0.08, 0) * W(0, -t * 0.15 + 0.5 * laedt - (if x > 0 then -0.5 + 0.5 * weich(x / 0.5) + 2.6 * (1 - (1 - min(1, x / 3.6)) ^ 2.4) else 0) - r * 2.6, 0))
		w.hell(mitte, 0.9 + 0.08 * sin(t * 2.4) + 0.3 * laedt * (0.7 + 0.3 * sin(t * 13)) + 0.75 * brand + flackert)
		if setzen[1] then
			local u = (x - 0.35) / 0.95
			setzen[1](0.45 + 0.53 * (1 - (1 - clamp(u, 0, 1)) ^ 2), if u <= 0 or u >= 1 then 1 else 0.05 + 0.95 * u * u)
		end
		if setzen[2] then setzen[2](0.25 + 0.72 * weich(x / 0.5), if brand <= 0 then 1 else 1 - 0.85 * brand) end
		if setzen[3] then
			local u = (x - 0.12) / 0.4
			setzen[3](0.1 + 0.86 * (1 - (1 - clamp(u, 0, 1)) ^ 2), if u <= 0 or u >= 1 then 1 else 0.7 * u)
		end
	end)
	return puls
end
-- ---------- episch ----------
BAU["Plasmakugel"] = function(w: Bauer)
	local pink, blau = w.f[1], w.f[2]
	local MITTE, R = V(0, 3, 0), 3.1
	schein(w, { pink, C(120, 40, 220) }, 6.6, 0.24, MITTE)
	fleck(w, { pink, blau }, 6, 0.42)
	BODEN["Plasmakugel"](w)
	-- die gläserne Kugel: schimmernder Rand, feiner Lichtkreis. Beim Laden zieht sie sich zusammen, der Durchschlag beult sie aus
	local kugel = w.hub()
	w.dran(kugel, "k", V(R, R, R) * 2, CF(), misch(pink, blau, 0.45), FELD, 0.25)
	local rand = w.siegel({ breit = R * 2.1, f = pink, h = 1.7, schaut = 0.4, fein = 60, rang = 1, malen = function(st: Stift)
		st.reif(0.95, 0.012, misch(pink, WEISS, 0.5))
		st.bogen(0.95, 0.03, WEISS, pink, 0.4, 20)
		st.bogen(0.95, 0.03, WEISS, blau, 0.4, 200)
		st.bogen(0.88, 0.014, WEISS, blau, 0.18, 220)
	end })
	-- Plasmafäden tasten von innen über das Glas; jeder wandert, verlischt fast und zündet neu
	local faeden: { any } = {}
	for i = 1, 7 do
		local f = if i % 3 == 0 then blau else misch(pink, C(170, 80, 255), zuf(i))
		local rang = if i <= 3 then 2 else 3
		local x: any = { i = i }
		x.s1 = w.strahl({ b = "", f = { WEISS, f }, breit = { 0.3, 0.2 }, d = { 0.75, 0.55 }, h = 1.6, teile = 10, rang = rang })
		x.s2 = w.strahl({ b = "", f = { f, f }, breit = { 0.2, 0.12 }, d = { 0.55, 0.5 }, h = 1.8, teile = 10, rang = rang })
		x.k1 = w.strahl({ b = "", f = { WEISS }, breit = { 0.07, 0.05 }, h = 5, teile = 10, z = 0.05, rang = rang })
		x.k2 = w.strahl({ b = "", f = { WEISS, misch(f, WEISS, 0.6) }, breit = { 0.05, 0.03 }, h = 5, teile = 10, z = 0.05, rang = rang })
		x.punkt = w.punkt()
		w.quelle({ b = "schein", f = { WEISS, f }, r = 6, l = { 0.2, 0.3 }, g = { 0.9, 1.1 }, d = { 0.25, 0.4, 1 }, h = 1.6, an = x.punkt, fest = true, rang = rang })
		table.insert(faeden, x)
	end
	-- der Durchschlag: ein dicker Blitz vom Glas in den Boden, Funken springen auf
	local durch = blitz(w, 3, 0.15, WEISS, blau, 2)
	local einschlag = w.punkt()
	local funken = w.quelle({ b = "schein", f = { WEISS, blau, pink }, r = 0, l = { 0.35, 0.75 }, v = { 5, 11 }, g = { 0.2, 0.14, 0 }, d = { 0, 0, 1 }, h = 3.6, lang = { 1.6, 0.4 }, streu = 62, auf = -20, an = einschlag, rang = 2 })
	local staub = w.quelle({ b = "schein", f = { WEISS, pink, blau }, r = 20, l = { 0.8, 1.6 }, v = { 0.2, 0.9 }, g = { 0, 0.13, 0 }, d = { 0 }, h = 3.4, streu = 180, form = "Sphere", mass = V(5.4, 5.4, 5.4), ort = MITTE, fest = true })
	w.umriss(pink, 0.4)
	local l = w.licht(pink, 11, 1.4)
	local function frei(i: number, t: number): number return i * 2.4 + 0.9 * sin(t * 0.7 + i) + t * 0.3 end
	local war = math.huge
	w.immer(function(t)
		local x, sammel, laden, r, wohin = A3.plasma(t)
		local schlag = A3.schlag(x, 0.9)
		if A3.um(war, t, A3.PLASMA, A3.DURCH) then
			w.setz(einschlag, kreis(wohin, 2.5, 0.15))
			w.stoss(funken, 30)
			w.stoss(staub, 16)
		end
		war = t
		-- gestaucht und zitternd, dann schwingt das Glas nach
		local gross = 1 - 0.09 * laden + 0.012 * laden * sin(t * 61) + (if x > 0 and x < 1.7 then 0.17 * math.exp(-3.4 * x) * sin(x * 12) else 0)
		w.stell(kugel, CF(MITTE) * W(0, t * 0.3, 0))
		w.mal(kugel, gross)
		local r1 = R * 0.97 * gross
		for _, f in faeden do
			local i = f.i
			local a = A3.hin(frei(i, t), frei(i, r * A3.PLASMA + 2.4), wohin + 0.11 * (i - 4), sammel)
			local hoch0 = 1.15 * sin(t * 0.6 + i * 1.7)
			local hoch = hoch0 + (-0.46 + 0.07 * (i % 3) - hoch0) * sammel
			local ch = cos(hoch)
			local d = V(cos(a) * ch, sin(hoch), sin(a) * ch)
			local quer = d:Cross(V(0.3, 1, 0.2)).Unit
			local wild = 1 + 0.8 * laden
			local ziel, knick, start = MITTE + d * r1, MITTE + d * (r1 * 0.52) + quer * (0.5 * wild * sin(t * 5 + i * 2)) + V(0, 0.4 * wild * sin(t * 6.3 + i), 0), MITTE + d * 0.8
			local w1, w2, w3 = d * 0.5 + quer * (0.9 * sin(t * 7 + i)), d * 0.6 - quer * (0.7 * sin(t * 6 + i * 3)), d * 0.5 + quer * (0.8 * cos(t * 8 + i))
			local leben = clamp(0.95 + 0.9 * sin(t * 0.55 + i * 2.1), 0.4, 1.2) -- manche glimmen nur
			local k = (leben + (1.5 - leben) * laden) * (0.75 + 0.35 * sin(t * 17 + i * 5) * sin(t * 11 + i)) * (if x > 0 and x < 0.5 then 0.3 + 1.4 * x else 1) + schlag * 0.7
			w.zieh(f.s1, start, knick, w1, w2)
			w.zieh(f.k1, start, knick, w1, w2)
			w.zieh(f.s2, knick, ziel, w2, w3)
			w.zieh(f.k2, knick, ziel, w2, w3)
			w.stark(f.s1, k)
			w.stark(f.k1, k)
			w.stark(f.s2, k)
			w.stark(f.k2, k)
			w.setz(f.punkt, ziel)
		end
		if x > 0 and x < 0.45 then
			-- springt zweimal auf einen neuen Weg
			local n = floor(x / 0.09)
			local von, nach = MITTE + V(cos(wohin) * 0.89, -0.45, sin(wohin) * 0.89) * r1, kreis(wohin, 2.5, 0.05)
			local weg = { von }
			for j = 1, 2 do weg[j + 1] = von:Lerp(nach, j / 3) + V(zuf(r, j) - 0.5, 0, zuf(r, j + 5) - 0.5) * 1.2 + V(zuf(n, j) - 0.5, 0, zuf(n, j + 5) - 0.5) * 0.4 end
			weg[4] = nach
			durch(weg, nachglut(x))
		else
			durch(nil, 0)
		end
		w.leg(rand, CF(MITTE) * W(0, t * 0.5 + (r + weich((x + 1.9) / 1.9)) * 2, 0))
		w.hell(rand, 0.85 + 0.1 * sin(t * 1.9) + 0.35 * laden + 0.9 * schlag)
		w.leuchte(l, 0.75 + 0.15 * sin(t * 9) * sin(t * 5.3) + 0.35 * laden + 1.6 * schlag)
	end)
end
-- Flügel aus Lichtfedern: ein Arm von der Schulter über das Gelenk zur Spitze, daran hängen die Federn
local function fluegel(w: Bauer, n: number, kern: { Color3 }, saum: { Color3 }, gross: number, h: number): (number, number, number) -> ()
	local karg = w.stufe < 2 -- auf „Niedrig“ nur vier breite Federn
	if karg then n = 2 end
	local federn: { any } = {}
	for i = 1, n do
		local u = if karg then (i - 0.6) / n else (i - 1) / (n - 1) -- 0 = Flügelspitze, 1 = Schulter
		local x: any = { u = u, ax = 0.35 + 2.1 * (1 - u) ^ 0.8, ay = 0.95 * sin((1 - u) * 2.4), wi = math.rad(68 - 132 * u ^ 0.85), lang = gross * (0.62 + 0.52 * sin(PI * (0.22 + 0.6 * (1 - u)))), s = {} }
		for seite = -1, 1, 2 do
			table.insert(x.s, {
				seite = seite,
				breit = w.strahl({ b = "schein", f = saum, breit = if karg then { 1.3, 2 } else { 0.62, 1.05 }, h = h, d = { 0.05 }, teile = 10, z = -0.4, rang = if karg or i % 2 == 1 then 1 else 2 }),
				mitte = w.strahl({ b = "schein", f = kern, breit = { 0.24, 0.4 }, h = h * 0.9, teile = 10, z = -0.35, rang = 3 }),
			})
		end
		table.insert(federn, x)
	end
	-- die Kiele zuletzt: Sind im Laden die Bilder knapp, fehlen sie überall, statt dass den unteren Federn alles fehlt
	for _, x in federn do
		for _, f in x.s do f.kiel = w.strahl({ b = "", f = kern, breit = { 0.03, 0.01 }, h = h * 1.5, d = { 0.3, 0.2, 1 }, teile = 10, z = -0.3, rang = 3 }) end
	end
	-- phase = Lauf des Schlags, kraft = wie weit er ausholt, zu = zusammengefaltet (1) bis aufgerissen (unter 0)
	return function(phase: number, kraft: number, zu: number)
		local wehen = 0.16 * (1 + sin(phase + 1))
		for _, x in federn do
			local u = x.u
			-- schnell herunter, langsam herauf; die Spitze hinkt dem Arm nach
			local p = phase - (1 - u) * 0.9
			local schlag = sin(p + 0.45 * sin(p)) * kraft + 0.1 - 0.5 * zu
			local eng = 1 - 0.42 * zu
			local ax, ay, lang = x.ax * eng, x.ay * (1 - 0.3 * zu), x.lang * (1 - 0.3 * zu)
			local wi = x.wi + (-1.15 - 0.25 * u - x.wi) * zu * 0.8
			local bx, by = ax + cos(wi) * lang, ay + sin(wi) * lang
			local c, s = cos(schlag), sin(schlag)
			local function dreh(px: number, py: number, tiefe: number): (number, number, number) return px * c - py * s, 3.55 + px * s + py * c, 0.75 + tiefe + abs(px) * wehen end
			local vx, vy, vz = dreh(ax * 0.9, ay * 0.9, 0)
			local nx, ny, nz = dreh(bx, by, 0.35)
			local gx, gy, gz = dreh(ax + cos(wi + 0.5) * lang * 0.36, ay + sin(wi + 0.5) * lang * 0.36, 0)
			local ex, ey, ez = dreh(bx - cos(wi - 0.45) * lang * 0.34, by - sin(wi - 0.45) * lang * 0.34, 0.3)
			for _, f in x.s do
				local q = f.seite
				local von, nach, r0, r1 = V(vx * q, vy, vz), V(nx * q, ny, nz), V((gx - vx) * q, gy - vy, gz - vz), V((nx - ex) * q, ny - ey, nz - ez)
				w.zieh(f.breit, von, nach, r0, r1)
				w.zieh(f.mitte, von, nach, r0, r1)
				w.zieh(f.kiel, von, nach, r0, r1)
				-- gefaltet glimmt nur noch die Glut, beim Auflodern gleißen die Federn von der Schulter zur Spitze
				local k = 1 - 0.62 * clamp(zu, 0, 1) + 0.9 * max(0, -zu) * (0.6 + 0.4 * u)
				w.stark(f.breit, k)
				w.stark(f.mitte, k)
				w.stark(f.kiel, k)
			end
		end
	end
end
BAU["Phönixglut"] = function(w: Bauer)
	local hell, orange, rot = C(255, 232, 160), w.f[1], w.f[3]
	schein(w, { orange, rot }, 6.6, 0.2, V(0, 3.4, 0))
	local schlagen = fluegel(w, 11, { WEISS, hell, w.f[2] }, { orange, orange, rot }, 2.9, 1.2)
	BODEN["Phönixglut"](w)
	fleck(w, { orange, rot }, 5.6, 0.4)
	-- Schwanzfedern mit Augen
	local schweif = {}
	for i = -1, 1 do
		local x: any = { i = i, s = w.strahl({ b = "schein", f = { w.f[2], orange, rot }, breit = { 0.4, 0.8 }, h = 1.4, teile = 12, rang = 2 }), kiel = w.strahl({ b = "", f = { WEISS, hell }, breit = { 0.05, 0.02 }, h = 2.4, d = { 0.2, 0 }, teile = 12, rang = 3 }), p = w.punkt() }
		w.quelle({ b = "schein", f = { hell, orange }, r = 6, l = { 0.2, 0.3 }, g = { 0.62, 0.5 }, d = { 0.2, 0.3, 1 }, h = 1.7, an = x.p, fest = true, rang = 3 })
		table.insert(schweif, x)
	end
	-- Federkrone
	local krone = {}
	for i = -1, 1 do table.insert(krone, { i = i, s = w.strahl({ b = "schein", f = { hell, orange, rot }, breit = { 0.22, 0.4 }, h = 1.7, teile = 8, rang = 2 }) }) end
	-- feine Flammenzungen und Glut wehen aus den Flügeln, beim Auflodern brechen sie heraus
	local zungen = w.quelle({ b = "schein", f = { w.f[2], orange, rot }, r = 24, l = { 0.4, 0.8 }, v = { 1.4, 3 }, g = { 0.34, 0.4, 0 }, gs = 0.4, d = { 0.6, 0.3, 1 }, h = 1.4, lang = { 0.4, 1.6 }, streu = 14, form = "Box", mass = V(6.6, 1.8, 0.3), ort = V(0, 4.2, 1.3), z = -0.6 })
	local glut = glimmen(w, { hell, orange, rot }, 18, 5.4, 4.4, 0.1, 3.4)
	-- Flammenring am Boden und Daunen aus Glut, die danach langsam herabtaumeln
	local ring = w.quelle({ b = "schein", f = { hell, orange, rot }, r = 0, l = { 0.45, 0.75 }, v = { 5, 8 }, g = { 0.5, 0.8, 0 }, gs = 0.3, d = { 0.2, 0.25, 1 }, h = 1.5, glut = 0.8, lang = { 0.6, 1.8 }, streu = 9, bremse = 2, form = "Disc", rand = true, mass = V(5.6, 0.1, 5.6), ort = V(0, 0.3, 0), rang = 2 })
	local daunen = w.quelle({ b = "schein", f = { hell, orange, rot }, r = 0, l = { 1.6, 2.6 }, v = { 1.5, 4 }, g = { 0.12, 0.3, 0.26, 0 }, gs = 0.3, d = { 0, 0.05, 0.2, 1 }, h = 2.2, wende = { 0.2, 1.6, 0.3, 1.6 }, dreh = 160, streu = 70, auf = -2.6, bremse = 1.2, form = "Box", mass = V(6, 1.4, 1), ort = V(0, 4.6, 1), rang = 2 })
	w.umriss(orange, 0.35)
	local l = w.licht(orange, 11, 1.4, V(0, 3.6, 1.6))
	local war = math.huge
	w.immer(function(t)
		local x, zu, kraft, phase = A3.phoenix(t)
		local tot, loht = clamp(zu, 0, 1), A3.schlag(x, 1.7)
		if A3.um(war, t, A3.PHOENIX, A3.LODERT) then
			w.stoss(zungen, 26)
			w.stoss(glut, 24)
			w.stoss(ring, 26)
			w.stoss(daunen, 14)
		end
		war = t
		schlagen(phase, kraft, zu)
		w.menge(zungen, 1 - 0.8 * tot)
		for _, y in schweif do
			local i = y.i
			-- der Schweif hinkt dem Flügelschlag nach und peitscht beim Auflodern
			local weh = sin(phase - 1.4 + i * 0.5) * (0.12 + kraft) + 0.16 * sin(t * 1.3 + i)
			local hoch = 0.75 + abs(i) * 0.45 + 0.2 * sin(t * 1.7 + i) - 0.4 * tot + 0.7 * max(0, -zu)
			local von, ende = V(i * 0.15, 2.2, 0.7), V(i * 1.15 * (1 - 0.6 * zu) + weh, hoch, 2.5 - 0.5 * tot)
			local r0, r1 = V(i * 0.3, -1.2, 1), V(i * 0.5 + weh, 0.5, 1)
			w.zieh(y.s, von, ende, r0, r1)
			w.zieh(y.kiel, von, ende, r0, r1)
			w.stark(y.s, 1 - 0.5 * tot + 0.6 * loht)
			w.setz(y.p, ende)
		end
		for _, y in krone do
			local i = y.i
			local lang = 1 - 0.45 * tot + 0.5 * loht
			w.zieh(y.s, V(i * 0.14, 4.7, 0.1), V(i * 0.62 * (1 - 0.5 * tot + 0.3 * loht) + 0.08 * sin(t * 5 + i), 4.7 + (1.2 - abs(i) * 0.3) * lang, 0.7), V(i * 0.1, 0.6, -0.1), V(i * 0.3, 0.3, 0.6))
			w.stark(y.s, 1 - 0.4 * tot + 0.7 * loht)
		end
		w.leuchte(l, 0.85 + 0.12 * sin(t * 11) * sin(t * 6.1) - 0.45 * tot + 1.3 * loht)
	end)
end
BAU["Sternenstaub"] = function(w: Bauer)
	local gold, vio = w.f[1], w.f[2]
	local nacht = C(80, 60, 210)
	schein(w, { vio, nacht }, 6.8, 0.28)
	fleck(w, { vio, nacht }, 6, 0.4)
	BODEN["Sternenstaub"](w)
	-- Sternennebel: weiche Wolken in zwei Farben
	w.quelle({ b = "rauch", f = { C(130, 100, 255), C(190, 80, 210), nacht }, r = 5, l = { 1.8, 2.8 }, v = { 0, 0.2 }, g = { 1.4, 2.6, 2.2 }, d = { 1, 0.74, 0.8, 1 }, dreh = 26, form = "Cylinder", mass = V(4.4, 3.4, 4.4), ort = V(0, 2.8, 0), rang = 2 })
	-- Kometen auf langgezogenen Bahnen: nah bei dir schießen sie vorbei, draußen hängen sie fast still
	local BAHN = { W(0.42, 0, 0.3), W(-0.5, 0, 0.42), W(0.2, 0, -0.62) }
	for i, b in BAHN do
		local richtung: number = if i % 2 == 0 then -1 else 1
		w.band({ f = { gold, misch(gold, vio, 0.5), vio, nacht }, breit = 0.13, leben = 0.85, h = 1.2, kopf = if i <= 2 then 0.6 else nil, kern = C(255, 250, 226), rang = i }, function(t)
			local x, _, r = A3.stern(t)
			local m = t * (1.5 + i * 0.25) + i * 2.1 + 2.4 * (r + weich((x + 1.6) / 1.9)) -- kurz vor dem Aufprall holen alle Schwung
			local a = m + 0.8 * sin(m) + 0.2 * sin(2 * m)
			return V(0, 2.8, 0) + b * kreis(a * richtung + i, 2.28 / (1 + 0.36 * cos(a)), 0), nil, 1 + 0.9 * A3.schlag(x, 1.4)
		end)
	end
	-- der fallende Stern
	w.band({ f = { C(255, 250, 226), gold, vio, nacht }, breit = 0.4, leben = 0.5, h = 1.8, kopf = 1.3, kern = WEISS, rang = 2 }, function(t)
		local x, _, r, wohin = A3.stern(t)
		local k = clamp(1 + x / 0.7, 0, 1) ^ 1.6
		return kreis(wohin + 0.9 * (1 - k), 2.5 + 2.6 * (1 - k), 0.15 + 9.6 * (1 - k)), r, if x < -0.7 then 0 elseif x < 0 then min(1, (x + 0.7) * 6) else max(0, 1 - x * 3)
	end)
	local aufprall = w.punkt()
	local funken = w.quelle({ b = "funke", f = { WEISS, gold, vio }, r = 0, l = { 0.7, 1.5 }, v = { 5, 11 }, g = { 0.5, 0.36, 0 }, gs = 0.4, d = { 0, 0, 0.6 }, h = 3, dreh = 120, streu = 34, auf = -11, bremse = 0.6, an = aufprall, rang = 2 })
	-- eine kleine Galaxie dreht sich um die Hüfte
	local galaxie = w.siegel({ breit = 7.6, f = gold, h = 2, beide = true, rang = 2, malen = function(st: Stift)
		st.schein(0.75, vio, 0.72)
		local viele, dick = if w.still then 34 else 100, if w.still then 1.7 else 1 -- im Laden wenige größere Sterne: Dort sind die Bilder knapp
		for i = 1, viele do
			local k = (i / viele) ^ 0.75
			local a = (i % 3) / 3 * ZWEI + k * 4.4 + (zuf(i, 1) - 0.5) * 0.6
			local r = 0.26 + 0.72 * k
			st.punkt(cos(a) * r, sin(a) * r, (0.01 + 0.02 * zuf(i, 2) ^ 2) * dick, if zuf(i, 3) < 0.45 then WEISS elseif zuf(i, 3) < 0.75 then gold else vio, 0.5 * k * zuf(i, 4))
		end
		for i = 0, 2 do st.bogen(0.62 + 0.13 * i, 0.012, WEISS, vio, 0.5, i * 120) end
	end })
	-- Sternbild hinter dem Rücken: Sterne, mit feinen Linien verbunden
	local bild = w.siegel({ breit = 7, f = WEISS, h = 1.8, schaut = 1.8, fein = 60, rang = 3, malen = function(st: Stift)
		local P = { { -0.72, 0.1 }, { -0.5, 0.48 }, { -0.16, 0.66 }, { 0.2, 0.86 }, { 0.5, 0.56 }, { 0.8, 0.3 }, { 0.62, -0.06 } }
		for i, p in P do
			local q = P[i + 1]
			if q then st.linie(p[1], p[2], q[1], q[2], 0.006, vio, 0.35) end
			st.schein(0.1, vio, 0.35, p[1], p[2])
			funkelstern(st, p[1], p[2], 0.09 + 0.06 * zuf(i), WEISS, if i % 2 == 0 then gold else vio)
		end
	end })
	local blinken = glitzern(w, { WEISS, gold }, 14, 0.62, 2.8, 1)
	glitzern(w, { WEISS, vio }, 10, 0.45, 2.8, 3)
	local staub = w.quelle({ b = "schein", f = { WEISS, gold, vio }, r = 22, l = { 1.4, 2.6 }, v = { 0.1, 0.5 }, g = { 0, 0.09, 0.09, 0 }, d = { 0 }, h = 3.4, streu = 90, form = "Cylinder", mass = V(5.4, 5, 5.4), ort = V(0, 2.7, 0) })
	w.umriss(misch(vio, WEISS, 0.3), 0.45)
	local l = w.licht(vio, 10, 1.1)
	local war = math.huge
	w.immer(function(t)
		local x, reihe, r, wohin = A3.stern(t)
		local schlag = A3.schlag(x, 1.5)
		if A3.um(war, t, A3.STERN, A3.FAELLT) then
			w.setz(aufprall, kreis(wohin, 2.5, 0.15))
			w.stoss(funken, 30)
			w.stoss(staub, 24)
		elseif A3.um(war, t, A3.STERN, A3.FAELLT + 0.55) then -- der Sternenstaub hat dich erreicht: Es funkelt rundum
			w.stoss(blinken, 16)
		end
		war = t
		w.menge(blinken, 1 + 1.4 * schlag - 0.6 * (if x < 0 then reihe else 0))
		-- der Aufprall stößt die Galaxie an: Sie kippt, schwingt nach und dreht sich eine Weile schneller
		local wippt = if x > 0 and x < 2.9 then 0.3 * math.exp(-1.5 * x) * sin(x * 7) * weich((2.9 - x) / 0.6) else 0
		w.leg(galaxie, CF(0, 2.2 + 0.8 * wippt, 0) * W(math.rad(14) + wippt * sin(wohin), 0, math.rad(-9) - wippt * cos(wohin)) * W(0, t * 0.45 + 2.4 * (r + (if x > 0 then 1 - (1 - min(1, x / 3)) ^ 2.6 else 0)), 0))
		w.hell(galaxie, 0.9 + 0.12 * sin(t * 1.3) + 0.8 * schlag)
		w.leg(bild, CF(0, 2.9, 0) * W(0, 0.09 * sin(t * 0.5), 0))
		w.hell(bild, 0.62 + 0.2 * sin(t * 1.6) + (if x < 0 then 0.6 * reihe * (0.7 + 0.3 * sin(t * 14)) else 1.1 * schlag))
		w.leuchte(l, 0.78 + 0.16 * sin(t * 1.9) + 1.5 * schlag)
	end)
end
local KANA = { "ア", "イ", "ウ", "エ", "オ", "カ", "キ", "ク", "ケ", "コ", "サ", "シ", "ス", "セ", "ソ", "タ", "チ", "ツ", "テ", "ト", "ナ", "ニ", "ネ", "ノ", "ハ", "ヒ", "フ", "ホ", "0", "1", "0", "1" }
BAU["Matrixregen"] = function(w: Bauer)
	local hell, tief = w.f[1], w.f[2]
	local ZEILEN, GR = 8, 0.44
	schein(w, { hell, tief }, 6, 0.2)
	fleck(w, { hell, tief }, 6.4, 0.36)
	BODEN["Matrixregen"](w)
	-- fallende Schriftspalten: unten gleißend, nach oben verlöschend
	local spalten: { any } = {}
	for i = 1, 15 do
		local m = w.zeichen({ z = "0", g = GR, hoch = GR * ZEILEN, f = hell, h = 2, verlauf = true, rang = if i <= 3 then 1 elseif i <= 8 then 2 else 3 })
		if not m then break end
		local l = {}
		for z = 1, ZEILEN do l[z] = KANA[math.random(#KANA)] end
		-- halt = Höhe, in der sie stehen bleibt; platz = wievielte beim Herunterkrachen
		table.insert(spalten, { m = m, l = l, i = i, a = i / 15 * ZWEI + 0.2 * zuf(i, 4), r = 2.1 + 0.85 * zuf(i, 3), halt = 0.22 + 0.4 * zuf(i, 1), platz = i * 7 % 15, faelle = if zuf(i, 2) > 0.45 then 2 else 1, neu = 0, war = -1, text = "" })
	end
	-- ein Rahmen tastet den Körper ab
	local rahmen = w.siegel({ breit = 4.4, f = hell, h = 2, beide = true, rang = 2, malen = function(st: Stift)
		for i = 0, 3 do
			local a = i * PI / 2
			local x, y = cos(a), sin(a)
			for d = -1, 1, 2 do st.linie(x * 0.9 - y * d * 0.9, y * 0.9 + x * d * 0.9, x * 0.9 - y * d * 0.5, y * 0.9 + x * d * 0.5, 0.03, WEISS) end
			st.linie(x * 0.9 - y * 0.5, y * 0.9 + x * 0.5, x * 0.9 + y * 0.5, y * 0.9 - x * 0.5, 0.01)
		end
	end })
	local splitter = w.quelle({ b = "quadrat", f = { WEISS, hell, tief }, r = 26, l = { 0.8, 1.8 }, v = { 0.6, 2.2 }, g = { 0.1, 0.1, 0.04 }, gs = 0.5, d = { 0, 0.1, 1 }, h = 2.2, form = "Disc", mass = V(5.6, 0.1, 5.6), ort = V(0, 0.2, 0) })
	-- jede Spalte, die unten ankommt, schlägt einen Ring
	local fuss = w.punkt()
	local ring = w.quelle({ b = "welle", f = { WEISS, hell }, r = 0, l = { 0.45, 0.6 }, g = { 0.2, 1.7 }, d = { 0, 0.35, 1 }, h = 2, flach = true, an = fuss, rang = 2 })
	w.umriss(hell, 0.4)
	local l = w.licht(hell, 10, 1)
	local war = math.huge
	w.immer(function(t)
		local x, stockt, r = A3.matrix(t)
		local s = x + A3.KRACH
		local nah = t > war and t - war < 0.4
		if A3.um(war, t, A3.MATRIX, A3.KRACH + 0.15) then w.stoss(splitter, 34) end
		war = t
		-- y = Sekunden, seit die letzte Spalte heruntergekracht ist
		local y = s - 5.2
		local ry = r
		if y < 0 then
			y += A3.MATRIX
			ry -= 1
		end
		for _, q in spalten do
			local los = 6.4 + 0.02 * q.platz -- hier reißt sie ab
			local phase
			if y < los then
				local u = min(1, y / 5.7)
				phase = (q.faelle + q.halt) * (1 - (1 - u) ^ 1.7)
			else
				phase = q.faelle + q.halt + (1 - q.halt) * min(1, (y - los) / 0.31) ^ 1.8
			end
			local n = floor(phase + 1e-6)
			local k = clamp(phase - n, 0, 1)
			local runde = ry * 4 + n
			if runde ~= q.war then
				if nah and runde == q.war + 1 or nah and n == 0 and q.war == (ry - 1) * 4 + q.faelle then
					w.setz(fuss, kreis(q.a, q.r, 0.13))
					w.stoss(ring, 1)
				end
				q.war = runde
				q.neu = 0
			end
			if t >= q.neu then
				-- wenn es stockt, flackern die Zeichen wie wild
				q.neu = t + (0.08 + 0.06 * zuf(q.i, 5)) * (1 - 0.5 * stockt)
				local z = q.l
				z[math.random(ZEILEN)] = KANA[math.random(#KANA)]
				z[ZEILEN] = KANA[math.random(#KANA)]
				q.text = table.concat(z, "\n", 1, ZEILEN - 1) .. '\n<font color="rgb(236,255,240)">' .. z[ZEILEN] .. "</font>"
			end
			local bebt = 0.05 * stockt * sin(t * 53 + q.i * 2)
			w.zeig(q.m, kreis(q.a + bebt, q.r, 6.6 - 4.9 * k), max(0, 1 - k * 7) + max(0, k * 7 - 6) + 0.3 * stockt * (if zuf(floor(t * 12), q.i) > 0.7 then 1 else 0), nil, nil, q.text)
		end
		-- Rahmen: fährt ruckweise auf und ab, bleibt zitternd stehen, fällt mit dem Regen und federt am Boden nach
		local hoch = 0.3 + 4.6 * weich((s - 0.3) / 1) - 3.6 * weich((s - 1.7) / 0.8) + 3.2 * weich((s - 2.8) / 0.7)
		if x > -0.3 then hoch = 0.3 + (hoch - 0.3) * (1 - min(1, (x + 0.3) / 0.34) ^ 2) end
		if x > 0.04 and x < 1.7 then hoch += 0.9 * math.exp(-4 * (x - 0.04)) * abs(sin((x - 0.04) * 9)) * weich((1.7 - x) / 0.4) end
		w.leg(rahmen, CF(0, hoch + 0.05 * stockt * sin(t * 47), 0) * W(0, t * 0.35 + (r + weich(x / 0.8)) * PI / 2, 0))
		w.hell(rahmen, 0.9 + 0.5 * stockt * (zuf(floor(t * 14), 3) - 0.3) + 0.8 * A3.schlag(x, 1))
		w.leuchte(l, 0.8 + 0.12 * sin(t * 13) - 0.4 * stockt * zuf(floor(t * 16), 5) + 1.5 * A3.schlag(x - 0.05, 1.2))
	end)
end
BAU["Runenkreis"] = function(w: Bauer)
	local f, tief = w.f[1], w.f[2]
	local hell = misch(f, WEISS, 0.35)
	schein(w, { f, tief }, 6.6, 0.26)
	fleck(w, { f, tief }, 7.4, 0.4)
	BODEN["Runenkreis"](w)
	-- zwei Ringe: In Ruhe tastet immer nur einer den Körper ab, beim Zauber schießen beide hintereinander hoch
	local heber = {}
	for i = 0, 1 do
		table.insert(heber, { i = i, k = w.siegel({ breit = 4.6, f = hell, h = 2.4, beide = true, rang = if i == 0 then 2 else 3, malen = function(st: Stift)
			st.reif(0.96, 0.024)
			st.reif(0.84, 0.01)
			for k = 1, 24 do
				local a = k / 24 * ZWEI
				st.linie(cos(a) * 0.86, sin(a) * 0.86, cos(a) * 0.94, sin(a) * 0.94, 0.012)
			end
			for k = 0, 2 do st.bogen(0.96, 0.05, WEISS, f, 0.2, k * 120) end
		end }) })
	end
	local licht = saeulen(w, 12, 3.3, { misch(f, WEISS, 0.2), f, tief }, 0.55, 1.3, 2)
	-- Zeichen schweben im Kreis um den Körper
	local runen = {}
	for i = 1, 8 do
		table.insert(runen, { i = i, zeig = figur(w, 0.95, hell, 2.1, if i % 2 == 0 then 2 else 3, function(st: Stift)
			if not st.grob then st.schein(1, f, 0.55) end
			glyphe(st, i, 0, 0, 0.92, 0, misch(hell, WEISS, 0.35), misch(tief, f, 0.35))
		end) })
	end
	local funken = w.quelle({ b = "schein", f = { WEISS, f, tief }, r = 20, l = { 1, 2.2 }, v = { 0.6, 2 }, g = { 0.13, 0.1, 0 }, gs = 0.5, d = { 1, 0, 0.1, 1 }, h = 3.6, auf = 0.5, form = "Disc", rand = true, mass = V(6.4, 0.1, 6.4), ort = V(0, 0.2, 0) })
	w.umriss(f, 0.4)
	local l = w.licht(f, 11, 1.3, V(0, 1, 0))
	local war = math.huge
	w.immer(function(t)
		local x, zu, r = A3.rune(t)
		local s = x + A3.ZAUBER
		local schlag = A3.schlag(x, 1.5)
		if A3.um(war, t, A3.RUNE, A3.ZAUBER) then w.stoss(funken, 40) end
		for _, ab in A3.RAST do if A3.um(war, t, A3.RUNE, ab) then w.stoss(funken, 6) end end
		war = t
		for _, y in heber do
			local u = if x > 0 then (x - 0.16 * y.i) / 0.6 else (s - 0.2 - 2.5 * y.i) / 2.3
			w.leg(y.k, CF(0, 0.2 + (if x > 0 then 6.6 * (1 - (1 - clamp(u, 0, 1)) ^ 2) else 5 * weich(u)), 0) * W(0, t * 1.4 * (1 - 2 * y.i), 0))
			w.hell(y.k, if u <= 0 or u >= 1 then 0 else sin(PI * clamp(u, 0, 1)) ^ 0.6 * (if x > 0 then 1.6 else 0.95))
		end
		-- die Säulen gehen reihum an, stehen beim Zauber hoch auf und sinken in sich zusammen
		local hub = if x > 0 then 3.6 * min(1, x / 0.16) * max(0, 1 - x / 1.5) ^ 1.4 else 0
		licht(function(a, i)
			local an = if x < 0 then weich((s - 2.2 - i * 0.2) / 0.3) else max(0, 1 - x / 1.2)
			return 1.1 + 0.5 * sin(a * 2 + t * 1.6) + 0.25 * sin(t * 3.1 + a * 5) + 1.3 * an + (if hub > 0 then hub * (0.85 + 0.15 * sin(a * 3 + r)) else 0)
		end)
		local kreist = t * 0.3 + (r + (if x > 0 then 1 - (1 - x / 2.6) ^ 2.4 else 0)) * PI / 2
		local innen = if x < 0 then 2.55 - 0.45 * weich((x + 0.45) / 0.45) else 2.55 + 1.1 * sin(min(1, x / 1.1) * PI) * (1 - x / 2.6)
		for _, y in runen do
			local i = y.i
			local fest = if x < 0 then weich((s - 2 - i * 0.32) / 0.45) else A3.feder(x, 5, 2.6) -- eine nach der anderen findet ihren Platz
			local los = 1 - fest
			local a = i / 8 * ZWEI - kreist - 0.25 * sin(t * 0.8 + i * 2.2) * los
			local weit = if x < 0 then innen else innen - 0.45 * fest
			local hoch = 2.9 + 0.45 * sin(t * 1.4 + i * 1.7) * los + 0.35 * fest + 0.03 * zu * sin(t * 37 + i)
			y.zeig(kreis(a, weit, hoch), 0.4 * (0.5 + 0.5 * sin(t * 2.2 + i * 2.1)) * clamp(los, 0, 1), 6 * sin(t * 1.1 + i) * los, 0.45 * sin(t * 0.9 + i * 1.3) * los)
		end
		w.leuchte(l, 0.82 + 0.14 * sin(t * 2.4) + 0.3 * zu + 1.5 * schlag)
	end)
end
BAU["Geisterschar"] = function(w: Bauer)
	local tuerkis, hell = w.f[1], w.f[2]
	local tief, dunkel = C(20, 120, 130), C(10, 44, 58)
	schein(w, { tuerkis, tief }, 6.4, 0.24)
	fleck(w, { tuerkis, tief }, 6.4, 0.42)
	BODEN["Geisterschar"](w)
	-- drei Geister, aus Licht gezeichnet: Mützchen, Arme, große Augen; unten lösen sie sich auf
	local TIEF = -1.5 -- so weit tauchen sie unter den Boden
	local geister: { any } = {}
	for i = 1, 3 do
		local g = w.siegel({ breit = 2.3, f = hell, h = 1.35, schaut = 0, fein = 90, rang = if i <= 2 then 1 else 2, malen = function(st: Stift)
			st.schein(1, tuerkis, 0.5)
			for d = -1, 1 do st.kapsel(d * 0.23, -0.34 - 0.08 * (1 - abs(d)), 0.26, 0.74, d * -9, tuerkis, 0.35, 1) end -- wehender Saum
			st.kapsel(0, 0.02, 0.76, 1.12, 0, tuerkis, 0.05, 1)
			st.kapsel(0, 0.06, 0.66, 1, 0, hell, 0.02, 0.9)
			for d = -1, 1, 2 do
				st.kapsel(d * 0.43, 0, 0.17, 0.4, d * -48, hell, 0.5, 0.1)
				st.kapsel(d * 0.15, 0.24, 0.15, 0.24, 0, dunkel, 0, 0)
				st.punkt(d * 0.15 + 0.03, 0.3, 0.034, WEISS)
				st.punkt(d * 0.26, 0.1, 0.055, C(255, 140, 190), 0.45)
			end
			if i == 1 then st.kapsel(0, 0.05, 0.12, 0.15, 0, dunkel, 0, 0) elseif i == 2 then st.kapsel(0, 0.08, 0.16, 0.05, 0, dunkel, 0, 0) else st.kapsel(0, 0.06, 0.09, 0.09, 0, dunkel, 0, 0) end
		end })
		-- Ort, Runde (wechselt, während er unten ist: Nur dort fängt sein Band neu an) und Sichtbarkeit
		local function bahn(t: number): (Vector3, number, number)
			local x, _, r = A3.geist(t)
			local s = x + A3.BUH
			-- frei: mal eilig, mal verträumt; sie weichen einander in der Höhe aus
			local a = t * 0.75 + 0.55 * sin(t * 0.9 + i * 2.4) + i / 3 * ZWEI
			local fr, fh = 2.45 + 0.25 * sin(t * 0.7 + i * 2), 3.3 + 0.9 * sin(t * 1.2 + i * 2.1)
			local frei = kreis(a, fr, fh)
			if s < 5.6 then
				local v = clamp((s - 2.6 - 0.55 * i) / 1.15, 0, 1) -- holt oben Schwung und schießt kopfüber hinab
				local k = v * v * (2 - v)
				local loch = kreis(A3.loch(i, r), 2.4, TIEF)
				local p = frei:Lerp(loch, k) + V(0, 1.1 * sin(PI * min(1, v * 1.6)) * (1 - v), 0)
				return p, r, clamp((p.Y + 0.3) * 1.6, 0, 1)
			end
			local y = x - 0.14 * i
			local loch = kreis(A3.loch(i + 1, r), 2.4, TIEF)
			if y <= 0 then return loch, r + 1, 0 end
			local k = if y >= 1.7 then 0 else A3.feder(y, 2.6, 2)
			local p = frei:Lerp(loch, k) + V(0, 2.9 * sin(PI * min(1, y / 0.95)) * (1 - 0.35 * min(1, y / 0.95)), 0)
			return p, r + 1, clamp((p.Y + 0.3) * 1.6, 0, 1)
		end
		w.band({ f = { hell, tuerkis, tief }, breit = 0.62, leben = 0.9, h = 0.9, w = { 0.9, 0.6, 0 }, d = { 0.55, 0.6, 1 }, rang = 2 }, function(t)
			local p, runde, da = bahn(t)
			return p + V(0, -0.25, 0), runde, da
		end)
		table.insert(geister, { i = i, g = g, bahn = bahn, y = 3 })
	end
	-- Irrlichter: kleine kalte Flammen; der Strudel zieht sie mit, der Ausbruch scheucht sie auf
	local lichter: { any } = {}
	for i = 1, 4 do
		local p = w.punkt()
		w.quelle({ b = "schein", f = { WEISS, tuerkis, tief }, r = 6, l = { 0.45, 0.7 }, v = { 0.9, 1.6 }, g = { 0.5, 0.36, 0 }, d = { 0.3, 0.3, 1 }, h = 1.6, lang = { 0.2, 1.4 }, streu = 5, an = p, rang = if i <= 3 then 2 else 3 })
		table.insert(lichter, { p = p, i = i })
	end
	nebel(w, { hell, tuerkis, tief }, 6.8, 0.45)
	local seelen = glimmen(w, { WEISS, tuerkis }, 14, 5, 2.4, 0.11, 3)
	-- wo einer durch den Boden fährt: ein Ring und Spritzer aus Licht
	local platsch = w.punkt()
	local ring = w.quelle({ b = "reif", f = { hell, tuerkis }, r = 0, l = { 0.6 }, g = { 0.6, 3.4 }, d = { 0, 0.25, 1 }, h = 2.2, flach = true, an = platsch, rang = 2 })
	local spritzer = w.quelle({ b = "schein", f = { WEISS, tuerkis, tief }, r = 0, l = { 0.4, 0.85 }, v = { 3.5, 8 }, g = { 0.34, 0.24, 0 }, gs = 0.4, d = { 0.05, 0.1, 1 }, h = 2.4, lang = { 0.8, 0.2 }, streu = 40, auf = -13, an = platsch, rang = 2 })
	w.umriss(tuerkis, 0.45)
	local l = w.licht(tuerkis, 10, 1)
	local war = math.huge
	w.immer(function(t, dt)
		local x, still, r = A3.geist(t)
		for _, y in geister do
			local i = y.i
			local p, _, da = y.bahn(t)
			local steigt = clamp((p.Y - y.y) / max(dt, 0.004) * 0.12, -1, 1)
			y.y = p.Y -- neigt sich in die Kurve, kippt vornüber beim Tauchen
			w.leg(y.g, CF(p) * W(0, 0.2 * sin(t * 1.9 + i) + 0.55 * min(0, steigt) * (if i == 2 then -1 else 1), 0))
			w.hell(y.g, if da < 0.15 then 0 else (0.85 + 0.15 * sin(t * 2.3 + i * 2)) * (0.4 + 0.6 * da) + 0.7 * A3.schlag(x - 0.14 * i, 1.2))
			if A3.um(war, t, A3.GEIST, 3.47 + 0.55 * i) then
				w.setz(platsch, kreis(A3.loch(i, r), 2.4, 0.13))
				w.stoss(ring, 1)
				w.stoss(spritzer, 8)
			elseif A3.um(war, t, A3.GEIST, A3.BUH + 0.14 * i + 0.1) then
				w.setz(platsch, kreis(A3.loch(i + 1, r), 2.4, 0.13))
				w.stoss(ring, 1)
				w.stoss(spritzer, 16)
			end
		end
		if A3.um(war, t, A3.GEIST, A3.BUH + 0.2) then w.stoss(seelen, 24) end
		war = t
		w.menge(seelen, 1 - 0.8 * still)
		local zug = r + (if x < 0 then 0.6 * clamp((x + 3.4) / 3.4, 0, 1) ^ 2 else 0.6 + 0.4 * (1 - (1 - x / 2.7) ^ 2))
		for _, y in lichter do
			local i = y.i
			local scheu = 1.3 * A3.schlag(x - 0.1, 1.6) * weich((x - 0.1) / 0.3)
			w.setz(y.p, kreis(i * PI / 2 - t * 0.35 - zug * ZWEI / 2, 2.1 + 0.6 * sin(t * 0.8 + i * 2) * (1 - still) - 0.5 * still + scheu, 0.7 + 0.5 * sin(t * 1.4 + i * 1.3) * (1 - 0.7 * still) - 0.3 * still + scheu))
		end
		w.leuchte(l, 0.8 + 0.15 * sin(t * 1.7) - 0.5 * still + 1.4 * A3.schlag(x - 0.1, 1.4))
	end)
end
-- ---------- legendär ----------
BAU["Supernova"] = function(w: Bauer)
	local gold, rot, hell = w.f[1], w.f[2], w.f[3]
	local MITTE = V(0, 3.1, 0)
	schein(w, { gold, rot }, 8, 0.28, MITTE)
	-- die Sonne hinter dem Körper: scharfe Scheibe im Strahlenkranz
	local sonne = w.siegel({ breit = 7, f = gold, h = 1.6, schaut = 2, fein = 64, rang = 1, malen = function(st: Stift)
		st.schein(1, rot, 0.45)
		st.punkt(0, 0, 0.52, rot, 0.1)
		st.punkt(0, 0, 0.49, misch(rot, gold, 0.5), 0.1)
		st.punkt(0, 0, 0.44, gold, 0.15)
		st.punkt(0, 0, 0.36, misch(gold, hell, 0.6), 0.25)
		for i = 1, 22 do -- Flecken und Fackeln auf der Scheibe
			local a, r = zuf(i, 1) * ZWEI, 0.08 + 0.38 * math.sqrt(zuf(i, 2))
			st.kapsel(cos(a) * r, sin(a) * r, 0.018 + 0.02 * zuf(i, 3), 0.07 + 0.1 * zuf(i, 4), 180 - math.deg(a), if i % 2 == 0 then rot else hell, 0.35, 0.75)
		end
		st.reif(0.52, 0.014, hell)
		st.reif(0.57, 0.006, gold, 0.25)
	end })
	local kraenze = {}
	for k = 1, 2 do
		table.insert(kraenze, w.siegel({ breit = if k == 1 then 7.8 else 9.6, f = gold, h = 1.5, schaut = 2 + k * 0.08, fein = 40, rang = k, malen = function(st: Stift)
			for i = 1, 22 do
				local a = i / 22 * ZWEI
				local lang = if k == 1 then (if i % 2 == 0 then 0.36 else 0.2) else (if i % 3 == 0 then 0.46 else 0.24)
				local r = (if k == 1 then 0.53 else 0.43) + lang / 2
				st.kapsel(cos(a) * r, sin(a) * r, if k == 1 then 0.045 else 0.02, lang, 90 - math.deg(a), if i % 2 == 0 then hell else gold, 1, 0.15)
			end
		end }))
	end
	fleck(w, { gold, rot }, 7, 0.5)
	BODEN["Supernova"](w)
	-- drei Feuerplaneten auf schrägen Bahnen: Der Einsturz zieht sie heran und macht sie rasend schnell, der Knall schleudert sie weit hinaus
	local BAHN = { W(0.5, 0, 0.35), W(-0.35, 0, -0.5), W(0.15, 0, -0.2) }
	for i, b in BAHN do
		w.band({ f = { hell, gold, rot }, breit = 0.15, leben = 0.7, h = 1.3, kopf = 0.7, kern = C(255, 250, 230), rang = if i == 1 then 2 else 3 }, function(t)
			local x, zug, _, r = A3.nova(t)
			local m = t * (1.2 + i * 0.2) + i * 2.1 + (r + (if x < 0 then 0.5 * clamp((x + 2.4) / 2.4, 0, 1) ^ 2 else 0.5 + 0.5 * (1 - (1 - x / 1.5) ^ 2))) * ZWEI
			return MITTE + b * kreis(m + 0.4 * sin(m), (2.4 + i * 0.25) * (1 - 0.36 * zug) + 0.3 * sin(m), 0), nil, 1 + 0.8 * clamp(zug, 0, 1)
		end)
	end
	-- das Licht stürzt hinein, dann explodiert sie
	local sog = w.quelle({ b = "schein", f = { rot, gold, hell }, r = 80, l = { 0.45, 0.7 }, v = { 5, 7 }, g = { 0, 0.17, 0.08 }, d = { 0.4, 0 }, h = 3.4, lang = { 2.4 }, form = "Sphere", rand = true, ein = true, mass = V(9, 8.4, 9), ort = MITTE, fest = true })
	local knall = w.quelle({ b = "schein", f = { WEISS, gold, rot }, r = 0, l = { 0.45 }, g = { 2, 9, 10 }, d = { 0.1, 0.4, 1 }, h = 1.7, ort = MITTE, fest = true, rang = 2 })
	local stern = w.quelle({ b = "funke", f = { WEISS, hell }, r = 0, l = { 0.35 }, g = { 3, 11, 0 }, d = { 0, 0.1, 1 }, h = 2.4, ort = MITTE, fest = true, rang = 2 })
	local schock = w.quelle({ b = "reif", f = { WEISS, gold, rot }, r = 0, l = { 0.8 }, g = { 1, 15 }, d = { 0, 0.2, 1 }, h = 3, ort = MITTE, fest = true, rang = 2 })
	local schock2 = w.quelle({ b = "welle", f = { WEISS, gold, rot }, r = 0, l = { 0.9 }, g = { 1, 17 }, d = { 0, 0.3, 1 }, h = 2.2, flach = true, ort = V(0, 0.14, 0), fest = true, rang = 2 })
	local splitter = w.quelle({ b = "schein", f = { WEISS, gold, rot }, r = 0, l = { 0.5, 1.1 }, v = { 9, 18 }, g = { 0.26, 0.18, 0 }, d = { 0, 0, 1 }, h = 4, lang = { 3, 1 }, bremse = 1.8, form = "Sphere", rand = true, mass = V(1.4, 1.4, 1.4), ort = MITTE, rang = 2 })
	local glut = glimmen(w, { hell, gold, rot }, 18, 5.4, 4, 0.12, 3.6)
	w.umriss(gold, 0.3)
	local l = w.licht(gold, 13, 1.8)
	local war = math.huge
	w.immer(function(t)
		local x, zug, still = A3.nova(t)
		local rein, schlag = clamp(zug, 0, 1), A3.schlag(x, 1.8)
		if A3.um(war, t, A3.NOVA, A3.KNALL) then
			w.stoss(knall, 1)
			w.stoss(stern, 2)
			w.stoss(schock, 1)
			w.stoss(schock2, 1)
			w.stoss(splitter, 46)
		elseif A3.um(war, t, A3.NOVA, A3.KNALL + 0.3) then -- die Trümmer kommen am Boden an und glühen nach
			w.stoss(glut, 26)
		end
		war = t
		w.menge(sog, if x > -1.9 and x < -0.35 then 0.35 + 0.65 * weich((x + 1.9) / 1.2) else 0)
		w.menge(glut, 1 - 0.8 * rein)
		-- brodelt in Ruhe, bläht sich auf, zittert, wird dunkel, zerplatzt
		local zittert = 0.05 * rein * (1 - still)
		w.leg(sonne, CF(MITTE + V(zittert * sin(t * 51), zittert * sin(t * 63), 0)) * W(0, t * 0.1 + 0.3 * zug, 0))
		w.hell(sonne, (0.9 + 0.06 * sin(t * 2.7) + 0.03 * sin(t * 7) + 0.55 * rein) * (1 - 0.7 * still) + 1.1 * schlag)
		w.leg(kraenze[1], CF(MITTE) * W(0, t * 0.18 + 0.2 * sin(t * 0.7) + 1.1 * zug, 0))
		w.leg(kraenze[2], CF(MITTE) * W(0, -t * 0.12 - 0.2 * sin(t * 0.55) - 1.4 * zug, 0))
		w.hell(kraenze[1], 0.85 + 0.15 * sin(t * 3) - 0.68 * rein + 1.1 * schlag)
		w.hell(kraenze[2], 0.8 + 0.2 * sin(t * 2.1 + 1) - 0.85 * rein + 1.2 * A3.schlag(x - 0.06, 1.8))
		w.leuchte(l, (0.7 + 0.06 * sin(t * 2.7) + 0.55 * rein) * (1 - 0.8 * still) + 1.9 * schlag)
	end)
end
BAU["Drachenfeuer"] = function(w: Bauer)
	local rot, gold, blut = w.f[1], w.f[2], w.f[3]
	local hell = C(255, 236, 180)
	schein(w, { rot, blut }, 6.8, 0.28)
	fleck(w, { rot, blut }, 6.8, 0.5)
	BODEN["Drachenfeuer"](w)
	-- zwei Drachen aus Feuer: der Leib folgt dem Kopf in Schlangenlinien um den Körper. Sie jagen einander, schrauben sich hoch, speien Feuer und stürzen hinab
	local drachen: { any } = {}
	for i = 0, 1 do
		local rang = i + 1
		local zuletzt = -1
		local dort: Vector3 = V(0, 0, 0) -- drei Bänder und der Kopf fragen je Bild nach demselben Ort
		local function bahn(t: number): Vector3
			if t == zuletzt then return dort end
			local x, oben, r = A3.drache(t)
			-- mal lauernd, mal im Schuss; beim Aufstieg eine halbe Runde Schwung dazu
			local a = t * 1.35 + 0.45 * sin(t * 0.9) + i * PI + (r + weich((x + 3) / 3) * 0.55 + weich((x - 1) / 2) * 0.45) * PI
			local wellen = 1 - 0.7 * oben
			local frei = 2.8 + 1.35 * sin(t * 0.7 + i * PI) + 0.26 * wellen * sin(t * 5.6 + i * 2 + 1.5)
			zuletzt = t
			dort = kreis(a, 2.5 + 0.16 * wellen * sin(t * 5.6 + i), frei + (4.7 + 0.12 * sin(t * 3 + i) - frei) * oben)
			return dort
		end
		-- Leib: außen dunkelrot, zur Mitte hin immer heller
		local FORM = { 0.7, 1, 0.95, 0.75, 0.45, 0.05 }
		w.band({ f = { blut, blut, SCHWARZ }, breit = 0.66, leben = 1.7, h = 1, glut = 0.2, w = FORM, d = { 0.15, 0.15, 0.3, 1 }, rang = 3 }, bahn)
		w.band({ f = { rot, rot, blut }, breit = 0.5, leben = 1.65, h = 1.1, glut = 0.5, w = FORM, d = { 0, 0, 0.15, 0.9 }, rang = rang }, bahn)
		w.band({ f = { gold, gold, rot }, breit = 0.24, leben = 1.5, h = 1.1, glut = 0.7, kern = hell, w = FORM, d = { 0, 0.1, 0.3, 1 }, rang = 2 }, bahn)
		-- Rückenkamm: Zacken, die mit dem Leib wandern
		local kamm = {}
		for j = 1, 7 do table.insert(kamm, { j = j, s = w.strahl({ b = "", f = { rot, gold, hell }, breit = { 0.26 - 0.012 * j, 0 }, h = 1.2, d = { 0.05 }, glut = 0.5, rang = 3 }) }) end
		-- der Kopf: gezeichnet, schaut immer in Flugrichtung
		local kopf = w.siegel({ breit = 2.7, f = rot, h = 1.3, schaut = -0.35, fein = 90, spiegel = true, rang = rang, malen = function(st: Stift)
			local k = st.blick
			local dunkel, orange = C(150, 24, 12), C(255, 128, 40)
			local function balken(x: number, y: number, b: number, l: number, grad: number, f: Color3, spitze: number, wurzel: number) st.kapsel(x * k, y, b, l, (90 - grad) * k, f, spitze, wurzel) end
			-- Reißzahn: auf (1) oder ab (-1), leicht nach hinten gebogen, mit Schattenseite
			local function zahn(auf: number, x: number, y: number, gr: number)
				local b, l = gr * 0.36, gr * 0.62 * auf
				local px, py = (x - 0.3 * gr) * k, y + l
				st.dreieck((x - b) * k, y - l * 0.7, x * k, y - l * 0.7, px, py, C(255, 252, 238))
				st.dreieck(x * k, y - l * 0.7, (x + b) * k, y - l * 0.7, px, py, C(214, 196, 168))
			end
			st.schein(0.95, rot, 0.45)
			-- Mähne aus Flammen, nach hinten auslaufend
			for j = 0, 8 do
				local grad = 118 + j * 16
				local lang = 0.5 + 0.22 * zuf(j, 3)
				local a = math.rad(grad)
				balken(-0.3 + cos(a) * lang * 0.5, 0.02 + sin(a) * lang * 0.5, 0.2, lang, grad, if j % 2 == 0 then rot else orange, 1, 0)
				balken(-0.3 + cos(a) * lang * 0.36, 0.02 + sin(a) * lang * 0.36, 0.08, lang * 0.7, grad, gold, 1, 0)
			end
			-- Hörner in drei Bögen
			for h = 0, 1 do
				local x, y, grad = -0.16 - h * 0.13, 0.26 - h * 0.04, 112 + h * 8
				for j = 1, 4 do
					local a, l = math.rad(grad), 0.24
					balken(x + cos(a) * l / 2, y + sin(a) * l / 2, 0.13 - j * 0.026, l + 0.06, grad, if j < 3 then gold else hell, 0, 0)
					x, y, grad = x + cos(a) * l, y + sin(a) * l, grad + 17
				end
			end
			-- Unterkiefer, glühender Rachen, Schädel, Schnauze
			balken(0.24, -0.27, 0.17, 0.78, -24, dunkel, 0, 0)
			balken(0.25, -0.25, 0.09, 0.66, -24, rot, 0, 0)
			st.schein(0.42, gold, 0.1, 0.36 * k, -0.1)
			for j = 0, 2 do zahn(1, 0.28 + j * 0.13, -0.19 - j * 0.055, 0.13) end
			balken(-0.1, 0.04, 0.5, 0.78, 6, dunkel, 0, 0)
			balken(-0.1, 0.06, 0.4, 0.68, 6, rot, 0, 0)
			balken(0.36, 0.1, 0.27, 0.82, -4, dunkel, 0, 0)
			balken(0.36, 0.12, 0.19, 0.74, -4, rot, 0, 0)
			balken(0.36, 0.17, 0.07, 0.62, -4, orange, 0.1, 0.1)
			st.punkt(0.68 * k, 0.16, 0.11, rot)
			st.punkt(0.72 * k, 0.17, 0.035, C(60, 6, 4))
			for j = 0, 3 do zahn(-1, 0.3 + j * 0.125, -0.02 - j * 0.008, if j == 3 then 0.17 else 0.12) end
			-- Schuppen, Wange, Braue, Auge
			for j = 1, 6 do st.reif(0.05, 0.012, orange, 0.25, (-0.34 + 0.085 * j) * k, -0.02 - 0.05 * (j % 2)) end
			balken(-0.12, -0.13, 0.08, 0.36, -10, gold, 0.6, 0.1)
			st.schein(0.2, C(120, 255, 220), 0.25, 0.1 * k, 0.17)
			balken(0.1, 0.16, 0.1, 0.24, -12, C(190, 255, 236), 0, 0)
			balken(0.12, 0.16, 0.035, 0.11, 78, C(20, 30, 20), 0, 0)
			balken(0.08, 0.255, 0.075, 0.42, -18, gold, 0.2, 0)
			-- Bart
			for j = 0, 2 do balken(0.12 - j * 0.12, -0.44, 0.06, 0.4, 250 - j * 12, gold, 1, 0) end
		end })
		local baerte = {}
		for d = -1, 1, 2 do table.insert(baerte, { d = d, s = w.strahl({ b = "", f = { hell, gold, rot }, breit = { 0.05, 0 }, h = 1.4, teile = 12, z = 0.6, rang = 3 }) }) end
		local mund, schwanz = w.punkt(), w.punkt()
		-- Feueratem, Glut am Schwanz
		local atem = w.quelle({ b = "schein", f = { hell, gold, rot, blut }, r = 54, l = { 0.3, 0.55 }, v = { 0.4, 1.8 }, g = { 0.2, 0.5, 0.8, 0 }, d = { 0.3, 0.3, 0.6, 1 }, h = 1.2, streu = 180, auf = 3, an = mund, rang = 3 })
		w.quelle({ b = "schein", f = { gold, rot, blut }, r = 16, l = { 0.35, 0.7 }, v = { 0.6, 1.8 }, g = { 0.4, 0.34, 0 }, d = { 0.4, 0.3, 1 }, h = 1.2, lang = { 0.2, 1.4 }, streu = 26, an = schwanz, rang = 3 })
		-- der Feuerstrahl aus dem Maul in den Boden
		local strahl = w.strahl({ b = "schein", f = { hell, gold, rot }, breit = { 0.9, 2.5 }, h = 2.4, d = { 0 }, glut = 0.8, teile = 12, z = 0.2, rang = 2 })
		table.insert(drachen, { i = i, bahn = bahn, kopf = kopf, kamm = kamm, baerte = baerte, mund = mund, schwanz = schwanz, atem = atem, strahl = strahl })
	end
	flammen(w, { hell, gold, rot }, 5.8, 1.6, 0.55)
	local glut = glimmen(w, { hell, gold, rot }, 20, 5.4, 5, 0.12, 4)
	-- wo das Feuer aufschlägt, rollt es als Flammenring nach außen
	local ring = w.quelle({ b = "schein", f = { hell, gold, rot, blut }, r = 0, l = { 0.5, 0.85 }, v = { 5, 9 }, g = { 0.7, 1.3, 0.9, 0 }, gs = 0.3, d = { 0.15, 0.2, 0.4, 1 }, h = 1.4, glut = 0.8, lang = { 0.4, 1.4 }, streu = 12, bremse = 2.2, form = "Disc", rand = true, mass = V(5.8, 0.1, 5.8), ort = V(0, 0.35, 0), rang = 2 })
	w.umriss(rot, 0.3)
	local l = w.licht(rot, 12, 1.6)
	local war = math.huge
	w.immer(function(t)
		local x = A3.drache(t)
		if A3.um(war, t, A3.DRACHE, A3.SPEIT + 0.14) then
			w.stoss(ring, 34)
			w.stoss(glut, 26)
		elseif A3.um(war, t, A3.DRACHE, A3.SPEIT + 0.6) then
			w.stoss(ring, 22)
		end
		war = t
		-- Feuer: schießt heraus, flackert, reißt ab
		local feuer = if x > 0 and x < 1.35 then min(1, x / 0.1) * (1 - weich((x - 0.95) / 0.4)) else 0
		local laedt = if x < 0 then weich((x + 1.1) / 1.1) else 0
		for _, d in drachen do
			local i = d.i
			local p = d.bahn(t)
			local vor = (d.bahn(t + 0.03) - p).Unit
			local seit = vor:Cross(V(0, 1, 0)).Unit
			-- vor dem Feuer reißt er den Kopf hoch, dann stößt er ihn hinab
			local nick = V(0, 0.35 * laedt - 0.45 * feuer, 0)
			w.leg(d.kopf, CF(p + vor * 0.3 + nick), vor + V(0, 0.7 * laedt - 0.95 * min(1, feuer), 0))
			w.hell(d.kopf, 0.95 + 0.06 * sin(t * 3 + i) + 0.35 * laedt + 0.6 * feuer)
			-- Kamm: Jede Zacke sitzt ein Stück weiter hinten auf derselben Bahn
			local vorn = d.bahn(t - 0.14)
			local naechster = vorn
			for _, y in d.kamm do
				-- jeder zweite Ort liegt in der Mitte zwischen seinen Nachbarn: spart die halbe Rechnerei und ist nicht zu sehen
				local q = naechster
				if y.j % 2 == 1 then
					naechster = d.bahn(t - 0.24 - y.j * 0.1)
					q = vorn:Lerp(naechster, 0.5)
				end
				local ri = (vorn - q).Unit
				vorn = q
				local quer = ri:Cross(V(0, 1, 0))
				local hoch = quer:Cross(ri).Unit
				local gr = 1 - y.j * 0.07
				w.zieh(y.s, q + hoch * (0.16 * gr), q - ri * 0.2 + hoch * (0.2 + (0.36 + 0.16 * laedt) * gr))
			end
			local maul = p + vor * 1.2 + nick
			for _, y in d.baerte do
				w.zieh(y.s, maul - vor * 0.25, maul - vor * 1.15 + seit * (y.d * (0.6 + 0.2 * sin(t * 4 + y.d))) - V(0, 0.3 + 0.25 * sin(t * 3.4 + i), 0), vor * 0.5 + seit * (y.d * 0.4), -vor * 0.6 - V(0, 0.2, 0))
			end
			w.setz(d.mund, maul)
			w.setz(d.schwanz, d.bahn(t - 1.5))
			-- in Ruhe schnaubt er nur kurz; vor dem Feuer sammelt sich Glut im Maul
			w.menge(d.atem, if feuer > 0 then 1.4 elseif laedt > 0 then 0.3 + 0.7 * laedt elseif sin(t * 1.9 + i * 2.4) > 0.86 then 0.6 else 0)
			w.stark(d.strahl, feuer * (1 + 0.18 * sin(t * 41 + i * 2)))
			if feuer > 0 then
				local ziel = maul + V(vor.X * 1.1, 0, vor.Z * 1.1)
				-- die weichen Enden des Strahls stecken im Kopf und im Boden: Man sieht nur seine volle Mitte
				w.zieh(d.strahl, maul - vor * 0.6 + V(0, 0.4, 0), V(ziel.X, -1, ziel.Z), vor * 1.1, V(0.3 * sin(t * 19 + i), -1.6, 0.3 * sin(t * 23 + i)))
			end
		end
		local brennt = if x > 0.1 then weich((x - 0.1) / 0.1) * max(0, 1 - max(0, x - 1) / 1.5) else 0
		w.leuchte(l, 0.8 + 0.12 * sin(t * 12) * sin(t * 7) + 0.3 * laedt + 1.3 * brennt)
	end)
end

return { BAU = BAU, BODEN = BODEN }
