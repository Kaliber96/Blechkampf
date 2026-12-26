--!strict
-- Level und Rang der Mitspieler: Schild über dem Roboter und Zusatz in der Punktetafel.
-- Das Level setzt der Server als Merkmal „Level“ am Spieler (dazu, wenn vorhanden, „Prestige“; je Prestige zählen 100 Level mehr).
-- Fehlt das Merkmal, bleibt der gewöhnliche Name stehen.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local R = require(RS.Shared.Regeln)
local Bau = require(RS.Shared.Bau)
local Sprache = require(RS.Shared.Sprache)
local W = require(script.Parent.Werk)
local Text = require(script.Parent.Text)
local Goldschild = require(script.Parent.Goldschild)

local M = {}
M.eigen = nil :: any -- liefert das eigene Profil
-- Level zum Anzeigen und Rang dazu
function M.von(sp: Player): (number?, any)
	local lv = tonumber(sp:GetAttribute("Level"))
	local pr = tonumber(sp:GetAttribute("Prestige"))
	local ges = if lv and pr then pr * R.MAXLEVEL + lv else nil
	if sp == Players.LocalPlayer and M.eigen then
		local p: any = M.eigen()
		if type(p) == "table" and tonumber(p.level) then lv, ges = tonumber(p.level), tonumber(p.gesamt) end
	end
	if not lv or lv ~= lv then return nil, nil end
	return math.floor(lv), R.rang(ges or lv)
end
-- Zusatz für die Punktetafel (RichText), leer ohne Level
function M.zusatz(uid: any): string
	if type(uid) ~= "number" then return "" end
	for _, sp in Players:GetPlayers() do
		if sp.UserId == uid then
			local lv, rang = M.von(sp)
			return if lv then string.format('  <font size="13" color="%s">Lv %d</font>', rang.c, lv) else ""
		end
	end
	return ""
end
-- Name in der Punktetafel (RichText) in der Farbe des Spielers; mit goldenem Schild aus dem Laden in Gold. e = Zeile der Tafel
-- Im Team-Match bleibt der Name in der Teamfarbe (sonst wüsste man nicht, wer wohin gehört): Dann sind nur „VIP“ und die Kante golden
function M.name(e: any, farbe: string, team: boolean): string
	local gold, dazu = Goldschild.zeile(e.uid)
	return string.format('<font color="%s">%s</font>%s', if team then farbe else gold or farbe, e.name, dazu)
end
M.gold = Goldschild
local HOCH = 24
-- Höchste Stufe der Spielart-Meisterschaft (1 bis 10): ein Blechschädel, je zwei Stufen Bronze, Silber, Gold, Platin und zuletzt Rot, daneben die Stufe
local function meisterZeigen(b: any, stufe: number)
	local k = b:FindFirstChild("Meister")
	if k and k:GetAttribute("Stufe") == stufe then return end
	if k then k:Destroy() end
	if stufe <= 0 then return end
	local farbe = W.MEDAILLE[math.ceil(stufe / 2)] or W.AKZENT
	k = W.neu("Frame", { Name = "Meister", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(46, HOCH - 2) }, b)
	k:SetAttribute("Stufe", stufe)
	W.wert(W.neu("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, HOCH - 2, 1, 0) }, k), "schaedel", 1, 1, farbe)
	local z = W.text(k, tostring(stufe), UDim2.fromOffset(HOCH + 1, 2), UDim2.new(1, -HOCH - 1, 1, -4), 17, farbe, 1, true)
	z.Name = "Zahl"
	z.TextStrokeTransparency = 0.3
	z:SetAttribute("Fest", true)
end
local function schild(sp: Player)
	local figur = sp.Character
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	local hum = figur and figur:FindFirstChildOfClass("Humanoid")
	if not figur or not wurzel or not hum then return end
	local lv, rang = M.von(sp)
	if not lv then return end
	local b: any = figur:FindFirstChild("Rangschild")
	if not b then
		-- unten Name und Rang (38 hoch, Mitte 3,7 Studs über der Figur), darüber der Blechschädel der Meisterschaft
		b = W.neu("BillboardGui", { AutoLocalize = false, Name = "Rangschild", Adornee = wurzel, Size = UDim2.fromOffset(170, 38 + HOCH), SizeOffset = Vector2.new(0, HOCH / 2 / (38 + HOCH)), StudsOffset = Vector3.new(0, 3.7, 0), MaxDistance = 70, AlwaysOnTop = false, LightInfluence = 0 }, figur)
		local n = W.text(b, sp.DisplayName, UDim2.fromOffset(0, HOCH), UDim2.new(1, 0, 0, 20), 17, W.WEISS, 1)
		n.Name = "Wer"
		n.TextStrokeTransparency = 0.4
		n:SetAttribute("Fest", true)
		local r = W.text(b, "", UDim2.fromOffset(0, HOCH + 20), UDim2.new(1, 0, 0, 17), 14, W.WEISS, 1)
		r.Name = "Rang"
		r.TextStrokeTransparency = 0.4
		r:SetAttribute("Fest", true)
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- der gewöhnliche Name stünde sonst doppelt da
	end
	local t = "Lv " .. lv .. "  " .. Sprache.t(rang.n)
	meisterZeigen(b, math.floor(tonumber(sp:GetAttribute("Meister")) or 0))
	Goldschild.amNamen(b, sp, HOCH)
	if b.Rang.Text ~= t then
		b.Rang.Text = t
		b.Rang.TextColor3 = Bau.farbe(rang.c)
	end
end
function M.start()
	Goldschild.start()
	local function alle()
		for _, sp in Players:GetPlayers() do
			if sp ~= Players.LocalPlayer then pcall(schild, sp) end
		end
	end
	Text.beiWechsel(alle)
	task.spawn(function()
		while true do
			alle()
			task.wait(1)
		end
	end)
end

return M
