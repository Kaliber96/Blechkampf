--!strict
-- Kartenbild (25.12.): das neue Aussehen einzelner Karten – Stoffe, Farben, Licht, Lampen, Anbauten. Hier stehen nur Daten und kleine Helfer; eine Karte
-- ohne Eintrag bleibt genau, wie sie ist. So lässt sich eine Karte nach der anderen einschalten.
-- Wer was benutzt: server/Karten.luau streicht die fertige Karte an und merkt sich das Grundlicht; client/Kartenlicht.luau legt das Licht der Karte
-- darüber und stellt es danach zurück; client/Anbau.luau und client/Mauerwerk.luau bauen Rohre, Wehen und Wandplatten; client/Gelaende.luau schneidet
-- das Tal für die tiefe Sonne in die Berge.
-- Größe und Ort der Teile ändert hier niemand: Wege, Trefferflächen und Sichtlinien bleiben. Auch die Reibung bleibt die des alten Stoffs, und die
-- Schritte sind so laut wie vorher (Schnee statt Eis unter den Füßen darf das Spiel nicht verändern).
local Lighting = game:GetService("Lighting")
local MaterialService = game:GetService("MaterialService")
local StoffDaten = require(script.Parent.StoffDaten)

local KB = {}

local c = Color3.fromRGB
local M = Enum.Material
local V = Vector3.new

-- Anstrich: Wen er trifft, sagen Name und/oder bisheriger Stoff. farbe ist der neue Ton; rest (0 bis 1) = so viel vom Unterschied hell/dunkel bleibt.
-- streuung: jedes Teil nach seinem Ort ein wenig heller oder dunkler (0,1 = höchstens 5 % nach oben und unten), damit Kisten nicht gestempelt aussehen.
-- walze: nur Walzen (true) oder nur Kästen (false). ab / bis: nur Teile, deren längste Seite mindestens / höchstens so lang ist. ueber: nur Teile, deren Mitte höher liegt. weg: unsichtbar stellen.
-- variante: Stoff mit echten Bildern (tools/stoffe.json). farbe und zu gelten ohne Bild; die Farbe mit Bild rechnet KB.ton() aus, damit es gleich hell bleibt. fort: ganz wegnehmen (nur flacher Zierrat, an den niemand stößt). matt: so viel (0 bis 1) von der Farbigkeit geht verloren
export type Anstrich = {
	namen: { string }?, stoff: Enum.Material?, von: Color3?, walze: boolean?, ab: number?, bis: number?, ueber: number?,
	zu: Enum.Material?, farbe: Color3?, farben: { Color3 }?, rest: number?, streuung: number?, spiegel: number?, weg: boolean?,
	variante: string?, fort: boolean?, matt: number?,
	zapfen: boolean?, -- Eiszapfen: laufen unten spitz zu, statt Klötze zu sein – gleicher Ort, gleicher Kasten, nie fest
}
export type Werte = { [string]: any } -- "Lighting.Brightness" → Wert
export type Strahler = { ort: Vector3, ziel: Vector3, weit: number, hell: number, winkel: number, farbe: Color3, halle: boolean? }
export type Band = { von: Vector3, nach: Vector3, breit0: number, breit1: number, durch: number, farbe: Color3, art: string }
export type Staub = { ort: Vector3, groesse: Vector3, rate: number }
export type Anbauten = {
	schneefarbe: Color3, -- Wehen, Brocken und Trittspuren am Boden
	teile: { number }, -- höchstens so viele (Niedrig, Mittel, Hoch)
	schatten: number, -- davon werfen auf „Hoch“ höchstens so viele einen Schatten
	platten: { { x0: number, x1: number, z0: number, z1: number, lang: number, breit: number, farbe: Color3, stoff: string } }?, -- Felder mit alten Betonplatten (nur „Hoch“)
	netze: number, -- höchstens so viele fertige Formen (Form.luau): Sie kosten mehr als ein einfacher Kasten. „Mittel“ bekommt keine
}
export type Bild = {
	anstrich: { Anstrich },
	nurHoch: { string }?, -- diese Stoffe zeigt „Mittel“ nicht (Handys starten auf „Mittel“: Jeder Stoff sind drei Bilder im Grafikspeicher)
	schatten: { [string]: boolean }?, -- große Teile dieses Namens werfen auf „Hoch“ einen Schatten (Anbau.luau schaltet ihn ein und bei Ruckeln wieder aus)
	schritt: { [Enum.Material]: { number } }?, -- Klang der Schritte: { Tonhöhe, Lautstärke } statt der Werte in Ton.luau
	lampenAus: { [string]: boolean }?, -- Lampen an Teilen dieses Namens bleiben aus
	treiben: { [string]: any }?, -- Eigenschaften der Teilchen in der Luft
	sonne: { richtung: Vector3, uhr: number, breiten: { number } }?,
	licht: { hoch: Werte, flach: Werte }, -- flach = „Mittel“ und „Niedrig“: ohne Schatten, darum Sonnenstand und Grundlicht wie bisher
	rand: { number }?, -- dunkle Ränder je Stufe (Niedrig, Mittel, Hoch): so schwarz sind die Ecken
	strahler: { Strahler }?,
	baender: { Band }?,
	staub: { Staub }?,
	tal: { number }?, -- Richtung und halbe Breite in Grad, höchster Berg darin als Winkel in Grad
	anbau: Anbauten?,
	fenster: { rahmen: Color3, bank: Color3, stoff: { Color3 } }?, -- Sprossen, Fensterbank und Vorhänge (client/Zierwerk.luau)
	mauerwerk: { stil: string, teile: { number }, stoffe: { [string]: string }? }?, -- andere Dinge an den Wänden (client/Mauerwerk.luau: MW.BILD) und ihre Teile je Stufe; stoffe: wofür → Stoff (sockel, schiene, tuer, rohr, holz)
}

-- ---------- Licht merken und setzen ----------
-- Alles, was der Server am Licht einstellt. Reihenfolge = Reihenfolge im Text des Attributs „Grundlicht“
KB.WERTE = {
	"Lighting.ClockTime", "Lighting.GeographicLatitude", "Lighting.Brightness", "Lighting.ShadowSoftness", "Lighting.Ambient", "Lighting.OutdoorAmbient",
	"Lighting.EnvironmentDiffuseScale", "Lighting.EnvironmentSpecularScale", "Lighting.ColorShift_Top", "Lighting.ExposureCompensation",
	"Atmosphere.Density", "Atmosphere.Offset", "Atmosphere.Color", "Atmosphere.Decay", "Atmosphere.Glare", "Atmosphere.Haze", "Atmosphere.StartDistance",
	"ColorCorrectionEffect.TintColor", "ColorCorrectionEffect.Saturation", "ColorCorrectionEffect.Contrast", "ColorCorrectionEffect.Brightness",
	"BloomEffect.Intensity", "BloomEffect.Size", "BloomEffect.Threshold", "SunRaysEffect.Intensity", "SunRaysEffect.Spread",
}
local function wo(schluessel: string): (any, string)
	local teile = string.split(schluessel, ".")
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
		if t.CanCollide and not t.CustomPhysicalProperties then t.CustomPhysicalProperties = PhysicalProperties.new(m) end -- so griffig wie bisher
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
function KB.auftragen(t: BasePart, name: string)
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
-- Geht einmal über die fertige Karte. Nur Farbe, Stoff, Spiegelung und Durchsicht, dazu fällt flacher Zierrat weg – nie Größe, Ort oder Trefferfläche, und kein Aufruf des Zufalls der Karte
function KB.anstreichen(ord: Instance, bild: Bild)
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
	local aus = bild.lampenAus
	local alle = ord:GetDescendants()
	-- Unsichtbare Träger für Wandbilder (server/Spruehwand.luau): Graffiti.luau malt aus ihrer Farbe die abgeplatzten Stellen. Sie bekommen die neue Farbe der Wand,
	-- an der sie hängen
	local traeger: { BasePart } = {}
	for _, t in alle do
		if t.Name == "Fassade" and t:IsA("BasePart") and t:GetAttribute("Graffiti") then table.insert(traeger, t) end
	end
	for _, t in alle do
		if t:IsA("BasePart") then
			if table.find(traeger, t) then continue end
			local a = finden(nachName[t.Name], t) or finden(nachStoff, t)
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
				if t.CanCollide then t.CustomPhysicalProperties = PhysicalProperties.new(alt) end -- so griffig oder glatt wie bisher
			end
			if a.zapfen and t:IsA("Part") and t.Shape == Enum.PartType.Block and not t.CanCollide and not t.CanQuery then spitz(t) end
			if a.spiegel then t.Reflectance = a.spiegel end
			if a.variante then KB.auftragen(t, a.variante) end
		elseif aus and t:IsA("PointLight") then
			local p = t.Parent
			if p and aus[p.Name] then t.Enabled = false end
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
KB.BILD = {} :: { [string]: Bild }

-- Polarstation: tiefe Wintersonne quer zum Feld, kalter Schatten hinter der langen Mauer, wenige warme Lampen. Matter Stahl statt blauem Eis,
-- Pulverschnee statt Gletscher, geräumte Wege; Farbe tragen nur Holz, Rost und die roten Fahnen.
KB.BILD.Polarstation = {
	anstrich = {
		-- weg damit: gemalte Fugen, Wappenkram, Risse und Wimpel. Die Stoffe zeigen Fugen und Schmutz jetzt selbst
		{ namen = { "Eisriss", "Streifen", "Pfuetze", "Schneefleck", "Eingefrorenes" }, fort = true },
		{ namen = { "Lichthof" }, von = c(63, 149, 224), fort = true },
		{ namen = { "Fassade" }, von = c(92, 156, 206), fort = true }, -- Fugen
		{ namen = { "Fassade" }, stoff = M.SmoothPlastic, von = c(12, 12, 18), fort = true }, -- Krallenhiebe
		{ namen = { "Fassade" }, von = c(196, 52, 44), bis = 1, fort = true }, -- gekreuzte Äxte
		{ namen = { "Fassade" }, von = c(196, 210, 226), bis = 1.4, fort = true },
		{ namen = { "Fassade" }, von = c(86, 58, 40), ab = 4, fort = true },
		{ namen = { "Fassade" }, stoff = M.Ice, bis = 1.2, fort = true }, -- winzige Zapfen
		{ namen = { "Detail" }, stoff = M.Leather, von = c(214, 64, 52), bis = 1.16, fort = true }, -- Wimpel
		{ namen = { "Detail" }, stoff = M.Leather, von = c(58, 116, 206), bis = 1.16, fort = true },
		{ namen = { "Detail" }, stoff = M.Leather, von = c(255, 255, 255), bis = 1.16, fort = true },
		{ namen = { "Detail" }, stoff = M.Ice, von = c(182, 226, 249), bis = 2.2, ueber = 4, fort = true }, -- Zapfen am Seil; die Eiszacken am Fuß der Mauer bleiben, auf sie sind die Trefferhüllen gerechnet
		-- Boden
		{ namen = { "Boden" }, zu = M.Snow, farbe = c(212, 220, 230), variante = "BD_Schneekorn" },
		{ namen = { "Gelaende" }, zu = M.Snow, farbe = c(178, 192, 210) },
		{ namen = { "Weg" }, zu = M.Concrete, farbe = c(150, 155, 161), variante = "BD_BetonFleck" }, -- geräumt und festgetreten
		{ namen = { "Mittelfeld" }, zu = M.Concrete, farbe = c(154, 158, 164), variante = "BD_BetonFleck" },
		{ namen = { "Haussockel" }, zu = M.Concrete, farbe = c(112, 114, 116), variante = "BD_BetonFleck" },
		{ namen = { "Hallenboden" }, farbe = c(112, 96, 80), variante = "BD_Diele" },
		-- Leuchtlinien werden zu Blechleisten; nur die Teamfarben leuchten weiter
		{ namen = { "Mauerlicht" }, von = c(63, 149, 224), zu = M.Metal, farbe = c(98, 62, 48) },
		{ namen = { "Fenster" }, stoff = M.Neon, farbe = c(255, 190, 112) }, -- warmes Lampenlicht statt Zitronengelb
		{ namen = { "Turmlicht" }, farbe = c(214, 64, 52) },
		{ namen = { "Laternenlicht" }, farbe = c(255, 206, 140) },
		-- Mauern, Türme, Bögen: verwittertes lackiertes Blech
		{ namen = { "Mauer", "RaumHuelle" }, stoff = M.Ice, zu = M.Metal, farbe = c(150, 146, 134), variante = "BD_Blech" }, -- cremefarbener, vergilbter Lack; dunkel genug, dass auch in der Sonne ein weißer Roboter davor auffällt
		{ namen = { "Mauerkrone", "Pfeiler" }, stoff = M.Ice, zu = M.Metal, farbe = c(104, 110, 118), rest = 0.2, variante = "BD_Blech" },
		{ namen = { "Kante" }, stoff = M.Ice, zu = M.Metal, farbe = c(104, 110, 118), rest = 0.2 },
		{ namen = { "Eiszapfen", "Riesenzapfen" }, farbe = c(196, 214, 230), zapfen = true },
		{ namen = { "Wand" }, stoff = M.Ice, walze = true, zu = M.Metal, farbe = c(150, 154, 156), rest = 0.3, variante = "BD_Rostblech" },
		{ namen = { "Wand" }, stoff = M.Ice, zu = M.Metal, farbe = c(150, 147, 136), rest = 0.25, variante = "BD_Blech" },
		{ namen = { "Kiste" }, stoff = M.Snow, farbe = c(206, 215, 228), rest = 0.5, streuung = 0.08, variante = "BD_Schneekorn" },
		{ namen = { "Wand" }, stoff = M.Snow, farbe = c(206, 215, 228), variante = "BD_Schneekorn" },
		{ namen = { "Eisband" }, zu = M.Metal, farbe = c(116, 62, 46) },
		{ namen = { "Eisbogen" }, zu = M.Metal, farbe = c(118, 124, 130), variante = "BD_Blech" },
		{ namen = { "Eispfeiler" }, zu = M.Metal, farbe = c(112, 120, 130), variante = "BD_Blech" },
		{ namen = { "Eisplatte" }, zu = M.Metal, farbe = c(128, 134, 140), variante = "BD_Blech" },
		-- Fässer, Container; kleine Eisblöcke bleiben Eis
		{ namen = { "Kiste" }, stoff = M.Ice, walze = true, zu = M.Metal, farben = { c(134, 78, 60), c(118, 130, 140) }, streuung = 0.18, variante = "BD_Rostblech" },
		{ namen = { "Kiste" }, stoff = M.Ice, ab = 7, zu = M.Metal, farben = { c(128, 76, 60), c(108, 124, 134) }, streuung = 0.18, variante = "BD_Rostblech" },
		{ namen = { "Kiste" }, stoff = M.Ice, ab = 6, zu = M.Metal, farbe = c(108, 122, 126), variante = "BD_Rostblech" },
		{ namen = { "Kiste" }, stoff = M.Ice, ab = 3, zu = M.WoodPlanks, farbe = c(150, 124, 98), streuung = 0.12, variante = "BD_Kistenholz" }, -- Holzkisten mit Schneehaube
		{ namen = { "Kiste", "Eisscholle", "Eissplitter" }, stoff = M.Ice, farbe = c(196, 206, 218), rest = 0.4, streuung = 0.14 },
		-- Tribünen: gedämpft, die Farben der Mannschaften bleiben zu erkennen; Leuchtrahmen werden Blech
		{ namen = { "Detail" }, stoff = M.Neon, von = c(63, 149, 224), zu = M.Metal, farbe = c(92, 104, 120) },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(255, 90, 78), ab = 3, zu = M.Metal, farbe = c(116, 58, 50) },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(77, 141, 255), ab = 3, zu = M.Metal, farbe = c(56, 78, 118) },
		{ namen = { "Detail" }, stoff = M.Leather, von = c(255, 90, 78), farbe = c(112, 58, 50) },
		{ namen = { "Detail" }, stoff = M.Leather, von = c(77, 141, 255), farbe = c(58, 76, 112) },
		{ namen = { "Detail" }, stoff = M.Ice, ab = 8, zu = M.Metal, farbe = c(112, 120, 126), variante = "BD_Blech" }, -- Körper der Tribünen
		{ namen = { "Leib", "Kopf", "ArmL", "ArmR", "Tuch" }, matt = 0.65 }, -- Zuschauer
		{ namen = { "Detail" }, stoff = M.SmoothPlastic, von = c(60, 140, 220), farbe = c(86, 94, 104) }, -- Ski und Schlitten an der Mauer
		{ namen = { "Detail" }, stoff = M.Wood, von = c(214, 64, 52), farbe = c(134, 66, 54) },
		{ namen = { "Detail" }, stoff = M.Carpet, farbe = c(56, 54, 52) }, -- ohne Wimpel: Kabel
		{ namen = { "Detail" }, stoff = M.WoodPlanks, farbe = c(108, 90, 72) },
		{ namen = { "Teamfahne" }, von = c(255, 90, 78), farbe = c(122, 48, 42), rest = 0.3 }, -- ausgeblichenes Tuch; die Mannschaft bleibt zu erkennen
		{ namen = { "Teamfahne" }, farbe = c(46, 70, 116), rest = 0.3 },
		{ namen = { "Berg" }, matt = 0.5 },
		{ namen = { "Detail" }, stoff = M.Wood, ab = 1, farbe = c(116, 88, 64), rest = 0.5, variante = "BD_Balken" }, -- kleine Holzkisten und Schlitten
		{ namen = { "Laeufer" }, farbe = c(92, 80, 66) },
		{ namen = { "Fassade" }, stoff = M.Fabric, matt = 0.4 },
		{ namen = { "Fassade" }, von = c(176, 220, 246), zu = M.SmoothPlastic, farbe = c(54, 66, 82), spiegel = 0.12 }, -- blinde Fenster: dunkles kaltes Glas
		-- Holz: graubraun verwitterte Bretter, Rahmen und Pfosten aus rohem Balken
		{ namen = { "Wand", "RaumHuelle" }, stoff = M.WoodPlanks, ab = 4, farbe = c(126, 103, 85), rest = 0.25, variante = "BD_Bretter" },
		{ namen = { "Eckleiste", "Fensterrahmen", "Fensterpfosten", "Fensterbank", "Fenstersturz", "Tuerrahmen", "Deckenbalken" }, zu = M.Wood, farbe = c(150, 148, 144), variante = "BD_Balken" },
		{ namen = { "RaumHuelle" }, stoff = M.Wood, farbe = c(150, 148, 144), variante = "BD_Balken" },
		{ namen = { "Dachkante" }, farbe = c(98, 80, 66), variante = "BD_Balken" },
		-- Schnee
		{ namen = { "Schneeverwehung", "Schneehaufen" }, farbe = c(204, 214, 228), rest = 0.5 }, -- fertige Formen (Form.luau): Ein Stoff wäre darauf nicht zu sehen
		{ namen = { "Mittelring", "Wegrand", "Schneefuss", "Schneewehe", "Schwelle" }, zu = M.Snow, farbe = c(214, 221, 231), variante = "BD_Schneekorn" },
		{ namen = { "Dach", "First", "Schneekante", "Schneehaube", "Schneekrone", "Bogenschnee" }, farbe = c(206, 215, 228), rest = 0.5, variante = "BD_Schneekorn" },
		{ stoff = M.Snow, farbe = c(206, 215, 228), rest = 0.5 },
		{ stoff = M.Ice, farbe = c(158, 184, 206), rest = 0.5 },
	},
	nurHoch = { "BD_Balken", "BD_Diele", "BD_Kistenholz" }, -- „Mittel“: 5 Stoffe = 15 Bilder statt 24
	schatten = { Dach = true, Eisbogen = true },
	-- Vorher lief man auf Gletschereis (kein eigener Klang) und Eiskisten: dumpfer oder heller darf es klingen, aber nicht leiser – daran hört man Gegner
	schritt = { [M.Snow] = { 0.76, 1 }, [M.Metal] = { 1.2, 1 }, [M.CorrodedMetal] = { 1.2, 1 } },
	lampenAus = { Pfeilerlicht = true, Turmlicht = true }, -- am Tag wirkungslos; dafür kommen vier gezielte Strahler
	treiben = { Rate = 36, LightInfluence = 1, LightEmission = 0 },
	-- von der langen Mauer bei −Z her, 24 Grad hoch: So liegt vor beiden Lagern gleich viel Sonne, und sie scheint durch die Hallentüren.
	-- Welche Breite nach −Z zeigt, sieht Kartenlicht.luau selbst nach; die vier hier sind die möglichen
	sonne = { richtung = Vector3.new(0.127, 0.407, -0.905), uhr = 10.84, breiten = { -41.3, 88.3, 41.3, -88.3 } },
	licht = {
		-- Gemessen an der Kante der Gegner: Draußen muss der Schatten hell sein (heller Grund hinter dunklen Robotern). Das Raumlicht (Ambient) ändert an der
		-- Kante fast nichts (84 bis 140 gemessen); bei 84 waren 30 % des Hallenbilds schwarz, jetzt 15 %
		hoch = {
			["Lighting.Brightness"] = 3.3,
			["Lighting.ShadowSoftness"] = 0.05,
			["Lighting.Ambient"] = c(125, 128, 134),
			["Lighting.OutdoorAmbient"] = c(218, 226, 243),
			["Lighting.EnvironmentDiffuseScale"] = 0.55,
			["Lighting.ColorShift_Top"] = c(31, 26, 20),
			["Lighting.ExposureCompensation"] = 0,
			["Atmosphere.Density"] = 0.3,
			["Atmosphere.Haze"] = 1.4,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(156, 170, 190),
			["Atmosphere.Glare"] = 0.3,
			["ColorCorrectionEffect.Contrast"] = 0.28, -- hebt jede Kante, auch die der Gegner
			["ColorCorrectionEffect.Saturation"] = -0.06, -- die Stoffe sind selbst schon grau; mehr Farbe wegzunehmen, ließ rote und blaue Roboter verblassen
			["BloomEffect.Intensity"] = 0.55,
			["SunRaysEffect.Intensity"] = 0.1,
		},
		flach = {
			["Lighting.Ambient"] = c(120, 124, 132), -- ohne Schatten zählt nur dieser Wert: heller als bisher, weil Blech dunkler ist als Eis
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(176, 192, 212),
			["ColorCorrectionEffect.Contrast"] = 0.2,
			["ColorCorrectionEffect.Saturation"] = 0,
			["BloomEffect.Intensity"] = 0.55,
		},
	},
	strahler = {
		-- Wandstrahler an der langen Mauer, die im eigenen Schatten steht: leuchten in die Gasse hinter den Häusern
		{ ort = V(-22, 10.35, -63.04), ziel = V(-26, 0, -53), weit = 40, hell = 20, winkel = 100, farbe = c(255, 196, 128) },
		{ ort = V(22, 10.35, -63.04), ziel = V(26, 0, -53), weit = 40, hell = 20, winkel = 100, farbe = c(255, 196, 128) },
		{ ort = V(-74.1, 9.2, 44.5), ziel = V(-81.1, 3, 44.6), weit = 16, hell = 4, winkel = 120, farbe = c(255, 196, 128), halle = true },
		{ ort = V(-74.1, 9.2, 44.5), ziel = V(-67.1, 3, 44.6), weit = 16, hell = 4, winkel = 120, farbe = c(255, 196, 128), halle = true },
		{ ort = V(74.1, 9.2, 44.5), ziel = V(67.1, 3, 44.6), weit = 16, hell = 4, winkel = 120, farbe = c(255, 196, 128), halle = true },
		{ ort = V(74.1, 9.2, 44.5), ziel = V(81.1, 3, 44.6), weit = 16, hell = 4, winkel = 120, farbe = c(255, 196, 128), halle = true },
	},
	baender = {
		-- Sonne durch die Hallentüren, schräg bis auf den Boden
		{ von = V(-74.8, 6.2, 40), nach = V(-73.0, 0.6, 52), breit0 = 4.6, breit1 = 6, durch = 0.86, farbe = c(255, 226, 186), art = "sonne" },
		{ von = V(73.4, 6.2, 40), nach = V(75.2, 0.6, 52), breit0 = 4.6, breit1 = 6, durch = 0.86, farbe = c(255, 226, 186), art = "sonne" },
		-- Kegel der Wandstrahler
		{ von = V(-22, 10.3, -62.7), nach = V(-25, 1, -54.5), breit0 = 1, breit1 = 9, durch = 0.88, farbe = c(255, 196, 128), art = "lampe" },
		{ von = V(22, 10.3, -62.7), nach = V(25, 1, -54.5), breit0 = 1, breit1 = 9, durch = 0.88, farbe = c(255, 196, 128), art = "lampe" },
	},
	staub = {
		{ ort = V(-74.1, 3.4, 44.5), groesse = V(5, 5, 8), rate = 6 },
		{ ort = V(74.1, 3.4, 44.5), groesse = V(5, 5, 8), rate = 6 },
	},
	rand = { 0, 0, 0.25 }, -- nur in den Ecken; am Handy keine: Eine durchsichtige Fläche über dem ganzen Bild kostet dort am meisten
	tal = { 278, 16, 15 },
	anbau = { schneefarbe = c(196, 204, 216), teile = { 0, 45, 340 }, schatten = 16, netze = 230,
		platten = {
			{ x0 = -104, x1 = 104, z0 = -60.6, z1 = -53.4, lang = 7, breit = 3.6, farbe = c(236, 238, 240), stoff = "BD_BetonFleck" },
		} },
	fenster = { rahmen = c(120, 116, 108), bank = c(196, 204, 214), stoff = { c(96, 56, 46), c(58, 68, 62), c(112, 86, 60) } },
	mauerwerk = { stil = "polar", teile = { 0, 560, 1900 }, stoffe = { sockel = "BD_Blech", schiene = "BD_Blech", tuer = "BD_Blech", holz = "BD_Balken" } },
}

-- Name der Karte → ihr neues Bild (nil = wie bisher)
function KB.fuer(name: string?): Bild?
	return if name then KB.BILD[name] else nil
end

return KB
