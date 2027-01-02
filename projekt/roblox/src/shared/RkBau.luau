--!strict
-- Baut das große Raketenfeld (Plan: shared/RkFeld.luau): Boden mit Gräben, Trichtern und Flussbett, den Tunnel, Mauern, Bunker, Dorf, Zelte, Wracks und die
-- Räume der beiden Basen. Was in den Räumen steht, baut RkRaum.luau mit denselben Werkzeugen.
-- Ein Plan, zwei Bauherren: Der Server baut nur, woran man stößt (B.bauen); alles Übrige baut jeder Rechner selbst, je nach Grafik-Stufe (B.zierde,
-- client/RkZier.luau). So kommen über die Leitung und auf schwache Handys nur die festen Teile. Beide laufen denselben Plan durch, darum passt alles zusammen.
-- Gezeichnet wird immer die linke Hälfte. B.seite(1) stellt um auf gespiegelt (x → −x): So sind beide Hälften bis auf die Teamfarben gleich.
-- Regeln: Was mehr als 0,6 Studs vorsteht, ist fest (f = true) – sonst liefe man hindurch. Kleinkram heißt „Feinheit“ (nur auf „Hoch“).
-- Höchstens neun Stoffe: Sand, Holz, Beton, Ziegel, Rost, Metall, Stoff (Säcke, Planen), glatt, Neon. Welches echte Bild darauf kommt, sagt BildFeldstoff.luau.
local RS = game:GetService("ReplicatedStorage")
local Takt = require(RS.Shared.Takt)
local F = require(RS:WaitForChild("Shared"):WaitForChild("RkFeld"))
local Kartenbild = require(RS:WaitForChild("Shared"):WaitForChild("Kartenbild"))
local BildFeldstoff = require(RS:WaitForChild("Shared"):WaitForChild("BildFeldstoff"))

local B = {}
local V, CF, W3 = Vector3.new, CFrame.new, CFrame.Angles
local PI = math.pi
local M = Enum.Material
local c = Color3.fromRGB
local BEIDE = { -1, 1 }

local SAND, HOLZ, BETON, ZIEGEL, ROST, METALL, STOFF, GLATT, NEON = M.Sand, M.WoodPlanks, M.Concrete, M.Brick, M.CorrodedMetal, M.Metal, M.Leather, M.SmoothPlastic, M.Neon
local FELD, SOHLE, SCHLAMM = c(190, 156, 111), c(126, 100, 72), c(92, 74, 56)
local BRETT, BRETT2, SACK, SACK2 = c(132, 98, 64), c(104, 76, 50), c(176, 158, 124), c(156, 138, 108)
local LATTE = c(178, 146, 108) -- helles Holz in den Häusern: Rahmen, Deckenbalken, Decke
local SAND_HELL = c(206, 169, 121)
local GRAU, GRAU2, DUNKEL, SCHWARZ = c(146, 142, 134), c(112, 110, 106), c(62, 64, 68), c(34, 36, 40)
local ROSTIG, STAHL, HELL, GELB, WARM = c(138, 92, 68), c(116, 122, 130), c(196, 200, 204), c(222, 172, 52), c(255, 206, 130)
local PLANE, PLANE2, ZIEGELROT, PUTZ, WASSER = c(118, 116, 82), c(92, 92, 66), c(184, 134, 108), c(196, 180, 150), c(74, 92, 88)
B.F = { SAND = SAND, HOLZ = HOLZ, BETON = BETON, ZIEGEL = ZIEGEL, ROST = ROST, METALL = METALL, STOFF = STOFF, GLATT = GLATT, NEON = NEON, BRETT = BRETT, BRETT2 = BRETT2, SACK = SACK, SACK2 = SACK2,
	GRAU = GRAU, GRAU2 = GRAU2, DUNKEL = DUNKEL, SCHWARZ = SCHWARZ, ROSTIG = ROSTIG, STAHL = STAHL, HELL = HELL, GELB = GELB, WARM = WARM, PLANE = PLANE, PLANE2 = PLANE2, SCHLAMM = SCHLAMM }

local karte: Instance = nil :: any
local zierStufe = 0 -- 0 = Server (nur Festes), sonst baut ein Rechner die Zierde für diese Stufe
local weiter: () -> boolean = function() return true end
local pause: () -> () = function() end -- nach jedem Teil, auch nach denen, die gerade ein anderer baut
local ablage: ((p: BasePart, lang: number) -> Instance)? = nil -- wohin ein Teil der Zierde kommt (client/RkZier.luau sortiert nach Ort)
B.moebel = false -- true: feste Teile heißen „Moebel“ (stehen in einem Raum; weit weg blendet „Niedrig“ sie aus)
local ABBRUCH = "RkBau: abgebrochen"
local ATTRAPPE = Instance.new("Part") -- steht für jedes Teil, das der andere baut
local seite, spiegel = 0, false
local abschnitt = ""
B.zahl = {} :: { [string]: { number } } -- je Abschnitt: feste Teile, Zierde auf Niedrig, Mittel, Hoch
local basis = CF()
B.fest = {} :: { { any } } -- feste Kästen für RkWege (x0, x1, z0, z1, y0, y1, „fest“ = nur für den Schummel-Schutz)

function B.sichtbar(name: string?, lang: number, stoff: Enum.Material, st: number): boolean
	if name == "Rolle" then return st == 2 end -- steht auf „Mittel“ für mehrere kleine Stücke (Säcke, Laufbretter)
	if st >= 3 then return true end
	if name == "Feinheit" or name == "Drahtkreuz" or name == "Sack" then return false end
	if stoff == NEON then return true end
	return if st == 2 then lang >= 1.6 else name ~= "Beiwerk" and lang >= (if name == "Stacheldraht" then 3 else 12)
end
export type Mehr = { f: boolean?, r: CFrame?, n: string?, t: number?, art: string?, frei: boolean?, weg: boolean?, hell: boolean?, v: string? } -- v: Stoff mit echtem Bild (sonst wählt BildFeldstoff.luau)
local BEI: Mehr = { n = "Beiwerk" } -- fehlt auf „Niedrig“ (client/Leistung.luau)
-- eigener Zufall, immer gleich (und auf beiden Seiten derselbe, wenn man ihn dort neu ansetzt)
local saat = 1
local function saeen(n: number) saat = (n * 7919 + 13) % 2147483646 + 1 end
local function zu(): number
	saat = (saat * 48271) % 2147483647
	return saat / 2147483647
end
B.zu, B.saeen = zu, saeen
function B.seite(s: number) seite, spiegel = s, s == 1 end
function B.team(): Color3 return F.TEAM[seite + 1] end
function B.ort(cf: CFrame) basis = cf end
local function ton(f: Color3, w: number?): Color3 -- leicht heller oder dunkler
	local d = (zu() - 0.5) * (w or 0.16)
	return f:Lerp(if d > 0 then Color3.new(1, 1, 1) else Color3.new(0, 0, 0), math.abs(d))
end
B.ton = ton
local function spiegeln(cf: CFrame): CFrame
	local p, r, u, b = cf.Position, cf.RightVector, cf.UpVector, -cf.LookVector
	return CFrame.fromMatrix(V(-p.X, p.Y, p.Z), V(r.X, -r.Y, -r.Z), V(-u.X, u.Y, u.Z), V(-b.X, b.Y, b.Z))
end
-- Ein Teil: Maße, Mitte (von B.ort aus), Farbe, Stoff
local function k(b: number, h: number, t: number, x: number, y: number, z: number, farbe: Color3, stoff: Enum.Material, mehr: Mehr?): BasePart
	local o: Mehr = mehr or {}
	local lang = math.max(b, h, t)
	local n = B.zahl[abschnitt] or { 0, 0, 0, 0 }
	B.zahl[abschnitt] = n
	Takt.punkt() -- (auch vor den Attrappen: Im Raketenfeld sind es Zehntausende)
	pause()
	if o.f then n[1] += 1 else
		for st = 1, 3 do if B.sichtbar(o.n, lang, stoff, st) then n[st + 1] += 1 end end
	end
	if zierStufe == 0 then
		if not o.f then return ATTRAPPE end
	elseif o.f or not B.sichtbar(o.n, lang, stoff, zierStufe) then
		return ATTRAPPE
	end
	local cf = basis * CF(x, y, z)
	if o.r then cf *= o.r end
	if spiegel then cf = spiegeln(cf) end
	local p: BasePart
	Takt.punkt()
	if o.art == "keil" then
		p = Instance.new("WedgePart")
	else
		local q = Instance.new("Part")
		if o.art == "rohr" then q.Shape = Enum.PartType.Cylinder elseif o.art == "kugel" then q.Shape = Enum.PartType.Ball end
		q.TopSurface, q.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p = q
	end
	local g = V(b, h, t)
	p.Name = o.n or (if B.moebel and o.f then "Moebel" else "Feld")
	p.Anchored = true
	p.Size = g
	p.CFrame = cf
	p.Color = farbe
	p.Material = stoff
	if o.t then p.Transparency = o.t end
	local bild = o.v or BildFeldstoff.fuer(stoff, farbe, b, h, t)
	if bild then Kartenbild.auftragen(p, bild) end
	if not o.f then
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	else
		-- Schatten werfen nur große Stücke im Freien (Wände, Dächer, Wracks): Auf „Hoch“ zählt jeder einzelne. Möbel stehen ohnehin unter einem Dach
		p.CastShadow = lang > 6 and b * h * t > 60 and cf.Position.Y > 1 and stoff ~= NEON and not o.hell and not B.moebel -- (hell: die Sonne scheint hindurch)
		if o.art ~= "keil" and not o.frei then
			-- gerade stehende Körper kennt auch der Schummel-Schutz (Walzen etwas schmaler)
			local a, u, l = cf.RightVector, cf.UpVector, cf.LookVector
			local function gerade(v: Vector3): boolean return math.max(math.abs(v.X), math.abs(v.Y), math.abs(v.Z)) > 0.995 end
			if gerade(a) and gerade(u) then
				local e = g / 2
				if o.art == "rohr" then e = V(e.X, e.Y * 0.75, e.Z * 0.75) elseif o.art == "kugel" then e *= 0.6 end
				local ex = math.abs(a.X) * e.X + math.abs(u.X) * e.Y + math.abs(l.X) * e.Z
				local ey = math.abs(a.Y) * e.X + math.abs(u.Y) * e.Y + math.abs(l.Y) * e.Z
				local ez = math.abs(a.Z) * e.X + math.abs(u.Z) * e.Y + math.abs(l.Z) * e.Z
				local q = cf.Position
				table.insert(B.fest, { q.X - ex, q.X + ex, q.Z - ez, q.Z + ez, q.Y - ey, q.Y + ey, if o.weg or (ex < 0.6 and ez < 0.6 and ey > 1.5) then nil else "fest" }) -- (dünne, hohe Pfosten kennt auch das Wegenetz: Bots blieben daran hängen)
			end
		end
	end
	p.Parent = if ablage then ablage(p, lang) else karte
	if not weiter() then error(ABBRUCH, 0) end -- die Karte ist schon wieder weg
	return p
end
B.k = k
local HOCHKANT, LIEGT = W3(0, 0, PI / 2), W3(0, PI / 2, 0)
local function dazu(m: Mehr?, r: CFrame, art: string): Mehr
	local o: Mehr = if m then table.clone(m) else {}
	o.art = art
	o.r = if o.r then o.r * r else r
	return o
end
-- stehende Walze (d = Durchmesser), liegende längs z, liegende längs x, Kugel, Keil (hinten = +z hoch)
function B.w(d: number, h: number, x: number, y: number, z: number, f: Color3, s: Enum.Material, m: Mehr?): BasePart return k(h, d, d, x, y, z, f, s, dazu(m, HOCHKANT, "rohr")) end
function B.l(d: number, l: number, x: number, y: number, z: number, f: Color3, s: Enum.Material, m: Mehr?): BasePart return k(l, d, d, x, y, z, f, s, dazu(m, LIEGT, "rohr")) end
function B.q(d: number, l: number, x: number, y: number, z: number, f: Color3, s: Enum.Material, m: Mehr?): BasePart return k(l, d, d, x, y, z, f, s, dazu(m, CF(), "rohr")) end
function B.kugel(d: number, x: number, y: number, z: number, f: Color3, s: Enum.Material, m: Mehr?): BasePart return k(d, d, d, x, y, z, f, s, dazu(m, CF(), "kugel")) end
function B.keil(b: number, h: number, t: number, x: number, y: number, z: number, f: Color3, s: Enum.Material, m: Mehr?): BasePart return k(b, h, t, x, y, z, f, s, dazu(m, CF(), "keil")) end
local w, l, q, kugel, keil = B.w, B.l, B.q, B.kugel, B.keil
-- Kasten von … bis (Weltmaße der linken Seite)
local function von(x0: number, x1: number, z0: number, z1: number, y0: number, y1: number, f: Color3, s: Enum.Material, m: Mehr?): BasePart
	return k(x1 - x0, y1 - y0, z1 - z0, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, f, s, m)
end
B.von = von
B.lampen = 0
-- Lampe in einem Raum: schwach und ohne Schatten (in echtem Roblox scheinen Lampen durch Wände)
function B.licht(an: BasePart, farbe: Color3, hell: number, weit: number, flackern: boolean?)
	if an == ATTRAPPE then return end
	local p = Instance.new("PointLight")
	p.Color, p.Brightness, p.Range, p.Shadows = farbe, math.min(hell, 0.6), math.min(weit, 16), false
	p.Parent = an
	if flackern then an:SetAttribute("Flackern", true) end
	B.lampen += 1
end

-- Zierde am Boden hat ihren eigenen Zufall: zu() mitzubenutzen verschöbe alles Feste, das danach kommt
local function wuerfel(n: number): () -> number
	local s = (math.floor(math.abs(n) * 16) * 48271 + 11) % 2147483646 + 1
	for _ = 1, 3 do s = (s * 48271) % 2147483647 end
	return function(): number
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end
local FEIN: Mehr = { n = "Feinheit" }
-- Flache Lagen am Boden liegen in festen Höhen übereinander, sonst flimmerten sie: Flecken 0,019 bis 0,073, Spuren 0,082 bis 0,094, Verbranntes 0,098 bis 0,14
-- Verbrannte Stelle: ein dunkler Kern, darum auf „Hoch“ kleinere, hellere Flecken – so hat sie einen unruhigen Rand statt gerader Kanten. (x, z) von B.ort aus
local function brand(x: number, z: number, r: number, dunkel: number, nr: number)
	local z0 = wuerfel(nr)
	local a0 = z0() * 6
	-- „Mittel“ hat nur Platz für ein Stück (Name „Rolle“, siehe B.sichtbar)
	w(r * 1.5, 0.06, x + math.cos(a0) * r * 0.08, 0.11, z + math.sin(a0) * r * 0.08, SCHWARZ:Lerp(SOHLE, dunkel), SAND, { n = "Rolle" })
	-- der Kern: drei verschieden große Stücke in einer Farbe, die ineinander laufen
	for i = 1, 3 do
		local a, d = a0 + i * 2.1 + z0() * 0.7, r * (0.2 + z0() * 0.16)
		w(r * (0.94 - i * 0.16 + z0() * 0.16), 0.06, x + math.cos(a) * d, 0.104 + i * 0.006, z + math.sin(a) * d, SCHWARZ:Lerp(SOHLE, dunkel):Lerp(FELD, 0.24), SAND, FEIN)
	end
	-- der Rand: kleine Kleckse, nach außen immer heller, bis sie im Sand verschwinden (heller als R 0,6: gleicher Stoff wie der Sand ringsum, BildFeldstoff.luau)
	for i = 1, 5 do
		local a, d = a0 + i * 1.257 + z0() * 0.8, r * (0.48 + z0() * 0.34)
		w(r * (0.98 - d / r * 0.6 + z0() * 0.2), 0.06, x + math.cos(a) * d, 0.066 + i * 0.006, z + math.sin(a) * d, SCHWARZ:Lerp(FELD, 0.7 + d / r * 0.27), SAND, FEIN)
	end
end

-- ---------- Boden ----------
-- Aus der Platte werden Rechtecke geschnitten: überall, wo keine Senke ist. Über dem Tunnel ist sie nur 4 Studs dick
local function boden()
	local RAND = 30
	local X0, X1, Z0, Z1 = -F.B / 2 - RAND, F.B / 2 + RAND, -F.T / 2 - RAND, F.T / 2 + RAND
	local xs, zs = { X0, X1 }, { Z0, Z1 }
	local function dazuX(l: { number }, v: number) if not table.find(l, v) then table.insert(l, v) end end
	for _, s in F.SENKEN do
		for _, v in { s.x0, s.x1 } do dazuX(xs, v) end
		for _, v in { s.z0, s.z1 } do dazuX(zs, v) end
	end
	for _, r in F.TUNNEL do
		for _, v in { r.x0, r.x1 } do dazuX(xs, v) end
		for _, v in { r.z0, r.z1 } do dazuX(zs, v) end
	end
	table.sort(xs)
	table.sort(zs)
	local nx, nz = #xs - 1, #zs - 1
	local art: { number } = table.create(nx * nz, 1) -- 1 dick, 2 über dem Tunnel, 0 Senke oder schon gebaut
	for iz = 1, nz do
		for ix = 1, nx do
			local x, z = (xs[ix] + xs[ix + 1]) / 2, (zs[iz] + zs[iz + 1]) / 2
			local a = 1
			for _, r in F.TUNNEL do if x > r.x0 and x < r.x1 and z > r.z0 and z < r.z1 then a = 2 end end
			for _, s in F.SENKEN do if x > s.x0 and x < s.x1 and z > s.z0 and z < s.z1 then a = 0 end end
			art[(iz - 1) * nx + ix] = a
		end
	end
	local function gleich(ix0: number, ix1: number, iz: number, a: number): boolean
		for ix = ix0, ix1 do if art[(iz - 1) * nx + ix] ~= a then return false end end
		return true
	end
	-- immer das größte Rechteck zuerst: gibt wenige, große Platten
	while true do
		local best, bx0, bx1, bz0, bz1 = 0, 0, 0, 0, 0
		for iz = 1, nz do
			for ix = 1, nx do
				local a = art[(iz - 1) * nx + ix]
				if a == 0 then continue end
				local rechts = nx
				for jz = iz, nz do
					if not gleich(ix, ix, jz, a) then break end
					local e = ix
					while e < rechts and art[(jz - 1) * nx + e + 1] == a do e += 1 end
					rechts = e
					local f = (xs[rechts + 1] - xs[ix]) * (zs[jz + 1] - zs[iz])
					if f > best then best, bx0, bx1, bz0, bz1 = f, ix, rechts, iz, jz end
				end
			end
		end
		if best == 0 then break end
		local a = art[(bz0 - 1) * nx + bx0]
		von(xs[bx0], xs[bx1 + 1], zs[bz0], zs[bz1 + 1], if a == 2 then F.DECKE else F.GRUND, 0, FELD, SAND, { f = true, frei = true, n = "Boden" })
		for iz = bz0, bz1 do for ix = bx0, bx1 do art[(iz - 1) * nx + ix] = 0 end end
	end
end
local FARBE_SENKE: { [string]: Color3 } = { graben = SOHLE, rampe = SOHLE:Lerp(FELD, 0.4), nische = SOHLE:Lerp(BRETT, 0.5), schacht = GRAU2:Lerp(SOHLE, 0.5), trichter = SOHLE:Lerp(FELD, 0.2), teich = SCHLAMM, fluss = c(150, 124, 92) }
local function senken()
	for _, s in F.SENKEN do
		local f = FARBE_SENKE[s.art] or SOHLE
		local mx, mz, b, t = (s.x0 + s.x1) / 2, (s.z0 + s.z1) / 2, s.x1 - s.x0, s.z1 - s.z0
		local fest: Mehr = { f = true, frei = true, n = "Boden" }
		local y1 = s.y1
		if y1 then
			local u, h = math.min(s.y, y1), math.abs(y1 - s.y)
			local auf = y1 > s.y
			local r = if s.quer then W3(0, if auf then PI / 2 else -PI / 2, 0) else W3(0, if auf then 0 else PI, 0)
			keil(if s.quer then t else b, h, if s.quer then b else t, mx, u + h / 2, mz, f, SAND, { f = true, frei = true, n = "Boden", r = r })
			-- Trittleisten quer über die Rampe
			local lang = if s.quer then b else t
			local n = math.floor(lang / 2.2)
			for i = 1, n do
				local a = (i - 0.5) / n
				local y = s.y + (y1 - s.y) * a + 0.06
				local neig = math.atan2(y1 - s.y, lang)
				if s.quer then k(0.5, 0.12, t - 0.6, s.x0 + b * a, y, mz, ton(BRETT2), HOLZ, { r = W3(0, 0, neig), n = "Beiwerk" }) else k(b - 0.6, 0.12, 0.5, mx, y, s.z0 + t * a, ton(BRETT2), HOLZ, { r = W3(-neig, 0, 0), n = "Beiwerk" }) end
			end
			continue
		end
		local bx, bz = s.bx or 0, s.bz or 0
		k(b - 2 * bx, 2, t - 2 * bz, mx, s.y - 1, mz, if s.art == "nische" then BRETT else f, if s.art == "nische" then HOLZ else SAND, fest)
		if bx > 0 then
			for _, e in BEIDE do keil(t, -s.y, bx, mx + e * (b / 2 - bx / 2), s.y / 2, mz, f:Lerp(FELD, 0.25), SAND, { f = true, frei = true, n = "Boden", r = W3(0, e * PI / 2, 0) }) end
		end
		if bz > 0 then
			for _, e in BEIDE do keil(b, -s.y, bz, mx, s.y / 2, mz + e * (t / 2 - bz / 2), f:Lerp(FELD, 0.25), SAND, { f = true, frei = true, n = "Boden", r = if e > 0 then CF() else W3(0, PI, 0) }) end
		end
	end
end

-- ---------- Gräben: Bretterwände, Pfosten, Sandsäcke, Laufbretter ----------
-- Ein Sandsack (nur „Hoch“): ein liegendes Kissen, in der Mitte prall, an den Enden vom Nachbarn eingedrückt. naht: Rand ringsum. (x, y, z) = Mitte
local function sack(x: number, y: number, z: number, laengs: boolean, lang: number, hoch: number, breit: number, f: Color3, nr: number, naht: boolean, knick: boolean?)
	local z0 = wuerfel(nr)
	local r = W3((z0() - 0.5) * 0.12, (if laengs then PI / 2 else 0) + (z0() - 0.5) * 0.2 * math.min(1, 2.6 / lang), (z0() - 0.5) * 0.16 * math.min(1, 2.6 / lang)) -- jeder liegt ein wenig anders
	local function kissen(b: number, h: number, t: number, farbe: Color3, dx: number, kipp: number)
		local cf = CF(x, y, z) * r * CF(dx, 0, 0) * W3(0, 0, kipp)
		local p = k(b, h, t, cf.X, cf.Y, cf.Z, farbe, STOFF, { n = "Sack", r = cf.Rotation })
		if p == ATTRAPPE then return end
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	end
	if knick then -- in der Mitte eingesunken: zwei Hälften, leicht gegeneinander geneigt
		for _, e in BEIDE do kissen(lang * 0.62 + 0.7, hoch * 0.9, breit * 0.94, f, e * (lang * 0.19 + 0.05), e * 0.1) end
	else
		kissen(lang + 0.84 + z0() * 0.08, hoch, breit, f, 0, 0)
	end
	if naht then kissen(lang + 0.94, hoch * 0.12, breit * 1.06, f:Lerp(SCHWARZ, 0.34), 0, 0) end
end
-- Reihe aus Sandsäcken, versetzt gestapelt. laengs: entlang z. fest: Deckung zum Dahinterstellen
local function saecke(x: number, z: number, lang: number, laengs: boolean, reihen: number, fest: boolean, y: number?)
	local n = math.max(1, math.floor(lang / 2.6 + 0.5))
	local s = lang / n
	local ns = math.max(1, math.floor(lang / 3.3 + 0.5)) -- so viele Säcke sieht man
	local ls = lang / ns
	for r = 0, reihen - 1 do
		for _ = 0, n - 1 - (if r % 2 == 1 and n > 1 then 1 else 0) do local _, _ = zu(), zu() end -- (der feste Zufall der Karte bleibt, wie er war)
		local h = (y or 0) + 0.42 + r * 0.74
		local versetzt = r % 2 == 1 and ns > 1
		for i = 0, ns - 1 - (if versetzt then 1 else 0) do
			local m = -lang / 2 + (i + 0.5 + (if versetzt then 0.5 else 0)) * ls
			local nr = math.floor(math.abs(x * 13 + z * 7 + m * 11) + r * 37 + 3)
			local f = (if (i + r) % 3 == 0 then SACK2 else SACK):Lerp(SOHLE, (nr % 5) * 0.05)
			sack(if laengs then x else x + m, h, if laengs then z + m else z, laengs, ls, if fest then 1.14 else 0.98, if fest then 1.22 else 1.02, f, nr, false)
		end
		-- fest ist je Reihe eine einzige Walze (für Treffer dasselbe wie viele kurze); die einzelnen Säcke darauf sieht man nur auf „Hoch“
		local dick = if fest then 0.94 else 0.98
		local lg = if fest and r % 2 == 1 and n > 1 then lang - s else lang
		local o: Mehr = if fest then { f = true, frei = true } else { n = "Rolle" }
		if laengs then l(dick, lg, x, h, z, if fest then SACK2:Lerp(SOHLE, 0.25) else SACK2, STOFF, o) else q(dick, lg, x, h, z, if fest then SACK2:Lerp(SOHLE, 0.25) else SACK2, STOFF, o) end
	end
end
B.saecke = saecke
local function grabenwaende()
	local nr = 0
	for _, a in F.KANTEN do
		if a.art == "trichter" or a.art == "teich" then continue end
		nr += 1
		B.seite(if (if a.quer then a.wo else (a.a + a.b) / 2) > 0 then 1 else 0)
		saeen(if a.quer then math.floor(math.abs(a.wo) * 8 + a.a * 3) else math.floor(math.abs(a.a + a.b) * 4 + a.wo * 5))
		local s = seite == 1
		local wo, p0, p1 = a.wo, a.a, a.b
		local innen = -a.aussen
		if s then -- zurück in die linke Hälfte
			if a.quer then wo, innen = -wo, -innen else p0, p1 = -a.b, -a.a end
		end
		local y0, y1 = a.y0, a.y1
		if s and not a.quer then y0, y1 = y1, y0 end
		local lang = p1 - p0
		local mitte = (p0 + p1) / 2
		local function setze(h: number, y: number, tief: number, dick: number, laenge: number, m: number, f: Color3, stoff: Enum.Material, mehr: Mehr?)
			if a.quer then k(dick, h, laenge, wo + innen * tief, y, m, f, stoff, mehr) else k(laenge, h, dick, m, y, wo + innen * tief, f, stoff, mehr) end
		end
		if a.art == "fluss" then
			-- Uferkante: Bruchsteine
			for i = 1, math.max(1, math.floor(lang / 5)) do
				local m = p0 + lang * (i - 0.5) / math.max(1, math.floor(lang / 5))
				setze(1.4 + zu() * 1.6, -3.4 + zu() * 1.5, 0.1, 0.8, 3 + zu() * 2, m, ton(GRAU2, 0.3), BETON, { r = W3(0, 0, (zu() - 0.5) * 0.3) })
			end
			continue
		end
		local beton = a.art == "schacht"
		if math.abs(y0 - y1) < 0.1 then
			local tief = a.oben - y0
			-- Bretterwand (zwei Farben), oben schaut sie eine Handbreit heraus
			local stueck = math.max(1, math.floor(lang / 7.5 + 0.5))
			for i = 1, stueck do
				local m = p0 + lang * (i - 0.5) / stueck
				local d = zu() * 0.4
				setze(tief + 0.15 + d, y0 + (tief + 0.15 + d) / 2, 0.14, 0.28, lang / stueck - 0.04, m, ton(if beton then GRAU else (if zu() < 0.3 then BRETT2 else BRETT)), if beton then BETON else HOLZ)
			end
			local pf = math.max(2, math.floor(lang / 5 + 0.5) + 1)
			for i = 1, pf do
				local m = p0 + 0.3 + (lang - 0.6) * (i - 1) / (pf - 1)
				setze(tief + 0.5, y0 + (tief + 0.5) / 2, 0.32, 0.4, 0.42, m, ton(BRETT2), HOLZ, { n = if i % 2 == 0 then "Feinheit" else "Beiwerk" })
			end
			setze(0.3, y0 + tief * 0.62, 0.34, 0.24, lang - 0.4, mitte, ton(BRETT2), HOLZ, { n = "Beiwerk" })
			-- Sandsäcke auf dem Rand, eine Reihe, mit Lücken
			if a.oben == 0 and lang > 4 and a.art ~= "rampe" then
				local ab = p0
				while ab < p1 - 2 do
					local st = math.min(p1 - ab, 7.5)
					if zu() < 0.72 then
						if a.quer then saecke(wo - innen * 0.75, ab + st / 2, st - 0.4, true, 1, false, -0.55) else saecke(ab + st / 2, wo - innen * 0.75, st - 0.4, false, 1, false, -0.55) end
					end
					ab += st
				end
			end
		else
			-- neben einer Rampe: Bretter, die mit ihr tiefer werden
			local n = math.max(1, math.floor(lang / 3 + 0.5))
			for i = 1, n do
				local m = p0 + lang * (i - 0.5) / n
				local y = y0 + (y1 - y0) * ((i - 0.5) / n)
				local tief = a.oben - y + math.abs(y1 - y0) / n / 2
				setze(tief + 0.2, a.oben + 0.1 - tief / 2, 0.14, 0.28, lang / n - 0.04, m, ton(if beton then GRAU else BRETT), if beton then BETON else HOLZ)
			end
		end
	end
	-- Laufbretter auf der Sohle, dazwischen Schlamm; Kisten, Laternen und Hülsen am Rand
	for i, s in F.SENKEN do
		if s.art ~= "graben" then continue end
		local b, t = s.x1 - s.x0, s.z1 - s.z0
		B.seite(if (s.x0 + s.x1) / 2 > 0 then 1 else 0)
		saeen(math.floor(math.abs(s.x0 + s.x1) * 4 + s.z0 * 3))
		local mx, mz = (s.x0 + s.x1) / 2, (s.z0 + s.z1) / 2
		if seite == 1 then mx = -mx end
		local quer = b > t
		local lang = math.max(b, t)
		if quer then k(b - 0.2, 0.05, t - 3, mx, s.y + 0.03, mz, SCHLAMM, SAND) else k(b - 3, 0.05, t - 0.2, mx, s.y + 0.03, mz, SCHLAMM, SAND) end
		local n = math.max(1, math.floor(lang / 6 + 0.5))
		for j = 1, n do
			local m = (j - 0.5) / n * lang - lang / 2
			local d = (zu() - 0.5) * 0.5
			for _, e in BEIDE do
				if quer then k(lang / n - 0.3, 0.14, 0.7, mx + m, s.y + 0.16, mz + d + e * 0.65, ton(BRETT), HOLZ, { n = "Feinheit" }) else k(0.7, 0.14, lang / n - 0.3, mx + d + e * 0.65, s.y + 0.16, mz + m, ton(BRETT), HOLZ, { n = "Feinheit" }) end
			end
			if quer then k(lang / n - 0.3, 0.14, 1.9, mx + m, s.y + 0.16, mz + d, BRETT, HOLZ, { n = "Rolle" }) else k(1.9, 0.14, lang / n - 0.3, mx + d, s.y + 0.16, mz + m, BRETT, HOLZ, { n = "Rolle" }) end
			for _, e in BEIDE do
				if quer then k(0.4, 0.1, 2.4, mx + m + e * lang / n * 0.3, s.y + 0.08, mz + d, BRETT2, HOLZ, { n = "Feinheit" }) else k(2.4, 0.1, 0.4, mx + d, s.y + 0.08, mz + m + e * lang / n * 0.3, BRETT2, HOLZ, { n = "Feinheit" }) end
			end
		end
	end
end

-- ---------- Trichter, Fluss ----------
local function trichter()
	for _, s in F.SENKEN do
		if s.art ~= "trichter" and s.art ~= "teich" then continue end
		B.seite(if (s.x0 + s.x1) / 2 > 0 then 1 else 0)
		saeen(math.floor(math.abs(s.x0 + s.x1) * 4 + s.z0 * 3))
		local mx, mz, r = (s.x0 + s.x1) / 2, (s.z0 + s.z1) / 2, (s.x1 - s.x0) / 2
		if seite == 1 then mx = -mx end
		-- verbrannter Kranz: flache, schräg liegende Schollen rund um den Rand brechen die geraden Kanten
		for i = 1, 14 do
			local a = i / 14 * 2 * PI + zu() * 0.2
			local d = r * (0.98 + 0.16 * math.abs(math.sin(2 * a))) + zu() * 1.2
			local g = 2 + zu() * 2.6
			-- Schollen: feuchte dunkle Erde im Wechsel mit trockener
			local breit, schief, dreh = g * (1 + zu() * 0.4), zu(), zu()
			local _ = zu()
			local f = ton(SOHLE:Lerp(FELD, (if i % 2 == 0 then 0.5 else 0.25) + zu() * 0.35), 0.05)
			local wo: Mehr = { n = if i % 3 == 0 then "Feinheit" else "Beiwerk" }
			-- nach außen geneigt: Innen am Rand steht die Scholle ein wenig hoch, außen verschwindet sie im Sand. Rund und eckig im Wechsel, keine gleicht der anderen
			local neig = CFrame.fromAxisAngle(V(-math.sin(a), 0, math.cos(a)), -0.09 - schief * 0.06)
			if i % 4 == 1 then
				wo.r = neig
				w(breit * 1.2, 0.5, mx + math.cos(a) * d, -0.18, mz + math.sin(a) * d, f, SAND, wo)
			else
				wo.r = neig * W3(0, dreh * 6.28, 0)
				k(breit, 0.5, breit * (0.55 + schief * 0.5), mx + math.cos(a) * d, -0.18, mz + math.sin(a) * d, f, SAND, wo)
			end
		end
		w(r * 1.0, 0.1, mx, s.y + 0.04, mz, SCHWARZ:Lerp(SOHLE, 0.5), SAND)
		if s.art == "trichter" then -- vom Einschlag weggeschleuderte Erde: dunkle Strahlen nach außen
			local z0 = wuerfel(s.x1 * 3 + s.z1)
			for i = 1, 4 do
				local a, lang = i * 1.571 + z0() * 0.6, r * (0.5 + z0() * 0.6)
				local d = r * (1.12 + 0.2 * math.abs(math.sin(2 * a))) + 1.4 + lang / 2
				-- ein flach liegender Keil: am Trichter breit, nach außen spitz
				local r0 = CFrame.fromMatrix(Vector3.zero, V(0, 1, 0), V(math.sin(a), 0, -math.cos(a)), V(-math.cos(a), 0, -math.sin(a)))
				keil(0.05, 1.4 + z0() * 1.4, lang * 1.3, mx + math.cos(a) * d, 0.073 + i * 0.006, mz + math.sin(a) * d, SOHLE:Lerp(FELD, 0.15 + z0() * 0.3), SAND, { n = "Feinheit", r = r0 })
			end
		end
		for i = 1, 5 do
			local a, d = zu() * 6.28, r * (0.4 + zu() * 0.4)
			k(1.2 + zu(), 0.5, 0.9 + zu(), mx + math.cos(a) * d, s.y * (1 - d / r) - 0.15, mz + math.sin(a) * d, ton(GRAU2, 0.3), BETON, { r = W3(zu() * 0.3, zu() * 3, zu() * 0.3), n = if i > 3 then "Feinheit" else nil })
		end
		if s.art == "teich" then
			w((r + 2 * -s.y * 0.62 - 1.5) * 1.05, 0.1, mx, s.y * 0.62, mz, WASSER, GLATT, { t = 0.35 }).Reflectance = 0.2
			q(0.7, 5, mx - r * 0.35, s.y * 0.6, mz + 1, ROSTIG, ROST, { f = true, r = W3(0, 0.6, 0.35) })
		end
	end
end
local function fluss()
	local R = F.FLUSS
	B.seite(0)
	B.ort(CF())
	saeen(77)
	-- ausgetrocknetes Bett: Rinne, Risse, Steine
	k(6, 0.08, R.z1 - R.z0 - 6, 0, R.y + 0.05, (R.z0 + R.z1) / 2, SCHLAMM, SAND)
	for s = 0, 1 do
		B.seite(s)
		saeen(77)
		for i = 1, 16 do
			local z = R.z0 + 4 + (i - 0.5) * (R.z1 - R.z0 - 8) / 16
			if z > R.bz0 - 3 and z < R.bz1 + 3 then continue end
			local g = 1 + zu() * 1.8
			k(g * 1.3, 0.55, g, -4 - zu() * 8, R.y + 0.2, z, ton(GRAU, 0.3), BETON, { r = W3(0, zu() * 3, 0) })
		end
		-- Brückenkopf: gemauerter Block, Geländerstümpfe, verbogene Träger, eine Fahrbahnplatte liegt schräg im Bett
		local mz, t = (R.bz0 + R.bz1) / 2, R.bz1 - R.bz0
		k(0.5, -R.y, t, -R.kopf - 0.1 + 0.3, R.y / 2, mz, ZIEGELROT, ZIEGEL)
		k(13, 0.3, t, -18.6, 0.12, mz, GRAU2, BETON)
		for _, e in BEIDE do
			k(9, 1.1, 0.8, -18.5, 0.55, mz + e * (t / 2 - 0.4), GRAU, BETON, { f = true, weg = true })
			for i = 0, 2 do k(0.8, 2.6 - i * 0.5, 0.9, -22.5 + i * 3.6, 1.3 - i * 0.25, mz + e * (t / 2 - 0.4), GRAU, BETON, { f = true }) end
			q(0.5, 7, -10.5, -0.5, mz + e * 3.4, ROSTIG, ROST, { r = W3(0, 0, -0.24) })
		end
		k(7, 0.9, 8, -6.2, R.y + 0.9, mz + 1, GRAU2, BETON, { f = true, r = W3(0.05, 0.2, -0.22), weg = true })
		table.insert(B.fest, { if s == 0 then -9.6 else 2.8, if s == 0 then -2.8 else 9.6, mz - 3.2, mz + 5.2, R.y, R.y + 1.6 })
	end
	B.seite(0)
end

-- ---------- Tunnel ----------
local function tunnel()
	local U, O = F.UNTEN, F.DECKE
	B.seite(0)
	for _, r in F.TUNNEL do von(r.x0, r.x1, r.z0, r.z1, U - 2, U, GRAU2:Lerp(SOHLE, 0.4), BETON, { f = true, frei = true, n = "Boden" }) end
	for s = 0, 1 do
		B.seite(s)
		saeen(99)
		-- Wände: Betonfertigteile mit Rippen; unten ein Schmutzstreifen, oben Kabel und Rohr
		local offen = { { -102, -94.5, 1 } } -- Öffnung zum Graben in der Nordwand
		for _, e in BEIDE do
			local z = if e < 0 then 66 else 75
			for i = 0, 19 do
				local x0 = -198 + i * 9
				local x1 = x0 + 9
				if e < 0 and x1 > offen[1][1] and x0 < offen[1][2] then
					if x0 < offen[1][1] then x1 = offen[1][1] elseif x1 > offen[1][2] then x0 = offen[1][2] else continue end
				end
				k(x1 - x0 - 0.12, O - U, 0.4, (x0 + x1) / 2, (O + U) / 2, z - e * 0.2, ton(GRAU, 0.12), BETON)
				if x1 - x0 > 5 then k(0.5, O - U, 0.55, x0 + 0.1, (O + U) / 2, z - e * 0.28, GRAU2, BETON) end
			end
			if e > 0 then
				q(0.5, 178, -107.5, O - 1.1, z - 0.55, ROSTIG, ROST)
				q(0.2, 178, -107.5, O - 1.7, z - 0.5, SCHWARZ, GLATT)
			end
			k(178, 0.5, 0.06, -107.5, U + 0.3, z - e * 0.43, SCHLAMM, SAND)
		end
		for i = 0, 9 do k(0.9, 0.5, 9, -196 + i * 19.6, O - 0.25, 70.5, ROSTIG, ROST) end -- Stahlträger unter der Decke
		-- Gleis mit Bohlen in der Mitte (früher fuhr hier die Munition)
		for _, e in BEIDE do k(178, 0.16, 0.22, -107.5, U + 0.16, 70.5 + e * 1.2, STAHL, METALL) end
		for i = 0, 29 do k(0.6, 0.1, 3.8, -195 + i * 6, U + 0.05, 70.5, BRETT2, HOLZ, { n = if i % 2 == 0 then "Feinheit" else nil }) end
		-- Lampen: alle 36 Studs ein Korblicht, dazwischen dunkle Fassungen
		for i = 0, 4 do
			local x = -180 + i * 36
			k(2.2, 0.3, 0.7, x, O - 0.2, 70.5, DUNKEL, METALL)
			local g = k(1.8, 0.16, 0.45, x, O - 0.42, 70.5, WARM, NEON)
			B.licht(g, WARM, 0.6, 16, i == 2)
		end
		-- Lore und Kisten in einer Reihe an der Wand (Durchgang bleibt breit)
		k(4.4, 1.6, 1.5, -62, U + 1.5, 73.7, ROSTIG, ROST, { f = true, weg = true })
		k(4, 0.4, 1.3, -62, U + 0.5, 73.7, DUNKEL, METALL, { f = true })
		for _, e in BEIDE do for _, g in BEIDE do l(0.8, 0.2, -62 + e * 1.4, U + 0.45, 73.7 + g * 0.72, SCHWARZ, METALL) end end
		k(2, 1.5, 1.6, -121, U + 0.75, 67.3, BRETT, HOLZ, { f = true, weg = true })
		k(1.5, 1.2, 1.4, -121.1, U + 2.1, 67.2, BRETT2, HOLZ, { f = true })
		-- Mündungen: Betonrahmen mit Warnfarbe
		for _, e in BEIDE do k(1.2, O - U + 1.4, 1, -198.4, (O + U) / 2 + 0.7, 70.5 + e * 4.1, GRAU, BETON) end
		k(1.4, 1.6, 9.4, -198.4, O + 0.7, 70.5, GRAU, BETON, { f = true })
		k(0.1, 0.5, 8.6, -199.2, O + 0.6, 70.5, B.team(), NEON)
		k(8, 1.6, 1.2, -98.25, O + 0.6, 65.7, GRAU, BETON, { f = true })
		-- Stirnwände oben (man fällt nicht aus Versehen hinein): Sandsäcke auf der Kante
		saecke(-196.6, 70.5, 9, true, 1, true)
	end
	-- Mittelkammer: Wände, zwei Stützen, Kartentisch, Betten aus Kisten
	B.seite(0)
	for _, e in BEIDE do
		local z = if e < 0 then 58.5 else 82.5
		for s = 0, 1 do
			B.seite(s)
			k(13.5, O - U, 0.4, -11.25, (O + U) / 2, z - e * 0.2, GRAU, BETON)
			k(0.4, O - U, 7.5, -17.8, (O + U) / 2, z - e * 3.75, GRAU, BETON)
			k(1.2, O - U + 1.2, 1, -4.9, (O + U) / 2 + 0.6, z + e * 0.2, GRAU, BETON)
		end
		B.seite(0)
		k(10.6, 1.6, 1.4, 0, O + 0.7, z + e * 0.4, GRAU, BETON, { f = true })
	end
	for s = 0, 1 do
		B.seite(s)
		saeen(5)
		k(1.8, O - U, 1.8, -9, (O + U) / 2, 63, GRAU2, BETON, { f = true, weg = true })
		k(1.8, O - U, 1.8, -9, (O + U) / 2, 78, GRAU2, BETON, { f = true, weg = true })
		-- Feldbett, Kistenstapel, Tafel
		k(2.4, 0.4, 5.4, -16, U + 1.5, 62.2, PLANE, STOFF, { f = true, weg = true })
		for _, e in BEIDE do k(2.4, 1.4, 0.3, -16, U + 0.7, 62.2 + e * 2.5, DUNKEL, METALL, { f = true }) end
		k(3, 2.4, 3, -15.8, U + 1.2, 80.4, BRETT, HOLZ, { f = true, weg = true })
		k(2.2, 1.8, 2.2, -15.9, U + 3.3, 80.6, BRETT2, HOLZ, { f = true })
		k(4.4, 2.6, 0.2, -11, U + 4.4, 82, c(70, 96, 84), GLATT)
		for i = 0, 3 do k(0.7 + i % 2, 0.12, 0.06, -12.4 + i * 0.9, U + 3.8 + i % 3 * 0.6, 81.86, if i % 2 == 0 then HELL else GELB, NEON, { n = "Feinheit" }) end
		local g = k(3.4, 0.2, 0.7, -9, O - 0.3, 70.5, WARM, NEON)
		B.licht(g, WARM, 0.5, 16)
	end
	B.seite(0)
end

-- ---------- Mauern, Häuser ----------
local WAND: { [string]: { any } } = { beton = { GRAU:Lerp(Color3.new(1, 1, 1), 0.3), BETON }, ziegel = { ZIEGELROT, ZIEGEL }, blech = { c(172, 174, 166), METALL }, holz = { c(204, 176, 138), HOLZ }, putz = { PUTZ, BETON }, plane = { PLANE, STOFF } }
local function mauer(a: F.Wand, eigen: boolean?)
	local s = WAND[a.stoff] or WAND.beton
	von(a.x0, a.x1, a.z0, a.z1, a.y0, a.y1, ton(s[1] :: Color3, 0.1), s[2] :: Enum.Material, { f = true, frei = true, n = "Wand" })
end
-- abgebrochene Krone und Schutt am Fuß
local function schutt(x: number, z: number, b: number, t: number, zahl: number, f: Color3, stoff: Enum.Material)
	for i = 1, zahl do
		local g = 0.7 + zu() * 1.3
		k(g * 1.4, 0.55, g, x + (zu() - 0.5) * b, 0.02, z + (zu() - 0.5) * t, ton(f, 0.3), stoff, { r = W3(zu() * 0.12, zu() * 3, zu() * 0.12), n = if i % 3 == 0 then "Feinheit" else nil })
	end
end
local function mauern()
	for i, a in F.WAENDE do
		B.seite(if a.x0 + a.x1 > 0.01 then 1 else 0)
		saeen(math.floor(math.abs(a.x0 + a.x1) * 4 + a.z0 * 3))
		local x0, x1 = a.x0, a.x1
		if seite == 1 then x0, x1 = -a.x1, -a.x0 end
		local e: F.Wand = table.clone(a)
		e.x0, e.x1 = x0, x1
		local b, t, mx, mz = x1 - x0, a.z1 - a.z0, (x0 + x1) / 2, (a.z0 + a.z1) / 2
		if a.art == "basismauer" then
			mauer(e)
			local quer = b > t
			k(b + 0.5, 0.5, t + 0.5, mx, a.y1 + 0.2, mz, DUNKEL, METALL, { f = true, frei = true })
			k(b + 0.3, 1.2, t + 0.3, mx, 0.6, mz, GRAU2, BETON)
			k(b + 0.12, 0.35, t + 0.12, mx, a.y1 - 1, mz, B.team(), GLATT)
			local n = math.max(1, math.floor(math.max(b, t) / 9))
			for j = 0, n do
				local m = (j / n - 0.5) * (math.max(b, t) - 1)
				k(if quer then 1 else b + 0.9, a.y1, if quer then t + 0.9 else 1, mx + (if quer then m else 0), a.y1 / 2, mz + (if quer then 0 else m), GRAU2, BETON, BEI)
			end
		elseif a.art == "turmblock" then
			mauer(e)
			for s = 0, 1 do
				B.seite(s)
				k(0.5, 15, 12.9, -6.2, 7.5, 0, GRAU2, BETON)
				for j = 0, 2 do k(0.3, 0.7, 12.7, -6.45, 2.5 + j * 4.6, 0, ROSTIG, ROST) end
				k(0.5, 15.2, 1.4, -6.35, 7.6, 5.7, DUNKEL, METALL)
				k(0.5, 15.2, 1.4, -6.35, 7.6, -5.7, DUNKEL, METALL)
				k(0.2, 2.4, 3, -6.6, 5, 0, SCHWARZ, GLATT)
				k(0.12, 0.3, 2.2, -6.72, 5.6, 0, GELB, NEON)
				for _, ez in BEIDE do k(6, 0.8, 0.5, -3.2, 12, ez * 6.3, ROSTIG, ROST) end
			end
		elseif a.art == "klotz" then
			mauer(e)
			k(b + 0.3, 0.5, t + 0.3, mx, a.y1 - 0.1, mz, GRAU2, BETON)
			k(b + 0.24, 0.5, 0.9, mx, 2.3, mz, GELB, GLATT)
			for _, s in BEIDE do k(0.3, 1.4, 0.3, mx + s * b * 0.36, a.y1 + 0.5, mz - 1.4, ROSTIG, ROST, { f = true, r = W3(0.2, 0, s * 0.2) }) end
			schutt(mx, mz, b + 5, t + 5, 7, GRAU2, BETON)
		else
			-- Mauerrest: in Stücke zerlegt, jedes anders hoch, oben gezackt
			local quer = b > t
			local lang, dick = math.max(b, t), math.min(b, t)
			local n = math.max(2, math.floor(lang / 4.2 + 0.5))
			local s = WAND[a.stoff] or WAND.beton
			for j = 1, n do
				local m = ((j - 0.5) / n - 0.5) * lang
				local h = a.y1 * (0.68 + zu() * 0.32)
				if j == 1 or j == n then h *= 0.8 end
				k(if quer then lang / n else dick, h, if quer then dick else lang / n, mx + (if quer then m else 0), h / 2, mz + (if quer then 0 else m), ton(s[1] :: Color3, 0.16), s[2] :: Enum.Material, { f = true, n = "Wand" })
				local g = 0.8 + zu() * 0.8
				k(if quer then g else dick * 0.9, 0.55, if quer then dick * 0.9 else g, mx + (if quer then m + (zu() - 0.5) else 0), h + 0.25, mz + (if quer then 0 else m + (zu() - 0.5)), ton(s[1] :: Color3, 0.2), s[2] :: Enum.Material)
			end
			schutt(mx, mz, b + 4, t + 4, math.floor(lang / 2.4), s[1] :: Color3, s[2] :: Enum.Material)
		end
	end
end
local function haeuser()
	for _, h in F.HAEUSER do
		B.seite(h.seite)
		saeen(math.floor(math.abs(h.x0 + h.x1) * 4 + h.z0 * 3))
		local s = WAND[h.stoff] or WAND.beton
		local x0, x1 = h.x0, h.x1
		if seite == 1 then x0, x1 = -h.x1, -h.x0 end
		local mx, mz, b, t = (x0 + x1) / 2, (h.z0 + h.z1) / 2, x1 - x0, h.z1 - h.z0
		-- Wände (schon in Weltmaßen: ohne Spiegel)
		B.seite(0)
		for _, a in F.hauswaende(h) do
			saeen(math.floor(math.abs(a.x0 + a.x1) * 4 + a.z0 * 3 + a.y0))
			mauer(a)
		end
		B.seite(h.seite)
		saeen(math.floor(math.abs(h.x0 + h.x1) * 4 + h.z0 * 3))
		-- Fußboden, flach
		local fb = if h.stoff == "beton" or h.stoff == "blech" then { c(168, 164, 154), BETON } elseif h.stoff == "plane" then { BRETT2, HOLZ } else { c(182, 148, 108), HOLZ }
		k(b - 0.4, 0.1, t - 0.4, mx, 0.06, mz, fb[1] :: Color3, fb[2] :: Enum.Material)
		-- Rahmen um Türen und Fenster
		for _, o in h.oeff do
			local os, m = o.seite, o.m
			if seite == 1 then
				if os == "n" or os == "s" then m = -m elseif os == "w" then os = "o" else os = "w" end
			end
			if h.stoff == "plane" then continue end
			local quer = os == "n" or os == "s"
			local wo = if os == "n" then h.z0 + h.d / 2 elseif os == "s" then h.z1 - h.d / 2 elseif os == "w" then x0 + h.d / 2 else x1 - h.d / 2
			local rf, rs = if h.stoff == "beton" or h.stoff == "blech" then c(104, 108, 114) else LATTE, if h.stoff == "beton" or h.stoff == "blech" then METALL else HOLZ
			local tief = h.d + 0.5
			for _, e in BEIDE do
				local mm = m + e * (o.b / 2 + 0.05)
				if quer then k(0.5, o.o - o.u, tief, mm, (o.o + o.u) / 2, wo, rf, rs, BEI) else k(tief, o.o - o.u, 0.5, wo, (o.o + o.u) / 2, mm, rf, rs, BEI) end
			end
			if h.dach ~= "ruine" then
				if quer then k(o.b + 0.7, 0.5, tief, m, o.o + 0.05, wo, rf, rs, BEI) else k(tief, 0.5, o.b + 0.7, wo, o.o + 0.05, m, rf, rs, BEI) end
			end
			if o.u > 0 then
				if quer then k(o.b + 0.6, 0.35, tief + 0.3, m, o.u, wo, rf, rs, BEI) else k(tief + 0.3, 0.35, o.b + 0.6, wo, o.u, m, rf, rs, BEI) end
			end
		end
		-- Sockel außen
		if h.stoff ~= "plane" then
			local sf = (s[1] :: Color3):Lerp(SCHWARZ, 0.35)
			for _, e in BEIDE do
				local hat = false
				for _, o in h.oeff do if o.tuer and ((o.seite == "n" and e < 0) or (o.seite == "s" and e > 0)) then hat = true end end
				if not hat then k(b + 0.3, 1, 0.4, mx, 0.5, mz + e * (t / 2), sf, BETON) end
			end
		end
		local dach = h.dach
		if dach == "platte" or dach == "halle" or dach == "saege" then
			-- Betonstreifen und zwei Oberlichter quer über das ganze Dach: Durch sie fällt die Sonne in den Raum
			local glas = 3
			local st = (t + 1 - 2 * glas) / 3
			for i = -1, 1 do k(b + 1, 0.8, st, mx, h.h + 0.4, mz + i * (st + glas), c(166, 164, 158), BETON, { f = true, n = "Dach" }) end
			for _, e in BEIDE do
				k(b + 1, 0.5, glas, mx, h.h + 0.4, mz + e * (st + glas) / 2, c(176, 206, 212), GLATT, { f = true, n = "Dach", hell = true, t = 0.35 })
				for i = 1, 3 do k(0.4, 0.7, glas, mx - b / 2 + b * i / 4, h.h + 0.42, mz + e * (st + glas) / 2, DUNKEL, METALL) end
			end
			for _, e in BEIDE do
				k(b + 1.2, 0.9, 0.7, mx, h.h + 1.1, mz + e * (t / 2 + 0.2), DUNKEL, METALL, { f = true })
				k(0.7, 0.9, t + 1.2, mx + e * (b / 2 + 0.2), h.h + 1.1, mz, DUNKEL, METALL, { f = true })
			end
			for _, e in BEIDE do -- Band in Teamfarbe außen um das Haus
				k(b + 0.3, 0.5, 0.2, mx, h.h - 0.7, mz + e * (t / 2 + 0.05), B.team(), GLATT)
				k(0.2, 0.5, t + 0.3, mx + e * (b / 2 + 0.05), h.h - 0.7, mz, B.team(), GLATT)
			end
			-- Deckenträger
			for i = 1, 3 do k(b - 3, 0.6, 0.5, mx, h.h - 0.3, h.z0 + t * i / 4, c(150, 154, 160), GLATT) end
			if dach == "saege" then
				for i = 0, 2 do
					local z = h.z0 + t * (i + 0.5) / 3
					keil(b - 2, 3, t / 3 - 0.6, mx, h.h + 2.3, z, ROSTIG, ROST, { f = true, hell = true })
					k(b - 5, 1.8, 0.1, mx, h.h + 2.2, z + t / 6 - 0.26, c(150, 190, 200), GLATT, { t = 0.2 })
				end
			elseif dach == "platte" then
				k(3, 1.8, 2.4, mx - b * 0.25, h.h + 1.7, mz - t * 0.2, STAHL, METALL, { f = true })
				w(1.6, 1.4, mx + b * 0.2, h.h + 1.4, mz + t * 0.2, ROSTIG, ROST, { f = true })
			else
				for i = -1, 1 do w(2.2, 0.6, mx + i * b * 0.3, h.h + 1, mz, ROSTIG, ROST) end -- Lüfter
			end
		elseif dach == "bunker" then
			k(b + 1.6, 1.4, t + 1.6, mx, h.h + 0.7, mz, c(166, 164, 158), BETON, { f = true, n = "Dach" })
			for _, e in BEIDE do
				keil(b + 1.6, 1.4, 2, mx, h.h + 0.7, mz + e * (t / 2 + 1.6), FELD, SAND, { f = true, r = if e > 0 then W3(0, PI, 0) else CF() })
			end
			k(b - 1, 0.6, t - 1, mx, h.h + 1.6, mz, FELD, SAND, { f = true })
			saecke(mx + b / 2 - 1, mz, t - 1, true, 2, true, h.h + 1.4)
			saecke(mx, mz - t / 2 + 1, b - 4, false, 1, true, h.h + 1.4)
			-- Lampe, Kisten, Munitionsregal; Schützenbank unter den Schlitzen
			k(1.4, 0.25, 0.7, mx, h.h - 0.12, mz, DUNKEL, METALL)
			B.licht(k(1.1, 0.14, 0.45, mx, h.h - 0.3, mz, WARM, NEON), WARM, 0.6, 16)
			k(2.4, 2.2, 2.4, x0 + 3, 1.1, h.z0 + 3, BRETT, HOLZ, { f = true, weg = true })
			k(1.8, 1.4, 1.8, x0 + 2.9, 2.9, h.z0 + 3, PLANE2, METALL, { f = true })
			for i = 0, 5 do q(0.16, 0.5, mx + 3 + zu() * 3, 0.2, mz + (zu() - 0.5) * 6, GELB, METALL, { n = "Feinheit", r = W3(0, zu() * 3, 0) }) end
			k(0.12, 1.6, 2.6, x0 + 1.56, 4.6, mz + 4.6, PUTZ, GLATT)
			for i = 0, 2 do k(0.06, 0.14, 1.6 - i * 0.4, x0 + 1.64, 4.2 + i * 0.4, mz + 4.6, if i == 1 then B.team() else SOHLE, GLATT, { n = "Feinheit" }) end
		elseif dach == "giebel" or dach == "zelt" then
			local zelt = dach == "zelt"
			local f, st = if zelt then PLANE else ROSTIG:Lerp(ZIEGELROT, 0.4), if zelt then STOFF else ROST
			local laengsX = b >= t
			local hoch = if zelt then 4.5 else 6
			local u = if zelt then 0.4 else 0.9
			for _, e in BEIDE do
				if laengsX then keil(b + u * 2, hoch, t / 2 + u, mx, h.h + hoch / 2, mz + e * (t / 4 + u / 2), ton(f, 0.08), st, { f = true, n = "Dach", hell = e > 0, r = if e > 0 then W3(0, PI, 0) else CF() })
				else keil(t + u * 2, hoch, b / 2 + u, mx + e * (b / 4 + u / 2), h.h + hoch / 2, mz, ton(f, 0.08), st, { f = true, n = "Dach", hell = e > 0, r = W3(0, -e * PI / 2, 0) }) end
			end
			if laengsX then k(b + u * 2 + 0.4, 0.5, 0.8, mx, h.h + hoch, mz, DUNKEL, if zelt then HOLZ else METALL) else k(0.8, 0.5, t + u * 2 + 0.4, mx, h.h + hoch, mz, DUNKEL, if zelt then HOLZ else METALL) end
			if not zelt then
				k(1.8, 6, 1.8, mx + b * 0.28, h.h + 5, mz + t * 0.18, ZIEGELROT, ZIEGEL, { f = true })
				for i = 1, 2 do k(b - 2, 0.5, 0.5, mx, h.h - 0.35, h.z0 + t * i / 3, LATTE, HOLZ, if i == 2 then FEIN else nil) end
				k(b - 2 * h.d, 0.08, t - 2 * h.d, mx, h.h - 0.05, mz, c(208, 184, 148), HOLZ) -- Bretterdecke: Von unten war das rote Dach fast schwarz
				B.licht(k(0.6, 0.4, 0.6, mx, h.h - 0.35, mz, WARM, NEON), WARM, 0.6, 16, true)
			else
				for i = -1, 1 do if laengsX then k(0.5, 0.3, t + 1, mx + i * b * 0.33, h.h + 0.1, mz, BRETT2, HOLZ) else k(b + 1, 0.3, 0.5, mx, h.h + 0.1, mz + i * t * 0.33, BRETT2, HOLZ) end end
				k(0.08, 1.6, 3, x0 - 0.06, 3.6, mz, B.team(), GLATT)
			end
		elseif dach == "ruine" then
			-- ein paar Balken und ein Stück Dach sind übrig
			for i = 1, 4 do
				local x = x0 + b * i / 5
				k(0.7, 0.7, t * (0.55 + zu() * 0.4), x, h.h - 2.6 + zu(), mz + (zu() - 0.5) * 3, ton(SCHWARZ:Lerp(BRETT2, 0.4)), HOLZ, { f = true, r = W3((zu() - 0.5) * 0.3, 0, 0) })
			end
			schutt(mx, mz, b - 5, t - 5, 14, s[1] :: Color3, s[2] :: Enum.Material)
			k(b * 0.34, 0.5, 6, mx, 2, h.z0 + 4.6, ROSTIG, ROST, { f = true, r = W3(-0.55, 0.08, 0.06) })
			table.insert(B.fest, { if seite == 0 then mx - b * 0.17 else -mx - b * 0.17, if seite == 0 then mx + b * 0.17 else -mx + b * 0.17, h.z0 + 1.2, h.z0 + 7.4, 0, 4 })
		end
	end
	B.seite(0)
end

-- ---------- Dinge auf dem Feld ----------
local DING: { [string]: (d: F.Ding) -> () } = {}
function DING.saecke(d)
	local laengs = d.t > d.b
	-- ein fester Kern, außen dicke Säcke im Verband: Sie ragen nur eine Handbreit vor
	local lang = math.max(d.b, d.t) - 0.6
	if laengs then k(1, 3.3, lang, 0, 1.65, 0, SACK2:Lerp(SOHLE, 0.4), STOFF, { f = true }) else k(lang, 3.3, 1, 0, 1.65, 0, SACK2:Lerp(SOHLE, 0.4), STOFF, { f = true }) end
	for r = 0, 3 do
		for _ = 1, 6 do zu() end -- (der feste Zufall der Karte bleibt, wie er war)
		-- im Verband: abwechselnd drei kurze und zwei lange Säcke, so liegt nie Fuge auf Fuge
		local n = if r % 2 == 0 then 3 else 2
		for i = 1, n do
			local m = (i - 0.5) * lang / n - lang / 2
			local nr = math.floor(math.abs(d.x * 13 + d.z * 7) + r * 37 + i * 11 + 9)
			local f = (if (i + r) % 3 == 0 then SACK2 else SACK):Lerp(SOHLE, (nr % 5) * 0.06)
			sack(if laengs then 0 else m, 0.45 + r * 0.8, if laengs then m else 0, laengs, lang / n, 1.22, 1.64, f, nr, r >= 1 and (i + r) % 3 == 0, r == 3 and i == 1)
		end
		local v = if r % 2 == 0 then -0.28 else 0.28
		if laengs then l(1.5, lang, 0, 0.45 + r * 0.8, v, if r % 2 == 0 then SACK else SACK2, STOFF, { n = "Rolle" }) else q(1.5, lang, v, 0.45 + r * 0.8, 0, if r % 2 == 0 then SACK else SACK2, STOFF, { n = "Rolle" }) end
	end
end
function DING.kisten(d)
	k(3.2, 3, 3.2, -0.7, 1.5, -0.7, ton(BRETT), HOLZ, { f = true })
	for _, e in BEIDE do
		k(3.36, 0.4, 3.36, -0.7, 1.5 + e * 1.3, -0.7, BRETT2, HOLZ, BEI)
		k(0.4, 3, 3.36, -0.7 + e * 1.45, 1.5, -0.7, BRETT2, HOLZ, { n = "Feinheit" })
	end
	k(2.2, 1.5, 3.4, 1.35, 0.75, 0.6, ton(PLANE2), METALL, { f = true })
	k(2.3, 0.2, 3.5, 1.35, 1.35, 0.6, PLANE, METALL, BEI)
	if zu() < 0.5 then k(2.1, 1.4, 1.9, -0.9, 3.7, -0.5, ton(PLANE2), METALL, { f = true, r = W3(0, 0.3, 0) }) end
	k(0.5, 0.16, 1.2, 1.35, 1.6, 0.6, GELB, GLATT, { n = "Feinheit" })
	for i = 0, 3 do q(0.18, 0.7, 1.8 + zu(), 0.16, -1.6 + zu(), GELB, METALL, { n = "Feinheit", r = W3(0, zu() * 3, 0) }) end
end
function DING.faesser(d)
	local f = { ROSTIG, c(88, 104, 92), c(150, 112, 56) }
	for i, o in { { -1, -0.9 }, { 1.1, -0.6 }, { -0.1, 1.1 } } do
		w(1.9, 2.9, o[1], 1.45, o[2], ton(f[i]), ROST, { f = true })
		for _, y in { 0.8, 2.1 } do w(2.02, 0.16, o[1], y, o[2], DUNKEL, METALL, { n = "Feinheit" }) end
	end
end
function DING.sperre(d)
	-- Panzersperre: drei gekreuzte Träger
	for i = 0, 2 do
		local r = W3(0, i * PI * 2 / 3 + 0.3, 0) * W3(0, 0, 0.95)
		k(6, 0.75, 0.75, 0, 2, 0, ton(ROSTIG), ROST, { f = true, r = r })
		k(6.02, 0.2, 1.1, 0, 2, 0, ROSTIG:Lerp(SCHWARZ, 0.3), ROST, { r = r })
	end
	k(1.3, 1.3, 1.3, 0, 2, 0, ROSTIG, ROST, { r = W3(0.4, 0.4, 0) })
end
function DING.panzer(d)
	-- ausgebranntes Kettenfahrzeug: Der Turm sitzt schief, eine Kette ist abgesprungen
	local f = c(134, 130, 100)
	k(12, 2, 5.4, 0, 2.3, 0, f, METALL, { f = true })
	keil(5.4, 2, 1.8, -6.8, 2.3, 0, f, METALL, { f = true, r = W3(0, PI / 2, 0) })
	keil(5.4, 1.4, 2, 6.9, 2.6, 0, f:Lerp(SCHWARZ, 0.15), METALL, { f = true, r = W3(0, -PI / 2, 0) })
	for _, e in BEIDE do
		k(12.6, 2.4, 1.6, 0, 1.3, e * 3.5, DUNKEL:Lerp(ROSTIG, 0.4), ROST, { f = true })
		for i = 0, 4 do l(1.9, 0.5, -4.8 + i * 2.4, 1.1, e * 4.4, ton(DUNKEL), METALL) end
		k(13.2, 0.3, 1.9, 0, 2.7, e * 3.6, f:Lerp(SCHWARZ, 0.2), METALL)
	end
	local r = W3(0.09, -0.35, 0.05)
	k(5, 1.7, 4.2, -0.6, 4.2, 0, f:Lerp(SCHWARZ, 0.12), METALL, { f = true, r = r })
	w(1.6, 0.5, -1.2, 5.2, 0.4, DUNKEL, METALL)
	q(0.8, 6, 4.6, 4.2, 1.6, DUNKEL, METALL, { f = true, r = W3(0, -0.35, -0.1) })
	q(1.1, 0.9, 7.4, 3.95, 2.6, SCHWARZ, METALL, { r = W3(0, -0.35, -0.1) })
	k(5, 0.25, 1.5, -3, 0.15, 5.4, SCHWARZ, METALL, { r = W3(0, 0.3, 0) })
	-- Panzerroboter: zwei erloschene Augen vorn
	for _, e in BEIDE do q(0.7, 0.2, 7.2, 2.7, e * 1.3, c(80, 40, 34), GLATT) end
	brand(0.5, 0, 5.6, 0.4, d.x + d.z)
end
function DING.laster(d)
	local f = c(130, 134, 100)
	k(4, 3.6, 5.2, 5, 3, 0, f, METALL, { f = true })
	k(2, 2, 4.8, 7, 2.2, 0, f:Lerp(SCHWARZ, 0.1), METALL, { f = true })
	k(0.2, 1.4, 4.2, 7.02 - 0.0, 4, 0, SCHWARZ, GLATT, { t = 0.3 })
	k(9.4, 0.6, 5.6, -2.2, 2, 0, BRETT2, HOLZ, { f = true })
	k(14.6, 1.7, 5, 0.4, 1.05, 0, DUNKEL, METALL, { f = true })
	for _, e in BEIDE do
		k(9.4, 1.5, 0.3, -2.2, 3, e * 2.7, BRETT, HOLZ, { f = true })
		for _, x in { -5.4, -2.6, 5.6 } do l(2.2, 0.8, x, 1.1, e * 2.6, SCHWARZ, GLATT, { r = if x > 0 and e > 0 then W3(0.16, 0, 0) else nil }); l(1, 0.9, x, 1.1, e * 2.62, ROSTIG, ROST, { n = "Feinheit" }) end
		q(0.6, 0.2, 8.05, 2.4, e * 1.6, HELL, GLATT)
	end
	-- Gestell mit halb zerrissener Plane
	for i = 0, 2 do
		for _, e in BEIDE do k(0.26, 2.8, 0.26, -6.2 + i * 3.8, 5, e * 2.6, DUNKEL, METALL, { f = true }) end
		k(0.26, 0.26, 5.4, -6.2 + i * 3.8, 6.4, 0, DUNKEL, METALL, { f = true })
	end
	k(5.4, 0.2, 5.5, -4.3, 6.5, 0, PLANE, STOFF, { f = true, r = W3(0, 0, 0.03) })
	k(3, 1.8, 3, -4.6, 3.2, 0.4, BRETT, HOLZ, { f = true })
	brand(-1, 0.4, 5.8, 0.5, d.x + d.z)
end
function DING.rumpf(d)
	-- abgestürztes Transportflugzeug: links liegt die Bugsektion, rechts das Heck
	local f = c(150, 154, 150)
	q(7.4, 26, -3, 3.4, 0, f, METALL, { f = true })
	q(7.52, 1, -10, 3.4, 0, B.team(), GLATT)
	q(7.52, 0.5, 4, 3.4, 0, DUNKEL, METALL)
	for i = 0, 3 do q(7.5, 0.24, -14 + i * 6, 3.4, 0, f:Lerp(SCHWARZ, 0.25), METALL) end
	-- aufgerissenes Ende: Spanten und Stringer
	for i = 0, 7 do
		local a = i / 8 * 2 * PI
		q(0.5, 3 + zu() * 4, 12 + zu() * 1.4, 3.4 + math.cos(a) * 3.3, math.sin(a) * 3.3, ROSTIG, ROST, { f = true, r = W3(0, (zu() - 0.5) * 0.3, (zu() - 0.5) * 0.3) })
	end
	q(6.6, 0.4, 10.2, 3.4, 0, SCHWARZ, GLATT)
	for i = 0, 4 do for _, e in BEIDE do k(1.4, 1, 0.14, -13.5 + i * 4.4, 4.6, e * 3.52, c(70, 90, 100), GLATT, { r = W3(e * -0.33, 0, 0), n = if i % 2 == 1 then "Feinheit" else nil }) end end
	if seite == 0 then
		kugel(7.3, -16, 3.4, 0, f, METALL, { f = true })
		k(2.4, 1.6, 5, -17.4, 5.2, 0, c(60, 80, 90), GLATT, { r = W3(0, 0, 0.7) })
		for _, e in BEIDE do kugel(1, -19.3, 3.6, e * 1, c(110, 60, 50), GLATT) end
	else
		q(5, 5, -17, 4, 0, f, METALL, { f = true })
		k(4.6, 8, 0.6, -17, 9, 0, B.team():Lerp(SCHWARZ, 0.35), METALL, { f = true, r = W3(0, 0, 0.2) })
		k(3.4, 0.5, 12, -17.4, 5.2, 0, f, METALL, { f = true })
	end
	-- Schleifspur und aufgeworfene Erde
	k(30, 0.08, 9, 22, 0.06, 0.5, SOHLE, SAND)
	for i = 0, 6 do k(5, 0.8, 1.6, -14 + i * 5, -0.1, (if i % 2 == 0 then 1 else -1) * 4.4, ton(SOHLE), SAND, { r = W3(0.14, (zu() - 0.5) * 0.4, 0) }) end
end
function DING.fluegel(d)
	local f = c(142, 146, 142)
	k(7, 0.9, 20, 0, 1.3, 0, f, METALL, { f = true, r = W3(0.05, 0.05, 0.08) })
	k(1.6, 0.5, 19, 3.6, 0.9, 0, DUNKEL, METALL, { f = true, r = W3(0.05, 0.05, 0.3) })
	k(7.1, 0.3, 2, 0, 1.75, -6.6, B.team(), GLATT, { r = W3(0.05, 0.05, 0.08) })
	for i = 0, 3 do k(0.3, 0.14, 5, -2.4 + i * 1.6, 1.78, 3, f:Lerp(SCHWARZ, 0.3), METALL, { n = "Feinheit", r = W3(0.05, 0.05, 0.08) }) end
	k(6, 1, 18, 0, 0.5, 0, SOHLE, SAND, { f = true })
end
function DING.triebwerk(d)
	q(4, 5.6, 0, 2.1, 0, STAHL, METALL, { f = true })
	q(4.3, 0.8, -2.6, 2.1, 0, DUNKEL, METALL, { f = true })
	q(3.2, 0.2, -3.02, 2.1, 0, SCHWARZ, GLATT)
	for i = 0, 5 do k(0.12, 3.6, 0.5, -3.1, 2.1, 0, HELL, METALL, { r = W3(i * PI / 6, 0, 0), n = if i % 2 == 1 then "Feinheit" else nil }) end
	q(1, 0.7, -3.2, 2.1, 0, ROSTIG, ROST)
	q(2.6, 1, 3, 2.1, 0, ROSTIG, ROST, { f = true })
	brand(-1.4, 0.3, 4.4, 0.3, d.x + d.z)
end
function DING.wachturm(d)
	local h = d.h - 7
	for _, a in BEIDE do
		for _, e in BEIDE do
			k(0.8, h, 0.8, a * 2.6, h / 2, e * 2.6, BRETT2, HOLZ, { f = true })
		end
		-- Kreuzstreben
		k(0.4, 7.4, 0.4, a * 2.6, h * 0.5 + 1.6, 0, BRETT, HOLZ, { f = true, r = W3(a * 0.72, 0, 0) })
		k(0.4, 7.4, 0.4, 0, h * 0.5 + 1.6, a * 2.6, BRETT, HOLZ, { f = true, r = W3(0, 0, a * 0.72) })
	end
	k(6, 0.6, 6, 0, 0.3, 0, GRAU2, BETON, { f = true })
	k(5.6, 2.6, 5.6, 0, 1.6, 0, SACK2, STOFF, { f = true })
	k(7.6, 0.6, 7.6, 0, h, 0, BRETT, HOLZ, { f = true })
	for _, e in BEIDE do
		k(7.6, 2.2, 0.4, 0, h + 1.4, e * 3.6, BRETT, HOLZ, { f = true })
		k(0.4, 2.2, 7.6, e * 3.6, h + 1.4, 0, BRETT, HOLZ, { f = true })
		for _, a in BEIDE do k(0.5, 5, 0.5, a * 3.4, h + 2.7, e * 3.4, BRETT2, HOLZ, { f = true }) end
		keil(8.8, 1.8, 4.4, 0, h + 6, e * 2.2, ROSTIG, ROST, { f = true, r = if e > 0 then W3(0, PI, 0) else nil })
	end
	-- Leiter und Suchscheinwerfer
	for i = 0, math.floor(h) - 1 do k(1, 0.16, 0.2, 0, i + 0.7, 3.1, BRETT, HOLZ, { n = "Feinheit" }) end
	for _, a in BEIDE do k(0.2, h, 0.2, a * 0.5, h / 2, 3.1, BRETT2, HOLZ, { f = true }) end
	k(0.4, 1.4, 0.4, 3, h + 3, 0, DUNKEL, METALL)
	q(1.9, 1.5, 3.6, h + 4, 0, DUNKEL, METALL, { f = true, r = W3(0, 0, -0.3) })
	q(1.6, 0.14, 4.36, h + 3.76, 0, c(255, 244, 208), NEON, { r = W3(0, 0, -0.3) })
	k(0.1, 1.6, 2.6, 0, h + 1.4, -3.86, B.team(), GLATT, { r = W3(0, PI / 2, 0) })
end
function DING.funkmast(d)
	k(4, 1, 4, 0, 0.5, 0, GRAU2, BETON, { f = true })
	for i = 0, 2 do
		local a = i * PI * 2 / 3
		k(0.5, d.h, 0.5, math.cos(a) * 1.2, d.h / 2, math.sin(a) * 1.2, ROSTIG, ROST, { f = true })
	end
	for i = 0, 8 do k(2.2, 0.3, 2.2, 0, 2 + i * 2.8, 0, ROSTIG, ROST, { f = true, r = W3(0, i * 0.5, 0) }) end
	w(0.3, 6, 0, d.h + 2.5, 0, DUNKEL, METALL, { f = true })
	kugel(0.8, 0, d.h + 5.6, 0, c(255, 80, 60), NEON)
	for i = 0, 1 do q(3.6 - i, 0.4, 1.8, d.h - 3 - i * 6, 0, HELL, METALL, { f = true, r = W3(0, i * 1.6, 0.2) }) end
	k(2.4, 2.6, 1.6, -0.2, 2.2, 1.4, DUNKEL, METALL, { f = true })
	k(1.2, 0.3, 0.1, -0.2, 2.9, 2.24, c(120, 230, 140), NEON)
end
function DING.baum(d)
	-- verkohlter Stamm mit abgeknickten Ästen (Bäume aus Rohr: hier wuchs ein Schrottwald)
	local f = SCHWARZ:Lerp(c(136, 116, 96), 0.55 + zu() * 0.35) -- verwittert und angekohlt
	local a = zu() * 6.28
	B.ort(basis * W3(0, a, 0))
	w(1.8, d.h * 0.55, 0, d.h * 0.275, 0, f, HOLZ, { f = true })
	w(1.15, d.h * 0.5, 0, d.h * 0.72, 0, f, HOLZ, { f = true, r = W3(0.06, 0, 0) })
	for i = 1, if zu() < 0.5 then 2 else 1 do
		local l0 = 3 + zu() * 3
		local w0 = i * 2.2 + zu()
		k(l0, 0.5, 0.5, math.cos(w0) * l0 * 0.42, d.h * (0.52 + i * 0.15), math.sin(w0) * l0 * 0.42, f, HOLZ, { f = true, frei = true, r = W3(0, -w0, 0) * W3(0, 0, 0.5 + zu() * 0.4) })
	end
	w(2.7, 0.5, 0, 0.2, 0, SOHLE, SAND)
	-- ein Wurzelanlauf und ein Splitter an der Bruchstelle
	local z0 = wuerfel(d.x * 5 + d.z)
	local v = z0() * 6
	k(2.6, 0.5, 0.6, math.cos(v) * 1.3, 0.06, math.sin(v) * 1.3, f, HOLZ, { n = "Feinheit", r = W3(0, -v, 0) * W3(0, 0, -0.2) })
	k(0.5, 1.4, 0.35, 0.2, d.h * 0.97 - 0.25, 0, f:Lerp(BRETT, 0.35), HOLZ, { n = "Feinheit", r = W3(0.06, z0() * 3, 0.12) })
end
function DING.wasserturm(d)
	for s = 0, 3 do
		local a = s * PI / 2 + PI / 4
		k(0.9, 15, 0.9, math.cos(a) * 6, 7.5, math.sin(a) * 6, ROSTIG, ROST, { f = true })
	end
	for y = 4, 12, 4 do for _, e in BEIDE do k(8.6, 0.4, 0.4, 0, y, e * 4.2, ROSTIG, ROST, { f = true }); k(0.4, 0.4, 8.6, e * 4.2, y, 0, ROSTIG, ROST, { f = true }) end end
	w(11, 7, 0, 18.4, 0, c(134, 120, 100), ROST, { f = true })
	for i = 0, 2 do w(11.2, 0.4, 0, 15.6 + i * 2.8, 0, DUNKEL, METALL) end
	w(12, 0.6, 0, 22.2, 0, DUNKEL, METALL, { f = true })
	w(7, 1.4, 0, 23, 0, ROSTIG, ROST, { f = true })
	w(1.4, 14.6, 0, 7.3, 0, STAHL, METALL, { f = true })
	w(4, 1, 0, 0.5, 0, GRAU2, BETON, { f = true })
	k(5, 0.06, 4, 1, 0.05, 1, SCHLAMM, SAND)
end
function DING.brunnen(d)
	for i = 0, 11 do
		local a = i / 12 * 2 * PI
		k(2, 2.4, 1, math.cos(a) * 3.3, 1.2, math.sin(a) * 3.3, ton(GRAU, 0.2), BETON, { f = true, r = W3(0, -a + PI / 2, 0) })
	end
	w(6, 1.6, 0, 0.8, 0, WASSER, GLATT, { f = true })
	-- in der Mitte ein Roboter aus Stein, dem ein Arm fehlt
	k(2, 1.6, 2, 0, 2, 0, GRAU2, BETON, { f = true })
	k(1.5, 2, 1, 0, 3.8, 0, GRAU, BETON, { f = true })
	k(1.3, 1.1, 1.1, 0, 5.3, 0, GRAU, BETON, { f = true })
	k(0.5, 1.8, 0.5, -1, 3.8, 0.1, GRAU, BETON)
	for _, e in BEIDE do k(0.24, 0.24, 0.1, e * 0.3, 5.4, 0.56, SCHWARZ, GLATT) end
end
local function dinge()
	for _, d in F.DINGE do
		B.seite(d.seite)
		saeen(math.floor(math.abs(d.x) * 9 + d.z * 5))
		B.ort(CF(if d.seite == 1 then -d.x else d.x, 0, d.z))
		abschnitt = "ding " .. d.art
		DING[d.art](d)
	end
	B.ort(CF())
	B.seite(0)
end

-- ---------- Draht, Kleinkram, Lager ----------
-- Stacheldraht: Pfähle und Schlaufen, nur zum Ansehen (Huelle.AUSNAHMEN: „Stacheldraht“)
local function draht(x: number, z: number, lang: number, w0: number)
	B.ort(CF(x, 0, z) * W3(0, w0, 0))
	local n = math.max(2, math.floor(lang / 6.5))
	for i = 0, n do
		local m = (i / n - 0.5) * lang
		k(0.24, 3.2, 0.24, m, 1.4, 0, BRETT2, HOLZ, { r = W3((zu() - 0.5) * 0.3, 0, (zu() - 0.5) * 0.3), n = "Stacheldraht" })
		if i < n then
			local s = lang / n
			k(s * 1.2, 0.09, 0.09, m + s / 2, 1.5, 0.1, STAHL, METALL, { r = W3(0, 0, 0.4), n = "Drahtkreuz" })
			k(s * 1.2, 0.09, 0.09, m + s / 2, 1.5, -0.1, STAHL, METALL, { r = W3(0, 0, -0.4), n = "Drahtkreuz" })
		end
	end
	for j = 0, 2 do k(lang, 0.09, 0.09, 0, 0.7 + j * 0.9, 0, STAHL, METALL, { r = W3(0, 0, (zu() - 0.5) * 0.02), n = if j == 1 then "Drahtkreuz" else "Stacheldraht" }) end
	B.ort(CF())
end
local function kleinkram()
	for s = 0, 1 do
		B.seite(s)
		saeen(31)
		for _, d in { { -86, -58, 22, PI / 2 }, { -98, -10, 14, PI / 2 }, { -97, 13, 10, PI / 2 }, { -137, 24, 16, PI / 2 }, { -140, -20, 14, PI / 2 }, { -205, -60, 22, 0 }, { -205, 57, 20, 0 }, { -60, 84, 26, 0 }, { -180, 84, 28, 0 },
			{ -120, -96, 26, 0 }, { -30, -60, 24, 0 }, { -20, 24, 12, 0.3 }, { -160, 108, 18, 0.2 }, { -240, -110, 26, 0.1 }, { -86, -172, 18, 1.2 } } do draht(d[1], d[2], d[3], d[4]) end
		-- Fahrspuren, dunkle Flecken und Geröll nehmen dem Boden die Leere
		for _, d in { { -210, 3.5, 40, 0 }, { -165, 3.5, 60, 0.05 }, { -205, 160, 60, 0.05 }, { -140, 166, 70, 0 }, { -70, 164, 70, 0 }, { -25, 166, 40, 0 }, { -232, -140, 60, 1.35 }, { -170, -160, 70, 0 }, { -70, -160, 60, 0 }, { -271, -100, 40, PI / 2 }, { -268, 104, 44, PI / 2 } } do
			for _, e in BEIDE do
				local r = W3(0, d[4], 0)
				k(d[3], 0.05, 1.1, d[1] + math.sin(d[4]) * e * 1.7, 0.057, d[2] + math.cos(d[4]) * e * 1.7, SOHLE:Lerp(FELD, 0.3), SAND, { r = r })
				for _, g in BEIDE do -- aufgeworfener Rand
					local q0 = e * 1.7 + g * 0.62
					k(d[3], 0.05, 0.3, d[1] + math.sin(d[4]) * q0, 0.069, d[2] + math.cos(d[4]) * q0, SAND_HELL, SAND, { r = r, n = "Feinheit" })
				end
			end
		end
		local zahl = 0
		for _ = 1, 700 do
			if zahl >= 100 then break end
			local x, z = -6 - zu() * 340, (zu() - 0.5) * 440
			local frei = true
			for _, q0 in F.SENKEN do if x > q0.x0 - 3 and x < q0.x1 + 3 and z > q0.z0 - 3 and z < q0.z1 + 3 then frei = false end end
			for _, h in F.HAEUSER do if x > h.x0 - 1 and x < h.x1 + 1 and z > h.z0 - 1 and z < h.z1 + 1 then frei = false end end
			if x < -236 and math.abs(z) < 80 then frei = false end
			if not frei then continue end
			zahl += 1
			local a = zu()
			if a < 0.42 then
				local g = 5 + zu() * 9
				w(g, 0.05, x, -0.006 + (zahl % 10) * 0.006, z, ton(SOHLE:Lerp(FELD, if zahl % 3 == 0 then 0.55 else 0.84), 0.04), SAND)
			elseif a < 0.8 then
				for i = 1, 3 do
					local g = 0.6 + zu() * 1.1
					k(g * 1.3, 0.5, g, x + zu() * 3, 0.02, z + zu() * 3, ton(GRAU2:Lerp(FELD, 0.4), 0.3), BETON, { r = W3(zu() * 0.14, zu() * 3, zu() * 0.14), n = if i == 3 then "Feinheit" else nil })
				end
			else
				-- Schrott: Zahnrad, Blech, Rohrstück
				w(1.6, 0.3, x, 0.2, z, ROSTIG, ROST, { r = W3(0.2, 0, 0.1) })
				k(2.4, 0.14, 1.4, x + 1.6, 0.12, z + 0.8, ton(STAHL, 0.3), ROST, { r = W3(0.1, zu() * 3, 0.05) })
				q(0.4, 2.2, x - 1, 0.22, z + 1.4, ton(ROSTIG), ROST, { r = W3(0, zu() * 3, 0), n = "Feinheit" })
			end
		end
		-- Fußspuren von Robotern: von den Toren zur Mitte und zwischen Bunker, Gräben und Dorf
		for i, d in { { -228, -5, 0.12, 11 }, { -196, 14, -0.3, 9 }, { -112, 6, 0.2, 9 }, { -150, -22, 1.2, 8 }, { -118, 150, 2.6, 9 }, { -76, -128, 0.7, 9 } } do
			local z0 = wuerfel(i * 31)
			for j = 0, d[4] - 1 do
				local v, seit = d[3] + (z0() - 0.5) * 0.16, if j % 2 == 0 then 0.6 else -0.6
				k(1.05, 0.05, 0.62, d[1] + math.cos(d[3]) * j * 1.9 - math.sin(d[3]) * seit, 0.063, d[2] + math.sin(d[3]) * j * 1.9 + math.cos(d[3]) * seit, SOHLE:Lerp(FELD, 0.3), SAND, { n = "Feinheit", r = W3(0, -v, 0) })
			end
		end
		-- Sand, den der Wind an die Mauer geweht hat: bricht die lange gerade Kante
		local wehe = wuerfel(812)
		for i = 0, 17 do
			local lang, tief, hoch = 9 + wehe() * 13, 2 + wehe() * 2, 0.35 + wehe() * 0.2
			if i < 16 then
				local e = if i % 2 == 0 then -1 else 1
				keil(lang, hoch, tief, -20 - (i // 2) * 42 - wehe() * 16, hoch / 2, e * (F.T / 2 - tief / 2), SAND_HELL, SAND, { n = "Feinheit", r = if e < 0 then W3(0, PI, 0) else CF() })
			else
				keil(lang, hoch, tief, -F.B / 2 + tief / 2, hoch / 2, (i - 16.5) * 260 + wehe() * 20, SAND_HELL, SAND, { n = "Feinheit", r = W3(0, -PI / 2, 0) })
			end
		end
		-- Feldlager zwischen den Zelten: Feuertonne, Bänke, Funktisch, Fahnenmast mit wehender Plane
		w(2, 2.6, -214, 1.3, -154.5, ROSTIG, ROST, { f = true, weg = true })
		w(1.6, 0.1, -214, 2.64, -154.5, c(255, 150, 60), NEON)
		for _, e in BEIDE do k(5, 0.5, 1.2, -214 + e * 5, 1.2, -155 - e, BRETT, HOLZ, { f = true, r = W3(0, e * 1.2, 0), weg = true }) end
		for i = 0, 2 do
			local z = -96 - i * 3
			k(0.4, 7, 0.4, -232 - i * 6, 3.5, z, BRETT2, HOLZ, { f = true })
		end
		k(12, 0.14, 7, -238, 7, -99, PLANE, STOFF, { f = true, r = W3(-0.4, 0, 0.0) })
		k(4, 0.3, 2.4, -238, 2.3, -99, BRETT, HOLZ, { f = true, weg = true })
		for _, e in BEIDE do k(0.3, 2.2, 2, -238 + e * 1.7, 1.1, -99, BRETT2, HOLZ, { f = true }) end
		k(1.6, 1, 1, -238.6, 2.95, -99, PLANE2, METALL, { f = true })
		k(0.5, 0.2, 0.08, -238.8, 3.1, -98.46, c(120, 230, 140), NEON)
		w(0.1, 1.6, -238.1, 4.2, -99.3, SCHWARZ, METALL, { f = true })
		k(1.8, 0.05, 1.2, -236.9, 2.48, -98.8, PUTZ, GLATT)
	end
	B.seite(0)
end

local function alles(raeume: () -> ())
	table.clear(B.fest)
	B.zahl = {}
	B.lampen = 0
	B.ort(CF())
	B.seite(0)
	saeen(1)
	for _, a in { { "boden", boden }, { "senken", senken }, { "graben", grabenwaende }, { "trichter", trichter }, { "fluss", fluss }, { "tunnel", tunnel }, { "mauern", mauern }, { "haeuser", haeuser }, { "dinge", dinge }, { "kleinkram", kleinkram }, { "raeume", raeume } } :: { { any } } do
		abschnitt = a[1]
		B.ort(CF())
		B.seite(0)
		a[2]()
	end
end
-- Server: alles Feste. raeume = Einrichtung (RkRaum.einrichten). Danach stehen in B.fest alle festen Kästen
function B.bauen(ord: Instance, raeume: () -> ())
	karte, zierStufe, weiter, ablage, pause = ord, 0, function() return true end, nil, function() end
	alles(raeume)
end
-- Rechner eines Spielers: die Zierde für diese Stufe. nach: nach jedem Teil gefragt – darf warten; false = aufhören
function B.zierde(ord: Instance, st: number, raeume: () -> (), nach: () -> boolean, wohin: ((p: BasePart, lang: number) -> Instance)?, jedesmal: (() -> ())?)
	karte, zierStufe, weiter, ablage, pause = ord, st, nach, wohin, jedesmal or function() end
	local ok, f = pcall(alles, raeume)
	if not ok and f ~= ABBRUCH then warn("[Blechduell] Raketenfeld, Zierde:", f) end
end

return B
