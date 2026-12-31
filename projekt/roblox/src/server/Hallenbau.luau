--!strict
-- Hallenbau (25.12.): der Rohbau der Lobby. Boden aus Betonplatten, Wand mit Stahlstützen, im Norden die Fensterfront zum Landedeck und zur Stadt, Dach auf
-- Fachwerkbindern mit offenem Auge in der Mitte, Laufgang im Obergeschoss mit zwei Treppen. Maße: shared/Hallenmass.luau.
local HM = require(game:GetService("ReplicatedStorage").Shared.Hallenmass)
local W = require(script.Parent.Hallenzeug)

local B = {}
local M = Enum.Material
local V = Vector3.new
local F, S = W.F, W.S
local PI = math.pi
local kasten, walze, keil, balken = W.kasten, W.walze, W.keil, W.balken
-- Grundlage an einem Ort (x, z), gedreht wie W.platz
local function stelle(x: number, z: number): CFrame return W.platz(HM.richtung(x, z)) end
local FELDER = 360 / HM.FELD
local HOCH = HM.HOCH
local function welt(grad: number, r: number, y: number): Vector3 return W.mitte + HM.ort(grad, r) + V(0, y, 0) end
-- Breite, mit der n Stücke auf dem Kreis r lückenlos aneinanderstoßen
local function sehne(r: number, grad: number): number return 2 * r * math.tan(math.rad(grad / 2)) end
B.sehne = sehne

-- Liegt dieses Wandstück in der Fensterfront?
local function fenster(grad: number): boolean
	local g = (grad + 180) % 360 - 180
	return math.abs(g) <= HM.FENSTER + 0.01
end
B.fenster = fenster

-- ---------- Boden ----------
-- Gleis im Osten (s = 1) oder Westen (−1): Mitte und Länge; +Z zeigt zum Koloss
function B.gleis(s: number): (CFrame, number)
	local koloss, tor = W.mitte + HM.KOLOSS, welt(s * HM.WERKSTATT, HM.RADIUS - 16, 0)
	return HM.strecke(koloss + (tor - koloss).Unit * (HM.SOCKEL_R + 2), tor)
end
function B.boden(o: Instance, mitte: Vector3)
	W.beginn(o, mitte)
	local null = CFrame.new(mitte)
	local z = W.zufall(4711)
	walze(null, 4, 2 * (HM.RADIUS + 8), 0, -2, 0, Color3.fromRGB(136, 133, 126), M.Concrete, S.boden, true, "Boden")
	-- Platte unter dem Koloss: Riffelblech mit dunklem Rand und abgelaufenen Warnmarken
	local unten = null + HM.KOLOSS
	walze(unten, 0.16, 2 * HM.SOCKEL_R + 3.4, 0, 0.02, 0, F.dunkel, M.Metal, nil, false, "Platte")
	walze(unten, 0.2, 2 * HM.SOCKEL_R, 0, 0.06, 0, F.riffel, M.DiamondPlate, S.riffel, false, "Platte")
	for i = 0, 29 do
		if z() > 0.16 then kasten(HM.platz(unten.Position, i * 12, HM.SOCKEL_R + 0.85), 2 + z() * 0.5, 0.06, 0.8, 0, 0.1, 0, W.dunkler(F.gelb, 0.12 + z() * 0.3), M.Concrete, nil, false, nil, 0.5, nil, "Feinheit") end
	end
	-- Fugen im Beton: strahlenförmig, nur einen Ton dunkler als der Estrich
	local FUGE = Color3.fromRGB(84, 82, 78)
	for i = 0, 11 do
		local b = W.platz(i * 30 + 7.5, 74)
		kasten(b, 0.2, 0.05, 104, 0, -0.005, 0, FUGE, M.Concrete, nil, false, nil, nil, nil, "Feinheit")
	end
	-- Hinter dem Koloss: ein Bild auf dem Boden, Reifenspuren in weitem Bogen und zwei Flicken aus Riffelblech
	local sued = kasten(null + V(0, 0, 77), 20, 0.04, 20, 0, 0.03, 0, F.dunkel, M.Metal, nil, false, nil, PI, nil, "Bodenbild")
	sued.Transparency = 1
	sued:SetAttribute("Wappen", "Skorpion feuer 0 oben")
	for i = 0, 3 do
		for _, r in { 66.5, 69.6 } do
			local g = 128 + i * 9
			kasten(W.platz(g, r), sehne(r, 9) * 1.06, 0.05, 0.85, 0, 0.017, 0, Color3.fromRGB(66, 64, 61), M.Asphalt, nil, false, nil, nil, nil, "Feinheit").Transparency = 0.5
		end
	end
	for i, q in { { 208, 72, 0.3 }, { 226, 66, -0.5 }, { 100, 88, 0.2 } } do kasten(W.platz(q[1], q[2]), 6.4 - i * 0.6, 0.08, 4.4, 0, 0.03, 0, W.dunkler(F.riffel, 0.12 * i), M.DiamondPlate, S.riffel, false, nil, q[3], nil, "Feinheit") end
	-- Startplatte vor dem Koloss: Hier kommt man an. Von ihr gehen die sieben Wege aus. Sie endet kurz vor der Platte des Kolosses: Bis R-4.11 war sie so groß,
	-- dass beide Platten ineinandersteckten (Meldung des Besitzers)
	local start = null + HM.START
	local rand = (HM.KOLOSS - HM.START).Magnitude - (HM.SOCKEL_R + 1.7) - 0.15
	walze(start, 0.14, 2 * rand, 0, 0.02, 0, F.dunkel, M.Metal, nil, false, "Platte")
	walze(start, 0.18, 2 * rand - 1.4, 0, 0.05, 0, F.rost2, M.CorrodedMetal, S.rost, false, "Platte")
	local bild = kasten(start, 11, 0.04, 11, 0, 0.17, 0, F.dunkel, M.Metal, nil, false, nil, nil, nil, "Startbild")
	bild.Transparency = 1
	bild:SetAttribute("Wappen", "Wolf rot 0 oben") -- das Bild malt jeder Rechner selbst (client/Wappen.luau)
	-- Wege zu den Portalen: erst eine schmale Stahlbahn, dann breite Platten mit Kabelkanälen und eingelassenen Lichtern in der Farbe des Portals.
	-- Über sie läuft auf jedem Rechner ein Schein zum Portal (Leben.luau)
	for nr, q in HM.PORTALE do
		local von = mitte + HM.START
		local ziel = mitte + V(q.x, 0, q.z)
		local hin = (ziel - von).Unit
		local lang = (ziel - von).Magnitude - 9.5
		local schmal, sl = HM.strecke(von + hin * (rand + 0.25), von + hin * 29)
		-- 2 Studs breit: So berühren sich zwei Bahnen auch direkt an der Startplatte nicht (kleinster Winkel zwischen zwei Portalen: 15,7 Grad)
		local h = (nr % 3) * 0.006
		kasten(schmal, 2, 0.1, sl, 0, 0.03 + h, 0, F.riffel, M.DiamondPlate, S.riffel, false, nil, nil, nil, "Platte")
		-- zwei Heere, zwei Farben: links die eine, rechts die andere (Team-Deathmatch), wie am Portal selbst
		for s, f in if q.farbe2 == q.farbe then { q.farbe } else { q.farbe, q.farbe2 } do
			local halb = q.farbe2 ~= q.farbe
			kasten(schmal, if halb then 0.32 else 0.5, 0.05, sl - 1.6, if halb then s * 0.7 - 1.05 else 0, 0.075 + h, 0, W.dunkler(f, 0.45), M.Neon, nil, false, nil, nil, nil, "Wegfaden")
		end
		local b, bl = HM.strecke(von + hin * 29, von + hin * lang)
		for i = 0, 1 do kasten(b, 6.4, 0.1, bl / 2 - 0.16, 0, 0.05, (i - 0.5) * bl / 2, W.dunkler(F.riffel, i * 0.1), M.DiamondPlate, S.riffel, false, nil, nil, nil, "Platte") end
		for _, s in { -1, 1 } do kasten(b, 0.7, 0.16, bl, s * 3.6, 0.06, 0, F.dunkel, M.Metal, nil, false, nil, nil, nil, "Feinheit") end
		for i = 0, 5 do
			local f = if i % 2 == 0 then q.farbe else q.farbe2
			local l = kasten(b, 3.4, 0.05, 0.36, 0, 0.115, bl / 2 - 2 - i * (bl - 4) / 5, W.dunkler(f, 0.55), M.Neon, nil, false, nil, nil, nil, "Lichtschwelle")
			l:SetAttribute("Nr", i)
			l:SetAttribute("Farbe", f)
		end
	end
	-- Anschluss hinter jedem Portal: Aus dem Fuß des Greifers laufen zwei Schläuche in eine Klappe im Boden, darin glimmt es in der Farbe des Portals.
	-- Alles liegt flach (höchstens 0,62 hoch), man läuft darüber hinweg; mal am linken, mal am rechten Fuß
	for nr, q in HM.PORTALE do
		local b = HM.portal(mitte, nr)
		local s = if nr % 2 == 0 then 1 else -1
		kasten(b, 6, 0.3, 4.4, s * 13.6, 0.13, 18.4, F.traeger, M.Metal, S.traeger, false, nil, s * 0.12, nil, "Fassade")
		kasten(b, 4.6, 0.3, 1.1, s * 13.6, 0.16, 19, W.dunkler(if s < 0 then q.farbe2 else q.farbe, 0.4), M.Neon, nil, false, nil, s * 0.12, nil, "Fassade")
		for k, weg in { { { 14.2, 2.4 }, { 14.3, 6 }, { 16, 10.4 }, { 15, 16.8 } }, { { 11.6, 2.4 }, { 11.2, 6.6 }, { 12.8, 11 }, { 12.4, 16.8 } } } do
			for i = 1, 3 do
				local von, bis = weg[i], weg[i + 1]
				W.rohr((b * CFrame.new(s * von[1], 0.31, von[2])).Position, (b * CFrame.new(s * bis[1], 0.31, bis[2])).Position, 0.6, if k == 1 then F.gummi else F.rost, M.Rubber, nil, false, "Feinheit")
			end
		end
	end
	-- Stellflächen vor den Geräten
	for _, g in HM.KOJEN do
		local b = W.platz(g, HM.GERAET_R + 1)
		kasten(b, 17, 0.1, 15, 0, 0.045, 0, F.blech2, M.Metal, S.platten, false, nil, nil, nil, "Platte")
		for _, s in { -1, 1 } do kasten(b, 0.5, 0.06, 15, s * 7.7, 0.08, 0, W.dunkler(F.gelb, 0.25), M.Concrete, nil, false, nil, nil, nil, "Feinheit") end
	end
	-- Gleise von der Werkstatt zum Koloss und weiter zur Ersatzteil-Theke, bündig im Boden; darauf steht je ein Wagen mit Ersatzteilen (Hallenzier.rand)
	for _, s in { -1, 1 } do
		local b, lang = B.gleis(s)
		for _, x in { -2.6, 2.6 } do kasten(b, 0.5, 0.18, lang, x, 0.07, 0, F.stahl, M.Metal, nil, false, nil, nil, nil, "Gleis") end
		kasten(b, 4.5, 0.06, lang, 0, 0.02, 0, F.riffel, M.DiamondPlate, S.riffel, false, nil, nil, nil, "Platte")
	end
	-- Lüftungsroste: Rahmen, dunkle Tiefe, Stäbe; darunter glimmt es warm
	for i, q in { { 27, 1 }, { -27, 1 }, { 17, 68 }, { -17, 68 }, { 86, 8 }, { -86, 8 }, { 34, -100 }, { -34, -100 } } do
		local b = stelle(q[1], q[2])
		kasten(b, 8.4, 0.12, 5.4, 0, 0.03, 0, F.traeger, M.Metal, nil, false, nil, nil, nil, "Fassade")
		kasten(b, 7.6, 0.12, 4.6, 0, 0.05, 0, if i <= 4 then Color3.fromRGB(96, 44, 20) else F.schwarz, if i <= 4 then M.Neon else M.Metal, nil, false, nil, nil, nil, "Fassade")
		for k = 0, 4 do kasten(b, 0.6, 0.14, 4.7, -3.1 + k * 1.55, 0.08, 0, F.blech2, M.Metal, nil, false, nil, nil, nil, "Feinheit") end
	end
	-- abgelaufene Fahrspur rund um den Platz, stellenweise fort
	for i = 0, 35 do
		if z() > 0.22 then kasten(HM.platz(mitte + HM.PLATZ, i * 10, 30.5), sehne(30.5, 10) * (0.7 + z() * 0.3), 0.05, 0.9, 0, 0.006, 0, W.dunkler(F.gelb, 0.3 + z() * 0.25), M.Concrete, nil, false, nil, nil, nil, "Feinheit") end
	end
	-- Ölflecken und ausgebesserte Stellen
	local estrich = Color3.fromRGB(136, 133, 126) -- wie der Boden
	for i = 1, 16 do
		local g, r = i * 137.5 + z() * 20, 36 + z() * 74
		local b = W.platz(g, r)
		local d = 3 + z() * 6
		walze(b, 0.04, d, 0, 0.034 + i * 0.001, 0, W.dunkler(estrich, 0.14 + z() * 0.12), M.Concrete, nil, false, "Feinheit")
		walze(b, 0.04, d * 0.55, d * 0.42, 0.046 + i * 0.001, z() * 2, W.dunkler(estrich, 0.36), M.SmoothPlastic, nil, false, "Feinheit").Reflectance = 0.05
	end
end

-- ---------- Wand und Fensterfront ----------
function B.wand(o: Instance, mitte: Vector3)
	W.beginn(o, mitte)
	local R = HM.RADIUS
	local breit = sehne(R + 3, HM.FELD) + 0.1
	for i = 0, FELDER - 1 do
		local g = i * HM.FELD
		local b = W.platz(g, R)
		if fenster(g) then
			-- Brüstung, Glas, Sprossen und darüber die Stirnwand
			kasten(b, breit, 4, 3, 0, 2, -1.5, F.beton2, M.Concrete, S.beton, true, nil, nil, nil, "Wand")
			kasten(b, breit, 0.5, 4, 0, 4.2, -1.2, F.blech2, M.Metal, S.riffel, true, nil, nil, nil, "Sims")
			local glas = kasten(b, breit, 38, 0.4, 0, 23.2, -1.6, Color3.fromRGB(116, 150, 178), M.SmoothPlastic, nil, true, nil, nil, nil, "Fensterglas")
			glas.Transparency, glas.Reflectance, glas.CastShadow = 0.86, 0.06, false
			kasten(b, breit, HOCH - 42, 3, 0, 42 + (HOCH - 42) / 2, -1.5, F.blech, M.Metal, S.blech, true, nil, nil, nil, "Wand")
			kasten(b, 0.7, 38, 1.1, 0, 23.2, -1.2, F.dunkel, M.Metal, nil, false, nil, nil, nil, "Fassade")
			for _, y in { 15.5, 29 } do kasten(b, breit, 0.6, 0.9, 0, y, -1.25, F.dunkel, M.Metal, nil, false, nil, nil, nil, "Fassade") end
			kasten(b, breit, 1.4, 1.6, 0, 42.4, 0, F.traeger, M.Metal, S.traeger, false, nil, nil, nil, "Fassade")
		else
			local wand = kasten(b, breit, HOCH, 3, 0, HOCH / 2, -1.5, F.blech, M.Metal, if i % 3 == 1 then S.platten else S.blech, true, nil, nil, nil, "Wand")
			wand.CastShadow = true
			kasten(b, sehne(R - 1, HM.FELD), 9, 1.4, 0, 4.5, 0.3, F.beton, M.Concrete, S.beton, true, nil, nil, nil, "Sockel")
			kasten(b, sehne(R - 1, HM.FELD), 0.7, 1.7, 0, 9.3, 0.3, F.rost, M.CorrodedMetal, S.rost, false, nil, nil, nil, "Fassade")
			-- Alter Anstrich: unten Oliv, über dem Laufgang Petrol, mit abgestoßener Kante
			kasten(b, sehne(R - 0.4, HM.FELD), 24, 0.3, 0, 21.8, 0.12, if i % 3 == 1 then Color3.fromRGB(62, 88, 98) else Color3.fromRGB(56, 80, 90), M.Metal, S.blech, false, nil, nil, nil, "Fassade")
			kasten(b, sehne(R - 0.4, HM.FELD), 0.4, 0.4, 0, 33.9, 0.16, W.dunkler(F.gelb, 0.2), M.Metal, nil, false, nil, nil, nil, "Feinheit")
			kasten(b, sehne(R - 1, HM.FELD), 1.3, 1.2, 0, 44, 0.4, F.traeger, M.Metal, S.traeger, false, nil, nil, nil, "Fassade")
		end
		-- Stahlstütze zwischen zwei Stücken: Steg, Flansch, Fußplatte
		local p = W.platz(g + HM.FELD / 2, R - 0.4)
		kasten(p, 0.8, HOCH, 2.6, 0, HOCH / 2, -0.5, F.traeger, M.Metal, nil, false, nil, nil, nil, "Fassade")
		kasten(p, 2.8, HOCH, 0.5, 0, HOCH / 2, 1, F.traeger, M.Metal, S.traeger, true, nil, nil, nil, "Pfeiler")
	end
end

-- ---------- Dach ----------
-- Höhe des Dachs an einer Stelle zwischen Wand und Auge
local function dachhoch(r: number): number return HOCH - 0.5 + (HM.RADIUS + 2 - r) / (HM.RADIUS + 2 - HM.AUGE) * (HM.AUGE_HOCH - HOCH + 0.5) end
B.dachhoch = dachhoch
function B.dach(o: Instance, mitte: Vector3)
	W.beginn(o, mitte)
	local N = 24
	local R = HM.RADIUS + 2
	for i = 0, N - 1 do
		-- jede Platte liegt in der Ebene einer Pyramide: An der Naht zur Nachbarin sind beide gleich hoch, dort schneiden sie sich sauber
		local g = i * 360 / N
		local a, b = welt(g, R, dachhoch(R) + 0.5), welt(g, HM.AUGE, dachhoch(HM.AUGE) + 0.5)
		balken(a, b, sehne(R, 360 / N) + 0.4, 0.8, F.blech, M.Metal, S.blech, false, "Dachplatte")
		-- Pfetten quer unter der Platte, innen der Druckring
		for _, r in { 76, 102 } do kasten(W.platz(g, r), sehne(r, 360 / N) + 0.2, 1, 0.8, 0, dachhoch(r) - 0.6, 0, F.traeger, M.Metal, nil, false, nil, nil, nil, if r < 90 then "Fassade" else "Feinheit") end
		kasten(W.platz(g, HM.AUGE), sehne(HM.AUGE, 360 / N) + 0.4, 5.4, 1.6, 0, dachhoch(HM.AUGE) - 1.6, 0, F.traeger, M.Metal, S.traeger, false, nil, nil, nil, "Druckring")
	end
	-- zwölf Binder: Obergurt, Untergurt, Streben
	for i = 0, 11 do
		local g = i * 30 + 5
		local function oben(t: number): Vector3 local r = HM.RADIUS - 2 + (HM.AUGE - HM.RADIUS + 2) * t; return welt(g, r, dachhoch(r) - 1.4) end
		local function unten(t: number): Vector3 local r = HM.RADIUS - 2 + (HM.AUGE - HM.RADIUS + 2) * t; return welt(g, r, 48.5 + 18 * t) end
		balken(oben(0), oben(1), 1.2, 1.1, F.traeger, M.Metal, S.traeger, false, "Binder")
		balken(unten(0), unten(1), 1.2, 1.1, F.traeger, M.Metal, S.traeger, false, "Fassade")
		for k = 0, 4 do
			balken(unten(k / 5), oben((k + 0.5) / 5), 0.6, 0.6, F.traeger, M.Metal, nil, false, "Feinheit")
			balken(oben((k + 0.5) / 5), unten((k + 1) / 5), 0.6, 0.6, F.traeger, M.Metal, nil, false, "Feinheit")
		end
	end
	-- Kranbahn quer durch das Auge: zwei Träger, an ihnen hängt der Koloss (Hallenkoloss.luau)
	for _, x in { -9, 9 } do
		balken(mitte + V(x, 67.5, -HM.AUGE + 0.6), mitte + V(x, 67.5, HM.AUGE - 0.6), 1.8, 3, F.gelb, M.Metal, S.rost, false, "Kranbahn")
		balken(mitte + V(x, 69.2, -HM.AUGE + 0.6), mitte + V(x, 69.2, HM.AUGE - 0.6), 2.6, 0.5, F.traeger, M.Metal, nil, false, "Kranbahn")
	end
end

-- ---------- Obergeschoss ----------
B.STUFEN = 25
-- Fuß- und Kopfpunkt der Treppe (s = 1 Osten, −1 Westen)
function B.treppe(s: number): (Vector3, Vector3)
	return welt(s * HM.TREPPE_UNTEN, HM.TREPPE_R, 0), welt(s * HM.TREPPE_OBEN, HM.TREPPE_R, HM.GANG_HOCH)
end
B.GANG_TEILE = 12
function B.galerie(o: Instance, mitte: Vector3)
	W.beginn(o, mitte)
	local n = B.GANG_TEILE
	local je = (HM.GANG_BIS - HM.GANG_VON) / n
	local innen, aussen, y = HM.GANG_INNEN, HM.GANG_AUSSEN, HM.GANG_HOCH
	local tief = aussen - innen
	for i = 1, n do
		local b = W.platz(HM.GANG_VON + (i - 0.5) * je, (innen + aussen) / 2)
		-- die Platten überlappen an den Ecken: jede zweite liegt einen Hauch höher, sonst flimmert es
		local h = (i % 2) * 0.04
		kasten(b, sehne(aussen, je) + 0.1, 1, tief, 0, y - 0.5 + h, 0, F.riffel, M.DiamondPlate, S.riffel, true, nil, nil, nil, "Laufgang")
		-- Randträger mit warmem Licht an der Unterseite: die eine lange Leuchtlinie der Halle
		local l = sehne(innen, je) + 0.05
		kasten(b, l, 1.9, 0.6, 0, y - 0.75, tief / 2 + 0.2, F.rost2, M.CorrodedMetal, S.rost, false, nil, nil, nil, "Randtraeger")
		kasten(b, l - 0.6, 0.12, 0.3, 0, y - 1.78, tief / 2 + 0.2, F.warm, M.Neon, nil, false, nil, nil, nil, "Ganglicht")
		-- Geländer: Lochblech, Handlauf, Pfosten
		kasten(b, l, 2.7, 0.25, 0, y + 1.5, tief / 2 - 0.1, F.blech2, M.Metal, S.platten, true, nil, nil, nil, "Gelaender")
		kasten(b, l, 0.4, 0.7, 0, y + 3.1, tief / 2 - 0.1, F.gelb, M.Metal, S.rost, true, nil, nil, nil, "Gelaender")
		for _, x in { -l / 2, 0 } do kasten(b, 0.45, 3.2, 0.6, x, y + 1.5, tief / 2 + 0.1, F.dunkel, M.Metal, nil, false, nil, nil, nil, "Feinheit") end
		-- Unterzüge
		kasten(b, 0.9, 1.4, tief - 1, 0, y - 1.6, 0, F.traeger, M.Metal, nil, false, nil, nil, nil, "Fassade")
	end
	-- Stützen vorn unter dem Gang, zwischen den Kojen
	for _, g in { 101.8, 120.8, 129.3, 146.8, 155.3, 173, 187, 204.7, 213.2, 230.7, 239.2, 258.2 } do
		local b = W.platz(g, innen + 1.2)
		kasten(b, 1.7, y - 1, 1.7, 0, (y - 1) / 2, 0, F.traeger, M.Metal, S.traeger, true, nil, nil, nil, "Stuetze")
		kasten(b, 2.8, 0.8, 2.8, 0, 0.4, 0, F.beton2, M.Concrete, nil, true, nil, nil, nil, "Stuetzenfuss")
		kasten(b, 3.6, 0.9, 2.2, 0, y - 1.9, 0, F.traeger, M.Metal, nil, false, nil, nil, nil, "Stuetzenkopf")
	end
	-- Treppen: Ein fester Keil trägt die Stufen; sie schauen überall gleich wenig heraus, darum läuft man darauf wie auf einer Rampe
	for _, s in { -1, 1 } do
		local fuss, kopf = B.treppe(s)
		local eben = V(kopf.X - fuss.X, 0, kopf.Z - fuss.Z)
		local lang = eben.Magnitude
		local b = CFrame.lookAt((fuss + kopf) / 2 - V(0, HM.GANG_HOCH / 2, 0), (fuss + kopf) / 2 - V(0, HM.GANG_HOCH / 2, 0) - eben) -- +Z zeigt treppauf
		local br = HM.TREPPE_BREIT
		local steil = math.atan2(y, lang)
		keil(b, br, y, lang, 0, y / 2, 0, F.beton2, M.Concrete, S.beton, true, nil, nil, nil, "Treppe")
		local hoch, tritt = y / B.STUFEN, lang / B.STUFEN
		for i = 1, B.STUFEN do
			-- Mitte der Stufenkante liegt auf der Schräge
			kasten(b, br - 0.6, 0.7, tritt + 0.12, 0, i * hoch - 0.4 - 0.35, (i - 0.5) * tritt - lang / 2, if i % 5 == 0 then W.dunkler(F.gelb, 0.15) else F.riffel, M.DiamondPlate, if i % 5 == 0 then nil else S.riffel, false, nil, nil, nil, "Fassade") -- auf „Niedrig“ bleibt die glatte Rampe
		end
		local quer = if s > 0 then 1 else -1 -- auf welcher Seite die Halle liegt
		if (b * V(quer, 0, 0) - mitte).Magnitude > (b * V(-quer, 0, 0) - mitte).Magnitude then quer = -quer end
		local schraeg = b * CFrame.new(0, y / 2, 0) * CFrame.Angles(-steil, 0, 0)
		local ganz = math.sqrt(lang * lang + y * y)
		kasten(schraeg, 0.6, 1.9, ganz, quer * br / 2, -0.35, 0, F.rost2, M.CorrodedMetal, S.rost, true, nil, nil, nil, "Wange")
		kasten(schraeg, 0.25, 2.5, ganz - 1.4, quer * (br / 2), 1.8, 0, F.blech2, M.Metal, S.platten, true, nil, nil, nil, "Gelaender")
		kasten(schraeg, 0.7, 0.4, ganz - 0.6, quer * (br / 2), 3.2, 0, F.gelb, M.Metal, S.rost, true, nil, nil, nil, "Gelaender")
		kasten(schraeg, 0.6, 1.9, ganz, -quer * br / 2, -0.35, 0, F.rost2, M.CorrodedMetal, S.rost, true, nil, nil, nil, "Wange")
		-- Außen schließt eine Blechwand den Spalt zur Hallenwand: Dort fiele man sonst hinein
		kasten(b, 0.6, 29, lang + 1.6, -quer * (br / 2 + 0.55), 14.5, 0, F.blech, M.Metal, S.platten, true, nil, nil, nil, "Treppenwand")
		kasten(b, 1, 0.6, lang + 1.8, -quer * (br / 2 + 0.55), 29.2, 0, F.rost, M.CorrodedMetal, S.rost, false, nil, nil, nil, "Fassade")
		-- Pfosten unten mit Lampe
		local pf = b * CFrame.new(quer * br / 2, 0, -lang / 2 - 0.4)
		kasten(pf, 1.3, 5, 1.3, 0, 2.5, 0, F.traeger, M.Metal, S.traeger, true, nil, nil, nil, "Stuetze")
		kasten(pf, 0.9, 0.7, 0.9, 0, 5.35, 0, F.warm, M.Neon, nil, false, nil, nil, nil, "Pfostenlicht")
		-- Stirnseite des Gangs neben der Treppe: Geländer bis zum Treppenkopf
		local gr = if s > 0 then HM.GANG_VON else HM.GANG_BIS
		local e = W.platz(gr, (innen + HM.TREPPE_R - br / 2) / 2)
		local eb = HM.TREPPE_R - br / 2 - innen - 0.3
		kasten(e, 0.25, 2.7, eb, 0, y + 1.5, 0, F.blech2, M.Metal, S.platten, true, nil, nil, nil, "Gelaender")
		kasten(e, 0.7, 0.4, eb, 0, y + 3.1, 0, F.gelb, M.Metal, S.rost, true, nil, nil, nil, "Gelaender")
	end
end

-- ---------- Draußen: Landedeck, Frachter, Stadt ----------
function B.draussen(o: Instance, mitte: Vector3)
	W.beginn(o, mitte)
	local z = W.zufall(91)
	-- Hochhäuser am Horizont, nur dort, wo man durch die Fenster hinsieht. Ihre Fenster setzt jeder Rechner selbst ein (client/Ferne.luau)
	for i = 0, 27 do
		local g = -72 + i * 5.33 + z() * 3
		local r = 250 + (i % 3) * 46 + z() * 30
		local h = 95 + z() * 130 + (i % 3) * 26
		local br = 20 + z() * 18
		local b = W.platz(g, r)
		kasten(b, br, h, br, 0, h / 2 - 45, 0, Color3.fromRGB(40 + z() * 24, 46 + z() * 26, 60 + z() * 28), M.Concrete, nil, false, nil, nil, nil, "Hochhaus")
		if z() < 0.45 then
			kasten(b, br * 0.6, 9, br * 0.6, 0, h - 41, 0, Color3.fromRGB(46, 52, 66), M.Concrete, nil, false, nil, nil, nil, "Fassade")
			kasten(b, 0.8, 22, 0.8, br * 0.2, h - 30, 0, F.stahl, M.Metal, nil, false, nil, nil, nil, "Fassade")
			W.kugel(b, 1.8, br * 0.2, h - 18, 0, F.alarm, M.Neon, "Warnlicht")
		end
	end
	-- Landedeck vor den Fenstern
	local d = W.platz(0, HM.RADIUS + 58)
	kasten(d, 150, 3, 98, 0, -2.2, 0, F.beton2, M.Concrete, S.boden, false, nil, nil, nil, "Deck")
	kasten(d, 150.6, 1.2, 1, 0, -0.9, -48.6, W.dunkler(F.gelb, 0.2), M.Metal, nil, false, nil, nil, nil, "Deckkante")
	for i = 0, 17 do
		local w = i * PI / 9
		kasten(d, 1, 0.3, 1, math.sin(w) * 38, -0.55, math.cos(w) * 38, if i % 3 == 0 then F.alarm else F.kalt, M.Neon, nil, false, nil, w, nil, "Fassade")
	end
	for i = 0, 11 do kasten(d, 7, 0.1, 1.2, math.sin(i * PI / 6) * 33, -0.65, math.cos(i * PI / 6) * 33, W.dunkler(F.kreide, 0.2), M.Concrete, nil, false, nil, i * PI / 6, nil, "Feinheit") end
	-- Frachter: gedrungener Rumpf, zwei Triebwerke an Auslegern, offene Rampe zur Halle
	local s = d * CFrame.new(0, 0, 4) * CFrame.Angles(0, 0.42, 0)
	local lack, lack2 = F.oliv, W.dunkler(F.oliv, 0.45)
	kasten(s, 19, 13, 34, 0, 11, 0, lack, M.Metal, S.rost, false, nil, nil, nil, "Schiff")
	kasten(s, 21, 5, 28, 0, 8, -1, lack2, M.Metal, S.blech, false, nil, nil, nil, "Schiff")
	kasten(s, 12, 4, 24, 0, 19, -3, lack2, M.Metal, S.platten, false, nil, nil, nil, "Schiff")
	keil(s, 19, 13, 12, 0, 11, 23, lack, M.Metal, S.rost, false, 0, PI, nil, "Schiff")
	keil(s, 15, 4.4, 7, 0, 15.6, 22.6, F.schwarz, M.SmoothPlastic, nil, false, 0, PI, nil, "Schiff").Reflectance = 0.25
	kasten(s, 11, 8.6, 1, 0, 8.6, 17.4, F.schwarz, M.Metal, nil, false, nil, nil, nil, "Schiff")
	kasten(s, 9.6, 0.4, 0.4, 0, 12.4, 18.1, F.warm, M.Neon, nil, false, nil, nil, nil, "Schiffslicht")
	for _, q in { -1, 1 } do
		kasten(s, 9, 2.4, 9, q * 13.5, 14, -8, lack, M.Metal, S.rost, false, nil, nil, q * -0.12, "Schiff")
		walze(s, 11, 10, q * 20, 14.4, -8, lack2, M.Metal, S.blech, false, "Schiff")
		walze(s, 1.6, 11, q * 20, 20, -8, F.traeger, M.Metal, nil, false, "Schiff")
		walze(s, 0.6, 7.6, q * 20, 8.8, -8, F.glut, M.Neon, nil, false, "Triebwerk")
		kasten(s, 3, 9, 7, q * 7, 22, -14, lack, M.Metal, S.rost, false, 0.3, nil, q * -0.2, "Schiff")
		for _, u in { -10, 10 } do
			kasten(s, 1.4, 5.6, 1.4, q * 8, 2.4, u, F.stahl, M.Metal, nil, false, nil, nil, q * 0.16, "Schiffsbein")
			kasten(s, 3.4, 0.7, 4, q * 8.5, -0.2, u, F.dunkel, M.Metal, nil, false, nil, nil, nil, "Schiffsbein")
		end
		kasten(s, 0.3, 3, 9, q * 9.7, 12, 5, F.gelb, M.Metal, nil, false, nil, nil, nil, "Schiff")
	end
	-- Fracht auf dem Deck
	for i, k in { { -44, 8, 0.2 }, { -47, 22, -0.1 }, { 46, 16, 0.4 }, { 40, 30, 0.05 }, { -36, 34, 0.7 } } do
		kasten(d, 7, 7, 15, k[1], 2.8, k[2], ({ F.rost, F.blau, F.oliv, F.rot, F.blech2 })[i], M.Metal, S.rost, false, nil, k[3], nil, "Fracht")
	end
	-- Scheinwerfermasten: ihr Licht fällt durch die Fenster in die Halle
	for _, q in { -1, 1 } do
		local m = d * CFrame.new(q * 62, 0, 36)
		kasten(m, 1.6, 34, 1.6, 0, 16, 0, F.traeger, M.Metal, nil, false, nil, nil, nil, "Mast")
		kasten(m, 9, 3, 1.6, 0, 33, 0, F.dunkel, M.Metal, nil, false, nil, nil, nil, "Mast")
		for x = -1, 1 do kasten(m, 2.3, 2, 0.5, x * 2.8, 33, 0.9, F.kalt, M.Neon, nil, false, nil, nil, nil, "Mastlicht") end
	end
end

return B
