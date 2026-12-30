--!strict
-- Begehbare Räume auf den Karten 1 bis 20 (29.12., Wunsch des Besitzers: „Auch die anderen Karten bekommen mehr begehbare Räume, passend zum Stil“).
-- Jedes Haus: 24 × 18 Studs, zwei Türen gegenüber (9 breit, 9 hoch), fünf Fenster zum Durchschießen, innen 16 × 16 Studs frei. An einer Stirnwand steht
-- der Blickfang, gegenüber die übrige Einrichtung. Wo die Häuser stehen: shared/InnenDaten.luau. Was drinsteht: Innenbild1 bis 3. Außenformen: Innenform.
--   1. IN.einplanen (am Ende von Kulisse.vergroessern): Wände, Stürze und Dach kommen als Einträge in m.parts. Damit kennen sie von Anfang an alle: Wegenetz,
--      Startpunkte, Schummel-Schutz und die Zierde, die ihnen Platz lässt. Gewürfelte Deckung am selben Ort fällt weg (nie etwas aus dem Kartenplan selbst).
--   2. IN.bauen (Karten.luau, nach den Wandbildern, vor den Hüllen): sichtbare Wände, Dach und Möbel.
-- Kein Zufall: Der Zufallsstrom der Karte bleibt unberührt.
local RS = game:GetService("ReplicatedStorage")
local Takt = require(RS.Shared.Takt)
local ID = require(RS.Shared.InnenDaten)
local KB = require(RS.Shared.Kartenbild)
local StoffDaten = require(RS.Shared.StoffDaten)
local Zg = require(script.Parent.Innenzeug)
local FORM = require(script.Parent.Innenform)
local BILDER = { require(script.Parent.Innenbild1), require(script.Parent.Innenbild2), require(script.Parent.Innenbild3) }

local IN = {}
IN.ART = "innen" -- Eintrag 7 in m.parts; Eintrag 8 = Teil des Hauses, 9 = Nummer des Hauses
IN.WEG = "weg" -- hier stand gewürfelte Deckung (Eintrag bleibt leer stehen, damit die Nummern der übrigen Teile und damit ihr Aussehen gleich bleiben)

local PI = math.pi
-- So hoch liegt der Fußboden: über allem Flachen, das draußen auf dem Boden liegt – Karte 0,2, Pfützen 0,225 (Weichfleck), Bild der Kartenmitte 0,212 (Mittelbild.TIEF) –
-- und unter den Schatten 0,26 (Bodenlicht); der Teppich liegt darüber. Bis R-4.9 waren es 0,21: Das Bild der Kartenmitte sah im Haus heraus, der Teppich lag auf Höhe der Schatten.
local BODEN = 0.25
local M = Enum.Material
local c = Color3.fromRGB

type Haus = { x: number, y: number, b: number, t: number, quer: boolean, spiegel: boolean, bild: string }
type Stoff = { any } -- Farbe, Material
export type Stil = { wand: Stoff, holz: Stoff, dach: string, ziegel: Stoff, boden: Stoff, teppich: Stoff?, licht: Color3 }

local STIL: { [string]: Stil } = {
	["Werkhalle"] = { wand = { c(144, 160, 158), M.Metal }, holz = { c(232, 172, 54), M.Metal }, dach = "technik", ziegel = { c(84, 94, 112), M.Metal }, boden = { c(142, 146, 152), M.Concrete }, teppich = { c(112, 120, 132), M.DiamondPlate }, licht = c(255, 226, 180) },
	["Neonkreuzung"] = { wand = { c(146, 132, 208), M.Metal }, holz = { c(52, 44, 92), M.Metal }, dach = "technik", ziegel = { c(62, 52, 108), M.Metal }, boden = { c(120, 114, 168), M.Metal }, teppich = { c(150, 74, 158), M.SmoothPlastic }, licht = c(214, 190, 255) },
	["Tempelhof"] = { wand = { c(226, 210, 172), M.Limestone }, holz = { c(150, 104, 66), M.Wood }, dach = "sattel", ziegel = { c(196, 108, 72), M.ClayRoofTiles }, boden = { c(206, 190, 150), M.Limestone }, teppich = { c(72, 134, 152), M.Carpet }, licht = c(255, 220, 160) },
	["Mondbasis"] = { wand = { c(226, 232, 242), M.Metal }, holz = { c(250, 168, 88), M.Metal }, dach = "tonne", ziegel = { c(214, 222, 234), M.Metal }, boden = { c(190, 198, 214), M.Metal }, teppich = { c(112, 122, 142), M.DiamondPlate }, licht = c(200, 232, 255) },
	["Gletscher"] = { wand = { c(178, 128, 90), M.WoodPlanks }, holz = { c(240, 244, 248), M.Wood }, dach = "schnee", ziegel = { c(244, 248, 254), M.Snow }, boden = { c(196, 154, 110), M.WoodPlanks }, teppich = { c(196, 84, 70), M.Carpet }, licht = c(255, 210, 150) },
	["Wüstenfort"] = { wand = { c(232, 188, 134), M.Sandstone }, holz = { c(132, 86, 54), M.Wood }, dach = "flach", ziegel = { c(210, 158, 104), M.Sandstone }, boden = { c(222, 186, 140), M.Sandstone }, teppich = { c(46, 146, 152), M.Carpet }, licht = c(255, 214, 150) },
	["Lavagrube"] = { wand = { c(128, 112, 114), M.Basalt }, holz = { c(156, 150, 160), M.Metal }, dach = "flach", ziegel = { c(88, 78, 82), M.Rock }, boden = { c(116, 104, 106), M.Slate }, teppich = { c(112, 92, 90), M.DiamondPlate }, licht = c(255, 190, 130) },
	["Dachgarten"] = { wand = { c(236, 190, 154), M.Brick }, holz = { c(240, 236, 226), M.Wood }, dach = "garten", ziegel = { c(112, 168, 88), M.Grass }, boden = { c(194, 148, 100), M.WoodPlanks }, teppich = { c(128, 184, 108), M.Carpet }, licht = c(255, 226, 170) },
	["Containerhafen"] = { wand = { c(96, 158, 178), M.WoodPlanks }, holz = { c(242, 238, 228), M.Wood }, dach = "sattel", ziegel = { c(178, 84, 66), M.WoodPlanks }, boden = { c(190, 150, 108), M.WoodPlanks }, teppich = { c(226, 214, 180), M.Carpet }, licht = c(255, 224, 170) },
	["Kristallhöhle"] = { wand = { c(164, 122, 90), M.WoodPlanks }, holz = { c(116, 82, 60), M.Wood }, dach = "sattel", ziegel = { c(112, 92, 134), M.Rock }, boden = { c(132, 114, 150), M.Slate }, teppich = { c(104, 66, 146), M.Carpet }, licht = c(230, 200, 255) },
	["Turmarena"] = { wand = { c(204, 200, 196), M.Concrete }, holz = { c(240, 150, 66), M.Metal }, dach = "technik", ziegel = { c(98, 106, 132), M.Metal }, boden = { c(140, 146, 164), M.Concrete }, teppich = { c(74, 112, 160), M.Carpet }, licht = c(255, 222, 180) },
	["Polarstation"] = { wand = { c(226, 116, 70), M.WoodPlanks }, holz = { c(242, 246, 250), M.Wood }, dach = "schnee", ziegel = { c(244, 248, 254), M.Snow }, boden = { c(196, 154, 110), M.WoodPlanks }, teppich = { c(70, 124, 164), M.Carpet }, licht = c(255, 216, 160) },
	["Schrottplatz"] = { wand = { c(198, 146, 108), M.CorrodedMetal }, holz = { c(96, 168, 176), M.Metal }, dach = "technik", ziegel = { c(110, 116, 128), M.Metal }, boden = { c(146, 144, 142), M.Concrete }, teppich = { c(118, 124, 134), M.DiamondPlate }, licht = c(255, 220, 170) },
	["Großstadt"] = { wand = { c(196, 124, 100), M.Brick }, holz = { c(70, 84, 104), M.Metal }, dach = "flach", ziegel = { c(176, 178, 184), M.Concrete }, boden = { c(176, 176, 180), M.Concrete }, teppich = { c(206, 206, 210), M.SmoothPlastic }, licht = c(255, 228, 190) },
	["Neon-Distrikt"] = { wand = { c(150, 140, 206), M.SmoothPlastic }, holz = { c(84, 226, 255), M.Neon }, dach = "technik", ziegel = { c(84, 74, 138), M.Metal }, boden = { c(120, 114, 164), M.Concrete }, teppich = { c(206, 84, 160), M.Carpet }, licht = c(214, 200, 255) },
	["Tempelruinen"] = { wand = { c(214, 202, 168), M.Limestone }, holz = { c(150, 134, 100), M.Limestone }, dach = "stufen", ziegel = { c(192, 180, 146), M.Limestone }, boden = { c(196, 184, 150), M.Limestone }, teppich = { c(128, 164, 92), M.Grass }, licht = c(255, 224, 160) },
	["Frostfestung"] = { wand = { c(176, 214, 236), M.Ice }, holz = { c(150, 106, 74), M.Wood }, dach = "schnee", ziegel = { c(244, 248, 254), M.Snow }, boden = { c(192, 150, 108), M.WoodPlanks }, teppich = { c(66, 112, 172), M.Carpet }, licht = c(255, 214, 150) },
	["Vulkankrater"] = { wand = { c(150, 136, 140), M.Basalt }, holz = { c(222, 152, 76), M.Metal }, dach = "technik", ziegel = { c(104, 96, 104), M.Metal }, boden = { c(128, 118, 122), M.Slate }, teppich = { c(120, 116, 126), M.DiamondPlate }, licht = c(255, 196, 140) },
	["Atomsiedlung"] = { wand = { c(168, 220, 204), M.SmoothPlastic }, holz = { c(252, 240, 214), M.SmoothPlastic }, dach = "flach", ziegel = { c(244, 146, 128), M.SmoothPlastic }, boden = { c(236, 220, 188), M.SmoothPlastic }, teppich = { c(244, 156, 146), M.Carpet }, licht = c(255, 230, 180) },
	["Kirschgarten"] = { wand = { c(238, 228, 206), M.Concrete }, holz = { c(96, 62, 46), M.Wood }, dach = "pagode", ziegel = { c(74, 92, 102), M.RoofShingles }, boden = { c(196, 164, 112), M.WoodPlanks }, teppich = { c(150, 172, 112), M.Carpet }, licht = c(255, 214, 150) },
}
IN.STIL = STIL
IN.FORM = FORM -- eigene Außenform je Haus (Innenform.luau); wo keine steht, gilt das einfache Haus aus STIL

-- Alle Häuser einer Karte als Rechtecke im Plan
local function haeuser(name: string, W: number): { Haus }
	local l: { Haus } = {}
	for _, p in ID.PLAN[name] or {} do
		local b, t = if p.quer then ID.BREIT else ID.LANG, if p.quer then ID.LANG else ID.BREIT
		local x = if p.paar then p.x else W / 2 - b / 2
		table.insert(l, { x = x, y = p.y, b = b, t = t, quer = p.quer, spiegel = false, bild = p.bild })
		if p.paar then table.insert(l, { x = W - x - b, y = p.y, b = b, t = t, quer = p.quer, spiegel = true, bild = p.bild }) end
	end
	return l
end

-- Die festen Teile eines Hauses, gemessen von seiner Mitte: x entlang der langen Seite. x0, x1, z0, z1, y0, y1, was
type Quader = { any }
local QUADER: { Quader } = {}
do
	local L, B, w, T = ID.LANG / 2, ID.BREIT / 2, ID.WAND, ID.TUER / 2
	local f, s = ID.FENSTER, ID.STIRN
	for _, v in { -1, 1 } do
		local z0, z1 = if v < 0 then -B else B - w, if v < 0 then -B + w else B
		for _, u in { -1, 1 } do
			local function stueck(a: number, b: number, y0: number, y1: number, was: string)
				table.insert(QUADER, { if u < 0 then -b else a, if u < 0 then -a else b, z0, z1, y0, y1, was })
			end
			stueck(T, f.innen, 0, ID.STURZ, "pfosten")
			stueck(f.aussen, L, 0, ID.STURZ, "ecke")
			stueck(f.innen, f.aussen, 0, f.unten, "bruestung")
			table.insert(QUADER, { L - w, L, if v < 0 then -B + w else s.halb, if v < 0 then -s.halb else B - w, 0, ID.HOCH, "stirn" })
			if u < 0 then QUADER[#QUADER] = nil end -- nur einmal je Seite
		end
		table.insert(QUADER, { -L, L, z0, z1, ID.STURZ, ID.HOCH, "sturz" })
	end
	table.insert(QUADER, { L - w, L, -s.halb, s.halb, 0, s.unten, "bruestung" })
	table.insert(QUADER, { L - w, L, -s.halb, s.halb, s.oben, ID.HOCH, "sturz" })
	table.insert(QUADER, { -L, -L + w, -B + w, B - w, 0, ID.HOCH, "blickwand" })
	table.insert(QUADER, { -L, L, -B, B, ID.HOCH, ID.HOCH + ID.DACH, "dach" })
end
IN.QUADER = QUADER

-- Abstand zweier Rechtecke im Plan (x, y, Breite, Tiefe); negativ = sie überschneiden sich
local function abstand(p: any, x: number, y: number, b: number, t: number): number
	return math.max(p[1] - (x + b), x - (p[1] + p[3]), p[2] - (y + t), y - (p[2] + p[4]))
end

-- res: die fertig gewürfelte Karte; n: so viele ihrer Teile stammen aus dem Kartenplan selbst (die bleiben immer stehen)
function IN.einplanen(res: any, n: number)
	local alle = haeuser(res.n, res.w)
	if #alle == 0 then return end
	local teile: { { any } } = res.parts
	local weg: { [number]: boolean } = {}
	for _, h in alle do
		for i = n + 1, #teile do
			local p = teile[i]
			local art = p[7]
			if art == "hallenwand" or art == "hallendach" or art == "teewand" or art == "teedach" then continue end
			local vorTuer = if h.quer then abstand(p, h.x - ID.VORPLATZ, h.y + 5, h.b + 2 * ID.VORPLATZ, h.t - 10) else abstand(p, h.x + 5, h.y - ID.VORPLATZ, h.b - 10, h.t + 2 * ID.VORPLATZ)
			if abstand(p, h.x, h.y, h.b, h.t) < ID.ABSTAND or vorTuer < 0 then weg[i] = true end
		end
	end
	-- Winkelmauern bestehen aus zwei Stücken: beide oder keines
	for i in table.clone(weg) do
		if teile[i][7] or teile[i][6] ~= 5.5 then continue end
		for j = n + 1, #teile do
			local q = teile[j]
			if not q[7] and q[6] == 5.5 and abstand(q, teile[i][1], teile[i][2], teile[i][3], teile[i][4]) < 0.05 then weg[j] = true end
		end
	end
	for i in weg do teile[i] = { -1000, -1000, 0, 0, -5, -5, IN.WEG } end
	for nr, h in alle do
		local mx, my = h.x + h.b / 2, h.y + h.t / 2
		for _, q in QUADER do
			-- quer: die lange Seite läuft entlang y, und zwar von +y nach −y (wie eine Vierteldrehung)
			local x0, x1, y0, y1 = q[1], q[2], q[3], q[4]
			if h.quer then x0, x1, y0, y1 = q[3], q[4], -q[2], -q[1] end
			if h.spiegel then x0, x1 = -x1, -x0 end
			table.insert(teile, { mx + x0, my + y0, x1 - x0, y1 - y0, q[5], q[6], IN.ART, q[7], nr })
		end
	end
	res.innen = alle
	res.wurf = ID.WURF[res.n]
end

-- Alle Bauten ohne die begehbaren Häuser und ohne Weggenommenes: danach verteilt Weltding.boden Büsche, Steine und Kisten an den Wänden
function IN.ohne(m: any): { { any } }
	if not m.innen then return m.parts end
	local rest = {}
	for _, p in m.parts do if p[7] ~= IN.ART and p[7] ~= IN.WEG then table.insert(rest, p) end end
	return rest
end

local function dunkler(f: Color3, t: number): Color3 return f:Lerp(Color3.new(0, 0, 0), t) end
local function heller(f: Color3, t: number): Color3 return f:Lerp(Color3.new(1, 1, 1), t) end

-- Dach, Rahmen, Boden: alles, was jedes Haus hat (b = Mitte am Boden, X = lange Seite). form: baut Sockel, Ecken und Dach selbst
local function rohbau(b: CFrame, s: Stil, form: any?)
	local L, B, H, T = ID.LANG, ID.BREIT, ID.HOCH, ID.TUER
	local hf: Color3, hm: Enum.Material = s.holz[1], s.holz[2]
	local zf: Color3, zm: Enum.Material = s.ziegel[1], s.ziegel[2]
	local K, V, S, Q = Zg.K, Zg.V, Zg.S, Zg.Q
	Zg.grund(b)
	K(L - 2, BODEN, B - 0.1, 0, 0, 0, s.boden[1], s.boden[2]):SetAttribute("Hausboden", true) -- Anbau.luau räumt darauf frei
	if s.teppich then K(10, 0.05, 9, 0.2, BODEN, 0, s.teppich[1], s.teppich[2]) end
	-- Rahmen um die Türen und Bänke unter den Fenstern
	for _, v in { -1, 1 } do
		local z = v * (B / 2 + 0.12)
		for _, u in { -1, 1 } do
			if not form then K(0.6, ID.STURZ, 0.5, u * (T / 2 + 0.34), 0, z, hf, hm) end -- 0,04 hinter der Türkante: bündig würden Rahmen und Wand flackern
			K(4.5, 0.3, 1.5, u * 8.1, ID.FENSTER.unten - 0.12, v * (B / 2 - 0.5), hf, hm)
		end
		if not form then K(L + 0.2, 0.7, 0.5, 0, ID.STURZ - 0.05, z, hf, hm) end
	end
	K(1.5, 0.3, ID.STIRN.halb * 2 + 0.4, L / 2 - 0.5, ID.STIRN.unten - 0.12, 0, hf, hm)
	if not form then
		for _, u in { -1, 1 } do for _, v in { -1, 1 } do K(0.6, H, 0.6, u * (L / 2 + 0.05), 0, v * (B / 2 + 0.05), hf, hm) end end
	end
	-- zwei Balken unter der Decke, an einem langen Leuchtkörper hängt die eine Lampe
	for _, u in { -1, 1 } do K(0.6, 0.6, B - 2, u * 5, H - 0.6, 0, hf, hm) end
	if form then
		form.bau(b)
		Zg.grund(b)
		return
	end
	-- Dach
	local o = H + ID.DACH
	if s.dach == "pagode" or s.dach == "sattel" or s.dach == "schnee" then
		local weit = if s.dach == "pagode" then 2.4 else 1.4
		local hoch = if s.dach == "schnee" then 5.6 else 4.8
		K(L + weit, 0.5, B + weit, 0, o - 0.3, 0, dunkler(zf, 0.3), zm)
		for _, v in { -1, 1 } do V(L + weit * 0.5, hoch, (B + weit * 0.5) / 2, 0, o + 0.2, v * (B + weit * 0.5) / 4, zf, zm, if v > 0 then PI else 0) end
		Q(L + weit * 0.5 + 0.6, 0.9, 0, o + hoch + 0.2, 0, if s.dach == "schnee" then zf else dunkler(zf, 0.25), zm)
	elseif s.dach == "stufen" then -- flache Kuppel aus vier Stufen
		for i = 0, 3 do K(L + 0.6 - i * 4.4, 1.1, B + 0.6 - i * 4, 0, o - 0.2 + i * 1.1, 0, if i % 2 == 0 then zf else heller(zf, 0.08), zm) end
	elseif s.dach == "tonne" then
		for i = 0, 3 do K(L + 0.8, ({ 1.4, 1.2, 0.9, 0.5 })[i + 1], ({ B + 0.8, B - 2, B - 6, B - 11 })[i + 1], 0, o - 0.2 + ({ 0, 1.4, 2.6, 3.5 })[i + 1], 0, if i % 2 == 0 then zf else heller(zf, 0.06), zm) end
	elseif s.dach == "garten" then -- Wiese auf dem Dach
		K(L + 0.9, 0.9, B + 0.9, 0, o - 0.3, 0, hf, hm)
		K(L - 0.4, 0.5, B - 0.4, 0, o + 0.5, 0, zf, zm)
		for i, p in { { -8, -4, 3.4 }, { -5.5, 4, 2.6 }, { 7, -3, 3 }, { 8.5, 5, 2.4 } } do K(p[3], 2 + i % 2, p[3], p[1], o + 0.8, p[2], heller(zf, 0.1), M.LeafyGrass, nil, i) end
	else -- flach mit Brüstung
		for _, v in { -1, 1 } do
			K(L + 0.9, 1.3, 0.7, 0, o - 0.3, v * (B / 2 + 0.1), zf, zm)
			K(0.7, 1.3, B - 0.5, v * (L / 2 + 0.1), o - 0.3, 0, zf, zm)
		end
		if s.dach == "technik" then
			K(6, 1.8, 4, -5, o, 2, dunkler(zf, 0.1), zm)
			S(0.5, 3, -5, o + 1.8, 2, hf, hm)
			Q(9, 1, 4, o + 0.8, -3, heller(zf, 0.2), zm)
		end
	end
end

-- Lässt sich dieses eingebaute Material auf der Karte mit einem ihrer Stoffe zeigen? (nur große Flächen, sonst nichts Neues zu laden)
local function stoffFuer(bild: any?): { [Enum.Material]: { string } }
	local l: { [Enum.Material]: { string } } = {}
	for _, name in if bild then KB.stoffe(bild) else {} do
		local v = StoffDaten.VARIANTEN[name]
		local m = if v then v[1] :: Enum.Material else nil
		if m then
			local n = l[m] or {}
			table.insert(n, name)
			l[m] = n
		end
	end
	return l
end

type Bau = { raus: () -> (), rein: () -> () }
-- ord: Kartenmodell (feste Wände), deko: Zierde (Möbel; kommen beim sanften Umbau nach und nach). Zurück kommt ein Griff: Das Anstreichen der Karte
-- (KB.anstreichen) ist für die alten Wände gedacht, solange nimmt man die Häuser heraus
function IN.bauen(ord: Instance, deko: Instance, m: any, nacht: boolean, bild: any?): Bau
	local modelle: { { Instance } } = {}
	local W, H = m.w :: number, m.h :: number
	local s = STIL[m.n]
	if s and m.innen then
		local stoffe = stoffFuer(bild)
		local function stoff(p: BasePart, ab: number, wunsch: string?)
			if math.max(p.Size.X, p.Size.Y, p.Size.Z) < ab then return end
			if wunsch and table.find(stoffe[p.Material] or {}, wunsch) then
				KB.auftragen(p, wunsch)
				return
			end
			local e, f = StoffDaten.EINGEBAUT[p.Material] or Color3.new(1, 1, 1), p.Color
			for _, n in stoffe[p.Material] or {} do
				-- Ein dunkles Bild kann eine helle Farbe nicht zeigen: Dann bleibt das eingebaute Material
				local b = StoffDaten.VARIANTEN[n][2] :: Color3
				if math.max(f.R * e.R / b.R, f.G * e.G / b.G, f.B * e.B / b.B) <= 1.1 then
					KB.auftragen(p, n)
					return
				end
			end
		end
		-- Der Schein um leuchtende Bodenlinien (0,33 hoch) käme durch den Boden der Häuser: etwas tiefer
		for _, t in ord:GetDescendants() do
			if t.Name == "Lichthof" and t:IsA("BasePart") and t.Size.Y < 0.7 and t.Position.Y < 0.1 and math.max(t.Size.X, t.Size.Z) > 100 then t.Position -= Vector3.new(0, 0.2, 0) end
		end
		local feste: { Model } = {}
		for nr in m.innen :: { Haus } do
			local mo = Instance.new("Model")
			mo.Name = "Innenbau"
			feste[nr] = mo
		end
		local hell = if nacht then Zg.NACHT else 1
		for _, p in m.parts :: { { any } } do
			if p[7] ~= IN.ART then continue end
			Takt.punkt()
			local t = Instance.new("Part")
			t.Name = "Innenwand"
			t.Anchored = true
			t.Size = Vector3.new(p[3], p[6] - p[5], p[4])
			t.Position = Vector3.new(p[1] + p[3] / 2 - W / 2, (p[5] + p[6]) / 2, p[2] + p[4] / 2 - H / 2)
			local form = FORM[m.n] and FORM[m.n][m.innen[p[9]].bild]
			local st = if form and p[8] ~= "dach" then form.wand[p[8]] or form.wand.wand elseif p[8] == "dach" and s.holz[2] == M.Wood then { heller(s.holz[1], 0.25), s.holz[2] } elseif p[8] == "dach" then { heller(s.wand[1], 0.15), s.wand[2] } else s.wand
			local f = st[1] :: Color3
			t.Color = Color3.new(f.R * hell, f.G * hell, f.B * hell)
			t.Material = st[2]
			t.TopSurface, t.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			t.Parent = feste[p[9]]
			stoff(t, if form then 1.5 else 6, st[3] :: string?)
		end
		for nr, h in m.innen :: { Haus } do
			local mo = Instance.new("Model")
			mo.Name = "Innenraum"
			-- gebaut wird immer das linke Haus; das rechte entsteht durch Spiegeln jedes Teils
			local x = (if h.spiegel then W - h.x - h.b else h.x) + h.b / 2 - W / 2
			local b = CFrame.new(x, 0, h.y + h.t / 2 - H / 2) * (if h.quer then CFrame.Angles(0, PI / 2, 0) else CFrame.new())
			Zg.beginn(mo, h.spiegel, nacht)
			local form = FORM[m.n] and FORM[m.n][h.bild]
			rohbau(b, s, form)
			for _, t in mo:GetChildren() do stoff(t :: BasePart, if form then 3.2 else 6) end
			local e = BILDER[1][h.bild] or BILDER[2][h.bild] or BILDER[3][h.bild]
			if e then
				Zg.grund(b * CFrame.new(-ID.LANG / 2 + ID.WAND, BODEN, 0) * CFrame.Angles(0, PI / 2, 0))
				e.blick()
				Zg.grund(b * CFrame.new(ID.LANG / 2 - ID.WAND, BODEN, 0) * CFrame.Angles(0, -PI / 2, 0))
				e.gegen()
				Zg.grund(b)
				if e.mitte then e.mitte() end
			end
			Zg.grund(b)
			Zg.lampe(Zg.K(4.5, 0.3, 0.8, 0, ID.HOCH - 0.3, 0, s.licht, M.Neon), s.licht)
			mo.Parent = deko
			feste[nr].Parent = ord
			table.insert(modelle, { feste[nr], ord })
			table.insert(modelle, { mo, deko })
		end
	end
	return {
		raus = function() for _, e in modelle do e[1].Parent = nil end end,
		rein = function() for _, e in modelle do e[1].Parent = e[2] end end,
	}
end

return IN
