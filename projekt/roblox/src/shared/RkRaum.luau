--!strict
-- Raketenfeld: was in den Räumen steht – je Basis Raketenlager, Kommandoraum, Funkraum, Werkstatt und Schlafraum, dazu der Hof und die Häuser im Dorf.
-- Werkzeuge und Farben aus RkBau.luau, Maße aus shared/RkFeld.luau. Gezeichnet wird die linke Seite, B.seite(1) spiegelt.
-- Jeder Raum hat einen Blickfang: Rakete auf dem Wagen, leuchtender Kartentisch, Funkwand, halber Roboter am Kran, Ladebetten.
local B = require(script.Parent.RkBau)

local R = {}
local W3 = CFrame.Angles
local PI = math.pi
local c = Color3.fromRGB
local BEIDE = { -1, 1 }
-- In den Räumen ist es heller als draußen: hellere Töne und glatter Lack statt Metall (Metall spiegelt nur die dunkle Umgebung). So reicht die eine schwache Lampe
local f = table.clone(B.F)
f.DUNKEL, f.STAHL, f.PLANE2, f.BRETT, f.BRETT2, f.ROSTIG, f.METALL = c(124, 128, 136), c(158, 164, 172), c(132, 134, 104), c(172, 134, 92), c(158, 124, 88), c(166, 104, 74), f.GLATT
local k, w, l, q, kugel, zu, ton = B.k, B.w, B.l, B.q, B.kugel, B.zu, B.ton
local FEST: B.Mehr = { f = true }
local WEG: B.Mehr = { f = true, weg = true } -- steht auch der Wegsuche im Weg
local FEIN: B.Mehr = { n = "Feinheit" }
local GRUEN, BLAU, ROT, PAPIER = c(120, 230, 140), c(120, 200, 255), c(255, 92, 70), c(206, 194, 162)

-- Deckenleuchte mit der einen Lampe des Raums
local function leuchte(x: number, y: number, z: number, farbe: Color3, hell: number)
	k(5, 0.3, 1.2, x, y, z, f.DUNKEL, f.METALL)
	B.licht(k(4.6, 0.14, 0.8, x, y - 0.2, z, farbe, f.NEON), farbe, hell, 16)
end
-- Regal (dreh 0 = Rücken nach Süden, π = nach Norden, −π/2 = nach Westen): Rahmen, drei Böden, bunte Kisten
local function regal(x: number, z: number, lang: number, dreh: number, h: number)
	B.ort(CFrame.new(x, 0, z) * W3(0, dreh, 0))
	k(lang, h, 1.5, 0, h / 2, 0.15, f.DUNKEL, f.METALL, WEG) -- fester Kern; Rahmen, Böden und Kistenreihen schauen nur eine Handbreit heraus
	for _, e in BEIDE do k(0.3, h + 0.1, 2, e * (lang / 2 - 0.1), h / 2, 0, f.STAHL, f.METALL) end
	k(lang, 0.24, 2, 0, h, 0, f.STAHL, f.METALL)
	for i = 0, 2 do
		local y = 0.5 + i * (h - 0.8) / 2.4
		k(lang - 0.4, 0.24, 1.9, 0, y, -0.05, f.BRETT, f.HOLZ)
		-- je Boden zwei Kistenreihen, davor Deckel und Griffe
		local teil = lang * (0.3 + zu() * 0.25)
		for j, q in { { -lang / 2 + 0.4, -lang / 2 + 0.4 + teil }, { -lang / 2 + 0.7 + teil, lang / 2 - 0.4 } } do
			local a, b, m = 1 + zu() * 0.7, q[2] - q[1], (q[1] + q[2]) / 2
			k(b, a, 0.5, m, y + 0.12 + a / 2, -0.62, ton(if (i + j) % 3 == 0 then f.PLANE2 elseif (i + j) % 3 == 1 then f.ROSTIG else f.BRETT2), if (i + j) % 3 == 1 then f.ROST else f.METALL)
			local n = math.max(1, math.floor(b / 1.4 + 0.5))
			for v = 1, n do k(b / n - 0.12, a - 0.14, 0.12, q[1] + b * (v - 0.5) / n, y + 0.12 + a / 2, -0.88, ton(if (v + i) % 2 == 0 then f.PLANE else f.BRETT, 0.3), f.METALL, if v % 2 == 0 then FEIN else nil) end
		end
	end
	B.ort(CFrame.new())
end
local function hocker(x: number, z: number)
	w(1.3, 1.9, x, 0.95, z, f.PLANE2, f.ROST, FEST) -- ein umgedrehtes Fass mit Holzdeckel
	w(1.6, 0.26, x, 2, z, f.BRETT, f.HOLZ)
	for i = 0, 1 do w(1.42, 0.14, x, 0.5 + i * 0.8, z, f.DUNKEL, f.METALL, FEIN) end
end

local function lager()
	-- Rakete auf dem Verladewagen: der Blickfang; an der Rückwand steht das Lager aus Raketen.luau
	local x, z = -333, -12
	k(12, 0.6, 3, x, 1.5, z, f.GELB, f.METALL, WEG)
	k(10.6, 0.9, 2.4, x, 0.75, z, f.DUNKEL, f.METALL, FEST)
	for _, a in BEIDE do for _, e in BEIDE do l(1.5, 0.5, x + a * 4.4, 0.75, z + e * 1.5, f.SCHWARZ, f.GLATT) end end
	q(2.2, 10, x - 0.4, 3, z, f.HELL, f.METALL, FEST)
	q(2.26, 1.1, x + 1.8, 3, z, B.team(), f.GLATT)
	q(2.26, 0.5, x - 2.6, 3, z, f.DUNKEL, f.GLATT)
	kugel(2.2, x + 4.6, 3, z, B.team(), f.METALL, FEST)
	for i = 0, 3 do k(1.8, 0.16, 3.8, x - 4.6, 3, z, f.DUNKEL, f.METALL, { f = true, r = W3(i * PI / 4, 0, 0) }) end
	for _, a in BEIDE do k(0.6, 1, 2.6, x + a * 3, 2.1, z, f.DUNKEL, f.METALL) end
	-- Portalkran unter der Decke mit Kette und Haken
	k(1, 1.2, 38, -326, 11.2, 0, f.GELB, f.METALL, FEST)
	k(2.4, 1, 2, -326, 10.2, 5, f.DUNKEL, f.METALL, FEST)
	w(0.16, 3.4, -326, 8.2, 5, f.SCHWARZ, f.METALL, FEST)
	k(0.9, 0.7, 0.4, -326, 6.4, 5, f.GELB, f.METALL, FEST)
	-- Gestelle mit Granatenhüllen und Kisten an der Rückwand, links und rechts vom Lagerblock
	for _, e in BEIDE do
		regal(-347.6, e * 14.4, 9, -PI / 2, 7)
		for i = 0, 2 do w(1.5, 4.4, -321.6, 2.2, e * (15.6 + i * 1.7), if i == 1 then B.team() else f.PLANE2, f.METALL, WEG); w(1.1, 0.5, -321.6, 4.6, e * (15.6 + i * 1.7), f.GELB, f.METALL) end
	end
	for i = 0, 7 do k(1.1, 0.04, 2.6, -319.5, 0.13, -9 + i * 2.6, if i % 2 == 0 then f.GELB else f.SCHWARZ, f.GLATT) end
	k(6, 0.05, 0.4, -330, 0.13, -8, f.GELB, f.GLATT)
	k(6, 0.05, 0.4, -330, 0.13, -16, f.GELB, f.GLATT)
	k(3, 2.2, 3, -339, 1.1, 14, f.BRETT, f.HOLZ, WEG)
	k(2.4, 1.6, 2.4, -339.2, 3, 14.2, f.PLANE2, f.METALL, FEST)
	leuchte(-334, 12.85, 4, f.WARM, 0.6)
end

local function kommando()
	-- Kartentisch mit leuchtendem Relief des Schlachtfelds
	local x, z = -294, -65
	k(11, 0.5, 6.4, x, 3, z, f.DUNKEL, f.METALL, WEG)
	k(7, 2.8, 3.6, x, 1.4, z, f.STAHL, f.METALL, FEST)
	k(10.2, 0.12, 5.6, x, 3.3, z, c(56, 84, 72), f.GLATT)
	for i = 0, 8 do
		local a = -4.4 + i * 1.1
		k(0.7, 0.3 + (i * 7 % 5) * 0.09, 0.7 + zu(), x + a, 3.42, z + math.sin(i * 1.7) * 1.8, ton(c(110, 128, 88), 0.3), f.GLATT, if i % 2 == 0 then FEIN else nil)
	end
	k(9.4, 0.06, 0.14, x, 3.4, z - 1.4, GRUEN, f.NEON)
	k(9.4, 0.06, 0.14, x, 3.4, z + 1.7, GRUEN, f.NEON)
	kugel(0.6, x - 4.2, 3.55, z, ROT, f.NEON)
	kugel(0.6, x + 4.2, 3.55, z, BLAU, f.NEON)
	for _, e in BEIDE do hocker(x + e * 3.4, z + 5) end
	-- Bildschirmwand im Norden: große Tafel, kleine Schirme, Pult
	k(9, 3.6, 0.3, x, 7.4, -77.85, f.SCHWARZ, f.METALL)
	k(8.4, 3, 0.1, x, 7.4, -77.68, c(24, 60, 66), f.NEON)
	for i = 0, 5 do k(0.2, 0.5 + (i * 5 % 4) * 0.5, 0.06, x - 3.4 + i * 1.3, 6.8 + (i % 3) * 0.3, -77.6, if i % 2 == 0 then GRUEN else BLAU, f.NEON, if i > 3 then FEIN else nil) end
	k(20, 2.6, 2, x, 1.3, -76.6, f.DUNKEL, f.METALL, WEG)
	k(20, 0.3, 2.6, x, 2.7, -76.2, f.STAHL, f.METALL, FEST)
	for i = -3, 3 do
		if i == 0 then continue end
		k(2, 1.5, 0.3, x + i * 2.8, 3.7, -76.9, f.SCHWARZ, f.METALL, FEST)
		k(1.7, 1.2, 0.08, x + i * 2.8, 3.7, -76.7, if i % 2 == 0 then c(30, 90, 60) else c(30, 66, 96), f.NEON)
		k(1.4, 0.1, 0.7, x + i * 2.8, 2.9, -75.6, f.HELL, f.GLATT, FEIN)
	end
	-- Aktenschränke, Landkarte an der Westwand, Fahne des Teams
	for i = 0, 2 do
		k(2, 4.4, 2, -309, 2.2, -72 + i * 2.2, ton(f.PLANE2), f.METALL, WEG)
		for j = 0, 2 do k(0.08, 0.16, 0.8, -307.95, 1 + j * 1.3, -72 + i * 2.2, f.HELL, f.METALL, FEIN) end
	end
	k(0.16, 4.4, 7, -310.4, 6, -59, PAPIER, f.GLATT)
	for i = 0, 4 do k(0.06, 0.2, 1.4 + zu() * 2, -310.28, 4.6 + i * 0.7, -61 + zu() * 4, if i == 2 then B.team() else f.SCHLAMM, f.GLATT, { r = W3(zu() - 0.5, 0, 0) }) end
	k(0.14, 5, 3, -277.6, 7, -56, B.team(), f.STOFF)
	k(0.1, 1.4, 1.4, -277.72, 7.4, -56, f.HELL, f.GLATT, { r = W3(PI / 4, 0, 0) })
	-- (an der Ostwand:) Panzerschrank
	k(2.6, 5, 3, -279, 2.5, -75, f.STAHL, f.METALL, WEG)
	q(1.4, 0.2, -280.4, 3, -75, f.DUNKEL, f.METALL)
	leuchte(x, 10.85, -62, f.WARM, 0.6)
end

local function funk()
	-- Funkwand: Schränke mit Spulen, Zeigern und Lämpchen
	for i = 0, 3 do
		local x = -262.6 + i * 3.4
		if i == 1 or i == 2 then
			k(3.1, 4.8 - 1.6, 2, x, 1.6, -76.6, ton(f.PLANE2, 0.1), f.METALL, WEG)
		else
			k(3.1, 8, 2, x, 4, -76.6, ton(f.PLANE2, 0.1), f.METALL, WEG)
			for _, e in BEIDE do l(1.2, 0.2, x + e * 0.7, 6.4, -75.5, f.HELL, f.METALL); l(0.4, 0.3, x + e * 0.7, 6.4, -75.45, f.SCHWARZ, f.METALL, FEIN) end
			k(2.2, 0.7, 0.1, x, 4.8, -75.55, c(255, 190, 90), f.NEON)
		end
		for j = 0, 3 do k(0.24, 0.24, 0.1, x - 0.9 + j * 0.6, 2.7, -75.55, if (i + j) % 3 == 0 then ROT else GRUEN, f.NEON) end
		k(2.4, 0.9, 0.1, x, 1.6, -75.56, f.SCHWARZ, f.GLATT)
	end
	k(4, 1.4, 1.2, -257.5, 4, -76.2, f.DUNKEL, f.METALL, FEST)
	k(3.4, 0.9, 0.08, -257.5, 4, -75.56, GRUEN, f.NEON)
	-- Tisch mit Mikrofon, Kopfhörern und Block
	k(9, 0.4, 2.8, -246.5, 2.8, -66, f.BRETT, f.HOLZ, WEG)
	for _, e in BEIDE do k(0.4, 2.6, 2.4, -246.5 + e * 4, 1.3, -66, f.BRETT2, f.HOLZ, FEST) end
	k(2.6, 1.5, 1.4, -248.5, 3.75, -65.6, f.DUNKEL, f.METALL, FEST)
	k(1.6, 0.5, 0.1, -248.5, 4, -66.34, c(255, 190, 90), f.NEON)
	w(0.12, 0.3, -245.9, 3.1, -66.4, f.SCHWARZ, f.METALL)
	kugel(0.4, -245.9, 3.35, -66.4, f.SCHWARZ, f.METALL)
	k(1.2, 0.08, 1.5, -244.1, 3.05, -66, PAPIER, f.GLATT)
	hocker(-246.5, -69.2)
	-- Kabeltrommel und aufgeschossenes Kabel
	q(3.4, 0.4, -243.4, 1.7, -75.4, f.BRETT, f.HOLZ, WEG)
	q(3.4, 0.4, -245.6, 1.7, -75.4, f.BRETT, f.HOLZ, WEG)
	q(2.4, 1.8, -244.5, 1.7, -75.4, f.SCHWARZ, f.GLATT, FEST)
	for i = 0, 2 do w(2.6 - i * 0.5, 0.2, -263.6, 0.12 + i * 0.14, -59.4, f.SCHWARZ, f.GLATT) end
	-- Kabelbahn unter der Decke; auf dem Dach die Schüssel
	k(24, 0.16, 1.2, -253.5, 9.8, -72, f.DUNKEL, f.METALL)
	for i = 0, 2 do q(0.16, 24, -253.5, 9.92, -72.4 + i * 0.4, if i == 1 then ROT else f.SCHWARZ, f.GLATT, FEIN) end
	w(0.9, 4, -248, 12.6, -70, f.STAHL, f.METALL, FEST)
	w(6.4, 0.5, -248, 15, -70, f.HELL, f.METALL, { f = true, r = W3(0.7, 0, 0.3) })
	w(5, 0.3, -248.1, 15.24, -69.8, f.GRAU2, f.METALL, { r = W3(0.7, 0, 0.3) })
	w(0.2, 3, -248.4, 16.4, -68.9, f.DUNKEL, f.METALL, { f = true, r = W3(0.7, 0, 0.3) })
	kugel(0.7, -248.9, 17.6, -68, ROT, f.NEON, FEST)
	leuchte(-253, 9.85, -66, c(190, 230, 255), 0.6)
end

local function werkstatt()
	-- Hebebühne mit halbem Roboter: Rumpf am Kran, ein Arm fehlt, die Beine liegen daneben
	local x, z = -291, 66
	k(8, 0.4, 8, x, 0.2, z, f.DUNKEL, f.METALL)
	for i = 0, 3 do k(7.6, 0.06, 0.5, x, 0.44, z - 3 + i * 2, if i % 2 == 0 then f.GELB else f.SCHWARZ, f.GLATT) end
	k(0.9, 11, 0.9, x - 4.4, 5.5, z + 3.4, f.GELB, f.METALL, WEG)
	k(0.9, 11, 0.9, x + 4.4, 5.5, z + 3.4, f.GELB, f.METALL, WEG)
	k(9.8, 1, 1, x, 10.6, z + 3.4, f.GELB, f.METALL, FEST)
	k(1, 0.8, 4, x, 10.4, z + 1.6, f.GELB, f.METALL, FEST)
	w(0.18, 2.6, x, 8.8, z, f.SCHWARZ, f.METALL, FEST)
	k(3, 3, 2, x, 5.8, z, B.team():Lerp(f.STAHL, 0.45), f.METALL, WEG)
	k(1.6, 0.9, 0.14, x, 6.1, z - 1.04, f.SCHWARZ, f.GLATT)
	k(0.9, 0.24, 0.1, x, 6.1, z - 1.12, c(255, 190, 90), f.NEON)
	k(1.7, 1.3, 1.5, x, 8, z, f.HELL, f.METALL, FEST)
	for _, e in BEIDE do k(0.4, 0.3, 0.1, x + e * 0.4, 8.1, z - 0.78, if e < 0 then BLAU else f.SCHWARZ, f.NEON) end
	k(0.8, 2.8, 0.8, x - 2, 5.6, z, f.STAHL, f.METALL, FEST)
	kugel(0.9, x + 1.7, 6.9, z, f.DUNKEL, f.METALL, FEST)
	for i = 0, 2 do w(0.1, 0.6, x - 0.6 + i * 0.6, 4.05, z, if i == 1 then ROT else f.SCHWARZ, f.GLATT, FEIN) end
	for _, e in BEIDE do k(0.9, 0.9, 2.8, x + 3.2, 0.9, z + e * 1.2, f.STAHL, f.METALL, { f = true, r = W3(0, e * 0.3, 0) }) end
	-- Werkbank an der Südwand mit Schraubstock, Lochwand, Zahnrädern
	k(20, 0.5, 2.6, -292, 3, 76.6, f.BRETT, f.HOLZ, WEG)
	for i = -2, 2 do k(0.6, 2.8, 2.2, -292 + i * 4.8, 1.4, 76.6, f.DUNKEL, f.METALL, FEST) end
	k(1.6, 1, 1.2, -298, 3.7, 76.2, f.STAHL, f.METALL, FEST)
	k(2.6, 1.1, 1.4, -288, 3.8, 76.6, ROT:Lerp(f.SCHWARZ, 0.3), f.METALL, FEST)
	k(1.4, 0.4, 1, -293, 3.4, 76.2, f.ROSTIG, f.ROST, { r = W3(0, 0.4, 0) })
	k(4.8, 3.4, 0.2, -292.5, 7.4, 77.8, f.BRETT2, f.HOLZ)
	for i = 0, 4 do k(0.3, 1.2 + (i % 2) * 0.8, 0.16, -294.3 + i * 0.9, 7.4, 77.6, f.HELL, f.METALL, if i % 2 == 1 then FEIN else nil) end
	for i, g in { 3.2, 2.2, 1.5 } do
		q(g, 0.3, -310.35, 4 + i * 1.6, 61 + i * 2.6, ton(f.ROSTIG), f.ROST)
		q(g * 0.4, 0.4, -310.28, 4 + i * 1.6, 61 + i * 2.6, f.DUNKEL, f.METALL, FEIN)
	end
	regal(-309.4, 73, 7, -PI / 2, 6)
	-- Motorblock auf Bock, Reifenstapel, Schweißgerät
	k(3.4, 2.4, 2.4, -304, 2.6, 57, f.STAHL, f.METALL, WEG)
	k(3, 1.4, 2, -304, 0.7, 57, f.ROSTIG, f.ROST, FEST)
	for i = -1, 1 do w(0.6, 0.6, -304 + i, 3.95, 57, f.ROSTIG, f.ROST) end
	for i = 0, 2 do w(3, 0.9, -276.6, 0.5 + i * 0.9, 76, f.SCHWARZ, f.GLATT, WEG) end
	w(1.3, 4.2, -276, 2.1, 56, c(70, 120, 190), f.METALL, WEG)
	w(1.3, 4.2, -277.6, 2.1, 55, c(190, 80, 60), f.METALL, WEG)
	leuchte(-291, 11.85, 60, f.WARM, 0.6)
end

local function schlaf()
	-- Ladebetten: Roboter schlafen nicht, sie laden. Doppelbetten mit Stecker, Anzeige und Decke
	for i = 0, 3 do
		local x = if i < 2 then -260.4 else -243.6
		local z = if i % 2 == 0 then 75 else 58.8
		if i == 1 then x, z = -260.6, 58.8 end
		for _, e in BEIDE do
			k(3.6, 6, 0.16, x, 3.1, z + e * 3, f.PLANE2, f.METALL, FEST)
			for _, a in BEIDE do k(0.4, 6.4, 0.4, x + a * 1.7, 3.2, z + e * 3, f.DUNKEL, f.METALL) end
		end
		k(3.6, 0.5, 6, x, 1.6, z, f.STAHL, f.METALL, WEG)
		k(3.4, 0.5, 5.8, x, 4.9, z, f.STAHL, f.METALL, FEST)
		for _, y in { 2.05, 5.35 } do
			k(3.2, 0.4, 4.2, x, y, z - 0.7, ton(if i % 2 == 0 then f.PLANE else c(96, 84, 74)), f.STOFF)
			k(2.4, 0.5, 1.2, x, y + 0.05, z + 2.1, PAPIER, f.STOFF)
			k(1.2, 0.4, 0.16, x, y + 0.6, z + 2.86, if y > 3 then GRUEN else c(255, 190, 90), f.NEON)
		end
	end
	-- Spinde in Teamfarbe, Ofen in der Mitte mit Rohr, Tisch mit Spielsteinen, Teppich
	for i = 0, 3 do
		k(1.9, 6, 1.6, -250.6 + i * 2 - 3, 3, 77.2, ton(B.team():Lerp(f.STAHL, 0.6)), f.METALL, WEG)
		k(0.16, 0.8, 0.1, -250 + i * 2 - 3, 3.2, 76.36, f.HELL, f.METALL, FEIN)
	end
	k(7, 0.06, 5, -252, 0.14, 67.4, B.team():Lerp(f.SCHWARZ, 0.45), f.STOFF)
	w(2.4, 3, -252, 1.7, 68, f.ROSTIG, f.ROST, WEG)
	w(0.7, 6.4, -252, 6.4, 68, f.DUNKEL, f.METALL, FEST)
	k(1.2, 0.8, 0.2, -252, 1.7, 66.76, c(255, 140, 60), f.NEON)
	hocker(-248.6, 66.4)
	hocker(-255, 70)
	k(2, 0.2, 2, -248.4, 2.4, 70.6, f.BRETT, f.HOLZ, WEG)
	k(0.5, 2.3, 0.5, -248.4, 1.15, 70.6, f.BRETT2, f.HOLZ, FEST)
	for i = 0, 3 do k(0.3, 0.2, 0.5, -249 + i * 0.4, 2.6, 70.2 + (i % 2) * 0.6, f.HELL, f.GLATT, FEIN) end
	-- Bilder an der Wand
	for i = 0, 2 do
		k(0.1, 1.6, 1.3, -262.4, 7.4, 57.7 + i * 1.6, PAPIER, f.GLATT)
		k(0.08, 0.8, 0.8, -262.32, 7.4, 57.7 + i * 1.6, if i == 1 then B.team() else f.ROSTIG, f.GLATT, { r = W3(if i == 1 then 0 else 0.3, 0, 0) })
	end
	leuchte(-252, 9.85, 63, c(255, 196, 120), 0.6)
end

local function hof()
	-- Betonwege, Rohre an den Hauswänden, Zaun aus Rohr am Schacht, Wegweiser in Teamfarbe (ohne Schrift)
	k(24, 0.05, 8, -223, 0.05, 0, f.GRAU2, f.BETON)
	for _, e in BEIDE do
		k(44, 0.05, 7, -257, 0.05, e * 36, f.GRAU2, f.BETON)
		k(7, 0.05, 40, -271.5, 0.045, e * 58, f.GRAU2, f.BETON)
		k(30, 0.05, 7, -303, 0.045, e * 30, f.GRAU2, f.BETON)
		-- Torpfosten mit Lampe und gestreiftem Schlagbaum, der offen steht
		for _, z in { 10.5, 48, 57 } do
			k(2, 9.4, 2, -234.75, 4.7, e * (z + (if z == 57 then 1.5 elseif z == 48 then -1.5 else 1.5)), f.GRAU, f.BETON, FEST)
			k(1.2, 0.5, 1.2, -234.75, 9.62, e * (z + (if z == 48 then -1.5 else 1.5)), B.team(), f.NEON)
		end
		k(0.5, 8, 0.5, -232.6, 6.4, e * 12.6, f.HELL, f.METALL, { f = true, r = W3(e * 0.2, 0, 0) })
		for i = 0, 2 do k(0.56, 1.1, 0.56, -232.6, 4 + i * 2.3, e * (12.15 + i * 0.47), ROT, f.GLATT, { r = W3(e * 0.2, 0, 0) }) end
		-- Kistenlager und Treibstofftanks hinter den Häusern
		q(5, 12, -334, 3.4, e * 46, f.PLANE2, f.ROST, WEG)
		q(5.1, 0.6, -331, 3.4, e * 46, B.team(), f.GLATT)
		for _, a in BEIDE do k(1, 1.6, 4.4, -334 + a * 4, 0.8, e * 46, f.GRAU2, f.BETON, FEST) end
		q(0.4, 12, -334, 5.95, e * 46, f.DUNKEL, f.METALL)
		-- Strommast
		w(0.9, 15, -315, 7.5, e * 28, f.BRETT2, f.HOLZ, WEG)
		k(0.4, 0.4, 5, -315, 13.6, e * 28, f.BRETT2, f.HOLZ, FEST)
		for i = -1, 1 do w(0.3, 0.6, -315, 14, e * 28 + i * 2, f.HELL, f.GLATT, FEIN) end
	end
	-- Rohre vom Lager zum Schacht
	for _, e in BEIDE do q(0.55, 11, -312, 0.3, e * 4.4, f.STAHL, f.METALL) end
end

-- Häuser im Dorf: einmal wohnte hier jemand
local function dorf()
	B.moebel = true
	-- a: Laden für Ersatzteile
	k(9, 3.4, 1.8, -181, 1.7, 141.5, f.BRETT, f.HOLZ, WEG)
	k(9.4, 0.3, 2.2, -181, 3.5, 141.5, f.BRETT2, f.HOLZ, FEST)
	k(2, 1.4, 1.2, -178.6, 4.3, 141.5, ROT:Lerp(f.SCHWARZ, 0.35), f.METALL, FEST)
	regal(-185, 137.4, 8, PI, 6.4)
	-- b: großer Saal mit umgestürztem Tisch und Klavierwalze
	k(6, 4.6, 2.2, -127, 2.3, 197.4, c(124, 86, 62), f.HOLZ, WEG)
	k(5.4, 0.4, 1, -127, 2.8, 195.9, f.HELL, f.GLATT, FEST)
	for i = 0, 5 do k(0.3, 0.14, 0.6, -129 + i * 0.8, 3.06, 196, f.SCHWARZ, f.GLATT, FEIN) end
	k(6, 3, 0.4, -141, 1.6, 191, f.BRETT, f.HOLZ, { f = true, weg = true, r = W3(0.3, 0, 0) })
	hocker(-137.6, 187.4)
	hocker(-144.4, 194)
	k(9, 0.06, 6, -136, 0.13, 189, c(120, 60, 50), f.STOFF)
	-- d: Küche der Blechleute: Herd, Regal, Tisch
	k(3, 3.2, 2.6, -72, 1.6, 196.4, f.DUNKEL, f.METALL, WEG)
	w(0.8, 7.6, -72, 7, 197, f.ROSTIG, f.ROST, FEST)
	k(1.6, 0.9, 0.1, -72, 1.7, 195.04, c(255, 140, 60), f.NEON)
	regal(-59, 197.2, 8, 0, 6)
	k(5, 0.4, 3, -61, 2.7, 186, f.BRETT, f.HOLZ, WEG)
	for _, e in BEIDE do k(0.4, 2.5, 2.6, -61 + e * 2, 1.25, 186, f.BRETT2, f.HOLZ, FEST) end
	hocker(-61, 189)
	B.moebel = false
	-- Straßenlaternen, Gartenzäune, Wäscheleine mit wehenden Planen
	for _, x in { -198, -158, -112, -80, -30 } do
		w(0.6, 9, x, 4.5, 174.5, f.DUNKEL, f.METALL, WEG)
		k(2, 0.3, 0.3, x + 0.8, 9, 174.5, f.DUNKEL, f.METALL, FEST)
		k(1, 0.7, 1, x + 1.8, 8.6, 174.5, f.WARM, f.NEON, FEST)
	end
	for _, d in { { -160, 176, 5 }, { -84, 176, 4 }, { -177, 158, 4 }, { -44, 152, 4 } } do
		for i = 0, d[3] do k(0.4, 2.6, 0.4, d[1] + i * 1.6, 1.3, d[2], ton(f.BRETT2), f.HOLZ, FEST) end
		k(d[3] * 1.6, 0.4, 0.3, d[1] + d[3] * 0.8, 1.9, d[2], f.BRETT, f.HOLZ, WEG)
	end
	for _, x in { -162, -154 } do w(0.4, 6, x, 3, 140, f.BRETT2, f.HOLZ, WEG) end
	k(8, 0.08, 0.08, -158, 5.9, 140, f.SCHWARZ, f.GLATT, { frei = true }).Name = "Waesche" -- (die Leine: über den Köpfen)
	for i = 0, 2 do
		-- die Tücher hängen auf Kopfhöhe: Man geht hindurch (im Wegenetz ist dort frei; mit festen Tüchern blieb ein Bot davor stehen)
		local t = k(1.8, 2.4, 0.1, -160.4 + i * 2.4, 4.7, 140, ton(if i == 1 then B.team() else PAPIER, 0.2), f.STOFF, { f = true, frei = true, r = W3((i - 1) * 0.12, 0, 0) })
		t.Name, t.CanCollide, t.CanQuery = "Waesche", false, false
	end
	-- Zelte: Feldbetten und Kisten an den Wänden
	for _, z in { -138, -171 } do
		for _, e in BEIDE do
			k(2.4, 0.4, 5.6, -214.5 + e * 6.6, 1.5, z, f.PLANE2, f.STOFF, WEG)
			for _, a in BEIDE do k(2.4, 1.3, 0.3, -214.5 + e * 6.6, 0.65, z + a * 2.5, f.DUNKEL, f.METALL, FEST) end
			k(2, 0.4, 1.1, -214.5 + e * 6.6, 1.85, z + 2.1, PAPIER, f.STOFF)
		end
		B.licht(k(0.5, 0.5, 0.5, -214.5, 6.35, z, f.WARM, f.NEON), f.WARM, 0.45, 14, true)
	end
end

function R.einrichten()
	for s = 0, 1 do
		B.seite(s)
		B.ort(CFrame.new())
		B.saeen(1200)
		B.moebel = true
		lager()
		kommando()
		funk()
		werkstatt()
		schlaf()
		B.moebel = false
		hof()
		dorf()
	end
end

return R
