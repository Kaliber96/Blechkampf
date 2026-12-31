--!strict
-- Zombies, was außer Kaufen noch auf der Karte zu tun ist: Aufträge von der Tafel, der Versorgungsabwurf und die Suche nach drei Sicherungen.
-- Nur Daten, Rechnungen und Texte. Den Ablauf macht server/ZmZiele.luau, das Bild client/ZmAusbau.luau; beide lesen Lohn und Sätze hier, so steht nie etwas anderes da, als es gibt.
-- Alle Punkte daraus sind geschenkt (Zombies.luau, schenken): Man kann sie ausgeben, sie zählen aber nicht als Leistung, bringen also weder XP noch Coins.
local P = {}

-- ---------- Aufträge ----------
-- anteil = so viel von allen Zombies der Welle, gedeckelt durch von und bis. Gezählt wird, was die ganze Gruppe zusammen schafft
export type Auftrag = { art: string, ziel: number, lohn: number, raum: string?, n: string? } -- raum = Kennung, n = Name des Raums
P.AUFTRAEGE = {
	{ art = "kopf", anteil = 0.2, von = 3, bis = 20 },
	{ art = "nah", anteil = 0.25, von = 4, bis = 24 },
	{ art = "granate", anteil = 0.12, von = 2, bis = 10 },
	{ art = "raum", anteil = 0.25, von = 4, bis = 24 },
	{ art = "heil", anteil = 0, von = 1, bis = 1 },
}
P.NAH = 14 -- „aus der Nähe“: so weit weg darf man höchstens stehen (Studs)
function P.ziel(art: string, zombies: number): number
	for _, a in P.AUFTRAEGE do
		if a.art == art then return math.clamp(math.floor(zombies * a.anteil + 0.5), a.von, a.bis) end
	end
	return 1
end
function P.lohn(welle: number): number return math.min(900, 200 + 20 * math.max(1, welle)) end
-- So viele Zombies müssen noch kommen, damit man ihn annehmen kann: sonst wäre er schon verloren
function P.reicht(a: Auftrag, uebrig: number, zombies: number): boolean
	return if a.art == "heil" then uebrig * 2 >= zombies else uebrig >= math.ceil(a.ziel * 1.6)
end
function P.satz(a: Auftrag): string
	if a.art == "kopf" then return "Zerlegt " .. a.ziel .. " Zombies mit Kopfschüssen" end
	if a.art == "nah" then return "Zerlegt " .. a.ziel .. " Zombies aus nächster Nähe" end
	if a.art == "granate" then return "Zerlegt " .. a.ziel .. " Zombies mit Granaten" end
	if a.art == "raum" then return "Zerlegt " .. a.ziel .. " Zombies in diesem Raum: " .. (a.n or "") end
	return "Keiner von euch darf in dieser Welle fallen"
end

-- ---------- Versorgungsabwurf ----------
-- Wellen 3, 7, 11 …: Eine Drohne bringt eine Kiste. Was drin ist, steht vorher fest und steht außen dran – kein Glücksspiel
P.ABWURF = { jede = 4, erste = 3, nach = 6, fall = 9, liegt = 80, punkte = 600 } -- nach = Sekunden nach dem Anfang der Welle, fall = so lange sinkt sie, liegt = so lange bleibt sie danach
P.INHALT = {
	{ id = "panzer", n = "Kiste mit Panzerung", d = "Eine Stufe Panzerung geschenkt" },
	{ id = "geld", n = "Kiste mit Punkten", d = "600 Punkte für dich" },
	{ id = "akku", n = "Kiste mit einem Akku", d = "Ein Ersatz-Akku für alle" },
	{ id = "voll", n = "Kiste mit Nachschub", d = "Volles Leben, volles Magazin, volle Granaten" },
}
function P.kommt(welle: number): boolean return welle >= P.ABWURF.erste and (welle - P.ABWURF.erste) % P.ABWURF.jede == 0 end
function P.inhalt(id: string): any
	for _, x in P.INHALT do
		if x.id == id then return x end
	end
	return P.INHALT[1]
end

-- ---------- Drei Sicherungen ----------
P.TEILE = 3
P.SUCHE = { punkte = 1000 } -- dazu ein Perk-Platz und ein Ersatz-Akku, für alle, einmal im Match
P.ETAGE = { [-1] = "Keller", [0] = "Erdgeschoss", [1] = "Obergeschoss", [2] = "Auf dem Dach" } :: { [number]: string }
-- Verstecke: Winkel zwischen Möbeln, zu Fuß erreichbar (x, z). Je Match liegt eine Sicherung im Erdgeschoss, eine im Keller und eine oben (Obergeschoss oder Dach)
local function v(raum: string, x: number, z: number): { raum: string, x: number, z: number } return { raum = raum, x = x, z = z } end
P.VERSTECKE = {
	{ v("kantine", 71.25, 11.25), v("giess", -62.25, -80.25), v("band", -122.25, 72.75), v("werk", 20.25, 66.75), v("lager", -168.75, -0.75), v("kraft", 68.25, -47.25), v("fuhr", 147.75, 68.25) },
	{ v("vorrat", -77.25, -5.25), v("pumpe", 107.25, -0.75), v("bahn", -9.75, 108.75), v("heiz", -5.25, -66.75), v("kuehl", -147.75, 3.75), v("tunnel", 0.75, 108.75) },
	{ v("ruhe", -5.25, -6.75), v("buero", 50.25, 30.75), v("lack", -86.25, -8.25), v("training", -47.25, 75.75), v("modell", 39.75, 74.25), v("labor", -171.75, -30.75), v("dachw", -197.25, -30.75), v("dacho", 0.75, -30.75) },
}

-- ---------- Nähe ----------
P.FUND_NAH, P.FUND_SERVER = 6, 8.5 -- so nah an Kiste oder Sicherung (Anzeige, Server)

return P
