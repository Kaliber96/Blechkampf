--!strict
-- Nachschlagewerk „Fähigkeiten“: alle Fähigkeiten aus dem Modus Klassik mit demselben Bild und demselben Text wie auf den Karten der Wahl (Wunsch von Kaliber96).
-- Links ein Raster zum Antippen mit Filter nach Art, rechts groß, was gerade gewählt ist: Bild, Name, Seltenheit, Art, Wirkung und wie oft man sie stapeln kann.
-- Im Klassik-Match stehen die eigenen vorn und tragen ihre Stufe. Es hält nichts an: Der Server wählt und zählt weiter, die Uhr der Wahl steht oben im Fenster, und
-- kurz bevor sie abläuft, sind die Karten von selbst wieder da.
-- Flüssig: 3D-Bilder gibt es nur für die Felder, die man gerade sieht. Sie entstehen nacheinander (höchstens zwei je Bild und nicht länger als etwa 3 ms),
-- und beim Schließen verschwindet das ganze Fenster.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
require(RS.Shared.Regeln) -- trägt ein, was es nicht im Angebot gibt
local P: any = require(RS.Shared.PerkDaten)
require(RS.Shared.KlPerks) -- hängt die neuen Fähigkeiten an die Liste
local Sprache = require(RS.Shared.Sprache)
local Text = require(script.Parent.Text)
local Glas = require(script.Parent.Glas)
local Hud = require(script.Parent.Hud)
local PerkBild = require(script.Parent.PerkBild)
local W = require(script.Parent.Werk)
local neu, rund = W.neu, W.rund

local M = {}
M.offen = false
M.KNAPP = 5 -- so viele Sekunden vor dem Ende der Wahl sind die Karten wieder da

local WEISS, TINTE, NACHT = Color3.new(1, 1, 1), Color3.fromRGB(4, 5, 12), Color3.fromRGB(9, 11, 19)
-- Was die Fähigkeit vor allem verändert. In den Daten steht nur, wie selten sie ist; zum Nachschlagen hilft die Art mehr.
M.ARTEN = { { "alle", "Alle" }, { "waffe", "Waffe" }, { "angriff", "Angriff" }, { "schutz", "Verteidigung" }, { "lauf", "Bewegung" } }
M.ART = {} :: { [string]: string }
local GRUPPEN: { [string]: { string } } = {
	waffe = { "rate", "dmg", "bspd", "mag", "rel", "multi", "shotgun", "bigshot", "reserve", "sniper", "bounce", "pierce", "ghost", "home", "split" },
	angriff = { "knock", "crit", "slow", "poison", "dbomb", "glass", "boom", "gren", "lastst", "stun", "chain", "mines", "beben" },
	schutz = { "hp", "regen", "leech", "dodge", "shield", "giant", "thorns", "medkit", "tank", "camper", "phoenix", "sammler", "wall", "koeder", "orbit" },
	lauf = { "spd", "jump", "tiny", "boots", "triple", "adren", "start" },
}
for art, ids in GRUPPEN do
	for _, id in ids do M.ART[id] = art end
end
local ARTNAME: { [string]: string } = {}
for _, a in M.ARTEN do ARTNAME[a[1]] = a[2] end
-- Diese liegen nie auf einer Karte (brauchten fliegende Kugeln oder machten schwächer): Sie stehen ganz hinten und sagen das auch
M.RUHT = {} :: { [string]: boolean }
for _, u in P.LISTE do
	if u.aus then M.RUHT[u.id] = true end
end
local RANG = { c = 1, u = 2, r = 3, e = 4, l = 5 }

type Feld = { id: string, u: any, farbe: Color3, nr: number, knopf: TextButton?, rand: UIStroke?, marke: TextLabel?, bild: any }
type Mass = { b: number, h: number, kl: boolean, rand: number, kopf: number, leiste: number, tafel: number, rb: number, rh: number, spalten: number, zb: number, zh: number, luft: number, bild: number, links: number }
local G: any = nil
local fenster: Frame? = nil
local rolle: ScrollingFrame, tafel: Frame, uhr: TextLabel
local teile: { [string]: any } = {} -- Beschriftungen und Flächen der großen Tafel
local filterKnopf: { [string]: TextButton } = {}
local alle: { Feld } = {} -- in der Reihenfolge, in der sie stehen
local liste: { Feld } = {} -- davon die der gewählten Art
local filter = "alle"
local gewaehlt: string? = nil
local stufen: { [string]: number } = {} -- im Klassik-Match: eigene Fähigkeiten und ihre Stufe
local mass: Mass
local lauf: RBXScriptConnection? = nil
local groesse: RBXScriptConnection? = nil
local ausWahl = false -- von den Karten der Wahl aus geöffnet: Beim Schließen geht es dorthin zurück
local reiterVor: string? = nil
local restVor = math.huge
local zurueckZu: GuiObject? = nil

-- Schrift auf klarem Glas: kräftiger dunkler Umriss wie auf den Karten der Wahl, das Glas bleibt klar
local function schrift(eltern: Instance, name: string, t: string, gross: number, klein: number, farbe: Color3, z: number, mehr: { [string]: any }?): TextLabel
	local l: TextLabel = neu("TextLabel", { Name = name, BackgroundTransparency = 1, Text = t, TextSize = gross, TextScaled = true, TextWrapped = true, Font = W.FETT, TextColor3 = farbe, ZIndex = z }, eltern)
	neu("UITextSizeConstraint", { MaxTextSize = gross, MinTextSize = klein }, l)
	neu("UIStroke", { Name = "Umriss", Color = TINTE, Thickness = if gross > 15 then 2.2 else 1.7, Transparency = 0.1, LineJoinMode = Enum.LineJoinMode.Round, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, l)
	for k, v in mehr or {} do (l :: any)[k] = v end
	return l
end
-- Klares Glas: ein heller Schleier mit Glanz oben, in der Mitte fast ganz durchsichtig
local function klar(f: GuiObject, r: number, kante: Color3, dick: number): UIStroke
	f.BackgroundColor3, f.BorderSizePixel = WEISS, 0
	rund(f, r)
	neu("UIGradient", { Name = "Glanz", Rotation = 90, Color = ColorSequence.new(WEISS, Color3.fromRGB(206, 222, 255)), Transparency = Glas.kurve(0, 0, 0.18, 0.35, 0.7, 0.5, 1, 0.2) }, f)
	local s: UIStroke = neu("UIStroke", { Name = "Kante", Color = kante, Thickness = dick, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	neu("UIGradient", { Rotation = 70, Transparency = Glas.kurve(0, 0.05, 0.4, 0.5, 0.75, 0.65, 1, 0.2) }, s)
	return s
end

-- ---------- Maße ----------
local function messen(): Mass
	local cam = workspace.CurrentCamera
	local v = if cam and cam.ViewportSize and cam.ViewportSize.X > 1 then cam.ViewportSize else Vector2.new(1280, 720)
	local kl = Hud.klein
	local b, h = math.floor(math.min(1040, v.X * (if kl then 0.96 else 0.92))), math.floor(math.min(560, if kl then v.Y - 12 else v.Y * 0.86 - 12))
	local rand, kopf, leiste, luft = if kl then 10 else 18, if kl then 46 else 60, 38, if kl then 6 else 10
	local t = math.floor(math.clamp(b * 0.34, 184, 340))
	local rb, rh = b - rand * 2 - t - (if kl then 8 else 14), h - kopf - leiste - 8 - rand
	local innen = rb - 12
	local spalten = math.max(2, math.floor((innen + luft) / ((if kl then 100 else 114) + luft)))
	return { b = b, h = h, kl = kl, rand = rand, kopf = kopf, leiste = leiste, tafel = t, rb = rb, rh = rh, spalten = spalten, luft = luft, zb = math.floor((innen - luft * (spalten - 1)) / spalten), zh = if kl then 92 else 124, bild = if kl then 54 else 78,
		links = if kl and G.touch then math.max(18, 124 - math.floor((v.X - b) / 2)) else 20 } -- Handy: oben links liegen die Knöpfe von Roblox
end
local function ort(nr: number): (number, number)
	return 3 + ((nr - 1) % mass.spalten) * (mass.zb + mass.luft), 3 + ((nr - 1) // mass.spalten) * (mass.zh + mass.luft)
end
-- Von welchem bis zu welchem Feld ist etwas zu sehen?
local function sichtbar(): (number, number)
	local y, schritt = rolle.CanvasPosition.Y, mass.zh + mass.luft
	local erste = math.max(0, math.floor((y - 3 + mass.luft) / schritt))
	local letzte = math.max(erste, math.ceil((y + mass.rh - 3) / schritt) - 1)
	return erste * mass.spalten + 1, math.min(#liste, (letzte + 1) * mass.spalten)
end

-- ---------- Große Tafel ----------
local function tafelZeigen(f: Feld)
	local u, farbe, ruht = f.u, f.farbe, M.RUHT[f.id] == true
	if teile.vp then teile.vp:Destroy() end
	teile.vp = PerkBild.bild(teile.bild, f.id, true, 0.8)
	teile.farbe.Color = ColorSequence.new(farbe:Lerp(NACHT, 0.2), farbe:Lerp(NACHT, 0.7))
	teile.rahmen.Color = farbe:Lerp(WEISS, 0.25)
	teile.schein.Color = ColorSequence.new(farbe:Lerp(WEISS, 0.3), farbe)
	teile.name.Text = u.n
	teile.text.Text = u.d
	teile.selten.Text, teile.selten.TextColor3 = P.SELTEN[u.r].n, farbe:Lerp(WEISS, 0.2)
	teile.art.Text = ARTNAME[M.ART[f.id] or "angriff"]
	local n = stufen[f.id] or 0
	Text.fest(teile.stufe, function(): string
		if ruht then return Sprache.t("Zurzeit nicht im Spiel") end
		return if n > 0 then Sprache.t("Stufe " .. n .. " von " .. u.max) else Sprache.t("Höchste Stufe") .. ": " .. u.max
	end)
	-- ein Strich je Stufe, die man sammeln kann; was man schon hat, leuchtet
	for i, s in teile.striche do
		s.Visible = not ruht and i <= u.max
		s.Position, s.Size = UDim2.new((i - 1) / u.max, if i > 1 then 2 else 0, 0, 0), UDim2.new(1 / u.max, if u.max == 1 then 0 elseif i == 1 or i == u.max then -2 else -4, 1, 0)
		s.BackgroundColor3, s.BackgroundTransparency = if i <= n then farbe:Lerp(WEISS, 0.15) else WEISS, if i <= n then 0 else 0.72
	end
end
local function rahmen(f: Feld)
	if not f.knopf or not f.rand then return end
	local da = f.id == gewaehlt
	f.rand.Color, f.rand.Thickness = if da then WEISS else f.farbe:Lerp(WEISS, 0.35), if da then 3.4 else 1.6
	f.knopf.BackgroundTransparency = if da then 0.62 else 0.84
	local n = stufen[f.id]
	if f.marke then
		f.marke.Visible = n ~= nil
		f.marke.Text = if n then tostring(n) else ""
	end
end
function M.waehlen(id: string)
	if not M.offen or gewaehlt == id then return end
	local alt = gewaehlt
	gewaehlt = id
	for _, f in alle do
		if f.id == alt then rahmen(f) end
		if f.id == id then
			rahmen(f)
			tafelZeigen(f)
		end
	end
end

-- ---------- Raster ----------
local function bildWeg(f: Feld)
	if f.bild then
		f.bild:Destroy()
		f.bild = nil
	end
end
local function feldBauen(f: Feld)
	local x, y = ort(f.nr)
	local kl = mass.kl
	local b: TextButton = neu("TextButton", { Name = "Feld_" .. f.id, Text = "", AutoButtonColor = true, BackgroundTransparency = 0.84, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(mass.zb, mass.zh), ZIndex = 43 })
	f.knopf, f.rand = b, klar(b, if kl then 12 else 15, f.farbe, 1.6)
	local schein = b:FindFirstChild("Glanz") :: UIGradient
	schein.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, f.farbe:Lerp(WEISS, 0.5)), ColorSequenceKeypoint.new(0.6, f.farbe), ColorSequenceKeypoint.new(1, f.farbe:Lerp(NACHT, 0.35)) })
	schein.Transparency = Glas.kurve(0, 0.1, 0.6, 0, 1, 0)
	local ruht = M.RUHT[f.id] == true
	local hoch = if kl then 29 else 36
	schrift(b, "Name", f.u.n, if kl then 13 else 15, 11, if ruht then W.GRAU else W.WEISS, 45, { Position = UDim2.new(0, 4, 1, -hoch - 2), Size = UDim2.new(1, -8, 0, hoch) })
	local m: TextLabel = neu("TextLabel", { Name = "Stufe", Visible = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -5, 0, 5), Size = UDim2.fromOffset(22, 22), BackgroundColor3 = WEISS, BorderSizePixel = 0, Text = "", TextSize = 15, Font = W.FETT, TextColor3 = NACHT, ZIndex = 46 }, b)
	rund(m, 11)
	f.marke = m
	b.Activated:Connect(function()
		if gewaehlt ~= f.id then W.klang("klick") end
		M.waehlen(f.id)
	end)
	b.SelectionGained:Connect(function() M.waehlen(f.id) end) -- Controller: schon das Hinwandern zeigt sie
	rahmen(f)
	b.Parent = rolle
end
local function bildBauen(f: Feld)
	local k: Frame = neu("Frame", { Name = "Bild", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 5), Size = UDim2.fromOffset(mass.bild, mass.bild), ZIndex = 44 }, f.knopf)
	local vp = PerkBild.bild(k, f.id, false)
	if vp and M.RUHT[f.id] then vp.ImageTransparency = 0.45 end
	f.bild = k
end
-- Jedes Bild ein kleines Stück Arbeit, bis alles steht; danach ruht die Schleife, bis jemand rollt oder filtert
local function schritt(sofort: boolean?)
	local t0, getan, bilder = os.clock(), 0, 0
	local function genug(): boolean return not sofort and getan > 0 and os.clock() - t0 > 0.003 end
	local von, bis = sichtbar()
	for i, f in liste do
		if i < von or i > bis then bildWeg(f) end
	end
	for i = von, bis do
		if genug() then return end
		if not liste[i].knopf then
			feldBauen(liste[i])
			getan += 1
		end
	end
	if sofort then return end
	for i = von, bis do
		if genug() or bilder >= 2 then return end
		if not liste[i].bild then
			bildBauen(liste[i])
			getan += 1
			bilder += 1
		end
	end
	if bilder > 0 then return end
	for _, f in alle do -- der Rest des Rasters: Ein Controller wandert sonst ins Leere
		if genug() or getan >= 12 then return end
		if not f.knopf then
			feldBauen(f)
			if f.knopf then f.knopf.Visible = table.find(liste, f) ~= nil end
			getan += 1
		end
	end
	if getan == 0 and lauf then
		lauf:Disconnect()
		lauf = nil
	end
end
local function wecken()
	if M.offen and not lauf then lauf = RunService.Heartbeat:Connect(function() schritt() end) end
end
-- Filter: nichts wird neu gebaut, die Felder rücken nur zusammen
local function ordnen()
	liste = {}
	for _, f in alle do
		local da = filter == "alle" or M.ART[f.id] == filter
		if da then
			table.insert(liste, f)
			f.nr = #liste
		else
			bildWeg(f)
		end
		if f.knopf then
			f.knopf.Visible = da
			if da then
				local x, y = ort(f.nr)
				f.knopf.Position = UDim2.fromOffset(x, y)
			end
		end
	end
	rolle.CanvasSize = UDim2.fromOffset(0, math.ceil(#liste / mass.spalten) * (mass.zh + mass.luft) - mass.luft + 6)
	rolle.CanvasPosition = Vector2.zero
	for id, b in filterKnopf do
		b.BackgroundColor3, b.BackgroundTransparency = if id == filter then Glas.AKZENT else WEISS, if id == filter then 0.05 else Glas.KNOPF
		b:SetAttribute("Gewaehlt", if id == filter then true else nil)
	end
	local da = false
	for _, f in liste do da = da or f.id == gewaehlt end
	if not da and liste[1] then M.waehlen(liste[1].id) end
	wecken()
end
function M.filtern(art: string)
	if not M.offen or filter == art then return end
	filter = art
	ordnen()
end

-- ---------- Fenster ----------
local function bauen()
	mass = messen()
	local kl, r = mass.kl, mass.rand
	local f: Frame = neu("Frame", { Name = "Faehigkeiten", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, if kl then 0 else 18), Size = UDim2.fromOffset(mass.b, mass.h), BackgroundTransparency = 0.84, ZIndex = 40 })
	fenster = f
	klar(f, 20, WEISS, 1.6)
	neu("TextButton", { Name = "MausFrei", Modal = true, Selectable = false, Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 40, AutoButtonColor = false }, f) -- gibt die Maus frei
	local tb = if kl then 128 else 220
	local titel = schrift(f, "Titel", "Fähigkeiten", if kl then 24 else 30, 11, Glas.AKZENT, 42, { Font = W.TITEL, Position = UDim2.fromOffset(mass.links, if kl then 6 else 12), Size = UDim2.fromOffset(tb, if kl then 32 else 38), TextXAlignment = Enum.TextXAlignment.Left })
	titel.TextWrapped = false
	local zub = if kl then 56 else 64
	uhr = schrift(f, "Uhr", "", if kl then 14 else 17, 11, W.WEISS, 42, { Visible = false, Position = UDim2.fromOffset(mass.links + tb + 8, if kl then 7 else 14), Size = UDim2.fromOffset(mass.b - mass.links - tb - zub - r - 16, if kl then 30 else 34), TextXAlignment = Enum.TextXAlignment.Right })
	local zu: TextButton = G.knopf(f, if G.eingabe() == "pad" then "× (B)" else "×", nil, function()
		W.klang("klick")
		M.zu()
	end)
	zu.Name, zu.AnchorPoint, zu.Position, zu.Size, zu.TextSize, zu.ZIndex = "Zu", Vector2.new(1, 0), UDim2.new(1, -r, 0, if kl then 4 else 11), UDim2.fromOffset(zub, if kl then 38 else 40), 20, 43

	-- Filter: jeder Knopf so breit wie sein Wort
	local reihe: Frame = neu("Frame", { Name = "Filter", BackgroundTransparency = 1, Position = UDim2.fromOffset(r, mass.kopf), Size = UDim2.fromOffset(mass.rb, mass.leiste), ZIndex = 42 }, f)
	local summe, breiten = 0, {} :: { number }
	for i, a in M.ARTEN do
		breiten[i] = Sprache.breite(Sprache.t(a[2])) * 8 + 22
		summe += breiten[i]
	end
	local luft = if kl then 5 else 8
	local x, da = 0, mass.rb - luft * (#M.ARTEN - 1)
	for i, a in M.ARTEN do
		local b: TextButton = G.knopf(reihe, a[2], nil, function()
			W.klang("klick")
			M.filtern(a[1])
		end)
		local breit = math.floor(da * breiten[i] / summe)
		b.Name, b.Position, b.Size, b.ZIndex, b.TextScaled = "Art_" .. a[1], UDim2.fromOffset(x, 0), UDim2.fromOffset(breit, mass.leiste), 43, true
		x += breit + luft
		neu("UITextSizeConstraint", { MaxTextSize = if kl then 14 else 16, MinTextSize = 9 }, b)
		neu("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, b)
		filterKnopf[a[1]] = b
	end
	rolle = neu("ScrollingFrame", { Name = "Raster", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(r, mass.kopf + mass.leiste + 8), Size = UDim2.fromOffset(mass.rb, mass.rh), CanvasSize = UDim2.new(), ScrollBarThickness = 6,
		ScrollingDirection = Enum.ScrollingDirection.Y, Selectable = false, ZIndex = 42 }, f)
	rolle:GetPropertyChangedSignal("CanvasPosition"):Connect(wecken)

	-- Große Tafel rechts
	local th, tw = mass.h - mass.kopf - r, mass.tafel
	tafel = neu("Frame", { Name = "Tafel", BackgroundTransparency = 0.84, Position = UDim2.fromOffset(mass.b - r - tw, mass.kopf), Size = UDim2.fromOffset(tw, th), ZIndex = 42 }, f)
	klar(tafel, 16, WEISS, 1.4)
	local p = if kl then 8 else 14
	local bh = math.floor(math.clamp(th * 0.42, 84, 240))
	local buehne: Frame = neu("Frame", { Name = "Buehne", BackgroundColor3 = WEISS, BackgroundTransparency = 0.5, BorderSizePixel = 0, Position = UDim2.fromOffset(p, p), Size = UDim2.fromOffset(tw - p * 2, bh), ZIndex = 43 }, tafel)
	rund(buehne, 12)
	teile.farbe = neu("UIGradient", { Rotation = 90 }, buehne)
	teile.rahmen = W.strich(buehne, WEISS, 1.8, 0)
	teile.schein = W.licht(buehne, { WEISS, WEISS }, UDim2.fromScale(0.5, 0.52), UDim2.fromOffset(bh * 0.95, bh * 0.95), 43, 0.4):FindFirstChildOfClass("UIGradient")
	local seite = math.min(bh - 6, tw - p * 2)
	teile.bild = neu("Frame", { Name = "Bild", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(seite, seite), ZIndex = 44 }, buehne)
	local y, breit = p + bh + (if kl then 5 else 12), tw - p * 2
	local function zeile(name: string, h: number, gross: number, farbe: Color3, mehr: { [string]: any }?): TextLabel
		local l = schrift(tafel, name, "", gross, 11, farbe, 44, { Position = UDim2.fromOffset(p, y), Size = UDim2.fromOffset(breit, h), TextXAlignment = Enum.TextXAlignment.Left })
		for k, v in mehr or {} do (l :: any)[k] = v end
		return l
	end
	teile.name = zeile("Name", if kl then 21 else 30, if kl then 18 else 25, W.WEISS)
	y += if kl then 21 else 32
	teile.selten = zeile("Seltenheit", if kl then 15 else 20, if kl then 12 else 15, W.WEISS, { Size = UDim2.fromOffset(breit / 2 - 2, if kl then 15 else 20) })
	teile.art = zeile("Art", if kl then 15 else 20, if kl then 12 else 15, W.WEISS, { Position = UDim2.fromOffset(p + breit / 2 + 2, y), Size = UDim2.fromOffset(breit / 2 - 2, if kl then 15 else 20), TextXAlignment = Enum.TextXAlignment.Right })
	y += if kl then 19 else 30
	local fuss = if kl then 25 else 36
	teile.text = zeile("Text", th - y - fuss - p - 4, if kl then 14 else 18, W.WEISS, { TextYAlignment = Enum.TextYAlignment.Top })
	y = th - p - fuss
	teile.stufe = zeile("Stufe", if kl then 15 else 20, if kl then 12 else 15, W.WEISS)
	local stufenReihe: Frame = neu("Frame", { Name = "Stufen", BackgroundTransparency = 1, Position = UDim2.fromOffset(p, th - p - (if kl then 6 else 8)), Size = UDim2.fromOffset(breit, if kl then 6 else 8), ZIndex = 44 }, tafel)
	teile.striche = {}
	local hoechst = 1
	for _, u in P.LISTE do hoechst = math.max(hoechst, u.max) end
	for i = 1, hoechst do
		local s: Frame = neu("Frame", { Name = "Strich" .. i, BorderSizePixel = 0, ZIndex = 44 }, stufenReihe)
		rund(s, 4)
		teile.striche[i] = s
	end
end
-- Reihenfolge: im Match die eigenen vorn, dann von gewöhnlich bis legendär, zuletzt die, die es gerade nicht gibt
local function sammeln()
	alle = {}
	local platz: { [string]: number } = {}
	for i, u in P.LISTE do
		local rang: number = RANG[u.r]
		platz[u.id] = (if M.RUHT[u.id] then 10000 elseif stufen[u.id] then 0 else 1000) + rang * 100 + i
		table.insert(alle, { id = u.id, u = u, farbe = Color3.fromHex(P.SELTEN[u.r].farbe), nr = 0, knopf = nil, rand = nil, marke = nil, bild = nil })
	end
	table.sort(alle, function(a, b) return platz[a.id] < platz[b.id] end)
end
local function eigene(s: any): { [string]: number }
	return if type(s) == "table" and s.modus == "kl" and s.phase == "spiel" and type(s.ups) == "table" then s.ups else {}
end
local function uhrStellen(s: any)
	local rest = if type(s) == "table" and s.phase == "spiel" and s.klWahl and s.klPhase == "wahl" then tonumber(s.rest) else nil
	uhr.Visible = rest ~= nil
	if rest then uhr.Text = "WÄHLE EINE FÄHIGKEIT  ·  noch " .. tostring(s.rest) .. " s" end
end
local function raeumen()
	if lauf then
		lauf:Disconnect()
		lauf = nil
	end
	if groesse then
		groesse:Disconnect()
		groesse = nil
	end
	if fenster then fenster:Destroy() end -- samt allen 3D-Bildern
	fenster, gewaehlt = nil, nil
	alle, liste = {}, {}
	table.clear(teile)
	table.clear(filterKnopf)
end
local function aufbauen()
	local vorher, art = gewaehlt, filter
	raeumen()
	filter = art
	stufen = table.clone(eigene(G.stand))
	bauen()
	sammeln()
	ordnen()
	schritt(true)
	if vorher then M.waehlen(vorher) end
	uhrStellen(G.stand)
	local f = fenster :: Frame
	f.Parent = G.grund
	local cam = workspace.CurrentCamera
	if cam then
		groesse = cam:GetPropertyChangedSignal("ViewportSize"):Connect(function() -- Handy gedreht
			task.defer(function()
				if M.offen then aufbauen() end
			end)
		end)
	end
end

-- von = der Knopf, mit dem es aufging (dorthin kehrt die Auswahl am Controller zurück)
function M.auf(von: GuiObject?)
	if M.offen then return end
	filter, zurueckZu = "alle", von
	ausWahl = not G.menuOffen
	if ausWahl then -- im Match: wie ein geöffnetes Menü (Karten und Anzeige sind so lange weg, die Maus ist frei)
		reiterVor = G.reiter
		G.menu(true, "spielen")
	end
	local s = G.stand
	restVor = if s and s.klPhase == "wahl" then tonumber(s.rest) or math.huge else math.huge
	M.offen = true
	G.deckt("faehigkeiten", true)
	aufbauen()
	local f = fenster :: Frame
	W.plopp(f, 0.2, 0.95)
	G.padWahl(f, if liste[1] then liste[1].knopf else nil)
end
-- vomMenue: Das Menü geht gerade selbst auf oder zu und kümmert sich um den Rest
function M.zu(vomMenue: boolean?)
	if not M.offen then return end
	M.offen = false
	local wahl = GuiService.SelectedObject
	if wahl and fenster and wahl:IsDescendantOf(fenster) then GuiService.SelectedObject = nil end
	raeumen()
	G.deckt("faehigkeiten", false)
	if ausWahl and reiterVor then G.reiter = reiterVor end
	if vomMenue then return end
	if ausWahl then
		G.menu(false)
	elseif G.menuOffen then
		local da = zurueckZu
		G.padWahl(G.grund, if da and da.Parent then da else G.ersterKnopf())
	end
end
function M.stand(_: any, s: any)
	if not M.offen then return end
	local rest = if s.klPhase == "wahl" then tonumber(s.rest) or math.huge else math.huge
	-- zurück zu den Karten, bevor der Server für einen wählt; gibt es keine mehr, geht das Spiel weiter
	if ausWahl and (s.phase ~= "spiel" or not s.klWahl or (rest <= M.KNAPP and restVor > M.KNAPP)) then
		M.zu()
		return
	end
	restVor = rest
	uhrStellen(s)
	local jetzt = eigene(s)
	local anders = false
	for _, f in alle do anders = anders or jetzt[f.id] ~= stufen[f.id] end
	if anders then
		stufen = table.clone(jetzt)
		for _, f in alle do
			rahmen(f)
			if f.id == gewaehlt then tafelZeigen(f) end
		end
	end
end

-- Knopf am Fenster der Karten-Wahl. Wo er steht, legt Klmehrbild.wahlSchritt fest (dort stehen schon „Nächste Runde“ und „Neu mischen“)
function M.start(gui: any)
	G = gui
	gui.faehigkeiten = M
	local b: TextButton = gui.knopf(gui.wahlFenster, "", nil, function() M.auf() end)
	b.Name, b.AnchorPoint, b.ZIndex = "Nachlesen", Vector2.new(0.5, 0), 27
	b.TextScaled = true
	neu("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 11 }, b)
	neu("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, b)
	neu("UIStroke", { Name = "Umriss", Color = TINTE, Thickness = 1.8, Transparency = 0.1, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, b)
end

return M
