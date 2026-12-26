--!strict
-- Private Runden beim Spieler. Welche Funktionen gerufen werden, steht oben in Mehr.luau.
-- Bisher nur das Tor in der Lobby (Privattor.luau): Das Rad auf der Tür dreht sich in Rucken wie ein Tresorschloss, die Augen glimmen langsam auf und ab.
-- Dazu die Seite „Eigene Regeln“ (Regelwahl.luau). Zu ihr führt noch kein Knopf: Eröffnen, Code-Eingabe und Warteraum brauchen den Server-Teil (Privat.luau).
local Leistung: any = require(script.Parent.Leistung)
local Werk: any = require(script.Parent.Werk)
local Regelwahl: any = require(script.Parent.Regelwahl)

local M = {}
M.gui = nil :: any
M.wunsch = nil :: any -- die zuletzt eingestellten Regeln; am Anfang die gemerkten aus dem Spielstand (Feld „pe“)
M.seite = nil :: any
M.WEIT = 90 -- weiter weg bewegt sich nichts
local RUCK, TAKT = math.rad(60), 2.4 -- je Takt eine Sechstel-Drehung, das ergibt durch die drei Speichen wieder dasselbe Bild

local tor: Model? = nil
local rad: Model? = nil
local grund: CFrame? = nil
local augen: { BasePart } = {}
local gesucht, zeit = -math.huge, 0
local code: any = nil

local function suchen()
	local halle = workspace:FindFirstChild("Lobby")
	local t = halle and halle:FindFirstChild("Privattor")
	if t == tor then return end
	tor, rad, grund, code = t :: Model?, nil, nil, nil
	table.clear(augen)
	if not t then return end
	local r = t:FindFirstChild("TorRad")
	if r and r:IsA("Model") then rad, grund = r, r:GetPivot() end
	for _, x in t:GetChildren() do
		if x.Name == "TorAuge" and x:IsA("BasePart") then table.insert(augen, x) end
	end
	code = t:GetAttribute("Code")
end

function M.start(gui: any)
	M.gui = gui
	gui.privatSeite = function(inhalt: any)
		local p = gui.profil
		M.wunsch = M.wunsch or (if p and type(p.pe) == "table" then p.pe else {})
		M.seite = Regelwahl.bauen(inhalt, M.wunsch, { spalten = if gui.schmal() then 3 else 5, geaendert = function(r: any) M.wunsch = r end })
		M.wunsch = M.seite.regeln
	end
end
function M.bild(dt: number, cam: Camera, _wurzel: BasePart?)
	zeit += dt
	if zeit - gesucht > 1 then
		gesucht = zeit
		suchen()
	end
	local r, g = rad, grund
	if not tor or not r or not g or (g.Position - cam.CFrame.Position).Magnitude > M.WEIT then return end
	local c = (tor :: Model):GetAttribute("Code")
	if c ~= code then -- ein neuer Code rastet hörbar ein
		code = c
		if c then Werk.klang("klick") end
	end
	if Leistung.stufe and Leistung.stufe <= 1 then return end -- „Niedrig“: steht still
	local n = zeit / TAKT
	local ganz = math.floor(n)
	local rest = math.clamp((n - ganz) * 3, 0, 1) -- ein Drittel des Takts drehen, dann einrasten
	r:PivotTo(g * CFrame.Angles((ganz % 6 + rest * rest * (3 - 2 * rest)) * RUCK, 0, 0)) -- die Achse des Rads ist die x-Achse seiner Nabe
	local hell = 0.14 + 0.14 * math.sin(zeit * 1.3)
	for _, a in augen do a.Transparency = hell end
end

return M
