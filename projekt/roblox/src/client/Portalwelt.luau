--!strict
-- Portalwelt: das Reiseziel im Riss. Jede Kartenwelt ist eine Handvoll Umrisse in drei Entfernungen, die am Grund des Wirbels stehen und nach hinten im Dunst
-- verblassen – wie die gemalten Kulissen in alten Filmen. Seit der fünften Fassung (02.01.) gehört die Mitte dem Wirbel und dem Motiv der Spielart: Die Umrisse sind auf
-- die untere Hälfte gestaucht (W.FLACH), und die hohen schwarzen Pfosten am Rand fallen weg (W.auswahl). Portalbild schiebt die Entfernungen gegeneinander, wenn man daran vorbeigeht: Das Auge sieht eine weite Landschaft.
-- Die Farben kommen von der Spielart (Portalstoff: himmel), nur die Lichter darin (a, b) von der Karte: So erkennt man von fern die Spielart und von nah die Karte.
-- Ein Schattenriss: { Entfernung 1 fern … 3 nah, Form, x, y, Breite, Höhe, Drehung in Grad, Ton }
--   Form: b Kasten · k Keil, rechts hoch · j Keil, links hoch · o Scheibe    Ton: nichts = Schatten, 1 = a, 2 = b, 3 = gleißend
-- Ein Querbalken liegt oben auf seinen Pfosten und ragt kaum über: Sonst stehen hinter dem Roboter zwei Kreuze (in echtem Roblox gesehen)
-- Die Reihenfolge zählt: W.auswahl nimmt zuerst den Boden davor, dann fern und mittel abwechselnd in dieser Reihenfolge.
local W = {}
local rgb = Color3.fromRGB

export type Riss = { any }
export type Szene = { a: Color3, b: Color3, sonne: { number }, teile: { Riss } } -- sonne: x, y, Größe
W.MENGE = { 0, 2, 10 }
W.FLACH = 0.62 -- so stark sind die Umrisse zum Boden hin gestaucht

W.SZENEN = {
	-- Werkhalle: Stützen und Streben in die Tiefe, Kranhaken, hinten das offene, glühende Tor
	hall = { a = rgb(255, 176, 60), b = rgb(255, 226, 170), sonne = { 0, 7, 8 }, teile = {
		{ 3, "b", -5.4, 8.4, 1.5, 17 }, { 3, "b", 5.7, 8.4, 1.5, 17 }, { 1, "b", 0.2, 6.4, 4.8, 8.6, 0, 3 }, { 3, "b", 0, 15.4, 13, 1.2, 2 }, { 3, "k", 2.6, 1.2, 9, 2.6, -3 },
		{ 2, "b", -3.4, 8, 0.8, 15 }, { 2, "b", 3.7, 8, 0.8, 15 }, { 2, "b", 0, 15.2, 8.2, 0.8 }, { 2, "b", 1.6, 11.8, 0.22, 4 }, { 2, "b", 1.6, 9.4, 1.5, 1.1, 0, 1 }, { 3, "b", -3.9, 2.6, 2.8, 2.6, 4 }, { 2, "b", -0.9, 13.1, 1.9, 0.3, 0, 3 },
		{ 3, "b", -4, 13.6, 4.6, 0.7, 42 }, { 3, "b", 4.3, 13.6, 4.6, 0.7, -42 }, { 1, "b", -2.6, 7, 0.4, 12 }, { 3, "j", -3.2, 1, 7, 2.2, 3 }, { 3, "o", -4.1, 4.7, 1.9, 1.9 }, { 2, "k", 1.6, 8.3, 0.9, 1.2, 180 },
	} },
	-- Neonstadt: Schlucht aus Türmen, Hochbahn, Leuchtreklame
	neon = { a = rgb(60, 236, 255), b = rgb(255, 70, 190), sonne = { 0.4, 8, 9 }, teile = {
		{ 3, "b", -5.6, 8, 3, 17, 1.5 }, { 3, "b", 5.8, 5.4, 3, 15 }, { 2, "b", -3, 5.6, 2, 12 }, { 2, "b", 3.1, 6, 1.9, 16, -1.5 }, { 1, "b", 0.3, 6, 2.4, 15 },
		{ 3, "b", -4.2, 9, 0.22, 10, 0, 1 }, { 3, "b", 4.4, 8.4, 0.22, 12, 0, 2 }, { 2, "b", 0, 8.8, 11, 0.6 }, { 2, "b", 0, 8.35, 11, 0.16, 0, 1 }, { 3, "b", 4.7, 6, 0.9, 3.4, 0, 1 }, { 1, "b", -1.7, 5, 1.6, 11 }, { 2, "b", -2.2, 9.6, 3.2, 1.2 },
		{ 1, "b", 0.3, 14.2, 0.24, 4 }, { 2, "b", -2.2, 9.7, 2.8, 0.4, 0, 3 }, { 2, "k", -3, 12.9, 2, 2.6 }, { 3, "j", 5.7, 14.4, 3, 3.2 }, { 3, "k", 2.4, 1, 9, 2.2, -2 }, { 3, "j", -3, 0.9, 7.5, 1.9, 3 },
	} },
	-- Tempel: gestufte Pyramide im Gegenlicht, Säulen, Ranken
	temple = { a = rgb(120, 230, 150), b = rgb(255, 224, 130), sonne = { 0.2, 11.4, 9 }, teile = {
		{ 1, "b", 0.2, 5.5, 8.4, 3 }, { 1, "b", 0.2, 8.2, 5.8, 2.6 }, { 1, "b", 0.2, 10.5, 3.6, 2.4 }, { 3, "b", -5.2, 8, 1.9, 16 }, { 3, "b", 5.6, 6, 1.9, 11, 3 },
		{ 3, "b", -5.2, 15.2, 3.2, 1.2 }, { 1, "b", 0.2, 7.2, 1, 7, 0, 3 }, { 2, "b", -3.4, 5.4, 1.1, 8 }, { 2, "b", 3.5, 6, 1.1, 9.4 }, { 3, "b", 1.4, 15.8, 11, 1.2, -4 }, { 3, "j", -2.2, 1, 10, 2.2, 2 }, { 2, "b", 3.5, 11, 1.9, 0.8 },
		{ 1, "j", 1.1, 12.6, 1.6, 1.8 }, { 1, "k", -0.7, 12.6, 1.6, 1.8 }, { 3, "b", 3.4, 13, 0.24, 5 }, { 3, "k", 3.4, 1.1, 7, 2.6, -4 }, { 3, "k", -2.6, 2.4, 3.2, 1.8 }, { 2, "b", -3.4, 9.7, 1.9, 0.8, 9 },
	} },
	-- Mond: der große Planet über Kratern, Kuppel und Funkmast
	moon = { a = rgb(130, 200, 255), b = rgb(255, 210, 130), sonne = { 1.6, 12, 9 }, teile = {
		{ 1, "o", 1.7, 12, 7, 7, 0, 1 }, { 2, "k", -3.4, 5, 7, 4.4 }, { 2, "j", 3.8, 4.6, 7, 3.6 }, { 3, "o", -3.6, 2.4, 6, 6 }, { 3, "k", 2, 1.1, 10, 2.6, -3 },
		{ 1, "o", 2.7, 12.9, 6.2, 6.2 }, { 3, "b", -3.6, 2.7, 6.1, 0.35, 0, 2 }, { 3, "b", 4.4, 6, 0.3, 11 }, { 3, "b", 4.2, 11.4, 2.8, 0.4, 32 }, { 3, "o", 4.4, 12.6, 0.6, 0.6, 0, 2 }, { 1, "k", -1.6, 7.2, 4, 2.6 }, { 1, "j", 1.8, 7, 3.6, 2.2 },
		{ 1, "o", -3.6, 16, 0.35, 0.35, 0, 3 }, { 1, "o", -1.8, 18, 0.28, 0.28, 0, 3 }, { 3, "j", -2, 0.8, 9, 1.8, 2 }, { 3, "b", -3.6, 5.8, 0.24, 2.4 }, { 3, "j", 5.2, 2.2, 3, 1.8 }, { 3, "b", -2.6, 1.9, 1, 1.6, 0, 2 },
	} },
	-- Gletscher: Eisnadeln wie ein Gebiss, tiefe Spalte
	ice = { a = rgb(150, 236, 255), b = rgb(90, 255, 200), sonne = { -0.4, 10, 9 }, teile = {
		{ 3, "k", -5, 6.4, 3, 12.6, 6 }, { 3, "j", 5.2, 7, 3, 14, -5 }, { 1, "k", -2.1, 9, 4.6, 7 }, { 1, "j", 1.6, 8.4, 3, 5.8 }, { 3, "j", -2.2, 1.2, 10, 2.8, 3 },
		{ 2, "k", -3, 5.4, 1.6, 8.6, 9 }, { 2, "j", 2.9, 5.6, 1.7, 9, -8 }, { 2, "k", 1.7, 4.2, 1.2, 6, 4 }, { 1, "j", -0.1, 9.6, 1.4, 5.6, 0, 3 }, { 2, "b", 0.2, 3.4, 0.8, 4.6, 24, 1 }, { 3, "k", -3.5, 2.8, 1.5, 4.6, 14 }, { 2, "j", -1.5, 4, 1, 4.6, -6 },
		{ 3, "j", 3.8, 3.2, 1.5, 5, -13 }, { 3, "k", -4.3, 17.4, 1.4, 5, 180 }, { 3, "j", -2.6, 18.4, 1, 3.6, 180 }, { 3, "k", 3, 1, 8, 2.4, -4 }, { 1, "k", 3.6, 8.2, 2, 4.6 }, { 2, "k", -3.5, 7.4, 0.3, 6.4, 9, 1 },
	} },
	-- Wüste: Fort mit Türmen und Tor, Dünen, riesige tiefe Sonne
	desert = { a = rgb(255, 200, 90), b = rgb(90, 220, 230), sonne = { 0.6, 9.4, 11 }, teile = {
		{ 1, "o", 0.8, 9.2, 5.6, 5.6, 0, 3 }, { 2, "b", -3.7, 7, 2.6, 11 }, { 2, "b", 3.9, 6.4, 2.6, 9.6 }, { 2, "b", 0, 4.8, 9, 4.2 }, { 3, "k", -0.6, 1, 15, 2.2, 1 },
		{ 2, "b", -3.7, 12.9, 3.2, 1 }, { 2, "b", 3.9, 11.5, 3.2, 1 }, { 2, "b", 0, 4, 1.9, 3.6, 0, 1 }, { 3, "k", 4.2, 2.4, 6.4, 3 }, { 3, "j", -4.6, 2.2, 5.6, 2.6 }, { 1, "b", -1.7, 8, 1.1, 5 }, { 1, "k", -1.7, 11.2, 1.5, 1.6 },
		{ 2, "b", -4.7, 13.8, 0.8, 1 }, { 2, "b", -2.7, 13.8, 0.8, 1 }, { 2, "b", 2.9, 12.4, 0.8, 1 }, { 2, "b", 4.9, 12.4, 0.8, 1 }, { 2, "b", -3.7, 9.4, 0.7, 1.7, 0, 1 }, { 3, "b", 5.2, 8, 0.3, 11, -6 },
	} },
	-- Lava: Basaltsäulen, der Vulkan bricht aus, ein Strom läuft bis vor die Füße
	lava = { a = rgb(255, 150, 30), b = rgb(255, 226, 120), sonne = { 0, 11.6, 9 }, teile = {
		{ 1, "k", -2.7, 7.2, 4.4, 7.4 }, { 1, "j", 2.7, 7.2, 4.4, 7.4 }, { 1, "k", -0.35, 7.6, 0.8, 6.2, 184, 1 }, { 3, "b", -5.6, 7.4, 2, 14 }, { 3, "b", 5.8, 6.4, 2.1, 12 },
		{ 1, "o", 0, 11.4, 2.6, 2.6, 0, 3 }, { 1, "o", -0.9, 13, 1.7, 1.7, 0, 1 }, { 3, "b", -4, 4.2, 1.4, 8.4 }, { 3, "b", 4.3, 3.4, 1.4, 6.8 }, { 2, "b", -3, 3.8, 1.2, 7 }, { 3, "j", -2.6, 0.9, 9, 2, 3 }, { 2, "k", 0.7, 2.6, 4.6, 2.2, 0, 1 },
		{ 2, "b", 3, 3.2, 1.2, 6 }, { 1, "o", 1, 13.4, 1.4, 1.4, 0, 1 }, { 1, "o", 2.3, 12.2, 0.7, 0.7, 0, 3 }, { 3, "b", -2.6, 2, 1.2, 3.6 }, { 1, "k", -1.6, 7, 0.4, 5.6, -28, 1 }, { 3, "k", 3.4, 1.1, 7, 2.4, -5 },
	} },
	-- Dächer im Abendrot: Wassertank, Antennen, dahinter die Stadt
	roof = { a = rgb(255, 214, 130), b = rgb(255, 110, 90), sonne = { 1.6, 8.6, 10 }, teile = {
		{ 1, "b", -3.8, 6, 2.6, 12 }, { 1, "b", 0.6, 5, 2.6, 8 }, { 1, "b", 3.8, 7, 2.4, 13 }, { 3, "b", 0, 1.1, 15, 3, -3 }, { 3, "b", -4, 8.4, 3.8, 4 },
		{ 1, "b", -1.5, 7, 1.7, 13 }, { 3, "k", -4.9, 11.2, 2, 1.8 }, { 3, "j", -3, 11.2, 2, 1.8 }, { 3, "b", -5.3, 4.6, 0.4, 5 }, { 3, "b", -2.7, 4.6, 0.4, 5 }, { 3, "b", 4.3, 8.6, 0.3, 13 }, { 1, "b", -1.5, 9, 1, 0.3, 0, 1 },
		{ 3, "b", 4.3, 12.4, 2.8, 0.26, 12 }, { 3, "b", 4.3, 10.8, 2, 0.26, 12 }, { 1, "b", 3.8, 9.6, 1.6, 0.3, 0, 1 }, { 1, "b", -3.8, 9.8, 1.6, 0.3, 0, 1 }, { 3, "o", 4.3, 15.3, 0.6, 0.6, 0, 2 }, { 2, "b", 1.8, 4, 2.4, 3.6 },
	} },
	-- Hafen: Containerstapel, der große Kran
	port = { a = rgb(255, 170, 70), b = rgb(90, 200, 255), sonne = { -1.4, 8.6, 9 }, teile = {
		{ 2, "b", 0.75, 13.2, 5.2, 1 }, { 2, "b", -1.4, 7, 0.9, 13 }, { 2, "b", 2.9, 7, 0.9, 13 }, { 3, "b", -5, 4, 3.8, 7.4 }, { 3, "b", 5.4, 5.4, 3.8, 10.4 },
		{ 3, "k", 2.2, 0.9, 10, 2.2, -2 }, { 2, "b", 0.6, 11.2, 0.2, 3.4 }, { 2, "b", 0.6, 9, 2.8, 1.4, 0, 1 }, { 3, "b", -4.4, 8.8, 3.4, 2.4, 3 }, { 1, "b", -3, 5.4, 4, 4 }, { 2, "b", -1.4, 15.8, 0.6, 5 }, { 2, "b", 1.2, 15.5, 6.4, 0.3, -32 },
		{ 2, "b", 0.8, 6.4, 5.6, 0.4, 58 }, { 3, "b", -3.2, 4, 0.2, 7, 0, 1 }, { 3, "b", 3.6, 5.4, 0.2, 10, 0, 2 }, { 3, "j", -2.6, 0.8, 9, 1.8, 3 }, { 1, "k", -3, 8.4, 3.4, 2.4 }, { 2, "o", 5.2, 13.8, 0.6, 0.6, 0, 3 },
	} },
	-- Kirschgarten: Torbogen, Kronen, der ferne Berg mit heller Kuppe
	sakura = { a = rgb(255, 160, 210), b = rgb(255, 224, 160), sonne = { -1, 11, 9 }, teile = {
		{ 1, "k", -2.7, 8, 4.6, 7.6 }, { 1, "j", 1.9, 8, 4.6, 7.6 }, { 3, "o", -4.6, 13.6, 6, 6, 0, 1 }, { 3, "b", -5, 6, 1, 12, -5 }, { 3, "j", -2, 1.1, 10, 2.4, 2 },
		{ 2, "b", -1.5, 5.4, 0.8, 8 }, { 2, "b", 2.3, 5.4, 0.8, 8 }, { 2, "b", 0.4, 9.7, 5.4, 0.8 }, { 2, "b", 0.4, 8.2, 3.2, 0.5 }, { 3, "o", 5, 14.4, 4.6, 4.6, 0, 1 }, { 1, "k", -1, 11, 1.2, 1.9, 0, 3 }, { 1, "j", 0.2, 11, 1.2, 1.9, 0, 3 },
		{ 3, "b", 5.4, 7, 0.9, 13, 5 }, { 3, "o", -2.4, 15.8, 3.4, 3.4, 0, 1 }, { 2, "b", -2.9, 10.1, 0.9, 0.7, 24 }, { 3, "k", 3.2, 1, 8, 2.2, -3 }, { 3, "b", 3.6, 2.8, 0.9, 2.6 }, { 3, "b", 3.6, 4.4, 1.1, 1, 0, 2 },
	} },
	-- Kristallhöhle: Kristalle aus Boden und Decke
	cave = { a = rgb(120, 230, 255), b = rgb(224, 120, 255), sonne = { 0.2, 8.6, 8 }, teile = {
		{ 3, "k", -5.2, 5.4, 3.2, 10, 8 }, { 3, "j", 5.4, 6, 3.2, 11.4, -8 }, { 2, "k", -2.7, 6, 1.7, 9.4, 13, 1 }, { 2, "j", 2.8, 5.6, 1.6, 9, -15, 2 }, { 3, "k", 1.8, 1.1, 11, 2.6, -3 },
		{ 1, "k", 0.2, 7, 1.6, 9.6, 3, 3 }, { 3, "k", -4, 17, 2.6, 6, 180 }, { 3, "j", 3.9, 17, 2.6, 6.4, 180 }, { 2, "j", -1.4, 4.4, 1.1, 5.6, 27, 2 }, { 2, "k", 1.5, 4, 1.1, 5, -29, 1 }, { 1, "j", -2, 6, 1.1, 6.4, -8, 1 }, { 1, "k", 2.2, 6, 1.1, 7, 11, 2 },
		{ 3, "k", -1.4, 18.6, 1.4, 4.4, 180 }, { 2, "j", 1.4, 17.4, 1, 4.6, 180 }, { 3, "k", -3.8, 3, 1, 4.8, 20, 1 }, { 3, "j", 4, 2.8, 1, 4.4, -22, 1 }, { 1, "j", 3.4, 14, 1.6, 6, 180 }, { 3, "j", -3, 0.9, 8, 2, 4 },
	} },
	-- Tote Stadt (Zombies): Ruinen, giftiger Mond, kahler Baum
	zmb = { a = rgb(196, 255, 80), b = rgb(255, 210, 90), sonne = { -1, 13, 9 }, teile = {
		{ 1, "o", -0.9, 13.2, 4.8, 4.8, 0, 3 }, { 3, "b", -5.4, 7, 3, 13, 3 }, { 2, "b", 3.6, 5.4, 2.8, 9, -4 }, { 1, "b", -1.9, 6, 2.6, 8, 2 }, { 3, "k", 2, 1.1, 10, 2.6, -4 },
		{ 3, "k", -5.2, 14.6, 2.8, 3 }, { 2, "j", 3.4, 10.9, 2.4, 2.6 }, { 1, "k", -1.9, 11, 2.6, 2.2 }, { 3, "b", 3.9, 5.4, 0.7, 10, -5 }, { 3, "b", 3.2, 10.4, 0.4, 4, 38 }, { 3, "b", 5, 11, 0.4, 5, -34 }, { 3, "b", -4.6, 8.2, 1, 1.4, 0, 1 },
		{ 3, "b", 4.4, 13.4, 0.3, 4, 12 }, { 3, "b", 2.3, 12.2, 0.24, 2.6, 66 }, { 2, "b", 3.1, 6.6, 0.8, 1.1, 0, 1 }, { 1, "b", -2.4, 7.6, 0.7, 0.9, 0, 1 }, { 3, "j", -2.8, 1.3, 7.5, 2.6, 5 }, { 2, "b", -2.6, 4.4, 1.7, 1.3, 7 },
	} },
	-- Startplatz (Raketenkrieg): Gittertürme mit Lampen, Tanks, Hügel. Die Rakete selbst steht davor (Portalmotiv.luau)
	rk = { a = rgb(255, 176, 60), b = rgb(255, 226, 170), sonne = { 0.2, 7, 10 }, teile = {
		{ 3, "j", -2.4, 1, 9.5, 2.2, 2 }, { 3, "k", 3, 1, 8, 2.2, -3 }, { 1, "b", -4.9, 8, 1.2, 15 }, { 2, "b", 4.9, 7, 1.5, 14 }, { 1, "k", -2.9, 3.6, 5, 4.4 }, { 2, "b", 3.7, 11.4, 2.6, 0.7 },
		{ 1, "b", 2.9, 4.4, 1.8, 6.4 }, { 2, "b", -4.1, 10.6, 1.8, 0.6, 0, 1 }, { 1, "j", 3.9, 3, 4, 3.6 }, { 2, "b", 4.9, 13.4, 1.6, 0.5, 0, 1 },
	} },
} :: { [string]: Szene }

function W.szene(th: string?): Szene
	return (if th then W.SZENEN[th] else nil) or W.SZENEN.hall
end

-- Die ersten n Umrisse für ein Portal: der Boden ganz vorn (höchstens zwei), dann abwechselnd fern und mittel. Nahe Pfosten und was von oben hängt, bleibt draußen
function W.auswahl(sz: Szene, n: number): { Riss }
	local wer: { { Riss } } = { {}, {}, {} }
	for _, q in sz.teile do
		-- (ganz dünne Striche quer durchs Bild sähen hinter dem Motiv wie ein Fehler aus)
		if (q[1] < 3 or q[4] <= 3) and math.min(q[5], q[6]) > 0.3 then table.insert(wer[q[1]], q) end
	end
	local l: { Riss } = {}
	local function nimm(e: number)
		local q = wer[e][1]
		if not q or #l >= n then return end
		table.remove(wer[e], 1)
		local x = table.clone(q)
		x[4] = 0.5 + (q[4] - 0.5) * W.FLACH
		x[6] = q[6] * W.FLACH
		if q[2] == "o" then x[5] = q[5] * W.FLACH end
		table.insert(l, x)
	end
	nimm(3)
	nimm(1)
	nimm(2)
	nimm(3)
	while #l < n and (#wer[1] > 0 or #wer[2] > 0) do
		nimm(1)
		nimm(2)
	end
	return l
end
return W
