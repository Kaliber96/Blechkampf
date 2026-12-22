--!strict
-- 3D-Bilder im Menü: die drehbare Bühne (eigener Roboter, Waffe) und kleine Bilder für Kacheln (Waffen, Skins, Hüte, Kisten).
-- Leistung: Kachelbilder entstehen erst, wenn die Kachel zu sehen ist, höchstens zwei je Bild; was aus dem Blick rollt, geht in einen
-- kleinen Vorrat und wird beim nächsten Mal wieder benutzt. Beim Schließen des Menüs wird alles abgeräumt.
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local D: any = require(RS.Shared.Daten)
local F = require(RS.Shared.Fortschritt)
local Bau = require(RS.Shared.Bau)
local SkinBild = require(RS.Shared.SkinBild)
local Lack = require(RS.Shared.Lack)
local HutBau = require(RS.Shared.HutBau)
local Leistung = require(script.Parent.Leistung)
local W = require(script.Parent.Werk)
local neu = W.neu

local B = {}
local CYAN = Color3.fromRGB(61, 252, 255)
local DUNKEL = Color3.fromRGB(38, 42, 54)
local STAHL = Color3.fromRGB(120, 128, 145)

local function skinFarben(i: number): (Color3, Color3?)
	local s = D.SKINS[i + 1]
	if s and i > 0 and s.c1 then return Bau.farbe(s.c1), Bau.farbe(s.arm or s.c2) end
	return Bau.farbe(D.FARBEN[1]), nil
end

local function viewport(eltern: Instance?, z: number): (any, Camera)
	local vp = neu("ViewportFrame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = Color3.fromRGB(190, 194, 208), LightColor = Color3.fromRGB(255, 250, 240),
		LightDirection = Vector3.new(-0.5, -1, -0.7), ZIndex = z }, eltern)
	local kam = Instance.new("Camera")
	kam.FieldOfView = 26
	kam.Parent = vp
	vp.CurrentCamera = kam
	return vp, kam
end
B.viewport = viewport

local function zierteil(m: Instance, name: string, size: Vector3, ort: CFrame, farbe: Color3, mat: Enum.Material?, form: Enum.PartType?): Part
	local t = Instance.new("Part")
	t.Name = name
	t.Anchored, t.CanCollide, t.CanQuery, t.CanTouch, t.CastShadow = true, false, false, false, false
	t.Size = size
	t.Color = farbe
	t.Material = mat or Enum.Material.Metal
	t.Shape = form or Enum.PartType.Block
	t.TopSurface = Enum.SurfaceType.Smooth
	t.BottomSurface = Enum.SurfaceType.Smooth
	t.CFrame = ort
	t.Parent = m
	return t
end

-- In Menübildern spiegelt Lack nur einen grauen Himmel: Dunkle Skins (Galaxie, Matrix) wurden dort grau. Darum hier ohne Spiegelung und sehr dunkler Lack etwas heller.
local SPIEGELT: { [Enum.Material]: number } = { [Enum.Material.Metal] = 0.5, [Enum.Material.Foil] = 0.6, [Enum.Material.Glass] = 0.4 }
local function menueLack(m: Model)
	for _, t in m:GetChildren() do
		if t:IsA("BasePart") and SkinBild.LACK[t.Name] then
			t.Reflectance *= SPIEGELT[t.Material] or 0
			local h, s, v = t.Color:ToHSV()
			if v < 0.34 then t.Color = Color3.fromHSV(h, s, 0.34) end
		end
	end
end
B.menueLack = menueLack

-- Kleiner Roboter für die Skin-Kacheln auf „Niedrig“: dieselbe Gestalt wie der echte, aber nur 27 Teile (der echte hat rund hundert) – dazu Muster und Anbauten des Skins
local function kleinerRoboter(i: number): Model
	local farbe, arm = skinFarben(i)
	local grund = SkinBild.grund(i)
	local m = Instance.new("Model")
	local BALL, ZYL, NEON = Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.Material.Neon
	local hoch, vorn = CFrame.Angles(0, 0, math.pi / 2), CFrame.Angles(0, math.pi / 2, 0)
	local a: Color3 = arm or DUNKEL
	local ak = grund.ak or CYAN
	local function lack(name: string, size: Vector3, ort: CFrame, ei: boolean?, form: Enum.PartType?)
		local t = zierteil(m, name, size, ort, farbe, grund.mat, form)
		t.Reflectance, t.Transparency = grund.glanz, grund.durch
		if ei then Instance.new("SpecialMesh", t).MeshType = Enum.MeshType.Sphere end
	end
	lack("Bauch", Vector3.new(1.52, 1.35, 1.16), CFrame.new(0, 2.72, 0), true)
	zierteil(m, "Taille", Vector3.new(0.9, 0.74, 0.74), CFrame.new(0, 1.95, 0) * hoch, STAHL, nil, ZYL)
	zierteil(m, "Guertelring", Vector3.new(0.24, 1.04, 1.04), CFrame.new(0, 1.7, 0) * hoch, a, nil, ZYL)
	zierteil(m, "Brustlicht", Vector3.new(0.14, 0.44, 0.44), CFrame.new(0, 2.74, -0.66) * vorn, ak, NEON, ZYL)
	zierteil(m, "Tornister", Vector3.new(0.96, 0.84, 0.4), CFrame.new(0, 2.78, 0.7), a)
	lack("Tornisterdeckel", Vector3.new(0.66, 0.54, 0.1), CFrame.new(0, 2.8, 0.92))
	local kopf = zierteil(m, "Kuppel", Vector3.new(1.4, 1.4, 1.4), CFrame.new(0, 3.68, 0), a, nil, BALL)
	local e = Instance.new("SpecialMesh")
	e.MeshType, e.Scale = Enum.MeshType.Sphere, Vector3.new(0.86, 0.96, 0.92)
	e.Parent = kopf
	lack("Helmkamm", Vector3.new(0.3, 1.42, 1.42), CFrame.new(0, 3.68, 0.03), false, ZYL)
	zierteil(m, "Gesicht", Vector3.new(1, 0.58, 0.58), CFrame.new(0, 3.72, -0.41), Color3.fromRGB(12, 14, 20), Enum.Material.SmoothPlastic, ZYL)
	for _, x in { -1, 1 } do
		local s = if x < 0 then "L" else "R"
		zierteil(m, "Auge" .. s, Vector3.new(0.1, 0.3, 0.3), CFrame.new(0.24 * x, 3.74, -0.68) * vorn, ak, NEON, ZYL)
		lack("Brust" .. s, Vector3.new(0.57, 0.5, 0.2), CFrame.new(0.39 * x, 2.92, -0.5) * CFrame.Angles(0.16, -0.36 * x, 0.1 * x))
		lack("Panzer" .. s, Vector3.new(0.56, 0.68, 0.84), CFrame.new(1.05 * x, 3.06, 0) * CFrame.Angles(0, 0, -0.3 * x), true)
		zierteil(m, "Unterarm" .. s, Vector3.new(0.32, 0.32, 0.95), CFrame.new(1.06 * x, 2.2, -0.22), a)
		lack("Schenkel" .. s, Vector3.new(0.42, 0.56, 0.42), CFrame.new(0.38 * x, 1.24, 0))
		lack("Schiene" .. s, Vector3.new(0.38, 0.56, 0.38), CFrame.new(0.38 * x, 0.68, 0))
		zierteil(m, "Stiefel" .. s, Vector3.new(0.52, 0.34, 0.9), CFrame.new(0.38 * x, 0.24, -0.12), a)
	end
	SkinBild.anziehen(m, i, 2, true)
	return m
end
-- Kopf mit Hut für die Hut-Kacheln und den Kisten-Film: der Helm in echten Maßen (Bau.luau), in ruhigem Grau, damit der Hut die Farbe hat
local SCHEITEL = 4.3
local GRAU = Color3.fromRGB(104, 112, 134)
local function hutKopf(i: number): Model
	local m = Instance.new("Model")
	local wurzel = zierteil(m, "HumanoidRootPart", Vector3.new(1, 1, 1), CFrame.new(0, 2.3, 0), DUNKEL)
	wurzel.Transparency = 1
	m.PrimaryPart = wurzel
	local ZYL, LACK, vorn, steht = Enum.PartType.Cylinder, Enum.Material.SmoothPlastic, CFrame.Angles(0, math.pi / 2, 0), CFrame.Angles(0, 0, math.pi / 2)
	local e = Instance.new("SpecialMesh")
	e.MeshType, e.Scale = Enum.MeshType.Sphere, Vector3.new(0.86, 0.96, 0.92)
	e.Parent = zierteil(m, "Kuppel", Vector3.new(1.4, 1.4, 1.4), CFrame.new(0, 3.68, 0), DUNKEL, nil, Enum.PartType.Ball)
	zierteil(m, "Helmkamm", Vector3.new(0.3, 1.42, 1.42), CFrame.new(0, 3.68, 0.03), GRAU, LACK, ZYL)
	zierteil(m, "Gesicht", Vector3.new(1, 0.58, 0.58), CFrame.new(0, 3.72, -0.41), Color3.fromRGB(12, 14, 20), LACK, ZYL)
	zierteil(m, "Stirn", Vector3.new(0.86, 0.16, 0.34), CFrame.new(0, 4.08, -0.47) * CFrame.Angles(-0.42, 0, 0), GRAU, LACK)
	zierteil(m, "Kinn", Vector3.new(0.5, 0.2, 0.3), CFrame.new(0, 3.35, -0.5) * CFrame.Angles(0.25, 0, 0), GRAU, LACK)
	zierteil(m, "Hals", Vector3.new(0.34, 0.6, 0.6), CFrame.new(0, 3.1, 0) * steht, STAHL, nil, ZYL)
	zierteil(m, "Kragen", Vector3.new(0.2, 1.1, 1.1), CFrame.new(0, 2.94, 0) * steht, GRAU, LACK, ZYL)
	for _, x in { -1, 1 } do
		zierteil(m, "Auge", Vector3.new(0.1, 0.29, 0.29), CFrame.new(0.24 * x, 3.74, -0.68) * vorn, CYAN, Enum.Material.Neon, ZYL)
		zierteil(m, "Wange", Vector3.new(0.13, 0.46, 0.56), CFrame.new(0.55 * x, 3.54, -0.24) * CFrame.Angles(0, 0.22 * x, 0), GRAU, LACK)
		zierteil(m, "Ohr", Vector3.new(0.16, 0.44, 0.44), CFrame.new(0.64 * x, 3.76, 0.06), STAHL, nil, ZYL)
	end
	Bau.hut(m, i, CYAN, 1)
	return m
end

-- 3D-Kiste: Körper mit Eckbeschlägen und Bändern, Deckel am Scharnier hinten, Schloss, Glut im Inneren.
-- Ergebnis: lage(wurzel, auf) stellt sie hin (auf 0 = zu, 1 = offen), glut = die leuchtenden Teile innen
function B.kiste3D(eltern: Instance, farbe: Color3, innen: Color3): ((CFrame, number) -> (), { Part })
	local modell = Instance.new("Model")
	modell.Name = "Kiste"
	local teile: { { teil: Part, ort: CFrame, deckel: boolean } } = {}
	local BESCHLAG = Color3.fromRGB(74, 82, 102)
	local GOLD = W.GELB:Lerp(Color3.new(0, 0, 0), 0.12)
	local function kt(name: string, size: Vector3, ort: CFrame, f: Color3, mat: Enum.Material?, deckel: boolean?): Part
		local t = zierteil(modell, name, size, ort, f, mat)
		table.insert(teile, { teil = t, ort = ort, deckel = deckel == true })
		return t
	end
	local NEON = Enum.Material.Neon
	local dunkel = farbe:Lerp(Color3.new(0, 0, 0), 0.32)
	kt("Koerper", Vector3.new(4, 2.4, 3), CFrame.new(0, 0, 0), dunkel)
	kt("Front", Vector3.new(1.5, 1.5, 0.1), CFrame.new(0, -0.15, 1.52), farbe:Lerp(Color3.new(0, 0, 0), 0.12))
	kt("Boden", Vector3.new(4.2, 0.3, 3.2), CFrame.new(0, -1.2, 0), BESCHLAG)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			kt("Ecke", Vector3.new(0.34, 2.5, 0.34), CFrame.new(1.9 * x, 0, 1.4 * z), BESCHLAG)
			kt("Niete", Vector3.new(0.2, 0.2, 0.2), CFrame.new(1.9 * x, 0.9 * z, 1.6), GOLD)
		end
		kt("Band", Vector3.new(0.36, 2.44, 3.08), CFrame.new(1.05 * x, 0, 0), GOLD)
	end
	kt("Streifen", Vector3.new(4.06, 0.16, 3.06), CFrame.new(0, 0.62, 0), farbe, NEON)
	local glut = { kt("Glut", Vector3.new(3.6, 0.22, 2.6), CFrame.new(0, 1.12, 0), innen, NEON), kt("Spalt", Vector3.new(3.9, 0.14, 2.94), CFrame.new(0, 1.22, 0), innen, NEON) }
	kt("Deckel", Vector3.new(4.2, 0.8, 3.2), CFrame.new(0, 1.66, 0), farbe, nil, true)
	kt("Deckelhaube", Vector3.new(3.7, 0.3, 2.6), CFrame.new(0, 2.15, 0), farbe:Lerp(Color3.new(1, 1, 1), 0.15), nil, true)
	kt("Deckelkante", Vector3.new(4.3, 0.2, 3.3), CFrame.new(0, 1.35, 0), BESCHLAG, nil, true)
	for _, x in { -1, 1 } do kt("Deckelband", Vector3.new(0.36, 1.04, 3.28), CFrame.new(1.05 * x, 1.72, 0), GOLD, nil, true) end
	kt("Schloss", Vector3.new(0.7, 0.8, 0.3), CFrame.new(0, 1.1, 1.66), W.GELB, NEON, true)
	modell.Parent = eltern
	local SCHARNIER, ZURUECK = CFrame.new(0, 1.25, -1.6), CFrame.new(0, -1.25, 1.6)
	return function(wurzel: CFrame, auf: number)
		local klappe = SCHARNIER * CFrame.Angles(-auf * 1.9, 0, 0) * ZURUECK
		for _, e in teile do e.teil.CFrame = if e.deckel then wurzel * klappe * e.ort else wurzel * e.ort end
	end, glut
end

-- Was die Kamera ansieht: Mitte, Abstand, Grundwinkel (0 = von vorn), Höhe
type Blick = { mitte: Vector3, weit: number, winkel: number, hoch: number, kleid: any?, hut: HutBau.Leben? }
-- So nah heran, dass Hut und Augen das Bild füllen; unter = wie viel vom Kopf unter dem Scheitel noch zu sehen ist
local function hutBlick(nr: number, unter: number, winkel: number): Blick
	local oben, unten, weit = HutBau.masse(nr)
	oben = math.max(oben, 0.15)
	unten = math.min(unten, -unter)
	local halb = math.max((oben - unten) / 2, math.max(weit, 0.8) * 0.94)
	return { mitte = Vector3.new(0, SCHEITEL + (oben + unten) / 2, 0), weit = halb / math.tan(math.rad(13)) * 1.04 + 0.6, winkel = winkel, hoch = 1.1 }
end
local function umkreisen(kam: Camera, b: Blick, dreh: number)
	local w = b.winkel + dreh
	-- „von vorn“ heißt: die Kamera steht vor dem Visier (−Z)
	kam.CFrame = CFrame.lookAt(b.mitte + Vector3.new(math.sin(w) * b.weit, b.hoch, -math.cos(w) * b.weit), b.mitte)
end
-- art: "w" Waffe (wahl = {lack}), "l" Waffe mit Lack für Kacheln (i = Waffe × 10 + Stufe, ohne Kleinteile), "s" Skin, "h" Hut,
--      "k" Kiste (i = 1–4 für b, g, m, t), "r" ganzer Roboter (wahl = {skin, hut, waffe, lack, nah}; nah = Kamera am Kopf), "p" Aufsatz, Weste, Helm, Münzen (Nummern in PerkBild.TEILE)
B.teil = nil :: ((any, number) -> any)? -- trägt PerkBild.luau ein
local KISTEN = { "b", "g", "m", "t" }
function B.kistenNr(art: string): number return table.find(KISTEN, art) or 1 end
local function bauen(vp: any, art: string, i: number, wahl: any?): Blick
	if art == "w" or art == "l" then
		local m = Bau.waffe(if art == "l" then i // 10 else i, W.GELB, art == "l")
		Lack.auf(m, if art == "l" then i % 10 else (wahl and tonumber(wahl.lack) or 0))
		m.Parent = vp
		local cf, g = m:GetBoundingBox()
		return { mitte = cf.Position, weit = math.max(g.Z / 1.35, g.Y, 1.1) / 2 / math.tan(math.rad(13)) * 1.12, winkel = math.pi / 2 + 0.35, hoch = 1.2 }
	elseif art == "p" and B.teil then
		local b = B.teil(vp, i)
		if b then return b end
	elseif art == "h" then
		hutKopf(i).Parent = vp
		return hutBlick(i, 0.95, 0.5)
	elseif art == "k" then
		local c = Bau.farbe(F.D.KISTEN[KISTEN[i] or "b"].c1)
		local lage = B.kiste3D(vp, c, c)
		lage(CFrame.new(), 0)
		return { mitte = Vector3.new(0, 0.4, 0), weit = 11.5, winkel = math.pi + 0.5, hoch = 3.4 }
	elseif art == "r" then
		local o = wahl or {}
		local farbe, arm = skinFarben(o.skin or 0)
		local m = Bau.roboter({ name = "Vorschau", farbe = farbe, arm = arm, akzent = CYAN, hut = o.hut, waffe = o.waffe, skin = o.skin, schlicht = Leistung.stufe <= 1 })
		local h = m:FindFirstChildOfClass("Humanoid")
		if h then h:Destroy() end -- nur ein Bild: keine Figur-Rechnung
		Lack.auf(m:FindFirstChild("Waffe"), tonumber(o.lack) or 0)
		m.Parent = vp
		local b: Blick = if o.nah then hutBlick(o.hut or 0, 1.35, 0.4) else { mitte = Vector3.new(0, 2.6, 0), weit = if o.schau then 11.6 else 13.6, winkel = 0.45, hoch = 1.6 }
		menueLack(m)
		b.kleid = SkinBild.anziehen(m, o.skin or 0, Leistung.stufe, true)
		return b
	end
	if Leistung.stufe <= 1 then
		kleinerRoboter(i).Parent = vp
		return { mitte = Vector3.new(0, 2.35, 0), weit = 11, winkel = 0.45, hoch = 1.2 }
	end
	-- der echte Roboter, ohne die feinsten Teile (in Studio 2,5 ms je Bild, höchstens zwei Bilder auf einmal), von den Knien aufwärts: So erkennt man Muster und Gesicht
	local farbe, arm = skinFarben(i)
	local m = Bau.roboter({ name = "Vorschau", farbe = farbe, arm = arm, akzent = CYAN, skin = i, schlicht = true })
	local h = m:FindFirstChildOfClass("Humanoid")
	if h then h:Destroy() end
	menueLack(m)
	SkinBild.anziehen(m, i, 2, true)
	m.Parent = vp
	return { mitte = Vector3.new(0, 3.05, 0), weit = 8.6, winkel = 0.45, hoch = 1.1 }
end

-- ---------- Drehbare Bühne ----------
-- setze(art, i, wahl) tauscht den Inhalt (nur wenn er sich ändert); Ziehen dreht, sonst dreht sie sich langsam selbst.
export type Buehne = { rahmen: any, setze: (string, number, any?) -> (), winkel: () -> number, schluessel: () -> string }
B.dauer = true -- langsames Drehen (auf „Niedrig“ steht das Bild)
B.SCHWENK = { weit = 0.95, tempo = 0.6, ruhe = 2.5 } -- der Roboter im Menü dreht sich nicht im Kreis, sondern schwenkt vor einem hin und her: Man sieht ihn immer von vorn
function B.buehne(eltern: Instance, z: number, tempo: number?): Buehne
	local vp, kam = viewport(eltern, z)
	vp.Name = "Buehne3D"
	vp.Active = true
	local key = ""
	local blick: Blick = { mitte = Vector3.new(0, 2.5, 0), weit = 14, winkel = 0, hoch = 1 }
	local dreh = 0
	local zieht, letztX = false, 0
	local losgelassen, takt = -9, 0
	local wirbel = 0 -- Auftritt aus der Kiste: So weit ist der Roboter noch von vorn weggedreht
	-- Kamerafahrt zum Kopf und zurück: ab hier, seit wann
	local von: Blick?, vonDreh, zielDreh, seit = nil, 0, 0, 0
	local function stellen()
		local a = von
		if not a then
			umkreisen(kam, blick, dreh + wirbel)
			return
		end
		local k = math.clamp((os.clock() - seit) / 0.45, 0, 1)
		if k >= 1 then von = nil end
		k = k * k * (3 - 2 * k)
		dreh = vonDreh + (zielDreh - vonDreh) * k
		umkreisen(kam, { mitte = a.mitte:Lerp(blick.mitte, k), weit = a.weit + (blick.weit - a.weit) * k, winkel = a.winkel + (blick.winkel - a.winkel) * k, hoch = a.hoch + (blick.hoch - a.hoch) * k }, dreh)
	end
	vp.InputBegan:Connect(function(ein: InputObject)
		if ein.UserInputType == Enum.UserInputType.MouseButton1 or ein.UserInputType == Enum.UserInputType.Touch then
			zieht = true
			von = nil
			dreh, wirbel = dreh + wirbel, 0
			letztX = ein.Position.X
		end
	end)
	-- Bewegung und Loslassen auch außerhalb des Bildes; die Verbindungen enden mit der Bühne
	local v1 = UIS.InputChanged:Connect(function(ein: InputObject)
		if zieht and (ein.UserInputType == Enum.UserInputType.MouseMovement or ein.UserInputType == Enum.UserInputType.Touch) then
			dreh += (ein.Position.X - letztX) * 0.012
			letztX = ein.Position.X
			stellen()
		end
	end)
	local v2 = UIS.InputEnded:Connect(function(ein: InputObject)
		if ein.UserInputType == Enum.UserInputType.MouseButton1 or ein.UserInputType == Enum.UserInputType.Touch then
			if zieht then losgelassen = os.clock() end
			zieht = false
		end
	end)
	vp.Destroying:Connect(function()
		v1:Disconnect()
		v2:Disconnect()
	end)
	local laeuft = false
	local function sichtbar(): boolean
		local e: any = vp
		while e and e:IsA("GuiObject") do
			if e.Visible == false then return false end
			e = e.Parent
		end
		return e ~= nil
	end
	local function drehen()
		if laeuft then return end
		laeuft = true
		task.spawn(function()
			local vorher, drehVor = os.clock(), dreh
			while vp.Parent and key ~= "" and sichtbar() do
				local jetzt = os.clock()
				if von then
					stellen()
				elseif not zieht and B.dauer and Leistung.stufe > 1 then
					local dt = jetzt - vorher
					if tempo or string.sub(key, 1, 1) ~= "r" then
						dreh += dt * (tempo or 0.45)
					elseif jetzt - losgelassen > B.SCHWENK.ruhe then -- wer selbst gedreht hat, darf erst in Ruhe schauen
						takt += dt * B.SCHWENK.tempo
						wirbel *= math.exp(-dt * 2.2)
						local voll = math.floor((dreh + blick.winkel) / (2 * math.pi) + 0.5) * 2 * math.pi
						dreh += (voll - blick.winkel + B.SCHWENK.weit * math.sin(takt) - dreh) * (1 - math.exp(-dt * 2.5))
					end
					stellen()
				end
				if Leistung.stufe > 1 then
					-- Skin und Hut leben auch im Menü; wer am Bild dreht, bringt den Hut ins Schwingen
					if blick.kleid then blick.kleid.bild(jetzt, 0) end
					local h = blick.hut
					if h then h.bild(jetzt, jetzt - vorher, Vector3.zero, (dreh - drehVor) / math.max(jetzt - vorher, 1e-3)) end
				end
				vorher, drehVor = jetzt, dreh
				task.wait()
			end
			laeuft = false
		end)
	end
	local function setze(art: string, i: number, wahl: any?)
		local k = art .. i .. (if wahl then "|" .. tostring(wahl.skin) .. "|" .. tostring(wahl.hut) .. "|" .. tostring(wahl.waffe) .. (if (wahl.lack or 0) > 0 then "|l" .. wahl.lack else "") .. (if wahl.nah then "|nah" elseif wahl.schau then "|schau" else "") else "")
		if k ~= key then
			local fahren = wahl ~= nil and string.sub(key, 1, 1) == art -- derselbe Roboter: hinfahren statt springen
			local alt = blick
			key = k
			for _, c in vp:GetChildren() do
				if c:IsA("Model") then c:Destroy() end
			end
			von = nil
			if art ~= "" then
				blick = bauen(vp, art, i, wahl)
				wirbel = if wahl and wahl.schau and B.dauer and Leistung.stufe > 1 then -2 * math.pi else 0
				for _, c in vp:GetChildren() do
					if c:IsA("Model") then blick.hut = HutBau.leben(c:FindFirstChild("Hut"), true) end
				end
				if fahren and (alt.mitte - blick.mitte).Magnitude > 0.01 then
					-- nur der Weg zum Kopf dreht den Roboter nach vorn; von Hut zu Hut bleibt der Winkel
					local voll = math.floor(dreh / (2 * math.pi) + 0.5) * 2 * math.pi
					von, vonDreh, zielDreh, seit = alt, dreh, if wahl.nah and alt.weit > 10 then voll else dreh, os.clock()
				end
			end
			stellen()
		end
		if key ~= "" then drehen() end
	end
	return { rahmen = vp, setze = setze, winkel = function() return dreh + wirbel end, schluessel = function() return key end }
end

-- ---------- Kachelbilder ----------
type Bild = { kasten: any, key: string, art: string, i: number, fenster: any?, vp: any? }
local bilder: { Bild } = {}
local vorrat: { [string]: any } = {}
local folge: { string } = {} -- Reihenfolge im Vorrat (das Älteste zuerst)
local wacht = false
B.gebaut = 0 -- so viele Bilder wurden insgesamt neu gebaut (für die Prüfungen)
local function hoechstens(): number
	return if Leistung.stufe >= 3 then 28 elseif Leistung.stufe == 2 then 18 else 10
end
B.hoechstens = hoechstens
B.SICHTBAR = 24 -- so viele sichtbare Kacheln bekommen auf jeder Stufe ein Bild
function B.aktiv(): number
	local n = 0
	for _, b in bilder do
		if b.vp then n += 1 end
	end
	return n
end
local function weglegen(b: Bild)
	local vp = b.vp
	if not vp then return end
	b.vp = nil
	vp.Parent = nil
	if vorrat[b.key] then
		vp:Destroy()
		return
	end
	vorrat[b.key] = vp
	table.insert(folge, b.key)
	while #folge > hoechstens() do
		local alt = table.remove(folge, 1) :: string
		if vorrat[alt] then vorrat[alt]:Destroy() end
		vorrat[alt] = nil
	end
end
local function imBlick(b: Bild, rand: number): boolean
	local f = b.fenster
	local k = b.kasten
	if not f or not k.AbsolutePosition or not f.AbsolutePosition or not f.AbsoluteSize then return true end
	local y, h = k.AbsolutePosition.Y - f.AbsolutePosition.Y, k.AbsoluteSize.Y
	local x, b0 = k.AbsolutePosition.X - f.AbsolutePosition.X, k.AbsoluteSize.X
	return y + h > -rand and y < f.AbsoluteSize.Y + rand and x + b0 > -rand and x < f.AbsoluteSize.X + rand
end
local function anzeigen(b: Bild): boolean
	local alt = vorrat[b.key]
	if alt then
		vorrat[b.key] = nil
		local i = table.find(folge, b.key)
		if i then table.remove(folge, i) end
		b.vp = alt
		alt.ZIndex = b.kasten.ZIndex
		alt.Parent = b.kasten
		return false
	end
	local vp, kam = viewport(nil, b.kasten.ZIndex)
	umkreisen(kam, bauen(vp, b.art, b.i), 0)
	vp.Parent = b.kasten
	b.vp = vp
	B.gebaut += 1
	return true
end
local function durchsehen()
	local neuGebaut, aktiv = 0, 0
	for n = #bilder, 1, -1 do
		local b = bilder[n]
		if not b.kasten.Parent then
			table.remove(bilder, n) -- Kachel zerstört (ihr Bild mit ihr)
		elseif b.vp then
			if imBlick(b, 120) then aktiv += 1 else weglegen(b) end
		end
	end
	local jeBild = if Leistung.stufe >= 3 then 2 else 1
	-- Zuerst, was wirklich im Fenster steht: Diese Kacheln bekommen immer ihr Bild. Ist die Grenze erreicht, weicht eins aus dem Rand.
	for _, b in table.clone(bilder) do
		if not b.vp and b.kasten.Parent and imBlick(b, 0) then
			if aktiv >= hoechstens() then
				local weicht = nil
				for _, r in bilder do
					if r.vp and not imBlick(r, 0) then
						weicht = r
						break
					end
				end
				if weicht then
					weglegen(weicht)
					aktiv -= 1
				elseif aktiv >= B.SICHTBAR then
					break
				end
			end
			if anzeigen(b) then neuGebaut += 1 end
			aktiv += 1
			if neuGebaut >= jeBild then return neuGebaut end
		end
	end
	-- dann der Rand, damit beim Rollen schon etwas dasteht
	for _, b in table.clone(bilder) do
		if aktiv >= hoechstens() then break end
		if not b.vp and imBlick(b, 40) then
			if anzeigen(b) then neuGebaut += 1 end
			aktiv += 1
			if neuGebaut >= jeBild then break end
		end
	end
	return neuGebaut
end
-- Kleines Bild in einen Kasten legen; fenster = rollbarer Bereich, in dem die Kachel liegt
function B.bild(kasten: any, art: string, i: number, fenster: any?)
	local b: Bild = { kasten = kasten, key = art .. i, art = art, i = i, fenster = fenster, vp = nil }
	table.insert(bilder, b)
	if vorrat[b.key] and B.aktiv() < hoechstens() then anzeigen(b) end -- schon gebaut: sofort zeigen (kein Aufblitzen beim Neuzeichnen)
	if wacht then return end
	wacht = true
	task.spawn(function()
		task.wait() -- erst liegen lassen: Lage und Größe stehen ein Bild später fest
		while #bilder > 0 do
			task.wait(if durchsehen() > 0 then 0 else 0.12)
		end
		wacht = false
	end)
end
-- Vor dem Neuzeichnen einer Seite: Bilder retten, statt sie mit den Kacheln zu zerstören
function B.retten()
	for n = #bilder, 1, -1 do
		if bilder[n].fenster ~= nil then -- Bilder im Kisten-Film und in der Belohnung bleiben stehen
			weglegen(bilder[n])
			table.remove(bilder, n)
		end
	end
end
-- Menü zu: alles weg
function B.abraeumen()
	B.retten()
	for _, vp in vorrat do vp:Destroy() end
	table.clear(vorrat)
	table.clear(folge)
end

return B
