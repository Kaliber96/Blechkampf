--!strict
-- Kartenbild (25.12.): das neue Aussehen einzelner Karten – Stoffe, Farben, Licht, Lampen, Anbauten. Hier stehen nur Daten und kleine Helfer; eine Karte
-- ohne Eintrag bleibt genau, wie sie ist. So lässt sich eine Karte nach der anderen einschalten. Die Einträge stehen in BildPolar, BildNeon, BildRost und BildStadt.
-- Wer was benutzt: server/Karten.luau streicht die fertige Karte an und merkt sich das Grundlicht; client/Kartenlicht.luau legt das Licht der Karte
-- darüber und stellt es danach zurück; client/Anbau.luau und client/Mauerwerk.luau bauen Rohre, Wehen und Wandplatten; client/Gelaende.luau schneidet
-- das Tal für die tiefe Sonne in die Berge.
-- Größe und Ort der Teile ändert hier niemand: Wege, Trefferflächen und Sichtlinien bleiben. Auch die Reibung bleibt die des alten Stoffs, und die
-- Schritte sind so laut wie vorher (Schnee statt Eis unter den Füßen darf das Spiel nicht verändern).
local Lighting = game:GetService("Lighting")
local MaterialService = game:GetService("MaterialService")
local Takt = require(game:GetService("ReplicatedStorage").Shared.Takt)
local StoffDaten = require(script.Parent.StoffDaten)
local Bildart = require(script.Parent.Bildart)
local BildPolar, BildNeon = require(script.Parent.BildPolar), require(script.Parent.BildNeon)
local BildRost, BildStadt = require(script.Parent.BildRost), require(script.Parent.BildStadt)
local BildSperr, BildHoehe = require(script.Parent.BildSperr), require(script.Parent.BildHoehe)
local BildTempel = require(script.Parent.BildTempel)
local BildWueste = require(script.Parent.BildWueste)
local BildEis = require(script.Parent.BildEis)
local BildLava = require(script.Parent.BildLava)
local BildFeld = require(script.Parent.BildFeld) -- das Raketenfeld

local KB = {}

local c = Color3.fromRGB
local M = Enum.Material
local V = Vector3.new

-- Woraus ein Bild besteht, steht in Bildart.luau; hier nur unter dem gewohnten Namen (KB.Bild …)
export type Anstrich = Bildart.Anstrich
export type Werte = Bildart.Werte
export type Strahler = Bildart.Strahler
export type Band = Bildart.Band
export type Staub = Bildart.Staub
export type Anbauten = Bildart.Anbauten
export type Bild = Bildart.Bild

-- ---------- Licht merken und setzen ----------
-- Alles, was der Server am Licht einstellt. Reihenfolge = Reihenfolge im Text des Attributs „Grundlicht“
KB.WERTE = {
	"Lighting.ClockTime", "Lighting.GeographicLatitude", "Lighting.Brightness", "Lighting.ShadowSoftness", "Lighting.Ambient", "Lighting.OutdoorAmbient",
	"Lighting.EnvironmentDiffuseScale", "Lighting.EnvironmentSpecularScale", "Lighting.ColorShift_Top", "Lighting.ExposureCompensation",
	"Atmosphere.Density", "Atmosphere.Offset", "Atmosphere.Color", "Atmosphere.Decay", "Atmosphere.Glare", "Atmosphere.Haze", "Atmosphere.StartDistance",
	"ColorCorrectionEffect.TintColor", "ColorCorrectionEffect.Saturation", "ColorCorrectionEffect.Contrast", "ColorCorrectionEffect.Brightness",
	"BloomEffect.Intensity", "BloomEffect.Size", "BloomEffect.Threshold", "SunRaysEffect.Intensity", "SunRaysEffect.Spread",
	"Clouds.Cover", "Clouds.Density", "Clouds.Color", -- ohne sie blieb auf den Tagkarten aus der Nacht die Wolkendecke der Karte davor stehen
	"Sky.StarCount", "Sky.MoonAngularSize", -- in der Höhle sind weder Sterne noch Mond zu sehen
}
local function wo(schluessel: string): (any, string)
	local teile = string.split(schluessel, ".")
	if teile[1] == "Clouds" then return workspace.Terrain:FindFirstChildOfClass("Clouds"), teile[2] end
	return if teile[1] == "Lighting" then Lighting else Lighting:FindFirstChildOfClass(teile[1]), teile[2]
end
-- der jetzige Stand als Text (der Server ruft das gleich nach dem Einstellen)
function KB.lesen(): string
	local l = {}
	for i, s in KB.WERTE do
		local o, e = wo(s)
		local w: any = if o then o[e] else nil
		l[i] = if typeof(w) == "Color3" then string.format("%.5f/%.5f/%.5f", w.R, w.G, w.B) elseif type(w) == "number" then string.format("%.5f", w) else "0"
	end
	return table.concat(l, ";")
end
-- Text → Werte
function KB.werte(text: string): Werte
	local w: Werte = {}
	for i, t in string.split(text, ";") do
		local s = KB.WERTE[i]
		if not s then break end
		local f = string.split(t, "/")
		if #f == 3 then
			w[s] = Color3.new(tonumber(f[1]) or 0, tonumber(f[2]) or 0, tonumber(f[3]) or 0)
		else
			w[s] = tonumber(t) or 0
		end
	end
	return w
end
-- nur schreiben, was sich ändert (jede Zuweisung am Licht kostet Roblox etwas)
local function gleich(a: any, b: any): boolean
	if typeof(a) == "Color3" and typeof(b) == "Color3" then return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 1e-4 end
	return type(a) == "number" and type(b) == "number" and math.abs(a - b) < 1e-4
end
function KB.setzen(werte: Werte)
	for s, w in werte do
		local o, e = wo(s)
		if o and not gleich(o[e], w) then o[e] = w end
	end
end

-- ---------- Stoffe mit echten Bildern ----------
-- Ihre Bilder stehen in default.project.json unter MaterialService (tools/stoffe.py trägt sie ein), denn ein Skript darf sie im Spiel nicht setzen.
-- Ein Teil bekommt hier nur einen Zettel: das Attribut „Stoff“ mit dem Namen. Zu sehen ist zuerst immer das eingebaute Material in der eigenen Farbe. Erst wenn
-- das Farbbild auf dem Gerät wirklich da ist, zeigt client/Kartenstoff.luau den Stoff (KB.zeigen). Warum so herum: Damit das Bild nicht dunkler macht, wird die
-- Farbe des Teils dabei bis zum Doppelten heller. Ohne Bild stünde diese grelle Farbe allein da. Wie das Teil ohne Stoff aussieht, merkt es sich dann im
-- Attribut „Roh“: Darauf stellt KB.verbergen zurück, und Mauerwerk.luau mischt daraus seine Farben.
KB.STOFF, KB.ROH = "Stoff", "Roh"
KB.TRITT = "Tritt" -- fester Block mit neuem Material: So hieß das alte. Danach richtet sich, wie laut man darauf geht
local bereit: { [string]: boolean } = {} -- diese Stoffe darf das Gerät gerade zeigen (auf dem Server immer leer)
-- Steht der Stoff in der Spieldatei? Beim Spieler kann er auch nur noch nicht angekommen sein: später noch einmal fragen
function KB.stoffDa(name: string): boolean return StoffDaten.VARIANTEN[name] ~= nil and MaterialService:FindFirstChild(name) ~= nil end
function KB.erlauben(name: string, ja: boolean) bereit[name] = if ja then true else nil end
function KB.erlaubt(name: string): boolean return bereit[name] == true end
-- Farbe mal Bild macht immer dunkler: So hell muss das Teil sein, damit es mit Bild aussieht wie das eingebaute Material „alt“ in dieser Farbe
function KB.ton(name: string, alt: Enum.Material, farbe: Color3): Color3
	local v = StoffDaten.VARIANTEN[name]
	if not v then return farbe end
	local e, m = StoffDaten.EINGEBAUT[alt] or Color3.new(1, 1, 1), v[2] :: Color3
	local r, g, b = farbe.R * e.R / m.R, farbe.G * e.G / m.G, farbe.B * e.B / m.B
	local k = 1.12 / math.max(1.12, r, g, b) -- lieber den Farbton halten als hell abschneiden
	return Color3.new(math.min(1, r * k), math.min(1, g * k), math.min(1, b * k))
end
-- Ein Bild kann nicht heller werden als es selbst ist. So hell sieht das eingebaute Material „alt“ in dieser Farbe höchstens aus, wenn es mit Bild gleich bleiben soll
function KB.zeigbar(name: string, alt: Enum.Material, farbe: Color3): Color3
	local v = StoffDaten.VARIANTEN[name]
	if not v then return farbe end
	local e, m, t = StoffDaten.EINGEBAUT[alt] or Color3.new(1, 1, 1), v[2] :: Color3, KB.ton(name, alt, farbe)
	return Color3.new(math.min(farbe.R, t.R * m.R / e.R), math.min(farbe.G, t.G * m.G / e.G), math.min(farbe.B, t.B * m.B / e.B))
end
-- Den Stoff zeigen, der auf dem Zettel steht. Tut nichts, wenn er schon zu sehen ist
function KB.zeigen(t: BasePart)
	local name = t:GetAttribute(KB.STOFF) :: string?
	local v = if name then StoffDaten.VARIANTEN[name] else nil
	if not name or not v or t:GetAttribute(KB.ROH) then return end
	local f, m = t.Color, t.Material
	t:SetAttribute(KB.ROH, string.format("%s %d %d %d", m.Name, f.R * 255 + 0.5, f.G * 255 + 0.5, f.B * 255 + 0.5))
	t.Color = KB.ton(name, m, f)
	local neu = v[1] :: Enum.Material
	if neu ~= m then
		if t.CanCollide then
			if not t.CustomPhysicalProperties then t.CustomPhysicalProperties = PhysicalProperties.new(m) end -- so griffig wie bisher
			if not t:GetAttribute(KB.TRITT) then t:SetAttribute(KB.TRITT, m.Name) end
		end
		t.Material = neu
	end
	t.MaterialVariant = name
end
function KB.verbergen(t: BasePart)
	if not t:GetAttribute(KB.ROH) then return end
	local f, m = KB.roh(t)
	t.MaterialVariant = ""
	t.Material, t.Color = m, f
	t:SetAttribute(KB.ROH, nil)
end
-- Zettel anheften (Farbe und eingebautes Material sind schon gesetzt). Was der Rechner selbst baut, während der Stoff schon geladen ist, zeigt ihn sofort
-- Ein dunkles Bild (BD_Rostlauf) lässt sich nicht beliebig aufhellen. Wäre die gewünschte Farbe heller, als das Bild sie zeigen kann, wird sie hier so weit abgedunkelt,
-- dass das Teil mit und ohne Bild gleich hell ist: Beim Laden der Bilder springt dann nichts, und „Niedrig“ sieht aus wie „Hoch“
local HELLER = 1.2 -- so viel mehr als Weiß darf nötig sein; den kleinen Rest gleicht KB.ton aus
function KB.auftragen(t: BasePart, name: string)
	local v = StoffDaten.VARIANTEN[name]
	if v and (v[2] :: Color3).G < 0.4 and not t:GetAttribute(KB.ROH) then -- (nur die dunklen Bilder; bei hellen reicht KB.ton)
		local e, m, f = StoffDaten.EINGEBAUT[t.Material] or Color3.new(1, 1, 1), v[2] :: Color3, t.Color
		local h = math.max(f.R * e.R / m.R, f.G * e.G / m.G, f.B * e.B / m.B)
		-- Darüber wächst die Helligkeit nur noch wenig, höchstens um 0,16: Kisten derselben Farbe bleiben verschieden hell
		local k = if h > HELLER then (HELLER + 0.16 * (1 - HELLER / h)) / h else 1
		t.Color = c(math.round(f.R * k * 255), math.round(f.G * k * 255), math.round(f.B * k * 255)) -- ganze Stufen wie in KB.ROH: KB.ton vervielfacht sonst den Rundungsrest
	end
	t:SetAttribute(KB.STOFF, name)
	if bereit[name] then KB.zeigen(t) end
end
-- Wie sieht das Teil ohne Bild aus?
function KB.roh(t: BasePart): (Color3, Enum.Material)
	local r = t:GetAttribute(KB.ROH) :: string?
	if not r then return t.Color, t.Material end
	local w = string.split(r, " ")
	return c(tonumber(w[2]) or 0, tonumber(w[3]) or 0, tonumber(w[4]) or 0), (M :: any)[w[1]]
end

-- alle Stoffe, die eine Karte auf dieser Grafikstufe zeigt (ohne Angabe: „Hoch“). „Niedrig“ keinen, „Mittel“ (Handys) nur die großen Flächen
function KB.stoffe(bild: Bild, stufe: number?): { string }
	local l: { string } = {}
	local st = stufe or 3
	local ohne = if st == 2 then bild.nurHoch or {} else {}
	if st <= 1 then return l end
	local function dazu(n: string?)
		if n and not table.find(l, n) and not table.find(ohne, n) then table.insert(l, n) end
	end
	for _, a in bild.anstrich do dazu(a.variante) end
	local w = bild.mauerwerk
	for _, n in w and w.stoffe or {} do dazu(n) end
	for _, f in bild.anbau and bild.anbau.platten or {} do dazu(f.stoff) end
	return l
end

-- ---------- Anstreichen ----------
-- Ein Eiszapfen ist als Kasten gebaut. Als Keil mit der Spitze nach unten füllt er denselben Kasten: schmale (durch einen Block gesteckt, vorn und hinten zu
-- sehen) laufen als Dreieck zu, runde als Pyramide. Kein Netz, kein Teil mehr.
local function spitz(t: Part)
	local g, cf = t.Size, t.CFrame
	if g.Z > g.X * 1.6 then
		t.Shape = Enum.PartType.Wedge -- die Länge des Keils ist seine X-Achse: eine Vierteldrehung, dann auf den Kopf
		t.Size = V(g.Z, g.Y, g.X)
		t.CFrame = cf * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(math.pi, 0, 0)
	else
		t.Shape = Enum.PartType.CornerWedge
		t.CFrame = cf * CFrame.Angles(math.pi, 0, 0)
	end
end
-- Zierrat wegnehmen. Eigene Funktion, damit die Prüfung (tests/kartenbild.test.luau) ihn stattdessen nur verstecken und Teil für Teil vergleichen kann
function KB.wegnehmen(t: BasePart) t:Destroy() end
-- Welcher Anstrich gilt für ein Teil? (die Regeln mit Namen zuerst)
local function regeln(bild: Bild): (BasePart) -> Anstrich?
	local nachName: { [string]: { Anstrich } }, nachStoff: { Anstrich } = {}, {}
	for _, a in bild.anstrich do
		if a.namen then
			for _, n in a.namen do
				local l = nachName[n] or {}
				table.insert(l, a)
				nachName[n] = l
			end
		else
			table.insert(nachStoff, a)
		end
	end
	local function passt(a: Anstrich, t: BasePart): boolean
		if a.stoff and t.Material ~= a.stoff then return false end
		if a.walze ~= nil and (t:IsA("Part") and t.Shape == Enum.PartType.Cylinder) ~= a.walze then return false end
		if a.ab and math.max(t.Size.X, t.Size.Y, t.Size.Z) < a.ab then return false end
		if a.ueber and t.Position.Y < a.ueber then return false end
		if a.bis and math.max(t.Size.X, t.Size.Y, t.Size.Z) > a.bis then return false end
		local o = a.ort
		if o and (t.Position.X < o[1] or t.Position.X > o[2] or t.Position.Z < o[3] or t.Position.Z > o[4]) then return false end
		local v = a.von
		if v then
			local f = t.Color
			if math.abs(f.R - v.R) + math.abs(f.G - v.G) + math.abs(f.B - v.B) > 0.12 then return false end
		end
		return true
	end
	local function finden(l: { Anstrich }?, t: BasePart): Anstrich?
		for _, a in l or {} do
			if passt(a, t) then return a end
		end
		return nil
	end
	return function(t: BasePart): Anstrich? return finden(nachName[t.Name], t) or finden(nachStoff, t) end
end
-- Welche Teile nimmt KB.anstreichen gleich weg? Die Hüllen (server/Huelle.luau) dürfen sich nicht an sie anlehnen
function KB.fort(bild: Bild?): ((BasePart) -> boolean)?
	if not bild then return nil end
	local finden = regeln(bild)
	return function(t: BasePart): boolean
		local a = finden(t)
		return a ~= nil and a.fort == true
	end
end
-- Geht einmal über die fertige Karte. Nur Farbe, Stoff, Spiegelung und Durchsicht, dazu fällt flacher Zierrat weg – nie Größe, Ort oder Trefferfläche, und kein Aufruf des Zufalls der Karte
function KB.anstreichen(ord: Instance, bild: Bild)
	local finden = regeln(bild)
	local aus = bild.lampenAus
	local alle = ord:GetDescendants()
	-- Unsichtbare Träger für Wandbilder (server/Spruehwand.luau): Graffiti.luau malt aus ihrer Farbe die abgeplatzten Stellen. Sie bekommen die neue Farbe der Wand,
	-- an der sie hängen
	local traeger: { BasePart } = {}
	for _, t in alle do
		if t.Name == "Fassade" and t:IsA("BasePart") and t:GetAttribute("Graffiti") then
			t:SetAttribute("AlteWand", t.Color) -- danach wählt Graffiti.luau die Farben des Motivs: Der Besitzer kennt sie so, sie sollen mit der neuen Wand nicht wechseln
			table.insert(traeger, t)
		end
	end
	for _, t in alle do
		if t:IsA("BasePart") then
			Takt.punkt()
			if table.find(traeger, t) then continue end
			local a = finden(t)
			if not a then continue end
			if a.fort then
				-- nie etwas, worauf eine unsichtbare Hülle sitzt: Dort stieße man an Luft
				if not t.CanCollide and not t.CanQuery and not t:GetAttribute("Huelle") then KB.wegnehmen(t) end
				continue
			end
			if a.weg then
				t.Transparency = 1
				continue
			end
			local f = a.farbe
			local reihe = a.farben
			if reihe then -- links und rechts gleich: Der Abstand von der Mitte entscheidet
				local p = t.Position
				f = reihe[1 + math.floor(math.abs(p.X) * 0.37 + math.abs(p.Z) * 0.53) % #reihe]
			end
			if f then
				local _, _, hell = t.Color:ToHSV()
				local k = math.clamp(1 + (hell - 0.86) * (a.rest or 0), 0.4, 1.3)
				local streu = a.streuung
				if streu then
					local p = t.Position
					k *= 1 + ((p.X * 0.71 + p.Z * 1.13) % 1 - 0.5) * streu
				end
				t.Color = Color3.new(math.min(1, f.R * k), math.min(1, f.G * k), math.min(1, f.B * k))
			end
			local matt = a.matt
			if matt then
				local h = t.Color
				local grau = 0.3 * h.R + 0.59 * h.G + 0.11 * h.B
				t.Color = h:Lerp(Color3.new(grau, grau, grau), matt)
			end
			local alt, neu = t.Material, a.zu
			if neu and neu ~= alt then
				t.Material = neu
				if t.CanCollide then
					t.CustomPhysicalProperties = PhysicalProperties.new(alt) -- so griffig oder glatt wie bisher
					t:SetAttribute(KB.TRITT, alt.Name) -- und Schritte darauf sind genauso laut wie bisher (client/Ton.luau)
				end
				-- Leuchtendes bleibt auf „Niedrig“ immer stehen (client/Leistung.luau), und damit rechnen die unsichtbaren Hüllen. Leuchtet es nicht mehr, bleibt es
				-- trotzdem, sonst stieße man dort an Luft
				if alt == Enum.Material.Neon and not t.CanCollide and t.Name ~= "Fassade" and math.max(t.Size.X, t.Size.Y, t.Size.Z) >= 0.75 then t:SetAttribute("Basis", "leuchte") end
			end
			if a.zapfen and t:IsA("Part") and t.Shape == Enum.PartType.Block and not t.CanCollide and not t.CanQuery then spitz(t) end
			if a.spiegel then t.Reflectance = a.spiegel end
			if a.variante then KB.auftragen(t, a.variante) end
		elseif aus and t:IsA("PointLight") then
			local p = t.Parent
			if p and aus[p.Name] then t.Enabled = false end
		elseif bild.glut and t:IsA("Beam") and t.Parent and t.Parent.Name == "Horizontglut" then
			t.Color = ColorSequence.new(bild.glut[1], bild.glut[2])
		elseif bild.treiben and t:IsA("ParticleEmitter") and t.Name == "Treiben" then
			for e, w in bild.treiben do (t :: any)[e] = w end
		end
	end
	for _, w in if #traeger > 0 then alle else {} do
		if not w:IsA("BasePart") or not w.CanCollide or (w.Name ~= "Wand" and w.Name ~= "Mauer") then continue end
		for _, t in traeger do
			local o = w.CFrame:PointToObjectSpace(t.Position)
			if math.abs(o.X) < w.Size.X / 2 + 0.3 and math.abs(o.Y) < w.Size.Y / 2 and math.abs(o.Z) < w.Size.Z / 2 + 0.3 then t.Color = KB.roh(w) end
		end
	end
end

-- ---------- Die Karten ----------
-- Jede Gruppe hat ihre eigene Datei, damit mehrere Leute zugleich daran arbeiten können
KB.BILD = {} :: { [string]: Bild }
for _, gruppe in { BildPolar, BildNeon, BildRost, BildStadt, BildSperr, BildHoehe, BildTempel, BildWueste, BildEis, BildLava, BildFeld } do
	for name, bild in gruppe do KB.BILD[name] = bild end
end

-- Name der Karte → ihr neues Bild (nil = wie bisher)
function KB.fuer(name: string?): Bild?
	return if name then KB.BILD[name] else nil
end

-- Welche Uhrzeit gilt auf dieser Karte, wenn sie dran ist? (Beim Vorausbauen leuchtet noch das Licht der Halle)
function KB.uhr(k: Instance, stufe: number): number
	local bild = KB.fuer(k:GetAttribute("Bild") :: string?)
	local w: any = if not bild then nil elseif stufe >= 3 then bild.licht.hoch else bild.licht.flach
	return if w and w["Lighting.ClockTime"] then w["Lighting.ClockTime"] elseif k:GetAttribute("Nacht") then 3 else 14
end

return KB
