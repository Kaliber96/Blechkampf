--!strict
-- Hallenmass (25.12.): alle Maße der Lobby-Halle an einer Stelle. Server (Lobby, Halle, Hallenbau, Hallenkoloss, Hallenzier, Bestenliste) und Spieler
-- (Besucher, Feuerwerk) lesen sie hier; wer die Halle umbaut, ändert nur diese Datei. Winkel in Grad: 0 = Norden (−Z), im Uhrzeigersinn. Radien von der Hallenmitte aus.
local R = require(script.Parent.Regeln)
local H = {}

H.MITTE = Vector3.new(4000, 0, 0) -- hier steht die Halle in der Welt
H.RADIUS = 130 -- Innenseite der Wand
H.HOCH = 58 -- Höhe der Wand
H.FELD = 10 -- Breite eines Wandstücks in Grad
H.FENSTER = 50 -- bis zu dieser Richtung nach beiden Seiten steht statt der Wand die Fensterfront
H.AUGE = 54 -- Halbmesser des offenen Auges im Dach
H.AUGE_HOCH = 70 -- so hoch liegt sein Rand; von der Wand steigt das Dach gerade dorthin an

-- Startplatz: Hier stellen sich die Spieler auf, mit dem Rücken zum Koloss und freiem Blick auf alle Portale (Halbmaße des Rechtecks: STARTFELD)
H.BLICK, H.BLICK_WEIT = 1.1, 13.5 -- Ankunft: So viel höher als der Kopf und so weit dahinter steht die Kamera (Main.client.luau). Man schaut über sich hinweg und verdeckt kein Portal
H.START = Vector3.new(0, 0, 13)
H.STARTFELD = Vector3.new(6, 0, 5)

-- Sieben feste Portale, für jede Spielart eines (Wunsch des Besitzers: „dass alle Portale dauerhaft da sind“). Der Platz in der Liste ist die Nummer des Portals
-- (dieselbe Reihenfolge wie R.PORTALE in Regeln.luau). Alle schauen zum Startplatz. Vorn die beiden für den Einstieg, dahinter ein Bogen aus fünf; Raketenkrieg
-- steht genau auf der Achse. So sieht man vom Startplatz aus jedes in seiner eigenen Lücke, keines verdeckt ein anderes (nachgemessen in tests/halle.sh).
type Platz = { art: string, x: number, z: number, farbe: Color3, farbe2: Color3 }
local PLAETZE: { [string]: { x: number, z: number } } = {
	dm = { x = -21.2, z = -52 },
	tdm = { x = 21.2, z = -52 },
	gg = { x = -58.8, z = -75 },
	bz = { x = 58.8, z = -75 },
	kl = { x = -54.6, z = -26 },
	rk = { x = 0, z = -92.4 },
	zm = { x = 54.6, z = -26 },
}
-- farbe: Farbe der Spielart; farbe2: die der rechten Seite (von vorn gesehen), wo zwei Heere stehen (Team-Deathmatch), sonst dieselbe. Beide kommen aus Regeln.luau
H.PORTALE = {} :: { Platz }
for nr, art in R.PORTALE do
	local q = PLAETZE[art]
	local f = Color3.fromHex(R.PORTALFARBE[art])
	H.PORTALE[nr] = { art = art, x = q.x, z = q.z, farbe = f, farbe2 = if R.PORTALFARBE2[art] then Color3.fromHex(R.PORTALFARBE2[art]) else f }
end
H.VON_LINKS = { 5, 3, 1, 6, 2, 4, 7 } -- so stehen sie vom Startplatz aus nebeneinander

H.GERAET_R = 100
H.KOJE_R = 120 -- Rückwand der Kojen
H.KOJEN = { 112, 138, 164, 196, 222, 248 } -- in derselben Reihenfolge wie die Geräte

-- Obergeschoss: Laufgang über den Kojen, an jedem Ende eine Treppe
H.GANG_HOCH = 20
H.GANG_VON, H.GANG_BIS = 101.5, 258.5
H.GANG_INNEN, H.GANG_AUSSEN = 112, 128.6
H.TREPPE_UNTEN, H.TREPPE_OBEN = 84.5, 101.45
H.TREPPE_R, H.TREPPE_BREIT = 123, 9

-- Der Koloss steht südlich vom Startplatz und schaut über die Spieler hinweg zu den Portalen
H.KOLOSS = Vector3.new(0, 0, 41)
H.SOCKEL_R = 19 -- Platte unter dem Koloss
H.PLATZ = Vector3.new(0, 0, -4) -- Mitte des freien Platzes zwischen Koloss und Portalen …
H.BAHNEN = { 28, 33 } -- … um sie laufen die Besucher (Besucher.luau), dort bleibt der Rundweg frei

H.WERKSTATT = 70 -- Werkstatt im Osten, Ersatzteil-Theke gespiegelt im Westen; darüber hängt je eine Bestenliste
H.STATUEN = { { 44, 2 }, { 54, 45 }, { -54, 45 }, { -44, 2 } } -- Orte (x, z): zwei rahmen den Platz ein, zwei stehen vor den Geräten

-- Ort auf einem Kreis um die Mitte (y = 0)
function H.ort(grad: number, r: number): Vector3
	local w = math.rad(grad)
	return Vector3.new(math.sin(w) * r, 0, -math.cos(w) * r)
end
-- Grundlage an einer Stelle der Halle: am Boden, +Z zeigt zur Mitte, +X nach rechts (vom Betrachter in der Mitte aus)
function H.platz(mitte: Vector3, grad: number, r: number): CFrame
	local ort = mitte + H.ort(grad, r)
	return CFrame.lookAt(ort, ort + (ort - mitte))
end
-- Richtung eines Orts in Grad (0 bis 360) und sein Abstand von der Mitte
function H.richtung(x: number, z: number): (number, number)
	return math.deg(math.atan2(x, -z)) % 360, math.sqrt(x * x + z * z)
end

-- Portal Nr. nr am Boden: −Z zeigt zum Startplatz
function H.portal(mitte: Vector3, nr: number): CFrame
	local p = H.PORTALE[nr]
	local ort = mitte + Vector3.new(p.x, 0, p.z)
	return CFrame.lookAt(ort, mitte + H.START)
end
-- Grundlage in der Mitte einer Strecke am Boden (Weg, Gleis) und ihre Länge: +Z zeigt von b nach a
function H.strecke(a: Vector3, b: Vector3): (CFrame, number)
	return CFrame.lookAt((a + b) / 2, b), (b - a).Magnitude
end

return H
