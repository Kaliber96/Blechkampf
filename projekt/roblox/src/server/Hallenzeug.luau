--!strict
-- Hallenzeug: Werkzeug für alle Dateien, aus denen die Lobby-Halle besteht. Ein Aufruf = ein Teil. Zierde stößt niemanden (Huelle.luau stellt feste Körper
-- hinein, wo man hinkommt); „fest“ steht von Anfang an im Weg. „stoff“ hängt nur den Zettel an: Das Bild zeigt jeder Rechner selbst (client/Kartenstoff.luau).
-- Teile namens „Fassade“ fallen auf „Niedrig“ ganz weg, Teile namens „Feinheit“ schon auf „Mittel“ (Leistung.luau): Schmuck, den dort niemand vermisst.
local RS = game:GetService("ReplicatedStorage")
local KB = require(RS.Shared.Kartenbild)
local Form = require(RS.Shared.Form)
local HM = require(RS.Shared.Hallenmass)

local W = {}
local PI = math.pi
local V = Vector3.new
local c = Color3.fromRGB
W.WALZE, W.KUGEL, W.KEIL = Enum.PartType.Cylinder, Enum.PartType.Ball, Enum.PartType.Wedge

-- Farben der Halle: gebrauchter Stahl, Beton und alter Lack. Bunt sind nur Lampen und das, was man benutzen kann
W.F = {
	beton = c(126, 126, 124), beton2 = c(96, 98, 102), blech = c(104, 112, 122), blech2 = c(74, 81, 92), dunkel = c(40, 44, 53), schwarz = c(20, 22, 28),
	traeger = c(82, 88, 98), stahl = c(120, 128, 140), riffel = c(92, 97, 106), rost = c(142, 82, 54), rost2 = c(108, 64, 46), gelb = c(214, 158, 44), kreide = c(188, 184, 170),
	rot = c(150, 44, 38), oliv = c(92, 98, 66), blau = c(52, 82, 112), holz = c(140, 98, 64), leder = c(104, 62, 42), gummi = c(26, 27, 31),
	warm = c(255, 208, 142), glut = c(255, 122, 40), kalt = c(150, 212, 255), cyan = c(61, 252, 255), alarm = c(255, 58, 50), gruen = c(110, 255, 140), magenta = c(255, 90, 220), gold = c(255, 200, 74),
}
W.S = { boden = "BD_BetonFleck", beton = "BD_Beton", blech = "BD_Blech", platten = "BD_Platten", riffel = "BD_Riffel", rost = "BD_Rostblech", maschine = "BD_Maschine", traeger = "BD_Traeger", holz = "BD_Bretter" }

local ziel: Instance = nil :: any
W.mitte = Vector3.zero
function W.beginn(o: Instance, mitte: Vector3) ziel, W.mitte = o, mitte end
function W.ziel(): Instance return ziel end
function W.platz(grad: number, r: number): CFrame return HM.platz(W.mitte, grad, r) end

function W.neu(name: string, form: Enum.PartType?, size: Vector3, cf: CFrame, f: Color3, m: Enum.Material, stoff: string?, fest: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	if not fest then
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
	end
	if form then p.Shape = form end
	p.Size = size
	p.CFrame = cf
	p.Color = f
	p.Material = m
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if stoff then KB.auftragen(p, stoff) end
	p.Parent = ziel
	return p
end
-- Kasten: Maße, Ort in b, Farbe, Material, Stoff, Drehung (erst um Y, dann X, dann Z), Name
function W.kasten(b: CFrame, sx: number, sy: number, sz: number, x: number, y: number, z: number, f: Color3, m: Enum.Material, stoff: string?, fest: boolean?, rx: number?, ry: number?, rz: number?, name: string?): Part
	local cf = b * CFrame.new(x, y, z)
	if rx or ry or rz then cf = cf * CFrame.Angles(0, ry or 0, 0) * CFrame.Angles(rx or 0, 0, rz or 0) end
	return W.neu(name or "Detail", nil, V(sx, sy, sz), cf, f, m, stoff, fest)
end
-- stehende Walze (h hoch, d dick)
function W.walze(b: CFrame, h: number, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material, stoff: string?, fest: boolean?, name: string?): Part
	return W.neu(name or "Detail", W.WALZE, V(h, d, d), b * CFrame.new(x, y, z) * CFrame.Angles(0, 0, PI / 2), f, m, stoff, fest)
end
-- liegende Walze: „x“ = Achse zur Seite, „z“ = Achse nach vorn
function W.liegend(b: CFrame, achse: string, l: number, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material, stoff: string?, fest: boolean?, name: string?): Part
	return W.neu(name or "Detail", W.WALZE, V(l, d, d), b * CFrame.new(x, y, z) * (if achse == "z" then CFrame.Angles(0, PI / 2, 0) else CFrame.new()), f, m, stoff, fest)
end
function W.kugel(b: CFrame, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material, name: string?): Part
	return W.neu(name or "Detail", W.KUGEL, V(d, d, d), b * CFrame.new(x, y, z), f, m)
end
-- Keil: unten breit, die Schräge steigt nach hinten (+Z in b, vor der Drehung)
function W.keil(b: CFrame, sx: number, sy: number, sz: number, x: number, y: number, z: number, f: Color3, m: Enum.Material, stoff: string?, fest: boolean?, rx: number?, ry: number?, rz: number?, name: string?): Part
	local p = W.kasten(b, sx, sy, sz, x, y, z, f, m, stoff, fest, rx, ry, rz, name)
	p.Shape = W.KEIL
	return p
end
-- Balken oder Seil von a nach b (Weltorte); hoch: Höhe des Balkens, breit: seine Breite; rund: als Walze
function W.balken(a: Vector3, b: Vector3, breit: number, hoch: number, f: Color3, m: Enum.Material, stoff: string?, fest: boolean?, name: string?): Part
	return W.neu(name or "Detail", nil, V(breit, hoch, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), f, m, stoff, fest)
end
function W.rohr(a: Vector3, b: Vector3, d: number, f: Color3, m: Enum.Material, stoff: string?, fest: boolean?, name: string?): Part
	return W.neu(name or "Detail", W.WALZE, V((b - a).Magnitude, d, d), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, PI / 2, 0), f, m, stoff, fest)
end
-- Durchhängendes Kabel aus n Stücken
function W.kabel(a: Vector3, b: Vector3, hang: number, n: number, d: number, f: Color3, name: string?)
	local vor = a
	for i = 1, n do
		local t = i / n
		local p = a:Lerp(b, t) - V(0, 4 * hang * t * (1 - t), 0)
		W.rohr(vor, p, d, f, Enum.Material.Rubber, nil, false, name)
		vor = p
	end
end
function W.licht(p: BasePart, f: Color3, weit: number, hell: number)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = f, weit, hell, false
	l.Parent = p
end
function W.strahler(p: BasePart, f: Color3, weit: number, hell: number, winkel: number, seite: Enum.NormalId)
	local l = Instance.new("SpotLight")
	l.Color, l.Range, l.Brightness, l.Angle, l.Face, l.Shadows = f, weit, hell, winkel, seite, false
	l.Parent = p
end
-- Fertige Form (Form.luau): Laub, Fels, Kegel … zeigt keinen Stoff
function W.form(b: CFrame, art: any, sx: number, sy: number, sz: number, x: number, y: number, z: number, f: Color3, name: string?, ry: number?): Part
	local p = W.kasten(b, sx, sy, sz, x, y, z, f, Enum.Material.SmoothPlastic, nil, false, nil, ry, nil, name)
	Form.netz(p, art)
	return p
end
function W.dunkler(f: Color3, t: number): Color3 return f:Lerp(Color3.new(0, 0, 0), t) end
function W.heller(f: Color3, t: number): Color3 return f:Lerp(Color3.new(1, 1, 1), t) end
-- Modell, das sich nur auf dem eigenen Rechner bewegt (client/Leben.luau, Ordner „Leben“)
function W.lebend(leben: Instance, art: string, tempo: number): Model
	local m = Instance.new("Model")
	m.Name = "Beweglich"
	m:SetAttribute("Leben", art)
	m:SetAttribute("Tempo", tempo)
	m.Parent = leben
	return m
end
-- Kleinkram einer fertigen Gruppe zu „Fassade“ machen: Auf „Niedrig“ bleibt nur, was die Form ausmacht (und was eine Hülle braucht, siehe Huelle.luau).
-- klein: bis zu dieser größten Kantenlänge
function W.ausduennen(o: Instance, klein: number)
	for _, t in o:GetChildren() do
		if t.Name == "Detail" and t:IsA("BasePart") and t.Material ~= Enum.Material.Neon and math.max(t.Size.X, t.Size.Y, t.Size.Z) <= klein then t.Name = "Fassade" end
	end
end
-- eigener fester Zufall (die Halle sieht nach jedem Match gleich aus)
function W.zufall(saat: number): () -> number
	local s = saat
	return function(): number
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end

return W
