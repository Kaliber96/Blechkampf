--!strict
-- Klassik: alles, was man von Klmehr.luau sieht und hört – Sonderrunde (Tafel, Licht, Nebel, dicke Köpfe), Schrottring, Rache, Kombos, Zweikampf,
-- neue Fähigkeiten und die Karten-Wahl (neu mischen, Goldkarte, Kombo-Hinweis). Welche Funktionen gerufen werden, steht oben in Mehr.luau.
-- Hier wird nichts entschieden: Der Server sagt, was ist (s.mehr und Ereignisse „kl_…“). Gesendet wird nur „mischen“.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local KP = require(RS.Shared.KlPerks)
local P: any = require(RS.Shared.PerkDaten)
local KB: any = require(RS.Shared.Kartenbild)
local S: any = require(RS.Shared.Sprache)
local Netz: any = require(RS.Shared.Netz)
local Hud: any = require(script.Parent.Hud)
local Glas: any = require(script.Parent.Glas)
local Ansage: any = require(script.Parent.Ansage)
local PerkBild: any = require(script.Parent.PerkBild)
local Leistung: any = require(script.Parent.Leistung)
local Kartenlicht: any = require(script.Parent.Kartenlicht)
local E: any = require(script.Parent.Effekte)
local Ton: any = require(script.Parent.Ton)
local T: any = require(script.Parent.Text)

local M = {}
M.gui = nil :: any
local G: any = nil
local C, V = Color3.fromRGB, Vector3.new
local neu = Hud.neu
local WEISS, AKZENT, BG = Hud.WEISS, Hud.AKZENT, Hud.BG
local GOLD, GLUT = C(255, 206, 84), C(255, 104, 48)
local ich = Players.LocalPlayer

-- Neue Töne: Nummern und Ersatz auch in toene-klassik.md
local NEUE_TOENE: { [string]: any } = {
	kl_sonder = { id = { 9125404340 }, ersatz = { "zaehler", 0.7 } },
	kl_ring = { id = { 9116389876 }, ersatz = { "laden", 0.4, 0.5 } },
	kl_entsch = { id = { 9119661511 }, ersatz = { "zaehler", 0.6 } },
}
for name, e in NEUE_TOENE do
	if Ton.NEU and not Ton.NEU[name] then Ton.NEU[name] = e end
end
local function ton(name: string, tempo: number?, laut: number?, ort: Vector3?, weit: number?) Ton.ton(name, tempo, laut, ort, weit) end

local gui: ScreenGui = neu("ScreenGui", { AutoLocalize = false, Name = "BlechduellKlassik", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 6 })
M.anzeige = gui
local ordner: Folder? = nil
local function welt(): Folder
	local o = ordner
	if not o or not o.Parent then
		o = Instance.new("Folder")
		o.Name = "KlMehr"
		o.Parent = workspace
		ordner = o
	end
	return o :: Folder
end
local function teil(name: string, groesse: Vector3, farbe: Color3, mat: Enum.Material?, eltern: Instance?): Part
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color, p.Material = name, groesse, farbe, mat or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = eltern or welt()
	return p
end
local function schrift(eltern: Instance, name: string, farbe: Color3, gross: number, mehr: { [string]: any }): TextLabel
	local l: any = neu("TextLabel", { Name = name, BackgroundTransparency = 1, Text = "", Font = Enum.Font.GothamBold, TextColor3 = farbe, TextScaled = true, TextStrokeColor3 = BG, TextStrokeTransparency = 0.45 })
	for k, v in mehr do l[k] = v end
	neu("UITextSizeConstraint", { MaxTextSize = gross, MinTextSize = 8 }, l)
	l.Parent = eltern
	return l
end
local function bildschirm(): (number, number)
	local c = workspace.CurrentCamera
	local v = c and c.ViewportSize
	if v and v.X > 1 then return v.X, v.Y end
	return 1280, 720
end
local function malen(kasten: Frame, id: string, bewegt: boolean?)
	if kasten:GetAttribute("Id") == id then return end
	kasten:ClearAllChildren()
	kasten:SetAttribute("Id", id)
	PerkBild.bild(kasten, id, bewegt == true)
end
-- Roboter mit dieser Nummer (Merkmal „Nr“ der Figur)
local function figurVon(nr: any): Model?
	for _, m in workspace:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("Nr") == nr then return m end
	end
	return nil
end

-- ---------- Tafel: ein Bild oder zwei, ein Name, ein Satz ----------
-- Unter dem Punkteband, nie zwei auf einmal. Steht dort gerade eine Ansage (Ansage.luau), rückt die Tafel darunter.
type Meldung = { t: string, vor: string?, u: string?, namen: { string }?, farbe: Color3, bilder: { string }, sek: number, ton: string?, tempo: number?, ab: number }
local tafel: Frame = neu("Frame", { Name = "Tafel", AnchorPoint = Vector2.new(0.5, 0), Visible = false }, gui)
local tafelRand: UIStroke = Glas.tafel(tafel, 14, AKZENT, 0.16)
tafelRand.Thickness = 2
local tafelMass: UIScale = neu("UIScale", { Scale = 1 }, tafel)
for i = 0, 3 do -- vier Nieten: eine Blechtafel
	local n = neu("Frame", { Name = "Niete", BackgroundColor3 = C(176, 188, 212), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(i % 2, if i % 2 == 0 then 9 else -9, i // 2, if i < 2 then 9 else -9), Size = UDim2.fromOffset(6, 6), ZIndex = 3 }, tafel)
	Hud.rund(n, 3)
	neu("UIGradient", { Rotation = 60, Color = ColorSequence.new(WEISS, C(70, 78, 98)) }, n)
end
local tafelBild: { Frame } = {}
for i = 1, 2 do
	tafelBild[i] = neu("Frame", { Name = "Bild" .. i, BackgroundColor3 = C(12, 15, 27), BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 2 }, tafel)
	Hud.rund(tafelBild[i], 10)
end
local tafelTitel = schrift(tafel, "Titel", AKZENT, 30, { Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 })
local tafelSatz = schrift(tafel, "Satz", WEISS, 16, { TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, ZIndex = 3 })
M.tafel, M.tafelTitel, M.tafelSatz = tafel, tafelTitel, tafelSatz
local schlange: { Meldung } = {}
local tafelBis, tafelFrei, tafelBreit = 0, 0, 330
Hud.imWeg.klTafel = { rang = 3, o = function(): (number?, number, number, number)
	if not tafel.Visible then return nil, 0, 0, 0 end
	local b = bildschirm()
	local x, w = tafel.Position.X.Scale * b + tafel.Position.X.Offset, tafel.Size.X.Offset
	return x - w / 2, 57, x + w / 2, tafel.Position.Y.Offset + tafel.Size.Y.Offset
end }
local function tafelZeigen(m: Meldung)
	local kl = Hud.klein
	local h, b = if kl then 58 else 84, 0
	local seite = h - 14
	for i, f in tafelBild do
		local id = m.bilder[i]
		f.Visible = id ~= nil
		if id then
			f.Position, f.Size = UDim2.fromOffset(18 + (i - 1) * (seite + 6), 7), UDim2.fromOffset(seite, seite)
			malen(f, id, Leistung.stufe >= 2)
			b += seite + 6
		end
	end
	local bw = bildschirm()
	tafelBreit = math.min(bw - 24, (if kl then 330 else 470) + (if #m.bilder > 1 then seite else 0))
	tafel.Size = UDim2.fromOffset(tafelBreit, h)
	tafelTitel.Position, tafelTitel.Size = UDim2.new(0, 24 + b, 0, if kl then 5 else 8), UDim2.new(1, -40 - b, 0, if kl then 22 else 34)
	tafelSatz.Position, tafelSatz.Size = UDim2.new(0, 24 + b, 0, if kl then 28 else 43), UDim2.new(1, -40 - b, 1, if kl then -33 else -49)
	local vor, t = m.vor, m.t
	T.fest(tafelTitel, function(): string return (if vor then S.t(vor) .. ": " else "") .. S.t(t) end)
	tafelTitel.TextColor3, tafelRand.Color = m.farbe, m.farbe
	if m.namen then
		local n = m.namen
		T.fest(tafelSatz, function(): string return table.concat(n, " – ") end)
	else
		tafelSatz:SetAttribute("Fest", nil)
		tafelSatz:SetAttribute("TextDe", nil)
		tafelSatz.Text = m.u or ""
	end
	tafel.Visible = true
	Hud.platzNeu()
	tafelMass.Scale = if Hud.handy then 1 else 1.3
	TweenService:Create(tafelMass, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	tafelBis = os.clock() + m.sek
	if m.ton then ton(m.ton, m.tempo, 0.5) end
end
local function sagen(m: any)
	m.ab = os.clock() + (m.warte or 0)
	table.insert(schlange, m)
	while #schlange > 3 do table.remove(schlange, 1) end
end
M.sagen = sagen
-- Am Handy liegen links die eigenen Fähigkeiten: Reicht der Platz daneben nicht, machen sie der Tafel so lange Platz (wie bei „LEVEL 3 geschafft“)
local eigeneWeg = false
local function eigeneZurueck()
	if not eigeneWeg then return end
	eigeneWeg = false
	local e: any = Hud.teile.eigene
	if e and Hud.wahlUnten == nil and not (G and G.lohn and G.lohn.tafel and G.lohn.tafel.Visible) then e.Visible = true end
end
local tafelY = 0
local schildDa = false
local function tafelSchritt(dt: number)
	local jetzt = os.clock()
	local slot: any = Ansage.slot
	local kl = Hud.klein
	local ziel = (if kl then 58 else 84) + (if slot and slot.Visible then (if kl then 52 else 72) else 0)
	tafelY = if tafel.Visible then tafelY + (ziel - tafelY) * math.min(1, dt * 14) else ziel
	tafel.Position = UDim2.new(0.5, 0, 0, tafelY)
	local tief = if tafel.Visible and not kl then ziel + tafel.Size.Y.Offset + 8 else 0
	if Hud.tafelUnten ~= tief then
		Hud.tafelUnten = tief
		Hud.toasts()
	end
	local sicht = schildDa and not (Hud.handy and Hud.wahlOben < 50)
	if M.schild and M.schild.Visible ~= sicht then M.schild.Visible = sicht end
	if sicht and Hud.teile.band then -- Handy gedreht: Das Band ist jetzt anders breit
		local x = -Hud.teile.band.Size.X.Offset / 2 - 8
		if M.schild.Position.X.Offset ~= x then M.schild.Position = UDim2.new(0.5, x, 0, M.schild.Position.Y.Offset) end
	end
	local karten = Hud.handy and G ~= nil and G.wahlFenster.Visible -- am Handy lägen Tafel und Karten aufeinander
	if tafel.Visible and Hud.handy then
		local h = tafel.Size.Y.Offset
		local l, r = Hud.frei(ziel, ziel + h, 3)
		if r - l < tafelBreit and Hud.teile.eigene and Hud.teile.eigene.Visible then
			eigeneWeg = true
			Hud.teile.eigene.Visible = false
			l, r = Hud.frei(ziel, ziel + h, 3)
		end
		local w = math.min(tafelBreit, r - l)
		if tafel.Size.X.Offset ~= w then tafel.Size = UDim2.fromOffset(w, h) end
		tafel.Position = UDim2.fromOffset(Hud.mitteIn(l, r, w), tafelY)
	end
	if tafel.Visible then
		if jetzt >= tafelBis or karten then
			tafel.Visible = false
			tafelFrei = jetzt + 0.25
			eigeneZurueck()
			Hud.platzNeu()
		end
	elseif karten then
		return
	elseif #schlange > 0 and jetzt >= tafelFrei and not (G and G.menuOffen) then
		for i, m in schlange do
			if jetzt >= m.ab then
				table.remove(schlange, i)
				if jetzt - m.ab < 6 then tafelZeigen(m) end -- Altes nicht nachreichen
				break
			end
		end
	end
end

-- ---------- Schild neben der Uhr: welche Sonderrunde läuft ----------
local schild: Frame = neu("Frame", { Name = "Sonderschild", AnchorPoint = Vector2.new(1, 0), Visible = false }, gui)
local schildRand: UIStroke = Glas.tafel(schild, 10, AKZENT, 0.3)
local schildBild: Frame = neu("Frame", { Name = "Bild", BackgroundTransparency = 1, Position = UDim2.fromOffset(3, 3), ZIndex = 2 }, schild)
local schildText = schrift(schild, "Name", WEISS, 15, { TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2 })
M.schild = schild
local function schildSetzen(s: any)
	schildDa = s ~= nil
	schild.Visible = schildDa and not (Hud.handy and Hud.wahlOben < 50)
	if not s then return end
	local b = bildschirm()
	local kl = Hud.klein
	local band = Hud.teile.band
	local halb = if band then band.Size.X.Offset / 2 else 165
	local h = if kl then 38 else 44
	local breit = if kl or b / 2 - halb < 330 then h else 152
	schild.Position, schild.Size = UDim2.new(0.5, -halb - 8, 0, if kl then 9 else 15), UDim2.fromOffset(breit, h)
	schildBild.Size = UDim2.fromOffset(h - 6, h - 6)
	schildText.Visible = breit > h
	schildText.Position, schildText.Size = UDim2.fromOffset(h + 2, 0), UDim2.new(1, -h - 10, 1, 0)
	schildText.Text, schildText.TextColor3, schildRand.Color = s.n, s.farbe:Lerp(WEISS, 0.25), s.farbe
	malen(schildBild, s.id, false)
end

-- ---------- Kurze Zeichen über dem Fadenkreuz: Was wirkt gerade bei mir? ----------
type Zeichen = { f: Frame, balken: Frame, ab: number, bis: number }
local zeichen: { [string]: Zeichen } = {}
local reihe: Frame = neu("Frame", { Name = "Zeichen", BackgroundTransparency = 1, Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(420, 34) }, gui)
neu("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 6) }, reihe)
M.zeichen = zeichen
Hud.imWeg.klZeichen = { rang = 4, o = function(): (number?, number, number, number)
	if next(zeichen) == nil or not reihe.Visible then return nil, 0, 0, 0 end
	local x, y, w = reihe.Position.X.Offset, reihe.Position.Y.Offset, reihe.Size.X.Offset
	return x - w / 2, y - 26, x + w / 2, y
end }
local function zeichenAus(id: string)
	local z = zeichen[id]
	if z then
		z.f:Destroy()
		zeichen[id] = nil
	end
end
local function zeigen(id: string, text: string, sek: number, farbe: Color3)
	zeichenAus(id)
	local n, aelteste = 0, nil :: string?
	for x, z in zeichen do
		n += 1
		if not aelteste or z.bis < zeichen[aelteste].bis then aelteste = x end
	end
	if n >= 3 and aelteste then zeichenAus(aelteste) end
	local h = if Hud.klein then 26 else 32
	local f: Frame = neu("Frame", { Name = "Z_" .. id, Size = UDim2.fromOffset(if Hud.klein then 118 else 148, h) }, reihe)
	Glas.tafel(f, 9, farbe, 0.42)
	local bild: Frame = neu("Frame", { Name = "Bild", BackgroundTransparency = 1, Position = UDim2.fromOffset(2, 1), Size = UDim2.fromOffset(h - 3, h - 3), ZIndex = 2 }, f)
	malen(bild, id, false)
	schrift(f, "Wort", WEISS, 13, { TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(h + 2, 1), Size = UDim2.new(1, -h - 8, 1, -6), Text = text, ZIndex = 2 })
	local balken: Frame = neu("Frame", { Name = "Zeit", BackgroundColor3 = farbe, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, h + 2, 1, -3), Size = UDim2.new(1, -h - 8, 0, 2), ZIndex = 2 }, f)
	local m: UIScale = neu("UIScale", { Scale = 1.4 }, f)
	TweenService:Create(m, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	zeichen[id] = { f = f, balken = balken, ab = os.clock(), bis = os.clock() + sek }
end
local function zeichenSchritt()
	local jetzt = os.clock()
	local h = if Hud.klein then 26 else 32
	local touch = G ~= nil and G.touch
	local b = bildschirm()
	local n = 0
	for _ in zeichen do n += 1 end
	if Hud.handy then
		-- neben den eigenen Fähigkeiten und unter der Tafel; wird es eng, bleiben nur Bild und Zeit
		reihe.Visible = not (G and G.wahlFenster.Visible)
		local y, l, r = 126, 0, 0
		for _, u in { 126, 146, 200, 112 } do
			l, r = Hud.frei(u - 26, u, 4)
			y = u
			if r - l >= n * 46 then break end
		end
		local je = math.clamp(math.floor((r - l + 6) / math.max(1, n)) - 6, 30, 118)
		local ort, mass = UDim2.fromOffset(math.floor(Hud.mitteIn(l, r, n * (je + 6) - 6)), y), UDim2.fromOffset(n * (je + 6) - 6, 26)
		if reihe.Position ~= ort or reihe.Size ~= mass then
			reihe.Position, reihe.Size = ort, mass
			Hud.platzNeu()
		end
		for _, z in zeichen do
			if z.f.Size.X.Offset ~= je then z.f.Size = UDim2.fromOffset(je, h) end
			(z.f :: any).Wort.Visible = je >= 84
		end
	else
		-- am PC über den drei XP-Zeilen neben dem Fadenkreuz; mehr als drei gibt es so lange nicht
		reihe.Visible = not (G and G.wahlFenster.Visible and G.wahlFenster.AnchorPoint.Y < 0.9)
		reihe.Position = UDim2.new(0.5, if touch and b < 900 then math.min(0, b / 2 - 330) else 0, 0.5, if Hud.klein then -34 else -98)
	end
	if G and G.lohn then G.lohn.wenig = n > 0 end
	for id, z in table.clone(zeichen) do
		if jetzt >= z.bis then
			zeichenAus(id)
		else
			z.balken.Size = UDim2.new((z.bis - jetzt) / (z.bis - z.ab), -(h + 8) * (z.bis - jetzt) / (z.bis - z.ab), 0, 2)
		end
	end
end

-- ---------- Erklärungen beim ersten Mal (je Besuch einmal) ----------
local erklaert: { [string]: boolean } = {}
M.erklaert = erklaert
local function erstesMal(was: string): boolean
	if erklaert[was] then return false end
	erklaert[was] = true
	return true
end

-- ---------- Licht: Finsternis und Nebel ----------
local licht = { art = nil :: string?, d = 0, basis = nil :: any, ziel = nil :: any, luft = nil :: Instance?, nebel = nil :: any, waende = {} :: { Part }, lampe = nil :: Part?, alt = nil :: (() -> ())?, haken = nil :: any }
M.licht = licht
local FARBE_NEBEL = C(176, 190, 204)
local NEBEL_AB, NEBEL_BIS = 7, 46
local function mischt(a: any, b: any, d: number): any
	if typeof(a) == "Color3" then return (a :: Color3):Lerp(b, d) end
	return a + (b - a) * d
end
local function lichtAn(art: string)
	if licht.art == art then return end
	if licht.art == nil and licht.d <= 0 then
		Kartenlicht.pruefen() -- erst das richtige Licht der neuen Karte, dann davon ausgehen
		licht.basis = {
			["Lighting.Brightness"] = Lighting.Brightness, ["Lighting.Ambient"] = Lighting.Ambient, ["Lighting.OutdoorAmbient"] = Lighting.OutdoorAmbient,
			["Lighting.ExposureCompensation"] = Lighting.ExposureCompensation, ["Lighting.EnvironmentDiffuseScale"] = Lighting.EnvironmentDiffuseScale, ["Lighting.EnvironmentSpecularScale"] = Lighting.EnvironmentSpecularScale,
			["Lighting.ColorShift_Top"] = Lighting.ColorShift_Top,
		}
		licht.nebel = { Lighting.FogStart, Lighting.FogEnd, Lighting.FogColor }
		-- So lange gehört das Licht dieser Runde: Kartenlicht.luau stellt es sonst alle vier Sekunden zurück
		licht.alt = Leistung.nachLicht
		licht.haken = function()
			local alt = licht.alt
			if alt and licht.art == nil and licht.d <= 0 then (alt :: () -> ())() end
		end
		Leistung.nachLicht = licht.haken
	end
	licht.art = art
	if art == "dunkel" then
		-- dunkel, aber nie schwarz: Umrisse bleiben ohne Lampe zu erkennen
		licht.ziel = {
			["Lighting.Brightness"] = math.min(0.12, licht.basis["Lighting.Brightness"]), ["Lighting.Ambient"] = C(40, 46, 66), ["Lighting.OutdoorAmbient"] = C(34, 40, 60),
			["Lighting.ExposureCompensation"] = -0.35, ["Lighting.EnvironmentDiffuseScale"] = 0.05, ["Lighting.EnvironmentSpecularScale"] = 0.1, ["Lighting.ColorShift_Top"] = Color3.new(0, 0, 0),
		}
	else
		licht.ziel = { ["Lighting.Brightness"] = licht.basis["Lighting.Brightness"] * 0.55, ["Lighting.Ambient"] = C(120, 130, 142), ["Lighting.OutdoorAmbient"] = C(138, 148, 160) }
	end
	-- Der Himmel und alles Ferne verschwinden hinter Tüchern in der Farbe der Nacht oder des Nebels: Sie wandern mit der Kamera
	local luft = Lighting:FindFirstChildOfClass("Atmosphere")
	if luft then
		licht.luft = luft
		luft.Parent = nil -- mit Atmosphäre wirkt der einfache Nebel nicht
	end
	for i = 1, 5 do
		local w = teil("Schleier", if i == 5 then V(260, 1, 260) else V(260, 150, 1), if art == "dunkel" then C(10, 13, 24) else FARBE_NEBEL)
		w.Transparency = 1
		table.insert(licht.waende, w)
	end
end
local function lichtEnde() -- ganz zurück
	for _, w in licht.waende do w:Destroy() end
	table.clear(licht.waende)
	if licht.luft then
		if not Lighting:FindFirstChildOfClass("Atmosphere") then pcall(function() (licht.luft :: Instance).Parent = Lighting end) end
		licht.luft = nil
	end
	if licht.nebel then
		Lighting.FogStart, Lighting.FogEnd, Lighting.FogColor = licht.nebel[1], licht.nebel[2], licht.nebel[3]
		licht.nebel = nil
	end
	if licht.lampe then
		licht.lampe:Destroy()
		licht.lampe = nil
	end
	if licht.basis then KB.setzen(licht.basis) end
	licht.basis, licht.ziel, licht.d = nil, nil, 0
	if licht.haken and Leistung.nachLicht == licht.haken then Leistung.nachLicht = licht.alt end
	licht.haken, licht.alt = nil, nil
	Kartenlicht.pruefen()
end
local lampen: { [Model]: { Instance } } = {}
local function lampeWeg(m: Model)
	for _, o in lampen[m] or {} do o:Destroy() end
	lampen[m] = nil
end
-- Stirnlampe: Gehäuse, Glas und Kegel an jedem Roboter. Auf „Niedrig“ ohne Kegel; das Glas leuchtet und ein kleiner Schein bleibt überall
local function lampeAn(m: Model)
	local kopf = m:FindFirstChild("Kuppel") :: BasePart?
	if lampen[m] or not kopf or m == ich.Character then return end
	local g = m:GetScale()
	local l: { Instance } = {}
	local function an(name: string, groesse: Vector3, ort: CFrame, farbe: Color3, mat: Enum.Material): Part
		local p = teil(name, groesse, farbe, mat, m)
		p.Anchored, p.Massless = false, true
		p.Shape = Enum.PartType.Cylinder
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0 = kopf, p, ort
		w.Parent = p
		table.insert(l, p)
		return p
	end
	local vorn, hoch = -(kopf :: BasePart).Size.Z * 0.5, (kopf :: BasePart).Size.Y * 0.36
	an("KlLampe", V(0.34, 0.5, 0.5), CFrame.new(0, hoch, vorn - 0.02) * CFrame.Angles(0, math.pi / 2, 0), C(70, 78, 98), Enum.Material.Metal)
	local glas = an("KlLampe", V(0.1, 0.4, 0.4), CFrame.new(0, hoch, vorn - 0.21) * CFrame.Angles(0, math.pi / 2, 0), C(255, 232, 170), Enum.Material.Neon)
	neu("PointLight", { Range = 9 * g, Brightness = 1.1, Color = C(255, 226, 170), Shadows = false }, glas)
	if Leistung.stufe >= 2 then
		neu("SpotLight", { Range = 44, Brightness = 3, Angle = 62, Color = C(255, 232, 184), Face = Enum.NormalId.Left, Shadows = false }, glas)
	end
	lampen[m] = l
end
local lampenAb = 0
local function lichtSchritt(dt: number, cam: Camera)
	if licht.art == nil and licht.d <= 0 then return end
	licht.d = math.clamp(licht.d + (if licht.art then dt / 1.4 else -dt / 1.0), 0, 1)
	local d = licht.d * licht.d * (3 - 2 * licht.d)
	if licht.art == nil and licht.d <= 0 then
		lichtEnde()
		return
	end
	local w = {}
	for k, z in licht.ziel do w[k] = mischt(licht.basis[k], z, d) end
	KB.setzen(w)
	local dunkel = #licht.waende > 0 and licht.waende[1].Color.R < 0.2
	local ab, bis = if dunkel then 70 else NEBEL_AB, if dunkel then 170 else NEBEL_BIS
	Lighting.FogColor = if dunkel then C(10, 13, 24) else FARBE_NEBEL
	Lighting.FogStart, Lighting.FogEnd = 400 + (ab - 400) * d, 600 + (bis - 600) * d
	local hier = cam.CFrame.Position
	local weit = bis + 14
	for i, t in licht.waende do
		t.Transparency = 1 - d
		local a = i * math.pi / 2
		t.CFrame = if i == 5 then CFrame.new(hier + V(0, weit * 0.8, 0)) else CFrame.new(hier + V(math.sin(a) * weit, 20, math.cos(a) * weit)) * CFrame.Angles(0, a, 0)
	end
	-- eigene Lampe: hängt an der Kamera
	if licht.art == "dunkel" then
		local l = licht.lampe
		if not l or not l.Parent then
			l = teil("KlEigenlampe", V(0.2, 0.2, 0.2), WEISS)
			local l1 = l :: Part
			l1.Transparency = 1
			neu("SpotLight", { Range = 60, Brightness = 3.6, Angle = 74, Color = C(255, 236, 196), Face = Enum.NormalId.Front, Shadows = Leistung.stufe >= 3 }, l1)
			neu("PointLight", { Range = 14, Brightness = 0.7, Color = C(255, 226, 180), Shadows = false }, l1)
			licht.lampe = l1
		end
		(l :: Part).CFrame = cam.CFrame * CFrame.new(0, 0.5, 0)
		if os.clock() >= lampenAb then
			lampenAb = os.clock() + 0.5
			for m in table.clone(lampen) do
				if not m.Parent then lampeWeg(m) end
			end
			for _, m in workspace:GetChildren() do
				if m:IsA("Model") and m:GetAttribute("Nr") ~= nil then lampeAn(m) end
			end
		end
	elseif licht.lampe or next(lampen) then
		for m in table.clone(lampen) do lampeWeg(m) end
		if licht.lampe then
			licht.lampe:Destroy()
			licht.lampe = nil
		end
	end
end

-- ---------- Dickschädel: der sichtbare Kopf wächst mit der Trefferfläche ----------
local kopfFertig: { [Instance]: { [Instance]: boolean } } = {}
local function kopfGross(m: Model)
	local mal = m:GetAttribute("KopfMal")
	if type(mal) ~= "number" then return end
	local fertig = kopfFertig[m]
	if not fertig then
		fertig = {}
		kopfFertig[m] = fertig
		m.Destroying:Connect(function() kopfFertig[m] = nil end)
	end
	local f = fertig :: { [Instance]: boolean }
	-- Alles, was am Kopf hängt (Gesicht, Helm, Hut, Skin), auch was später dazukommt
	local kinder: { [Instance]: { any } } = {}
	for _, j in m:GetDescendants() do
		if (j:IsA("Weld") or j:IsA("Motor6D")) and (j :: any).Part0 and (j :: any).Part1 then
			local p0 = (j :: any).Part0
			kinder[p0] = kinder[p0] or {}
			table.insert(kinder[p0], j)
		end
	end
	local function wachsen(t: any, j: any?)
		if not f[t] then
			f[t] = true
			t.Size *= mal
			local netz = t:FindFirstChildOfClass("SpecialMesh")
			if netz and netz.MeshType == Enum.MeshType.FileMesh then netz.Scale *= mal end
			if j then j.C1 = j.C1.Rotation + j.C1.Position * mal end
		end
		for _, k in kinder[t] or {} do
			if not f[k] then
				f[k] = true
				k.C0 = k.C0.Rotation + k.C0.Position * mal
			end
			wachsen(k.Part1, k)
		end
	end
	local kuppel = m:FindFirstChild("Kuppel")
	if kuppel then
		local gelenk: any = nil
		for _, l in kinder do
			for _, j in l do
				if j.Part1 == kuppel then gelenk = j end
			end
		end
		wachsen(kuppel, gelenk)
	end
end
M.kopfGross = kopfGross

-- ---------- Figuren: Merkmale vom Server ----------
local platten: { [Instance]: { Instance } } = {}
local function hautAn(m: Model, art: string)
	local l: { Instance } = {}
	local bauch = m:FindFirstChild("Bauch") :: BasePart?
	if art == "wall" and bauch then
		-- Notpanzer: vier schwere Platten rasten rings um den Rumpf ein, die Fugen glühen
		local g = m:GetScale()
		for i = 0, 3 do
			local dreh = CFrame.Angles(0, i * math.pi / 2, 0)
			for k = 0, 1 do
				local p = teil("KlPanzer", if k == 0 then V(1.5, 1.7, 0.22) * g else V(1.2, 0.14, 0.26) * g, if k == 0 then C(176, 188, 212) else GLUT, if k == 0 then Enum.Material.Metal else Enum.Material.Neon, m)
				p.Anchored, p.Massless = false, true
				local w = Instance.new("Weld")
				w.Part0, w.Part1, w.C0 = bauch, p, dreh * CFrame.new(0, (0.05 - 0.5 * k) * g, -2.2 * g)
				w.Parent = p
				TweenService:Create(w, TweenInfo.new(0.18, Enum.EasingStyle.Back), { C0 = dreh * CFrame.new(0, (0.05 - 0.5 * k) * g, -1.05 * g) }):Play()
				table.insert(l, p)
			end
		end
	elseif art == "start" then
		-- Blitzstart: Flammenzungen an beiden Fersen
		for _, name in { "StiefelL", "StiefelR" } do
			local fuss = m:FindFirstChild(name) :: BasePart?
			if fuss then
				for k = 0, 1 do
					local p = teil("KlFlamme", V(0.3 - 0.12 * k, 0.3 - 0.12 * k, 1.5 - 0.5 * k), if k == 0 then GLUT else C(255, 226, 140), Enum.Material.Neon, m)
					p.Anchored, p.Massless, p.Transparency = false, true, 0.15
					local w = Instance.new("Weld")
					w.Part0, w.Part1, w.C0 = fuss, p, CFrame.new(0, 0.1, 0.9 - 0.2 * k) * CFrame.Angles(-0.25, 0, 0)
					w.Parent = p
					table.insert(l, p)
				end
			end
		end
	end
	return l
end
local function figurenSchritt()
	for m, l in table.clone(platten) do
		local mm = m :: any
		if not mm.Parent or (mm:GetAttribute("Notpanzer") ~= true and mm:GetAttribute("Blitzstart") ~= true) then
			for _, o in l do o:Destroy() end
			platten[m] = nil
		end
	end
	for _, m in workspace:GetChildren() do
		if not m:IsA("Model") or m:GetAttribute("Nr") == nil then continue end
		if m:GetAttribute("KopfMal") then kopfGross(m) end
		if m:GetAttribute("Notpanzer") == true then
			if not platten[m] or not platten[m][1] or platten[m][1].Name ~= "KlPanzer" then
				for _, o in platten[m] or {} do o:Destroy() end
				platten[m] = hautAn(m, "wall")
			end
		elseif m:GetAttribute("Blitzstart") == true and not platten[m] then
			local l = hautAn(m, "start")
			platten[m] = l
			task.delay(6, function()
				if platten[m] == l then
					for _, o in l do o:Destroy() end
				end
			end)
		end
	end
end

-- ---------- Rache: Umriss, nur solange man ihn sieht ----------
local umriss: Highlight? = nil
local racheNr: any = nil
local function racheSchritt(cam: Camera)
	local h = umriss
	if racheNr == nil then
		if h then h.Enabled = false end
		return
	end
	if not h or not h.Parent then
		h = neu("Highlight", { Name = "KlRache", FillTransparency = 0.86, FillColor = GLUT, OutlineColor = GLUT, OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.Occluded, Enabled = false }, gui) :: Highlight
		umriss = h
	end
	local h1 = h :: Highlight
	local m = if h1.Adornee and h1.Adornee.Parent and h1.Adornee:GetAttribute("Nr") == racheNr then h1.Adornee :: Model else figurVon(racheNr)
	h1.Adornee = m
	-- Finsternis und Nebel: Der Umriss verrät nicht mehr, als man dort sieht
	h1.Enabled = m ~= nil and (licht.d <= 0 or (m:GetPivot().Position - cam.CFrame.Position).Magnitude < 40)
end

-- ---------- Schrottring ----------
local ring: any = nil
local rad = { teile = {} :: { any }, felder = {} :: { any }, orte = {} :: { CFrame }, liste = {} :: { BasePart }, ordner = nil :: Folder?, ton = nil :: Sound?, tonTeil = nil :: Part?, groesseAb = 0 }
M.rad = rad
local HOCH = 13
-- Wegweiser zur Mitte: ein Schild am Bildrand, immer in ihrer Richtung; mit Abstand
local weg: Frame = neu("Frame", { Name = "RingWeg", AnchorPoint = Vector2.new(0.5, 0.5), Visible = false }, gui)
local wegRand: UIStroke = Glas.tafel(weg, 12, GLUT, 0.24)
local wegBild: Frame = neu("Frame", { Name = "Bild", BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 4), ZIndex = 2 }, weg)
local wegText = schrift(weg, "Weg", WEISS, 15, { ZIndex = 2 })
-- Die Spitze zeigt vom Schild zur Mitte (zwei halbe Flächen aus dem Bild wären ein Pfeil: hier eine glühende Kante auf der richtigen Seite)
local wegKante: Frame = neu("Frame", { Name = "Glutkante", BackgroundColor3 = GLUT, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 3 }, weg)
Hud.rund(wegKante, 3)
M.weg = weg
local raender: { Frame } = {}
for i = 1, 4 do
	local quer = i <= 2
	raender[i] = neu("Frame", { Name = "Ringrand", BackgroundColor3 = GLUT, BorderSizePixel = 0, Active = false, Visible = false, AnchorPoint = Vector2.new(if i == 4 then 1 else 0, if i == 2 then 1 else 0),
		Position = UDim2.fromScale(if i == 4 then 1 else 0, if i == 2 then 1 else 0), Size = if quer then UDim2.fromScale(1, 0.16) else UDim2.fromScale(0.12, 1), ZIndex = 0 }, gui)
	neu("UIGradient", { Rotation = if i == 1 then 90 elseif i == 2 then 270 elseif i == 3 then 0 else 180, Transparency = Glas.kurve(0, 0.35, 0.5, 0.82, 1, 1) }, raender[i])
end
local function ringWeg()
	ring = nil
	if rad.ordner then rad.ordner:Destroy() end
	rad.ordner, rad.ton, rad.tonTeil = nil, nil, nil
	table.clear(rad.teile)
	table.clear(rad.felder)
	table.clear(rad.liste)
	table.clear(rad.orte)
	weg.Visible = false
	for _, r in raender do r.Visible = false end
end
local function ringRadius(): number
	if not ring then return math.huge end
	return ring.r0 + (ring.r1 - ring.r0) * math.clamp((os.clock() - ring.ab) / ring.dauer, 0, 1)
end
M.ringRadius = ringRadius
local ROST, BLECH, STAHL = C(150, 84, 48), C(146, 158, 186), C(84, 94, 118)
local function ringAn(e: any)
	local warDa = ring ~= nil and ring.x == e.x and ring.z == e.z
	local neuer = { x = e.x, z = e.z, r0 = e.r0, r1 = e.r1, ab = os.clock() + e.vor, dauer = math.max(1, e.dauer) }
	if warDa then
		ring = neuer
		return
	end
	ringWeg()
	ring = neuer
	local o = Instance.new("Folder")
	o.Name = "Schrottring"
	o.Parent = welt()
	rad.ordner = o
	local stufe = Leistung.stufe
	-- Wand: durchscheinende Felder mit glühender Kante am Boden
	local felder = if stufe >= 2 then 28 else 16
	for i = 1, felder do
		local a = teil("Ringfeld", V(4, HOCH, 0.2), GLUT, Enum.Material.ForceField, o)
		a.Transparency = if stufe >= 2 then 0.35 else 0.72
		if stufe < 2 then a.Material = Enum.Material.SmoothPlastic end
		local b = teil("Ringglut", V(4, 0.35, 0.5), GLUT, Enum.Material.Neon, o)
		table.insert(rad.felder, { a = a, b = b, w = i / felder * 2 * math.pi })
	end
	-- Schrott: Bleche, Zahnscheiben, Rohre und Klingen kreisen auf drei Höhen
	local zahl = if stufe >= 3 then 54 elseif stufe == 2 then 32 else 18
	for i = 1, zahl do
		local art = i % 5
		local p: Part
		if art == 0 then
			p = teil("Schrott", V(0.5, 2.6, 2.6), STAHL, Enum.Material.Metal, o)
			p.Shape = Enum.PartType.Cylinder
		elseif art == 1 then
			p = teil("Schrott", V(3.4, 2.4, 0.3), ROST, Enum.Material.CorrodedMetal, o)
		elseif art == 2 then
			p = teil("Schrott", V(4.2, 0.7, 0.7), BLECH, Enum.Material.Metal, o)
			p.Shape = Enum.PartType.Cylinder
		elseif art == 3 then
			p = teil("Schrott", V(1.3, 3.2, 0.25), C(196, 206, 228), Enum.Material.Metal, o)
		else
			p = teil("Schrott", V(2.2, 2.0, 1.6), C(112, 60, 52), Enum.Material.DiamondPlate, o)
		end
		local zufall = (i * 0.618) % 1
		table.insert(rad.teile, { p = p, w = i / zahl * 2 * math.pi, h = 1.4 + zufall * (HOCH - 2.5), ein = (zufall - 0.5) * 1.6, tempo = 0.5 + 0.35 * ((i * 0.377) % 1), dreh = 1.5 + 2.5 * zufall, a = i })
		table.insert(rad.liste, p)
	end
	-- Mitte: Bodenleuchte mit Lichtsäule, von überall zu sehen. Nur knöchelhoch: Man läuft darüber und schießt darüber weg, nichts täuscht Deckung vor
	local boden = V(e.x, 0, e.z)
	for i = 0, 1 do teil("Leuchte", V(3, 0.22, 3), if i == 0 then STAHL else C(58, 66, 88), Enum.Material.DiamondPlate, o).CFrame = CFrame.new(boden + V(0, 0.11 + 0.03 * i, 0)) * CFrame.Angles(0, i * math.pi / 4, 0) end
	for i = 0, 5 do
		teil("Leuchte", V(0.28, 0.16, 1.1), if i % 2 == 0 then C(120, 230, 255) else BLECH, if i % 2 == 0 then Enum.Material.Neon else Enum.Material.Metal, o).CFrame = CFrame.new(boden + V(0, 0.3, 0)) * CFrame.Angles(0, i * math.pi / 3, 0) * CFrame.new(0, 0, -1.25)
	end
	local kopf = teil("Leuchtglas", V(0.3, 1.5, 1.5), C(120, 230, 255), Enum.Material.Neon, o)
	kopf.Shape = Enum.PartType.Cylinder
	kopf.CFrame = CFrame.new(boden + V(0, 0.32, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	if stufe >= 2 then neu("PointLight", { Range = 24, Brightness = 1.6, Color = C(120, 230, 255), Shadows = false }, kopf) end
	local saeule = teil("Lichtsaeule", V(90, 1.5, 1.5), C(120, 230, 255), Enum.Material.Neon, o)
	saeule.Shape, saeule.Transparency = Enum.PartType.Cylinder, 0.72
	saeule.CFrame = CFrame.new(boden + V(0, 45.4, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	-- Klang: ein Lautsprecher wandert an der Wand mit zum nächsten Punkt
	local lt = teil("Rington", V(1, 1, 1), WEISS, nil, o)
	lt.Transparency = 1
	rad.tonTeil = lt
	rad.ton = Ton.anTeil("kl_ring", lt, 0.9, 60, true)
	rad.groesseAb = 0
	ton("rk_alarm", 0.9, 0.4)
	if erstesMal("ring") then
		sagen({ t = "Schrottring", u = "Der Schrott rückt zur Mitte. Draußen verlierst du Leben!", farbe = GLUT, bilder = { "r_ring" }, sek = 3.4 })
	else
		zeigen("r_ring", "Schrottring", 4, GLUT)
	end
end
local function ringSchritt(cam: Camera, wurzel: BasePart?)
	if not ring then return end
	local jetzt = os.clock()
	local r = ringRadius()
	local mitte = V(ring.x, 0, ring.z)
	local da = jetzt >= ring.ab - 3 -- die Wand baut sich drei Sekunden vorher auf
	local auf = math.clamp((jetzt - ring.ab + 3) / 3, 0, 1)
	if da then
		if jetzt >= rad.groesseAb then
			rad.groesseAb = jetzt + (if Leistung.stufe >= 3 then 0.05 else 0.12)
			local breit = 2 * r * math.tan(math.pi / #rad.felder) + 0.1
			local h = math.max(0.4, HOCH * auf)
			for _, f in rad.felder do
				local cf = CFrame.new(mitte) * CFrame.Angles(0, f.w, 0) * CFrame.new(0, 0, -r)
				f.a.Size, f.b.Size = V(breit, h, 0.2), V(breit, 0.35, 0.5)
				f.a.CFrame, f.b.CFrame = cf + V(0, h / 2, 0), cf + V(0, 0.2, 0)
			end
		end
	end
	for i, t in rad.teile do
		rad.orte[i] = if da
			then CFrame.new(mitte) * CFrame.Angles(0, t.w + jetzt * t.tempo * 14 / math.max(14, r), 0) * CFrame.new(0, t.h * auf + 0.5 * math.sin(jetzt * 2 + t.a), -(r + t.ein)) * CFrame.Angles(jetzt * t.dreh, t.a, jetzt * t.dreh * 0.6)
			else CFrame.new(0, -400, 0)
	end
	if not da then
		for _, f in rad.felder do f.a.CFrame, f.b.CFrame = CFrame.new(0, -400, 0), CFrame.new(0, -400, 0) end
	end
	workspace:BulkMoveTo(rad.liste, rad.orte, Enum.BulkMoveMode.FireCFrameChanged)
	local hier = if wurzel then wurzel.Position else cam.CFrame.Position
	local v = V(hier.X - ring.x, 0, hier.Z - ring.z)
	local weit = v.Magnitude
	if rad.tonTeil then rad.tonTeil.CFrame = CFrame.new(mitte + (if weit > 0.1 then v.Unit else Vector3.xAxis) * r + V(0, 3, 0)) end
	-- Anzeige nur, wenn ich selbst mitkämpfe und noch nicht am Ziel bin
	local draussen = wurzel ~= nil and jetzt >= ring.ab and weit > r
	local puls = 0.5 + 0.5 * math.sin(jetzt * 5) -- ruhig, kein Flackern
	for _, x in raender do
		x.Visible = draussen
		if draussen then x.BackgroundTransparency = 0.25 + 0.3 * puls end
	end
	local zeig = wurzel ~= nil and weit > ring.r1 - 2 and (draussen or weit > r - 14 or jetzt < ring.ab + 6)
	weg.Visible = zeig and not (G and G.menuOffen) and not (Hud.handy and G ~= nil and G.wahlFenster.Visible)
	if not zeig then return end
	local bw, bh = bildschirm()
	local h = if Hud.klein then 40 else 52
	local breit = if draussen then (if Hud.klein then 158 else 206) else (if Hud.klein then 96 else 118)
	weg.Size = UDim2.fromOffset(breit, h)
	wegBild.Size = UDim2.fromOffset(h - 8, h - 8)
	malen(wegBild, "r_ring", false)
	wegText.Position, wegText.Size = UDim2.fromOffset(h, 4), UDim2.new(1, -h - 8, 1, -8)
	wegRand.Color = if draussen then GLUT else C(120, 230, 255)
	wegText.TextColor3 = if draussen then C(255, 200, 170) else WEISS
	wegText.Text = if draussen then "Zurück zur Mitte!" else math.ceil(weit) .. " m"
	-- Wo ist die Mitte? Im Bild: darüber. Sonst am Rand, in ihrer Richtung
	local q, sichtbar = cam:WorldToViewportPoint(mitte + V(0, 8, 0))
	local x, y = q.X, q.Y
	local sx = breit / 2 + 14
	local oben, unten = (if Hud.klein then 66 else 96) + h / 2, bh - (if Hud.klein then 74 else 92) - h / 2
	if not sichtbar or q.Z <= 0 or x < sx or x > bw - sx then
		local lokal = cam.CFrame:PointToObjectSpace(mitte)
		local nachRechts = lokal.X >= 0
		x, y = if nachRechts then bw - sx else sx, bh * 0.44
		wegKante.Visible = true
		wegKante.Position, wegKante.Size = UDim2.new(if nachRechts then 1 else 0, if nachRechts then -3 else 3, 0.5, 0), UDim2.new(0, 5, 0.7, 0)
	else
		wegKante.Visible = false
	end
	y = math.clamp(y, oben, unten)
	if Hud.handy then -- nicht auf die Knöpfe; die leuchtende Kante sagt trotzdem, wohin
		local links, rechts = Hud.frei(y - h / 2, y + h / 2, 4)
		if rechts - links < breit then
			y = 57 + h / 2
			links, rechts = Hud.frei(57, 57 + h, 4)
		end
		x = math.clamp(x, links + breit / 2, math.max(links + breit / 2, rechts - breit / 2))
	end
	weg.Position = UDim2.fromOffset(x, y)
end

-- ---------- Wirkungen in der Welt ----------
type Wirkung = { ab: number, bis: number, f: (t: number, jetzt: number) -> (), ende: () -> () }
local wirkungen: { Wirkung } = {}
M.wirkungen = wirkungen
local function wirken(sek: number, f: (t: number, jetzt: number) -> (), ende: () -> ())
	table.insert(wirkungen, { ab = os.clock(), bis = os.clock() + sek, f = f, ende = ende })
end
local function wirkungenSchritt()
	local jetzt = os.clock()
	for i = #wirkungen, 1, -1 do
		local w = wirkungen[i]
		if jetzt >= w.bis then
			table.remove(wirkungen, i)
			w.ende()
		else
			w.f((jetzt - w.ab) / (w.bis - w.ab), jetzt)
		end
	end
end
local function jeStufe(niedrig: number, mittel: number, hoch: number): number return if Leistung.stufe >= 3 then hoch elseif Leistung.stufe == 2 then mittel else niedrig end
local GIFT, GIFTRAND = C(116, 206, 64), C(190, 255, 96)
local function wolke(e: any)
	local o = Instance.new("Folder")
	o.Name = "Giftwolke"
	o.Parent = welt()
	-- Rand: genau so weit wirkt sie; er steht schon vor dem ersten Schaden da
	local n = 14
	for i = 1, n do
		local a = i / n * 2 * math.pi
		teil("Giftrand", V(2 * e.r * math.tan(math.pi / n) * 0.72, 0.16, 0.24), GIFTRAND, Enum.Material.Neon, o).CFrame = CFrame.new(e.pos) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.1, -e.r)
	end
	local grund = teil("Giftgrund", V(0.08, e.r * 2, e.r * 2), GIFT, nil, o)
	grund.Shape, grund.Transparency = Enum.PartType.Cylinder, 0.55
	grund.CFrame = CFrame.new(e.pos + V(0, 0.06, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	local ballen: { any } = {}
	for i = 1, jeStufe(0, 11, 16) do
		local w, r = i * 2.4, e.r * 0.8 * math.sqrt(((i * 0.618) % 1))
		local b = teil("Dampf", V(1, 1, 1), GIFT:Lerp(GIFTRAND, (i * 0.37) % 1 * 0.6), nil, o)
		b.Shape = Enum.PartType.Ball
		table.insert(ballen, { p = b, x = math.cos(w) * r, z = math.sin(w) * r, g = 2.4 + 1.5 * ((i * 0.77) % 1), a = i })
	end
	local sek = e.vor + e.sek
	wirken(sek, function(t: number, jetzt: number)
		local auf = math.clamp(t * sek / math.max(0.1, e.vor), 0, 1)
		local zu = math.clamp((1 - t) * sek / 0.6, 0, 1)
		for _, b in ballen do
			local s = b.g * (0.3 + 0.7 * auf) * (1 + 0.12 * math.sin(jetzt * 2.4 + b.a))
			b.p.Size = V(s, s, s)
			b.p.Transparency = 1 - 0.42 * auf * zu
			b.p.CFrame = CFrame.new(e.pos + V(b.x, 0.7 + 0.5 * math.sin(jetzt * 1.7 + b.a * 2) + t * 0.8, b.z))
		end
	end, function() o:Destroy() end)
	ton("rk_dampf", 1.2, 0.35, e.pos, 50)
end
local function beben(e: any)
	local farbe = if e.meteor then C(255, 140, 50) else C(255, 176, 92)
	E.ring(e.pos + V(0, 0.15, 0), farbe, e.r, if e.meteor then 0.55 else 0.42)
	-- Der Boden reißt strahlenförmig auf, spitze Felszacken stoßen in zwei Wellen nach außen heraus. Die äußeren stehen am Rand der Wirkung
	local o = Instance.new("Folder")
	o.Name = "Beben"
	o.Parent = welt()
	local l: { any }, risse: { any } = {}, {}
	local rissZahl = jeStufe(4, 7, 9)
	for i = 1, rissZahl do
		local w = i / rissZahl * 2 * math.pi + 0.3 * math.sin(i * 2.7)
		local von, knick = e.pos + V(0, 0.07, 0), 0.32 * (if i % 2 == 0 then 1 else -1)
		for k = 0, 1 do
			local bis = von + V(math.cos(w + knick * k), 0, math.sin(w + knick * k)) * e.r * 0.44
			local p = teil("Riss", V(0.34 - 0.14 * k, 0.08, e.r * 0.46), farbe, Enum.Material.Neon, o)
			p.CFrame = CFrame.lookAt((von + bis) / 2, bis)
			table.insert(risse, p)
			von = bis
		end
	end
	local zahl = jeStufe(7, 16, 24)
	for i = 1, zahl do
		local innen = i % 3 == 0
		local a, r = i * 2.399, e.r * (if innen then 0.45 else 0.86)
		local h = (1.5 + 1.3 * ((i * 0.618) % 1)) * (if e.meteor then 1.5 else 1) * (if innen then 0.75 else 1)
		local glut = i % 5 == 0
		local p: any = Instance.new("WedgePart")
		p.Name, p.Size = "Zacke", V(h * 0.34, h, h * 0.5)
		p.Color, p.Material = if glut then farbe else C(98, 88, 84):Lerp(C(58, 52, 56), (i * 0.37) % 1), if glut then Enum.Material.Neon else Enum.Material.Slate
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Parent = o
		table.insert(l, { p = p, cf = CFrame.new(e.pos + V(math.cos(a) * r, 0, math.sin(a) * r)) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, -0.5) * CFrame.Angles(0, i * 1.9, 0), ab = if innen then 0 else 0.12, h = h })
	end
	wirken(1.1, function(t: number)
		for _, s in l do
			local x = math.clamp((t - s.ab) / 0.85, 0, 1)
			local auf = if x < 0.18 then 1 - (1 - x / 0.18) ^ 2 else 1 - math.clamp((x - 0.55) / 0.45, 0, 1) ^ 2
			s.p.CFrame = s.cf * CFrame.new(0, s.h * (0.95 * auf - 0.6), 0)
		end
		for _, p in risse do p.Transparency = math.clamp((t - 0.35) / 0.65, 0, 1) end
	end, function() o:Destroy() end)
	ton("knall", if e.meteor then 0.5 else 0.7, 0.6, e.pos, 80)
	if e.meteor then E.ring(e.pos + V(0, 0.2, 0), C(255, 230, 150), e.r * 0.6, 0.4) end
	if e.u == ich.UserId then zeigen("beben", if e.meteor then "Meteor" else "Nachbeben", 1.2, farbe) end
end
local function stoss(e: any)
	E.ring(e.pos, C(90, 232, 255), 5, 0.3)
	local o = Instance.new("Folder")
	o.Name = "Stoss"
	o.Parent = welt()
	local l: { any } = {}
	for i = 1, jeStufe(4, 8, 10) do
		local p = teil("Luftzug", V(0.12, 0.12, 2.4), C(170, 244, 255), Enum.Material.Neon, o)
		table.insert(l, { p = p, cf = CFrame.lookAt(e.pos, e.pos + e.v) * CFrame.new(math.cos(i * 2.4) * 1.3, math.sin(i * 2.4) * 1.3, 0) })
	end
	wirken(0.35, function(t: number)
		for _, s in l do
			s.p.CFrame = s.cf * CFrame.new(0, 0, -7 * t)
			s.p.Transparency = t
		end
	end, function() o:Destroy() end)
	ton("landung", 0.6, 0.8, e.pos, 60)
end

-- ---------- Karten-Wahl ----------
local wahl = { knopf = nil :: any, strich = nil :: any, stand = nil :: any, karten = nil :: any, gesendet = 0, naechste = nil :: any, kombo = false }
M.wahl = wahl
local function mischen()
	local m = wahl.stand
	if not m or (m.mischen or 0) < 1 or os.clock() - wahl.gesendet < 0.6 or not (G and G.wahlFenster.Visible) then return end
	wahl.gesendet = os.clock()
	ton("laden", 1.35, 0.5)
	Netz.holen("Aktion"):FireServer("mehr", "mischen")
end
M.mischen = mischen
local function kartenBand(b: any, name: string, farbe: Color3, unten: boolean): TextLabel
	local f: Frame = neu("Frame", { Name = name, BackgroundColor3 = farbe:Lerp(C(10, 12, 20), 0.55), BackgroundTransparency = 0.12, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, if unten then 1 else 0), ZIndex = 25 }, b)
	Hud.rund(f, 6)
	neu("UIStroke", { Color = farbe, Thickness = 1.4 }, f)
	return schrift(f, "Wort", WEISS, 13, { Size = UDim2.new(1, -8, 1, -2), Position = UDim2.fromOffset(4, 1), ZIndex = 26 })
end
local function kartenSchmuck(s: any)
	local m = s.mehr
	local karten = G.wahlKarten()
	for i, b in karten do
		local u = s.klWahl and s.klWahl[i]
		if not u or b:GetAttribute("KlFertig") then continue end
		b:SetAttribute("KlFertig", true)
		local buehne = b:FindFirstChild("Buehne")
		local kombo, partner = KP.kombo(s.ups or {}, u.id)
		if kombo and partner and not (s.mehr and s.mehr.aus and s.mehr.aus.kombos) then
			local l = kartenBand(b, "Kombo", kombo.farbe, true)
			local rahmen = l.Parent :: Frame
			local function ort()
				local by = if buehne then buehne.Position.Y.Offset + buehne.Size.Y.Offset else 90
				rahmen.Position, rahmen.Size = UDim2.new(0.5, 0, 0, by - 2), UDim2.new(1, -20, 0, if Hud.klein then 26 else 36)
			end
			ort()
			if buehne then buehne:GetPropertyChangedSignal("Size"):Connect(ort) end
			local n = P.VON[partner].n
			-- oben, was dabei herauskommt, darunter klein, womit
			l.Size = UDim2.new(1, -8, 0.56, 0)
			T.fest(l, function(): string return S.t("Kombo") .. ": " .. S.t(kombo.n) end)
			local mit = schrift(rahmen, "Mit", Hud.GRAU, 11, { Size = UDim2.new(1, -8, 0.42, 0), Position = UDim2.new(0, 4, 0.56, 0), ZIndex = 26 })
			T.fest(mit, function(): string return "+ " .. S.t(n) end)
			if erstesMal("kombo") then wahl.kombo = true end
		end
		if m and m.gold == i then
			-- Goldkarte: goldener Rahmen mit wanderndem Glanz und ein Band
			local r: UIStroke = neu("UIStroke", { Name = "Gold", Color = WEISS, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
			neu("UIGradient", { Name = "Glanz", Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C(168, 104, 20)), ColorSequenceKeypoint.new(0.42, GOLD), ColorSequenceKeypoint.new(0.5, C(255, 246, 206)), ColorSequenceKeypoint.new(0.58, GOLD), ColorSequenceKeypoint.new(1, C(168, 104, 20)) }) }, r)
			-- oben im Bild: Darüber steht, wie selten die Karte ist, darunter vielleicht ein Kombo-Band
			local l = kartenBand(b, "Goldband", GOLD, false)
			local rahmen = l.Parent :: Frame
			local function ort()
				rahmen.Position, rahmen.Size = UDim2.new(0.5, 0, 0, (if buehne then buehne.Position.Y.Offset else 22) + 2), UDim2.new(1, -20, 0, if Hud.klein then 17 else 22)
			end
			ort()
			if buehne then buehne:GetPropertyChangedSignal("Size"):Connect(ort) end
			l.Text = "Gold: 2 Stufen"
			ton("kiste", 1.2, 0.5)
		end
	end
end
local function wahlBauen()
	local f: Frame = G.wahlFenster
	local k: TextButton = neu("TextButton", { Name = "Mischen", Text = "", AutoButtonColor = true, AnchorPoint = Vector2.new(1, 0), Visible = false, ZIndex = 27 }, f)
	Glas.tafel(k, 9, GOLD, 0.2)
	schrift(k, "Wort", WEISS, 15, { Position = UDim2.fromOffset(6, 2), Size = UDim2.new(1, -12, 1, -4), ZIndex = 28 })
	k.Activated:Connect(mischen)
	wahl.knopf = k
	local r: Frame = neu("Frame", { Name = "Naechste", Visible = false, ZIndex = 27 }, f)
	Glas.tafel(r, 9, WEISS, 0.2)
	neu("Frame", { Name = "Bild", BackgroundTransparency = 1, ZIndex = 28 }, r)
	schrift(r, "Vor", Hud.GRAU, 12, { TextXAlignment = Enum.TextXAlignment.Left, Text = "Nächste Runde", ZIndex = 28 })
	schrift(r, "Wort", WEISS, 16, { TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 28 })
	wahl.strich = r
end
local function wahlSchritt()
	local f: Frame = G.wahlFenster
	if not wahl.knopf or not f.Visible then return end
	local m = wahl.stand
	local kl = Hud.klein
	local gefaltet = f.Size.Y.Offset < 60
	local n = if m then m.mischen or 0 else 0
	local fb = f.AbsoluteSize.X
	if fb < 10 then fb = math.min(920, bildschirm() * 0.92) end
	-- Handy: in der Titelzeile des Fensters; sonst eine eigene Leiste darüber
	local menue = if Hud.handy then Hud.MENU_KLEIN + 8 else 0 -- am Handy steht MENÜ rechts daneben (Gui.wahlPlatz)
	local frage: any = f:FindFirstChild("Nachlesen") -- alle Fähigkeiten nachlesen (Faehigkeiten.luau)
	local seite = math.floor((fb - menue - (if kl then 236 + (if frage then 46 else 0) else 0)) / 2) - 12
	local k: TextButton = wahl.knopf
	k.Visible = n > 0 and not gefaltet
	if k.Visible then
		local eingabe = G.eingabe()
		local taste = if eingabe == "touch" then "" elseif eingabe == "pad" then "Y  " else "E  "
		local text = taste .. n
		if k:GetAttribute("Stand") ~= text .. S.sprache then
			k:SetAttribute("Stand", text .. S.sprache)
			T.fest(k:FindFirstChild("Wort"), function(): string return taste .. S.t("Neu mischen") .. " (" .. n .. ")" end)
		end
		k.Position, k.Size = UDim2.new(1, -8 - menue, 0, if kl then 4 else -46), UDim2.fromOffset(if kl then math.clamp(seite, 84, 150) else 200, if kl then 32 else 40)
	end
	local r: any = wahl.strich
	local s = if m and m.naechste then KP.SONDERVON[m.naechste] else nil
	r.Visible = s ~= nil and not gefaltet
	if s then
		local h = if kl then 32 else 40
		r.Position, r.Size = UDim2.fromOffset(8, if kl then 4 else -46), UDim2.fromOffset(if kl then math.clamp(seite, 84, 170) else 270, h)
		r.Bild.Position, r.Bild.Size = UDim2.fromOffset(3, 2), UDim2.fromOffset(h - 4, h - 4)
		r.Vor.Position, r.Vor.Size = UDim2.fromOffset(h + 4, 2), UDim2.new(1, -h - 8, 0, if kl then 11 else 14)
		r.Wort.Position, r.Wort.Size = UDim2.fromOffset(h + 4, if kl then 13 else 17), UDim2.new(1, -h - 8, 0, if kl then 17 else 21)
		if r.Wort:GetAttribute("Id") ~= s.id then
			r.Wort:SetAttribute("Id", s.id)
			r.Wort.Text = s.n
			r.Wort.TextColor3 = s.farbe:Lerp(WEISS, 0.2)
		end
		malen(r.Bild, "r_" .. s.id, false)
	end
	-- Die Überschrift bekommt am Handy nur, was zwischen den beiden Schildern frei bleibt
	local links, rechts = if kl and r.Visible then 14 + r.Size.X.Offset else 0, menue + (if kl and k.Visible then 14 + k.Size.X.Offset else 0)
	local t: any = G.wahlTitel
	if frage then -- PC: über dem Fenster in der Mitte; Handy: in der Titelzeile nur ein Fragezeichen, mehr Platz ist dort nicht
		frage.Visible = not gefaltet
		local wort = if kl then "?" else "Fähigkeiten"
		if frage.Text ~= wort and frage:GetAttribute("TextDe") ~= wort then frage.Text = wort end
		frage.Position = if kl then UDim2.new(1, -28 - rechts, 0, 4) else UDim2.new(0.5, 35, 0, -46)
		frage.Size = UDim2.fromOffset(if kl then 40 else 200, if kl then 34 else 40)
		if kl then rechts += 50 end
	end
	local gr = UDim2.new(1, -links - rechts, 0, 26)
	if t.Size ~= gr then t.Position, t.Size = UDim2.fromOffset(links, 8), gr end
	for _, b in G.wahlKarten() do
		local g = b:FindFirstChild("Gold")
		if g and g:FindFirstChild("Glanz") then g.Glanz.Rotation = (os.clock() * 50) % 360 end
	end
end

-- ---------- Stand ----------
local runde: any = nil -- { nr, sonder, entsch }
local musikAn: Sound? = nil
local function musik(schnell: boolean)
	local _, s = Ton.musikJetzt()
	if musikAn and (not schnell or musikAn ~= s) then
		pcall(function() (musikAn :: Sound).PlaybackSpeed /= 1.12 end)
		musikAn = nil
	end
	if schnell and s and musikAn ~= s then
		s.PlaybackSpeed *= 1.12
		musikAn = s
	end
end
local function aufraeumen()
	runde, racheNr, licht.art = nil, nil, nil
	ringWeg()
	schildSetzen(nil)
	table.clear(schlange)
	tafel.Visible = false
	for id in table.clone(zeichen) do zeichenAus(id) end
	for m in table.clone(lampen) do lampeWeg(m) end
	for _, w in wirkungen do w.ende() end
	table.clear(wirkungen)
	musik(false)
end
M.aufraeumen = aufraeumen
function M.stand(_vor: any, s: any)
	local m = type(s) == "table" and s.modus == "kl" and s.phase == "spiel" and not s.untaetig and s.mehr or nil -- (wer untätig in der Lobby wartet, sieht nichts davon)
	wahl.stand = m
	if not m then
		if runde or ring or next(zeichen) ~= nil then aufraeumen() end
		return
	end
	if s.klWahl then
		kartenSchmuck(s)
		if (m.mischen or 0) > 0 and erstesMal("mischen") then
			-- Am Handy hat unter den Karten nur eine Zeile Platz: erst, wenn „Runde 1: … gewinnt“ gelesen ist
			task.delay(if Hud.klein then 3.6 else 0, function()
				if G.wahlFenster.Visible then G.meldung("Passt keine Karte? Du kannst neu mischen.", true) end
			end)
		end
		if wahl.kombo then
			wahl.kombo = false
			G.meldung("Zwei passende Fähigkeiten ergeben eine Kombo.", true)
		end
	end
	if s.klPhase ~= "kampf" then
		racheNr = nil
		if runde then
			runde = nil
			licht.art = nil
			ringWeg()
			zeichenAus("r_ring")
			schildSetzen(nil)
			musik(false)
		end
		return
	end
	if not runde or runde.nr ~= m.nr then
		runde = { nr = m.nr, sonder = m.sonder, entsch = m.entsch }
		local so = if m.sonder then KP.SONDERVON[m.sonder] else nil
		if so then
			ton("zaehler", 0.8, 0.5)
			sagen({ t = so.n, u = so.d, farbe = so.farbe, bilder = { "r_" .. so.id }, sek = 2.5, ton = "kl_sonder", warte = 1.9 })
			schildSetzen({ id = "r_" .. so.id, n = so.n, farbe = so.farbe })
		else
			schildSetzen(nil)
		end
		if so and so.licht then lichtAn(so.licht) else licht.art = nil end
		if m.entsch then
			ton("kl_entsch", 1, 0.6)
			if erstesMal("entsch") then sagen({ t = "Alles oder nichts", u = if m.ohneRing then "Einem fehlt nur noch ein Sieg." else "Einem fehlt nur noch ein Sieg. Der Schrottring kommt früher!", farbe = GLUT, bilder = { "r_ring" }, sek = 3, warte = 2 }) end
		end
		if (s.ups and (s.ups.start or 0) > 0) then zeigen("start", "Blitzstart", 6, C(255, 134, 44)) end
	end
	musik(m.entsch == true)
	if m.rache ~= racheNr then
		racheNr = m.rache
		if racheNr ~= nil and erstesMal("rache") then G.meldung("Rot umrandet: Wer dich zuletzt zerstört hat. Räche dich!", true) end
	end
end

-- ---------- Ereignisse ----------
function M.effekt(art: any, e: any)
	if type(art) ~= "string" or string.sub(art, 1, 3) ~= "kl_" then return end
	e = e or {}
	if art == "kl_ring" then
		ringAn(e)
	elseif art == "kl_zwei" then
		sagen({ t = "Zweikampf", namen = { tostring(e.a), tostring(e.b) }, farbe = AKZENT, bilder = { "r_zwei" }, sek = 2.4, ton = "zaehler", tempo = 0.7 })
	elseif art == "kl_kombo" then
		for _, c in KP.KOMBOS do
			if c.id == e.id then sagen({ t = c.n, vor = "Kombo", u = c.d, farbe = c.farbe, bilder = { c.a, c.b }, sek = 2.8, ton = "serie", warte = 2.2 }) end
		end
	elseif art == "kl_wolke" then
		wolke(e)
	elseif art == "kl_beben" then
		beben(e)
	elseif art == "kl_stoss" then
		stoss(e)
	elseif art == "kl_koeder" then
		E.ring(e.pos - V(0, 1.8, 0), C(120, 230, 255), 5, 0.4)
		ton("treffer", 0.6, 0.4, e.pos, 50)
	elseif art == "kl_koederAus" then
		E.splitter(e.pos, C(206, 74, 62), 8)
		E.ring(e.pos - V(0, 1.8, 0), C(120, 230, 255), 4, 0.3)
	elseif art == "kl_wall" then
		ton("schild", 0.7, 0.6, e.pos, 60)
		if e.u == ich.UserId then zeigen("wall", "Notpanzer", 3, C(186, 200, 226)) end
	elseif art == "kl_reserve" then
		ton("laden", 1.5, 0.6)
		zeigen("reserve", "Magazin voll", 1.4, GOLD)
	elseif art == "kl_sammler" then
		zeigen("sammler", if e.n == 20 then "+20" else "+10", 1.6, C(110, 226, 110))
	elseif art == "kl_schall" then
		zeigen("boots", "Überschall", 2, C(90, 232, 255))
	elseif art == "kl_burg" then
		zeigen("tank", "Festung", 1.2, C(186, 200, 226))
	elseif art == "kl_rache" then
		ton("medaille", 1, 0.6)
		zeigen("r_rache", "Neu mischen", 2.6, GLUT)
	elseif art == "kl_gold" then
		ton("kiste", 1, 0.6)
	elseif art == "kl_gemischt" then
		ton("patrone", 1.1, 0.4)
	end
end

function M.taste(k: Enum.KeyCode): boolean?
	if (k == Enum.KeyCode.E or k == Enum.KeyCode.ButtonY) and wahl.stand and (wahl.stand.mischen or 0) > 0 and G.wahlFenster.Visible then
		mischen()
		return true
	end
	return nil
end

local figurenAb = 0
function M.bild(dt: number, cam: Camera, wurzel: BasePart?)
	tafelSchritt(dt)
	lichtSchritt(dt, cam)
	if not runde and #wirkungen == 0 and not (G and G.wahlFenster.Visible) then
		-- Die Zeichen laufen auch nach der Runde ab: Sonst bliebe „Schrottring“ bis in die Lobby über dem Fadenkreuz stehen
		if next(zeichen) ~= nil or (G and G.lohn and G.lohn.wenig) then zeichenSchritt() end
		return
	end
	ringSchritt(cam, wurzel)
	wirkungenSchritt()
	zeichenSchritt()
	racheSchritt(cam)
	wahlSchritt()
	if os.clock() >= figurenAb then
		figurenAb = os.clock() + 0.15
		figurenSchritt()
	end
end

function M.start(g: any)
	M.gui, G = g, g
	gui.Parent = ich:WaitForChild("PlayerGui")
	T.beobachten(gui)
	wahlBauen()
	task.spawn(function() Ton.nameVorladen({ "kl_sonder", "kl_ring", "kl_entsch", "rk_dampf" }) end)
end

return M
