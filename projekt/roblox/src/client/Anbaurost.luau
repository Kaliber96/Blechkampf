--!strict
-- Anbaurost: eigene Anbauten der Karten Containerhafen und Schrottplatz. Anbau.luau ruft die Funktion mit dem Namen der Karte auf, wenn ihr Bild einen Eintrag
-- „anbau“ hat (Vorrat an Teilen je Stufe). Das Werkzeug erklärt shared/Bildart.luau (Anbauzeug).
-- Grenzen: am Boden höchstens 0,55 Studs hoch, an oder auf einem festen Block höchstens 0,6 Studs weit; nichts davon ist fest, nichts hält einen Schuss auf.
local Bildart = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Bildart"))
local Weichfleck = require(script.Parent.Weichfleck)

local A = {} :: Bildart.Eigenbau

local c, V, CF, W = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local PI = math.pi
local METALL, ROSTIG, HOLZ, STOFF, GLATT, GUMMI, BETON = Enum.Material.Metal, Enum.Material.CorrodedMetal, Enum.Material.Wood, Enum.Material.Leather, Enum.Material.SmoothPlastic, Enum.Material.Rubber, Enum.Material.Concrete
local WALZE = Enum.PartType.Cylinder
local ROST = c(112, 70, 50)

type Zeug = Bildart.Anbauzeug
local function mal(f: Color3, x: number): Color3 return Color3.new(math.min(1, f.R * x), math.min(1, f.G * x), math.min(1, f.B * x)) end
local function wuerfel(t: BasePart): number return math.abs(t.Position.X * 31 + t.Position.Z * 57) + t.Size.X * 7 end -- fester Zufall je Block

-- Holzkiste: Leisten rundum und eine schräge Strebe
local function lattung(h: Zeug, t: BasePart, farbe: Color3)
	for i, s in h.seiten(t) do
		if h.platz() < 6 then return end
		-- zwei gegenüberliegende Seiten greifen über die Ecken, die anderen beiden enden dahinter: So liegen nie zwei Flächen genau übereinander
		local lang = if i % 2 == 1 then s.b + 0.24 else s.b - 0.03
		local d, f = 0.4, mal(farbe, 0.92 + h.z() * 0.16)
		for _, q in { -1, 1 } do
			h.teil(V(lang, d, 0.12), s.cf * CF(0, q * (s.h / 2 - d / 2 - 0.02), 0.06), f, HOLZ)
			h.teil(V(d, s.h - d * 2 - 0.06, 0.1), s.cf * CF(q * (s.b / 2 - d / 2 - 0.04), 0, 0.05), mal(f, 0.94), HOLZ)
		end
		if i % 2 == 1 then
			local b, hh = s.b - d * 2, s.h - d * 2
			h.teil(V(math.sqrt(b * b + hh * hh) - 0.5, d * 0.9, 0.08), s.cf * CF(0, 0, 0.04) * W(0, 0, math.atan2(hh, b) * (if h.z() < 0.5 then 1 else -1)), mal(f, 0.88), HOLZ)
		end
	end
end
-- Plane über einer Kiste: Deckel und vier Lappen, unten ungleich lang, mit einem Gurt
local function plane(h: Zeug, t: BasePart, farbe: Color3)
	local g = t.Size
	h.teil(V(g.X + 0.34, 0.12, g.Z + 0.34), t.CFrame * CF(0, g.Y / 2 + 0.07, 0), mal(farbe, 1.06), STOFF)
	for _, s in h.seiten(t) do
		if h.platz() < 4 then return end
		local n = 3
		for i = 1, n do
			local l, b = s.h * (0.34 + h.z() * 0.3), (s.b + 0.3) / n
			h.teil(V(b, l, 0.1), s.cf * CF((i - (n + 1) / 2) * b, s.h / 2 - l / 2 + 0.08, 0.2 + (i % 2) * 0.05), mal(farbe, 0.86 + (i % 2) * 0.12 + h.z() * 0.05), STOFF)
		end
	end
	h.teil(V(0.22, 0.05, g.Z + 0.52), t.CFrame * CF(g.X * 0.2, g.Y / 2 + 0.15, 0), c(96, 84, 60), STOFF)
end
-- Rostnasen und abgeplatzter Lack an einem Blechkasten; vor = so weit stehen Rippen schon vor
local function rost(h: Zeug, s: Bildart.Seite, zahl: number, vor: number, grund: Color3, tief: number?)
	for i = 1, zahl do
		if h.platz() < 2 then return end
		local x, l, b = ((i - 0.5 + (h.z() - 0.5) * 0.8) / zahl - 0.5) * (s.b - 1), math.min(tief or 99, 0.7 + h.z() * h.z() * (s.h * 0.55)), 0.14 + h.z() * 0.3
		local f = grund:Lerp(ROST, 0.5 + h.z() * 0.3)
		h.teil(V(b, l * 0.5, 0.03), s.cf * CF(x, s.h / 2 - 0.3 - l * 0.25, vor + 0.02), f, METALL)
		h.teil(V(b * 0.45, l, 0.02), s.cf * CF(x + 0.02, s.h / 2 - 0.3 - l / 2, vor + 0.012), f, METALL)
	end
end
-- Schienen eines Krans: zwei Stränge im Beton, mit Lücken, wo etwas steht oder ein Weg quert
local function schiene(h: Zeug, z0: number, von: number, bis: number)
	local lang = 6
	for i = 0, math.floor((bis - von) / lang) - 1 do
		if h.platz() < 4 then return end
		local x = von + (i + 0.5) * lang
		if not (h.frei(x - 2.6, z0, 0.9) and h.frei(x, z0, 0.9) and h.frei(x + 2.6, z0, 0.9)) then continue end
		if h.boden(x - 2.9, z0) > 0.02 or h.boden(x, z0) > 0.02 or h.boden(x + 2.9, z0) > 0.02 then continue end
		h.teil(V(lang, 0.05, 1.5), CF(x, 0.012, z0), c(92, 86, 78), BETON)
		for _, q in { -0.34, 0.34 } do h.teil(V(lang - 0.05, 0.12, 0.16), CF(x, 0.05, z0 + q), if q < 0 then c(118, 84, 62) else c(132, 122, 112), METALL) end
	end
end
-- Steine und andere niedrige Dinge der Karte, einmal gesammelt: Sie stehen nicht in h.boden, würden aber aus einem Kantholz ragen
type Klein = { t: BasePart, x: number, z: number, r: number }
local function kleinkram(h: Zeug): { Klein }
	local l: { Klein } = {}
	for i, t in h.karte:GetDescendants() do
		if i % 200 == 0 and not h.weiter() then return l end
		if not t:IsA("BasePart") or t.CanCollide or t.Transparency > 0.95 then continue end
		local p, r = t.Position, t.Size.Magnitude / 2
		if p.Y < 0.4 and p.Y > -1 and p.Y + math.min(r, t.Size.Y / 2) > 0.16 then table.insert(l, { t = t, x = p.X, z = p.Z, r = r + 2.4 }) end
	end
	return l
end
-- Was am Fuß einer Wand liegt. Gibt zurück, ob etwas hinkam
local function liegt(h: Zeug, klein: { Klein }, art: string, x: number, z0: number, w: number)
	local boden = h.boden(x, z0)
	local o = CF(x, boden, z0) * W(0, w, 0)
	local da: { BasePart } = {}
	for _, q in klein do
		if math.abs(q.x - x) < q.r and math.abs(q.z - z0) < q.r then table.insert(da, q.t) end
	end
	for i = -4, 4 do
		for j = -2, 2 do
			local p = o * Vector3.new(i * 0.45, 0, j * 0.35)
			if h.boden(p.X, p.Z) > 0.16 then return end -- da liegt schon etwas (Palette, Gitter)
			for _, t in da do
				local q = t.CFrame:PointToObjectSpace(Vector3.new(p.X, t.Position.Y, p.Z))
				if math.abs(q.X) < t.Size.X / 2 + 0.15 and math.abs(q.Z) < t.Size.Z / 2 + 0.15 then return end
			end
		end
	end
	if art == "reifen" then
		h.teil(V(0.42, 1.7, 1.7), o * CF(0, 0.16, 0) * W(0, 0, PI / 2), c(48, 48, 48), GUMMI, WALZE)
		h.teil(V(0.44, 0.9, 0.9), o * CF(0, 0.17, 0) * W(0, 0, PI / 2), c(96, 80, 68), ROSTIG, WALZE)
		if h.platz() > 1 and h.z() < 0.5 then h.teil(V(0.4, 1.6, 1.6), o * CF(1.5, 0.16, 0.6) * W(0, 0, PI / 2), c(56, 55, 54), GUMMI, WALZE) end
	elseif art == "kantholz" then
		for i = 1, 3 do h.teil(V(3.2 + h.z(), 0.2, 0.3), o * CF((h.z() - 0.5) * 0.7, 0.1, (i - 2) * 0.44) * W(0, (h.z() - 0.5) * 0.16, 0), mal(c(126, 104, 80), 0.85 + h.z() * 0.3), HOLZ) end
		h.teil(V(3, 0.14, 0.28), o * CF(0.2, 0.29, 0.1) * W(0, 0.24, 0), c(118, 96, 74), HOLZ)
	elseif art == "blech" then
		h.teil(V(2.6 + h.z(), 0.06, 1.7), o * CF(0, 0.1, 0) * W(0.05, 0, 0.03), mal(c(126, 92, 72), 0.85 + h.z() * 0.3), ROSTIG)
		h.teil(V(2, 0.06, 1.4), o * CF(0.7, 0.2, 0.3) * W(-0.04, 0.5, 0.06), mal(c(112, 116, 114), 0.85 + h.z() * 0.3), METALL)
	elseif art == "tau" then
		for i = 1, 3 do h.teil(V(0.16, 1.7 - i * 0.14, 1.7 - i * 0.14), o * CF(0.03 * i, 0.08 + (i - 1) * 0.14, 0) * W(0, 0, PI / 2), mal(c(132, 114, 84), 0.86 + i * 0.07), STOFF, WALZE) end
		h.teil(V(0.52, 0.62, 0.62), o * CF(0, 0.12, 0) * W(0, 0, PI / 2), c(58, 50, 40), STOFF, WALZE)
	elseif art == "oel" and Weichfleck.geht() then
		for i = 1, 3 do -- ein weicher Fleck, daneben zwei dünne Rostschuppen
			local g, qx, qz = h.z(), (h.z() - 0.5) * 2, (h.z() - 0.5) * 1.6
			if i == 1 then Weichfleck.fleck(h, o.X, o.Z, 1.5 + g * 0.7, c(58, 54, 50), "oel") continue end
			local p = (o * CF(qx, 0, qz)).Position
			local hoch = h.boden(p.X, p.Z)
			if hoch < 0.16 then h.teil(V(0.4 + g * 0.4, 0.02, 0.3 + g * 0.3), CF(p.X, hoch - 0.0085 + (i - 1) * 0.03, p.Z) * W(0, qx * 3, 0), mal(ROST, 0.8 + g * 0.4), ROSTIG) end
		end
	elseif art == "oel" then
		for i = 1, 3 do
			local d = (2.6 - i * 0.5) * (0.8 + h.z() * 0.5)
			local p = (o * CF((h.z() - 0.5) * 2, 0, (h.z() - 0.5) * 1.6)).Position
			local hoch = h.boden(p.X, p.Z)
			if hoch < 0.16 then h.teil(V(0.02, d, d), CF(p.X, hoch - 0.009 + i * 0.03, p.Z) * W(0, 0, PI / 2), mal(c(72, 68, 62), 0.85 + i * 0.1), GLATT, WALZE) end
		end
	else -- Schutt: Brocken und Rostschuppen
		for i = 1, 5 do
			local d = 0.18 + h.z() * h.z() * 0.28
			local cf = o * CF((h.z() - 0.5) * 2.4, d * 0.28, (h.z() - 0.5) * 1.2) * W(h.z() * 0.4, h.z() * 6, h.z() * 0.4)
			if h.boden(cf.X, cf.Z) > 0.16 then continue end -- hier liegt ein Stein der Karte
			local p = h.teil(V(d * 1.5, d * 0.8, d), cf, if i % 2 == 0 then c(124, 120, 112) else c(118, 84, 64), BETON)
			h.netz(p, "fels")
		end
	end
end
-- Den Fuß der Blöcke entlang Dinge verteilen; was dran ist, sagt die Reihenfolge in „arten“
local function amFuss(h: Zeug, arten: { string }, dicht: number, rest: number)
	local nr = 0
	local klein = kleinkram(h)
	for _, t in h.bloecke do
		if not h.weiter() then return end
		h.saat(wuerfel(t) * 3 + 5)
		for _, s in h.seiten(t) do
			local n = math.max(1, math.floor(s.b / 14 + 0.5))
			for i = 1, n do
				if h.platz() < rest then return end
				local wo, will, dreh = (i - 0.5 + (h.z() - 0.5) * 0.6) / n - 0.5, h.z(), (h.z() - 0.5) * 0.5
				if s.b < 3 or will > dicht then continue end
				local p = (s.cf * CF(wo * (s.b - 2), 0, 1.35)).Position
				if not h.frei(p.X, p.Z, 1.15) then continue end
				nr += 1
				local v = s.cf.LookVector
				liegt(h, klein, arten[1 + nr % #arten], p.X, p.Z, math.atan2(v.X, v.Z) + dreh)
			end
		end
	end
end

-- ---------- Containerhafen ----------
A["Containerhafen"] = function(h: Zeug)
	local hoch = h.stufe >= 3
	local planen = 0
	for _, t in h.bloecke do
		if not h.weiter() then return end
		if t.Name ~= "Kiste" or t:IsA("Part") and t.Shape == WALZE then continue end
		h.saat(wuerfel(t))
		local g = t.Size
		local lang = math.max(g.X, g.Z)
		if lang > 9 and g.Y > 4 then -- Container
			for _, s in h.seiten(t) do rost(h, s, if hoch then math.floor(s.b / 1.7) else 1, 0.135, t.Color) end
			if hoch then
				h.teil(V(g.X * 0.5, 0.06, g.Z * 0.6), t.CFrame * CF(g.X * 0.1, g.Y / 2 + 0.17, 0), c(122, 90, 70), ROSTIG)
			end
		elseif g.Y > 2.4 and lang < 6 then -- Holzkisten: jede zweite unter einer Plane
			if hoch and h.z() < 0.42 and planen < 6 then
				planen += 1
				plane(h, t, if planen % 2 == 0 then c(98, 112, 108) else c(132, 124, 104))
			elseif hoch then
				lattung(h, t, c(138, 116, 90))
			end
		end
	end
	if hoch then
		for _, z0 in { -48.5, 48.5 } do schiene(h, z0, -96, 96) end
	end
	if hoch then -- Felge in jedem Reifen, der an der Mauer hängt: Sonst sieht man nur eine schwarze Scheibe
		for i, t in h.karte:GetDescendants() do
			if i % 200 == 0 and not h.weiter() then return end
			if h.platz() < 200 then break end
			if t:IsA("BasePart") and (t.Name == "Reifenfender" or t.Name == "Fender") and t.Transparency < 1 then
				h.teil(V(t.Size.X + 0.024, t.Size.Y * 0.5, t.Size.Y * 0.5), t.CFrame, mal(c(128, 98, 76), 0.86 + (i % 5) * 0.06), ROSTIG, WALZE)
			end
		end
	end
	amFuss(h, if hoch then { "tau", "oel", "schutt", "kantholz", "blech", "reifen", "oel", "schutt" } else { "tau", "kantholz", "oel" }, if hoch then 0.62 else 0.3, 8)
end

-- ---------- Schrottplatz ----------
-- Gepresster Ballen: aus dem Würfel stehen verbeulte Bleche in allen Lackfarben heraus
local LACK = { c(134, 94, 78), c(110, 115, 116), c(146, 130, 102), c(132, 130, 122), c(116, 117, 104), c(116, 94, 78) } -- verwittert: Kräftige Töne sahen aus wie aufgeklebtes Papier
local function ballen(h: Zeug, t: BasePart, zahl: number)
	for _, s in h.seiten(t) do
		for i = 1, zahl do
			if h.platz() < 3 then return end
			local b, hh = 0.9 + h.z() * (s.b * 0.38), 0.35 + h.z() * 0.7
			local x, y = (h.z() - 0.5) * (s.b - b - 0.2), ((i - 0.5) / zahl - 0.5) * (s.h - 0.7)
			h.teil(V(b, hh, 0.1 + h.z() * 0.12), s.cf * CF(x, y, 0.09) * W((h.z() - 0.5) * 0.24, (h.z() - 0.5) * 0.1, (h.z() - 0.5) * 0.4), mal(LACK[1 + math.floor(h.z() * #LACK) % #LACK], 0.8 + h.z() * 0.3), if i % 2 == 0 then ROSTIG else METALL)
		end
	end
end
A["Schrottplatz"] = function(h: Zeug)
	local hoch = h.stufe >= 3
	for _, t in h.bloecke do
		if not h.weiter() then return end
		if t.Name ~= "Kiste" or t:IsA("Part") and t.Shape == WALZE then continue end
		h.saat(wuerfel(t))
		local g = t.Size
		local lang = math.max(g.X, g.Z)
		if lang > 9 and g.Y > 4 then -- Presse: Rostnasen
			for _, s in h.seiten(t) do rost(h, s, if hoch then math.floor(s.b / 2) else 1, 0.06, t.Color, 1.1) end
		elseif g.Y > 4 and lang < 6 then
			ballen(h, t, if hoch then 6 else 2)
		end
	end
	amFuss(h, if hoch then { "blech", "schutt", "reifen", "oel", "schutt", "blech", "kantholz", "reifen" } else { "blech", "reifen", "oel" }, if hoch then 0.7 else 0.3, 8)
end

return A
