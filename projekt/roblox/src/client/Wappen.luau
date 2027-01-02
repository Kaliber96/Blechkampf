--!strict
-- Wappen (24.12.): sprüht die Bestien aus GraffitiBilder1–3.luau auf beliebige Flächen – auf den Boden der Teamseiten, auf die Basen des Raketenkriegs,
-- auf die Banner der Lobby und in die Mitte jeder Karte (Mittelbild.luau). Früher standen dort Pfeile, Winkel und Rauten.
-- Team Rot hat den Drachen, Team Blau den Hai: So erkennt man auch ohne Schrift, wem ein Platz gehört.
local RunService = game:GetService("RunService")
local Graffiti = require(script.Parent.Graffiti)
local Leistung = require(script.Parent.Leistung)

local W = {}
-- hoch: so gedreht springt das Tier nach oben (für schmale Banner)
W.TEAM = { { motiv = "Drache", farben = "rot", hoch = -90 }, { motiv = "Haimaul", farben = "eis", hoch = 90 } }
W.PUNKTE = 640 -- Bildpunkte der längeren Seite
W.VORRAT = 12 -- so viele fertige Bilder bleiben liegen (vier Seiten einer Basis brauchen dasselbe)
W.teile = 0 -- so viele Teile stecken in allen Bildern, die bisher gesprüht wurden (für die Prüfung)
W.gemalt = 0 -- so oft wurde wirklich gemalt und nicht nur abgezogen (für die Prüfung)

-- gross: Anteil der Fläche, den das Bild füllt (1 = ganz) · dreh: Grad im Uhrzeigersinn · x, y: Lage auf der Fläche (0,5 = Mitte)
-- licht: 1 = so hell und dunkel wie die Umgebung, 0 = leuchtet selbst · weit: ab hier (Studs) wird es nicht mehr gezeichnet · hoch: liegt über anderen Bildern
-- ohne: Schichten, die fehlen sollen (nebel, rand, schatten, saum, kontur) · grund: Farbe hinter dem Bild (für Kratzer und abgeplatzte Stellen)
export type Wunsch = { gross: number?, dreh: number?, x: number?, y: number?, licht: number?, hell: number?, weit: number?, hoch: number?, ohne: { [string]: boolean }?, grund: Color3?, px: number? }

local nachName: { [string]: any }? = nil
function W.finde(name: string): any -- das Motiv mit diesem Namen, sonst nil
	local l = nachName
	if not l then
		l = {}
		for _, m in Graffiti.motive() do l[m.n] = m end
		nachName = l
	end
	return (l :: any)[name]
end

local vorlagen: { [string]: { bild: Frame, zahl: number } } = {}
local folge: { string } = {}
local inArbeit: { [string]: boolean } = {} -- das malt gerade jemand (in Häppchen, über mehrere Bilder)
local function schluessel(name: string, farben: string, stufe: number, px: number, o: Wunsch?): string
	local ohne, grund = o and o.ohne, o and o.grund
	local s = name .. " " .. farben .. " " .. stufe .. " " .. px
	if ohne then
		local l = {}
		for k, v in ohne do if v then table.insert(l, k) end end
		table.sort(l)
		s ..= " -" .. table.concat(l, "-")
	end
	if grund then s ..= " " .. grund:ToHex() end
	return s
end
-- Das fertige Bild (ohne Fläche). nil: gibt es nicht, oder weiter() hat abgebrochen. Stufe 1 = nur der Kern, 3 = alles
function W.bild(name: string, farben: string, stufe: number, px: number, o: Wunsch?, weiter: (() -> boolean)?): (Frame?, number)
	local m = W.finde(name)
	if not m then return nil, 0 end
	local ohne, grund = o and o.ohne, o and o.grund
	local s = schluessel(name, farben, stufe, px, o)
	local v = vorlagen[s]
	if v then return v.bild:Clone(), v.zahl end
	inArbeit[s] = true
	local ok, bild: any, zahl: any = pcall(function(): (Frame?, number)
		local plan = Graffiti.geplant(m, weiter)
		if not plan then return nil, 0 end
		local satz = table.clone(Graffiti.FARBEN[farben] or Graffiti.FARBEN[m.farben or "rot"])
		if grund then satz.wand = grund end
		return Graffiti.malen(plan, satz, stufe, px, weiter, ohne)
	end)
	inArbeit[s] = nil
	if not ok then error(bild, 0) end
	if not bild then return nil, 0 end
	W.gemalt += 1
	-- Beim Malen vergehen einige Bilder. War in dieser Zeit jemand anders mit demselben Motiv fertig, gilt seins: Jedes darf nur einmal in der Reihe
	-- stehen. Sonst griff der Platzmacher unten beim zweiten Mal ins Leere, und die Fläche blieb leer (24.12., im echten Studio gesehen)
	local schon = vorlagen[s]
	if schon then
		bild:Destroy()
		return schon.bild:Clone(), schon.zahl
	end
	vorlagen[s] = { bild = bild, zahl = zahl }
	table.insert(folge, s)
	while #folge > W.VORRAT do
		local alt = table.remove(folge, 1) :: string
		vorlagen[alt].bild:Destroy()
		vorlagen[alt] = nil
	end
	return bild:Clone(), zahl
end

-- Sammelbild: Alles darin malt Roblox einmal auf ein eigenes Blatt und legt danach nur noch dieses Blatt hin. In echtem Roblox gemessen (2.1.2027):
-- Das Bild in der Kartenmitte kostete vorher 280 Zeichenbefehle, jetzt 1; ein Tier vor der Mauer 138, jetzt 1. Das Blatt belegt nur Speicher, solange man es sieht.
-- Es schneidet am Rand ab – darum ist es hier größer als das Bild (W.LUFT), damit der Sprühnebel weich ausläuft
W.LUFT = 1.25
function W.gruppe(groesse: UDim2): CanvasGroup
	local g = Instance.new("CanvasGroup")
	g.Name = "Blatt"
	g.BackgroundTransparency, g.BorderSizePixel = 1, 0
	g.AnchorPoint, g.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	g.Size = groesse
	return g
end

-- Sprüht ein Motiv auf eine Seite eines Teils. Breite und Höhe der Fläche bestimmen die Größe; das Bild bleibt immer ganz darauf
function W.auf(p: BasePart, seite: Enum.NormalId, name: string, farben: string, stufe: number, o: Wunsch?, weiter: (() -> boolean)?): SurfaceGui?
	local m = W.finde(name)
	if not m or not p.Parent then return nil end
	local g = p.Size
	local b, h = g.X, g.Y -- vorn und hinten
	if seite == Enum.NormalId.Top or seite == Enum.NormalId.Bottom then b, h = g.Z, g.X -- siehe boden()
	elseif seite == Enum.NormalId.Left or seite == Enum.NormalId.Right then b, h = g.Z, g.Y end
	local w: Wunsch = o or {}
	local dreh = w.dreh or 0
	if dreh % 180 == 90 then b, h = h, b end
	local px = w.px or W.PUNKTE
	local mass = math.min(b / m.b, h / m.h) * (w.gross or 1) -- Studs je Motiv-Einheit
	local bild, zahl = W.bild(name, farben, stufe, px, w, weiter)
	if not bild then return nil end
	if not p.Parent or (weiter and not weiter()) then -- inzwischen abgeräumt
		bild:Destroy()
		return nil
	end
	local s = Instance.new("SurfaceGui")
	s.AutoLocalize = false
	s.Name = "Wappen"
	s.Face = seite
	s.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	s.PixelsPerStud = px / (mass * math.max(m.b, m.h))
	s.LightInfluence, s.Brightness = w.licht or 1, w.hell or 1
	s.MaxDistance = w.weit or 160
	s.ZOffset = w.hoch or 0
	s.ClipsDescendants = false -- der Sprühnebel läuft am Rand weich aus
	s.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	s.ResetOnSpawn = false
	s:SetAttribute("Motiv", name .. " " .. farben) -- für die Prüfung
	local blatt = W.gruppe(UDim2.fromOffset(math.ceil(bild.Size.X.Offset * W.LUFT), math.ceil(bild.Size.Y.Offset * W.LUFT)))
	blatt.Rotation = dreh
	blatt.Position = UDim2.fromScale(w.x or 0.5, w.y or 0.5)
	bild.Parent = blatt
	blatt.Parent = s
	s.Parent = p
	W.teile += zahl
	return s
end

-- Dasselbe im Hintergrund, in kleinen Häppchen: für Modelle, die in einem einzigen Bild entstehen (Basenbild.luau, Feldbild.luau).
-- Ein neuer Auftrag für dasselbe Teil ersetzt das alte Bild; name = nil nimmt es nur weg
function W.spaeter(p: BasePart?, seite: Enum.NormalId, name: string?, farben: string, stufe: number, o: Wunsch?)
	if not p then return end
	local q = p
	local nr = (tonumber(q:GetAttribute("Wappenlauf")) or 0) + 1
	q:SetAttribute("Wappenlauf", nr)
	local alt = q:FindFirstChild("Wappen")
	if alt then alt:Destroy() end
	if not name then return end
	local motiv = name
	local function gilt(): boolean return q.Parent ~= nil and q:GetAttribute("Wappenlauf") == nr end
	task.spawn(function()
		task.wait()
		-- Vier Tücher und beide Basen wollen im selben Augenblick dasselbe Bild: Einer malt, die anderen warten und ziehen es ab
		local s = schluessel(motiv, farben, stufe, o and o.px or W.PUNKTE, o)
		while inArbeit[s] and gilt() do task.wait() end
		if gilt() then W.auf(q, seite, motiv, farben, stufe, o, Leistung.bauzeit(gilt).weiter) end
	end)
end

-- Unsichtbarer Träger für ein Bild auf dem Boden: b breit, h tief, die Oberkante des Bilds zeigt in Richtung „oben“ (Vector3 in der Ebene)
function W.boden(ort: Vector3, b: number, h: number, oben: Vector3, wohin: Instance): Part
	local p = Instance.new("Part")
	p.Name = "Wappenboden"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	-- Auf der Oberseite eines Teils zeigt „oben“ im Bild nach −X und „rechts“ nach −Z (nachgemessen, siehe flaeche() in Bodenlicht.luau)
	p.Size = Vector3.new(h, 0.05, b)
	p.CFrame = CFrame.fromMatrix(ort, -oben.Unit, Vector3.yAxis)
	p.Parent = wohin
	return p
end

-- ---------- Teamseiten ----------
W.GROESSEN = { 15, 12, 9.5 } -- so breit (Studs) ist das Tier vor der Mauer des Teams; die nächste Größe, wenn für die größere kein Platz ist
W.VERDECKT = 0.22 -- höchstens so viel davon darf unter Kisten und Wänden liegen
-- Vor die linke Mauer kommt das Tier von Team Rot, vor die rechte das von Team Blau, jedes schaut aufrecht, wer von der eigenen Mauer zur Mitte läuft.
-- koerper: alles Feste der Karte. Gesucht wird der freieste Fleck, am liebsten in der Mitte der Seite.
function W.seite(koerper: { BasePart }, s: number, breite: number, tiefe: number, m: any, weiter: () -> boolean): (number?, number, number)
	local nah: { { number } } = {}
	for i, t in koerper do
		local p = t.Position
		if p.X * s > breite / 2 - 34 and p.Y - t.Size.Y / 2 < 3 then
			local r, u, l, g = t.CFrame.RightVector, t.CFrame.UpVector, t.CFrame.LookVector, t.Size / 2
			local hx, hz = math.abs(r.X) * g.X + math.abs(u.X) * g.Y + math.abs(l.X) * g.Z, math.abs(r.Z) * g.X + math.abs(u.Z) * g.Y + math.abs(l.Z) * g.Z
			if hx < 30 and hz < 30 then table.insert(nah, { p.X - hx, p.X + hx, p.Z - hz, p.Z + hz }) end
		end
		if i % 300 == 0 and not weiter() then return nil, 0, 0 end
	end
	for _, b in W.GROESSEN do
		local h = b * m.h / m.b
		local gut, gx, gz = W.VERDECKT * b * h, nil :: number?, 0
		for i = 0, 3 do
			local x = s * (breite / 2 - 4.4 - h / 2 - i * 2.5)
			for k = 0, math.floor((tiefe / 2 - 12 - b / 2) / 4) do
				for _, v in { 1, -1 } do
					local z = k * 4 * v
					local zu = k * 0.12 + i * 0.4 -- in der Mitte und nah an der Mauer ist es am schönsten
					for _, r in nah do
						zu += math.max(0, math.min(r[2], x + h / 2) - math.max(r[1], x - h / 2)) * math.max(0, math.min(r[4], z + b / 2) - math.max(r[3], z - b / 2))
						if zu >= gut then break end
					end
					if zu < gut then gut, gx, gz = zu, x, z end
				end
			end
			if not weiter() then return nil, 0, 0 end
		end
		if gx then return gx, gz, b end
	end
	return nil, 0, 0
end
-- hoehe: knapp über allem, was flach auf dem Boden liegt (FLACHMAX in server/Weltding.luau)
function W.teamseiten(koerper: { BasePart }, breite: number, tiefe: number, welt: string, stufe: number, hoehe: number, wohin: Instance, weiter: () -> boolean)
	local art = Graffiti.WELTEN[welt]
	for i, s in { -1, 1 } do
		local team = W.TEAM[i]
		local m = W.finde(team.motiv)
		if not m then continue end
		local x, z, b = W.seite(koerper, s, breite, tiefe, m, weiter)
		if not x then continue end
		local p = W.boden(Vector3.new(x, hoehe - 0.025, z), b, b * m.h / m.b, Vector3.new(-s, 0, 0), wohin)
		W.auf(p, Enum.NormalId.Top, team.motiv, team.farben, stufe, { licht = if art then art.licht else 1, hell = if art then art.hell else 1, weit = 190 }, weiter)
		if not weiter() then return end
	end
end

-- ---------- Banner der Lobby ----------
-- Der Server (Lobby.luau, Halle.luau) hängt nur Stoff auf und schreibt dazu, was darauf gehört: Attribut „Wappen“ = Motiv, Farbsatz, Drehung
-- (und „hinten“, wenn die Rückseite des Teils in die Halle zeigt)
local lobby: Instance?, stufe = nil, 0
local lauf = 0
local gemalt: { SurfaceGui } = {}
local horcher: RBXScriptConnection? = nil
local dazu = false -- nach dem Malen kam noch etwas in die Lobby (der Server baut sie in Schritten)
W.fertig = false -- alle Banner bemalt (für die Prüfung)
local function banner(o: Instance)
	local meiner = lauf
	local liste: { BasePart }, vorher = {}, -1
	for _ = 1, 20 do -- die Lobby kommt beim Beitreten stückweise an: warten, bis kein Banner mehr dazukommt
		table.clear(liste)
		for _, t in o:GetChildren() do
			if t:IsA("BasePart") and type(t:GetAttribute("Wappen")) == "string" then table.insert(liste, t) end
		end
		if #liste > 0 and #liste == vorher then break end
		vorher = #liste
		task.wait(0.5)
		if lauf ~= meiner then return end
	end
	local weiter = Leistung.bauzeit(function(): boolean return lauf == meiner and o.Parent ~= nil end).weiter
	for _, t in liste do
		if t:FindFirstChild("Wappen") then continue end -- hängt schon
		if stufe <= 1 and t.Name ~= "Startbild" then continue end -- „Niedrig“: nur das Tier auf der Startplatte, klein gemalt und ohne Nebel – sonst wäre sie leer
		local w = string.split(t:GetAttribute("Wappen") :: string, " ")
		local g = W.auf(t, if w[4] == "hinten" then Enum.NormalId.Back elseif w[4] == "oben" then Enum.NormalId.Top else Enum.NormalId.Front, w[1], w[2] or "rot", stufe, { dreh = tonumber(w[3]) or 0, gross = 0.94, px = if stufe <= 1 then 256 else nil, licht = 0.25, hell = 1.15, weit = 170 }, weiter)
		if lauf ~= meiner then
			if g then g:Destroy() end
			return
		end
		if g then table.insert(gemalt, g) end
	end
	W.fertig = true
end
function W.pruefen()
	local o, s = workspace:FindFirstChild("Lobby"), Leistung.stufe
	if o == lobby and s == stufe then
		if dazu and W.fertig and o then -- Nachzügler
			dazu, W.fertig = false, false
			task.spawn(banner, o)
		end
		return
	end
	if o ~= lobby then
		if horcher then horcher:Disconnect() end
		horcher = if o then o.ChildAdded:Connect(function(t: Instance)
			if t:IsA("BasePart") then dazu = true end
		end) else nil
	end
	lobby, stufe, dazu = o, s, false
	lauf += 1
	W.fertig = false
	for _, g in gemalt do g:Destroy() end
	table.clear(gemalt)
	if o then task.spawn(banner, o) end
end
function W.start()
	local zeit = 0
	RunService.Heartbeat:Connect(function(dt: number)
		zeit += dt
		if zeit > 0.5 then
			zeit = 0
			W.pruefen()
		end
	end)
end

return W
