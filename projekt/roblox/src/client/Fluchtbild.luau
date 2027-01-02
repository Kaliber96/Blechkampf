--!strict
-- Zombies, die Flucht am Bildschirm: Funkgerät und Wegweiser, die Leiste zum Zustimmen, der Hubschrauber mit allen, die drin sitzen, und der Film am Ende.
-- Der Server meldet nur den Abschnitt und seine Startzeit (Effekt „flucht“, dazu im Stand); wo der Hubschrauber ist, rechnet jeder Rechner in jedem Bild
-- selbst (shared/Hubschrauber). Main.client ruft B.bild am Ende seines Bildschritts; gibt es wahr zurück, gehört die Kamera dem Film.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local H = require(RS.Shared.Hubschrauber)
local Bau = require(RS.Shared.Bau)
local Netz = require(RS.Shared.Netz)
local Hubbau = require(script.Parent.Hubbau)
local FX = require(script.Parent.Bosseffekt)
local Ansage = require(script.Parent.Ansage)
local AuraLeben = require(script.Parent.AuraLeben)
local Glas = require(script.Parent.Glas)
local Hud = require(script.Parent.Hud)
local Lack = require(RS.Shared.Lack)
local Leistung = require(script.Parent.Leistung)
local Text = require(script.Parent.Text)
local Ton = require(script.Parent.Ton)

local B = {}
local rgb = Color3.fromRGB
local ORANGE, GRUEN, WEISS, GRAU, TINTE = rgb(255, 168, 72), rgb(80, 232, 160), rgb(244, 248, 255), rgb(200, 210, 224), rgb(12, 26, 20)
local spieler = Players.LocalPlayer
B.eingabe = nil :: (() -> string)?
B.verdeckt = nil :: (() -> boolean)?
B.SICHT = 62 -- Blickwinkel im Film

local function neu(klasse: string, e: { [string]: any }, eltern: Instance?): any
	local i: any = Instance.new(klasse)
	for k, v in e do i[k] = v end
	if eltern then i.Parent = eltern end
	return i
end
local function setz(o: any, was: string, wert: any)
	if o[was] ~= wert then o[was] = wert end
end

local z = { p = nil :: string?, bis = 0, t0 = 0, runde = 0, gerufen = false, ich = false, ja = 0, noetig = 1, sitze = {} :: { any }, weg = nil :: { Vector3 }? }
B.zustand = z
local imMatch = false -- Zombies laufen gerade (aus dem Stand)
local function eingabe(): string return if B.eingabe then B.eingabe() else "tastatur" end
local function sitzNr(): number?
	for _, s in z.sitze do
		if s.uid == spieler.UserId then return s.sitz end
	end
	return nil
end
-- Sitzt man selbst schon drin (oder läuft der Film)? Dann ruht die eigene Steuerung
function B.sitzt(): boolean return (z.p == "warten" or z.p == "film") and sitzNr() ~= nil or z.p == "film" end

-- ---------- Uhr des Hubschraubers: läuft mit den Bildern, folgt sanft der Zeit des Servers ----------
local uhr = 0
local function uhrStellen() uhr = workspace:GetServerTimeNow() - z.t0 end
local function uhrWeiter(dt: number)
	uhr += dt
	local fehlt = workspace:GetServerTimeNow() - z.t0 - uhr
	if math.abs(fehlt) > 0.6 then uhr += fehlt else uhr += fehlt * math.min(1, dt * 1.5) end
end

-- ---------- Funkgerät ----------
local funk: { m: Model, lampen: { BasePart }, licht: PointLight? }? = nil
local function funkBauen()
	if funk then return end
	local m = Hubbau.funk(Leistung.stufe)
	for _, t in m:GetChildren() do
		if t:IsA("BasePart") then t.CFrame = CFrame.new(H.FUNK) * t.CFrame end
	end
	m.Parent = workspace
	local lampen: { BasePart } = {}
	for _, t in m:GetChildren() do
		if t:IsA("BasePart") and t.Name == "Lampe" then table.insert(lampen, t) end
	end
	local spitze = lampen[1]
	funk = { m = m, lampen = lampen, licht = if Leistung.stufe >= 2 and spitze then neu("PointLight", { Color = ORANGE, Range = 18, Brightness = 0, Shadows = false }, spitze) else nil }
end
local function funkWeg()
	if funk then funk.m:Destroy() end
	funk = nil
end

-- ---------- Wegweiser: Schild über dem Ziel mit Entfernung, Lichter am Boden ----------
local schild: { gui: BillboardGui, ort: BasePart, name: TextLabel, weit: TextLabel }? = nil
local function schildZeigen(wo: Vector3?, name: string)
	if not wo then
		if schild then schild.gui.Enabled = false end
		return
	end
	if not schild then
		local ort: BasePart = neu("Part", { Name = "Fluchtziel", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one * 0.2 }, workspace)
		local g: BillboardGui = neu("BillboardGui", { AutoLocalize = false, Name = "Fluchtschild", Adornee = ort, Size = UDim2.fromOffset(148, 40), AlwaysOnTop = true, LightInfluence = 0, ResetOnSpawn = false })
		local f: Frame = neu("Frame", { Size = UDim2.fromScale(1, 1) }, g)
		Glas.tafel(f, 10, ORANGE, 0.3)
		local function zeile(y: number, h: number, gr: number, farbe: Color3): TextLabel
			local l: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, 8, y, 0), Size = UDim2.new(1, -16, h, 0), Text = "", TextScaled = true, Font = Enum.Font.GothamBold, TextColor3 = farbe }, f)
			neu("UITextSizeConstraint", { MaxTextSize = gr, MinTextSize = 8 }, l)
			return l
		end
		schild = { gui = g, ort = ort, name = zeile(0.08, 0.46, 15, WEISS), weit = zeile(0.54, 0.38, 12, ORANGE) }
		g.Parent = spieler:WaitForChild("PlayerGui")
		Text.beobachten(g)
	end
	local s = schild :: any
	s.gui.Enabled = true
	setz(s.ort, "CFrame", CFrame.new(wo))
	setz(s.name, "Text", name)
	local cam = workspace.CurrentCamera
	local d = if cam then (cam.CFrame.Position - wo).Magnitude else 0
	setz(s.weit, "Text", math.max(1, math.floor(d / 3.5 + 0.5)) .. " m")
	setz(s.gui, "Enabled", d > 9)
end
local lichter: { BasePart } = {}
local lichterVon: any = nil
local function wegZeigen(weg: { Vector3 }?)
	if weg == lichterVon then return end
	lichterVon = weg
	for _, p in lichter do p:Destroy() end
	table.clear(lichter)
	if not weg then return end
	for i = 1, #weg - 1 do
		local a, b = weg[i], weg[i + 1]
		if (b - a).Magnitude < 0.5 then continue end
		table.insert(lichter, neu("Part", { Name = "Fluchtlicht", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Color = ORANGE, Transparency = 0.4,
			Size = Vector3.new(0.55, 0.08, 2.4), CFrame = CFrame.lookAt(a, b) + Vector3.new(0, 0.06, 0) }, workspace))
	end
end

-- ---------- Leiste: zustimmen, Zeit ----------
local gui: ScreenGui? = nil
local karte: Frame
local oben: TextLabel
local unten: TextLabel
local knopf: TextButton
local function karteLegen()
	if not gui then return end
	local y = if Hud.pauseKarte then 122 else 68
	if Hud.handy then
		local l, r = Hud.frei(y, y + 48, 3)
		local b = math.min(440, r - l)
		karte.Position, karte.Size = UDim2.fromOffset(math.floor(Hud.mitteIn(l, r, b)), y), UDim2.fromOffset(b, 48)
	else
		karte.Position, karte.Size = UDim2.new(0.5, 0, 0, y), UDim2.new(1, -16, 0, 48)
	end
end
local function karteZeigen(an: boolean)
	if not gui then
		if not an then return end
		local g: ScreenGui = neu("ScreenGui", { AutoLocalize = false, Name = "Fluchtkarte", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 4 })
		karte = neu("Frame", { Name = "Karte", AnchorPoint = Vector2.new(0.5, 0), Visible = false }, g)
		neu("UISizeConstraint", { MaxSize = Vector2.new(440, 48) }, karte)
		Glas.tafel(karte, 12, ORANGE, 0.3)
		local function zeile(name: string, y: number, h: number, gr: number, font: Enum.Font, farbe: Color3): TextLabel
			local l: TextLabel = neu("TextLabel", { Name = name, BackgroundTransparency = 1, Position = UDim2.fromOffset(12, y), Size = UDim2.new(1, -24, 0, h), Text = "", TextScaled = true, Font = font, TextColor3 = farbe, TextXAlignment = Enum.TextXAlignment.Left }, karte)
			neu("UITextSizeConstraint", { MaxTextSize = gr, MinTextSize = 8 }, l)
			return l
		end
		oben = zeile("Oben", 5, 21, 16, Enum.Font.GothamBold, WEISS)
		unten = zeile("Unten", 26, 16, 13, Enum.Font.GothamMedium, GRAU)
		knopf = neu("TextButton", { Name = "Zustimmen", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(128, 38), Text = "", TextScaled = true, Font = Enum.Font.GothamBold, TextColor3 = TINTE, BackgroundColor3 = GRUEN, BorderSizePixel = 0, Visible = false }, karte)
		neu("UICorner", { CornerRadius = UDim.new(0, 9) }, knopf)
		neu("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, knopf)
		neu("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 8 }, knopf)
		knopf.Activated:Connect(function() B.zustimmen() end)
		g.Parent = spieler:WaitForChild("PlayerGui")
		Text.beobachten(g)
		gui = g
	end
	if an then karteLegen() end
	if karte.Visible == an then return end
	karte.Visible = an
	Hud.fluchtKarte = an
	Hud.toasts()
end
table.insert(Hud.beiPlatz, function()
	if gui and karte.Visible then karteLegen() end
end)
Hud.imWeg.fluchtKarte = { rang = 3, o = function(): (number?, number, number, number)
	if not gui or not karte.Visible or not Hud.handy then return nil, 0, 0, 0 end
	local m, b, y = karte.Position.X.Offset, karte.Size.X.Offset, karte.Position.Y.Offset
	return m - b / 2, y, m + b / 2, y + 48
end }
function B.kannZustimmen(): boolean return z.p == "angebot" and z.gerufen and not z.ich end
function B.zustimmen()
	if B.kannZustimmen() then Netz.holen("Aktion"):FireServer("zmOrt", "flucht:ja") end
end
-- J oder Steuerkreuz rechts: der Flucht zustimmen, wo immer man gerade ist
function B.taste(k: Enum.KeyCode): boolean
	if (k == Enum.KeyCode.J or k == Enum.KeyCode.DPadRight) and B.kannZustimmen() then
		B.zustimmen()
		return true
	end
	return false
end
-- Am Handy ist oben nur Platz für eine Leiste: Muss man abstimmen oder geht es gleich los, weicht die Pausenkarte; sonst steht der Hinweis auf ihr
function B.vorrang(): boolean return Hud.handy and (B.kannZustimmen() or z.p == "vorlauf") end
local function karteFuellen()
	local rest = math.max(0, math.ceil(z.bis - os.clock()))
	local a, b, k = nil :: string?, "", false
	if z.p == "angebot" then
		if not z.gerufen then
			a, b = "FLUCHT MÖGLICH", "Ruf den Hubschrauber am Funkgerät"
		else
			a, b = "Flucht: " .. z.ja .. " von " .. z.noetig .. " Stimmen", if z.ich then "Wartet auf die anderen" else "Danach kommt eine schwere Welle mit Boss"
			k = not z.ich
		end
	elseif z.p == "vorlauf" then
		a, b = "Fluchtwelle in " .. rest .. " s", "Besiegt den Kettenwächter"
	elseif z.p == "anflug" then
		a, b = "Landung in " .. rest .. " s", "Folge den Lichtern auf das Dach"
	elseif z.p == "warten" then
		a, b = "Abflug in " .. rest .. " s", if sitzNr() then "Du bist drin und in Sicherheit" else "Steig an der offenen Tür ein"
	end
	if not a or (Hud.handy and Hud.pauseKarte) or (B.verdeckt and B.verdeckt()) or (Ansage.karte :: any).Visible then
		karteZeigen(false)
		return
	end
	karteZeigen(true)
	setz(oben, "Text", a)
	setz(unten, "Text", b)
	setz(knopf, "Visible", k)
	local breit = if k then -152 else -24
	setz(oben, "Size", UDim2.new(1, breit, 0, 21))
	setz(unten, "Size", UDim2.new(1, breit, 0, 16))
	local e = eingabe()
	setz(knopf, "Text", if e == "tastatur" then "J = ZUSTIMMEN" else "ZUSTIMMEN")
end

-- ---------- Was man hier tun kann (ZmOrte fragt nach, der Druck läuft über „zmOrt“) ----------
local function flachWeit(a: Vector3, b: Vector3): number return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude end
function B.fund(pos: Vector3): any
	if z.p == "angebot" and not z.ich and flachWeit(pos, H.FUNK) < 7.5 and math.abs(pos.Y - H.FUNK.Y) < 6 then
		return { id = "flucht:funk", a = { n = "Funkgerät", d = "Danach kommt eine schwere Welle mit Boss", preis = 0 }, frei = true, art = "flucht", ware = "funk" }
	end
	if z.p == "warten" and not sitzNr() then
		local tuer = H.lage("steht", 0) * H.TUER
		if flachWeit(pos, tuer) < H.NAH - 1.5 and math.abs(pos.Y - tuer.Y) < 6 then
			local voll = #z.sitze >= #H.SITZE
			return { id = "flucht:ein", a = { n = "Hubschrauber", d = "Steig an der offenen Tür ein", preis = 0, grund = if voll then "Alle Plätze sind besetzt" else nil }, frei = not voll, art = "flucht", ware = "ein" }
		end
	end
	return nil
end

-- ---------- Die Roboter im Hubschrauber ----------
type Gast = { uid: number, id: any, f: Model, w: BasePart, um: CFrame, kopf: Motor6D?, rumpf: Motor6D?, beine: { Motor6D }, nr: number, takt: number }
local gaeste: { Gast } = {}
local function gelenk(f: Model, name: string): Motor6D?
	local g = f:FindFirstChild(name, true)
	return if g and g:IsA("Motor6D") then g else nil
end
local function drehen(f: Model, name: string, x: number, y: number, zz: number)
	local g = gelenk(f, name)
	if g then g.C0 *= CFrame.Angles(math.rad(x), math.rad(y), math.rad(zz)) end
end
local function gastBauen(s: any, nr: number): Gast?
	local farbe = if typeof(s.farbe) == "Color3" then s.farbe else rgb(150, 160, 170)
	local f: Model = Bau.roboter({ name = "Fluchtgast", farbe = farbe, akzent = farbe, arm = s.arm, hut = s.hut, skin = s.skin, aura = s.au, waffe = s.wi, team = false } :: any)
	Lack.auf(f:FindFirstChild("Waffe"), tonumber(s.lack) or 0)
	local hum = f:FindFirstChildOfClass("Humanoid")
	if hum then hum:Destroy() end
	local w = f.PrimaryPart
	if not w then
		f:Destroy()
		return nil
	end
	for _, t in f:GetDescendants() do
		if t:IsA("BasePart") then t.CanCollide, t.CanQuery, t.CanTouch, t.Massless = false, false, false, true end
	end
	w.Anchored = true
	-- Hüfthöhe: Die Beine beginnen dort, wo G_BeinL sitzt
	local huefte = -0.78
	local bein = gelenk(f, "G_BeinL")
	if bein and bein.Part0 then huefte = (w.CFrame:Inverse() * bein.Part0.CFrame * bein.C0).Position.Y end
	-- hinsetzen: Oberschenkel nach vorn, Unterschenkel hängen, Waffe quer auf den Knien
	local beine = {}
	for i, seite in { "L", "R" } do
		drehen(f, "G_Bein" .. seite, 84, if i == 1 then 5 else -5, 0)
		drehen(f, "G_Knie" .. seite, -78, 0, 0)
		local g = gelenk(f, "G_Knie" .. seite)
		if g then table.insert(beine, g) end
	end
	drehen(f, "G_ArmR", -16, 0, 0)
	drehen(f, "G_ArmL", 24, 0, 0)
	f.Name = "Fluchtgast"
	f.Parent = workspace
	return { uid = s.uid, id = s.id, f = f, w = w, um = CFrame.new(0, -huefte, 0), kopf = gelenk(f, "G_Kopf"), rumpf = gelenk(f, "G_Rumpf"), beine = beine, nr = nr, takt = math.random() * 6 }
end
-- höchstens einer je Bild: So ruckelt es nicht, wenn mehrere auf einmal kommen. Man selbst sitzt immer vorn in der Tür
local function gaesteNeu()
	for i = #gaeste, 1, -1 do
		local da = false
		for _, s in z.sitze do
			if s.id == gaeste[i].id then da = true end
		end
		if not da then
			gaeste[i].f:Destroy()
			table.remove(gaeste, i)
		end
	end
	local ich = sitzNr()
	for _, s in z.sitze do
		local da: Gast? = nil
		for _, g in gaeste do
			if g.id == s.id then da = g end
		end
		local nr: number = s.sitz
		if ich and ich > 1 then nr = if nr == ich then 1 elseif nr == 1 then ich else nr end
		if da then
			da.nr = nr
		else
			local g = gastBauen(s, nr)
			if g then table.insert(gaeste, g) end
			return
		end
	end
end
-- Die echten Figuren stehen unsichtbar am Sitz. Was der Bildschirm an ihnen selbst zeichnet (Auren, Anbauten), verschwindet hier
local versteckAb = 0
local function figurenVerstecken(jetzt: number)
	local alle = jetzt >= versteckAb
	if alle then versteckAb = jetzt + 0.4 end
	for _, s in z.sitze do
		local sp = Players:GetPlayerByUserId(s.uid)
		local c = sp and sp.Character
		if not c or not (alle or sp == spieler) then continue end
		AuraLeben.verbergen(c) -- sie liegt nicht in der Figur, und der Gast trägt seine eigene
		for _, t in c:GetDescendants() do
			if t:IsA("BasePart") then
				if t.LocalTransparencyModifier ~= 1 then t.LocalTransparencyModifier = 1 end
			elseif alle and (t:IsA("ParticleEmitter") or t:IsA("BillboardGui") or t:IsA("Light")) and (t :: any).Enabled then
				(t :: any).Enabled = false
			end
		end
	end
end

-- ---------- Hubschrauber ----------
type Flug = { h: Hubbau.Hub, dreh: number, tempo: number, blick: CFrame, laut: { any }, abgas: { ParticleEmitter }, fetzen: { BasePart }, orte: { CFrame }, zufall: { { number } }, staubAb: number, funkAb: number, gelandet: boolean, stufe: number }
local flug: Flug? = nil
B.flug = function(): any return flug end -- (für die Prüfungen)
local function flugBauen(): Flug
	local stufe = math.clamp(Leistung.stufe, 1, 3)
	local h = Hubbau.bauen(stufe)
	local abgas = {}
	local kern = h.fest.teile[1]
	for _, o in h.abgas do
		local a: Attachment = neu("Attachment", { CFrame = h.fest.orte[1]:Inverse() * CFrame.new(o) * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.Angles(math.rad(-20), 0, 0) }, kern)
		table.insert(abgas, neu("ParticleEmitter", { Name = "Funkeln", Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(rgb(255, 200, 110), rgb(255, 96, 40)), LightEmission = 0.9, Rate = 6 * stufe, Lifetime = NumberRange.new(0.35, 0.8),
			Speed = NumberRange.new(7, 13), SpreadAngle = Vector2.new(12, 12), Drag = 2, Size = NumberSequence.new(0.3, 0), Acceleration = Vector3.new(0, 1.5, 0) }, a))
		table.insert(abgas, neu("ParticleEmitter", { Name = "Dunst", Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(rgb(120, 116, 112)), Rate = 5 * stufe, Lifetime = NumberRange.new(0.7, 1.4), Speed = NumberRange.new(5, 9),
			SpreadAngle = Vector2.new(9, 9), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40), Size = NumberSequence.new(0.7, 2.6), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 1) }) }, a))
	end
	-- Blechschnipsel und Papier, die der Wind der Rotoren im Kreis treibt
	local fetzen, orte, zufall = {}, {}, {}
	local FARBE = { rgb(186, 178, 160), rgb(150, 92, 52), rgb(120, 128, 136), rgb(94, 108, 88) }
	for i = 1, ({ 0, 14, 26 })[stufe] do
		local p: BasePart = neu("Part", { Name = "Fetzen", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.SmoothPlastic, Color = FARBE[i % 4 + 1],
			Size = Vector3.new(0.25 + math.random() * 0.4, 0.04, 0.2 + math.random() * 0.3), CFrame = CFrame.new(0, -400, 0) }, h.modell)
		table.insert(fetzen, p)
		table.insert(orte, CFrame.new(0, -400, 0))
		table.insert(zufall, { math.random(), math.random() * 6.28, 0.3 + math.random() * 0.25, 1 + math.random() * 5, math.random() * 6 })
	end
	h.modell.Parent = workspace
	local laut = {}
	for _, q in { { "rk_flug", 0.5, 190, 0.8 }, { "fx_surren", 0.35, 130, 0.62 } } do
		local s, t, l = Ton.anTeil(q[1] :: string, kern, q[2] :: number, q[3] :: number, true, q[4] :: number)
		if s then table.insert(laut, { s = s, t = t, l = l }) end
	end
	return { h = h, dreh = 0, tempo = 0.55, blick = CFrame.Angles(math.rad(-50), 0, 0), laut = laut, abgas = abgas, fetzen = fetzen, orte = orte, zufall = zufall, staubAb = 0, funkAb = 0, gelandet = false, stufe = stufe }
end
local function flugWeg()
	if flug then flug.h.modell:Destroy() end
	flug = nil
	for _, g in gaeste do g.f:Destroy() end
	table.clear(gaeste)
end
local function lageJetzt(): (CFrame, number)
	local a, _, tempo
	if z.p == "warten" then a, _, tempo = H.lage("steht", 0) elseif z.p == "anflug" then a, _, tempo = H.lage("anflug", math.clamp(uhr, 0, H.ANFLUG)) else a, _, tempo = H.lage("abflug", math.max(0, uhr)) end
	return a, tempo
end
local function flugBild(dt: number, jetzt: number)
	local f = flug :: Flug
	local wo, tempo = lageJetzt()
	f.tempo = tempo
	f.dreh = (f.dreh + dt * tempo * 5.4 * 2 * math.pi) % (math.pi * 200)
	-- Suchscheinwerfer: beim Anflug auf den Landeplatz, sonst streift er weich über die Karte
	local lampe = wo * f.h.lampe.um
	local hoehe = wo.Position.Y - H.ORT.Y
	local ziel = if z.p == "warten" then wo * Vector3.new(math.sin(jetzt * 0.5) * 5, 0, -22) elseif z.p == "anflug" then H.ORT + Vector3.new(math.sin(jetzt * 0.8) * 9, 0, math.cos(jetzt * 0.55) * 7) else H.ORT + Vector3.new(40 + math.sin(jetzt * 0.5) * 40, 0, math.cos(jetzt * 0.37) * 22)
	if (ziel - lampe.Position).Magnitude > 1 then
		local blick = lampe:ToObjectSpace(CFrame.lookAt(lampe.Position, ziel)).Rotation
		f.blick = f.blick:Lerp(blick, 1 - math.exp(-dt * 2.4))
	end
	Hubbau.stellen(f.h, wo, f.dreh, f.blick)
	Hubbau.tempo(f.h, tempo)
	Hubbau.kegel(f.h, hoehe)
	f.h.blink.Transparency = if jetzt % 1.3 < 0.12 then 0 else 0.75
	for _, l in f.laut do
		l.s.PlaybackSpeed = l.t * (0.62 + 0.42 * tempo)
		l.s.Volume = l.l * (0.45 + 0.6 * tempo)
	end
	-- Wind am Boden
	local wind = math.clamp(1 - hoehe / 24, 0, 1) * math.clamp((tempo - 0.45) / 0.35, 0.12, 1)
	if wind > 0.05 and jetzt >= f.staubAb then
		f.staubAb = jetzt + ({ 0.16, 0.09, 0.06 })[f.stufe] / math.max(0.35, wind)
		local w, r = math.random() * math.pi * 2, 8 + math.random() * 9
		FX.staub(Vector3.new(wo.Position.X + math.cos(w) * r, H.ORT.Y, wo.Position.Z + math.sin(w) * r), 3 + 4 * wind, 2)
	end
	if f.stufe >= 2 and tempo > 0.7 and jetzt >= f.funkAb then
		f.funkAb = jetzt + 0.25 + math.random() * 0.5
		FX.funken(wo * f.h.abgas[math.random(1, 2)], wo:VectorToWorldSpace(Vector3.new(0, 0.3, 1)), 3)
	end
	if #f.fetzen > 0 then
		for i, q in f.zufall do
			if wind < 0.04 then
				f.orte[i] = CFrame.new(0, -400, 0)
			else
				local u = (jetzt * q[3] * (0.5 + 0.5 * wind) + q[1]) % 1
				local w, r = q[2] + u * 4.6, 5 + u * 17
				f.orte[i] = CFrame.new(H.ORT + Vector3.new(math.cos(w) * r, 0.12 + math.sin(u * math.pi) * q[4] * wind, math.sin(w) * r)) * CFrame.Angles(jetzt * 7 + q[5], w, jetzt * 5 + q[5])
			end
		end
		workspace:BulkMoveTo(f.fetzen, f.orte, Enum.BulkMoveMode.FireCFrameChanged)
	end
	if z.p == "warten" and not f.gelandet then
		f.gelandet = true
		Ton.ton("rk_klack", 0.6, 0.8, H.ORT, 120)
		Ton.ton("fx_dampf", 0.8, 0.8, H.ORT, 120)
		for i = 0, 7 do FX.staub(H.ORT + Vector3.new(math.cos(i * 0.785) * 6, 0, math.sin(i * 0.785) * 6), 5, 3) end
		FX.beben(H.ORT, 0.35)
	end
	-- Die Kabine ist fest, solange er steht – aber nie um jemanden herum, der gerade dort steht
	local c = spieler.Character
	local w = c and c.PrimaryPart
	local da = z.p == "warten" and w ~= nil and not sitzNr() and (wo:PointToObjectSpace(w.Position) * Vector3.new(1, 0, 0.55)).Magnitude > 4.8
	for _, p in f.h.kasten do setz(p, "CanCollide", if z.p == "warten" then p.CanCollide or da else false) end
	-- Sitzende: atmen, schauen sich um, die Beine baumeln
	for _, g in gaeste do
		local s = H.SITZE[g.nr]
		if not s then continue end
		local t = jetzt + g.takt
		g.f:PivotTo(wo * CFrame.new(s.pos) * CFrame.Angles(0, math.rad(s.blick), 0) * g.um)
		if g.kopf then g.kopf.Transform = CFrame.Angles(math.sin(t * 0.9) * 0.07 - 0.04, math.sin(t * 0.55) * 0.4, 0) end
		if g.rumpf then g.rumpf.Transform = CFrame.Angles(math.sin(t * 1.4) * 0.025, 0, math.sin(t * 0.8) * 0.03) end
		if g.nr <= 3 then
			for i, k in g.beine do k.Transform = CFrame.Angles(math.sin(t * 2.1 + i * 1.7) * 0.2 * (0.3 + 0.7 * tempo), 0, 0) end
		end
	end
end

-- ---------- Film ----------
local film = { an = false, von = CFrame.new(), sicht = 70, wort = false, zu = false, ein = 0, schnitt = false }
local versteckt: { [ScreenGui]: boolean } = {}
local BLEIBT = { BlechduellBlende = true, BlechduellAnsage = true }
local function anzeigenWeg()
	local pg = spieler:FindFirstChild("PlayerGui")
	for _, g in if pg then pg:GetChildren() else {} do
		if g:IsA("ScreenGui") and g.Enabled and not BLEIBT[g.Name] then
			versteckt[g] = true
			g.Enabled = false
		end
	end
end
local function filmAus()
	if not film.an then return end
	film.an = false
	for g in versteckt do
		if g.Parent ~= nil then g.Enabled = true end
	end
	table.clear(versteckt)
	local cam = workspace.CurrentCamera
	if cam then cam.FieldOfView = film.sicht end
end
local function namen(): string
	local l = {}
	for _, s in z.sitze do table.insert(l, tostring(s.name)) end
	return table.concat(l, ", ")
end
local function filmBild(cam: Camera, dt: number): boolean
	if z.p ~= "film" and not (z.p == "warten" and sitzNr()) then
		filmAus()
		return false
	end
	if not film.an then
		film.an, film.von, film.sicht, film.wort, film.zu, film.ein = true, cam.CFrame, cam.FieldOfView, false, false, 0
	end
	cam.CameraType = Enum.CameraType.Scriptable
	film.ein += dt
	local soll: CFrame
	if z.p == "warten" then
		soll = H.warteKamera(film.ein)
		film.schnitt = false
		cam.CFrame = film.von:Lerp(soll, H.weich(film.ein / 1.4))
		cam.FieldOfView = film.sicht + (B.SICHT - film.sicht) * H.weich(film.ein / 1.4)
		return true
	end
	anzeigenWeg()
	soll = H.kamera(math.max(0, uhr))
	if not film.schnitt then
		film.schnitt, film.von, film.ein = true, cam.CFrame, 0
		if (film.von.Position - soll.Position).Magnitude > 70 then film.von = soll end -- wer weit weg war, sieht gleich den Landeplatz statt eines Flugs durch die Wände
	end
	cam.CFrame = film.von:Lerp(soll, H.weich(film.ein / 1.6))
	cam.FieldOfView = B.SICHT
	if not film.wort and uhr > 4 then
		film.wort = true
		Ansage.sagen("ENTKOMMEN", namen(), GRUEN, "sieg", 1)
	end
	if not film.zu and uhr > H.FILM - 0.7 then
		film.zu = true
		Ansage.zu(0.6)
	end
	return true
end

-- ---------- Meldungen vom Server ----------
function B.setzen(d: any)
	if type(d) ~= "table" then return end
	local p: string? = if d.p == "aus" then nil else d.p
	local vor = z.p
	-- leer abgeflogen: Er fliegt noch zu Ende, auch wenn die Welle schon vorbei ist
	if not p and vor == "leer" and flug and uhr < H.FILM then return end
	z.p = p
	if not p then
		z.gerufen, z.ich, z.sitze, z.weg = false, false, {}, nil
		return
	end
	z.bis = os.clock() + (tonumber(d.rest) or 0)
	z.runde, z.gerufen, z.ja, z.noetig = d.runde or 0, d.gerufen == true, d.ja or 0, d.noetig or 1
	z.sitze = if type(d.sitze) == "table" then d.sitze else {}
	if d.ich ~= nil then z.ich = d.ich == true end
	if p == "angebot" and vor ~= "angebot" then z.ich = d.ich == true end
	if type(d.weg) == "table" then z.weg = d.weg end
	if type(d.t0) == "number" and (d.t0 ~= z.t0 or p ~= vor) then
		z.t0 = d.t0
		uhrStellen()
	end
	if p ~= vor then
		if p == "angebot" then Ansage.sagen("FLUCHT MÖGLICH", "Ruf den Hubschrauber am Funkgerät", GRUEN, "medaille", 0.9) end
		if p == "vorlauf" then
			Ansage.sagen("DIE FLUCHT BEGINNT", "Besiegt den Kettenwächter", ORANGE, "rk_alarm", 0.9)
		elseif p == "anflug" then
			Ansage.sagen("HUBSCHRAUBER IM ANFLUG", "Auf das Dach", GRUEN, "sieg", 1.1)
		end
	end
end
-- Wer eben zugestimmt hat, erfährt es mit dem nächsten Stand; der Knopf verschwindet sofort
function B.effekt(art: string, d: any)
	if art == "flucht" then B.setzen(d) end
end
function B.stand(s: any)
	local an = type(s) == "table" and s.modus == "zm" and s.phase == "spiel" and type(s.zm) == "table" and not s.untaetig
	imMatch = an
	if an then
		-- Der Stand kommt jede Sekunde: Er holt nach, was verloren ging oder vor dem Dazukommen war
		local d = s.zm.flucht
		if d then B.setzen(d) elseif z.p then B.setzen({ p = "aus" }) end
	else
		z.p, z.gerufen, z.ich, z.sitze, z.weg = nil, false, false, {}, nil
	end
end

-- ---------- Jedes Bild ----------
local langsamAb = 0
function B.bild(dt: number, cam: Camera): boolean
	local jetzt = os.clock()
	local p = z.p
	if p == "film" and uhr > H.FILM + 2 then -- der Server meldet sich nicht mehr: Die Kamera gehört wieder dem Spieler
		z.p, z.sitze = nil, {}
		p = nil
	end
	if p == "leer" and uhr > H.FILM then
		z.p = nil
		p = nil
	end
	local fliegt = imMatch and (p == "anflug" or p == "warten" or p == "film" or p == "leer")
	if fliegt then
		uhrWeiter(dt)
		if not flug then flug = flugBauen() end
		if #z.sitze > 0 or #gaeste > 0 then gaesteNeu() end
		flugBild(dt, jetzt)
		if #z.sitze > 0 then figurenVerstecken(jetzt) end
	elseif flug then
		flugWeg()
	end
	if jetzt >= langsamAb then
		langsamAb = jetzt + 0.12
		if imMatch then funkBauen() else funkWeg() end
		local q = funk
		if q then
			local ruft = p == "angebot"
			local hell = if ruft then 0.5 + 0.5 * math.sin(jetzt * 5) else 0
			for _, l in q.lampen do l.Color = rgb(70, 60, 52):Lerp(ORANGE, if ruft then 0.35 + 0.65 * hell else 0.15) end
			if q.licht then q.licht.Brightness = 2.4 * hell end
		end
		karteFuellen()
		if p == "angebot" and not z.ich then
			schildZeigen(H.FUNK + Vector3.new(0, 6.4, -1), "Funkgerät")
		elseif p == "vorlauf" or p == "welle" or p == "anflug" or (p == "warten" and not sitzNr()) then
			schildZeigen(H.ORT + Vector3.new(0, 12, 0), "Landeplatz")
		else
			schildZeigen(nil, "")
		end
		wegZeigen(if p == "vorlauf" or p == "welle" or p == "anflug" or p == "warten" then z.weg else nil)
		for i, l in lichter do l.Transparency = 0.25 + 0.55 * (0.5 + 0.5 * math.sin(i * 0.7 - jetzt * 5)) end
	end
	return filmBild(cam, dt)
end

function B.start()
	Netz.holen("Effekt").OnClientEvent:Connect(B.effekt)
end

return B
