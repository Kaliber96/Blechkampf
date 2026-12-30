--!strict
-- Raketenfeld: die Zierde (Bretter, Säcke, Möbelkleinkram, Draht, Lampen). Der Server baut nur, woran man stößt; alles andere baut hier jeder Rechner selbst –
-- mit demselben Bauplan (shared/RkBau.luau, shared/RkRaum.luau), nur so viel, wie die Grafik-Stufe erlaubt, und in kleinen Happen je Bild.
--   Hoch: alles. Mittel: ohne „Feinheit“, Säcke am Stück. Niedrig: nur Leuchtendes und Großes (RkBau.sichtbar).
-- Kleines liegt in Zellen von 48 Studs. Weit weg sieht man es im Dunst nicht: Die Zelle wird abgehängt und kommt zurück, wenn man näher kommt.
-- Auf „Niedrig“ werden weit weg auch die Möbel in den Räumen (hineinsehen kann von dort niemand) und dünne Pfähle ausgeblendet; beides bleibt fest.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local RkBau = require(RS:WaitForChild("Shared"):WaitForChild("RkBau"))
local RkRaum = require(RS:WaitForChild("Shared"):WaitForChild("RkRaum"))
local Leistung = require(script.Parent.Leistung)
local Kartenstoff = require(script.Parent.Kartenstoff)

local Z = {}
Z.fertig = true
Z.JE_BILD = 160 -- so viele Teile höchstens in einem Bild
Z.WEIT = { 230, 150, 90 } -- so weit sieht man Kleines auf Hoch, Mittel, Niedrig
Z.GROSS = { 12, 12, 20 } -- ab dieser Länge ist ein Teil immer da
Z.DUENN = 0.7 -- so dick darf ein fester Pfahl höchstens sein, damit „Niedrig“ ihn weit weg ausblendet
Z.JE_TAKT = 8 -- so viele Zellen höchstens auf einmal
local ZELLE, RAND = 48, 16

type Zelle = { x: number, z: number, o: Model?, moebel: { BasePart }, da: boolean }
local karte: Instance? = nil
local stufe = 0
local ordner: Instance? = nil
local zellen: { [number]: Zelle } = {}
local lauf = 0

local function zelle(p: Vector3): Zelle
	local ix, iz = math.floor(p.X / ZELLE), math.floor(p.Z / ZELLE)
	local nr = ix * 1000 + iz
	local alt = zellen[nr]
	if alt then return alt end
	local e: Zelle = { x = (ix + 0.5) * ZELLE, z = (iz + 0.5) * ZELLE, o = nil :: Model?, moebel = {}, da = true }
	zellen[nr] = e
	return e
end
local function zeigen(e: Zelle, da: boolean)
	e.da = da
	if e.o then e.o.Parent = if da then ordner else nil end
	for _, t in e.moebel do t.LocalTransparencyModifier = if da then 0 else 1 end
end
local function weg()
	lauf += 1
	for _, e in zellen do
		if not e.da then zeigen(e, true) end
		if e.o then e.o:Destroy() end
	end
	table.clear(zellen)
	if ordner then ordner:Destroy() end
	ordner = nil
	Z.fertig = true
end
-- Ein dünner Pfahl (Zaun, Draht, Geländer): Er gibt keine Deckung, von weit weg fehlt er niemandem. Fässer, Kisten, Säcke bleiben immer sichtbar.
local function duenn(t: BasePart): boolean
	local a, b, c = t.Size.X, t.Size.Y, t.Size.Z
	local lang = math.max(a, b, c)
	return lang < 7 and a + b + c - lang - math.min(a, b, c) <= Z.DUENN and t.Material ~= Enum.Material.Neon
end
local function bauen(s: number, k: Instance)
	local meiner = lauf
	local o = Instance.new("Model")
	o.Name = "Feldzierde"
	o.Parent = workspace
	ordner = o
	Z.fertig = false
	local n = 0
	local zeit = Leistung.bauzeit(function(): boolean return lauf == meiner end)
	local gross = Z.GROSS[4 - s]
	RkBau.zierde(o, s, RkRaum.einrichten, function(): boolean
		n += 1
		if n % Z.JE_BILD == 0 then task.wait() end
		return lauf == meiner
	end, function(p: BasePart, lang: number): Instance
		if lang >= gross or (s > 1 and p.Material == Enum.Material.Neon) then return o end
		local e = zelle(p.Position)
		local m = e.o
		if not m then
			m = Instance.new("Model")
			m.Name = "Zelle"
			m.Parent = if e.da then o else nil
			e.o = m
		end
		return m :: Model
	end, function()
		-- Der Bauplan nennt auch alles, was der Server hinstellt: Ohne diese Pause stand das Bild 0,3 Sekunden, bis die erste Zierde kam (in Studio gemessen, 30.12.)
		if lauf == meiner then zeit.weiter() end
	end)
	if lauf ~= meiner then return end
	if s <= 1 then
		for _, t in k:GetChildren() do
			if t:IsA("BasePart") and (t.Name == "Moebel" or (t.Name == "Feld" and duenn(t))) then
				local e = zelle(t.Position)
				table.insert(e.moebel, t)
				if not e.da then t.LocalTransparencyModifier = 1 end
			end
		end
	end
	Z.fertig = true
end
-- Lädt ein Stoff erst nach dem Bauen, muss er auch auf die Zierde – samt der Zellen, die gerade abgehängt sind
function Kartenstoff.orte.Feldzierde(): { Instance }
	local l: { Instance } = {}
	if ordner then table.insert(l, ordner) end
	for _, e in zellen do if e.o and not e.da then table.insert(l, e.o) end end
	return l
end
-- Nahe Zellen zeigen, ferne abhängen. alles = ohne Grenze je Takt (Prüfungen, Bilder)
function Z.nah(alles: boolean?)
	local cam = workspace.CurrentCamera
	if not cam or not ordner then return end
	local p = cam.CFrame.Position
	local weit = Z.WEIT[4 - math.clamp(stufe, 1, 3)]
	local offen = if alles then math.huge else Z.JE_TAKT
	for _, e in zellen do
		local d = math.max(math.abs(e.x - p.X), math.abs(e.z - p.Z)) - ZELLE / 2
		local da = if e.da then d < weit + RAND else d < weit
		if da ~= e.da then
			zeigen(e, da)
			offen -= 1
			if offen <= 0 then return end
		end
	end
end
function Z.pruefen()
	local k = Leistung.karte()
	local s = Leistung.stufe
	if k == karte and s == stufe then return Z.nah() end
	karte, stufe = k, s
	weg()
	if k and k:GetAttribute("Feld") then task.spawn(bauen, s, k) end
end
function Z.start()
	local zeit = 0
	RunService.Heartbeat:Connect(function(dt: number)
		zeit += dt
		if zeit < 0.2 then return end
		zeit = 0
		Z.pruefen()
	end)
end

return Z
