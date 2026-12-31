--!strict
-- Zeigt an jedem Roboter mit dem Attribut „Aura“ seine Aura und bewegt sie (gebaut wird sie in AuraBild.luau). Der Server schreibt nur die Nummer an die Figur.
-- Rechenzeit: Nur die nächsten Roboter tragen eine sichtbare Aura, nah bewegt sie sich in jedem Bild, weiter weg in jedem dritten; Lichter nur auf „Hoch“.
-- In der Ich-Sicht sieht man die eigene Aura nicht: Sie würde nur im Bild stehen. In der Lobby, im Menü und auf dem Siegertreppchen sieht man sie.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local AuraBild = require(RS.Shared.AuraBild)
local Leistung = require(script.Parent.Leistung)
local Regung = require(script.Parent.Regung)

local L = {}
L.WEIT = { 35, 65, 110 } -- bis zu diesem Abstand ist eine Aura zu sehen (je Grafikstufe)
L.HOECHSTENS = { 2, 5, 9 } -- so viele gleichzeitig
L.LICHTER = 3
L.WARTE = 0.35 -- so viele Sekunden steht eine Figur, ehe ihre Aura gebaut wird
L.MALZEIT = { 0.0015, 0.002, 0.003 } -- so lange darf je Bild an neuen Zeichnungen gemalt werden (alle Auren zusammen)
type Rec = { figur: Model, wurzel: BasePart?, nr: number, aura: AuraBild.Aura?, stufe: number, gross: number, weit: number, rang: number, fertigAb: number, nah: boolean, ich: boolean, an: boolean, zeit: number, hub: number, regung: any, horcht: RBXScriptConnection? }
local liste: { Rec } = {}
L.liste = liste
L.bewegt, L.teile = 0, 0 -- so viele Auren und Bauteile im letzten Bild (für die Prüfung)

local function nummer(m: Instance): number
	local nr = m:GetAttribute("Aura")
	return if type(nr) == "number" and nr > 0 then nr else 0
end
local function ablegen(r: Rec)
	if r.aura then
		r.aura.ordner:Destroy()
		r.aura = nil
	end
end
-- Geht an einer Aura etwas schief, verschwindet nur sie; alle anderen laufen weiter
local gemeldet: { [number]: boolean } = {}
local function aufgeben(r: Rec, warum: any)
	r.fertigAb = math.huge
	ablegen(r)
	if gemeldet[r.nr] then return end
	gemeldet[r.nr] = true
	warn("[Blechduell] Aura " .. r.nr .. " abgelegt: " .. tostring(warum))
end
local wartet: { [Instance]: RBXScriptConnection } = {}
L.wartet = wartet -- für die Prüfung
local gekommen: (Instance) -> ()
function gekommen(m: Instance)
	if not m:IsA("Model") then return end
	if type(m:GetAttribute("Skin")) ~= "number" and nummer(m) == 0 then
		-- Die eigene Figur trägt keine Skin-Nummer und anfangs keine Aura: warten, bis sie eine bekommt (gekauft oder angelegt)
		if not wartet[m] then
			wartet[m] = m:GetAttributeChangedSignal("Aura"):Connect(function()
				if nummer(m) == 0 then return end
				wartet[m]:Disconnect()
				wartet[m] = nil
				gekommen(m)
			end)
		end
		return
	end
	for _, r in liste do if r.figur == m then return end end
	local r: Rec = { figur = m, wurzel = nil, nr = nummer(m), aura = nil, stufe = 0, gross = 0, weit = 1e9, rang = 1e9, fertigAb = os.clock() + L.WARTE, nah = false, ich = false, an = true, zeit = os.clock(), hub = 0, regung = nil, horcht = nil }
	table.insert(liste, r)
	-- In der Lobby wechselt man die Aura, ohne dass der Roboter neu gebaut wird. Kurz warten: Wer wild hin und her schaltet, löst so keinen Neubau nach dem anderen aus
	r.horcht = m:GetAttributeChangedSignal("Aura"):Connect(function()
		local nr = nummer(m)
		if nr == r.nr then return end
		r.nr = nr
		ablegen(r)
		r.fertigAb = os.clock() + L.WARTE
	end)
end

local ordnenAb, bildNr = 0, 0
local function ordnen(t: number, cam: Camera)
	local pos = cam.CFrame.Position
	local char = Players.LocalPlayer and Players.LocalPlayer.Character
	local stufe = math.clamp(Leistung.stufe, 1, 3)
	for i = #liste, 1, -1 do
		local r = liste[i]
		if not r.figur.Parent then
			if r.horcht then r.horcht:Disconnect() end
			table.remove(liste, i)
			continue
		end
		r.wurzel = r.figur.PrimaryPart or r.figur:FindFirstChild("HumanoidRootPart") :: BasePart?
		r.weit = if r.wurzel and r.nr > 0 then (r.wurzel.Position - pos).Magnitude else 1e9
		r.ich = r.figur == char
		r.regung = if r.aura then Regung.von(r.figur) else nil
		r.rang = if r.aura then r.weit * 0.8 else r.weit -- wer schon eine zeigt, behält seinen Platz: sonst flackert es beim Überholen
	end
	table.sort(liste, function(a: Rec, b: Rec) return a.rang < b.rang end)
	local gebaut, traegt, lichter = 0, 0, 0
	for _, r in liste do
		-- Wer zerfällt, verliert die Aura sofort: Sie stünde sonst in der leeren Luft
		local hum = r.figur:FindFirstChildOfClass("Humanoid")
		local lebt = not (hum and hum.Health <= 0) and r.figur:GetAttribute("Tot") ~= true
		local mass = r.figur:GetAttribute("Mass")
		local gross = if type(mass) == "number" then mass else 1
		-- Ich-Sicht: Die Kamera sitzt im eigenen Kopf, bei einem großen Roboter entsprechend höher über der Mitte
		local soll = r.nr > 0 and lebt and r.wurzel ~= nil and r.weit < L.WEIT[stufe] * (if r.aura then 1.15 else 1) and traegt < math.ceil(L.HOECHSTENS[stufe] * Leistung.je(1, 1, 0.8, 0.6)) and not (r.ich and r.weit < 3 * math.max(1, gross)) and t >= r.fertigAb
		if soll then traegt += 1 end
		if r.aura and (not soll or r.stufe ~= stufe or r.gross ~= gross or not r.aura.ordner.Parent) then ablegen(r) end
		if soll and not r.aura and gebaut < 1 then
			gebaut += 1 -- eine je Durchgang: kein Ruckler, wenn alle zugleich einsteigen
			r.stufe, r.gross, r.an, r.zeit = stufe, gross, true, t
			local gut, a = pcall(AuraBild.anziehen, r.figur, r.nr, stufe)
			if gut and a then r.aura = a :: AuraBild.Aura elseif gut then r.fertigAb = math.huge else aufgeben(r, a) end -- nil = unbekannte Nummer
		end
		r.nah = r.weit < (if stufe >= 3 then Leistung.je(40, 32, 26, 20) else 22)
		local a = r.aura
		if a then
			local an = r.weit < (if stufe >= 3 then 70 else 40)
			if an ~= r.an then
				r.an = an
				a.sichtbar(an)
			end
			for _, l in a.licht do
				lichter += 1
				l.Enabled = lichter <= Leistung.je(L.LICHTER, 2, 1, 0) and r.weit < 45
			end
		end
	end
end

-- So hoch sind die Sohlen gerade über dem Boden. Im Sprung bleiben die Kreise am Boden liegen. Direkt nach der Landung federt er noch: so lange zählt der gemessene Abstand weiter
local function hoehe(r: Rec, w: BasePart, g: any): number
	local springt = g ~= nil and (g.inLuft or w.AssemblyLinearVelocity.Y > 12) -- schon beim Abheben, nicht erst, wenn der Boden sichtbar weiter weg ist
	if not g or not (springt or r.hub > 0.02) then return 0 end
	-- Gemessen wird nur alle paar Hundertstel; dazwischen zählt, wie hoch er jetzt über der zuletzt gefundenen Stelle ist – sonst sänke der Kreis beim Fallen in den Boden
	local boden = if springt and g.bodenY then (w.Position.Y - g.bodenY) / math.max(0.1, r.gross) else g.boden
	local hub = if boden then math.max(0, boden - AuraBild.FUSS) elseif springt then math.max(r.hub, 3) else 0 -- kein Boden in Reichweite: Der Kreis bleibt, wo er zuletzt war
	return if not springt and hub > 0.7 then 0 else hub
end
-- Kurz vor dem Zeichnen: L.bild läuft erst danach, der Kreis hinge einem Springenden sonst immer ein Bild hinterher
function L.nachsetzen()
	for _, r in liste do
		local a, w = r.aura, r.wurzel
		if not a or not w or not r.an or not r.nah or not a.ordner.Parent then continue end
		local hub = hoehe(r, w, r.regung)
		if hub ~= r.hub then
			r.hub = hub
			a.heben(hub)
		end
	end
end

function L.eilt() ordnenAb = 0 end
function L.bild(_dt: number)
	local cam = workspace.CurrentCamera
	if not cam then return end
	local t = os.clock()
	bildNr += 1
	if t >= ordnenAb then
		ordnenAb = t + 0.15
		ordnen(t, cam)
	end
	L.bewegt, L.teile = 0, 0
	AuraBild.malzeit(L.MALZEIT[math.clamp(Leistung.stufe, 1, 3)])
	local ccf = cam.CFrame
	for i, r in liste do
		local a, w = r.aura, r.wurzel
		-- nicht an = weit weg und ausgeschaltet: ruht ganz; ohne Parent = Der Roboter ist eben verschwunden
		if not a or not w or not r.an or not a.ordner.Parent or not (r.nah or (bildNr + i) % 3 == 0) then continue end
		if r.weit > 10 and ccf:PointToObjectSpace(w.Position).Z > 6 then continue end -- hinter der Kamera
		L.bewegt += 1
		L.teile += a.anzahl
		local dt = math.clamp(t - r.zeit, 0, 0.1)
		r.zeit = t
		local g = r.regung
		local hub = hoehe(r, w, g)
		r.hub = hub
		local gut, warum = pcall(a.bild, t + r.nr * 1.37, dt, if g then g.tief else 0, hub)
		if not gut then aufgeben(r, warum) end
	end
end

-- Die Denkmäler der Lobby können ebenso eine Aura tragen
local function halle(l: Instance)
	if l.Name ~= "Lobby" then return end
	-- nur die mit Skin oder Aura: Die übrigen (Waffen, Schaustücke) bekommen nie eine und blieben sonst nach dem Abbau der Lobby im Speicher hängen
	local function statue(m: Instance)
		if m.Name == "Statue" and (type(m:GetAttribute("Skin")) == "number" or nummer(m) > 0) then gekommen(m) end
	end
	for _, m in l:GetChildren() do statue(m) end
	l.ChildAdded:Connect(statue)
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
	workspace.ChildRemoved:Connect(function(m: Instance)
		if not wartet[m] then return end
		wartet[m]:Disconnect()
		wartet[m] = nil
	end)
	RunService.PreSimulation:Connect(L.bild)
	RunService.RenderStepped:Connect(L.nachsetzen)
end

return L
