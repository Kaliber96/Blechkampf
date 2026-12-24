--!strict
-- Leuchttafel (23.12.): gestörte Hologramme an den Tafeln der Neonstadt. Auf dunklem Bildschirm läuft eines der gesprühten Motive (Graffiti.luau, nur sein
-- Kern), daneben oder darüber ein hartes Wort. Alle paar Sekunden reißt das Bild auf: Störstreifen, roter und blauer Versatz, das Wort zerfällt in Zeichen
-- und rastet Buchstabe für Buchstabe wieder ein. Jeder Rechner malt sich das selbst (Zierwerk.luau hängt die Tafeln auf) – aus einfachen Flächen, ohne
-- Bilder aus dem Netz. Die Wörter sind in jeder Sprache gleich und werden nie übersetzt (Merkmal „Fest“).
local Werk = require(script.Parent.Werk)
local Graffiti = require(script.Parent.Graffiti)
local Leistung = require(script.Parent.Leistung)

local L = {}

local neu = Werk.neu
local c = Color3.fromRGB
local floor, max, min = math.floor, math.max, math.min
local WEISS = Color3.new(1, 1, 1)
local NACHT = c(9, 6, 20)
L.PUNKTE = 50 -- Bildpunkte je Stud (Schrift ist in Roblox höchstens 100 Punkte hoch: zwei Studs)
L.WEIT = 130 -- weiter weg malt Roblox die Tafel nicht mehr
L.HOECHST = 60 -- so viele Teile hat ein Motiv auf der Tafel höchstens: Die kleinsten Splitter sähe man dort ohnehin nicht
L.GEIST = 12 -- aus so vielen großen Stücken besteht der rote und der blaue Doppelgänger beim Aufreißen

export type Takt = (t: number) -> ()

-- Was es zu lesen gibt: Wort, Farben (vorn, hinten). Das Bild dazu kommt aus den gesprühten Motiven
local ROSA, BLAU, GELB, LILA, GRUEN, ROT, GLUT = c(255, 60, 200), c(60, 214, 255), c(255, 214, 60), c(160, 90, 255), c(140, 255, 60), c(255, 44, 60), c(255, 120, 30)
L.LISTE = {
	{ "NO MERCY", ROT, GELB }, { "KILLZONE", ROSA, BLAU }, { "DANGER", GELB, ROT }, { "DOOM", GRUEN, ROSA },
	{ "RAGE", GLUT, GELB }, { "WAR", ROT, BLAU }, { "SCRAP", BLAU, ROSA }, { "BOOM", LILA, GRUEN },
} :: { { any } }

local function flaeche(e: any, x: number, y: number, b: number, h: number, f: Color3, z: number, d: number?, dreh: number?): any
	return neu("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(b, h), BackgroundColor3 = f, BackgroundTransparency = d or 0, BorderSizePixel = 0, Rotation = dreh or 0, ZIndex = z }, e)
end
local function schrift(e: any, t: string, x: number, y: number, b: number, h: number, f: Color3, z: number, art: Enum.Font?): any
	local l = neu("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(b, h), BackgroundTransparency = 1, Text = t, TextScaled = true, Font = art or Enum.Font.Bangers, TextColor3 = f, ZIndex = z }, e)
	l:SetAttribute("Fest", true)
	return l
end
-- fester Zufall: gleiche Zahl = gleicher Wurf (0 … 1)
local function wurf(n: number): number
	local v = math.sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)
end

-- Die Motive für die Tafeln: alle ohne eigenes Wort
local auswahl: { any }? = nil
local function bilder(): { any }
	if auswahl then return auswahl end
	local l: { any } = {}
	for _, m in Graffiti.motive() do
		if not m.wort then table.insert(l, m) end
	end
	auswahl = l
	return l
end
-- Welches der n Motive zeigt Tafel Nr. nr? Immer fünf weiter, bis alle einmal dran waren, danach um eins versetzt: So stehen nie zwei gleiche nebeneinander,
-- und zum selben Wort kommt jedes Mal ein anderes Bild
local function welches(nr: number, n: number): number
	local function teiler(a: number, b: number): number
		while b ~= 0 do a, b = b, a % b end
		return a
	end
	local schritt = 5
	while teiler(schritt, n) > 1 do schritt += 1 end -- sonst kämen einige Motive nie dran
	local i = nr - 1
	return (i * schritt + i // n) % n + 1
end
-- Rechnet die Motive vorher in kleinen Happen aus, damit später keine Tafel ruckelt
function L.vorbereiten(weiter: () -> boolean)
	Graffiti.motive(weiter)
	if not weiter() then return end
	for _, m in bilder() do
		Graffiti.geplant(m, weiter)
		if not weiter() then return end
	end
end

-- Farben des Hologramms: nur die beiden der Tafel, dunkle Teile werden zum Bildschirm
local function holo(a: Color3, z: Color3): Graffiti.Farben
	return { haupt = a, neben = z, glut = z:Lerp(WEISS, 0.55), kontur = NACHT, licht = WEISS, nebel = a, schatten = a:Lerp(NACHT, 0.7), wand = NACHT }
end
-- Der Kern eines Motivs ohne seine kleinsten Splitter. Von jedem Baustein bleiben die drei größten Stücke, wenn es irgend geht: Sonst fehlt einem Gesicht die Pupille
local knapp: { [any]: any } = {}
local function kern(plan: any): any
	local q = knapp[plan]
	if q then return q end
	local l: { any } = {}
	for i, t in plan.teile do
		if t.st == 1 then table.insert(l, { t = t, i = i, g = if t.a == "k" then t.b * t.h * (if t.schnitt then 0.5 else 1) else 1e9 }) end
	end
	local function groesser(a: any, b: any): boolean
		if a.g ~= b.g then return a.g > b.g end
		return a.i < b.i
	end
	table.sort(l, groesser)
	local schon: { [number]: number } = {}
	for _, e in l do
		local nr = e.t.nr or 0
		schon[nr] = (schon[nr] or 0) + 1
		if schon[nr] <= 3 then e.g += 1e6 end
	end
	table.sort(l, groesser)
	while #l > L.HOECHST do table.remove(l) end
	table.sort(l, function(a: any, b: any): boolean return a.i < b.i end)
	local teile = {}
	for i, e in l do teile[i] = e.t end
	q = { teile = teile, motiv = plan.motiv, zahl = {}, bausteine = {} }
	knapp[plan] = q
	return q
end
-- ein Doppelgänger in einer Farbe, nur die größten Stücke
local function geist(plan: any, f: Color3, px: number, weiter: (() -> boolean)?): Frame?
	local gross: { any } = {}
	for _, t in plan.teile do
		if t.st == 1 and t.a == "k" and not t.was and t.d == 0 and t.f ~= "kontur" then table.insert(gross, t) end
	end
	table.sort(gross, function(p: any, q: any): boolean return p.b * p.h > q.b * q.h end)
	local l: { any } = {}
	for i = 1, min(L.GEIST, #gross) do
		local t: any = table.clone(gross[i])
		t.d, t.fk = 0.35, nil
		l[i] = t
	end
	local einfarbig = { haupt = f, neben = f, glut = f, kontur = f, licht = f, nebel = f, schatten = f, wand = f }
	return (Graffiti.malen({ teile = l, motiv = plan.motiv, zahl = {}, bausteine = {} }, einfarbig, 1, px, weiter))
end

-- Nur Satzzeichen und feste Fehlerzahlen: Aus gewürfelten Buchstaben und Ziffern könnten sonst durch Zufall üble Kürzel werden
local ZEICHEN = { "#", "/", "%", "&", "!", "?", "+", "=", "*" }
local FEHLER = { "0F", "A7", "C2", "3D", "E5", "9B", "F4", "7C" }
-- Das Wort: zerfällt in fremde Zeichen und rastet Buchstabe für Buchstabe ein. an(k): k Buchstaben sitzen schon
local function wort(e: any, t: string, x: number, y: number, b: number, h: number, a: Color3, zz: number): { an: (k: number, saat: number, riss: number) -> (), teile: { any } }
	local versatz = max(2, h * 0.045)
	local rot = schrift(e, t, x - versatz, y, b, h, c(255, 30, 60), zz)
	local blau = schrift(e, t, x + versatz, y, b, h, c(30, 200, 255), zz)
	rot.TextTransparency, blau.TextTransparency = 0.35, 0.35
	local vorn = schrift(e, t, x, y, b, h, WEISS, zz + 1)
	neu("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WEISS), ColorSequenceKeypoint.new(0.48, a:Lerp(WEISS, 0.35)), ColorSequenceKeypoint.new(0.52, a), ColorSequenceKeypoint.new(1, a) }) }, vorn)
	neu("UIStroke", { Color = NACHT, Thickness = max(1.5, h * 0.035) }, vorn)
	local n = #t
	local jetzt = t
	local function an(k: number, saat: number, riss: number)
		local s = t
		if k < n then
			local l = {}
			for i = 1, n do
				local z = string.sub(t, i, i)
				l[i] = if i <= k or z == " " then z else ZEICHEN[1 + floor(saat + i * 4 + wurf(saat + i * 7) * 3) % #ZEICHEN]
			end
			s = table.concat(l)
		end
		if s ~= jetzt then
			jetzt = s
			rot.Text, blau.Text, vorn.Text = s, s, s
		end
		local v = versatz * (1 + riss * 5)
		rot.Position, blau.Position = UDim2.fromOffset(x - v, y + riss * h * 0.06), UDim2.fromOffset(x + v, y - riss * h * 0.05)
		vorn.Position = UDim2.fromOffset(x + (wurf(saat + 3) - 0.5) * riss * h * 0.5, y)
	end
	return { an = an, teile = { rot, blau, vorn } }
end

-- Tafel Nr. nr an ein Teil hängen. seite: auf welcher Fläche; gibt das Bild und seinen Takt zurück (Uhrzeit in Sekunden)
-- weiter: darf beim Malen auf das nächste Bild warten; ohne sie wird alles auf einmal gemalt
function L.haengen(p: BasePart, nr: number, eltern: Instance, seite: Enum.NormalId?, weiter: (() -> boolean)?): (SurfaceGui, Takt)
	local s = L.LISTE[(nr - 1) % #L.LISTE + 1]
	local a: Color3, z: Color3 = s[2], s[3]
	local b, h = p.Size.X * L.PUNKTE, p.Size.Y * L.PUNKTE
	local g: SurfaceGui = neu("SurfaceGui", {
		AutoLocalize = false,
		Name = "Leuchttafel", Face = seite or Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = L.PUNKTE, LightInfluence = 0, Brightness = 1.5, MaxDistance = L.WEIT,
		ClipsDescendants = true, Adornee = p, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	local breit, ganz = b > h * 2, b > h * 2.9 -- Bild links und Wort daneben; bei sehr breiten rechts noch laufende Schläge
	local e = flaeche(g, b / 2, h / 2, b, h, WEISS, 1)
	neu("UIGradient", { Rotation = 20, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, a:Lerp(NACHT, 0.7)), ColorSequenceKeypoint.new(0.4, NACHT), ColorSequenceKeypoint.new(1, z:Lerp(NACHT, 0.86)) }) }, e)
	local bx, by = if breit then h * 0.62 else b / 2, if breit then h * 0.5 else h * 0.44
	local bb, bh = if breit then h * 1.12 else b * 0.94, if breit then h * 0.9 else h * 0.82

	-- Das Motiv als Hologramm: Schein dahinter, davor die Zeilen des Bildschirms
	local schein = neu("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(bx, by), Size = UDim2.fromOffset(bb * 1.5, bh * 1.5), BackgroundTransparency = 1, Image = Graffiti.BILD.schein, ImageColor3 = a, ImageTransparency = 0.55, ZIndex = 2 }, e)
	local halter = flaeche(e, bx, by, bb, bh, NACHT, 4, 1)
	local l = bilder()
	local plan: any = nil
	local px = 0
	if #l > 0 then
		local m = l[welches(nr, #l)]
		plan = Graffiti.geplant(m)
		if plan then
			px = min(bb / m.b, bh / m.h) * max(m.b, m.h)
			local bild = Graffiti.malen(kern(plan), holo(a, z), 1, px, weiter)
			if weiter then weiter() end
			if bild then bild.Parent = halter end
		end
	end
	local geister: { any }? = nil -- erst, wenn die Tafel zum ersten Mal aufreißt: Die meisten stehen still
	local geistBaut = weiter ~= nil -- solange die Tafel selbst noch entsteht, auch keine Doppelgänger
	local function doppelt(an: boolean, weg: number)
		if not plan then return end
		local q = geister
		if not q then
			if not an or geistBaut then return end
			if weiter then -- im Match: in Häppchen; dieses eine Mal reißt die Tafel noch ohne Doppelgänger auf
				geistBaut = true
				task.spawn(function()
					local bau = Leistung.bauzeit(function(): boolean return g.Parent ~= nil end)
					if not bau.weiter() then return end
					local fertige: { any } = {}
					for i, f in { c(255, 24, 56), c(24, 200, 255) } do
						local o = geist(plan, f, px, bau.weiter)
						if not o then return end
						local k = flaeche(e, bx, by, bb, bh, NACHT, 3, 1)
						k.Visible = false
						o.Parent = k
						fertige[i] = k
					end
					geister, geistBaut = fertige, false
				end)
				return
			end
			local neue: { any } = {}
			for i, f in { c(255, 24, 56), c(24, 200, 255) } do
				local k = flaeche(e, bx, by, bb, bh, NACHT, 3, 1)
				local o = geist(plan, f, px)
				if o then o.Parent = k end
				neue[i] = k
			end
			geister, q = neue, neue
		end
		for i, k in q :: { any } do
			k.Visible = an
			if an then k.Position = UDim2.fromOffset(bx + (if i == 1 then -weg else weg), by + (if i == 1 then weg else -weg) * 0.25) end
		end
	end

	-- Das Wort: breit daneben, sonst quer über dem Bild auf einem dunklen Riss
	local text: string = s[1]
	local band: any = nil
	local w: any
	local laufende: { any } = {}
	if breit then
		local x0, x1 = h * 1.24, if ganz then b - h * 0.95 else b - h * 0.14
		w = wort(e, text, (x0 + x1) / 2, h * 0.5, x1 - x0, min(h * 0.66, 118), a, 8)
		if ganz then
			for i = 1, 4 do -- vier Krallenhiebe: oben breit, unten spitz (ein harter Verlauf schneidet sie schräg ab)
				local lang = h * ({ 0.6, 0.86, 0.78, 0.52 })[i]
				laufende[i] = flaeche(e, b - h * (0.98 - i * 0.18), h * 0.5, h * 0.12, lang, z, 8, 0.75, 200)
				neu("UIGradient", { Rotation = math.deg(math.atan2(h * 0.12, lang)), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.49, 1), NumberSequenceKeypoint.new(0.51, 0), NumberSequenceKeypoint.new(1, 0) }) }, laufende[i])
			end
		end
	else
		band = flaeche(e, b / 2, h * 0.8, b * 1.02, h * 0.25, NACHT, 7, 0.12, -4)
		flaeche(band, b * 0.51, 0, b * 1.02, max(2, h * 0.014), a, 1)
		flaeche(band, b * 0.51, h * 0.25, b * 1.02, max(2, h * 0.014), z, 1)
		w = wort(band, text, b * 0.51, h * 0.125, b * 0.86, h * 0.23, a, 2)
	end

	if weiter then weiter() end
	-- Bildschirm: Zeilen, ein wandernder heller Balken, Winkel in zwei Ecken, eine Fehlerzahl
	local zeilen = {}
	for i = 0, 16 do zeilen[i + 1] = NumberSequenceKeypoint.new(i / 16, if i % 2 == 0 then 1 else 0.5) end
	for i = 0, 2 do
		local f = flaeche(e, b / 2, h * (i + 0.5) / 3, b, h / 3, NACHT, 12)
		neu("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(zeilen) }, f)
	end
	-- Der Balken wandert ständig. Roblox rechnet eine Oberfläche ganz neu, sobald sich darin etwas bewegt – darum liegt er auf einer eigenen, und das Bild
	-- darunter mit seinen vielen Teilen darf stillstehen
	local davor: SurfaceGui = neu("SurfaceGui", {
		AutoLocalize = false, Name = "Leuchtbalken", Face = g.Face, SizingMode = g.SizingMode, PixelsPerStud = L.PUNKTE, LightInfluence = 0, Brightness = 1.5, MaxDistance = min(85, L.WEIT),
		ClipsDescendants = true, Adornee = p, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ZOffset = 1,
	})
	g:GetPropertyChangedSignal("Enabled"):Connect(function() davor.Enabled = g.Enabled end)
	g.Destroying:Connect(function() davor:Destroy() end)
	local balken = flaeche(davor, b / 2, 0, b, h * 0.16, a:Lerp(WEISS, 0.5), 13)
	neu("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.85, 0.72), NumberSequenceKeypoint.new(1, 1) }) }, balken)
	local r, lang, dick = h * 0.05, h * 0.17, max(2, h * 0.016)
	for _, k in { { r + lang / 2, r, lang, dick }, { r, r + lang / 2, dick, lang }, { b - r - lang / 2, h - r, lang, dick }, { b - r, h - r - lang / 2, dick, lang } } do flaeche(e, k[1], k[2], k[3], k[4], a, 14) end
	local zahl = schrift(e, "ERR " .. FEHLER[1 + nr % #FEHLER], b - h * 0.17, h * 0.08, h * 0.24, h * 0.075, z, 14, Enum.Font.Code)

	-- Störung: dunkle Risse mit heller Kante, sonst unsichtbar
	local risse: { any } = {}
	for i = 1, 3 do
		local f = flaeche(e, b / 2, h / 2, b, h * 0.08, if i == 1 then a:Lerp(NACHT, 0.2) elseif i == 2 then NACHT else z, 15)
		f.Visible = false
		risse[i] = f
	end
	g.Parent = eltern
	davor.Parent = eltern

	local versatz = nr * 1.37
	local gestoert, sitzt = true, -1
	local lief = -2 -- welcher der laufenden Schläge gerade hell ist
	local function takt(zeit: number)
		local t = zeit + versatz
		local k = floor(t * 20) -- Zwanzigstelsekunden
		local lauf = floor(t / 4.6) -- ein Durchgang dauert 4,6 s: Störung am Anfang, dann steht das Bild
		local u = t - lauf * 4.6
		local start = wurf(lauf + nr) * 1.6
		local v = u - start
		local riss = v >= 0 and v < 0.32 or (v > 0.62 and v < 0.74)
		if riss then
			local q = k * 3 + nr
			local weg = h * (0.03 + 0.06 * wurf(q))
			halter.Position = UDim2.fromOffset(bx + (wurf(q + 1) - 0.5) * h * 0.16, by + (wurf(q + 2) - 0.5) * h * 0.03)
			halter.Visible = wurf(q + 5) > 0.18
			doppelt(true, weg)
			for i, f in risse do
				f.Visible = wurf(q + i * 11) > 0.3
				f.Position = UDim2.fromOffset(b / 2 + (wurf(q + i * 13) - 0.5) * b * 0.4, h * wurf(q + i * 17))
				f.Size = UDim2.fromOffset(b * (0.35 + 0.65 * wurf(q + i * 19)), h * (0.015 + (if i == 2 then 0.11 else 0.03) * wurf(q + i * 23)))
			end
			schein.ImageTransparency = 0.35 + 0.4 * wurf(q + 29)
			zahl.Text = "ERR " .. FEHLER[1 + floor(wurf(q + 31) * #FEHLER)]
			gestoert = true
		elseif gestoert then
			gestoert = false
			halter.Position, halter.Visible = UDim2.fromOffset(bx, by), true
			doppelt(false, 0)
			for _, f in risse do f.Visible = false end
			schein.ImageTransparency = 0.55
		end
		-- Das Wort zerfällt mit der Störung und rastet danach ein: alle 0,09 s ein Buchstabe
		local da = if v < 0 then #text else floor((v - 0.3) / 0.09)
		if da < #text or sitzt < #text then
			sitzt = max(0, da)
			w.an(sitzt, k * 5 + nr, if riss then 1 elseif da < #text then 0.25 else 0)
		end
		balken.Position = UDim2.fromOffset(b / 2, (t * 0.3 % 1.3 - 0.15) * h)
		if ganz then
			local an = floor(t * 6) % 6
			if an ~= lief then
				lief = an
				for i, f in laufende do f.BackgroundTransparency = if i == an then 0 elseif i == an - 1 then 0.4 else 0.78 end
			end
		end
	end
	takt(0)
	geistBaut = false
	return g, takt
end

return L
