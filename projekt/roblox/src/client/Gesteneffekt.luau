--!strict
-- Was ein Emote außer der Bewegung zeigt: kleine Geräte aus Licht (Luftgitarre, Trommeln, Pult, Reifen), Düsenfeuer, Leuchtring, Staub, Funken und leise Töne.
-- Die Geräte hängen in der Figur (Ordner „GestenZeug“) und gehen mit dem Emote oder mit ihr weg. Funken, Dampf und Ringe kommen aus den Vorräten von
-- Effektkasten.luau und Effekte.luau, dort gelten feste Obergrenzen je Grafikstufe. Nichts davon wirkt im Kampf, nichts davon stößt irgendwo an.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Form = require(RS.Shared.Form)
local Leistung = require(script.Parent.Leistung)
local Effekte = require(script.Parent.Effekte)
local K = require(script.Parent.Effektkasten)
local Haltung = require(script.Parent.Gestenhaltung)

local E = {}
E.HOECHSTENS = { 1, 4, 8 } -- so viele Figuren zeigen zugleich ihre Geräte (Niedrig, Mittel, Hoch); die eigene immer
E.WEIT = 75 -- weiter weg gibt es nur die Bewegung
local CYAN = Color3.fromRGB(61, 252, 255)
local V3, CF, WINKEL = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local NEON = Enum.Material.Neon
local rgb = Color3.fromRGB
local WEISS, ROT, GOLD, ORANGE, DUNKEL = rgb(244, 247, 255), rgb(255, 70, 74), rgb(255, 200, 60), rgb(255, 140, 48), rgb(30, 34, 46)

-- ---------- Geräte ----------
-- Jede Gruppe hängt an einem Körperteil (Name wie in Gestenwerk.glieder, „boden“ = bleibt am Platz) und ist in der Ruhelage der Figur gebaut:
-- Ursprung in der Mitte der Figur, y = −2,3 ist der Boden, −z ist vorn. farbe = nil heißt: in der Leuchtfarbe der Figur.
-- fein = nur auf „Hoch“. regt(s) bewegt die Gruppe zusätzlich (um ihren eigenen Punkt „mitte“).
export type Stueck = { form: string, g: Vector3, cf: CFrame, farbe: Color3?, durch: number?, mat: Enum.Material?, fein: boolean? }
export type Gruppe = { an: string, mitte: Vector3?, regt: ((number) -> CFrame)?, teile: { Stueck } }
local function st(form: string, g: Vector3, cf: CFrame, farbe: Color3?, durch: number?, mat: Enum.Material?, fein: boolean?): Stueck
	return { form = form, g = g, cf = cf, farbe = farbe, durch = durch, mat = mat, fein = fein }
end
local LIEGT = WINKEL(0, 0, pi / 2) -- Walze: Achse senkrecht
local function reif(r: number, dick: number, n: number, farbe: Color3?, durch: number?): { Stueck }
	local l: { Stueck } = {}
	for i = 1, n do
		local w = i / n * 2 * pi
		table.insert(l, st("walze", V3(2.1 * r * math.tan(pi / n), dick, dick), WINKEL(0, w, 0) * CF(0, 0, -r), if i % 2 == 0 then farbe else nil, durch))
	end
	return l
end
local function zu(l: { Stueck }, mehr: { Stueck }): { Stueck }
	for _, x in mehr do table.insert(l, x) end
	return l
end
-- Trommel: leuchtender Rand, durchscheinendes Fell
local function trommel(x: number, y: number, z: number, d: number, tief: number, neig: number, farbe: Color3?): { Stueck }
	local o = CF(x, y, z) * WINKEL(neig, 0, 0)
	return { st("walze", V3(tief, d, d), o * CF(0, -tief / 2, 0) * LIEGT, farbe, 0.72), st("walze", V3(0.07, d * 1.04, d * 1.04), o * LIEGT, farbe, 0.15), st("walze", V3(0.05, d * 0.9, d * 0.9), o * CF(0, 0.03, 0) * LIEGT, WEISS, 0.6) }
end
local function becken(x: number, y: number, z: number): { Stueck }
	return { st("walze", V3(0.04, 1.05, 1.05), CF(x, y, z) * WINKEL(0.3, 0, -0.16 * math.sign(x)) * LIEGT, GOLD, 0.25), st("walze", V3(y + 2.3, 0.05, 0.05), CF(x, (y - 2.3) / 2, z) * LIEGT, WEISS, 0.5, nil, true) }
end
local function flamme(x: number, y: number, z: number, d: number, l: number, farbe: Color3, durch: number): Stueck return st("kegel", V3(d, l, d), CF(x, y - l / 2, z) * WINKEL(pi, 0, 0), farbe, durch) end
local function flackern(a: number): (number) -> CFrame return function(s: number): CFrame return CF(0, 0.07 * sin(s * 61 + a) + 0.05 * sin(s * 97 + a * 2), 0) * WINKEL(0.05 * sin(s * 53 + a), s * 9, 0.05 * cos(s * 47 + a)) end end

E.ZEUG = {
	gitarre = { { an = "gitarre", teile = {
		st("block", V3(1.7, 0.17, 0.1), CF(-1.05, 0, 0), nil, 0.2), st("block", V3(0.36, 0.3, 0.12), CF(-2.02, 0.02, 0), ORANGE, 0.1),
		st("block", V3(1.05, 0.34, 0.16), CF(0.2, 0.3, 0) * WINKEL(0, 0, 0.42), ROT, 0.15), st("block", V3(1.05, 0.34, 0.16), CF(0.2, -0.3, 0) * WINKEL(0, 0, -0.42), ROT, 0.15),
		st("block", V3(0.5, 0.56, 0.18), CF(-0.02, 0, 0), ROT, 0.15), st("block", V3(0.12, 0.34, 0.05), CF(0.12, 0, -0.11), WEISS, 0.1), st("block", V3(1.9, 0.02, 0.02), CF(-0.85, 0.04, -0.07), WEISS, 0.1, nil, true), st("block", V3(1.9, 0.02, 0.02), CF(-0.85, -0.04, -0.07), WEISS, 0.1, nil, true),
	} } },
	trommeln = {
		{ an = "boden", teile = zu(zu(zu(trommel(-0.12, -0.75, -1.45, 0.95, 0.4, 0.14), trommel(-0.72, -0.3, -1.95, 0.8, 0.5, 0.34, ROT)), trommel(0.5, -0.3, -1.95, 0.8, 0.5, 0.34, ORANGE)), { st("walze", V3(0.55, 1.35, 1.35), CF(-0.1, -1.55, -2.15) * WINKEL(0, pi / 2, 0), nil, 0.68) }) },
		{ an = "boden", mitte = V3(-1.55, 0.5, -1.5), regt = function(s: number): CFrame return WINKEL(0.1 * sin(s * 11), 0, 0.14 * sin(s * 9)) end, teile = becken(-1.55, 0.5, -1.5) },
		{ an = "boden", mitte = V3(1.5, 0.62, -1.6), regt = function(s: number): CFrame return WINKEL(0.1 * sin(s * 10 + 1), 0, 0.14 * sin(s * 12)) end, teile = becken(1.5, 0.62, -1.6) },
		{ an = "armR", teile = { st("walze", V3(1.15, 0.08, 0.08), CF(0.98, 0.02, -1.15) * WINKEL(0.35, 0, 0) * WINKEL(0, pi / 2, 0), WEISS, 0) } },
		{ an = "armL", teile = { st("walze", V3(1.15, 0.08, 0.08), CF(-0.98, 0.02, -1.15) * WINKEL(0.35, 0, 0) * WINKEL(0, pi / 2, 0), WEISS, 0) } },
	},
	pult = {
		{ an = "boden", teile = { st("block", V3(3.1, 0.14, 1.15), CF(0, -0.62, -1.55), DUNKEL, 0.25, Enum.Material.Glass), st("block", V3(3.16, 0.06, 0.05), CF(0, -0.56, -2.14), nil, 0), st("block", V3(3.16, 0.06, 0.05), CF(0, -0.56, -0.96), nil, 0),
			st("block", V3(0.08, 1.6, 0.08), CF(-1.4, -1.5, -1.6), nil, 0.35), st("block", V3(0.08, 1.6, 0.08), CF(1.4, -1.5, -1.6), nil, 0.35), st("block", V3(0.36, 0.05, 0.1), CF(0, -0.53, -1.7), ROT, 0), st("block", V3(0.36, 0.05, 0.1), CF(0, -0.53, -1.5), GOLD, 0), st("block", V3(0.36, 0.05, 0.1), CF(0, -0.53, -1.3), nil, 0, nil, true) } },
		{ an = "boden", mitte = V3(-0.9, -0.5, -1.55), regt = function(s: number): CFrame return WINKEL(0, -2.6 * (s + 0.34 * sin(s * 12.56)), 0) end, teile = { st("walze", V3(0.06, 0.95, 0.95), CF(-0.9, -0.5, -1.55) * LIEGT, rgb(16, 18, 26), 0.05, Enum.Material.SmoothPlastic), st("walze", V3(0.07, 0.32, 0.32), CF(-0.9, -0.49, -1.55) * LIEGT, ROT, 0), st("block", V3(0.06, 0.075, 0.42), CF(-0.9, -0.485, -1.79), WEISS, 0) } },
		{ an = "boden", mitte = V3(0.9, -0.5, -1.55), regt = function(s: number): CFrame return WINKEL(0, -3.1 * s, 0) end, teile = { st("walze", V3(0.06, 0.95, 0.95), CF(0.9, -0.5, -1.55) * LIEGT, rgb(16, 18, 26), 0.05, Enum.Material.SmoothPlastic), st("walze", V3(0.07, 0.32, 0.32), CF(0.9, -0.49, -1.55) * LIEGT, GOLD, 0), st("block", V3(0.06, 0.075, 0.42), CF(0.9, -0.485, -1.79), WEISS, 0) } },
	},
	reifen = { { an = "reifen", teile = reif(1.18, 0.15, 12, ROT, 0) } },
	ring = {
		{ an = "boden", mitte = V3(0, -2.2, 0), regt = function(s: number): CFrame return CF(0, 0.1 + 0.05 * sin(s * 1.9), 0) * WINKEL(0, s * 0.9, 0) end, teile = (function(): { Stueck }
			local l = reif(1.55, 0.07, 14, WEISS, 0.1)
			for _, x in l do x.cf = CF(0, -2.2, 0) * x.cf end
			return l
		end)() },
		{ an = "ganz", mitte = V3(0, 0.2, 0), regt = function(s: number): CFrame return WINKEL(0.24 * sin(s * 0.8), -s * 1.7, 0.2) end, teile = { st("kugel", V3(0.26, 0.26, 0.26), CF(1.95, 0.2, 0), GOLD, 0), st("kugel", V3(0.2, 0.2, 0.2), CF(-1.0, 0.2, 1.69), nil, 0), st("kugel", V3(0.23, 0.23, 0.23), CF(-1.0, 0.2, -1.69), ROT, 0) } },
	},
	duesen = (function(): { Gruppe }
		local l: { Gruppe } = {}
		for i, x in { -1, 1 } do
			table.insert(l, { an = "rumpf", mitte = V3(0.27 * x, -0.2, 0.76), regt = flackern(i), teile = { flamme(0.27 * x, -0.2, 0.76, 0.5, 1.7, ORANGE, 0.35), flamme(0.27 * x, -0.2, 0.76, 0.28, 1.05, rgb(255, 240, 190), 0.05) } })
			table.insert(l, { an = if x < 0 then "fussL" else "fussR", mitte = V3(0.37 * x, -2.28, -0.05), regt = flackern(i + 3), teile = { flamme(0.37 * x, -2.28, -0.05, 0.44, 1.5, ORANGE, 0.35), flamme(0.37 * x, -2.28, -0.05, 0.24, 0.9, rgb(190, 240, 255), 0.05) } })
		end
		return l
	end)(),
} :: { [string]: { Gruppe } }

-- Wo hängt eine Gruppe? Die Gitarre liegt zwischen den Händen vor dem Bauch, der Reifen kreist um die Hüfte
function E.ort(an: string, G: { [string]: CFrame }, s: number): CFrame
	if an == "boden" then return CF() end
	if an == "gitarre" then return G.rumpf * CF(0.1, -0.12, -0.82) * WINKEL(0, 0.1, -0.32) end
	if an == "reifen" then
		local w = s * Haltung.HULA
		local hoch = Haltung.hulaHoch(s)
		return G.becken * CF(0.3 * cos(w), -0.3 + hoch, 0.3 * sin(w)) * WINKEL(0.16 * cos(w), s * 2, 0.16 * sin(w))
	end
	return G[an] or CF()
end
local FORM: { [string]: Enum.PartType } = { block = Enum.PartType.Block, walze = Enum.PartType.Cylinder, kugel = Enum.PartType.Ball, kegel = Enum.PartType.Block }
function E.teilBauen(x: Stueck, akzent: Color3, s: number): Part
	local p = Instance.new("Part")
	p.Name = "GestenTeil"
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Shape = FORM[x.form]
	p.Size = x.g * s
	if x.form == "kegel" then Form.netz(p, "kegel") end
	p.Material = x.mat or NEON
	p.Color = x.farbe or akzent
	p.Transparency = x.durch or 0
	return p
end
-- Leuchtfarbe der Figur
function E.akzent(figur: Instance): Color3
	local l = figur:FindFirstChild("Brustlicht")
	return if l and l:IsA("BasePart") then l.Color else CYAN
end

type Halter = { teil: Part, gruppe: Gruppe }
type Satz = { ordner: Instance?, halter: { Halter }, akzent: Color3, zeug: string? }
local function bauen(figur: Model, name: string, akzent: Color3, s: number): Satz
	local ordner = Instance.new("Folder")
	ordner.Name = "GestenZeug"
	local e: Satz = { ordner = ordner, halter = {}, akzent = akzent, zeug = name }
	for _, gr in E.ZEUG[name] do
		local h = Instance.new("Part")
		h.Name = "GestenHalter"
		h.Anchored, h.CanCollide, h.CanQuery, h.CanTouch, h.CastShadow, h.Transparency = true, false, false, false, false, 1
		h.Size = V3(0.1, 0.1, 0.1)
		h.CFrame = figur:GetPivot()
		for _, x in gr.teile do
			if x.fein and Leistung.stufe < 3 then continue end
			local p = E.teilBauen(x, akzent, s)
			p.CFrame = h.CFrame * (x.cf + x.cf.Position * (s - 1))
			local w = Instance.new("Weld")
			w.Part0, w.Part1, w.C0 = h, p, x.cf + x.cf.Position * (s - 1)
			w.Parent = p
			p.Parent = h
		end
		h.Parent = ordner
		table.insert(e.halter, { teil = h, gruppe = gr })
	end
	ordner.Parent = figur
	return e
end
-- so viele Figuren zeigen gerade ihre Geräte. Verschwindet eine Figur mitten im Emote, geht ihr Ordner mit ihr – dann zählt er nicht mehr
local offen: { Satz } = {}
function E.aktiv(): number
	for i = #offen, 1, -1 do
		local o = offen[i].ordner
		if not o or not o.Parent or not o:IsDescendantOf(workspace) then table.remove(offen, i) end
	end
	return #offen
end
function E.ende(e: any)
	if not e then return end
	if e.ordner then
		e.ordner:Destroy()
		e.ordner = nil
	end
	table.clear(e.halter)
end
-- Lage einer Gruppe im Raum der Wurzel
function E.lage(gr: Gruppe, G: { [string]: CFrame }, s: number): CFrame
	local d = E.ort(gr.an, G, s)
	local regt = gr.regt
	if regt then
		local m = gr.mitte or Vector3.zero
		d = d * CF(m) * regt(s) * CF(-m)
	end
	return d
end

-- ---------- Marken: einmalige Effekte zu festen Zeiten ----------
local BUNT = { GOLD, CYAN, ROT, rgb(190, 110, 255), rgb(110, 255, 140) }
local function marke(m: Haltung.Marke, r: any, G: { [string]: CFrame }, akzent: Color3, laut: number)
	local w: CFrame, s = r.wurzel.CFrame, r.s
	local d = if m.an then G[m.an] or CF() else CF()
	local o = d * (m.ort or V3(0, -2.25, 0))
	local pos = w * (o * s)
	local was, n = m.was, m.n or 8
	if was == "ton" then
		if laut > 0 then K.ton(m.ton :: string, m.hoehe or 1, (m.laut or 0.3) * laut, pos, 48) end
	elseif was == "staub" then
		pos = Vector3.new(pos.X, w.Y - 2.25 * s, pos.Z)
		Effekte.landung(pos, math.clamp(n / 10, 0, 1))
		if (m.weit or 0) > 0 then Effekte.ring(pos + V3(0, 0.05, 0), m.farbe or akzent, m.weit, 0.45) end
	elseif was == "ring" then
		pos = Vector3.new(pos.X, w.Y - 2.2 * s, pos.Z)
		Effekte.ring(pos, m.farbe or akzent, m.weit or 7, 0.55)
	elseif was == "funken" then
		K.funken(pos, if m.zu then w:VectorToWorldSpace(m.zu) else V3(0, 1, 0), n, m.farbe or akzent)
	elseif was == "glut" then
		K.glut(pos, n, m.farbe or akzent, (m.weit or 1.4) * s)
	elseif was == "dampf" then
		K.dampf(pos, if m.zu then w:VectorToWorldSpace(m.zu) else V3(0, 1, 0), n, m.farbe)
	elseif was == "licht" then
		K.licht(pos, m.farbe or akzent, m.weit or 12, 1.6, 0.6)
	elseif was == "saeule" then
		K.saeule(pos, m.farbe or akzent, m.weit or 3, 8, 0.9)
	elseif was == "feuerwerk" then
		-- drei Büschel nebeneinander, jedes in seiner Farbe, von unten nach oben versetzt
		for i = -1, 1 do
			local f = BUNT[(i + n) % #BUNT + 1]
			local q = pos + w.RightVector * (2.3 * i * s) + V3(0, (1.2 - 0.7 * math.abs(i)) * s, 0)
			for j = 0, 2 do K.funken(q, (V3(0, 0.55, 0) + WINKEL(0, j * 2.1 + i, 0) * V3(0, 0, 0.8)).Unit, 6, f) end
		end
		K.licht(pos, GOLD, 16, 1.4, 0.5)
	end
end

local function spieler(figur: Model): boolean
	for _, p in Players:GetPlayers() do
		if p.Character == figur then return true end
	end
	return false
end

-- Ein Bild: Geräte mitführen, fällige Marken auslösen. Gibt den Satz zurück (oder nil, wenn es nichts zu halten gibt)
function E.bild(e0: any, r: any, x: Haltung.Emote, s: number, vorher: number, lagen: any, glieder: (any) -> { [string]: CFrame }): any
	local e: Satz? = e0
	local figur: Model = r.figur
	if not x.zeug and not x.marken then return e end
	if not figur:IsDescendantOf(workspace) then return e end
	local cam = workspace.CurrentCamera
	local eigen = Players.LocalPlayer ~= nil and Players.LocalPlayer.Character == figur
	if cam and (cam.CFrame.Position - r.wurzel.Position).Magnitude > E.WEIT then
		if e then E.ende(e) end
		return nil
	end
	local G: { [string]: CFrame }? = nil
	if x.zeug then
		local da = s >= (x.zeugVon or 0) and s < (x.zeugBis or math.huge)
		if not da then
			if e and e.ordner then E.ende(e) end
		elseif not (e and e.ordner) and (eigen or E.aktiv() < E.HOECHSTENS[math.clamp(Leistung.stufe, 1, 3)]) then
			e = bauen(figur, x.zeug, E.akzent(figur), r.s)
			table.insert(offen, e :: Satz)
		end
		if e and e.ordner then
			G = glieder(lagen)
			for _, h in (e :: Satz).halter do
				local d = E.lage(h.gruppe, G :: any, s)
				h.teil.CFrame = r.wurzel.CFrame * (d + d.Position * (r.s - 1))
			end
		end
	end
	local marken = x.marken
	if marken and vorher >= 0 and s - vorher < 0.5 then
		local ab, periode = x.ab or 0, x.periode
		local akzent: Color3? = nil
		for _, m in marken do
			-- einmal, oder in jeder Runde wieder
			local faellig = false
			if periode and not m.einmal then
				local t0 = ab + m.t
				faellig = s >= t0 and math.floor((s - t0) / periode) ~= math.floor((vorher - t0) / periode)
			else
				faellig = vorher < m.t and s >= m.t
			end
			if faellig then
				G = G or glieder(lagen)
				akzent = akzent or E.akzent(figur)
				marke(m, r, G :: any, akzent :: Color3, if eigen then 1 elseif spieler(figur) then 0.6 else 0) -- Besucher und das Treppchen bleiben still
			end
		end
	end
	return e
end

return E
