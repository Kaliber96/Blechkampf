-- Lobby (seit R-1.1): Eine Halle, in der man zwischen den Matches steht, herumläuft, Abstimmungs-Portale betritt und an Geräten
-- Arsenal, Skins, Kisten, Aufgaben, Pass und Profil öffnet. Alles ist aus Roblox-Teilen gebaut (kein Hochladen von Modellen nötig),
-- liegt weit weg von den Karten. Fest sind Boden, Wand und Stufen und – seit Huelle.luau – alles, was man in der Halle sieht und erreicht.
-- Entworfen und in Blender angesehen (Nachbildung der Teile), nicht in Roblox Studio.
local RS = game:GetService("ReplicatedStorage")
local Bau = require(RS.Shared.Bau)
local D = require(RS.Shared.Daten)
local F = require(RS.Shared.Fortschritt)
local P = require(RS.Shared.PerkDaten)
local Bestenliste = require(script.Parent.Bestenliste)
local Halle = require(script.Parent.Halle)
local Huelle = require(script.Parent.Huelle)

local L = {}

L.MITTE = Vector3.new(4000, 0, 0)
L.RADIUS = 78 -- Innenseite der Wand
local PI = math.pi

local CYAN = Color3.fromRGB(61, 252, 255)
local ROT = Color3.fromRGB(255, 48, 54) -- wie in Halle.luau
local GRUEN = Color3.fromRGB(110, 255, 140)
local MAGENTA = Color3.fromRGB(255, 90, 220)
local STAHL = Color3.fromRGB(44, 50, 66)
local STAHL2 = Color3.fromRGB(30, 35, 48)
local HELL = Color3.fromRGB(120, 130, 150)
local PORTALFARBEN = { GRUEN, CYAN, ROT }

local ordner: Model? = nil
local figuren: { [Player]: Model } = {}
local portale: { any } = {}
local anzeige: { zeit: TextLabel?, hinweis: TextLabel? } = {}

local function p3(x: number, y: number, z: number): Vector3
	return L.MITTE + Vector3.new(x, y, z)
end

-- ein Teil, verankert; fest = man stößt daran, sonst Zierde (was in den Raum ragt, bekommt in festmachen() eine Hülle)
local function teil(eltern: Instance, name: string, size: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material, fest: boolean?, form: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = farbe
	p.Material = mat
	if form then p.Shape = form end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if not fest then
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
	end
	p.Parent = eltern
	return p
end

-- stehender Zylinder (Roblox-Zylinder liegen auf der x-Achse)
local function zyl(eltern: Instance, name: string, d: number, h: number, pos: Vector3, farbe: Color3, mat: Enum.Material, fest: boolean?): Part
	return teil(eltern, name, Vector3.new(h, d, d), CFrame.new(pos) * CFrame.Angles(0, 0, PI / 2), farbe, mat, fest, Enum.PartType.Cylinder)
end

local function kugel(eltern: Instance, name: string, d: number, pos: Vector3, farbe: Color3, mat: Enum.Material): Part
	return teil(eltern, name, Vector3.new(d, d, d), CFrame.new(pos), farbe, mat, false, Enum.PartType.Ball)
end

local function licht(p: Part, farbe: Color3, reichweite: number, helligkeit: number)
	local l = Instance.new("PointLight")
	l.Color = farbe
	l.Range = reichweite
	l.Brightness = helligkeit
	l.Shadows = false
	l.Parent = p
end

-- Leuchthof um ein Neonteil (wie in den Karten: größeres, fast durchsichtiges Teil)
local function hof(eltern: Instance, t: Part, zusatz: number, durch: number): Part
	local h = teil(eltern, "Lichthof", t.Size + Vector3.new(zusatz, zusatz, zusatz), t.CFrame, t.Color, Enum.Material.Neon, false, t.Shape)
	h.Transparency = durch
	return h
end

-- Anzeigefläche mit Schrift (SurfaceGui) auf der Vorderseite eines Teils
local function schrift(t: Part, text: string, groesse: number, farbe: Color3, hoehe: number?, y: number?): TextLabel
	local sg = t:FindFirstChildOfClass("SurfaceGui") :: SurfaceGui?
	if not sg then
		local neu = Instance.new("SurfaceGui")
		neu.AutoLocalize = false
		neu.Face = Enum.NormalId.Front
		neu.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		neu.PixelsPerStud = 40
		neu.LightInfluence = 0
		neu.Brightness = 1.4
		neu.Parent = t
		sg = neu
	end
	local tl = Instance.new("TextLabel")
	tl.BackgroundTransparency = 1
	tl.Size = UDim2.new(1, 0, hoehe or 1, 0)
	tl.Position = UDim2.new(0, 0, y or 0, 0)
	tl.Text = text
	tl.TextScaled = true
	tl.Font = Enum.Font.GothamBold
	tl.TextColor3 = farbe
	tl.TextStrokeTransparency = 0.7
	tl.TextStrokeColor3 = farbe:Lerp(Color3.new(0, 0, 0), 0.7)
	tl.Parent = sg
	local tg = Instance.new("UITextSizeConstraint")
	tg.MaxTextSize = groesse
	tg.Parent = tl
	return tl
end

local function schild(eltern: Instance, text: string, groesse: Vector2, pos: Vector3, farbe: Color3, hoehe: number): BillboardGui
	local a = teil(eltern, "SchildAnker", Vector3.new(0.2, 0.2, 0.2), CFrame.new(pos), STAHL, Enum.Material.SmoothPlastic, false)
	a.Transparency = 1
	local b = Instance.new("BillboardGui")
	b.AutoLocalize = false
	b.Size = UDim2.fromScale(groesse.X, groesse.Y)
	b.AlwaysOnTop = false
	b.LightInfluence = 0
	b.MaxDistance = 220
	b.Parent = a
	local tl = Instance.new("TextLabel")
	tl.BackgroundTransparency = 1
	tl.Size = UDim2.fromScale(1, 1)
	tl.Text = text
	tl.TextScaled = true
	tl.Font = Enum.Font.GothamBlack
	tl.TextColor3 = farbe
	tl.TextStrokeTransparency = 0.45
	tl.TextStrokeColor3 = farbe:Lerp(Color3.new(0, 0, 0), 0.75)
	tl.Parent = b
	local tg = Instance.new("UITextSizeConstraint")
	tg.MaxTextSize = hoehe
	tg.Parent = tl
	return b
end

local function winkelPos(grad: number, r: number): Vector3
	local w = math.rad(grad)
	return Vector3.new(math.sin(w) * r, 0, -math.cos(w) * r) -- 0° = Norden (−Z), im Uhrzeigersinn
end

-- ---------------------------------------------------------------------------------------------------------

local function boden(o: Model)
	zyl(o, "Boden", 2 * (L.RADIUS + 14), 4, p3(0, -2, 0), STAHL2, Enum.Material.Slate, true)
	Halle.boden(o, L.MITTE) -- Platten und runde Lichtringe
end

local function wand(o: Model)
	local n = 24
	local seg = 2 * PI * (L.RADIUS + 1.5) / n + 0.8
	for i = 0, n - 1 do
		local w = i * 360 / n
		local m = winkelPos(w, L.RADIUS + 1.5)
		local cf = CFrame.lookAt(p3(m.X, 17, m.Z), p3(0, 17, 0))
		teil(o, "Wand", Vector3.new(seg, 34, 3), cf, STAHL, Enum.Material.Metal, true)
		-- Unterteil, Platte, Leuchtband, Gesims
		local i2 = winkelPos(w, L.RADIUS - 0.1)
		teil(o, "Sockel", Vector3.new(seg, 5, 0.8), CFrame.lookAt(p3(i2.X, 2.5, i2.Z), p3(0, 2.5, 0)), STAHL2, Enum.Material.DiamondPlate)
		teil(o, "Platte", Vector3.new(seg - 4, 9, 0.5), CFrame.lookAt(p3(i2.X, 12, i2.Z), p3(0, 12, 0)), Color3.fromRGB(52, 60, 80), Enum.Material.Metal)
		local band = teil(o, "Leuchtband", Vector3.new(seg - 1.5, 0.6, 0.4), CFrame.lookAt(p3(i2.X, 19, i2.Z), p3(0, 19, 0)), if i % 2 == 0 then CYAN else ROT, Enum.Material.Neon)
		hof(o, band, 0.5, 0.85)
		teil(o, "Fenster", Vector3.new(seg - 6, 5, 0.4), CFrame.lookAt(p3(i2.X, 25, i2.Z), p3(0, 25, 0)), Color3.fromRGB(20, 40, 70), Enum.Material.Glass)
		teil(o, "Gesims", Vector3.new(seg + 0.4, 1.2, 1.6), CFrame.lookAt(p3(i2.X, 33.6, i2.Z), p3(0, 33.6, 0)), STAHL2, Enum.Material.Metal)
		-- Wandpfeiler zwischen den Teilen
		local pf = winkelPos(w + 180 / n, L.RADIUS - 0.6)
		local pfeiler = teil(o, "Pfeiler", Vector3.new(2.6, 34, 2.6), CFrame.lookAt(p3(pf.X, 17, pf.Z), p3(0, 17, 0)), STAHL2, Enum.Material.Metal)
		local kopf = teil(o, "Pfeilerlicht", Vector3.new(1.4, 1.4, 1.4), CFrame.lookAt(p3(pf.X * 0.985, 31, pf.Z * 0.985), p3(0, 31, 0)), if i % 2 == 0 then ROT else CYAN, Enum.Material.Neon)
		hof(o, kopf, 1.2, 0.85)
		if i % 4 == 0 then licht(kopf, kopf.Color, 40, 1.1) end -- jedes vierte leuchtet wirklich (die übrigen glühen nur): weniger Lichter für die Grafik
		pfeiler.Name = "Pfeiler"
	end
	-- unsichtbare Sperre hoch über der Wand (niemand springt hinaus)
	for i = 0, 11 do
		local m = winkelPos(i * 30, L.RADIUS + 3)
		local s = teil(o, "Sperre", Vector3.new(44, 70, 2), CFrame.lookAt(p3(m.X, 70, m.Z), p3(0, 70, 0)), STAHL, Enum.Material.SmoothPlastic, true)
		s.Transparency = 1
		s.CanQuery = false
	end
	-- Banner an der Wand: dunkler Stoff mit Leuchtkante. Die Bestie darauf malt jeder Rechner selbst (client/Wappen.luau): Motiv, Farbsatz, Drehung.
	-- Drache und Hai hängen senkrecht und springen nach oben
	local BESTIEN = { "Haimaul eis 90", "Kobra gift 0", "Drache rot -90", "Wolf eis 0", "Skorpion gift 0", "Oni rot 0" }
	for i, w in { 30, 60, 180, 300, 330, 0 } do -- in der Mitte der Wandstücke, nicht vor den Pfeilern und nicht vor den Kojen
		local m = winkelPos(w, L.RADIUS - 1.0)
		local c = if i % 3 == 0 then Color3.fromRGB(70, 16, 26) elseif i % 3 == 1 then Color3.fromRGB(14, 34, 70) else Color3.fromRGB(14, 48, 36)
		local cf = CFrame.lookAt(p3(m.X, 14.5, m.Z), p3(0, 14.5, 0))
		teil(o, "Banner", Vector3.new(6, 15, 0.35), cf, c, Enum.Material.Leather):SetAttribute("Wappen", BESTIEN[i])
		local kante = teil(o, "Bannerkante", Vector3.new(6.4, 0.5, 0.5), cf * CFrame.new(0, -7.6, 0), if i % 2 == 0 then CYAN else ROT, Enum.Material.Neon)
		hof(o, kante, 0.4, 0.88)
		teil(o, "Bannerstange", Vector3.new(7, 0.6, 0.6), cf * CFrame.new(0, 7.8, 0), HELL, Enum.Material.Metal)
	end
end

-- Hochhäuser hinter der Wand: bilden eine Stadt am Horizont (nur Zierde)
local function stadt(o: Model)
	local s = 91
	local function zuf(): number
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
	for i = 0, 47 do
		local w = i * 7.5 + zuf() * 4
		local r = 118 + zuf() * 90
		local h = 50 + zuf() * 150
		local b = 14 + zuf() * 16
		local m = winkelPos(w, r)
		local cf = CFrame.lookAt(p3(m.X, h / 2, m.Z), p3(0, h / 2, 0))
		local farbe = Color3.fromRGB(24 + zuf() * 20, 30 + zuf() * 24, 46 + zuf() * 30)
		teil(o, "Hochhaus", Vector3.new(b, h, b), cf, farbe, Enum.Material.Concrete)
		local akz = if zuf() < 0.5 then CYAN else (if zuf() < 0.5 then ROT else MAGENTA)
		for k = 1, 3 do
			local fy = h * (0.25 + 0.22 * k) + zuf() * 4
			teil(o, "Fensterband", Vector3.new(b * 0.7, 1.6, 0.4), cf * CFrame.new(0, fy - h / 2, -b / 2 - 0.2), akz, Enum.Material.Neon) -- „−Z“ schaut zur Lobby (bis R-3.2 klebten sie hinten)
			zuf() -- (früher: Durchsicht des Bandes; die Zufallsfolge bleibt gleich, damit die Stadt dieselbe ist)
			-- nicht mehr durchsichtig: 144 halb durchsichtige Leuchtbänder musste die Grafik einzeln sortieren und übereinander malen
		end
		if zuf() < 0.5 then
			local spitze = teil(o, "Antenne", Vector3.new(0.8, 14, 0.8), cf * CFrame.new(0, h / 2 + 7, 0), HELL, Enum.Material.Metal)
			local blink = kugel(o, "Warnlicht", 1.6, spitze.Position + Vector3.new(0, 7.5, 0), Color3.fromRGB(255, 70, 60), Enum.Material.Neon)
			blink.Name = "Warnlicht"
		end
	end
end

local function mitte(o: Model)
	zyl(o, "Podest", 26, 1.6, p3(0, 0.8, 0), STAHL2, Enum.Material.Metal, true)
	local r1 = zyl(o, "PodestRing", 24.5, 0.3, p3(0, 1.7, 0), CYAN, Enum.Material.Neon)
	hof(o, r1, 0.8, 0.85)
	zyl(o, "PodestFeld", 22.5, 0.3, p3(0, 1.75, 0), STAHL, Enum.Material.DiamondPlate)
	-- (früher stand hier eine Säule mit Leuchtscheiben; jetzt schwebt hier das Hologramm aus Halle.luau)
	local kern = kugel(o, "Kern", 1, p3(0, 21, 0), CYAN, Enum.Material.Neon)
	kern.Transparency = 1
	licht(kern, CYAN, 70, 1.6)
	-- Schriftzug über dem Platz, unter den Deckenträgern (Unterkante 36,2) – sonst verdecken sie ihn
	schild(o, "BLECHDUELL", Vector2.new(42, 9), p3(0, 31.5, 0), Color3.fromRGB(255, 58, 64), 100)
	-- Treibende Funken über der Halle
	local luft = teil(o, "Funken", Vector3.new(120, 1, 120), CFrame.new(p3(0, 4, 0)), STAHL, Enum.Material.SmoothPlastic)
	luft.Transparency = 1
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Treiben" -- unter diesem Namen schaltet Leistung.luau Luft-Partikel auf „Mittel“ und „Niedrig“ ab
	pe.Color = ColorSequence.new(CYAN)
	pe.LightEmission = 0.9
	pe.Size = NumberSequence.new(0.22)
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.2), NumberSequenceKeypoint.new(1, 1) })
	pe.Rate = 18
	pe.Lifetime = NumberRange.new(8, 12)
	pe.Speed = NumberRange.new(1, 3)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.SpreadAngle = Vector2.new(30, 30)
	pe.Parent = luft
end

-- Portale zum Abstimmen: Betritt man die Fläche, zählt das als Stimme für diese Karte
local function portal(o: Model, nr: number, grad: number)
	local m = winkelPos(grad, 50)
	local pos = p3(m.X, 0, m.Z)
	local cf = CFrame.lookAt(pos, p3(0, 0, 0)) -- −Z zeigt zur Mitte
	local farbe = PORTALFARBEN[nr]
	-- höchstens 0,6 hoch: Darüber geht man hinweg, sonst bekäme die Scheibe einen festen Rand (Huelle.luau)
	local rand = zyl(o, "PortalRand", 17.5, 0.5, pos + Vector3.new(0, 0.16, 0), farbe, Enum.Material.Neon)
	hof(o, rand, 0.7, 0.88)
	zyl(o, "PortalScheibe", 16, 0.6, pos + Vector3.new(0, 0.2, 0), STAHL2, Enum.Material.Metal)
	local feld = zyl(o, "PortalFeld", 13, 0.12, pos + Vector3.new(0, 0.54, 0), farbe, Enum.Material.Neon)
	feld.Transparency = 0.85 -- fast klar: Darüber laufen die Lichtwellen (client/Portalbild.luau)
	feld:SetAttribute("Nr", nr) -- der Spieler-Teil hängt hier „Passt zu deiner Aufgabe“ an (Einstieg)
	local strahl = zyl(o, "PortalStrahl", 11, 30, pos + Vector3.new(0, 15, 0), farbe, Enum.Material.Neon)
	strahl.Transparency = 0.93
	licht(feld, farbe, 34, 1.3)
	-- Rahmen: zwei Pfeiler, Bogen, Leuchtkanten
	for _, x in { -10, 10 } do
		teil(o, "PortalPfeiler", Vector3.new(2.6, 24, 2.6), cf * CFrame.new(x, 12, 6), STAHL, Enum.Material.Metal, true)
		teil(o, "PortalFuss", Vector3.new(4, 1.4, 4), cf * CFrame.new(x, 0.7, 6), STAHL2, Enum.Material.DiamondPlate, true)
		local k = teil(o, "PortalKante", Vector3.new(0.4, 22, 0.4), cf * CFrame.new(x * 0.9, 12, 4.55), farbe, Enum.Material.Neon)
		hof(o, k, 0.4, 0.88)
		teil(o, "PortalKopf", Vector3.new(3.4, 1.2, 3.4), cf * CFrame.new(x, 24.6, 6), STAHL2, Enum.Material.Metal)
	end
	teil(o, "PortalBogen", Vector3.new(24, 2.6, 3), cf * CFrame.new(0, 25, 6), STAHL, Enum.Material.Metal, true)
	local bk = teil(o, "PortalBogenlicht", Vector3.new(21, 0.4, 0.4), cf * CFrame.new(0, 23.5, 4.4), farbe, Enum.Material.Neon)
	hof(o, bk, 0.5, 0.88)
	-- Bildschirm über dem Bogen
	local gehaeuse = teil(o, "Gehaeuse", Vector3.new(22.6, 10.6, 1.2), cf * CFrame.new(0, 32, 6.2), STAHL2, Enum.Material.Metal)
	gehaeuse.Name = "Gehaeuse"
	local bild = teil(o, "Bildschirm", Vector3.new(21.4, 9.4, 0.3), cf * CFrame.new(0, 32, 5.5), Color3.fromRGB(8, 12, 22), Enum.Material.SmoothPlastic)
	local rahmen = teil(o, "Bildrahmen", Vector3.new(22, 10, 0.2), cf * CFrame.new(0, 32, 5.6), farbe, Enum.Material.Neon)
	rahmen.Transparency = 0.2
	bild.CFrame = cf * CFrame.new(0, 32, 5.35)
	local titel = schrift(bild, "Modus", 100, farbe, 0.34, 0.04)
	local karte = schrift(bild, "Karte", 100, Color3.fromRGB(230, 236, 250), 0.3, 0.38)
	local stimmen = schrift(bild, "0 Stimmen", 100, Color3.fromRGB(255, 220, 120), 0.24, 0.72)
	schild(o, tostring(nr), Vector2.new(5, 5), cf.Position + Vector3.new(0, 40, 0), farbe, 100)
	table.insert(portale, { x = m.X, z = m.Z, titel = titel, karte = karte, stimmen = stimmen, feld = feld, rand = rand })
end

-- Geräte: öffnen das Menü an der richtigen Stelle (der Spieler-Teil lauscht auf die Eingabeaufforderung, Attribut „Reiter“)
local GERAETE: { { name: string, reiter: string, text: string, farbe: Color3 } } = {
	{ name = "ARSENAL", reiter = "arsenal", text = "Waffen ausrüsten", farbe = ROT },
	{ name = "SKINS", reiter = "skins", text = "Aussehen ändern", farbe = MAGENTA },
	{ name = "KISTEN", reiter = "kisten", text = "Kisten öffnen", farbe = GRUEN },
	{ name = "AUFGABEN", reiter = "aufgaben", text = "Täglich neu", farbe = CYAN },
	{ name = "BLECH-PASS", reiter = "pass", text = "Belohnungen", farbe = ROT },
	{ name = "PROFIL", reiter = "fortschritt", text = "Level und Erfolge", farbe = CYAN },
}

local function geraet(o: Model, nr: number, grad: number)
	local g = GERAETE[nr]
	local m = winkelPos(grad, 56)
	local pos = p3(m.X, 0, m.Z)
	local cf = CFrame.lookAt(pos, p3(0, 0, 0))
	local farbe: Color3 = g.farbe
	zyl(o, "GeraetSockel", 11, 0.8, pos + Vector3.new(0, 0.4, 0), STAHL2, Enum.Material.Metal, true)
	local ring = zyl(o, "GeraetRing", 11.6, 0.2, pos + Vector3.new(0, 0.85, 0), farbe, Enum.Material.Neon)
	hof(o, ring, 0.5, 0.88)
	teil(o, "GeraetKorpus", Vector3.new(7, 3.4, 3.2), cf * CFrame.new(0, 2.5, 0), STAHL, Enum.Material.Metal, true)
	teil(o, "GeraetBlende", Vector3.new(7.4, 0.5, 3.6), cf * CFrame.new(0, 4.4, 0), STAHL2, Enum.Material.Metal)
	-- schräger Bildschirm
	local bg = cf * CFrame.new(0, 6.0, -0.5) * CFrame.Angles(math.rad(-22), 0, 0)
	teil(o, "GeraetRueck", Vector3.new(7.2, 4.4, 0.8), bg * CFrame.new(0, 0, 0.6), STAHL2, Enum.Material.Metal)
	local rahmen = teil(o, "GeraetRahmen", Vector3.new(6.9, 4.1, 0.2), bg * CFrame.new(0, 0, 0.12), farbe, Enum.Material.Neon)
	rahmen.Transparency = 0.25
	local bild = teil(o, "GeraetBild", Vector3.new(6.4, 3.6, 0.2), bg * CFrame.new(0, 0, 0), Color3.fromRGB(8, 12, 22), Enum.Material.SmoothPlastic)
	bild.Name = "GeraetBild"
	schrift(bild, g.name, 70, farbe, 0.55, 0.08)
	schrift(bild, g.text, 40, Color3.fromRGB(215, 224, 240), 0.28, 0.62)
	-- Tasten und Kabel
	for i = -2, 2 do
		local t = teil(o, "Taste", Vector3.new(0.7, 0.2, 0.7), cf * CFrame.new(i * 1.1, 4.75, 1.1), if i % 2 == 0 then farbe else HELL, if i % 2 == 0 then Enum.Material.Neon else Enum.Material.Metal)
		t.Name = "Taste"
	end
	zyl(o, "GeraetKabel", 0.5, 4, pos + Vector3.new(0, 2, 1.6), Color3.fromRGB(20, 22, 30), Enum.Material.Rubber)
	local wand = winkelPos(grad, 71)
	schild(o, g.name, Vector2.new(15, 3.2), p3(wand.X, 19.4, wand.Z), farbe, 130) -- über der Koje, nicht davor
	-- Eingabeaufforderung (E / Antippen)
	local pr = Instance.new("ProximityPrompt")
	pr.AutoLocalize = false
	pr.ActionText = "Öffnen"
	pr.ObjectText = g.name
	pr:SetAttribute("AktionDe", pr.ActionText) -- der Spieler-Teil übersetzt beide, sobald der Hinweis erscheint
	pr:SetAttribute("DingDe", g.name)
	pr.HoldDuration = 0
	pr.MaxActivationDistance = 14
	pr.RequiresLineOfSight = false
	pr:SetAttribute("Reiter", g.reiter)
	pr.Parent = bild
end

local function einrichtung(o: Model)
	-- Ringbänke
	for i = 0, 9 do
		local w = i * 36 + 18
		if not (w > 330 or w < 30) then -- vor den Portalen bleibt Platz
			local m = winkelPos(w, 36)
			local cf = CFrame.lookAt(p3(m.X, 0, m.Z), p3(0, 0, 0))
			teil(o, "Sitz", Vector3.new(9, 0.6, 2.6), cf * CFrame.new(0, 1.6, 0), Color3.fromRGB(122, 78, 44), Enum.Material.WoodPlanks)
			teil(o, "Lehne", Vector3.new(9, 2.2, 0.5), cf * CFrame.new(0, 2.8, 1.2) * CFrame.Angles(math.rad(-8), 0, 0), Color3.fromRGB(122, 78, 44), Enum.Material.WoodPlanks)
			for _, x in { -4, 4 } do
				teil(o, "Bank-Fuss", Vector3.new(0.7, 1.6, 2.6), cf * CFrame.new(x, 0.8, 0), STAHL2, Enum.Material.Metal)
			end
			local leiste = teil(o, "Bank-Licht", Vector3.new(8.6, 0.18, 0.18), cf * CFrame.new(0, 0.45, -1.2), CYAN, Enum.Material.Neon)
			leiste.Name = "Bank-Licht"
		end
	end
	-- Pflanzentöpfe am Rand: zwischen den Kojen und im Norden
	for i, w in { 99, 125, 151, 172.5, 187.5, 209, 235, 261, 40, 52, 66, 294, 308, 320, 12, 348 } do
		local m = winkelPos(w, 71)
		zyl(o, "Topf", 4.2, 3, p3(m.X, 1.5, m.Z), Color3.fromRGB(70, 74, 88), Enum.Material.Concrete)
		zyl(o, "Erde", 3.6, 0.3, p3(m.X, 3.05, m.Z), Color3.fromRGB(60, 44, 34), Enum.Material.Ground)
		for k = 0, 3 do
			local a = k * PI / 2 + i
			kugel(o, "Laub", 3.2 - k * 0.35, p3(m.X + math.cos(a) * 0.9, 4.2 + k * 0.9, m.Z + math.sin(a) * 0.9), Color3.fromRGB(46 + k * 10, 130 + k * 14, 70), Enum.Material.Grass)
		end
	end
	-- Stehlampen
	for i, w in { 99, 125, 151, 180, 209, 235, 261, 36, 58, 74, 286, 302, 324, 15, 345 } do
		local m = winkelPos(w, 66)
		zyl(o, "Lampenmast", 0.7, 10, p3(m.X, 5, m.Z), STAHL2, Enum.Material.Metal)
		zyl(o, "Lampenfuss", 2.2, 0.8, p3(m.X, 0.4, m.Z), STAHL, Enum.Material.Metal)
		local k = kugel(o, "Lampenkopf", 1.9, p3(m.X, 10.6, m.Z), if i % 2 == 0 then ROT else CYAN, Enum.Material.Neon)
		hof(o, k, 1.3, 0.85)
		if i % 2 == 0 then licht(k, k.Color, 34, 1.15) end -- jede zweite Lampe leuchtet wirklich, etwas heller und weiter
	end
	-- Kisten- und Fassstapel nahe der Wand (zwischen den Pflanzen)
	for _, w in { 46, 60, 300, 314 } do
		local m = winkelPos(w, 70)
		local cf = CFrame.lookAt(p3(m.X, 0, m.Z), p3(0, 0, 0))
		for k = 0, 2 do
			local c = teil(o, "Kiste", Vector3.new(3.6, 3.6, 3.6), cf * CFrame.new(k * 3.9 - 3.9, 1.8, 0) * CFrame.Angles(0, k * 0.05, 0), Color3.fromRGB(110, 84, 54), Enum.Material.WoodPlanks, true)
			teil(o, "Kistenband", Vector3.new(3.7, 0.4, 3.7), c.CFrame * CFrame.new(0, 0.9, 0), Color3.fromRGB(60, 64, 76), Enum.Material.Metal)
			teil(o, "Kistenband", Vector3.new(3.7, 0.4, 3.7), c.CFrame * CFrame.new(0, -0.9, 0), Color3.fromRGB(60, 64, 76), Enum.Material.Metal)
		end
		teil(o, "Kiste", Vector3.new(3.4, 3.4, 3.4), cf * CFrame.new(0, 5.3, 0) * CFrame.Angles(0, 0.3, 0), Color3.fromRGB(122, 94, 60), Enum.Material.WoodPlanks, true)
		zyl(o, "Fass", 3, 3.6, p3(m.X + 5, 1.8, m.Z), Color3.fromRGB(150, 56, 40), Enum.Material.Metal, true)
		zyl(o, "Fassband", 3.15, 0.3, p3(m.X + 5, 1.2, m.Z), HELL, Enum.Material.Metal)
		zyl(o, "Fassband", 3.15, 0.3, p3(m.X + 5, 2.5, m.Z), HELL, Enum.Material.Metal)
	end
	-- Hängelampen und Träger über der Halle
	for i = 0, 11 do
		local m = winkelPos(i * 30 + 15, 44)
		teil(o, "Hangeseil", Vector3.new(0.2, 12, 0.2), CFrame.new(p3(m.X, 34, m.Z)), HELL, Enum.Material.Metal)
		local s = zyl(o, "Hangeschirm", 4.6, 0.7, p3(m.X, 27.6, m.Z), STAHL2, Enum.Material.Metal)
		s.Name = "Hangeschirm"
		local l = zyl(o, "Hangelicht", 3.8, 0.25, p3(m.X, 27.1, m.Z), Color3.fromRGB(255, 236, 190), Enum.Material.Neon)
		if i % 2 == 0 then licht(l, Color3.fromRGB(255, 226, 170), 52, 1.4) end -- jede zweite, dafür heller
	end
	for i = 0, 7 do
		local w = i * 45
		local m = winkelPos(w, 40)
		teil(o, "Traeger", Vector3.new(1.6, 1.6, 80), CFrame.lookAt(p3(m.X, 37, m.Z), p3(0, 37, 0)), STAHL2, Enum.Material.Metal)
	end
	zyl(o, "Traegerring", 82, 1.4, p3(0, 37, 0), STAHL2, Enum.Material.Metal).Transparency = 1
end

local function statuen(o: Model)
	-- Vier legendäre Skins als Denkmäler: Muster, Flügel und Funken legt der eigene Rechner an (client/SkinLeben.luau)
	local SKINS = { 40, 41, 46, 52 }
	for i = 1, 4 do
		local m = winkelPos(({ 72, 108, 252, 288 })[i], 26)
		zyl(o, "StatuePodest", 9, 2.4, p3(m.X, 1.2, m.Z), STAHL2, Enum.Material.Metal, true)
		local r = zyl(o, "StatuePodestRing", 9.6, 0.25, p3(m.X, 2.2, m.Z), if i % 2 == 0 then ROT else CYAN, Enum.Material.Neon)
		hof(o, r, 0.6, 0.88)
		local ok, f = pcall(function()
			local s: any = D.SKINS[SKINS[i] + 1]
			return Bau.roboter({ name = "Statue", farbe = Bau.farbe(s.c1), arm = Bau.farbe(s.arm or s.c2), skin = SKINS[i], akzent = if i % 2 == 0 then ROT else CYAN, waffe = ({ 2, 5, 6, 9 })[i], mass = 1.6 })
		end)
		if ok and f then
			local hum = f:FindFirstChildOfClass("Humanoid")
			if hum then hum:Destroy() end
			f:PivotTo(CFrame.lookAt(p3(m.X, 2.4 + 2.3 * 1.6, m.Z), p3(0, 2.4 + 2.3 * 1.6, 0))) -- steht mit den Stiefeln auf dem Podest
			for _, d in f:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide = false
					d.CanQuery = false
					d.CanTouch = false
				end
			end
			f.Name = "Statue"
			f.Parent = o
		end
		local selten: any = (P.SELTEN :: any)[F.skinSelten(SKINS[i])] or P.SELTEN.l
		schild(o, tostring((D.SKINS[SKINS[i] + 1] :: any).n), Vector2.new(7, 1.2), p3(m.X, 12.4, m.Z), Bau.farbe(selten.farbe), 60)
		local spot = kugel(o, "StatueLicht", 1, p3(m.X, 14, m.Z), Color3.fromRGB(255, 244, 220), Enum.Material.Neon)
		spot.Transparency = 1
		licht(spot, Color3.fromRGB(255, 240, 210), 24, 0.55) -- sanft: helles Blech würde sonst überstrahlen
	end
end

local function anzeigeBauen(o: Model)
	-- großer Bildschirm über dem mittleren Portal: Uhr und Hinweis
	local m = winkelPos(0, 70.5)
	local cf = CFrame.lookAt(p3(m.X, 0, m.Z), p3(0, 0, 0))
	teil(o, "TafelRahmen", Vector3.new(40, 11, 1.4), cf * CFrame.new(0, 29, 0), STAHL2, Enum.Material.Metal)
	local bild = teil(o, "TafelBild", Vector3.new(38, 9.2, 0.4), cf * CFrame.new(0, 29, -0.9), Color3.fromRGB(8, 12, 22), Enum.Material.SmoothPlastic)
	local k = teil(o, "TafelKante", Vector3.new(38.6, 9.8, 0.2), cf * CFrame.new(0, 29, -0.75), CYAN, Enum.Material.Neon)
	k.Transparency = 0.25
	anzeige.zeit = schrift(bild, "Stimm ab", 100, Color3.fromRGB(255, 220, 120), 0.5, 0.05)
	anzeige.hinweis = schrift(bild, "Tritt auf ein Portal oder öffne ein Gerät", 46, Color3.fromRGB(215, 224, 240), 0.3, 0.62)
end

-- Was man sieht, ist auch hier fest (Huelle.luau): Bänke, Töpfe, Lampen, Statuen, Automaten, Theke, Werkstatt …
-- Hinter die Scheiben der Kojen und höher als 16,9 kommt niemand (höchster Stand 8,1 auf einem Gerät + Sprung 3,85 + Körper 4,6).
local function erreichbar(x: number, y: number, z: number): boolean
	local dx, dz = x - L.MITTE.X, z - L.MITTE.Z
	return y < 16.9 and dx * dx + dz * dz < L.RADIUS * L.RADIUS and not Halle.hinterGlas(dx, dz)
end
local function festmachen(o: Instance, schritt: number)
	Huelle.bauen(o, o, { x = L.MITTE.X, z = L.MITTE.Z, w = 2 * L.RADIUS, h = 2 * L.RADIUS, name = "Lobby " .. schritt, erreichbar = erreichbar })
end

local kleid: { [Player]: { any } } = {} -- Farben, Hut, Skin und Aura der Lobby-Figur
local steht: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any -- in diesem Portal steht er gerade (0 = in keinem)
local HAPPEN = 60 -- Zierteile je Bild
L.sofort = false -- nur für Tests: alles in einem Rutsch
function L.bauen()
	if ordner then return end
	local o = Instance.new("Model")
	o.Name = "Lobby"
	portale = {}
	boden(o)
	wand(o)
	mitte(o)
	for i, g in { -48, 0, 48 } do portal(o, i, g) end
	for i, g in { 112, 138, 164, 196, 222, 248 } do geraet(o, i, g) end
	anzeigeBauen(o)
	Bestenliste.bauen(o, L.MITTE)
	festmachen(o, 0)
	-- Boden, Wand, Portale, Geräte und Anzeige stehen sofort. Stadt, Einrichtung und Statuen (der größte Teil der Lobby)
	-- kommen in Häppchen nach – sonst entsteht nach jedem Match alles in einem einzigen Bild (Ruckler).
	local lager = Instance.new("Model")
	local schritte = { stadt, einrichtung, statuen, function(l: Model) Halle.bauen(l, L.MITTE) end }
	o.Parent = workspace
	ordner = o
	if L.sofort then
		for i, s in schritte do
			s(lager)
			if i > 1 then festmachen(lager, i) end -- (die Stadt steht draußen)
			for _, t in lager:GetChildren() do t.Parent = o end
		end
		lager:Destroy()
		return
	end
	task.spawn(function()
		-- Auch das Erzeugen selbst ist verteilt (je Schritt ein eigenes Bild): Wer als Untätiger mitten im Kampf anderer in die Lobby kommt, bremst sie nicht
		for nr, s in schritte do
			task.wait()
			if ordner ~= o then break end -- Lobby inzwischen wieder abgebaut: Rest wegwerfen
			s(lager)
			if nr > 1 then
				task.wait() -- Die Hüllen werden nur beim ersten Mal gerechnet (Serverstart), danach sind sie gemerkt
				if ordner ~= o then break end
				festmachen(lager, nr) -- noch im Lager: Die Kennzeichen für „Niedrig“ müssen dran sein, bevor ein Spieler die Teile bekommt
			end
			local rest = lager:GetChildren()
			local i = 1
			while i <= #rest and ordner == o do
				task.wait()
				if ordner ~= o then break end
				for j = i, math.min(i + HAPPEN - 1, #rest) do rest[j].Parent = o end
				i += HAPPEN
			end
		end
		lager:Destroy()
	end)
end

function L.abbauen()
	if ordner then
		ordner:Destroy()
		ordner = nil
	end
	portale = {}
	anzeige = { zeit = nil, hinweis = nil }
	for sp, f in figuren do
		f:Destroy()
		figuren[sp] = nil
	end
	table.clear(kleid)
end

function L.da(): boolean
	return ordner ~= nil
end

function L.startpunkt(): Vector3
	local w = 122 + math.random() * 116 -- zwischen den Denkmälern bei 108° und 252° (vorher stand jeder Neunte mitten in einem)
	local r = 18 + math.random() * 8
	local m = winkelPos(w, r)
	return p3(m.X, 3.7, m.Z)
end

-- Spieler stellt sich in die Lobby (als Roboter ohne Waffe)
function L.dazu(sp: Player, farbe: Color3, arm: Color3?, hut: number?, skin: number?, aura: number?, wo: CFrame?)
	if not ordner or figuren[sp] then return end
	local f = Bau.roboter({ name = sp.DisplayName, farbe = farbe, akzent = CYAN, arm = arm, hut = hut, skin = skin, aura = aura })
	local pos = L.startpunkt()
	f:PivotTo(wo or CFrame.lookAt(pos, p3(0, pos.Y - L.MITTE.Y, 0)))
	figuren[sp] = f
	if not wo then steht[sp] = nil end -- frisch hingestellt (nicht nur umgezogen)
	kleid[sp] = { farbe, arm, hut, skin, aura }
	local hum = f:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = 22
		hum.MaxHealth = 100
		hum.Health = 100
		-- „Reset“ im Esc-Menü: Figur nach kurzer Pause frisch aufstellen (sonst bliebe man bis zum Matchstart tot)
		hum.Died:Connect(function()
			task.delay(1.5, function()
				if figuren[sp] == f then
					local k = kleid[sp]
					L.weg(sp)
					if sp.Parent then L.dazu(sp, k[1], k[2], k[3], k[4], k[5]) end
				end
			end)
		end)
	end
	sp.Character = f
	f.Parent = workspace
	local wurzel = f.PrimaryPart
	if wurzel then pcall(function() wurzel:SetNetworkOwner(sp) end) end
end

-- Neuer Skin oder Hut: Figur an derselben Stelle in den neuen Sachen
function L.umziehen(sp: Player, farbe: Color3, arm: Color3?, hut: number?, skin: number?, aura: number?)
	local f = figuren[sp]
	if not f or not ordner then return end
	local hum = f:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health <= 0 then -- gerade „Reset“: Die nächste Figur kommt gleich in den neuen Sachen
		kleid[sp] = { farbe, arm, hut, skin, aura }
		return
	end
	local wo = f.PrimaryPart and f.PrimaryPart.CFrame
	L.weg(sp)
	L.dazu(sp, farbe, arm, hut, skin, aura, wo)
end

-- Neue Aura (0 = keine): Dafür reicht das Attribut, die Figur bleibt dieselbe und niemand sieht sie flackern
function L.aura(sp: Player, nr: number)
	local f, k = figuren[sp], kleid[sp]
	if k then k[5] = nr end -- auch die Figur nach dem nächsten „Reset“ trägt sie
	if f then f:SetAttribute("Aura", if nr > 0 then nr else nil) end
end

function L.weg(sp: Player)
	kleid[sp] = nil
	local f = figuren[sp]
	if f then
		figuren[sp] = nil
		f:Destroy()
	end
end

function L.alleWeg()
	table.clear(kleid)
	for sp, f in figuren do
		figuren[sp] = nil
		f:Destroy()
	end
end

-- Mitte des Portals Nr. i (Weltkoordinaten) – für Tests und für die Ausrichtung der Bots
function L.portal(i: number): Vector3?
	local p = portale[i]
	return if p then L.MITTE + Vector3.new(p.x, 3.7, p.z) else nil
end

function L.hat(sp: Player): boolean
	return figuren[sp] ~= nil
end

-- Ein Schritt im Takt des Ablaufs: Wer in einem Portal steht, stimmt dafür; wer hinausfällt, kommt zurück.
-- stimmen: Spieler → Nummer. Gibt zurück, ob sich eine Stimme geändert hat.
function L.pruefen(stimmen: { [Player]: number }, anzahl: number): boolean
	local geaendert = false
	for sp, f in figuren do
		local w = f.PrimaryPart
		if not f.Parent or not w then
			figuren[sp] = nil
		else
			local lokal = w.Position - L.MITTE
			if lokal.Y < -20 or math.abs(lokal.X) > 120 or math.abs(lokal.Z) > 120 then
				local pos = L.startpunkt()
				f:PivotTo(CFrame.new(pos))
			else
				-- Es zählt das Betreten, nicht das Stehen: Sonst wäre eine Stimme im Menü gleich wieder weg, solange man im Portal steht
				local drin = 0
				for i, p in portale do
					if i <= anzahl and (lokal.X - p.x) ^ 2 + (lokal.Z - p.z) ^ 2 < 8.2 ^ 2 and lokal.Y < 9 then drin = i end
				end
				if drin ~= (steht[sp] or 0) then
					steht[sp] = drin
					if drin > 0 and stimmen[sp] ~= drin then
						stimmen[sp] = drin
						geaendert = true
					end
				end
			end
		end
	end
	return geaendert
end

-- Bildschirme: Auswahl, Stimmen und Zeit. wahl = Liste { modusName, karteName }, zaehl = Stimmen je Eintrag.
function L.anzeigen(wahl: { any }, zaehl: { number }, rest: number?, wartet: boolean, meine: { [Player]: number }?)
	for i, p in portale do
		local w = wahl[i]
		if w then
			if p.titel then p.titel.Text = tostring(w.modusName) end
			if p.karte then p.karte.Text = tostring(w.karteName) end
			local n = zaehl[i] or 0
			if p.stimmen then p.stimmen.Text = if n == 0 then "noch keine Stimme" elseif n == 1 then "1 Stimme" else n .. " Stimmen" end
			if p.feld then p.feld.Transparency = if n > 0 then 0.6 else 0.85 end
		end
	end
	if anzeige.zeit then anzeige.zeit.Text = if wartet then "Stimm ab" else "Start in " .. tostring(rest or 0) .. " s" end
	if anzeige.hinweis then
		anzeige.hinweis.Text = if wartet then "Tritt auf ein Portal – das Match startet kurz nach der ersten Stimme" else "Noch umentscheiden? Tritt auf ein anderes Portal"
	end
end

return L
