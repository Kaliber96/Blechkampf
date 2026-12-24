--!strict
-- Fernleben (22.12.): Vögel kreisen über der Karte, die Flügel der Windräder drehen sich. Bewegt wird nur auf dem eigenen Rechner.
-- Die Teile stellt der Server auf (Horizont.luau, Ordner „Fern“); hier bekommen höchstens 18 davon je Bild einen neuen Ort – mehr geschieht nicht.
-- Auf „Niedrig“ steht alles still (die Vögel nimmt Leistung.luau dort ganz weg), ohne Karte ruht das Modul.
local RunService = game:GetService("RunService")
local Leistung = require(script.Parent.Leistung)
local Leben = require(script.Parent.Leben)

local F = {}
type Vogel = { leib: BasePart, fluegel: { { teil: BasePart, seite: number } }, r: number, hoch: number, w: number, takt: number }
type Fluegel = { teil: BasePart, nabe: CFrame, arm: number }
local voegel: { Vogel } = {}
local raeder: { Fluegel } = {}
F.bewegt = 0 -- so viele Teile im letzten Bild (für die Prüfung)

local TEMPO = 10 -- Studs je Sekunde
local DREHUNG = 0.7 -- Windrad: Bogenmaß je Sekunde

local ordner: Instance? = nil
local zahl = 0
local function suchen(t: number)
	local karte = workspace:FindFirstChild("Karte")
	local zier = karte and karte:FindFirstChild("Zierde")
	local fern = zier and zier:FindFirstChild("Fern")
	local liste = if fern then fern:GetChildren() else {}
	if fern == ordner and #liste == zahl then return end
	ordner, zahl = fern, #liste
	table.clear(voegel)
	table.clear(raeder)
	for _, k in liste do
		if not k:IsA("BasePart") then continue end
		local p = k.Position
		if k.Name == "Vogel" then
			table.insert(voegel, { leib = k, fluegel = {}, r = math.sqrt(p.X * p.X + p.Z * p.Z), hoch = p.Y, w = math.atan2(p.Z, p.X), takt = #voegel * 1.7 })
		elseif k.Name == "Windfluegel" then
			local arm = k.Size.Y / 2 + 0.5
			table.insert(raeder, { teil = k, nabe = k.CFrame * CFrame.new(0, -arm, 0) * CFrame.Angles(0, 0, -t * DREHUNG), arm = arm })
		end
	end
	-- jeder Flügel gehört zum nächsten Leib
	for _, k in liste do
		if k:IsA("BasePart") and k.Name == "Vogelfluegel" then
			local best: Vogel?, weit = nil, 4
			for _, v in voegel do
				local d = (v.leib.Position - k.Position).Magnitude
				if d < weit then best, weit = v, d end
			end
			if best then table.insert(best.fluegel, { teil = k, seite = if best.leib.CFrame:PointToObjectSpace(k.Position).X < 0 then -1 else 1 }) end
		end
	end
	for _, v in voegel do Leben.gefieder(v.leib, v.fluegel) end
end

local naechste = 0
function F.bild(dt: number)
	local t = os.clock()
	if t >= naechste then
		naechste = t + 1
		suchen(t)
	end
	F.bewegt = 0
	if Leistung.stufe < 2 or not ordner or not ordner.Parent then return end
	for _, v in voegel do
		v.w -= TEMPO / math.max(10, v.r) * math.min(dt, 0.1)
		-- mal kräftig schlagen, mal gleiten
		local kraft = math.clamp(math.sin(t * 0.5 + v.takt) * 1.6 + 0.3, 0, 1)
		local schlag = 0.12 + math.sin(t * 9 + v.takt * 3) * 0.6 * kraft
		local b = CFrame.new(math.cos(v.w) * v.r, v.hoch + math.sin(t * 0.7 + v.takt) * 1.2, math.sin(v.w) * v.r) * CFrame.Angles(0, -v.w, 0) * CFrame.Angles(0, 0, 0.22)
		v.leib.CFrame = b
		F.bewegt += 1
		for _, f in v.fluegel do
			f.teil.CFrame = b * CFrame.new(f.seite * 0.12, 0.1, 0) * CFrame.Angles(0, 0, f.seite * schlag) * CFrame.new(f.seite * f.teil.Size.X / 2, 0, 0)
			F.bewegt += 1
		end
	end
	for _, f in raeder do
		f.teil.CFrame = f.nabe * CFrame.Angles(0, 0, t * DREHUNG) * CFrame.new(0, f.arm, 0)
		F.bewegt += 1
	end
end

function F.start()
	RunService.PreSimulation:Connect(F.bild)
end

return F
