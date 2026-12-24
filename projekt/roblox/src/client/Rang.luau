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
local function schild(sp: Player)
	local figur = sp.Character
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	local hum = figur and figur:FindFirstChildOfClass("Humanoid")
	if not figur or not wurzel or not hum then return end
	local lv, rang = M.von(sp)
	if not lv then return end
	local b: any = figur:FindFirstChild("Rangschild")
	if not b then
		b = W.neu("BillboardGui", { AutoLocalize = false, Name = "Rangschild", Adornee = wurzel, Size = UDim2.fromOffset(170, 38), StudsOffset = Vector3.new(0, 3.7, 0), MaxDistance = 70, AlwaysOnTop = false, LightInfluence = 0 }, figur)
		local n = W.text(b, sp.DisplayName, UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.52), 17, W.WEISS, 1)
		n.Name = "Wer"
		n.TextStrokeTransparency = 0.4
		n:SetAttribute("Fest", true)
		local r = W.text(b, "", UDim2.fromScale(0, 0.52), UDim2.fromScale(1, 0.44), 14, W.WEISS, 1)
		r.Name = "Rang"
		r.TextStrokeTransparency = 0.4
		r:SetAttribute("Fest", true)
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- der gewöhnliche Name stünde sonst doppelt da
	end
	local t = "★ " .. lv .. "  " .. Sprache.t(rang.n)
	local meister = tonumber(sp:GetAttribute("Meister")) or 0 -- höchste Stufe der Spielart-Meisterschaft
	if meister > 0 then t ..= "  ◆ " .. meister end
	if b.Rang.Text ~= t then
		b.Rang.Text = t
		b.Rang.TextColor3 = Bau.farbe(rang.c)
	end
end
function M.start()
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
