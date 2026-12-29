--!strict
-- Zombie-Karte „Sperrwerk“: Einrichtung und Wandschmuck anderer Stockwerke ausblenden, dazu alles, was je nach Grafikstufe zu weit weg ist.
-- Durch Decken sieht man nicht, gezeichnet würden diese Teile trotzdem. Wände, Böden, Türen, Säulen und Leuchten bleiben immer da.
-- Nur Bild: Zusammenstöße und Schüsse merken davon nichts.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Leistung = require(script.Parent.Leistung)
local ZK = require(RS.Shared.ZmKarte)

local S = {}
S.WEIT = { 80, 130, 210 } -- so weit sieht man Einrichtung auf Niedrig, Mittel, Hoch
S.STOCK = 11.5 -- so viel darf das Auge höher oder tiefer sein als ein Auge in jenem Stockwerk: Mitten auf der Treppe (9 und 9) sieht man beide
S.PUFFER = 10
S.FELD = 24
S.JE_BILD = 250 -- so viele Teile wechseln höchstens in einem Bild
S.teile, S.aus = 0, 0

local NAMEN: { [string]: boolean } = { Moebel = true, Kiste = true, Zmzier = true, Zmwand = true }
-- Räume, in die man aus anderen Stockwerken hineinsieht: der Hof vom Dach, die Gießerei von der Galerie
local WEITHIN: { [string]: boolean } = { giess = true, galerie = true }
type Gruppe = { x: number, y: number, z: number, offen: boolean, teile: { BasePart }, weg: boolean, bei: number }
local gruppen: { Gruppe } = {}
local karte: Instance? = nil
local gezaehlt, gezaehltAb, dran = -1, 0, 0

local function raumVon(p: Vector3): (string?, any)
	for id, r in ZK.RAEUME do
		if p.X > r.x0 and p.X < r.x1 and p.Z > r.z0 and p.Z < r.z1 and p.Y > r.y - 1 and p.Y < r.y + (if id == "giess" then 34 else 17) then return id, r end
	end
	return nil, nil
end
local function setze(t: BasePart, weg: boolean)
	if weg then
		if t.LocalTransparencyModifier == 0 then t.LocalTransparencyModifier = 1 end
	elseif t.LocalTransparencyModifier == 1 and not Leistung.verborgen(t) then
		t.LocalTransparencyModifier = 0
	end
end
local function sammeln(k: Instance)
	for _, g in gruppen do for i = 1, g.bei do setze(g.teile[i], false) end end
	table.clear(gruppen)
	S.teile, S.aus, dran = 0, 0, 0
	local nach: { [string]: Gruppe } = {}
	local moebel = k:FindFirstChild("ZmMoebel")
	for _, t in k:GetDescendants() do
		if not t:IsA("BasePart") or not (NAMEN[t.Name] or (moebel and t:IsDescendantOf(moebel))) then continue end
		local p = t.Position
		local id, r = raumVon(p)
		if not id then continue end
		local name = id .. " " .. p.X // S.FELD .. " " .. p.Z // S.FELD
		local g = nach[name]
		if not g then
			g = { x = (p.X // S.FELD + 0.5) * S.FELD, y = r.y + 4, z = (p.Z // S.FELD + 0.5) * S.FELD, offen = r.himmel == true or WEITHIN[id] == true, teile = {}, weg = false, bei = 0 }
			nach[name] = g
			table.insert(gruppen, g)
		end
		table.insert(g.teile, t)
		S.teile += 1
	end
end
local function soll(g: Gruppe, auge: Vector3, weit: number): boolean
	local mehr = if g.weg then 0 else S.PUFFER -- weg ist es erst ein Stück hinter der Grenze, zurück kommt es schon an der Grenze
	local dx, dz = math.max(0, math.abs(auge.X - g.x) - S.FELD / 2), math.max(0, math.abs(auge.Z - g.z) - S.FELD / 2)
	if math.sqrt(dx * dx + dz * dz) > weit + mehr then return true end
	return not g.offen and math.abs(auge.Y - g.y) > S.STOCK
end
-- alle = ohne Grenze je Bild (für Prüfungen und Bilder)
function S.pruefen(alle: boolean?)
	local k = workspace:FindFirstChild("Karte")
	if not k or not k:GetAttribute("Ebenen") or k:GetAttribute("Feld") then
		if karte then
			karte = nil
			table.clear(gruppen)
			S.teile, S.aus = 0, 0
		end
		return
	end
	-- Die Karte kommt in Häppchen an, und die Zufallskiste zieht um: neu einsammeln, wenn sich die Zahl der Teile geändert hat
	local jetzt = os.clock()
	if k ~= karte or jetzt > gezaehltAb or alle then
		gezaehltAb = jetzt + 2
		local zahl = #k:GetChildren()
		for _, n in { "Zierde", "ZmMoebel" } do
			local o = k:FindFirstChild(n)
			if o then zahl += #o:GetDescendants() end
		end
		if k ~= karte or zahl ~= gezaehlt then
			karte, gezaehlt = k, zahl
			sammeln(k)
		end
	end
	local cam = workspace.CurrentCamera
	if not cam or #gruppen == 0 then return end
	local auge = cam.CFrame.Position
	local weit = S.WEIT[math.clamp(Leistung.stufe, 1, 3)]
	local rest = if alle then math.huge else S.JE_BILD
	for _ = 1, #gruppen do
		dran = dran % #gruppen + 1
		local g = gruppen[dran]
		g.weg = soll(g, auge, weit)
		while g.weg and g.bei < #g.teile and rest > 0 do
			g.bei += 1
			setze(g.teile[g.bei], true)
			rest -= 1
			S.aus += 1
		end
		while not g.weg and g.bei > 0 and rest > 0 do
			setze(g.teile[g.bei], false)
			g.bei -= 1
			rest -= 1
			S.aus -= 1
		end
		if rest <= 0 then return end
	end
end
function S.start()
	RunService.Heartbeat:Connect(function() S.pruefen() end)
end

return S
