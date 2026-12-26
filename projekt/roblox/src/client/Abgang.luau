--!strict
-- Abschuss-Effekte: So zerfällt ein Roboter, den jemand mit einem Effekt besiegt hat. Alle sehen denselben (Merkmal „KaufEffekt“ am Spieler, setzt nur
-- der Server). Die Teile des Roboters kommen wie immer aus Regung.zerfall, hier werden sie umgefärbt; dazu fliegen kleine Stückchen aus einem
-- festen Vorrat auf einer gerechneten Bahn (AbgangBahn.luau). Nur Bild und ein leiser Ton: kein Licht, kein Stoß, keine Kugel bleibt hängen.
-- Zombies, der eigene Absturz und Abschüsse von Bots sehen immer normal aus. Abschalten: Menü „Profil“.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Zier = require(RS.Shared.Zier)
local Bahn = require(RS.Shared.AbgangBahn)
local _ = require(RS.Shared.Kaufteile) -- hängt die Effekte aus dem Laden an Zier.EFFEKTE
local Leistung = require(script.Parent.Leistung)
local Regung = require(script.Parent.Regung)
local Ton = require(script.Parent.Ton)

local A = {}
A.an = true -- Einstellung des Spielers
A.VORRAT = { 32, 72, 150 } -- so viele Stückchen gibt es auf Niedrig, Mittel, Hoch höchstens zugleich, egal wie viele Roboter gerade zerfallen
A.WEIT = 150 -- weiter weg bleibt es beim Umfärben der Teile
local LAGER = CFrame.new(0, 20000, 90)
local NICHTS = Vector3.new(0.05, 0.05, 0.05)

type Fliegt = { teil: Part, s: Bahn.Stueck, start: number, mitte: CFrame, stufe: number }
type Glut = { w: any, start: number, grund: Color3, f: { Color3 }, eis: boolean, letzte: number }
local frei: { Part } = {}
local fliegt: { Fliegt } = {}
local glut: { Glut } = {}
local gebaut = 0
A.fliegt = fliegt -- für die Prüfungen
function A.gebaut(): number return gebaut end

local function bauen(): Part
	local p = Instance.new("Part")
	p.Name = "Abgang"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = NICHTS
	p.CFrame = LAGER
	p.Parent = workspace:FindFirstChild("Effekte") or workspace
	gebaut += 1
	return p
end
local function nehmen(): Part?
	while true do
		local p = table.remove(frei)
		if not p then break end
		if p.Parent then return p end
		gebaut -= 1 -- mit seinem Ordner verschwunden
	end
	return if gebaut < A.VORRAT[Leistung.stufe] then bauen() else nil
end
local FORM: { [string]: Enum.PartType } = { Q = Enum.PartType.Block, K = Enum.PartType.Ball, Z = Enum.PartType.Cylinder }

-- Welcher Effekt gehört zu dieser Meldung „kill“? nil = zerfällt wie immer
function A.fuer(e: any): Zier.Stueck?
	if not A.an or type(e) ~= "table" or e.zombie then return nil end
	local id = tonumber(e.taeterId)
	if not id or id == e.opferId then return nil end
	local sp = Players:GetPlayerByUserId(id)
	local x = if sp then Zier.stueck("e", sp:GetAttribute("KaufEffekt")) else nil
	return if x and x.art and Bahn.ARTEN[x.art] then x else nil
end

local function zufall(): number return math.random() end
local strahl = RaycastParams.new()
strahl.FilterType = Enum.RaycastFilterType.Include
-- Boden unter dem Roboter, von seiner Mitte aus gemessen
local function boden(pos: Vector3): number
	local l: { Instance } = {}
	for _, n in { "Karte", "Lobby" } do
		local o = workspace:FindFirstChild(n)
		if o then table.insert(l, o) end
	end
	strahl.FilterDescendantsInstances = l
	local hit = workspace:Raycast(pos, Vector3.new(0, -14, 0), strahl)
	return if hit then hit.Position.Y - pos.Y else -14
end

-- Teile des Roboters: verglühen, gefrieren oder gehen gleich in den Stückchen auf
local function wrack(x: Zier.Stueck, art: Bahn.Art): (any) -> ()
	local nr = 0
	return function(w: any)
		nr += 1
		local p: Part = w.teil
		if art.wrack == "weg" then
			p.Color = x.f[(nr - 1) % #x.f + 1]
			p.Material = art.stoff
			w.bis = math.min(w.bis, w.start + 0.42)
			return
		end
		w.bis = math.min(w.bis, w.start + Bahn.DAUER - 0.3 * math.random())
		local eis = art.wrack == "eis"
		if eis then p.Material = Enum.Material.Ice else p.Material = Enum.Material.Neon end
		table.insert(glut, { w = w, start = w.start, grund = p.Color, f = x.f, eis = eis, letzte = -1 })
	end
end

-- Statt Regung.zerfall aufrufen (Main.client.luau). Gleiche Antwort: true = in seine eigenen Teile zerfallen
function A.abschuss(e: any): boolean
	local x = A.fuer(e)
	if not x or typeof(e.pos) ~= "Vector3" then return Regung.zerfall(e) end
	local art = Bahn.ARTEN[x.art :: string]
	local da = Regung.zerfall(e, wrack(x, art))
	local cam = workspace.CurrentCamera
	local weit = if cam then (cam.CFrame.Position - e.pos).Magnitude else math.huge
	if weit > A.WEIT then return da end
	Ton.ton(art.ton, 0.94 + math.random() * 0.12, 0.4, e.pos, 70)
	-- Je mehr schon fliegt, desto weniger kommt dazu: Acht Abschüsse kurz hintereinander kosten kaum mehr als drei
	local grenze = A.VORRAT[Leistung.stufe]
	local voll = #fliegt / grenze
	local zahl = art.zahl[Leistung.stufe] * (1 - 0.8 * voll) * (if weit > 70 then 0.5 else 1)
	if Leistung.stufe >= 3 then zahl *= Leistung.je(1, 0.85, 0.7, 0.6) end
	local unten = boden(e.pos)
	local mitte = CFrame.new(e.pos)
	local jetzt = os.clock()
	for i = 1, math.floor(zahl + 0.5) do
		local p = nehmen()
		if not p then break end
		local s = Bahn.neu(x.art :: string, i, x.f, unten, zufall)
		p.Shape = FORM[art.form]
		p.Material = art.stoff
		p.Transparency = art.durch
		p.Reflectance = art.spiegel
		p.Color = s.f
		local lage, gross = Bahn.lage(s, 0)
		local stufe = Bahn.stufe(gross)
		p.Size = s.g * stufe
		p.CFrame = mitte * lage
		table.insert(fliegt, { teil = p, s = s, start = jetzt, mitte = mitte, stufe = stufe })
	end
	return da
end

local teile: { BasePart }, orte: { CFrame } = {}, {}
local function glutBild(t: number)
	for i = #glut, 1, -1 do
		local g = glut[i]
		-- Wurde das Teil schon für den nächsten Roboter gebraucht, gehört es nicht mehr hierher
		if g.w.frei or g.w.start ~= g.start or not g.w.teil.Parent then
			glut[i] = glut[#glut]
			glut[#glut] = nil
		elseif t - g.letzte >= 0.06 then
			g.letzte = t
			local seit = t - g.start
			if not g.eis then
				g.w.teil.Color = Bahn.glut(g.f, g.grund, seit)
			elseif seit < 0.5 then
				g.w.teil.Color = g.grund:Lerp(g.f[1], math.min(1, seit / 0.3))
			end
		end
	end
end
-- Hat hier jemand einen Effekt, entstehen die Stückchen schon vorher, ein paar je Bild: So hakt es beim ersten Abschuss nicht
local schauAb, bereit = 0, false
local function vorbereiten(t: number)
	if t >= schauAb then
		schauAb = t + 2
		local wer = false
		if A.an then
			for _, sp in Players:GetPlayers() do
				if sp:GetAttribute("KaufEffekt") then wer = true end
			end
		end
		if wer and not bereit then
			local namen = {}
			for _, a in Bahn.ARTEN do table.insert(namen, a.ton) end
			task.spawn(Ton.nameVorladen, namen)
		end
		bereit = bereit or wer
	end
	if not bereit then return end
	for _ = 1, 3 do
		if gebaut >= A.VORRAT[Leistung.stufe] // 2 then break end
		table.insert(frei, bauen())
	end
end
function A.bild(_dt: number)
	local t = os.clock()
	vorbereiten(t)
	if #glut > 0 then glutBild(t) end
	if #fliegt == 0 then return end
	table.clear(teile)
	table.clear(orte)
	for i = #fliegt, 1, -1 do
		local x = fliegt[i]
		local p = x.teil
		local lage, gross = Bahn.lage(x.s, t - x.start)
		if gross <= 0 or not A.an or not p.Parent then
			fliegt[i] = fliegt[#fliegt]
			fliegt[#fliegt] = nil
			p.CFrame = LAGER
			table.insert(frei, p)
			continue
		end
		local stufe = Bahn.stufe(gross)
		if stufe ~= x.stufe then
			x.stufe = stufe
			p.Size = x.s.g * stufe
		end
		table.insert(teile, p)
		table.insert(orte, x.mitte * lage)
	end
	if #teile > 0 then workspace:BulkMoveTo(teile, orte, Enum.BulkMoveMode.FireCFrameChanged) end
	-- Grafik heruntergestellt: Überzählige verschwinden
	while gebaut > A.VORRAT[Leistung.stufe] and #frei > 0 do
		(table.remove(frei) :: Part):Destroy()
		gebaut -= 1
	end
end

-- Neuer eigener Spielstand: Einstellung übernehmen
function A.profil(p: any)
	if type(p) == "table" and type(p.ein) == "table" then A.an = p.ein.ae ~= 0 end
end

function A.start()
	RunService.RenderStepped:Connect(A.bild)
end

return A
