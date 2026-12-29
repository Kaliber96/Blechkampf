--!strict
-- Baukasten für die begehbaren Räume (Innen.luau und Innenbild1 bis 3). Alles hier ist Zierde ohne Körper: Was mehr als 0,6 Studs vorsteht, bekommt
-- in Huelle.luau von selbst einen festen. Das rechte Haus eines Paars entsteht aus denselben Aufrufen, jedes Teil an der Mitte der Karte gespiegelt.
local Zg = {}

local PI = math.pi
local M = Enum.Material
local WALZE, KUGEL, KEIL = Enum.PartType.Cylinder, Enum.PartType.Ball, Enum.PartType.Wedge

Zg.LICHT, Zg.WEITE = 0.55, 15 -- die eine Lampe je Raum: In echtem Roblox scheinen Lampen durch Wände und zählen zusammen
Zg.NACHT = 0.82 -- so hell bleiben Farben auf Nachtkarten (mit vollen Farben brannten helle Flächen unter der Lampe weiß aus, siehe Raum.luau)

local g = CFrame.new() -- Grundlage: Boden an der Wand, +Z in den Raum, +X nach rechts
local ziel: Instance = nil :: any
local spiegel = false
local dunkel = 1
local kurz = false -- true: Was jetzt entsteht, ist Kleinkram (nur auf „Hoch“ zu sehen)
local putz = false -- true: Schmuck an der Außenwand (auf „Niedrig“ weg)
Zg.nacht = false

function Zg.beginn(nach: Instance, spiegeln: boolean, nacht: boolean)
	ziel, spiegel, Zg.nacht = nach, spiegeln, nacht
	dunkel, kurz, putz = if nacht then Zg.NACHT else 1, false, false
end
function Zg.grund(b: CFrame) g = b end
function Zg.fein(an: boolean) kurz = an end
function Zg.schmuck(an: boolean) putz = an end

-- Lage im linken Haus → Lage im rechten (an der Ebene x = 0 gespiegelt; Kästen, Walzen, Kugeln und Keile sehen gespiegelt aus wie gedreht)
function Zg.lage(cf: CFrame): CFrame
	if not spiegel then return cf end
	local p, r, u, l = cf.Position, cf.RightVector, cf.UpVector, cf.LookVector
	return CFrame.fromMatrix(Vector3.new(-p.X, p.Y, p.Z), Vector3.new(r.X, -r.Y, -r.Z), Vector3.new(-u.X, u.Y, u.Z), Vector3.new(l.X, -l.Y, -l.Z))
end

local function neu(form: Enum.PartType?, size: Vector3, cf: CFrame, f: Color3, m: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = if kurz then "Feinheit" elseif putz then "Innenschmuck" else "Innen"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	if form then p.Shape = form end
	p.Size = size
	p.CFrame = Zg.lage(g * cf)
	p.Material = m or M.SmoothPlastic
	p.Color = Color3.new(f.R * dunkel, f.G * dunkel, f.B * dunkel)
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = ziel
	return p
end
-- Kasten: Maße, dann Mitte x, UNTERKANTE y, Mitte z (gedreht wird um die Mitte)
function Zg.K(sx: number, sy: number, sz: number, x: number, y: number, z: number, f: Color3, m: Enum.Material?, rx: number?, ry: number?, rz: number?): Part
	local cf = CFrame.new(x, y + sy / 2, z)
	if rx or ry or rz then cf = cf * CFrame.Angles(0, ry or 0, 0) * CFrame.Angles(rx or 0, 0, rz or 0) end
	return neu(nil, Vector3.new(sx, sy, sz), cf, f, m)
end
-- Stehende Walze: Höhe, Durchmesser, x, UNTERKANTE y, z
function Zg.S(h: number, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material?, rx: number?, rz: number?): Part
	return neu(WALZE, Vector3.new(h, d, d), CFrame.new(x, y + h / 2, z) * CFrame.Angles(rx or 0, 0, rz or 0) * CFrame.Angles(0, 0, PI / 2), f, m)
end
-- Scheibe, die in den Raum schaut: Dicke, Durchmesser, MITTE x, y, z
function Zg.R(dick: number, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material?): Part
	return neu(WALZE, Vector3.new(dick, d, d), CFrame.new(x, y, z) * CFrame.Angles(0, PI / 2, 0), f, m)
end
-- Liegende Walze entlang der Wand: Länge, Durchmesser, MITTE x, y, z (rz kippt, ry dreht)
function Zg.Q(l: number, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material?, ry: number?, rz: number?): Part
	return neu(WALZE, Vector3.new(l, d, d), CFrame.new(x, y, z) * CFrame.Angles(0, ry or 0, rz or 0), f, m)
end
-- Kugel: Durchmesser, MITTE x, y, z
function Zg.B(d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material?): Part
	return neu(KUGEL, Vector3.new(d, d, d), CFrame.new(x, y, z), f, m)
end
-- Keil: Maße, Mitte x, UNTERKANTE y, Mitte z; die hohe Seite zeigt nach +Z, ry dreht
function Zg.V(sx: number, sy: number, sz: number, x: number, y: number, z: number, f: Color3, m: Enum.Material?, ry: number?, rz: number?): Part
	return neu(KEIL, Vector3.new(sx, sy, sz), CFrame.new(x, y + sy / 2, z) * CFrame.Angles(0, ry or 0, 0) * CFrame.Angles(0, 0, rz or 0), f, m)
end
-- Stab von einem Punkt zum anderen (eckig; rund = Walze)
function Zg.T(ax: number, ay: number, az: number, bx: number, by: number, bz: number, d: number, f: Color3, m: Enum.Material?, rund: boolean?): Part
	local a, b = Vector3.new(ax, ay, az), Vector3.new(bx, by, bz)
	local l = (b - a).Magnitude
	local cf = CFrame.lookAt((a + b) / 2, b, if math.abs((b - a).Unit.Y) > 0.98 then Vector3.new(0, 0, 1) else Vector3.new(0, 1, 0))
	if rund then return neu(WALZE, Vector3.new(l, d, d), cf * CFrame.Angles(0, PI / 2, 0), f, m) end
	return neu(nil, Vector3.new(d, d, l), cf, f, m)
end
-- Ring aus geraden Stücken, der in den Raum schaut (flach = liegt waagerecht): Halbmesser bis zur Mitte des Reifs, Dicke, Tiefe, Zahl der Stücke
function Zg.ring(r: number, dick: number, tief: number, x: number, y: number, z: number, n: number, f: Color3, m: Enum.Material?, flach: boolean?)
	local l = 2 * r * math.tan(PI / n) + dick * 0.35
	for i = 1, n do
		local w = i * 2 * PI / n
		local cf = CFrame.new(x, y, z) * (if flach then CFrame.Angles(PI / 2, 0, 0) else CFrame.new()) * CFrame.Angles(0, 0, w) * CFrame.new(r, 0, 0)
		neu(nil, Vector3.new(dick, l, tief), cf, f, m)
	end
end
-- Zahnrad, das in den Raum schaut. n Zähne; paarig: ein Balken durch die Mitte macht gleich zwei (die Scheibe verdeckt ihn dort), auf „Niedrig“ weg
function Zg.zahnrad(r: number, dick: number, x: number, y: number, z: number, n: number, dreh: number, f: Color3, nabe: Color3, m: Enum.Material?, paarig: boolean?)
	Zg.R(dick, r * 1.76, x, y, z, f, m)
	local paar, vorher = paarig and n % 2 == 0, putz
	putz = putz or paar == true
	for i = 1, if paar then n / 2 else n do
		local w = dreh + i * 2 * PI / n
		if paar then
			neu(nil, Vector3.new(r * 2.16, r * 0.9 / n * 3, dick * 0.9), CFrame.new(x, y, z) * CFrame.Angles(0, 0, w), f, m)
		else
			neu(nil, Vector3.new(r * 0.3, r * 0.9 / n * 3, dick * 0.9), CFrame.new(x, y, z) * CFrame.Angles(0, 0, w) * CFrame.new(r * 0.93, 0, 0), f, m)
		end
	end
	putz = vorher
	Zg.R(dick + 0.3, r * 0.6, x, y, z, nabe, M.Metal)
end
-- Leuchtendes: nachts etwas dunkler, sonst brennt es weiß aus
function Zg.glut(f: Color3): Color3 return f end
-- Durchsichtig machen
function Zg.klar(p: Part, t: number): Part
	p.Transparency = t
	return p
end
-- Die eine Lampe des Raumes hängt an diesem Teil
function Zg.lampe(p: Part, f: Color3)
	local l = Instance.new("PointLight")
	l.Name = "Innenlampe"
	l.Color = f
	l.Range = Zg.WEITE
	l.Brightness = Zg.LICHT
	l.Shadows = false
	l.Parent = p
end

return Zg
