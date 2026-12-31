--!strict
-- Gestalt der Bosse. Der Server stellt nur eine schmale, unsichtbare Figur auf (B.figur): eine Wurzel, die läuft, und Trefferflächen, jede an einem Gelenk.
-- Das Sichtbare baut jeder Spieler selbst (B.bild, benutzt von client/Bossbild.luau) und bewegt die Trefferflächen mit: So trifft man genau das, was man sieht.
local W = require(script.Parent.BossWerk)
local Form = require(script.Parent.Form)
local Bau = require(script.Parent.Bau)

local B = {}
B.PLAENE = {} :: { [string]: W.Plan }
for _, f in { require(script.Parent.Bossform1), require(script.Parent.Bossform2), require(script.Parent.Bossform3), require(script.Parent.Bossform4) } :: { { [string]: W.Plan } } do
	for id, p in f do B.PLAENE[id] = p end
end
B.drin = W.drin
B.ausweg = W.ausweg
B.WURZEL = Vector3.new(3.2, 2.6, 3.2) -- was an Wände stößt; der Rest ist Bild und Trefferfläche
B.FUSS = 2.3 -- Mitte der Wurzel über dem Boden, wie bei jedem Roboter
B.TEILE = { 80, 140, 220 } -- höchstens so viele Teile je Grafik-Stufe

local function plan(id: string): W.Plan
	return B.PLAENE[id] or B.PLAENE.koenig
end
B.plan = plan
function B.hoehe(id: string): number return plan(id).hoehe end -- Körpermitte über dem Boden
function B.weite(id: string): number return plan(id).weite end -- so weit reicht der Körper von dort
-- Bei welchem Anteil des Lebens er sich umbaut
function B.phasen(id: string): { number } return plan(id).phasen or { 0.5 } end
-- Zu welchem Arm gehört diese Trefferfläche? („Arm_saegeL“, nur beim Haldentitan)
function B.arm(name: string): string? return string.match(name, "^Arm_(%a+)$") end
-- Ist ein Teil mit dieser Angabe (BossWerk.Teil.ph) in dieser Phase da?
function B.phaseDa(ph: number?, phase: number): boolean
	if ph == nil then return true end
	if ph == 1 then return phase == 1 elseif ph == 12 then return phase <= 2 end
	return phase >= ph
end
-- Wo liegt der Kern gerade (ungefähr: Die genaue Haltung rechnet jeder Spieler selbst), und wie weit darf ein gemeldeter Treffer danebenliegen?
function B.kern(id: string, wurzel: CFrame, hoch: number): (Vector3, number)
	local p = plan(id)
	return wurzel.Position + Vector3.new(0, hoch, 0) + wurzel.Rotation * p.kern, p.kernWeit
end

local FORM = { block = Enum.PartType.Block, walze = Enum.PartType.Cylinder, kugel = Enum.PartType.Ball } :: { [string]: Enum.PartType }

local function teil(art: string, name: string, g: Vector3): BasePart
	local p: BasePart
	if art == "keil" then
		p = Instance.new("WedgePart")
	else
		local q = Instance.new("Part")
		if FORM[art] then q.Shape = FORM[art] end
		p = q
	end
	p.Name = name
	p.Size = g
	p.CanCollide = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if art == "kegel" then Form.netz(p, "kegel") end
	return p
end

-- Figur für den Server: steht mit den Füßen bei 0/0/0
function B.figur(id: string, name: string): Model
	local p = plan(id)
	local m = Instance.new("Model")
	m.Name = name
	local w = Instance.new("Part")
	w.Name = "HumanoidRootPart"
	w.Size = B.WURZEL
	w.Transparency = 1
	w.CanCollide = true
	w.CanQuery = false
	w.CastShadow = false
	w.TopSurface = Enum.SurfaceType.Smooth
	w.BottomSurface = Enum.SurfaceType.Smooth
	w.CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0, 1, 1)
	w.CFrame = CFrame.new(0, B.FUSS, 0)
	w.Parent = m
	m.PrimaryPart = w
	local ruhe = W.ruhe(p)
	local fuss = CFrame.new(0, -B.FUSS, 0)
	for i, z in p.zonen do
		local t = teil(z.art, z.name, z.g)
		t.Transparency = 1
		t.CanQuery = true
		local ort = fuss * ruhe[z.j] * z.cf
		t.CFrame = w.CFrame * ort
		local g = Instance.new("Motor6D")
		g.Name = "Zone" .. i
		g.Part0, g.Part1 = w, t
		g.C0 = ort
		g.Parent = t
		t.Parent = m
	end
	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R15
	hum.HipHeight = 1.0
	hum.RequiresNeck = false
	hum.BreakJointsOnDeath = false
	hum.DisplayName = name
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.NameDisplayDistance = 0
	Bau.zustaende(hum)
	hum.MaxHealth = 100
	hum.Health = 100
	hum.UseJumpPower = false
	hum.JumpHeight = 3.85
	hum.Parent = m
	return m
end

export type Bildteil = { t: BasePart, d: W.Teil }
-- Sichtbare Teile für diese Grafik-Stufe, alle fest verankert (bewegt werden sie mit BulkMoveTo)
function B.bild(id: string, stufe: number): (Model, { Bildteil })
	local p = plan(id)
	local m = Instance.new("Model")
	m.Name = "Bossbild"
	local l: { Bildteil } = {}
	for _, d in p.teile do
		if d.st <= stufe then
			local t = teil(d.art, "T", d.g)
			t.Anchored = true
			t.CanQuery = false
			t.Color = d.f
			t.Material = d.m
			t.Transparency = d.t or 0
			t.CastShadow = d.st == 1 and stufe >= 3 and not d.glut and d.t == nil and d.g.Magnitude > 2.5
			t.Parent = m
			table.insert(l, { t = t, d = d })
		end
	end
	return m, l
end

return B
