--!strict
-- Hauszier (R-4.14): Begehbare Häuser sahen neben den Wänden der Karte glatt und leer aus. Hier bekommen sie, was ein Haus von außen hat: Rahmen um Türen
-- und Fenster, Fensterbänke auf Konsolen, Läden, Gesims oder Balkenköpfe unter dem Dach, Rinne und Fallrohr, Ziegelreihen oder Falze auf dem Dach, eine
-- Lampe über der Tür. Wie das aussieht, entscheidet der Baustoff der Wand: Stein, Holz, Blech oder Eis.
-- Mauerwerk.luau ruft HZ.bauen auf, bevor es selbst anfängt: Fugen, Rohre und Kästen halten so von allein Abstand. Nur der Rechner des Spielers baut das,
-- niemand stößt daran, kein Schuss trifft es. Unter 9 Studs Höhe steht nichts weiter als 0,58 vor, Türen und Fenster bleiben frei.
-- Maße der Häuser: shared/InnenDaten.luau. Hier gilt: X entlang der langen Seite, Türen bei ±Z, Boden = 0.
local RS = game:GetService("ReplicatedStorage")
local ID = require(RS.Shared.InnenDaten)
local KB = require(RS.Shared.Kartenbild)

local HZ = {}
HZ.VOR = 0.58 -- so weit darf unter 9 Studs Höhe etwas vorstehen
HZ.HOECHSTENS = { 0, 72, 330 } -- Teile je Haus: Niedrig, Mittel, Hoch
HZ.art = {} :: { [string]: number } -- so viele Häuser jeder Art stehen gerade (für die Prüfungen)

local M = Enum.Material
local PI = math.pi
local SCHWARZ, WEISS = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local function dunkler(f: Color3, x: number): Color3 return f:Lerp(SCHWARZ, x) end
local function heller(f: Color3, x: number): Color3 return f:Lerp(WEISS, x) end

local ART: { [Enum.Material]: string } = {
	[M.Metal] = "blech", [M.CorrodedMetal] = "blech", [M.DiamondPlate] = "blech", [M.Foil] = "blech",
	[M.Wood] = "holz", [M.WoodPlanks] = "holz",
	[M.Ice] = "eis", [M.Glacier] = "eis", [M.Snow] = "eis",
}

type Kasten = { x0: number, x1: number, y0: number, y1: number, fremd: boolean }

-- ziel: dorthin kommen die Teile; waende: alle „Innenwand“ eines Hauses; zimmer: seine Zierde vom Server (Sockel, Band, Dach, Einrichtung);
-- umgebung: was sonst am Haus hängt oder steht (Spielereien, Schilder, Zierwerk), das bleibt frei; bilder: Stoffe mit echten Bildern für diese Karte (Kartenbild.luau: mauerwerk.stoffe)
function HZ.bauen(ziel: Instance, waende: { BasePart }, zimmer: { BasePart }, umgebung: { BasePart }, stufe: number, bilder: { [string]: string }, weiter: () -> boolean): number
	local hoechstens = HZ.HOECHSTENS[math.clamp(stufe, 1, 3)]
	if hoechstens == 0 or #waende == 0 then return 0 end
	local voll = stufe >= 3
	local ux: number, uz: number, ox: number, oz: number = math.huge, math.huge, -math.huge, -math.huge
	for _, t in waende do
		local p, g = t.Position, t.Size / 2
		ux = math.min(ux, p.X - g.X)
		uz = math.min(uz, p.Z - g.Z)
		ox = math.max(ox, p.X + g.X)
		oz = math.max(oz, p.Z + g.Z)
	end
	local quer = ox - ux < oz - uz
	local haus = CFrame.new((ux + ox) / 2, 0, (uz + oz) / 2) * (if quer then CFrame.Angles(0, PI / 2, 0) else CFrame.new())
	local L, B = ID.LANG / 2, ID.BREIT / 2

	local saat = 11 + math.floor(math.abs(haus.X * 53 + haus.Z * 97)) % 99991
	local function z(): number
		saat = (saat * 16807) % 2147483647
		return saat / 2147483647
	end

	-- Was hat das Haus schon? Farbe und Stoff der Wand (das größte Stück), der Schmuckleisten (der Sockel) und des Dachs
	local function masse(t: BasePart): (Vector3, number, number, number)
		local o = haus:ToObjectSpace(t.CFrame)
		local r, u, l, g = o.RightVector, o.UpVector, o.LookVector, t.Size / 2
		return o.Position, math.abs(r.X) * g.X + math.abs(u.X) * g.Y + math.abs(l.X) * g.Z, math.abs(r.Y) * g.X + math.abs(u.Y) * g.Y + math.abs(l.Y) * g.Z,
			math.abs(r.Z) * g.X + math.abs(u.Z) * g.Y + math.abs(l.Z) * g.Z
	end
	local wand: BasePart, gross: number = waende[1], 0
	local stirn = 1 -- auf dieser Seite (±X) ist das Fenster, gegenüber hängt der Blickfang
	for _, t in waende do
		local p, hx, hy, hz = masse(t)
		local v = hx * hy + hz * hy
		if hy > 2 and v > gross then wand, gross = t, v end
		if hx < 1 and hy < 2 and p.Y < 3 then stirn = if p.X > 0 then 1 else -1 end
	end
	local function ganz(f: Color3, m: Enum.Material): (Color3, Enum.Material) return Color3.fromRGB(math.round(f.R * 255), math.round(f.G * 255), math.round(f.B * 255)), m end -- (KB.roh merkt sich ganze Stufen)
	local wf, wm = ganz(KB.roh(wand))
	local art = ART[wm] or "stein"
	local tf, tm = dunkler(wf, 0.35), wm
	local df, dm = dunkler(wf, 0.3), M.Metal
	local tStoff: string?, dStoff: string? = nil, nil
	local sockel: number = 0 -- seine Höhe
	local unten: number, kanteZ: number, kanteX: number, dachGross: number = ID.HOCH + 0.35, B + 0.3, L + 0.3, 0 -- Unterseite und Rand des Dachs
	local schraegen: { BasePart } = {}
	local balken: Color3? = nil -- Fachwerk: Auch Rahmen und Läden sind dann aus Holz
	for _, t in zimmer do
		local p, hx, hy, hz = masse(t)
		if p.Y - hy < 0.05 and hy < 1.2 and hy > 0.3 and math.max(hx, hz) > 3.5 and (math.abs(p.Z) > B - 0.6 or math.abs(p.X) > L - 0.6) then
			tf, tm = ganz(KB.roh(t))
			tStoff = t:GetAttribute(KB.STOFF) :: string?
			sockel = math.max(sockel, p.Y + hy)
		end
		if hy > 3 and hx < 1.5 and hz < 1.5 and (math.abs(p.X) + hx > L or math.abs(p.Z) + hz > B) then
			local f, m = ganz(KB.roh(t))
			if m == M.Wood or m == M.WoodPlanks then balken = f end
		end
		if p.Y > ID.HOCH and hx > 9 and hz > 2 and t.Transparency < 0.1 then
			if t.ClassName == "Part" and (t :: Part).Shape == Enum.PartType.Wedge then table.insert(schraegen, t) end
			if hx * hz > dachGross then
				df, dm = ganz(KB.roh(t))
				dStoff = t:GetAttribute(KB.STOFF) :: string?
				dachGross = hx * hz
			end
			if p.Y - hy < math.min(ID.HOCH + 1, unten + 0.12) and hx > L - 0.5 and hz > B - 0.5 then
				unten = math.min(unten, p.Y - hy)
				kanteZ = math.max(kanteZ, hz + math.abs(p.Z))
				kanteX = math.max(kanteX, hx + math.abs(p.X))
			end
		end
	end
	local schmal = art ~= "eis" and kanteZ - B < 0.61 -- das Dach steht kaum über
	if art == "blech" and tm == M.Neon then tf, tm = dunkler(wf, 0.4), M.Metal end
	if balken and art == "stein" then art = "holz" end
	HZ.art[art] = (HZ.art[art] or 0) + 1

	-- Was aus demselben Stoff ist wie Wand, Sockel oder Dach, bekommt auch dasselbe Bild
	local stoff: { [Enum.Material]: string } = {}
	local function merke(m: Enum.Material, name: string?) if name and not stoff[m] then stoff[m] = name end end
	merke(wm, wand:GetAttribute(KB.STOFF) :: string?)
	merke(tm, tStoff)
	merke(dm, dStoff)
	merke(M.Wood, bilder.holz or bilder.bretter)
	merke(M.WoodPlanks, bilder.bretter or bilder.holz)
	merke(M.Metal, bilder.tuer or bilder.schiene)
	local zahl = 0
	local seite = haus -- die Fläche, auf die gerade gemalt wird: +X nach rechts (von vorn gesehen), +Y nach oben, +Z nach draußen
	local da: { Kasten } = {}
	local function neu(g: Vector3, cf: CFrame, f: Color3, m: Enum.Material, form: Enum.PartType?): Part
		local p = Instance.new("Part")
		p.Name = "Hauszier"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		if form then p.Shape = form end
		p.Size, p.CFrame, p.Color, p.Material = g, cf, f, m
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		local s = stoff[m]
		if s then
			p.Color = ganz(KB.zeigbar(s, m, f), m) -- sonst würde helles Holz dunkler, sobald sein Bild geladen ist
			KB.auftragen(p, s)
		end
		p.Parent = ziel
		zahl += 1
		return p
	end
	-- Kasten auf der Wand: Mitte x/y, Breite, Höhe, so weit steht er vor; ab = so weit vor der Wand fängt er an. (Nichts steckt in der Wand: Neben einer
	-- Öffnung lägen sonst zwei Flächen genau aufeinander und flackerten.)
	local function k(x: number, y: number, b: number, h: number, vor: number, f: Color3, m: Enum.Material, ab: number?, rz: number?): Part
		local a = ab or 0
		return neu(Vector3.new(b, h, vor - a), seite * CFrame.new(x, y, (vor + a) / 2) * (if rz then CFrame.Angles(0, 0, rz) else CFrame.new()), f, m)
	end
	local function stange(x: number, y: number, lang: number, d: number, mitte: number, f: Color3, m: Enum.Material, steht: boolean?): Part
		return neu(Vector3.new(lang, d, d), seite * CFrame.new(x, y, mitte) * (if steht then CFrame.Angles(0, 0, PI / 2) else CFrame.new()), f, m, Enum.PartType.Cylinder)
	end
	local function auf(w: number, tief: number)
		seite = haus * CFrame.Angles(0, w, 0) * CFrame.new(0, 0, tief)
		table.clear(da)
		for i = 1, #zimmer + #umgebung do
			local t = zimmer[i] or umgebung[i - #zimmer]
			local o = seite:ToObjectSpace(t.CFrame)
			local r, u, l, g = o.RightVector, o.UpVector, o.LookVector, t.Size / 2
			local hz = math.abs(r.Z) * g.X + math.abs(u.Z) * g.Y + math.abs(l.Z) * g.Z
			if o.Z + hz < 0.02 or o.Z - hz > 0.7 then continue end
			local hx, hy = math.abs(r.X) * g.X + math.abs(u.X) * g.Y + math.abs(l.X) * g.Z, math.abs(r.Y) * g.X + math.abs(u.Y) * g.Y + math.abs(l.Y) * g.Z
			table.insert(da, { x0 = o.X - hx, x1 = o.X + hx, y0 = o.Y - hy, y1 = o.Y + hy, fremd = i > #zimmer })
		end
	end
	local function frei(x0: number, x1: number, y0: number, y1: number, nurFremd: boolean?): boolean
		for _, e in da do
			if (e.fremd or not nurFremd) and e.x0 < x1 and e.x1 > x0 and e.y0 < y1 and e.y1 > y0 then return false end
		end
		return true
	end

	local stahl, licht = Color3.fromRGB(74, 80, 88), Color3.fromRGB(255, 226, 170)
	local laden = if balken then heller(balken, 0.1) elseif art == "blech" then dunkler(wf, 0.28) elseif art == "holz" then dunkler(wf, 0.3) else tf:Lerp(Color3.fromRGB(86, 96, 92), 0.45)
	local rahmen = if balken and art == "holz" then balken elseif art == "holz" then dunkler(wf, 0.42) elseif art == "blech" then stahl else heller(tf, 0.12)
	local rm: Enum.Material = if art == "holz" then M.Wood elseif art == "blech" then M.Metal else tm

	-- Ein Fensterladen von x0 bis x1
	local function fensterladen(x0: number, x1: number, y0: number, y1: number)
		local b, h, x, y = x1 - x0, y1 - y0, (x0 + x1) / 2, (y0 + y1) / 2
		if b < 0.5 or not frei(x0, x1, y0, y1) then return end
		if art == "blech" then
			k(x, y, b, h, 0.12, dunkler(laden, 0.35), M.Metal)
			local n = if voll then 8 else 2
			for i = 1, n do k(x, y0 + (i - 0.5) * h / n, b - 0.16, h / n * 0.56, 0.2, laden, M.Metal, 0.05) end
		else
			k(x, y, b, h, 0.13, laden, M.WoodPlanks)
			if voll then
				for _, v in { -1, 1 } do k(x, y + v * (h / 2 - 0.55), b - 0.06, 0.34, 0.22, dunkler(laden, 0.22), M.Wood, 0.05) end
				k(x, y, 0.28, math.sqrt((h - 1.5) ^ 2 + (b - 0.3) ^ 2), 0.19, dunkler(laden, 0.16), M.Wood, 0.05, -math.atan2(b - 0.3, h - 1.5))
				for _, v in { -1, 1 } do k(x, y + v * (h / 2 - 0.55), b * 0.5, 0.1, 0.25, stahl, M.Metal, 0.1) end
			end
		end
	end
	-- Fenster: Öffnung von x0 bis x1, unten bis oben
	local function fenster(x0: number, x1: number, y0: number, y1: number)
		local x, b, h = (x0 + x1) / 2, x1 - x0, y1 - y0
		local w = 0.34
		if art == "stein" or art == "eis" then
			-- Gewände aus einzelnen Steinen, abwechselnd breit und schmal
			local n = if voll then 5 else 1
			for _, v in { -1, 1 } do
				for i = 1, n do
					local bb = if i % 2 == 1 then 0.5 else 0.34
					k((if v < 0 then x0 else x1) + v * bb / 2, y0 + (i - 0.5) * h / n, bb, h / n - (if n > 1 then 0.05 else 0), 0.2 + i % 2 * 0.03, heller(rahmen, z() * 0.08), rm)
				end
			end
		else
			for _, v in { -1, 1 } do k((if v < 0 then x0 else x1) + v * w / 2, (y0 + y1) / 2, w, h, 0.22, rahmen, rm) end
			if art == "blech" and voll then
				for _, v in { -1, 1 } do for i = 0, 3 do stange((if v < 0 then x0 else x1) + v * w / 2, y0 + 0.5 + i * (h - 1) / 3, 0.1, 0.17, 0.25, heller(stahl, 0.25), M.Metal).CFrame *= CFrame.Angles(0, PI / 2, 0) end end
			end
		end
		-- Sturz und Bank
		k(x, y1 + 0.215, b + 1.1, 0.42, 0.28, heller(rahmen, 0.05), rm)
		k(x, y0 - 0.135, b + 1, 0.26, 0.48, heller(rahmen, 0.1), rm)
		if art == "eis" and voll then k(x, y0 - 0.3, b + 1.06, 0.1, 0.52, Color3.fromRGB(240, 246, 252), M.Snow) end
		if voll then
			for _, v in { -1, 1 } do k(x + v * (b / 2 - 0.3), y0 - 0.58, 0.3, 0.44, 0.34, rahmen, rm) end
		end
	end

	for s, e in { { 0, B, L }, { PI, B, L }, { PI / 2, L, B }, { -PI / 2, L, B } } do
		if not weiter() then return zahl end
		local w, tief, halb = e[1], e[2], e[3]
		auf(w, tief)
		if s <= 2 then
			-- lange Seite mit der Tür
			local T, f = ID.TUER / 2, ID.FENSTER
			for _, u in { -1, 1 } do
				if not weiter() then return zahl end
				fenster(if u < 0 then -f.aussen else f.innen, if u < 0 then -f.innen else f.aussen, f.unten, ID.STURZ)
				-- Türpfosten: auf einem Fuß, mit Kopfstück
				k(u * (T + 0.22), ID.STURZ / 2, 0.4, ID.STURZ, 0.32, rahmen, rm) -- 0,02 hinter Kopfstück und Fuß, sonst lägen ihre Seiten in einer Ebene
				if voll then k(u * (T + 0.285), ID.STURZ - 0.34, 0.56, 0.5, 0.4, heller(rahmen, 0.08), rm) end
				if sockel < 0.3 and voll then k(u * (T + 0.285), 0.55, 0.56, 1.1, 0.42, dunkler(rahmen, 0.1), rm) end
				if voll then
					for i = 1, 3 do
						if art == "holz" then k(u * (T + 0.21), i * 2.1 + 0.5, 0.44, 0.12, 0.35, stahl, M.Metal)
						elseif art == "blech" then k(u * (T + 0.21), i * 2.1 + 0.5, 0.2, 0.5, 0.37, Color3.fromRGB(226, 178, 62), M.Metal)
						else k(u * (T + 0.21), i * 2.1 + 0.5, 0.43, 0.05, 0.335, dunkler(rahmen, 0.4), rm) end
					end
				end
				-- Läden links und rechts am Fenster, wo Platz ist (wo das Fallrohr hängt, nicht)
				fensterladen(if u < 0 then -f.innen + 0.52 else T + 0.5, if u < 0 then -T - 0.5 else f.innen - 0.52, f.unten + 0.1, ID.STURZ - 0.15)
			end
			k(0, ID.STURZ + 0.265, ID.TUER + 1.5, 0.52, 0.36, rahmen, rm)
			if voll and (art == "stein" or art == "eis") then k(0, ID.STURZ + 0.44, 0.9, 0.86, 0.44, heller(rahmen, 0.14), rm) end
			neu(Vector3.new(ID.TUER - 0.1, 0.06, 0.8), seite * CFrame.new(0, 0.28, -0.5), stahl, M.DiamondPlate) -- Schwelle
			-- Lampe über der Tür
			if frei(-0.7, 0.7, 9.75, 10.7) then
				k(0, 10.22, 0.72, 0.96, 0.1, stahl, M.Metal)
				k(0, 10.56, 0.96, 0.13, HZ.VOR, dunkler(stahl, 0.25), M.Metal)
				k(0, 10.2, 0.44, 0.6, 0.44, licht, M.Neon, 0.08)
				k(0, 9.86, 0.56, 0.1, 0.53, dunkler(stahl, 0.25), M.Metal)
				if voll then for _, v in { -1, 1 } do k(v * 0.25, 10.2, 0.07, 0.6, 0.5, dunkler(stahl, 0.25), M.Metal) end end
			end
			-- Rinne an der Traufe, ein Fallrohr an der Ecke beim Blickfang
			if art ~= "eis" and kanteZ < B + 2.2 then
				local rinne = if dm == M.Metal or dm == M.CorrodedMetal then dunkler(df, 0.3) else Color3.fromRGB(96, 104, 108)
				-- Steht das Dach weit vor, hängt sie davor (dort ist es fest, man stößt an). Sonst sitzt sie schmaler unter der Dachkante: nichts ragt weiter vor als HZ.VOR
				local ab, dick, hoch = kanteZ - B + 0.24, 0.52, unten + 0.3
				if schmal then ab, dick, hoch = HZ.VOR - 0.17, 0.34, unten - 0.19 end
				stange(0, hoch, kanteX * 2 - 0.1, dick, ab, rinne, M.Metal)
				if voll then for i = -2, 2 do neu(Vector3.new(0.16, if schmal then 0.38 else 0.62, if schmal then 0.38 else 0.62), seite * CFrame.new(i * (L - 1.1) / 2, hoch, ab), dunkler(rinne, 0.3), M.Metal) end end
				local ecke = (if s == 1 then -stirn else stirn) * (L - 0.5)
				if not frei(ecke - 0.35, ecke + 0.35, 0.3, 11, true) then ecke = -ecke end
				if not frei(ecke - 0.35, ecke + 0.35, 0.3, 11, true) then continue end
				if not frei(ecke - 0.27, ecke + 0.27, 3, 8) then ecke -= math.sign(ecke) * 0.57 end -- neben den Eckpfosten
				-- von der Rinne schräg an die Wand, dann gerade hinunter
				local von, nach = Vector3.new(ecke, hoch - (if schmal then 0.06 else 0.2), ab), Vector3.new(ecke, unten - 0.7, 0.34)
				local weg = nach - von
				neu(Vector3.new(weg.Magnitude + 0.2, 0.36, 0.36), seite * CFrame.lookAt((von + nach) / 2, nach) * CFrame.Angles(0, PI / 2, 0), rinne, M.Metal, Enum.PartType.Cylinder)
				stange(ecke, (unten - 0.6 + 0.3) / 2, unten - 0.9, 0.36, 0.38, rinne, M.Metal, true)
				for i = 0, if voll then 2 else 0 do k(ecke, 2.2 + i * 3, 0.52, 0.16, 0.575, dunkler(rinne, 0.3), M.Metal) end
			end
		elseif (if s == 3 then 1 else -1) == stirn then
			fenster(-ID.STIRN.halb, ID.STIRN.halb, ID.STIRN.unten, ID.STIRN.oben)
			for _, u in { -1, 1 } do fensterladen(if u < 0 then -ID.STIRN.halb - 2 else ID.STIRN.halb + 0.52, if u < 0 then -ID.STIRN.halb - 0.52 else ID.STIRN.halb + 2, ID.STIRN.unten, ID.STIRN.oben) end
		end
		-- Unter dem Dach: Leiste, darüber Zahnschnitt (Stein), Balkenköpfe (Holz) oder Winkel (Blech)
		local y = unten - 0.04
		k(0, y - 0.78, halb * 2 + (if s <= 2 then 0.42 else 0), 0.26, 0.2, rahmen, rm)
		local n = if voll then math.floor(halb * 2 / 1.7) else 0
		for i = 1, n do
			local x = (i - (n + 1) / 2) * (halb * 2 - 0.7) / math.max(1, n - 1)
			if (i == 1 or i == n) and not frei(x - 0.35, x + 0.35, y - 0.6, y) then continue end -- dort steht schon ein Eckpfosten
			local vor = if schmal and s <= 2 then 0.22 else 1 -- hinter der Rinne bleiben sie flach
			if art == "holz" then k(x, y - 0.3, 0.42, 0.56, math.min(0.46, vor), heller(rahmen, z() * 0.08), rm)
			elseif art == "blech" then k(x, y - 0.32, 0.16, 0.6, math.min(0.38, vor), rahmen, rm)
			else k(x, y - 0.3, 0.62, 0.5, math.min(0.36, vor), heller(rahmen, z() * 0.1), rm) end
		end
		if art == "eis" and voll then
			for i = 1, math.floor(halb * 1.4) do -- Eiszapfen an der Traufe
				local l = 0.5 + z() * 1.1
				local rand = (if s <= 2 then kanteZ - B else kanteX - L) - 0.14
				neu(Vector3.new(0.16, l, 0.2), seite * CFrame.new((z() - 0.5) * 2 * (halb - 0.3), unten - l / 2 + 0.03, rand) * CFrame.Angles(PI, 0, 0), Color3.fromRGB(206, 232, 250), M.Ice, Enum.PartType.Wedge)
			end
		end
		-- Ecksteine, wo das Haus noch keine Eckpfosten hat
		if (art == "stein" or art == "eis") and voll then
			for _, u in { -1, 1 } do
				if not frei(u * (halb - 0.6) - 0.5, u * (halb - 0.6) + 0.5, sockel + 0.5, 8.5) then continue end
				local m = math.floor((8.9 - sockel) / 1.05)
				for i = 1, m do
					local bb = if (i + s) % 2 == 0 then 1.25 else 0.8
					k(u * (halb + (if s <= 2 then 0.12 else 0) - bb / 2), sockel + (i - 0.5) * 1.05, bb, 0.98, 0.12 + (i % 2) * 0.01, heller(rahmen, z() * 0.12), rm)
				end
			end
		end
	end

	-- Dachschrägen: Ziegel liegen in Reihen, Blech hat stehende Falze, an den Giebeln sitzt ein Brett
	for nr, t in if voll then schraegen else {} do
		if not weiter() then return zahl end
		local g = t.Size
		local lang = math.sqrt(g.Y * g.Y + g.Z * g.Z)
		local rechts, hinauf = t.CFrame.RightVector, (t.CFrame.UpVector * g.Y - t.CFrame.LookVector * g.Z) / lang
		local normal = (t.CFrame.UpVector * g.Z + t.CFrame.LookVector * g.Y) / lang
		local cf = CFrame.fromMatrix(t.Position, rechts, normal, rechts:Cross(normal)) -- +Y steht senkrecht auf dem Dach
		local hoch = if cf.LookVector:Dot(hinauf) > 0 then -1 else 1 -- so zeigt Z bergauf
		local f, m = ganz(KB.roh(t))
		if m == M.Metal or m == M.CorrodedMetal or m == M.DiamondPlate then
			local n = math.floor(g.X / 2.2)
			for i = 1, n do neu(Vector3.new(0.14, 0.24, lang - 0.1), cf * CFrame.new((i - (n + 1) / 2) * (g.X - 0.4) / math.max(1, n - 1), 0.06, 0), dunkler(f, 0.18), m) end
		elseif m ~= M.Snow and m ~= M.LeafyGrass and m ~= M.Grass and m ~= M.Neon then
			local n = math.clamp(math.floor(lang / 1.15 + 0.5), 2, 7)
			local tiefe = lang / n
			for i = 1, n do
				local ort = ((i - 0.5) / n - 0.5) * lang
				neu(Vector3.new(g.X + 0.1 + i % 2 * 0.03, 0.2, 0.3), cf * CFrame.new(0, 0.03, hoch * (ort - tiefe / 2 + 0.16)), dunkler(f, 0.16 + z() * 0.1), m)
				for _ = 1, 3 do -- einzelne Ziegel in anderem Ton, leicht verschoben
					neu(Vector3.new(0.9 + z() * 0.5, 0.14, tiefe * 0.86), cf * CFrame.new((z() - 0.5) * (g.X - 2), 0.01 + z() * 0.03, hoch * ort), if z() < 0.5 then heller(f, 0.05 + z() * 0.1) else dunkler(f, 0.05 + z() * 0.14), m)
				end
			end
		end
		if nr <= 4 then
			for _, v in { -1, 1 } do neu(Vector3.new(0.26, 0.5, lang + 0.1), cf * CFrame.new(v * (g.X / 2 + 0.06), -0.1, 0), rahmen, rm) end
		end
	end
	return zahl
end

return HZ
