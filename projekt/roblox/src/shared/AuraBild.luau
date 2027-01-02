--!strict
-- Auren: Leuchteffekte um den ganzen Roboter (Namen, Preise und Farben: Zier.luau, Bauanleitungen: AuraBau.luau). Hier steht der Baukasten.
-- Er kann zweierlei, mit denselben Bauanleitungen:
--   anziehen(): in der Spielwelt – Teilchen, Leuchtbänder, Strahlen, leuchtende Zeichen und Kreise, dazu Licht auf Körper und Boden
--   malen():    im Menü – dort zeigt Roblox keine Teilchen und Strahlen, darum werden dieselben Schichten als Bilder vor und hinter den Roboter gemalt
-- Alles ist Zierde: Kugeln gehen hindurch, nichts stößt an, nichts wirft Schatten. Nur Bilder, die Roblox selbst mitbringt (nichts muss geladen werden).
-- Maße in Studs für einen normalen Roboter, 0 = Sohlen, −Z = vorn; größere Roboter (Koloss) bekommen alles mal „Mass“.
local Zier = require(script.Parent.Zier)
local AuraBau = require(script.Parent.AuraBau)

local A = {}
local C, V, CF, W = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local cos, sin, floor, max, min, clamp, abs, PI, ZWEI = math.cos, math.sin, math.floor, math.max, math.min, math.clamp, math.abs, math.pi, math.pi * 2
local GLATT = Enum.Material.SmoothPlastic
local VIERTEL = W(0, -PI / 2, 0)
local DUNKEL = 0.22 -- schwächer leuchtet keine Zeichnung
local BAU, weich = AuraBau.BAU, AuraBau.weich
type Bauer = AuraBau.Bauer
type Gruppe = AuraBau.Gruppe
type Quelle = AuraBau.Quelle
type Stift = AuraBau.Stift
A.SPRUNG, A.BLASS = 6, 0.35 -- springt der Träger so hoch (Studs) oder höher, ist sein Kreis am Boden so weit ausgeblendet (0 … 1). Ganz verschwindet er nie (Wunsch des Besitzers)
A.FUSS = 2.3 -- so hoch steht die Mitte (PrimaryPart) eines Roboters über seinen Sohlen
-- Höchstens so viele Schichten je Grafikstufe (Niedrig, Mittel, Hoch) und so viele Teilchen, die gleichzeitig in der Luft sind
A.SCHICHTEN = { 6, 40, 150 }
A.TEILCHEN = { 60, 170, 330 }
A.MENGE = { 0.45, 0.7, 1 }
local ORT = "rbxasset://textures/particles/"
local BILD: { [string]: string } = {
	schein = ORT .. "explosion01_implosion_main.dds", -- weicher Lichtfleck
	funke = ORT .. "sparkles_main.dds", -- Stern mit Strahlen
	feuer = ORT .. "fire_main.dds", -- züngelnde Flamme
	rauch = ORT .. "smoke_main.dds", -- weiche Wolke
	welle = ORT .. "explosion01_shockwave_main.dds", -- weicher Ring
	reif = ORT .. "forcefield_vortex_main.dds", -- feiner Kreis mit Lichtpunkten
	glut = ORT .. "explosion01_core_main.dds", -- Feuerball
	quadrat = ORT .. "SquareParticle.png",
}
A.BILD = BILD

local function folge(l: { Color3 }): ColorSequence
	if #l == 1 then return ColorSequence.new(l[1]) end
	local k = {}
	for i, c in l do table.insert(k, ColorSequenceKeypoint.new((i - 1) / (#l - 1), c)) end
	return ColorSequence.new(k)
end
local function werte(l: { number }, mal: number, streu: number?): NumberSequence
	if #l == 1 then return NumberSequence.new(l[1] * mal) end
	local k = {}
	for i, x in l do table.insert(k, NumberSequenceKeypoint.new((i - 1) / (#l - 1), x * mal, abs(x * mal) * min(1, streu or 0))) end
	return NumberSequence.new(k)
end
-- Wert einer Liste an der Stelle u (0 … 1)
local function bei(l: { number }, u: number): number
	if #l == 1 then return l[1] end
	local x = clamp(u, 0, 1) * (#l - 1)
	local i = min(floor(x), #l - 2)
	return l[i + 1] + (l[i + 2] - l[i + 1]) * (x - i)
end
local function farbeBei(l: { Color3 }, u: number): Color3
	if #l == 1 then return l[1] end
	local x = clamp(u, 0, 1) * (#l - 1)
	local i = min(floor(x), #l - 2)
	return l[i + 1]:Lerp(l[i + 2], x - i)
end
A.bei = bei

-- ---------- feste Teile (Krone, Kristalle, Kugeln): in der Welt an Gelenken, im Menü einfach hingestellt ----------
local FORM: { [string]: Enum.PartType } = { q = Enum.PartType.Block, k = Enum.PartType.Ball, z = Enum.PartType.Cylinder, e = Enum.PartType.Block }
local function roh(form: string, g: Vector3, farbe: Color3, mat: Enum.Material?, durch: number?): any
	local p: any = Instance.new("Part")
	p.Shape = FORM[form] or Enum.PartType.Block
	p.Name = "AuraTeil"
	p.Size, p.Color, p.Material, p.Transparency = g, farbe, mat or GLATT, durch or 0
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if form == "e" then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	end
	return p
end
local function feste(w: Bauer, kern0: BasePart, ordner: Instance, still: boolean, s: number, wuchs: () -> number, sohle: (boolean) -> CFrame, amBoden: () -> boolean)
	w.hub = function(): Gruppe
		local gr: Gruppe = { kern = nil, motor = nil, steine = {}, lage = CF(), mal = 1, blass = 0, boden = amBoden() }
		if still then return gr end
		local p = roh("q", V(0.1, 0.1, 0.1), C(255, 255, 255), GLATT, 1)
		p.Name = "AuraTraeger"
		p.CFrame = kern0.CFrame * sohle(gr.boden)
		local mo = Instance.new("Motor6D")
		mo.Name = "AuraZug"
		mo.Part0, mo.Part1 = kern0, p
		mo.Parent = p
		gr.kern, gr.motor = p, mo
		p.Parent = ordner
		return gr
	end
	w.dran = function(gr: Gruppe, form: string, g: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material?, durch: number?): any
		if not (still or gr.kern) then return nil end
		w.anzahl += 1
		local p = roh(form, g * s, farbe, mat, durch)
		p.Anchored = still
		local we: any = nil
		if not still then
			we = Instance.new("Weld")
			we.Part0, we.Part1, we.C0 = gr.kern, p, CF(cf.Position * s) * cf.Rotation
			we.Parent = p
			p.CFrame = gr.kern.CFrame * we.C0
		end
		table.insert(gr.steine, { p = p, cf = cf, g = g, durch = durch or 0, weld = we })
		p.Parent = ordner
		return p
	end
	w.stell = function(gr: Gruppe, cf: CFrame)
		local k = wuchs()
		local ort = sohle(gr.boden) * CF((cf.Position * k + V(0, (1 - k) * 2.6, 0)) * s) * cf.Rotation
		gr.lage = cf
		if gr.motor then
			gr.motor.Transform = ort
		elseif still then
			local welt = kern0.CFrame * ort
			for _, st in gr.steine do st.p.CFrame = welt * CF(st.cf.Position * s * gr.mal) * st.cf.Rotation end
		end
	end
	w.blass = function(gr: Gruppe, k: number)
		k = clamp(k, 0, 1)
		if abs(k - gr.blass) < 0.02 and not (k == 1 and gr.blass ~= 1) then return end
		gr.blass = k
		for _, st in gr.steine do st.p.Transparency = st.durch + (1 - st.durch) * k end
	end
	w.mal = function(gr: Gruppe, k: number)
		k = max(0.02, k)
		if abs(k - gr.mal) < 0.008 then return end
		gr.mal = k
		for _, st in gr.steine do
			st.p.Size = st.g * s * k
			if st.weld then st.weld.C0 = CF(st.cf.Position * s * k) * st.cf.Rotation end
		end
	end
end

-- Gefülltes Dreieck aus zwei rechtwinkligen Hälften: jede ist ein Rechteck, das ein Verlauf schräg abschneidet.
-- lege(i, x, y, breit, hoch, grad, schnitt, mitte, weich) bekommt Mitte, Größe, Drehung und Schnittwinkel in Bildpunkten (y nach unten);
-- mitte und weich = Stelle und halbe Breite des Übergangs im Verlauf (ein Verlauf reicht in Roblox von Kante zu Kante durch die Mitte des Rahmens)
local function schnittfolge(mitte: number, halb: number): NumberSequence
	local N = NumberSequenceKeypoint.new
	return NumberSequence.new({ N(0, 0), N(max(0.001, mitte - halb), 0), N(min(0.999, mitte + halb), 1), N(1, 1) })
end
local UEBER = 0.8 -- so weit überlappen sich die Hälften, sonst schimmert dazwischen ein Haarriss
local function dreieck(ax: number, ay: number, bx: number, by: number, cx: number, cy: number, lege: (number, number, number, number, number, number, number, number, number) -> ())
	-- die längste Seite ist die Grundlinie a → b, c liegt „oben“
	local function quadrat(x0: number, y0: number, x1: number, y1: number): number return (x1 - x0) ^ 2 + (y1 - y0) ^ 2 end
	local ab, bc, ca = quadrat(ax, ay, bx, by), quadrat(bx, by, cx, cy), quadrat(cx, cy, ax, ay)
	if bc >= ab and bc >= ca then
		ax, ay, bx, by, cx, cy = bx, by, cx, cy, ax, ay
	elseif ca >= ab and ca >= bc then
		ax, ay, bx, by, cx, cy = cx, cy, ax, ay, bx, by
	end
	if (cx - ax) * (by - ay) - (cy - ay) * (bx - ax) < 0 then ax, ay, bx, by = bx, by, ax, ay end
	local dx, dy = bx - ax, by - ay
	local lang = max(0.01, math.sqrt(dx * dx + dy * dy))
	local ux, uy = dx / lang, dy / lang
	local fuss = (cx - ax) * ux + (cy - ay) * uy
	local hoch = max(0.01, (cx - ax) * uy - (cy - ay) * ux)
	local grad = math.deg(math.atan2(dy, dx))
	for n = 1, 2 do
		local breit = max(0.01, if n == 1 then fuss else lang - fuss)
		local seite = if n == 1 then 1 else -1
		local schraeg = math.sqrt(breit * breit + hoch * hoch)
		local c, s = hoch / schraeg, breit / schraeg
		local weite = max(0.5, min((breit + UEBER) / c, hoch / s))
		local x, y = (if n == 1 then ax else bx) + cx, (if n == 1 then ay else by) + cy
		lege(n, x / 2 + seite * ux * UEBER / 2, y / 2 + seite * uy * UEBER / 2, breit + UEBER, hoch, grad, math.deg(math.atan2(-breit, -seite * hoch)),
			clamp(0.5 + UEBER / 2 * c / weite, 0.3, 0.7), clamp(0.8 / weite, 0.003, 0.29))
	end
end
A.dreieck = dreieck

-- Geschwungene Linien zeichnet Roblox selbst (Path2D, höchstens 100 Stützpunkte je Linie). Ein Punkt: Ort, Griff davor, Griff danach
local function knoten(p: UDim2, vor: UDim2?, nach: UDim2?): any
	return (Path2DControlPoint :: any).new(p, vor or UDim2.new(), nach or UDim2.new())
end
local function pfad(eltern: Instance, dick: number, farbe: Color3, zu: boolean): any
	local ok, q = pcall(function(): any return Instance.new("Path2D" :: any) end)
	if not ok then return nil end
	q.Thickness, q.Color3, q.Closed = max(1, dick), farbe, zu
	q.Parent = eltern
	return q
end
A.KNOTEN = 100
-- Stützpunkte einer glatten Bahn: { x, y, Griff x, Griff y } – der Griff ist ein Drittel des Wegs zum nächsten Punkt
local function stuetzen(n: number, bahn: (number) -> (number, number), von: number?, bis: number?): { { number } }
	local l = {}
	local a0, a1 = von or 0, bis or ZWEI
	local offen = von ~= nil
	n = clamp(n, 3, A.KNOTEN)
	local schritt = (a1 - a0) / (if offen then n - 1 else n)
	for i = 0, n - 1 do
		local t = a0 + i * schritt
		local x, y = bahn(t)
		local x0, y0 = bahn(t - 0.001)
		local x1, y1 = bahn(t + 0.001)
		l[i + 1] = { x, y, (x1 - x0) * schritt / 0.006, (y1 - y0) * schritt / 0.006 }
	end
	return l
end

-- Große Zeichnungen bestehen aus Hunderten Teilen. Damit beim Auftauchen einer Aura nichts ruckelt, wird nach und nach gemalt:
-- Der Stift hört auf, sobald die Malzeit dieses Bildes um ist, und macht im nächsten Bild weiter.
A.MALZEIT = 0.002 -- Sekunden je Bild
local maltBis = math.huge
local restZeit: number? = nil -- so viel Malzeit bleibt allen Auren zusammen in diesem Bild (nil = niemand zählt mit, dann hat jede ihre eigene)
function A.malzeit(sek: number?) restZeit = sek end

-- Zeichenstift für Leuchtkreise: Koordinaten −1 … 1, y nach oben; px = Bildpunkte von der Mitte zum Rand
local function stiftAuf(flaeche: Instance, px: number, farbe: Color3, blick: number?, grob: boolean?): Stift
	local function neu(klasse: string, x: number, y: number, b: number, h: number, dreh: number): any
		if os.clock() > maltBis and coroutine.isyieldable() then coroutine.yield() end
		local f: any = Instance.new(klasse)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5 + x / 2, 0.5 - y / 2)
		f.Size = UDim2.fromOffset(b, h)
		f.Rotation = dreh
		f.BorderSizePixel = 0
		f.Parent = flaeche
		return f
	end
	local st: Stift = { blick = blick or 1 } :: any
	st.reif = function(r: number, dick: number, f: Color3?, durch: number?, x: number?, y: number?)
		local k = neu("Frame", x or 0, y or 0, r * 2 * px, r * 2 * px, 0)
		k.BackgroundTransparency = 1
		Instance.new("UICorner", k).CornerRadius = UDim.new(1, 0)
		local u = Instance.new("UIStroke", k)
		u.Color, u.Thickness, u.Transparency = f or farbe, max(1, dick * px), durch or 0
	end
	-- Bogen: ein scharfer Ring, der vorn hell ist und im Kreis herum ausläuft (anteil 0 … 1 = so weit reicht er)
	st.bogen = function(r: number, dick: number, f1: Color3, f2: Color3, anteil: number, dreh: number)
		local k = neu("Frame", 0, 0, r * 2 * px, r * 2 * px, 0)
		k.BackgroundTransparency = 1
		Instance.new("UICorner", k).CornerRadius = UDim.new(1, 0)
		local u = Instance.new("UIStroke", k)
		u.Color, u.Thickness = C(255, 255, 255), max(1, dick * px)
		local g: any = Instance.new("UIGradient", u)
		g.Color, g.Rotation = ColorSequence.new(f1, f2), dreh
		anteil = clamp(anteil, 0.05, 0.98)
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(anteil * 0.5, 0.3), NumberSequenceKeypoint.new(anteil, 1), NumberSequenceKeypoint.new(1, 1) })
		pcall(function() g.Type = (Enum :: any).GradientType.Conical end) -- gibt es erst seit 2026; ohne ihn läuft der Ring gerade aus
	end
	st.linie = function(x0: number, y0: number, x1: number, y1: number, dick: number, f: Color3?, durch: number?)
		local dx, dy = x1 - x0, y1 - y0
		local k = neu("Frame", (x0 + x1) / 2, (y0 + y1) / 2, math.sqrt(dx * dx + dy * dy) * px, max(1, dick * px), -math.deg(math.atan2(dy, dx)))
		k.BackgroundColor3, k.BackgroundTransparency = f or farbe, durch or 0
	end
	-- Kapsel: runder Balken, dessen Durchsichtigkeit von oben nach unten läuft (Strahlen, Blätter, Geister); dreh = Grad im Uhrzeigersinn
	st.kapsel = function(x: number, y: number, b: number, h: number, dreh: number, f: Color3?, oben: number, unten: number)
		local k = neu("Frame", x, y, max(1, b * px), max(1, h * px), dreh)
		k.BackgroundColor3 = f or farbe
		Instance.new("UICorner", k).CornerRadius = UDim.new(1, 0)
		if oben ~= 0 or unten ~= 0 then
			local g = Instance.new("UIGradient", k)
			g.Rotation, g.Transparency = 90, NumberSequence.new(oben, unten)
		end
	end
	local function rand(k: any, farbe1: Color3?, dick: number?)
		if not farbe1 then return end
		local u = Instance.new("UIStroke", k)
		u.Color, u.Thickness, u.Transparency = farbe1, max(1, (dick or 0.008) * px), 0.2
	end
	st.punkt = function(x: number, y: number, r: number, f: Color3?, durch: number?, saum: Color3?, dick: number?)
		local k = neu("Frame", x, y, r * 2 * px, r * 2 * px, 0)
		k.BackgroundColor3, k.BackgroundTransparency = f or farbe, durch or 0
		Instance.new("UICorner", k).CornerRadius = UDim.new(1, 0)
		rand(k, saum, dick)
	end
	st.text = function(z: string, x: number, y: number, gr: number, dreh: number?, f: Color3?)
		local k = neu("TextLabel", x, y, gr * px * 1.6, gr * px * 1.6, dreh or 0)
		k.BackgroundTransparency, k.Text, k.TextSize, k.Font, k.TextColor3 = 1, z, floor(gr * px), Enum.Font.GothamBold, f or farbe
	end
	st.schein = function(r: number, f: Color3?, durch: number?, x: number?, y: number?)
		local k = neu("ImageLabel", x or 0, y or 0, r * 2 * px, r * 2 * px, 0)
		k.BackgroundTransparency, k.Image, k.ImageColor3, k.ImageTransparency = 1, BILD.schein, f or farbe, durch or 0.4
	end
	st.dreieck = function(x0: number, y0: number, x1: number, y1: number, x2: number, y2: number, f: Color3?, durch: number?)
		dreieck(x0 * px, -y0 * px, x1 * px, -y1 * px, x2 * px, -y2 * px, function(_, x, y, b, h, grad, schnitt, mitte, halb)
			local k = neu("Frame", x / px, -y / px, b, h, grad)
			k.BackgroundColor3, k.BackgroundTransparency = f or farbe, durch or 0
			local g = Instance.new("UIGradient", k)
			g.Transparency, g.Rotation = schnittfolge(mitte, halb), schnitt
		end)
	end
	st.grob = grob == true
	-- Blütenblatt: ein Quadrat, dessen zwei gegenüberliegende Ecken ganz rund sind – die anderen beiden sind die Spitzen
	st.blatt = function(x0: number, y0: number, x1: number, y1: number, f1: Color3, f2: Color3?, durch: number?, saum: Color3?, halb: boolean?)
		local dx, dy = x1 - x0, y1 - y0
		local seite = math.sqrt((dx * dx + dy * dy) / 2) * px
		local k = neu("Frame", (x0 + x1) / 2, (y0 + y1) / 2, seite, seite, math.deg(math.atan2(-dy, dx)) - 45)
		k.BackgroundColor3, k.BackgroundTransparency = if f2 then C(255, 255, 255) else f1, durch or 0
		local e: any = Instance.new("UICorner", k)
		if not pcall(function()
			e.TopLeftRadius, e.BottomRightRadius, e.TopRightRadius, e.BottomLeftRadius = UDim.new(), UDim.new(), UDim.new(1, 0), UDim.new(1, 0)
		end) then e.CornerRadius = UDim.new(0.5, 0) end -- ältere Fassung von Roblox: nur gleich runde Ecken
		if f2 then
			local g = Instance.new("UIGradient", k)
			if halb then -- eine Hälfte im Licht, eine im Schatten: Die Kante läuft von Spitze zu Spitze
				local weichheit, K = clamp(0.6 / seite, 0.004, 0.1), ColorSequenceKeypoint.new
				g.Color, g.Rotation = ColorSequence.new({ K(0, f1), K(0.5 - weichheit, f1), K(0.5 + weichheit, f2), K(1, f2) }), -45
			else
				g.Color, g.Rotation = ColorSequence.new(f1, f2), 45
			end
		end
		if saum then
			local u = Instance.new("UIStroke", k)
			u.Color, u.Thickness = saum, max(1, 0.006 * px)
		end
	end
	st.kurve = function(n: number, bahn: (number) -> (number, number), dick: number, f: Color3?)
		local q = pfad(neu("Frame", 0, 0, 2 * px, 2 * px, 0), dick * px, f or farbe, true)
		if not q then return end
		q.Parent.BackgroundTransparency = 1
		local l = {}
		for i, p in stuetzen(n, bahn) do l[i] = knoten(UDim2.fromScale(0.5 + p[1] / 2, 0.5 - p[2] / 2), UDim2.fromScale(-p[3] / 2, p[4] / 2), UDim2.fromScale(p[3] / 2, -p[4] / 2)) end
		q:SetControlPoints(l)
	end
	st.weg = function(punkte: { { number } }, dick: number, f: Color3?, zu: boolean?)
		local q = pfad(neu("Frame", 0, 0, 2 * px, 2 * px, 0), dick * px, f or farbe, zu == true)
		if not q then return end
		q.Parent.BackgroundTransparency = 1
		local l = {}
		for i, p in punkte do
			if i > A.KNOTEN then break end
			l[i] = knoten(UDim2.fromScale(0.5 + p[1] / 2, 0.5 - p[2] / 2))
		end
		q:SetControlPoints(l)
	end
	st.segment = function(x: number, y: number, r: number, dick: number, f: Color3?, von: number, bis: number)
		local q = pfad(neu("Frame", 0, 0, 2 * px, 2 * px, 0), dick * px, f or farbe, false)
		if not q then return end
		q.Parent.BackgroundTransparency = 1
		local l = {}
		for i, p in stuetzen(math.ceil(abs(bis - von) / 0.7) + 1, function(t: number): (number, number) return x + cos(t) * r, y + sin(t) * r end, von, bis) do
			l[i] = knoten(UDim2.fromScale(0.5 + p[1] / 2, 0.5 - p[2] / 2), UDim2.fromScale(-p[3] / 2, p[4] / 2), UDim2.fromScale(p[3] / 2, -p[4] / 2))
		end
		q:SetControlPoints(l)
	end
	st.scheibe = function(r: number, f: { Color3 }, d: { number }, x: number?, y: number?, saum: Color3?, quer: number?)
		local k = neu("Frame", x or 0, y or 0, r * 2 * px, r * 2 * px, 0)
		rand(k, saum)
		k.BackgroundColor3 = C(255, 255, 255)
		Instance.new("UICorner", k).CornerRadius = UDim.new(1, 0)
		local g: any = Instance.new("UIGradient", k)
		g.Color, g.Transparency = folge(f), werte(d, 1)
		if quer then g.Rotation = -quer else pcall(function() g.Type = (Enum :: any).GradientType.Radial end) end -- runder Verlauf: gibt es erst seit 2026
	end
	-- Runder Schatten, der über eine Scheibe zieht: Bewegt wird nur der Verlauf, darum bleibt er genau in der Scheibe. schieb(x, y): 0 = deckt alles, ab Abstand 1 ist er weg
	st.schatten = function(r: number, f: Color3): (number, number) -> ()
		local k = neu("Frame", 0, 0, r * 2 * px, r * 2 * px, 0)
		k.BackgroundColor3, k.Visible = f, false
		Instance.new("UICorner", k).CornerRadius = UDim.new(1, 0)
		local g: any = Instance.new("UIGradient", k)
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.04), NumberSequenceKeypoint.new(0.86, 0.06), NumberSequenceKeypoint.new(0.97, 0.7), NumberSequenceKeypoint.new(1, 1) })
		if not pcall(function() g.Type = (Enum :: any).GradientType.Radial end) then return function() end end
		local ax, ay = 9, 9
		return function(x: number, y: number)
			if abs(x - ax) + abs(y - ay) < 0.003 then return end
			ax, ay = x, y
			local da = x * x + y * y < 0.98
			if k.Visible ~= da then k.Visible = da end
			if da then g.Offset = Vector2.new(x, -y) end
		end
	end
	-- Ring, der in der Zeichnung wächst: setz(Radius, durchsichtig 0 … 1)
	st.laufring = function(dick: number, f: Color3): (number, number) -> ()
		local k = neu("Frame", 0, 0, 2, 2, 0)
		k.BackgroundTransparency, k.Visible = 1, false
		Instance.new("UICorner", k).CornerRadius = UDim.new(1, 0)
		local u = Instance.new("UIStroke", k)
		u.Color, u.Thickness = f, max(1, dick * px)
		return function(r: number, durch: number)
			local da = durch < 0.97
			if k.Visible ~= da then k.Visible = da end
			if not da then return end
			k.Size = UDim2.fromOffset(r * 2 * px, r * 2 * px)
			u.Transparency = durch
		end
	end
	-- Weiche Lichtwelle, die sich in einer runden Fläche ausbreitet: setz(Anteil 0 … 1 = so weit ist sie, durchsichtig 0 … 1). Bewegt wird nur die Größe des Verlaufs
	st.lichtwelle = function(r: number, f: Color3, weich0: number?): (number, number) -> ()
		local k = neu("Frame", 0, 0, r * 2 * px, r * 2 * px, 0)
		k.BackgroundColor3, k.Visible = f, false
		Instance.new("UICorner", k).CornerRadius = UDim.new(1, 0)
		local g: any = Instance.new("UIGradient", k)
		local b = clamp(weich0 or 0.4, 0.05, 0.9)
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1 - b, 1), NumberSequenceKeypoint.new(1 - b * 0.3, 0.1), NumberSequenceKeypoint.new(1, 1) })
		if not pcall(function() g.Type = (Enum :: any).GradientType.Radial end) then return function() end end
		return function(u: number, durch: number)
			local da = durch < 0.97 and u > 0.01
			if k.Visible ~= da then k.Visible = da end
			if not da then return end
			g.Scale, k.BackgroundTransparency = u, durch
		end
	end
	return st
end

-- Zeichnung mit Blickrichtung (Drachenkopf): einmal nach rechts, einmal gespiegelt nach links; gezeigt wird die passende
local function blatt(): any
	local f = Instance.new("Frame")
	f.BackgroundTransparency, f.Size = 1, UDim2.fromScale(1, 1)
	return f
end
local function beidseitig(flaeche: Instance, px: number, o: AuraBau.Siegel, grob: boolean, spaeter: (() -> ()) -> ()): { any }
	local l = {}
	for i, blick in { 1, -1 } do
		local f = blatt()
		f.Visible = i == 1
		f.Parent = flaeche
		l[i] = f
		spaeter(function()
			local b = blatt()
			o.malen(stiftAuf(b, px, o.f, blick, grob))
			b.Parent = f
		end)
	end
	return l
end

-- Wohin schaut eine Zeichnung, deren Figur in Richtung d fliegt (d aus Sicht der Kamera)? Schaut sie nach links, und wie weit neigt sie sich (höchstens rund 35 Grad)
local function blickwinkel(d: Vector3): (boolean, number)
	local links = d.X < 0
	local neigung = math.clamp(math.atan2(d.Y, abs(d.X) + 0.4), -0.6, 0.6)
	return links, if links then -neigung else neigung
end

-- Schriftspalte (Matrix-Regen): oben durchsichtig, unten hell
local function spalte(t: any)
	t.RichText = true
	local g = Instance.new("UIGradient", t)
	g.Rotation = 90
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.75, 0.2), NumberSequenceKeypoint.new(1, 0) })
end

-- ---------- in der Spielwelt ----------
-- bild(Zeit, Schritt, so viele Studs ist der Träger geduckt, so hoch sind seine Sohlen über dem Boden); offen() = so viele Zeichnungen sind noch nicht fertig gemalt (bild() malt sie nach und nach)
export type Aura = { umziehen: (Model) -> boolean, heben: (number) -> (), ordner: Folder, bild: (number, number, number?, number?) -> (), licht: { any }, anzahl: number, schichten: number, teilchen: number, sichtbar: (boolean) -> (), offen: () -> number }
function A.anziehen(figur: Model, nr: number, stufe: number): Aura?
	local alt = figur:FindFirstChild("AuraBild")
	if alt then alt:Destroy() end
	local x = Zier.stueck("a", nr)
	local bau = x and BAU[x.n]
	local wurzel = figur.PrimaryPart or figur:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not x or not bau or not wurzel then return nil end
	local kern0: BasePart = wurzel
	local zuletzt = wurzel.CFrame
	stufe = clamp(stufe, 1, 3)
	local ordner = Instance.new("Folder")
	ordner.Name = "AuraBild"
	local mass = figur:GetAttribute("Mass")
	local s: number = if type(mass) == "number" then mass else 1
	local menge = A.MENGE[stufe]
	local schalter: { any }, lichter: { any }, takte: { (number, number) -> () } = {}, {}, {}
	local schichten, teilchen, ein = 0, 0, 0
	local zuSehen = true
	local strahlen: { any }, siegel: { any }, zuMalen: { thread } = {}, {}, {}
	local function spaeter(f: () -> ()) table.insert(zuMalen, coroutine.create(f)) end
	local function malen()
		local darf: number = restZeit or A.MALZEIT
		if darf <= 0 then return end
		local ab = os.clock()
		maltBis = ab + darf
		while zuMalen[1] do
			local gut, warum = coroutine.resume(zuMalen[1])
			if not gut then
				maltBis = math.huge
				table.clear(zuMalen)
				error(warum, 0)
			end
			if coroutine.status(zuMalen[1]) ~= "dead" then break end
			table.remove(zuMalen, 1)
			if os.clock() > maltBis then break end
		end
		maltBis = math.huge
		if restZeit then restZeit = max(0, darf - (os.clock() - ab)) end
	end
	local w: Bauer = { f = x.f, stufe = stufe, still = false, s = s, anzahl = 0, boden = function() end } :: any
	local FUSS, tief = CF(0, -A.FUSS * s, 0), 0
	-- Alles, was am Boden liegt, hat seinen eigenen Fuß: Springt der Roboter, bleibt es unten liegen und wird blasser, je höher er ist
	local GRUND, hoehe, blass, amBoden = FUSS, 0, 0, false
	local amGrund: { any } = {} -- Teilchen und Strahlen dort unten
	local stehen: { any } = {} -- Träger mit festem Platz über den Sohlen
	-- unsichtbarer Träger an den Sohlen: An ihm hängen alle Punkte
	local function traeger(g: Vector3, ort: Vector3): any
		local p = roh("q", g, C(255, 255, 255), GLATT, 1)
		p.Name = "AuraTraeger"
		local we = Instance.new("Weld")
		we.Part0, we.Part1, we.C0 = kern0, p, (if amBoden then GRUND else FUSS) * CF(ort * s)
		we.Parent = p
		p.CFrame = kern0.CFrame * we.C0
		p.Parent = ordner
		table.insert(stehen, { we = we, ort = CF(ort * s), boden = amBoden })
		return p
	end
	-- Wer sich duckt oder rutscht, dessen Mitte sinkt: Die Aura steigt am Körper um dasselbe Stück, sonst lägen ihre Kreise unter dem Boden
	-- hub = so viele Studs sind die Sohlen gerade über dem Boden
	local function ducken(neu: number, hub: number)
		local gleich = abs(neu - tief) < 0.015 and not (neu == 0 and tief ~= 0)
		if gleich and hub == hoehe then return end
		if not gleich then
			tief = neu
			FUSS = CF(0, (neu - A.FUSS) * s, 0)
		end
		hoehe = hub
		GRUND = if hub > 0 then CF(0, -(A.FUSS + hub) * s, 0) else FUSS
		for _, x in stehen do x.we.C0 = (if x.boden then GRUND else FUSS) * x.ort end
	end
	local mitte = traeger(V(0.2, 0.2, 0.2), Vector3.zero)
	amBoden = true
	local unten = traeger(V(0.2, 0.2, 0.2), Vector3.zero)
	unten.Name = "AuraGrund"
	amBoden = false
	w.boden = function(an: boolean) amBoden = an end
	local function anker(ort: Vector3?): any
		local a = Instance.new("Attachment")
		a.Name = "AuraPunkt"
		if ort then a.Position = ort * s end
		a.Parent = if amBoden then unten else mitte
		return a
	end
	-- Darf diese Schicht noch gebaut werden? rang 1 = immer, 2 = ab „Mittel“, 3 = nur „Hoch“
	local function darf(rang: number?): boolean
		if (rang or 2) > stufe or schichten >= A.SCHICHTEN[stufe] then return false end
		schichten += 1
		return true
	end
	local function gewachsen(p: Vector3): Vector3
		return if ein >= 1 then p * s else (p * ein + V(0, (1 - ein) * 2.6, 0)) * s
	end
	feste(w, kern0, ordner, false, s, function(): number return ein end, function(b: boolean): CFrame return if b then GRUND else FUSS end, function(): boolean return amBoden end)

	w.punkt = function(ort: Vector3?): any return { ort = ort or Vector3.zero, at = anker(ort) } end
	w.setz = function(p: any, ort: Vector3)
		p.ort = ort
		p.at.Position = gewachsen(ort)
	end
	w.quelle = function(o: Quelle): any
		if not darf(o.rang) then return nil end
		local e: any = Instance.new("ParticleEmitter")
		e.Name = "AuraFunken"
		e.Texture = BILD[o.b or "schein"]
		e.Color = folge(o.f)
		local l, v = o.l, o.v or { 0, 0 }
		local rate = (o.r or 0) * (if (o.r or 0) > 6 then menge else 1)
		local dauer = (l[1] + (l[2] or l[1])) / 2
		rate = min(rate, max(0, A.TEILCHEN[stufe] - teilchen) / dauer)
		teilchen += rate * dauer
		e.Rate = rate
		e.Lifetime, e.Speed = NumberRange.new(l[1], l[2] or l[1]), NumberRange.new(v[1] * s, (v[2] or v[1]) * s)
		e.Size, e.Transparency = werte(o.g, s, o.gs), werte(o.d or { 0, 1 }, 1)
		e.Acceleration = V(0, (o.auf or 0) * s, 0)
		e.SpreadAngle = Vector2.new(o.streu or 0, o.streu or 0)
		local glut = o.glut or 0.9
		e.LightEmission, e.LightInfluence = glut, if glut >= 0.4 then 0 else 0.6
		e.Brightness, e.Drag, e.ZOffset, e.LockedToPart = o.h or 1, o.bremse or 0, (o.z or 0) * s, o.fest == true
		if o.flach then
			e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
			if not o.v then e.Speed = NumberRange.new(0.01) end
		elseif o.lang then
			e.Orientation = Enum.ParticleOrientation.VelocityParallel
		end
		-- lang: So viel länger als breit fliegt ein Funke (Roblox zählt das andersherum); wende: dreht sich beim Fallen um sich selbst
		if o.lang then e.Squash = werte(o.lang, -1) elseif o.wende then e.Squash = werte(o.wende, 1) end
		if o.dreh then
			local d = o.dreh
			e.Rotation = NumberRange.new(0, 360)
			e.RotSpeed = if type(d) == "table" then NumberRange.new(d[1], d[2]) else NumberRange.new(-(d :: number), d :: number)
		end
		if o.form then
			e.Shape = (Enum.ParticleEmitterShape :: any)[o.form]
			e.ShapeStyle = if o.rand then Enum.ParticleEmitterShapeStyle.Surface else Enum.ParticleEmitterShapeStyle.Volume
			if o.form == "Disc" and o.rand then e.ShapePartial = 1 end
		end
		if o.ein then e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward end
		-- flach auf dem Boden (Lichtfleck, Bodennebel, laufende Ringe): gehört nach unten, auch wenn es kein gezeichneter Kreis ist
		local vorher = amBoden
		if o.flach and not o.an and (not o.ort or o.ort.Y < 0.6) then amBoden = true end
		if amBoden then table.insert(amGrund, e) end
		if o.an then
			e.Parent = o.an.at
		elseif o.mass then
			e.Parent = traeger(o.mass * s, o.ort or Vector3.zero)
		else
			e.Parent = anker(o.ort)
		end
		amBoden = vorher
		table.insert(schalter, e)
		return { e = e, h = o.h or 1, rate = rate }
	end
	w.stoss = function(q: any, n: number)
		if q and zuSehen then q.e:Emit(max(1, floor(n * menge + 0.5))) end
	end
	w.menge = function(q: any, k: number) -- mehr oder weniger Teilchen als üblich (0 = keine)
		if q then q.e.Rate = q.rate * k end
	end
	-- Leuchtband: zieht hinter einem Punkt her, der sich auf bahn(t) bewegt. bahn gibt den Ort zurück, dazu wenn nötig die Nummer der Runde
	-- (wechselt sie, fängt das Band neu an, statt quer durchs Bild zu springen) und die Helligkeit 0 … 1
	w.band = function(o: AuraBau.Band, bahn: (number) -> (Vector3, ...any))
		if not darf(o.rang) then return end
		local a0, a1 = anker(), anker()
		local halb = V(0, o.breit / 2, 0)
		local function spur(f: { Color3 }, breit: { number }, durch: { number }, hell: number): any
			local tr: any = Instance.new("Trail")
			tr.Name = "AuraSchweif"
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.Color, tr.Transparency, tr.WidthScale = folge(f), werte(durch, 1), werte(breit, 1)
			tr.Lifetime, tr.MinLength, tr.MaxLength, tr.FaceCamera = o.leben, 0.04, 9 * s, true
			tr.LightEmission, tr.LightInfluence, tr.Brightness = o.glut or 0.85, 0, hell
			tr.Parent = mitte
			table.insert(schalter, tr)
			if amBoden then table.insert(amGrund, tr) end
			return tr
		end
		local h = o.h or 1.2
		local tr = spur(o.f, o.w or { 1, 0.75, 0 }, o.d or { 0.1, 0.35, 1 }, h)
		if o.b then
			tr.Texture = BILD[o.b]
			tr.TextureMode = Enum.TextureMode.Stretch
		end
		local kern = if o.kern and stufe >= 3 then spur({ o.kern }, { 0.34, 0.22, 0 }, { 0, 0.2, 1 }, h * 1.5) else nil
		local kopf = if o.kopf then w.quelle({ b = "schein", f = { o.f[1] }, r = 5.9, l = { 0.3, 0.4 }, g = { o.kopf, o.kopf * 0.9 }, d = { 0.3, 0.3, 1 }, h = h * 0.7, fest = true, an = { ort = Vector3.zero, at = a0 } :: any, rang = o.rang }) else nil
		if kopf then kopf.e.Rate = 9 end
		local runde: number?, stark = nil, 1
		table.insert(takte, function(t)
			local p, n, k = bahn(t)
			if n and runde and n ~= runde then
				tr:Clear()
				if kern then kern:Clear() end
			end
			runde = n
			a0.Position, a1.Position = gewachsen(p + halb), gewachsen(p - halb)
			if k and abs(k - stark) > 0.03 then
				stark = k
				tr.Brightness = h * k
				if kern then kern.Brightness = h * 1.5 * k end
				if kopf then kopf.e.Brightness = h * 0.7 * k end
			end
		end)
	end
	-- Strahl zwischen zwei Punkten; b = "" heißt glatte Kante (Kern eines Blitzes), sonst weich
	w.strahl = function(o: AuraBau.Strahl): any
		if not darf(o.rang) then return nil end
		local a0, a1 = anker(o.von), anker(o.nach)
		local b: any = Instance.new("Beam")
		b.Name = "AuraStrahl"
		b.Attachment0, b.Attachment1 = a0, a1
		if o.b ~= "" then
			b.Texture = BILD[o.b or "schein"]
			b.TextureMode = if o.lang then Enum.TextureMode.Static else Enum.TextureMode.Stretch
			b.TextureLength, b.TextureSpeed = (o.lang or 1) * (if o.lang then s else 1), o.lauf or 0
		end
		b.Width0, b.Width1 = o.breit[1] * s, (o.breit[2] or o.breit[1]) * s
		b.Color, b.Transparency = folge(o.f), werte(o.d or { 0 }, 1)
		b.LightEmission, b.LightInfluence, b.Brightness = o.glut or 0.9, 0, o.h or 1
		b.FaceCamera, b.Segments, b.ZOffset = true, o.teile or 1, (o.z or 0) * s
		b.CurveSize0, b.CurveSize1 = 0, 0
		b.Parent = mitte
		if amBoden then table.insert(amGrund, b) end
		local l = { a0 = a0, a1 = a1, b = b, h = o.h or 1, k = 1, an = true }
		table.insert(strahlen, l)
		return l
	end
	-- r0/r1 = Richtung (und Schwung) der Kurve am Anfang und am Ende
	w.zieh = function(l: any, von: Vector3, nach: Vector3, r0: Vector3?, r1: Vector3?)
		if not l then return end
		if r0 and r1 then
			l.a0.CFrame = CFrame.lookAlong(gewachsen(von), r0) * W(0, PI / 2, 0)
			l.a1.CFrame = CFrame.lookAlong(gewachsen(nach), r1) * W(0, PI / 2, 0)
			l.b.CurveSize0, l.b.CurveSize1 = r0.Magnitude * s, r1.Magnitude * s
		else
			l.a0.Position, l.a1.Position = gewachsen(von), gewachsen(nach)
		end
	end
	w.stark = function(l: any, k: number) -- Helligkeit eines Strahls oder einer Quelle (0 = aus)
		if not l or abs(k - (l.k or 1)) < 0.02 then return end
		l.k = k
		local o = l.b or l.e
		if l.b then
			local an = k > 0.02
			if an ~= l.an then
				l.an = an
				o.Enabled = zuSehen and an
			end
		end
		o.Brightness = l.h * k
	end
	-- leuchtendes Zeichen, das immer zum Betrachter schaut
	w.zeichen = function(o: AuraBau.Zeichen): any
		if not darf(o.rang) then return nil end
		local a = anker(o.ort)
		local g: any = Instance.new("BillboardGui")
		g.AutoLocalize = false
		g.Name = "AuraZeichen"
		g.Adornee, g.LightInfluence, g.Brightness, g.MaxDistance = a, 0, o.h or 2, 90
		local hoch = o.hoch or o.g
		g.Size = UDim2.fromScale(o.g * s, hoch * s)
		if o.tief then g.StudsOffset = V(0, 0, o.tief * s) end -- größer 0 = näher beim Betrachter, kleiner 0 = hinter dem Roboter
		local t: any = Instance.new("TextLabel")
		t.BackgroundTransparency, t.Size, t.Text, t.TextScaled, t.Font, t.TextColor3 = 1, UDim2.fromScale(1, 1), o.z, true, o.schrift or Enum.Font.GothamBold, o.f
		if o.verlauf then spalte(t) end
		t.Parent = g
		g.Parent = mitte
		table.insert(schalter, g)
		return { at = a, g = g, t = t, gr = o.g, hoch = hoch, mal = 1, durch = 0 }
	end
	w.zeig = function(m: any, ort: Vector3, durch: number?, dreh: number?, mal: number?, text: string?)
		if not m then return end
		m.at.Position = gewachsen(ort)
		local d = durch or 0
		if abs(d - m.durch) > 0.02 or d == 1 and m.durch ~= 1 then
			m.durch = d
			m.t.TextTransparency = d
		end
		if dreh then m.t.Rotation = dreh end
		if mal and abs(mal - m.mal) > 0.02 then
			m.mal = mal
			m.g.Size = UDim2.fromScale(m.gr * mal * s, m.hoch * mal * s)
		end
		if text and m.t.Text ~= text then m.t.Text = text end
	end
	-- gezeichneter Leuchtkreis (Zauberkreis, Heiligenschein): eine Fläche, die man frei legen und drehen kann
	w.siegel = function(o: AuraBau.Siegel): any
		if not darf(o.rang) then return nil end
		local p = roh("q", V(o.breit, 0.05, o.breit) * s, C(255, 255, 255), GLATT, 1)
		p.Name = "AuraTraeger"
		local we = Instance.new("Weld")
		we.Part0, we.Part1, we.C0 = kern0, p, if amBoden then GRUND else FUSS
		we.Parent = p
		p.Parent = ordner
		local flaechen, seiten = {}, nil :: { any }?
		for _, seite in if o.beide then { Enum.NormalId.Top, Enum.NormalId.Bottom } else { Enum.NormalId.Top } do
			local g: any = Instance.new("SurfaceGui")
			g.AutoLocalize = false
			g.Name = "AuraKreis"
			local fein = o.fein or 50 -- Bildpunkte je Stud
			g.Face, g.SizingMode, g.PixelsPerStud = seite, Enum.SurfaceGuiSizingMode.PixelsPerStud, fein / s
			g.LightInfluence, g.Brightness, g.MaxDistance = 0, o.h or 2, 90
			if o.spiegel then
				seiten = beidseitig(g, o.breit * fein / 2, o, stufe < 2, spaeter)
			else
				spaeter(function()
					local b = blatt()
					o.malen(stiftAuf(b, o.breit * fein / 2, o.f, nil, stufe < 2))
					b.Parent = g
				end)
			end
			g.Parent = p
			table.insert(flaechen, g)
		end
		local k = { we = we, flaechen = flaechen, h = o.h or 2, k = 1, tief = o.schaut, seiten = seiten, gerade = o.gerade, boden = amBoden }
		table.insert(siegel, k)
		return k
	end
	w.leg = function(k: any, cf: CFrame, vor: Vector3?)
		if not k then return end
		local ort = (if k.boden then GRUND else FUSS) * CF(gewachsen(cf.Position))
		local cam = workspace.CurrentCamera
		if k.tief and cam then
			-- schaut immer zum Betrachter und steht dabei ein Stück hinter dem Roboter
			local welt = (kern0.CFrame * ort).Position
			local auge = cam.CFrame.Position
			if (auge - welt).Magnitude < 0.5 then return end
			local rueck = welt - (auge - welt).Unit * k.tief * s
			local dreh = cf.Rotation
			if vor and k.seiten then
				local links, grad = blickwinkel(cam.CFrame:VectorToObjectSpace(kern0.CFrame:VectorToWorldSpace(vor)))
				dreh = W(0, grad, 0)
				k.seiten[1].Visible, k.seiten[2].Visible = not links, links
			end
			k.we.C0 = kern0.CFrame:ToObjectSpace(CFrame.lookAt(rueck, auge) * W(-PI / 2, 0, 0) * W(0, PI / 2, 0)) * dreh -- die Viertel-Drehung stellt die Zeichnung aufrecht
		else
			k.we.C0 = if k.gerade then ort * cf.Rotation * VIERTEL else ort * cf.Rotation
		end
	end
	w.hell = function(k: any, x0: number)
		if not k or abs(x0 - k.k) < 0.03 then return end
		k.k = x0
		for _, g in k.flaechen do
			g.Brightness = k.h * x0
			g.Enabled = zuSehen and x0 > DUNKEL -- noch dunkler stünden schwarze Linien da, wo kein Licht mehr sein soll
		end
	end
	-- Roblox zeichnet durchsichtige Flächen nach der Entfernung ihrer Mitte. Am Boden gehört aber alles unter die übrige Aura, und zwar in fester Folge: n = Lage von unten
	w.stapel = function(k: any, n: number)
		if not k then return end
		for _, g in k.flaechen do g.ZOffset = (n - 6) * s end
	end
	w.licht = function(farbe: Color3, weit: number, stark: number, ort: Vector3?): any
		if stufe < 3 then return nil end
		local l: any = Instance.new("PointLight")
		l.Name = "AuraLicht"
		l.Color, l.Range, l.Brightness, l.Shadows, l.Enabled = farbe, weit * s, stark, false, false
		l.Parent = anker(ort or V(0, 2.8, 0))
		table.insert(lichter, l)
		return { l = l, h = stark }
	end
	w.leuchte = function(l: any, k: number, ort: Vector3?)
		if not l then return end
		l.l.Brightness = l.h * k
		local p = l.l.Parent :: any -- fehlt, wenn der Roboter eben verschwunden ist
		if ort and p then p.Position = ort * s end
	end
	w.faerbe = function(h: any, farbe: Color3)
		if h then h.OutlineColor = farbe end
	end
	-- leuchtender Rand um den Roboter
	w.umriss = function(farbe: Color3, durch: number): any
		if stufe < 3 then return nil end
		local h: any = Instance.new("Highlight")
		h.Name = "AuraRand"
		h.Adornee, h.FillTransparency, h.OutlineColor, h.OutlineTransparency, h.DepthMode = figur, 1, farbe, durch, Enum.HighlightDepthMode.Occluded
		h.Parent = ordner
		table.insert(schalter, h)
		return h
	end
	w.immer = function(f: (number, number) -> ()) table.insert(takte, f) end
	bau(w)
	amBoden = false
	-- Ausblenden der Kreise: Durchsichtig werden die einzelnen Striche. Nur dunkler gestellt bliebe ein schwarzes Bild auf dem Boden liegen.
	-- In Stufen: Ein Sprung schreibt so höchstens zehnmal an die Striche statt in jedem Bild
	local gezeigt = 0
	local striche: { { o: any, p: string, d: number } }? = nil
	local function verblassen(hub: number, dt: number)
		local soll = if hub <= 0 then 0 elseif hub < A.SPRUNG then A.BLASS * hub / A.SPRUNG else A.BLASS
		blass += clamp(soll - blass, -dt, dt * 4) -- beim Landen kommt es weich zurück
		local k = floor(blass * 12 + 0.5) / 12
		if k == gezeigt then return end
		gezeigt = k
		for _, x in amGrund do x.LocalTransparencyModifier = k end
		if zuMalen[1] then return end -- noch nicht fertig gezeichnet
		if not striche then
			local l: { { o: any, p: string, d: number } } = {}
			for _, x in siegel do
				if not x.boden then continue end
				for _, g in x.flaechen do
					for _, o in g:GetDescendants() do
						local p = if o:IsA("UIStroke") then "Transparency" elseif o:IsA("TextLabel") then "TextTransparency" elseif o:IsA("ImageLabel") then "ImageTransparency" elseif o:IsA("Frame") then "BackgroundTransparency" else nil
						if p and (o :: any)[p] < 1 then table.insert(l, { o = o, p = p, d = (o :: any)[p] }) end
					end
				end
			end
			striche = l
		end
		for _, x in striche :: any do x.o[x.p] = 1 - (1 - x.d) * (1 - k) end
	end

	local seit: number? = nil
	local function bild(t: number, dt: number)
		seit = seit or t
		ein = weich((t - (seit :: number)) / 0.6) -- beim Anlegen wächst die Aura aus der Mitte heraus
		for _, f in takte do f(t, dt) end
	end
	bild(nr * 1.37, 0)
	seit = nil
	ordner.Parent = figur
	-- Umzug auf eine neue Figur gleicher Größe: Jede Wiederkehr baute sonst bis zu 1.200 Instanzen neu. Alles hängt an der Wurzel der alten Figur: mitnehmen und dort neu anhängen
	local function umziehen(neu: Model): boolean
		local w2 = neu.PrimaryPart or neu:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not w2 then return false end
		local vorige = neu:FindFirstChild("AuraBild")
		if vorige and vorige ~= ordner then vorige:Destroy() end
		local weg = w2.CFrame * zuletzt:Inverse()
		for _, p in ordner:GetChildren() do
			if p:IsA("BasePart") then
				p.CFrame = weg * p.CFrame
				for _, j in p:GetChildren() do
					if (j:IsA("Weld") or j:IsA("Motor6D")) and (j.Part0 == kern0 or j.Part0 == nil) then j.Part0 = w2 end
				end
			elseif p:IsA("Highlight") then
				p.Adornee = neu
			end
		end
		kern0, zuletzt = w2, w2.CFrame
		seit = nil -- wächst wie beim ersten Mal aus der Mitte heraus
		for _, e in schalter do
			if e:IsA("Trail") or e:IsA("ParticleEmitter") then e:Clear() end -- kein Band quer durch die Karte
		end
		ordner.Parent = neu
		return true
	end
	return { umziehen = umziehen, ordner = ordner, licht = lichter, anzahl = w.anzahl, schichten = schichten, teilchen = teilchen,
		bild = function(t: number, dt: number, geduckt: number?, hub: number?)
			zuletzt = kern0.CFrame
			ducken(geduckt or 0, hub or 0)
			bild(t, dt)
			verblassen(hub or 0, dt)
			if zuMalen[1] then malen() end
		end,
		heben = function(hub: number) ducken(tief, hub) end, -- nur die Lage der Kreise am Boden
		offen = function(): number return #zuMalen end,
		sichtbar = function(an: boolean)
			zuSehen = an
			for _, e in schalter do e.Enabled = an end
			-- was gerade dunkel sein soll, bleibt auch beim Einschalten aus
			for _, l in strahlen do l.b.Enabled = an and l.an end
			for _, k in siegel do for _, g in k.flaechen do g.Enabled = an and k.k > DUNKEL end end
			for _, p in ordner:GetChildren() do if p.Name == "AuraTeil" then (p :: any).LocalTransparencyModifier = if an then 0 else 1 end end
		end }
end

-- ---------- im Menü: dieselben Schichten als Bilder ----------
-- hinten und vorn = Flächen hinter und vor dem Bild des Roboters; menge 1 = große Vorschau, 0.5 = Kachel (weniger, dafür viele auf einmal)
export type Gemaelde = { bild: (number, number, CFrame, Vector2) -> (), weg: () -> (), bilder: number }
A.BILDER = { gross = 270, klein = 120 } -- höchstens so viele kleine Bilder je Aura
-- Mehr als die Grenze gibt es nie. Will eine Aura mehr, wird vorher geteilt, sonst nähmen die ersten Schichten alles und die letzten gingen leer aus:
--   kern = Hauptfigur (rang 1: Flügel, Drachenleib), quellen = Teilchen, rest = übrige Bänder und Strahlen (davon zart = rang 3, bekommt zuletzt), boden = Kreis am Boden (im Bild nur ein flacher Streifen)
type Lage = { n: number, striche: { number }? } -- eine Schicht: so viele Bilder will sie; striche = Zeichnung, die man ausdünnen kann (Bilder je Strich)
type Wunsch = { bau: any, lagen: { [string]: { Lage } }, boden: number, kern: number, rest: number, zart: number, quellen: { { soll: number, wert: number, mindest: number } }, kreise: { { number } } }
type Anteil = { knapp: boolean, boden: number, kern: number, rest: number, zart: number, quellen: { number }, lagen: { [string]: { number } } }
local BODEN = 0.45 -- mehr bekommt der Kreis am Boden nie
local TEILT = { { "rest", 6 }, { "quellen", 2.5 }, { "boden", 1 } } :: { any } -- so teilen sie, was die Hauptfigur übrig lässt; wer weniger braucht, gibt ab
local wuensche: { [string]: Wunsch } = {} -- gezählt wird je Aura und Größe nur einmal
-- Wie sehr fällt eine Teilchenquelle auf? Viele, große, deckende Teilchen und das Wichtige (rang 1) zuerst
local function auffaellig(o: Quelle, platz: number): number
	local s = 0
	for i = 1, 3 do s += min(2.5, bei(o.g, i / 4)) * (1 - bei(o.d or { 0, 1 }, i / 4)) / 3 end
	return platz * (0.1 + s) * (if o.rang == 1 then 1.5 elseif o.rang == 3 then 0.5 else 1) * (if o.flach then 0.5 else 1)
end
-- Was die Schichten eines Topfes bekommen, wenn es nicht für alle reicht: Bänder und Strahlen der Reihe nach, jedes ganz oder gar nicht (was zusammengehört, muss im Bauplan also beieinander stehen);
-- Zeichnungen (Ringe, Räder) geben zuerst ab, sie lassen sich ausdünnen
local function verteilen(lagen: { Lage }, platz: number): { number }
	local ganz, duenn, l = 0, 0, {}
	for i, x in lagen do
		l[i] = x.n
		if x.striche then duenn += x.n else ganz += x.n end
	end
	if ganz + duenn <= platz then return l end
	local fuerGanz = min(ganz, max(platz - duenn, floor(platz * 0.6)))
	local hat = 0
	for i, x in lagen do
		if x.striche then continue end
		if hat + x.n > fuerGanz then l[i] = 0 else hat += x.n end
	end
	local uebrig = platz - hat
	for i, x in lagen do
		if x.striche then l[i] = min(x.n, floor(x.n * uebrig / duenn)) end
	end
	return l
end
local function aufteilen(wu: Wunsch, grenze: number): Anteil
	local will: { [string]: number } = { rest = wu.rest + wu.zart, quellen = 0, boden = min(wu.boden, floor(grenze * BODEN)) }
	for _, q in wu.quellen do will.quellen += q.soll end
	local a: Anteil = { knapp = false, boden = floor(grenze * BODEN), kern = grenze, rest = grenze, zart = grenze, quellen = {}, lagen = {} }
	for i, q in wu.quellen do a.quellen[i] = q.soll end
	if will.rest + will.quellen + will.boden + wu.kern <= grenze then
		for topf, l in wu.lagen do a.lagen[topf] = verteilen(l, grenze) end
		return a
	end
	a.knapp = true
	-- Jede Teilchenquelle bekommt wenigstens zwei Bilder, eine wichtige vier (sonst flackert der Schein); den Rest teilen sich alle nach Gewicht, wer satt ist, scheidet aus
	local mindest = 0
	for _, q in wu.quellen do mindest += q.mindest end
	local frei = max(grenze - wu.kern, floor(grenze * 0.15), mindest)
	local hat: { [string]: number } = { quellen = mindest }
	local uebrig = frei
	local offen = table.clone(TEILT)
	while #offen > 0 do
		local summe = 0
		for _, x in offen do summe += x[2] end
		local satt = nil
		for i, x in offen do
			if will[x[1]] <= uebrig * x[2] / summe then satt = i end
		end
		if not satt then
			local platz = uebrig
			for _, x in offen do hat[x[1]] = max(hat[x[1]] or 0, floor(platz * x[2] / summe)) end
			break
		end
		local art = table.remove(offen, satt)[1]
		hat[art] = will[art]
		uebrig -= will[art]
	end
	a.quellen, a.boden = table.create(#wu.quellen, 0), hat.boden
	a.rest = min(hat.rest, frei - hat.quellen)
	a.boden = max(0, min(hat.boden, frei - hat.quellen - a.rest))
	a.kern = min(wu.kern, grenze - hat.quellen - a.rest - a.boden)
	a.boden += grenze - hat.quellen - a.rest - a.boden - a.kern -- was beim Runden übrig bleibt
	a.rest, a.zart = min(a.rest, wu.rest), max(0, a.rest - wu.rest)
	a.lagen = { rest = verteilen(wu.lagen.rest, a.rest), zart = verteilen(wu.lagen.zart, a.zart) }
	-- Teilchenquellen untereinander: erst das Mindeste für jede, dann eins nach dem anderen an die, der gemessen an ihrer Wirkung am meisten fehlt (wie Sitze im Parlament)
	for _ = 1, hat.quellen do
		local wer, meist = 0, -1
		for i, q in wu.quellen do
			local da = a.quellen[i]
			if da >= q.soll then continue end
			local fehlt = q.wert / (da + 1) + (if da < q.mindest then 1e6 / (da + 1) else 0)
			if fehlt > meist then wer, meist = i, fehlt end
		end
		if wer == 0 then break end
		a.quellen[wer] += 1
	end
	return a
end
local HALB = math.tan(math.rad(13)) -- die Kamera im Menü hat 26 Grad
-- Legt sich um jeden Strich eines Stifts; ein Strich, der aus anderen besteht, zählt als einer
local function umhuellen(st: Stift, um: (() -> ()) -> ())
	local innen = false
	for name, x in table.clone(st :: any) :: { [string]: any } do
		if type(x) ~= "function" or name == "schatten" or name == "laufring" or name == "lichtwelle" then continue end
		local zeichne = x :: (...any) -> ();
		(st :: any)[name] = function(...: any)
			if innen then
				zeichne(...)
				return
			end
			local was = table.pack(...)
			innen = true
			um(function() zeichne(table.unpack(was, 1, was.n)) end)
			innen = false
		end
	end
end
function A.malen(figur: Model, hinten: any, vorn: any, nr: number, menge: number): Gemaelde?
	local x = Zier.stueck("a", nr)
	local bau = x and BAU[x.n]
	local wurzel = figur.PrimaryPart or figur:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not x or not bau or not wurzel then return nil end
	local grenze = floor(A.BILDER.klein + (A.BILDER.gross - A.BILDER.klein) * clamp(menge * 2 - 1, 0, 1))
	local ordner = Instance.new("Folder")
	ordner.Name = "AuraBild"
	local w: Bauer = { f = x.f, stufe = 3, still = true, s = 1, anzahl = 0 } :: any
	-- jedes Bild: erst rechnen (takte), dann Teilchen entstehen lassen (geburten), dann alles an seinen Platz setzen (maler)
	local takte: { (number, number) -> () }, geburten: { (number, number) -> () }, maler: { (number, number) -> () } = {}, {}, {}
	local alle: { any } = {}
	-- Blick der Kamera: Punkt im Raum → Ort im Bild, Bildpunkte je Stud, Tiefe (größer 0 = vor dem Roboter)
	local kam, breite, hoehe, fern, brenn = CF(), 1, 1, 14, 1
	local function wo(p: Vector3): (number, number, number, number)
		local o = kam:PointToObjectSpace(p)
		local z = max(0.5, -o.Z)
		local k = brenn / z
		return breite / 2 + o.X * k, hoehe / 2 - o.Y * k, k, fern - z
	end
	local function fein(rang: number?): boolean return menge < 0.6 and (rang or 2) >= 3 end -- Kacheln lassen Feinheiten weg, so reicht der Platz für das Wichtige
	-- Erst zählen, dann malen: Beim Zählen schreibt neu() nur auf, wer wie viele Bilder möchte, und gibt allen dieselbe Attrappe
	local zaehlt: Wunsch? = nil
	local attrappe: any = nil
	local anteil: Anteil = nil :: any
	local topf, amBoden, quelleNr = "rest", false, 0
	local kreisNr = 0 -- die wievielte Zeichnung am Boden
	local wunsch: Wunsch = nil :: any
	local lage: Lage? = nil -- die Schicht, die gerade dran ist, wenn sie weder Hauptfigur noch Boden ist
	local lagenNr, frei = { rest = 0, zart = 0 } :: { [string]: number }, 0
	local function schicht(rang: number?)
		topf, lage = if amBoden then "boden" elseif rang == 1 then "kern" elseif (rang or 2) >= 3 then "zart" else "rest", nil
		if not lagenNr[topf] then return end
		lagenNr[topf] += 1
		if zaehlt then table.insert(zaehlt.lagen[topf], { n = 0 }) end
		lage = (zaehlt or wunsch).lagen[topf][lagenNr[topf]]
		frei = if zaehlt then 0 else anteil.lagen[topf][lagenNr[topf]] or 0
	end
	local function neu(klasse: string, eig: { [string]: any }): any
		if zaehlt then
			(zaehlt :: any)[topf] += 1
			if lage then lage.n += 1 end
			return attrappe
		end
		local da = if lage then frei else (anteil :: any)[topf]
		if #alle >= grenze or da < 1 then return nil end
		if lage then frei -= 1 elseif topf ~= "teilchen" then (anteil :: any)[topf] = da - 1 end
		local i: any = Instance.new(klasse)
		i.BackgroundTransparency, i.BorderSizePixel, i.AnchorPoint, i.Visible = 1, 0, Vector2.new(0.5, 0.5), false
		for k, v in eig do i[k] = v end
		i.Parent = hinten
		table.insert(alle, i)
		return i
	end
	local function setze(i: any, px: number, py: number, b: number, h: number, dreh: number, durch: number, davor: boolean)
		if durch >= 0.985 or b < 0.5 then
			if i.Visible then i.Visible = false end
			return
		end
		local soll = if davor then vorn else hinten
		if i.Parent ~= soll then i.Parent = soll end
		i.Position, i.Size, i.Rotation, i.Visible = UDim2.fromOffset(px, py), UDim2.fromOffset(b, h), dreh, true
	end
	feste(w, wurzel, ordner, true, 1, function() return 1 end, function(_: boolean): CFrame return CF(0, -A.FUSS, 0) end, function(): boolean return false end)
	w.boden = function(an: boolean) amBoden = an end
	local flachheit = 0.2 -- so stark sieht man auf liegende Kreise herab
	local jetzt = 0

	w.punkt = function(ort: Vector3?): any return { ort = ort or Vector3.zero } end
	w.setz = function(p: any, ort: Vector3) p.ort = ort end
	w.quelle = function(o: Quelle): any
		if fein(o.rang) then return nil end
		local l, v = o.l, o.v or { 0, 0 }
		local dahinter = (o.z or 0) < -0.5 and (o.b or "schein") == "schein" -- Licht hinter dem Körper: Im Menü strahlt nichts über, deshalb kräftiger
		local dauer = (l[1] + (l[2] or l[1])) / 2
		local rate = (o.r or 0) * (if (o.r or 0) > 6 then menge * 0.55 else 1)
		local platz = clamp(math.ceil(rate * dauer), if (o.r or 0) > 0 then 1 else 4, if menge >= 1 then 24 else 9)
		quelleNr += 1
		if zaehlt then
			table.insert(zaehlt.quellen, { soll = platz, wert = auffaellig(o, platz), mindest = min(platz, if o.rang == 1 then 4 else 2) })
			return nil
		end
		platz = min(platz, anteil.quellen[quelleNr] or platz)
		topf, lage = "teilchen", nil
		local flocken: { any } = {}
		local bild = BILD[if o.b == "welle" then "reif" else o.b or "schein"] -- der weiche Ring hätte als Bild einen grauen, eckigen Grund
		for _ = 1, platz do
			local i = neu("ImageLabel", { Image = bild })
			if i then table.insert(flocken, { i = i, u = 2, geb = 0, leb = 1, p = Vector3.zero, v = Vector3.zero, d = 0, dr = 0 }) end
		end
		local q = { h = o.h or 1, k = 1, offen = 0, rate = rate, voll = rate, flocken = flocken }
		local function geboren(t: number, alter: number)
			for _, fl in flocken do
				if t - fl.geb >= fl.leb then
					local m, ort = o.mass or Vector3.zero, if o.an then o.an.ort else o.ort or Vector3.zero
					local a, r = math.random() * ZWEI, if o.rand then 1 else math.sqrt(math.random())
					local start, ri = Vector3.zero, V(0, 1, 0)
					if o.form == "Sphere" then
						local y = math.random() * 2 - 1
						local f = math.sqrt(1 - y * y)
						ri = V(cos(a) * f, y, sin(a) * f)
						start = ri * (m / 2) * r
						if o.ein then ri = -ri end
					elseif o.form == "Box" or not o.form then
						start = V((math.random() - 0.5) * m.X, (math.random() - 0.5) * m.Y, (math.random() - 0.5) * m.Z)
					else
						start = V(cos(a) * r * m.X / 2, (math.random() - 0.5) * m.Y, sin(a) * r * m.Z / 2)
						if o.form == "Cylinder" and o.rand then ri = V(cos(a), 0, sin(a)) end
					end
					local st = math.rad(o.streu or 0)
					if st > 0 then ri = (W((math.random() * 2 - 1) * st, 0, (math.random() * 2 - 1) * st) * ri).Unit end
					fl.geb, fl.leb = t - alter, l[1] + math.random() * ((l[2] or l[1]) - l[1])
					fl.p, fl.v = ort + start, ri * (v[1] + math.random() * ((v[2] or v[1]) - v[1]))
					fl.gs = 1 + (math.random() * 2 - 1) * (o.gs or 0)
					local dreh: any = o.dreh
					fl.d = if dreh then math.random() * 360 else 0
					fl.dr = if type(dreh) == "table" then dreh[1] + math.random() * (dreh[2] - dreh[1]) elseif dreh then (math.random() * 2 - 1) * dreh else 0
					return
				end
			end
		end
		q.geboren = geboren :: any
		table.insert(geburten, function(t, dt)
			q.offen += q.rate * dt
			while q.offen >= 1 do
				q.offen -= 1
				geboren(t, math.random() * min(dt, 0.1))
			end
		end)
		table.insert(maler, function(t)
			for _, fl in flocken do
				local alter = t - fl.geb
				local u = alter / fl.leb
				if u < 0 or u >= 1 then
					if fl.i.Visible then fl.i.Visible = false end
					continue
				end
				local br = o.bremse or 0
				local weg = if br > 0 then (1 - 2 ^ (-br * alter)) / (br * 0.693) else alter
				local p = fl.p + fl.v * weg + V(0, (o.auf or 0) * alter * alter / 2, 0)
				if o.fest and o.an then p = o.an.ort end
				local px, py, k, tief = wo(p)
				local g = bei(o.g, u) * k * fl.gs
				local durch = 1 - min(1, (1 - bei(o.d or { 0, 1 }, u)) * (if dahinter then 1.7 else 1)) * min(1, q.k)
				local b, h, dreh = g, g, fl.d + fl.dr * alter
				if o.flach then
					h = g * flachheit
					dreh = 0
				elseif o.lang then
					local s0 = bei(o.lang :: { number }, u)
					local qx, qy = wo(p + (fl.v + V(0, (o.auf or 0) * alter, 0)) * 0.05)
					dreh = math.deg(math.atan2(qx - px, -(qy - py)))
					b, h = max(2.4, g / (1 + max(0, s0))), max(5, g * (1 + max(0, s0)))
				elseif o.wende then
					b = g * max(0.12, 1 - abs(bei(o.wende :: { number }, u)))
				end
				fl.i.ImageColor3, fl.i.ImageTransparency = farbeBei(o.f, u), durch
				setze(fl.i, px, py, b, h, dreh, durch, if (o.z or 0) < -0.5 then false else tief > 0.15)
			end
		end)
		return q
	end
	w.menge = function(q: any, k: number)
		if q then q.rate = q.voll * k end
	end
	w.stoss = function(q: any, n: number)
		if q then
			for _ = 1, max(1, floor(n * menge * 0.5)) do q.geboren(jetzt, math.random() * 0.03) end
		end
	end
	-- Leuchtband: kurze gerade Stücke Kante an Kante, dahinter ein weicher Schein, obenauf der helle Kern
	w.band = function(o: AuraBau.Band, bahn: (number) -> (Vector3, ...any))
		if fein(o.rang) then return end
		schicht(o.rang)
		local n = if menge >= 1 then 14 else 9
		local kopf = if o.kopf then neu("ImageLabel", { Image = BILD.schein, ImageColor3 = o.kern or o.f[1], ZIndex = 4 }) else nil
		local stuecke = {}
		for i = 1, n do
			local u = (i - 0.5) / n
			local f = farbeBei(o.f, u)
			local x = { u = u, s = neu("Frame", { BackgroundColor3 = f, ZIndex = 2 }), licht = nil :: any, kern = nil :: any }
			if i % 3 == 1 and o.breit > 0.05 and menge >= 1 then x.licht = neu("ImageLabel", { Image = BILD.schein, ImageColor3 = f }) end
			if o.kern and u < 0.75 and menge >= 1 then x.kern = neu("Frame", { BackgroundColor3 = o.kern, ZIndex = 3 }) end
			stuecke[i] = x
		end
		table.insert(maler, function(t)
			local p0, runde, hell = bahn(t)
			local ax, ay, ak, at = wo(p0)
			local stark = hell or 1
			if kopf then
				kopf.ImageTransparency = 1 - 0.9 * stark
				setze(kopf, ax, ay, (o.kopf :: number) * 1.5 * ak, (o.kopf :: number) * 1.5 * ak, 0, 1 - 0.9 * stark, at > 0)
			end
			for i, x in stuecke do
				local p, r = bahn(t - i / n * o.leben * 0.92)
				local bx, by, bk, bt = wo(p)
				local da = (1 - bei(o.d or { 0, 0.25, 1 }, x.u)) * stark
				if r ~= runde then da = 0 end
				local dick = o.breit * bei(o.w or { 1, 0.75, 0.2 }, x.u) * bk
				local dx, dy = bx - ax, by - ay
				local lang, grad, mx, my, davor = math.sqrt(dx * dx + dy * dy), math.deg(math.atan2(dy, dx)), (ax + bx) / 2, (ay + by) / 2, at + bt > 0
				if x.s then
					x.s.BackgroundTransparency = 1 - da
					setze(x.s, mx, my, lang + min(dick, 4) * 0.5, max(1, dick), grad, 1 - da, davor)
				end
				if x.kern then
					x.kern.BackgroundTransparency = 1 - da
					setze(x.kern, mx, my, lang + 1, max(1, dick * 0.34 * (1 - x.u)), grad, 1 - da, davor)
				end
				if x.licht then
					x.licht.ImageTransparency = 1 - da * 0.45
					setze(x.licht, mx, my, dick * 3 + lang, dick * 3 + lang, 0, 1 - da * 0.45, davor)
				end
				ax, ay, at = bx, by, bt
			end
		end)
	end
	-- Spitze (Kristall, Zacke): zwei Hälften mit schrägem Schnitt, eine hell, eine dunkler – so sieht man die Kante
	local STUFE = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.495, 0), NumberSequenceKeypoint.new(0.505, 1), NumberSequenceKeypoint.new(1, 1) })
	local function spitze(f: Color3): any
		local halter = neu("Frame", { ZIndex = 2 })
		if not halter then return nil end
		local x = { p = halter, l = {} :: { any } }
		for i = 0, 1 do
			local h = Instance.new("Frame")
			h.BorderSizePixel, h.BackgroundColor3, h.Size, h.Position = 0, if i == 0 then f:Lerp(C(255, 255, 255), 0.3) else f:Lerp(C(0, 0, 0), 0.18), UDim2.fromScale(1, 0.5), UDim2.fromScale(0, i / 2)
			local g = Instance.new("UIGradient")
			g.Transparency = STUFE
			g.Parent = h
			h.Parent = halter
			x.l[i + 1] = { h = h, g = g }
		end
		return x
	end
	w.strahl = function(o: AuraBau.Strahl): any
		if fein(o.rang) then return nil end
		schicht(o.rang)
		local teile = {}
		local b0, b1 = o.breit[1], o.breit[2] or o.breit[1]
		local spitz = if o.b == "" and (o.teile or 1) <= 4 and max(b0, b1) > 0.06 and min(b0, b1) < max(b0, b1) * 0.3 then spitze(farbeBei(o.f, 0.6)) else nil
		local glatt = o.b == "" and not spitz
		local dorn: any = nil -- gebogen und spitz (Hörner): mehrere Stücke, die dem Bogen folgen und schmaler werden, vorn eine Spitze
		if glatt and (o.teile or 1) > 4 and b0 > 0.06 and b1 < b0 * 0.3 then
			local n = if menge >= 1 and b0 > 0.3 then 5 else 3
			for i = 1, n - 1 do
				local p = neu("Frame", { BackgroundTransparency = 0, BackgroundColor3 = C(255, 255, 255) })
				if not p then break end
				table.insert(teile, p)
				if zaehlt then continue end
				-- runde Enden: An der Biegung gehen die Stücke glatt ineinander über, die Farbe läuft durch
				Instance.new("UICorner", p).CornerRadius = UDim.new(1, 0)
				local g = Instance.new("UIGradient")
				g.Color = ColorSequence.new(farbeBei(o.f, (i - 1) / n), farbeBei(o.f, i / n))
				g.Parent = p
			end
			dorn = if #teile == n - 1 then spitze(farbeBei(o.f, (n - 1) / n)) else nil
			if dorn then dorn.l[1].h.BackgroundColor3, dorn.l[2].h.BackgroundColor3 = farbeBei(o.f, (n - 0.4) / n), farbeBei(o.f, (n - 1) / n) end
		end
		for i = 1, if spitz or #teile > 0 then 0 elseif (o.teile or 1) > 4 then 2 else 1 do
			local p = neu(if glatt then "Frame" else "ImageLabel", if glatt then { BackgroundTransparency = 0, BackgroundColor3 = farbeBei(o.f, 0.5) } else { Image = BILD[if o.lang or o.b == "" then "schein" else o.b or "schein"], ImageColor3 = farbeBei(o.f, if (o.teile or 1) > 4 then i / 2 - 0.2 else 0.5) })
			if p then table.insert(teile, p) end
		end
		local s0 = { von = o.von or Vector3.zero, nach = o.nach or Vector3.zero, h = o.h or 1, k = 1, r0 = nil :: Vector3?, r1 = nil :: Vector3? }
		local breit = (o.breit[1] + (o.breit[2] or o.breit[1])) / 2
		local d0 = 0
		for _, d in o.d or { 0 } do d0 += d end
		d0 = min(d0 / #(o.d or { 0 }), 0.6)
		table.insert(maler, function()
			if spitz then
				-- von der breiten Seite zur Spitze
				local ax, ay, k, t0 = wo(if b0 >= b1 then s0.von else s0.nach)
				local bx, by, _, t1 = wo(if b0 >= b1 then s0.nach else s0.von)
				local dx, dy = bx - ax, by - ay
				local lang, dick = math.sqrt(dx * dx + dy * dy), max(b0, b1) * k
				local durch = 1 - (1 - d0 * 0.6) * min(1, s0.k)
				local schnitt = math.deg(math.atan2(lang, dick / 2))
				for i, x in spitz.l do
					x.h.BackgroundTransparency, x.g.Rotation = durch, if i == 1 then -schnitt else schnitt
				end
				setze(spitz.p, (ax + bx) / 2, (ay + by) / 2, lang, dick, math.deg(math.atan2(dy, dx)), durch, if (o.z or 0) < 0 then false else t0 + t1 > 0)
				return
			end
			local n = if dorn then #teile + 1 else #teile
			local function ort(u: number): Vector3
				local a, b = s0.von, s0.nach
				local r0, r1 = s0.r0, s0.r1
				if not r0 or not r1 then return a:Lerp(b, u) end
				local v = 1 - u
				return a * (v * v * v) + (a + r0) * (3 * v * v * u) + (b - r1) * (3 * v * u * u) + b * (u * u * u)
			end
			for i = 1, n do
				local p = teile[i]
				local ax, ay, k, tief = wo(ort(if dorn then (i - 1) / n elseif n == 1 then 0 else (i - 1) * 0.42))
				local bx, by = wo(ort(if dorn then i / n elseif n == 1 then 1 else 0.58 + (i - 1) * 0.42))
				local dx, dy = bx - ax, by - ay
				local lang, grad = math.sqrt(dx * dx + dy * dy), math.deg(math.atan2(dy, dx))
				local durch, davor = 1 - (1 - d0) * min(1, s0.k), if (o.z or 0) < 0 then false else tief > 0
				if dorn and i == n then
					local dick = (b0 + (b1 - b0) * (i - 1) / n) * k
					local schnitt = math.deg(math.atan2(lang, dick / 2))
					for m, x in dorn.l do
						x.h.BackgroundTransparency, x.g.Rotation = durch, if m == 1 then -schnitt else schnitt
					end
					setze(dorn.p, (ax + bx) / 2, (ay + by) / 2, lang, dick, grad, durch, davor)
				elseif dorn then
					local dick = (b0 + (b1 - b0) * (i - 0.5) / n) * k
					p.BackgroundTransparency = durch
					setze(p, (ax + bx) / 2, (ay + by) / 2, lang + dick, dick, grad, durch, davor) -- so liegt die Mitte der Rundung genau auf dem Knick
				elseif p then
					if glatt then p.BackgroundTransparency = durch else p.ImageTransparency = durch end
					local dick = if glatt and n > 1 then b0 + (b1 - b0) * (if i == 1 then 0.29 else 0.71) else breit -- gebogene Strahlen werden zum Ende hin schmaler
					setze(p, (ax + bx) / 2, (ay + by) / 2, lang * (if glatt then 1 else 1.15), max(1, dick * k), grad, durch, davor)
				end
			end
		end)
		return s0
	end
	w.zieh = function(l: any, von: Vector3, nach: Vector3, r0: Vector3?, r1: Vector3?)
		if l then l.von, l.nach, l.r0, l.r1 = von, nach, r0, r1 end
	end
	w.stark = function(l: any, k: number)
		if l then l.k = max(0, k) end
	end
	w.zeichen = function(o: AuraBau.Zeichen): any
		if fein(o.rang) then return nil end
		schicht(o.rang)
		local t = neu("TextLabel", { Text = o.z, Font = o.schrift or Enum.Font.GothamBold, TextColor3 = o.f:Lerp(C(255, 255, 255), 0.25) })
		if not t or zaehlt then return nil end
		local u = Instance.new("UIStroke", t)
		u.Color, u.Transparency, u.Thickness = o.f, 0.65, 2
		if o.verlauf then spalte(t) end
		local zeilen = if o.hoch then max(1, floor(o.hoch / o.g + 0.5)) else 1
		local m = { t = t, u = u, ort = o.ort or Vector3.zero, durch = 0, dreh = 0, mal = 1 }
		table.insert(maler, function()
			local px, py, k, tief = wo(m.ort)
			local g = o.g * k * m.mal
			t.TextSize, t.TextTransparency, u.Transparency = max(1, floor(g * 0.82)), m.durch, if o.verlauf then 1 else 0.65 + 0.35 * m.durch
			setze(t, px, py, g * 1.3, g * 1.3 * zeilen, m.dreh, m.durch, if o.tief then o.tief > 0 else tief > 0)
		end)
		return m
	end
	w.zeig = function(m: any, ort: Vector3, durch: number?, dreh: number?, mal: number?, text: string?)
		if not m then return end
		m.ort, m.durch = ort, durch or 0
		if dreh then m.dreh = dreh end
		if mal then m.mal = mal end
		if text and m.t.Text ~= text then m.t.Text = text end
	end
	-- Leuchtkreise: Ringe als flache Ellipsen, Linien und Zeichen an ihrer Stelle im Raum
	w.siegel = function(o: AuraBau.Siegel): any
		if fein(o.rang) then return nil end
		schicht(o.rang)
		local kr = { lage = CF(), k = 1, vor = nil :: Vector3?, seiten = nil :: { any }? }
		if o.schaut then
			-- schaut zum Betrachter: echte, scharfe Kreise auf einer eigenen Fläche; ändert sich die Größe des Bildes, wird neu gezeichnet
			local fl = neu("Frame", {})
			if not fl then return nil end
			local gemalt = 0
			local lupe = Instance.new("UIScale") -- kommt der Kopf näher, wird die fertige Zeichnung nur vergrößert; neu gezeichnet wird erst bei einer anderen Bildgröße
			table.insert(maler, function()
				local px, py, k, tief = wo(kr.lage.Position)
				k *= fern / (fern + o.schaut :: number)
				if k > gemalt * 1.5 or k < gemalt / 1.5 then
					gemalt = k
					lupe.Parent = nil
					fl:ClearAllChildren()
					lupe.Parent = fl
					-- Kacheln sind klein: Dort genügt die gröbere Zeichnung
					if o.spiegel then kr.seiten = beidseitig(fl, o.breit * k / 2, o, menge < 1, function(f: () -> ()) f() end) else o.malen(stiftAuf(fl, o.breit * k / 2, o.f, nil, menge < 1)) end
				end
				local _, y = kr.lage:ToEulerAnglesYXZ()
				if kr.vor and kr.seiten then
					local links, grad = blickwinkel(kam:VectorToObjectSpace(kr.vor))
					y = grad
					kr.seiten[1].Visible, kr.seiten[2].Visible = not links, links
				end
				lupe.Scale = k / gemalt
				setze(fl, px, py, o.breit * gemalt, o.breit * gemalt, -math.deg(y), if kr.k < 0.5 then 1 else 0, o.schaut == 0 and tief > 0)
			end)
			return kr
		end
		local halb = o.breit / 2
		local function raum(px: number, py: number): Vector3 return kr.lage * V(px * halb, 0, -py * halb) end
		local function ellipse(i: any, r: number, mx: number, my: number, durch: number, davor: boolean?)
			local mitteR = raum(mx, my)
			local px, py, k, tief = wo(mitteR)
			local n = kam:VectorToObjectSpace(kr.lage.UpVector)
			local g = r * o.breit * k
			setze(i, px, py, g, max(2, g * abs(n.Z)), math.deg(math.atan2(n.X, n.Y)), durch, if davor ~= nil then davor else tief > 0.2)
		end
		local st: Stift = {} :: any
		-- Kacheln sparen beim Letzten; ist schon genau zugeteilt, muss niemand sparen
		local function voll(): boolean return menge < 1 and not zaehlt and not anteil.knapp and #alle > grenze * 0.75 end
		local radien: { number } = {}
		st.reif = function(r: number, dick: number, f: Color3?, durch: number?, mx: number?, my: number?)
			if not mx then table.insert(radien, r) end
			-- dicke Ringe sind zwei feine ineinander
			for n = 0, if dick > 0.015 and not mx then 1 else 0 do
				local i = neu("ImageLabel", { Image = BILD.reif, ImageColor3 = f or o.f })
				if not i then return end
				table.insert(maler, function()
					local d = 1 - (1 - (durch or 0) * 0.8) * min(1, kr.k)
					i.ImageTransparency = d
					ellipse(i, (r - n * dick * 0.55) * 1.06, mx or 0, my or 0, d, if mx then nil else false)
				end)
			end
		end
		st.bogen = function(r: number, _dick: number, f1: Color3)
			for _, x in radien do if abs(x - r) < 0.03 then return end end -- liegt der Bogen auf einem Ring, reicht der: Mehrere weiße Scheiben übereinander nähmen ihm die Farbe
			st.reif(r, 0.01, f1, 0.2)
		end
		st.linie = function(x0: number, y0: number, x1: number, y1: number, dick: number, f: Color3?, durch: number?)
			if voll() then return end
			local i = neu("Frame", { BackgroundColor3 = f or o.f })
			if not i then return end
			table.insert(maler, function()
				local ax, ay, k, t0 = wo(raum(x0, y0))
				local bx, by, _, t1 = wo(raum(x1, y1))
				local dx, dy = bx - ax, by - ay
				local d = 1 - (1 - max(0.25, durch or 0)) * min(1, kr.k)
				i.BackgroundTransparency = d
				setze(i, (ax + bx) / 2, (ay + by) / 2, math.sqrt(dx * dx + dy * dy), max(1, dick * halb * k * 0.6), math.deg(math.atan2(dy, dx)), d, t0 + t1 > 0.4)
			end)
		end
		st.kapsel = function(mx: number, my: number, b: number, h: number, dreh: number, f: Color3?, oben: number, unten: number)
			if voll() then return end
			local i = neu("ImageLabel", { Image = BILD.schein, ImageColor3 = f or o.f })
			if not i then return end
			local a = math.rad(dreh)
			local hx, hy = sin(a) * h / 2, cos(a) * h / 2
			table.insert(maler, function()
				local ax, ay, k, t0 = wo(raum(mx - hx, my - hy))
				local bx, by, _, t1 = wo(raum(mx + hx, my + hy))
				local dx, dy = bx - ax, by - ay
				local d = 1 - (1 - (oben + unten) * 0.4) * min(1, kr.k)
				i.ImageTransparency = d
				setze(i, (ax + bx) / 2, (ay + by) / 2, math.sqrt(dx * dx + dy * dy) * 1.2, max(2, b * halb * k * 1.4), math.deg(math.atan2(dy, dx)), d, t0 + t1 > 0.4)
			end)
		end
		local unten = amBoden -- volle Flächen am Boden liegen unter den Füßen, nie davor
		st.dreieck = function(x0: number, y0: number, x1: number, y1: number, x2: number, y2: number, f: Color3?, durch: number?)
			local l = {}
			for n = 1, 2 do
				local i = neu("Frame", { BackgroundColor3 = f or o.f })
				if not i then return end
				l[n] = { i = i, g = Instance.new("UIGradient", i), halb = 0 }
			end
			table.insert(maler, function()
				local ax, ay, _, t0 = wo(raum(x0, y0))
				local bx, by, _, t1 = wo(raum(x1, y1))
				local cx, cy, _, t2 = wo(raum(x2, y2))
				local d = 1 - (1 - (durch or 0)) * min(1, kr.k)
				dreieck(ax, ay, bx, by, cx, cy, function(n, x, y, b, h, grad, schnitt, mitte, halbe)
					local z = l[n]
					z.i.BackgroundTransparency, z.g.Rotation = d, schnitt
					if abs(halbe - z.halb) > z.halb * 0.25 then
						z.halb = halbe
						z.g.Transparency = schnittfolge(mitte, halbe)
					end
					setze(z.i, x, y, b, max(0.6, h), grad, d, not unten and t0 + t1 + t2 > 0.6)
				end)
			end)
		end
		st.klein = menge < 1
		st.grob = true -- im Bild ist der Boden nur ein flacher Streifen: das Gröbste reicht
		-- Blütenblatt: ein weicher Fleck in seiner Form, darauf eine scharfe Rippe
		st.blatt = function(x0: number, y0: number, x1: number, y1: number, f1: Color3, f2: Color3?, durch: number?, saum: Color3?)
			if voll() then return end
			local i = neu("ImageLabel", { Image = BILD.schein, ImageColor3 = if f2 then f1:Lerp(f2, 0.6) else f1 })
			local rippe = if i and saum and menge >= 1 then neu("Frame", { BackgroundColor3 = saum }) else nil
			if not i then return end
			table.insert(maler, function()
				local ax, ay, _, t0 = wo(raum(x0, y0))
				local bx, by, _, t1 = wo(raum(x1, y1))
				local nx, ny = -(y1 - y0) * 0.2, (x1 - x0) * 0.2
				local cx, cy = wo(raum((x0 + x1) / 2 + nx, (y0 + y1) / 2 + ny))
				local dx, dy = bx - ax, by - ay
				local lang = max(1, math.sqrt(dx * dx + dy * dy))
				local quer = abs((cx - ax) * dy - (cy - ay) * dx) / lang * 2
				local d = 1 - (1 - (durch or 0) * 0.7) * min(1, kr.k)
				local grad, davor = math.deg(math.atan2(dy, dx)), t0 + t1 > 0.4
				i.ImageTransparency = d
				setze(i, (ax + bx) / 2, (ay + by) / 2, lang * 1.25, max(2, quer * 1.6), grad, d, davor)
				if rippe then
					rippe.BackgroundTransparency = 0.35 + 0.65 * d
					setze(rippe, (ax + bx) / 2, (ay + by) / 2, lang * 0.86, 1, grad, d, davor)
				end
			end)
		end
		-- geschwungene Linien: jeder Stützpunkt wird an seine Stelle im Bild gerechnet, die Linie selbst bleibt scharf
		local function linienzug(l: { { number } }, dick: number, f: Color3?, zu: boolean)
			if voll() then return end
			local halter = neu("Frame", {})
			local q = halter and pfad(halter, 1, f or o.f, zu)
			if not q then return end
			local hell, letzter = f or o.f, -1
			table.insert(maler, function()
				local _, _, k = wo(kr.lage.Position)
				local an = min(1, kr.k)
				if abs(an - letzter) > 0.04 then -- durchsichtig kann diese Linie nicht werden: Sie wird dunkler und verschwindet
					letzter = an
					q.Color3 = hell:Lerp(C(20, 20, 30), (1 - an) * 0.7)
				end
				setze(halter, breite / 2, hoehe / 2, breite, hoehe, 0, if an < 0.3 then 1 else 0, false)
				if an < 0.3 then return end
				q.Thickness = max(1, dick * halb * k * 0.7)
				local neue = {}
				for i, p in l do
					local x, y = wo(raum(p[1], p[2]))
					if p[3] then
						local gx, gy = wo(raum(p[1] + p[3], p[2] + p[4]))
						neue[i] = knoten(UDim2.fromOffset(x, y), UDim2.fromOffset(x - gx, y - gy), UDim2.fromOffset(gx - x, gy - y))
					else
						neue[i] = knoten(UDim2.fromOffset(x, y))
					end
				end
				q:SetControlPoints(neue)
			end)
		end
		st.kurve = function(n: number, bahn: (number) -> (number, number), dick: number, f: Color3?)
			linienzug(stuetzen(if menge < 1 then math.ceil(n * 0.6) else n, bahn), dick, f, true)
		end
		st.weg = function(punkte: { { number } }, dick: number, f: Color3?, zu: boolean?)
			local l = table.clone(punkte)
			while #l > A.KNOTEN do table.remove(l) end
			linienzug(l, dick, f, zu == true)
		end
		st.segment = function(x: number, y: number, r: number, dick: number, f: Color3?, von: number, bis: number)
			linienzug(stuetzen(math.ceil(abs(bis - von) / 0.9) + 1, function(t: number): (number, number) return x + cos(t) * r, y + sin(t) * r end, von, bis), dick, f, false)
		end
		st.scheibe = function(r: number, f: { Color3 }, d: { number }, mx: number?, my: number?, _saum: Color3?, _quer: number?)
			for n = 1, if menge >= 1 and #f > 1 then 2 else 1 do -- außen die Randfarbe, darauf die der Mitte
				local i = neu("ImageLabel", { Image = BILD.schein, ImageColor3 = f[if n == 1 then math.ceil(#f / 2) else 1] })
				if not i then return end
				table.insert(maler, function()
					local d1 = 1 - (1 - min(d[1], 0.6)) * min(1, kr.k) * (if n == 1 then 1 else 0.8)
					i.ImageTransparency = d1
					ellipse(i, r * (if n == 1 then 1.25 else 0.7), mx or 0, my or 0, d1, false)
				end)
			end
		end
		st.punkt = function(px0: number, py0: number, r: number, f: Color3?, durch: number?, _saum: Color3?, _dick: number?)
			local i = neu("ImageLabel", { Image = BILD.schein, ImageColor3 = f or o.f })
			if not i then return end
			table.insert(maler, function()
				local d = 1 - (1 - (durch or 0)) * min(1, kr.k)
				i.ImageTransparency = d
				ellipse(i, r * 1.7, px0, py0, d)
			end)
		end
		st.schein = function(r: number, f: Color3?, durch: number?, mx: number?, my: number?)
			local i = neu("ImageLabel", { Image = BILD.schein, ImageColor3 = f or o.f })
			if not i then return end
			table.insert(maler, function()
				local d = 1 - (1 - (durch or 0.4)) * min(1, kr.k)
				i.ImageTransparency = d
				ellipse(i, r, mx or 0, my or 0, d, false)
			end)
		end
		st.text = function(z: string, px0: number, py0: number, gr: number, _dreh: number?, f: Color3?)
			local i = neu("TextLabel", { Text = z, Font = Enum.Font.GothamBold, TextColor3 = f or o.f })
			if not i then return end
			table.insert(maler, function()
				local px, py, k, tief = wo(raum(px0, py0))
				local d = 1 - min(1, kr.k)
				i.TextTransparency, i.TextSize = d, max(1, floor(gr * halb * k * 0.8))
				setze(i, px, py, gr * halb * k * 1.6, gr * halb * k * 1.6, 0, d, tief > 0.2)
			end)
		end
		-- im Menü liegt der Boden als schmaler Streifen da: Schatten und Laufringe sähe man nicht, sie kosteten nur Bilder
		st.schatten = function(): (number, number) -> () return function() end end
		st.laufring, st.lichtwelle = st.schatten :: any, st.schatten :: any
		if zaehlt and (amBoden or lage) then
			-- jeder Strich schreibt auf, wie viele Bilder er kostet
			local wu, l, hier = zaehlt :: any, {}, topf
			umhuellen(st, function(zeichne: () -> ())
				local vor = wu[hier]
				zeichne()
				table.insert(l, wu[hier] - vor)
			end)
			if lage then lage.striche = l else table.insert(wu.kreise, l) end
		elseif not zaehlt and anteil.knapp and (amBoden or lage) then
			-- Die unteren Zeichnungen zuerst und ganz; die letzte, die nicht mehr passt, wird rundum gleichmäßig ausgedünnt: Ein halber Kranz sähe kaputt aus
			if amBoden then kreisNr += 1 end
			local l = (if lage then lage.striche else wunsch.kreise[kreisNr]) or {}
			local will, platz = 0, if lage then frei else anteil.boden
			for _, n in l do will += n end
			if will > platz then
				local k, summe, hat = 0, 0, 0
				umhuellen(st, function(zeichne: () -> ())
					k += 1
					local n = l[k] or 1
					summe += n
					if hat + n / 2 > summe * platz / will + 1 or hat + n > platz then return end
					hat += n
					zeichne()
				end)
			end
		end
		o.malen(st)
		return kr
	end
	w.leg = function(k: any, cf: CFrame, vor: Vector3?)
		if k then k.lage, k.vor = cf, vor end
	end
	w.hell = function(k: any, x0: number)
		if k then k.k = x0 end
	end
	w.stapel = function() end
	w.licht = function(f: Color3, _weite: number, hell: number, ort: Vector3?): any
		schicht(1)
		local i = neu("ImageLabel", { Image = BILD.schein, ImageColor3 = f })
		if not i then return nil end
		local m = { k = 1, ort = ort or V(0, 3, 0) }
		table.insert(maler, function()
			local px, py, k = wo(m.ort)
			local d = 1 - min(0.55, m.k * hell * 0.16)
			i.ImageTransparency = d
			setze(i, px, py, 5.5 * k, 5.5 * k, 0, d, false)
		end)
		return m
	end
	w.leuchte = function(m: any, k: number, ort: Vector3?)
		if m then m.k, m.ort = max(0, k), ort or m.ort end
	end
	w.umriss = function(): any return nil end
	w.faerbe = function() end
	w.immer = function(f: (number, number) -> ()) table.insert(takte, f) end
	local schluessel = nr .. "|" .. menge
	wunsch = wuensche[schluessel] :: any
	if not wunsch or wunsch.bau ~= bau then
		local wu: Wunsch = { bau = bau, lagen = { rest = {}, zart = {} }, boden = 0, kern = 0, rest = 0, zart = 0, quellen = {}, kreise = {} }
		local dran = w.dran
		zaehlt, attrappe, w.dran = wu, Instance.new("Frame"), function(): any return nil end
		bau(w)
		attrappe:Destroy()
		zaehlt, attrappe, w.dran = nil, nil, dran
		table.clear(takte)
		table.clear(geburten)
		table.clear(maler)
		w.anzahl, amBoden, quelleNr, lage = 0, false, 0, nil
		lagenNr.rest, lagenNr.zart = 0, 0
		wunsch, wuensche[schluessel] = wu, wu
	end
	anteil = aufteilen(wunsch, grenze);
	(anteil :: any).teilchen = grenze
	bau(w)
	ordner.Parent = figur
	local warm = false
	local function bild(t: number, dt: number, blick: CFrame, gr: Vector2)
		if gr.X < 2 or gr.Y < 2 then return end
		kam, breite, hoehe = blick, gr.X, gr.Y
		fern = max(1, -blick:PointToObjectSpace(V(0, 2.8, 0)).Z)
		brenn = hoehe / 2 / HALB
		flachheit = max(0.12, abs(blick.LookVector.Y))
		if not warm then
			-- beim ersten Mal ein Stück vorlaufen: Die Aura steht sofort voll da
			warm = true
			for i = 14, 1, -1 do
				jetzt = t - i * 0.12
				for _, f in takte do f(jetzt, 0.12) end
				for _, f in geburten do f(jetzt, 0.12) end
			end
		end
		jetzt = t
		for _, f in takte do f(t, dt) end
		for _, f in geburten do f(t, dt) end
		for _, f in maler do f(t, dt) end
	end
	return { bild = bild, bilder = #alle, weg = function()
		for _, i in alle do i:Destroy() end
		ordner:Destroy()
	end }
end
-- Gibt es zu jeder Aura aus Zier.luau eine Bauanleitung? (für die Prüfungen)
function A.kennt(name: string): boolean return BAU[name] ~= nil end

return A
