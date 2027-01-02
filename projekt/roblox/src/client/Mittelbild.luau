--!strict
-- Mittelbild (24.12.): das große Bild in der Mitte jeder Arena – der Ring mit dem Schriftzug, und daraus bricht je Welt eine andere gesprühte Bestie hervor
-- (Kobra im Tempel, Skorpion in der Wüste, Wolf im Eis …). Bis zum 23.12. lagen dort flache Zeichen: Zahnrad, Sonne, Schneeflocke, Kompass.
-- Alles ist aus einfachen Flächen gemalt und liegt auf EINEM durchsichtigen Teil, zusammengefasst in einem Sammelbild (Wappen.gruppe): Roblox zeichnet es in einem Zug. Der Server legt nur Ring und Fläche
-- hin (Weltding.mittelzeichen); das sieht man auf „Niedrig“. Aufgehängt wird das Bild von Zierwerk.luau.
local Wappen = require(script.Parent.Wappen)

local MB = {}
MB.BREIT = 26 -- Durchmesser in Studs (wie „Mittelring“)
MB.FLAECHE = 30 -- so groß ist die durchsichtige Fläche: Die Krallenspuren reichen über den Ring hinaus
MB.PUNKTE = 30 -- Bildpunkte je Stud
MB.HOEHE = 0.232 -- über der Fläche der Karte (0,14), unter den Schatten (Bodenlicht: 0,26)
MB.TIEF = 0.212 -- wo ein begehbares Haus darüber steht: Sein Fußboden (server/Innen: 0,25) muss das Bild sicher verdecken, auch wenn Bilder etwas über ihrer Fläche gezeichnet werden
MB.zahl = 0 -- Flächen beim letzten Malen

local PI = math.pi
local PT = MB.PUNKTE
local M = MB.FLAECHE * PT / 2 -- Mitte der Fläche
local c = Color3.fromRGB
local SCHWARZ = Color3.new(0, 0, 0)

local eltern: Instance = nil :: any
local luft: (() -> boolean)? = nil -- kurze Pause (Zierwerk.luau): 350 Teile in einem einzigen Bild ruckeln
local function neu(klasse: string): any
	MB.zahl += 1
	local w = luft
	if w and MB.zahl % 40 == 0 then
		local e = eltern
		w()
		eltern, luft = e, w -- inzwischen kann das Bild der nächsten Karte begonnen haben
	end
	return Instance.new(klasse :: any)
end

-- Alle Maße in Studs vom Mittelpunkt aus, x nach rechts, y nach unten (auf dem Boden: Osten und Süden)
local function feld(x: number, y: number, b: number, h: number, f: Color3, dreh: number?, durch: number?): Frame
	local p = neu("Frame")
	p.AnchorPoint = Vector2.new(0.5, 0.5)
	p.Position = UDim2.fromOffset(M + x * PT, M + y * PT)
	p.Size = UDim2.fromOffset(b * PT, h * PT)
	p.BackgroundColor3 = f
	p.BackgroundTransparency = durch or 0
	p.BorderSizePixel = 0
	p.Rotation = math.deg(dreh or 0)
	p.Parent = eltern
	return p
end
local function rund(p: Instance, r: UDim?)
	local e = neu("UICorner")
	e.CornerRadius = r or UDim.new(1, 0)
	e.Parent = p
end
local function kreis(x: number, y: number, d: number, f: Color3, durch: number?): Frame
	local p = feld(x, y, d, d, f, 0, durch)
	rund(p)
	return p
end
-- Kreislinie: innen bis r, außen bis r + dick
local function ring(x: number, y: number, r: number, dick: number, f: Color3, durch: number?)
	local p = kreis(x, y, r * 2, f, 1)
	local s = neu("UIStroke")
	s.Color = f
	s.Thickness = dick * PT
	s.Transparency = durch or 0
	s.Parent = p
end
-- Rechtwinkliges Dreieck: ein Feld, von dem ein Farbverlauf mit harter Kante die Hälfte wegnimmt. seite -1/1: links oder rechts von der Achse, Spitze oben
local HART = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.497, 0), NumberSequenceKeypoint.new(0.503, 1), NumberSequenceKeypoint.new(1, 1) })
local function eck(w: number, r0: number, r1: number, b: number, seite: number, f: Color3, durch: number?, x0: number?, y0: number?)
	local l = math.abs(r1 - r0)
	local mx, my = seite * b / 2, -(r0 + r1) / 2
	local co, si = math.cos(w), math.sin(w)
	local p = feld((x0 or 0) + mx * co - my * si, (y0 or 0) + mx * si + my * co, b, l, f, w, durch)
	local v = neu("UIGradient")
	local a = math.deg(math.atan2(b, l))
	-- Spitze außen (r1 > r0): der rechte Winkel liegt unten an der Achse, sonst oben
	v.Rotation = if r1 > r0 then (if seite > 0 then -a else 180 + a) else (if seite > 0 then a else 180 - a)
	v.Transparency = HART
	v.Parent = p
end
-- Zacke mit Licht- und Schattenseite (wie bei einer Windrose); b = halbe Breite
local function zacke(w: number, r0: number, r1: number, b: number, hell: Color3, dunkel: Color3, durch: number?, x0: number?, y0: number?)
	eck(w, r0, r1, b, -1, hell, durch, x0, y0)
	eck(w, r0, r1, b, 1, dunkel, durch, x0, y0)
end
local function wort(t: string, x: number, y: number, hoch: number, f: Color3, dreh: number?, durch: number?)
	local l = neu("TextLabel")
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromOffset(M + x * PT, M + y * PT)
	l.Size = UDim2.fromOffset(hoch * PT * math.max(1.6, #t), hoch * PT * 1.4)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBlack
	l.TextSize = math.min(100, hoch * PT)
	l.Text = t
	l.TextColor3 = f
	l.TextTransparency = durch or 0
	l.Rotation = math.deg(dreh or 0)
	l:SetAttribute("Fest", true) -- nie übersetzen
	l.Parent = eltern
end
-- Schrift im Kreis, zu lesen für jemanden, der außen steht. mitte = Winkel der Wortmitte
local WEITE = { B = 0.78, L = 0.62, E = 0.68, C = 0.78, H = 0.84, D = 0.82, U = 0.82 } :: { [string]: number }
local function bogen(t: string, mitte: number, r: number, hoch: number, f: Color3)
	local lang = 0
	for i = 1, #t do lang += (WEITE[t:sub(i, i)] or 0.8) * hoch * 1.18 end
	local s = -lang / 2
	for i = 1, #t do
		local z = t:sub(i, i)
		local b = (WEITE[z] or 0.8) * hoch * 1.18
		local w = mitte - (s + b / 2) / r
		s += b
		wort(z, math.sin(w) * r, -math.cos(w) * r, hoch, f, w + PI)
	end
end
-- Krallenspur quer über das Schriftband: drei lange Risse, vorn breit und hinten spitz, mit einer hellen Kante. w = Richtung vom Mittelpunkt aus
local function krallen(w: number, tief: Color3, rand: Color3)
	for i = -1, 1 do
		local a = w + i * 0.1
		local x, y = math.sin(a) * 11.5, -math.cos(a) * 11.5
		local lang, dreh = 5.2 - math.abs(i) * 1.1, w + 0.66
		for lage = 1, 2 do
			local f, weg = if lage == 1 then rand else tief, if lage == 1 then -0.1 else 0
			zacke(dreh, -0.02, lang * 0.62, 0.52, f, f, 0, x + weg, y + weg)
			zacke(dreh, 0.02, lang * -0.38, 0.52, f, f, 0, x + weg, y + weg)
		end
	end
end
-- weicher Farbschein auf dem Boden
local function schein(d: number, f: Color3, durch: number)
	local p = neu("ImageLabel")
	p.AnchorPoint = Vector2.new(0.5, 0.5)
	p.Position = UDim2.fromOffset(M, M)
	p.Size = UDim2.fromOffset(d * PT, d * PT)
	p.BackgroundTransparency = 1
	p.Image = "rbxasset://textures/particles/explosion01_implosion_main.dds"
	p.ImageColor3 = f
	p.ImageTransparency = durch
	p.Parent = eltern
end

-- ---------- Aussehen je Welt ----------
-- band Farbe des Schriftbands (mit durch), schrift, linie; licht: leuchtet von selbst (0 = ganz, 1 = nur im Licht der Karte)
-- tier: Motiv, Farbsatz, Breite in Studs, Lage der Mitte · grund: Farbe der Fläche unter der Bestie · schein: Farbe des Lichts darunter
type Stil = { band: Color3, durch: number, schrift: Color3, linie: Color3, licht: number, tier: { any }, grund: Color3, schein: Color3 }
local STIL: { [string]: Stil } = {
	hall = { band = c(30, 34, 44), durch = 0.08, schrift = c(255, 200, 48), linie = c(255, 200, 48), licht = 0.55, tier = { "SCRAP", "feuer", 22.5, 0, -0.2 }, grund = c(24, 26, 34), schein = c(255, 120, 30) },
	neon = { band = c(20, 14, 44), durch = 0.16, schrift = c(255, 92, 222), linie = c(70, 226, 255), licht = 0, tier = { "Blechschaedel", "pink", 20.5, 0.6, -0.2 }, grund = c(16, 10, 36), schein = c(120, 40, 255) },
	temple = { band = c(48, 62, 40), durch = 0.06, schrift = c(246, 214, 132), linie = c(214, 176, 92), licht = 1, tier = { "Kobra", "gift", 18.4, -0.1, 0 }, grund = c(36, 44, 30), schein = c(120, 200, 60) },
	desert = { band = c(92, 44, 30), durch = 0.06, schrift = c(255, 224, 164), linie = c(255, 190, 92), licht = 1, tier = { "Skorpion", "rot", 21.6, 0.3, -0.4 }, grund = c(74, 42, 30), schein = c(255, 150, 60) },
	moon = { band = c(38, 44, 62), durch = 0.08, schrift = c(236, 242, 252), linie = c(92, 220, 255), licht = 0.35, tier = { "Aufgerissen", "eis", 23, 0, 0 }, grund = c(26, 30, 44), schein = c(60, 170, 255) },
	roof = { band = c(44, 40, 48), durch = 0.08, schrift = c(250, 248, 240), linie = c(214, 60, 60), licht = 1, tier = { "Rabe", "schwarz", 23, 0.2, 0 }, grund = c(52, 46, 52), schein = c(214, 60, 60) },
	ice = { band = c(24, 62, 112), durch = 0.08, schrift = c(255, 255, 255), linie = c(190, 236, 255), licht = 1, tier = { "Wolf", "eis", 19.8, 0.5, 0 }, grund = c(28, 66, 116), schein = c(170, 226, 255) },
	lava = { band = c(36, 22, 22), durch = 0.06, schrift = c(255, 150, 44), linie = c(255, 108, 28), licht = 0, tier = { "Feuerschaedel", "feuer", 23.5, -0.6, 0 }, grund = c(30, 14, 12), schein = c(255, 80, 20) },
	port = { band = c(24, 44, 66), durch = 0.06, schrift = c(250, 250, 244), linie = c(240, 96, 60), licht = 1, tier = { "Krake", "eis", 23, 0, 0 }, grund = c(26, 38, 54), schein = c(255, 120, 60) },
	sakura = { band = c(74, 26, 40), durch = 0.06, schrift = c(255, 236, 226), linie = c(255, 150, 180), licht = 1, tier = { "Oni", "rot", 20.4, 0, -0.1 }, grund = c(58, 24, 36), schein = c(255, 120, 150) },
	cave = { band = c(44, 30, 66), durch = 0.08, schrift = c(206, 170, 255), linie = c(120, 226, 240), licht = 0.15, tier = { "Nachtblick", "gift", 24, 0, 0 }, grund = c(26, 16, 44), schein = c(110, 255, 90) },
	zmb = { band = c(30, 34, 30), durch = 0.08, schrift = c(196, 255, 120), linie = c(146, 230, 60), licht = 0.55, tier = { "Sensenmann", "gift", 22, 0, 0 }, grund = c(20, 26, 20), schein = c(110, 220, 50) },
}
MB.STIL = STIL

-- malt auf eine Fläche von MB.FLAECHE × MB.FLAECHE Studs (MB.PUNKTE Bildpunkte je Stud). false: abgebrochen, weil inzwischen die nächste Karte da ist
function MB.malen(g: Instance, welt: string, stufe: number?): boolean
	local s = STIL[welt] or STIL.hall
	MB.zahl = 0
	eltern = g
	-- Grund: dunkle Fläche mit Farbschein, damit die Bestie auf jedem Boden gut zu sehen ist
	kreis(0, 0, 20.8, s.grund, 0.22)
	schein(23, s.schein, 0.35)
	-- Schriftband: dunkler Kreisring, zwei Linien, oben und unten der Name, links und rechts Krallenspuren
	ring(0, 0, 10.35, 2.25, s.band, s.durch)
	ring(0, 0, 10.3, 0.14, s.linie)
	ring(0, 0, 12.45, 0.14, s.linie)
	for _, w in { 0, PI } do
		bogen("BLECHDUELL", w, 11.45, 1.62, s.schrift)
		krallen(w + PI / 2, s.grund:Lerp(SCHWARZ, 0.5), s.linie)
	end
	-- Die Bestie: größer als der Ring, sie bricht links und rechts heraus. Der Schriftzug bleibt frei
	local tier = s.tier
	local bild, zahl = Wappen.bild(tier[1], tier[2], stufe or 3, tier[3] * PT, nil, luft)
	if not bild then return false end
	MB.zahl += zahl
	bild.Name = "Bestie"
	bild.Position = UDim2.fromOffset(M + tier[4] * PT, M + tier[5] * PT)
	bild.ZIndex = 5
	bild.Parent = g
	return true
end

-- Legt das Bild in die Mitte der Karte. Auf der Fläche zeigt rechts nach Osten (+X) und unten nach Süden (+Z), siehe Bodenlicht.luau
function MB.legen(welt: string, wohin: Instance, weiter: (() -> boolean)?, stufe: number?, hoehe: number?): Part?
	local s = STIL[welt] or STIL.hall
	local p = Instance.new("Part")
	p.Name = "Mittelbild"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(MB.FLAECHE, 0.05, MB.FLAECHE)
	p.CFrame = CFrame.new(0, (hoehe or MB.HOEHE) - 0.025, 0) * CFrame.Angles(0, -PI / 2, 0)
	local g = Instance.new("SurfaceGui")
	g.AutoLocalize = false
	g.Name = "Flaeche"
	g.Face = Enum.NormalId.Top
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = PT
	g.LightInfluence = s.licht
	g.MaxDistance = 0
	g.ResetOnSpawn = false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- die Bestie steckt in einem eigenen Rahmen und liegt als Ganzes über dem Ring
	g.Parent = p
	local blatt = Wappen.gruppe(UDim2.fromScale(1, 1)) -- fast 300 Zeichenbefehle werden einer
	blatt.Parent = g
	luft = weiter
	local fertig = MB.malen(blatt, welt, stufe)
	luft = nil
	if not fertig or not wohin.Parent then
		p:Destroy()
		return nil
	end
	p.Parent = wohin
	return p
end

return MB
