--!strict
-- Team-Deathmatch: Bild, Ton, Anzeige und Bedienung zu server/Tdmmehr.luau (Serienlohn, Marken, Sendezone, Verstärker, Kopfgeld, Schlussphase, Spieler des Matches).
-- Welche Funktionen gerufen werden, steht oben in Mehr.luau. Die Gestalten baut Tdmgestalt.luau, die Zahlen stehen in shared/TdmDaten.luau.
-- Der Server stellt unsichtbare Teile in workspace.TdmDinge; hier bekommt jedes seine Gestalt im Ordner „Effekte“ (den übergehen alle Strahlen).
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local T = require(RS.Shared.TdmDaten)
local Netz = require(RS.Shared.Netz)
local Bau = require(RS.Shared.Bau)
local G = require(script.Parent.Tdmgestalt)
local Leistung = require(script.Parent.Leistung)
local Effekte = require(script.Parent.Effekte)
local Ton = require(script.Parent.Ton)
local Hud = require(script.Parent.Hud)
local Glas = require(script.Parent.Glas)
local Ansage = require(script.Parent.Ansage)
local Text = require(script.Parent.Text)
local neu = Hud.neu

local M = {}
M.aus = {} :: { [string]: boolean }
M.gui = nil :: any
M.heim = nil :: Instance? -- PlayerGui
local rgb = Color3.fromRGB
local WEISS, GRAU, ROT, GLUT = rgb(240, 244, 252), rgb(154, 166, 191), Glas.AKZENT, rgb(255, 176, 64)
local FETT, ZAHL = Enum.Font.GothamBold, Enum.Font.GothamBlack

-- ---------- Töne (Nummern: frei/modi/toene-teams.md) ----------
local TOENE: { [string]: any } = {
	tdm_drohne = { id = { 9118377474 }, laut = 1.1, ersatz = { "laden", 0.7, 0.6 } }, -- Servo: hebt ab
	tdm_summ = { id = { 9125674129 }, hoehe = 1.25, laut = 0.8, ersatz = { "laden", 0.5, 0.2 } }, -- leises Brummen, läuft mit
	tdm_kaputt = { id = { 9116279561 }, laut = 1.2, ersatz = { "treffer", 0.7, 0.6 } }, -- Kurzschluss
	tdm_waechter = { id = { 9116335036 }, hoehe = 1.55, laut = 0.6, ersatz = { "schuss", 1.7, 0.5 } },
	tdm_kuppel = { id = { 9119651814 }, hoehe = 0.6, laut = 1.2, ersatz = { "treffer", 0.45 } },
	tdm_kuppelAus = { id = { 9117872331 }, laut = 1.4, ersatz = { "treffer", 0.35 } },
	tdm_ziel = { id = { 9125404340 }, laut = 1.3, ersatz = { "knall", 0.4, 0.5 } }, -- ferner Schlag: Der Strahl lädt
	tdm_strahl = { id = { 9119661511 }, laut = 1.6, ersatz = { "knall", 0.5 } }, -- tiefer Schlag
	tdm_marke = { id = { 9126073011 }, hoehe = 1.12, laut = 0.8, ersatz = { "treffer", 1.5, 0.7 } },
	tdm_schub = { id = { 9125446879 }, ersatz = { "treffer", 1.2 } },
	tdm_funk = { id = { 9125540237 }, ersatz = { "knopf", 1.3, 0.6 } }, -- Funkgerät meldet sich
	tdm_mast = { id = { 9118981164 }, laut = 1.1, ersatz = { "laden", 0.5, 0.6 } }, -- Schüsseln klappen auf
	tdm_wahl = { id = { 9119717529 }, hoehe = 1.3, laut = 0.8, ersatz = { "knopf", 1.4, 0.6 } },
}
local TONNAMEN: { string } = {}
for name, e in TOENE do
	if not Ton.NEU[name] then Ton.NEU[name] = e end
	table.insert(TONNAMEN, name)
end
local toeneDa = false
local function ton(name: string, laut: number?, tempo: number?, ort: Vector3?, weit: number?) Ton.ton(name, tempo, laut, ort, weit) end

-- ---------- Zustand ----------
type Ding = { teil: BasePart, art: string, g: any, seit: number, glatt: Vector3, zeit: number, bereit: boolean?, team: number?, summ: Sound?, naechst: number }
local dinge: { [Instance]: Ding } = {}
local kurz: { { g: any, ort: Vector3, seit: number, dauer: number } } = {} -- Einschläge
local anFiguren: { [Instance]: { panzer: any, gesucht: any, voll: number } } = {}
local s0: any = nil -- letzter Stand
local mehr: any = nil
local an = false
local team: number? = nil
local gewaehlt = 0
local uhren = { tempo = 0, spaeher = 0, schub = 0 }
local panzer = 0
local erklaert: { [string]: boolean } = {}
local ich = Players.LocalPlayer
local function meineId(): number return if ich then ich.UserId else 0 end
local function effekte(): Instance return workspace:FindFirstChild("Effekte") or workspace end
local function guete(): number return math.clamp(Leistung.stufe, 1, 3) end
local function bildMass(): (number, number)
	local c = workspace.CurrentCamera
	local v = c and c.ViewportSize
	if v and v.X > 1 then return v.X, v.Y end
	return 1280, 720
end

-- ---------- Anzeige ----------
local gui: ScreenGui = neu("ScreenGui", { AutoLocalize = false, Name = "BlechduellTdm", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 6, Enabled = false })
M.anzeige = gui
local function schrift(eltern: Instance, name: string, gross: number, farbe: Color3, eigenschaften: { [string]: any }, klein: number?): TextLabel
	local l: any = neu("TextLabel", { Name = name, BackgroundTransparency = 1, Text = "", Font = FETT, TextColor3 = farbe, TextStrokeTransparency = 0.6, TextScaled = true })
	neu("UITextSizeConstraint", { MaxTextSize = gross, MinTextSize = klein or 8 }, l)
	for k, v in eigenschaften do l[k] = v end
	l.Parent = eltern
	return l
end
local function setze(l: TextLabel, t: string)
	if l.Text == t or l:GetAttribute("TextDe") == t then return end
	l.Text = t
end
local function fest(l: TextLabel): TextLabel
	l:SetAttribute("Fest", true)
	return l
end -- Namen und Zahlen: nie übersetzen

-- Kleines 3D-Bild (dieselbe Gestalt wie in der Welt) in einem Feld
local FUG = function(g: any, dt: number, jetzt: number, ort: any, x: any?, y: any?) g.bild(dt, jetzt, ort, x, y) end
local function fenster(eltern: Instance, von: Vector3, nach: Vector3, fov: number, z: number?): ViewportFrame
	local vp: ViewportFrame = neu("ViewportFrame", { Name = "Bild", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = rgb(170, 176, 196), LightColor = rgb(255, 248, 236), LightDirection = Vector3.new(-0.5, -1, 0.7), ZIndex = z or 2 }, eltern)
	local kam = Instance.new("Camera")
	kam.FieldOfView = fov
	kam.CFrame = CFrame.lookAt(von, nach)
	kam.Parent = vp
	vp.CurrentCamera = kam
	return vp
end
local function lohnBild(eltern: Instance, nr: number, z: number?): ViewportFrame
	local F = ROT
	local id = T.LOHN[nr].id
	local vp: ViewportFrame
	local o = Vector3.zero
	if id == "drohne" then
		vp = fenster(eltern, Vector3.new(2.6, 2.4, -4.4), Vector3.new(0, 0, 0), 38, z)
		FUG(G.drohne(vp, F, true, 2), 0.016, 0.02, o)
	elseif id == "schild" then
		vp = fenster(eltern, Vector3.new(6, 9, -21), Vector3.new(0, 2.4, 0), 38, z)
		local g = G.schild(vp, F, true, 2)
		FUG(g, 0.016, 0, o, 1)
		FUG(g, 0.016, 1, o, 1)
		for _, t in g.modell:GetChildren() do if t.Name == "Haut" then t:Destroy() end end -- ein Kraftfeld malt Roblox in Bildern nicht
	elseif id == "orbital" then
		vp = fenster(eltern, Vector3.new(4, 17, -24), Vector3.new(0, 4, 0), 46, z)
		FUG(G.warnung(vp, T.ORBITAL.R, 1), 0.016, 0, o, 0.4)
		local g = G.einschlag(vp, 2)
		FUG(g, 0.1, 0, o)
	else
		vp = fenster(eltern, Vector3.new(1.6, 0.9, -4), Vector3.new(0, 0.1, 0), 36, z)
		FUG(G.waechter(vp, F, true, 2), 1, 0.02, o, Vector3.new(0, 0, -1))
	end
	return vp
end
local function kopfBild(eltern: Instance, b: any, nah: boolean?): ViewportFrame
	local vp = fenster(eltern, if nah then Vector3.new(1.5, 4.1, -4.6) else Vector3.new(2.2, 3.7, -6.6), if nah then Vector3.new(0, 3.35, 0) else Vector3.new(0, 2.5, 0), 34)
	local ok, f = pcall(Bau.roboter :: any, { name = "Bild", farbe = b.farbe, akzent = b.akzent, arm = b.arm, hut = b.hut, skin = b.skin, waffe = b.wi, team = true, schlicht = guete() < 3 })
	if ok and f then
		local hum = f:FindFirstChildOfClass("Humanoid")
		if hum then hum:Destroy() end
		if f.PrimaryPart then f.PrimaryPart.Anchored = true end
		f:PivotTo(CFrame.new(0, 2.3, 0))
		f.Parent = vp
	end
	return vp
end

-- Serienlohn: vier Kacheln (antippen setzt ein), darunter der Weg zum nächsten; daneben der Akku aus Marken
local leiste: Frame = neu("Frame", { Name = "Lohn", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1) }, gui)
type Kachel = { b: TextButton, kante: UIStroke, noch: TextLabel, wort: TextLabel, taste: Frame, tasteWort: TextLabel, fuss: Frame, balken: Frame, bild: ViewportFrame?, schleier: Frame }
local kacheln: { Kachel } = {}
local akku: Frame = neu("Frame", { Name = "Akku" }, leiste)
local akkuKante: UIStroke = Glas.tafel(akku, 8, nil, 0.3)
local akkuZellen: { Frame } = {}
local akkuWort: TextLabel = schrift(akku, "Wort", 11, GRAU, { Text = "MARKEN", TextXAlignment = Enum.TextXAlignment.Center })
local chips: Frame = neu("Frame", { Name = "Laufend", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1) }, leiste)
neu("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Bottom }, chips)
type Chip = { f: Frame, wort: TextLabel, zahl: TextLabel }
local chip: { [string]: Chip } = {}
for i, x in { { "tempo", "Tempo", G.SORTENFARBE[1] }, { "panzer", "Panzer", G.SORTENFARBE[2] }, { "spaeher", "Späher", G.SORTENFARBE[4] }, { "schub", "Team-Schub", ROT } } :: { { any } } do
	local f: Frame = neu("Frame", { Name = x[1], Size = UDim2.fromOffset(104, 24), LayoutOrder = i, Visible = false }, chips)
	Glas.tafel(f, 12, x[3], 0.25)
	neu("Frame", { Name = "Farbe", BackgroundColor3 = x[3], BorderSizePixel = 0, Position = UDim2.new(0, 8, 0.24, 0), Size = UDim2.new(0, 3, 0.52, 0) }, f)
	chip[x[1]] = { f = f, wort = schrift(f, "Wort", 12, WEISS, { Text = x[2], Position = UDim2.new(0, 16, 0.14, 0), Size = UDim2.new(1, -50, 0.72, 0), TextXAlignment = Enum.TextXAlignment.Left }),
		zahl = fest(schrift(f, "Zahl", 14, WEISS, { Font = ZAHL, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -9, 0.12, 0), Size = UDim2.new(0, 28, 0.76, 0), TextXAlignment = Enum.TextXAlignment.Right })) }
end

-- Unter dem Punkteband: die Sendezone und wer gesucht wird
local pille: Frame = neu("Frame", { Name = "Zone", AnchorPoint = Vector2.new(0.5, 0), Visible = false }, gui)
local pilleKante: UIStroke = Glas.tafel(pille, 13, nil, 0.24)
local pilleBalken: Frame = neu("Frame", { Name = "Balken", BackgroundColor3 = WEISS, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -3), Size = UDim2.new(0, 0, 0, 3) }, pille)
local pilleBuch: TextLabel = fest(schrift(pille, "Buchstabe", 17, WEISS, { Font = ZAHL, Position = UDim2.new(0, 9, 0.1, 0), Size = UDim2.new(0, 20, 0.74, 0) }))
local pilleWort: TextLabel = schrift(pille, "Wort", 14, WEISS, { Position = UDim2.new(0, 34, 0.14, 0), Size = UDim2.new(1, -78, 0.66, 0), TextXAlignment = Enum.TextXAlignment.Left })
local pilleUhr: TextLabel = fest(schrift(pille, "Uhr", 14, GRAU, { Font = ZAHL, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -11, 0.14, 0), Size = UDim2.new(0, 32, 0.66, 0), TextXAlignment = Enum.TextXAlignment.Right }))
local gsPille: Frame = neu("Frame", { Name = "Gesucht", AnchorPoint = Vector2.new(0.5, 0), Visible = false }, gui)
Glas.tafel(gsPille, 13, ROT, 0.24)
schrift(gsPille, "Wort", 13, rgb(255, 140, 132), { Text = "GESUCHT", Position = UDim2.new(0, 12, 0.16, 0), Size = UDim2.new(0.4, -12, 0.68, 0), TextXAlignment = Enum.TextXAlignment.Left })
local gsName: TextLabel = fest(schrift(gsPille, "Name", 13, WEISS, { Position = UDim2.new(0.42, 0, 0.16, 0), Size = UDim2.new(0.58, -46, 0.68, 0), TextXAlignment = Enum.TextXAlignment.Left }))
local gsUhr: TextLabel = fest(schrift(gsPille, "Uhr", 13, GRAU, { Font = ZAHL, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -11, 0.16, 0), Size = UDim2.new(0, 28, 0.68, 0), TextXAlignment = Enum.TextXAlignment.Right }))

-- Wo die Zone ist: ein Zeichen, das man auch durch Mauern sieht. Es hängt am unsichtbaren Teil des Servers
local zeiger: BillboardGui = neu("BillboardGui", { AutoLocalize = false, Name = "TdmZeiger", Size = UDim2.fromOffset(44, 58), StudsOffsetWorldSpace = Vector3.new(0, T.ZONE.HOCH + 4.4, 0), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 1e5, Enabled = false })
local zeigerFeld: Frame = neu("Frame", { Name = "Feld", Size = UDim2.fromOffset(38, 38), Position = UDim2.fromOffset(3, 0) }, zeiger)
local zeigerKante: UIStroke = Glas.tafel(zeigerFeld, nil, nil, 0.3)
zeigerKante.Thickness = 2.4
local zeigerBuch: TextLabel = fest(schrift(zeigerFeld, "Buchstabe", 22, WEISS, { Font = ZAHL, Position = UDim2.fromScale(0.2, 0.18), Size = UDim2.fromScale(0.6, 0.64) }))
local zeigerWeit: TextLabel = fest(schrift(zeiger, "Weit", 12, WEISS, { Position = UDim2.fromOffset(0, 41), Size = UDim2.fromOffset(44, 15) }))

-- Hilfe beim Zielen mit dem Orbitalschlag
local zielWort: TextLabel = schrift(gui, "Zielen", 17, WEISS, { AnchorPoint = Vector2.new(0.5, 0), Visible = false, TextStrokeTransparency = 0.35 })

-- Handy: ein eigener Knopf an der Stelle, die der Raketenkrieg für „NUTZEN“ hat; nur zu sehen, wenn es etwas einzusetzen gibt
local handy: TextButton? = nil
local handyBild: ViewportFrame? = nil
local handyNr = 0

local function klein(): boolean return Hud.klein == true end
-- am Handy weichen Ansagen und Meldungen dem aus (Hud.frei)
local steckbrief: Frame? = nil
local function hier(o: any, f: () -> (number, number, number, number)): () -> (number?, number, number, number)
	return function(): (number?, number, number, number)
		if gui.Parent == nil or not gui.Enabled or not o.Visible then return nil, 0, 0, 0 end
		return f()
	end
end
local function platz(o: GuiObject): (number, number, number, number)
	local b, h = bildMass()
	local w, z = o.Size.X.Offset, o.Size.Y.Offset
	local x, y = o.Position.X.Scale * b + o.Position.X.Offset - o.AnchorPoint.X * w, o.Position.Y.Scale * h + o.Position.Y.Offset - o.AnchorPoint.Y * z
	return x, y, x + w, y + z
end
Hud.imWeg.tdmLeiste = { rang = 1, start = true, o = hier(leiste, function(): (number, number, number, number) return platz(leiste) end) }
Hud.imWeg.tdmSteckbrief = { rang = 1, o = function(): (number?, number, number, number)
	local _, h = bildMass()
	local f = steckbrief
	if not f or gui.Parent == nil or not gui.Enabled then return nil, 0, 0, 0 end
	return 12, h / 2 - 92 - f.Size.Y.Offset / 2, 18 + f.Size.X.Offset, h / 2 - 86 + f.Size.Y.Offset / 2
end }
Hud.imWeg.tdmZone = { rang = 3, o = hier(pille, function(): (number, number, number, number) return platz(pille) end) }
Hud.imWeg.tdmGesucht = { rang = 3, o = hier(gsPille, function(): (number, number, number, number) return platz(gsPille) end) }
Hud.imWeg.tdmZielen = { rang = 3, o = hier(zielWort, function(): (number, number, number, number) return platz(zielWort) end) }
Hud.imWeg.tdmLaufend = { rang = 4, o = hier(chips, function(): (number, number, number, number)
	local w, x, y = 0, platz(leiste)
	for _, c in chip do
		if c.f.Visible then w += c.f.Size.X.Offset + 5 end
	end
	return x, y - 7 - 24, x + w, if w > 0 then y - 7 else y - 31
end) }
local masse = ""
local function anordnen()
	local b, h = bildMass()
	local touch = M.gui and M.gui.touch == true
	local tablet = touch and math.min(b, h) > 500
	local aus = M.aus -- in privaten Runden einzeln abgestellt: Serienlohn, Marken
	local key = b .. "x" .. h .. tostring(touch) .. tostring(klein()) .. tostring(aus.lohn) .. tostring(aus.marken)
	if key == masse then return end
	masse = key
	local k = if touch and not tablet then 42 elseif klein() then 46 else 58
	local luft = if klein() then 5 else 7
	leiste.Size = UDim2.fromOffset(4 * k + 3 * luft + luft + (if klein() then 30 else 38), k)
	-- am PC über dem Leben, am Handy auf halber Höhe links (unten liegt der Daumen)
	leiste.Position = if touch then UDim2.new(0, 14, 0.5, 26) else UDim2.new(0, 16, 1, if klein() then -72 else -80)
	for i, x in kacheln do
		x.b.Size, x.b.Position, x.b.Visible = UDim2.fromOffset(k, k), UDim2.fromOffset((i - 1) * (k + luft), 0), not aus.lohn
	end
	local ab = if klein() then 30 else 38
	akku.Size, akku.Position = UDim2.fromOffset(ab, k), UDim2.fromOffset(if aus.lohn then 0 else 4 * (k + luft), 0)
	akku.Visible = not aus.marken
	for i, z in akkuZellen do
		local reihe, spalte = math.floor((i - 1) / 2), (i - 1) % 2
		local zh = (k - 20) / 5
		z.Size = UDim2.fromOffset((ab - 13) / 2, math.max(2, zh - 2))
		z.Position = UDim2.fromOffset(5 + spalte * ((ab - 13) / 2 + 3), k - 16 - (reihe + 1) * zh + 1)
	end
	akkuWort.Position, akkuWort.Size = UDim2.new(0, 2, 1, -14), UDim2.new(1, -4, 0, 11)
	chips.Position, chips.Size = UDim2.new(0, 0, 0, -7), UDim2.fromOffset(440, 24)
	local oben = if klein() then 57 else 71
	pille.Position, pille.Size = UDim2.new(0.5, 0, 0, oben), UDim2.fromOffset(if klein() then 196 else 230, if klein() then 24 else 28)
	gsPille.Position, gsPille.Size = UDim2.new(0.5, 0, 0, oben + (if klein() then 27 else 32)), UDim2.fromOffset(if klein() then 196 else 230, if klein() then 22 else 25)
	zielWort.Position, zielWort.Size = UDim2.new(0.5, 0, 0.5, if klein() then 46 else 62), UDim2.fromOffset(math.min(420, b - 40), 20)
	if Hud.handy then -- sonst läge der Satz auf SPRINT; hier oben ist beim Zielen frei
		local l, r = Hud.frei(86, 106, 2)
		zielWort.Position, zielWort.Size = UDim2.fromOffset(math.floor(Hud.mitteIn(l, r, math.min(420, r - l))), 86), UDim2.fromOffset(math.min(420, r - l), 20)
	end
	if handy then
		local g = if tablet then 64 else 56
		handy.Position, handy.Size = if tablet then UDim2.new(1, -208, 1, -270) else UDim2.new(1, -116, 1, -190), UDim2.fromOffset(g, g)
		Glas.groesse(handy, g)
	end
end

local function erklaeren(was: string, t: string, warte: number?)
	if erklaert[was] then return end
	erklaert[was] = true
	task.delay(warte or 0, function()
		if an and M.gui then M.gui.meldung(t, true) end
	end)
end

-- ---------- Einsetzen ----------
local zielen = false
local zielTaste: any = nil
local vorschau: any = nil
local vorschauOrt: Vector3? = nil
local function vorrat(i: number): boolean return mehr ~= nil and mehr.vorrat ~= nil and mehr.vorrat[i] == true end
local function waehlen()
	-- das Gewählte bleibt, solange es da ist; sonst das Wertvollste im Vorrat
	if gewaehlt > 0 and vorrat(gewaehlt) then return end
	gewaehlt = 0
	for i = #T.LOHN, 1, -1 do if vorrat(i) then gewaehlt = i; break end end
end
local function zielenAus()
	zielen, zielTaste = false, nil
	zielWort.Visible = false
	if vorschau then vorschau.weg(); vorschau = nil end
end
local function karteStrahl(): RaycastParams?
	local k = workspace:FindFirstChild("Karte")
	if not k then return nil end
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Include
	p.FilterDescendantsInstances = { k }
	return p
end
-- Wohin schaut die Kamera? Derselbe Weg wie auf dem Server: bis zur Wand, dann hinunter auf den Boden. Zweiter Wert: freier Himmel
local function blickpunkt(cam: Camera): (Vector3?, boolean)
	local p = karteStrahl()
	if not p then return nil, false end
	local von, hin = cam.CFrame.Position, cam.CFrame.LookVector * T.ORBITAL.WEIT
	local r = workspace:Raycast(von, hin, p)
	local wo = if r then r.Position - hin.Unit * 0.6 else von + hin
	local u = workspace:Raycast(wo + Vector3.new(0, 0.4, 0), Vector3.new(0, -60, 0), p)
	local g = Vector3.new(wo.X, if u then u.Position.Y else 0, wo.Z)
	return g, workspace:Raycast(g + Vector3.new(0, 0.5, 0), Vector3.new(0, T.ORBITAL.DACH, 0), p) == nil
end
local function abschicken(nr: number, ort: Vector3?)
	Netz.holen("Aktion"):FireServer("mehr", "lohn", { nr = nr, ort = ort })
end
local function einsetzen(nr: number, taste: any)
	if not an or not vorrat(nr) then return end
	gewaehlt = nr
	if T.LOHN[nr].id == "orbital" then
		-- halten zeigt die Stelle, loslassen feuert
		zielen, zielTaste = true, taste
		erklaeren("orbital", "Orbitalschlag: gedrückt halten und zielen, beim Loslassen schlägt er ein.")
		return
	end
	abschicken(nr, nil)
end
local function loslassen()
	if not zielen then return end
	local cam = workspace.CurrentCamera
	local ort = vorschauOrt
	if not ort and cam then ort = blickpunkt(cam) end
	zielenAus()
	abschicken(3, ort) -- ohne Ort nimmt der Server die Blickrichtung
end
M.loslassen = loslassen
function M.taste(k: Enum.KeyCode): boolean
	if not an then return false end
	if k == Enum.KeyCode.E or k == Enum.KeyCode.ButtonY then
		waehlen()
		if gewaehlt == 0 then return false end
		einsetzen(gewaehlt, k)
		return true
	elseif k == Enum.KeyCode.F or k == Enum.KeyCode.DPadRight then
		waehlen()
		if gewaehlt == 0 then return false end
		for i = 1, #T.LOHN do
			local n = (gewaehlt - 1 + i) % #T.LOHN + 1
			if vorrat(n) then
				if n ~= gewaehlt then ton("tdm_wahl", 0.35) end
				gewaehlt = n
				break
			end
		end
		if zielen and gewaehlt ~= 3 then zielenAus() end
		M.zeigen()
		return true
	end
	return false
end

for i, l in T.LOHN do
	local b: TextButton = neu("TextButton", { Name = l.id, Text = "", AutoButtonColor = false, ClipsDescendants = false }, leiste)
	local kante = Glas.tafel(b, 11, nil, 0.32)
	local schleier: Frame = neu("Frame", { Name = "Schleier", BackgroundColor3 = rgb(10, 13, 21), BackgroundTransparency = 0.35, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 3 }, b)
	neu("UICorner", { CornerRadius = UDim.new(0, 11) }, schleier)
	local balken: Frame = neu("Frame", { Name = "Weg", BackgroundColor3 = ROT, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.1, 0, 1, -4), Size = UDim2.new(0, 0, 0, 3), ZIndex = 4 }, b)
	-- dunkler Streifen hinter dem Wort: Das Bild darunter ist manchmal hell
	local fuss: Frame = neu("Frame", { Name = "Fuss", BackgroundColor3 = rgb(10, 13, 21), BackgroundTransparency = 0.25, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 3, 1, -3), Size = UDim2.new(1, -6, 0.24, 0), Visible = false, ZIndex = 3 }, b)
	neu("UICorner", { CornerRadius = UDim.new(0, 7) }, fuss)
	-- die Taste als helles Schild an der Ecke
	local taste: Frame = neu("Frame", { Name = "Taste", BackgroundColor3 = WEISS, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 5, 0, -7), Size = UDim2.fromOffset(19, 19), Visible = false, ZIndex = 5 }, b)
	neu("UICorner", { CornerRadius = UDim.new(0, 5) }, taste)
	kacheln[i] = { b = b, kante = kante, schleier = schleier, balken = balken, fuss = fuss, taste = taste,
		noch = fest(schrift(b, "Noch", 21, WEISS, { Font = ZAHL, Position = UDim2.fromScale(0.2, 0.2), Size = UDim2.fromScale(0.6, 0.5), ZIndex = 4 })),
		wort = schrift(b, "Wort", 10, WEISS, { Text = l.kurz, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2), Size = UDim2.new(0.94, 0, 0.2, 0), ZIndex = 4 }, 6),
		tasteWort = fest(schrift(taste, "Wort", 13, rgb(20, 24, 34), { Font = ZAHL, TextStrokeTransparency = 1, Position = UDim2.fromScale(0.1, 0.12), Size = UDim2.fromScale(0.8, 0.76), ZIndex = 6 })) }
	b.InputBegan:Connect(function(e: InputObject)
		if e.UserInputType == Enum.UserInputType.Touch or e.UserInputType == Enum.UserInputType.MouseButton1 then einsetzen(i, e) end
	end)
end
for i = 1, T.MARKE.AKKU do
	akkuZellen[i] = neu("Frame", { Name = "Zelle" .. i, BackgroundColor3 = GRAU, BackgroundTransparency = 0.7, BorderSizePixel = 0 }, akku)
	neu("UICorner", { CornerRadius = UDim.new(0, 2) }, akkuZellen[i])
end

-- Alles, was sich mit dem Stand ändert
local function band(sek: number): string return tostring(math.max(0, math.ceil(sek))) end
function M.zeigen()
	if not mehr then return end
	anordnen()
	waehlen()
	local eingabe = if M.gui and M.gui.eingabe then M.gui.eingabe() else "tastatur"
	local vorratDa = false
	for i, x in kacheln do
		local da = vorrat(i)
		vorratDa = vorratDa or da
		if (da or mehr.naechster == i or guete() >= 2) and not x.bild then
			x.bild = lohnBild(x.b, i)
		end
		x.b.Active = da or eingabe ~= "touch" -- am Handy läuft hier der linke Daumen: Eine leere Kachel hält ihn nicht auf
		x.schleier.Visible = not da
		x.schleier.BackgroundTransparency = if mehr.naechster == i then 0.45 else 0.2
		local naechster = mehr.naechster == i and not da
		x.noch.Visible = not da
		x.noch.TextColor3 = if naechster then WEISS else GRAU
		setze(x.noch, tostring(if naechster then mehr.noch or 0 else (if mehr.hilfe == mehr.team and mehr.team ~= nil then T.LOHN[i].frueh else T.LOHN[i].ab)))
		x.wort.Visible = da and not klein()
		x.fuss.Visible = x.wort.Visible
		local vorher = if i > 1 then T.LOHN[i - 1].ab else 0
		local weg = math.max(1, T.LOHN[i].ab - vorher)
		x.balken.Visible = naechster
		x.balken.Size = UDim2.new(0.8 * math.clamp(1 - (mehr.noch or weg) / weg, 0, 1), 0, 0, 3)
		local gew = da and gewaehlt == i
		x.kante.Color = if gew then ROT elseif da then WEISS else GRAU
		x.kante.Thickness = if gew then 2.4 else 1.3
		x.taste.Visible = gew and eingabe ~= "touch"
		if gew then setze(x.tasteWort, if eingabe == "pad" then "Y" else "E") end
	end
	local a = if mehr.akku and team then mehr.akku[team + 1] or 0 else 0
	for i, z in akkuZellen do
		z.BackgroundColor3 = if i <= a then G.farbe(team) else GRAU
		z.BackgroundTransparency = if i <= a then 0 else 0.75
	end
	akkuKante.Color = if a >= T.MARKE.AKKU - 2 then ROT else WEISS
	if handy then
		if handy.Visible ~= vorratDa then
			handy.Visible = vorratDa
			Hud.platzNeu()
		end
		if vorratDa and handyNr ~= gewaehlt then
			handyNr = gewaehlt
			if handyBild then handyBild:Destroy() end
			local v = lohnBild(handy, gewaehlt, 4)
			v.Size, v.Position = UDim2.fromScale(0.74, 0.74), UDim2.fromScale(0.13, 0.04)
			handyBild = v
		end
	end
end

-- ---------- Karten: Steckbrief und Spieler des Matches ----------
-- Dunkle Querstreifen als Verlauf: Gedrehte Flächen würde Roblox am Rand nicht abschneiden
local function streifen(f: Frame)
	local p: { ColorSequenceKeypoint } = { ColorSequenceKeypoint.new(0, WEISS) }
	local dunkel = rgb(120, 124, 136)
	for i = 0, 3 do
		local x = 0.1 + i * 0.23
		for _, q in { { x, WEISS }, { x + 0.01, dunkel }, { x + 0.09, dunkel }, { x + 0.1, WEISS } } :: { { any } } do table.insert(p, ColorSequenceKeypoint.new(q[1], q[2])) end
	end
	table.insert(p, ColorSequenceKeypoint.new(1, WEISS))
	neu("UIGradient", { Color = ColorSequence.new(p), Rotation = 24 }, f)
end
local function plakat(e: any)
	if steckbrief then steckbrief:Destroy() end
	local k = klein()
	local f: Frame = neu("Frame", { Name = "Steckbrief", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -260, 0.5, -90), Size = if k then UDim2.fromOffset(106, 126) else UDim2.fromOffset(168, 208), Rotation = -2.5, BackgroundColor3 = rgb(24, 20, 24), BorderSizePixel = 0 }, gui)
	Glas.tafel(f, 10, ROT, 0.12).Thickness = 2
	schrift(f, "Kopf", if k then 17 else 26, rgb(255, 92, 84), { Font = ZAHL, Text = "GESUCHT", Position = UDim2.fromScale(0.06, 0.03), Size = UDim2.fromScale(0.88, 0.15) })
	local feld: Frame = neu("Frame", { Name = "Rahmen", BackgroundColor3 = G.farbe(e.team):Lerp(rgb(12, 14, 20), 0.72), BorderSizePixel = 0, Position = UDim2.fromScale(0.08, 0.19), Size = UDim2.fromScale(0.84, 0.53), ClipsDescendants = true }, f)
	neu("UICorner", { CornerRadius = UDim.new(0, 6) }, feld)
	-- dunkle Querstreifen hinter dem Kopf
	streifen(feld)
	if e.bild then kopfBild(feld, e.bild, true) end
	fest(schrift(f, "Name", if k then 13 else 18, WEISS, { Font = ZAHL, Text = tostring(e.name), Position = UDim2.fromScale(0.06, 0.735), Size = UDim2.fromScale(0.88, 0.11) }))
	schrift(f, "Lohn", if k then 10 else 13, GLUT, { Text = "Kopfgeld: 2 Punkte", Position = UDim2.fromScale(0.06, 0.86), Size = UDim2.fromScale(0.88, 0.09) })
	steckbrief = f
	Hud.platzNeu()
	TweenService:Create(f, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0, 14, 0.5, -90) }):Play()
	task.delay(4.2, function()
		if not f.Parent then return end
		TweenService:Create(f, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(0, -260, 0.5, -90) }):Play()
		task.delay(0.35, function()
			f:Destroy()
			if steckbrief == f then
				steckbrief = nil
				Hud.platzNeu()
			end
		end)
	end)
end
-- Am Ende: eigene Oberfläche, weil die andere mit dem Match ausgeht
local heldGui: ScreenGui = neu("ScreenGui", { AutoLocalize = false, Name = "BlechduellHeld", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 7 })
M.heldGui = heldGui
local function heldWeg()
	for _, x in heldGui:GetChildren() do x:Destroy() end
end
local function held(e: any)
	heldWeg()
	local k = klein()
	local b, h = if k then 214 else 312, if k then 168 else 252
	local f: Frame = neu("Frame", { Name = "Held", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -b - 40, 0.5, if k then 6 else 0), Size = UDim2.fromOffset(b, h) }, heldGui)
	Glas.tafel(f, 14, G.farbe(e.team), 0.2).Thickness = 2
	schrift(f, "Kopf", if k then 13 else 17, ROT, { Font = ZAHL, Text = "SPIELER DES MATCHES", Position = UDim2.fromScale(0.05, 0.035), Size = UDim2.fromScale(0.9, 0.1), TextXAlignment = Enum.TextXAlignment.Left })
	local feld: Frame = neu("Frame", { Name = "Rahmen", BackgroundColor3 = G.farbe(e.team):Lerp(rgb(12, 14, 20), 0.7), BorderSizePixel = 0, Position = UDim2.fromScale(0.05, 0.16), Size = UDim2.fromScale(0.34, 0.5), ClipsDescendants = true }, f)
	neu("UICorner", { CornerRadius = UDim.new(0, 9) }, feld)
	streifen(feld)
	if e.bild then kopfBild(feld, e.bild) end
	local meins = e.u ~= nil and e.u == meineId()
	fest(schrift(f, "Name", if k then 17 else 24, if meins then rgb(255, 128, 120) else WEISS, { Font = ZAHL, Text = tostring(e.name), Position = UDim2.fromScale(0.43, 0.16), Size = UDim2.fromScale(0.53, 0.13), TextXAlignment = Enum.TextXAlignment.Left }))
	if e.bot then schrift(f, "Bot", if k then 10 else 12, GRAU, { Text = "Bot", Position = UDim2.fromScale(0.43, 0.285), Size = UDim2.fromScale(0.3, 0.07), TextXAlignment = Enum.TextXAlignment.Left }) end
	-- echte Zahlen; was null ist, fehlt
	local zeilen = {}
	for _, z in { { "Abschüsse", e.k }, { "Vorlagen", e.vorlagen }, { "Sekunden in der Zone", e.zone }, { "Marken", e.marken }, { "Schaden abgehalten", e.schutz } } :: { { any } } do
		if (tonumber(z[2]) or 0) > 0 and #zeilen < 4 then table.insert(zeilen, z) end
	end
	for i, z in zeilen do
		local y = 0.36 + (i - 1) * 0.082
		fest(schrift(f, "Zahl" .. i, if k then 13 else 16, WEISS, { Font = ZAHL, Text = tostring(math.floor(z[2])), Position = UDim2.fromScale(0.43, y), Size = UDim2.fromScale(0.11, 0.078), TextXAlignment = Enum.TextXAlignment.Right }))
		schrift(f, "Was" .. i, if k then 11 else 13, GRAU, { Text = z[1], Position = UDim2.fromScale(0.565, y + 0.006), Size = UDim2.fromScale(0.41, 0.066), TextXAlignment = Enum.TextXAlignment.Left })
	end
	if #(e.titel or {}) > 0 then neu("Frame", { Name = "Strich", BackgroundColor3 = ROT, BorderSizePixel = 0, Position = UDim2.fromScale(0.05, 0.705), Size = UDim2.new(0.9, 0, 0, 1) }, f) end
	for i, t in e.titel or {} do
		local y = 0.73 + (i - 1) * 0.082
		schrift(f, "Titel" .. i, if k then 11 else 13, GLUT, { Text = t.titel, Position = UDim2.fromScale(0.05, y), Size = UDim2.fromScale(0.34, 0.07), TextXAlignment = Enum.TextXAlignment.Left })
		fest(schrift(f, "Wer" .. i, if k then 11 else 13, WEISS, { Text = tostring(t.name), Position = UDim2.fromScale(0.43, y), Size = UDim2.fromScale(0.4, 0.07), TextXAlignment = Enum.TextXAlignment.Left }))
		fest(schrift(f, "Wert" .. i, if k then 11 else 13, WEISS, { Font = ZAHL, Text = tostring(t.zahl), Position = UDim2.fromScale(0.83, y), Size = UDim2.fromScale(0.12, 0.07), TextXAlignment = Enum.TextXAlignment.Right }))
	end
	TweenService:Create(f, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0, if k then 10 else 26, 0.5, if k then 6 else 0) }):Play()
	ton("sieg", 0.3, 1.2)
	task.delay(4.8, function() if f.Parent then heldWeg() end end) -- danach kommt die Rangliste
end
M.held = held

-- ---------- Umrisse durch Mauern: Drohne, Späher, Kopfgeld ----------
local umrisse: { Highlight } = {}
local gesehen: { [Instance]: { bis: number, art: string } } = {}
local function umrisseMalen()
	local jetzt = os.clock()
	local n = 0
	for f, x in gesehen do
		if jetzt >= x.bis or not f.Parent then
			gesehen[f] = nil
			continue
		end
		n += 1
		if n > 8 then break end
		local h = umrisse[n]
		if not h or not h.Parent then
			h = Instance.new("Highlight")
			h.Name = "TdmUmriss"
			h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			h.FillTransparency = 0.72
			h.Parent = effekte()
			umrisse[n] = h
		end
		local farbe = if x.art == "gesucht" then GLUT else rgb(255, 64, 58)
		h.OutlineColor, h.FillColor = WEISS, farbe
		h.OutlineTransparency = math.clamp(0.1 + (0.3 - (x.bis - jetzt)) * 2, 0.1, 1) -- läuft weich aus
		if h.Adornee ~= f then h.Adornee = f :: any end
		h.Enabled = true
	end
	for i = n + 1, #umrisse do umrisse[i].Enabled = false; umrisse[i].Adornee = nil end
end

-- ---------- Dinge in der Welt ----------
local function wegDamit(t: Instance)
	local d = dinge[t]
	if not d then return end
	dinge[t] = nil
	if d.summ then d.summ:Destroy() end
	d.g.weg()
end
local function bauen(t: BasePart)
	local art = tostring(t:GetAttribute("Art"))
	local wem = tonumber(t:GetAttribute("Team"))
	local eigen = wem ~= nil and wem == team
	local F, q, wo = G.farbe(wem), guete(), effekte()
	local g: any
	if art == "drohne" then g = G.drohne(wo, F, eigen, q)
	elseif art == "waechter" then g = G.waechter(wo, F, eigen, q)
	elseif art == "marke" then g = G.marke(wo, F, eigen, q)
	elseif art == "zone" then g = G.zone(wo, q)
	elseif art == "verst" then g = G.verst(wo, q)
	elseif art == "schild" then g = G.schild(wo, F, eigen, q)
	elseif art == "orbital" then g = G.warnung(wo, T.ORBITAL.R, q)
	else return end
	local jetzt = os.clock()
	local d: Ding = { teil = t, art = art, g = g, seit = jetzt, glatt = t.Position, zeit = jetzt, naechst = 0 }
	dinge[t] = d
	if art == "drohne" or art == "waechter" then
		t.CanQuery = not eigen -- durch die eigene Drohne schießt man hindurch (nur auf diesem Rechner); nach einem Seitenwechsel ist sie wieder ein Ziel
		ton("tdm_drohne", 0.5, if art == "drohne" then 1.1 else 0.8, t.Position, 90)
		d.summ = Ton.anTeil("tdm_summ", t, 0.22, 46, true)
		erklaeren(if eigen then "drohneEigen" else "drohneFremd", if eigen then "Eigene Drohnen haben einen runden Lichtkranz. Sie zeigen dir Gegner durch Mauern." else "Gegnerische Drohne: eckiger Rahmen. Du kannst sie abschießen.")
	elseif art == "schild" then
		ton("tdm_kuppel", 0.7, 1, t.Position, 100)
	elseif art == "orbital" then
		ton("tdm_ziel", 0.8, 1, t.Position, 160)
		local w = ich and (ich :: any).Character and (ich :: any).Character.PrimaryPart
		if not eigen and w and (w.Position - t.Position).Magnitude < T.ORBITAL.R + 6 then ton("rk_alarm", 0.35, 1.25) end
	end
end
local ordnerZuletzt: Instance? = nil
local suchAb = 0
local function abgleichen(jetzt: number)
	local o = workspace:FindFirstChild("TdmDinge")
	if o ~= ordnerZuletzt then
		for t in dinge do wegDamit(t) end
		ordnerZuletzt = o
	end
	if not o then return end
	if jetzt < suchAb then return end
	suchAb = jetzt + 0.06
	for t in dinge do if not t.Parent then wegDamit(t) end end
	local gebaut = 0
	for _, t in o:GetChildren() do
		if dinge[t] or not t:IsA("BasePart") then continue end
		local art = t:GetAttribute("Art")
		-- Masten und Sockel nacheinander (ein Stück je Durchgang), alles Kurzlebige sofort
		if art == "zone" or art == "verst" then
			gebaut += 1
			if gebaut > 1 then
				suchAb = 0
				continue
			end
		end
		bauen(t)
	end
end
local function dingBild(d: Ding, dt: number, jetzt: number, cam: Vector3)
	local t = d.teil
	local p = t.Position
	if d.art == "drohne" or d.art == "waechter" then
		d.glatt = d.glatt:Lerp(p, 1 - math.exp(-dt * 9)) -- der Server rückt sie zehnmal je Sekunde weiter, dazwischen gleitet sie
		local vorn: any = nil
		if d.art == "waechter" then
			for _, sp in Players:GetPlayers() do
				local w = if sp.UserId == t:GetAttribute("U") and (sp :: any).Character then (sp :: any).Character.PrimaryPart else nil
				if w then vorn = w.CFrame.LookVector end
			end
		end
		d.g.bild(dt, jetzt, d.glatt, vorn)
		return
	end
	-- weit weg genügt es, wenn sie sich seltener rühren
	local weit = (cam - p).Magnitude
	if jetzt < d.naechst and d.art ~= "orbital" then return end
	d.naechst = if weit > 150 then jetzt + 0.25 elseif weit > 80 then jetzt + 0.08 else 0
	local seit = jetzt - d.seit
	if d.art == "marke" then
		d.g.bild(dt, jetzt, p, (tonumber(t:GetAttribute("Sek")) or 12) - seit)
	elseif d.art == "zone" then
		local h = tonumber(t:GetAttribute("Halter")) or -1
		if h == 0 or h == 1 then d.team = h end
		d.g.bild(dt, jetzt, p, { zustand = t:GetAttribute("Zustand"), halter = h, anteil = t:GetAttribute("Anteil"), team = d.team })
	elseif d.art == "verst" then
		local bereit = t:GetAttribute("Bereit") == true
		if bereit ~= d.bereit then
			d.bereit, d.zeit = bereit, jetzt
			if bereit and seit > 1 then ton("level", 0.25, 1.4, p, 50) end
		end
		local pause = tonumber(t:GetAttribute("Pause")) or 25
		d.g.bild(dt, jetzt, p, { sorte = t:GetAttribute("Sorte"), bereit = bereit, pause = pause, rest = math.max(0, pause - (jetzt - d.zeit)) })
	elseif d.art == "schild" then
		d.g.bild(dt, jetzt, p, t:GetAttribute("Anteil"))
	elseif d.art == "orbital" then
		d.g.bild(dt, jetzt, p, seit / (tonumber(t:GetAttribute("Sek")) or T.ORBITAL.WARN))
	end
end
-- Panzerplatten und der Kranz des Gesuchten hängen an den Figuren (Angaben „TdmPanzer“, „TdmGesucht“)
local figurAb = 0
local function figuren(dt: number, jetzt: number)
	if jetzt >= figurAb then
		figurAb = jetzt + 0.15
		for f, x in anFiguren do
			if not f.Parent or not f:GetAttribute("TdmPanzer") then if x.panzer then x.panzer.weg(); x.panzer = nil end end
			if not f.Parent or not f:GetAttribute("TdmGesucht") then if x.gesucht then x.gesucht.weg(); x.gesucht = nil end end
			if not x.panzer and not x.gesucht then anFiguren[f] = nil end
		end
		if an then
			local eigene = ich and (ich :: any).Character
			for _, f in workspace:GetChildren() do
				if not f:IsA("Model") or f == eigene then continue end -- am eigenen Roboter stünden sie vor der Kamera
				local pz, gs = tonumber(f:GetAttribute("TdmPanzer")), f:GetAttribute("TdmGesucht") == true
				if not pz and not gs then continue end
				local x: any = anFiguren[f] or { voll = 1 }
				anFiguren[f] = x
				if pz then
					x.voll = pz / T.VPLATZ.PANZER
					if not x.panzer then x.panzer = G.panzer(effekte(), guete()) end
				end
				if gs and not x.gesucht then x.gesucht = G.gesucht(effekte(), guete()) end
			end
		end
	end
	for f, x in anFiguren do
		local w = (f :: any).PrimaryPart
		if not w then continue end
		if x.panzer then x.panzer.bild(dt, jetzt, w.Position, x.voll) end
		if x.gesucht then x.gesucht.bild(dt, jetzt, w.Position) end
	end
end

-- ---------- Schlussphase: ein Hauch Rot über dem Bild ----------
local tint: ColorCorrectionEffect? = nil
local function roetlich(soll: boolean)
	if soll and not tint then
		local c = Instance.new("ColorCorrectionEffect")
		c.Name = "TdmSchluss"
		c.Parent = Lighting
		tint = c
		TweenService:Create(c, TweenInfo.new(1.5), { TintColor = rgb(255, 232, 226), Contrast = 0.04 }):Play()
	elseif not soll and tint then
		tint:Destroy()
		tint = nil
	end
end

local function aufraeumen()
	an, mehr, team, gewaehlt, panzer, handyNr = false, nil, nil, 0, 0, 0
	uhren.tempo, uhren.spaeher, uhren.schub = 0, 0, 0
	gui.Enabled = false
	gui.Parent = nil
	zeiger.Enabled = false
	zielenAus()
	roetlich(false)
	for t in dinge do wegDamit(t) end
	for _, x in kurz do x.g.weg() end
	table.clear(kurz)
	for f, x in anFiguren do
		if x.panzer then x.panzer.weg() end
		if x.gesucht then x.gesucht.weg() end
		anFiguren[f] = nil
	end
	table.clear(gesehen)
	umrisseMalen()
	if steckbrief then steckbrief:Destroy(); steckbrief = nil end
	for _, x in kacheln do if x.bild then x.bild:Destroy(); x.bild = nil end end
	if handyBild then handyBild:Destroy(); handyBild = nil end
end
M.aufraeumen = aufraeumen
M.dinge = dinge

-- ---------- Haken ----------
function M.start(g: any)
	M.gui = g
	local pg = (ich :: any):WaitForChild("PlayerGui")
	Text.beobachten(gui)
	Text.beobachten(heldGui)
	M.heim = pg -- die Anzeige hängt nur während eines Team-Deathmatchs dort (M.stand)
	heldGui.Parent = pg
	zeiger.Parent = pg
	UIS.InputEnded:Connect(function(e: InputObject)
		if zielen and (e == zielTaste or e.KeyCode == zielTaste) then loslassen() end
	end)
	if g.touch then
		local b: TextButton = neu("TextButton", { Name = "TdmEinsetzen", Text = "", AnchorPoint = Vector2.new(1, 1), Visible = false }, gui)
		Glas.taste(b, "nutzen", "EINSETZEN")
		local sym = b:FindFirstChild("Symbol")
		if sym then (sym :: any).Visible = false end -- statt des Zeichens steht das Bild des Lohns darin
		b.InputBegan:Connect(function(e: InputObject)
			if e.UserInputType ~= Enum.UserInputType.Touch and e.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
			waehlen()
			if gewaehlt > 0 then einsetzen(gewaehlt, e) end
		end)
		handy = b
		Hud.imWeg.tdmEinsetzen = { rang = 1, rund = true, o = hier(b, function(): (number, number, number, number) return platz(b) end) }
	end
	M.handy = handy
end
function M.stand(vor: any, s: any)
	if type(s) ~= "table" then return end
	s0 = s
	local m = if type(s.mehr) == "table" and s.mehr.tdm then s.mehr else nil
	local jetztAn = m ~= nil and s.modus == "tdm" and s.phase == "spiel" and not s.untaetig
	if not jetztAn then
		if an then aufraeumen() end
		if s.phase ~= "ende" then heldWeg() end
		return
	end
	mehr = m
	M.aus = m.aus or {}
	if not an then
		an = true
		gui.Parent = M.heim
		heldWeg()
		if not toeneDa then
			toeneDa = true
			task.spawn(function() Ton.nameVorladen(TONNAMEN) end)
		end
		local aus = M.aus -- in privaten Runden einzeln abgestellt: dazu keine Erklärung und keine Anzeige
		if not aus.marken then erklaeren("marken", "Sammle 10 Marken der Gegner: Dein Team wird repariert", 14) end
	end
	-- Serienlohn erst erklären, wenn er greifbar ist: beim zweiten Abschuss in Folge oder während man zerstört ist
	if not M.aus.lohn and not erklaert.serie and ((tonumber(m.serie) or 0) >= 2 or (ich ~= nil and (ich :: any).Character == nil)) then erklaeren("serie", "3 Abschüsse ohne Tod: Drohne. Bei 5, 7 und 10 gibt es mehr", 0.8) end
	if type(m.team) == "number" and m.team ~= team then
		team = m.team
		-- Seite gewechselt: Freund und Feind sehen jetzt anders aus
		for t, d in dinge do if t:GetAttribute("Team") ~= nil then wegDamit(t) end end
	end
	panzer = m.panzer or 0
	roetlich(m.schluss == true or m.gold == true)
	-- große Zahl in den letzten zehn Sekunden (die letzten fünf zeigt Ansage.luau in jeder Spielart)
	if type(s.rest) == "number" and s.rest <= 10 and s.rest > 5 and vor and vor.rest ~= s.rest and not s.ohneUhr then Ansage.zahl(tostring(s.rest), if m.gold then ROT else GLUT, true) end
	M.zeigen()
end
local function sagen(t: string, unter: string?, farbe: Color3?, tonName: string?, tempo: number?) Ansage.sagen(t, unter, farbe, tonName, tempo) end
local function meldung(t: string, gut: boolean?) if M.gui then M.gui.meldung(t, gut) end end

function M.effekt(art: any, e: any)
	if type(art) ~= "string" or string.sub(art, 1, 4) ~= "tdm_" or type(e) ~= "table" then return end
	local was = string.sub(art, 5)
	local jetzt = os.clock()
	if was == "held" then
		task.delay(1.1, function() if s0 and s0.phase == "ende" then held(e) end end)
		return
	end
	if not an then return end
	local meins = e.u ~= nil and e.u == meineId()
	if was == "sicht" then
		for _, f in if type(e.figuren) == "table" then e.figuren else {} do
			if typeof(f) == "Instance" then gesehen[f] = { bis = jetzt + (tonumber(e.sek) or 0.6), art = tostring(e.art) } end
		end
	elseif was == "lohn" then
		local l = T.LOHN[tonumber(e.nr) or 0]
		if not l then return end
		if mehr and mehr.vorrat then mehr.vorrat[e.nr] = true end
		gewaehlt = e.nr
		local eingabe = if M.gui and M.gui.eingabe then M.gui.eingabe() else "tastatur"
		sagen(l.kurz .. " BEREIT", if eingabe == "touch" then "Tippe auf EINSETZEN" elseif eingabe == "pad" then "Drücke Y" else "Drücke E", ROT, "aufgabe", 1.1)
		erklaeren("lohn_" .. l.id, l.d, 2.2)
		M.zeigen()
	elseif was == "benutzt" then
		if mehr and mehr.vorrat then mehr.vorrat[tonumber(e.nr) or 0] = false end
		ton("tdm_funk", 0.4)
		M.zeigen()
	elseif was == "flieger" then
		if typeof(e.pos) ~= "Vector3" then return end
		if e.kaputt then
			Effekte.truemmer(e.pos, rgb(150, 158, 176), false)
			Effekte.funken(e.pos, rgb(255, 210, 120), 1.6)
			ton("tdm_kaputt", 0.8, 1, e.pos, 90)
			ton("rk_abfang", 0.4, 1.2, e.pos, 90)
		else
			ton("tdm_drohne", 0.35, 0.7, e.pos, 60)
		end
	elseif was == "schuss" then
		if typeof(e.von) ~= "Vector3" or typeof(e.nach) ~= "Vector3" then return end
		local von: Vector3 = e.von
		for t, d in dinge do
			if t:GetAttribute("Id") == e.id and d.art == "waechter" then von = d.g.schuss(e.nach, jetzt) end
		end
		if (von - e.von).Magnitude > 8 then von = e.von end
		Effekte.spur(von, e.nach, G.farbe(e.team))
		Effekte.funken(von, G.farbe(e.team), 0.5)
		ton("tdm_waechter", 0.3, 0.95 + math.random() * 0.1, von, 70)
	elseif was == "schildTreffer" then
		if typeof(e.pos) ~= "Vector3" then return end
		for _, d in dinge do
			if d.art == "schild" and typeof(e.mitte) == "Vector3" and (d.teil.Position - e.mitte).Magnitude < 1 then d.g.treffer(jetzt) end
		end
		Effekte.funken(e.pos, G.farbe(e.team), 1)
		ton("schild", 0.3, 0.9 + math.random() * 0.2, e.pos, 60)
	elseif was == "schildAus" then
		if typeof(e.pos) ~= "Vector3" then return end
		Effekte.ring(e.pos + Vector3.new(0, 0.2, 0), G.farbe(e.team), T.SCHILD.R * 2.2, 0.5)
		ton(if e.kaputt then "tdm_kuppelAus" else "tdm_kuppel", 0.6, if e.kaputt then 1 else 1.4, e.pos, 90)
	elseif was == "einschlag" then
		if typeof(e.pos) ~= "Vector3" then return end
		local g = G.einschlag(effekte(), guete())
		table.insert(kurz, { g = g, ort = e.pos, seit = jetzt, dauer = 0.6 })
		Effekte.explosion(e.pos, T.ORBITAL.R)
		Effekte.ring(e.pos + Vector3.new(0, 0.15, 0), rgb(255, 120, 90), T.ORBITAL.R * 2.6, 0.7)
		ton("tdm_strahl", 1, 1, e.pos, 220)
		local cam = workspace.CurrentCamera
		if cam then Effekte.beben = math.max(Effekte.beben, math.clamp(1 - (cam.CFrame.Position - e.pos).Magnitude / 90, 0, 1) * 0.9) end
	elseif was == "marke" then
		if typeof(e.pos) ~= "Vector3" then return end
		Effekte.ring(e.pos - Vector3.new(0, 1.5, 0), G.farbe(e.team), 4, 0.35)
		if meins then
			ton("tdm_marke", 0.5, if e.fremd then 1 else 0.8)
			if e.fremd and M.gui then M.gui.banner("MARKE", G.farbe(e.team)) end
		else
			ton("tdm_marke", 0.25, 1, e.pos, 40)
		end
		if mehr and type(mehr.akku) == "table" and type(e.team) == "number" then mehr.akku[e.team + 1] = e.akku end
		M.zeigen()
	elseif was == "schwung" then
		if e.team == team then
			uhren.schub = jetzt + (tonumber(e.sek) or 8)
			sagen("TEAM-SCHUB", "Zehn Marken: alle repariert und schneller", ROT, "tdm_schub")
		else
			meldung(if e.team == 0 then "Team Rot hat zehn Marken: schneller und repariert" else "Team Blau hat zehn Marken: schneller und repariert", false)
		end
	elseif was == "verst" then
		if typeof(e.pos) ~= "Vector3" then return end
		local v = T.VERST[tonumber(e.sorte) or 0]
		if not v then return end
		Effekte.ring(e.pos + Vector3.new(0, 0.5, 0), G.SORTENFARBE[e.sorte], 5, 0.4)
		if meins then
			ton("level", 0.5, 1.1)
			if v.id == "tempo" then uhren.tempo = jetzt + v.sek elseif v.id == "spaeher" then uhren.spaeher = jetzt + v.sek elseif v.id == "panzer" then panzer = T.VPLATZ.PANZER end
			meldung(v.n .. ": " .. v.d, true)
		else
			ton("level", 0.2, 1.1, e.pos, 40)
		end
	elseif was == "panzer" then
		if meins then
			panzer = tonumber(e.rest) or 0
			ton("schild", 0.25, 1.5)
		end
		local w = typeof(e.figur) == "Instance" and (e.figur :: any).PrimaryPart
		if w then Effekte.funken(w.Position + Vector3.new(0, 0.6, 0), rgb(150, 210, 255), 0.8) end
	elseif was == "zone" then
		local name = "SENDEZONE " .. (T.ZONE.BUCHSTABE[tonumber(e.nr) or 1] or "A")
		if e.was == "bald" then
			sagen(name, "Öffnet in 10 Sekunden", WEISS, "tdm_funk")
			erklaeren("zone", "Haltet die Sendezone: alle 5 Sekunden ein Punkt", 2.5)
		elseif e.was == "auf" then
			if not e.schluss then sagen(name, "Offen – haltet sie", ROT, "los", 0.9) end
			for _, d in dinge do if d.art == "zone" and d.teil:GetAttribute("Nr") == e.nr then ton("tdm_mast", 0.8, 1, d.teil.Position + Vector3.new(0, 8, 0), 140) end end
		elseif e.was == "punkt" then
			ton("zaehler", if e.team == team then 0.3 else 0.18, if e.team == team then 1.5 else 0.8)
		elseif e.was == "zu" and type(e.punkte) == "table" then
			local a, b = tonumber(e.punkte[1]) or 0, tonumber(e.punkte[2]) or 0
			if a ~= b then meldung((if a > b then "Sendezone zu – Team Rot: +" else "Sendezone zu – Team Blau: +") .. math.max(a, b), (if a > b then 0 else 1) == team) end
		end
	elseif was == "gesucht" then
		if e.was == "neu" then
			if meins then
				sagen("DU WIRST GESUCHT", "Überlebe 30 Sekunden: Das zählt für deine Serie", ROT, "rk_alarm", 0.9)
			elseif e.team ~= team then
				plakat(e)
				ton("rk_alarm", 0.22, 1.1)
			end
		elseif e.was == "gefasst" then
			meldung(if meins then "Du hast den Gesuchten erwischt: 2 Punkte für dein Team" elseif e.team == 0 then "Kopfgeld: 2 Punkte für Team Rot" else "Kopfgeld: 2 Punkte für Team Blau", e.team == team)
			if e.team == team then ton("medaille", 0.4) end
		elseif e.was == "ueberlebt" and meins then
			meldung("Überlebt: Das zählt wie ein Abschuss für deine Serie", true)
		end
	elseif was == "hilfe" then
		if e.an then
			if e.team == team then sagen("VERSTÄRKUNG UNTERWEGS", if M.aus.lohn then nil else "Schneller zurück, Serienlohn früher", GLUT, "tdm_schub", 0.9)
			else meldung(if e.team == 0 then "Verstärkung für Team Rot unterwegs" else "Verstärkung für Team Blau unterwegs", false) end
		end
	elseif was == "schluss" then
		if e.gold then sagen("NÄCHSTER PUNKT GEWINNT", "Gleichstand: 60 Sekunden Verlängerung", ROT, "rk_alarm", 1)
		else sagen("SCHLUSSPHASE", if M.aus.zone or M.aus.marken then nil else "Die Zone in der Mitte ist offen, Marken zählen doppelt", ROT, "rk_alarm", 0.85) end
	end
end

local chipZahl = 0
local function pillen(jetzt: number)
	local z = mehr and mehr.zone
	local frei = not Ansage.slot.Visible and not Ansage.karte.Visible
	leiste.Visible = not (Hud.handy and Ansage.karte.Visible) -- die Startkarte (4 s) braucht den Platz, verdient ist da noch nichts
	local warZ, warG = pille.Visible, gsPille.Visible
	pille.Visible = z ~= nil and frei
	local gs: any = nil
	for _, g in if mehr and type(mehr.gesucht) == "table" then mehr.gesucht else {} do
		if g.team ~= team or g.u == meineId() then gs = g end
	end
	gsPille.Visible = gs ~= nil and frei and not (Hud.handy and steckbrief ~= nil) -- der Steckbrief sagt dasselbe
	if Hud.handy then
		-- Handy: nebeneinander statt untereinander, dann bleibt darunter Platz für Meldungen
		local l, r = Hud.frei(57, 81, 3)
		local zwei = pille.Visible and gsPille.Visible
		local w = math.floor(math.min(196, if zwei then (r - l - 6) / 2 else r - l))
		local m = math.floor(Hud.mitteIn(l, r, if zwei then 2 * w + 6 else w))
		local p1, p2 = UDim2.fromOffset(if zwei then m + math.ceil(w / 2) + 3 else m, 57), UDim2.fromOffset(if zwei then m - math.ceil(w / 2) - 3 else m, 57)
		if pille.Position ~= p1 or pille.Size.X.Offset ~= w then pille.Position, pille.Size = p1, UDim2.fromOffset(w, 24) end
		if gsPille.Position ~= p2 or gsPille.Size.X.Offset ~= w then gsPille.Position, gsPille.Size = p2, UDim2.fromOffset(w, 24) end
	end
	if warZ ~= pille.Visible or warG ~= gsPille.Visible then Hud.platzNeu() end
	if gs then
		setze(gsName, tostring(gs.name))
		setze(gsUhr, tostring(gs.rest))
	end
	local teil: BasePart? = nil
	if z then
		for _, d in dinge do if d.art == "zone" and d.teil:GetAttribute("Nr") == z.nr then teil = d.teil end end
	end
	local halter = if teil then tonumber(teil:GetAttribute("Halter")) or -1 else -1
	local anteil = if teil then tonumber(teil:GetAttribute("Anteil")) or 0 else 0
	local meinDing = if teil then dinge[teil :: Instance] else nil
	local letzter = if meinDing then meinDing.team else nil
	if z then
		local F = if z.bald then WEISS elseif halter == 2 then GLUT elseif halter >= 0 then G.farbe(halter) else WEISS
		setze(pilleBuch, T.ZONE.BUCHSTABE[z.nr] or "?")
		setze(pilleWort, if z.bald then "Zone öffnet gleich" elseif halter == 2 then "Umkämpft" elseif halter == team then "Eure Zone" elseif halter >= 0 then "Zone des Gegners" else "Zone ist frei")
		setze(pilleUhr, if z.bald then tostring(z.bald) elseif z.rest then tostring(z.rest) else "")
		pilleKante.Color, pilleBuch.TextColor3 = F, F
		local pb = pille.Size.X.Offset - 24
		pilleBalken.Size = UDim2.new(0, math.floor(pb * anteil), 0, 3)
		pilleBalken.BackgroundColor3 = G.farbe(letzter)
		zeigerBuch.TextColor3 = F
		if zeigerKante.Color ~= F then zeigerKante.Color = F end
		setze(zeigerBuch, T.ZONE.BUCHSTABE[z.nr] or "?")
		local cam = workspace.CurrentCamera
		if cam and meinDing then setze(zeigerWeit, tostring(math.floor((cam.CFrame.Position - meinDing.teil.Position).Magnitude + 0.5)) .. " m") end
	end
	if zeiger.Adornee ~= teil then (zeiger :: any).Adornee = teil end
	zeiger.Enabled = teil ~= nil and gui.Enabled
	-- was gerade an mir wirkt (am Handy hängt der Steckbrief für einen Augenblick davor)
	local lohnTafel = Hud.imWeg.aufgaben -- „LEVEL 3 geschafft“ hängt am Handy an derselben Stelle
	chips.Visible = not (klein() and steckbrief ~= nil) and not (Hud.handy and lohnTafel ~= nil and lohnTafel.o() ~= nil)
	local wieviele, warBreit = 0, chipZahl
	for id, x in chip do
		local rest: number = if id == "panzer" then panzer else (uhren :: any)[id] - jetzt
		x.f.Visible = rest > 0
		if rest > 0 then
			wieviele += 1
			setze(x.zahl, band(rest))
		end
	end
	if wieviele ~= warBreit then
		chipZahl = wieviele
		-- alle vier zugleich: am Handy schmaler, sonst reichten sie bis auf EINSETZEN
		for _, x in chip do x.f.Size = UDim2.fromOffset(if Hud.handy and wieviele > 3 then 90 else 104, 24) end
		Hud.platzNeu()
	end
end

local pillenAb = 0
function M.bild(dt: number, cam: Camera, wurzel: BasePart?)
	local jetzt = os.clock()
	if not an then
		if next(dinge) then for t in dinge do wegDamit(t) end end
		return
	end
	gui.Enabled = not (M.gui and M.gui.menuOffen)
	abgleichen(jetzt)
	local hier = cam.CFrame.Position
	for _, d in dinge do dingBild(d, dt, jetzt, hier) end
	for i = #kurz, 1, -1 do
		local x = kurz[i]
		if jetzt - x.seit > x.dauer then
			x.g.weg()
			table.remove(kurz, i)
		else
			x.g.bild(dt, jetzt, x.ort)
		end
	end
	figuren(dt, jetzt)
	if next(gesehen) or (umrisse[1] and umrisse[1].Enabled) then umrisseMalen() end
	if zielen then
		if not wurzel or not vorrat(3) or (M.gui and M.gui.menuOffen) then
			zielenAus()
		else
			local ort, himmel = blickpunkt(cam)
			vorschauOrt = ort
			if not vorschau then vorschau = G.warnung(effekte(), T.ORBITAL.R, guete(), true) end
			if ort then vorschau.bild(dt, jetzt, ort, 0) end
			zielWort.Visible = true
			local satellit = mehr and mehr.satellit or 0
			setze(zielWort, if satellit > 0 then "Der Satellit lädt noch" elseif not himmel then "Kein freier Himmel an dieser Stelle" else "Loslassen: Einschlag")
			zielWort.TextColor3 = if himmel and satellit <= 0 then WEISS else rgb(255, 140, 130)
		end
	end
	if jetzt >= pillenAb then
		pillenAb = jetzt + 0.1
		anordnen() -- Handy gedreht oder Fenster geändert?
		pillen(jetzt)
	end
end
M.gestalt = G

return M
