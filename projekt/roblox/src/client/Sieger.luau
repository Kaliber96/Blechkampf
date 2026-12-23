--!strict
-- Siegerehrung am Matchende: Die drei Besten (im Team: die Besten des Siegerteams, bei Zombies: die ganze Gruppe) stehen als echte Roboter mit Skin,
-- Hut und Waffe auf dem Treppchen, jubeln und tanzen; dazu Scheinwerfer, Konfetti und eine ruhige Kamerafahrt. Danach zeigt Ansage.luau die Rangliste.
-- Alles steht nur auf dem eigenen Rechner in einer eigenen kleinen Halle, weit weg von Karte und Lobby, und wird jedes Mal ganz abgeräumt.
-- Den Ablauf führt ein einziger Faden (S.start), die Bewegung macht S.bild (Main.client.luau, jedes Bild). Beine, Arme und Gesten: Regung.luau, Skins: SkinLeben.luau.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local Bau = require(RS.Shared.Bau)
local Lack = require(RS.Shared.Lack)
local Sprache = require(RS.Shared.Sprache)
local Text = require(script.Parent.Text)
local Hud = require(script.Parent.Hud)
local W = require(script.Parent.Werk)
local Leistung = require(script.Parent.Leistung)
local Regung = require(script.Parent.Regung)
local SkinLeben = require(script.Parent.SkinLeben)

local S = {}
local PI = math.pi
local rgb, V = Color3.fromRGB, Vector3.new
local GOLD, SILBER, BRONZE = rgb(255, 205, 70), rgb(205, 216, 232), rgb(214, 140, 84)
local NEON, GLATT, METALL = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Metal
local WALZE, KUGEL = Enum.PartType.Cylinder, Enum.PartType.Ball
local LIEGT = CFrame.Angles(0, 0, PI / 2) -- Walze mit senkrechter Achse
local ACHSE_Z = CFrame.Angles(0, PI / 2, 0) -- Walze mit Achse nach vorn und hinten

S.ORT = V(-4000, 0, 0) -- Mitte der Halle; die Roboter schauen nach −z, dort fährt die Kamera
S.SEK = 5.9 -- so lange dauert alles ab Matchende (die ersten 0,8 s ist noch der alte Platz oder die dunkle Blende zu sehen)
S.DUNKEL, S.AUF = 0.3, 0.8 -- Blende zu, Blende geht auf: dazwischen zieht SkinLeben den dreien ihren Skin an (einem je 0,15 s)
S.SPERRE = 0.8 -- so lange nach dem Aufblenden zählt kein Klick: Wer gerade noch schießt, soll nicht alles wegklicken
S.GRUPPE = { 4, 6, 8 } -- so viele Roboter stehen höchstens in der Zombie-Gruppe (je Grafikstufe)
local FUSS = 2.3 -- so hoch steht die Mitte eines Roboters über seinen Sohlen
local SPRUNG_HOCH, SPRUNG_SEK = 1.7, 0.6

type Zug = { ab: number, geste: string, sprung: boolean }
type Held = { figur: Model, wurzel: BasePart, stand: CFrame, licht: SpotLight?, schild: BillboardGui, ab: number, da: boolean, zuege: { Zug }, nr: number, sprungAb: number, hoch: boolean }
type Strahl = { ende: Attachment, fuss: Vector3, saat: number }
-- podest: aus der Endmeldung { id, farbe, arm, skin, hut, wi, g (Geste) }; tafel: Zeilen der Punktetafel; ende: Überschrift; leistung: Punktetext zu einer Zeile
export type Wahl = { podest: { any }, tafel: { any }, uid: number, modus: string, ende: { titel: string, unter: string, farbe: Color3 }, leistung: (any) -> string,
	zu: (number) -> (), auf: (number, number?) -> (), ton: ((string, number?, number?) -> any)?, danach: () -> () }
type Lauf = { o: Wahl, seit: number, buehne: Folder?, bild: Frame?, helden: { Held }, strahlen: { Strahl }, regen: { ParticleEmitter }, kanonen: { ParticleEmitter }, kamera: boolean, offenAb: number, halb: number, blick: number, fern: number,
	fertig: boolean, verbindung: RBXScriptConnection? }
local lauf: Lauf? = nil

-- ---------- Bausteine ----------
local function teil(eltern: Instance, name: string, groesse: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material, form: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if form then p.Shape = form end
	p.Size = groesse
	p.CFrame = CFrame.new(S.ORT) * cf
	p.Color, p.Material = farbe, mat
	p.Parent = eltern
	return p
end
local function punkt(eltern: BasePart, ort: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.Position = ort
	a.Parent = eltern
	return a
end
-- Konfetti: kleine Blättchen, die taumeln und fallen
local function konfetti(eltern: BasePart, farbe: Color3, tempo: number, streu: number, fall: number, leben: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = "Konfetti"
	e.Enabled = false
	e.Texture = "rbxasset://textures/particles/SquareParticle.png"
	e.Color = ColorSequence.new(farbe)
	e.Size = NumberSequence.new(0.2)
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.85, 0), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(leben * 0.7, leben)
	e.Speed = NumberRange.new(tempo * 0.55, tempo)
	e.SpreadAngle = Vector2.new(streu, streu)
	e.Acceleration = V(0, fall, 0)
	e.Drag = 1.2
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-320, 320)
	e.LightEmission = 0.35
	e.LightInfluence = 0.3
	e.Rate = 0
	e.Parent = eltern
	return e
end

-- ---------- Halle und Treppchen ----------
-- Rundum geschlossen: So sieht es bei Tag- und Nachtkarten gleich aus, ohne dass jemand am Licht des Servers dreht
local WAND_R, WAND_H = 26, 24
local STUFEN = { { x = 0, h = 3, farbe = GOLD }, { x = 5.7, h = 2, farbe = SILBER }, { x = -5.7, h = 1.4, farbe = BRONZE } } -- im Bild von links: 2 – 1 – 3

local function halle(b: Lauf, ton: Color3): Folder
	local stufe = Leistung.stufe
	local f = Instance.new("Folder")
	f.Name = "Siegerbuehne"
	local dunkel, wand = rgb(17, 21, 36), rgb(23, 29, 50)
	teil(f, "Boden", V(1, 2 * WAND_R + 2, 2 * WAND_R + 2), CFrame.new(0, -0.5, 0) * LIEGT, dunkel, GLATT, WALZE)
	teil(f, "Ring", V(0.1, 25, 25), CFrame.new(0, 0.02, 0) * LIEGT, ton, NEON, WALZE)
	teil(f, "Kreis", V(0.14, 24.3, 24.3), CFrame.new(0, 0.03, 0) * LIEGT, rgb(28, 34, 56), GLATT, WALZE)
	teil(f, "Decke", V(1, 2 * WAND_R + 2, 2 * WAND_R + 2), CFrame.new(0, WAND_H + 0.5, 0) * LIEGT, dunkel, GLATT, WALZE).CastShadow = true
	for i = 0, 11 do
		local dreh = CFrame.Angles(0, i * PI / 6, 0)
		teil(f, "Wand", V(14.1, WAND_H, 1), dreh * CFrame.new(0, WAND_H / 2, WAND_R + 0.5), wand, GLATT).CastShadow = true
		-- Leuchtstreifen nur dort, wo die Kamera hinschaut (0 = genau hinter dem Treppchen)
		if (i <= 3 or i >= 8) and (stufe >= 2 or i % 2 == 0) then
			teil(f, "Streifen", V(0.45, WAND_H, 0.4), dreh * CFrame.Angles(0, PI / 12, 0) * CFrame.new(0, WAND_H / 2, WAND_R + 0.6), if i % 2 == 0 then ton else rgb(61, 200, 255), NEON)
		end
	end
	-- Heiligenschein hinter dem Sieger
	teil(f, "Schein", V(0.3, 11, 11), CFrame.new(0, 8.2, 5.4) * ACHSE_Z, ton, NEON, WALZE)
	teil(f, "Scheibe", V(0.3, 10.2, 10.2), CFrame.new(0, 8.2, 5.2) * ACHSE_Z, rgb(26, 32, 54), METALL, WALZE)

	-- Scheinwerfer: Lampen am Gestänge hinten, ihre Lichtkegel wandern über die Bühne
	teil(f, "Gestaenge", V(30, 0.4, 0.4), CFrame.new(0, 16, 10), rgb(60, 68, 90), METALL, WALZE)
	local anker = teil(f, "Anker", V(1, 1, 1), CFrame.new(), dunkel, GLATT)
	anker.Transparency = 1
	local lampen = if stufe >= 3 then 6 elseif stufe == 2 then 4 else 0
	for i = 1, lampen do
		local x = (i - (lampen + 1) / 2) * 27 / lampen
		local oben, unten = V(x, 15.6, 9.7), V(x * 0.55, 0.4, -4)
		teil(f, "Lampe", V(1.1, 1.1, 1.1), CFrame.new(oben), rgb(255, 250, 230), NEON, KUGEL)
		local s = Instance.new("Beam")
		s.Name = "Lichtkegel"
		s.Attachment0, s.Attachment1 = punkt(anker, oben), punkt(anker, unten)
		s.Width0, s.Width1 = 0.9, 5.5
		s.FaceCamera = true
		s.Segments = 1
		s.Color = ColorSequence.new(if i % 2 == 0 then ton:Lerp(Color3.new(1, 1, 1), 0.4) else rgb(150, 220, 255))
		s.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 1) })
		s.LightEmission, s.LightInfluence = 1, 0
		s.Parent = anker
		table.insert(b.strahlen, { ende = s.Attachment1 :: Attachment, fuss = unten, saat = i * 1.9 })
	end
	local rund = Instance.new("PointLight") -- Grundlicht von vorn, damit man die Gesichter sieht
	rund.Range, rund.Brightness, rund.Color, rund.Shadows = 30, 0.7, rgb(210, 225, 255), false
	rund.Parent = punkt(anker, V(0, 8, -11))

	-- Konfetti: zwei Kanonen links und rechts, auf Mittel und Hoch rieselt es dazu von oben
	local bunt = { GOLD, rgb(61, 252, 255), rgb(255, 90, 160), rgb(120, 255, 140) }
	for i = -1, 1, 2 do
		local k = teil(f, "Kanone", V(1, 1.6, 1), CFrame.new(i * 10.5, 0.8, -2.5) * CFrame.Angles(-0.12, 0, i * 0.3), rgb(60, 68, 90), METALL)
		for j, farbe in bunt do
			if stufe >= 2 or j % 2 == (i + 1) / 2 then table.insert(b.kanonen, konfetti(k, farbe, 34, 17, -17, 3.4)) end
		end
	end
	if stufe >= 2 then
		local wolke = teil(f, "Wolke", V(22, 0.2, 10), CFrame.new(0, 15, 0), dunkel, GLATT)
		wolke.Transparency = 1
		for _, farbe in bunt do
			local e = konfetti(wolke, farbe, 4, 40, -2.6, 6)
			e.EmissionDirection = Enum.NormalId.Bottom
			table.insert(b.regen, e)
		end
	end
	return f
end

local function treppchen(f: Folder, anzahl: number)
	teil(f, "Platte", V(18.6, 0.5, 6.8), CFrame.new(0, 0.25, 0), rgb(38, 45, 68), METALL)
	for i = 1, math.min(3, anzahl) do
		local st = STUFEN[i]
		local h = st.h
		local block = teil(f, "Stufe" .. i, V(5.5, h - 0.2, 5.2), CFrame.new(st.x, (h - 0.2) / 2, 0), st.farbe:Lerp(rgb(24, 29, 46), 0.72), METALL)
		teil(f, "Kante" .. i, V(5.7, 0.18, 5.4), CFrame.new(st.x, h - 0.34, 0), st.farbe, NEON)
		teil(f, "Tritt" .. i, V(5.5, 0.26, 5.2), CFrame.new(st.x, h - 0.13, 0), rgb(56, 64, 90), GLATT)
		local sg: SurfaceGui = W.neu("SurfaceGui", { Name = "Nummer", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 40, LightInfluence = 0 }, block)
		local l = W.neu("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.new(1, 0, 0, math.min(80, h * 26)), Text = tostring(i), TextScaled = true, Font = W.TITEL, TextColor3 = st.farbe }, sg)
		l:SetAttribute("Fest", true)
	end
end

-- Zombie-Gruppe: vorn bis zu vier, die anderen eine Stufe höher dahinter; der Beste steht in der Mitte
local function gruppenPlatz(i: number, anzahl: number): Vector3
	local vorn = math.min(4, anzahl)
	local n, j = if i <= vorn then vorn else anzahl - vorn, if i <= vorn then i else i - vorn
	local x = (if j % 2 == 0 then 1 else -1) * (j // 2) - (if n % 2 == 0 then 0.5 else 0)
	return V(x * 4.2, if i <= vorn then 1 else 2.6, if i <= vorn then -1 else 3.8)
end
local function gruppenBuehne(f: Folder, anzahl: number, ton: Color3)
	for reihe = 1, if anzahl > 4 then 2 else 1 do
		local n = if reihe == 1 then math.min(4, anzahl) else anzahl - 4
		local breit = if reihe == 1 then math.max(n, math.min(4, anzahl)) * 4.2 + 2 else n * 4.2 + 1.6
		local h, z = if reihe == 1 then 1 else 2.6, if reihe == 1 then -1 else 3.8
		teil(f, "Stufe" .. reihe, V(breit, h, 4.8), CFrame.new(0, h / 2, z), rgb(38, 45, 68), METALL)
		teil(f, "Kante" .. reihe, V(breit + 0.2, 0.18, 5), CFrame.new(0, h - 0.3, z), ton, NEON)
	end
end

-- ---------- Ein Roboter ----------
-- Gebaut wie im Match; ohne Humanoid und ohne Physik wie die Besucher der Lobby. Er gehört direkt in den Workspace: Dort finden ihn Regung und SkinLeben.
local function held(b: Lauf, e: any, zeile: any, stand: CFrame, tief: boolean, ab: number, zuege: { Zug })
	local o = b.o
	local akzent: Color3 = zeile.farbe or W.GELB
	local f = Bau.roboter({ name = "Sieger", farbe = e.farbe or akzent, akzent = akzent, arm = e.arm, hut = e.hut, skin = e.skin, waffe = e.wi, team = o.modus == "tdm" or o.modus == "rk", schlicht = Leistung.stufe <= 1 })
	Lack.auf(f:FindFirstChild("Waffe"), tonumber(e.lack) or 0) -- mit dem Lack, den er im Match trug
	local hum = f:FindFirstChildOfClass("Humanoid")
	if hum then hum:Destroy() end
	for _, t in f:GetDescendants() do
		if t:IsA("BasePart") then t.CanCollide, t.CanQuery, t.CanTouch = false, false, false end
	end
	local wurzel = f.PrimaryPart :: BasePart
	wurzel.Anchored = true
	f:PivotTo(stand)
	-- Name und Leistung schweben über dem Kopf (in zwei Reihen bei der vorderen vor den Füßen, sonst verdeckten sie die hintere). Größe in Studs: passt auf
	-- jeden Bildschirm. Sie hängen an einem festen Punkt und hüpfen nicht mit.
	local ort = teil(b.buehne :: Folder, "Namensort", V(0.2, 0.2, 0.2), CFrame.new(stand.Position - S.ORT + (if tief then V(0, -2.9, -2.4) else V(0, 3.6, 0))), rgb(0, 0, 0), GLATT)
	ort.Transparency = 1
	local meins = zeile.uid == o.uid
	local schild: BillboardGui = W.neu("BillboardGui", { Name = "Schild", Adornee = ort, Size = if b.o.modus == "zm" then UDim2.fromScale(4.1, 1.3) else UDim2.fromScale(5.4, 1.7), AlwaysOnTop = true, LightInfluence = 0, Enabled = false }, ort)
	local function schrift(name: string, t: string, y: number, h: number, farbe: Color3)
		local l = W.neu("TextLabel", { Name = name, BackgroundTransparency = 1, Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(1, h), Text = t, TextScaled = true, Font = W.FETT, TextColor3 = farbe, TextStrokeTransparency = 0.25 }, schild)
		l:SetAttribute("Fest", true)
	end
	schrift("Wer", tostring(zeile.name) .. (if meins then " " .. Sprache.t("(du)") else ""), 0, 0.56, if meins then W.GELB else akzent:Lerp(W.WEISS, 0.55))
	schrift("Punkte", Sprache.t(o.leistung(zeile)), 0.58, 0.4, W.WEISS)
	-- eigener Scheinwerfer von schräg vorn oben
	local von = stand.Position - S.ORT + V(2.5, 9.5, -9)
	local lampe = teil(b.buehne :: Folder, "Spot", V(0.4, 0.4, 0.4), CFrame.lookAt(von, stand.Position - S.ORT), rgb(255, 255, 255), GLATT)
	lampe.Transparency = 1
	local licht = Instance.new("SpotLight")
	licht.Face = Enum.NormalId.Front
	licht.Angle, licht.Range = 34, 26
	-- Nachtkarten hellt die Belichtung des Servers auf: Dann strahlt der Scheinwerfer entsprechend schwächer
	licht.Brightness = 3 / 2 ^ (tonumber(Lighting.ExposureCompensation) or 0)
	licht.Color = rgb(255, 244, 222)
	licht.Shadows = Leistung.stufe >= 3
	licht.Enabled = false
	licht.Parent = lampe
	f.Parent = workspace
	table.insert(b.helden, { figur = f, wurzel = wurzel, stand = stand, licht = licht, schild = schild, ab = ab, da = false, zuege = zuege, nr = 1, sprungAb = -9, hoch = false })
end

-- Wer steht vorn? Zu jedem Eintrag der Endmeldung die Zeile der Tafel. Passen nicht alle hin, ist man selbst trotzdem dabei.
local function auswahl(o: Wahl): { { e: any, zeile: any } }
	local l: { { e: any, zeile: any } } = {}
	for _, e in o.podest do
		if type(e) ~= "table" then continue end
		for _, z in o.tafel do
			if z.id == e.id then table.insert(l, { e = e, zeile = z }) end
		end
	end
	local hoechstens = if o.modus == "zm" then S.GRUPPE[math.clamp(Leistung.stufe, 1, 3)] else 3
	while #l > hoechstens do
		local weg = #l
		if l[weg].zeile.uid == o.uid then weg -= 1 end
		table.remove(l, weg)
	end
	return l
end

-- ---------- Bild davor ----------
local gui: ScreenGui? = nil
local function rahmen(b: Lauf): Frame
	local g = gui
	if not g then
		g = W.neu("ScreenGui", { Name = "BlechduellSieger", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 6 }, Players.LocalPlayer:WaitForChild("PlayerGui"))
		Text.beobachten(g :: ScreenGui)
		gui = g
	end
	local e = b.o.ende
	local f: Frame = W.neu("Frame", { Name = "Ehrung", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false })
	local function balken(name: string, oben: boolean, h: number): Frame
		return W.neu("Frame", { Name = name, BackgroundColor3 = rgb(6, 8, 15), BackgroundTransparency = 0.12, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, if oben then 0 else 1), Position = UDim2.fromScale(0, if oben then 0 else 1), Size = UDim2.fromScale(1, h) }, f)
	end
	local oben, unten = balken("Oben", true, 0.16), balken("Unten", false, 0.085)
	local titel = W.text(oben, e.titel, UDim2.fromScale(0.1, 0.08), UDim2.fromScale(0.8, 0.56), 60, e.farbe, 3)
	titel.Name, titel.Font = "Titel", W.TITEL
	W.text(oben, e.unter, UDim2.fromScale(0.1, 0.65), UDim2.fromScale(0.8, 0.25), 22, W.WEISS, 3).Name = "Unter"
	-- Womit geht es weiter? Handy: tippen; Controller: A; sonst Klick oder Leertaste
	local ok, art = pcall(function() return UIS:GetLastInputType().Name end)
	local pad = ok and type(art) == "string" and string.find(art, "Gamepad", 1, true) ~= nil
	local touch = UIS.TouchEnabled and not UIS.MouseEnabled
	W.text(unten, if touch then "Tippen: weiter" elseif pad then "A: weiter" else "Klick oder Leertaste: weiter", UDim2.fromScale(0.2, 0.22), UDim2.fromScale(0.6, 0.56), 17, W.GRAU, 3).Name = "Tipp"
	-- unsichtbarer Knopf über allem; Modal gibt die Maus frei
	local k: TextButton = W.neu("TextButton", { Name = "Weiter", Text = "", BackgroundTransparency = 1, AutoButtonColor = false, Size = UDim2.fromScale(1, 1), Modal = true, ZIndex = 5 }, f)
	k.Activated:Connect(function() S.weiter() end)
	f.Parent = g
	return f
end
-- Menü und Kampfanzeige (Gui.luau) sind solange weg; sie laufen dahinter normal weiter
local function menue(da: boolean)
	local g = Players.LocalPlayer:WaitForChild("PlayerGui"):FindFirstChild("Blechduell")
	if g and g:IsA("ScreenGui") then g.Enabled = da end
	Hud.chat("ehrung", not da)
end

-- ---------- Ablauf ----------
function S.laeuft(): boolean
	return lauf ~= nil
end

-- Alles weg, sofort. Darf jederzeit und beliebig oft gerufen werden (Match beginnt neu, Lobby, Fehler); die Kamera holt sich Main.client.luau im nächsten Bild zurück.
function S.zu()
	local b = lauf
	if not b then return end
	lauf = nil
	b.fertig = true
	if b.verbindung then b.verbindung:Disconnect() end
	for _, h in b.helden do h.figur:Destroy() end
	if b.buehne then b.buehne:Destroy() end
	if b.bild then b.bild:Destroy() end
	menue(true)
end

-- Schluss: Die Rangliste legt sich darüber, erst dahinter wird abgeräumt
local function schluss(b: Lauf)
	if b.fertig or lauf ~= b then return end
	b.fertig = true
	if b.bild then b.bild.Visible = false end
	for _, h in b.helden do h.schild.Enabled = false end
	b.o.danach()
	task.delay(0.5, function()
		if lauf == b then S.zu() end
	end)
end

-- Überspringen (Klick, Tippen, Taste)
function S.weiter()
	local b = lauf
	if b and b.offenAb > 0 and os.clock() - b.offenAb >= S.SPERRE then schluss(b) end
end
local TASTEN: { [Enum.KeyCode]: boolean } = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.Return] = true, [Enum.KeyCode.KeypadEnter] = true, [Enum.KeyCode.ButtonA] = true, [Enum.KeyCode.ButtonB] = true }

local function zug(ab: number, geste: string, sprung: boolean?): Zug
	return { ab = ab, geste = geste, sprung = sprung == true }
end
-- Wann tut wer was? Zeiten ab dem eigenen Auftritt (den Sieger sieht man danach rund 4 s, die anderen etwas länger). Der Sieger springt vor Freude, dann kommt seine Geste.
-- g: die zuletzt in der Lobby benutzte Geste (shared/Gesten.luau); kurze macht der Sieger zweimal.
local function zuege(i: number, g: any): { Zug }
	local eigen = if type(g) == "string" and Regung.GESTEN[g] then g else "tanz"
	local dauer = Regung.GESTEN[eigen]
	if i == 1 then
		return { zug(0, "jubel", true), zug(1.25, eigen), zug(1.35 + dauer, if dauer < 1.7 then eigen else "jubel") }
	end
	if i % 2 == 0 then return { zug(0, "winken"), zug(1.9, eigen), zug(2.1 + dauer, "winken") } end
	return { zug(0, "jubel", true), zug(1.4, eigen), zug(1.6 + dauer, "winken") }
end

local function aufbauen(b: Lauf)
	local o = b.o
	local wer = auswahl(o)
	local gruppe = o.modus == "zm"
	local erster: Color3 = wer[1].zeile.farbe or GOLD
	local ton = if gruppe then rgb(150, 230, 90) elseif o.modus == "tdm" or o.modus == "rk" then erster else GOLD
	b.bild = rahmen(b)
	local f = halle(b, ton)
	b.buehne = f
	if gruppe then gruppenBuehne(f, #wer, ton) else treppchen(f, #wer) end
	f.Parent = workspace
	-- Bildausschnitt: halbe Breite, die ins Bild muss, Blickhöhe am Ende der Fahrt, zusätzlicher Abstand
	if gruppe then b.halb, b.blick, b.fern = math.max(6, math.min(4, #wer) * 2.1 + 1.6), if #wer > 4 then 4.1 else 4.3, if #wer > 4 then 2 else 0 end
	for i, w in wer do
		task.wait() -- je Bild ein Roboter: kein Ruckler
		if lauf ~= b then return end
		local st = STUFEN[i]
		local fuss = if gruppe then gruppenPlatz(i, #wer) else V(st.x, st.h, 0)
		local ort = S.ORT + fuss + V(0, FUSS, 0)
		-- leicht zur Mitte vor der Bühne gedreht, dort ist die Kamera
		local stand = CFrame.lookAt(ort, V(S.ORT.X + fuss.X * 0.45, ort.Y, S.ORT.Z - 15))
		held(b, w.e, w.zeile, stand, gruppe and #wer > 4 and i <= 4, if gruppe then 0.2 + i * 0.13 else 0.25 + (math.min(3, #wer) - i) * 0.42, zuege(i, w.e.g))
	end
end

-- Los geht's. false = keine Ehrung möglich (dann kommt gleich die Rangliste)
function S.start(o: Wahl): boolean
	S.zu()
	if type(o.podest) ~= "table" or #auswahl(o) == 0 then return false end
	local b: Lauf = { o = o, seit = os.clock(), buehne = nil, bild = nil, helden = {}, strahlen = {}, regen = {}, kanonen = {}, kamera = false, offenAb = 0, halb = 9.2, blick = 5.7, fern = 0, fertig = false, verbindung = nil }
	lauf = b
	menue(false)
	GuiService.SelectedObject = nil
	o.zu(S.DUNKEL)
	b.verbindung = UIS.InputBegan:Connect(function(ein: InputObject)
		if TASTEN[ein.KeyCode] and not UIS:GetFocusedTextBox() then S.weiter() end
	end)
	task.spawn(function()
		local function bis(sek: number): boolean
			while lauf == b and not b.fertig and os.clock() - b.seit < sek do task.wait() end
			return lauf == b and not b.fertig
		end
		local ok, f = pcall(aufbauen, b)
		if lauf ~= b then return end
		if not ok then
			-- Geht beim Bauen etwas schief, soll wenigstens die Rangliste kommen
			warn("[Blechduell] Siegerehrung:", f)
			o.auf(0.3)
			schluss(b)
			return
		end
		if not bis(S.DUNKEL) then return end
		b.kamera = true
		task.wait()
		SkinLeben.eilt()
		if not bis(S.AUF) then return end
		b.offenAb = os.clock()
		if b.bild then b.bild.Visible = true end
		o.auf(0.45)
		if bis(S.SEK) then schluss(b) end
	end)
	return true
end

-- ---------- Jedes Bild ----------
local function menge(n: number): number
	return if Leistung.stufe >= 3 then n elseif Leistung.stufe == 2 then math.ceil(n * 0.6) else math.ceil(n * 0.4)
end
local function salve(b: Lauf, n: number)
	for _, e in b.kanonen do e:Emit(menge(n)) end
	if b.o.ton then b.o.ton("kiste", 1.5, 0.3) end
end

-- Auftritt: Scheinwerfer an, Name da; beim Sieger knallt das Konfetti
local function auftritt(b: Lauf, h: Held, i: number)
	h.da = true
	if h.licht then h.licht.Enabled = true end
	h.schild.Enabled = true
	for _, l in h.schild:GetChildren() do W.plopp(l, 0.3) end
	if b.o.ton and i <= 3 then b.o.ton("medaille", 1.25 - i * 0.12, 0.45) end
	if i == 1 then
		salve(b, 16)
		for _, e in b.regen do
			e.Rate = menge(12)
			e.Enabled = true
		end
	end
end

local function bewegen(b: Lauf, h: Held, i: number, seit: number, t: number)
	local z = h.zuege[h.nr]
	if z and seit - h.ab >= z.ab then
		h.nr += 1
		Regung.geste(h.figur, z.geste)
		if z.sprung then h.sprungAb = t + 0.1 end
		if i == 1 and h.nr == 3 then salve(b, 10) end -- zu seiner eigenen Geste knallt es noch einmal
	end
	-- Freudensprung: Die Figur ist verankert, darum sagt die Ehrung der Bewegung (Regung.luau) selbst, wann die Füße in der Luft sind
	local k = (t - h.sprungAb) / SPRUNG_SEK
	if k >= 0 and k < 1 then
		local r = Regung.von(h.figur)
		if not h.hoch and r then
			h.hoch = true
			r.bodenAb, r.inLuft, r.fall = math.huge, true, 0
			r.stauchV += 1.2
		end
		h.wurzel.CFrame = h.stand + V(0, 4 * SPRUNG_HOCH * k * (1 - k), 0)
	elseif h.hoch then
		h.hoch = false
		h.wurzel.CFrame = h.stand
		local r = Regung.von(h.figur)
		if r then
			r.inLuft = false
			r.stauchV -= 2.6
		end
	end
end

-- Kamera, Sprünge und Lichtkegel. true = die Kamera gehört gerade der Ehrung
function S.bild(cam: Camera, _dt: number): boolean
	local b = lauf
	if not b or not b.kamera then return false end
	local t = os.clock()
	local seit = if b.offenAb > 0 then t - b.offenAb else 0
	if b.offenAb > 0 then
		for i, h in b.helden do
			if not h.da and seit >= h.ab then auftritt(b, h, i) end
			if h.da then bewegen(b, h, i, seit, t) end
		end
	end
	for _, s in b.strahlen do s.ende.Position = s.fuss + V(math.sin(t * 0.9 + s.saat) * 4.5, 0, math.cos(t * 0.7 + s.saat) * 2) end
	-- Ruhige Fahrt: seitlich und tief beginnen, im Bogen vor den Sieger, dabei näher und höher
	local k = math.clamp(seit / (S.SEK - S.AUF + 0.4), 0, 1)
	k = k * k * (3 - 2 * k)
	local w = 0.62 - 0.74 * k
	local r = 17 - 3.5 * k + b.fern
	local ort = S.ORT + V(math.sin(w) * r, 3 + 3 * k, -math.cos(w) * r)
	local vp = cam.ViewportSize
	local seite = if vp and vp.Y > 1 then vp.X / vp.Y else 1.78
	cam.CameraType = Enum.CameraType.Scriptable
	-- schmale Bildschirme (Tablet, Handy hochkant): so weit öffnen, dass alle ins Bild passen
	cam.FieldOfView = math.clamp(math.deg(2 * math.atan(b.halb / (12.8 + b.fern) / seite)), 50, 115)
	cam.CFrame = CFrame.lookAt(ort, S.ORT + V(0.8 - 0.8 * k, b.blick - 0.6 + 0.6 * k, 0))
	return true
end

return S
