--!strict
-- Parcoursbild (31.12.): der Spieler-Teil des Jump and Run in der Lobby (Zahlen: shared/Parcours.luau, Teile: server/Parcoursbau.luau, Prüfung: server/Parcourslauf.luau).
-- 1) Bewegt alle Räder, Haken, Pressen und Bleche nach der gemeinsamen Uhr – vor jedem Physik-Schritt, damit niemand durchrutscht.
-- 2) Nimmt die eigene Figur mit: Verankerte Teile, die ein Skript verschiebt, tragen in Roblox niemanden. Darum bekommt der Tritt dieselbe Geschwindigkeit wie ein
--    Förderband, und Roblox trägt die Figur. Nie die Figur selbst verschieben: In echtem Studio nachgemessen, kann sie dann nicht mehr laufen (0 statt 22 Studs je Sekunde).
-- 3) Wer fällt oder unter den Stampfer gerät, steht im selben Augenblick wieder am letzten Kontrollpunkt.
-- 4) Zeigt Zeit, Abschnitt und Bestzeit mit den Knöpfen „Zum Kontrollpunkt“ und „Abbrechen“.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local P = require(RS.Shared.Parcours)
local HM = require(RS.Shared.Hallenmass)
local Netz = require(RS.Shared.Netz)
local Sprache = require(RS.Shared.Sprache)
local Glas = require(script.Parent.Glas)
local Hud = require(script.Parent.Hud)
local Text = require(script.Parent.Text)
local Ton = require(script.Parent.Ton)

local B = {}
local V = Vector3.new
local ich = Players.LocalPlayer
local MITTE = CFrame.new(HM.MITTE)
local WEISS, GRAU, GRUEN, ROT = Color3.fromRGB(240, 244, 252), Color3.fromRGB(154, 166, 191), Color3.fromRGB(110, 255, 140), Color3.fromRGB(255, 40, 34)
local DUNKEL = Color3.fromRGB(70, 22, 22)
B.WEIT = 150 -- so weit von der Kamera bewegen sich die Teile
B.FERN = 75 -- weiter weg reicht jedes dritte Bild

local function uhr(): number return workspace:GetServerTimeNow() end

-- ---------- Teile ----------
type Ding = {
	nr: number, s: P.Station, m: Instance, neu: boolean,
	gruppen: { [string]: { t: { BasePart }, r: { CFrame } } }, tritt: BasePart?, warn: { BasePart }, ring: { BasePart },
	warnt: boolean?, gruen: boolean?, offen: boolean?, z: number, -- Zeit, für die es gerade steht
}
local dinge: { [number]: Ding } = {}
B.dinge = dinge
-- Lage jedes Teils zur Grundstellung seiner Station: einmal gemerkt, bevor es sich das erste Mal bewegt
local bezug: { [BasePart]: CFrame } = setmetatable({}, { __mode = "k" }) :: any
local farbe: { [BasePart]: Color3 } = setmetatable({}, { __mode = "k" }) :: any

local function lesen(d: Ding)
	d.neu = false
	d.gruppen, d.warn, d.ring, d.tritt, d.warnt, d.gruen = {}, {}, {}, nil, nil, nil
	local g = (MITTE * P.grund(d.s)):Inverse()
	for _, t in d.m:GetDescendants() do
		if not t:IsA("BasePart") then continue end
		if t.Name == "PcTritt" then d.tritt = t end
		if t.Name == "PcWarn" then table.insert(d.warn, t) elseif t.Name == "PcRing" then table.insert(d.ring, t) end
		farbe[t] = farbe[t] or t.Color
		local o = t.Parent
		if o and o ~= d.m then
			local e = d.gruppen[o.Name]
			if not e then
				e = { t = {}, r = {} }
				d.gruppen[o.Name] = e
			end
			bezug[t] = bezug[t] or g * t.CFrame
			table.insert(e.t, t)
			table.insert(e.r, bezug[t])
		end
	end
	if d.gruppen.Band then -- Reihenfolge der Mitnehmer ist gleich: Sie sehen alle gleich aus
		local e = d.gruppen.Band
		local quer = d.s.quer ~= nil
		for i, r in e.r do
			local p = r.Position
			e.r[i] = CFrame.new(if quer then 0 else p.X, p.Y, if quer then p.Z else 0) * r.Rotation
		end
	end
end
local function anmelden(m: Instance)
	if m.Name ~= "PcStation" then return end
	local nr: any = m:GetAttribute("Nr")
	local s = if type(nr) == "number" then P.STATIONEN[nr] else nil
	if not s then return end
	local d: Ding = { nr = nr, s = s, m = m, neu = true, gruppen = {}, warn = {}, ring = {}, z = 0 }
	dinge[nr] = d
	m.DescendantAdded:Connect(function() d.neu = true end) -- (Teile kommen über die Leitung manchmal nach ihrem Modell)
	m.DescendantRemoving:Connect(function() d.neu = true end) -- „Niedrig“ nimmt Zierteile weg
	m.AncestryChanged:Connect(function()
		if not m:IsDescendantOf(workspace) and dinge[nr] == d then dinge[nr] = nil end
	end)
end
local function halle(o: Instance)
	if o.Name ~= "Lobby" then return end
	o.ChildAdded:Connect(anmelden)
	for _, k in o:GetChildren() do anmelden(k) end
end

local teile: { BasePart } = {}
local orte: { CFrame } = {}
local traeger: { Ding } = {}
local function schieben(e: { t: { BasePart }, r: { CFrame } }?, wo: CFrame)
	if not e then return end
	local c = MITTE * wo
	for i, t in e.t do
		table.insert(teile, t)
		table.insert(orte, c * e.r[i])
	end
end
local function stellen(d: Ding, t: number)
	local s, g = d.s, d.gruppen
	d.z = t
	if s.bew == "kipp" then
		local _, traegt, warnt = P.kipp(s, t)
		schieben(g.Klappe, P.klappe(s, t))
		if d.tritt and d.offen ~= not traegt then
			d.offen = not traegt
			d.tritt.CanCollide = traegt
		end
		if warnt ~= d.warnt then
			d.warnt = warnt
			for _, w in d.warn do w.Color = if warnt then ROT else farbe[w] end
		end
	elseif s.presse then
		local hoch, warnt = P.stampf(s, t)
		-- kurz vor dem Schlag zittert er
		schieben(g.Ramme, P.grund(s) * CFrame.new(if warnt and hoch >= P.HUB then math.sin(t * 90) * 0.05 else 0, hoch, 0))
		if warnt ~= d.warnt then
			d.warnt = warnt
			for _, w in d.warn do w.Color = if warnt then farbe[w] else DUNKEL end
		end
	elseif s.bew then
		schieben(g.Bew, P.lage(s, t))
		if g.Seil then schieben(g.Seil, P.seil(s, t)) end
		if g.Arm then schieben(g.Arm, P.arm(s, t)) end
	elseif g.Band then
		local quer = s.quer ~= nil
		for i, w in g.Band.t do
			local a = P.mitnehmer(s, t, i, #g.Band.t) * (if quer then s.b else s.l)
			table.insert(teile, w)
			table.insert(orte, MITTE * P.grund(s) * CFrame.new(if quer then a else 0, 0, if quer then 0 else -a) * g.Band.r[i])
		end
	end
end

-- ---------- Die eigene Figur ----------
local function figur(): (BasePart?, Humanoid?)
	local f = ich.Character
	if not f or not workspace:FindFirstChild("Lobby") then return nil, nil end
	local w = f.PrimaryPart
	if not w or (w.Position - HM.MITTE).Magnitude > 190 then return nil, nil end
	return w, f:FindFirstChildOfClass("Humanoid")
end
-- Steht sie auf dem bewegten Tritt dieser Station? (Füße gegen seine Lage von eben)
function B.steht(s: P.Station, c: CFrame, fuss: Vector3): boolean
	local q = c:PointToObjectSpace(fuss)
	if q.Y < -0.7 or q.Y > 0.6 then return false end
	if s.rund then return q.X * q.X + q.Z * q.Z <= (s.b / 2 + (if s.art == "rad" then 1.2 else 0.5)) ^ 2 end
	return math.abs(q.X) <= s.b / 2 + 0.6 and math.abs(q.Z) <= s.l / 2 + 0.6
end
-- Tempo eines bewegten Tritts zur Zeit t: Mitte (Studs je Sekunde) und Drehung (Bogenmaß je Sekunde)
local EIN_BILD = 1 / 60
function B.tempo(s: P.Station, t: number, mitte: Vector3): (Vector3, Vector3)
	local a, b = P.lage(s, t), P.lage(s, t + EIN_BILD)
	local o = a:PointToObjectSpace(mitte)
	local dreh = a.RightVector:Cross(b.RightVector) + a.UpVector:Cross(b.UpVector) + a.LookVector:Cross(b.LookVector) -- (für kleine Winkel genau)
	return (b * o - mitte) / EIN_BILD, dreh / (2 * EIN_BILD)
end

local ist = 1 -- letzte Station
local sperre = 0 -- nach dem Zurückstellen kurz nichts prüfen
B.zurueckGestellt = 0 -- (für die Prüfungen)
function B.zumPunkt(leise: boolean?)
	local punkt: any = ich:GetAttribute("PcPunkt")
	local w = figur()
	if type(punkt) ~= "number" or not w or not ich.Character then return end
	local c = MITTE * P.stand(punkt)
	ich.Character:PivotTo(c)
	w.AssemblyLinearVelocity, w.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	ist, sperre = P.PUNKTE[punkt], os.clock() + 0.25
	B.zurueckGestellt += 1
	-- Kamera hinter die Figur: Man schaut gleich wieder auf die nächste Station
	local cam = workspace.CurrentCamera
	if cam then
		local weg = (cam.CFrame.Position - cam.Focus.Position).Magnitude
		cam.CFrame = CFrame.lookAt(c.Position - c.LookVector * math.clamp(weg, 6, 20) + V(0, 5, 0), c.Position + V(0, 1, 0))
	end
	if not leise then Ton.ton("landung", 0.9, 0.5) end
end

local bild = 0
function B.schritt()
	bild += 1
	local lobby = next(dinge) ~= nil
	if not lobby then return end
	local cam = workspace.CurrentCamera
	local auge = if cam then cam.CFrame.Position - HM.MITTE else Vector3.zero
	if auge.Magnitude > 420 then return end -- im Match: Die Halle liegt weit weg
	local t = uhr()
	local w, hum = figur()
	local fuss = if w then MITTE:PointToObjectSpace(w.Position) - V(0, P.WURZEL, 0) else nil
	local boden = hum ~= nil and hum.FloorMaterial ~= Enum.Material.Air
	table.clear(teile)
	table.clear(orte)
	table.clear(traeger)
	for nr, d in dinge do
		if d.neu then lesen(d) end
		local s = d.s
		if not (s.bew or s.presse or s.band or s.quer) then continue end
		local fern = (V(s.x, s.y, s.z) - auge).Magnitude
		if fern > B.WEIT then continue end
		if fern > B.FERN and (bild + nr) % 3 ~= 0 then continue end
		stellen(d, t)
		if s.bew and s.bew ~= "kipp" and d.tritt then table.insert(traeger, d) end
	end
	if #teile > 0 then workspace:BulkMoveTo(teile, orte, Enum.BulkMoveMode.FireCFrameChanged) end
	for _, d in traeger do
		local p = d.tritt :: BasePart
		p.AssemblyLinearVelocity, p.AssemblyAngularVelocity = B.tempo(d.s, t, MITTE:PointToObjectSpace(p.Position))
	end
	-- Lauf: Wo ist er, ist er gefallen, steht er unter dem Stampfer?
	local punkt: any = ich:GetAttribute("PcPunkt")
	if type(punkt) ~= "number" or not fuss then
		ist = 1
		return
	end
	ist = math.max(ist, P.PUNKTE[punkt])
	if os.clock() < sperre then return end
	ist = P.weiter(ist, punkt, fuss, 40)
	local s = P.STATIONEN[ist]
	if P.gefallen(ist, fuss.Y) then
		B.zumPunkt()
	elseif s.presse and P.quetscht(s, t) and boden and B.steht(s, P.grund(s), fuss) then
		B.zumPunkt(true)
		Ton.ton("knall", 1.3, 0.4)
	end
end

-- ---------- Anzeige ----------
local Gui: any = nil
local tafel: Frame, zeit: TextLabel, best: TextLabel, wo: TextLabel, links: TextButton, rechts: TextButton
local function neu(klasse: string, eig: { [string]: any }, eltern: Instance?): any
	local i: any = Instance.new(klasse)
	for k, v in eig do i[k] = v end
	if eltern then i.Parent = eltern end
	return i
end
local function schrift(eltern: Instance, name: string, hoch: number, f: Color3, seite: Enum.TextXAlignment): TextLabel
	local l: TextLabel = neu("TextLabel", { Name = name, BackgroundTransparency = 1, Text = "", TextScaled = true, Font = Enum.Font.GothamBold, TextColor3 = f, TextXAlignment = seite, ZIndex = 6 }, eltern)
	neu("UITextSizeConstraint", { MaxTextSize = hoch, MinTextSize = 6 }, l)
	return l
end
local function knopf(name: string, f: Color3): TextButton
	local b: TextButton = neu("TextButton", { Name = name, Text = "", BackgroundColor3 = f, BackgroundTransparency = 0.72, BorderSizePixel = 0, TextScaled = true, Font = Enum.Font.GothamBold, TextColor3 = WEISS, ZIndex = 6 }, tafel)
	neu("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
	neu("UIStroke", { Color = f, Thickness = 1.2, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	neu("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, b)
	neu("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 6 }, b)
	return b
end
-- Was gerade gilt: "lauf", "ziel", "pause" (vom Match unterbrochen) oder nichts
function B.zustand(): string?
	if not figur() then return nil end
	if type(ich:GetAttribute("PcStart")) == "number" then return "lauf" end
	if B.amZiel then return "ziel" end
	if type(ich:GetAttribute("PcMerk")) == "number" then return "pause" end
	return nil
end
B.amZiel = false
local function legen()
	local klein = Hud.klein == true
	tafel.Position = if klein then UDim2.fromOffset(16, 60) else UDim2.fromOffset(16, 112)
	tafel.Size = if klein then UDim2.fromOffset(236, 51) else UDim2.fromOffset(236, 92)
	if klein then
		zeit.Position, zeit.Size = UDim2.fromOffset(9, 1), UDim2.fromOffset(62, 18)
		wo.Position, wo.Size = UDim2.fromOffset(74, 3), UDim2.new(1, -82, 0, 14)
		best.Visible = false
	else
		zeit.Position, zeit.Size = UDim2.fromOffset(12, 5), UDim2.fromOffset(100, 28)
		best.Position, best.Size = UDim2.fromOffset(112, 11), UDim2.new(1, -124, 0, 16)
		wo.Position, wo.Size = UDim2.fromOffset(12, 35), UDim2.new(1, -24, 0, 16)
		best.Visible = true
	end
	wo.TextXAlignment = if klein then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
	local y, h = if klein then 20 else 56, if klein then 28 else 30
	links.Position, links.Size = UDim2.fromOffset(6, y), UDim2.new(0.6, -9, 0, h)
	rechts.Position, rechts.Size = UDim2.new(0.6, 3, 0, y), UDim2.new(0.4, -9, 0, h)
end
local letzterZustand: string? = nil
local letzteZehntel, letzterPunkt = -1, 0
local function abschnitt(punkt: number): number return P.STATIONEN[math.min(#P.STATIONEN, P.PUNKTE[punkt] + 1)].ab end
local function anzeigen()
	local z = if Gui and (Gui.menuOffen or Gui.filmOffen) then nil else B.zustand()
	if z ~= letzterZustand then
		letzterZustand = z
		letzteZehntel = -1
		tafel.Visible = z ~= nil
		if Gui then
			Gui.parcours = z ~= nil
			if Gui.lohn then Gui.lohn.zielNeu() end -- die Karte „Als Nächstes“ liegt an derselben Stelle
		end
		links.Visible = z ~= "ziel"
		if z then legen() end
		if z == "lauf" then
			links.Text, rechts.Text = "Zum Kontrollpunkt", "Abbrechen"
		elseif z == "pause" then
			links.Text, rechts.Text = "Weiterlaufen", "Verwerfen"
		elseif z == "ziel" then
			rechts.Text = "Zum Eingang"
			rechts.Position, rechts.Size = UDim2.fromOffset(6, rechts.Position.Y.Offset), UDim2.new(1, -12, 0, rechts.Size.Y.Offset)
		end
	end
	if not z then return end
	local punkt: any = ich:GetAttribute(if z == "pause" then "PcMerk" else "PcPunkt")
	local ms: any = if z == "lauf" then (uhr() - (ich:GetAttribute("PcStart") :: any)) * 1000 elseif z == "ziel" then ich:GetAttribute("PcZeit") else nil
	local zehntel = if ms then math.floor(ms / 100) else -2
	if zehntel == letzteZehntel and punkt == letzterPunkt then return end
	letzteZehntel, letzterPunkt = zehntel, punkt
	zeit.Text = if ms then P.zeit(ms) else ""
	zeit.TextColor3 = if z == "ziel" then GRUEN else WEISS
	local b: any = ich:GetAttribute("PcBest")
	best.Text = if type(b) == "number" then Sprache.t("Bestzeit") .. " " .. P.zeit(b) else ""
	local a = if type(punkt) == "number" then abschnitt(punkt) else #P.ABSCHNITTE
	wo.Text = if z == "ziel" then Sprache.t("Im Ziel!") elseif z == "pause" then Sprache.t("Dein Lauf wartet bei") .. " " .. a .. "/" .. #P.ABSCHNITTE else a .. "/" .. #P.ABSCHNITTE .. "  " .. Sprache.t(P.ABSCHNITTE[a].n)
end
local function ringe() -- erreichte Kontrollpunkte leuchten grün
	local punkt: any = ich:GetAttribute("PcPunkt")
	for _, d in dinge do
		if d.s.punkt and not d.neu then
			local an = B.amZiel or (type(punkt) == "number" and (d.s.punkt :: number) <= punkt)
			if an ~= d.gruen then
				d.gruen = an
				for _, r in d.ring do
					r.Color = if an then GRUEN else farbe[r]
					local l = r:FindFirstChildOfClass("PointLight")
					if l then l.Color = r.Color end
				end
			end
		end
	end
end

local function senden(was: string) Netz.holen("Aktion"):FireServer("pc", was) end
function B.links()
	local z = B.zustand()
	if z == "lauf" then B.zumPunkt() elseif z == "pause" then senden("weiter") end
end
function B.rechts()
	local z = B.zustand()
	if z == "lauf" or z == "ziel" then
		B.amZiel = false
		senden("ab")
	elseif z == "pause" then
		senden("weg")
	end
end

function B.start(gui: any)
	Gui = gui
	local sg: ScreenGui = neu("ScreenGui", { AutoLocalize = false, Name = "Parcours", ResetOnSpawn = false, DisplayOrder = 6 }, (ich :: any):WaitForChild("PlayerGui"))
	tafel = neu("Frame", { Name = "ParcoursTafel", Visible = false, BorderSizePixel = 0, ZIndex = 5 }, sg)
	Glas.tafel(tafel, 13, Color3.fromRGB(255, 200, 74), 0.24)
	zeit = schrift(tafel, "Zeit", 26, WEISS, Enum.TextXAlignment.Left)
	best = schrift(tafel, "Best", 13, Color3.fromRGB(255, 210, 110), Enum.TextXAlignment.Right)
	wo = schrift(tafel, "Abschnitt", 13, GRAU, Enum.TextXAlignment.Left)
	for _, l in { zeit, best, wo } do l:SetAttribute("Fest", true) end -- setzt anzeigen() schon übersetzt zusammen
	links = knopf("Punkt", GRUEN)
	rechts = knopf("Ab", Color3.fromRGB(255, 96, 84))
	links.Activated:Connect(B.links)
	rechts.Activated:Connect(B.rechts)
	Text.beobachten(sg)
	Text.beiWechsel(function() letzteZehntel = -1 end)
	workspace.ChildAdded:Connect(halle)
	for _, k in workspace:GetChildren() do halle(k) end
	ich:GetAttributeChangedSignal("PcPunkt"):Connect(function()
		local punkt: any = ich:GetAttribute("PcPunkt")
		if type(punkt) == "number" and punkt > 1 then
			ist = math.max(ist, P.PUNKTE[punkt])
			Ton.ton("aufgabe", 1.1, 0.5)
		end
	end)
	ich:GetAttributeChangedSignal("PcZeit"):Connect(function()
		B.amZiel = ich:GetAttribute("PcZeit") ~= nil
		letzteZehntel = -1
		if B.amZiel then Ton.ton("sieg", 1, 0.6) end
	end)
	UIS.InputBegan:Connect(function(ein: InputObject, verarbeitet: boolean)
		if verarbeitet or UIS:GetFocusedTextBox() or not tafel.Visible then return end
		if ein.KeyCode == Enum.KeyCode.R or ein.KeyCode == Enum.KeyCode.DPadLeft then B.links() end
	end)
	RunService.PreSimulation:Connect(B.schritt)
	local seit = 0
	RunService.Heartbeat:Connect(function(dt: number)
		seit += dt
		if seit < 0.05 then return end
		seit = 0
		if B.amZiel then
			local w = figur()
			local z = P.STATIONEN[#P.STATIONEN]
			if not w or not P.bei(z, w.Position - HM.MITTE - V(0, P.WURZEL, 0), 3) then B.amZiel = false end
		end
		anzeigen()
		if next(dinge) then ringe() end
	end)
end
B.legen = legen -- (für die Prüfungen)

return B
