--!strict
-- Werkbank für Bosse: Aus kurzen Angaben wird ein Bauplan (Gelenke, sichtbare Teile, Trefferflächen). Die Pläne selbst stehen in Bossform1.luau, Bossform2.luau und Bossform3.luau.
-- Maße in Studs. Ursprung ist der Fuß des Bosses auf dem Boden, vorn ist -Z, rechts +X. Eine Walze liegt längs X.
local W = {}

export type Gelenk = { name: string, eltern: number, ruhe: CFrame }
-- st: ab dieser Grafik-Stufe da (1 = immer, 2 = ab Mittel, 3 = nur Hoch). ph: 1 = nur in Phase 1 (Panzer, der beim Umbau wegfliegt), 2 = ab Phase 2, 12 = bis Phase 2, 3 = ab Phase 3.
-- arm: gehört zu diesem Arm, der sich abschießen lässt (alles nach P.arm = "name").
-- glut: „kern“ (leuchtet stärker, wenn er offen liegt), „auge“, „glut“ (wechselt in Phase 2 die Farbe). nur: nur sichtbar, solange der Boss das gerade tut („schirm“)
export type Teil = { j: number, art: string, g: Vector3, cf: CFrame, f: Color3, m: Enum.Material, st: number, ph: number?, glut: string?, nur: string?, t: number?, arm: string? }
export type Zone = { name: string, j: number, art: string, g: Vector3, cf: CFrame }
export type Plan = { gelenke: { Gelenk }, nr: { [string]: number }, teile: { Teil }, zonen: { Zone }, hoehe: number, weite: number, kern: Vector3, kernWeit: number, phasen: { number }? }

W.STAHL = Color3.fromRGB(172, 180, 190)
W.EISEN = Color3.fromRGB(74, 80, 90)
W.DUNKEL = Color3.fromRGB(38, 41, 48)
W.ROST = Color3.fromRGB(138, 78, 48)
W.ROSTHELL = Color3.fromRGB(176, 106, 62)
W.KUPFER = Color3.fromRGB(196, 116, 68)
W.KERN = Color3.fromRGB(110, 255, 236) -- jeder Boss hat denselben Kern: „Dorthin schießen“
W.METALL, W.LACK, W.NEON, W.ROSTIG, W.BLECH, W.GLAS = Enum.Material.Metal, Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.CorrodedMetal, Enum.Material.DiamondPlate, Enum.Material.Glass

local function lage(x: number, y: number, z: number, r: { number }?): CFrame
	local cf = CFrame.new(x, y, z)
	return if r then cf * CFrame.Angles(math.rad(r[1]), math.rad(r[2]), math.rad(r[3])) else cf
end
W.lage = lage

-- Neuer Plan. P.g(name, eltern, x, y, z, drehung) legt ein Gelenk an; danach hängen P.b, P.z, P.k, P.w, P.s ein Teil daran:
-- P.b("name des Gelenks", { breit, hoch, tief }, { x, y, z, drehX?, drehY?, drehZ? }, farbe, stoff, { st =, ph =, glut =, nur =, t = })
function W.neu(hoehe: number, weite: number, kern: Vector3, kernWeit: number): any
	local plan: Plan = { gelenke = {}, nr = {}, teile = {}, zonen = {}, hoehe = hoehe, weite = weite, kern = kern, kernWeit = kernWeit }
	local P: any = { plan = plan }
	function P.g(name: string, eltern: string?, x: number, y: number, z: number, r: { number }?)
		table.insert(plan.gelenke, { name = name, eltern = if eltern then plan.nr[eltern] else 0, ruhe = lage(x, y, z, r) })
		plan.nr[name] = #plan.gelenke
	end
	local function teil(art: string)
		return function(j: string, g: { number }, o: { number }, f: Color3, m: Enum.Material, e: any?)
			local x = e or {}
			table.insert(plan.teile, { j = plan.nr[j], art = art, g = Vector3.new(g[1], g[2], g[3]), cf = lage(o[1], o[2], o[3], if o[4] then { o[4], o[5], o[6] } else nil), f = f, m = m, st = x.st or 1, ph = x.ph, glut = x.glut, nur = x.nur, t = x.t, arm = P.arm })
		end
	end
	P.b, P.k, P.w, P.kegel = teil("block"), teil("kugel"), teil("keil"), teil("kegel")
	local walze = teil("walze")
	-- Walze: { Länge, Durchmesser }; Drehung wie bei den anderen
	function P.z(j: string, g: { number }, o: { number }, f: Color3, m: Enum.Material, e: any?) walze(j, { g[1], g[2], g[2] }, o, f, m, e) end
	-- Walze von Punkt a nach Punkt b
	function P.s(j: string, dick: number, a: { number }, b: { number }, f: Color3, m: Enum.Material, e: any?)
		local va, vb = Vector3.new(a[1], a[2], a[3]), Vector3.new(b[1], b[2], b[3])
		local v = vb - va
		local cf = CFrame.lookAt((va + vb) / 2, vb, if math.abs(v.Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis) * CFrame.Angles(0, math.pi / 2, 0)
		local x = e or {}
		table.insert(plan.teile, { j = plan.nr[j], art = "walze", g = Vector3.new(v.Magnitude, dick, dick), cf = cf, f = f, m = m, st = x.st or 1, ph = x.ph, glut = x.glut, nur = x.nur, t = x.t, arm = P.arm })
	end
	function P.zone(name: string, j: string, art: string, g: { number }, o: { number })
		table.insert(plan.zonen, { name = name, j = plan.nr[j], art = art, g = Vector3.new(g[1], g[2], g[3]), cf = lage(o[1], o[2], o[3], if o[4] then { o[4], o[5], o[6] } else nil) })
	end
	return P
end

-- Ruhelage jedes Gelenks, vom Fuß aus
function W.ruhe(plan: Plan): { CFrame }
	local l: { CFrame } = {}
	for i, g in plan.gelenke do l[i] = if g.eltern > 0 then l[g.eltern] * g.ruhe else g.ruhe end
	return l
end

-- ---------- Warnflächen ----------
-- kreis (pos, r) · ring (pos, r0, r) · bahn (pos, dir, lang, breit) · faecher (pos, dir, r, winkel). pos liegt auf dem Boden, auf dem die Fläche gemalt ist.
-- p = Körpermitte eines Roboters (2,3 Studs über seinen Füßen). gnade: So weit vom Rand entfernt trifft es noch nicht.
W.OBEN, W.UNTEN = 5.5, 1.6 -- Springen hilft nicht (der Schlag reicht so hoch), aber auf einer Mauer darüber steht man sicher
function W.drin(f: any, p: Vector3, gnade: number?): boolean
	local g = gnade or 0
	local y = p.Y - 2.3 - f.pos.Y
	if y > W.OBEN or y < -W.UNTEN then return false end
	local x, z = p.X - f.pos.X, p.Z - f.pos.Z
	if f.form == "bahn" then
		local a, q = x * f.dir.X + z * f.dir.Z, -x * f.dir.Z + z * f.dir.X
		return a >= g and a <= f.lang - g and math.abs(q) <= f.breit / 2 - g
	end
	local d = math.sqrt(x * x + z * z)
	if d > f.r - g then return false end
	if f.form == "ring" then return d >= f.r0 + g end
	if f.form == "faecher" then
		if d < 2 then return true end -- direkt am Boss: dort ist der Fächer schmaler als ein Roboter
		local w = math.acos(math.clamp((x * f.dir.X + z * f.dir.Z) / d, -1, 1))
		return w <= f.winkel / 2 - math.min(0.4, g / d)
	end
	return true
end
-- So weit muss man vom ungünstigsten Punkt aus laufen, um herauszukommen
function W.ausweg(f: any): number
	if f.form == "bahn" then return f.breit / 2 end
	if f.form == "ring" then return (f.r - f.r0) / 2 end
	if f.form == "faecher" then return f.r * math.sin(math.min(f.winkel, math.pi) / 2) / (1 + math.sin(math.min(f.winkel, math.pi) / 2)) end -- Radius des größten Kreises im Fächer
	return f.r
end

return W
