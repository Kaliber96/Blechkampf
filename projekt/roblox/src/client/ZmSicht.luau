--!strict
-- Zombie-Karte „Sperrwerk“: Einrichtung und Wandschmuck anderer Stockwerke ausblenden, dazu alles, was je nach Grafikstufe zu weit weg ist.
-- Durch Decken sieht man nicht, gezeichnet würden diese Teile trotzdem. Wände, Böden, Türen, Säulen und Leuchten bleiben immer da.
-- Nur Bild: Zusammenstöße und Schüsse merken davon nichts. (ZmEinbruch.luau bewegt Bretter und Gitter der Eingänge, ihre Sichtbarkeit gehört allein hierher.)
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
S.LESEN = 1200 -- so viele Teile einer neuen Karte werden je Bild eingeordnet
S.GROB = 1.6 -- Sockelleisten und Türrahmen gehören zum Gesicht eines Raums: Sie bleiben so viel weiter zu sehen
S.teile, S.aus = 0, 0

local NAMEN: { [string]: boolean } = { Moebel = true, Kiste = true, Zmzier = true, Zmwand = true, Einstieg = true } -- „Einstieg“: Bretter, Gitter und Schutt der 110 Zombie-Eingänge, fast 3.000 Teile
local GROB: { [string]: boolean } = { Sockel = true, Rahmen = true }
-- Räume, in die man aus anderen Stockwerken hineinsieht: der Hof vom Dach, die Gießerei von der Galerie
local WEITHIN: { [string]: boolean } = { giess = true, galerie = true }
type Gruppe = { x: number, y: number, z: number, offen: boolean, grob: boolean, teile: { BasePart }, weg: boolean, bei: number }
local gruppen: { Gruppe } = {}
local nachName: { [string]: Gruppe } = {}
local wo: { [BasePart]: Gruppe } = {} -- in welcher Gruppe steht das Teil …
local platz: { [BasePart]: number } = {} -- … und an welcher Stelle
local karte: Instance? = nil
local horcher: { RBXScriptConnection } = {}
local offen: { Instance } = {} -- noch einzuordnen
local gelesen, dran, ruhig = 0, 0, 0 -- ruhig: so viele Gruppen hintereinander stimmten schon
local altAuge, altStufe = Vector3.new(0, -1e6, 0), 0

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
local function einordnen(k: Instance, x: Instance)
	if not x:IsA("BasePart") or wo[x] then return end
	local t = x :: BasePart
	local grob = GROB[t.Name] == true
	if not grob and not NAMEN[t.Name] then
		local moebel = k:FindFirstChild("ZmMoebel")
		if not moebel or not t:IsDescendantOf(moebel) then return end
	end
	local p = t.Position
	local id, r = raumVon(p)
	if not id then return end
	local name = id .. " " .. p.X // S.FELD .. " " .. p.Z // S.FELD .. (if grob then " g" else "")
	local g = nachName[name]
	if not g then
		g = { x = (p.X // S.FELD + 0.5) * S.FELD, y = r.y + 4, z = (p.Z // S.FELD + 0.5) * S.FELD, offen = r.himmel == true or WEITHIN[id] == true, grob = grob, teile = {}, weg = false, bei = 0 }
		nachName[name] = g
		table.insert(gruppen, g)
	end
	table.insert(g.teile, t)
	wo[t], platz[t] = g, #g.teile
	S.teile += 1
	ruhig = 0
end
-- Die ersten „bei“ Teile einer Gruppe sind ausgeblendet: Die Lücke füllt das letzte davon, dessen Lücke das letzte überhaupt
local function austragen(x: Instance)
	local t = x :: BasePart
	local g, i = wo[t], platz[t]
	if not g or not i then return end
	if i <= g.bei then
		setze(t, false)
		local l = g.teile[g.bei]
		g.teile[i], platz[l] = l, i
		i = g.bei
		g.bei -= 1
		S.aus -= 1
	end
	local n = #g.teile
	if i < n then -- war es das letzte, gibt es keine Lücke (und „l“ steht schon auf seinem neuen Platz)
		local l = g.teile[n]
		g.teile[i], platz[l] = l, i
	end
	g.teile[n] = nil
	wo[t], platz[t] = nil, nil
	S.teile -= 1
end
local function vergessen()
	for _, h in horcher do h:Disconnect() end
	for _, l in { horcher, gruppen, nachName, wo, platz, offen } :: { any } do table.clear(l) end
	karte, S.teile, S.aus, gelesen, dran, ruhig = nil, 0, 0, 0, 0, 0
end
local function soll(g: Gruppe, auge: Vector3, weit: number): boolean
	if g.grob then weit *= S.GROB end
	local mehr = if g.weg then 0 else S.PUFFER -- weg ist es erst ein Stück hinter der Grenze, zurück kommt es schon an der Grenze
	local dx, dz = math.max(0, math.abs(auge.X - g.x) - S.FELD / 2), math.max(0, math.abs(auge.Z - g.z) - S.FELD / 2)
	if math.sqrt(dx * dx + dz * dz) > weit + mehr then return true end
	return not g.offen and math.abs(auge.Y - g.y) > S.STOCK
end
-- alle = ohne Grenze je Bild (für Prüfungen und Bilder)
function S.pruefen(alle: boolean?)
	local k = workspace:FindFirstChild("Karte")
	if not k or not k:GetAttribute("Ebenen") or k:GetAttribute("Feld") then
		if karte then vergessen() end
		return
	end
	if k ~= karte then
		-- Einmal alles einordnen, in Häppchen. Danach meldet die Karte selbst, was kommt (Zufallskiste, Nachzügler) und geht: Früher wurde alle zwei Sekunden
		-- nachgezählt, 22.000 Dinge in einem Bild
		vergessen()
		karte = k
		offen = k:GetDescendants()
		table.insert(horcher, k.DescendantAdded:Connect(function(t: Instance) einordnen(k, t) end))
		table.insert(horcher, k.DescendantRemoving:Connect(austragen))
	end
	if gelesen < #offen then
		local bis = if alle then #offen else math.min(#offen, gelesen + S.LESEN)
		for i = gelesen + 1, bis do
			if offen[i]:IsDescendantOf(k) then einordnen(k, offen[i]) end
		end
		gelesen = bis
		if gelesen >= #offen then
			table.clear(offen)
			gelesen = 0
		end
	end
	local cam = workspace.CurrentCamera
	if not cam or #gruppen == 0 then return end
	local auge, stufe = cam.CFrame.Position, math.clamp(Leistung.stufe, 1, 3)
	if alle or stufe ~= altStufe or (auge - altAuge).Magnitude > 0.7 then ruhig, altAuge, altStufe = 0, auge, stufe end
	local weit = S.WEIT[stufe]
	local rest = if alle then math.huge else S.JE_BILD
	-- Jede Gruppe kommt alle fünf Bilder dran; steht die Kamera und stimmt alles, gar keine
	for _ = 1, if alle then #gruppen else math.ceil(#gruppen / 5) do
		if ruhig >= #gruppen then return end
		dran = dran % #gruppen + 1
		local g = gruppen[dran]
		g.weg = soll(g, auge, weit)
		ruhig += 1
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
		if rest <= 0 then
			ruhig, dran = 0, dran - 1 -- diese Gruppe ist noch nicht fertig: Im nächsten Bild geht es mit ihr weiter
			return
		end
	end
end
function S.start()
	RunService.Heartbeat:Connect(function() S.pruefen() end)
end

return S
