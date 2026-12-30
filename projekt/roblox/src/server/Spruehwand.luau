--!strict
--!native
-- Plätze für gesprühte Wandbilder (23.12.): hängt unsichtbare, hauchdünne Träger (Teil „Fassade“ mit dem Attribut „Graffiti“ = Nummer, 1 = der beste
-- Platz) an große, wirklich freie Wandflächen. Was darauf gesprüht wird, entscheidet und malt jeder Rechner selbst: client/Graffiti.luau.
-- Gerufen ganz am Ende des Kartenbaus: Erst dann steht fest, wo noch Wand frei ist. Ein Platz ist frei, wenn auf seiner ganzen Fläche nichts an der Wand
-- hängt und auch bis VORN Studs davor nichts steht – kein Fenster, keine Tür, kein Schild, keine Kiste. Gleiche Karte = gleiche Plätze.
local Takt = require(game:GetService("ReplicatedStorage").Shared.Takt)
local Raum = require(script.Parent.Raum)
local SW = {}

local abs, max, min, floor = math.abs, math.max, math.min, math.floor

-- Je Welt: so viele Bilder (kleine Karte, große Karte), erlaubte Größen (breit, hoch) von groß nach klein, Mindestabstand zueinander.
-- Mond und Tempel bekommen keine: Dort passt niemand mit der Sprühdose hin.
type Art = { zahl: { number }, groessen: { { number } }, abstand: number }
local GROSS: { { number } } = { { 9, 9 }, { 9, 7.5 }, { 9, 6 }, { 7.5, 7.5 }, { 7.5, 6 }, { 7.5, 5 }, { 6, 6 }, { 6, 4.8 }, { 5, 5 }, { 6, 4 } }
local NEON: { { number } } = { { 9, 6 }, { 8, 6 }, { 7.5, 5 }, { 6, 6 }, { 6, 4.8 }, { 5, 5 }, { 6, 4 }, { 4.5, 4.5 }, { 4, 4 }, { 7, 3 }, { 5.5, 3 } } -- die flachen passen an die niedrigen Mauern zwischen zwei Leuchtlinien
SW.WELTEN = {
	neon = { zahl = { 10, 14 }, groessen = NEON, abstand = 11 },
	hall = { zahl = { 4, 6 }, groessen = GROSS, abstand = 24 },
	roof = { zahl = { 4, 6 }, groessen = GROSS, abstand = 24 },
	port = { zahl = { 4, 6 }, groessen = GROSS, abstand = 24 },
	desert = { zahl = { 3, 5 }, groessen = GROSS, abstand = 26 },
	lava = { zahl = { 3, 5 }, groessen = GROSS, abstand = 26 },
	cave = { zahl = { 3, 5 }, groessen = GROSS, abstand = 26 },
	sakura = { zahl = { 2, 4 }, groessen = GROSS, abstand = 28 },
	ice = { zahl = { 2, 4 }, groessen = GROSS, abstand = 28 },
} :: { [string]: Art }
SW.WELTEN.zmb = SW.WELTEN.hall

SW.VORN = 3 -- so weit muss die Luft vor dem Bild frei sein
SW.RAND = 0.25 -- so viel Wand bleibt ringsum mindestens stehen
SW.UNTEN = 1.1 -- tiefer hängt kein Bild (dort sieht man nur Kisten)
SW.OBEN = 23
SW.SICHT = 5 -- so weit muss man davor mindestens stehen können (sonst: im Innern eines Gebäudes, in einem Spalt)
SW.WERT = 12 -- Plätze, die weniger taugen, bleiben leer
SW.DICK = 0.05
SW.stand = { flaechen = 0, moeglich = 0, zahl = 0, frei = 0, genutzt = 0 } -- vom letzten Bauen (für die Prüfung)

local ZELLE = 8
local FEIN, STUFE = 0.5, 0.25 -- Raster auf der Wand: quer und hoch
local RUND: { [any]: boolean } = { [Enum.PartType.Ball] = true, [Enum.PartType.Cylinder] = true, [Enum.PartType.Wedge] = true }
local LICHT: { [string]: boolean } = { Lichthof = true, PortalStrahl = true, Luft = true, Sperre = true, Horizontglut = true, Fuge = true }
local MALGRUND: { [string]: boolean } = { RaumHuelle = true, Platte = true } -- Verkleidungen ohne Kollision, auf die gesprüht werden darf
local RELIEF: { [string]: boolean } = { Rippe = true, Steg = true } -- flache Rippen (Container): Das Bild liegt darauf, statt ihnen auszuweichen

type Ding = { t: BasePart, x: number, y: number, z: number, r: Vector3, u: Vector3, l: Vector3, a: number, b: number, c: number, eng: boolean, ball: boolean, nr: number }
type Platz = { b: CFrame, breit: number, hoch: number, farbe: Color3, wert: number, ort: Vector3, vorn: Vector3, fl: number, aussen: boolean, wunsch: boolean }

-- ord: die Karte, deko: ihre Zierde, m: der Plan, neu: baut ein Teil der Zierde (Detail.luau). wunsch: Mitten von Plätzen, die Fassade.luau freigehalten hat
function SW.bauen(ord: Instance, deko: Instance, m: any, welt: string, z: () -> number): number
	SW.stand = { flaechen = 0, moeglich = 0, zahl = 0, frei = 0, genutzt = 0 }
	local wunsch: { Vector3 } = {}
	for _, t in deko:GetDescendants() do -- Platzhalter von Fassade.luau
		if t.Name == "Fassade" and t:GetAttribute("Graffiti") then
			table.insert(wunsch, (t :: BasePart).Position)
			t:Destroy()
		end
	end
	local art = SW.WELTEN[welt]
	if not art or m.rk then return 0 end
	local W, H = m.w :: number, m.h :: number

	-- Alle Teile der Karte in ein Raster (von oben gesehen), dazu die Wände, die in Frage kommen
	local raster: { [number]: { Ding } } = {}
	local waende: { Ding } = {}
	local n = 0
	for _, t in ord:GetDescendants() do
		Takt.punkt()
		if not t:IsA("BasePart") or t.Transparency > 0.97 or LICHT[t.Name] or t.Name == "Boden" then continue end
		local g, cf = t.Size / 2, t.CFrame
		local p, r, u, l = cf.Position, cf.RightVector, cf.UpVector, cf.LookVector
		if p.Y - g.Magnitude > SW.OBEN + 2 then continue end
		n += 1
		local kurz = (if g.X < 0.18 then 1 else 0) + (if g.Y < 0.18 then 1 else 0) + (if g.Z < 0.18 then 1 else 0)
		local d: Ding = { t = t, x = p.X, y = p.Y, z = p.Z, r = r, u = u, l = l, a = g.X, b = g.Y, c = g.Z, eng = kurz >= 2, ball = t:IsA("Part") and t.Shape == Enum.PartType.Ball, nr = 0 }
		local ex = abs(r.X) * g.X + abs(u.X) * g.Y + abs(l.X) * g.Z
		local ez = abs(r.Z) * g.X + abs(u.Z) * g.Y + abs(l.Z) * g.Z
		for i = floor((p.X - ex) / ZELLE), floor((p.X + ex) / ZELLE) do
			for j = floor((p.Z - ez) / ZELLE), floor((p.Z + ez) / ZELLE) do
				local k = i * 1000 + j
				local liste = raster[k]
				if not liste then
					liste = {}
					raster[k] = liste
				end
				table.insert(liste, d)
			end
		end
		if u.Y > 0.999 and g.Y >= 2 and max(g.X, g.Z) >= 2 and t.Transparency < 0.05 and t.Material ~= Enum.Material.Neon and t.Material ~= Enum.Material.Glass
			and (t.CanCollide or MALGRUND[t.Name]) and not (t:IsA("Part") and RUND[t.Shape]) then table.insert(waende, d) end
	end

	-- Wie weit sieht man von dieser Stelle aus? (Blöcke des Plans, die höher sind als ein Roboter)
	local hoch: { [number]: boolean } = {}
	for _, p in m.parts :: { { any } } do
		Takt.punkt()
		if p[6] > 4.6 and p[5] < 3 then
			for i = floor(p[1]), floor(p[1] + p[3]) do
				for j = floor(p[2]), floor(p[2] + p[4]) do hoch[i * 1000 + j] = true end
			end
		end
	end
	local function blick(o: Vector3, v: Vector3): number
		local summe = 0
		for _, w in { -0.6, 0, 0.6 } do
			local c, s = math.cos(w), math.sin(w)
			local vx, vz = v.X * c - v.Z * s, v.X * s + v.Z * c
			local weit = 0
			for d = 2, 32, 2 do
				local x, y = o.X + vx * d, o.Z + vz * d
				if abs(x) > W / 2 or abs(y) > H / 2 or hoch[floor(x + W / 2) * 1000 + floor(y + H / 2)] then break end
				weit = d
			end
			summe += weit
		end
		return summe / 3
	end

	local raeume = Raum.stellen()
	local function imRaum(o: Vector3): boolean
		for _, s in raeume do
			local q = s.b:PointToObjectSpace(o)
			if abs(q.X) < s.breit / 2 + 0.4 and q.Z < -0.05 and q.Z > -s.tief - 0.5 and q.Y < s.decke + 0.6 then return true end
		end
		return false
	end

	local plaetze: { Platz } = {}
	local marke = 0
	-- Eine Seite einer Wand: b = Mitte unten auf der Oberfläche, +Z zeigt heraus
	local function seite(d: Ding, b: CFrame, lang: number, unten: number, oben: number)
		local o, u, v = b.Position, b.RightVector, -b.LookVector
		local mitte = o + v * 0.6
		if abs(mitte.X) > W / 2 or abs(mitte.Z) > H / 2 or imRaum(Vector3.new(mitte.X, min(unten + 2, oben), mitte.Z)) then return end
		SW.stand.flaechen += 1
		local y0, y1 = max(unten + SW.RAND, SW.UNTEN), min(oben - SW.RAND, SW.OBEN)
		local nx, ny = floor((lang - SW.RAND * 2) / FEIN), floor((y1 - y0) / STUFE)
		if nx * FEIN < 4 or ny * STUFE < 3 then return end
		local x0 = -nx * FEIN / 2
		local dick = 0 -- so weit stehen Rippen vor, auf denen das Bild aufliegt
		local zu: { number } = table.create(nx * ny, 0) -- 1 = hier hängt oder steht etwas
		local function sperren(a0: number, a1: number, h0: number, h1: number)
			for i = max(0, floor((a0 - SW.RAND - x0) / FEIN)), min(nx - 1, floor((a1 + SW.RAND - x0) / FEIN)) do
				for j = max(0, floor((h0 - SW.RAND - y0) / STUFE)), min(ny - 1, floor((h1 + SW.RAND - y0) / STUFE)) do zu[i * ny + j + 1] = 1 end
			end
		end
		-- Was hängt daran, was steht davor?
		marke += 1
		local ecken = { o - u * (lang / 2), o + u * (lang / 2), o - u * (lang / 2) + v * SW.VORN, o + u * (lang / 2) + v * SW.VORN }
		local ax: number, bx: number = math.huge, -math.huge
		local az: number, bz: number = math.huge, -math.huge
		for _, e in ecken do
			ax = min(ax, e.X)
			bx = max(bx, e.X)
			az = min(az, e.Z)
			bz = max(bz, e.Z)
		end
		for i = floor(ax / ZELLE), floor(bx / ZELLE) do
			Takt.punkt()
			for j = floor(az / ZELLE), floor(bz / ZELLE) do
				for _, q in raster[i * 1000 + j] or {} do
					if q.nr == marke or q == d then continue end
					q.nr = marke
					local dx, dz = q.x - o.X, q.z - o.Z
					local tief = dx * v.X + dz * v.Z
					local et = q.a * abs(q.r.X * v.X + q.r.Z * v.Z) + q.b * abs(q.u.X * v.X + q.u.Z * v.Z) + q.c * abs(q.l.X * v.X + q.l.Z * v.Z)
					if tief + et < 0.015 or tief - et > SW.VORN or (q.eng and tief - et > 0.8) then continue end -- dahinter, zu weit davor, ein dünnes Seil
					local quer = dx * u.X + dz * u.Z
					if q.ball then -- Kugel (auch die riesigen Dünen hinter der Mauer): nur der Kreis, mit dem sie wirklich vor der Wand steht
						local fern = max(0, -tief, tief - SW.VORN)
						local r = math.sqrt(max(0, q.a * q.a - fern * fern))
						if r > 0 and abs(quer) - r < lang / 2 then sperren(quer - r, quer + r, q.y - r, q.y + r) end
						continue
					end
					local eq = q.a * abs(q.r.X * u.X + q.r.Z * u.Z) + q.b * abs(q.u.X * u.X + q.u.Z * u.Z) + q.c * abs(q.l.X * u.X + q.l.Z * u.Z)
					local eh = q.a * abs(q.r.Y) + q.b * abs(q.u.Y) + q.c * abs(q.l.Y)
					if abs(quer) - eq >= lang / 2 then continue end
					if RELIEF[q.t.Name] and tief + et < 0.3 then
						dick = max(dick, tief + et)
						continue
					end
					local gerade = max(abs(q.u.Y), abs(q.r.Y), abs(q.l.Y)) > 0.999 and max(abs(q.r.X * v.X + q.r.Z * v.Z), abs(q.u.X * v.X + q.u.Z * v.Z), abs(q.l.X * v.X + q.l.Z * v.Z)) > 0.999
					if gerade or max(eq, eh, et) < 1.5 then
						sperren(quer - eq, quer + eq, q.y - eh, q.y + eh)
						continue
					end
					-- Schräges (Felsen, Balken, Rampen): Feld für Feld nachsehen, ob zwischen Wand und VORN wirklich etwas davon ist
					local vr, vu, vl = q.r.X * v.X + q.r.Z * v.Z, q.u.X * v.X + q.u.Z * v.Z, q.l.X * v.X + q.l.Z * v.Z
					local ur, uu, ul = q.r.X * u.X + q.r.Z * u.Z, q.u.X * u.X + q.u.Z * u.Z, q.l.X * u.X + q.l.Z * u.Z
					local or1, ou1, ol1 = -(dx * q.r.X + q.y * q.r.Y + dz * q.r.Z), -(dx * q.u.X + q.y * q.u.Y + dz * q.u.Z), -(dx * q.l.X + q.y * q.l.Y + dz * q.l.Z)
					local rand = SW.RAND + FEIN / 2
					local function schnitt(p0: number, w: number, h: number, von: number, bis: number): (number, number)
						if abs(w) < 1e-6 then
							if abs(p0) > h then return 1, 0 end
							return von, bis
						end
						local t0, t1 = (-h - p0) / w, (h - p0) / w
						return max(von, min(t0, t1)), min(bis, max(t0, t1))
					end
					for i1 = max(0, floor((quer - eq - SW.RAND - x0) / FEIN)), min(nx - 1, floor((quer + eq + SW.RAND - x0) / FEIN)) do
						for j1 = max(0, floor((q.y - eh - SW.RAND - y0) / STUFE)), min(ny - 1, floor((q.y + eh + SW.RAND - y0) / STUFE)) do
							local x, y = x0 + (i1 + 0.5) * FEIN, y0 + (j1 + 0.5) * STUFE
							local von, bis = schnitt(or1 + ur * x + q.r.Y * y, vr, q.a + rand, 0.015, SW.VORN)
							von, bis = schnitt(ou1 + uu * x + q.u.Y * y, vu, q.b + rand, von, bis)
							von, bis = schnitt(ol1 + ul * x + q.l.Y * y, vl, q.c + rand, von, bis)
							if von <= bis then zu[i1 * ny + j1 + 1] = 1 end
						end
					end
				end
			end
		end
		for _, s in raeume do -- Fenster der Räume mit etwas Abstand (auch wenn die Scheibe selbst kaum zu sehen ist)
			local q = b:ToObjectSpace(s.b)
			if abs(q.Position.Z) < 0.8 and q.LookVector.Z < -0.9 then
				for _, f in s.fenster do sperren(q.Position.X + f.x - f.b / 2 - 0.4, q.Position.X + f.x + f.b / 2 + 0.4, Raum.BRUESTUNG - 0.5, Raum.OBEN + 0.5) end
			end
		end
		-- Summen, damit jedes Rechteck mit vier Zugriffen geprüft ist
		local ns = ny + 1
		local summe: { number } = table.create((nx + 1) * ns, 0)
		for i = 0, nx - 1 do
			Takt.punkt()
			local spalte = 0
			for j = 0, ny - 1 do
				spalte += zu[i * ny + j + 1]
				summe[(i + 1) * ns + j + 2] = summe[i * ns + j + 2] + spalte
			end
		end
		local farbe = d.t.Color
		local genommen: { { number } } = {} -- Mitte, Wert, Größe, Feld im Raster
		for _, gr in (art :: Art).groessen do
			local gx, gy = math.ceil(gr[1] / FEIN), math.ceil(gr[2] / STUFE)
			if gx > nx or gy > ny then continue end
			for i = 0, nx - gx, if nx > 60 then 2 else 1 do
				Takt.punkt()
				for j = 0, ny - gy, if ny > 24 then 2 else 1 do
					if summe[(i + gx) * ns + j + gy + 1] - summe[i * ns + j + gy + 1] - summe[(i + gx) * ns + j + 1] + summe[i * ns + j + 1] > 0 then continue end
					local mx, my = x0 + (i + gx / 2) * FEIN, y0 + (j + gy / 2) * STUFE
					local wert = gr[1] * gr[2] * 0.35 - abs(my - max(5.5, gr[2] / 2 + 2)) * 0.7
					local nah = false
					for _, g in genommen do
						if abs(g[1] - mx) < 9 and abs(g[2] - my) < 8 then
							nah = true
							if wert > g[3] then
								g[1], g[2], g[3], g[4], g[5], g[6], g[7] = mx, my, wert, gr[1], gr[2], i, j
							end
							break
						end
					end
					if not nah then table.insert(genommen, { mx, my, wert, gr[1], gr[2], i, j }) end
				end
			end
		end
		for _, g in genommen do
			-- In die Mitte der freien Fläche rücken: In eine Ecke gequetscht sieht ein Bild verloren aus
			local gx, gy = math.ceil(g[4] / FEIN), math.ceil(g[5] / STUFE)
			local i, j = g[6], g[7]
			local function frei(di: number, dj: number): boolean
				local i0, j0 = i + di, j + dj
				if i0 < 0 or j0 < 0 or i0 + gx > nx or j0 + gy > ny then return false end
				return summe[(i0 + gx) * ns + j0 + gy + 1] - summe[i0 * ns + j0 + gy + 1] - summe[(i0 + gx) * ns + j0 + 1] + summe[i0 * ns + j0 + 1] == 0
			end
			local links, rechts, runter, hoeher = 0, 0, 0, 0
			while links < 8 and frei(-links - 1, 0) do links += 1 end
			while rechts < 8 and frei(rechts + 1, 0) do rechts += 1 end
			local dx = (rechts - links) / 2
			i += floor(dx)
			while runter < 8 and frei(0, -runter - 1) do runter += 1 end
			while hoeher < 8 and frei(0, hoeher + 1) do hoeher += 1 end
			g[1] += dx * FEIN
			g[2] += (hoeher - runter) / 2 * STUFE
			g[3] += (min(links, rechts) + min(runter, hoeher) / 2) * 0.35
			local cf = b * CFrame.new(g[1], g[2] - b.Position.Y, dick + 0.03 + SW.DICK / 2)
			local ort = cf.Position
			local sicht = blick(o + u * g[1], v)
			local wert = g[3] + sicht * 0.55 + z() * 2
			if sicht < SW.SICHT then continue end
			local gewollt = false
			for _, w in wunsch do -- hier hat Fassade.luau eine Wand freigehalten: Sonst bliebe sie kahl
				local q = cf:PointToObjectSpace(w)
				gewollt = gewollt or (abs(q.Z) < 1.2 and abs(q.X) < g[4] / 2 + 1.5 and abs(q.Y) < g[5] / 2 + 2.5)
			end
			table.insert(plaetze, { b = cf, breit = g[4], hoch = g[5], farbe = farbe, wert = wert + if gewollt then 14 else 0, ort = ort, vorn = v, fl = marke, aussen = d.t.Name == "Mauer" or abs(ort.X) > W / 2 - 1 or abs(ort.Z) > H / 2 - 1, wunsch = gewollt })
		end
	end
	for _, d in waende do
		Takt.punkt()
		local unten, oben = d.y - d.b, d.y + d.b
		for i = 1, 4 do
			local lang, tief = if i < 3 then d.a * 2 else d.c * 2, if i < 3 then d.c else d.a
			if lang >= 4 + SW.RAND * 2 and tief > 0.03 then
				seite(d, CFrame.new(d.x, unten, d.z) * d.t.CFrame.Rotation * CFrame.Angles(0, ({ 0, math.pi, math.pi / 2, -math.pi / 2 })[i], 0) * CFrame.new(0, 0, tief), lang, unten, oben)
			end
		end
	end
	SW.stand.moeglich = #plaetze
	table.sort(plaetze, function(a: Platz, b: Platz): boolean
		if abs(a.wert - b.wert) > 1e-6 then return a.wert > b.wert end
		return a.ort.X + a.ort.Z * 1.7 < b.ort.X + b.ort.Z * 1.7
	end)

	-- Die besten nehmen: verteilt über die Karte, nie zwei nah beieinander
	local soll = if m.big then art.zahl[2] else art.zahl[1]
	local da: { Platz } = {}
	local viertel = { 0, 0, 0, 0 }
	local aussen = 0
	local function versuchen(abstand: number, jeViertel: number, jeMauer: number)
		for _, p in plaetze do
			if #da >= soll then return end
			local v = (if p.ort.X < 0 then 1 else 2) + (if p.ort.Z < 0 then 0 else 2)
			if viertel[v] >= jeViertel or (p.aussen and aussen >= jeMauer) or p.wert < SW.WERT then continue end
			local gut = true
			for _, q in da do
				local weg = (p.ort - q.ort).Magnitude
				if weg < abstand or (weg < abstand * 1.7 and p.vorn:Dot(q.vorn) > 0.9 and p.fl == q.fl) then
					gut = false
					break
				end
			end
			if gut then
				table.insert(da, p)
				viertel[v] += 1
				if p.aussen then aussen += 1 end
				if p.wunsch then SW.stand.genutzt += 1 end
			end
		end
	end
	versuchen(art.abstand, math.ceil(soll / 4), math.ceil(soll * 0.4)) -- erst mitten im Geschehen (Häuser, Türme) und nur ein Teil an der Außenmauer
	versuchen(art.abstand, math.ceil(soll / 4) + 1, math.ceil(soll * 0.6))
	versuchen(art.abstand, math.ceil(soll / 4) + 1, soll)
	versuchen(art.abstand * 0.75, soll, soll)
	table.sort(da, function(a: Platz, b: Platz): boolean return a.wert > b.wert end)
	for i, p in da do
		local t = Instance.new("Part")
		t.Name = "Fassade"
		t.Anchored, t.CanCollide, t.CanTouch, t.CanQuery, t.CastShadow = true, false, false, false, false
		t.Material = Enum.Material.SmoothPlastic
		t.Size = Vector3.new(p.breit, p.hoch, SW.DICK)
		-- Niemand sprüht mit der Wasserwaage: ein wenig schief (höchstens so weit, dass die Ecken den freien Rand nicht verlassen)
		local schief = min(math.rad(4), SW.RAND * 1.8 / p.breit) * (0.35 + 0.65 * z())
		t.CFrame = p.b * CFrame.Angles(0, 0, if z() < 0.5 then -schief else schief)
		t.Color = p.farbe -- die Farbe der Mauer: Kratzer und abgeplatzte Stellen zeigen sie
		t.Transparency = 1
		t:SetAttribute("Graffiti", i)
		t.Parent = deko
	end
	SW.stand.zahl, SW.stand.frei = #da, #wunsch
	return #da
end

return SW
