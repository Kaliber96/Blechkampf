-- Baut eine Karte aus den Maßen von Blechduell (Rechtecke mit Unter- und Oberkante) und stellt das Licht der Welt ein.
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local Bau = require(RS.Shared.Bau)
local Ku = require(script.Parent.Kulisse)

local K = {}
K.aktuell = nil :: any
K.ordner = nil :: Model?

-- Baustoffe je Welt: Boden, Wand, Kiste
local STOFF: { [string]: { Enum.Material } } = {
	hall = { Enum.Material.DiamondPlate, Enum.Material.Metal, Enum.Material.WoodPlanks },
	neon = { Enum.Material.SmoothPlastic, Enum.Material.Metal, Enum.Material.Metal },
	temple = { Enum.Material.Cobblestone, Enum.Material.Sandstone, Enum.Material.Limestone },
	moon = { Enum.Material.Slate, Enum.Material.Metal, Enum.Material.Metal },
	ice = { Enum.Material.Glacier, Enum.Material.Ice, Enum.Material.WoodPlanks },
	desert = { Enum.Material.Sand, Enum.Material.Sandstone, Enum.Material.WoodPlanks },
	lava = { Enum.Material.Basalt, Enum.Material.Rock, Enum.Material.Metal },
	port = { Enum.Material.Concrete, Enum.Material.CorrodedMetal, Enum.Material.Metal },
	sakura = { Enum.Material.Grass, Enum.Material.Wood, Enum.Material.WoodPlanks },
	cave = { Enum.Material.Rock, Enum.Material.Slate, Enum.Material.WoodPlanks },
	roof = { Enum.Material.Concrete, Enum.Material.Brick, Enum.Material.WoodPlanks },
	zmb = { Enum.Material.Concrete, Enum.Material.CorrodedMetal, Enum.Material.WoodPlanks },
}

local function block(eltern: Instance, name: string, size: Vector3, pos: Vector3, farbe: Color3, mat: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.Position = pos
	p.Color = farbe
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = eltern
	return p
end

-- Liste für Strahlen, die nur die Karte treffen sollen
function K.nurKarte(): { Instance }
	return if K.ordner then { K.ordner :: Instance } else {}
end

-- Strahl-Einstellung „nur die Karte treffen“: ein einziges Mal je Karte anlegen statt bei jedem Sichttest neu
-- (Bots prüfen die Sicht viele Male in der Sekunde)
local strahlP: RaycastParams? = nil
local strahlFuer: Instance? = nil
function K.strahlKarte(): RaycastParams
	local p = strahlP
	if not p or strahlFuer ~= K.ordner then
		local neuP = RaycastParams.new()
		neuP.FilterType = Enum.RaycastFilterType.Include
		neuP.FilterDescendantsInstances = K.nurKarte()
		strahlP, strahlFuer = neuP, K.ordner
		return neuP
	end
	return p
end

function K.abbauen()
	if K.ordner then
		K.ordner:Destroy()
		K.ordner = nil
	end
	K.aktuell = nil
end

-- Stimmung je Kartenwelt (R-0.7): Tageszeit, Farbstich, Sättigung, Kontrast, Leuchten (Bloom), Sonnenstrahlen
-- und was durch die Luft treibt (Farbe, Menge je Sekunde, Fallgeschwindigkeit, Größe).
local STIMMUNG: { [string]: any } = {
	hall = { zeit = 14, ton = "#e8eeff", satt = -0.05, kontrast = 0.08, bloom = 0.71, strahlen = 0.02, luft = { "#c8d4ee", 10, 0.6, 0.12 } },
	neon = { zeit = 0, ton = "#e6d8ff", satt = 0.25, kontrast = 0.15, bloom = 1.02, strahlen = 0, luft = { "#ff5cf0", 8, -0.8, 0.14 } },
	temple = { zeit = 16.5, ton = "#ffe9c4", satt = 0.08, kontrast = 0.1, bloom = 0.71, strahlen = 0.12, luft = { "#ffe2a0", 12, 0.5, 0.12 } },
	moon = { zeit = 0, ton = "#d6e2ff", satt = -0.2, kontrast = 0.18, bloom = 0.76, strahlen = 0, luft = { "#e8eeff", 5, 0.2, 0.1 } },
	ice = { zeit = 10.5, ton = "#dff2ff", satt = -0.1, kontrast = 0.05, bloom = 0.80, strahlen = 0.05, luft = { "#ffffff", 70, 6, 0.22 } },
	desert = { zeit = 13, ton = "#ffe6b8", satt = 0.1, kontrast = 0.1, bloom = 0.71, strahlen = 0.16, luft = { "#e8c98a", 22, 1.2, 0.16 } },
	lava = { zeit = 19.2, ton = "#ffc9a8", satt = 0.2, kontrast = 0.2, bloom = 0.94, strahlen = 0.04, luft = { "#ff7a2a", 30, -3, 0.18 } },
	port = { zeit = 7.2, ton = "#dfe9f0", satt = -0.12, kontrast = 0.06, bloom = 0.66, strahlen = 0.1, luft = { "#cfd8e0", 8, 0.8, 0.12 } },
	sakura = { zeit = 15.5, ton = "#ffe4ee", satt = 0.15, kontrast = 0.04, bloom = 0.76, strahlen = 0.1, luft = { "#ffb7d2", 40, 2.2, 0.26 } },
	cave = { zeit = 0, ton = "#d8ffe9", satt = -0.05, kontrast = 0.16, bloom = 0.85, strahlen = 0, luft = { "#7dffc0", 10, -0.5, 0.14 } },
	roof = { zeit = 18.4, ton = "#ffd9c2", satt = 0.12, kontrast = 0.1, bloom = 0.76, strahlen = 0.14, luft = { "#ffd0a0", 6, 0.4, 0.1 } },
	zmb = { zeit = 0, ton = "#cfe6cf", satt = -0.3, kontrast = 0.22, bloom = 0.71, strahlen = 0, luft = { "#9ad08a", 14, 0.5, 0.16 } },
}
K.STIMMUNG = STIMMUNG

local function effekt(klasse: string): any
	local e = Lighting:FindFirstChildOfClass(klasse) or Instance.new(klasse)
	e.Parent = Lighting
	return e
end

local function licht(th: any, welt: string?)
	local hemi = Bau.farbe(th.hemi[1])
	local sm = STIMMUNG[welt or "hall"] or STIMMUNG.hall
	-- In echtem Studio abgestimmt (22.12.): Die Sonne steht immer über dem Horizont (ab 18 Uhr ist sie weg und alles wird schwarz),
	-- Metall spiegelt den Himmel (Environment…), nachts hellt die Belichtung auf.
	Lighting.ClockTime = if th.night then 0 else if sm.zeit == 0 then 14 else math.clamp(sm.zeit, 6.6, 17.7)
	Lighting.GeographicLatitude = 35
	Lighting.Brightness = if th.night then 2 else 3
	Lighting.Ambient = if th.night then hemi:Lerp(Color3.fromRGB(170, 170, 185), 0.6) else hemi:Lerp(Color3.new(0, 0, 0), 0.5)
	Lighting.OutdoorAmbient = if th.night then Lighting.Ambient else hemi:Lerp(Color3.new(0, 0, 0), 0.4)
	Lighting.EnvironmentDiffuseScale = if th.night then 0.1 else 0.7 -- nachts ist der Himmel schwarz und nähme nur Licht weg
	Lighting.EnvironmentSpecularScale = 1
	Lighting.ColorShift_Top = Bau.farbe(th.sun[1])
	Lighting.FogColor = Bau.farbe(th.fog)
	Lighting.FogStart = th.fn[1] * 8
	Lighting.FogEnd = th.fn[2] * 10
	Lighting.ExposureCompensation = if th.night then 0.85 else 0.25
	local at: Atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	at.Parent = Lighting
	at.Density = 0.28
	at.Offset = 0.1
	at.Color = Bau.farbe(th.sky[2])
	at.Decay = Bau.farbe(th.fog)
	at.Glare = 0
	at.Haze = if th.night then 1.2 else 0.6
	local cc: ColorCorrectionEffect = effekt("ColorCorrectionEffect")
	cc.TintColor = Bau.farbe(sm.ton)
	cc.Saturation = sm.satt
	cc.Contrast = sm.kontrast
	cc.Brightness = 0
	local bl: BloomEffect = effekt("BloomEffect")
	-- Die Schwelle 1,6 lässt nur Leuchtteile glühen – mit 0,9 überstrahlen auch helle Wände und Roboter (in Studio verglichen).
	-- Achtung beim Ansehen: Die ersten Sekunden zeigt Roblox eine niedrige Grafikstufe ganz ohne Schein, im Bearbeiten-Modus auch später.
	bl.Intensity = sm.bloom
	bl.Size = 28
	bl.Threshold = 1.6
	local sr: SunRaysEffect = effekt("SunRaysEffect")
	sr.Intensity = if th.night then 0 else sm.strahlen
	sr.Spread = 0.6
	sr.Enabled = sr.Intensity > 0
end

-- Zierde: nur zum Ansehen – niemand stößt daran, keine Kugel und kein Bot bemerkt sie
local function zier(eltern: Instance, name: string, size: Vector3, pos: Vector3, farbe: Color3, mat: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Position = pos
	p.Color = farbe
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = eltern
	return p
end

-- Wandschmuck: Platten, Lüfter, Warnstreifen und Gesimse an den Außenseiten der Wände.
-- Alles ist Zierde (nichts stößt an, keine Kugel und kein Bot bemerkt es) und ragt höchstens 0,4 Studs aus der Wand.
local TECHWELT = { hall = true, neon = true, moon = true, port = true, zmb = true }
local SCHMUCKMAX = 900 -- Teile je Karte, damit große Karten nicht ruckeln
local schmuckZahl = 0

-- Teil in der Seitenlage: u = entlang der Wand, y = Höhe, aus = Abstand von der Wandfläche, Maße (Länge, Höhe, Dicke)
local function seitenteil(eltern: Instance, name: string, basis: CFrame, u: number, y: number, laenge: number, hoehe: number, dicke: number, aus: number, farbe: Color3, mat: Enum.Material, drehung: number?): Part
	local p = zier(eltern, name, Vector3.new(laenge, hoehe, dicke), Vector3.new(), farbe, mat)
	p.CFrame = basis * CFrame.new(u, y, aus + dicke / 2) * CFrame.Angles(0, 0, drehung or 0)
	schmuckZahl += 1
	return p
end

local function wandSchmuck(eltern: Instance, p: { number }, farbe: Color3, mat: Enum.Material, akz: Color3, tech: boolean, W: number, H: number)
	local h0, h1 = p[5], p[6]
	local hoch = h1 - h0
	local mx, mz = p[1] + p[3] / 2 - W / 2, p[2] + p[4] / 2 - H / 2
	local dunkel = farbe:Lerp(Color3.new(0, 0, 0), 0.45)
	local hell = farbe:Lerp(Color3.new(1, 1, 1), 0.3)
	local gelb = Color3.fromRGB(232, 188, 44)
	-- vier Seiten: Mitte, Drehung (örtliches +Z zeigt nach außen), Länge
	local seiten = {
		{ Vector3.new(mx, 0, mz + p[4] / 2), 0, p[3] },
		{ Vector3.new(mx, 0, mz - p[4] / 2), math.pi, p[3] },
		{ Vector3.new(mx + p[3] / 2, 0, mz), math.pi / 2, p[4] },
		{ Vector3.new(mx - p[3] / 2, 0, mz), -math.pi / 2, p[4] },
	}
	for _, s in seiten do
		local L = s[3] :: number
		if L >= 3.5 and schmuckZahl < SCHMUCKMAX then
			local basis = CFrame.new(s[1] :: Vector3) * CFrame.Angles(0, s[2] :: number, 0)
			local n = math.clamp(math.floor(L / 8), 1, 5)
			local mb = L / n
			-- Sockel und Kopfleiste
			seitenteil(eltern, "Sockel", basis, 0, h0 + 0.5, L, 1, 0.3, 0, dunkel, mat)
			seitenteil(eltern, "Kopfleiste", basis, 0, h1 - 0.25, L, 0.5, 0.4, 0, dunkel, mat)
			seitenteil(eltern, "Leuchtlinie", basis, 0, h1 - 0.7, L, 0.12, 0.1, 0, akz, Enum.Material.Neon)
			if tech then
				-- Warnstreifen auf dem Sockel
				local zahl = math.min(math.floor(L / 4), 6)
				local schritt = L / zahl
				for k = 1, zahl do
					seitenteil(eltern, "Warnstreifen", basis, -L / 2 + (k - 0.5) * schritt, h0 + 0.5, schritt * 0.45, 0.7, 0.08, 0.3, gelb, Enum.Material.SmoothPlastic)
				end

				-- Felder: Platte, Fugen, abwechselnd Lüfter und Kreuzstrebe
				local ph = math.max(1.5, hoch - 3.6)
				local py = h0 + 1.3 + ph / 2
				for k = 1, n do
					local mu = -L / 2 + (k - 0.5) * mb
					local pb = math.max(1, mb - 0.7)
					seitenteil(eltern, "Platte", basis, mu, py, pb, ph, 0.14, 0, hell, mat)
					if k < n then seitenteil(eltern, "Fuge", basis, mu + mb / 2, py, 0.18, ph, 0.2, 0, dunkel, mat) end
					local art = k % 3
					if art == 2 then
						-- Lüfter: dunkle Öffnung mit Lamellen
						local vb, vh = pb * 0.55, math.min(ph * 0.4, 2.2)
						seitenteil(eltern, "Lueftung", basis, mu, py, vb, vh, 0.1, 0.12, Color3.fromRGB(14, 16, 20), Enum.Material.SmoothPlastic)
						for l = 1, 2 do
							seitenteil(eltern, "Lamelle", basis, mu, py - vh / 2 + l * vh / 3, vb, 0.09, 0.14, 0.2, Color3.fromRGB(60, 64, 72), Enum.Material.Metal)
						end
					elseif art == 0 then
						-- Kreuzstrebe
						local lang = math.sqrt(pb * pb + ph * ph) - 0.4
						local w = math.atan(ph / pb)
						seitenteil(eltern, "Strebe", basis, mu, py, lang, 0.2, 0.1, 0.14, dunkel, mat, w)
						seitenteil(eltern, "Strebe", basis, mu, py, lang, 0.2, 0.1, 0.14, dunkel, mat, -w)
					else
						-- Nabe mit vier Schrauben
						seitenteil(eltern, "Nabe", basis, mu, py, 0.9, 0.9, 0.12, 0.14, dunkel, Enum.Material.Metal)
					end
				end
			else
				-- Steinwand: Wandpfeiler und Zierband
				local band = farbe:Lerp(akz, 0.35)
				seitenteil(eltern, "Zierband", basis, 0, h0 + hoch * 0.62, L, 0.35, 0.12, 0, band, mat)
				seitenteil(eltern, "Gesims", basis, 0, h1 - 0.9, L, 0.35, 0.3, 0, hell, mat)
				for k = 0, n do
					seitenteil(eltern, "Pfeiler", basis, -L / 2 + k * mb, h0 + hoch / 2, 0.8, math.max(1, hoch - 1.6), 0.2, 0.12, hell, mat)
				end
			end
		end
	end
end

-- ---------- Wegenetz für Bots und Zombies ----------
-- Die Karte wird in Felder von 1,5 Studs geteilt. Ein Feld ist „zu“, wenn dort ein Hindernis steht (mit dem halben Roboter als Rand).
-- Für jedes Ziel wird einmal ausgerechnet, wie weit es von jedem Feld aus ist (Abstandsfeld); alle Verfolger desselben Ziels teilen es sich.
local ZELLE = 1.5
local RAND = 1.6 -- halbe Roboterbreite (1,3) plus etwas Luft
K.netz = nil :: any

local function netzBauen(m: any)
	local nx, nz = math.ceil(m.w / ZELLE), math.ceil(m.h / ZELLE)
	local zu: { boolean } = table.create(nx * nz, false)
	local hind: { { number } } = {} -- Hindernisse mit Rand: x0, x1, z0, z1 (Kartenmitte = 0/0)
	-- Rand der Karte
	for iz = 0, nz - 1 do
		for ix = 0, nx - 1 do
			local cx, cz = (ix + 0.5) * ZELLE, (iz + 0.5) * ZELLE
			if cx < RAND or cz < RAND or cx > m.w - RAND or cz > m.h - RAND then zu[iz * nx + ix + 1] = true end
		end
	end
	for _, p in m.parts do
		-- Hindernis für Läufer: reicht in Körperhöhe (unter 5,2 Studs) und ist höher als eine Stufe
		if p[5] < 5.2 and p[6] > 0.6 and p[6] - p[5] > 0.05 and p[3] > 0.05 and p[4] > 0.05 then
			local x0 = math.max(0, math.floor((p[1] - RAND) / ZELLE - 0.5) + 1)
			local x1 = math.min(nx - 1, math.ceil((p[1] + p[3] + RAND) / ZELLE - 0.5) - 1)
			local z0 = math.max(0, math.floor((p[2] - RAND) / ZELLE - 0.5) + 1)
			local z1 = math.min(nz - 1, math.ceil((p[2] + p[4] + RAND) / ZELLE - 0.5) - 1)
			for iz = z0, z1 do
				for ix = x0, x1 do
					zu[iz * nx + ix + 1] = true
				end
			end
			table.insert(hind, { p[1] - RAND - m.w / 2, p[1] + p[3] + RAND - m.w / 2, p[2] - RAND - m.h / 2, p[2] + p[4] + RAND - m.h / 2 })
		end
	end
	K.netz = { nx = nx, nz = nz, zu = zu, hind = hind, w = m.w, h = m.h, felder = {} :: { [number]: any }, zahl = 0 }
end

-- Hauptgebiet: das größte zusammenhängende Stück freier Felder. Manche Karten haben abgeschlossene Ecken (ein Haus ohne Tür, in das
-- man nur durchs Fenster springt): Wer dort als Bot startet, findet nie heraus und läuft an der Wand hin und her. Startpunkte,
-- Streifziele und Fundstellen liegen deshalb nur im Hauptgebiet. Wird beim ersten Gebrauch gerechnet und gilt, bis sich das Netz ändert.
local function hauptgebiet(n: any): { boolean }
	if n.haupt then return n.haupt end
	local nx: number, nz: number, zu: { boolean } = n.nx, n.nz, n.zu
	local marke: { number } = table.create(nx * nz, 0)
	local schlange: { number } = table.create(256, 0)
	local bestNr, bestZahl, nr = 0, 0, 0
	for start = 1, nx * nz do
		if not zu[start] and marke[start] == 0 then
			nr += 1
			marke[start] = nr
			schlange[1] = start
			local kopf, ende = 1, 1
			while kopf <= ende do
				local c = schlange[kopf]
				kopf += 1
				local ix = (c - 1) % nx
				if ix > 0 and marke[c - 1] == 0 and not zu[c - 1] then
					marke[c - 1] = nr
					ende += 1
					schlange[ende] = c - 1
				end
				if ix < nx - 1 and marke[c + 1] == 0 and not zu[c + 1] then
					marke[c + 1] = nr
					ende += 1
					schlange[ende] = c + 1
				end
				if c > nx and marke[c - nx] == 0 and not zu[c - nx] then
					marke[c - nx] = nr
					ende += 1
					schlange[ende] = c - nx
				end
				if c <= nx * (nz - 1) and marke[c + nx] == 0 and not zu[c + nx] then
					marke[c + nx] = nr
					ende += 1
					schlange[ende] = c + nx
				end
			end
			if ende > bestZahl then bestNr, bestZahl = nr, ende end
		end
	end
	local haupt: { boolean } = table.create(nx * nz, false)
	for c = 1, nx * nz do
		if marke[c] == bestNr and bestNr > 0 then haupt[c] = true end
	end
	n.haupt = haupt
	return haupt
end

-- Feld-Nummer zu einem Punkt (Kartenmitte = 0/0); liegt der Punkt in einem Hindernis, das nächste freie Feld im Umkreis
local function feldNr(n: any, pos: Vector3): number?
	local ix = math.clamp(math.floor((pos.X + n.w / 2) / ZELLE), 0, n.nx - 1)
	local iz = math.clamp(math.floor((pos.Z + n.h / 2) / ZELLE), 0, n.nz - 1)
	if not n.zu[iz * n.nx + ix + 1] then return iz * n.nx + ix + 1 end
	for r = 1, 6 do
		local best, bd = nil, 1e9
		for dz = -r, r do
			for dx = -r, r do
				if math.max(math.abs(dx), math.abs(dz)) == r then
					local x, z = ix + dx, iz + dz
					if x >= 0 and z >= 0 and x < n.nx and z < n.nz and not n.zu[z * n.nx + x + 1] then
						local d = dx * dx + dz * dz
						if d < bd then best, bd = z * n.nx + x + 1, d end
					end
				end
			end
		end
		if best then return best end
	end
	return nil
end

local function feldMitte(n: any, nr: number): Vector3
	local ix, iz = (nr - 1) % n.nx, math.floor((nr - 1) / n.nx)
	return Vector3.new((ix + 0.5) * ZELLE - n.w / 2, 0, (iz + 0.5) * ZELLE - n.h / 2)
end

-- Ist die gerade Linie zwischen zwei Punkten für einen Läufer frei? Genau gerechnet: Die Linie darf kein Hindernis (mit Rand) schneiden
-- und nicht aus der Karte führen. schrumpf: so viel weniger Rand (die Luft um den Roboter) – mit RAND - 1.35 zählt nur noch die Körperbreite.
-- Mit schrumpf über 0 (nur Roboter in normaler Größe) gilt außerdem: Steht der Läufer schon näher an einem Hindernis (die Figur darf bis 1,3 heran), zählt dort sein jetziger Abstand –
-- die Linie ist frei, solange sie ihm nicht noch näher kommt. Sonst galt sein eigener Standort als blockiert: Er bekam nur das Nachbarfeld als Ziel
-- (1 Stud), lief darüber hinaus und pendelte (Raketenfeld bei 31/-106, 0,01 Studs vor einer Mauer).
function K.geradeFrei(a: Vector3, b: Vector3, schrumpf: number?): boolean
	local n = K.netz
	if not n then return true end
	local s = schrumpf or 0
	local gx, gz = n.w / 2 - RAND + s, n.h / 2 - RAND + s
	if math.abs(b.X) > gx or math.abs(b.Z) > gz then return false end
	local ax, az = a.X, a.Z
	local dx, dz = b.X - ax, b.Z - az
	for _, h in n.hind :: { { number } } do
		local t0, t1 = 0, 1
		local ok = true
		local h1, h2, h3, h4 = h[1] + s, h[2] - s, h[3] + s, h[4] - s
		if s > 0 and ax > h1 and ax < h2 and az > h3 and az < h4 then
			local rx1, rx2, rz1, rz2 = h[1] + RAND, h[2] - RAND, h[3] + RAND, h[4] - RAND
			local nah = math.max(rx1 - ax, ax - rx2, rz1 - az, az - rz2, 0) - 0.02
			if nah > 0 then h1, h2, h3, h4 = rx1 - nah, rx2 + nah, rz1 - nah, rz2 + nah end
		end
		if math.abs(dx) < 1e-9 then
			if ax <= h1 or ax >= h2 then ok = false end
		else
			local ta, tb = (h1 - ax) / dx, (h2 - ax) / dx
			if ta > tb then ta, tb = tb, ta end
			t0, t1 = math.max(t0, ta), math.min(t1, tb)
		end
		if ok then
			if math.abs(dz) < 1e-9 then
				if az <= h3 or az >= h4 then ok = false end
			else
				local ta, tb = (h3 - az) / dz, (h4 - az) / dz
				if ta > tb then ta, tb = tb, ta end
				t0, t1 = math.max(t0, ta), math.min(t1, tb)
			end
		end
		-- geschnitten, wenn ein echtes Stück der Linie im Hindernis liegt
		if ok and t1 - t0 > 1e-6 then return false end
	end
	return true
end

-- Ein Rechteck (Kartenmitte = 0/0) nachträglich sperren, z. B. für ein Bauwerk. Gibt die Liste zurück, mit der K.freigeben es wieder öffnet.
function K.sperren(x0: number, x1: number, z0: number, z1: number): any
	local n = K.netz
	if not n then return nil end
	local zellen = {}
	local a0 = math.max(0, math.floor((x0 - RAND + n.w / 2) / ZELLE - 0.5) + 1)
	local a1 = math.min(n.nx - 1, math.ceil((x1 + RAND + n.w / 2) / ZELLE - 0.5) - 1)
	local b0 = math.max(0, math.floor((z0 - RAND + n.h / 2) / ZELLE - 0.5) + 1)
	local b1 = math.min(n.nz - 1, math.ceil((z1 + RAND + n.h / 2) / ZELLE - 0.5) - 1)
	for iz = b0, b1 do
		for ix = a0, a1 do
			local c = iz * n.nx + ix + 1
			if not n.zu[c] then
				n.zu[c] = true
				table.insert(zellen, c)
			end
		end
	end
	local h = { x0 - RAND, x1 + RAND, z0 - RAND, z1 + RAND }
	table.insert(n.hind, h)
	n.felder, n.zahl = {}, 0
	n.haupt = nil
	return { zellen = zellen, h = h, netz = n }
end

function K.freigeben(s: any)
	local n = K.netz
	if not s or not n or s.netz ~= n then return end
	for _, c in s.zellen do n.zu[c] = false end
	local i = table.find(n.hind, s.h)
	if i then table.remove(n.hind, i) end
	n.felder, n.zahl = {}, 0
	n.haupt = nil
end

-- Liegt der Punkt (Kartenmitte = 0/0) im Hauptgebiet der Karte – kommt ein Läufer von dort also überallhin?
-- Ein Punkt in einem Hindernis zählt wie das nächste freie Feld daneben.
function K.erreichbar(x: number, z: number): boolean
	local n = K.netz
	if not n then return true end
	local c = feldNr(n, Vector3.new(x, 0, z))
	if not c then return false end
	return hauptgebiet(n)[c] == true
end

-- Wo endet der Weg zu diesem Ziel? Die Mitte des Zielfelds; steckt das Ziel in einem Hindernis, die Mitte des nächsten freien Felds daneben.
function K.endpunkt(ziel: Vector3): Vector3?
	local n = K.netz
	if not n then return nil end
	local c = feldNr(n, ziel)
	return if c then feldMitte(n, c) else nil
end

-- Abstandsfeld zu einem Ziel (in Feldern, von jedem erreichbaren Feld aus). Wird kurz aufgehoben.
function K.feld(ziel: Vector3): any
	local n = K.netz
	if not n then return nil end
	local start = feldNr(n, ziel)
	if not start then return nil end
	local jetzt = os.clock()
	local alt = n.felder[start]
	-- Das Feld zu genau diesem Zielfeld stimmt, solange sich die Karte nicht ändert (K.sperren/K.freigeben leeren den Vorrat):
	-- 30 s behalten statt alle 4 s die ganze Karte neu durchzurechnen (auf dem Raketenfeld 53.000 Felder je Rechnung)
	if alt and jetzt - alt.zeit < 30 then return alt end
	-- Hat sich das Ziel nur ein, zwei Felder weit bewegt, reicht das Feld vom Nachbarn noch ein Weilchen (spart die Neuberechnung bei jedem Schritt)
	local nxz = n.nx
	local sx = (start - 1) % nxz
	for dz = -2, 2 do
		for dx = -2, 2 do
			if sx + dx >= 0 and sx + dx < nxz then
				local nb = n.felder[start + dz * nxz + dx]
				if nb and jetzt - nb.zeit < 1.5 then return nb end
			end
		end
	end
	local nx: number, nz: number, zu: { boolean } = n.nx, n.nz, n.zu
	local d: { number } = table.create(nx * nz, -1)
	local schlange: { number } = table.create(256, 0)
	d[start] = 0
	schlange[1] = start
	local kopf, ende = 1, 1
	while kopf <= ende do
		local c = schlange[kopf]
		kopf += 1
		local dc = d[c] + 1
		local ix = (c - 1) % nx
		if ix > 0 and d[c - 1] < 0 and not zu[c - 1] then
			d[c - 1] = dc
			ende += 1
			schlange[ende] = c - 1
		end
		if ix < nx - 1 and d[c + 1] < 0 and not zu[c + 1] then
			d[c + 1] = dc
			ende += 1
			schlange[ende] = c + 1
		end
		if c > nx and d[c - nx] < 0 and not zu[c - nx] then
			d[c - nx] = dc
			ende += 1
			schlange[ende] = c - nx
		end
		if c <= nx * (nz - 1) and d[c + nx] < 0 and not zu[c + nx] then
			d[c + nx] = dc
			ende += 1
			schlange[ende] = c + nx
		end
	end
	-- Höchstens 24 Felder aufheben (die ältesten fliegen raus)
	if n.zahl >= 24 then
		for k, f in n.felder do
			if jetzt - f.zeit >= 4 then
				n.felder[k] = nil
				n.zahl -= 1
			end
		end
		if n.zahl >= 24 then
			n.felder = {}
			n.zahl = 0
		end
	end
	local f = { d = d, zeit = jetzt, ziel = start }
	if n.felder[start] == nil then n.zahl += 1 end -- zählt nur, was wirklich neu dazukommt (das Aufräumen oben kann den alten Eintrag schon entfernt haben)
	n.felder[start] = f
	return f
end

-- Nächster Punkt auf dem Weg zum Ziel des Feldes: so weit voraus wie die gerade Linie frei ist.
-- Gibt nil zurück, wenn es keinen Weg gibt; gibt am Ziel den Zielpunkt zurück. Zweiter Wert: Weglänge in Studs.
function K.wegpunkt(f: any, von: Vector3, halb: number?): (Vector3?, number)
	local n = K.netz
	if not n or not f then return nil, 0 end
	local c = feldNr(n, von)
	if not c or f.d[c] < 0 then return nil, 0 end
	local nx, nz, d = n.nx, n.nz, f.d
	local laenge = d[c] * ZELLE
	local best = if n.zu[math.clamp(math.floor((von.Z + n.h / 2) / ZELLE), 0, nz - 1) * nx + math.clamp(math.floor((von.X + n.w / 2) / ZELLE), 0, nx - 1) + 1] then feldMitte(n, c) else nil
	-- Steht der Läufer in einem gesperrten Feld (am Rand eines Hindernisses – dort darf er stehen, gesperrt ist mit Luft), schaut er vom freien
	-- Feld daneben aus weiter: Von seinem eigenen Ort aus schneidet jede Linie den Rand, in dem er steht. Er bekam nur die Mitte des freien Felds
	-- als Ziel, lief bei jedem Denkschritt (2 Studs) darüber hinaus ins gesperrte Feld gegenüber und pendelte für immer (Raketenfeld bei 176/42).
	-- Ein Punkt weiter vorn gilt aber nur, wenn auch die Linie von seinem eigenen Ort aus mit Körperbreite frei ist – sonst lief er
	-- an Mauerecken entlang (ohne diese Bedingung 1.200 Anstöße statt 2 an der Werkbank).
	local blick = if best and Vector3.new(best.X - von.X, 0, best.Z - von.Z).Magnitude < 2.5 then best else nil
	-- Körperbreite: halb = halbe Breite des Läufers (Roboter 1,3; Zombie-Koloss 1,95). Ab 1,6 gilt der volle Rand wie zuvor.
	local koerper = RAND - math.clamp(halb or 1.3, 1.35, RAND)
	for _ = 1, 28 do
		local dc = d[c]
		if dc == 0 then break end
		local ix = (c - 1) % nx
		local nxt = c
		if ix > 0 and d[c - 1] >= 0 and d[c - 1] < dc then nxt = c - 1
		elseif ix < nx - 1 and d[c + 1] >= 0 and d[c + 1] < dc then nxt = c + 1
		elseif c > nx and d[c - nx] >= 0 and d[c - nx] < dc then nxt = c - nx
		elseif c <= nx * (nz - 1) and d[c + nx] >= 0 and d[c + nx] < dc then nxt = c + nx end
		if nxt == c then break end
		c = nxt
		local m = feldMitte(n, c)
		local frei = if blick then K.geradeFrei(blick, m) and K.geradeFrei(von, m, koerper) else K.geradeFrei(von, m)
		if best == nil or frei then best = m else break end
	end
	return best or feldMitte(n, c), laenge
end

-- Karte Nr. nr (1 … #D.KARTEN) aufbauen
-- Licht und Luft einer Kartenwelt einstellen, ohne eine Karte zu bauen (die Lobby borgt sich „roof“)
function K.stimmungSetzen(welt: string)
	local th = D.WELTEN[welt]
	if th then licht(th, welt) end
end

-- sanft (Klassik, zwischen zwei Runden): Boden, Mauern und Wände stehen sofort, die Zierde (der größte Teil der Karte)
-- kommt danach in Häppchen ins Spiel – so müssen die Geräte der Spieler nicht alles in einem Augenblick laden.
local HAPPEN = 60 -- Zierteile je Bild
function K.bauen(nr: number, karte: any?, sanft: boolean?)
	K.abbauen()
	local m = karte or D.KARTEN[nr] or D.KARTEN[1]
	-- Karten aus der Liste werden größer (Raketenfeld nicht – es hat sein eigenes Maß)
	if not karte then m = Ku.vergroessern(m, if m.big then Ku.FAKTOR_GROSS else Ku.FAKTOR_NORMAL) end
	local th = D.WELTEN[m.th] or D.WELTEN.hall
	local st = STOFF[m.th] or STOFF.hall
	local ord = Instance.new("Model")
	ord.Name = "Karte"
	local W, H = m.w, m.h
	local fc, wc = th.fc, th.wc

	-- Nachts verschluckt eine dunkle Farbe jedes Licht (in Studio gesehen: schwarzer Boden) – Boden und Mauer bekommen eine Mindesthelligkeit
	local function nachtfarbe(f: Color3, mindest: number): Color3
		if not th.night then return f end
		local h, s, v = f:ToHSV()
		return if v >= mindest then f else Color3.fromHSV(h, s * 0.5, mindest)
	end
	local bodenfarbe = nachtfarbe(Bau.farbe(fc[1]), 0.5)
	block(ord, "Boden", Vector3.new(W + 60, 4, H + 60), Vector3.new(0, -2, 0), bodenfarbe, st[1])
	-- Leuchtstreifen am Rand und in der Mitte (Akzentfarbe der Welt)
	local akz = Bau.farbe(fc[3])
	for _, z in { -H / 2 + 0.5, 0, H / 2 - 0.5 } do
		local s = block(ord, "Streifen", Vector3.new(W, 0.1, 0.5), Vector3.new(0, 0.03, z), akz, Enum.Material.Neon)
		s.CanCollide = false
		s.CanQuery = false
		Ku.hof(ord, s, 0.5, 0.85)
	end
	-- Bodenfugen (höchstens 24 je Richtung)
	local deko = Instance.new("Model")
	deko.Name = "Zierde"
	deko.Parent = ord
	local fuge = bodenfarbe:Lerp(Color3.new(0, 0, 0), 0.35)
	local abst = math.max(20, math.ceil(math.max(W, H) / 24))
	for x = -W / 2 + abst, W / 2 - 1, abst do zier(deko, "Fuge", Vector3.new(0.25, 0.06, H), Vector3.new(x, 0.02, 0), fuge, Enum.Material.SmoothPlastic) end
	for z = -H / 2 + abst, H / 2 - 1, abst do zier(deko, "Fuge", Vector3.new(W, 0.06, 0.25), Vector3.new(0, 0.02, z), fuge, Enum.Material.SmoothPlastic) end
	-- Außenmauer und unsichtbare Sperre darüber (niemand springt hinaus)
	local mauer = nachtfarbe(Bau.farbe(wc[1]):Lerp(Color3.new(0, 0, 0), 0.25), 0.48)
	for _, r in { { 0, -H / 2 - 1.5, W + 6, 3 }, { 0, H / 2 + 1.5, W + 6, 3 }, { -W / 2 - 1.5, 0, 3, H }, { W / 2 + 1.5, 0, 3, H } } do
		block(ord, "Mauer", Vector3.new(r[3], 14, r[4]), Vector3.new(r[1], 7, r[2]), mauer, st[2])
		local sp = block(ord, "Sperre", Vector3.new(r[3], 60, r[4]), Vector3.new(r[1], 44, r[2]), mauer, Enum.Material.SmoothPlastic)
		sp.Transparency = 1
		sp.CanQuery = false
		-- Mauerkrone, Leuchtband und Sockel (ragen nur nach außen und oben, nie ins Spielfeld)
		zier(deko, "Mauerkrone", Vector3.new(r[3] + 0.6, 0.8, r[4] + 0.6), Vector3.new(r[1], 14.4, r[2]), mauer:Lerp(Color3.new(0, 0, 0), 0.3), st[2])
		local ml = zier(deko, "Mauerlicht", Vector3.new(r[3] + 0.1, 0.3, r[4] + 0.1), Vector3.new(r[1], 11, r[2]), akz, Enum.Material.Neon)
		Ku.hof(deko, ml, 0.5, 0.8)
	end
	-- Pfeiler in den vier Ecken mit Leuchtkopf
	for _, e in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local x, z = e[1] * (W / 2 + 2), e[2] * (H / 2 + 2)
		zier(deko, "Pfeiler", Vector3.new(4, 18, 4), Vector3.new(x, 9, z), mauer:Lerp(Color3.new(0, 0, 0), 0.2), st[2])
		local kopf = zier(deko, "Pfeilerlicht", Vector3.new(2.4, 1.2, 2.4), Vector3.new(x, 18.6, z), akz, Enum.Material.Neon)
		Ku.hof(deko, kopf, 1.6, 0.8)
		Ku.hof(deko, kopf, 4, 0.93)
		local pl = Instance.new("PointLight")
		pl.Color = akz
		pl.Range = 40
		pl.Brightness = if th.night then 1.4 else 0.4
		pl.Shadows = false
		pl.Parent = kopf
	end
	schmuckZahl = 0
	for i, p in m.parts do
		local h0, h1 = p[5], p[6]
		local hoch = h1 - h0
		if hoch > 0.05 and p[3] > 0.05 and p[4] > 0.05 and p[7] then
			Ku.form(ord, deko, p, W, H, akz, i)
		elseif hoch > 0.05 and p[3] > 0.05 and p[4] > 0.05 then
			local kiste = h1 <= 4.8 and h0 == 0
			local turm = h1 >= 14
			local farbe = if kiste then Bau.farbe(wc[3]):Lerp(Color3.fromRGB(120, 84, 48), 0.55) elseif turm then Bau.farbe(wc[1]):Lerp(Color3.new(0, 0, 0), 0.15) else Bau.farbe(wc[(i % 2) + 1])
			local b = block(ord, if kiste then "Kiste" else "Wand", Vector3.new(p[3], hoch, p[4]),
				Vector3.new(p[1] + p[3] / 2 - W / 2, (h0 + h1) / 2, p[2] + p[4] / 2 - H / 2), farbe, if kiste then st[3] else st[2])
			if not kiste and h0 == 0 and hoch > 6 then
				-- Deckplatte: schmale Mauern leuchten ganz, breite nur an der Kante (Leuchtlinie im Wandschmuck) – große Leuchtflächen blenden
				local breit = p[3] > 3 and p[4] > 3
				local k = block(ord, "Kante", Vector3.new(p[3] + 0.1, 0.25, p[4] + 0.1), b.Position + Vector3.new(0, hoch / 2 + 0.12, 0),
					if breit then akz:Lerp(Color3.fromRGB(40, 44, 54), 0.75) else akz, if breit then Enum.Material.Metal else Enum.Material.Neon)
				k.CanCollide = false
				k.CanQuery = false
				if not breit then Ku.hof(deko, k, 0.35, 0.9) end
			end
			if not kiste and h0 == 0 and hoch > 3 then
				wandSchmuck(deko, p, farbe, st[2], akz, TECHWELT[m.th] == true, W, H)
			end
			if kiste then
				-- Deckel und zwei Bänder (liegen auf der Kiste, ragen nicht über die Seiten)
				local dunkel = farbe:Lerp(Color3.new(0, 0, 0), 0.4)
				zier(deko, "Kistendeckel", Vector3.new(p[3], 0.12, p[4]), b.Position + Vector3.new(0, hoch / 2 + 0.06, 0), dunkel, st[3])
				zier(deko, "Kistenband", Vector3.new(p[3], 0.08, math.min(0.5, p[4] / 3)), b.Position + Vector3.new(0, hoch / 2 + 0.16, 0), Color3.fromRGB(70, 74, 84), Enum.Material.Metal)
				zier(deko, "Kistenband", Vector3.new(math.min(0.5, p[3] / 3), 0.08, p[4]), b.Position + Vector3.new(0, hoch / 2 + 0.16, 0), Color3.fromRGB(70, 74, 84), Enum.Material.Metal)
			elseif turm and h0 == 0 then
				local l = zier(deko, "Turmlicht", Vector3.new(math.min(2, p[3]), 0.6, math.min(2, p[4])), b.Position + Vector3.new(0, hoch / 2 + 0.3, 0), akz, Enum.Material.Neon)
				Ku.hof(deko, l, 1.2, 0.8)
				Ku.hof(deko, l, 3, 0.93)
				local pl = Instance.new("PointLight")
				pl.Color = akz
				pl.Range = 30
				pl.Brightness = 0.8
				pl.Shadows = false
				pl.Parent = l
			end
		end
	end
	Ku.zierde(deko, ord, m, th, m.th, akz)
	-- Lampen, damit Nachtkarten spielbar hell sind
	-- Nur bei Nacht nötig (am Tag reicht das Sonnenlicht) und weit gesetzt: jede Lampe kostet Rechenzeit auf jedem Teil in ihrer Reichweite
	local nx, nz = math.max(2, math.floor(W / 80)), math.max(2, math.floor(H / 80))
	if not th.night then nx = 0 end
	for ix = 1, nx do
		for iz = 1, nz do
			local a = Instance.new("Attachment")
			a.Position = Vector3.new((ix - 0.5) / nx * W - W / 2, 20, (iz - 0.5) / nz * H - H / 2)
			a.Parent = ord:FindFirstChild("Boden")
			local l = Instance.new("PointLight")
			l.Range = 60
			l.Brightness = 1.5
			l.Color = Bau.farbe(th.sun[1])
			l.Shadows = false
			l.Parent = a
		end
	end
	-- Was durch die Luft treibt (Schnee, Funken, Blüten, Staub): ein unsichtbares Dach über der Karte streut es
	local sm = STIMMUNG[m.th] or STIMMUNG.hall
	local luft = zier(deko, "Luft", Vector3.new(math.min(W, 400), 1, math.min(H, 400)), Vector3.new(0, if sm.luft[3] < 0 then 1 else 34, 0), Color3.new(), Enum.Material.SmoothPlastic)
	luft.Transparency = 1
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Treiben"
	pe.Color = ColorSequence.new(Bau.farbe(sm.luft[1]))
	pe.LightEmission = if sm.luft[3] < 0 or th.night then 0.8 else 0.2
	pe.Size = NumberSequence.new(sm.luft[4] :: number)
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.25), NumberSequenceKeypoint.new(0.85, 0.25), NumberSequenceKeypoint.new(1, 1) })
	pe.Rate = math.min(120, sm.luft[2] * math.clamp(W * H / 6000, 0.5, 3))
	pe.Lifetime = NumberRange.new(6, 10)
	pe.Speed = NumberRange.new(math.abs(sm.luft[3]) * 0.6, math.abs(sm.luft[3]) * 1.2 + 0.2)
	pe.EmissionDirection = if sm.luft[3] < 0 then Enum.NormalId.Top else Enum.NormalId.Bottom
	pe.SpreadAngle = Vector2.new(25, 25)
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-40, 40)
	pe.Parent = luft
	licht(th, m.th)
	local lager: Model? = nil
	if sanft then
		local l = Instance.new("Model")
		for _, t in deko:GetChildren() do t.Parent = l end
		lager = l
	end
	ord.Parent = workspace
	K.ordner = ord
	K.aktuell = m
	netzBauen(m)
	if lager then
		local l = lager
		task.spawn(function()
			local rest = l:GetChildren()
			local i = 1
			while i <= #rest do
				task.wait()
				-- Karte inzwischen schon wieder abgebaut: Rest wegwerfen
				if K.ordner ~= ord then break end
				for j = i, math.min(i + HAPPEN - 1, #rest) do rest[j].Parent = deko end
				i += HAPPEN
			end
			l:Destroy()
		end)
	end
	return m
end

-- Liegt der Punkt (Kartenmitte = 0/0) frei? rand = Abstand zu Wänden in Studs
function K.frei(x: number, z: number, rand: number): boolean
	local m = K.aktuell
	if not m then return false end
	local px, pz = x + m.w / 2, z + m.h / 2
	if px < rand or pz < rand or px > m.w - rand or pz > m.h - rand then return false end
	for _, p in m.parts do
		if p[5] < 6 and px > p[1] - rand and px < p[1] + p[3] + rand and pz > p[2] - rand and pz < p[2] + p[4] + rand then return false end
	end
	-- nur, wo man auch wieder wegkommt (kein abgeschlossenes Haus)
	return K.erreichbar(x, z)
end

-- Startpunkt: frei und möglichst weit weg von den Punkten in „meiden“. seite: 0 links, 1 rechts, nil überall
function K.startpunkt(seite: number?, meiden: { Vector3 }?): Vector3
	local m = K.aktuell
	if not m then return Vector3.new(0, 4, 0) end
	local best, wert = nil, -1
	for _ = 1, 40 do
		local fx = if seite == 0 then math.random() * 0.26 + 0.03 elseif seite == 1 then 0.71 + math.random() * 0.26 else 0.04 + math.random() * 0.92
		local x, z = fx * m.w - m.w / 2, (0.05 + math.random() * 0.9) * m.h - m.h / 2
		if K.frei(x, z, 3) then
			local d = 1e9
			for _, v in meiden or {} do
				d = math.min(d, (Vector3.new(x, 0, z) - Vector3.new(v.X, 0, v.Z)).Magnitude)
			end
			d = math.min(d, 90)
			if d > wert then
				best, wert = Vector3.new(x, 3.2, z), d
			end
		end
	end
	return best or Vector3.new(0, 3.2, 0)
end

-- Punkt am Kartenrand (Zombies kommen von außen)
function K.randpunkt(): Vector3
	local m = K.aktuell
	if not m then return Vector3.new(0, 4, 0) end
	for _ = 1, 30 do
		local t = math.random()
		local s = math.random(1, 4)
		local x = if s == 1 then 3 elseif s == 2 then m.w - 3 else t * (m.w - 6) + 3
		local z = if s == 3 then 3 elseif s == 4 then m.h - 3 else t * (m.h - 6) + 3
		if K.frei(x - m.w / 2, z - m.h / 2, 2.5) then return Vector3.new(x - m.w / 2, 3.4, z - m.h / 2) end
	end
	return K.startpunkt()
end

return K
