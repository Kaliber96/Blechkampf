--!strict
-- Gestenwerk: macht aus der Haltung eines Emotes (Gestenhaltung.luau) die Stellung der Gelenke und blendet weich hinein, hinaus und von einem zum nächsten.
-- Regung.luau rechnet wie immer zuerst Stehen und Gehen; danach legt W.stellen das Emote darüber. Bewegt wird nur Motor6D.Transform, die Wurzel und mit ihr
-- die Trefferzonen bleiben stehen. Arme und Beine finden selbst an ihr Ziel: Ein Fuß am Boden bleibt dort, was die Hüfte auch tut.
-- Alles hängt nur an der Zeit seit dem Start, darum sieht es bei 30 und bei 144 Bildern gleich aus.
-- Lagen heißen hier D…: eine Verschiebung im Raum der Wurzel, die einen Körperteil aus der Ruhelage dorthin bringt, wo er gerade ist (Maße bei Größe 1).
local RS = game:GetService("ReplicatedStorage")
local Bau = require(RS.Shared.Bau)
local Haltung = require(script.Parent.Gestenhaltung)
local Effekt = require(script.Parent.Gesteneffekt)

local W = {}
W.DAUER = {} :: { [string]: number } -- so lange dauert ein Durchgang (Sekunden); Emotes mit „halt“ laufen weiter, bis man sich bewegt
for name, x in Haltung.LISTE do W.DAUER[name] = x.dauer end
W.WEG = 0.26 -- so lange blendet ein abgebrochenes Emote aus

local sin, cos, sqrt, exp, clamp, max, min = math.sin, math.cos, math.sqrt, math.exp, math.clamp, math.max, math.min
local V3, CF, WINKEL = Vector3.new, CFrame.new, CFrame.Angles
local NULL = CFrame.new()

-- Drehpunkte der Gelenke in Ruhe, von der Mitte der Wurzel aus (wie in Bau.luau)
local B = Bau.BEIN
local RU, BE, KO = V3(0, -0.55, 0), V3(0, B.huefte, 0), V3(0, 1.08, 0)
local SCHULTER, ELLBOGEN = V3(0.94, 0.62, 0), V3(1.1, -0.18, 0.16)
local OBER, UNTER = V3(0.16, -0.8, 0.16), V3(-0.06, 0.08, -0.76) -- Schulter → Ellbogen → Faust
local KNOECHEL = B.huefte - 2 * B.l
local GESTRECKT, WEICH_AB = 2 * B.l, 2 * B.l * 0.94
local FERSE, SPITZE, SOHLE = 0.3, 0.5, 0.345 -- Stiefel wie in Regung.luau
W.PUNKTE = { rumpf = RU, becken = BE, kopf = KO, schulter = SCHULTER, ellbogen = ELLBOGEN, huefte = V3(B.x, B.huefte, 0), knie = V3(B.x, B.huefte - B.l, 0), fuss = V3(B.x, KNOECHEL, 0) }

local function weich(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function seite(v: Vector3, x: number): Vector3 return V3(v.X * x, v.Y, v.Z) end
-- kleinste Drehung, die die Richtung a auf die Richtung b bringt (beide mit Länge 1)
local function schwenk(a: Vector3, b: Vector3): CFrame
	local achse = a:Cross(b)
	local s, c = achse.Magnitude, a:Dot(b)
	if s < 1e-5 then return if c > 0 then NULL else WINKEL(math.pi, 0, 0) end
	return CFrame.fromAxisAngle(achse / s, math.atan2(s, c))
end

-- ---------- Arm ----------
local AP, AQ = OBER.Y * UNTER.Y + OBER.Z * UNTER.Z, OBER.Z * UNTER.Y - OBER.Y * UNTER.Z
local AR, AW, AC = sqrt(AP * AP + AQ * AQ), math.atan2(AQ, AP), OBER.X * UNTER.X
local AL2 = OBER:Dot(OBER) + UNTER:Dot(UNTER)
W.ARMLANG = sqrt(AL2 + 2 * (AC + AR)) -- so weit reicht die Faust von der Schulter
-- Faust an die Stelle ziel (Raum der Brust), der Ellbogen zeigt nach pol. Gibt Drehung der Schulter und Beugung des Ellbogens.
-- sanft = 1: nie ganz durchgestreckt; 0: genau dorthin (Anfang und Ende eines Übergangs)
local function arm(x: number, ziel: Vector3, pol: Vector3, sanft: number): (CFrame, number)
	local weg = ziel - seite(SCHULTER, x)
	local weit = weg.Magnitude
	if weit < 0.05 then weg, weit = V3(0, -0.05, 0), 0.05 end
	-- fast gestreckt: weich an die volle Länge heran, sonst schnappt der Ellbogen durch
	local lang, ab = W.ARMLANG * 0.995, W.ARMLANG * 0.93
	local l = if weit > ab then lang - (lang - ab) * exp((ab - weit) / (lang - ab)) else max(weit, 0.42)
	if sanft < 1 then l = weit + (l - weit) * sanft end
	local w = AW + math.acos(clamp(((l * l - AL2) / 2 - AC) / AR, -1, 1))
	local a0 = seite(OBER, x)
	local v = a0 + WINKEL(w, 0, 0) * seite(UNTER, x)
	-- Ruhelage: v zeigt zur Faust, e quer dazu zum Ellbogen. Dasselbe Paar am Ziel; die Drehung dazwischen ist gesucht
	local v1 = v.Unit
	local e1 = (a0 - v1 * a0:Dot(v1)).Unit
	local v2 = weg / weit
	local p = pol / max(1e-3, pol.Magnitude)
	local e2 = p - v2 * p:Dot(v2)
	local quer = e2.Magnitude
	if quer < 0.6 then
		-- Die Faust ist fast da, wohin der Ellbogen zeigen soll: Er weicht nach außen und hinten aus, statt auf die andere Seite zu springen
		local q = V3(0.7 * x, -0.3, 0.65)
		q -= v2 * q:Dot(v2)
		e2 += q * (0.9 * (1 - quer / 0.6) ^ 2)
	end
	e2 = if e2.Magnitude < 1e-3 then V3(0, 0, 1) else e2.Unit
	return CFrame.fromMatrix(Vector3.zero, v2, e2, v2:Cross(e2)) * CFrame.fromMatrix(Vector3.zero, v1, e1, v1:Cross(e1)):Inverse(), w
end

-- ---------- Bein ----------
-- Von der Lage der Hüfte und des Fußes zu den drei Gelenken. aussen: So weit zeigt das Knie zur Seite (Bogenmaß)
local function bein(x: number, be: CFrame, fu: CFrame, aussen: number, sanft: number): (CFrame, CFrame, CFrame)
	local hp, fp = V3(B.x * x, B.huefte, 0), V3(B.x * x, KNOECHEL, 0)
	local v = be:PointToObjectSpace(fu * fp) - hp
	local weit = max(0.24, v.Magnitude)
	local l = if weit > WEICH_AB then GESTRECKT - (GESTRECKT - WEICH_AB) * exp((WEICH_AB - weit) / (GESTRECKT - WEICH_AB)) else weit
	if sanft < 1 then l = weit + (l - weit) * sanft end
	local beuge = math.acos(clamp(l / GESTRECKT, 0, 1))
	local huefte = schwenk(V3(0, -1, 0), v / max(1e-3, v.Magnitude)) * WINKEL(0, -aussen * x, 0) * WINKEL(beuge, 0, 0)
	local knie = WINKEL(-2 * beuge, 0, 0)
	return huefte, knie, (be.Rotation * huefte * knie):Inverse() * fu.Rotation
end

-- ---------- Haltung → Lagen ----------
export type Lagen = { be: CFrame, ru: CFrame, ko: CFrame, an: CFrame, aR: CFrame, aL: CFrame, eR: number, eL: number, fR: CFrame, fL: CFrame, kR: number, kL: number, ganz: CFrame, sanft: number, welle: boolean }
local function drehung(n: number, g: number, r: number): CFrame return WINKEL(0, g, 0) * WINKEL(n, 0, 0) * WINKEL(0, 0, r) end
local function um(p: Vector3, d: CFrame): CFrame return CF(p) * d * CF(-p) end

local function fussLage(x: number, f: Haltung.Fuss): CFrame
	local g, k = -x * f.g, f.k
	local ck, sk = cos(k), sin(k)
	local vor, auf = 0, 0
	if k > 0 then vor, auf = SPITZE - SPITZE * ck + SOHLE * sk, SPITZE * sk + SOHLE * ck - SOHLE else vor, auf = FERSE * ck + SOHLE * sk - FERSE, -FERSE * sk + SOHLE * ck - SOHLE end
	local p = V3(f.a * x - sin(g) * vor, KNOECHEL + f.h + auf, f.z - cos(g) * vor)
	return CF(p) * WINKEL(0, g, 0) * WINKEL(-k, 0, 0) * WINKEL(0, 0, -f.q * x) * CF(-B.x * x, -KNOECHEL, 0)
end
-- Zwischen zwei Lagen dreht der Fuß um den Knöchel: Spitze und Ferse dürfen dabei nicht tiefer kommen als in beiden Lagen selbst
local function tief(x: number, d: CFrame): number
	return min((d * V3(B.x * x, KNOECHEL - SOHLE, -SPITZE)).Y, (d * V3(B.x * x, KNOECHEL - SOHLE, FERSE)).Y)
end
local function fussZwischen(x: number, a: CFrame, b: CFrame, k: number): CFrame
	local c = a:Lerp(b, k)
	return c + V3(0, max(0, min(tief(x, a), tief(x, b)) - tief(x, c)), 0)
end
-- w = 1: Der Fuß steht auf dem Boden, auch wenn sich der ganze Körper schon dreht oder kippt
local function fussOrt(x: number, f: Haltung.Fuss, ganz: CFrame): CFrame
	local l = fussLage(x, f)
	if f.w <= 0 then return ganz * l end
	return if f.w >= 1 then l else fussZwischen(x, ganz * l, l, f.w)
end
local function armLage(x: number, a: Haltung.Arm, ganz: CFrame, ru: CFrame, frei: Haltung.Frei?): (CFrame, number)
	local d: CFrame, e
	if a.direkt then
		d, e = a.direkt :: CFrame, a.e
	else
		local ziel = V3(a.a * x, a.y, a.z)
		if a.w > 0 then ziel = ziel:Lerp(ru:PointToObjectSpace(ziel), a.w) end -- w = 1: Die Stelle gilt im Raum der Wurzel (Boden), nicht an der Brust
		if a.b > 0 then
			-- Schwung von unten nach oben: außen vor der Schulter herum statt mitten hindurch
			local eng = 1.1 - (ziel - seite(SCHULTER, x)).Magnitude
			if eng > 0 then ziel += V3(0.85 * x, 0, -0.5) * (eng * a.b) end
		end
		d, e = arm(x, ziel, V3(a.pa * x, a.py, a.pz), 1)
	end
	if frei and frei.w > 0 then
		local s = seite(SCHULTER, x)
		local lose = CF(-s) * ru:Inverse() * ganz * CF(frei.x, frei.y, frei.z) * drehung(frei.n, frei.g, frei.r)
		d = if frei.w >= 1 then lose else d:Lerp(lose, frei.w)
	end
	return d, e
end
-- Alle Lagen eines Körpers in der Haltung P
function W.lagen(P: Haltung.Haltung): Lagen
	local ganz = CF(P.x, P.y + P.p, P.z) * drehung(P.n, P.g, P.r) * CF(0, -P.p, 0)
	local be = ganz * CF(P.hx, P.hy, P.hz) * um(BE, drehung(P.hn, P.hg, P.hr))
	local ru = be * um(RU, drehung(P.rn, P.rg, P.rr))
	local fr, fk = P.freiR, P.freiK
	if fr and fr.w > 0 then
		local lose = ganz * CF(fr.x, fr.y, fr.z) * drehung(fr.n, fr.g, fr.r)
		ru = if fr.w >= 1 then lose else ru:Lerp(lose, fr.w)
	end
	local ko = drehung(P.kn, P.kg, P.kr)
	if fk and fk.w > 0 then
		local mitte = V3(0, 0.34, 0) -- der Kopf rollt um seine eigene Mitte
		local lose = CF(-KO) * ru:Inverse() * ganz * CF(fk.x, fk.y, fk.z) * drehung(fk.n, fk.g, fk.r) * CF(-mitte)
		ko = if fk.w >= 1 then lose else ko:Lerp(lose, fk.w)
	end
	local aR, eR = armLage(1, P.aR, ganz, ru, P.freiA)
	local aL, eL = armLage(-1, P.aL, ganz, ru, P.freiB)
	return { be = be, ru = ru, ko = ko, an = WINKEL(P.an, 0, P.ar), aR = aR, aL = aL, eR = eR, eL = eL, fR = fussOrt(1, P.fR, ganz), fL = fussOrt(-1, P.fL, ganz), kR = P.fR.kn, kL = P.fL.kn, ganz = ganz, sanft = 1, welle = P.aR.direkt ~= nil or P.aL.direkt ~= nil }
end
-- Lage jedes Körperteils (Raum der Wurzel), für Effekte, die Bilder in der Leiste und die Prüfungen
export type Glieder = { [string]: CFrame }
function W.glieder(l: Lagen): Glieder
	local g: Glieder = { ganz = l.ganz, becken = l.be, rumpf = l.ru, kopf = l.ru * um(KO, l.ko) }
	for _, x in { 1, -1 } do
		local n = if x == 1 then "R" else "L"
		local a, e, f, k = if x == 1 then l.aR else l.aL, if x == 1 then l.eR else l.eL, if x == 1 then l.fR else l.fL, if x == 1 then l.kR else l.kL
		local oa = l.ru * um(seite(SCHULTER, x), a)
		g["oberarm" .. n] = oa
		g["arm" .. n] = oa * um(seite(ELLBOGEN, x), WINKEL(e, 0, 0))
		local h, kn, ft = bein(x, l.be, f, k, l.sanft)
		local os = l.be * um(V3(B.x * x, B.huefte, 0), h)
		local us = os * um(V3(B.x * x, B.huefte - B.l, 0), kn)
		g["schenkel" .. n], g["bein" .. n], g["fuss" .. n] = os, us, us * um(V3(B.x * x, KNOECHEL, 0), ft)
	end
	return g
end

-- ---------- Ein laufendes Emote ----------
type Lauf = { name: string, x: Haltung.Emote, seit: number, los: boolean, von: Lagen?, vonAb: number, weg: number?, fest: boolean, jetzt: Lagen?, zuletzt: number, effekt: any, waffe: { BasePart }? }
local laeufe: { [any]: Lauf } = setmetatable({}, { __mode = "k" }) :: any
local P, P2 = Haltung.neu(), Haltung.neu()

-- Die Stellung, die Regung.luau gerade gerechnet hat (Stehen, Gehen), als Lagen
local function grund(g: { [string]: Motor6D }, s: number): Lagen
	local function gelenk(name: string, p: Vector3, x: number?): CFrame
		local t = g[name].Transform
		local q = if x then seite(p, x) else p
		return CF(q + t.Position / s) * t.Rotation * CF(-q)
	end
	local function winkel(name: string): number
		local t = g[name]
		if not t then return 0 end
		local u = t.Transform.UpVector
		return math.atan2(u.Z, u.Y)
	end
	local be = gelenk("G_Becken", BE)
	local hp, kp, fp = W.PUNKTE.huefte, W.PUNKTE.knie, W.PUNKTE.fuss
	local function fuss(n: string, x: number): CFrame return be * gelenk("G_Bein" .. n, hp, x) * gelenk("G_Knie" .. n, kp, x) * gelenk("G_Fuss" .. n, fp, x) end
	local antenne = g.G_Antenne :: Motor6D?
	return { be = be, ru = gelenk("G_Rumpf", RU), ko = g.G_Kopf.Transform - g.G_Kopf.Transform.Position * (1 - 1 / s), an = if antenne then antenne.Transform else NULL,
		aR = g.G_ArmR.Transform - g.G_ArmR.Transform.Position * (1 - 1 / s), aL = g.G_ArmL.Transform - g.G_ArmL.Transform.Position * (1 - 1 / s), eR = winkel("G_EllbogenR"), eL = winkel("G_EllbogenL"),
		fR = fuss("R", 1), fL = fuss("L", -1), kR = 0, kL = 0, ganz = NULL, sanft = 0, welle = false }
end
-- Füße setzen beim Übergang über, statt zu rutschen: erst der rechte, dann der linke
local function fussMisch(x: number, a: CFrame, b: CFrame, k: number, ab: number): CFrame
	local u = clamp((k - ab) / 0.6, 0, 1)
	local fp = seite(W.PUNKTE.fuss, x)
	local p, q = a * fp, b * fp
	local weit = V3(q.X - p.X, 0, q.Z - p.Z).Magnitude
	return fussZwischen(x, a, b, weich(u)) + V3(0, sin(math.pi * u) * min(0.22, max(0, weit - 0.04) * 0.6), 0)
end
-- Arme gehen beim Übergang mit Faust und Ellbogen hinüber und dabei außen vor dem Körper herum (nur zu drehen kippte um, wenn die Faust von ganz oben nach unten muss)
local function armMisch(x: number, a: CFrame, ea: number, b: CFrame, eb: number, k: number): (CFrame, number)
	local ell, s = seite(OBER, x), seite(SCHULTER, x)
	local unten = seite(UNTER, x)
	local pa, pb = a.Rotation * ell, b.Rotation * ell
	local va, vb = pa + a.Rotation * WINKEL(ea, 0, 0) * unten, pb + b.Rotation * WINKEL(eb, 0, 0) * unten
	local bogen = 4 * k * (1 - k)
	local ziel = va:Lerp(vb, k)
	ziel += V3(0.85 * x, 0, -0.5) * (max(0, 1.1 - ziel.Magnitude) * bogen)
	-- wohin der Ellbogen aus der Linie Schulter – Faust heraussteht
	local na, nb = va.Unit, vb.Unit
	local qa, qb = pa - na * pa:Dot(na), pb - nb * pb:Dot(nb)
	local pol = qa.Unit:Lerp(qb.Unit, k) + V3(0.7 * x, -0.3, 0.5) * (bogen * 0.5)
	local d, e = arm(x, ziel + s, pol, 0)
	return d + a.Position:Lerp(b.Position, k), e
end
local function misch(a: Lagen, b: Lagen, u: number): Lagen
	local k = weich(u)
	local be = a.be:Lerp(b.be, k)
	local sanft = a.sanft + (b.sanft - a.sanft) * k
	local aR, eR, aL, eL
	local welle = a.welle or b.welle
	if welle then
		-- gestreckte Arme, deren Ellbogen nach beiden Seiten knickt: einfach drehen
		aR, eR, aL, eL = a.aR:Lerp(b.aR, k), a.eR + (b.eR - a.eR) * k, a.aL:Lerp(b.aL, k), a.eL + (b.eL - a.eL) * k
	else
		aR, eR = armMisch(1, a.aR, a.eR, b.aR, b.eR, k)
		aL, eL = armMisch(-1, a.aL, a.eL, b.aL, b.eL, k)
	end
	local fR, fL = fussMisch(1, a.fR, b.fR, u, 0), fussMisch(-1, a.fL, b.fL, u, 0.4)
	-- Liegt, fliegt, steht er kopf oder verkehrt herum, gehen die Beine mit dem Becken herum; quer durch den Raum kämen die Füße durch die Hüfte
	local spur = a.be.RightVector:Dot(b.be.RightVector) + a.be.UpVector:Dot(b.be.UpVector) + a.be.LookVector:Dot(b.be.LookVector)
	local schraeg = max(math.acos(clamp((spur - 1) / 2, -1, 1)) - 0.5, (a.be.Position - b.be.Position).Magnitude - 0.7)
	if schraeg > 0 then
		local w = weich(schraeg / 0.5)
		fR = fR:Lerp(be * (a.be:Inverse() * a.fR):Lerp(b.be:Inverse() * b.fR, k), w)
		fL = fL:Lerp(be * (a.be:Inverse() * a.fL):Lerp(b.be:Inverse() * b.fL, k), w)
	end
	return { be = be, ru = be * (a.be:Inverse() * a.ru):Lerp(b.be:Inverse() * b.ru, k), ko = a.ko:Lerp(b.ko, k), an = a.an:Lerp(b.an, k), aR = aR, aL = aL, eR = eR, eL = eL,
		fR = fR, fL = fL, kR = a.kR + (b.kR - a.kR) * k, kL = a.kL + (b.kL - a.kL) * k, ganz = a.ganz:Lerp(b.ganz, k), sanft = sanft, welle = welle }
end
local function schreiben(g: { [string]: Motor6D }, l: Lagen, s: number)
	local function setzen(name: string, t: CFrame)
		local j = g[name]
		if j then j.Transform = if s == 1 then t else t + t.Position * (s - 1) end
	end
	setzen("G_Becken", CF(-BE) * l.be * CF(BE))
	setzen("G_Rumpf", CF(-RU) * l.ru * CF(RU))
	setzen("G_Kopf", l.ko)
	setzen("G_Antenne", l.an)
	setzen("G_ArmR", l.aR)
	setzen("G_ArmL", l.aL)
	setzen("G_EllbogenR", WINKEL(l.eR, 0, 0))
	setzen("G_EllbogenL", WINKEL(l.eL, 0, 0))
	for _, x in { 1, -1 } do
		local n = if x == 1 then "R" else "L"
		local h, k, f = bein(x, l.be, if x == 1 then l.fR else l.fL, if x == 1 then l.kR else l.kL, l.sanft)
		setzen("G_Bein" .. n, h)
		setzen("G_Knie" .. n, k)
		setzen("G_Fuss" .. n, f)
	end
end
-- Haltung zur Sekunde s. Die Antenne hängt dem Kopf einen Augenblick nach
function W.haltung(name: string, s: number): Haltung.Haltung?
	local x = Haltung.LISTE[name]
	if not x then return nil end
	Haltung.ruhe(P)
	x.f(P, s)
	Haltung.ruhe(P2)
	x.f(P2, max(0, s - 0.06))
	local function hoch(q: Haltung.Haltung): Vector3
		local d = drehung(q.n, q.g, q.r) * drehung(q.hn, q.hg, q.hr) * drehung(q.rn, q.rg, q.rr) * drehung(q.kn, q.kg, q.kr)
		return d.UpVector
	end
	local a, b = hoch(P), hoch(P2)
	local kopf = drehung(P.n, P.g, P.r) * drehung(P.hn, P.hg, P.hr) * drehung(P.rn, P.rg, P.rr) * drehung(P.kn, P.kg, P.kr)
	local d = kopf:VectorToObjectSpace(b - a)
	P.an += clamp(d.Z * 1.5, -0.6, 0.6)
	P.ar += clamp(-d.X * 1.5, -0.6, 0.6)
	return P
end

local function waffeZeigen(l: Lauf, r: any, da: boolean)
	-- Mit der Waffe in der Hand geht kein Kopfstand: Sie ist so lange weggesteckt (nur im eigenen Bild)
	if da then
		for _, t in l.waffe or {} do t.LocalTransparencyModifier = 0 end
		l.waffe = nil
	elseif not l.waffe then
		local m = r.figur:FindFirstChild("Waffe")
		local liste: { BasePart } = {}
		for _, t in if m then m:GetDescendants() else {} do
			if t:IsA("BasePart") and t.LocalTransparencyModifier == 0 then
				t.LocalTransparencyModifier = 1
				table.insert(liste, t)
			end
		end
		l.waffe = liste
	end
end

function W.laeuft(r: any): boolean return laeufe[r] ~= nil end
-- Emote anfangen (r = Eintrag aus Regung.luau). fest = bleibt auf seinem Platz (Siegertreppchen, Bilder im Menü).
-- false = gibt es nicht oder geht mit der Waffe in der Hand nicht so schön wie die alte Fassung
function W.start(r: any, name: string, t: number, fest: boolean?): boolean
	local x = Haltung.LISTE[name]
	local g = r.g
	if not x or r.waffe and (name == "winken" or name == "jubel") then return false end
	if not (g.G_Rumpf and g.G_Becken and g.G_Kopf and g.G_ArmR and g.G_ArmL and g.G_BeinR and g.G_BeinL and g.G_KnieR and g.G_KnieL and g.G_FussR and g.G_FussL) then return false end
	local alt = laeufe[r]
	if alt and alt.effekt then Effekt.ende(alt.effekt) end
	laeufe[r] = { name = name, x = x, seit = t, los = false, von = if alt then alt.jetzt else nil, vonAb = t, weg = nil, fest = fest == true, jetzt = nil, zuletzt = -1, effekt = nil, waffe = if alt then alt.waffe else nil }
	r.geste, r.gesteSeit, r.gesteWeg, r.gesteNach = name, t, nil, nil
	r.gesteAb = t + x.dauer + 4 + math.random() * 9 -- danach wieder von selbst winken oder sich strecken
	return true
end
local function fertig(r: any, l: Lauf)
	if l.effekt then Effekt.ende(l.effekt) end
	if l.waffe then waffeZeigen(l, r, true) end
	laeufe[r] = nil
end

-- Nach Stehen und Gehen: Emote darüberlegen. true = gerade zu Ende gegangen
function W.stellen(r: any, t: number, tempo: number): boolean
	local l = laeufe[r]
	if not l then return false end
	local x, g = l.x, r.g
	-- noch im Laufen gedrückt: Es beginnt erst, wenn man steht
	if not l.los then
		if tempo > 2 and not r.gesteWeg then
			l.seit, l.vonAb = t, t
			return false
		end
		l.los = true
	end
	local s = t - l.seit
	if s < 0 then l.seit, s = t, 0 end
	if r.gesteWeg and not l.weg then
		-- abgebrochen: von genau dieser Stellung aus zurück zum Stehen oder Laufen
		l.weg, l.von = t, l.jetzt
		if l.effekt then
			Effekt.ende(l.effekt)
			l.effekt = nil
		end
		if not l.jetzt then
			fertig(r, l)
			return true
		end
	end
	local basis = grund(g, r.s)
	local weg = l.weg
	if weg then
		local u = (t - weg) / W.WEG
		if u >= 1 then
			fertig(r, l)
			return true
		end
		schreiben(g, misch(l.von :: Lagen, basis, max(0, u)), r.s)
		return false
	end
	local ende = if x.halt then math.huge else x.dauer
	if s >= ende then
		fertig(r, l)
		return true
	end
	if r.waffe then waffeZeigen(l, r, false) end
	local h = W.haltung(l.name, s) :: Haltung.Haltung
	if l.fest then
		-- auf der Stufe des Treppchens und im Bild: nicht herunterlaufen und nicht oben hinaus
		if x.geht then h.x, h.z = 0, 0 end
		if h.y > 3.7 then h.y = 3.7 + (h.y - 3.7) * 0.2 end
	end
	local ziel = W.lagen(h)
	local aus = (s - (ende - x.aus)) / x.aus
	if aus > 0 then
		ziel = misch(ziel, basis, aus)
	else
		local u = (t - l.vonAb) / x.ein
		if u < 1 then ziel = misch(l.von or basis, ziel, max(0, u)) elseif l.von then l.von = nil end
	end
	l.jetzt = ziel
	schreiben(g, ziel, r.s)
	-- Augen zu (schlafen, leerer Akku): Regung.luau macht sie danach von selbst wieder auf
	if h.auge < 0.5 then
		if not r.blinkt then
			r.blinkt = true
			for _, a in r.augen do a.Transparency = 1 end
		end
		r.blinkAb = t + 0.04
	elseif r.blinkt and r.blinkAb > t + 0.02 and s > 0.1 then
		r.blinkAb = min(r.blinkAb, t + 0.1)
	end
	l.effekt = Effekt.bild(l.effekt, r, x, s, l.zuletzt, ziel, W.glieder)
	l.zuletzt = s
	return false
end
-- Figur weg (Roboter zerstört, Lobby verlassen)
function W.vergessen(r: any)
	local l = laeufe[r]
	if l then fertig(r, l) end
end

return W
