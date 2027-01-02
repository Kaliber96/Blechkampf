--!strict
-- Private Runden beim Spieler. Welche Funktionen gerufen werden, steht oben in Mehr.luau.
-- Das Tor in der Lobby (Privattor.luau): Das Rad auf der Tür dreht sich in Rucken wie ein Tresorschloss, die Augen glimmen langsam auf und ab.
-- Dazu der Warteraum auf der Seite „Spielen“ und die Seite „Eigene Regeln“ (Regelwahl.luau). Eröffnen und Code-Eingabe: Modusmenue.luau.
local Leistung: any = require(script.Parent.Leistung)
local Werk: any = require(script.Parent.Werk)
local Regelwahl: any = require(script.Parent.Regelwahl)
local Glas: any = require(script.Parent.Glas)
local RS = game:GetService("ReplicatedStorage")
local Felder = require(RS.Shared.Regelfelder)
local Spielwahl = require(RS.Shared.Spielwahl)
local Netz = require(RS.Shared.Netz)

local M = {}
M.gui = nil :: any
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

-- Warteraum: Code, Einstellungen, wer da ist, Start. Steht auf der Seite „Spielen“ statt der Abstimmung
local function warteraum(inhalt: any, s: any)
	local G, p = M.gui, s.privat
	local r = Felder.sauber(p.regeln)
	local modusName, text = Regelwahl.MODI[r.modus], nil
	-- Code: groß, damit man ihn vorlesen kann
	local z = G.zeile(-11, 64)
	z.Name = "CodeZeile"
	Werk.text(z, "Code für deine Freunde", UDim2.fromOffset(14, 5), UDim2.new(0.6, -20, 0, 18), 14, Werk.GRAU, 12, true)
	local c = Werk.text(z, p.code or "…", UDim2.fromOffset(14, 22), UDim2.new(0.6, -20, 0, 38), 34, Werk.WEISS, 12, true)
	c.Name = "Code"
	c:SetAttribute("Fest", true)
	if p.code then
		local b = G.knopf(z, "Freunde einladen", Glas.AKZENT, function() M.einladen(p.code) end)
		b.Name, b.AnchorPoint, b.Position, b.Size, b.ZIndex = "Einladen", Vector2.new(1, 0.5), UDim2.new(1, -10, 0.5, 0), UDim2.new(0.36, 0, 0, 42), 13
	end
	-- Start
	local st = G.zeile(-10, 54)
	st.Name = "StartZeile"
	local function halb(name: string, t: string, farbe: any, links: boolean, klick: () -> ())
		local b = G.knopf(st, t, farbe, klick)
		b.Name, b.Position, b.Size, b.ZIndex = name, UDim2.new(if links then 0 else 0.6, if links then 12 else 4, 0, 6), UDim2.new(if links then 0.6 else 0.4, -14, 0, 42), 13
		b.TextScaled = true
		Werk.neu("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 9 }, b)
	end
	if p.gast then
		halb("Los", if p.start then "Start anhalten" else "Runde starten", if p.start then nil else Glas.AKZENT, true, function() G.senden("privat", if p.start then "halt" else "los") end)
	else
		Werk.text(st, "Der Gastgeber startet die Runde", UDim2.fromOffset(14, 14), UDim2.new(0.6, -20, 0, 26), 16, Werk.WEISS, 12, true)
	end
	halb("Heim", "Verlassen", nil, false, function() G.senden("privat", "heim") end)
	-- Einstellungen
	for i, w in s.wahl or {} do
		if w.modus == r.modus then M.gui.modusmenue.nr = i end
	end
	text = Spielwahl.kurzText(r.modus, Spielwahl.vonSatz(r)) or "Alles wie immer"
	G.eintrag(-9, modusName, text, if p.gast then "Ändern" else nil, nil, function() G.modusmenue.auf(G.modusmenue.nr) end).Name = "Einstellungen"
	G.eintrag(-8, "Alle Regeln", if Felder.veraendert(r) then "Geänderte Regeln: ohne Coins und XP." else "Karte, Leben, Tempo, Waffen und mehr", if p.gast then "Einstellen" else "Ansehen", nil, function() G.menu(true, "privat") end).Name = "AlleRegeln"
	-- Wer ist da?
	local namen = {}
	for i, x in p.leute do namen[i] = x.n end
	local l = G.zeile(-7, 52)
	l.Name = "Leute"
	Werk.text(l, "Mitspieler: " .. #p.leute .. " von " .. p.max, UDim2.fromOffset(14, 5), UDim2.new(1, -28, 0, 20), 16, Werk.WEISS, 12, true)
	local n = Werk.text(l, table.concat(namen, ", "), UDim2.fromOffset(14, 26), UDim2.new(1, -28, 0, 20), 14, Werk.GRAU, 12, true)
	n:SetAttribute("Fest", true)
	if r.teams == "waehlen" and Spielwahl.teams(r.modus) then
		local t = G.zeile(-6, 54)
		t.Name = "Teamwahl"
		local mein: number? = nil
		for _, x in p.leute do
			if x.u == game:GetService("Players").LocalPlayer.UserId then mein = x.t end
		end
		for i, name in { "Team Rot", "Team Blau" } do
			local b = G.knopf(t, name, if mein == i - 1 then Glas.AKZENT else nil, function() G.senden("privat", "team", i - 1) end)
			b.Name, b.Position, b.Size, b.ZIndex = "Team" .. i, UDim2.new((i - 1) / 2, 12, 0, 6), UDim2.new(0.5, -20, 0, 42), 13
		end
	end
	for _, x in { z, st, l } do G.ordnung(x, x.LayoutOrder) end
end
-- Freunde einladen: das Fenster von Roblox. In den Startdaten steht nur der Code; der Server prüft ihn wie einen getippten
function M.einladen(c: string)
	local ich = game:GetService("Players").LocalPlayer
	local S: any = game:GetService("SocialService")
	task.spawn(function()
		local ok, geht = pcall(function() return S:CanSendGameInviteAsync(ich) end)
		if ok and geht then
			ok = pcall(function()
				local o: any = Instance.new("ExperienceInviteOptions")
				o.LaunchData = "p:" .. c
				S:PromptGameInvite(ich, o)
			end)
		end
		if not (ok and geht) then M.gui.meldung("Einladen geht hier nicht. Sag deinen Freunden den Code.", false) end
	end)
end

function M.start(gui: any)
	M.gui = gui
	gui.senden = function(...: any) Netz.holen("Aktion"):FireServer(...) end
	gui.warteraum = warteraum
	-- Unter der Abstimmung: wer schon einen Code hat
	gui.privatZeile = function(_: any, nr: number)
		gui.eintrag(nr, "Private Runde", "Du hast einen Code von Freunden? Hier geht es zu ihnen.", "Mit Code beitreten", nil, function() gui.modusmenue.codeAuf() end).Name = "PrivatZeile"
	end
	gui.privatSeite = function(inhalt: any)
		local p = gui.stand and gui.stand.privat
		if not p then return end
		gui.eintrag(-2, "Eigene Regeln", if p.gast then "Gilt sofort für alle in dieser Runde." else "Nur der Gastgeber kann sie ändern.").Name = "EigeneRegeln" -- („Zurück“ steht oben auf der Seite wie überall im Menü)
		M.seite = Regelwahl.bauen(inhalt, p.regeln, { spalten = if gui.schmal() then 3 else 5, nurLesen = not p.gast, geaendert = function(r: any) gui.senden("privat", "regeln", { regeln = r }) end })
	end
end
-- Angekommen im Warteraum: Das Menü mit dem Code geht einmal von selbst auf
function M.stand(vor: any, s: any)
	if s.privat and s.phase == "pause" and s.privat.bereit and not M.gezeigt then
		M.gezeigt = true
		M.gui.menu(true, "spielen")
	elseif not s.privat then
		M.gezeigt = false
	end
end
M.gezeigt = false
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
