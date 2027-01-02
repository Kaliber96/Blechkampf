--!strict
-- Kleine Bilder der Emotes: ein vereinfachter Roboter in der Haltung des Emotes (dieselbe Rechnung wie an der großen Figur, Gestenwerk.luau), mit seinem Gerät.
-- In der Gesten-Leiste trägt er die Farben der eigenen Figur und führt das Emote vor; in der Belohnung und auf der Level-Straße steht er still (Nummern ab Gesten.BILD).
local RS = game:GetService("ReplicatedStorage")
local Gesten = require(RS.Shared.Gesten)
local Haltung = require(script.Parent.Gestenhaltung)
local Werk = require(script.Parent.Gestenwerk)
local Effekt = require(script.Parent.Gesteneffekt)

local B = {}
local V3, CF, WINKEL = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local DUNKEL, STAHL, CYAN = rgb(40, 44, 56), rgb(112, 120, 138), rgb(61, 252, 255)
local BALL, ZYL, KLOTZ, NEON, GLATT = Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.PartType.Block, Enum.Material.Neon, Enum.Material.SmoothPlastic
local HOCH, VORN = WINKEL(0, 0, math.pi / 2), WINKEL(0, math.pi / 2, 0)
B.FOV = 26
B.FARBEN = { rgb(226, 72, 60), rgb(64, 132, 240), rgb(255, 176, 46), rgb(86, 200, 110), rgb(150, 96, 236), rgb(238, 96, 168), rgb(52, 190, 190), rgb(236, 120, 50) } -- ohne eigene Figur: reihum eine kräftige Farbe

-- Walze von a nach b
local function stab(a: Vector3, b: Vector3): CFrame return CFrame.lookAt((a + b) / 2, b) * VORN end
type Stueck = { an: string, cf: CFrame, p: Part }
type Farben = { haupt: Color3, licht: Color3 }
-- Der kleine Roboter in Ruhelage (Maße und Ursprung wie die große Figur)
local function roboter(eltern: Instance, f: Farben): { Stueck }
	local l: { Stueck } = {}
	local function teil(an: string, g: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material?, form: Enum.PartType?, ei: boolean?)
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Size, p.Color, p.Material, p.Shape = g, farbe, mat or GLATT, form or KLOTZ
		if ei then (Instance.new("SpecialMesh", p) :: SpecialMesh).MeshType = Enum.MeshType.Sphere end
		p.Parent = eltern
		table.insert(l, { an = an, cf = cf, p = p })
	end
	local h, a = f.haupt, f.haupt:Lerp(Color3.new(0, 0, 0), 0.3)
	teil("rumpf", V3(1.56, 1.4, 1.2), CF(0, 0.38, 0), h, nil, nil, true)
	teil("rumpf", V3(1.3, 0.56, 0.3), CF(0, 0.62, -0.42) * WINKEL(0.16, 0, 0), h)
	teil("rumpf", V3(0.16, 0.46, 0.46), CF(0, 0.36, -0.62) * VORN, f.licht, NEON, ZYL)
	teil("rumpf", V3(0.96, 0.9, 0.44), CF(0, 0.46, 0.68), DUNKEL)
	teil("becken", V3(0.3, 1.02, 1.02), CF(0, -0.62, 0) * HOCH, f.licht:Lerp(DUNKEL, 0.35), nil, ZYL)
	teil("becken", V3(0.86, 0.42, 0.7), CF(0, -0.84, 0), DUNKEL)
	teil("kopf", V3(1.24, 1.36, 1.3), CF(0, 1.4, 0), DUNKEL, nil, nil, true)
	teil("kopf", V3(0.3, 1.44, 1.44), CF(0, 1.4, 0.03), h, nil, ZYL)
	teil("kopf", V3(1.02, 0.56, 0.56), CF(0, 1.43, -0.42), rgb(10, 12, 18), nil, ZYL)
	teil("antenne", V3(0.62, 0.08, 0.08), CF(0.35, 2.26, 0) * HOCH, STAHL, nil, ZYL)
	teil("antenne", V3(0.26, 0.26, 0.26), CF(0.35, 2.64, 0), f.licht, NEON, BALL)
	for _, x in { -1, 1 } do
		local s = if x < 0 then "L" else "R"
		teil("augen", V3(0.12, 0.34, 0.34), CF(0.25 * x, 1.45, -0.69) * VORN, f.licht, NEON, ZYL)
		teil("oberarm" .. s, V3(0.6, 0.72, 0.86), CF(1.06 * x, 0.76, 0) * WINKEL(0, 0, -0.3 * x), h, nil, nil, true)
		teil("oberarm" .. s, V3(0.8, 0.26, 0.26), stab(V3(0.96 * x, 0.6, 0), V3(1.1 * x, -0.18, 0.16)), STAHL, nil, ZYL)
		teil("arm" .. s, V3(0.72, 0.36, 0.36), stab(V3(1.1 * x, -0.18, 0.16), V3(1.05 * x, -0.11, -0.46)), a, nil, ZYL)
		teil("arm" .. s, V3(0.42, 0.42, 0.42), CF(1.04 * x, -0.1, -0.62), STAHL, nil, BALL)
		teil("schenkel" .. s, V3(0.42, 0.6, 0.44), CF(0.37 * x, -1.06, 0), h)
		teil("bein" .. s, V3(0.38, 0.58, 0.4), CF(0.37 * x, -1.66, 0), a)
		teil("fuss" .. s, V3(0.5, 0.34, 0.88), CF(0.37 * x, -2.12, -0.12), h)
	end
	return l
end

-- Blickfeld: Höhe über dem Boden und Platz nach dem typischen Augenblick, im Sprung geht die Kamera zum größten Teil mit
type Feld = { mitte: Vector3, weit: number, winkel: number }
local felder: { [string]: Feld } = {}
type Ecke = { an: string, p: Vector3, d: number }
local ECKEN: { Ecke } = { { an = "kopf", p = V3(0, 1.4, 0), d = 0.8 }, { an = "kopf", p = V3(0.35, 2.64, 0), d = 0.2 }, { an = "armR", p = V3(1.04, -0.1, -0.62), d = 0.3 }, { an = "armL", p = V3(-1.04, -0.1, -0.62), d = 0.3 },
	{ an = "fussR", p = V3(0.37, -2.1, -0.1), d = 0.45 }, { an = "fussL", p = V3(-0.37, -2.1, -0.1), d = 0.45 }, { an = "rumpf", p = V3(0, 0.3, 0), d = 1 } }
local function mitHoch(y: number): number return 0.9 * math.max(0, y - 0.5) end -- so weit geht die Kamera mit nach oben
local function stelle(name: string, s: number): ({ [string]: CFrame }, CFrame, number, Haltung.Haltung)
	local h = Werk.haltung(name, s) :: Haltung.Haltung
	if Haltung.LISTE[name].geht then h.x, h.z = 0, 0 end -- im Bild läuft er auf der Stelle
	local l = Werk.lagen(h)
	return Werk.glieder(l), l.an, mitHoch(h.y), h
end
local function feld(name: string): Feld
	local da = felder[name]
	if da then return da end
	local x = Haltung.LISTE[name]
	local w = x.blick or 0.45
	local quer = V3(math.cos(w), 0, math.sin(w)) -- nach rechts im Bild
	local l: number, r: number, u: number, o: number = math.huge, -math.huge, math.huge, -math.huge
	for i = -2, 2 do
		local G, _, hoch = stelle(name, math.max(0.01, x.bild + 0.14 * i))
		for _, e in ECKEN do
			local p = G[e.an] * e.p
			local q = p:Dot(quer)
			l = math.min(l, q - e.d)
			r = math.max(r, q + e.d)
			u = math.min(u, p.Y - hoch - e.d)
			o = math.max(o, p.Y - hoch + e.d)
		end
	end
	if x.zeug == "duesen" then u -= 0.9 end -- Platz für das Feuer
	local halb = math.max((o - u) / 2, (r - l) / 2 * 0.72, 1.7) -- die Kacheln sind breiter als hoch
	local f: Feld = { mitte = quer * ((l + r) / 2) + V3(0, (o + u) / 2, 0), weit = halb * 1.06 / math.tan(math.rad(B.FOV / 2)), winkel = w }
	felder[name] = f
	return f
end

export type Puppe = { vp: any, setzen: (string, Farben?) -> (), bild: (number) -> (), weg: () -> () }
export type Zeugteil = { gruppe: Effekt.Gruppe, cf: CFrame, p: Part }
local function zeugBauen(eltern: Instance, name: string?, licht: Color3): { Zeugteil }
	local l: { Zeugteil } = {}
	for _, gr in if name then Effekt.ZEUG[name] else {} do
		for _, x in gr.teile do
			if x.fein then continue end
			local p = Effekt.teilBauen(x, licht, 1)
			p.Anchored = true
			p.Parent = eltern
			table.insert(l, { gruppe = gr, cf = x.cf, p = p })
		end
	end
	return l
end
local function stellen(teile: { Stueck }, zeug: { Zeugteil }, name: string, s: number): (number, Haltung.Haltung)
	local G, an, hoch, h = stelle(name, s)
	local spitze = V3(0.35, 1.95, 0)
	G.antenne = G.kopf * CF(spitze) * an * CF(-spitze)
	G.augen = G.kopf
	for _, t in teile do t.p.CFrame = G[t.an] * t.cf end
	local lage: { [any]: CFrame } = {}
	for _, z in zeug do
		local d = lage[z.gruppe]
		if not d then
			d = Effekt.lage(z.gruppe, G, s)
			lage[z.gruppe] = d
		end
		z.p.CFrame = d * z.cf
	end
	return hoch, h
end
local function kamera(kam: Camera, f: Feld, hoch: number)
	local ziel = f.mitte + V3(0, hoch, 0)
	kam.CFrame = CFrame.lookAt(ziel + V3(math.sin(f.winkel) * f.weit, f.weit * 0.13, -math.cos(f.winkel) * f.weit), ziel)
end

-- Ein Platz in der Leiste: derselbe kleine Roboter führt nacheinander alles vor, was auf seiner Kachel steht
function B.puppe(vp: any, kam: Camera, farben: Farben): Puppe
	kam.FieldOfView = B.FOV
	local teile = roboter(vp, farben)
	local zeug: { Zeugteil } = {}
	local name = ""
	local auge = 1
	local P = {} :: Puppe
	P.vp = vp
	function P.setzen(neu: string, _f: Farben?)
		if neu == name then return end
		name = neu
		for _, z in zeug do z.p:Destroy() end
		local x = Haltung.LISTE[name]
		zeug = if x then zeugBauen(vp, x.zeug, farben.licht) else {}
	end
	-- t < 0: steht im typischen Augenblick
	function P.bild(t: number)
		local x = Haltung.LISTE[name]
		if not x then return end
		local s = if t < 0 then x.bild elseif x.halt then t else t % (x.dauer + 0.7)
		local hoch, h = stellen(teile, zeug, name, if x.halt then s else math.min(s, x.dauer))
		kamera(kam, feld(name), hoch)
		local da = s >= (x.zeugVon or 0) and s < (x.zeugBis or math.huge)
		for _, z in zeug do
			if (z.p.Parent ~= nil) ~= da then z.p.Parent = if da then vp else nil end
		end
		if h.auge ~= auge then
			auge = h.auge
			for _, q in teile do
				if q.an == "augen" then q.p.Transparency = 1 - auge end
			end
		end
	end
	function P.weg()
		for _, z in zeug do z.p:Destroy() end
		vp:Destroy()
	end
	return P
end

-- Stehendes Bild für die übrigen Kacheln im Spiel (Buehne.bild mit „p“, Nummer Gesten.BILD + Geste)
function B.zeichnen(vp: any, nr: number): any
	local g = Gesten.LISTE[nr]
	if not g then return nil end
	local m = Instance.new("Model")
	local x = Haltung.LISTE[g.id]
	local teile = roboter(m, { haupt = B.FARBEN[(nr - 1) % #B.FARBEN + 1], licht = CYAN })
	local hoch, h = stellen(teile, zeugBauen(m, x.zeug, CYAN), g.id, x.bild)
	if h.auge < 0.5 then
		for _, q in teile do
			if q.an == "augen" then q.p.Transparency = 1 end
		end
	end
	m.Parent = vp
	local f = feld(g.id)
	return { mitte = f.mitte + V3(0, hoch, 0), weit = f.weit, winkel = f.winkel, hoch = f.weit * 0.13 }
end

-- Farben der eigenen Figur
function B.farben(figur: Instance?): Farben
	local brust = figur and (figur:FindFirstChild("BrustR") or figur:FindFirstChild("Bauch"))
	return { haupt = if brust and brust:IsA("BasePart") then brust.Color else B.FARBEN[1], licht = if figur then Effekt.akzent(figur) else CYAN }
end

return B
