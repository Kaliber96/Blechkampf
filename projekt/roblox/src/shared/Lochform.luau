--!strict
-- Löcher in Wänden, als reine Rechnung: Aus einem Kasten wird ein kleinerer herausgeschnitten, übrig bleiben höchstens sechs neue Kästen.
-- Der Server schneidet so die Wände (server/Sprengung.luau), jeder Rechner danach seinen eigenen Wandschmuck (client/Sprengbild.luau).
-- Alles in den Achsen des Teils: Mitte = 0, halbe Größe nach jeder Seite. Achse 1 = X, 2 = Y, 3 = Z.
local F = {}

export type Kasten = { m: Vector3, g: Vector3 } -- Mitte und Größe im Maß des Teils

local function achse(v: Vector3, i: number): number return if i == 1 then v.X elseif i == 2 then v.Y else v.Z end
F.achse = achse

-- g = Größe des Teils, lo/hi = Ecken des Lochs, folge = Reihenfolge der Schnitte (was zuerst kommt, behält die längsten Stücke),
-- mini = dünner bleibt je Achse nichts stehen (der Rest fällt mit ins Loch). Gibt nil zurück, wenn das Loch das Teil nicht trifft;
-- dazu das Loch, wie es wirklich wird.
function F.rest(g: Vector3, lo: Vector3, hi: Vector3, folge: { number }, mini: Vector3): ({ Kasten }?, Vector3, Vector3)
	local a, b = { 0, 0, 0 }, { 0, 0, 0 } -- das Loch
	local u, o = { -g.X / 2, -g.Y / 2, -g.Z / 2 }, { g.X / 2, g.Y / 2, g.Z / 2 } -- was noch zu zerlegen ist
	for i = 1, 3 do
		local x, y = math.max(u[i], achse(lo, i)), math.min(o[i], achse(hi, i))
		if y - x < 0.05 then return nil, lo, hi end
		if x - u[i] < achse(mini, i) then x = u[i] end
		if o[i] - y < achse(mini, i) then y = o[i] end
		a[i], b[i] = x, y
	end
	local liste: { Kasten } = {}
	local function dazu(l: { number }, h: { number })
		table.insert(liste, { m = Vector3.new((l[1] + h[1]) / 2, (l[2] + h[2]) / 2, (l[3] + h[3]) / 2), g = Vector3.new(h[1] - l[1], h[2] - l[2], h[3] - l[3]) })
	end
	for _, i in folge do
		if a[i] > u[i] then
			local h = table.clone(o)
			h[i] = a[i]
			dazu(u, h)
			u[i] = a[i]
		end
		if b[i] < o[i] then
			local l = table.clone(u)
			l[i] = b[i]
			dazu(l, o)
			o[i] = b[i]
		end
	end
	return liste, Vector3.new(a[1], a[2], a[3]), Vector3.new(b[1], b[2], b[3])
end

-- Berühren sich zwei Kästen mit einer Fläche (nicht nur an einer Kante)?
function F.beruehrt(p: Kasten, q: Kasten): boolean
	local dx = (p.g.X + q.g.X) / 2 - math.abs(p.m.X - q.m.X)
	local dy = (p.g.Y + q.g.Y) / 2 - math.abs(p.m.Y - q.m.Y)
	local dz = (p.g.Z + q.g.Z) / 2 - math.abs(p.m.Z - q.m.Z)
	if dx < -0.02 or dy < -0.02 or dz < -0.02 then return false end
	local schmal = (if dx < 0.15 then 1 else 0) + (if dy < 0.15 then 1 else 0) + (if dz < 0.15 then 1 else 0)
	return schmal <= 1
end

function F.raum(g: Vector3): number return g.X * g.Y * g.Z end

-- Liegt der Punkt in diesem Kasten (mit Rand)?
local abs, max = math.abs, math.max
function F.darin(cf: CFrame, g: Vector3, p: Vector3, rand: number): boolean
	local q = cf:PointToObjectSpace(p)
	return abs(q.X) <= g.X / 2 + rand and abs(q.Y) <= g.Y / 2 + rand and abs(q.Z) <= g.Z / 2 + rand
end

-- Ein Stück Zierde im Loch: Kleines verschwindet, eine lange Leiste oder Platte, die darüber läuft, wird mit aufgeschnitten. true = es hat sich etwas geändert
local DUENN = Vector3.new(0.3, 0.3, 0.3)
function F.zierde(t: BasePart, cf: CFrame, g: Vector3): boolean
	local lang = max(g.X, g.Y)
	local s = t.Size
	if max(s.X, s.Y, s.Z) <= lang * 1.15 then
		if not F.darin(cf, g, t.Position, 0.12) then return false end
		t:Destroy()
		return true
	end
	if not t:IsA("Part") or t.Shape ~= Enum.PartType.Block then return false end
	local rel = t.CFrame:ToObjectSpace(cf)
	local r, u, l = rel.RightVector, rel.UpVector, rel.LookVector
	local x = abs(r.X) * g.X + abs(u.X) * g.Y + abs(l.X) * g.Z
	local y = abs(r.Y) * g.X + abs(u.Y) * g.Y + abs(l.Y) * g.Z
	local z = abs(r.Z) * g.X + abs(u.Z) * g.Y + abs(l.Z) * g.Z
	if x * y * z > g.X * g.Y * g.Z * 1.3 then return false end -- steht schräg dazu
	local halb = Vector3.new(x, y, z) / 2
	local rest = F.rest(s, rel.Position - halb, rel.Position + halb, { 1, 2, 3 }, DUENN)
	if not rest then return false end
	local alt = t.CFrame
	for j, k in rest do
		local p: BasePart = if j == 1 then t else t:Clone()
		p.Size, p.CFrame = k.g, alt * CFrame.new(k.m)
		if j > 1 then p.Parent = t.Parent end
	end
	if #rest == 0 then t:Destroy() end
	return true
end

return F
