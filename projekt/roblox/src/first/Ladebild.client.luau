--!strict
-- Ladebild beim Beitritt (liegt in ReplicatedFirst und läuft vor allem anderen): Name des Spiels, Fortschritt, ein Tipp.
-- Es ersetzt das Ladebild von Roblox und geht, sobald der Spieler-Teil den ersten Stand vom Server hat (Merkmal „Bereit“ am Spieler),
-- spätestens nach 20 Sekunden. Der Übersetzer (Sprache.luau) ist hier noch nicht geladen, darum stehen die paar Texte in allen Sprachen in einer
-- eigenen kleinen Datei daneben (Ladetexte.luau, erzeugt von tools/sprache.py). Es gilt die Sprache aus der Roblox-Einstellung des Spielers;
-- was er im Spiel gewählt hat, weiß nur der Server, und der ist noch nicht so weit.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")

local spieler = Players.LocalPlayer
-- Texte in der Sprache des Spielers: vorn die Tipps, dann „Die Welt wird geladen …“ und „Gleich geht es los …“
local function texteHolen(): { string }
	local datei = script.Parent and script.Parent:WaitForChild("Ladetexte", 5)
	if not datei then return { "", "", "" } end
	local holen: any = require
	local L: any = holen(datei)
	local ok, gebiet = pcall(function() return game:GetService("LocalizationService").RobloxLocaleId end)
	if not ok or type(gebiet) ~= "string" or gebiet == "" then
		ok, gebiet = pcall(function() return (spieler :: any).LocaleId end)
	end
	-- „pt-br“ → „pt“, „zh-tw“ → „zh-hant“; dieselbe Regel wie Sprache.ausGebiet
	local g: string? = if ok and type(gebiet) == "string" then string.lower(gebiet) else nil
	while g do
		local t = L.TEXTE[g] or L.TEXTE[L.GEBIET[g] or ""]
		if t then return t end
		g = string.match(g, "^(.+)[-_]%w*$")
	end
	return L.TEXTE.en
end

local function neu(klasse: string, werte: { [string]: any }, eltern: Instance?): any
	local i: any = Instance.new(klasse)
	for k, v in werte do i[k] = v end
	if eltern then i.Parent = eltern end
	return i
end
local GELB, GRAU = Color3.fromRGB(255, 58, 64), Color3.fromRGB(154, 166, 191)
local gui = neu("ScreenGui", { AutoLocalize = false, Name = "Ladebild", IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false, DisplayOrder = 100 })
local grund = neu("Frame", { Name = "Grund", BackgroundColor3 = Color3.fromRGB(18, 23, 34), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, gui)
neu("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 130, 160)), Rotation = 90 }, grund)
local titel = neu("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.38), Size = UDim2.new(0.8, 0, 0, 80), Text = "BLECHDUELL", Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = GELB }, grund)
neu("UITextSizeConstraint", { MaxTextSize = 72 }, titel)
local spur = neu("Frame", { BackgroundColor3 = Color3.fromRGB(45, 55, 78), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.58), Size = UDim2.new(0.5, 0, 0, 10) }, grund)
neu("UISizeConstraint", { MaxSize = Vector2.new(420, 10) }, spur)
neu("UICorner", { CornerRadius = UDim.new(0.5, 0) }, spur)
local balken = neu("Frame", { Name = "Balken", BackgroundColor3 = GELB, BorderSizePixel = 0, Size = UDim2.fromScale(0.05, 1) }, spur)
neu("UICorner", { CornerRadius = UDim.new(0.5, 0) }, balken)
local stand = neu("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.58, 12), Size = UDim2.new(0.8, 0, 0, 20), Text = "", TextSize = 14, Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(240, 244, 252) }, grund)
local tipp = neu("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.92), Size = UDim2.new(0.86, 0, 0, 40), Text = "", TextSize = 16, TextWrapped = true, Font = Enum.Font.GothamMedium, TextColor3 = GRAU }, grund)
gui.Parent = spieler:WaitForChild("PlayerGui")
pcall(function() ReplicatedFirst:RemoveDefaultLoadingScreen() end)

task.spawn(function()
	local TEXTE = texteHolen() -- erst jetzt: Das Bild steht schon da
	tipp.Text = TEXTE[math.random(1, #TEXTE - 2)]
	local seit, anteil, meiste = os.clock(), 0.05, 1
	while true do
		local dauer = os.clock() - seit
		local geladen = game:IsLoaded()
		local fertig = spieler:GetAttribute("Bereit") == true and geladen
		if (fertig and dauer > 1) or dauer > 20 then break end
		-- Fortschritt: Welt geladen, offene Dateien, Spieler-Teil bereit – der Balken geht nie rückwärts
		local offen = tonumber(ContentProvider.RequestQueueSize) or 0
		meiste = math.max(meiste, offen)
		anteil = math.max(anteil, math.min(0.92, 0.1 + math.min(dauer, 4) * 0.05 + (if geladen then 0.3 else 0) + (1 - offen / meiste) * 0.25))
		balken.Size = UDim2.fromScale(anteil, 1)
		stand.Text = TEXTE[#TEXTE - (if geladen then 0 else 1)]
		task.wait(0.1)
	end
	balken.Size = UDim2.fromScale(1, 1)
	task.wait(0.15)
	local weg = TweenInfo.new(0.5)
	TweenService:Create(grund, weg, { BackgroundTransparency = 1 }):Play()
	TweenService:Create(spur, weg, { BackgroundTransparency = 1 }):Play()
	TweenService:Create(balken, weg, { BackgroundTransparency = 1 }):Play()
	for _, l in { titel, stand, tipp } do TweenService:Create(l, weg, { TextTransparency = 1 }):Play() end
	task.wait(0.55)
	gui:Destroy()
end)
