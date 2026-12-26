--!strict
-- Goldenes Schild (Laden, VIP): die kleine Metalltafel und der goldene Name über dem Roboter in der Lobby, in der Punktetafel und bei der Siegerehrung, dazu die Begrüßung.
-- Wer es trägt, sagt allein das Merkmal „KaufSchild“ am Spieler (setzt der Server, siehe Ladenstand.merkmale); Aussehen nach Nummer: Kaufteile.wie("schild", nr).
-- Während des Kampfes trägt niemand Gold über dem Kopf: Das Schild soll weder verraten noch ablenken. Ohne Merkmal ändert dieses Modul nichts.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Kaufteile = require(RS.Shared.Kaufteile)
local Leistung = require(script.Parent.Leistung)
local Glas = require(script.Parent.Glas)
local W = require(script.Parent.Werk)
local neu = W.neu
local WEISS = Color3.new(1, 1, 1)

local G = {}
-- Von Gui gesetzt: Phase der Runde („pause“ = Lobby) und ob gerade ein Fenster offen ist
G.lage = nil :: (() -> (string?, boolean))?
G.platz = nil :: (() -> Instance?)? -- hier hinein kommt die Begrüßung (die Liste der Meldungen)
G.danach = nil :: (() -> ())? -- die Karte „Als Nächstes“ rückt zur Seite und wieder zurück

function G.nr(sp: Player?): number?
	local nr = if sp then sp:GetAttribute("KaufSchild") else nil
	return if type(nr) == "number" and Kaufteile.wie("schild", nr) then nr else nil
end
-- dasselbe nach UserId (Punktetafel, Siegerehrung); Bots haben keine
function G.nrVon(uid: any): number?
	if type(uid) ~= "number" then return nil end
	for _, sp in Players:GetPlayers() do
		if sp.UserId == uid then return G.nr(sp) end
	end
	return nil
end
function G.lobby(): boolean
	local l = G.lage
	return l ~= nil and (l()) == "pause"
end

-- ---------- Die Tafel: gewölbtes, poliertes Metall mit Fase, zwei Nieten und eingeprägter Schrift ----------
export type Tafel = { rahmen: any, glanz: any }
local function streifen(...: number): NumberSequence return Glas.kurve(...) end
-- z = unterste Ebene; Größe und Ort bestimmt der Rahmen „eltern“, den sie ganz füllt (am besten rund 2,4-mal so breit wie hoch)
function G.tafel(eltern: Instance, nr: number, z: number): Tafel?
	local x = Kaufteile.wie("schild", nr)
	if not x then return nil end
	local gold: Color3, tief: Color3 = x.f[1], x.f[2]
	local hell = gold:Lerp(WEISS, 0.72)
	local mitte = gold:Lerp(tief, 0.3)
	local t = neu("Frame", { Name = "Goldtafel", BackgroundColor3 = WEISS, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = z, ClipsDescendants = true }, eltern)
	neu("UICorner", { CornerRadius = UDim.new(0.28, 0) }, t)
	W.strich(t, tief:Lerp(Color3.new(0, 0, 0), 0.35), 1.2, 0.05)
	neu("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, hell), ColorSequenceKeypoint.new(0.42, gold), ColorSequenceKeypoint.new(0.5, mitte), ColorSequenceKeypoint.new(0.8, gold), ColorSequenceKeypoint.new(1, tief:Lerp(gold, 0.35)) }) }, t)
	-- vertieftes Feld: oben dunkle, unten helle Kante
	local feld = neu("Frame", { Name = "Feld", BackgroundColor3 = WEISS, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.94, 0.8), ZIndex = z + 1 }, t)
	neu("UICorner", { CornerRadius = UDim.new(0.26, 0) }, feld)
	neu("UIGradient", { Rotation = 90, Color = ColorSequence.new(gold, hell:Lerp(gold, 0.35)) }, feld)
	local kante = W.strich(feld, WEISS, 1, 0.1)
	neu("UIGradient", { Rotation = 90, Color = ColorSequence.new(tief, hell) }, kante)
	for _, ax in { 0.1, 0.9 } do -- Nieten
		local n = neu("Frame", { Name = "Niete", BackgroundColor3 = WEISS, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(ax, 0.5), Size = UDim2.fromScale(0.11, 0.26), ZIndex = z + 2 }, t)
		neu("UIAspectRatioConstraint", { AspectRatio = 1 }, n)
		W.kreis(n)
		neu("UIGradient", { Rotation = 60, Color = ColorSequence.new(hell, tief) }, n)
	end
	-- Schrift geprägt: helle Kante einen Hauch tiefer, darüber dunkle Bronze
	for i, f in { hell, tief:Lerp(Color3.new(0, 0, 0), 0.5) } do
		local l = neu("TextLabel", { Name = if i == 2 then "Wort" else "Praegung", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, if i == 2 then 0.5 else 0.55), Size = UDim2.fromScale(0.66, 0.74), Text = x.text, TextScaled = true, Font = W.TITEL, TextColor3 = f, ZIndex = z + 2 + i }, t)
		l:SetAttribute("Fest", true)
	end
	-- ein schmaler Lichtstreif, der ab und zu darüberzieht
	local glanz = neu("Frame", { Name = "Glanz", BackgroundColor3 = WEISS, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = z + 5 }, t)
	neu("UICorner", { CornerRadius = UDim.new(0.28, 0) }, glanz)
	local lauf = neu("UIGradient", { Name = "Lauf", Rotation = 22, Offset = Vector2.new(-1, 0), Transparency = streifen(0, 1, 0.4, 1, 0.5, 0.25, 0.6, 1, 1, 1) }, glanz)
	return { rahmen = t, glanz = lauf }
end
-- Lichtstreif von selbst alle paar Sekunden (auf „Niedrig“ steht er still)
local function funkeln(t: Tafel?)
	if not t or Leistung.stufe <= 1 then return end
	TweenService:Create(t.glanz, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, false, 2.6), { Offset = Vector2.new(1, 0) }):Play()
end
-- Schrift in poliertem Gold; stroke = dunkler Umriss, damit sie vor hellem Himmel lesbar bleibt
function G.vergolden(l: any, nr: number)
	l:SetAttribute("Ton", l.TextColor3) -- so sah sie ohne Gold aus
	l:SetAttribute("Rand", l.TextStrokeColor3)
	l:SetAttribute("RandDurch", l.TextStrokeTransparency)
	local gold: Color3 = Kaufteile.wie("schild", nr).f[1]
	l.TextColor3 = WEISS
	l.TextStrokeColor3, l.TextStrokeTransparency = Color3.fromRGB(48, 28, 4), 0.15
	neu("UIGradient", { Name = "Goldschrift", Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, gold:Lerp(WEISS, 0.65)), ColorSequenceKeypoint.new(0.5, gold), ColorSequenceKeypoint.new(1, gold:Lerp(WEISS, 0.25)) }) }, l)
end
local function entgolden(l: any)
	local g = l:FindFirstChild("Goldschrift")
	if not g then return end
	g:Destroy()
	l.TextColor3, l.TextStrokeColor3, l.TextStrokeTransparency = l:GetAttribute("Ton"), l:GetAttribute("Rand"), l:GetAttribute("RandDurch")
end

-- ---------- Über dem Roboter (Rang.luau ruft das jede Sekunde für jeden Mitspieler) ----------
-- b = das vorhandene Namensschild mit „Wer“ und vielleicht „Meister“; oben = Höhe der oberen Reihe. Gold nur in der Lobby
function G.amNamen(b: any, sp: Player, oben: number)
	local nr = if G.lobby() then G.nr(sp) else nil
	local alt = b:GetAttribute("Gold")
	local meister = b:FindFirstChild("Meister")
	if alt ~= nr then
		b:SetAttribute("Gold", nr)
		local da = b:FindFirstChild("VipOrt")
		if da then da:Destroy() end
		entgolden(b.Wer)
		if nr then
			G.vergolden(b.Wer, nr)
			local ort = neu("Frame", { Name = "VipOrt", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(52, oben - 3) }, b)
			funkeln(G.tafel(ort, nr, 1))
		end
	end
	-- Tafel und Blechschädel stehen nebeneinander, zusammen in der Mitte
	local ort = b:FindFirstChild("VipOrt")
	if ort then ort.Position = UDim2.new(0.5, if meister then -27 else 0, 0, 0) end
	if meister then meister.Position = UDim2.new(0.5, if ort then 27 else 0, 0, 0) end
end

-- ---------- Punktetafel ----------
-- Farbe des Namens (Text für RichText) und Zusatz dahinter; nil = kein Schild
function G.zeile(uid: any): (string?, string)
	local nr = G.nrVon(uid)
	if not nr then return nil, "" end
	local x = Kaufteile.wie("schild", nr)
	local c = "#" .. (x.f[1] :: Color3):ToHex()
	return c, string.format('  <font size="12" color="%s">%s</font>', c, x.text)
end
-- goldenes Glas unter der Zeile, links eine Kante aus Metall
function G.unterlegen(z: any, uid: any)
	local nr = G.nrVon(uid)
	if not nr then return end
	local gold: Color3, tief: Color3 = Kaufteile.wie("schild", nr).f[1], Kaufteile.wie("schild", nr).f[2]
	if z.BackgroundTransparency >= 1 then -- die eigene Zeile ist schon hinterlegt und bleibt so
		z.BackgroundColor3, z.BackgroundTransparency = gold, 0.86
		W.rund(z, 5)
	end
	local k = neu("Frame", { Name = "Goldkante", BackgroundColor3 = WEISS, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0, -3, 0.5, 0), Size = UDim2.new(0, 4, 0.82, 0), ZIndex = z.ZIndex }, z)
	W.rund(k, 2)
	neu("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, gold:Lerp(WEISS, 0.7)), ColorSequenceKeypoint.new(0.5, gold), ColorSequenceKeypoint.new(1, tief) }) }, k)
end

-- ---------- Siegerehrung ----------
-- l = Beschriftung mit dem Namen. Sie rückt ein Stück nach rechts und macht der Tafel Platz
function G.podest(l: any, uid: any)
	local nr = G.nrVon(uid)
	if not nr then return end
	G.vergolden(l, nr)
	local p: UDim2, s: UDim2 = l.Position, l.Size
	local breit = s.X.Scale * 0.24
	local ort = neu("Frame", { Name = "VipOrt", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(p.X.Scale, p.Y.Scale + s.Y.Scale / 2), Size = UDim2.fromScale(breit, s.Y.Scale * 0.86), ZIndex = l.ZIndex }, l.Parent)
	neu("UIAspectRatioConstraint", { AspectRatio = 2.3 }, ort)
	l.Position = UDim2.new(p.X.Scale + breit * 1.12, 0, p.Y.Scale, 0)
	l.Size = UDim2.new(s.X.Scale - breit * 1.12, 0, s.Y.Scale, 0)
	funkeln(G.tafel(ort, nr, l.ZIndex))
end

-- ---------- Begrüßung in der Lobby ----------
-- Eine goldene Karte zwischen den Meldungen: sich selbst einmal je Besuch, andere, wenn sie dazukommen. Eine nach der anderen; nie im Kampf und nie über einem Fenster
local GRUSS_LANG = 4.2
function G.karte(eltern: Instance, name: string, nr: number, ich: boolean): any
	local x = Kaufteile.wie("schild", nr)
	local gold: Color3 = x.f[1]
	local f = neu("Frame", { Name = "Gruss", Size = UDim2.fromOffset(312, 58), LayoutOrder = 100000, ZIndex = 20, ClipsDescendants = false }, eltern)
	Glas.tafel(f, 16, gold, 0.14)
	local ort = neu("Frame", { Name = "VipOrt", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), Size = UDim2.fromOffset(76, 33), ZIndex = 21 }, f)
	local t = G.tafel(ort, nr, 21)
	if t and Leistung.stufe >= 2 then TweenService:Create(t.glanz, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 1, false, 0.5), { Offset = Vector2.new(1, 0) }):Play() end
	local l = W.text(f, name, UDim2.fromOffset(102, 8), UDim2.new(1, -114, 0, 24), 21, gold, 21, true)
	l.Name = "Wer"
	l:SetAttribute("Fest", true)
	G.vergolden(l, nr)
	W.text(f, if ich then "Schön, dass du da bist!" else "ist jetzt in der Lobby", UDim2.fromOffset(102, 32), UDim2.new(1, -114, 0, 17), 14, W.WEISS, 21, true).Name = "Satz"
	return f
end
local warte: { { sp: Player, nr: number } } = {}
local gesehen: { [Player]: boolean } = {}
local laeuft = false
local function danach()
	local f = G.danach
	if f then f() end
end
G.gegruesst = 0 -- für die Prüfungen
local function weiter()
	if laeuft then return end
	laeuft = true
	task.spawn(function()
		while #warte > 0 do
			local lage = G.lage
			local phase, zu = nil :: string?, false
			if lage then phase, zu = lage() end
			local platz = G.platz
			local ort = if platz then platz() else nil
			if phase ~= "pause" or zu or not ort then
				task.wait(0.5)
				continue
			end
			local e = table.remove(warte, 1) :: { sp: Player, nr: number }
			-- inzwischen weg oder abgeschaltet? Dann nicht
			if e.sp.Parent == nil or G.nr(e.sp) ~= e.nr then continue end
			local f = G.karte(ort, e.sp.DisplayName, e.nr, e.sp == Players.LocalPlayer)
			W.plopp(f, 0.34, 0.6)
			G.gegruesst += 1
			danach()
			local bis = os.clock() + GRUSS_LANG
			repeat
				task.wait(0.2)
				local p2, zu2 = nil :: string?, false
				if lage then p2, zu2 = lage() end
			until os.clock() >= bis or p2 ~= "pause" or zu2
			f:Destroy()
			danach()
		end
		laeuft = false
	end)
end
local function melden(sp: Player, still: boolean)
	local nr = G.nr(sp)
	if not nr or gesehen[sp] then return end
	gesehen[sp] = true
	if still then return end -- war schon da, als man selbst kam: Die sieht man am Schild
	table.insert(warte, { sp = sp, nr = nr })
	weiter()
end
local an = false
function G.start()
	if an then return end
	an = true
	local function beobachten(sp: Player, schonDa: boolean)
		sp:GetAttributeChangedSignal("KaufSchild"):Connect(function() melden(sp, false) end)
		melden(sp, schonDa and sp ~= Players.LocalPlayer)
	end
	Players.PlayerAdded:Connect(function(sp) beobachten(sp, false) end)
	Players.PlayerRemoving:Connect(function(sp) gesehen[sp] = nil end)
	for _, sp in Players:GetPlayers() do beobachten(sp, true) end
end

return G
