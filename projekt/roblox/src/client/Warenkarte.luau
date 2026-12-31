--!strict
-- Zombies: die Karte, die aufgeht, sobald man vor etwas zum Kaufen steht. Links dreht sich die Ware als 3D-Bild, in der Mitte stehen Name und Wirkung,
-- rechts der Knopf mit Preis: grün = reicht, dunkel mit rotem Preis und Balken = so viel fehlt noch, grau = geht gerade nicht (der Grund steht in der Mitte).
-- Hier wird nur gezeigt. Was angeboten wird, sagt ZmOrte.suchen; gekauft wird auf dem Server (ZmKauf)
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local W = require(RS.Shared.ZmWaren)
local Mo = require(RS.Shared.ZmMoebel)
local Bau = require(RS.Shared.Bau)
local Glas = require(script.Parent.Glas)
local Buehne = require(script.Parent.Buehne)
local Leistung = require(script.Parent.Leistung)

local K = {}
local rgb = Color3.fromRGB
local WEISS, TINTE, GRAU = rgb(248, 250, 255), rgb(16, 20, 28), rgb(206, 214, 228)
local GRUEN, ROT, STUMPF, HINWEIS = rgb(44, 190, 104), rgb(255, 128, 112), rgb(52, 58, 72), rgb(255, 196, 140)
local FETT, NORMAL = Enum.Font.GothamBold, Enum.Font.GothamMedium

export type Inhalt = { id: string, art: string, ware: string, wi: number, n: string, d: string, grund: string?, preis: number, preisText: string, punkte: number, stufe: number?, taste: string }

local Hubbau = require(script.Parent.Hubbau)
local ORANGE, BLAU, GOLD = rgb(255, 120, 34), rgb(70, 170, 255), rgb(255, 200, 80)
local ART: { [string]: string } = { automat = "Fähigkeit", waffe = "Waffe", granaten = "Granate", kiste = "Überraschung", werkbank = "Werkbank", schmiede = "Schmiede", ruestung = "Rüstung",
	falle = "Falle", geschuetz = "Verteidigung", strom = "Strom", bahn = "Reise", tuer = "Neuer Raum", hilf = "Mitspieler", auftrag = "Auftrag", sicherung = "Suche", teil = "Suche", abwurf = "Versorgung", flucht = "Flucht" }
local TUN: { [string]: string } = { tuer = "Öffnen", kiste = "Öffnen", werkbank = "Verbessern", schmiede = "Verbessern", strom = "Einschalten", hilf = "Aufhelfen", nehmen = "Nehmen", auftrag = "Annehmen", sicherung = "Einsetzen", teil = "Nehmen", abwurf = "Öffnen" }

function K.farbe(art: string, ware: string): Color3
	if art == "automat" then return W.PERK[ware].farbe end
	if art == "granaten" then return W.GRANATE[ware].farbe end
	if art == "werkbank" or art == "schmiede" then return if ware == "kraft" then ORANGE else BLAU end
	if art == "ruestung" then return if ware == "panzer" then rgb(120, 165, 235) else rgb(60, 220, 140) end
	if art == "bahn" then return rgb(80, 190, 255) end
	if art == "hilf" then return rgb(80, 232, 160) end
	if art == "falle" or art == "geschuetz" then return rgb(255, 92, 70) end
	if art == "abwurf" then return rgb(80, 232, 160) end
	if art == "flucht" then return ORANGE end
	return GOLD
end

local function neu(klasse: string, e: { [string]: any }, eltern: Instance?): any
	local i: any = Instance.new(klasse)
	for k, v in e do i[k] = v end
	if eltern then i.Parent = eltern end
	return i
end
local function schrift(eltern: Instance, n: string, gr: number, font: Enum.Font, farbe: Color3): TextLabel
	local l: TextLabel = neu("TextLabel", { Name = n, BackgroundTransparency = 1, Text = "", Font = font, TextColor3 = farbe, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left }, eltern)
	neu("UITextSizeConstraint", { Name = "Grad", MaxTextSize = gr, MinTextSize = 8 }, l)
	return l
end
local function rund(f: Instance, r: number) neu("UICorner", { CornerRadius = UDim.new(0, r) }, f) end
local function setz(l: any, was: string, wert: any)
	if l[was] ~= wert then l[was] = wert end
end

local tafel: Frame
local groesse: UIScale
local rand: UIStroke
local kasten: Frame
local art: TextLabel
local name: TextLabel
local satz: TextLabel
local knopf: Frame
local taste: TextLabel
local preis: TextLabel
local tun: TextLabel
local spar: Frame -- so viel vom Preis ist schon beisammen
local blitz: Frame
local bild: any, kamera: Camera? = nil, nil
local mitte, weit = Vector3.zero, 5
local wasDa, idDa = "", ""
local dreht = 0
K.tafel = nil :: any

function K.bauen(g: Instance): Frame
	tafel = neu("Frame", { Name = "Kaufhinweis", AnchorPoint = Vector2.new(0.5, 1), Visible = false }, g)
	rand = Glas.tafel(tafel, 16, GOLD, 0.14) -- dichter als sonst: Dahinter steht meist etwas Buntes
	groesse = neu("UIScale", { Name = "Auftritt" }, tafel)
	kasten = neu("Frame", { Name = "Ware", BackgroundColor3 = GOLD, BackgroundTransparency = 0.62, BorderSizePixel = 0, ClipsDescendants = true }, tafel)
	rund(kasten, 11)
	neu("UIGradient", { Rotation = 90, Color = ColorSequence.new(WEISS, rgb(70, 74, 88)) }, kasten)
	art = schrift(tafel, "Art", 12, FETT, GOLD)
	name = schrift(tafel, "Name", 21, FETT, WEISS)
	satz = schrift(tafel, "Wirkung", 14, NORMAL, GRAU)
	satz.TextWrapped = true
	satz.TextYAlignment = Enum.TextYAlignment.Top
	knopf = neu("Frame", { Name = "Knopf", AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = GRUEN, BorderSizePixel = 0 }, tafel)
	rund(knopf, 11)
	neu("UIGradient", { Rotation = 90, Color = ColorSequence.new(WEISS, rgb(170, 178, 190)) }, knopf)
	neu("UIStroke", { Name = "Kante", Color = WEISS, Transparency = 0.6, Thickness = 1.2 }, knopf)
	taste = neu("TextLabel", { Name = "Taste", AnchorPoint = Vector2.new(0, 0.5), Text = "E", Font = FETT, TextSize = 18, TextColor3 = TINTE, BackgroundColor3 = WEISS, BackgroundTransparency = 0.04 }, knopf)
	rund(taste, 8)
	neu("UIStroke", { Color = rgb(150, 160, 180), Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, taste)
	preis = schrift(knopf, "Preis", 18, FETT, WEISS)
	tun = schrift(knopf, "Tun", 13, FETT, WEISS)
	local rinne: Frame = neu("Frame", { Name = "Rinne", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -5), Size = UDim2.new(1, -20, 0, 4), BackgroundColor3 = rgb(20, 24, 32), BackgroundTransparency = 0.3, BorderSizePixel = 0 }, knopf)
	rund(rinne, 2)
	spar = neu("Frame", { Name = "Spar", Size = UDim2.fromScale(0, 1), BackgroundColor3 = GOLD, BorderSizePixel = 0 }, rinne)
	rund(spar, 2)
	blitz = neu("Frame", { Name = "Blitz", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WEISS, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 9 }, tafel)
	rund(blitz, 16)
	K.tafel = tafel
	return tafel
end

-- Höhe der Karte: am Handy und im kleinen Fenster flacher, dafür ohne die kleine Zeile ganz oben
function K.hoch(klein: boolean): number return if klein then 62 else 98 end
function K.anordnen(breit: number, klein: boolean, touch: boolean)
	local hoch = K.hoch(klein)
	local r = if klein then 6 else 9
	local b = hoch - 2 * r
	kasten.Position, kasten.Size = UDim2.fromOffset(r, r), UDim2.fromOffset(b, b)
	local kb, kh = if klein then (if touch then 84 else 112) else 164, if klein then 46 else 62
	knopf.Position, knopf.Size = UDim2.new(1, -r - 2, 0.5, 0), UDim2.fromOffset(kb, kh)
	taste.Visible = not touch
	local t = if klein then 24 else 34
	taste.Position, taste.Size = UDim2.new(0, if klein then 6 else 10, 0.5, -2), UDim2.fromOffset(t, t)
	taste.TextSize = if klein then 14 else 19
	local kl = if touch then 6 else t + (if klein then 11 else 18)
	preis.Position, preis.Size = UDim2.fromOffset(kl, if klein then 5 else 8), UDim2.new(1, -kl - 6, 0, if klein then 17 else 23)
	tun.Position, tun.Size = UDim2.fromOffset(kl, if klein then 22 else 31), UDim2.new(1, -kl - 6, 0, if klein then 13 else 17)
	local mittig = if touch then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	preis.TextXAlignment, tun.TextXAlignment = mittig, mittig
	local x = r + b + (if klein then 8 else 13)
	local w = breit - x - kb - r - (if klein then 8 else 14)
	art.Visible = not klein
	art.Position, art.Size = UDim2.fromOffset(x, 11), UDim2.fromOffset(w, 14)
	name.Position, name.Size = UDim2.fromOffset(x, if klein then 6 else 26), UDim2.fromOffset(w, if klein then 19 else 25)
	satz.Position, satz.Size = UDim2.fromOffset(x, if klein then 26 else 53), UDim2.fromOffset(w, if klein then 31 else 36)
end

-- ---------- Bild der Ware ----------
local function modell(i: Inhalt): Model
	if i.art == "flucht" then
		if i.ware == "funk" then return Hubbau.funk(1) end
		local h = Hubbau.bauen(1)
		for _, g in { h.fest, h.haupt, h.heck, h.lampe } do
			for n, t in g.teile do t.CFrame = g.um * g.orte[n] end
		end
		for _, t in h.kegel do t:Destroy() end
		return h.modell
	end
	if i.art == "automat" then return Mo.bild("perk", i.ware) end
	if i.art == "granaten" then return Mo.bild("granate", i.ware) end
	if i.art == "waffe" or i.art == "nehmen" or ((i.art == "werkbank" or i.art == "schmiede") and i.ware == "kraft") then
		local m: Model = Bau.waffe(i.wi, nil, true)
		m:PivotTo(CFrame.Angles(0, math.rad(90), 0)) -- quer: Von der Seite erkennt man sie am besten
		return m
	end
	return Mo.bild("ware", if i.art == "tuer" then i.ware elseif i.art == "teil" then "sicherung" elseif i.art == "falle" or i.ware == "spule" then i.art .. ":" .. i.ware elseif i.art == "werkbank" or i.art == "schmiede" then "munition" elseif i.art == "ruestung" then i.ware else i.art)
end
local function kameraStellen()
	local kam = kamera
	if not kam then return end
	local w = math.rad(-22) + math.sin(dreht) * math.rad(24)
	kam.CFrame = CFrame.lookAt(mitte + Vector3.new(math.sin(w), 0.26, -math.cos(w)).Unit * weit, mitte)
end
local function bildSetzen(i: Inhalt)
	local was = i.art .. ":" .. i.ware .. ":" .. (if i.art == "waffe" or i.art == "nehmen" or i.ware == "kraft" then i.wi else 0)
	if was == wasDa then return end
	wasDa = was
	if bild then bild:Destroy() end
	local vp, kam = Buehne.viewport(nil, 3)
	vp.Name = "Bild"
	vp:SetAttribute("Was", was)
	vp.Ambient, vp.LightColor, vp.LightDirection = rgb(150, 156, 176), rgb(255, 246, 228), Vector3.new(0.5, -0.8, 1)
	local m = modell(i)
	m.Parent = vp
	-- Maße entlang der Welt: Der Kasten von GetBoundingBox dreht sich mit dem Modell mit
	local a, b = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, t in m:GetDescendants() do
		if t:IsA("BasePart") and t.Transparency < 0.95 then
			local c, g = t.CFrame, t.Size / 2
			local r, o, v = c.RightVector * g.X, c.UpVector * g.Y, c.LookVector * g.Z
			local h = Vector3.new(math.abs(r.X) + math.abs(o.X) + math.abs(v.X), math.abs(r.Y) + math.abs(o.Y) + math.abs(v.Y), math.abs(r.Z) + math.abs(o.Z) + math.abs(v.Z))
			local u, w = c.Position - h, c.Position + h
			a = Vector3.new(math.min(a.X, u.X), math.min(a.Y, u.Y), math.min(a.Z, u.Z))
			b = Vector3.new(math.max(b.X, w.X), math.max(b.Y, w.Y), math.max(b.Z, w.Z))
		end
	end
	local gr = b - a
	mitte = (a + b) / 2
	kam.FieldOfView = 24
	weit = math.max(gr.X, gr.Y, gr.Z * 0.8) / 2 / math.tan(math.rad(12)) * 1.04 + math.min(gr.X, gr.Z) / 2
	bild, kamera, dreht = vp, kam, 0
	kameraStellen()
	vp.Parent = kasten
end

-- ---------- Zeigen ----------
local function auftritt(von: number, sek: number)
	groesse.Scale = von
	TweenService:Create(groesse, TweenInfo.new(sek, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end
function K.zeigen(i: Inhalt)
	local nimm = i.art == "nehmen"
	local farbe = K.farbe(i.art, i.ware)
	if i.id .. i.art ~= idDa then
		idDa = i.id .. i.art
		auftritt(0.88, 0.24)
	end
	bildSetzen(i)
	setz(rand, "Color", farbe)
	setz(kasten, "BackgroundColor3", farbe)
	setz(art, "TextColor3", farbe:Lerp(WEISS, 0.25))
	setz(art, "Text", if i.stufe then "Stufe " .. i.stufe else ART[if nimm then "waffe" else i.art] or "")
	setz(taste, "Text", i.taste)
	setz(name, "Text", i.n)
	setz(satz, "Text", i.grund or i.d)
	setz(satz, "TextColor3", if i.grund then HINWEIS else GRAU)
	local fehlt = i.preis > i.punkte
	local zu = i.grund ~= nil
	setz(preis, "Text", i.preisText)
	setz(preis, "TextColor3", if fehlt then ROT elseif zu then GRAU else WEISS)
	setz(tun, "Text", if i.art == "flucht" and not zu then (if i.ware == "funk" then "Flucht rufen" else "Einsteigen") elseif zu and i.art == "auftrag" then "Für alle" elseif zu then "Geht gerade nicht" elseif fehlt then "Zu wenig Punkte" elseif i.ware == "panzer" then "Verbessern" else TUN[i.art] or "Kaufen")
	setz(tun, "TextColor3", if zu or fehlt then GRAU else WEISS)
	setz(knopf, "BackgroundColor3", if zu or fehlt then STUMPF else GRUEN)
	local rinne = spar.Parent :: Frame
	setz(rinne, "Visible", fehlt and not zu)
	setz(spar, "Size", UDim2.fromScale(if i.preis > 0 then math.clamp(i.punkte / i.preis, 0, 1) else 0, 1))
end
function K.weg() -- beim nächsten Mal geht sie wieder auf
	idDa = ""
end
function K.gekauft()
	if not tafel or not tafel.Visible then return end
	auftritt(1.07, 0.3)
	blitz.BackgroundTransparency = 0.35
	TweenService:Create(blitz, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
end
local gewartet = 0
function K.takt(dt: number)
	if not tafel or not tafel.Visible or not kamera or Leistung.stufe <= 1 then return end -- auf „Niedrig“ steht das Bild still
	gewartet += dt
	if gewartet < 1 / 30 then return end
	dreht += gewartet * 1.1
	gewartet = 0
	kameraStellen()
end

return K
