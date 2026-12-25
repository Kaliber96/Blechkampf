--!strict
-- Mauerwerk (23.12.): Große leere Wände bekommen, was echte Wände haben – Fugen, Rohre, Risse, Klappen, Ventilatoren –, und man sieht, dass hier gekämpft
-- wird: Krallenhiebe, Einschüsse, aufgerissenes Blech, Sägeblätter, Klingen (24.12., vorher: Zahnrad, Sonne, Planet, Warnschilder). Je Welt etwas anderes.
-- Jeder Rechner baut es sich selbst, der Server weiß nichts davon. Gesucht werden die freien Stellen an den Wänden der fertigen Karte: Fenster, Türen,
-- Wandbilder und alles, was davor steht, bleiben frei. Nichts ragt weiter als 0,6 Studs von der Mauer ab, niemand stößt daran, kein Schuss trifft es.
-- „Mittel“ bekommt weniger, „Niedrig“ nichts.
local RunService = game:GetService("RunService")
local Leistung = require(script.Parent.Leistung)
local Zierwerk = require(script.Parent.Zierwerk)
local Kartenbild = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Kartenbild"))

local MW = {}
MW.TEILE = { 0, 900, 3400 } -- Teile je Stufe (Niedrig, Mittel, Hoch)
MW.GROSS = 1.3 -- auf den großen Karten (ab 300 Studs breit) entsprechend mehr
MW.INNEN = 0.68 -- so viel davon bekommen zuerst die Wände mitten im Spielfeld, an denen man vorbeiläuft; der Rest ist für die Mauer rundherum
MW.TAFELN, MW.LEITUNG = { 0, 0.93, 0.72 }, { 0, 0.97, 0.86 } -- nur bei neuem Aussehen: Bis zu diesen Anteilen des Vorrats dürfen je Stufe Tafeln und danach die Leitung bauen
MW.leer = 0 -- so viele große Wände (über 60 Quadrat-Studs) haben keine Fugen und keine Tafeln
MW.WEIT = 0.6 -- weiter ragt nichts von der Mauer ab (ab da bräuchte es auf dem Server einen festen Körper, siehe Huelle.luau)
MW.DREHT = { 0, 2, 6 } -- so viele Ventilatoren drehen sich zugleich: die nächsten
MW.teile, MW.flaechen, MW.dinge, MW.gefunden = 0, 0, 0, 0
MW.fertig = false
MW.sekunden = 0 -- so lange hat das Bauen gerechnet
MW.kosten = {} :: { [string]: number } -- Teile je Art von Ding, zum Nachmessen
MW.GEDULD = 45 -- so viele Sekunden wartet es höchstens auf das Zierwerk (auf einem langsamen Handy baut das eine Weile)

local PI = math.pi
local GLATT, NEON, METALL, HOLZ = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Metal, Enum.Material.Wood
local c = Color3.fromRGB
local WEISS, SCHWARZ = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local STAHL, DUNKEL, HELL = c(112, 120, 136), c(34, 38, 48), c(196, 202, 212)
local ROT, KUPFER, ROST = c(196, 52, 44), c(206, 118, 52), c(132, 74, 42)
local BRAUN, BRAUN2, SEIL = c(112, 76, 48), c(74, 50, 34), c(196, 168, 118)
local CYAN, PINK, VIOLETT, GLUT = c(60, 214, 255), c(255, 70, 214), c(150, 96, 255), c(255, 112, 28)

type Rechteck = { number } -- x0, y0, x1, y1; bei dem, was davor steht, noch: um so viel ist es größer eingetragen, so weit ragt es heraus, wo es in der Höhe der Leitung anfängt und aufhört, und wie weit seine Rückseite von der Wand weg ist
type Flaeche = {
	cf: CFrame, -- Ursprung auf der Wand in Höhe 0, +X nach rechts (von vorn gesehen), +Y nach oben, +Z nach draußen
	x0: number, x1: number, y0: number, y1: number,
	farbe: Color3, stoff: Enum.Material,
	luft: number, -- so weit darf hier noch etwas abstehen
	davor: { Rechteck }, -- was schon an der Wand hängt oder davor steht
	felder: { Rechteck }, -- freie Stellen, große zuerst
	hat: { [string]: boolean }, -- was hier schon hängt, kommt nicht noch einmal
	wert: number, saat: number,
	ecke0: boolean?, ecke1: boolean?, -- hier hört die Wand ganz auf (nicht nur dieses Stück davon)
	linien: boolean?, -- hat schon Fugen oder Tafeln
	sockel: { { number } }?, -- von, bis: so weit reicht ihr hoher Sockel (nur bei neuem Aussehen)
}

local ordner: Folder? = nil
local karte: Instance? = nil
local stufe = 0
local lauf = 0 -- jede neue Karte zählt hoch; ein Bau, der noch unterwegs ist, hört dann auf
local saat = 1
local function z(): number
	saat = (saat * 16807) % 2147483647
	return saat / 2147483647
end
local function wahl(l: { any }): any return l[1 + math.floor(z() * #l) % #l] end
local function dunkler(f: Color3, x: number): Color3 return f:Lerp(SCHWARZ, x) end
local function heller(f: Color3, x: number): Color3 return f:Lerp(WEISS, x) end

-- Was sich bewegt: Ventilatoren drehen sich, Lämpchen blinken
type Dreher = { ort: Vector3, mitte: CFrame, teile: { BasePart }, lage: { CFrame }, tempo: number, winkel: number }
local dreher: { Dreher } = {}
type Lampe = { p: BasePart, an: Color3, aus: Color3, takt: number, hell: boolean }
local lampen: { Lampe } = {}

-- ---------- Freie Rechtecke ----------
local MINDEST = 1.1
local function abziehen(frei: { Rechteck }, h: Rechteck): { Rechteck }
	local neu: { Rechteck } = {}
	for _, f in frei do
		if h[1] >= f[3] or h[3] <= f[1] or h[2] >= f[4] or h[4] <= f[2] then
			table.insert(neu, f)
			continue
		end
		if h[1] - f[1] >= MINDEST then table.insert(neu, { f[1], f[2], h[1], f[4] }) end
		if f[3] - h[3] >= MINDEST then table.insert(neu, { h[3], f[2], f[3], f[4] }) end
		if h[2] - f[2] >= MINDEST then table.insert(neu, { f[1], f[2], f[3], h[2] }) end
		if f[4] - h[4] >= MINDEST then table.insert(neu, { f[1], h[4], f[3], f[4] }) end
	end
	-- was ganz in einem anderen liegt, fällt weg
	local l: { Rechteck } = {}
	for i, a in neu do
		local drin = false
		for j, b in neu do
			if i ~= j and a[1] >= b[1] and a[2] >= b[2] and a[3] <= b[3] and a[4] <= b[4] and (j < i or a[1] ~= b[1] or a[2] ~= b[2] or a[3] ~= b[3] or a[4] ~= b[4]) then
				drin = true
				break
			end
		end
		if not drin then table.insert(l, a) end
	end
	return l
end
local function groesse(r: Rechteck): number return (r[3] - r[1]) * (r[4] - r[2]) end
local function freieFelder(ganz: Rechteck, davor: { Rechteck }): { Rechteck }
	local frei = { ganz }
	for _, h in davor do
		frei = abziehen(frei, h)
		if #frei == 0 then break end
	end
	table.sort(frei, function(a: Rechteck, b: Rechteck) return groesse(a) > groesse(b) end)
	return frei
end

-- ---------- Stift: malt auf die Fläche F ----------
local F: Flaeche
local STOFFE: { [string]: string } = {} -- Stoffe mit echten Bildern für diese Karte (Kartenbild.luau: mauerwerk.stoffe)
local auf: string? = nil -- gesetzt = alles, was gerade entsteht, bekommt diesen Stoff
-- Platte: Mitte x/y, Breite, Höhe, Dicke; vor = Abstand ihrer Rückseite von der Wand
local function k(x: number, y: number, b: number, h: number, t: number, f: Color3, mat: Enum.Material?, rz: number?, vor: number?): Part
	local p = Instance.new("Part")
	p.Name = "Mauerwerk"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = mat or F.stoff
	p.Color = f
	p.Size = Vector3.new(b, h, t)
	p.CFrame = F.cf * CFrame.new(x, y, (vor or 0) + t / 2) * CFrame.Angles(0, 0, rz or 0)
	if auf then Kartenbild.auftragen(p, auf) end
	p.Parent = ordner
	MW.teile += 1
	return p
end
-- Scheibe, die nach vorn schaut
local function rund(x: number, y: number, d: number, t: number, f: Color3, mat: Enum.Material?, vor: number?): Part
	local p = k(x, y, d, d, t, f, mat, nil, vor)
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(t, d, d)
	p.CFrame = F.cf * CFrame.new(x, y, (vor or 0) + t / 2) * CFrame.Angles(0, PI / 2, 0)
	return p
end
-- Rohr senkrecht / waagerecht
local function rohr(x: number, y0: number, y1: number, d: number, f: Color3, mat: Enum.Material?, vor: number?): Part
	local p = k(x, (y0 + y1) / 2, d, d, d, f, mat or METALL, nil, vor)
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(y1 - y0, d, d)
	p.CFrame = F.cf * CFrame.new(x, (y0 + y1) / 2, (vor or 0) + d / 2) * CFrame.Angles(0, 0, PI / 2)
	return p
end
local function liegt(y: number, x0: number, x1: number, d: number, f: Color3, mat: Enum.Material?, vor: number?): Part
	local p = k((x0 + x1) / 2, y, d, d, d, f, mat or METALL, nil, vor)
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(x1 - x0, d, d)
	p.CFrame = F.cf * CFrame.new((x0 + x1) / 2, y, (vor or 0) + d / 2)
	return p
end
local function stab(xa: number, ya: number, xb: number, yb: number, dick: number, t: number, f: Color3, mat: Enum.Material?, vor: number?): Part -- gerader Stab von a nach b
	local dx, dy = xb - xa, yb - ya
	return k((xa + xb) / 2, (ya + yb) / 2, math.sqrt(dx * dx + dy * dy) + dick * 0.6, dick, t, f, mat, math.atan2(dy, dx), vor)
end
-- Dreieck mit rechtem Winkel. Der sitzt in der Ecke o (Z = Abstand von der Wand, Mitte des Blechs), ein Schenkel zeigt nach a, der andere nach q
local function zacke(o: Vector3, a: Vector3, q: Vector3, lang: number, hoch: number, t: number, f: Color3, mat: Enum.Material?): Part
	local p = k(0, 0, t, hoch, lang, f, mat)
	p.Shape = Enum.PartType.Wedge -- hinten (+Z) so hoch wie sein Kasten, vorn (−Z) läuft er aus
	p.CFrame = F.cf * CFrame.fromMatrix(o + a * (lang / 2) + q * (hoch / 2), a:Cross(q), q, -a)
	return p
end
-- Dasselbe flach auf der Wand: ein Schenkel in Richtung w, der andere links davon (hoch < 0: rechts davon)
local function dreieck(x: number, y: number, w: number, lang: number, hoch: number, t: number, f: Color3, mat: Enum.Material?, vor: number?): Part
	local a, s = Vector3.new(math.cos(w), math.sin(w), 0), if hoch < 0 then -1 else 1
	return zacke(Vector3.new(x, y, (vor or 0) + t / 2), a, Vector3.new(-a.Y * s, a.X * s, 0), lang, math.abs(hoch), t, f, mat)
end
-- Wie eine frische Kante aussieht: blankes Blech oder heller Stein
local BLECH: { [Enum.Material]: boolean } = { [METALL] = true, [GLATT] = true, [Enum.Material.DiamondPlate] = true, [Enum.Material.CorrodedMetal] = true }
local function bruch(): (Color3, Enum.Material)
	if BLECH[F.stoff] then return F.farbe:Lerp(HELL, 0.72), METALL end
	return heller(F.farbe, 0.3), F.stoff
end
-- Ein Hieb: breit hineingeschlagen, läuft spitz aus; an einer Seite steht der aufgeworfene Rand. w: dahin zeigt die Spitze
local function hieb(x: number, y: number, w: number, lang: number, breit: number, tief: Color3, glut: Color3?, vor: number?)
	local kante, mat = bruch()
	local v = vor or 0
	local qx, qy = x - math.cos(w) * lang * 0.2, y - math.sin(w) * lang * 0.2
	dreieck(qx, qy, w, lang * 0.7, breit, 0.03, tief, GLATT, v)
	dreieck(qx, qy, w + PI, lang * 0.3, -breit, 0.03, tief, GLATT, v)
	if glut then
		dreieck(qx, qy, w, lang * 0.58, breit * 0.6, 0.04, glut, NEON, v)
		dreieck(qx, qy, w + PI, lang * 0.2, -breit * 0.6, 0.04, glut, NEON, v)
	end
	dreieck(qx, qy, w, lang * 0.66, -breit * 0.42, 0.07, kante, mat, v)
	if stufe >= 3 then dreieck(qx, qy, w + PI, lang * 0.28, breit * 0.42, 0.07, kante, mat, v) end
end
local function ring(x: number, y: number, r: number, dick: number, t: number, f: Color3, n: number, mat: Enum.Material?, vor: number?)
	local l = 2 * r * math.tan(PI / n) + dick * 0.4
	for i = 1, n do
		local w = i * 2 * PI / n
		k(x + math.cos(w) * r, y + math.sin(w) * r, l, dick, t, f, mat, w + PI / 2, vor)
	end
end
-- vier Nieten in den Ecken eines Rechtecks
local function nieten(x: number, y: number, b: number, h: number, g: number, f: Color3, vor: number)
	for _, sx in { -0.5, 0.5 } do
		for _, sy in { -0.5, 0.5 } do k(x + sx * b, y + sy * h, g, g, 0.05, f, METALL, PI / 4, vor) end
	end
end
-- Zackige Linie (Riss) von oben nach unten: gibt ihre Ecken zurück
local function zacken(x: number, y: number, b: number, h: number, n: number): { number }
	-- ein Irrweg: meist weiter in dieselbe Richtung, dann ein scharfer Knick zurück
	local px, s = x + (z() - 0.5) * b * 0.5, if z() < 0.5 then -1 else 1
	local p = { px, y + h / 2 }
	for i = 1, n do
		px += s * b * (0.06 + z() * 0.2)
		if z() < 0.55 or math.abs(px - x) > b * 0.36 then s = if px > x then -1 else 1 end
		table.insert(p, math.clamp(px, x - b * 0.46, x + b * 0.46))
		table.insert(p, y + h / 2 - h * (if i == n then 1 else (i - 0.3 + z() * 0.6) / n))
	end
	return p
end
-- wohin ein Seitenast zeigt: vom Riss weg, aber nie über den Platz hinaus
local function ast(px: number, x: number, b: number, lang: number): number
	local s = if px > x then 1 else -1
	if math.abs(px - x) + lang > b * 0.48 then s = -s end
	return math.clamp(px + s * lang, x - b * 0.48, x + b * 0.48)
end
local function zug(p: { number }, dick: number, t: number, f: Color3, mat: Enum.Material?, vor: number?)
	local n = #p / 2 - 1
	for i = 1, n do
		stab(p[i * 2 - 1], p[i * 2], p[i * 2 + 1], p[i * 2 + 2], dick * (1.15 - 0.6 * i / n), t, f, mat, vor)
	end
end
-- Schlieren: Regen hat Schmutz oder Rost heruntergewaschen, höchstens bis zum unteren Ende des Platzes
local grund = -math.huge
local LUFT = 0 -- um so viel sind auf Karten mit neuem Aussehen die Riegel der Luken breiter als die Platte: Gleich breit flackerten ihre Seiten
local RINN = 0.02 -- so dick sind sie; auf Karten mit neuem Aussehen 0,032: Dort kreuzen sie Fugen (0,024), und fast gleich dick flackert es
local function schlieren(x: number, y: number, b: number, n: number, tief: number, f: Color3)
	for i = 1, n do
		local l = math.min(tief * (0.35 + z() * 0.65), y - grund)
		local px, breit = x - b / 2 + (i - 0.5 + (z() - 0.5) * 0.6) * b / n, 0.08 + z() * 0.16
		if l > 0.25 then k(px, y - l / 2, breit, l, RINN, f) end
	end
end

-- Linien über die ganze Fläche, mit Lücken an allem, was davor hängt. quer: waagerecht in der Höhe wo, sonst senkrecht an der Stelle wo
local KURZ = 0.5 -- kürzere Stücke lohnen nicht
local function linie(quer: boolean, wo: number, dick: number, t: number, f: Color3, mat: Enum.Material?, von: number?, bis: number?)
	local a0: number = von or (if quer then F.x0 else F.y0)
	local a1: number = bis or (if quer then F.x1 else F.y1)
	if wo - dick / 2 < (if quer then F.y0 else F.x0) or wo + dick / 2 > (if quer then F.y1 else F.x1) then return end -- nur auf der Wand
	local zu: { { number } } = {}
	for _, r in F.davor do
		local a, b = if quer then r[1] else r[2], if quer then r[3] else r[4]
		local d, e = if quer then r[2] else r[1], if quer then r[4] else r[3]
		if wo > d - dick / 2 and wo < e + dick / 2 and b > a0 and a < a1 then table.insert(zu, { a, b }) end
	end
	table.sort(zu, function(p: { number }, q: { number }) return p[1] < q[1] end)
	local function stueck(p: number, q: number)
		if q - p < KURZ then return end
		if quer then k((p + q) / 2, wo, q - p, dick, t, f, mat) else k(wo, (p + q) / 2, dick, q - p, t, f, mat) end
	end
	local hier = a0
	for _, r in zu do
		if r[1] > hier then stueck(hier, r[1]) end
		hier = math.max(hier, r[2])
	end
	if a1 > hier then stueck(hier, a1) end
end
local function frei(x0: number, y0: number, x1: number, y1: number): boolean
	for _, r in F.davor do
		if r[1] < x1 and r[3] > x0 and r[2] < y1 and r[4] > y0 then return false end
	end
	return x0 >= F.x0 and x1 <= F.x1
end
-- Reihen von unten, Spalten von der Mitte aus
local function reihen(ab: number, abstand: number, tu: (y: number, i: number) -> ())
	local i = 0
	for y = F.y0 + ab, F.y1 - 0.5, abstand do
		i += 1
		tu(y, i)
	end
end
local function spalten(abstand: number, tu: (x: number, i: number) -> ())
	for i = math.ceil(F.x0 / abstand - 0.5), math.floor(F.x1 / abstand - 0.5) do
		local x = (i + 0.5) * abstand
		if x > F.x0 + 0.5 and x < F.x1 - 0.5 then tu(x, i) end
	end
end

-- ---------- Dinge ----------
-- Jedes bekommt seine Mitte und den Platz, den es füllen darf
local function luefter(x: number, y: number, b: number, h: number)
	b, h = math.min(b, 3.6) - 0.4, math.min(h, 2.7) - 0.4
	k(x, y, b, h, 0.1, dunkler(STAHL, 0.15), METALL)
	k(x, y, b - 0.34, h - 0.34, 0.12, DUNKEL, GLATT)
	local n = if stufe >= 3 then 5 else 3
	for i = 1, n do
		local p = k(x, y + (i - (n + 1) / 2) * (h - 0.4) / n, b - 0.3, 0.05, 0.24, heller(STAHL, 0.18), METALL, nil, 0.06)
		p.CFrame *= CFrame.Angles(0.7, 0, 0)
	end
	if stufe >= 3 then nieten(x, y, b - 0.18, h - 0.18, 0.12, HELL, 0.09) end
	schlieren(x, y - h / 2, b * 0.8, 3, 1.6, dunkler(F.farbe, 0.22))
end
local function geblaese(x: number, y: number, b: number, h: number)
	local r = math.min(b, h, 4.2) / 2 - 0.25
	k(x, y, r * 2 + 0.2, r * 2 + 0.2, 0.08, dunkler(STAHL, 0.25), METALL)
	rund(x, y, r * 2 - 0.1, 0.12, c(14, 16, 22), GLATT)
	local d: Dreher = { ort = (F.cf * CFrame.new(x, y, 0)).Position, mitte = F.cf * CFrame.new(x, y, 0.2), teile = {}, lage = {}, tempo = 2.4 + z() * 2, winkel = z() * 6 }
	for i = 1, 5 do
		local p = k(x, y, r * 0.42, r * 0.78, 0.04, heller(STAHL, 0.05), METALL)
		table.insert(d.teile, p)
		table.insert(d.lage, CFrame.Angles(0, 0, i * 2 * PI / 5) * CFrame.new(0, r * 0.5, 0) * CFrame.Angles(0, 0.45, 0))
		p.CFrame = d.mitte * CFrame.Angles(0, 0, d.winkel) * d.lage[i]
	end
	table.insert(dreher, d)
	rund(x, y, r * 0.42, 0.16, HELL, METALL, 0.14)
	ring(x, y, r - 0.04, 0.2, 0.32, STAHL, 10, METALL)
	k(x, y, r * 2, 0.09, 0.05, STAHL, METALL, PI / 4, 0.3)
	k(x, y, r * 2, 0.09, 0.05, STAHL, METALL, -PI / 4, 0.3)
	if stufe >= 3 then nieten(x, y, r * 2 - 0.1, r * 2 - 0.1, 0.16, HELL, 0.07) end
end
-- Rohre über die ganze Höhe; farben je Welt
local function rohre(farben: { Color3 }, leuchtet: Color3?, rad: Color3?): (number, number, number, number) -> ()
	return function(x: number, y: number, b: number, h: number)
		local n = math.clamp(math.floor(b / 0.75), 2, 4)
		local u, o = y - h / 2, y + h / 2
		local erst = math.floor(z() * #farben)
		for i = 1, n do
			local d = if i % 2 == 0 then 0.3 else 0.22
			local px = x + (i - (n + 1) / 2) * 0.62
			rohr(px, u, o, d, farben[1 + (erst + i) % #farben])
			for _, e in { u + 0.14, o - 0.2 } do k(px, e, d + 0.16, 0.2, math.min(0.36, d + 0.06), DUNKEL, METALL) end
			if leuchtet and i % 2 == 1 then
				for j = 1, math.min(3, math.floor(h / 2.6)) do k(px, u + h * j / (math.min(3, math.floor(h / 2.6)) + 1), d + 0.05, 0.12, d + 0.03, leuchtet :: Color3, NEON) end
			end
		end
		for j = 1, math.max(1, math.floor(h / 3.6)) do
			k(x, u + (j - 0.5) * h / math.max(1, math.floor(h / 3.6)), n * 0.62 + 0.1, 0.16, 0.34, dunkler(STAHL, 0.2), METALL)
		end
		local griff = math.clamp(4.2, u + 1, o - 1)
		ring(x, griff, 0.42, 0.1, 0.07, rad or ROT, 8, METALL, 0.3)
		k(x, griff, 0.8, 0.08, 0.05, rad or ROT, METALL, 0.5, 0.3)
		k(x, griff, 0.8, 0.08, 0.05, ROT, METALL, 0.5 + PI / 2, 0.3)
	end
end
local function schaltkasten(x: number, y: number, _b: number, h: number)
	local ky = y - h / 2 + 1.25
	local f: Color3 = wahl({ c(92, 110, 104), c(120, 124, 132), c(86, 98, 124) })
	k(x, ky, 1.5, 2, 0.3, f, METALL)
	k(x, ky, 1.32, 1.82, 0.33, heller(f, 0.12), METALL)
	k(x + 0.52, ky, 0.1, 0.42, 0.36, DUNKEL, METALL)
	for i = -1, 1 do -- quer über die Tür: drei Krallen haben das Blech aufgeschlitzt
		dreieck(x - 0.08 + i * 0.22, ky + 0.66 - math.abs(i) * 0.12, -PI / 2 - 0.3, 0.86 - math.abs(i) * 0.2, 0.09, 0.345, c(12, 12, 16), GLATT)
		if stufe >= 3 then dreieck(x - 0.08 + i * 0.22, ky + 0.66 - math.abs(i) * 0.12, -PI / 2 - 0.3, 0.8 - math.abs(i) * 0.2, -0.045, 0.37, HELL, METALL) end
	end
	for i = 1, 3 do
		local an: Color3 = if i == 1 then c(90, 255, 120) elseif i == 2 then c(255, 190, 60) else c(255, 70, 60)
		local p = k(x - 0.42 + i * 0.24, ky - 0.6, 0.11, 0.11, 0.36, an, NEON)
		if i ~= 1 then
			local a: Lampe = { p = p, an = an, aus = dunkler(an, 0.7), takt = 0.5 + z() * 1.4, hell = true }
			table.insert(lampen, a)
		end
	end
	if h > 2.6 then
		for i = -1, 1, 2 do rohr(x + i * 0.36, ky + 1, y + h / 2, 0.16, if i < 0 then KUPFER else STAHL) end
		k(x, (ky + 1 + y + h / 2) / 2, 1.1, 0.14, 0.22, DUNKEL, METALL)
	end
end
local function luke(x: number, y: number, _b: number, _h: number)
	k(x, y, 2.8, 3.2, 0.12, dunkler(STAHL, 0.45), METALL)
	k(x, y, 2.36, 2.76, 0.22, STAHL, METALL)
	for i = -1, 1, 2 do
		k(x, y + i * 1.5, 2.8 + LUFT, 0.26, 0.16, ROT, GLATT)
		for j = -2, 2 do k(x + j * 0.55, y + i * 1.5, 0.2, 0.2, 0.18, HELL, METALL, PI / 4) end
		k(x - 1.24, y + i * 0.85, 0.26, 0.5, 0.3, DUNKEL, METALL)
	end
	ring(x + 0.1, y, 0.52, 0.11, 0.08, HELL, 8, METALL, 0.24)
	for i = 0, 2 do k(x + 0.1, y, 1, 0.09, 0.05, HELL, METALL, i * PI / 3, 0.24) end
	rund(x + 0.1, y, 0.3, 0.12, DUNKEL, METALL, 0.22)
end
local function flicken(x: number, y: number, b: number, h: number)
	for i = 1, 2 do
		local pb, ph = math.min(b, 3.4) * (0.55 + z() * 0.2), math.min(h, 2.8) * (0.5 + z() * 0.2)
		local px, py = x + (i - 1.5) * (math.min(b, 3.4) - pb) * 0.9, y - (i - 1.5) * (math.min(h, 2.8) - ph) * 0.9
		k(px, py, pb, ph, 0.04 + i * 0.03, if i == 1 then heller(F.farbe, 0.14) else F.farbe:Lerp(ROST, 0.3), METALL, (z() - 0.5) * 0.12)
		nieten(px, py, pb - 0.36, ph - 0.36, 0.13, dunkler(F.farbe, 0.45), 0.03 + i * 0.03)
	end
	schlieren(x, y - h * 0.3, b * 0.6, 3, 1.5, F.farbe:Lerp(ROST, 0.4))
end
local function kuehlrippen(x: number, y: number, b: number, h: number)
	b, h = math.min(b, 4) - 0.3, math.min(h, 4.4) - 0.3
	k(x, y, b, h, 0.05, dunkler(F.farbe, 0.4), METALL)
	local n = math.floor(b / (if stufe >= 3 then 0.36 else 0.6))
	for i = 1, n do k(x - b / 2 + (i - 0.5) * b / n, y, 0.09, h - 0.5, 0.3, heller(F.farbe, 0.3), METALL) end
	for i = -1, 1, 2 do liegt(y + i * (h / 2 - 0.12), x - b / 2, x + b / 2, 0.3, c(236, 130, 48)) end
end

-- Neon: ein Rechenkern, von dem Leiterbahnen weglaufen
local function leiterbahn(x: number, y: number, b: number, h: number)
	local f1, f2 = wahl({ CYAN, PINK, VIOLETT }), wahl({ CYAN, PINK, c(255, 190, 70) })
	local g = 1.2
	k(x, y, g, g, 0.12, c(20, 18, 38), METALL)
	for i = 0, 3 do
		local w = i * PI / 2
		k(x + math.cos(w) * g * 0.42, y + math.sin(w) * g * 0.42, g * 0.84, 0.06, 0.15, f1, NEON, w + PI / 2)
	end
	k(x, y, 0.34, 0.34, 0.16, f2, NEON, PI / 4)
	local n = if stufe >= 3 then 3 else 2
	for _, s in { -1, 1 } do
		for i = 1, n do
			local yy = y + (i - (n + 1) / 2) * 0.36
			local hinauf = if n == 3 and i == 2 then (if z() < 0.5 then -1 else 1) else (if i > n / 2 then 1 else -1)
			local platz = math.min(b / 2 - g / 2 - 0.4, 3.2)
			local a = platz * (0.18 + z() * 0.22)
			local d = math.min(platz - a, (h / 2 - 0.7) * (0.45 + z() * 0.5), platz * 0.6)
			local x1 = x + s * (g / 2 + a)
			local x2, y2 = x1 + s * d, yy + hinauf * d
			local x3 = x + s * (g / 2 + platz * (0.8 + z() * 0.2))
			local f = if (i + (if s > 0 then 1 else 0)) % 2 == 0 then f1 else f2
			stab(x + s * g / 2, yy, x1, yy, 0.07, 0.04, f, NEON)
			stab(x1, yy, x2, y2, 0.07, 0.04, f, NEON)
			if math.abs(x3 - x2) > 0.2 and (x3 - x2) * s > 0 then stab(x2, y2, x3, y2, 0.07, 0.04, f, NEON) else x3 = x2 end
			k(x3, y2, 0.2, 0.2, 0.07, f, NEON, PI / 4)
		end
	end
end

-- Stein: Mäanderband, Riss, Moos
local function maeander(x: number, y: number, b: number, _h: number)
	local f, d = dunkler(F.farbe, 0.34), 0.13
	local n = math.floor((b - 0.4) / 1.3)
	local l = n * 1.3
	k(x, y + 0.62, l, 0.16, 0.12, heller(F.farbe, 0.18))
	k(x, y - 0.62, l, 0.16, 0.12, heller(F.farbe, 0.18))
	for i = 1, n do
		local mx = x - l / 2 + (i - 0.5) * 1.3
		k(mx - 0.5, y, d, 0.86, 0.06, f)
		k(mx - 0.06, y + 0.37, 0.88, d, 0.06, f)
		k(mx + 0.32, y + 0.06, d, 0.62, 0.06, f)
		k(mx + 0.1, y - 0.18, 0.44, d, 0.06, f)
		k(if i < n then mx + 0.35 else mx + 0.1, y - 0.4, if i < n then 0.9 else 0.44, d, 0.055, f)
	end
end
local function riss(farbe: ((f: Color3) -> Color3)?): (number, number, number, number) -> ()
	return function(x: number, y: number, b: number, h: number)
		h = math.min(h - 0.3, 6)
		b = math.min(b, 3)
		local f = if farbe then farbe(F.farbe) else dunkler(F.farbe, 0.5)
		local p = zacken(x, y, b, h, if stufe >= 3 then 6 else 4)
		zug(p, 0.13, 0.03, f)
		for i = 2, #p / 2 - 1, 2 do -- Seitenäste
			stab(p[i * 2 - 1], p[i * 2], ast(p[i * 2 - 1], x, b, b * 0.24), p[i * 2] - h * 0.09, 0.07, 0.03, f)
		end
		for i = 1, 2 do -- abgeplatzte Stücke
			local j = 1 + math.floor(z() * (#p / 2 - 2)) + 1
			k(math.clamp(p[j * 2 - 1] + 0.1, x - b / 2 + 0.36, x + b / 2 - 0.36), p[j * 2], 0.3 + z() * 0.4, 0.22 + z() * 0.3, 0.02, if i == 1 then f else heller(F.farbe, 0.2), nil, z())
		end
	end
end
local function moos(x: number, y: number, b: number, h: number)
	for i = 1, if stufe >= 3 then 7 else 4 do
		local g = 0.5 + z() * 0.9
		local t = i / 7
		local rand = g * 0.74 -- so weit reicht ein gedrehtes Büschel höchstens
		local my = y + h * 0.4 - t * h * 0.6 * z() - g * 0.2
		k(x + (z() - 0.5) * math.max(0, b - rand * 2), math.clamp(my, y - h / 2 + rand, math.max(y - h / 2 + rand, y + h / 2 - rand)), g, g * (0.6 + z() * 0.5), 0.06 + z() * 0.1, wahl({ c(92, 128, 58), c(112, 146, 66), c(76, 108, 54) }), Enum.Material.LeafyGrass, z() * 3)
	end
	schlieren(x, y + h * 0.1, b * 0.6, 3, h * 0.5, F.farbe:Lerp(c(84, 116, 60), 0.5))
end

-- Eis und Schnee
local function brennholz(x: number, y: number, b: number, h: number)
	b = math.min(b, 4.2) - 0.3
	local u, oben = y - h / 2 + 0.1, 0
	local r = 0.27
	for reihe = 0, 2 do
		local n = math.floor((b - 0.5) / (r * 2)) - reihe % 2
		for i = 1, n do
			if reihe == 2 and z() < 0.25 then continue end
			local px, py = x + (i - (n + 1) / 2) * r * 2, u + r + reihe * r * 1.76
			rund(px, py, r * 1.96, 0.3 + z() * 0.06, wahl({ c(112, 78, 52), c(96, 66, 44) }), HOLZ)
			rund(px, py, r * 1.56, 0.38, wahl({ c(222, 184, 132), c(206, 164, 112) }), HOLZ)
			oben = math.max(oben, py)
		end
	end
	for _, s in { -1, 1 } do k(x + s * (b / 2 - 0.05), u + 0.95, 0.16, 1.9, 0.34, BRAUN2, HOLZ) end
	k(x, oben + 0.46, b + 0.3, 0.14, 0.42, BRAUN2, HOLZ)
	k(x, oben + 0.6, b + 0.2, 0.16 + LUFT, 0.4, c(244, 249, 253), Enum.Material.Snow)
end
local function schlitten(x: number, y: number, _b: number, _h: number)
	for _, s in { -1, 1 } do
		k(x + s * 0.62, y - 0.1, 0.13, 2.7, 0.12, c(196, 60, 48), HOLZ, nil, 0.05)
		stab(x + s * 0.62, y + 1.2, x + s * 0.36, y + 1.62, 0.13, 0.12, c(196, 60, 48), HOLZ, 0.05)
	end
	for i = 1, 5 do k(x, y - 1.35 + i * 0.44, 1.46, 0.24, 0.1, c(206, 158, 96), HOLZ, nil, 0.17) end
	k(x, y + 1.62, 0.84, 0.13, 0.12, c(196, 60, 48), HOLZ, nil, 0.05)
	rund(x, y + 1.86, 0.16, 0.24, DUNKEL, METALL)
	k(x, y + 1.05, 1.3, 0.12, 0.1, c(244, 249, 253), Enum.Material.Snow, nil, 0.27)
end
local function eingefroren(x: number, y: number, _b: number, _h: number)
	-- ein alter Roboter tief im Eis: nur ein dunkler Schatten, die Augen glimmen noch
	local f, g = F.farbe:Lerp(c(24, 52, 84), 0.42), F.farbe:Lerp(c(24, 52, 84), 0.6)
	k(x, y - 0.1, 1.7, 1.5, 0.02, f)
	k(x, y + 1.25, 1.34, 1, 0.02, f)
	k(x, y + 1.24, 1.04, 0.44, 0.03, g)
	for _, s in { -1, 1 } do
		k(x + s * 0.26, y + 1.26, 0.2, 0.12, 0.04, c(120, 226, 255), NEON)
		stab(x + s * 0.85, y + 0.4, x + s * 1.3, y - 0.5 + s * 0.5, 0.42, 0.02, f)
		k(x + s * 0.42, y - 1.35, 0.46, 1.1, 0.02, f)
	end
	stab(x + 0.3, y + 1.7, x + 0.5, y + 2.2, 0.08, 0.02, f)
	for i = 1, 4 do stab(x - 1.6 + i * 0.7, y + 1.8 - i * 0.3, x - 2 + i * 0.9, y - 1.6 + i * 0.2, 0.05, 0.045, c(236, 248, 255)) end -- Sprünge im Eis davor
end

-- Lehm und Sand
local function mauerflicken(x: number, y: number, b: number, h: number)
	-- Der Putz ist abgefallen, die Ziegel darunter schauen heraus
	b, h = math.min(b, 4.8) - 0.3, math.min(h, 4) - 0.3
	local n = math.floor(h / 0.5)
	for i = 1, n do
		local breit = b * math.sin((i - 0.3) / (n + 0.4) * PI) * (0.7 + z() * 0.3)
		local m = math.max(1, math.floor(breit / 0.95 + 0.5))
		for j = 1, m do
			local g = if stufe < 3 and z() < 0.35 then nil else F.farbe:Lerp(wahl({ c(168, 96, 62), c(206, 140, 92), c(140, 84, 58) }), 0.5)
			if g then k(x + (j - (m + 1) / 2 + (i % 2) * 0.24) * 0.95 - 0.1, y - h / 2 + (i - 0.5) * 0.5, 0.86, 0.4, 0.05 + z() * 0.06, g, Enum.Material.Brick, (z() - 0.5) * 0.04) end
		end
	end
	stab(x + b * 0.3, y + h * 0.3, x + b * 0.46, y + h * 0.5, 0.08, 0.03, dunkler(F.farbe, 0.4))
	stab(x - b * 0.3, y - h * 0.34, x - b * 0.44, y - h * 0.5, 0.08, 0.03, dunkler(F.farbe, 0.4))
end
local function balkenreihe(x: number, y: number, b: number, h: number)
	-- runde Deckenbalken ragen aus dem Lehm, darunter liegt ihr Schatten
	local n = math.max(2, math.floor((b - 0.6) / 2.1))
	local py = y + h / 2 - 0.5
	for i = 1, n do
		local px = x + (i - (n + 1) / 2) * 2.1
		rund(px, py, 0.56, math.min(0.42, F.luft), BRAUN, HOLZ)
		rund(px, py, 0.36, math.min(0.42, F.luft) + 0.02, c(166, 122, 78), HOLZ)
		k(px + 0.14, py - 0.62, 0.34, 0.9, 0.02, dunkler(F.farbe, 0.26), nil, 0.22)
	end
end
local function leiter(x: number, y: number, _b: number, h: number)
	local u, o = y - h / 2, y + math.min(h / 2, 5) - 0.2
	for _, s in { -1, 1 } do rohr(x + s * 0.62, u, o, 0.17, BRAUN, HOLZ, 0.08) end
	for i = 1, math.floor((o - u) / 0.8) do liegt(u + i * 0.8 - 0.3, x - 0.86, x + 0.86, 0.13, c(150, 108, 68), HOLZ, 0.16) end
	for _, s in { -1, 1 } do k(x + s * 0.62, o - 0.5, 0.27, 0.16, 0.28, SEIL, Enum.Material.Fabric) end
end
local function teppich(x: number, y: number, b: number, h: number)
	b, h = math.min(b, 3) - 0.3, math.min(h, 4.8) - 0.5
	local stoff = Enum.Material.Fabric
	local a, d = wahl({ c(178, 44, 40), c(36, 110, 122), c(120, 50, 110) }), wahl({ c(236, 178, 70), c(240, 226, 196) })
	liegt(y + h / 2 + 0.1, x - b / 2 - 0.14, x + b / 2 + 0.14, 0.14, BRAUN2, HOLZ)
	k(x, y, b, h, 0.05, d, stoff)
	k(x, y, b - 0.3, h - 0.3, 0.07, a, stoff)
	k(x, y, b - 0.62, h - 0.62, 0.08, dunkler(a, 0.25), stoff)
	local n = math.max(2, math.floor((h - 0.8) / 1.05))
	for i = 1, n do
		local py = y + (i - (n + 1) / 2) * 1.05
		k(x, py, 0.68, 0.68, 0.1, d, stoff, PI / 4)
		k(x, py, 0.36, 0.36, 0.12, a, stoff, PI / 4)
		for _, s in { -1, 1 } do k(x + s * (b / 2 - 0.62), py, 0.24, 0.24, 0.1, wahl({ c(236, 178, 70), c(60, 150, 150) }), stoff, PI / 4) end
	end
	for i = 1, 6 do k(x + (i - 3.5) * b / 6, y - h / 2 - 0.14, 0.1, 0.28, 0.04, d, stoff) end
end

-- Kirschgarten
local function zweig(x: number, y: number, b: number, h: number)
	-- mit Tusche gemalter Ast, daran Blüten; zwei Blütenblätter fallen
	b, h = math.min(b, 6.4) - 0.6, math.min(h, 5) - 0.6
	local s = if z() < 0.5 then -1 else 1
	local tusche = c(58, 40, 38)
	local function ort(u: number, v: number): (number, number) return x + s * u * b / 2, y + v * h / 2 end
	local p: { number } = {}
	for _, e in { { -1, -0.7 }, { -0.62, -0.28 }, { -0.2, -0.16 }, { 0.16, 0.2 }, { 0.58, 0.36 }, { 0.94, 0.76 } } do
		local ex, ey = ort(e[1], e[2])
		table.insert(p, ex)
		table.insert(p, ey)
	end
	zug(p, 0.3, 0.03, tusche, GLATT)
	local blueten: { { number } } = { { 0.94, 0.8, 1 }, { 0.6, 0.2, 0.9 }, { 0.3, 0.52, 1.1 }, { 0.02, 0.3, 0.8 }, { -0.12, -0.42, 1 }, { -0.5, -0.02, 1.1 }, { 0.74, 0.62, 0.7 }, { -0.74, -0.2, 0.7 } }
	for i, a in { { -0.2, -0.16, -0.12, -0.42 }, { 0.16, 0.2, 0.3, 0.52 }, { -0.62, -0.28, -0.5, -0.02 } } do
		local ax, ay = ort(a[1], a[2])
		local bx, by = ort(a[3], a[4])
		stab(ax, ay, bx, by, 0.13 - i * 0.01, 0.03, tusche, GLATT)
	end
	for i, e in blueten do
		if stufe < 3 and i % 2 == 0 then continue end
		local ex, ey = ort(e[1], e[2])
		local g = 0.34 * e[3]
		local f = wahl({ c(255, 158, 190), c(250, 122, 164), c(255, 196, 214) })
		for j = 0, 2 do
			local w = j * 2 * PI / 3 + i
			k(ex + math.cos(w) * g * 0.42, ey + math.sin(w) * g * 0.42, g * 1.1, g * 1.06, 0.04 + j * 0.005, if j == 1 then heller(f, 0.2) else f, GLATT, w)
		end
		k(ex, ey, g * 0.44, g * 0.44, 0.075, c(255, 226, 120), GLATT, PI / 4)
	end
	for i = 1, 3 do
		local ex, ey = ort(-0.3 + i * 0.4, -0.5 - z() * 0.4)
		k(ex, ey, 0.24, 0.14, 0.03, c(255, 170, 198), GLATT, z() * 3)
	end
end
local function kumiko(x: number, y: number, b: number, h: number)
	-- Holzgitter mit Sternmuster
	local g = math.min(b, h, 3.9) - 0.4
	k(x, y, g, g, 0.05, c(250, 240, 214), GLATT)
	for i = 0, 3 do
		local w = i * PI / 2
		k(x + math.cos(w) * g / 2, y + math.sin(w) * g / 2, g + 0.24, 0.24, 0.2, BRAUN2, HOLZ, w + PI / 2)
	end
	local n = if stufe >= 3 then 2 else 1
	local e = g / n
	for i = 1, n do
		for j = 1, n do
			local mx, my = x - g / 2 + (i - 0.5) * e, y - g / 2 + (j - 0.5) * e
			for a = 0, 3 do k(mx, my, if a % 2 == 0 then e else e * 1.38, 0.09, 0.09 + a * 0.004, BRAUN, HOLZ, a * PI / 4) end
			for a = 0, 3 do
				local w = a * PI / 2 + PI / 4
				k(mx + math.cos(w) * e * 0.36, my + math.sin(w) * e * 0.36, e * 0.7, 0.07, 0.08, BRAUN, HOLZ, w + PI / 2)
			end
		end
	end
	if n > 1 then
		k(x, y, 0.13, g, 0.14, BRAUN2, HOLZ)
		k(x, y, g, 0.13, 0.14, BRAUN2, HOLZ)
	end
end
local function bambus(x: number, y: number, b: number, h: number)
	b, h = math.min(b, 3.6), math.min(h, 7.5)
	local u = y - h / 2
	local n = math.floor((b - 0.6) / 0.6)
	for i = 1, n do
		local px, d, l = x + (i - (n + 1) / 2) * 0.6 + (z() - 0.5) * 0.14, 0.2 + z() * 0.1, h * (0.72 + z() * 0.26)
		local f = wahl({ c(126, 164, 78), c(150, 176, 88), c(104, 146, 74) })
		rohr(px, u, u + l, d, f, GLATT)
		for j = 1, math.floor(l / 1.5) do k(px, u + j * 1.5 - (i % 2) * 0.5, d + 0.06, 0.08, d + 0.03, dunkler(f, 0.3), GLATT) end
		if stufe >= 3 then
			for j = 1, 3 do
				local s = if (i + j) % 2 == 0 then 1 else -1
				k(px + s * 0.28, u + l - j * 0.55, 0.62, 0.16, 0.03, wahl({ c(112, 168, 72), c(88, 140, 62) }), GLATT, -s * (0.5 + z() * 0.4), 0.2)
			end
		end
	end
	for _, v in { 0.22, 0.58 } do k(x, u + h * v, b - 0.3, 0.13, 0.34, SEIL, Enum.Material.Fabric) end
end

-- Bergwerk
local function werkzeug(x: number, y: number, b: number, h: number)
	local l = math.min(b, h, 3.5) - 0.7
	k(x, y, l * 0.9, 0.2, 0.1, BRAUN2, HOLZ, nil, 0)
	local d = l * 0.35
	-- Spitzhacke und Schaufel über Kreuz
	stab(x - d, y - d, x + d, y + d, 0.17, 0.12, c(150, 104, 66), HOLZ, 0.1)
	stab(x + d, y - d, x - d, y + d, 0.17, 0.12, c(136, 94, 60), HOLZ, 0.22)
	stab(x + d - 0.62, y + d + 0.42, x + d + 0.06, y + d + 0.1, 0.24, 0.14, STAHL, METALL, 0.09)
	stab(x + d + 0.1, y + d + 0.06, x + d + 0.42, y + d - 0.62, 0.24, 0.14, STAHL, METALL, 0.09)
	k(x - d - 0.12, y + d + 0.12, 0.74, 0.94, 0.1, heller(STAHL, 0.15), METALL, PI / 4, 0.23)
	k(x - d - 0.12, y + d + 0.12, 0.5, 0.66, 0.12, STAHL, METALL, PI / 4, 0.23)
	k(x + d + 0.02, y - d - 0.02, 0.5, 0.16, 0.14, BRAUN, HOLZ, PI / 4, 0.22)
	for _, s in { -1, 1 } do rund(x + s * l * 0.36, y, 0.14, 0.2, DUNKEL, METALL) end
end
local function vernagelt(x: number, y: number, b: number, h: number)
	-- ein Loch in der Wand, mit Brettern zugenagelt
	local lb, lh = math.min(b, 3.4) * 0.62, math.min(h, 3.2) * 0.62
	k(x, y, lb, lh, 0.03, c(14, 11, 12), GLATT)
	k(x + lb * 0.2, y + lh * 0.4, lb * 0.5, lh * 0.34, 0.03, c(14, 11, 12), GLATT, 0.5)
	for i = 1, 3 do
		local w = (z() - 0.5) * 0.44
		local py = y + (i - 2) * lh * 0.34
		local l = lb * (1.36 + z() * 0.3)
		k(x, py, l, 0.36, 0.1 + i * 0.03, F.farbe:Lerp(c(186, 140, 92), 0.4 + z() * 0.3), HOLZ, w)
		for _, s in { -1, 1 } do k(x + s * math.cos(w) * l * 0.44, py + s * math.sin(w) * l * 0.44, 0.09, 0.09, 0.15 + i * 0.03, HELL, METALL, PI / 4) end
	end
end
local function seilrolle(x: number, y: number, b: number, h: number)
	local r = math.min(b / 2, (h - 0.9) / 2, 1.3) - 0.15
	y += 0.42
	rund(x, y + r - 0.05, 0.2, 0.36, DUNKEL, METALL)
	for i = 0, 2 do ring(x + (i - 1) * 0.05, y - i * 0.05, r - i * 0.11, 0.13, 0.12, if i == 1 then dunkler(SEIL, 0.14) else SEIL, 9, Enum.Material.Fabric, i * 0.08) end
	stab(x + r * 0.5, y - r * 0.8, x + r * 0.62, y - r - 0.7, 0.13, 0.12, SEIL, Enum.Material.Fabric)
	k(x + r * 0.62, y - r - 0.8, 0.22, 0.22, 0.16, dunkler(SEIL, 0.2), Enum.Material.Fabric)
end
local function ader(farben: { Color3 }, splitter: boolean): (number, number, number, number) -> ()
	-- Riss mit etwas Leuchtendem darin: Kristalle in der Höhle, Glut in der Lava
	return function(x: number, y: number, b: number, h: number)
		h, b = math.min(h - 0.4, 6.4), math.min(b, 3.4)
		local f = wahl(farben)
		local p = zacken(x, y, b, h, if stufe >= 3 then 6 else 4)
		zug(p, 0.34, 0.03, dunkler(F.farbe, 0.62))
		zug(p, 0.13, 0.045, f, NEON)
		for i = 2, #p / 2 - 1 do
			local ex, ey = ast(p[i * 2 - 1], x, b, b * (0.14 + z() * 0.14)), p[i * 2] - h * 0.07 * (1 + z())
			stab(p[i * 2 - 1], p[i * 2], ex, ey, 0.17, 0.035, dunkler(F.farbe, 0.62))
			stab(p[i * 2 - 1], p[i * 2], ex, ey, 0.07, 0.05, f, NEON)
			if splitter then
				for j = 1, 2 do
					local q = k(math.clamp(p[i * 2 - 1] + (z() - 0.5) * 0.3, x - b / 2 + 0.5, x + b / 2 - 0.5), p[i * 2] + (z() - 0.5) * 0.4, 0.2 + z() * 0.14, 0.5 + z() * 0.6, 0.22, if j == 1 then f else heller(f, 0.4), if j == 1 then NEON else GLATT, (z() - 0.5) * 1.6)
					q.CFrame *= CFrame.Angles(0.35, 0.6, 0)
				end
			end
		end
	end
end
local function ketten(x: number, y: number, b: number, h: number)
	-- zwei schwere Ketten, unten ein Haken und eine Kugel
	h = math.min(h, 9)
	local o = y + h / 2 - 0.2
	for i, s in { -1, 1 } do
		local px = x + s * math.min(b, 3) * 0.24
		k(px, o, 0.7, 0.34, 0.3, STAHL, METALL)
		local n = math.min(if stufe >= 3 then 9 else 5, math.floor((h - 1.6) * (if i == 1 then 0.9 else 0.62) / 0.5))
		for j = 1, n do
			local py = o - 0.1 - j * 0.46
			if j % 2 == 0 then
				k(px, py, 0.1, 0.56, 0.3, dunkler(STAHL, 0.2), METALL)
			else
				for _, e in { -1, 1 } do k(px + e * 0.13, py, 0.09, 0.5, 0.1, STAHL, METALL, nil, 0.1) end
			end
		end
		local u = o - 0.1 - (n + 1) * 0.46
		if i == 1 then
			stab(px, u + 0.2, px, u - 0.2, 0.16, 0.14, HELL, METALL, 0.08)
			stab(px, u - 0.2, px + 0.34, u - 0.5, 0.16, 0.14, HELL, METALL, 0.08)
			stab(px + 0.34, u - 0.5, px + 0.62, u - 0.2, 0.14, 0.14, HELL, METALL, 0.08)
		else
			rund(px, u - 0.24, 0.9, 0.36, c(44, 40, 44), METALL)
			for e = 0, 3 do k(px, u - 0.24, 1.18, 0.15, 0.14, c(70, 64, 68), METALL, e * PI / 4, 0.1) end
		end
	end
end

-- Dachgarten und Hafen
local function fallrohr(x: number, y: number, _b: number, h: number)
	local u, o = y - h / 2, y + h / 2
	local f = F.farbe:Lerp(c(116, 126, 128), 0.75)
	rohr(x, u + 0.3, o, 0.32, f, METALL, 0.04)
	k(x, o - 0.3, 0.74, 0.6, 0.4, dunkler(f, 0.15), METALL)
	k(x, u + 0.2, 0.44, 0.44, 0.36, dunkler(f, 0.15), METALL, 0.2)
	for i = 1, math.max(1, math.floor(h / 3)) do k(x, u + (i - 0.4) * h / math.max(1, math.floor(h / 3)), 0.6, 0.13, 0.38, dunkler(f, 0.35), METALL) end
	schlieren(x, u + 0.1, 0.7, 2, 0.5, dunkler(F.farbe, 0.25))
end
local function rankgitter(x: number, y: number, b: number, h: number)
	b, h = math.min(b, 3.8) - 0.3, math.min(h, 7.5) - 0.2
	local n, m = math.max(2, math.floor(b / 0.8)), math.max(3, math.floor(h / 1.1))
	for i = 0, n do k(x - b / 2 + i * b / n, y, 0.09, h, 0.09, c(236, 230, 214), HOLZ, nil, 0.08) end
	for i = 0, m do k(x, y - h / 2 + 0.1 + i * (h - 0.2) / m, b + 0.1, 0.09, 0.09, c(236, 230, 214), HOLZ) end
	local blatt = if stufe >= 3 then 16 else 7
	for i = 1, blatt do
		local v = (i / blatt) ^ 1.25
		local g = 0.55 + z() * 0.5
		k(x + (z() - 0.5) * (b - 0.4) * (1 - v * 0.45), y - h / 2 + 0.3 + v * (h - 0.8), g, g * 0.8, 0.06, wahl({ c(96, 150, 68), c(116, 172, 80), c(78, 126, 58) }), Enum.Material.LeafyGrass, z() * 3, 0.16 + z() * 0.08)
	end
	local f = wahl({ { c(255, 96, 128), c(255, 160, 180) }, { c(250, 214, 90), c(255, 240, 190) }, { c(196, 120, 240), c(232, 196, 255) } })
	for _ = 1, if stufe >= 3 then 6 else 3 do
		local v = z()
		local px, py = x + (z() - 0.5) * (b - 0.6) * (1 - v * 0.45), y - h / 2 + 0.5 + v * (h - 1.2)
		k(px, py, 0.34, 0.34, 0.06, f[1], GLATT, z(), 0.27)
		k(px, py, 0.34, 0.34, 0.06, f[1], GLATT, z() + PI / 4, 0.275)
		k(px, py, 0.15, 0.15, 0.06, f[2], GLATT, nil, 0.29)
	end
end
local function ziegelflecken(x: number, y: number, b: number, h: number)
	-- einzelne Ziegel stehen vor, andere sind heller gebrannt
	b, h = math.min(b, 5) - 0.3, math.min(h, 4) - 0.3
	for i = 1, if stufe >= 3 then 12 else 6 do
		local reihe = math.floor(z() * h / 0.5)
		local px = (math.floor((z() - 0.5) * b / 1.05 + 0.5) + (reihe % 2) * 0.5) * 1.05
		k(x + math.clamp(px, 0.5 - b / 2, b / 2 - 0.5), y - h / 2 + (math.min(reihe, math.floor(h / 0.5) - 1) + 0.5) * 0.5, 0.98, 0.42, 0.04 + (i % 3) * 0.05, wahl({ heller(F.farbe, 0.16), dunkler(F.farbe, 0.2), F.farbe:Lerp(c(206, 128, 84), 0.5) }), Enum.Material.Brick)
	end
end
local function verriegelung(x: number, y: number, b: number, h: number)
	-- Türen eines Containers: vier Stangen mit Griffen, Scharniere, Krallenspuren
	b, h = math.min(b, 4.6) - 0.3, math.min(h, 7.6) - 0.2
	local f, d = F.farbe, dunkler(F.farbe, 0.42)
	k(x, y, b, h, 0.05, heller(f, 0.06))
	k(x, y, 0.09, h, 0.07, d)
	for _, s in { -1, 1 } do
		k(x + s * b / 2, y, 0.16, h, 0.12, d)
		for _, e in { 0.18, 0.4 } do
			local px = x + s * b * e
			rohr(px, y - h / 2 + 0.1, y + h / 2 - 0.1, 0.15, HELL, METALL, 0.08)
			for _, v in { -0.42, 0, 0.42 } do k(px, y + v * h, 0.34, 0.22, 0.2, STAHL, METALL, nil, 0.05) end
		end
		k(x + s * b * 0.29, y - h * 0.06, b * 0.24, 0.14, 0.12, STAHL, METALL, s * 0.12, 0.2)
	end
	local s = if z() < 0.5 then -1 else 1 -- da wollte etwas hinein: vier Hiebe über eine der Türen
	for i = 1, if stufe >= 3 then 4 else 3 do hieb(x + s * b * 0.29 + (i - 2.5) * b * 0.085, y + h * 0.26 + (i % 2) * 0.12, -PI / 2 - s * 0.24, h * ({ 0.24, 0.32, 0.3, 0.2 })[i], 0.12, c(12, 12, 16), nil, 0.05) end
	schlieren(x, y - h * 0.1, b * 0.8, 4, h * 0.34, f:Lerp(ROST, 0.45))
end
local function anker(x: number, y: number, b: number, h: number)
	local g = math.min(b / 3, h / 4, 1.15)
	local f = c(44, 50, 62)
	k(x, y - g * 0.1, g * 0.3, g * 2.7, 0.2, f, METALL)
	k(x, y + g * 0.85, g * 1.5, g * 0.26, 0.24, f, METALL)
	ring(x, y + g * 1.5, g * 0.3, g * 0.14, 0.18, f, 7, METALL)
	for _, s in { -1, 1 } do
		stab(x, y - g * 1.42, x + s * g * 0.72, y - g * 1.12, g * 0.3, 0.2, f, METALL)
		stab(x + s * g * 0.72, y - g * 1.12, x + s * g * 1.1, y - g * 0.5, g * 0.26, 0.2, f, METALL)
		k(x + s * g * 1.12, y - g * 0.42, g * 0.42, g * 0.42, 0.24, f, METALL, PI / 4)
	end
	-- ein Tau: durch den Ring, einmal um den Schaft und hinunter
	local p: { number } = {}
	for _, e in { { 0.42, 1.72 }, { 0.12, 1.5 }, { -0.34, 1.16 }, { -0.5, 0.62 }, { -0.1, 0.24 }, { 0.36, 0.02 }, { 0.44, -0.42 }, { 0.02, -0.74 }, { -0.4, -0.9 }, { -0.52, -1.3 } } do
		table.insert(p, x + e[1] * g)
		table.insert(p, y + e[2] * g)
	end
	for i = 1, #p / 2 - 1 do stab(p[i * 2 - 1], p[i * 2], p[i * 2 + 1], p[i * 2 + 2], g * 0.15, 0.13, if i % 2 == 0 then SEIL else dunkler(SEIL, 0.1), Enum.Material.Fabric, 0.2) end
end

-- ---------- Spuren vom Kampf ----------
-- Vier Krallen quer über die Wand; in Lava, Neonstadt und Höhle glüht es darin
local function krallen(glut: { Color3 }?): (number, number, number, number) -> ()
	return function(x: number, y: number, b: number, h: number)
		local g = math.min(b, h, 5) - 0.3
		local n = if stufe >= 3 then 4 else 3
		local s = if z() < 0.5 then -1 else 1
		local w = -PI / 2 - s * (0.26 + z() * 0.14)
		local tief = dunkler(F.farbe, 0.8)
		local f: Color3? = if glut then wahl(glut) else nil
		for i = 1, n do
			local o = (i - (n + 1) / 2) * g * 0.16
			hieb(x + o, y + s * o * 0.3 + (z() - 0.5) * g * 0.05, w + (i - 2.5) * 0.03 * s, g * ({ 0.66, 0.94, 0.88, 0.6 })[i], g * 0.062 + 0.03, tief, f)
		end
	end
end
-- Eine Salve ist quer über die Wand gelaufen
local function einschuesse(x: number, y: number, b: number, h: number)
	b, h = math.min(b, 5.6) - 1.1, math.min(h, 3.6) - 1.1
	local n = if stufe >= 3 then 8 else 5
	local kante, mat = bruch()
	local s = if z() < 0.5 then -1 else 1
	for i = 1, n do
		local u = (i - (n + 1) / 2) / (n - 1)
		local px, py, d = x + u * b, y + (s * u * 0.6 + (z() - 0.5) * 0.4) * h, (0.2 + z() * 0.14) * (if i == 1 + math.floor(n / 2) then 1.7 else 1)
		if stufe >= 3 then -- Risse laufen vom Loch weg
			local a = z() * 6
			for j = 0, 2 do dreieck(px + math.cos(a + j * 2.1) * d * 0.5, py + math.sin(a + j * 2.1) * d * 0.5, a + j * 2.1 + 0.2, 0.26 + z() * 0.24, 0.1, 0.02, dunkler(F.farbe, 0.66), GLATT) end
		end
		rund(px, py, d * (1.45 + z() * 0.3), 0.03, if i % 2 == 0 then kante else dunkler(kante, 0.25), mat)
		rund(px, py, d, 0.04, c(10, 10, 13), GLATT)
	end
end
-- Etwas ist durch die Wand gebrochen: ein schwarzes Loch, ringsum biegen sich die Zacken nach draußen, drinnen hängen Kabel
local function aufgerissen(farben: { Color3 }): (number, number, number, number) -> ()
	return function(x: number, y: number, b: number, h: number)
		local r = math.min(b, h, 4.2) / 2.3 - 0.2
		local kante, mat = bruch()
		local schwarz = c(9, 8, 12)
		rund(x, y, r * 1.16, 0.03, schwarz, GLATT)
		for i = 1, if stufe >= 3 then 3 else 2 do
			local a, f = z() * PI, wahl(farben) :: Color3
			local u, v, d = math.cos(a) * r * 0.4, math.sin(a) * r * 0.4, (i - 2) * r * 0.2
			stab(x - u - v * d, y - v + u * d, x + u - v * d, y + v + u * d, 0.08, 0.05, if i == 2 then DUNKEL:Lerp(STAHL, 0.5) else f, if i == 2 then METALL else NEON, 0.02)
		end
		local n = if stufe >= 3 then 11 else 7
		local s = if z() < 0.5 then -1 else 1
		for i = 1, n do
			local a = (i + (z() - 0.5) * 0.4) * 2 * PI / n
			local cx, cy = math.cos(a), math.sin(a)
			-- so weit ist die Wand hier eingerissen, und daneben steht das Blech ab, das dort fehlt
			dreieck(x + cx * r * 0.5, y + cy * r * 0.5, a, r * (0.3 + z() * 0.16), s * r * 0.3, 0.025, schwarz, GLATT)
			local lang, breit = r * (0.4 + z() * 0.16), r * 4.6 / n
			local auf = math.asin(math.min(0.8, 0.4 / lang)) * (0.6 + z() * 0.4) -- so steil steht es ab
			zacke(Vector3.new(x + cx * r * 0.52, y + cy * r * 0.52, 0.05), Vector3.new(cx * math.cos(auf), cy * math.cos(auf), math.sin(auf)), Vector3.new(cy * s, -cx * s, 0),
				lang, breit, 0.05, if i % 3 == 0 then dunkler(kante, 0.35) else kante, mat)
		end
		schlieren(x, y - r * 0.6, r, 3, 1.7, F.farbe:Lerp(ROST, 0.4))
	end
end
-- Ein Sägeblatt steckt in der Wand
local function saegeblatt(x: number, y: number, b: number, h: number)
	local r = math.min(b, h, 4.4) / 2 - 0.2
	local n = if stufe >= 3 then 16 else 10
	local ab = z() * PI
	local f = c(160, 167, 180):Lerp(ROST, 0.04 + z() * 0.12)
	rund(x, y, r * 1.64, 0.1, f, METALL, 0.05)
	for i = 1, n do -- Zähne: vorn steil, hinten schräg, alle in dieselbe Richtung
		local a = ab + i * 2 * PI / n
		dreieck(x + math.cos(a) * r * 0.8, y + math.sin(a) * r * 0.8, a + PI / 2, 5.3 * r / n, -r * 0.2, 0.1, heller(f, if i % 2 == 0 then 0.25 else 0.1), METALL, 0.05)
	end
	for i = 0, 3 do
		local a = ab + 0.4 + i * PI / 2
		k(x + math.cos(a) * r * 0.55, y + math.sin(a) * r * 0.55, r * 0.34, 0.09, 0.11, c(20, 20, 26), GLATT, a, 0.05)
	end
	rund(x, y, r * 0.62, 0.16, DUNKEL, METALL, 0.05)
	rund(x, y, r * 0.26, 0.24, HELL, METALL, 0.05)
	schlieren(x, y - r * 0.55, r * 1.1, 3, r * 1.3, c(24, 18, 20)) -- altes Öl
end
-- Zwei gekreuzte Klingen: schlanke Katanas im Kirschgarten, breite Bronzeschwerter im Tempel
local function klingen(stahl: Color3, griff: Color3, zier: Color3, schlank: boolean?): (number, number, number, number) -> ()
	return function(x: number, y: number, b: number, h: number)
		local l = (math.min(b, h, 5.2) - 0.4) * 1.24
		for i, s in { -1, 1 } do
			local w = PI / 2 + s * 0.78
			local ax, ay, vor = math.cos(w), math.sin(w), 0.04 + (i - 1) * 0.13
			local function ort(u: number, q: number): (number, number) return x + ax * u * l - ay * q * s, y + ay * u * l + ax * q * s end
			local d = if schlank then l * 0.016 + 0.045 else l * 0.028 + 0.05
			local x0, y0 = ort(-0.2, 0)
			local x1, y1 = ort(0.36, 0)
			stab(x0, y0, x1, y1, d * 2, 0.07, stahl, METALL, vor)
			local x2, y2 = ort(0.36, -d)
			dreieck(x2, y2, w, l * 0.13, s * d * 2, 0.07, stahl, METALL, vor) -- die Spitze
			local x3, y3 = ort(-0.18, d * 0.62)
			local x4, y4 = ort(0.38, d * 0.62)
			stab(x3, y3, x4, y4, d * 0.5, 0.085, heller(stahl, 0.55), METALL, vor) -- die Schneide
			local x5, y5 = ort(-0.215, 0)
			if schlank then rund(x5, y5, d * 4.4, 0.12, zier, METALL, vor) else k(x5, y5, l * 0.03, d * 5.4, 0.12, zier, METALL, w, vor) end
			local x6, y6 = ort(-0.46, 0)
			stab(x6, y6, x5, y5, d * 1.7, 0.11, griff, GLATT, vor)
			if stufe >= 3 then
				for j = 1, 3 do
					local x7, y7 = ort(-0.23 - j * 0.055, 0)
					k(x7, y7, l * 0.018, d * 2, 0.13, zier, METALL, w + 0.5, vor)
				end
			end
			local x8, y8 = ort(-0.475, 0)
			rund(x8, y8, d * (if schlank then 1.9 else 2.6), 0.13, zier, METALL, vor)
		end
	end
end
-- Schädel eines gehörnten Roboters, als Beute an die Wand genagelt; in den Augen glimmt es noch
local function hornschaedel(farbe: Color3, auge: Color3): (number, number, number, number) -> ()
	return function(x: number, y: number, b: number, h: number)
		local g = math.min(b, h * 1.12, 4.8) - 0.3
		local f, dunkel, m = farbe:Lerp(F.farbe, 0.08), c(16, 13, 16), METALL
		y -= g * 0.04
		for _, s in { -1, 1 } do
			-- Horn: drei Stücke, immer dünner, hinaus und hinauf
			stab(x + s * g * 0.12, y + g * 0.13, x + s * g * 0.29, y + g * 0.12, g * 0.13, 0.2, dunkler(f, 0.3), m, 0.03)
			stab(x + s * g * 0.29, y + g * 0.12, x + s * g * 0.41, y + g * 0.22, g * 0.1, 0.17, dunkler(f, 0.12), m, 0.04)
			dreieck(x + s * g * 0.45, y + g * 0.18, PI / 2 - s * 0.16, g * 0.27, s * g * 0.09, 0.14, f, m, 0.05)
			-- Schläfe und Backe laufen zur Schnauze zusammen
			dreieck(x + s * g * 0.085, y - g * 0.02, -PI / 2, g * 0.3, s * g * 0.1, 0.24, dunkler(f, 0.1), m)
			dreieck(x + s * g * 0.02, y + g * 0.17, if s > 0 then 0 else PI, g * 0.17, s * g * 0.08, 0.26, f, m)
			-- Augenhöhle, böse nach innen geneigt, darin die Glut
			dreieck(x + s * g * 0.055, y + g * 0.015, if s > 0 then 0.42 else PI - 0.42, g * 0.135, s * g * 0.085, 0.3, dunkel, GLATT)
			dreieck(x + s * g * 0.08, y + g * 0.035, if s > 0 then 0.42 else PI - 0.42, g * 0.075, s * g * 0.042, 0.32, auge, NEON)
			dreieck(x + s * g * 0.014, y - g * 0.29, PI / 2, g * 0.07, -s * g * 0.045, 0.31, dunkel, GLATT) -- Nüstern
			if stufe >= 3 then dreieck(x + s * g * 0.055, y - g * 0.36, -PI / 2, g * 0.09, -s * g * 0.05, 0.2, heller(f, 0.2), m) end -- Hauer
		end
		k(x, y + g * 0.06, g * 0.37, g * 0.22, 0.24, f, m)
		k(x, y - g * 0.16, g * 0.18, g * 0.4, 0.28, heller(f, 0.08), m)
		k(x, y + g * 0.05, g * 0.045, g * 0.26, 0.31, heller(f, 0.2), m)
		stab(x + g * 0.05, y + g * 0.17, x + g * 0.1, y + g * 0.08, 0.05, 0.26, dunkel, GLATT) -- ein Sprung in der Stirn
		if stufe >= 3 then
			stab(x + g * 0.1, y + g * 0.08, x + g * 0.07, y + g * 0.0, 0.04, 0.26, dunkel, GLATT)
			for _, s in { -1, 1 } do rund(x + s * g * 0.15, y + g * 0.13, 0.12, 0.29, HELL, METALL) end
		end
	end
end

-- ---------- Welten ----------
-- f malt; b/h so viel Platz braucht es mindestens, B/H mehr nutzt es nicht. boden: beginnt am Sockel.
type Ding = { n: string, f: (number, number, number, number) -> (), b: number, h: number, B: number, H: number, boden: boolean?, oft: number? }
type Welt = { linien: (() -> ())?, dinge: { Ding } }
local GANZ = 99

local LUEFTER: Ding = { n = "luefter", f = luefter, b = 2.6, h = 2.2, B = 4, H = 3 }
local GEBLAESE: Ding = { n = "geblaese", f = geblaese, b = 3, h = 3, B = 4.4, H = 4.4, oft = 1.2 }
local KASTEN: Ding = { n = "schaltkasten", f = schaltkasten, b = 2, h = 2.6, B = 2, H = 7 }
local LUKE: Ding = { n = "luke", f = luke, b = 3.2, h = 3.6, B = 3.2, H = 3.6 }
local FLICKEN: Ding = { n = "flicken", f = flicken, b = 2.6, h = 2.2, B = 3.8, H = 3, oft = 0.8 }
local KRALLEN: Ding = { n = "krallen", f = krallen(), b = 2.6, h = 2.6, B = 5, H = 5, oft = 1.3 }
local SALVE: Ding = { n = "einschuesse", f = einschuesse, b = 3, h = 2, B = 5.6, H = 3.6 }
local SAEGE: Ding = { n = "saegeblatt", f = saegeblatt, b = 2.6, h = 2.6, B = 4.4, H = 4.4 }
local RISS: Ding = { n = "aufgerissen", f = aufgerissen({ CYAN, c(255, 190, 70), GLUT }), b = 2.6, h = 2.6, B = 4.2, H = 4.2 }
local function glueht(farben: { Color3 }): Ding return { n = "krallen", f = krallen(farben), b = 2.6, h = 2.6, B = 5, H = 5, oft = 1.3 } end

-- Blechplatten: dunkle Fugen, hier und da läuft Rost herunter
local function blech(zeile: number, spalte: number): () -> ()
	return function()
		local d = dunkler(F.farbe, 0.42)
		reihen(zeile * 0.8, zeile, function(y: number)
			linie(true, y, 0.09, 0.024, d, GLATT)
			if z() < 0.6 then
				local r = F.felder[1 + math.floor(z() * #F.felder) % math.max(1, #F.felder)]
				if r and y < r[4] and y - 1.7 > r[2] and r[3] - r[1] > 1.6 then schlieren(r[1] + 0.8 + z() * (r[3] - r[1] - 1.6), y, 1.2, 2, 1.6, F.farbe:Lerp(ROST, 0.28)) end
			end
		end)
		spalten(spalte, function(x: number) linie(false, x, 0.09, 0.024, d, GLATT) end)
	end
end
-- Bretter: quer (Haus im Schnee, am Hafen) oder hoch (Bergwerk); hier und da stößt ein Brett an das nächste
local function bretter(quer: boolean, breit: number): () -> ()
	return function()
		local d = dunkler(F.farbe, 0.38)
		if quer then
			local vor: number? = nil
			reihen(breit * 0.7, breit, function(y: number)
				linie(true, y, 0.06, 0.024, d, GLATT)
				if vor and stufe >= 3 and z() < 0.7 then
					local x = F.x0 + 1 + z() * (F.x1 - F.x0 - 2)
					linie(false, x, 0.06, 0.024, d, GLATT, vor, y)
				end
				vor = y
			end)
		else
			spalten(breit, function(x: number) linie(false, x, 0.07, 0.024, d, GLATT) end)
			for _, y in { F.y0 + 1.6, F.y1 - 1.2 } do linie(true, y, 0.3, 0.09, dunkler(F.farbe, 0.2), HOLZ) end
		end
	end
end
-- Steinquader: durchgehende Lagerfugen, dazwischen versetzte Stoßfugen, einzelne Steine heller oder dunkler
local function quader(hoch: number, breit: number): () -> ()
	return function()
		local d = dunkler(F.farbe, 0.36)
		local vor: number? = nil
		reihen(hoch * 0.6, hoch, function(y: number, i: number)
			linie(true, y, 0.09, 0.024, d)
			local u: number? = vor
			if u then
				spalten(breit, function(x: number)
					local px = x + (if i % 2 == 0 then breit / 2 else 0)
					if px < F.x1 - 0.5 and z() < (if stufe >= 3 then 0.62 else 0.35) then linie(false, px, 0.09, 0.024, d, nil, u, y) end
				end)
			end
			vor = y
		end)
	end
end

-- So weit unten fängt die freie Wand an (über dem Sockel)
local function unten(): number
	local y = math.huge
	for _, r in F.felder do y = math.min(y, r[2]) end
	return if y < 4 then y else F.y0
end
-- Lehm: unten ein anderer Anstrich mit unruhigem Rand, darüber Spuren vom Regen
local function lehm()
	local u = unten()
	local h = math.min(1.5 + z() * 0.8, (F.y1 - u) * 0.45)
	local f = if z() < 0.5 then dunkler(F.farbe, 0.17) else F.farbe:Lerp(wahl({ c(236, 212, 168), c(184, 88, 58) }), 0.32)
	linie(true, u + h / 2, h, 0.02, f)
	if z() < 0.6 then -- ein gemalter Streifen über dem Anstrich
		local s: Color3 = wahl({ c(38, 128, 134), c(236, 206, 150), c(176, 72, 48) })
		linie(true, u + h + 0.62, 0.2, 0.021, s:Lerp(F.farbe, 0.25), GLATT)
	end
	if F.wert < 60 then return end
	for i = 1, if stufe >= 3 then math.clamp(math.floor((F.x1 - F.x0) / 4), 1, 3) else 1 do
		local b = math.min(1.6 + z() * 2.2, F.x1 - F.x0 - 0.6)
		local x = F.x0 + b / 2 + 0.2 + z() * math.max(0, F.x1 - F.x0 - b - 0.4)
		if frei(x - b / 2, u + h - 0.4, x + b / 2, u + h + 0.5) then k(x, u + h - 0.08, b, 0.42, 0.022 + i * 0.001, f, nil, (if i % 2 == 0 then 1 else -1) * (0.05 + z() * 0.12)) end
	end
	for _ = 1, if stufe >= 3 and F.wert > 110 then 2 else 1 do
		local r = F.felder[1 + math.floor(z() * math.min(3, #F.felder)) % math.max(1, #F.felder)]
		if r and r[3] - r[1] > 1.8 and r[4] - r[2] > 2.4 then schlieren(r[1] + 0.9 + z() * (r[3] - r[1] - 1.8), r[4], 1.4, 3, math.min(2.6, r[4] - r[2]), dunkler(F.farbe, 0.13)) end
	end
end
-- Ziegel: Gesims auf halber Höhe, unten dunkler gestrichen
local function ziegelwand()
	local u = unten()
	local h = math.min(1.3 + z() * 0.5, (F.y1 - u) * 0.45)
	linie(true, u + h / 2, h, 0.02, dunkler(F.farbe, 0.2))
	linie(true, u + h + 0.08, 0.16, 0.08, heller(F.farbe, 0.3), Enum.Material.Concrete)
	if F.y1 > 9 then
		linie(true, 7.3, 0.34, 0.07, heller(F.farbe, 0.3), Enum.Material.Concrete) -- flacher als die Platte eines Lüfters (0,1): Gleich dick flackerte das Band quer darüber
		linie(true, 7.02, 0.2, 0.07, dunkler(F.farbe, 0.25))
	end
end
-- Fachwerk: dunkle Balken teilen den hellen Putz in Felder; was hängt, kommt dazwischen
local function fachwerk()
	local dick, t = 0.32, 0.1
	local function balken(quer: boolean, wo: number)
		linie(quer, wo, dick, t, BRAUN2, HOLZ)
		table.insert(F.davor, if quer then { F.x0, wo - dick / 2, F.x1, wo + dick / 2 } else { wo - dick / 2, F.y0, wo + dick / 2, F.y1 })
	end
	if F.y1 - F.y0 > 8 then balken(true, 6.9) end
	spalten(5.4, function(x: number) balken(false, x) end)
	F.felder = freieFelder({ F.x0 + 0.12, F.y0 + 0.1, F.x1 - 0.12, F.y1 - 0.1 }, F.davor)
end

local WELT: { [string]: Welt } = {
	hall = { linien = blech(3.6, 3.9), dinge = { GEBLAESE, LUEFTER, KASTEN, LUKE, FLICKEN,
		{ n = "rohre", f = rohre({ STAHL, KUPFER, HELL }), b = 1.9, h = 5, B = 3, H = GANZ, oft = 1.2 },
		SAEGE, KRALLEN, SALVE, RISS } },
	moon = { linien = blech(3.2, 3.6), dinge = { LUEFTER, KASTEN, LUKE,
		{ n = "kuehlrippen", f = kuehlrippen, b = 2.8, h = 3, B = 4.2, H = 4.6, oft = 1.3 },
		{ n = "rohre", f = rohre({ c(236, 240, 246), c(236, 130, 48), STAHL }), b = 1.9, h = 5, B = 3, H = GANZ },
		RISS, KRALLEN, SALVE } },
	neon = { linien = blech(4.2, 4.6), dinge = { GEBLAESE, KASTEN,
		{ n = "leiterbahn", f = leiterbahn, b = 3.4, h = 3, B = 7.4, H = 5, oft = 1.6 },
		glueht({ CYAN, PINK, VIOLETT }),
		{ n = "aufgerissen", f = aufgerissen({ CYAN, PINK, VIOLETT }), b = 2.6, h = 2.6, B = 4.2, H = 4.2 },
		{ n = "rohre", f = rohre({ c(52, 48, 78), c(80, 74, 112) }, CYAN), b = 1.9, h = 5, B = 3, H = GANZ } } },
	temple = { linien = quader(2, 3.4), dinge = { KRALLEN,
		{ n = "klingen", f = klingen(c(196, 150, 84), c(58, 74, 60), c(236, 190, 84)), b = 3, h = 3, B = 5.2, H = 5.2 },
		{ n = "hornschaedel", f = hornschaedel(c(206, 164, 92), c(120, 255, 140)), b = 3, h = 2.7, B = 4.8, H = 4.4 },
		{ n = "maeander", f = maeander, b = 5, h = 1.7, B = 11, H = 1.7, oft = 0.8 },
		{ n = "riss", f = riss(), b = 2.2, h = 3, B = 3, H = 6.4 },
		{ n = "moos", f = moos, b = 2.2, h = 2.6, B = 4, H = 4.4 } } },
	desert = { linien = lehm, dinge = {
		{ n = "mauerflicken", f = mauerflicken, b = 2.8, h = 2.4, B = 5, H = 4.2, oft = 1.6 },
		{ n = "balkenreihe", f = balkenreihe, b = 5, h = 1.8, B = 13, H = 1.8 },
		{ n = "leiter", f = leiter, b = 2.1, h = 5.4, B = 2.1, H = 9, boden = true, oft = 0.6 },
		{ n = "teppich", f = teppich, b = 2.6, h = 3.8, B = 3.2, H = 5 },
		{ n = "hornschaedel", f = hornschaedel(c(222, 206, 176), c(255, 70, 40)), b = 3, h = 2.7, B = 4.8, H = 4.4 },
		KRALLEN, SALVE,
		{ n = "riss", f = riss(), b = 2.2, h = 3, B = 3, H = 6.4, oft = 1.3 } } },
	lava = { linien = quader(2.6, 3), dinge = { LUKE, glueht({ GLUT, c(255, 70, 24) }),
		{ n = "hornschaedel", f = hornschaedel(c(150, 128, 122), GLUT), b = 3, h = 2.7, B = 4.8, H = 4.4 },
		{ n = "ader", f = ader({ GLUT, c(255, 150, 40) }, false), b = 2.4, h = 3.4, B = 3.6, H = 7, oft = 1.6 },
		{ n = "ketten", f = ketten, b = 2.6, h = 4, B = 3.2, H = GANZ, oft = 1.2 },
		{ n = "rohre", f = rohre({ c(60, 52, 54), c(96, 82, 80) }, GLUT), b = 1.9, h = 5, B = 3, H = GANZ },
		FLICKEN } },
	sakura = { linien = fachwerk, dinge = {
		{ n = "zweig", f = zweig, b = 3.6, h = 3, B = 7, H = 5.4, oft = 1.4 },
		{ n = "klingen", f = klingen(c(206, 214, 226), c(120, 26, 34), c(226, 178, 70), true), b = 3, h = 3, B = 5.2, H = 5.2, oft = 1.4 },
		KRALLEN,
		{ n = "kumiko", f = kumiko, b = 3, h = 3, B = 4.2, H = 4.2 },
		{ n = "bambus", f = bambus, b = 2.4, h = 4, B = 3.8, H = 7.5, boden = true, oft = 1.2 } } },
	cave = { linien = quader(2.6, 3.6), dinge = { glueht({ c(176, 96, 255), c(70, 210, 230), c(255, 80, 200) }),
		{ n = "werkzeug", f = werkzeug, b = 2.8, h = 2.8, B = 3.8, H = 3.8 },
		{ n = "seilrolle", f = seilrolle, b = 2.2, h = 2.8, B = 2.8, H = 3 },
		{ n = "ader", f = ader({ c(150, 90, 255), c(70, 210, 230), c(230, 90, 200) }, true), b = 2.6, h = 3, B = 3.6, H = 7, oft = 1.6 } } },
	roof = { linien = ziegelwand, dinge = { LUEFTER, KASTEN, KRALLEN, SALVE,
		{ n = "fallrohr", f = fallrohr, b = 1.1, h = 6, B = 1.1, H = GANZ, oft = 0.8 },
		{ n = "rankgitter", f = rankgitter, b = 2.6, h = 4.2, B = 4, H = 7.6, boden = true, oft = 1.6 },
		{ n = "ziegelflecken", f = ziegelflecken, b = 2.6, h = 2.2, B = 5, H = 4, oft = 1.3 } } },
	port = { dinge = { LUEFTER, KRALLEN, SALVE, SAEGE,
		{ n = "verriegelung", f = verriegelung, b = 3.2, h = 5, B = 4.8, H = 7.8, oft = 1.4 },
		{ n = "anker", f = anker, b = 2.8, h = 3.6, B = 3.6, H = 4.8 },
		FLICKEN } },
}
-- Häuser in Welten, deren Mauern sonst aus etwas anderem sind: Der Stoff der Wand entscheidet
local HAUS: { [string]: Welt } = {
	cave = { linien = bretter(false, 1.1), dinge = { KRALLEN,
		{ n = "werkzeug", f = werkzeug, b = 2.8, h = 2.8, B = 3.8, H = 3.8 },
		{ n = "seilrolle", f = seilrolle, b = 2.2, h = 2.8, B = 2.8, H = 3 },
		{ n = "vernagelt", f = vernagelt, b = 2.6, h = 2.4, B = 3.6, H = 3.4, oft = 1.3 } } },
	ice = { linien = bretter(true, 0.95), dinge = { KRALLEN,
		{ n = "brennholz", f = brennholz, b = 2.8, h = 2.6, B = 4.4, H = 2.6, boden = true, oft = 1.4 },
		{ n = "schlitten", f = schlitten, b = 2.2, h = 4, B = 2.2, H = 4 } } },
	port = { linien = bretter(true, 0.95), dinge = { SALVE,
		{ n = "anker", f = anker, b = 2.8, h = 3.6, B = 3.6, H = 4.8 },
		{ n = "fallrohr", f = fallrohr, b = 1.1, h = 6, B = 1.1, H = GANZ },
		{ n = "seilrolle", f = seilrolle, b = 2.2, h = 2.8, B = 2.8, H = 3 } } },
}
WELT.ice = { linien = quader(2.8, 4.2), dinge = { KRALLEN,
	{ n = "eisriss", f = riss(function(f: Color3): Color3 return f:Lerp(WEISS, 0.7) end), b = 2.2, h = 3, B = 3, H = 6.4, oft = 1.4 },
	{ n = "eingefroren", f = eingefroren, b = 3.4, h = 5, B = 3.4, H = 5, oft = 1.2 } } }
WELT.zmb = WELT.hall

-- ---------- Karten mit neuem Aussehen (shared/Kartenbild.luau) ----------
-- Ihre Wände bekommen zuerst alle ihre Tafeln (keine große Wand bleibt eine leere Platte), dann eine Leitung in einer Linie rundherum, dann eigene Dinge und
-- zuletzt einen Handlauf, wo noch Platz ist: So wirkt die Mauer gebaut statt beklebt
local ISOLIERT, SCHNEE = c(150, 152, 150), c(206, 215, 228)
local SOCKEL = c(80, 95, 88) -- alter graugrüner Anstrich
local ROHR, PRITSCHE = 8.3, 9.35 -- so hoch laufen Heizrohr und Kabelpritsche
local TRASSE_U, TRASSE_O = 7.55, 9.75 -- diesen Streifen braucht die Leitung
-- „Mittel“ bekommt nur Rohr und Halter
local enden: { { f: Flaeche, x: number, o: Vector3 } } = {} -- hier geht ein Rohr am Rand seines Mauerstücks weiter, wenn das Nachbarstück auch eins hat
local function trasse()
	if F.stoff ~= METALL or F.y1 < 9.9 or F.x1 - F.x0 < 5 then return end
	-- Was im Weg steht: von, bis und wie weit das Rohr noch hinein muss, damit es daran anliegt (−1: Dort steht nichts in seiner Höhe, es biegt in die Wand ab)
	local zu: { { number } } = { { F.x1, F.x1, if F.ecke1 then -1 else 0, 0 } }
	for _, r in F.davor do
		if r[2] < TRASSE_O and r[4] > 7.7 then
			local rand = r[5] or 0
			local von, bis = r[7], r[8]
			local dran = von and bis and r[2] + rand < ROHR - 0.45 and r[4] - rand > ROHR + 0.2
			table.insert(zu, { r[1], r[3], if dran and von then von - r[1] + 0.03 else -1, if dran and bis then r[3] - bis + 0.03 else -1 })
		end
	end
	table.sort(zu, function(p: { number }, q: { number }) return p[1] < q[1] end)
	local rost = F.farbe:Lerp(ROST, 0.55)
	local neu: { Rechteck } = {}
	local viel = stufe >= 3
	local function stueck(a: number, b: number, links: number, rechts: number)
		if b - a < 3.2 then return end
		local m, l = (a + b) / 2, b - a
		auf = STOFFE.rohr
		liegt(ROHR, if links < 0 then a + 0.2 else a - links, if rechts < 0 then b - 0.2 else b + rechts, 0.4, ISOLIERT, METALL, 0.1)
		auf = nil
		if links < 0 then rund(a + 0.23, ROHR, 0.46, 0.54, ISOLIERT, METALL) end
		if rechts < 0 then rund(b - 0.23, ROHR, 0.46, 0.54, ISOLIERT, METALL) end
		if links == 0 and a == F.x0 then table.insert(enden, { f = F, x = a + 0.2, o = (F.cf * CFrame.new(a, ROHR, 0)).Position }) end
		if rechts == 0 and b == F.x1 then table.insert(enden, { f = F, x = b - 0.2, o = (F.cf * CFrame.new(b, ROHR, 0)).Position }) end
		if viel then
			k(m, PRITSCHE, l, 0.26, 0.05, dunkler(STAHL, 0.3), METALL, nil, 0.34)
			k(m, PRITSCHE - 0.1, l, 0.05, 0.3, dunkler(STAHL, 0.3), METALL, nil, 0.04)
			liegt(ROHR - 0.42, a - math.max(0, links), b + math.max(0, rechts), 0.2, rost, METALL, 0.1)
			liegt(PRITSCHE + 0.03, a, b, 0.2, DUNKEL, GLATT, 0.12)
			k(m, ROHR + 0.235, l - 0.5, 0.09, 0.3, SCHNEE, Enum.Material.Snow, nil, 0.15) -- Schnee liegt auf dem Rohr, deutlich höher als die Schellen: sonst flackerte es
		end
		-- Halter in festem Abstand, unter manchem läuft Rost herunter
		local n = math.max(1, math.floor(l / (if viel then 5.5 else 10) + 0.5))
		for i = 1, n do
			local x = a + (i - 0.5) * l / n
			k(x, (ROHR + PRITSCHE) / 2 - 0.2, 0.22, PRITSCHE - ROHR + 0.7, 0.09, dunkler(STAHL, 0.45), METALL)
			if viel then
				k(x, ROHR, 0.18, 0.5, 0.5, dunkler(STAHL, 0.2), METALL, nil, 0.05)
				if z() < 0.35 then k(x + 0.02, ROHR - 1.25, 0.16 + z() * 0.14, 1.1 + z() * 0.5, RINN, rost) end
			end
		end
		-- an einem Ende geht das Rohr zum Boden hinunter
		if viel and l > 7 then
			local x = if z() < 0.5 then a + 0.7 else b - 0.7
			if frei(x - 0.4, F.y0, x + 0.4, 7.4) then
				auf = STOFFE.rohr
				rohr(x, F.y0, ROHR, 0.34, ISOLIERT, METALL, 0.12)
				auf = nil
				k(x, F.y0 + 0.5, 0.6, 0.16, 0.52, dunkler(STAHL, 0.2), METALL)
				table.insert(neu, { x - 0.5, F.y0, x + 0.5, TRASSE_U + 0.05 })
			end
		end
		table.insert(neu, { a, TRASSE_U, b, TRASSE_O })
	end
	local hier, links = F.x0, if F.ecke0 then -1 else 0
	for _, r in zu do
		if r[1] > hier then stueck(hier, math.min(r[1], F.x1), links, r[3]) end
		if r[2] > hier then hier, links = r[2], r[4] end
	end
	if #neu == 0 then return end
	for _, r in neu do table.insert(F.davor, r) end
	F.felder = freieFelder({ F.x0 + 0.12, F.y0 + 0.1, F.x1 - 0.12, F.y1 - 0.1 }, F.davor)
	MW.trassen += 1
end
MW.trassen = 0
-- Fehlt nebenan die Fortsetzung, biegt das Rohr dort in die Wand ab
local function abschliessen()
	for i, e in enden do
		local weiterhin = false
		for j, g in enden do
			if i ~= j and (g.o - e.o).Magnitude < 0.9 then weiterhin = true end
		end
		if not weiterhin then
			F = e.f
			rund(e.x, ROHR, 0.46, 0.54, ISOLIERT, METALL)
		end
	end
	table.clear(enden)
end
-- Fugen und Flecken zeigt der Stoff der Wand selbst. Dazu kommt nur, was eine Kante bricht: unten ein dunklerer, abgestoßener Sockel bis Hüfthöhe mit
-- Scheuerleiste und Abschlussprofil, darüber alle paar Studs eine Deckschiene, oben eine Traufleiste. „Mittel“ bekommt nur Sockel und Leiste
-- Was am Boden vor der Wand steht (Schneemann, Schlitten, Schneehaufen, Pfeiler), verdeckt den Sockel nur: Er läuft dahinter durch. Unter Fenstern und Tafeln
-- geht er niedriger weiter. So bleiben keine einzelnen grünen Rechtecke stehen
local SOCKEL_H, HANDLAUF = 3, 3.36
local function steht(r: Rechteck, u: number): boolean return (r[6] or 0) >= 0.3 and (r[2] < u + 0.9 or (r[9] or 0) > 0.21) end
local function sockel(u: number, kante: Color3, leiste: Color3)
	local davor: { Rechteck } = {}
	local xs = { F.x0, F.x1 }
	for _, r in F.davor do
		if r[2] < u + SOCKEL_H and r[4] > u + 0.1 and not steht(r, u) then
			table.insert(davor, r)
			if r[1] > F.x0 and r[1] < F.x1 then table.insert(xs, r[1]) end
			if r[3] > F.x0 and r[3] < F.x1 then table.insert(xs, r[3]) end
		end
	end
	table.sort(xs)
	-- Stücke mit gleicher Höhe zusammenfassen
	local l: { { number } } = {}
	for i = 1, #xs - 1 do
		local a, b, h = xs[i], xs[i + 1], SOCKEL_H
		if b - a < 0.01 then continue end
		for _, r in davor do
			if r[1] < b - 0.005 and r[3] > a + 0.005 then h = math.min(h, r[2] - u - 0.14) end
		end
		local v = l[#l]
		if v and math.abs(v[3] - h) < 0.05 then v[2] = b else table.insert(l, { a, b, h }) end
	end
	-- kein Stück unter 2 Studs: Es nimmt die Höhe des niedrigeren Nachbarn an, und wo keiner ist, fällt es weg
	local i = 1
	while i <= #l do
		local s = l[i]
		if s[2] - s[1] >= 2 or s[3] < 1 then
			i += 1
			continue
		end
		local v, n = l[i - 1], l[i + 1]
		local w = if v and v[3] >= 1 and v[3] <= s[3] then v elseif n and n[3] >= 1 and n[3] <= s[3] then n else nil
		if w then
			w[1], w[2] = math.min(w[1], s[1]), math.max(w[2], s[2])
			table.remove(l, i)
		else
			s[3] = 0
			i += 1
		end
	end
	local hoch: { { number } } = {}
	F.sockel = hoch
	for _, s in l do
		local a, b, h = s[1], s[2], s[3]
		if h < 1 then continue end
		if h >= SOCKEL_H - 0.05 then table.insert(hoch, { a, b }) end
		auf = STOFFE.sockel
		k((a + b) / 2, u + h / 2 + 0.02, b - a - 0.04, h - 0.04, 0.05, F.farbe:Lerp(SOCKEL, 0.8), METALL) -- ein Haar kleiner als Leiste und Profil: Sonst lägen die Enden in einer Ebene
		auf = nil
		k((a + b) / 2, u + 0.26, b - a - 0.06, 0.52, 0.11, leiste, METALL)
		if stufe >= 3 then k((a + b) / 2, u + h + 0.05, b - a - 0.02, 0.13, 0.145, kante, METALL) end -- keine Dicke, die auch ein Ding hat: Gleich dick flackerte es
	end
end
local function tafeln()
	local u = unten()
	local kante = dunkler(F.farbe, 0.5)
	if F.x1 - F.x0 < 3 or F.y1 < 5 then
		linie(true, u + 0.26, 0.52, 0.12, kante, METALL)
		return
	end
	sockel(u, kante, kante)
	if stufe < 3 then return end
	auf = STOFFE.schiene
	spalten(7.8, function(x: number) linie(false, x, 0.34, 0.07, dunkler(F.farbe, 0.18), METALL, u + SOCKEL_H + 0.14, F.y1 - 0.42) end)
	linie(true, F.y1 - 0.21, 0.4, 0.13, dunkler(F.farbe, 0.3), METALL)
	auf = nil
end
-- Holzhäuser: Bretter und Fugen zeigt der Stoff, unten sitzt schon ein Betonsockel
local function haus() end
-- hölzerner Handlauf an den langen Mauern: genau über dem Sockel, er hört mit ihm auf. Lücken nur dort, wo eine Tür oder ein Rohr davor sitzt
local function handlauf()
	if F.stoff ~= METALL or F.x1 - F.x0 < 8 or F.y1 < 9 or stufe < 3 then return end
	local alle = F.davor
	local davor: { Rechteck } = {}
	for _, r in alle do
		if not steht(r, F.y0) then table.insert(davor, r) end
	end
	F.davor = davor
	KURZ = 2
	auf = STOFFE.holz
	for _, s in F.sockel or {} do linie(true, HANDLAUF, 0.36, 0.2, c(112, 84, 64), HOLZ, s[1] + 0.05, s[2] - 0.05) end
	auf = nil
	KURZ = 0.5
	F.davor = alle
end
-- Senkrechte Rohre enden nie mitten auf der Wand: unten im Boden, oben an der Leitung
local BUENDEL = rohre({ STAHL, c(112, 70, 54), ISOLIERT }, nil, c(112, 54, 46))
local function steigrohre(x: number, y: number, b: number, h: number)
	local u, o = y - h / 2, y + h / 2
	if u < 2.6 then -- bis zum Boden, oder bis auf den Schnee, der am Fuß der Wand liegt
		local alt = u
		u = F.y0
		for _, r in F.davor do
			if r[1] < x + b / 2 and r[3] > x - b / 2 and r[4] <= alt + 0.05 then u = math.max(u, r[4] - (r[5] or 0)) end
		end
	elseif math.abs(u - TRASSE_O) < 0.35 then
		u = ROHR
	end
	-- nur hohe Wände haben die Leitung: An einer niedrigen steckte das Rohr sonst in der Schneekante des Dachs
	if math.abs(o - TRASSE_U) < 0.35 and F.y1 > TRASSE_O then o = ROHR elseif F.y1 - o < 0.6 then o = F.y1 end
	BUENDEL(x, (u + o) / 2, b, o - u)
end
-- Stahltür mit Trittblech, kleinem Fenster und Lampe darüber (nur aufgesetzt, dahinter ist nichts)
local function stahltuer(x: number, y: number, _b: number, h: number)
	local u = y - h / 2 + 0.02
	local f: Color3 = wahl({ c(104, 116, 112), c(116, 78, 64), c(100, 104, 102) })
	k(x, u + 2.95, 3.1, 5.9, 0.17, dunkler(STAHL, 0.45), METALL)
	auf = STOFFE.tuer
	k(x, u + 2.83, 2.66, 5.54, 0.23, f, METALL)
	auf = nil
	k(x, u + 0.5, 2.3, 0.8, 0.26, dunkler(f, 0.35), METALL)
	k(x - 0.3, u + 4.2, 0.8, 1, 0.255, c(24, 32, 42), GLATT)
	k(x + 1.02, u + 2.7, 0.12, 0.56, 0.36, STAHL, METALL)
	if stufe >= 3 then
		for _, s in { 1.2, 4.6 } do k(x - 1.3, u + s, 0.18, 0.46, 0.28, dunkler(STAHL, 0.3), METALL) end
		k(x, u + 6.24, 1, 0.12, 0.46, dunkler(STAHL, 0.4), METALL)
		k(x, u + 6.12, 0.76, 0.12, 0.34, c(255, 206, 140), NEON)
	end
end
-- Käfigleuchte: warmes kleines Licht mit Schirm
local function leuchte(x: number, y: number, _b: number, h: number)
	local ly = math.max(y, y - h / 2 + 0.8)
	k(x, ly + 0.34, 0.8, 0.1, 0.5, dunkler(STAHL, 0.4), METALL)
	k(x, ly, 0.34, 0.5, 0.3, c(255, 206, 140), NEON, nil, 0.06)
	k(x, ly, 0.5, 0.06, 0.42, DUNKEL, METALL)
	k(x, ly - 0.3, 0.5, 0.06, 0.42, DUNKEL, METALL)
end
local LEUCHTE: Ding = { n = "leuchte", f = leuchte, b = 1.1, h = 1.6, B = 1.4, H = 2, oft = 0.7 }
type Aussehen = { leitung: (() -> ())?, zuletzt: (() -> ())?, welt: Welt, haus: Welt }
MW.BILD = {
	polar = {
		leitung = trasse, zuletzt = handlauf,
		welt = { linien = tafeln, dinge = { LUEFTER, KASTEN, LEUCHTE,
			{ n = "stahltuer", f = stahltuer, b = 3.5, h = 6.5, B = 3.5, H = 6.5, boden = true, oft = 1.8 },
			{ n = "rohre", f = steigrohre, b = 1.9, h = 4.6, B = 3, H = GANZ, oft = 0.9 } } },
		haus = { linien = haus, dinge = { LEUCHTE,
			{ n = "brennholz", f = brennholz, b = 2.8, h = 2.6, B = 4.4, H = 2.6, boden = true, oft = 0.8 } } },
	},
} :: { [string]: Aussehen }
local aussehen: Aussehen? = nil -- gilt gerade
MW.WELT = WELT
MW.HAUS = HAUS
local function stil(welt: string, stoff: Enum.Material): Welt
	local a = aussehen
	if a then return if stoff == Enum.Material.WoodPlanks or stoff == HOLZ then a.haus else a.welt end
	local h = HAUS[welt]
	if h and (stoff == Enum.Material.WoodPlanks or stoff == HOLZ or stoff == Enum.Material.Plaster) then return h end
	if welt == "lava" and stoff == METALL then return { linien = blech(3.6, 3.9), dinge = WELT.lava.dinge } end
	return WELT[welt] or WELT.hall
end

-- ---------- Wandflächen suchen ----------
-- Netz über der Karte: Wer steht in der Nähe einer Wand?
local KACHEL = 10
type Nachbar = { t: BasePart, fest: boolean, da: boolean, rand: number }
local netz: { [number]: { Nachbar } } = {}
local function kacheln(x0: number, x1: number, z0: number, z1: number, tu: (nr: number) -> ())
	for ix = math.floor(x0 / KACHEL), math.floor(x1 / KACHEL) do
		for iz = math.floor(z0 / KACHEL), math.floor(z1 / KACHEL) do tu(ix * 4096 + iz) end
	end
end
-- halbe Ausdehnung eines gedrehten Teils entlang der Achsen des Rahmens, in dem o liegt
local function halb(o: CFrame, g: Vector3): (number, number, number)
	local r, u, l = o.RightVector, o.UpVector, o.LookVector
	return (math.abs(r.X) * g.X + math.abs(u.X) * g.Y + math.abs(l.X) * g.Z) / 2,
		(math.abs(r.Y) * g.X + math.abs(u.Y) * g.Y + math.abs(l.Y) * g.Z) / 2,
		(math.abs(r.Z) * g.X + math.abs(u.Z) * g.Y + math.abs(l.Z) * g.Z) / 2
end
local FENSTER: { [string]: boolean } = { Fenster = true, Fensterrahmen = true, Panoramafenster = true, Raum = true }
local SCHEIN: { [string]: boolean } = { Lichthof = true, PortalStrahl = true, Luft = true, Sperre = true, Huelle = true }
local function merken(t: BasePart)
	if SCHEIN[t.Name] then return end
	local da = t.Transparency < 1 or (t:GetAttribute("Graffiti") ~= nil and (not Zierwerk.fertig or t:FindFirstChild("Graffiti") ~= nil)) -- auf „Mittel“ bleibt mancher Platz ohne Wandbild: dort kommt Mauerwerk hin
	if not da and not (t.CanCollide and t.Name == "Wand") then return end
	local o, g = t.CFrame, t.Size
	local hx, _, hz = halb(o, g)
	local n: Nachbar = { t = t, fest = t.CanCollide, da = da, rand = if FENSTER[t.Name] then 0.45 else 0.12 }
	kacheln(o.Position.X - hx, o.Position.X + hx, o.Position.Z - hz, o.Position.Z + hz, function(nr: number)
		local l = netz[nr]
		if not l then
			l = {}
			netz[nr] = l
		end
		table.insert(l, n)
	end)
end

local strahler: { Vector3 } = {} -- Orte der Wandstrahler dieser Karte (Kartenbild.luau)
-- Eine Wandfläche ansehen: Was hängt davor, was ist frei? nil = hier ist nichts zu tun
local function ansehen(p: BasePart, cf: CFrame, x0: number, x1: number, y0: number, y1: number, platte: boolean): Flaeche?
	local a, b = (cf * CFrame.new(x0, 0, 0)).Position, (cf * CFrame.new(x1, 0, 1.4)).Position
	local gesehen: { [Nachbar]: boolean } = {}
	local davor: { Rechteck } = {}
	local buendig: { Rechteck } = {} -- sichtbare Flächen genau in dieser Ebene (nur bei Häusern mit Räumen nötig, ihr Körper ist unsichtbar)
	local hohl = p.Transparency >= 1
	local tiefe: number? = if platte then nil else 0
	kacheln(math.min(a.X, b.X) - 1.4, math.max(a.X, b.X) + 1.4, math.min(a.Z, b.Z) - 1.4, math.max(a.Z, b.Z) + 1.4, function(nr: number)
		for _, n in netz[nr] or {} do
			if gesehen[n] or n.t == p then continue end
			gesehen[n] = true
			local o = cf:ToObjectSpace(n.t.CFrame)
			local hx, hy, hz = halb(o, n.t.Size)
			local m = o.Position
			if m.X + hx <= x0 or m.X - hx >= x1 or m.Y + hy <= y0 or m.Y - hy >= y1 then continue end
			local vorn, hinten = m.Z + hz, m.Z - hz
			if vorn > 0.006 and hinten < 1.3 then
				local r = { m.X - hx - n.rand, m.Y - hy - n.rand, m.X + hx + n.rand, m.Y + hy + n.rand, n.rand, vorn }
				r[9] = hinten
				if aussehen and vorn >= 0.3 then -- Eispfeiler stehen schief: genau nachsehen, wo die Leitung auf sie trifft
					local q, d, g = o:PointToObjectSpace(Vector3.new(0, ROHR, 0.3)), o:VectorToObjectSpace(Vector3.new(1, 0, 0)), n.t.Size / 2
					local von: number = -math.huge
					local bis: number = math.huge
					for _, a: { number } in { { q.X, d.X, g.X }, { q.Y, d.Y, g.Y }, { q.Z, d.Z, g.Z } } do
						if math.abs(a[2]) < 1e-4 then
							if math.abs(a[1]) > a[3] then bis = -math.huge end
						else
							local s, t = (-a[3] - a[1]) / a[2], (a[3] - a[1]) / a[2]
							von, bis = math.max(von, math.min(s, t)), math.min(bis, math.max(s, t))
						end
					end
					if (bis :: number) > (von :: number) then r[7], r[8] = von, bis end
				end
				table.insert(davor, r)
			elseif n.fest and platte and vorn > -0.5 and m.X - hx < (x0 + x1) / 2 and m.X + hx > (x0 + x1) / 2 then
				tiefe = math.min(tiefe or 9, -vorn)
			elseif hohl and n.da and math.abs(vorn) < 0.03 then
				table.insert(buendig, { m.X - hx - 0.02, m.Y - hy - 0.02, m.X + hx + 0.02, m.Y + hy + 0.02 })
			end
		end
	end)
	if not tiefe or tiefe > 0.26 then return nil end
	for _, s in strahler do -- Kartenlicht.luau hängt hier einen Strahler auf
		local m = cf:PointToObjectSpace(s)
		if m.Z > -0.2 and m.Z < 1 and m.X > x0 - 1 and m.X < x1 + 1 then table.insert(davor, { m.X - 1, m.Y - 0.5, m.X + 1, m.Y + 0.5, 0.2, 0.5 }) end
	end
	local ganz: Rechteck = { x0 + 0.12, y0 + 0.1, x1 - 0.12, y1 - 0.1 }
	if hohl then -- Zimmerfenster: wo keine Platte bündig in der Wand liegt, ist ein Loch
		for _, l in freieFelder(ganz, buendig) do table.insert(davor, { l[1] - 0.25, l[2] - 0.25, l[3] + 0.25, l[4] + 0.25 }) end
	end
	local felder = freieFelder(ganz, davor)
	local wert, rest = 0, felder
	for _ = 1, 4 do
		local r = rest[1]
		if not r or groesse(r) < 4 then break end
		wert += math.min(groesse(r), 45) * (if r[2] < 8 then 1 else 0.55)
		rest = abziehen(rest, r)
		table.sort(rest, function(s: Rechteck, t: Rechteck) return groesse(s) > groesse(t) end)
	end
	if wert < 9 then return nil end
	local o = p.Position
	local farbe, stoff = Kartenbild.roh(p) -- mit Bild ist die Farbe des Teils heller, als es aussieht
	return { cf = cf, x0 = x0, x1 = x1, y0 = y0, y1 = y1, farbe = farbe, stoff = stoff, luft = MW.WEIT - tiefe, davor = davor, felder = felder, hat = {}, wert = wert,
		saat = 7 + math.floor(math.abs(o.X * 37 + o.Z * 91 + cf.LookVector.X * 17 + cf.LookVector.Z * 29 + x0 * 3)) % 1000003 }
end

local RICHTUNG = { 0, PI, PI / 2, -PI / 2 }
local LANG, LANG_AUSSEN = 15, 22 -- längere Mauern werden in Stücke geteilt, damit sich die Dinge verteilen
local function flaechen(waende: { BasePart }, platten: { BasePart }, weiter: () -> boolean): ({ Flaeche }?, { Flaeche }?)
	local innen: { Flaeche }, aussen: { Flaeche } = {}, {}
	local function seiten(p: BasePart, platte: boolean)
		local mitte = CFrame.new(p.Position.X, 0, p.Position.Z) * p.CFrame.Rotation
		for s, w in RICHTUNG do
			local L, D = if s < 3 then p.Size.X else p.Size.Z, if s < 3 then p.Size.Z else p.Size.X
			if L < 2.6 or (platte and D > 0.5) then continue end
			local cf = mitte * CFrame.Angles(0, w, 0) * CFrame.new(0, 0, D / 2)
			local raus = -cf.LookVector
			if p.Name == "Mauer" and raus.X * p.Position.X + raus.Z * p.Position.Z > 0 then continue end -- außen sieht die Mauer niemand
			local y0, y1 = math.max(0.3, p.Position.Y - p.Size.Y / 2), math.min(17, p.Position.Y + p.Size.Y / 2)
			local rand = p.Name == "Mauer"
			local n = math.max(1, math.floor(L / (if rand then LANG_AUSSEN else LANG) + 0.5))
			for i = 1, n do
				local f = ansehen(p, cf, -L / 2 + (i - 1) * L / n, -L / 2 + i * L / n, y0, y1, platte)
				if f then
					if not rand then f.ecke0, f.ecke1 = i == 1, i == n end -- die Außenmauer geht an der Ecke in die nächste über
					table.insert(if rand then aussen else innen, f)
				end
			end
		end
	end
	for _, p in waende do
		seiten(p, false)
		if not weiter() then return nil, nil end
	end
	for _, p in platten do
		seiten(p, true)
		if not weiter() then return nil, nil end
	end
	for _, l in { innen, aussen } do
		table.sort(l, function(a: Flaeche, b: Flaeche)
			if math.abs(a.wert - b.wert) > 0.01 then return a.wert > b.wert end
			return a.saat < b.saat
		end)
	end
	return innen, aussen
end

-- ---------- Bauen ----------
-- In Runden: Erst bekommen alle Flächen ihre Fugen oder ihren Anstrich, dann hängt an jeder größeren ein Ding, dann an den großen noch mehr –
-- so reicht der Vorrat an Teilen für die ganze Karte
local benutzt: { [string]: number } = {}
local function haengen(f: Flaeche, st: Welt): boolean
	local beste: Ding?, wo: Rechteck?, rang = nil, nil, math.huge
	for i, r in f.felder do
		if i > 6 then break end
		local b, h = r[3] - r[1], r[4] - r[2]
		for _, d in st.dinge do
			if b < d.b or h < d.h or (d.boden and r[2] > 2.4) then continue end
			-- was am seltensten war, kommt dran; große Stellen zuerst, und lieber unten, wo man es sieht
			local w = ((benutzt[d.n] or 0) + z() * 1.6) / (d.oft or 1) + i * 0.35 + (if r[2] > 7 then 0.8 else 0) + (if f.hat[d.n] then 4 else 0)
			if w < rang then beste, wo, rang = d, r, w end
		end
	end
	local d, r = beste, wo
	if not d or not r then return false end
	benutzt[d.n] = (benutzt[d.n] or 0) + 1
	local b, h = math.min(r[3] - r[1], d.B), math.min(r[4] - r[2], d.H)
	local x = r[1] + b / 2 + (r[3] - r[1] - b) * (0.5 + (z() - 0.5) * 0.8)
	local y = if d.boden then r[2] + h / 2 else math.max(r[2] + h / 2, math.min(4.6 + (z() - 0.5) * 2.4, r[4] - h / 2))
	local vor = MW.teile
	grund = y - h / 2
	d.f(x, y, b, h)
	grund = -math.huge
	f.hat[d.n] = true
	MW.kosten[d.n] = math.max(MW.kosten[d.n] or 0, MW.teile - vor)
	MW.dinge += 1
	table.insert(f.davor, { x - b / 2 - 0.3, y - h / 2 - 0.3, x + b / 2 + 0.3, y + h / 2 + 0.3 })
	f.felder = freieFelder({ f.x0 + 0.12, f.y0 + 0.1, f.x1 - 0.12, f.y1 - 0.1 }, f.davor)
	return true
end
local function bemalen(f: Flaeche, welt: string, runde: number)
	F = f
	saat = f.saat * (runde + 1)
	z()
	local st = stil(welt, f.stoff)
	if runde > 0 then
		if f.wert >= 20 or not st.linien then haengen(f, st) end -- kleine Flächen: Fugen genügen
	elseif st.linien then
		local vor = MW.teile
		st.linien()
		f.linien = true
		MW.kosten.linien = math.max(MW.kosten.linien or 0, MW.teile - vor)
		MW.flaechen += 1
	end
end

local function abbauen()
	lauf += 1
	if ordner then ordner:Destroy() end
	ordner = nil
	table.clear(dreher)
	table.clear(lampen)
	table.clear(netz)
	table.clear(benutzt)
	table.clear(MW.kosten)
	aussehen, MW.trassen, MW.leer = nil, 0, 0
	RINN, LUFT = 0.02, 0
	table.clear(enden)
	table.clear(strahler)
	MW.teile, MW.flaechen, MW.dinge, MW.fertig = 0, 0, 0, false
end

local function bauen(kt: Instance, welt: string)
	local meiner = lauf
	-- erst das Zierwerk (es wartet, bis die Karte ganz da ist), damit nicht zwei Baustellen zugleich rechnen
	local ende = os.clock() + MW.GEDULD
	while not Zierwerk.fertig and os.clock() < ende and lauf == meiner do task.wait(0.1) end
	if lauf ~= meiner or not kt.Parent then return end
	local zeit = Leistung.bauzeit(function(): boolean return lauf == meiner and kt.Parent ~= nil end)
	local weiter = zeit.weiter
	local o = Instance.new("Folder")
	o.Name = "Mauerwerk"
	o.Parent = workspace
	ordner = o
	local waende: { BasePart }, platten: { BasePart } = {}, {}
	-- Dünen und Berge hinter der Arena sind riesige Kugeln, deren Kasten bis ins Spielfeld reicht: Es zählt nur, was seine Mitte in der Arena hat
	local bx, bz = ((kt:GetAttribute("Breite") or 0) :: number) / 2 + 4, ((kt:GetAttribute("Tiefe") or 0) :: number) / 2 + 4
	for i, t in kt:GetDescendants() do
		if t:IsA("BasePart") and math.abs(t.Position.X) < bx and math.abs(t.Position.Z) < bz then
			merken(t)
			local g = t.Size
			if g.Y > 2.6 and t.CFrame.UpVector.Y > 0.999 and t:IsA("Part") and t.Shape ~= Enum.PartType.Cylinder and t.Shape ~= Enum.PartType.Ball then
				if t.CanCollide and (t.Name == "Wand" or t.Name == "Mauer") then
					table.insert(waende, t)
				elseif not t.CanCollide and t.Transparency == 0 and math.min(g.X, g.Z) < 0.5 and (t.Name == "Platte" or (t.Name == "Fassade" and math.max(g.X, g.Z) * g.Y > 36)) then
					table.insert(platten, t)
				end
			end
		end
		if i % 150 == 0 and not weiter() then return end
	end
	local zier = workspace:FindFirstChild("Zierwerk") -- Vorhänge, Netze und Simse sind schon da: Auch sie bleiben frei
	for i, t in if zier then zier:GetDescendants() else {} do
		if t:IsA("BasePart") then merken(t) end
		if i % 150 == 0 and not weiter() then return end
	end
	local bild = Kartenbild.fuer(kt:GetAttribute("Bild") :: string?)
	local eigen = bild and bild.mauerwerk
	aussehen = if eigen then MW.BILD[eigen.stil] else nil
	if aussehen then RINN, LUFT = 0.032, 0.04 end
	STOFFE, auf = eigen and eigen.stoffe or {}, nil
	for _, s in bild and bild.strahler or {} do
		if not s.halle then table.insert(strahler, s.ort) end
	end
	local innen, aussen = flaechen(waende, platten, weiter)
	table.clear(netz)
	if not innen or not aussen then return end
	MW.gefunden = #innen + #aussen
	local grenze = (if eigen then eigen.teile else MW.TEILE)[math.clamp(stufe, 1, 3)] * (if bx > 150 then MW.GROSS else 1)
	local a = aussehen
	if a then
		-- Erst bekommt jede Wand ihre Tafeln, die Mauer rundherum zuerst. Früher kam die Leitung vorher und ließ dafür nichts übrig
		for _, l in { aussen, innen } do
			for _, f in l do
				if MW.teile >= grenze * MW.TAFELN[stufe] then break end
				if stufe == 2 and (f.x1 - f.x0) * (f.y1 - f.y0) < 50 then continue end -- „Mittel“: kleine Stücke bleiben glatt, dafür reicht der Vorrat für Türen, Kästen und Rohre
				bemalen(f, welt, 0)
				if not weiter() then return end
			end
		end
		local leitung = a.leitung
		for _, l in if leitung then { aussen, innen } else {} do
			for _, f in l do
				if MW.teile >= grenze * MW.LEITUNG[stufe] then break end
				F, saat = f, f.saat
				z();
				(leitung :: () -> ())()
				if not weiter() then return end
			end
		end
		abschliessen()
	end
	for i, l in { innen, aussen } do
		local bis = if i == 1 then grenze * MW.INNEN else grenze
		if a then bis = MW.teile + (grenze * (if a.zuletzt and stufe >= 3 then 0.97 else 1) - MW.teile) * (if i == 1 then 0.5 else 1) end
		local fugenBis = MW.teile + (bis - MW.teile) * 0.55
		for runde = if a then 1 else 0, if stufe >= 3 then 3 else 1 do
			for _, f in l do
				if MW.teile >= (if runde == 0 then fugenBis else bis) then break end
				if f.wert < ({ 0, 0, 44, 90 })[runde + 1] then break end
				bemalen(f, welt, runde)
				if not weiter() then return end
			end
		end
	end
	local zuletzt = a and a.zuletzt
	for _, f in if zuletzt then aussen else {} do
		if MW.teile >= grenze - 4 then break end
		F = f;
		(zuletzt :: () -> ())()
		if not weiter() then return end
	end
	for _, l in { innen, aussen } do
		for _, f in l do
			if not f.linien and (f.x1 - f.x0) * (f.y1 - f.y0) > 60 then MW.leer += 1 end
		end
	end
	MW.sekunden = zeit.sekunden()
	MW.fertig = true
end

-- Ein einzelnes Ding auf eine gedachte Wand malen (cf: Mitte unten, +Z nach vorn) – für Musterblatt und Prüfung
function MW.muster(d: Ding, cf: CFrame, b: number, h: number, farbe: Color3, stoff: Enum.Material, nr: number)
	if not ordner then
		local o = Instance.new("Folder")
		o.Name = "Mauerwerk"
		o.Parent = workspace
		ordner = o
	end
	local platz = { -b / 2, 0, b / 2, h }
	F = { cf = cf, x0 = -b / 2, x1 = b / 2, y0 = 0, y1 = h, farbe = farbe, stoff = stoff, luft = MW.WEIT, davor = {}, felder = { platz }, hat = {}, wert = 1, saat = nr }
	saat, stufe, grund = nr, Leistung.stufe, 0
	z()
	d.f(0, h / 2, b, h)
	grund = -math.huge
end

-- Nachsehen, ob sich Karte oder Grafikstufe geändert haben
function MW.pruefen()
	local kt, s = workspace:FindFirstChild("Karte"), Leistung.stufe
	if kt == karte and s == stufe then return end
	local welt = kt and kt:GetAttribute("Welt")
	if kt and type(welt) ~= "string" then return end -- die Angabe kommt gleich
	Zierwerk.pruefen() -- sonst gälte sein „fertig“ gleich noch für die alte Karte
	karte, stufe = kt, s
	abbauen()
	if kt and s >= 2 then task.spawn(bauen, kt, welt :: string) end
end

-- Jedes Bild: Die nächsten Ventilatoren drehen sich, Lämpchen blinken
local nah: { Dreher } = {}
local suche, uhr, bildNr = 0, 0, 0
function MW.bild(dt: number)
	uhr += dt
	suche -= dt
	local cam = workspace.CurrentCamera
	if suche <= 0 and cam then
		suche = 0.5
		table.clear(nah)
		local auge = cam.CFrame.Position
		for _, d in dreher do
			if (d.ort - auge).Magnitude < 90 then table.insert(nah, d) end
		end
		table.sort(nah, function(a: Dreher, b: Dreher) return (a.ort - auge).Magnitude < (b.ort - auge).Magnitude end)
		for i = #nah, math.ceil(MW.DREHT[math.clamp(stufe, 1, 3)] * Leistung.je(1, 0.75, 0.5, 0.35)) + 1, -1 do nah[i] = nil end
		for _, a in lampen do
			local hell = (uhr / a.takt) % 2 < 1
			if hell ~= a.hell then
				a.hell = hell
				a.p.Color = if hell then a.an else a.aus
			end
		end
	end
	local blick = if cam then cam.CFrame else CFrame.identity
	bildNr += 1
	for nr, d in nah do
		d.winkel = (d.winkel + d.tempo * dt) % (2 * PI)
		-- hinter der Kamera dreht er sich nur im Kopf weiter; über 45 Studs weg reicht jedes zweite Bild
		local vorn = -blick:PointToObjectSpace(d.ort).Z
		if vorn < -4 or vorn > 45 and (bildNr + nr) % 2 == 0 then continue end
		local m = d.mitte * CFrame.Angles(0, 0, d.winkel)
		for i, p in d.teile do p.CFrame = m * d.lage[i] end
	end
end

function MW.start()
	local zeit = 0
	RunService.Heartbeat:Connect(function(dt: number)
		zeit += dt
		if zeit > 0.25 then
			zeit = 0
			MW.pruefen()
		end
		MW.bild(dt)
	end)
end

return MW
