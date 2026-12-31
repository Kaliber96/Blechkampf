-- Lobby (seit R-1.1): Eine Halle, in der man zwischen den Matches steht, herumläuft, Abstimmungs-Portale betritt und an Geräten
-- Arsenal, Skins, Kisten, Aufgaben, Pass und Profil öffnet. Alles ist aus Roblox-Teilen gebaut (kein Hochladen von Modellen nötig),
-- liegt weit weg von den Karten. Fest sind Boden, Wand und Stufen und – seit Huelle.luau – alles, was man in der Halle sieht und erreicht.
-- Entworfen und in Blender angesehen (Nachbildung der Teile), nicht in Roblox Studio.
local RS = game:GetService("ReplicatedStorage")
local Takt = require(RS.Shared.Takt)
local Bau = require(RS.Shared.Bau)
local D = require(RS.Shared.Daten)
local F = require(RS.Shared.Fortschritt)
local P = require(RS.Shared.PerkDaten)
local HM = require(RS.Shared.Hallenmass)
local KB = require(RS.Shared.Kartenbild)
local Spielereien = require(script.Parent.Spielereien)
local Bestenliste = require(script.Parent.Bestenliste)
local Halle = require(script.Parent.Halle)
local Hallenbau = require(script.Parent.Hallenbau)
local Hallenkoloss = require(script.Parent.Hallenkoloss)
local Hallenzier = require(script.Parent.Hallenzier)
local Hallenzeug = require(script.Parent.Hallenzeug)
local Huelle = require(script.Parent.Huelle)
local Portalbau = require(script.Parent.Portalbau)
local Parcoursbau = require(script.Parent.Parcoursbau)

local L = {}

L.MITTE = HM.MITTE
L.RADIUS = HM.RADIUS -- Innenseite der Wand (alle Maße: shared/Hallenmass.luau)
local PI = math.pi

local CYAN = Color3.fromRGB(61, 252, 255)
local ROT = Color3.fromRGB(255, 48, 54) -- wie in Halle.luau
local GRUEN = Color3.fromRGB(110, 255, 140)
local MAGENTA = Color3.fromRGB(255, 90, 220)
local STAHL = Color3.fromRGB(44, 50, 66)
local HELL = Color3.fromRGB(120, 130, 150)

local ordner: Model? = nil
local figuren: { [Player]: Model } = {}
local portale: { any } = {}
local anzeige: { zeit: { TextLabel }, hinweis: { TextLabel } } = { zeit = {}, hinweis = {} }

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

local winkelPos = HM.ort -- 0° = Norden (−Z), im Uhrzeigersinn

-- ---------------------------------------------------------------------------------------------------------

-- Staub in der Luft der Halle, im Licht warm
local function luft(o: Model)
	local l = teil(o, "Funken", Vector3.new(160, 1, 160), CFrame.new(p3(0, 4, -10)), STAHL, Enum.Material.SmoothPlastic)
	l.Transparency = 1
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Treiben" -- unter diesem Namen schaltet Leistung.luau Luft-Partikel auf „Mittel“ und „Niedrig“ ab
	pe.Color = ColorSequence.new(Color3.fromRGB(255, 220, 170))
	pe.LightEmission = 0.5
	pe.Size = NumberSequence.new(0.16)
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.35), NumberSequenceKeypoint.new(1, 1) })
	pe.Rate = 24
	pe.Lifetime = NumberRange.new(8, 12)
	pe.Speed = NumberRange.new(1, 3)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.SpreadAngle = Vector2.new(30, 30)
	pe.Parent = l
end

-- Portale zum Abstimmen: Betritt man die Fläche, zählt das als Stimme für diese Karte. Gebaut wird es in Portalbau.luau
local function portal(o: Model, nr: number)
	local q = HM.PORTALE[nr]
	local p = Portalbau.bauen({ teil = teil, zyl = zyl, hof = hof, schrift = schrift, schild = schild, licht = licht }, o, nr, HM.portal(L.MITTE, nr), q.farbe)
	p.x, p.z = q.x, q.z
	table.insert(portale, p)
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
	local m = winkelPos(grad, HM.GERAET_R)
	local cf = CFrame.lookAt(p3(m.X, 0, m.Z), p3(0, 0, 0)) -- −Z zeigt zur Mitte
	local farbe: Color3 = g.farbe
	local W, FA, S = Hallenzeug, Hallenzeug.F, Hallenzeug.S
	W.beginn(o, L.MITTE)
	-- Schaltpult aus der Werkstatt: Riffelblech-Tritt, Gehäuse mit Streben, Rohrbügel, dicke Kabel nach hinten
	W.kasten(cf, 10, 0.8, 6.4, 0, 0.4, 0.4, FA.riffel, Enum.Material.DiamondPlate, S.riffel, true, nil, nil, nil, "GeraetSockel")
	W.kasten(cf, 7, 3.4, 3.2, 0, 2.5, 0, FA.blech2, Enum.Material.Metal, S.maschine, true, nil, nil, nil, "GeraetKorpus")
	W.kasten(cf, 7.5, 0.5, 3.8, 0, 4.4, 0, FA.rost, Enum.Material.CorrodedMetal, S.rost, false, nil, nil, nil, "GeraetBlende")
	for _, x in { -1, 1 } do
		W.kasten(cf, 0.8, 4.2, 3.8, x * 3.7, 2.4, 0, FA.traeger, Enum.Material.Metal, S.traeger, false, nil, nil, nil, "GeraetWange")
		W.kasten(cf, 0.6, 5, 0.9, x * 3.9, 6.6, 0.7, FA.traeger, Enum.Material.Metal, nil, false, math.rad(-22), nil, nil, "GeraetWange")
	end
	W.kasten(cf, 5.6, 2.4, 0.3, 0, 2.5, -1.65, FA.rost, Enum.Material.CorrodedMetal, S.rost, false, nil, nil, nil, "GeraetKlappe")
	W.kasten(cf, 9.4, 0.14, 0.14, 0, 0.72, -2.84, farbe, Enum.Material.Neon, nil, false, nil, nil, nil, "GeraetLeiste")
	for i = 0, 3 do W.kasten(cf, 3.2, 0.2, 0.3, 0, 1.75 + i * 0.5, -1.78, FA.dunkel, Enum.Material.Metal, nil, false, nil, nil, nil, "Feinheit") end
	-- schräger Bildschirm; die Farbe des Geräts steckt in Schrift, Leiste und Tasten
	local bg = cf * CFrame.new(0, 6.0, -0.5) * CFrame.Angles(math.rad(-22), 0, 0)
	W.kasten(bg, 7.3, 4.5, 0.8, 0, 0, 0.6, FA.blech2, Enum.Material.Metal, S.maschine, false, nil, nil, nil, "GeraetRueck")
	W.kasten(bg, 6.9, 4.1, 0.2, 0, 0, 0.12, FA.dunkel, Enum.Material.Metal, nil, false, nil, nil, nil, "GeraetRahmen")
	W.kasten(bg, 6.4, 0.16, 0.2, 0, -1.92, 0, farbe, Enum.Material.Neon, nil, false, nil, nil, nil, "GeraetLeiste")
	local bild = teil(o, "GeraetBild", Vector3.new(6.4, 3.6, 0.2), bg, Color3.fromRGB(8, 12, 22), Enum.Material.SmoothPlastic)
	schrift(bild, g.name, 70, farbe, 0.55, 0.08)
	schrift(bild, g.text, 40, Color3.fromRGB(215, 224, 240), 0.28, 0.62)
	for i = -2, 2 do teil(o, "Taste", Vector3.new(0.7, 0.2, 0.7), cf * CFrame.new(i * 1.1, 4.75, 1.1), if i % 2 == 0 then farbe else HELL, if i % 2 == 0 then Enum.Material.Neon else Enum.Material.Metal) end
	W.liegend(cf, "x", 6.4, 0.4, 0, 8.6, 1.6, FA.stahl, Enum.Material.Metal, nil, false, "GeraetBuegel")
	for _, x in { -1.6, 1.2 } do W.kabel((cf * CFrame.new(x, 2, 1.5)).Position, (cf * CFrame.new(x * 2, 0.3, 6)).Position, 0.3, 3, 0.5, FA.gummi, "Fassade") end
	local wand = winkelPos(grad, HM.GANG_INNEN - 1.2)
	schild(o, g.name, Vector2.new(15, 3.2), p3(wand.X, 21.4, wand.Z), farbe, 130) -- am Geländer über der Koje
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

local function statuen(o: Model)
	-- Vier legendäre Skins als Denkmäler: Muster, Flügel und Funken legt der eigene Rechner an (client/SkinLeben.luau)
	local SKINS = { 40, 41, 46, 52 }
	for i = 1, 4 do
		local m = Vector3.new(HM.STATUEN[i][1], 0, HM.STATUEN[i][2])
		local fuss = zyl(o, "StatuePodest", 9, 2.4, p3(m.X, 1.2, m.Z), Hallenzeug.F.beton, Enum.Material.Concrete, true)
		KB.auftragen(fuss, Hallenzeug.S.beton)
		KB.auftragen(zyl(o, "StatuePodestRing", 9.5, 0.5, p3(m.X, 2.1, m.Z), Hallenzeug.F.rost, Enum.Material.CorrodedMetal), Hallenzeug.S.rost)
		local ok, f = pcall(function()
			local s: any = D.SKINS[SKINS[i] + 1]
			return Bau.roboter({ name = "Statue", farbe = Bau.farbe(s.c1), arm = Bau.farbe(s.arm or s.c2), skin = SKINS[i], akzent = if i % 2 == 0 then ROT else CYAN, waffe = ({ 2, 5, 6, 9 })[i], mass = 1.6 })
		end)
		if ok and f then
			local hum = f:FindFirstChildOfClass("Humanoid")
			if hum then hum:Destroy() end
			f:PivotTo(CFrame.lookAt(p3(m.X, 2.4 + 2.3 * 1.6, m.Z), p3(HM.START.X, 2.4 + 2.3 * 1.6, HM.START.Z))) -- steht mit den Stiefeln auf dem Podest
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

-- Uhr und Hinweis auf drei Tafeln: über dem Portal auf der Achse (Blick beim Ankommen), zwischen den Beinen des Kolosses (Blick von den Portalen)
-- und groß über dem Laufgang im Süden (Blick von weit hinten)
local function anzeigeBauen(o: Model)
	for i, q in { { V0 = Vector3.new(0, 45.6, -74.4), b = 17, h = 6.4, seil = 18, sued = true }, { V0 = HM.KOLOSS + Vector3.new(0, 21.4, -3.6), b = 11, h = 4.4, seil = 5, sued = false },
		{ V0 = Vector3.new(0, 43.6, HM.RADIUS - 3), b = 40, h = 10, seil = 5, sued = false } } do
		local ort = p3(q.V0.X, q.V0.Y, q.V0.Z)
		local cf = CFrame.lookAt(ort, ort + Vector3.new(0, 0, if q.sued then 1 else -1)) -- −Z zeigt zum Betrachter
		KB.auftragen(teil(o, "TafelRahmen", Vector3.new(q.b + 0.9, q.h + 0.9, 0.9), cf * CFrame.new(0, 0, 0.6), Hallenzeug.F.blech2, Enum.Material.Metal), Hallenzeug.S.maschine)
		local bild = teil(o, "TafelBild", Vector3.new(q.b, q.h, 0.3), cf, Color3.fromRGB(8, 12, 22), Enum.Material.SmoothPlastic)
		for _, x in { -1, 1 } do teil(o, "TafelKette", Vector3.new(0.3, q.seil, 0.3), cf * CFrame.new(x * q.b * 0.36, q.h / 2 + q.seil / 2 + 0.1, 0.6), HELL, Enum.Material.Metal) end
		table.insert(anzeige.zeit, schrift(bild, "Stimm ab", 100, Color3.fromRGB(255, 220, 120), 0.5, 0.05))
		table.insert(anzeige.hinweis, schrift(bild, "Tritt auf ein Portal oder öffne ein Gerät", 46, Color3.fromRGB(215, 224, 240), 0.3, 0.62))
	end
end

-- Was man sieht, ist auch hier fest (Huelle.luau): Bänke, Töpfe, Lampen, Statuen, Automaten, Theke, Werkstatt …
-- Unten kommt niemand hinter die Scheiben der Kojen und höher als 16,9 (höchster Stand 8,1 auf einem Gerät + Sprung 3,85 + Körper 4,6). Auf dem Laufgang und
-- den Treppen gilt dasselbe noch einmal, vom Gang aus gemessen.
function L.erreichbar(x: number, y: number, z: number): boolean
	local dx, dz = x - L.MITTE.X, z - L.MITTE.Z
	local grad, r = HM.richtung(dx, dz)
	if r >= L.RADIUS then return false end
	if y < 16.9 then return not Halle.hinterGlas(dx, dz) end
	return y > HM.GANG_HOCH - 0.6 and y < HM.GANG_HOCH + 15 and r > HM.GANG_INNEN - 1.5 and grad > HM.TREPPE_UNTEN and grad < 360 - HM.TREPPE_UNTEN
end
local function festmachen(o: Instance, schritt: number)
	Huelle.bauen(o, o, { x = L.MITTE.X, z = L.MITTE.Z, w = 2 * L.RADIUS, h = 2 * L.RADIUS, name = "Lobby " .. schritt, erreichbar = L.erreichbar })
end

local kleid: { [Player]: { any } } = {} -- Farben, Hut, Skin und Aura der Lobby-Figur
local steht: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any -- in diesem Portal steht er gerade (0 = in keinem)
local HAPPEN, DINGE = 60, 200 -- Zierteile je Bild; Modelle (Waffen, Denkmäler) zählen mit allem, was darin steckt
L.WEG = 40 -- so viele Teile verschwinden je Bild, wenn die Halle geht
L.sofort = false -- nur für Tests: alles in einem Rutsch
local alt: Instance? = nil -- die Halle von eben, während sie Stück für Stück verschwindet
local fertig = false
-- Steht die ganze Halle? (Vorher baut niemand die nächste Karte: Beide rechnen Hüllen, das ginge durcheinander)
function L.steht(): boolean return ordner ~= nil and fertig end
local function altWeg()
	local a = alt
	alt = nil
	if a then a:Destroy() end
end
function L.bauen()
	if ordner then return end
	altWeg()
	fertig = false
	local o = Instance.new("Model")
	o.Name = "Lobby"
	portale = {}
	local leben = Instance.new("Folder")
	leben.Name = "Leben"
	Hallenbau.boden(o, L.MITTE)
	Hallenbau.wand(o, L.MITTE)
	luft(o)
	for i in HM.PORTALE do portal(o, i) end
	for i, g in HM.KOJEN do geraet(o, i, g) end
	anzeigeBauen(o)
	Bestenliste.bauen(o, L.MITTE)
	Halle.beleben(leben, L.MITTE)
	leben.Parent = o
	festmachen(o, 0)
	-- Boden, Wand, Portale, Geräte und Anzeige stehen sofort. Alles andere (der größte Teil der Lobby)
	-- kommt in Häppchen nach – sonst entsteht nach jedem Match alles in einem einzigen Bild (Ruckler).
	local lager = Instance.new("Model")
	local mi = L.MITTE
	local schritte: { (l: Model) -> () } = {
		function(l) Hallenkoloss.bauen(l, leben, mi) end,
		function(l) Hallenbau.galerie(l, mi) end,
		statuen,
		function(l) Halle.bauen(l, mi) end,
		function(l) Hallenzier.winkel(l, mi, leben) end,
		function(l) Hallenzier.promenade(l, mi) end,
		function(l) Hallenzier.oben(l, mi) end,
		function(l) Hallenzier.rand(l, mi) end,
		function(l) Hallenzier.wand(l, mi, leben) end,
		function(l) Hallenbau.dach(l, mi) end,
		function(l) Hallenbau.draussen(l, mi) end,
	}
	for i = 1, Parcoursbau.TEILE do table.insert(schritte, function(l) Parcoursbau.bauen(l, mi, i) end) end -- Jump and Run: Was dort trägt, ist von selbst fest
	local FEST = 9 -- bis zu diesem Schritt kommt man an die Dinge heran (die Banner hängen in Sprunghöhe über dem Laufgang); Dach und Stadt brauchen keine Hüllen
	o.Parent = workspace
	ordner = o
	if L.sofort then
		for i, s in schritte do
			s(lager)
			if i <= FEST then festmachen(lager, i) end
			for _, t in lager:GetChildren() do t.Parent = o end
		end
		lager:Destroy()
		Spielereien.halle(o, mi, true)
		fertig = true
		return
	end
	task.spawn(function()
		-- Auch das Erzeugen selbst ist verteilt (je Schritt ein eigenes Bild): Wer als Untätiger mitten im Kampf anderer in die Lobby kommt, bremst sie nicht
		for nr, s in schritte do
			task.wait()
			if ordner ~= o then break end -- Lobby inzwischen wieder abgebaut: Rest wegwerfen
			s(lager)
			if nr <= FEST then
				task.wait() -- Die Hüllen werden nur beim ersten Mal gerechnet (Serverstart), danach sind sie gemerkt
				if ordner ~= o then break end
				festmachen(lager, nr) -- noch im Lager: Die Kennzeichen für „Niedrig“ müssen dran sein, bevor ein Spieler die Teile bekommt
			end
			local rest = lager:GetChildren()
			local i = 1
			while i <= #rest and ordner == o do
				task.wait()
				if ordner ~= o then break end
				local bis, dinge = math.min(i + HAPPEN - 1, #rest), 0
				while i <= bis and dinge < DINGE do
					dinge += 1 + #rest[i]:GetDescendants()
					rest[i].Parent = o
					i += 1
				end
			end
		end
		lager:Destroy()
		if ordner == o then
			Spielereien.halle(o, mi) -- zuletzt: Erst jetzt steht fest, wo an der Wand noch Platz ist
			fertig = true
		end
	end)
end

function L.abbauen()
	local o = ordner
	if o then
		ordner = nil
		if L.sofort then
			o:Destroy()
		else
			-- 13.000 Teile auf einen Schlag wegzuräumen, hielt das Bild 0,2 Sekunden an: Sie gehen in Häppchen. Unter dem neuen Namen gilt sie nicht mehr als Halle
			o.Name = "HalleAlt"
			alt = o
			Takt.abreissen(o, L.WEG, function() return alt == o end)
		end
	end
	portale = {}
	anzeige = { zeit = {}, hinweis = {} }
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
	-- ein paar Mal würfeln: nicht dort, wo gerade schon jemand steht
	local wo = p3(0, 3.7, 0)
	for _ = 1, 12 do
		wo = p3(HM.START.X + (math.random() * 2 - 1) * HM.STARTFELD.X, 3.7, HM.START.Z + (math.random() * 2 - 1) * HM.STARTFELD.Z)
		local frei = true
		for _, f in figuren do
			local w = f.PrimaryPart
			if w and (w.Position - wo).Magnitude < 4.5 then frei = false end
		end
		if frei then break end
	end
	return wo
end

-- Spieler stellt sich in die Lobby (als Roboter ohne Waffe)
function L.dazu(sp: Player, farbe: Color3, arm: Color3?, hut: number?, skin: number?, aura: number?, wo: CFrame?)
	if not ordner or figuren[sp] then return end
	local f = Bau.roboter({ name = sp.DisplayName, farbe = farbe, akzent = CYAN, arm = arm, hut = hut, skin = skin, aura = aura })
	local pos = L.startpunkt()
	f:PivotTo(wo or CFrame.lookAt(pos, p3(HM.START.X, pos.Y - L.MITTE.Y, HM.START.Z - 140))) -- Blick zu den Portalen; so sind auch vom Rand alle sieben im Bild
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

-- Ein Schritt im Takt des Ablaufs: Wer in ein Portal tritt, bekommt das Menü dazu (L.betreten); wer hinausfällt, kommt zurück.
L.betreten = nil :: ((Player, number) -> ())?
function L.pruefen(anzahl: number)
	for sp, f in figuren do
		local w = f.PrimaryPart
		if not f.Parent or not w then
			figuren[sp] = nil
		else
			local lokal = w.Position - L.MITTE
			if lokal.Y < -20 or math.abs(lokal.X) > L.RADIUS + 8 or math.abs(lokal.Z) > L.RADIUS + 8 then
				local pos = L.startpunkt()
				f:PivotTo(CFrame.new(pos))
			else
				-- Es zählt das Betreten, nicht das Stehen: Sonst ginge das Menü gleich wieder auf, solange man im Portal steht
				local drin = 0
				for i, p in portale do
					if i <= anzahl and (lokal.X - p.x) ^ 2 + (lokal.Z - p.z) ^ 2 < 8.2 ^ 2 and lokal.Y < 9 then drin = i end
				end
				if drin ~= (steht[sp] or 0) then
					steht[sp] = drin
					if drin > 0 and L.betreten then L.betreten(sp, drin) end
				end
			end
		end
	end
end

-- Mitten im Match wartet hier, wer nichts tut: Dann gibt es nichts zu wählen. Über jedem Portal steht nur seine Spielart
function L.ruhend(namen: { string })
	for i, p in portale do
		if p.titel then p.titel.Text = namen[i] or "" end
		if p.karte then p.karte.Text = "" end
		if p.stimmen then p.stimmen.Text = "" end
		if p.feld then p.feld.Transparency = 0.62 end
	end
	for _, t in anzeige.zeit do t.Text = "LOBBY" end
	for _, t in anzeige.hinweis do t.Text = "" end
end

L.schild = nil :: { string }? -- { Zeile, Hinweis }: Warteraum einer privaten Runde oder Pause zwischen zwei Runden einer Serie
-- Bildschirme: Auswahl, Stimmen und Zeit. wahl = Liste { modusName, karteName }, zaehl = Stimmen je Eintrag.
function L.anzeigen(wahl: { any }, zaehl: { number }, rest: number?, wartet: boolean, meine: { [Player]: number }?)
	local best = 0
	for _, n in zaehl do best = math.max(best, n) end
	for i, p in portale do
		local w = wahl[i]
		if w then
			if p.titel then p.titel.Text = tostring(w.modusName) end
			if p.karte then p.karte.Text = tostring(w.karteName) end
			local n = zaehl[i] or 0
			if p.stimmen then p.stimmen.Text = if n == 0 then "" elseif n == 1 then "1 Stimme" else n .. " Stimmen" end
			if p.feld then p.feld.Transparency = if n == 0 then 0.62 elseif n == best then 0.25 else 0.45 end -- Glut in den Fugen des Bodens: wer vorn liegt, leuchtet am hellsten
		end
	end
	local s = L.schild
	for _, t in anzeige.zeit do t.Text = if s then s[1] elseif wartet then "Stimm ab" else "Start in " .. tostring(rest or 0) .. " s" end
	for _, t in anzeige.hinweis do
		t.Text = if s then s[2] elseif wartet then "Tritt auf ein Portal – das Match startet kurz nach der ersten Stimme" else "Noch umentscheiden? Tritt auf ein anderes Portal"
	end
end

return L
