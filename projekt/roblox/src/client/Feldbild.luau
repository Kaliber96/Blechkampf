--!strict
-- Raketenkrieg: Was zwischen den Basen steht – die Waffenständer (die Waffe schwebt darüber und dreht sich), der Funkturm auf dem Block in der Mitte
-- und die Schrotthaufen zum Einsammeln.
-- Wie bei den Basen stellt der Server nur einfache Klötze hin (Ordner „Basen“, Attribut „Basis“). Basenbild.luau macht sie auf diesem Rechner unsichtbar
-- und ruft die Baupläne hier auf. Maße: vorn ist −Z, unten ist y = 0.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local RD: any = require(RS.Shared.RaketenDaten)
local X = require(RS.Shared.RkZusatz)
local Bau = require(RS.Shared.Bau)
local Sprache = require(RS.Shared.Sprache)
local Effekte = require(script.Parent.Effekte)
local Basenbild = require(script.Parent.Basenbild)
local Raketenbild = require(script.Parent.Raketenbild)
local Ton = require(script.Parent.Ton)
local Wappen = require(script.Parent.Wappen)
local W = Effekte.bausteine
local WZ = Basenbild.werkzeug

local FB = {}
FB.FEIN = { 46, 60 } -- so nah bekommt ein Ständer auf „Hoch“ die ausführliche Waffe, so weit weg wieder die schlichte
FB.FLUG = 0.34 -- so lange fliegen eingesammelte Stücke zum Roboter

local rgb = Color3.fromRGB
local PI = math.pi
local NEON, GLATT, METALL, RIFFEL = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Metal, Enum.Material.DiamondPlate
local STEIN, STOFF, ROST = Enum.Material.Concrete, Enum.Material.Leather, Enum.Material.CorrodedMetal
local STAHL, HELL, DUNKEL, SCHWARZ = rgb(134, 142, 156), rgb(190, 197, 208), rgb(70, 76, 90), rgb(34, 37, 46)
local GELB, KUPFER, ROT = rgb(246, 188, 38), rgb(198, 120, 64), rgb(255, 58, 44)
local BETON2 = rgb(118, 116, 112)
local WEISS = Color3.new(1, 1, 1)
local NEUTRAL = rgb(214, 222, 236) -- niemand hält den Funkturm
local BEIDE = { -1, 1 }
local NULL = CFrame.new()
local function dreh(x: number, y: number, z: number): CFrame return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z)) end
local function teamFarbe(i: number): Color3 return if D.TEAMFARBEN[(tonumber(i) or -9) + 1] then Bau.farbe(D.TEAMFARBEN[i + 1][1]) else NEUTRAL end

-- Eine Stange von a nach b
local function stange(z: any, dick: number, a: Vector3, b: Vector3, farbe: Color3, mat: Enum.Material?, o: any?): any
	local m, v = (a + b) / 2, b - a
	local e: any = o or {}
	e.r = CFrame.lookAt(Vector3.zero, v, if math.abs(v.Unit.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis)
	return z.k(dick, dick, v.Magnitude, m.X, m.Y, m.Z, farbe, mat, e)
end
-- Schild, das zum Betrachter schaut; von: So weit weg ist es noch zu sehen
local function schild(p: BasePart, breit: number, hoch: number, von: number): BillboardGui
	local g = Instance.new("BillboardGui")
	g.AutoLocalize = false
	g.Name = "Preisschild"
	g.Size = UDim2.fromScale(breit, hoch)
	g.MaxDistance = von
	g.LightInfluence = 0
	g.AlwaysOnTop = false
	g.Adornee = p
	g.Parent = p
	return g
end
local function zeile(g: Instance, text: string, y: number, h: number, farbe: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position, l.Size = UDim2.fromScale(0, y), UDim2.fromScale(1, h)
	l.Font, l.TextScaled, l.TextColor3, l.Text = Enum.Font.GothamBlack, true, farbe, text
	l:SetAttribute("Fest", true)
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness, s.Transparency = rgb(10, 12, 20), 2, 0.1
	s.Parent = l
	l.Parent = g
	return l
end

-- ---------- Waffenständer ----------
-- Klotz 2,2 × 1,3 × 2,2: gepanzerter Sockel mit Strahler; die Waffe schwebt in seinem Licht. Farbe = Klasse der Waffe
local function waffeBauen(b: any, fein: boolean)
	if b.waffe then b.waffe.modell:Destroy() end
	local m = Bau.waffe(b.nr, b.farbe, not fein)
	m.Name = "Schauwaffe"
	local g = m:GetExtentsSize()
	m:ScaleTo(math.clamp(3.1 / math.max(g.X, g.Y, g.Z), 0.5, 1.7)) -- auch das Scharfschützengewehr bleibt im Lichtring
	local griff = m.PrimaryPart :: BasePart
	local mitte = griff.CFrame:PointToObjectSpace(m:GetBoundingBox().Position)
	for _, t in m:GetDescendants() do
		if t:IsA("BasePart") then t.CanCollide, t.CanQuery, t.CanTouch, t.CastShadow = false, false, false, false end
	end
	griff.Anchored = true
	m.Parent = b.modell
	b.waffe = { modell = m, griff = griff, mitte = CFrame.new(-mitte), fein = fein }
end
local function stand(b: any)
	local z, k = b.z, b.klotz
	local F: Color3 = k.Color
	b.farbe, b.nr = F, k:GetAttribute("Waffe") or 1
	-- Bodenplatte mit gelben Marken
	z.w(3, 0.22, 0, 0.11, 0, DUNKEL, METALL)
	z.w(2.5, 0.12, 0, 0.27, 0, SCHWARZ, GLATT, { ab = 2 })
	for i = 0, 7 do
		z.vor = CFrame.Angles(0, i * PI / 4, 0)
		z.k(0.46, 0.05, 0.15, 0, 0.235, -1.37, GELB, nil, { ab = 3 })
	end
	z.vor = NULL
	-- Sockel mit vier Panzerplatten, Leuchtschlitzen und Streben an den Ecken
	z.w(1.86, 0.84, 0, 0.72, 0, SCHWARZ, METALL)
	for i = 0, 3 do
		z.vor = CFrame.Angles(0, i * PI / 2, 0)
		z.k(1.24, 0.86, 0.24, 0, 0.72, -0.95, STAHL, METALL, { r = dreh(8, 0, 0) })
		z.k(0.8, 0.12, 0.06, 0, 0.8, -1.07, F, NEON, { r = dreh(8, 0, 0) })
		z.k(1.0, 0.1, 0.1, 0, 1.12, -0.93, HELL, METALL, { ab = 3, r = dreh(8, 0, 0) })
		z.vor = CFrame.Angles(0, (i + 0.5) * PI / 2, 0)
		z.k(0.3, 1.1, 0.44, 0, 0.72, -1.14, HELL, METALL, { ab = 2 })
		-- Greifer: halten das Licht zusammen
		z.k(0.2, 0.72, 0.24, 0, 1.52, -1.02, DUNKEL, METALL, { ab = 2, r = dreh(20, 0, 0) })
		z.k(0.15, 0.16, 0.15, 0, 1.92, -0.87, F, NEON, { ab = 2, r = dreh(20, 0, 0) })
	end
	z.vor = NULL
	-- Strahler
	z.w(1.66, 0.16, 0, 1.2, 0, STAHL, METALL)
	z.w(1.38, 0.06, 0, 1.3, 0, F, NEON)
	z.w(1.04, 0.08, 0, 1.31, 0, SCHWARZ, GLATT, { ab = 2 })
	z.w(0.5, 0.1, 0, 1.32, 0, WEISS, NEON, { ab = 2 })
	z.kegel(2.5, 2.9, 0, 2.78, 0, F, NEON, { ab = 2, t = 0.92, r = dreh(180, 0, 0), n = "Licht" })
	-- Lichtring um die Waffe
	local kranz: any = nil
	if b.guete >= 3 then
		kranz = WZ.gruppe(b, CFrame.new(0, 2.85, 0))
		WZ.ring(kranz, 12, 1.62, 0.05, 0.06, 0, F, NEON)
		for i = 0, 2 do
			kranz.vor = CFrame.Angles(0, i * 2 * PI / 3, 0)
			kranz.k(0.34, 0.13, 0.13, 0, 0, -1.62, WEISS, NEON)
		end
		kranz.vor = NULL
	end
	waffeBauen(b, false)
	local art = D.WAFFEN[b.nr]
	local g = schild(WZ.ort(b, 0, 4.7, 0), 5, 1.7, if b.guete == 1 then 45 else 72)
	zeile(g, Sprache.t(art.n), 0, 0.46, WEISS)
	zeile(g, Sprache.t(tostring(k:GetAttribute("Preis") or 0) .. " Schrott"), 0.48, 0.52, F:Lerp(WEISS, 0.25))
	b.takt = function(_dt: number, jetzt: number)
		local cam = workspace.CurrentCamera
		if b.guete >= 3 and cam then
			local weit = (cam.CFrame.Position - b.ort.Position).Magnitude
			if weit < FB.FEIN[1] and not b.waffe.fein then waffeBauen(b, true) elseif weit > FB.FEIN[2] and b.waffe.fein then waffeBauen(b, false) end
		end
		local t = jetzt + b.saat * 6
		local w = b.waffe
		w.griff.CFrame = b.ort * CFrame.new(0, 2.85 + math.sin(t * 1.7) * 0.1, 0) * CFrame.Angles(0, t * 0.9, 0) * dreh(7, 0, 0) * w.mitte
		if kranz then kranz.setzen(CFrame.new(0, 2.85, 0) * CFrame.Angles(math.sin(t * 0.8) * 0.12, -t * 0.6, math.cos(t * 0.8) * 0.12)) end
	end
end

-- ---------- Funkturm ----------
-- Der Steinblock in der Kartenmitte (12,5 × 15 × 12,5) trägt den Sendemast. An seinen vier Seiten hängen Banner in der Farbe des Teams, das den Turm hält,
-- mit seinem Tier darauf (client/Wappen.luau); solange ihn niemand hält, mit dem Schädel im Fadenkreuz.
-- Am Boden zeigt ein Kreis aus Leuchtstücken, wie weit er schon eingenommen ist.
local ECKE_L = CFrame.fromMatrix(Vector3.zero, Vector3.zAxis, -Vector3.yAxis, Vector3.xAxis) -- Keile für die Spitze eines Banners
local ECKE_R = CFrame.fromMatrix(Vector3.zero, -Vector3.zAxis, -Vector3.yAxis, -Vector3.xAxis)
local function funk(b: any)
	local z = b.z
	local bunt: { any }, licht: { any }, tuecher: { any } = {}, {}, {} -- wechselt mit dem Team: Stoff, Leuchten und das Tier
	local function stoff(p: any) if p then table.insert(bunt, p) end end
	local function leuchte(p: any) if p then table.insert(licht, p) end end
	-- Vier Seiten: Banner, Kabelschächte, Schaltschränke
	for i = 0, 3 do
		z.vor = CFrame.Angles(0, i * PI / 2, 0)
		local tuch = z.k(3.6, 7.6, 0.1, 0, 8.9, -6.44, NEUTRAL, STOFF)
		stoff(tuch)
		table.insert(tuecher, tuch)
		stoff(z.keil(0.1, 1.3, 1.8, -0.9, 4.45, -6.44, NEUTRAL, STOFF, { ab = 2, r = ECKE_L }))
		stoff(z.keil(0.1, 1.3, 1.8, 0.9, 4.45, -6.44, NEUTRAL, STOFF, { ab = 2, r = ECKE_R }))
		z.k(4.2, 0.24, 0.3, 0, 12.8, -6.48, SCHWARZ, METALL)
		for _, s in BEIDE do
			-- Kabel vom Dach in den Schaltschrank
			z.w(0.34, 11.2, s * 4.7, 9, -6.42, KUPFER, METALL, { ab = 2 })
			z.w(0.2, 11.2, s * 4.36, 9, -6.38, SCHWARZ, METALL, { ab = 3 })
			for q = 0, 2 do z.k(0.9, 0.2, 0.36, s * 4.55, 6 + q * 3.4, -6.42, STAHL, METALL, { ab = 3 }) end
			z.k(1.9, 2.5, 0.5, s * 4.6, 2.3, -6.5, STAHL, METALL, { ab = 2 })
			z.k(1.6, 2.2, 0.06, s * 4.6, 2.3, -6.77, DUNKEL, METALL, { ab = 3 })
			leuchte(z.k(0.9, 0.42, 0.06, s * 4.6, 2.9, -6.81, NEUTRAL, NEON, { ab = 2 }))
			for q = -1, 1 do z.k(0.14, 0.14, 0.05, s * 4.6 + q * 0.3, 2.36, -6.81, ({ rgb(90, 230, 120), GELB, ROT })[q + 2], NEON, { ab = 3 }) end
			z.k(0.7, 0.5, 0.05, s * 4.6, 1.75, -6.81, GELB, nil, { ab = 3 })
			-- Strahler an der Dachkante
			z.k(1.2, 0.46, 0.5, s * 4.7, 15.5, -5.9, SCHWARZ, METALL, { ab = 3, r = dreh(-38, 0, 0) })
			leuchte(z.k(1, 0.3, 0.06, s * 4.7, 15.62, -6.12, NEUTRAL, NEON, { ab = 3, r = dreh(-38, 0, 0) }))
		end
	end
	z.vor = NULL
	-- Fuß des Mastes auf dem Dach
	z.k(4.6, 0.5, 4.6, 0, 15.4, 0, BETON2, STEIN)
	z.k(2.7, 1, 2.7, 0, 16.1, 0, DUNKEL, METALL)
	-- Vier Beine, rot und weiß wie an echten Sendemasten; sie laufen nach oben zusammen
	local UNTEN, OBEN, AUSSEN, INNEN = 15.6, 28, 1.75, 0.5
	local function eck(x: number, q: number, y: number): Vector3
		local r = AUSSEN + (INNEN - AUSSEN) * (y - UNTEN) / (OBEN - UNTEN)
		return Vector3.new(x * r, y, q * r)
	end
	local n = if b.guete >= 3 then 6 elseif b.guete == 2 then 4 else 2
	local h = (OBEN - UNTEN) / n
	for _, x in BEIDE do
		for _, q in BEIDE do
			for s = 0, n - 1 do
				local y = UNTEN + s * h
				stange(z, 0.3, eck(x, q, y), eck(x, q, y + h + 0.05), if s % 2 == 0 then ROT:Lerp(SCHWARZ, 0.12) else rgb(236, 238, 242), METALL)
			end
		end
	end
	-- Rahmen und Kreuzstreben zwischen den Beinen
	for s = 1, n do
		local y0, y1 = UNTEN + (s - 1) * h, UNTEN + s * h
		for i = 0, 3 do
			local x0, q0 = ({ -1, 1, 1, -1 })[i + 1], ({ -1, -1, 1, 1 })[i + 1]
			local x1, q1 = ({ 1, 1, -1, -1 })[i + 1], ({ -1, 1, 1, -1 })[i + 1]
			stange(z, 0.15, eck(x0, q0, y1), eck(x1, q1, y1), STAHL, METALL, { ab = 2 })
			if (s + i) % 2 == 0 then stange(z, 0.12, eck(x0, q0, y0), eck(x1, q1, y1), HELL, METALL, { ab = 2 }) else stange(z, 0.12, eck(x1, q1, y0), eck(x0, q0, y1), HELL, METALL, { ab = 2 }) end
		end
	end
	z.w(0.34, 15, 0, 23, 0, DUNKEL, METALL)
	-- Laufsteg auf halber Höhe
	z.w(3.3, 0.16, 0, 21.8, 0, DUNKEL, RIFFEL, { ab = 2 })
	WZ.ring(z, 8, 1.6, 0.08, 0.08, 22.7, GELB, METALL, { ab = 3 })
	for i = 0, 7 do z.k(0.08, 0.85, 0.08, math.sin(i * PI / 4) * 1.6, 22.3, math.cos(i * PI / 4) * 1.6, GELB, METALL, { ab = 3 }) end
	-- Richtfunk-Schüsseln und Trommeln
	for i, s in { { 0, 19.2, 2.2, 1.2 }, { 118, 20.2, 1.8, 1.15 }, { 236, 18.4, 1.8, 1.2 } } do
		z.vor = CFrame.Angles(0, math.rad(s[1]), 0)
		local o: any = { ab = if i == 1 then 1 else 2 }
		z.schale(s[3], s[3], 0.6, 0, s[2], -s[4], HELL, METALL, { ab = o.ab, r = dreh(6, 0, 0) })
		z.l(s[3] * 0.8, 0.08, 0, s[2], -s[4] - 0.28, rgb(236, 240, 246), nil, { ab = o.ab })
		stange(z, 0.09, Vector3.new(0, s[2], -s[4] - 0.3), Vector3.new(0, s[2], -s[4] - 0.85), SCHWARZ, METALL, { ab = 3 })
		leuchte(z.k(0.2, 0.2, 0.2, 0, s[2], -s[4] - 0.9, NEUTRAL, NEON, { ab = 2 }))
	end
	for i = 0, 2 do
		z.vor = CFrame.Angles(0, math.rad(60 + i * 120), 0)
		z.l(0.95, 0.5, 0, 24.4 + i * 0.7, -1, rgb(228, 232, 240), nil, { ab = 2 })
		z.l(0.7, 0.06, 0, 24.4 + i * 0.7, -1.27, DUNKEL, nil, { ab = 3 })
	end
	z.vor = NULL
	-- Spitze: Sender-Ringe, Antennen, Warnlicht
	z.w(1.5, 0.2, 0, 28.1, 0, SCHWARZ, METALL)
	z.w(0.2, 4.6, 0, 30.4, 0, HELL, METALL)
	for i = 0, 2 do
		local w = i * 2 * PI / 3
		z.w(0.09, 3, math.sin(w) * 0.6, 29.6, math.cos(w) * 0.6, HELL, METALL, { ab = 2 })
	end
	local ringe = {}
	for i, r in { 1.35, 1.05, 0.75 } do
		if i > b.guete then break end
		local g = WZ.gruppe(b, CFrame.new(0, 28.6 + i * 0.8, 0))
		WZ.ring(g, if b.guete >= 3 then 12 else 8, r, 0.13, 0.13, 0, NEUTRAL, NEON)
		for _, p in g.wurzel:GetChildren() do if p:IsA("BasePart") then leuchte(p) end end
		ringe[i] = g
	end
	local spitze = z.ball(0.5, 0, 32.9, 0, ROT, NEON)
	if spitze then table.insert(b.blinker, spitze) end
	-- Radarbalken
	local radar: any = nil
	if b.guete >= 2 then
		radar = WZ.gruppe(b, CFrame.new(0, 27.1, 0))
		radar.k(2.6, 0.5, 0.2, 0, 0, -0.75, rgb(228, 232, 240))
		radar.k(2.4, 0.1, 0.06, 0, 0, -0.88, ROT, NEON)
		radar.k(0.2, 0.2, 0.7, 0, 0, -0.35, SCHWARZ, METALL)
	end
	-- Wellen von der Spitze: so weit reicht der Sender (nur solange ihn jemand hält)
	local welle: ParticleEmitter? = nil
	if b.guete >= 2 then
		local e = W.strahler(WZ.ort(b, 0, 30.6, 0), "Funkwelle", W.WELLE, 2.2, 0.1, 0, W.zahl(1.5, 17), W.zahl(0.35, 0.6, 1), NEUTRAL, 0.8)
		e.Rate = 0.9
		e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
		e.EmissionDirection = Enum.NormalId.Top
		welle = e
	end
	-- Kreis am Boden
	local r = RD.FUNKTURM.r / D.MASS
	local stueck = {}
	local zahl = if b.guete >= 3 then 40 elseif b.guete == 2 then 32 else 20
	local lang = 2 * r * math.tan(PI / zahl)
	for i = 0, zahl - 1 do
		z.vor = CFrame.Angles(0, -i * 2 * PI / zahl, 0)
		stueck[i + 1] = z.k(lang * 0.84, 0.1, 0.42, 0, 0.06, -r, NEUTRAL, NEON, { t = 0.45, n = "Kreis" })
	end
	z.vor = NULL
	-- Lichtkeil, der wie ein Radar über den Boden streicht
	local keil: UIGradient? = nil
	local keilBild: Frame? = nil
	if b.guete >= 2 then
		local p = WZ.ort(b, 0, 0.29, 0, Vector3.new(r * 2, 0.05, r * 2))
		local sg = Instance.new("SurfaceGui")
		sg.AutoLocalize = false
		sg.Name = "Radar"
		sg.Face, sg.LightInfluence, sg.SizingMode, sg.PixelsPerStud, sg.ZOffset = Enum.NormalId.Top, 0, Enum.SurfaceGuiSizingMode.PixelsPerStud, 10, 1
		local f = Instance.new("Frame")
		f.Name, f.Size, f.BackgroundColor3, f.BorderSizePixel = "Strahl", UDim2.fromScale(1, 1), NEUTRAL, 0
		local rund = Instance.new("UICorner")
		rund.CornerRadius = UDim.new(0.5, 0)
		rund.Parent = f
		local v = Instance.new("UIGradient")
		pcall(function() (v :: any).Type = (Enum :: any).GradientType.Conical end)
		v.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.8, 1), NumberSequenceKeypoint.new(0.995, 0.55), NumberSequenceKeypoint.new(1, 1) })
		v.Parent = f
		f.Parent = sg
		sg.Parent = p
		keil, keilBild = v, f
	end

	local haelt, nimmt, voll = -2, -2, -1 -- wie es gerade gemalt ist
	b.takt = function(_dt: number, jetzt: number)
		local k = b.klotz
		local o, c, p = k:GetAttribute("Haelt") or -1, k:GetAttribute("Nimmt") or -1, k:GetAttribute("Stand") or 0
		if o ~= haelt then
			local farbe = teamFarbe(o)
			for _, t in bunt do t.Color = farbe:Lerp(SCHWARZ, if o >= 0 then 0.55 else 0.72) end -- dunkler Stoff, damit das Tier leuchtet
			if b.guete >= 2 then
				local tier = Wappen.TEAM[o + 1]
				for _, t in tuecher do
					if tier then Wappen.spaeter(t, Enum.NormalId.Front, tier.motiv, tier.farben, b.guete - 1, { dreh = tier.hoch, gross = 0.98, weit = 200 })
					else Wappen.spaeter(t, Enum.NormalId.Front, "Blechschaedel", "weiss", b.guete - 1, { gross = 0.96, y = 0.42, weit = 200 }) end
				end
			end
			for _, t in licht do t.Color = farbe end
			for _, l in b.licht do -- „Strom aus“ merkt sich die Farbe
				if table.find(licht, l.teil) then l.farbe = farbe end
			end
			if welle then
				welle.Color = ColorSequence.new(farbe)
				welle.Enabled = o >= 0
			end
			if haelt ~= -2 and o >= 0 then
				-- Eingenommen: Ein Ring läuft über das Feld, der Mast blitzt auf
				local fuss = b.ort.Position
				Effekte.ring(fuss + Vector3.new(0, 0.5, 0), farbe, r * 2.6, 0.9)
				Effekte.ring(fuss + Vector3.new(0, 15.8, 0), farbe, 26, 0.8)
				Effekte.blitzlicht(fuss + Vector3.new(0, 29, 0), farbe, 60, 0.7)
				Effekte.funken(fuss + Vector3.new(0, 30, 0), farbe, 4)
				Ton.ton("rk_klack", 0.8, 1, fuss + Vector3.new(0, 16, 0), 220)
				Ton.ton("rk_blitz", 1.3, 0.6, fuss + Vector3.new(0, 28, 0), 220)
			end
		end
		local an = math.floor(p * zahl + 0.5)
		if an ~= voll or c ~= nimmt or o ~= haelt then
			local farbe = teamFarbe(if c >= 0 then c else o)
			for i, t in stueck do
				local hell = i <= an
				t.Color = if hell then farbe else NEUTRAL
				t.Transparency = if hell then 0 else 0.55
			end
			if keilBild then keilBild.BackgroundColor3 = farbe end
		end
		haelt, nimmt, voll = o, c, an
		if keil then keil.Rotation = (jetzt * 70) % 360 end
		if radar then radar.setzen(CFrame.new(0, 27.1, 0) * CFrame.Angles(0, -jetzt * 1.5, 0)) end
		for i, g in ringe do
			local t = jetzt * 1.3 + i * 0.7
			g.setzen(CFrame.new(0, 28.6 + i * 0.8 + math.sin(t) * 0.12, 0) * CFrame.Angles(math.sin(t * 0.7) * 0.16, t * (if i % 2 == 0 then -1 else 1), 0))
		end
	end
end

-- ---------- Schrotthaufen ----------
-- Lose Stücke, darüber dreht sich ein goldenes Zahnrad. Wer ihn einsammelt, zu dem fliegen die Stücke hin
type Flug = { teil: BasePart, von: CFrame, zu: BasePart?, ort: Vector3, ab: number, dauer: number, gross: Vector3 }
local fliegt: { Flug } = {}
-- Winkel um die Mitte, Abstand, Höhe, Größe (3), Neigung zur Mitte, Verdrehung, Farbe, Stoff. Die vorderen reichen für „Niedrig“
local STUECKE: { { any } } = {
	{ 0, 0.7, 0.27, 1, 0.1, 0.8, 34, 8, rgb(158, 78, 48), ROST }, { 122, 0.7, 0.27, 0.9, 0.1, 0.8, 36, -10, rgb(128, 134, 146), METALL },
	{ 240, 0.72, 0.26, 0.95, 0.1, 0.74, 32, 14, rgb(146, 66, 46), ROST }, { 182, 0.6, 0.3, 0.46, 0.46, 0.84, 12, 6, rgb(62, 108, 172), METALL },
	{ 302, 0.6, 0.3, 0.6, 0.36, 0.6, 16, 24, rgb(214, 162, 54), METALL }, { 60, 0.6, 0.32, 0.6, 0.44, 0.62, 12, -18, rgb(84, 90, 104), METALL },
	{ 30, 0.24, 0.66, 0.66, 0.34, 0.5, 8, 30, rgb(110, 116, 130), METALL }, { 200, 0.26, 0.7, 0.8, 0.09, 0.66, 24, 40, rgb(170, 176, 186), METALL },
	{ 275, 0.28, 0.66, 0.44, 0.34, 0.5, 10, -30, rgb(150, 72, 48), ROST }, { 150, 0.1, 0.86, 0.17, 0.17, 1.5, 38, 0, rgb(206, 212, 220), METALL },
	{ 330, 0.12, 0.8, 0.2, 0.2, 1.3, 30, 20, KUPFER, METALL }, { 85, 1.15, 0.1, 0.32, 0.18, 0.32, 0, 20, rgb(206, 212, 220), METALL },
	{ 215, 1.2, 0.1, 0.3, 0.18, 0.3, 0, 50, rgb(214, 162, 54), METALL },
}
local GOLD, GOLD2 = rgb(255, 196, 52), rgb(255, 226, 130)
local function haufen(b: any)
	local z = b.z
	local gross = (b.klotz:GetAttribute("Wert") or 0) >= 100
	local s = if gross then 1.35 else 1
	z.w(2.5 * s, 0.05, 0, 0.03, 0, rgb(58, 52, 46), nil, { t = 0.45, ab = 2 })
	b.lose = {}
	for i, q in STUECKE do
		if i > (if b.guete >= 3 then 13 elseif b.guete == 2 then 8 else 5) then break end
		z.vor = CFrame.Angles(0, b.saat * 6 + math.rad(q[1]), 0)
		local p = z.k(q[4] * s, q[5] * s, q[6] * s, 0, q[3] * s, -q[2] * s, q[9], q[10], { n = "Schrott", r = dreh(-q[7], q[8], 0) })
		table.insert(b.lose, p)
	end
	-- altes Rad, an den Haufen gelehnt
	z.vor = CFrame.Angles(0, b.saat * 6 + 2.6, 0)
	for i, d in { 1.1, 0.5 } do
		local rad = z.w(d * s, (0.18 + i * 0.05) * s, 0, 0.52 * s, -0.95 * s, if i == 1 then rgb(52, 56, 66) else rgb(170, 176, 186), METALL, { n = "Schrott", ab = 2, r = dreh(-60, 0, 0) })
		if rad then table.insert(b.lose, rad) end
	end
	z.vor = NULL
	-- Zahnrad: Man sieht von weitem, dass hier Schrott liegt
	local g = WZ.gruppe(b, CFrame.new(0, 2.1 * s, 0))
	g.l(1.02 * s, 0.24 * s, 0, 0, 0, GOLD, METALL)
	g.l(0.8 * s, 0.28 * s, 0, 0, 0, GOLD2, NEON, { ab = 2 })
	g.l(0.66 * s, 0.3 * s, 0, 0, 0, GOLD, METALL, { ab = 2 })
	g.l(0.34 * s, 0.33 * s, 0, 0, 0, SCHWARZ, GLATT)
	for i = 0, 7 do
		g.vor = CFrame.Angles(0, 0, i * PI / 4)
		g.k(0.27 * s, 0.26 * s, 0.24 * s, 0, 0.6 * s, 0, GOLD, METALL)
	end
	g.vor = NULL
	b.rad = g
	-- Lichtsäule und Glitzern
	local unten, oben = Instance.new("Attachment"), Instance.new("Attachment")
	local traeger = WZ.ort(b, 0, 0, 0)
	unten.Position, oben.Position = Vector3.new(0, 0.2, 0), Vector3.new(0, if gross then 13 else 9, 0)
	unten.Parent, oben.Parent = traeger, traeger
	local l = Instance.new("Beam")
	l.Name = "Lichtsaeule"
	l.Attachment0, l.Attachment1, l.FaceCamera = unten, oben, true
	l.Width0, l.Width1, l.Segments = 1.3 * s, 0.7 * s, 1
	l.Texture, l.TextureMode, l.TextureSpeed, l.TextureLength = W.SCHEIN, Enum.TextureMode.Stretch, 0, 1
	l.Color, l.LightEmission, l.LightInfluence, l.Brightness = ColorSequence.new(GOLD), 1, 0, 1.6
	l.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.85) })
	l.Parent = traeger
	if b.guete >= 2 then
		local e = W.strahler(WZ.ort(b, 0, 1, 0, Vector3.new(2 * s, 1.4 * s, 2 * s)), "Glitzern", W.SCHEIN, 0.7, 1.2, 180, W.zahl(0, 0.34, 0), W.zahl(0, 0, 1), GOLD2, 1)
		e.Rate = if b.guete >= 3 then 6 else 3
		e.Enabled = true
	end
	b.takt = function(_dt: number, jetzt: number)
		local t = jetzt + b.saat * 7
		g.setzen(CFrame.new(0, (2.1 + math.sin(t * 2.4) * 0.12) * s, 0) * CFrame.Angles(0, t * 2.1, 0))
	end
	-- Der Server nimmt den Haufen weg, sobald ihn jemand einsammelt
	b.weg = function(da: boolean)
		if not da then return end -- die ganze Karte geht
		local pos = b.ort.Position
		local wer: BasePart?, nah = nil, 7.5
		for _, m in workspace:GetChildren() do
			local w = if m:IsA("Model") then m:FindFirstChild("HumanoidRootPart") else nil
			if w and w:IsA("BasePart") then
				local d = Vector3.new(w.Position.X - pos.X, 0, w.Position.Z - pos.Z).Magnitude
				if d < nah then wer, nah = w, d end
			end
		end
		if not wer then return end -- niemand da: Er verschwindet einfach
		local jetzt = os.clock()
		for i, p in b.lose do
			p.Anchored, p.CastShadow = true, false
			p.Parent = W.ordner()
			table.insert(fliegt, { teil = p, von = p.CFrame, zu = wer, ort = pos, ab = jetzt + i * 0.018, dauer = FB.FLUG * (0.85 + 0.3 * ((i * 7) % 5) / 5), gross = p.Size })
		end
		Effekte.funken(pos + Vector3.new(0, 1.2, 0), GOLD, 2)
		Ton.ton("rk_schrott", if gross then 0.86 else 1, 0.8, pos, 60)
	end
end

-- ---------- Versorgungskiste ----------
-- Klotz 5 × 3,6 × 5: gepanzerter Abwurfbehälter mit Dornen auf dem Deckel. Farbe, Zeichen darüber und Schrift sagen, was drin ist.
local INHALT: { [string]: Color3 } = { schrott = rgb(255, 196, 52), schild = rgb(80, 196, 255), halb = rgb(255, 58, 44) }
FB.INHALT = INHALT
-- Der Behälter selbst; z = Werkzeug eines Bauwerks oder ein bewegliches Stück (Rkmehrbild.luau lässt ihn damit vom Himmel fallen)
function FB.kiste(z: any, inhalt: string)
	local F = INHALT[inhalt] or GELB
	z.k(4.72, 3.2, 4.72, 0, 1.8, 0, DUNKEL, METALL)
	z.k(5.1, 0.42, 5.1, 0, 0.23, 0, SCHWARZ, RIFFEL)
	z.k(5.1, 0.34, 5.1, 0, 3.44, 0, SCHWARZ, RIFFEL)
	for _, x in BEIDE do
		for _, q in BEIDE do
			z.k(0.8, 3.5, 0.8, x * 2.16, 1.8, q * 2.16, STAHL, METALL)
			z.kegel(0.62, 1.4, x * 2.05, 4.25, q * 2.05, HELL, METALL, { r = dreh(q * 14, 0, -x * 14) })
			for _, y in { 0.95, 2.75 } do z.ball(0.26, x * 2.5, y, q * 2.5, HELL, METALL, { ab = 3 }) end
		end
	end
	local platte: any = nil
	for i = 0, 3 do
		z.vor = CFrame.Angles(0, i * PI / 2, 0)
		local p = z.k(3.4, 2.1, 0.2, 0, 1.72, -2.4, if i % 2 == 0 then STAHL else rgb(112, 118, 132), METALL)
		if i == 0 then platte = p end
		z.k(3.4, 0.2, 0.12, 0, 2.94, -2.44, F, NEON)
		z.k(3.4, 0.14, 0.12, 0, 0.62, -2.44, F, NEON, { ab = 2 })
		if i ~= 0 then
			for _, s in BEIDE do z.k(0.3, 2.2, 0.18, s * 0.95, 1.72, -2.5, SCHWARZ, METALL, { ab = 2, r = dreh(0, 0, s * 24) }) end
			z.l(0.9, 0.22, 0, 1.72, -2.5, F, NEON, { ab = 2 })
			z.l(0.5, 0.28, 0, 1.72, -2.52, SCHWARZ, METALL, { ab = 2 })
		end
		-- Bremsdüsen unter dem Deckel
		z.k(0.9, 0.5, 0.36, 0, 3.4, -2.6, STAHL, METALL, { ab = 2 })
	end
	z.vor = NULL
	z.w(2.4, 0.16, 0, 3.66, 0, F, NEON)
	z.w(1.9, 0.22, 0, 3.7, 0, SCHWARZ, METALL)
	return platte
end
local function kiste(b: any)
	local z, k = b.z, b.klotz
	local inhalt = tostring(k:GetAttribute("Inhalt"))
	local F = INHALT[inhalt] or GELB
	local platte = FB.kiste(z, inhalt)
	if platte and b.guete >= 2 then Wappen.spaeter(platte, Enum.NormalId.Front, "Blechschaedel", "weiss", b.guete - 1, { gross = 0.9, weit = 90 }) end
	-- Zeichen des Inhalts schwebt darüber: Zahnrad, Panzerschild oder kleine Rakete
	local g = WZ.gruppe(b, CFrame.new(0, 5.6, 0))
	local rakete: BasePart? = nil
	if inhalt == "halb" then
		local w = Raketenbild.modell(1, math.max(1, b.guete), 0.55)
		w.Parent = b.modell
		rakete = w
	elseif inhalt == "schild" then
		g.k(1.5, 1.2, 0.34, 0, 0.35, 0, F, METALL)
		g.keil(0.34, 0.75, 0.9, -0.375, -0.7, 0, F, METALL, { r = ECKE_L })
		g.keil(0.34, 0.75, 0.9, 0.375, -0.7, 0, F, METALL, { r = ECKE_R })
		g.k(1.1, 0.16, 0.42, 0, 0.6, 0, WEISS, NEON)
		g.k(0.16, 1.4, 0.42, 0, 0.1, 0, SCHWARZ, METALL)
		for _, s in BEIDE do g.kegel(0.3, 0.7, s * 0.75, 1.1, 0, HELL, METALL, { r = dreh(0, 0, -s * 24) }) end
	else
		g.l(1.3, 0.3, 0, 0, 0, F, METALL)
		g.l(0.95, 0.36, 0, 0, 0, rgb(255, 226, 130), NEON, { ab = 2 })
		g.l(0.5, 0.42, 0, 0, 0, SCHWARZ, GLATT)
		for i = 0, 7 do
			g.vor = CFrame.Angles(0, 0, i * PI / 4)
			g.k(0.32, 0.34, 0.3, 0, 0.76, 0, F, METALL)
		end
		g.vor = NULL
	end
	local tafel = schild(WZ.ort(b, 0, 8.1, 0), 8.4, 2, if b.guete == 1 then 70 else 130)
	zeile(tafel, Sprache.t("Versorgungskiste"), 0, 0.46, WEISS)
	local unten = zeile(tafel, Sprache.t(X.KISTE_NAMEN[inhalt] or ""), 0.48, 0.52, F:Lerp(WEISS, 0.3))
	-- Kreis am Boden: So nah muss man stehen; er füllt sich in der Farbe des Teams
	local r = X.KISTE.r
	local stueck = {}
	local n = if b.guete >= 3 then 28 elseif b.guete == 2 then 24 else 16
	local lang = 2 * r * math.tan(PI / n)
	for i = 0, n - 1 do
		z.vor = CFrame.Angles(0, -i * 2 * PI / n, 0)
		stueck[i + 1] = z.k(lang * 0.8, 0.1, 0.4, 0, 0.06, -r + 0.2, NEUTRAL, NEON, { t = 0.4, n = "Kreis" })
	end
	z.vor = NULL
	local voll, nimmt, streit = -1, -2, false
	b.takt = function(_dt: number, jetzt: number)
		local c, p = k:GetAttribute("Nimmt") or -1, k:GetAttribute("Stand") or 0
		local an = math.floor(p * n + 0.5)
		if an ~= voll or c ~= nimmt then
			if an > voll and voll >= 0 then Ton.ton("rk_klack", 1.1 + p * 0.5, 0.35, b.ort.Position, 60) end
			voll, nimmt = an, c
			local farbe = teamFarbe(c)
			for i, t in stueck do
				t.Color = if i <= an then farbe else NEUTRAL
				t.Transparency = if i <= an then 0 else 0.5
			end
		end
		local st = k:GetAttribute("Streit") == true
		if st ~= streit then
			streit = st
			unten.Text = Sprache.t(if st then "Umkämpft" else X.KISTE_NAMEN[inhalt] or "")
		end
		local lage = CFrame.new(0, 5.7 + math.sin(jetzt * 2) * 0.15, 0) * CFrame.Angles(0, jetzt * 1.6, 0)
		if rakete then rakete.CFrame = b.ort * lage * dreh(70, 0, 0) else g.setzen(lage) end
	end
end

function FB.fliegend(): number return #fliegt end -- für die Prüfungen
function FB.bild(_dt: number)
	local jetzt = os.clock()
	for i = #fliegt, 1, -1 do
		local f = fliegt[i]
		local x = (jetzt - f.ab) / f.dauer
		if f.zu and f.zu.Parent then f.ort = f.zu.Position end
		if x >= 1 or not f.teil.Parent then
			f.teil:Destroy()
			table.remove(fliegt, i)
		elseif x > 0 then
			local y = x * x * (2.2 - 1.2 * x) -- erst zögernd, dann gerissen
			local ort = f.von.Position:Lerp(f.ort, y) + Vector3.new(0, math.sin(x * PI) * 1.6, 0)
			f.teil.Size = f.gross * (1 - 0.7 * y)
			f.teil.CFrame = CFrame.new(ort) * f.von.Rotation * CFrame.Angles(x * 7, x * 5, 0)
		end
	end
end

function FB.start()
	RunService.Heartbeat:Connect(FB.bild)
end

-- nah: Weiter weg genügt die nächste einfachere Stufe
Basenbild.PLAN.stand = { bauen = stand, feld = true, nah = 85 }
Basenbild.PLAN.funk = { bauen = funk, feld = true }
Basenbild.PLAN.kiste = { bauen = kiste, feld = true }
Basenbild.PLAN.haufen = { bauen = haufen, feld = true, nah = 85 }

return FB
