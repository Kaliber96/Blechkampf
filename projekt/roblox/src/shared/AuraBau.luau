--!strict
-- Bauanleitungen aller Auren aus Zier.luau: je Aura eine Funktion mit demselben Namen. Den Baukasten (w) gibt AuraBild.luau.
-- Eine Aura besteht aus Lichtschichten: Schein hinter dem Körper, Licht am Boden, Flammen/Funken, Leuchtbänder, Strahlen, Zeichen und Kreise.
-- Dieselbe Bauanleitung gilt in der Spielwelt und für das Bild im Menü. Maße in Studs für einen normalen Roboter, 0 = Sohlen, −Z = vorn.
-- Das Wichtigste zuerst und mit rang = 1: Auf schwachen Geräten ist nach wenigen Schichten Schluss (rang 2 = ab „Mittel“, 3 = nur „Hoch“).
-- Hier wird nur zusammengesetzt: Die Muster stehen in AuraWerk.luau, die Auren selbst in AuraTeil1 bis AuraTeil7 (eine Datei allein wäre zu groß) und AuraKauf (VIP, aus dem Laden).
local Werk = require(script.Parent.AuraWerk)
local Teil1, Teil2, Teil3, Teil4, Kauf = require(script.Parent.AuraTeil1), require(script.Parent.AuraTeil2), require(script.Parent.AuraTeil3), require(script.Parent.AuraTeil4), require(script.Parent.AuraKauf)
local Teil5, Teil6 = require(script.Parent.AuraTeil5), require(script.Parent.AuraTeil6) -- 5: Warnlichter aus dem Laden, 6: neue Teile mit Datum (Neuheiten.luau)
local Teil7 = require(script.Parent.AuraTeil7) -- aus dem Blech-Pass (Passmonat.luau)
export type Stein = Werk.Stein
export type Gruppe = Werk.Gruppe
export type Quelle = Werk.Quelle
export type Band = Werk.Band
export type Strahl = Werk.Strahl
export type Zeichen = Werk.Zeichen
export type Stift = Werk.Stift
export type Siegel = Werk.Siegel
export type Bauer = Werk.Bauer
type Bauplan = { BAU: { [string]: (Bauer) -> () }, BODEN: { [string]: (Bauer) -> (number) -> () } }
local B = {}
B.weich = Werk.weich

local BAU: { [string]: (Bauer) -> () } = {}
B.BAU = BAU
-- So viel Platz braucht eine Aura im Bild des Menüs: Höhe über den Sohlen und Breite zu jeder Seite (ohne Eintrag das Übliche)
local PLATZ: { [string]: { number } } = {
	["Phönixglut"] = { 6.7, 4.4 }, ["Matrixregen"] = { 6.4, 3.4 }, ["Supernova"] = { 6.6, 4 }, ["Schwarzes Loch"] = { 6.2, 3.8 }, ["Donnergott"] = { 7.5, 3.4 }, ["Kaiserglanz"] = { 7.5, 3.8 }, ["Drachenfeuer"] = { 6.3, 3.6 }, ["Regenbogen-Prisma"] = { 7.6, 3.6 },
	["Rosenregen"] = { 6.8, 3.7 }, ["Rubinsplitter"] = { 5.9, 3.6 }, ["Roter Blitz"] = { 6.4, 3.5 }, ["Vulkan"] = { 6.6, 3.7 }, ["Blutmond"] = { 6.8, 4.3 }, ["Dämonenschwingen"] = { 7, 4.7 },
	["Goldnieten"] = { 5.9, 3.7 },
	["Himmelslaternen"] = { 7, 3.7 },
	["Eisbruch"] = { 6, 3.8 },
}
function B.platz(name: string): (number, number)
	local p = PLATZ[name]
	return if p then p[1] else 5.7, if p then p[2] else 3.5
end

-- ---------- die Kreise selbst: BODEN[Name](w) baut sie und dreht sie; zurück kommt puls(k): kurz aufleuchten ----------
local BODEN: { [string]: (Bauer) -> (number) -> () } = {}
for _, teil: Bauplan in { Teil1, Teil2, Teil3, Teil4, Teil5, Teil6, Teil7, Kauf } :: { Bauplan } do
	for name, baue in teil.BAU do BAU[name] = baue end
	for name, zeichne in teil.BODEN do
		-- Jeder Bodenkreis sagt an, wann er anfängt und aufhört
		local function kreis(w: Bauer): (number) -> ()
			w.boden(true)
			local puls = zeichne(w)
			w.boden(false)
			return puls
		end
		BODEN[name], teil.BODEN[name] = kreis, kreis -- die Bauanleitungen rufen ihren Kreis selbst auf
	end
end
-- Hat diese Aura eine Bauanleitung und einen eigenen Kreis am Boden? (für die Prüfungen)
function B.kreis(name: string): boolean return BODEN[name] ~= nil end
return B
