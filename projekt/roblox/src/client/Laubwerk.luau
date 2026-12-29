--!strict
-- Laubwerk: Büschel an den Kronen der Bäume und Palmen (nur „Hoch“). Der Server stellt eine Krone aus drei bis fünf glatten Wolken hin; hier wachsen Blattschöpfe
-- heraus, in helleren, dunkleren und wärmeren Tönen. Palmen bekommen hängende, trockene Wedel unter dem Schopf und junge darüber.
-- Kein Büschel ragt weiter aus der Krone als ihr durchlässiger Saum (ein Viertel der halben Breite, tests/huellen): Wer dagegen schießt, trifft wie bisher.
-- Anbau.luau ruft L.bauen auf, wenn das Bild der Karte „laub“ bestellt (shared/Bildart.luau).
local Form = require(game:GetService("ReplicatedStorage").Shared.Form)

local L = {}
L.SAUM = 0.25 -- so weit darf ein Büschel höchstens vorstehen (Anteil der halben Breite)
L.zahl = 0

local function ton(f: Color3, x: number): Color3
	-- fünf Töne: Schatten, satt, wie die Krone, hell, von der Sonne gewärmt
	if x < 0.24 then return Color3.new(f.R * 0.74, f.G * 0.7, f.B * 0.74) end
	if x < 0.46 then return Color3.new(f.R * 0.9, f.G * 0.84, f.B * 0.87) end
	if x < 0.62 then return f end
	if x < 0.84 then return f:Lerp(Color3.new(1, 1, 1), 0.34) end
	return f:Lerp(Color3.new(1, 0.93, 0.8), 0.3)
end

local function sammeln(karte: Instance): { BasePart }
	local kronen: { BasePart } = {}
	for _, t in karte:GetDescendants() do
		if t:IsA("BasePart") and (t.Name == "Krone" or t.Name == "Palmwedel") and t.Transparency < 1 then table.insert(kronen, t) end
	end
	return kronen
end
-- So viele Schöpfe wird L.bauen setzen
function L.bedarf(karte: Instance, je: number, wedel: number): number
	local n = 0
	for _, t in sammeln(karte) do n += if t.Name == "Palmwedel" then wedel else je end
	return n
end

function L.bauen(karte: Instance, je: number, wedel: number, eltern: Instance, weiter: () -> boolean)
	L.zahl = 0
	local kronen = sammeln(karte)
	local function schopf(cf: CFrame, g: Vector3, f: Color3)
		local p = Instance.new("Part")
		p.Name = "Laubschopf"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Size, p.CFrame, p.Color, p.Material = g, cf, f, Enum.Material.SmoothPlastic
		Form.netz(p, "blatt")
		p.Parent = eltern
		L.zahl += 1
	end
	for nr, t in kronen do
		local s = math.floor(math.abs(t.Position.X * 91.3 + t.Position.Y * 17.9 + t.Position.Z * 43.1)) % 99991 + 7
		local function q(): number
			s = (s * 16807) % 2147483647
			return s / 2147483647
		end
		q()
		local g, f = t.Size, t.Color
		if t.Name == "Palmwedel" then
			for i = 1, wedel do -- unter dem Schopf hängend und trocken, darüber schmal und jung
				local alt = i % 2 == 1
				local k = if alt then 0.86 - q() * 0.1 else 0.6 + q() * 0.12
				schopf(t.CFrame * CFrame.new(0, g.Y * (if alt then -0.13 else 0.12), 0) * CFrame.Angles((q() - 0.5) * 0.16, 0.4 + i * 0.7, (q() - 0.5) * 0.16), Vector3.new(g.X * k, g.Y * (if alt then 1.1 else 0.95), g.Z * k),
					if alt then f:Lerp(Color3.fromRGB(150, 122, 74), 0.5) else f:Lerp(Color3.fromRGB(176, 186, 104), 0.45))
			end
		else
			for i = 1, je do
				-- gleichmäßig um die Krone verteilt, mehr an den Seiten und oben: Von unten schaut man auf den Bauch der Wolke
				local w = i * 2.39996 + q() * 0.9 + nr
				local hoch = -0.45 + 1.25 * ((i - 0.5) / je) + (q() - 0.5) * 0.2
				local r = math.sqrt(math.max(0.05, 1 - hoch * hoch))
				local aus = Vector3.new(math.cos(w) * r, hoch, math.sin(w) * r)
				local ort = t.CFrame * CFrame.new(aus.X * g.X * 0.41, aus.Y * g.Y * 0.4, aus.Z * g.Z * 0.41)
				local weg = t.CFrame:VectorToWorldSpace(aus)
				local seit = weg:Cross(Vector3.new(0, 1, 0.01)).Unit
				local b = g.X * (0.36 + q() * 0.2)
				schopf(CFrame.fromMatrix(ort.Position, seit, weg) * CFrame.Angles(0, q() * 6, 0), Vector3.new(b, b * 0.42, b), ton(f, ((i - 1 + q() * 0.7) / je + nr * 0.37) % 1)) -- reihum, damit jede Krone verschiedene Töne bekommt
			end
		end
		if nr % 6 == 0 and not weiter() then return end
	end
end

return L
