--!strict
-- Wahlfeld (26.12.): die Abstimmung über die sieben Spielarten. Zwei Teile:
-- 1) Kacheln auf der Menüseite „Spielen“: alle sieben auf einen Blick, auch auf dem kleinsten Handy (568 × 320) ohne Rollen. Jede Kachel ist ein großer Knopf
--    mit Waffe, Name, Karte und Stimmen; der Streifen unten zeigt, welcher Teil der Anwesenden dort gestimmt hat. Die Beschreibung steht darunter: die der
--    Kachel unter Maus oder Controller, sonst die der eigenen Stimme.
-- 2) Schilder über den Portalen: Wo schon jemand gestimmt hat, steht die Zahl in fester Mindestgröße – lesbar auch quer durch die Halle und am Handy.
-- Neue Stimmen ändern nur Zahlen und Farben. Neu gebaut wird nichts, darum geht dabei kein Tipp und keine Auswahl am Controller verloren.
-- Gezählt und entschieden wird auf dem Server (Main.server.luau).
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local R = require(Shared:WaitForChild("Regeln"))
local Bau = require(Shared:WaitForChild("Bau"))
local Text = require(script.Parent.Text)
local Buehne = require(script.Parent.Buehne)
local W = require(script.Parent.Werk)

local WF = {}
local neu = W.neu
local DUNKEL = Color3.fromRGB(13, 16, 26)
local SCHWARZ = Color3.new(0, 0, 0)

-- Bild je Spielart: „w“ = Waffe (Nummer in Daten.WAFFEN), „p“ = Rakete (100 + Nummer in RaketenDaten)
WF.BILD = { dm = { "w", 5 }, tdm = { "w", 6 }, gg = { "w", 7 }, bz = { "w", 8 }, kl = { "w", 1 }, rk = { "p", 105 }, zm = { "w", 9 } } :: { [string]: { any } }

function WF.farbe(modus: any): Color3
	return Bau.farbe(R.PORTALFARBE[modus] or "#ff3a40")
end
function WF.stimmenText(n: number): string
	return if n == 1 then "1 Stimme" else n .. " Stimmen"
end
local function zahl(s: any, i: number): number
	return tonumber((s.stimmen or {})[i]) or 0
end
local function meiste(s: any): number
	local best = 0
	for i in s.wahl or {} do best = math.max(best, zahl(s, i)) end
	return best
end
-- ---------- 1) Kacheln im Menü ----------
export type Bauplan = {
	eltern: Instance, nr: number, -- nr: LayoutOrder der Kacheln, die Beschreibung bekommt nr + 1
	klein: boolean, -- kleines Handy: niedrigere Kacheln
	hoch: number?, -- Höhe einer Kachel (die Seite „Spielart“ gehört ihnen ganz: dort so hoch, wie Platz ist)
	knopf: (Instance, string, Color3?, () -> ()) -> TextButton,
	waehlen: (number) -> (), passt: (any) -> boolean,
}
-- Baut die Kacheln und gibt zurück, womit man sie auf einen neuen Stand bringt
function WF.kacheln(o: Bauplan, erster: any): (any) -> ()
	local hoch = o.hoch or (if o.klein then 57 else 88)
	local mehr = math.clamp(hoch / (if o.klein then 57 else 88), 1, 1.6) -- höhere Kacheln: Bild und Schrift wachsen mit
	local feld = neu("Frame", { Name = "Abstimmung", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, hoch * 2 + 6), LayoutOrder = o.nr, ZIndex = 12 }, o.eltern)
	local text = W.text(o.eltern, "", UDim2.new(), UDim2.new(1, 0, 0, if o.klein then 46 else 58), if o.klein then 12 else 14, W.GRAU, 12, true)
	text.Name, text.LayoutOrder, text.TextYAlignment = "Beschreibung", o.nr + 1, Enum.TextYAlignment.Top
	local s = erster
	local zeigt = 0 -- Kachel unter Maus oder Controller, 0 = keine
	local gezeigt = ""
	local function beschreiben()
		local i = if zeigt > 0 then zeigt else tonumber(s.meineStimme) or 0
		if i == 0 then
			for k, w in s.wahl do
				if o.passt(w.modus) then
					i = k
					break
				end
			end
		end
		local w = s.wahl[math.max(1, i)]
		if not w then return end
		local t = (if o.passt(w.modus) then "Passt zu deiner Aufgabe · " else "") .. tostring(w.text)
		if t ~= gezeigt then -- nur bei Änderung setzen (der Text kann übersetzt sein)
			gezeigt = t
			text.Text = t
		end
	end
	local kacheln: { { knopf: TextButton, rand: UIStroke, zahl: TextLabel, zahlRand: UIStroke, spur: Frame, streifen: Frame, farbe: Color3, stand: string } } = {}
	for i, w in s.wahl do
		local farbe = WF.farbe(w.modus)
		-- vier oben, drei breitere unten: So bleibt kein Loch
		local oben = i <= 4
		local spalten = if oben then 4 else 3
		local b = o.knopf(feld, "", nil, function() o.waehlen(i) end)
		b.Name = "Wahl" .. i
		b.Size = UDim2.new(1 / spalten, -5, 0, hoch)
		b.Position = UDim2.new(((if oben then i else i - 4) - 1) / spalten, 2, 0, if oben then 0 else hoch + 6)
		b.BackgroundColor3, b.BackgroundTransparency, b.ClipsDescendants, b.ZIndex = W.WEISS, 0.06, true, 12
		neu("UIGradient", { Rotation = 28, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, farbe:Lerp(DUNKEL, 0.38)), ColorSequenceKeypoint.new(0.45, farbe:Lerp(DUNKEL, 0.8)), ColorSequenceKeypoint.new(0.8, farbe:Lerp(DUNKEL, 0.62)), ColorSequenceKeypoint.new(1, farbe:Lerp(DUNKEL, 0.82)) }) }, b)
		local rand = b:FindFirstChildOfClass("UIStroke") :: UIStroke
		-- rechts die Waffe, im helleren Teil des Verlaufs
		local bb, bh = math.floor((if o.klein then 76 else 108) * mehr), math.floor((if o.klein then 42 else 62) * mehr)
		local bild = neu("Frame", { Name = "Bild", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -3, 1, if o.klein then -4 else -8), Size = UDim2.fromOffset(bb, bh), ZIndex = 12 }, b)
		local art = WF.BILD[w.modus]
		if art then Buehne.bild(bild, art[1], art[2], o.eltern) end
		local passt = o.passt(w.modus)
		local name = W.text(b, tostring(w.modusName), UDim2.fromOffset(8, 4), UDim2.new(1, if passt then -34 else -14, 0, if o.klein then 17 else 21), if o.klein then 14 else 17, W.WEISS, 14, true)
		name.Name, name.TextStrokeColor3, name.TextStrokeTransparency = "Modus", SCHWARZ, 0.55
		local karte = W.text(b, tostring(w.karteName), UDim2.fromOffset(8, if o.klein then 21 else 26), UDim2.new(1, -14, 0, if o.klein then 13 else 16), if o.klein then 11 else 13, Color3.fromRGB(214, 222, 238), 14, true)
		karte.Name, karte.TextStrokeColor3, karte.TextStrokeTransparency = "Karte", SCHWARZ, 0.6
		if passt then -- Steckbrief: Diese Spielart bringt eine offene Aufgabe voran (in Worten steht es in der Beschreibung)
			local k = neu("Frame", { Name = "Aufgabe", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -5, 0, 4), Size = UDim2.fromOffset(20, 20), ZIndex = 14 }, b)
			W.wert(k, "auftrag", 14, 1)
		end
		local n = W.text(b, "", UDim2.new(0, 7, 1, if o.klein then -23 else -35), UDim2.fromOffset(if o.klein then 60 else 84, if o.klein then 15 else 21), if o.klein then 12 else 15, W.WEISS, 14)
		n.Name, n.BackgroundColor3 = "Stimmen", SCHWARZ
		W.rund(n, 6)
		neu("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 1), PaddingBottom = UDim.new(0, 1) }, n)
		local zahlRand = W.strich(n, W.WEISS, 1.5, 1) -- weiß umrandet: hier liegt die eigene Stimme (wie der gewählte Reiter oben)
		local spur = neu("Frame", { Name = "Spur", BackgroundColor3 = SCHWARZ, BackgroundTransparency = 0.45, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, if o.klein then -3 else -6), Size = UDim2.new(1, -16, 0, if o.klein then 3 else 4), ZIndex = 13 }, b)
		W.rund(spur, 2)
		local streifen = neu("Frame", { Name = "Anteil", BackgroundColor3 = farbe, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), ZIndex = 14 }, spur)
		W.rund(streifen, 2)
		b.MouseEnter:Connect(function()
			zeigt = i
			beschreiben()
		end)
		b.SelectionGained:Connect(function()
			zeigt = i
			beschreiben()
		end)
		local function weg()
			if zeigt == i then
				zeigt = 0
				beschreiben()
			end
		end
		b.MouseLeave:Connect(weg)
		b.SelectionLost:Connect(weg)
		kacheln[i] = { knopf = b, rand = rand, zahl = n, zahlRand = zahlRand, spur = spur, streifen = streifen, farbe = farbe, stand = "" }
	end
	local function setzen(stand: any)
		s = stand
		local best, da = meiste(s), math.max(1, #Players:GetPlayers())
		for i, k in kacheln do
			local st = zahl(s, i)
			local meine, vorn = s.meineStimme == i, st > 0 and st == best
			local neuer = st .. "/" .. da .. tostring(meine) .. tostring(vorn)
			if k.stand == neuer then continue end
			k.stand = neuer
			k.zahl.Text = WF.stimmenText(st)
			k.zahl.Visible, k.spur.Visible = st > 0, st > 0 -- nur wo etwas los ist: Fünfmal „0 Stimmen“ lenkte bloß ab
			k.zahl.TextColor3 = if vorn then DUNKEL else W.WEISS
			k.zahl.BackgroundColor3 = if vorn then k.farbe:Lerp(W.WEISS, 0.35) else SCHWARZ
			k.zahl.BackgroundTransparency = if vorn then 0.05 else 0.5
			k.streifen.Size = UDim2.fromScale(math.clamp(st / da, 0, 1), 1)
			k.zahlRand.Transparency = if meine then 0 else 1
			k.rand.Color = if meine then W.WEISS elseif vorn then k.farbe:Lerp(W.WEISS, 0.4) else k.farbe
			k.rand.Thickness, k.rand.Transparency = if meine then 3 elseif vorn then 2 else 1.4, if meine then 0 elseif vorn then 0.1 else 0.45
		end
		beschreiben()
	end
	setzen(s)
	return setzen
end

-- ---------- 2) Schilder über den Portalen ----------
type Schild = { b: BillboardGui, l: TextLabel, rand: UIStroke, farbe: Color3, stand: string }
local schilder: { [Instance]: Schild } = {}
WF.HOCH = 24 -- so hoch über der Trittfläche hängen sie, wenn das Portal keinen eigenen Platz nennt (Attribut „StimmenOrt“ an „PortalFeld“, Ort im Teil)
local function bauen(feld: BasePart, modus: any): Schild
	local farbe = WF.farbe(modus)
	local wo = feld:GetAttribute("StimmenOrt")
	-- (die Trittfläche ist eine gekippte Walze: Der Ort muss in ihre Richtung umgerechnet werden)
	local punkt = neu("Attachment", { Name = "StimmenPunkt", Position = if typeof(wo) == "Vector3" then wo else feld.CFrame:PointToObjectSpace(feld.Position + Vector3.new(0, WF.HOCH, 0)) }, feld)
	-- Größe = Studs + Bildpunkte: Der zweite Teil schrumpft in der Ferne nicht mit. StudsOffset holt es vor den Rahmen, von vorn wie von hinten.
	local b = neu("BillboardGui", { AutoLocalize = false, Name = "PortalStimmen", Adornee = punkt, Size = UDim2.new(5, 46, 1.5, 15), StudsOffset = Vector3.new(0, 0, 9), MaxDistance = 240, LightInfluence = 0, Enabled = false }, feld)
	local l = neu("TextLabel", { Name = "Zahl", BackgroundColor3 = DUNKEL, BackgroundTransparency = 0.12, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -4, 1, -4), Text = "", TextScaled = true, Font = W.FETT, TextColor3 = W.WEISS }, b)
	W.rund(l, 7)
	neu("UIPadding", { PaddingTop = UDim.new(0.1, 0), PaddingBottom = UDim.new(0.1, 0), PaddingLeft = UDim.new(0.06, 0), PaddingRight = UDim.new(0.06, 0) }, l)
	local rand = W.strich(l, farbe, 2, 0)
	Text.beobachten(b)
	return { b = b, l = l, rand = rand, farbe = farbe, stand = "" }
end
function WF.schilder(s: any)
	local lobby = if type(s) == "table" and s.phase == "pause" then workspace:FindFirstChild("Lobby") else nil
	for feld, x in schilder do
		if not lobby or not feld:IsDescendantOf(lobby) then
			x.b:Destroy()
			schilder[feld] = nil
		end
	end
	if not lobby then return end
	local best = meiste(s)
	for _, feld in lobby:GetChildren() do
		local nr = if feld.Name == "PortalFeld" then feld:GetAttribute("Nr") else nil
		if type(nr) ~= "number" then continue end
		local w = (s.wahl or {})[nr]
		local n = zahl(s, nr)
		local x = schilder[feld]
		if not x then
			if n == 0 or not w then continue end
			x = bauen(feld :: BasePart, w.modus)
			schilder[feld] = x
		end
		local meine, vorn = s.meineStimme == nr, n > 0 and n == best
		local neuer = n .. tostring(meine) .. tostring(vorn)
		if x.stand == neuer then continue end
		x.stand = neuer
		x.b.Enabled = n > 0
		x.l.Text = WF.stimmenText(n)
		x.l.BackgroundColor3 = if vorn then x.farbe:Lerp(W.WEISS, 0.25) else DUNKEL
		x.l.TextColor3 = if vorn then DUNKEL else W.WEISS
		x.rand.Color = if meine then W.WEISS else x.farbe -- weiß umrandet: die eigene Stimme, wie im Menü
		x.rand.Thickness = if meine then 3 else 2
	end
end

return WF
