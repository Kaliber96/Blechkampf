--!strict
-- Zierde zum Kaufen mit Coins: Auren (bewegte Effekte um den ganzen Roboter), Schussfarben und Abschuss-Effekte. Von Hand gepflegt: Name, Seltenheit, Preis, Farben, Satz.
-- Wie eine Aura aussieht und sich bewegt, steht in AuraBau.luau (Werkzeug dazu: AuraBild.luau); wie ein farbiger Schuss aussieht, in client/Effekte.luau;
-- wie ein Abschuss-Effekt fliegt, in AbgangBahn.luau.
-- Der Besitz hängt an der Nummer im Spielstand: Neues NUR HINTEN anhängen, nichts umsortieren, nichts löschen.
-- Alles ist reine Zierde: Schaden, Feuerrate und Trefferzonen bleiben gleich.
local Z = {}
local C = Color3.fromRGB

-- n Name, r Seltenheit (c u r e l wie bei den Skins, m = Mythisch: über Legendär, bisher nur Auren), p Preis in Coins, f Farben, d ein Satz dazu, art = besondere Bewegung (Schüsse und Abschuss-Effekte)
-- ab = nicht zu kaufen: gehört einem von selbst, sobald der Zähler k aus dem Spielstand (st) v erreicht
export type Stueck = { n: string, r: string, p: number, f: { Color3 }, d: string, art: string?, ab: { k: string, v: number }?, pass: boolean? } -- pass = nur aus dem Blech-Pass (Passmonat.luau)

Z.AUREN = {
	{ n = "Staubwirbel", r = "c", p = 300, f = { C(222, 198, 158), C(166, 138, 104) }, d = "Ein kleiner Sandwirbel tanzt um deine Füße." },
	{ n = "Seifenblasen", r = "c", p = 300, f = { C(170, 230, 255), C(255, 190, 240) }, d = "Schillernde Blasen steigen auf und platzen." },
	{ n = "Glühwürmchen", r = "c", p = 350, f = { C(214, 255, 90), C(120, 230, 60) }, d = "Leuchtpunkte schwirren gemütlich um dich herum." },
	{ n = "Herbstlaub", r = "c", p = 350, f = { C(232, 122, 42), C(204, 62, 32), C(242, 184, 62) }, d = "Bunte Blätter kreisen im Wind." },
	{ n = "Zahnräder", r = "c", p = 400, f = { C(196, 206, 220), C(176, 122, 72) }, d = "Vier Zahnräder aus Licht drehen sich ineinander." },
	{ n = "Konfetti", r = "c", p = 450, f = { C(255, 80, 110), C(255, 210, 70), C(80, 200, 255), C(110, 230, 120) }, d = "Immer ein bisschen Party." },
	{ n = "Schneegestöber", r = "u", p = 900, f = { C(240, 250, 255), C(150, 215, 255) }, d = "Dicke Flocken wirbeln um dich herum." },
	{ n = "Herzklopfen", r = "u", p = 900, f = { C(255, 80, 134), C(255, 170, 200) }, d = "Hinter dir schlägt ein großes Herz, kleine steigen auf." },
	{ n = "Kirschblüten", r = "u", p = 950, f = { C(255, 176, 208), C(255, 236, 246) }, d = "Zarte Blütenblätter schweben im Kreis." },
	{ n = "Schweißfunken", r = "u", p = 1000, f = { C(255, 190, 80), C(255, 110, 30) }, d = "Es sprüht und zischt wie in der Werkstatt." },
	{ n = "Giftnebel", r = "u", p = 1100, f = { C(120, 240, 70), C(46, 150, 60) }, d = "Grüner Nebel, in dem es blubbert." },
	{ n = "Notenwirbel", r = "u", p = 1200, f = { C(255, 120, 220), C(110, 200, 255) }, d = "Musiknoten tanzen im Takt." },
	{ n = "Feuerkreis", r = "r", p = 2200, f = { C(255, 150, 40), C(255, 60, 20), C(255, 220, 110) }, d = "Ein Ring aus Flammen dreht sich um deine Füße." },
	{ n = "Frostkristalle", r = "r", p = 2300, f = { C(170, 235, 255), C(90, 170, 255) }, d = "Eiskristalle kreisen in kaltem Dunst." },
	{ n = "Funkenblitz", r = "r", p = 2400, f = { C(110, 190, 255), C(232, 246, 255) }, d = "Kleine Blitze zucken über deinen Körper." },
	{ n = "Magnetringe", r = "r", p = 2600, f = { C(255, 70, 80), C(80, 150, 255), C(208, 216, 230) }, d = "Drei Ringe kreisen um alle Achsen." },
	{ n = "Wasserspirale", r = "r", p = 2700, f = { C(70, 180, 255), C(190, 240, 255) }, d = "Zwei Wasserstrahlen winden sich nach oben." },
	{ n = "Schattenrauch", r = "r", p = 2900, f = { C(70, 34, 104), C(180, 80, 255) }, d = "Dunkler Rauch mit violetter Glut." },
	{ n = "Plasmakugel", r = "e", p = 5500, f = { C(255, 90, 230), C(90, 200, 255) }, d = "Du stehst mitten in einer Plasmakugel." },
	{ n = "Phönixglut", r = "e", p = 5800, f = { C(255, 120, 30), C(255, 210, 80), C(224, 44, 24) }, d = "Zwei Flügel aus Glut schlagen hinter dir." },
	{ n = "Sternenstaub", r = "e", p = 6200, f = { C(255, 235, 150), C(170, 150, 255) }, d = "Sterne ziehen glitzernde Bahnen um dich." },
	{ n = "Matrixregen", r = "e", p = 6500, f = { C(80, 255, 120), C(20, 130, 56) }, d = "Grüne Zahlen regnen um dich herum." },
	{ n = "Runenkreis", r = "e", p = 7000, f = { C(196, 120, 255), C(120, 70, 230) }, d = "Ein Zauberkreis glüht unter deinen Füßen." },
	{ n = "Geisterschar", r = "e", p = 7500, f = { C(150, 255, 230), C(232, 255, 250) }, d = "Drei kleine Geister begleiten dich." },
	{ n = "Supernova", r = "l", p = 14000, f = { C(255, 200, 90), C(255, 90, 40), C(255, 250, 222) }, d = "Eine Sonne, die alle paar Sekunden explodiert." },
	{ n = "Drachenfeuer", r = "l", p = 16000, f = { C(255, 80, 30), C(255, 200, 70), C(120, 20, 16) }, d = "Zwei Feuerdrachen winden sich um dich." },
	{ n = "Schwarzes Loch", r = "l", p = 18000, f = { C(150, 80, 255), C(22, 10, 44), C(255, 150, 90) }, d = "Licht und Staub stürzen in dich hinein." },
	{ n = "Regenbogen-Prisma", r = "l", p = 20000, f = { C(255, 70, 90), C(255, 200, 60), C(80, 230, 120), C(70, 170, 255), C(190, 90, 255) }, d = "Ein Prisma über dir zerlegt Licht in alle Farben." },
	{ n = "Donnergott", r = "l", p = 22000, f = { C(255, 232, 130), C(120, 170, 255) }, d = "Eine Gewitterwolke wirft Blitze neben dich." },
	{ n = "Kaiserglanz", r = "l", p = 25000, f = { C(255, 205, 80), C(255, 246, 206) }, d = "Goldene Strahlen, ein Siegel und eine Krone aus Licht." },
	-- die roten: „Mythisch“, eine Stufe über „Legendär“ (Wunsch von Kaliber96)
	{ n = "Rosenregen", r = "m", p = 30000, f = { C(255, 44, 74), C(255, 150, 160), C(140, 8, 30) }, d = "Rote Rosen kreisen um dich und verlieren ihre Blätter." },
	{ n = "Rubinsplitter", r = "m", p = 32000, f = { C(255, 40, 66), C(255, 140, 150), C(120, 0, 24) }, d = "Rubine kreisen als Schild und schießen auseinander." },
	{ n = "Roter Blitz", r = "m", p = 38000, f = { C(255, 40, 50), C(255, 190, 170), C(160, 0, 30) }, d = "Drei Kugelblitze rasen um dich, Blitze schlagen nach oben." },
	{ n = "Vulkan", r = "m", p = 42000, f = { C(255, 70, 24), C(255, 190, 70), C(120, 10, 6) }, d = "Unter dir reißt der Boden auf, Lava fliegt im Bogen." },
	{ n = "Blutmond", r = "m", p = 46000, f = { C(255, 46, 40), C(255, 170, 130), C(90, 0, 14) }, d = "Unter dir glüht ein roter Mond, der sich verfinstert. Fledermäuse kreisen." },
	{ n = "Dämonenschwingen", r = "m", p = 50000, f = { C(255, 30, 36), C(255, 130, 70), C(70, 0, 10) }, d = "Zwei riesige Flügel schlagen hinter dir." },
} :: { Stueck }

-- art: "wechsel" jede Kugel die nächste Farbe, "verlauf" vorn erste, hinten zweite Farbe, "funken" sprüht Funken, "schein" weicher Schein,
-- "nach" Spur bleibt kurz stehen, "regenbogen" läuft durch alle Farben, "komet" langer Schweif mit Funken, "dunkel" dunkler Kern mit hellem Rand, "zacken" Blitz,
-- "warnlicht" schwillt etwa einmal je Sekunde an, ein heller Abschnitt läuft hindurch,
-- "helix" zwei Bänder umeinander, "perlen" Kette aus hellen Stücken, "stachel" vorn spitz, hinten breit, davon tropft es herab
Z.SCHUESSE = {
	{ n = "Kirschrot", r = "c", p = 200, f = { C(255, 66, 72) }, d = "Leuchtend rote Kugeln." },
	{ n = "Himmelblau", r = "c", p = 200, f = { C(90, 180, 255) }, d = "Leuchtend blaue Kugeln." },
	{ n = "Grasgrün", r = "c", p = 200, f = { C(104, 236, 96) }, d = "Leuchtend grüne Kugeln." },
	{ n = "Orange", r = "c", p = 250, f = { C(255, 146, 44) }, d = "Leuchtend orange Kugeln." },
	{ n = "Schneeweiß", r = "c", p = 250, f = { C(246, 250, 255) }, d = "Blendend weiße Kugeln." },
	{ n = "Kaugummi", r = "u", p = 600, f = { C(255, 110, 196) }, d = "Knallig pinke Kugeln mit weichem Schein.", art = "schein" },
	{ n = "Türkis", r = "u", p = 650, f = { C(60, 236, 214) }, d = "Türkise Kugeln mit weichem Schein.", art = "schein" },
	{ n = "Limette", r = "u", p = 700, f = { C(196, 255, 60) }, d = "Giftig helle Kugeln mit weichem Schein.", art = "schein" },
	{ n = "Violett", r = "u", p = 750, f = { C(170, 96, 255) }, d = "Violette Kugeln mit weichem Schein.", art = "schein" },
	{ n = "Feuer und Flamme", r = "r", p = 1500, f = { C(255, 214, 90), C(255, 70, 20) }, d = "Vorn gelb, hinten rot glühend.", art = "verlauf" },
	{ n = "Eiszeit", r = "r", p = 1600, f = { C(240, 252, 255), C(70, 160, 255) }, d = "Vorn weiß, hinten eisblau.", art = "verlauf" },
	{ n = "Giftpfeil", r = "r", p = 1700, f = { C(210, 255, 90), C(30, 170, 60) }, d = "Vorn grell, hinten giftgrün.", art = "verlauf" },
	{ n = "Zuckerwatte", r = "r", p = 1800, f = { C(255, 150, 210), C(130, 210, 255) }, d = "Abwechselnd rosa und hellblau.", art = "wechsel" },
	{ n = "Goldregen", r = "e", p = 3800, f = { C(255, 206, 84), C(255, 244, 190) }, d = "Goldene Kugeln, die Funken sprühen.", art = "funken" },
	{ n = "Plasma", r = "e", p = 4200, f = { C(255, 90, 230), C(90, 200, 255) }, d = "Glühendes Plasma mit starkem Schein.", art = "plasma" },
	{ n = "Disco", r = "e", p = 4500, f = { C(255, 70, 90), C(255, 210, 60), C(80, 230, 120), C(70, 170, 255), C(200, 90, 255) }, d = "Jede Kugel hat eine andere Farbe.", art = "wechsel" },
	{ n = "Geisterlicht", r = "e", p = 4800, f = { C(150, 255, 226), C(232, 255, 250) }, d = "Die Spur bleibt kurz in der Luft stehen.", art = "nach" },
	{ n = "Regenbogen", r = "l", p = 9000, f = { C(255, 70, 90), C(255, 200, 60), C(80, 230, 120), C(70, 170, 255), C(190, 90, 255) }, d = "Jeder Schuss ist ein ganzer Regenbogen.", art = "regenbogen" },
	{ n = "Kometenschweif", r = "l", p = 10000, f = { C(255, 252, 240), C(255, 140, 50) }, d = "Ein langer, glühender Schweif mit Funken.", art = "komet" },
	{ n = "Schwarze Materie", r = "l", p = 11000, f = { C(24, 10, 40), C(190, 90, 255) }, d = "Ein schwarzer Strahl mit violettem Rand.", art = "dunkel" },
	{ n = "Blitzschlag", r = "l", p = 12000, f = { C(224, 242, 255), C(90, 160, 255) }, d = "Kein Strich, sondern ein gezackter Blitz.", art = "zacken" },
} :: { Stueck }

-- Abschuss-Effekte: So zerfällt ein Roboter, den man besiegt hat. Alle sehen es. Reine Zierde, höchstens 2,6 s, verdeckt niemanden (AbgangBahn.luau).
-- Diese hier erspielt man; ab Nummer 1001 kommen die aus dem Laden dazu (Kaufteile.luau). In Kisten, Sammlung und bei Bots gibt es sie nicht.
Z.EFFEKTE = {
	{ n = "Frostbruch", r = "u", p = math.huge, f = { C(190, 236, 255), C(120, 196, 255), C(238, 250, 255) }, d = "Besiegte Roboter gefrieren und zerspringen zu Eis.", art = "frost", ab = { k = "kills", v = 100 } },
	{ n = "Schaumparty", r = "r", p = 1800, f = { C(170, 226, 255), C(255, 190, 236), C(206, 255, 226) }, d = "Aus besiegten Robotern steigen schillernde Blasen auf.", art = "blasen" },
	{ n = "Goldschrauben", r = "e", p = 4500, f = { C(255, 196, 66), C(255, 222, 120), C(214, 146, 40) }, d = "Besiegte Roboter zerspringen in goldene Schrauben.", art = "gold" },
} :: { Stueck }

-- Die drei Sorten: liste, Feld im Spielstand für den Besitz und für das Getragene, Attribut an der Figur, Wort für Meldungen
export type Sorte = { liste: { Stueck }, besitz: string, wahl: string, wort: string }
Z.SORTEN = {
	a = { liste = Z.AUREN, besitz = "auren", wahl = "aura", wort = "Aura" },
	s = { liste = Z.SCHUESSE, besitz = "schuesse", wahl = "schuss", wort = "Schussfarbe" },
	e = { liste = Z.EFFEKTE, besitz = "effekte", wahl = "effekt", wort = "Abschuss-Effekt" },
} :: { [string]: Sorte }

-- Ein Stück heraussuchen; nil bei allem, was es nicht gibt (Nummern kommen auch vom Rechner des Spielers – nie ungeprüft benutzen)
function Z.stueck(sorte: any, nr: any): Stueck?
	local s = if type(sorte) == "string" then Z.SORTEN[sorte] else nil
	if not s or type(nr) ~= "number" or nr ~= math.floor(nr) then return nil end
	return s.liste[nr]
end
-- Besitzt der Spieler dieses Stück? (0 = „ohne“, das hat jeder)
function Z.hat(p: any, sorte: string, nr: number): boolean
	local s = Z.SORTEN[sorte]
	if not s then return false end
	if nr == 0 then return true end
	local x = Z.stueck(sorte, nr)
	if x and x.ab and p and type(p.st) == "table" and (tonumber(p.st[x.ab.k]) or 0) >= x.ab.v then return true end
	local b = p and p[s.besitz]
	return type(b) == "table" and b[tostring(nr)] == true
end
-- Was gerade getragen wird, 0 = nichts (auch wenn etwas Unbekanntes oder nicht Gekauftes eingetragen ist)
function Z.traegt(p: any, sorte: string): number
	local s = Z.SORTEN[sorte]
	local nr = s and p and p[s.wahl]
	return if type(nr) == "number" and nr > 0 and Z.stueck(sorte, nr) and Z.hat(p, sorte, nr) then nr else 0
end

return Z
