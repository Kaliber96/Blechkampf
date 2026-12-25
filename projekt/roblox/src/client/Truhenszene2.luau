--!strict
-- Besondere Filmteile der SELTENEN Truhe (Stufe 2, Große Kiste): ein Tresorraum mit Schließfächern und einer großen runden Tür. Das Handrad am Schloss
-- dreht hin und her wie an einem Tresor, die Tür hinten dreht mit, rund ums Podest geht ein Licht nach dem anderen an. Dann schraubt sich das Schloss
-- heraus und rollt davon. Zum Schluss zerlegt sich die Truhe in einem ruhigen Wirbel.
-- Zeiten, Farben und Töne: Truhen.luau, Eintrag „selten“ (eigene Werte dort unter „eigen“). Was hier stehen darf, erklärt Truhenhilfe.luau („Szene“).
local RS = game:GetService("ReplicatedStorage")
local Truhen = require(RS.Shared.Truhen)
local Truhenbau = require(RS.Shared.Truhenbau)
local H = require(script.Parent.Truhenhilfe)

local sin, cos, clamp, floor, PI = math.sin, math.cos, math.clamp, math.floor, math.pi
local V, CF, W = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local WALZE, KUGEL, KEIL = Enum.PartType.Cylinder, Enum.PartType.Ball, Enum.PartType.Wedge
local LIEGT, ACHSE_Z = W(0, 0, PI / 2), W(0, PI / 2, 0)
local WEISS, SCHWARZ = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local WAND_R, WAND_H, BODEN = 17, 17, -0.6
local LICHTER = 12 -- Lichter rund ums Podest
local TOR = CF(0, 5.7, -15.4) -- Mitte der großen Tresortür
local teil = H.teil

local S: H.Szene = {}

-- ---------- Der Tresorraum ----------
function S.raum(b: H.Lauf)
	local f, st, stufe = b.ordner :: Folder, b.st, b.stufe
	local F = st.farben
	local wand, boden = F.wand, F.boden
	teil(f, "Boden", V(1, 2 * WAND_R + 3, 2 * WAND_R + 3), CF(0, BODEN - 0.5, 0) * LIEGT, boden, M.SmoothPlastic, WALZE).Reflectance = 0.08
	teil(f, "Decke", V(1, 2 * WAND_R + 3, 2 * WAND_R + 3), CF(0, WAND_H, 0) * LIEGT, wand:Lerp(SCHWARZ, 0.5), M.SmoothPlastic, WALZE).CastShadow = true
	for i = 0, 7 do teil(f, "Wand", V(14.4, WAND_H + 1, 1), W(0, i * PI / 4, 0) * CF(0, WAND_H / 2 - 0.5, WAND_R + 0.5), wand, M.Metal).CastShadow = true end
	if stufe >= 3 then
		for i = 0, 3 do teil(f, "Fuge", V(0.06, 0.02, 32), W(0, i * PI / 4 + PI / 8, 0) * CF(0, BODEN + 0.01, 0), boden:Lerp(SCHWARZ, 0.45), M.Metal) end
	end
	-- Podest: zwei Stufen aus Stahl, dazwischen der Ring mit den zwölf Lichtern
	teil(f, "Stufe", V(0.3, 13, 13), CF(0, BODEN + 0.15, 0) * LIEGT, boden:Lerp(WEISS, 0.1), M.Metal, WALZE)
	teil(f, "Ring", V(0.22, 9.9, 9.9), CF(0, -0.2, 0) * LIEGT, F.silber, M.Metal, WALZE)
	teil(f, "Podest", V(0.3, 9.6, 9.6), CF(0, -0.15, 0) * LIEGT, boden:Lerp(WEISS, 0.1), M.Metal, WALZE)
	if stufe >= 2 then
		teil(f, "Einlage", V(0.02, 8.3, 8.3), CF(0, 0, 0) * LIEGT, F.tief, M.Neon, WALZE)
		teil(f, "Platte", V(0.04, 8.16, 8.16), CF(0, 0, 0) * LIEGT, boden, M.DiamondPlate, WALZE)
	end
	local lichter = {}
	for i = 1, LICHTER do
		-- das erste vorn, dann im Uhrzeigersinn
		lichter[i] = teil(f, "Zaehler", V(1.5, 0.1, 0.34), W(0, -(i - 1) * 2 * PI / LICHTER, 0) * CF(0, BODEN + 0.33, 5.7), F.tief:Lerp(SCHWARZ, 0.72), M.Neon)
	end
	b.eigen.lichter, b.eigen.an, b.eigen.anFarbe = lichter, 0, F.licht

	-- Große Tresortür: Rahmen, Lichtkranz (nimmt die Farbe der Seltenheit an), Türblatt, Bolzen, Handrad
	teil(f, "Torrahmen", V(0.5, 15.4, 15.4), TOR * ACHSE_Z, F.stein:Lerp(SCHWARZ, 0.35), M.Metal, WALZE)
	b.halo = teil(f, "Kranz", V(0.5, 13.7, 13.7), TOR * CF(0, 0, 0.06) * ACHSE_Z, F.tief, M.Neon, WALZE)
	teil(f, "Kranzscheibe", V(0.6, 13.0, 13.0), TOR * CF(0, 0, 0.1) * ACHSE_Z, wand:Lerp(SCHWARZ, 0.2), M.Metal, WALZE)
	teil(f, "Torblatt", V(0.7, 9.4, 9.4), TOR * CF(0, 0, 0.14) * ACHSE_Z, wand:Lerp(WEISS, 0.05), M.Metal, WALZE)
	local rad, bolzen = {}, {}
	local function amRad(g: Vector3, c: CFrame, farbe: Color3, mat: Enum.Material, form: Enum.PartType?) table.insert(rad, { teil = teil(f, "Torrad", g, TOR * c, farbe, mat, form), lage = c }) end
	local dunkel = F.stein:Lerp(SCHWARZ, 0.42)
	for k = 0, 2 do amRad(V(8, 0.34, 0.34), W(0, 0, k * PI / 3) * CF(0, 0, 0.75), dunkel, M.Metal, WALZE) end
	for k = 0, 5 do
		local d = W(0, 0, k * PI / 3)
		if stufe >= 3 then amRad(V(0.72, 0.72, 0.72), d * CF(4.1, 0, 0.75), dunkel:Lerp(WEISS, 0.12), M.Metal, KUGEL) end
	end
	amRad(V(1.2, 2.2, 2.2), CF(0, 0, 0.5) * ACHSE_Z, dunkel, M.Metal, WALZE)
	if stufe >= 2 then
		for k = 0, 5 do
			local c = W(0, 0, (k + 0.5) * PI / 3) * CF(5.9, 0, 0.45)
			table.insert(bolzen, { teil = teil(f, "Torbolzen", V(1.7, 0.62, 0.62), TOR * c, F.stein:Lerp(SCHWARZ, 0.15), M.Metal, WALZE), lage = c })
		end
	end
	b.eigen.rad, b.eigen.bolzen, b.eigen.radWar, b.eigen.riegelWar = rad, bolzen, 0, 0

	-- Schließfächer links und rechts, davor Pfeiler mit Lichtstreifen
	local spalten, reihen = 2, if stufe >= 2 then 3 else 0
	for _, s in { -1, 1 } do
		local c = W(0, -s * PI / 4, 0) * CF(0, 0, -16.9)
		if reihen > 0 then teil(f, "Fachwand", V(10.6, 11.4, 0.2), c * CF(0, 6.1, 0), wand:Lerp(SCHWARZ, 0.5), M.Metal) end
		local bx, by = 10.2 / spalten, 11 / math.max(1, reihen)
		for x = 1, spalten do
			for y = 1, reihen do
				local o = c * CF((x - (spalten + 1) / 2) * bx, 0.6 + (y - 0.5) * by, 0.16)
				local ton = ((x * 7 + y * 5 + (if s > 0 then 3 else 0)) % 4) * 0.05
				teil(f, "Fach", V(bx - 0.24, by - 0.24, 0.24), o, F.stahl2:Lerp(wand, 0.45 + ton), M.Metal)
				if stufe >= 3 and (x - 1.5) * s < 0 then teil(f, "Knauf", V(0.2, 0.46, 0.46), o * CF(bx * 0.3, 0, 0.18) * ACHSE_Z, F.silber:Lerp(SCHWARZ, 0.25), M.Metal, WALZE) end
				if (x + y * 2) % 5 == 0 then teil(f, "Lampe", V(bx * 0.34, 0.12, 0.1), o * CF(-bx * 0.18, by * 0.26, 0.14), F.licht, M.Neon) end
			end
		end
		local p = W(0, PI - s * 0.56, 0) * CF(0, 0, 13.8)
		teil(f, "Pfeiler", V(1.5, WAND_H, 1.2), p * CF(0, WAND_H / 2 + BODEN, 0), F.stein:Lerp(SCHWARZ, 0.45), M.Metal)
		teil(f, "Streifen", V(0.2, WAND_H, 0.12), p * CF(0, WAND_H / 2 + BODEN, -0.62), F.licht, M.Neon)
		if stufe >= 2 then
			teil(f, "Pfeilerring", V(1.9, 0.7, 1.6), p * CF(0, BODEN + 0.3, 0), F.stein:Lerp(SCHWARZ, 0.2), M.Metal)
		end
	end
end

-- ---------- Ablauf ----------
type Dreh = { ab: number, bis: number, grad: number }
-- Drehung des Handrads zur Filmzeit t (Bogenmaß) und wie viele Drehungen schon eingerastet sind (0 bis Zahl der Drehungen, mit Bruchteil)
local function drehung(b: H.Lauf, t: number): (number, number)
	local w, fertig = 0, 0
	local e = b.st.eigen :: any
	local sp = b.ab.spannung
	for _, d in e.drehungen :: { Dreh } do
		local k = H.weich((t - sp - d.ab * b.sek.spannung) / ((d.bis - d.ab) * b.sek.spannung))
		w += math.rad(d.grad) * k
		fertig += k
	end
	-- der letzte Ruck, dann schraubt es sich heraus
	local s = (t - b.ab.schloss) / b.sek.schloss
	if s > 0 then w += math.rad(e.schluss) * H.aus(s / 0.42) end
	return -w, fertig
end
function S.planen(b: H.Lauf, am: (number, () -> ()) -> ())
	local e = b.st.eigen :: any
	local ab, sek = b.ab, b.sek
	for i, d in e.drehungen :: { Dreh } do
		am(ab.spannung + d.ab * sek.spannung, function() H.klang(b, "drehen", 0.9 + 0.12 * i) end)
		am(ab.spannung + (d.bis - 0.04) * sek.spannung, function()
			H.klang(b, "raste", 0.9 + 0.1 * i)
			H.spruehen(b, "schlossfunken", 0.2)
		end)
	end
	am(ab.schloss + sek.schloss * 0.45 + 0.36, function() H.klang(b, "rollen") end)
	am(ab.abschluss, function() H.klang(b, "wirbel") end)
end

function S.lage(b: H.Lauf, t: number, c: CFrame, lage: Truhenbau.Lage): (CFrame, Truhenbau.Lage)
	local ab, sek, form = b.ab, b.sek, b.form
	local mitte = form.schloss.Position
	local w, fertig = drehung(b, t)
	local n = #(b.st.eigen :: any).drehungen
	local s = (t - ab.schloss) / sek.schloss
	-- Die Riegel fahren mit jeder Drehung ein Stück zurück, zum Schluss ganz
	lage.riegel = 0.55 * fertig / n + 0.45 * H.aus(clamp(s / 0.42, 0, 1))
	local r = t - ab.schloss - sek.schloss * 0.45
	local schloss = CF()
	if r > 0 then
		local x, y, z, flach, roll = 0, 0, 0.5 * H.aus(r / 0.14), 0, 0
		local fuss = -(mitte.Y - 0.72)
		if r > 0.12 then
			local u = math.min(1, (r - 0.12) / 0.22)
			y = fuss * u * u
		end
		if r > 0.34 then
			-- steht auf der Kante, rollt nach rechts davon und kippt auf den Rücken
			local k = math.min(1, (r - 0.34) / 0.4)
			local e = 1 - (1 - k) * (1 - k)
			x, z, roll = 1.75 * e, z + 0.75 * e, -1.75 * e / 0.72
			y = fuss + 0.1 * math.abs(sin(math.min(1, k * 2) * PI))
			local f = clamp((r - 0.5) / 0.24, 0, 1)
			flach = f * f
			y = y + (form.schlossTief - fuss) * flach
			z += 0.3 * flach
		end
		schloss = CF(mitte + V(x, y, z)) * W(-PI / 2 * flach, 0, 0) * W(0, 0, roll - 1.4 * H.aus(r / 0.34)) * CF(-mitte)
		-- es liegt auf dem Podest, nicht auf der Truhe: Nickt sie, bleibt es liegen
		schloss = schloss:Lerp(c:Inverse() * CF(Truhen.ORT) * schloss, math.min(1, r / 0.34))
	elseif t < ab.schloss and t > ab.spannung then
		-- während sich das Rad dreht, zittert das Schloss kaum sichtbar
		schloss = CF(0, 0.008 * sin(w * 9), 0)
	end
	lage.schloss = schloss
	lage.eigen = { rad = schloss * CF(mitte) * W(0, 0, w) * CF(-mitte) }
	return c, lage
end

local function faerbeLicht(b: H.Lauf, an: number)
	local e, F = b.eigen, b.st.farben
	for i, p in e.lichter :: { Part } do p.Color = if i <= an then e.anFarbe:Lerp(WEISS, 0.18) else F.tief:Lerp(SCHWARZ, 0.72) end
end
function S.bild(b: H.Lauf, t: number, _dt: number)
	local e, ab, sek = b.eigen, b.ab, b.sek
	local w, fertig = drehung(b, t)
	local n = #(b.st.eigen :: any).drehungen
	local s = (t - ab.schloss) / sek.schloss
	-- Tresortür: das große Rad dreht langsamer mit, zum Schluss ziehen sich ihre Bolzen zurück
	if math.abs(w - e.radWar) > 0.002 then
		e.radWar = w
		local c = CF(Truhen.ORT) * TOR * W(0, 0, w * 0.5)
		for _, x in e.rad do x.teil.CFrame = c * x.lage end
	end
	local zu = H.weich((s - 0.1) / 0.9)
	if math.abs(zu - e.riegelWar) > 0.002 then
		e.riegelWar = zu
		local c = CF(Truhen.ORT) * TOR
		for _, x in e.bolzen do x.teil.CFrame = c * x.lage * CF(-1.0 * zu, 0, 0) end
	end
	-- Lichter rund ums Podest: eines nach dem anderen, beim Zerfall in derselben Reihe wieder aus
	local an = floor(LICHTER * (0.92 * fertig / n + 0.08 * clamp(s * 3, 0, 1)) + 0.001)
	if t > ab.abschluss then an = LICHTER - floor(LICHTER * clamp((t - ab.abschluss) / (sek.abschluss * 0.85), 0, 1)) end
	local farbe = if t >= ab.enthuellung then b.farbe else b.st.farben.licht
	if an ~= e.an or farbe ~= e.anFarbe then
		e.an, e.anFarbe = an, farbe
		faerbeLicht(b, an)
	end
end

-- ---------- Zerfall: Ein Wirbel hebt sie Stück für Stück auf ----------
type Stueck = { teil: BasePart, ort: Vector3, r: number, w: number, dreh: CFrame, g: Vector3, ab: number, sek: number, achse: Vector3, ganz: boolean, eile: number }
local function loesen(b: H.Lauf): { Stueck }
	local l: { Stueck } = {}
	local truhe = b.truhe :: Truhenbau.Truhe
	local st, F = b.st.splitter, b.st.farben
	local grenze, zahl = st.zahl[b.stufe], 0
	local toene = { F.licht, F.hell, F.tief }
	local winzig = (b.st.eigen :: any).winzig
	local function dazu(p: BasePart, ganz: boolean)
		local i = #l + 1
		local c = p.CFrame
		local o = c.Position - Truhen.ORT
		local z1, z2 = (i * 0.618) % 1, (i * 0.377 + 0.2) % 1
		table.insert(l, { teil = p, ort = o, r = math.max(0.25, math.sqrt(o.X * o.X + o.Z * o.Z)), w = math.atan2(o.X, o.Z), dreh = c.Rotation, g = p.Size,
			ab = 0.34 * clamp(1 - o.Y / 4.8, 0, 1) + 0.12 * z1, sek = if ganz then 0.13 else 0.46 + 0.08 * z2, achse = V(z1 - 0.5, 0.6, z2 - 0.5).Unit, ganz = ganz, eile = 0.55 + 0.9 * ((i * 0.754) % 1) })
	end
	local gross = {}
	for _, s in truhe.stuecke do
		local g = s.teil.Size
		if math.max(g.X, g.Y, g.Z) < winzig then -- Nieten und Nägel: in der Bewegung sieht sie niemand, sie kosten nur
			s.teil:Destroy()
			continue
		end
		local viel = math.max(g.X, g.Y, g.Z) > st.ab
		dazu(s.teil, viel)
		if viel and s.teil.Material ~= M.Neon then table.insert(gross, s.teil) end
	end
	-- Aus jedem großen Blech werden Scherben in seiner eigenen Farbe
	for runde = 1, 12 do
		for i, p in gross do
			if zahl >= grenze then break end
			local g = p.Size
			if runde > 2 + math.min(8, floor(g.X * g.Y + g.Y * g.Z + g.X * g.Z)) then continue end
			zahl += 1
			local z1, z2, z3 = (zahl * 0.618) % 1, (zahl * 0.377 + i * 0.21) % 1, (zahl * 0.271 + 0.4) % 1
			local gr = st.klein + (st.gross - st.klein) * z1
			local farbe = if zahl % 4 == 0 then toene[zahl // 4 % 3 + 1] else p.Color
			local q = teil(b.ordner :: Folder, "Splitter", V(gr, gr * (0.5 + 0.5 * z2), 0.07), CF(), farbe, if zahl % 4 == 0 then M.Neon else M.Metal, if zahl % 2 == 0 then KEIL else nil)
			-- liegt an der Vorderseite des Blechs an, dort, wo es verschwindet
			local rand = if z3 > 0.35 then 0.5 else z1 - 0.5
			q.CFrame = p.CFrame * CF((z2 - 0.5) * g.X * 0.92, (z1 - 0.5) * g.Y * 0.92, rand * g.Z)
			q.Transparency = 1
			dazu(q, false)
			table.insert(b.splitter, { teil = q, ab = b.t, ort = l[#l].ort, v = V(), g = q.Size, cf = l[#l].dreh, w = V() })
			l[#l].ab = 0.34 * clamp(1 - l[#l].ort.Y / 4.8, 0, 1) + 0.1 * z2
		end
	end
	return l
end
function S.zerfall(b: H.Lauf, k: number): boolean
	local e = b.eigen
	if not e.stuecke then e.stuecke = loesen(b) end
	local wirbel = (b.st.eigen :: any).wirbel
	for i = #e.stuecke, 1, -1 do
		local x = e.stuecke[i] :: Stueck
		local r = (k - x.ab) / x.sek
		if r <= 0 then continue end
		local p = x.teil
		if r >= 1 then
			for j, s in b.splitter do
				if s.teil == p then
					table.remove(b.splitter, j)
					break
				end
			end
			p:Destroy()
			e.stuecke[i] = e.stuecke[#e.stuecke]
			table.remove(e.stuecke)
			continue
		end
		if x.ganz then
			p.Transparency = r -- großes Blech: verblasst, seine Scherben fliegen
			continue
		end
		if p.Transparency > 0 then p.Transparency = 0 end
		-- (eile: jedes Stück kreist verschieden schnell, sonst zöge der Wirbel als Klumpen herum)
		-- erst löst es sich nach außen, dann zieht der Wirbel es um die Mitte nach oben
		local weit = x.r * (1 + 0.55 * sin(math.min(1, r * 1.25) * PI * 0.5)) * (1 - 0.55 * r * r)
		local w = x.w + wirbel.drehung * x.eile * (0.25 * r + 0.75 * r * r)
		local g = x.g * (1 - r * r * r)
		p.Size = V(math.max(0.05, g.X), math.max(0.05, g.Y), math.max(0.05, g.Z))
		p.CFrame = CF(Truhen.ORT + V(sin(w) * weit, math.max(0.1, x.ort.Y + wirbel.hoch * r * r), cos(w) * weit)) * W(0, w - x.w, 0) * CFrame.fromAxisAngle(x.achse, 2.6 * r * r) * x.dreh
	end
	for i, m in b.muenzen do
		local r = clamp((k - 0.1 - 0.02 * i) / 0.4, 0, 1)
		if r >= 1 then m.teil.Transparency = 1 elseif r > 0 then m.teil.Size = V(0.1, 0.58, 0.58) * (1 - r * 0.9) end
	end
	return true
end
return S
