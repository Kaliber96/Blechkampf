--!strict
-- Serie & erste Schritte (seit R-1.2): Karte für die Startseite des Menüs, ein kleines „Nächstes Ziel“ in der Lobby und die Einblendung
-- „Schritt geschafft“. Zeigt nur an, was der Server im Profil schickt (serie, ersterSieg, einsteiger, kurz) – gutgeschrieben wird dort.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local F = require(RS.Shared.Fortschritt)
local Ziele = require(RS.Shared.Ziele)
local Netz = require(RS.Shared.Netz)
local Text = require(script.Parent.Text)
local Glas = require(script.Parent.Glas)
local W = require(script.Parent.Werk)
local Wahlfeld = require(script.Parent.Wahlfeld)

local E = {}

local BG = Color3.fromRGB(18, 23, 34)
local AKZENT = Glas.AKZENT
local WEISS = Color3.fromRGB(240, 244, 252)
local GRAU = Color3.fromRGB(154, 166, 191)
local GRUEN = Color3.fromRGB(110, 226, 110)
local ROT = Color3.fromRGB(255, 150, 138)
local FETT = Enum.Font.GothamBold

local profil: any = nil
local Gui: any = nil

local function neu(klasse: string, eig: { [string]: any }, eltern: Instance?): any
	local i: any = Instance.new(klasse)
	for k, v in eig do i[k] = v end
	if eltern then i.Parent = eltern end
	return i
end
local function rund(i: Instance, r: number)
	neu("UICorner", { CornerRadius = UDim.new(0, r) }, i)
end
local function rand(i: Instance, farbe: Color3, durch: number)
	neu("UIStroke", { Color = farbe, Thickness = 1.4, Transparency = durch, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, i)
end
local function zeile(eltern: Instance, t: string, pos: UDim2, groesse: UDim2, schrift: number, farbe: Color3, z: number): TextLabel
	local l: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, Text = t, Position = pos, Size = groesse, TextScaled = true, Font = FETT, TextColor3 = farbe,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z, TextStrokeColor3 = BG, TextStrokeTransparency = if farbe == AKZENT then 0.3 else 1 }, eltern) -- Rot nur mit dunklem Umriss
	neu("UITextSizeConstraint", { MaxTextSize = schrift, MinTextSize = 8 }, l)
	return l
end

-- Das nächste Ziel: erst die ersten Schritte, dann die Kurz-Aufgaben mit vollem Lohn, dann die offene Tages- oder Wochenaufgabe, die am
-- weitesten ist, zuletzt die Zusatz-Aufgabe (Kurz-Aufgabe mit einem Drittel der Coins). Ergebnis: Ziel, Erklärung, Lohn, erledigt, gesamt
function E.ziel(p: any): (string?, string, string, number, number)
	local e = p and p.einsteiger
	if type(e) == "table" and e.naechster and e.schritte[e.naechster] then
		local s = e.schritte[e.naechster]
		return s.n, s.t, s.lohn, e.erledigt, #e.schritte
	end
	local k = p and p.kurz
	if type(k) == "table" and k.geschafft < k.max then
		return k.n, "Kurz-Aufgabe " .. (k.geschafft + 1) .. " von " .. k.max .. " für heute", k.lohn, k.ist, k.v
	end
	local a = if type(p) == "table" then Ziele.offeneAufgabe(p) else nil
	if a then return a.n, if a.woche then "Wochenaufgabe" else "Tagesaufgabe", a.lohn, a.ist, a.v end
	if type(k) == "table" then return k.n, "Zusatz-Aufgabe", k.lohn, k.ist, k.v end
	return nil, "", "", 0, 0
end

-- ---------- Karte im Menü ----------
function E.karte(eltern: Instance, nr: number)
	local p = if Gui then Gui.profil else profil
	if not p or type(p.serie) ~= "table" then return end
	local se = p.serie
	local k: Frame = neu("Frame", { Name = "EinstiegKarte", BackgroundColor3 = WEISS, BackgroundTransparency = Glas.KARTE, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 138), LayoutOrder = nr, ZIndex = 12 }, eltern)
	rund(k, 8)
	rand(k, AKZENT, 0.6)
	-- Serie
	zeile(k, "Tages-Serie – Tag " .. se.tag .. " von " .. #F.SERIE_COINS, UDim2.fromOffset(12, 6), UDim2.new(0.6, -12, 0, 20), 16, AKZENT, 13)
	local sieg = type(p.ersterSieg) == "table" and p.ersterSieg.offen
	local rechts = zeile(k, if sieg then "Erster Sieg heute: +50 % XP" else "Erster Sieg heute: geschafft", UDim2.new(0.6, 0, 0, 7), UDim2.new(0.4, -12, 0, 18), 13, if sieg then WEISS else GRUEN, 13)
	rechts.TextXAlignment = Enum.TextXAlignment.Right
	local reihe: Frame = neu("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -154, 0, 36), ZIndex = 12 }, k)
	neu("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, reihe)
	for i, coins in F.SERIE_COINS do
		local fertig = i < se.tag or (i == se.tag and se.geholt)
		local heute = i == se.tag and not se.geholt
		local f: Frame = neu("Frame", { BackgroundColor3 = if heute then AKZENT elseif fertig then GRUEN else WEISS, BackgroundTransparency = if heute then 0.05 elseif fertig then 0.72 else 0.9,
			BorderSizePixel = 0, Size = UDim2.new(1 / #F.SERIE_COINS, -5, 1, 0), LayoutOrder = i, ZIndex = 12 }, reihe)
		rund(f, 6)
		if fertig then
			W.wert(f, "c", 13, 0.74) -- schon eingesammelt: Die Münze liegt drin
		else
			local l = zeile(f, "+" .. coins, UDim2.fromOffset(2, 4), UDim2.new(1, -4, 1, -8), 15, if heute then WEISS else GRAU, 13)
			l.TextXAlignment = Enum.TextXAlignment.Center
			l:SetAttribute("Fest", true)
		end
	end
	local b: TextButton = neu("TextButton", { Name = "SerieHolen", Text = if se.geholt then "Morgen wieder" else "Abholen", TextScaled = true, Font = FETT, TextColor3 = if se.geholt then GRAU else WEISS,
		BackgroundColor3 = if se.geholt then BG else AKZENT, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 30), Size = UDim2.fromOffset(120, 36), ZIndex = 13,
		AutoButtonColor = not se.geholt, Active = not se.geholt }, k)
	rund(b, 8)
	neu("UITextSizeConstraint", { MaxTextSize = 16, MinTextSize = 8 }, b)
	neu("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, b)
	if not se.geholt then
		local gedrueckt = false
		b.Activated:Connect(function()
			if gedrueckt then return end -- das Profil baut die Karte gleich neu; der Server zahlt ohnehin nur einmal
			gedrueckt = true
			Netz.holen("Aktion"):FireServer("geschenk")
		end)
	end
	-- Nächstes Ziel
	local ziel, wie, lohn, ist, von = E.ziel(p)
	if ziel then
		zeile(k, "Nächstes Ziel: " .. ziel, UDim2.fromOffset(12, 74), UDim2.new(0.68, -12, 0, 20), 16, WEISS, 13)
		zeile(k, "+" .. lohn, UDim2.new(0.68, 0, 0, 74), UDim2.new(0.32, -12, 0, 20), 15, WEISS, 13).TextXAlignment = Enum.TextXAlignment.Right
		zeile(k, wie, UDim2.fromOffset(12, 95), UDim2.new(1, -24, 0, 16), 13, GRAU, 13)
		local bahn: Frame = neu("Frame", { BackgroundColor3 = WEISS, BackgroundTransparency = 0.84, BorderSizePixel = 0, Position = UDim2.fromOffset(12, 118), Size = UDim2.new(1, -84, 0, 8), ZIndex = 12 }, k)
		rund(bahn, 4)
		local voll: Frame = neu("Frame", { BackgroundColor3 = GRUEN, BorderSizePixel = 0, Size = UDim2.fromScale(math.clamp(ist / math.max(1, von), 0, 1), 1), ZIndex = 13 }, bahn)
		rund(voll, 4)
		local z = zeile(k, ist .. " / " .. von, UDim2.new(1, -66, 0, 113), UDim2.fromOffset(54, 16), 13, WEISS, 13)
		z.TextXAlignment = Enum.TextXAlignment.Right
	else
		zeile(k, "Spiel ein Match – danach gibt es neue Ziele.", UDim2.fromOffset(12, 84), UDim2.new(1, -24, 0, 22), 15, GRUEN, 13)
	end
end

-- ---------- Einblendung und Ziel in der Lobby ----------
local ruf: { rahmen: Frame, titel: TextLabel, unter: TextLabel }
local pille: { rahmen: Frame, text: TextLabel }
local schlange: { { titel: string, unter: string } } = {}
local zeigt = false
E.gezeigt = {} :: { string } -- letzte Einblendungen (für die Prüfungen)

local ZU, AUF = UDim2.new(0.5, 0, 0, 30), UDim2.new(0.5, 0, 0, 50) -- unter den Meldungen, über dem Fadenkreuz (auch am Handy)
local ZU_KAMPF, AUF_KAMPF = UDim2.new(-0.4, 0, 0, 166), UDim2.new(0, 16, 0, 166) -- unter der Aufgaben-Meldung (Lohn.luau)
local ZU_MENUE, AUF_MENUE = UDim2.new(0.5, 0, 1, -30), UDim2.new(0.5, 0, 1, -54) -- offenes Menü: am unteren Rand, sonst sind Reiter und „×“ so lange verdeckt
E.belegt = nil :: (() -> boolean)? -- sagt, ob die Rangliste am Matchende gerade den Bildschirm hat (setzt Main.client.luau)
local function filmOffen(): boolean
	if not Gui then return false end
	if E.belegt and E.belegt() then return true end
	return Gui.filmOffen == true or (Gui.lohn ~= nil and Gui.lohn.schau ~= nil and Gui.lohn.schau.Visible == true)
end
local function weiter()
	if zeigt then return end
	zeigt = true
	task.spawn(function()
		while #schlange > 0 do
			while filmOffen() do task.wait(0.2) end -- nicht über Kisten-Film oder Belohnung legen
			local x = table.remove(schlange, 1) :: { titel: string, unter: string }
			ruf.titel.Text = x.titel
			ruf.unter.Text = x.unter
			-- Im Kampf klein am linken Rand, damit das Fadenkreuz frei bleibt
			local s = Gui and Gui.stand
			local menue = Gui ~= nil and Gui.menuOffen == true
			local kampf = not menue and s ~= nil and s.phase ~= "pause" and s.phase ~= "ende"
			local zu, auf = if menue then ZU_MENUE elseif kampf then ZU_KAMPF else ZU, if menue then AUF_MENUE elseif kampf then AUF_KAMPF else AUF
			ruf.rahmen.AnchorPoint = Vector2.new(if kampf then 0 else 0.5, 0)
			ruf.rahmen.Size = UDim2.new(if kampf then 0.36 else 0.62, 0, 0, 48)
			ruf.rahmen.Position = zu
			ruf.rahmen.Visible = true
			TweenService:Create(ruf.rahmen, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = auf }):Play()
			if Gui and Gui.ton then Gui.ton("level", 1.35, 0.4) end
			task.wait(if #schlange > 0 then 1.8 else 3.2)
			ruf.rahmen.Visible = false
			task.wait(0.15)
		end
		zeigt = false
	end)
end

-- Neu geschaffte Schritte aus zwei Profilen hintereinander
function E.neuesProfil(p: any)
	local vor = profil
	profil = p
	if type(p) ~= "table" or type(p.einsteiger) ~= "table" or not vor or vor.nachladen ~= p.nachladen then return end
	local ziel = E.ziel(p)
	for i, s in p.einsteiger.schritte do
		local alt = vor.einsteiger.schritte[i]
		if s.fertig and alt and not alt.fertig then
			local titel = "Schritt geschafft: " .. s.n .. "   +" .. s.lohn
			table.insert(schlange, { titel = titel, unter = if ziel then "Als Nächstes: " .. ziel else "Alle ersten Schritte geschafft!" })
			table.insert(E.gezeigt, titel)
			weiter()
		end
	end
end

local function pilleNeu()
	local s = Gui.stand
	local an = profil ~= nil and s ~= nil and s.phase == "pause" and not Gui.menuOffen and not Gui.modusOffen
	local t, farbe = "", WEISS
	if an then
		if profil.nachladen then
			t, farbe = "Spielstand lädt noch nicht – deine Matches werden später nachgetragen", ROT
		elseif profil.serie and not profil.serie.geholt and not (profil.einsteiger and profil.einsteiger.naechster == 1) then -- Neulinge zuerst ins Match („Wähle dein erstes Match“), nicht ins Menü
			t = "Dein Tagesgeschenk wartet: Menü öffnen und abholen"
		else
			local ziel, _, lohn, ist, von = E.ziel(profil)
			if ziel then t = "Nächstes Ziel: " .. ziel .. "  (" .. ist .. " / " .. von .. ")   +" .. lohn else an = false end
		end
	end
	if pille.rahmen.Visible ~= an then pille.rahmen.Visible = an end
	if an and pille.text:GetAttribute("Ziel") ~= t then
		pille.text:SetAttribute("Ziel", t) -- nur bei Änderung setzen (der Text kann übersetzt sein)
		pille.text.Text = t
		pille.text.TextColor3 = farbe
	end
end

-- Portale, deren Spielart zu einer eigenen offenen Aufgabe passt, tragen ein Schild – nur beim eigenen Spieler
local schilder: { [Instance]: BillboardGui } = {}
function E.portalSchilder(s: any)
	local lobby = if type(s) == "table" and s.phase == "pause" then workspace:FindFirstChild("Lobby") else nil
	for feld, b in schilder do
		if not lobby or not feld:IsDescendantOf(lobby) then
			b:Destroy()
			schilder[feld] = nil
		end
	end
	if not lobby then return end
	for _, feld in lobby:GetChildren() do
		local nr = if feld.Name == "PortalFeld" then feld:GetAttribute("Nr") else nil
		if type(nr) ~= "number" then continue end
		local w = (s.wahl or {})[nr]
		local passt = w ~= nil and Gui.passtZurAufgabe(w.modus)
		local b = schilder[feld]
		if passt and not b then
			-- Die Portal-Scheibe ist eine gekippte Walze, und jeder Versatz eines Schilds dreht sich mit ihr. Darum hängt es an einem eigenen Punkt darüber, oberhalb des Bildschirms.
			local scheibe = feld :: BasePart
			local punkt = neu("Attachment", { Name = "AufgabePunkt", Position = scheibe.CFrame:PointToObjectSpace(scheibe.Position + Vector3.new(0, 34.6, 0)) }, scheibe)
			b = neu("BillboardGui", { AutoLocalize = false, Name = "PasstZurAufgabe", Adornee = punkt, Size = UDim2.fromScale(17, 2.6), MaxDistance = 160, LightInfluence = 0 }, scheibe)
			local t = neu("TextLabel", { BackgroundColor3 = AKZENT, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Text = "Passt zu deiner Aufgabe", TextScaled = true, Font = Enum.Font.GothamBold, TextColor3 = WEISS }, b)
			neu("UICorner", { CornerRadius = UDim.new(0.5, 0) }, t)
			neu("UIPadding", { PaddingTop = UDim.new(0.16, 0), PaddingBottom = UDim.new(0.16, 0), PaddingLeft = UDim.new(0.05, 0), PaddingRight = UDim.new(0.05, 0) }, t)
			Text.beobachten(b)
			schilder[feld] = b
		elseif b then
			b.Enabled = passt
		end
	end
end

function E.start(gui: any)
	Gui = gui
	local sg: ScreenGui = neu("ScreenGui", { AutoLocalize = false, Name = "Einstieg", ResetOnSpawn = false, DisplayOrder = 20 }, (Players.LocalPlayer :: any):WaitForChild("PlayerGui"))
	-- Kisten-Film, Rangliste und Belohnung am Matchende haben den ganzen Bildschirm für sich
	task.spawn(function()
		while sg.Parent do
			sg.Enabled = not filmOffen()
			task.wait(0.1)
		end
	end)
	local r: Frame = neu("Frame", { Name = "SchrittGeschafft", Visible = false, BackgroundColor3 = BG, BackgroundTransparency = 0.08, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = AUF, Size = UDim2.new(0.62, 0, 0, 48) }, sg)
	neu("UISizeConstraint", { MaxSize = Vector2.new(560, 48), MinSize = Vector2.new(240, 48) }, r)
	Glas.tafel(r, 18, GRUEN, 0.16)
	local a = zeile(r, "", UDim2.fromOffset(12, 5), UDim2.new(1, -24, 0, 22), 18, AKZENT, 2)
	local b = zeile(r, "", UDim2.fromOffset(12, 27), UDim2.new(1, -24, 0, 16), 13, WEISS, 2)
	a.TextXAlignment, b.TextXAlignment = Enum.TextXAlignment.Center, Enum.TextXAlignment.Center
	ruf = { rahmen = r, titel = a, unter = b }
	local q: Frame = neu("Frame", { Name = "NaechstesZiel", Visible = false, BackgroundColor3 = BG, BackgroundTransparency = 0.25, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(0.5, 0, 0, 32) }, sg)
	neu("UISizeConstraint", { MaxSize = Vector2.new(620, 32), MinSize = Vector2.new(280, 32) }, q)
	Glas.tafel(q, 16, AKZENT, 0.28)
	local t = zeile(q, "", UDim2.fromOffset(14, 6), UDim2.new(1, -28, 1, -12), 15, WEISS, 2)
	t.TextXAlignment = Enum.TextXAlignment.Center
	pille = { rahmen = q, text = t }
	Text.beobachten(sg)
	Gui.startKarte = E.karte
	Netz.holen("Stand").OnClientEvent:Connect(function(s: any)
		E.portalSchilder(s)
		Wahlfeld.schilder(s)
	end)
	Netz.holen("Profil").OnClientEvent:Connect(function(p: any)
		E.neuesProfil(p)
	end)
	task.spawn(function()
		while true do
			pilleNeu()
			task.wait(0.5)
		end
	end)
end

return E
