-- Baut eine Karte aus den Maßen von Blechduell (Rechtecke mit Unter- und Oberkante) und stellt das Licht der Welt ein.
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local Takt = require(RS.Shared.Takt)
local D: any = require(RS.Shared.Daten)
local Bau = require(RS.Shared.Bau)
local Ku = require(script.Parent.Kulisse)
local WD = require(script.Parent.Weltding)
local Ho = require(script.Parent.Horizont)
local Ra = require(script.Parent.Raum)
local DT = require(script.Parent.Detail)
local HU = require(script.Parent.Huelle)
local IN = require(script.Parent.Innen)
local KB = require(RS.Shared.Kartenbild)
local ZmWege = require(script.Parent.ZmWege) -- die Zombie-Karte „Sperrwerk“ hat mehrere Ebenen: Steht sie, beantwortet ZmWege alle Fragen nach Wegen
local ZmBau = require(script.Parent.ZmBau)
local RkWege = require(script.Parent.RkWege) -- das Raketenfeld hat Gräben und einen Tunnel: ebenso eigene Wege mit Höhe
local RkBau = require(RS.Shared.RkBau)
local RkRaum = require(RS.Shared.RkRaum)
local SG = require(script.Parent.Sprengung) -- Löcher durch Explosionen
local SP = require(script.Parent.Spielereien) -- kleine Dinge zum Entdecken an freien Wänden

local K = {}
K.aktuell = nil :: any
K.ordner = nil :: Model?

-- Baustoffe je Welt: Boden, Wand, Kiste
local STOFF: { [string]: { Enum.Material } } = {
	hall = { Enum.Material.DiamondPlate, Enum.Material.Metal, Enum.Material.WoodPlanks },
	neon = { Enum.Material.SmoothPlastic, Enum.Material.Metal, Enum.Material.Metal },
	temple = { Enum.Material.Cobblestone, Enum.Material.Sandstone, Enum.Material.Limestone },
	moon = { Enum.Material.Slate, Enum.Material.Metal, Enum.Material.Metal },
	ice = { Enum.Material.Glacier, Enum.Material.Ice, Enum.Material.WoodPlanks },
	desert = { Enum.Material.Sand, Enum.Material.Sandstone, Enum.Material.WoodPlanks },
	lava = { Enum.Material.Basalt, Enum.Material.Rock, Enum.Material.Metal },
	port = { Enum.Material.Concrete, Enum.Material.Metal, Enum.Material.DiamondPlate },
	sakura = { Enum.Material.Grass, Enum.Material.Wood, Enum.Material.WoodPlanks },
	cave = { Enum.Material.Rock, Enum.Material.Slate, Enum.Material.WoodPlanks },
	roof = { Enum.Material.Concrete, Enum.Material.Brick, Enum.Material.WoodPlanks },
	zmb = { Enum.Material.Concrete, Enum.Material.CorrodedMetal, Enum.Material.WoodPlanks },
}

local FUGEN = { hall = true, neon = true, port = true, roof = true, zmb = true }

local function block(eltern: Instance, name: string, size: Vector3, pos: Vector3, farbe: Color3, mat: Enum.Material): Part
	Takt.punkt()
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.Position = pos
	p.Color = farbe
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = eltern
	return p
end

-- Liste für Strahlen, die nur die Karte treffen sollen
function K.nurKarte(): { Instance }
	return if K.ordner then { K.ordner :: Instance } else {}
end

-- Strahl-Einstellung „nur die Karte treffen“: ein einziges Mal je Karte anlegen statt bei jedem Sichttest neu
-- (Bots prüfen die Sicht viele Male in der Sekunde)
local strahlP: RaycastParams? = nil
local strahlFuer: Instance? = nil
function K.strahlKarte(): RaycastParams
	local p = strahlP
	if not p or strahlFuer ~= K.ordner then
		local neuP = RaycastParams.new()
		neuP.FilterType = Enum.RaycastFilterType.Include
		neuP.FilterDescendantsInstances = K.nurKarte()
		strahlP, strahlFuer = neuP, K.ordner
		return neuP
	end
	return p
end

-- Die unsichtbare Sperre über der Außenmauer (niemand springt hinaus). Sie steht bei den Effekten, nicht in der Karte: Was anstößt, trifft in Roblox
-- auch jeder Strahl – CanQuery = false wirkt nur zusammen mit CanCollide = false (in Studio nachgemessen). In der Karte schlugen Schüsse über die
-- Mauer mitten in der Luft ein, mit Funken und schwebendem Loch. Alle Strahlen im Spiel übergehen die Effekte.
local sperren: { BasePart } = {}

-- ---------- Vorausbauen ----------
-- Eine Karte zu bauen dauert rund 0,8 Sekunden. Beim Start des Matches in einem Rutsch hieß das: Alles steht so lange still. Darum entsteht sie schon,
-- während der Start herunterläuft (die Halle steht 4000 Studs daneben): K.vorbereiten baut in Häppchen und stellt sie als „Vorkarte“ hin, auch das in
-- Häppchen; K.bauen schaltet sie dann nur noch um. Kommt es anders (andere Spielart gewinnt), wird sie verworfen.
K.JE_BILD = 0.006 -- so viele Sekunden je Bild
type Vorab = { nr: number, karte: any, runde: boolean, los: boolean, bereit: boolean, ord: Instance?, m: any }
local vorab: Vorab? = nil
local vorige: Instance? = nil -- Klassik: die Karte der letzten Runde; sie bleibt stehen, bis die nächste fertig im Speicher liegt (K.naechste)
local misslungen = "" -- diese Karte ging voraus nicht: nicht viermal je Sekunde noch einmal versuchen, sie entsteht dann beim Start
local rohbau: (nr: number, karte: any?, sanft: boolean?) -> any
local raeumen: () -> ()
local function imVorbau(): boolean return vorab ~= nil and Takt.drin() end
function K.verwerfen()
	local v = vorab
	if not v then return end
	vorab = nil
	Takt.weg()
	if v.ord then v.ord:Destroy() end
	raeumen()
end
-- Wird gerade eine gebaut, die noch nicht steht?
function K.baut(): boolean
	return vorab ~= nil and not vorab.bereit
end
function K.vorbereiten(nr: number, karte: any?)
	if K.ordner or misslungen == nr .. tostring(karte) then return end -- es wird noch gespielt
	local alt = vorab
	if alt and alt.nr == nr and alt.karte == karte then return end
	K.verwerfen()
	local v: Vorab = { nr = nr, karte = karte, runde = vorige ~= nil, los = false, bereit = false, ord = nil, m = nil }
	vorab = v
	Takt.neu(function() v.m = rohbau(nr, karte, true) end)
	task.spawn(function()
		while vorab == v and not v.bereit do
			local _, fehler = Takt.weiter(K.JE_BILD)
			if fehler then
				warn("[Blechduell] Vorausbauen:", fehler)
				misslungen = nr .. tostring(karte)
				K.verwerfen()
				return
			end
			task.wait()
		end
	end)
end
-- Steht die nächste Karte schon bereit? (nr, karte wie bei K.bauen)
function K.bereit(nr: number, karte: any?): boolean
	return vorab ~= nil and vorab.nr == nr and vorab.karte == karte and vorab.bereit
end
-- Im Vorausbau: das Fertige Stück für Stück in die Welt stellen, dann auf den Start warten
local HAPPEN = 60 -- Teile je Bild
K.RUNDE = 200 -- … und zwischen zwei Runden Klassik: Dort warten alle darauf
local alt: Instance? = nil -- die Karte von eben, während sie Stück für Stück verschwindet
local function hinstellen(ord: Instance, deko: Instance): boolean
	local v = vorab
	if not v then return false end
	local function steht(): boolean return vorige ~= nil or (alt ~= nil and (alt :: Instance).Parent ~= nil) end
	while steht() and not v.los do coroutine.yield() end -- beide stünden sonst ineinander
	v.ord = ord
	ord.Name = "Vorkarte"
	local lager = Instance.new("Model")
	local teile: { { Instance } } = {}
	for _, o in { ord, deko } do
		for _, k in o:GetChildren() do
			if k == deko then continue end
			table.insert(teile, { k, o })
			k.Parent = lager
		end
	end
	ord.Parent = workspace
	local n = 0
	for _, q in teile do
		q[1].Parent = q[2]
		n += 1 + #q[1]:GetDescendants()
		if n >= (if v.runde then K.RUNDE else HAPPEN) then
			n = 0
			Takt.bild()
		end
	end
	lager:Destroy()
	v.bereit = true
	while not v.los do coroutine.yield() end
	ord.Name = "Karte"
	return true
end

raeumen = function()
	if vorige and not imVorbau() then
		vorige:Destroy()
		vorige = nil
	end
	if alt then
		alt:Destroy()
		alt = nil
	end
	for _, sp in sperren do sp:Destroy() end
	table.clear(sperren)
	if ZmWege.an then ZmBau.aus() end
	if RkWege.an then RkWege.aus() end
	if K.ordner then
		K.ordner:Destroy()
		K.ordner = nil
	end
	K.aktuell = nil
end
K.WEG = 40 -- so viele Teile verschwinden je Bild
-- sanft: in Häppchen (nach dem Match, wenn alle in die Halle gehen); sonst sofort
function K.abbauen(sanft: boolean?)
	local o = K.ordner or vorige
	vorige = nil
	K.verwerfen()
	if sanft and o then
		K.ordner = nil
		raeumen()
		o.Name = "KarteAlt"
		alt = o
		Takt.abreissen(o, K.WEG, function() return alt == o end)
	else
		raeumen()
	end
end

-- Klassik: Während alle ihre Fähigkeit aussuchen, entsteht die Karte der nächsten Runde im Speicher. Die alte bleibt so lange stehen (niemand läuft mehr darauf).
-- In einem Stück gebaut stand nach jeder Runde alles rund 0,8 Sekunden still.
K.WECHSEL = 240 -- so viele Teile der alten verschwinden dann je Bild: Der Wechsel selbst soll kurz sein
function K.naechste(nr: number)
	local o = K.ordner
	if not o or ZmWege.an or RkWege.an or vorab then return end
	K.ordner, K.aktuell = nil, nil
	vorige = o -- vor dem Bauen merken: Das erste Häppchen läuft sofort
	K.vorbereiten(nr)
end
-- Alle haben gewählt: die alte weg, die neue hin. Danach K.bereit abwarten und K.bauen rufen
function K.wechseln()
	local o = vorige
	if not o then return end
	vorige = nil
	o.Name = "KarteAlt"
	alt = o
	Takt.abreissen(o, K.WECHSEL, function() return alt == o end)
end

-- Stimmung je Kartenwelt (R-0.7): Tageszeit, Farbstich, Sättigung, Kontrast, Leuchten (Bloom), Sonnenstrahlen
-- und was durch die Luft treibt (Farbe, Menge je Sekunde, Fallgeschwindigkeit, Größe). wolken = { wie viel Himmel sie bedecken, wie dicht }, dunst = Schleier in der Ferne.
-- hell, umgebung, mond (nur Nachtwelten): Belichtung, Grundlicht und Mondlicht, wo die üblichen Werte überstrahlen (weiße Wände der Mondbasis).
-- glut (nur Nachtwelten) = Lichtschein am Horizont { unten, oben, Stärke }: davor stehen Berge und Stadt als Umriss.
local STIMMUNG: { [string]: any } = {
	hall = { glut = { "#d07a34", "#3a4a9a", 0.7 }, zeit = 14, ton = "#e8eeff", satt = -0.05, kontrast = 0.08, bloom = 0.71, strahlen = 0.02, luft = { "#c8d4ee", 10, 0.6, 0.12 } },
	neon = { glut = { "#d23cc8", "#3c28be", 0.8 }, zeit = 0, ton = "#e6d8ff", satt = 0.25, kontrast = 0.15, bloom = 1.02, strahlen = 0, luft = { "#ff5cf0", 8, -0.8, 0.14 } },
	temple = { zeit = 16.2, wolken = { 0.55, 0.6 }, dunst = 1.3, ton = "#ffe9c4", satt = 0.08, kontrast = 0.1, bloom = 0.71, strahlen = 0.12, luft = { "#ffe2a0", 12, 0.5, 0.12 } },
	moon = { glut = { "#4a78d8", "#3a2a86", 0.55 }, zeit = 0, hell = 0.2, umgebung = 0.6, ton = "#d6e2ff", satt = -0.2, kontrast = 0.18, bloom = 0.76, strahlen = 0, luft = { "#e8eeff", 5, 0.2, 0.1 } },
	ice = { zeit = 10.5, wolken = { 0.62, 0.7 }, dunst = 1.6, ton = "#dff2ff", satt = -0.1, kontrast = 0.05, bloom = 0.80, strahlen = 0.05, luft = { "#ffffff", 70, 6, 0.22 } },
	desert = { zeit = 14.6, wolken = { 0.4, 0.3 }, dunst = 2, ton = "#ffe6b8", satt = 0.1, kontrast = 0.1, bloom = 0.71, strahlen = 0.16, luft = { "#e8c98a", 22, 1.2, 0.16 } },
	lava = { glut = { "#ff5a1e", "#7a1410", 0.8 }, zeit = 19.2, ton = "#ffc9a8", satt = 0.2, kontrast = 0.2, bloom = 0.94, strahlen = 0.04, luft = { "#ff7a2a", 30, -3, 0.18 } },
	port = { zeit = 8.2, wolken = { 0.68, 0.7 }, dunst = 2.2, ton = "#dfe9f0", satt = -0.12, kontrast = 0.06, bloom = 0.66, strahlen = 0.1, luft = { "#cfd8e0", 8, 0.8, 0.12 } },
	sakura = { zeit = 15.5, wolken = { 0.5, 0.5 }, dunst = 1.2, ton = "#ffe4ee", satt = 0.15, kontrast = 0.04, bloom = 0.76, strahlen = 0.1, luft = { "#ffb7d2", 40, 2.2, 0.26 } },
	cave = { glut = { "#3caabe", "#4632b4", 0.9 }, zeit = 0, ton = "#d8ffe9", satt = -0.05, kontrast = 0.16, bloom = 0.85, strahlen = 0, luft = { "#7dffc0", 10, -0.5, 0.14 } },
	roof = { zeit = 17.2, wolken = { 0.58, 0.6 }, dunst = 1.8, ton = "#ffd9c2", satt = 0.12, kontrast = 0.1, bloom = 0.76, strahlen = 0.14, luft = { "#ffd0a0", 6, 0.4, 0.1 } },
	-- Lobby-Halle (nicht über eine Karte wählbar): Licht der Dachgärten, aber klare Luft – mit ihrem Dunst lag in der großen Halle ab 60 Studs ein grauer Schleier
	halle = { zeit = 16.7, wolken = { 0.5, 0.55 }, dunst = 0.5, dichte = 0.1, grund = 0.56, belichtung = 0.22, ton = "#ffdcc0", satt = 0.26, kontrast = 0.16, bloom = 0.8, strahlen = 0.12 },
	zmb = { glut = { "#6fae5a", "#1e4a50", 0.6 }, zeit = 0, ton = "#cfe6cf", satt = -0.3, kontrast = 0.22, bloom = 0.71, strahlen = 0, luft = { "#9ad08a", 14, 0.5, 0.16 } },
}
K.STIMMUNG = STIMMUNG

local function effekt(klasse: string): any
	local e = Lighting:FindFirstChildOfClass(klasse) or Instance.new(klasse)
	e.Parent = Lighting
	return e
end

-- Farbe entsättigen (anteil 1 = grau gleicher Helligkeit) und abdunkeln
local function matt(c: Color3, anteil: number, hell: number): Color3
	local g = c.R * 0.3 + c.G * 0.59 + c.B * 0.11
	return Color3.new((c.R + (g - c.R) * anteil) * hell, (c.G + (g - c.G) * anteil) * hell, (c.B + (g - c.B) * anteil) * hell)
end
local WEISS = Color3.new(1, 1, 1)

-- Natürliches Tageslicht (R-1.9, in echtem Studio abgestimmt): weiße Sonne, kühle fast neutrale Schatten, der Himmel hellt auf.
-- Die Farbe einer Welt kommt aus ihren Dingen; Licht und Farbstich geben nur noch einen Hauch dazu – vorher war jeder Schatten grün oder gelb.
local function licht(th: any, welt: string?, feld: boolean?)
	local hemi = Bau.farbe(th.hemi[1])
	local sm = STIMMUNG[welt or "hall"] or STIMMUNG.hall
	-- In echtem Studio abgestimmt (22.12.): Die Sonne steht immer über dem Horizont (ab 18 Uhr ist sie weg und alles wird schwarz),
	-- Metall spiegelt den Himmel (Environment…), nachts hellt die Belichtung auf.
	-- Nachts um 3 steht der Mond schräg am Himmel: Er leuchtet Berge, Türme und Wände von der Seite an (um 0 Uhr steht er senkrecht, dann bleiben alle Wände schwarz)
	Lighting.ClockTime = if th.night then 3 else if sm.zeit == 0 then 14 else math.clamp(sm.zeit, 6.6, 17.7)
	Lighting.GeographicLatitude = 35
	Lighting.Brightness = if th.night then sm.mond or 7 else 3
	Lighting.ShadowSoftness = if th.night then 0.3 else 0.18
	Lighting.Ambient = if th.night then matt(hemi:Lerp(Color3.fromRGB(170, 170, 185), 0.6), 0, sm.umgebung or 0.8) else matt(hemi, 0.6, sm.grund or 0.34)
	if feld then Lighting.Ambient = matt(hemi, 0.8, 0.58) end -- Raketenfeld: helle, fast farblose Schatten unter den Dächern, so wie die anderen Tageskarten (draußen gilt OutdoorAmbient)
	-- Nacht 0,8: Mit der Lichtart „Realistic“ (default.project.json) wären große Karten mit wenigen Lampen sonst zu dunkel zum Spielen (Großstadt, Vulkankrater)
	Lighting.OutdoorAmbient = if th.night then Lighting.Ambient else matt(hemi, 0.6, 0.56)
	Lighting.EnvironmentDiffuseScale = if th.night then 0.6 else 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.ColorShift_Top = Bau.farbe(th.sun[1]):Lerp(Color3.new(0, 0, 0), if th.night then 0.93 else 0.9)
	Lighting.FogColor = Bau.farbe(th.fog)
	Lighting.FogStart = th.fn[1] * 8
	Lighting.FogEnd = th.fn[2] * 10
	Lighting.ExposureCompensation = if th.night then sm.hell or 0.7 else sm.belichtung or 0.1
	local at: Atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	at.Parent = Lighting
	at.Density = if th.night then 0.2 else sm.dichte or 0.28 -- nachts dünner, sonst verschluckt die Luft den Schein am Horizont
	at.Offset = 0.1
	at.Color = if th.night then Bau.farbe(th.sky[2]) else Bau.farbe(th.sky[2]):Lerp(Color3.fromRGB(199, 209, 220), 0.6)
	at.Decay = if th.night then Bau.farbe(th.fog) else Bau.farbe(th.fog):Lerp(Color3.fromRGB(120, 140, 170), 0.6)
	at.Glare = if th.night then 0 else 0.2
	at.Haze = if th.night then 0 else sm.dunst or 1.2
	local himmel: Sky = effekt("Sky")
	himmel.StarCount = 5000
	local wolken = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	wolken.Enabled = not th.night
	local decke = sm.wolken or { 0.5, 0.7 } -- auch ohne Angabe setzen: Sonst bliebe die Decke der Karte davor (Nachtkarten, die ihr Bild am Tag zeigt)
	wolken.Cover, wolken.Density = decke[1], decke[2]
	wolken.Color = Bau.farbe(sm.ton):Lerp(WEISS, 0.7)
	wolken.Parent = workspace.Terrain
	local cc: ColorCorrectionEffect = effekt("ColorCorrectionEffect")
	cc.TintColor = Bau.farbe(sm.ton):Lerp(WEISS, if th.night then 0.25 else 0.65)
	cc.Saturation = sm.satt
	cc.Contrast = sm.kontrast
	cc.Brightness = 0
	local bl: BloomEffect = effekt("BloomEffect")
	-- Die Schwelle 2,2 lässt nur Leuchtteile glühen – mit 1,6 überstrahlen gelbe und helle Roboter unter Lampen, mit 0,9 auch Wände (in Studio verglichen).
	-- Achtung beim Ansehen: Die ersten Sekunden zeigt Roblox eine niedrige Grafikstufe ganz ohne Schein, im Bearbeiten-Modus auch später.
	bl.Intensity = sm.bloom
	bl.Size = 28
	bl.Threshold = 2.2
	local sr: SunRaysEffect = effekt("SunRaysEffect")
	sr.Intensity = if th.night then 0 else sm.strahlen
	sr.Spread = 0.6
	sr.Enabled = sr.Intensity > 0
	-- Manche Karten legen auf dem Gerät des Spielers ihr eigenes Licht darüber (client/Kartenlicht.luau). Setzt der Server danach denselben Wert wie zuvor,
	-- überträgt Roblox nichts, und das örtliche Licht bliebe stehen: Darum steht hier der ganze Stand zum Zurückstellen
	Lighting:SetAttribute("Grundlicht", KB.lesen())
end

-- Lichtschein am Horizont: ein Kranz aus 24 breiten Lichtbändern weit draußen (kein Teil, kein Licht, kein Schatten – kostet fast nichts)
local GLUT_WEIT, GLUT_HOCH, GLUT_ZAHL = 900, 520, 24
local function horizont(eltern: Instance, glut: { any })
	local a = Instance.new("Part")
	a.Name = "Horizontglut"
	a.Color = Bau.farbe(glut[1])
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.CanTouch = false
	a.CastShadow = false
	a.Transparency = 1
	a.Size = Vector3.new(1, 1, 1)
	a.Position = Vector3.new(0, 0, 0)
	local breite = 2 * GLUT_WEIT * math.tan(math.pi / GLUT_ZAHL)
	local farbe = ColorSequence.new(Bau.farbe(glut[1]), Bau.farbe(glut[2]))
	local durchsicht = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.2, 0.37), NumberSequenceKeypoint.new(0.55, 0.82), NumberSequenceKeypoint.new(1, 1) })
	for i = 1, GLUT_ZAHL do
		local w = i / GLUT_ZAHL * 2 * math.pi
		-- Die Bänder stehen flach zur Mitte gewandt (Ansatz-Achse X nach oben, Y den Kranz entlang)
		local fuss = CFrame.new(math.cos(w) * GLUT_WEIT, -30, math.sin(w) * GLUT_WEIT) * CFrame.Angles(0, -w, 0) * CFrame.Angles(math.pi / 2, math.pi / 2, 0)
		local u, o = Instance.new("Attachment"), Instance.new("Attachment")
		u.CFrame = fuss
		o.CFrame = fuss + Vector3.new(0, GLUT_HOCH, 0)
		u.Parent, o.Parent = a, a
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = u, o
		b.FaceCamera = false
		b.Width0, b.Width1 = breite, breite
		b.Segments = 12
		b.LightInfluence = 0
		b.LightEmission = 1
		b.Brightness = glut[3]
		b.Color = farbe
		b.Transparency = durchsicht
		b.Parent = a
	end
	a.Parent = eltern
end

-- Zierde: nur zum Ansehen. Was davon mehr als 0,6 Studs in den Raum ragt, bekommt am Ende von K.bauen feste Körper (Huelle.luau)
local function zier(eltern: Instance, name: string, size: Vector3, pos: Vector3, farbe: Color3, mat: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Position = pos
	p.Color = farbe
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = eltern
	return p
end

-- Wandschmuck an den Seiten der hohen Wände (Aussehen je Welt in Weltding.wandseite).
-- Alles ist Zierde und ragt höchstens 0,4 Studs aus der Wand: Die Wand selbst fängt die Kugeln.
local schmuckMax = 900 -- Teile je Karte, damit große Karten nicht ruckeln (große Karten 1150, Raketenfeld 780)
local schmuckZahl = 0

local function wandSchmuck(p: { number }, farbe: Color3, mat: Enum.Material, W: number, H: number, zufall: () -> number)
	local h0, h1 = p[5], p[6]
	local mx, mz = p[1] + p[3] / 2 - W / 2, p[2] + p[4] / 2 - H / 2
	-- vier Seiten: Mitte, Drehung (örtliches +Z zeigt nach außen), Länge
	local seiten = {
		{ Vector3.new(mx, 0, mz + p[4] / 2), 0, p[3] },
		{ Vector3.new(mx, 0, mz - p[4] / 2), math.pi, p[3] },
		{ Vector3.new(mx + p[3] / 2, 0, mz), math.pi / 2, p[4] },
		{ Vector3.new(mx - p[3] / 2, 0, mz), -math.pi / 2, p[4] },
	}
	WD.wandbeginn(mx, mz, p[3], p[4])
	for _, s in seiten do
		local L = s[3] :: number
		if L >= 3.5 and schmuckZahl < schmuckMax then
			schmuckZahl += WD.wandseite(CFrame.new(s[1] :: Vector3) * CFrame.Angles(0, s[2] :: number, 0), L, h0, h1, farbe, mat, zufall)
		end
	end
end

-- ---------- Wegenetz für Bots und Zombies ----------
-- Die Karte wird in Felder von 1,5 Studs geteilt. Ein Feld ist „zu“, wenn dort ein Hindernis steht (mit dem halben Roboter als Rand).
-- Für jedes Ziel wird einmal ausgerechnet, wie weit es von jedem Feld aus ist (Abstandsfeld); alle Verfolger desselben Ziels teilen es sich.
local ZELLE = 1.5
local RAND = 1.6 -- halbe Roboterbreite (1,3) plus etwas Luft
K.netz = nil :: any

local function netzBauen(m: any)
	local nx, nz = math.ceil(m.w / ZELLE), math.ceil(m.h / ZELLE)
	local zu: { boolean } = table.create(nx * nz, false)
	local hind: { { number } } = {} -- Hindernisse mit Rand: x0, x1, z0, z1 (Kartenmitte = 0/0)
	-- Rand der Karte
	for iz = 0, nz - 1 do
		for ix = 0, nx - 1 do
			local cx, cz = (ix + 0.5) * ZELLE, (iz + 0.5) * ZELLE
			if cx < RAND or cz < RAND or cx > m.w - RAND or cz > m.h - RAND then zu[iz * nx + ix + 1] = true end
		end
	end
	local function sperren(x: number, z: number, b: number, t: number)
		local x0 = math.max(0, math.floor((x - RAND) / ZELLE - 0.5) + 1)
		local x1 = math.min(nx - 1, math.ceil((x + b + RAND) / ZELLE - 0.5) - 1)
		local z0 = math.max(0, math.floor((z - RAND) / ZELLE - 0.5) + 1)
		local z1 = math.min(nz - 1, math.ceil((z + t + RAND) / ZELLE - 0.5) - 1)
		for iz = z0, z1 do
			for ix = x0, x1 do
				zu[iz * nx + ix + 1] = true
			end
		end
		table.insert(hind, { x - RAND - m.w / 2, x + b + RAND - m.w / 2, z - RAND - m.h / 2, z + t + RAND - m.h / 2 })
	end
	for _, p in m.parts do
		-- Hindernis für Läufer: reicht in Körperhöhe (unter 5,2 Studs) und ist höher als eine Stufe
		if p[5] < 5.2 and p[6] > 0.6 and p[6] - p[5] > 0.05 and p[3] > 0.05 and p[4] > 0.05 then sperren(p[1], p[2], p[3], p[4]) end
	end
	-- … und was an Zierde fest ist (Huelle.luau): Laternen, Bäume, Automaten
	for _, r in m.huellen or {} do sperren(r[1] + m.w / 2, r[3] + m.h / 2, r[2] - r[1], r[4] - r[3]) end
	K.netz = { nx = nx, nz = nz, zu = zu, hind = hind, w = m.w, h = m.h, felder = {} :: { [number]: any }, zahl = 0 }
end

-- Hauptgebiet: das größte zusammenhängende Stück freier Felder. Manche Karten haben abgeschlossene Ecken (ein Haus ohne Tür, in das
-- man nur durchs Fenster springt): Wer dort als Bot startet, findet nie heraus und läuft an der Wand hin und her. Startpunkte,
-- Streifziele und Fundstellen liegen deshalb nur im Hauptgebiet. Wird beim ersten Gebrauch gerechnet und gilt, bis sich das Netz ändert.
-- pause: wird alle paar hundert Felder gerufen und darf warten (Rechnen in Portionen, siehe K.takt)
local function hauptRechnen(n: any, pause: ((number) -> ())?): { boolean }
	local nx: number, nz: number, zu: { boolean } = n.nx, n.nz, n.zu
	local marke: { number } = table.create(nx * nz, 0)
	local schlange: { number } = table.create(256, 0)
	local bestNr, bestZahl, nr = 0, 0, 0
	for start = 1, nx * nz do
		if pause and start % 4000 == 0 then pause(500) end
		if not zu[start] and marke[start] == 0 then
			nr += 1
			marke[start] = nr
			schlange[1] = start
			local kopf, ende = 1, 1
			while kopf <= ende do
				local c = schlange[kopf]
				kopf += 1
				if pause and kopf % 500 == 0 then pause(500) end
				local ix = (c - 1) % nx
				if ix > 0 and marke[c - 1] == 0 and not zu[c - 1] then
					marke[c - 1] = nr
					ende += 1
					schlange[ende] = c - 1
				end
				if ix < nx - 1 and marke[c + 1] == 0 and not zu[c + 1] then
					marke[c + 1] = nr
					ende += 1
					schlange[ende] = c + 1
				end
				if c > nx and marke[c - nx] == 0 and not zu[c - nx] then
					marke[c - nx] = nr
					ende += 1
					schlange[ende] = c - nx
				end
				if c <= nx * (nz - 1) and marke[c + nx] == 0 and not zu[c + nx] then
					marke[c + nx] = nr
					ende += 1
					schlange[ende] = c + nx
				end
			end
			if ende > bestZahl then bestNr, bestZahl = nr, ende end
		end
	end
	local haupt: { boolean } = table.create(nx * nz, false)
	for c = 1, nx * nz do
		if marke[c] == bestNr and bestNr > 0 then haupt[c] = true end
	end
	return haupt
end

-- ---------- Rechnen in Portionen ----------
-- Auf dem Raketenfeld (53.000 Felder) dauern ein ganzes Abstandsfeld und das Hauptgebiet je rund 5 bis 12 Tausendstel. Fiel beides in denselben Takt, stockte
-- der Server (und beim Testen im Studio auch das Bild). Läuft ein Match, ruft Kampf.luau darum in jedem Takt K.takt: Mehr als K.JE_TAKT Felder rechnet
-- die Wegsuche dann nie auf einmal. Wer auf seinen Weg wartet (höchstens ein paar Takte), läuft solange weiter wie bisher.
K.JE_TAKT = 8000
local uebrig, taktZeit = 0, -1e9 -- Felder, die dieser Takt noch rechnen darf; wann der letzte Takt war
local offen: { any } = {} -- Abstandsfelder, auf die jemand wartet
local feldBis: (n: any, f: any, c: number?, hoechstens: number?) -> ()
local function getaktet(): boolean return os.clock() - taktZeit < 0.5 end
local function netzGeaendert(n: any)
	n.felder, n.zahl = {}, 0
	n.hauptAlt = n.haupt or n.hauptAlt
	n.haupt, n.hauptLauf = nil, nil
	table.clear(offen)
end
local function hauptgebiet(n: any): { boolean }
	if n.haupt then return n.haupt end
	if n.hauptAlt and getaktet() then return n.hauptAlt end -- das neue kommt in ein paar Takten; bis dahin gilt das alte
	n.haupt = hauptRechnen(n)
	n.hauptAlt, n.hauptLauf = nil, nil
	return n.haupt
end
function K.takt()
	if RkWege.an then return RkWege.takt() end
	taktZeit = os.clock()
	uebrig = K.JE_TAKT
	local n = K.netz
	if not n or ZmWege.an then return end
	while uebrig > 0 and #offen > 0 do -- zuerst die Wege: Darauf wartet jemand
		local f = table.remove(offen, 1) :: any -- erst herausnehmen: Ginge beim Rechnen etwas schief, hielte der Eintrag sonst alle anderen auf
		feldBis(n, f, f.bis, uebrig)
		if f.d[f.bis] < 0 and f.kopf <= f.ende then table.insert(offen, 1, f) end
	end
	if uebrig > 0 and not n.haupt and n.hauptAlt then
		local lauf = n.hauptLauf
		if not lauf then
			lauf = coroutine.create(function() return hauptRechnen(n, function(zahl: number)
				uebrig -= zahl
				K.gerechnet += zahl
				if uebrig <= 0 then coroutine.yield() end
			end) end)
			n.hauptLauf = lauf
		end
		local ok, haupt = coroutine.resume(lauf)
		if not ok then warn("[Blechduell] Hauptgebiet:", haupt) end
		if coroutine.status(lauf) == "dead" then
			n.hauptLauf, n.hauptAlt = nil, nil
			if ok then n.haupt = haupt end
		end
	end
end

-- Feld-Nummer zu einem Punkt (Kartenmitte = 0/0); liegt der Punkt in einem Hindernis, das nächste freie Feld im Umkreis
local function feldNr(n: any, pos: Vector3): number?
	local ix = math.clamp(math.floor((pos.X + n.w / 2) / ZELLE), 0, n.nx - 1)
	local iz = math.clamp(math.floor((pos.Z + n.h / 2) / ZELLE), 0, n.nz - 1)
	if not n.zu[iz * n.nx + ix + 1] then return iz * n.nx + ix + 1 end
	for r = 1, 6 do
		local best, bd = nil, 1e9
		for dz = -r, r do
			for dx = -r, r do
				if math.max(math.abs(dx), math.abs(dz)) == r then
					local x, z = ix + dx, iz + dz
					if x >= 0 and z >= 0 and x < n.nx and z < n.nz and not n.zu[z * n.nx + x + 1] then
						local d = dx * dx + dz * dz
						if d < bd then best, bd = z * n.nx + x + 1, d end
					end
				end
			end
		end
		if best then return best end
	end
	return nil
end

local function feldMitte(n: any, nr: number): Vector3
	local ix, iz = (nr - 1) % n.nx, math.floor((nr - 1) / n.nx)
	return Vector3.new((ix + 0.5) * ZELLE - n.w / 2, 0, (iz + 0.5) * ZELLE - n.h / 2)
end

-- Ist die gerade Linie zwischen zwei Punkten für einen Läufer frei? Genau gerechnet: Die Linie darf kein Hindernis (mit Rand) schneiden
-- und nicht aus der Karte führen. schrumpf: so viel weniger Rand (die Luft um den Roboter) – mit RAND - 1.35 zählt nur noch die Körperbreite.
-- Mit schrumpf über 0 (nur Roboter in normaler Größe) gilt außerdem: Steht der Läufer schon näher an einem Hindernis (die Figur darf bis 1,3 heran), zählt dort sein jetziger Abstand –
-- die Linie ist frei, solange sie ihm nicht noch näher kommt. Sonst galt sein eigener Standort als blockiert: Er bekam nur das Nachbarfeld als Ziel
-- (1 Stud), lief darüber hinaus und pendelte (Raketenfeld bei 31/-106, 0,01 Studs vor einer Mauer).
function K.geradeFrei(a: Vector3, b: Vector3, schrumpf: number?): boolean
	if ZmWege.an then return ZmWege.geradeFrei(a, b, schrumpf) end
	if RkWege.an then return RkWege.geradeFrei(a, b, schrumpf) end
	local n = K.netz
	if not n then return true end
	local s = schrumpf or 0
	local gx, gz = n.w / 2 - RAND + s, n.h / 2 - RAND + s
	if math.abs(b.X) > gx or math.abs(b.Z) > gz then return false end
	local ax, az = a.X, a.Z
	local dx, dz = b.X - ax, b.Z - az
	local kx, gx1, kz, gz1 = math.min(ax, b.X), math.max(ax, b.X), math.min(az, b.Z), math.max(az, b.Z)
	for _, h in n.hind :: { { number } } do
		if h[1] >= gx1 or h[2] <= kx or h[3] >= gz1 or h[4] <= kz then continue end -- weit weg: gleich weiter (seit den Hüllen gibt es viele Hindernisse)
		local t0, t1 = 0, 1
		local ok = true
		local h1, h2, h3, h4 = h[1] + s, h[2] - s, h[3] + s, h[4] - s
		if s > 0 and ax > h1 and ax < h2 and az > h3 and az < h4 then
			local rx1, rx2, rz1, rz2 = h[1] + RAND, h[2] - RAND, h[3] + RAND, h[4] - RAND
			local nah = math.max(rx1 - ax, ax - rx2, rz1 - az, az - rz2, 0) - 0.02
			if nah > 0 then h1, h2, h3, h4 = rx1 - nah, rx2 + nah, rz1 - nah, rz2 + nah end
		end
		if math.abs(dx) < 1e-9 then
			if ax <= h1 or ax >= h2 then ok = false end
		else
			local ta, tb = (h1 - ax) / dx, (h2 - ax) / dx
			if ta > tb then ta, tb = tb, ta end
			t0, t1 = math.max(t0, ta), math.min(t1, tb)
		end
		if ok then
			if math.abs(dz) < 1e-9 then
				if az <= h3 or az >= h4 then ok = false end
			else
				local ta, tb = (h3 - az) / dz, (h4 - az) / dz
				if ta > tb then ta, tb = tb, ta end
				t0, t1 = math.max(t0, ta), math.min(t1, tb)
			end
		end
		-- geschnitten, wenn ein echtes Stück der Linie im Hindernis liegt
		if ok and t1 - t0 > 1e-6 then return false end
	end
	return true
end

-- Ein Rechteck (Kartenmitte = 0/0) nachträglich sperren, z. B. für ein Bauwerk. Gibt die Liste zurück, mit der K.freigeben es wieder öffnet.
function K.sperren(x0: number, x1: number, z0: number, z1: number): any
	if RkWege.an then return RkWege.sperren(x0, x1, z0, z1) end
	local n = K.netz
	if not n then return nil end
	local zellen = {}
	local a0 = math.max(0, math.floor((x0 - RAND + n.w / 2) / ZELLE - 0.5) + 1)
	local a1 = math.min(n.nx - 1, math.ceil((x1 + RAND + n.w / 2) / ZELLE - 0.5) - 1)
	local b0 = math.max(0, math.floor((z0 - RAND + n.h / 2) / ZELLE - 0.5) + 1)
	local b1 = math.min(n.nz - 1, math.ceil((z1 + RAND + n.h / 2) / ZELLE - 0.5) - 1)
	for iz = b0, b1 do
		for ix = a0, a1 do
			local c = iz * n.nx + ix + 1
			if not n.zu[c] then
				n.zu[c] = true
				table.insert(zellen, c)
			end
		end
	end
	local h = { x0 - RAND, x1 + RAND, z0 - RAND, z1 + RAND }
	table.insert(n.hind, h)
	netzGeaendert(n)
	return { zellen = zellen, h = h, netz = n }
end

function K.freigeben(s: any)
	if RkWege.an then return RkWege.freigeben(s) end
	local n = K.netz
	if not s or not n or s.netz ~= n then return end
	for _, c in s.zellen do n.zu[c] = false end
	local i = table.find(n.hind, s.h)
	if i then table.remove(n.hind, i) end
	netzGeaendert(n)
end

-- Liegt der Punkt (Kartenmitte = 0/0) im Hauptgebiet der Karte – kommt ein Läufer von dort also überallhin?
-- Ein Punkt in einem Hindernis zählt wie das nächste freie Feld daneben.
-- y: nur auf der Karte mit mehreren Ebenen wichtig (Höhe am Boden oder darüber)
function K.erreichbar(x: number, z: number, y: number?): boolean
	if ZmWege.an then return ZmWege.erreichbar(Vector3.new(x, y or 0, z)) end
	if RkWege.an then return RkWege.erreichbar(Vector3.new(x, y or 0, z)) end
	local n = K.netz
	if not n then return true end
	local c = feldNr(n, Vector3.new(x, 0, z))
	if not c then return false end
	return hauptgebiet(n)[c] == true
end

-- Wo endet der Weg zu diesem Ziel? Die Mitte des Zielfelds; steckt das Ziel in einem Hindernis, die Mitte des nächsten freien Felds daneben.
function K.endpunkt(ziel: Vector3): Vector3?
	if ZmWege.an then return ZmWege.freierPlatz(ziel) end
	if RkWege.an then return RkWege.endpunkt(ziel) end
	local n = K.netz
	if not n then return nil end
	local c = feldNr(n, ziel)
	return if c then feldMitte(n, c) else nil
end

-- Vom Ziel aus weiterrechnen, bis Feld c erreicht ist (ohne c: die ganze Karte). Gerechnet wird Ring um Ring; ist c erreicht, stimmen auch alle Felder
-- davor. Meist ist der Läufer nah am Ziel – die ganze Karte in einem Zug durchzurechnen, gab auf dem Raketenfeld (53.000 Felder) jedes Mal einen Hänger.
-- hoechstens: so viele Felder in diesem Aufruf
function feldBis(n: any, f: any, c: number?, hoechstens: number?)
	local nx: number, nz: number, zu: { boolean } = n.nx, n.nz, n.zu
	local d: { number }, schlange: { number } = f.d, f.schlange
	local kopf: number, ende: number = f.kopf, f.ende
	local schluss = if hoechstens then kopf + hoechstens else math.huge
	while kopf <= ende and kopf < schluss and not (c and d[c] >= 0) do
		local h = schlange[kopf]
		kopf += 1
		local dc = d[h] + 1
		local ix = (h - 1) % nx
		if ix > 0 and d[h - 1] < 0 and not zu[h - 1] then
			d[h - 1] = dc
			ende += 1
			schlange[ende] = h - 1
		end
		if ix < nx - 1 and d[h + 1] < 0 and not zu[h + 1] then
			d[h + 1] = dc
			ende += 1
			schlange[ende] = h + 1
		end
		if h > nx and d[h - nx] < 0 and not zu[h - nx] then
			d[h - nx] = dc
			ende += 1
			schlange[ende] = h - nx
		end
		if h <= nx * (nz - 1) and d[h + nx] < 0 and not zu[h + nx] then
			d[h + nx] = dc
			ende += 1
			schlange[ende] = h + nx
		end
	end
	K.gerechnet += kopf - f.kopf
	uebrig -= kopf - f.kopf
	f.kopf, f.ende = kopf, ende
end
K.gerechnet = 0 -- so viele Felder insgesamt (für die Prüfung)

-- Abstandsfeld zu einem Ziel (in Feldern, von jedem erreichbaren Feld aus). Wird kurz aufgehoben. von: Nur so weit rechnen, wie es für einen Läufer dort
-- nötig ist (K.wegpunkt rechnet bei Bedarf weiter); ohne von die ganze Karte.
function K.feld(ziel: Vector3, von: Vector3?): any
	if ZmWege.an then return { ziel = ziel } end
	if RkWege.an then return RkWege.feld(ziel, von) end
	local n = K.netz
	if not n then return nil end
	local start = feldNr(n, ziel)
	if not start then return nil end
	local jetzt = os.clock()
	local alt = n.felder[start]
	-- Das Feld zu genau diesem Zielfeld stimmt, solange sich die Karte nicht ändert (K.sperren/K.freigeben leeren den Vorrat):
	-- 30 s behalten statt alle 4 s die ganze Karte neu durchzurechnen (auf dem Raketenfeld 53.000 Felder je Rechnung)
	if alt and jetzt - alt.zeit < 30 then
		if not von then feldBis(n, alt) end
		return alt
	end
	-- Hat sich das Ziel nur ein, zwei Felder weit bewegt, reicht das Feld vom Nachbarn noch ein Weilchen (spart die Neuberechnung bei jedem Schritt)
	local nxz = n.nx
	local sx = (start - 1) % nxz
	for dz = -2, 2 do
		for dx = -2, 2 do
			if sx + dx >= 0 and sx + dx < nxz then
				local nb = n.felder[start + dz * nxz + dx]
				if nb and jetzt - nb.zeit < 1.5 then
					if not von then feldBis(n, nb) end
					return nb
				end
			end
		end
	end
	local d: { number } = table.create(n.nx * n.nz, -1)
	local schlange: { number } = table.create(256, 0)
	d[start] = 0
	schlange[1] = start
	-- Höchstens 24 Felder aufheben (die ältesten fliegen raus)
	if n.zahl >= 24 then
		for k, f in n.felder do
			if jetzt - f.zeit >= 4 then
				n.felder[k] = nil
				n.zahl -= 1
			end
		end
		if n.zahl >= 24 then
			n.felder = {}
			n.zahl = 0
		end
	end
	local f: any = { d = d, zeit = jetzt, ziel = start, schlange = schlange, kopf = 1, ende = 1 }
	if not von then feldBis(n, f) end
	if n.felder[start] == nil then n.zahl += 1 end -- zählt nur, was wirklich neu dazukommt (das Aufräumen oben kann den alten Eintrag schon entfernt haben)
	n.felder[start] = f
	return f
end

-- Nächster Punkt auf dem Weg zum Ziel des Feldes: so weit voraus wie die gerade Linie frei ist.
-- Gibt nil zurück, wenn es keinen Weg gibt; gibt am Ziel den Zielpunkt zurück. Zweiter Wert: Weglänge in Studs.
-- geduldig (Bots im Match): Ist für diesen Takt genug gerechnet, kommt nil und −1 zurück – der Weg ist ein paar Takte später fertig.
function K.wegpunkt(f: any, von: Vector3, halb: number?, geduldig: boolean?): (Vector3?, number)
	if ZmWege.an then
		if not f or not f.ziel then return nil, 0 end
		return ZmWege.weg(von, f.ziel, halb)
	end
	if RkWege.an then return RkWege.wegpunkt(f, von, halb, geduldig) end
	local n = K.netz
	if not n or not f then return nil, 0 end
	local c = feldNr(n, von)
	if not c then return nil, 0 end
	if f.d[c] < 0 then
		local warten = geduldig and getaktet()
		feldBis(n, f, c, if warten then math.max(0, uebrig) else nil)
		if warten and f.d[c] < 0 and f.kopf <= f.ende then
			f.bis = c
			if not table.find(offen, f) then table.insert(offen, f) end
			return nil, -1
		end
	end
	if f.d[c] < 0 then return nil, 0 end
	local nx, nz, d = n.nx, n.nz, f.d
	local laenge = d[c] * ZELLE
	local best = if n.zu[math.clamp(math.floor((von.Z + n.h / 2) / ZELLE), 0, nz - 1) * nx + math.clamp(math.floor((von.X + n.w / 2) / ZELLE), 0, nx - 1) + 1] then feldMitte(n, c) else nil
	-- Steht der Läufer in einem gesperrten Feld (am Rand eines Hindernisses – dort darf er stehen, gesperrt ist mit Luft), schaut er vom freien
	-- Feld daneben aus weiter: Von seinem eigenen Ort aus schneidet jede Linie den Rand, in dem er steht. Er bekam nur die Mitte des freien Felds
	-- als Ziel, lief bei jedem Denkschritt (2 Studs) darüber hinaus ins gesperrte Feld gegenüber und pendelte für immer (Raketenfeld bei 176/42).
	-- Ein Punkt weiter vorn gilt aber nur, wenn auch die Linie von seinem eigenen Ort aus mit Körperbreite frei ist – sonst lief er
	-- an Mauerecken entlang (ohne diese Bedingung 1.200 Anstöße statt 2 an der Werkbank).
	local blick = if best and Vector3.new(best.X - von.X, 0, best.Z - von.Z).Magnitude < 2.5 then best else nil
	-- Körperbreite: halb = halbe Breite des Läufers (Roboter 1,3; Zombie-Koloss 1,95). Ab 1,6 gilt der volle Rand wie zuvor.
	local koerper = RAND - math.clamp(halb or 1.3, 1.35, RAND)
	for _ = 1, 28 do
		local dc = d[c]
		if dc == 0 then break end
		local ix = (c - 1) % nx
		local nxt = c
		if ix > 0 and d[c - 1] >= 0 and d[c - 1] < dc then nxt = c - 1
		elseif ix < nx - 1 and d[c + 1] >= 0 and d[c + 1] < dc then nxt = c + 1
		elseif c > nx and d[c - nx] >= 0 and d[c - nx] < dc then nxt = c - nx
		elseif c <= nx * (nz - 1) and d[c + nx] >= 0 and d[c + nx] < dc then nxt = c + nx end
		if nxt == c then break end
		c = nxt
		local m = feldMitte(n, c)
		local frei = if blick then K.geradeFrei(blick, m) and K.geradeFrei(von, m, koerper) else K.geradeFrei(von, m)
		if best == nil or frei then best = m else break end
	end
	return best or feldMitte(n, c), laenge
end

-- Karte Nr. nr (1 … #D.KARTEN) aufbauen
-- Licht und Luft einer Kartenwelt einstellen, ohne eine Karte zu bauen (die Lobby borgt sich „roof“)
-- art: anderer Eintrag aus STIMMUNG als der Welt eigene (die Lobby nimmt Himmel und Farben der Dachgärten mit eigener Luft)
function K.stimmungSetzen(welt: string, art: string?)
	local th = D.WELTEN[welt]
	if th then licht(th, art or welt) end
end

-- sanft (Klassik, zwischen zwei Runden): Boden, Mauern und Wände stehen sofort, die Zierde (der größte Teil der Karte)
-- kommt danach in Häppchen ins Spiel – so müssen die Geräte der Spieler nicht alles in einem Augenblick laden.
-- Die Zombie-Karte „Sperrwerk“ (mehrere Ebenen) baut ZmBau.luau; hier kommen nur Licht und die Übergabe an die Spieler dazu
local function bauenEbenen(m: any, sanft: boolean?)
	local th = D.WELTEN[m.th] or D.WELTEN.hall
	local ord = Instance.new("Model")
	ord.Name = "Karte"
	ord:SetAttribute("Welt", m.th)
	ord:SetAttribute("Nacht", th.night == true)
	ord:SetAttribute("Breite", m.w)
	ord:SetAttribute("Tiefe", m.h)
	ord:SetAttribute("Ebenen", true) -- mehrere Stockwerke: Was die Rechner der Spieler sonst an Wände und Böden hängen, bleibt hier weg
	local deko = Instance.new("Model")
	deko.Name = "Zierde"
	deko.Parent = ord
	ZmBau.bauen(ord)
	if KB.fuer(m.n) then ord:SetAttribute("Bild", m.n) end
	local rest = deko:GetChildren()
	deko:SetAttribute("Zahl", #rest)
	local alle = ord:GetDescendants()
	local steht = imVorbau() and hinstellen(ord, deko)
	if sanft and not steht then
		local l = Instance.new("Model")
		for _, t in rest do t.Parent = l end
		task.spawn(function()
			local i = 1
			while i <= #rest do
				task.wait()
				if K.ordner ~= ord then break end -- Karte inzwischen schon wieder abgebaut
				for j = i, math.min(i + HAPPEN - 1, #rest) do rest[j].Parent = deko end
				i += HAPPEN
			end
			l:Destroy()
		end)
	end
	licht(th, m.th)
	if not steht then ord.Parent = workspace end
	K.ordner, K.aktuell, K.netz = ord, m, nil
	table.clear(offen)
	SG.karte(ord, if m.zm then "zm" elseif m.rk then "rk" else "karte", alle, function() return SP.liste("karte") end)
	SP.karte(K, ord, m, alle, sanft)
	return m
end

-- Das Raketenfeld (Plan: shared/RkFeld.luau) baut RkBau.luau. Von hier kommen Außenmauer, Licht, Staub in der Luft, die Körper um Zierde (Huelle.luau) und die Übergabe
local function bauenFeld(m: any, sanft: boolean?)
	local th = D.WELTEN[m.th]
	local W, H = m.w, m.h
	local ord = Instance.new("Model")
	ord.Name = "Karte"
	ord:SetAttribute("Welt", m.th)
	ord:SetAttribute("Nacht", th.night == true)
	ord:SetAttribute("Breite", W)
	ord:SetAttribute("Tiefe", H)
	ord:SetAttribute("Ebenen", true) -- Gräben und Tunnel: Was die Rechner der Spieler sonst an Wände und Böden hängen, bleibt hier weg
	ord:SetAttribute("Feld", true) -- … die Landschaft hinter der Mauer (client/Ferne.luau) kommt trotzdem
	local deko = Instance.new("Model")
	deko.Name = "Zierde"
	deko.Parent = ord
	local akz = Bau.farbe(th.fc[3])
	WD.beginn(deko, m.th, false, akz, true)
	Ra.beginn(m, m.th, false, ord, deko, Ku.zufallFuer(m.n, 7000), {}, 0) -- (keine Räume hinter Fenstern; vergisst nur die der Karte davor)
	RkBau.bauen(ord, RkRaum.einrichten) -- (nur das Feste; die Zierde baut jeder Rechner selbst: client/RkZier.luau)
	local mauer = Color3.fromRGB(186, 174, 152)
	for i, r in { { 0, -H / 2 - 1.5, W + 6, 3 }, { 0, H / 2 + 1.5, W + 6, 3 }, { -W / 2 - 1.5, 0, 3, H }, { W / 2 + 1.5, 0, 3, H } } do
		block(ord, "Mauer", Vector3.new(r[3], 14, r[4]), Vector3.new(r[1], 7, r[2]), mauer, Enum.Material.Concrete)
		local sp = block(workspace:FindFirstChild("Effekte") or ord, "Sperre", Vector3.new(r[3], 60, r[4]), Vector3.new(r[1], 44, r[2]), mauer, Enum.Material.SmoothPlastic)
		sp.Transparency = 1
		sp.CanTouch, sp.CastShadow = false, false
		table.insert(sperren, sp)
		zier(deko, "Mauerkrone", Vector3.new(r[3] + 0.8, 0.8, r[4] + 0.8), Vector3.new(r[1], 14.4, r[2]), Color3.fromRGB(62, 64, 68), Enum.Material.Metal)
		-- Pfeiler alle 39 Studs, dazwischen ein Band aus Blech; an den Seiten der Teams in ihrer Farbe
		local quer = r[3] > r[4]
		local lang = if quer then W else H
		local s = if r[1] + r[2] < 0 then 1 else -1
		local n = math.floor(lang / 39)
		for j = 0, n do
			local a = (j / n - 0.5) * (lang - 2)
			zier(deko, "Mauerpfeiler", if quer then Vector3.new(2, 14, 0.6) else Vector3.new(0.6, 14, 2), Vector3.new(if quer then a else r[1] + s * 1.7, 7, if quer then r[2] + s * 1.7 else a), Color3.fromRGB(116, 110, 100), Enum.Material.Concrete)
		end
		for _, hoch in { 1, 10.6 } do
			zier(deko, "Mauerband", if quer then Vector3.new(W, if hoch < 5 then 2 else 0.7, 0.3) else Vector3.new(0.3, if hoch < 5 then 2 else 0.7, H), Vector3.new(if quer then 0 else r[1] + s * 1.6, hoch, if quer then r[2] + s * 1.6 else 0),
				if hoch < 5 then Color3.fromRGB(98, 88, 74) elseif i >= 3 then WD.TEAM[i - 2] else Color3.fromRGB(134, 78, 52), if hoch < 5 then Enum.Material.Concrete else Enum.Material.CorrodedMetal)
		end
	end
	Ho.bauen(deko, m.th, W, H, Ku.zufallFuer(m.n, 9300), true, function() return true end)
	-- Alles Sichtbare bekommt eine Hitbox (nur unter freiem Himmel; in Gräben und im Tunnel ist nichts Loses dicker als 0,6)
	m.formen = HU.bauen(ord, ord, { x = 0, z = 0, w = W, h = H, name = m.n, fort = KB.fort(KB.fuer(m.n)) })
	m.huellen = HU.grundriss(m.formen)
	local sm = STIMMUNG[m.th]
	local luft = zier(deko, "Luft", Vector3.new(400, 1, 400), Vector3.new(0, 34, 0), Color3.new(), Enum.Material.SmoothPlastic)
	luft.Transparency = 1
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Treiben"
	pe.Color = ColorSequence.new(Bau.farbe(sm.luft[1]))
	pe.LightEmission = 0.2
	pe.Size = NumberSequence.new(sm.luft[4] :: number)
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.25), NumberSequenceKeypoint.new(0.85, 0.25), NumberSequenceKeypoint.new(1, 1) })
	pe.Rate = 66
	pe.Lifetime = NumberRange.new(6, 10)
	pe.Speed = NumberRange.new(sm.luft[3] * 0.6, sm.luft[3] * 1.2 + 0.2)
	pe.EmissionDirection = Enum.NormalId.Bottom
	pe.SpreadAngle = Vector2.new(25, 25)
	pe.Parent = luft
	local bild = KB.fuer(m.n) -- neues Aussehen (shared/BildFeld.luau): erst ganz am Ende, wie auf den anderen Karten
	if bild then
		KB.anstreichen(ord, bild)
		ord:SetAttribute("Bild", m.n)
	end
	local rest = deko:GetChildren()
	deko:SetAttribute("Zahl", #rest)
	local alle = ord:GetDescendants()
	local steht = imVorbau() and hinstellen(ord, deko)
	if sanft and not steht then
		local l = Instance.new("Model")
		for _, t in rest do t.Parent = l end
		task.spawn(function()
			local i = 1
			while i <= #rest do
				task.wait()
				if K.ordner ~= ord then break end
				for j = i, math.min(i + HAPPEN - 1, #rest) do rest[j].Parent = deko end
				i += HAPPEN
			end
			l:Destroy()
		end)
	end
	RkWege.beginn(m.parts, RkBau.fest, m.formen, m.huellen)
	licht(th, m.th, true)
	if not steht then ord.Parent = workspace end
	K.ordner, K.aktuell, K.netz = ord, m, RkWege.netz
	table.clear(offen)
	SG.karte(ord, if m.zm then "zm" elseif m.rk then "rk" else "karte", alle, function() return SP.liste("karte") end)
	SP.karte(K, ord, m, alle, sanft)
	return m
end

function K.bauen(nr: number, karte: any?, sanft: boolean?)
	local v = vorab
	if v and v.nr == nr and v.karte == karte then
		-- schon da, oder das letzte Stück jetzt gleich
		v.los = true
		local fehler: string? = nil
		repeat
			local fertig
			fertig, fehler = Takt.weiter(math.huge)
		until fertig
		if not fehler then
			vorab = nil
			return v.m
		end
		warn("[Blechduell] Vorausbauen:", fehler)
	end
	return rohbau(nr, karte, sanft)
end
rohbau = function(nr: number, karte: any?, sanft: boolean?): any
	if not imVorbau() then
		K.verwerfen()
		misslungen = ""
	end
	raeumen()
	local m = karte or D.KARTEN[nr] or D.KARTEN[1]
	if m.zm then return bauenEbenen(m, sanft) end
	if m.feld then return bauenFeld(m, sanft) end
	-- Karten aus der Liste werden größer (Raketenfeld nicht – es hat sein eigenes Maß)
	if not karte then m = Ku.vergroessern(m, if m.big then Ku.FAKTOR_GROSS else Ku.FAKTOR_NORMAL) end
	local th = D.WELTEN[m.th] or D.WELTEN.hall
	local st = STOFF[m.th] or STOFF.hall
	local ord = Instance.new("Model")
	ord.Name = "Karte"
	local W, H = m.w, m.h
	-- daraus baut sich jeder Rechner die Landschaft hinter den Mauern (client/Ferne.luau)
	ord:SetAttribute("Welt", m.th)
	ord:SetAttribute("Nacht", th.night == true)
	ord:SetAttribute("Breite", W)
	ord:SetAttribute("Tiefe", H)
	local fc, wc = th.fc, th.wc

	-- Nachts verschluckt eine dunkle Farbe jedes Licht (in Studio gesehen: schwarzer Boden) – Boden und Mauer bekommen eine Mindesthelligkeit
	local function nachtfarbe(f: Color3, mindest: number): Color3
		if not th.night then return f end
		local h, s, v = f:ToHSV()
		return if v >= mindest then f else Color3.fromHSV(h, s * 0.4, mindest)
	end
	-- (die Neonstadt darf dunkel bleiben: Dort liegt der Schein der Leuchtstreifen auf dem nassen Boden, siehe client/Bodenlicht.luau)
	local neon = m.th == "neon"
	local bodenfarbe = nachtfarbe(WD.bodenfarbe(m.th, Bau.farbe(fc[1])), if neon then 0 else 0.5)
	block(ord, "Boden", Vector3.new(W + 60, 4, H + 60), Vector3.new(0, -2, 0), bodenfarbe, st[1]).Reflectance = if neon then WD.NASS else 0
	-- Leuchtstreifen am Rand und in der Mitte (Akzentfarbe der Welt)
	local akz = Bau.farbe(fc[3])
	for _, z in { -H / 2 + 0.5, 0, H / 2 - 0.5 } do
		local s = block(ord, "Streifen", Vector3.new(W, 0.1, 0.5), Vector3.new(0, 0.03, z), akz, Enum.Material.Neon)
		s.CanCollide = false
		s.CanQuery = false
		Ku.hof(ord, s, 0.5, 0.85)
	end
	-- Bodenfugen (höchstens 24 je Richtung)
	local deko = Instance.new("Model")
	deko.Name = "Zierde"
	deko.Parent = ord
	WD.beginn(deko, m.th, th.night == true, akz, m.rk == true)
	Ra.beginn(m, m.th, th.night == true, ord, deko, Ku.zufallFuer(m.n, 7000 + (if m.wurf then m.wurf[1] else 0)), Ho.tribuenen(W, m.rk)) -- Räume hinter Fenstern (Raum.luau)
	local fuge = bodenfarbe:Lerp(Color3.new(0, 0, 0), 0.35)
	local abst = math.max(20, math.ceil(math.max(W, H) / 24))
	-- Fugen nur dort, wo der Boden aus Platten besteht (nicht auf Gras, Sand, Eis und Fels)
	if FUGEN[m.th] then
		for x = -W / 2 + abst, W / 2 - 1, abst do zier(deko, "Fuge", Vector3.new(0.25, 0.06, H), Vector3.new(x, 0.02, 0), fuge, Enum.Material.SmoothPlastic) end
		for z = -H / 2 + abst, H / 2 - 1, abst do zier(deko, "Fuge", Vector3.new(W, 0.06, 0.25), Vector3.new(0, 0.02, z), fuge, Enum.Material.SmoothPlastic) end
	end
	-- Außenmauer und unsichtbare Sperre darüber (niemand springt hinaus)
	local mauer = nachtfarbe(WD.wandfarbe(Bau.farbe(wc[1])):Lerp(Color3.new(0, 0, 0), 0.25), 0.48)
	for i, r in { { 0, -H / 2 - 1.5, W + 6, 3 }, { 0, H / 2 + 1.5, W + 6, 3 }, { -W / 2 - 1.5, 0, 3, H }, { W / 2 + 1.5, 0, 3, H } } do
		Ra.mauer(i, block(ord, "Mauer", Vector3.new(r[3], 14, r[4]), Vector3.new(r[1], 7, r[2]), mauer, st[2]))
		local sp = block(workspace:FindFirstChild("Effekte") or ord, "Sperre", Vector3.new(r[3], 60, r[4]), Vector3.new(r[1], 44, r[2]), mauer, Enum.Material.SmoothPlastic)
		sp.Transparency = 1
		sp.CanTouch, sp.CastShadow = false, false
		table.insert(sperren, sp)
		-- Mauerkrone, Leuchtband und Sockel (ragen nur nach außen und oben, nie ins Spielfeld)
		zier(deko, "Mauerkrone", Vector3.new(r[3] + 0.6, 0.8, r[4] + 0.6), Vector3.new(r[1], 14.4, r[2]), mauer:Lerp(Color3.new(0, 0, 0), 0.3), st[2])
		local ml = zier(deko, "Mauerlicht", Vector3.new(r[3] + 0.1, 0.3, r[4] + 0.1), Vector3.new(r[1], 11, r[2]), if r[3] == 3 then WD.TEAM[if r[1] < 0 then 1 else 2] else akz, Enum.Material.Neon)
		Ku.hof(deko, ml, 0.5, 0.8)
	end
	-- Pfeiler in den vier Ecken mit Leuchtkopf
	for _, e in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local x, z = e[1] * (W / 2 + 2), e[2] * (H / 2 + 2)
		local seite = WD.TEAM[if e[1] < 0 then 1 else 2] -- linke Ecken leuchten rot, rechte blau
		zier(deko, "Pfeiler", Vector3.new(4, 18, 4), Vector3.new(x, 9, z), mauer:Lerp(Color3.new(0, 0, 0), 0.2), st[2])
		local kopf = zier(deko, "Pfeilerlicht", Vector3.new(2.4, 1.2, 2.4), Vector3.new(x, 18.6, z), seite, Enum.Material.Neon)
		Ku.hof(deko, kopf, 1.6, 0.8)
		Ku.hof(deko, kopf, 4, 0.93)
		local pl = Instance.new("PointLight")
		pl.Color = seite
		pl.Range = 40
		pl.Brightness = if th.night then 1.4 else 0.4
		pl.Shadows = false
		pl.Parent = kopf
	end
	schmuckZahl, schmuckMax = 0, if m.rk then 780 elseif m.big then 1150 else 900
	HU.gassen(m)
	WD.hallen = 0
	for _, p in m.parts do
		if p[7] == "hallendach" then WD.hallen += 1 end
	end
	for i, p in m.parts do
		local h0, h1 = p[5], p[6]
		local hoch = h1 - h0
		if hoch > 0.05 and p[3] > 0.05 and p[4] > 0.05 and p[7] then
			Ku.form(ord, p, W, H, Ku.zufallFuer(m.n, i))
		elseif hoch > 0.05 and p[3] > 0.05 and p[4] > 0.05 then
			local kiste = h1 <= 4.8 and h0 == 0
			local turm = h1 >= 14
			local farbe = nachtfarbe(if turm then WD.wandfarbe(Bau.farbe(wc[1])):Lerp(Color3.new(0, 0, 0), 0.15) else WD.wandfarbe(Bau.farbe(wc[(i % 2) + 1])), 0.42)
			local b = block(ord, if kiste then "Kiste" else "Wand", Vector3.new(p[3], hoch, p[4]),
				Vector3.new(p[1] + p[3] / 2 - W / 2, (h0 + h1) / 2, p[2] + p[4] / 2 - H / 2), WD.wandton(p[1] + p[3] / 2 - W / 2, p[2] + p[4] / 2 - H / 2, farbe), if kiste then st[3] else st[2])
			if not kiste and h0 == 0 and hoch > 6 then
				-- Deckplatte: schmale Mauern leuchten nachts ganz, alle anderen tragen eine dunklere Platte aus dem Stoff der Wand – große Leuchtflächen blenden
				local breit = not th.night or (p[3] > 3 and p[4] > 3)
				local k = block(ord, "Kante", Vector3.new(p[3] + 0.1, 0.25, p[4] + 0.1), b.Position + Vector3.new(0, hoch / 2 + 0.12, 0),
					if breit then farbe:Lerp(Color3.new(0, 0, 0), 0.35) else akz, if breit then st[2] else Enum.Material.Neon)
				k.CanCollide = false
				k.CanQuery = false
				if not breit then Ku.hof(deko, k, 0.35, 0.9) end
			end
			if not kiste and h0 == 0 and hoch > 3 then
				wandSchmuck(p, farbe, st[2], W, H, Ku.zufallFuer(m.n, i))
				Ra.koerper(p, b)
			end
			if kiste then
				WD.deckung("kiste", b.Position.X, b.Position.Z, p[3], hoch, p[4], b, Ku.zufallFuer(m.n, i))
			elseif turm and h0 == 0 then
				local l = zier(deko, "Turmlicht", Vector3.new(math.min(2, p[3]), 0.5, math.min(2, p[4])), b.Position + Vector3.new(0, hoch / 2 + 0.25, 0), akz, Enum.Material.Neon)
				Ku.hof(deko, l, 1.2, 0.8)
				Ku.hof(deko, l, 3, 0.93)
				local pl = Instance.new("PointLight")
				pl.Color = akz
				pl.Range = 30
				pl.Brightness = 0.8
				pl.Shadows = false
				pl.Parent = l
			end
		end
	end
	Ku.zierde(deko, ord, m, th, m.th, akz, bodenfarbe)
	DT.bauen(deko, m, m.th, th.night == true, akz, Ku.zufallFuer(m.n, 9001 + (if m.wurf then m.wurf[2] else 0)), WD.TEAM)
	Ra.freiraeumen(deko)
	local bild = if m.rk then nil else KB.fuer(m.n)
	local innen = IN.bauen(ord, deko, m, th.night == true, bild) -- begehbare Häuser: nach den Wandbildern, damit dort keine hängen, und vor den Hüllen
	-- Alles Sichtbare bekommt eine Hitbox. Die Hüllen stehen direkt in der Karte, also auch beim sanften Umbau sofort
	m.formen = HU.bauen(ord, ord, { x = 0, z = 0, w = W, h = H, name = m.n, fort = KB.fort(bild) })
	m.huellen = HU.grundriss(m.formen)
	-- Lampen, damit Nachtkarten spielbar hell sind
	-- Nur bei Nacht nötig (am Tag reicht das Sonnenlicht) und weit gesetzt: jede Lampe kostet Rechenzeit auf jedem Teil in ihrer Reichweite
	local nx, nz = math.max(2, math.floor(W / 80)), math.max(2, math.floor(H / 80))
	if not th.night then nx = 0 end
	for ix = 1, nx do
		for iz = 1, nz do
			local a = Instance.new("Attachment")
			a.Position = Vector3.new((ix - 0.5) / nx * W - W / 2, 20, (iz - 0.5) / nz * H - H / 2)
			a.Parent = ord:FindFirstChild("Boden")
			local l = Instance.new("PointLight")
			l.Range = 60
			l.Brightness = 1.5
			l.Color = Bau.farbe(th.sun[1])
			l.Shadows = false
			l.Parent = a
		end
	end
	-- Was durch die Luft treibt (Schnee, Funken, Blüten, Staub): ein unsichtbares Dach über der Karte streut es
	local sm = STIMMUNG[m.th] or STIMMUNG.hall
	local luft = zier(deko, "Luft", Vector3.new(math.min(W, 400), 1, math.min(H, 400)), Vector3.new(0, if sm.luft[3] < 0 then 1 else 34, 0), Color3.new(), Enum.Material.SmoothPlastic)
	luft.Transparency = 1
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Treiben"
	pe.Color = ColorSequence.new(Bau.farbe(sm.luft[1]))
	pe.LightEmission = if sm.luft[3] < 0 or th.night then 0.8 else 0.2
	pe.Size = NumberSequence.new(sm.luft[4] :: number)
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.25), NumberSequenceKeypoint.new(0.85, 0.25), NumberSequenceKeypoint.new(1, 1) })
	pe.Rate = math.min(120, sm.luft[2] * math.clamp(W * H / 6000, 0.5, 3))
	pe.Lifetime = NumberRange.new(6, 10)
	pe.Speed = NumberRange.new(math.abs(sm.luft[3]) * 0.6, math.abs(sm.luft[3]) * 1.2 + 0.2)
	pe.EmissionDirection = if sm.luft[3] < 0 then Enum.NormalId.Top else Enum.NormalId.Bottom
	pe.SpreadAngle = Vector2.new(25, 25)
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-40, 40)
	pe.Parent = luft
	if th.night and sm.glut then horizont(deko, sm.glut) end
	-- Karten mit neuem Aussehen (shared/Kartenbild.luau): erst ganz am Ende anstreichen, damit Zufall, Körper und Plätze für Wandbilder dieselben bleiben
	innen.raus() -- die begehbaren Häuser haben ihre eigenen Farben
	if bild then
		KB.anstreichen(ord, bild)
		ord:SetAttribute("Bild", m.n)
	end
	innen.rein()
	if m.wurf then ord:SetAttribute("Wurf", m.wurf[4]) end -- für den Wandschmuck (client/Mauerwerk.luau)
	deko:SetAttribute("Zahl", #deko:GetChildren()) -- so viele kommen: Daran merken die Rechner der Spieler, ob bei der Übertragung noch etwas fehlt
	local alle = ord:GetDescendants()
	netzBauen(m)
	local vorbau = imVorbau()
	local lager: Model? = nil
	-- Die Zierde kommt nach, wenn schon gespielt wird: ohne Vorausbau und zwischen zwei Runden Klassik (dort soll niemand auf die letzte Blume warten)
	if sanft and (not vorbau or vorab and vorab.runde) then
		local l = Instance.new("Model")
		for _, t in deko:GetChildren() do t.Parent = l end
		lager = l
	end
	local steht = vorbau and hinstellen(ord, deko)
	licht(th, m.th)
	if not steht then ord.Parent = workspace end
	K.ordner = ord
	K.aktuell = m
	table.clear(offen) -- Wege, auf die am Ende der alten Karte noch jemand wartete, passen nicht zum neuen Netz
	if lager then
		local l = lager
		task.spawn(function()
			local rest = l:GetChildren()
			local i = 1
			while i <= #rest do
				task.wait()
				-- Karte inzwischen schon wieder abgebaut: Rest wegwerfen
				if K.ordner ~= ord then break end
				for j = i, math.min(i + HAPPEN - 1, #rest) do rest[j].Parent = deko end
				i += HAPPEN
			end
			l:Destroy()
		end)
	end
	SG.karte(ord, if m.zm then "zm" elseif m.rk then "rk" else "karte", alle, function() return SP.liste("karte") end)
	SP.karte(K, ord, m, alle, sanft)
	return m
end

-- Liegt der Punkt (Kartenmitte = 0/0) frei? rand = Abstand zu Wänden in Studs
function K.frei(x: number, z: number, rand: number, y: number?): boolean
	local m = K.aktuell
	if not m then return false end
	if ZmWege.an then return ZmWege.freiHier(Vector3.new(x, y or 0, z)) end
	if RkWege.an then return RkWege.frei(x, z, rand, y) end
	local px, pz = x + m.w / 2, z + m.h / 2
	if px < rand or pz < rand or px > m.w - rand or pz > m.h - rand then return false end
	for _, p in m.parts do
		if p[5] < 6 and px > p[1] - rand and px < p[1] + p[3] + rand and pz > p[2] - rand and pz < p[2] + p[4] + rand then return false end
	end
	for _, r in m.huellen or {} do
		if x > r[1] - rand and x < r[2] + rand and z > r[3] - rand and z < r[4] + rand then return false end
	end
	-- nur, wo man auch wieder wegkommt (kein abgeschlossenes Haus)
	return K.erreichbar(x, z)
end

-- Liegt dieser Punkt mitten in einem festen Teil der Karte oder jenseits der Außenmauer? Gerechnet aus dem Kartenplan (nicht aus den
-- Roblox-Teilen: deren Kästen ragen bei Türmen und Fässern über die Rundung hinaus). Eine ehrliche Figur kommt nie dorthin – ihre Mitte
-- bleibt mindestens eine halbe Körperbreite vor jeder Wand. Für den Schummel-Schutz (Kampf.luau).
function K.imMauerwerk(pos: Vector3): boolean
	local m = K.aktuell
	if not m then return false end
	if ZmWege.an then return ZmWege.imFesten(pos) and not SG.frei(pos) end
	if RkWege.an then return RkWege.imFesten(pos) and not SG.frei(pos) end
	local px, pz = pos.X + m.w / 2, pos.Z + m.h / 2
	-- (pos.Y < 0.5: Die Mitte steckt im oder unter dem Boden – ehrlich liegt sie nie unter 1,1. Dort stehen keine Mauern im Weg, so ging es unter jeder hindurch bis zum Gegner)
	if pos.Y < 0.5 or px < -0.5 or pz < -0.5 or px > m.w + 0.5 or pz > m.h + 0.5 then return true end
	for _, p in m.parts do
		if pos.Y > p[5] + 0.3 and pos.Y < p[6] - 0.3 then
			if p[7] == "rund" or p[7] == "fass" then
				local r = math.min(p[3], p[4]) / 2 - 0.3
				if r > 0 and (px - p[1] - p[3] / 2) ^ 2 + (pz - p[2] - p[4] / 2) ^ 2 < r * r then return not SG.frei(pos) end
			elseif px > p[1] + 0.5 and px < p[1] + p[3] - 0.5 and pz > p[2] + 0.5 and pz < p[2] + p[4] - 0.5 then
				return not SG.frei(pos) -- dort kann ein Loch sein
			end
		end
	end
	return HU.darin(m.formen or {}, pos) and not SG.frei(pos)
end

-- Startpunkt: frei und möglichst weit weg von den Punkten in „meiden“. seite: 0 links, 1 rechts, nil überall
function K.startpunkt(seite: number?, meiden: { Vector3 }?): Vector3
	local m = K.aktuell
	if not m then return Vector3.new(0, 4, 0) end
	if ZmWege.an then return ZmWege.start(meiden) end
	local best, wert = nil, -1
	for _ = 1, 40 do
		local fx = if seite == 0 then math.random() * 0.26 + 0.03 elseif seite == 1 then 0.71 + math.random() * 0.26 else 0.04 + math.random() * 0.92
		local x, z = fx * m.w - m.w / 2, (0.05 + math.random() * 0.9) * m.h - m.h / 2
		if K.frei(x, z, 3) then
			local d = 1e9
			for _, v in meiden or {} do
				d = math.min(d, (Vector3.new(x, 0, z) - Vector3.new(v.X, 0, v.Z)).Magnitude)
			end
			d = math.min(d, 90)
			if d > wert then
				best, wert = Vector3.new(x, 3.2, z), d
			end
			if d >= 90 then break end -- besser geht es nicht
		end
	end
	return best or Vector3.new(0, 3.2, 0)
end

-- Punkt am Kartenrand (Zombies kommen von außen). meiden: Stellen, von denen er mindestens `min` Studs weg sein soll – bis zu acht freie Punkte werden gewürfelt,
-- der erste passende gilt, sonst der am besten passende. max: lieber auch nicht weiter weg als das (am Anfang, damit man nicht lange auf sie wartet)
function K.randpunkt(meiden: { Vector3 }?, min: number?, max: number?): Vector3
	local m = K.aktuell
	if not m then return Vector3.new(0, 4, 0) end
	if ZmWege.an then
		local p = ZmWege.einstieg(meiden or {}, min or 0, max or 90)
		return if p then p + Vector3.new(0, 3.4, 0) else ZmWege.start(meiden)
	end
	local best: Vector3?, wert, frei = nil, math.huge, 0
	for _ = 1, 40 do
		local t = math.random()
		local s = math.random(1, 4)
		local x = if s == 1 then 3 elseif s == 2 then m.w - 3 else t * (m.w - 6) + 3
		local z = if s == 3 then 3 elseif s == 4 then m.h - 3 else t * (m.h - 6) + 3
		if not K.frei(x - m.w / 2, z - m.h / 2, 2.5) then continue end
		local p = Vector3.new(x - m.w / 2, 3.4, z - m.h / 2)
		if not meiden or #meiden == 0 then return p end
		local d = math.huge
		for _, v in meiden do d = math.min(d, Vector3.new(p.X - v.X, 0, p.Z - v.Z).Magnitude) end
		-- zu nah wiegt schwerer als zu weit
		local w = math.max(0, (min or 0) - d) * 1000 + math.max(0, d - (max or math.huge))
		if w <= 0 then return p end
		if w < wert then best, wert = p, w end
		frei += 1
		if frei >= 8 then break end
	end
	return best or K.startpunkt(nil, meiden)
end

return K
