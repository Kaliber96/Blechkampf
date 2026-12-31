--!strict
-- Zielen mit Granaten: der Bogen, der Kreis am Aufschlag und die Hilfe für Controller und Handy.
-- Gerechnet wird mit W.flug, genau wie auf dem Server. Gemalt wird mit wenigen Strahlen (Beam), die einmal entstehen und dann nur noch umgesetzt werden:
-- je Flugstück einer (ein Wurfbogen ist genau die Kurve, die ein Beam zeichnen kann), dazu ein Ring aus kurzen Stücken, der sich an Boden, Stufen und Wände legt.
-- Unter jeder hellen Linie liegt eine breitere dunkle: So sieht man sie auf Schnee und im Keller.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local RS = game:GetService("ReplicatedStorage")
local W = require(RS.Shared.ZmWaren)
local Leistung = require(script.Parent.Leistung)
local Orte = require(script.Parent.ZmOrte)

local Z = {}
local V3 = Vector3.new
Z.STUECKE = 5 -- so viele Flugstücke höchstens (vier Abpraller)
Z.RING = { 12, 18, 26 } -- Stücke des Rings auf Niedrig, Mittel, Hoch
Z.TREFFER = Color3.fromRGB(140, 255, 92) -- ein Gegner steht im Kreis
Z.HILFE = math.rad(4.5) -- so weit dreht die Hilfe den Wurf höchstens
Z.HILFE_NAH = 9 -- so weit neben dem Aufschlag darf der Gegner stehen, damit sie greift (Studs)
Z.strahlen = 0 -- gezählte Kartenstrahlen, für die Prüfung
local DUNKEL = Color3.fromRGB(12, 14, 20)
local WEG = CFrame.new(0, -500, 0)
local HOCH = Vector3.yAxis

local function strahl(p: Vector3, weg: Vector3): (Vector3?, Vector3?)
	local nur = Orte.kartenStrahl()
	if not nur then return nil, nil end
	Z.strahlen += 1
	local t = workspace:Raycast(p, weg, nur)
	if t then return t.Position, t.Normal end
	return nil, nil
end
Z.strahl = strahl

-- ---------- Teile ----------
type Strich = { hell: Beam, dunkel: Beam?, an: boolean, b0: number, b1: number }
local halter: Part? = nil -- liegt im Ursprung: Der Ort eines Anhangs ist damit sein Ort in der Welt
local punktA: { Attachment } = {} -- zwei je Flugstück
local ringA: { Attachment } = {}
local bogen: { Strich } = {}
local ring: { Strich } = {}
local fleck: Part? = nil
local ringN = 0
local stufe = 0
local farbeJetzt: Color3? = nil

local function ordner(): Instance return workspace:FindFirstChild("Effekte") or workspace end
local function beam(name: string, h: Part, a: Attachment, b: Attachment, farbe: Color3, durch: number, glut: number, naeher: number, segmente: number): Beam
	local x = Instance.new("Beam")
	x.Name = name
	x.Attachment0, x.Attachment1 = a, b
	x.FaceCamera = true
	x.LightInfluence = 0
	x.LightEmission = glut
	x.Color = ColorSequence.new(farbe)
	x.Transparency = NumberSequence.new(durch)
	x.Segments = segmente
	x.ZOffset = naeher -- ein wenig zur Kamera hin: nie halb im Boden, und Hell liegt vor Dunkel
	x.Width0, x.Width1 = 0, 0
	x.Enabled = false
	x.Parent = h
	return x
end
local function anhang(h: Part): Attachment
	local a = Instance.new("Attachment")
	a.Parent = h
	return a
end
local function bauen()
	if halter and halter.Parent and stufe == Leistung.stufe then return end
	if halter then halter:Destroy() end
	stufe = Leistung.stufe
	table.clear(punktA)
	table.clear(ringA)
	table.clear(bogen)
	table.clear(ring)
	farbeJetzt = nil
	local h = Instance.new("Part")
	h.Name, h.Size, h.Transparency = "Wurfbogen", V3(0.05, 0.05, 0.05), 1
	h.Anchored, h.CanCollide, h.CanQuery, h.CanTouch, h.CastShadow = true, false, false, false, false
	h.CFrame = CFrame.new()
	halter = h
	local mitRand = stufe >= 2 -- auf „Niedrig“ nur die helle Linie
	for i = 1, Z.STUECKE do
		local a, b = anhang(h), anhang(h)
		table.insert(punktA, a)
		table.insert(punktA, b)
		local n = if i > 1 then 8 elseif stufe >= 2 then 18 else 12
		bogen[i] = { hell = beam("Bogen", h, a, b, Color3.new(1, 1, 1), 0.08, 0.35, 0.24, n), dunkel = if mitRand then beam("Rand", h, a, b, DUNKEL, 0.5, 0, 0.12, n) else nil, an = false, b0 = 0, b1 = 0 }
	end
	ringN = Z.RING[math.clamp(stufe, 1, 3)]
	for i = 1, ringN do ringA[i] = anhang(h) end
	for i = 1, ringN do
		local a, b = ringA[i], ringA[i % ringN + 1]
		ring[i] = { hell = beam("Ring", h, a, b, Color3.new(1, 1, 1), 0.05, 0.35, 0.24, 1), dunkel = if mitRand then beam("Ringrand", h, a, b, DUNKEL, 0.45, 0, 0.12, 1) else nil, an = false, b0 = 0, b1 = 0 }
	end
	h.Parent = ordner()
	-- Kleine Scheibe genau dort, wo sie aufschlägt, flach auf Boden oder Wand
	if not fleck or not fleck.Parent then
		local f = Instance.new("Part")
		f.Name, f.Shape, f.Material = "Wurfkreis", Enum.PartType.Cylinder, Enum.Material.Neon
		f.Anchored, f.CanCollide, f.CanQuery, f.CanTouch, f.CastShadow = true, false, false, false, false
		f.Size, f.Transparency, f.CFrame = V3(0.06, 1.1, 1.1), 0.25, WEG
		f.Parent = ordner()
		fleck = f
	end
end
-- Breite nach Entfernung: weit weg dicker, damit die Linie auch auf dem Handy nie dünner als etwa zwei Pixel wird
local function dicke(ort: Vector3, von: Vector3): number return math.clamp((ort - von).Magnitude * 0.0072, 0.035, 0.6) end
local function strich(s: Strich, an: boolean, b0: number, b1: number)
	if an ~= s.an then
		s.an = an
		s.hell.Enabled = an
		if s.dunkel then s.dunkel.Enabled = an end
	end
	if not an then return end
	if math.abs(s.b0 - b0) + math.abs(s.b1 - b1) < 0.002 then return end
	s.b0, s.b1 = b0, b1
	s.hell.Width0, s.hell.Width1 = b0, b1
	if s.dunkel then s.dunkel.Width0, s.dunkel.Width1 = b0 * 2.3, b1 * 2.3 end
end
local function faerben(f: Color3)
	if farbeJetzt == f then return end
	farbeJetzt = f
	local hell = ColorSequence.new(f:Lerp(Color3.new(1, 1, 1), 0.3))
	for _, s in bogen do s.hell.Color = hell end
	for _, s in ring do s.hell.Color = hell end
	if fleck then fleck.Color = f end
end

-- ---------- Rechnen ----------
export type Bahn = { l: { Vector3 }, stoss: { W.Stoss }, ende: Vector3, dauer: number }
local function rechnen(von: Vector3, r: Vector3, g: W.Granate): Bahn
	local l, stoss = W.flug(von, r, g, strahl)
	return { l = l, stoss = stoss, ende = l[#l], dauer = (#l - 1) * W.BAHN_TAKT }
end
Z.rechnen = rechnen

-- Gegner, die man trifft: lebende Zombies auf diesem Rechner
type Ziel = { wurzel: BasePart, mass: number }
local ziele: { Ziel } = {}
local zieleAb = 0
local function sammeln(jetzt: number)
	if jetzt < zieleAb then return end
	zieleAb = jetzt + 0.2
	table.clear(ziele)
	for _, m in workspace:GetChildren() do
		if not m:IsA("Model") or m:GetAttribute("Zombie") ~= true then continue end
		local w, h = m:FindFirstChild("HumanoidRootPart"), m:FindFirstChildOfClass("Humanoid")
		if w and w:IsA("BasePart") and h and h.Health > 0 then table.insert(ziele, { wurzel = w, mass = tonumber(m:GetAttribute("Mass")) or 1 }) end
	end
end
-- Steht jemand im Wirkungskreis? Dieselbe Frage wie auf dem Server: nah genug und keine Wand dazwischen
local function trifft(ende: Vector3, r: number): boolean
	local n = 0
	for _, z in ziele do
		if not z.wurzel.Parent then continue end
		local hin = z.wurzel.Position - ende
		if hin.Magnitude - 1.3 * z.mass > r then continue end
		if hin.Magnitude < 1.5 or strahl(ende, hin) == nil then return true end
		n += 1
		if n >= 6 then break end -- hinter Wänden kann eine ganze Horde stehen: nicht für jeden einen Strahl
	end
	return false
end
Z.trifft = trifft

-- Hilfe beim Zielen: Liegt der Aufschlag knapp neben einem Gegner, dreht sich der Wurf (nicht die Kamera) ein wenig zu ihm. Der Bogen zeigt es, geworfen wird genau das Gezeigte.
local function gedreht(r: Vector3, gier: number, nick: number): Vector3
	local flach = math.sqrt(r.X * r.X + r.Z * r.Z)
	local g = math.atan2(-r.X, -r.Z) + gier
	local n = math.clamp(math.atan2(r.Y, flach) + nick, math.rad(-85), math.rad(85))
	return V3(-math.sin(g) * math.cos(n), math.sin(n), -math.cos(g) * math.cos(n))
end
Z.gedreht = gedreht
local function waagerecht(v: Vector3): Vector3 return V3(v.X, 0, v.Z) end
-- Gewünschte Drehung (Gier, Nick) für diesen Blick; 0, 0 = keine
function Z.hilfe(von: Vector3, r: Vector3, g: W.Granate, bahn: Bahn): (number, number)
	local best: Ziel?, bd = nil, Z.HILFE_NAH
	for _, z in ziele do
		if not z.wurzel.Parent or math.abs(z.wurzel.Position.Y - bahn.ende.Y) > 7 then continue end
		local d = waagerecht(z.wurzel.Position - bahn.ende).Magnitude
		if d < bd then best, bd = z, d end
	end
	if not best then return 0, 0 end
	local zu, da = waagerecht(best.wurzel.Position - von), waagerecht(bahn.ende - von)
	if zu.Magnitude < 4 or da.Magnitude < 2 then return 0, 0 end
	-- Am Rand des Fangbereichs greift sie noch kaum: So schnappt nichts ein
	local kraft = math.clamp((Z.HILFE_NAH - bd) / (Z.HILFE_NAH * 0.4), 0, 1)
	local gier = (math.atan2(-zu.X, -zu.Z) - math.atan2(-da.X, -da.Z) + math.pi) % (2 * math.pi) - math.pi
	gier = math.clamp(gier, -Z.HILFE, Z.HILFE) * kraft
	-- Weite: eine zweite Bahn mit etwas anderem Winkel zeigt, wie viel ein Grad ausmacht
	local probe = math.rad(1.5)
	local weiter = waagerecht(rechnen(von, gedreht(r, gier, probe), g).ende - von).Magnitude - da.Magnitude
	local nick = 0
	if math.abs(weiter) > 0.15 then nick = math.clamp((zu.Magnitude - da.Magnitude) / weiter * probe, -Z.HILFE, Z.HILFE) * kraft end
	-- Nur, wenn es wirklich näher herankommt (Wände und Abpraller machen die Rechnung krumm)
	if waagerecht(rechnen(von, gedreht(r, gier, nick), g).ende - best.wurzel.Position).Magnitude < bd - 0.05 then return gier, nick end
	if nick ~= 0 and waagerecht(rechnen(von, gedreht(r, gier, 0), g).ende - best.wurzel.Position).Magnitude < bd - 0.05 then return gier, 0 end
	return 0, 0
end

-- ---------- Zeichnen ----------
local function achse(a: Attachment, ort: Vector3, richt: Vector3)
	a.CFrame = CFrame.lookAt(ort, ort + richt) * CFrame.Angles(0, math.pi / 2, 0) -- ein Beam verlässt den Anhang längs +X
end
-- Punkt der Bahn zur Zeit t (Studs genau wie der Flug: zwischen zwei Takten geradeaus)
local function aufBahn(b: Bahn, t: number): Vector3
	local n = t / W.BAHN_TAKT + 1
	local i = math.clamp(math.floor(n), 1, #b.l)
	return if i >= #b.l then b.ende else b.l[i]:Lerp(b.l[i + 1], n - i)
end
-- Flugstücke: { von, a, b, nach } als Bezierkurve; durch Anfang, Mitte und Ende eines Stücks geht genau ein Wurfbogen
export type Stueck = { von: Vector3, a: Vector3, b: Vector3, nach: Vector3 }
function Z.stuecke(b: Bahn): { Stueck }
	local l: { Stueck } = {}
	local t0, p0 = 0, b.l[1]
	local function dazu(t1: number, p1: Vector3)
		if #l < Z.STUECKE and (p1 - p0).Magnitude > 0.35 then
			local m = aufBahn(b, (t0 + t1) / 2)
			if t1 - t0 < 2 * W.BAHN_TAKT then m = (p0 + p1) / 2 end -- so kurz, dass der Takt den Knick überspringt: gerade
			local q = m * 2 - (p0 + p1) / 2
			table.insert(l, { von = p0, a = p0 + (q - p0) * (2 / 3), b = p1 + (q - p1) * (2 / 3), nach = p1 })
		end
		t0, p0 = t1, p1
	end
	for _, s in b.stoss do dazu(s.t, s.p) end
	dazu(b.dauer, b.ende)
	return l
end
function Z.punkt(s: Stueck, f: number): Vector3 -- Stelle auf einem Flugstück (0 … 1), wie der Beam sie zeichnet
	local g = 1 - f
	return s.von * (g * g * g) + s.a * (3 * g * g * f) + s.b * (3 * g * f * f) + s.nach * (f * f * f)
end

-- Der Ring liegt dort, wo die Wirkung endet: am Boden im Abstand r, an einer näheren Wand so hoch, wie die Kugel der Wirkung an ihr hinaufreicht.
-- Niedrige Kisten und Stufen gelten nicht als Wand, dort steigt er auf ihre Oberseite.
local AUGE = 3.2
local orte: { Vector3 } = {}
Z.ringOrte = orte
local anWand: { boolean } = {} -- dieser Punkt klebt hoch an einer Wand
Z.boden = Vector3.zero -- Mitte des Rings
Z.radius = 0
local function ringRechnen(b: Bahn, g: W.Granate)
	local letzter = b.stoss[#b.stoss]
	local n = if letzter and (letzter.p - b.ende).Magnitude < 0.6 then letzter.n else HOCH
	local start = b.ende + (if n.Y < 0.6 then n * 0.4 else V3(0, 0.15, 0))
	local boden = strahl(start, V3(0, -22, 0))
	local mitte = boden or b.ende
	-- Liegt sie höher als ein Gegner steht, reicht die Kugel am Boden weniger weit
	local hoch = math.max(0, b.ende.Y - mitte.Y - 2.35)
	local r = math.sqrt(math.max(1, g.r * g.r - hoch * hoch))
	Z.boden, Z.radius = mitte, r
	local decke = strahl(mitte + V3(0, 0.2, 0), V3(0, AUGE, 0))
	local auge = mitte + V3(0, if decke then math.max(0.4, decke.Y - mitte.Y - 0.3) else AUGE, 0)
	for i = 1, ringN do
		local w = (i - 1) / ringN * 2 * math.pi
		local d = V3(math.cos(w), 0, math.sin(w))
		local wand = strahl(auge, d * r)
		if wand then
			local a = waagerecht(wand - mitte).Magnitude
			local h = math.sqrt(math.max(0, r * r - a * a))
			local fuss = V3(wand.X, mitte.Y, wand.Z) - d * 0.08
			local ueber = fuss.Y + h
			if ueber > auge.Y then
				local dach = strahl(V3(fuss.X, auge.Y, fuss.Z), V3(0, ueber - auge.Y, 0))
				if dach then ueber = dach.Y - 0.08 end
			end
			-- Ist die Mauer niedriger, bleibt der Ring an ihrem Fuß: Dahinter ist man geschützt
			anWand[i] = strahl(V3(fuss.X, ueber, fuss.Z) - d * 0.7, d * 1.2) ~= nil
			orte[i] = if anWand[i] then V3(fuss.X, ueber, fuss.Z) else fuss + V3(0, 0.09, 0)
		else
			local da = strahl(auge + d * r, V3(0, -AUGE - 5, 0))
			anWand[i] = false
			orte[i] = if da then da + V3(0, 0.09, 0) else V3(mitte.X, mitte.Y + 0.09, mitte.Z) + d * r
		end
	end
	for i = ringN + 1, #orte do orte[i] = nil end
	if fleck then
		local auf = if n.Y < 0.6 and letzter then letzter.p - n * 0.2 else mitte + V3(0, 0.05, 0)
		local quer = if n.Y < 0.6 then n else HOCH
		fleck.CFrame = CFrame.lookAt(auf, auf + (if math.abs(quer.Y) > 0.99 then V3(0.001, 1, 0) else quer)) * CFrame.Angles(0, math.pi / 2, 0)
	end
end

local breite, sichtbar = 0, false
local vonAlt, rAlt = Vector3.zero, Vector3.zero
local jetztBahn: Bahn? = nil
local malAb, trefferAb = 0, 0
local hGier, hNick, wGier, wNick, hilfeAb = 0, 0, 0, 0, 0
Z.trefferDa = false
Z.richtung = nil :: Vector3? -- so fliegt sie, wenn man jetzt loslässt (Blick und Hilfe zusammen)

-- Neu anfangen zu zielen
function Z.beginn()
	hGier, hNick, wGier, wNick, hilfeAb = 0, 0, 0, 0, 0
	zieleAb, trefferAb, malAb = 0, 0, 0
	jetztBahn = nil
	Z.trefferDa = false
	Z.richtung = nil
end
-- Nur rechnen: die Richtung für diesen Blick. hilfe = Controller oder Handy
function Z.zielen(dt: number, von: Vector3, blick: Vector3, g: W.Granate, hilfe: boolean): (Vector3, Bahn)
	local jetzt = os.clock()
	sammeln(jetzt)
	if hilfe and jetzt >= hilfeAb then
		hilfeAb = jetzt + (if Leistung.stufe <= 1 then 0.16 else 0.1)
		wGier, wNick = Z.hilfe(von, blick, g, rechnen(von, blick, g))
	elseif not hilfe then
		wGier, wNick = 0, 0
	end
	local k = 1 - math.exp(-9 * dt)
	hGier += (wGier - hGier) * k
	hNick += (wNick - hNick) * k
	local r = if hGier == 0 and hNick == 0 then blick.Unit else gedreht(blick, hGier, hNick)
	Z.richtung = r
	-- Steht man still, ist die alte Bahn noch richtig. Türen gehen auf und zu: spätestens alle 0,3 s neu
	local b = jetztBahn
	local takt = if Leistung.stufe <= 1 then 0.045 else 0
	if not b or jetzt >= malAb and ((von - vonAlt).Magnitude > 0.01 or (r - rAlt).Magnitude > 0.0004 or jetzt >= malAb + 0.3) then
		b = rechnen(von, r, g)
		jetztBahn, vonAlt, rAlt, malAb = b, von, r, jetzt + takt
		Z.neu = true
	end
	return r, b :: Bahn
end
Z.neu = false
-- Zeichnen. hand = hier sitzt die Granate: Der Bogen beginnt dort und schwenkt auf die echte Bahn ein
function Z.zeigen(dt: number, b: Bahn, g: W.Granate, hand: Vector3?)
	bauen()
	local jetzt = os.clock()
	breite += (1 - breite) * (1 - math.exp(-16 * dt))
	if breite > 0.99 then breite = 1 end
	if Z.neu or not sichtbar then
		Z.neu = false
		ringRechnen(b, g)
		for i = 1, ringN do
			ringA[i].Position = orte[i]
		end
		trefferAb = math.min(trefferAb, jetzt + 0.05)
	end
	sichtbar = true
	local l = Z.stuecke(b)
	for i = 1, Z.STUECKE do
		local s, x = l[i], bogen[i]
		if not s then
			strich(x, false, 0, 0)
			continue
		end
		local von, a = s.von, s.a
		if i == 1 and hand then
			local weit = math.clamp((s.nach - s.von).Magnitude / 14, 0.25, 1) -- dicht vor einer Wand bleibt der Anfang näher am Auge
			local ab = (hand - von) * weit
			von += ab
			a += ab * 0.35
		end
		local v0, v1 = a - von, s.nach - s.b
		if v0.Magnitude < 0.01 or v1.Magnitude < 0.01 then
			strich(x, false, 0, 0)
			continue
		end
		achse(punktA[i * 2 - 1], von, v0)
		achse(punktA[i * 2], s.nach, v1)
		x.hell.CurveSize0, x.hell.CurveSize1 = v0.Magnitude, v1.Magnitude
		if x.dunkel then x.dunkel.CurveSize0, x.dunkel.CurveSize1 = v0.Magnitude, v1.Magnitude end
		local f = breite * (if i == 1 then 1 else 0.8)
		strich(x, true, dicke(von, b.l[1]) * f, dicke(s.nach, b.l[1]) * f)
	end
	if jetzt >= trefferAb then
		trefferAb = jetzt + 0.12
		Z.trefferDa = trifft(b.ende, g.r)
	end
	faerben(if Z.trefferDa then Z.TREFFER else g.farbe)
	-- Trifft er, wird der Ring auch dicker und atmet: Man sieht es ohne die Farbe
	local dick = breite * (if Z.trefferDa then 1.6 + 0.25 * math.sin(jetzt * 9) else 1)
	dick *= dicke(Z.boden, b.l[1]) * 1.25
	for i, s in ring do
		-- Zwischen Boden und Wand hinge das Stück schräg in der Luft: weglassen
		local n = i % ringN + 1
		local luecke = anWand[i] ~= anWand[n] and math.abs(orte[i].Y - orte[n].Y) > 1.5
		strich(s, not luecke, dick, dick)
	end
end
function Z.weg()
	if not sichtbar then return end
	sichtbar, breite = false, 0
	for _, s in bogen do strich(s, false, 0, 0) end
	for _, s in ring do strich(s, false, 0, 0) end
	if fleck then fleck.CFrame = WEG end
	jetztBahn = nil
end
function Z.sichtbar(): boolean return sichtbar end
-- Für die Prüfungen: gezeichnete Flugstücke, Ringstücke und alle Teile
function Z.zahlen(): (number, number, number)
	local a, b = 0, 0
	for _, s in bogen do if s.an then a += 1 end end
	for _, s in ring do if s.an then b += 1 end end
	return a, b, if halter then #halter:GetChildren() else 0
end

return Z
