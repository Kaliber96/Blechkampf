--!strict
-- Zieht den Robotern im Match und in der Lobby ihren Skin an und hält ihn in Bewegung: Muster, Flügel, Umhänge, Umlaufbahnen, Funken, Licht (SkinBild.luau).
-- Der Server schreibt nur die Nummer des Skins an die Figur („Skin“); gebaut und bewegt wird allein auf dem eigenen Rechner.
-- Rechenzeit: weit weg wird nichts gebaut, nah jedes Bild bewegt, mittel jedes 3. Bild; Lichter nur auf „Hoch“ und nur bei den nächsten drei Robotern.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local SkinBild = require(RS.Shared.SkinBild)
local Leistung = require(script.Parent.Leistung)

local L = {}
L.WEIT = { 45, 80, 120 } -- bis zu diesem Abstand trägt ein Roboter Muster und Anbauten (je Grafikstufe)
L.HOECHSTENS = { 3, 6, 12 } -- so viele Roboter gleichzeitig
L.LICHTER = 3
type Rec = { figur: Model, wurzel: BasePart?, nr: number, kleid: any?, stufe: number, weit: number, rang: number, fertigAb: number, nah: boolean, ich: boolean, an: boolean }
local liste: { Rec } = {}
L.liste = liste

local function gekommen(m: Instance)
	if not m:IsA("Model") then return end
	local nr = m:GetAttribute("Skin")
	if type(nr) ~= "number" then return end
	for _, r in liste do if r.figur == m then return end end
	-- kurz warten: Die Teile einer Figur können einen Augenblick nach ihr ankommen
	table.insert(liste, { figur = m, wurzel = nil, nr = nr, kleid = nil, stufe = 0, weit = 1e9, rang = 1e9, fertigAb = os.clock() + 0.3, nah = false, ich = false, an = true })
end

local function ausziehen(r: Rec)
	if r.kleid then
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
	local gebaut, traegt, lichter = 0, 0, 0
	for _, r in liste do
		-- In der Ich-Sicht sieht man sich selbst nicht: kein Muster vor der Kamera
		local soll = r.weit < L.WEIT[stufe] * (if r.kleid then 1.15 else 1) and traegt < L.HOECHSTENS[stufe] and not (r.ich and r.weit < 3) and t >= r.fertigAb
		if soll then traegt += 1 end
		if r.kleid and (not soll or r.stufe ~= stufe) then ausziehen(r) end
		if soll and not r.kleid and gebaut < 1 and r.figur:FindFirstChild("Bauch") and r.figur:FindFirstChild("SchieneR") and r.figur:FindFirstChild("Kuppel") then
			gebaut += 1 -- einer je Durchgang: kein Ruckler, wenn alle zugleich einsteigen
			r.stufe = stufe
			r.kleid = SkinBild.anziehen(r.figur, r.nr, stufe)
			if not r.kleid then r.fertigAb = math.huge end -- dieser Skin hat keine Anbauten
		end
		r.nah = r.weit < (if stufe >= 3 then 45 else 25)
		local k = r.kleid
		if k then
			local an = r.weit < 60
			if an ~= r.an then
				r.an = an
				k.sichtbar(an)
			end
			for _, l in k.licht do
				lichter += 1
				l.Enabled = lichter <= L.LICHTER and r.weit < 50
			end
		end
	end
end

L.bewegt = 0 -- so viele Figuren im letzten Bild (für die Prüfung)
function L.bild(_dt: number)
	local cam = workspace.CurrentCamera
	if not cam then return end
	local t = os.clock()
	bildNr += 1
	if t >= ordnenAb then
		ordnenAb = t + 0.15
		ordnen(t, cam)
	end
	L.bewegt = 0
	local ccf = cam.CFrame
	for i, r in liste do
		local k = r.kleid
		local w = r.wurzel
		if not k or not w or not (r.nah or (bildNr + i) % 3 == 0) then continue end
		if r.weit > 8 and ccf:PointToObjectSpace(w.Position).Z > 4 then continue end -- hinter der Kamera
		L.bewegt += 1
		k.bild(t + r.nr * 1.37, w.AssemblyLinearVelocity.Magnitude)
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
