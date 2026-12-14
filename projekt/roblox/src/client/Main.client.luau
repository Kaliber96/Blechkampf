--!strict
-- Blechduell für Roblox – Teil des Spielers: Eingaben, Kamera, Anzeige. Entscheidungen (Treffer, Coins, Käufe) trifft immer der Server.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local Netz = require(RS.Shared.Netz)
local D: any = require(RS.Shared.Daten)
local Gui = require(script.Parent.Gui)
local Waffe = require(script.Parent.Waffe)

local spieler = Players.LocalPlayer
local SICHT = 80 -- Sichtfeld in Grad
local sprint = false
local drehung = 0

-- Roblox-eigene Anzeigen ausblenden (eigene Lebens- und Punkteanzeige)
task.spawn(function()
	for _ = 1, 20 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, false)
		end)
		if ok then break end
		task.wait(0.5)
	end
end)

Gui.start()

local function imSpiel(): boolean
	return not Gui.menuOffen and Waffe.figur() ~= nil and Gui.stand ~= nil and Gui.stand.phase == "spiel"
end

Netz.holen("Stand").OnClientEvent:Connect(function(s: any)
	Gui.standNeu(s)
end)
Netz.holen("Profil").OnClientEvent:Connect(function(p: any)
	Gui.profilNeu(p)
end)
Netz.holen("Meldung").OnClientEvent:Connect(function(t: any, gut: any)
	Gui.meldung(tostring(t), gut ~= false)
	Waffe.ton("knopf", if gut ~= false then 1.2 else 0.7, 0.4)
end)
Netz.holen("Waffe").OnClientEvent:Connect(function(d: any)
	Waffe.setzen(d)
end)
Netz.holen("Effekt").OnClientEvent:Connect(function(art: any, e: any)
	if art == "spur" then
		for _, ende in e.nach do
			Waffe.spur(e.von, ende, Color3.fromRGB(255, 150, 110))
		end
		local cam = workspace.CurrentCamera
		if cam and not e.sil then
			local nah = math.clamp(1 - (cam.CFrame.Position - e.von).Magnitude / 140, 0, 1)
			if nah > 0.05 then Waffe.ton("schuss", 1, 0.35 * nah) end
		end
	elseif art == "kill" then
		Gui.abschuss(e)
		Waffe.truemmer(e.pos, e.of)
		if e.opfer == spieler.DisplayName and not e.zombie then Waffe.ton("tot", 0.8, 0.5) end
	elseif art == "treffer" then
		Gui.treffer(e)
		Waffe.ton("treffer", if e.tot then 0.7 elseif e.kopf then 1.6 else 1.2, 0.45)
	elseif art == "schaden" then
		Gui.schaden()
		Waffe.kick += 0.02
	elseif art == "explosion" then
		Waffe.explosion(e.pos, e.r)
	end
end)

-- ---------- Eingaben ----------
local function menueUmschalten()
	Gui.menu(not Gui.menuOffen)
	Waffe.feuert = false
	Waffe.zielt = false
end

UIS.InputBegan:Connect(function(ein: InputObject, verarbeitet: boolean)
	local t, k = ein.UserInputType, ein.KeyCode
	if k == Enum.KeyCode.M or k == Enum.KeyCode.DPadUp then
		if not UIS:GetFocusedTextBox() then menueUmschalten() end
		return
	end
	if k == Enum.KeyCode.Tab then
		Gui.tafelZeigen(true)
		Gui.tafelNeu()
		return
	end
	if verarbeitet or UIS:GetFocusedTextBox() then return end
	if k == Enum.KeyCode.B then
		if Gui.stand and Gui.stand.modus == "zm" and Gui.stand.phase == "spiel" then
			Gui.menu(true, "zmshop")
			Waffe.feuert = false
		end
		return
	end
	if not imSpiel() then return end
	if t == Enum.UserInputType.MouseButton1 or k == Enum.KeyCode.ButtonR2 then
		Waffe.feuert = true
	elseif t == Enum.UserInputType.MouseButton2 or k == Enum.KeyCode.ButtonL2 then
		Waffe.zielt = not Waffe.laedt
	elseif k == Enum.KeyCode.R or k == Enum.KeyCode.ButtonX then
		Waffe.nachladen()
	elseif k == Enum.KeyCode.LeftShift or k == Enum.KeyCode.ButtonL3 then
		sprint = true
	end
end)

UIS.InputEnded:Connect(function(ein: InputObject)
	local t, k = ein.UserInputType, ein.KeyCode
	if t == Enum.UserInputType.MouseButton1 or k == Enum.KeyCode.ButtonR2 then
		Waffe.feuert = false
	elseif t == Enum.UserInputType.MouseButton2 or k == Enum.KeyCode.ButtonL2 then
		Waffe.zielt = false
	elseif k == Enum.KeyCode.LeftShift or k == Enum.KeyCode.ButtonL3 then
		sprint = false
	elseif k == Enum.KeyCode.Tab then
		Gui.tafelZeigen(false)
	end
end)

if UIS.TouchEnabled and not UIS.MouseEnabled then
	Gui.touchKnoepfe(function(an: boolean)
		Waffe.feuert = an and imSpiel()
	end, function()
		Waffe.zielt = not Waffe.zielt and imSpiel()
	end, function()
		Waffe.nachladen()
	end, menueUmschalten)
end

-- ---------- Jedes Bild ----------
local letzteFigur: Model? = nil
RunService:BindToRenderStep("Blechduell", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
	local cam = workspace.CurrentCamera
	if not cam then return end
	local c, hum, _ = Waffe.figur()
	local aktiv = imSpiel()
	if c and hum then
		if c ~= letzteFigur then
			letzteFigur = c
			cam.CameraType = Enum.CameraType.Custom
			cam.CameraSubject = hum
		end
		local w = Waffe.w
		local fernrohr = false
		if w then
			local art = D.WAFFEN[Waffe.wi]
			fernrohr = Waffe.zielt and art ~= nil and (art.m == "sniper" or art.m == "jagd")
			local ziel = if not Waffe.zielt then SICHT elseif fernrohr then 24 else 58
			cam.FieldOfView += (ziel - cam.FieldOfView) * math.min(1, dt * 14)
			hum.WalkSpeed = 16.9 * w.spd * (if Waffe.zielt then 0.6 elseif sprint and not Waffe.feuert then 1.3 else 1)
			Gui.munition(Waffe.ammo, w.mag, Waffe.laedt, Waffe.name(), Waffe.zusatz)
			Gui.streuung(math.clamp(Waffe.streuung() * 220, 2, 60) + Waffe.rueckstoss * 6)
		end
		Gui.zielfernrohr(fernrohr and aktiv)
		Gui.leben(hum.Health, hum.MaxHealth)
		UIS.MouseIconEnabled = Gui.menuOffen
		Waffe.bild(dt, aktiv, not fernrohr)
		-- Rückstoß: kurzer Ruck der Kamera nach oben, klingt von selbst ab
		if Waffe.kick > 0.0005 then
			cam.CFrame *= CFrame.Angles(Waffe.kick, 0, 0)
			Waffe.kick *= math.max(0, 1 - dt * 9)
		end
	else
		-- Kein Roboter (Pause, zerstört): Die Kamera kreist über der Karte
		letzteFigur = nil
		Waffe.bild(dt, false, false)
		Gui.zielfernrohr(false)
		UIS.MouseIconEnabled = true
		drehung += dt * 0.12
		local s = Gui.stand
		local breite = if s then math.max(s.mitte[1], s.mitte[2]) else 100
		local radius = breite * 0.55
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 70
		cam.CFrame = CFrame.lookAt(Vector3.new(math.cos(drehung) * radius, breite * 0.42 + 12, math.sin(drehung) * radius), Vector3.new(0, 4, 0))
	end
end)

Netz.holen("Aktion"):FireServer("stand")
