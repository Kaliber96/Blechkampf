--!strict
-- Anbauneon: eigene Anbauten der Karten Neon-Distrikt und Neonkreuzung: Kantenschutz und Spanngurte an Kisten, Planen, Pfützen, geflickter Asphalt, Papier in den Ecken.
-- Anbau.luau ruft die Funktion mit dem Namen der Karte auf, wenn ihr Bild einen Eintrag „anbau“ hat (Vorrat an Teilen je Stufe). Das Werkzeug erklärt
-- shared/Bildart.luau (Anbauzeug): Am Boden bleibt alles unter 0,55 Studs, an Blöcken höchstens 0,6 Studs davor. Nichts davon ist fest.
local Bildart = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Bildart"))
local AT = require(script.Parent.Anbauteile)
local Weichfleck = require(script.Parent.Weichfleck)

local A = {} :: Bildart.Eigenbau
type Zeug = Bildart.Anbauzeug

local c, V, PI = Color3.fromRGB, Vector3.new, math.pi
local M = Enum.Material
local WALZE = Enum.PartType.Cylinder

local function heller(f: Color3, x: number): Color3 return f:Lerp(c(255, 255, 255), x) end
local function dunkler(f: Color3, x: number): Color3 return f:Lerp(c(0, 0, 0), x) end
local aus = AT.aus

-- Steckt der Punkt in einem anderen festen Block? Dort sähe man das Teil nicht
local function drin(h: Zeug, p: Vector3, ausser: BasePart): boolean
	for _, b in h.bloecke do
		if b == ausser or (b.Position - p).Magnitude > b.Size.Magnitude / 2 then continue end
		local o = b.CFrame:PointToObjectSpace(p)
		if math.abs(o.X) < b.Size.X / 2 + 0.06 and math.abs(o.Y) < b.Size.Y / 2 + 0.06 and math.abs(o.Z) < b.Size.Z / 2 + 0.06 then return true end
	end
	return false
end
-- Höchste Stelle des Bodens unter einem flachen Teil: Reicht es über den Rand eines Weges, liegt es oben auf
local function hoehe(h: Zeug, x: number, z: number, bx: number, bz: number): number
	local y = (h.boden(x, z))
	local grenze = y + 0.22 -- eine Schwelle oder Stufe daneben zählt nicht
	for sx = -1, 1 do
		for sz = -1, 1 do
			local n = h.boden(x + sx * bx, z + sz * bz)
			if n > y and n < grenze then y = n end
		end
	end
	return y
end

-- Kisten über „ab“ Studs Höhe: Winkeleisen an den Kanten, ein Gurt darum oder eine Plane darüber
local function kisten(h: Zeug, ab: number, je: number, eisen: Color3, planen: { Color3 })
	h.saat(11)
	for _, t in h.bloecke do
		if t.Name ~= "Kiste" or t.Size.Y < ab or (t :: Part).Shape == WALZE then continue end
		if h.platz() < 26 or not h.weiter() then return end
		local wahl = h.z()
		if wahl > je then continue end
		local plane = wahl < je * 0.3
		local tuch = planen[1 + math.floor(h.z() * #planen) % #planen]
		local lang = 0.5 + h.z() * 0.3
		for i, s in h.seiten(t) do
			local b, hh = s.b, s.h
			if drin(h, (s.cf * CFrame.new(0, 0, 0.1)).Position, t) or drin(h, (s.cf * CFrame.new(b * 0.4, -hh * 0.3, 0.1)).Position, t) or drin(h, (s.cf * CFrame.new(-b * 0.4, -hh * 0.3, 0.1)).Position, t) then continue end
			if plane then -- Plane: hängt an jeder Seite verschieden weit herunter, unten eine dicke Saumkante
				local tief = hh * math.clamp(lang + (h.z() - 0.5) * 0.36, 0.3, 0.92)
				h.teil(V(b + 0.1, tief, 0.09), s.cf * CFrame.new(0, hh / 2 - tief / 2 + 0.02, 0.055 + i * 0.004), dunkler(tuch, h.z() * 0.12), M.Fabric)
				h.teil(V(b + 0.14, 0.12, 0.16), s.cf * CFrame.new(0, hh / 2 - tief + 0.05, 0.07 + i * 0.004), dunkler(tuch, 0.3), M.Fabric)
			else
				for _, q in { -1, 1 } do h.teil(V(0.3, hh - 0.04, 0.05), s.cf * CFrame.new(q * (b / 2 - 0.13), 0, 0.02 + i * 0.003), eisen, M.Metal) end
				h.teil(V(b - 0.56, 0.22, 0.05), s.cf * CFrame.new(0, hh / 2 - 0.2, 0.016), dunkler(eisen, 0.25), M.Metal)
				if h.stufe >= 3 then h.teil(V(b - 0.56, 0.3, 0.05), s.cf * CFrame.new(0, -hh / 2 + 0.2, 0.016), dunkler(eisen, 0.45), M.Metal) end
			end
		end
	end
end

-- Flache Scheibe am Boden
local function scheibe(h: Zeug, x: number, z: number, d: number, y: number, f: Color3, stoff: Enum.Material): Part
	return h.teil(V(0.04, d, d), CFrame.new(x, y, z) * CFrame.Angles(0, 0, PI / 2), f, stoff, WALZE)
end
local SCHIMMER = { c(70, 200, 210), c(214, 92, 180), c(240, 160, 80), c(110, 150, 230) }
-- Pfütze: weicher nasser Fleck (Weichfleck.luau); ohne weiche Formen eine flache Scheibe
local function pfuetze(h: Zeug, x: number, z: number, d: number)
	if Weichfleck.geht() then
		Weichfleck.fleck(h, x, z, d * 0.95, c(74, 84, 92), "nass", 1.2)
		if h.stufe >= 3 then -- darin schimmern die Farben der Stadt
			local f = SCHIMMER[1 + math.floor(math.abs(x) * 0.31 + math.abs(z) * 0.47) % #SCHIMMER]
			local w = math.abs(x * 3.1 + z * 1.7) % PI
			Weichfleck.form(h, x, z, d * 0.9, d * 0.26, w, f, 0.08, d * 0.13, 1, true)
			Weichfleck.form(h, x + math.cos(w) * d * 0.2, z + math.sin(w) * d * 0.2, d * 0.42, d * 0.1, w + 0.12, heller(f, 0.4), 0.1, d * 0.07, 2, true)
		end
		return
	end
	scheibe(h, x, z, d, hoehe(h, x, z, d * 0.5, d * 0.5) + 0.04, c(82, 88, 94), M.SmoothPlastic).Reflectance = 0.28
end
local function pfuetzen(h: Zeug, zahl: number, orte: { Vector3 })
	h.saat(23)
	for _, o in orte do
		if h.platz() < 7 or not h.weiter() then return end
		pfuetze(h, o.X, o.Z, o.Y)
	end
	for _ = 1, zahl do
		if h.platz() < 5 or not h.weiter() then return end
		local x, z, d = (h.z() - 0.5) * (h.breite - 14), (h.z() - 0.5) * (h.tiefe - 14), 2.4 + h.z() * 3
		if h.frei(x, z, d * 0.8) then pfuetze(h, x, z, d) end
	end
end

-- Spiegelung auf nassem Boden unter einer Lampe oder Reklame (Weichfleck.luau); weg zeigt von der Wand fort. Nur „Hoch“
local function spiegelung(h: Zeug, o: Vector3, weg: Vector3, breit: number, lang: number, farbe: Color3, stark: number)
	if h.stufe >= 3 and Weichfleck.geht() and h.weiter() then Weichfleck.spiegelung(h, o.X, o.Z, weg, breit, lang, farbe, stark) end
end
-- Alles übrige, was leuchtet (Streifen an Häusern und Mauern, Automaten, Türlampen), spiegelt sich auch: dorthin, wo vor der Wand freier Boden liegt
local function nasslicht(h: Zeug, stark: number, haeuser: { Vector3 })
	if h.stufe < 3 or not Weichfleck.geht() then return end
	local da: { Vector3 } = {}
	local function eins(p: Vector3, breit: number, quer: boolean?, f: Color3)
		for _, o in da do if (o.X - p.X) ^ 2 + (o.Z - p.Z) ^ 2 < 22 then return end end
		local haus: Vector3? = nil -- begehbares Haus: Seine Wände kennt h.frei nicht, das Licht fällt von seiner Mitte fort
		for _, o in haeuser do if (V(p.X, 0, p.Z) - o).Magnitude < 19 then haus = o end end
		local seiten = 0
		for _, n in { V(1, 0, 0), V(-1, 0, 0), V(0, 0, 1), V(0, 0, -1) } do
			if quer ~= nil and quer ~= (n.X == 0) then continue end -- ein langer Streifen strahlt nur quer zu sich
			if (if haus then (V(p.X, 0, p.Z) - haus):Dot(n) < 7 else h.frei(p.X - n.X * 1.3, p.Z - n.Z * 1.3, 0.2)) or not h.frei(p.X + n.X * 2.6, p.Z + n.Z * 2.6, 0.8) or not h.frei(p.X + n.X * 5, p.Z + n.Z * 5, 0.8) then continue end
			local lang = 6 + p.Y * 0.75
			while lang > 5 and not h.frei(p.X + n.X * lang, p.Z + n.Z * lang, 0.3) do lang -= 1.5 end
			table.insert(da, p)
			Weichfleck.spiegelung(h, p.X + n.X * 0.7, p.Z + n.Z * 0.7, n, breit, lang, f, stark)
			seiten += 1
			if quer ~= nil or not haus or seiten >= 2 then return end -- eine Leuchte an der Hausecke strahlt nach zwei Seiten
		end
	end
	local quellen: { BasePart } = {}
	for _, t in h.karte:GetDescendants() do
		if not t:IsA("BasePart") or t.Material ~= M.Neon or t.Transparency > 0.5 or t.Name == "Fenster" or t.Name == "Werbetafel" then continue end
		local g, y = t.Size, t.Position.Y
		if y > 0.8 and y < 13 and math.max(g.X, g.Y, g.Z) > 1.4 then table.insert(quellen, t) end
	end
	table.sort(quellen, function(a: BasePart, b: BasePart): boolean return a.Size.X * a.Size.Y + a.Size.Z * a.Size.Y > b.Size.X * b.Size.Y + b.Size.Z * b.Size.Y end)
	for _, t in quellen do
		if not h.weiter() then return end
		local g, p = t.Size, t.Position
		local r, u, l = t.CFrame.RightVector, t.CFrame.UpVector, t.CFrame.LookVector
		local bx = math.abs(r.X) * g.X + math.abs(u.X) * g.Y + math.abs(l.X) * g.Z
		local bz = math.abs(r.Z) * g.X + math.abs(u.Z) * g.Y + math.abs(l.Z) * g.Z
		local laengs = math.max(bx, bz)
		if laengs < 2.4 then eins(p, 1.8, nil, t.Color) continue end
		local n = math.max(1, math.floor(laengs / 13 + 0.5))
		for i = 1, n do
			local v = ((i - 0.5) / n - 0.5) * laengs
			eins(p + (if bx > bz then V(v, 0, 0) else V(0, 0, v)), math.min(8, laengs / n * 0.7), bx > bz, t.Color)
		end
	end
end
-- Fassadenplatten auf den glatten Wänden der begehbaren Häuser: Blechtafeln in drei Reihen, dazwischen offene Fugen, jede Tafel im Ton etwas anders
local function tafeln(h: Zeug, orte: { Vector3 }, f: { Color3 }, stoff: string)
	h.saat(73)
	local vorBild = AT.vorBild(h)
	for _, t in h.karte:GetDescendants() do
		if not t:IsA("Part") or t.Name ~= "Innenwand" or t.Material ~= M.Metal or t.Size.Y < 2.4 or t.CFrame.UpVector.Y < 0.99 then continue end
		local mitte: Vector3? = nil
		for _, o in orte do if (o - V(t.Position.X, 0, t.Position.Z)).Magnitude < 19 then mitte = o end end
		if not mitte then continue end
		if h.platz() < 40 or not h.weiter() then return end
		for _, s in h.seiten(t) do
			local n = s.cf.LookVector * -1
			local p = s.cf.Position
			if s.b < 1.2 or (V(p.X, 0, p.Z) - mitte):Dot(n) < 2 or not h.frei(p.X + n.X * 1.2, p.Z + n.Z * 1.2, 0.1) then continue end
			local sp, z = math.max(1, math.floor(s.b / 2.6 + 0.5)), math.max(1, math.floor(s.h / 3 + 0.5))
			for i = 1, sp do
				for j = 1, z do
					local g, cf = V(s.b / sp - 0.12, s.h / z - 0.12, 0.09), s.cf * CFrame.new(((i - 0.5) / sp - 0.5) * s.b, ((j - 0.5) / z - 0.5) * s.h, 0.045)
					if vorBild(cf, g) then continue end
					local ton = dunkler(aus(h, f), h.z() * 0.1)
					h.teil(g, cf, c(math.round(ton.R * 255), math.round(ton.G * 255), math.round(ton.B * 255)), M.Metal, nil, stoff)
				end
			end
		end
	end
end
-- Tiefe an ruhigen Hauswänden: Lisenen an den Ecken, dazwischen bei langen Wänden eine in der Mitte, oben ein Gesims
local function lisenen(h: Zeug, zahl: number, f: Color3)
	local n, vorBild = 0, AT.vorBild(h)
	for _, t in h.bloecke do
		if t.Name ~= "Wand" or t:IsA("Part") and t.Shape == WALZE or t.Size.Y < 7 or t.CFrame.UpVector.Y < 0.99 then continue end
		for _, s in h.seiten(t) do
			if s.b < 6 or n >= zahl then continue end
			if h.platz() < 40 or not h.weiter() then return end
			if drin(h, (s.cf * CFrame.new(s.b * 0.4, 0, 0.5)).Position, t) or drin(h, (s.cf * CFrame.new(-s.b * 0.4, 0, 0.5)).Position, t) then continue end
			n += 1
			for _, q in { -1, 1 } do if not vorBild(s.cf * CFrame.new(q * (s.b / 2 - 0.357), 0, 0.1), V(0.62, s.h, 0.2)) then h.teil(V(0.62, s.h - 1, 0.211), s.cf * CFrame.new(q * (s.b / 2 - 0.357), -0.1, 0.1055), f, M.Concrete, nil, "BD_Beton") end end
			h.teil(V(s.b - 0.06, 0.42, 0.318), s.cf * CFrame.new(0, s.h / 2 - 0.34, 0.159), heller(f, 0.1), M.Concrete, nil, "BD_Beton")
		end
	end
end

-- Aufgerissene und wieder zugegossene Stellen in der Straße
local function flicken(h: Zeug, zahl: number, f: Color3)
	h.saat(31)
	for i = 1, zahl do
		if h.platz() < 3 or not h.weiter() then return end
		local x, z = (h.z() - 0.5) * (h.breite - 16), (h.z() - 0.5) * (h.tiefe - 16)
		local l, b = 4 + h.z() * 6, 1.6 + h.z() * 2
		if not h.frei(x, z, l * 0.6) then continue end
		local quer = h.z() < 0.5
		local y = hoehe(h, x, z, (if quer then l else b) / 2, (if quer then b else l) / 2)
		local cf = CFrame.new(x, y + 0.018 + (i % 3) * 0.03, z) * CFrame.Angles(0, if quer then 0 else PI / 2, 0)
		h.teil(V(l, 0.05, b), cf, dunkler(f, h.z() * 0.16), M.Asphalt)
		for _, s in { -1, 1 } do h.teil(V(l + 0.1, 0.05, 0.12), cf * CFrame.new(0, 0.03, s * b / 2), c(40, 39, 38), M.SmoothPlastic) end
	end
end

-- Risse im Belag: ein gezackter Hauptriss mit kurzen Seitenästen, dazu alte Ölflecken
local function risse(h: Zeug, zahl: number)
	h.saat(61)
	for i = 1, zahl do
		if h.platz() < 10 or not h.weiter() then return end
		local x, z = (h.z() - 0.5) * (h.breite - 20), (h.z() - 0.5) * (h.tiefe - 20)
		if not h.frei(x, z, 6) then continue end
		local w = h.z() * PI * 2
		for j = 1, 6 do
			local l = 1.3 + h.z() * 1.8
			local nx, nz = x + math.cos(w) * l, z + math.sin(w) * l
			if not h.frei(nx, nz, 1.6) then break end
			local y = hoehe(h, (x + nx) / 2, (z + nz) / 2, 0.8, 0.8) + 0.012 + j * 0.0015
			h.teil(V(l + 0.08, 0.04, 0.13 - j * 0.012), CFrame.new((x + nx) / 2, y, (z + nz) / 2) * CFrame.Angles(0, -w, 0), c(30, 30, 33), M.SmoothPlastic)
			if j % 2 == 0 then
				local a, k = w + (if h.z() < 0.5 then 0.9 else -0.9), 0.8 + h.z()
				h.teil(V(k, 0.04, 0.06), CFrame.new(nx + math.cos(a) * k / 2, hoehe(h, nx + math.cos(a) * k / 2, nz + math.sin(a) * k / 2, 0.5, 0.5) + 0.013 + j * 0.0015, nz + math.sin(a) * k / 2) * CFrame.Angles(0, -a, 0), c(32, 32, 35), M.SmoothPlastic)
			end
			x, z = nx, nz
			w += (h.z() - 0.5) * 1.3
		end
		if i % 2 == 0 then
			local ox, oz, d = x + 2 + h.z() * 3, z + (h.z() - 0.5) * 6, 1.6 + h.z() * 1.8
			if h.frei(ox, oz, d * 0.6) and Weichfleck.geht() then Weichfleck.fleck(h, ox, oz, d * 0.8, c(58, 56, 56), "oel") elseif h.frei(ox, oz, d * 0.6) then scheibe(h, ox, oz, d, hoehe(h, ox, oz, d / 2, d / 2) + 0.015, c(46, 44, 42), M.SmoothPlastic).Transparency = 0.6 end
		end
	end
end

-- ---------- Straße: Bordsteine, neue und alte Asphaltbahnen, Fahrspuren, Markierung ----------
type Bahn = { number } -- Mitte X, Mitte Z, Länge entlang X, Breite, Ton (unter 1 = frischer, dunkler Asphalt, darüber = ausgeblichen)
-- Asphaltbahnen: verschieden alte Streifen mit vergossenen Nähten. Alles liegt übereinander sortiert: Bahn 0,014, Naht 0,0205, Reifenspur 0,0275 Studs über dem Boden
local function bahnen(h: Zeug, orte: { Bahn }, f: Color3)
	for _, o in orte do
		if h.platz() < 3 or not h.weiter() then return end
		local x, z, l, b, t = o[1], o[2], o[3], o[4], o[5]
		local p = h.teil(V(l, 0.05, b), CFrame.new(x, -0.011, z), if t < 1 then dunkler(f, 1 - t) else heller(f, t - 1), M.Asphalt, nil, "BD_Asphalt")
		p.Reflectance = if t < 1 then 0.12 else 0.05
		for _, s in { -1, 1 } do
			local lang = math.max(l, b)
			local quer = b > l
			h.teil(if quer then V(0.11, 0.05, lang) else V(lang, 0.05, 0.11), CFrame.new(x + (if quer then s * l / 2 else 0), -0.0045, z + (if quer then 0 else s * b / 2)), c(38, 40, 43), M.SmoothPlastic)
		end
	end
end
-- Alte Straßenbahn: ein Bett aus Kopfsteinen, darin zwei blanke Schienen mit dunkler Rille. z = Mitte des Gleises, felder = von X bis X
local function gleis(h: Zeug, z: number, felder: { { number } }, stein: Color3)
	for i, o in felder do
		local l, n = o[2] - o[1], math.max(1, math.floor((o[2] - o[1]) / 34 + 0.5))
		if h.platz() < n + 6 or not h.weiter() then return end
		for j = 1, n do
			local p = h.teil(V(l / n, 0.05, 6.2), CFrame.new(o[1] + (j - 0.5) * l / n, -0.011, z), if (i + j) % 2 == 0 then dunkler(stein, 0.1) else heller(stein, 0.06), M.Cobblestone, nil, "BD_Pflaster")
			p.Reflectance = 0.06
		end
		for _, s in { -1, 1 } do
			h.teil(V(l, 0.05, 0.62), CFrame.new((o[1] + o[2]) / 2, -0.0035, z + s * 1.55), c(40, 39, 38), M.Metal)
			h.teil(V(l, 0.06, 0.2), CFrame.new((o[1] + o[2]) / 2, 0.0025, z + s * 1.55 + 0.14), c(176, 172, 166), M.Metal).Reflectance = 0.25
			h.teil(V(l, 0.05, 0.12), CFrame.new((o[1] + o[2]) / 2, -0.004, z + s * 3.12), c(44, 43, 42), M.SmoothPlastic)
		end
	end
end
-- Dunkle, blank gefahrene Reifenspuren, immer zu zweit
local function reifen(h: Zeug, orte: { Bahn })
	for _, o in orte do
		if h.platz() < 2 or not h.weiter() then return end
		for _, s in { -1, 1 } do
			local quer = o[4] > o[3]
			local p = h.teil(if quer then V(1.05, 0.05, o[4]) else V(o[3], 0.05, 1.05), CFrame.new(o[1] + (if quer then s * 2.3 else 0), 0.0025, o[2] + (if quer then 0 else s * 2.3)), c(22, 24, 26), M.SmoothPlastic)
			p.Transparency = 0.86
		end
	end
end
-- Bordstein: einzelne Steine entlang aller Wegränder, auf der Seite zur Straße; davor steht Wasser in der Rinne. Wo sich Wege kreuzen oder etwas im Weg steht, bleibt er weg
local function bordstein(h: Zeug, lang: number, f: Color3, offen: { Vector3 }, gleise: boolean?)
	h.saat(83)
	for _, t in h.karte:GetDescendants() do
		if not t:IsA("BasePart") or t.Name ~= "Wegrand" then continue end
		local quer = t.Size.Z > t.Size.X -- läuft entlang Z
		local l = math.max(t.Size.X, t.Size.Z)
		local n = math.max(1, math.floor(l / lang + 0.5))
		local st = l / n
		for i = 1, n do
			if h.platz() < 2 or not h.weiter() then return end
			local v = (i - 0.5) * st - l / 2
			local x, z = t.Position.X + (if quer then 0 else v), t.Position.Z + (if quer then v else 0)
			local ton = h.z()
			-- Straßenseite: dort liegt keine Platte
			local a, b = h.boden(x + (if quer then 0.7 else 0), z + (if quer then 0 else 0.7)), h.boden(x - (if quer then 0.7 else 0), z - (if quer then 0 else 0.7))
			if (a > 0.09) == (b > 0.09) then continue end
			local s = if a > 0.09 then -1 else 1
			local gut = true
			for _, e in { -0.46, 0, 0.46 } do
				local ex, ez = x + (if quer then 0 else e * st), z + (if quer then e * st else 0)
				if not h.frei(ex, ez, 0.5) or h.boden(ex + (if quer then s * 0.7 else 0), ez + (if quer then 0 else s * 0.7)) > 0.09 then gut = false end
			end
			for _, o in offen do
				if math.abs(x - o.X) < o.Y and math.abs(z - o.Z) < o.Y then gut = false end
			end
			if not gut then continue end
			local m = s * 0.08
			h.teil(if quer then V(0.46, 0.25, st - 0.07) else V(st - 0.07, 0.25, 0.46), CFrame.new(x + (if quer then m else 0), 0.13 + (i % 2) * 0.012, z + (if quer then 0 else m)), dunkler(f, ton * 0.2), M.Concrete, nil, "BD_BetonFleck")
			if i % 2 == 0 and ton < 0.72 and not (gleise and quer and math.abs(z) < 34) then
				local r = s * 0.95
				local w = h.teil(if quer then V(1.1, 0.05, st * (1 + ton)) else V(st * (1 + ton), 0.05, 1.1), CFrame.new(x + (if quer then r else 0), 0.0095, z + (if quer then 0 else r)), c(34, 38, 42), M.SmoothPlastic)
				w.Transparency, w.Reflectance = 0.45, 0.2
			end
		end
	end
end
-- Abgefahrene Farbe: ein Balken aus zwei, drei verschieden langen Stücken
local function farbe(h: Zeug, x: number, z: number, l: number, b: number, entlangX: boolean, f: Color3)
	if h.platz() < 2 then return end
	local teilung = 0.35 + h.z() * 0.3
	local spalt = 0.12 + h.z() * 0.5
	local v = -l / 2
	for i = 1, 2 do
		local g = (if i == 1 then teilung else 1 - teilung) * l - spalt * 0.5
		local m = v + g / 2
		local px, pz = x + (if entlangX then m else 0), z + (if entlangX then 0 else m)
		v += g + spalt * 0.5
		if g < 0.3 or not h.frei(px, pz, math.min(g * 0.45, 1.2)) then continue end
		local y = hoehe(h, px, pz, if entlangX then g * 0.45 else b * 0.45, if entlangX then b * 0.45 else g * 0.45)
		local bb = b * (0.86 + h.z() * 0.14)
		h.teil(if entlangX then V(g, 0.05, bb) else V(bb, 0.05, g), CFrame.new(px, y + 0.034, pz), dunkler(f, h.z() * 0.22), M.SmoothPlastic)
	end
end
-- Zebrastreifen über einen Weg oder eine Straße: x, z = Mitte, zahl Balken nebeneinander
local function zebra(h: Zeug, x: number, z: number, zahl: number, lang: number, entlangX: boolean, f: Color3)
	for i = 1, zahl do
		local v = (i - (zahl + 1) / 2) * 1.9
		farbe(h, x + (if entlangX then 0 else v), z + (if entlangX then v else 0), lang, 1, entlangX, f)
	end
end
-- Straßenablauf am Bordstein: Rahmen und Gitterstäbe über einem dunklen Schacht
local function ablauf(h: Zeug, orte: { Vector3 }, f: Color3)
	for _, o in orte do
		if h.platz() < 7 or not h.weiter() or not h.frei(o.X, o.Z, 1.2) or h.boden(o.X, o.Z) > 0.03 then continue end
		local cf = CFrame.new(o.X, 0, o.Z) * CFrame.Angles(0, if o.Y > 0 then PI / 2 else 0, 0)
		h.teil(V(2.3, 0.05, 1.3), cf * CFrame.new(0, 0.026, 0), dunkler(f, 0.3), M.Metal)
		h.teil(V(2, 0.05, 1), cf * CFrame.new(0, 0.034, 0), c(10, 11, 12), M.SmoothPlastic)
		for i = -2, 2 do h.teil(V(0.17, 0.06, 1.02), cf * CFrame.new(i * 0.4, 0.045, 0), f, M.Metal) end
	end
end

-- Gullydeckel mit Rahmen
local function gullys(h: Zeug, orte: { Vector3 }, f: Color3)
	for _, o in orte do
		if h.platz() < 3 or not h.frei(o.X, o.Z, 1.4) then continue end
		local y = h.boden(o.X, o.Z)
		scheibe(h, o.X, o.Z, 2.7, y + 0.015, dunkler(f, 0.45), M.Metal)
		scheibe(h, o.X, o.Z, 2.3, y + 0.05, f, M.DiamondPlate)
	end
end

-- Leuchtende Reklame: kein glattes Rechteck, sondern ein alter Kasten aus Feldern – ein Feld ist ausgefallen, davor schräge Leuchtbahnen, unten Straßendreck
local function kaesten(h: Zeug, tot: Color3, bahn: Color3)
	h.saat(71)
	for _, t in h.karte:GetDescendants() do
		if not t:IsA("BasePart") or t.Name ~= "Werbetafel" or t.Material ~= M.Neon then continue end
		if h.platz() < 14 or not h.weiter() then return end
		-- Vorn ist dort, wo kein Block steht
		local quer = t.Size.X < t.Size.Z
		local b, hh, dick = if quer then t.Size.Z else t.Size.X, t.Size.Y, if quer then t.Size.X else t.Size.Z
		local vorn = if quer then t.CFrame.RightVector else t.CFrame.LookVector
		if drin(h, t.Position + vorn * 0.5, t) then vorn = -vorn end
		local cf = CFrame.lookAt(t.Position, t.Position - vorn) * CFrame.new(0, 0, dick / 2)
		local seite = if h.z() < 0.5 then -1 else 1
		local n = if b > 7 then 4 else 3
		local feld = b / n
		-- ausgefallenes Feld am Rand, die Stege zwischen den Feldern
		h.teil(V(feld - 0.08, hh - 0.1, 0.05), cf * CFrame.new(seite * (b - feld) / 2, 0, 0.016), tot, M.SmoothPlastic)
		for i = 1, n - 1 do h.teil(V(0.14, hh - 0.06, 0.07), cf * CFrame.new(-b / 2 + i * feld, 0, 0.026), c(34, 32, 32), M.Metal) end
		if h.stufe >= 3 then
			local l = (b - feld) * 0.86
			for i = 1, 3 do -- Leuchtbahnen: verschieden lang, leicht geneigt, eine davon dunkel
				local lang = l * (0.5 + h.z() * 0.4)
				local x = -seite * (feld / 2 + (h.z() - 0.5) * (l - lang) * 0.8)
				h.teil(V(lang, hh * (0.07 + h.z() * 0.06), 0.06), cf * CFrame.new(x, hh * (0.3 - i * 0.17), 0.05 + i * 0.006) * CFrame.Angles(0, 0, -seite * 0.07), if i == 2 then tot else bahn, if i == 2 then M.SmoothPlastic else M.Neon)
			end
			local dreck = h.teil(V(b - 0.02, hh * 0.16, 0.05), cf * CFrame.new(0, -hh * 0.41, 0.085), c(38, 34, 30), M.SmoothPlastic)
			dreck.Transparency = 0.45
			for _ = 1, 3 do
				local lauf = h.teil(V(0.1 + h.z() * 0.16, hh * (0.3 + h.z() * 0.5), 0.05), cf * CFrame.new((h.z() - 0.5) * b * 0.9, hh * (0.1 + h.z() * 0.08), 0.092 + h.z() * 0.002), c(38, 34, 30), M.SmoothPlastic)
				lauf.Transparency = 0.6
			end
		end
	end
end

-- Tote Reklamekästen an der Mauer: Rippen eines heruntergelassenen Ladens über die ganze Breite, ein Griffholm, zwei Führungen
local function laeden(h: Zeug, ab: number, f: Color3)
	local tafeln: { Vector3 } = {}
	for _, t in h.karte:GetDescendants() do
		if t:IsA("BasePart") and t.Name == "Werbetafel" then table.insert(tafeln, t.Position) end
	end
	for _, t in h.karte:GetDescendants() do
		if not t:IsA("BasePart") or t.Name ~= "Tafelrahmen" or math.max(t.Size.X, t.Size.Z) < ab then continue end
		local lebt = false
		for _, o in tafeln do lebt = lebt or (o - t.Position).Magnitude < 1.5 end
		if lebt then continue end
		if h.platz() < 12 or not h.weiter() then return end
		local p = t.Position
		local innen = if math.abs(p.X) / h.breite > math.abs(p.Z) / h.tiefe then V(-math.sign(p.X), 0, 0) else V(0, 0, -math.sign(p.Z))
		local cf = CFrame.lookAt(p, p - innen) * CFrame.new(0, 0, math.min(t.Size.X, t.Size.Z) / 2)
		local b, hh = math.max(t.Size.X, t.Size.Z), t.Size.Y
		local n = if h.stufe >= 3 then 6 else 2
		for i = 1, n do h.teil(V(b - 0.62, 0.09, 0.07), cf * CFrame.new(0, (i / (n + 1) - 0.5) * hh, 0.028), dunkler(f, 0.4), M.Metal) end
		for _, s in { -1, 0, 1 } do h.teil(V(0.26, hh - 0.08, 0.1), cf * CFrame.new(s * (b / 2 - 0.16), 0, 0.042), dunkler(f, 0.25), M.Metal) end
		h.teil(V(b + 0.2, 0.2, 0.16), cf * CFrame.new(0, -hh / 2 + 0.02, 0.05), dunkler(f, 0.5), M.Metal)
	end
end

-- Lampenkasten an einer Mauer im Feld (das Licht dazu steht in BildNeon.luau: strahler mit halle)
local function lampen(h: Zeug, orte: { { Vector3 } }, licht: Color3)
	for _, o in orte do
		if h.platz() < 3 then return end
		local cf = CFrame.lookAt(o[1], o[1] - o[2]) -- +Z zeigt von der Wand weg
		h.teil(V(1.5, 0.5, 0.48), cf * CFrame.new(0, 0, 0.27), c(56, 54, 52), M.Metal)
		h.teil(V(1.2, 0.12, 0.34), cf * CFrame.new(0, -0.27, 0.27), licht, M.Neon)
		h.teil(V(0.3, 0.9, 0.12), cf * CFrame.new(0, 0.3, 0.075), c(44, 42, 42), M.Metal)
	end
end

-- Papier, Pappe und Bretter am Fuß der Mauern und Wände
local function abfall(h: Zeug, zahl: number)
	h.saat(47)
	for _ = 1, zahl do
		if h.platz() < 1 or not h.weiter() then return end
		local x, z = (h.z() - 0.5) * (h.breite - 8), (h.z() - 0.5) * (h.tiefe - 8)
		if math.abs(x) < h.breite / 2 - 9 and math.abs(z) < h.tiefe / 2 - 9 and h.frei(x, z, 3.4) then continue end -- nur in Ecken und an Wänden
		if not h.frei(x, z, 0.9) then continue end
		local art = h.z()
		local g = if art < 0.6 then V(0.4 + h.z() * 0.5, 0.03, 0.5 + h.z() * 0.4) elseif art < 0.85 then V(1.1 + h.z(), 0.07, 0.9 + h.z() * 0.6) else V(0.3, 0.1, 2 + h.z() * 1.6)
		local f = if art < 0.6 then heller(c(120, 114, 100), h.z() * 0.2) elseif art < 0.85 then c(116, 90, 66) else c(98, 78, 60)
		h.teil(g, CFrame.new(x, hoehe(h, x, z, 0.8, 0.8) + g.Y / 2 + 0.03, z) * CFrame.Angles(0, h.z() * PI, 0), f, if art < 0.6 then M.SmoothPlastic elseif art < 0.85 then M.Cardboard else M.Wood)
	end
end

A["Neon-Distrikt"] = function(h: Zeug)
	h = AT.gehoben(h)
	-- Pfützen zuerst dort, wo die roten Reklamen hineinscheinen, und auf den Wegen zur Mitte
	pfuetzen(h, if h.stufe >= 3 then 24 else 6, {
		V(-153, 5.4, -89), V(17, 6, -88), V(39, 4.6, -90), V(-158, 5, 90), V(74, 6, 89), V(96, 4.4, 90), V(-165, 5, -12), V(165, 5, -19),
		V(-9, 4.6, 15), V(12, 5.2, -13), V(-140, 4.8, -56), V(-90, 5, -28),
	})
	local ROT, GELB = c(255, 58, 50), c(255, 170, 92)
	for _, o in { V(-155.8, 0, -97), V(14.2, 0, -97), V(42.5, 0, -97) } do spiegelung(h, o, V(0, 0, 1), 18, 17, ROT, 1) end
	for _, o in { V(-155.8, 0, 97), V(70.8, 0, 97), V(99.2, 0, 97) } do spiegelung(h, o, V(0, 0, -1), 18, 17, ROT, 1) end
	spiegelung(h, V(-173, 0, -15.7), V(1, 0, 0), 19, 17, ROT, 1)
	spiegelung(h, V(173, 0, -15.7), V(-1, 0, 0), 19, 17, ROT, 1)
	spiegelung(h, V(0, 0, 6), V(0, 0, 1), 9, 15, GELB, 0.7)
	spiegelung(h, V(0, 0, -6), V(0, 0, -1), 9, 15, GELB, 0.7)
	spiegelung(h, V(-76.8, 0, -8.6), V(1, 0, 0), 8, 12, GELB, 0.7)
	spiegelung(h, V(76.8, 0, 8.6), V(-1, 0, 0), 8, 12, GELB, 0.7)
	spiegelung(h, V(-42.5, 0, 97), V(0, 0, -1), 9, 14, GELB, 0.7)
	nasslicht(h, 0.8, { V(-111, 0, 0), V(111, 0, 0), V(0, 0, -66), V(0, 0, 44) })
	-- Straße: zwei Straßenbahngleise im Kopfsteinpflaster, dazwischen verschieden alter Asphalt, Bordsteine und Markierung
	if h.stufe >= 3 then
		for _, s in { -1, 1 } do gleis(h, s * 17, { { -171, -90.8 }, { -83.2, 83.2 }, { 90.8, 171 } }, c(96, 94, 90)) end
		bahnen(h, { { -48, 6.4, 58, 9, 0.82 }, { 48, -6.8, 58, 9, 1.14 }, { -132, -4, 70, 10, 1.12 }, { 132, 5.7, 70, 10, 0.82 }, { 28, 36, 66, 9, 0.8 }, { -36, -34, 70, 10, 1.12 }, { 46, -35, 62, 8, 0.84 }, { -46, 39, 60, 8, 1.14 },
			{ -132, 34, 66, 10, 0.8 }, { 132, -34, 66, 10, 1.12 }, { -132, -34, 66, 8, 0.84 }, { 132, 36, 66, 8, 0.82 }, { 0, 73, 96, 10, 0.8 }, { 12, -75, 96, 10, 1.12 }, { -132, 72, 70, 11, 1.12 }, { 132, -74, 70, 11, 0.8 }, { 132, 76, 66, 9, 0.8 }, { -132, -74, 66, 9, 0.84 } }, c(70, 76, 74))
		reifen(h, { { -50, -6, 60, 1 }, { 50, 6, 60, 1 }, { -130, 6.5, 74, 1 }, { 130, -6, 74, 1 }, { -4, 86, 130, 1 }, { 6, -86, 130, 1 }, { -40, 30, 60, 1 }, { 40, -28, 60, 1 } })
		h.saat(89)
		local MARKE = c(142, 136, 122)
		for _, x in { -87, 87 } do zebra(h, x, 0, 13, 5.4, true, MARKE) end
		for _, z in { -72, 72 } do zebra(h, 0, z, 7, 5.4, true, MARKE) end
		for _, s in { -1, 1 } do
			for _, q in { -1, 1 } do farbe(h, s * (87 + q * 6.6), q * s * 6.6, 9, 0.5, false, MARKE) end -- Haltelinien
			for i = -12, 12 do
				if math.abs(math.abs(i * 13.4) - 87) > 7 then farbe(h, i * 13.4, s * 26, 4.4, 0.32, true, MARKE) end
			end
		end
		bordstein(h, 8.6, c(124, 124, 122), { V(-87, 8, 0), V(87, 8, 0) }, true)
		ablauf(h, { V(-34, 0, 48.4), V(52, 0, 48.4), V(-52, 0, -48.4), V(34, 0, -48.4), V(-130, 0, 57.4), V(130, 0, -57.4), V(-82.4, 1, 30), V(82.4, 1, -30), V(120, 0, 48.4), V(-120, 0, -48.4) }, c(100, 98, 94))
	end
	gullys(h, { V(-87, 0, -30), V(87, 0, 30), V(-30, 0, 53), V(30, 0, -53), V(-120, 0, -53), V(120, 0, 53) }, c(92, 90, 88))
	lampen(h, { { V(0, 12.4, 5.17), V(0, 0, 1) }, { V(0, 12.4, -5.05), V(0, 0, -1) }, { V(-77.36, 7.53, -8.6), V(1, 0, 0) }, { V(77.44, 7.53, 8.6), V(-1, 0, 0) } }, c(255, 206, 146))
	for _, s in { -1, 1 } do -- Deckenlampen der offenen Hallen: Blechwanne mit einer Röhre
		h.teil(V(3.2, 0.24, 0.7), CFrame.new(s * 112, 8.12, s * -29.5), c(86, 84, 80), M.Metal)
		h.teil(V(2.9, 0.12, 0.3), CFrame.new(s * 112, 7.96, s * -29.5), c(255, 206, 146), M.Neon)
	end
	kaesten(h, c(58, 28, 28), c(206, 84, 62))
	laeden(h, 12, c(120, 118, 112))
	if h.stufe >= 3 then tafeln(h, { V(0, 0, -66) }, { c(150, 126, 142), c(134, 114, 132), c(162, 140, 152) }, "BD_Platten") end
	kisten(h, 2.2, 0.62, c(86, 78, 70), { c(80, 84, 74), c(84, 82, 78), c(98, 90, 76) })
	flicken(h, if h.stufe >= 3 then 14 else 4, c(108, 106, 104))
	if h.stufe >= 3 then risse(h, 26) end
	abfall(h, if h.stufe >= 3 then 230 else 30)
end

A["Neonkreuzung"] = function(h: Zeug)
	h = AT.gehoben(h)
	pfuetzen(h, if h.stufe >= 3 then 26 else 6, {
		V(27, 5.4, -54), V(-52, 5, -55), V(-29, 5.6, 54), V(56, 5, 55), V(-104, 5, -28), V(104, 5, 31), V(-16, 4.6, 7), V(15, 5, -10), V(-40, 4.6, -12), V(40, 4.6, 8),
	})
	local WEISS, GELB, TUERKIS = c(196, 236, 218), c(255, 160, 64), c(70, 214, 214)
	for _, o in { V(27, 0, -62.4), V(-54, 0, -62.4), V(81, 0, -62.4) } do spiegelung(h, o, V(0, 0, 1), 9, 14, WEISS, 0.7) end
	for _, o in { V(-27, 0, 62.4), V(54, 0, 62.4), V(-81, 0, 62.4) } do spiegelung(h, o, V(0, 0, -1), 9, 14, WEISS, 0.7) end
	for _, x in { 13.6, 94.9 } do spiegelung(h, V(x, 0, -62.4), V(0, 0, 1), 16, 15, GELB, 0.68) end
	for _, x in { -94.9, -13.6, 13.6 } do spiegelung(h, V(x, 0, 62.4), V(0, 0, -1), 16, 15, GELB, 0.68) end
	for _, x in { -94.9, -40.7, 67.8 } do spiegelung(h, V(x, 0, -62.4), V(0, 0, 1), 16, 15, TUERKIS, 0.9) end
	spiegelung(h, V(-111.6, 0, -14.8), V(1, 0, 0), 17, 15, TUERKIS, 0.9)
	spiegelung(h, V(111.6, 0, -14.8), V(-1, 0, 0), 17, 15, TUERKIS, 0.9)
	nasslicht(h, 0.72, { V(-24, 0, -42), V(24, 0, -42), V(0, 0, 0) })
	-- Straße: verschieden alte Bahnen zwischen den Wegen, Bordsteine, Fahrspuren, Markierung
	if h.stufe >= 3 then
		bahnen(h, { { -84, 15, 44, 9, 0.8 }, { -30, -16, 38, 8.4, 1.22 }, { 32, 21, 37, 8, 0.8 }, { 85, -13, 46, 10, 1.22 }, { 31, -25.4, 38, 7, 0.82 }, { -86, -21, 44, 8, 1.2 }, { 84, 8, 40, 7, 0.82 }, { -31, 8.6, 34, 6, 0.8 },
			{ -84, 50, 44, 9, 1.22 }, { 6, 55, 70, 8, 0.8 }, { 84, 48, 44, 9, 0.8 }, { -84, -46, 44, 9, 0.8 }, { 84, -52, 44, 10, 1.22 }, { 0, -57.4, 74, 7, 0.82 } }, c(70, 78, 83))
		reifen(h, { { -86, 7, 40, 1 }, { 33, 7.4, 32, 1 }, { -32, -7.4, 32, 1 }, { 86, -7, 40, 1 }, { -2, 47, 90, 1 }, { 4, -55, 86, 1 } })
		h.saat(89)
		local MARKE = c(150, 154, 146)
		for _, x in { -56.2, 56.2 } do zebra(h, x, 0, 11, 5.4, true, MARKE) end
		for _, z in { -51, 51 } do zebra(h, 0, z, 6, 5, true, MARKE) end
		for _, s in { -1, 1 } do
			for _, q in { -1, 1 } do farbe(h, s * (56.2 + q * 6.3), q * s * 6.4, 8.6, 0.5, false, MARKE) end -- Haltelinien
			for i = -10, 10 do
				if math.abs(math.abs(i * 10.6) - 56.2) > 6 then farbe(h, i * 10.6, s * 14.2, 4, 0.32, true, MARKE) end
			end
		end
		bordstein(h, 6.2, c(128, 134, 134), { V(-56.2, 7, 0), V(56.2, 7, 0) })
		ablauf(h, { V(-20, 0, 29.7), V(38, 0, 29.7), V(-38, 0, -29.7), V(20, 0, -29.7), V(-84, 0, 38.8), V(76, 0, -38.8), V(-51.8, 1, 22), V(51.8, 1, -22), V(70, 0, 29.7), V(-70, 0, -29.7) }, c(98, 102, 102))
	end
	gullys(h, { V(-56, 0, -14), V(56, 0, 14), V(-14, 0, 34), V(14, 0, -34), V(-90, 0, 34), V(90, 0, -34) }, c(88, 92, 92))
	if h.stufe >= 3 then
		tafeln(h, { V(-24, 0, -42), V(24, 0, -42) }, { c(150, 132, 146), c(134, 122, 138), c(162, 146, 154) }, "BD_Platten")
		tafeln(h, { V(0, 0, 0) }, { c(84, 90, 128), c(76, 82, 118), c(94, 100, 138) }, "BD_Platten")
		lisenen(h, 40, c(112, 120, 118))
	end
	kaesten(h, c(36, 44, 44), c(120, 158, 132))
	laeden(h, 12, c(116, 122, 120))
	kisten(h, 2.2, 0.7, c(122, 98, 50), { c(60, 86, 88), c(84, 90, 92), c(120, 96, 52) })
	flicken(h, if h.stufe >= 3 then 12 else 4, c(102, 107, 108))
	if h.stufe >= 3 then risse(h, 16) end
	abfall(h, if h.stufe >= 3 then 170 else 24)
end

return A
