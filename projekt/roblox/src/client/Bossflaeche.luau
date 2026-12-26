--!strict
-- Warnflächen der Bosse am Boden. Der Server meldet Form, Lage und Zeit (Effekt „bossflaeche“), gezeichnet wird genau das, wonach er auch trifft.
-- Lesbar ohne Farben: Weißer Rand zeigt die Form, die zweite Füllung wächst bis zum Schlag, auf Bahnen laufen dunkle Querstreifen in Flugrichtung.
-- Glutfelder (f.glut) brennen nach dem Einschlag weiter: Der Boden wird dunkel, Flammen stehen darauf, der weiße Rand bleibt, solange es gefährlich ist.
-- Alle Teile kommen aus einem Vorrat; auf „Niedrig“ hat der Rand weniger Stücke, die Form bleibt dieselbe.
local Leistung = require(script.Parent.Leistung)
local Effekte = require(script.Parent.Effekte)
local Form = require(game:GetService("ReplicatedStorage").Shared.Form)

local F = {}
local ROT, HELL, WEISS, STREIF = Color3.fromRGB(255, 70, 40), Color3.fromRGB(255, 128, 48), Color3.fromRGB(255, 250, 240), Color3.fromRGB(70, 10, 8)
local GLUT1, GLUT2, ASCHE = Color3.fromRGB(255, 196, 70), Color3.fromRGB(255, 104, 30), Color3.fromRGB(120, 26, 10)
local NEON = Enum.Material.Neon
local WEG = CFrame.new(0, -600, 0)
local LIEGT = CFrame.Angles(0, 0, math.pi / 2)
F.HOECHSTENS = 420 -- mehr Teile legt der Vorrat nie an (acht Bahnen und acht Kreise zugleich brauchen rund 300)

-- ---------- Vorrat ----------
local frei: { [string]: { BasePart } } = { b = {}, z = {}, w = {}, k = {} }
local gebaut = 0
local function holen(art: string, farbe: Color3, durch: number): BasePart?
	local l = frei[art]
	local p: BasePart? = table.remove(l)
	while p and not p.Parent do p = table.remove(l) end
	if not p then
		if gebaut >= F.HOECHSTENS then return nil end
		gebaut += 1
		local n: BasePart
		if art == "w" then
			n = Instance.new("WedgePart")
		else
			local q = Instance.new("Part")
			if art == "z" then q.Shape = Enum.PartType.Cylinder elseif art == "k" then Form.netz(q, "kegel") end
			n = q
		end
		n.Name = "Bossflaeche"
		n.Anchored, n.CanCollide, n.CanQuery, n.CanTouch, n.CastShadow = true, false, false, false, false
		n.Material = NEON
		n.Parent = Effekte.bausteine.ordner()
		p = n
	end
	local t = p :: BasePart
	t.Color = farbe
	t.Transparency = durch
	return t
end
local function zurueck(art: string, p: BasePart)
	p.CFrame = WEG
	p.Transparency = 1
	table.insert(frei[art], p)
end

type Stueck = { p: BasePart, art: string, rolle: string, durch: number, a: any }
type Flaeche = { f: any, von: number, bis: number, ende: number, y: number, l: { Stueck }, getroffen: boolean }
local da: { Flaeche } = {}
F.da = da -- für die Prüfungen

local function dazu(x: Flaeche, art: string, rolle: string, farbe: Color3, durch: number, a: any?): BasePart?
	local p = holen(art, farbe, durch)
	if p then table.insert(x.l, { p = p, art = art, rolle = rolle, durch = durch, a = a }) end
	return p
end
local function legen(p: BasePart?, g: Vector3, cf: CFrame)
	if p then
		p.Size = g
		p.CFrame = cf
	end
end

-- Rand aus geraden Stücken
local function bogen(x: Flaeche, mitte: Vector3, r: number, w0: number, w1: number, n: number)
	local schritt = (w1 - w0) / n
	local lang = 2 * r * math.tan(math.abs(schritt) / 2) * 0.86
	for i = 0, n - 1 do
		local w = w0 + (i + 0.5) * schritt
		local ort = mitte + Vector3.new(math.sin(w) * (r - 0.16), 0, math.cos(w) * (r - 0.16))
		legen(dazu(x, "b", "rand", WEISS, 0.05), Vector3.new(lang, 0.16, 0.34), CFrame.new(ort) * CFrame.Angles(0, w, 0))
	end
end
local function strich(x: Flaeche, a: Vector3, b: Vector3)
	if (b - a).Magnitude > 0.1 then legen(dazu(x, "b", "rand", WEISS, 0.05), Vector3.new(0.34, 0.16, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b)) end
end
-- Gleichschenkliges Dreieck mit der Spitze bei „spitze“, aus zwei flach liegenden Keilen
local function dreieck(p1: BasePart?, p2: BasePart?, spitze: Vector3, w: number, halb: number, r: number, dick: number)
	local h, b = r * math.cos(halb), r * math.sin(halb)
	if h < 0.06 then h, b = 0.06, 0.05 end
	-- Keil: Rechteck unten (X × Z), hinten hoch. Gekippt liegt sein Dreieck flach: Kante „hinten“ zeigt nach außen
	local cf = CFrame.new(spitze) * CFrame.Angles(0, w + math.pi, 0) -- -Z zeigt nach außen
	legen(p1, Vector3.new(dick, b, h), cf * CFrame.new(-b / 2, 0, -h / 2) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, 0, -math.pi / 2))
	legen(p2, Vector3.new(dick, b, h), cf * CFrame.new(b / 2, 0, -h / 2) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, 0, math.pi / 2))
end

function F.neu(f: any)
	if type(f) ~= "table" or typeof(f.pos) ~= "Vector3" then return end
	local jetzt = os.clock()
	local sek, halt = math.clamp(tonumber(f.sek) or 1.4, 0.2, 6), math.clamp(tonumber(f.halt) or 0, 0, 8)
	local y = f.pos.Y + 0.1 + ((tonumber(f.nr) or 0) % 6) * 0.012 -- überlappende Flächen flimmern sonst
	local x: Flaeche = { f = f, von = jetzt, bis = jetzt + sek, ende = jetzt + sek + halt, y = y, l = {}, getroffen = false }
	local m = Vector3.new(f.pos.X, y, f.pos.Z)
	local wenig = Leistung.stufe <= 1
	if f.form == "kreis" then
		local n = math.clamp(math.floor(f.r * (if wenig then 1.1 else 2)), 8, if wenig then 14 else 24)
		legen(dazu(x, "z", "grund", ROT, 0.62), Vector3.new(0.06, f.r * 2, f.r * 2), CFrame.new(m) * LIEGT)
		dazu(x, "z", "wachs", HELL, 0.42)
		bogen(x, m, f.r, 0, math.pi * 2, n)
		if f.glut then
			for i = 1, (if wenig then 3 else 6) do dazu(x, "k", "flamme", GLUT1, 1, { w = i * 2.4 + f.pos.X, d = f.r * (if i == 1 then 0.1 else 0.35 + 0.4 * ((i * 0.37) % 1)), g = 0.7 + (i * 0.29) % 0.6 }) end
		end
	elseif f.form == "ring" then
		local n = if wenig then 14 else 24
		local mitte, breit = (f.r0 + f.r) / 2, f.r - f.r0
		for i = 0, n - 1 do
			local w = i / n * math.pi * 2
			legen(dazu(x, "b", "grund", ROT, 0.55), Vector3.new(2 * math.pi * mitte / n * 0.72, 0.06, breit), CFrame.new(m + Vector3.new(math.sin(w) * mitte, 0, math.cos(w) * mitte)) * CFrame.Angles(0, w, 0))
			dazu(x, "b", "wachs", HELL, 0.35, w)
		end
		bogen(x, m, f.r0 + 0.3, 0, math.pi * 2, if wenig then 12 else 18)
		bogen(x, m, f.r, 0, math.pi * 2, n)
	elseif f.form == "bahn" then
		local cf = CFrame.lookAt(m, m + f.dir)
		legen(dazu(x, "b", "grund", ROT, 0.6), Vector3.new(f.breit, 0.06, f.lang), cf * CFrame.new(0, 0, -f.lang / 2))
		dazu(x, "b", "wachs", HELL, 0.42)
		for _, s in { -1, 1 } do strich(x, (cf * CFrame.new(s * (f.breit / 2 - 0.17), 0.02, 0)).Position, (cf * CFrame.new(s * (f.breit / 2 - 0.17), 0.02, -f.lang)).Position) end
		strich(x, (cf * CFrame.new(-f.breit / 2, 0.02, -f.lang + 0.17)).Position, (cf * CFrame.new(f.breit / 2, 0.02, -f.lang + 0.17)).Position)
		for i = 0, math.clamp(math.floor(f.lang / (if wenig then 9 else 6)), 1, 8) - 1 do dazu(x, "b", "streif", STREIF, 0.45, i) end
	elseif f.form == "faecher" then
		local w0 = math.atan2(f.dir.X, f.dir.Z)
		local n = math.clamp(math.ceil(math.deg(f.winkel) / 14), 3, 12)
		local halb = f.winkel / n / 2
		for i = 0, n - 1 do
			local w = w0 - f.winkel / 2 + (i * 2 + 1) * halb
			dreieck(dazu(x, "w", "grund", ROT, 0.6), dazu(x, "w", "grund", ROT, 0.6), m, w, halb, f.r, 0.06)
			dazu(x, "w", "wachs", HELL, 0.42, { w = w, halb = halb, nr = 1 })
			dazu(x, "w", "wachs", HELL, 0.42, { w = w, halb = halb, nr = 2 })
		end
		bogen(x, m, f.r, w0 - f.winkel / 2, w0 + f.winkel / 2, n)
		for _, s in { -1, 1 } do
			local w = w0 + s * f.winkel / 2
			strich(x, m, m + Vector3.new(math.sin(w), 0, math.cos(w)) * f.r)
		end
	end
	table.insert(da, x)
	F.zeichnen(x, jetzt)
end

local function loeschen(i: number)
	for _, s in da[i].l do zurueck(s.art, s.p) end
	table.remove(da, i)
end
-- Ein Boss fällt oder hört auf: Seine Flächen verschwinden sofort
function F.weg(boss: any)
	for i = #da, 1, -1 do
		if boss == nil or da[i].f.boss == boss then loeschen(i) end
	end
end

local NACHHALL = 0.28
function F.zeichnen(x: Flaeche, jetzt: number)
	local f = x.f
	local u = math.clamp((jetzt - x.von) / (x.bis - x.von), 0, 1)
	local weg = math.clamp((jetzt - x.ende) / NACHHALL, 0, 1)
	-- eben erschienen: blendet kurz ein; danach pocht es ruhig (kein Flackern)
	local ein = math.min(1, (jetzt - x.von) / 0.12)
	local m = Vector3.new(f.pos.X, x.y + 0.03, f.pos.Z)
	local anteil = math.max(0.02, u)
	for _, s in x.l do
		local p = s.p
		if s.rolle == "wachs" then
			if weg == 0 or not x.getroffen then
				if f.form == "kreis" then
					legen(p, Vector3.new(0.07, f.r * 2 * anteil, f.r * 2 * anteil), CFrame.new(m) * LIEGT)
				elseif f.form == "ring" then
					local w: number = s.a
					local b = (f.r - f.r0) * anteil
					legen(p, Vector3.new(2 * math.pi * (f.r0 + b / 2) / (if Leistung.stufe <= 1 then 14 else 24) * 0.72, 0.07, b), CFrame.new(m + Vector3.new(math.sin(w), 0, math.cos(w)) * (f.r0 + b / 2)) * CFrame.Angles(0, w, 0))
				elseif f.form == "bahn" then
					legen(p, Vector3.new(f.breit, 0.07, f.lang * anteil), CFrame.lookAt(m, m + f.dir) * CFrame.new(0, 0, -f.lang * anteil / 2))
				elseif s.a.nr == 1 then
					dreieck(p, nil, m, s.a.w, s.a.halb, f.r * anteil, 0.07)
				else
					dreieck(nil, p, m, s.a.w, s.a.halb, f.r * anteil, 0.07)
				end
			end
		elseif s.rolle == "streif" then
			local n = math.max(1, math.floor(f.lang / (if Leistung.stufe <= 1 then 9 else 6)))
			local a = ((s.a + (jetzt - x.von) * 1.6) / math.min(8, n)) % 1 * f.lang
			legen(p, Vector3.new(f.breit - 0.7, 0.05, math.min(1.1, f.lang * 0.2)), CFrame.lookAt(m, m + f.dir) * CFrame.new(0, 0.03, -math.clamp(a, 0.6, math.max(0.6, f.lang - 0.6))))
		end
		local durch = s.durch
		if f.glut and x.getroffen then
			-- brennt: kein Pochen, kein Flackern, nur ruhig züngelnde Flammen
			if s.rolle == "flamme" then
				local h = f.r * 0.5 * s.a.g * (0.8 + 0.2 * math.sin(jetzt * 7 + s.a.w)) * math.clamp((jetzt - x.bis) / 0.2, 0.1, 1) * (1 - weg)
				local breit = f.r * 0.24 * s.a.g
				legen(p, Vector3.new(breit, h, breit), CFrame.new(f.pos.X + math.sin(s.a.w) * s.a.d, x.y + h / 2, f.pos.Z + math.cos(s.a.w) * s.a.d) * CFrame.Angles(0.1 * math.sin(jetzt * 5 + s.a.w), jetzt * 2, 0))
				p.Color = GLUT2:Lerp(GLUT1, 0.5 + 0.5 * math.sin(jetzt * 3 + s.a.w))
				durch = 0.12
			elseif s.rolle == "wachs" then
				p.Color = GLUT2
				durch = 0.3
			elseif s.rolle == "grund" then
				p.Color = ASCHE
				durch = 0.2
			end
		end
		p.Transparency = 1 - (1 - durch) * ein * (1 - weg)
	end
	x.getroffen = u >= 1
end

function F.bild(jetzt: number)
	for i = #da, 1, -1 do
		local x = da[i]
		if jetzt > x.ende + NACHHALL then loeschen(i) else F.zeichnen(x, jetzt) end
	end
end
function F.zahl(): number return gebaut end

return F
