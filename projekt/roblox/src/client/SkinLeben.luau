--!strict
-- Zieht den Robotern im Match und in der Lobby ihren Skin an und hält ihn in Bewegung: Muster, Flügel, Umhänge, Umlaufbahnen, Funken, Licht (SkinBild.luau).
-- Der Server schreibt nur die Nummer des Skins an die Figur („Skin“); gebaut und bewegt wird allein auf dem eigenen Rechner.
-- Auch die Hüte leben hier (HutBau.luau): Propeller, Bommel, Bänder und Flammen hängen an Gelenken, die nur auf diesem Rechner verstellt werden.
-- Rechenzeit: weit weg wird nichts gebaut, nah jedes Bild bewegt, mittel jedes 3. Bild; Lichter nur auf „Hoch“ und nur bei den nächsten drei Robotern.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local SkinBild = require(RS.Shared.SkinBild)
local HutBau = require(RS.Shared.HutBau)
local Leistung = require(script.Parent.Leistung)

local L = {}
L.WEIT = { 45, 80, 120 } -- bis zu diesem Abstand trägt ein Roboter Muster und Anbauten (je Grafikstufe)
L.HOECHSTENS = { 3, 6, 12 } -- so viele Roboter gleichzeitig
L.LICHTER = 3
L.HUT_WEIT = { 25, 45, 70 } -- bis hierher bewegt sich ein Hut (je Grafikstufe); weiter weg steht er still
L.HUT_ZAHL = { 2, 5, 10 }
type Rec = { figur: Model, wurzel: BasePart?, nr: number, kleid: any?, stufe: number, weit: number, rang: number, fertigAb: number, nah: boolean, ich: boolean, an: boolean,
	hut: HutBau.Leben?, hutAb: number, hutAn: boolean, hutZeit: number, blick: Vector3 }
local liste: { Rec } = {}
L.liste = liste

local function gekommen(m: Instance)
	if not m:IsA("Model") then return end
	local nr, hut = m:GetAttribute("Skin"), m:GetAttribute("HutNr")
	if type(nr) ~= "number" and type(hut) ~= "number" then return end
	for _, r in liste do if r.figur == m then return end end
	-- kurz warten: Die Teile einer Figur können einen Augenblick nach ihr ankommen
	local bald = os.clock() + 0.3
	table.insert(liste, { figur = m, wurzel = nil, nr = if type(nr) == "number" then nr else 0, kleid = nil, stufe = 0, weit = 1e9, rang = 1e9, fertigAb = if type(nr) == "number" then bald else math.huge, nah = false, ich = false, an = true,
		hut = nil, hutAb = if type(hut) == "number" then bald else math.huge, hutAn = false, hutZeit = 0, blick = Vector3.zero })
end

local function ausziehen(r: Rec)
	if r.kleid then
		r.kleid.aus() -- umgeformte Grundteile des Roboters zurückstellen
		r.kleid.ordner:Destroy()
		r.kleid = nil
	end
end

local ordnenAb, bildNr = 0, 0
local function ordnen(t: number, cam: Camera)
	local pos = cam.CFrame.Position
	local char = Players.LocalPlayer and Players.LocalPlayer.Character
	local stufe = math.clamp(Leistung.stufe, 1, 3)
	for i = #liste, 1, -1 do
		local r = liste[i]
		if not r.figur.Parent then
			ausziehen(r) -- wer nur ausgehängt statt zerstört wurde, bliebe sonst für immer in SkinBild.getragen stehen
			table.remove(liste, i)
			continue
		end
		r.wurzel = r.figur.PrimaryPart or r.figur:FindFirstChild("HumanoidRootPart") :: BasePart?
		r.weit = if r.wurzel then (r.wurzel.Position - pos).Magnitude else 1e9
		r.ich = r.figur == char
		-- Wer schon etwas trägt, behält seinen Platz, bis ein anderer deutlich näher ist: sonst flackern Flügel und Umhänge beim Überholen
		r.rang = if r.kleid then r.weit * 0.8 else r.weit
	end
	table.sort(liste, function(a: Rec, b: Rec) return a.rang < b.rang end)
	local gebaut, traegt, lichter, huete = 0, 0, 0, 0
	for _, r in liste do
		-- In der Ich-Sicht sieht man sich selbst nicht: kein Muster vor der Kamera. Bei großen Robotern (Koloss) sitzt sie weiter weg von der Körpermitte
		local mass = r.figur:GetAttribute("Mass")
		local ichSicht = r.ich and r.weit < 3 * math.max(1, if type(mass) == "number" then mass else 1)
		local soll = r.weit < L.WEIT[stufe] * (if r.kleid then 1.15 else 1) and traegt < math.ceil(L.HOECHSTENS[stufe] * Leistung.je(1, 1, 0.8, 0.6)) and not ichSicht and t >= r.fertigAb
		if soll then traegt += 1 end
		if r.kleid and (not soll or r.stufe ~= stufe) then ausziehen(r) end
		if soll and not r.kleid and gebaut < 1 and r.figur:FindFirstChild("Bauch") and r.figur:FindFirstChild("SchieneR") and r.figur:FindFirstChild("Kuppel") then
			gebaut += 1 -- einer je Durchgang: kein Ruckler, wenn alle zugleich einsteigen
			r.stufe = stufe
			r.kleid = SkinBild.anziehen(r.figur, r.nr, stufe)
			if not r.kleid then r.fertigAb = math.huge end -- dieser Skin hat keine Anbauten
		end
		r.nah = r.weit < (if stufe >= 3 then Leistung.je(45, 36, 28, 22) else 25)
		local k = r.kleid
		if k then
			local an = r.weit < 60
			if an ~= r.an then
				r.an = an
				k.sichtbar(an)
			end
			for _, l in k.licht do
				lichter += 1
				l.Enabled = lichter <= Leistung.je(L.LICHTER, 2, 1, 0) and r.weit < 50
			end
		end
		r.hutAn = r.weit < L.HUT_WEIT[stufe] and huete < L.HUT_ZAHL[stufe] and not ichSicht and t >= r.hutAb
		if r.hutAn then
			local m = r.figur:FindFirstChild("Hut")
			if not r.hut or r.hut.modell ~= m then
				r.hut = HutBau.leben(m)
				if not r.hut then r.hutAb = t + 1 end -- noch nicht ganz angekommen (oder ein Blender-Hut, der stillsteht)
			end
			if r.hut then huete += 1 else r.hutAn = false end
		end
	end
end

-- Hut im Takt der Figur: Tempo aus ihrer Sicht, dazu wie schnell sie sich dreht
local function hutBild(r: Rec, h: HutBau.Leben, w: BasePart, t: number)
	local dt = math.clamp(t - r.hutZeit, 1e-3, 0.1)
	r.hutZeit = t
	local cf = w.CFrame
	local b, a = cf.LookVector, r.blick
	r.blick = b
	local dreh = if a == Vector3.zero then 0 else (a.Z * b.X - a.X * b.Z) / dt
	h.bild(t + r.nr * 1.37, dt, cf:VectorToObjectSpace(w.AssemblyLinearVelocity), dreh)
end

-- ---------- Der Hut fliegt davon, wenn sein Träger zerfällt (Regung.zerfall) ----------
type Flug = { modell: Model, kern: Part, hut: HutBau.Leben?, teile: { BasePart }, durch: { number }, steigt: boolean, start: number, zeit: number }
local fluege: { Flug } = {}
L.fluege = fluege
L.FLIEGT = { 0, 2, 4 } -- so viele gleichzeitig (je Grafikstufe)
local FLUGDAUER = 2.6
local STEIGT: { [number]: boolean } = { [9] = true, [10] = true, [25] = true, [27] = true } -- Heiligenschein, Propeller, Leuchtring und Rakete fallen nicht, sie steigen auf
-- kuppel = Lage des Kopfes, ak = Leuchtfarbe, s = Größe des Roboters, v = Anfangstempo
function L.hutFliegt(nr: number, kuppel: CFrame, ak: Color3, s: number, v: Vector3)
	local cam = workspace.CurrentCamera
	if #fluege >= L.FLIEGT[math.clamp(Leistung.stufe, 1, 3)] or not cam or (cam.CFrame.Position - kuppel.Position).Magnitude > 70 then return end
	local m = Instance.new("Model")
	m.Name = "HutFlug"
	-- unsichtbarer flacher Kern: Mit ihm landet der Hut auf der Krempe und nicht auf jeder Kugel einzeln
	local kern = Instance.new("Part")
	kern.Name = "Kern"
	kern.Size = Vector3.new(1, 0.35, 1) * s
	kern.Transparency = 1
	kern.CanCollide, kern.CanQuery, kern.CanTouch, kern.CastShadow = false, false, false, false
	kern.CustomPhysicalProperties = PhysicalProperties.new(0.01, 0.6, 0.3, 1, 1) -- fast ohne Gewicht: schiebt niemanden
	kern.CFrame = kuppel * CFrame.new(0, 0.62 * s, 0)
	kern.Parent = m
	m.PrimaryPart = kern
	local hut = HutBau.bauen(kern, CFrame.new(), nr, ak, s)
	if not hut then return end
	hut.Parent = m
	local teile: { BasePart }, durch: { number } = {}, {}
	for i, t in hut:GetChildren() do
		if t:IsA("BasePart") then
			table.insert(teile, t)
			table.insert(durch, t.Transparency)
		end
	end
	m.Parent = workspace:FindFirstChild("Effekte") or workspace
	local steigt = STEIGT[nr] == true
	kern.AssemblyLinearVelocity = v
	kern.AssemblyAngularVelocity = if steigt then Vector3.new(0, 4, 0) else Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 16
	local t = os.clock()
	table.insert(fluege, { modell = m, kern = kern, hut = HutBau.leben(hut), teile = teile, durch = durch, steigt = steigt, start = t, zeit = t })
end

local function flugBild(t: number)
	for i = #fluege, 1, -1 do
		local f = fluege[i]
		local alter = t - f.start
		if alter >= FLUGDAUER or not f.kern.Parent then
			f.modell:Destroy()
			table.remove(fluege, i)
			continue
		end
		-- erst weg vom Kopf, dann gegen Boden und Wände stoßen
		if alter > 0.15 and not f.steigt then f.kern.CanCollide = true end
		local v = f.kern.AssemblyLinearVelocity
		if f.steigt then f.kern.AssemblyLinearVelocity = Vector3.new(v.X * 0.96, 5 + 9 * alter, v.Z * 0.96) end
		if f.hut then f.hut.bild(t, t - f.zeit, (f.kern.CFrame:VectorToObjectSpace(v))) end
		f.zeit = t
		local rest = FLUGDAUER - alter
		if rest < 0.5 then
			for k, p in f.teile do p.Transparency = math.max(f.durch[k], 1 - rest * 2) end
		end
	end
end

L.bewegt, L.huete = 0, 0 -- so viele Figuren und Hüte im letzten Bild (für die Prüfung)
-- Gleich im nächsten Bild nachsehen, wer einen Skin braucht. figur: Sie steht schon ganz da (die Siegerehrung baut ihre Roboter selbst) und muss nicht warten.
function L.eilt(figur: Model?)
	ordnenAb = 0
	for _, r in liste do
		if r.figur == figur then
			r.fertigAb, r.hutAb = math.min(r.fertigAb, os.clock()), math.min(r.hutAb, os.clock())
		end
	end
end
function L.bild(_dt: number)
	local cam = workspace.CurrentCamera
	if not cam then return end
	local t = os.clock()
	bildNr += 1
	if t >= ordnenAb then
		ordnenAb = t + (if ordnenAb == 0 then 0.075 else 0.15) -- um einen halben Takt versetzt zu AuraLeben.luau: nicht beide im selben Bild
		ordnen(t, cam)
	end
	flugBild(t)
	L.bewegt, L.huete = 0, 0
	local ccf = cam.CFrame
	for i, r in liste do
		local k = r.kleid
		local w = r.wurzel
		if not (k or r.hutAn) or not w or not (r.nah or (bildNr + i) % 3 == 0) then continue end
		if r.weit > 8 and ccf:PointToObjectSpace(w.Position).Z > 4 then continue end -- hinter der Kamera
		if k then
			L.bewegt += 1
			k.bild(t + r.nr * 1.37, w.AssemblyLinearVelocity.Magnitude)
		end
		if r.hutAn and r.hut then
			L.huete += 1
			hutBild(r, r.hut, w, t)
		end
	end
end

-- Die Denkmäler der Lobby tragen ihren Skin ebenso (sie kommen nach und nach in die Halle)
local function halle(l: Instance)
	if l.Name ~= "Lobby" then return end
	for _, m in l:GetChildren() do
		if m.Name == "Statue" then gekommen(m) end
	end
	l.ChildAdded:Connect(function(m: Instance)
		if m.Name == "Statue" then gekommen(m) end
	end)
end

function L.start()
	for _, m in workspace:GetChildren() do
		gekommen(m)
		halle(m)
	end
	workspace.ChildAdded:Connect(function(m: Instance)
		gekommen(m)
		halle(m)
	end)
	RunService.PreSimulation:Connect(L.bild)
end

return L
