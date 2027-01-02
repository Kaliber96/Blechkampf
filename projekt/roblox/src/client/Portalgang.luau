--!strict
-- Portalgang (25.12.): Was geschieht, wenn jemand durch den Riss eines Portals läuft. Nur Darstellung – über Stimmen entscheidet allein der Server.
--   davor: Ab 14 Studs zieht der Riss an einem: Der Bildrand färbt sich, das Bild weitet sich, kurz davor saugt es hörbar
--   mittendrin: Die Naht reißt um den Körper auf (Portalbild.durch), das Sichtfeld ruckt, ein Wirbel aus Lichtbahnen dreht sich um den Blick und schießt vorbei, das Bild bebt
--     sanft, ein tiefer Schlag mit Nachhall. Der Wirbel dreht sich nach der Zeit und läuft weich aus: Man wird in das hineingezogen, was man von draußen gesehen hat
--   danach: Drei Sekunden haftet Energie am Roboter und tropft ab. Verlässt man das Portal, klingt es mit einem kurzen Gegenstück aus
--   Andere: Wer zusieht, sieht und hört dasselbe am Portal und am Roboter, nur leiser und ohne den eigenen Bildschirm
--   Matchstart: ein kurzer Tunnel in der Farbe des Portals, das gewonnen hat. Er liegt nur darüber und hält nichts auf
-- Wer im Riss hin und her läuft, löst das volle Programm nur alle G.SPERRE Sekunden aus; dazwischen knistert es leise. Und wer weit weg von jedem Portal steht, wird nicht
-- jedes Bild geprüft: erst wieder, wenn er eines erreicht haben könnte.
-- „Niedrig“: nur Ton und Farbschleier. „Weniger Bewegung“ (Einstellung von Roblox): kein Ruck, kein Beben, keine Schlieren.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Netz = require(RS.Shared.Netz)
local Leistung = require(script.Parent.Leistung)
local Effekte = require(script.Parent.Effekte)
local Ton = require(script.Parent.Ton)
local ST = require(script.Parent.Portalstoff)
local PO = require(script.Parent.Portalbild)

local G = {}
G.SOG = 14 -- so weit reicht der Sog
G.HAFTET = 3 -- Sekunden, die die Energie am Roboter hängt
G.RUCK = 15 -- so viel Grad weitet sich das Sichtfeld im Durchgang
G.TUNNEL = 1.1 -- Sekunden Übergang zum Match
G.ENG = 4.4 -- so weit neben der Mitte zählt es noch als Durchgang
G.SCHARF = 1.4 -- so weit vor oder hinter dem Riss muss man gewesen sein, damit er (wieder) auslöst
G.SPERRE = 2.5 -- Sekunden: So lange löst dieselbe Figur am selben Portal nicht noch einmal alles aus
G.LAUFT = 60 -- Studs je Sekunde: schneller kommt niemand heran (Laufen 22, dazu Rutschen, Sprung und Flug)
G.HAFTEN = { 0, 1, 2 } -- an so vielen anderen haftet je Stufe zugleich Energie
G.LAUTE = 3 -- so viele Fremde hört man höchstens je Sekunde hindurchgehen
G.zahl = 0 -- (für die Prüfung) eigene Durchgänge
G.fremd = 0 -- … und die der anderen

local BAHNEN = 14 -- Schlieren rings um die Kamera: zehn dünne und vier breite, rauchige
local WINDUNG = 1.5 -- so weit (Bogenmaß) windet sich eine Bahn von fern bis nah um den Blick
local WEISS = Color3.new(1, 1, 1)
local PI = math.pi

local gui: ScreenGui? = nil
local rand: { Frame } = {}
local randstand = -1
local rohr: Part? = nil
local schlieren: { Beam } = {}
local schlierenstand = -1
local winkel = 0 -- so weit ist der Wirbel um den Blick gedreht
G.schleier, G.fahrt, G.ruck = 0, 0, 0 -- wie stark gerade: Farbe am Bildrand, Schlieren, Ruck im Sichtfeld
local farbe = WEISS
local zuletztRuck = 0
local tunnelBis = 0
local uhr = 0
local gefaerbt: Color3? = nil

local function bauen()
	local spieler = Players.LocalPlayer
	local pg = spieler and spieler:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local g = Instance.new("ScreenGui")
	g.Name, g.ResetOnSpawn, g.IgnoreGuiInset, g.DisplayOrder = "PortalSchleier", false, true, 6
	g.AutoLocalize = false
	g.Enabled = false
	for i, x in { { 0, 0, 0.17, 1, 0 }, { 0.83, 0, 0.17, 1, 180 }, { 0, 0, 1, 0.15, 90 }, { 0, 0.85, 1, 0.15, 270 } } do
		local f = Instance.new("Frame")
		f.Name = "Rand"
		f.BorderSizePixel, f.Active = 0, false
		f.Position, f.Size = UDim2.fromScale(x[1], x[2]), UDim2.fromScale(x[3], x[4])
		f.BackgroundTransparency = 0
		local v = Instance.new("UIGradient")
		v.Rotation = x[5]
		v.Transparency = ST.reihe(0, 0.15, 0.35, 0.72, 1, 1)
		v.Parent = f
		f.Parent = g
		rand[i] = f
	end
	g.Parent = pg
	gui = g
end

-- Schlieren: Lichtbahnen, die sich als Schraube um den Blick winden und nach hinten vorbeischießen
local function rohrBauen(cam: Camera)
	local t = ST.traeger("Portalschlieren", cam.CFrame, Vector3.new(0.2, 0.2, 0.2), cam)
	table.clear(schlieren)
	for i = 1, BAHNEN do
		local breit = i > 10
		local w = if breit then i * PI / 2 + 0.4 else i * 2 * PI / 10 + (i % 3) * 0.13
		local r0, r1, tief = if breit then 7.5 else 4 + (i * 7 % 5) * 0.5, if breit then 3.4 else 2.3 + (i * 7 % 5) * 0.24, if breit then 12 else 14
		local weg = tief - 2.2
		-- Anfang und Ende liegen auf einem Trichter; die Bahn beginnt und endet in Laufrichtung der Schraube
		local function punkt(u: number, r: number, z: number): (Attachment, number)
			local a = Instance.new("Attachment")
			local c, s = math.cos(u), math.sin(u)
			local lauf = Vector3.new(-s * r * WINDUNG + c * (r1 - r0), c * r * WINDUNG + s * (r1 - r0), weg)
			local x = lauf.Unit
			a.CFrame = CFrame.fromMatrix(Vector3.new(c * r, s * r, -z), x, x:Cross(Vector3.new(c, s, 0)).Unit)
			a.Parent = t
			return a, lauf.Magnitude / 3
		end
		local a, l0 = punkt(w, r0, tief)
		local b, l1 = punkt(w + WINDUNG, r1, 2.2)
		local s = Instance.new("Beam")
		s.Attachment0, s.Attachment1 = a, b
		s.CurveSize0, s.CurveSize1 = l0, l1
		s.FaceCamera, s.Segments = true, 8
		s.LightEmission, s.LightInfluence = 1, 0
		if breit then
			s.Width0, s.Width1, s.Brightness = 5, 2.4, 1.5
			s.Texture, s.TextureMode, s.TextureLength, s.TextureSpeed = ST.RAUCH, Enum.TextureMode.Stretch, 1.3, 1.5 + (i % 3) * 0.3
			s.Transparency = ST.reihe(0, 1, 0.3, 0.2, 0.75, 0.35, 1, 1)
		else
			s.Width0, s.Width1, s.Brightness = 0.14, 0.26, 1.6
			s.Texture, s.TextureMode, s.TextureLength, s.TextureSpeed = ST.FLECK, Enum.TextureMode.Stretch, 1.4 + (i % 4) * 0.3, 2.6 + (i % 3) * 0.7
			s.Transparency = ST.reihe(0, 1, 0.25, 0.2, 0.8, 0.3, 1, 1)
		end
		s.LocalTransparencyModifier = 1
		s.Enabled = false
		s.Parent = t
		schlieren[i] = s
	end
	rohr = t
	schlierenstand, gefaerbt = -1, nil
end

local function zeigen(cam: Camera, dt: number)
	-- Farbe am Bildrand
	local g = gui
	local s = math.floor(math.clamp(G.schleier, 0, 0.8) * 24 + 0.5) / 24
	if g and s ~= randstand then
		randstand = s
		g.Enabled = s > 0
		for _, f in rand do f.BackgroundTransparency = 1 - s end
	end
	local f = math.floor(math.clamp(G.fahrt, 0, 1) * 40 + 0.5) / 40
	if f > 0 or schlierenstand > 0 then
		local r = rohr
		if not r or r.Parent ~= cam then
			rohrBauen(cam)
			r = rohr
		end
		winkel = (winkel + dt * (1.2 + 5.5 * f)) % (2 * PI) -- schnell hinein, weich aus
		if r then r.CFrame = cam.CFrame * CFrame.Angles(0, 0, winkel) end
		if f ~= schlierenstand then
			schlierenstand = f
			for _, b in schlieren do b.Enabled, b.LocalTransparencyModifier = f > 0, 1 - f * (2 - f) end
		end
	end
	if gefaerbt ~= farbe then
		gefaerbt = farbe
		for _, x in rand do x.BackgroundColor3 = farbe end
		for i, b in schlieren do b.Color = ColorSequence.new(if i > 10 then farbe elseif i % 3 == 0 then WEISS else farbe:Lerp(WEISS, 0.35)) end
	end
end

-- Energie haftet am Roboter: Funken lösen sich, Tropfen fallen, dazu ein Schimmer über dem ganzen Körper, der langsam vergeht
local haftet: { [Model]: number } = {}
local fremdHaftet = 0
function G.aufladen(figur: Model, st: ST.Stoff, eigen: boolean)
	local w = figur.PrimaryPart
	if not w or Leistung.stufe <= 1 or haftet[figur] and uhr - haftet[figur] < 1 then return end
	local hoch = Leistung.stufe >= 3
	local menge = 38 * (if hoch then 1 else 0.5) * (if eigen then 1 else 0.7)
	if not eigen then
		if fremdHaftet >= G.HAFTEN[math.clamp(Leistung.stufe, 1, 3)] or PO.platz() < menge * 2.4 then return end
		fremdHaftet += 1
	end
	haftet[figur] = uhr
	local liste: { ST.Quelle } = {}
	local traeger = Instance.new("Part") -- so groß wie der Körper, reitet auf ihm mit
	traeger.Name = "PortalEnergie"
	traeger.Transparency, traeger.CanCollide, traeger.CanQuery, traeger.CanTouch, traeger.Massless, traeger.CastShadow = 1, false, false, false, true, false
	traeger.Size, traeger.CFrame = Vector3.new(2.6, 4.2, 2), w.CFrame
	local naht = Instance.new("WeldConstraint")
	naht.Part0, naht.Part1 = w, traeger
	naht.Parent = traeger
	local an = ST.quelle(liste, "Haftet", traeger, ST.FLECK, 0, 0.35, 0.7, 0, function(q)
		ST.wurf(q, 0.4, 2, 180, Vector3.new(0, 1.5, 0), 0, 0)
		q.Size, q.Transparency = ST.reihe(0, 0, 0.2, 1.15, 1, 0), ST.reihe(0, 0, 0.7, 0.15, 1, 1)
		q.Color, q.Brightness, q.VelocityInheritance = ST.farben(st.kern, st.kante2 or st.kante), 2, 0.3
	end)
	local tropfen = ST.quelle(liste, "Tropft", traeger, ST.FLECK, 0, 0.5, 0.8, 0, function(q)
		ST.wurf(q, 0, 1, 40, Vector3.new(0, -17, 0), 0, 0)
		ST.striche(q, 1.7)
		q.Size, q.Transparency = ST.reihe(0, 0, 0.12, 0.6, 1, 0.3), ST.reihe(0, 0, 0.8, 0.1, 1, 1)
		q.Color, q.Brightness = ST.farben(st.kern, st.kante), 2
	end)
	local n = (if hoch then 1 else 0.5) * (if eigen then 1 else 0.7)
	traeger.Parent = figur
	an.Rate, tropfen.Rate = 48 * n, 14 * n
	PO.vormerken(menge, G.HAFTET, eigen)
	local schimmer: Highlight? = nil
	if hoch then
		local h = Instance.new("Highlight")
		h.Name = "PortalGlanz"
		h.FillColor, h.OutlineColor = st.kante, st.kern
		h.FillTransparency, h.OutlineTransparency = 0.35, 0.1
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Adornee, h.Parent = figur, traeger
		schimmer = h
	end
	task.spawn(function()
		local t = 0
		while t < G.HAFTET and traeger.Parent and #PO.portale > 0 do -- (im Match leuchtet niemand)
			local sek = if eigen then 0.1 else 0.25 -- bei anderen genügt es gröber
			task.wait(sek)
			t += sek
			local rest = math.max(0, 1 - t / G.HAFTET)
			an.Rate, tropfen.Rate = 48 * n * rest, (if t < 0.5 then 14 else 28 * rest) * n
			local g = schimmer
			if g then g.FillTransparency, g.OutlineTransparency = 1 - 0.65 * rest * rest, 1 - 0.9 * rest end
		end
		an.Enabled, tropfen.Enabled = false, false
		if schimmer then schimmer:Destroy() end
		if not eigen then fremdHaftet -= 1 end
		task.wait(0.9)
		traeger:Destroy()
		haftet[figur] = nil
	end)
end

local sogTon: Sound? = nil -- der eigene Sog; bricht im Durchgang ab
local laute: { number } = {} -- wann zuletzt ein Fremder zu hören war
-- Jemand ist durch die Ebene des Risses gelaufen. leise: gerade eben schon einmal (G.SPERRE)
function G.durch(p: PO.Portal, figur: Model, ort: Vector3, richtung: number, eigen: boolean, leise: boolean?)
	local welt = p.basis * ort
	if eigen and sogTon then
		sogTon:Stop()
		sogTon = nil
	end
	if leise then
		if eigen then G.zahl += 1 else G.fremd += 1 end
		PO.zucken(p, ort)
		Ton.ton("portal_knistern", 1.2, if eigen then 0.16 else 0.1, if eigen then nil else welt, 40)
		return
	end
	PO.durch(p, ort, richtung, if eigen then 1 else 0.85, eigen)
	G.aufladen(figur, p.st, eigen)
	if eigen then
		G.zahl += 1
		farbe = p.st.kante
		G.schleier = 0.5
		if not ST.ruhig() then
			G.ruck = 1
			if Leistung.stufe > 1 then
				G.fahrt = 1
				Effekte.beben = math.max(Effekte.beben, 0.34)
			end
		end
		Ton.ton("portal_schlag", 1, 0.45) -- (die Aufnahme ist mit 1,3 ausgesteuert: kommt mit knapp 0,6 an)
		Ton.ton("portal_knistern", 1, 0.5)
		task.delay(0.12, function() Ton.ton("portal_hall", 1, 0.5) end)
	else
		G.fremd += 1
		for i = #laute, 1, -1 do if uhr - laute[i] > 1 then table.remove(laute, i) end end
		if #laute >= G.LAUTE then return end
		table.insert(laute, uhr)
		Ton.ton("portal_schlag", 1.1, 0.4, welt, 70)
		Ton.ton("portal_knistern", 1.1, 0.35, welt, 60)
		Ton.ton("portal_hall", 1.15, 0.25, welt, 80)
	end
end

-- Kurzer Tunnel zum Match. Er liegt über der Blende aus Ansage.luau und wartet auf nichts
function G.tunnel(f: Color3)
	farbe = f
	tunnelBis = uhr + G.TUNNEL
	PO.sog("portal_tunnel", G.TUNNEL, 1, 0.5)
	Ton.ton("portal_schlag", 1.1, 0.5)
end

type Weg = { z: { [number]: number }, seite: { [number]: number? }, drin: { [number]: boolean? }, zuletzt: { [number]: number }, sog: number, ab: number, vorher: Vector3? }
local wege: { [Model]: Weg } = setmetatable({}, { __mode = "k" }) :: any
-- Eine Figur gegen alle Portale prüfen. Gibt zurück, wie nah die eigene dem Riss ist (0 … 1)
local function verfolgen(figur: Model, w: BasePart, eigen: boolean, dt: number): number
	local g: Weg = wege[figur] or { z = {}, seite = {}, drin = {}, zuletzt = {}, sog = -9, ab = 0, vorher = nil }
	wege[figur] = g
	if uhr < g.ab then return 0 end
	local wo = w.Position
	local best, stark = 1e9, 0
	for _, p in PO.portale do
		local b = p.basis.Position
		local x, y = wo.X - b.X, wo.Z - b.Z
		local d = x * x + y * y
		if d < best then best = d end
		if d > 576 then -- weiter als 24 Studs
			if g.z[p.nr] then g.z[p.nr], g.drin[p.nr], g.seite[p.nr] = nil :: any, nil, nil end
			continue
		end
		local ort = p.basis:PointToObjectSpace(wo)
		local vor = g.z[p.nr]
		local weit = math.sqrt(ort.X * ort.X + ort.Z * ort.Z)
		g.z[p.nr] = if weit < 24 then ort.Z else nil :: any
		if weit > 24 or ort.Y > 16 or ort.Y < -4 then
			g.drin[p.nr], g.seite[p.nr] = nil, nil
			continue
		end
		-- Scharf ist der Riss erst, wenn man deutlich auf einer Seite stand. Wer genau in der Ebene stehen bleibt und zappelt, löst also nicht immer wieder aus
		local seite = g.seite[p.nr]
		if not vor or math.abs(vor - ort.Z) >= 8 then seite = nil end -- hingestellt, nicht gelaufen
		if math.abs(ort.Z) > G.SCHARF then
			if not seite or math.abs(ort.X) >= G.ENG then seite = math.sign(ort.Z) end
		end
		local quer = seite ~= nil and seite * ort.Z <= 0 and vor ~= nil
		g.seite[p.nr] = if quer then nil else seite
		if quer and math.abs(ort.X) < G.ENG then
			g.drin[p.nr] = true
			local leise = uhr - (g.zuletzt[p.nr] or -99) < G.SPERRE
			if not leise then g.zuletzt[p.nr] = uhr end
			G.durch(p, figur, ort, if (seite :: number) < 0 then 1 else -1, eigen, leise)
		elseif g.drin[p.nr] and weit > 7 then -- wieder draußen: das kürzere Gegenstück
			g.drin[p.nr] = nil
			-- erst wenn der Schlag verklungen ist: Eins nach dem anderen, kein Stapel
			task.delay(math.max(0, 1 - (uhr - (g.zuletzt[p.nr] or 0))), function()
				if #PO.portale == 0 then return end
				if eigen then Ton.ton("portal_aus", 1, 0.4) else Ton.ton("portal_aus", 1.1, 0.2, wo, 60) end
			end)
			PO.nachbeben(p, if eigen then 0.4 else 0.25)
			if eigen and not ST.ruhig() then G.ruck = math.min(G.ruck, 0) - 0.3 end
		end
		if eigen and weit < G.SOG then
			local nah = 1 - weit / G.SOG
			if nah > stark then
				stark = nah
				if G.schleier < 0.35 then farbe = p.st.kante end
			end
			-- Der Sog schwillt an, bis man im Riss steht: Wie lange das noch dauert, sagt das eigene Tempo
			local alt = g.vorher
			if weit < G.SOG - 1 and alt and math.abs(ort.X) < G.ENG + 2 and not g.drin[p.nr] and uhr - g.sog > 4 then
				local hin = (math.abs(p.basis:PointToObjectSpace(alt).Z) - math.abs(ort.Z)) / math.max(dt, 0.001)
				if hin > 6 then
					g.sog = uhr
					sogTon = PO.sog("portal_sog", math.min(2, math.abs(ort.Z) / hin), 1, 0.4)
				end
			end
		end
	end
	g.vorher = wo
	local weg = math.sqrt(best) - 24
	g.ab = if weg > 6 then uhr + math.min(0.5, weg / G.LAUFT) else 0
	return stark
end

local andere = 0
function G.takt(dt: number)
	uhr += dt
	dt = math.min(dt, 0.1)
	local cam = workspace.CurrentCamera
	if not cam then return end
	local tunnel = tunnelBis > uhr
	if #PO.portale == 0 and not tunnel and G.schleier <= 0 and G.fahrt <= 0 and randstand <= 0 and schlierenstand <= 0 then
		zuletztRuck = 0
		return
	end
	local ich = Players.LocalPlayer
	local c = ich and ich.Character
	local w = c and c.PrimaryPart
	local sog = 0
	if #PO.portale > 0 then
		if c and w then sog = verfolgen(c, w :: BasePart, true, dt) end
		andere += dt
		if andere > 0.08 then
			local seit = andere
			andere = 0
			for _, s in Players:GetPlayers() do
				local f = s ~= ich and s.Character or nil
				local r = f and f.PrimaryPart
				if f and r then verfolgen(f, r :: BasePart, false, seit) end
			end
		end
	end
	local ruhig = ST.ruhig()
	-- Schleier und Schlieren klingen ab; im Sog bleibt ein Rest stehen
	local grund = sog * sog * 0.34
	G.schleier = math.max(grund, G.schleier - dt * (0.35 + G.schleier * 1.6))
	G.fahrt = math.max(0, G.fahrt - dt * 1.3)
	if tunnel then
		local t = 1 - (tunnelBis - uhr) / G.TUNNEL
		G.schleier = 0.6 * (1 - t)
		G.fahrt = if ruhig or Leistung.stufe <= 1 then 0 else 1 - t * t
	end
	zeigen(cam, dt)
	-- Sichtfeld: im Sog wird es weiter, im Durchgang ruckt es auf und federt zurück. (Main.client zieht es jedes Bild ein Stück auf seinen Wert – das wird hier herausgerechnet)
	G.ruck *= math.exp(-dt * 4.2)
	if math.abs(G.ruck) < 0.004 then G.ruck = 0 end
	local soll = if ruhig or #PO.portale == 0 then 0 else G.ruck * G.RUCK + sog * sog * 5
	if soll ~= 0 or zuletztRuck ~= 0 then
		local grundwert = cam.FieldOfView - zuletztRuck * (1 - math.min(1, dt * 10))
		cam.FieldOfView = math.clamp(grundwert + soll, 40, 110)
		zuletztRuck = soll
	end
end

function G.start()
	bauen()
	local phase: string? = nil
	local sieger: Color3? = nil
	Netz.holen("Stand").OnClientEvent:Connect(function(s: any)
		if type(s) ~= "table" then return end
		if s.phase == "pause" then sieger = PO.fuehrt() or sieger end
		if phase == "pause" and s.phase == "spiel" then
			G.tunnel(sieger or Color3.fromRGB(61, 252, 255))
			sieger = nil
		end
		phase = s.phase
	end)
	RunService:BindToRenderStep("BlechduellPortalgang", Enum.RenderPriority.Camera.Value + 2, G.takt)
	task.spawn(function() Ton.nameVorladen({ "portal_sog", "portal_knistern", "portal_schlag", "portal_hall", "portal_raste", "portal_aus", "portal_tunnel" }) end)
end

return G
