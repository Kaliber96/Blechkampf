--!strict
-- Gesprühte Wandbilder: malt Motive aus GraffitiBilder1–3.luau mit einfachen Flächen auf unsichtbare Träger, die der Server an freie Wände hängt
-- (Spruehwand.luau: Teil „Fassade“ mit dem Attribut „Graffiti“ = Nummer). Ein Motiv ist eine Tabelle aus Bausteinen (Vieleck, Zug, Nebel, Läufer,
-- Spritzer …); was es gibt, steht in GraffitiBau.luau.
-- Zwei Schritte: plan() (GraffitiBau.luau) rechnet ein Motiv in eine Liste einfacher Teile um, malen() macht daraus Rahmen, Kurven und Bilder – über
-- mehrere Bilder verteilt, damit nichts ruckelt. alle() bemalt die Träger einer Karte (gerufen von Zierwerk.luau, das auch wieder aufräumt).
local Bau = require(script.Parent.GraffitiBau)

local G = {}
G.PUNKTE = 900 -- Bildpunkte der längeren Seite eines Motivs (Schrift ist in Roblox höchstens 100 Punkte hoch: Für große Worte px = 450 ins Motiv schreiben)
G.STRICH = 1.35 -- Zuschlag auf jede Linie in Bildpunkten, siehe malen()
G.HOECHST = { 90, 170, 280 } -- so viele Teile darf ein Motiv je Stufe haben (Kern, Mittel, Hoch)

local max, min, abs, floor, sqrt = math.max, math.min, math.abs, math.floor, math.sqrt
local cos, sin, rad = math.cos, math.sin, math.rad
type Plan = Bau.Plan
export type Motiv = Bau.Motiv
G.plan, G.ecken, G.hinaus = Bau.plan, Bau.ecken, Bau.hinaus
local rgb = Color3.fromRGB
local WEISS = Color3.new(1, 1, 1)
local DUNKEL = rgb(9, 6, 14)
local ORT = "rbxasset://textures/particles/"
G.BILD = { schein = ORT .. "explosion01_implosion_main.dds", rauch = ORT .. "smoke_main.dds" }

-- ---------- Farben ----------
-- haupt = die Fläche, neben = zweite Farbe, glut = Augen und Leuchten, kontur = Umriss, licht = Glanz, nebel = Sprühnebel, schatten = Block hinter der Form.
-- wand kommt von der Mauer selbst (abgeplatzte Stellen, Kratzer).
export type Farben = { haupt: Color3, neben: Color3, glut: Color3, kontur: Color3, licht: Color3, nebel: Color3, schatten: Color3, wand: Color3 }
local function satz(haupt: Color3, neben: Color3, glut: Color3, nebel: Color3, schatten: Color3, kontur: Color3?): Farben
	return { haupt = haupt, neben = neben, glut = glut, nebel = nebel, schatten = schatten, kontur = kontur or DUNKEL, licht = WEISS, wand = rgb(58, 52, 74) }
end
G.FARBEN = {
	pink = satz(rgb(255, 30, 140), rgb(40, 224, 255), rgb(255, 238, 70), rgb(255, 60, 190), rgb(84, 16, 138)),
	gift = satz(rgb(146, 255, 26), rgb(255, 50, 190), rgb(255, 246, 120), rgb(110, 255, 60), rgb(12, 92, 74)),
	eis = satz(rgb(34, 214, 255), rgb(255, 44, 120), rgb(255, 255, 210), rgb(60, 190, 255), rgb(26, 38, 150)),
	rot = satz(rgb(238, 24, 34), rgb(255, 150, 22), rgb(255, 238, 120), rgb(255, 50, 40), rgb(96, 6, 20)),
	feuer = satz(rgb(255, 112, 14), rgb(255, 216, 40), rgb(255, 252, 214), rgb(255, 96, 24), rgb(150, 20, 14)),
	violett = satz(rgb(166, 66, 255), rgb(80, 255, 170), rgb(214, 255, 60), rgb(150, 70, 255), rgb(48, 14, 106)),
	weiss = satz(rgb(240, 238, 230), rgb(222, 26, 42), rgb(255, 48, 40), rgb(226, 228, 236), rgb(150, 18, 34)),
	schwarz = satz(rgb(40, 38, 48), rgb(216, 24, 40), rgb(255, 84, 40), rgb(26, 24, 32), rgb(206, 24, 38)),
} :: { [string]: Farben }

-- Farbe aus Text: "haupt", "haupt+30" (30 % heller), "haupt-30" (30 % dunkler), "haupt~neben:40" (40 % der anderen Farbe), auch hintereinander
function G.farbe(text: string, farben: Farben): Color3
	local name, rest = string.match(text, "^(%a+)(.*)$")
	local c: Color3 = (farben :: any)[name or "haupt"]
	if not c then error("Graffiti: Farbe „" .. text .. "“ gibt es nicht") end
	while rest and rest ~= "" do
		local zeichen = string.sub(rest, 1, 1)
		if zeichen == "~" then
			local n, w, r = string.match(rest, "^~(%a+):(%d+)(.*)$")
			if not n or not (farben :: any)[n] then error("Graffiti: Farbe „" .. text .. "“ gibt es nicht") end
			c, rest = c:Lerp((farben :: any)[n], tonumber(w) :: number / 100), r
		else
			local w, r = string.match(rest, "^[%+%-](%d+)(.*)$")
			if not w then error("Graffiti: Farbe „" .. text .. "“ gibt es nicht") end
			c, rest = c:Lerp(if zeichen == "+" then WEISS else DUNKEL, tonumber(w) :: number / 100), r
		end
	end
	return c
end

-- ---------- Malen ----------
local HART = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.497, 0), NumberSequenceKeypoint.new(0.503, 1), NumberSequenceKeypoint.new(1, 1) })
local function neu(klasse: string, eltern: Instance?): any
	local i: any = Instance.new(klasse :: any)
	if eltern then i.Parent = eltern end
	return i
end

-- Malt die Teile eines Plans bis zur Stufe in einen neuen Rahmen (Größe in Bildpunkten: px = längere Seite). Gibt den Rahmen und die Zahl der Teile zurück.
-- ohne: diese Schichten weglassen (nebel, rand, schatten, saum, kontur). weiter() darf zwischendurch auf das nächste Bild warten; false = abbrechen
function G.malen(plan: Plan, farben: Farben, stufe: number, px: number?, weiter: (() -> boolean)?, ohne: { [string]: boolean }?): (Frame?, number)
	local m = plan.motiv
	local s = (px or m.px or G.PUNKTE) / max(m.b, m.h) -- Bildpunkte je Einheit
	local B, H = m.b, m.h
	local wurzel: Frame = neu("Frame")
	wurzel.Name = "Motiv"
	wurzel.AnchorPoint = Vector2.new(0.5, 0.5)
	wurzel.Position = UDim2.fromScale(0.5, 0.5)
	wurzel.Size = UDim2.fromOffset(floor(B * s + 0.5), floor(H * s + 0.5))
	wurzel.BackgroundTransparency = 1
	wurzel.BorderSizePixel = 0
	local farbe: { [string]: Color3 } = {}
	local function ton(t: string): Color3
		local c = farbe[t]
		if not c then
			c = G.farbe(t, farben)
			farbe[t] = c
		end
		return c
	end
	local n = 0
	for _, t in plan.teile do
		if t.st > stufe or (ohne and t.was and ohne[t.was]) then continue end
		n += 1
		local g: any
		if t.a == "k" or t.a == "w" then
			g = neu("Frame")
			g.BackgroundColor3 = if t.f2 then WEISS else ton(t.f)
			g.BackgroundTransparency = if t.a == "w" then 1 else (if t.d2 then 0 else t.d)
			if t.ecke then
				neu("UICorner", g).CornerRadius = if t.ecke < 0 then UDim.new(1, 0) else UDim.new(t.ecke / max(0.01, min(t.b, t.h)), 0)
			end
			if t.schnitt or t.kante then
				local v = neu("UIGradient", g)
				v.Rotation = t.schnitt or t.kante
				if t.schnitt then v.Transparency = HART end
				if t.fk then
					-- Der Verlauf reicht von Kante zu Kante durch die Mitte des Rahmens; die Außenkante liegt beim Schnitt in der Mitte (0,5), sonst am Ende (1)
					local w = rad(t.schnitt or t.kante :: number)
					local lang = min(t.b / max(1e-6, abs(cos(w))), t.h / max(1e-6, abs(sin(w))))
					local rand = if t.schnitt then 0.5 else 1
					local ab = rand - (t.weit or 1) / lang
					local grund, saum = ton(t.f), ton(t.fk)
					g.BackgroundColor3 = WEISS
					if ab > 0.01 then
						v.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, grund), ColorSequenceKeypoint.new(ab, grund), ColorSequenceKeypoint.new(rand - 0.001, saum), ColorSequenceKeypoint.new(1, saum) })
					else
						v.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, saum:Lerp(grund, rand / (rand - ab))), ColorSequenceKeypoint.new(rand - 0.001, saum), ColorSequenceKeypoint.new(1, saum) })
					end
				end
			elseif t.f2 or t.d2 then
				local v = neu("UIGradient", g)
				v.Rotation = t.winkel or 90
				if t.f2 then v.Color = ColorSequence.new(ton(t.f), ton(t.f2)) end
				if t.d2 then v.Transparency = NumberSequence.new(t.d, t.d2) end
			end
			if t.a == "w" then
				pcall(function()
					local w = neu("UIShadow")
					w.Color, w.Transparency = ton(t.f), t.d
					w.BlurRadius = UDim.new(0, floor((t.weich or 1) * s + 0.5))
					w.Offset, w.Spread = UDim2.new(), UDim2.new()
					w.Parent = g
				end)
			end
		elseif t.a == "b" then
			g = neu("ImageLabel")
			g.BackgroundTransparency = 1
			g.Image = (G.BILD :: any)[t.bild or "schein"]
			g.ImageColor3, g.ImageTransparency = ton(t.f), t.d
		elseif t.a == "t" then
			g = neu("TextLabel")
			g.BackgroundTransparency = 1
			g:SetAttribute("Fest", true) -- nie übersetzen
			g.Font = (Enum.Font :: any)[t.schrift or "Bangers"]
			g.Text = t.text
			g.TextSize = min(100, (t.gr or 5) * s)
			g.TextColor3, g.TextTransparency = ton(t.f), t.d
			if t.links then g.TextXAlignment = Enum.TextXAlignment.Left end -- Sprühstaub: Leerzeichen am Ende einer Zeile zählen in Roblox nicht mit, mittig säße jede Zeile woanders
			if t.rand and t.rand > 0 then
				local u = neu("UIStroke", g)
				u.Color, u.Thickness = ton(t.randf or "kontur"), t.rand * s
				if t.d > 0 then u.Transparency = t.d end
			end
		else
			g = neu("Frame") -- Path2D hängt in einem leeren Rahmen von der Größe des Motivs
			g.BackgroundTransparency = 1
			local ok, q = pcall(neu, "Path2D", nil)
			if ok then
				local l = {}
				for i, p in t.punkte or {} do
					local x, y = p[3] / B, p[4] / H
					l[i] = (Path2DControlPoint :: any).new(UDim2.fromScale(p[1] / B, p[2] / H), UDim2.fromScale(-x, -y), UDim2.fromScale(x, y))
				end
				-- G.STRICH: Im Sammelbild (Wappen.gruppe) zeichnet Roblox Linien gut einen Bildpunkt dünner. Ohne den Zuschlag fehlten die feinen Striche in Zähnen und Mähne
				q.Color3, q.Thickness, q.Closed, q.ZIndex = ton(t.f), max(1, (t.dick or 1) * s) + G.STRICH, t.zu == true, n
				if t.d > 0 then
					-- Path2D hat für Skripte keine Transparency (in Studio ausprobiert): Durchsichtig wird die Linie nur über einen Verlauf.
					-- Der wird mit der Linienfarbe verrechnet, darum ist die Linie selbst weiß
					local v = neu("UIGradient")
					v.Color, v.Transparency = ColorSequence.new(ton(t.f)), NumberSequence.new(t.d)
					q.Color3 = Color3.new(1, 1, 1)
					v.Parent = q
				end
				q.Parent = g
				q:SetControlPoints(l)
			end
			g.Size = UDim2.fromScale(1, 1)
			g.ZIndex, g.BorderSizePixel = n, 0
			g.Parent = wurzel
			if weiter and not weiter() then
				wurzel:Destroy()
				return nil, n
			end
			continue
		end
		g.AnchorPoint = Vector2.new(0.5, 0.5)
		g.Position = UDim2.fromScale(t.x / B, t.y / H)
		g.Size = UDim2.fromScale(t.b / B, t.h / H)
		g.Rotation = t.r
		g.BorderSizePixel = 0
		g.ZIndex = n
		g.Parent = wurzel
		if weiter and not weiter() then
			wurzel:Destroy()
			return nil, n
		end
	end
	return wurzel, n
end

-- ---------- Motive ----------
local dateien = { script.Parent.GraffitiBilder1, script.Parent.GraffitiBilder2, script.Parent.GraffitiBilder3 }
local bilder: { any } = {}
local gelesen = 0
-- Alle Motive aller Künstler. Beim ersten Mal rechnet jede Datei ihre Striche aus: weiter() darf nach jeder Datei auf das nächste Bild warten
-- (sagt es false, wird die Karte gerade gewechselt – die Liste ist dann noch nicht vollständig)
function G.motive(weiter: (() -> boolean)?): { Motiv }
	while gelesen < #dateien do
		gelesen += 1
		local modul = dateien[gelesen]
		local ok, liste = pcall(require :: any, modul) -- eine kaputte Datei hält die anderen nicht auf
		if ok then
			for _, m in liste do table.insert(bilder, m) end
		else
			warn("Graffiti: " .. modul.Name .. " fehlt: " .. tostring(liste))
		end
		if weiter and not weiter() then break end
	end
	return bilder
end
-- Fertig gerechnete Pläne bleiben liegen: Auf der nächsten Karte geht es sofort los
local plaene: { [any]: Plan | false } = {}
function G.geplant(m: Motiv, weiter: (() -> boolean)?): Plan?
	local p = plaene[m]
	if p == nil then
		local ok, neuer = pcall(Bau.plan, m, weiter)
		if ok and not neuer then return nil end -- abgebrochen (neue Karte)
		if not ok then warn("Graffiti „" .. tostring(m.n) .. "“: " .. tostring(neuer)) end
		p = if ok then neuer :: Plan else false
		plaene[m] = p
	end
	return if p then p :: Plan else nil
end
-- In diesen Farben darf das Motiv an die Wand
function G.saetze(m: Motiv): { string }
	local l = { m.farben or "pink" }
	for _, n in m.gut or { "gift", "rot", "weiss" } do
		if not table.find(l, n) then table.insert(l, n) end
	end
	return l
end

-- ---------- An der Wand ----------
G.BILDER = { 0, 8, 14 } -- so viele Wandbilder je Grafikstufe (Niedrig, Mittel, Hoch): die besten Plätze zuerst
G.SAAT = 101 -- eine andere Zahl verteilt die Bilder anders. Mit dieser kommt jedes der 17 Motive auf den Neonkarten dran und überall zusammen zwei- bis achtmal
G.SICHT = 90 -- Studs: Näher beieinander hängt dasselbe Motiv nie, außer die beiden Wände stehen Rücken an Rücken
G.zahl = 0 -- so viele hängen gerade
G.teile = 0 -- aus so vielen Teilen bestehen sie zusammen
-- Je Welt: Farbsätze, die zu ihr passen, und wie die Farbe leuchtet. licht = 1: Sie wird so hell und dunkel wie die Mauer, wie echte Farbe eben.
-- In der Neonstadt leuchtet sie leicht, in Höhle und Lavagrube bleibt sie im Dunkeln zu erkennen
type Welt = { farben: { string }, licht: number, hell: number }
G.WELTEN = {
	hall = { farben = { "rot", "feuer", "weiss", "gift", "schwarz" }, licht = 1, hell = 1 },
	neon = { farben = { "pink", "gift", "eis", "violett", "feuer" }, licht = 0.3, hell = 1.25 },
	roof = { farben = { "rot", "eis", "violett", "gift" }, licht = 1, hell = 1 },
	port = { farben = { "weiss", "rot", "feuer", "eis" }, licht = 1, hell = 1 },
	desert = { farben = { "rot", "weiss", "eis", "schwarz" }, licht = 1, hell = 1 },
	sakura = { farben = { "rot", "schwarz", "weiss", "violett" }, licht = 1, hell = 1 },
	lava = { farben = { "weiss", "eis", "gift", "feuer" }, licht = 0.7, hell = 1.1 },
	ice = { farben = { "violett", "rot", "pink", "schwarz" }, licht = 1, hell = 1 },
	cave = { farben = { "gift", "violett", "eis", "pink" }, licht = 0.6, hell = 1.1 },
} :: { [string]: Welt }
G.WELTEN.zmb = G.WELTEN.hall

local function abstand(a: Color3, b: Color3): number return sqrt((a.R - b.R) ^ 2 + (a.G - b.G) ^ 2 + (a.B - b.B) ^ 2) end
export type Wahl = { t: BasePart, nr: number, motiv: Motiv, farben: string, mass: number } -- mass: Studs je Motiv-Einheit
-- Welches Motiv kommt an welche Wand, in welchen Farben? Gleiche Karte = gleiche Antwort, auf jedem Gerät und in jeder Grafikstufe.
-- Es zählt, wie gut die Form passt und wie oft das Motiv schon da ist; dasselbe Motiv hängt nie zweimal in Sichtweite – dann bleibt die Wand lieber leer
function G.zuordnen(traeger: { BasePart }, welt: string, motive: { Motiv }?): { Wahl }
	local liste = motive or G.motive()
	local w = G.WELTEN[welt] or G.WELTEN.hall
	local sortiert = table.clone(traeger)
	local function nummer(t: BasePart): number return tonumber(t:GetAttribute("Graffiti")) or 99 end
	table.sort(sortiert, function(a: BasePart, b: BasePart): boolean return nummer(a) < nummer(b) end)
	local saat = G.SAAT
	for _, t in sortiert do saat += floor(abs(t.Position.X) * 3 + abs(t.Position.Z) * 7) end
	local z = Bau.zufall(saat)
	local da: { Wahl } = {}
	local oft: { [any]: number } = {}
	local function zugleich(a: BasePart, b: BasePart): boolean -- sieht man beide von einem Platz aus?
		local d = b.Position - a.Position
		if d.Magnitude > G.SICHT then return false end
		local va, vb = -a.CFrame.LookVector, -b.CFrame.LookVector
		return not (va:Dot(vb) < -0.5 and d:Dot(va) < 0.5 and d:Dot(vb) > -0.5) -- Rücken an Rücken: nie
	end
	for _, t in sortiert do
		local tb, th = t.Size.X, t.Size.Y
		local bestes: Motiv?, wert, mass = nil, -1e9, 1
		for _, m in liste do
			local wuerfel = z()
			if plaene[m] == false then continue end -- kaputt
			local s = min(tb / m.b, th / m.h)
			-- Füllt das Motiv den Platz zu 72 % oder mehr, passt es gut genug: Dann entscheidet der Würfel. Sonst hingen auf jeder Karte dieselben Bilder
			local neuer = min(0.72, m.b * m.h * s * s / (tb * th)) * 8 - (oft[m] or 0) * 2 + wuerfel
			if neuer <= wert then continue end
			local frei = true
			for _, q in da do
				if q.motiv == m and zugleich(t, q.t) then
					frei = false
					break
				end
			end
			if frei then bestes, wert, mass = m, neuer, s end
		end
		if not bestes then continue end
		oft[bestes] = (oft[bestes] or 0) + 1
		-- Farben: passend zur Welt, gut zu sehen auf dieser Mauer, anders als bei den Nachbarn
		local farben, best = (bestes :: Motiv).farben or "pink", -1e9
		local alt = t:GetAttribute("AlteWand") :: Color3? or t.Color -- Karten mit neuem Aussehen: Es zählt die Wand von vorher (shared/Kartenbild.luau)
		for _, n in G.saetze(bestes) do
			local satz = G.FARBEN[n]
			if not satz then continue end
			local v = z() * 0.6 + (if table.find(w.farben, n) then 4 else 0) + min(0.6, abstand(satz.haupt, alt)) * 3
			if math.min(abstand(satz.haupt, alt), abstand(satz.haupt, t.Color)) < 0.3 then v -= 6 end
			for _, q in da do
				if q.farben == n then v -= 0.5 + 2.5 * max(0, 1 - (q.t.Position - t.Position).Magnitude / 60) end
			end
			if v > best then farben, best = n, v end
		end
		table.insert(da, { t = t, nr = nummer(t), motiv = bestes :: Motiv, farben = farben, mass = mass })
	end
	return da
end

local haengt: { SurfaceGui } = {}
G.haengt = haengt
-- Alle Wandbilder abnehmen (neue Karte, andere Grafikstufe)
function G.weg()
	for _, g in haengt do g:Destroy() end
	table.clear(haengt)
	G.zahl, G.teile = 0, 0
end
-- Bemalt die Träger einer Karte. weiter() wird nach jedem Teil gerufen und wartet, wenn die Rechenzeit für dieses Bild verbraucht ist; false = aufhören
function G.alle(traeger: { BasePart }, welt: string, stufe: number, weiter: () -> boolean)
	G.weg()
	local grenze = G.BILDER[math.clamp(stufe, 1, 3)]
	if grenze == 0 or #traeger == 0 then return end
	local w = G.WELTEN[welt] or G.WELTEN.hall
	G.motive(weiter)
	if not weiter() then return end
	local vorlagen: { [string]: { bild: Frame, zahl: number } } = {}
	for _, e in G.zuordnen(traeger, welt) do
		if G.zahl >= grenze then break end
		local plan = G.geplant(e.motiv, weiter)
		if not weiter() then return end
		if not plan then continue end
		local wand = e.t.Color
		local name = string.format("%s %s %.2f %.2f %.2f", e.motiv.n, e.farben, wand.R, wand.G, wand.B)
		local v = vorlagen[name]
		local bild: Frame
		local zahl
		if v then
			bild, zahl = v.bild:Clone(), v.zahl
		else
			local satz = table.clone(G.FARBEN[e.farben])
			satz.wand = wand
			local gemalt, n = G.malen(plan, satz, stufe, nil, weiter)
			if not gemalt then return end
			bild, zahl = gemalt, n
			vorlagen[name] = { bild = bild, zahl = n }
		end
		if not e.t.Parent then
			bild:Destroy()
			continue
		end
		local lang = e.mass * max(e.motiv.b, e.motiv.h) -- längere Seite in Studs
		local g: SurfaceGui = neu("SurfaceGui")
		g.AutoLocalize = false
		g.Name = "Graffiti"
		g.Face = Enum.NormalId.Back
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = (e.motiv.px or G.PUNKTE) / lang
		g.LightInfluence, g.Brightness = w.licht, w.hell
		g.MaxDistance = 70 + 11 * lang -- große sieht man weiter weg
		g.ClipsDescendants = false -- der Sprühnebel läuft am Rand weich aus
		g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- was in einem Rahmen steckt, bleibt auf dessen Höhe (Kurven)
		g.Adornee = e.t
		bild.Parent = g
		g.Parent = e.t
		table.insert(haengt, g)
		G.zahl += 1
		G.teile += zahl
		if not weiter() then return end
	end
end

return G
