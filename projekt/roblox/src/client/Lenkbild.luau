--!strict
-- Raketenkrieg: die eigene Rakete lenken. Nach dem Kauf sitzt die Kamera hinter der Rakete; Maus, Stick, Tasten oder Finger schieben den Zielpunkt
-- über die Gegner-Basis. Von hier geht nur die gewünschte Richtung an den Server (Raketen.lenken); Bahn, Treffer und Schaden rechnet er allein.
-- Die eigene Figur steht so lange still und bleibt verwundbar: Ihr Leben ist zu sehen, ein Treffer warnt, F lässt die Rakete sofort los.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local D: any = require(RS.Shared.Daten)
local RkAlle = require(RS.Shared.RkAlle)
local RD: any = require(RS.Shared.RaketenDaten)
local R = require(RS.Shared.Regeln)
local Netz = require(RS.Shared.Netz)
local Glas = require(script.Parent.Glas)
local Werk = require(script.Parent.Werk)
local Ton = require(script.Parent.Ton)
local Text = require(script.Parent.Text)
local Leistung = require(script.Parent.Leistung)
local Raketenbild = require(script.Parent.Raketenbild)
local Vollbild = require(script.Parent.Vollbild)

local L = {}
L.an = false -- die Kamera gehört gerade der Rakete
L.beiWechsel = {} :: { () -> () } -- wer sich danach richtet (Basismenue.luau)
local neu, rund = Werk.neu, Werk.rund
local rgb = Color3.fromRGB
local WEISS, ROT, GRUEN, GELB = Werk.WEISS, Glas.AKZENT, Werk.GRUEN, Glas.ACHTUNG
local KERN = RD.KERNBREITE / D.MASS / 2 -- so nah am Mittelpunkt zählt ein Treffer voll
local spieler = Players.LocalPlayer
local Aktion = Netz.holen("Aktion")
local Gui: any = nil
L.MAUS, L.FINGER, L.VOR = 0.075, 0.15, 24 -- Studs je Bildpunkt; so weit darf das Fadenkreuz dem Zielpunkt höchstens vorauseilen

type Flug = {
	salve: any, nr: number, ab: number, weg: Vector3, kern: Vector3, soll: Vector3?, beruehrt: boolean, sendAb: number, x: number, z: number, stoer: number, zug: Vector3, frei: boolean,
	blick: Vector3?, letzt: number, p1: Vector3?, pos: Vector3, neben: Vector3, aus: { ab: number, sek: number, ort: Vector3?, knall: number, weg: boolean? }?, treffer: number, vorher: CFrame?, ruhig: boolean, fuehrt: any,
}
local flug: Flug? = nil
local tasten: { [Enum.KeyCode]: boolean } = {}
local stick = Vector2.zero
local mausweg = Vector2.zero -- gesammelte Wege von Maus oder Finger seit dem letzten Bild
local finger: InputObject? = nil
local fingerOrt = Vector2.zero
local male = 0 -- so oft schon gelenkt (danach braucht es den Hinweis nicht mehr)
local bild: any = nil

-- ---------- Anzeige ----------
local function schrift(eltern: Instance, name: string, pos: UDim2, gr: UDim2, hoch: number, farbe: Color3?, links: boolean?): any
	local l = Werk.text(eltern, "", pos, gr, hoch, farbe, 5, links)
	l.Name = name
	l.TextStrokeTransparency = 0.45
	return l
end
local function winkel(eltern: Instance, seite: number, dick: number, farbe: Color3): { any } -- vier Ecken um ein Ziel
	local l = {}
	for i = 0, 3 do
		local x, y = i % 2, i // 2
		for q = 0, 1 do
			table.insert(l, neu("Frame", { Name = "Ecke", BackgroundColor3 = farbe, BorderSizePixel = 0, AnchorPoint = Vector2.new(x, y), Position = UDim2.fromScale(x, y),
				Size = if q == 0 then UDim2.new(seite, 0, 0, dick) else UDim2.new(0, dick, seite, 0), ZIndex = 4 }, eltern))
		end
	end
	return l
end
-- Dunkles Schild hinter einer Schrift, die über der Landschaft steht: so breit wie der Text
local function schild(l: any, hoch: number)
	local eng = l:FindFirstChildOfClass("UITextSizeConstraint")
	if eng then eng:Destroy() end
	l.TextScaled, l.TextWrapped, l.TextSize = false, false, hoch -- einpassen und mitwachsen zugleich geht nicht
	l.AutomaticSize = Enum.AutomaticSize.X
	l.Size = UDim2.new(0, 0, 0, l.Size.Y.Offset)
	l.BackgroundTransparency, l.BackgroundColor3 = 0.3, Werk.BG
	rund(l, 8)
	neu("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) }, l)
end
local function bauen(): any
	local b: any = {}
	local sg = neu("ScreenGui", { AutoLocalize = false, Name = "Lenken", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 7, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	b.sg = sg
	b.wind = {}
	for i = 1, 14 do
		b.wind[i] = { f = neu("Frame", { Name = "Wind", BackgroundColor3 = WEISS, BackgroundTransparency = 1, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(70, 2) }, sg), w = i / 14 * 6.283, x = (i * 0.37) % 1 }
	end
	b.rauschen = {}
	for i = 1, 9 do b.rauschen[i] = neu("Frame", { Name = "Rauschen", BackgroundColor3 = if i % 3 == 0 then ROT else WEISS, BorderSizePixel = 0, Visible = false, ZIndex = 2 }, sg) end
	-- Ziel: Ecken um den Zielpunkt, daneben, was dort steht; kleiner Ring = wohin man gerade zeigt
	b.ziel = neu("Frame", { Name = "Ziel", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(74, 74), ZIndex = 4 }, sg)
	b.ecken = winkel(b.ziel, 0.3, 3, ROT)
	b.weit = schrift(b.ziel, "Weit", UDim2.new(1, 10, 0.5, -14), UDim2.fromOffset(190, 28), 20, WEISS, true)
	schild(b.weit, 20)
	b.kreuz = neu("Frame", { Name = "Kreuz", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(18, 18), ZIndex = 5 }, sg)
	Glas.ring(b.kreuz, 2.5, WEISS)
	-- Oben: welche Rakete, wie lange noch
	b.oben = neu("Frame", { Name = "Rakete", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(290, 58), ZIndex = 3 }, sg)
	Glas.tafel(b.oben, 12, ROT)
	b.name = schrift(b.oben, "Name", UDim2.fromOffset(14, 7), UDim2.new(1, -110, 0, 26), 20, WEISS, true)
	b.zeit = schrift(b.oben, "Zeit", UDim2.new(1, -92, 0, 5), UDim2.fromOffset(78, 30), 26, WEISS)
	b.zeit.TextXAlignment = Enum.TextXAlignment.Right
	b.zeit:SetAttribute("Fest", true)
	local _, f = Werk.balken(b.oben, UDim2.fromOffset(14, 40), UDim2.new(1, -28, 0, 8), 1, ROT, 5)
	b.fuell = f
	b.stoer = schrift(sg, "Stoerung", UDim2.new(0.5, -170, 0, 78), UDim2.fromOffset(340, 24), 18, GELB)
	b.stoer.Text = "Raketenabwehr stört die Lenkung!"
	b.stoer.AnchorPoint = Vector2.new(0.5, 0)
	schild(b.stoer, 18)
	b.tipp = schrift(sg, "Tipp", UDim2.new(0.5, -210, 0.72, 0), UDim2.fromOffset(420, 28), 19, WEISS)
	b.tipp.Text = "Zieh das Ziel auf den Kern!"
	b.tipp.AnchorPoint, b.tipp.Position = Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.72)
	schild(b.tipp, 19)
	-- Unten links: die eigene Figur
	b.figur = neu("Frame", { Name = "Figur", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -12), Size = UDim2.fromOffset(218, 46), ZIndex = 3 }, sg)
	b.figurRand = Glas.tafel(b.figur, 12)
	local kopf = neu("Frame", { Name = "Kopf", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 7), Size = UDim2.fromOffset(32, 32), ZIndex = 4 }, b.figur)
	b.kopf = Glas.symbol(kopf, "kopf", 28, WEISS, 4)
	b.leben = schrift(b.figur, "Leben", UDim2.fromOffset(50, 5), UDim2.new(1, -62, 0, 18), 14, WEISS, true)
	b.leben.Text = "Deine Figur in der Basis"
	local _, h = Werk.balken(b.figur, UDim2.fromOffset(50, 28), UDim2.new(1, -62, 0, 9), 1, GRUEN, 5)
	b.hp = h
	b.urteil = schrift(sg, "Urteil", UDim2.new(0.5, -260, 0.2, 0), UDim2.fromOffset(520, 40), 32, WEISS)
	b.urteil.AnchorPoint, b.urteil.Position = Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.2)
	schild(b.urteil, 32)
	b.warn = schrift(sg, "Warnung", UDim2.new(0.5, -260, 0.3, 0), UDim2.fromOffset(520, 34), 26, rgb(255, 120, 110))
	b.warn.Text = "DEINE FIGUR WIRD GETROFFEN!"
	b.warn.Visible = false
	b.warn.AnchorPoint, b.warn.Position = Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.3)
	schild(b.warn, 26)
	b.rot = neu("Frame", { Name = "Rot", BackgroundColor3 = rgb(255, 30, 20), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 1 }, sg) -- unter den Anzeigen: Sie bleiben lesbar
	-- Loslassen
	b.los = neu("TextButton", { Name = "Loslassen", Text = "", AutoButtonColor = true, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -12), Size = UDim2.fromOffset(206, 46), ZIndex = 8 }, sg)
	b.los.BackgroundColor3 = Glas.GRUND
	Glas.tafel(b.los, 12, ROT, 0.25)
	b.taste = schrift(b.los, "Taste", UDim2.fromOffset(10, 9), UDim2.fromOffset(28, 28), 17, WEISS)
	b.taste.BackgroundTransparency, b.taste.BackgroundColor3 = 0, ROT
	b.taste.ZIndex = 9
	b.taste:SetAttribute("Fest", true)
	rund(b.taste, 6)
	b.losText = schrift(b.los, "Wort", UDim2.fromOffset(46, 6), UDim2.new(1, -56, 1, -12), 16, WEISS, true)
	b.losText.ZIndex = 9
	b.losText.Text = "Loslassen (nur 60 % Wirkung)"
	b.los.Activated:Connect(function() L.loslassen() end)
	b.knall = neu("Frame", { Name = "Knall", BackgroundColor3 = rgb(255, 226, 170), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 20 }, sg)
	b.dunkel = neu("Frame", { Name = "Dunkel", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 21 }, sg)
	for _, o in { b.rot, b.knall, b.dunkel } do Vollbild.flaeche(o) end -- auch neben der Aussparung eines Handys
	sg.Parent = (spieler :: any):WaitForChild("PlayerGui")
	Text.beobachten(sg)
	return b
end
local function anordnen(b: any, g: Vector2)
	if b.gr == g then return end
	b.gr = g
	local touch, klein = Gui.touch == true, g.Y < 560
	b.oben.Position = UDim2.new(0.5, 0, 0, if klein then 8 else 14)
	b.stoer.Position = UDim2.new(0.5, 0, 0, if klein then 72 else 80)
	-- Am Handy liegt der Knopf dort, wo sonst FEUER ist: Der Daumen ist schon da
	b.los.Size = UDim2.fromOffset(if touch then 190 else 230, if touch then 58 else 46)
	b.los.Position = UDim2.new(1, if touch then -26 else -16, 1, if touch then -26 else -12)
	b.taste.Visible = not touch
	b.losText.Position = UDim2.fromOffset(if touch then 14 else 46, 6)
	b.losText.Size = UDim2.new(1, if touch then -28 else -56, 1, -12)
end

-- ---------- Beginn und Ende ----------
-- Laufen aus (der Stick und WASD gehören der Rakete); das Handy blendet dabei seinen Laufknopf aus
local function laufen(an: boolean)
	pcall(function()
		local ps: any = spieler:FindFirstChild("PlayerScripts")
		local m: any = ps and ps:FindFirstChild("PlayerModule")
		if not m then return end
		local holen: any = require
		local c = holen(m):GetControls()
		if an then c:Enable() else c:Disable() end
	end)
end
local function anzeige(an: boolean)
	local hud = Gui.schrottText and Gui.schrottText.Parent
	if hud then hud.Visible = not an and not Gui.menuOffen end
	if bild then bild.sg.Enabled = an end
	for _, f in L.beiWechsel do f() end
end
local function schluss(cam: Camera?)
	local f = flug
	if not f then return end
	flug = nil
	L.an = false
	laufen(true)
	anzeige(false)
	finger = nil
	local kam = workspace.CurrentCamera
	if kam then kam.FieldOfView = 80 end -- SICHT in Main.client
	local c, hum = spieler.Character, nil
	hum = c and c:FindFirstChildOfClass("Humanoid")
	if cam and f.vorher and hum and hum.Health > 0 then
		cam.CameraType = Enum.CameraType.Custom
		cam.CameraSubject = hum
		cam.CFrame = f.vorher
	end
	pcall(function() UIS.MouseBehavior = Enum.MouseBehavior.Default end) -- in der Ich-Sicht nimmt Roblox die Maus im nächsten Bild selbst wieder
	if bild then
		bild.sg.Enabled = true -- nur noch zum Aufhellen
		bild.dunkel.BackgroundTransparency = 0
		for _, k in bild.sg:GetChildren() do
			if k:IsA("GuiObject") and k ~= bild.dunkel then k.Visible = false end
		end
		Werk.tween(bild.dunkel, 0.28, { BackgroundTransparency = 1 })
		task.delay(0.3, function()
			if not flug and bild then bild.sg.Enabled = false end
		end)
	end
end
L.schluss = schluss

-- e: Nachricht „rkStart“ der ersten Rakete einer eigenen Salve
local function beginn(e: any)
	if (flug and not flug.aus) or e.lenk ~= spieler.UserId or typeof(e.p0) ~= "Vector3" or typeof(e.p1) ~= "Vector3" or not Gui.stand or not Gui.stand.rk then return end
	local cam = workspace.CurrentCamera
	local c = spieler.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if not cam or not hum or hum.Health <= 0 then return end
	local zuvor = if flug then flug.vorher else nil -- die vorige blendet gerade noch aus: Der Blick der Figur ist der von davor
	bild = bild or bauen()
	local ruhig = false
	pcall(function() ruhig = GuiService.ReducedMotionEnabled == true end)
	local nach = tonumber(e.nach) or 0
	local B = RD.BASEN[nach + 1]
	local m = D.RAKETENKARTE
	local kern = if Gui.stand.alle then RkAlle.ORTE[nach + 1].pos else Vector3.new(B.x / D.MASS - m.w / 2, 0, B.y / D.MASS - m.h / 2)
	local jetzt = os.clock()
	flug = { salve = e.salve, nr = e.art, ab = jetzt, weg = Vector3.new(kern.X - e.p0.X, 0, kern.Z - e.p0.Z).Unit, kern = kern, soll = nil, beruehrt = false, sendAb = 0, x = 0, z = 0, stoer = 0, zug = Vector3.zero, frei = false,
		blick = nil, letzt = jetzt, p1 = nil, pos = e.p0, aus = nil, treffer = -9, neben = Vector3.zero, vorher = zuvor or cam.CFrame, ruhig = ruhig, fuehrt = e.id } :: any
	L.an = true
	male += 1
	stick, mausweg = Vector2.zero, Vector2.zero
	table.clear(tasten)
	laufen(false)
	for _, k in bild.sg:GetChildren() do
		if k:IsA("GuiObject") then k.Visible = true end
	end
	for _, f in bild.rauschen do f.Visible = false end
	bild.warn.Visible, bild.stoer.Visible, bild.urteil.Visible = false, false, false
	bild.name.Text = RD.RAKETEN[e.art].n
	bild.tipp.Visible = male <= 3
	bild.taste.Text = if Gui.eingabe() == "pad" then "B" else "F"
	bild.knall.BackgroundTransparency = 1
	bild.dunkel.BackgroundTransparency = 0.05
	Werk.tween(bild.dunkel, 0.3, { BackgroundTransparency = 1 })
	bild.gr = nil
	anzeige(true)
end

function L.loslassen()
	local f = flug
	if not f or f.aus or f.frei then return end
	f.frei = true
	Aktion:FireServer("rkLenk", false)
	f.aus = { ab = os.clock(), sek = 0.12, ort = nil, knall = 0 }
end

-- Tasten, solange gelenkt wird. true = gehört der Rakete (auch Feuern, Nachladen und Springen tun dann nichts)
function L.taste(ein: InputObject): boolean
	if not flug or UIS:GetFocusedTextBox() then return false end -- (im Chat ist ein „f“ nur ein Buchstabe)
	local k = ein.KeyCode
	if k == Enum.KeyCode.F or k == Enum.KeyCode.ButtonB then L.loslassen() end
	tasten[k] = true
	return k ~= Enum.KeyCode.M and k ~= Enum.KeyCode.DPadUp and k ~= Enum.KeyCode.Tab
end
UIS.InputEnded:Connect(function(ein: InputObject)
	tasten[ein.KeyCode] = nil
	if ein == finger then finger = nil end
	if ein.KeyCode == Enum.KeyCode.Thumbstick1 or ein.KeyCode == Enum.KeyCode.Thumbstick2 then stick = Vector2.zero end
end)
UIS.InputBegan:Connect(function(ein: InputObject, verarbeitet: boolean)
	if flug and not finger and not verarbeitet and ein.UserInputType == Enum.UserInputType.Touch then finger, fingerOrt = ein, Vector2.new(ein.Position.X, ein.Position.Y) end
end)
UIS.InputChanged:Connect(function(ein: InputObject)
	if not flug then return end
	if ein == finger then
		local p = Vector2.new(ein.Position.X, ein.Position.Y)
		mausweg += (p - fingerOrt) * (L.FINGER / L.MAUS)
		fingerOrt = p
	elseif ein.UserInputType == Enum.UserInputType.MouseMovement then
		mausweg += Vector2.new(ein.Delta.X, ein.Delta.Y)
	elseif ein.KeyCode == Enum.KeyCode.Thumbstick1 or ein.KeyCode == Enum.KeyCode.Thumbstick2 then
		local p = Vector2.new(ein.Position.X, -ein.Position.Y)
		stick = if p.Magnitude > 0.18 then p else Vector2.zero
	end
end)

-- ---------- Jedes Bild ----------
local function gehalten(a: Enum.KeyCode, b: Enum.KeyCode): number
	return if tasten[a] or tasten[b] then 1 else 0
end
-- Was der Spieler will, als Richtung auf dem Boden (höchstens 1 lang); dazu zieht das Fadenkreuz mit
local function lenken(f: Flug, p1: Vector3, dt: number, jetzt: number)
	local vor, rechts = f.weg, Vector3.new(-f.weg.Z, 0, f.weg.X)
	local s = stick + Vector2.new(gehalten(Enum.KeyCode.D, Enum.KeyCode.Right) - gehalten(Enum.KeyCode.A, Enum.KeyCode.Left), gehalten(Enum.KeyCode.S, Enum.KeyCode.Down) - gehalten(Enum.KeyCode.W, Enum.KeyCode.Up))
	local soll: Vector3 = f.soll or p1
	if s.Magnitude > 0 then
		if s.Magnitude > 1 then s = s.Unit end
		soll = p1 + (rechts * s.X - vor * s.Y) * 9
		f.beruehrt = true
	elseif mausweg.Magnitude > 0 then
		soll += (rechts * mausweg.X - vor * mausweg.Y) * L.MAUS
		f.beruehrt = true
	end
	mausweg = Vector2.zero
	soll += f.zug * dt -- die Störung zieht auch am Fadenkreuz: Wer nichts tut, treibt ab
	local ab = Vector3.new(soll.X - p1.X, 0, soll.Z - p1.Z)
	if ab.Magnitude > L.VOR then ab = ab.Unit * L.VOR end
	soll = R.rkFeld(p1 + ab, f.kern, Vector3.new(1e4, 0, 1e4))
	f.soll = soll
	local w = Vector3.new(soll.X - p1.X, 0, soll.Z - p1.Z) / 5
	if w.Magnitude > 1 then w = w.Unit end
	if not f.beruehrt then w = Vector3.zero end
	-- an den Server: höchstens 15-mal je Sekunde, ohne Änderung nur als Lebenszeichen
	if jetzt >= f.sendAb and (math.abs(w.X - f.x) + math.abs(w.Z - f.z) > 0.03 or jetzt >= f.sendAb + 0.35) then
		f.sendAb, f.x, f.z = jetzt + R.RK_LENK.takt, w.X, w.Z
		Aktion:FireServer("rkLenk", math.floor(w.X * 1000 + 0.5) / 1000, math.floor(w.Z * 1000 + 0.5) / 1000)
	end
end

-- Die erste Rakete der Salve, die noch fliegt: Sie führt
local function vorderste(salve: any): any
	local best: any = nil
	for _, r in Raketenbild.raketen do
		if r.salve == salve and (best == nil or r.i < best.i) then best = r end
	end
	return best
end
local function punkt(cam: Camera, p: Vector3): (Vector2, boolean)
	local q, da = cam:WorldToViewportPoint(p)
	return Vector2.new(q.X - Vollbild.links, q.Y - Vollbild.oben), da -- die Anzeige beginnt erst neben der Aussparung des Handys
end

-- Wie gut liegt dieser Punkt? (Text und Farbe)
local function guete(f: Flug, p: Vector3): (string, boolean)
	local daneben = math.max(0, Vector3.new(p.X - f.kern.X, 0, p.Z - f.kern.Z).Magnitude - KERN)
	if daneben < 0.3 then return "Volltreffer auf den Kern", true end
	return "Kern: " .. math.ceil(daneben) .. " m daneben", false
end
local function zeichnen(f: Flug, cam: Camera, r: any, t: number, p1: Vector3, jetzt: number)
	local b = bild
	local rest = math.max(0, r.T - t)
	anordnen(b, cam.ViewportSize)
	local zt = string.format("%.1f", rest)
	if b.zt ~= zt then
		b.zt = zt
		b.zeit.Text = string.gsub(zt, "%.", ",") .. " s"
		b.fuell.Size = UDim2.fromScale(math.clamp(rest / r.T, 0, 1), 1)
	end
	local text, gut = guete(f, p1)
	if b.wt ~= text then
		b.wt = text
		b.weit.Text = text
		b.weit.TextColor3 = if gut then GRUEN else WEISS
		for _, e in b.ecken do e.BackgroundColor3 = if gut then GRUEN else ROT end
	end
	local a, da = punkt(cam, p1 + Vector3.new(0, 1, 0))
	b.ziel.Visible = da
	b.ziel.Position = UDim2.fromOffset(a.X, a.Y)
	local s = 60 + 34 * math.min(1, rest / 4) + 5 * math.sin(jetzt * 9)
	b.ziel.Size = UDim2.fromOffset(s, s)
	local c, db = punkt(cam, (f.soll or p1) + Vector3.new(0, 1, 0))
	b.kreuz.Visible = db
	b.kreuz.Position = UDim2.fromOffset(c.X, c.Y)
	-- Störung: das Bild rauscht, das Fadenkreuz zittert
	local stoert = f.stoer > 0 and t > 0.4
	if b.stoer.Visible ~= stoert then b.stoer.Visible = stoert end
	if jetzt > (b.rauschAb or 0) then
		b.rauschAb = jetzt + 0.05
		local wieViel = if not stoert or f.ruhig then 0 else #b.rauschen
		for i, x in b.rauschen do
			local z = i <= wieViel and math.random() < 0.55
			if x.Visible ~= z then x.Visible = z end
			if z then
				x.Position = UDim2.fromScale(math.random() * 0.9 - 0.1, math.random())
				x.Size = UDim2.new(0.1 + math.random() * 0.5, 0, 0, math.random(1, 3))
				x.BackgroundTransparency = 0.62 + math.random() * 0.3
			end
		end
	end
	-- Fahrtwind: Striche jagen vom Ziel nach außen, zum Einschlag hin immer schneller
	local stark = if f.ruhig or Leistung.stufe <= 1 then 0 else math.clamp(t / r.T * 1.3 - 0.2, 0, 1)
	if stark > 0 then
		local g = cam.ViewportSize
		local weit = math.max(g.X, g.Y) * 0.62
		for _, x in b.wind do
			local q = (x.x + jetzt * (0.7 + 1.5 * stark)) % 1
			local d = weit * (0.3 + 0.7 * q * q)
			x.f.Position = UDim2.fromOffset(g.X / 2 - Vollbild.links + math.cos(x.w) * d, g.Y / 2 - Vollbild.oben + math.sin(x.w) * d)
			x.f.Rotation = math.deg(x.w)
			x.f.Size = UDim2.fromOffset(30 + 150 * q * stark, 2)
			x.f.BackgroundTransparency = 1 - 0.34 * stark * math.sin(q * math.pi)
		end
		b.windAn = true
	elseif b.windAn then
		b.windAn = false
		for _, x in b.wind do x.f.BackgroundTransparency = 1 end
	end
	if b.tipp.Visible and t > 3.2 then b.tipp.Visible = false end
	-- Die eigene Figur
	local fig = spieler.Character
	local hum = fig and fig:FindFirstChildOfClass("Humanoid")
	local anteil = if hum then math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1) else 0
	if b.anteil ~= anteil then
		b.anteil = anteil
		b.hp.Size = UDim2.fromScale(anteil, 1)
		b.hp.BackgroundColor3 = if anteil > 0.5 then GRUEN elseif anteil > 0.25 then GELB else ROT
		Glas.stufe(b.kopf, if anteil <= 0 then 3 elseif anteil < 0.3 then 2 elseif anteil < 0.65 then 1 else 0)
	end
	local getroffen = jetzt - f.treffer < 1.6
	if b.warn.Visible ~= getroffen then
		b.warn.Visible = getroffen
		b.figurRand.Color = if getroffen then ROT else WEISS
	end
	b.rot.BackgroundTransparency = if jetzt - f.treffer < 0.5 then 0.62 + 0.76 * (jetzt - f.treffer) else 1
end

-- Ruft Main.client jedes Bild nach der eigenen Kamera. true = die Rakete hat die Kamera
function L.kamera(cam: Camera, dt: number): boolean
	local f = flug
	if not f then return false end
	local jetzt = os.clock()
	local fig = spieler.Character
	local hum = fig and fig:FindFirstChildOfClass("Humanoid")
	local s = Gui.stand
	if not hum or hum.Health <= 0 or not s or s.modus ~= "rk" or s.phase ~= "spiel" then
		schluss(cam) -- tot oder das Match ist aus: Die Kamera gehört sofort wieder der Figur oder, ohne Figur, dem Ablauf in Main.client
		return false
	end
	if Gui.menuOffen then
		L.loslassen()
		if f.aus then f.aus.sek = math.min(f.aus.sek, jetzt - f.aus.ab + 0.12) end -- auch das Einschlagbild macht dem Menü gleich Platz
	end
	cam.CameraType = Enum.CameraType.Scriptable
	if not Gui.touch then pcall(function() UIS.MouseBehavior = Enum.MouseBehavior.LockCenter end) end
	local aus = f.aus
	local wackel = 0
	if aus then
		local t = jetzt - aus.ab
		if t >= aus.sek then
			schluss(cam)
			return false
		end
		if aus.ort then
			if bild.kreuz.Visible or bild.los.Visible then -- gelandet: Was zum Zielen da war, verschwindet; stehen bleibt, wie gut es war
				for _, o in { bild.kreuz, bild.los, bild.stoer, bild.tipp } do o.Visible = false end
				for _, o in bild.rauschen do o.Visible = false end
				for _, o in bild.wind do o.f.BackgroundTransparency = 1 end
				bild.ziel.Visible = false
				local text, gut = guete(f, aus.ort - f.neben) -- wo sie beim Server wirklich einschlug, nicht wo das eigene Bild sie zuletzt sah
				bild.urteil.Text, bild.urteil.TextColor3 = text, if gut then GRUEN else WEISS
				bild.urteil.Visible = not aus.weg
				bild.zeit.Text = ""
				bild.zt = nil
			end
			-- Einschlag: ein Schlag ins Bild, dann von schräg oben auf das, was übrig ist
			local von = aus.ort - f.weg * (30 + 6 * t) + Vector3.new(0, 25 + 5 * t, 0)
			wackel = if f.ruhig then 0 else aus.knall * math.exp(-t * 4)
			cam.CFrame = CFrame.lookAt(von, aus.ort + Vector3.new(0, 4, 0)) * CFrame.Angles(math.sin(jetzt * 71) * 0.03 * wackel, math.sin(jetzt * 59) * 0.03 * wackel, math.sin(jetzt * 47) * 0.02 * wackel)
			cam.Focus = CFrame.new(aus.ort)
			cam.FieldOfView = 74
			bild.knall.BackgroundTransparency = if f.ruhig then 1 else math.clamp(0.08 + t * 2.4, 0, 1)
		end
		bild.dunkel.BackgroundTransparency = math.clamp((aus.sek - t) / 0.12, 0, 1)
		return true
	end
	local r = vorderste(f.salve)
	if not r then
		if jetzt - f.letzt > 1.2 then f.aus = { ab = jetzt, sek = 0.12, ort = nil, knall = 0 } end -- die Nachricht vom Ende kam nie an
		return true
	end
	f.letzt, f.fuehrt = jetzt, r.id
	r.immer = true
	-- Genau die Zeit, zu der Raketenbild sie in diesem Bild hingestellt hat, sonst zitterte sie vor der Kamera; ihr Kringeln (Heuler) macht die Kamera nicht mit
	local t = if r.bildAb > 0 then r.bildAb - r.start else jetzt - r.start
	local kringel = r.kreisen
	r.kreisen = 0
	local pos, q = Raketenbild.ort(r, math.max(0, t))
	r.kreisen = kringel
	local p1: Vector3 = r.p1 - r.neben
	f.pos, f.p1, f.neben = pos, p1, r.neben
	if not f.frei then lenken(f, p1, dt, jetzt) end
	-- Kamera hinter und über der Rakete; beim Aufstieg blickt sie übers Feld, dann senkt sich der Blick auf das Ziel
	local zu = p1 - pos
	local hin = if zu.Magnitude > 0.5 then zu.Unit else -Vector3.yAxis
	local rest = r.T - t
	local x = math.clamp(q / 0.4, 0, 1)
	x = x * x * (3 - 2 * x)
	local wunsch = (f.weg + Vector3.new(0, 0.1, 0)):Lerp(hin, x)
	local blick: Vector3 = f.blick or wunsch
	blick = blick:Lerp(wunsch, 1 - math.exp(-7 * dt))
	blick = if blick.Magnitude > 0.05 then blick.Unit else wunsch.Unit
	f.blick = blick
	local lang = r.art.lang or 6
	local nah = math.clamp(rest / 0.9, 0, 1) -- zuletzt rückt sie an die Rakete heran
	local abstand = (lang * 0.9 + 9) * (0.45 + 0.55 * nah)
	local von = pos - blick * abstand + Vector3.new(0, abstand * (0.42 - 0.1 * x), 0)
	-- im Aufstieg etwas zur Seite: Sonst steht der Startturm vor der Kamera
	von += Vector3.new(-f.weg.Z, 0, f.weg.X) * (4 * (1 - x))
	if von.Y < 5 then von = Vector3.new(von.X, 5, von.Z) end
	local ziel = von + blick * 60
	ziel = ziel:Lerp(p1, x * 0.75)
	wackel = if f.ruhig then 0 else 0.0035 + 0.006 * (1 - math.clamp(t / 1.2, 0, 1)) + 0.008 * math.clamp(1 - rest / 1.6, 0, 1) + 0.004 * f.stoer
	cam.CFrame = CFrame.lookAt(von, ziel) * CFrame.Angles(math.sin(jetzt * 43) * wackel, math.sin(jetzt * 37 + 1) * wackel, math.sin(jetzt * 29) * wackel + math.clamp(-(f.x * -f.weg.Z + f.z * f.weg.X), -1, 1) * 0.07)
	cam.Focus = CFrame.new(if q > 0.25 then p1 else pos)
	cam.FieldOfView = 70 + 14 * math.clamp(1 - rest / r.T, 0, 1)
	zeichnen(f, cam, r, t, p1, jetzt)
	return true
end

-- ---------- Nachrichten ----------
Netz.holen("Effekt").OnClientEvent:Connect(function(art: any, e: any)
	if type(e) ~= "table" then return end
	if art == "rkZiel" then
		Raketenbild.ziel(e)
		local f = flug
		if f and f.salve == e.salve then
			f.stoer = tonumber(e.st) or 0
			f.zug = if typeof(e.zug) == "Vector3" then e.zug else Vector3.zero
		end
		return
	elseif art == "rkStart" then
		if e.lenk ~= nil and (tonumber(e.i) or 0) == 0 then beginn(e) end
		return
	end
	local f = flug
	if art == "rkFrei" and e.nr then -- gekauft, während schon eine andere gelenkt wird, oder ohne Figur: Diese fliegt von Anfang an allein
		Gui.meldung(RD.RAKETEN[e.nr].n .. " fliegt allein weiter, 60 % Wirkung", false)
		return
	end
	if not f then return end
	if art == "schaden" then
		f.treffer = os.clock()
	elseif art == "rkFrei" and e.salve == f.salve then
		if e.allein and e.grund ~= "tot" then Gui.meldung(RD.RAKETEN[f.nr].n .. " fliegt allein weiter, 60 % Wirkung", false) end
		if f.aus then return end
		f.frei = true
		f.aus = { ab = os.clock(), sek = 0.12, ort = nil, knall = 0 }
	elseif (art == "rkEinschlag" or art == "rkWeg") and not f.aus then
		-- Raketenbild räumt seine Rakete selbst weg (in welcher Reihenfolge, steht nicht fest); darum zählt der Ort
		local r = Raketenbild.raketen[e.id]
		if (r and r.salve == f.salve or f.fuehrt == e.id) and typeof(e.pos) == "Vector3" then
			local mehr = 0
			for id, q in Raketenbild.raketen do
				if q.salve == f.salve and id ~= e.id then mehr += 1 end
			end
			if art == "rkWeg" and mehr > 0 then return end -- abgeschossen, aber die nächste der Salve übernimmt
			local gross = math.clamp((RD.RAKETEN[f.nr].r or 300) / 300, 0.6, 1.6)
			f.aus = { ab = os.clock(), sek = (if f.nr == 5 then 1.5 else 0.95) + math.min(1, mehr * 0.2), ort = e.pos, knall = gross, weg = art == "rkWeg" }
			Ton.ton("rk_druck", 1, 0.8 * gross)
		end
	end
end)

function L.start(gui: any)
	Gui = gui
end

return L
