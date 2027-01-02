--!strict
-- Lampen der Zombie-Karte „Sperrwerk“: Es hängen rund 260 davon in 51 Räumen. Alle zugleich wären für jedes Gerät zu viel, darum leuchten nur die nächsten –
-- so viele, wie die Grafikstufe erlaubt. Die Leuchten selbst (helle Kästen unter der Decke) sieht man immer.
local RunService = game:GetService("RunService")
local Leistung = require(script.Parent.Leistung)

local ZL = {}
ZL.ZAHL = { 5, 10, 18 } -- leuchtende Lampen auf Niedrig, Mittel, Hoch
ZL.STATIONEN = { 2, 5, 9 } -- dazu so viele kleine Lichter an den Dingen zum Kaufen (ZmMoebel.luau)
ZL.STOCK = 6 -- eine Lampe in einem anderen Stockwerk zählt je Stud Höhe so viel weiter weg: erst die im eigenen Raum (in Studio brannten 6 von 18 im Keller unter dem Spieler)
ZL.WEIT = 130 -- weiter weg leuchtet keine

type Lampe = { l: PointLight, p: BasePart, d: number }
local lampen: { Lampe } = {}
local stationen: { Lampe } = {}
local karte: Instance? = nil
local neues = false -- ein Licht kam oder ging: noch einmal einsammeln
local horcher: { RBXScriptConnection } = {}
ZL.lampen = lampen
ZL.an = 0

local function sammeln(k: Instance)
	neues = false
	table.clear(lampen)
	table.clear(stationen)
	local moebel = k:FindFirstChild("ZmMoebel")
	for _, l in k:GetDescendants() do
		local p = l.Parent
		if l:IsA("PointLight") and p and p:IsA("BasePart") and p.Name == "Zmlampe" then
			l.Enabled = false
			table.insert(lampen, { l = l, p = p, d = 0 })
		elseif moebel and l:IsA("PointLight") and p and p:IsA("BasePart") and l:IsDescendantOf(moebel) then
			table.insert(stationen, { l = l, p = p, d = 0 })
		end
	end
end

function ZL.pruefen()
	local k = workspace:FindFirstChild("Karte")
	if not k or not k:GetAttribute("Ebenen") or k:GetAttribute("Feld") then
		if karte then
			karte = nil
			for _, h in horcher do h:Disconnect() end
			table.clear(horcher)
			table.clear(lampen)
			table.clear(stationen)
		end
		return
	end
	if k ~= karte then
		karte, neues = k, true
		for _, h in horcher do h:Disconnect() end
		table.clear(horcher)
		local function licht(x: Instance) if x:IsA("PointLight") then neues = true end end -- Die Leuchten kommen in Häppchen an, die Zufallskiste zieht um
		table.insert(horcher, k.DescendantAdded:Connect(licht))
		table.insert(horcher, k.DescendantRemoving:Connect(licht))
	end
	if neues then sammeln(k) end
	local moebel = k:FindFirstChild("ZmMoebel")
	local cam = workspace.CurrentCamera
	if not cam then return end
	local o = cam.CFrame.Position
	local stufe = math.clamp(Leistung.stufe, 1, 3)
	-- Ohne Strom bleiben die Lampen mit dem Merkmal „Lampe“ dunkel (ZmMoebel.strom)
	local strom = moebel ~= nil and moebel:GetAttribute("Strom") == true
	ZL.an = 0
	local function naechste(liste: { Lampe }, darf: number, weit: number)
		for _, x in liste do
			local v = x.p.Position - o
			x.d = math.sqrt(v.X * v.X + v.Z * v.Z + (math.max(0, -v.Y, v.Y - 13) * ZL.STOCK) ^ 2) -- die eigene Decke hängt 5 bis 13 Studs über den Augen; tiefer als die Augen heißt: Stockwerk darunter
			if liste == stationen and not strom and x.p:GetAttribute("Lampe") ~= nil then x.d = math.huge end
		end
		table.sort(liste, function(a: Lampe, b: Lampe): boolean return a.d < b.d end)
		for i, x in liste do
			local an = i <= darf and x.d < weit
			if an then ZL.an += 1 end
			if x.l.Enabled ~= an then x.l.Enabled = an end
		end
	end
	naechste(lampen, ZL.ZAHL[stufe], ZL.WEIT)
	naechste(stationen, ZL.STATIONEN[stufe], ZL.WEIT / 2)
end

function ZL.start()
	local zeit = 0
	RunService.Heartbeat:Connect(function(dt: number)
		zeit += dt
		if zeit < 0.3 then return end
		zeit = 0
		ZL.pruefen()
	end)
end

return ZL
