--!strict
-- Bildart: woraus das neue Aussehen einer Karte besteht (nur Typen, kein Code). Die Karten selbst stehen je Gruppe in einer eigenen Datei: BildPolar, BildNeon,
-- BildRost, BildStadt. Kartenbild.luau sammelt sie ein und reicht diese Typen weiter (KB.Bild, KB.Anstrich …).
-- Anstrich: Wen er trifft, sagen Name und/oder bisheriger Stoff. farbe ist der neue Ton; rest (0 bis 1) = so viel vom Unterschied hell/dunkel bleibt.
-- streuung: jedes Teil nach seinem Ort ein wenig heller oder dunkler (0,1 = höchstens 5 % nach oben und unten), damit Kisten nicht gestempelt aussehen.
-- walze: nur Walzen (true) oder nur Kästen (false). ab / bis: nur Teile, deren längste Seite mindestens / höchstens so lang ist. ueber: nur Teile, deren Mitte höher liegt. weg: unsichtbar stellen.
-- variante: Stoff mit echten Bildern (tools/stoffe.json). farbe und zu gelten ohne Bild; die Farbe mit Bild rechnet KB.ton() aus, damit es gleich hell bleibt. fort: ganz wegnehmen (nur flacher Zierrat, an den niemand stößt). matt: so viel (0 bis 1) von der Farbigkeit geht verloren
export type Anstrich = {
	namen: { string }?, stoff: Enum.Material?, von: Color3?, walze: boolean?, ab: number?, bis: number?, ueber: number?,
	zu: Enum.Material?, farbe: Color3?, farben: { Color3 }?, rest: number?, streuung: number?, spiegel: number?, weg: boolean?,
	variante: string?, fort: boolean?, matt: number?,
	ort: { number }?, -- nur Teile, deren Mitte hier liegt: x von, x bis, z von, z bis (Turmarena: jeder Bereich hat seine Farbe)
	zapfen: boolean?, -- Eiszapfen: laufen unten spitz zu, statt Klötze zu sein – gleicher Ort, gleicher Kasten, nie fest
}
export type Werte = { [string]: any } -- "Lighting.Brightness" → Wert
export type Strahler = { ort: Vector3, ziel: Vector3, weit: number, hell: number, winkel: number, farbe: Color3, halle: boolean? }
export type Band = { von: Vector3, nach: Vector3, breit0: number, breit1: number, durch: number, farbe: Color3, art: string }
export type Staub = { ort: Vector3, groesse: Vector3, rate: number }
export type Anbauten = {
	schneefarbe: Color3?, -- Wehen, Brocken und Trittspuren am Boden; ohne Angabe liegt kein Schnee
	teile: { number }, -- höchstens so viele (Niedrig, Mittel, Hoch)
	schatten: number, -- davon werfen auf „Hoch“ höchstens so viele einen Schatten
	platten: { { x0: number, x1: number, z0: number, z1: number, lang: number, breit: number, farbe: Color3, stoff: string } }?, -- Felder mit alten Betonplatten (nur „Hoch“)
	netze: number, -- höchstens so viele fertige Formen (Form.luau): Sie kosten mehr als ein einfacher Kasten. „Mittel“ bekommt keine
	laub: { krone: number, palme: number }?, -- „Hoch“: so viele Blattschöpfe je Wolke einer Baumkrone und je Palmschopf (client/Laubwerk.luau); zählen bei netze mit
}
export type Bild = {
	anstrich: { Anstrich },
	nurHoch: { string }?, -- diese Stoffe zeigt „Mittel“ nicht (Handys starten auf „Mittel“: Jeder Stoff sind drei Bilder im Grafikspeicher)
	schatten: { [string]: boolean }?, -- große Teile dieses Namens werfen auf „Hoch“ einen Schatten (Anbau.luau schaltet ihn ein und bei Ruckeln wieder aus)
	schritt: { [Enum.Material]: { number } }?, -- Klang der Schritte: { Tonhöhe, Lautstärke } statt der Werte in Ton.luau
	lampenAus: { [string]: boolean }?, -- Lampen an Teilen dieses Namens bleiben aus
	treiben: { [string]: any }?, -- Eigenschaften der Teilchen in der Luft
	sonne: { richtung: Vector3, uhr: number, breiten: { number } }?,
	licht: { hoch: Werte, flach: Werte }, -- flach = „Mittel“ und „Niedrig“: ohne Schatten, darum Sonnenstand und Grundlicht wie bisher
	rand: { number }?, -- dunkle Ränder je Stufe (Niedrig, Mittel, Hoch): so schwarz sind die Ecken
	strahler: { Strahler }?,
	baender: { Band }?,
	staub: { Staub }?,
	tal: { number }?, -- Richtung und halbe Breite in Grad, höchster Berg darin als Winkel in Grad
	anbau: Anbauten?,
	fenster: { rahmen: Color3, bank: Color3, stoff: { Color3 } }?, -- Sprossen, Fensterbank und Vorhänge (client/Zierwerk.luau); der Leuchtstrich unter dunklen Fenstern fällt damit weg
	glut: { Color3 }?, -- Lichtschein am Nachthorizont: unten, oben (sonst die Farben der Welt in Karten.luau)
	land: { [Enum.Material]: Color3 }?, -- Farben der Berge und Dünen ringsum (Gelände in client/Ferne.luau); was fehlt, bleibt wie in der Welt
	ferne: boolean?, -- true: Der Anstrich gilt auch für alles, was client/Ferne.luau hinter der Karte aufstellt (Stadt, Himmelskörper)
	kran: boolean?, -- „Hoch“: Gurte, Rippen, Laufsteg und Leitern an den glatten Kästen des Krans (client/Ferne.luau)
	turm: { glas: { Color3 }, sims: Color3, pfeiler: Color3 }?, -- Hochhäuser am Tag: durchgehende Fensterbänder, Pfeiler, Gesimse auf jedem Rücksprung und Aufbauten auf dem Dach
	mauerwerk: { stil: string, teile: { number }, stoffe: { [string]: string }? }?, -- andere Dinge an den Wänden (client/Mauerwerk.luau: MW.BILD) und ihre Teile je Stufe; stoffe: wofür → Stoff (sockel, schiene, tuer, rohr, holz)
}

-- Werkzeug für eigene Anbauten einer Karte (client/Anbauneon, Anbaurost, Anbaustadt: Name der Karte → Funktion). Läuft auf „Hoch“ und „Mittel“, nachdem die Karte steht.
-- Kante eines Blocks: cf = Mitte der Seite, +Z zeigt vom Block weg, +Y nach oben; b, h = Breite und Höhe der Seite
export type Seite = { cf: CFrame, b: number, h: number }
export type Anbauzeug = {
	karte: Instance, bild: Bild, stufe: number, -- stufe: 3 = Hoch, 2 = Mittel
	breite: number, tiefe: number, -- Größe der Arena
	bloecke: { BasePart }, -- alles Feste am Boden: Name „Wand“, „Kiste“, „Mauer“
	seiten: (t: BasePart) -> { Seite }, -- die vier Seiten eines aufrecht stehenden Blocks
	-- Ein Teil (nie fest, nie Ziel, ohne Schatten). Erlaubt: am Boden bis 0,55 Studs hoch, oder an einem festen Block und höchstens 0,6 Studs davor
	teil: (groesse: Vector3, cf: CFrame, farbe: Color3, stoff: Enum.Material, form: Enum.PartType?, variante: string?) -> Part,
	netz: (p: Part, art: string) -> (), -- fertige Form (Form.luau: „fels“, „wolke“ …), nur auf „Hoch“ und nur solange anbau.netze reicht
	frei: (x: number, z: number, r: number) -> boolean, -- steht im Umkreis r nichts Festes?
	boden: (x: number, z: number) -> (number, BasePart?), -- Höhe des Bodens dort (Wege, Flecken)
	z: () -> number, saat: (nr: number) -> (), -- eigener fester Zufall: erst saat(), dann z()
	platz: () -> number, -- so viele Teile sind noch frei (anbau.teile dieser Stufe)
	weiter: () -> boolean, -- in jeder Schleife fragen; false = sofort aufhören (die Karte ist weg)
}
export type Eigenbau = { [string]: (h: Anbauzeug) -> () }

return {}
